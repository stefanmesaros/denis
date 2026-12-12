# What a connection was: three levels of certainty

*Added in 4.8.0.* Every list of a device's connections (the large device window's **Traffic** section, **Network**, the
quick sidebar, an alert's *Network context*) says what each connection was. It says it at one of three levels, and the
levels are never mixed. This page explains them, the reasons DENIS gives, and what none of them can tell you.

## The three levels

| Level | What you see | What it means |
|---|---|---|
| **Confirmed by content** | the protocol name in bold, with the badge `✓ confirmed by content` | DENIS recognised the protocol in the first packets of the connection, on whatever port it ran. Only this is "the protocol" in filters, counts and rules. |
| **Port guess** | one sentence in italic in a dashed frame: `≈ Port guess: usually Syslog` | DENIS did not recognise the content, but the port number usually belongs to a protocol. It is a hint for you, not a finding. Anything can run on any port. |
| **Not decided** | `? Not decided`, with the reason under it | Neither: the content was not recognised and the port says nothing usual. The **Port** column shows the bare port. |

A row recorded before 4.8.0 (or while protocol recognition was switched off) shows nothing in the Protocol cell: DENIS
did not judge it, and it does not guess afterwards.

The level is always written in words. The marks (`✓ ≈ ? ⚠`), the weight of the name and the style of the frame (solid,
dashed, dotted) repeat it; colour alone never carries it.

## Why a connection was not confirmed

A port guess and a "not decided" row say why there is no recognition by content:

* **The first packets were not seen.** The connection started before DENIS saw it, so there was no start to read.
* **The content is encrypted** (inside TLS or a VPN) and shows no protocol of its own.
* **The first packets match no protocol in the list DENIS recognises.**
* **The first packets were seen and are not the protocol usual for the port.** Example: UDP 1194 that is not OpenVPN. The
  content already said no, so DENIS does not offer a guess for that port.

## Which window decides

DENIS reads a connection in **10-second windows**, and each window is judged on its own. The protocol shown for a
connection is therefore the most specific one **any window of the connection said**, not only the last window: a session
that starts as SMTP and is upgraded to TLS is shown as SMTP; a protocol seen in one window and not recognised in the next
stays recognised. The same holds for an alert: "recognised by content" means that at least one window said so.

**Which packets are read.** In each window DENIS reads at most the **first two packets with content** of a connection row
(the same device, remote address, transport and port), at most 64 bytes of each, and decides on them. A protocol that
shows only from the third packet on is not recognised in that window. When an interface is read by several capture
workers (`--capture-workers`), the two packets are the row's first two **in capture time over all workers**, so the answer
is the same as with one worker, however the row's packets were spread (verified by a test over random spreads of the same
packets on 1, 2 and 4 workers). This holds as long as the workers' time stamps are comparable: a worker's clock never goes back, and a frame that reaches a worker more than a second late after an idle stretch can be stamped later than it was captured, so in that rare case the order across workers can differ from the order on the wire (best guess: it needs a backlog of more than a second right after an idle line). One exception: two packets of the row stamped with the same microsecond on different
workers are taken in a fixed order (a recognised protocol first), which can differ from the order one worker would have
read them in.

## The server name, wrapped ports and disagreements

* For TLS and QUIC the **server name** (SNI) is shown on a second line when the hello carried one: `Server name:
  mail.example.com`. A TLS row without one shows "Server name not recorded."
* On a port that usually carries a protocol **inside TLS** (993 IMAP, 995 POP3, 465 SMTP, 636 LDAP, 853 DNS, 8883 MQTT, 990
  FTP), a confirmed TLS row adds: *Port 993 is usually IMAP inside TLS; DENIS sees only the TLS.*
* When a confirmed protocol is on a port that is not usual for it, one line says so in plain words: *SSH on port 2222. SSH is
  usually on port 22.* or, when the port usually carries another protocol, *OpenVPN on port 443. Port 443 is usually HTTPS;
  the content was OpenVPN.* This line is not an alert; the rule
  [`protocol_on_unusual_port`](detection-rules.md#protocol_on_unusual_port-a-known-service-on-an-unusual-port-needs---flows)
  raises one.

## The tag "(port guess)" in alerts and notifications

An alert title, sentence or notification that names a protocol known **from the port alone** carries the short tag
**(port guess)** straight after the name, for example *on tcp/3389, rdp (port guess)*. A protocol recognised by content has
no tag. The tag is shown in the language of the console.

Which rules may name a protocol by port at all:

* The rules where the **port itself is the risk** do, and always with the tag: `inbound_from_public`, `inbound_bruteforce`
  and `inbound_new_country` name the service of the port a connection reached.
* The rules that need the **content** never do: `protocol_on_unusual_port`, `cleartext_protocol_in_use` and
  `risky_protocol_to_internet` fire only on a protocol recognised by content, and a flow with no decision is never judged
  by them.
* The older tunnel rules read the port only; their evidence already says "port guess, content not seen".

## The Traffic table

**Recent connections** (the list that was called *Recent destinations*) has one row per other side, transport and service
port, newest first. Above it are filter chips: **All**, one chip for each protocol confirmed by content (with its count),
and two dashed chips, **≈ Port guess** and **? Not decided**. A port guess never makes a protocol chip unless you tick
*protocol chips include port guesses*, and even then the row keeps its guess form. *protocol and port disagree* keeps the rows
with the line described above. The columns can be sorted. **What do the labels mean?** opens the three forms with one sentence
each. The line under the table counts what is shown: *8 of 8 connections shown: 5 confirmed by content, 3 port guesses, 0 not
decided.* On a phone each row is a block, with a written label for each figure.

## What none of it can tell you

* What is **inside** TLS, SSH or a VPN. SFTP is shown as SSH; FTPS, IMAPS and the like are shown as TLS.
* A tunnel inside TLS on port 443 looks like HTTPS.
* A **port guess is a guess**. DENIS never counts it as a protocol and no rule that needs the content reads it.
* **Who opened the connection** is a separate label (*Opened by this device / the other side*), with its own basis.
* A protocol DENIS has no recognition for (for example Syslog, SSDP) can only ever be a port guess.

The ports of a guess come from a table shipped with DENIS (`src/port_table/ports.tsv`, generated from the IANA service name
registry and the industrial protocols' own documents); DENIS never downloads it, and each row says whether it was checked
against the registry (*documented*) or not (*best guess*).

## In the API

All fields are optional and absent on an answer from before 4.8.0:

| Field | Meaning |
|---|---|
| `protocol` | the catalogue id (`ssh`, `tls`, `modbus` …), **only** when recognised by content |
| `protocol_basis` | `content`, exactly when `protocol` is present |
| `port_guess` | the service the port usually carries, only when no protocol was recognised; never copied into `protocol` |
| `transport`, `port` | the service port of the row |
| `protocol_why` | why there is no protocol, only on a row with none: `started` (the connection began before DENIS saw it: TCP segments of the row passed in the window and none of them was a SYN, so no connection of the row was seen opening), `notlisted` (the first packets were read and match no protocol in the list), `off` (recognition was switched off or paused while the traffic passed), `encrypted` (the content is encrypted and shows no protocol of its own; the console knows it, DENIS does not write it yet). A reader ignores a code it does not know. Absent when nothing explains it (a connection of acknowledgements only) |
| `services` | on a baseline destination: up to 4 services of that address, newest first, each with the fields above, `last_seen` and `bytes` |

**Server name (`sni`).** The console shows the TLS server name when a row carries one, but DENIS does not write it. The name lies
beyond the first 64 bytes of a packet that the recognition reads (the only payload kept per flow), and the name capture of the threat
lists reads it for a match only and stores nothing, on purpose. So a TLS row says "Server name not recorded" for now.

A destination row of `GET /api/assets/{id}/baseline`, a relationship row of an Investigate answer and an industrial
conversation carry them. An alert written by the three protocol rules has `basis`, `protocol`, `port` and `transport` in its
`raw_details`; an alert of the inbound rules has `service` and `service_basis: "port"`. Payload bytes never appear in the API
or the logs.

**Size of a baseline row (measured).** The services make a device's baseline row larger. The worst row the limits allow
(2,000 destinations per address family, the default `max_destinations`, each with 4 services that all carry a protocol)
is about 2.3 MB of JSON (it was 3.8 MB with 8 services), against about 0.74 MB without services; a test pins it below 2.4 MB
(`model::tests::the_worst_baseline_row_with_services_is_bounded`). The row is written again whenever the baseline
changed, so a busy server that really reaches these limits writes a few MB per flush. Typical devices have far fewer
destinations and services.
