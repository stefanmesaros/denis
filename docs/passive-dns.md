# Passive DNS

**Off by default.** When you switch it on (Settings → Capture → Network interface), DENIS reads the DNS
answers devices receive when they look up a name — for example `updates.vendor.example` — and
remembers which names each device looked up, for a retention period you choose (1–90 days, default
30, never longer than the general retention). Names then appear next to addresses in alerts, on
each device's own page, and in [Ask DENIS](tour.md)'s search ("which devices looked up
example.com?").

This is a privacy-sensitive feature. The names a device looks up can reveal what the people using
it do — the websites they visit, the services they use — in a way a bare IP address usually cannot.
Switch it on only where that is acceptable and your users have been told, and keep the retention
short. Names travel wherever alerts travel (notification channels, SIEM export, OpenObserve), since
they are attached directly to alert evidence.

Lookups over IPv6 are recorded too, when DENIS runs with `--ipv6` and `--ipv6-subnet` names your prefixes
([Concepts](concepts.md#ipv6-optional)); `dns_resolver_changed` then also judges a device's IPv6 resolvers.

## What DENIS can see: placement decides everything

Passive DNS only reads the responses that cross an interface DENIS actually captures on. An empty
name map on a plain switch-port install is the expected result, not a bug — check the Health card
(below) before assuming something is wrong.

| Where DENIS listens | What passive DNS records |
|---|---|
| A mirror/SPAN of the access switch, or of the router's LAN port | Every client's answers, from the local resolver and from outside resolvers. The full picture. |
| DENIS runs on the resolver itself (a Pi-hole host, a router box) | Every answer it sends — its own frames, deliberately accepted. Full picture. |
| A mirror of the WAN uplink only | Only the router's own upstream lookups. Every name is attributed to the **router** (it is the client on that leg) — accurate, but useless per device. |
| An ordinary switch port, no mirror | Nothing about other devices. The Health card explains why. |
| Any placement, clients using DoH or DoT (browsers' secure DNS, Android Private DNS, Apple encrypted DNS profiles) | Nothing for those lookups: they are HTTPS or TLS, not plain DNS. DoT shows up as a `tcp/853` flow edge but its contents are invisible; DoH not at all. `dns_resolver_changed` (below) is blind to a device that has moved entirely to one of these. |
| Any placement, a resolver on another port than 53 | The connection is shown as DNS, recognised by content (4.11.0), but its names are not read: DENIS reads names from UDP port 53 only |

Needs traffic accounting (`--flows`) or a mirror interface, the same requirement as
[east-west traffic](concepts.md#visibility-what-can-be-seen-from-where). Remote agents are switched
on with `--passive-dns`.

## Where names show up

* **Next to an address**, wherever one already appears with its network context (geolocation,
  reverse DNS): the alert dialog and Events view's *Network context* section, the device window's
  *Recent connections* (learned baseline, Traffic section; called *Recent destinations* before 4.8.0) and *Investigate* section, and `talks-to`/`talked-to-by`/
  `contacted` in the API. Always worded **"looked up as `vendor.example`"**, never "is
  `vendor.example`" — a name row only promises that a device was *told*, at some point, that the
  name lives at that address, never that a later connection to that address *was for* that name.
  Addresses are reused and shared (a CDN, a cloud load balancer), so up to 3 names are shown, most
  recently looked up first.
* **In alert evidence** for `new_destination`, `new_destination_v6`, `new_port`,
  `threat_list_match`, `threat_list_address`, `it_watch` and `segmentation_violation`: a `names` field next to the address,
  filled only when passive DNS looked something up for that exact (device, address) pair recently.
  Omitted entirely otherwise, so an install with the feature off — or an alert from before this
  feature existed — looks exactly as it always did. `dns_resolver_changed` itself (below)
  deliberately never includes names: the rule is about the resolver, and a sample of looked-up
  names in that one alert would export browsing data for no detection value.
* **Health** lists the devices DENIS treats as DNS servers of other devices (three or more devices got answers from
  them). Their own lookups are not recorded, so look at the list: a device that is no DNS server should not be on it.
* **The device window's own "Looked up names" block (Traffic section)**: every name recorded for that one device,
  most recently seen first, each tagged **contacted** or **looked up only** (see below).
* **Ask DENIS and `GET /api/relationships/contacted?name=`** — the domain hunt, below.

## The domain hunt

Ask DENIS a question naming a domain ("has anything talked to evil.example?", "which devices looked
up vendor.example?") and it runs the same hunt the address search runs for an IP or CIDR, just
keyed on the name instead. It accepts:

* `example.com` — the name and everything under it (subdomains included);
* `*.example.com` — only names *under* it, not the bare name itself;
* `=example.com` or `"example.com"` — only that exact name;
* a pasted URL (`https://evil.example/path`) — its host, the most common way to paste one.

If passive DNS has never been switched on anywhere this console can see, Ask DENIS says so plainly
("DENIS only knows which names devices looked up where passive DNS is switched on … and it has not
been on here. I can search for an IP address instead") rather than quietly searching for nothing.

**Looked up only vs. contacted is the most important distinction in the answer, and it is not
cosmetic.** Browsers prefetch names they never connect to, and a filtering resolver answers
`0.0.0.0` for a blocked name — recorded as "looked up, blocked". For a threat-indicator hunt,
"looked up a known-bad domain but never actually reached it" is still worth knowing: the device (or
something on it) tried. DENIS is told, in its own prompt, never to describe a mere lookup as
contact.

When coverage is partial — passive DNS is a per-collector setting — the answer notes that names are
only recorded on collectors that have it switched on, whenever at least one site you can read has
it off.

## The `dns_resolver_changed` alert

A device gets a DNS answer from a resolver address it has never used before, after its own resolver
set has had time to settle (learned silently for the normal learning period, counted from when
passive DNS first saw the device — not from when the device itself first appeared — so switching
the feature on does not instantly judge every device's pre-existing resolver). It judges only the
*change*, never which resolver a device uses on its own: a device that always asks the same address
never alerts for it.

Scoring, in words — base 40 points for a resolver this device has never used, then:

| the new resolver is… | points |
|---|---|
| a public address no other device on this network uses | +25 |
| a local device that is neither the gateway nor a DNS server your DHCP hands out | +15 |
| a well-known public resolver (Google, Cloudflare, Quad9, OpenDNS, and similar) | −10 |
| the DNS server your own DHCP server currently hands out (probably just a lease renewal) | −30 |
| already used by at least 3 other devices here (an established resolver) | −20 |

One alert per device every six hours. Another new resolver that the device uses within those six hours is not
forgotten (since 4.10.1): it is reported when the device uses it again after they have passed, and each resolver is
reported once. Three or more devices switching to the *same* new resolver
within an hour are all recorded, but only the first three raise an alert — the rest get a note that
this looks like a deliberate network-wide change, alongside `dhcp_options_changed`. Firing this rule
suppresses the matching `new_destination` alert on port 53 for ten minutes, so one resolver change
produces one alert, not two plus a spurious combined incident.

*Typical false positive:* you (or the user) changed DNS provider, turned on a VPN client, or
replaced the router. The alert says so plainly in its "safe to ignore if" text, and no action is
needed when that is what happened. Otherwise, this is exactly how malware and DNS-changer attacks
redirect a device, so check its network settings and installed software, and whether the resolver
named in the alert actually belongs to you or your provider. See [Detection rules](detection-rules.md)
for the full entry, and [Incidents](incidents.md) for how it joins the "someone is trying to become
the network's gateway or DNS server" pattern alongside rogue DHCP/RA activity.

## Time-to-live and CNAME chain

Since 4.10.0 a recorded name also says, in the detail of its record on the [Traffic](traffic.md) page and in the
[connections kept with an alert](alerting.md#the-connections-behind-an-alert):

* the **DNS time-to-live**: for how many seconds the device may use the answer before it has to ask again. It is the smallest
  value among the address records of the answers in the newest 10-second window in which the name was answered. A resolver that
  answers from its own cache counts down, so the value differs from one lookup to the next; 0 is a real value;
* the **CNAME chain**: the names the answer went through, in order. The first four are kept; with more, the last one of the
  whole chain is shown after "…".

**Not recorded** (never 0 or "none") stands on names recorded before 4.10.0 and on names from an older agent. The
[answer cache](#limits-and-retention) does not change either value: a repeated answer tells its own time-to-live.

## Limits and retention

* At most 1,024 names per device, oldest and least-repeated evicted first — enough for roughly 2
  million rows across 2,000 devices, a manageable size.
* Capture, spool and ingest each have their own bound (visible on the Health page as rows recorded,
  evicted, and dropped at each one), the same shape as east-west traffic's own limits.
* A device that answers DNS for other devices too (a resolver of its own) has its *own* names
  excluded from recording — only the clients it resolves for are recorded, never the resolver's own
  traffic to upstream servers.
* An answer is only believed together with its query, and only when the answer is addressed to the hardware address
  the query came from, so one device on the network cannot plant fake answers for another. A query and its answer seen on
  different interfaces of one DENIS (a TAP with one interface per direction) are matched. Each client can have at most
  256 queries waiting for an answer.
* The answering resolvers of a site are remembered for 24 hours after their last answer (4.10.1), so a computer that
  answered DNS for others once does not stay left out of recording for good.
* **Threat lists (4.5).** With passive DNS on, a lookup of a name that one of your [threat lists](threat-lists.md) holds raises
  [`threat_list_domain`](detection-rules.md). While a list with names exists, DENIS also keeps in memory, per device, the addresses it
  was answered with for ten minutes (at most 128 per device, 50,000 in all; never written to the database, gone on a restart) so that
  the alert can say, as an *estimate*, how many other names the device got the same address for. With passive DNS off none of this exists.
* **Answer cache (4.9.0).** A device that gets the same answer again (the same message, apart from its transaction id and
  the time-to-live of the answer records) within the cache time is not read again: the names, the CNAME and the addresses
  read the first time are used. The answer is still matched to its query and still recorded, counted and judged exactly
  as without the cache; only the reading of the names is saved. No verdict is kept in the cache, so a threat list update,
  a rule change or a device that was deleted never meets an old answer. Setting: **Answer cache time** in the passive DNS
  card (Settings → Capture), 0 = off, 5 to 3,600 seconds, default 300; a change takes effect at once and empties the
  cache. An answer is kept from its second sighting (the first only notes a fingerprint, so answers that never repeat
  cost nothing extra); each capture thread keeps at most 8,192 answers and 2 MiB, plus a fixed table of 192 KiB. Measured on the developer's Mac (best guess for other
  machines): a found answer is read about a quarter faster and a first sighting costs about 4 % more, so the gain is at
  most about 2 % of a capture thread, and only where most answers repeat. Health shows the answers kept and how many
  lookups were found (`passive_dns.answer_cache`).
* Retention: 1–90 days, your choice, capped at the console's general retention. Pruned hourly like
  everything else.
* **"Delete all recorded names…"** (admin, with a confirmation dialog) erases every recorded name
  immediately. Switching the feature *off* does **not** delete anything already recorded — off
  means "stop recording", the delete button means "forget". They are kept separate so that
  switching off for a moment, by mistake or to pause collection, never destroys an investigation's
  evidence.

## API

See [API](api.md) for the exact shapes: `GET/PUT /api/interfaces/passive-dns` (the switch and
retention), `GET /api/assets/{id}/dns-names` (one device's own rows), `GET
/api/relationships/contacted?name=` (the hunt), `DELETE /api/dns-names` (the purge button), and the
`names` field that `talks-to`/`talked-to-by`/`contacted` and the baseline endpoints all carry.

## Server names and web addresses are a separate switch

Passive DNS is the only place where DENIS **records** names. Reading the TLS server name of a connection and the host and
path of a plain-HTTP request (4.5, for the [administrator threat lists](threat-lists.md#reading-server-names-and-web-addresses-opt-in))
is a different, second switch (*Settings -> Capture -> Network interface -> Advanced -> Server names and web addresses*; `--capture-names` on an
agent), off by default, and it records **nothing** of its own: the names are compared with your lists and forgotten, so it has
no retention and no "delete all" button. Since 4.5.0 a server name read in a connection to an address that raises a threat-list
address alert is copied into that alert's connection evidence, labelled *Observed TLS SNI* or *Observed HTTP Host*; to make that
possible the master holds the names in memory for 15 minutes while such a list is loaded, never stores them by themselves, and
holds nothing while none is ([Threat lists](threat-lists.md#connection-evidence-450)). In the same evidence a passive-DNS name
is labelled *DNS correlated (inferred)*. Switching passive DNS on or off does not change it and the other way round. The hint that
links a flow to a listed DNS answer needs passive DNS; the two name sources do not need each other.

## A note on personal data

In a home or small office network, which websites and services a device's user visits is personal
data, not just technical metadata — the same reasoning that applies to a web proxy's access log or
a router's DNS log. Passive DNS makes that log available inside DENIS. Before switching it on,
make sure doing so is acceptable where you operate it and that the people whose devices are on the
network have been told, the same as any other monitoring you introduce. Keeping the retention short
and switching it off (or deleting what has been recorded) when it is no longer needed are the two
simplest ways to limit how much of that data sits around.
