# Enforcement

<!-- enforcement-experimental -->
**Most of enforcement is experimental.** Switch port control on a Cisco Catalyst 2960-X (disable a port, move it to a
quarantine VLAN; the same two actions were also verified on a Catalyst C9300 and a C9200CX in the Cisco DevNet sandbox) and some actions of four connectors are validated on real equipment: UniFi on a Cloud Gateway Ultra
(block device through a firewall policy, block a flow), FortiGate on a 40F (block device, block a flow, quarantine, end sessions), Palo Alto on a
PA-220 (block device and quarantine through the dynamic address group, block a flow, end sessions) and MikroTik on an E50UG (block a flow, quarantine
by address), each with its release (see the table below). Every other action has been tested only against a local
simulation of the vendor's documented interface. An action can cut a device off from your network, and a mistake in your own quarantine setup can cut
off more than you meant. Try each connector first on a device you can afford to lose, and release it to check the way back.
<!-- /enforcement-experimental -->

Enforcement is the part of DENIS that changes something on your network: it blocks a device, quarantines it, switches a
switch port off or ends its sessions. Everything else in DENIS only looks. Enforcement is **off by default**, it works only
through equipment you have connected on purpose, and every action is one signed-in administrator's decision, shown to them
in full before it happens and recorded afterwards.

This page explains how enforcement works, what each action does and does not do, what you must prepare on your side, and
what is available today. The setup of each device type is on its own page, listed at the end.

*Checked against the code on 2026-10-13, after the last vendor package was merged.*

## What is available today

* **Switch ports over SNMP.** Disabling a port and moving a port to a quarantine VLAN are validated on a Cisco Catalyst
  2960-X (IOS 15.2(7)E4, SNMPv2c and SNMPv3). On a D-Link DGS-1100 only switching a port off and on works; that model cannot
  say which device is on which port. See [SNMP port control](nac/snmp.md) and [Switches](switches.md#disabling-a-port).
  Since 4.3 any other managed switch with standard SNMP can be read, and its port off and quarantine VLAN actions
  exist as **Experimental**: off by default, they need a write test first and were tested only against simulated switches
  ([details](switches.md#any-managed-switch-with-standard-snmp-experimental-43)).
* **Blocking, quarantine and ending sessions through the connectors** (firewalls, UniFi, Meraki, AWS, Azure, NSX-T,
  Hyper-V, Proxmox, RADIUS Disconnect), through the general path below.
  Some actions of UniFi, FortiGate, Palo Alto and MikroTik are validated on real devices (the table below says which);
  the other connectors are Experimental.
* **The general path** with plans, durations, expiry, per-action permissions, a ledger and an API
  (`/api/nac/actions/...`) is built on the server, and **all 22 connector kinds are on it now** (flow blocks, quarantine,
  ending sessions and, where the device has them, port actions; validated on the Cisco switch for SNMP, validated per
  action on a UniFi, a FortiGate, a Palo Alto and a MikroTik, Experimental for the rest). In the
  console it is reached through the **Respond…** button of a device, an incident, a switch port or a connection, which opens the Respond dialog
  (see [Respond](#respond) and [The plan dialog](#the-plan-dialog)), and through the API.

## Tested on real equipment

| Device | Tested | Status |
|---|---|---|
| Cisco Catalyst 2960-X (WS-C2960X-48TS-L, IOS 15.2(7)E4), SNMPv2c and SNMPv3 | read, disable port, quarantine VLAN, release, extend, uplink refusal (since 4.2 a warning to tick by hand, not yet tried on the switch), LLDP placement | **Validated** ([setup](nac/snmp.md#quick-setup-cisco-catalyst-2960-x)) |
| D-Link DGS-1100-08V2 (firmware 1.00.015), SNMPv2c | read, port off and on; no forwarding table, no LLDP, no VLAN over SNMP (a limit of the model, devices are placed by hand) | **Partly tested**: port off and on works; placement by hand is experimental ([setup](nac/snmp.md#quick-setup-d-link-dgs-1100)) |
| Fortinet FortiGate 40F (FortiOS 7.2.3) | block device (address group, released by hand in 3 s), flow block (effect and release at once), expiry, extend, End sessions (an open SSH session cut in 1-2 s), quarantine through the address group (in at once, web access blocked, released after 5 minutes with traffic back within 1 s), cleanup | **Validated** for these actions; not tested: IPv6, HA, VDOM mode ([setup](nac/fortigate.md#quick-setup-about-10-minutes)) |
| MikroTik E50UG (RouterOS 7.21.4) | block device, block flow, quarantine by address, removing connections (with its prerequisites), release, expiry, extend; with a hAP ax lite behind it: block and disconnect of a Wi-Fi client through CAPsMAN | **Validated** for these actions; not tested: disabling a port, IPv6 ([setup](nac/mikrotik.md#quick-setup-about-10-minutes)) |
| Palo Alto PA-220 (PAN-OS 10.1.14-h9) | test connection, block device through the dynamic address group (no commit, in effect within 10 s, released in 8 s), block a flow with the static deny rule and a commit (early release about 2.5 minutes), automatic expiry, extend, End sessions (an open SSH session dropped, Done in 3 s), quarantine through the dynamic group (in and out in about 10 s), the tag surviving a firewall restart with an active block | **Validated** for these actions; not tested: block through the static address group, quarantine through the static group, re-registering a lost tag, HA, IPv6 ([setup](nac/paloalto.md)) |
| Ubiquiti UniFi Cloud Gateway Ultra (UniFi OS 5.1.33, Network 10.6.106), API key | block device (firewall policy), block a flow, release by hand, early and at expiry; with a nanoHD access point in the owner's lab, 29 October 2026, for **wireless clients only**: block by client MAC (the phone could not rejoin; released by hand; automatic expiry after 5 minutes) and disconnecting the wireless client | **Validated** for these actions; not validated: the block by MAC of a wired client, port actions ([setup](nac/unifi.md)) |
| Cisco Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) and C9200CX-12P-2X2G (IOS XE 26.02.1, SNMPv3), Cisco DevNet sandbox, 29 October 2026 | read, write test, disable port and release, quarantine VLAN and release, each confirmed by reading the switch back; no client was plugged into the test port | **Verified in the sandbox** (the same methods are Validated on the 2960-X); not tested: client traffic, stacks, LAG and trunk refusals, LLDP |
| Cisco FTD 7.0.1-84 through FDM, Cisco DevNet sandbox, 29 October 2026 (virtual) | test connection, block device through the network group with its deployment, release, cleanup | **Verified in the sandbox**, virtual device, not real equipment; every other FDM action is Experimental ([setup](nac/ftd_fdm.md)) |
| Cisco Secure Firewall Management Center 7.7.12 through FMC, Cisco DevNet sandbox, 29 October 2026 (virtual) | sign-in, listings, dynamic objects, block device through the dynamic object and release (see the connector page) | **Verified in the sandbox**, virtual device, not real equipment; every other FMC action is Experimental ([setup](nac/ftd_fmc.md)) |
| Amazon Web Services, lab account (eu-central-1), 3 November 2026 | block a server through the isolation group, quarantine by swapping its security groups, release at expiry, refusal of an address without a server and of protected servers and networks | **Validated** for these actions, in a cloud lab ([setup](nac/aws.md)) |
| TP-Link Omada controller 5.15.24.19 with an ER605 and an EAP110 | reading, and the controller's own client block; **the block and the release through DENIS were not tried yet** | The client block needs no lab setting; what was tried is in [its page](nac/omada.md) |

The matrix below says what is *Built* and what is *Experimental*, per action.

**Validation is per action** (4.2). An action validated on real equipment shows no *Experimental* mark and needs neither
*Allow Experimental connectors (lab use)* nor *Allow experimental actions (lab use)*, by the
owner's decision. The other actions of the same connector keep the mark and the lab settings: on UniFi, the block by MAC of
a client that is not wireless and the port actions; FortiGate has none left; on Palo Alto, the
block through the static address group, the static quarantine group and the domain block; on MikroTik, disabling a
port and the domain block. The *Experimental* mark appears in the Respond dialog as a pill in the title, in the *Through* value and on the method that is
Experimental in the *Through* list, and only where it applies.

## Capability matrix

*Written from the capability tables in the code (`CAPS` in each `src/nac_*.rs`) by `tools/gen-enforcement-matrix.py`; a test fails when the table below differs from what the generator writes.* The states:

* **Built**: the code exists and has been validated on real equipment. A method marked *(sandbox only)* was verified in the vendor's sandbox on a virtual device, not on a physical one: it is no longer Experimental and needs no lab switch, but it is not claimed for hardware.
* **Experimental**: the code exists and has not been validated on real equipment. It needs the lab switches.
* **Not built**: the connector does not do this yet in this version.
* **Unsupported**: the device or its interface cannot do this honestly, so DENIS does not offer it. It is shown as
  unavailable and never faked.

Each cell also names the method, DENIS's name for how the action is done. Where a connector has two methods for one action
(for example MikroTik, Meraki and Palo Alto quarantine), both are listed with their own state. "Built" and "Experimental" mean the code exists; every
connector offers its actions through the plan and apply path (see *What is available today*).

<!-- matrix:begin -->

| Connector | Block device | Block flow | Block domain | Quarantine | Disable port | End sessions |
|---|---|---|---|---|---|---|
| [SNMP v2c & v3 (port shutdown & quarantine VLAN)](nac/snmp.md) | Unsupported | Unsupported | Unsupported | Built: `access_vlan` | Built: `if_admin_status` | Unsupported |
| [Fortinet FortiGate](nac/fortigate.md) | Built: `address_group` | Built: `deny_rule` | Experimental: `fqdn_group` | Built: `quarantine_group` | Unsupported | Built: `session_clear` |
| [Palo Alto PAN-OS](nac/paloalto.md) | Built: `dynamic_group`; Experimental: `address_group` | Built: `deny_rule` | Experimental: `url_category` | Built: `quarantine_dynamic_group`; Experimental: `quarantine_group` | Unsupported | Built: `session_clear` |
| [OPNsense](nac/opnsense.md) | Experimental: `alias` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_alias` | Unsupported | Experimental: `state_kill` |
| [SonicWall](nac/sonicwall.md) | Experimental: `address_group` | Unsupported | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Check Point](nac/checkpoint.md) | Experimental: `group` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Juniper SRX](nac/juniper.md) | Experimental: `address_set` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_set` | Unsupported | Experimental: `session_clear` |
| [WatchGuard Firebox](nac/watchguard.md) | Experimental: `blocked_sites` | Unsupported | Not built: `name_block` | Unsupported | Unsupported | Unsupported |
| [MikroTik RouterOS](nac/mikrotik.md) | Built: `address_list`, `block_client_mac` | Built: `deny_rule` | Experimental: `dns_static` | Built: `quarantine_list`; Not built: `access_vlan` | Experimental: `ethernet_disable` | Built: `disconnect_client`, `conntrack_remove` |
| [Ubiquiti UniFi](nac/unifi.md) | Built: `fw_policy`, `block_sta` | Built: `fw_flow` | Unsupported | Experimental: `port_profile` | Experimental: `port_disable` | Built: `kick_sta` |
| [Cisco Meraki](nac/meraki.md) | Experimental: `client_policy_blocked` | Unsupported | Unsupported | Experimental: `group_policy`; Not built: `access_vlan` | Experimental: `port_disable` | Unsupported |
| [TP-Link Omada](nac/omada.md) | Built: `client_block` | Unsupported | Unsupported | Not built: `client_vlan` | Not built: `port_disable` | Unsupported |
| [Cisco Catalyst 9800 wireless controller (WLC)](nac/ciscowlc.md) | Unsupported | Unsupported | Unsupported | Unsupported | Unsupported | Experimental: `client_delete` |
| [Cisco Adaptive Security Appliance (ASA)](nac/asa.md) | Experimental: `object_group` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Experimental: `clear_conn` |
| [Cisco Secure Firewall Device Manager (FDM)](nac/ftd_fdm.md) | Built: `network_group (sandbox only)` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Cisco Secure Firewall Management Center (FMC)](nac/ftd_fmc.md) | Built: `dynamic_object (sandbox only)`; Experimental: `network_group` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_dynamic_object`, `quarantine_network_group` | Unsupported | Unsupported |
| [VMware NSX-T Data Center (NSX-T)](nac/nsx.md) | Experimental: `dfw_group` | Experimental: `deny_rule` | Unsupported | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Amazon Web Services security groups (AWS)](nac/aws.md) | Built: `isolation_sg` | Unsupported | Unsupported | Built: `security_group_swap` | Unsupported | Unsupported |
| [Microsoft Azure network security groups (NSG)](nac/azure.md) | Experimental: `isolation_nsg` | Experimental: `deny_rule` | Unsupported | Experimental: `nsg_swap` | Unsupported | Unsupported |
| [Microsoft Hyper-V](nac/hyperv.md) | Experimental: `port_acl_deny_all` | Experimental: `deny_rule` | Unsupported | Experimental: `access_vlan` | Experimental: `vnic_disconnect` | Unsupported |
| [Proxmox Virtual Environment (VE)](nac/proxmox.md) | Experimental: `vm_firewall_drop` | Experimental: `deny_rule` | Unsupported | Experimental: `quarantine_ipset` | Experimental: `link_down` | Unsupported |
| [RADIUS Change of Authorization (CoA)](nac/radius_coa.md) | Unsupported | Unsupported | Unsupported | Unsupported | Unsupported | Experimental: `radius_disconnect`, `radius_disconnect_session` |

Of the 132 cells (22 connectors, 6 actions; a cell with two methods counts by its best one): 22 are Built, 47 Experimental, 10 Not built and 53 Unsupported.
22 of the 22 connectors have code for at least one action.

<!-- matrix:end -->

MikroTik `block_client_mac` and `disconnect_client` are verified on the new `wifi` stack (one access point under a
CAPsMAN manager, 4.5). A client on the legacy `wireless` package or the legacy CAPsMAN is not supported and is refused
unless both lab switches are on ([MikroTik](nac/mikrotik.md)).

Why a cell says Unsupported, in short:

* **A firewall, SRX, NSX-T or a cloud service has no access port**, so *Disable port* is not offered. A cloud instance has no
  switch port either.
* **A switch** cannot block one device on a port and exposes no traffic filtering through the standard tables DENIS uses;
  switching a port off and on does not end one device's sessions.
* **AWS** security groups only allow traffic, so they cannot hold a deny rule.
* **Meraki** replaces the whole MX firewall rule list in one call, and DENIS does not rewrite rules it does not own. Meraki
  documents no way to end a session.
* **Block domain**: a switch, a cloud security group, a hypervisor and RADIUS know no host names; UniFi and Omada are not offered because DENIS found no documented interface to create a name rule (see *Blocking by domain name*); the other firewalls are not built yet.
* **WatchGuard** Blocked Sites works per address only, and offers no group an administrator can reference through the
  interface DENIS uses.
* **RADIUS** Disconnect ends a session and is not a block, RADIUS cannot filter traffic, and a CoA quarantine is applied
  again by the RADIUS server at the next sign-in, so real quarantine belongs in your policy server.
* Where the interface offers no session end (SonicWall, Check Point, FDM, FMC, NSX-T, Hyper-V, Proxmox, AWS, Azure), *End
  sessions* is not offered.

## Blocking by domain name (4.5, Experimental)

*Block domain* (`block_domain`) stops every device behind a firewall or router from reaching a **name** (`example.com`, optionally "and
below": `www.example.com`, `cdn.example.com` ...). It is for names on one of your own threat lists (*Alert and prepare a block*, see
[Threat lists](threat-lists.md)) and for a name you type or choose in Respond. **Everything here is Experimental: no connector's name
block has been tried on real equipment** (only on DENIS's simulated devices), so each needs both lab switches, and no row of the
validated table names it.

**It is a network-wide policy, not a block of one device.** The plan says so in plain words ("All devices behind this firewall"):
the block does not depend on which device visited the name. Applying needs the permission to **block connections** (a name block is a
rule of the same kind as a connection block; there is no separate permission), the password again, the reason, the time limit, the
kill switch, the hourly limit and the lab switches, exactly like every other action. Release, expiry and clean-up of leftovers work as
for the others: the objects carry the `denis-<tag>-<id>` name and a marker in their comment or description, and are found again as
orphans.

| Connector | How (method) | Evidence |
|---|---|---|
| FortiGate | `fqdn_group`: an address object of type `fqdn` (and with "and below" a `wildcard-fqdn` object `*.name`) in an address group **you** created and use as the destination of your own deny policy. Needs the setting *Domain block address group*. | documented (FortiOS address types); not verified |
| Palo Alto PAN-OS | `url_category`: a custom URL category `denis-<tag>-<id>` and a deny security rule at the top that uses it, then a commit (the same scoped-commit rules as the flow block; needs *Allow DENIS to create deny rules*). | best guess (custom URL category entries and `*.` for subdomains); not verified |
| MikroTik RouterOS | `dns_static`: a static DNS entry (`type=FWD`, `match-subdomain`, `address-list` = DENIS's own name list `<block list>-names`) so the addresses the router learns for the name go into that list; DENIS's chain of the same name drops traffic **to** them, except to private, internal and protected addresses and DNS resolvers. Needs *Allow DENIS to create deny rules*. | best guess (`address-list` on a static DNS entry); not verified |
| UniFi | **Not offered.** The console has a domain match in firewall policies, but DENIS found no documentation of that field in the interface it uses; the field names would be a best guess. | documented that the console can; the interface is not documented |
| TP-Link Omada | **Not offered.** URL filtering is a controller setting; DENIS found no documented interface call that creates such a rule. | best guess that none is documented |
| Every other connector | Not offered (OPNsense, Check Point, Juniper, SonicWall, WatchGuard, ASA, FTD: *not built*; switches, clouds, hypervisors, RADIUS: no concept of a name at that layer). | |

**FortiGate and MikroTik block a name by its addresses.** Both turn the name into the addresses it resolves to, so the plan resolves
the name now and refuses the block when any answer is an address DENIS never blocks (private, internal or special, a protected
address, DENIS's, the administrator's or the equipment's own, a DNS resolver), naming the addresses. The plan says that the addresses
can change after the block is applied. On MikroTik DENIS's chain also never drops those addresses later; on FortiGate a later answer
is FortiOS's own (see [FortiGate](nac/fortigate.md)). PAN-OS matches the name in a URL category and is not affected.
While such a block is in force, the hourly check of the actions resolves the name again (a resolver that does not answer within
a few seconds is "cannot tell" for that hour; a check that runs long continues with the next names in the next hour). When the
name now resolves to an address DENIS never blocks, DENIS says so in a notice, once for each set of addresses. The block stays
in force until a person releases it (the notice says so), whoever made it: a person, a rule or the autopilot. DENIS never lifts it
on its own for this; a release by hand is always possible, and a timed block still ends when its time is up.

What a name block does **not** do: it works on the name the device asks for. A device that resolves names elsewhere (DoH, DoT), uses a
cached answer, connects by address or hides the server name (ECH) can still get through. It blocks the **site, never a path**: a web
address with a path on **HTTPS** cannot be blocked (DENIS and the firewall see only the name), so it is refused with that sentence; a
web address with a path on plain **HTTP** can become a block only on a connector with a URL object (PAN-OS above).

**Names DENIS never blocks** (each refusal says which): DENIS's own update, licence and AI endpoints, the names of well-known public DNS
resolvers, the management name of the connector itself, local naming (`localhost`, `home.arpa` ...), and your **protected names**
(`protected_names` in `GET /api/nac` and `PUT /api/nac/settings`). A block of "example.com and below" is also refused when it would cover a protected name. A public
suffix (`com`, `co.uk`) or a single label is refused.

**The fallback that always exists: block the addresses.** DENIS resolves the name now and offers the existing address-level block for
the addresses it got. It is labelled **addresses only, may change** and states how many other names passive DNS saw on the same
addresses (a content network shares one address between many sites). The plan carries two warnings you tick: that the addresses may
change, and (if there are other names) that those sites may be blocked too. From a list, when no connector can block the name, the
prepared block is a connection block from the device that asked to the first resolved address.

**From a list.** A list set to *Alert and prepare a block* creates one prepared block per (list, entry) in *Waiting for your approval*,
at most 50 at a time (a poisoned list cannot flood the queue). It never executes: you open it in Respond, read the plan and give your
password. A list set to *Automatic block* (**Experimental, off by default**) applies a name block by itself only while *automatic
enforcement* is on with both lab switches, only on a connector that offers the name block, for at most the automatic duration, within
the hourly limit of automatic actions, once per name per day, and never when the plan has a warning or a refusal (so never the address
fallback). Since 4.10.1 a plan warns when **5 or more devices used the name in the last 7 days**, so automation leaves such a name to a
person: it may be one your network works with, or the list may have been tampered with. DENIS counts the devices from
[passive DNS](passive-dns.md); while that is off, or has collected nothing yet, DENIS cannot tell, and automation leaves every name to a person (a person reads it as a note of the plan). Every automatic block is audited (`nac.automation.lists.run`) and announced with an undo link.

## Settings for flow blocks on a connector

A connector that can block one flow with a deny rule has two more settings in its form (under Safety):

* **At most this many DENIS deny rules** (`max_managed_rules`, default 50, from 1 to 1000). DENIS refuses a new flow block (code `max_rules`) when it already manages that many rules on this connector. Releasing a block frees a place.
* **Networks this firewall routes between** (`routed_networks`, a list of networks such as `10.0.0.0/24`; only on firewalls that sit in the path of the traffic: MikroTik, FortiGate, PAN-OS, OPNsense, Check Point, Juniper SRX, ASA, FDM and FMC, and since 4.2 UniFi, SonicWall and WatchGuard). When it is set, and a device of the flow is in none of the listed networks, the plan shows a warning that the rule may never see this traffic. Empty means DENIS cannot tell whether the firewall is on the path: its actions are listed under *Other equipment* in the Respond dialog, never recommended and never used by automation. Hyper-V, Proxmox, Azure, AWS, NSX-T, Meraki, TP-Link Omada, the Cisco Catalyst 9800 and RADIUS do not have it: they act on the device or the group itself, and only on their own guests or clients, which DENIS does not know in 4.2, so they too are listed under *Other equipment* ("does not know this device").

Where the rule goes is not a setting: every connector puts its rule first (at the top of the policy, the layer or the access list you name in its form, or with the highest priority the device allows), because a deny rule below an allow rule does nothing.

## Troubleshooting

When DENIS refuses, the plan lists each refusal with a code, and the dialog shows only the refusal: nothing can be applied while it stands.

![The Respond dialog when DENIS refuses: the address is the gateway of the network, and a refusal cannot be overridden](img/respond-refused.png)

The common ones:

| Code | What it means and what to do |
|---|---|
| `enforcement_unreadable` | DENIS could not read whether enforcement is switched on, so it blocks nothing. Try again; if it repeats, check the database. |
| `connectors_unreadable` | DENIS could not read its connector settings, so it changed nothing. Try again; if it repeats, check the database. |
| `enforcement_off` | The kill switch is off. An administrator switches it on under *Settings → Response policy*. |
| `needs_lab` | A lab switch is missing. The text names which one. |
| `needs_config` | The connector needs a setting first, for example the quarantine group or VLAN. Set it in the connector's settings. |
| `needs_rule_opt_in` | Flow blocks need *Allow DENIS to create deny rules* on this connector. |
| `paused`, `not_wired` | The connector is paused (resume it under *Settings → Response policy*) or cannot act yet in this version. A paused connector makes no new change, but a release and an expiry still go through it (4.5). |
| `not_built`, `unsupported` | See the matrix. The text of `unsupported` says why. |
| `not_orchestrated` | The connector is not on the plan and apply path. No connector in this version answers it any more; it stays for a connector added later. |
| `nac_permission` (HTTP 403) | Your account lacks the permission of this action. An administrator grants it under *Users*. |
| `unknown_capability` | The connector has no such method for this action. |
| `reason`, `duration` | The reason must be 3 to 200 characters. The duration must be 5 minutes to 365 days, in whole minutes, or permanent. |
| `target_kind`, `target` | The action does not fit the target (a device, a flow or a port), or the request names no usable address. |
| `target_pair` | The address and the hardware address of the target do not belong together. Since 4.2.1 the text says which case it is: the address is not one the device has now (the text names its current address; choose the device from the inventory), another hardware address was seen with the address after this one (the text names it), DENIS cannot tell which address the device has now, because the one it was seen with last belongs to another device too (4.11.0), the device chosen no longer has this hardware address, or DENIS could not read the inventory. An old row of another device, or an address the device held before it moved, no longer refuses. |
| `own_session`, `protected_self`, `protected_gateway`, `protected_infra` | The target is your own address (for a switch port: the device you are using is behind it), or DENIS itself, the gateway (also one a person confirmed), or a DNS or directory server: a device whose type a person set to one. This never changes. For AWS and Azure `protected_infra` also refuses a server that only looks like one (see `protected_infra_unconfirmed`), because those actions ask no such question. |
| `protected_infra_unconfirmed` (a warning to tick) | The device looks like a DNS or directory server only by an open port (53, 88 with 389, 636, 3268, 3269) or by the type DENIS guessed (4.10.1; before, it was refused). Any device can open such a port, so an administrator can go ahead after checking that the network does not depend on it: blocking a real one takes name resolution or sign-in down. Automation never acts on it. Set the type *DNS server* or *Domain controller* on your real servers and DENIS always refuses them. |
| `server_behind_port` (a warning to tick) | A DNS or directory server is behind the switch port you want to switch off or move with SNMP: one whose type a person set, or one that looks like it by an open port or a guessed type (4.10.1; before, the plan did not mention it). Every record of the device counts. Automation never acts on it. When the server became known only after the plan was made, the apply is refused and a new plan shows the warning. The port actions of a controller keep their own answer for a server whose type a person set: they refuse it (`protected_infra`). |
| `protected_net` | The address is in a network this connector is set never to block (its *protected networks* setting). You can change that setting. When the device is named by its hardware address (a quarantine from the device's page), the text names the address that matched and when it was last seen: its newest address, or one seen within a day of its newest sighting (seven days for IPv6). |
| `protected_net_earlier` (a warning to tick) | The device, named by its hardware address, was in a protected network earlier and has been seen since at another address, today, inside a network the connector routes (when its *routed networks* are set). The warning names both addresses and their times; tick it only if the device no longer uses the old one. Without that fresh sighting the action is refused instead. |
| `protected_earlier` (a warning to tick) | DENIS itself, a gateway or a DNS or directory server was seen with the address only more than a day before its own newest sighting, and another device of the same site has been seen with it since (4.2.1). Tick it after checking that the protected device no longer uses the address. Automation never acts on it. |
| `address_in_two_spaces` | The address is used by devices in two different address spaces of the site (Settings → Capture → *Address spaces*, 4.4), so a block could reach the wrong one. Name the device by its hardware address, or act on a switch port. Only a site that declared address spaces is judged. |
| `protected_connector` | The target is on this connector's own never-block list, or is a virtual router address. |
| `protected_list` | The target is on your hands-off list (*Network → Readiness → Hands-off devices*). Remove it from the list there, with your password, if the action is meant. |
| `site`, `egress` | The target belongs to another site than the connector, or the tenant is not allowed to reach this address. |
| `port_class` | A connector that reports its own port kinds (Meraki, UniFi, MikroTik, Proxmox, Hyper-V) acts only on an access port. It refuses a trunk, an uplink, a port-channel member, a management port, or a port whose kind it cannot tell. |
| `port_list_missing` | The UniFi controller did not return the list of the settings of single ports (4.11.0; before, a warning to tick). DENIS writes that list back whole, so the settings of the other ports could be lost. Try again, or change the port in the controller. See [UniFi](nac/unifi.md). |
| `self`, `gateway`, `own_switch`, `management_port`, `mirror_port` | A switch port action that would cut DENIS off: the port DENIS itself, the gateway or the way to the switch is behind, the switch's management port, or a mirror (SPAN) port, which carries the copy of the traffic DENIS reads (switching it off would blind DENIS). This never changes. |
| `denis_path` | A switch port toward another switch DENIS reads, or toward the spanning-tree root, where DENIS cannot show that its own way to the switch goes through another port (its own hardware address, or the gateway's when DENIS is in another network, learned on another port of that switch). Refused, not a warning (4.2). See [Switches](switches.md#what-denis-refuses-whatever-you-confirm). |
| `snapshot_truncated`, `unreadable` | The switch's forwarding table was read only in part, or a list DENIS judges the port with could not be read. Read the switch again; see *Health* if it stays. |
| `multiple_ports`, `arp_conflict`, `already_down`, `already_disabled`, `no_fdb`, `fdb_unmapped` and the other switch codes | Since 4.2 each switch refusal has its own code (before, they came as one `observe`). The text says what to do. |
| `uplink`, `switch_behind`, `trunk`, `trunk_port`, `lag_member`, `cdp_neighbour`, `class_unknown`, `behind_port` (warnings to tick) | A switch port that is not a plain access port: an uplink to another switch DENIS reads, a trunk, an aggregation member, a CDP neighbour, a Cisco port of unknown kind, or equipment learned behind it. Since 4.2 these are no longer refused: an administrator can switch such a port off **by hand only**, after ticking each warning in the plan and again at the apply, with the reason, the password and the typed port name. Each warning says what is behind the port and what it cuts. DENIS never proposes such a port, and automation and Autopilot never act on it. See [Switches](switches.md#ports-that-are-not-plain-access-ports-by-hand-only-with-warnings-to-tick). |
| `conflict` | Another DENIS action is already active on this target. Release it or extend it. Since 4.5 a switch named by its hardware address is one target however the address is spelled, and a client blocked by its hardware address (UniFi, Meraki, Omada, MikroTik Wi-Fi) is one target whether the action was planned from its address or from its hardware address. |
| `max_rules` | The connector already holds the most DENIS rules allowed (50 by default). |
| `cap_reached` | The hourly limit is used up. Wait, or raise it under *Settings → Response policy*. |
| `same_subnet`, `no_endpoint_here` | Flow refusals, explained under *Block a connection*. |
| `no_effect`, `effect`, `observe` | The connector could not say what it would change or undo with, so DENIS will not act. |

Every place that asks "is this a protected device" asks it of the whole device (4.10.1): all rows DENIS has for its hardware address, at every
site, and the other interfaces linked to it. One row that says gateway, DENIS itself, hands off or industrial protects them all, for a
device, for the port it is on and for every connector.

Other situations:

* **`unconfirmed`.** DENIS did not get a clear answer. Use the action's *check* (or *Check now* on a switch port) to read the
  device back. A confirmed change stays active; one that is gone becomes `restored_elsewhere` (since 4.6.1 only after a second
  reading that agrees, see *Drift*).
* **The device could not tell (4.6.1).** An answer DENIS cannot read (an empty or unparsable reply to a read), or a group that
  is no longer found under the name the action recorded (renamed or deleted on PAN-OS or FortiGate, or an NSX group outside
  the domain the action was made in), is "cannot tell", never "released": the release removes nothing and the action stays
  open (*The firewall has no group … any more*). Check the device; if the address is not blocked any more, mark the action
  resolved by hand. DENIS also never writes a group from such an answer.
* **More kinds that tell "cannot tell" from "released" (4.6.2).** The same rule now holds for the Cisco ASA (a block group or
  an access list that is not found under its name, or reads empty, while DENIS's objects are still there), FDM, Check Point,
  Juniper SRX and SonicWall (a group or address set not found under its name while DENIS's object is there), FMC (a group or
  dynamic object is looked up by its name and then by the id the action recorded, so a rename in FMC is followed; one found
  under neither is "cannot tell"), and MikroTik (a table read answered with something that is not a list). An answer of FMC
  that cannot be read, or a mapping whose address DENIS cannot read, is never "no mapping" (documented from the code).
* **Present but changed is a deviation (4.6.2).** An object that is still in force but was edited on the device keeps the
  action open as a deviation; it is never read as gone, and the second reading does not close it: DENIS's object still in the
  block group with another address or an edited description or comment (Check Point, Juniper SRX, SonicWall, FDM, FMC), a
  MikroTik list entry or flow rule whose comment no longer carries DENIS's marker, a disabled MikroTik list entry, and a
  MikroTik drop rule narrowed by another matcher (an interface, a port). A MikroTik entry or rule that lost the marker is not
  removed by the release, which says so and stays open: check it on the router. On the Juniper SRX the release takes an object
  whose description was edited out of the address set and leaves the object (listed as left behind); before 4.6.2 that release
  was refused for good.
* **A narrowed rule is a deviation (4.10.1).** A DENIS rule that somebody turned round, put on a schedule or limited to users,
  services or places no longer blocks what the action says, so it is shown as a deviation (OPNsense, FortiGate, Palo Alto,
  Check Point, FDM; FMC, UniFi and WatchGuard did this before). Not compared: the content of the address objects inside a
  group of yours. Tested against simulated answers, not on the devices.
* **The controllers and clouds read the same way (4.6.2).** A release that cannot find what it is to undo is "cannot tell" on
  these kinds too: a TP-Link Omada controller or the Meraki Dashboard that no longer knows the client (Meraki is also asked in
  the network the block was made in, not in today's setting), an AWS answer that does not list a recorded interface (only
  EC2's own "not found" proves it gone), an Azure interface or NSG not found while the connector now uses another Resource
  Manager address or directory than the action was made with, and a Proxmox quarantine IP set that is not listed under its
  name. The action stays open; check the device and mark it resolved by hand. An answer DENIS cannot read is never an empty
  list: the Hyper-V port ACL list (read with its two fields as text), the Proxmox IP sets, the Cisco 9800 controller's lists
  and the Meraki link aggregations (the port is then refused). A Meraki block of a client whose policy DENIS cannot write
  back as it is (a policy per SSID) is refused at the plan. A Proxmox guest option that was not set before the isolation is
  put back as not set, never as ACCEPT. Documented from the code; the Hyper-V and Proxmox points wait for a lab run.
* **WatchGuard reads its whole list (4.7.0, Experimental).** The WatchGuard connector reads the Blocked Sites list page by
  page to its end, and says an address is not on it only when every page was read and every other entry plainly concerns
  something else; a missing or wrong paging flag, an entry without its id, device, address or description, or more pages than
  DENIS reads is "cannot tell". A release removes DENIS's entry only after reading that it is still there and still carries
  the action's mark, wherever it is on the list (through the list, or the entry read by its recorded id); when it cannot
  tell, it removes nothing, the action stays open and the release says what to do. A release is confirmed by a completed
  deployment that started after WatchGuard Cloud's own time of its answer to the removal where it gave one, and says from
  when a deployment counts. See [WatchGuard Firebox](nac/watchguard.md). Documented from the code and the vendor
  documentation; not run against a real account.
* **Only a change that is really gone closes an action (4.10.1).** Every capability says exactly what is on the device: in
  force, changed there, set up but not deployed, or gone. An answer that says only "not as DENIS set it" is "cannot tell"
  and keeps the action open. "Not there" alone means "gone" only where the change is one value on the device (a client is
  blocked or it is not, a port is on or off).
* **Half of a block is a deviation (4.6.2).** A block made of several parts of which some are still there is a deviation,
  never "gone": an Azure flow block with a rule missing, edited or overtaken by an allow rule, half of a Hyper-V isolation
  or flow block, a Proxmox flow block with a rule missing or pushed down, and a Proxmox isolation with one DROP policy left
  while the firewall is on. A MikroTik Wi-Fi access-list entry or static DNS entry whose comment lost DENIS's marker, and an
  FDM or FMC deny rule renamed on the device (still naming the action's own objects), read the same way; the renamed rule is
  removed by the release, the MikroTik entries are left for a person to check.
* **FDM and FMC deployments (4.6.2).** The release of an FDM block is confirmed by the release's own deployment, or by a
  pending list that holds nothing of DENIS's; the deployment of the block itself no longer counts as proof. When DENIS's own
  steps record no deployment but someone else's deployment published the block (on FDM the pending list then holds the removal
  of DENIS's object), the release or the undo of a failed block deploys the removal, after the usual check for other people's
  changes, and the release is confirmed only when nothing of the action is pending.
* **A switch that stays busy (4.6.1).** DENIS makes one change at a time on each switch. A block or a release that still finds
  another DENIS change running there after a 30-second wait is refused before anything is sent (*Another DENIS change is still
  running on this switch*); try again. Before 4.6.1 it went on after the wait.
* **The record could not be written (4.6.1).** A change that went to the device but whose result the database did not take is
  answered as *not confirmed*, never as done. An automatic action (a rule, Autopilot, a list) asks again right before it writes whether its source may
  still act (automation on, the rule unchanged and still automatic, its administrator or MSP link still allowed), and sends
  nothing if not. If the tag that marks DENIS's objects on devices cannot be read, the action is refused (`owner_tag`); a new
  tag is never made in its place.
* **A switch port switched off by the first port control (before 4.2).** Such a record has no end time: the expiry and the
  reconcile job leave it, and *Health* counts it in the note of the actions with no end (see *Actions with no end time*). *Enable* (or *Release*) switches the port on again
  and reads it back. DENIS refuses that when the switch was removed, has no write credential or another address, or the port
  at that index now has another name; the record then stays. Switch the port on yourself at the switch and close the record
  with *Resolved by hand* (the password is needed; 4.7.0). DENIS reads the port first: still off, nothing is closed
  (`still_present`); on, the record is closed as checked; DENIS cannot read it, only your tick closes it, "on your word". It
  writes nothing to the switch. The state log gives the reason `resolved_by_hand`; a release by DENIS itself is
  `legacy_port_release` (before 4.7.0 it also read `resolved_by_hand`).
* **`rollback_failed`.** DENIS could not undo it, and it is still in force. DENIS retries on its own; you can retry now or,
  if you removed it on the device yourself, mark it resolved by hand (the password is needed). Look at the device and at the
  action's steps before doing either. *Resolved by hand* reads the device first and is refused (`still_present`) while
  anything of DENIS's change is still there: in force, changed by someone (a deviation), set up and not deployed yet, or a
  PAN-OS tag still registered while the group does not list the address (4.7.0; before, a changed or undeployed change was
  answered as *cannot tell* and the tick closed the record). Release it instead: the release removes it and reads it back. Since 4.10.1
  one case has a way out: when somebody edited what DENIS made and the release therefore leaves it (a Check Point rule, some of
  the firewall options of a Proxmox guest), the request answers `edited_on_device`, and you may confirm that you take it over.
  The record then closes as *Changed outside DENIS* (state log reason `taken_over`, an audit entry of its own); nothing is sent
  to the device, and DENIS no longer watches or ends what is left there. A removal that waits because someone else has changes pending on the device (PAN-OS
  without scoped commits, Check Point, FDM, FMC network groups, Juniper, SonicWall: the commit or deployment DENIS needs
  would publish their work) says so (*The removal waits: …*, code `held_by_pending` in the row's verification) and is tried
  again every 5 minutes instead of the growing back-off; the plan of such an action says this in advance.
* **`restored_elsewhere` after a restart.** A switch that restarted since the action lost DENIS's change (it is in the
  running configuration only). When the switch's uptime is lower than at the apply, the row says so and the state log
  carries the reason `device_restarted` instead of `drift`.
* **An orphan is listed.** An object named `denis-...` on a device is not accounted for. Check that it really is DENIS's,
  then remove it through the API.
* **Drift (`restored_elsewhere`).** Someone changed the device by hand, or it restarted. DENIS does not reapply. Start a new
  action if you still want it. Since 4.6.1 one reading without the change does not close the action: the row stays as it is
  and says so (*The device did not show DENIS's change this time*, `absent_once` in its verification), and the next check (at
  least a minute later, usually the next hourly pass) closes it only if the change is still not there. A reading that shows
  the change in between starts over. The release stays possible all the while.
* **A repeated request.** A request sent twice returns the first answer with `"replayed": true` and does not touch the device
  a second time. An apply that was refused before anything was written (a missing tick, a reason too short, the hourly
  limit) does not use its plan up: sending it again answers the same refusal, or goes ahead once the cause is gone (4.5).
* **DENIS stopped in the middle (an update, a restart, a lost HA lease)** (4.5). An action keeps the end it was meant to
  have from the moment it is written, so one that was cut off still ends on time (late at worst, and said so). A
  *Starting* or *Being removed* action that does not move for two minutes says that it is taking longer than usual and when
  DENIS looks at it again (`stalled_until` in the API): ten minutes after it stopped when another DENIS start left it, 45
  minutes when this one may still be at it (a firewall commit or a deploy can take that long). When the time written on the
  action is in the future (a clock that was ahead), the ten minutes count from when this DENIS first looked at any such action, and on an HA pair not before this node became the leader (4.10.1). A cut-off apply that had done
  some of its steps becomes *Partly done*, is released at its end and can be released now; one with no
  step on record becomes *Not confirmed*, keeps its end, and becomes *Failed* only when a second reading on a later check
  does not find the change either (4.10.1: a slow device may still have made it; a Palo Alto tag is closed on the first). *Resolved by hand* on a *Partly done* action is accepted only on your word (the tick), because reading the device
  cannot show the part that was done. An *End sessions* that was cut off, or not confirmed, leaves the active list by itself
  (it has nothing to undo).
* **During an update** (4.6.0). Every change DENIS makes on a device starts through one gate. While DENIS replaces its
  program (seconds), every apply, release, extend, removal of a leftover object, write test and port switch-on is refused
  with `updating` and nothing is sent: try again a minute later; the expiry job and the hourly checks try again by
  themselves. While a freshly installed version is not confirmed yet (a few minutes), only what DENIS would start by
  itself waits: an automatic block by a rule, a list or Autopilot is not made (`update_unconfirmed`, the suggestion stays
  for a person, nothing is queued), and the re-registration of a lost Palo Alto tag and the repair of a MikroTik name
  chain wait for the next check after the confirmation. Releases, expiries and what a person asks for run, with one
  exception from 4.6.1: while going back from that update would put the database back from its copy, a person's new
  block, quarantine or port switched off is refused too (`update_unconfirmed_restore`, nothing is sent or recorded; the
  restored copy would not know it while the device keeps it; see docs/updates.md). A write test
  of a switch and the removal of a leftover object are refused on a cluster node that is not the leader (`not_leader`),
  and an extend is refused when enforcement was switched off after the dialog was opened.
* **A removal that answers with an error.** Before a removal is called failed, DENIS reads the device back: when the change
  is gone (it was already removed, or the device answered "not found"), the action is *Released* and the device's answer
  is quoted (4.5).
* **Changing the object a connector writes to while it has active actions** (4.6.2). A change of an object setting (the
  alias, address group, address list, tag or security group the connector puts blocks in) is refused the same way
  (`409 live_actions`, the changed keys in `settings`) while the connector has active actions. While blocks made by the older
  *Block…* route are in force it is refused with `409 legacy_object_in_use`, which cannot be confirmed away: those records do
  not name their object, so their release would look in the new one. Release them first, then change the setting.
* **Removing a connector, or changing its address, while it has active actions** (4.5). Refused with `409`
  (`code: live_actions`, the action ids in `actions`): release them first, so that DENIS removes what it put on the device.
  To go ahead anyway and leave those changes on the device, confirm it: `DELETE /api/nac/connectors/{id}?acknowledge=live_actions`,
  or `"acknowledged": ["live_actions_elsewhere"]` in the update. Send the action ids you were shown with it
  (`&actions=4,5`, or `"acknowledged_actions": [4, 5]`): when another action began meanwhile, DENIS refuses again and names all
  of them (4.11.0). An action made through a connector that now points to another
  device is never released, read back or extended there: its release ends *Removal failed* with the reason, and you remove the
  change on the old device and mark it resolved by hand. The place a connector acts on counts as well as its address: a change
  of tenant, subscription or resource group (Azure) is "another device" too, and so is a change of site of a UniFi
  controller (4.9.0; an action recorded before then is judged by the site its record names; Omada records the site of
  the block and releases there). A connector that records its own place with
  the action (an AWS region, a FortiGate VDOM, a PAN-OS virtual system) releases there even after the setting changed. An
  action recorded before these were stored is judged by the address alone.
* **Leftovers after a change of settings** (4.10.1): on FortiGate, Palo Alto, Check Point, NSX, Proxmox, UniFi (firewall
  policies) and WatchGuard Cloud the search for leftover objects also looks in the places (VDOM, vsys, layer, policy, IP set, site, Firebox) that earlier actions of the
  connector recorded, not only in the ones its settings name now.
* **Removing an orphan** (an object with DENIS's marker and an action id) is refused when the ledger row of that action
  cannot be read: DENIS cannot tell then that the object belongs to no live action.
* **A suggestion closed meanwhile.** A block suggestion that someone approved, dismissed, or that expired, can no longer be
  planned or applied (`prompt_closed`, `409`). Plan the action from the device instead (4.5).
* **A change that is set up but not deployed** (4.5). A connector that can tell (none yet; the vendor packages add it) says when
  DENIS's change is configured on the device but not in force yet, or still there but weakened (no longer first, disabled,
  changed). The action then stays active (*Not confirmed*, or in force with the difference said) and is never closed as
  *Changed outside DENIS*.
* **A way into an account that may do more** (4.10.1). Nobody gives permissions they do not hold, and nobody takes over an
  account that holds them either: making it an enabled administrator again, resetting its password or linking a single
  sign-on identity to it needs a caller who holds every permission stored for it (`nac_holder_protected`, `403`).
  Otherwise take the permissions away first (audited), or use `denis user reset` and `denis user enable` on the server.
* **The last person who may release.** Disabling, demoting or deleting the last administrator who may release actions of a
  type that are still active is refused, like taking the permission away (`nac_last_holder`, `409`) (4.5). An administrator
  limited to some sites counts only for the actions it may release (equipment bound to a site it may change), and limiting
  an account to some sites is refused in the same way (4.10.1). Lifting such a limit is always possible.

More general help is on the [Troubleshooting](troubleshooting.md) page.

## Automation

**Highly experimental. Off by default.** Automation means DENIS blocks or quarantines a device without asking anyone.
There are three levels:

* **Level (a), nothing.** This is how DENIS works until you change it. A person plans, confirms and applies every action.
* **Level (b), automatic enforcement by rules.** A policy that you mark for it can block or quarantine a device by itself
  when the device keeps breaking that policy. No AI is involved: the rule is the one you wrote.
* **Level (c), Autopilot may block.** Even more experimental, and a separate switch under level (b): it needs level (b) on,
  its own warning, the typed phrase **LET AUTOPILOT BLOCK**, your password, Autopilot active after its shadow period, at
  least 7 days of "would have blocked" records of which at least 10 were judged by a person and 95 % agree. Autopilot then
  may quarantine (or block) one ordinary device for at most 24 hours when a rule or detector reports a high severity
  finding. It never acts on the model's opinion alone, never on OT or infrastructure devices, and everything goes through
  the same path, limits, kill switch and audit as any action. See [Autopilot may block](autopilot.md#autopilot-may-block-experimental).

### Switching level (b) on

*Settings → Response policy → Automation (Experimental)* has one switch. Switching it on needs, all together:

* a signed-in administrator who may act on the network (not an API token, not `--insecure-no-auth`, not an account limited to
  some sites) and who holds the permissions to block a device **and** to quarantine;
* the administrator's password again;
* the typed phrase **AUTOMATIC ENFORCEMENT** (capitals do not matter, spaces around it do not matter, anything else is refused);
* both lab switches (Experimental connectors, and Experimental actions) and the enforcement switch on.

Switching it **off** is one click for any administrator, without a password. It also switches level (c) off. Actions that are
already running keep their end time and can be released at any time.

### Which rules take part

Switching automation on does nothing by itself. A rule takes part only when you choose **Respond automatically** under
the rule ("When this rule matches", see [Responding automatically](#responding-automatically)): the action, the
connector and its method, how long, and a trial of at least 7 days before it acts. The 4.1 button *Mark a policy...* is
gone in 4.2, and the policy API no longer sets a mark (it made a policy act at once, without the trial).
**Every edit of the policy clears the mark**, and the rule goes back to "prepare", because what you approved was the
policy as it was. A mark acts only beside the rule's own automatic setting, switched on for real, naming the same
action, connector and method.

### What DENIS does by itself, and what it never does

When a marked policy produces a block suggestion, DENIS builds the same plan a person would see and applies it through the
same path, with the rule as the actor:

* **Time-limited, always.** The action lasts the shortest of the policy's time, the longest automatic time you set and
  7 days. The default is 1 hour. An automatic action is never permanent.
* **No warnings.** If the plan has any refusal or any warning, nothing is done and the suggestion stays open for a person.
  DENIS tells you "Automatic enforcement skipped" and why.
* **Limits.** Automatic actions count against the hourly limit of all enforcement, and against their own limit (1 to 10 per
  hour, default 3). One policy can cause at most 2 per hour. A device gets at most one automatic action in 24 hours, even if
  you undid the first one. A flood of alerts cannot go beyond these limits.
* **Fresh and after the mark.** Only a violation seen in the last 15 minutes, and after the policy was marked, can trigger it.
* **Only on evidence DENIS has seen whole** (4.8.0). Automation waits, and leaves the suggestion to a person,
  while the analysis of this installation's own capture is more than 60 seconds behind the network (code
  `analysis_behind`; it acts once the analysis has caught up); when a gap in coverage of the main interface (frames
  lost, the capture stalled or not running), or a traffic window that was not judged, overlaps the ten-second window of
  the last violation (for an IT or OT watch rule, from the earlier of its two matches), or such a gap is open now (code
  `analysis_behind`; any lost frame there counts, because it could be the one that would have shown otherwise; see
  [Visibility](visibility.md)); and when the device's address now was first seen after the violation (IPv4; for a
  device with only IPv6 addresses, when all of them are newer than the violation; read from the stored device, which
  follows the live inventory within about two seconds; code `target_changed_since_evidence`). A violation older than
  15 minutes carries the code `evidence_stale`. The code is in the audit entry `nac.automation.rules.skipped` and,
  beside the sentence, in the waiting response (`auto_skipped_code`). A person's own action is not held back by these
  checks. A mirror that is unplugged, removed or switched off does not stop automation. Autopilot blocking (level (c),
  Experimental) passes the same checks, over the window of the finding it acts on. The 60-second check measures the collector's delay, not a detection
  lane that is behind: a violation found in a window judged late is held back by the 15-minute freshness rule only.
* **Not during an update.** While DENIS installs an update, and until the new version is confirmed (a few minutes), it
  starts no automatic action; the suggestion stays open for a person, and nothing is queued (4.6.0).
* **Never on** DENIS itself, the gateway, industrial (OT) devices, or network and server infrastructure (routers, switches,
  firewalls, access points, servers). The guards that apply to everyone also apply here: management ports, the port DENIS or
  the gateway is behind, and the addresses on your "never block" lists. An uplink, a trunk or another port that is not a
  plain access port always carries a warning, so automation never acts on it (a person can, by hand).
* **Not on a device someone else just moved under the rule** (4.10.1). A device's tags, type, zone, Purdue level and noise
  profile decide which rules apply to it, and an editor or an API token may change them. DENIS records who last changed
  one of these fields. When it was anyone but a full administrator (an editor, an administrator limited to some sites, an
  API token, a planned-device link, an approval by phone, a relayed customer), automation leaves the device to a person
  for 24 hours and until the rule is marked again after the change (code `placement_changed`, in the same places as the
  codes above). To mark a rule again, open it, type your password under *Respond automatically* and save without a
  change: the trial and the live state stay. For Autopilot blocking, switch it off and on again. Marking confirms every
  device changed until then, so look at them first (the history of a device says who changed what). A person's own action
  is not held back, and a device last changed before 4.10.1 is not either.
* **Checked again every time.** The administrator who switched automation on must still exist, still be an enabled
  administrator without a site limit and still hold the permission. If not, automation stops itself, says so on every
  notification channel and writes `nac.automation.suspended` to the audit log. A database read that fails during this
  check stops nothing: that pass does nothing, and the next pass checks again. A lab switch switched off does the same. The
  enforcement switch off stops it without suspending it. The administrator who switched a rule's automatic response on
  for real is checked too: one who lost the permission or was switched off sends that rule back to "prepare", with a
  notice. A rule still in its trial only writes down what it would have done, so it never suspends automation.
* **Leader only.** On a cluster only the leader acts. The database refuses the writes of a leader that lost its lease
  (the write fence, Experimental like the whole pair), but a change already on its way to a device cannot be recalled.
  Since 4.6.2 every request of automatic enforcement that changes something asks the lease again right before it
  leaves (see [Active responses](#active-responses)). Treat automation on a cluster with extra care.

### Undo

Every automatic action is announced on every notification channel (high severity, never filtered) with the device, the
policy, the end time and an **Undo** link: `<public address>/#/enforcement/action/<id>?undo=1`. The link only opens the
console. Nothing changes until you press **Undo** there, signed in, so a mail or chat link preview cannot undo anything. Undo
is an ordinary release through the same path (it works with enforcement switched off, and needs the permission of the action).
A link names one action, and works once.

### Level (c): letting Autopilot block

Under "Let Autopilot block" in the same box. The switch is greyed out until every line above it says *Yes*. It is audited as
`nac.automation.autopilot` (on, off, who, the typed phrase, the agreement figures), `nac.automation.autopilot.run` for each
block, `nac.automation.autopilot.refused` for each refusal (including a refused suggestion of the model), and
`nac.automation.suspended` when it stops itself. Autopilot blocks are in the ledger as actor `autopilot`, with the decision as
the origin. They count against the hourly limit of all enforcement and against the automatic limit of level (b); on top,
Autopilot may do 2 an hour, 6 a day and one per device in 3 days, and never for more than 24 hours. Switching level (b) off
switches level (c) off in the same write. Level (c) acts only on a finding seen in the last 15 minutes, and after Autopilot
was switched off or to shadow mode and back it waits until level (c) is switched on again; the box shows "On, but not
blocking right now" with the reason. Every switch and limit change is written as one step on the stored setting, so a
"Switch off now" is never undone by a change someone else saved at the same moment. A limit that is reached is written to
the audit log once per waiting response and hour.

### Audit

Switching on or off, every limit change, every skipped suggestion and every automatic action is in the audit log:
`nac.automation.rules`, `nac.automation.rules.run` (with the policy id and revision), `nac.automation.rules.skipped`,
`nac.automation.suspended`, `policies.auto_enforce`, and the action itself as `nac.<connector>.<action>` by `rule:<policy id>`.

Every change of a connector's safety options is in the audit log too, as `nac.connector.safety_options`, with who
made it and, for each option, its old and new value: *Allow DENIS to create deny rules*, the protected addresses and
networks, the routed networks, the most rules DENIS may hold, the lists, groups and VLANs it works in, TLS and host-key
verification, a pinned certificate (named by a short fingerprint), and whether the connector is in use. Passwords and
tokens are never written there. The kill switch and the hourly limit (`nac.settings`) and the lab switches (`nac.lab`)
are recorded with their previous value as well. With the deny-rule option off, or stored as anything but a real
"on", DENIS refuses a flow block at the plan and again at the apply.

## Hands-off devices

DENIS never acts on some devices, whatever you ask: its own address, the gateway, a DNS or directory server (by the type you gave it), and the switches it reads. Each connector also has its own never-block lists (addresses, networks, hardware addresses, VM names). Those stay exactly as they are.

On top of them there is one list for the whole installation, the **hands-off list**, in the section *Hands-off devices* of **Network → Readiness**: devices DENIS never acts on. A device on it is refused by every connector and by every switch port action ("never touch my safety PLC", said once). An entry is a device of the register, an IP address, a MAC address or a network. The same screen also shows, read only, DENIS's built-in rules and the lists of the connectors, so the answer to "is this device protected, and why?" is in one place.

An action on a switch port asks about the devices **behind the port** too. Where the equipment names them (UniFi, Meraki and MikroTik ports, the network adapter of a Proxmox guest or a Hyper-V machine), DENIS refuses the port when one of them is on the hands-off list, is DENIS, the gateway or infrastructure, is on the connector's own never-block list, or is the device you are signed in from. The plan names the devices that are cut off. They are read again right before the write, so a device that was put on the list, or plugged in, after the plan is seen too; a list that cannot be read refuses the port. When the equipment names no device, or more than 100, the plan has a warning you tick, and automation leaves the port to a person. A release is never held back by this.

A device entry follows the device: when two copies of one device are merged (a joined site's copy into the local one) or a split hardware address is folded back, the entry then names the device that remains, as the rule exceptions and watches do. From 4.6.2 the same holds for a zone member and for the subjects, excepted subjects and peers of an allow-list that pick the device (each change with its own history row), and for a rule's trial records and a prepared plan. This is done from the merge record, so it also happens after a restart in between.

The list can only add refusals. Adding an entry needs no password, because it makes DENIS more careful. Removing one needs your password, because it makes blocking possible again; the person who added an entry may take it back without the password in the first ten minutes. Both are audited (`nac.hands_off.add`, `nac.hands_off.remove`). The API is under `/api/network/hands-off` (see the API reference).

## Respond

On a device's panel, in an incident, on the map and on a switch port, **Respond…** opens one dialog. It does not ask you to
choose from a list: it opens with the answer already in it, drawn as three labelled rows that look like select controls.
Under the title one read-only line says which device it is about, its address and where it is.

* **What DENIS does**: the response, for example *Block the device*. The note under it says *Recommended.* or *Chosen by you.*
* **Through**: the equipment and how it does it, for example *UniFi Gateway · blocks the Wi-Fi client by its MAC address*. The
  method is always shown, also when the equipment has only one. The note under it says why: *Recommended: the controller
  shows it connected on Wi-Fi at Office AP, and UniFi Gateway routes its network (checked).* Experimental methods carry the
  *Experimental* mark in the value and in the title.
* **How long**: five presets and **More** (Custom…, Permanent), with the time it ends. For *End its sessions* the row says
  that no duration is needed.

Below the rows, **What this changes** says in one short block what the plan changes, what it covers and its first limit; the
**Details** line opens everything (the exact lines, what it cuts off, limits, side effects). Warnings that need a tick sit
directly under it, before the reason. The common case takes four acts: read the rows, change the duration if you like,
write your reason, type your password and press **Apply**. Nothing changes until then.

![The Respond dialog for a laptop on Wi-Fi: the three rows, what this changes, the reason and the password](img/respond-plan.png)

Changing one row re-derives what depends on it and says so. When you change the response, the equipment stays when it can
do the new response (with its preferred method), otherwise the recommendation for the new response is taken, and the note
under *Through* starts with *Changed to fit this response.* When nothing can do it and nothing is recommended, *Through*
becomes **Choose the equipment** and its list opens.

**What DENIS recommends, and what it never does for you.** The recommended equipment is chosen only from equipment known to
be on the device's path: a firewall or gateway whose *routed networks* hold the device's address (checked or from your
settings), or the switch port DENIS knows for certain. A controller that shows the device as online is not proof of a path.
For a device the controller shows connected on Wi-Fi, the client block of that controller is chosen when its method is
validated (UniFi: validated on a nanoHD behind a Cloud Gateway Ultra); for a wired or unknown client the gateway's own
policy is chosen and the client block needs the lab switch, as before. When two pieces of equipment have the same proof
("Two gateways can stop this device"), when nothing is known to be on the path, or when the device is seen only behind a
shared port, **nothing is chosen**: the *Through* row says **Choose the equipment** and its list opens at once. A firewall not
known to be on the path, a shared or non-access port, a permanent duration and an experimental method can always be chosen
by hand, never for you: each one asks for its own tick, in the words it always had. Automation never acts on a plan with a
warning.

**The lists.** Clicking the value of a row opens a list directly under that row; only one list is open at a time and the rest
of the dialog stays where it is. The list header is short (*Arrows move, Enter picks*) so the close button stays on its line.

* *What DENIS does*: the responses the server offers for this target (block the device, switch off its port, end its
  sessions, quarantine the device, **Block one connection…**), each with the equipment it goes through and a *Recommended*
  mark where it applies.
* *Through*: one entry per piece of equipment. Equipment with one method is one choice with the method under its name;
  equipment with two or more methods is a heading with one choice per method, so choosing a method chooses the equipment
  with it. Each entry says how DENIS knows it is on the device's path (or why it is not). *On this device's path* is open;
  **Other equipment (n)** (names appear when it is opened), **By hand only (n)** (the shared or non-access port the device is
  seen behind, with the count) and **Not available here (n)** are closed lines with counts. With more than ten pieces of
  equipment a filter field appears.

Arrow keys move through the choices of the open list (the ones inside a group too), Enter chooses, Esc closes the list first
and the dialog second. On a narrow screen the labels sit above their values, the list takes the full width and the footer is
stacked in the order Password, Apply, Cancel.

When DENIS refuses, the refusal sits inside **What this changes** with its reason, and the **Reason** and **Password** fields
are switched off: a refusal cannot be overridden, so the way out is above, in the rows (change what DENIS does or the
equipment), or to close the dialog.

![The Respond dialog when DENIS does not know which equipment carries the traffic](img/enforcement-respond-hand.png)

When nothing is possible the dialog shows no rows, only the first step that would change that ("Switch enforcement on",
"Add a firewall connector", "Tell DENIS which networks … routes", "Open the write credential", "Place it on a switch port
by hand…") and every cause under **Not available here**. A device that is **hands-off** says so, with the way to remove it
from the list.

What is not available is folded into **Not available here (n)**, with **one row per cause**, not one per response: a chip that says in words what kind of cause it is, a plain sentence, and a **Fix:** link to the exact control that changes it. The chips:

| Chip | Meaning |
|---|---|
| Hardware | The equipment cannot do it (a switch cannot block one device). Never changes. |
| Version | Not built into this version of DENIS. |
| Setup | You can change it: a paused connector, a missing setting, a switch without a write credential, enforcement switched off. |
| Lab only | A lab switch under *Settings → Response policy* is off. |
| Permission | Your account lacks the permission; another administrator grants it under *Users*. |
| Safety | DENIS refuses on purpose, for example because the device is hands-off. |
| Data | DENIS lacks information, for example it has not seen the device on a switch port. |

**The addresses a device has now (4.2.1).** One rule is used everywhere DENIS asks where a device is now: which
firewall is on its path, which address the Respond dialog and automation act on, and the check that the address and the
hardware address of a target belong together. The newest sighting decides. A device's current IPv4 address is its
newest one; another IPv4 address counts as current only when it was seen within two minutes of it (one interface that
really holds two addresses is seen at both all the time). Every older address is history: a laptop moved from port to
port or from network to network is judged by where it is now. For IPv6 its newest address counts when it was seen
within a day of the device's newest sighting, and every other one seen within 15 minutes of the newest sighting.
Network equipment (a gateway, router, firewall, switch, access point or controller) keeps every address of the last
day, because its interface addresses are seen rarely and at different times. When DENIS knows the device through
several sensors of one site, all of their sightings count as one device; a sensor of another site never adds an address
(two sites can use the same private addresses). An address seen with two hardware addresses belongs to the one seen
with it last; two devices seen with it at the same time are a contradiction, and the plan refuses. The address-conflict
guard (4.7.0: two devices that hold the target's address now, by the inventory alone) uses the same rule: a row seen
with the address before another device took it is history and never a second holder; two devices are holders now
only when both were seen with the address within two minutes of each other for IPv4, fifteen minutes for IPv6. An open
address-conflict alert refuses a block of the address it is about, and a block by hardware address of a device it names; one
about another address of the device does not, and neither does a conflict that was only recorded (4.11.0). A device with a
wired and a Wi-Fi interface has two hardware addresses, so two current addresses: the plan lists the other interface
under what the action does not cover. When you respond to a device, the action takes its newest current
address in a network the firewall routes, otherwise its newest current IPv4 address; the plan shows the address it acts
on. When another device was seen with the newest address up to 15 minutes before this one, or since, DENIS cannot tell whether
this device moved on to it or only answered with it once: it then has no IPv4 address for the device, and takes neither
that address nor an older one (4.11.0). Try again when the device has been seen at an address of its own. An address that
two linked interfaces of one device share is the device's own and no conflict between two devices, and the action is about
the interface that was seen with it last; a method that acts by hardware address covers that interface only. When the
links between interfaces cannot be read, the plan refuses or asks as for two devices. The plan judges the path on every current address of the device, not only on that one: a firewall that routes only
an older one is not on the path, and the plan asks you to tick its warning. While a device uses two IPv4 addresses at
once (seen within two minutes of each other), every firewall that routes only one of them carries that warning, whichever
address was seen last (4.10.1), so automation does not act then. When the device list cannot be read, DENIS
does not fall back to one row: the path is not known.

The refusals for DENIS itself, the gateway and DNS or directory servers (since 4.10.1 a warning when only an open port or
a guessed type says so) still look at every address such a device
ever had. An address it was seen with only more than a day before its own newest sighting, and that another device of
the same site has been seen with since, no longer refuses: the plan carries the warning `protected_earlier` instead,
which a person ticks after checking that the protected device no longer uses it; automation never acts on it. A
link-local IPv6 address (`fe80::`) never loses its protection this way. A gateway's address DENIS found (manual,
confident or likely) always refuses, whoever was seen with it last, when something besides DHCP replies shows it (a
person confirmed it, the capturing host routes through it, it carries internet traffic, or a polled switch routes
there). An address that only DHCP replies name as the router (in the last two weeks) carries the warning
`protected_dhcp_router` instead: a person ticks it after checking that it is not the gateway; automation never acts
on it. When the gateway data cannot be read, the action is refused (4.2.2).

**The connector's own device (4.2.1).** A connector never acts on the device it manages: the address it is set up to
reach, every address its device lists itself over an authenticated connection, every hardware address of the device,
and every address any row of one of those hardware addresses (each sensor's) held within a day of that row's newest
sighting, link-local ones included. Such an address stops being the device's own only when another device of the
connector's site holds it now and was seen with it more than an hour (the largest clock difference DENIS accepts
between sensors) after the connector's device was; anything less refuses. An address the device held only briefly long
ago is not its own.

**Which connector is on the device's path (4.2).** The main groups hold only what DENIS knows acts on the device: a
firewall whose *routed networks* hold one of the device's current addresses, and the switch port DENIS knows for
certain. Where the device is **now** decides: when a
device moved from one firewall's network to another's, the firewall that routes only its older address is listed under
*Other equipment* (an address of the other family loses only when it was last seen an hour or more before). Checks that
must not miss an address the device held lately (an open ARP conflict, a protected network the device was in earlier)
keep their longer look-back. Everything else is still listed, never hidden, each on its own line with its reason, and is
never recommended or used by automation; the plan asks you to tick its warning:

* **Another gateway routes the device** ("192.168.12.10 is routed by Palo Alto PA-220, not by FortiGate 40F").
* **Does not list this device's network / has no network set**: DENIS cannot tell, because the firewall has no routed
  networks that hold the address, or none at all.
* **Does not know this device**: the connector acts at the device itself (a hypervisor, a cloud group, NSX, Meraki,
  RADIUS) and DENIS has nothing that says the device is one of its own.

Each is an entry under **Other equipment**, with that reason; choosing one is a choice by hand.

UniFi (the gateway's zone-based firewall policy and the client block), SonicWall and WatchGuard count as firewalls
on the path, with routed networks of their own, like FortiGate or Palo Alto: set them on the connector, or they stay
under *Other equipment*. **Switch off port** and **Move the port to the quarantine VLAN** for a device go only
through the switch DENIS knows the device is plugged into: a router's, a controller's or a hypervisor's own port
action never acts on another vendor's switch, and the capabilities list marks it *not the switch of this device*.

**Location.** The dialog says where the device is plugged in (in the line under the title and in the list of equipment), how DENIS knows (*announced by the device*
over LLDP, or *learned from the switch*'s forwarding table) and how old the reading is ("switch read 3 minutes ago"). An
LLDP announcement on a port where the same switch's forwarding table no longer learns the device, while it learns it on
another port, is where the device was, not where it is: the forwarding table wins. A placement on another port in the
last two reads makes the location uncertain until the reads agree, so no port action is proposed meanwhile. From 4.6.2 a port action also needs the device to be the only one the switch placed on that port in the last 7
days (its placement history): a quiet access point or a small unmanaged switch shows one talking client for a few
reads at night, and switching the port off would take everything behind it off too. Such a port is *shared*, with the
sentence "The switch also placed n other devices on … in the last 7 days", and no port action is proposed; a phone
that announces itself on the port does not count, and a device the switch placed *behind* the port (in the day the
port looked like a desk switch or a busy port) does. The device's own history on that port must reach back 7 days: on a
switch added lately or a port read for the first time the port history is shorter than 7 days, the dialog says so, and
no port action is proposed until it is not. When the history cannot be read, no port action is proposed either.
Tested against the stand-in switch data of the tests; not checked on real equipment.

**Slow methods.** A method that needs a commit on the firewall (PAN-OS: the deny rule of *Block a connection*, the static block
and quarantine groups) says so on its row and in the plan dialog: the commit takes minutes on a PA-220. For fast
containment use *Block device* with the dynamic address group, which needs no commit and acts in seconds. With less than 10
minutes chosen for such a method the plan says that the time is short (4.11.0): a commit can take 3 minutes, and as long again
to release.

A device that is **hands-off** gets nothing but that statement. Every refusal and warning the plan shows carries the same chip and **Fix:** link as the *Not available here* rows.

## Switches that cannot say where a device is

A switch that gives no forwarding table (the D-Link DGS-1100-08V2 is one) cannot tell DENIS which port a device is on, so port actions on it are refused. An administrator can place a device on a port by hand (**Experimental**, see the [D-Link quick setup](nac/snmp.md#quick-setup-d-link-dgs-1100) and the switches guide): the refusal then becomes a warning to tick, only switching the port off is possible, and the placement ends after 30 days or when the port's link changes.

## The plan dialog

Every action starts as a plan. The dialog shows what DENIS would do in three rows, lets you choose the connector and the
duration, lists what it would cut off, shows every refusal and warning, and asks for your reason and your password.
Nothing changes on a device until you press Apply.

**What this covers.** The plan says exactly what the action reaches. An action on an address (block a device on a
firewall, a quarantine address list, ending sessions by address) covers **that one address**, IPv4 or IPv6 as named:
the device's other addresses (a second interface, its IPv6 address next to the IPv4 one, an address in another
network) are not covered, and the plan lists the ones DENIS saw in the last seven days with how long ago, so you can
act on them separately; an address that another device, DENIS itself or the gateway has now is left out. For a device of
several interfaces (4.11.0) an action that names the device acts on the interface that is up: when its own row was last seen
more than 15 minutes before another interface of it, the plan names the hardware address, address and switch port of that
interface. An automatic action does not change over: it waits for a person. A connector that acts on the hardware address says that it covers the device by that address.
A flow block names its protocol and port, or says that it covers any protocol and any port when the flow names none,
and whether the reverse direction is covered. The same sentences are kept with the action (*Active responses* and the
action's details), in the audit log and in the notification.

In the dialog the plan is one short block, **What this changes** (what it does, what it covers, its first limit), with **Details** under it: the exact lines, what it covers and does not cover, what it cuts off, every limit, whether it survives a restart, how it is rolled back, notes, and whether the method was tested on real equipment or in the vendor's sandbox. Warnings follow, only when there are any, with the boxes only a person may tick first. With **one** warning its tick is the confirmation; with two or more, one more line, *I have read these n warnings*, follows them. The **reason** is mandatory (5 to 200 characters, in your own words, because it goes to the audit log; it grows to four lines and is never clipped) and starts empty. The footer is one row: *Nothing changes until you apply*, how many of the hourly limit are used, *Check again*, your password, **Cancel** and **Apply** (on a phone the footer stacks with **Apply** first). **Block a connection…** keeps its fields (the recorded connection, protocol, port, both directions) in a compact row, each with a chip that says where the value came from.


## Active responses

*Network → Response* lists what is in force, a failed removal first. Each row has **Release** (no password), **Extend**
(password; not for *End sessions*, which leaves nothing that lasts, nor for a record from before 4.1) and, when DENIS
could not confirm a change, **Check now**. A device's window shows the same for that device
(since 4.11.0 a blocked connection of the device too), and *Show on the Response page* leads to the row here. Since 4.11.0 the
device list marks each such device with *Active response*, for those who may see the actions; the mark leads here too. An *End
sessions* that DENIS could not confirm stays in the list for ten minutes, without an end time and without Release: it
happens once and leaves nothing in force.

The time limit of an action counts from the moment the change is in force, not from the click: while an action is starting
(a commit or a deployment can take minutes) the list shows no countdown. If DENIS stops waiting before the equipment has
answered, the action is *not confirmed* and its time counts from then.

**Extend** offers two ways, and shows the new end as a clock time before you give your password:

* **Add this to the remaining time** (the default): with 4 minutes left, adding 15 minutes makes it end in 19 minutes.
* **End this long from now**: the action ends 15 minutes from now. This can never make it end earlier than planned;
  DENIS says so and refuses.

Choose *Permanent* to keep it until someone releases it (tick the box). The audit log records which way was used and the
old and the new end time. The time left is kept in whole minutes (rounded up), so an action lost on the device can be
put back with it, and when two people extend the same action at the same moment only the first is written: the second
is told the action moved on and can try again on the new end.

**Check now only reads** (4.6.0). A check of an action, the hourly check's read-back and the plan never change the device.
Where DENIS puts a missing part of its own change back by itself (the MikroTik name chain, a lost Palo Alto tag), that is
a step of its own of the hourly check, recorded with the action and audited, and it waits for enforcement to be on and for
an update to be confirmed. It is a new write of the action, so it also follows what a new block follows (4.6.2): while the
connector is paused, or the lab switches the action needs are off, nothing is put back; the action records why
(`repair_held` in its verification) and the drift notice says that DENIS did not change it. A release still works.

**Extend asks the guards again (4.10.1).** An extend is refused (`409 not_extendable`) while the connector is paused, and when the
device has meanwhile become one DENIS never blocks (hands-off, the gateway, DENIS itself). A release still works.

**Extend reads the device first.** Before the end is moved, DENIS reads the block back from the equipment (except where the
connector renews the end on the device itself, as Palo Alto does for a timed tag). In force, or changed but still there: the
extend goes on. Not on the device any more (removed by hand, say), or set up but not in force yet: the extend is refused, the
end stays, and the answer says so (`409`, code `block_not_on_device` for a block that is gone, with the target, action and
equipment under `respond`). No answer from the device: refused as not confirmed (`extend_unconfirmed`), the end stays.

**An extend is written down first (4.5.2).** Before the device is asked, DENIS records the intent (the new end, who asked, which
process) as an open `extend_intent` step of the action, in the same transaction that checks the action's state and end; only one extend of an
action can be open, so device writes for one action never interleave (`409 extend_in_progress`). When the device side is done, one transaction closes the
intent and moves the end, only if the intent is still open and the action still has the end the request was computed from. The ledger end therefore
never passes the device's: if the device took the new end but the ledger could not be written, or the process stopped in between, the answer is
"uncertain", the end stays, and the intent is closed without sending the extend again. Since 4.6.2 an extend whose call to the device has
returned always closes its intent before it answers: settled by reading the device, or, when the device does not answer or the end cannot be
saved, closed keeping the earlier end. So a release or the end of the block is never held back by an extend that has finished. Only an intent
left by a stopped process (or a device call that never returns) stays open, and is closed by *reading* the device (the next extend after a wait,
or the reconcile job). A firewall that shows no remaining time can only be asked whether the block is there; DENIS keeps the earlier end and
releases then.

**An extend and a release never both write (4.5.2, third review).** The release's claim on the action is one compare-and-set in the database that
is refused while an extend of the action is open (`extend_open`: "Another extend of this action is still running ..."), so a release cannot start
between the record of an extend and its close. The extend's last check before the request (state and end of the action, and that its own entry is
still open) is made immediately before the device is asked; a release that began first, or an entry that a settle closed because its process was
judged gone, stops the extend before anything is sent. An open entry whose process is gone is closed by reading the device (a block gone or still
there; the earlier end stays) and the release goes on. The result of a release is recorded only by the claim that sent it (the claim carries a
generation in the action's verification): a takeover that replaced the claim while the device was being asked is not overwritten. What the database
cannot decide is the time between the last check and the connector's own request, and an effect of an already sent request that a device applies
late: for those the ledger keeps the earlier end and says so ("DENIS keeps the earlier end"), never claiming a later one it has not confirmed.

**The native extend asks its own operation again after every wait (4.5.3, fourth review).** The permit for an extend that renews the end on the
device itself (Palo Alto's timed registration) carries the extend's journal entry and the action's claim generation as they were when the
database check was made. After the process lock and the read of the registered tags (either can take as long as the firewall needs) and right
before the one request, the connector asks the database again: the entry must still be the open extend of the action and the claim generation
the same. A settled or replaced entry, or a release that claimed the action, sends nothing. A request that had already left cannot be withdrawn:
the result then says the firewall took the new timeout while the action moved on, the ledger keeps the earlier end and DENIS releases the
address at it (the firewall may hold it longer until then).

**"Nothing was sent" is proved, not assumed (4.5.3, fourth review).** The transport of a connector that asks the lease at the last moment
(ASA, FMC, FDM, Check Point, UniFi, FortiGate, since 4.5.3 Palo Alto, and since 4.6.0 MikroTik and RADIUS CoA) distinguishes: the gate refused before the first
request of the write path (typed `NotSent`: "DENIS sent nothing to the device, so nothing was changed"), a request the device answered with a
refusal (nothing changed, so a lease lost at its retry is still "not sent"), a connection that failed before the request was transmitted (DNS,
connect, TLS handshake or policy: also "not sent", seen by a probe around the HTTP agent's transport, `nac_kit::wire`), and everything else, which
stays "unknown" and is read back (a request whose first byte left, an earlier request that may be in place, a transport without a probe). The
earlier possible effect is its own flag, so a refused retry never hides an earlier request that may have been applied. A save the ASA did not take
(`write memory`) leaves the change in the running configuration; the result now says so in words, not only as a skipped step.

**The gate between the steps of a change (4.6.2).** Every connector takes a ticket per request since 4.6.2 (the nine above since 4.6.0, the
other thirteen in 4.6.2). The ticket of a request that applies or extends asks three things right before the request leaves: the lease,
the kill switch, and the update hold. So the kill switch switched off, an update that begins to hold changes, or a lease that is lost in the
middle of a change with several steps stops it before its next step. Nothing more is sent; what the earlier steps did stays on the device,
DENIS reads the device back, and the action is "not confirmed" (or "partial" when a step that should have been undone is still in force),
never "in force" and never "released", also when the device reads the whole change back (a step left out that was only best
effort, such as ending the open connections, included). The answer says why ("Enforcement was switched off while this action was under way, so DENIS
stopped before the next step"). A release, an expiry, the removal of an orphan and the undo of a failed step are never stopped by the
kill switch, the hourly limit or the lab switches (a release is always possible); they stop only when the lease is lost, because a node
that is not the leader must not write. On an SNMP switch the bounce of a quarantine (the port switched off and on again) asks for its
"off" like an apply, and for its "on" like a release: the kill switch set between the two never leaves the port off. Documented and
checked by tests against simulated devices (the enforcement fixture's scenario 4 and each connector's stand-in device); not yet run on
real equipment.

What each connector counts as one request, per connector (documented from the code, 4.6.2):

| Connector | A request that takes a ticket | What happens when the gate stops it between steps |
|---|---|---|
| ASA, Check Point, FMC, FDM, FortiGate, MikroTik, Palo Alto, RADIUS CoA, UniFi | every request that changes something, and each repeat | read back; not confirmed |
| SNMP switches | every SET (the port, the VLAN, both halves of a bounce) | the "on" of a bounce is never stopped by the kill switch |
| OPNsense, NSX-T | every request that changes something, and each repeat after a rate limit | read back; not confirmed |
| Cisco Catalyst 9800 (WLC), Meraki, TP-Link Omada, WatchGuard | the one write of an action, and each repeat (a rate limit, a new sign-in) | nothing was sent |
| SonicWall | the address object, the group, the commit | the edits not yet committed are discarded (the discard is never stopped by the kill switch) |
| AWS | every call that is not a read or a dry run (the group swap, the marks) | read back; an interface swapped without its marks is still released from the record |
| Azure, Proxmox | every `PUT`, `POST` and `DELETE` | read back; not confirmed |
| Hyper-V | the start of every script that changes something | read back; not confirmed |
| Juniper SRX | the edit, the commit, the confirming commit, each clear of sessions | before the commit: the edit is discarded; before the confirmation: the SRX takes the change back by itself when its confirmation time runs out, and it is never counted as in force |

The device hold of SonicWall, OPNsense and NSX-T asks the lease and, for an apply, the kill switch again once it holds the device.

**The old SNMP routes take a ticket per SET too (4.7.0).** Switching a port on again from a row written before 4.2 (the port restore), the
switch write test, "Test quarantine VLAN write" and the experimental generic write test asked the gate once, when they began. Since 4.7.0
each of their SETs takes a ticket of its own right before it leaves, as the switch connector's SETs do. A write test's ticket asks the
lease, the kill switch and the update hold: the kill switch set, an update that begins to hold changes, or a lost lease after the test
began stops it before its next SET, nothing more is written, and the answer says so (the VLAN write of "Test quarantine VLAN write" is then
"skipped"; the generic write test says "skipped" for the step it did not write and closes that step's record). The SET that puts back
what a write test changed a moment before (the "on" of the generic test's bounce, the VLAN put back) and the port restore ask the lease
only: the kill switch never stops them (a release is always possible). A node that lost the lease sends nothing and leaves the record as
it was. Documented and checked by tests against a simulated switch on loopback; not yet run on real equipment.

Since 4.6.0 the nine connectors that ask the lease at the last moment cannot send a change any other way (since 4.6.2 every connector): a request that changes something needs a ticket that only the
gate's permit for that action hands out, and a request that comes without one is refused before anything is sent (documented; checked by
source scans and by tests against simulated devices, not on real equipment). Two writes were found this way and now go through the gate:
the Palo Alto hourly check ended the open sessions of an unconfirmed tag block without asking the update holds, the lease or the kill
switch (it now asks all three; while one refuses, the sessions are not ended and the row is confirmed as before 4.6.0, because the
firewall enforces the block), and MikroTik now asks the lease before every request instead of only between steps.

**When an action ends (4.7.0).** An action is due 30 seconds after the end it shows (late, never early: the margin
covers a failover to a node whose clock runs ahead). The expiry job no longer looks every 10 seconds. It reads the
earliest due time from the database when DENIS starts, after each of its passes, and whenever this DENIS writes an
action that gets an end, an earlier end, a new state or a new retry time; it then sleeps until that moment, but a pass never starts
sooner than 10 seconds after the one before it (20 seconds after a start), so an action ends within 10 seconds of being
due, at most 30. As a backup
it runs a full pass at least every 30 seconds, so an end written by another node or a lost wake-up is also handled at
most 30 seconds after the action is due. A removal that failed or was refused is tried again by its own schedule (a
minute, five minutes, a quarter of an hour, then hourly); an action a pass could not take (an extend that is still open)
is offered again 10 seconds later. The first pass after a start waits 20 seconds, as before. Documented and checked by
tests with a test clock (`nac_jobs_tests`); not measured on real equipment.

**One slow device does not hold up the others (4.10.1).** The expiry job releases on up to four devices at the same time; the releases on
one device stay one after the other. While it waits for a slow device (a deployment on a Cisco firewall takes minutes) it reads the ledger
again every 10 seconds and releases what has become due on the other devices. The hourly check leaves a device that told nothing for a
minute until its next pass and goes on with the others. After a restart of a Palo Alto firewall that lost its tags, DENIS first marks
every affected block as not confirmed and then registers the tags again, for at most two minutes in one pass; the next pass goes on.
Limits: more than four devices that do not answer at the same time still make the others wait, and several releases on one Cisco FTD are
deployed one after the other.

**The jobs walk the whole set across ticks (4.5.3, fourth review).** A pass of the expiry job reads at most 40 pages of 50 rows. A pass that stops
there keeps its place (`nac.expiry_cursor`, a store setting, so it survives a restart and a failover); the next pass continues behind it, and when it
reaches the end of the set it goes on from the start up to the place it began and clears the place. Rows that stay due after their attempt (an open
extend, a record this version does not understand) therefore cannot keep the rows behind them from ever being offered: every due row is offered
within (rows / 2,000) + 1 passes. `more` in the pass summary means exactly "the whole set was not covered". The backfill of missing ends
(`nac.backfill_cursor`), the settling of open extends (`nac.settle_cursor`) and the start sweep of the reconcile job (`nac.sweep_cursor`, under the
process start's id) keep their places the same way. Whether a rolling-back action is due depends on who claimed it; that is read from the row's JSON
by the one function every other part of DENIS uses (a top-level string `claimed_by`), in Rust, after a bounded SQL pre-filter, so SQLite and
PostgreSQL cannot differ on a legacy spelling, and the clock thresholds are computed in Rust (an extreme clock no longer overflows PostgreSQL's
`bigint`). The hourly walk of the reconcile job still relies on each row's own `last_checked_at` for its progress (a row whose check cannot be saved
comes back at the front of the next hour's walk), and reads at most 100,000 rows per pass.

**Recovery details (4.5.2).** A result the database refuses is never reported as the success it did not confirm: an apply answers `unconfirmed`
(code `not_recorded`) and the row stays `pending` with its end until the reconcile job reads the device; a removal answers `rollback_failed` (code
`not_recorded`) and stays `rolling_back` until the next try. A temporary action that an older version left active with a duration but no end gets
the end it was meant to have (effect time plus duration; when that is long past, one hour from now so it can still be extended), once, audited
`nac.end_backfilled`. The expiry job's query applies the same wait as its takeover rule (10 minutes for a rollback another process start left, 45 for
this one) before its limit, so rollbacks that are not due cannot hide ones that are. The reconcile job reads at most 200 devices per pass, rows in
doubt first, then the ones read longest ago; the first pass after a start carries on over the next five-minute ticks until it has read every row. When the
block is gone the console asks *Block again…*: on yes the normal **Respond** dialog opens for the same target, action and
equipment with the duration you chose for the extend (else the original one), so the plan, warnings, confirmations, password,
kill switch, caps and lab switches apply as for any new block; on *Cancel* nothing changes. DENIS never makes the new block by
itself. The old action stays as it is until the next read-back closes it as changed outside DENIS, or you release it.

When a plan in the dialog expires and is made again, a warning you ticked stays ticked only when it says the same words
again; *I have read the warnings* is asked again whenever the warnings changed.

![The list of active responses](img/enforcement-active.png)

### Actions with no end time (4.7.0)

Two kinds of action were made through a route DENIS no longer uses, and both have no end time, and one has no action type either (a port row of the first port control with an action type but no target key is closed the same way): they stay
in force until a person releases them, and DENIS never releases one on its own (a waiting time does not apply to them). Health
shows **one** note for both (code `nac_no_end`), "N actions made by DENIS through a route it no longer uses have no end time",
with the total and the count per kind of connector; `GET /api/nac` carries the counts as `without_end`, over the sites the reader may see (the note counts every site)
(`snmp_port`, `old_block`). The note goes away when the last such action is released or closed. Port actions are released from the
list under *Network, Response, Currently blocked by DENIS*; blocks of the old Block request are released on the device by hand
(since 4.9.0, see below). Both can be closed with *Resolved by hand…* when DENIS cannot release them (the password, a reason, and the tick where DENIS cannot read the device; the same request,
`POST /api/nac/actions/{id}/resolved-by-hand`).

**Blocks of the old Block request at the update to 4.9.0.** At every start, DENIS 4.9.0 looks at each database (SQLite and
PostgreSQL, every tenant) for blocks of a connector's own Block request (up to 4.6) that are still in force. It never
touches a device for this, never closes a record and never deletes one:

* **UniFi client blocks** are turned into ordinary actions of the Respond menu (*Block device*, method `block_sta`, no end
  time), when the record names the controller and the site the connector points at now. Their *Release* then goes through
  the same path as every other action: the same `unblock-sta` on the controller as before, and the controller read back
  before the record says *restored*. The record keeps its number and its old details and gains the controller and site
  (as every new action records them), so a release after the connector is pointed at another controller or site is
  refused (*Removal failed*) and never sent there; the audit log has one `nac.unifi.legacy_converted` entry per record. A
  record that names another controller or site, or does not say which, is not turned into an action: it is marked *needs
  attention* (`nac_old_row_other_destination`, below). A record turned into an action by a 4.9.0 build before this check
  is given the controller and site its own details name (`nac.unifi.legacy_destination` in the audit log).
* **Every other record** is marked *needs attention*, and Health names each one with the record number, what it blocks, the
  connector and the manual step: release the block on the device yourself (the entry's name or comment begins with `DENIS`;
  see the connector's page), then close the record with *Resolved by hand*. The code says why: `nac_old_row_manual_release`
  for a record of any other kind (FortiGate, PAN-OS, SonicWall, OPNsense, Check Point, Juniper, NSX, MikroTik, WatchGuard,
  Meraki, AWS, Azure, Hyper-V, Proxmox, RADIUS CoA), and for a UniFi record whose client another action in force already
  holds or whose address is not a hardware address; `nac_old_row_other_destination` for a UniFi record that names another
  controller or site than the connector does now, or does not say which (remove the block on the controller and site where
  it was made); `nac_old_row_connector_gone` when its connector was removed or is of a kind this version does not know;
  `nac_old_row_no_target` when the record does not say what was blocked. Since 4.9.0
  DENIS no longer releases such a block itself: the release of the old Block request was removed (decision of 2026-12-15,
  ADR 0023), because no installation had one open and the action path would release several kinds wrongly.

When a database has no such record left, DENIS records it once (settings key `nac.legacy_rows.none_left`). Going back to
4.8 after the update is safe: 4.8 reads a converted UniFi record as an action and releases it with the same controller call (read in the code, not tried on a controller).

**Port actions made before 4.2.** The first port control (4.0 and 4.1) switched switch ports off. *Enable* (or *Release*)
switches the port on again and reads it back. Where DENIS cannot do that (see *A switch port switched off by the first port
control* above), *Resolved by hand* reads the port first: still off, nothing is closed (`still_present`); on, the record is
closed as checked; unreadable, only your tick closes it. Nothing is written to the switch. While another action holds the
switch (for example the *Enable* of the same record is running) nothing is closed, ticked or not: the answer is `switch_busy`;
try again in a moment. The record of the close (its entry in the state log, and the audit entry) says whether DENIS read the
port (`device_checked: true`) or the close was on your word (`device_checked: false`).

*Known limit (best guess from the code, not tried on a switch).* A record written by 4.0.x holds no address of the switch, only
its id, so DENIS cannot tell that the id now names another device. If a switch entry kept its id but was given another
device, and a port with the same name at the same index there is switched on, *Resolved by hand* closes the old record as
checked (`device_checked: true`), and *Enable* would switch that port on. Records from 4.1.0 on hold the address and are
refused in that case (`switch_changed`, `cannot_tell`). The 4.0.x code is frozen and unchanged; if you replaced a switch under
the same id, look at the record's switch and port before you close it.

**Blocks made through the old Block request.** Up to 4.6 a block could also be made through the connector's own *Block…*
request (retired in 4.7.0). The list marks each of them "Old Block request" (`legacy: true` in
`GET /api/nac/connectors/blocked` and in `GET /api/nac/actions`). Since 4.9.0 DENIS does not release them (UniFi client
blocks excepted, which the start-up check turns into ordinary actions): *Release* on such a record answers `409` with
`code: legacy_row` and the sentence that the record needs a manual release, and nothing is sent to any device.
`POST /api/nac/connectors/{id}/plan` and `/apply` with `action: unblock` answer `410` with `code: retired`, as a block has since
4.7.0. Release the block on the device yourself, then close the record with *Resolved by hand…*: a reason, your password and
the tick that says you removed it. DENIS sends nothing and checks nothing; it closes the record as *Changed outside DENIS*, not
as released, and audits it (`nac.<kind>.closed_by_hand`).

### The states of an action

Every action has one state. Scripts read it as `state` in `GET /api/nac/actions` (the words below are in `state_info`
next to it). `disabled` is the historical name of "in force and confirmed". *Active* states may still be in effect on a
device, and a target has only one active action at a time; the others are history. The *May do* column is what the
buttons and the API accept in that state, and *Moves to* is every change the code makes from it. The table is written
from the code (`src/nac_state.rs`) and a test fails when it differs. Since 4.6.0 DENIS checks every change of
state against this table: a change it does not list is still recorded in this release, and is marked in the action's
state history (`unlisted_move`, reason `unlisted`) and in the log, so that it can be found; Health counts those of the last
30 days; DENIS's own tests fail on it.

<!-- states:begin -->

| State (`state`) | Words | Active | Colour | Outcome word | May do | Moves to |
|---|---|---|---|---|---|---|
| `pending` | Starting | yes | warn | `pending` | none | `disabled`, `unconfirmed`, `partial`, `failed`, `completed` |
| `disabled` | In force | yes | neutral | `enforced` | `check`, `release`, `extend`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `unconfirmed` | Not confirmed | yes | warn | `unconfirmed` | `check`, `release`, `extend`, `resolve_by_hand` | `disabled`, `partial`, `rolling_back`, `restored`, `restored_elsewhere`, `failed`, `completed` |
| `partial` | Partly done | yes | warn | `partial` | `check`, `release`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `rolling_back` | Being removed | yes | warn | `rolling_back` | none | `disabled`, `unconfirmed`, `partial`, `rolling_back`, `rollback_failed`, `restored`, `completed` |
| `rollback_failed` | Removal failed | yes | bad | `rollback_failed` | `release`, `retry`, `resolve_by_hand` | `rolling_back`, `restored`, `restored_elsewhere` |
| `restored` | Released | no (history) | ok | `restored` | none | none |
| `restored_elsewhere` | Changed outside DENIS | no (history) | neutral | `restored` | none | none |
| `failed` | Failed | no (history) | bad | `failed` | none | `unconfirmed` |
| `completed` | Done | no (history) | ok | `completed` | none | none |

<!-- states:end -->

The action's detail window reads in plain words: the timeline says "Starting → In force" and each step on the device says
*Done*, *Refused by the device*, *Not needed* or *No clear answer*. Hover over a word to see the raw value support may ask
for. A removal that finds the thing already gone (a Wi-Fi client that left before its row was deleted) counts as *Not needed*,
not as a refusal.

On SQLite every write of the action record (the intent written before the device is changed, each step, each change of
state, a plan taken) is synced to disk before DENIS answers or goes on (4.6.0): a power cut does not take back an action
DENIS already acted on. The rest of the database (devices, traffic, metrics) is synced less often, as before, so a power
cut can lose its last moments. PostgreSQL syncs every commit by its own settings.

## Rule actions

**New in 4.2.** "Prepare a response for me to approve" does nothing by itself. "Respond automatically" is
**Experimental**: it was tested against simulated connectors only, not on real equipment. The API is in
[API: rule actions](api.md#rule-actions).

Every rule of your own (an IT rule or an OT rule on the Rules page) and every zone policy and allow-list has one
setting, **When this rule matches**, with three choices. It appears once the rule is saved.

* **Only notify me** (the default). You get an alert. DENIS changes nothing on your network.
* **Prepare a response for me to approve.** DENIS gets a block ready; nothing happens until you approve it with your
  password.
* **Respond automatically** (*Experimental*). DENIS blocks by itself, for a limited time, and tells you; you can undo
  it.

Under the choice, **What this would do** shows how often the rule would have matched in the last 7 days, on which
devices, what would have happened to each one and through which connector, and about how many responses a day would
wait for you. For a saved rule it counts the rule's own alerts; for an IT or OT rule you are editing it is an estimate
from what DENIS has learned (the same numbers as the rule's own dry run). A device DENIS never prepares a response for
is listed as *Never*, with the reason: industrial devices (except the sender an OT rule names), DENIS itself, the
gateway, network equipment and servers, and the hands-off list. A rule that would prepare more than 20 responses a day
asks you to tick a box first.

**Which rule can do what.**

| Rule | Acts on | Prepare for approval | Automatic |
|---|---|---|---|
| Zone policy (deny) | the device that broke it | block the device, quarantine | block the device, quarantine |
| Allow-list | the device that broke it | block the device, quarantine | block the device, quarantine |
| IT rule | the device, or only its connection to that address and port | block the connection (default), block the device, quarantine | block the connection, block the device |
| OT rule | the **sender** of the command, never the target (the PLC) | block the sender's connection to the target (default), quarantine the sender | never |

Built-in rules stay "only notify" in 4.2.

**After an upgrade.** A policy that offered to block devices (the 4.1 setting) is set to "prepare", through the best
connector on the device's path. A policy marked for automatic enforcement in 4.1 stays automatic and live: an upgrade
does not undo a deliberate mark.

### Waiting for your approval

A rule set to "prepare" turns a match into a response that waits for you: in **Network → Response** (first section),
on the Alerts page, in the device's panel and behind the bell ("Laptop-17 broke 'Cameras: no internet'. A response is
ready for your approval."). A zone policy or an allow-list prepares one after 3 separate minutes within 10 minutes; an
IT or OT rule on its first match. Each row says which rule matched, how often and when last, and what is ready: the
response, how long (1 hour unless the rule says otherwise) and through which connector, with the reason DENIS chose it:

1. a firewall on the device's path (*verified*: it routes the device's network and is its gateway), the most specific
   network first. The address a controller reports for the device (UniFi, Meraki, Omada and the others that read clients) counts
   as where the device is now, so a device that moved behind a router DENIS cannot see is still placed; the card says how
   and where the controller sees it;
2. a connector that *controls this device directly* (a controller or a hypervisor), only when it lists the device as one
   of its own clients right now: DENIS reads the clients of the connectors that offer it (switch on *Read the clients*), matches
   them by hardware address and trusts a read that is not stale and a client that is online and was seen by the controller
   within three read intervals. A connector not bound to a site counts only when the hardware address belongs to devices of
   one site: a device known at two sites is listed by a connector bound to the right site only. The card says how the controller sees it (on Wi-Fi at an access point, or wired behind a switch). That is evidence, not proof that the traffic stops: the result of the action is the controller's own read-back. A connector that does not
   list the device is never chosen for you; you can still choose it when you review the response, with its warning;
3. a firewall *set up to route this network (not checked)*;
4. for a quarantine, *the switch port the device is on*, only when DENIS knows that port for certain and nothing else
   is behind it.

When DENIS cannot tell which firewall is in the device's path, the response is still prepared and you choose the
firewall when you review it; the plan dialog then asks you to tick the path warning. A connector chosen in the rule is
used when it can act, and the row says so when it cannot.

* **Review...** opens the normal plan dialog, filled in. Your own reason, every warning tick and your password stay
  mandatory: one click opens a ready dialog, it never blocks by itself.
* **Not now** hides it for 4 hours, 1 day or 3 days. It comes back only if the rule matches again after that. A rule
  set to respond automatically does not act on it meanwhile either.
* **Reject**: *This is normal for this device* or *The rule is wrong here*. No new response for this device and rule
  until the rule changes; the second offers to add an exception.

One device and rule have at most one waiting response. A rule has at most 20 waiting at once and 10 new ones an hour;
beyond that the list says the rule may be too broad and offers **Switch the rule to notify only**. No response is
prepared for a device on the hands-off list, for the device of a connector or switch, or while DENIS has an action on
the device and for an hour after it ended. DENIS checks a waiting response again every 5 minutes: it closes when the
rule is switched off, deleted or set to only notify, when the device becomes hands-off, or when the device is blocked
already. A response that is not approved expires 3 days after it was prepared, even while the device keeps matching; the
next match prepares a fresh one. Each prepared response raises its own notice, naming its device and opening that
response, and at most 6 of them an hour reach your notification channels. Nothing is approved from a notification, a link
or a phone: links only open the console.

### Responding automatically

**Experimental.** The automatic choice stays greyed out, with one line per reason and a **Fix:** link, until all of
this is true: enforcement is on, both lab switches are on, automation by rules is on (see [Automation](#automation)),
your account may use the response, one fixed connector and method is chosen (never "best on the path"), and the rule
kind allows it.

* **A trial first.** Choosing it needs your password and starts a trial of at least 7 days. During the trial DENIS
  keeps preparing responses for your approval and runs the whole automatic decision without applying it: it writes
  down what it would have done (or why it would not have acted). **Trial records...** under the choice lists them;
  judge each one *Right*, *Should not have acted* or *Wrong device*. Approving the matching response counts as right,
  rejecting it as wrong (one approval or rejection judges one record, and an approval counts as right only when you
  applied what the rule would have done: the same response, connector and device). A response that keeps matching is
  one record a day. It can act by itself only after the trial, when it would have acted at least 3 times (a device's
  records of one day count once), at least 90 % of what you judged agrees, and you marked no "wrong device" in the last
  7 days. Switching it on for real
  (in the same list) needs your password and the typed phrase **AUTOMATIC ENFORCEMENT**. The list stays readable for
  90 days after, to compare.
* **Two matches.** An IT rule acts by itself only after 2 matches at least 10 minutes apart. A connection block also
  needs the administrator who switched automation on to hold the permission to block connections.
* **Only what the device opened itself.** A connection with an outside address is recorded under the local device,
  whoever opened it. A zone policy, an IT rule and Autopilot on a block suggestion therefore act by themselves only when
  DENIS saw the TCP handshakes and the device opened enough of the connections behind the response: as many as make a
  block suggestion (3 by default) for a zone policy, 2 matches at least 10 minutes apart for an IT rule. When the other
  side opened them, when DENIS did not see the start (a connection that has been open for long, an older agent), or for
  UDP and other protocols without a handshake, the response stays prepared and waits for you (code
  `opener_not_confirmed`).
* **Connections of an IT rule.** DENIS's flow records keep no direction (the port is the smaller of the two), so a
  connection block an IT rule prepares says the direction is DENIS's guess. The plan warns about it, so such a block
  always waits for you; block the device instead if it should happen by itself. A connection to an IPv6 address is
  blocked from the device's IPv6 address.
* **Limits.** At most 1 or 2 automatic responses per rule per hour (default 1), within the limits of
  [What DENIS does by itself](#what-denis-does-by-itself-and-what-it-never-does). Never longer than 7 days. Never when
  the plan has a warning: then the response waits for you, and the row says why DENIS did not act.
* **Every edit of the rule** or of any zone (every kind of rule can name zones) turns "automatic" back to "prepare",
  with a notice that says why. So does its connector going away. A rule edited in the last 24 hours does not act by
  itself.
* **Releasing what it did** can also pause the rule: *Also pause...* in the release dialog sends it back to "prepare"
  (the same response), without a password.
* **Turning automation off** pauses every automatic rule: they prepare responses for approval instead.
* **From an MSP console**, "prepare" is a Configure change; "automatic" and switching it on for real are Enforce
  changes. An automatic response a technician chose, or switched on for real, goes back to "prepare" when the MSP
  link ends.

Every change of the setting is in the audit log with the old and the new value (`policies.response`, by `denis` for
the automatic changes), and so are `policies.response.live`, `nac.prompt.dismissed`, `nac.prompt.reviewed`,
`nac.rule_trial.would` and `nac.rule_trial.judged`. The action itself is `nac.<connector>.<action>`, by you (approved)
or by `rule:<policy id>` (automatic), as for every other action.

**A threat list set to block by itself** goes through the same trial since 4.7.0 (at least 7 days, at least 3 "would have
blocked" records, 90 % of the judged ones right, no "wrong device" in the last 7 days, then the password and
**AUTOMATIC ENFORCEMENT**), with two differences: you judge its records in the list's own trial dialog (approving or
rejecting a prepared block does not judge one), and once live it blocks only what it matched after going live. A list
that blocked by itself before 4.7.0 keeps doing so from the start, without a trial (switched on or off at the upgrade). See
[Threat lists](threat-lists.md#the-trial-of-a-list-that-blocks-by-itself).

![A response waiting for approval on the Alerts page](img/enforcement-prompts.png)

## Not available yet

* **Rule actions** for the built-in rules, approval from a phone, and a line on the alert itself saying a response is
  prepared.

* **Enforcement from an MSP console** on a customer's local master is not built for actions on devices beyond what the level
  and the boxes of [MSP management](msp-management.md) allow.

## Testing a connector, and what the result means (4.5)

* **Test connection reads the device**, also while enforcement is switched off and when the hourly limit is reached:
  those two guard changes, and a test changes nothing. A wrong token, a wrong password or an unreachable device fails
  the test (before 4.5 the test of FortiGate and of the kinds tested by a dry-run block passed without contacting the
  device while enforcement was off, and a FortiGate or UniFi sign-in that failed could still show ✓).
* **The result is kept by DENIS, not by the console.** A save that changes neither the settings nor a credential (a
  rename, a pause, a resume) keeps the result; any other save clears it to *Untested*, because it no longer describes
  what is stored. A test whose connector was edited while it ran is not recorded. When you add a connector, the result
  of a test of exactly those settings in the last half hour is kept.
* **Add equipment saves an untested or failed connection paused** (the box *Save it paused* is ticked until the test of
  exactly those values passes; untick it to save it active anyway). Change a value after a test and the result is
  cleared.
* RADIUS CoA has no harmless probe: its test only checks the settings and says so; DENIS contacts the access device at
  the first real action.
* An SSH sign-in that fails says why when ssh tells: the user name or password refused, the host key changed or not
  known yet, the device not reachable.

## Where to find it in the console

**Network** is a group in the left menu, like Settings, with seven pages: Map, Equipment, Service checks, Sign-ins, Configuration changes, Response and Network setup (the three 4.6.0 pages are described in [Service checks](service-checks.md), [RADIUS accounting](radius-accounting.md) and [Configuration changes](config-changes.md)). The ones about equipment and responses:

* *Network → Map* (formerly *Topology*): the gateway DENIS knows, your switches and the cables between them; click a switch for its ports with a role and the reason for it (uplink, trunk, link aggregation, management, infrastructure, access). **Read now** is on every switch (in *Equipment*).
* *Network → Equipment*: every switch DENIS reads and every firewall, controller or cloud platform it acts through, in one table (this used to be *Settings → Switches* and *Settings → Connectors*). Add a switch or a connector, read or test one, and the **write test** of a switch. Where DENIS recognises your gateway as a firewall it offers to set up that connector.
  One row per physical device: a switch DENIS reads and a connector it acts through are one row with two roles (*Ports · SNMP*, *Enforcement · kind*) when the identity layer says they are one device, or when both are set up on the same address (the row says which: *same address*, *reported by the device*, *joined by admin*); the row takes the connector's name, settings, credentials, Edit and Delete stay per role. The row shows the state in short words (*read 2m ago*, *Tested 1d ago*, *no forwarding table*, *Simulator only*); the chevron opens the detail with the full sentences, what it can do, the last action, the site and where it is wired. *Read now*, *Test* and *Edit* stay visible, the rest (*Test write*, *Block…*, *Placed by hand…*, *Delete…*) is in the **⋯** menu.
* *Network → Response*: a strip with whether enforcement is on, the hourly limit and what your account may and may not do, *Currently blocked by DENIS* (every response in force with its origin: a person, an automation policy by name, Autopilot; releasing an automatic one can also pause its policy), the responses waiting for your approval, and *Hands-off devices* (grouped: built-in, your list, connector lists). What each piece of equipment can do is on *Network → Equipment*.
* *Network → Network setup*: a seven-step guided setup (discover, confirm the gateway, add equipment, same device?, cables DENIS is not sure about, write credentials, dry run).

![Network → Response: the strip, the responses in force and the hands-off devices](img/network-response.png)

![Network → Equipment with two firewall connectors set up](img/enforcement.png)

Both pictures come from the demonstration data; the responses and the two connectors in them are stand-ins, because a demonstration console never switches enforcement on.

*Settings → Response policy* keeps what DENIS is **allowed** to do: the kill switch and the hourly limit, the lab switches and *Automation*, under a status strip. A device's panel has the **Place & response** block and the **Respond…** menu. *Users* shows each administrator's enforcement permissions.

Old addresses keep working: `#topology` opens *Network → Map*, `#settings/switches` and `#settings/connectors` (and their `/<id>/<field>` forms) open *Network → Equipment*, and `#settings/enforcement`, `#settings/nac` and `#settings/automation` open *Settings → Response policy*.

## Details from the console

Fields every firewall connector shares. The console shows a short line under each field and a short note behind its (i); the full explanation is here. The fields that belong to one connector are explained in that connector's page.

- **At most this many DENIS deny rules**: DENIS refuses a new flow block when it already manages this many deny rules on this connector (default 50, from 1 to 1000). Releasing a block frees a place.
- **Networks this firewall routes between (CIDR, e.g. 10.0.0.0/24)**: Optional. When set, DENIS warns before blocking a flow where a device is in none of these networks, because the traffic may never pass this firewall. Empty means DENIS cannot tell whether the firewall is on the path: its actions are then listed under *Other equipment*, never recommended and never used by automation.

## The connector pages

[SNMP v2c & v3 (port shutdown & quarantine VLAN)](nac/snmp.md), [Fortinet FortiGate](nac/fortigate.md), [Palo Alto PAN-OS](nac/paloalto.md),
[OPNsense](nac/opnsense.md), [SonicWall](nac/sonicwall.md), [Check Point](nac/checkpoint.md),
[Juniper SRX](nac/juniper.md), [WatchGuard Firebox](nac/watchguard.md), [MikroTik RouterOS](nac/mikrotik.md),
[Ubiquiti UniFi](nac/unifi.md), [Cisco Meraki](nac/meraki.md), [TP-Link Omada](nac/omada.md), [Cisco Catalyst 9800 wireless controller](nac/ciscowlc.md), [VMware NSX-T Data Center (NSX-T)](nac/nsx.md),
[Amazon Web Services security groups (AWS)](nac/aws.md), [Microsoft Azure network security groups (NSG)](nac/azure.md), [Microsoft Hyper-V](nac/hyperv.md),
[Proxmox Virtual Environment (VE)](nac/proxmox.md) and [RADIUS Change of Authorization (CoA)](nac/radius_coa.md). What is tested at which level, and the owner's lab
checklist, is in [Enforcement validation](nac/validation.md). The overview of the connectors is in
[Zones and policies](segmentation.md#enforcement-connectors); the actions API is in [API](api.md).
