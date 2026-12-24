# Roadmap and known gaps

DENIS aims to be an honest, self-hostable alternative to the asset-visibility products that cost six figures a
year. What is still missing is under "Future releases". Pull requests welcome. The current release is 4.10.0.

## 4.1.0: delivered; what is in, what is experimental, what is not built

4.1.0 was released as stable after three release candidates and a full code review. What is in
the program, checked against the code, not against plans:

* **Connections from the internet.** The `inbound_from_public` rule: a public address that completes a TCP connection to
  one of your devices (a port forward to a solar inverter, a camera, a NAS) raises one alert with the source, its country
  and network when known, the port and whether other devices were reached. A port can be marked as expected per device.
  Needs `--flows`; IPv6 sources count with `--ipv6`.
* **Quieter alert stream, daily digest.** Routine events are kept quiet with a stored reason and listed in a daily
  digest; the list of what is never kept quiet is in [docs/alerting.md](docs/alerting.md).
* **Autopilot (experimental, off by default).** Triage with questions answered on a phone (Telegram, ntfy, web push),
  starting in shadow mode. It blocks nothing unless an administrator also switches on level (c), *Autopilot may block*
  (below). Not yet verified: a shadow week on a real network, real phone round trips, delivery to the real services, an
  external review ([docs/autopilot.md](docs/autopilot.md)).
* **Network identity.** VLAN tags and the ERSPAN header are read and shown, an address claimed from two VLANs is
  annotated, the same MAC on several VLANs is one flagged device. Tunnelled mirrors (ERSPAN, GRE, VXLAN, Geneve) can be
  read (opt-in), verified on hand-built frames and public captures only.
* **Industrial protocols.** S7comm-plus, IEC 61850 MMS and ICCP, GOOSE, PROFINET, OPC UA and CODESYS (identified only),
  decoded over IPv4 and, with `--ipv6`, IPv6; messages split across TCP segments are followed. Still not done in 4.1.0: IP
  fragment reassembly (added in 4.1.2), HSR frames, R-GOOSE/R-SV, TCP reassembly in general (see "Industrial protocol
  expansion" in [docs/ot-guide.md](docs/ot-guide.md)).
* **SNMPv3** for reading switches and for port control, Cisco switches read per VLAN, and the refusal of trunk,
  EtherChannel, management and CDP-neighbour ports. Tried on one real switch (D-Link); SNMPv3 and Cisco only
  against stand-ins.
* **Enforcement actions (experimental, off by default).** All 20 connector kinds are on one action path (plan, apply,
  list, release, extend, retry, orphans, per-action permissions, a ledger, timed actions that end by themselves and a
  read-back of the device state) with a kill switch, an hourly limit and a preview. The console has the plan dialog
  (the *Respond…* menu of a device, an incident or a flow), the list of active responses and block suggestions.
  MikroTik and Cisco ASA, FTD through FDM and through FMC are new connectors. Every connector not tried on real
  equipment is labelled *Experimental* and needs the lab switch; the actions new in 4.1 need a second lab switch. All of
  it is simulator-tested only, apart from switching a port off over SNMP on one switch.
* **Automation levels.** (a) nothing, the default; (b) automatic enforcement by policies an administrator marks
  (experimental, off by default); (c) *Autopilot may block*, a separate and even more experimental switch on top of (b)
  with its own gates and limits ([docs/enforcement.md](docs/enforcement.md#automation)).
* **MSP remote management (experimental).** An MSP console opens a customer's own master at the level the customer
  chooses, through a paired channel, with a banner, an activity list, co-approval and a one-click disconnect; every
  operator needs a second factor ([docs/msp-management.md](docs/msp-management.md)).
* **Agents.** One-command install (`install.sh --agent`, the Add agent dialog, Docker); updates from the console in three
  ways (by hand, automatic, through the master); a second download host, usedenis.com, used only when GitHub cannot be
  reached, with the same signature checks and a setting to switch it off.
* **Rules and console.** IT rules and OT rules (renamed from network watches and OT command watches) with a new dialog
  for writing them; a search box in the built-in docs, an Enforcement page, and the refreshed console look (palette,
  corner radius, bundled fonts).

**Not built in 4.1.0, or known limits** (do not read any of it as promised for a date):

* Verification on real equipment of any enforcement connector beyond switching a port off over SNMP on one switch
  (see 4.1.4 below).
* MSP management: the one-click "Allow management" for a customer that already relays with `--report-to`, fleet
  templates, queued changes for offline customers, several MSPs per customer.
* MSP management without a shell (planned for a later release, no date): the administrator of the MSP's console adds and
  removes customers and technicians, sends invitations and sees whether a customer has paired, all in the console and always
  with a second factor; a setup page that checks the listener, the certificate names and whether the console can be reached,
  and says in words what is missing. Until then the technicians are created with the `denis operator` commands.
* Easier onboarding of a managed customer (planned for a later release, no date): one dialog on the MSP side, one link or
  QR with one short code, a pairing that also switches on the mirror of devices and alerts without a second token or a
  restart, and a plain state on both sides (paired, mirror waiting, sending, or held and why); usable with and without a shell.
* A hardening of the console session cookie: bound to the exact host (the `__Host-` prefix) (planned for a later release, no date;
  every session ends once when it arrives).
* High-availability fencing, per-tenant encryption keys and tenants on PostgreSQL were planned here; they are built in 4.4.0
  (see "4.4.0: delivered"; up to 4.3 start-up refuses `--database-url` while tenants exist). IP fragments are reassembled for OT decoding since 4.1.2.
* Smaller findings of the internal code reviews, fixed in the next releases.

**Next:** 4.2 and 4.3.0 have shipped (below). What comes after 4.3.0 is under "Next after 4.3.0".

## 4.1.1: delivered (tag `v4.1.1`)

* **Alpine, OpenRC and musl** (built, in this release). Reported by users: `install.sh` needed systemd and the Linux
  programs needed Debian's `libpcap.so.0.8`. Now: static musl programs for x86-64 and ARM64 with libpcap built in
  (`tools/build-musl.sh`, job `build-musl`), OpenRC and `--no-service` in `install.sh`, `install.sh` in the signed
  `SHA256SUMS`. Verified locally on ARM64 in Alpine containers; the x86-64 static program is first built and started
  by the release workflow, and OpenRC was exercised in a container, not on a booted Alpine machine.
* **Deferred review findings** (built: the quick and safe ones, listed in CHANGELOG.md 4.1.1; the rest is under
  4.1.2 below).
* **A local CI script** (built: `tools/ci-local.sh`) that runs the CI sequence in a Linux container as an unprivileged
  user (the lessons of 4.1.0 are in the maintainer's release notes); the Alpine check is a smoke run of the static build.

## 4.1.2: delivered (tag `v4.1.2`)

4.1.1 took the quick and safe items of the 4.1.0 code review (A F8, F11, F12; E-8 UI, E-9; D-8, D-10 part, D-12;
FortiGate #6, #9, #10; ASA F10 to F12; FTD F15; C-8; T6-11). 4.1.2 took the items below; what stays open is tracked for the next releases.

* **Delivered in 4.1.2 (CHANGELOG.md 4.1.2):**
  * C-7: Proxmox and Hyper-V take what a guest reports as a hint only; the owner is decided by the configuration and
    DENIS's own IP-MAC pairing, and several claims on an address DENIS never saw are refused with a reason.
  * C-6: checked byte for byte against an independent Python reference (RFC 5176, RFC 2866, RFC 3579): the order was
    wrong and is fixed (Message-Authenticator first, over a zero authenticator; then the Request Authenticator).
  * D-6: the SNMPv3 engine ID is pinned per switch at the first authenticated poll; port control goes only to it, and
    an administrator confirms a new one.
  * PAN-OS #4: DENIS's own candidate edits are undone after a refused step or object delete, or a lost answer before
    any commit (known limit: not after a commit whose outcome is unknown).
  * FortiGate/PAN-OS #11 (one 600 s deadline per PAN-OS write path, under the 900 s claim age) and #14 (one write path
    at a time per firewall).
  * A F2: a "would you have blocked it?" judgement per record under the shadow report; only a "yes" counts as agreement.
  * OT-4 (audit): IP fragments are reassembled before OT decoding (bounded per flow and in total, with a timeout), so
    an industrial message split across IP fragments is decoded instead of skipped.
  * Fourteen of the 25 review items were left as larger design changes and are tracked for the next releases.
  * Dead code removed: the old enforcement run sequences of 14 vendor modules, `legacy_sync`, the `Legacy` adapter.
  * Split into modules without a change of behaviour: `src/ingest.rs`, `src/inventory.rs`, `src/detect/tests.rs`.
  * The 4.1.2 code review R-1, R-2, R-3, R-5, R-7, R-9, R-13, R-14 fixed, R-4 in part,
    R-12 already safe (test added).

## 4.1.3: delivered (tag `v4.1.3`)

Details in CHANGELOG.md 4.1.3. The hardware tests and the other plans first listed here moved to 4.1.4.

* **From the 4.1.2 code review:**
  * R-6: TCP/UDP checksum (IPv4 and IPv6 pseudo-header) checked before OT decoding: a reassembled datagram with a wrong
    one is still decoded and counted (and named in the Health warning), the same as an unfragmented one: a wrong sum never hides a command (checksum offload and GRO on the capturing host leave unfinished sums, and some embedded stacks do not check them).
  * R-8: a RADIUS reply's Message-Authenticator is verified when present.
  * R-10: the Autopilot agreement is shown per readable site to a site-limited person, and only a "yes" from a person
    who reads every site counts for the gate.
  * R-11: the C-12 checks run at use too (Hyper-V without TLS, Proxmox `http://`), with a Health warning.
  * R-15: a fragmented industrial command seen on both sides of a router is decoded once.
  * R-4 (rest): a byte cap per source in the fragment reassembly.
* **From the 4.1.3 code review:** R3-1 a reassembled UDP datagram is read up to its UDP
  length; R3-2 a reassembled datagram with a wrong checksum is decoded, counted and warned about
  instead of dropped; R3-3 an IPv6 UDP zero checksum always fails; R3-4 an exact repeat under the same MAC is decoded
  again; R3-6 optional `require_message_authenticator` for RADIUS replies, constant-time comparisons; R3-7 an
  Autopilot "yes" counts only from a current, enabled, unlimited administrator; R3-8 Health names every Hyper-V or
  Proxmox instance refused at use with its reason, Proxmox https guard at the request; R3-9; R3-10 to R3-16 for the
  lab selftest and the source scans.
* **The remaining large files split into modules** without a change of behaviour: `src/parse.rs`,
  `src/nac_registry.rs`, `src/engine.rs`, `src/web_admin.rs`, `src/web/tests.rs` and the store tests.

## 4.1.4: delivered (tag `v4.1.4`)

Details in CHANGELOG.md 4.1.4.

* **Network** replaces Topology: Map, Equipment (switches and connectors, with Read now and a write test), Response (what is
  blocked now, where it came from, devices DENIS never acts on) and Setup (a guided setup). Settings: Enforcement is now
  Response policy, Network is Capture, Setup guide is Getting started.
* **Gateway and hierarchy detection:** DENIS suggests which device is the gateway and which switch holds it, from DHCP,
  ARP, the internet traffic and its own route, says how sure it is and why, and asks the administrator to confirm.
* **Respond menu:** grouped by what you want, one reason per cause with a link to the setting that fixes it, your own
  reason before you apply. **Hands off:** a list of devices DENIS never acts on.
* **Experimental:** for a switch that gives no forwarding table, the administrator says which device is on which port.
* **Hardware results:** Cisco Catalyst 2960-X (SNMPv2c and SNMPv3): reading, switching a port off, the quarantine VLAN,
  release and extension tried on the switch, and the Cisco quarantine move is validated. D-Link DGS-1100-08V2: a model
  limit (no forwarding table or LLDP over SNMP). FortiGate 40F: first lab run passed; not yet called validated.
* Fixes from the internal code review of 4.1.3, and the TLS library update for new security advisories.

## 4.3.0: delivered (the release notes are in CHANGELOG.md)

4.3.0 took the first part of the "correctness under failure" plan and the customer asks below. What is in the program, checked
against the code:

* **More than 40 new detections.** Industrial: new control functions, program uploads, several masters at once, a changed device
  identity, scanning, cross-cell traffic, new protocols, remote-access paths, write bursts and commands outside working
  hours. Office networks: brute force from outside, known-bad domains, mining pools, VPN and anonymizer use, remote-access
  tools, administration spreading, a changed gateway, a rogue DHCPv6 server and a lost or stolen device on the network.
  One plain sentence for each is in [docs/detection-rules.md](docs/detection-rules.md#the-rules-added-in-43-at-a-glance).
* **Detection that measures itself.** Detection runs on its own threads, each rule is timed, and when one makes detection late
  DENIS can pause it (your choice, with industrial rules only warned about unless you opt in), tells you, and resumes it by
  itself; packet loss from overload is reported. Duplicate copies of a packet from SPAN or TAP ports are counted, and
  removed once an administrator switches it on.
* **Seeing what DENIS cannot see.** A page of Health shows, per capture interface, what arrived and what was lost, the
  networks and VLANs seen against the ones expected, and traffic seen in one direction only
  ([docs/visibility.md](docs/visibility.md)).
* **Alerts people can trust.** *This is normal* on any alert, and per-detection counters of what was acted on and what was
  dismissed, kept on the installation.
* **One history per device**, *Not managed by any tool* as a list and a Dashboard tile, and who had an address at a given time.
* **A new Network section.** Map (zoom, search, groups, drawn cables that save themselves), Equipment (one table, product-first
  *Add equipment*, controller rows that open), Response and Setup in seven steps.
* **Any managed switch with standard SNMP can be read.** Port off and the quarantine VLAN on such switches are Experimental,
  off by default and need a write test; tried only against simulated switches.
* **UniFi and Meraki clients** (read only): the clients a controller sees, on the map and on the device. UniFi checked on a real
  controller for the hardware address and the wired flag only; Meraki is Experimental and tested only against a simulator.
* **Site administrators.** An administrator limited to some sites manages only those sites; upgrade converts them
  automatically and an administrator of the whole installation always remains.
* **API tokens** with areas, expiry, rotation and an acts-as mode; site-limited accounts can no longer change other sites
  through imports or new devices.
* **Separate networks** for capture interfaces (the same VLAN number on two plants is not one VLAN) and a shared-hardware-address
  mark. Palo Alto extended support; Cisco VLAN reads that miss less.

**Not in 4.3.0, or known limits** (see [docs/updates.md](docs/updates.md#known-limits-in-430)): Catalyst 9800 and other
controllers, address spaces and VRF, the layer-2 card of a device, and a hardware-address split are not built. The PostgreSQL
code of 4.3 is compiled and reviewed, not yet run against a production database. Generic SNMP control and everything about
Meraki are Experimental.

## 4.4.0: delivered (the release notes are in CHANGELOG.md)

4.4.0 holds what was planned for 4.3.1 and 4.3.2 as well (there is no 4.3.1 or 4.3.2). What is in the program, checked against the
code and the release notes:

* **Where a device is plugged in.** One shared model of what a device hangs on (access points and switches under their controller,
  switch or gateway, virtual machines under their host) with an adapter per connector: UniFi, Cisco Meraki, FortiGate (FortiAP,
  FortiSwitch, Wi-Fi clients), Proxmox, Hyper-V and NSX (read only), TP-Link Omada and MikroTik.
* **New connectors, Experimental:** TP-Link Omada, MikroTik Wi-Fi (block by hardware address, disconnect, read the Wi-Fi clients) and the
  Cisco Catalyst 9800 wireless controller; none was tried on real equipment. Azure stays Experimental.
* **Verified in a lab:** UniFi Wi-Fi blocking (a client of an access point), the Cisco Secure Firewall Device Manager (FDM) and Management
  Center (FMC), both in the Cisco DevNet sandbox on virtual devices (29 October 2026), and AWS in a lab account (3 November 2026).
  They carry no label. Details: [docs/nac/validation.md](docs/nac/validation.md).
* **One Respond dialog.** It names the few responses that can work for this device and why one is recommended; equipment that is not on
  the device's path is kept in one closed group; a Wi-Fi client the controller shows gets the controller's client block.
* **Address spaces (VRF).** The same address in two routing domains is no longer taken for one network; an administrator can split a
  hardware address shared by two devices (schema V60). Alerts, baselines and flows per split device are not done yet.
* **Twelve new detections and Rules v2.** Three of the detections (name poisoning, a changed time source and writes outside the learned
  registers of an industrial device) are Experimental. New rules arrive switched off. Trial mode, exceptions with an expiry, what a change
  would have done over the last days, and why a rule alerted or did not. Your own rules with several conditions, an editor, export,
  import and templates; counts and sequences are Experimental and off by default.
* **MSP.** Rules an MSP sends (not allowed by default, ask me, or into a trial), single-use invitations for customers with a spoken phrase,
  one-line enrolment of agents. MSP management is no longer marked Experimental.
* **Shipped lists** can update themselves (off by default); the abuse.ch feeds use the current ThreatFox and URLhaus interfaces.
* **Durable delivery.** Alerts and notices go through a queue in the database (schema V59): at least once, never exactly once.
* **Keys.** A data key per customer under the master key, rotation of both while DENIS runs, a passphrase copy of the master key
  ([docs/key-management.md](docs/key-management.md)).
* **PostgreSQL (Experimental).** A write fence for the old leader (schema V58), two servers on one database, customers in PostgreSQL, a
  local fault lab with a Patroni cluster. The lab run of 2026-11-04 passed 13 of 15 scenarios; the two that did not (a half-open link
  to the database) are fixed but still to confirm in the lab.
* **Easier start and licensing.** A Start page, first-look numbers and a weekly summary mail. Licensing counts devices seen in the last
  30 days (tiers DENIS 500, DENIS 5000, DENIS 20000).
* **Review fixes and dependencies.** Fixes from the code review and patch updates of five libraries, among them certificate verification.

## Not done in 4.4.0, moves on (owner-approved list of 2026-11-04)

* **Managed-service high availability (step P13):** the run on a managed PostgreSQL service with a soak of many hours and the 10, 50 and
  100 tenant measurement (4.4.2, see below); a re-run of the two local lab scenarios s3b and s3c.
* **Azure, AWS and Omada tests** on real systems, then removing the Experimental labels that are verified (4.4.2).
* **Capacity measurement and the sizing table** (500, 5,000 and 20,000 devices, and the 50,000 check).
* **Full fuzz and Linux performance runs.**
* **Real-hardware checks:** MikroTik Wi-Fi access point, Omada with an EAP110, Cisco Catalyst 9800, Meraki.
* **Split of one hardware address, follow-ups:** detection per split device (alerts, baseline, flows), stamping the network on every
  observation, an engine channel for the undo.
* **Console database calls off the async workers.**
* **Command-line tools on PostgreSQL installs without stopping both nodes:** tenant suspend and resume live, `denis msp` and
  `msp-link` on PostgreSQL, moving the default tenant.
* **Rules follow-ups:** an advanced JSON drawer, what-if for a score change, server refusals translated through error codes, a
  persistent first_seen.
* **The quick-start time claim** ("about ten minutes") stays out until three outside testers have timed it; container timing.
* **Notifications:** `--webhook-volatile` and the warning `W_NOTIFY_DROPPED` are removed in 4.5.
* **AWS:** VPC Traffic Mirroring (VXLAN) was never verified on a real mirror, and there is no AWS inventory read mode.

## 4.4.1 (delivered)

*Evidence labels: documented / best guess / verified. A verified feature carries no label; only Experimental is labelled.*

* **The Rules page is one list with one model.** One row and one switch for every rule (built-in, IT, OT, several conditions and rules
  an MSP sent), *Processing impact* instead of *Cost*, new rules as a mark *New in 4.4.0* among the others, and no trial mode: a
  rule is on or off. A rule that was in a trial when 4.4.1 started is switched off, with one notice.
* **The Respond dialog:** equipment cards keep their width and the two information icons of "How long" are told apart.
* **Cisco Catalyst stacks.** Verified on a Catalyst 9200L stack (two members, IOS XE 26.02.1, physical) in the Cisco DevNet sandbox on
  5 November 2026, over SNMPv3: both members' ports, the write test, a port switched off and on, the quarantine VLAN on the
  second member, and the stack ports and the management port refused. IOS XE is named from `[IOSXE]` descriptions and a stack's
  model names every member. *Quarantine by VLAN* on Cisco carries no Experimental label any more; the move on other makes
  (`dot1qPvid`) stays Experimental.
* **TP-Link Omada on a real controller** (5.15.24.19, an ER605 gateway, an EAP110 access point): identity, sign-in, the site, the
  devices and the clients are verified. A controller without the v2 client list now checks a block by the client's own
  `blocked` flag. The controller's own block call disconnected a Wi-Fi client in about two seconds and the client could join again
  right after the release. Through DENIS, a wired client and the traffic effect are not yet verified: Omada stays Experimental.

## 4.4.2 (delivered)

* **TP-Link Omada** loses its Experimental label (owner decision, 5 November 2026): reading and the controller's own client block were tried on a real
  controller (5.15.24.19, an ER605, an EAP110). The 4.4.1 block through DENIS was refused because the client was asked in the wrong
  spelling of its hardware address; fixed. A block by DENIS on a wired client and its effect on traffic are not tried yet.
* **Respond path from controllers:** the address a controller reports for a device places it on the path of every connector kind,
  and the card says how and where the controller sees it.
* **Address-conflict alerts name their evidence:** the kind of packet, the capture interface, the VLAN and the Ethernet source, and the
  other holder's last claim when remembered.
* **MikroTik Wi-Fi:** no access-list entry is left behind when a step after it fails; a router without a Wi-Fi package no longer offers
  the Wi-Fi responses; the documentation names CAPsMAN for many access points.

## 4.4.3 (delivered)

* **TP-Link Omada:** the release of a block made for a device that has an address works (4.4.2 failed with "Give a plain MAC
  address"), and Respond recommends the controller of a device that the inventory holds in several rows.
* **MikroTik Wi-Fi:** a router that manages access points with CAPsMAN but has no separate Wi-Fi package (a hEX) is no longer reported as having none; the documentation tells how to set up the new CAPsMAN with one connector. A block of a client on a CAP through the manager is not tried yet.

## 4.5.0 (delivered; the release notes are in CHANGELOG.md)

There is no 4.4.4: what was planned for it is part of 4.5.0.

* **Alerts and blocks on visited domains and URLs: delivered.** Reading server names (TLS) and the host of a plain HTTP request is optional per collector and its cost is shown next to the switch. For an encrypted connection DENIS compares the address and the server name; the path of a URL is compared for plain HTTP only. A response can block a name on FortiGate, Palo Alto and MikroTik (Experimental: not yet tried on real equipment); UniFi and Omada do not offer it.
* **Threat lists: delivered.** Your own lists and lists from other sources (plain text, CSV, STIX 2.1, TAXII 2.1, MISP), each with its action (alert, alert and prepare a block, automatic block as Experimental), a refresh interval and an age limit; many lists per customer; an MSP can send the definition of a list to its customers. An alert says whether the match was an exact address, a range or a whole network provider.
* **Checks on real systems.** MikroTik Wi-Fi: the block by MAC, its release and the disconnect are verified with one access point under a CAPsMAN manager (the legacy `wireless` package and the legacy CAPsMAN are not supported; many access points under one manager are not tried). PostgreSQL was run in a container for the first time (two PostgreSQL defects found and fixed). Still open and done by the owner after the release: a block of a wired Omada client through DENIS, the Azure connector on a real subscription, AWS once more, Cisco Catalyst 9800.
* **A review of the whole code for state problems** (what happens when a step stops half way, a request arrives twice, or a restart comes in the middle) with about 380 findings, fixed in 4.5.0 with tests that pin the earlier behaviour.
* **Not in 4.5.0:** high availability on a managed PostgreSQL service (the run on a managed service, a long soak and the many-customer measurement; decided later), MikroTik access points at scale (one shared REST user for many standalone access points), and the evidence model below.

## 4.5.1 to 4.5.3 (delivered; the release notes are in CHANGELOG.md)

Review releases after independent reviews of 4.4.0 and 4.5.x. 4.5.1: first review fixes. 4.5.2: the lease asked again before a block is extended or released, a stricter return after a failed update, a revocation journal, repeatable agent enrolment, rule go-live bound to the trial results, rusqlite 0.42. 4.5.3: update confirmed by health (`--auto-rollback on|off`), the fourth review's findings (Palo Alto extension fence, typed "not sent", expiry paging, resolver pool for sign-in, public-sync manifest), SIGTERM and report size, uploaded backups published only when intact, the Docker real-network profile. Verified on fakes and a real PostgreSQL 16; the new enforcement code paths are not yet run on real equipment.

## Base of 4.6.0 (was planned as 4.5.4; from the independent pre-sale review of 2026-11-14; 4.5.3 took its PS-02, PS-04, PS-05, PS-07 and PS-08)

Documented by reading the code; the first two are to be closed before remote branches are sold in the ordinary way.

* **PS-01, a confirmed batch can be processed only in part (remote agents). Built in 4.5.4.** The master used to store the batch number first and process flows, DNS and alerts in later steps; a crash in between let the repeated batch be acknowledged as a duplicate, so the agent deleted it and those observations were lost. Now the master keeps a ledger row per received batch (how far it got, not the batch itself): a repeated batch is continued behind the last step that was started, no step is applied twice, and the step that was started when the master stopped is left out and shown. Interrupted, refused, set-aside and never-arrived batches are listed per site with their time span and reason on the Sites page, in Health and as a notice. Tested with a failure injected at every step and with a second ingest over the same database; not tested by killing a real process. The detector's own counts stay in memory until its next save, as for the local capture.
* **PS-03, restarting an offline branch can stop local collection.** A registered agent needs a successful ping of the master before it opens its database and starts the collector. Fix: tell "master unreachable" from "invalid configuration or revoked credential"; on a temporary outage collect and keep a bounded disk queue (age and number of dropped records shown); the operator sees the gap after reconnecting. The in-memory channel between the collector and the reporter is to be bounded.
* **PS-06, a local backup holds the writer lock while it copies.** `VACUUM INTO` runs under the same write gate as normal operations, so writes queue behind a long backup. Measure first (p95 of writes and console requests, oldest queued item, capture drops, restore time at the largest supported working set); if it shows stalls, copy online in steps over a separate connection or change the backup schedule. Also test a full disk in the middle of a copy and that the last good backup survives.
* **Not sales conditions (independent review, 2026-11-14):** PostgreSQL and high availability are not important for the target audience; their open items stay under "Not done in 4.4.0" and 4.5.0 above.

## 4.6.0 (delivered 2026-11-20; owner decisions of 2026-11-15 and 2026-11-16; there is no 4.5.4)

One release carries the base above and the features below, in this order of work:

1. **Base:** PS-01 (batch ledger on the master), PS-03 (an offline branch starts and keeps its data; agent queue on disk, 512 MiB and 72 hours by default), PS-06 (a backup no longer holds the writer lock; budget: no write waits longer than 2 s during a backup), and a smoke test on a real Linux host with the release package.
1b. **A compatibility floor in the schema (`min_reader`)** (from the review of storage and update, 2026-11-16): every build refuses a database whose version number is newer than its own, so "additive changes only" does not help at a rollback. A stored floor (the oldest program version that can still read this database safely) makes a return to the previous version a program swap with no restore, when the floor allows it, so nothing written since the copy (the enforcement ledger included) is lost. Additive to introduce (a new optional setting and a check at start), with a rollback test and a documented fallback to the present copy-and-restore when the floor does not allow it. PostgreSQL has no automatic return today: say so plainly in the documentation. To design (Fable) and implement (Opus) after the base is merged, before any other schema change of 4.6.0.
2. **Port health in Network → Equipment:** standard IF-MIB over the existing SNMP v2c/v3 read path (received and sent rates, utilisation, errors and discards, uptime and reboot evidence, last good sample); counters off for existing switches after the upgrade and offered on a card, on for a switch added later; 8 days of history by default, adjustable; fixed start thresholds of 90 % use and errors in 3 of 4 samples; switches are read by the master only, a remote site needs a route or a VPN to its management network. Cases to cover: a blank interface alias is not a label; link aggregation, VLAN, bridge and tunnel interfaces are shown apart from physical ports; 2.5 Gbit/s is shown as 2.5, not 2; a reverse lookup confirmed by a forward lookup, for private addresses only, names static hosts.
3. **Events and the Dashboard:** link down and reboot through the existing notices and their delivery (no incident); one list of what needs attention on the Dashboard; a card in Start.
4. **Topology** (ideas from reading an open-source home-network dashboard, ideas only, its code is under a licence we cannot use; first check what DENIS already does): remember the last real port where a quiet device was seen (about 30 minutes) and use it only for a device the current forwarding table no longer lists, so it does not jump back to the gateway; never remember sightings on uplink ports; keep the set of ports that ever learned another switch's address as uplinks across a failed poll.
5. **802.1X, Experimental:** DENIS receives RADIUS accounting on a UDP port it opens (it is still not a RADIUS server), shows the session per device (read only in 4.6.0; ending the exact session with Disconnect through the existing approval, audit and read-back path moved to after 4.6.0). First lab pair: FreeRADIUS and a Cisco Catalyst switch (to be bought by the owner; without it this part ships unverified or moves on). Steering policy through the customer's RADIUS comes later.

6. **One first-run page:** the setup guide (Settings) and the quick start (Start) become one page, so there is one checklist, one name and one place for the first value (decided for 4.6.0 on 2026-11-16; the renaming to "setup guide" in 4.5.2 was the first step). It also hosts the card for the first read-only switch (item 3).

7. **Gate before the release: a deep multi-agent code review ("code review ultra") of the 4.6.0 branch.** It starts when the features above are merged and the normal checks are green (feature freeze), and before the version bump and `tools/pre-release.sh`. The owner starts it (it is a cloud review that is billed and that I cannot launch); its findings are fixed with tests, then the checks are repeated and the release goes out. The Fable review of the whole code (an internal review, not in this repository) is separate and comes first, so that its large findings can still shape 4.6.0.

8. **Findings of an internal architecture review of the whole code (2026-11-16).** Areas reviewed one by one (process structure, storage and update, detection, enforcement, web and authentication, console and tooling) and one synthesis. The most important findings (those marked "change now") are part of 4.6.0 together with the plan above; the others are decided later, when it is clear how much capacity is left (owner decision of 2026-11-16: the original plan first, then the most important findings, then more as capacity allows). The list is kept internally; what a customer can notice (rollback without a restore, a tenant's links, what a restart keeps) is named in the release notes.

8b. **Service availability checks and configuration change tracking (Experimental, added during 4.6.0):** ping, TCP, DNS and HTTP(S) checks asked from the DENIS server, with one notice per failing service and the industrial hold; "a change was observed" for Cisco switches (configuration time stamps over SNMP) and, in part, for FortiGate, Palo Alto, MikroTik, UniFi and Omada, never what changed or who. Both shipped in 4.6.0.

9. **A clearer alert dialog (owner decision of 2026-11-17):** the alert window gets a first screen that says what happened, how bad it is, whether it is probably normal and the one next step, with the score arithmetic, rule details, notifications and the AI opinion behind disclosures; a clearer model for stopping alerts (acknowledge, this is normal, mute this rule for this device with a truthful expiry); the AI assessment gets the class of every address (a private address is never called external). Nothing a customer relies on disappears silently.

Work split (owner decision of 2026-11-16): Fable agents write the design and the specification, Opus agents implement and test. The design analysis is an internal note.

## 4.6.1 (delivered 2026-11-22; the release notes are in CHANGELOG.md)

A review release: the fixes the owner marked as needed before the first sale from two independent whole-code audits of 4.6.0 (honest reading of equipment, truthful console states, MSP link changes that finish, detection that does not lose alerts, safer updates and agents, hardening of the web layer), the cheap release gates and a second reading of enforcement and the web layer. What did not fit moved to 4.6.2.

## 4.6.2 (delivered 2026-11-25; the release notes are in CHANGELOG.md)

What did not fit into 4.6.1 (owner decision 2026-11-21), widened by the owner on 2026-11-24. Delivered:

1. **The new Dashboard:** six number tiles, one Summary, Needs attention in groups, one panel of lists, all Trends on the page, and every chart a control that opens the list cut to that time. New pictures in the documentation; the website pictures follow with the website update.
2. **Every connector kind between the steps of a change:** all 22 kinds ask the gate (lease, kill switch, update hold) before each request of an apply or an extend; a release is never stopped by the kill switch; a change that stops half way ends as a deviation or "not confirmed". An acceptance fixture with a fake device and restarts between steps tests apply, extend and rollback. Each kind still needs one run on real equipment before it is called verified.
3. **Honest read-back** (the findings of the second reading pass, high and medium first): a release that cannot find the object reads "cannot tell"; a block that is present but changed, or half there, is a deviation; an answer that cannot be read is never an empty list. A WatchGuard block is confirmed only by a completed deployment. A port action needs the device to have been alone on its port for 7 days.
4. **Detection that reads before it learns:** a failed database read no longer loses an alert; names of NTP Pool time sources are not judged as new domains; a VLAN change on a port is reported; devices typed as industrial are never scanned; a switch for industrial decoding.
5. **"This is normal" with no expiry** for administrators of the whole installation, with a warning.
6. **MSP:** the pairing code `dml3.` also vouches for the address; a Disconnect, an Unlink or `denis msp-link off` stops what a master reports with `--report-to`.
7. **PostgreSQL:** the backup with a long dump completes, and the high-availability lease counts the time a paused machine stood still.
8. **Idle cost:** a feature that is off does no work, with a test that counts the store calls of an idle tenant.
9. **Tests without real time** (virtual and paused clocks) and a stress run of the library tests under load (`tools/stress-tests.sh`).
10. **Quick items:** plurals in console texts, saves of switch lists that keep entries made meanwhile, weight 0 in segmentation, a retention declaration for every table (documentation and console), manual reports kept up to a limit (50 by default, up to 1,000).
11. **The signed lists** (`lists.json`) are built, verified and signed by the release job and published on the mirror.

Not done in 4.6.2, moved on:

* Moved on (see 4.7.0 and Future releases): step-up for uploading an entry file to a threat list; the hardening items that need a design, a console change or equipment; the relay address check against the paired MSP; the larger structure work from the 4.6.0 audits; lab runs and the measurements on real equipment (port health on a real switch, MikroTik and UniFi configuration changes, 802.1X Disconnect and EAP sign-ins).
* Still open, not yet given a release: the leftovers of the 4.6.0 code review (port health details of net-snmp agents and stacks, identity linking after one unreadable address-conflict alert, the Check Point leftover-session check, the delay of a dependent service check); pinning the release images, the compiler and third-party actions by digest, and removing the capture permission from the release workflow's tests; the dependency watch with an owner and deadlines; release key protection in the GitHub settings (needs the owner).
* Sealing the single sign-on secret at rest, with a raised reader floor: delivered in 4.7.0.

## 4.7.0 (delivered; the release notes are in CHANGELOG.md)

4.7.0 directly follows 4.6.2: the work planned for a patch release after 4.6.2 was not released on its own and is part of 4.7.0. Delivered:

1. **Hardening** of sign-in confirmations (an MSP operator with a second factor proves it before working in a tenant of
   the same installation), of what DENIS blocks by itself, of the checks before a block, of directory imports, of the
   MSP link and of stored secrets (a secret in the old format is refused once a database has moved to the new one).
   Further items are listed privately until fixed.
2. **Single sign-on:** the client secret is sealed at rest like every other credential. This is a one-way change for
   older versions on a database that holds such a secret; the ways back are in the release notes and the security guide.
3. **Threat lists that block by themselves** go through the same trial as automatic rules before they act; lists that
   already blocked keep blocking.
4. **The old block request of a connector is retired;** what it made can still be released. Health counts the old
   actions that have no end, and a stuck one can be closed by hand. The old switch-port actions of the first port control
   are handled the same way.
5. **Structure:** every connector kind works through one path, pinned per kind by recorded exchanges with its simulator;
   atomic database steps are written once for both databases; every web handler says in its signature who may call it,
   and every error answer carries a stable code; each tenant's state is a value of its own; state tables refuse an
   unlisted move of an enforcement action.
6. **MSP:** a change to a customer's settings runs once, with a durable receipt; the relay sends only to the MSP the link
   is paired with, and reads the device register only when it changed.
7. **Timed actions:** after the end and a 30 second grace, DENIS schedules a release attempt and confirms it by reading the device back; a full check every 30 seconds is the backup.
8. The fixes of the whole-code audit of 4.6.2 marked "change now" (detection, port health, switches, backups, the
   process and its jobs, enforcement read-back, the Dashboard, the tenant poll); a detection rule is one declaration;
   paging of the imported scanner findings; the console layout of Devices and Health; the first administrator's
   one-time password in a file only the service account can read.

## 4.8.0 (delivered; the release notes are in CHANGELOG.md; the plan it followed is below)

Seven parts, A to G. The speed of the analysis comes first, with every detection kept. Two practical additions follow for
customers in industry: looking after a dedicated sensor, and recording devices before they are on the network.

Order of work (each package is reviewed on its own when it is done, not at the end):
1. **A, the profile and the first wins** in the detection core on the machine at hand (a profile only shows where the time
   goes; it is not a benchmark project), then the batch reading of the queue. Measured with the existing flood scenarios.
2. **E, watching the computer,** before the AF_PACKET work, because it shows the load per core and per worker that the
   measuring needs.
3. **A, AF_PACKET** on a virtual pair of interfaces: libpcap, one native ring, two and four workers, with the table limits
   shared out.
4. **B and F** are independent of A and run beside it (another agent): what 4.7.0 did not finish, and the planned devices.
5. **E, controlling the computer** (the helper service) afterwards, on a throwaway Linux virtual machine, with a security
   review before it is offered.
6. **C,** the sizing measurement, when the machine is not busy with builds. **D,** the clean-up, at the end, when the state
   is final.
7. **The wire test** on the physical reference machine when it is there; two tests need it: how much traffic DENIS analyses
   reliably, and whether it is monitoring again, provably, after the host was updated.

At most three agents work at a time and two compile.

The reference machine for the first managed devices (a proposal): a Minisforum MS-01 with a Core i5-12600H, 2 x 16 GB of
memory, SQLite and Ubuntu Server LTS (the default for these machines; the exact version is still to be chosen, and the licence terms of Canonical for a device supplied to a customer are read first).

### A. Faster capture and detection, with no detection given up

Where it stands (documented): capture is one libpcap worker per interface; the processing alone, fed from memory without a
network card or a wire, took 1.3 to 3.3 million frames a second in the flood tool on one machine; nothing has been measured
on a wire. There is no target figure yet: it comes from the measurements. 10 Gbit/s is the goal.

1. **Reading the observation queue in batches** in the aggregator: when the first observation arrives, take those already
   waiting too (batches of 16, 32 and 64 compared). A lone message on a quiet industrial line is handled at once. Order,
   timing of the detections, the periodic writes and the emptying of the queue at shutdown stay as they are. Whether one lock of
   the inventory for a run of observations helps is tried separately. Kept only if the existing flood scenarios show a gain.
2. **Before and after on the same machine,** with the existing scenarios and no new benchmark project: frames processed a
   second, waits on a full queue, the delay of detection, memory, and the time DENIS needs to catch up after the input ends.
   Three kinds of loss are told apart, because each has its own cure: a frame lost at the card or socket, a sample not counted
   because a window's table is full (`flows_dropped`), and a whole flow window dropped because the consumer could not take it
   (`flow_windows_dropped`).
3. **The next optimisation is chosen from a profile:** the same headers parsed again, allocations per frame, the same window
   walked again, locks held. Each is checked on the same recording against the old code: identities, VLANs, flow results,
   industrial operations, alerts and their evidence must be equal, not only their count. The recording includes a large
   transfer beside quiet industrial traffic and a write to a controller after a long series of ordinary reads.
4. **AF_PACKET, first on Linux with a virtual pair of interfaces,** compared in this order: libpcap, one native ring
   (TPACKET_V3), two workers, four workers, so that the gain of the backend and the gain of the parallel work are told apart.
   Both directions of a conversation, fragments, tunnels, VLANs and industrial frames without IP are checked. The limits of
   the tables stay the same in total (a worker gets a share, not the whole limit), and an uneven split, where most of the
   traffic lands on one worker, is tested.
5. **On a wire, when the reference machine is there:** first the generator straight to the sensor, then through the
   switch's mirror port. The result is an hour of stable traffic at a named mix of frame sizes, with SQLite writing, the
   console in use and the reference events found. 10 Gbit/s is the goal; the lower figure that is reached is reported
   as it is. A faster processor is bought only when another worker on the i5 still adds speed.

6. **The boundary between capture and detection is made ready for a queue that can wait,** so that a later buffer for
   short bursts needs no second rewrite: the time a frame was captured, not the time it is handled, is used wherever the
   behaviour of the network is judged (windows, "first seen", cooldowns, learned behaviour, the order of a request and its
   answer); one ordered queue (designed so that it can later spill to a reserved disk space of 5 GB up to 85 % of the free space, see
   "Future releases"); a measured delay of the analysis shown in Health; a period that was not analysed recorded as
   a gap, never as silence. A first test needs no special hardware: the consumer is slowed on purpose, a known industrial
   event is put in the middle of a burst, and DENIS must find it after catching up exactly once, with the right time and
   evidence.

Experiments, not in the plan until a recording of real industrial traffic shows that nothing is lost: a shorter copy of each
frame, and counting a long transfer in the kernel after its first packets. A late write to a controller after thousands of
ordinary reads is exactly what such a shortcut could miss.

### B. What 4.7.0 did not finish

* The frozen release of the old route still creates a preview token it does not use; it is removed. (Done in 4.9.0: the frozen release itself is removed.)
* The recorded exchanges (golden files) for removing an object DENIS made, added for AWS, Azure, Hyper-V, Proxmox,
  WatchGuard and SonicWall.
* The read-back of an orphan removal ("confirmed by reading the device back") checks only that DENIS's owner mark is gone;
  it should verify the whole object (on AWS the quarantine group can stay on the interface and the answer still says
  removed; the WatchGuard removal does not check the deployment). The 4.8.0 recorded exchanges pin today's behaviour.
* The meaning of an empty ledger when a connector cannot answer: today DENIS says nothing is open. The person must be able
  to tell whether a command was not sent, was refused by the device, or has an unknown result; it changes the recorded
  exchanges of six connector kinds, and a test checks that the step taken, the database and the console agree.
* Tests that start a stand-in server from a thread that is not the test's own leave that thread running; they are found and
  ended with their test.
* The tests on real equipment and a real single sign-on sign-in, by the owner (see "Future releases").

### C. Sizing by number of devices

The measurement already designed (an internal design note) at 100 to 25,000 devices, on SQLite and PostgreSQL. It is a
different question from the speed of taking in packets. SQLite with one site comes first: the response time of the device
list and of one device, the delay of writes while data is collected, memory and growth of the disk. Each result states the
volume of history behind it: a database with 10,000 freshly inserted devices can behave differently from an inventory of the
same size after three months of use.

### D. Documentation clean-up

A list of out-of-date `.md` files with the reason to remove each, the links to removed reviews corrected, and the public
links that lead to internal folders removed. Where a public guide sends the reader to a private document for an important
step, the information moves into the public guide. The result is checked on the content meant for the public release.

### E. Health and the computer DENIS runs on: watching it, and controlling it

Health answers "does the sensor keep up with the network?"; Settings, System shows the environment DENIS runs in and, when
it is switched on, lets an administrator look after the computer. The figures are collected once and used in both places.
**Watching** needs no extra rights and is the same on every installation; nothing is chosen at install time.
**Controlling** is Experimental (off by default, with a gate) and is switched on later, while DENIS runs.

* **Health shows** the load of the host and of the DENIS process, the busiest logical CPU and the detail per core, available
  memory, DENIS's own memory, swap, free space for the database and for backups, and the uptime of the computer and of DENIS
  separately. Performance and efficiency cores, temperature, frequency limiting, fans and time synchronisation are shown as
  far as the system offers them; what cannot be measured says "not available"; in a container the scope of the measurement
  is stated. For service, the most useful is one chart of packets a second, the busiest core and the losses; for a capture
  interface also the link speed and the last frame received (an interface with no link says "no link", not its last speed, and a
  speed that the driver only reports as a fixed figure is marked as such), and with AF_PACKET the load per worker.
* **Settings, System** shows what the environment is: the operating system and kernel, the processor, the memory, the
  interfaces, and the state of the host figures. It says plainly whether managing the host is available (not now).
* **Setting the parts of DENIS that are its own:** the number of capture workers per interface and the number of detection
  tasks, with the default Automatic, the value really in effect, and whether a change needs a restart. The set of CPUs the
  whole service may use is a setting of the operating system and belongs to the host control below. A preset
  "optimise for 10 Gbit/s" comes only after it has been measured on the reference machine, with its effect and the way back.
* **A diagnostic bundle,** downloaded locally, built from a list of allowed data, with its content shown before the export and
  the sending left to the customer.
* **Controlling the computer (Experimental).** DENIS itself stays without extra rights (it cannot give itself root). A small
  separate service with a Unix socket and a fixed list of operations does the work. Every installation puts that service on
  the disk, **switched off**. Settings, System shows its state (not installed, installed and off, running) and, when it is
  off, the one command an administrator runs on the machine to switch it on: no reinstall and no change of configuration;
  when the command has run, the console shows the new state by itself. The operations: a check for available updates; the
  installation of approved security updates in a service window; a planned restart of the computer; the set of CPUs of
  the service; a restart of the DENIS service. Refreshing the package list, installing, and moving to a new release of the
  operating system are different operations and are shown so; a full distribution upgrade stays a service procedure after it
  was tried on an identical machine. A write needs the person to sign in again, an audit entry and a lasting job id, and
  after a lost connection the result of the original request can be found. Before a restart DENIS checks for a running
  update, a backup in progress and an active action about to expire; afterwards it shows "the computer is running" and "the
  sensor is receiving frames" separately. A remote maintenance through an MSP is ordered only by an operator explicitly
  authorised for that host, within the customer's service window.
* **An automatic restart,** off by default. A quiet line is a normal state of an industrial network, so silence never starts
  it. It starts only when capture is shown to be stuck (the interface has a link and the card counts frames, but DENIS reads
  none, or the process does not answer): first the DENIS service is restarted, and only after it has failed again the
  computer. At most one restart of the computer a day, never during a backup, an update or an active action about to expire,
  and every restart is recorded and shown.
* **A remote change of the management address,** applied with an automatic way back: if nobody signs in from the new
  address and confirms it within a few minutes, the old address returns (Ubuntu's `netplan try` works like this). It is
  refused when it would cut the only way to the console that is open.
* **A restart and a shutdown of the computer from the console.** A restart is a planned, checked operation as above. A
  shutdown needs its own confirmation and says that the machine cannot be switched on again remotely unless that has been set
  up (for example Wake-on-LAN or a switched socket); it is offered only after the administrator has said so.
* **The label Experimental stays** until the operations have been tried on the reference machine, including a failing update,
  a lost connection during a change of address, a restart while an action is active, and the recovery of the device.

### F. Recording devices before they are on the network

A technician can load the list of twelve ordered controllers before the installation and, once the line runs, read
"12 planned, 10 matched, 1 waiting for confirmation, 1 not yet seen" and open each.

DENIS already has manual devices, serial number, asset tag, owner and the CSV import. Today the import requires a MAC address
and creates a manual device for an unknown one; 4.8.0 adds a planned record without a MAC and its later link to the device
that is really seen.

* **Adding by hand, and by CSV** from a downloadable template: one planned device, or several. Site, name, type, owner,
  location, serial number, asset tag, and an expected MAC, IP and hostname if known. Every record has a stable internal id.
  Before an import it shows what will be created, updated or needs a decision; importing the same file again makes no
  duplicates; a CSV that has a MAC keeps working.
* **Plan and observation have their own origin.** A planned record has a date of creation and may have an expected date of
  deployment; "first seen" is set only by a real observation. An import does not complete an onboarding step, raise a network
  alert, count as an actively monitored device for the licence, or become a target of a block.
* **Matching explains itself.** Only a clear match without a conflict, within the same customer and site (one planned and one
  observed record with the same MAC), is joined by itself. A reused IP address, a shared hostname or a duplicate serial number
  make a suggestion for a person to confirm, with the evidence of both sides and within the person's sites.
* **Data kept, and a way back.** After a join, the owner, location and asset tag typed by hand stay, and so does the observed
  network data with its history. How and by whom a join was made is recorded, and a wrong join can be undone. What the
  existing joining and splitting of identities already covers is checked before new logic is written.
* **A view for the technician:** the filters Planned, Waiting for confirmation and Observed; an optional notice tied to the
  expected date of deployment, so that a device planned for next month does not look like a fault for weeks.

### G. A device in a large window, or in the quick preview

Today a device opens only in a narrow side panel with several tabs and a lot of information in little room. Each person
chooses: the quick preview (the side panel, lighter) or a large window with more room for the same information, and can
change the choice for one click. The choice is remembered per person; links to a device from the Dashboard, the alerts,
the map and the search follow it. Existing links keep working, the Back button closes the window, the window works on a
phone and with the keyboard, and each section loads when it is opened. The screens are designed first (a design document),
then built in small packages.

## 4.9.0 (delivered 2026-12-17; the release notes are in CHANGELOG.md)

* **Traffic page and connection lines:** which device talked to which address, with protocol, direction, source port and the DNS name, searchable and exportable as CSV (the record of each connection under "Future releases" is built in its first form).
* **Backups with the operators and MSP customers** (`control.db` is part of a SQLite backup) and the command `denis restore`.
* **A choice of processor cores for capture** (`--capture-cpus`, Settings, Capture); nothing is pinned unless set.
* **Tunnel alerts say how the tunnel was recognised;** the severity is raised once the device type becomes known.
* **The frozen release of the old enforcement route is removed** (ADR 0023): old rows are converted at start or closed by hand; a UniFi release checks the site as well as the controller.
* Own OIDC client for single sign-on.

## 4.10.0 (delivered; the release notes are in CHANGELOG.md)

* **How a remote-access tool or a tunnel was recognised** (name, content, protocol number or port) is shown with the alert; VNC is recognised too.
* **A record of the connections kept with an alert,** with packets per direction, how far the TCP handshake got, DNS answer lifetimes and CNAME chains.
* **Fewer repeated alerts** about address sweeps and unusual hours.
* **Network, Addresses:** which addresses of a monitored network devices were seen with (read only).
* **Backups and data on another disk** (Experimental); not yet tried on real hardware.
* **Ending one network sign-in over RADIUS** (Experimental, off by default, never run against real equipment).
* **Sealing and hardening:** recovery codes in a new form, no credentials in integration addresses, cookies another site of the same domain cannot set.
* **MSP:** shorter pairing, invitation links, and the mirror switched on at pairing.

## Future releases

Nothing here has a version number or a date. Roughly in this order:

* **Translations of the documentation and the release notes.** The console is available in English, German, French, Spanish and Slovak. The website (usedenis.com) is now available in German, French, Spanish and Slovak for the main pages, the guides and the solution pages; the legal pages and the individual comparison pages are English only, and the German, French and Spanish texts have not been reviewed by a native speaker. Still open: the documentation pages and the customer part of the release notes, with the same wording rules (evidence words, only "Experimental" as a label). Needs a decision on how the translations are kept in step with the English text (a check in `tools/` that flags a page whose English changed since its translation).
* **A buffer for short bursts on a dedicated NVMe disk (Experimental, switched on by choice).** The sensor receives the full
  rate while the analysis keeps up with a lower one; when the analysis falls behind, frames go in order into short
  sequential segments on a reserved disk and the analysis continues from the oldest unprocessed one, then returns to the
  direct path. The disk takes the full incoming rate while it fills and the rate of the analysis while it is read; a frame
  already dropped by the card, the mirror port or the kernel cannot be saved. Health shows loss before the write, loss because
  the disk is full, occupancy, the age of the oldest frame and the time until it is full; a period lost because the quota ran
  out is recorded as a gap in coverage, and the analysis delay is shown ("capture without loss, analysis 60 s behind").
  An alert carries the time of observation and the time of evaluation; an automatic block checks that its evidence and its
  target are still current. The stored traffic is the content of a production network, so the space is reserved, the access
  limited, the storage encrypted and processed segments removed; after a restart DENIS knows the last safely processed part
  and does not repeat an action already taken. The size of the reserved space is set by the administrator, from 5 GB up to 85 % of the free
  space of the disk (in GB); the limit is checked when it is set and again while DENIS runs, and a disk that fills from
  elsewhere shrinks the buffer or stops it, never the database's disk. A separate disk is recommended. Needs a test on the
  reference machine: can it take 10 Gbit/s and write it to the disk without loss while the analysis runs.
* **Capture placement chosen from measurements on the standard appliance.** DENIS can already pin the capture workers to cores you name (`--capture-cpus`), and a next release shows the topology of the machine (cores, hybrid performance and efficiency cores, memory nodes, the node of the capture card, receive queues) and whether AF_XDP is possible, with the reason, as a suggestion. What is left after it: measure four placements on the reference machine (a Minisforum box with an Intel X710 SFP+ card: no pinning; workers on performance cores; workers on performance cores and the other tasks on efficiency cores; all cores) and set the automatic default from the winner, until then "auto" stays one worker; verify the hybrid-core logic on a real hybrid processor (until then it is a best guess); an optional AF_XDP capture backend (Experimental) only if the measurements show that the kernel's receive path is the larger share; and the appliance checks (the card's firmware LLDP agent, VLAN tags with the ring, GRO and LRO off, interrupt affinity on the capture cores). No number is published before it is measured.
* **Scale measurements** at 100, 500, 1,000, 10,000, 20,000 and 25,000 devices, on SQLite and PostgreSQL, and several
  tenants on one installation, with what they find fixed; the sizing statement for customers comes from them. For MSPs,
  100 and more tenants measured on PostgreSQL, when an MSP customer needs it.
* **A round of tests on real equipment for every connector kind:** read, apply and release of each action it supports,
  the kill switch and a lost lease between the steps, a release after a restart, an object edited by an administrator,
  an answer that cannot be read. A kind is called verified only after it passed there. This includes the lab runs still
  owed (port health on a real switch, the SNMP port bounce, configuration changes of MikroTik and UniFi, 802.1X
  Disconnect and sign-ins) and the sandbox runs (Meraki, a layer-2 switch image for client isolation).
* **A penetration test** by independent people, planned after the feature set is frozen.
* **Further connectors and profiles** of equipment vendors.
* **Configuration backup of equipment** (what changed, not only that something changed), and **IPAM** (assigning and
  reserving addresses; 4.10.0 only shows which addresses of a monitored network a device was seen with).
* **Full 802.1X access control through your own RADIUS server.** DENIS does not become a RADIUS server: it reads and
  steers the one you run (FreeRADIUS, Microsoft NPS, Cisco ISE and similar). Read: authentication and accounting records
  attach an identity (user or certificate) to each device, also for devices with a random hardware address on Wi-Fi.
  Steer: policy by identity, group and device state (VLAN, ACL, quarantine) handed to your RADIUS server and applied with
  a Change of Authorization, session-exact, with the same intent record, read-back and release rules as every other
  action; a quarantine made lasting by a restrict-only verdict your RADIUS server checks at each sign-in (no answer from
  DENIS restricts nothing); a check of what a MAC-authenticated port claims against what DENIS sees. Experimental until
  each RADIUS product is verified on real equipment. 4.10.0 can end one network sign-in (Experimental); the rest is not built.
* **Reading more endpoint tools:** the device lists of further EDR and MDM products, next to what is seen on the network
  (Intune, Jamf, Entra ID, Active Directory and Defender are already read).
* **Sealing further secrets** beyond what 4.10.0 did.
* **Simple use for small teams:** quick first result, safe defaults and licensing that suits small organisations.

## What customers asked for

From what people running network detection and access control say about their own deployments. What of it is not built yet is under "Future releases".

* **Unknown devices without an agent (delivered in 4.3).** Onboarding puts the unknown-device question first: what is on the network that nothing manages, with the evidence for each device and an owner to assign. Delivered in 4.3: Devices → "Not managed by any tool", a Dashboard tile, an evidence card at the top of the device panel, owner assignment, CSV export, and the question as the first step of the setup guide. The answers come from the coverage tools you have connected (Intune, Entra, Active Directory, Jamf, Defender, Nessus), a hand entry, or a switch or connector DENIS reads; "cannot tell" is never shown as managed or as not managed. Tested against fixtures, not yet against a real tenant.
* **Which devices a security or management tool knows (read-only import; delivered for Microsoft Intune, Entra ID, Active Directory, Jamf Pro and Defender, further products on request).** DENIS reads the device list of the endpoint security and device management products you already run and sets it next to what it sees on the network. Each device then says either "managed by <tool>, last seen <time>, protection <status>" or "not managed by any tool", and the second group is a list an administrator can filter, assign an owner to, and export. How it works: a device is matched by hardware address, name or serial number; an unclear match is shown as a possible match for a person to confirm and is never guessed; a tool that cannot be reached or an old answer gives "unknown", a third state that never counts as healthy or as unhealthy. DENIS only reads: it changes nothing in those products, and it takes no action because of this data unless an administrator sets a rule for it. Not part of this item: admission by device health, or isolating a host through the endpoint product.

## 4.2: delivered as 4.2.0 to 4.2.4, with the plan it was built from

The plan below is kept as it was made. What shipped is in CHANGELOG.md under 4.2.0 to 4.2.4; an item of this list that is not
there is not built and moves to "Next after 4.3.0" or to the lists further down.

What was left out of 4.1.4 on purpose or not reached, and what the first lab runs on real equipment showed, in the order it was planned.

* **Safety and exactness of actions** (found in the first lab runs on real firewalls and switches):
  * The actions offered for a device follow where it really is: a switch-port action only when the device's own access port is
    known (never an uplink, trunk, infrastructure or mirror port), a firewall action first for the firewall that routes the
    device's network, others marked "path not verified".
  * An action says plainly what it covers: an address action names the address (and says that other addresses or interfaces of
    the device are not covered, IPv4 and IPv6 separately), a flow action names protocol and port or says "any".
  * A device that moved between networks is judged on its newest address; an older address inside a protected network
    becomes a warning you confirm, never a silent refusal and never a silent pass; gateways, infrastructure and DENIS itself
    stay protected.
  * Extending an action offers "add time" or "end N minutes from now" and shows the resulting end time; every change of a
    connector's safety options is written to the audit log; every connector option is enforced by the server.
  * Address-conflict alerts ignore routed traffic that only passes a mirror port.
* **UniFi with an API key:** the UniFi connector also works with a Network API key (no user name and password), reads clients
  through the official Network API and blocks through an ACL rule or firewall policy; the sign-in with a local account stays
  for the immediate disconnect of a client. Palo Alto keeps the XML API (it already uses an API key); the REST API of PAN-OS
  stays an option for objects and rules only, because it cannot commit or clear sessions.
* **Tests on real equipment** (each one is written down in the project's validation record and decides the label of a connector):
  * FortiGate 40F: the first lab run passed (block, release, expiry of a host). Still to do: a wrong credential, the preview
    that no longer matches, the flow block, the kill switch, the hourly limit, the lab switch, twenty block and release
    cycles in a row, and one block held for a day.
  * Palo Alto PA-220, MikroTik and UniFi, then the other connectors that still say "simulator only".
  * The quarantine through a port VLAN setting on switches other than Cisco, and the port bounce, are not tried on a real
    switch yet.
* **Lab self-test:** `--cycles N` and `--soak-hours H` for the long runs above, a run on a PostgreSQL database, a sweep of
  anything an earlier run left behind after a crash, one shared check with the console's own permission check, and secrets
  hidden in the report by pattern as well as by value.
* **Network page, what 4.1.4 did not do yet:**
  * Double NAT is only seen as a disagreement between the route and what clients are told (no hop count yet); the default
    route of a layer-3 switch is not read; networks are shown as /24 groups.
  * An optional SNMP read of the firewall or router itself (interfaces, routes, forwarding), and topology read from the
    connectors (FortiGate interfaces and routes, OPNsense gateways, which UniFi or Meraki access point a client uses).
  * Manual port placement covers switching a port off only; a device behind a switch that gives no forwarding table gets a
    port picker on its panel instead of a link to the map; the Response page gets a setting for how long its history is
    kept; an optional search over the settings.
* **Capture that survives a missing interface:** DENIS starts even when a configured mirror port has no link, reports the
  interface as degraded (link down, missing, capture error, no traffic), recovers by itself when the switch or adapter
  returns, tells you once when monitoring is degraded and once when it is restored, and lets you add, disable, remove and
  re-check capture interfaces from Settings → Capture.
* **Monitored networks in the console:** the networks seen on mirror ports are listed, added and removed in Settings → Capture
  (saved, applied without a restart, never learned from traffic, never switching on active scanning); optionally mapped to the
  capture interface that sees them; Health says when an interface has no network coverage.
* **One device, several interfaces:** a firewall seen on its WAN and LAN addresses, as an SNMP device and as an enforcement
  connector is one device in the inventory; a Respond menu that stays open during background updates; the actions offered for
  a device follow where it really is (which firewall is on its path, which port it is really on).
* **A fuller network map:** switches, firewalls, routers and access points with the links between them as a best guess from what the devices report, each link marked as confirmed, guessed or set by hand; an administrator can correct a link by dragging a connection from one device to another, and the Equipment list can be ordered by this wiring.
* **Response from rules:** each detection rule gets an action setting: only notify, prepare the response for an administrator to approve with one click, or carry it out automatically (automatic stays experimental, off by default and behind the same safety checks and limits as every other action).
* **Palo Alto without waiting for a commit:** blocking and releasing a device through a dynamic address group and a tag registered over the API (seconds instead of a commit that can take minutes); the commit-based method stays as the fallback.
* **Supply chain and documentation:** a software bill of materials (CycloneDX and SPDX) with every release, a daily check of dependencies for known vulnerabilities, an updated architecture guide, a description at the top of every large module, a complete reference of the API endpoints added since 4.0, and a Cyber Resilience Act readiness document.
* **Equipment page:** one tidy, aligned list without sideways scrolling, one entry per physical device (a firewall that is both a connector and an SNMP device is shown once), real device names, details on demand, rows in a saved order you choose, and optionally ordered by how the devices are wired.
* **Notifications:** messages name the device (name, address, hostname), and for an outside address its reverse DNS name and
  country; a notification centre in the console for things you should know (released, extended, done automatically, failed,
  degraded).
* **Connectors:** FortiGate documentation for a customer to set it up alone (API permissions, trusted hosts, verification,
  troubleshooting) and its hardware results; MikroTik hardware results and follow-ups; every option of a connector is
  enforced by the server, not only shown in the console.
* **Smaller findings of the internal code reviews:** the stricter wording rule for the reason you type, texts that come from
  the server being shown as they are, and the Autopilot figures read in one query.
* **Smaller fixes and answers:** a missing value shown as the word "null" in the block dialog, and a short guide on when a network behind a router needs its own capture cable and when a mirror alone is enough.
* **Fresh screenshots** for the docs and the website, and the rest of the long-text reduction (the "?" tooltips outside
  `index.html`).

## Review findings still open

Smaller findings from the internal code reviews are tracked privately and fixed in the next releases.

## After 4.1: roadmap (from the independent architecture audit)

Added 2026-10-10. Design, reasons, data models, tests and open decisions are kept in the project's design notes
(section numbers in brackets). Effort in implementer-days, ±40 %; hardware lab time not included. Order inside a
release is the order listed. No marketing claim of "high availability", "validated with vendor X" or "MSP-ready"
before the evidence listed in §3.3 exists.

**Planned for 4.1** (identity pulled in where feasible). Status at the 4.1.0 release: the VLAN part of
network identity is built (see "4.1.0: delivered" above); the residual audit fixes were re-checked by the full code
review (fixed, or deferred to the items below); the stretch items remain open.

- Residual audit fixes, about 6 d: per-tenant ingest lock, `BAD_TIME` per tenant, one failing tenant no longer stops
  start-up, agent batch sequence saved before its flow, DNS and alert steps so a retry never counts twice (the sequence is not in one transaction with the events; 4.5.4 adds a ledger of the steps, see PS-01), isolation suite reads multi-line routes, NAC device writes and
  the switch poll ask the HA lease, standby waits out the lease before acting, `may_act` on enabling enforcement [§1].
- Network identity, minimal increment, about 12 d, no migration, unchanged default behaviour: VLAN read from tags and
  the ERSPAN header and carried on address claims; cross-VLAN conflicts annotated (setting, default alert); routed
  mirror no longer makes the router claim host addresses; per-device VLAN and source evidence; same MAC on several
  VLANs flagged, never merged; capture source id with an overlap warning; switches and NAC connectors bound to a
  site, site-aware topology and NAC targeting; stretch: VRRP/HSRP virtual MACs [§4 Part B].

**4.3 Correctness under failure** (45-60 d)

- An OpenAPI specification of the API and narrower API tokens (limited scopes and expiry).
- Removing code repeated across the connectors and splitting the largest source files, with no change of behaviour.

- A PostgreSQL-enabled release binary (`--features postgres`) next to the standard one, so high availability does not need a self-built program. (Shipped in 4.2.1.)

- Leader-epoch fencing of every PostgreSQL write, cursor and NAC intent row; DB-side fencing of the old leader [§5.3]
  (audit F2-1). *Moved to 4.4.0 and merged there (Experimental); see "4.4.0: delivered".*
- Per-tenant data keys under the master key, tenant id in the associated data, tenant stamp, rotation, export with
  passphrase [§5.5] (audit F6-5 / T6-7). *Moved to 4.4.0 and merged there.*
- Enforcement orchestrator: snapshot and undo before the write, pending row and audit in one transaction; PAN-OS
  partial commit, SonicWall without override, Juniper commit confirmed, NSX revisions [§5.4]. (Already in 4.1:
  server-side plans stored in the database and spent once, device I/O on a thread of its own that a disconnecting
  client cannot cancel, and one central target guard, see `src/nac_orchestrator.rs`.)
- Real-equipment validation with a compatibility matrix (data file, API, UI, generated doc), live harness, fault
  proxy, recorded fixtures: SNMP (Cisco, HPE/Aruba), FortiGate, UniFi first [§5.1].
- Two-machine HA fault-injection suite, 24 h soak and load, tenant measurement at 10/50/100 [§5.3, §5.9, §6]. *Moved: the
  local fault lab is merged in 4.4.0; the run on a managed service, the soak and the 10/50/100 measurement are still open.*
- OT visibility counters (fragments, undecodable segments, IPv6 when `--ipv6` is off), GRO guidance [§5.10].

**4.4 Network identity** (30-40 d)

- Address spaces (VRF), L2 domains, capture source registry, per-device L2 evidence table, admin-confirmed split of
  one MAC into two devices (the mirror of join) [§4 Part A].
- ~~Mirror deduplication~~ Shipped in 4.3 (`src/capture_dedup.rs`: modes off, observe and on per capture source, merging across
  interfaces, industrial frames never removed, a safety valve).
- Site-limited administrators may act on their site's switches and connectors; Palo Alto and Meraki validation;
  COTP fragment carry; CSV import site column [§5.1, §5.10].

**4.5 Delivery and tenancy hardening** (25-35 d)

- Delivery records with idempotency keys where receivers support them, `--webhook` made durable; stated plainly:
  at least once, never exactly once [§5.7]. *Moved to 4.4.0 and merged there.*
- Suspend that stops ingest and jobs, tenant hot-add and delete, per-tenant quotas, egress policy for
  tenant-configured targets [§5.9].

**MSP scale** (30-45 d, only if an MSP customer needs it; now under "Future releases")

- 100+ tenants with measured limits on PostgreSQL [§5.8, §5.9]. (Tenants in PostgreSQL, one schema per tenant, and
  multi-tenant HA are in 4.4.0 as Experimental; only the measurement at scale stays here.)

**Not planned:** general TCP stream reassembly (4.1's bounded framing plus visibility counters instead) [§5.11];
validating all nineteen simulator-only connectors (on demand; the rest stay "simulator only") [§3.2].

## On request

These remain genuinely demand-driven — nothing moves them until the stated trigger happens.

* **Windows packaged collector** (carried over from an earlier roadmap item; M,
  verification-heavy). The service wrapper and installer are written (v2.62.0) but unverified.
  Still needed: run the wrapper for real, wire the privilege/service-account decision into
  `install`, a longer capture run, and CI that links the Windows binary. Do it whenever the
  Windows machine is to hand. See [docs/deployment.md](docs/deployment.md#windows-and-macos).
* **SAML** (carried over from item 3; L, 6/10). Start when a named customer is blocked in
  procurement. It must inherit H2's rules: link on IdP entity id/NameID, never email, and fail
  closed when no allowed domains are configured.
* **Qualys** (carried over from item 3; M). Start once API access on the target tier is confirmed
  and a customer is asking. `vulnscan.rs:24-38` has the scoping. Tenable.io already works through
  the Nessus code.
* ~~**Policy-triggered enforcement**~~ (deferred from 4.0.0). Built in 4.1.0 another way: a zone policy with
  `auto_enforce` drives automatic blocking at automation level (b) (`src/nac_auto.rs`), experimental and off by
  default; see [docs/enforcement.md](docs/enforcement.md). The original request, the 4.0.3 phase A and the design are
  in the project's design notes.

## Parked until real data exists

* Wireless (monitor-mode) intelligence. If a segment asks, start from controller APIs.

## Verification still owed

*These stay on the list until they are done. A penetration test is planned, by independent people, after the feature set is frozen.*
* ~~Master/agent across a real network~~ Verified 2026-09-29 over Tailscale with a self-signed
  CA. Still owed: TLS with a public CA, and running behind a reverse proxy. A `--passive-only`
  flag is worth adding for future tests against networks that are not entirely your own.
* Passkeys with a physical security key or phone (verified with software authenticators only).
* OpenObserve, syslog, Elasticsearch/OpenSearch and the chat/e-mail/PagerDuty/Jira/ServiceNow integrations
  against the real services (each is tested against a local fake server, not the genuine article).
* SSO (OIDC) against a real identity provider (docs/security.md).
* The eight CMDB/cloud/EDR sources (Entra ID, Intune, Active Directory, Jamf Pro, Azure, AWS, GCP, Microsoft
  Defender for Endpoint) and the Nessus import against a real tenant/directory/instance/subscription/account/project.
* The SNMP switch reader against real switches from any vendor (docs/switches.md). Item 15 depends
  on it.
* Detections on real industrial traffic (verified with hand-built frames and replay, and now also public recordings of
  S7comm-plus, MMS, GOOSE and PROFINET; see "Industrial protocol expansion" for what is still hand-built only).
* IPv6 on a genuine dual-stack network ([docs/concepts.md](docs/concepts.md#ipv6-optional)).
* The Windows service wrapper and installer (see "On request" above).
* A penetration test by independent people (planned after the feature set is frozen).

## History and older item numbers

Items 1 to 36 (with 9a, 10a, 16a, 16b), the 4.0.2 follow-ups, the industrial protocol expansion of 4.1.0, the triage of
the external 3.5.0 review (A-01 to A-03, S-, C-, Q- IDs) and the 3.5.0 UX review are in
the project's roadmap history, under the same numbers that code comments cite. Items 21 to
36 (enforcement connectors) are done; the "known bug with a design" (two collectors on one segment) is resolved.
Still open from there:

* **A-02** (decision pending): a SQLite read pool (one writer, two to four readers) before 50,000 devices per
  database; measured in the project's design notes. Supported today: up to 10,000
  devices per database with up to four concurrent console users.
* **A-03** stays a release gate (`tools/check-pg-release-gate.sh`, run by `tools/pre-release.sh`).
* The open questions of the 3.5.0 UX review (primary customer, risk score, primary queue) wait for real customers.
