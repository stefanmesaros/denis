# Syslog input

**Experimental** (4.8.0, off by default). DENIS can receive the log lines (syslog) that your switches, firewalls and Linux
hosts already send, keep them for a while, show them in a list, and raise an alert when equipment **reports** a burst of
failed sign-ins or a configuration change. Nothing was verified on real equipment yet: DENIS's own tests send lines from
127.0.0.1 only.

How sure each statement on this page is:

* **documented**: an RFC or a vendor document says so (named);
* **verified**: read in DENIS's source code, or checked by DENIS's own tests on 127.0.0.1; on real equipment only when the
  date, the device and the version are named (none yet);
* **best guess**: neither; it still has to be checked on the bench.

This page is about syslog **coming in**. Sending DENIS's own events out to a SIEM is the other direction and is described in
[Export & SIEM](export.md).

## What it is and what it is not

* **A line is reported, not observed.** A syslog line is what a sender *says*. DENIS did not see it on the network. So a line
  never adds, changes or marks a device in the inventory, never makes a device "seen", never completes a step of the setup
  guide, never counts towards a licence and is never the trigger or the target of an action (verified).
* **Only a recognised line can alert.** DENIS reads a small fixed set of line shapes (see *Recognised equipment* below). Only a
  line one of them read gets a kind (sign-in failed, sign-in succeeded, configuration changed, link up, link down,
  administrator rights used) and typed fields. Everything else is stored as an unread line: you can list, search and export
  it, and it is never judged (verified).
* **Two rules use it**, both Experimental: [`syslog_login_failures`](detection-rules.md#syslog_login_failures-sign-in-failures-reported-by-syslog-needs-the-syslog-input-experimental)
  (at least 10 failed sign-ins reported for one device within 5 minutes) and
  [`syslog_config_change`](detection-rules.md#syslog_config_change-a-configuration-change-reported-by-syslog-needs-the-syslog-input-experimental)
  (held until an administrator accepts it). Neither is ever a source of an automatic action: rule responses, automatic
  enforcement and Autopilot refuse it with the code `reported_evidence`. A person can still act from the alert by hand
  (verified).
* **Never an alert by itself:** an unread line, the syslog severity field (a sender can write `emerg`), one failed sign-in,
  link up and link down (they are stored and shown; port health over SNMP owns flapping), a line bound to no device, and a
  sender that stopped sending (that is a Health warning) (verified).
* **The sender's clock is not used.** The time in the line's header is stored and never used: RFC 3164 times have no year and no
  zone (documented) and equipment clocks drift. Every window and every "when" is the time DENIS received the line (verified).
* **The main installation only.** Hosted tenants have no receiver and their console says so; an agent does not receive or
  forward syslog in 4.8.0: equipment at an agent's site sends to the master (TLS is the sensible choice over a WAN) or to a relay
  that forwards (verified).
* **Not in 4.8.0:** DHCP, VPN, Wi-Fi association and firewall traffic lines, lines an administrator teaches DENIS to read,
  revocation lists for client certificates, RELP, and joining syslog link lines with port health.

## Setting it up

*Network → Log messages → Setup* (an administrator of the whole installation; before 4.9.0 this was *Settings → Integrations → Syslog input*, and `#settings/syslog-input` still lands on it). The tab *Messages* of the same page lists the lines for every signed-in person: they see the sites they may read, and user names only if they may see names (the rule of *Network → Sign-ins*). Everything is also in the
[API](api.md#syslog-input-over-tls-480-experimental).

1. **Choose the listen address.** It stays empty until you choose; the form suggests this computer's own address. Listening on
   every address (`0.0.0.0` or `::`) is accepted only when you tick *Listen on all addresses* (verified).
2. **Choose the transports and their ports.** UDP is on when you first switch the receiver on; TCP and TLS are off. The default
   ports are **5514** (UDP), **5514** (TCP) and **6514** (TLS; 6514 is the port registered for syslog over TLS, documented: RFC
   5425). Each is yours to change (1 to 65535). The TCP port and the TLS port must differ (both are TCP). A port that a
   listener of DENIS itself has (the console, the agent connection, the RADIUS accounting receiver on UDP) is refused with the
   listener named. A port below 1024 is accepted with a warning: the service is not given the right to open it, so the open is
   refused unless you grant it (verified in the service unit; DENIS does not add the right).
3. **List the senders.** Only listed senders are read (see below).
4. **Switch on.** Switching on asks for your password again; an account that signs in with single sign-on or only with its passkey is asked for no password and instead needs a sign-in of the last ten minutes. Switching off is one step without it.

Health then shows, for each transport, whether it listens. **A transport that cannot open its port stops alone; the others keep
receiving**, and DENIS tries again every 5 seconds (verified).

### Senders

A sender entry is an address or a network (at least /8 for IPv4, /32 for IPv6, never /0; at most 64 entries), the site it
belongs to, a name and a kind:

* **The equipment itself** (`device`): a line is bound to the device by the **sender's address** (exactly one device of the site
  holds that address now). The host name in the line is stored and shown but never used to bind, because the sender chose it.
* **A log server that forwards** (`relay`): the sender's address is the relay; a line is bound by the **host name in its
  header**, matched as DENIS matches names elsewhere (a full name exactly, or a short name that is unique on both sides).

The most specific entry that contains an address wins, so entries may nest; the same network twice is refused. A line from an
address that is not listed is dropped **before one octet of it is parsed** and before a TLS handshake starts; DENIS counts it and
shows the last eight such addresses in Health (verified). An entry can be marked **TLS only**: its UDP and plain TCP lines are
dropped and counted.

A line that matches no device, or more than one, is stored with no device and counted; Health says when more than half of a
sender's lines match none. A device that is a member of another is replaced by its primary. The binding says which device held
the address **when the line came**; it is never revised later (verified). A spoofed datagram from inside a listed network can be
bound to any device of that network: this is why nothing here acts on a line.

## The three ports, and the redirect from 514

Many devices can only send to port 514. Port 514 is below 1024, so DENIS does not open it. Redirect it on the DENIS computer to
the port DENIS listens on. **The redirect changes only the destination port; the sender's address stays**, so the sender list
and the binding keep working (documented: nftables and iptables `redirect` are destination NAT; best guess that it is right on
your distribution, check with `logger` below).

```
# nftables (UDP 514 to 5514; repeat with tcp for TCP)
nft add table ip denis_syslog
nft 'add chain ip denis_syslog pre { type nat hook prerouting priority dstnat; }'
nft add rule ip denis_syslog pre udp dport 514 redirect to :5514

# iptables
iptables -t nat -A PREROUTING -p udp --dport 514 -j REDIRECT --to-ports 5514
```

Make the rule permanent in the way your distribution does it. The alternative is a relay: a Linux host with rsyslog that
receives on 514 and forwards to DENIS.

To test, from any Linux host (documented: util-linux `logger`; `-T` is TCP):

```
logger -n <address of DENIS> -P 5514 -d "denis test"
logger -n <address of DENIS> -P 5514 -T "denis test"
```

The line shows in *Syslog lines* at once if the sender is listed. The console's *Test lines and sender settings to copy* shows
the same with your address and ports filled in.

## How lines are read

* **Framing** (documented: RFC 5426, RFC 6587, RFC 5425): over UDP one datagram is one message. Over TCP a frame is *octet
  counted* (`LEN SP MESSAGE`) when the first octet is a digit and newline-ended otherwise (a NUL also ends one). **Over TLS only
  octet counting is accepted** (RFC 5425): a TLS frame that starts otherwise closes the connection. Set octet counting on the
  sender (rsyslog: `TCP_Framing="octet-counted"`).
* **Formats:** RFC 5424 and RFC 3164 as senders write it. DENIS stores the header fields (facility, severity, host name, app
  name, process id, message id) cut to RFC 5424's lengths and, for a recognised line, the typed fields.
* **Bounds** (verified, `src/syslog_in/limits.rs`): at most 8,192 octets of a message are read and at most 1,024 characters are
  stored (a longer line is marked cut); a TCP frame that announces more than 65,536 octets closes the connection; at most 64
  TCP connections and 64 TLS connections, 8 per address, and one sender entry at most half of them when several are listed; 10 minutes idle closes a TCP or TLS connection (30 seconds for one that has sent nothing yet, while at least half of its entry's connections are open); a sender entry may send
  1,000 lines a second (a burst of 4,000) and the whole receiver 5,000 (20,000). **Over the budget UDP lines are dropped and
  counted; TCP and TLS are slowed** (the sender's own buffer holds the lines), so choose TCP or TLS for a busy firewall.

## Recognised equipment

Seventeen declarations read these line shapes. Each says how sure its author is, separately for the **message name** (the
`%FACILITY-SEVERITY-MNEMONIC` identifier or the field name) and for the **text** around it. **Nothing is verified**: no line has
been read off real equipment yet.

| Equipment | Line shape | Kind | Name | Text |
|---|---|---|---|---|
| Cisco IOS, IOS XE | `%LINK-3-UPDOWN: Interface X, changed state to up/down` | link up, link down | documented (Cisco system message guides) | best guess |
| Cisco IOS, IOS XE | `%LINEPROTO-5-UPDOWN: Line protocol on Interface X, changed state to ...` | link up, link down | documented | best guess |
| Cisco IOS, IOS XE | `%SYS-5-CONFIG_I: Configured from ... by ...` | configuration changed | documented | best guess |
| Cisco IOS, IOS XE | `%PARSER-5-CFGLOG_LOGGEDCMD: User:... logged command:...` (the command is never stored) | configuration changed | documented | best guess |
| Cisco IOS, IOS XE | `%SEC_LOGIN-4-LOGIN_FAILED: ... [user: ...] [Source: ...]` | sign-in failed | documented | best guess |
| Cisco IOS, IOS XE | `%SEC_LOGIN-5-LOGIN_SUCCESS: ... [user: ...] [Source: ...]` | sign-in succeeded | documented | best guess |
| MikroTik RouterOS | `login failure for user X from A via V` | sign-in failed | best guess | best guess |
| MikroTik RouterOS | `user X logged in from A via V` | sign-in succeeded | best guess | best guess |
| MikroTik RouterOS | `<interface> link up` and `link down` | link up, link down | best guess | best guess |
| MikroTik RouterOS | `... changed by X`, `added by X`, `removed by X` | configuration changed | best guess | best guess |
| FortiGate | key=value, `type="event" subtype="system" action="login" status="failed"` or `"success"` | sign-in failed, sign-in succeeded | documented (Fortinet log reference) | best guess |
| FortiGate | key=value, `type="event" subtype="system" action="add"/"edit"/"delete"` with `cfgpath` (`cfgattr`, what was set, is never stored) | configuration changed | documented | best guess |
| Linux (OpenSSH) | `Failed password for [invalid user] X from A port P` | sign-in failed | documented (OpenSSH source) | best guess |
| Linux (OpenSSH) | `Invalid user X from A` | sign-in failed | documented | best guess |
| Linux (OpenSSH) | `Accepted <method> for X from A` | sign-in succeeded | documented | best guess |
| Linux (sudo) | `pam_unix(sudo:auth): authentication failure; ... ruser=...` | sign-in failed | documented (PAM and sudo output) | best guess |
| Linux (sudo) | `X : TTY=... ; PWD=... ; USER=... ; COMMAND=...` (the command is never stored) | administrator rights used | documented | best guess |

Things to know:

* Cisco `SEC_LOGIN` lines appear only when the device is told to log them (`login on-failure log`, `login on-success log`;
  documented). A stack member or some IOS releases write a different severity or a switch number inside the name
  (`%LINK-SW1-3-UPDOWN`): such a line is **not read** and is stored as an unread line (verified).
* A user name in a failed Cisco sign-in is kept only when it looks like a user name (letters, digits and `._@-$`, at most 64);
  Cisco writes what was typed into the name box, so it can be a password. Anything else is stored as `[unknown user]`. The same
  for the user of an `invalid user` line in `sshd` (verified).
* The FortiGate and MikroTik wording differs between releases. Until a line from your equipment has been read, treat a
  silent rule as "nothing matched", not "nothing happened".
* An `sshd-session` app name (OpenSSH 9.8 and later) is read like `sshd` (verified in the tests).
* An `sshd` sentence counts only at the start of the message: a user name a stranger typed cannot say that somebody
  signed in (4.10.1, verified in the tests).

## TLS and certificates

TLS is switched on separately (default off). It is **RFC 5425** syslog over TLS: TLS 1.3 and 1.2 only, octet-counted framing
only, no session resumption (documented). The sender is still judged by its address first, before any handshake starts.

* **Which certificate DENIS presents.** *The console's certificate* (the default): the one the console serves (DENIS's own
  local CA and a certificate for this computer's names and addresses, or the certificate you uploaded for the console, or the
  files given with `--tls-cert` and `--tls-key`). It renews by itself and DENIS reads it again every hour. With the console
  started with `--no-tls` there is none, and TLS then needs *My own certificate*. *My own certificate*: you upload the chain
  (server certificate first) and its key, both PEM, the key without a pass phrase. DENIS checks that the key matches, that
  the certificate is valid now, that it is not a CA certificate, and that the key is RSA of at least 2048 bits or EC P-256,
  P-384 or Ed25519. **The key is stored sealed and is not in a backup**: after a restore TLS stays off, Health says so, and you
  upload the certificate and key again (verified). The certificate field takes certificates only: a file with the chain and
  the key together is refused (`key_in_certificate`); paste the key into the key field. Of the certificate text only its
  `CERTIFICATE` blocks are stored (verified by tests).
* **How a sender trusts it.** Give the sender DENIS's CA (the console's *Certificates* page offers it for download) or, with
  your own certificate, your company CA. A sender that pins a fingerprint can copy the certificate's SHA-256 fingerprint from the
  card.
* **Client certificates (optional).** *Not asked for* is the default: TLS then gives confidentiality and proves DENIS to the
  sender, and the sender is still judged by its address. *Required*: the sender must present a certificate that chains to one
  of the CA certificates you paste (at most 8) **or** whose SHA-256 fingerprint you list (at most 64). Required with both lists
  empty is refused. An expired certificate is refused; a listed CA that has ended since stays in the list without holding up
  another change (from 4.10.1). A line that arrived over TLS from a sender that proved a certificate is
  shown as "sender proved its certificate". **It is still a reported line**: a genuine sender can be wrong or taken over.
* **No revocation list.** To stop trusting a certificate, remove its CA or its fingerprint. Saving the CA list *replaces* it, and
  DENIS does not show the CA texts back, so paste again every CA you still want.
* **Bounds.** At most 16 handshakes at once, one sender entry at most half of them when several are listed, 10 seconds for a handshake. Failed handshakes are counted by reason (no client
  certificate, unknown CA, fingerprint not listed, expired, protocol, timeout, limit) and Health warns from 10 in an hour.
* **A sender's rsyslog block** is in the console (*Test lines and sender settings to copy*). It is documented for rsyslog's
  `omfwd` with the `gtls` stream driver and has **not** been tried against this receiver with a real rsyslog.

## Privacy and redaction

* **Before storage, secrets are masked.** A line a recogniser read keeps its literal parts and its checked fields; everything
  else, and every unread line, goes through the redactor: values after words such as `password`, `secret`, `key`, `community`,
  `psk`, `pre-shared-key`, `passphrase`, `key-string` and `enable`, `Authorization` values, `key=` forms, well-known key
  prefixes and long token-like runs become `[redacted]`. A control character between a word and its value (a newline stored
  as `\x0a`, or rsyslog's `#011` for a tab) separates them as a space does. Redaction runs on a little more than the stored
  1,024 characters and the cut comes after it, so a token across the end is redacted whole. Over-redaction is accepted
  (verified by tests; the exact words are in the source).
* **Never stored:** the command of any line, read or unread: everything after `COMMAND=` (sudo) or `logged command:` (Cisco)
  becomes `[not stored]`; a FortiGate `cfgattr` value; the user of an invalid user (sshd's, and from 4.10.1 a FortiGate sign-in with
  `reason="name_invalid"`) (verified by tests).
* **Control and direction characters** are stored as visible escapes (`\x1b`, `\u202e`) and the console draws every line as
  text, never as HTML. A backslash the sender wrote before something that would read as such an escape is doubled (4.10.1), so
  the two can be told apart; every other backslash stays as sent. The text of a line is **never written to DENIS's own log**, an audit row, an error answer or a
  diagnostic bundle (verified). Raw line text never goes into an AI prompt.
* **User names.** Who may see a user name is the setting of RADIUS accounting (*who sees user names*, an editor by default). An
  API token and the MSP's remote technician never do. For them the console and the API show the user as **hidden**
  (`identity_hidden: true`), the name is replaced by `[hidden]` in the text, and a text search does not match a name (verified).
  Their search reads a copy of each line's text that DENIS stores with the name already replaced (4.8.0, schema V81), never
  the text with the name, so a guessed name finds nothing and a page of results is never cut short by a name. What this
  does and does not hide:
  * **Hidden:** the user name a recogniser read from the line (the `user` field), wherever it appears in that line's text as a
    whole word, whatever its case (from 4.10.1; a line stored before is searched as it was stored).
    Searching for `[hidden]` finds such lines.
  * **Not hidden:** a name inside a line no recogniser read, a name in a recognised line that is not its `user` field (for
    example a second account named in the message, or a host name that contains a person's name), and the sender, host
    and program fields. These are text like any other and are searched and shown as they are.
  * **Lines stored before V81** do not have the copy yet. The hourly retention pass adds it in batches (up to 200,000 lines
    an hour), newest first. Until a line has it, a search by someone who may not see names finds that line only when DENIS
    read no typed fields from it; a line with typed fields is left out of their search, not shown with its name.
  A failed sign-in keeps the name that was typed, and that is sometimes a password typed into the name prompt.
* **Alert text** carries only checked fields (interface, how, remote address), never raw syslog text and **never a user
  name**: an alert reaches API tokens, the MSP technician, notifications, the SIEM export, AI prompts and MCP. The alert says
  "a named user" and counts the names (`user_count`); open the lines behind it (`message_ids`) to see who, under the rule
  above (verified by tests).

## Keeping lines, and trimming

* **How long, how many.** Lines are kept for **7 days** and at most **500,000** rows by default. Both are yours to set:
  1 to 90 days, 10,000 to 5,000,000 rows. The oldest lines go first when the period is passed. Over the row cap
  the oldest lines of the sender entry that holds more than its share go first (4.10.1; its share: the cap divided by the
  entries that have lines, at least 10,000), then the oldest of all: a sender that floods, or whose UDP address is forged,
  pushes out its own lines and not those of the others.
  The row cap is held as lines come in: when the table is more than 10,000 rows over the cap, the receiver deletes
  lines in that order in batches of 10,000 (one transaction each) right after storing, so even the most the receiver accepts
  (5,000 lines a second) keeps the table within the cap plus about 10,000 rows. The hourly retention pass removes the rest
  beyond the cap and the period to the end, for at most 10 minutes a pass (verified by tests).
* **Never a full disk.** While the database's disk has under 1 GiB free (an absolute limit; the Health disk warning comes earlier, also at
  under 10 % free, so a large disk with 10 % left keeps storing), the receiver stores no new lines: they are dropped and counted as *could not be stored*
  (`syslog_in_store_failing` on Health, next to the disk warning), and it stores again once there is room (checked every 10
  seconds). On PostgreSQL the server's disk cannot be told from DENIS, so only the row cap holds the table there.
* **How big.** About 700 bytes a row is the **best guess** DENIS uses while the table is empty. After that it measures the
  stored text of the 1,000 newest rows and adds a fixed 250 bytes for the other columns and the four indexes (best guess; not
  measured on a large table yet). The card shows the estimate at the cap against the free space of the database's disk, and
  warns when it is more than **20 %** of it (a warning, not a refusal). On PostgreSQL the server's disk cannot be told from
  DENIS, so the card says so.
* **Lowering either value deletes lines.** Before the save the console tells you how many (*"123,456 syslog lines will be
  deleted. This cannot be undone."*) and you confirm it and enter your password again. Then DENIS deletes in batches of 10,000, one transaction each, so a large
  trim never holds the database for long; one audit row records the reason, the count (from 4.10.1 also after a restart in the middle) and who. Raising a value needs no
  confirmation, and while DENIS still deletes it stops at the raised value (from 4.10.1): what is not deleted yet stays.
* **Backups and restore.** The lines are in the database and so in a backup; the sealed key of your own certificate is not (see
  above). The table is created by schema V80; going back is described in [Operations › Rolling back V80](operations.md#rolling-back-v80).

## Health

The Health page has a *Syslog input* row (Monitoring) with each transport's state, the figures of the last hour and each warning;
the warnings are also in Problems. Each says what was lost and where to change it.

| Code | When | What it means |
|---|---|---|
| `syslog_in_port_busy` | a transport cannot open its port, another program uses it | nothing is received over that protocol; the others keep receiving. Choose another port or stop the other program |
| `syslog_in_port_denied` | the system refuses the port (below 1024 without the right) | choose 1024 or above, or redirect 514 (above) |
| `syslog_in_listen_failed` | any other reason | the reason is in the text |
| `syslog_in_unknown_sender` | at least 10 lines or connections from unlisted addresses in the last hour | dropped unread; list the equipment or stop it sending (a hint) |
| `syslog_in_rate_limited` | UDP lines over a sender's budget | lost; send over TCP or send less |
| `syslog_in_queue_full` | the queue to the database was full | lost; the database may be too slow |
| `syslog_in_store_failing` | lines could not be stored, or a stop did not wait for them | lost; look at the database warnings |
| `syslog_in_sender_silent` | an entry that sent in the last 7 days sent nothing for 24 hours | check the equipment (a hint) |
| `syslog_in_unbound` | more than half of a sender's lines match no device | stored without a device, cannot alert; check the site and kind of the entry (a hint) |
| `syslog_in_near_cap` | 90 % of the row cap | raise the cap or shorten the history (a hint) |
| `syslog_in_disk` | the estimate at the cap is above 20 % of the free disk space | lower the cap or make room (a hint) |
| `syslog_in_conn_limit` | connections were refused because too many were open | check for a sender that opens connections and does not close them |
| `syslog_in_tls_handshakes` | at least 10 failed handshakes in the last hour | by reason; see TLS above |
| `syslog_in_tls_cert_expiring` | your own certificate ends within 30 days | upload a new one (the console's renews itself); an expired one stops the TLS transport, also while running (its state becomes *cannot listen*, `certificate_expired`, until a save replaces it) |
| `syslog_in_tls_no_key` | the sealed key is missing (after a restore) | TLS does not start; upload the certificate and key again |
| `syslog_in_tls_client_ca_expiring` | a client CA ends within 30 days | replace it |

`/metrics` adds the counters `denis_syslog_in_received_total`, `denis_syslog_in_dropped_total{reason}`,
`denis_syslog_in_stored_total`, `denis_syslog_in_recognised_total`, `denis_syslog_in_queue_depth`,
`denis_syslog_in_connections{transport}`, `denis_syslog_in_tls_handshakes_total{result}`, `denis_syslog_in_listening{transport}`
and `denis_syslog_in_rows`, while the input is in use. Nothing is sent while it is off and no sender is listed.

## Troubleshooting

* **Nothing arrives.** Health: does each transport say *listening*? Is the sender listed with the address the line really comes
  from (behind NAT it is the NAT's address)? Is there a firewall between them? Try `logger` from the sender's network. The card's
  *Addresses that sent but are not listed* names an address that tried.
* **Lines arrive but nothing alerts.** An unread line never alerts. Look at the list with *Only lines a recogniser read*; if the
  line is there as unread, the wording of your release is not one DENIS reads (see *Recognised equipment*). A line bound to no
  device cannot alert either: check the entry's site and kind.
* **Everything is "bound to no device".** For equipment sending itself the address must be the one DENIS knows for the device;
  for a relay the host name in the line must match the device's name.
* **A rule fired but the user shows as hidden.** The alert never names the user; open its lines. If they show the user as
  hidden, your role is below the setting for user names, or you used an API token.
* **A save is refused.** Every refusal carries a stable `code` (the list is in the [API](api.md#syslog-input-over-tls-480-experimental)): for
  example `syslog_in_port_used_by_denis` (with the listener), `syslog_in_loop` (the listen address and port are the target of
  your own SIEM export), `syslog_in_trim_not_confirmed` (with the count), `syslog_in_tls_no_certificate`,
  `syslog_in_tls_no_key`, `syslog_in_tls_bad_certificate` (with a reason such as `key_mismatch` or `expired`).
* **TLS senders cannot connect.** Check the failed-handshake counts by reason in the card and Health: *no client certificate* and
  *unknown CA* mean the sender's certificate or trust is wrong; *protocol* often means the sender speaks plain TCP to the TLS
  port, or sends newline framing.
* **After a restore TLS is off.** The sealed key was not in the backup; upload the certificate and key again.

## Limits

* Experimental: switched off by default, and a line is a statement, not an observation.
* UDP has no sign-in (documented: RFC 5426, RFC 3164). Anyone who can send from a listed network can write any line; list only
  the addresses that send, use TCP or TLS where the equipment can, and read [Security](security.md#the-syslog-input-experimental).
* One receiver for the installation, on the leading node of a pair (best guess that this is enough; not tried on a pair).
* At most 64 senders, 8 client CA certificates and 64 client fingerprints.
* Lines are kept for at most 90 days and 5,000,000 rows.
* The list shows at most 500 lines a page and a CSV export at most 50,000 lines (10,000 with an API token), written 500 at a time; the text search looks back at most 7 days.
