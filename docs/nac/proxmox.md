# Enforcement: Proxmox Virtual Environment (VE)

Status: **Experimental.** Everything below was built from Proxmox VE's published API reference and checked against a fake Proxmox cluster in DENIS's own tests. It has never been run against a real cluster. Nothing here is listed as validated on hardware.

Lab use: the guest isolation (the block that existed before 4.1) is allowed only while an administrator has switched on *Allow Experimental connectors (lab use)* under *Settings → Response policy*. The actions new in 4.1 (flow block, quarantine, link down) additionally need *Allow experimental actions (lab use)*. Releasing an action and removing what DENIS made always work.

Besides the connector's own refusals, every action through it is refused for a loopback, unspecified, broadcast or multicast address, for DENIS itself and for the gateway, for the addresses on this connector's protected list, for a guest that holds such an address, for a guest on the **Never quarantine these guests** list and for an address in an open `arp_conflict` alert (unless the administrator ticks a box to accept that), before anything is sent. Releasing is never refused for these reasons.

## What DENIS can do on a Proxmox cluster

A guest is a virtual machine (`qemu`) or a container (`lxc`). The old route names it as `node/qemu/ID` or `node/lxc/ID`. The new actions name a device by its **address**, and DENIS finds the guest that owns it (see *How a guest is found*).

| Action | What DENIS writes | What it does not do |
|---|---|---|
| **Block device** (isolate the guest) | The guest's own firewall options: `enable=1`, `policy_in=DROP`, `policy_out=DROP`. The options as they were are recorded first and put back exactly when the action ends. | It does not cut a connection that is already open (see the limits below). It never writes a rule. |
| **Quarantine** (cluster IP set) | One address of the guest, added to a **cluster IP set you made** (Datacenter, Firewall, IPSet), with a comment that marks it as DENIS's. Removed again when the action ends. | It never creates or edits the set, and **never writes an allow rule**. What a quarantined guest may reach is decided by your own firewall rules that use the set (a security group, or rules at the datacenter level). DENIS does not check them. |
| **Block flow** (deny rule) | One `DROP` rule per direction in the firewall of the guest that owns an end of the flow, inserted at position 0, for exactly one source, destination, protocol and port, named `denis-<tag>-<id>` in its comment. Read back. | Only with the per-instance switch *Allow DENIS to create deny rules on this Proxmox*. Deny only: no code path builds an accept rule. Never `any`, never a network, never a name. It never switches a firewall on. A rule does not cut connections that are already open. |
| **Disable port** (link down) | The guest's network device `netN` gets `link_down=1`, like pulling the plug. Put back from the device's current value when the action ends, so a change somebody else made to another property is kept. | Only a network device of a guest: never a node or its management interface. It does not touch the device's other properties. |
| End sessions | Not available: Proxmox has no call DENIS can use to end the sessions of a guest. | |

Every rule and every IP set entry DENIS makes carries `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` in its comment. Text you typed as a reason is never sent to the Proxmox. DENIS deletes only objects that carry its own owner marker. A rule or entry with a DENIS-style name that does not carry the marker is never touched, and the action is refused.

## How a guest is found

The action path names a device by its IP address (and hardware address when the request has one). DENIS reads `GET /cluster/resources?type=vm`, then the configuration of every guest that is not a template (the hardware address and fixed address of each `netN`, the cloud-init `ipconfigN`), and for a running guest with the agent on what the guest agent reports (and for a container its interface list). It acts only when **exactly one** guest owns the address:

* no guest has it: refused;
* more than one guest has it: refused, DENIS acts on none;
* the address and the hardware address belong to different guests: refused;
* a guest whose configuration DENIS cannot read: refused (it could be the owner);
* more than 400 guests: refused (too many to search by address).

A template is never acted on. A guest on the protected list is never acted on. A guest that holds an address of DENIS itself, the gateway, a DNS or directory server or a protected network is never acted on, whichever of its addresses was named.

**Live migration.** A guest moves between nodes and the API path contains the node. DENIS therefore looks the guest up by its id every time and uses the node it is on **now**, for the change and for the release. Before a release it checks that the machine behind the id still has the hardware addresses it had when the action was planned: if the id was reused by another machine, DENIS does not touch it and the release stays open and loud. A guest that no longer exists has nothing left to restore, and the release says so.

## Setup

1. **API token.** In Proxmox VE create a user for DENIS and an **API token** for it (Datacenter, Permissions). Give the token a role with only what DENIS needs, on the path `/vms` (or on single guests):
   * `VM.Audit` to read guests, their configuration and their firewall,
   * `VM.Config.Network` to change a guest's firewall options and rules and the link of a network device (the old isolation needs it too),
   * `VM.Monitor` (Proxmox 7) or `VM.GuestAgent.Audit` (Proxmox 8) so that DENIS can ask the guest agent for addresses (optional; without it a guest is found only by the addresses in its configuration) **[verify]**.
   For the quarantine IP set and for the checks that the firewall is on, the token also needs `Sys.Audit` on `/` (to read the cluster firewall options and the IP sets) and `Sys.Modify` on `/` (to change an IP set). Proxmox has no narrower privilege for the cluster firewall **[verify]**. If you do not use the quarantine, `Sys.Audit` alone is enough. Untick *Privilege Separation* or give the token the role itself.
2. **Connector settings** under *Network → Equipment* → **Proxmox VE** → **Add…**: the **base URL** (`https://<host>:8006`), the **token user** (`user@realm`, for example `denis@pve`), the **token id**, the **token secret**, whether to **verify the TLS certificate** (leave it ticked; Proxmox ships a self-signed certificate on every node, so paste the cluster's CA, `/etc/pve/pve-root-ca.pem`, into *Pinned certificate*, or untick the check in a lab), and *Never quarantine these guests*: `100`, `qemu/100`, `pve1/100` or `pve1/lxc/100`. The node in an entry is only a note for you: the number is unique in the cluster, and a guest that moved to another node stays protected. **Put the guest DENIS itself runs in on this list.**
3. **Quarantine IP set (optional).** Create a cluster IP set (Datacenter, Firewall, IPSet) and **your own rules** that use it: for example a security group that allows what a quarantined guest needs (DHCP, DNS, NTP, a remediation server) and drops the rest, included in the firewall of the guests, or datacenter rules. DENIS never creates these. Enter the set's name in *Quarantine IP set name*. Leave it empty to switch quarantine off.
4. **The firewall must be on.** Proxmox applies a guest's firewall settings only when the firewall is switched on for the datacenter (Datacenter, Firewall, Options), for the node and for the guest, and a network device is filtered only when *Firewall* is ticked on that device. For the new actions DENIS checks this and refuses if it is not so (a flow block also needs the guest's own firewall on; DENIS never switches a firewall on for it). The old isolation does not check, as before: it sets the guest's own options and nothing else.
5. **Flow blocks:** tick *Allow DENIS to create deny rules on this Proxmox* only if you accept that DENIS writes rules in your guests' firewalls. It is off by default, and DENIS will not create any rule while it is off; a rule it made before is still removed when its action is released. Changing it needs your password. A wrong deny rule can cut off traffic.

## How a flow block is placed

A rule is created with `pos=0`, so it is the first rule of the guest. DENIS then reads the guest's rules back: if the rule is not there, is not what was planned, or an enabled rule that is not DENIS's own comes before it, DENIS refuses and removes it again. The rule goes on the guest that owns an end of the flow: an `out` rule on the source's guest and an `in` rule on the destination's guest (both when both are guests, on different nodes if need be). For both directions the same is done for the reverse flow. A flow of which neither end is a guest of this Proxmox is refused. Rules of one action are named `denis-<tag>-<id>`, `-2`, `-3`, `-4`.

## What is verified

Only against the fake Proxmox server in `src/nac_proxmox/connector/tests.rs`: finding the guest (a fixed address, the agent, a container, the hardware address, ambiguity, a mismatch, a guest that cannot be read, a vanished guest, too many guests), the old isolation with the same calls as before, creating, finding, positioning and deleting a rule with the digest (TCP, UDP and ICMP, ranges, both directions, two guests on two nodes), the IP set (add, a foreign entry, a missing set, an entry taken over by an administrator), the link (a qemu device and a container device, a change kept on release, a pending change that does not count), the opt-in and lab refusals, the firewall checks, lost and dropped answers on every write (the action is *not confirmed* and can still be released), a refused step (compensated, nothing left behind, or *partly applied* and still releasable), a guest that migrates, an id that now belongs to another machine, a deleted guest, orphans, expiry, and the secrets never appearing in the ledger or the audit log.

Behaviours that are unproven vendor facts (marked **[verify]** in the code):

* `GET /cluster/resources?type=vm` lists every guest the token may see, with `node`, `vmid`, `type`, `status` and `template`.
* The configuration lists `netN` as `model=MAC,bridge=...,firewall=1,link_down=1` (qemu) or `name=eth0,hwaddr=MAC,ip=A.B.C.D/N,...` (lxc), the cloud-init addresses as `ipconfigN`, and carries a `digest` that `PUT .../config` accepts as a guard.
* `GET .../agent/network-get-interfaces` (qemu) and `GET .../lxc/{id}/interfaces` list the addresses of a running guest.
* `POST .../firewall/rules` accepts `pos=0`; `GET .../firewall/rules` lists `pos`, `type`, `action`, `source`, `dest`, `proto`, `dport`, `enable` and `comment`; `DELETE .../firewall/rules/{pos}` takes `digest`. A comment of up to 255 characters is accepted.
* The firewall rule `proto` accepts `tcp`, `udp`, `icmp` and, for IPv6, `ipv6-icmp`; `dport` accepts `80` and `5000:5010`.
* `GET /cluster/firewall/options` and `/nodes/{node}/firewall/options` tell whether the firewall is on; the node setting defaults to on.
* `POST /cluster/firewall/ipset/{name}` with `cidr` and `comment`, and `DELETE .../ipset/{name}/{cidr}`; an entry keeps the comment.
* `link_down` is a property of `netN` for both kinds of guest, a running qemu guest applies it at once, and `GET .../config?current=1` shows what is applied (DENIS counts a change as done only when both views show it; when Proxmox refuses the question it trusts the configuration).
* A cluster IP set only filters guest traffic through rules that use it, and which rules reach a guest's traffic depends on your Proxmox version and firewall (iptables or nftables).
* A new rule or policy stops new connections. The packet filter accepts packets in the connection tracking states `ESTABLISHED` and `RELATED` ahead of the policy, so a connection that is already open may stay up. The API has no call that flushes the tracking table of a guest. The read-back confirms the stored configuration; `pve-firewall` recompiles the rule set on its own schedule and no call confirms that it has caught up.
* Changing the firewall options or a rule needs only `VM.Config.Network` on the guest.

* `GET /nodes` lists the nodes with their `status` (`online`, `offline` or `unknown`; documented in the API viewer, not checked on a cluster).

## Limits

* While a node of the cluster is down, the guests on it cannot be read. DENIS leaves them out only when the cluster itself reports the node as offline and exactly one guest that can be read has the address (4.10.1); the plan names the node. When no guest that can be read has the address, or a guest cannot be read for another reason, it refuses.
* One address per request: IPv4 and IPv6 are both accepted for host actions and flows.
* Traffic between two guests on the same bridge is filtered only when the firewall is on for both, and a rule on one does not cover the other.
* The old isolation sets the guest's options for all its network devices; whether a device with no *Firewall* tick is filtered is Proxmox's decision, and DENIS does not check it on the old route.
* A flow block is a guest firewall rule: it does not change what the node or the datacenter firewall does.
* End sessions is not available.

## Credentials

A Proxmox API token: *token user* and *token id* (plain) and the *token secret*, stored only in the encrypted secret store (`nac.proxmox.token_secret`) and sent as `Authorization: PVEAPIToken=user@realm!tokenid=secret`. It is never written to the ledger, the audit log or a notification.

## Existing instances

Instances from earlier versions keep working and nothing changes for them: the same guest address (`node/qemu/ID`), the same API calls in the same order (read the options, write them, read them back), the same ledger row with the options as they were. The old *Block…* request was retired in 4.7.0 and the old *Unblock…* in 4.9.0 (both answer `410 retired`): DENIS no longer releases a block they made; release it on the device, then close the record with *Resolved by hand…* ([Enforcement](../enforcement.md)). The connection test only checks that the configuration is complete: there is no harmless request that does not name a guest, so the cluster is first contacted when you plan a block. Records of the new actions are released through the action list. What changed is only who writes the record: the ledger row is now written by the enforcement orchestrator, which also applies the hourly cap and the kill switch and stamps the row with the connector instance.

## Where is it plugged in (4.4)

With **Read the virtual machines of this host (read only)** ticked (ticked for a new connector; a connector made before 4.4 stays off until you tick it), DENIS reads the virtual machines and containers of the cluster and draws each one under the host (node) it runs on, with the bridge of its network device as the port. Only `GET` requests are sent, with the same token, address and certificate setting as the rest of this connector. A token with the role PVEAuditor on `/` (read only) is enough. Evidence labels:

* `documented` (checked 2026-11-02): `GET /api2/json/cluster/resources?type=vm` and its fields `node`, `vmid`, `name`, `status`, `type` (`qemu` or `lxc`) and `template`, read from the generated API schema client (the official API viewer page was too large to read whole); the `{"data": ...}` answer envelope and the `PVEAPIToken=user@realm!tokenid=secret` header (Proxmox wiki); the network device line `netN: virtio=AA:BB:CC:DD:EE:FF,bridge=vmbr0,tag=10` and the cloud-init `ipconfigN: ip=10.1.2.3/24` (Proxmox `qm.conf` manual).
* `best guess` (not checked on a cluster): the container form `netN: name=eth0,bridge=vmbr0,hwaddr=...,ip=...`, and that `GET /api2/json/nodes/{node}/{qemu|lxc}/{vmid}/config` answers it to that token.
* `verified`: nothing yet. No Proxmox cluster has answered these calls for DENIS.

Limits and what is left out:

* At most 200 guest configurations are read in one pass, one request at a time, inside a time limit; running guests come first. If the list is longer or the limit is reached, the read counts as partial: guests not read keep what was read before, and the connector's notes say so.
* Templates are skipped. A stopped guest is listed from its configuration and shown as offline.
* An address is shown only when the configuration holds a fixed one (`ip=` of a container, cloud-init `ipconfigN`). The guest agent is not asked (one more call per guest, and its answer was not checked). The cluster's name is not read either.
* The host has no known hardware address, so it appears as a box named after the node, under the connector's box.

## Details from the console

The console shows a short line under each field and a short note behind its (i). The full explanation of each field is here.

- **Quarantine IP set name (optional)**: The cluster IP set you created for quarantine (Datacenter, Firewall, IPSet). DENIS adds one guest address to it and takes it out again, and nothing else: what the set may reach is decided by your own firewall rules that use it. DENIS never creates the set and never writes an allow rule. Leave empty to switch quarantine off.
- **Allow DENIS to create deny rules on this Proxmox**: Off by default. When on, DENIS can create one DROP rule per flow block in the firewall of the guest that owns an end of the flow, first in that guest's rules, named denis-... and tagged DENIS managed, and delete it again when the action ends. It never creates an allow rule. It needs the Proxmox firewall on for the datacenter, the node, the guest and its network devices. A wrong deny rule can cut off traffic.

## 4.5.0: checks and releases

* **The cluster address is recorded** in the action's record (`base_url`). A guest that `/cluster/resources` does not
  list is gone only when its own status on the node it was on answers "does not exist" (404, or the HTTP 500 Proxmox
  uses for it while that node's own guest list answers and no longer holds the id; a 500 with that list unreadable or
  still holding the id is a fault, not a deletion); one the token may not see any
  more (403), or one behind a connector pointed at another address, keeps the check *unknown*, and the release is
  refused with a sentence that says why.
* **A release finds the guest by its id and one recorded hardware address**: a network device added or regenerated
  since no longer makes the release fail for ever; the result says so. The plan and the apply keep the exact check.
* **The isolation release looks first.** It puts the old firewall options back only while the guest still has DENIS's
  isolation (`enable=1`, `DROP`, `DROP`). Options someone set since are left as they are and the result says so;
  DENIS never switches a guest firewall off that someone switched on meanwhile. Since 4.10.1 the action stays open while
  some of them are still as DENIS set them (below).
* **A network device whose firewall is not ticked** (added or changed after an isolation) keeps the action active with
  a notice: traffic through it is not filtered.
* **A quarantine of a guest that filters nothing** (the guest's or the node's firewall off, or a network device without the
  tick) is warned about in the plan. The entry is made, and the action is *not confirmed* until the firewall is on.
* **Quarantine by IP set follows the address.** The entry is the guest's address at the time of the block. When the
  guest's configuration or agent shows that it no longer holds that address, the action stays active with a notice;
  the entry may now hit another machine. Release it and quarantine the guest again.

## 4.6.2: options not set, renamed sets and half a block

Documented from the code; a lab run settles what an unset input policy means on a guest.

* The plan records which firewall options the guest had not set; the release puts those back as not set (the API's
  `delete`), never as ACCEPT. A row made before 4.6.2 is restored as before.
* A quarantine IP set that is not listed under its name (renamed, or deleted) is "cannot tell": the release removes nothing
  and the action stays open. An IP set list or entry list that is not a list is an error, never "no such set".
* A flow block with a rule missing, disabled, edited or pushed down while another of DENIS's rules is still there, and an
  isolation with one DROP policy left while the firewall is on, or with its DROP policies kept while the guest's firewall
  was switched off (they act again once it is switched on), are deviations, never "gone".
* When DENIS cannot read its own record of actions, the "already held" checks refuse.

## 4.10.1: rules of the guest's own, and options changed later

Documented from the code; not tried on a real cluster.

* **A guest with enabled firewall rules of its own that let traffic through cannot be isolated.** Proxmox applies a rule
  before the policy, so an `ACCEPT` rule or a security group would keep passing traffic through the isolation. The plan is
  refused, lists the rules and changes nothing on the guest. Switch the rules off in Proxmox and plan again.
* **The check asks whether the block works, not only whether DENIS's settings are there.** An isolation or a flow block is a
  deviation when the firewall was switched off for the datacenter, the node (both also for a quarantine), the guest (flow block) or a network device, and
  an isolation also when a rule that lets traffic through was added since.
* **Somebody changed only some of the options DENIS set** (*Firewall*, *Input Policy*, *Output Policy*), for example switched
  the guest's firewall off and left the two `DROP` policies. The release leaves all of them, names the ones that are still
  as DENIS set them, and the action stays open; the regular check reports it as a deviation. Set the options the way you
  want them in Proxmox VE and release the action again: it closes once nothing DENIS set is left. When what is left is what
  you want, choose *Resolved by hand…* and confirm that you take it over ([Enforcement](../enforcement.md)).
* **Somebody changed all of them**: the options are theirs, the release leaves them, says so and closes, as before.
