# Asset management

DENIS keeps two kinds of information about a device, deliberately apart:

* **Discovered**: what the network shows (MAC, IPs, hostnames, ports, fingerprints). It updates itself.
* **Entered**: what you know (name, owner, serial number…). DENIS **never overwrites it**, however often the
  device is rescanned.

Where they disagree, *your value wins*: a corrected device type or OS is used in the list, the risk score,
exports and reports (the original guess stays visible as "Discovery guessed…").

## Opening a device

One rule: **a click on a device opens the large device window**, wherever the device is shown (the Devices and OT devices
lists, Top exposures on the Dashboard, a link in an alert, an incident, a finding or the map). The window shows everything
about the device in five sections on the left (Overview, Alerts and incidents, Network, Traffic, History), with the
device's name, chips and action bar above them. **Evidence** (why DENIS thinks the device is what it is, open ports,
fingerprint) and **Sources** (which collectors saw it, directory, device management and scanner records) are two cards at
the end of Overview, each with a one-line summary; they are open, and you can close one by pressing its heading. The
addresses `#device/<id>/evidence` and `#device/<id>/sources` open Overview and bring that card into view. Escape, the **×**
or the browser's Back button closes
it.

* **How the cards are laid out.** On Overview, Alerts and incidents and Network the cards stand in two columns (one column
  when the window is narrower than about 870 pixels). A card goes into the column that is shorter so far, so a short card
  never leaves a white gap beside a tall one. The order of the cards is the same on every device: first whether it is a
  problem (Priority, then Asset information, the reasons, Findings), then the detail, then the settings of the device. The
  cards are placed when a section is shown, once more when it has finished reading, and when the window is resized; they do
  not move when a section is refreshed, when you open or close a card, or while you work in one. The **Alerts** card is
  one full-width card, because each alert is a sentence. **Traffic** is one column of full-width cards.
* **Traffic and Network: Auto refresh is off.** These two sections are read when you open them, and again when you press
  **Refresh** (the line beside it says when it was read, "Read at …"). On Network, **Refresh** reads every card of the
  section, including *Talks to on this network*. Press **Auto refresh: Off** to open the same menu as the Traffic page
  (Off, 5 s, 10 s, 30 s, 1 min, 5 min); the section is read at once and then again one interval after each read has
  ended. Choose another interval to change it, or **Off** to stop. While it is off, nothing on the section is read in the
  background; a read that is still out is waited for (reads never overlap; one with no answer after 45 seconds is given up and the
  card says *Cannot reach the server*), and nothing is read while the browser tab is
  hidden, while another section is shown or after the window is closed. The choice belongs to the open window, one choice
  for both sections (one timer, the one that reads the section you see): it is off again for every device
  (also after **Previous** or **Next**) and when the window is closed. While it is on, a card under the pointer or with
  selected text is left as it is until you move away. The table of **Recent connections** keeps its sort, chip and
  "Show more" when the section is read again. The header, the chips and the band above the sections (what is in force on
  the device) are still brought up to date every 10 seconds, whichever section is shown.
* **The icon at the start of a row** (Devices, OT devices, and each line of Top exposures) switches the **quick sidebar**
  on and off: a narrow summary beside the list (priority, the newest alerts, open findings, where the device is plugged in,
  key facts, and the action bar). The icon shows as pressed while its sidebar is open; press it again, or press Escape,
  to close it. The icon of another row moves the sidebar to that device. A click on a row (not on the icon) opens the large
  window instead, and the sidebar closes. The sidebar also closes when you leave the page or the row leaves the list
  (a filter). It has no address.
* **Shift** with a click on a row (or Shift+Enter on its name) does the same as the icon.
* **On a phone** (640 pixels wide or less) the icon is not shown and there is no quick sidebar: a tap opens the large
  window full screen.
* **The address.** An open window has an address, `#device/<id>` or `#device/<id>/<section>`, where the section is
  `overview`, `activity` (Alerts and incidents), `network`, `traffic`, `evidence`, `history` or `sources`. Without a
  section, or with a name DENIS does not know, it opens on Overview. Opening an address, or reloading the page on it,
  opens the window. Closing it returns to the page you came from.
* **Previous and next.** When the window was opened from a list, **Previous** and **Next** (keys **K** and **J**) show the
  device before and after it in that list, as it was sorted and filtered when you opened the window, with its position
  ("3 of 40"). They do not wrap round at the ends. A window opened from a link in an alert, or from a pasted address, has no
  list and no such buttons.
* **Rarely used actions are under More.** The action bar shows **Edit asset**, **Mark as known** (when the device needs
  review), **Respond…** and **Exceptions & baseline**. Under **More**: *This is the same device as…*, the marks and
  splits of a hardware address used by more than one device, *Unmerge*, and **Delete**. Which of them you see depends on
  your role; a person who may not change anything sees none of them. In the quick sidebar **Exceptions & baseline** is under
  **More** too.
* The first time the large window opens in a browser, a line under its header explains the icon; **Got it** ends it for
  good in that browser.

**What a connection was.** In the **Traffic** section the list *Recent connections* (before 4.8.0 *Recent destinations*) and, in
**Network**, *Talks to on this network* name the protocol of each connection at one of three levels that are never mixed:
**confirmed by content** (DENIS recognised it in the first packets, on any port), **port guess** (the port number usually
belongs to a protocol; a hint, never a protocol) and **not decided**. Alerts that name a protocol known from the port alone
carry the tag *(port guess)*. The levels, the reasons and the limits are on [What a connection was](connection-protocols.md).

## One device, several interfaces

A laptop on Wi-Fi and in its dock, or a server with two network cards, has several hardware addresses. **This is the same
device as...** (under **More**), a suggestion an administrator confirms, or the device's own report links them into one device:
one row in the list, one risk, one set of findings. **Unlink** (or *(unmerge)* in the device's window) makes a hardware address a
device of its own again.

**What an unlink gives back** (from 4.11.0). The findings the interface had when it was linked go back to it, with the
work on them: owner, notes, due date, state and ticket, including what was done since. When both had the same finding, the two
work items were joined at the link; the unlink takes them apart: the device keeps its own item, and the interface gets its
item as it was at the link, with its ticket. A finding that appeared on the device after the link stays with the device, and
so does the work on it; if it belongs to the interface, DENIS finds it there again by itself. Alerts never move. For a link made before 4.11.0 DENIS did not record where the findings came
from, so its findings and their work stay with the device, as before. *Merge* of two records of a device that changed its hardware address is something else and cannot be undone.

**"This may be two devices"** (from 4.11.0). When a device of several interfaces was silent for at least 30 days and then only one
of its interfaces shows up, with an IPv4 address that it got only then, its window shows a warning, with **Unmerge** for an
administrator: another device may have taken over the address or the network adapter (a laptop that got the address of a server that
was switched off). *Network → Network setup*, step *same device?*, lists the same devices. DENIS only warns; it never unmerges by
itself. The warning ends when another interface of the device is seen again, when the active one is not seen for a day, when you
unmerge it, or when you link the interfaces again.

**What DENIS leaves out because of what the device shows** (from 4.11.0). A device that looks like industrial equipment (by its
protocol, maker or type) is never pinged, port-scanned or probed. For a device that looks like a router DENIS does not report that its
hardware address shows up in several networks; it is scanned like any other device. A device can pretend to be either, so the
window says when one of the two applies, and why. For a router the notice is not shown when DENIS itself found it to be the gateway or a person set its type. The notice changes nothing about what is scanned.

## Editing a device

Open a device (click its row) → **Edit asset** (needs the *editor* role).

| Field | Purpose |
|---|---|
| Name | shown everywhere instead of the discovered hostname |
| Icon | 120+ icons in ten groups (computers, network, office, video and audio, smart home, appliances and robots, energy, industrial…). The **Change…** button sits right beside the icon and opens a window you can search ("robot" finds the vacuum, the lawn mower and the industrial robot); *Automatic* picks the icon that fits the device type. Choosing an icon also sets the matching device type |
| Device type | a list of 120+ types, sorted by name. The first entry, **Automatic (detected: …)**, keeps following what discovery finds; pick another to correct a wrong guess (the icon follows, unless you chose one by hand). Choosing an icon fills in the type that goes with it |
| Operating system, Manufacturer | correct a wrong guess (free text) |
| Status | `active`, `spare`, `retired`, `lost`, `stolen` |
| Criticality | `low`, `normal`, `high`, `critical`: how much this device's alerts weigh in its risk |
| Owner, Department, Location | who is responsible and where it is |
| Zone / cell, Purdue level | network zone; Purdue level (0–5, 3.5 = DMZ) for industrial assets |
| Asset tag, Serial number, Model, Supplier | inventory identifiers |
| Purchase date, Price, Warranty until | lifecycle |
| Silence notifications until | no chat/e-mail/PagerDuty alerts about this device until the end of that date (alerts still show in the console) |
| Tags | free labels (stored lower-case) |
| Notes | free text |
| Custom fields | any name/value pairs you need ("Cost centre", "VLAN"…) |

Clear a field by emptying it. Every change is recorded with **who, when, old value → new value** and shown on the
**History** tab of the device page (admins also see the global **Audit log** page).

## The review queue

Discovery finds devices; only a person can say *"yes, that belongs here"*. Every device starts as **not reviewed**.
On the Devices tab tick **needs review** to see them (the number in brackets is how many). New arrivals also carry a
small **new** tag for their first two weeks.

* Open a device and press **Mark as known**, or **Edit asset** and save (saving marks it reviewed).
* Accepted a whole list? Filter, then **Mark all shown as known**.
* Devices you add by hand count as reviewed.

The **Findings** tab lists devices still waiting, and the **Compliance** tab measures how much of the register a
person has looked at, which is what an auditor asks for ("how do you address unauthorized assets?").

## Devices that are not on the network (yet)

**+ Add asset** registers a device by hand, for a spare laptop in a cupboard, a rack switch that is off, or
a device you know is coming. MAC address is optional:

* With a MAC, DENIS will *adopt* the record when the device shows up, and it is **not** reported as a "new device".
* Without one, DENIS gives it a private placeholder address (`02:54:42:…`); you can create a new record with
  the real MAC later.

Manually created assets are marked **manual**. An *admin* can delete a device, created by hand or discovered, that
nothing refers to (no rule, exception, watch, zone or segmentation policy names it, it is not confirmed as a gateway,
on the hands-off list or part of a device with several interfaces, and no enforcement action, alert or event is about
it); a discovered device seen again comes back as a new device. A device something refers to is refused (`409`, the answer says what): set its status
to `retired` instead. The device window offers **Delete** (under **More**) to an administrator for every device but DENIS's own, and shows
that reason in the dialog when the delete is refused. The delete also removes the device from the running discovery's memory, so its next save does
not stumble over the missing row.

## Planned devices

A device that is ordered but not yet on the network is a **planned device**: a record of its own, apart from the register.
It is not an asset. It has no hardware-address placeholder, is not counted in the licence, does not complete a step of the
Start page, raises no alert or incident, is never the target of an action and never sets a device's "first seen". Why: the
plan is what you intend, not what the network shows; a separate record keeps the two apart, and a database with planned
devices is still readable by the previous version. Everything below is also available through the API: [API](api.md).

**In the console.** Planned devices are a second view of the **Devices** page: a switch of two compact buttons, **On the network**
and **Planned** (with the number of planned devices), is the first control in the toolbar row of both views, next to the search.
The **Planned** view has a **Group** control, **By state** (the table) or **By expected date** (cards for a person standing at the
device, see below), and one site choice shared with the device table. The addresses are `#assets`, `#assets/planned` (grouped by
state), `#assets/planned/arrivals` (grouped by expected date; it was the address of the former tab Arrivals and still works),
`#assets/planned/<id>` for a record and `#assets/planned/import`. The device table
never lists a planned device and its count (`Devices (n)`) never includes one. An administrator who has planned devices waiting for a
decision sees one muted line above the device table, "n planned devices wait for your confirmation", with a **Show** button; there is
no badge, because a suggestion is not an alert.

![The Planned view of the Devices page](img/planned-devices.png)

![A planned device with a candidate](img/planned-device-record.png)

* **Planned** lists the records with a summary line ("12 planned devices: 10 observed, 1 waiting for confirmation, 1 not seen yet"),
  a search (name, serial number, asset tag, address, reference), a filter by state and sortable columns; 100 rows a page. A state is
  a shape and a word: *Planned*, *Waiting for confirmation* (DENIS found a candidate), *Observed* (linked), *Withdrawn*. A planned
  device whose date has passed reads "Expected {date}, not seen yet", in the same neutral look as every row: a late delivery is not a
  fault of the network. On a phone the table is a list of cards.
* **Add and edit.** **+ Add planned device** (editors) opens one form: site, name, type, model, owner, department, location, how DENIS
  will recognise it (expected hardware address, serial number, asset tag, expected host name, expected IP address), the expected date
  with the switch for the notice (it needs a date), your reference, notes. Give at least one of name, reference, serial number, asset
  tag or an expected address. Each message appears under its field. **Add asset** on the device table, submitted **without a hardware
  address**, does not create a placeholder device: it opens this form with the fields both forms share and names the ones a plan does
  not keep (criticality, status, tags, custom fields and the like), to be set on the device after it is linked. With an address,
  **Add asset** is unchanged.
* **The record** opens in a dialog: the plan, where it came from (typed in, imported, made through the API), and, for a record that is
  linked, the device it is linked to with a table of what the plan says, what the device shows (*same* or *different*, in words) and
  where the device's value came from; what the link wrote to the device; and the differences that exist now (shown, never resolved).
  **Withdraw** (a record that is planned or waiting) asks first and can be undone with **Restore**; **Delete** (an administrator, for a
  planned or withdrawn record) says that it cannot be undone and that the whole record stays in the audit log. On a linked record both
  are shown but off, with the reason "Undo the link first.". The device window of a linked device shows "Planned as: {name}" and a
  button to the plan.
* **A suggestion** (site administrators) shows the candidate with the same table and, before the buttons, which fields a "yes" would
  write to the device ("where the device has none; nothing the network showed is changed"). **Yes, this is the device** links the pair
  and closes the record's other suggestions; **Not this device** is remembered and not proposed again. Editors and readers see who
  decides instead of the buttons. **Link to a device...** links a record by hand: it lists the free devices of the record's site (50 at
  most, searchable), shows the comparison with what differs first, and says what will be written before you confirm.
* **Undo the link** (administrators) says first what happens: the plan goes back to *Planned*, which copied fields are put back
  because they are still as the link wrote them, which stay because a person changed them since, and that DENIS will not link the pair
  by itself again. Afterwards the notice states what the server did.
* **By expected date** is for a person standing at the device with a phone: the same records as cards, grouped by expected day:
  today, this week, expected earlier and not seen yet, later, no date, recently observed (the last 7 days), observed earlier and
  withdrawn (the last two groups start closed). Search and the **Show** filter apply as in the table. **It is here: enter its
  hardware address** takes the address from the device's label and saves only that; DENIS links the device when it sees exactly that
  address, and the card says "Waiting for DENIS to see {address} on the network..." until it does. There is no button that marks a
  device as arrived: the plan is never evidence. A record with a candidate shows **Review and confirm** (an administrator) or says
  that an administrator confirms. **Not coming: withdraw** is the way out for a record that will not arrive.
* **CSV.** **CSV template** and **Export CSV** download the files; **Import CSV...** (editors) opens a dialog with three steps: choose
  the file (over 5 MB is refused before anything is sent), *Preview* (counts, then the lines that need attention first: what would be
  created, changed or left alone, with the old and new value of each change, nothing is written yet), *Apply*. A line without a key
  is left out unless you choose **Create anyway** for it (or for all such lines); each choice makes a new preview, because the
  preview's digest includes it. Lines with a conflict or an error are named and not imported; the rest is applied. If a planned device or
  the file changed since the preview, nothing is imported and the dialog says so, with **Preview again**.

What each person may do: readers see everything and download the template and the export; editors add, edit, withdraw, restore and
import; site administrators and administrators also confirm or reject a suggestion, link by hand, undo a link and delete. A control
the role can never use is not drawn; one that the state forbids is drawn off with the reason; for a site you may read but not change
the server's answer ("You may read this site but not change it.") is shown in place. An API token never links, unlinks, decides or
deletes.

**What a record holds.** A name, a type, an owner, a department, a location, a model, a serial number, an asset tag, an
expected hardware address, an expected IP address, an expected host name, an expected date (`YYYY-MM-DD`), a switch for the
notice "planned but not seen", notes, and an optional reference of your own (for example the order line; unique within a
site). Each record belongs to one site and keeps it. At most 25,000 per tenant (per installation when it has no tenants).

**States.** `planned` (waiting), `suggested` (DENIS found a candidate that it cannot be sure of and asks a person),
`matched` (linked to a device), `withdrawn` (it is not coming). A matched record is withdrawn or deleted only after the link
is undone; only a `planned` or a `withdrawn` record is deleted (an administrator). "Overdue" is not a state but a filter
computed when you read: the record is still `planned` or `suggested`, its notice is on and 7 days have passed since its
expected date. Before the date it is "planned for ...", never a fault.

**Matching.** A job (every 5 minutes on the node that leads, and once after each edit) compares the records of a site with
the devices of the same site, never across sites:

* A **clear match** is linked by itself (`linked_by` is `auto:mac`): exactly one record of the site has the expected
  hardware address, exactly one device of the site has it, that device is not linked to another record and is not the match of a second one (two interfaces of one device), the pair was never
  rejected, and the device does not show a different value where the plan has one (IP address, host name, serial number,
  asset tag).
* Everything else is a **suggestion** that an administrator accepts or rejects: two records for two interfaces of one device
  (`mac`, 4.11.0), the same hardware address with a different
  value (`mac_conflict`), an expected IP address held by exactly one device now (`ip`), an expected host name (the full name,
  else the first label when it is unique on both sides, `hostname`), a serial number that is not a placeholder and equals the
  device's (`serial`), an asset tag equal to the device's (`asset_tag`). The suggestion keeps the plan's value, the device's
  value, where the device's value came from (observed, announced by the device, or typed) and when, and every value of the
  plan that the device contradicts (4.10.1, for each of these reasons). A record has at most 10
  open suggestions.
* A hardware address that is locally administered (it includes the placeholder `02:54:42:...` of a device added without
  one), or that an administrator marked as used by more than one device, is never evidence. A serial number that is a
  placeholder (`N/A`, `0000`, ...) never is.
* A device that clearly matches a plan still raises the normal new-device alert: the plan does not quieten detection.

**The link.** It changes no network data: the device's addresses, names, history, baselines and alerts stay as the network
made them. The entered fields of the plan (name, type, owner, department, location, model, serial number, asset tag) are
copied into the device **only where the device's field is empty**: what a person typed on the device is never overwritten.
Each copied field is listed with its value before. A difference stays visible and is not resolved. The device's history
shows the link as any edit does (who: the person, or `planned-match`).

**The way back.** An administrator undoes a link: the record goes back to `planned`, the pair is remembered (the job never
links it again by itself; a person still can), and each copied field that is still as the link wrote it is put back. A field
someone changed since is left alone and named in the answer. If the linked device is deleted, the record goes back to
`planned` by itself (nothing to put back).

**The notice "planned but not seen".** With the notice switched on, a record that is still `planned` or `suggested` once its
expected date and 7 days have passed raises one notice in the bell (editors and administrators, at its site; never an alert); clicking it opens the record (`#assets/planned/<uid>`).
It is closed (in the bell only) when the record is matched, withdrawn or deleted, or its date moves. Dates count in days of
UTC, so around midnight the notice can come up to a day early or late for a site far from UTC.

**Which devices and serial numbers count.** A device that was never seen on the network (a device added by hand, `last seen`
empty) is never linked by a clear match; it can still be suggested by its address, name, serial number or asset tag. A
device's serial numbers are the one a person typed into its fields and the ones a switch or connector reported for the
device it is bound to (over an authenticated channel, or by an administrator's own statement); the suggestion says which.
A serial number the device reports that differs from the plan's turns a clear match into a suggestion. A linked row that
becomes an interface of another device (the identity rules, or a merge) takes the link with it to the new device.

**CSV: template, export, preview, apply, import again.** `GET /api/planned-devices/template.csv` is the header line
(`uid, external_ref, site, name, type, owner, department, location, model, serial, asset_tag, expected_mac, expected_ip,
expected_hostname, expected_date, notice, notes`, separated by commas, UTF-8); fill it in one line per device. The export
(`export.csv`) has the same columns, holds your records and imports back with no change. An import is two steps. The
**preview** says per line what would happen: *create*, *update* (with the fields and their old and new values),
*unchanged*, *needs a decision* or *error*, and gives a digest; it changes nothing and DENIS keeps nothing of it. The
**apply** sends the same file with that digest and writes everything in one transaction; if a planned device or the file
changed since the preview it answers `planned_import_preview_stale` and writes nothing, and you preview again. Lines that
need a decision or have an error are left out; the rest is applied.

*Importing again changes nothing twice.* A line names its record by `uid`, else by your reference (`external_ref`), else by
serial number (a placeholder such as `N/A` does not count), else by asset tag, each within the site of the line. So the same
file imported twice makes no duplicates, and a changed cell updates just that field. A blank cell never clears a field (clear
it on the record itself), and a column the file does not have changes nothing. Every key a line carries must agree: a new reference with a serial number or asset tag that already belongs to a record needs a decision (it would be a second record of the same device). A line with none of those keys would be added
again by every import: it needs a decision, and you can choose "create anyway" for all such lines or for named ones. Two
lines for one record, or a serial number or tag that two records of the site share, also need a decision (give the `uid`).
A `uid` that DENIS does not know, or that belongs to a site you may not change, is an error, with the same answer for both.
The site column takes `local`, a site name or a site id; an empty site cell means the local site (a line with a `uid` keeps the record's site), so someone who may not read the local site must fill it in. You import only into sites you may change; a line that changes nothing in a site you may only read is simply *unchanged*. At most 5,000 lines (and 64 cells a line, 5 MiB) per
file and 25,000 planned devices per tenant; the line number is the row a spreadsheet shows (empty rows count). Cells that a spreadsheet would run as a formula (starting with `=`, `+`, `-` or
`@`) are exported with a leading apostrophe, which the import takes off again. An import is audited as one row `planned.import`
with counts and digests, never the content, and wakes the matching. Records made this way have the origin `csv`. The
existing **Import CSV** of devices (it needs a `mac` column) is unchanged.

## Addresses of your networks

*Network → Addresses* (4.10.0) shows, for every network DENIS monitors, which addresses a device was seen with lately and which are
without a record. It is a read of what DENIS has kept: nothing is sent into the network, nothing is assigned or reserved, and DENIS
does not read a DHCP server. Every signed-in person sees the networks of the sites they may read.

**What "without a record" means.** An address is *without a record* when DENIS holds no sighting of a device with it in the last N
days (30 unless you choose 7, 90 or 365). It does **not** mean that nobody uses it. DENIS listens, so an address stays without a
record when its device is switched off or says nothing where DENIS can hear it, when it sits behind a router, or when somebody
removed the device from the register. Check an address before you give it to a device. The list tells three kinds apart:

| State | Meaning |
|---|---|
| Seen before that | a device was seen with it, but longer ago; the time and the device are shown |
| Planned, not seen | no sighting is kept, and a [planned device](#planned-devices) that is not matched yet expects it |
| No record | nothing at all is kept about it; neighbouring addresses of this kind are one row |

**When DENIS says "Cannot tell".** Then it cannot even say "not seen in N days", and the reason stands beside the network:

* no device was seen in the network in this time, so DENIS probably does not hear it;
* the record is younger than the days you chose: DENIS, or the monitoring of this network, started later, or its oldest devices were
  removed. The start is the earliest sighting still kept in this network, so it can only be too late, never too early;
* DENIS was switched off, or heard no packet at all, for more than 24 hours of this time (this installation's own networks; of the
  last 90 days at most);
* a capture interface is not working, the agent does not report, or no device of the whole site was seen for 24 hours;
* a device in the network used more than about 20 addresses in this time: DENIS keeps the latest 20 of each device;
* the site holds nearly as many devices as DENIS keeps (45,000 of 50,000);
* IPv6: a network has too many addresses to count, so only the ones that were seen are listed.

A network that DENIS sees only through mirrored traffic is marked as such: behind a router DENIS sees the router's hardware address
and may miss the devices. What DENIS cannot notice here: days in
the middle of the period on which an agent did not run.

**The numbers.** *Addresses* is what devices can have in the network (IPv4 without the network and the broadcast address). It is the sum
of *Seen* and *Without a record*. Two devices seen with one address count as one address; both are listed, the newest first. Networks that
overlap are counted each for itself. A device your licence does not list is counted without its name, so its address does not look
unused. The networks are those of Settings, Capture and, for a remote site, the network its agent reports.

The same is in the [API](api.md): `GET /api/network/addresses` and `GET /api/network/addresses/list`.

## Lifecycle and status

* Devices with a **warranty** that expired or expires within 60 days are listed in the report under
  *Lifecycle: needs attention*, and the device page shows a countdown.
* A device with status **lost** or **stolen** is listed in the same section.
* Retired/spare devices are expected to be offline and never raise "went silent" alerts.

## Grouping and filtering the list

**Group by** (top of the Devices tab) splits the list into sections by **type**, **location** or **owner**,
each with a count; devices with nothing entered for that field land in an "unset" group at the end. **Filters**
combines several conditions at the same time — type, location, vendor and owner (pick from what is actually in your
register) plus a substring of the OS guess — so "type is computer, location is Office 11, OS contains Unix" narrows to
exactly that. Both are per-browser and only change what is *shown*; **Devices CSV** always exports everything.

**First seen {from} – {to}**: a bar of **New devices** on the Dashboard opens the list cut to the devices first seen
in that time, with a chip that says so; **×** on the chip shows the whole list again. The same list has its own address,
`#assets/first/<from>-<to>` (Unix seconds, the end not included), so it can be bookmarked or sent to a colleague. A
device deleted or merged since is in neither the bar nor the list.

On a large network the list is rendered lazily: past a few hundred devices, filtering, sorting and grouping still
run over every device, but only the rows near where you are scrolled are actually drawn, so the table stays smooth
with thousands of devices. Smaller networks look and behave exactly the same as before.

## CSV export and import

**Devices CSV** (a button on the Devices tab, next to **Import CSV**) exports every device, discovered and entered
columns together, regardless of any group-by or filter currently applied.
The `ipv6` column lists the device's IPv6 addresses (most recent first, separated by semicolons); it is empty unless DENIS runs with `--ipv6`, and the import ignores it.

To **edit in a spreadsheet and import back**:

1. Export, open in Excel/LibreOffice/Google Sheets, edit the editable columns (`display_name`, `asset_tag`,
   `serial_number`, `owner`, `location`, `warranty_expires`, `tags`, `custom.<name>`…).
2. Save as CSV and click **Import CSV** (*editor* role).

Rules:

* The **`mac`** column identifies the device; it is required. Unknown MACs create manual assets.
* **Empty cells change nothing.** To clear a value use the edit form.
* Columns that describe discovery (`ip`, `vendor`, `risk_score`, …) may stay in the file; they are ignored.
* **`site`** is optional: `local`, a site name or a site id (an export writes the name). It picks the device when
  the same MAC is known at several sites (without it such a row is refused), and sets the site of a new manual
  record (without it, the local site). An unknown site, or a name two sites share, is a row error. Every row is
  checked against your access to its site: a row for a site you may only read is refused with its own error and
  the other rows are still applied.
* `tags` are separated by `;`. Custom fields use a `custom.` prefix and keep their capitalisation.
* Dates are `YYYY-MM-DD`. `status`, `criticality`, `icon`, `purdue_level` must be valid values.
* The file must be ≤ 5 MB and ≤ 5000 rows. A summary shows how many rows were created, updated, unchanged
  and which lines had problems (with the reason). Good rows are still applied.
* Since 4.11.0 a row with more values than columns is an error (put a value that contains a comma in quotes; empty cells at
  the end of a row do not count), and a file with the same column twice is refused.
* Importing the same file twice changes nothing.

**Safety:** names come from the network and can contain formulas. In exports, cells that start with `=`, `+`,
`-` or `@` are prefixed with an apostrophe so a spreadsheet will not execute them; the import removes it again.

## Searching

The filter box on the Devices tab searches IP, MAC, name, vendor, type, OS, ports, site **and** owner, serial
number, asset tag, location, department, zone, status and tags.

To find out **which device had an address at a given time**, type the address, an `@` and the time into the same box:
`10.0.20.15 @ 2026-10-21 14:02` (your local time). DENIS lists every device that used the address within five minutes
of that time, with the window each had it, the switch port it was seen on then, and the devices that used it
afterwards. When more than one device is listed (a DHCP lease that moved), compare the windows: DENIS never picks one
for you. A device that forwards traffic for others (a router, a firewall) is marked, because the address may belong to
a machine behind it.

## The History tab

Since 4.8.0 the History of a device is a section of the large device window, not a tab of a side panel. This heading stays
so that older links keep working; the text is under [The History section](#the-history-section).

## The History section

The **History** section of a device (the sixth in the window's list, address `#device/<id>/history`) puts everything DENIS knows about the device in one list, newest first, 200 entries a
page ("Show older entries" reads the next page). It reads the tables DENIS already keeps and stores nothing new:

![The History section of a device](img/device-timeline.png)

| Group | What it shows | Where it comes from |
|---|---|---|
| Addresses | an address started being used, was last seen | the device's IPv4 and IPv6 history |
| Port and VLAN | the switch port it was seen on, moves, VLAN changes | the switch port tables and the change log |
| Contacts | first contact with a peer (once per day and per peer device), first contacted by | the traffic relationships |
| Alerts and events | alerts, quiet alerts, other events, fingerprint changes | events |
| Incidents | an incident opened for the device | incidents |
| Responses | what DENIS or a person did to the device and each step | the enforcement ledger |
| Identity | interfaces linked, copies merged, suggestions and what was decided | device links, merges, suggestions |
| Changes | edits, acknowledgements and other state changes | the audit log and the decision log |

Each entry says where it comes from (a sensor, a switch, a connector, a person, DENIS) and how DENIS knows it
(observed, reported by another system, inferred, entered or decided). A device made of several interfaces shows the
history of all of them. A device on a site you may not read is not found, and a peer or a suggested partner on such a
site is left out of the entries, as it is everywhere else. The filter buttons and the period select narrow the list.

Events, alerts and port movements older than the retention period (Settings → Data → Data retention, 90 days unless you
changed it) are deleted, and the section says so at the end of the list. Addresses, "first seen" and "last seen" are never deleted.
For a device with more than 2,000 traffic relationships or 500 edits, the section reads the newest of them and says that
some older ones may not be listed.
Not in the list: hostname changes and changes of the "is anything managing this device" answer, which DENIS does not
store.

## Details from the console

Explanations that used to be printed on the console screens. The console shows a short version behind the small (i) button after the label it explains; "More in the docs" in it leads here.

* Who has sent and received the most since their traffic baseline started — a live leaderboard, not a chart over time. The gateway and this monitoring host are left out automatically; click × on a device to hide it from these three lists too.
* Cross-references DENIS's own discovery against inventory pulled from these sources — matched by hostname, shown as extra context, never written back and never used to override a device's own fingerprinted identity.
