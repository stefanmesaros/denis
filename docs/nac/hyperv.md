# Enforcement: Microsoft Hyper-V

Status: **Experimental.** Everything below was built from the Hyper-V PowerShell reference and the WS-Management wire format and checked against a fake WinRM server in DENIS's own tests, which interprets the scripts DENIS sends. It has never been run against a real Hyper-V host. Nothing here is listed as validated on hardware.

Lab use: the VM isolation (the block that existed before 4.1) is allowed only while an administrator has switched on *Allow Experimental connectors (lab use)* under *Settings → Response policy*. The actions new in 4.1 (flow block, quarantine VLAN, disconnect) additionally need *Allow experimental actions (lab use)*. Releasing an action and removing what DENIS made always work.

Besides the connector's own refusals, every action through it is refused for a loopback, unspecified, broadcast or multicast address, for DENIS itself and for the gateway, for the addresses on this connector's protected list, for a VM that holds such an address, for the Hyper-V host's own address, for a VM on the **Never quarantine these VM names** list (by name or by id) and for an address in an open `arp_conflict` alert (unless the administrator ticks a box to accept that), before anything is sent. Releasing is never refused for these reasons.

## What DENIS can do on a Hyper-V host

The old route names a VM by its **name**. The new actions name a device by its **address** (the VM that owns it is found) or, for the actions on one virtual network adapter, by the VM's **id** and the adapter's name as `<VM id>/<adapter name>`. Every write on the new path addresses the VM by its id (`Get-VM -Id`), never by its name.

| Action | What DENIS writes | What it does not do |
|---|---|---|
| **Block device** (isolate the VM) | Two port ACLs with `Add-VMNetworkAdapterAcl`: deny all IPv4 (`0.0.0.0/0`) and deny all IPv6 (`::/0`), in both directions. Removed again with `Remove-VMNetworkAdapterAcl` using exactly those parameters. | It does not change or reorder any other ACL: the ACLs the VM had before are untouched and are what is left when the action ends. |
| **Quarantine** (access VLAN) | One virtual network adapter is put in the **quarantine VLAN you built**: `Set-VMNetworkAdapterVlan -Access -VlanId <n>`. The adapter's prior mode (untagged or access, and its VLAN id) is recorded and set back exactly. | It never creates a VLAN, a DHCP scope, a gateway or an ACL, and **never writes an allow ACL**. What the VLAN may reach is decided by your own network. A device with a static address loses its connection until the VLAN is restored. |
| **Block flow** (deny ACL) | One extended ACL per direction with `Add-VMNetworkAdapterExtendedAcl`, action `Deny`, on the VM that owns an end of the flow: a local and a remote address, protocol and port, a weight from DENIS's reserved band, not stateful. Read back. | Only with the per-instance switch *Allow DENIS to create deny rules on this Hyper-V host*. Deny only: no code path builds an allow ACL. Never `any`, never a network, never a name. An ACL has no name or comment, so the owner marker is the weight and the exact fields (see below). |
| **Disable port** (disconnect) | `Disconnect-VMNetworkAdapter` for one virtual network adapter. The prior switch name is recorded; `Connect-VMNetworkAdapter -SwitchName` puts it back. | Only a virtual network adapter of a VM: never a network interface of the host and never an adapter of the management OS. It does not touch the adapter's VLAN or ACL settings. |
| End sessions | Not available: Hyper-V has no call DENIS can use to end the sessions of a VM. | |

## The flow ACL's weight is its owner marker

An extended ACL has no name and no comment, so DENIS cannot write its owner marker into it. DENIS therefore **reserves the weights 60000 to 64999**: the ACL it makes for ledger row `n` has the weight `60000 + (n mod 5000)`. It identifies the ACL by its **exact fields** (direction, action, local and remote address, protocol, local and remote port, weight), reads it back, and removes it by those exact fields only. An ACL of yours is never touched.

* A VM that already holds an ACL with a weight from 60000 to 64999 that no active DENIS action accounts for is refused (*"Those weights are reserved for DENIS"*). Give your own ACLs another weight.
* A VM that holds an ACL of its own with a weight of 65000 or more is refused too: Hyper-V may evaluate it before DENIS's deny ACL **[verify]**. Keep your own ACLs below 60000.
* A deny ACL in the band that no active action accounts for is an **orphan** (for example after a lost record): the reconcile job lists it, and an administrator can remove it. The reconcile job lists only deny ACLs in the band and only removes what it listed, by its exact fields.
* A device that stores the new ACL with another weight than DENIS sent is detected by the read-back: the action fails and DENIS removes the ACL by the fields the device showed.

## How a VM is found

The action path names a device by its IP address (and hardware address when the request has one). DENIS reads `Get-VM | Get-VMNetworkAdapter` and acts only when **exactly one** VM owns the address:

* no VM has it: refused. The addresses come from the integration services of a running VM, so a VM that is off, or has no integration services, has none **[verify]**; the hardware address is always known;
* more than one VM has it: refused, DENIS acts on none;
* the address and the hardware address belong to different VMs: refused;
* more than 2000 network adapters: refused (too many to search by address).

A VM that holds an address of DENIS itself, the gateway, a DNS or directory server or a protected network, or the Hyper-V host's own address, is never acted on, whichever of its addresses was named.

**Identity.** Every write names the VM by its id. Before a release DENIS checks that the VM behind the id still has the hardware addresses it had when the action was planned: if the id now belongs to another machine, DENIS does not touch it, and the release stays open and loud. A VM that no longer exists has nothing left to restore, and the release says so. A rename does not matter.

**Live migration and clusters.** One connector reaches one host. A VM that moved to another host, or a cluster node, is not found by id on this host: the action is refused, and a release of an action whose VM is gone from this host has nothing to restore and closes. For a failover cluster, add one connector per host and put the VMs that move on the protected list or accept the refusals.

## Setup

1. **WinRM.** Enable WinRM on the Hyper-V host, over **HTTPS** (port 5986). **DENIS speaks only WinRM Basic authentication**, not NTLM or Kerberos: enable it on the host (`Set-Item WSMan:\localhost\Service\Auth\Basic $true`). HTTP (5985) works only if the host has separately opted into `AllowUnencrypted`, which would send the password in the clear on every action: do not. Kerberos and NTLM are the right long-term answer and are a known limitation of this connector.
2. **A Windows account for DENIS** that can manage VM network adapters: a member of Hyper-V Administrators, or a narrower delegated account that may read VMs and their network adapters and write their port ACLs, extended ACLs, VLAN settings and connections (`Get-VM`, `Get-VMNetworkAdapter*`, `Add/Remove-VMNetworkAdapterAcl`, `Add/Remove-VMNetworkAdapterExtendedAcl`, `Set-VMNetworkAdapterVlan`, `Disconnect/Connect-VMNetworkAdapter`). With Basic authentication this has to be a **local** account on the host, or a domain account the host accepts for Basic **[verify]**.
3. **Connector settings** under *Network → Equipment* → **Microsoft Hyper-V** → **Add…**: the **WinRM host**, the **port**, the **username** (for example `Administrator`), the **password**, whether to **use HTTPS**, whether to **verify the TLS certificate** (a self-signed WinRM listener certificate is the common case), and *Never quarantine these VM names*: names as Hyper-V shows them, or VM ids. **Put the VM DENIS itself runs in, and any router or firewall VM, on this list.**
4. **Quarantine VLAN (optional).** Build the VLAN yourself, with its DHCP scope, gateway and ACLs: allow what a quarantined VM needs (DHCP, DNS, NTP, a remediation server) and deny the rest. DENIS never creates any of it. Enter its id (1 to 4094) in *Quarantine VLAN id*. Leave it empty to switch quarantine off. The virtual switch has to carry that VLAN on its external port.
5. **Flow blocks:** tick *Allow DENIS to create deny rules on this Hyper-V host* only if you accept that DENIS writes ACLs on your VMs. It is off by default, and DENIS will not create or delete any ACL while it is off. Changing it needs your password. A wrong deny ACL can cut off traffic.

## Refusals that protect the VM and the host

* Quarantine and disconnect refuse an adapter that is **not connected** to a switch (there is nothing to do), and a quarantine refuses an adapter that is a **trunk** or uses a **private VLAN** (it belongs to a VM that carries several networks), and one already in the quarantine VLAN.
* A release never moves a VLAN or a switch somebody else changed: if the adapter is not in the state DENIS left it in (a third VLAN, another switch), DENIS does not touch it and the release stays open. If somebody already put it back, the release only closes the record.
* Only one DENIS action holds a virtual network adapter at a time.

## What is verified

Only against the fake WinRM server in `src/nac_hyperv/connector/tests.rs` (the SOAP envelopes are real, the PowerShell is interpreted): finding the VM (an address, a hardware address, ambiguity, a mismatch, a list that cannot be read), the old isolation with the same cmdlets as before, the id-addressed isolation, the VLAN and the disconnect with exact restore (untagged, access), the extended ACL (creating, identifying by exact fields, removing, both directions, two VMs), the weight band and the orphan list, the opt-in and lab refusals, lost and dropped answers (a command that never reaches its finished state is *not confirmed* and can still be released), a refused cmdlet (compensated, nothing left behind, or *partly applied* and still releasable), a VM that was replaced or is gone, a VLAN or switch that somebody else changed, orphans, expiry, and the password never appearing in the ledger or the audit log.

Behaviours that are unproven vendor facts (marked **[verify]** in the code):

* `Get-VM -Id '<guid>' | Add-VMNetworkAdapterAcl ...` (the VM from the pipeline) behaves like `-VMName`, and with no adapter named the ACLs apply to every network adapter of the VM. (The old module assumed one adapter per VM.)
* `Get-VMNetworkAdapter` reports `VMId`, `VMName`, `Name`, `Id`, `MacAddress`, `SwitchName`, `Connected` and `IPAddresses`; `IPAddresses` is filled only for a running VM with integration services.
* `Add-VMNetworkAdapterExtendedAcl` accepts `-Action Deny -Direction Inbound|Outbound -LocalIPAddress -RemoteIPAddress -Protocol -LocalPort -RemotePort -Weight -Stateful`, and `Remove-VMNetworkAdapterExtendedAcl` with the same parameters removes exactly that ACL. An ACL with the **higher weight is evaluated first**. `Get-VMNetworkAdapterExtendedAcl` reports the fields back, writing "any" as `*` or leaving it empty.
* `Set-VMNetworkAdapterVlan -Access -VlanId` and `-Untagged` put an adapter back as it was; `Get-VMNetworkAdapterVlan` reports `OperationMode`, `AccessVlanId`, `NativeVlanId` and the allowed list.
* `Disconnect-VMNetworkAdapter` keeps the adapter's VLAN and ACL settings, and `Connect-VMNetworkAdapter -SwitchName` reconnects it.
* A new ACL or VLAN stops new traffic of the adapter. **Whether an ACL cuts a connection that is already open is not verified.** The ACL is expected to drop the next packet either side sends, because the switch sees every packet of the port and a plain ACL has no "allow established" exception, but this has not been tried, and it can differ by Windows Server version and by the other switch extensions on the host. The read-back confirms what the cmdlets report; nothing confirms that the switch's compiled filter state has caught up.
* A command that is still running after five short polls is an unknown outcome, never a failure: it may still finish on the host.

## Limits

* One host per connector; a VM that moved is refused.
* IPv4 and IPv6 are both accepted for host actions and flows.
* Traffic between two VMs on the same host switch is filtered by an ACL on the VM that owns the end; DENIS puts an ACL on each end that is a VM of this host.
* The old isolation applies to the VM as a whole; the quarantine and the disconnect to one adapter.
* End sessions is not available.

## Credentials

The WinRM password is stored only in the encrypted secret store (`nac.hyperv.password`) and sent as the HTTP Basic credential of the WinRM request. It is never written to the ledger, the audit log or a notification.

## Existing instances

Instances from earlier versions keep working: the same VM name as the target and the same cmdlets (read the ACL list, add both entries in one script, read it back). Since 4.6.2 the old route resolves the name to the one VM that has it (two VMs with one name are refused), records that VM's id with the block, and addresses the writes, the read-back and the release by that id (`Get-VM -Id`): a VM renamed later, or another VM given its old name, does not make the release reach another machine. A block recorded before 4.6.2 has no id; its release goes by the name and is refused while two VMs have that name. The old *Block…* request was retired in 4.7.0 and the old *Unblock…* in 4.9.0 (both answer `410 retired`): DENIS no longer releases a block they made; release it on the device, then close the record with *Resolved by hand…* ([Enforcement](../enforcement.md)). The connection test only checks that the configuration is complete: there is no harmless WinRM request that does not name a VM, so the host is first contacted when you plan a block. Records of the new actions are released through the action list. What changed is only who writes the record: the ledger row is now written by the enforcement orchestrator, which also applies the hourly cap and the kill switch and stamps the row with the connector instance.

## Where is it plugged in (4.4)

With **Read the virtual machines of this host (read only)** ticked (ticked for a new connector; a connector made before 4.4 stays off until you tick it), DENIS runs one fixed, read-only PowerShell command through this connector's own WinRM channel (same host, user, password, HTTPS rule and outbound policy) and draws each virtual machine under the host, with the virtual switch of each network adapter as the port and its VLAN when it is a single access VLAN. The command contains no cmdlet that writes and no text from a user or a device. An account that may run `Get-VM` and `Get-VMNetworkAdapter` (the Hyper-V Administrators group, or a delegated read right) is enough. Evidence labels:

* `documented` (checked 2026-11-02, Microsoft Learn, Get-VMNetworkAdapter): the pipeline `Get-VM | Get-VMNetworkAdapter` (the VM is accepted from the pipeline) and `ConvertTo-Json`.
* `best guess` (the Learn page does not list the output properties; the connector's earlier scripts rely on the same names): `VMId`, `VMName`, `Name`, `MacAddress` as 12 hex digits without separators, `SwitchName`, `Connected`, `IPAddresses`, `VlanSetting.OperationMode` and `VlanSetting.AccessVlanId`, and the VM's `State`. That `ConvertTo-Json` writes one object, not an array, for one element: the command wraps the list in one object and the parser accepts both.
* `verified`: nothing yet. No Hyper-V host has answered this command for DENIS.

Limits and what is left out:

* At most 2000 adapters, an answer of at most 8 MB, every text cut. Read every 5 minutes. A longer list makes the read partial (what was not read keeps what was read before).
* Only the host this connector talks to: a VM on another cluster node is not seen, and the cluster is not read.
* An address is shown only for a running VM with integration services, only an IPv4 address that is not link-local; a VM without integration services shows none. An adapter that has no hardware address yet (dynamic, VM never started) is left out.
* A trunk, private-VLAN or untagged adapter shows no VLAN. The management operating system's own adapters are not read.
* The host has no known hardware address; it appears as a box named after the host (`COMPUTERNAME`).

## Details from the console

The console shows a short line under each field and a short note behind its (i). The full explanation of each field is here.

- **Never quarantine these VM names**: VM names as Hyper-V shows them, or VM ids. Put the VM DENIS itself runs in, and any router or firewall VM, on this list.
- **Quarantine VLAN id (optional)**: The VLAN you built for quarantine (1 to 4094), with its own DHCP, gateway and ACLs. DENIS moves one virtual network adapter into it and back, and nothing else: what the VLAN may reach is decided by your own network. DENIS never creates an allow ACL. Leave empty to switch quarantine off.
- **Allow DENIS to create deny rules on this Hyper-V host**: Off by default. When on, DENIS can create one deny ACL per flow block on the VM that owns an end of the flow, with a weight from 60000 to 64999 that DENIS reserves, and delete it again when the action ends. It never creates an allow ACL. A wrong deny ACL can cut off traffic.

## 4.5.0: checks and releases

* **The host is recorded** in the action's record (`host`). A VM that is not on the host any more is gone only when the
  connector still points at that host and the host is not a running failover cluster node (`ClusSvc`). On a cluster
  node the VM may have moved to another node with DENIS's ACLs or VLAN on it, so the check stays *unknown* and the
  release is refused with a sentence: release it on the node where it runs now, then Resolve the action by hand.
* **A release finds the VM by its id and one recorded hardware address.** An adapter added to a quarantined VM, or a
  dynamic address that changed, no longer makes the release fail for ever; the result says that the adapters changed.
  A VM whose id now belongs to a machine that shares none of the recorded addresses is still never touched. The plan
  and the apply keep the exact check.
* **An adapter added after an isolation** (the deny entries were added per adapter that existed then) keeps the action
  active with a notice.
* **A VLAN someone else changed** after DENIS set it: the release leaves it, says so and closes the action (it used to
  refuse for ever). DENIS's VLAN is not there any more.
* **WinRM on a busy host.** DENIS asks the host to answer each poll within 15 seconds (`OperationTimeout`); a host that
  is still running the command answers with a timeout fault, and DENIS asks again for up to a minute in all. A busy
  host no longer looks unreachable. A write that runs out of that minute is left to finish on the host (its shell is
  not ended); a read that runs out is ended.

## 4.6.2: the port ACL list, half a block, and the record of actions

Documented from the code; a lab run on the host settles what `ConvertTo-Json` prints for the two fields.

* The port ACL list is read with its two enum fields cast to text, and an answer DENIS cannot read is an error, never "no
  entries": the release then removes nothing and says so, and the regular check is "cannot tell".
* Half of an isolation (one of the two deny entries) or of a flow block is a deviation, never "gone".
* When DENIS cannot read its own record of actions, the "already held" checks refuse and the orphan list fails instead of
  naming every DENIS ACL as an orphan.
