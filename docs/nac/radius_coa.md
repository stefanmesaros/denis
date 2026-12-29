# Enforcement: RADIUS Change of Authorization / Disconnect, RFC 5176 (CoA)

Status: **Experimental.** Everything below was built from RFC 2865, 2866, 2869 and 5176 and checked against a fake access device on UDP in DENIS's own tests. It has never been run against a real wireless controller, switch, Cisco ISE, Aruba ClearPass or FreeRADIUS. Nothing here is listed as validated on hardware.

Lab use: ending a session (the pre-4.1 action of this connector) is allowed only while an administrator has switched on *Allow Experimental connectors (lab use)* under *Settings → Response policy*. It is the pre-4.1 "block" under a new name, so the second switch for new actions is not needed. Releasing always works. *End this network sign-in* is a new action, so it needs **both** switches: that one and *Allow experimental actions (lab use)*.

Besides this connector's own refusals, every action through it goes through DENIS's common guards before anything is sent: loopback, unspecified, broadcast and multicast addresses, DENIS itself, the gateway, and an address or MAC in an open `arp_conflict` alert are refused, and a list DENIS cannot read refuses the action.

**A protocol, not one vendor.** DENIS speaks to whatever already authenticated the session: a wireless controller, a RADIUS-fronted switch, Cisco ISE, Aruba ClearPass, FreeRADIUS, or anything else that implements RFC 5176.

## What each action does, and what it does not do

| Action | What DENIS does | What it does not do |
|---|---|---|
| **End sessions** (`radius_disconnect`) | Sends one **Disconnect-Request** over UDP to the access device that authenticated the session, and reads its answer. | It ends **one session** and leaves nothing on the device. The device may sign in again at once, and what the access device's own policy gives it then is not decided by DENIS. **It is not a block.** |
| **End this network sign-in** (`radius_disconnect_session`, since 4.10.0) | Sends one **Disconnect-Request** for **one recorded sign-in** of the device ([RADIUS accounting](../radius-accounting.md)) and then waits for the access device's own record of the end. See [below](#end-this-network-sign-in-one-recorded-session). | As above: one session, nothing stays on the device, not a block. Never automatic: no rule and no Autopilot uses it. |
| Block device | **Unsupported.** A RADIUS Disconnect ends a session. It is not a block. | |
| Block a connection | **Unsupported.** RADIUS cannot filter traffic. | |
| Quarantine | **Unsupported.** A CoA quarantine is applied again by the RADIUS server at the next sign-in. Real quarantine belongs in your policy server (ISE, ClearPass, FreeRADIUS). | |
| Disable port | **Unsupported.** RADIUS controls no switch port. | |

**The CoA-Request of RFC 5176 is not built.** It changes a session's attributes without ending it, for example to move it to a quarantine VLAN. The attributes that do that are vendor specific (Cisco `Filter-Id` and AV-pairs, Aruba and HPE VSAs), they need an ACL or VLAN that already exists on the access device, and the RADIUS server applies its own policy again at the next authentication. Building it here would put one vendor's connector under a "protocol, not one vendor" label. If you need it, it belongs in its own vendor connector, or in your policy server.

### There is nothing to roll back

A Disconnect has no undo and leaves no state on the device. So:

* its **durability is none**: nothing stays on the device;
* the record is closed as **completed** as soon as the access device acknowledges (Disconnect-ACK); there is no end time and nothing for the expiry job to do;
* a **release sends nothing** and has nothing to restore. On the action path a completed action cannot be released ("not active"). The old *Unblock…* request was retired in 4.9.0 (`410 retired`); a record of the old route is closed with *Resolved by hand…*, which sends no packet either.

## End this network sign-in: one recorded session

**Experimental, never run against real equipment.** With [RADIUS accounting](../radius-accounting.md) DENIS knows which session a device has on an access device. The button **End this network sign-in…** at a current sign-in in the device's window (*Network sign-ins*) opens the usual plan for exactly that session. The button is shown only when everything below holds and you may do it.

**When DENIS refuses (and sends nothing).** The check runs in the plan, again at Apply, and once more in the same step that marks the session right before the packet:

| Code | Meaning |
|---|---|
| `session_not_current` | The sign-in has ended, or the access device has not reported it within its time window; or the receiver is off or the source was removed. |
| `session_unclear` | Its records contradict each other (for example an Interim record of another device under the same number). |
| `session_not_this_device` | It is not tied by its hardware address to exactly this one device. |
| `session_incomplete` | The access device did not send a session number and a Calling-Station-Id that DENIS holds exactly as sent. |
| `nas_mismatch` | The connector's NAS address is not the access device that reported the sign-in. Behind a relay (for example FreeRADIUS) the NAS-IP-Address of the record counts, not the relay. |
| `session_changed` | Since the plan it became another session: another number, user, device or access device. |
| `disconnect_pending` | DENIS already asked for the end of this sign-in and that action is still open. |
| `protected_connector` | Its hardware address, user name, address or session number is on the connector's list of targets never to disconnect. |
| `session_needed`, `session_value`, `session_unreadable` | The request names no session, or brings a typed value; or DENIS could not read its own records. |

DENIS's common guards (the gateway, DENIS itself, the hands-off list and so on) apply as for every action.

**What is sent.** Acct-Session-Id and Calling-Station-Id exactly as the access device wrote them, NAS-IP-Address when the record has an IPv4 one, Event-Timestamp, and a signed Message-Authenticator. Two boxes in the connector's settings, both off by default, add the Cisco *audit-session-id* and the User-Name. The access device must find a session that matches all of them (documented: RFC 5176 section 3). The plan lists the attributes; it says that a User-Name is sent, never which.

**An acknowledgement is not proof.** After a Disconnect-ACK DENIS looks for up to 10 seconds for one of these, and only they make the action **completed**:

* the access device's own Stop record of that session, at or after the request (5 seconds of clock difference are allowed; up to 5 minutes when DENIS received the record after the request);
* a Start record of a new session of the same hardware address on the same access device after the request.

Otherwise the action is **unconfirmed**: "The access device acknowledged the request, but has not reported the end of the session yet." When the record arrives later, the action becomes completed by itself. If the access device goes on reporting the session, the action says so. After 10 minutes without proof the record closes as never confirmed. A Disconnect-NAK is **failed**, silence or an answer that is not genuine is **unconfirmed**; retries and answers are the same as below. A session that only went quiet, an access device that restarted, or a session DENIS itself closed as expired prove nothing. If the clock of the access device is more than 5 seconds behind, a new sign-in alone does not count as proof, and the action may stay unconfirmed: keep NTP on.

**A release sends nothing** and closes the record; the sign-in may then be tried again.

**Privacy.** The user name of the session is written to the audit log entry of the request (`nac.radius_coa.session_disconnect`) and nowhere else: not to the plan, the action's record, its steps or a notification.

## The other method has no session data, so the plan says what it sends

*End sessions* (`radius_disconnect`) uses **no RADIUS session data**, also when DENIS receives accounting. A Disconnect-Request has to name the session by an attribute the access device recorded, so DENIS names it by **one attribute**, the one set in the connector as the *session attribute*:

| Session attribute | Sent as | Where DENIS gets the value |
|---|---|---|
| `calling_station_id` | Calling-Station-Id (31) | the device's **MAC address**, written in the format set in *MAC address format in Calling-Station-Id* (`dash_upper` `AA-BB-CC-DD-EE-FF` by default, `dash_lower`, `colon_upper`, `colon_lower`, `dot_lower` `aabb.ccdd.eeff`, `plain_lower`). Use the format your access device records; it matches the attribute as it stored it. |
| `framed_ip_address` | Framed-IP-Address (8) | the device's **IPv4 address** |
| `user_name` | User-Name (1) | **you type it** (DENIS knows no user name for a device) |
| `acct_session_id` | Acct-Session-Id (44) | **you type it** (DENIS knows no accounting session) |

* A typed value is the action's `params.value` (API) and is sent exactly as typed. Without one, `user_name` and `acct_session_id` are **refused with the reason**, and nothing is sent. For `calling_station_id` and `framed_ip_address` an action from a device needs no typed value.
* Every packet also carries **NAS-IP-Address** (only when the connector sets one) and a **Message-Authenticator** signed with the shared secret. Nothing else.
* The **plan** lists exactly this: the Disconnect-Request, the access device's address and port, the attribute and its value, the NAS-IP-Address, the number of tries and the wait, and that nothing is left to undo. The shared secret is never shown.
* An access device that holds no session with that value answers with a Disconnect-NAK (`Session Context Not Found`, 503): the action then **fails** with that cause and nothing changed.

## Retries and answers

One UDP send, then at most **5** more tries of the **same** packet (the same Identifier: a retransmission, not a new request), each waiting at most **30 seconds** (the settings: *Retries* 0 to 5, *Timeout* 100 to 30000 ms). The wait is bounded and never open ended.

* **Disconnect-ACK**: the session was ended. Completed.
* **Disconnect-NAK**: the access device refused. Failed, with its Error-Cause in the message. Not retried. Since 4.5 a
  NAK with Error-Cause 503 (Session Context Not Found) that answers a **resent** copy is **unconfirmed**, not failed: the
  first copy may have ended the session and its answer was lost.
* **Signed answers** (since 4.1.3): when an answer carries a Message-Authenticator, it must match the shared secret, or the answer counts as not genuine (**unconfirmed**). An answer **without** one is accepted on its Response Authenticator alone, because many access devices do not sign their answers; so the signature check protects only against a forged signed answer. If your access device signs every answer, tick **Require a signed answer (Message-Authenticator)**: an unsigned answer is then treated as not genuine too. Since 4.1.4 DENIS also remembers, per connector, that the device has signed an answer: from then on an unsigned answer counts as not genuine without any tick, so nobody on the path can swap in an unsigned one. A device that never signs keeps working as before. If a device really stopped signing (new firmware, another device at the same address), tick **My access device stopped signing its answers**: unsigned answers are accepted again.
* **No usable answer after every try**, or an answer whose authenticator does not match the secret: **unconfirmed**. DENIS does not know whether the access device acted. A reply that fails the authenticator check is not read and not retried (it means a wrong secret, or an answer that is not from the configured device).
* Nothing is sent at all when the plan is refused, when a lab switch is off, or when the session value is missing.

**Each copy asks the gate first (4.6.0).** The first packet and every retransmission leave only with a ticket of the
gate's permit for that action, and the ticket asks again, immediately before the copy, whether this DENIS is still the
one allowed to act (the high-availability lease). If it is not, nothing is sent: before the first copy the action fails
with "DENIS sent nothing to the device"; between two copies it stops and is **unconfirmed**, because the first copy may
have ended the session. This
changes nothing else: the same packet, the same tries, the same answers (documented; checked by tests against the
simulated access device and by source scans, not on real equipment).

## Setup

1. On the access device enable **RFC 5176 Dynamic Authorization** (CoA / Disconnect) for DENIS's address, and note its listening port (UDP 3799, or 1700 on some) and the **shared secret** DENIS must use. The access device must accept Disconnect-Requests from DENIS **[verify per vendor]**.
2. Decide which attribute identifies a session on your access device: **User-Name**, **Calling-Station-Id** (a MAC address on most), **Acct-Session-Id** (the most precise, but DENIS does not know it) or **Framed-IP-Address**. Prefer `calling_station_id` or `framed_ip_address`: DENIS can take those from a device.
3. *Network → Equipment* → **RADIUS CoA** → **Add…**: the **NAS address** (a plain IP address, no host name), the **port**, an optional **NAS-IP-Address**, the **shared secret** (a sealed secret), the **session attribute**, the **MAC address format**, targets never to disconnect (DENIS itself, your management devices; MACs are compared whatever separator they use), a **timeout** and a **retry count**, and whether every answer must be signed.

## Orphans and the secret

A Disconnect creates no object on the access device, so there is nothing to list or remove. The **shared secret** is read from the encrypted secret store for the one action and never written to the ledger, the audit log, a step or a notification.

## What is verified

Only against the fake access device in `src/nac_radius_coa/orch_tests.rs` (and the authenticator tests in `src/nac_radius_coa.rs`, which check the HMAC-MD5 of RFC 2202 and a hand derived Request and Response Authenticator): the Calling-Station-Id in every format, the Framed-IP-Address, typed User-Name and Acct-Session-Id; refusal when DENIS has no value for the attribute, for a device with no MAC or no IPv4 address, and for a protected value; the plan's statement of what is sent; NAK with its cause, silence after the bounded identical tries, a lost first packet repeated, a reply with the wrong secret; a release that sends nothing; the secret in no row, step or audit entry; the lab refusals sending zero packets; every unsupported action refused with zero packets; only Disconnect-Requests ever built. **Not verified on any real access device.**

*End this network sign-in* (`src/nac_radius_coa/session_tests.rs`, `src/radius/target_tests.rs`, `src/radius/confirm_tests.rs`): the packet byte for byte against a reference computed outside DENIS, every refusal with zero packets, a session that changes between the plan and the Apply, every answer with and without the accounting record, the late record, the lost high-availability lease, the release, and that the user name is only in the audit log. **Not verified on any real access device**: whether it accepts these attributes together, whether it sends the Stop record after a Disconnect, and with which cause.

Behaviours that are unproven vendor facts (marked **[verify]**):

* Whether a given access device requires the Message-Authenticator (DENIS always sends it) and whether it accepts Disconnect-Requests for the attribute you chose.
* How a vendor writes Calling-Station-Id (hence the format setting) and whether it matches it case-insensitively.
* Whether an access device really drops the session on a Disconnect-ACK, and how long until the supplicant authenticates again.
* IPv6: NAS-IPv6-Address (RFC 3162) is not implemented, so the NAS-IP-Address is IPv4 only. Framed-IP-Address is IPv4 only.

## Limits

* Transient: it ends one session; the device may sign in again at once.
* One access device per connector instance.
* A MAC address in a format the access device does not recognise names no session; the NAK says so.
* To keep a client out for good, refuse it in the policy of your RADIUS server; that holds for a Cisco Catalyst 9800 wireless controller too (the [Catalyst 9800 connector](../nac/ciscowlc.md) also only ends a session and writes no block).

## Credentials

A single RADIUS shared secret (`nac.radius_coa.shared_secret`), in the encrypted secret store.

## Details from the console

The console shows a short line under each field and a short note behind its (i). The full explanation of each field is here.

- **MAC address format in Calling-Station-Id (dash_upper, dash_lower, colon_upper, colon_lower, dot_lower or plain_lower)**: How DENIS writes a device's MAC address into Calling-Station-Id when you end a session from a device. Your access device matches the attribute as it recorded it, so use its format: AA-BB-CC-DD-EE-FF is dash_upper (the default), aabb.ccdd.eeff is dot_lower. A value you type yourself is sent exactly as typed.
- **Require a signed answer (Message-Authenticator)**: Tick this when your switch or access point signs every answer with a Message-Authenticator. DENIS then treats an unsigned answer as forged, so nobody on the path can report a session as ended. Left off, an unsigned answer is accepted.
- **My access device stopped signing its answers**: Once your switch or access point has signed an answer, DENIS expects every later answer to be signed and treats an unsigned one as forged. Tick this only if the device really stopped signing (new firmware, another device at the same address): unsigned answers are accepted again until it signs one: the first signed answer after that unticks the box again (audited as `nac.radius.signing_resumed`). Pointing the connector at another access device, or removing it, forgets that the old one signed.
- **Also send the Cisco audit session id**: Only for *End this network sign-in*. Tick it when a Cisco access device answers that it does not find the session (Error-Cause 503). DENIS then adds the `audit-session-id` the sign-in was reported with, when there was one.
- **Also send the user name**: Only for *End this network sign-in*. Tick it when your access device wants the User-Name in a Disconnect-Request. DENIS adds the name the sign-in was reported with; a name longer than DENIS keeps in full refuses the action instead.
- **Also send the time (Event-Timestamp)** (4.10.1): Off by default. DENIS then puts the time into the ordinary Disconnect-Request too, so that somebody who recorded one cannot send it again later; it helps only when the access device checks the time (RFC 5176 section 6.3). A device whose clock is wrong ignores every request then, without an answer (the action stays *unconfirmed*), so set NTP on it and try one device first. *End this network sign-in* always sends the time.
