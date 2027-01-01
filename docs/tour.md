# The console, tab by tab

Everything DENIS shows or does, in the order you will meet it. Tabs an administrator only sees are marked.
Addresses like `#rules` or `#device/12` can be bookmarked or pasted into a message.
A small round **i** after a heading, a label or a checkbox opens a short explanation right under it (click, Enter or
Space); Escape or a second click closes it, and opening another one closes the first. Where there is more to say, the
explanation ends with *More in the docs*.

## Setup guide (first run)

For an administrator, the **Setup guide** is the first menu entry until somebody marks it done (since 4.6.0 it is one page:
the quick start and the setup guide checklist of earlier versions together). On a new installation it asks where DENIS
should get your network from (a controller or firewall it reads, this machine's own network, a mirror port, example data),
can read a controller with a read-only key, sets up one e-mail address with an optional **weekly summary** (English only,
counts without addresses), and shows one checklist of first steps (capture running, a device list, somebody told about
alerts, one read-only switch with its traffic and error counters, the first investigation), each done, to do or skipped,
then a first look: devices, unknown devices, what DENIS is not seeing and what is on and off. **Mark the setup guide as
done** removes it from the menu; *Settings → System → Setup guide → Open the setup guide* brings it back. Details:
[Quick start](quickstart.md#2a-the-setup-guide-your-first-look-at-the-network).

Two 4.6.0 additions you may meet: the Dashboard's **Needs attention** list (including [port health](switches.md#on-the-dashboard-and-the-health-page)
marks, Experimental) and, when [RADIUS accounting](radius-accounting.md) is set up (Experimental), the device window's
**Network sign-ins** (Network section) and the page *Network → Sign-ins*.

## MSP view (optional)

Off by default. An administrator turns it on under **Settings → Branding → MSP view** for installs that
manage more than a couple of sites — an MSP with several customers, or one business with several
branches. One row per site (the local network and every remote agent you can see, respecting your
own site access): online status, device count, open alerts by severity, last report time. Click a
row to open that site's devices.

## Header

Product name and logo (yours, see [Branding](branding.md)), a status pill (a dot plus "sweep 3m ago" or
"sweeping…", with an "export ok" / "export FAILING" chip when an export is configured; hover it for the full
sentence — mode, network, devices, last sweep, health of exports — also shown on the [Health](#health) page),
the **language** picker, the **colour theme** button (auto / day / night), your name (click it for [My account](#my-account)),
**Help** (this documentation, with a search box on every page: press `/` to reach it, see [Overview](index.md)), **Sign out** and **Scan now** (an immediate sweep and port scan; disabled in passive-only mode).
**Find a device** is a field in the header of every page (a magnifier button on a narrow screen; press `/` to reach it
when you are not typing in another field). It finds devices only, by name, host name, any address or hardware address
(a hardware address may be typed with or without colons, in any case; from four digits on), and lists the eight best
matches with type, address, hardware address and an online dot: an exact address first, then names that start with
what you typed, then the rest. Arrow keys move, **Enter** or a click opens the device in its large window, and the last
line, *Show all N in Devices*, opens the Devices page with the search filled in. **Escape** closes the list, then
empties the field. You see only the devices of the sites you may see. It searches the list the console has already
loaded, so it asks the server for nothing while you type.
**Ask DENIS** appears next to *Scan now* when that AI feature is on ([Settings → AI features](#settings-administrators)): a
floating question box that stays open while you move between pages. It does five things, each answered from DENIS's
own real data or real documentation — never from what the model already "knows" about networks in general:

* **Search recent alerts.** *"Any high-severity alerts today?"*, *"new destinations from the finance VLAN this
  week"* — a plain-language stand-in for the Alerts page's own filters.
* **Hunt for a destination across every device's history.** *"Has anything ever talked to 203.0.113.9?"*, *"which
  devices have contacted 10.0.5.0/24?"* — searches every device's own learned baseline and its recorded
  [relationships](concepts.md#relationships-and-the-investigate-section), not just recent alerts. An IP
  address, a CIDR range or, where passive DNS is on, a domain name ([the domain hunt](passive-dns.md#the-domain-hunt)).
* **Navigate.** *"Take me to the network map"*, *"open the SSO settings"*, *"show me the OT devices"* — jumps straight
  there, the same as typing the address, with nothing to read afterwards.
* **Answer how-to and configuration questions** from this very documentation. *"How do I add a switch?"*, *"how do
  I set up single sign-on?"* — answered from the one real page that covers it, never guessed.
* **Say what it can do**, truthfully and from this installation's own feature toggles: *"what can you do?"* lists
  exactly the five things above plus whichever on-click AI features (assessment, behavior explanations, incident
  consequences…) are actually switched on for you, never more.

It never changes a setting, acknowledges an alert, or takes any action by itself — only looks things up, navigates,
or describes what is really there. A yellow banner appears while **maintenance mode** silences notifications; a blue
one while demo data is loaded or an update is available.

The menu on the left lists *Dashboard* (with *Setup guide* above it until it is marked done, and *MSP view* on an MSP's console),
*Devices* (the views *On the network* and *Planned*), *Alerts*, *Incidents*, *Findings* (Findings, Order of work, Coverage, Posture) and *Network* (Map, Equipment, Addresses, Service checks,
Sign-ins, Log messages, Configuration changes, Response, Network setup; the number beside *Network* is the responses DENIS has in force), then the groups
*Records* (Traffic, Events, Audit log), *Segmentation* (Zones, OT), *Governance* (Compliance, Reports, Software, AI services) and *Manage* (Rules, Sites, Users, Health,
Settings; alert channels are under *Settings → Notifications*). The button at the top of the menu (and the ☰ button in the header) collapses it to an
**icon rail** to give the page more width: only the icons stay, hovering or tabbing to an icon shows the name of the page beside the rail, the numbers that
need attention (open alerts, incidents, findings, health) become small badges on the icon, and the group headings become thin lines. The page that is open
lists its own pages (for example the twelve *Settings* categories) in the same tip. The choice is kept per person, in this browser and on the server, so it
follows you to another browser; the menu starts expanded. On a phone the menu keeps its own behaviour. *Settings* has twelve categories, listed
[below](#settings-administrators).

**The page pattern (4.10.0).** Every page of the console shares one layout (Alerts, Devices, Findings, Settings and the Dashboard first, the rest with 4.10.0 as well: Incidents, Network, Rules, OT, Compliance, Reports, Software, AI services, Events, Audit log, Sites, Users, Zones, Health, Planned devices, the Notification centre and My account): a head with the title and the count, one line
that says what the page is, one status line and the page's main button on the right; then one row of controls; then the list or the cards, 12 px apart.
Lists never scroll sideways at 1024 px and wider (the Coverage matrix, with its first column fixed, and the Traffic page are the two exceptions): a column
that does not fit gives way and says so under the table; when no column is left to give way the cells wrap, and a heading never breaks inside a word. Notices (licence, update, demo, rule suggestion…) are at most **one line**: the most urgent one,
with *N more notices* that opens the rest. The line that explains alert, incident and finding can be closed for good (kept per person). **Ask DENIS** can jump to any of these pages by name.

## Dashboard

![The Dashboard on demo data: the left menu with the Records group (Traffic, Events, Audit log), the counts of open incidents, open alerts and devices, what needs attention, top exposures and the trends](img/dashboard.png)

The home screen, and the first thing you see after signing in. It answers, from the top down: does something need me
now, what is it, and what has this network been doing. Everything is on the page; only Trends are folded away on a
screen under 1,000 px high (a click on *Trends* opens them; on a taller screen they are open).

* **Notices**, one line each: the learning period, new rules that are waiting, Autopilot (Experimental).
* **Six numbers**, always the same six: open incidents (and how old the newest is), open alerts (how many high and
  medium), high risk devices (of all), findings needing attention (by severity), needs review (and the new devices of
  the last 24 hours), devices (online now and offline). Each is a link to its filtered list. Red is kept for open
  incidents and a high open alert, amber for standing work, and a colour always comes with a mark and a word. A number
  that is not known yet is a grey bar; one that could not be read says "not known", never 0.
* **Needs attention**, directly under the six numbers (4.10.0): what needs a person, in groups (security incidents, faults, monitoring, data gaps, notes), one
  line per item: the severity as a word and a mark, what it is (an incident by its number, title, device and number of
  alerts), its state, since when, and **Open**. A click on the line shows its details: where, since when, how DENIS
  knows, and the next step. At most three lines per group and seven in all are shown; **Show all** opens a group. The
  line about DENIS itself ("DENIS itself: 1 problem. Open Health") sits at the right of the heading.
* **Summary**: yesterday in one sentence and the facts that are not numbers (what is left to review today, the
  posture goals not met, the sites that report, the OT devices). With an AI provider configured and **Settings → AI features →
  Dashboard AI summary** on, a switch **AI | Facts** sits at its right with AI chosen first; your choice is remembered in
  this browser. The AI text is written only when the alerts change, never on a page load, and never drives alerting.
  With AI off there is no switch and nothing mentions AI.
* **One panel with three lists**: **Top exposures today** (the devices with a serious standing fact, each with its
  strongest reason; [how it is ranked](concepts.md#top-exposures-today); the device window shows every reason),
  **Recent alerts** and **Findings needing attention**. The three columns have the same number of rows (two to five),
  so a short list never leaves a hole; **Show all** opens the full page.
* **Trends** (folded under a screen of 1,000 px; the heading opens them), with the period at the right of the first line inside (last 24 hours by default, 7 days, 30 days): **Devices
  online** (with the devices in the register as a dashed line; the space between is offline), **New devices**,
  **Devices by type** (one strip; a part or its legend opens Devices with that type, and **OT devices** opens the OT
  page), **Traffic** (received and sent outside the network; needs `--flows`) and **Alerts raised**, then **Top
  talkers** and **Posture**. Top talkers are totals since each device's own traffic baseline, not a period (hover a
  bar for that device's own start); the gateway and this monitoring host are left out automatically, and **×** hides
  a device for everyone. Posture is always 30 days.

A time chart is one control: point at it, tap it, or reach it with **Tab** and choose a time with **←**, **→**, **Home**
and **End**. The line under the chart says that time, its value and what a click opens. A bar of **New devices** opens
Devices cut to the devices first seen then, and a bar of **Alerts raised** opens the Alerts page cut to the alerts raised
then (each with a chip that says so; a mouse click opens it at once, a tap first shows the line with its link, **Enter**
opens it from the keyboard). The bars of these two charts are counted from the devices' first-seen times and the alerts'
own times, the way the lists are cut, so a bar and its list say the same number. **Show as a list** under them lists
every time that is not empty. A past point of **Devices online** and a bar of **Traffic** open nothing and say why:
only the counts are kept for a past time, not which devices were online or which device sent the bytes (Top talkers
shows the devices).

The parts of Trends are read when they come near the screen, and again at most once a minute while they are on it and
the browser tab is not hidden (another period or another site is read at once); the AI summary is read at most once a
minute too. The numbers and Needs attention follow the console's usual refresh. A part that could not be read says so,
with **Try again**, and keeps what it showed before: it is never shown as empty or as switched off.

![Top talkers](img/top-talkers.png)

The numbers and lists are drawn from state the console already has; Trends cost their own requests only when you
scroll to them. Every other tab is still one click away in the sidebar.

## Tables: columns

Every table with four or more columns has a **Columns** button above it. **Tick** the columns you want to see,
**move** them with the arrows (or by dragging a heading onto another), and **resize** one by dragging the right edge
of its heading (a thin line shows there when the pointer is over the heading; double-click the edge to fit the column to its content, or use the left and right arrow keys on it). **Reset columns** puts everything back.
Your choice is kept **in this browser only**, per table: it does not change what anyone else sees, and clearing the
browser's site data resets it. Sorting by a heading works as before, and the layout stays while the lists update.

A list never scrolls sideways (the [Traffic](traffic.md) page is the one exception, by design): when the columns you chose do not fit the width of the screen, the least important ones
are left out first (on Devices: OS guess, type, MAC, open ports, location, last seen, manufacturer and risk, then IP) and a
line under the list names them; on a wider screen they come back. Columns you resized by hand are kept as you set them.

## Devices

![Devices](img/devices.png)

Every device found. Columns: online dot, risk score, IP, MAC, manufacturer, name (with its icon), type,
location, guessed OS, open ports, last seen. Click a header to sort; type in the filter box to search IPs, MACs,
names, owners, serial numbers, tags and more. A device with more than one address shows the others on a second line
under its IP (cut to fit; point at it to read all of them).

* **Group by** (type, location or owner) breaks the list into sections, each with its own count; a device with nothing
  entered for the field falls into an "unset" group at the end. Sorting still works inside each group.
* **Filters** combines several conditions at once (type **and** location **and** vendor **and** owner **and** a
  substring of the OS guess) — a badge on the button shows how many are set; **Clear filters** resets them.
* **online only** hides silent devices; **needs review** shows the [review queue](asset-management.md#the-review-queue). Both, and **Not managed
  by any tool** below, sit in the **Filters** popover, so the control row is one line from 1280 px wide; the badge on **Filters** counts them with the other conditions.
* **Not managed by any tool** answers *what is on my network that nothing manages?* from what DENIS already knows: the
  devices no management, directory, scanning or endpoint tool reports, and no switch or connector DENIS reads. It says
  *Cannot tell* where a tool could not be asked, and never calls such a device managed or not managed
  ([details](coverage.md#not-managed-by-any-tool)).

![Not managed by any tool](img/not-managed.png)

* **Devices CSV** and **Import CSV** are buttons next to each other; **+ Add asset** adds one by hand.

Group-by and filters are per-browser, like table columns; they narrow what is shown, not what is exported (**Devices
CSV** always exports every device).

**Planned devices** (4.8.0). A device that is ordered but not yet on the network is a *planned device*, a record of its own
apart from the register. The Planned view has its own head (the count, and **+ Add planned device**, **Import CSV…**, **CSV template** and **Export CSV** on the right); the first control of
the row under it is a switch of two buttons, **On the network** and **Planned**; the Planned view lists them by state or by expected date, and the device table never lists one. The addresses are `#assets`,
`#assets/planned`, `#assets/planned/arrivals` and `#assets/planned/import`. Details: [Asset management](asset-management.md#planned-devices).

The **risk score** (0–100) is explained factor by factor on the device page: exposed services (Telnet, RDP…),
how well the device is identified, and its open alerts. Devices you rate *critical* weigh more.

### A device

![The large device window on demo data: the Overview section with the priority, why it is a top exposure, findings and asset information; the other sections are Alerts and incidents, Network, Traffic and History](img/device-detail.png)

Everything DENIS knows: your data (owner, serial number, warranty…), what it *discovered* and the **evidence
behind each guess** ("Why this guess"), IP history, open ports, the learned **traffic baseline** (usual
destinations, ports, volume, active hours), its alerts and the **change history** of your edits. A device on the
Dashboard's Top exposures list also gets a **Why this is a top exposure** section on its Overview, line by line.

A click on a device opens it in a **large window** with five sections on the left (Overview, Alerts and incidents, Network, Traffic, History; Evidence and Sources are two cards at the end of Overview, open until you close them; the cards stand in two columns without gaps, Traffic is one column; Traffic and Network are read by hand until you choose an Auto refresh interval, the same menu as the Traffic page); Escape or **×** closes it, and **Previous** and **Next** (keys **K** and **J**) move through the list it was opened from. The icon at the start of a row (or Shift with a click) shows a narrower **quick sidebar** beside the list instead; press it again to close. Rarely used actions (the same device as…, split, unmerge, Delete) are under **More**. On a phone a tap opens the window full screen. Details: [Opening a device](asset-management.md#opening-a-device).

The **History** section is one list of everything DENIS knows about the device, newest first: its addresses, the switch ports
and VLANs it was seen on, first contacts, alerts, incidents and what was done to it. Pick a group or a period to narrow it;
nothing is stored for it, it is read from what DENIS already keeps ([details](asset-management.md#the-history-section)). The
search box also answers *who had this address then*: type `10.0.20.15 @ 2026-10-21 14:02`.

![The History section of the large device window: the device's addresses, contacts, alerts, incidents and responses in time order, with filters above the list](img/device-timeline.png)

### Editing a device

![Editing a device](img/edit-asset.png)

Name, icon, device type, status, criticality, owner, department, location, zone, Purdue level, asset tag, serial
number, model, supplier, purchase and warranty dates, tags and your own custom fields. **Silence notifications
until** stops chat/e-mail alerts about this one device until a date (for a test bench or planned work); alerts still
show in the console. Saving marks the device as reviewed. Discovery never overwrites what you typed.

The icon row shows the current icon with **Change…** right beside it; that opens a window with all 120+ icons grouped by kind and a search box, and **Automatic** lets DENIS choose from the device type. Picking an icon sets the matching device type; the device type is a list (first entry: *Automatic (detected: …)*).

![Choosing an icon](img/icon-picker.png)

## Alerts

![The Alerts page on demo data: its own page in the Alerts menu item, with the open alerts, their score, type, device and what happened, and a link to the incident an alert belongs to](img/alerts.png)

**Alerts** is the list of every signal; the number beside it in the menu is the open alerts (not acknowledged, not
quiet; old ones too, up to 1,000, then the page says that there are more), in plain colour, because an alert alone is not a call for a person. The head of the page says how many
are open and how many of them belong to an incident, with a link to [Incidents](#incidents). Each alert is **one row of two lines** (54 px): severity and score,
the one sentence (with the *Incident #N* chip), then the device, the kind and the time, and **Acknowledge**; the reasons behind the score are in the alert
dialog, not in the row. *Compact rows* (a switch in the control row, kept per person) makes it one line of 36 px. The sort is a menu in the control row
(priority order, newest, highest score, kind, device, what happened). A row that belongs to an
incident carries a chip *Incident #N* that opens it; **Only alerts outside incidents** hides those rows. Waiting
responses and Autopilot's questions appear in cards at the top of this page.

Things that changed, scored 0–100 (high ≥ 70, medium ≥ 50, low ≥ 30; below the minimum score an event is only
logged). Click an alert for the full story:

![An alert](img/alert-dialog.png)

the rule's name as the title, the one sentence, the facts (device, target, what was seen, how often before), three lines
of guidance (*If it is real*, *Normal if*, *Next step*), and closed sections for *Investigate*, *Score and rule details*
and *Notifications* ([the layout](alerting.md#the-alert-dialog)). **Acknowledge** an alert when it is handled,
with an optional reason (resolved / false positive / expected behaviour); acknowledged alerts no longer count
towards a device's risk score. Tick several rows to acknowledge them together, or **Acknowledge all**. The same
alert kind repeating for the same device is folded into one row ("×12, recurring since…") that expands on click.
**More → Mute this rule for this device…** (administrators; *Never alert on this again* before 4.6.0) stops that rule
for that device without a trip to the Rules page; later alerts are not stored, for the time you choose.
**This is normal…** (editors and administrators) closes the alert as expected behaviour and keeps later alerts like it
out of the alert list for the time you choose (90 days by default), for this rule on this device, for this device and
destination, or for everything ordinary on the device. Nothing is deleted: the quiet alerts are still stored and counted,
and an administrator removes the exception under *Rules → Suppressed by "This is normal"*
([details](detection-rules.md#this-is-normal-and-how-useful-each-rule-is)).

![This is normal](img/this-is-normal.png)

With an AI provider configured, **Ask AI for an opinion** appears in the dialog (*Assess & Explain with AI* before
4.6.0): one click gives the AI's own risk estimate and classification, its reasoning and what it suggests checking, plus —
for alerts about a change from a device's own baseline — a behavior-change explanation. The answer is a closed panel
whose header says the risk in words; it never moves the facts. DENIS's own guidance says what the alert means and what
happens if it is ignored, so the AI's versions of those two are not shown. The AI is told what kind each address of the
alert is (this device, private and whether in a monitored network, or public), so it does not call a private address
external.
Editors can keep talking about the alert under that answer (*Ask a question about this alert…*, up to six questions per thread): pick a suggested
question or type one, and add **What I know** — a fact only you have, such as "the phone switched off right after
this" — which is sent with the question as an unverified claim and never changes DENIS's own severity or score.
**What will be sent** shows the exact text before it goes. The conversation is not kept when you close the alert;
tick *Also keep this as a note on the alert* (or use *Save note only*) to put your note under *History*, where
everyone who can see the alert reads it. **Continue in Ask DENIS** takes the alert along to the Ask DENIS panel.
**Alerts CSV** (a button, next to *show acknowledged*) exports the list. A bar of **Alerts raised** on the Dashboard opens
the Alerts page cut to the alerts raised in that time, acknowledged ones shown too, with a chip **Raised {from} – {to}**
(**×** clears it); the address is `#alerts/time/<since>-<until>` (Unix seconds, the end not included), and a time
older than the alerts the console holds is read from the server.

An alert dialog for an alert that belongs to an incident starts with **Part of incident #N: title (status).** and a link
**Open the incident**. **Show these N alerts in the Alerts list** in an incident (address `#alerts/incident/<id>`)
cuts the list to that incident's alerts, acknowledged ones shown too, with a chip **Incident #N** (**×** clears it).
The addresses `#alerts/<id>` and `#incidents/<id>` are short forms of `#alert/<id>` and `#incident/<id>`; every address
that worked before still works. An alert that is not in the loaded list is looked up among the newest 10,000; when it is
not found there, a message says so (4.10.1).

**Investigate**, a collapsible section in the same dialog, shows the alert in context: the device's other events an
hour either side, what DENIS recorded between the device and the alert's other party, which other devices contacted
that same party, and the incident it belongs to. Traffic between two of your own devices only shows up there with
east-west traffic switched on (Settings → Capture → Network interface; off by default). Each relationship row says who opened
the connection (**Initiated by**: this device, the other side or unknown, confirmed or guessed, with a tooltip), and its
arrow follows that, or points both ways when it is unknown. See
[Relationships](concepts.md#relationships-and-the-investigate-section).

An alert for a **connection from the internet** (`inbound_from_public`) has its own section in the dialog with the
evidence per source: address, name, country, network, threat-list flag, service and port, attempts and completed
handshakes, first and last seen, bytes each way and the other devices it reached. Administrators can mark the port as
expected from there with one click; the source network is covered by **Allow this provider**. See
[Detection rules](detection-rules.md#inbound_from_public-a-public-address-connected-in-needs---flows).

Any public IP address the alert mentions gets its own **Network context** section: the address, its country/ASN/ISP
(or "private"/"loopback"/etc. for one that is not public), reverse-DNS hostname, and — click it — a full detail
panel with coordinates, connection type and which GeoIP database answered. See
[IP enrichment](#ip-enrichment) below for where this data comes from and how to configure it. The same section
appears on the Events page (identical dialog) and, for an address's history, on a device's own panel.

## Incidents

![The Incidents page, with one incident opened: its state, the timeline of its alerts, the devices involved and the buttons to acknowledge or resolve it](img/incidents.png)

**Incidents** is its own page in the menu, right after Alerts (the red number on it counts the open incidents that need a
person: *Act now* or *Investigate today*). Related alerts are grouped into one incident with its own priority (*Act now* /
*Investigate today* / *Review* / *Can wait*), so a device going through several stages of trouble is one row to work
instead of several scattered across the [Alerts](#alerts) page. The line at the top says how many are open and how they
rank; the buttons under it (*Open*, *Acknowledged*, *Resolved*, *All*, each with its count, a list on a phone) choose which
to list. An alert that stays on its own just stays on Alerts — incidents never hide or replace anything there. A
response that waits for your approval stays on the Alerts page; while one waits, a line on Incidents says so and links
to it. Click an incident for its timeline, the devices involved, the findings on those devices, and, with an AI provider
configured, **Assess consequences with AI**; under the timeline **Show these N alerts in the Alerts list** opens Alerts
cut to that incident (`#alerts/incident/<id>`). An incident is worked in three steps (*Open*, *Acknowledged*,
*Resolved*), each recorded with who and when; **Resolve…** needs a reason, and nothing you do to an incident ever closes
a finding. Full details, including what triggers grouping and how incidents reach your notification channels, in
[Incidents](incidents.md).

## Findings

![Findings](img/findings.png)

The page opens with the findings (the first 30, then **Show 30 more**), then **Work items**, then the accepted risks. The time after which DENIS confirms a
behavioural fix is a link in the head of *Work items* (administrators), not a setting on the page.

Each finding is one row: its severity, its title with the number of devices and the date it was first seen, one line of evidence, and the buttons **Check again** and
**Accept this risk…**. **Details** opens why it matters, what to do, the evidence for every device, the device chips and the incidents that involved them.

Standing weaknesses and housekeeping problems that stay until you fix the cause: Telnet or RDP open, a device
marked *lost* still on the network, critical devices with no owner, devices nobody has reviewed, expiring
warranties. Devices with the same problem are grouped, each with why it matters and what to do
([list](detection-rules.md#findings-standing-problems-with-a-fix)).

Findings about software versions (support ended, a known-exploited range) list, per device, the product, the version that
was read from its banner and what it means ([details](detection-rules.md#software-versions-end-of-support-and-known-exploits)).

Each finding has two buttons. **Check again** (editors and administrators) looks again: DENIS scans the devices right now and tells you, device by
device, whether the problem is gone. **Accept this risk…** (administrators) records a decision to live with it, with a
reason and, usually, an end date; the device leaves the finding and appears under **Accepted risks** below, with who
accepted it and why ([details](detection-rules.md#verifying-a-fix-and-accepting-a-risk)).

![Accepted risks](img/accepted-risks.png)

**Order of work** (4.11.0), the second view of the page, sorts what is open into four lanes: *Fix first*, *Verify*, *Plan* and
*Confirm fixed*. Each row says why it is where it is, and devices that one change would fix are in one row
([how the lanes are decided](concepts.md#order-of-work)). **Coverage** and **Posture** are described in
[Control coverage and posture history](coverage.md).

## Rules

![Rules](img/rules.png)

Every detection with what it does, what it needs, whether it is on, its weight (`0` = off, `2` = twice as loud)
its thresholds and a minimum score of its own, plus **exceptions** (devices, device types, tags or networks a rule
stays quiet about), your own **IT rules** (which devices may talk to which addresses and ports) and your own
**OT rules**. The page shows IT and then OT; in each, your own rules come first and the built-in ones follow in
themed groups, closed unless they alerted in the last 7 days. A bar at the top searches (`/`), filters and has one
**+ New rule** menu; a rule's switch saves at once, Quieter / Normal / Louder and thresholds go through a save bar.
**+ New IT rule** and **+ New OT rule** open a dialog that reads as a sentence, with templates, a preview of what the rule would have done and an Undo
after saving ([details](detection-rules.md#your-own-rules-it-rules-and-ot-rules)). Everyone can read the page;
administrators change it. Changes apply
within seconds, survive restarts and are written to the audit log ([details](detection-rules.md)). Administrators
also find **Continue learning mode** and **Forget all learned baseline data** here, and can export the rule
settings as a file and import them elsewhere.

Two more sections sit above the list. **Suppressed by "This is normal"** lists what the button above kept quiet, with a way to
take each exception back. **How useful is each rule** counts, per rule, how many alerts it raised and what became of them
(handled, marked normal, closed automatically, acted on, still open after a week), for 30 or 90 days, with a CSV; it only
counts, nothing leaves the system, and a rule whose alerts are rarely acted on gets a suggestion to quiet it
([details](detection-rules.md#this-is-normal-and-how-useful-each-rule-is)). The **Performance protection** box at the top says
what DENIS does when a rule makes detection late: pause that rule and say so (the default for your own IT rules and the
newer built-in ones), or keep it running; industrial rules are only warned about unless you choose otherwise
([details](detection-rules.md#when-detection-is-overloaded)).

![How useful is each rule](img/rule-outcomes.png)

The page has a second view, **Exceptions, accepted risks & baseline** (a sub-entry in the menu): every place a
rule or finding has been told to stay quiet, and every learned baseline destination, grouped by device in
one searchable list. Removing something here has exactly the same effect as removing it where it was added.

## Compliance

![Compliance](img/compliance.png)

How complete your register is (reviewed, typed, owned, rated, Purdue levels) and how DENIS's capabilities line up
with controls of **CIS Controls v8**, **NIST CSF 2.0**, **IEC 62443-3-3**, **NIST SP 800-82** (through its NIST
SP 800-53 controls), **ISO/IEC 27001:2022 Annex A**, **NIS2 Article 21**, **DORA**, **PCI DSS v4.0**, the
**HIPAA Security Rule**, **SOC 2** (Trust Services Criteria) and **CMMC 2.0** (through NIST SP 800-171): which are
in place, partly or not yet, and why. It is evidence for your own assessment, not a certification. Print the page
to keep it. Since 4.5 the monitoring controls count as in place only while the detector is actually running (when it
has not run its regular check lately they say *partly*, with the reason). A control with no evidence to judge it by
says **not assessed** with the reason, never *in place*: on a console that has seen no device yet (no capture running
and no site delivered data) every control that rests on what is seen, and segmentation when there is no industrial
device and no zone or policy to judge (it said *in place* before 4.5). The controls that rest on settings (the audit
log, the second sign-in step, alert delivery) keep their status. A measure with nothing to count shows *n/a* instead of
100 %. The group headings count *in place* among the assessed controls and name the not assessed ones apart. The same
status is in the API (`not_applicable`, and `not_applicable: true` on a measure) and in saved reports.

## Network

*Network* is a group in the left menu with nine pages: **Map**, **Equipment**, **Addresses**, **Service checks**, **Sign-ins**, **Log messages**, **Configuration changes**, **Response** and **Network setup** ([Service checks](service-checks.md), [RADIUS accounting](radius-accounting.md) and [Configuration changes](config-changes.md) describe three of them).

**Map** draws your equipment (switches, firewalls, routers, access points, controllers) with the cables between them, internet side
on top, and the devices under each switch port or access point; from 40 devices on a site they are grouped into one box you can open.
Pan and zoom with the mouse, a trackpad pinch or the +/- buttons; **Fit** shows everything; drag a box to place it; **Hide from map**
removes noise (nothing is deleted); search, filters and a minimap keep a large site usable; **Full screen** gives the map the whole
window. Click a box for its details, its ports and the actions you may take on it. Each cable says how DENIS knows it: confirmed (the
equipment announces it over LLDP or CDP), a best guess from the forwarding tables, or set by hand ([details](switches.md)).
Administrators save the layout for everyone (it saves by itself); everyone else can rearrange the map for their own view.
A search shows a device that is in a closed group or on a hidden box only for now: the saved layout does not change.
The picture shows a generated example network with its groups: the box *18 Wi-Fi clients* is selected, under the access
point they are on, and the side panel lists them.

![The Network map, with a group of Wi-Fi clients under their access point](img/network-map.png)

With the keyboard, Tab to a box and press Enter to select it, then the arrow keys move it 10 px (Shift: 50). On a touch screen one finger pans (or drags a box) and two fingers pinch to zoom. With more than 1,500 devices open at once the devices are drawn on a canvas under the map to keep it quick; they can still be clicked, dragged and moved with the arrow keys, but a device drawn that way has no tooltip and is not in the keyboard's Tab order (use the search box).

**Equipment** is one table: every switch DENIS reads and every firewall, controller or cloud platform it acts through, with its state
in words, when it was last read and what DENIS can do with it. Open a row for the ports as a grid; a controller row (UniFi, Meraki)
opens into the access points and switches it manages, read only, with the number of clients each one carries. The *Experimental* tag marks a
product DENIS cannot yet act through without the lab settings ([what was verified](nac/validation.md)). An administrator of the whole
installation can keep the configuration files of a device there, encrypted (**Configuration files…**, 4.11.0; [details](config-files.md)).

![Equipment](img/equipment.png)

**Addresses** lists your monitored networks with how many of their addresses a device was seen with in the last 7, 30, 90 or 365 days, how
many are without a record, and where DENIS cannot tell; *Show addresses* opens the list of one network
([what "without a record" means](asset-management.md#addresses-of-your-networks)).

![A controller row opened: the access point it manages and how many clients it carries](img/network-equipment.png)

**Add equipment…** starts with the product: DENIS then asks only for what that product needs, tests the connection, and says
what it can do with it (read the cables, place devices on ports, block, quarantine, end sessions). Type a vendor or product in
the search box or pick a card; a gateway DENIS has already seen is suggested at the top. *Any switch with SNMP* reads any managed
switch with the standard tables; its port actions are Experimental. *I do not know* asks one address what it is (SNMP, its web
page, LLDP); on a console started passive only it says beforehand that the probe still contacts that address (an explicit,
audited action, not refused).

![Add equipment: pick the product](img/network-add-equipment.png)

**Network setup** is the guided setup in seven steps: *Discover* (what DENIS has already found, passively), *Confirm the gateway*, *Add equipment*,
*Same device?* (interfaces of one machine), *Cables DENIS is not sure about*, *Write credentials* and *Dry run*. Every step can be
entered again later. A connector whose test could not try it for real (*Not testable before a real action*) leaves *Write
credentials* waiting for you: DENIS cannot act through it yet. Nothing is written to equipment before you press a button of its own, and the dry run only asks what is possible.

![Setup in seven steps](img/network-setup.png)


**Response** starts with one strip: whether enforcement is on, the hourly limit, what your account may do and whether experimental actions
are allowed. Under it are every response in force (*Currently blocked by DENIS*, with **Release**, **Extend** and **Details**), the
responses waiting for your approval and the hands-off devices ([Enforcement](enforcement.md)). The picture uses stand-in
data, because a demonstration console never switches enforcement on.

![Network → Response: the strip, the responses in force and the hands-off devices](img/network-response.png)

## Zones

How your network is meant to be divided, and whether traffic keeps to it ([Zones and policies](segmentation.md)). Anyone
with console access can look; administrators create and edit. Three views:

* **Matrix** (the default) — every pair of zones with what crossed between them in the chosen window (last day, 7 days or
  30 days): a violation, unreviewed traffic, allowed, or nothing seen. Click a cell for what is behind it and, as an
  administrator, to allow or deny that pair.
* **Zones** — the named groups of devices, with their trust level, inbound and outbound defaults and how many devices
  each one holds; *Add a zone…* (administrators).
* **Policies** — the zone policies and allow-lists, and your IT and OT rules that use a zone, each with its history.

Nothing here blocks anything by itself. A policy can only feed blocking when an administrator also marks it for
automatic enforcement, which is experimental and off by default ([Enforcement, automation](enforcement.md#automation)).

## OT

![OT](img/ot.png)

For industrial networks ([OT guide](ot-guide.md)): industrial devices with their Purdue level, zone and the
protocols they speak (S = answers requests, C = sends them), the **communications matrix** (who talks to whom over
Modbus, S7, EtherNet/IP, DNP3, BACnet, OPC UA, IEC 104, with counts of reads, writes and control commands), and
the functions each path uses (**Commands seen**: click one to be told whenever it is sent) and the open OT alerts.
Filter to *writes / control commands only* to see who can change a process.
Under the matrix, *Engineering file (IEC 61850 SCL)* imports a station's SCL file (administrators) and shows which observed
publishers and servers are in it and which engineered IEDs have not been seen ([OT guide](ot-guide.md#scl-import-iec-61850-engineering-file)).

## Software

Every product and version DENIS has read from a service banner (SSH, HTTP, FTP, SMTP, MySQL/MariaDB), grouped by
software instead of by device, with a status per row: known-exploited, end of support, end of support soon, or
no known issue — the same data the Findings page checks, seen fleet-wide. Click a device count to see which
devices run that version.

## AI services

A page of the *Governance* group, directly after *Software* (4.8.0; the addresses are `#ai-services` and
`#ai-services/<service id>`, which opens one service unfolded). Every reader may open it. It answers *which AI services do
the devices on my network use, and what did I decide about each?* It is not a label feature: it is opt-in recording, like
passive DNS, and it carries no *Experimental* mark.

* **One row per AI service** that was used in the chosen period (7 or 30 days): the service with its vendor and kind and
  whether the list's row is *documented* or a *best guess*, **Your decision**, the number of devices, users, sites, first
  and last seen, the days it was used (a strip of days with its sentence) and the bytes sent and received. Bytes are marked
  with **≈**: they are counted by the address a device looked up, so they are a best guess, and the page says *not counted*
  while following connections is off. Click a service name to unfold the devices that used it, with their site, department,
  type, days, bytes and how DENIS saw them (DNS answer or TLS server name), and a link that opens the device window.
* **Your decision** is *Allowed*, *Not allowed* or *Not reviewed*, each with a mark, the word and a border form, never colour
  alone. An administrator of the whole installation changes it in the row (it saves at once, a notice offers **Undo**; with a
  site chosen it changes that site's own decision, and *Same as everywhere* removes it); everyone else sees it. A decision
  changes alerts, not traffic: nothing is blocked. The page works for the decisions even while the overview is off.
* **Filters**: search (service or vendor), the period, site, department, device type and the decision.
  **Export CSV** gives one line per device, service and day ([API](api.md)).
* **Shared names (may include AI)** and **On the list, not seen in this period** are folded lists under the table. The first
  are names that Microsoft 365 or Google share with other services: listed, never counted.
* **User names** are shown only to a person the identity setting allows (*Network → Sign-ins → Setup*); an API token and an
  MSP technician never see them, and no report holds one.
* **What it cannot see**, on every state of the page: DENIS sees that a device talked to an AI service, never what was said;
  a device that hides the names it looks up (DNS over HTTPS, Encrypted Client Hello, a VPN) is missing, not zero; the AI part
  of a suite, and an assistant inside an app, make no separate traffic; the list is short and sourced, not complete.

In the **device window**, while the overview is on, Overview carries the line **AI services** (up to three, for example "ChatGPT
(daily), Anthropic API (3 days)", each a link to its row here, then "and 2 more") and Traffic carries the card **AI services**: per
service your decision, the days, the hours of the day in words (with a strip beside them, never a colour alone), the bytes with **≈**
(a best guess), how DENIS saw it and a link to the open alert when 20 MB or more were sent in a day. While it is off, Overview says
"not recorded (the AI use overview is off)" with a link to *Settings → Data*, and Traffic shows nothing. A device that answered as an
AI server (Ollama, for example) also has the card **AI server on this device** in Overview: the service, **✓ confirmed by its
answer** or **≈ (port guess)**, and, when the internet reached it, the finding from the open alert with a link to the alert (DENIS
does not change the server). A confirmed one is also a [finding](detection-rules.md#ai-servers-as-findings) (4.11.0). The **Dashboard** has a card **AI on your network** (third card of the last row) only while the overview
is on: how many devices used how many AI services this week, and per service **This is fine** (administrators; Allowed for the whole
network, with **Undo**), *You said this is fine*, *You said no* or *Not decided yet*, and **Show for** a person's devices.

The switch and the time the lines are kept are in *Settings → Data → AI use overview* (`#settings/data/ai-use`), off by
default, with a dialog that says plainly that this is a record of who used what and, in a company, monitoring of staff.
Nothing about AI traffic is verified on a real network yet. More: [AI visibility](ai-visibility.md#the-ai-use-overview).

## Traffic

One list of what all devices talked to, newest first (group *Records*, before *Events*): a connection relation per
device, remote address, transport and service port, and the names devices looked up. Filter by address, range, port,
transport, direction or name; **Refresh** or **Auto refresh**; choose and order the columns, and drag the edge of a heading to change a
column's width (double-click fits it to its content; this is the one list that scrolls sideways when its columns are wider than the window). Click a row
(or press Enter on it) for a dialog with every field of the record, also those of hidden columns, each with a Copy button. A row is a relation, not
one connection. Details and limits: [Traffic](traffic.md).

## Events

Every event, including the low-scoring ones that never became alerts. Useful when you wonder *"did it notice
that?"*. Click a row for the full story.

## Health

![Health](img/health.png)

The **Health** page (in the group *Manage*) answers "is DENIS itself in good shape?". Problems come first, in plain words: the
capture is not running, packets are being dropped (DENIS too slow for the traffic, or a mirror port carrying more than
one machine can process), a network sweep is late, the disk holding the database is nearly full, or there is no
recent backup, and also the quieter ones where DENIS works but some data is missing: the packet parser crashed on a packet,
a remote agent's clock is so wrong that its records are dropped, a switch could only be read in part, alert notifications
were dropped ([Operations](operations.md#health-warnings-that-point-at-data-you-cannot-see)). The menu shows how many problems there are. Below: version and uptime, database size (and how much
of it is free space), free disk, packets dropped, the last sweep, and how many rows each table holds (what to look at
when the database is bigger than expected). **Internet connection watch** counts the packets the capture skipped when a
burst of internet scanning reached its per-window limits (zero normally).

**What DENIS cannot see** is a section of this page (open by default): per capture interface, what arrived and what was lost or could
not be read on the way, the networks and VLANs DENIS was told to watch against the ones it actually saw, and one plain sentence of
advice for each problem. Each row says whether it was *measured*, *estimated* or is *not measurable*; the page never claims to see
everything ([details](visibility.md)). The numbers in the picture are made up for the example. **Detection rules**, further down, shows
what each detection costs and which rules were paused for being too slow ([details](operations.md#what-each-detection-rule-costs)).

![What DENIS cannot see](img/visibility.png)

A device's **Overview** section has a switch, **Alert on every connection from the internet**, for a device that must never
be reachable from outside; and **Recent connections** (Traffic) shows, per address and service, who initiated the traffic
(**Initiated by**) and what the connection was, at one of three levels of certainty: confirmed by content, port guess or
not decided ([details](connection-protocols.md)).

**This computer** (4.8.0, a section of this page): the figures of the machine DENIS runs on (processor use, memory, swap, disks,
network interfaces and the clock), read from the operating system, with a link to *Settings → System* where the computer and
its care are. **Optional recording** lists the records that are off by default, one row each with its state and one figure
(east-west traffic, passive DNS, the internet connection watch, the shipped lists and the AI use overview, with a link to the
setting).

The backups themselves (the daily one, *Back up now*, the list to download or delete) are under *Settings → Data → Backups*
([Operations](operations.md#backup-and-restore)); this page shows how many there are and how old the newest is.

## Sites

![Sites](img/sites.png)

The local collector and every remote **agent** that reports to this master (outbound connections only). An
administrator issues and revokes one **token per agent** here, and can **delete a site** together with every
device it reported (the site id has to be typed back to confirm; since 4.5 the site's agent token is revoked with it, so the
running agent does not bring the site back at its next report, unless *Keep the agent token* is ticked). Each agent shows
its version, **outdated** when it is older than the master, the result of its last update and, for an administrator,
how its last report was encrypted (4.11.0), an **Update** button (and **Update all outdated** above the table); how agents are updated is set under *Settings →
System → Updates for remote agents* ([Updates](updates.md#updating-remote-agents)). See
[Deployment](deployment.md#multiple-sites-agents).

## Alerting (administrators)

*Settings → Notifications.*

![Alerting](img/alerting.png)

Where alerts go outside the console: Slack, Microsoft Teams, Discord, PagerDuty, Pushover, ntfy, e-mail, Jira, ServiceNow and a signed webhook, each
with its own minimum score, its own **Delivery** choice (every alert individually, or grouped into
[incidents](incidents.md#turning-it-off-and-sending-incidents-out)), a **Test** button and live delivery status.
**Maintenance mode** silences everything for 30 minutes to 7 days, and **Group related alerts into incidents** (on by
default) turns the correlation itself on or off network-wide ([details](alerting.md)).

## Users (administrators)

![Users](img/users.png)

Accounts and roles (*viewer* reads, *editor* also edits devices and acknowledges alerts, *admin* also manages
users, settings and rules) and **API tokens** for scripts and Grafana.

**API tokens (4.3)** reach only the areas you tick (devices, alerts, network, reports, metrics and so on), each at *Read* or
*Read and change*, and never administer anything. A token expires (90 days by default; *Never expires* is allowed, with a
warning), can be **narrowed** later but never widened, **rotated** (the old value keeps working for a grace period you choose)
and **revoked**. *Acts as* lets a token work as a service account (a viewer or editor account you made for it), with that account's
site access, so a token can be limited to some sites. The token itself is shown once, when it is made ([API](api.md#api-tokens-for-scripts-and-integrations)).

![API tokens: the form, and the two tokens made as an example](img/tokens.png)

**Sites** (per user) opens which sites — the local network, or a remote agent — that person may see or change:
**full access**, **read only**, or **no access**. Nothing is set by default, which means full access everywhere,
same as before this existed; an administrator restricts a user only by opening this and choosing otherwise.
Useful for an MSP whose technicians should only see their own customers, or to keep a sensitive site out of a
viewer's sight entirely.

![The console of a site administrator: no Users and no Audit log in the menu](img/site-admin.png)

**Site administrators (4.3).** An administrator with *read only* or *no access* on any site is an administrator of
its other sites only, marked *own sites only* in the list. It sees and changes only the sites it may change, acts
(plan, apply, undo, extend) only through switches and connectors bound to those sites and only on a device DENIS knows
there, can switch enforcement off but not on, and confirms identity questions (links, suggestions, a shared hardware
address) for its own rows. Users, Audit, Settings of the whole installation, rules, Autopilot, joins and adding or
binding equipment stay with administrators of the whole installation; the server refuses them (`403`), the console
hides Users and Audit. A site without an entry for the account counts as full access, also a site added later (a
new agent): give a site administrator *no access* on every site it should not manage, and check its entries whenever
a site is added. At least one enabled administrator of the whole installation always remains: limiting,
demoting or disabling the last one is refused. If that state is reached anyway (a restore), Health says so and
`denis user sites-clear <name>` on the server lifts an account's site limits.

*Updating from 4.2 or older:* before 4.3 an administrator's site access changed nothing; from the first start of 4.3
an administrator with *read only* or *no access* on a site is a site administrator. Health names these accounts for
30 days (to administrators of the whole installation; other readers see how many). If every enabled administrator
would become one, the oldest administrator keeps the whole installation: its *read only* and *no access* entries are
removed, and the audit log shows it. Check the Users page after the update.

## Settings (administrators)

![Settings → System on demo data: the license, updates and how remote agents are updated; the other categories are in the sub-menu under Settings](img/settings.png)

Everything about the installation that is not about people, in twelve categories shown as a sub-menu under
*Settings*: System, This computer, Notifications, Sign-in & security, Capture, Response policy, Data, Integrations, AI features, Autopilot,
MSP, and Branding. (Before 4.9.0 *This computer* was part of *System*, and *MSP* and *Branding* were three categories named *MSP management*, *MSP customers* and *Branding & MSP*; every old address still opens the right place.) Under *MSP*, *Technicians* (4.10.0) lists the MSP's technicians: add one
(its password is shown once), choose the customers it may open, disable it, give it a new password or remove its second
steps; changes that give access ask *Confirm it is you* (your password and a code of your authenticator app). Above it, *Set
up this DENIS as an MSP* (4.10.0, slice 2) lists what an MSP needs, each line done, to do, needs attention or DENIS
cannot tell, with *Test now*; below it the customers list works with your own console session (no operator sign-in):
add a customer with an invitation and watch it wait for the customer (*Waiting for the customer, 23 h left*, the wrong
words tried, *Paired*), give technicians access, suspend, remove, set the portal domain and rotate the signing key.

* **System** — license, updates (check, install now or later, include pre-releases, and "If GitHub is unreachable, try
  usedenis.com"; the result of the second release signature, 4.11.0), how remote agents are updated (manually by default, automatically, from the internet or from this
  master), restart / shut down, and the setup guide (the first-run page, which you can open again here).
* **This computer** — the machine DENIS runs on, **Looking after the computer** (the host helper: its switch,
  the updates of the operating system, restarts, the CPUs DENIS may use and the host jobs; Experimental, off by default,
  [details](host-care.md)) and the **diagnostic bundle** (a file made on this computer, after you have seen exactly what it holds, with addresses left out unless you tick them).
* **Notifications** — the channels alerts are sent to ([Alerting](alerting.md)).
* **Sign-in & security** — who must use a second step, passkey-only sign-in, single sign-on (OIDC), the HTTPS
  certificate (download the local CA, or use your own).
* **Capture** — what DENIS sees: the discovery and mirror interfaces and the agent listener (under *Advanced*: east-west traffic,
  passive DNS and IEC 61850 Sampled Values, each off by default), duplicate packets (counted by default), **Separate networks**
  (below), watched VLANs, monitored networks and active probing, certificates and web pages, the connection stability test,
  **Quiet targets** (4.11.0, Experimental, off by default; [details](quiet-targets.md)), Network Intelligence (GeoIP / reverse DNS), and on Linux the **Capture method and workers** card (AF_PACKET ring or libpcap, how many capture workers per interface, and since 4.9.0 the processor cores the capture threads may use; see [Deployment](deployment.md#capture-backend-the-af_packet-ring-on-linux) and [Processor cores for capture](deployment.md#processor-cores-for-capture)). The switches and connectors are under *Network → Equipment*.
* **Response policy** — what DENIS may do: the switch that lets administrators block a device (off by default), its hourly limit,
  the lab settings for experimental actions and automation. What is in force is under *Network → Response*
  ([details](enforcement.md)).
* **Data** — the backups, their schedule and their encryption with a passphrase (4.11.0; [details](operations.md#backup-and-restore)), data retention, the **space for connection records** and the **connection lines** card (the switch *Record each connection*, the
  limit of new records a second, what is recorded and lost, *Delete all connection lines*; [details](operations.md#connection-lines)), the **AI use overview** (4.8.0: the switch, off by default, with its dialog about staff
  monitoring, the time the lines are kept and *Delete all AI use records*; the page is *AI services*), the software-version data (end-of-support, known-exploited and EPSS refreshes, custom
  CVEs), threat list sources (the auto-fetched abuse.ch, Spamhaus and Tor exit blocklists, each independently schedulable, and
  the free **abuse.ch Auth-Key** that ThreatFox needs), and demo data: load a fictional company to explore, remove it, or **erase all data** when you are ready
  for the real network ([details](operations.md#demo-data-and-starting-clean-erase-all-data)).

  ![Settings → Data → Connection lines: the switch Record each connection, the limit of new records a second and Delete all connection lines](img/settings-connection-lines.png)
* **Integrations** — SIEM / log export, CMDB import (Entra ID, Intune, Active Directory, Jamf Pro, Azure, AWS,
  GCP) and the vulnerability scanner (Nessus). The **Syslog input** (4.8.0, Experimental, off by default: DENIS receives
  the log lines your equipment sends, lists and searches them, and alerts on a reported burst of failed sign-ins or a
  configuration change; [details](syslog-input.md)) is under *Network → Log messages* since 4.9.0; Integrations keeps a pointer row to it.
* **AI features** (the menu text was "AI" before 4.8.0; the address `#settings/ai` is unchanged) — the optional bring-your-own-key
  AI features, each with its own switch, grouped by when they call the provider (only when you click, or in the background), and their usage counters. It is about the AI that DENIS itself uses, and says where to find
  *AI services*. Below it is the **MCP card** (4.8.0, Experimental): assistants that read DENIS through the Model
  Context Protocol, with its own switch, the typed phrase and the password ([details](mcp.md)).
* **Autopilot** (marked *Experimental*) — the mode (off by default, shadow, active), the shadow report, what it may do on
  its own, answering from a phone, and the optional AI model ([Autopilot](autopilot.md)).
* **MSP** — pairing this installation with an MSP using an invitation, the level the MSP
  gets, co-approval, *What the MSP did*, *Disconnect* and *Unlink* ([MSP management](msp-management.md)); on an MSP's own console, also its customers and how they are set up.
* **Branding** — name, logo, colour, default theme and language; the MSP view.

Deep links like `#settings/tls` still open the right category.

**Finding your way in Settings (4.10.0).** Every box of Settings is a card with a visible edge and a title; text columns stop at
about 70 characters and a card at 880 pixels, so a long page reads as a stack of cards. Above the cards:

* the title names the category you are in (*Settings · Data*);
* **Find a setting…** searches every category at once, by the words of the category names, the card titles and the field labels, in the language of
  the console (accents and capitals do not matter; every word you type must be in the text). Arrow keys and Enter choose a result, Escape clears the
  field; the result opens its category and brings the card or the field into view, marked for two seconds. It finds what the page already shows:
  the cards that DENIS draws from the server when their category opens (the connection-record space, the AI lists, MSP, MCP) are found by their
  titles until that category has been opened once, and their fields afterwards;
* **On this page** is a row of links to the cards of the category that is shown (on a page of one card, such as Notifications, to the parts inside it).
  It is not shown on Autopilot, which has tabs.

**Autopilot has four tabs**: *Mode* (the mode, what waits for you, the action classes and limits, the protection checklist and the guided setup),
*Shadow report* (the report and the decision log), *Phone approval* (channels, phone, quiet hours and the daily briefing) and *Model* (the optional AI
model and what may leave this machine). The status line, the Experimental notice, the pause and the **Switch Autopilot off** button stay above the tabs
whichever tab is open. The addresses are `#settings/autopilot` (Mode), `#settings/autopilot/report`, `#settings/autopilot/phone` and
`#settings/autopilot/model`; the old address `#settings/autopilot` still opens Autopilot.

**Separate networks.** Interfaces that see the same network share one VLAN numbering and one address range. When one DENIS watches
mirrors of two plants that both use VLAN 10 and 10.0.0.0/24, give the interfaces of the second plant a network name here: the
same VLAN and address are then a different network, not a conflict ([details](concepts.md#sites-agents-and-the-master)). Leaving
the name empty means *the same network as the other interfaces of the site*; it never loosens an enforcement check.

![Settings → Capture → Separate networks](img/settings-capture-networks.png)

**The abuse.ch key.** The ThreatFox list (malware server addresses and, since 4.3, domain names) and, since 4.4, the URLhaus list need a free Auth-Key from your
abuse.ch account (one key for both). Paste it under *Settings → Data → Threat list sources*: it is stored encrypted, sent only to threatfox-api.abuse.ch and urlhaus-api.abuse.ch,
and never shown again (the box shows only whether one is saved). Without a key neither is fetched, and the box says so.
The picture shows the box with no key.

![Settings → Data → Threat list sources: the abuse.ch key box with no key](img/settings-abusech.png)

**Your own lists.** Under the built-in sources, *Settings → Data → Threat list sources → Your own lists* is where an administrator adds
lists of addresses, networks, domain names and web addresses of his own: a file on a web server, a TAXII 2.1 server (each collection
you tick becomes a list), a MISP feed, pasted text or an uploaded file, as many as you like. Each list shows its state, last fetch,
entries by kind, action, next fetch and memory, and has **Test** (changes nothing), **Refresh now**, **Edit** and **Delete**;
credentials are write-only. The page, the dialogs and what each switch costs are described in [Threat lists](threat-lists.md#using-the-screen).

## IP enrichment

![Network Intelligence](img/network-intelligence.png)

Every public IP address the console shows (Alerts, Events, a device's Recent connections and IP history) gets a
flag, AS organisation, ASN and reverse-DNS hostname right next to it — no extra click needed. The flag comes first,
with the country's name as a hover tooltip rather than spelled out in text; the reverse-DNS hostname, usually the
longest part by far, sits on its own line underneath. A private/loopback/link-local/multicast/reserved address is
never geolocated at all, only classified as such. Clicking the address itself still opens a full detail panel with
coordinates, connection type and which GeoIP database answered.

Under *Settings* → **Capture** → **Network Intelligence**:

* **Reverse DNS**: on by default (resolver `1.1.1.1`, secondary `1.0.0.1`, 2000 ms timeout) — change the
  resolver(s) and timeout, or switch it off entirely.
* **GeoIP database**: **DB-IP Lite** by default (free, [CC BY 4.0](https://db-ip.com)), or point it at your own
  MaxMind-format `.mmdb` file(s) if you have a licensed database — DENIS never distributes one for you.
  **Automatically update** is on by default (monthly) — DB-IP Lite downloads and installs its own current release
  on its own, so a fresh install never has to wait for someone to notice a manual button. Choose Daily/Weekly/
  Monthly, or turn it off for on-demand-only ("Update now"). The provider/version/last-updated date is shown live,
  and a Settings save takes effect immediately, no restart.
* **Cache**: GeoIP answers are kept for 30 days, reverse-DNS answers for 24 hours, by default — both adjustable.
  The same address is never looked up twice while its cached answer is still fresh, however many alerts mention it.
* Nothing about this ever slows down or blocks device discovery, alerting or event processing: enrichment happens
  in the background, and a page of alerts shows whatever is already known rather than waiting on a lookup.
* **Looked up ahead (4.9.0)**: every 5 minutes DENIS takes the outside addresses your devices used most in the
  last hour (at most 500, those used by the most devices first) and asks for the ones not fresh in the cache, so the
  Traffic page and the API mostly find the name, country and network owner already there. Only public addresses are
  asked for, through the same queue, resolver, outbound rule and cache times as above; with reverse DNS off and no
  GeoIP database it does nothing. It runs as its own background task, never on the capture path (capture workers,
  flow lane, detector). `GET /api/ip-enrichment` shows when it last ran (`last_warm_at`) and how many addresses it
  asked for (`warmed`).

## Users: second step and Sign-in & security

The *Users* page shows how each person signs in (authenticator app, passkeys), and **Reset** removes somebody's
authenticator app after a lost phone. Under *Settings* → **Sign-in & security** an administrator can require a second
step for administrators or for everybody, and, separately, require a **passkey only** (once a covered person has
added one, their password no longer opens a session).

## Audit log (administrators)

![Audit log](img/audit.png)

Every sign-in, change, user, token, channel and rule edit with who did it, filterable by text and by range. The newest 2,000 entries of the
range are read at once; **Read older entries** under the table reads the next 2,000 (4.10.1).

## My account

![My account](img/account.png)

Click your name in the header. Every box on the page is a card. Here you change your **password** and manage your **passkeys**: sign in with a
fingerprint, face, device PIN or security key instead of a password, one per device ([details](security.md#passkeys)),
and an **authenticator app** as a second step after the password, with recovery codes ([details](security.md#authenticator-app-totp)).

## Reports

![Reports](img/reports.png)

The **Reports** page (*Governance*) keeps snapshots of your network on the DENIS server. A report is a self-contained
page: summary, compliance overview, findings, accepted risks, trends, devices by risk, alerts and lifecycle. It
carries your branding. **Open** it, **Download** it as one HTML file, or print it (or save it as PDF) to hand to a
client or an auditor.

* **Make a report now** (editors and administrators) for the last 7 days up to a year. The report is stored, so
  last month's is still there next month, exactly as it was. When it is ready the page says so with an **Open** button; no window opens by itself.
* **Schedule** (administrators): every week or every month, covering a period you choose, optionally e-mailed as a
  link when ready. The list says under each scheduled report whether it was e-mailed ("E-mailed to 3") or why not
  (no public URL, no e-mail channel, or the mail server's error); one attempt is made per report. DENIS keeps the newest N scheduled reports and removes older ones; of the reports you made by
  hand it keeps the newest 500 (*Keep the newest reports made by hand*, 1 to 1,000; 50 before 4.7.0), each kind on its own. The oldest beyond these numbers are removed when a new report is saved (also the first time after an update, when more than 500 reports made by hand are kept), and each such removal is one entry in the audit log (`report.prune`: how many, and the limit). Deleting a report is an administrator's action and goes to the audit log.
* **Share…** (administrators) turns on a link that opens the report **without signing in** — the dialog says so
  plainly; **Stop sharing** invalidates it immediately.
* With *Settings → AI features → Security reports* on, a saved report also carries a short AI-written summary; the live
  `/report` never does.
* A saved report also carries the section **AI use** (4.8.0; after Alerts): the AI services used, your decision for each as
  it stood that day, the uploads above the threshold, and the AI servers found. It is frozen like the rest, holds no user
  name, and is left out when there is nothing to say ([AI visibility](ai-visibility.md#in-a-saved-report)).
* Reports are kept in DENIS's database, so they are included in backups, and **Erase all data** removes them too.

`/report?days=7` still gives a live report that is not saved (see the [API](api.md)).
