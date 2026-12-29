# DENIS

**Know every device. Understand your network. Detect what matters.**

**Self-hosted network visibility and detection (NDR) for IT, IoT and OT**, with optional, administrator-approved response (NAC-style containment) through the switches and firewalls you already own. Passive-first, no endpoint agents, one Rust binary, every score explained.

[![Latest release](https://img.shields.io/github/v/release/stefanmesaros/denis)](https://github.com/stefanmesaros/denis/releases/latest)
[![License: DENIS Community License](https://img.shields.io/badge/license-DENIS%20Community-blue)](LICENSE)

DENIS is **not** a SIEM, an AI security platform, a SOC replacement or a UTM/firewall appliance. It does not sit
inline and, by default, it does not block anything on its own. Enforcement is off by default; when an administrator
switches it on, DENIS can act through 22 kinds of connectors (SNMP switch ports, firewalls, controllers, cloud and
hypervisors): block or quarantine a device, block a flow, end its sessions or switch a port off, each one confirmed by
an administrator (see [Enforcement](docs/enforcement.md)). Automatic enforcement by rules (level (b)) and letting
Autopilot block (level (c)) are experimental and off by default. Otherwise it is a passive, out-of-band layer underneath
those things: an always-current inventory of what is actually on your network, who each device talks to, and an
explainable alert the moment that changes. A UTM controls what crosses your perimeter; DENIS shows what is happening *inside* it,
including the east-west and OT/industrial traffic a perimeter box was never in a position to see.

> **What DENIS can and cannot see.** DENIS only sees the traffic its sensor receives. Device-to-device (east-west) and OT
> traffic need a mirror/SPAN port or a tap and `--flows` (or `--profile ot`). Active discovery (ARP sweep, ping, light
> port scan) is on by default and can be switched off per network or with `--passive-only`; industrial devices are never
> probed. Response is off by default and a person approves every action. Verified on lab equipment: Cisco Catalyst
> 2960-X, FortiGate 40F, Palo Alto PA-220, MikroTik E50UG, UniFi Cloud Gateway Ultra and TP-Link Omada (the controller's own client block), and in vendor sandboxes or a
> lab account: Cisco Catalyst 9300 and 9200CX, Cisco FTD through FDM and through FMC (virtual) and AWS, for the actions
> listed in [Enforcement](docs/enforcement.md); all other connectors and actions are Experimental. DENIS is not a replacement for
> 802.1X NAC, EDR, a firewall or a SIEM. Free signed binaries for personal, non-commercial use up to 100 devices;
> organisations need a licence, with a free 30-day evaluation ([License](#license)).

![The DENIS console on demo data: the Dashboard, with the left menu (Dashboard, Devices, Alerts, Incidents, Findings, Network; Records: Traffic, Events, Audit log; and more), the counts of open incidents and alerts, what needs attention and the trends](docs/img/dashboard.png)

**[See DENIS in action →](#demo-try-denis-without-installing-a-sensor)** no capture, no login, a fictional company already loaded.

---

## The problem

Most small IT teams know their laptops and servers. They usually do **not** have a current answer for:

* What is actually on my network — every printer, camera, smart-plug, PLC, someone's personal router?
* What *is* this device, and how sure are we?
* Who is it talking to, and is that normal?
* What changed since yesterday?
* Of everything flagged, what should I look at first?

Spreadsheets go stale the day after you write them. DENIS answers these questions continuously, by watching the
network itself rather than trusting whatever was last typed into a CMDB.

## What DENIS does

1. **Discover.** Passive listening (ARP, DHCP, mDNS, SSDP, LLDP/CDP, PROFINET, TCP/IP stack fingerprints) plus
   polite active discovery (ARP sweep, ping, port scan). Industrial devices are only ever listened to, never
   probed. A security tool on the same network may report the sweep as a port scan:
   [what to do](docs/security-tools.md); the port scan and the ping can each be switched off.
2. **Identify.** Manufacturer from the IEEE OUI registry; device type and operating system from weighted evidence
   (DHCP option lists, mDNS, SSDP, open ports, names…) — every guess lists the rules behind it, and your correction
   always wins. Where a service reveals it, DENIS reads the product and version from nine banners (SSH, FTP, SMTP,
   HTTP, Telnet, MySQL/MariaDB, SMB, MSSQL).
3. **Understand.** A per-device traffic baseline (destinations, ports, volume, active hours — needs `--flows`), an
   industrial communications matrix (who talks to whom, over which protocol, reads vs. writes vs. control), "Top
   talkers" leaderboards for who is moving the most data, and — for any public IP address mentioned anywhere —
   country (flag included), ASN, AS organisation and reverse-DNS hostname from a local GeoIP database (DB-IP Lite
   by default, auto-updated monthly, or your own licensed MaxMind file), never a live lookup that sends your
   traffic's addresses to a third party.
4. **Detect, with a score you can read.** New device, rogue DHCP server, ARP hijack / gateway takeover, a new
   destination or port, unusual volume or hour, a device gone silent, a burst of newcomers, contact with a
   known-bad address — each scored 0–100 with the factors behind the score and what to do about it. No black-box
   number: every point is attributed to a named reason.
5. **Protect OT.** Passive decoding of Modbus, S7comm and S7comm-plus, EtherNet/IP-CIP, DNP3, BACnet, OPC UA, IEC 60870-5-104,
   IEC 61850 (MMS, GOOSE, Sampled Values) and PROFINET IO (CODESYS is recognised only);
   alerts for control commands DENIS can see on the wire (a PLC stop, a program download; not S7comm-plus stop or download,
   and a command sent over an encrypted channel can be missed; messages split across TCP
   segments or IP fragments are followed: see the OT guide), traffic crossing the network boundary, Purdue-level skipping, and writes from a device that
   should only ever read.
6. **Manage the register.** Owner, location, serial number, asset tag, warranty, criticality, tags, custom fields,
   120+ icons, 120+ device types, full change history, a review queue for new devices, CSV import/export.
   Optionally cross-referenced against **Microsoft Entra ID, Intune, on-premises Active Directory, Jamf Pro, and
   Azure / AWS / GCP virtual machines** (CMDB import, Settings → Integrations): read-only, matched by exact
   hostname, shown as extra context on the device's own panel (OS, compliance state, power state) — never used
   to override a device's own fingerprinted identity. A Nessus / Tenable.io scanner's findings can be imported
   the same way, matched by IP then hostname.
7. **Report.** *Findings* (known-exploited vulnerabilities and end-of-support software matched against what a
   device's banner actually revealed, Telnet/RDP exposed, a lost device still online, no owner, an expiring
   warranty…) with **Verify fix** and **Accept risk**; a *Compliance* view showing where your register and
   detections already give you evidence for CIS Controls v8, NIST CSF 2.0, IEC 62443-3-3, NIST SP 800-82,
   ISO/IEC 27001 Annex A, NIS2, DORA, PCI DSS v4.0, HIPAA, SOC 2 and CMMC 2.0; and *Reports* kept on the server to
   view, download or print.

## Why DENIS

* **Visibility first.** You cannot secure a device you do not know exists. Everything else follows from a
  complete, current register.
* **Passive-first, safe for OT.** Discovery leans on listening, not probing; industrial devices are never
  actively scanned. Detections there require a mirror/SPAN port, by design.
* **Explainable, not a black box.** Every score names the rules that produced it. Every device-type or OS guess
  lists its evidence. If DENIS is wrong, your correction always wins over its guess.
* **Self-hosted, one binary.** No agents on end devices to deploy, no external service to trust with your network
  data, no database server to run. `denis run` is the whole install.
* **IT, IoT and OT in one place**, instead of a separate tool (and a separate learning curve) for each.

## Real example

*(what this looks like in the console, from the actual detection logic — not a hypothetical)*

1. A device DENIS has never seen answers a DHCP request. It gets added to the register immediately, flagged
   **needs review**, and its manufacturer/type guess appears with the evidence behind it (say, a DHCP option list
   and an mDNS name pointing to "Espressif" — an IoT module).
2. For the next **learning period**, DENIS builds a baseline for it: which destinations it talks to, which ports,
   how much data, at what hours. Nothing about this device is alerted on yet — only logged — so the baseline is
   not poisoned by an alert storm on day one.
3. Once the baseline exists, the device is judged against it. If it suddenly talks to a destination it has never
   used, opens a port it never had, or moves far more data than usual, that raises a scored alert — e.g. `new
   destination +40`, `unusual volume for this device +25` — with the exact factors listed.
4. You open the alert, see *why* it fired and *what to do about it*, and either **Acknowledge** it (handled) or, if
   it is a known-good pattern for this device, add an **exception** so it never fires for that device/type/network
   again.

Every step above is real DENIS behaviour (`src/detect.rs`); you can watch it happen yourself in the bundled demo.

## Quick start

### Try DENIS in 2 minutes — no sensor, no real traffic

```bash
./denis demo --db demo.db load && ./denis serve --db demo.db --insecure-no-auth
```

Loads a fictional mid-size company (routers, servers, printers, cameras, laptops, an OT production line — 40+
devices, open alerts, findings, an OT communications matrix already populated) and serves the console with no
login, capturing nothing, on this machine only. The console header shows a *Demo data* chip while demo data is loaded;
remove it under *Settings → Data → Demo data and reset* when you are ready for your own network.
Everything is explorable: the register, alert scoring, findings (including known-exploited CVEs and
end-of-support software matched against fictional banners), the OT communications matrix, compliance mapping and
reports — nothing you do here touches a real network. More: [Demo](#demo-try-denis-without-installing-a-sensor).

### Monitor a real network

```bash
./denis run          # one-time admin password in ./first-admin-password; open https://localhost:8080 (self-signed by default)
```

On a new installation the console opens on the **Setup guide**: it asks where your network comes from (a controller or firewall it can read, the machine's own network, a mirror port), can set up an e-mail address and a weekly summary, shows one checklist of first steps that DENIS ticks off itself, and a first look at what it found ([Quick start](docs/quickstart.md#2a-the-setup-guide-your-first-look-at-the-network)).

`denis run` needs to see the traffic it should watch. On a normal switch, that means the interface it captures on
(auto-detected, or `--iface`) sees at least ARP/broadcast/multicast traffic for the segment — enough for passive
discovery and the active sweep. **Per-device traffic baselines and OT communications** need more: a **mirror/SPAN
port** (or a network tap) so DENIS actually sees device-to-device traffic, not just what reaches its own NIC — set
one up under *Settings → Capture → Network interface* and start with `--flows` (or `--profile ot` for an industrial network).

**Install as a permanent service on Linux** (downloads a signed release, creates a `systemd` service, picks a free
port, prints the address and the one-time admin password):

```bash
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install
```

Details, uninstalling and upgrading: [Deployment](docs/deployment.md). The one line downloads the installer, checks
it against the release's signed list with the release keys written in the line itself (it needs OpenSSL 3), and only then
runs it. Prefer to read the script before running it as root? See
[Check the installer by hand](docs/deployment.md#installing-on-a-linux-server-a-permanent-service), or
[Manual installation](docs/deployment.md#without-the-installer).

**Or with Docker** (a demo, no real capture; see [docs/docker.md](docs/docker.md) for monitoring a real network,
which needs host networking and two Linux capabilities — spelled out there, not hidden in a flag):

```bash
docker compose up demo
```

## Demo: try DENIS without installing a sensor

Covered above in [Quick start](#quick-start) — the same one command loads a fictional company and serves the
console with no login and no capture. Use it to see what DENIS actually looks like before you point it at a real
network, or whenever you just want to look around without touching anything real.

**Documentation** (also inside the console, with screenshots): [Quick start](docs/quickstart.md) ·
[Console tour](docs/tour.md) · [Concepts](docs/concepts.md) · [Asset management](docs/asset-management.md) ·
[Detection rules](docs/detection-rules.md) · [Alerting](docs/alerting.md) · [OT guide](docs/ot-guide.md) ·
[Switches and port health](docs/switches.md) · [Service checks](docs/service-checks.md) ·
[Configuration changes](docs/config-changes.md) · [RADIUS accounting](docs/radius-accounting.md) ·
[Branding](docs/branding.md) · [Export & SIEM](docs/export.md) · [Deployment](docs/deployment.md) ·
[Docker](docs/docker.md) · [Operations](docs/operations.md) · [Updates](docs/updates.md) · [Security](docs/security.md) ·
[Security tools that may flag DENIS](docs/security-tools.md) · [API](docs/api.md) ·
[Troubleshooting](docs/troubleshooting.md)

**Compliance:** [Software bill of materials (SBOM)](docs/compliance/SBOM.md) ·
[Cyber Resilience Act readiness](docs/compliance/CRA.md) (a preparation document: DENIS is not certified and makes no
claim of conformity)

An incident with the alerts behind it, how your equipment is cabled and how DENIS knows each cable, and the
notifications in the bell; below them the industrial communications matrix, compliance mapped against your actual
register and the monitored networks under Settings, Capture: six of the console's 20-odd pages
([more screenshots in the console tour](docs/tour.md)):

<p>
<img src="docs/img/incident.png" width="32%" alt="An incident scored 100: two alerts about the finance file server, its timeline, the device involved and the related findings">
<img src="docs/img/network-links.png" width="32%" alt="Network map: switches, routers and access points with each cable marked confirmed by LLDP, a best guess from the forwarding tables, or set by hand">
<img src="docs/img/notifications.png" width="32%" alt="The notification bell open: five notifications, one marked high and two marked warn, each with an Open button">
</p>
<p>
<img src="docs/img/ot.png" width="32%" alt="Industrial (OT) devices and their communications matrix">
<img src="docs/img/compliance.png" width="32%" alt="Compliance mapped against CIS, NIST, IEC 62443 and more">
<img src="docs/img/settings-capture.png" width="32%" alt="Settings, Capture: capture interfaces, three monitored networks with their port scan and ping settings, and Active probing">
</p>

4.6.1 (2026-11-22) is a review release: equipment that answers badly is read honestly (an empty or unknown answer is
"cannot tell", never "released"; a change that disappeared is closed after two readings), the console never shows a failed
request as good news, MSP link changes are finished even when they stop half way, six one-shot detection rules no longer
lose an alert, updates and agents are safer, and the web console, the agent port and phone approval are hardened. New
installations refuse local addresses for notification channels, integrations and connectors and need `--trusted-proxy`
for a reverse proxy on the same computer; upgraded installations keep their behaviour (see the
[changelog](CHANGELOG.md)).

4.6.2 (2026-11-25) brings a new Dashboard (six numbers that each open their list, Needs attention in groups, all trends on
one page, and a bar of a chart opens the list cut to that time). Every kind of connector now asks the kill switch and the
high-availability lease before each request of a change, and a change that stops half way ends as "not confirmed", never
as in force. Read-back is honest: a block that was changed or is only partly there is reported so, and a release that
cannot find the object says it cannot tell. A WatchGuard block counts as in force only after a completed deployment, and a
port action needs the device to have been alone on its port for 7 days. Detection reads the device before it learns, so a
failed database read no longer loses an alert. The MSP pairing code `dml3.` also covers the address, and a Disconnect or an
Unlink stops what a master reports to its MSP. The signed file of the shipped lists (dynamic DNS and file-share domains)
is now published with every release, and on PostgreSQL a long backup completes and a paused leader stops acting at once.

New in 4.6: port health for switches (traffic, errors, restarts, processor, memory, PoE and link changes, with hourly
figures kept 90 days by default, up to 400), service checks (ping, a TCP port, a DNS question or a web page, asked from the DENIS server),
configuration change tracking (that a change was observed, not what changed or who: Cisco switches, Palo Alto, MikroTik and
Omada, FortiGate and UniFi in part) and network sign-ins from RADIUS accounting (802.1X; DENIS is not a RADIUS server). All
four are **Experimental**: port health is off for the switches you already have (on for a switch added later), the other
three are off until you switch them on. Also new: one *Needs attention* list on the Dashboard, a
*Network* menu of Map, Equipment, Service checks, Sign-ins, Configuration changes, Response and Network setup, a Health page
in five parts, one setup guide, safer updates (a copy before the database is changed, automatic responses held until the
update is confirmed, and from 4.6.0 on often a way back by swapping the program only), and remote sites that keep what they
saw while the master is away ([switches](docs/switches.md#port-health-traffic-errors-and-restarts-experimental-460),
[service checks](docs/service-checks.md), [configuration changes](docs/config-changes.md),
[RADIUS accounting](docs/radius-accounting.md), [updates](docs/updates.md)).

New in 4.5: threat lists (your own and from other sources: plain, CSV, STIX, TAXII, MISP) with alerts and prepared blocks, alerts that say whether a match was an exact address, a range or a whole network provider, block by name on FortiGate, Palo Alto and MikroTik (Experimental), a new Respond dialog and follow-up questions in the AI assessment ([threat lists](docs/threat-lists.md), [enforcement](docs/enforcement.md)).

New in 4.4: the Start page with the first look at a network, rules written as a sentence that can be tried first, and an MSP's list of
customers ([quick start](docs/quickstart.md), [detection rules](docs/detection-rules.md), [MSP management](docs/msp-management.md)):

<p>
<img src="docs/img/start-first-look.png" width="32%" alt="The Start page: five stages, three numbers about the network, what to do next, what DENIS is not seeing and what is on and off">
<img src="docs/img/rule-editor.png" width="32%" alt="The rule editor: a rule as one sentence, its conditions and what it would have done over the last seven days">
<img src="docs/img/msp-customers.png" width="32%" alt="Settings, MSP customers: four customers with their state, the access level, the license and the active devices">
</p>

## Features

| Area | DENIS |
|---|---|
| Discovery | Passive (ARP, DHCP, mDNS, SSDP, LLDP/CDP, PROFINET) + active (ARP sweep, ping, port scan) |
| Asset inventory | Owner, location, serial, tag, warranty, criticality, tags, custom fields, history, CSV import/export; the devices list shows each device's actual 0-100 risk number next to its priority word |
| Fingerprinting | Vendor (IEEE OUI), device type & OS with weighted, listed evidence; product/version from 9 service banners; JA3/JA3S TLS client & server fingerprints; a fleet-wide *Software* page (product × version × devices) |
| Anomaly detection | Twelve more detections in 4.4 (a flood of hardware addresses, a cloned host name, a rogue network device, a dynamic-DNS name used for the first time, name poisoning and more; three are Experimental), which arrive switched off and wait on the Rules page. New device, rogue DHCP, ARP hijack/gateway takeover, new destination/port, unusual volume/hour, silent device, internal host sweep / port scan, known-bad addresses, your own network watches, a device switching to a never-before-used DNS resolver, a connection opened from the internet to one of your devices (a port forward to a solar inverter or a camera) — each with an explainable 0–100 score. IPv6 (new destination, NDP mismatch, rogue router advertisement) is opt-in, see [docs/concepts.md](docs/concepts.md#ipv6-optional) |
| Quieter alerts | A routine event (a provider a device already uses, random peer-to-peer ports, a phone that is away) is kept in the console and in a **daily digest** instead of being pushed, with the reason it was kept quiet; known providers are learned per device. Threat-list matches, rogue DHCP, industrial control commands and the like are never kept quiet |
| Autopilot (experimental) | Off by default and **experimental**: it triages alerts, explains each in plain language and asks one specific question at a time, in the console or on a phone through Telegram, ntfy or web push. It starts in shadow mode (it records what it would have done, for at least 7 days). By default it does not block anything and its proposals have no block action (the only exception is a separate, off-by-default, highly experimental option that you must switch on yourself: Autopilot may block); it can file away low-importance alerts only if you allow it, with an undo. It can miss real threats ([Autopilot](docs/autopilot.md)) |
| Passive DNS | Opt-in, off by default: remembers which name each device looked up (not just the address it connected to), shown next to addresses in alerts and on the device page, searchable in Ask DENIS ("which devices looked up evil.example?") — see [docs/passive-dns.md](docs/passive-dns.md) |
| AI visibility | Which devices talk to which AI services (a short, sourced list; names and byte counts only, never what was said), a decision per service (Allowed, Not allowed, Not reviewed) that changes alerts and never traffic, three alert rules, an opt-in daily overview with its own page and a frozen section in saved reports, and AI servers (Ollama and similar) found on the network. Off or opt-in, no user names in reports, nothing verified on a real network yet — see [docs/ai-visibility.md](docs/ai-visibility.md) |
| Syslog input (Experimental) | New in 4.8, off by default: DENIS receives the log lines your switches, firewalls and Linux hosts already send (UDP, TCP, TLS), keeps them for a bounded time, shows them in a list and raises an alert when equipment reports a burst of failed sign-ins or a configuration change. Not yet run on real equipment ([syslog input](docs/syslog-input.md)) |
| AI assistants read DENIS (MCP, Experimental) | New in 4.8, off by default: an assistant with a token made for it can read a fixed list of tools (open incidents, one device, recent alerts), never change anything; every call is recorded, and what leaves is stated before an administrator switches it on ([MCP](docs/mcp.md)) |
| Looking after the computer (Experimental) | New in 4.8, off by default: a small separate host helper, not DENIS, can check for updates, install security updates and restart the DENIS service on the Linux computer DENIS runs on, from a fixed list of operations ([host care](docs/host-care.md)) |
| Planned devices | New in 4.8: devices that are ordered but not yet on the network are kept as records of their own (a CSV import, matching to the device when it appears, a notice when one is overdue); a planned device is never counted as a device ([asset management](docs/asset-management.md#planned-devices)) |
| Addresses of a network | New in 4.10: which addresses of a monitored network devices were seen with, and which are without a record (read only). |
| Another disk | New in 4.10, Experimental: backups, or the data, on another disk of the computer. See [docs/operations.md](docs/operations.md). |
| Traffic page | New in 4.9: which device talked to which address, with the protocol, direction, source port and the name the address had in DNS; search, filter, CSV export, and the same view in a device's own window. The records are kept per site, have their own place limit (Settings, Data) and show when records were lost. See [docs/traffic.md](docs/traffic.md). |
| Backups and restore | New in 4.9: a backup includes the operators, MSP customers and their links, and `denis restore` puts them back (and can undo itself). The copy sent to a managing service provider never holds them, and a backup that could not include them says so in Health. See [docs/operations.md](docs/operations.md). |
| Capture cores | New in 4.9: you choose the processor cores DENIS may use for capture (Settings, Capture, or `--capture-cpus`); nothing is pinned unless you set it. See [docs/deployment.md](docs/deployment.md). |
| OT protocols | Modbus, S7comm, S7comm-plus, EtherNet/IP-CIP, DNP3, BACnet, OPC UA, IEC 60870-5-104, IEC 61850 MMS (and ICCP), GOOSE and Sampled Values, PROFINET IO (passive decode; CODESYS recognised only), over IPv4 and, with `--ipv6`, IPv6. Messages split across TCP segments are followed, and IP fragments are put back together within fixed limits |
| Mirror tunnels | Opt-in, off by default: a mirror delivered inside ERSPAN, GRE, VXLAN (AWS Traffic Mirroring, Azure vTAP) or Geneve is unwrapped and read like a normal one. Verified on hand-built frames and public sample captures only, not yet on real switches or cloud mirrors ([tunnel mirroring](docs/tunnel-mirroring.md)) |
| VLAN-aware identity | VLAN tags (and the ERSPAN header) are read and shown per device; an address claimed from two VLANs is annotated as such, and the same MAC on several VLANs is one device, flagged and never merged |
| Communications matrix | Who talks to whom, which protocol, reads/writes/control commands |
| Zones & segmentation policies | Group devices into zones (by subnet, type, tag or a pin), write allow-list and zone-boundary policies, and a live `segmentation_violation` rule that judges every observed flow against them — a zone × zone matrix shows what's actually covered, honestly separating "nothing seen" from "not covered" when east-west recording is off. A new policy starts in a silent record-only mode; "freeze this device's behaviour" turns its own observed traffic into a reviewable draft, never saved until confirmed |
| Control coverage | Which devices your directory, device-management, scanning and endpoint-protection tools do and do not reach, shown per device as managed / scanned / protected, with "no match" and "not managed" kept separate, tracked over time against goals you set — see [docs/coverage.md](docs/coverage.md) |
| One workflow for alerts, incidents and findings | Acknowledge, resolve or reopen an alert, incident or finding with a required reason, every decision written to a log; an incident's decision reaches its own alerts only, never findings or other incidents |
| Dashboard | The home screen, everything on one page: six numbers that each open their list (open incidents, open alerts, high risk devices, findings, needs review, devices), a short summary, one **Needs attention** list in groups (an open security incident first, then faults, monitoring, data gaps and notes; at most three lines per group and seven in all), one panel of top exposures, recent alerts and findings, and the trends; a bar of New devices or Alerts raised opens that list cut to that time. Each line says how DENIS knows; an empty list says what is watched and what is not, not "all good" |
| SNMP topology | Switch ports, LLDP neighbours, MAC-to-port physical map, over SNMPv2c or SNMPv3 (a read-only user; Cisco switches are read per VLAN). Tried on two real switches (a Cisco Catalyst and a D-Link), not per vendor. New in 4.3: any managed switch with standard SNMP can be read, and its port control is Experimental ([switches](docs/switches.md)) |
| Network section | *Network* has, since 4.6, **Map** (zoom, search, groups, cables that DENIS marks confirmed, best guess or set by hand), **Equipment** (one table of every switch, firewall and controller, with a product-first *Add equipment*), **Service checks**, **Sign-ins**, **Configuration changes**, **Response** and a guided **Network setup** in seven steps. UniFi and Meraki controllers can show the clients they see on the map, read only (Meraki is Experimental). The **Health** page has five fixed parts: the verdict, problems grouped, one monitoring row per function (also for one that is off), this server, and background work |
| Port health (Experimental) | New in 4.6, read only over the existing SNMP read path: per port the traffic in and out, use, errors and discards, link changes and a link that keeps changing, PoE; per switch processor, memory and restarts. 8 days of samples by default (1 to 30) and hourly figures kept 90 days by default (up to 400). Tick a link to be told when it goes down. The events are notices, never alerts. Off for the switches you already have, on for a switch added later; read by the DENIS server, not by a remote agent. Tested against a stand-in switch only, not yet on a real switch ([switches](docs/switches.md#port-health-traffic-errors-and-restarts-experimental-460)) |
| Service checks (Experimental) | New in 4.6: a ping, a TCP port, a DNS question or a web page (HTTP or HTTPS, a `GET` without credentials, with the certificate dates), asked from the DENIS server for the hosts an administrator types. Each check is healthy, degraded, not reachable from this server or not known; a service that stops answering raises one notice, never an alert. Not run under `--passive-only`; not yet run on a customer network ([service checks](docs/service-checks.md)) |
| Configuration changes (Experimental) | New in 4.6, off until you switch it on per device: DENIS tells you that a change was observed, never what changed or who, and stores no configuration. Cisco switches: a change, whether it was saved, a restart with unsaved changes (not yet run on a real switch). Palo Alto: a commit, and changes that wait for one. MikroTik RouterOS 7: the router's change history. Omada: the site's audit log. FortiGate and UniFi in part only (a fixed list of tables; what the controller pushes to devices). The firewall and controller reads rest on measurements in the owner's lab ([configuration changes](docs/config-changes.md)) |
| Network sign-ins (802.1X, Experimental) | New in 4.6, off by default: DENIS receives RADIUS accounting records (RFC 2866) from your switches or your RADIUS server on a UDP port and shows who is signed in on which device, through which access device and port. DENIS is **not** a RADIUS server: it never answers a sign-in and cannot end a session from this page. First verified on a Cisco Catalyst 2960-X with FreeRADIUS (Start, Stop and Interim records); everything else is not yet run on real equipment. User names are shown to editors and administrators only ([RADIUS accounting](docs/radius-accounting.md)) |
| What DENIS cannot see | A Health section: per capture interface what arrived and what was lost or unreadable, duplicate packets, networks and VLANs seen against the ones expected, traffic seen in one direction only; every row says measured, estimated or not measurable, and it never claims to see everything ([docs](docs/visibility.md)) |
| Detection that measures itself | More than 40 detections added in 4.3 (industrial and office); every rule is timed and one that makes detection late can be paused, with a notice and an automatic resume; *This is normal* on any alert; per-rule counts of what was acted on ([docs](docs/detection-rules.md#the-rules-added-in-43-at-a-glance)) |
| Your own rules | Write a rule with several conditions in an editor on the Rules page, check it against recent data before it is on, give an exception an expiry, see what a change would have done over the last days and why a rule alerted or did not. Export, import and ten templates; counts and sequences are Experimental and off by default. An MSP can send you a set of rules: not allowed (the default), ask me, or take new rules at once (they arrive off) ([docs](docs/detection-rules.md)) |
| Address spaces | The same address in two routing domains (VRFs) is no longer taken for one network: the spaces are declared under Settings → Capture, and an administrator can split a hardware address shared by two devices ([docs](docs/concepts.md#what-a-device-is-site-vlan-mac)) |
| Lists that update themselves | The shipped lists (known-bad domains, dynamic-DNS suffixes and others) can be refreshed from the update repository; off by default, signed and checked before use |
| Not managed, and one history per device | *Not managed by any tool* lists what no management tool covers; each device has a timeline of its addresses, ports, alerts and responses, and DENIS can say who had an address at a given time |
| Site administrators and API tokens | An administrator limited to some sites manages only those sites; API tokens have areas, expiry, rotation and an acts-as mode ([API](docs/api.md#api-tokens-for-scripts-and-integrations)) |
| IP enrichment | Country (flag), city, ASN, AS organisation, reverse-DNS hostname for any public IP (Alerts, Events, Recent connections, IP history) — local GeoIP (DB-IP Lite, auto-updated, or your own MMDB), never sent to a third party |
| Vulnerability & EOL findings | Live CISA/NVD known-exploited feed (+ EPSS score) and end-of-support dates, matched per device — both refreshed weekly by default; your own custom CVEs |
| Threat intelligence | abuse.ch Feodo Tracker, ThreatFox and URLhaus, Spamhaus DROP and ASN-DROP, the Tor exit-node list — each an opt-in, named source on a match, with known-bad domains matched against what devices look up (ThreatFox needs a free abuse.ch key, entered in Settings); your own list too |
| Certificates & web pages | Opt-in: TLS certificate (expiry, self-signed, weak protocol/cipher) and HTTP page title on already-open ports of your own devices — findings for an expired, expiring, self-signed or weak-TLS certificate |
| Remediation tracking | Assign a finding or exposure to a person, a due date, a linked Jira/ServiceNow ticket; DENIS confirms the fix itself (rescan, or no further contact while the device stays online) and watches for 30 days in case it comes back |
| Connection stability test | One-click, 10-20s test of packet loss, jitter and latency over this browser's link to DENIS and DENIS's own link to your gateway or the internet — rated for browsing, a video call, and 1080p/4K streaming, with a note on whether DENIS's own activity was the cause |
| CMDB / cloud import | Entra ID, Intune, Active Directory (LDAP/LDAPS), Jamf Pro, Azure VMs, AWS EC2, GCP Compute Engine — read-only, matched by hostname, each on its own schedule ([docs/coverage.md](docs/coverage.md)) |
| Vulnerability-scanner import | Nessus / Tenable.io findings, matched by IP then hostname, read-only (Qualys not yet) |
| AI assistant (optional) | Bring your own key (Claude, ChatGPT, Gemini, Grok, or a local OpenAI-compatible model): alert explanation, triage, recommended actions, behaviour-change explanation, a background dashboard summary, "Ask DENIS", a rule-drafting assistant, a report summary — every feature off by default, never in the detection path ([docs/security.md](docs/security.md#ai-requests-45)) |
| Alerts | Slack, Teams, Discord, PagerDuty, Pushover, ntfy, e-mail, Jira, ServiceNow, signed webhook — per-channel threshold, digests, maintenance mode |
| Compliance | CIS v8, NIST CSF 2.0, IEC 62443-3-3, NIST SP 800-82, ISO 27001 Annex A, NIS2, DORA, PCI DSS v4.0, HIPAA, SOC 2, CMMC 2.0 (evidence, not certification) |
| Reports | Saved, scheduled (optionally e-mailed as a share link), shareable by link, viewable/downloadable/printable |
| SIEM export | CEF, LEEF or JSON over UDP/TCP/TLS; ECS over Elasticsearch/OpenSearch's Bulk API |
| OpenObserve | Cursor-based, at-least-once export |
| Prometheus | `/metrics` exposition |
| REST API | Read the register and alerts, manage assets, API tokens |
| Multi-site agents | Outbound-only agents report to one master; per-user, per-site access. An agent installs with one command (`install.sh --agent`, the *Add agent* dialog on the Sites page, or Docker), enrols itself with a one-line code (`denis agent-enroll`), and can be updated from the console: by hand (the default), automatically, or through the master for sites without internet. Since 4.6 an agent starts and keeps collecting while its master cannot be reached, with its reports waiting in a queue on disk (512 MiB and 72 hours by default; past a bound the oldest are dropped and counted), and the master lists per site any batch that was interrupted, refused or never arrived ([deployment](docs/deployment.md#a-site-keeps-collecting-while-the-master-is-away)) |
| Multi-tenancy | Separate customers on one installation — own database, detector and console each, nothing reachable across them; MSP operator accounts; export/import a customer as a standalone database |
| Port control (NAC) | Optional, administrator-confirmed: disable one switch access port at a time on a switch DENIS already monitors over SNMP (v2c or v3), with a preview, a reason, a password and one-click undo. Trunk, EtherChannel, management and CDP-neighbour ports are refused. DENIS does not act on its own unless you switch on automatic enforcement (experimental, off by default) |
| Enforcement connectors | Settings → Response policy: 22 connector kinds in the code, all wired (SNMP, FortiGate, Palo Alto, UniFi, Meraki, TP-Link Omada, Cisco Catalyst 9800, Check Point, SonicWall, WatchGuard, Juniper, Proxmox, Hyper-V, VMware NSX, OPNsense, RADIUS CoA, AWS, Azure, MikroTik, Cisco ASA, Cisco FTD through FDM and through FMC). Any number of instances per kind. Block a device, block one flow, quarantine, switch a port off or end sessions, where the device can, through the **Respond…** menu of a device, an incident or a flow: a plan dialog shows the action in full before it runs, with a duration, and every action can be released. Every action goes through one safety path with a kill switch, an hourly limit, a preview, per-action permissions and a ledger of what DENIS changed. The dialog names the few responses that can work for this device and why one is recommended. Validated on real equipment (per action, see [Enforcement](docs/enforcement.md)): a Cisco Catalyst 2960-X over SNMP, FortiGate, Palo Alto, MikroTik, UniFi and TP-Link Omada; verified in a vendor sandbox or a lab account: Cisco Catalyst 9300 and 9200CX, Cisco FTD through FDM and through FMC (virtual) and AWS. **Experimental:** every other connector and action (among them MikroTik Wi-Fi, Cisco Catalyst 9800 and Azure) is labelled *Experimental*, has not been verified on real equipment (MikroTik Wi-Fi was tried once under a CAPsMAN: a block by MAC logged the client out) and cannot act until an administrator switches on the lab setting. By default a person decides every action; automatic enforcement by marked policies, and on top of it Autopilot blocking, are separate, off-by-default, experimental switches ([enforcement](docs/enforcement.md)) |
| Console looks | Three selectable looks — Triage (the default), Scope and Clipboard — each in light and dark, chosen under My account; new in 4.1: a refreshed palette, corner radius and fonts, the fonts shipped inside the program |
| Documentation | Built into the console and served by the program itself, with a search box |
| Language | Per-account, not per-browser: your chosen language follows you to any device you sign in from |
| PostgreSQL & high availability | PostgreSQL as a complete, selectable backend (every store method ported) in addition to the default SQLite; with it, two DENIS nodes can share one database and fail over leadership in about two seconds if the active one goes down (measured on one machine and in a local fault lab). A write from a node that is no longer the leader is refused by the database, and channel messages go through a durable queue, at least once. Tenants can live on PostgreSQL too. The pair, the fence and tenants on PostgreSQL are Experimental in 4.4 and not yet run on a managed PostgreSQL service (that run is still to do). Off by default, for installations that specifically need it |
| White-label branding | Your product name, logo, accent colour, default theme, default language and sign-in message, also on printed reports (Settings, Branding; per customer when you run several) |
| Authentication | Roles, per-site access, passkeys (WebAuthn, optionally passkey-only), authenticator apps (TOTP), OIDC single sign-on, Argon2id, lock-outs, audit log, built-in HTTPS |
| Data retention | Events, alerts and trend samples pruned after a period you set (Settings → Data); the register itself is never pruned |
| Self-update | One click; signed release, backup first, automatic rollback if the new version fails to start. Falls back to usedenis.com only if GitHub cannot be reached (same release key, same checks). Remote agents are updated from the console, by default only when you press Update. Since 4.6 on SQLite the new program copies each database before it changes it, automatic responses wait until the update is confirmed (at most about eleven minutes after start-up), and a compatibility floor in the database lets a return to the previous version be a program swap without a restore when the floor allows it; back to 4.5 restores the copy ([updates](docs/updates.md#going-back-without-a-restore-from-460)) |
| Update channels | Stable releases only by default. Testers can opt in (Settings → System → Updates) to pre-releases (release candidates), which carry a warning; the same signature and backup checks apply |

Only what is actually implemented is listed above — see [ROADMAP.md](ROADMAP.md) for what is not (yet).

## Who it's for

* **Small IT teams** who need a real device inventory without buying an enterprise platform.
* **Small and medium-sized businesses** who want to know what is on their network without hiring a security team.
* **MSPs** managing several customer sites from one place (per-site access, white-label), opening a customer's own console remotely at the level the customer allows, and sending a set of detection rules that the customer accepts, turns on and can take back ([MSP management](docs/msp-management.md)).
* **Manufacturing / building automation** that needs OT visibility without touching production traffic.
* **Security-conscious teams** who want explainable detection they can audit, not a black box.
* **Homelabs and researchers** — free for personal, non-commercial use.

## Security and limitations

DENIS is security software; its own trustworthiness matters. Here is the honest state, not a marketing gloss.

**Verified today:** about 10,000 unit and integration tests and an end-to-end replay of a simulated industrial network
through the whole pipeline; fuzz tests of every parser; `cargo audit` clean; a master and agent talking over HTTP;
the UI exercised in a browser (sign-in, forced password change, editing, users, OT, topology, trends, reports); a
real Linux server running DENIS as a permanent `systemd` service, including a real one-click self-update (backup,
verified signature, atomic swap, automatic rollback on failure); ARP-conflict detection on a real, live network
(confirmed in production, not only against hand-built frames and replay); agent ↔ master **across a real network**
(a genuine agent, built from source, run on a VPS in a different country over Tailscale, reporting real devices
back to a home master); a `denis.exe` built from source on a real Windows 11 machine, both reporting as an agent
and capturing real traffic locally (42 devices, port scans, OS fingerprints, a real ARP-conflict alert); the AI
features against real cloud provider accounts (two real bugs found live with ChatGPT and Gemini) and a real local
Ollama instance.

**Not yet independently verified:**

* Agent ↔ master with TLS from a **public** certificate authority (verified so far only with the built-in
  self-signed one, over Tailscale) or behind a reverse proxy.
* Industrial (OT) detections on **real** industrial traffic (tested with hand-built frames and replay; no real
  OT traffic generated on a live network yet — ARP-conflict detection itself is confirmed in production, see above).
* The OpenObserve, SIEM (syslog: CEF/LEEF/JSON; ECS over Elasticsearch/OpenSearch's Bulk API) and Jira/ServiceNow
  ticketing exports against a real endpoint, not a simulated one.
* The SMB and MSSQL banner readers against a real Windows Server or SQL Server (fuzz-tested and verified against
  hand-built packets matching each protocol's specification only).
* German, French and Spanish translations (complete — a test fails if a string is missing — but only Slovak has
  been reviewed by a native-speaking security professional).
* SSO (OIDC) against a real identity provider, not a mock (see docs/security.md, "What single sign-on has not been verified for") — signature verification end to end is the specific gap.
* The CMDB and cloud imports (Entra ID, Intune, Active Directory, Jamf Pro, Azure, AWS, GCP) and the
  Nessus import against a **real** tenant, directory, instance, subscription, account or project —
  verified so far against hand-written fixtures matching each API's documented shape, and (for the
  cloud sources) a deliberately wrong credential reaching the real endpoint and being refused.
* The SNMP switch reader against real switches from further vendors (tried on a Cisco Catalyst 2960-X, a D-Link and,
  in the Cisco sandbox, a Catalyst 9300 and a 9200CX; any other switch is read through standard SNMP only; see
  docs/switches.md).
* IPv6 (opt-in, `--ipv6`/`--ipv6-subnet`: passive discovery, flow accounting, decoded OT,
  address-conflict and router detection, NAT64 threat matching, east-west accounting, remote-agent
  reporting, active discovery of new addresses) on a genuine dual-stack network — verified so far
  only with hand-built frames and integration tests, not real ICMPv6/NDP traffic or a real raw-socket
  send. Real IPv6 alert-noise data may also show the scoring wants IPv6-specific tuning (see
  [docs/concepts.md](docs/concepts.md#ipv6-optional)).
* PostgreSQL and high availability (Experimental since 4.4, still in 4.8): built and tested with PostgreSQL 16 in containers, with two
  processes on one machine and in a local fault lab (a Patroni cluster) — not yet run on two real
  machines, nor on a managed PostgreSQL service (that run is still to do). Two lab scenarios (a half-open link to the database) are fixed but still
  to confirm in the lab. Tenants on PostgreSQL are built but not measured with 10, 50 or 100 tenants.
* The enforcement connectors. All 22 connector kinds are wired and can be configured. Some actions were tried on real
  equipment (a Cisco Catalyst 2960-X, a FortiGate 40F, a Palo Alto PA-220, a MikroTik E50UG, a UniFi gateway with an access
  point; the exact actions are in docs/enforcement.md) and some in a vendor sandbox or a lab account (Cisco Catalyst 9300,
  9200CX and a 9200L stack, Cisco FTD through FDM and FMC, AWS). TP-Link Omada was tried on a real controller (reading, and the controller's own client block on a Wi-Fi client) and is no longer Experimental; a block through DENIS on a wired client is still to be tried. MikroTik Wi-Fi was tried once on real equipment (a hAP ax lite under the CAPsMAN of an E50UG: a block by MAC logged the phone out); the rest of it is tested against a simulation only. Everything else, among it MikroTik
  Wi-Fi, Cisco Catalyst 9800 and Azure, is tested against a local simulation of the documented API only; what is not
  verified is labelled Experimental and is off until an administrator switches on the lab setting. By default every action is an administrator's decision; automatic enforcement
  by policies and Autopilot blocking are experimental, off by default and each switched on separately (see
  docs/enforcement.md).
* The parts of 4.4 labelled Experimental (three of the twelve new detections, counts and sequences in your own rules, two
  servers on one PostgreSQL database and customers in PostgreSQL) have not been run on a real production network; the page
  that describes each one says what was tested.
* The parts of 4.6 labelled Experimental: port health has not been read from a real switch, service checks have not run on
  a customer network, the Cisco configuration time stamps have not been read from a real switch, and RADIUS accounting has
  been verified from one switch model only (a Cisco Catalyst 2960-X with FreeRADIUS); each page says what was tested.
* Autopilot (experimental): not yet run for a shadow week on a real network, not yet through real phone round
  trips on Android and iOS or real delivery to Telegram, ntfy and web push, not yet reviewed by an external
  security reviewer (docs/autopilot.md lists what is verified and what is not).
* Mirrors in ERSPAN, GRE, VXLAN and Geneve tunnels (docs/tunnel-mirroring.md) and SNMPv3 switch access
  (docs/switches.md) are tested with hand-built frames, public sample captures and stand-in switches, not on
  real switches or cloud mirrors.
* Connections from the internet (`inbound_from_public`) are judged from the TCP handshake the capture sees; a
  capture that misses the handshake cannot confirm the direction and does not alert.
* Agent installation (`install.sh --agent`, the Add agent dialog, Docker) and agent self-update: tested in
  containers and against a test master, not yet across a real remote site on every platform.
* No **packaged** Windows build: `denis.exe` compiles and has been verified capturing
  on a real Windows 11 machine when built from source with the Npcap SDK. A service wrapper and installer
  script exist but are unverified — neither has run on a real Windows machine yet — and there is still no
  signed release for Windows or a CI job that links it (see [docs/deployment.md](docs/deployment.md#windows-and-macos)).
* Two collectors on the same network segment (say the master's own capture plus an agent on the same
  LAN) list every device twice; joining them into one site fixes it (the Sites page, with a
  preview of what the join changes; it also says when two sites look like the same network). Without a
  join, run one collector per segment.
* **An independent penetration test.** Required, and not yet done, before relying on DENIS in a commercial
  production setting. It is planned, by independent people, after the feature set is frozen. If you are able to run one, please [get in touch](SECURITY.md).

Full detail: [docs/security.md](docs/security.md) (what DENIS does *not* protect against) and
[SECURITY.md](SECURITY.md) (how to report a problem).

## Architecture

```mermaid
flowchart LR
    A[Capture\nlibpcap / active probes] --> B[Parser\nEthernet frame -> observations]
    B --> C[Inventory\nobservations -> assets]
    C --> D[Fingerprint\nvendor, device type, OS, banners]
    B --> E[Flow aggregation\nper-window traffic & conversations]
    D --> F[Detect\nbaselines, rules, scoring]
    E --> F
    F --> G[Risk\nper-device score]
    F --> H[Alerts / UI / API]
    G --> H
```

One process, one SQLite database. An **agent** runs the same capture → detect pipeline at a remote site and reports
deltas to a **master** over outbound HTTP(S); the master never opens a connection into the agent's network. See
[docs/operations.md](docs/operations.md) for the deployment topology and [docs/concepts.md](docs/concepts.md) for
how the pieces fit together.

## Industrial (OT)

Passively decoded: **Modbus, S7comm, S7comm-plus, EtherNet/IP-CIP, DNP3, BACnet, OPC UA, IEC 60870-5-104, IEC 61850 (MMS, GOOSE, Sampled Values), PROFINET IO** (CODESYS is recognised only). DENIS builds a
communications matrix (who talks to whom, which functions, reads vs. writes vs. control) and raises alerts for
control commands it can see on the wire (decoding works on what the capture shows: messages split across TCP segments or IP fragments and several in one segment are followed;
see the OT guide for what can still be missed: fragments past the reassembly limits, encrypted messages, and S7comm-plus stop/download), boundary crossings and Purdue-level violations — all from **listening only**; industrial devices
are never sent probes, port scans or credentials. This is a deliberate safety boundary, not an oversight: a probe
that a fragile PLC mishandles is a production incident. See the [OT guide](docs/ot-guide.md) for what "safe" means
here in more detail, and the **Not yet independently verified** section above for what real-traffic testing is
still owed before you rely on this in a live industrial environment.

## Compliance

DENIS maps what your register and detections already show to controls in CIS Controls v8, NIST CSF 2.0,
IEC 62443-3-3, NIST SP 800-82, ISO/IEC 27001:2022 Annex A, NIS2 Article 21, DORA, PCI DSS v4.0, the HIPAA Security
Rule, SOC 2 (Trust Services Criteria) and CMMC 2.0.

**This is evidence for your own assessment, not a certification.** DENIS does not make you compliant with anything;
it shows which controls your current visibility and findings already support, which are partial, and which are
not addressed at all — so you and your auditor can decide. Print the Compliance page to keep a dated copy.

## Integrations

**Notifications:** Slack, Microsoft Teams, Discord, PagerDuty, Pushover, ntfy, e-mail (SMTP), Jira, ServiceNow, a
signed generic webhook.
**Export:** SIEM in CEF, LEEF or JSON over UDP/TCP/TLS; Elasticsearch/OpenSearch (ECS over the Bulk API);
OpenObserve; Prometheus `/metrics`; a REST API; `denis backup` for the database itself.
**Import (read-only, into the register as context):** Entra ID, Intune, Active Directory, Jamf Pro, Azure, AWS,
GCP ([docs/coverage.md](docs/coverage.md)); Nessus / Tenable.io scan findings.
**Sign-in:** OpenID Connect (Entra ID, Okta, Google Workspace, Keycloak, …; see docs/security.md), passkeys, authenticator apps.
**AI providers (optional, your own key):** Claude, ChatGPT, Gemini, Grok, or any local OpenAI-compatible server
(Ollama, LM Studio, llama.cpp), see [docs/security.md](docs/security.md#ai-requests-45).

Only integrations that exist today are listed; see [docs/export.md](docs/export.md) and
[docs/alerting.md](docs/alerting.md) for how to set each one up. None of the imports has yet been run against
the real service it targets (only against fixtures and, for the cloud ones, a refused wrong credential) — see
[Security and limitations](#security-and-limitations).

## License

The Community edition is distributed as pre-built, signed binaries under the terms of the **DENIS Community License**.

* **Free** for personal, non-commercial use, on a single installation monitoring up to **100 devices**.
* **Any organisational use** (a business, non-profit, government body or other organisation, regardless of size)
  **— or more than 100 devices —** needs a commercial license.
* **Organisations may evaluate** the Community edition free of charge for **30 days from the first installation**, on up to
  100 devices, to evaluate and demonstrate DENIS (not to run their operations on it). After that, a commercial license is
  needed.
* A device counts while it was seen in the last 30 days (a device with several identities counts once), and every license
  can also cover the linked customers of an MSP ([Licensing](docs/licensing.md)).

See [LICENSE](LICENSE) for the exact terms and [LICENSE-COMMERCIAL.md](LICENSE-COMMERCIAL.md) for how to get a
commercial license (commercial licenses are issued individually and free of charge on request; there is no self-service purchase yet — if you are interested, get in touch through the contact form at <https://usedenis.com/evaluation/>). List of
[third-party software](THIRD-PARTY-LICENSES.md) DENIS depends on, each under its own permissive license.

## Roadmap

A single priority-ordered list of what's missing and planned: see [ROADMAP.md](ROADMAP.md). 4.1.0 brought the
enforcement actions on all 20 connector kinds then in the program, the automation levels and Autopilot (experimental), and remote
management of customers' installations from an MSP console (off until a customer pairs; see
docs/msp-management.md). Multi-tenancy shipped in 3.3.0; PostgreSQL and high availability, and the first 16
enforcement connectors, in 4.0.0. 4.1.1 added a static Linux program for Alpine and any Linux, OpenRC support and fixes;
4.1.2 added IP fragment reassembly for industrial protocols; 4.1.3 the fixes of the next code review; 4.1.4 the Network
page, gateway detection, the new Respond menu and the first validation on real equipment (Cisco). 4.2 added the Respond menu
that knows the path, verified actions on FortiGate, Palo Alto, MikroTik and UniFi (see Enforcement) and a fuller network map;
4.2.1 an OpenAPI description and a ready-made PostgreSQL build. 4.3.0 added more than 40 detections, detection that
measures itself, the *What DENIS cannot see* page, *This is normal*, a new Network section, any managed switch over standard
SNMP (Experimental for control), UniFi and Meraki client reading, site administrators and scoped API tokens.
4.4.0 shows where a device is plugged in (access points and switches under their controller, virtual machines under their host),
adds the TP-Link Omada, MikroTik Wi-Fi and Cisco Catalyst 9800 connectors (Experimental), address spaces, one Respond dialog,
twelve more detections, your own rules with several conditions, rules an MSP can send you, a durable queue for alerts and notices,
a data key per customer with rotation, a Start page, one-line enrolment of agents and licensing by devices seen in the last
30 days. Its PostgreSQL work (a write fence for the old leader, tenants on PostgreSQL) is Experimental and not yet run on a
managed PostgreSQL service; the limits are in [docs/updates.md](docs/updates.md#known-limits-in-440) and
[docs/high-availability.md](docs/high-availability.md).
4.5.0 added alerts and blocks on visited domains and URLs, threat lists and a review of the whole code for state problems.
4.5.1 to 4.5.3 are review releases: safer extension and release of blocks, a return to the previous version after a failed
update that is stricter, an update that is confirmed by health instead of a timer, revoked tokens that stay revoked after a
restore, and a stop of the service that saves its last window (see [CHANGELOG.md](CHANGELOG.md)).
4.6.0 adds port health, service checks, configuration change tracking and network sign-ins from RADIUS accounting (all
Experimental), the *Needs attention* list, the new Network menu and Health page, one setup guide, safer updates (a copy before
the migration, a compatibility floor, automatic responses held until the update is confirmed), remote sites that keep their data
while the master is away and a master that no longer loses a batch processed only in part, and the fixes of a large code review.
4.7.0 seals the single sign-on client secret at rest (a one-way change for older versions on such a database), puts a
threat list that blocks by itself through a trial first, retires the old block request of connectors (what it made can
still be released), keeps a durable receipt for each change an MSP makes, ends timed actions at the second they are due,
and moves every connector kind onto one path, with the fixes of the whole-code audit of 4.6.2 and further hardening.
4.8.0 added the large device window, traffic judged by the time it was captured, protocols recognised by their content, planned
devices and AI visibility. 4.9.0 adds the Traffic page, backups that include the operators and MSP customers with a restore
command, tunnel alerts that say how a tunnel was recognised, a choice of processor cores for capture, and a more careful
release of blocks. 4.10.0 adds how a remote-access tool or tunnel was recognised, the connections kept with an alert in more detail,
fewer repeated alerts, a page of the addresses seen in each network, and (Experimental) backups and data on another disk and ending one
RADIUS network sign-in. 4.10.1 is mostly security and reliability fixes, especially in blocking and releasing on network
equipment (where DENIS cannot read the result back, it says so), with clearer map, switch and device views, a faster incident
list and more demo data; read "Before you upgrade" in the [changelog](CHANGELOG.md) first.
Next, without a version number yet: synthetic scale measurements up to 25,000 devices and a test round on real equipment
for every connector kind; the rest of 802.1X access control and storing configurations with their differences come later
(ROADMAP.md, "Future releases"). Still owed before a
commercial launch: an independent penetration test and verification on real equipment, listed in ROADMAP.md. A
packaged Windows collector, Qualys import and SAML are also open. OIDC single sign-on is built, but its exchange with an
identity provider has not been verified against a real provider yet.

## Feedback and testing

Bug reports, questions and test results are welcome: see [docs/community-testing.md](docs/community-testing.md) and
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

## Security reporting

Found a vulnerability? Please report it privately through GitHub's private vulnerability reporting, not a public
issue: [SECURITY.md](SECURITY.md).

## Try DENIS

* **[Run the demo](#demo-try-denis-without-installing-a-sensor)** — a fictional company, no capture, no login, one command.
* **[Install it](#quick-start)** — one script for a permanent Linux service, or a single binary anywhere else.
* **[Read the docs](docs/quickstart.md)** — a guided tour of every page, with screenshots.
* **[Open an issue](https://github.com/stefanmesaros/denis/issues)** — bugs, questions, or "how would I use this for…".
