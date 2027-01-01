# Enforcement: Palo Alto Networks PAN-OS

Status: **Verified on Palo Alto PA-220, PAN-OS 10.1.14-h9: block device through the dynamic group, release, automatic expiry, extend, End sessions, quarantine through the dynamic group (in and out in about 10 s), the tag surviving a firewall restart with an active block, block a flow through the static rule and a commit (slow: minutes); not tested: re-registering a lost tag on the hardware, HA, IPv6, the static address group block and the static quarantine group.** A block through the dynamic group counts as in force only when the group on the firewall lists the address (`show object dynamic-address-group`); DENIS waits for that for up to 20 seconds in all, ends the open sessions after it, and shows the action as not confirmed if the group never lists the address (the tag stays). A firewall that refuses this read is not asked again: the action is not confirmed, with the text "DENIS could not read the group membership from this firewall", and the hourly check leaves only the rows of that group as they are. The XML API answer of this read was captured on the PA-220 (empty without a block, the blocked address listed during one) and DENIS's tests use those answers; the block with the 4.2.1 wait has not yet been run end to end on the hardware. End sessions was tested: an open SSH session was dropped and DENIS reported Done in 3 seconds. Measured on the bench (2026-10-20): *Test connection* found the dynamic group's match, the deny rule first and the User-ID API allowed; *Block device* through the dynamic group took effect within 10 seconds (an API tag, no commit) and its release took 8 seconds; *Block a connection* through the static deny rule with a commit worked, and its early release took about 2.5 minutes (the commit). The verified actions carry no *Experimental* mark and need neither lab setting (4.2). Everything else below was built from PAN-OS's published XML API documentation and checked against a simulated firewall in DENIS's own tests, and stays *Experimental*. The answers of the User-ID API that the simulated firewall gives were taken from the same PA-220. The menu names below may differ slightly between PAN-OS versions; your first test, as described, will show it.

Lab use: *Block device* through the dynamic address group and *Block a connection* are validated on real equipment and need no lab setting. The host block through the static address group is allowed only while an administrator has switched on *Allow Experimental connectors (lab use)* under *Settings → Response policy*. The other actions (quarantine through the static group) additionally need *Allow experimental actions (lab use)*. Releasing an action and removing what DENIS made always work.

## Quick setup without commits (recommended, 4.2)

DENIS blocks a device by registering **its own tag** for the device's address through the PAN-OS **User-ID XML API**
(`type=user-id`). A **dynamic address group** that you create once, whose only match is that tag, picks the address up at
once, and **your deny rule** that uses the group does the blocking. Nothing goes into the candidate configuration, so there
is **no commit** for a block or a release: the time to block is seconds, not the minutes a commit takes on a PA-220. This is
the default method for *Block device* and *Quarantine* wherever it is set up; the static address group (below) stays as the
fallback you choose explicitly.

**DENIS's tags are its own.** Each DENIS installation uses `denis-blocked-<id>` and `denis-quarantine-<id>`, where `<id>` is
the installation's six-character owner tag; the connector form fills the names in when you save, and *Test connection*
shows them. DENIS keeps in each action's record exactly which address and tag it registered, reads the firewall's list of
registered addresses before every register and every removal, and **never registers or removes a tag it has no record of**:
if an address already carries DENIS's tag without a DENIS action, the block is refused with the command to look at it on the
firewall, and DENIS never takes it over.

1. *Objects → Tags → Add*: `denis-blocked-<id>` (and `denis-quarantine-<id>` if you use quarantine). Use the exact names the
   DENIS connector form shows after you saved it once (step 7). Whether the dynamic group needs the tag object or accepts a
   typed name has not been checked yet; the tag object costs nothing and makes it selectable.
2. *Objects → Address Groups → Add*: name `DENIS-DYN-BLOCK`, *Type* **Dynamic**, *Add Match Criteria* `denis-blocked-<id>`:
   the match reads `'denis-blocked-<id>'`, and nothing else is in it. DENIS refuses a group whose match is anything more
   (for example `'denis-blocked-<id>' or 'x'`), because then its deny rule would block other addresses too.
3. *Policies → Security → Add*, then move it **to the top**: `DENIS-DYN-BLOCK-deny`, source zone your inside zone (or any),
   source address `DENIS-DYN-BLOCK`, destination any, application any, service any, action **Drop**, log at session end.
   Optionally a second rule with `DENIS-DYN-BLOCK` as the destination. DENIS checks before every block, and every minute
   while a block is active, that an enabled deny rule drops **everything** from the group and that **no enabled allow rule
   stands above it**. Only a rule with the group as a source counts, with destination, application and service `any`,
   source and destination zone `any`, no negated source or destination, no schedule, and no source user, URL category or
   HIP profile other than `any`: a rule that drops only some traffic (one zone, `application-default`, one application,
   nights only) or only traffic *to* the group does not prove the block, and DENIS refuses with "No enabled deny rule
   uses ...".
4. Quarantine (optional): a dynamic group `DENIS-DYN-QUARANTINE` with the match `'denis-quarantine-<id>'`, and **your own**
   rules for it: allow rules for what a quarantined device needs (DHCP, DNS, NTP, the remediation server), and **below them
   a deny rule for the rest**: source `DENIS-DYN-QUARANTINE`, destination any, zones any, application any, **service any
   (not `application-default`)**, action Drop. DENIS never creates an allow rule. From 4.3 it checks (in *Test connection*,
   before every quarantine and every minute while one is active) that such a deny rule drops **everything else** from the
   group, by the same test as the block's deny rule. A deny rule with service `application-default` drops only the
   applications' default ports and lets a quarantined device out on every other port (seen in the owner's lab,
   2026-10-21): DENIS refuses it and says that service and application must be `any`. Your allow rules for the group
   above the deny rule are listed in *Test connection* as "allowed out of quarantine: rule ... (applications ...;
   services ...)", as information. An enabled allow rule above the deny rule that does **not** name the group (for
   example a LAN-to-Internet rule with source any) can let a quarantined device out, and is refused as for the block.
   An active quarantine whose deny rule no longer passes is shown as *unconfirmed* at the next check.
5. *Device → Admin Roles → Add* `denis-api-dag`: XML API **User-ID Agent** (register and remove tags), **Operational
   Requests** (the list of registered addresses, ending sessions, the firewall's model and uptime) and **Configuration**
   (DENIS reads the group and the security rules; it writes no configuration for these methods). Add **Commit** only if you
   also use the static group or flow blocks. Web UI and REST API off, Command Line None. *Device → Administrators*: the DENIS
   account with that role. Whether *User-ID Agent* alone is enough for the tag writes has not been checked yet.
6. **Commit once.** This is the only commit the method needs.
7. In DENIS (*Network → Equipment → + Add a connector… → Palo Alto Networks PAN-OS*): **Block dynamic address group name**
   `DENIS-DYN-BLOCK`; leave **Block tag** empty and save: DENIS fills in `denis-blocked-<id>`. Use that name in steps 1 and 2.
   Optionally the quarantine pair. The static **Block address group name** is optional now. Press **Test connection**: it
   must say that the dynamic group was found with the right match, that the deny rule is first, and that the User-ID API is
   allowed. To prove the last one it registers DENIS's own probe tag `denis-probe-<id>` for `192.0.2.255` (a documentation
   address that is never routed, matched by no group) and removes it again; nothing else is written. This also works with
   enforcement switched off, so that you can test before you switch it on; it is not done while DENIS installs an update
   or on a cluster node that is not the leader, and the test then says that the User-ID permission was not tested now.
8. CLI check afterwards: `show object registered-ip all` lists nothing of DENIS. After a block it lists the address with
   `denis-blocked-<id>`, and `debug object registered-ip show tag-source ip <address> tag all` shows the XML API as the source.

CLI equivalent of steps 2 and 3 (configure mode; check the syntax on your version):
```
set tag denis-blocked-<id>
set address-group DENIS-DYN-BLOCK dynamic filter "'denis-blocked-<id>'"
set rulebase security rules DENIS-DYN-BLOCK-deny from any to any source DENIS-DYN-BLOCK destination any application any service any action drop log-end yes
move rulebase security rules DENIS-DYN-BLOCK-deny top
commit
```

**What a block through the dynamic group does.** DENIS reads the setup and the address's tags, registers its tag for the
address (one call, no commit), waits until the dynamic group lists the address (`show object dynamic-address-group`,
every second for up to 20 seconds) and only then ends the device's open sessions (`clear session`), because a change of
a dynamic group may not end sessions that are already open, and a session opened before the group has the address would
stay allowed. The action counts as *enforced* only when DENIS has read the tag back from the firewall, the group lists
the address and the setup still holds. If the group does not list the address in time, the action is *unconfirmed* (the
tag stays, the sessions are ended once, and the next check confirms it when the group has caught up; that check ends the open sessions once more first, and since 4.6.0 it does so only while enforcement is switched on, DENIS is not being updated and this node is the leader: otherwise the action stays *unconfirmed* until a later check). A release removes exactly the tags of the action's record that the firewall
still lists, then reads back. A lost answer leaves the action *unconfirmed*; **Check now** or a release settles it (both
calls can be repeated safely). A release, a check and a re-registration read and write in the vsys the block was made in
(its record says which), and every read of the registered addresses names that vsys.

**Restarts.** Tags registered through the User-ID API are runtime data, not configuration. On one PA-220 with PAN-OS
10.1.14-h9 a registered tag was still there after a commit and after a full restart; other models and versions, an HA
failover and a dataplane restart are not tested. DENIS therefore checks the firewall regularly and after every restart it
sees. If a block's tag is missing, DENIS shows the action as unconfirmed and after a restart registers the tag again when your settings allow it.

**Limits.** The registered addresses of a firewall are shared by every source (VM monitoring, Panorama, other
integrations). A PA-220 and a PA-820 hold 1,000, a PA-850 2,500, a PA-3200 200,000 (Palo Alto's figures). DENIS refuses a
new block when the firewall is at 95 percent of its model's limit, and when DENIS itself already holds *At most this many
registered addresses* (default 200). Both are checked at the plan and again right before the register, while DENIS holds
the firewall's tag lock, and DENIS's share is also counted in the same database transaction that records the action, so
two blocks applied at the same moment cannot pass the limits together. Every DENIS connector of the same firewall address
and vsys counts as one: their blocks are DENIS's to each other, never foreign, never orphans. IPv4 only. A flow block (one source, one destination, one port) still needs a rule and
a commit: a dynamic group is a set of addresses and cannot express a single flow. **Block a connection, and every method that
commits (the static block and quarantine groups), says on its card in the Respond dialog and in the plan dialog that it needs a
commit and takes minutes on a PA-220, and points to *Block device* with the dynamic group (no commit, seconds) for fast
containment (4.2).** Since 4.11.0 *Block connection* carries "(commit, can take minutes)" in its name like the others. The
release of such an action needs a commit too and takes as long; the release dialog and the list of active responses say so
while the action is applied or removed.

**Residual risk.** A tag is a name: anyone with the API can register or remove `denis-blocked-<id>`. DENIS notices it on its
next check and never removes a tag it did not register. When DENIS finds its lost tag there again from someone else, the
action says so: it stays *unconfirmed*, is never confirmed by that tag, and its release removes nothing. A registration is
offered as DENIS's leftover (an orphan) only when an ended action's register went through and no release of that action
removed the tag afterwards; a tag that appears after DENIS's own release, or for an action that failed, is not DENIS's.
Two connectors of one HA pair under different addresses are not recognised as one firewall.

**The default method.** When the dynamic group is set, *Block device* and *Quarantine* preselect it in the Respond dialog,
Autopilot and Protect Me use it, and `denis nac selftest` tests it. The static group is offered second, labelled "(commit,
can take minutes)", and is used automatically only on an instance that has no dynamic group. It is never a silent fallback:
a failed block through the dynamic group is reported, and you choose the static path yourself. A release always uses the
method the action was made with.

**DENIS checks every minute (and after a restart).** An active action in DENIS's database is not proof of a block. Every
minute, and at once when the firewall's uptime shows a restart, DENIS reads the firewall's registered addresses for its
tags and checks the setup of the group again. All there: the action shows when it was last verified. A tag missing, or the
group or its deny rule changed: the action is shown as *unconfirmed* at once, written to the audit log and notified. With
*Register a tag again when the firewall lost it* (on by default) DENIS then registers a tag that went with a restart of the firewall again, at most three
times per action per hour, only while every safety check of a new block still allows the device (kill switch, lab
switches, protected addresses, Hands off), and only a read-back that shows the tag makes the action enforced again. It
does not count against the hourly limit (it is the same action). From 4.6.0 it also waits while DENIS installs an update
and until the new version is confirmed (a few minutes): the action stays *unconfirmed* with that reason, and the next
check after the confirmation registers the tag. The enforcement switch and this node's leadership are asked again right
before the register. A
changed setup is never "repaired" by DENIS: fix the group or the rule, and the next check confirms the action. When the
firewall cannot be read (also its security rules, for example without the Configuration permission), or DENIS cannot use
the connector (a deleted connector, an address the outbound policy refuses, no API key), nothing changes and the action
shows that DENIS could not verify, with the time of its last proof. Right before a re-registration DENIS reads the action
again: one released, expired or changed meanwhile is not registered again. An unchanged result is written to the action at
most every ten minutes, and a skipped re-registration is written to the audit log when its reason is new, at most hourly
otherwise.

**To end a block, release it in DENIS.** DENIS registers a missing tag again only when the firewall restarted after DENIS last
saw the tag there. Without a restart, or when DENIS cannot read how long the firewall is up, somebody may have unregistered
the tag on purpose: DENIS leaves it, shows the action as *unconfirmed* with that reason and notifies you (4.10.1; before, it
registered the tag again in both cases). Release the action, or plan the block again.

**The firewall's own timeout (4.3, opt-in, Experimental).** A tag registered without a timeout stays until it is
removed ("never expire" in `show object registered-ip`): if DENIS is not running when a block ends, the block stays until
DENIS is back (the expiry job then releases every overdue action within about half a minute of its start, and the
notification says "released N min late" when it ended more than 90 seconds after its end). With *Let the firewall remove
a timed tag by itself (experimental)* switched on in the connector, a block or quarantine through a dynamic group **that
has an end** registers DENIS's tag with PAN-OS's own timeout (`<member timeout="...">`): the duration plus 15 minutes. DENIS
still releases the action itself at its end and its record stays what counts; the firewall removes the tag on its own only
when DENIS could not. Details:

* Off by default, and off for connectors saved before 4.3. The plan dialog says when a block will carry the timeout, and
  the action's record and its steps say it ("timeout N s").
* A permanent action never gets a timeout. Neither does one longer than 30 days less 15 minutes: PAN-OS accepts at most 30
  days, and a shorter timeout would end the block before DENIS's end.
* **Extend** renews it: before DENIS moves the end in its record, it reads the firewall's registered addresses (the tag
  must be there and be DENIS's registration), registers the tag again with the new timeout (a second register replaces
  the timeout: observed on a PA-220, see below), and reads the tag back. If that is refused, or the answer is lost, the
  extend is refused and the action keeps its old end ("The end was not moved"). An action whose tag carries a timeout
  cannot be made permanent or extended past 30 days from now (the timeout cannot be taken off again): release it and
  block again.
* **The extend asks its own operation again (4.5.3).** The extend carries the journal entry it was started for and the action's
  claim generation. After the wait for the firewall's other writes and after the read of the registered addresses, and right
  before the register request, DENIS checks that the entry is still the open extend of this action and the claim unchanged; if
  an entry was settled or replaced (a second node, a new extend) or a release claimed the action, nothing is sent. A request
  that had already left cannot be withdrawn: the answer then says the firewall took the new timeout while the action moved
  on, DENIS keeps the earlier end and releases the address then. The simulated firewall holds a request between "applied"
  and "answered" in the tests for this; it has not been run on the hardware.
* A re-registration of a lost tag (the minute check) carries a timeout for the time that is left, under the same rules.
* An expiry that finds the tag already gone (the timeout fired, a restart) is a normal release: nothing is left to remove,
  and the read-back confirms it.
* What is tested: on a PA-220 with PAN-OS 10.1.14-h9 (D4 fixtures F6/F7, 2026-10-19) a tag registered with a timeout of 120
  seconds was gone after 130 seconds, and registering the same tag again with a timeout of 600 kept it past the first
  timeout. The list of registered addresses shows no remaining time, so DENIS cannot read a timeout back, only that the tag
  is there. DENIS's own path (register with the timeout, extend, a stopped DENIS during a short block) is checked against
  the simulated firewall only, and is **Experimental** until it has been run on the firewall; the validated table is not
  changed by it. Lab run to do: stop DENIS during a 5-minute block and see the tag vanish about 15 minutes after the end;
  extend a timed block and see the tag stay past the old end.

**Measuring the real time to block.** The time that counts is from the click on *Apply* until the device's traffic stops,
not the API's answer. DENIS records the moment the apply request arrived as the action's first step ("apply received", in
server milliseconds). Run `denis nac probe-listen --listen 0.0.0.0:8099 --log probe.tsv` on the DENIS server while the test
client calls `http://<denis>:8099/probe?seq=<n>` a few times a second (a small `curl` loop with a 0.2 second pause, or a
`curl.exe` loop on Windows): each line of `probe.tsv` is `server_ms`, the source address and the sequence number, on the
same clock. The time to block is the last probe request minus "apply received"; the time to flow after a release is the
first probe request after the release's start. `denis nac selftest` measures the same from the start of its own apply
(`--method address_group` runs the static path on the same instance for comparison).

## Quick setup with the static address group (fallback, about 20 minutes, plus the commits)

**What must be in the traffic path.** The firewall must **route or switch the traffic you want to stop** (the device sits
behind one of its interfaces and talks through it). The XML API cannot stop traffic that does not pass the firewall, and
two devices in the same subnet on one side of it never meet it. DENIS reaches the firewall's management address over HTTPS
from the DENIS server.

**Two things to know first.** Every change goes into the *candidate* configuration and counts only after a **commit**, which
takes seconds to several minutes on a PA-220; a block therefore takes noticeably longer than on other devices. And a normal
commit publishes *everybody's* pending changes, so DENIS commits only the changes of its own administrator account (the
*commit scope*, step 3).

1. **Hand-made objects and the deny rule** (once; DENIS never creates these). In the web interface:
   * *Objects → Addresses*: `denis-placeholder`, type IP Netmask, `192.0.2.255/32` (a documentation address that is never
     routed). A static group needs at least one member.
   * *Objects → Address Groups*: `DENIS-BLOCK`, type **Static**, member `denis-placeholder`. DENIS refuses a dynamic group
     or a group with no static member.
   * *Policies → Security*, at the **top**: `DENIS-BLOCK-deny`, source zone your inside zone, source address `DENIS-BLOCK`,
     destination zone any, destination address any, application any, service any, action **Drop** (or Deny), log at session
     end. Below your own rules that allow traffic this rule would do nothing, so it must be first.
   * Commit.
2. **The API account.** *Device → Admin Roles → Add* `denis-api-role`: in *XML API* enable **Configuration**, **Operational
   Requests** and **Commit**; leave **Commit for other admins**, Report, Log, Import and Export off; *Web UI* all off; *Command
   Line* None; *REST API* all off. *Device → Administrators → Add* `denis-api`: *Role Based*, profile `denis-api-role`, a long
   random password. In *Device → Setup → Interfaces → Management* (or the interface you use) add the DENIS server to
   *Permitted IP Addresses*; the list applies to every administrator, so keep your own addresses in it. Commit.
3. **The API key.** Create it with a POST that reads the password from standard input, so it is not in a URL, in your shell
   history or in the list of running processes. `fw.pem` is the certificate of the firewall's management interface, or of the
   CA that signed it (export it under *Device → Certificate Management → Certificates*):
   ```
   read -rs PW
   printf '%s' "$PW" | curl -s --cacert fw.pem -X POST 'https://<firewall address>/api/?type=keygen' \
        --data-urlencode 'user=denis-api' --data-urlencode 'password@-'
   unset PW
   ```
   The answer carries `<key>...</key>`. Paste it straight into DENIS (step 4); do not keep it anywhere else. DENIS sends it in
   the `X-PAN-KEY` header and uses the XML API only. (Do not skip the certificate check
   with `-k`: the password would go to whoever answers.)
4. **In DENIS:** *Network → Equipment → + Add a connector…* → *Palo Alto Networks PAN-OS*: **Base URL**
   `https://<firewall address>`, **vsys** (`vsys1` unless you use another), **Block address group name** `DENIS-BLOCK`, **API
   key**, **Never block these IP addresses** (the firewall's own addresses, the gateway and DENIS), **Scope commits to this
   administrator only (optional)** `denis-api` (always set it; a flow block refuses to run without it), **Quarantine address
   group name (optional)** (empty unless you built that group), and **Verify TLS certificate** (make the certificate
   trusted, or paste a self-signed one as PEM into **Pinned certificate**; untick it only in a lab). Press **Test connection**: it reads and writes nothing, and *Commit → Preview Changes*
   must stay empty.
5. **Settings → Response policy:** tick *Allow administrators to block devices from DENIS*. The block through the static
   address group (this step's first test) also needs *Allow Experimental connectors (lab use)*;
   quarantine through the static group additionally needs *Allow experimental actions (lab use)*. The flow block, ending
   sessions, the quarantine through the dynamic group and the block through the dynamic group are validated and need
   neither.
6. **First test, on a harmless device:** *Respond → Block device* for **5 minutes** on a test client behind the firewall.
   Expect a wait of up to a few minutes while the commit job runs (DENIS shows how long it took in the action's steps; *Monitor →
   Tasks* shows the job). Then the client loses its connection, `DENIS-BLOCK` holds an object `denis-<tag>-<id>` whose
   description starts with `DENIS managed; owner`, and at the end of the time (or on **Release**) the object is removed,
   committed and read back. Afterwards *Commit → Preview Changes* must be empty.

**What each action does and how it is verified.** *Block device* and *Quarantine* add and remove one address object in the
group, each with a commit; the action counts as enforced only when DENIS has read the **running** configuration back and found
the change. *Block flow* writes one deny security rule at the top of the rulebase (and its address and service objects) with
a partial commit of `denis-api`. *End sessions* runs `clear session` for the address and changes no configuration. **Extend**
adds time to what remains, or sets a new end counted from now ([how](../enforcement.md#active-responses)), and needs your password. A commit that is still running when DENIS stops
waiting leaves the action *unconfirmed*; **Check now** or a release settles it. When the firewall answers a commit with
"nothing to commit", DENIS reads the running configuration again before it calls the change published (4.6.1): if the running
configuration does not show DENIS's change (for example a partial commit for an administrator the change is not listed
under), nothing was published, DENIS undoes its own edits in the candidate configuration, and the block fails or the release
stays open; if it cannot read the running configuration, the action is *unconfirmed*.

**If something fails**

* *A refusal that another administrator has changes waiting:* without the commit scope DENIS refuses a full commit that would
  publish someone else's work. Set the scope, or commit or revert the pending changes first.
* *Authentication or permission errors:* the API key belongs to the account in *Scope commits to this administrator only*; the
  role needs XML API Configuration, Operational Requests and Commit; the DENIS server must be in the permitted IP addresses.
* *"The group has no static member":* the placeholder is missing, or the group is dynamic.
* *The block is enforced in DENIS but traffic still flows:* `DENIS-BLOCK-deny` is not first in the rulebase, or a Panorama
  pre-rule allows the traffic (DENIS cannot see Panorama's rules), or "rematch all sessions on config policy change" is off
  so that open sessions continue until they end (use **End sessions**).
* *A stuck or failed commit:* *Monitor → Tasks* shows the job. DENIS withdraws its own candidate edits when a commit fails.

## What DENIS can do on PAN-OS

| Action | What DENIS writes | What it does not do |
|---|---|---|
| **Block device** (dynamic group, the default when set) | DENIS's tag `denis-blocked-<id>` for the device's address, through the User-ID API. No commit. Ends the device's open sessions. | It never creates or edits the dynamic group or the deny rule, never registers or removes another tag, and never takes over a tag that was there before. |
| **Quarantine** (quarantine dynamic group, the default when set) | DENIS's tag `denis-quarantine-<id>` for the device's address. No commit. | It never creates an allow rule. What a quarantined device may reach is decided by your own rules for that group. |
| **Block device** (address group) | One address object for the device, added to the static address group you created for blocks, then a commit. Ends the device's open sessions. | It never creates or edits the deny rule that uses the group. |
| **Quarantine** (quarantine group) | The same, into a second static address group you created for quarantine. | It never creates an allow rule, and never edits your rules. What a quarantined device may reach is decided by your own security rules for that group (DHCP, DNS, NTP, a remediation server). DENIS does not check them. |
| **Block flow** (deny rule) | One deny security rule `denis-<tag>-<id>` for exactly one source host, destination host, protocol and port, placed at the top of the security rulebase and checked there, plus single host address objects (and one service object when a protocol or port is given) named from it, then a commit. | Only with the per-instance switch *Allow DENIS to create deny rules on this firewall*, and only with the commit scoped to one administrator. Deny only: no code path builds an allow rule. Never a network, a name or an address other than the two hosts. |
| **End sessions** (session clear) | `clear session all filter source <ip>` and `... filter destination <ip>`: at most two calls, never a call without a filter. | It cannot be undone. The device can open new sessions at once. It changes no configuration and needs no commit. **Completed** when PAN-OS accepted both calls (not an independent check that every session ended). When it accepted only one, the action is *unconfirmed* and says that some sessions may still be open (4.10.1). **Failed** when it refused both: nothing was closed, and DENIS does not read a refusal as "no open session". **Unconfirmed** when no usable answer came back. |
| Disable port | Not available: a firewall has no access port DENIS can switch off. | |

Every object DENIS makes carries `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` in its description. Text you typed as a reason is never sent to the firewall. DENIS deletes only objects that carry its own owner tag. An object with a DENIS-style name that does not carry the tag is never touched, and the action is refused.

## Block domain (4.5, Experimental)

Evidence labels for this section: **documented** (in the vendor's published pages), **best guess** (from the product or other people's code, not checked in a published page), **verified** (tried on real equipment, with the date). **Nothing in this section is verified**; it was built and tried against DENIS's simulated device only, so the action is Experimental and needs both lab switches.

**What DENIS writes** (method `url_category`): a **custom URL category** `denis-<tag>-<id>` of type URL List with the entry `name/` (and with *and below* also `*.name/`), or for a plain-HTTP address with a path `name/path` and `name/path/*` (best guess, from PAN-OS's URL category pattern rules, not checked on a firewall: an entry without the closing `/` also matches longer names such as `name.au`, and `*.name` is how PAN-OS writes the names below; a web address with a query, or with `*` or `^` in its path, is refused because PAN-OS reads those characters as patterns), its description carrying `DENIS managed; owner <tag>; ...`, and a **deny security rule** `denis-<tag>-<id>` (zone any to zone any, any source and destination, that category, action deny, log at session end) moved to the **top** of the rulebase and checked there, then a commit. Release deletes the rule and the category and commits. Needs *Allow DENIS to create deny rules* and the **commit scoped to one administrator**, exactly like the flow block, and follows the same commit and revert rules (DENIS undoes its own candidate edits when a step fails).

**What it does:** all devices behind this firewall are stopped from reaching the name. A plain-HTTP address with a path (`http://example.com/a/b`) becomes the entries `example.com/a/b` and `example.com/a/b/*` (best guess); an HTTPS path is never blocked.

**What it does not do:** PAN-OS sees the name in the HTTP Host header or the TLS server name; an encrypted server name (ECH) or a connection by address is not matched. Panorama pre-rules are evaluated first. **Unknown:** whether a custom URL category in a security rule needs a URL Filtering licence on the firewall (best guess: not, to be confirmed on a device). Takes a commit, so minutes on a small firewall.

**What we tried:** the fake firewall in DENIS's tests (create, read back from the running configuration, release, orphan removal, a foreign category or rule under the name refused). Nothing on a real PAN-OS.

## The commit model, and why it matters here

A change made through the XML API lands in the *candidate* configuration and does nothing until a commit publishes it. A plain commit publishes **everything that is pending, including other administrators' unfinished edits.** DENIS therefore treats the commit as the most important part of every action:

* **Scope the commit.** Under *Scope commits to this administrator only* enter the PAN-OS account that DENIS's API key belongs to. Every commit DENIS makes is then a partial commit of that account's own changes. A flow block (it writes a rule) **refuses to run without it**.
* **Without the scope**, block device and quarantine still work, the plan says that a full commit publishes everything pending, and DENIS **refuses** when it can see that another administrator has changes waiting (`show config list changes`, **[verify]**). Edits of DENIS's own account that an earlier commit did not publish show up the same way and hold back new blocks. They do not hold back the release of the action that left them (4.10.1): DENIS records the account its edits were listed under, and goes on when only that account is listed and the listed changes are about the objects of that action (as far as the firewall names them; best guess, not checked on a firewall). When the firewall does not name them, the release goes on only after a commit whose answer was lost. Naming the account in the settings avoids the question.
* **DENIS waits for the commit job** (up to three minutes, polling every two seconds, and never past ten minutes from the start of the action's run, whatever the firewall's answer times are) and records in the action's steps how long it took. A commit takes from seconds to several minutes on a real firewall.
* **A commit is never assumed.** The action is *enforced* only when DENIS has read the **running** configuration back and found the change in it. A commit that is still running when the wait ends, or whose answer was lost, leaves the action *unconfirmed* (the row stays active, and a later check or release settles it).
* **A commit the firewall refuses, or whose job finishes with anything but OK, publishes nothing.** DENIS then withdraws its own candidate objects, so nothing of it is left to be published by somebody else's commit. The action ends *failed*; if even the withdrawal is refused it ends *partial* and stays releasable.
* **One change at a time on one firewall (4.1.2).** A block, a release or an orphan removal holds the firewall for its whole run, commit included; another one waits up to two minutes and is then refused with nothing changed. So a commit never publishes another DENIS action's half-made edits. Ending sessions and reading do not hold it.
* **Half an action is never left in the candidate (4.1.2).** DENIS keeps a list of its own candidate edits while an action or a release runs. When a step is refused (a write, a delete of one of its objects, the commit) or an answer is lost before any commit was sent, it undoes exactly those edits, newest first: it deletes what it created and sets back what it deleted (a deleted or moved rule goes back to its place between the same neighbours, 4.10.1; when both neighbours are gone the action says so). It never touches anything it did not change itself in that run. A commit whose outcome is unknown keeps the edits, because that commit job may still publish them; the action is then *unconfirmed* and the read-back of the running configuration decides.
* **Releasing** commits only when the running configuration still holds something of DENIS's (or when an earlier commit of the action ended without a usable answer, because that job may still land). A candidate edit that never reached the running configuration is simply deleted. An object that is gone from the candidate but still in the running configuration is listed as a leftover too, and removing it commits (4.10.1).

## Setup

1. **Block group.** In PAN-OS create a **static address group** for DENIS's blocks (*Objects → Address Groups*) and a **deny rule** that uses it as source (or destination), at the top of the Security Policy. A static group needs at least one member, so put one placeholder address in the group (for example an address object for `192.0.2.255/32`, a documentation address that is never routed). DENIS refuses to use a group that has no static member or that is a dynamic group, and says so. DENIS never creates or edits this rule.
2. **Quarantine group (optional).** Create a second static address group, again with a placeholder member, and **your own security rules** for it: allow what a quarantined device needs (DHCP, DNS, NTP, the remediation server) and deny the rest. DENIS never creates these. Enter the group's name in *Quarantine address group name*. Leave it empty to switch quarantine off.
3. **API account.** Create an administrator for DENIS (a role-based or custom admin role) and generate its **API key**. The role needs the XML API for *Configuration* (read and write the objects and, for flow blocks, the security rulebase), *Commit* (and *Commit for other admins* is **not** needed), and *Operational Requests* (job status, clear sessions, `show config list changes`). Restrict the account's management access to the DENIS machine.
4. **vsys.** Name the vsys that holds the groups (PAN-OS always has at least `vsys1`).
5. *Network → Equipment* → **Palo Alto Networks PAN-OS** → **Add…**: base URL, vsys, block group name, API key, *Never block these IP addresses* (DENIS itself, the gateway, the firewall), *Scope commits to this administrator only* (the account of the API key), and optionally the quarantine group.
6. **Flow blocks:** tick *Allow DENIS to create deny rules on this firewall* only if you accept that DENIS writes security rules on this firewall. It is off by default, and DENIS will not create any rule while it is off; a rule it made before is still removed when its action is released. Turning it on needs your password again and is written to the audit log. A wrong deny rule can cut off traffic.

## How a flow block is shaped

The rule is `from any to any`, source `denis-<tag>-<id>-src` (a single `/32` address object), destination `denis-<tag>-<id>-dst`, application `any`, service `any` or the service object `denis-<tag>-<id>-svc` (TCP or UDP with the given port or range, or the whole port range when only a protocol is given), action **deny**, log at session end. The two host addresses alone make the rule exact, so DENIS does not look up zones or interfaces. In both directions, a second rule `denis-<tag>-<id>-r` swaps the two. ICMP is not built (PAN-OS matches it through an application); DENIS refuses a flow with ICMP and says why.

After creating the rule DENIS moves it to the top of the rulebase and reads the rulebase back: only DENIS's own rules (same owner tag) may stand before it. If it did not land at the top, DENIS removes it and the action ends *failed*. After the commit it checks the same thing in the running configuration, and that the rule's address and service objects still hold the two addresses and the port (4.10.1).

## What is verified

**On a real PA-220 (PAN-OS 10.1.14-h9), 2026-10-20:** *Test connection* (the dynamic group's match, the deny rule first,
the User-ID API allowed); *Block device* through the dynamic group in effect within 10 seconds, without a commit, released
in 8 seconds; *Block a connection* through the static deny rule with a commit, released early after about 2.5 minutes (the
commit). **Not tested on the firewall:** the block through the static address group, quarantine through the static group,
re-registering a lost tag on the hardware, HA, IPv6. In DENIS's own tests, against a simulated firewall: creating, finding by name, moving and deleting the rule, address objects and service; the quarantine move and restore; ending sessions; the partial and full commit and what each publishes; a slow commit, a commit that fails, a commit the firewall refuses, a commit that is still running or whose answer is lost (the action is *unconfirmed* and can still be released); a refused step after earlier steps (compensated, nothing left behind, or *partial* and still releasable); the opt-in, commit-scope and lab-switch refusals; orphans found by owner tag and removed only when they carry it.

**The blocks through a dynamic group (4.2).** Observed on one PA-220 with PAN-OS 10.1.14-h9, with a test tag that no group
matched (the simulated firewall answers in these shapes): a register answers success; a second register of the same tag
answers `status="error"` with the entry message `... already exists, ignore` (DENIS reads it as "the tag was already
there", never as its own); an unregister answers success whether or not the tag was there (so DENIS reads back before and
after); the list of registered addresses has the address, `from_agent`, `persistent` and the tags, and no remaining time;
the `X-PAN-KEY` header works for `type=user-id`; a member timeout works and a second register replaces it (DENIS sets one
only with the opt-in setting of 4.3, see "The firewall's own timeout"); the tag was still there after a commit and after a
full restart. In DENIS's own tests, against
the simulated firewall: register and release of exactly DENIS's tag, a tag already there refused and never removed, a tag
that appears between the plan and the write not taken over, another DENIS tag and foreign addresses as warnings, lost
answers on register and unregister, the setup check (missing group, static group, a match with more than the tag, no or a
disabled deny rule, an allow rule above it), the firewall's limit and DENIS's share, a firewall that does not page the list,
the connection test with its probe tag (one an earlier test left behind is removed first, and the static groups are checked as a block checks them, 4.10.1), orphans from ended actions.

Still **[verify]** for the dynamic group: the end-to-end time from the click to the blocked traffic, whether open sessions
are cut without `clear session`, the paging of `show object registered-ip` (`limit`, `start-point`; DENIS falls back to one
unpaged read), the XML form of `show object registered-ip all option count` (DENIS falls back to counting the list), the
least-privilege role (*User-ID Agent* alone for the tag writes), whether the group's match needs the tag object, IPv6
addresses, a dataplane restart, an HA failover, other models and versions.

Behaviours that are unproven vendor facts (marked **[verify]** in the code):

* `type=config&action=move&where=top` places a security rule first, and `type=config&action=get` on the rulebase lists the rules in evaluation order. DENIS checks the position after the move and removes the rule if it did not land at the top.
* A security rule with `any` as source and destination zone is accepted and matches the flow whatever zones the two hosts are in.
* `get` and `show` on an object that does not exist answer with success and an empty result, or with an error that says the object does not exist. DENIS reads both as "not there" and any other error as "cannot tell" (never as "absent").
* A static address group needs at least one member, and `set` at the group's `static` node merges one member without replacing the others. DENIS does not remove its own entry if it is the only member and tells you to add a placeholder.
* `show config list changes` lists the pending changes with the administrator who made each one. If its answer cannot be read, DENIS cannot tell whose changes a commit would publish: it refuses the action before it writes anything.
* A commit job ends with the result `OK`; any other result means nothing was published.
* A partial commit of one administrator publishes only that administrator's changes, including when those are objects that the rule refers to.
* `clear session all filter source <ip>` and `... filter destination <ip>` end the sessions of that address. PAN-OS may answer with an error when no session matches. DENIS then reports the action as failed (nothing changed) rather than completed.
* Whether sessions that are already open are cut by a new deny rule depends on the firewall's session rematch setting ("rematch all sessions on config policy change"). DENIS does not change it.
* Security rules match the addresses before NAT and the zones after NAT. A destination behind a destination NAT is matched by its public (original) address.
* **Panorama.** Pre-rules that Panorama pushes to this firewall are evaluated before the firewall's own rulebase, so they can still allow a flow that DENIS's rule denies. DENIS talks to the firewall, not to Panorama, and cannot see them. The plan says so for every flow block. Placing DENIS's rule in a Panorama device group is not built.
* The rule, address and service `description` fields accept the marker (well under their 1023 character limit).

## Limits

* IPv4 only.
* Traffic between two devices in the same subnet does not pass the firewall, and no rule on it stops it.
* Rule placement is the top of the local security rulebase only. No other anchor is offered, and shared or Panorama rulebases are not written.
* A deny rule for a flow in both directions is two rules (`denis-<tag>-<id>` and `denis-<tag>-<id>-r`).
* For the static group, the flow block and its objects, the marker in the description is what identifies DENIS's objects. A
  registered address has no description: there DENIS's own tag names and the action's record are what identify DENIS's
  registrations.

## Credentials

The API key is stored only in the encrypted secret store (`nac.panos.api_key`) and sent as the `X-PAN-KEY` header. It is never written to the ledger, the audit log or a notification. DENIS uses the XML API only, not the REST API: only the XML API has a commit and the operational commands DENIS needs.

## Existing instances

Instances from earlier versions keep working and nothing changes for them: the same block group, the same address objects (`denis-block-<ip>`), the same ledger rows, the same one commit per block. The old *Block…* request was retired in 4.7.0 and the old *Unblock…* in 4.9.0 (both answer `410 retired`): DENIS no longer releases a block they made; release it on the device, then close the record with *Resolved by hand…* ([Enforcement](../enforcement.md)). Records of the new actions are released through the action list.

## Configuration changes (4.6.0, Experimental)

Off until you tick *Tell me when a commit happens or changes wait for one (Experimental)* for this firewall. Every 15
minutes DENIS reads two operational `show` commands with the connector's API key (GET only, nothing is written):
`show system last-commit-info` and `show config list change-summary`. It says **that a commit happened** (between two
readings) and **whether changes wait for a commit** ("not committed since …", with a notice after the hours you chose).
It never says what changed or who committed: it keeps only a short fingerprint of the first answer and "empty or not"
of the second. Measured on a PA-220 with PAN-OS 10.1.14-h9 (verified); details, limits and what is still open:
[Configuration changes](../config-changes.md#palo-alto-commits-and-changes-that-wait-for-one).

## Details from the console

The console shows a short line under each field and a short note behind its (i). The full explanation of each field is here.

- **Scope commits to this administrator only (optional)**: The PAN-OS administrator account that DENIS's API key belongs to. When set, every commit DENIS makes is a partial commit of that administrator's own changes, so other administrators' pending changes are not published. Without it DENIS makes a full commit, which publishes everything that is pending. A flow block (deny rule) needs it.
- **Quarantine address group name (optional)**: The static address group you created for quarantine. DENIS moves a device into it and back, and nothing else: what the group may reach is decided by your own security rules. DENIS never creates an allow rule. Leave empty to switch quarantine off for this firewall.
- **Allow DENIS to create deny rules on this firewall**: Off by default. When on, DENIS can create one deny security rule per flow block on this firewall, at the top of the security rulebase, named denis-... and marked DENIS managed, and delete it again when the action ends. It never creates an allow rule and never uses any address but the two hosts of the flow. It needs the commit scoped to one administrator. A wrong deny rule can cut off traffic: switch this on only if you accept that.
- **Block dynamic address group name (no commit, recommended)**: The dynamic address group you created for blocks, with exactly one match: DENIS's block tag below. DENIS registers that tag for a blocked device through the User-ID API, so the group picks the device up in seconds without a commit; your deny rule that uses the group, at the top of the security rules, does the blocking. DENIS never creates or edits the group or the rule, and checks both before every block.
- **Block tag (DENIS's own)**: Leave it empty: DENIS fills in denis-blocked- and this installation's six-character tag when you save. Type the saved name, in single quotes, as the match of the dynamic group in PAN-OS. A name of your own must start with denis- (lower-case letters, digits and hyphens). DENIS never registers or removes any other tag.
- **Block address group name (static, with commit)**: Optional when the dynamic group is set. The static address group DENIS adds a device to, followed by a commit, which can take minutes. It is the fallback you choose explicitly.
- **Quarantine dynamic address group name (optional, no commit)**: The dynamic address group you created for quarantine, with exactly one match: DENIS's quarantine tag below. DENIS registers the tag for a quarantined device and removes it when the action ends, without a commit. What the group may reach is decided by your own security rules. DENIS never creates an allow rule. Leave empty to switch this off.
- **Quarantine tag (DENIS's own)**: Leave it empty: DENIS fills in denis-quarantine- and this installation's six-character tag when you save. Type the saved name, in single quotes, as the match of the quarantine dynamic group in PAN-OS.
- **Register a tag again when the firewall lost it**: On by default. DENIS reads the firewall's registered addresses every minute and right after it sees a restart. When the tag of an active block or quarantine is missing, the action is shown as unconfirmed at once, and with this on DENIS registers the tag again after a restart of the firewall, at most three times per action per hour, only while every safety check still allows the device, and writes it to the audit log. Off: DENIS only shows the action as unconfirmed and notifies you, as it always does when the tag went without a restart.
- **At most this many registered addresses**: DENIS refuses a new block or quarantine through a dynamic group when it already holds this many registered addresses on this firewall (default 200, from 1 to 1000). The firewall's own limit is shared with every other source (a PA-220 holds 1000); DENIS also refuses when the firewall is at 95 percent of it.
- **Let the firewall remove a timed tag by itself (experimental)** (4.3): Off by default. When on, a block or quarantine through a dynamic group that has an end registers DENIS's tag with the firewall's own timeout, the end plus 15 minutes, so the firewall removes the tag by itself if DENIS is not running at the end. DENIS still releases the action at its end. Extend renews the timeout first and is refused (the end stays) when it cannot. A permanent action, or one longer than 30 days, gets no timeout. Experimental: the timeout itself was seen working on a PA-220 with PAN-OS 10.1.14-h9, DENIS's use of it has not yet been run on a firewall (see "The firewall's own timeout").

- **Tell me when a commit happens or changes wait for one (Experimental)** (4.6.0): Off by default. Read only: every 15 minutes DENIS sends two `show` commands with the same API key, one for the last commit and one for the changes that wait for a commit, and says when a commit happened and whether changes wait for one. It never reads or stores the configuration, and never who committed. See [Configuration changes](../config-changes.md#palo-alto-commits-and-changes-that-wait-for-one).

## 4.5.0: checks, the dynamic group and commits

* **The vsys is recorded** for every method (before: only the dynamic groups); releases and read-backs go to the
  vsys the action was made in. An action made before 4.5.0 uses today's setting. Since 4.10.1 the search for leftover
  objects of ended actions looks in the vsys and the groups of today's settings and in those DENIS's records of this
  connector name (tested against a simulated firewall); of a vsys no record names, check
  for objects named `denis-...` yourself.
* **Several vsys are not checked on equipment.** The command that ends the open sessions of a blocked address names no vsys. On a
  firewall with several vsys that use the same private addresses it may also end sessions of that address in another vsys
  (best guess: not tried on such a firewall). They can be opened again there; the block itself stays in its own vsys.
* **A tag that comes back.** When the reconcile job finds DENIS's tag again right before it would register it
  (a restart refilling the table, an HA peer syncing), it is taken as DENIS's own registration: not registered twice,
  confirmed by the next pass and removed by the release. It is marked as someone else's (`lost_to_other`) only when
  another active action of this install accounts for it. A listing of a full page or more is checked address by
  address before an address counts as missing. An action marked by an earlier version whose own steps show DENIS's
  registration is released all the same.
* **The firewall's own timeout** is never replaced by a permanent tag: a timed registration whose record has no end is
  not registered again, and a row past its end is left to the expiry.
* **Rule methods** (flow, URL category): a rule still in the running configuration but no longer first, disabled or
  edited keeps the action active with a notice; a rule only in the candidate is "not committed yet"; only a rule that
  is gone in both closes the action. Only this install's own deny rules count above DENIS's rule.
* **Someone else's commit.** When DENIS's commit is refused after another commit (an administrator's, a Panorama push)
  already published DENIS's half-made change, the action stays open (unconfirmed) and its release commits the removal,
  instead of closing as "nothing was changed" (best guess on the timing; the check reads the running configuration).
* When the firewall cannot be reached to ask who has pending changes, the refusal now names the transport error.

## 4.10.1: what counts as gone

* **Address group (static):** DENIS's object in the running group with another address is a deviation; one that is only in
  the candidate configuration is "not committed yet"; only an object in neither closes the action.
* **Dynamic group:** a tag that is still registered while the group does not list the address, or while the deny rule no
  longer blocks, is a deviation. Only a tag that is not registered any more counts as lost.
* **Flow and web address blocks:** one of several rules missing from the running configuration is a deviation.
