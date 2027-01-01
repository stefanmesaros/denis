# Alerting: getting alerts to your team

Alerts always appear in the console. **Alerting** (*Settings → Notifications*, administrators) also sends them out, so nobody has to
watch the console. Add as many channels as you like; each one has its own minimum score.

| Channel | What you need | Notes |
|---|---|---|
| **Slack** | an *Incoming Webhook* URL | one message per alert with the device, why it scored what it did, and what to do |
| **Microsoft Teams** | a webhook URL from **Workflows** ("Send webhook alerts to a channel", or a flow triggered by *When a Teams webhook request is received*) | sent as an Adaptive Card. Microsoft retired the old Office 365 Connectors, so use Workflows |
| **Discord** | a channel webhook URL | mentions are disabled, so a device named `@everyone` cannot ping anyone |
| **PagerDuty** | an *Events API v2* integration key | for paging. Default minimum score is 70; repeats about the same device fold into one incident; severity maps to critical / error / warning / info |
| **Pushover** | an application token (pushover.net/apps) and your user or group key | push notifications to phones. *High* alerts go as high priority (they bypass quiet hours), medium as normal, low as low; nothing asks for an acknowledgement |
| **ntfy** | the address of your topic, like `https://ntfy.sh/your-topic` (or a topic on your own ntfy server); an access token if the topic is protected | push notifications without an account. Priority follows severity (urgent for a score of 90 and up). On the public server the topic name is the only secret: make it long and random. A token is never sent over plain `http://` |
| **E-mail** | an SMTP server (STARTTLS or TLS), From and To addresses | plain-text mail with the same content |
| **Jira** | your Jira site address, account e-mail, an API token and a project key | files one real issue per alert via the Cloud REST API. DENIS never updates or closes it afterwards — that happens in Jira like any other ticket |
| **ServiceNow** | your instance address, a username and password | files one real incident per message via the Table API. Severity maps to urgency/impact. DENIS does not look up or update an incident it filed earlier: every message is a new incident, and repeats about the same device or action carry the same `correlation_id` (the same key as PagerDuty's), so a business rule or a filter on that field in ServiceNow can group them |
| **Generic webhook** | any URL that accepts a JSON POST | Mattermost, Zapier, your own code. Optional signing secret |

Press **Test** on a channel to send a test message and see straight away whether it works.

## Individually, or grouped into incidents

Each channel also has its own **Delivery** choice:

* **Every alert, individually** (the default) — one message per alert, as described below.
* **Group related alerts into incidents** — one message the moment an [incident](incidents.md) opens, escalates or is
  re-opened, plus any alert that never joined one. An alert already absorbed into an incident that was already reported
  to that channel never sends a second message for it. An alert that joins an incident the channel never heard of (the
  incident opened below the channel's minimum score, or its message was given up on or cancelled) is sent on its own,
  so a serious alert is never swallowed by a mild incident (4.5). PagerDuty updates the same incident on escalation instead of opening a new one, the
  same idea as its own repeat-folding below; a ServiceNow incident filed for an escalation carries the same
  `correlation_id` as the first one.

Turning incidents off entirely — **Group related alerts into incidents** at the top of *Settings → Notifications* (on by
default) — does not touch delivery: it just means there is never anything for a channel set to "grouped" to group,
so that channel quietly behaves like "individually" until incidents are back on.

## What gets sent, and when

* Only real alerts (not the low-level `info` events) at or above the channel's **minimum score**. Two housekeeping
  messages are decided by the channel's *Which alerts* setting alone, whatever its minimum score (4.5): the daily digest
  (only on an "important only" channel, when it names a new provider of an infrastructure or industrial device) and
  the licence warnings (*the licence expires soon*, *grace period*). Their scores (10 to 55) say nothing about danger,
  and a default channel (minimum 50, PagerDuty 70) would otherwise never receive them. The command-line webhook keeps
  its `--webhook-min-score`.
* **One message per alert**, unless more than five are waiting for a channel; then they go out as **one summary**
  listing the most serious. An alert storm never floods a chat room. (This individual-alert behaviour; a channel set
  to deliver grouped incidents instead follows the rule above.)
* A channel that is down does not lose alerts: it retries with a growing pause (up to 15 minutes) and catches up
  when it returns, also after DENIS restarted or another node took over. Alerts older than 24 hours are not sent late:
  they are marked as not delivered, counted, and listed under *Deliveries* (below). **Delivery is at least once, never
  exactly once.**
* A new channel starts from *now*; it does not replay history.
* **Demo data is never sent.** The alerts of *Load demo data* (Settings → Data) are fictional: no channel, no SIEM or
  syslog export and no MSP link receives them, also on an installation that holds only the demo (4.9.0; verified by
  in-process tests). They are still shown in the console and in the daily digest as described below.
* **A raised alert reaches a channel that left it out (4.9.0).** When DENIS raises an alert's severity because a fact
  arrived after it (the tunnel rule, [detection rules](detection-rules.md)), a channel whose minimum score or
  *important only* setting left the alert out at its first score receives it once at the higher one, as an ordinary
  alert message with a "Raised from" line (for example `Raised from: MEDIUM 55`). It is sent once only: the message is
  keyed by the alert and the channel, so a repeat, a restart or another node taking over does not send it again. A
  channel that already sent the alert (or still has it waiting) is not told again: a second message about the same
  alert would only repeat it. The other filters still apply (maintenance mode, a device's mute date, the 24-hour age,
  incident grouping, demo data). A raise of an alert the channel has not read yet needs nothing extra: the channel
  reads it as it is now. A channel added after the raise does not receive it (verified by in-process tests). Under
  *Deliveries* such a message reads *Alert #n, raised*.
* **Maintenance mode** (*Settings → Notifications*): silence *all* channels for 30 minutes to 7 days during planned work. A
  banner shows on every screen while it is on, and alerts and notices raised meanwhile are **not** sent afterwards.
  Messages that were already waiting when it began (an alert retrying against a receiver that is down, a weekly
  summary) are held, not dropped, and go out when maintenance ends, unless they are older than 24 hours by then (4.5).
  If DENIS cannot read or understand the maintenance setting (the database does not answer, or the stored value is damaged), it does not guess "off": those messages wait as in maintenance, are sent once the setting can be read, and Health names *Maintenance setting for notifications* after three failed attempts in a row. Enforcement and MSP messages are sent during maintenance as before, and so is the SIEM **incidents** stream: it is an
  export, like the SIEM event stream, which maintenance mode does not stop either.
* **Silence one device**: in a device's edit form, *Silence notifications until* a date (to the end of that day in the
  site's own time zone, or the console's for the console's own network; before 4.5 the day ended at midnight UTC).
  The device's alerts still show in the console.
* **Turning a channel off** (and on again) cancels its waiting alerts (they come back from the channel's place in the
  alert stream, which does not move while it is off) but **holds** its enforcement and MSP messages: they are sent once
  the channel is on again, or given up on after 24 hours (4.5; before, they were cancelled for good). **Deleting** a
  channel cancels everything that waits for it.
* Editing a channel's address sends what is still waiting for it to the new address.
* Every change to channels and maintenance mode is in the audit log.

## What happened to a notification

Every message to a channel (an alert, a summary, an incident, an enforcement or system notice) is written to a queue in
the database and sent from there, so you can see where it stands.

![Settings, Notifications: each channel with what is waiting and what was delivered in 24 hours, and the Deliveries list](img/settings-notifications.png)

* **On an alert or an incident** the dialog has a **Notifications** block: one line per channel with the state in words
  (*Delivered 12:03*, *Waiting, next try in 4 minutes*, *Not delivered: too old by the time it could be sent*, *In a
  summary of 7 alerts, delivered 12:05*), the number of attempts and the ticket key when the receiver gave one. A channel
  that is not listed did not take the alert: its minimum score, its *Which alerts* setting, maintenance mode or a muted
  device kept it out. Everyone who can read the alert sees the channel and the state; the receiver's error text is
  for administrators.
* **Settings → Notifications** shows, for each channel, how many messages wait and for how long, how many were
  delivered and how many were given up on in the last 24 hours, the last success and the last error. These figures come
  from the database, so they survive a restart. **Send again those not delivered** tries a channel's given-up messages
  again (alerts up to 7 days old). The **Deliveries** list below shows the queue, newest first, filtered by channel and
  state, and each waiting or given-up row has **Send again**. **Test** still sends one message at once and is not in the
  queue.
* **Retries:** a failed send is tried again after 15 seconds, then with a doubling pause up to 15 minutes. A receiver
  that says *try later* (HTTP 429 or 503 with `Retry-After`) is obeyed up to 15 minutes. A refusal that more
  attempts will not cure (a wrong key or URL: 400, 401, 403, 404, 413) is given up on after three tries; editing the
  channel gives its recent given-up messages another try. Telegram's answers are read the same way (4.5): a blocked
  bot, a revoked token, a chat that does not exist and a channel that is not paired yet are refusals, Telegram's own
  *retry after N* is obeyed.
* **Editing an e-mail channel:** an empty password field keeps the saved password (4.10.1; earlier the console sent an
  empty one, which removed it: if mail stopped after you edited the channel, enter the password again).
* **Telegram** (*Settings → Notifications*, 4.10.1): paste the token of a bot made with @BotFather. The channel sends
  nothing until its chat is paired under *Autopilot → Phone approval*.
* **Summaries to PagerDuty:** every summary (an alert storm, a backlog) is its own PagerDuty incident, and a backlog
  summary carries the severity and score of the most serious alert in it, not of the first one (4.5).
* **Test** of a PagerDuty channel resolves the test incident right after it opened it; a test to the generic webhook
  carries a `delivery_id` and an `Idempotency-Key` (`test-<time>`) like a real message (4.5). A test to Jira or
  ServiceNow files a real ticket.
* **A flood:** when a channel already has 50 messages waiting, new alerts for it are folded into one summary that counts
  them; at 1,000 waiting messages for one channel (20,000 for all) new ones are refused and counted. Enforcement and
  MSP messages are never folded and are sent first, in their own lane, ahead of the alert stream.
* **Health** warns when something was given up on in the last hour, when a channel's oldest message has waited more than
  15 minutes, and when messages were refused because too many were waiting.
* The SIEM **incidents** stream (see [SIEM export](export.md)) uses the same queue as a channel called *Incident stream
  to the SIEM*, shown read-only once it has had a record.

## Which alerts a channel gets: every alert, or important only

Each channel has a **Which alerts** setting:

* **Important only** (the default for a new channel) sends what is worth interrupting someone for: a score of 70 or
  more, the kinds that are never kept quiet (threat-list match, rogue DHCP or router advertisement, DHCP-option
  change, DHCP starvation, resolver change, fan-out, address-conflict on the gateway, segmentation violations and the
  like) at medium or above, an address conflict, industrial control and write commands, and a new unknown device
  from a score of 50. The daily digest is sent only when it names a provider that an infrastructure or industrial
  device had never used. Routine events are never sent: they are in the console and in the daily digest.
* **Every alert at or above the minimum score** is what a channel always did. A channel that existed before this
  setting keeps it; upgrading changes nothing a pager receives, until you change it on the channel.

A channel that takes only the daily summary, or whose policy is *Autopilot*, gets no messages about incidents
(4.10.1): the summary and Autopilot's own messages carry them. A channel that takes only important alerts and is set to
incidents gets an incident only when at least one of its alerts is important or its priority is *act now* (4.10.1;
before, every incident from the channel's minimum score on). An incident that becomes *act now* later is sent then, and
an important alert that joins an incident the channel did not get is sent on its own.

## Autopilot and your channels

[Autopilot](autopilot.md) (experimental, off by default) sorts alerts into "interrupt now", the daily
briefing, the weekly report and "filed", and asks you before it changes anything. It does not change
what your channels do: a channel keeps the policy you gave it (every alert, or important only) exactly
as before, and in shadow mode nothing is sent at all. What Autopilot adds for messages is a
one-line explanation, one proposed answer, and the briefing, and it uses the same "important only"
test that a channel's own policy uses, so the two never disagree about what is important.

An alert you told Autopilot to accept as normal for one device is **not** dropped: it is stored as a
quiet entry and listed in the daily digest (see "What DENIS keeps quiet" below), and the Rules page
lists every such acceptance with its expiry and a button to take it back.

## What DENIS keeps quiet

A routine event (a new address of a provider a device already uses, random peer-to-peer ports, a phone that is away,
a volume well inside what a device usually sends and similar) is not deleted and not hidden: it is **kept quiet**. It is stored as an
`info` event with a record of why (`raw_details.quiet`: the reason code, the device's noise profile, a plain sentence
and what it would have been), it is counted, and it is listed in the **daily digest**. Nothing quiet is ever pushed
to a channel.

* **Show quiet** on the Alerts page lists the quiet events inline, greyed, each with its reason. The line above the
  list says how many alerts need review and how many were kept quiet today.
* **The daily digest** is one stored report per site and local day (the Dashboard shows yesterday's, its dialog
  shows every device: what it raised, what was kept quiet and why, which providers it reached, and which of them
  were new). It is data, not an alert: it is not counted as an open alert and takes no part in incidents.
* **Reasons**, which never change their codes: `known_owner`, `p2p_udp`, `port_coincidence`, `off_scope_private`,
  `smb_fallback`, `within_peak`, `profile_floor`, `same_device`, `known_pair`, `mac_rotation`, `personal_presence`,
  `personal_hours`, `learning_digest`, `watch_quiet`.
* **Never kept quiet:** whatever the profile, the owner or the setting, a threat-list match, a rogue DHCP server or
  router advertisement, a DHCP option change, DHCP starvation, a resolver change, outbound fan-out, a sweep of your
  network, industrial control and write commands, segmentation violations, a new device on a watched port, a
  fingerprint change, a conflict on the gateway's address and a new device with a vendor MAC are always raised. So is
  any event with a risky port, a threat-list address, 10 MB or more to a new provider or 200 MB or more in five minutes
  from a device that is not a server.
* **Noise profiles** (standard, IoT cloud, personal, infrastructure, industrial) decide which routine events are kept
  quiet for a device. DENIS suggests one from the device type; change it on the device panel. The Rules page
  lists each profile, how many devices have it and what it changes.
* **Allow this provider** (in an alert's dialog): records a provider as one this device uses, so what it does next is
  kept quiet. It adds no exception, and it is in the audit log. An administrator can allow it for every device of a
  profile. **Acknowledge all like this** closes every open alert of the same kind about the same provider from the
  last 7 days (never for the kinds above).
* **This is normal** (an alert's dialog; editors and administrators): acknowledges the alert as expected behaviour and
  stores an exception for 90 days (1 to 365; an administrator of the whole installation may also choose *No expiry*,
  with a warning that it hides later alerts of the same kind for good until it is removed, 4.6.2). *This rule on this
  device*, *this rule, this device and this
  destination*, or *everything ordinary on this device*. A later alert it covers is kept quiet (reason
  `owner_exception`, with who made the exception), never dropped: **Show quiet** lists it, the daily digest and the
  counters count it, and `GET /api/rules/normal/suppressed` lists them per exception. Remove an exception on the Rules
  page (administrators) and the rule alerts again; when it expires it does the same. It never covers the kinds above
  that are never kept quiet, address-claim and new-device alerts, an alert with a risky port, a threat-list address or
  a large transfer, your own rules (they have their own exceptions) or an industrial alert of high severity; the
  whole-device choice also never covers any industrial or high-severity alert. For an alert it can never cover, the dialog
  says so and why as soon as it opens, without a form (4.10.1); an administrator gets the way to *Mute this rule for this
  device…* there instead, whose alerts are then not stored at all.
* **How often each rule was acted on**: DENIS keeps, per rule and day, how many alerts were raised, kept quiet,
  acknowledged as resolved, false or expected, closed automatically or put in an incident, and how many nobody
  reviewed after a week. These are counts only (no addresses), kept 400 days whatever the event retention is.
  Your own rules are counted one by one. `GET /api/rules/outcomes` (and `.csv`) reads them.
* **Rules that are off** judge nothing, so they raise nothing and none of your channels hears about them: a rule new in a
  release arrives off (see [New rules in a release](detection-rules.md#new-rules-in-a-release)). Trials, which 4.4.0 had, were
  removed in 4.4.1 ([Trials (removed in 4.4.1)](detection-rules.md#trials-removed-in-441)).
* **Close low alerts automatically** (*Settings → Notifications → Quiet routine alerts*, off by default): a low alert that
  has not happened again (same device, kind and provider) for 3 to 30 days (7 by default) is acknowledged by the system.
  The alert's history says so, and it can be undone. Medium and high alerts, the kinds above and alerts of an incident
  nobody resolved yet (open or acknowledged, however long ago it started) are never closed this way.
* **The kill switch**: *Keep routine events quiet* in the same box. Off, every event is raised as an alert, as before.
  It applies within seconds.
* The Alerts list is ordered by **priority** by default: alerts in an incident first, then the kinds that are never
  kept quiet, then the highest score, then the newest.
* `GET /api/quiet/counters`, `GET /api/digest` and `GET/PUT /api/noise` read and change all of this
  (see the API reference); `/metrics` has `denis_alerts_quieted_total{kind,reason}` and `denis_digest_devices` (the newest digest of each site, added up).

Offline, the project's own noise-replay tool replays this policy layer over an alert CSV export, and a second tool
makes an export safe to share. Neither is part of the release package.

## Messages about enforcement actions

When DENIS blocks, quarantines, releases or extends something, or a block ends on schedule, every enabled channel
gets a message, whatever its minimum score and even in maintenance mode. The title says what happened
(`Blocked: laptop-anna`, `Released: …`, `Block extended: …`, `Block ended on schedule: …`, `Block ended later
than planned: …`, `Check: …` when the change could not be confirmed). The lines name:

* the device: its name, the host name DENIS learned on your network, its IP address and MAC address;
* for a flow or an address outside your network: the address, its reverse DNS name, its country (a flag and the
  country code in chat and push messages, the country's name in e-mail and tickets) and the network owner. These
  come from the IP enrichment DENIS already keeps (Settings → Capture → Network Intelligence): sending a message never
  waits for a lookup, and an internal address is never looked up. A reverse name that is not known yet is asked for
  in the background (at most 30 addresses a minute, only when reverse DNS is switched on), so it may be missing from
  the first message;
* the firewall or switch, the end time, who did it (a person, an automation policy, Autopilot or the schedule) and
  the reason that person wrote.

Two options per channel (**Edit…**): **Leave out the reason and the person** (for a channel many people read) and
**Shorter messages** (no MAC address, no network owner). With Pushover the message links to the action when DENIS
knows its own address (`--public-url`). PagerDuty folds every message about one action into one incident;
ServiceNow files each message as its own incident with the action's key as `correlation_id`. **Leave out the reason
and the person** also removes them from the details a generic webhook receives (`by`, `reason` and the like), and
the switch-port messages name the person only on their own *By* line.

## The notification centre

The bell in the top bar, between the light/dark switch and your account, lists what you should know: actions DENIS
took or could not confirm, blocks that were released, extended or ended, what automation or Autopilot did, the hourly
limit of actions being reached, a connector DENIS could not reach, changes to the kill switch, the lab switches and
the hands-off list, a site whose agent stopped reporting, a backup that failed, an update that is available or was
installed, the licence, and an MSP opening a remote session. A capture interface that goes down and comes back will
show here too.

* The number on the bell counts what you have not read (red when something needs action). A notice is read when you
  open it or choose **Mark all read**; opening the bell does not mark anything.
* **Show all** opens the full list with filters by category, severity and unread. Under **Show in the bell** you can
  hide categories from your own bell (the channels still send them). An MSP remote session is always shown.
* Everyone sees what their role allows on the sites they may read. Messages about enforcement and automation (what
  was blocked, by whom and why, on which firewall or switch, the hourly limit) are for administrators, like the
  action pages; editors also see capture interfaces and sites that stopped reporting; administrators see everything,
  including connector, licence, backup, update and MSP notices. A notice belongs to the site of the device, switch
  or connector it is about. Each MSP technician has their own read state and bell preferences, and marking read is
  allowed at the MSP's *Read* level.
* The same text goes to the channels. Repeats are folded into one entry with a count and are not sent again. An
  enforcement message is sent to every channel at once; other notices respect a channel's minimum score and
  maintenance mode, and purely informational ones (an update is available) are shown in the bell only. A channel
  gets at most 30 ordinary notices in ten minutes, then one message that more are waiting; enforcement and MSP
  messages (an MSP remote session included) and, since 4.5, every `high` notice (a failed backup, a connector DENIS
  cannot reach) are never held back by that limit and do not count toward it. The limit is counted in memory and
  starts again after a restart. When DENIS cannot read the list of channels (the database does not answer, or a channel's sealed
  secret cannot be opened, for example after a restore with another key) or the device edits, a notice is not taken
  as "for nobody": it stays *Waiting to be sent*, the log says why, and it is sent once the list can be read (4.6.2).
* Each notice says under it whether it reached the channels (4.5): *Waiting to be sent*, *Sent to the channels*, *Not
  delivered to every channel*, *Could not be delivered to any channel* or *Not sent: maintenance mode was on*. A
  notice shown in the bell only, or that no channel takes, says nothing.
* PagerDuty: a notice that is not about an action or a device (a connector DENIS cannot reach, a site offline) uses
  its own key, `denis-notice-<key>`, and the notice that ends the condition (the site is back) resolves the incident.
  A recovery so short that DENIS shows it in the bell only does not resolve it: resolve that in PagerDuty. A condition
  that ends without a message of its own (a connector that answers again, a capture interface switched off, a site
  that is removed) resolves its PagerDuty incident with the same key since 4.5; the other channels get nothing.
* A backup that fails is one notice a day. A site that was offline when DENIS restarted is still known to be
  offline; a site that is removed has its notice closed. The demo data's sites never report and are never announced
  as offline (4.5), and the daily digest leaves demo devices out when real devices are there (an install with only the
  demo shows them), as the reports do.
* Notices are kept for 90 days (one still in force, such as a site that is offline, until it ends).

### Infrastructure notices (4.6.0)

*Infrastructure* is a category of the notification centre (the bell and its filters), used by [port health](switches.md#port-health-traffic-errors-and-restarts-experimental-460)
(Experimental): a watched link that is down, a switch that restarted, a switch that cannot be read from this server, and
the marks *errors* and *busy* on a port. These are **notices, not alerts**: they have no score, never open an incident,
never start a detection rule, a response, a block suggestion or an Autopilot proposal, and never change anything on a
switch. Which notice reaches which person and which channel is in the table under
[what is announced](switches.md#port-health-how-a-switch-is-read-and-what-is-announced-460). Like any category, it can be
hidden from your own bell under *Show in the bell*; the channels still send it.

### The disk with DENIS's data is gone (4.10.0)

Only when the data was moved to another disk ([Keeping the data on another disk](operations.md#keeping-the-data-on-another-disk-denis-storage-4100-experimental), Experimental):
when that disk goes while DENIS runs, every enabled channel gets one message (`kind` `storage_lost`, severity high) and DENIS stops. It
is sent whatever the channel's minimum score, policy and the maintenance mode say, once and without a retry, because the list of messages to send is on that disk too.

## The generic webhook

The body is JSON:

```json
{
  "version": 1, "sent_at": 1789940568, "test": false,
  "event":  { "id": 42, "type": "new_port", "severity": "high", "score": 80, "timestamp": 1789940560,
              "summary": "…", "reasons": ["+40 …"], "details": { } },
  "device": { "id": 7, "name": "Reception printer", "ip": "10.0.0.5", "mac": "00:11:22:33:44:55", "site": null },
  "advice": "What to do about this kind of alert…"
}
```

A message about an enforcement action or another notice (see below) also carries `subject` (`asset_id`, `name`,
`hostname`, `ip`, `mac`, `external`, `action_id`), `title`, `lines` (`label` and `value`) and, when the console's
address is known, `link`. The fields above are unchanged.

If you set a **signing secret** (16+ characters) each request carries `X-Denis-Signature: sha256=<hex>`, the
HMAC-SHA256 of the exact request body. Verify it with a constant-time comparison before trusting the message,
and use `sent_at` to reject old replays.

A message that is retried (the receiver was down, or DENIS restarted before it knew the message arrived) is sent again
with the same **`Idempotency-Key`** header, and its body carries `delivery_id` (the same value) and `event_id` (the id
of the alert or incident it is about), both inside the signed body. `sent_at` changes with every attempt, so to ignore
a repeat, remember `delivery_id` for a day and drop a message whose `delivery_id` you have already handled; do not
compare bodies.

### Tickets and mail on a retry

* **Jira:** each issue gets a label `denis-` plus 16 characters of the delivery's key. When a message is retried, DENIS
  first searches the project for an issue with that label and, if it finds one, does not file another. The search needs
  the "Browse projects" permission; if it is refused or finds nothing, the issue is filed. Jira's search can lag a few
  seconds behind a new issue, so a very quick retry may still produce a second one. Experimental until tried
  against Jira Cloud.
* **ServiceNow:** the description ends with a line `DENIS delivery: <key>`. On a retry DENIS first looks for an incident
  with the same correlation id and that line, and files nothing if it finds one. The account needs read access to
  `incident`; without it the incident is filed again. Experimental until tried on a real instance.
* **E-mail:** the `Message-ID` is fixed for the message, so a retry carries the same one; a mail system that drops
  repeated ids drops the repeat.
* Slack, Teams, Discord, Pushover, ntfy and Telegram have no way to recognise a repeat: after a crash between sending
  and noting it, the same message can appear twice.

## Security

* Webhook URLs, integration keys, SMTP passwords and signing secrets are **secrets**. They are stored in the
  database sealed with the installation's key (since 4.5 also the address of a Slack, Teams, Discord, generic-webhook
  or ntfy channel, whose path or topic is what lets anyone post; it is sealed at the first start of 4.5) and left out
  of backups (a restored backup lists them under the secrets to enter again), are **never shown again** (the console only says "set"), never appear
  in logs or error messages, and are not written to the audit log. Use a channel's **Edit…** to change one —
  leaving a secret field blank on save keeps the one already stored.
* Slack, Teams and Discord URLs must be `https://`. Plain `http://` is accepted for a generic webhook to your
  own system (and for local testing). A password over SMTP with no encryption is refused.
* Text from the network (device names, hostnames) is escaped for each target so it cannot inject mentions or
  markup.
* A message goes to the address in the channel and nowhere else: since 4.6.1 a receiver that answers with a redirect
  (HTTP 3xx) is not followed. The attempt counts as refused (it is not retried) and the channel shows the status.
  Point the channel at the final address.

### Local targets

**Settings → Notifications → Local targets → Refuse local targets** (4.6.1): while it is on, notification channels,
integrations (CMDB, cloud, scanners, SIEM, AI) and enforcement connectors do not connect to this host itself (loopback,
the addresses of its own interfaces), to link-local addresses (such as the cloud metadata service `169.254.169.254`) or
to `0.0.0.0/8`. Private networks (10/8, 172.16/12, 192.168/16, fd00::/8) stay allowed: your switches, firewalls and
receivers live there. A refused test answers with the code `outbound_local_refused` and says where to change it.

* A **new installation** of 4.6.1 or later starts with it **on**. An installation **upgraded** from an earlier version
  keeps connecting as before (the switch is off) until an administrator switches it on.
* A receiver or relay on the DENIS host itself (a local mail relay on `localhost:25`, ntfy on the same machine) needs
  the switch off.
* A DENIS that is started with a proxy in its environment (`HTTPS_PROXY`) keeps using the proxy; the proxy then makes
  the connection, so for web requests through it the rule cannot be applied (documented limit).
* Only the installation's administrators can change it, never an MSP over the management link, and it applies at once.
  A customer's console on a multi-tenant installation follows the MSP's rules instead
  ([multi-tenancy](multi-tenancy.md)).

## Also available

* `--webhook <url>` on the command line: a simple Slack/Discord-compatible text webhook (older; the channels
  above are more capable and can be edited without a restart). Since 4.4 it is kept in the database like every
  channel: alerts survive a restart and an outage of up to 24 hours, and each request carries an `Idempotency-Key` and
  an `X-Denis-Event-Id` header (the body is unchanged). Like the channels, it is silent during maintenance mode and
  for a muted device. The option `--webhook-volatile` (the in-memory
  queue of 4.3) does nothing since 4.10.1. 4.11.0 still accepts it; a later
  version will remove it, so take it out of the service's options.
* [SIEM export (CEF/LEEF/JSON) and OpenObserve](export.md) for SIEMs and log platforms — it has its own, separate
  **Incidents** stream, alongside the per-channel grouping above.
* [Incidents](incidents.md): how related alerts get grouped in the first place, and what the priority on a grouped
  message means.

## What an address-conflict alert saw

An `arp_conflict`, `arp_mismatch` or `ndp_mismatch` alert names its evidence: the alert dialog shows a line such as "Seen as: an ARP reply on enx020000000001, VLAN 150" under "Evidence" (before 4.6.0 under "Why this score"; the kind of frame that made the claim, the capture interface, the VLAN when the frame was tagged, the Ethernet source, the agent that reported it, and the holder's last claim when the collector remembers it). The same facts are stored in the alert's `raw_details.evidence`, so they reach a webhook and the API. Alerts stored before 4.4.2 have no such line. The kinds and the exact shape are listed under `arp_conflict` in [detection-rules.md](detection-rules.md).

## The connections behind an alert

Since 4.10.0 DENIS keeps, with every alert that names another side (an address or another device), a record of the
connections between the device and that side around the time of the alert. The [connection lines](operations.md#connection-lines)
and the looked-up names it is made from are deleted sooner: by the retention period, or by the space limit once the alert is
acknowledged. The record lives as long as the alert, acknowledged or not, and is in the backups.

The alert dialog shows it under **Evidence** as **Connections behind this alert**; scripts read it with
`GET /api/events/{id}/evidence` ([API](api.md)).

* **What you see:** a table of the connections (time and how each ended, who opened it, service and ports, the other side's
  address, bytes and packets, notes), the looked-up names with where each came from, and in words what was not recorded or
  cannot be told. An empty field says "not recorded". While the record is not written the dialog says when it is due; an
  alert without one says why. A record that cannot be read is shown as that, with **Try again**, never as an empty list.
* **Open in Traffic** opens the [Traffic](traffic.md) page filtered to the alert's device and the other side's address,
  over everything that is still kept. Traffic may hold less than the record (lines are deleted sooner) or more. A
  connection the other device opened is listed there under that device.
* **Download record (JSON)** saves the answer of the API as a file, made in your browser. It holds names and addresses
  (personal data when a device belongs to a person) and leaves DENIS with whoever downloads it; the download is not
  written to the audit log.

* **When it is written:** two minutes after the time of the alert, once. It is not changed later: a connection that was
  still open then says so (`open_when_written`), and its byte counters are those of the moment the open line was stored.
* **What it holds:** the connection lines that touch the time from 15 minutes before to 1 minute after the alert, at most
  **20** (those on the alert's own port first, then the nearest in time; `total` says how many there were), each with
  start, end, direction, transport, protocol, both ports, bytes out and in, the packets the device sent and received, and
  for TCP [how far the handshake was seen](traffic.md#packets-in-each-direction-and-the-tcp-handshake); and at most **8** names the device
  looked up for the address, the newest first. A name is an inference: the device was given this address for that name, which
  does not prove what the connection was for. A connection the other device opened is told from the alert's device.
* **Several destinations:** when an alert lists several, the record is about the first one, and `other_destinations` is among
  what was not recorded.

**What is missing is said.** `connections` and `names` each have a `status`, and `why` lists the causes by code:

| `status` | Meaning |
|---|---|
| `recorded` | at least one is in the record |
| `none_found` | DENIS recorded the whole window and there is none |
| `cannot_tell` | none was found, but it may have been missed: the history starts later (`history_starts_later`), there is no stored connection at all (`no_history`), records were lost (`records_lost`, with the times and reasons), the device had more than 20,000 lines and only the newest were searched (`search_cut`), the alert came from an agent, whose capture settings this console does not know (`agent_capture_not_known`), or the alert is dated in the future (`clock_ahead`) |
| `not_recorded` | nothing was being recorded when the record was made: the connection lines are switched off, not confirmed, not decided yet or paused (`lines_switched_off`, `lines_not_confirmed`, `lines_not_decided`, `lines_paused`), this console counts no flows (`flows_off`), passive DNS is off (`passive_dns_off`), or the alert has no address (`no_address`) |

Whether recording was on is read when the record is made, two minutes after the alert; a switch thrown in between is not seen.
A field that a connection line lacks is empty and named in that line's `missing`. What DENIS does not record about any
connection is listed in `not_recorded`: the capture interface.
A looked-up name says how long its answer may be kept (the DNS time-to-live) and which CNAME names led to the address, or that
this is not recorded; see [Passive DNS](passive-dns.md#time-to-live-and-cname-chain).

**An alert without a record** says why (`reason`): it names no other side (`no_other_side`); it is an entry of the log, a
quiet event or a trial (`not_an_alert`); it was raised before this version (`before_records`); it was copied from a customer's
DENIS, where its connections were recorded (`copied_alert`: the record is not sent over the MSP link); or the table was full
(`records_full`). An alert that is not two minutes old yet is `waiting`.

**The bound.** At most 50,000 records are kept, each at most 24 KB (best guess: 1 to 5 KB for most). While there are that many,
the stored ones stay and a new alert gets none; Health says so and counts them. There is room again when alerts leave by the
retention period. Who may read a record is under [Security](security.md#names-on-the-wire-privacy).

## The alert dialog

Since 4.6.0 an alert opens in one layout, in this order (verified in the console's own checks, `tools/ui-smoke.mjs`):

* **The head:** the rule's name as the title, the severity in words, the score, the time and the state (*Open*,
  *Acknowledged* or *Kept quiet*), and **×** to close. A screen reader announces the dialog by that title.
* **The one sentence** of the alert, and for a quiet event why it was kept quiet.
* **Facts:** the **device** (its name opens it, its hardware address, its noise profile), the **target** or **other party**
  when the alert has one (for a scan: a private address on your network, or in none of your monitored networks), what was
  **seen** (the ports, the addresses; for a rule without its own facts, its scored reasons) and **before**: how many alerts
  of this rule for this device are in the list the console has loaded (not a count of all time).
  An address in a fact line is described in words DENIS can support: *a private address on your network*, *a private
  address in none of your monitored networks* (a scan rule's own wording), *a shared address (carrier-grade NAT or a VPN),
  not a public one*, *a public address*. The class is worked out in the console from the address itself (verified in
  `ui/alert-dialog.js`); a long list stops at a few entries and says "and N more".
* **Guidance**, at most three lines: **If it is real**, **Normal if** and **Next step**, one sentence written for the rule.
  The 15 rules that raise most often have one (a best guess at which rules those are: no field figures are collected); for
  the others the third line is a link, *What to do*, to the rule's full advice, which is kept under *Investigate* for
  every rule and still goes to e-mail and the other channels unchanged.
* **Evidence**, when the rule has its own (connection evidence, a connection from the internet, network context,
  segmentation, the zone at the time).
* Closed sections, each with a one-line summary in its header: **Investigate** (the device's other alerts around this one,
  the other party, who else contacted it, the incident; it opens by itself when the alert belongs to an incident),
  **AI opinion** (see below), **Score and rule details** (each scored reason and how the rule judged the alert) and
  **Notifications** (what became of each message; it opens by itself when one was given up). **History** lists who decided
  what, when somebody did.
  When [RADIUS accounting](radius-accounting.md) is on (Experimental) and a recorded network sign-in of the device covers the
  time of the alert, *Investigate* has one line, *Signed in at the time of the alert: user, how, on which access device and
  port*; if the record may belong to the device without being sure, the line says so instead. It opens the device's block
  *Network sign-ins*. With accounting off, or no sign-in at that time, there is no line.
* **The buttons**, which stay in view: **Acknowledge** (a menu with the reason: resolved, expected, false positive or none;
  afterwards the button reads *Undo acknowledge*), **This is normal…**, **Respond…** only when DENIS can do something to this
  device now (otherwise *Investigate* says why), **More** (Mute this rule for this device…, Open the rule, Open device, and a
  named provider's actions) and **Close**. A viewer has Close only. On a phone the dialog fills the screen and Acknowledge
  takes the full width.

What moved, and where the old paths are now:

* *Never alert on this again…* is **More → Mute this rule for this device…**, for administrators. The form now says the
  expiry it really applies (90 days preselected, or 30 days, 1 year, no expiry); before, it said "permanent" while an ordinary
  rule's exception ended after 90 days. Details under [Exceptions](detection-rules.md#exceptions).
* Acknowledging as *Expected* or *False positive* no longer opens the exception form by itself (in the dialog and in the
  list); the notice offers *Keep alerts like this quiet…*, which opens *This is normal*.
* *Why this score* and *Why you got this* are one section, *Score and rule details*. The line "This alert scored N" is the
  head's score. The alert's own row is no longer repeated in its own *Investigate* timeline.
* The provider actions (*Allow this provider for this device*, *Allow for all devices of this profile*, *Acknowledge all
  like this*) are entries of **More**, with their explanation as a second line.
* *Assess & Explain with AI* is **Ask AI for an opinion**, in the body after *Investigate*. Its answer is a closed panel
  whose header says the risk in words, the AI's classification and the provider ("not DENIS's own severity"). Inside: its
  short reasoning, what it suggests checking, and *Ask a question about this alert…* for the follow-up. The AI's own
  "What this means" and "If ignored" are no longer shown, because the guidance above says both in DENIS's reviewed words;
  the API (`POST /api/ai/assess`) still returns `meaning` and `consequences`. The answer is not stored with the alert.
* The row in the alert list keeps its Acknowledge button and reason picker.

## Details from the console

Explanations that used to be printed on the console screens. The console shows a short version behind the small (i) button after the label it explains; "More in the docs" in it leads here.

* On (recommended): routine things such as a new address of a provider a device already uses are stored as quiet events, counted in the daily digest and never pushed, instead of becoming alerts. Nothing is deleted, and risky events (threat-list matches, rogue DHCP, port scans, industrial writes and the like) are never kept quiet. Off: every event is raised as an alert, as before.
* Off by default. When on, an unacknowledged low alert that has not happened again (same device, same kind, same provider) for the chosen number of days is acknowledged by the system, noted as closed automatically in its history and can be undone. Medium and high alerts, risky kinds and alerts in an open incident are never closed this way.
