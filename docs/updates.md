# Updates

DENIS can tell you when a new version is out, show you what changed, and install it for you: **now or at a time you
choose**, with a backup first and without touching your data. **Security updates install by themselves** (on by
default for a new installation since 4.2, one switch to turn off): see
[Automatic security updates](#automatic-security-updates).

## How it works for you

1. Every few hours DENIS asks GitHub whether a newer **release** exists. If so, a bar appears under the header:
   *"DENIS 4.11.0 is available. What's new"* (everyone sees it; only administrators can install).
2. **What's new** opens the changelog and your choices:
   * **Install now**: a progress list shows each step; the page reloads on the new version.
   * **Schedule**: pick a time (for example tonight at 03:00); DENIS installs then.
   * **Remind me in 3 days**, or **Skip this version**.
3. **Settings → System → Updates** shows the current version, when DENIS last checked, and **Check for updates now**.

## What happens during an install, and why it is safe

| Step | Detail |
|---|---|
| Verify | The release's checksum list must carry a valid **signature** from one of the project's [two release keys](#the-two-release-keys) (the public keys are built into your DENIS). A file that does not match the signed checksum is refused. A compromised GitHub account alone cannot push code to you. |
| Test | The new program is asked for its version before anything is replaced; if it cannot run on this machine the update stops with nothing changed. |
| Back up | **From 4.6.0 on SQLite the copy belongs to the migration:** the new program, at its first start and before it changes anything, writes a verified copy of each database it is about to upgrade to the `backups` folder (`denis-before-<version>-<time>.db`, owner-only; the newest five per folder are kept; tenants in `backups/tenants/<id>/`). That covers every way of updating (this button, a package, a container image, a person replacing the program), and nothing can be written between the copy and the upgrade. The installer only checks first that the copies will fit and does not start the update otherwise: twice the size of each database (with its write-ahead log) that the new program upgrades, added up for all the databases whose copies go to the same disk; a database the new program does not upgrade needs no room. The new program checks again before each copy: twice the database's size, or once when an update installed by 4.5.x already holds a copy of that database (see [Free space for an update](#free-space-for-an-update)). If the copy cannot be made at start, the database is **not** upgraded and the start fails (the previous program still opens the untouched file); `DENIS_MIGRATE_WITHOUT_COPY=1` upgrades without the copy, at your own risk (Health says so). On PostgreSQL the installer still takes a `pg_dump` before the switch (tenants: one archive each beside it; if one of them fails, the update does not start); an update made outside the built-in updater takes none there, so take one yourself. Updates installed by 4.5.x took the copy in the old program, as before. |
| Switch | The old program is kept as `denis.previous`, the new one takes its place, and DENIS restarts **in place** (same process, same arguments). |
| Confirm | The update counts as done when the new version has run for at least a minute **and** its mandatory parts work (see [How an update is confirmed](#how-an-update-is-confirmed)); time alone does not confirm it. Until then (at most about eleven minutes after the new version has finished starting) DENIS starts no automatic response by itself; see [Never in the middle of an enforcement action](#never-in-the-middle-of-an-enforcement-action). If the new version fails to start twice, the **previous version comes back automatically**. From 4.6.0 the database is put back from its copy only when the previous version cannot use the upgraded one ([Going back without a restore](#going-back-without-a-restore-from-460)); the console tells you what happened. |

### Two signatures (4.11.0)

From 4.11.0 a release carries **two** signatures on its checksum list: the Ed25519 signature of the release workflow
(`SHA256SUMS.sig`) and a post-quantum one, **SLH-DSA-SHA2-256s** (FIPS 205; `SHA256SUMS.sig2`), which DENIS's maker adds on a
machine of his own after the release was built. The signed lists and the list of versions on usedenis.com get a copy with both
(`lists-v2.json`, `latest-v2.json`).

* **In 4.11.0 the first signature decides, as before.** DENIS checks the second one of every release it installs and says the
  result: under *Settings → System → Updates*, in the log, and in `GET /api/update` (`second_signature`: `good`, `missing`, `unread`
  or `bad`). A release that does not have it yet, or whose second signature does not verify, still installs. If DENIS says that
  one did not verify, please tell the DENIS project.
* 4.11.0 checks the first signature of the lists and of the list of versions, and does not read the copies with both.
* **A later version will require both**, so that neither a leaked build secret nor a break of one algorithm is enough to give you a
  program. This is planned for 4.11.1.
* **The installer reports the second signature and never requires it**, and it checks it only when the machine has OpenSSL 3.5 or
  newer (older ones do not know the algorithm). Installing by hand therefore always stays possible.
* While the newest release is still missing one of its files, the update check offers the newest complete one before it, so a
  release that is being finished does not hold back the one you can install.
* DENIS 4.10 and older check the first signature only and update to 4.11.0 as usual.
* **An own copy of the release files** (a mirror inside your network) needs nothing new for 4.11.0. Add `SHA256SUMS.sig2`,
  `lists-v2.json` and `latest-v2.json` before you install a version that requires them.

### The two release keys

From 4.10.1 a DENIS accepts a signature from either of two keys built into it. The **main key** signs every release. The
**standby key** signs nothing while the main key is safe; its private half is kept offline. If the main key is ever lost or
leaked, the next release is signed with the standby key and installs like any other, and it no longer accepts the old main
key. Whatever this documentation says about "the release key" holds for both: the update button, automatic updates, the
fallback host, remote agents, the signed lists and the installer. A DENIS older than 4.10.1 knows only the main key and would then have to
be updated by hand with the installer. The keys that sign licenses are different ones.

Your data is not changed by updating: the database is migrated forward by the new version exactly as in any manual
upgrade, after the backup exists. Only newer versions are offered; a downgrade is never installed.

## When an automatic rollback is not possible

### Going back without a restore (from 4.6.0)

Every database carries a **compatibility floor**: the oldest DENIS that can still use it (the settings row
`schema.min_reader`, for example `{"schema": 65, "version": "4.6.0"}`). Most format changes only add things (a table, a
column with a default) that an older DENIS simply does not look at; those leave the floor where it is. Only a change an
older DENIS would misread raises it, and the release notes say when a release does. A DENIS at or above the floor opens a
database even when its format number is newer than its own: nothing is migrated, the number is not changed, one
warning in the log says so, and `GET /api/health` shows the database's format, the program's and the floor (field
`ha.schema`).

So when an update did not raise the floor and the new version has to go back, **only the program is swapped: nothing is
restored and nothing recorded since the update is lost** (alerts, settings, the record of blocks still on devices). When
it did raise the floor, the copy taken before the upgrade is put back as before; everything recorded after that copy
is not in the restored database. The decision is made per database (the main one and each tenant's), and the rollback
note says for each one whether it was kept or restored. While an update is not confirmed, the update status of the API
says which it would be (`rollback_kind`: `swap`, `restore` with `copy_at`, the time of the copy, or `manual`; the
console's update box does not show it yet in 4.6.0).

In 4.7.0 two kinds of data raise the floor in the transaction that writes them (nothing else of 4.7.0 does): a sealed
single sign-on client secret, and a threat list put into its trial (an older DENIS knows no trial and would let such a
list block every match by itself). A database that holds neither keeps its floor, and 4.6.x still uses it on SQLite;
one that holds either is restored from the copy when the update goes back. Without a restore: stop DENIS and run
`denis secrets undo-v77` ([Operations](operations.md#rolling-back-v77)).

4.10.0 does not raise the floor, but an older version refuses the recovery codes of the authenticator app that 4.10.0
converted or made (the sign-in with the app itself is not affected):
[Recovery codes after going back](operations.md#recovery-codes-after-going-back-4100).

Limits, stated plainly:

* This works between two versions that both know the floor: **4.6.0 and later, on SQLite**. Going back from 4.6.0 to
  4.5.x works as before (the copy is restored), because 4.5.x refuses every newer format number. The first update that
  can go back without a restore is 4.6.0 to the version after it.
* **PostgreSQL:** unchanged in 4.6.0. The floor is recorded and a program below it is refused with a message that names
  the version needed, but an older program still refuses a newer schema number, and there is **no automatic return after
  a schema change** (see the first bullet below).
* That an older DENIS works on a newer additive database is **tested with automated tests** (the store's whole contract
  list runs against such a database), not yet on a real installation: the first real case is 4.6.0 and the version after
  it.

### When it cannot go back by itself

The starts are counted once the new program has read its options, taken its lock and found its data. A version that fails
before that (it refuses an option you use, say) is not counted: put the old program back by hand.

After a switch the new program must run for at least a minute and show that it works (see below). If it fails to start twice, the third start puts the previous
program back (and, on SQLite, the pre-update database when its format had changed). From 4.6.1 a start counts as a failed
start only within 24 hours of the install, and not while an agent runs and waits for its master (state *confirmed pending
master*): restarts after a power cut or a reboot during a long outage no longer bring the previous version back. A version
judged degraded (see [How an update is confirmed](#how-an-update-is-confirmed)) still goes back at its next start. Since 4.5.0 two cases (and since 4.5.2 a third, last in this list) are
refused instead of half-done, and the new program keeps starting:

* **PostgreSQL, the schema was migrated.** The old program refuses a schema newer than itself (also in 4.6.0, whatever
  the compatibility floor says: PostgreSQL does not use the floor yet), so putting it back would
  leave both nodes unable to start. DENIS records the schema version before the update and the one the new program
  found after it opened the database; when they differ it does not put the old program back. The note (in the console's
  update box and in the log at every start) names both versions and the pre-update dump. To go back by hand: stop DENIS
  on both nodes, restore that dump with `pg_restore --clean`, then start the previous version. The dump holds the main schema and the control
  schema. From 4.10.1 every tenant schema has an archive of its own beside it, in the folder `denis-before-<version>-<time>.db.tenants`
  (from 4.5 to 4.10.0 they were in the dump itself). With tenants, restore into a new, empty database: first the dump as the user
  DENIS connects with, then each `t_<id>.dump` as the database administrator with `pg_restore --dbname=<new database>`: its
  tables belong to the tenant's role, which must exist (it does on the same server). A new version that fails
  before it opens the database is rolled back as before.
* **`denis.previous` is missing.** Nothing is changed (the database neither), and the note says so.
* **A restore copy cannot be made or does not pass the check** (no space, a damaged backup, a missing backup of a
  database whose format changed). Since 4.5.2 every database's restore copy (the default one and each tenant's) is
  written beside the database, synced and checked with SQLite's integrity check *before* anything is changed; if any
  of them fails nothing is changed, the program is not put back, and the note names the database. From 4.10.1 a reason
  that can pass (no space, a database another program is writing to) is not final: the next starts try again, five times
  in all.

Once the copies are ready the marker is rewritten as "restoring" and the program is put back; each database is then
switched with one rename (the replaced one, with its write-ahead log, stays beside it as `...failed-<time>`; the
restored database never meets the old log). The rollback counts as done, and the marker is removed, only when every
database is confirmed back. From 4.6.1 the note and the record that keeps an automatic update from installing the same
version again are written (and synced) before the marker is removed, and the installer syncs the new program and
`denis.previous` to the disk before it switches, so a power cut at the wrong moment cannot leave an empty program file. If it is interrupted, or one tenant cannot be switched, the marker stays and the next
start finishes the restore; the note says what is still open. The marker also records which databases the rollback means
to put back and the format each was at then, and the retry keeps to that:

* A database is put back only if it is still at the format it had when the rollback began. One that has moved on since
  (a newer program migrated it) is never replaced by the backup from before the update.
* A missing database is put back only if this rollback itself had set it aside, which the aside file proves (the marker
  names the file the database is set aside under before the rename, and the retry restores a missing database only when
  that file exists and is the very file that was planned); a tenant deleted, or a database that vanished for another
  reason, stays missing and the note says so with the backup to restore it from by hand.
* A rollback that is just starting takes only a database the update migrated: its format must be above the one before the
  update and not above what the program being rolled back writes. An older one, or one a later program migrated, is left
  exactly as it is and the note says so. Immediately before a database is set aside it is checked once more (format and
  file identity); a database that changed since the plan is left untouched.
* The old program is started only after the swap is verified: the marker records the hash of `denis.previous`, and the
  file at the program's path must have it. A swap that failed (even together with a failed write of the marker) is never
  followed by a start of the program that was just rolled back, and the missing `denis.previous` alone is no proof that
  the old program is in place; the next start tries again.
* Only the program that was rolled back and the version rolled back to finish a rollback. When a third version is
  running (a package or image upgrade made in between), the marker is dropped with a note and the databases stay as
  they are; the backups taken before the update remain in the backup folder.
* If the new program is still the one in place (the old one could not be put back, for example a full disk), it keeps
  running instead of restarting itself; after the third failed start the rollback is given up with a note, like a
  rollback without `denis.previous`.
* **When a database is not back after a rollback** (4.11.0). A database that was set aside and whose copy could not be put
  in its place yet (a full disk, a copy that is gone) stops every start, also when it is the database of one tenant:
  DENIS would make an empty one there. The note names the place and the file the newer database is kept as
  (`...failed-<time>`). Remove the cause (free space, put the backup back where the note names it) and start DENIS:
  the rollback goes on. If the backup is gone for good, stop DENIS and either put another backup made by the previous version
  in the place of the database, or go on with the newer version: rename the kept file back (and its `-wal` file, if there
  is one) and install the program of the newer version again.
* **Rolling back to a version before 4.5.2.** Those programs do not know the "restoring" marker and remove it at their
  first start. A database that could not be switched back (the note names it and its backup) is then not retried: restore
  it by hand from the backup named in the note, before starting the older program.

In both cases the update is no longer counted against further starts; once the version is confirmed the note
goes. A node of a pair that comes back as standby after an update is confirmed when its health responder answers (after at least a minute),
so restarts while the other node leads no longer roll a working version back.

**What a rollback checks and reports (4.5.3).**

* *One read per database.* The rollback reads each database file once (device and inode, size, modification time and
  SQLite `user_version`, taken together) and decides eligibility, makes the restore copy, writes its plan to the marker
  and, immediately before the swap, compares against that same snapshot. A file that has taken the path since (another
  program, a package upgrade, a restore by hand) is a different snapshot and is left untouched, with the marker kept. After
  the rename the file under the aside name is compared once more; a different file that slipped in is put back. A database
  seen missing is restored only with the proof of the rollback's own aside file, and only while the path is still empty. What
  remains is the time between two system calls (the rename itself cannot be made conditional); do not run another program on
  the data directory while a rollback is under way.
* *The old program is the recorded one.* The install records the SHA-256 of the program it kept as `denis.previous`; the
  rollback refuses a `denis.previous` with another hash, and one that is identical to the running program (there is nothing
  to go back to). The recorded digest is never replaced by a newer read, also across a resumed rollback. The program is
  hashed again just before it is started and must still be the verified one.
* *Program and databases are reported apart.* The note says that the program was put back and, separately, which databases
  were restored, and lists the ones the rollback did not touch because it could not prove they were the update's
  (`DATABASES LEFT FOR MANUAL RESTORATION`, each with its backup). The list is also kept in
  `update-manual-restore.txt` in the backup folder. Restore those by hand with DENIS stopped.
* *Limit.* A DENIS older than 4.5.2 does not know a plan in the marker and discards the marker at its first start (see above).
  Rolling back to one needs the manual restore procedure.

### How an update is confirmed

Since 4.5.3 the one-minute timer is only a floor. The marker of an update is removed (the update is confirmed) when the
running version has shown that its mandatory parts work:

| Mode | Confirmed when |
|---|---|
| Collector (console) | the console answers a request on its own address (from 4.10.1; until then an open port was enough) with a whole HTTP answer, over HTTPS when it serves that (from 4.11.0; a connection that is only closed is no answer), the database accepts a write, and capture is not down on every interface. A quiet network is healthy: no traffic count is looked at. |
| Standby of a pair | the health responder answers. |
| Agent | the first report was delivered to the master. |

* **A master that cannot be reached** (connection refused, timeout, no route: a WAN outage) is not the new version's fault.
  The agent's state is **confirmed pending master** (`/api/health` field `update`, the console note and
  `update-status.json` in the backup folder). The marker stays, **nothing is rolled back** however long the outage lasts, and
  the version is confirmed by the first delivered report. From 4.6.1 a restart of the agent in this state (a power cut, a
  reboot) is not counted as a failed start either. (Best guess: DENIS cannot tell from the agent whether the master
  is down for a reason of its own; it treats every transport failure alike.) A master that answered and refused the report
  (a rejected batch, HTTP 500, a rejected token) is a failed send: degraded.
* **Degraded** is a mandatory part that failed after the first minute, or one that is still not ready after ten minutes.
  The console note, the log and the health field `update: degraded` say what. With the automatic return **on** (the default)
  the update is then treated like a failed start: DENIS restarts once and the start-up guard puts the previous version back.
  With `--auto-rollback off` nothing is restarted or restored; decide by hand whether to go back (the note names the steps).
  A version that recovers later is confirmed.
* The confirmation is bound to the update it was started for (both versions and the recorded digests of the old and the new
  program); a marker of another update is never removed by it. A marker that is there and cannot be read is not taken for a
  finished update (4.11.0): it stays and is looked at again. A state that could not be written to `update-status.json` is
  written at the next look.
* **Until the confirmation DENIS starts no automatic response by itself** (hold (b), see
  [Never in the middle of an enforcement action](#never-in-the-middle-of-an-enforcement-action)); releases and expiries
  run, and a person can still block unless going back from the update would put the database back from its copy (then
  a new block by hand waits too, from 4.6.1). The hold ends at the confirmation, or at the latest eleven minutes after the
  confirmation began (the ten minutes of the deadline plus a margin). Those minutes are counted from the moment the new
  version has finished starting (its databases copied and upgraded, every tenant loaded), the same moment the ten-minute
  deadline is counted from: until 4.6.0's review the hold was counted from the start of the process, so a start-up of more
  than a minute (large databases to copy and upgrade) ended the hold before the deadline, while the version could still be
  rolled back and its database restored from the copy, which would lose the record of a response started in between. A
  version that never gets that far (a start-up that hangs) ends the hold 30 minutes after its start.

### Free space for an update

Each database that an update upgrades is copied first (on SQLite, see *Back up* above). Before it switches, the installer
asks for **twice** the size of each such database and its write-ahead log (the `-wal` file beside it) to be free, added up
for all the databases whose copies go to the same disk; a database whose format the new program does not change needs no
room (the new program says which format it upgrades to). Twice, because a copy of a database that is still being written to
can grow while it is made, and the disk must still have room for the database itself afterwards.

At its first start the new program checks again, database by database: twice the size, or **once** when the update in
flight was installed by DENIS 4.5.x and its installer already holds a full copy of exactly this database at its present
format. Why: a 4.5.x installer took that copy before the switch without checking space, so a disk with between one and three
times the database free would otherwise fail every start of the new version, and the start-up guard would put 4.5.x back.
With the rule of once, the copy this start makes still has room; if the disk fills during the copy, the copy is removed and the
database is not upgraded (it fails safe). (Verified by the tests of this build, with a simulated free space.)

### Turning the automatic return off

Some operators want to restore by hand. `denis run --auto-rollback off` (also `denis agent`; environment
`DENIS_AUTO_ROLLBACK=off`) switches the automatic return to the previous version off. **The default is on** (unattended
installs rely on it). Off: when a freshly installed version fails to start twice, nothing is restored and no old program is
started; the update marker stays exactly as the install wrote it, the log and the console show a note (at every start)
with the steps to go back by hand (stop DENIS, put `denis.previous` back as the program, restore the backup of the
database, which the note names), and the new version keeps starting. A rollback that has already begun is finished anyway,
so that no database is left half put back. Remove the setting and restart to let DENIS return by itself. The setting is
read from the command line or the environment because the guard runs before the database is opened.

## Automatic security updates

**Automatic security updates are on by default, and you can switch them off:** *Settings → System → Updates →
Install security updates automatically* (administrators only, one setting for the whole installation, audited as
`update.auto` with the value before and after).

Security updates are always free of charge.

**What is installed by itself.** A stable release **of the version line that runs**: on 4.2.1, the releases 4.2.2,
4.2.3 and so on; on 4.1.6, 4.1.7. These are the releases that carry fixes for the line, security fixes included.
**Never by itself:** a new minor or major version (4.3.0, or a new major version), a pre-release (even with pre-releases switched on;
a release counts as one when its tag has a `-` or GitHub marks it as a pre-release), a version you skipped, or a
version that had to be rolled back after it was installed (automatically or by hand). Those are offered in the update
bar as before and wait for you.

**Exactly the version it chose.** The automatic install puts in place the release it picked and nothing else. If
GitHub cannot deliver that release's files, usedenis.com is used only when it offers exactly that version; otherwise
the attempt fails with nothing changed and is tried again later. It never takes another version from the fallback
host instead.

**Skipping a patch.** *Skip this version* in the update window applies to the release offered there. When the update
bar offers a newer line (4.3.0) and a patch of the running line (4.2.4) is the one that would install by itself, that
patch cannot be skipped on its own: switch automatic security updates off, or choose a daily window, to hold it back.

**How.** Exactly the steps of a manual install, nothing skipped or weakened: the signature on `SHA256SUMS` must
verify with the release key built into the program, the signed list must be the list of the release being installed
(from 4.6.1 its first line is `# denis-release <version>`; a list of 4.6.1 or later without that line, or naming another
release, is refused, while a list of an older release, signed before the line existed, is still taken), the file must
match the signed checksum, the new program must report its version, the database is backed up, the old program is kept, and the previous version comes back by
itself if the new one does not start. DENIS looks for a release with its regular check (every six hours, and at once
when you switch the setting on); when GitHub's newest release is a new minor version, it reads GitHub's release list
to find the newest release of the line that runs (from usedenis.com only the newest stable release is available, so
when GitHub cannot be reached a patch of an older line is found at the next check that reaches GitHub).

**When.** By default an eligible release is installed **as soon as it is found**. Under *When* you can choose
**Only inside a daily window** instead and give the hours (from, to; this server's local time, for example 2 to 5; a
window may run over midnight, 22 to 4): a release found outside the window waits for its next opening. The window
counts for the automatic security updates only. (The *Schedule* button in the update window, which existed before,
installs one offered version once at a time you pick; it is kept as it is and is the way to time a new minor version.)
Changing *When* is audited as `update.auto_timing` with the value before and after. A change of the switch and of
*When* in one save is checked as a whole and saved together, or not at all. On the night summer time starts, a window
whose hour is skipped by the clock change (2 to 3 in central Europe) opens in the hour after the jump instead; on the
night it ends, the repeated hour is just one more hour.

### Never in the middle of an enforcement action

An update holds enforcement in two ways, named apart (4.6.0):

| | Hold (a): the swap | Hold (b): not confirmed |
|---|---|---|
| How long | seconds: from just before the program is replaced until the new one runs | minutes: from the moment the installer checks space until the switch, and in the new version from its start until the update is confirmed, **at most about eleven minutes after the start-up has finished** (30 minutes after the start if the start-up never finishes) |
| What waits | every write to a device: a block, a quarantine, a port change, its removal, an expiry, an extension, *Enable port*, the switch write test | what DENIS starts by itself and that is not an undo: an automatic block by a rule or Autopilot, an automatic extension of a block, the Palo Alto re-registration. From 4.6.1 also a person's **new** block, quarantine or port switched off, but only while going back from the update would put the database back from its copy (the update status says `rollback_kind: restore`) |
| What always runs | reads | **a release, an expiry, *Enable port*, an extension, a check of a device**, and a person's new change while going back would only swap the program |
| Running actions | waited for, up to a minute (a new block, quarantine or port switched off by hand waits meanwhile, a release does not, 4.10.1); otherwise the update stops with nothing changed. An automatic update tries again after 15 minutes, a planned one 10 minutes later (three attempts in all); one started by hand is started again by hand | not waited for: it only stops new ones |
| What you see | "DENIS is installing an update and restarts in a moment" (code `updating`) | for an automatic response: "DENIS was updated a few minutes ago and has not confirmed the new version yet. It does not start responses by itself until then. A person can still apply this by hand, unless going back from the update would put the database back from its copy." (code `update_unconfirmed`); for a person's new change while going back would restore the copy: "... If the update is rolled back now, DENIS puts its database back from the copy taken before the update and would forget this change while the device keeps it, so new blocks, quarantines and ports switched off wait until the update is confirmed (at most about eleven minutes). Releases and expiries still run. Nothing was changed; try again after the confirmation." (code `update_unconfirmed_restore`) |

Hold (a) is the hold of earlier versions; a release that is refused in those seconds runs again at the next pass of the
expiry job. Hold (b) exists so that a version that has not shown it works does not change your network by itself: if
it is rolled back, it has started no automatic response. An automatic response it refuses is not queued; it is recorded
as not applied, and the next match after the confirmation acts. It ends when the update is confirmed, when an automatic
return can no longer happen, or about eleven minutes after the start-up has finished in any case (30 minutes after the start if it never finishes); in the last two cases Health says that
automatic responses were resumed although the update is not confirmed. `GET /api/health` shows the hold that is on
(`ha.update_hold`: `swap` or `unconfirmed`), and so does the update status (`update_hold`). Alerts and notifications are
not affected by either hold.

**Why a person's new block waits too (4.6.1).** When the new version has upgraded a database, going back from it puts
that database back from the copy taken just before the upgrade. Everything recorded after the copy is gone from DENIS,
but a block, a quarantine or a port switched off in those minutes stays on the device: DENIS would no longer know it,
show it or end it. Until 4.6.0 the refusal text only warned about this; from 4.6.1 such a change is refused with nothing
changed (no record, no request to the device) while that rollback is still possible, and it can be made again as soon
as the update is confirmed. A release, an expiry, *Enable port* and an extension are never held: undoing must always be
possible. While going back would only swap the program (the database format did not change, or the previous version can
read the upgraded one), nothing is lost by going back and a person's change runs as before. Two cases are not covered:
with `--auto-rollback off`, after hold (b) has ended, a rollback you start by hand that restores the copy still forgets
what was applied in between (check the device afterwards); and a PostgreSQL installation whose schema changed is
restored by hand from its dump (`rollback_kind: manual`), so the same applies there. (Verified by tests of this
build; not tried on a real update.)

(4.6.0 adds hold (b) and its two classes; which enforcement call is automatic and which a
person's is decided by the enforcement gate from who started it: a rule, Autopilot or an automatic extension is
automatic, a person's apply or approval is not; verified by reading the code of this build.)

**What you are told** (the bell, and your notification channels by their minimum level):

| What happened | Notice |
|---|---|
| Installed | *Update X was installed* (info), with the version before and "installed automatically" |
| Failed before anything was replaced (download, signature, test of the new program) | *Automatic update to X failed* (high), with the reason. Nothing changed; tried again after a day |
| The new version did not start and the previous one came back | *Update X did not start and was rolled back* (high); from 4.10.1 *Update X did not work and was rolled back* when it started and was judged [degraded](#how-an-update-is-confirmed), with the reason. That version is not tried automatically again; install it by hand once the cause is known |
| The new version did not start and the previous one could not come back | The console's update box and the log say why (see [When an automatic rollback is not possible](#when-an-automatic-rollback-is-not-possible)); the new version keeps running |
| A release marked as a security fix that is not installed by itself (automatic updates off, or it starts a new line) | *Security update X is available* (high). Also for a security release of the running line while the update bar offers a newer line |

**A new installation and an existing one.** A database created by DENIS 4.2 or newer starts with automatic security
updates **on**. An installation that existed before keeps its behaviour: they stay **off** until an administrator
chooses, and DENIS asks once (a notice in the bell, a banner, and the question with *Turn on* and *Keep off* in
*Settings → System → Updates*). Nothing is switched on without that choice. The default is decided at the first start
that checks for updates: a program started with `--no-update-check` decides and saves nothing (unless
`--auto-security-updates` is given), shows automatic security updates as off, and does not tell its agents to update
because of them. If the saved choice cannot be read at a start (a database error), nothing is decided or saved and
nothing is installed until it can be read; a saved value that cannot be understood counts as off until an
administrator chooses again.

**While they are off,** the Health page shows an advisory, "Security updates are not applied automatically", with a
link to the setting; *Dismiss for 30 days* hides it for 30 days. It also says so when they are on but this
installation cannot replace its own program (see the requirements below). `--no-update-check` still means nothing is
contacted, and then nothing is installed either; the advisory is not shown for such a build.

**Security releases.** The maintainer marks a release that fixes a security problem (the maintainer's release process): it then
carries a file `SECURITY-RELEASE`, and the console shows it as a security update. On usedenis.com the mark is part of
the signed list of what the host holds; on GitHub it is the presence of that file among the release's files, which is
not checked against a signature. Either way the mark is only a label: it makes the notice louder and never decides
what is installed; whether a release installs by itself depends on its version line alone, and every install is
verified with the release key as always.

**Remote agents** follow the master's choice through their own update modes (see
[Updating remote agents](#updating-remote-agents)): as long as no mode was saved for them, they follow the master
within its version line while automatic security updates are on, and wait for you while they are off.

**For scripted installations:** `denis run --auto-security-updates on|off` (or `DENIS_AUTO_SECURITY_UPDATES`) sets the
choice at start-up as long as no administrator has chosen in the console: an existing installation started with it is
not asked, and a later start with the other value changes it. **Once an administrator saves the choice in the
console, the saved choice wins**, like the other settings that are kept in the database (`--update-channel` works the
same way). Without the flag a new installation starts with them on and an existing one is asked.

**A pair of nodes (PostgreSQL).** Only the leader installs by itself. A standby does not run the updater while it waits:
it keeps the old version until you update it by hand (`denis update` on that computer), or until it becomes the leader,
when it follows a version the other node has run for six hours. Update the standby soon after the leader: a version that
changed the database can keep an older standby from taking over. At most one automatic install starts within six hours on the
pair, whatever its version, and the start is recorded with a compare-and-set in the shared database, so the two nodes
can never both start one. This order is covered by tests; it has not been tried on a real pair.

**Customers of an MSP.** The setting belongs to the installation, like the other update settings (a customer's
console cannot change it). A customer's agents follow it the same way as the installation's own agents until the
customer's administrator saves a mode in their console; their saved mode always wins, and the console shows which
mode they inherit while none is saved.

## Upgrading to 4.11

* **Make a backup first.** The database gets two new tables (schema 92). On SQLite, 4.6.0 and later still open it
  ([Going back without a restore](#going-back-without-a-restore-from-460)); on PostgreSQL an older version refuses it until
  the steps in [Operations](operations.md#rolling-back-v92) are done.
* **MSPs: your own console first, then the customers and the agents.** A customer on 4.11.0 pairs only with an invitation
  (`dml3.`) and only over `https://`. `denis msp customer add` makes an invitation now: a script that reads its output finds
  another code. Links that exist keep working ([MSP management](msp-management.md)).
* **An MSP with Full access can read stored [configuration files](config-files.md)**, with the passwords in them.
* **Agents:** update them too, so that their sites get the recognition of DNS and the other protocols by content and the
  watching of quiet targets.
* **EPSS scores no longer come with DENIS.** There are none until the first daily fetch ([details](detection-rules.md#software-versions-end-of-support-and-known-exploits)).
* **Off until you switch them on:** the rule `bittorrent_use`, [quiet targets](quiet-targets.md) (Experimental) and
  [encrypted backups](operations.md#backup-and-restore).

## Upgrading to 4.4

Back up the DENIS database and the file `secrets.key` before you update; the update makes its own backup too, but take
yours. At the first start 4.4 changes the format of stored passwords and keys in one step, and 4.3 cannot read it, so
the usual way back (restoring the backup the update made) is the safe one. Commands for the other ways back, and the
order of the steps for a PostgreSQL pair, are in [High availability](high-availability.md#upgrading-a-pair-to-44) and
[Operations](operations.md); `denis secrets migrate --dry-run` shows what would be converted without doing it. Read these
before you update a production installation:

* **Stored secrets change format (one way).** Each customer gets its own data key under the master key; see
  [Key management](key-management.md). Rotating the data key or the master key, and keeping a passphrase copy of the
  master key, work while DENIS runs.
* **The database schema goes to version 60.** An older program refuses a database it has not been built for.
* **New detections arrive switched off.** After the upgrade the new rules wait on the Rules page for you to decide; nothing
  new alerts until you switch it on ([detection rules](detection-rules.md)). Counts and sequences in your own rules are Experimental and off by default.
* **Licensing counts devices seen in the last 30 days**, in the tiers DENIS 500, DENIS 5000 and DENIS 20000
  ([Licensing](licensing.md)).
* **MSP management is no longer marked Experimental.** Rules an MSP sends you are *not allowed* until you change the
  setting (the other choices are *ask me* and *take new rules at once*; they arrive off) ([MSP management](msp-management.md)).
* **Shipped lists can update themselves; this is off by default.** The abuse.ch lists use the current ThreatFox and
  URLhaus interfaces with your Auth-Key.
* **Alerts and notices go through a durable queue.** A receiver that is down, a restart or a failover no longer loses a
  message; it can arrive twice, never zero times ([High availability](high-availability.md#delivery-is-at-least-once-not-exactly-once)).
* **Address spaces are declared by you.** Nothing changes until you declare them under *Settings → Capture*
  ([concepts](concepts.md#what-a-device-is-site-vlan-mac)).

## Known limits in 4.4.0

What 4.4.0 does not do, or has not proven, so that nothing here comes as a surprise:

* **PostgreSQL and high availability are Experimental.** The pair, the write fence and tenants on PostgreSQL were tested with
  PostgreSQL 16 in containers, with two processes on one machine and in a local fault lab. They were not run on a managed
  PostgreSQL service, not over many hours, and nothing was measured with 10, 50 or 100 tenants. Two lab scenarios (a
  half-open link to the database) are fixed but not yet confirmed in the lab ([details](high-availability.md#where-things-stand)).
* **New connectors are Experimental:** TP-Link Omada, MikroTik Wi-Fi and Cisco Catalyst 9800 were not tried on real
  equipment in 4.4.0. Since 4.4.2 TP-Link Omada is verified on a real controller and carries no label. Azure stays Experimental. UniFi Wi-Fi blocking, the Cisco FDM and FMC firewalls (virtual) and AWS were tested in
  a lab and carry no label ([validation](nac/validation.md)). Hyper-V and NSX are read only.
* **Three new detections are Experimental** (name poisoning and industrial networks), and so are counts and sequences in
  your own rules.
* **A split of one hardware address** is confirmed by an administrator; alerts, baselines and flows per split device are not
  done yet.
* **Sizing:** there is no measured sizing table yet; any number is an estimate.
* **The Start page** has not been timed by outside testers, so no claim is made about how long it takes.

## Upgrading to 4.3

DENIS makes the usual backup first and migrates the database forward when it starts; a database that 4.3 has upgraded may
not open with an older program, so to go back, restore the backup the update made. Read these before you update a
production installation:

* **Administrators who are limited to some sites become site administrators.** Before 4.3 an administrator's site
  access changed nothing. From the first start of 4.3, an administrator with *read only* or *no access* on a site is a
  **site administrator**: it manages only the sites it may change, and it no longer sees *Users*, *Audit log* or the
  settings of the whole installation. This happens automatically. The *Users* page marks such accounts *own sites only*,
  and Health names them for 30 days. At least one administrator of the whole installation always remains: if every enabled
  administrator would have become a site administrator, the oldest one keeps the whole installation (its limits are removed
  and the audit log says so). If you are ever left without one (a restored backup, a database edit), Health warns, and on
  the server `denis user sites-clear <name>` removes the site limits of one account
  ([details](tour.md#users-administrators), [command](deployment.md#users-and-roles)). Check the *Users* page after the
  update.
* **Reading the clients of a controller is on for new connectors only.** A new UniFi or Meraki connector reads the
  clients its controller sees (read only) and shows them on the map. A UniFi connector made before 4.3 reads nothing until
  an administrator ticks *Read the clients this controller sees* in the connector's settings
  ([UniFi](nac/unifi.md#client-visibility-read-only-43), [Meraki](nac/meraki.md#client-visibility-read-only-43-experimental)).
* **The list of known-bad domains needs a free abuse.ch key.** ThreatFox now also lists malware domains, and abuse.ch asks
  for an Auth-Key for those downloads. Make one in your abuse.ch account and paste it under *Settings → Data → Threat list
  sources*; it is stored encrypted and never shown again. Without a key ThreatFox is not fetched (the lists you already
  have stay) and the box says so. The other lists need no key.
* **Contact with a Tor exit relay is now its own alert**, `anonymizer_contact` (medium), no longer a `threat_list_match`.
  An exception you made for the old alert does not cover the new one.
* **API tokens keep what they had.** A token made before 4.3 keeps every area its role allows. Narrow it under *Users →
  API tokens* if you want to; new tokens are limited to the areas you tick and expire after 90 days unless you choose
  otherwise ([API](api.md#api-tokens-for-scripts-and-integrations)).
* **The Network menu changed.** *Topology*, *Switches* and the connectors are now *Network → Map*, *Equipment*, *Response*
  and *Setup*; the old addresses still open the right page. *Settings → Network* is *Settings → Capture*, and *Settings →
  Enforcement* is *Settings → Response policy*.
* **CSV import checks site access.** Each row of an import is checked against the sites the importing account may change.
* **New detections learn first.** Several of the 40 new detections learn what is normal for a day before they alert, and a
  few need something besides the rule (traffic analysis, passive DNS, a mirror port, a schedule): see
  [the rules added in 4.3](detection-rules.md#the-rules-added-in-43-at-a-glance).

## Known limits in 4.3.0

What 4.3.0 did not do, or had not proven. Later versions changed several of these (the Cisco Catalyst 9800 connector and
declared address spaces came with 4.4, for example); the page of each feature says what holds now.

* **Not in 4.3.0:** Cisco Catalyst 9800 and other wireless controllers (only UniFi and Meraki are read); address spaces
  and VRF (the same address in two routing domains: *Separate networks* covers capture interfaces only, and a hardware
  address seen in two networks is marked, not split); the layer-2 card in a device's panel.
* **Meraki is read only and tested only against a simulator.** Its client reading is marked *Experimental*. Of UniFi, the
  client's hardware address and its wired or wireless flag were checked on a real controller; the access point, SSID,
  VLAN, signal, switch and port fields were not.
* **Generic SNMP control is Experimental.** Any managed switch can be read with standard SNMP; switching a port off and
  moving it to the quarantine VLAN on a switch that is not a Cisco Catalyst are off by default, need a write test first,
  and have been tried only against simulated switches. No switch model is validated.
* **Enforcement validation is unchanged:** what was tried on real equipment is on the
  [validation page](nac/validation.md); every other connector is Experimental.
* **PostgreSQL:** the PostgreSQL code of 4.3 (the new tables and settings on a shared database) is compiled and reviewed,
  not yet run against a production database. Try 4.3.0 on a test pair before a production one
  ([High availability](high-availability.md)).
* **What DENIS cannot see** does not receive the capture counters of remote sites in this version; it says *not measured*
  for them ([details](visibility.md#remote-sites)).
* **Site administrators** do not add or edit equipment in the console, and cannot change the settings of the whole
  installation.
* **Detections:** the port list of the remote-access tools was not checked against the vendors' documentation; the
  off-hours industrial rule does nothing until a schedule is set; S7comm-plus uploads (TIA Portal) are not seen.

## Requirements and limits

* The program must be in a folder the DENIS user can write to. `install.sh` sets this up for you: the program lives
  at `/usr/local/lib/denis/denis` (owned by the `denis` user, with a convenience symlink at `/usr/local/bin/denis`),
  and the systemd unit's `ReadWritePaths` allows writes there and nowhere else. That is what makes the one-click
  update above possible under `ProtectSystem=strict`. An installation from before this layout existed (the program
  straight at `/usr/local/bin/denis`, owned by root) cannot update itself yet: the console says so and links the
  release for a manual update — run `sudo bash install.sh` **once** to move it into the new layout (see
  [Deployment](deployment.md#installing-on-a-linux-server-a-permanent-service)); every update after that is one click.
* A PostgreSQL installation (the `denis-pg-*` build of a release, for high availability, from 4.2.1) updates itself to the `denis-pg-*` file of the new release, verified with the same signed list, and never to the standard build: the file name carries the flavour. `denis --version` shows `(postgresql)` for it. A standard installation never picks the PostgreSQL file. A PostgreSQL program you built yourself from 4.2.1 source on another platform than static Linux has no release file and is not offered updates (the console says so and points to `install.sh --postgres`). **A PostgreSQL installation built by hand from 4.2.0 or earlier must not use the console Update button:** that older program does not know the flavour, would take the standard build of the new release and then refuse `--database-url` until the start-up guard rolls it back. Switch once with `sudo bash install.sh --postgres`; every later update can be the one-click kind. The PostgreSQL build backs the database up with `pg_dump` before it updates: without that program (the PostgreSQL client of your server's version) the console says so and does not offer the update.
* A build without a release key (a build you compiled yourself before setting one) can *see* new versions but not
  install them.
* Agents on remote sites are separate programs. They are updated from the master, in the mode you choose (until you
  choose, they follow the master's automatic security updates), or by hand
  ([Updating remote agents](#updating-remote-agents)). The master shows each agent's version under **Sites**.
* Updates come from `https://github.com/<owner>/<repo>/releases`. Only if GitHub cannot be reached, DENIS tries
  `https://usedenis.com` instead ([below](#if-github-cannot-be-reached)); nowhere else.

## Pre-release versions (for testers)

DENIS is published in two kinds of release. A **stable** release is what everyone gets. Before a version becomes
stable it is published as a **pre-release** (a *release candidate*, tagged like `v4.1.0-rc.1`, or a *beta*): the same
code that will become stable if it behaves, for people who want to try it first. **By default your installation only
ever offers stable releases**, and nothing below changes that.

Testers can opt in: **Settings → System → Updates → Include pre-release versions (beta/release candidates)**
(administrators only, off by default, one setting for the whole installation; the console records who changed it and
when, in the audit log as `update.channel`). It applies at the next check (or press **Check for updates now**).
While it is on, or while a pre-release is installed, the box shows **Beta channel**, and a pre-release in the update
window is marked **pre-release** next to its version, with its release notes from GitHub and a warning.

**Who should enable it:** people who test DENIS and are prepared to report what they find (see the
[community testing guide](community-testing.md)); not a production network you cannot afford to have a problem on.

**The warning, in full:**

* a pre-release is for testing and may contain bugs;
* a database that a pre-release has upgraded opens with an older program from 4.6.0 on **unless the pre-release raised the
  compatibility floor** (the release notes say when it does; [Going back without a restore](#going-back-without-a-restore-from-460));
  with a program before 4.6.0 it does not open;
* the automatic backup that DENIS makes before every update is the way back (below);
* please report problems on GitHub.

**Everything else is identical to a stable update:** the same release key signs it, the same checks run (signature,
checksum, the new program is asked for its version, a verified database backup, automatic rollback if it does not
start), and snooze, skip and schedule work per version. When a newer version comes out before the planned time, the plan is
cancelled and a notice says so; an attempt that failed because a network action was running or the download did not
answer is made again ten minutes later, three attempts in all (4.10.1).

**How the newest version is chosen.** With the setting off, DENIS asks GitHub for the *latest* release, exactly as
before, and a pre-release is never offered. With it on, DENIS reads the list of releases, ignores drafts, and offers
the newest one by version order: `4.1.0` is newer than `4.1.0-rc.2`, which is newer than `4.1.0-rc.1` (and `rc.10`
is newer than `rc.2`). A version only counts when its signed checksum list has been published. A downgrade is never
offered.

**When the final stable version arrives.** If you run `4.1.0-rc.2` and `4.1.0` is released, `4.1.0` is offered as a
normal update, **whether or not the setting is on**: a stable release is always newer than its own candidates. Install
it and you are back on the stable channel. After that, with the setting off, no further pre-releases are offered.

**Going back to stable without a newer stable release.** Switch the setting off (an offered pre-release is withdrawn at
once and an install scheduled for it is cancelled). A program that is already installed stays until you replace it:
stop DENIS, restore the automatic backup from the `backups` folder (`denis-before-<version>-<time>.db`, made just
before the pre-release was installed; see [Operations](operations.md#backup-and-restore)), put the previous program
back (the update kept it as `denis.previous`, or reinstall the stable release with `install.sh`), and start DENIS.
Data collected while the pre-release ran is not in that backup.

**Command line:** `denis run --update-channel prerelease` (or `DENIS_UPDATE_CHANNEL=prerelease`; the default is
`stable`) turns the setting on at start-up for a new installation. Once an administrator has saved the setting in the
console, **the saved choice wins**, like the other settings that are kept in the database.

**Agents.** The channel does not apply to agents on its own: an agent is brought to the version of its master, never
past it, so a master on a pre-release brings its agents to that pre-release only when you ask (or when the automatic mode
is on). See [Updating remote agents](#updating-remote-agents).

## If GitHub cannot be reached

Some networks block GitHub, and a shared address can be rate limited by it. If the normal version check or the
download fails, DENIS tries a second host, `https://usedenis.com`. It is used **only when GitHub fails**, for the
version check and for the download alike, and never while GitHub answers.

The second host is held to exactly the same rules as GitHub:

* **The release key decides.** The host publishes a list of what it holds (`latest.json`) signed with the same
  release key, and the same signed `SHA256SUMS` for each version. DENIS verifies both with the key built into the
  program. A file that does not verify, or whose checksum is not the signed one, is refused; a host that is
  compromised cannot push code any more than a compromised GitHub account can.
* **Only newer versions**, **HTTPS only**, a size limit on everything, and **no redirects**: an answer that redirects
  to another host is refused, not followed.
* **The outbound rules of a customer are respected.** On an MSP installation the connection is made under the
  tenant's own outbound policy (`egress.allow`, see [Multi-tenancy](multi-tenancy.md)), like any other connection DENIS
  makes on a customer's behalf.

If the host's newest version is older than the one GitHub has offered, DENIS does not install it: the console shows
"usedenis.com is behind GitHub", so a stale mirror is noticed instead of silently doing nothing. (The host is asked for
its version only after GitHub failed, so this is shown when GitHub answered once and failed afterwards, for example
at the download.)

**The setting:** *Settings → System → Updates → If GitHub is unreachable, try usedenis.com*, administrators only,
**on by default**, one setting for the whole installation (audited as `update.mirror`). Upgrading to 4.1 shows a
one-time notice about it; reading the notice or making the choice dismisses it. `--update-mirror ""` (or
`DENIS_UPDATE_MIRROR=`) removes the fallback entirely; `--no-update-check` still means nothing is contacted.

When the fallback answered, the console says so ("GitHub could not be reached, so usedenis.com answered") and the
update window shows where the version came from.

## Updating remote agents

An agent is a separate program on another network, with its own copy of the release key. It **never changes itself
unless the master's administrator allows it**, and it verifies every release itself, whatever the master says. The
master's answer to the agent's report is the only place a command is read from: the same connection the agent already
uses, to the master address it was started with, with the CA and token it already has. Nothing is opened on the agent.

**Settings → System → Updates for remote agents** (administrators; one choice per customer on an MSP installation):

| Mode | What happens |
|---|---|
| **Manually** | Under **Sites** an agent that is older than the master shows **outdated**, its last update result and, for an administrator, an **Update** button (and **Update all outdated** above the table). The master remembers the request and answers the agent's next report (within about a minute) with "update to version X". |
| **Automatically** | The master gives the same command to every agent that is older than the master, with no click. Switch back to *Manually* to stop. A failed attempt is left alone for a day before it is tried again. |
| **Security updates only** (4.2) | The same command, but only to an agent in the master's own version line (an agent on 4.2.1 when the master runs 4.2.3; not one on 4.1.x), and only while the master runs a stable release. A failed attempt waits a day, as above. |

**Until you save a mode,** the installation's own agents follow the master's [automatic security
updates](#automatic-security-updates): *Security updates only* while those are on, *Manually* while they are off (so an
installation that existed before 4.2 and has not switched them on behaves exactly as before). Once you save a mode it
stays as saved, and the console says which mode is inherited while none is saved. This holds for a customer's console
on an MSP installation too: its agents follow the installation's choice until the customer's administrator saves a
mode of their own, which always wins. The command
an agent receives is the same in every mode, so agents of 4.1 understand it.

Agents are always brought to **the version of the master**, never past it: update the master first, then its agents.
Since 4.10.1 this also holds when GitHub cannot be reached and the agent uses usedenis.com: if that host does not offer
exactly the version, nothing is installed and the attempt is shown as failed. A planned installation is held to its
version in the same way.

**Where the agent gets the new version** (same page):

| Source | What happens |
|---|---|
| **From the internet** (default) | The agent downloads the signed release itself: from GitHub, and, if the fallback setting above is on, from usedenis.com when GitHub cannot be reached. |
| **From this master** | For sites without internet access. The master downloads the release itself, verifies it exactly as for its own update, keeps it, and hands it only to the agents you asked to update, authenticated by their own token, over the same connection. Nothing is served to an agent that was not asked, to an agent of another customer, or for another platform than the one the agent reported. The agent checks the signature again before installing. Each agent may fetch a few builds per hour, and the master keeps only its own version per customer (at most 1.5 GB). |

**What the agent does**, with the same code as the master's update: it downloads the files, checks the signature on
`SHA256SUMS` against the release key built into the agent, checks the program's SHA-256 against that list, asks the new
program for its version, keeps a copy of the old program and of its own database, switches, restarts in place, and puts
the old version back by itself if the new one does not start. It **refuses**:

* any version that is not strictly newer than its own (a command can never downgrade);
* anything whose signature or checksum does not verify, or that is built for another platform;
* everything, if it was started with `--no-self-update` (the site's own switch, also `DENIS_AGENT_NO_SELF_UPDATE=1`).

If an update fails, the agent keeps running its old version and reports the error; the master shows it under **Sites**
and does not push the same version again. If the agent was stopped or restarted while it was still downloading or
checking the new version (before its program was replaced), it says so after the start ("did not finish ... nothing
was changed"), and the update can be asked for again (since 4.6.1; before, this read as "installed but still running
the old version").

**Manual update needed.** Where an agent cannot replace its own program, it says so instead of trying, and the console
shows **Manual update needed** with the reason:

* the program's folder is not writable by the agent's user, for example a systemd unit with `ProtectSystem=strict`
  and no `ReadWritePaths=` entry for that folder (the layout `install.sh` sets up for the master allows it; an agent
  installed some other way may not);
* the program carries file capabilities (`setcap`), which an updated file would lose (use systemd's
  `AmbientCapabilities` instead);
* no signed release is published for the platform (Windows, for example) or the build has no release key.

A request made before the agent said so is withdrawn with its next report, whatever the source of the build, so the
agent is not shown as **requested** for ever (since 4.6.1; a request for the download from the internet used to stay
until somebody pressed Cancel).

An agent older than 4.1 does not report this state and cannot take a command: the master shows "older than 4.1" and
you update it by hand once; every later update can be done from the console.

## Privacy and switching it off

Checking sends one anonymous HTTPS request to `api.github.com` every six hours (the release list instead of the latest release when pre-releases are on); GitHub sees your address, nothing
about your network or data. **Only if GitHub cannot be reached** the same check, or the download, goes to
`usedenis.com`, which then sees your address likewise and nothing else. An agent that is told to update contacts the
same hosts once for that update (or only its own master, when the source is the master). To never contact GitHub or the
fallback host (air-gapped, or you prefer to update by hand; nothing is then installed automatically either):

```bash
denis run --no-update-check      # or DENIS_NO_UPDATE_CHECK=1
```

## By hand

Download `denis-<platform>` and `SHA256SUMS` from the release, compare `sha256sum`, take a backup
(`denis backup FILE`), stop DENIS, replace the binary, start it. See [Operations](operations.md#upgrading).

## Details from the console

Explanations that used to be printed on the console screens. The console shows a short version behind the small (i) button after the label it explains; "More in the docs" in it leads here.

* Agents on other networks are separate programs. Until you choose a mode here they follow this master's automatic security updates: on, an agent in this master's version line is brought to its version; off, nothing happens to them until you press Update for an agent under Sites. An agent is always brought to the version of this master, never past it, and it checks the signature of every release itself before installing anything.
