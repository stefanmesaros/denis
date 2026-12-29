# Enforcement: Cisco Meraki

Status: **Experimental.** Everything below was built from Meraki's published Dashboard API documentation and checked against a fake Dashboard in DENIS's own tests. Nothing here is listed as validated, on hardware or in a sandbox.

Read-only checks against a real Dashboard (Cisco DevNet Meraki sandbox, 2 December 2026, DENIS 4.6.2): *Test connection*, the network and organization check, the group-policy list, and the device and client lists were verified. The refusals for an unknown client, a wrong network id, a wrong organization id, a missing group policy, an IP address instead of a MAC and a trunk port were verified too. **No block, quarantine or port action was run.** The sandbox had no client, and every switch port was a trunk that the sandbox account could not change. Block device, Quarantine and Disable port stay Experimental. See *What is verified* below.

Lab use: the client block (the pre-4.1 action) is allowed only while an administrator has switched on *Allow Experimental connectors (lab use)* under *Settings → Response policy*. The actions new in 4.1 (quarantine by group policy, switching off a switch port) additionally need *Allow experimental actions (lab use)*. Releasing an action always works.

Besides this connector's own refusals, every action through it goes through DENIS's common guards before anything is sent: loopback, unspecified, broadcast and multicast addresses, DENIS itself, the gateway, and an address or MAC in an open `arp_conflict` alert are refused, and a list DENIS cannot read refuses the action.

## The three Meraki options

Meraki gives DENIS three different ways to act, and they are not equal. DENIS uses the first two and deliberately does not use the third.

| Option | Used for | What DENIS writes | What it does not do |
|---|---|---|---|
| **1. Client policy** `Blocked` | **Block device** | `PUT /networks/{id}/clients/{mac}/policy` with `devicePolicy = "Blocked"`. The policy the client had (including a group policy id) is recorded and put back when the action ends. | It blocks by MAC address, not by IP address. It does not cut a connection that is already open on every product line (see below). |
| **2. Group policy** | **Quarantine** | The same endpoint with `devicePolicy = "Group policy"` and the `groupPolicyId` of the group policy **you** made for quarantine. The prior policy is put back when the action ends. | It never creates or edits a group policy. What the group policy allows is your own definition, and DENIS does not check it. A client that is blocked is refused (moving it to quarantine would loosen the block). |
| **3. MX layer 3 firewall rules** | nothing | nothing | **Not built, neither for a flow block nor for a host block.** `PUT .../appliance/firewall/l3FirewallRules` replaces the whole rule list in one call with no revision number. Two writers lose each other's rules, and a list that comes out wrong can lock the network out. DENIS would have to read the whole list, add one tagged rule and write the whole list back, and nothing in the API lets it refuse when the list changed in between. A host block through a `/32` deny rule was weighed and left out for the same reason. |

Two more things, both on **MS switches**:

| Action | What DENIS writes | What it does not do |
|---|---|---|
| **Disable port** | `PUT /devices/{serial}/switch/ports/{portId}` with `enabled = false` on one port of an MS switch in the configured network, then reads the port back. Released with `enabled = true`, only when the port is still down and the switch is still in the network it was switched off in (4.10.1; else a person checks the port and uses *Resolved by hand*). | Never an uplink (the port the Dashboard reaches the switch through), a trunk, a member of a link aggregation, a port with an LLDP or CDP neighbour, or a port DENIS cannot show to be a plain access port. It is also refused when the port is already off. |
| Quarantine by VLAN (`access_vlan`) | Not built in this release. | |
| End sessions | Not available: Meraki documents no way to end a session on an MX or MS. | |

A flow block (a deny rule for two hosts) is **unsupported** on Meraki, for the reason in option 3. It is shown greyed out with that reason.

## Setup

1. **API key.** In the Dashboard create an API key for a **dedicated administrator account** (Organization → Settings → Dashboard API access, then the user's own profile → API access). The role is *Network admin* (read and write) on the one network DENIS manages. *Read-only* is enough for testing and reading but cannot block. Do not use an organization administrator. Keep the key out of anything but DENIS: the key is sent as the `X-Cisco-Meraki-API-Key` header on every call and stored only in the encrypted secret store (`nac.meraki.api_key`).
2. **Organization and network.** Note the **organization id** and **network id** (both are in the Dashboard's URLs; a network id looks like `L_646829496481099333`). DENIS checks that the network belongs to the organization (`GET /networks/{id}` returns `organizationId`) and refuses the new actions when it does not, and a port action needs a network that has switches.
3. **Quarantine group policy (optional).** In the Dashboard create a group policy (Network-wide → Group policies) and set what a quarantined client may do: DHCP, DNS, a remediation server, nothing else. DENIS never creates or edits it. Enter its **name or id** in *Quarantine group policy*. Leave it empty to switch quarantine off for this network.
4. *Network → Equipment* → **Cisco Meraki** → **Add…**: the Dashboard API address (`https://api.meraki.com`; a regional shard such as `api.meraki.cn` or `api.gov-meraki.com` only if your organization lives there), organization id, network id, the API key, the MACs never to block (DENIS itself, the gateway, your access points and switches), and the quarantine group policy.
5. **For a port action:** the target is the switch's **serial number** and the **port id** as the Dashboard shows it (for example `7`). Only an MS switch of the configured network is accepted.

## Rate limits

The Dashboard API allows about ten requests a second per organization and answers `429` with a `Retry-After` (seconds) when that is exceeded. A `429` means the request was **not processed**, so DENIS waits for the time given (at most 10 seconds, at most three times) and sends it again. When the waiting runs out the action is refused with nothing changed, never recorded as "unknown". The old routes use the same waiting. A port action makes four to six read calls before the write; a client action two.

## Unblock and release

* **Client block:** the prior policy is read **before** the block and written into the ledger row **before** the Dashboard is touched, so a lost answer cannot leave a client blocked with its old policy forgotten. Releasing puts that policy back exactly (a group policy id included). If the client is no longer blocked (someone changed it), DENIS leaves it alone and says so in the steps. DENIS refuses to remove a block it has no record of.
* **Quarantine:** the same, only while the client is still in DENIS's group policy.
* **Port:** only while the port is still switched off.
* The old *Block…* request was retired in 4.7.0 and the old *Unblock…* in 4.9.0 (both answer `410 retired`): DENIS no longer releases a block they made; release it on the device, then close the record with *Resolved by hand…* ([Enforcement](../enforcement.md)).

### Changes since 4.5

* A client in the quarantine group policy is not blocked on top: release the quarantine first. The release of either
  would otherwise give the client the other's state back.
* A release whose prior group policy was deleted in the Dashboard gives the client the Normal policy, and a step says so.
* A client the Dashboard no longer knows (404) is no reading of a block: the hourly check keeps the action in effect.
* A release is not stopped by a MAC put on the protected list after the block.
* A block of a private (randomised) MAC address says in the plan that the device can come back with another one.

## Orphans, and why a client policy cannot be listed

A client policy has no name and cannot carry a marker, so DENIS cannot find, from the Dashboard alone, a client that it left blocked. The record is the ledger: the row's target and undo data hold the MAC, the prior policy and the prior group policy, and a client DENIS blocked stays visible in *Active responses* until it is released or expires. The only Meraki object with a name is a group policy, and DENIS makes none. The orphan check therefore lists group policies named `denis-<tag>-...` (a name that claims to be made by this installation) and never deletes one: remove it in the Dashboard if it is not in use.

## What is verified

Only against the fake Dashboard in `src/nac_meraki/orch_tests.rs` (and the earlier tests in `src/nac_meraki.rs`): the old routes make the same calls and ledger row as the pre-4.1 code; block and release with the prior policy (normal, whitelisted, group policy); refusal of an unknown, already blocked or protected client and of an IP address; quarantine by group policy name and id, restoring a prior group policy, refusal of a blocked client, a client already there and a missing group policy; a release that leaves a client alone that someone else changed; lost answers, refused writes and server errors; a network in the wrong organization; disabling a port (read back, released, left alone when someone switched it on), every hard refusal (uplink, trunk, LLDP, CDP, link aggregation, already off, not a switch, another network's switch, unknown port, bad port id, statuses unreadable); a port that changes between the plan and the apply; `429` waits and an endless `429`; lab refusals sending zero requests. **No write was verified on any real Meraki organization.**

**Verified read only against a real Dashboard** (Cisco DevNet Meraki sandbox, 2 December 2026, DENIS 4.6.2; an MX100, an
MS350-48LP, an MR52 and an MV12W, no clients):

* The API key in `X-Cisco-Meraki-API-Key` is accepted, and *Test connection* answers.
* `GET /networks/{id}/clients/{mac}/policy` answers `404` for a client the network does not know. DENIS says it has no
  record of the client.
* `GET /networks/{id}` returns `organizationId` as a string. A network of another organization is refused, and an
  unknown network id answers `404` and is refused.
* `GET /networks/{id}/groupPolicies` can be read. A group policy name that does not exist is refused.
* The client read: `GET /organizations/{id}/devices?networkIds[]=...` (the array form works) listed the four devices,
  and `GET /networks/{id}/clients` gave an empty list.
* Disable port is refused for the switch's trunk ports.

Not run there: every write (block, quarantine, port, release, extend, expiry), the `429` waits, and the delay before a
change takes effect. These stay as described above, checked against the fake Dashboard only.

That run also showed that the Dashboard answers `404` both for an unknown client and for an unknown network. *Test
connection* therefore passed with a wrong network id. The next release reads the network as well when the client read
answers `404`, so a wrong network id or organization id fails the test.

Behaviours that are unproven vendor facts (marked **[verify]** in the code):

* `GET /networks/{id}` returns `productTypes`; `GET /networks/{id}/groupPolicies` lists `groupPolicyId` and `name` (that `organizationId` is returned, and that the list can be read, is verified above).
* `GET /devices/{serial}` returns `networkId` and `model` (`MS...` for a switch).
* `GET` and `PUT /devices/{serial}/switch/ports/{portId}` read and change `enabled` and `type` (`access` or `trunk`), and a `PUT` answers the port as it is now. DENIS treats a `PUT` that answers without the port as unknown, not as done.
* `GET /devices/{serial}/clients?timespan=86400` lists the clients a switch saw in the last day, each with its `mac` and its `switchport`. DENIS reads it before a port action to know which devices are behind the port ([hands-off devices](../enforcement.md#hands-off-devices)). When the Dashboard has no such list for the switch, or names no client on the port, the plan has a warning to tick.
* `GET /devices/{serial}/switch/ports/statuses` reports `isUplink`, `lldp` and `cdp` per port. A port with no `isUplink` is unknown and refused.
* `GET /networks/{id}/switch/linkAggregations` lists each aggregation's member `serial` and `portId`.
* Whether a client policy `Blocked` ends a connection that is already open depends on the product line: an access point removes a blocked client from the SSID, a switch or an appliance applies a traffic policy that stops new traffic but is not documented as tearing down an open session.
* The rate limit of about ten requests a second and the `Retry-After` header in seconds.

## Limits

* One network per connector instance.
* A client is named by its **MAC address**. A target with only an IP address is refused. Traffic inside the client's own subnet does not pass an MX and is not affected by a policy enforced there.
* MR access points are blocked through the client policy; their ports are not ports.
* Switch ports only on MS switches of the configured network. A stacked or modular port id is accepted as the Dashboard shows it.

## Credentials

A single Dashboard API key (`nac.meraki.api_key`), sent as the `X-Cisco-Meraki-API-Key` header on every call: there is no session and nothing is kept between calls. It is never written to the ledger, the audit log or a notification.

## Client visibility (read only, 4.3, Experimental)

With **Read the clients this network sees** ticked (on by default for a new Meraki connector), DENIS lists the clients of
the connector's one network and shows them on the *Network → Map* (a Wi-Fi client under its access point with its SSID
and VLAN, a wired client on its MS switch and port when no switch DENIS reads places it), in the map's device panel and as
*N clients seen · Experimental* on the Equipment row. **It never writes**: every request is a `GET`, nothing is blocked
or changed in the Dashboard, and nothing it reads decides or loosens a response.

* **What is read**, every 5 minutes (the Dashboard updates its client list at most every five minutes), by the leader
  node only: `GET /api/v1/organizations/{organizationId}/devices?networkIds[]={networkId}` (names and product types of
  the access points, switches and appliances) and `GET /api/v1/networks/{networkId}/clients?perPage=1000&timespan=86400`
  (MAC, IP, description, first and last seen, VLAN, SSID, switch port, the device it was seen on, wired or wireless,
  online or offline). Both lists are paged by the `Link` header (`rel=next`); a link to another host is never followed.
  `GET /devices/{serial}/clients` is not needed and not used; `GET /networks/{id}/devices` is deprecated by Cisco and not
  used.
* **Where an access point is plugged in (4.4):** for each access point (at most 30 per read, one request at a time)
  `GET /api/v1/devices/{serial}/lldpCdp` gives the LLDP or CDP neighbour on its wired port. When that neighbour is exactly
  one other device of the network (by management address first, then by name), the access point is drawn under it on the
  map, with the neighbour's port. An unknown neighbour or an ambiguous name draws nothing.
  For each switch (at most 20 per read, after the access points) `GET /api/v1/devices/{serial}/switch/ports/statuses` is read
  and only the port with `isUplink` true is used: its LLDP or CDP neighbour is the parent, when it is exactly one other device
  of the network. No port flagged, two or more flagged (an aggregation, a dual uplink) or an unknown neighbour draws nothing;
  DENIS never takes a downlink for the uplink. Documented: the answer has `isUplink`, `lldp` and `cdp` per port (it has no
  field named `uplink`). Best guess: that the neighbour of the flagged port is always filled in. If a switch could not be
  asked (call limit, time budget, refused answer) the snapshot carries a note saying the read was partial.
  **Unverified** on a real organization.
* **Permissions:** an API key of an organization administrator with **read-only** access is enough for the read.
* **Rate limits:** the Dashboard allows about ten requests a second per organization, shared with every other tool of the
  organization. A read of 2,000 clients takes three requests, plus one per access point (at most 30). A `429` is waited out for the `Retry-After` it gives (at
  most 10 s, at most three times per request); then the read fails and the next one waits longer (up to 30 minutes).
* **Bounds:** at most 6 pages and 5,000 clients, 1,000 devices, 8 MB per answer, 20 s per request, every text cut to 96
  characters. A list cut by a bound is *partial* and never used to conclude that a client is gone. After three missed
  reads Health says the Dashboard could not be read; the last list stays shown, marked *not current*.
* **Verified with:** a simulator only (`src/controller_clients/tests.rs`): 2,000 clients over two pages, devices of
  another network left out, `429` waits and an endless `429`, a `Link` to another host, malformed answers. Checked
  against Cisco's current API reference (2026-10-28). **Unverified** on a real organization: the unit of `firstSeen` and
  `lastSeen` (read as Unix seconds, from the reference's examples) and the array form of the `networkIds[]` parameter.

## Details from the console

The console shows a short line under each field and a short note behind its (i). The full explanation of each field is here.

- **Quarantine group policy (name or id, optional)**: The group policy you made in the Dashboard for quarantine. DENIS sets a client's policy to it and puts the old policy back, and nothing else: what the group policy allows is your own definition, and DENIS never creates or edits a group policy. Leave empty to switch quarantine off for this network.

## 4.6.2: the network of the block, unknown clients and policies that cannot be given back

Documented from the code; not tried on a Dashboard.

* A release and its read-back look in the network the block was made in (recorded with the action), not in the network the
  connector names today.
* A release of a client the Dashboard does not know there (404: forgotten, or the API key cannot see it) is "cannot tell",
  never "released": the action stays open. Check the client's policy and mark the action resolved by hand.
* A link-aggregation list that is not a list refuses a port; a group-policy list that cannot be read refuses a block of a
  client that is in a group policy.
* A block of a client whose policy DENIS cannot write back as it is (anything but Normal, Whitelisted or a group policy, such
  as a policy per SSID) is refused at the plan, so a release never fails for good.
* A port DENIS switched off is found by the switch's serial number (4.10.1), so its release works after the connector was pointed
  at another network or the switch was moved to one. A new action still needs the switch to be in the connector's network.
