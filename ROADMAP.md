# Roadmap and known gaps

DENIS aims to be an honest, self-hostable alternative to the asset-visibility products that cost six figures a
year. What is still missing is under "Future releases". Pull requests welcome. The current release is 4.11.0.

## 4.11.0

* **Protocols by content.** DNS and other name protocols, MySQL, PostgreSQL, SOCKS, RADIUS and BitTorrent are recognised
  on any port, and a BitTorrent rule (off) ([docs/connection-protocols.md](docs/connection-protocols.md)).
* **Configuration files with the equipment.** An administrator stores a configuration or an export of a switch, firewall or
  controller, encrypted, and downloads it again ([docs/config-files.md](docs/config-files.md)). Not built: fetching a
  configuration from a device, a comparison of two files, and loading one back into a device.
* **Exploited vulnerabilities for every CVE DENIS holds.** A row of a scanner import is checked against the whole list of
  exploited vulnerabilities of CISA, with the date of the data and its source; the likelihood of exploitation (EPSS) comes
  from one daily file, and nothing about your network is sent. Refreshed daily where
  nobody changed the settings.
* **The order of work.** Findings are sorted into fix first, verify, plan and confirm fixed, each with the fact that put it
  there. DENIS has no model of what can be reached: "a connection from the internet was completed" is what it says, not
  that a service can be exploited.
* **AI servers as findings:** a local AI server that answers without sign-in. Not built: finding one by asking a port that
  only looks like one.
* **Quiet targets (Experimental, off).** An address or a port nothing should use; DENIS notices a request for it, on IPv4
  and IPv6, and shows it beside an incident of the same device. It never starts an action, because a sender address can be
  forged ([docs/quiet-targets.md](docs/quiet-targets.md)). Not yet tried on a real network.
* **Post-quantum protection.** The hybrid key exchange for the console, agents, MSP links and downloads, a second
  (SLH-DSA) signature on releases, lists and licenses, a higher cost of stored passwords, P-384 for new certificates, and
  backups encrypted with a passphrase (optional) ([docs/security.md](docs/security.md)).

## 4.10.0 (delivered; the release notes are in CHANGELOG.md)

* **How a remote-access tool or a tunnel was recognised** (name, content, protocol number or port) is shown with the alert; VNC is recognised too.
* **A record of the connections kept with an alert,** with packets per direction, how far the TCP handshake got, DNS answer lifetimes and CNAME chains.
* **Fewer repeated alerts** about address sweeps and unusual hours.
* **Network, Addresses:** which addresses of a monitored network devices were seen with (read only).
* **Backups and data on another disk** (Experimental); not yet tried on real hardware.
* **Ending one network sign-in over RADIUS** (Experimental, off by default, never run against real equipment).
* **Sealing and hardening:** recovery codes in a new form, no credentials in integration addresses, cookies another site of the same domain cannot set.
* **MSP:** shorter pairing, invitation links, and the mirror switched on at pairing.

## 4.10.1 (delivered; the release notes are in CHANGELOG.md)

* **Many security and reliability fixes,** especially in blocking and releasing on network equipment. Where DENIS cannot read the result back, it says so.
* **Check Point and Proxmox:** a gateway missing from the management server, or a firewall that is switched off, is reported instead of counted as done.
* **Clearer map, switch and device views,** a faster incident list, and more in the demo data.
* **"This is normal"** says why an alert cannot be marked as normal.
* **Older manufacturer advisories** are kept when DENIS is updated.
* **A second, offline release key,** so a lost signing key can be replaced by an ordinary update.
* **Before upgrading,** read "Before you upgrade" in CHANGELOG.md: single sign-on, MSP addresses, API tokens and some start options need a look.

## Earlier releases

What each release brought is in [CHANGELOG.md](CHANGELOG.md). Still open from the plans of 4.1 to 4.9:

* **High availability on a managed PostgreSQL service,** with a soak of many hours and a measurement with 10, 50 and 100
  tenants; a re-run of the two fault lab scenarios that are fixed but not confirmed. Until then it stays Experimental.
* **Connectors on real systems:** Azure, Cisco Catalyst 9800 and Meraki, and a block of a wired client through DENIS on TP-Link Omada
  (see "A round of tests on real equipment" below).
* **AWS:** a mirror through VPC Traffic Mirroring (VXLAN) was never verified on a real one, and there is no AWS inventory read mode.
* **The start option `--webhook-volatile`** does nothing since 4.10.1. 4.11.0 still accepts it; it is going to be removed.

## Future releases

Nothing here has a version number or a date, except where one is named. Roughly in this order:

* **Recognition by content, next:** DHCP and SSDP, then MongoDB, Oracle and AMQP; names from DNS on other ports for passive
  DNS, with its own flood check.
* **Industrial commands on unusual ports:** read in depth also when an OT protocol is recognised by content on a port that
  is not its own.
* **Signed backups.** A backup carries a signature, so a restore refuses a file that was changed after it was made.
* **Requiring the second signature on updates** (planned for 4.11.1). 4.11.0 checks it and says the result.
* **Post-quantum protection, continued.** Agents and MSP links with keys of their own beside the token, a post-quantum
  signature on the requests of the MSP channel and on the certificates that say what an MSP's license covers, the
  content of MSP requests sealed from end to end, a hybrid pairing, a guided change of the certificate authority, and TLS 1.3 only on
  the agent port. Each needs a way back for older programs on the other end. Not built.
* **Manufacturer advisories matched to the version that runs.** Siemens first: its advisories name products by order number,
  and industrial devices announce order number and firmware themselves. Then Cisco, where each installation reads Cisco's
  public advisories itself. Three answers for a device and an advisory: affected, not affected, cannot tell; "cannot tell"
  is a row to verify, never a finding. With it, sources of a version: what a switch or a controller says when DENIS
  asks it. Experimental until checked on real equipment. Not built.
* **Vulnerabilities from Microsoft Defender Vulnerability Management:** software, version, CVE and the recommended update for
  each computer, read with your own app registration. Experimental; it has not been tried against a real tenant. Not built.
* **One fix, one work item, many devices,** and "fixed" confirmed by a newer version or the next scan. Not built.
* **Steps across several devices in one incident,** each link with what proves it. Not built.
* **Translations of the documentation and the release notes.** The console is available in English, German, French, Spanish and Slovak. The website (usedenis.com) is now available in German, French, Spanish and Slovak for the main pages, the guides and the solution pages; the legal pages and the individual comparison pages are English only, and the German, French and Spanish texts have not been reviewed by a native speaker. The documentation pages are translated into German, French, Spanish and Slovak (machine translation, not reviewed by a native speaker). Still open: the customer part of the release notes.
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
* **Capture placement chosen from measurements on the standard appliance.** DENIS can already pin the capture workers to cores you name (`--capture-cpus`), and since 4.10.0 it shows the topology of the machine, suggests cores with the reason, and says whether AF_XDP is possible. What is left: measure four placements on the reference machine (a Minisforum box with an Intel X710 SFP+ card: no pinning; workers on performance cores; workers on performance cores and the other tasks on efficiency cores; all cores) and set the automatic default from the winner, until then "auto" stays one worker; verify the hybrid-core logic on a real hybrid processor (until then it is a best guess); an optional AF_XDP capture backend (Experimental) only if the measurements show that the kernel's receive path is the larger share; and the appliance checks (the card's firmware LLDP agent, VLAN tags with the ring, GRO and LRO off, interrupt affinity on the capture cores). No number is published before it is measured.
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
* **Configuration backup of equipment:** fetching the configuration from the device and showing what changed (4.11.0 stores files
  an administrator uploads), and **IPAM** (assigning and
  reserving addresses; 4.10.0 only shows which addresses of a monitored network a device was seen with).
* **A link to Oxidized** (the open-source configuration backup program) for those who already run it: DENIS reads from
  its API when a device's configuration was last fetched and that it changed, and says so next to the device. The
  configuration itself, which holds passwords and keys, stays in Oxidized; DENIS does not read or store it.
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

## Review findings still open

Smaller findings from the internal code reviews are tracked privately and fixed in the next releases.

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
  and a customer is asking. The head of `src/vulnscan.rs` has the scoping. Tenable.io already works through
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
  CA. Still owed: TLS with a public CA, and running behind a reverse proxy.
* Passkeys with a physical security key or phone (verified with software authenticators only).
* OpenObserve, syslog, Elasticsearch/OpenSearch and the chat/e-mail/PagerDuty/Jira/ServiceNow integrations
  against the real services (each is tested against a local fake server, not the genuine article).
* SSO (OIDC) against a real identity provider (docs/security.md).
* The eight CMDB/cloud/EDR sources (Entra ID, Intune, Active Directory, Jamf Pro, Azure, AWS, GCP, Microsoft
  Defender for Endpoint) and the Nessus import against a real tenant/directory/instance/subscription/account/project.
* The SNMP switch reader against real switches of further vendors (tried on Cisco Catalyst and one D-Link; docs/switches.md).
* Detections on real industrial traffic (verified with hand-built frames and replay, and now also public recordings of
  S7comm-plus, MMS, GOOSE and PROFINET; see [docs/ot-guide.md](docs/ot-guide.md) for what is still hand-built only).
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
