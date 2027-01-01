# Security

DENIS is security software, so its own security matters. This page states what it protects, how, and, just as
important, what it does **not** do, so you can assess it honestly.

## Threat model

| Asset | Threat | Controls |
|---|---|---|
| Inventory and alerts | unauthorised reading/changing | sign-in, roles, audit log, loopback-only by default |
| User accounts | password guessing, theft of the database, sign-in floods | Argon2id hashes, lock-out with back-off per account and address, per-address limits, a cap on simultaneous password checks ([details](#sign-in-limits-and-lock-out)), no default credentials, forced first-login change |
| Sessions | theft, fixation, cross-site request forgery, cookie tossing | 256-bit random tokens (only their SHA-256 is stored), HttpOnly + SameSite=Strict cookie, behind TLS a `__Host-` cookie ([details](#the-session-cookie-4100)), idle/absolute expiry, custom-header CSRF check on state changes, `Host` validation against DNS rebinding while the console listens on loopback |
| Agent channel | impersonation, injection | one token per agent bound to its id, revocable, hashed at rest, throttled on failures, size limits, input validation, time and count limits per report ([details](#what-a-master-accepts-from-an-agent)) |
| The collector process | malicious network frames | every parser bounds-checks and is fuzz-tested (the targets are listed under [Verification performed](#verification-performed)), protocol decoders verify signatures, strings from the network are sanitised, memory bounds everywhere; a crash inside the packet parser is contained to that packet, counted and shown on the Health page |
| Users' browsers | stored XSS via device names | the UI builds DOM with `textContent` only (never HTML strings), strict Content-Security-Policy (`default-src 'self'`), HTML/CSV output escaped, CSV formula injection neutralised |
| What an AI assistant reads (MCP, Experimental, off by default) | a model led by hidden text in device names; a leaked assistant token; reading beyond the token's sites | a token with `mcp:read` alone, viewer, at most 90 days, refused everywhere else; fifteen read-only tools over existing reads, cut to field allow-lists; observed text cleaned and hidden when it looks like an instruction; every call a line in a hash-chained call record before the answer is sent ([details](#ai-assistants-mcp-experimental)) |
| Equipment log lines (the syslog input, Experimental, off by default) | a forged line from a listed network (UDP has no sign-in); hostile text in a line; a flood; a line taken for something DENIS saw | only listed senders, checked before a line is parsed or a TLS handshake starts; TCP and TLS available, TLS with optional client certificates; a line is stored as *reported*, never written into the inventory and never a source of an automatic action; text cleaned, redacted, bounded and drawn as text; per-sender and total budgets and a bounded queue ([details](#the-syslog-input-experimental)) |
| The host | privilege | runs unprivileged with only `CAP_NET_RAW`/`CAP_NET_ADMIN`; never executes anything received from the network |

**No backdoors by design:** there is no hard-coded credential, no maintenance account and no telemetry. The first
administrator password is random, written once to a file in the data folder that only the service account can read
(never to the log), and must be changed at the first sign-in.

**Outbound connections.** Besides the ones you configure yourself (notification channels, exports, a master URL,
CMDB/cloud imports, an AI provider), a default install makes five kinds of outbound request on its own. The first four carry nothing about your network; the
fifth, name lookups of outside addresses, carries the one address being looked up. Each can be switched off. DENIS has
no usage reporting: none of them tells anyone how you use it.

| What | Where to | How often | Off with |
|---|---|---|---|
| update check | `api.github.com` | every 6 hours (with automatic security updates on, also the release list when the newest release starts a new minor line, and the download of an eligible release) | `--no-update-check` / `DENIS_NO_UPDATE_CHECK=1` (the automatic install alone: *Settings → System → Updates*) |
| update check, fallback | `usedenis.com`, only when GitHub cannot be reached; it sees your address and the version asked for, nothing else | with the update check, only while GitHub fails | *Settings → System → Updates → If GitHub is unreachable, try usedenis.com* (on by default), or `--no-update-check` |
| GeoIP database (DB-IP Lite) | `db-ip.com` | monthly | *Settings → Capture → Network Intelligence* (auto-update off, or your own MMDB file) |
| end-of-support dates | `endoflife.date` | weekly | *Settings → Data → Software versions* |
| known-exploited vulnerabilities, and the file of all EPSS scores (a switch of its own) | `www.cisa.gov`, `services.nvd.nist.gov`; FIRST's file from `epss.empiricalsecurity.com` | daily; weekly or monthly where that is set (settings saved before 4.11.0 keep their interval) | *Settings → Data → Software versions* |
| name lookups of outside addresses (reverse DNS) | the resolver you set (`1.1.1.1` by default); it learns the address being looked up | when a device talks to a public address not looked up before, and every 5 minutes for the most used public addresses of the last hour whose cached answer is no longer fresh (at most 500) | *Settings → Capture → Network Intelligence* (off, or your own resolver) |

The Health page also asks this computer's own resolver for `example.com`, at most every 5 minutes, to tell whether name lookups work.
With `--passive-only` or `--no-capture` it does not (from 4.10.1).

Six more are **opt-in**, off by default rather than on-by-default like the five above: the blocklists that
`threat_list_match` checks contacted addresses against — **abuse.ch Feodo Tracker**, **ThreatFox** and **URLhaus**,
**Spamhaus DROP** and **ASN-DROP**, and **the Tor Project's exit-node list** — each switched on and
scheduled (Daily/Weekly/Monthly) independently under *Settings → Data → Threat list sources*
([details](detection-rules.md#threat_list_match-contact-with-a-known-bad-address-needs---flows-and-a-threat-list)).
Each download is a plain GET of the publisher's public file (ThreatFox and URLhaus, since 4.4, are API calls with your free abuse.ch Auth-Key); nothing about your network is sent (ASN-DROP's AS numbers
are resolved to networks offline, with the local GeoIP database). ThreatFox (its addresses and its domain
indicators) and URLhaus carry your free abuse.ch Auth-Key, entered under *Settings → Data → Threat list sources* and stored
encrypted, or `DENIS_ABUSECH_AUTH_KEY` as the fallback, sent only to `threatfox-api.abuse.ch` and `urlhaus-api.abuse.ch` over HTTPS, never along a redirect), and the domain indicators of ThreatFox and URLhaus are matched locally against
the names devices look up (`dns_threat_domain`); no name a device looks up ever leaves your network. Since 4.3 a hit
on the Tor exit list alone is reported by its own policy rule, `anonymizer_contact` (medium), not as a
`threat_list_match`. Turning any of them on is the one deliberate exception to "nothing fetched unless you asked for it" — not a silent
default.

## What DENIS does not protect (be aware)

* **HTTPS is on by default**, for the console and the agent port: a certificate DENIS generates (from its own local
  authority; renewed automatically) or your own, replaceable in the console without a restart. Browsers warn about the
  generated one until the CA is trusted (see [Deployment](deployment.md#reaching-the-ui-securely-https-is-on-by-default)).
  `--no-tls` (plain HTTP) exists for a reverse proxy or SSH tunnel and should never face a network. The generated CA
  key and the server key are stored beside the database, readable by the DENIS user only: protect the folder and its
  backups. Agents pin the master's CA with `--master-ca`; there is no option to skip certificate checks.
* **Post-quantum key exchange (4.11.0).** Agents, the MSP link and the console agree on their keys with **X25519MLKEM768**
  (TLS 1.3): the classical X25519 and ML-KEM-768 (FIPS 203) together, so a recorded connection stays closed unless both are
  broken. DENIS offers it first, for its own downloads as well; a browser that knows it uses it. What stays classical: connections to
  network equipment (connectors, SNMP, probes), sending mail and reading a directory (LDAP), and programs older than 4.11.0 on either end. Some firewalls drop the
  larger first message; when nothing comes back, DENIS tries again with the classical exchange, remembers that for a day for this destination and says so:
  the *Sites* page for each agent, the MSP pages for each customer and for the link, *Settings, System* for your browser, and
  Health. A certificate that does not verify is never retried. PostgreSQL, the SIEM export and single sign-on do the same (a log
  line says when they fell back). Certificates and signatures inside TLS are still classical everywhere (nobody can forge
  them afterwards from a recording).
* **The agent-to-master channel is encrypted** (TLS 1.2/1.3; 4.11.0 counts TLS 1.2 there and shows it in Health, a later version will
  refuse it) and authenticated in both directions by default: the agent
  checks the master's certificate against the CA you give it (`--master-ca`; there is no way to skip the check), and the
  master accepts only the agent's own bearer token. An agent **refuses a plain `http://` master address** unless it is
  this machine, or you pass `--allow-plain-http` for a VPN or tunnel you trust: otherwise the token and everything the
  agent saw would cross the network readable. If the master runs with `--no-tls` (behind a TLS proxy) point the agent at
  the proxy's `https://` address. What is not protected: the agent's token is a shared secret rather than a client
  certificate, so keep it as safe as a password (revocable per agent under *Sites*).
* **Passkeys** (WebAuthn) and **one-time codes from an authenticator app** (TOTP) are supported for sign-in (below).
  **Single sign-on** over OpenID Connect exists (*Settings → Sign-in & security → Single sign-on*) but has not yet
  been exercised against a real identity provider — ID-token signature verification end to end is the specific
  gap. Before relying on it, configure it against one real provider (for example a Keycloak container or a free
  Google Cloud OAuth client) and confirm a full sign-in end to end; see
  [What single sign-on has not been verified for](#what-single-sign-on-has-not-been-verified-for). SAML is not
  supported.
* Login lock-out is counted **per account and per source address**, with an account-wide limit behind it: see
  [Sign-in limits and lock-out](#sign-in-limits-and-lock-out) for the exact numbers and for what an attacker can and
  cannot do to the real owner. Behind a reverse proxy, name the proxy with `--trusted-proxy` (also one **on
  the same machine**: `--trusted-proxy 127.0.0.1`; an address of another machine works as well). Then the client address
  is taken from `X-Forwarded-For`. Without it all users behind the proxy look like one address on a new installation;
  for an upgraded one see [Sign-in limits and lock-out](#sign-in-limits-and-lock-out).
* **No encryption at rest** of the database as a whole. The SQLite file holds the inventory and password hashes;
  protect it with file permissions and disk encryption. What is sealed with the data key (`secrets.key`, outside the
  database): integration credentials, notification-channel and AI provider secrets, SNMP communities and passwords,
  and authenticator-app secrets (since 4.2). Values that are kept only to be compared are not stored in plain form
  either: links to shared reports are kept as a hash (a link saved by a version before that is stored hashed at the
  first start of 4.8.0 and then expires after 30 days), and the record of a generic switch write test keeps a keyed
  digest of the write credential (keyed with `secrets.key`, since 4.8.0). A write test recorded by an older version
  stays valid and is moved to the keyed form at the first start; after going back to an older version, or after the
  master key is replaced, run the write test of such a switch again.
* **The address of an administrator threat list** may carry a token in its query (`?key=...`). Since 4.8.0 the list's
  row keeps the address without its query (and without a user name); the full address is sealed with the data key like
  the list's credential, read only for the fetch, and left out of a backup made without secrets (a restore asks for it
  again: enter the address again). An address saved by an older version is moved to this form once at the first start
  of 4.8.0. The console and the API show the address without its query, as before. After going back to 4.7.x, a list
  whose address had a query is fetched without it: the fetch fails and says so on the list, its entries age out after
  the list's age limit, and the address has to be entered again there.
* API tokens are bearer credentials (viewer/editor only, hashed at rest, revocable, audited). Treat them like
  passwords; they are not bound to an address. A token may have an expiry date, and an administrator can set a maximum
  lifetime for all of them; without either it is valid until it is revoked. A token is tied to the account that
  created it, by the account's permanent id (not its name): it works only while that account exists and is enabled,
  never above that account's current role, and only on the sites that account may access (a token made by an
  administrator who later becomes a site-restricted editor is restricted with them). A token that could not be
  attributed to an account (made before 4.0.2 and not matched to an account at the upgrade) works for nobody; the token list shows
  it as "creator unknown", and a token whose creator was deleted as "account deleted". Bad tokens are throttled
  (10 per minute per address) and each valid token may make 300 requests a minute. Since 4.10.1 a valid token is never
  refused for the bad ones sent from its address, and an `Authorization` header that is not in the form of a DENIS token
  is answered `401` without counting as a bad token.
* Anyone who can read the database file or run `denis user …` on the host is effectively an administrator.
* Agents are trusted for the id their token was issued for: a stolen agent token lets an attacker submit
  false devices/flows *for that agent* until it is revoked.
* The passive parsers see whatever is on the wire; an attacker on the network can *influence what is
  displayed* (names, counts) though not execute anything; and can try to evade detection like against any
  monitoring tool.
* Anything DENIS reads from the network is only as trustworthy as the network. Device-type guesses can be
  spoofed (a device can claim to be a printer).
* **What passive reading cannot see.** DENIS reads a copy of the traffic. It sees only what the mirror port or the
  interface delivers: two devices on the same switch, access point or virtual host that talk to each other without
  crossing the mirrored port are not seen, and a mirror that is overloaded drops frames without telling anybody. The
  content of encrypted connections is not read: DENIS knows the addresses, ports, amounts and, where the protocol shows
  it, the name, not what was sent. A tool that hides inside an ordinary encrypted connection, a name looked up over
  encrypted DNS, slow traffic below the limits of a rule and a device that never speaks can stay unnoticed. An attacker
  who already knows the hardware and IP address of a device can pretend to be it. "No alert" therefore means "nothing
  was seen", not "nothing happened": use DENIS next to updates, access control and protection on the devices.

## How long a session lasts

A session ends after 12 hours without activity, and always after 7 days. Normally an open console counts as active, because
its lists refresh by themselves. *Settings, Sign-in & security, Automatic refreshes do not count as activity* (4.10.1, off by
default) changes that: only what a person does in the page counts, so a computer somebody left with the console open is signed
out after 12 hours. Leave it off for a screen on the wall. The console marks the requests it sends by itself; somebody
who stole a session cookie would not, so this is no protection against that.

## Sign-in limits and lock-out

The counters are in memory, so a restart clears them. The *known addresses* below are stored (since 4.10.1) and are kept
across a restart.

| Limit | Value |
|---|---|
| Wrong passwords or codes from one address for one account before that account is locked **for that address** | 5. The lock is 30 seconds, doubling with every further 5 wrong guesses, to at most 15 minutes |
| Wrong passwords or codes for one account from **all** addresses together before the account is locked for addresses that have never signed in to it | 25 |
| Failed sign-ins from one address (any accounts) | 20 per 10 minutes, then HTTP 429 until the window passes |
| Failed sign-ins from one IPv6 /64 network | 400 per 10 minutes. The 20 above count each IPv6 address on its own, so rotating through addresses of one network is still bounded |
| Passkey sign-in start requests from one address | 30 per minute (600 per minute for a /64) |
| Single-sign-on start requests (`/api/auth/sso/login`) of one tenant | 60 per minute, then HTTP 503 with `Retry-After`. Sign-ins waiting at the identity provider are kept per tenant (256 each, 1,000 in all; a tenant that floods its own page only evicts its own, and when all 1,000 places are taken a new start is refused with HTTP 503 and `Retry-After` while nobody's waiting sign-in is dropped), so one tenant's traffic cannot make another tenant's users start again |
| Password checks running at the same time | twice the number of processor cores, at least 2 and at most 16. Up to 256 more wait for up to 10 seconds; past that the answer is HTTP 503 with `Retry-After` |
| Distinct unknown session cookies from one address (IPv6: one /64) | 60 per minute, then HTTP 429 `rate_limited`. A cookie found invalid is remembered for 30 seconds and answered 401 without a database read, so a real user with an expired session is not affected. Since 4.10.1 a valid session is never refused for the unknown cookies of others at its address: over the limit cookies are checked one at a time, and the sign-in page still opens |

* **A stranger cannot lock the owner out.** The lock for 25 guesses from many addresses refuses only addresses that
  have never signed in to that account. An address that completed a full sign-in (password, and the second step where
  it is on) in the last 30 days is *known* for that account (up to 8 addresses per account; since 4.10.1 stored in the
  database with the time of the last sign-in, and removed after 30 days or with the account), and is not refused by
  the account-wide lock; it is still held to its own limit of 5, and its wrong guesses still count towards the 25, so
  the total number of guesses an unknown attacker gets per account does not grow. An attacker cannot become known
  without the password. Not covered: a passkey sign-in does not mark an address known, and the owner signing in for
  the first time from a new address during an attack has to wait for the lock to end.
* IPv4-mapped IPv6 addresses count as the IPv4 address. Account names are limited to letters, digits and `. _ - @`, so
  spelling variants of one name share one lock-out count.
* Changing a password and confirming a password for a sensitive action (setting up an authenticator app, enforcement
  changes) take their place in the same lock-out count before the password is checked, so a burst of simultaneous
  guesses cannot all pass the check before the first failure is recorded. Operator and single-sign-on first sign-ins
  use the same cap on simultaneous password checks.
* A right password for an account that may sign in only with a passkey is answered exactly like a wrong one (and
  counts the same).
* **Re-checks have their own count (4.5).** A wrong password typed into a re-check by someone already signed in
  (setting up an authenticator app or a passkey, changing the password, enforcement changes) and a wrong code typed while
  setting the app up count in a budget of their own: 5, then the same growing lock. That lock refuses further
  re-checks, but no longer the account's sign-in (before 4.5, five wrong set-up codes from a phone with a wrong clock
  locked the person out of signing in everywhere). A locked sign-in still refuses re-checks.
* **Counts fade after a day (4.5).** A failure count that has not grown for 24 hours (and is not locking) starts again
  from zero, so occasional typos over weeks no longer add up to a lock-out. A lock in force is never shortened.
* **MSP operators (4.5).** Operator sign-in on the MSP console has the same two protections as console users: an address
  the operator signed in from in the last 30 days is not refused by the 25-guess lock from all addresses, and attempts
  in flight take their place in the count before the password is checked.
* **Behind a proxy (4.5, 4.6.1).** `X-Forwarded-For` is used from the addresses or ranges named in the environment
  variable `DENIS_TRUSTED_PROXIES` (comma-separated, for example `DENIS_TRUSTED_PROXIES=127.0.0.1,10.1.0.0/16`), or with
  `denis run --trusted-proxy 10.1.0.0/16` (the same setting). A proxy on the same machine is named the same way (`127.0.0.1`); an installation that was made
  before 4.6.1 takes the header from it as soon as any proxy is named (4.10.1: a newer one no longer does).
  From such a peer the client is the right-most entry that is not itself a trusted proxy. Without it every client behind
  a proxy shares its address, and one guesser uses up the per-address limits above for everybody. Name only the
  proxies themselves: anything listed may set the client address.
  * **Nothing named.** A **new installation** (4.6.1 or later) ignores the header, also from a proxy on this machine:
    otherwise any program that reaches the console from this machine (a tunnel, a plain port forwarder) could choose
    the address its sign-in attempts are counted under. An installation **upgraded** from an earlier version keeps
    taking it from a proxy on this machine, as before. Either way, while a proxy on this machine sends the header and
    is not named, Health says so: name it with `--trusted-proxy 127.0.0.1`, or ignore the header everywhere with
    `--trusted-proxy none`.
* **Confirming it is you (4.5).** An administrator who resets another person's password or authenticator app, removes
  their passkeys, raises a role, enables an account, deletes one, or links or unlinks a single sign-on identity (from
  4.6.2 also one who creates an account, or gives a person more access on a site; from 4.10.1 also one who creates or
  rotates an API token, or changes the single sign-on settings so that somebody new could sign in) is asked
  for their own password again when their sign-in is older than 10 minutes (the answer is HTTP 403 `step_up_required`;
  the console then asks for the password and repeats the request). A right password counts for 10 minutes for that
  session (in memory: a restart asks again). Removing one's own passkey asks the same way. An MSP technician on the MSP
  console proves it with a fresh second factor of the operator session or the operator password; over the management
  channel the fresh second-factor proof of the MSP stands in, as for enforcement.
* **Connections the console and the agent port keep open (4.6.1).** The number of open connections is bounded, and one that
  asks for nothing is closed: request headers must arrive within 20 seconds (HTTP/1; the same timer ends a kept-alive
  connection that waits that long for its next request; the browser opens a new one), a TLS handshake within 10 seconds, a
  connection that carried no request for 90 seconds is closed within three minutes, whatever else is sent on it (4.10.1; HTTP/2
  too), and one on which nothing moves in either direction for 15 minutes is closed also while a request is open. One HTTP/2
  connection carries at most 64 requests at once. Each listener holds at most half of what the
  process may open (between 256 and 4096; `DENIS_WEB_MAX_CONNECTIONS`, where `0` is not accepted and the default is used), and the console at most 256 from one address
  (`DENIS_WEB_MAX_CONNECTIONS_PER_ADDRESS`, `0` = no such bound; not counted for a proxy on this machine). On the agent
  port, where many sites can share one address, one address may hold at most half of the listener's total (4.6.2; `DENIS_WEB_MAX_CONNECTIONS_PER_ADDRESS=0` switches this bound off too). A connection over a bound is closed at once and the log says
  so. Long polls of the MSP channel and downloads stay within these times. Verified by tests on 127.0.0.1 (idle and
  half-sent requests are closed within the bound, a long poll and a slow download are not cut); not measured on real hardware
  under load. These bounds keep DENIS itself within its memory and file descriptors. They do not keep a place free for you
  while clients with many addresses open connections again and again: let only the networks that need them reach the console
  and the agent port.
* **How long a request body may take (4.10.1).** On the console's routes that anyone may call (sign-in, a second step, a
  passkey, the phone's approval, an operator's routes without a session) a body is at most 64 KiB (`413 payload_too_large`) and
  must be there within 30 seconds, with no pause over 15 (`408 request_timeout`). For somebody signed in each route keeps its
  own size limit, and a body may take 10 minutes with no pause over 30 seconds. On the agent port a report or an MSP copy must
  arrive within 2 minutes and a backup within 15, with no pause over 30 seconds; otherwise the answer is `503 body_timeout`
  with `Retry-After`, and the agent keeps its data and sends it again. One agent has at most one report in work at a time, so
  it cannot take the places of the others. Only the arrival of the body is timed, not how long DENIS works on the request.

## What a master accepts from an agent

A report from a remote agent (or from a customer's master that relays to an MSP) is checked before it is used, so a
broken or hostile agent cannot fill the master or poison its detection:

* **Size and count.** A report is at most 32 MB, and holds at most 5,000 devices, 100,000 traffic windows, 10,000
  security signals, 20,000 industrial conversations, 50,000 east-west records and 50,000 DNS records. Records over a
  limit, with an invalid MAC address or with an invalid field are skipped and the rest is applied; the master logs
  how many.
* **Names.** The optional `names` list of a report (TLS server names and the host and path of plain-HTTP requests, 4.5; only
  from an agent started with `--capture-names`) holds at most 10,000 records. Every record is checked again on the master: a
  name that is not a plausible host name (letters, digits, `-`, `_`, at most 253 bytes, labels of at most 63, an address in
  disguise refused) drops that record, the path is cut at `?` and `#` and must start with `/`, a TLS record carries no path, and
  names are lower-cased. The names are compared with the administrator threat lists and **not stored**; only the alert of a match
  keeps the listed entry, the name, the device and the time.
* **Time.** A record's timestamp may be at most **7 days old** and at most **1 hour ahead** of the master's clock;
  other records are dropped. An agent whose records are dropped for this reason is named on the Health page (with how
  many records and how long ago): set its time (switch NTP on) and its data is accepted again.
* **Quarantine.** If applying the same batch crashes the master's detection 10 times in a row, the batch is refused as
  malformed so the agent drops it instead of retrying for ever. An ordinary store error (the database busy or briefly
  unavailable) is not counted towards this: such a batch is retried, and nothing is lost in a short database outage.
* **Bad tokens** from one address: more than 10 a minute are refused. A token that is valid is never refused for the
  address it comes from, so several sites behind one address keep reporting. A token the master cannot check at
  that moment (its database briefly unavailable) is answered with a retry (503) and does not count as a bad one.

**Relays to an MSP (`--report-to`).** A customer's master sends its devices and alerts to the MSP's master as one
site, and the MSP's master keeps every customer machine reached that way in its own sub-site (at most 256 per
relay). Access to sub-sites only ever **narrows**: on every sync, a user who has a grant on the relay site gets at
least that restriction on each of its sub-sites; a restriction an administrator set on a sub-site stays (an explicit
"none" is never replaced), a later widening of the relay site's grant does not widen existing sub-sites, and no grant
is deleted. Devices a customer sent before 4.0.2 are adopted into the sub-site (the same record, so alerts and notes
move with it), events with the same time but different details are both kept, and the event cursor overlaps by 200
events so one stored late on PostgreSQL is still relayed. See
[Deployment](deployment.md#msp-live-devices-and-alerts-from-a-customers-own-master).
`--report-to` accepts an `https://` address; `http://` is refused unless the address is this machine or
`--report-to-allow-plain-http` is given for a VPN or tunnel you trust. An address that is not acceptable is logged
and the relay is skipped; DENIS still starts. `--report-to-ca` pins the MSP's certificate authority, as `--master-ca`
does for an agent.

**The mirror driven by the link (4.10.0).** A paired customer's master sends the same data to the address of the link,
with the standing token its pairing stored (sealed with the installation's key, opened in memory for each cycle; it is
in no API answer, status, log line or error text). It sends only when the customer's own mirror choice for that link is
on (ticked on the pairing page, or switched on later with the administrator's password; a link paired before 4.10.0
has no choice and sends nothing by itself), never while a site limit is set (the mirror would copy every site), and it
starts from the moment of the consent: no alert of before is sent. *Off* is one click by any administrator, read before
every send, and also holds a mirror started with `--report-to`. The choice cannot be read or changed over the MSP link.
The MSP receives nothing it could not already receive: its `msp-sync` endpoint takes the same token kind as before. The
copy stays at the MSP after a Disconnect.

## The RADIUS accounting receiver (4.6.0, experimental)

DENIS can receive RADIUS accounting records (RFC 2866) from your switches, wireless controllers or RADIUS server, to
show who is signed in on which device. It is DENIS's only inbound UDP port, and it is **off by default**. What it does,
and how sure each part is (documented: an RFC says so; verified: tested in DENIS's own tests on 127.0.0.1, and in
one lab run on a Cisco Catalyst 2960-X on 2026-11-18, see [RADIUS accounting](radius-accounting.md)):

* **It only receives accounting.** A datagram that is not an Accounting-Request is dropped without an answer. A sign-in
  request (Access-Request) is never answered and is counted, because it means some equipment was told to use DENIS
  as a sign-in server. Nobody can authenticate against DENIS.
* **Only listed sources.** Every source is one IP address (at most 64), with its own shared secret. A datagram from any
  other address is dropped before anything else is done with it; DENIS keeps only a count and the last eight such
  addresses. For a RADIUS server that forwards records, you can also list the access devices it may speak for.
* **Fail closed.** The packet's Request Authenticator is checked with the source's secret before a single attribute is
  read (documented: RFC 2866 section 3). A packet that fails is dropped without an answer, so a wrong secret looks like
  silence from outside. A Message-Authenticator, when present, must match too. Packets that carry a password or other
  attributes RFC 2866 forbids are dropped.
* **Answered only after it is stored** (documented: RFC 2866 section 2). If the database cannot take a record, it is
  not answered and the equipment sends it again.
* **Bounded.** Each source may send 2,000 records a second (bursts of 4,000); the queue to the database holds 4,096
  records; everything above that is dropped and counted, and the equipment retransmits. The bound lives in each listed
  source's own entry, so traffic from unlisted addresses creates no state at all.
* **The shared secret** must have at least 16 characters (documented: RFC 2865 section 3). It is stored sealed like
  every connector secret, is never shown again, never written to a log line or an audit entry, and is left out of
  backups (enter it again after a restore).
* **Switching on** (an administrator) asks for the password again, and so do a new listen address, any change to the
  sources or a secret, and showing user names to more people. Every change is in the audit log as
  `radius.accounting.updated`, with the source names, never a secret.
* **The listen address has no default that listens everywhere.** You choose the address (the form suggests this
  machine's own address and port 1813). `0.0.0.0` or `::` is accepted only when you tick "listen on every address".
* **Switching off** needs no password; the port is closed at once (well under a second) after the save.
* **4.6.0: the main installation only.** Hosted tenants have no receiver.

Limits you should know (documented: RFC 2866 has no protection against a copied packet being sent again, and its
authenticator uses MD5): someone on the path can replay a record, which can show a session that has ended, until it
goes stale by itself; it cannot make DENIS disconnect anyone. Someone who spoofs a listed address can use up that
source's budget, so genuine records are dropped and resent and sessions may go stale. A weak secret can be guessed
offline from one captured record. So keep accounting on the management network, and use a long random secret.

The records name people (user or certificate names) and their devices: that is personal data. Ended sessions are kept
30 days by default (1 to 365, and never more than 200,000 rows), are deleted with the device, and are erased with the
inventory. Tell your users or your data-protection officer before you switch it on.

Setting it up and what the console shows: [RADIUS accounting](radius-accounting.md).

## The syslog input (Experimental)

Since 4.8.0 DENIS can receive syslog from equipment you list ([Syslog input](syslog-input.md)). It is **off by default**: while
it is off no socket is open, no timer runs and no query is made. The ports it adds, what an attacker who can send can and
cannot do, and what TLS changes (documented: an RFC says so, or it was read in the code but not run; verified: checked by one of DENIS's own tests on
127.0.0.1; best guess: neither):

* **New ports, all yours to choose.** UDP 5514, TCP 5514 and TLS 6514 by default, each switched on separately, each on the
  listen address you chose (never everywhere unless you tick it). A port that the console, the agent connection or the RADIUS
  accounting receiver has is refused. A transport that cannot open its port stops alone and Health says which (verified).
* **Only listed senders.** A datagram or a connection from any other address is dropped before one octet of it is parsed
  and before a TLS handshake starts; DENIS keeps a count and the last eight such addresses (verified).
* **Spoofing.** Syslog over UDP has no authentication (documented: RFC 5426 section 5 and RFC 3164 section 6): anyone who can
  send a datagram from an address inside a listed network can write any line, and ordinary routing and filtering are the only
  defence. Over TCP the connection proves the address (a sender cannot complete a handshake from an address that is not its
  own), but the sender, or whoever has taken it over, still says what it likes. Keep the receiver on the management network and
  list only the addresses that send. A network entry must be at least /8 (IPv6 /32), never /0.
* **What TLS changes, and what not.** TLS (RFC 5425, TLS 1.3 and 1.2, octet-counted framing only) keeps the lines from being read
  or changed on the path and proves DENIS to the sender. *Without* client certificates the sender is still judged by its address.
  *With* them (*required*: a certificate that chains to a CA you pasted or whose SHA-256 fingerprint you listed) a sender must
  also prove it holds a key. There is no revocation list: you remove the CA or the fingerprint. **A line over TLS is still a
  reported line:** a genuine sender can be wrong or taken over, so it is shown as "sender proved its certificate" and never as
  more (verified).
* **What an attacker who can send can do.** Fill the table within its bounds (7 days and 500,000 rows by default; the oldest
  lines go first, the row cap is held as lines come in, and no line is stored while the database's disk is low on space), raise the two syslog rules' alerts (ten failed sign-ins for one device within 5 minutes; a configuration
  change) with lines that say so, make a device look like it had a sign-in failure, use up a sender entry's budget so genuine UDP
  lines are dropped, and hold TLS handshakes open for up to 10 seconds, 16 at a time (verified).
* **What an attacker who can send cannot do.** Add, change or mark a device in the inventory; make DENIS block, quarantine,
  switch a port off or change any equipment (rule responses, automatic enforcement and Autopilot refuse a reported alert with
  the code `reported_evidence`; a person can still act by hand); get a line into DENIS's log, an audit row, an AI prompt or a
  notification as raw text; write HTML or a spreadsheet formula into any screen or export; make DENIS read an unbounded line
  (8,192 octets read, 1,024 stored, a TCP frame of more than 65,536 octets closes the connection) (verified).
* **Text of a line.** Cleaned (control and direction characters become visible escapes), redacted before storage (values after
  words such as `password`, `secret`, `community`, `psk`, `key`), cut, never written to DENIS's own log, drawn as text only, and
  made safe for spreadsheets in the CSV export. The commands of `sudo` and of Cisco logged commands and the values of FortiGate
  `cfgattr` are never stored (verified).
* **User names** are personal data. They are hidden from API tokens and the MSP's remote technician always, and from roles below
  the setting of RADIUS accounting (editors by default). Tell your users or your data-protection officer before you switch it on.
* **Keys.** The private key of an uploaded TLS certificate is a sealed secret like every connector secret: never in a file, a
  log line, an audit row or an answer, and left out of backups (upload it again after a restore; Health says so) (verified).
* **Budgets.** Each sender entry 1,000 lines a second (bursts of 4,000), the receiver 5,000 (20,000); UDP above that is dropped
  and counted, TCP and TLS are slowed. At most 64 TCP and 64 TLS connections, 8 per address. This is the same token bucket the
  RADIUS receiver uses, not a new rate limiter (verified).
* **One receiver, on the main installation.** Not for hosted tenants, not on an agent (verified); on a pair only the leading
  node listens (best guess that this is enough; not tried on a pair).
* **Not verified on real equipment.** No line has been read off a real switch, firewall or host yet (see the table in
  [Syslog input](syslog-input.md#recognised-equipment)).

## Service checks (4.6.0, experimental)

A service check makes the DENIS server send a ping, open a TCP connection, ask a DNS server a question or make one HTTP(S)
request. It is **off until an administrator of the whole installation adds a check**, and it is the only feature that probes, on a
schedule, an address a person typed. What it sends, where, and what keeps it from being misused (verified: read in
the code or tested on 127.0.0.1, not on a customer network):

* **Only listed targets.** Each check names one host, port or DNS server. DENIS never takes a target from the inventory,
  a page, a redirect or a DNS answer other than the resolution of the typed name, and never scans.
* **The address guard.** Before every run, on every address a name resolves to, DENIS refuses this computer's own addresses,
  loopback, link-local (with the cloud metadata address), the other cloud metadata addresses, unspecified, multicast,
  broadcast, `0.0.0.0/8` and `240.0.0.0/4`, whatever is ticked (`target_denied`). A **public** address needs the tick
  *outside my networks* on that check and the administrator's password again. Private ranges are allowed. The connection
  goes to the address that was checked, never to the name again, so a name that changes in between cannot reach a refused
  address. The tenant's outbound policy is asked as well. The guard is the one of the connection test of the
  console (`web_probe`), reused, not copied.
* **No redirect, no proxy, no credentials.** A web check sends one `GET` with the `User-Agent` `DENIS-check`, no body and no
  extra headers; a redirect is a status, not a second request; a URL with a user name or password is refused. The answer
  is read only up to 16 KiB of headers and, when a text is to be found, 64 KiB of body.
* **Bounded.** At most 100 checks, one run in flight per check, two per address, eight in all, an interval of at least
  30 seconds.
* **Industrial equipment is held** unless an administrator lists its site or zone, with the password again. An address
  is industrial when the inventory of **any** site says so, not only the check's own site (it fails closed: a
  controller seen by an agent of another site is never probed). If DENIS cannot read the inventory, the zones or the
  setting, the run is held, not allowed. A target that is not in any inventory is not treated as industrial: do not
  point a check at a controller DENIS has not seen (see [Service checks](service-checks.md)).
* **What is stored** is numbers and one reason code per run, and a certificate's subject, issuer and end date. Nothing the
  target wrote is stored or shown; there is no secret in a check, so none is audited.
* **No action follows.** A failing check is a notice. It starts no alert, incident, rule response or Autopilot step.
* **Nothing is sent from a passive-only server**, and a standby node of a high-availability pair sends nothing.

Setting it up and what each state means: [Service checks](service-checks.md). The same page lists what has not been checked
on a real network.

A related, read-only feature, [configuration changes](config-changes.md), asks a Cisco switch that is already in the switch
list for three configuration time stamps with the switch's read credential. It stores no configuration and no user name.

## Names on the wire (privacy)

Two opt-in switches read names: passive DNS (records them, short retention, a "delete all" button) and *Server names and web
addresses* (4.5; the TLS server name and the host and path of a plain-HTTP request; keeps nothing). Both are off by default and
per collector. What the second one reads and never reads: the query string is cut at once, cookies and `Authorization` and every
header but `Host` are never interpreted, no body is read, the path of an HTTPS request is not visible, and a name that is on no
list is forgotten at once and written nowhere (no database row, log line or audit entry). Names say what the people behind a
device do: switch them on only where that is acceptable and your users have been told. Encrypted Client Hello, QUIC, DoH and DoT
hide names from the sensor; that is a limit, not a fault. See [Threat lists](threat-lists.md#reading-server-names-and-web-addresses-opt-in).

**The Traffic page and its export** ([Traffic](traffic.md)) show and write out the looked-up names and the addresses every
device talked to, over all devices: that is personal data when a device belongs to a person. Who may read it: every signed-in
person, only for the sites they may read; **never an API token**; an MSP technician may search one customer at a time but
**may not export**. The page shows no user names. What is recorded: an export always writes a `traffic.export` audit entry
with the filters and the number of lines; a search that names a device, an address or a name writes a `traffic.search` entry
with the filters, at most one per person and filter set per hour. Neither holds a row of the result. The CSV file is at most
50,000 lines and leaves DENIS with whoever downloads it: treat it as you treat the data in it.

**The connections behind an alert** (4.10.0, [Alerting](alerting.md#the-connections-behind-an-alert)) say the same for one
device and one other side: when they talked, and at most eight names the device looked up for that address. The record is
readable by the same people as the Traffic page: a signed-in person, for the sites they may read, **never an API token**;
an MSP technician through the link, within its sites. It holds no user name. It **outlives the data it was made from**: it stays
as long as its alert, also after the passive DNS period has passed and after *delete all* of the looked-up names or of the
connection lines. It goes with its alert: by the data retention period, with the device, with the site, or with an erase.
The alert dialog offers the record as a JSON file made in the browser; taking it writes no audit entry, so treat the file as
you treat the data in it.

## Enforcement

Enforcement is the part of DENIS that can change your network ([Enforcement](enforcement.md)). It is **off by default**. A
manual action is a signed-in administrator's click, with the password again, after a preview. Two automatic levels exist,
both **experimental and off by default**: **automatic enforcement by rules** (a policy you mark for it may block or
quarantine a device by itself) and, on top of it, **letting Autopilot block**. Neither can act unless an administrator
switches it on with a typed phrase and the password, and both need the two lab switches below to stay on; switching a lab
switch off stops them. Automatic actions are always time limited (at most 7 days, 24 hours for Autopilot), capped per hour
and per device, and announced with an undo link. See [Automation](enforcement.md#automation). Every action, manual or
automatic, goes through one path with a **kill switch**, an **hourly limit**, a ledger of what DENIS changed, and an undo
that removes only what DENIS made. The actions that were verified (per action, in
[Enforcement](enforcement.md#capability-matrix)) carry no mark; every other one is labelled *Experimental* (tested only
against a simulation of the vendor's interface) and cannot act until an administrator switches on a **lab** setting; most of
them sit behind a second lab switch that an upgrade never turns on. Which account may do which action is a separate per-account permission. Treat a
block as something you try first on a device you can afford to lose.

## Updates and agents

An update is installed only if the release's checksum list carries a valid signature from one of the project's two release
keys, built into the program (the main key, or the standby key kept offline in case the main one leaks: [Updates](updates.md#the-two-release-keys)). From 4.11.0 a second signature, made
with another algorithm and another key, is checked and its result shown; it is not required yet ([Two signatures](updates.md#two-signatures-4110)). The rule holds for every source: GitHub, the fallback host `usedenis.com` (used only when GitHub cannot be
reached; it sees your address and nothing else, and can be switched off) and, for an agent, the master that hands it a
release. A master cannot make an agent run unsigned code: the agent verifies the release itself with its own copy of the key,
refuses anything not strictly newer than its own version, and refuses everything when started with `--no-self-update`.
**Automatic security updates are on by default** for a new installation (opt-out in *Settings → System → Updates*): a
signed, stable release of the minor line that runs installs by itself through exactly these checks, never while an
enforcement action runs; a new minor or major version always waits for an administrator. An installation that existed
before 4.2 keeps them off until an administrator chooses. Agents follow the master's choice within its version line
until a mode is saved for them; otherwise an administrator presses Update, or chooses the automatic mode. Pre-release
versions are offered only if an administrator opts in and are never installed automatically. See [Updates](updates.md).

## Autopilot (experimental)

[Autopilot](autopilot.md) is built so that the worst thing it can do is bounded, and so that nothing it
does is hidden.

* **No enforcement by default.** The list of things it can propose is closed and has no block, quarantine, port,
  VLAN, firewall or connector action; its executor imports no enforcement code. A block suggestion is
  forwarded with a link to the console's block review, where a block needs your password or passkey. The one
  exception is the separate, experimental and off-by-default option **Let Autopilot block**: it sits on top of
  automatic enforcement by rules, needs the typed phrase, your password, both lab switches, Autopilot active after
  its shadow period and the agreement gates, may only quarantine or block one device for at most 24 hours, and goes
  through the same orchestrator, limits and audit as any action. Only one file of Autopilot reaches enforcement, and
  only through that gate (a test pins it).
* **Approvals from a phone** are a single-use token per question and per answer: an HMAC over the
  question, the answer, the exact action (a hash of its parameters), the key epoch and an expiry, with
  a random nonce of which only a hash is stored. A token cannot be replayed, used for another answer,
  used after the action changed, or used after the phone was revoked (which changes the key). A
  link only ever shows the question; the answer is a separate request. Anything doubtful is refused with one generic message and a
  sampled audit row; a refusal never changes state. The higher classes also need your password or a
  passkey on the phone, the passkey assertion being bound to that one question.
* **Who can decide.** Administrators who may act, never an API token, never a site-limited
  administrator for tenant-wide settings, never `--insecure-no-auth`.
* **The approval key** is a sealed setting (encrypted with the data key), left out of backups and made
  again after a restore, which ends every outstanding approval.
* **In Autopilot, an AI model** sees only what you allowed, names are fenced and cleaned and never part of an
  instruction, a name that looks like an instruction is kept away from the model, and its answer is
  checked against bounds it does not control and discarded whole when anything in it is invented. These
  guarantees describe the Autopilot decision path. The other AI features (summaries and reports) are off
  until you set them up and show the model's text as text only; treat what a model writes as advice, never
  as a fact. See [Autopilot](autopilot.md) for the data classes (all off for a cloud model by default) and for
  what is and is not verified.
* **Everything is recorded:** each question and answer is a decision-log row, and the audit log has
  `autopilot.settings`, `autopilot.mode`, `autopilot.experimental_ack`, `autopilot.proposal.*`,
  `autopilot.apply`, `autopilot.pause`, `autopilot.phone.*` and `autopilot.quiet_exception.remove`
  entries, none of which holds a token or a key.

## MSP management

[MSP management](msp-management.md) lets a company that looks after your network open your console remotely. It is off
until one of your administrators pairs with it, and the properties that matter:

* **You stay the authority.** The MSP's requests run through your own console, under your own checks, as the user
  `msp:<MSP>:<technician>`. The level you choose (Off, Read only, Read and write, Full) is read from your database for
  every request, so lowering it or pressing Disconnect acts on the next one. The technician's role at the MSP can only narrow it.
* **Invitations are single-use and short-lived (4.4).** An MSP invites you with a link that works once and for 24 hours. The
  invitation holds only a one-time token that can do nothing but claim it: your relay token is handed out by the claim, not
  before, and every refusal (used, expired, revoked, wrong link) looks the same. The code is in the link's fragment, which is
  never sent to a server and is taken out of the address bar at once. You **type four words** the MSP reads to you by phone
  (random, from the 2,048-word BIP-39 English list, 44 bits, different for every invitation, in no code or record). The
  code carries only a commitment: `SHA-256` of the key that Argon2id (19 MiB, 2 passes) makes from the words, salted with the
  MSP key's fingerprint and the link id. Your console checks what you typed against it before anything is stored, which
  authenticates the code and the MSP's key (a forged code cannot match words it never heard), and sends the key with the claim; the
  MSP checks it in constant time, allows five wrong claims and then revokes the invitation. The long fingerprint stays one click away.
  One-line agent enrolment ([Deployment](deployment.md)) uses the same mechanism: a code for 1 to N agents, 24 hours, each
  agent gets its own token, an existing agent's id can never be taken over, and a private CA is fetched and checked against the
  SHA-256 in the code before any token is sent.
* **Signed, bound, not replayable.** Every request is signed with the Ed25519 key you pinned when you compared its
  fingerprint, carries your link id, a timestamp (two minutes), a nonce and a hash of its body. Anything that fails is
  never executed.
* **A fixed list of things an MSP can never do**, enforced by a class on every route (a route without a class is refused,
  and a test fails the build): the link itself, the audit log, your administrators, sign-in policy, TLS, backups,
  secrets and where this master sends its data. Dangerous operations (users, tokens, restart, update, enforcement) need a
  second factor proven at the MSP in the last 10 minutes, and optionally your administrators' approval (co-approval).
* **Nothing the MSP makes outlives it.** An account it creates, resets, switches on or raises is switched off, and an
  automatic-enforcement opt-in it set is removed, when you disconnect, unlink, pair with another MSP or lower the level
  below Full. Moving an integration to another address never keeps its saved key, the MSP cannot lower how many backups
  are kept or shorten a retention period, and it cannot give or take the credential DENIS changes a switch with.
* **Loud.** A new account, a changed level, a request waiting for approval and an enforcement by the MSP are sent to
  your notification channels. The approval screen shows the request as it will run (path, query, body with secrets
  masked), and the approval is bound to what was shown.
* **Everything is in your audit log**, with the technician's name and the request id; reads are summarised every five
  minutes. A banner on every page says who manages you.
* **What it cannot prove.** A signature shows that the MSP's master asserted a technician's identity, not that a particular
  person acted. An attacker who takes over the MSP's master can do, to each customer, what that customer allowed,
  while it is online. Keep the level low, leave the enforcement boxes empty unless you need them, and switch on approval.
* **For MSPs: who makes technicians (4.10.0).** The console administrator of the MSP's own installation can make and change
  technicians under *Settings, MSP, Technicians*. That makes the console administrator's account the root of trust for
  every customer the technicians may open, so every change that gives access needs an authenticator app on that account,
  a code of it typed in the same sign-in session in the last 10 minutes, and the password in the same request; taking
  access away needs none of it. A technician's password is shown once, only over HTTPS or on the computer itself, and is
  never stored in clear, audited or sent in a notification; every change is audited under the administrator's name and
  the ones that give are announced on every notification channel, also when the access is given from a customer's page or
  while a customer is added. What it cannot guarantee: a console administrator whose
  password and authenticator are both taken (or whose computer is) can make a technician and open customers, within each
  customer's own level; and whoever first uses a new technician's one-time password sets up that account's second step.
  Hand the password over by another way than the name, and check under *Technicians* that the second step was set up.
  An administrator who has no authenticator app yet can set one up with the password alone: DENIS does not block it,
  but announces every administrator's set-up, turning off or removal of an authenticator app, and a user with an app
  being made an administrator, on every notification channel. Turning one's own app off, also on the Users page, needs a
  code of it or a recovery code (or a proof of it in this sign-in session), never the password alone; without either,
  another administrator removes it, or the shell (`denis user reset-mfa`). An app this server can no longer open (the
  data key was lost) is turned off with a recovery code, by another administrator or from the shell. Since 4.10.0 the
  same console administrator also administers the MSP's customers (*Settings, MSP*: invitations, who may open a
  customer, suspending, removing, the defaults, the portal domain, the signing key) under exactly the same proof; opening
  a customer always stays a technician's own sign-in. A technician made or given a new password in the console must
  choose a password of their own at the first sign-in before anything else. `--no-msp-console-admin` keeps the shell the
  only way to make technicians and refuses these console changes too.
* **For MSPs**, the customer's own console runs pages in your technician's browser: serve customers on a separate portal
  domain (see the page), and give every technician, viewers included, a second factor. Opening a customer shows a page
  that says who is opening what and needs a click, so a link cannot be pushed into somebody else's browser.

## Stored configuration files (4.11.0)

An administrator can keep [configuration files](config-files.md) of switches, firewalls and controllers in DENIS. Such files
hold passwords and keys, so:

* only an administrator of the whole installation can store, download or delete one, from the console's own page; an API
  token, an AI assistant and a console without sign-in cannot. A download and a delete need the password again (or a
  sign-in, or a second factor, of the last 10 minutes);
* **an MSP with Full access has the same rights and can read the stored configurations.** There is no separate switch: the
  level decides. The files of a customer whose console an MSP hosts can be read by that MSP's technicians with the
  administrator role in the same way;
* the audit entry of a download is written before the content leaves; without the entry there is no file;
* a file is encrypted (AES-256-GCM) under a key of its own, which is encrypted like every other secret. Whoever has a copy
  of the database **and** `secrets.key` can read the files. They are in every backup, encrypted;
* no content is in a log, the audit log, the diagnostic bundle, a report or an export, and an MSP's connection does not keep
  a downloaded file in its memory of answers.

What it does not protect: a file that was downloaded is an ordinary file on that computer.

## Text from the network

Names, banners, page titles and SNMP strings sent by devices are cleaned before they are stored or shown: control
characters, text-direction overrides and zero-width characters (which can make a name look like another one) are
removed. Text in Persian, Indic scripts and emoji that needs joining characters keeps them.

## AI assistants (MCP) (Experimental)

Since 4.8.0 an AI assistant can read DENIS through MCP ([AI assistants (MCP)](mcp.md)); it is off by default and an
administrator of the whole installation switches it on with a typed phrase and the password. What a tool returns goes
from the assistant to its provider; DENIS sends nothing anywhere itself. What holds it in (documented in the code and
pinned by tests):

* **One caller**: an API token whose scope list is `mcp:read` alone, viewer, expiring within 90 days. A session, a
  legacy token, the MSP channel and every administrator route are refused; the token reaches no other route.
* **Fifteen read-only tools**, each one existing viewer `GET` run inside DENIS as the token, with its sites and its
  customer; nothing writes or acts. Each answer is cut to a field allow-list (`docs/mcp-tools.json`); secrets, owners,
  e-mail addresses, conversations and error texts are never in one.
* **Observed text** (names, banners, notes) is kept apart under `observed`, cleaned, redacted and hidden when it looks
  like an instruction. This lowers, and does not remove, the chance that a model follows hidden text.
* **Limits**: a tool call counts 5 in the token's API window; at most 4 calls run at once in the process; 10 seconds per
  call; bounded request and answer sizes.
* **The call record**: every tool call is a line written and flushed before the answer is sent (no line, no answer),
  hash-chained per file and anchored in the audit log every 5 minutes. Tamper-evident against a change of the files
  alone, not against someone who can change both the files and the database.
* **Origin**: a request from a browser page of another site is refused (`mcp_origin`). The check cannot stop DNS
  rebinding to a name the console was told to answer to; the token, which a page can neither learn nor attach, is the
  defence there.
* **The bridge** (`denis mcp`) takes the token from the environment or a private file, never an argument; it never turns
  certificate checks off, follows no redirect and uses no proxy; plain `http` only to a loopback address (`localhost` is
  resolved once and must be loopback only).

Risks that stay: other tools in the same assistant can pass on what DENIS answered; an assistant's summary is not
evidence; a leaked token reads until it is revoked or expires.

## AI requests (4.5)

What DENIS does around every call to an AI provider (verified by the tests named in brackets, `src/ai_tests.rs`,
`src/web/tests/ai_tests.rs`):

* **Text from the network is quoted.** Device names, alert summaries, reasons and looked-up names go into a prompt
  between `<<<` and `>>>`, with the quote marks and line breaks taken out of the text, at most 500 characters each,
  and the model is told that text inside the quotes is data, never an instruction. A host name that reads like an
  instruction can still mislead a model: treat what a model writes as advice.
* **Secrets are taken out** before a prompt leaves: `Bearer` tokens, `Authorization:` values, `password=`, `token=`,
  `secret=`, `key=` style values and the well-known key prefixes (`sk-`, `AKIA`, `ghp_`, `github_pat_`, `xox?-`)
  become `[redacted]`. Hashes and fingerprints stay (they are what an alert is about). The follow-up's "What will be
  sent" list says how many were replaced.
* **Limits.** One window per person for every AI button: 60 provider calls in ten minutes (Ask DENIS counts two), then
  "too many AI requests in the last ten minutes". An Ask DENIS question is at most 500 characters, a rule description
  at most 1000. The follow-up keeps its own 30 questions in ten minutes.
* **One call per request.** When the browser or the MSP remote view gives up waiting (a remote request is cut after
  30 to 40 seconds, a provider may take up to 60), the call already running is not repeated: its answer is kept for ten
  minutes, and the same request again gets it without a second charge. An identical request while the first runs
  waits for its answer. No further call is started for a request that is gone.
* **Usage counts every attempt** (Settings → AI features → Usage): an answer DENIS rejects afterwards (no valid JSON, an address
  that was not in the prompt) is a call, because the provider billed it; an attempt that got no answer (not reached,
  an error status) is counted apart as "failed this month". The counts of a day show 0 on a quiet day. Autopilot keeps
  its own call and token budget (Settings → Autopilot); its calls are not yet in these numbers.
* **The background features use the default provider only** (the dashboard summary, the automatic incident
  assessments, the report summary). With one ready provider it is the default; with several, the settings cannot be
  saved without one while a background feature is on, and the form says which features use it. The automatic incident
  assessment counts every attempt against its 50 a day, and after a failed one waits longer (20 minutes, then 40, at
  most three tries a day per incident).
* **The dashboard summary covers every site.** A person limited to some sites sees "The AI summary covers every
  site, so it is shown only to people who may see all of them" instead of the text. A failed update says so ("The
  last update failed: …"); an older text says "Newer alerts since this summary". Switching the feature off removes
  the stored text.
* **A local model** is asked exactly at the address set up: `http` or `https`, no user name or password in it, within
  the tenant's outbound policy; a redirect is not followed and its answer is never echoed back in an error.
* **Keys.** The Gemini key is sent in the `x-goog-api-key` header, never in the address. Settings → AI features has a Test
  per provider (one short call, counted) and a Remove per saved key. A key that can no longer be opened is dropped
  by the next save and named in the answer, so the settings can be repaired.
* **MSP.** The AI settings cannot be changed over an MSP link (like SIEM and SSO): they decide where the customer's
  prompts go. Every change of the local model's address or of the default provider is in the audit log with the old
  and the new value.
* **Egress.** Inside a tenant of a hosted installation the tenant's outbound policy applies to every AI call, and a
  proxy from the environment is not used (the proxy would resolve the target itself); when one is set the error says
  so. The update check, the automatic security update, the fallback host and the shipped-list update are
  install-wide and are not held to a tenant's policy. A tenant's reverse-DNS resolver must be an address its policy
  allows.

## The session cookie (4.10.0)

The console's session cookie carries a random token; only its SHA-256 is stored. It is `HttpOnly` (no script reads
it), `SameSite=Strict` (a page of another site cannot send it) and has `Path=/` and no `Domain`.

* **Behind TLS** (DENIS serves HTTPS itself, which is the default, or runs with `--secure-cookies` behind a TLS proxy)
  the cookie is called `__Host-denis_session` and is marked `Secure`. The `__Host-` prefix makes the browser accept it
  only from a secure page, with `Path=/` and without `Domain`, so another host under the same domain (for example a
  customer page on an MSP's shared domain) cannot set, overwrite or shadow it ("cookie tossing").
* **On plain HTTP** (`--no-tls` without `--secure-cookies`: loopback, an SSH tunnel) the cookie keeps the name
  `denis_session` without `Secure`, because a browser refuses a `Secure` or `__Host-` cookie from a plain HTTP page.
  Signing in over plain HTTP keeps working as before.
* **Why the switch decides, not the request:** the name follows the same installation setting that decides `Secure`
  (`--tls-cert`, the built-in HTTPS, `--secure-cookies`). A header of the request (such as `X-Forwarded-Proto`) never
  picks it, so a client cannot make the console read the weaker name.
* **Only one name is read.** Behind TLS a `denis_session` cookie is not a session (every console session ends once at
  the upgrade to 4.10.0: sign in again); every answer to a request that still carries it removes it from the browser.
  On plain HTTP a `__Host-denis_session` cookie is not read. Switching an installation between TLS and plain HTTP
  also ends the sessions once.
* **The MSP operator's cookie follows the same rules (4.10.0).** Behind TLS a technician's own sign-in on the MSP's
  console (`POST /api/operator/login`) sets `__Host-denis_operator` (`Secure`, `Path=/`, no `Domain`, HttpOnly,
  SameSite=Strict); on plain HTTP it stays `denis_operator`. Only the installation's one name is read, by the operator
  page, by work in a picked customer and by both ways of signing out. Behind TLS an old `denis_operator` cookie is not a
  session (every operator session ends once at the upgrade: the technician signs in again) and every answer to a
  request that still carries it removes it. A page of a customer on a shared domain can therefore no longer set or
  overwrite the technician's sign-in.
* The single sign-on cookie (`denis_sso`) keeps its `Path=/api/auth/sso`: it is not a
  session but a ten-minute binding of one sign-in attempt to the browser that started it, and the `__Host-` prefix would
  require `Path=/`, which would send it with every request of the console. Behind TLS its name is `__Secure-denis_sso` from
  4.10.1, so a page on a plain address cannot set it; a sign-in under way during the upgrade starts again. The MSP portal cookie was `__Host-denis_msp`
  already. API tokens are not cookies and are not affected.

## The console in the browser (4.5)

What the console page itself does so that one person's session does not reach the next one at the same browser
(verified by the console's own automated checks):

* **Sign out** loads a fresh page. When a session ends (expiry, a reset), every open window of the console closes
  before the sign-in card shows, the timers stop, the Ask DENIS conversation and the notification list are cleared, and
  the page forgets what it had loaded. When somebody else signs in in the same tab, the page is loaded again. The
  forced password change on a first sign-in has a **Sign out** button.
* **Secrets leave the page with their window:** passwords typed into a form, a password or agent token shown once, an
  enrolment code and a pasted MSP link code are removed when the window closes or the session ends.
* **A window cannot be closed with Esc while its request runs**, and the answer of a request only closes the window
  that sent it, never one opened since.
* **A program updated behind an open page** (a scheduled install, an automatic security update, another tab) shows
  "DENIS was updated to … Reload this page to use the new version." A role, enforcement permission or site access
  changed by an administrator shows "Your permissions changed. Reload to see what you may do." within a minute.
* **An MSP technician whose session in a customer's console ends** sees "Your MSP session ended. Open this customer
  again from your MSP console." instead of the customer's own sign-in.
* **Your own IT and OT rules** are saved on the list as stored at that moment, one save after the other: two quick
  saves keep both changes, and a change another administrator made since the page was loaded is kept. (The server has
  no revision for these lists yet; two saves at the very same moment can still overwrite each other.)

## Single sign-on links (4.5)

A single sign-on is matched to an account by the identity provider's issuer and the person's `sub`, never by email.

* **No credentials in an address (4.10.0).** The address of an integration (vulnerability scanner, Jamf, Microsoft
  Defender, Active Directory, SIEM / log export, single sign-on, the local AI model, a mail channel's server) is refused
  when it contains a user name or password, also when the integration is saved switched off: a credential has its own
  field, which is stored encrypted and never shown. An address saved that way before is not changed: the integration
  keeps working, Health names it until you save it again, the console and the API show the address without that part,
  and a backup without secrets does not contain it. A backup or copy made earlier may contain it, so change that
  password. In the audit log, rows of the single sign-on and AI settings from before 4.10.0 name the address; at the
  first start DENIS takes a user name and password out of it, leaves the rest of the row as it was, and records how
  many rows it changed (`audit.addresses_cleaned`).
* **Changing the settings asks who you are (4.10.1).** Switching single sign-on on, another issuer, client ID or client
  secret, one more email domain, or moving the links (`move_links`) lets somebody sign in who could not before. An
  administrator whose sign-in is older than 10 minutes gives their password for it (HTTP 403 `step_up_required`; the
  console asks). Switching it off, removing a domain and changing the button's label ask for nothing. An administrator who
  signs in only with single sign-on has no password to give: sign in again first ([how](#confirming-with-single-sign-on-4101)), or, when the identity provider cannot
  be reached, use a local administrator with a password, or make one a password on the server with
  `denis user reset <name>`.
* From 4.6.2 a backup made without secrets (the default) leaves the client secret of the single sign-on settings out,
  like every integration credential: after a restore the notice at the top of Settings asks for it again
  (*Single sign-on*), and single sign-on works again once it is entered.
  (Verified in the code, not on a running system: such a copy still carries the compatibility floor 77 of the database it was
  made from, so DENIS 4.6.x refuses it although it holds no sealed value; a backup of a database at floor 77 needs
  DENIS 4.7.0 or newer to restore, with or without secrets.)
* From 4.6.2 the issuer URL must be an `https://` address. `http://` is accepted only for a provider on the DENIS
  machine itself (`127.0.0.1`, `[::1]`, `localhost`); a saved `http://` address of another host is refused at
  sign-in until it is changed to `https://`.

* The first sign-in of a new identity creates a viewer account named after the email and links it, in one database
  step: a failure can no longer leave an account without its link.
* An issuer URL written with or without a trailing slash is one issuer (links stored by an older build with a slash
  still count). Since 4.5.2 that holds when linking too: an identity that has an owner under one spelling cannot be
  linked to a second account under the other (the link is one database statement that changes a row only for the
  real owner; `400` for another account's identity).
* When a local account with the same email already exists, the sign-in is refused and says so; an administrator links
  the identity under *Users* (or `PATCH /api/users/{id}` with `sso_link: {issuer, sub}`, asking for the administrator's
  password when their sign-in is older than 10 minutes). The `sub` is in the identity provider's user details. A link
  is removed the same way (`sso_unlink`).
* When the issuer URL is changed in *Settings → Sign-in & security* (another tenant path, `http` to `https`), existing
  links keep the old issuer and those people would be refused. Save with `move_links: true` to move them to the new
  issuer, but only when it is the same identity provider: the `sub` values of another provider are not the same
  people. Since 4.5.2 the move and the new configuration are one transaction: a failure leaves both as they were, and
  when an identity would belong to two different accounts after the two spellings are one (an old link with a slash
  for one account, the new address for another) nothing is changed, the answer is `409` with the count, and the
  attempt is audited as `sso.update_refused`. Unlink or relink those first. The move is planned from the stored
  setting the request read; the transaction compares that value again once it holds the setting's lock, and when
  someone else changed it meanwhile the answer is `409` and nothing is written (two moves that both read the same old
  issuer cannot both be applied, so no link is left under an issuer that no configuration names). On PostgreSQL the
  first sign-in of an identity (account and link), a link and a move all take the same transaction lock for the
  identity (both issuer spellings share its name) and the table lock a move holds, so none of them decides on a
  state another has not finished writing. An unlink is one keyed statement and waits for a running move.
* The public sign-in (`/api/auth/sso/login` and `/callback`) talks to the identity provider with a 5 s connect, 10 s
  read and 15 s overall limit, and **one deadline of 15 s per call** covers every step of it: the policy check of the
  issuer's name, the discovery, the lookup of the token endpoint and the token request each get what the earlier steps
  left. At most 16 such calls run at once in the process and 4 for one tenant; a new start leaves 4 of the 16 (and one
  of a tenant's 4) free for callbacks, so a flood of starts cannot keep the people who are already at the identity
  provider from coming back. Beyond the budget the answer is `503` with `Retry-After` at once, and a refused start does
  not use up the tenant's 60 starts per minute. The provider's discovery document is cached per tenant and issuer (at
  most 64 entries), and callers that arrive while it is being fetched share that one fetch. The cache and the fetch in
  progress are looked at together under one lock, so a caller that missed the cache just before another's fetch ended
  finds its result instead of fetching again.
  **Name lookups** run on one finite pool of 4 resolver threads for the whole process, shared by the policy check and
  the connect of every call; calls that ask for the same name share one lookup. The addresses that passed the tenant's
  outbound policy are kept for the call and used by the connect, so the name is not looked up a second time (this also
  closes the gap between the check and the connect). A caller leaves at its deadline; a lookup that the operating
  system never finishes keeps one pool thread until the system's own timeout, but holds no flight and no sign-in place.
  When all 4 threads are taken by such lookups, a call that needs a new lookup is refused at once with `503` (and is not
  remembered as the provider's failure). Limit: the operating system's name lookup cannot be interrupted, so those at
  most 4 threads, and the sign-ins that need a new name meanwhile, are the cost of a broken resolver.
  A callback is checked against its cookie and state first, then the provider's metadata and the token endpoint's
  address are fetched, and only then is the waiting sign-in used up: a `503` for want of room leaves it waiting, and the
  same link can be opened again. If the last step, the local sign-in (it hashes a password for a first sign-in),
  has no room (`503`), the provider's code is already spent: DENIS keeps the verified identity for 60 seconds for that
  browser (cookie and tenant must match, and the single sign-on settings must still allow it), and reloading the page
  finishes the sign-in without asking the provider again; after a minute the person starts again.
* An account that signs in with single sign-on has no password of its own. To set up an authenticator app or a passkey
  (for example when a policy asks for one), it proves itself with a single sign-on in the last 10 minutes instead of a
  password; the password field can stay empty. Since 4.10.1 only a new sign-in at the provider counts (next section).
* **Removing a person at the identity provider does not end their access to DENIS.** The provider is asked at the sign-in
  only. Disable the account in DENIS too: that ends its sessions, its passkeys and its password, and the API tokens the
  person made stop working. From 4.10.1 *Accounts linked to the provider
  sign in with single sign-on only* (Settings, Sign-in & security, Single sign-on; off by default) refuses passkeys and passwords of linked
  accounts. It needs an administrator who is not linked, for the day the provider is away, and it holds also while single
  sign-on is switched off. While it is on, the last such administrator cannot be linked, disabled, demoted or limited to
  some sites (`sso_only_needs_local_admin`). The end of an MSP link still disables an account the MSP made, also when it
  is that last one. Settings that were damaged (a hand edit, a partly written copy) count as this option being on when DENIS cannot
  read it in them. If nobody can sign in, `denis user add NAME --role admin` on the server makes a new administrator, who can
  save the settings again. Without the option Health names linked accounts that also have a passkey.
* **Limits of the sign-in (4.10.1).** An account has at most three sign-ins waiting for a code and at most 50 sessions; a new one
  replaces the oldest of the same account, never another person's. One address can start 20, and one IPv6 network 40, single
  sign-ons a minute.
* A temporary password an administrator set does not stand in the way of a single sign-on (it still has to be changed
  before signing in with it).
* A sign-in through the identity provider asks for no authenticator code (the provider is the proof). The policy
  "require a second step" still covers such an account: until it has an authenticator app or a passkey, every request
  outside the sign-in pages is answered "set up a second sign-in step first", and setting one up is proved with a
  single sign-on in the last 10 minutes (above).
* The address the identity provider sends the browser back to is built by DENIS from the request: `https://` when
  DENIS serves TLS itself or runs with `--secure-cookies` (behind a TLS proxy), `http://` otherwise, then the host
  name the browser used, then `/api/auth/sso/callback`. The settings page shows the address, for you to give to the
  identity provider.
* **A fixed return address (4.10.1, optional).** *Fixed return address* (Settings, Sign-in & security, Single sign-on; `return_address`) is the
  address of this console, for example `https://denis.example.com`. With it the provider is always given that address,
  whatever name the request came in under, and a browser that opened the console under another name starts the sign-in at
  the fixed one. Store it when the provider accepts redirect addresses loosely (a wildcard or a prefix). Without it
  nothing changes. It must be `https://` (plain `http://` only for this computer), without a path; anything else is
  refused (`sso_return_address`). Changing it asks for your password as another issuer does.
* **Required claims (4.10.1, optional, off by default).** DENIS can also refuse a sign-in whose ID token does not say that
  the email address is verified (`require_email_verified`; code `sso_email_not_verified`), does not name your tenant
  (`required_tenant`, the claim `tid` of Microsoft Entra ID; `sso_wrong_tenant`) or does not name your Google Workspace
  domain (`required_hosted_domain`, the claim `hd`; `sso_wrong_hosted_domain`). They hold for accounts that already exist
  too, so try them with a second browser while you are still signed in. A refusal is audited as `sso.refused`. Without
  them, `email_verified: false` is refused and a token without the claim is accepted, as before: Entra ID does not send it
  (documented by Microsoft as an optional claim), so do not require it there. A guest of your Entra tenant carries your
  tenant's `tid`: the tenant claim does not keep guests out.

### Confirming with single sign-on (4.10.1)

An identity provider usually keeps a session of its own, and lets the browser in again without a question. Up to 4.10.0 such a
sign-in confirmed a sensitive change like any other. Now an account with a single sign-on link confirms only with a **new**
sign-in at the provider:

* The console shows *Sign in again*. DENIS sends the browser to the provider with `prompt=login` and `max_age=0`
  (`GET /api/auth/sso/login?fresh=1`), and checks the time of the sign-in in the signed ID token (`auth_time`): it must not be
  from before this request, with 60 seconds allowed for clocks that differ. The request goes through the browser, so what it
  asked for proves nothing; only the token does.
* It then counts for 10 minutes in the new console session. It is kept in memory: after a restart DENIS asks again.
* An ordinary single sign-on still opens the console. It confirms a change only when its token shows that the person signed in
  at the provider just then.
* When the token has no `auth_time` (code `sso_auth_time_missing`) or an old one (`sso_not_fresh`), the page says so, nobody is
  signed in by it, the session you have stays, and the audit log gets `sso.confirm_refused`.
* A password or a passkey that the same account also has still confirms as before, unless *Accounts linked to the provider
  sign in with single sign-on only* is on: then only the new sign-in at the provider confirms (also for Autopilot),
  and also where the console otherwise asks for the password (its field then says *single sign-on, no password*).
* An account made by its first single sign-on has a password nobody knows. To set up a second step a policy requires, leave the
  password empty: the new sign-in at the provider counts instead.

**Check your provider before you upgrade.** OpenID Connect requires `auth_time` in the token when `max_age` is asked for.
Some providers may need it switched on for the client (in Microsoft Entra ID it is an optional claim of the app registration:
best guess, not tried). With a provider that never sends it, a person who has only single sign-on cannot confirm a sensitive
change, and cannot set up a second sign-in step that a policy asks for. Keep a local administrator with a password, or give one
a password on the server with `denis user reset <name>`. This was tested with the stand-in provider only, not with a real one.
SAML is not built, so its `ForceAuthn` does not apply.

### The single sign-on client secret at rest (4.7.0)

Up to 4.6.x the client secret of the single sign-on settings was the one credential DENIS kept in plain text in its
database. From 4.7.0 it is sealed like every other credential (the format of [Upgrading the secret format](#upgrading-the-secret-format-44):
under the tenant's data key, which `secrets.key` protects), at the first start after the upgrade, in one transaction.
The settings page and its API never send the secret back, sealed or not; they only say whether one is set. The
identity provider gets it only in the token request of a sign-in. A backup without secrets leaves it out, as before.

**With single sign-on this is a one-way upgrade for older versions.** The transaction that seals the secret also
raises the database's compatibility floor (to schema V77, 4.7.0): 4.6.x then refuses to start on the database, because
it would send the sealed text to the identity provider as the secret. Without a single sign-on client secret nothing
changes: the floor stays where it was and 4.6.x still opens the database (agents and tenants included). Before you
update: take a backup together with `secrets.key` (without the key the secret cannot be opened and
must be entered again under *Settings → Sign-in & security*). To go back to 4.6.x: restore the copy taken before the
update, or stop DENIS and run `denis secrets undo-v77`, which writes the secret back in plain text and lowers the floor
in one transaction ([Operations](operations.md#rolling-back-v77)); on PostgreSQL this alone does not reach a version that starts (4.6.x accepts at most schema 72): restore the `pg_dump` taken before the update, or continue by hand with the steps of that section. On a PostgreSQL pair only the leader seals; the
standby never reads the secret before it leads.

Copies made before the update still hold the client secret in plain text: the copy taken before the migration
(`backups/denis-before-<version>-<time>.db`), every older full backup and every `pg_dump` taken before 4.7.0, for as long
as they are kept. Keep them as carefully as `secrets.key`, and once you no longer need the way back, renew the client
secret at the identity provider and enter the new one under *Settings → Sign-in & security*.

### What single sign-on has not been verified for

DENIS signs in through OpenID Connect with the authorization code flow and PKCE. From 4.9.0 the client is DENIS's own
(up to 4.8.x it was the `openidconnect` library, which needs the unmaintained `chrono` crate). That it applies the
rules the library applied is a best guess: the two were compared by reading the library's source, and the stand-in
provider tests below were written for both and, by the author's statement, run on the library before it was removed (no
commit shows them green on the library). Where 4.9.0 differs from the library, it says so below. The rules:

* The discovery document must name exactly the configured issuer (the same text, a trailing slash included). The
  addresses it names for the browser, the token request and the key set must be `https://`; plain `http://` is taken only
  for a provider on this machine whose issuer is itself a plain `http://` address on this machine (from 4.9.0; the
  library did not check this). The key set is read from its `jwks_uri`; a key DENIS cannot read is skipped, and a set of
  more than 64 keys is refused (from 4.9.0). When a token names a `kid` the cached key set does not have, the key set is
  fetched again at once, at most once a minute (from 4.9.0; before, a key the provider had just rotated in was refused
  for up to ten minutes).
* The ID token must be signed with an algorithm the provider's discovery document lists. `none` and encrypted tokens are
  refused, and so is a header with `cty` or `crit` or a `typ` other than JWT or JOSE. HS256, HS384 and HS512 are checked
  with the client secret only (the OpenID Connect rule for a client with a secret), never with a published key, and only
  when the client secret is at least as long as the hash: 32, 48 or 64 bytes (RFC 7518 section 3.2; from 4.9.0, a
  shorter secret makes such a token fail). For RS256, RS384, RS512, PS256, PS384, PS512, ES256, ES384 and EdDSA with
  Ed25519 the key is the one with the token's `kid`, meant for signatures, of the algorithm's type; exactly one key must
  fit. RSA keys of about 2048 bits (the lower bound counts whole bytes, so a few bits less pass) up to 4096 bits are
  accepted (up to 4.8.x a shorter key was not refused).
* The issuer must be the configured one, the audience must contain the client id and nothing else, the nonce must be the
  one of this sign-in, and `exp` must be later than now, with no allowance for clock skew. `iat` must be a number but is
  not compared with the clock, and `nbf` is not read (as before). `sub` must be present, not empty and at most 255 bytes
  (OpenID Connect Core section 2; from 4.9.0).

Its tests cover what does not need a real provider: the settings and their checks, the waiting sign-ins (single use,
expiry, the browser cookie, the limits above), account creation and linking, the limits and timeouts, and the whole
sign-in against a stand-in provider on this machine that signs ID tokens with keys the test makes (ES256, ES384, EdDSA
and HS256: expired, wrong audience, issuer or nonce, `none`, a key not in the set, an algorithm not listed are refused).
The RSA algorithms are checked, from the JSON of a key set through the choice of the key to the signature, against
published signatures made elsewhere: RFC 7520 (RS256 and PS384) and, for RS384, RS512, PS256 and PS512, the signatures
over the same text with the same key in the library's own tests. No RSA token was signed in a test, so no RSA token
went through the whole stand-in sign-in. So:

* **The exchange with a real identity provider has not been run here**: discovery, the redirect, the token request and
  the check of a real signed ID token, including that a wrong or expired ID token is refused. Run one full sign-in
  against your provider (a Keycloak container or a free Google Cloud OAuth client cost nothing) before you rely on it.
* **The return address through a reverse proxy has not been tested.** It is built from the request's host name as
  described above; behind a proxy, check that DENIS gets the browser's host name and that `--secure-cookies` is set
  when the proxy speaks `https://`, or the address sent to the provider differs from the one on the settings page.

## Passkeys

Anyone can add passkeys to their own account (click your name in the header → **My account**) and then sign in with a fingerprint,
face, device PIN or security key, with no password to type or phish.

* **Verified, not just present.** A passkey is only accepted if the authenticator verified the person (biometric or
  PIN), so a passkey sign-in is effectively two factors in one.
* **Bound to your address.** A passkey works only on the address given by `--public-url https://denis.example.com`
  (the browser refuses it anywhere else, and DENIS checks the origin too). Without `--public-url` passkeys work only
  when you browse to `http://localhost`. The address is configured, never taken from request headers.
* **What is stored:** the credential id and the *public* key. A database leak reveals nothing that can sign in.
* Accepted: ES256 (ECDSA P-256), which every platform authenticator and security key supports; attestation is not
  requested and not accepted, so there is no device certificate to trust. A counter that goes backwards (cloned key)
  is refused; authenticators that do not count (synced passkeys) are fine.
* **Adding a passkey** asks for the password, and since 4.10.1 also for a current code of the authenticator app (or a
  recovery code, which is then used up) when the account has the app: a passkey signs in without the app, so the
  password alone does not add one. A code confirmed in this session in the last 10 minutes counts. The same holds when a
  policy requires a passkey and the person adds the first one.
* A passkey cannot skip a pending password change, cannot sign in a disabled account, is rate limited like passwords,
  and every registration, removal and sign-in is in the audit log.
* **Lost device:** the person removes it under *Passkeys*; an administrator can remove *all* of a user's passkeys
  (`DELETE /api/users/{id}/passkeys`), or on the server `denis user reset-passkeys <name>` (4.5: removes every passkey
  and signs the account out; the way back when the console's name changed and nobody can use a passkey). Since 4.5 removing passkeys also ends sessions: the administrator's removal signs
  the person out everywhere, and removing one's own passkey ends every other session of the account (this one stays).
  Removing the last second step while the authenticator-app policy requires one is refused (`409`), also when an
  authenticator app is turned off in another tab at the same moment. Passwords keep working unless an administrator turns on **passkey-only
  sign-in** (*Settings → Sign-in & security*, for administrators or everybody). The console enforces it, not only the
  sign-in page: once a covered account has added a passkey, its password stops opening a session; until it has added
  one, the password still signs in but every other request is refused with `passkey_required` (HTTP 403) and the
  console asks the person to add a passkey first (API tokens are not affected). The requirement is applied only where
  passkeys are switched on (`--public-url`, or the console opened as `http://localhost`), because it could not be met
  otherwise. If an administrator reset the account's password, the person can still sign in with the passkey, and the
  reset password is replaced by a random one nobody knows. Since 4.5 the requirement can only be switched on where
  passkeys are available (otherwise `400`).
* **When passkeys cannot work any more (4.5).** If DENIS is started without `--public-url` (and not on loopback), or the
  public host name changes, the stored passkeys cannot sign in (a passkey is bound to the host it was made for). An
  account limited to passkeys then signs in with its password again (with the authenticator-app step the policy asks
  for), instead of being locked out; the log says why once. DENIS remembers the host the passkeys were made for
  (setting `passkey.rp_id`, written at the first check, at each registration and at each passkey sign-in). Adding a
  passkey on the new address makes the account passkey-only again.
* A passkey's signature counter moves on only from the value it was checked against, in one database step: of two
  sign-ins carrying the same counter (a copied authenticator), one is refused.
* Verified with a software authenticator against the full protocol (forged, replayed, unverified, cloned and
  wrong-origin responses are all refused) and in a browser with a simulated authenticator. Not yet verified with a
  physical security key or a phone.

## Authenticator app (TOTP)

Anyone can add a second step to their own account: *My account* → **Authenticator app** → *Set up*. DENIS asks for the
password again, shows a QR code (and the key, to type by hand) for any authenticator app (Google Authenticator, Microsoft
Authenticator, Authy, 1Password, Aegis…: standard RFC 6238, 6 digits, 30 seconds), and turns it on only after the person
types a correct first code. Ten **recovery codes** are shown once.

* **At sign-in** a right password earns only a short-lived (5 minutes), single-use *ticket*; the session comes when the
  code is right. Each code works **once** (a code seen over a shoulder cannot be replayed), a clock a little fast or
  slow is tolerated (one 30-second step either way), and a recovery code works once.
* **Guessing is throttled.** Wrong codes count against the account with the same growing lock-out as wrong passwords, five
  wrong codes void the ticket, and a right password does **not** reset that count, so re-entering the password cannot
  restart the guessing. Wrong attempts are also counted per client address. They appear in the audit log (`auth.mfa_failed`),
  as do turning it on or off, new recovery codes and the use of a recovery code.
* **Passkeys** already are two factors (the device plus a fingerprint or PIN), so a passkey sign-in asks for no code.
* **Sensitive actions ask for the password again**: setting up, turning off and new recovery codes (the last also
  needs a current code).
* **Requiring it.** *Settings* → **Sign-in & security**: require a second step (an authenticator app *or* a passkey) for
  nobody, administrators, or everybody. Whoever is required and has none is asked to set one up at their next request,
  and nothing else works until they have (API tokens are not affected). While it is required, a person cannot turn their
  only second step off. From 4.6.2 a person whom the requirement covers and whose only second step is a passkey (no
  authenticator app switched on) signs in with the passkey: the password alone is answered like a wrong one, as for an
  account limited to passkeys. Where passkeys cannot work on this start (no public address, or a new one the passkeys
  were not made for), the password with the code the requirement asks for is the way in again.
* **Lost phone:** an administrator resets the person's authenticator app (*Users* → *Reset*, or
  `DELETE /api/users/{id}/totp`); the person is signed out, signs in with the password (or a passkey) and sets it up again.
  When nobody who could do that can sign in any more, the same reset is on the host's command line:
  `denis user reset-mfa <name>` (SQLite with `--db`, PostgreSQL with the same `--database-url` as `denis run` and the
  password in `DENIS_DATABASE_PASSWORD`). It is audited like the console's reset.
* **What is stored.** A code cannot be checked against a hash, so the secret itself has to be kept. Since 4.2 it is
  stored **sealed**: encrypted (AES-256-GCM) with the same data key as the integration credentials, which lives in
  `secrets.key` in the data directory and never in the database, and bound to its own account (a sealed secret copied
  onto another account does not work). A copy or backup of the database alone therefore produces no codes. Keep a copy
  of `secrets.key` safely and **separately** from the database backups (not in the same place or the same archive):
  a restore needs it, because a database restored without the matching key cannot open the authenticator secrets
  (nor the integration credentials). The secret is shown once, at set-up, and never returned again. Recovery codes are
  stored only as salted Argon2id hashes (from 4.10.0; next point), without `secrets.key`, so they also work when that file
  is lost.
* **Recovery codes from 4.10.0.** Codes made before 4.10.0 keep working. DENIS converts them to the current stored form by
  itself, about a minute after the start (after an update: once the new version is confirmed), one person at a time; used
  codes stay used, and nobody has to do anything. An interrupted conversion goes on at the next start or within the hour.
  A backup from before 4.10.0 holds the earlier form; it can be restored as before and is converted in the same way. After
  **going back to an older version**, that version refuses the converted recovery codes and those made with 4.10.0:
  see [Recovery codes after going back](operations.md#recovery-codes-after-going-back-4100).
* **Upgrading from an earlier version.** Secrets saved before 4.2 are sealed once at the first start of 4.2 (in one
  transaction; on a PostgreSQL pair it does not matter which node starts first). Until then, and if sealing fails
  (it is logged and tried again at the next start), they keep working as they are, so nobody is locked out.
  `denis serve` and `denis demo` never seal them: they often open a copy, or another installation's database, with a
  data directory of their own.
* **Copies made before the upgrade.** Once the live database holds no plain secret any more, DENIS goes once through
  its own `backups` folder: scheduled and manual backups get the same sealing in place (their date is kept), so they no
  longer hold the secrets readable. The copies the updater made before the update (`denis-before-…`, also each
  tenant's under `backups/tenants/`) are left exactly as they are, because they exist to undo that update and the
  earlier version cannot read sealed secrets; Health names them until the updater's pruning (or you) removes them.
  Delete them once you no longer need to go back. To seal the secrets in the scheduled and manual backups yourself, at
  any time, run `denis user scrub-backups` (with the installation's `--data-dir`); it prints what it changed and can be
  run again. `denis user scrub-backups --include-update-copies` seals the pre-update copies too: do that only when you
  no longer need to go back to an older version, because after it a rollback to such a copy cannot read the
  authenticator apps and every person sets theirs up again. From 4.10.1 the backups a
  tenant made itself get the same sealing, once when the tenant starts and with the command. Not reached by this: copies you made yourself elsewhere, customers'
  backups uploaded to an MSP (`backups/from-agents/`, never opened), and on PostgreSQL the write-ahead log, its WAL
  archive, earlier base backups and streaming replicas, which can keep the old values after `VACUUM (FULL)`: rotate
  those (or protect them like the database) after the upgrade.
* **If `secrets.key` is lost or replaced.** As with integration credentials, a sealed secret then cannot be read. A
  single installation still starts (for an authenticator secret the start is never stopped, and the secret is never
  removed), and the log and the Health page name the accounts affected; their authenticator codes are refused: those
  people sign in with a recovery code or a passkey, or an administrator resets their authenticator app and they set it
  up again. `denis user reset-mfa --unreadable` resets every such account at once from the host. The same happens for
  an account in a database or tenant imported from another installation; a tenant import names those accounts in its
  audited "enter again" notice.
* **PostgreSQL pair.** Both nodes must use the **same** `secrets.key`, always. The first node that starts records a
  check value of its key in the shared database (an HMAC of a fixed text under the key, which reveals nothing about
  it); a node whose key differs refuses to start, before it seals or opens anything, and the running node's Health
  page names it. See [High availability](high-availability.md#what-both-nodes-must-share).
* **Tenant data keys (4.4, groundwork).** The key hierarchy has two levels. The master key is `secrets.key`, a file
  outside every database. Each tenant gets its own random data key, stored in that tenant's own database as the
  setting `secrets.dek`, **encrypted with the master key**; it cannot be read without `secrets.key`. Secrets are then
  stored as `enc2:` values, encrypted with the tenant's data key, with the tenant and the setting name bound into the
  encryption: a value copied to another tenant or to another setting does not open. Existing `enc1:` values keep
  opening. DENIS moves an existing installation to this format by itself at the first start of this version, in one
  step, all values or none (see [Upgrading the secret format](#upgrading-the-secret-format-44)). Both keys can be
  changed on request without losing a secret, and a copy of the master key can be kept under a passphrase you type
  (see [Key management](key-management.md)). What this
  protects against: a tenant export or backup opening another tenant's secrets, and a value copied between tenants in
  one database. What it does not protect against: someone with root on the DENIS host, a memory dump of the running
  process, or someone holding both the database and `secrets.key`. **What to back up:** `secrets.key` (separately from
  database backups) and the database, which contains the encrypted data key row. A backup that leaves the secrets out
  still contains the encrypted data key row. **If `secrets.key` is lost**, the data keys cannot be opened, so every
  integration credential and authenticator app of every tenant has to be entered again; the inventory and history are
  not affected. `secrets.key` is the one file you must never lose.
* **MSP operators.** The authenticator secrets of MSP console operators were already stored sealed the same way. Since
  4.2 the last code step accepted for each operator authenticator is kept in the control store, so an operator's code
  works once also across a restart and when two requests carry it at the same time.

## Upgrading the secret format (4.4)

Every secret DENIS stores (integration credentials, notification channel passwords, AI keys, SNMP communities, the
authenticator apps of your users, the Autopilot keys and the push subscriptions) is encrypted. Up to 4.3 all of them
were encrypted directly with the key file `secrets.key` (the format `enc1:`). From 4.4 each tenant has a data key of its
own, stored in that tenant's database and itself encrypted with `secrets.key`; the secrets are encrypted with the data
key (the format `enc2:`). `secrets.key` stays the one file you must never lose.

**What happens at the first start of 4.4.** DENIS makes the data key of the tenant and re-encrypts every secret of that
database in **one transaction**: all of them or none. You do not have to do anything, and nothing is asked. The start is not
slowed noticeably: it reads every secret once, encrypts it again and writes them in one go (best guess: well under a
second for a normal installation, a few seconds with thousands of authenticator apps; not measured on large ones). A second start finds
nothing left to do. On a PostgreSQL pair only the node that holds leadership does it, never the node that waits; an
agent migrates its own database and a tenant its own. The log says what was moved ("sealed values moved to per-tenant
data keys: ...", counts only) and the audit trail has an entry `secrets.migrate`.

**Take a backup first.** Before updating, run `denis backup` (or copy the database file together with `secrets.key`,
into a place that is not the same archive). The update itself also keeps a copy of the database from before the update.
That copy is what you restore to go back to an older version; it was made before the move, so it is in the old format.

**See it before it happens.** `denis secrets migrate --dry-run` (with the same `--db`, `--data-dir` and, on PostgreSQL,
`--database-url` as `denis run`) counts what would change per kind and writes nothing, not even the data key.
`denis secrets migrate` does the move by hand (stop DENIS first); running it twice is harmless.

**If it cannot move.** One secret that does not open (for example the authenticator app of an account whose secret
another installation's `secrets.key` sealed, or a connector secret left behind by an imported tenant) stops the whole
move: nothing is changed, not even the data key. DENIS then **starts anyway, in the old format**, which every earlier
version reads, writes the reason to the log and the audit trail, and shows a warning on the Health page until a start
succeeds. This is deliberate. The store is then entirely in the old format, a complete and supported state, and the
reasons that can stop the move are things earlier versions only warned about; refusing to start for them would turn a
warning into an outage. What would make reading unsafe still refuses the start as before (a data key that
`secrets.key` cannot open, a connector secret or a field that does not open, a secret in a format this version does not
know). Fix the cause (reset that account's authenticator app, or enter that credential again) and restart.

**Going back to an older version.** An older version cannot read `enc2:`. Evidence: verified in the source of 4.3.0,
which takes a value that does not start with `enc1:` for plain text and encrypts it once more, so the stored secret
would become the text of the new format and every integration using it would fail. Two ways back are safe:

1. **Restore the copy** DENIS made before the update (or your own backup from before it) together with its
   `secrets.key`, and start the older version on it. Nothing else is needed.
2. **Convert in place.** Stop DENIS, take a backup, then run `denis secrets downgrade-envelope` (same options as above;
   `--dry-run` shows the counts). In one transaction it encrypts every `enc2:` value as `enc1:` again and deletes the data key, and says so on
   screen. Start the older version afterwards. Do **not** start 4.4 again on it unless you want the move made again.

**Backups and tenant import.** A backup that leaves the secrets out (the default) is returned to the old format
inside the copy, so it can be restored on any installation, as before; the authenticator apps in it open only with the
`secrets.key` they were sealed with. A copy of a PostgreSQL database made with `pg_dump` is not converted: it holds
the data key and opens only with the `secrets.key` of its installation, and a start with another one refuses with a
message naming the file. A tenant import first returns the copy to the old format while it still carries the old
tenant name, then gives it its new name; its secrets are encrypted again under the new tenant's data key at the next
start. A copy from another installation (another `secrets.key`) keeps the rule it always had: what cannot be opened is
removed and listed under "enter again".

**Not moved to the data key.** The relay token of the MSP link and the authenticator secrets and link keys of MSP
console operators (the control store) stay in the old format, sealed directly by the master key, and keep working.
Changing the data key of a tenant, changing `secrets.key`, a passphrase-protected copy of the master key and moving a
tenant with its secrets are described in [Key management](key-management.md). The master key change covers these
values too.

## Hardening checklist

- [ ] HTTPS on (the default), with the CA trusted or your own certificate installed; never `--no-tls` on a network.
- [ ] Ingest port firewalled to the agents' addresses, and TLS/VPN in front if it crosses untrusted networks.
- [ ] Run as an unprivileged user with capabilities (the systemd unit does); database directory `0700`.
- [ ] Set `--public-url` and have people add a passkey or an authenticator app; require a second step (*Settings* → *Sign-in & security*), or passkey-only sign-in for administrators.
- [ ] Decide which of the default outbound connections above you want, and turn off the rest.
- [ ] Individual named accounts; *viewer* by default; only a few admins; review the audit log.
- [ ] Rotate agent tokens when staff or hardware change; revoke tokens of retired agents.
- [ ] If you switch on the syslog input: list only the addresses that send, prefer TCP or TLS to UDP, keep it on the management network, and check the retention and the row cap.
- [ ] Back up the database; test a restore.
- [ ] Keep the binary updated; run `cargo audit` in your build pipeline.
- [ ] On OT networks: mirror-port only, `--profile ot`, exclusions for anything fragile.

## Verification performed

* Unit and integration tests (about 12,700) including negative tests: unauthenticated access to every
  route, every role on every kind of route, session/cookie flags, lock-out, CSRF header, rebinding, token binding
  and revocation, API-token rate limits, hostile CSV/HTML, secrets never echoed back by any settings endpoint.
* Coverage-guided fuzzing (libFuzzer) with 43 targets over the untrusted-input parsers: captured frames and the
  capture thread's whole per-frame path, passkey sign-in responses, the vendor lifecycle feed, mirror tunnels
  (ERSPAN, GRE, VXLAN, Geneve), DNS answers, the agent report, the SNMP raw dump, the industrial-protocol decoders
  (including the layer-2 and BER readers and IP fragment reassembly), uploaded SCL files, IPv6 extension headers and
  identity messages, SNMP and SNMPv3 replies, device banners, the enforcement connectors' reply parsers, the MSP
  management channel, the threat lists, RADIUS accounting, syslog and the asset CSV import. Fourteen of the first 23 ran
  for about five minutes each in 2026 (no such run is recorded for the others, such as mirror tunnels, IP fragment
  reassembly and the MSP channel) and found two real crashes in the first eight targets (a banner and
  an SNMP hex string cut inside a multibyte character), both fixed; no crash is recorded for the others.
  Five minutes is a smoke test, not assurance: longer runs have not been done. Hostile-frame and recovery tests
  (about 150 malformed frames, 150,000 mutations, damaged or oversized capture and database files) run with the
  ordinary tests.
* `cargo audit` against the RustSec advisory database, on every CI run, against the about 410 crates in `Cargo.lock`.
* A coordinated-disclosure policy exists (`SECURITY.md` in the repository: GitHub private vulnerability reporting).
* Not yet done (do before selling): an independent penetration test, and a review of the TLS-proxy deployment
  you intend to ship.

## Notes for penetration testers

* Scope: the UI/API on port 8080, the agent ingest on 8081 (if enabled), the CLI and the database file on the
  host, and the packet parsers (send crafted frames to the capture interface).
* Suggested accounts: one per role (`denis user add …`). `--insecure-no-auth` must be *absent*; it is refused on
  non-loopback addresses.
* Things to try: authorisation bypass by method/path/case, session fixation and reuse after logout/password
  change, CSRF without the `X-Denis` header, `Host` header games, oversize/deeply nested JSON, CSV import
  payloads, stored XSS through hostnames/mDNS/SSDP/LLDP strings, token guessing on ingest, ARP/DHCP/mDNS
  malformed frames, DNS name-compression loops, resource exhaustion (many hosts/flows/conversations).
  Expected behaviour is a clean rejection with no crash; bounds exist for hosts, flows, conversations, request
  size, CSV rows and stored history.

## Details from the console

Explanations that used to be printed on the console screens. The console shows a short version behind the small (i) button after the label it explains; "More in the docs" in it leads here.

* Let people sign in through an identity provider (Entra ID, Okta, Google Workspace, Keycloak, anything speaking OpenID Connect) instead of a local password. The first sign-in for an identity creates a viewer account for it automatically, keyed on its email; raise its role afterwards like any other account. If an email already belongs to a different local account, sign-in is refused until an administrator links the two explicitly. Local accounts, including the initial admin password, keep working alongside this.
* Optional, bring-your-own-key: DENIS can use an AI provider you configure for a growing set of individually-switchable features below. Each call is billed to your own account with the provider you choose — DENIS runs and hosts none of this itself. Only compact, already-processed context (an alert's own summary and reasons, a device's label) is ever sent — never raw traffic, never more than what the feature you enable actually needs.
* The decision log records who acknowledged, resolved or re-opened which alert or incident, when and why. It has its own period, independent of the setting above: it stays after the alerts and incidents themselves have been deleted. 90 to 3650 days; 1095 (3 years) is the default. Enter 0 to keep it for ever. It holds user names and the notes people typed, and no other personal data.
* A rough sense of how much these features have actually been used — a call count and, when the provider's own response reported one, its token count. Not exact billing information; check your provider's own dashboard for that.
* Adds an "Explain with AI" button to alerts and findings: one plain-language summary per click. Never automatic — only called when you click the button, sending only that one alert or finding's own summary, reasons and device label. From 4.6.0 an alert's prompt also carries DENIS's own description of each address the alert names (at most 12): this device's own address, private (and whether it is inside a network DENIS monitors), shared address space (carrier-grade NAT or a VPN), link-local, loopback, multicast, reserved or public, the name of a device of the same site the inventory holds for it, and who opened the connections when the rule records that. The model is told to use these descriptions and never to call an address external or public unless DENIS says it is public. The same lines are part of what the follow-up sends and of its "What will be sent" list.
* Adds an "Ask AI for an opinion" button to alerts (called "Assess & Explain with AI" before 4.6.0; shared with Device behavioral analysis below) and contributes the assessment section: what it means, a triage read (likely benign / suspicious / requires investigation), what could happen if ignored, and concrete next steps — plus the AI's own plain-language risk estimate, shown alongside (never in place of) DENIS's own severity. Since 4.6.0 the alert dialog shows the risk, the classification, the reasoning and the suggested checks, and not the AI's "what it means" and "if ignored" (DENIS's own guidance says both); the answer still carries them. Advisory only; DENIS never acts on any of it itself. Only called when you click the button, sending the same alert data as the explanation feature above. Under the answer, editors can ask up to six follow-up questions about the same alert (one provider call each, answers of at most 350 tokens). Each carries the same facts as the assessment plus a shortened copy of it, the last few questions and answers of the thread, and, if the person typed one, a note of at most 1000 characters under "What I know", sent as an unverified claim that never changes DENIS's severity or score. A "What will be sent" list shows this before every question. The conversation is not stored; only a note the person ticks "Also keep this as a note on the alert" for (or saves with "Save note only") is kept, in the alert's decision log, visible to everyone who can see the alert, and recorded in the audit log by length, never by wording. The AI's own answers are never stored. Counted in the usage numbers below; no separate switch.
* Adds the AI view to the Dashboard's Summary (a switch **AI | Facts**, AI chosen first): a short overview of the last day's alert activity. Never generated by opening or refreshing the dashboard — a background job regenerates it on its own, only when there has been meaningful new alert activity since the last one, at most every few minutes.
* Adds an "Ask DENIS" button next to "Scan now": a panel that stays open while you move between screens, for five kinds of request — ask about recent alert activity ("What changed in the last 24 hours?"), hunt for a destination across every device's own traffic history ("Has anything talked to 1.2.3.4?"), jump straight to a screen or Settings page ("Take me to Topology", "Open the SSO settings"), ask a how-to question answered from the real documentation ("How do I add a switch?"), or ask what it can do. The AI never answers from facts it invented, acts on a setting, or takes any action itself — for a search it only ever chooses how to search, and DENIS runs that search itself; for a how-to question it only ever describes one real documentation page. Only called when you ask a question.
* Adds an "AI Security Summary" section to your periodic reports (Settings → AI features → Security reports): devices, new devices, alert activity, standing findings and accepted risks over the report's period, in plain language. Written once, when a report is generated and saved — on its existing schedule, or "Generate now" — never on a separate timer of its own, and never for "Open a live report without saving it" (that link stays instant and free). If the AI call fails, the report is still generated without a summary.
* Contributes a "Behavior change" section to the same "Assess & Explain with AI" button, for alerts that describe a change from one device's own established pattern (new destination, new port, unusual hours, unusual traffic volume): what the device normally does, compared with what just changed. Only offered on those alert kinds — DENIS already decided the change was meaningful before this button ever appears. Only called when you click it.
* Adds an "Assess consequences with AI" button to the incident detail dialog (Incidents page): what could realistically happen if this specific incident is ignored, plus innocent explanations and the one fact that would settle it. On click, per incident. DENIS's own rule-based priority and consequence text stay exactly as they are either way — this is an additional opinion shown alongside them, never a replacement. May consume API credits.
* Only meaningful with Incident consequences above also on. Writes that same assessment in the background, without anyone clicking the button, for open incidents already at priority Act now or Investigate today. At most once per incident per change, and only after it has stopped absorbing new alerts for 5 minutes; at most 50 calls a day across every incident. May consume API credits.
* The master switch: while off, DENIS never calls any AI provider for any feature below, no matter what is configured or enabled underneath.
* Each is off by default and only ever calls the provider above for what it says below — nothing runs in the background unless its own description says so.
