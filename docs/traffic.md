# Traffic

The **Traffic** page (menu group *Records*; address `#traffic`) is one list of what the devices
on your network talked to, newest first, over **all devices**. It is the same record that each device's own
*Traffic* tab shows, with filters, so you can ask "which devices talked to this address", "who used port 3389 in
the last hour" or "what did a name resolve to" without opening devices one at a time.

![The Traffic page on demo data: one row per device, remote address and service, with the protocol, direction, remote port, looked-up name and notes such as service port guessed. The devices and addresses are fictional.](img/traffic.png)

**Who may open it.** Every signed-in person, whatever the role. A person who is limited to some sites sees only
the devices of those sites, and no row or count of another site. An **API token cannot read it** (a token is how
records leave in bulk): the routes answer `403 token_refused`. A technician of a managed service provider may search one
customer at a time; there is no search across customers, and a technician **may not export**.

**How sure.** Everything on this page is documented behaviour of the 4.9.0 code. The speed of the search on a large
database has not been measured on a real installation yet: the budget numbers below are best guesses.

## What a row is, and what it is not

The page shows three kinds of row (the **Record** menu picks them: all, *Connections*, *Relations*, *Name lookups*):

* A **connection** (from 4.9.0, a [connection line](operations.md#connection-lines)): one connection, or one run of
  activity of a device with one service, placed at its **start**, with its duration and how it ended. Where lines were
  not written, the page says so ([Records lost](#records-lost)). Connection lines are not part of backups: after a
  restore they start empty.
* A **relation**: a device, the other side, a transport and the service port, with the first and last time it was
  seen. Fifty connections to the same service are one relation whose time moves. Relations are kept longer than lines
  when the space for records is full, so "this device talked to that address" stays answerable.
* A **looked-up name**: what a device asked the DNS for, and the address that answered (only when
  [passive DNS](passive-dns.md) is on).

What a connection line is in 4.9.0 (documented): the lines are made from the ten-second flow windows, one per run of
activity (it ends after 60 seconds of silence and is cut after an hour, the next row says *continued*). A line's
**source port** is the client's port of its first packet (the device's own port when it opened the connection, the
other side's when the other side did), with the note *more source ports possible*: a run of activity can hold many
connections, and only the first packet's port is recorded. The capture reads the switch once per ten-second window,
so the first window after recording is switched on (or after DENIS starts) carries no source ports: a line that
opens in it takes the port of its next window, if that comes before the line is written (30 seconds after its start);
a line that ends within that first window, or is written before, has none. Lines recorded before DENIS noted source
ports, lines between two devices and lines from agents have none. Its direction is known only for traffic between two devices. The
fields for one connection seen open (who closed it, a reset, "opened from outside") are in the answer and on the page,
and are empty until DENIS records single connections from the capture; the page shows `–` for them meanwhile.

* **Bytes** count every packet at its length on the network. A packet that was split into IP fragments counts whole (since 4.10.1,
  before only its first fragment did): the other fragments are added to the connection of the first. When DENIS did not see the
  first fragment, or saw it last, the bytes of an internet connection are on a row of their own with port 0, and between two of your
  devices they are not counted. A mirror that delivers every packet twice counts fragments twice (see
  [duplicates](deployment.md)).
* **Last seen** is, for a relation, the start of the last ten-second capture window in which it was seen, not the time
  of each connection; for a connection line it is the line's **start** (a line does not move when it goes on).
* **Device IP** is the address the device has *now*, not the address it had at the time of the record.
* **Remote port** is the *service* port. A name lookup has no port recorded. The **Source port** column (the port on
  the side that opened one connection; in the Columns menu, off by default) shows the port of a connection line that
  has one, with a filter and *Only this* / *Not this*. A relation covers many connections, so it has none: it shows `–`
  and says so when you point at it; a line without one shows `–` with *not recorded* (an older line, a line between two devices or
  from an agent, see above).
* **Direction.** For a connection inside the network DENIS often knows who opened it: `→ out · confirmed` (a
  handshake was seen) or `→ out · guessed` (the port rule). For traffic to the Internet the relation itself does not
  say: `↔ not known`. From 4.9.0 the server answers `in · guessed` for such a TCP relation when the device's learned
  baseline holds a completed handshake that this outside address opened to this port (the evidence behind the
  [`inbound_from_public`](detection-rules.md#inbound_from_public-a-public-address-connected-in-needs---flows) rule). It is a guess, never "confirmed": the handshake proves one
  connection, the row stands for many. The baselines of at most 32 devices are read per page (best guess, to be
  measured); rows of further devices stay "not known". The Direction filter works on what the rows store: its **in**
  finds connection lines only (a line stores who opened it; a relation's `in` is the guess above, made after the read).
  A line's direction is *confirmed* for a connection seen open or a service port told by a handshake, else *guessed*.
* **At most 512 relations per device** (256 with other devices, 256 with outside addresses; the recent and
  recurring ones) and **1,024 looked-up names per device** are kept. A device's older destinations stay in its own
  window. Besides the data retention period, the [space for connection records](operations.md#space-for-connection-records)
  bounds how much disk these rows may take; when it is full the oldest go first.
* **Protocol** is the protocol DENIS read from the content when it did (from 4.9.0 stored with the relation; for an
  industrial protocol the name its decoder gave), else a name taken from the port alone, marked `≈ port guess`, else
  the transport. A relation keeps a protocol read from the content: a later window that read none (only a port
  guess) does not erase it, and TLS after a protocol that upgraded to it (STARTTLS) does not replace it. Relations
  written before 4.9.0 have none until they are seen again (no back-fill). The answer also says why no protocol was
  read (`protocol_why`: the start of the connection was missed, the content matched nothing in the list, recognition
  was off) and how the service port was told (`port_basis`: `handshake` confirmed, `first_packet` or `ports` guessed;
  the strongest any window gave is kept). Point at `≈ port guess` (or open the record) for the reason in words:
  *the start of the connection was not seen*, *the content matched no protocol in the list*, *protocol recognition is
  off* or *the content is encrypted*, and how sure the service port is: *confirmed by a handshake*, or *guessed from
  the first packet DENIS saw* or *from the port numbers*. A guessed service port also gets the note *service port
  guessed*, because a name taken from a port is weaker when the port itself is a guess.

## Wide tables, column widths

The table may be wider than its box: then it **scrolls sideways** (the Traffic page is the one list of the console that does; every other list
fits its box). Nothing is hidden or wrapped because of that, and the heading row and the filter row stay in view while you scroll down the
rows. To change the width of a column, drag the **right edge of its heading**: a thin line shows there while the pointer is over the
heading, and clearly on the edge itself or when it has the keyboard focus (Tab reaches it; the left and right arrow keys move it by 10 pixels,
Shift with an arrow by 40). **Double-click** the edge (or press Enter on it) to fit the column to its content. A width you set is never
overridden by the page. The widths are kept **for you in this browser** (not on the server, not in the address). **Reset order, columns and
widths** in the Columns menu clears them.

## Opening a record

A click **anywhere on a row**, or Enter or Space on a row that has the keyboard focus (Tab reaches every row), opens the record in a dialog. A
link or a button inside the row keeps its own meaning (a device link opens the device, a value opens the **Only this** menu) and does not open
the dialog; neither does a click while you are selecting text. The dialog shows **every field of the row, also those of columns that are hidden**: the
device (name, hostname, IP, MAC); the remote IP, port, name, country, ASN and organisation; the looked-up name; direction; protocol with its basis
(*confirmed by content* or *port guess*); notes; the kind of record; first and last seen and times seen; start; end with the reason in words; bytes;
packets, and since 4.10.0 the packets sent and received and how far the TCP handshake was seen; source port; and how it was seen. Each value has a **Copy** button (nothing is sent anywhere). Escape or **Close** closes the dialog and the
focus goes back to the row. The dialog is a snapshot of the row at the moment you opened it: a refresh underneath does not change it.

### Packets in each direction and the TCP handshake

Since 4.10.0 a connection line recorded by DENIS's own capture, or by an agent of 4.10.0 or newer, says how many packets the
device **sent** and **received**, and for TCP how far the connection got:

| What the record says | What DENIS saw |
|---|---|
| data in both directions | segments with content from both sides |
| answered, no data in both directions | the answer to an attempt to connect (SYN+ACK), but no content from one of the sides |
| refused with a reset | an attempt to connect (SYN) and a reset from the side it went to |
| no answer | an attempt to connect, and no packet at all from the side it went to |
| neither the start nor data in both directions | the record began in the middle of a connection, or only one side was seen |
| cannot be told | an attempt to connect, and packets of the other side that do not say what came of it |

A reset by one of the sides is named as well. The record is about a **run of activity**, not about one TCP connection: with
several connections to the same service at once, "answered" means that at least one was. "No answer" means that DENIS *saw*
none: a mirror port that carries only one direction looks the same. **Not recorded** (never 0) stands on lines between two of
your devices, on lines from an older agent, and on lines stored before 4.10.0.

## Columns

By default: Last seen, Device hostname, Device name, Device IP, Device MAC, Direction, Protocol, Remote port,
Remote IP, Remote country, Remote ASN, Looked-up name, Remote name, Notes. In the **Columns** menu you can hide a
column, move it up or down (with the keyboard too: the menu is a list of controls, Escape closes it), and reset to
the default order. Off by default: Source port, Record (connection, relation or name lookup), First seen, Times seen,
Bytes, Packets, How seen. Open a record (see [Opening a record](#opening-a-record)) for a line's start, its end with the reason in words
(*closed by the device*, *closed by the other side*, *reset by ...*, *ended after a silence*, *cut after one hour,
continued in the next record*, *not followed to its end*, *open, or its end was not seen*) and its bytes. A line whose
bytes were shared with other connections of the same service shows `–` under Bytes and Packets (point at it: *see the
relation*), never 0. The choice is kept **for you on this DENIS** (one small setting per person, so it follows you to another
browser) and in this browser as well, which is what the page uses when the server cannot be asked. It is not in the
address. A technician of a managed service provider keeps the choice in the browser only.

*Looked-up name* is what the device asked the DNS for when it opened the connection (passive DNS), which usually
tells more than the *Remote name* (the reverse DNS name of the address, filled in when reverse DNS is switched on
in Settings).

**Notes** are small tags with words: *protocol guessed from the port* (the server sends it as `port_guess` from 4.9.0),
*service port guessed* (`port_basis` is `first_packet` or `ports`), *direction guessed*, *between two devices*, *industrial*, *from the learned baseline*, *seen once*, *answered by
<resolver>*, *CNAME <target>*; for a connection line also *bytes shared*, *continued*, *more source ports possible*,
*no answer seen*, *SYN repeated*, *from an agent*, *started before it was seen*.

## Filters

Every column with a filter has a field under its header. Press Enter or leave the field to search. **Only this** and
**Not this** (click a value in a cell) fill the field from the cell. The page keeps the search in its address
(`#traffic?t=24h&ip=203.0.113.0%2F24&port=443`), so you can bookmark or paste it; the columns are not in it. The
address stays in your browser's history; it is not sent to the server as a page address and not written to its log.

Filters the **server** serves (so they search everything in the time range):

| Field | Forms |
|---|---|
| Time range | 15 minutes, 1 hour, 24 hours (default), 7 days, all that is kept |
| Record | all, connections (lines), relations, name lookups; the API takes a list (`kind=line,lookup`) |
| Device | text in any of the four device columns, matched against the device list the console holds; up to 500 devices. Device ids (`dev=3,42`, from a link) are sent as they are, every valid id once, whatever the console's list holds; more than 500 ids asks you to narrow the filter. Ids together with a name, address or hardware text are judged on the console's list: while that list is still loading, or when it does not hold one of the ids, the page says so and sends nothing (it never leaves an id out silently) |
| Remote IP | one address (`203.0.113.7`, IPv6 too), a prefix (`203.0.113.`), a range (`203.0.113.0/24`, any mask; `2001:db8::/32`) |
| Remote port | `443`, a list `80,443`, a range `8000-8100`, `!53` (not); relations and lines |
| Source port (`sport`) | the same forms; connection lines only (a line without a source port is kept by `!`) |
| How a line ended (`end`, API only) | a list of `open`, `closed`, `reset`, `idle`, `cut`, `not_followed`; connection lines only |
| Protocol | the transport: TCP, UDP, ICMP, other |
| Protocol by content (`proto_name`, 4.9.0) | a protocol name of the catalogue (`tls`, `ssh`, `modbus`, ...: read from the content, or named by an industrial decoder), `port_guess` (no protocol read, the port table names one: the rows marked `≈ port guess`), `none` (neither); relations and lines; API only until the page has a field for it |
| Direction | out (the device opened it), in (the other side opened it: connection lines only), not known |
| Looked-up name | `.example.org` (the name and everything under it), `=example.org` (exactly), anything else (contains, any case) |
| Remote country | a part of the country code (or of the country's name when no code is known), any case; `!DE` (not) |
| Remote ASN | a part of `AS15169 Google LLC`: the number (`15169`, `as15169`) or the organisation; `!text` (not) |
| Remote name | a part of the reverse DNS name, any case; `!text` (not) |

A **name filter shows name lookups only**: a connection row carries no looked-up name in the database, only the one
joined for display.

**Country, ASN and Remote name** come from the cache of address look-ups, not from a table. The server checks them on
the rows of each slice, from what the cache already holds: it never waits for a look-up and never asks a provider, and
it stays inside the same budget as every other filter. So:

* An address that is **not looked up yet** matches no "contains" filter (and every "not" filter). The status line says
  how many records were left out for that reason ("3 records were left out: their addresses are not looked up yet");
  they may match once the address is looked up. A local address is never looked up and is not counted.
* Showing the page asks for the addresses of the rows shown to be looked up in the background, as before; the filter
  itself does not.
* Since 4.9.0 a background task also asks, every 5 minutes, for the outside addresses used most in the last hour (at
  most 500, public ones only, those not fresh in the cache), so most rows already have their country, ASN and name
  when the page is opened. It uses the same lookup queue and settings as everything else (*Settings → Capture → Network
  Intelligence*; with reverse DNS off and no GeoIP database it does nothing) and never runs on the capture path.

**Loading…** (4.9.0). A cell of Remote country, Remote ASN or Remote name whose address has no answer in the cache yet
reads *Loading…*, not an empty cell: the address was handed to the background lookup when the page was read, and the
answer shows at the next read (**Refresh**; **Auto refresh** reads the rows again, without its cheap "anything newer?"
question, for as long as a cell is loading). An address that was looked up and has no answer (no database entry, no
reverse name) shows `–` and the note *Looked up: no answer.* when you point at it; it never stays "Loading…". A local
address shows *local address*. The answer carries `ip_lookup: {geo, dns}` on a row with a public remote address
(`false`: no answer yet; `true`: looked up, also when nothing was found); a row without the field (an entry in the cache
that could not be read) shows `–`, never "Loading…". The count in the status line ("records were left out") is a
different thing: it counts rows a filter on country, ASN or name left out because the cache holds *no value* for the
address, which includes an address that was looked up and has none.

A device filter (host name, device name, address, hardware address) is a part of the text, any case; `=text` is exactly
this text. A device filter written `!text` or `!=text` ("not this device") is the only filter applied in the browser, to
the rows read. **Only this** and **Not this** of a device cell use the exact forms (4.10.1).

A wrong value (for example `203.0.113.0/33`) is told under the field and nothing is sent.

## Records lost

When connection records were not written (the queue was full, the limit of new records a second was reached, a write
failed; see [connection lines](operations.md#connection-lines)), a line under the status line says so in the page's time
range, for example *12,400 connection records were not written in this time range, for all devices (queue full, rate
limit). The newest gap ended at 12 Dec 22:11.* The numbers are for the whole installation, not for one device, and a
filter does not hide them (a lost record could have matched it). When nothing was lost the line is not there. The
answer lists at most 200 gaps; if it hit that number the line says the count is a floor. The gaps are read in batches
of 1,000 rows with a time limit of half a second; when the limit is reached the answer says so (`lost_complete: false`,
and the gap that was being summed is marked `incomplete`): its count and the number of gaps are then a floor. The line comes with the
full read of the rows; a newly counted lost record makes the next Auto refresh a full read. The capture and the alerts
are not affected by a lost record.

## Reading it fast and safely

The page only **reads** three tables that are indexed by time (relations and names by when they were last seen,
connection lines by their start). It never slows the capture: nothing runs on a capture
worker, on the flow lane or in the 30-second flush.

* A search walks the newest rows in **slices of 5,000 rows** of one table and gives the database connection back between
  slices. A filter on exactly one device reads that device's lines on their own index; the other filters of a line
  (ports, transport, direction, protocol, end, an address) are checked inside the slice, so on a large table a filter
  that matches little says "Searched back to" sooner in time than one that matches much. Where the database has a second read connection (the default since 4.10.1) the slices use it.
* A search has a **budget** (40 slices, 200,000 rows, or 1.5 seconds; best guess, to be measured; the country, ASN and
  reverse-name filters count against the same budget). When the budget is
  spent the page says **"Searched back to 12 Dec 09:14"** with **Search further back**, and never "nothing found":
  older rows were not searched yet. A search that reaches the oldest kept row says **"That is everything kept"**.
* **Refresh** reads again. **Auto refresh** (off, 5 s, 10 s, 30 s, 1 min, 5 min) asks first whether anything changed,
  which costs a few index look-ups, and reads only when something did: a newer record, a record deleted (retention, a
  deleted device, deleting the connection history), a lost record counted, other filters, or a time range whose moving
  start (or end) passed a record, so a row that left the range never stays on the page. A connection line that was
  written open and later gets its end does not count as a change: its duration shows with the next new record; nor does
  a relation or name seen again with an older time than the newest one (a delayed upload of an agent). It pauses while the browser tab is
  hidden, while you type in a filter, while a menu is open and while older records are shown. A read that fails
  leaves the last rows on the page, greyed, under a message with their time; it is never shown as an empty list. A read
  with no answer after 45 seconds (a laptop that slept, a dropped VPN) is given up the same way (*Cannot reach the
  server*), so the next tick reads again.
  The mark also names who asks (account, role and site access), so a change of your access always gives a full read.
* Rows move: a relation seen again goes to the top (a connection line does not: it stays at its start). **Search further back** can therefore miss a row that moved up
  after the first read; the next refresh shows it at the top. No snapshot is held for you.

## Export to CSV

**Export CSV** in the toolbar downloads the rows of the filters on the page (the same time range and filters as the
search, newest first) as a CSV file, `denis-traffic.csv`. It is offered to every signed-in person, never to an API token
and never over the MSP channel. Rows of sites you may not read are neither written nor counted. While a device filter with
`!` is set the button is off (4.10.1): that filter works on the page only, so the file would hold the devices it leaves out.

* **At most 50,000 lines.** The export walks the same slices as the search, with a larger budget (400 slices, 2 million
  rows, or 30 seconds; best guess, to be measured) and a longer pause between slices, so it never holds the database
  for long. A file that does not hold everything that matches ends with a comment line that says why:
  `# Incomplete: stopped at 50000 lines ...` or `# Incomplete: the search budget was spent; relations and names last
  seen before 2026-12-12T09:14:00Z, and connection lines started before it, were not searched ...` (a connection line
  is placed by its start). Narrow the filters or the time range and export again. The 30 seconds count the reading of the
  database only, not the time your browser needs to receive the file (4.10.1); a transfer of more than half an hour ends
  with `# Incomplete: the transfer took too long ...`.
* A relation or a name is placed by when it was **last seen**. One that is seen again while the file is being written, before
  its turn came, moves to a time the export has already passed and is not in the file; the same holds for the older pages of
  a search. A new search or export shows it. Connection lines keep their place, because a start does not change.
* If the database cannot be read half way, the download **fails** (the browser shows an error); it never ends as a
  shorter file that looks complete. A failure before the first line is an error answer (`traffic_unavailable`).
* The columns are fixed and named in English for scripts (not your column choice): `last_seen`, `record`, `device_id`,
  `device_hostname`, `device_name`, `device_ip`, `device_mac`, `direction`, `direction_basis`, `transport`, `protocol`,
  `port_guess`, `remote_port`, `remote_ip`, `remote_device_id`, `remote_country`, `remote_country_name`, `remote_asn`,
  `remote_as_org`, `looked_up_names`, `remote_name`, `resolver`, `first_seen`, `times_seen`, `bytes`, `packets`, `notes`,
  and (4.9.0, for a connection line; empty for the other rows) `client_port`, `started_at`, `ended_at`, `end`. For a
  line, `last_seen` and `first_seen` hold its start and `record` is `line` (`conn` is a relation).
  Times are UTC (`2026-12-14T09:14:00Z`); lists are separated by `;`. A cell that a spreadsheet would read as a formula
  starts with `'`.
* Every export is written to the audit log twice: `traffic.export.started` with the filters before the first line
  leaves (if that entry cannot be written, there is no export), and `traffic.export` with the filters, the number of
  lines and whether it was complete when it ends. An export the browser stops, or that a stop of DENIS cuts, has the
  first entry only. The rows are never in the log.

## Records kept with an alert

Since 4.10.0 an alert that names another side keeps its own copy of the connection lines and looked-up names around its time,
for as long as the alert exists, whatever is deleted here: [The connections behind an alert](alerting.md#the-connections-behind-an-alert).
The alert dialog shows that copy, and its **Open in Traffic** opens this page with the device and the address filled in and the time
range **All that is kept**.

## Privacy

Looked-up names and addresses show what a person does. The page shows no user names. Read
[Passive DNS](passive-dns.md) before you switch it on, and [Security](security.md) for who may read what.

What the audit log records (it is kept for ever, so it records little):

* A search that **names a device, an address or a name** (a device filter, Remote IP, Looked-up name or Remote name)
  writes a `traffic.search` entry with the filters, **at most once per person and filter set per hour**: Auto refresh,
  a later time range, **Search further back** and the same search a minute later do not write it again. A search
  without such a filter (only the time, the record kind, a port or source port, the transport, the direction, how a
  line ended, the country or the ASN) is not audited.
* Every export writes a `traffic.export` entry (above).
* Neither entry holds a row of the result.

## The Traffic section of a device

The large device window has its own **Traffic** section for one device (see [Opening a device](asset-management.md#opening-a-device)).
It shows **Recent connections**, the **Looked up names**, the AI services, the baseline and its active hours, one under the other
at the full width of the window. Unlike this page it is read when you open it and when you press **Refresh**; **Auto refresh**
is off until you press it (then it reads every 10 seconds) and is off again for every device. This page is not changed: its
Auto refresh menu works as described above.

In **Recent connections** the column *Other side* is three lines: the first holds the direction arrow, the address, the country flag, the
organisation (for example *Cloudflare, Inc.*) and the AS number; under it the names of the address, each **once**, with a small label:
*rDNS* (the name its owner publishes for the address) or *looked up* (a name this device asked the DNS for and got this address in the
answer); a name that is both is shown once with both labels. The third line holds **Block this connection...** and *Initiated by*.
**Block this connection...** opens the plan with the protocol and port of the row (4.11.0). Where DENIS knows a port but not whether it
is TCP or UDP, the plan says that the port is left out and that every port is covered until you choose one of the two.
The columns of this table have adjustable widths, the same control as on this page (drag the right edge of a heading, double-click to fit;
kept for you in this browser).

## Demo data

**Load demo data** (Settings → Data) fills this page **only on an installation without real devices** (your own DENIS
host does not count as one). As soon as one real device exists, which is the normal state of an installation that
captures, the search and the CSV export leave out the demo devices' lines, relations and names, as the reports, the
compliance overview and the daily digest do; the demo's devices and alerts stay visible on their own pages. On an
installation with only the demo the page shows connection lines, relations and looked-up names for some demo devices
(laptops, the file and ERP servers, a camera, the printer, the firewall), spread over five days, with a tunnel by port
(WireGuard on 51820, content not seen) and by IP protocol number (ESP and GRE). The rows look as 4.9.0 writes them (no
source port, a direction only between two devices). The public addresses are documentation ranges and the names end in
`.example`: they are never looked up; the private addresses are the demo's own made-up networks (10.20.x.x and
10.30.x.x). No alert is raised from these rows (the demo's own alerts are written ready-made, among them a tunnel by
port and one by IP protocol number, and a connection opened from outside, and they are never sent to a channel, a SIEM,
syslog or an MSP). **Remove demo data** deletes them.

## Not in this version

Lines of single connections seen open (one row per TCP connection with its exact source port, who closed it, and
"opened from outside" confirmed): the page and the answer have the fields, and they stay empty until the capture records
them. A run-of-activity line has the source port of its first packet only (see above). A Duration and an Ended
column (the record's detail shows both), a page field for how a line ended (the API has `end`) and for the protocol by
content (the API has `proto_name`), and the connection lines in a device's own Traffic section.
