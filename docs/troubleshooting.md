# Troubleshooting

**"cannot open en0 for capture … Permission denied"**
Packet capture needs privileges. Linux: `sudo setcap cap_net_raw,cap_net_admin=eip ./denis` (or run as root /
via the systemd unit). macOS: install Wireshark's ChmodBPF or run with `sudo`.

**"binding web UI on 127.0.0.1:8080 … Address already in use"**
Another DENIS (or another program) holds the port; port 8080 in particular is popular. Nothing is taken over and
nothing is sent to the network when this happens. Start DENIS on a free port: `--listen 127.0.0.1:9000` (or `0.0.0.0:9443`
to reach it from the network). `ss -ltnp` (Linux) or `lsof -nP -iTCP -sTCP:LISTEN` (macOS) shows who holds a port.
For the systemd service set `DENIS_LISTEN` in `/etc/denis/env` and restart it ([Deployment](deployment.md#installing-on-a-linux-server-a-permanent-service)).

**No devices appear**
Check `denis interfaces` and pass `--iface`. On Wi-Fi some access points isolate clients (no broadcast between
them). Passive discovery only finds devices that announce themselves; without `--passive-only`, an ARP sweep
finds the rest within seconds. Virtual/VPN interfaces (`utun`, `docker0`) are not monitored by default.

**I forgot the admin password**
On the server: `denis user reset admin`. It prints a new one-time password.

**The UI keeps showing the sign-in page**
The session expired (12 h idle / 7 days), you were signed out by a password change elsewhere, or the cookie is
marked `Secure` but you are on plain HTTP (`--secure-cookies` requires HTTPS in front). After the upgrade to 4.10.0
every console session ends once: behind TLS the session cookie has a new name (`__Host-denis_session`); sign in again.
The same holds for an MSP technician's operator sign-in (`__Host-denis_operator`).

**403 "unexpected Host header"** (`code: unexpected_host`)
DENIS only answers requests whose `Host` is `localhost`, `127.0.0.1` or `[::1]` when bound to loopback (defence
against DNS rebinding). Behind a reverse proxy, pass the original `Host` (`proxy_set_header Host $host;`).

**"No traffic baseline yet" / the Dashboard's traffic charts and the OT tab are empty**
Traffic analysis needs `--flows` (or `--profile ot`) and traffic that reaches the collector. See
[Concepts › Visibility](concepts.md#visibility-what-can-be-seen-from-where).

**Too many alerts**
Normal during the first days on a busy network. Use `--rule-weight new_destination=0.5`, raise `--min-score`,
prefer the rules on quiet devices, and acknowledge what you have handled. During the first 24 hours new
things are learned, not alerted on.

**A device has the wrong type or OS**
Edit asset → Device type / Operating system. Your value is used everywhere. The device page's *Why this guess*
shows what DENIS saw.

**Two of every device in Sites (or in the "All sites" device list)**
Two collectors on the same network segment, each reporting the same devices under its own site. Sites →
*Same network as…* on the agent's row (an administrator; the Sites page also suggests it when an agent sees
most of the same devices as the local capture) previews what a join does, then sends that agent's future
reports into the local site. The copies it already listed stay under its own site and stop updating until you merge them: tick *also merge…* in the
join dialog, or, for a join made earlier, use *Merge the copies left behind…* on the Sites page (it previews first,
runs in the background, and the copies' own edits are not carried over). A site that has
received an MSP relay sync cannot be joined.

**An agent is not connecting**
Check `denis agent-token list` (revoked?), the master's `--ingest-listen` address and firewall, that the agent
id matches the token, and that the agent can reach `https://MASTER:8081/api/v1/ping` with the token (and has the master's CA: `--master-ca`).
From 4.5.4 the agent tells the two cases apart at its start. `the master ... rejected the token (401)` (or `refused
this agent (HTTP 403)`) stops the start: issue a new token on the master (Sites, Add agent). The same answer while
the agent runs (a token revoked meanwhile) makes it say `collecting, the master refuses this agent since ...`: it keeps
collecting and keeps its reports on disk until it is started with a token the master accepts. Everything else
(`collecting, master unreachable since ...` with the reason: a name that does not resolve, connection refused, a
timeout, a TLS error) does not stop it: the agent collects and keeps its reports on disk. A **TLS error that does not
go away** (`certificate`, `UnknownIssuer`) is a wrong or missing `--master-ca`, not an outage: the agent will collect
for 72 hours and deliver nothing until the CA is fixed, so read the reason in the log line.

**A site was cut off from the master: what is kept, what is lost**
Look at `agent-status.json` in the agent's data folder (`/var/lib/denis-agent/` for the installed service) or at the
agent's log (`journalctl -u denis-agent`): `collecting, master unreachable since ...; N report(s) (X MiB) wait on disk`
is repeated every ten minutes. Nothing is lost while the queue is under its bounds (512 MiB by default,
`DENIS_AGENT_OUTBOX_MAX_MB`, and 72 hours). When a bound is reached the log says `report(s) waiting for the master
were dropped, oldest first`; after the link is back, **Health** on the master names the site with the number of
reports and the time span, and the audit log has `agent.batches_dropped`. That span's traffic records cannot be
recovered. After the link is back the queue empties at about one report a second: an outage of a day takes roughly
twenty-five minutes to catch up (best guess from the pace, not measured). If the agent's disk is full the log says
`a report could not be written to the queue on disk`; the agent then holds one report in memory, as it did before
4.5.4, until the disk has room again. See
[A site keeps collecting while the master is away](deployment.md#a-site-keeps-collecting-while-the-master-is-away).

**Database problems**
Restore the latest backup with `denis restore`, or by copying the file, exactly as [Operations](operations.md#backup-and-restore)
describes: two files beside the database must go too, or they damage the restored copy. Never edit the database.

**Sign-in says "too many attempts", or the account is locked**
Five wrong passwords or codes from one address lock that account for that address: 30 seconds, doubling with every
five more wrong guesses, up to 15 minutes. An address that signed in successfully within the last 30 days is not
locked out by other people's wrong guesses, but one that never has is, after 25 wrong guesses from anywhere (it waits
for the lock to end). 20 failures from one address
in 10 minutes answer HTTP 429 until the window passes. A burst of sign-ins at the same moment can answer HTTP 503 with
`Retry-After`: wait and try again. Details: [Security](security.md#sign-in-limits-and-lock-out). A restart clears all of it.

**"passkey required" after signing in**
An administrator made a passkey mandatory (*Settings → Sign-in & security*) and your account has none. DENIS now enforces
this itself on every request: add a passkey under *My account*, then continue. If passkeys are switched off on this
console, the requirement is not applied, because it could not be met. A passkey-only account whose password an
administrator reset can still sign in with the passkey.

**An API token suddenly sees fewer sites, or stopped working**
A token follows the account that created it: it stops while that account is disabled or deleted, never exceeds its
role, and takes that account's per-site access settings ([API](api.md#api-tokens-for-scripts-and-integrations)).

**The Health page says the packet parser crashed, or a signal buffer overflowed**
Both mean some packets were skipped and not analysed. Keep the service log (the parser logs one rate-limited line per
crash) and report it with the time. A full signal buffer usually means something on the network is sweeping it or
flooding it with DHCP requests. See [Operations](operations.md#health-warnings-that-point-at-data-you-cannot-see).

**A remote site's events or traffic are missing, and Health names its agent**
The agent's clock is wrong: records more than 1 hour ahead of the master or more than 7 days old are dropped. Switch NTP on
there. Data from before the fix stays missing.

**A device was deleted, and it came back as a new device**
A device somebody registered by hand and deleted after discovery had already found it is dropped from the live
inventory at the next write (the log says "deleted from the database while discovery still had them"). If it is still
on the network it is stored again as a new device. Earlier versions stopped writing the local inventory at that point
until a restart.

**The log says "two collectors report as agent ..."**
Two machines run with one agent's configuration and token (a copied virtual machine or image). Their devices overwrite
each other at that site. Enrol the copy as an agent of its own.

**A switch looks incomplete, or a device looks unplugged**
Health says the switch gave back only part of its SNMP tables. A table was too big to read within the safety limits
(rows, time or bytes), and the switch card names it. The topology of that switch is not complete.

**"DENIS could not read switch … from this server", or "Loss of monitoring" on the Dashboard**
This server got no answer from the switch, or an error; it does **not** say that the switch or the devices behind it are
down, and their state is not known meanwhile. The switch's row and the Health table *Switch readings* give the reason
of the last attempt and the failures in a row. Check, from the DENIS server itself (not from your desk): the switch's
management address, the read community or the SNMPv3 read user and its passwords (after a restore they must be entered
again), that the switch allows SNMP from this server's address, and, for a switch at a remote site, that this server
has a route or a VPN to that address and that UDP port 161 is let through. After three failed readings in a row DENIS
reads the switch only every second interval; **Read now** tries at once, and a good reading puts it back on the normal
schedule and closes the notice. A failed **Read now** never opens the notice (see
[Switches](switches.md#port-health-how-a-switch-is-read-and-what-is-announced-460)).

**"Switch … is not read: …" (not allowed)**
The tenant's outbound policy does not allow this server to reach the switch's address. Change the policy or the
address; `--passive-only` and the OT profile do not stop the reading of a switch you added.

**"Switch readings are late"**
DENIS reads the switches one after another, so a slow switch, or one that does not answer and waits for its time limit,
delays the others. Health names the switch with the longest delay. Fix or pause the switch that does not answer, or set
a longer interval.

**The traffic counters are "Skipped"**
Reading the counters took longer than the 5 seconds they are given, so they were left out of that reading; the port list
and the topology were still read, and the next reading measures the whole span. Health warns when this happens in 3 of
the last 12 readings of a switch. A switch with many ports or a slow SNMP agent is the usual cause (best guess); a
longer interval does not change the 5 seconds.

**A port says "Not offered by this switch"**
The switch gives no byte counters for the port, or only 32-bit ones, which DENIS does not trust on a port faster than
10 Mbit/s at a 5-minute interval (they can start again at zero more than once between two readings unseen). Check
whether the switch's firmware or SNMP settings offer the 64-bit counters (`ifHCInOctets`); on SNMPv2c and SNMPv3 they are
part of standard IF-MIB. DENIS does not show a guessed number instead.

**A port says "Not known", or a chart has a gap**
The words beside it give the reason: the switch restarted or its counters started again, the switch gave the port
number to another port, the reading was not plausible, too long since the reading before, partly read, or skipped. The
list *Gaps in this chart* under the port's chart gives each gap with its reason and the time of the last valid
measurement. One reading after the cause, the value is normally back ("Measuring: needs two readings" in between). A
long gap marked "Loss of monitoring" means the switch was not read at all then: see the first entry above. A port that
had no link is drawn as a measured zero, not as a gap.

**IPv6 devices do not appear**
IPv6 is off unless `--ipv6` is given. Active discovery of new IPv6 addresses does not run with `--passive-only` or in the
OT profile (unless `--active`), and finds only devices that answer from an address built from their hardware address.
IPv6 flows and decoded industrial traffic also need `--ipv6-subnet` for your prefixes. See
[Concepts](concepts.md#ipv6-optional).

**An industrial protocol shows no GOOSE, Sampled Values or PROFINET devices**
Layer-2 traffic stays inside its switch or VLAN: mirror the station bus (GOOSE), the process bus (Sampled Values) or the
cell switch (PROFINET). Sampled Values are off until switched on under *Settings → Capture → Network interface* (a restart is
needed). See [OT guide](ot-guide.md#layer-2-traffic-goose-sampled-values-profinet).

**A Siemens S7-1200/1500 stop or program download raised no control-command alert**
Not reported for S7comm-plus, deliberately (see [OT guide](ot-guide.md#limits-to-know-about)). Classic S7comm still is.

**A block is refused**
The dry run says why. Common reasons: the target is DENIS itself or the gateway, it is on that connector's *Never
block these ...* list, enforcement is switched off or the hourly limit is reached, or the address is named in an open
`arp_conflict` alert or two devices hold it now in the device inventory (tick the acknowledgement if you accept that the wrong device may be hit). A release is never
refused for these reasons. See [Zones and policies](segmentation.md#enforcement-connectors).

**`--report-to` does nothing**
Look for "--report-to ignored" in the log: an `http://` address (without `--report-to-allow-plain-http`) or another
unacceptable address turns the relay off, and DENIS carries on without it.

## The browser says the connection is not private / certificate warning

DENIS uses HTTPS with a certificate it created itself, which browsers do not know. Either trust the DENIS CA once (*Settings → Sign-in & security → HTTPS certificate → Download the CA certificate*, or `tls/ca.pem` beside the database) or install your own certificate there. Open the console by a name or address the certificate covers (`localhost`, this machine's name, its IP addresses, or a `--tls-name`); otherwise the browser reports a name mismatch. A `curl` needs `--cacert tls/ca.pem`.

## The diagnostic bundle (4.8.0)

When someone helps you, give them the diagnostic bundle instead of describing the problem: **Settings, This computer,
Diagnostic bundle** (administrators of the whole installation). It is one file, `denis-diagnostics-<date>.json.gz`, made on this
computer and sent nowhere; you decide who gets it. **Show what the file holds** displays exactly the JSON that
**Download the file** saves.

What is in it (a fixed list, nothing else is ever read):

* `version`: the program's version, how it was built, the schema number of the database and its compatibility floor;
* `environment` and `host`: the computer's own figures (see [operations](operations.md#the-computers-own-figures-480)), one
  sample and the last 10 minutes of the processor charts;
* `health`: the answer of the Health page, as an administrator reads it (the background jobs have their own section);
* `capture`: each capture interface, its state and counters, and its latest state changes;
* `jobs`: the state of the background jobs and their last error;
* `settings`: a short fixed list of settings (capture, the detection switches, the update channel), no others;
* `log`: the last 1,000 warning and error lines of the program, each cut at 256 characters. They are kept in memory only
  (empty after a restart) and a value after a word like password or token is replaced before a line is kept.

What is never in it: users, password hashes, sessions, API tokens, authenticator secrets, an integration's or a
connector's settings, a notification channel, a switch's SNMP community, the data key, any device or alert row.

**Addresses.** By default every IPv4 and IPv6 address, hardware (MAC) address and host name (also those inside Health's
sentences and in the log lines) is replaced by a placeholder, `ip-1`, `mac-3`, `host-2`, the same address always the same
placeholder within one file; so a reader can tell that two lines are about one device but not which. A host name is a
name of a switch or an agent that Health lists, or any dotted name that does not end like a file (`core.example.net`);
the rule takes too much rather than too little. Tick **Include addresses** to keep them. A section that could not be read
says `{"available": false, "why": "cannot_tell"}` and the reason is a warning line in the same file.

Every download is written to the audit log as `diagnostics.bundle` (which sections, with or without addresses, how many
bytes). An API token cannot make it and neither can the MSP; a customer's console answers only to its own administrator.
Interface: `GET /api/diagnostics/preview`, `POST /api/diagnostics/bundle` ([API](api.md)). Look at the file before you hand
it on. How sure we are: *verified* for secrets (a test builds a bundle from a store holding every kind of secret DENIS
keeps), *best guess* for private names that are no host name (a free-text value you typed yourself is not recognised).
