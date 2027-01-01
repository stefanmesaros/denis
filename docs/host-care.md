# Looking after the computer (Experimental)

DENIS can look after the Linux computer it runs on through a small separate service, the **host helper**. DENIS itself
never runs as root and never gets the right to change the computer: it may only ask the host helper, over one local
socket, for one of a fixed list of operations. The host helper runs no command text, no shell, and no unit name, path
or package name chosen by the caller.

This page describes what version 4.8.0 puts on the disk, what DENIS itself tells about the host helper, and the first
operations: **the updates of the operating system** (look at the list, refresh the package list, install ticked
security updates; Ubuntu and Debian), **the restarts** of the DENIS service and of the computer, and **the CPUs DENIS may
use**, the **guarded automatic restart**, **who may ask from an MSP**, **the change of the management address** with its
way back, and **shutting the computer down**. Every operation that changes the computer is Experimental: off by default
and possible only while the switch "Looking after the computer" is on. The console shows them in **Settings, This computer**
(below); the answers are in the [API](api.md).

## What the installer puts on the disk

On a systemd machine (Ubuntu, Debian and other systemd distributions), `install.sh` from release 4.8.0 on also writes:

| Path | What it is |
|---|---|
| `/usr/local/libexec/denis/denis-host-helper` | a copy of the program just verified, owned by root (mode 755). It is separate from `/usr/local/lib/denis/denis`, which belongs to the DENIS service user so that DENIS can update itself; DENIS's own update never touches the host helper's copy. Running `install.sh` again replaces it. |
| `/etc/systemd/system/denis-host-helper.socket` | the socket `/run/denis-host-helper/helper.sock`, owned by root, group `denis`, mode 0660 |
| `/etc/systemd/system/denis-host-helper.service` | the host helper itself, started by its socket only, as root, with its own state folder `/var/lib/denis-host-helper` (mode 0700) |
| `/etc/systemd/system/denis-host-helper-revert.service` | (4.8.0 E8) the third way back of a change of the management address: at the next start of the computer, before the network starts, it puts the old network settings back while a change still waits. It does nothing unless `/var/lib/denis-host-helper/address/pending.json` exists; the host helper enables it only while a change waits |

The units are **switched off**: the installer neither enables nor starts them, and nothing in DENIS does. On OpenRC
(Alpine) and with `--no-service` nothing of this is written.

## Switching it on and off

Switching it on needs root on the computer, one command, and no restart of DENIS:

```
sudo systemctl enable --now denis-host-helper.socket
```

Switching it off:

```
sudo systemctl disable --now denis-host-helper.socket denis-host-helper.service
```

A host helper that is switched on answers its version, the list of its operations and the list of its jobs; it changes
nothing until "Looking after the computer" is switched on in DENIS and a person asks for one operation with the password.

## Who may use it

* The socket can be opened only by root and the members of the group `denis` (mode 0660).
* On every connection the host helper asks the kernel who the caller is and serves only the DENIS service user (or
  root) from a process of the DENIS service (`denis.service`). Anyone else is refused before the request is read.
* A request is at most 64 KiB, must arrive within 10 seconds, and is decoded strictly: an unknown operation or an
  unknown field is refused, never ignored. At most four connections are open at once.
* The host helper never trusts its environment: it takes only the socket systemd hands over, and checks that it is the
  socket above.

## Jobs

Every operation that will change the computer is a **job** with a lasting id. The host helper keeps its own record of
the 200 newest jobs in `/var/lib/denis-host-helper/jobs/` (one file each, written whole or not at all), so DENIS can find
a job's result after a lost connection or after DENIS itself was restarted. Asking again with the same request id
answers the job already made; it never starts a second one.

## What DENIS tells about it

DENIS looks at the host helper without any right of its own: files every user may read, and one `hello` over the socket.
It does so every 30 seconds while the page asks and every 5 minutes otherwise, and writes one audit entry
(`host.helper.state`, from and to) when the state changes. Nothing is asked of the person after running the command: the
state changes by itself.

| State | How DENIS tells | Next step |
|---|---|---|
| `not_available` (reason `not_linux`, `container` or `no_systemd`) | not Linux; a container (`/.dockerenv`, `/run/.containerenv`, a container's name in `/proc/1/cgroup`); no systemd (OpenRC) | none: nothing is missing in DENIS |
| `not_installed` | no unit file in `/etc/systemd/system` or `/usr/lib/systemd/system` | run the installer again as root; it keeps the data and the settings and puts the host helper on the disk, switched off |
| `installed_off` | a unit file is there; the socket is absent or nothing listens on it | `sudo systemctl enable --now denis-host-helper.socket` (this is how every installation starts, not a fault) |
| `not_answering` (reason `no_answer` or `bad_answer`) | the socket accepts, but no valid answer to `hello` within 5 seconds, tried 3 times | `systemctl status denis-host-helper.socket denis-host-helper.service` |
| `not_answering` (reason `not_allowed` or `refused`) | the socket does not let the DENIS service user in, or the host helper does not accept the caller | `id denis; ls -l /run/denis-host-helper/helper.sock`; running the installer again writes the units anew |
| `running` | `hello` answered with the protocol version DENIS speaks | none; an older host helper is shown with what it lacks, and the installer updates it. Since 4.10.1 a host helper from before this DENIS is named as older also when it offers everything: an update of DENIS does not replace it, so what was corrected in it since then is missing until root runs the installer again |
| `cannot_tell` | the check itself failed (a unit folder that cannot be read, an unexpected error) | the status command; nothing is assumed, and nothing is asked of a host helper DENIS cannot tell about |

The command is shown only to a local administrator of the whole installation; an MSP operator is told that someone
with root on the customer's computer has to do it.

DENIS never trusts the host helper's answer as it comes: an answer is at most 64 KiB, must arrive within its time, must
name the request it answers, and every field DENIS reads is checked for its type, its form and its length. A field a
newer host helper adds is ignored; anything else that does not fit counts as "not answering".

## The switch "Looking after the computer"

One install-wide switch (`host.care.lab`), off unless an administrator of the whole installation switches it on at the
customer's own console: the host helper must answer, the typed phrase `look after <host name>` and the password are asked
for. Switching it off needs the password, cancels every planned host job and switches the automatic restart (below) off
in the host helper. Both are written to the audit log (`host.gate`; the automatic restart also `host.auto_restart.set`
with the reason `gate_off`). When the host helper does not answer at that moment, the answer says so
(`auto_restart: still_on`), the console warns, and DENIS asks the host helper again at every pass while the switch is
off. Reading (the state, the host jobs) does not need the switch; every operation that changes the computer does, and
with the switch off the automatic restart is off too. Switching the automatic restart off is a way back and needs only
the password, not the switch. An MSP can never change the switch.

## Host jobs in DENIS

Besides the host helper's own record, DENIS keeps one row per host job (`host_jobs`), with a number of its own (`hj_` and
16 characters) by which a person finds the job from any session, after any lost connection or restart. DENIS writes its
row first, then asks. A job is `scheduled`, `sent`, `running`, `succeeded`, `failed`, `refused`, `cancelled`,
`waiting_confirmation` or `reverted`, and every change is checked against one fixed table of allowed changes, written in
the same transaction as its audit entry (`host.job.requested`, `host.job.refused`, `host.job.started`, `host.job.ended`).

**Cannot tell.** When DENIS sent a request and lost the answer (a lost connection, DENIS itself restarted), the job is
`unknown`: it is not done and not failed. At DENIS's start and every minute while a job is open, DENIS asks the host
helper's record by the request id and moves the row by what it finds. It never sends a lost request again by itself, so a
request whose checks went stale cannot run later. A job the host helper provably never received (it is not in its record,
and it would still be there had it been made) ends `refused` with the reason `helper_never_received`; a job DENIS cannot
tell about stays `unknown`, with the reason: the host helper does not answer, or it answers and has no record of the job
(`helper_record_lost`). After 30 days DENIS stops asking about such a job. A change of the management address that waits
for a confirmation becomes `unknown` too when the host helper has no record of it 15 minutes after its time to confirm;
from then on it does not keep another change from being asked for. When the computer was given another host name,
its planned jobs of the old name are refused and those that were sent become `unknown` (`computer_renamed`); this is
done at the start of DENIS, and not in a pair of two computers, where the other name is the other computer. The only repeat of a request is within the request itself, right after a lost answer, with the
same request id, and only while the host helper would still recognise that id (fewer than 200 jobs since).

A planned job can be cancelled until it is sent (`POST /api/host/jobs/{job_uid}/cancel`); this needs no password and no
switch, because a cancel is the way back of a plan. DENIS keeps the newest 1,000 rows; an older row that has ended, or
that DENIS no longer asks about, is removed when a new one is written.

## In the console: Settings, This computer

The card **Looking after the computer** (labelled Experimental) always shows **one state of the host helper and one next
step**. The state is a pill and a sentence:

| Pill | State | What the card says and the one next step |
|---|---|---|
| Not available here | `not_available` | why (a container, no systemd, not Linux) and that nothing is missing in DENIS; no step |
| Not installed | `not_installed` | DENIS was installed before 4.8.0 or with `--no-service`; the installer command with **Copy** |
| Installed, switched off | `installed_off` | this is how every installation starts, not a fault; what switching on allows; the one command `sudo systemctl enable --now denis-host-helper.socket` with **Copy**. The page changes by itself within half a minute |
| Switched on | `running` | the host helper's version against DENIS's, what it offers in words, and (older host helper) what it lacks with the installer command; then the switch |
| Switched on, not answering | `not_answering` (`no_answer`, `bad_answer`) | nothing can be asked meanwhile and a running job shows "Cannot tell"; the status command |
| Switched on, refusing DENIS | `not_answering` (`not_allowed`, `refused`) | the socket or the host helper does not let the DENIS service user in; nothing was changed; the access check command |
| Cannot tell | `cannot_tell` | the check itself failed; the host helper is treated as not usable and nothing is assumed; the status command |

The page asks again every 30 seconds while it is open and **Check now** asks at once. The command is a fixed text from
the server and is shown only to a local administrator of the whole installation; an MSP operator is told that someone with
root on the customer's computer has to do it. Where a person may not do something now, **there is no greyed button**: one
sentence says why (the server decides, the console never works out a right itself).

When the host helper runs, the card shows the switch **Looking after the computer** (off at first). Switching it on opens a
dialog with three blocks (what happens, what can go wrong, how it is undone), a tick, the typed phrase
`look after <host name>` and the password; the dialog says plainly that someone who took over the DENIS program could ask
the host helper for the same things without a password, within its own limits. Switching off asks for the password and
cancels every planned host job. Only a local administrator sees the buttons.

Below the card the **host jobs** are listed, newest first, 25 to a page: the operation in words, the state, who asked ("anna",
"j.novak, through the MSP", "the host helper itself"), when ("planned for ..." for a planned job) and the number (`hj_...`).
A row opens the job's page at `#settings/system/job/<number>`: who and when, one sentence for the state, the checks before,
the end of what the computer said, and the course with its times. Where a job has results afterwards, **"Is the computer
running?"** and **"Is the sensor receiving frames?"** are two answers, one line per capture interface, and are never folded
into one. A job in the state *Cannot tell* says that DENIS sent the request, lost the connection before the answer, and
asks the host helper again every minute; the page asks again every 5 seconds while a job is not at its end. **Cancel this
job** is drawn only while the job is planned and only for someone the server says may (`may.cancel` of
`GET /api/host/environment`: the same rule as the cancel request itself, so a local administrator may, and an MSP
operator only when the customer listed them for the current link). The cards for the updates, the restarts, the CPUs
DENIS may use, the management address and shutting down are below the card.

**The password again.** Every dialog that changes the computer asks for the password again, except of a person who has
none to give: an administrator who signs in with single sign-on, or whom the passkey policy limits to a passkey, proves
themselves with a sign-in of the last 10 minutes instead (since 4.10.1 single sign-on needs a
[new sign-in at the identity provider](security.md#confirming-with-single-sign-on-4101)) (the dialog says so and has no password field; with an older
sign-in the server answers `reauth_sso` and the dialog says to sign in again). An MSP operator's second factor of the
last 10 minutes counts. `GET /api/host/environment` tells the console which of the three applies (`reauth`:
`password`, `fresh_sign_in`, `second_factor`); the server decides it the same way when the request arrives.

The guarded automatic restart (below) judges "the capture is stuck" by the same rule as Health's
problem `host_capture_not_reading` (see [operations](operations.md#problems-of-the-computer-in-health-480)): for 3
minutes in a row the link is up, the card counts frames, the kernel hands frames that passed DENIS's capture filter to
DENIS, DENIS reads none and is not waiting on a full queue. It is one
function in DENIS, so the guard and Health never disagree.

## Updates of the operating system

Shown in Settings, This computer while the host helper answers.

* **Look again** reads what the computer already knows: the host helper runs `apt-get --simulate upgrade` (a simulation:
  nothing is installed, nothing is locked, no network is used) and DENIS shows each update with the installed version,
  the new version and its source. A security update is one whose sources include the security archive of Ubuntu or
  Debian (`…-security`, from a source that names itself `Ubuntu`, `Debian` or `Debian-Security`; a third-party
  repository whose suite merely ends in `-security` is not one). The name is what the repository's own release file
  says, so a third-party repository that calls itself Ubuntu would still count (best guess from apt's simulation output;
  to be checked on a test machine): add only package sources you trust as much as the distribution. Updates from
  Ubuntu Pro (ESM) count as "other" (their sources name themselves differently, best guess: `UbuntuESM`,
  `UbuntuESMApps`), so they are listed without a tick and an MSP operator cannot install them; install them on the
  computer itself. Looking needs neither the switch nor a password, and makes no host job in DENIS; a list
  looked at less than 30 seconds ago is shown again instead (4.10.1). The list is
  kept in memory until DENIS restarts or the computer is asked to change it. Updates the computer holds back itself
  (kept back, held, or phased by Ubuntu) are counted and never offered.
* **Refresh the package list…** runs `apt-get update` on the computer. It uses the computer's network (its package
  sources or its proxy) and installs nothing. Switch on, password again.
* **Install the ticked security updates…** Only security rows have a tick. DENIS sends the exact `package=version`
  list of the ticked rows; it refuses at once when a row is not a security row of the list it showed
  (`host_update_items_changed`: look again and tick anew). The host helper then looks again itself and refuses the whole
  job, before anything changes, when an item is no longer upgradable to exactly that version from a security source
  (`host_update_items_changed`), when the install would remove a package (`would_remove`), or when it would install or
  upgrade a package that was not ticked (`would_install_other`). It looks again whether another package manager started
  meanwhile (`package_manager_busy`), and only then runs `apt-get install --only-upgrade -y --no-remove` with dpkg
  keeping settings files changed on the computer: should the package lists have changed since the simulation, apt
  stops rather than remove a package (documented in apt-get(8)). Never `dist-upgrade`, never `full-upgrade`, never a
  removal. The install runs in its own short-lived service, `denis-host-helper-apt-<job>.service` (started with
  `systemd-run`), not inside the host helper's own service: dpkg and the packages' own scripts then run without the
  host helper's hardening (an initramfs or boot loader update needs the kernel modules and the disks) and outside its
  memory limit, and a restart of the host helper does not stop dpkg half way. The environment is the host helper's fixed
  one, with `NEEDRESTART_SUSPEND=1`, so needrestart restarts no service during the install (documented in needrestart's
  README): a service that still uses an old library keeps running until it or the computer is restarted. An install
  that runs out of its 30 minutes is stopped (its service killed with every program it started) and ends *Failed*; its
  output then says to run `sudo dpkg --configure -a` on the computer before the next install. An installed update is
  not taken back by DENIS. Installing updates through the host helper is not tried on a real computer yet (see "How
  sure this is").
* A restart the computer wants afterwards (`/run/reboot-required`) and a new release of the operating system on offer
  are shown as facts, never faults. DENIS never moves the computer to a new release.

**Checks before** (DENIS; listed on the job's page, all at once): no update of DENIS under way and no update hold in
force (`update_running`), no
backup being written (`backup_running`), no action on the network ending within 20 minutes and none being set up or released now
(`action_expiring`); an action whose release failed is shown as a warning and does not refuse. On an
installation with several tenants the actions of all of them count, because a restart stops them all; when the
actions of a tenant cannot be read and none of the others ends, the check does not say "passed" but **"Could not be
checked"** (`unknown`, reason `tenant_actions_unknown`; 4.11.0), which does not refuse. A failed check refuses the
job with every reason (`host_precheck_failed`) and nothing is asked of the computer. The host helper adds its own: one job
at a time (`helper_busy`) and no other package manager at work (`package_manager_busy`: a dpkg lock held, or apt, dpkg or
unattended-upgrades running as root; a process of another user with such a name does not count).

**When**: now, or at a time you choose (within 30 days). A planned job runs its checks again when its time comes and is
refused if one fails; it can be cancelled until it starts. Since 4.10.1 it waits while the host helper is busy with another
job, it is not started more than one hour after its time (`host_plan_missed`: DENIS or the computer was off), and a job
planned here is refused when the account that planned it is gone, disabled or no longer an administrator of the whole
installation (`host_asker_not_authorised`). Switching "Looking after the computer" off cancels every
planned job.

**Afterwards: two separate results** on the job's page, written once, within about 20 minutes of the end:
"1. Is the computer running?" (the host helper answers; `not_back` after 15 minutes without an answer) and "2. Is the
sensor receiving frames?" per capture interface: `receiving` (DENIS read a frame after the job), `quiet_line` (no frame,
and the card counts none either: normal on a quiet line, never a fault), `stuck` (the card counts frames, DENIS read none
for 3 minutes), `link_down`, or `cannot_tell`. Right after a start of DENIS there is no reading of the interfaces yet, and an
interface can be missing from one reading: the answer then waits, and is `cannot_tell` only at the end of the 20 minutes.

**Output**: the last 16 KiB of what apt said is kept with the job; in every web address the user name, the
password and, since 4.10.1, the path are replaced by `***` (a private package source often has its token there); only the
paths of the Ubuntu and Debian archives are kept.
Nothing DENIS sent (no password) is in it.

**Idempotent**: every request carries a request id. A second click with the same id answers the same host job; a lost
answer is looked up by the id at the host helper and never makes a second install. A job whose answer stays lost is
"Cannot tell" until the host helper's record says how it ended. A job that was under way when the host helper stopped
ends `failed` with the reason `interrupted`: look at the computer before you ask again. For an install, its output names
its own service, which may still run or may have stopped half way: look at `systemctl status
denis-host-helper-apt-<job>.service`, and once it has ended run `sudo dpkg --configure -a`. An upgrade of DENIS with
`install.sh` does not restart the host helper while one of its jobs is under way (an install, or a change of the
management address that waits); it says so and leaves the restart to you.

**From an MSP**: looking at the list is a read (level Read is enough). Refreshing and installing need everything at once:
the link at the Full level, the operator on the customer's list for this link, a second factor of the last 10 minutes
(it replaces the password), and the customer's service window open now (`host_outside_window` otherwise; a window that
is not set is never open). The window and the list are set at the customer's own console only.

A job an MSP operator plans must be planned for a time inside the service window (`host_outside_window` otherwise).
When its time comes it is judged again by the customer's consent then, as if it were asked at that moment: the link is
the one it was asked over and still at Full, the operator is still on the list for that link and not refused, and the
window is open at the planned time (DENIS looks about once a minute: up to 5 minutes after the planned time the window
is judged at that time, later at the moment it looks). Otherwise the job is refused (`host_msp_not_authorised` or
`host_outside_window`) and nothing is asked of the computer. A change of the consent while DENIS judges a job leaves it
planned and it is judged again a minute later. Taking an operator off the list cancels his planned jobs at once
(reason `host_msp_not_authorised`), and so does unlinking the MSP, switching it off or lowering it below Full.

Audit: `host.job.requested`, `host.job.refused` (with the reasons), `host.job.started`, `host.job.ended`, and
`host.job.after` with the two results afterwards. No password, no command output.

## Restarts and the CPUs DENIS may use

Shown in Settings, This computer while the host helper answers, under **Restart and shut down** and **CPUs DENIS may use**. Each
dialog first reads the checks before (`GET /api/host/prechecks`) and lists them all; a check that refuses replaces the
submit button with its reasons. Where a person may not ask now, one sentence says why instead of a button.

* **Restart the DENIS service…** The host helper runs `systemctl restart denis.service` (the unit's name is fixed in the
  host helper; nothing of the request names a unit). Nothing is watched for that moment; actions in force stay in force
  on the equipment; the console reconnects by itself. DENIS can already restart itself (Settings, System, Restart); this
  one also works when DENIS does not answer, and it is a host job with its results afterwards.
* **Restart the computer…** The red one. The host helper writes the restart into its own record first, answers, waits 5
  seconds and runs `systemctl reboot`. Its blocks say that nothing is watched meanwhile, that DENIS cannot report a
  computer that did not come back (it is the thing that is away), and that the host helper restarts the computer **at
  most once in 24 hours**. That limit is kept in the host helper's own state, which DENIS cannot write or reset; when it
  is used up the button is replaced by "Not possible now … it did so {when}". The tick "I can reach this computer
  another way if it does not come back" is asked for. The job stays *Running* until the computer is back: the host
  helper started after the restart ends it *Done* when the boot id changed, and *Failed* (`not_restarted`) when it did
  not, or when the computer is still up 10 minutes after the request.
* **CPUs DENIS may use** shows the CPUs in effect for DENIS now (`Cpus_allowed_list` of its process), the set written
  (none: every CPU), and the performance and efficiency CPUs where the kernel tells (Intel hybrid processors; never
  guessed). **Choose the CPUs…** has a tick per online CPU; **Use every CPU again…** removes the set. The host helper
  checks every CPU against the computer's online list (`host_cpu_set_invalid` otherwise; DENIS refuses at once too),
  writes one fixed file, `/etc/systemd/system/denis.service.d/50-denis-host-cpus.conf` (`[Service]` `CPUAffinity=`,
  readable by everyone so DENIS can show it), and runs `systemctl daemon-reload`. **It takes effect at the next
  restart of the DENIS service**, which the row offers as its own job; nothing restarts with the set. This set limits
  the whole service. To limit only the capture threads further, within it, use Settings → Capture → Processor cores
  DENIS may use or `--capture-cpus` ([Processor cores for capture](deployment.md#processor-cores-for-capture)); DENIS
  takes the cores that are in both and says so.

**Checks before** a restart (DENIS; all listed, ADR 0019 section 5): no update of DENIS under way (`update_running`), no
backup being written (`backup_running`), no action on the network ending within 20 minutes and none being set up or released now
(`action_expiring`; an action whose release failed is a warning, since a restart may be the cure; "Could not be checked" when a
tenant's actions cannot be read), and on the leader of a
PostgreSQL pair the tick **"the other node takes over"** (`ha_leader`). That tick is offered only when the standby was
seen in the last 3 minutes; otherwise the restart is refused (`ha_no_standby`), because nothing would take over. A
standby that could take over leaves a note saying so once a minute. A restart of the computer also lists the 24-hour
limit (`computer_restart_limit`). The host helper adds its own: one job at a time (`helper_busy`), no package manager at
work (`package_manager_busy`), the 24-hour limit again, and a planned restart that arrives early (`too_early`). A
record of restarts the host helper cannot read refuses every restart of the computer (`restart_record_unreadable`) until
someone with root looks at it: the limit fails closed.

**Afterwards: two separate results** on the job's page. "1. Is the computer running?": for the service, *DENIS running
again* with the time it took (DENIS's own start number changed), or *DENIS running; it was not restarted*; for the
computer, *Computer running* with the time it took when the boot id differs from the one DENIS noted right before it sent
the request, *Computer running; it was not restarted* after a failed job, *Cannot tell* when a job says done and the boot
id did not change. "2. Is the sensor receiving frames?" per capture interface, as for updates (`receiving`,
`quiet_line` never a fault, `stuck`, `link_down`, `cannot_tell`). The two are never folded into one.

**From an MSP**: as for the updates (the link at Full, the operator on the customer's list for this link, a second factor
of the last 10 minutes instead of the password, the customer's service window open now). The checks and the CPUs are
reads. Audit: the `host.job.*` rows with the operation, and `host.job.after` with the two results. No password.

## The automatic restart

Off by default, Experimental. **Settings, This computer → Automatic restart → Switch on…** (an administrator of the whole
installation, at the customer's own console only, with the password; the switch "Looking after the computer" must be
on). **Switch off…** needs only the password: it is offered with the switch off too. Switching "Looking after the
computer" off switches the automatic restart off as well. Tick the capture interfaces it watches (at least one). The switch is kept by the host helper itself, in its own
state folder, and so are its limits: DENIS cannot change them.

The guard runs **in the host helper**, because a DENIS that does not answer cannot restart itself. DENIS sends it a
report every 30 seconds (per capture interface the frames its capture socket received and the frames DENIS read,
whether it waited on a full queue, and whether a backup is written, an update runs or an action expires within 20
minutes or is rolled back); the host helper reads the card itself and asks systemd whether the DENIS service runs.

* **The capture is stuck** only by the rule above (Health's `host_capture_not_reading`, the same function), on an
  interface you ticked, for 3 minutes in a row.
* **DENIS does not answer** only when the service is running (`active`), no report came for 5 minutes, and DENIS's own
  port on this computer did not answer 3 times, a minute apart. A service someone stopped is never restarted, a quiet
  line never counts, and silence alone is never a reason. When DENIS listens only on another address than loopback or
  "every address", there is no such check (and no restart for "not answering").
  A start is never judged, however long the move of the data or the conversion of the database takes: DENIS says that it
  starts before it begins them (4.10.1). The guard therefore does not cure a start that hangs.
  The host helper itself is started by DENIS's first call to it, also after a restart of the computer: until DENIS has
  sent its first report the guard does not run, and it cannot see a DENIS that hangs before that.
* **Steps**: it restarts the DENIS service; it waits 10 minutes; when the fault is back within 30 minutes of that
  restart, it restarts the computer. A restart of the computer needs a report of DENIS younger than 10 minutes; DENIS
  that does not answer sends none, so for "DENIS does not answer" the guard in practice only restarts the service and
  then holds back (`held_cannot_tell`) rather than restart the computer. Only a stuck capture, with DENIS still
  reporting, can lead to a restart of the computer. At most 3 restarts of the service in 24 hours, and at most 1 restart of the
  computer in 24 hours (the same limit as a restart a person asks for). After a restart of the computer that did not
  cure the fault, it stops until a person switches it on again. A restart of the service that failed to run does not
  count as "the fault is back", so it never leads to a restart of the computer; a restart of the computer that failed to
  run is not asked for again within 24 hours (`computer_restart_failed`).
* **It holds back** when DENIS's last report is older than 10 minutes (`held_cannot_tell`), when that report says a
  backup is written, an update runs or an action expires soon (`held_flags`), when a limit is reached (`held_limit`),
  and when the restart's own check says no (the package manager is busy, another job runs). Since 4.10.1 a restart of a
  DENIS that does not answer, put off only for that, is asked for again until an hour after DENIS's last report.

Every restart is a job of the host helper and an entry of its record, and DENIS lists it among its host jobs too (asked by
"the host helper itself", with the two results afterwards: is the computer running, is the sensor receiving frames). When
DENIS answers again it writes each restart, hold and stop into its audit log (`host.auto_restart.fired`, by `host-helper`) and raises one notice for each.
Switching it on or off is audited `host.auto_restart.asked` before the helper is asked (and again with `result: unknown`
when its answer was lost, since 4.10.1) and `host.auto_restart.set` with the value before and after. An MSP operator sees the row
and never a button.

`GET /api/host/auto-restart` answers `{on, interfaces, stopped, last_fired, limits, entries, capture_interfaces, may}`;
`PUT /api/host/auto-restart` takes `{on, interfaces, password}` (see the [API](api.md)).

## The management address

Experimental. **Settings, This computer → Management address** shows the interface that carries the address of this computer,
its address (fixed or from DHCP), the gateway and the name servers, and one red button **Change the address…** for an
administrator of the whole installation at the customer's own console (never over the MSP channel), while the switch
"Looking after the computer" is on.

**What is offered.** Only the simple case: one netplan file in `/etc/netplan` that describes exactly one Ethernet
interface by its name, with a fixed IPv4 address or DHCP, a default route and name servers. A second file, files in
`/run/netplan` or `/lib/netplan`, a bond, a bridge, a VLAN, a second interface, an IPv6 address, a setting DENIS does not
know, or a file that cloud-init wrote while cloud-init still manages the network (it may write the file again at the next
start; switch it off with `network: {config: disabled}` in `/etc/cloud/cloud.cfg.d/`, documented by cloud-init) is not
changed from DENIS; the card says why and the address is changed on the computer itself.

**The dialog's own checks**, each with its reason when it fails: the interface is not a capture interface
(`host_capture_interface`; in the first seconds after a start DENIS cannot tell yet, `host_capture_unknown`); the network settings are the simple case above (`host_netplan_unknown`); the console listens
on every address of the computer (`DENIS_LISTEN` is `0.0.0.0` or `::`), so it will answer at the new one
(`host_ip_would_cut_console`: listening on the old address only would cut the only way to the console, and listening on
loopback behind a reverse proxy or on another address means a confirmation can never arrive at the new address); all
three ways back can be set up (`host_ways_back_not_ready`: run the installer again); no other change waits
(`host_address_pending`). DENIS's own checks, as before a restart: no update of DENIS under way (`update_running`), no
backup being written (`backup_running`), and no action on the network that ends within 20 minutes or is being set up
or released now (`action_expiring`). Equipment often admits only the management address it knows; a release that has to reach it
while the change waits could fail, so the change waits until those actions are over (`host_precheck_failed` with the
reasons). These checks are made when the change starts; nothing holds a new timed action or a release while the
change waits, so do not start or release actions until you keep the change or go back (the dialog says so). Then the
form (fixed or DHCP, address, prefix length 8 to 30, gateway in the same network, up
to three name servers, 2, 5 or 10 minutes to confirm), the tick "I can open the console at the new address from where I
sit" and the password.

**What happens.** The certificate of the console is made anew for a fixed new address by the authority that is there,
before anything changes. A new authority is never made here (agents and browsers trust the one there): when that
authority may not sign for the address or its key is missing (`certificate: authority_cannot_sign`), or it ends within a
year (`authority_expiring`; DENIS makes a new one at its next start, and that is when agents trust it anew), nothing is
made, and an uploaded certificate is left alone (`custom`): the browser then warns once at the new address. The host helper then keeps a copy
of the netplan file, **arms the three ways back**, writes the new file and applies it (`netplan generate`, `netplan
apply`):

1. its own timer: the job waits for the time to confirm;
2. a timer of the operating system (`systemd-run`) that runs the host helper's way back even when the host helper itself
   stopped. It is armed before the new settings are applied, so it waits the time to confirm plus 30 seconds plus the 4
   minutes `netplan generate` and `netplan apply` may take: it never comes before the host helper's own time;
3. the boot unit above, enabled only while the change waits, which puts the copy back at the next start of the computer.

The first of these that runs, or a person's answer, decides; every later one finds nothing to do. New settings that do
not apply are taken back at once (the job ends *Went back*, `apply_failed`).

**Keeping it.** The console at the old address stops answering. Open the console at the new address, sign in and press
**Keep**: only that counts, because it proves the new address can be reached. It proves exactly this and nothing more:
a browser where you sit reached this console at the new address. It does not prove that the equipment DENIS reaches
(switches, firewalls and controllers whose access lists admit only the old address) still answers DENIS, that agents or
the MSP link reach DENIS, or that the computer can be reached from every network that matters (best guess: Linux
answers on any of its addresses from any network it is on, so reaching the new address from the old segment says little
about other segments). The Keep dialog says so. DENIS compares the local address of the
connection the request arrived on with the new address (with DHCP: an address the interface has now that is none of the
old ones: when the DHCP server gives the computer the address it had, the change cannot be kept and the old settings come
back, so give it another address there or leave the settings as they are; the dialog says so); a Keep that arrived elsewhere is refused (`host_keep_wrong_address`), and the page at the old address shows
the link to the new one instead of Keep. While the change waits, a banner with the time left is on every page of the
console. The time left is counted from the host helper's own time (`confirm_until`), not from when the page was opened.
**Go back to the old address now** is possible from either address while it waits, needs no password and no switch (a
way back must always be possible). After Keep there is no automatic way back; agents, an MSP link and bookmarks that use
the old address are changed by hand.

When nobody keeps it, the old address comes back by itself: the job ends *Went back* with the way that took it
(`time_ran_out`, `way_back_timer`, `way_back_boot`, `helper_restarted`, or `person_chose`; `way_back_command` when
root ran `denis-host-helper host-helper revert-network` by hand, or `install.sh --uninstall` ran it). *Went back* is said
only when the interface has its old address again (with DHCP: an address); it has 20 seconds for that. A settings file that
somebody changed by hand while the change waited does not hold the way back up: it is kept as
`/var/lib/denis-host-helper/address/changed-by-hand.yaml`, and the job's output says so. When even putting the old
settings back fails (`revert_failed`), or the old address does not come back (`revert_unverified`), the job ends *Failed*
and the other ways back stay armed. The card then says so and
offers **Go back to the old address now** again, as often as needed; the change can no longer be kept, and a new change is
refused until the old settings are back. The job keeps its end *Failed*; the card says when the old settings came back and
by which way. When the console cannot be reached, or the host helper is older than 4.10.1 (the card then shows the
command instead of the button), root takes the same way back on the computer:

```
sudo /usr/local/libexec/denis/denis-host-helper host-helper revert-network
```

Audit: `host.address.applied`, `host.address.confirmed`, `host.address.reverted`, `host.address.revert_asked` (asked for
again, and the old settings were not back when the host helper answered), besides the `host.job.*` rows.

## Shutting the computer down

Experimental. DENIS can switch the computer off and can never switch it on. So **Shut down the computer** is not offered
until **root on the computer has allowed it**, once, with one command (off by default; the installer never runs it and
DENIS cannot):

```
sudo install -D -m 0644 /dev/null /etc/denis-host-helper/allow-shutdown
```

The host helper refuses every shutdown while that file is missing, not a plain file, not root's, or writable by anyone
else (`shutdown_not_allowed`); `sudo rm /etc/denis-host-helper/allow-shutdown` takes the yes back. Its `hello` says
whether the file is there, and the card shows the command to a local administrator while it is not
(`host_shutdown_not_allowed`). This keeps a limit inside the host helper: a program that took over DENIS cannot switch
off a computer whose root never said yes. It is also not offered until an administrator of the whole installation, at
the customer's own console, has stated how the computer is switched
on again (**Say how it is switched on…**: Wake-on-LAN, a switched power socket, the management controller (BMC, vPro) or
a person on site, with details for the colleague who needs them). DENIS does not check the statement; it is kept with the
name and the time (`host.power_on`, audited `host.power_on_stated`) and shown in the shutdown dialog.

The red dialog says that DENIS watches nothing until the computer is switched on again, that actions with an end time
end only after DENIS runs again, that DENIS never tried the stated way, and that it cannot be undone or stopped once its
10 seconds run. It asks for a tick, the typed phrase `shut down <host name>` and the password. The checks before are those
of a restart (an update or a backup under way, an action that ends within 20 minutes, the leader of a pair). The host
helper switches the computer off 10 seconds after its answer (`systemctl poweroff`); the job ends *Done* when the host
helper starts again after the computer was switched on, *Failed* (`not_shut_down`) when the computer stayed up. Never
over the MSP channel and never automatic. Refusals: `host_shutdown_not_allowed`, `host_power_on_not_stated`,
`host_confirm_phrase`.

## Who may ask from an MSP

**Settings, This computer → Who may ask from an MSP** shows everyone who sees the page the service window and the operators
of the current link the customer allows; **Change…** is offered only to the local administrator. See
[MSP management](msp-management.md#host-jobs-from-the-msp).

## Removing it

`install.sh --uninstall` switches the host helper off and removes its units and its copy of the program. While a change
of the management address still waits for its confirmation, it first puts the old address back (the host helper's way
back); when that does not work it stops with a message and removes nothing, because the new address would otherwise stay
for good.
`install.sh --uninstall --purge` also deletes its state folder `/var/lib/denis-host-helper` and root's opt-in file `/etc/denis-host-helper/allow-shutdown`.

## How sure this is

The program parts (the request format, the caller check, the job files, DENIS's client and its strict reading of the
answers, the states, the record of host jobs and the look at the host helper's record) are tested, against the host
helper's own server on a test socket. The update operations are tested against a fake program runner and texts written
in the format apt prints (best guess: they are not yet captured from a running Ubuntu or Debian computer, and apt's
simulation output is text meant for people; a line the host helper cannot read refuses the whole operation). No update
was installed on a real computer yet: installing updates through the host helper is not tried. That the install's own
service (`systemd-run --wait --pipe`) hands back apt's output and exit code, runs the packages' scripts (initramfs, boot
loader) without the host helper's hardening, outlives a restart of the host helper, and that `NEEDRESTART_SUSPEND=1`
keeps needrestart from restarting services are documented or best guesses until they are tried on a test machine. The restarts and the CPU set are tested the same way, against a fake program
runner and folders that stand for the computer: no test ran `systemctl`, restarted anything or changed a CPU set. That
`systemctl reboot` lets the job's file reach the disk within the 5 seconds, that `CPUAffinity=` in the drop-in takes
effect at the next restart, and the standby's note on a real PostgreSQL pair are best guesses until they are tried on
a test machine. The change of the management address is tested on netplan files written for the tests (an Ubuntu
installer's file, DHCP, cloud-init, two interfaces, a bond) with a fake program runner: no test ran netplan or systemctl or
changed an address. That `netplan generate` before the network starts is enough for the boot unit, that the transient
timer survives a crash of the host helper, and the hardening the host helper's unit allows for `netplan apply` are best
guesses until every way back is tried on a test machine. Shutting down is tested the same way; Wake-on-LAN and the other
ways to switch a computer on are never tried by DENIS. The systemd parts (socket
activation, the folder modes systemd creates, a connection from the DENIS service under its sandbox) are best guesses
until they are tried on a test machine; this page will say so when they are.
