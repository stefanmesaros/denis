# MSP management

> Remote management of a customer master by its MSP is off until a customer administrator pairs with an MSP, and it is
> built so that the customer stays in charge. Keep it at the lowest level that does the job, and read
> [What an MSP can never do](#what-an-msp-can-never-do).

An MSP (a company that looks after networks for others) runs a master DENIS. Each of its customers runs a master of
its own, with its own agents in its own segments and zones. With MSP management a technician of the MSP opens the
customer's console from the MSP's console and works in it: the same pages, the same settings, the same
lists, as the customer sees them, in the customer's own version.

* **The customer's master is the authority.** It decides what a remote request may do, it keeps its own audit log, and
  it can cut the link at any time.
* **The customer connects out.** The customer's master dials the MSP's ingest address. Nothing listens at the customer,
  so it works behind NAT and firewalls.
* **Nothing is managed until a customer administrator says so.** They paste a link code the MSP gave them, compare the
  MSP's key fingerprint, choose a level and confirm with their password.
* **A customer that is offline cannot be changed.** The MSP still sees the mirror of devices and alerts (read only),
  which a pairing switches on (4.10.0) or `--report-to` sends. Nothing is queued.

## For customers

![The MSP management page of a customer console, linked at the level Read and write](img/msp-management.png)

### Pairing

**With an invitation (4.4).** Your MSP sends you a **link** (or a code that starts with `dml3.` or `dml2.`, or a QR code of the link) and
reads you **four words** by phone. Open the link in your DENIS console (sign in first if asked: the code is kept for this
browser tab): it lands on *Settings, MSP* with the code already in place and shows the consent page. **Type the four words**
the MSP read to you (the console shows none), check what they may do (the MSP's suggestion is filled in, you decide), type
your password and press *Allow "<the MSP's name>"*. *Not now* forgets the code and stores nothing. The words are a random secret the MSP made for this one invitation; they are in no code, link or record. The code
carries only a commitment to them, so your console can check what you typed against the code: a code that was changed on its
way (another MSP key, another link, another commitment) cannot match the words the real MSP read out, and a leaked code cannot be
claimed by anyone who did not hear them (the MSP allows five wrong tries and then revokes the invitation). The link works **once**, for **24
hours**. Without a link: *Start, I have a code from my MSP*, or paste the code under *Settings, MSP*. The code is in
the link's fragment (`#join=`), which no server, proxy log or Referer ever sees; the console moves it out of the address bar at
once. The invitation holds only a one-time token: your console's own relay token is handed out when the invitation is used,
not before, and an invitation that was used, revoked or has expired is worth nothing. A sentence that does not
match (wrong words, an expired or used invitation) stops before anything is stored. From a shell:
`DENIS_LINK_CODE=<code> denis msp-link connect --phrase "<the four words, typed>"` (without `--phrase` it only shows who the code
is from and stores nothing; for an invitation the fingerprint alone is not enough).
If the connection breaks at the very moment the MSP's console accepts the invitation, the invitation is used there and your
console has stored nothing: ask your MSP for a new one.

**The consent page (4.10.0).** One page, one confirmation, in this order:

* **The address this DENIS will connect to**, large (the host, the full address below it). It is the one thing in a code
  you can recognise yourself: your MSP's own domain. **The name** the sender gave itself is shown small and in quotes: a
  code can carry any name, so the name proves nothing.
* **The four words** your MSP told you.
* **What they may do**: *Read only*, *Read and write* or *Full*, with their suggestion ticked, the sentence of the chosen
  level below it, and *What each level means* for all three.
* **The mirror** box, not ticked (below).
* *More*: what the MSP may do with rules it sends, the long fingerprint, the code version and the expiry.
* *You stay in charge* (your audit log, Disconnect is one click), your password, *Allow "<name>"* and *Not now*.

The words are checked by this DENIS when you press *Allow* (the check needs the server; a wrong word stores and sends
nothing, `words_mismatch`). After *Allow* the page says what the words proved (*The words match: this invitation is
unchanged, address included* for a `dml3.` code) and turns into the status block: the link, the connection and the
mirror line, which goes from *starting* to *sending* within a minute.

**A private CA of the MSP (4.10.0).** When your MSP's address uses a certificate of its own certificate authority, the
invitation names that CA (its SHA-256 and the MSP console address that publishes it at `/tls/ca.pem`). After the words
matched, this DENIS fetches the certificate there, uses it only if its SHA-256 is exactly the one in the code, trusts it
for the pairing and keeps it with the link for every later connection and the mirror. If it cannot be fetched or does
not match, the pairing stops with `msp_ca_unavailable` and nothing is claimed: the same code works again once your MSP
fixed it. Before 4.10.0 the CA was not kept, so an MSP with a private CA could not be paired by an invitation. When the
claim does not get through at all, the message names the likely reasons: the name does not resolve from your network, a
firewall, or a certificate this DENIS does not trust (then your MSP sets its CA under *Addresses for invitations* and
makes a new invitation).

**The mirror is switched on with the pairing (4.10.0).** The pairing page has the box *Keep a copy of the device list and
alerts at the MSP (the mirror)*, not ticked since 4.10.1. If you tick it, your master sends its devices and alerts to the MSP it paired
with, over the same address and with the same token the pairing stored: no second token, no environment file, no start
option and no restart. The first copy (the whole device list as it is, and the alerts raised **from the moment you
paired**; alerts from before are not sent, your MSP sees them in your console over the link) goes out within a minute.
The status block under *Settings, MSP* then says *Mirror: sending* with the time of the last copy, or why it does not send
(see [The mirror's state](#the-mirrors-state)). From a shell the pairing takes `--mirror on|off` (the
output says which; the default is off since 4.10.1, and an API call without the field also leaves it off). The copy stays at the MSP when this DENIS is offline, and also after a Disconnect: that is the
point of the mirror, and the reason it is a consent of its own.

**What the four words cover (4.6.2).** An invitation code comes in two versions, and the console shows which one under
*Code* before you pair, and under *Paired with* afterwards:

* **`dml3.`** (from 4.6.2): the four words cover **everything in the code except its one-time token**: the address your
  master connects to, the private CA (its SHA-256 and where it is published), the MSP's name and key, the link and the
  invitation's expiry and suggestions. If the words match, the address is the one your MSP put in the code; a code
  with any of it changed is refused with the code `words_mismatch`, like mistyped words, and nothing is stored or sent.
* **`dml2.`** (4.4 to 4.6.1, and for a customer the MSP marked as running an older DENIS): the four words cover the MSP's
  key and the link, not the address. The console asks you to compare the address with the one your MSP reads out.

Your MSP's DENIS makes a `dml3.` code unless your master reported a DENIS older than 4.6.2 or your MSP asked for `dml2.`
(4.10.0; before, a customer whose version was not known got `dml2.`). Once this master paired with an MSP by a
`dml3.` code, an older code (`dml2.`, or a `dml1.` link code) of the same MSP or for the same link is refused here
(`code_downgrade`), also after a Disconnect and after pairing with another MSP (this master remembers its last 32
such pairings), and the MSP's console does not make one for you. **From 4.11.0 a DENIS pairs only with a `dml3.` code**
(in 4.10.1 that held for new installations): an older code is refused with `code_too_old`, in the console and from the shell. A link
that was made with one goes on working. **Also from 4.11.0 no new link goes to a plain `http://` address** (`msp_link_plain_http`,
except to this machine), with `--allow-plain-http` too; an older link like that keeps working and Health asks you to pair again. A DENIS older than 4.6.2 cannot check a `dml3.` code: its console says the code is
not valid (or, opened as a link, does not pick the code up). From 4.6.2 a code of a newer version than this DENIS knows is answered with *Update DENIS to pair with this
code* (`newer_code`).

**With a link code (`dml1.`; only on a DENIS older than 4.11.0 that was installed before 4.10.1).**

1. Your MSP gives you a **link code** (it starts with `dml1.`) and tells you its **key fingerprint** by phone or in
   person.
2. In your console open **Settings, MSP**, paste the code and press *Check the code*. The page shows the MSP's
   name, its address and the key fingerprint **read from the code**.
3. Compare that fingerprint with the one the MSP told you. If they differ, stop: somebody else may have sent you the code.
4. Choose the level (see below) and what the MSP may do with **rules it sends** (*Not allowed*, *Ask me*, the default, or *Take new rules at once; they arrive
   off*; see [Sending rules to customers](#sending-rules-to-customers)), tick that the fingerprints are
   identical, type your password and press *Pair*.

The MSP's key is pinned. From then on every request must be signed with it. The relay token inside the code is stored
sealed with this installation's secret key and is never shown again.

From a shell, without the console: `DENIS_LINK_CODE=<code> denis msp-link connect` prints the fingerprint and stores
nothing; run it again with `--fingerprint "<what you compared>"` to pair (`--level read|configure|full`, `--rule-push off|ask|accept`, `--replace` to pair
again). A running master picks the link up within ten seconds (a link paired in the console at once).

A new link starts at **Read and write** (`configure`). Enforcement boxes start **unticked**. Co-approval starts **off**.

### Levels

You choose what the MSP may do. The role the MSP gives a technician on its side can only narrow this, never widen it.

| Level | What the MSP may do |
| --- | --- |
| Off | Nothing. The mirror of devices and alerts (driven by the link, 4.10.0, or started with `--report-to`) also stops while the level is Off (4.6.2), and what happens while it is Off is never sent later. |
| Read only | Look at everything the console shows, except the accounts, the API and agent tokens and the sign-in policy (4.10.1). Optionally only some of your remote sites. |
| Read and write (`configure`) | Also see the accounts and tokens (never a secret), and change rules, policies, zones, integrations, alerts, incidents, reports, retention, notification channels, the settings of your sites and the update mode of your agents. Secrets can be written but never read. |
| Full | Also manage users who are not administrators, **create administrators**, issue agent tokens, **restart and update this master**, **read, store and delete the stored [configuration files](config-files.md) of your equipment, with the passwords in them** (4.11.0), and, only for the actions you tick, enforcement. Each of those needs a second-factor proof at the MSP from the last 10 minutes. |

**Enforcement boxes** (block device, block flow, quarantine, switch off port, end sessions) exist at Full only and are
off until you tick them. An MSP with a box ticked can cut devices and traffic off your network. Each action also needs a
connector set up under Settings, Response policy. You can tick only the actions your own account may take (4.10.1,
`enforce_right_required`); a box that is ticked already can stay, and unticking needs nothing. **Site limit** (Read only only): tick the sites the MSP may see; the
master's own site is hidden while a limit is on.

Lowering the level, ticking nothing, adding a site limit or blocking a technician takes effect at once and needs no
password. **Anything that gives the MSP more asks for your administrator's password in the same request.**

### What an MSP can never do

Remotely, at any level (the request is refused before it runs, whatever the MSP sends):

1. Read or change the link itself: the level, the boxes, the site limit, the blocked technicians, the pairing, the MSP key.
2. Read or change the audit log, shorten its retention, or change where it is sent.
3. Change, disable or delete your own administrators, or reset their passwords, second factors, passkeys or sessions.
   (Creating a new administrator is allowed at Full, is loud, and can wait for your approval.)
4. Sign in as one of your users, remove or set up anybody's authenticator or passkeys, or create API tokens. An account the
   MSP creates at Full, or whose temporary password it reset, belongs to the MSP only for as long as the MSP is
   connected at Full: it is **switched off** (not deleted) and its sessions end the moment you press Disconnect, unlink
   the MSP or lower the level, and it is listed under Settings, MSP with "Switch back on" (it asks for your password).
   One case keeps it on: when it is the last enabled administrator of the installation, because DENIS never locks you
   out of your own console. Disconnect, the level change and `denis msp-link off` then say so (`code`
   `msp_made_not_all_off`, a high notice "Accounts made by the MSP are still on"); create an administrator of your own
   and DENIS switches the account off within five minutes. An account that you had already switched off yourself when
   the link ended is left as it is, and switching it on again on the Users page is your decision. From 4.6.2 an account
   the MSP switches on again or gives a higher role is listed the same way (*switched on*, *role raised*), a new reset or
   switch-on by the MSP makes a listed account the MSP's again, and when one of your administrators switches a listed
   account on on the Users page it is yours and leaves the list.
   From 4.10.1 such an account cannot widen what the MSP may do (the level, the boxes, the pairing), approve the MSP's
   requests, or give accounts, passwords or single sign-on to others, also when somebody signs in with it here
   (`403`, `code` `msp_made_account`). If it is the only administrator you have, take it over on the server:
   `denis user enable NAME`. We recommend [co-approval](#co-approval-four-eyes) for every customer with Full.
5. Change single sign-on or any rule for signing in.
6. Change the TLS certificate, the listen addresses, the allowed hosts, the public address or the capture interfaces.
7. Download, upload or restore backups, export a tenant, erase data or switch demo mode. It may raise how many
   backups are kept, but never lower it (lowering deletes the oldest ones at once). In the same way (4.6.2) it may make
   a retention period (*Settings → Data retention*) longer, never shorter: a shorter one deletes the older history at
   the next clean-up (`403`, `code` `msp_retention_shorter`).
8. Give DENIS a way to change a switch, or take it away (4.6.2): adding, changing or clearing a switch's write
   community or SNMPv3 write user, removing a switch that has one, or giving it another address, is refused at every
   level (`403`, `code` `msp_switch_write`). Your administrator confirms "DENIS can no longer undo its own blocks on this
   switch"; the MSP never does. The MSP may still add switches DENIS only reads, and edit their other settings. The
   quarantine VLAN of a switch and its "tested" mark are part of the quarantine (4.10.1): changing them needs Full with
   the *quarantine* box and a fresh second factor (`403`, `code` `msp_enforce`, or `401`, `code` `msp_stepup_required`).
9. Read stored secrets, or move a secret between installations. (A stored [configuration file](config-files.md) is not in
   this list: at Full the MSP can download it, with every password it holds.) That includes pointing an integration at another
   address while keeping its saved key: the AI provider's local address, and a connector's address, must be sent with
   every credential again, or an administrator here does it.
10. Change where this master sends its data (`--report-to`, `--backup-upstream`), or, from 4.10.1, who scheduled reports
    are e-mailed to (`403`, `code` `msp_report_recipients`). Scheduled reports are also not sent through an e-mail channel
    the MSP added or redirected. Look once at the recipients you have now (*Reports*): the list may be older than this rule.
11. Anything served to somebody without a session (shared report links, phone approval links) and the operator pages.
12. Anything that would itself be forwarded over another management channel (one hop only).
13. Ask a device on your network what it is (Network → Equipment → **Add equipment** → *Find out*, new in 4.3). That request
    starts from your network and goes to a device address, so it is made only by one of your own administrators, never
    remotely and never with an API token.

14. Take back the rules it sent. (Your choice about which rules it may send is yours, but a technician with the administrator
    role, through a link at *Read and write* or above, may decline an offer and change that choice, with a fresh second factor for a more permissive one, and it is in your audit log; since 4.10.1 he can change it only while you have
    no enabled administrator account of your own; keep the link at *Read only* to keep every decision with your own people. See [Sending rules to customers](#sending-rules-to-customers).)

15. Change your service window or your list of technicians who may ask for host jobs, switch on "Looking after the computer"
    or its automatic restart, change the management address, or shut the computer down (4.8.0; see
    [Host jobs from the MSP](#host-jobs-from-the-msp)).

These stay with you so that you can always see what happened, take the access away and recover.

### Host jobs from the MSP

From 4.8.0 DENIS can look after the computer it runs on through the host helper ([Looking after the computer](host-care.md),
Experimental, off by default). Your MSP may ask for some of those jobs (installing security updates of the operating system,
restarting the DENIS service or the computer, the CPUs DENIS may use) only when **all four** hold:

1. the link is at **Full**;
2. the technician is on **your list** for this computer, for the **current** link (a list made for an earlier link counts as
   nobody, so unlinking or linking again needs no clean-up);
3. the technician confirmed their second factor in the last 10 minutes (as for every request of the class Admin; with
   co-approval on, it waits for your approval as usual);
4. your **service window** is open now: days of the week and hours of this computer's own time, for example Monday to
   Friday 22:00 to 04:00 (a window that runs over midnight belongs to the day it starts; a change to or from summer time
   is handled as in the update window). **No window means never.**

Set both in **Settings → This computer → Who may ask from an MSP → Change…**, at your own console only (with your password). A
technician is known by the number the MSP gives them; the editor offers the numbers and names your audit log saw. Every
change is audited (`host.service_window`, `host.msp_operators`) with the value before and after. The MSP can read the
window and the list (to know when to ask) but never change them, and never changes the switch "Looking after the
computer", the automatic restart, the management address or shutting the computer down. Outside the window the
technician sees the jobs and the lists, read only, with the sentence "Outside the customer's service window".

### Sending rules to customers

An MSP can send **one file of rules** (`denis.rules/1`, the file *Export rules* makes) to several of its customers. The MSP only
sends; **every decision is the customer's** (the one exception is a customer with no administrator of its own: see below).

![The customer's Rules page: an offer from the MSP that waits for a decision, and rules the MSP delivered, marked Managed by the MSP](img/rule-managed.png)

**What the customer decides** (Settings, MSP, *Rules from your MSP*). The choice is made **when the link is made**: the
pairing dialog (and `denis msp-link connect --rule-push off|ask|accept`) has a choice, and for a customer paired with an MSP the default is
*Ask me*. Afterwards it is changed by an administrator signed in on the customer's console, or by an MSP technician (see below):

| Choice | What happens |
| --- | --- |
| *Not allowed* | A push is refused, even as a check. Nothing is stored. |
| *Ask me* | The push waits as an **offer**. An administrator opens it on the Rules page, sees the plan of the import (new, already here, different, in conflict, refused, each with its reason), picks per rule and accepts, or declines. Every accepted rule arrives off. |
| *Take new rules at once; they arrive off* | New rules are taken at once and **arrive off**: the customer turns each on when ready. A rule that would **replace** one, or is in conflict, still waits as an offer: nothing is replaced silently. |

* **Who answers an offer.** An offer is answered by the customer: **accepting** is for the customer's own administrator signed in
  on the customer's console. Over the link no technician accepts it, whatever his role at the MSP (`403 accept_needs_customer`),
  as for lists. A technician who holds the **administrator** role on that customer, through a link at *Read and write* or *Full*,
  may **decline** an offer, and the audit names `msp:<MSP>:<technician>` (`rules.push.offered`, `rules.push.declined`; an accept by
  the customer's administrator is `rules.push.accepted` and `rules.import`). The same technician
  may change the choice above, and **making it more permissive** (Ask me, or take new rules at once) needs his fresh second factor from the
  last 10 minutes, as the password does for the customer's own administrator; a more careful choice needs nothing. A technician below
  the administrator role, and a link below *Read and write*, can do neither. **Taking back a delivery** stays with the customer's own
  administrators. To keep every decision with your own people, keep the link at *Read only*: at *Read and write* an administrator
  technician can allow the MSP to send rules to a customer.
  Since 4.10.1 he can do so only for a customer without an enabled administrator account of its own: otherwise every change of the
  choice over the link is refused (`403 customer_has_admin`), also a more careful one.
* **Raising the choice asks for the password.** In the customer's console, changing *Rules from your MSP* to a more permissive choice
  (*Not allowed* to *Ask me* or to *Take new rules at once*, or *Ask me* to *Take new rules at once*) asks for the administrator's password, like raising the access level;
  lowering asks for nothing.
* **The MSP is told.** The MSP's notification channels (through the delivery outbox) get one notice when a push is **delivered**,
  **offered** or **refused**, and one when the customer **accepts**, **declines** or **takes back** rules: counts and names, never a
  rule. The customer's answers travel with the next poll of the management channel (seconds). The customer's administrators get a
  notice (`msp_rules_offer`) when an offer arrives.
* **Their own group.** Delivered rules are shown in a group **"Sent by <MSP>"** inside the card *Your rules* on the Rules page, apart from the customer's own,
  each marked with who sent it (the MSP's name from the pinned link, never from a request). They can be switched on and off, looked at
  and deleted by the customer, but not edited in place. **Take back all** takes one delivery back: a rule it added is deleted, and a rule it only updated gets its earlier version
  again and stays on or off as it is now (4.10.1; before, such a rule was deleted too); the revision history of
  each rule is kept. A delivered rule runs like any rule.
* **Staged rollout.** A delivered rule arrives **off** and is never turned on by itself.
* **No enforcement.** A delivered rule never carries a response or an enforcement action: a file that has one is refused.
* **Fit for every customer.** A rule that names a device or a site by number is refused (numbers differ per customer); a zone is
  matched by its **name** (the zone of that name at the customer; none, or two, is a refusal). The MSP's console checks this before it
  sends anything to anybody; the customer checks again with its own zones and limits.
* **Roles.** The technician needs the **administrator** role on the customer at the MSP (the customer's rule routes are the
  administrator's) and the customer must have granted at least *Read and write*. A real push needs a second-factor proof from the
  last 10 minutes; a check needs the factor and a proof in the session. A customer whose master is not connected is answered
  *not connected*: nothing is queued.
* **Audit.** On the customer, a pushed import is written as `rules.import` by `msp:<MSP>:<technician>` (ids only), an accepted offer by
  the administrator who accepted it, with `push` and `managed_by`; offers, declines and consent changes are `rules.push.offered`,
  `rules.push.declined`, `rules.push.consent`. On the MSP, `msp.rules.push` per customer, with a short hash of the file and never its
  rules.

On the MSP's operator page, below the customers: **Send rules to customers**: choose the file, the customers and an optional note, **Check**
(nothing is sent or changed) and **Send**. **Send** is available only after a **Check** of exactly the file, customers and
note now chosen; a change to any of them asks for a new Check first (4.5). The answer has one line per customer. The same from the API:
`POST /api/operator/msp/rules/push` ([API](api.md)).

### Sending threat lists to customers

New in 4.5. An MSP can send the **definition** of a threat list (see [Threat lists](threat-lists.md)) to chosen customers: where it comes from
(a web address, a TAXII collection or a MISP feed), how it is read, what a match does, how often it is fetched. The list becomes a
**managed list** on the customer: the customer sees it, marked *Sent by <MSP>*, and cannot change its source. The same rule as for rules
holds: the MSP only sends; **every decision is the customer's.**

* **The consent is the one for rules** (*Rules from your MSP*: *Not allowed*, *Ask me*, *Take new ones at once*). *Not allowed* refuses a
  push, even as a check. *Ask me* keeps it as an **offer** under Settings, Data, Threat list sources, which an administrator of the customer accepts or declines (a technician with the
  administrator role may only decline it, exactly as for rules, and it is in the audit log). While
  the consent is *Not allowed*, an offer that still waits is not answered over the link; an administrator at the customer still may.
  *Take new ones at once* takes **new** lists at once (switched off); a change of a list the customer has **switched on** waits as an offer
  too, as a replacement of a rule does, so nothing changes in a list in use without the customer.
* **It arrives switched off.** Nothing is fetched until the customer switches the list on. A pushed list never allows an address inside the
  customer's network, never allows plain http, and cannot be set to block by itself: *alert* and *prepare a block for approval* can be sent,
  automatic blocking (Experimental) is the customer's own choice.
* **No credential, ever.** A definition has no field for a key, a token or a password, and one that has a field that looks like one is
  refused (`push_list_credential`) on the MSP's console and again at the customer. A web address with a query or a fragment is refused too,
  because a key in it would travel in clear (`push_list_url_query`). Keys and tokens belong in the credential, never in the address
  or the note: a definition's address and note are stored as they are, not sealed. The customer sets its own credential **by hand** on its Threat lists
  page; it is sealed on that installation, sent only to the list's address and never shown, exported, put in a support bundle or passed back to
  the MSP (the MSP is told only whether one is set). When a later push moves the list to **another server**, the credential that was set for
  the old one is removed and the list is switched off, so a credential entered for one server is never sent to another because an MSP asked.
* **What the customer can still do:** switch it on and off, set or remove the credential, refresh it, delete it. Not change the address, the
  action or the schedule. Deleting a list is the customer's alone: it is not reachable over the management link (the MSP takes back its own
  lists by key).
* **Idempotent.** Sending the same definition again changes nothing (`unchanged`); a changed one updates the list in place and keeps its
  switch, its credential and its entries. A list is matched by the MSP and the **key** the MSP gave it, never by name alone: another MSP's push
  with the same key is refused, and a list the customer made itself with the same name is refused (`push_list_name_taken`). A delivery that moves the list to another server is refused `push_list_busy` while a fetch of that list is running (send it again later).
* **Take it back.** The MSP that sent a list can take it back by its key: the list, its entries and its sealed credential are deleted at the
  customer, and an offer for it that still waits (a key that has only an offer takes the offer back) (also when the consent has been lowered
  meanwhile, because it only reduces what the MSP gave). A later push of the same key replaces a waiting offer. A rule that named the list keeps its
  condition, which then never holds; the rule editor says so. If the customer deletes the list itself, the MSP's record of it goes with it.
* **Tenants.** Nothing is shared between customers: a push reaches only the customers named in the request (1 to 50, each one the technician
  administers), and what it writes lives in that installation's own lists. The MSP holds no entries of a customer.
* **Matching stays at the customer.** The customer's master matches and raises the alerts, which name the list; the MSP sees them in the customer's
  console and through the relay as for any alert.
* **Audit.** On the customer: `threat_list.managed.push` (by `msp:<MSP>:<technician>`: key, list id, result), `.offered`, `.accepted`, `.declined`,
  `.revoke`, `.refused`. On the MSP: `msp.lists.push` and `msp.lists.revoke` per customer, with the key and a hash of the definition, never its address.
* **Roles.** As for rules: the administrator role on the customer at the MSP, a link at *Read and write* or above, a second-factor proof from the last
  10 minutes for a send and a take-back (a check and *What do they hold?* need any proof in the session). A customer that is not connected is
  answered *not connected*: nothing is queued.

On the MSP's operator page, below *Send rules to customers*: **Send a threat list to customers**: describe the list, choose the customers, **Check**,
**Send**, **Take back** or **What do they hold?**. From the API: `POST /api/operator/msp/lists/push`, `/revoke` and `/status` ([API](api.md)).

### Notifications

The MSP's acts are announced to every enabled notification channel at once (a channel's score filter does not hide
them), and written to the audit log as `msp.notified`: an account created, or a password reset, by the MSP; the level,
the boxes or the site limit changed (by either side); a request waiting for your approval; an enforcement request that was
carried out (since 4.11.0 not a plan, and not a request that DENIS refused). Every one of them is in the bell and in the audit log. The push to the channels is limited to five per
kind per ten minutes: the ones over the limit go to the bell only, folded into one row per ten minutes ("repeated n
times"), and are counted in the next message that is pushed. An administrator account created by the MSP is always
pushed. Since 4.10.1 an account promoted, enabled or linked to single sign-on by the MSP is announced the same way. If the link is cut while the MSP is creating an account, the account is switched off as soon as it is recorded.

Automatic enforcement that a technician switched on for a policy ends with the link too: it is removed when the MSP is
disconnected, unlinked or lowered below Full, so you have to opt in again yourself.

**Notification channels the MSP added or redirected** (4.6.1). At Configure a technician may add a notification channel
or change one; every alert and notice goes to a channel, so a channel the MSP **added**, or whose **destination** it
changed (the address, the recipients, the account), is announced at once and pushed ("The MSP added or changed a
notification channel", `msp_channel_made`), and listed under Settings, MSP. It is **switched off** (not
deleted) when you disconnect or unlink the MSP or lower the level to Read or Off, with a high notice "Notification
channels the MSP made were switched off" and the audit entry `msp.channels.disabled`; lowering from Full to Configure
keeps it. Switch it back on under Settings, Notifications (**Enable**): any edit of the channel by one of your own
administrators makes it yours (`msp.channel.vouched`) and it stays on from then on. The five-minute check switches off
such a channel that is still on while the level is below Configure. A change of only its name, score or wording is not
a new destination and is not recorded. If the list cannot be read, the channel a technician just added is switched off
at once (`msp.channel.unrecorded`).

**Pairing again** (4.6.2). Pairing with another link (*replace*: another MSP, or a new invitation) first ends the old
link as Disconnect does, with its audit entry `msp.disconnected`: the accounts the old MSP made are switched off and its
automatic-enforcement opt-ins removed, so nothing it made or switched on carries over to the consent you give the new
link. Pairing the same link again, or a link of the same MSP (the same address), keeps the technicians you blocked. A
rule a technician switched to automatic acts only under the consent of that technician's own MSP.

**A stop half way is repaired** (4.6.1). The level change, its audit entry (`msp.level.changed`, `msp.disconnected`,
`msp.unlinked`) and switching off what the MSP made are separate writes. The level is always written first, so the MSP
loses its access before anything else happens, and the change is recorded until every step is done. If DENIS stops in
the middle (a crash, a restart, a database error), it finishes the change at the next start and checks again every
five minutes: a lowering, a Disconnect or an Unlink is completed, a raise that was never written is dropped, and the
audit log gets `msp.link_change.repaired` (an audit entry written by the repair carries `"repaired": true`). A new
change made before the repair ran finishes the interrupted one first. The same
check switches off every account the MSP made that is still on while the level is below Full, whatever left it on. If
the list of accounts the MSP made cannot be read, DENIS says so instead of showing an empty list
(`made_users_unreadable` in `GET /api/msp-link`), never writes over it, and switches a new account the MSP makes off at
once (`msp.user.unrecorded`), because it could not be switched off later. This is documented and covered by tests; it
was not checked against a database that fails on real hardware.

### Co-approval ("four eyes")

Under *Approval by an administrator here* you can make the MSP's **enforcement requests and requests to create an
administrator** wait until one of your administrators approves them with their password. The MSP's request is answered
`202 awaiting approval`; the queue shows who asked, what and until when (10 minutes). Approving runs the stored request
through your console again, as the MSP's technician, with every check repeated against the level as it is *now*. Denying
throws it away. It is off by default; switching it off asks for your password.
A request too large to be kept for approval is refused (`msp_hold_too_big`, 4.10.1), never run without it.

### The mirror's state

The mirror is the copy of your device list and alerts kept at the MSP (`msp_relay`, the same data `--report-to` sends).
From 4.10.0 the management link drives it. Before every cycle (60 seconds, `--report-to-interval`) your master decides
where it sends:

1. **Started with `--report-to`** and its token: there, exactly as before. It is held while the link is off or names
   another address (`other_msp`, 4.7.0), and also while you switched the mirror off in the console (an administrator's
   *Off* is never overruled by a start option). A site limit does not hold it (as before 4.10.0; see below).
2. **Otherwise, a link at Read or above whose mirror is on**: to the link's own address, with the token and CA the pairing
   stored.
3. **Otherwise** nothing, and the page says why.

*Settings, MSP* shows one line *Mirror* with *Switch the mirror on* (your password: it gives the MSP more) or *Switch the
mirror off* (any administrator, no password, the next send is stopped). From a shell: `denis msp-link mirror on|off`, and
`denis msp-link status` prints a mirror line (as far as a shell can tell: it does not know the service's start options
or its last copy). `GET /api/msp-link` has the object `mirror` with `wanted`, `source` (`start_option` or `link`),
`state`, `reason`, `address` (scheme, host and port only), `last_ok_at`, `last_try_at`, `last_devices`, `last_alerts`,
`alerts_refused` (since 4.10.1: alerts the MSP answered it did not take, usually because it does not hold the device), `error` and `choice` (`on`, `off`, `absent`); `PUT /api/msp-link/mirror` takes `{on, password}`.

**When the MSP has no room for a device (4.11.0).** The MSP names the devices it did not take (a limit of devices or
sites). The customer's DENIS offers them again every cycle and reads its whole device list for it. Their alerts wait up to
a day for the device (counted again after a restart) and are then counted in `alerts_refused`; alerts of other devices go on.
Make room at the MSP to end this.

| `state` / `reason` | What it means |
| --- | --- |
| `off` / `mirror_off` | The mirror is off for this link: switched off, or never switched on. **A link paired before 4.10.0 has no choice** and the update does not start a mirror by itself: switch it on if you want it. |
| `waiting` / `first_cycle` | It will send within a minute. |
| `sending` | The last copy went out at `last_ok_at`. |
| `held` / `disconnected`, `unlinked`, `unreadable` | The link is off or was removed, or the link or the mirror setting cannot be read. |
| `held` / `other_msp` | `--report-to` names another address than the paired MSP. Remove `--report-to` from the service and the link sends to the MSP you are paired with. |
| `held` / `site_limit` | You limited the MSP to some sites (level Read). The mirror would copy all of them, so the link does not send (fail closed). A mirror started with `--report-to` is not held by a site limit and sends every site, as before 4.10.0. |
| `held` / `not_leader`, `process_disabled` | This node is not the active one; MSP management is off for this program (`--no-msp-management`). |
| `held` / `no_address`, `token_unreadable`, `plain_http` | The link has no usable address; the stored token cannot be read (pair again); the MSP's address is `http://` to another host (only with `--report-to-allow-plain-http`). |
| `failing` / `refused_token` | The MSP answered 401 or 403: it may have removed or suspended you. |
| `failing` / `msp_unreachable`, `msp_error`, `local_error` | The MSP could not be reached, did not take the copy, or this master could not prepare it. It tries again every cycle and nothing is lost: what was not sent goes with the next copy. |

Switching the mirror off works like the level Off: what is raised while it is off is never sent later, also not when
it is switched on again (it starts from that moment). Switching it on or off writes `msp.mirror.on` or `msp.mirror.off`
to the audit log (who, the link id), and `msp.paired` carries `mirror`. Over the MSP link the choice can be neither read
nor changed (*What an MSP can never do*, item 1). **Health** warns when the mirror is wanted but held for a problem
(`other_msp`, `site_limit`, `unreadable`, `no_address`, `token_unreadable`, `plain_http`) or failing for 10 minutes; off by
choice, the link off, another active node or `--no-msp-management` is no warning.

**Moving an existing `--report-to` set-up to the link.** Switch the mirror on in the console, remove `--report-to` and the
environment file with its token from the service, restart once. If the hand-issued token had another relay id than the
link, the MSP then has your site twice (the old copy stops updating): the MSP removes the old token
(`denis agent-token revoke`) and its site.

### Seeing and stopping it

* A **banner on every page** says *Managed by <MSP>*, the level and when the MSP last asked, with *View what they did*
  and *Disconnect*. A technician working in your console sees a banner naming themselves and the MSP.
* **What the MSP did** lists the audit entries the MSP caused: its changes (`msp.request`, one per written request,
  with the same request id as the handler's own entries, which carry the user `msp:<MSP>:<technician>`), refusals,
  blocked technicians, approvals, level changes, and one `msp.session.reads` summary per technician per five minutes with
  the number of reads (reads are summarised, not logged one by one).
* **Block this technician** stops one technician's requests. Technicians are identified by the number the MSP gives
  them, and the MSP states that number itself: blocking cannot stop an MSP that lies. Use Disconnect if you do not trust it.
* **DISCONNECT** (any administrator, one click, no password) sets the level to Off. The channel drops within seconds, the
  next request is refused. `denis msp-link off` does the same from a shell and works with the console unreachable.
  Bringing the MSP back needs an administrator's password. Since 4.6.2, Disconnect, Unlink and `denis msp-link off`
  also stop the mirror at once, without a restart: a master started with `--report-to` sends no devices and alerts to
  the MSP from the moment the change is recorded (it reads the link before each send), and the console's MSP page says
  *Not reporting*. Raising the level again, or pairing again after an Unlink (with the same MSP or another one), starts
  the mirror again **from that moment**: the alerts raised and the device changes made while the link was off are never
  sent, also not later. That part is lost to the MSP by design: switching the link off means the MSP is not told what
  happened meanwhile. The periodic full copy of the register (every six hours) then sends the devices as they are at that
  time. Since 4.7.0 the first device change after the link is on again starts a new run of revisions of the mirror
  ([Deployment](deployment.md#msp-live-devices-and-alerts-from-a-customers-own-master)), so an MSP that has no copy of
  the earlier ones does not ask for the whole register at that moment either. A master that relays with `--report-to` and was never
  paired is not affected. The link status (`GET /api/msp-link`) gives `relay_held`: `disconnected`, `unlinked`,
  `unreadable` (the link cannot be read, so nothing is sent until it can), `other_msp` (below, 4.7.0), `mirror_off`
  or `site_limit` (4.10.0, [The mirror's state](#the-mirrors-state)), or `null`.
* **The mirror goes only to the MSP the link is paired with (4.7.0).** A link code carries the MSP's address. While the
  link is paired with an MSP at another address than `--report-to` names (for example after an Unlink and a pairing
  with another MSP, with `--report-to` still naming the old one), the master sends no devices and alerts to the
  `--report-to` address: the log says once `MSP relay stopped (other_msp): --report-to names <address>, but this master
  is paired with the MSP at <address> (the address in its link code)`, `relay_held` is `other_msp` and `relay_addresses`
  gives `{report_to, paired}`, and the console's MSP page says *Not reporting* and names both addresses. The addresses
  are compared by scheme, host and port as written (`https://msp.example` and `https://msp.example:443/` are the same
  address; a host name and its IP address are not, and neither are an internal and a public name or two ports). **On
  the update to 4.7.0** this also stops a master that has always relayed to the same MSP under another spelling than
  the link code's (for example `--report-to https://10.8.0.1:9000` over a VPN against a link code with
  `https://msp.example:9000`): `--report-to` must use the same address as the pairing link. To relay again, start the
  master with `--report-to` set to the paired MSP's address exactly as the log and the console name it, or pair with
  the MSP `--report-to` names (a new link code made with `--url` set to the address the customer reaches). The alerts
  raised meanwhile are kept: they are sent to the paired MSP once `--report-to` names it (a pairing with the other MSP
  instead starts from that moment, as every pairing after a Disconnect or an Unlink does). A link paired without an
  address (the address is `--report-to` itself) is not compared. Documented and checked by tests against a simulated MSP
  on loopback.
* **Unlink** forgets the MSP completely (its key, the stored token, the blocked list), and the rule offers it sent that
  nobody answered. Pairing with another link does the same for the old link's offers: an offer is only ever shown and
  accepted under the link that sent it.
* `denis run --no-msp-management` (or `DENIS_NO_MSP_MANAGEMENT=1`) switches the whole feature off for the process
  whatever the console says: this master never connects out for it (pairing is refused too), and a console that is an MSP's never serves customers.
* **Health** warns when a link is on but this node is not the active node of its pair, or when this master has not
  reached the MSP for 10 minutes.

### High availability

Only the leader of a pair dials the MSP and answers its requests; the standby never does. A request in flight during a
failover fails and is retried by the technician. A customer refuses a request signed before it started (the replay
check); a clock that is set back after the start (a box without a real-time clock whose time was corrected late) no
longer makes it refuse fresh requests for the size of the correction. From 4.7.0 every change request (anything but a
read) that a customer accepted leaves a receipt in its database, which both nodes of a pair share: the same request is
not carried out a second time after a restart or after the other node took over. A request whose receipt cannot be
written is answered `503 msp_receipt_unavailable` and nothing is changed; the technician tries again.

A receipt proves that a request was **accepted**, not that its change was **made**: it is written before the request
runs, and a stop between the two (or just after the change) leaves no record of the result. A repeat of an accepted
request is therefore answered `401` with `code: msp_frame_already_accepted` and `result: unknown`, runs nothing, and
the sentence tells the technician to read the current value on the customer and, if the change is still needed, to
send a new request (a new request has its own number, so it runs). Every receipt, old or new, means "result unknown";
a receipt carries no result.

**Pairing.** An invitation is used up as soon as the MSP accepts it: if the answer is lost on the way, or the link cannot
be saved afterwards, the pairing says so and you need a new invitation from the MSP.

### Licensing

A master that is linked to an MSP needs no license of its own while the MSP's license is valid: Settings, License
shows **Licensed through <MSP>**. Every 15 minutes (and also when the level is Off) your master sends its MSP a number,
how many devices were active in the last 30 days, and gets a signed statement back that it is covered. Nothing about
your devices is sent. If the MSP cannot be reached the statement holds for 14 days. After that, or when you unlink, or
when the MSP ends the coverage, the console becomes a Community edition with a 30-day trial (the device list is not
shortened during it, a banner counts the days), after which the list is capped at 100; detection continues and your
data is kept. If you hold a license of your own, it is used and the MSP does not count your devices. Details:
[Licensing](licensing.md#msp-customers-covered-by-the-msp-license).

## For MSPs

### What you need

* The ingest listener of your master (`--ingest-listen`) reachable by your customers over **HTTPS** (a customer may use
  plain `http://` only with `--report-to-allow-plain-http`, for tests and trusted tunnels). The link code carries its address.
* `--public-url https://denis.msp.example`: the address of your own console, and what passkeys are bound to.
* A **portal domain** with a wildcard certificate and a wildcard DNS record, one address per customer
  (`acme.portal.example`), pointing to your console's listener. See the next section.
* Operators (technicians) with a **second factor** (an authenticator app or a passkey) for **every** operator who
  opens a customer, viewers included: opening a customer and every request after it need an enrolled factor and a proof in
  the current session. Make them under *Settings, MSP, Technicians* (4.10.0, see below) or with `denis operator add`.

### Set up this DENIS as an MSP (4.10.0)

*Settings, MSP* starts with a check list of what an MSP needs, in order, each line *Done*, *To do*, *Needs attention*
or *DENIS cannot tell*, with one sentence that says what to do: remote management on, the control store kept on disk,
a second step on your own account, the address customers connect to (the ingest listener: saved in *Settings, Capture*
and applied at the next start; "saved but not listening yet" means a restart is pending), that it does not share the
console's port, this console's address (`--public-url`), the names and the end date of the certificate DENIS itself
presents (compared with the console's address and the portal domain), the address put into invitations, the portal
domain (a domain shared with the console is never shown as done: it works and is less safe), the signing key and a
technician with a second step. `--public-url` and `--no-msp-management` are start options: DENIS says the line to set
and cannot restart itself with other options. Behind a reverse proxy DENIS does not present the certificate, so it says
it cannot tell.

*Test now* checks the address in invitations and the console's address from this server: it looks the name up and,
only when the name points to an address of this computer, makes a TLS connection to it and sends nothing more. When
the certificate that answers is the one DENIS itself serves, the line says *reached from this server*; another
certificate (a proxy in front) or a name that points elsewhere (a router, NAT) is *DENIS cannot tell*: DENIS sends
nothing outside this computer, so test from a customer's network. Only the saved addresses are ever tested. (documented
from the code: the self-test was run against two local test servers, not against a real MSP set-up.)

Not done by DENIS: the certificate, DNS names, the firewall and installing the service.

### Technicians (4.10.0)

*Settings, MSP, Technicians* is where the console administrator of the installation makes and changes the MSP's
technicians, without a shell and without a restart: add one (a password is made and shown **once**), choose which
customers they may open and with which role, disable or enable them, give them a new password, remove their second steps
(a lost phone), and delete them. *Add myself as a technician* fills in your own name: the technician account stays a
separate identity with its own password and second step, because the customer's audit log, block list and host-job
list name the technician, never your console account.

Who may do it: an administrator of the whole installation, signed in to the installation's own console with their own
account (not an API token, not a site administrator, not a technician working in the console, not another tenant's
console). What a change needs:

* Changes that **give** something (a new technician, a customer added or a role raised, enabling, a new password, removing
  second steps, deleting) need, in this order: an authenticator app set up on your own account, a code of it typed in
  this sign-in session in the last 10 minutes (the dialog *Confirm it is you* asks for it when needed), and your password
  in the same request. An account that signs in with single sign-on or only with a passkey gives a sign-in of the last
  10 minutes instead of the password. Passkeys cannot be used for this proof yet: set up an authenticator app.
* From 4.10.1 the authenticator app must be at least a day old for a change that gives (`msp_admin_factor_too_new`): somebody
  who took over a session or a password cannot set up an app and use it at once. On the first day, use `denis operator`
  on the host. Changes that take away, deleting a technician and removing a customer do not wait.
* Changes that **take away** (disabling, a customer removed or a role lowered) need none of that: taking away is never
  harder than giving.
* A technician's password is shown only over HTTPS or on the computer DENIS runs on, in one answer that browsers do not
  keep, and never in the audit log or a notification. A new technician has **no** role on your own console unless you
  choose one under *More*, and can open no customer until they have set up a second step on the operator page.
* A new password or removed second steps end the technician's sessions at once. Disabling signs them out at once.
* The last enabled technician who administers this installation (the role administrator on *this console*, needed for
  the customers list on the operator page) is not deleted: make another one first, or disable it. This guards against a
  slip only; it is not a guarantee (the role can be removed first, and you can always make a new technician).
* Every change is audited as `msp.technician.created`, `.access`, `.disabled`, `.enabled`, `.password_reset`,
  `.factors_reset` or `.deleted` under your name, and every change that gives is announced on every notification channel
  (`msp_technician_changed`), whatever the channel's filters. So is access given in the console from a customer's page
  or while a customer is added; taking access away, or lowering it, is not.

* An MSP that wants the host to stay the only root of trust starts DENIS with `--no-msp-console-admin` (or
  `DENIS_NO_MSP_CONSOLE_ADMIN=1`): every change on this card is then refused (`msp_console_admin_off`), the list can
  still be read, and Health says so (as information, not as a warning: it is the host's choice). It cannot be switched
  back on from the web. It also refuses the console changes of the customers (below); the operator page is not affected.
* What this cannot guarantee: an administrator who has no authenticator app yet can set one up with the password
  alone, and make technicians a day later. Health names such administrators while the installation has technicians
  (4.10.1), and DENIS announces every administrator's set-up or
  turning off of an authenticator app on every notification channel, so a stranger's set-up is seen at once. Set up
  your own authenticator app right after installing, and require a second step for administrators under *Settings,
  Sign-in security*. Turning your own authenticator app off needs a code of it or a recovery code (or a proof of it in
  this sign-in session), never the password alone, also on the *Users* page; without either, another administrator
  removes it, or the shell (`denis user reset-mfa`). An app this server can no longer open (its key was lost) is turned
  off with a recovery code, by another administrator or from the shell. Removing an administrator's app on the *Users*
  page, and making a user who has an app an administrator, are announced on every channel too.
* A technician made or given a new password here must choose a password of their own at the first sign-in on the
  operator page (4.10.0): until then every operator route but sign-in, sign-out and the password change answers
  `operator_password_change_required`, and nothing (no customer, no tenant) can be opened. The same holds since
  4.10.1 for a password of `denis operator add` and `denis operator reset-password`; accounts made before are not asked. The *Technicians* list shows who has not done it yet.

A change made with `denis operator ...` while DENIS runs is seen at the next request, without a restart (4.9.0: the
control store `control.db` is created at the first start).

### Where customer consoles are served: the portal domain

A customer console runs pages served by the customer's own master. If that master is ever taken over, those pages run in
your technician's browser. DENIS therefore recommends serving customer consoles on a **separate domain** from your own
console (`portal.example` next to `denis.example`), with:

* a **wildcard certificate** for `*.portal.example`. DENIS does not obtain certificates. Either give the console a
  certificate whose names include the console's own address and `*.portal.example` (`--tls-cert` and `--tls-key`, or
  *Settings, Sign-in & security, HTTPS certificate*; the generated local CA covers only the console's own names), or terminate TLS in a
  reverse proxy that holds the wildcard certificate and forwards the original `Host` header (see
  [Deployment](deployment.md#reaching-the-ui-securely-https-is-on-by-default));
* a **wildcard DNS record** `*.portal.example` pointing to that listener;
* the domain set under the operator page, *Portal domain*, or `denis msp portal --domain portal.example`.

A small MSP may use its console's own domain instead. DENIS then asks you to acknowledge the risk
(`denis msp portal --allow-same-domain`, or the checkbox on the operator page) and keeps what protection remains:
host-only `__Host-` cookies tied to the technician's session, a strict content policy and no cookie sharing. DENIS always
refuses a customer address that equals your console's address or lies under it, and refuses one on your console's
registrable domain unless the acknowledgement is set (a heuristic without a public suffix list). What no header can stop on
a shared domain: a hostile customer page may set a cookie for the shared parent domain (cookie tossing). Since 4.10.0
the console's session cookie and the technician's own operator cookie behind TLS are `__Host-denis_session` and
`__Host-denis_operator`, which such a cookie cannot set, replace or shadow (on plain HTTP they keep their old names and
this protection does not apply; [details](security.md#the-session-cookie-4100)). A separate domain is still the stronger
set-up: use one if you can.

### Adding a customer

**In the console (4.4; 4.10.0: without an operator sign-in).** *Settings, MSP*, *MSP customers*. Since 4.10.0 the console
administrator of the installation does this directly with the console session, under the same proof as the technicians
(an authenticator app on your own account, a code of it in the last 10 minutes, your password in the same request; the
dialog *Confirm it is you* asks for what is missing); the operator sign-in panel is gone. The same rules and the same
audit actions as on the operator page apply (`operator.msp.customer_add`, `.invite`, `.invite_revoke`, `.member_set`,
`.customer_update`, `.customer_remove`, `.defaults`, `.portal`, `.key_rotate`), with your console name as the actor and
`"via": "console"` in the detail; an invitation made here records `console:<your name>` as who made it. From the
console you also set who may open a customer (*Technicians*), suspend or resume it, remove it (typed name), set the
portal domain and rotate the signing key. The earlier link code, sending rules and sending lists stay on the operator
page. `--no-msp-console-admin` refuses these changes too. First
set the address your customers connect to and, if your agent listener uses a private CA, its SHA-256 and the address of this
console, which publishes the certificate at `/tls/ca.pem` (*Addresses for invitations*; they go into every invitation). The
customer's console fetches the certificate from that address after the four words matched and uses it only if its SHA-256 is
exactly the one in the invitation; the pairing and every later connection are then checked against that certificate alone. Then *Add customer*: the name, the customer's own console address (optional: used only
to make the link), the access level you suggest (*Read only* by default), what you may send as rules, and the technicians who may
open the customer.

**The dialog since 4.10.0.** *Add customer* shows three fields: the **name** (the only one you must fill), the **access
you suggest** (*Read only*) and a **note** only for you (never sent to the customer; *Note* in the row changes it). Under
*More*: the customer's console address (for a link they can click), the tick *This customer runs a DENIS older than
4.6.2* (it makes a `dml2.` code; without it the code is `dml3.`), the technicians who may open it (nobody is preselected
here; the list then says *No technician may open this customer yet*), the rules you may send, the customer id, its portal
address and the relay id. The address customers connect to is not in the dialog: it comes from *Addresses for
invitations*. When none is saved, *Add customer* first asks for it, filled in with a suggestion (the host of this
console's public address and the port DENIS listens on for customers); check the port when DENIS is behind NAT, save it
once (same confirmation), and the dialog opens. The result is shown once: the **four words** to read to the customer by phone (do not send them with the
link; they are shown only now and kept nowhere, so if they are lost make a new invitation), the **link**, the **QR code** and
the code, valid for **24 hours** and good **once**. Making an invitation changes nothing that already works: a customer that is
already linked keeps its link until the new invitation is used (it asks for *replace*), and an invitation that is never used,
expires or is revoked leaves everything as it was. The customers table shows each
customer's invitation (pending, expired, revoked), whether it is paired and when it was last seen, the level it reported, its
licence (covered, own, not covered) and its active devices (numbers only). *New invitation* revokes a pending one and makes a
new one; *Revoke invitation* ends it at once. The operator page keeps working as before.

**Waiting for the customer (4.10.0).** The invitation stays open in a panel: *1* the link (with *Copy* and the QR code),
*2* the four words to read out by phone, *3* the waiting line, which asks every 5 seconds while the panel is open and the
page is visible: *Waiting for the customer, 23 h left. Wrong words tried: 0 of 5*. It changes by itself to *Paired at 14:12
from 203.0.113.7. Waiting for its first connection*, then *Paired at 14:12 from 203.0.113.7. Level they chose: Read only.
Paired and connected. Waiting for the first devices and alerts*, and stops watching at *Paired. Devices and alerts arrive:
last copy 14:13*. It ends with *Somebody tried wrong words five times. This invitation is ended: make a new one and send
the link another way*, or *The invitation ran out*. *Paired* comes only from the MSP's own records (the invitation was
used and the customer's DENIS then connected), never from what the customer reports. The four words leave the page when
the invitation is claimed or ended and when the panel closes. The address after *from* is the one this DENIS's listener
saw the claim come from: behind a reverse proxy it is the proxy's, and it is never proof of who paired.

**One link always, a ready message and one command (4.10.0).** When this console has a public https address
(`--public-url`), every invitation also has a link to the **join page** of this console,
`https://<your console>/join#<code>`; the panel shows it as the link when you gave no address of the customer's own
console, and the QR code holds it. The code is in the part after `#`, which a browser sends to no server, not even to
yours. The join page needs no sign-in and holds no data of your installation: it shows your console's address large (the
customer sees *your* domain in the address bar before doing anything, which is the one check that helps against a false
invitation), *Copy code* with the three clicks to paste it (Settings, MSP management), and one field *Address of your
DENIS* that opens `https://<what they typed>/#join=<code>`. Nothing else names where it goes: no part of the page's own
address, no query and no header, so the page cannot send anybody elsewhere. The page makes no request at all (its content
policy says `connect-src 'none'` and `form-action 'none'`), sends no referrer and has no inline script; it is served on
your console only, never on a customer's portal address, and the MSP channel may never call it. *Copy message* copies a
ready text for the customer's administrator: what to do (open the link, or paste the code), and until when; it never
contains the four words. For a customer that has only a shell, *For a customer without a console* holds one command,
`DENIS_LINK_CODE='<code>' denis msp-link connect --level read --phrase "<the four words>"`, with the level you suggested;
the four words are not in it, the customer types them in place of the placeholder.

**What the customers list says (4.10.0).** One sentence per customer, from your own records only (the invitation, when
the customer last connected, when its devices and alerts last arrived); the overview carries it as `state`:

| `state` | Sentence |
|---|---|
| `invitation_pending` | Waiting for the customer (23 h left). Wrong words tried: 0 of 5. |
| `paired_not_connected` | Paired at 14:12 from 203.0.113.7. Waiting for its first connection. |
| `waiting_first_data` | Paired and connected. Waiting for the first devices and alerts (the first 3 minutes after the pairing). |
| `no_data` | Paired and connected, but no devices or alerts arrive. The customer's console says why under Settings, MSP management (the mirror may be off, or limited to some sites). |
| `older_customer` | Paired and connected. No devices or alerts: the customer runs a DENIS older than 4.10.0, where the mirror is set up by hand on its host (`--report-to`). |
| `receiving` | Paired. Devices and alerts arrive: last copy 14:27. |
| `stale` | Connected, but the last devices and alerts are older than 15 minutes. |
| `waiting_first_data`, `no_data`, `older_customer`, `receiving` or `stale`, without a connection for 10 minutes | Paired, but not connected since 14:27. Check that the customer's DENIS runs and reaches you. (4.10.1, on the console; `state` keeps its value, `online` and `last_poll_at` say it) |
| `invitation_wrong_words`, `invitation_expired`, `invitation_revoked` | The invitation ended (five wrong words, ran out, revoked). |
| `suspended`, `not_paired` | Suspended by you; never invited or connected. |

**What the customer says (4.10.0).** A customer on 4.10.0 or newer also says in each round of its connection what its
mirror does (the state and reason of its own Settings, MSP management: off, waiting, sending, held or failing, with the
reason such as switched off or limited to some sites). Where devices and alerts are missing or old (`waiting_first_data`,
`no_data`, `stale`), the sentence adds it, always labelled: *The customer says: mirror off (switched off)*. It is display
only: it never decides the state, which comes from your own records, and a customer can say anything there. It is kept in
the memory of the running program (the overview's `customer_says`), so after a restart it is back with the customer's
next connection; an older customer says nothing and an older MSP ignores it.

A row whose customer nobody may open says *No technician may open this customer yet*. The 3 and 15 minutes are best
guesses. From a shell: `denis msp customer list` has the columns *INVITATION*, *MIRROR LAST* and *STATE* (and *LAST POLL*,
when it last connected), and `denis msp customer status acme` prints the sentence with the records behind it (when and
from where it paired, last poll, last copy, version, note).

![Settings, MSP customers: the customers, their state, the level they reported and the active devices each one reports](img/msp-customers.png)

![The Add customer dialog](img/msp-add-customer.png)

![The invitation, shown once: the four words to read out by phone, the link and the code](img/msp-invitation.png)

From a shell, with the same effect:

```
denis msp defaults set --ingest-url https://msp.example:9000 [--ca-sha256 <hex> --ca-url https://msp.example:8443]
denis msp defaults show
denis msp customer add acme --name "Acme" --host acme.portal.example
denis msp customer invite acme [--replace] [--address https://denis.acme.example:8443] [--code dml3|dml2]
denis msp customer list
denis msp customer status acme
```

`denis msp defaults set` (4.10.0) saves the same three *Addresses for invitations* as the console, with the same rules
(https only, a private CA needs the address that publishes it); `--url` and `--ca-sha256` of `customer add` and
`customer invite` still override them for one invitation.

**Portal names (4.10.1).** A portal name a customer had while it was connected is never given to another customer, a tenant or
your own console, also after the customer was removed (`portal_name_used`): its pages ran under that name in your technicians'
browsers. The same customer can take its own name back; a customer that is removed and added again is a new one and needs a
new name. A name of a customer that never connected is free again.

`customer add` makes an invitation by itself from 4.11.0 on (`--invite` is still accepted and changes nothing). Before, it
printed the earlier `dml1.` link code unless `--invite` was given: a script that reads its output finds a `dml3.` code and
the four words now. If the customer already relays with `--report-to` and you reuse its relay id, that token is replaced when the
customer takes the invitation; give the management link its own id instead (`--relay-id acme-link`) so that both keep working.

Both print the four words, the long fingerprint, the code (and a link when `--address` is given).

**Which code (4.6.2; 4.10.0).** An invitation is a `dml3.` code, whose four words also cover the address in it, so the
customer is not asked to compare it. Since 4.10.0 that is also the case when the customer's version is not known (a new
customer, or one that never connected); before, such a customer got `dml2.`. A customer that reported a DENIS older than
4.6.2 gets a `dml2.` code by itself; for a new customer you know runs 4.4 to 4.6.1, tick *This customer runs a DENIS older
than 4.6.2* (`--code dml2`): then read the customer the address too (the invitation shows it). An older DENIS given a
`dml3.` code says the code is not valid, or does not pick it up from the link. In the API, `code: "auto"` keeps its name;
only its meaning for an unknown version changed. A `dml2.` code is refused for a customer that can check `dml3.` (`dml3_required`). The customers
table shows the version of each customer's latest invitation.

**The earlier code** is for a customer on DENIS 4.10 or older only: from 4.11.0 a customer pairs with an invitation (`dml3.`) and
refuses this one. On the operator page (`/operator.html`), as an administrator of the default tenant with a
second factor proven in the last 10 minutes: *Administer your customers, Add a customer* (the shell makes invitations only, from 4.11.0 on). It shows the **link code** once, and
the **key fingerprint**. Give the code to the customer's administrator (it
contains a secret), and **read them the fingerprint by phone or in person**: they compare it before they pair.
This code cannot name a private CA: use an invitation (`dml2.` or `dml3.`) for that. If the customer already relays with `--report-to` and you
reuse its relay id, no new code is made (its token is kept); give the management link its own id instead
(`acme-link`) so that the relay and the channel each keep their token.

Then give each technician a role on the customer (`denis msp customer grant alex acme editor`, or *Who may open it* on
the operator page): `viewer`, `editor` or `admin`. The role only narrows what the customer granted.

### Your license covers your customers

Every license can act as an MSP license; there is no separate edition. Your customers' masters that are linked to you
are covered by your license (they need none of their own) and their active devices are added to your pool: your own
active devices, your covered customers' reported numbers (numbers only: no device data) and your tenants'. Each
customer's number is on the operator page under *Customers*, with whether it is covered, has a license of its own
(then it is not in your pool) or is not covered. A customer's mirror (`--report-to`) is counted as the larger of the
reported number and the mirror's own count, and is not part of your own list. Over the cap, only your own list is
shortened (never below 100 devices); customers are never affected. An MSP on the Community edition cannot cover
customers. See [Licensing](licensing.md#msp-customers-covered-by-the-msp-license).

### Opening a customer

The technician signs in on your console (`/operator.html`) with password and second factor, sees the customers they may
open (online state, version, the level the customer last reported: display only), and presses **Open**. DENIS hands
the browser a single-use address on the customer's portal host (valid 60 seconds). That address first shows a page that says "You are opening the customer as the technician" and
waits for one click in the same browser (so a link sent to a colleague, or a forged request from another site, signs
nobody in). The click sets a `__Host-` cookie and shows the customer's console. The banner names the technician and the MSP.

If the customer's master is not connected, the technician sees a page saying when it was last connected, with a link to
the mirrored devices and alerts (read only). Nothing is queued.

**Two tabs.** A console tab works in the customer it was opened for. If the technician picks another customer in
another tab, the first tab's next request (a read too) is refused with `409 tenant_switched`: its dialogs close, its
refresh stops and a banner offers to reload it into the customer now picked. Nothing it still had on screen reaches the
other customer. When the technician works in no customer any more (signed out or back to the customer list in another
tab, the session ran out, the access was taken away), the tab is refused with `409 tenant_not_open` and never answered
from the MSP's own data; a tab of the MSP's own console is refused in the same way (`409 tenant_switched`) once a
customer is picked in another tab. (A client that does not send the tab's customer, such as a script, works as before.)

### Step-up

Admin and Enforce class requests (users, tokens, restart, update, enforcement, new administrators) need a
second-factor proof from the last 10 minutes. When it is stale the customer console shows *Confirm on your MSP console* and
opens your console's step-up page (`/operator.html#stepup=<customer>`) in a window of its own, where the
authenticator-app code or the passkey is checked. Passkeys therefore work: the ceremony runs on your console's own
address, never on a portal address. The proof lives in memory: a restart asks the technician to prove again.

### Keys, suspending, removing

* `denis msp key rotate` (or the operator page) makes a new signing key. Customers follow by themselves within 7 days
  (the old key signs a notice for the new one). `--revoke-old` deletes the old key at once: every customer has to pair
  again with a new code. Use it if the key may have leaked.
* *Suspend* (`denis msp customer suspend acme`) stops the customer's channel and refuses to open it. Since 4.10.0 it also
  refuses the customer's mirror: `POST /api/v1/msp-sync` answers 403 with the code `customer_suspended`, and the
  customer's console says *Mirror: failing. The MSP refused this DENIS*. Its copies are taken again after *Resume*. A
  mirror sent with a relay token of no remote customer (`--report-to` without pairing) is not affected. *Remove*
  forgets it, and with `--revoke-token` ends its mirror too.
* A technician who lost their phone: `denis operator reset-factors <name>`.

### What the MSP sends, and what comes back

The method, the path and query, four headers (`content-type`, `accept`, `accept-language`, `if-none-match`) and the
body, signed with the MSP's link key together with the technician's identity and role and the time of their last
second-factor proof. Browser cookies and `Authorization` headers never cross. What comes back: the status, the body and
at most six headers (`content-type`, `content-disposition`, `etag`, `cache-control`, `content-language` and, since
4.7.0, `x-denis-next`, which names the next page of a paged list such as the scanner findings). `Set-Cookie`, redirects and the customer's own security headers are dropped; the MSP adds its own (a
content policy that lets the page talk only to its own portal address, no framing, no referrer, `nosniff`, same-origin
isolation; only the portal's own page that asks before a customer is opened gives its address, to the portal itself).

A change that gets no answer within 30 seconds on the customer is answered `504 customer_timeout` with
`may_have_committed: true` and "The change may have been carried out: look before you try again": it may have run, and a
retry is a new request that runs it again. A request whose handler fails on the customer is answered `500
customer_error`; the customer's channel goes on. When the customer took a change and its answer never came back (the
connection broke, or it took longer than the MSP waits), the MSP's console answers the same: the error's code,
`may_have_committed: true` and `rid`, the request id that both audit logs have (4.10.1). The same holds for a rule or list push that gets no answer in time.

Limits: 2 MiB of request body, 16 MiB of answer, 40 seconds per request, 32 requests at a time per customer. Per
technician and customer: 20 requests a second sustained, 2 writes a second, and a five minute pause after 30 refusals from
the customer. On the customer: 60 writes and 20 Admin or Enforce requests a minute. Every change (`POST`, `PUT`,
`PATCH`, `DELETE`) is written to the MSP's audit log with technician, customer, request id and status, never bodies or
query strings. A refused request of a signed-in technician is written with its reason, at most once a minute per reason
and customer (no access, customer suspended, second step missing, too many requests, too large, a used or foreign
opening link); a request without a session names nobody and is not written. Reads are counted and summarised five
minutes after the first of them, and when the technician leaves; a restart of the MSP's DENIS loses the count of at most
those five minutes.

## How a request is judged

The customer's own console decides, reading the link settings again for every request (there is no cache, so the kill
switch is the next request). In order: the process switch, the link and its level, the blocked technicians, the class of
the route (every route has one; one that has none is refused), the technician's role, the step-up age for Admin and
Enforce, the ticked boxes for Enforce, the rate limits, the untouchable administrators, co-approval. Then the request runs through the console's
own handlers as the user `msp:<MSP>:<technician>`, under every check a local user is under. A remote request is never
treated as coming from the local machine.

## What is not possible

* A signature proves that the MSP's master asserted a technician's identity, not that a particular person sat at the
  keyboard. Your audit log proves the MSP asked.
* A customer that is offline cannot be changed, and requests are not queued.
* Customer consoles are not nested: an MSP cannot manage a customer that is itself an MSP's remote customer, and a
  reseller chain is not built.
* Large uploads (over 2 MiB) are refused: do them in the customer's own console. The one exception, from 4.11.0 on both
  sides, is a [configuration file](config-files.md) of up to 8 MB (8 MiB), one at a time for a customer; to an older customer it is
  refused with `413` and the `code` `upload_needs_newer_customer`.
* One MSP per customer, and only the customer's default tenant.
* AI assistants (MCP, Experimental) never go through the management channel. The customer's own administrator switches
  MCP on and makes the assistant's token at the customer's console; an assistant reads one customer per conversation,
  with that customer's token. A technician may read the MCP settings, list and check the call files and switch MCP off
  (level Admin), never switch it on or export the files ([AI assistants (MCP)](mcp.md)).
* The design's one-click "Allow management" for a customer that already relays with `--report-to` is not built: such a
  customer pairs with a new link code like any other.

## Versions

The customer serves its own console and runs its own API, so the MSP needs no knowledge of the customer's routes: a newer
MSP and an older 4.1 customer (or the other way round) simply work. Only the channel protocol is versioned (this and the
previous version are understood). A customer older than 4.1 has no management and keeps relaying to the mirror.

## Security notes

* **Portal names** (4.10.1). A console served on a portal address cannot install a service worker, and the browser is told to
  forget what the page stored when the technician leaves or the session ends. Give each customer a portal name of its
  own and do not use the name of a removed customer for another one. The MSP's password is never typed on a portal address.
* From 4.10.1 a customer's branding and logo, its license, the settings of the service probe and the agent updates are of
  the class Admin: the link needs the level Full for them.
* The number of requests that one management link may bring in a minute is limited, from 4.10.1 also of reading ones (`429`, `code` `msp_rate_limited`).
* The channel is initiated by the customer, signed by the MSP (Ed25519) with a replay window of two minutes, a nonce
  set, a body hash and a link id that must match. A frame that fails any of these is never executed. A change request
  also needs its receipt in the customer's database (kept for an hour), so it is accepted once, also across a restart and a
  change of the active node (the receipt proves acceptance, not that the change was made: see High availability).
* Every route of the customer's console has a class (Read, Configure, Admin, Enforce or Never); a completeness test
  fails the build when a route has none, and a route without one is refused at run time.
* Sealed secrets never leave the customer: no API returns them. Stored [configuration files](config-files.md) do leave when a
  technician with Full access downloads one: each download needs a second factor of the last 10 minutes and is in the
  customer's audit log before the file is sent.
* If the MSP's master is taken over, an attacker can do, to each customer, what that customer allowed, while it is online
  and within the rate limits, and every act appears in that customer's audit log and banner. The customer can disconnect locally and
  recover, because its administrators, sign-in policy, audit log and backups cannot be touched remotely.
* If a customer's master is taken over, it can lie to the MSP (as it always could) and serve hostile pages to the technician,
  which the separate portal domain, the `__Host-` cookies and the proxy's content policy contain.

See also [Security](security.md#msp-management) and [Deployment](deployment.md#msp-remote-management-of-a-customers-own-master).

## Commands

| Command | Where | What |
| --- | --- | --- |
| `denis msp customer add\|list\|remove\|set-hosts\|suspend\|resume\|grant\|revoke` | MSP | Customers, their addresses and who may open them |
| `denis msp key rotate [--revoke-old]` · `denis msp key show` | MSP | The signing key and the fingerprint customers compare |
| `denis msp coverage [--set FILE \| --clear]` | MSP | The vendor's certificate that your license covers your customers ([Licensing](licensing.md#msp-customers-covered-by-the-msp-license), 4.10.1) |
| `denis msp portal [--domain D \| --clear] [--allow-same-domain \| --no-same-domain]` | MSP | Where customer consoles are served |
| `denis operator reset-factors <name>` | MSP | Remove an operator's second factors |
| `denis operator require-factor [on\|off]` | MSP | Ask every operator for a second factor, also in the tenants of this installation (4.10.1) |
| `denis msp-link connect\|off\|status` | customer | Pair from a shell (`--mirror on\|off`, default off since 4.10.1), the kill switch, the state |
| `denis msp-link mirror on\|off` | customer | The mirror of devices and alerts at the MSP (4.10.0) |
| `denis run --no-msp-management` · `DENIS_NO_MSP_MANAGEMENT=1` | either | Switch the feature off for the process |
