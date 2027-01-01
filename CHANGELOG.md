# Changelog

<!-- Each "## <version>" section has two parts. Above its details marker line (an HTML comment reading: details) is the release
     notes: they appear in every customer's update window (plain text, so no markdown markup) and on
     the GitHub release, so keep them short, in plain language, with no ROADMAP/step numbers, API
     paths, rule or file names, or internal groundwork. Below it is the full technical record, kept
     here only. tools/pre-release.sh checks this. -->

## 4.11.0

Before you upgrade (details in the changelog):

- Make a backup first. The database changes, and an older version does not open it without the steps in the documentation.
- MSPs: update your own console first, then the customers and agents. New pairings need the current invitation code, and the command that adds a customer now prints it.
- If an MSP manages your DENIS with Full access, it can read stored equipment configurations, with the passwords in them.

Also new:

- Store the configuration files of switches, firewalls and controllers with your equipment, encrypted.
- Vulnerabilities are checked against the whole CISA list of exploited ones, carry an EPSS score and are sorted into an order of work.
- AI servers that say what they are (today Ollama) become findings.
- Quiet targets (Experimental, off): be told when somebody asks for an address or a port that nothing should use.
- DNS, MySQL, PostgreSQL, SOCKS, RADIUS and BitTorrent are recognised by what is in the packets, not by the port. A new BitTorrent rule is off until you switch it on.
- Post-quantum encryption between the console, agents, the MSP link and downloads, and a view of how each connection is protected.
- Releases carry a second, post-quantum signature. This version checks it and says the result; it does not require it yet.
- Backups can be encrypted with a passphrase you choose.
- On PostgreSQL, blocks and the overview of an MSP technician work again.
- Many fixes from reviews of the whole program.

## 4.10.2

Before you upgrade (details in the changelog):

- If you use the DENIS host helper, run install.sh again: a part of the fixes is in the helper.
- Moving a tenant to PostgreSQL stops when the file of a customer is missing. Add --without-missing if that is intended.

Also new:

- Security hardening in signing in, saved secrets, agents and updates.
- Backups: a new MSP server gets the newest backup at once, and a schedule that cannot be read deletes nothing.
- An uploaded certificate must be valid now.
- A planned update is not installed earlier by automatic updates.
- Fewer wrong or doubled alerts, and each alert names the connection it is about.
- The overload notice comes only when traffic was really lost.
- An older zone or policy version is not restored over changes made meanwhile.
- Acknowledge all reaches every alert you may change.
- Health says when a network card refused promiscuous mode, so a mirror port on it shows almost nothing.
- A daily Autopilot briefing that no channel took is sent again within 24 hours.
- Linking the interfaces of one device goes on also when thousands of address conflicts are open.
- Reports of one site count all its alerts, and digests are right on the days the clocks change.
- Merging devices keeps an edit made at the same moment.
- A device of several interfaces is shown and acted on where it is live now.
- The device list marks a device with an active response; a click leads to the row where it can be released.
- DNS is no longer shown as OpenVPN, and QUIC no longer as the industrial protocol FINS. Update your agents.
- An open address conflict refuses a block only when it is about the address or device being blocked.

## 4.10.1

Before you upgrade (details in the changelog):

- Single sign-on: your provider must send auth_time for sensitive changes. Check it and keep a local administrator with a password.
- sudo denis runs as the DENIS service user: use folders that user can open.
- MSP: enter the final address of your MSP (no redirects). MSP customers installed from now on need your certificate (run denis msp coverage). Backup copies to an MSP need https.
- More incidents reach "act now"; Autopilot may act on them if allowed to block. Check its settings.
- License: after a clock jump of over 31 days DENIS asks a time server (time.cloudflare.com, UDP 123) or asks you.
- API tokens: a script that edits all devices must send the device ids.
- Remove --webhook-volatile from your service: it does nothing and goes in the next release.
- --insecure-no-auth does not start with --public-url, --allowed-host or --trusted-proxy.
- A script that signs in with a password on every call gets locked out: use an API token.
- ntfy phone approvals need a reply token.
- ssh and sshpass must belong to root (not Homebrew sshpass on a Mac).
- Hyper-V and Proxmox may show "Tested" until you test again.
- Vulnerability scanner: its address must start with https://.

Also new:

- Many security and reliability fixes, especially in blocking and releasing on network equipment. Where DENIS cannot read the result back, it now says so.
- A Check Point gateway missing from the management server, or a Proxmox firewall that is switched off, is reported instead of counted as done.
- Clearer map, switch and device views, a faster incident list, and more in the demo data.
- "This is normal" says why an alert cannot be marked as normal.
- Older manufacturer advisories are kept when DENIS is updated.
- A second, offline release key, so a lost signing key can be replaced by an ordinary update.

## 4.10.0

- Sign in again after the upgrade: the session cookie has a new name behind HTTPS, for MSP technicians too.
- Remote-access and VPN alerts say how DENIS recognised the tool: by name, content or only the port (a guess). VNC is new. When the content is not the tool, TeamViewer, RustDesk and NetSupport no longer alert from the port alone; a variant DENIS does not know is then missed. Update your agents.
- Alerts that name another address keep a record of the connections behind them. The Traffic page shows packet counts and how far TCP got.
- Fewer repeated alerts about address sweeps and unusual hours. Set the type of your access points to access point or mesh node.
- New page Network, Addresses: which addresses were seen in each network.
- Experimental: backups and data on another disk (Settings, Data). Without the data disk DENIS stops and does not start an empty database. Move the data back before going to an older version.
- Experimental, not yet run on real equipment: a person can end one current network sign-in received over RADIUS.
- MSP: pairing is shorter, invitations are one link, and a newly paired customer sends devices and alerts by itself. Customers paired earlier switch it on themselves.
- Hardening: integration addresses may no longer contain a user name or password (Health names saved ones; change that password). Recovery codes are stored in a new form; an older version refuses them. Database copies are open to the DENIS user only.
- Settings, Data has separate cards for backups and their schedule. Settings, Capture suggests processor cores.
- Capture can read long-running connections along a shorter path, up to 39 % faster for such traffic in our in-memory test. It is off in this version (see the deployment guide).

## 4.9.0

- New Traffic page: which device talked to which address, with the protocol, direction, source port and the name the address had in DNS. You can search and filter, export the result as CSV and open the same view from a device's own window. Records are kept per site, have their own place limit (Settings, Data) and show when records were lost.
- A device's window uses two columns, and its Traffic and Network cards have an Auto refresh with a choice of interval (off by default).
- Tunnel alerts now say how the tunnel was recognised: by IP protocol number, or by port with the content not seen. When DENIS learns the type of the device a little later, the severity of that alert is raised once, and your channels, SIEM, syslog and MSP link are told about the raise.
- Capture: you can choose the processor cores DENIS may use (Settings, Capture, or --capture-cpus). Nothing is pinned unless you set it. In our flood test of an earlier build on a two-core server, DENIS analysed about 40 to 50 percent more packets per second than 4.8.0. On a real 5 Gbit link carrying 3.3 Gbit/s, neither version lost a packet while capturing it, and 4.9.0 used about 13 to 31 percent less processor time to capture and read each large packet, and the same for small ones (that test did not include the analysis of known devices). Real networks and other hardware will differ.
- Backups now include the operators, MSP customers and their links, and a new command, denis restore, puts them back (and can undo itself). The copy sent to a managing service provider never holds them. A backup that could not include them says so in Health.
- Single sign-on uses DENIS's own OIDC client. If the file with the operators cannot be written, DENIS says so and refuses changes to operators instead of losing them at the next restart.
- Releasing a UniFi block now checks the site as well as the controller, and an answer from the controller that is not plain never counts as released. Old blocks from before version 4.6 are converted when DENIS starts or wait in Needs attention to be released by hand.
- The demo data now includes sample traffic and three more alerts.

## 4.8.0

- A click on a device opens a large device window with five sections and an address of its own. Alerts and Incidents are two menu pages.
- DENIS now judges traffic by the time it was captured, in one ordered queue that never drops. Health shows gaps in coverage and how far the analysis is behind; no automatic action is taken while it is behind.
- On Linux the capture now reads through an AF_PACKET ring by default (libpcap stays selectable, Settings, Capture), and one interface can be read by several workers. It gave the same frames and results as libpcap on virtual interfaces and on one USB adapter on a mirror port (2 and 4 workers, 70 to 380 frames a second); not tried at load, on a VLAN trunk or at 10 Gbit/s, and no gain over libpcap is measured yet. Analysis speed on a small i3 laptop, every rule on, generated frames: about 270,000 a second with one worker, 466,000 with four.
- DENIS recognises the protocol of an internet connection from the content of its first packets (25 protocols and 10 industrial ones), never from the port alone. Recent connections says whether each is confirmed by content, a port guess or not decided. Three new rules use it (off on upgrade).
- Fewer false alarms from the VPN tunnel rule and the ARP sweep alert.
- Planned devices: record a device that is ordered but not yet on the network (Devices, Planned view; CSV import). It raises no alert and is linked to the device when it appears.
- AI visibility: which devices use which AI services, and which run an AI server of their own. You decide per service (Allowed, Not allowed, Not reviewed); this changes alerts, never traffic. New page AI services in Governance, three rules (off on upgrade), an overview that is off by default, a saved-report section. DENIS never sees what was said.
- Experimental and off by default: a syslog input (UDP, TCP or TLS from listed senders), an AI assistant interface (MCP, 15 read-only tools), and looking after the computer DENIS runs on (Health, This computer; updates, restarts, CPU set, management address change, shutdown). These were tested only against stand-ins, not yet on a real Linux machine.
- A diagnostic bundle (Settings, System) is made on this computer after you have seen what it holds.
- Hardening: stored values that come from a credential are no longer kept in plain form (links to shared reports, the address of a threat list). After going back to 4.7, a threat list whose address had a query must be entered again.

## 4.7.0

- Single sign-on, a one-way change: at its first start this version seals the client secret of single sign-on in the database, and DENIS 4.6.x then refuses to open that database. Keep secrets.key with your backup. Ways back: the copy made before the update, with its secrets.key, or, with DENIS stopped, the command denis secrets undo-v77. On PostgreSQL the command alone is not enough (the previous version accepts at most schema 72): restore the pg_dump taken before the update. Without a client secret nothing changes. In a high-availability pair, update the node that leads first.
- Threat lists that block by themselves: setting one needs your password, and a new or changed list first runs a trial that records what it would have blocked. Lists that already blocked before the update keep blocking. Once a list has been put into a trial, 4.6.x cannot open the database, also after the trial ends; denis secrets undo-v77 is the way back.
- The old Block request of a connector is retired and answers 410; blocks made with it can still be released. Health counts the old actions that have no end, and a stuck one can be closed by hand.
- Timed actions: after the end and a 30 second grace, DENIS schedules a release attempt and confirms it by reading the device back. A full check every 30 seconds stays as a backup.
- MSP: each change to a customer's settings leaves a durable receipt, so a repeated message is refused and nothing runs twice after a restart. A master that reports to another address than the MSP it is paired with is held back: after the update, check that the MSP page does not say Not reporting.
- Secrets: once a database has moved to the newer secret format, a secret in the old format is refused (see Upgrading the secret format in the security guide). A new installation writes the first administrator's password to a file only its owner can read.
- Hardening: an MSP operator with a second factor proves it before working in a customer's console. Scanner findings can be read page by page.
- Inside: every connector kind works through one path, every handler says who may call it, and every error answer carries a stable code. PostgreSQL: the device register's change marker is a sequence, and the findings list has an index.
- WatchGuard (Experimental): a release never closes while DENIS's entry is still there.
- Metrics: new names for the size of the new-device queue. A failed PostgreSQL backup names the stage that failed.

## 4.6.2

- A new Dashboard: six numbers that each open their list, a short summary, Needs attention in groups, and one panel of top exposures, alerts and findings. All trends are on the page, and a bar of New devices or Alerts raised opens that list cut to that time. It loads less and asks the server less often.
- Safer actions on your equipment: every change to a firewall, switch, controller or cloud now passes the kill switch and the high-availability lease before each request, and one that stops half way ends as not confirmed, never as in force. A block that was changed or is only partly there is reported so, and a release that cannot find the object says it cannot tell. A port action needs the device to have been alone on its port for 7 days. A name block whose name resolves to a protected address stays in force and DENIS tells you once. A WatchGuard block is confirmed after a completed deployment.
- Detection: a failed database read no longer loses an alert, a VLAN change on a port is reported, and devices you typed as industrial are never scanned. Settings, Capture has a switch for industrial decoding. DENIS does less work while a feature is off.
- MSP: the pairing code dml3 also covers the address, and an older code is refused once a customer has paired with dml3. After Disconnect or Unlink nothing is sent, and what happened meanwhile is not sent later.
- Health says could not be read instead of nothing wrong. PostgreSQL: the backup of a long dump no longer fails, and a suspended leader stops acting at once.
- Access: the settings of the AI assistant, IP enrichment and the import integrations, and the AI usage figures, are read by administrators only.
- Metrics: the channel series carry the new label channel_id. A tenant console lists the process-wide figures without values.
- Single sign-on: an http:// issuer on another host stops working after the update; change it to https:// in Settings, Sign-in & security, Single sign-on.
- Reports made by hand: the newest 50 are kept (up to 1,000 under Reports); older ones go at the next save.
- Erase all data also clears the CMDB, imported findings, connection tests, device merges and the address cache.
- Shipped lists: when none has been published for the release, Settings, Data says so calmly and Health does not warn.

## 4.6.1

- Safer actions on your equipment: when a firewall, switch or controller gives an empty, unreadable or unknown answer, DENIS now says it cannot tell, and never "released" or "done". A change that disappeared is closed only after two readings. A block on Cisco ASA, FMC or Check Point that was edited or could not be read is no longer closed as removed. A busy switch is refused before anything is sent.
- More honest states: an interrupted port bounce shows Partly done; a WatchGuard block shows Requested until DENIS can read the Firebox (best guess: a Cloud list entry may need a deploy); a PAN-OS commit with nothing to commit is checked against the running configuration. Existing WatchGuard blocks show Not confirmed at their next check.
- The console never shows a failed request as off, undone or resolved. It also asks the server less while Autopilot, block suggestions and the MSP link are off.
- MSP: lowering, disconnecting or removing a link is finished even if it stops half way (at the next start or within five minutes); accounts and notification channels an MSP made are switched off with it and reported if that fails. When pairing, compare the MSP's address as well as the four words.
- Detection: six one-shot rules no longer lose an alert that could not be stored; address sweeps no longer hide counting rules; Health warns when traffic accounting reaches its limit.
- Updates and agents: the rollback record survives a crash, restarts are counted only during the first day, a second DENIS on the same database is refused, tenants that failed to load show on Health, an agent restarted during an update download says nothing was changed.
- Database: schema 72 adds six indexes; merging devices works with directory and scanner data; a late acknowledgement cannot lose a newer notice.
- Hardening of the web console, the agent port, phone approval and the capture path (connection and time limits, redirects, proxy headers).
- Behaviour changes for NEW installations: notification channels, integrations and connectors refuse local addresses (Settings, Notifications), and a local reverse proxy must be named with --trusted-proxy. Upgraded installations keep their behaviour.

## 4.6.0

- Configuration changes (Experimental, off until you switch it on per device): DENIS tells you that a change was observed, not what changed or who made it. Cisco switches: a change, and whether it was saved. Palo Alto: a commit, and changes that wait for one. MikroTik: the router's change history. Omada: the site's audit log. FortiGate and UniFi in part only (a fixed list of tables; what the controller pushes to devices).
- Service checks (Experimental): ping, a port, a DNS question or a web page, asked from the DENIS server. A service that stops answering raises one notice, never an alert.
- Switch ports (Experimental, read only, off for switches you already have): traffic, errors, restarts, processor, memory, PoE and link changes, with 90 days of hourly figures (up to 400). A link you watch tells you when it goes down; the Dashboard has a "Needs attention" list.
- Network sign-ins (802.1X, Experimental, off by default): DENIS receives accounting records from your switches or RADIUS server and shows who is signed in on which device. First verified on a Catalyst 2960-X. It never answers a sign-in and cannot end a session.
- A clearer console: Network is Map, Equipment, Service checks, Sign-ins, Configuration changes, Response, Network setup. The RADIUS settings are under Network, Sign-ins, Setup. Health has five fixed parts.
- A switched-off function does no work: the sign-in receiver only rereads its settings while off, and opens its port at once when you save.
- Alerts are easier to read: facts first, then what to do. You can mute a rule for one device until a stated time.
- Updates are safer: the database is copied before it is changed (from 4.5: room for one copy), automatic responses wait until the update is confirmed (up to about 11 minutes after start-up). From 4.6.0 on going back is often a program swap; back to 4.5 restores the copy.
- Blocks and quarantines go through one checked path that honours the kill switch and the update hold. A remote branch keeps what it saw while the master is away.
- Fixes: audit rows of failed sign-ins are limited; a person limited to one site gets full alert lists; links built from data are checked; DENIS's own scan no longer raises the scan alert.
- Behaviour changes: the RADIUS settings moved (the old address leads there); "Checks" is now "Service checks" and Network "Setup" is "Network setup"; viewers have no setup page entry; updates show the setup page once. New run flag --no-capture (no capture, for tests).

## 4.5.3

- Updates are confirmed by health, not by a timer. After an update the new version is kept only when its mandatory parts work: the console answers, the database accepts a write, capture runs (a quiet network is fine) and an agent has delivered a report. If they do not, DENIS says so and, with the automatic return on, goes back to the previous version. A lost connection to the master alone never causes a return. The automatic return can be turned off (--auto-rollback off); the documentation describes the manual way.
- Going back after a failed update is stricter: every database is read once and the same reading is used to decide, copy and swap; the previous program must be the one that was installed; a write-ahead log that is not empty is never deleted.
- A revoked token stays revoked after a restore also when its journal could not be read completely: Health says the check is incomplete instead of clean. The journal no longer blocks start-up when another process holds it.
- A service stopped with systemctl or docker stop now saves its last window like a stop with Ctrl-C, and a console that fails on its own ends the program with an error so that the service manager restarts it. An agent finishes its collection before it stops sending.
- A remote agent never builds a report the master refuses for its size; what does not fit follows in the next report. A report refused as too large is sent again with its devices.
- A backup uploaded by an agent is published only when it arrived whole and opens as a database; a cut-off or damaged upload never replaces a healthy backup. Two uploads of one agent no longer disturb each other.
- Blocks on Palo Alto firewalls: an extension is sent only while it is still the current one. Equipment that never received a request is reported as "DENIS sent nothing" instead of "refused". Due blocks are always all looked at in turn.
- Docker: the real-network profile now serves HTTPS on the port you set (DENIS_LISTEN) and the documentation no longer claims capabilities that are not dropped.
- Single sign-on: a slow name lookup can no longer hold the sign-in page; turning a rule's response live is bound to exactly the table you saw.

## 4.5.2

- Security updates of components: the SQLite library built into DENIS (SQLite 3.54, which fixes a memory leak when a crafted database file is opened) and the libraries used for outgoing QUIC connections.
- Extending or releasing a block is safer. DENIS asks again whether this node still leads after it waited for a device's lock and, for ASA, FMC, FDM, Check Point, UniFi and FortiGate, right before every request that changes something; for other equipment between the steps. A release waits while an extension of the same block is settled, an extension that could not be confirmed no longer blocks later ones for 45 minutes, and an answer that could not be stored says so. After a start, the first check works through every block over several checks.
- Going back to the previous version after a failed update takes back only a database it can show was migrated by that update, checks the copy before and again right before the swap, starts the old program only after verifying it, and finishes an interrupted return at the next start. Programs older than 4.5.2 cannot finish it: the note then says what to restore by hand.
- A revoked token, agent token or invitation stays revoked after an older backup is restored, also in the console that only views a backup. A credential that cannot be revoked again is refused until it can. On a PostgreSQL pair each node has its own journal: see the documentation before a restore.
- Agent enrolment can be repeated after a lost answer without a second code and without touching a token you issued by hand. One tenant's single sign-on traffic can no longer push out another tenant's sign-ins.
- Turning a rule's response live is bound to the trial results you looked at: if the rule, its response or a verdict changed meanwhile, DENIS refuses and leaves automation off. A settings read error no longer lifts a customer's limits.
- Settings has one name for the first-run checklist: the setup guide.

## 4.5.1

- Extending a block now reads the device first. If the block was removed by hand on the device, DENIS says so and offers "Block again" instead of extending a block that is not there. Connectors that cannot be read back keep the earlier behaviour.
- After DENIS starts, its first check of blocks now reads every block, also one that was checked a few minutes before, so a block removed by hand shows within minutes.
- Large networks: in a lab test with 20,000 and 30,000 simulated devices under busy capture, the longest inventory write fell from about 4 seconds to about 1 second, and the console's status and exposure calls use several times less memory. Answers are unchanged. The documentation now states the sizes that were measured.
- Threat lists: a very large MISP document can no longer use up memory, a list sent by an MSP is not applied twice at the same moment, and an offered rule is accepted only by the customer's own administrator.
- MikroTik page: the five actions of the Respond dialog are explained in plain words.

## 4.5.0

- Threat lists. DENIS reads lists of bad addresses, names and web addresses from your own files and from outside sources: plain lists, CSV, STIX 2.1, TAXII 2.1 and MISP. Add as many as you need, each with its own source, schedule and action: alert only, alert and prepare a block, or block automatically (Experimental). Keys are stored sealed.
- New rules alert when a device looks up, connects to or requests a listed name, web address or address. Reading server names from the traffic is optional per collector and shows its cost next to the switch. Your own rules can use the condition destination is on list.
- Alerts on a known-bad address now say whether the match was an exact address, a range or a whole network provider, show the server name and DNS names that were seen with their source, and no longer advise isolating a device on a provider-level match alone.
- Respond can block a name on FortiGate, Palo Alto and MikroTik. DENIS refuses names that would cut its own access, public resolvers, protected names and names that resolve to protected addresses. The Respond dialog is new: a clear plan, the reasons, every step in words. Alerts take follow-up questions in the AI assessment.
- An MSP can send the definition of a list to its customers. It arrives switched off and the customer enters the key.
- MikroTik Wi-Fi: block by MAC address and disconnect are verified with an access point under CAPsMAN and lose the Experimental label. Older Wi-Fi stacks stay unsupported.
- A full review of the code made responses and updates safer. An action stopped half way ends on time, a connector with live actions cannot be deleted by mistake, a failed update, backup or clean-up step cannot lose data, a passkey change cannot lock everyone out, and loading the demo no longer touches real switches. Health shows failing jobs and failed writes.

## 4.4.3

- TP-Link Omada: a block made in Respond for a device that has an address could not be released ("Give a plain MAC address") and stayed in force until it ended by hand on the controller; the release now finds the hardware address the block was made for. An action that is stuck in "Removal failed" releases with Retry now after the update.
- Respond finds the controller of a device that the inventory holds in several rows (for example seen by the local capture and by an agent): the controller that lists it is now recommended and preselected instead of "does not know this device".
- MikroTik Wi-Fi: a router that manages access points with CAPsMAN but has no separate Wi-Fi package (a hEX, for example) is no longer reported as "no Wi-Fi package", so its clients are read and the Wi-Fi responses are offered. The documentation describes what a block through the router covers and does not, and how to set up the new CAPsMAN with one connector.

## 4.4.2

- TP-Link Omada no longer carries the Experimental label. It was tried on a real controller with a gateway and an access point. Fixed: with a controller of the 5 series a block was refused as "no record of this client" because DENIS asked for the client in the wrong spelling of its hardware address.
- Respond places a device by what its controller reports as well. A device that moved behind a router DENIS cannot see is placed by the address its controller (UniFi, Omada, Meraki and the others that list clients) reports, and the card says how and where the controller sees it.
- Address-conflict alerts now say what DENIS saw: the kind of packet (an ARP reply, a DHCP acknowledgement, an mDNS announcement and so on), the capture interface, the VLAN, the Ethernet source and, when known, how the other holder of the address was last seen. Alerts raised before this version are unchanged.
- An mDNS announcement that crossed a router is no longer taken as the router claiming the announcer's address.
- MikroTik Wi-Fi: a block can no longer leave an entry in the router's access list while DENIS reports that nothing was changed, a router that has no Wi-Fi package no longer offers the Wi-Fi responses in Respond, and the documentation names CAPsMAN as the way to run many MikroTik access points with one connector.

## 4.4.1

- The Rules page is one list with one model. Every rule has the same row and the same switch: on judges and raises alerts, off does nothing. It saves at once with Undo, for built-in, IT, OT, several-conditions and MSP rules alike. Your own rules and the rules your MSP sent are one card, Your rules. The settings for all rules (performance protection, the setting for new rules, learning mode, noise profiles) are folded into one place.
- Processing impact replaces Cost: it shows how much of its time budget a rule used. A rule the overload protection paused stays on and says so, with a button to run it again.
- New rules are a mark, not a section. A rule new in a release arrives off and carries New in 4.4.0 among the other rules of its group, with Turn on all, Turn on the recommended and Mark all as reviewed, each with Undo. Fixed: the switch of a rule that was still new answered on but changed nothing.
- Trials are removed. A rule is on or off. A rule that was in a trial when 4.4.1 started is switched off, with one notice naming the rules. Imported rules and rules sent by an MSP now arrive off; old rule files with trial settings still import.
- Respond: the equipment cards keep their width, long labels and method choices no longer run out of the card.
- Respond now knows when a controller (for example TP-Link Omada) lists the device as its own online client: that controller counts as being on the device's path, is recommended and needs no path warning. A controller that does not list the device is still chosen by hand.
- Cisco Catalyst stacks are read and controlled through one address, member by member, and a stack's model names every member. Verified on a physical Catalyst 9200L stack in the Cisco DevNet sandbox. Quarantine by VLAN on Cisco carries no Experimental label any more.
- TP-Link Omada: the connection, the clients and the devices of a real controller (5.15) are verified. A controller without the newer client list now checks a block through the client's own record. Omada stays Experimental until a block through DENIS is verified.

## 4.4.0

Before you update: back up the DENIS database and the file secrets.key. At the first start 4.4 changes the format of stored passwords and keys in one step, and 4.3 cannot read it. The way back (a command, or your backup) is described in the High availability page.

- Connectors: DENIS shows where a device is plugged in (access points and switches under their controller, virtual machines under their host). New: TP-Link Omada, MikroTik Wi-Fi and Cisco Catalyst 9800 wireless controller (all Experimental, not yet tried on real equipment). UniFi Wi-Fi blocking, the Cisco FDM and FMC firewalls and AWS were tested in a lab and carry no label. Azure stays Experimental.
- Respond is one dialog that names the few responses that can work for this device and why one is recommended.
- Address spaces: the same address in two routing domains is no longer taken for one network. A shared hardware address can be split by an administrator.
- Twelve new detections (three, for name poisoning and industrial networks, are Experimental). After an upgrade they arrive switched off and wait on the Rules page. New: a trial mode for rules, exceptions with an expiry, a view of what a change would have done over the last days, and the reason a rule alerted or did not.
- Write your own rules with several conditions, try them, export, import or start from a template. Counts and sequences are Experimental and off by default.
- An MSP can send you rules. You stay in charge: not allowed (the default), ask me, or into a trial. MSP management is no longer marked Experimental.
- Shipped lists can update themselves; off by default. The abuse.ch feeds use the current ThreatFox and URLhaus interfaces.
- Alerts and notices go through a durable queue: a receiver that is down, a restart or a failover no longer loses a message.
- Every customer has its own data key. You can rotate it and the master key while DENIS runs and keep a passphrase copy of the master key.
- Two servers on one PostgreSQL database are safer, and customers can live in PostgreSQL (both Experimental; tested in containers and a local fault lab, not on a managed service).
- Easier start: a Start page, one-line enrolment of agents, single-use invitations for MSP customers. Licensing counts devices seen in the last 30 days (tiers DENIS 500, DENIS 5000, DENIS 20000).
- Security fixes from the code review and patch updates of libraries, among them certificate verification.

## 4.3.0: more than 40 new detections, a redesigned Network section, site administrators and read-only UniFi and Meraki clients

- More than 40 new detections. Industrial networks: new control functions, program uploads, several masters, a changed device identity, scanning, new protocols, remote-access paths and commands outside working hours. Office networks: brute force from outside, DNS threat domains, mining pools, VPN and anonymizer use, remote-access tools, a changed gateway and a rogue DHCPv6 server. The threat-domain list needs a free abuse.ch key, entered in Settings.
- Detection runs on its own threads and each detection is measured. Under overload DENIS can pause the heaviest optional detections and tells you.
- On any alert you can say This is normal, and DENIS counts what was accepted and dismissed per detection.
- A new page, What DENIS cannot see, shows blind spots and link quality. A Not managed view lists unmanaged devices, and each device has a timeline. Duplicate packets from SPAN or TAP copies can be counted or removed.
- Any managed switch with standard SNMP can now be read. Port off and quarantine VLAN on such switches are Experimental, off by default, need a write test and were tested only on simulators.
- API tokens have scopes, expiry, rotation and an acts-as mode. Site-limited accounts can no longer change other sites through imports or new devices.
- An administrator limited to some sites is now a site administrator: they manage only those sites and no longer see Users, Audit or installation settings. On upgrade, an administrator who already has such a limit becomes one; a full administrator always remains.
- The Network section has a new map with zoom, search, groups and cable drawing that saves itself, and new Map, Equipment, Response and Setup pages.
- UniFi and Meraki can show the clients they see (access point, network name, port) on the map. It only reads; it is on for a new connector, and an earlier UniFi connector reads clients once you tick it. Meraki is Experimental.
- Capture sources can be grouped into separate networks, so the same VLAN number on two networks is not taken for one. A hardware address can be marked as shared.
- Palo Alto: extended support. Cisco switches: fewer missed VLAN reads and a stricter quarantine VLAN write test.
- PostgreSQL: the new 4.3 database code was reviewed and compiled but not yet run against a live PostgreSQL database.
- Licence: an organisation may evaluate the Community edition free for 30 days from its first installation (up to 100 devices); see LICENSE, clause 2A.

## 4.2.4: Cisco switches are read per VLAN with precise port checks, and a clearer setup guide

- Cisco switches: a VLAN whose per-VLAN read gets no answer while other VLANs answer is now advice only. Switch off port and Move port to quarantine VLAN are refused only on a port that carries such a VLAN, and the refusal names the VLANs. A VLAN without ports never blocks anything; a trunk, whose VLANs DENIS does not read, is still refused.
- Cisco switches: when the first VLANs read give no answer, DENIS reads VLAN 1 before deciding that the switch does not answer per-VLAN reads at all, so the other VLANs are still read.
- The Switches card no longer says the tables were cut off when only some VLANs did not answer; it says that DENIS does not act on ports in those VLANs until they are read.
- The device location is incomplete only when the device's port carries a VLAN that was not read.
- Test write: when the write user may not change whether a port is on, the result says so and that Switch off port cannot work. Test write never writes a port's VLAN.
- Cisco switches: a new Test quarantine VLAN write button, in the switch details and the switch editor, writes a free port's current VLAN back to it without changing it, and says whether Move port to quarantine VLAN can work and, if not, what the write user is missing.
- Cisco switches: a device that moved to another port is no longer named on its old port when its VLAN was not read in the last poll and the old port is down or its link changed.
- Cisco switches: a trunk, a port whose mode or VLAN was not read, and every port when the list of port VLANs was cut short now count every VLAN that was not read, and a VLAN a port is in is read or named as not read even when the switch does not list it. Test quarantine VLAN write skips the VLAN write when the port has come up, and its refused message no longer says the VLAN was set.
- Switches docs: Cisco SNMPv3 and SNMPv2c setup for port actions, why some VLANs stay silent, and a troubleshooting table.
- A DHCP reply seen at one site no longer warns about the same router address at another site, and the warning for an address a DHCP server names as a router uses the DHCP replies seen at the connector's own site when no known device holds the address.
- The plan for an action on a dual-stack device's IPv4 address now says that its IPv6 traffic stays open.
- The Respond menu asks the server again after a switch is read or an action changes something, so it no longer shows an older state.

## 4.2.3: A computer is no longer taken for the gateway, and refusals name the device

- Fix: a computer that only exchanges internet traffic is no longer taken for the network's gateway. Traffic alone now supports a gateway only when DHCP, a route or a person already names it, and traffic to another private network is no longer read as a next hop.
- A gateway that DENIS only guessed (named by DHCP replies, never confirmed) now gives a warning a person ticks, and automation does not act on it. A confirmed gateway, or one with firm evidence (a route, a polled routing switch), is still refused with no way around it.
- The refusal and the warning now say which device and which address caused them.

## 4.2.2: Fixes from the final review of 4.2.1

- Palo Alto: a record is closed as resolved by hand, or as not applied after an interrupted start, only when DENIS's tag is really gone from the firewall. When the group lists a device later than expected, its open sessions are ended once more before the block counts as in force.
- Respond and automation act on a device's IPv4 address when it has one; its IPv6 address is used only for a device without a current IPv4 address.
- MikroTik: End sessions reports a refusal from the router instead of saying the sessions were already gone.
- Block guard: an address that only DHCP replies name as the router now asks a person to confirm (automation does not act on it), and gateway data that cannot be read refuses the action.
- Installer: a PostgreSQL installation is recognised more reliably, including one whose database address is in the service settings. The installer stops when the service file itself names the database (keep it in /etc/denis/env), and it warns when pg_dump is missing. An agent is no longer installed over the program of a PostgreSQL master on the same machine.
- Updates on PostgreSQL: the console says when pg_dump is missing instead of failing at the backup.
- denis user scrub-backups no longer names PostgreSQL backups made after the secrets were sealed as holding readable secrets.
- Connection stability test: with ping switched off, with --passive-only or on a console that does not capture itself, nothing is sent and the result covers the browser leg only, never a false 100% loss.
- The API description now names the MSP operator sign-in, lets an API token read its own identity and says when a request can raise its MSP class.
- Devices: the search and the IP column of the device list now include the addresses of interfaces merged into a device, so a firewall seen under two addresses is found by either.

## 4.2.1: More equipment verified on real hardware, an OpenAPI description and a ready-made PostgreSQL build

- New: an OpenAPI description of the API, served by the console to signed-in users and attached as a file to every release.
- Fix: the certificate and web page check no longer connects to devices on a network whose port scan is switched off, and the connection stability test sends no pings when ping is switched off for its target's network.
- Fix: DENIS now finds all of its own objects on a Check Point management server, not only the first 500 of a kind.
- A standby node of a PostgreSQL pair now checks its secrets.key against the pair's when it starts, not only when it takes over.
- New: denis user scrub-backups seals authenticator-app secrets left readable in scheduled and manual backups; the pre-update copies are included only with --include-update-copies.
- Connector forms: the explanation under each field is now one short line, with the longer note behind an (i) next to the label. The Active responses table has its explanations on the column headers instead of inside the rows.
- Palo Alto: a block is shown as in force only when the firewall's group really contains the address.
- FortiGate: ending sessions and quarantine are now verified on real equipment; a device is no longer refused as the connector's own device because of a brief old sighting of its address.
- The Active response strip is clearer: plain headline, equal buttons, Extend within reach.
- New: a ready-made PostgreSQL build for high availability is attached to every release (denis-pg-...), no self-build needed. PostgreSQL installations built by hand: update with install.sh --postgres, not the Update button.
- Buttons that take a moment now show Please wait and cannot be clicked twice; waiting areas such as the response plan show a spinner and "Working, please wait".
- UniFi: DENIS reuses its sign-in and waits when the controller limits sign-ins. MikroTik: ending sessions reports what it removed or that the router refused, and warns when the router would keep TCP sessions alive.
- MikroTik: block, quarantine and ending sessions are verified on real equipment; UniFi: block by firewall policy is verified, block by hardware address is not recommended for wired devices.
- A device that moves between ports or networks is now judged by where it is now: old addresses no longer block or mislead Respond.

## 4.2.0: A Respond menu that knows the path, UniFi and Palo Alto verified, a fuller map

- Fix: the console could stay empty after signing in when a file failed to load; files are now loaded before sign-in and retried.
- Every response plan says exactly what it covers (the address, or the flow's protocol and port) and which other addresses of the device it does not.
- Quarantine of a device that was in a protected network days ago now asks you to confirm instead of refusing.
- Extend: add time to what is left (the default) or end a set time from now, with the new end time shown before you confirm.
- Changes of a connector's safety settings are audited with old and new value; the deny-rule switch shows on only when it really is.
- MikroTik: a device block on a router with default rules is now confirmed instead of reported as not confirmed.
- FortiGate: End sessions says what FortiOS answered, and blocking a device closes its open sessions again.
- Fix: a device's Respond menu no longer closes by itself while the page refreshes in the background.
- The Respond menu shows where a device is, offers a port or firewall only when DENIS is sure, and says why an action is unavailable.
- A router or firewall seen under several hardware addresses is one device: linked when it lists them itself, or when you confirm.
- One device: DENIS says why it suggests instead of linking, or why linking is paused.
- Action notifications name the device; a bell lists what you should know.
- UniFi: sign in with an API key; block by firewall policy (verified on a Cloud Gateway Ultra).
- Uplinks and trunks: by hand only, with warnings. SNMPv3 port control is validated.
- Palo Alto: block a device in seconds, no commit, through a dynamic address group (verified on a PA-220).
- Map: the cables between switches, firewalls and access points, each marked confirmed, best guess or set by hand; fix one by dragging.
- Equipment: one row per device (a firewall that is also a switch appears once), no sideways scrolling, ordered by wiring or by hand.
- Capture: DENIS starts without a mirror link and recovers on its own; interfaces and monitored networks change in Settings without a restart.
- Your rules can prepare a block for you to approve, or block by themselves after a 7-day trial (experimental).
- Cisco switches with many VLANs are read in turns; a connector never acts on its own device.
- Security updates install automatically by default (Settings > System).
- Port scan and ping can be switched off, for all networks or one.
- Consistent help buttons across the console.

## 4.1.4: The Network page, a new Respond menu and gateway detection

- Cisco switches: a laptop, printer or other end device that announces itself over LLDP on an access port no longer makes DENIS refuse to switch that port off or move it to the quarantine VLAN, and DENIS now finds the switch port of such a device. Port names are compared the way Cisco writes them. A switch, router, access point or phone still keeps the port protected.
- New: Network in the left menu (it replaces Topology) with Map, Equipment, Response and Setup. The switches and connectors moved there from Settings, with Read now and a write test on every switch. Setup is a seven-step guide. Old links still work.
- Respond menu: grouped by what you want, with one reason per cause and a link to the control that fixes it. You write your own reason before you apply.
- Hands off: one list of devices DENIS never acts on, one click on a device's panel; removing one needs your password.
- Settings: Enforcement is now Response policy, Network is Capture (the interfaces are lists you tick), Setup guide is Getting started.
- Experimental: for a switch that gives no forwarding table (the D-Link DGS-1100-08V2 is one) you can say which device is on which port; DENIS then lets you switch that port off, after a warning you must tick. It ends after 30 days or when the port's link changes.
- Network: DENIS now finds the gateway from what DHCP tells devices, the internet traffic and its own route, says how sure it is and why, and asks you to confirm it. You can confirm, change it, name a second gateway, or mark a switch DENIS cannot read as unmanaged. A gateway you confirm is hands-off.
- The Cisco quarantine VLAN move is now validated on real equipment (Catalyst 2960-X, SNMPv2c and SNMPv3).
- Fixes: a plan with warnings also needs a tick that you read them. A RADIUS device that signed once must keep signing. A Hyper-V or Proxmox connector with an unaccepted setting can still release what it blocked. Fragment handling is stricter. A device on your hands-off list keeps its protection even when DENIS cannot read the list for a moment. The gateway DENIS protects is the one on your route or the one you confirmed, never an address a device merely claims. Confirming a placement by hand again, or changing it, no longer loses its note or shared-port tick; switching off such a port now actually works. The TLS library is updated (security advisories).
- SNMPv3 failures name the likely cause first, and the form says a plain "SHA" means SHA-1. Refusals are shown once.

## 4.1.3: Fixes from the code review of 4.1.2

- Industrial commands put back together from IP fragments are read the way the receiving device reads them. One whose TCP or UDP checksum is wrong is still read, because some devices do not check it and would carry it out, and the Health page shows how many there were.
- A mirror port that sees both sides of a router no longer reports a fragmented industrial command twice.
- One sender can no longer fill the memory used for putting fragments together and push out other devices' messages.
- RADIUS disconnect (experimental): DENIS checks the signature of a signed answer from the switch or access point. An unsigned answer is still accepted unless you tick the new option that requires a signature; with it, a forged answer cannot report a session as ended.
- Hyper-V and Proxmox (experimental): a connector saved before 4.1.2 that would send its password or API token without encryption, or that has another setting DENIS no longer accepts, is refused when it is used, and the Health page names it with the reason until it is corrected.
- Letting Autopilot block (highly experimental): a person limited to some sites sees the agreement figures of those sites only, and only answers from people who can see every site can open the gate.

## 4.1.2: Industrial commands in IP fragments, and fixes from the code review of the connectors and Autopilot

- Industrial commands sent in IP fragments are now seen. DENIS puts the fragments of a message to or from an industrial device back together before reading it, over IPv4 and IPv6, within fixed limits. Overlapping or too-small fragments, a known way to hide a command, are refused and shown on the Health page.
- RADIUS disconnect (experimental): the request is now signed in the order the standard asks for, so a standard-conforming switch or access point accepts it. Before, such a device dropped every request and the action stayed unconfirmed.
- Proxmox and Hyper-V (experimental): what a virtual machine reports about its own address is only a hint. The owner of an address is decided by the hypervisor's configuration and by what DENIS saw; when two machines claim an address DENIS has not seen, it acts on neither and says why. A machine can no longer make itself unblockable by claiming the gateway's address.
- Switches over SNMPv3: the first authenticated poll pins the switch's engine ID, and turning a port off or on is sent only to that engine. If the switch later answers with another one, polls go on, the switch's line shows both IDs, and port control waits until an administrator confirms the new ID. Switches added earlier are pinned at their next poll.
- Palo Alto Networks (experimental): when an action or a release stops halfway, DENIS takes its own unfinished changes out of the firewall's candidate configuration, so nobody's later commit publishes half of it. Waiting for a commit now has one overall time limit.
- FortiGate and Palo Alto Networks (experimental): DENIS makes one change at a time on each firewall. A second action waits up to two minutes, then is refused with nothing changed.
- Letting Autopilot block (highly experimental): under the shadow report each record of what Autopilot would have blocked now asks "Would you have blocked it?". Only these answers count as agreement for the gate. Closing alerts as resolved, alone or in bulk, no longer counts.
- "New open port" is now "New service port in use" ("First time this device uses UDP port 137 towards …"): it shows communication, not an open service. ICMP no longer raises it.
- TLS on a non-industrial port (8443) is an industrial conversation only next to an industrial device, as "TLS (not identified as industrial)".
- Rules page: IT, then OT, your rules first, built-in ones in groups with 7-day alert counts; search, filters, one "+ New rule" button. A rule's switch saves at once.

## 4.1.1: Alpine and any Linux, OpenRC, and installing without a service

- A static Linux program. Besides the usual builds, each release now has a static program for x86-64 and ARM64 with everything built in. It runs on Alpine and on any Linux, also where the usual build stopped for a missing or differently named packet capture library. The installer picks it on Alpine and on systems other than Debian and Ubuntu, and a static installation updates to the static program.
- The installer works on Alpine: it sets DENIS up as an OpenRC service with its log in /var/log/denis, as it does with systemd elsewhere. Remote agents install the same way.
- Installing without a service: the new --no-service option installs the program, its user, its settings and its data folder, and prints the command to start it, for systems without systemd or OpenRC or for your own supervisor.
- The installer is now in the signed checksum list of each release, so it can be checked before it is run.
- Fixed: the Respond menu showed its connection buttons as text instead of buttons.
- Console: no extra space above the Daily digest and AI summary headings, and on the Software page the ? help sits in the row of the Columns button.
- Adding an agent: the Linux command no longer contains the agent's token. The installer asks for it, so other users of that machine cannot see it, and the dialog no longer allows plain http for you.
- A mistyped password in the MSP and Autopilot dialogs no longer signs you out.
- A tenant's console shows a note instead of MSP pairing controls that had no effect there.
- Automatic enforcement: its limits hold when rules and Autopilot act at the same moment, an administrator deleted and created again under the same name no longer keeps it switched on, and decisions Autopilot leaves alone are written to the audit log.
- Enforcement connectors (experimental): stricter checks for FortiGate, Cisco ASA, FTD through FMC, VMware NSX, Azure and Check Point. A rule only named like one of DENIS's is not taken for one, and a state DENIS cannot read stops the action.
- Connector passwords that cannot be decrypted, for example after a tenant import, are listed with the settings to enter again.

## 4.1.0: Enforcement actions, automation levels, MSP remote management and connections from the internet

- Enforcement actions (experimental, off by default). DENIS can now block a device or one connection, quarantine a device, switch a port off or end its sessions through 20 kinds of equipment: firewalls, switches, wireless, cloud and hypervisors. Every action is shown in full before it runs and can be released. Except switching a port off over SNMP, none of it has been tried on real equipment yet, so an untried connector acts only after you turn on two lab switches. Validation on real equipment is still to come.
- Automation levels. By default a person decides every action. You can let policies you mark block by themselves and, as a separate and even more experimental switch, let Autopilot block. Autopilot (experimental, off by default) sorts alerts and asks you questions on your phone through Telegram, ntfy or web push.
- MSP remote management (experimental). A service provider can view and manage a customer's DENIS from its own console, at a level the customer chooses, with a banner while it is in use and a one-click disconnect. Every operator needs a second factor.
- New alert for connections from the internet: when an address on the internet opens a connection to one of your devices, for example a solar inverter behind a port forward, DENIS alerts with the source, port, service and attempts.
- Switches can be read and their ports controlled over SNMPv3.
- Remote agents install with one command from the Sites page and can be updated from the console. If GitHub cannot be reached, updates come from usedenis.com, signed the same way; this can be switched off.
- Clearer rules: the detections you write are now called IT rules and OT rules, and a new dialog for writing them starts from common templates and shows what a rule would have done over the last 7 days.
- Industrial networks: more protocols are decoded, and mirrored traffic inside ERSPAN, GRE, VXLAN or Geneve tunnels can be read.
- A refreshed console look: a new palette, rounder corners and fonts that ship with the program.
- Before you update, make a backup: the database is upgraded on the first start of 4.1.0.

## 4.0.2: IPv6 detection now matches IPv4, per-site time zones, and the remaining 4.0.1 follow-ups

- IPv6 traffic is now checked against the threat list, zones and segmentation policies, the
  internal-scan and outbound-fan-out rules, and OT-exposure scoring, the same way IPv4 traffic
  already was. IPv6 conversations now also show up in the relationship view ("who talks to
  whom"), and an IPv6 destination no longer inflates or evicts an IPv4 device's own list of
  known destinations.
- Each site (remote collector) can now have its own time zone, picked by name (for example
  Europe/Bratislava), so "unusual hours" is judged by the site's own clock, daylight saving time
  included, instead of always the master's.
- Under a flood, the small buffer DENIS uses before writing security signals to disk now keeps
  spoofing/rogue-DHCP signals over routine ones instead of dropping either at random, and Health
  now shows when this buffer has been running full.
- API tokens are now tied to the account that created them by a permanent reference, not by that
  account's name, closing the last part of a 4.0.1 fix for a deleted-and-recreated username
  reviving an old token. The token list also shows plainly when a token's creator account no
  longer exists.

## 4.0.1: hardening against denial-of-service and spoofing, and a simpler choice of three console looks

- A security review found and fixed several ways the console or a remote collector could be made
  to use unlimited memory or CPU, including before anyone signs in: concurrent sign-in attempts
  are now limited, and a single malformed report from a remote site can no longer crash the server
  or be used to exhaust its memory.
- Account lockouts, for both passwords and two-factor codes, can no longer be bypassed by sending
  many requests at once, and a flood of failed sign-ins can no longer be used to reset another
  account's lockout count.
- Deleting a user now properly revokes any API tokens they created, so a token tied to a deleted
  account cannot start working again if the same username is used later.
- Several ways a forged network packet could mislabel a device as the network's gateway, plant
  false DNS records, or make the console actively contact attacker-chosen addresses are fixed.
- A compromised or leaked remote-site token could previously affect devices at other sites in the
  same installation; identity data a remote site reports now only ever applies to that site's own
  devices.
- IPv6 traffic now counts toward the same volume-anomaly detection IPv4 traffic already had.
- The console now offers three looks, Triage, Scope and Clipboard; the original look and Deep
  Field have been retired, and everyone now sees Triage by default.

## 4.0.0: PostgreSQL and high availability, 16 enforcement connectors, console skins and per-account language

- DENIS can now run on PostgreSQL instead of SQLite, as an alternative, selectable database for
  installations that need it. Nothing about a normal single-server install changes if you keep
  using SQLite, which stays the default. Backups on PostgreSQL leave integration secrets out, the
  same as on SQLite.
- On PostgreSQL, two DENIS servers can share one database and run as an active and a standby pair.
  If the active one goes down, the standby takes over within a few seconds, so the console keeps
  working without someone switching it by hand. This is for installations that need that kind of
  resilience; a single-server install does not need it and is unaffected.
- Sixteen enforcement connectors are now available under Settings, Enforcement, including
  FortiGate, Palo Alto, UniFi, Meraki, Check Point, SonicWall, WatchGuard, Juniper, Proxmox,
  Hyper-V, VMware NSX, OPNsense, RADIUS, and AWS and Azure. You can configure more than one of the
  same kind, for separate firewalls or sites, and block a device straight from its own page once a
  connector is set up. As before, every block is started by an administrator by hand and nothing
  is ever enforced automatically.
- The console now offers three looks you can choose from, alongside the existing default: an
  inbox-style view, a dark operator console, and a warm paper worksheet style. Each comes in a
  light and a dark variant. Pick one under My account; your choice follows you, and anyone who has
  not chosen yet sees the new inbox-style look by default.
- Your preferred language is now a personal account setting instead of a setting tied to one
  browser, so it follows you when you sign in on a different computer.
- The devices list now shows the actual risk number next to the priority word, so you can see at a
  glance how two devices with the same priority compare.
- A commercial license is now tied to the installation it was first used on, the same way its
  validity period already was. When an install has more devices than its license (or the
  Community edition's 100-device limit) allows, the console now shows exactly how many devices are
  listed out of the real total, with a plain explanation, instead of listing every device
  regardless of the license.
- After a backup restore, Settings now lists exactly which integrations (AI providers,
  notification channels, and others) lost their secret and still need it entered again.

## 3.6.0: Encrypted integration secrets, service health checks and console fixes

- Passwords and API keys for the directory, cloud, vulnerability scanner and IP enrichment
  integrations are now encrypted in the database. The key is kept in a file (secrets.key) in the
  data directory. Keep that file with the data: if it is lost, every integration secret has to be
  entered again. An existing installation converts its stored secrets once, at the first start.
- Backups and MSP uploads leave integration secrets out by default. After a restore, DENIS lists
  the integrations that need their secret entered again.
- Health shows five service checks: packet capture, database writes, background jobs, threat feeds
  and backups. A service that is stale or has never run is shown as a warning. The limits are
  listed in Health and can be changed by the developer.
- Background jobs that stop unexpectedly are reported and restarted where that is safe.
- A closed incident opens again when you click it from the list.
- The device page has one action bar; "Unmerge" appears when a device has merged addresses.
- Incidents have one AI button. A stored assessment is shown on request; "Ask again" runs a new one.
- Expanded alert groups can be collapsed from their footer.
- The sign-in screen appears at once, and the device list shows a loading state until the devices
  arrive.
- Switch and cable labels no longer overlap, and Software rows open the device list.
- The look (Default or Deep Field) is chosen under My account, not in the header.
- Zones and policies wrap long names instead of running off the page.
- A connection stability test can only be read and stopped by the user who started it.

## 3.5.1

* **Fixed:** an incident you closed opens again when you click it from the list.
* **Fixed:** the "Assign" and "Explain with AI" buttons in findings, events and alerts are where you
  expect them, and long names in Zones and Policies wrap instead of running off the page.
* **Changed:** the device page has one action bar. "Unmerge" is there when a device has merged
  addresses.
* **Changed:** incidents have one AI button. A saved assessment is shown on request, and "Ask
  again" runs a fresh one.
* **Changed:** an expanded alert group can be collapsed from its footer.
* **Changed:** the sign-in screen appears at once, and the device list shows a loading state until
  the devices arrive.
* **Changed:** switch and cable labels no longer overlap, and the Users page keeps its columns
  button next to "Add user".
* **Changed:** Software rows open the device list.
* **Changed:** the look (Default or Deep Field) is chosen under My account, not in the header.
* **Background jobs** that stop unexpectedly are reported in Health and restarted where that is
  safe. A connection stability test can only be read and stopped by the user who started it.
* **Health** warns about a legacy local certificate authority that has no name constraints.

## 3.5.0

* **Control coverage.** A new Coverage view shows, for every device, whether it is managed (MDM),
  in your directory, scanned for vulnerabilities and protected by endpoint security, with the
  evidence behind each answer ("no device called reception-pc in Intune, synced 3 hours ago").
  "DENIS checked and found nothing" is always shown apart from "DENIS could not check", so a gap
  in what DENIS can see never reads as a gap in your network. Missing controls become findings
  you can accept as a risk, track and re-check. A daily history lets you set a goal and watch the
  numbers move, and the Dashboard shows where you stand. Microsoft Defender for Endpoint is a new
  source. All eight integrations are built and tested against stand-ins, not yet against a live
  tenant of every vendor, and are marked that way in Settings.
* **One workflow for alerts, incidents and findings.** Incidents are open, acknowledged or
  resolved. Resolving needs an outcome (resolved, false positive or expected behavior) and applies
  to the incident's open alerts, but never overwrites a decision someone made on an alert
  themselves. Every decision is recorded with who, when and why, and that record is kept for
  three years by default (Settings, Data retention; you can shorten it or keep it forever).
  Incidents and findings link both ways: an incident lists its related findings and lets you
  track a fix, and a finding shows the incident it appeared in.
* **Watches and policies, closer together.** Your network and command watches are listed with
  your other policies, and every place that asks "who does this apply to" now uses the same
  picker, including Purdue level, register zone and site. A watch can now follow a zone, and
  before you save it you see which devices it covers today. If a zone a watch follows disappears,
  the watch stops matching instead of matching more, and says so.
* **A more reliable update window.** The window could stay on "Downloading" although the update
  had installed and DENIS had restarted. It now follows the update to the end and shows a clear
  result: updated (and the console reloads), rolled back, or a plain "still not back after N
  seconds" with a Reload button. This helps from the next update onward. Release notes in the
  window now keep their headings, lists and links.
* **Changed:** acknowledging selected alerts in bulk no longer overwrites alerts that already have
  a decision. Directory and scanner records are matched to devices the same way for every
  import, and a name shared by two devices is marked ambiguous instead of matching the wrong one.

## 3.4.1

* **The Switches and cables view, redrawn.** Chassis-style switches with real port sockets,
  cabling weighted by speed, a clickable VLAN legend and a drawer for each port. The VLAN now
  comes from the switch's own forwarding table, and DENIS remembers which device was on which
  port, and when.
* **Four new alerts about changes on your network:** a device moved to another port, a new device
  on a port or VLAN you chose to watch, a device changed VLAN, and a device that suddenly looks
  like a different machine. Tested against simulated switches, not yet across many real models.
* **Fixed:** the Track fix button did nothing, and the Findings page could show an error for a
  finding about a device that had not loaded yet.

## 3.4.0

* **Zones and segmentation policies.** Group devices into zones — by subnet, device type, tag, or
  pinning one in by hand — and write policies on top: explicit allow-lists, and a default for
  whether traffic may cross a zone's boundary at all. DENIS judges every flow it already sees
  against your policies and raises an alert when one is crossed without permission. A new **Zones**
  page shows a zone × zone matrix of what DENIS has actually verified — and says plainly when it
  can't verify a pair at all (traffic recording off for that site) rather than showing a false
  "all clear". A new policy starts in a quiet record-only mode, visible but never notified, until
  you switch it on; "Freeze this device's behaviour" turns a device's own observed traffic into a
  ready-to-review starting policy — nothing is saved until you confirm it.
* **Passive DNS, opt-in.** Settings → Network interfaces gains a Passive DNS section (off by
  default): DENIS remembers the name that resolved to each address your own devices contacted, with
  its own retention period and a "Delete all recorded names…" button. Names then show up wherever
  an address already did — the device panel, the Investigate section, alert evidence — always as
  "looked up as …", never "is …". Ask DENIS can now search by domain name, not just an IP. A new
  rule flags a device being pointed at an unexpected DNS resolver.
* **Deep Field: an optional animated look for the Topology map.** A new "Deep Field" console look
  (Settings, next to light/dark) gives the Topology map a quiet star-field background, a slow
  pulse on your gateway to show the page is live, and a brighter pulse on a fresh alert — off by
  default, and only changes the Topology page, not the rest of the console.

## 3.3.0

* **Multiple customers on one installation.** Separate databases, detectors and consoles per
  customer, with nothing reachable across them; MSP technician accounts that work across customers
  without a separate login in each one; export or import a customer as a standalone database.
* **Optionally disable a switch port, from DENIS.** For a switch DENIS already monitors over SNMP:
  one access port at a time, with a preview of what's behind it, a reason, your password, and
  one-click undo. DENIS never blocks anything on its own.
* **Track a fix until it's actually fixed.** Assign a finding to a person with a due date and a
  linked Jira/ServiceNow ticket; DENIS confirms the fix itself (a rescan, or no further contact
  while the device stays online) and watches for 30 days in case it comes back. Also closes the
  gap where two collectors watching the same network could leave a device listed twice after
  being joined.
* **Is it your connection, or is it DENIS?** A one-click, 10-20 second test of packet loss, jitter
  and latency — not a speed test — rated separately for browsing, a video call, and 1080p/4K
  streaming, with a note on whether DENIS's own network activity was the cause. A button next to
  "Scan now"; every result is saved on the Health page.
* **More threat intelligence, and certificate/TLS findings.** ThreatFox, URLhaus, Spamhaus
  ASN-DROP and the Tor exit list join the existing Feodo Tracker and Spamhaus DROP, each opt-in
  and named on a hit. An opt-in probe reads TLS certificates and protocol/cipher strength on your
  own devices' already-open ports, flagging an expired, soon-to-expire, self-signed or weak-TLS
  certificate.
* **Ask DENIS can now draft, not just answer.** A follow-up like "add an exception for that" or
  "this rule is too sensitive" drafts the exact change — a new rule, an exception, or a setting
  change — for an administrator to review and apply with one click. It never changes anything by
  itself.

## 3.2.0

* **"Top exposures today."** A short, ranked list of the devices that most need attention right
  now — a known-exploited vulnerability on a critical machine, an open Incident on something with
  no owner, a critical scanner finding — each with the reasons it's there, shown on the Dashboard
  and on the device's own panel. No black-box score.
* **See what talks to what inside your network** (optional, off by default). DENIS can now record
  traffic between devices on the same network, not just traffic to the internet, so you can ask
  "what talks to this server?" and get an answer with evidence. Turn it on under Settings →
  Network interfaces.
* **Investigate an alert without leaving it.** Alerts now have a collapsible "Investigate" section
  showing what else the device did around that time, which other devices contacted the same
  address, and the Incident it belongs to, if any.

## 3.1.0

* **Everything about a device, in one place.** The device panel now shows what your directory
  (Entra ID, Intune, Active Directory, Jamf, cloud accounts) and vulnerability scanner say about a
  device, alongside its open findings, related Incidents, and which collectors see it. You can
  also merge two collectors that watch the same network segment, directly from the console.
* **A refreshed Topology view.** Devices are grouped by type, and you can see which devices talk to
  each other over industrial protocols, with zoom and pan around the map.
* Findings now remember when they first appeared and when they were resolved, instead of only
  showing the current state.

## 3.0.0

* **Automatic Incidents.** Related alerts (the full chain of a compromised device's behaviour) are
  now grouped into one Incident with a priority verdict ("Act now" / "Investigate today" / …)
  instead of a flood of separate alerts you had to correlate yourself. An Incident can optionally
  get an AI-generated plain-language assessment of its likely consequences, and can be delivered
  as one grouped message to a notification channel or one event to a SIEM.
* **Auto-updating threat intelligence.** Known-bad IP/domain blocklists (abuse.ch, Spamhaus) now
  refresh automatically on a schedule you choose, merged with the existing CISA/NVD
  known-exploited-vulnerability and end-of-support feeds — all matched locally.
* **A much more capable "Ask DENIS" assistant** (optional, bring your own API key): search your
  alerts in plain language, check whether anything has ever talked to a specific address, jump
  straight to any screen or Settings page, or ask how to configure something — answered from
  DENIS's own real documentation. It will also tell you plainly what it can and can't do.
* **A redesigned Dashboard**: the standalone Trends page is gone — all of its charts and the "Top
  talkers" leaderboard now live directly on the Dashboard, alongside the optional AI summary.
* **Clearer Topology and alerts**: icon-based, risk-coloured device chips with click-to-select on
  the network map; the separate "Explain"/"Assess"/"Recommend" AI buttons on an alert are now one
  "Assess & Explain with AI" button.
* **More reliable Incidents.** Fixed a case where an alert could be grouped into the wrong open
  Incident; and deleting a device, a site, or your whole inventory now also cleans up the
  Incidents that referenced it, instead of leaving orphaned entries behind.
* Smaller fixes: the "Close" button on alert and incident dialogs is clearer about what it does
  and sits with the other action buttons instead of on its own row, clearer Devices CSV export
  naming, better Dashboard spacing, reordered Settings navigation, and more.

## 2.x series

Across the 2.x releases, DENIS grew from a single-site asset-discovery tool into its current
scope: OT/industrial protocol decoding (Modbus, S7comm, EtherNet/IP-CIP, DNP3, BACnet, OPC UA,
IEC 60870-5-104), SNMP switch topology, CMDB/cloud import (Entra ID, Intune, Active Directory,
Jamf Pro, Azure/AWS/GCP), vulnerability-scanner import (Nessus/Tenable.io), compliance mapping
(CIS Controls v8, NIST CSF 2.0, IEC 62443-3-3, NIST SP 800-82, ISO 27001 Annex A, NIS2, DORA,
PCI DSS v4.0, HIPAA, SOC 2, CMMC 2.0), the optional bring-your-own-key AI assistant, SIEM/log
export (CEF/LEEF/JSON, Elasticsearch/OpenSearch, OpenObserve), multi-site agents for MSPs, SSO
(OIDC), passkeys and authenticator apps, white-labelling, and one-click signed self-updates.

## 1.x series

Introduced multi-site/MSP capability (an Overview across sites, backups and live data reaching an
MSP master), commercial licensing, per-site access control, and the first round of OT protocol
support alongside the growing compliance and reporting features.

## 0.x series

The original release line: passive and active discovery, the explainable device-type/OS guesser,
the first detection rules (new device, rogue DHCP, ARP hijack, anomaly scoring), the asset
register, and the first OT protocol decoders.
