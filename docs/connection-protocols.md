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
* **The first packets were seen and are not the protocol usual for the port.** Example: UDP 53 that is not DNS. The
  content already said no, so DENIS does not offer a guess for that port. It says so for the ports of the protocols added
  in 4.11.0 (below), and only when what it read holds for the whole row: one connection, over TCP from its start, two
  packets with content read, and neither of them looks like a part or a rare form of the port's own protocol (the second
  half of a message, a server's answer, a reply without its question). When that cannot be told, the row stays a port guess.

DENIS judges each window anew. A later window that read packets and cannot rule the protocol out makes the row a port guess
again; a window that read nothing (the connection simply went on) changes nothing. An agent older than 4.11.0 never looked
for the protocols added there, so its rows only say that the first packets match nothing in the list. Update the master
first, then its agents: a master older than its agent does not know this reason and shows none.

## Which window decides

DENIS reads a connection in **10-second windows**, and each window is judged on its own. The protocol shown for a
connection is therefore the most specific one **any window of the connection said**, not only the last window: a session
that starts as SMTP and is upgraded to TLS is shown as SMTP; a protocol seen in one window and not recognised in the next
stays recognised. The same holds for an alert: "recognised by content" means that at least one window said so.
One window is enough because a tunnel shows what it is only in its first packets; the later ones are encrypted. So the
checks are strict, and since 4.11.0 a well-formed DNS message is never taken for another protocol, nor a QUIC packet for
FINS. The first start of 4.11.0 removes, once, the protocol that earlier versions stored for connections on the DNS ports
(53, 5353) and FINS on ports other than 9600.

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
* `vpn_tunnel_start`, `remote_access_tool` and `ot_remote_access_path` (4.10.0) read both: a tunnel or tool recognised
  by content counts on any port and says "by content"; a hit by port alone is a port guess that says "port guess, content
  not seen" (or "(port guess)", or that the content was read and matches nothing) and scores lower where the rule says so;
  and a port hit whose first packets were read and are another protocol raises no alert, nor does the port of a tool with
  a best-guess signature whose first packets were read and are not the tool. "No match" counts only from a program that
  carries the signature: update the agents for the content checks of the new protocols. See [detection rules](detection-rules.md).

### The tags that say on what an alert rests (4.10.0)

The alerts of `vpn_tunnel_start`, `remote_access_tool` and `ot_remote_access_path` end their sentence with a tag that says how
DENIS knows. The console shows each tag in its own language, in lists, notifications and the incident view as well:

| Tag | Meaning |
|---|---|
| (recognised by name) | the device looked up a name of the tool, or the tool's server name was read in the connection |
| (recognised by content), (by content) | the first packets of the connection are the tool's or the tunnel's protocol |
| (recognised by content, best guess), (by content, best guess) | the first packets match a signature that is a best guess |
| (by IP protocol number) | GRE or ESP: the protocol number fixes the kind |
| (port guess, content not seen), (by port, content not seen) | only the port number; the content was not read |
| (port guess: the content is TLS), (port guess: the content is HTTP) | the content was read and is TLS or HTTP, as the tool uses on its port; it does not name the tool |
| (port guess: perhaps not every connection was read), (by port, perhaps not every connection was read) | the content that was read is not the tool, but the device had more than one connection to that address and port at the time (or the agent, older than 4.10.0, does not say), so another one may be the tool |
| (port guess: the content matches no protocol DENIS knows), (by port, the content matches no protocol DENIS knows) | the first packets were read and match nothing; the port alone names the tool (a tool without a signature, a UDP stream whose start may have been missed, or an agent older than 4.10.0 that does not carry the signature) |

In the alert dialog the row **Recognised by** gives the sentence behind the tag: the name it looked up, or the server name it
presented; the content of the traffic (the first packets are *X*); the IP protocol number; or "only the port number" with the
reason the content was not seen. A claim by name, content or protocol number is drawn with a solid frame and a check mark. A
port guess, and a match with a best-guess signature, are drawn with a dashed frame and the sign ≈, in italics, and the row adds
what would confirm it (a lookup of the tool's name by the device, or the first packets of a new connection). The words say it
too, so it does not depend on colour. An alert written before 4.10.0 has no row, except an alert of `remote_access_tool`,
which says "a name the device looked up" or "only the port number" from the field it always had.

## Remote access, tunnels and peer-to-peer media (4.10.0)

DENIS 4.10.0 recognises these by the content of the first packets as well. They are checked only when none of the
protocols above matched the packet, so a connection recognised before keeps its answer. *Evidence:* **documented** = the
layout is fixed by the protocol's specification or by the program's own source code; **best guess** = built from public
descriptions (intrusion-detection rules, open-source traffic classifiers) and not yet checked on real traffic. A best
guess has no label and is not switched off, but `remote_access_tool` scores a tool recognised by it as a guess ("recognised
by content, best guess"). A best-guess match never makes DENIS drop the alert of **another** tool, but the port of a tool
whose own signature is a best guess (TeamViewer, RustDesk, NetSupport) raises no alert when its first packets were read and
are not the tool: a real TeamViewer whose first packets differ from the signature is then missed until a lab capture
confirms or corrects it. The first packets of 39 public captures (the project's test corpus) were checked against these
signatures: the documented ones matched where expected. A lab capture of TeamViewer 15.85.3 showed a header that no public description lists (`11 30 ...`); the signature now reads it, and the public `17 24` form stays for older versions. Only that header over TCP is verified; other versions and UDP are not. There was no public capture of
RustDesk or NetSupport.

| Protocol (`protocol` id) | What is checked | Where | Evidence |
|---|---|---|---|
| VNC (`vnc`) | the 12-byte version banner `RFB xxx.yyy` that the server sends first and the client repeats | TCP, any port | documented (RFC 6143) |
| RDP over UDP (`rdp`, the same id as RDP over TCP) | the client's SYN datagram: four `FF` bytes, the SYN flag without ACK, two MTU values of 1132 to 1232 and the datagram padded to the smaller | UDP, any port | documented (Microsoft MS-RDPEUDP) |
| L2TP (`l2tp`) | the control connection request: version 2, tunnel and session 0, the message type first; on UDP 1701 every message (4.10.1), control and data, of version 2 and of version 3 | UDP, any port | documented (RFC 2661, RFC 3931) |
| PPTP (`pptp`) | the control connection request or reply: 156 bytes, the magic cookie, version 1.0 | TCP, any port | documented (RFC 2637) |
| STUN (`stun`) | the magic cookie and a length that fits the packet; over TCP also behind the two-byte length that peer-to-peer connections (ICE) put in front, which must fit the message | UDP and TCP, any port | documented (RFC 8489; RFC 4571 and RFC 6544 for the length in front) |
| DTLS (`dtls`) | a ClientHello record of DTLS 1.0, 1.2 or 1.3 at epoch 0; also of the version `01 00` from before the standard (OpenSSL 0.9.8, Cisco AnyConnect), in one piece that fills its record | UDP, any port | documented (RFC 6347, RFC 9147; `01 00`: the source code of OpenSSL and openconnect) |
| OpenVPN with tls-crypt-v2 (`openvpn`, the same id as before 4.10.0) | the client's first message when it announces early negotiation: message type 10, key 0, and the packet number `0F 00 00 01` (OpenVPN 2.6 and later, OpenVPN 3) or `0A 01 00 01` (development versions before 2.6) with a time after the session id. The client's first message with tls-crypt, and with tls-crypt-v2 before 2.6, carries the number 1 and was recognised before | UDP and TCP, any port | documented (OpenVPN's source code). The public capture shows only the development form; a release of 2.6 or later is not yet checked on a capture |
| RustDesk (`rustdesk`) | a client registering with its rendezvous server (UDP), or the rendezvous server's key exchange and the NAT test (TCP) | UDP and TCP, any port | documented in the program's source code, not yet checked on a capture: treated as a best guess |
| TeamViewer (`teamviewer`) | over TCP: the 24-byte header seen in the project's own lab captures (`11 30`, a zero byte, and the header length `18 00 00 00` at offset 20), or the two bytes `17 24` of public descriptions; over UDP: two fixed bytes at offset 11 | TCP and UDP **5938 only** (random data there matches the header about 1 in 2^56, the old two bytes about 1 in 65,000) | **TCP header: verified** on TeamViewer 15.85.3 (two captures of 2026-12-22, a Mac and a phone; only that version); `17 24` and UDP: best guess |
| NetSupport Manager (`netsupport`) | an HTTP POST request whose second line is the `User-Agent: NetSupport Manager/` header, or a gateway reply whose second line is `Server: NetSupport Gateway/` | TCP, any port; otherwise the connection is HTTP | best guess |

STUN and DTLS are not tools or tunnels: they name peer-to-peer media (cameras, calls, WebRTC) and the UDP form of some
VPNs on the Traffic page, and no rule raises an alert for them. On a tool's or tunnel's port they count as "another
protocol": UDP 5938 that turns out to be STUN is not TeamViewer.

**What is not recognised, said plainly:**

* **AnyDesk**: it runs TLS. The tool's name is in its TLS hello (the ALPN value), but beyond the 64 bytes DENIS reads
  (at byte 270 in the public capture, and only in one of its four connections). The client's certificate carries the name
  too, but in a later packet, when the connection is already recognised as TLS and is not read any more; TLS 1.3
  encrypts it. So AnyDesk is TLS here and is known by the name the device looked up, or as a guess by its port.
* **Splashtop and ScreenConnect**: TLS or their own encrypted protocol with no public description. By name and port only.
* **TeamViewer outside port 5938** (on 443 it is TLS, its HTTP fallback has no public description) and **NetSupport's own
  transport** on port 5405: by name and port only.
* **SSH tunnels** (`-R`, `-L`, `-D`): the request is inside the encryption; the connection is SSH.
* **Anything inside TLS**: SSL VPNs (SSTP, AnyConnect, FortiClient SSL), and every tool reached on port 443 when its own
  port is closed. Classic STUN without the magic cookie (RFC 3489) and L2TP version 3 on another port than 1701 are not recognised either; L2TP is
  almost always carried inside IPsec, where only IKE and ESP are seen.
* **A message split over two packets**: each packet is read on its own, so a first message that arrives in two TCP
  segments is left not decided (from 4.11.0 MySQL and PostgreSQL are recognised when the first segment holds enough of it).
* **NetSupport behind a long request line**: when the request names a full address (`POST http://.../`), the
  User-Agent header lies beyond the 64 bytes read and the connection stays HTTP; on NetSupport's port 5405 that is a port
  guess that says the content is HTTP.
* **Variants of the documented forms** (documentation only in 4.10.0): WireGuard variants that use the reserved bytes (best guess: Cloudflare WARP) are not recognised.

## Names, databases, SOCKS and RADIUS (4.11.0)

Until 4.11.0 these were port guesses. DENIS now recognises them by the content of the first packets, also between two of
your own devices when east-west accounting is on (from 4.11.0 traffic between your devices is read for every protocol DENIS
recognises, not only these). All of it is **documented** (the layouts are fixed by the named
specifications) and tested with packets built from them, not yet with captures of real traffic.

| Protocol (`protocol` id) | What is checked | Where |
|---|---|---|
| DNS (`dns`) | the whole header (operation, reserved bit, what a query must leave zero, counts that fit the length), one question whose name is a chain of labels, an assigned type and class; over TCP behind the two-byte length | UDP and TCP, any port (RFC 1035) |
| mDNS (`mdns`) | the same header as multicast DNS fills it | UDP 5353 only; the same message elsewhere is DNS (RFC 6762) |
| LLMNR (`llmnr`) | the same, with LLMNR's own flags | port 5355 only; elsewhere it is DNS (RFC 4795) |
| NetBIOS names (`netbios-ns`) | a name of 32 letters A to P, with the type and class of the name service | UDP, any port (RFC 1002) |
| MySQL and MariaDB (`mysql`) | the server's greeting or refusal, or the client's answer to it, with a length that fits; a message that goes on in the next segment counts when the first one shows it (the version and the fixed bytes) | TCP, any port |
| PostgreSQL (`postgresql`) | the client's first message: start-up (a list of names and values; its first name is enough when the message goes on in the next segment), request for TLS or GSSAPI, cancel. Other databases that speak PostgreSQL's protocol are called PostgreSQL too | TCP, any port |
| SOCKS (`socks`) | a request that names a host (versions 4a and 5), its length exact | TCP, any port (RFC 1928) |
| SOCKS, its short messages | the greeting, the server's choice, a request for an address | TCP **1080 only** |
| RADIUS (`radius`) | the code, a length equal to the packet (on its own ports padding may follow), and attributes that lead to its end; off its ports at least two well-known attributes of the right size | UDP, any port (RFC 2865, 2866, 5176) |

**What cannot be told:**

* **Encrypted DNS.** DNS over TLS is TLS; on port 853 DENIS adds that the port is usually DNS inside TLS. DNS over HTTPS
  cannot be told from any other web traffic, and DNS over QUIC is QUIC.
* **SOCKS on another port than 1080 when the request names an address.** The first three bytes of nearly every SOCKS 5
  connection (`05 01 00`) are too few to tell it from other traffic. A proxy on another port is therefore recognised only
  when one of the first two packets read asks for a host name; usually the greeting and the choice are the first two, so such a proxy mostly
  stays not decided.
* **Multicast and broadcast.** The Traffic page lists connections between two ends. An mDNS or LLMNR question to its
  multicast address, or a NetBIOS question to everybody, has no other end and makes no row; the names in such packets are still used
  to [identify the device](concepts.md). mDNS, LLMNR and NetBIOS names appear on the Traffic page only when they are sent
  to one address, most often an answer.
* **A database connection that began before DENIS saw it**, and MySQL or PostgreSQL inside TLS from the first byte.

**What did not change.** No alert rule was added for these protocols, and none reads them (BitTorrent, below, has one). The names in
[passive DNS](passive-dns.md) are still read from UDP port 53 only: DNS on another port is shown as DNS on the Traffic
page, but its names are not stored and the rules about names do not see them. As for every other protocol recognised by a documented
signature, a tool's or tunnel's port whose content is one of these raises no alert for the tool, and an industrial port reached
from the internet whose content is one of these scores low (35) and says what the content is. Update the
agents as well: an older agent does not recognise these protocols, and its rows stay port guesses.

## BitTorrent (4.11.0)

| What is recognised (`protocol` id `bittorrent`) | What is checked | Where | Evidence |
|---|---|---|---|
| the start of a connection between two peers | the length 19 and the words `BitTorrent protocol` | TCP, any port; UDP when the first uTP data packet carries it, also behind uTP's extensions | documented (BEP 3, BEP 29) |
| a message of the DHT | a bencoded dictionary that starts with the 20-byte id of the node, with room for the fields every message has, which must be there when all of the packet was read | UDP, any port | documented (BEP 5) |
| the first request to a UDP tracker | the fixed connection number and action 0 | UDP, any port | documented (BEP 15) |

* **Encrypted BitTorrent cannot be recognised.** With protocol encryption every byte looks random from the first one.
  DENIS leaves such a connection not decided and never guesses. Most programs encrypt when the other side can.
* **The other uTP packets** (the opening, acknowledgements) hold a version, a type and counters, too little to tell them from other traffic.
  They stay not decided.
* **HTTP trackers** are HTTP, or TLS.

The rule [`bittorrent_use`](detection-rules.md#bittorrent_use-bittorrent-is-used-on-the-network-needs---flows) can tell you
which devices use it. It is off until you switch it on. The label on the Traffic page says what the connection carried, whoever sent
it; the rule counts only what the device itself sent.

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
* A protocol DENIS has no recognition for (for example Syslog, SSDP) can only ever be a port guess. The remote-access
  tools and tunnels DENIS cannot see by content are listed in the section above.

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
| `protocol_why` | why there is no protocol, only on a row with none: `started` (the connection began before DENIS saw it: TCP segments of the row passed in the window and none of them was a SYN, so no connection of the row was seen opening), `notlisted` (the first packets were read and match no protocol in the list), `notusual` (4.11.0: the same, and they are not the protocol usual for the port either; `port_guess` is then absent), `off` (recognition was switched off or paused while the traffic passed), `encrypted` (the content is encrypted and shows no protocol of its own; the console knows it, DENIS does not write it yet). A reader ignores a code it does not know. Absent when nothing explains it (a connection of acknowledgements only) |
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
