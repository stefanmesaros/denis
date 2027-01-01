# Operations: backup, demo data, monitoring, upgrades

## Backup and restore

**In the console** (*Settings → Data → Backups*, administrators): DENIS backs its own database up **every day** and keeps the
newest 7 (change or switch off the schedule in the card *Backup schedule* below it, keep up to 60). *Back up now* makes one by hand; each backup can be
**downloaded** or deleted. They are written to the `backups` folder beside the database (`/var/lib/denis/backups/`
for the installer's layout), named `denis-auto-…`, `denis-manual-…`; the copies made before an update
(`denis-before-…`) are listed too, but the updater looks after those. Only scheduled backups are ever removed
automatically. DENIS refuses to make a backup when the disk could not hold it, and the Health page warns when the
newest backup is too old. A backup on the same disk does not survive the disk: fetch some copies elsewhere, or let DENIS write its backups to
another disk of the computer ([below](#backups-on-another-disk-4100-experimental)). A backup is written under a temporary name
of its own (`….partial`) and gets its real name only once it is complete and the integration secrets are taken out; two
backups started in the same second (two clicks, or a click and the schedule) each get their own file (the second one
named `…-2.db`), and a backup never replaces a file that is already there. If the folder cannot be written to disk right
after a backup was named, the backup is kept and marked as not confirmed on disk: for a backup made with **Back up now**
the console says that it may be missing after a power loss (check the list after the next start); a scheduled backup
only writes a warning to the log (no message in the console, no Health line). If it fails
part-way (the disk fills up, say) the unfinished file is removed, and one left by a crash or a power loss is never
listed, never counted as the last scheduled backup, never uploaded to an MSP, and is removed by the backup job at its
next start (with the journal file SQLite may leave beside it). The list never offers a partial copy for restore. A database file that is damaged at start is reported with its path.

**Who can read the copies (4.10.0).** On Linux and macOS every copy DENIS makes of a database in the `backups` folder is
created readable and writable by the DENIS user only (mode `0600`), and so are the copies a tenant import and the
automatic rollback of an update put in place. The `backups` folder and the folders in it are made
with mode `0700`, and each start sets an existing `backups` folder, `backups/tenants` and the folders in it, and the
`backups` folder of each tenant back to `0700`. A folder it cannot change (a link to another place, another owner, a file
system without modes) is named in the log and the start goes on. A job of another user that fetches backups needs to run
as the DENIS user or as root.

**Encrypted backups (4.11.0).** Under *Settings → Data → Backup schedule* an administrator can set a passphrase (at least
12 characters, with the administrator's own password). It is off until then. With it:

* Every new scheduled or manual backup is encrypted (AES-256-GCM) and named `denis-….denisbk`. DENIS reads the finished
  file back before it counts as a backup. Older plain backups stay as they are; delete them when you no longer need them.
* **This installation opens its own backups without the passphrase**: the key is kept sealed with `secrets.key` in the database.
  **Any other computer needs the passphrase.** DENIS does not store it, and nobody can recover it: write it down and keep
  it away from the backups. A new passphrase counts for new backups; older ones keep the passphrase they were made with.
* **Restore:** `denis restore denis-….denisbk` as below. It asks for the passphrase when the key is not on this
  computer. With this installation's `secrets.key` in place, encrypting goes on afterwards by itself, with the passphrase that
  counted here before the restore; the passphrase of an older file only opens that file. Restoring a plain backup from
  before the encryption does not switch it off.
* **When the key is missing** (the plain copy of a database was put in place by hand, for example), DENIS makes **no
  backup** and says so on the Health page (`backup_key_missing`) until you set a passphrase again or switch the
  encryption off. It never falls back to a plain backup.
* **The copy sent to an MSP** (`--backup-upstream`) leaves encrypted too: the MSP can keep it and give it back, and
  cannot read it. The MSP needs DENIS 4.11.0 or newer; an older one refuses the file and DENIS sends nothing plain instead.
* **Not encrypted:** the copies DENIS makes before an update (`denis-before-…`, the way back must work without a
  person), and `denis backup` on the command line.
* **Going back to 4.10** ends the encryption: that version makes plain backups, and sends plain ones to an MSP. Switch the
  schedule and the upload off before, if that matters. DENIS before 4.11.0 neither lists nor restores a `.denisbk` file. `denis backup-decrypt FILE.denisbk OUT.db` writes a
  plain copy; treat it like the database.
* An encrypted backup needs room for one more copy of the database while it is made.

**Connection lines are not part of a backup (4.9.0).** Every backup, scheduled or by hand, leaves out the rows of the
[connection lines](#connection-lines) (`connection_lines`) and the record of lost ones (`connection_line_loss`); the
tables themselves are in it. A restored database therefore has empty connection lines and starts recording them again
from that point; every other row (devices, alerts, relations, names, settings) is in the backup as before, and the
notice of a restored database says so. On SQLite the copy is built table by table from one snapshot of the database
(the way SQLite's own `VACUUM` works), and the rows of the two tables are never read or written, so the file holds none
of them and the lines take no room while the backup is made; on PostgreSQL `pg_dump` is run with
`--exclude-table-data` for the two tables. A backup needs twice the size of the database **without** its connection
lines free on the backup's disk (the copy, and its compaction once the secrets are taken out); lines at their space
limit do not make a backup refused.

**A backup while DENIS keeps recording (SQLite, since 4.5.4).** The copy is read on a database connection of its own,
so capture, detection and the console keep writing while it runs; before 4.5.4 every write waited for the whole copy
(measured at 374 MiB: the longest write 2.7 to 8.5 s). What it costs instead: the database's write-ahead log (the
`denis.db-wal` file beside it) cannot be folded back into the database until the copy has ended, so it grows by what
is written meanwhile and needs that room on the disk; the writes after the copy fold it back in, and the file is
cut back to 32 MiB. The Health page
names a copy that took 10 minutes or more or left a log of 1 GiB or more, and a log that is 1 GiB or more right now.
A scheduled backup that fails (the disk fills up during the copy, say) removes nothing: the older backups are pruned
only after a new one is complete, so the last good backup stays however often the attempt fails.

From the command line:

```bash
sudo -u denis denis backup /safe/place/denis-2026-09-21.db --db /var/lib/denis/denis.db   # a verified copy, made while DENIS keeps running
```

* The copy is consistent (a snapshot), is **integrity-checked** before the command reports success, and is readable
  by its owner only. It contains password hashes and notification secrets: store it like a secret. Since 4.9.0 it
  carries the control store too when `control.db` is in the folder of `--db` (see below).
* The command refuses to overwrite an existing file.
* On a server set up by the installer it runs as the user `denis`, so that user must be allowed to write to the folder.
* Schedule it, for example a nightly cron job of the user `denis` (`sudo crontab -u denis -e`) or a systemd timer:

```bash
0 2 * * *  /usr/local/bin/denis backup /backups/denis-$(date +\%F).db --db /var/lib/denis/denis.db && find /backups -name 'denis-*.db' -mtime +14 -delete
```

**With several tenants** ([Multi-tenancy](multi-tenancy.md)): the console backup, `denis backup` and the update
backup each cover one database. The automatic backup before an update (and its automatic rollback) covers **every**
tenant database under `tenants/` as well, kept in `backups/tenants/<id>/`. To back up one tenant by hand use
`denis tenant export <id> --to <file>`. A tenant's database is stamped with its tenant id: restoring one tenant's file
into another tenant's slot is refused at start-up (that tenant answers 503 and the log says why), and importing a file
as a tenant re-stamps it. Secrets sealed under another installation's key are dropped on import and entered again.

**The control store is part of a backup (4.9.0).** `control.db` in the data directory holds the MSP operators and their
second factors, the MSP's remote customers and its link signing key, the tenants and their host names, and the MSP
settings ([Multi-tenancy](multi-tenancy.md)). Up to 4.8 no backup held it: after a lost disk every customer had to pair
again and every operator was made again. Every backup of the installation's own database on SQLite that stays on this
machine (scheduled, *Back up now*, and `denis backup`) now carries one snapshot of it, inside the backup file (so a
download is still one file):

* It is taken the way the database copy is taken (`VACUUM INTO`, one consistent snapshot while DENIS keeps running, never
  a copy of the live file) and checked (`integrity_check`), with a SHA-256 that a restore checks.
* The same rules as the database's own copy, never weaker: the operators' authenticator apps and the link signing key
  stay **sealed with this installation's `secrets.key`**, which is in no backup (exactly as the authenticator apps of the
  database's accounts); operator sign-in sessions and the one-time portal handoff codes are left out, and the copy is
  compacted so the removed rows are not left in free pages. Operator password hashes are in it, as the users' are in the
  database part: store a backup like a secret.
* **Only a person with an account of this console can download such a backup** (4.10.1): an MSP technician who works in the
  installation's own console is refused (`msp_admin_person_only`), because the other technicians' password hashes are in it.
  On PostgreSQL the same holds for the copies made before an update.
* **The copy sent to an MSP with `--backup-upstream` never contains it.** Before the newest backup is pushed, DENIS
  takes a copy of it without the control part and compacts that copy (`secure_delete`, `VACUUM`), so no operator, no
  password hash, no sealed value and no customer link is in the bytes that leave, not even in a free page; the local
  backup keeps its part. A restore of the MSP's copy brings back the database only and leaves `control.db` as it is:
  restore the operators and customer links from your own local backup.
* A tenant's backup, a tenant export (`denis tenant export`) and the support bundle never contain it; a backup of an
  installation imported as a tenant (`denis tenant import`) loses its control part on the way in. The copy taken
  before an update (`denis-before-…`) does not contain it either: it is the rollback copy of one database file, and an
  automatic rollback never puts back `control.db` (an older DENIS opens a newer `control.db`).
* A backup needs room for it too: twice the database without its connection lines **plus twice** the control store.
* **A control store that cannot be taken does not stop the backup of the database.** When the snapshot fails
  (`control.db` damaged, unreadable, busy for more than 10 seconds, or larger than the 256 MiB a restore reads), the
  backup is made without the control part, and this is never silent: the backup file records it (with the reason), the
  answer of *Back up now* carries `control_part: "missing"`, `denis backup` says so, the audit log has
  `backup.control_part_missing` with the backup's name and the reason, and Health shows the warning
  `backup_without_control_part` until a backup carries the control store again. A restore of such a backup restores the
  database, leaves `control.db` as it is and says why the part is missing.
* **PostgreSQL:** the control data is the schema `denis_control` in the database itself, so nothing is added to a
  backup file. The copy taken before an update dumps `denis_control` with everything else; the console backup (and so
  the copy sent with `--backup-upstream`) dumps only the store's own schema, so **`denis_control` is not in it**: on
  PostgreSQL the control data is kept by the dump before an update and by the database's own backup (for example the
  managed service's). Since 4.10.1 the console backup of a PostgreSQL installation is not sent to an MSP at all, see
  [Deployment](deployment.md#msp-keeping-a-copy-of-a-customers-backups). This is documented, not changed in 4.9.0, and the backup of `denis_control` on PostgreSQL has not
  been run on a real PostgreSQL server.

**Restore with `denis restore` (4.9.0)**, DENIS stopped. Run it as the user the service runs as: for the packaged
install (the service runs as `denis`):

```bash
sudo systemctl stop denis
sudo -u denis denis restore /var/lib/denis/backups/denis-manual-20261216T020000Z.db --db /var/lib/denis/denis.db
```

(Alpine with OpenRC: `rc-service denis stop`, then `su -s /bin/sh denis -c 'denis restore … --db /var/lib/denis/denis.db'`.)
The backup file must be readable by that user (copy one from elsewhere into `/var/lib/denis/backups/` and
`chown denis:` it).

* **The user.** Run by root (or another user) on data that belongs to the service user, the restore is refused before
  anything is touched (`restore_wrong_user`), with the command to run instead: the files it would put in place would
  belong to root, readable by root only, and the service could not open them. A refusal `run_lock_invalid` (a lock file
  of another user, or one others may read) usually has the same cause: run the command as the service user, do not
  remove the lock file.
* **The data directory.** The restore uses the same data directory as `denis run`: `--data-dir`, else `DENIS_DATA_DIR`,
  else the folder of the database. If the service gets its data directory from `/etc/denis/env` (`DENIS_DATA_DIR`) or
  from its command line, give the same folder with `--data-dir` (that file is not read by a shell). When the folder is
  only taken from the database's folder and holds neither `control.db` nor `secrets.key` beside an existing database,
  it is not the folder the service uses, and the restore stops (`restore_data_dir_unsure`): name it with `--data-dir`.
* **PostgreSQL.** With `DENIS_DATABASE_URL` set the restore is refused (`restore_postgres`): a PostgreSQL installation
  is restored with `pg_restore --clean` (as in [Updates](updates.md)), and a SQLite `control.db` written into its data folder
  would stop the next start. Without that variable the command cannot tell a PostgreSQL installation's data folder:
  do not run it there.
* Refused while a DENIS runs on this data (`already_running`). It holds the run lock until it is done, so none starts
  meanwhile.
* Everything is checked **before anything is replaced**: a SQLite file (`backup_unreadable`), no view, trigger, virtual
  table or computed column that is not DENIS's own (`backup_schema_unknown`, since 4.10.1), `integrity_check`
  (`backup_damaged`), a DENIS database (`backup_not_denis`) of a schema this version knows (`backup_too_new`), the
  installation's own database and not a tenant's (`backup_of_a_tenant`: import that with `denis tenant import`); and the
  control part: its checksum, `integrity_check`, the tables of a control store (`control_part_damaged`) and a format and
  schema this version knows (`control_part_too_new`). A refusal changes nothing.
* The backup file must not be one of the files the restore replaces or writes (the database, `control.db`, their
  `-wal` and `-shm`, `restore.journal`, `restore.staging`, or a staged or kept file of a restore that stopped half
  way): such a restore is refused before anything is touched (`restore_input_collides`); copy the backup to another
  name first.
* Both files are first written beside their targets under names of this restore only
  (`denis.db.restoring-<time>-<process>`, `control.db.restoring-<time>-<process>`; a file you named
  `denis.db.restoring` is never touched), listed in `restore.staging` in the data directory before each is made. A
  restore stopped before its journal leaves them; the next restore removes exactly the files that list names (a list
  that cannot be read is removed and its files are left, said in the log). Only then the files
  in place (with their `-wal` and `-shm`) are renamed to `denis.db.before-restore-<time>` and
  `control.db.before-restore-<time>`, **kept**, and the restored ones renamed into place. Delete the kept files once the
  restored DENIS works; until then the restore can be reversed by renaming them back (DENIS stopped).
* An error during the renames puts every file back at once. If the restore is stopped half way (a power cut, a kill),
  the file `restore.journal` stays in the data directory and `denis run` refuses to start (`restore_unfinished`):
  `denis restore --undo` puts back every file that was there, or running `denis restore` again undoes the stopped one
  first and then restores. The journal names every file by its full path, so `--undo` works from any folder. If the
  database is at neither its own name nor the name it was kept under, `--undo` changes nothing, keeps the journal and
  is refused (`restore_undo_files_missing`), also when the `-wal` file that belonged to a database already set aside is
  gone (its last changes may be only there): put the `*.before-restore-*` files back by hand (each over the name before
  `.before-restore`), then delete `restore.journal`.
* If everything was put in place but `restore.journal` could not be deleted afterwards, the answer says the restore is
  complete (`restore_journal_left`): delete `restore.journal` by hand. Do **not** run `--undo` then: it would put the old
  files back.
* **A backup without a control part** (made before 4.9.0, or `denis-before-…`) restores the database only and leaves the
  current `control.db` as it is; the command says so.
* **What the control part brings back, and what it takes away (a one-way point once the kept files are deleted).** The
  operators, their memberships and second factors, the remote customers, the link signing keys, the tenants and their host
  names, and the MSP settings are those of the backup. Operators deleted since come back (review them, as the users of
  the database part); operators, customers and tenants added since are gone. A customer paired after the backup must pair
  again; after a key rotation since the backup, customers that already follow the newer key must pair again. Nobody is
  signed in. The command lists tenants the restored store names whose database is not in `tenants/`: the next start
  of DENIS makes a **new, empty** database for each (its data is not there), so put the tenant's file back as
  `tenants/<id>.db` before you start DENIS, or remove the tenant (`denis tenant delete <id>`). It also lists tenant
  databases in `tenants/` that the restored store does not name: they are left as they are; to bring one back, move it
  out of `tenants/` first, then `denis tenant import <id> <file>` (the import refuses a file that is already at its own
  destination).
* **Onto another installation's key** (a new machine without the old `secrets.key`): sealed values are kept, never
  removed, and never opened in clear. An operator whose authenticator app does not open cannot sign in with a code (the
  second step is never skipped) until `denis operator reset-factors <name>`, then they enrol again; passkeys still work.
  A link signing key that does not open signs nothing: put the old `secrets.key` back, or run
  `denis msp key rotate --revoke-old` and pair every customer again. The command, the log and the audit entry
  `control.secrets.reentry_required` (in the restored database) name the operators and count the keys; every restore
  writes the audit entry `backup.restore`. Without any `secrets.key` in the data directory the command says that it
  cannot tell whether the sealed values open; put the installation's key back **before** starting: a start without
  `secrets.key` makes a new key when the database holds no sealed value, and the restored control store's sealed values
  then do not open (operators need `denis operator reset-factors`, link keys sign nothing).
* The kept `*.before-restore-<time>` files hold everything the database and the control store held, sign-in sessions
  included, and DENIS does not list or count them anywhere: delete them once the restored DENIS works.

**Restore by copying the file** (the database only, as before 4.9.0): stop DENIS (never copy over the database of a running DENIS), delete `denis.db-wal` and `denis.db-shm`
beside the database if they are there (they belong to the database being replaced, and SQLite would apply them to the
restored file), copy the backup over the database file (`denis.db`), start DENIS. This leaves `control.db` as it is:
the control part in the copied file is not used (`denis restore` uses it). A restore brings back the accounts
and tokens as they were when the backup was taken: check the users afterwards. API tokens, agent tokens and invitations that
were revoked after the copy was taken are revoked again at the start (see the revocation journal below).

**Blocks of the old Block request in a restored copy (4.9.0).** A backup taken by 4.6 or earlier can hold blocks made
through a connector's own Block request that are still in force. At the start after the restore DENIS turns UniFi client
blocks into ordinary actions and marks every other such record *needs attention*; Health names each one (record number,
what it blocks, connector). DENIS no longer releases these itself: release the block on the device by hand, then close the
record under *Network* → *Response* → *Currently blocked by DENIS* with *Resolved by hand* (a reason, your password and the
tick). See [Actions with no end time](enforcement.md#actions-with-no-end-time-470).

What a restore cannot bring back, and what DENIS notices (4.5):

* **No sessions.** A backup holds no sign-in sessions (they are left out of the copy), so nobody is signed in by a
  restored file.
* **An older copy is recognised.** DENIS keeps a generation number in the database and in the file `db-generation` of
  the data directory, and moves it on at each start and each time a credential is taken away (an API or agent token
  revoked, a user disabled, demoted or deleted, a password reset or changed, a passkey or authenticator app removed).
  When a start finds the database behind the data directory (an older copy was put back), every session ends, so does every link to a shared report (4.10.1: one that was ended since
  the copy would work again; make the ones you need anew), the log
  says so with an error, the audit log has `store.restore_detected`, and the setting `store.restored_from_older_copy`
  records when; the Health page shows it for 30 days. Review then what the copy brought back: deleted users and removed passkeys or authenticator apps are back, used recovery codes work again. Revoke or
  remove them once more. A restore onto a fresh data directory (no `db-generation` file) is not recognised. A
  PostgreSQL dump made by DENIS leaves the sessions out too (the table is there, empty).
* **Revoked tokens and invitations stay revoked (4.5.2).** Every revocation of an API token, an agent token (also the one
  taken away by a rotation or a retried enrolment) or an invitation (revoked, claimed, all its uses taken) is also appended to
  `revoked.journal` in the data directory, **outside the database and so outside every backup**. It holds one line per
  revocation: the kind, the SHA-256 that the token table already keeps (or of the invitation id), the time and a closing
  `ok`; never a token. A line is read only when it is complete (all fields, the `ok`, the newline): a line cut off by a
  crash or a full disk is ignored. The line is written **before** the revocation is committed in the database, so a crash
  can leave a line without a revocation (harmless) but not a revocation without its line; if the journal cannot be written
  the revocation still goes through and the Health page says so.
  The file is private (mode 600), only appended to, and kept to the newest 10,000 revocations. Appending and the rewrite
  take a lock file (`revoked.journal.lock`) beside it, so the console and a command-line tool can run at once. At every
  start DENIS opens it only if it is a regular file of the DENIS user (or root) that nobody else can read or write (never
  through a link), reads it and revokes again whatever the database has open; the log says so with an error and the audit
  log has `tokens.revocations_reapplied` with the counts. A token that the database refused to revoke again is **refused**
  until a later start manages it, and Health and the audit log (`tokens.revocation_replay_incomplete`) say so; a journal that
  cannot be read or is invalid is shown in Health and the audit log the same way (the credentials it would have named are not
  known then: review the tokens). `denis serve` and `denis demo`, which open a copy for viewing, replay the journal too. So a
  token revoked after the backup is revoked again after you restore the backup. What it does **not** cover: a restore onto a
  data directory without the journal (a fresh machine; copy `revoked.journal` along with `secrets.key` if you move the data
  directory), revocations older than the newest 10,000, tokens whose validity was only shortened by a rotation, a multi-use
  enrolment code that was used some but not all of its times, and (in 4.5.2) the line of an invitation that is closed, which
  is written just after the invitation is saved. Deleted users, passkeys, authenticator apps and recovery codes are not in the
  journal either (see above).
  The journal is written by the console and by the command-line tools that revoke something (`denis agent-token`,
  `denis user`, `denis msp ...`; they find the data directory from `--data-dir` or the folder of `--db`; a process that
  does not know it says so once in the log), and it is applied to every tenant's database when that tenant is opened, not
  only to the default one. **On a PostgreSQL pair each node has its own `revoked.journal`**: a revocation made through
  node A is in A's file only, and a database restore followed by a start on B would not know it. Before you restore
  a PostgreSQL dump, merge the two files into both nodes. In a folder holding `a/revoked.journal` and `b/revoked.journal`
  (copies of the two nodes' files), run
  `cat a/revoked.journal b/revoked.journal | sort -k4,4nr | awk '!seen[$2 " " $3]++' | sort -k4,4n > merged`
  (newest time per revocation kept, oldest first), copy `merged` over `revoked.journal` on each node and set mode 600.
  DENIS does not do this by itself: any copy kept in the
  database would be rolled back by the very restore it is meant to survive. A line cut off by a full disk or a crash is
  closed with a newline before the next one is written (and stays ignored), a byte that is not text costs only its own line,
  and a journal that cannot be read is logged as an error at start.
  **What the journal guarantees, and what an operator sees (4.5.3).**
  * *Journal first, on purpose.* The line is written before the revocation commits. If the commit then fails (or the
    process dies between the two), the line stays valid, and the next start revokes that token, although the revocation
    never committed. This is the fail-closed choice: a revocation is never lost to a restore. You can see it: the token
    keeps working until that start, and the start's audit entry `tokens.revocations_reapplied` has
    `restore_detected: false` (it says `true` only when the start also recognised an older database copy). If you re-issued
    a token and the replacement was never delivered, repeat the re-issue after such a start.
  * *A revocation that could not be journaled* (full disk, wrong permissions, or another process holding the lock for
    more than 5 seconds) is still made, because a stolen token must always be revocable. It is never silent: the log has
    an error, the Health page warns until DENIS restarts, the audit entry of the token-revoking console call has
    `journaled: false`, and the answer carries the header `X-Denis-Journal: not-written`. That token is NOT protected
    against a restore until it is revoked once more with a writable journal.
  * *The lock is bounded.* `revoked.journal.lock` is opened without following a link (it must be a regular file of the
    DENIS user, mode 600, one name; anything else is refused with an error, never waited on) and is waited for at most 5
    seconds on every platform (`flock` on Unix, `LockFileEx` on Windows). A stopped or stuck process that holds it delays a
    revocation by those seconds at most; start-up never waits for it, because the replay only reads the journal and a
    line that is in the journal already is not written again.
  * *Repeating the replay is safe.* Starting twice changes nothing the second time: no second audit entry, no second
    journal line.
  * *Compaction* keeps the newest 10,000 distinct revocations **by time** (the later line wins a tie) and writes them oldest
    first, then flushes the folder; a journal merged from two nodes in any order keeps the right lines.
  * *A replay that cannot prove it was complete* is shown, never taken for clean: Health and the audit entry
    `tokens.revocation_replay_incomplete` say so when the journal cannot be read, when a credential could not be revoked
    again (it is refused until it can, per store; the bootstrap token of an invitation included), or when the invitation
    records could not be read completely (`invitations_unverified`). **What to do then:** fix the cause the log names (the
    file's owner and mode, the database), restart DENIS, and check that the warning is gone. While it is not gone, treat
    every token and enrolment/link code as possibly open after a restore: revoke and re-issue the API and agent tokens
    you rely on, and delete the open enrolment and link codes (Sites, Add agent) you do not recognise. If the journal is
    lost for good, there is nothing to replay: review the tokens by hand.
* **The secret key.** `secrets.key` is not in the database backups. When it is missing at start and the database holds
  values sealed with a key (integration credentials, authenticator-app secrets, the data key), DENIS refuses to start
  and says so, instead of making a new key that could open none of them (4.5; before, a new key was made silently).
  Put the installation's `secrets.key` back into the data directory (mode 0600) and start again. A database with nothing
  sealed still gets a new key at its first start, as before. Test a restore once
before you need it: `denis serve --db /backups/denis-2026-09-21.db` opens a backup in a console **without
capturing anything**, so you can check it safely (see below).

## Keeping the data on another disk: `denis storage` (4.10.0, experimental)

DENIS keeps its data in one folder (packaged: `/var/lib/denis`). `denis storage` can move the data to a folder on another
disk of the same computer, and back. **Moving the data is experimental**: nothing moves until an administrator asks for a
move with a typed phrase and a password. It can be done in the console ([below](#storage-in-the-console-settings-data-storage-and-disks)), with the
command line or with the [API](api.md#storage-4100-experimental). It was tested with a stop after every step of
the move, but not yet on real hardware with a second disk.

What moves: `denis.db`, `control.db`, the databases and folders of the tenants, `backups`, GeoIP files and the agent builds.
What stays in the folder it was in (the *system folder*): `secrets.key`, the record of revocations, the certificate, and the
small file `storage.json`, which says where the data is. The key is therefore never on the disk whose values it opens.

```bash
denis storage status                      # where everything is, how the last move ended, which old copies are kept
denis storage move --to /mnt/disk2/denis  # DENIS makes /mnt/disk2/denis/denis-data
denis storage move --to home              # back to the system folder
denis storage backups --to /mnt/disk2/denis  # only the backups, see below
denis storage cancel                      # take back a move that has not begun
denis storage use-old-copy                # the other disk is lost: use the copy the move left
denis storage remove-old-copy             # delete the old copies
```

Run the commands as the user DENIS runs as, with the same `--db` (and `--data-dir`) as the service:
`sudo systemctl stop denis`, then `sudo -u denis denis storage move --to /mnt/disk2/denis --db /var/lib/denis/denis.db`.
If the service gets its data directory from `/etc/denis/env` (`DENIS_DATA_DIR`), give that folder with `--data-dir`: no shell reads
that file. `storage move` and `storage backups` stop when the folder holds no `secrets.key` (`storage_data_dir_unsure`), because then it is
not the folder the service uses. The commands `install.sh --storage` prints have the right folder.

* **Before.** Take a backup, and prepare the disk (next part). Network drives, FAT, exFAT and NTFS, and file systems in
  memory are refused. Without the preparation the packaged systemd service may not write to the disk, and DENIS does not
  start after the move (`storage_read_only`).
  The [automatic restart](host-care.md) can stay on: DENIS tells it at the beginning of its start that it is starting, and it
  waits until DENIS runs (4.10.1).
* **During.** DENIS is stopped and does not watch the network while the data is copied: minutes, depending on its size. Every
  file is compared with its source and every database is checked before the copy is used. The change itself is one write of
  `storage.json`. If the move fails, or the computer loses power, DENIS goes on with the data where it was; `status` and the
  audit log (`storage.moved`, `storage.move_failed`) say how it ended. The other changes are audited too, from the command line and the API: `storage.move_cancelled`,
  `storage.old_copy_removed`, `storage.backup_place_changed`, and `storage.move_requested` for a move asked for through the API. A move that was interrupted is not repeated by itself.
* **After.** The old copy stays under other names (`denis.db.moved-<time>` and so on) until you delete it. It is out of date
  from the first minute. At the old names `denis.db` and `control.db` there is now a short text file. Leave it there: it makes
  a DENIS that does not find `storage.json`, or an older version, stop instead of starting with an empty database.
  A second move waits until all files of the last old copy have their other names (`storage_old_copy_not_aside`). Every start of DENIS tries
  this again and its log says what is in the way. If the old copy was on a disk that is lost for good, make an empty folder at the path it was in
  and run `denis storage remove-old-copy`.
* **The disk is not there.** DENIS does not start (`storage_not_mounted`) and writes nothing to the system disk. Mount the disk
  and start again. If the disk is lost, restore a backup, or run `denis storage use-old-copy`: everything recorded since the
  move is missing in that copy. Blocks and quarantines set after that time are not known to it: check them on the equipment.
  If the data was in the system folder when you use an old copy on another disk, what was there is kept as the new old copy.
* **The disk goes while DENIS runs.** DENIS checks the disk of its data every minute. When it is gone (three checks in a row, 5 seconds apart, or
  no answer), DENIS writes an error with the code `storage_lost` to its log, sends one message to every enabled notification
  channel and stops with an error, so that nothing is written to the system disk in its place. The message is a best effort: it is sent from settings DENIS
  keeps in memory, gets 10 seconds, and is not repeated. It ignores a channel's minimum score, its policy and the maintenance mode. A change of the
  channels counts for it within a minute. From the loss to the end it takes less than two minutes, less than three when the
  disk hangs. A service manager that restarts DENIS gets `storage_not_mounted` until the disk is back.
  There is no audit entry, because the audit log is on that disk. An agent (`denis agent`) stops in the same way without a message of its
  own; its master reports that it went silent.
* **The disk became read-only while DENIS runs.** DENIS goes on, but can save nothing; Health says so (`storage_read_only`).
* **Going back to a version before 4.10.0.** Move the data home first. The older version cannot read `storage.json`; it stops at
  the text file.
* **PostgreSQL.** The database is on its server, so the data cannot be moved away (`storage_database_external`). Data that was
  moved before the change to PostgreSQL can be moved home; give `--database-url` and stop every node that uses the folder.
* **Not moved:** a database that is not in the data folder itself (`storage_database_elsewhere`), the files a restore kept
  (`*.before-restore-*`), and anything DENIS did not make. Links in the data folder are refused (`storage_source_not_plain`).
  After a move from another disk such files are in the folder of the old copy and are deleted with it.

### Storage in the console: Settings, Data, Storage and disks

An administrator of the whole installation, signed in to its main console (not with an API token, not through an MSP, not a
tenant's console), sees the card **Storage and disks** in Settings, Data (address `#settings/storage`; the Settings search
finds it). It shows for the data and for the backups where they are, the disk (file system, free space), the size DENIS uses,
problems, a move that was asked for, how the last move ended, the old copies, the places backups were stored before and the
other disks of the computer. A size or count that DENIS cannot read is shown as *not known*, never as none.

* **Check** (in every dialog) runs the same checks as a change, and changes nothing.
* **Move the data to another disk** and **Move the data back to the system disk** (Experimental) ask for the typed phrase the
  dialog shows and your password (an account with single sign-on or only a passkey needs a sign-in of the last 10 minutes
  instead). DENIS restarts and copies the data; the page waits and says how it ended. **Cancel the move** takes back a move
  that has not begun. **Remove the old copies** deletes them for good.
* **Store backups on another disk** and **Store backups with the data again** take effect at once.
* Prepare the disk first (next part); the card names the installer command when no usable disk is listed.

In Settings, Data, Backups a backup from an earlier place is marked, and the list says when a place cannot be read. The Health
warnings about the disks have a button that opens the card.

### Preparing the disk: `install.sh --storage` (4.10.0)

Neither DENIS nor its installer formats, partitions or mounts a disk. That is your part, once:

1. Put a file system on the disk (ext4 or xfs, for example) and make the folder it is mounted at: `sudo mkdir -p /mnt/disk2`.
2. Add it to `/etc/fstab` by its UUID (`lsblk -f` shows it), with `nofail`, so that the computer starts without the disk too:
   `UUID=<uuid> /mnt/disk2 ext4 defaults,nofail,x-systemd.device-timeout=30s 0 2`
3. `sudo systemctl daemon-reload && sudo mount /mnt/disk2`, then `findmnt /mnt/disk2` must show the disk.
4. With the [installer](deployment.md) of 4.10.0 or newer: `sudo bash install.sh --storage /mnt/disk2/denis`

Step 4 makes the folder, gives it to the user `denis` (mode 700), and with systemd lets the service write there with the
drop-in `/etc/systemd/system/denis.service.d/storage.conf`. DENIS is restarted if it runs. Where DENIS 4.10.0 or newer is installed, nothing
is downloaded or updated; an older DENIS, or a computer without one, gets the installation or update as usual. No data moves:
the installer prints the commands of the next step. `--dry-run` only checks. Run it again for a second disk; later updates keep the drop-in.

* **Which folder.** The full path, on a mounted disk that is not the system disk. Only the last folder of the path is made. If you
  give the mount point itself, DENIS gets the folder `denis` in it. Every folder above must belong to root, be writable by root
  only, and let others pass (mode 755). Refused: a link anywhere in the path, folders of the system, `/home`, `/tmp` and `/run` (the
  service does not see them as you do), quotes, `\`, `%`, `$` and backquotes in the path, and a folder with somebody else's files. A space
  in the path is possible.
* **If the disk is not there at a start of the computer.** The service waits for the mount, then starts anyway: without the disk
  of the backups DENIS runs and only the backups fail; without the disk of the data DENIS itself refuses and the log says why. After
  you mounted the disk, run `sudo systemctl reset-failed denis; sudo systemctl restart denis`, so that the service may write to it.
* **By hand** (an installation without the installer): `sudo install -d -o denis -g denis -m 700 /mnt/disk2/denis`, and
  `sudo systemctl edit denis` with `[Service]` and `ReadWritePaths=-/mnt/disk2/denis`, then a restart.
* **OpenRC (Alpine), `--no-service`:** the folder is all that is needed. **Docker:** see [Docker](docker.md#data-or-backups-on-another-disk).
* **Uninstalling.** `--uninstall` keeps everything. `--uninstall --purge` deletes `/var/lib/denis`, with the key, and **leaves and
  names** what is on other disks, and a system folder of your own (`DENIS_DATA_DIR` in `/etc/denis/env`). Only `--uninstall --purge --purge-storage` deletes DENIS's folders there too (`denis-data`,
  `denis-backups` and old copies, no other file). If one of the disks is not mounted, or a folder is not this installation's, it stops before
  anything is removed.
* **An older version.** The installer refuses `--version` before 4.10.0 while the data is on another disk: move the data home first.

How sure: the installer's steps were tested with stand-ins for the system's commands. How systemd behaves with a disk that is
absent or slow at the start is a best guess until it was checked on real hardware.

### Backups on another disk (4.10.0, experimental)

The backups can go to a disk of their own; the data stays where it is, and DENIS keeps running:

```bash
denis storage backups --to /mnt/disk2/denis   # DENIS makes /mnt/disk2/denis/denis-backups (also: Settings, Data, Storage and disks)
denis storage backups --to home               # new backups go to the data's own folder again
denis storage status                          # the place in use, and the places used before
```

It is experimental because it was not yet checked on real hardware with a second disk. The rules for the folder are those
of a move of the data (mounted, empty, owned by the user DENIS runs as, mode 700, a local file system, not the system disk).
Prepare the disk first (`sudo bash install.sh --storage /mnt/disk2/denis`, the part above) here too;
without it the packaged systemd service may not write there: every backup fails and Health says so.

* **What goes there.** Every backup made from then on, by hand or by the schedule: the installation's own (SQLite or a
  PostgreSQL dump), those of each tenant (`denis-backups/of-tenants/<tenant>/`) and, on an MSP, the backups that customers and
  agents upload (`denis-backups/from-agents/<agent>/`). `denis backup <file>` writes to the file you name, as before.
* **What stays.** The copies before an update or a migration (`denis-before-…`) stay in the `backups` folder of the data: going
  back to the previous version must work without the other disk. Existing backups are not copied or deleted. The console
  still lists, downloads and deletes them. The schedule counts and removes only what is in the place in use, so the backups of an
  earlier place stay until a person deletes them. The first scheduled backup at a new place is made at the next check, within
  about 15 minutes. The limit for uploaded backups counts the place in use only.
* **The disk is not there, or it became read-only.** DENIS starts and watches the network as before. No backup is made and
  **none is written to another place**; nothing is created under the empty mount folder. *Back up now* answers
  `backup_place_unavailable`, a scheduled backup is reported as failed and tried again every 15 minutes, an upload is refused
  with `503`, the audit log gets `backup.failed`, and Health warns (`backup_place_unavailable`). The list shows what is in the
  places that can be read. Connect the disk, or change the place; neither needs a restart.
* **Restore.** `denis restore <file>` takes any backup file, from any disk, and does not need the place for backups.
* **On the same disk as the data.** If the data was moved to another disk, `--to home` means the `backups` folder of the data on that
  disk. The command says so when the chosen folder is on the same disk as moved data: such a backup does not survive the disk.
* **Two nodes (PostgreSQL).** The place belongs to one computer. Run the command on each node.
* **Going back to a version before 4.10.0.** The older version does not read `storage.json`: it writes backups to the data's own folder again and
  does not list those on the other disk.

## Looking at a database without capturing: `denis serve`

```bash
denis serve --db copy.db --listen 127.0.0.1:8080
```

A console over an existing database with **no capture, no probing and no detection**: for checking a backup, for
reviewing data on another machine, for training and for demonstrations. Reading and editing the register works;
live discovery does not.

## Demo data, and starting clean (erase all data)

**Settings → Data → Demo data and reset** (administrators) has three buttons:

* **Load demo data**: a fictional company so you can explore every screen. Marked as demo; ignored by the
  collector and the detectors; a banner says it is loaded. (API: `POST /api/demo`; command line: `denis demo load`.)
* **Remove demo data**: deletes only the demo records. (`DELETE /api/demo`; `denis demo remove`.)

  Loading the demo on a console that already holds real data is safe, and removing it takes only what it added:

  * **Switches**: the three demo switches are added only when the switch list is empty. A console with switches keeps
    its list, its SNMP communities and its topology exactly as they were (it then has no demo switch topology). Removal
    takes out exactly the three demo switches and their topology; a switch added meanwhile stays. The demo switches
    also have a week of invented port figures for [port health](switches.md) (4.10.1); they stay disabled, so nothing is
    read, and no notice is raised. They are removed with the switches.
  * **Network sign-ins and planned devices** (4.10.1): a few invented [RADIUS sessions](radius-accounting.md) of demo
    computers (the receiver stays off) and three [planned devices](asset-management.md) at the demo sites. Both are
    removed with the demo sites.
  * **Remote-access alerts** (4.10.0 "Recognised by"): one tool recognised by the content of a connection and one only
    by its port, which is a guess.
  * **Posture history**: the demo's sixty days of history are written only for days that have no sample yet; a day
    with a real sample keeps it (only the demo sites' own rows are added). While the demo is loaded, the daily sample
    counts the demo devices only in the demo sites' rows; the "every site" row counts the real devices (on a console
    with nothing but the demo it counts the demo). Removal takes the demo's rows only, also those of the days the demo
    was loaded.
  * **Reports and the compliance overview**: demo devices, their sites and alerts are left out when real devices are
    present. On a console with nothing but the demo, a report shows the demo, says "Demo data." at the top, and its
    title ends with "(demo data)".
  * The demo's two sites are not counted by the Health page's "Agent reports" line.
  * **Traffic**: the demo fills the [Traffic page](traffic.md) and the Traffic section of its devices (about two hundred
    connection lines, the relations they make, and looked-up names, over the last five days, for the
    laptops, the file and ERP servers, a camera, the printer and the firewall). The outside addresses are the
    documentation ranges (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`) and the names end in `.example`, so
    nothing is looked up or sent anywhere; the rows are written to the database only and the detectors never see
    them, so they raise no alert. They belong to demo devices, and **Remove demo data** deletes exactly those rows
    (the demo's connection lines by device, the relations and names with the device); rows of real devices stay.

  If a removal stops part-way (a database error), the demo still shows as loaded; press **Remove demo data** again
  to finish: every step takes only what is still there.
* **Erase all data**: for when you have finished exploring, or are moving from a trial to the real network. It deletes
  **every device, edit, alert, baseline, communications record, trend sample and remote site**, and (from 4.6.2) the
  imported directory, cloud and scanner rows, the connection tests, the history of merged devices and the cache of
  address lookups, and (from 4.10.1) the lines devices sent to the syslog input, the hourly capture counts and what was
  found for planned devices; it forgets what was
  learned (including the known DHCP, DHCPv6 and router-advertisement servers, sweepers, address pairs and the rules' own
  learning clocks), and starts a **new learning period**. It keeps user accounts and sign-in methods (passkeys, API tokens),
  notification channels, branding, rule settings, zones and policies, threat lists, the planned devices you entered, the
  service checks and their results, the record of enforcement actions, the decision log, agent tokens and the **audit log** (which records that the erase
  happened and who did it). You must type `ERASE ALL DATA` to confirm. **It cannot be undone: take a backup first.**
  (`POST /api/data/erase` with `{"confirm": "ERASE ALL DATA"}`; with DENIS stopped, `denis erase --yes`, which also
  forgets what was learned. From 4.6.1 `denis erase` refuses while DENIS runs on that database, and from 4.10.1 also when
  there is no database at `--db` and on a PostgreSQL installation, where the console does it.)

**One DENIS per database (4.6.1).** `denis run` on SQLite and `denis agent` hold a lock for as long as they run:
`denis-run.lock` in the data folder and `<database>.run.lock` beside the database file. A second `denis run` on the same
data folder or the same database file stops at once with "another DENIS process is already running on this data" and
changes nothing. The lock is an operating-system lock on an open file, so it goes when the process ends in any way (also
a crash or a power cut); the files stay and are reused. On a file system that cannot lock (some network shares) DENIS
logs a warning and starts without the check; the commands that need DENIS stopped (`denis erase`, `denis demo`,
`denis tenant remove`, and of `denis secrets`: `migrate`, `downgrade-envelope`, `rotate-master` and `undo-v77`) refuse there
from 4.11.0 ("cannot tell whether DENIS is running on this database"), because nothing says that it is. This is intended:
stop DENIS, move the whole data folder to a disk that gives file locks (a local one), and run the command there. A PostgreSQL pair takes no such lock (its nodes may share a folder; the
leader lock in the database decides). If DENIS cannot set up its stop signals (SIGTERM, Ctrl-C) the log says so and it
keeps running; before 4.6.1 that looked like a clean stop right after the start.

## Retention

Every table of the database has one declared rule of how long its rows are kept (4.6.2): *Settings → Data → Data
retention → What is kept and for how long* lists them, `GET /api/retention` returns them as `tables[]`, and the summary is
in [Deployment](deployment.md#data-backup-and-retention). The audit log, the segmentation history and device merges are
kept for ever: nothing deletes them yet. Of the connection tests the newest 200 are kept.

*Settings → Data → Data retention* (administrators) sets how long events, alerts and trend samples are kept
(1 to 1095 days) before DENIS deletes them on its own, within the hour, no restart. Until a value is saved there
the `--retention-days` flag (default 90) applies. The asset register, baselines, accepted risks
and the audit log are not affected by retention; saved reports keep their newest, scheduled ones by the schedule's
number and the ones made by hand 500 unless an administrator chooses another number (4.6.2, *Reports*; 50 before 4.7.0). The same page sets how long the **decision log** is kept (who
acknowledged, resolved or re-opened which alert or incident, when and why): 1095 days (3 years) by default, 90 to 3650
days, or 0 to keep it for ever. It is independent of the period above, so a decision can still be read after its alert
has been deleted. Nothing else removes decision-log rows: not deleting or merging a device, not *Erase all data*
(the rows hold no personal data beyond the user name and the note a person typed).

An alert that belongs to an incident nobody has resolved yet, and that incident, are kept up to a year beyond the
period, so a slow investigation does not lose its evidence; after that year they go like everything else. This holds on
SQLite and, from 4.5, on PostgreSQL too (before, PostgreSQL deleted them at the period). Each hourly prune is its own
step: one that fails (for example a statement timeout on a large first prune on PostgreSQL) is written to the log as
"pruning ... failed" and the others still run; it is tried again the next hour. On PostgreSQL the deletes run in chunks
of 2,000 rows, as on SQLite.

The ledger of received agent reports (4.5.4) keeps its own 7 days, whatever the period above is set to; per site at
most 2,000 rows of reports that were applied whole and at most 20,000 of the others (since 4.6.0: the applied rows no
longer push the gaps out) ([Gaps in what a remote site reported](#gaps-in-what-a-remote-site-reported)).

The port health history of the switches (4.6.0: the traffic and error samples of each port and the record of each
reading of a switch) has its own period: 8 days by default, 1 to 30, pruned every hour in chunks. It is set
under *Data retention* in the console or through `port_history_days` of `PUT /api/retention`. A value saved by hand outside 1 to 30 reads as 8. A settings row that cannot
be read prunes nothing that hour. The open conditions (a watched link that is down) are never pruned by age. With 50
switches of 48 ports read every 5 minutes, 8 days are about 200 to 400 MB (best guess, not measured yet); see
[Switches](switches.md#history-and-its-size).

### Space for connection records

*Settings → Data → Space for connection records* (4.9.0, administrators of the whole installation) limits the disk space
the connection records may take: the [connection lines](#connection-lines) (`connection_lines`, 4.9.0), the relations
(`edges`) and the looked-up names (`dns_names`) that the [Traffic](traffic.md) page and each device's window show. When
they use more than the limit, DENIS deletes the oldest records first until they use less than 90 % of it: **the oldest
connection lines first** (by their start), and relations and names (by when they were last seen) only when no line that
may be deleted is left, so "this device talked to that address" stays answerable after the lines are gone. The data retention period above still
applies: whichever limit is reached first deletes. Not covered: the industrial conversations (kept with their device),
the baselines, the alerts.

* **The value.** 1 to 2,000 GB (1 GB = 10^9 bytes). The default is the smaller of 10 GB and 10 % of the disk that
  holds the database (10 GB on PostgreSQL, whose disk DENIS cannot see). A save that **raises** the limit (or the first
  save) is refused (`record_space_above_free`) when the limit is above 85 % of what the records use now plus the free
  space of that disk, so the records never take the last of the disk; on PostgreSQL only the range is checked. A save
  that keeps or lowers the saved limit is not checked against the disk, so on a full disk the switch *Record each
  connection* can still be turned off and the limit lowered.
* **An installation upgraded from a version without the setting only warns.** The first pass after the update writes the
  default with the mode `warn` when the database already holds a record or an alert older than a day: Health shows a note
  and, from 90 % of the limit, a warning, and nothing is deleted because of the space until an administrator confirms the
  setting with the button *Delete the oldest when full*; *Save* keeps the mode the card shows and does not
  confirm the deleting. A new installation starts with `delete`.
* **When it runs.** Every hour after the time prunes, and early when the edge flush wrote 100,000 rows since the last
  pass, or 1,000,000 connection lines since the last pass, on the same background task as the hourly prunes (never on
  the capture path). It deletes in chunks of at most 2,000 rows, each chunk one short transaction with a pause of 15 ms
  after it, at most 2,500 chunks of lines and 200 chunks of relations and names per pass; what is left waits for the
  next pass. The lines of a deleted device are deleted by the pass in the same chunks, not in the device's own delete
  (they can be millions). The lines of a device that was **merged** into another (two records of one device) are given
  to the device it went into by the same pass, in the same chunks, instead of being deleted. A restart in the middle loses nothing: a chunk is deleted whole or not at all, and the next
  pass starts again from the oldest.
* **Never deleted because of the space:** the relation between a device and the other side of an alert that is not
  acknowledged, or of an alert that belongs to an incident nobody resolved, and that device's looked-up names for that
  address. A connection line of that device and other side is kept only when it started within 7 days before to 1 day
  after such an alert (otherwise one chatty pair with an alert nobody acknowledges would keep millions of lines and the
  limit would stop meaning anything); Health warns (`record_space_protected`) when the kept lines take more than 20 % of
  the limit. When the kept lines alone are above the pass's target (90 % of the limit), deleting relations and names
  could not bring the records under the limit, so the pass deletes none of them for it: the records stay over the limit
  until alerts are acknowledged, incidents are resolved or the time retention removes the lines. The time retention
  removes them all when their period ends.
* **The disk.** The pass checks the free space of the database's disk each time. When another program fills that disk,
  the room the records may use shrinks with it (85 % of what they use plus what is free), and in the mode `delete` the
  oldest go sooner; Health says so (`record_space_disk`). On SQLite the bytes inside the database file that hold
  nothing (its free pages and the unused part of the records' pages) count as free too: a delete leaves them there for
  new records while the disk's free space stays the same, so a pass that deleted once does not delete again when
  nothing new was written. In the mode `warn` nothing is deleted and Health warns.
* **The clock.** When the clock of this computer went back, the records written since would look the oldest. DENIS tells
  it from the records: more than 20 of a kind (relations, looked-up names, connection lines), and more than one in 20 of
  them, carry a time more than 10 minutes after the clock. Then nothing is deleted because of the space until the clock
  has caught up, and Health says so (`record_space_clock`). Fewer such records (written once with a wrong clock) do not
  stop the pass: they stay, and the oldest of the others are deleted. A relation or name an agent with a fast clock
  reports is stored with the time of this computer.
* **How it is measured.** On SQLite, the pages of the relations and names and of their indexes (SQLite's `dbstat`
  table), read on a connection of its own, so the capture's writes do not wait while every page is walked. The
  connection lines are measured the same way while they are under about 256 MB; above that they are **estimated** (the
  lines counted at the last exact measurement, plus those written since, minus those the pass deleted since, times the
  bytes a line took then; the exact measurement is repeated once a day), and the reading says so. A pass never deletes
  on an estimate: when the estimate is over the limit, the lines are measured exactly first, and only that figure
  decides what is deleted. Deleted records free pages
  inside the database that new records reuse; the file does not shrink (a `VACUUM` with DENIS stopped gives the room back
  to the disk). On PostgreSQL, `pg_total_relation_size` of the three tables in the tenant's schema, indexes included;
  deleted rows count until autovacuum has run, which the 90 % target allows for.
* **Health** shows the line *Space for connection records* under *Background work* (used of the limit, the oldest record,
  the last deletion because of the space) and the notes above. `GET /api/retention/connection-records` returns the same
  figures; `PUT` sets the value ([API](api.md)). With the per-device bounds of relations and names (512 relations and
  1,024 names per device) the default is rarely reached by them; the connection lines are what fills it.

### Connection lines

From 4.9.0 DENIS records a **connection line**: one stored row per run of activity of a device with one remote service
(device, other side, transport, service port, start, duration, bytes and packets, the protocol read from the content).
A run ends after 60 seconds of silence of its service and is cut after an hour (the next row says it continues it). The
lines are made from the ten-second flow windows the analysis already has, after the capture. The one thing the capture
adds for them is a note of the **source port**: for the first packet of each device, other side, transport and service
port in a window, the port on the client's side (the device's own port when it opened the connection, the other side's
when the other side did). A line takes the source port of its first packet and carries the note *more source ports
possible*, because the later packets are not compared (documented). The note is made only while lines are recorded,
costs nothing for the other packets, and changes nothing else the capture records. Lines written before this note
existed, lines of traffic between two devices and lines from agents have no source port. The direction of a line is
known only for traffic between two devices (confirmed when the handshake was seen). The [Traffic](traffic.md) page lists them (*Connections*).

* **Only while the space setting deletes the oldest.** Lines are recorded only while *Space for connection records* is
  in the mode `delete` and its switch *Record each connection* is on (the default). An installation upgraded from a
  version without the setting, which only warns, records **no** lines until an administrator confirms the setting, so
  it cannot fill its disk; Health says so (`connection_lines_not_confirmed`).
* **The capture and the alerts never wait for them.** The analysis hands each window's records to a queue of at most
  131,072 items and goes on; a writer in the background writes them every 2 seconds in short transactions (500 rows a
  transaction). When the queue is full its **oldest** item goes, so the list always reaches the present and the gap is
  one stretch of the past. At most *n* new lines a second are taken (`lines_per_second`, 2,000 by default, 100 to
  50,000); what is over it is counted as lost. A line still open 30 seconds after its start is written open and
  updated once when it ends. When DENIS stops, what is still queued is written, and a line that was open is written open
  and stays open (its end was not seen); this last write has 3 seconds, and what it could not write by then is counted
  as lost (`shutdown`).
* **Every loss is counted with its reason and time:** `queue_full`, `rate`, `write_failed` (a transaction that failed
  is not repeated), `device_unknown` (a device not stored yet, which gets no relation either), `window_dropped` (a
  flow window the analysis never judged), `shutdown` (DENIS stopped before the last write ended), `paused` (records
  that arrived during the writer's pause). They are kept per minute and reason (`connection_line_loss`), so the Traffic
  answer says where records are missing (`lost`). A loss is written by the writer's next run (within about 2
  seconds) also when no record follows it.
  After three failed writer runs in a row, recording pauses for five minutes (`connection_lines_paused`), and so it does,
  before it writes, while the disk of a SQLite database has less than 1 GiB free; the records of those minutes are counted lost as `paused`.
* **What the counters count.** `offered` counts the **window records** handed to the queue (one per device, service
  and ten-second window; not lines, and not the window-end markers the queue also carries). Each one either starts a
  line (`started`, which also counts the row that continues a line cut after an hour), is folded into a line already
  open (`merged`), is over the rate (`rate`), is dropped from a full queue (`queue_full`), or still waits in the queue,
  so `offered = started + merged + rate + queue_full + queued`. `written` counts lines inserted (a line open for
  several windows is one line); `device_unknown` and `window_dropped` are records that never reached the queue.
* **Health** shows the line *Connection lines* (written, queue, open lines, lost in the last hour and since the start by
  reason, the last loss) and the warning `connection_lines_lost` when records were lost in the last hour;
  `/metrics` has `denis_connection_lines_offered_total` (window records, as `offered`),
  `denis_connection_lines_started_total`, `denis_connection_lines_merged_total`, `denis_connection_lines_written_total`,
  `denis_connection_lines_lost_total{reason}` and `denis_connection_lines_queue_items`.
* **Size and backups.** A line takes about 100 bytes on SQLite with its two indexes (measured on synthetic rows): 1,000
  new connections a second are about 0.36 GB an hour. The lines are in the main database but **not in its backups**
  ([Backup and restore](#backup-and-restore)): a restore starts them empty. They are kept for the general retention period and deleted sooner by the space limit,
  before relations and names.
* **Who reads them.** The same people as the Traffic page; never an API token. A device's lines are deleted after the
  device (by the space pass). To stop recording, switch *Record each connection* off (`PUT
  /api/retention/connection-records` with `"lines": false`); what was recorded stays until the retention or the space
  limit removes it.
* **The card in Settings.** *Settings → Data → Connection lines* (an administrator of the whole installation) has the
  switch *Record each connection*, the field *At most this many new records a second* (100 to 50,000) and one **Save**.
  Above them it says in words what DENIS does now: *Recording*, *Paused* (after repeated write failures
  or while the disk is nearly full, for five minutes) or *Off* with the reason (switched off, the space setting only warns and is not confirmed yet, or not
  decided yet). Below are the counters of Health (written, started, folded into an open line, waiting, offered, open,
  lost since the start by reason and in the last hour). Save sends the space limit and mode as they are saved and
  changes neither, with the revision of the setting it read: when another administrator saved the setting in between,
  the save is refused (`record_space_changed`) and nothing is overwritten; read the card again and save once more. A
  cap that is not a whole number from 100 to 50,000 (empty, a decimal) is shown at the field and nothing is sent. Two
  saves never leave recording in another state than the saved one: a save and the switch of recording that follows it
  are one step per tenant. It cannot be used before the space setting is decided. The card also says that the lines are in the
  main database, count against the space for connection records and are not in the backups.
* **Delete them all at once.** *Settings → Data → Connection lines → Delete all connection lines* (an
  administrator of the whole installation; never an API token, never through the MSP channel) deletes every line written
  until then and the record of lost ones counted until then, after a confirmation, **including the lines kept for alerts and incidents**
  (it is an explicit delete, not the space limit). The [records already kept with alerts](alerting.md#the-connections-behind-an-alert)
  stay (4.10.0). It cannot be undone. It runs in the background in chunks of 2,000
  with a pause of 15 ms, so recording and the capture go on; when it has ended it is audited as
  `connection_lines.delete_all` with the number of rows and Health shows the space again (the request itself is
  audited at once, `connection_lines.delete_all.started`, so a stop before the end leaves it on record). Relations and looked-up names
  stay. Its boundary is fixed when it starts: the record of lost ones is cleared at once, in the same transaction that
  notes the newest line, so lines written and records lost while it runs stay (also a count added to a minute that was
  there before). A request that is broken off before the delete has begun (the browser went away) does not block the
  next one.

Four more periods belong to the health features of 4.6.0. Each is a key of the stored retention setting, has its own
bounds and default, and is read on its own: a value that is out of range reads as that key's default and never makes
another fall back. The defaults are a best guess, not measured. A settings row that cannot be read prunes nothing in
that cycle. **All five can be set under *Data retention* in the console and through `PUT /api/retention` (administrators); a save keeps the keys it was not given.**

| Key | What it keeps | Range | Default |
|---|---|---|---|
| `port_history_days` | raw traffic and error samples of the switch ports | 1 to 30 days | 8 |
| `port_rollup_days` | the hourly figures of ports and switches (long history, up to a year) | 30 to 400 days | 90 |
| `check_history_days` | the raw runs of [service checks](service-checks.md) | 1 to 30 days | 8 |
| `check_rollup_days` | the hourly figures of service checks | 30 to 800 days | 400 |
| `config_history_days` | the events of [configuration changes](config-changes.md) | 30 to 1,825 days | 400 |

Raw samples of ports are deleted only for hours that were already rolled up (see [Switches](switches.md#history-and-its-size)).
The hourly port tables are capped at 5,000,000 rows and the configuration events at 100,000 rows, the oldest going
first.

Kept without a time limit (documented, not pruned by any period): the audit log, the record of merged devices (it maps a merged device's old id to the one it became), the history of
segmentation changes, and revoked API tokens, agent tokens and push subscriptions. They grow with what people do, not
with traffic. Of the results of connection tests run by hand the newest 200 are kept, the oldest going first.

## The MCP call record (4.8.0, experimental)

When AI assistants (MCP) are switched on, every tool call is a line in
`<data directory>/tenants/<customer id>/mcp-calls/calls-<day>-<start>-<random>.jsonl` (`default` for an installation
without customers; folder mode 700, files mode 600). A new file starts at each start of DENIS, at the UTC day change and
at 8 MiB. Files are deleted when older than the retention on the card (90 days by default, 7 to 730) and, oldest first,
when the customer's folder passes 256 MiB; each deletion is an audit row `mcp.log_pruned`. An ordinary stop
of DENIS closes the open file with an audit row `mcp.log_closed`; a file that a crashed process left open is checked and
closed at the next start (`unclean: true` when its last line was cut off).

**The call files are not in a database backup**, and a restore does not bring them back. Add the folder to your file
backup if you want to keep them. If the folder cannot be written (no space, wrong owner or mode, a link in its place),
tool calls are refused with `mcp_log_unavailable` and Health says so; nothing else in DENIS is affected. Details:
[AI assistants (MCP)](mcp.md#the-record-of-every-call).

## The RADIUS accounting receiver (4.6.0, experimental)

DENIS's only inbound UDP port; off by default. What it accepts and why it is safe to leave off is in
[Security](security.md#the-radius-accounting-receiver-460-experimental). How to set it up, on DENIS and on the equipment, is in
[RADIUS accounting](radius-accounting.md).

* **Switching it on.** An administrator lists the sources (one IP address and one shared secret of at least 16
  characters each, at most 64 sources), chooses the listen address (for example this machine's address and port
  1813) and switches the receiver on; that asks for the password again and is audited. At once (well under a second) the
  service log says `RADIUS accounting: receiving on udp <address> from <n> source(s)`. Then point the equipment at
  that address as one more accounting server. Your firewall must let UDP from the listed sources reach that port.
* **When it cannot open the address** (in use, not an address of this machine, `0.0.0.0` without the explicit choice),
  the log says `RADIUS accounting: cannot listen on udp ...` once with the reason; DENIS runs on and tries again every
  few seconds.
* **Changing a source or a secret** takes effect at once (well under a second): the receiver stops receiving, stores
  and answers the records it has already received (for at most two seconds), and opens its port again with the new
  list. Records sent during that restart are sent again by the equipment.
* **Switching it off** needs no password; the port is closed at once (well under a second), after the records already
  received are stored and answered. Sessions already recorded stay,
  go stale when nothing is heard and end by themselves after seven days of silence.
* **Retention.** Ended sessions are kept for `history_days` (30 by default, 1 to 365) of the receiver's own settings,
  and beyond 200,000 rows the oldest ended ones go first; open sessions are never pruned. The hourly retention pass does
  this (at most 10,000 rows a pass); a settings row that cannot be read deletes nothing that hour.
* **After a restore** the shared secrets are not in the backup: enter each one again, or that source's records are not
  read (they are dropped and counted).
* **High availability:** only the node that leads runs jobs, so only it listens (best guess that nothing more is needed:
  the equipment must send to the address that follows the leader; not tested on a pair).
* **4.6.0: the main installation only.**

## Monitoring DENIS itself (Prometheus)

`GET /metrics` exposes counts and health in the Prometheus text format: devices (total, online, by type), open
alerts by severity, findings by severity, learning time left, remote sites and how long ago each reported,
failing exports and notification channels, maintenance mode, uptime. It contains **no device names, addresses or
alert text**. One scrape is computed at a time: a scrape that arrives while another is computed waits for it and gets
the same text.

It needs the same sign-in as the console. The counts are of every site, so only someone who may read every site gets
them: a person held off a site, or a token made by one, gets `403`. For Prometheus, create a **viewer API token**
(*Users* → API tokens) as an account that reads every site and give it as a bearer token:

```yaml
scrape_configs:
  - job_name: denis
    scheme: https
    authorization:
      credentials: dnt_…            # the token, ideally from a file: credentials_file
    static_configs:
      - targets: ["denis.example.com"]
```

Useful alerts: `denis_channel_failing == 1` (a notification channel is broken; the `channel` label is the channel's
name, and since 4.6.2 the label `channel_id` carries its id, as in Settings), `denis_metrics_section_failed` (4.10.1: a
part of the metrics, named by the label `section`, could not be read and is left out of this scrape), `denis_export_failing == 1` (label `export` says which: `openobserve` or `siem`),
`denis_site_last_report_age_seconds > 900` (a remote site went quiet), `denis_alerts_unacknowledged{severity="high"} > 0`,
`denis_health_warnings > 0` (the Health page has something to say: it counts every warning the page lists for an
administrator of every site, RADIUS, service checks, configuration watch, the MSP link, noisy rules and updates included
from 4.6.2; `denis_health_warnings_by_level{level="warning"}` counts only those that colour the Health badge red, and
`{level="advisory"}` the housekeeping ones), `denis_channels_unreadable == 1` (from 4.6.2: the saved notification
channels cannot be read, for example after a restore with another secret key, so no notice is sent; the scrape goes on
without the channels' gauges), `denis_backup_age_seconds > 172800` (no backup for two days),
`denis_capture_dropped_packets` rising (the capture cannot keep up). Also exposed: `denis_database_bytes`, `denis_disk_free_bytes`.

Gauges and counters for the conditions in the next section: `denis_capture_parser_panics`,
`denis_panics_caught_total{stage="capture_parse|capture_thread|flow_detection|new_asset_detection|detector_tick|agent_ingest"}`
(every panic DENIS caught and survived; anything above 0 is a bug to report; counters of the whole process like this one
carry their values on the installation's own console only; a tenant's console lists them without a value), `denis_signal_buffer_saturated`,
`denis_clock_skewed_agents`, `denis_snmp_incomplete_switches`, `denis_notifications_dropped`, and, for the
industrial layer-2 decoders, `denis_ot_sv_sampled_out_total` (Sampled Values frames skipped by the one-per-second
sampling) and `denis_ot_l2_appid_refused_total` (control blocks refused because a device already has the most it keeps),
and for IP fragments of industrial traffic `denis_ot_fragments_reassembled_total`,
`denis_ot_fragments_dropped_total{reason="timeout|limit|overlap|oversize|tiny|malformed|truncated"}`,
`denis_ot_fragments_duplicate_total` and `denis_ot_checksum_mismatch_total{reassembled="false|true"}` (industrial
messages with a wrong TCP/UDP checksum, still decoded; see the OT guide's limits). From 4.6.2 also `denis_industrial_decoding` (`1` while
this console's own capture decodes the industrial protocols, `0` while that is switched off),
`denis_new_asset_queue_depth` (inventory flushes waiting for new-device detection; past its cap the newer ones keep only
their new devices) with `denis_new_asset_queue_trimmed_total` (flushes whose other signals were dropped because
new-device detection was too far behind). From 4.7.0 the queue is also limited by size: `denis_new_asset_queue_bytes`
(the estimated bytes of the waiting flushes; past an estimated 64 MiB the newer ones keep only their new devices, as past 512
flushes; the figure is an estimate, not a hard limit of the queue's memory), `denis_new_asset_queue_trimmed_by_bytes_total` (of the trimmed flushes, those trimmed by their size) and
`denis_new_asset_queue_dropped_total{kind="signals|signals_v6|identity"}` (the records the trimmed flushes dropped). Also `denis_topology_ambiguous_mac_total` (a hardware address seen on a switch
bound to no site that devices of two or more sites share: nothing was attached to it).

For the switches DENIS reads (4.6.0, port health): `denis_switch_read_fail_streak{switch="<id>"}`, failed attempts in a
row to read a switch from this server (it says this server got no answer, not that the switch is down; one sample per
switch in the list), and `denis_switch_read_lag_seconds{switch="<id>"}`, how late the newest scheduled reading of a
switch started after it was due (no sample for a switch without a scheduled reading yet). The label is the switch's id,
never its address or community. Useful alerts: `denis_switch_read_fail_streak >= 3` (the point at which "cannot be read"
opens), `denis_switch_read_lag_seconds > 600` (with the default interval of 5 minutes: more than two intervals late, as
the Health warning). See [Reading switches](#reading-switches-port-health-460).

For service checks (4.6.0): `denis_checks_runs_total{outcome}` (runs since start by outcome: `ok`, `slow`, `wrong_answer`,
`warning`, `no_answer`, `not_run`), `denis_checks_state{state}` (how many checks are in each of the four states, no
sample per check), `denis_checks_skipped_total` (runs that waited because too many were in flight) and
`denis_checks_last_pass_seconds` (seconds since the job last finished a pass; no sample before the first one; a value
that keeps growing means the job has stopped). For configuration changes: `denis_config_events_total{kind}` (`changed`,
`saved`, `restart_unsaved`, `log_reset`) and `denis_config_unsaved` (switches whose changes are not saved). Names and addresses are
never labels.

Per capture interface (label `iface`): `denis_capture_dropped_packets_by_iface` (dropped between the kernel and
DENIS) and `denis_capture_if_dropped_packets` (dropped by the network card or its driver before the capture saw
them; the unlabelled `denis_capture_dropped_packets` stays as the total), `denis_capture_unparsed_frames_total`
(IPv4, ARP or IPv6 frames whose header could not be read), `denis_capture_truncated_frames_total` (frames cut short
by the capture) and `denis_capture_oversize_frames_total` (frames longer than the network carries: the card merges
packets, see [Deployment, receive offload](deployment.md#receive-offload-grolro-on-the-capture-interface)), and,
while IPv6 is switched off, `denis_capture_ipv6_while_off_packets` (IPv6 packets in the last 10-second sample).
`denis_ot_unclassified_segments_total` counts TCP segments on an industrial port that no decoder recognised (for CODESYS and HART-IP the second segment of a longer message counts too, because DENIS does not follow their messages across segments).

Duplicate packets per capture source (label `source`, the interface name; 4.3): a SPAN session that mirrors both
directions of two ports hands DENIS each packet between them twice. DENIS counts such copies and removes none
(Settings → Capture → Duplicate packets, on by default, applied at once). `denis_capture_dedup_checked_total`
(IPv4, IPv6 and layer-2 industrial frames looked at), `denis_capture_duplicates_total` (copies of an ordinary
packet within the window, 2 ms by default), `denis_capture_ot_duplicates_total` (copies of an industrial frame:
GOOSE, Sampled Values, PROFINET or an industrial port, counted apart and never to be removed) and
`denis_capture_dedup_evicted_total` (entries the fixed table of 65,536 per source gave up while still inside the
window); `denis_capture_dedup_observing` is 1 while counting. A copy is the same IP packet (TTL or hop limit,
DSCP/ECN, the header checksum and the VLAN tag may differ: the same packet seen on both sides of a router), with the
same L4 header and first 64 payload bytes. A TCP retransmission usually comes hundreds of milliseconds later and is
not a copy. With removal on, packets whose bytes cannot prove they are copies are counted but never removed: every
IPv6 packet, IPv4 with packet ID 0, UDP without a checksum that carries more than 64 bytes, TCP segments without payload and IP fragments. Health warns (`W_DUPLICATES`) when more than 5 % of the packets an interface received in the last minute were
copies, unless the interface removes them. Since 4.3.0 an administrator can switch removal on per interface
(`denis_capture_dedup_removed_total`: frames removed before parsing, never an industrial one) and merge copies across
the capture interfaces of one DENIS (`denis_capture_dedup_merged_total` and, per pair, `denis_capture_dedup_merged_pair_total{source,kept}`);
see [Duplicate packets from a mirror](deployment.md#duplicate-packets-from-a-mirror). A safety valve switches removal
back to counting (`W_DEDUP_AUTO_OFF`, audited `capture.dedup.auto_off`). The cost is measured by
`cargo run --release --example capture_dedup_bench`.

### When the database cannot keep up

DENIS writes what it has learned about devices to the database every two seconds. That write runs on its own
thread, so a slow disk or database does not stop DENIS reading packets: observations keep being taken in, and
the devices that changed are written on the next round (several changes to one device become one write). If the
write is still running when the next round is due, that round is skipped and counted. Only when the queue between
the capture and the rest of DENIS fills up does the capture have to wait, and then the network card may drop
packets.

These counters make that visible, separately from the packets the kernel drops (`denis_capture_dropped_packets`):

| Metric | Meaning |
|---|---|
| `denis_capture_not_read_total{reason}` | What the capture did not pass on to the inventory and the rules. `sender`: one device named more addresses in five seconds than are read of one device (claims of a router's address are always read). `full`: more senders than are remembered at once, as in a flood of made-up addresses. `ipv6_chain`: an IPv6 packet with more than 16 extension headers; its flow is kept without ports. |
| `denis_observation_queue_full_total` | Times the capture had to wait because the queue to the rest of DENIS was full. Rising: the database or disk is too slow for the traffic. |
| `denis_flow_windows_dropped_total` | Ten-second traffic windows not judged because detection took no window for a minute (stuck, not slow). Each one is missing from the traffic views and is recorded as a gap in coverage. Since 4.8.0 a window first waits for room. |
| `denis_flow_windows_waited_total` | Traffic windows that waited for room because detection was 256 windows behind (4.8.0). While a window waits, the capture waits too. |
| `denis_analysis_gaps_total`, `denis_analysis_late_items_total` | Gaps in coverage recorded since start (periods that were not analysed: frames lost before the capture read them, a stalled or stopped capture, an interface switched off, a window not judged; Health lists the newest), and observations of a stalled capture that arrived after the analysis had passed their time (still analysed). |
| `denis_flow_detection_windows_total`, `denis_flow_detection_seconds_last`, `denis_flow_detection_seconds_max`, `denis_flow_detection_seconds_sum` | Traffic windows checked by the detection rules, and how long the last, the slowest and all of them took. Detection runs on its own thread, so a slow check delays alerts but never stops the capture. |
| `denis_flow_window_lag_seconds`, `denis_flow_window_queue_depth` | How late the last traffic window was checked (seconds after it closed, measured from the capture time of its packets) and how many windows were waiting. A lag that keeps growing means detection is slower than the traffic; at 256 waiting windows further ones wait for room, and the capture with them. |
| `denis_analysis_delay_seconds` | How far the analysis is behind the network: the time now minus the capture time the collector has analysed up to (0 while no packet has been captured for 30 seconds). Near zero normally; it grows while DENIS catches up after a burst. DENIS judges every packet by the time it was captured, so a delay is meant to make alerts later, not different; a traffic window that detection did not take within a minute (`denis_flow_windows_dropped_total`) is missing and recorded as a gap, and remote agents' reports are judged on the server's own clock. With several capture interfaces it is measured to the one furthest behind. |
| `denis_ot_conversations_dropped_total`, `denis_ot_control_conversations_dropped_total` | Industrial messages not counted because a ten-second window's conversation table was full, and how many of those were control commands (kept first, so normally zero). The Health page warns while the first is above zero. |
| `denis_ot_stream_carried_total`, `_completed_total`, `_gaps_total`, `_oversize_total`, `_duplicates_total`, `_capped_total`, `_evicted_total` | What the industrial-protocol message tracking did: incomplete messages held for the next TCP segment and completed, continuations lost to missing or out-of-order packets, messages too long to be read, exact duplicate segments ignored, segments with more messages than are read, and connection states forgotten because too many were open. Health warns on any capped or evicted, and on a thousand gaps or over-long messages. |
| `denis_db_flush_total`, `denis_db_flush_failures_total`, `denis_db_flush_overruns_total` | Device writes done, failed (their rows are kept and retried), and rounds skipped because the previous write was still running. |
| `denis_db_flush_seconds_last`, `denis_db_flush_seconds_max`, `denis_db_flush_seconds_sum` | How long the last, the slowest and all device writes took. A write regularly near two seconds is the sign to look at the disk. |
| `denis_inventory_flush_snapshot_seconds_last`, `denis_inventory_flush_snapshot_seconds_max` | How long DENIS held the device list locked to copy the changed devices for a write (the last and the longest since start). While it holds it, no observations are taken off the queue; a copy regularly over a few tens of milliseconds on a busy mirror is worth reporting. |
| `denis_capture_busy_ratio{iface}` | The share of time each capture interface's worker spends on packets rather than waiting for the next one (0 to 1, estimated from one packet in 1,024; 0 after a quiet half second). Near 1 the worker cannot keep up with the interface and the kernel drops packets: compare with `denis_capture_dropped_packets_by_iface`. |
| `denis_capture_worker_packets_total{iface,worker}`, `denis_capture_worker_dropped_total{iface,worker}`, `denis_capture_worker_busy_ratio{iface,worker}`, `denis_capture_worker_queue_wait_seconds_total{iface,worker}` | 4.8.0: per capture worker of an interface (one with one worker; several with `--capture-workers`, see [Capture workers](deployment.md#capture-workers-one-interface-read-by-several-processor-cores-linux)): frames read and frames its ring dropped since the interface was opened, its busy share, and the time it waited for room in the observation queue. One worker near 1 while the others idle means the traffic lands on one address pair. |

### What each detection rule costs

Every detection rule is measured, per run: one ten-second traffic window of one capture interface, one write of
the device list (every two seconds) or one report from an agent. The measurement is two clock readings per rule and
run (per device for the traffic rules), never per packet, and it is kept in plain counters; the capture threads do
not take part. The Health page shows it under **Detection rules** (time per run, the longest of the last five
minutes, the budget, the last alert and the state of each rule), and `/metrics` exports it with the label `rule`:

| Metric | Meaning |
|---|---|
| `denis_rule_evaluations_total{rule}` | Runs in which the rule was checked. |
| `denis_rule_records_total{rule}` | Records it examined (traffic, DNS, industrial or east-west records, signals, devices). |
| `denis_rule_eval_seconds_total{rule}` | The time it took, in total. |
| `denis_rule_window_seconds_last{rule}`, `denis_rule_window_seconds_max{rule}` | The time of its last run, and the longest run of the last five minutes. |
| `denis_rule_budget_seconds{rule}` | Its budget per run (see below). |
| `denis_rule_errors_total{rule}` | Failures caught in the rule's code. Its result for that data is lost; the other rules run on. |
| `denis_rule_skipped_total{rule}` | Runs in which it was skipped because it is paused. |
| `denis_rule_budget_trips_total{rule}` | Times it was paused, or warned about, for being too slow. |
| `denis_rule_paused{rule}` | 1 while it is paused (only for the rules that can be paused). |
| `denis_rule_alerts_total{rule}` | Alerts it raised since start (every rule, the periodic ones too). |
| `denis_detection_breaker_enabled` | 1 while a built-in IT rule that is too slow may be paused (setting for built-in IT rules `pause_rule`). |
| `denis_detection_breaker_own_enabled` | 1 while a rule of your own (IT) may be paused (setting for your own rules `pause_rule`). |
| `denis_detection_breaker_industrial_enabled` | 1 while an industrial rule that is not safety-critical may be paused (setting for industrial rules `pause_rule`). |

Some rules share one piece of code, which is then measured once, under the name of that shared part:
`flow_baselines` (new destination, new destination over IPv6, new port, volume, unusual hours, industrial protocol
to the internet), `passive_dns` (DNS resolver changed), `ot_conversations` (all industrial conversation rules, your
own OT rules included), `link_signals` (ARP, NDP, DHCP and router advertisement rules, host sweeps), `identity`
(fingerprint changed, GOOSE conflict) and `new_device` (new devices and the burst rule). The rules that run on a
schedule (device silent, agent offline, the switch rules) are counted when they raise an alert but are not timed.

**Budgets.** Each rule has a budget per run, set by its cost class in one table (`src/detect/meter.rs`,
`RULE_TABLE`), with the numbers of the performance analysis:

| Cost class | Budget per run | Used by |
|---|---|---|
| cheap | 1 ms | new rules with a fixed amount of work per record |
| moderate | 5 ms | new rules that keep state over time |
| customer | 50 ms | all of your own IT rules together (`it_watch`), all of your own OT rules together |
| built-in | 250 ms | the rules of DENIS 4.2 and earlier, and the shared parts above |

### When a rule is paused or detection is overloaded

A rule **trips** when a single run takes more than **4 times** its budget in **3 of its last 6 runs** (runs in
which it was not checked do not count). One slow run, after a burst of traffic for example, never trips it.

**What happens then is your choice** (Rules page, the **Performance protection** box at the top; administrators change
it and it is audited, everyone else reads it; Health, Detection rules, links to it with **Change protection
settings** and has no second copy of the controls). There are three settings, one per kind of rule, each with a plain
explanation and an (i) note:

| Row on the Rules page | Setting | Choices | Default |
|---|---|---|---|
| **Built-in IT rules** (the rules DENIS ships) | `detection.overload_policy` | **Pause the rule that overloads detection (recommended: protects packet capture)** (`pause_rule`), or **Keep every rule running and accept that packets may be dropped** (`accept_drops`) | `pause_rule` |
| **Your own IT rules** (the network rules you defined, `it_watch`) | `detection.overload_policy_own` | the same two choices | `pause_rule`, and until it is saved it follows the built-in setting |
| **Industrial (OT) rules** (advanced: every `ot_*` rule, the ones you defined yourself, `ot_command_watch`, too) | `detection.overload_policy_ot` | **Never pause an industrial rule, only warn** (`warn_only`), or **Pause an industrial rule that is not safety-critical** (`pause_rule`, with a strong warning and a question first) | `warn_only` |

Why pause: a rule that is much slower than its budget makes all detection late; when detection falls far enough
behind, traffic windows are dropped and the capture has to wait, so the kernel drops packets. Pausing the one slow
rule keeps the capture whole. Why keep it running: a paused rule finds nothing, and some sites would rather lose
packets than a rule. **A paused industrial rule stops protecting your industrial network**: that is why industrial
rules are only warned about unless you opt in, and the console asks again when you do.

**The pause scope.** Whatever the settings say, these rules are **never paused**, only warned about:

* every rule that is never quiet (`quiet::NEVER_QUIET`): threat list, rogue DHCP and router advertisements, DHCP
  options, DHCP starvation, DNS resolver changes, sweeps and fan-out, segmentation, new device on a watched port,
  fingerprint changes, listed names (`dns_threat_domain`), names, web addresses and addresses of the lists you added (`threat_list_domain`, `threat_list_url`, `threat_list_address`, 4.5), an exposed service followed by a fetch
  (`inbound_then_fetch`), and the industrial command, write, unexpected writer, your own OT rules and GOOSE conflicts;
* the safety-critical rules (`NEVER_PAUSED` in `src/detect/meter.rs`): `ot_program_upload`, `ot_concurrent_masters`,
  `ot_identity_changed`, `dns_threat_domain`, `inbound_then_fetch` and `lifecycle_device_seen`;
* the rules such a rule is built from (`FEEDS` in `src/detect/meter.rs`): pausing one would starve it while Health
  still showed it running. Today that keeps `inbound_bruteforce` and `anonymizer_contact` running (they feed
  `inbound_then_fetch`);
* every built-in rule of 4.2 and earlier and every shared pass (cost class `builtin`): `lan_scan`, `outbound_fanout`,
  `inbound_from_public`, `new_device` and the new-device burst, the flow baselines and the others are measured and
  warned about, never paused;
* a shared pass that measures one of those rules, because pausing it would silence that rule too: the industrial
  conversations (`ot_conversations`), passive DNS (`passive_dns`, it measures the resolver change), the link signals
  (`link_signals`, DHCP and router advertisements) and identity (`identity`, fingerprint and GOOSE);
* the rules that are not timed on their own (they are paused or not with their pass) and the periodic rules.

What may be paused, today: with the defaults, **your own IT rules** (`it_watch`, as a whole) and the IT rules of 4.3
that are not on the never-pause list (`iot_initiates_admin`, `admin_into_critical`, `remote_access_tool`,
`dns_nxdomain_burst`, `mining_pool`, `vpn_tunnel_start`, `admin_spread`, `new_admin_listener`,
`daily_upload_new_owner`). With the industrial setting `pause_rule` also every industrial rule of 4.3 that is not on
the never-pause list (`ot_new_function` and the rules of the second industrial pack). A pass that measures rules of more than one kind is paused only when every setting concerned allows it. Each
setting governs its own rules only: with `accept_drops` for your own IT rules the built-in IT rules can still be
paused, and the other way round; the industrial setting never changes what happens to an IT rule. Health shows each rule's verdict (`may_pause`, and `not_paused`: `never` or `policy`).

**The 4.3.0 switch.** Installs that switched the breaker off in 4.3.0 (`detection.breaker` = `off`) keep that
choice: without a saved `detection.overload_policy`, `off` reads as `accept_drops`, for the built-in and your own IT
rules. In the same way `detection.overload_policy` meant the built-in **and** your own IT rules in 4.3.0 and still
does until `detection.overload_policy_own` is saved (the first time an administrator chooses a value for your own
rules); after that the two are independent. Saving the settings keeps `detection.breaker` in step, and
`PUT /api/rules/breaker` still works (it sets both IT settings, the industrial one is kept).

**What counts.** A rule is judged on its own work: the processor time of the detection thread while it ran, without
the time spent waiting (for the database while another part of DENIS writes to it, for the disk) and without loading
device details that every later rule of the window uses too. Health shows the full time a run took. So a slow or busy
database never makes a rule look slow, and a rule that really computes too long still trips. As a second guard, a rule
also trips when the full time of one run is 20 times its budget and at least one second, in three of its last six
runs: a rule that holds up detection by waiting is caught too, while ordinary waits stay far below that limit.

A rule that trips is **paused** when the settings allow it: DENIS skips it from the next run on, so one slow rule
cannot make all detection late, and every other rule keeps running. A paused rule finds nothing. That
is why the pause is never silent: it is written to the log and the audit log (`rule.paused_performance`, by
`denis`), the Health page warns ("The detection rule ... was paused automatically ...", with the time it took and
its budget), the Rules page marks the rule **Paused: too slow** (it stays on in your settings) and offers **Run it again** in its details, and `denis_rule_paused{rule}` is 1. The pause is saved and
survives a restart. After 30 minutes a paused rule is **tried again**: it runs for a few units of work, and when three
in a row stay within the limit it runs again on its own (logged and audited as `rule.resumed_automatically`, by
`denis`). A trial run with far fewer records than the run that paused it (a quiet window) does not count either way.
One trial run over the limit pauses it again and doubles the wait before the next trial (1 hour, then 2 hours at
most); a rule paused again within two hours of running again on its own waits longer in the same way. So a rule that
is really too slow costs one run per trial and does not flap between paused and running. An administrator can re-enable it at any time with **Re-enable** in the rule's row under Health,
Detection rules, or **Run it again** in the details of the rule on the Rules page (both `POST /api/rules/paused/{rule}/resume`, audited as `rule.resumed`); the rule then starts again with
a clean history. Before re-enabling it, find out why it was slow: for your own IT rules that is usually a very large number
of rules or of listed networks and ports.

A rule that trips and may not be paused keeps running and is warned about on Health: "The detection rule ... is too
slow ..." (never paused), or "... It keeps running because of the overload setting ..." (a setting keeps it).

**Changing a setting** applies at once (`PUT /api/rules/overload-policy` with `detection_overload_policy`,
`detection_overload_policy_own` and/or `detection_overload_policy_ot`; an unknown value is refused and nothing is
changed; audited as `rule.overload_policy` with the values before and after, and a notice to the administrators). It
pauses nothing at once. A paused rule that the new settings no longer allow to be paused (for example an industrial
rule after `warn_only`, or a built-in IT rule after `accept_drops`) runs again with the next unit of work, audited as
`rule.resumed_automatically` with the reason `setting`; the same happens to a saved pause at start. The settings are
kept in the settings store (`detection.overload_policy`, `detection.overload_policy_own`,
`detection.overload_policy_ot`), the paused rules in `detection.paused_rules`.

**Notifications.** Besides Health, DENIS tells the administrators through the bell and every notification channel
you configured (Slack, Teams, e-mail, ...; each channel's minimum score, maintenance mode and cap apply as for every
notice). Three events:

| Event | When | Severity |
|---|---|---|
| `rule_paused` | the breaker paused a rule | warning (an industrial rule: high) |
| `rule_over_budget` | a rule tripped and was only warned about (never paused, or kept running by a setting) | warning |
| `overload_packet_loss` | traffic was lost while detection was far behind: for at least 5 minutes every sample (every 30 s) had a detection lag of 60 s or more, or 64 or more traffic windows waiting, and in at least two of those intervals packets were dropped (kernel or interface) or traffic windows were dropped (a capture that only had to wait lost nothing by that; the message gives that number too) | high |

Each message names the rule, the time of one run and its budget, the overload setting that decided (the one for
built-in IT rules, for your own IT rules or for industrial rules), and what to do (re-enable the rule under Health,
Detection rules; or change the setting on the Rules page, Performance protection). It holds no device, address or site
data. **At most one message per rule and event every 6 hours** (and one per 6 hours for the packet loss): a repeat
inside that time is only counted on the bell's entry of the message already sent, and the next message after the 6
hours says how often it happened in between. A rule that flaps (paused, re-enabled, paused again) therefore reaches
your channels at most four times a day. The packet-loss message is sent when the condition starts, not on every
sample while it lasts. The cooldown is kept in `detection.overload_notices` (a restart does not reset it).

The thresholds are constants in `src/detect/meter.rs`: `TRIP_FACTOR` = 4, `TRIP_WINDOWS` = 3, `TRIP_OF_LAST` = 6,
and the class budgets above. A failure (panic) inside one rule is caught and counted
(`denis_rule_errors_total`); the other rules of that run still run.

The Health page warns (for an hour after the last occurrence) when the capture had to wait ("Packet capture had to
wait N times ...") or when traffic windows were dropped ("N traffic windows ... were dropped ..."). Both clear when the cause
stops; a restart resets the counters.

Housekeeping deletes (the hourly removal of old events, trend samples, relationships, names and switch history)
run in chunks of 2,000 rows with a short pause between chunks, so they no longer hold the database for the whole
deletion.

**Separate read connection (SQLite).** Each database (the default site and every tenant, each its own) has a second,
read-only connection that the console's list and detail reads use (the register, alerts, incidents, relationships, trend
samples, audit, switch history, names). A long console query does not delay the writes, and the writes do not delay it.
It sees every committed change. A read on it that takes longer than 60 seconds is stopped (`503 read_too_long`), so one
query cannot hold up the console for everybody or keep the write-ahead log from being folded back in. It is on by
default since 4.10.1 (before, it had to be switched on); `DENIS_SQLITE_READ_CONNECTION=0` before starting DENIS takes it
away. It has no effect with PostgreSQL.

## What the four states mean

Since 4.6.0 every thing DENIS monitors from this server (a switch, a port, a [service check](service-checks.md), a
switch's [configuration](config-changes.md)) is shown in one of four states, from one place in the program, so that the
Dashboard, Health and the equipment pages never say different things. Each state is judged **from this server** and
travels with the time it was judged and since when it holds.

| State (code) | Shown as | Means |
|---|---|---|
| `healthy` | Healthy | this server judged it within the last expected interval and found nothing wrong |
| `degraded` | Degraded | it answered this server, and something about it is wrong: a condition in force, a wrong answer, a slow answer, a certificate about to end, unsaved configuration changes |
| `not_reachable` | Not reachable from this server | this server asked and got no answer from the thing itself. It is always said "from this server". It never says "down" or "offline", because another place may still reach it |
| `unknown` | Not known | it cannot be judged now: not asked yet, the last judgement is older than allowed, this server itself could not ask (no permission for ping, its own resolver failed, its main interface is failing; a switch the tenant's outbound policy does not allow, reason `not_allowed`), or a stored state this program does not know |

* **Why?** Beside a state that is not *Healthy*, in Health's tables, on Configuration changes and on Service checks,
  *Why?* opens a small panel: the reason the server gives, since when, where and when it was judged, and the ways to
  the readings in Health and to the setup of that monitor.
* **There is no fifth state.** "Offline" and "down" do not exist as states in the program (verified: no code path can
  produce them, and a test scans the wording).
* **No data is *Not known*, never "offline".** Something that nothing monitors (health switched off for a switch, a
  disabled check, a switch whose watch is off) is *Not known* and is shown in grey as "Not monitored"; that is never an
  item of *Needs attention*. Something switched on that has not been judged yet is *Not known* as well.
* **A judgement that is too old is *Not known*.** After three intervals (a check: three intervals plus its timeout) the
  last state is no longer shown as current, so a stopped job or a standby that took over never shows an old "Healthy".
  A judgement dated further ahead of this server's clock than that age (at least 10 minutes) is *Not known*
  too: the clock was stepped back after it was made (see "When the server's clock is stepped back" in
  [switches.md](switches.md)), and it says nothing about now.
* **When something is *Not reachable*, what hangs below it is not judged meanwhile.** The ports of a switch that cannot be
  read are folded into one item, "Loss of monitoring", not listed as faults of their own.
* **"This server cannot check" is not "Not reachable".** The first means no question left this server (for example it is
  not allowed to send a ping): *Not known*. The second means a question was sent and nothing came back.
* **The state is the same everywhere.** An unknown stored value reads as *Not known*, never as *Healthy*.

## The Health page

Health answers one question: can DENIS see, record and tell you? What is wrong on your network itself (an incident, a
link that went down, a check that fails) is under **Needs attention** on the Dashboard; each of the two pages carries
one line that points to the other. From 4.6.0 the page has five parts, always in this order:

1. **The verdict**: "Everything DENIS needs is working." or the number of problems and notes, and when Health was read.
2. **Problems** (`#health/problems`), only when there is one, in groups: *Network sign-ins*, *Service checks*,
   *Configuration changes*, *Switches* and *DENIS itself* (everything else, disk and backups included). A **Problem**
   needs a look; a **Note** is housekeeping and does not turn the menu badge red. Each one has its way there, for
   example *Open Sign-ins*, which opens Network → Sign-ins on its Setup tab. From 4.7.0 the list has the shape of
   Needs attention: one line per item (click the sentence to read all of it), at most three lines per group with
   **Show all**, and two buttons above the groups, **Problems** and **Notes**, that show or hide each kind. While there
   is a problem the notes are hidden until you press **Notes**; the line next to the buttons says how many are not shown.
3. **Monitoring** (`#health/monitoring`): one row per function, also for one that is off: *Capture*, *Switch readings*,
   *Service checks*, *Network sign-ins*, *Configuration changes* and *Syslog input*, each with its state in words and one line. A function
   that is off says **Off** in grey with **Set up**: off is a decision, not a fault. A row opens to that function's
   detailed table (`#health/capture`, `#health/switches`, `#health/checks`, `#health/sign-ins`, `#health/config`,
   `#health/syslog-in`); a
   row whose function cannot work (a switch not reachable from this server, a receiver that cannot listen) opens by itself.
4. **This server** (`#health/server`): version, database, free disk, backups, packets dropped, the last network scan;
   the optional recording (east-west traffic, passive DNS, the internet connection watch, the shipped lists) with where
   each one is set; *What DENIS cannot see* (one line while there is nothing to report, open by itself when there is)
   and *Detection rules*.
5. **Background work** (`#health/jobs`): periodic jobs, services and supervised tasks (open by itself when one has an
   error), what is in the database, and this console's own status line.

The page is read again every minute while it is open. What you opened stays open and the page does not move.

No table on the page scrolls sideways. When a table does not fit the width of the screen, its least important columns
are left out first (for the switch readings: processor, memory, ports sampled, then the other figures), and a line under
the table names the columns that are not shown; on a wider screen they come back. On a phone each row of a table is a
short card: the name on the first line, the main values on the second.

## The computer's own figures (4.8.0)

DENIS reads how the computer it runs on is doing, from the files Linux offers to any user (`/proc` and `/sys`). It
needs no extra rights, writes nothing and sends nothing. The newest reading is kept in memory and every caller gets
that one; a request never makes DENIS read the machine. An administrator of the whole installation reads it with
`GET /api/host/figures` (an API token never does; a tenant's console answers `404` with the code `not_available_here`;
the first second after a start the answer is `503` with `host_figures_not_ready`).

What it holds, and where it comes from:

* **Processor**: busy percent of the whole computer, of each logical CPU and of the busiest one (from two readings, so
  the first reading has none); the load average; on an Intel hybrid processor which CPUs are *performance* and which are
  *efficiency* (`/sys/devices/cpu_core` and `cpu_atom`; elsewhere "not offered", never guessed from frequencies); the
  frequency of each CPU; and whether the kernel limited the frequency (its throttle counts, Intel only).
* **DENIS itself**: its CPU (100 is one whole CPU), resident and peak memory, threads, and the CPUs it may use.
* **Memory**: total, available, swap in use, and the pages swapped in and out per second.
* **Free space** of the database folder and of the backup folder (one row when both are on one file system).
* **Uptime** of the computer and of the DENIS process, separately.
* **Temperatures and fans** where `hwmon` or the thermal zones offer them (processor, each NVMe disk); many small
  computers offer no fan.
* **Time synchronisation**: whether the clock is synchronised, read from the kernel without rights (with the estimated
  error), else from the time service's marker file.
* **Network interfaces**: link, speed, duplex, driver and MTU (not `lo`), at most 64, real adapters first; and the
  card's own counters as rates: `card_rx_per_s` (frames the card received, `statistics/rx_packets`, whether or not
  DENIS read them) and `card_dropped_per_s` (`rx_dropped`, `rx_missed_errors` and `rx_fifo_errors` together, those the
  driver offers). A counter that went back (the driver was reloaded) gives `first_sample`, never a negative rate.
* **Environment**: operating system and version, kernel, processor model, memory total, the host name and the machine
  (vendor and product from `/sys/class/dmi/id`, never a serial number; placeholders such as "To Be Filled By O.E.M." are
  no name; `container` in a container). `scope` says whether the figures describe a `host`, a `virtual_machine` or a
  `container`.
* **Restart wanted** (`reboot_wanted`): `/run/reboot-required` exists. That file is kept by the package tools of Debian
  and Ubuntu; on a system without a package database of theirs the figure says `not_offered` (best guess: such systems do
  not keep the file), in a container `container`.
* **The chart series** holds the last 120 readings (10 minutes): the whole computer's and the busiest CPU's busy percent,
  and DENIS's capture as `packets_per_s` and `losses_per_s` (frames received, and frames dropped by the kernel or the
  interface, per second: the counters Health shows). The two capture lists are left out while any point of the 10
  minutes has no such rate (the capture restarted, DENIS has no capture), so the console then draws its own.

### Problems of the computer in Health (4.8.0)

Five problems are judged from these figures and listed among Health's warnings for everyone who reads Health (the
figures themselves stay for administrators of the whole installation). Each is raised and cleared by the same rule on
every reading, every 5 seconds: there is no latch, and the first reading that does not fit clears it.

| Code | Raised while | Level |
|---|---|---|
| `host_clock_unsynchronised` | the clock said "not synchronised" in every reading of the last 15 minutes (a reading that cannot tell starts the count again), and the computer has run for more than 15 minutes | problem |
| `host_capture_not_reading` | on a capture interface, for 3 minutes in a row: the link is up, the card's `rx_packets` grew, the capture socket's own receive counter grew (frames that passed DENIS's kernel filter), DENIS read no frame on it, and DENIS did not wait on a full queue (neither that interface's workers nor any other producer); a gap of more than 90 seconds between two readings starts the count again | problem |
| `host_swap_pressure` | swap-out above 0 pages a second in every reading of the last 5 minutes, and DENIS's own memory grew by more than 10 % over the last 10 minutes | problem |
| `host_backup_space_low` | the backups are on another file system than the database, and it has under 1 GB or under 10 % free (the limit of the database disk's warning) | problem |
| `host_restart_wanted` | `/run/reboot-required` exists | advisory |

When nothing has been read for 90 seconds (a disk of the backups that does not answer can hold the reading), these five
are no longer judged from the old figures; Health says so with `host_figures_old` instead (4.10.1).

`host_clock_unsynchronised` reads the kernel's own flag (`adjtimex`). A virtual machine whose clock is set by the
hypervisor's tools (Hyper-V time synchronisation, VMware Tools) without an NTP service may keep that flag although its
time is right (best guess, from how those tools set the clock); the warning says "the kernel reports", and on such a
machine compare the time with another source before you switch NTP on, so the two do not fight.

`host_capture_not_reading` uses the same rule as the host helper's guarded automatic restart ("capture is stuck", one
function, `src/host/stuck.rs`), so Health and the guard never disagree. It does not replace the warning that the capture
is not running at all. A quiet line (the card counts no frames either) is never this problem, and neither is a line whose frames DENIS's own
kernel filter leaves out on purpose (IPv6 without `--ipv6`, GOOSE or Sampled Values while their switches are off, most
traffic while flows are off): there the socket receives nothing, and a restart would change nothing. That the socket's
counter counts only frames that passed the filter is a best guess from the kernel's code, not yet checked on a running
Linux computer. Temperature, throttling, a
busy processor, the load average and swap that is merely in use are shown, not judged. The memory these rules keep is
bounded: two times, at most 121 readings of DENIS's memory, and one small state per capture interface (at most 64). The
"for" time of the clock and of a stuck capture is what DENIS saw since it started, so it is at least that long.

Documented rules; verified against fixed readings in the tests, not yet on a running Linux computer.

Every figure is `{"available": true, "value": ...}` or `{"available": false, "why": ...}`; a figure that cannot be
measured is never a zero. The reasons: `not_linux` (the collector reads Linux files only; on another system every
figure says this), `not_offered` (the file does not exist: no sensor, no driver support, an older kernel),
`needs_rights` (the file exists and this user may not read it), `cannot_tell` (the text did not parse; the service log
names the file once), `container`, `first_sample` (a rate needs two readings) and `no_link`.

Two rules about adapters. **An interface with no link has no speed**: a driver keeps showing its last or default figure
(an `r8152` USB adapter without a cable still says 10 Mb/s), so the speed and duplex are given only while the link is up
and the answer says `no_link`; an interface that is switched off says `admin_down`. **A speed that the driver reports as
a fixed figure** is marked `speed_basis: "reported_by_driver"` (not negotiated): USB network class adapters such as
`cdc_ncm`, `cdc_ether` and `rndis_host` (a `cdc_ncm` adapter shows 1000 Mb/s half duplex whatever the real link),
the adapters of a virtual machine, virtual devices without a `device` of their own, and half duplex at 1000 Mb/s or
more, which does not exist as a negotiated link. Any other speed is `negotiated` (best guess: the files do not say
whether auto-negotiation is on).

**In a container** the processor figures are the host's (`cpu.scope` is `host`) and `cpu.limit_cores` gives the
container's own CPU limit when it has one. Memory is measured against the container's memory limit (`memory.scope` is
`cgroup_limit`; swap says `container`); without a limit it is the host's (`memory.scope` is `host`). Temperatures,
fans, frequencies and throttling describe the host and say `container`.

Documented kernel files; verified only against recorded trees in the tests, not yet on a running Linux computer.

### Where the console shows them (4.8.0)

An administrator of the whole installation sees the figures in two places. Anyone else sees nothing of them, and an installation that
has no collector (a tenant's console) says so in one line instead of showing a panel.

**Health, This server, "This computer"** (read again every 10 seconds while Health is open, and with the minute's read):

* Cards: processor busy (with the busiest CPU, the load average, DENIS's own share of one CPU, and a note when the kernel
  limited the frequency since the last reading), memory in use, swap in use, free space (one card for the database and
  the backups, or one each), how long the computer has run and how long DENIS has run (kept apart), the temperature (the hottest sensor),
  and whether the clock is synchronised.
* One chart of the last 10 minutes with three bands on one time axis: *Packets per second* (line), *Busiest CPU* in
  percent (line, fixed 0 to 100) and *Packets lost per second* (bars, only where above zero). Each band has its own
  scale and its current value; there is no second axis. One sentence under the chart reads it ("No packet was lost in the
  last 10 minutes." or "Packets were lost for 10 s, 2 min ago. The busiest CPU was at 97 % then. One CPU was the limit, not
  the whole computer."), because losses next to the busiest CPU is the question the shared axis answers. A server that
  fills `series.packets_per_s` and `series.losses_per_s` makes the chart full when the page opens; an older server does
  not, and the page then draws those two bands from the counters Health already reads (frames received, and frames
  dropped by DENIS's capture or by the network card), taken while the page is open, so they start empty and fill in. A
  restart, a removed interface or a gap of more than a minute and a half ends the line; it never draws a spike.
* *CPU per core* is followed by one line, "DENIS may use: CPU 0 to 15 (all).", from the CPUs the process may run on.
* *CPU per core*: one row per logical CPU with its busy percent (a core at 90 % or more is marked, and the number is
  always written), its frequency where offered, and **P** or **E** for performance and efficiency cores where the
  kernel says which. Where it does not, no letters are guessed and the reason is written once.
* *Network interfaces*: the interfaces DENIS captures on first (link, speed, driver, when the last frame came, **Card
  receives**, **DENIS reads** and **Not read**, all in frames per second), the others in a fold. An interface **with no
  link shows "No link"**, never a speed. A speed that the driver reports as a fixed figure is written **"(reported by the
  driver)"**, and a line under the table says that it does not tell what was negotiated. Under a captured interface one of
  two sentences appears when it applies: **a quiet line** (the card counts no frames either; never a fault) or **the card
  counts frames that DENIS does not read** (the fault: the capture on that interface may be stuck). The two counters are
  read a moment apart, so a small difference is not a fault. The two columns appear only when the server has the card's
  counter (`interfaces[].card_rx_per_s`).
* *Load per capture worker*: interface, worker, frames per second, its CPU ("38 % of one CPU") and whether it waited for
  the analysis ("waiting now", "waited 6 times since the start" or "no"). It is shown only when an interface has more than
  one worker.
* The temperature card says in a second line whether the processor slowed itself down since the last reading.

Every figure that is not available shows its reason in words instead of a number, never a zero: the reasons are those of
the table above (*Only on Linux*, *This computer does not offer it*, *This computer does not let DENIS read it*,
*DENIS could not read it*, *Not shown inside a container*, *Measuring*). In the first second after a start the panel says that the
figures are not ready yet and tries again. In a virtual machine or a container a line says what the figures describe.

**Settings, This computer**: the operating system and version, the kernel, the processor and the number of
logical CPUs, the installed memory, whether DENIS runs on a computer, a virtual machine or a container, the network
adapters with their drivers, and a list of the figures this computer does not offer, each with its reason. It is
read when the page is opened.

Verified against recorded trees in the tests of the console (`tools/host-panel-test.mjs`); not yet looked at on a running
Linux computer with a real browser.

## Health warnings that point at data you cannot see

The **Health** page lists problems first, in plain words, and `denis_health_warnings` counts them. A part of the
database that cannot be read while the page is built is said ("Part of the database could not be read for this page"),
never shown as "nothing wrong"; from 4.6.2 this covers every read of the page. When the enforcement actions cannot be
read the page says that DENIS cannot tell whether ports are disabled or actions are overdue or failed to be removed, and
when the notification channels cannot be read it says so too. These are the ones that mean DENIS is working but part
of what it should see is missing:

| Warning says | Meaning and what to do |
|---|---|
| The packet parser crashed on N packets | The parser caught a panic on a packet, skipped it and carried on, so that packet was not analysed. An unusual or deliberately malformed packet may be getting past detection. Keep the service log and report it; restarting does not remove the cause. |
| Remote agents are sending records with a time DENIS cannot trust | An agent's clock is more than 1 hour ahead of the master, or its records are more than 7 days old; those records are dropped. The warning names each agent, how many records were dropped and when. Set the time on that machine (switch NTP on); it is accepted again. Shown while a drop happened in the last hour. |
| Some switches gave back only part of their SNMP tables | A table was too large to read within the safety limits (rows, time or bytes). Ports, MAC addresses or neighbours may be missing from the topology, so a device can look unplugged. The switch card shows "Incomplete data" and names the tables. |
| The capture's signal buffer was full N times | More ARP and DHCP signals arrived between two checks than the buffer holds (for example a DHCP flood or a sweep). Address conflicts and forged ARP or DHCP servers are kept ahead of routine requests, so what was dropped was mostly routine. |
| Packet capture had to wait N times | The queue of observations waiting to be stored filled up, so the capture stopped reading packets for a moment and the network card may have dropped some. The database or disk is too slow: see [When the database cannot keep up](#when-the-database-cannot-keep-up). Shown for an hour. |
| N traffic windows were dropped | Ten-second traffic summaries were thrown away because the part that stores traffic was behind; those flows are missing from the traffic views. Same cause and same section. Shown for an hour. |
| No backup is made: the place for backups on another disk cannot be used (4.10.0) | The disk chosen with `denis storage backups --to` is not mounted, is read-only, or holds the folder of another installation; change the place in Settings, Data, Storage and disks if the disk is gone. The warning names the cause (`storage_not_mounted`, `storage_read_only`, `storage_marker_mismatch`). DENIS runs on and writes no backup elsewhere. See [Backups on another disk](#backups-on-another-disk-4100-experimental). |
| The disk that holds DENIS's data is read-only now (4.10.0) | The disk the data was moved to (`denis storage move`) became read-only while DENIS runs, often after an error of the disk. Nothing is saved. Code `storage_read_only`. See [Keeping the data on another disk](#keeping-the-data-on-another-disk-denis-storage-4100-experimental). |
| N notifications could not be delivered in the last hour | The receiver refused them, or the alert was too old by the time it could be sent. They are given up on, listed under Settings → Notifications → Deliveries, and can be sent again from there. |
| Notifications for a channel have been waiting for N | A channel's oldest message has waited more than 15 minutes because the receiver cannot be reached or does not accept it. They are sent again automatically. |
| N notifications were not queued because too many were waiting | A channel that has been down for a long time reached 1,000 waiting messages (20,000 for all channels); the alerts are still in the console. |
| Agent reports (a service line) | Agents are enrolled but none has reported for 6 hours. Advisory. The demo's two sites do not count. |
| Saving devices and sightings (or east-west connections, or passive DNS names) to the database failed N times | A database write failed within the last 15 minutes: what was seen then is not saved. Check the free disk space and the database (on PostgreSQL: is the primary accepting writes?); the service log names the error. While writes fail, the **Database writes** service line is judged from the last flush that came with no new failure. |
| The last backup needed *time* to copy the database, and the database's write-ahead log … grew to *size* meanwhile (4.5.4) | Advisory, SQLite. The last backup since DENIS started took 10 minutes or more, or the `denis.db-wal` file reached 1 GiB while it ran. Recording went on during the copy; the log is folded back in after it. Check the free disk space: the log needs that room during every backup. Shown until DENIS restarts or the next backup is quick and small. |
| These tenants could not be loaded when DENIS started and are not running (4.6.1) | An MSP master with tenants: a tenant whose database or settings could not be opened at the start is not running, and its console and agents get HTTP 503 until DENIS is restarted. The log says why for each one (code `tenants_not_loaded`). |
| These suspended tenants are not running, because their database file is missing (4.10.1) | A suspended tenant is loaded at the start, so that its timed enforcement actions still end. When its database file is not there DENIS does not make an empty one in its place: put the file back, or connect the disk it is on, and restart DENIS (code `tenant_database_missing`). If the data is gone for good, `denis tenant resume <id>` and a restart begin with an empty database. |
| DENIS could not create its control store … when it started (4.9.0, code `control_store_not_durable`) | `control.db` could not be created in the data directory at the start (a folder DENIS may not write, its permissions). DENIS runs on, but every change to operators, MSP customers, tenants and the MSP signing key is refused (`503 control_store_not_durable`) instead of being kept in memory until the next restart. Give the DENIS service write access to its data directory and restart DENIS. See [Multi-tenancy](multi-tenancy.md#msp-operator-accounts). |
| Industrial decoding is switched off on this collector (4.6.2) | A note, not a problem: someone switched it off under *Settings → Capture → Network interface → Advanced → Industrial protocols* or started DENIS with `--industrial-decoding=false`. Industrial protocols are not decoded and the industrial rules see nothing new; traffic accounting, LLDP and CDP are not affected. The note links to the setting and goes away as soon as decoding is on again (code `industrial_decoding_off`; `/metrics` `denis_industrial_decoding 0`). |
| The database's write-ahead log … is *size* (4.5.4) | Advisory, SQLite. `denis.db-wal` is 1 GiB or more now. It is folded back in when nothing reads an older state of the database; if it stays this large, look for a program that keeps the database open (another `denis` command, a copy or backup tool) and check the free disk space. |
| Part of the database could not be read for this page | The Health page could not read the database statistics or the backup settings. It still shows everything else; the figures that need the database are empty. |
| *Job*: the last N attempts failed | A periodic job (Findings, Posture samples, Scheduled reports, Service probe, Tenant limits from the control store, Maintenance setting for notifications; advisory for Vulnerability data, the GeoIP database update, the Entra ID and Intune import, the vulnerability scanner import and, since 4.5, the Active Directory, Jamf Pro, Microsoft Defender, AWS, Azure and Google Cloud imports) failed three times in a row. What it keeps up to date is from its last completed run. The error is in the warning and under **Background work**. |
| The rule *X* is switched on but this version of DENIS cannot run it (4.10.1) | The rule was saved by another version or changed outside the console, and its conditions are not valid here. It raises nothing. Open it under Rules, correct what the editor names and save it, or switch it off. |
| The list of hardware addresses marked as used by more than one device cannot be read (4.10.1) | The stored setting is damaged or the database did not answer. DENIS cannot tell which hardware addresses are shared, so it refuses every action that names a device by its hardware address. An action on a switch port or an address still works. If the warning stays while the database works, restore the setting from a backup. |
| The stored copy of a threat list cannot be read (4.10.1) | The stored list is damaged. DENIS matches nothing against that list; the other lists keep working. Refresh it under Settings, Data, Threat list sources. DENIS also fetches it again by itself at the next look, every 6 hours. |
| The learning period of the whole network has been paused for … (4.10.1, code `learning_paused`) | Somebody paused *Restart learning mode* on the Rules page. A pause stops the countdown, not the silence: DENIS raises no alert for any device until a person continues or ends the period. After 7 days the Dashboard's *Needs attention* list says it too. |
| The background job *X* failed N times in a row (4.5) | One of the jobs that reconcile work items or merge joined devices keeps failing. The error is in the warning; the service log has more. |
| The background job *X* has been running for … without finishing (4.10.1) | One run of a background job has taken more than six hours, so the job does not start again. The service log names what it was doing last; a restart of the DENIS service starts it afresh. |
| Passkeys are off on this console / The stored passkeys were made for *old* (4.5) | Said at start and kept on the page: the sign-in policy asks for passkeys but passkeys cannot be used on this start (no `--public-url`, or a new public address). Accounts limited to passkeys sign in with their password until passkeys work again; `denis user reset-passkeys <name>` removes an account's old passkeys. Since 4.7.0 also when the passkey policy is off but the *second step required* policy covers accounts whose only second step is a passkey (no authenticator app on): they sign in with their password alone while passkeys are off. An account whose authenticator app cannot be read is counted too (DENIS cannot tell that it has one). A notice only; sign-in behaves as before. |
| This database is older than the one this installation last ran (4.5) | A restore from an older copy was detected at start (see above). Shown for 30 days. |
| The standby *host* runs DENIS *version* … (4.5) | The standby of a PostgreSQL pair cannot open the database's schema and would not take over. Update it. |
| The export to *target* has not worked for *age* / The saved SIEM export settings do not pass this version's checks (4.5) | The SIEM or OpenObserve export has failed for 15 minutes, or its saved settings fail a check of this version (the export keeps running as configured). |
| The saved SIEM export settings cannot be read (4.11.0) | DENIS cannot read what is stored, so nothing is sent. This is shown at once, also when the export was off. Enter the settings again and save them. |
| The local TLS authority in *dir* cannot be read (4.5) | `ca.pem`/`ca.key` are there but do not open; they are not replaced on their own (agents pin them). Restore them, or delete both to make a new one. |
| N devices were deleted from the database while discovery still had them / N devices … were removed (4.5, advisory) | The live inventory dropped rows the database no longer had, or the aging pass of a nearly full site removed devices nothing referred to. Seen again, they come back as new devices. |
| Reports of these agents went missing / Remote agents dropped N flow records / Two collectors report as the same agent (4.5) | A gap in an agent's report sequence (from 4.5.4 read from the batch ledger, so a restart of the master does not clear it; shown for a day, with the number of reports and the age of the last gap), records its full buffers pushed out while the master could not take them, or two processes with one agent id (a cloned machine). |
| Reports of these sites were interrupted on this master / failed every time and were set aside / were refused by this master (4.5.4) | A part or all of a report a remote site sent is not in this database. Each warning names the sites with a count and the age of the newest case, for a day; **Sites** lists every case of the last 7 days with its time span and reason. See [Gaps in what a remote site reported](#gaps-in-what-a-remote-site-reported). |
| DENIS could not read these switches from this server for N readings in a row (4.6.0) | Three or more attempts in a row to read a switch that is switched on failed. This server gets no answer; that does not say the switch is down. Check the address, the SNMP credentials and the route from this server ([Troubleshooting](troubleshooting.md)). |
| The stored address of these integrations contains a user name or password: … (4.10.0, code `address_with_credentials`) | The integration was saved before DENIS refused such an address. It keeps working. Open each one in *Settings*: the address is shown without that part. Enter the credentials in the fields made for them, save, and change that password, because earlier backups and copies may contain it. |
| N actions made by DENIS through a route it no longer uses have no end time (4.7.0, code `nac_no_end`) | Two kinds of record that no job ends: the expiry and the reconcile job leave them, so only a person can. Switch ports the first port control (4.0 and 4.1) switched off, and blocks made through a connector's own Block request (up to 4.6, marked "Old Block request" in the list). The note counts the records still in force, by kind and by connector. Release port actions under *Network* → *Response* → *Currently blocked by DENIS*; where DENIS can no longer do that (the switch was removed, has no write credential or another address, or the port was renamed) close the record with *Resolved by hand*. Blocks of the old Block request are released on the device by hand since 4.9.0, then closed with *Resolved by hand*. The note just before it in the list, "N enforcement actions by DENIS are in force" (code `nac_ports_disabled`), counts every action in force of every kind and ends when each one ends. |
| Record N: DENIS cannot release / no longer releases / does not release the block of … made through … by an old Block request (4.9.0, codes `nac_old_row_manual_release`, `nac_old_row_connector_gone`, `nac_old_row_no_target` and `nac_old_row_other_destination`) | One warning per record (at most ten) that the start-up check of 4.9.0 found still in force and that DENIS does not release: since 4.9.0 it releases none of them (`nac_old_row_manual_release`; UniFi client blocks are turned into ordinary actions instead), and it names three cases on their own: its connector was removed or is of a kind this version does not know (`nac_old_row_connector_gone`), the record does not say what was blocked (`nac_old_row_no_target`), or a UniFi record names another controller or site than the connector does now, or does not say which (`nac_old_row_other_destination`: remove the block on the controller and site where it was made). Remove the block on the device by hand (the entry DENIS made has a name or comment beginning with `DENIS`), then close the record under *Network* → *Response* → *Currently blocked by DENIS* with *Resolved by hand* (the password, a reason and the tick). The warning goes when the record is closed. See [Actions with no end time](enforcement.md#actions-with-no-end-time-470). |
| Switch readings are late (4.6.0) | The newest scheduled reading of a switch started more than two intervals after it was due. The switches are read one after another, so a slow or silent switch delays the others. |
| The traffic counters of … were left out of some readings (4.6.0) | In at least 3 of the last 12 readings of a switch the counters took longer than their 5 seconds and were skipped. The port list and the topology were still read. |
| … offers no traffic counters DENIS can use (4.6.0) | Port health is on, and the newest reading of the switch found no byte counter at all (neither 64-bit nor 32-bit). A port whose only counters are 32-bit ones, too small for its speed at this interval, says "Not offered by this switch" in its own row without this warning. |
| … is not read: *reason* (4.6.0) | The newest attempt, from the last interval, was not allowed by a policy of this installation (the tenant's outbound policy). |
| Service checks (4.6.0, codes `checks_job_stalled`, `checks_late`, `checks_icmp_not_permitted`, `checks_store_failing`; advice: `checks_passive_only`, `checks_near_limit`) | The job has not finished a pass for minutes; checks are running late; this server may not send ping (give the service `CAP_NET_RAW` or set `net.ipv4.ping_group_range`); the checks cannot be read from the database; this server was started passive-only; 90 or more of at most 100 checks are listed. Each is explained in [Service checks](service-checks.md#health-warnings-of-service-checks). |
| Configuration changes (4.6.0, codes `config_partial`, `config_read_failing`; advice: `config_not_supported`) | Only part of a switch's configuration time stamps could be read; they could not be read for more than 3 readings; the switch offers none. Nothing is compared that was not read. See [Configuration changes](config-changes.md#health-warnings-and-states). |

These Health rows are produced by the checks and the configuration watch themselves and shown on the Health page as in
the console; their codes do not change. The other warnings new in 4.6.0 carry a stable `code` too (since the 4.6.0
review): `switch_unreadable`, `switch_reads_late`, `switch_counters_skipped`, `switch_counters_not_offered`,
`switch_not_allowed`, `db_migrated_without_copy`, `backup_copy_heavy`, `db_wal_large`, `east_west_capped`,
`passive_dns_capped`, `flows_unchecked`, `nac_unlisted_moves`, `nac_ports_disabled`, `nac_no_end` (4.7.0), `nac_old_row_connector_gone` and `nac_old_row_no_target` (4.9.0), `nac_plain_credentials`,
`nac_invalid_config`, `address_with_credentials`, `msp_mirror_not_sending` and `storage_read_only` (4.10.0), `agent_batch_interrupted`, `agent_batch_set_aside`, `agent_batch_refused`,
`agent_batches_dropped`, `agent_batches_lost`. The problems of the computer (4.8.0) are `host_clock_unsynchronised`,
`host_capture_not_reading`, `host_swap_pressure`, `host_backup_space_low`, `host_restart_wanted` (advice) and `host_figures_old` (4.10.1); see
[Problems of the computer in Health](#problems-of-the-computer-in-health-480). A script matches the code, never the
sentence.

A person who may read only some sites sees the warnings that name agents (reports that went missing, were interrupted,
set aside, refused or given up at the site, dropped flow records, two collectors as one agent) only for those sites;
the others are left out, not counted. The count of enforcement state changes outside DENIS's state table is shown on
the Health page, not counted for the menu badge.

**State tables.** Each status DENIS keeps (an enforcement action, the update marker, an Autopilot proposal, an identity
suggestion, a notice's sending, a work item, a tenant, a message in the delivery queue) has its allowed changes in one
table. Since 4.7.0 an enforcement action is not moved forward by a change
its table does not list: nothing is written and the log says so with the code `unlisted_move`. A release, an expiry
or a check that finds the change gone is never refused; when it is not in the table it is written, marked in the
action's state log and counted on the Health page as before. Since 4.10.1 Autopilot proposals, identity suggestions,
notices, work items and tenants follow the same rule: a change their table does not list is refused and logged with
that code. The update marker is the exception: an unlisted change is written and logged as an `error`, because a
refusal there could stop an update or a return to the earlier version half way. To look: `grep unlisted_move` in the
service log (`journalctl -u denis` on Linux). A message in the delivery queue was already moved only along its table by the database statements
themselves; since 4.7.0 a message being sent can be given up on only by the node that is sending it (in a pair, a node
whose claim was taken over by the other can no longer end the other's send).

**Background work** (at the bottom of the Health page, folded) lists each periodic job with its last completed run,
its last attempt and the last error; each service line with its status and last good time; and each supervised task
with its state, restarts and last error. The periodic jobs keep their record in the database (`jobrun.<job>` settings),
so it survives a restart. When the Health page itself cannot be read (`/api/system` fails), the page says "Health could
not be read" with the reason and the menu badge shows **!**, instead of keeping the last good page.

These warnings clear when the cause stops. A restart clears the counters (not the cause).

## Reading switches (port health, 4.6.0)

Port health is Experimental; what it reads and shows is in [Switches](switches.md#port-health-traffic-errors-and-restarts-experimental-460).
For the person who runs DENIS:

* **The Health table *Switch readings*** has one row per switch in the list: its port health (on, off, or not decided
  for a switch from before 4.6.0), the last reading and the last good one, how late the newest scheduled reading
  started, failures in a row, the time it took, what became of the counters (read, partly, skipped, not offered, not
  due yet, off), the ports sampled, and the last 24 hours (failed, skipped, not allowed). It is built from one row per
  attempt to read a switch (table `switch_polls`), written for every switch with port health on or off. It says how
  this server is doing at reading the switch, never whether the switch works.
* **The read budget.** The switches are read one after another, one lock per switch (a port action's re-read waits on
  the same lock). The counters are read inside the switch's reading, right after its port list, with a time limit of
  5 seconds for all of them and one retry per request; when it runs out the counters are "skipped" for that reading and
  the rest of the switch is read as always. They are read only when a port's last measurement is at least 4 minutes old,
  so a **Read now** right after a scheduled reading, or an interval of 60 seconds, adds no second measurement. The
  5 seconds and the 4 minutes are fixed in 4.6.0.
* **Backoff.** A switch that failed three scheduled readings in a row is read only every second interval until a
  reading succeeds; a successful **Read now** puts it back on the normal schedule at once. A reading that the tenant's
  outbound policy does not allow writes at most one "not allowed" row per interval.
* **High availability.** Only the active node reads switches; a node that loses its lease while a switch answers writes
  nothing of that reading.
* **Extra reads (4.6.0).** With port health on, a reading also asks for the processor, memory and PoE figures, and with
  a Cisco switch's configuration watch on, for three time stamps. They run in a phase of their own with a 3-second limit
  that lies inside the time the counters already had (so the per-switch lock is held no longer than before), one retry
  per request, and each table cut at 256 rows. When the counters used their whole time the extras are skipped for that
  reading ("not known", never 0 %). They never fail the reading. See [Switches](switches.md#device-figures-processor-memory-running-time-460).
* **The hourly roll-up** runs in the hourly retention cycle on the active node, at most 48 hours per switch per pass.
  A failure is written to the log and tried again the next hour; the raw samples it covers are kept until it succeeds.
  When stored hours (of ports or of service checks) are newer than this computer's clock, a line in the log says to check
  the clock, and the roll-up goes on from the newest hour before the clock. Of the newer hours, those whose raw samples are
  still kept are removed and summed again when their time comes; the others stay, so a clock that is behind loses no history.
* **Metrics**: `denis_switch_read_fail_streak` and `denis_switch_read_lag_seconds`, see
  [Monitoring DENIS itself](#monitoring-denis-itself-prometheus).
* **Backup and restore.** The tables of port health (`port_samples`, `port_last`, `switch_polls`,
  `infra_conditions`, and since 4.6.0 `port_link_changes`, `poe_ports`, `port_hourly`, `switch_hourly`) are part of the database and of every backup; they hold no credential (the error text of a
  reading is stored free of secrets). The SNMP communities and SNMPv3 passwords are left out of backups like the other
  integration secrets: after a restore, enter them again, or the readings of those switches fail and "cannot be read"
  opens after three of them (best guess of what an operator sees; not tried). The restored history ends at the time of
  the backup: when the hole is longer than three intervals (at least an hour), the first reading after the restore shows
  "Not known: too long since the reading before" instead of an average across it, and the reading after that is
  measured again. The conditions are as they were at the time of the backup and are judged again from the next reading.
* **Erase all data** deletes the four tables with the rest of the inventory; removing a switch from the list deletes its
  rows; the hourly prune keeps the [port history period](#retention).
* **Going back.** Schema V66 keeps the compatibility floor: on SQLite a build that knows the floor but stops at V65
  opens a database with the port health tables as it is and leaves them and their rows alone, so going back is a program swap and the
  history is still there for the next update ([Going back without a restore](updates.md#going-back-without-a-restore-from-460)).
  On PostgreSQL a build below the database's schema number refuses it in 4.6.0 whatever the floor says, and the way back
  is the dump taken before the update. To remove the tables by hand, see [Rolling back V66](#rolling-back-v66) and, for the later tables, [V68](#rolling-back-v68).

## Service checks and configuration changes (4.6.0, experimental)

Both are Experimental and off until an administrator adds a check or switches the watch on for a switch. What they do is in
[Service checks](service-checks.md) and [Configuration changes](config-changes.md). For the person who runs DENIS:

* **High availability.** Only the active node runs checks, reads the switches and raises their notices. A result that
  arrives after a node lost its lease is dropped, not written.
* **Passive-only.** A server started with `--passive-only` runs no checks (Health says so); it still reads a switch that
  an administrator configured, and that read carries the configuration time stamps when the watch is on.
* **What a check sends.** Only to the targets listed, from this server's own addresses, see
  [Security](security.md#service-checks-460-experimental). Plan a firewall rule for ICMP, the listed TCP ports and DNS
  from this server if you filter outbound traffic.
* **Backup and restore.** The tables of checks (`check_runs`, `check_state`, `check_hourly`) and of configuration changes
  (`config_state`, `config_events`) are part of the database and of every backup. The list of checks is a setting
  (`checks.list`) and is part of the settings; the industrial setting is `checks.ot_policy`. No password, secret or
  configuration is in any of them. After a restore the checks run again from their next due time, and the first reading
  of a switch's configuration after a restore is a first one again (it makes no event).
* **Erase all data** deletes the tables of both; removing a check or a switch deletes its rows.
* **Going back.** Schemas V68, V69, V70, V71 and V72 keep the compatibility floor: a 4.6.0 build that does not know them
  uses such a database as it is and leaves the new tables, columns and indexes alone (see [Going back without a restore](updates.md#going-back-without-a-restore-from-460)).
  To remove them by hand: [V72](#rolling-back-v72), [V71](#rolling-back-v71), [V70](#rolling-back-v70), [V69](#rolling-back-v69), [V68](#rolling-back-v68).

## Is it your connection, or is it DENIS?

The icon button next to **Scan now**, in the header, opens a 10-20 second **connection stability
test** — not a speed test. It measures packet loss, jitter and latency over two legs at once: this
browser's own connection to DENIS, and DENIS's own connection to your gateway or a public resolver
(your choice, under the test's own settings — pick "gateway only" on a network with no internet
access). Because both legs are measured, the result can say *which side* was unstable, not just that
something was.

The result rates the connection separately for web browsing, a video call, and 1080p/4K streaming —
each has a different tolerance for loss and jitter, so one is often fine while another is borderline
or poor, each with the specific number that tripped it. It also says whether DENIS's own recent
network activity (a sweep or scan) overlapped the test and made things measurably worse, had no
effect, or was not running at all (a sweep that was already running when the test began counts too) — the question this feature exists to answer. Every result is
saved and shown on the **Health** page with a short history, so a pattern across tests (a sweep
always correlating with trouble, say) becomes visible over time.

## Tracking a fix: work items

A finding or a Top-exposures item can be turned into a **work item** (*Track fix…*, from the
device panel or the Findings page): an owner, a status, a due date and notes, and optionally a
linked Jira or ServiceNow ticket (DENIS can create it, or you can link an existing one by hand). When a ticket was filed but
its answer was lost, the next try finds and links that ticket instead of filing a second (from 4.10.1).
DENIS confirms the fix itself, by one of three methods depending on what makes sense for that
finding: rescanning the device, checking that the underlying record is simply gone, or watching
that there has been no further contact matching the problem for a set number of hours (default 24,
an administrator can change it) while the device stays online. A confirmed fix is watched for 30
days and reopens automatically if the problem comes back.

A work item made from an [incident](incidents.md#related-findings)'s *Related findings* remembers which incident it was
tracked from ("From incident #12", a link) and keeps that when the incident is later resolved or ages out; a work item
made from the Findings page or a device panel has none.

## What DENIS does while a feature is off (4.6.2)

A feature that is switched off, or has nothing to work on, does no work in the background beyond a short look now and
then. Measured with a test that runs the background jobs of a new installation (no channel, no switch, no enforcement
action, Autopilot off, no MSP link) for ten simulated minutes: about 420 database accesses instead of about 1,640
(verified by the test `idle_cost_tests`; it fails when a job gets busier again). What you can notice:

| Job | While idle | When it starts working |
|---|---|---|
| Notifications | the waiting notices are still sent; the device list is read only when a channel has new alerts | unchanged |
| Delivery outbox | an empty outbox is looked at once a minute instead of every 5 seconds | at once when DENIS queues a message; a retry that waits keeps the 5 seconds |
| Timed enforcement actions | with no action in the ledger, one read every 30 seconds and no write (4.7.0; every 10 seconds before) | the job is woken when an action gets an end or an earlier one, and sleeps until the earliest end; an action ends within 10 seconds of being due, at most 30 |
| Autopilot (off) | the clean-up runs once an hour instead of every minute | every minute again while a proposal from before is still open, snoozed or approved, so it still ends on time |
| Autopilot phone replies (ntfy) | looked for once a minute while Autopilot is off or no paired ntfy channel approves | every 5 seconds once one does |
| Switch polling | with no switch listed, one read of the list every 30 seconds and a full pass every 10 minutes | a switch saved in the list is read at the next pass |
| MSP link | with no link, or the link off, the link is read every 10 seconds instead of every 2 | a pairing in the console connects at once; one from the command line within 10 seconds |

## How big can one installation be?

Measured on one laptop (8 cores, SQLite, release build, a synthetic site), not on a server and without real browsers, so read it as an order of magnitude:

| Devices in one database | Console users at the same time | Result |
|---|---|---|
| up to 10,000 | up to 4 | comfortable: the 2-second write cycle finishes in under 0.2 s and console pages answer in well under a second |
| up to 1,000 | 16 | comfortable |
| 10,000 | 16 | the write cycle takes up to 1.9 s (the whole cycle) and pages take up to 1.3 s |
| 50,000 | 1 occasional user | the write cycle takes 1.1 s, 1.9 s at worst; with four users it falls behind. Not supported |

These figures are from before 4.10.1, when all work shared one database connection: one slow page (a device list at 50,000
devices takes 0.25 to 0.45 s, a report up to 1.5 s) held up the writes behind it. The engine itself was not the limit. Since
4.10.1 the list and detail reads have their own connection (above), so they no longer hold up the writes; the table was not
measured again. A pool of several read connections is not built (a prototype in the test harness kept the write cycle at 0.3 to
0.4 s with 16 users at 50,000 devices). Separate databases (one per
tenant) have separate connections; several sites in one database were not measured.

**With live capture (4.5.1).** A second set of measurements ran the whole pipeline at once on the same laptop: synthetic traffic of 35,000 frames per second, the detector, the 2-second write cycle and console readers (single runs of 60 seconds on a busy machine, so differences under about 30 % are noise):

| Devices | Console readers | Longest write cycle | Device list (95th percentile) | Memory peak |
|---|---|---|---|---|
| 20,000 | 0 / 4 / 16 | 0.6 / 1.1 / 1.9 s | - / 0.26 / 0.53 s | 0.6 / 1.2 / 1.4 GB |
| 30,000 | 0 / 4 / 16 | 0.9 / 1.2 / 2.3 s | - / 0.35 / 0.79 s | 0.8 / 1.9 / 2.0 GB |

No frame was lost in any of these runs. Before 4.5.1 the longest write cycle at these sizes was 3.3 to 3.9 s, because it waited behind long writes of connections and passive DNS names and behind the detector's periodic save; those now go to the database in small steps. At 149,000 frames per second and at 50,000 devices the same setup was not repeated with 4.5.1 and should be read from the 4.5.0 figures, which stalled there. **Verified up to 30,000 devices at 35,000 frames per second. Read it as the largest size one SQLite installation has been shown to handle on this laptop; beyond that it is not measured.** The readers of this test load the whole device list on every call, as an uncapped console does, and each decode is large: plan on 2 GB or more of memory for 30,000 devices with several people in the console. The console's status and exposure calls, which 4.5.1 reads without decoding every device, stay near 0.1 to 0.3 GB in a separate test of the server alone.

**What this table is, in plain words.** It comes from a synthetic test harness, not from a real network, and the numbers are an orientation, not a promise:

* The traffic is **generated frames handed to the capture worker**. No network card, driver or kernel was involved, so "no frame was lost" means no frame was lost *inside DENIS*. Loss in the kernel or the driver on a real interface is not counted: the harness only has DENIS's own software counters.
* The **DNS observations are injected in front of the detector**, not parsed from packets.
* The **console readers call the store directly, not over HTTP**. There is no web server, TLS, login or browser in their time, so real pages are slower than the figures.
* **"Longest write cycle" is the time of the database write itself** (`FlushPlan::write`, the step that stores the changed devices), not the whole cycle with the detector and the sampling around it.
* Every cell is a **single run of 60 seconds** on one laptop that was doing other things. Differences under about 30 % are noise; do not read one cell against another as a trend.

**PostgreSQL is not a speed-up for one site.** It stays the choice for high availability. Writing a changed device is a
round trip, and PostgreSQL commits once per block: the write cycle (`FlushPlan::write`) hands the changed devices to the store
in blocks of up to 500 (`save_assets_batch`), and PostgreSQL commits each block as one transaction (about 4 ms per
round trip against 0.1 ms on SQLite). The figures that were measured, however, are from **before** this: they were taken
when the write cycle still committed once per device, on the test setup (PostgreSQL in Docker on a laptop, so slower than a native
server): 1.5 s at 10,000 devices with no users, and over the 2-second cycle at 50,000. The block write has **not been
measured again**, so the estimate of about 5,000 devices per site on PostgreSQL is **the old measurement on the old write
path**; it is probably conservative now, and it is unverified on server hardware.

### Gaps in what a remote site reported

A remote agent sends its observations in numbered reports and sends a report again until the master acknowledges it.
From 4.5.4 the master writes one row per report into a ledger (table `agent_batches`): which site, which run and number,
the SHA-256 of the body, the time span its records cover, and **how far the master got with it**. The report itself is
not stored. The ledger is what makes these cases visible and bounded:

| What happened | What the master does | What you see |
|---|---|---|
| The master stopped or failed while it applied a report (a crash, a restart, a database error) | The agent sends the report again. The master carries on behind the last part it had started. The part that was started when it stopped is **not applied again** (it cannot tell whether it finished, and nothing is ever counted twice); everything after it is applied. | The report is listed as incomplete with the part that is missing (for example "flow records"). If it stopped before any counting part was started, the resend applies everything and nothing is listed. |
| The master stopped and the agent never sent the report again (it gave up, or it was reinstalled) | After 6 hours without a resend the report is closed. | Listed as "interrupted and not sent again" from the part it stopped at. Before that, from 10 minutes on, as "waiting for the site to send it again". |
| A report failed 10 times in a row with a program fault (a panic), also across restarts of the master | It is set aside: the agent is told to drop it, and nothing more of it is applied. A fault inside one counting part costs only that part: the resend leaves it out and applies the rest. | Listed as "set aside". Keep the service log and report it. |
| Reports never arrived (the agent dropped them: the master was away too long, a report was too large or was refused) | The next report that arrives shows the hole in the numbers. | Listed as "N reports never arrived", with the time span between the report before and the report after. |
| A second, different body arrived under a number that already has one | It is refused (one number, one body). If the first body was still unfinished, it is closed as incomplete. | Listed as "refused". Two collectors running with one agent's configuration (a cloned machine with its queue) are the usual cause. |

Where: **Sites** shows "Incomplete data: N" under a site's last report time, with one line per case (time span, reason,
report number) for 7 days; **Health** warns for a day; the bell gets a notice of category *agent* per site (at most
one an hour, repeats counted), which follows your notification channels like every notice. A site's "last report"
time alone does not tell you this: a site can report every few seconds and still have a gap.

What this does not do (documented): it does not bring the missing part back, and it does not make the detector's own
memory durable. Volume and baseline counts are kept in memory and saved on the detector's schedule, as for the local
capture, so a crash of the master can lose a few minutes of them for reports the ledger calls applied. A step whose
completion could not be written (the database went away at that moment) is treated as interrupted: the ledger errs
on the side of "incomplete", never on the side of counting twice.

Ledger rows are kept for 7 days after their last change, pruned every hour. Per site at most the newest 2,000 rows of
reports applied whole are kept (at a report every 15 seconds about 8 hours; they only serve to recognise a resend)
and at most the newest 20,000 of the others, so a gap stays listed for its 7 days (since 4.6.0; before, the applied
rows counted against the same 2,000 and pushed a gap out after about 8 hours). At about 150 bytes a row this is
about 3 MB per site at most (best guess, not measured). Deleting a site deletes its rows. **Sites** and **Health**
read at most 100 cases per site (Sites lists the newest 20), so one site with many refused reports does not hide
the others; when the ledger cannot be read, **Sites** still lists the sites and says that it cannot tell what is
missing.

## Upgrading

DENIS can update itself from GitHub releases (or, if GitHub cannot be reached, from the fallback host), with a backup
first, and can update its remote agents from the console ([Updates](updates.md)). To update by hand:

1. Take a backup (above).
2. Replace the `denis` binary and restart the service. On a Linux service installed with `install.sh`, just run the
   newest `install.sh` again: it does both steps ([Deployment](deployment.md#installing-on-a-linux-server-a-permanent-service)).

The database is upgraded in place, in one transaction per start on SQLite and on PostgreSQL alike (4.5; before, SQLite
committed each step on its own): a step that fails, or a crash mid-upgrade, leaves the database at the version it had
before the start, which the program you ran before can still open. A step can run twice: a column, table or index it
adds that is already there (a database set back to an older version by hand) is left out instead of failing the start.

**A database newer than the program** (4.6.0, SQLite): it depends on its compatibility floor, the oldest DENIS that can
still use it ([Updates](updates.md#going-back-without-a-restore-from-460)).

* The floor allows this program: the database is opened and used as it is. Nothing is migrated and the format number
  is not written; one warning in the log says so, and `GET /api/health` shows `ha.schema` (`version` above `build`).
* The floor is above this program, or the database has no readable floor: it is refused before anything in the file is
  changed (not even its journal mode), with a message that keeps the words tools look for and names the version needed:
  `database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way
  this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with
  its secrets.key`. A program before 4.6.0 refuses every newer format number. On PostgreSQL a newer schema number is
  refused in 4.6.0 whatever the floor says.

**The copy before an upgrade** (4.6.0, SQLite). The program that upgrades a database first writes a verified copy of it,
exactly as it was, to `<data dir>/backups/` (tenants: `backups/tenants/<id>/`; a database opened by a command without a
data directory: a `backups` folder beside it), named `denis-before-<version>-<time>.db`, owner-only. The newest five per
folder are kept; `pre-migration.json` in the same folder records which copy belongs to which upgrade. It holds a lock
(`.pre-migration.lock`) while it upgrades: a second DENIS program that wants to upgrade the same database waits up to two
minutes and then stops with "another DENIS program is upgrading this database". If another program writes to the
database between the copy and the upgrade, the copy is taken again; after three rounds the start stops with "another
DENIS program is writing to this database" and nothing is changed (stop the other program first). If there is not twice
the database's size free in that folder, or the copy fails its check, **the database is not upgraded and the start
fails**; the program you ran before still opens it. `DENIS_MIGRATE_WITHOUT_COPY=1` (environment only) upgrades without
the copy, at your own risk: going back to the previous version then cannot restore that database, and Health and the
log say so. No copy is made of a new, an in-memory or an up-to-date database, of an import or a backup copy that is
being opened, or on PostgreSQL (take a `pg_dump` yourself before an update outside the built-in updater).

**Going back from 4.4.** Schema V57 (4.4, the counts of trial mode, which 4.4.1 removed: no rule can be put in a trial any more, the column stays) adds one column, `rule_outcomes_daily.trial`
(`INTEGER`/`BIGINT NOT NULL DEFAULT 0`, on SQLite and PostgreSQL alike), and nothing else; the trial records themselves
live in the saved rules (`rules` setting, field `rule_modes`), which needs no migration. Rolling back to 4.3 therefore means
restoring the backup taken before the update (the update does this by itself when it fails); a database already at V57 is
refused by 4.3 ("newer than this build") rather than opened. If you must run 4.3 on a V57 database without a backup, the
column is harmless to 4.3 and can stay; to bring the schema back by hand, stop DENIS and set it to 56: SQLite
`PRAGMA user_version = 56;`, PostgreSQL `UPDATE schema_version SET version = 56;`. Installing 4.4 or newer again
later upgrades that database as usual (from 4.5 on, SQLite leaves out the column that is already there; 4.4 itself
stopped with "duplicate column name: trial", so go straight to 4.5 or drop the column first). Nothing else changes, and the trial
records in the rules are ignored by 4.3 (it would reject a rules file that carries them, which is why a rules export never
does). Rules that were in a trial then simply raise their alerts as usual: nothing stays hidden.

**Back up before you update 4.4; two more changes cannot be read by 4.3.** Besides V57 and V59 (below), 4.4 adds V58 on
PostgreSQL (the write fence; `denis db undo-v58`) and changes the format of the stored secrets at the first start
(`enc1:` to `enc2:`, one way; `denis secrets downgrade-envelope` converts back). The order of the steps for a PostgreSQL
pair, the backup commands and how to stop both nodes are in
[High availability](high-availability.md#upgrading-a-pair-to-44); the secrets are in
[Security](security.md#upgrading-the-secret-format-44). The simplest way back stays the same: restore the copy taken
before the update, together with its `secrets.key`.

**Ways back from V65 on.** From the step after V65, a schema step that keeps the compatibility floor needs no hand
procedure: the previous version (4.6.0 or later) opens the database as it is, so going back is **starting the previous
version**. Steps V66 to V76 keep the floor (`src/store/compat.rs`) and each still has a "Rolling back Vnn" section below, for removing what it added by hand; a step that raises the floor always has one, and the release notes say which.
V77 (4.7.0) keeps the floor too, but a database that holds a sealed single sign-on client secret, or a threat list that
has been put into its trial, has its floor raised in the same transaction: an older version refuses that database, and the
floor stays raised after the trial ends. The way back is the restore or `denis secrets undo-v77` ("Rolling back V77"
below).
Before V65 (the steps below), every step has its own procedure.

### Rolling back V59

Schema V59 (4.4, durable delivery of alerts) adds two tables and nothing else: `deliveries` (one row per message to one
channel: its state, retries, and the text that is sent, never a URL, key or token) and `delivery_events` (which alerts a
row carries). It changes no existing table, so it can be taken back on its own. A build that does not know V59 refuses
the database ("newer than this build"); restoring the backup taken before the update is the simple way back. To go back
by hand, stop DENIS on every node first (on a database that is already at V60, take V60 back first, "Rolling back V60"
below), then:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE delivery_events;
DROP TABLE deliveries;
UPDATE schema_version SET version = 58 WHERE version = 59;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
PRAGMA foreign_keys = ON;
DROP TABLE delivery_events;
DROP TABLE deliveries;
PRAGMA user_version = 58;
```

What is lost: the messages that were still waiting to be sent (queued or being retried) and the history of what was
delivered, failed or given up. Alerts, incidents, devices and settings are not touched, and neither are the channel
cursors, so a build without the outbox resumes from them and sends what is newer than the cursor. A message that was
waiting for a receiver that was down is not sent after the rollback unless its alert is still newer than the cursor. The
next start of a 4.4 build with V59 creates the two tables again, empty. On PostgreSQL, `denis db undo-v58` refuses a
database that is at version 59: do the steps above first. The commands were run against a real SQLite file and a real
PostgreSQL 16 in the tests (`store/sqlite/tests_v59.rs`, `store/pg/tests/deliveries_tests.rs`).

### Rolling back V60

Schema V60 (4.4, the real split of one hardware address) adds one column, `assets.l2_domain` (every existing row gets
the empty value), and replaces the unique key of a device row, `(site, hardware address)`, by `(site, network, hardware
address)`. Nothing else changes. A build that does not know V60 refuses the database ("newer than this build");
restoring the backup taken before the update is the simple way back. To go back by hand, stop DENIS on every node first.
If an administrator split a hardware address, there are extra rows (`l2_domain` is not empty) and the old key would
refuse them: undo every split in the console first (device window, **More**, *Undo the split*), or check that none is left:

```sql
SELECT COUNT(*) FROM assets WHERE l2_domain <> '';   -- must be 0
```

On a database at V61 or newer, take the newer steps off first, newest first; in particular "Rolling back V72" removes
the index `assets_agent_mac_dom`, which names `l2_domain` (SQLite refuses to drop the column while it exists).

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP INDEX assets_agent_dom_mac;
ALTER TABLE assets DROP COLUMN l2_domain;
CREATE UNIQUE INDEX assets_agent_mac ON assets ((COALESCE(agent_id, '')), mac);
UPDATE schema_version SET version = 59 WHERE version = 60;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
DROP INDEX assets_agent_dom_mac;
ALTER TABLE assets DROP COLUMN l2_domain;
CREATE UNIQUE INDEX assets_agent_mac ON assets (COALESCE(agent_id, ''), mac);
PRAGMA user_version = 59;
```

What is lost: nothing but the network of the rows (all of them are the original rows again). The setting
`identity.mac_split` stays in the settings table and is ignored by a build without V60. The next start of a 4.4 build
with V60 adds the column again, empty. On PostgreSQL, `denis db undo-v58` refuses a database that is at version 60: do
the steps above first, then undo V59 as described there. The steps were run against a real SQLite file in the tests
(`store/sqlite/tests_v60.rs`); the PostgreSQL migration is covered by the shared store conformance cases.

### Rolling back V61

Schema V61 (4.5, administrator threat lists) adds two tables and nothing else: `threat_lists` (one row per list: its
source, action, refresh and age settings, the name of its sealed credential and the status of its last fetch, never the
credential) and `threat_list_entries` (the entries of each list). It changes no existing table, so it can be taken back
on its own. A build that does not know V61 refuses the database ("newer than this build"); restoring the backup taken
before the update is the simple way back. To go back by hand, stop DENIS on every node first, then:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE threat_list_entries;
DROP TABLE threat_lists;
UPDATE schema_version SET version = 60 WHERE version = 61;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
PRAGMA foreign_keys = ON;
DROP TABLE threat_list_entries;
DROP TABLE threat_lists;
PRAGMA user_version = 60;
```

What is lost: every administrator list and its entries. The sealed credentials stay in the settings table
(`threat_list.credential.<id>`) and are ignored by an older build; delete them with
`DELETE FROM settings WHERE key LIKE 'threat_list.credential.%'` if you do not want them kept. The settings row
`threat_lists` (the global switches) is ignored too. The next start of a 4.5 build creates the tables again, empty. On
PostgreSQL, `denis db undo-v58` refuses a database that is at version 61 (at version 62, take back V62 first, below): do the steps above first. The SQLite steps are
run against a real file in `store/sqlite/tests_v61.rs`.

### Rolling back V62

Schema V62 (4.5, the threat list console) adds one column, `threat_lists.csv_column` (the column of a CSV list that holds
the indicator; empty means the first column). Nothing else changes. A build that does not know V62 refuses the database
("newer than this build"); restoring the backup taken before the update is the simple way back. To go back by hand, stop
DENIS on every node first, then:

```sql
-- PostgreSQL (one transaction)
BEGIN;
ALTER TABLE threat_lists DROP COLUMN csv_column;
UPDATE schema_version SET version = 61 WHERE version = 62;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, version 3.35 or later)
ALTER TABLE threat_lists DROP COLUMN csv_column;
PRAGMA user_version = 61;
```

What is lost: the column choice of each CSV list (those lists read their first column again). To go further back,
continue with "Rolling back V61". The SQLite steps are run against a real file in `store/sqlite/tests_v62.rs`.

### Rolling back V63

Schema V63 (4.5.4, the ledger of received agent reports) adds one table, `agent_batches`, with three indexes, and
nothing else: no existing table changes. A build that does not know V63 refuses the database ("newer than this
build"); restoring the backup taken before the update is the simple way back. To go back by hand, stop DENIS on every
node first, then:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE agent_batches;
UPDATE schema_version SET version = 62 WHERE version = 63;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
DROP TABLE agent_batches;
PRAGMA user_version = 62;
```

What is lost: the ledger (which reports were interrupted, refused or never arrived over the last 7 days). No device,
alert or setting is touched; the older build then acknowledges a resent report by its number alone, as it did before.
The next start of a 4.5.4 build creates the table again, empty (on a database at V73, the table's column
`step_list` goes with it). To go further back, continue with "Rolling back V62".
On PostgreSQL, `denis db undo-v58` refuses a database that is at version 63: do the steps above first. The SQLite
steps are run against a real file in `store/sqlite/tests_v63.rs`.

### Rolling back V64

Schema V64 (4.5.4) adds two tables, `agent_outbox` and `agent_outbox_dropped`: the disk queue in which a remote agent
keeps its reports until the master has acknowledged them (see
[A site keeps collecting while the master is away](deployment.md#a-site-keeps-collecting-while-the-master-is-away)).
They are created in every database and stay empty on a master. Nothing else changes. A build that does not know V64
refuses the database ("newer than this build"). To go back by hand, stop DENIS first, then:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE agent_outbox_dropped;
DROP TABLE agent_outbox;
UPDATE schema_version SET version = 63 WHERE version = 64;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, or the agent's own database)
DROP TABLE agent_outbox_dropped;
DROP TABLE agent_outbox;
PRAGMA user_version = 63;
```

What is lost: on an agent, the reports that were still waiting for the
master, and the count of the ones the queue had already given up; send them first if you can (start the agent with
the master reachable and wait until the log stops saying that reports wait). On a master nothing is lost: the tables
are empty there. The next start of a 4.5.4 build creates the tables again, empty. To go further back, continue with
"Rolling back V63". The SQLite steps are run against a real file in `store/sqlite/tests_v64.rs`.

### Rolling back V65

Schema V65 (4.6.0) is a marker step: it changes no table. Its only effect is one settings row, `schema.min_reader`
(`{"schema": 65, "version": "4.6.0"}`, the compatibility floor), written in the same transaction on SQLite and
PostgreSQL (on PostgreSQL in the main schema and in each tenant's). V65 raises the floor: a build that does not know
V65 refuses the database ("newer than this build"). To go back by hand, stop DENIS first, then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';  -- the settings table is behind the write fence
DELETE FROM settings WHERE key = 'schema.min_reader';
UPDATE schema_version SET version = 64 WHERE version = 65;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DELETE FROM settings WHERE key = 'schema.min_reader';
PRAGMA user_version = 64;
```

Nothing is lost. The next start of a 4.6.0 build writes the row again. To go further back, continue with
"Rolling back V64". The SQLite steps are run against a real file in `store/sqlite/tests_v65.rs`.

### Rolling back V66

Schema V66 (4.6.0) adds four tables for the health of the switches DENIS reads: `port_samples` (the traffic and error
history of each port), `port_last` (the last reading of each port), `switch_polls` (one row per attempt to read a
switch) and `infra_conditions` (the faults that are open, such as a watched link that is down), and one index on the
notifications (`notifications_open`). Nothing else changes, and V66 keeps the compatibility floor: a 4.6.0 build that
does not know V66 uses such a database as it is (SQLite; on PostgreSQL an older build refuses it; see [Going back without a restore](updates.md#going-back-without-a-restore-from-460)),
it just does not write or prune the four tables. To remove them by hand anyway, stop DENIS first (on a database at
V67 or newer, take those off first, the newest first, down to "Rolling back V67"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX notifications_open;
DROP TABLE infra_conditions;
DROP TABLE switch_polls;
DROP TABLE port_last;
DROP TABLE port_samples;
UPDATE schema_version SET version = 65 WHERE version = 66;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX notifications_open;
DROP TABLE infra_conditions;
DROP TABLE switch_polls;
DROP TABLE port_last;
DROP TABLE port_samples;
PRAGMA user_version = 65;
```

What is lost: the port history and the record of switch readings; an open link or switch fault is forgotten, and its notice
stays marked as open in the notification centre (nothing closes it any more). The next start of a build with V66
creates the tables again, empty. To go further back, continue with "Rolling back V65". The SQLite steps are run against
a real file in `store/sqlite/tests_v66.rs`.

### Rolling back V67

Schema V67 (4.6.0) adds one table for RADIUS accounting: `radius_sessions`, one row per network sign-in that the
listed switches, controllers or RADIUS servers reported (who signed in, from which hardware address, on which access
device and port, since when, and how it ended), with its indexes. Nothing else changes, and V67 keeps the compatibility
floor: a 4.6.0 build that does not know V67 uses such a database as it is (SQLite; on PostgreSQL an older build refuses it; see [Going back without a restore](updates.md#going-back-without-a-restore-from-460)),
it just does not write, prune or show the table. To remove it by hand anyway, stop DENIS first (on a database at V68 or
newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78", "Rolling back V77", "Rolling back V76", "Rolling back V75", "Rolling back V74", "Rolling back V73", "Rolling back V72", "Rolling back V71", "Rolling back V70", "Rolling back V69", "Rolling back V68"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE radius_sessions;
UPDATE schema_version SET version = 66 WHERE version = 67;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE radius_sessions;
PRAGMA user_version = 66;
```

Dropping the table drops its indexes with it. What is lost: the record of network sign-ins (the open ones and the
history of ended ones). Nothing on the network changes, and a Disconnect that was sent stays in the list of actions.
The next start of a build with V67 creates the table again, empty; the access devices fill it again with their next
accounting records. To go further back, continue with "Rolling back V66". The SQLite steps are run against a real file
in `store/sqlite/tests_v67.rs`.

### Rolling back V68

Schema V68 (4.6.0) extends the health of the switches DENIS reads: six columns on `switch_polls` (processor, memory,
Power over Ethernet supply, and which source answered), two on `port_last` (how often a link changed, and when it last
changed), and four tables: `port_link_changes` (one row per reading in which a port's link changed), `poe_ports` (the
newest state of each PoE port), `port_hourly` and `switch_hourly` (the hourly figures that keep a long history small).
Nothing else changes, and V68 keeps the compatibility floor: a 4.6.0 build that does not know V68 uses such a database
as it is (SQLite; on PostgreSQL an older build refuses it; see [Going back without a restore](updates.md#going-back-without-a-restore-from-460)); it leaves the new
columns empty and does not write or prune the four tables. To remove the tables by hand anyway, stop DENIS first (on a
database at V69 or newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78", "Rolling back V77", "Rolling back V76", "Rolling back V75", "Rolling back V74", "Rolling back V73", "Rolling back V72", "Rolling back V71", "Rolling back V70", "Rolling back V69"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE switch_hourly;
DROP TABLE port_hourly;
DROP TABLE poe_ports;
DROP TABLE port_link_changes;
UPDATE schema_version SET version = 67 WHERE version = 68;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE switch_hourly;
DROP TABLE port_hourly;
DROP TABLE poe_ports;
DROP TABLE port_link_changes;
PRAGMA user_version = 67;
```

The eight added columns stay: SQLite cannot remove a column on every version DENIS supports, and a build without V68
never names them. Dropping `port_hourly` drops its index. What is lost: the hourly history of ports and switches, the
record of link changes and the PoE port states. Nothing on the network changes. The next start of a build with V68
creates the tables again, empty, and finds the columns as they were. To go further back, continue with "Rolling back
V67". The SQLite steps are run against a real file in `store/sqlite/tests_v68.rs`.

### Rolling back V69

Schema V69 (4.6.0) adds three tables for service availability checks: `check_runs` (one row per run of a check: when,
the outcome, a reason code and numbers such as the answer time, never text the target sent), `check_state` (the state of
each check and when it is due) and `check_hourly` (the hourly figures). The checks themselves are a setting
(`checks.list`), not a table, and stay. Nothing else changes, and V69 keeps the compatibility floor (SQLite; on PostgreSQL an older build refuses a newer
database). To remove the
tables by hand anyway, stop DENIS first (on a database at V70 or newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78", "Rolling back V77", "Rolling back V76", "Rolling back V75", "Rolling back V74", "Rolling back V73", "Rolling back V72", "Rolling back V71",
"Rolling back V70"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE check_hourly;
DROP TABLE check_state;
DROP TABLE check_runs;
UPDATE schema_version SET version = 68 WHERE version = 69;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE check_hourly;
DROP TABLE check_state;
DROP TABLE check_runs;
PRAGMA user_version = 68;
```

What is lost: the results and the history of the checks; an open notice of a check stays marked as open in the
notification centre (nothing closes it any more). The list of checks stays. The next start of a build with V69 creates
the tables again, empty, and the checks run again from their next due time. To go further back, continue with "Rolling
back V68". The SQLite steps are run against a real file in `store/sqlite/tests_v69.rs`.

### Rolling back V70

Schema V70 (4.6.0) adds two tables for configuration change tracking: `config_state` (for each watched device, the
result of the newest collection and the device's own time stamps it is compared against) and `config_events` (one row
per change, save, or restart with unsaved changes), with two indexes. No configuration, command or user name is stored.
Nothing else changes, and V70 keeps the compatibility floor (SQLite; on PostgreSQL an older build refuses a newer
database). To remove the tables by hand anyway, stop DENIS first (on
a database at V71 or newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78", "Rolling back V77", "Rolling back V76", "Rolling back V75", "Rolling back V74", "Rolling back V73", "Rolling back V72", "Rolling back V71"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE config_events;
DROP TABLE config_state;
UPDATE schema_version SET version = 69 WHERE version = 70;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE config_events;
DROP TABLE config_state;
PRAGMA user_version = 69;
```

Dropping the tables drops their indexes with them. What is lost: the record of configuration changes and the state each
device was compared against; the next collection after the upgrade is then a first one again (it makes no event). Nothing on the network changes. To go further back, continue with "Rolling back V69". The SQLite steps are
run against a real file in `store/sqlite/tests_v70.rs`.

### Rolling back V71

Schema V71 (4.6.0) adds three indexes and nothing else: `radius_sessions_heard` (the session time job, which judges on
DENIS's own clock), `radius_sessions_last` (the order of the Sign-ins list) and `config_events_detected` (the removal
of old configuration events). No table, column or row changes, and V71 keeps the compatibility floor: a build that does
not know V71 uses such a database as it is (SQLite; on PostgreSQL an older build refuses it). To remove the indexes by hand anyway, stop DENIS first, then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX radius_sessions_heard;
DROP INDEX radius_sessions_last;
DROP INDEX config_events_detected;
UPDATE schema_version SET version = 70 WHERE version = 71;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX radius_sessions_heard;
DROP INDEX radius_sessions_last;
DROP INDEX config_events_detected;
PRAGMA user_version = 70;
```

Nothing is lost: only these reads get slower on a large table. The next start of a build with V71 creates the indexes
again. On a database at V72 or newer, take those off first ("Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78", "Rolling back V77", "Rolling back V76", "Rolling back V75", "Rolling back V74", "Rolling back V73", "Rolling back V72"). To go further back, continue with "Rolling back
V70". The SQLite steps are run against a real file in `store/sqlite/tests_v71.rs`.

### Rolling back V72

Schema V72 (4.6.1) adds six indexes and nothing else: `assets_agent_mac_dom` (finding a device by its hardware address,
once per address on every switch reading), `state_log_ts` (the removal of old state history), `sessions_expires` (the
removal of expired sign-ins), `asset_sightings_collector` (the devices one collector saw lately),
`deliveries_state_updated` (the removal of old deliveries and the count of the ones given up on) and
`nac_action_steps_open` (the response extensions still waiting for the device). No table, column or row changes, and V72
keeps the compatibility floor: a build that does not know V72 uses such a database as it is (SQLite; on PostgreSQL an
older build refuses it). To remove the indexes by hand anyway, stop DENIS first, then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX assets_agent_mac_dom;
DROP INDEX state_log_ts;
DROP INDEX sessions_expires;
DROP INDEX asset_sightings_collector;
DROP INDEX deliveries_state_updated;
DROP INDEX nac_action_steps_open;
UPDATE schema_version SET version = 71 WHERE version = 72;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX assets_agent_mac_dom;
DROP INDEX state_log_ts;
DROP INDEX sessions_expires;
DROP INDEX asset_sightings_collector;
DROP INDEX deliveries_state_updated;
DROP INDEX nac_action_steps_open;
PRAGMA user_version = 71;
```

Nothing is lost: only these reads get slower on a large table. The next start of a build with V72 creates the indexes
again. On a database at V73 or newer, take those off first ("Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78", "Rolling back V77", "Rolling back V76", "Rolling back V75", "Rolling back V74", "Rolling back V73"). To go further back,
continue with "Rolling back V71". The SQLite steps are run against a real file in `store/sqlite/tests_v72.rs`.

### Rolling back V73

Schema V73 (4.7.0) adds one column and nothing else: `agent_batches.step_list`, the steps of a row of the ledger of
received agent reports (which parts finished, which are missing) as a short list next to the row's reason, which keeps
its old form. No table, index or row changes, and V73 keeps the compatibility floor: a build that does not know V73
uses such a database as it is (SQLite; on PostgreSQL an older build refuses it). Its new rows leave the column empty,
and a row it changes is read by its reason again (the list carries a copy of the state and the reason it was written
for, and is not used when they differ). To remove the column by hand anyway, stop DENIS first, then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE agent_batches DROP COLUMN step_list;
UPDATE schema_version SET version = 72 WHERE version = 73;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE agent_batches DROP COLUMN step_list;
PRAGMA user_version = 72;
```

Nothing is lost that people see: the Sites page, Health and the notices read the same parts from the reason. The next
start of a build with V73 adds the column again, empty; rows written before that are read by their reason. On a
database at V74 or newer, take those off first ("Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78", "Rolling back V77", "Rolling back V76", "Rolling back V75", "Rolling back V74"). To go further back, continue with
"Rolling back V72". The
SQLite steps are run against a real file in `store/sqlite/tests_v73.rs`.

### Rolling back V74

Schema V74 (4.7.0) adds one table and its index and nothing else: `msp_frame_receipts`, one row per change request the
MSP link carried out over the last hour (link, request id, a one-time number of the request, its time), so the same
request is not carried out twice after a restart or a change of the active node (`msp_frame_receipts_ts` serves the
removal of old rows). No other table changes, and V74 keeps the compatibility floor: a build that does not know V74
uses such a database as it is (SQLite; on PostgreSQL an older build refuses it) and neither writes nor checks
receipts. To remove the table by hand anyway, stop DENIS first, then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE msp_frame_receipts;
UPDATE schema_version SET version = 73 WHERE version = 74;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE msp_frame_receipts;
PRAGMA user_version = 73;
```

Dropping the table drops its index with it. What is lost: the receipts of the last hour; a build with V74 that starts on
the result makes the table again, empty, and does not know the requests of that hour (their frames are refused anyway
once they are older than two minutes). On a database at V75 or newer, take those off first ("Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78", "Rolling back V77", "Rolling back V76", "Rolling back V75"). To go further
back, continue with "Rolling back V73". The SQLite steps are run against a real file in `store/sqlite/tests_v74.rs`.

### Rolling back V75

Schema V75 (4.7.0) adds the stored revision of the device register and nothing else: a value that changes whenever a
row of `assets` or `asset_meta` (a device or its details) is added, changed or removed, by whatever writes it, moved by
triggers of the database itself. On SQLite it is one settings row, `devices.revision` (sixteen random bytes); on
PostgreSQL it is a sequence, `devices_revision_seq`, which a write moves without locking a row, so writers of the
register never wait for one another because of it. The MSP relay (`denis run --report-to`) reads it at each cycle and,
while it is the value it saw at its last cycle, leaves the read of the whole register out: nothing it would send has
changed. No table or column changes, and V75 keeps the compatibility floor: a build that does not know V75 uses such a
database as it is (SQLite; on PostgreSQL an older build refuses it); its writes to the register fire the triggers,
which change only that revision. To remove it by hand anyway, stop DENIS first, then (the triggers first):

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TRIGGER IF EXISTS denis_devices_revision ON assets;
DROP TRIGGER IF EXISTS denis_devices_revision ON asset_meta;
DROP FUNCTION IF EXISTS denis_devices_revision();
DROP SEQUENCE IF EXISTS devices_revision_seq;
UPDATE schema_version SET version = 74 WHERE version = 75;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TRIGGER IF EXISTS devices_revision_assets_insert;
DROP TRIGGER IF EXISTS devices_revision_assets_update;
DROP TRIGGER IF EXISTS devices_revision_assets_delete;
DROP TRIGGER IF EXISTS devices_revision_meta_insert;
DROP TRIGGER IF EXISTS devices_revision_meta_update;
DROP TRIGGER IF EXISTS devices_revision_meta_delete;
DELETE FROM settings WHERE key = 'devices.revision';
PRAGMA user_version = 74;
```

Nothing is lost: without the row (SQLite) or the sequence (PostgreSQL) a relay reads the whole register at every
cycle, as before 4.7.0, and sends the same devices. On SQLite, do not delete the row while the triggers stay: it is
harmless (the triggers then change nothing), and the relay reads the register at every cycle until the next start of a
build with V75, which writes the row again when the triggers are there (since 4.7.0; it writes nothing without them).

**What V75 costs on SQLite.** Every written row of `assets` or `asset_meta` (a device seen, its details changed) also
rewrites the one settings row, in the same transaction, whether or not a relay runs: one more indexed update of a small
row per written device row (best guess: a few microseconds each; not measured on SQLite). Because a device's
`last_seen` is written whenever it is seen, a network with active devices moves the revision between most relay
cycles, so the skipped read mostly helps a quiet register. Narrowing the triggers to the columns the relay sends needs
a new schema step and is planned, not done. On PostgreSQL drop the triggers and the function before
the sequence: a write of the register fails while a trigger names a sequence that is gone. To go further back, continue with "Rolling back V74". The SQLite steps are run against a real file in
`store/sqlite/tests_v75.rs`. On a database at V76 or newer, take those off first ("Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78", "Rolling back V77", "Rolling back V76").

### Rolling back V76

Schema V76 (4.7.0) adds the trial of a threat list that blocks by itself: the column `threat_lists.trial` (the state
of the trial), the column `nac_rule_trial.list_id` (which list a "would have blocked" record belongs to; such a record
has `policy_id` 0) and the index `nac_rule_trial_list`. When it runs it makes every list that blocks by itself live,
switched on or off, so it keeps working as before without a trial (`{"started_at":0,"live_at":0,"live_by":"upgrade"}`;
only lists without a trial are written). The step itself keeps the compatibility floor: a build that does not know
V76 uses such a database as it is (SQLite; on PostgreSQL an older build refuses it) and lets every list that blocks by
itself act, as it did. **A list in its trial is different:** an older build knows no trial and would block every match of
it by itself. So since 4.7.0 the save that puts the first list into a trial that has not gone live (choosing "block by
itself", or changing what such a list blocks) **raises the floor** to `{"schema": 76, "version": "4.7.0"}` in the same
transaction, and 4.6.x refuses the database before it changes anything (`database schema v77 is newer than this build
(v72) and needs DENIS 4.7.0 or newer ...`); the built-in updater's rollback then restores the copy taken before the
update. A list made live (by a person, or by the upgrade) does not raise it, and a database with no list in a trial keeps
its floor. The floor stays raised when the trial ends; the ways back are the restore, or `denis secrets undo-v77`
("Rolling back V77"), which puts every list that blocks by itself back to `prepare_block` (its blocks wait for
a person) unless its stored trial is readable and names a live time (a list in a trial, one with no trial text and one whose text cannot be read all go back) and lowers the floor in one transaction. To remove the columns by hand anyway, stop DENIS first (and on a
database at V77 take V77 off first), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';
UPDATE threat_lists SET action = 'prepare_block'
  WHERE action = 'auto_block'
    AND NOT (trial IS NOT NULL AND trial ~ '"live_at"[[:space:]]*:[[:space:]]*[0-9]');  -- keeps only a list with a live time on record
UPDATE settings SET value = convert_to('{"schema":65,"version":"4.6.0"}', 'UTF8')
  WHERE key = 'schema.min_reader' AND convert_from(value, 'UTF8') = '{"schema":76,"version":"4.7.0"}';
DROP INDEX nac_rule_trial_list;
ALTER TABLE nac_rule_trial DROP COLUMN list_id;
ALTER TABLE threat_lists DROP COLUMN trial;
UPDATE schema_version SET version = 75 WHERE version = 76;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
UPDATE threat_lists SET action = 'prepare_block'
  WHERE action = 'auto_block'
    AND COALESCE(CASE WHEN trial IS NOT NULL AND json_valid(trial) THEN json_type(trial, '$.live_at') END, '') <> 'integer';  -- keeps only a list with a live time on record
UPDATE settings SET value = CAST('{"schema":65,"version":"4.6.0"}' AS BLOB)
  WHERE key = 'schema.min_reader' AND CAST(value AS TEXT) = '{"schema":76,"version":"4.7.0"}';
DROP INDEX IF EXISTS nac_rule_trial_list;
ALTER TABLE nac_rule_trial DROP COLUMN list_id;
ALTER TABLE threat_lists DROP COLUMN trial;
PRAGMA user_version = 75;
```

What is lost: the state of every list's trial; a list that was in its trial prepares blocks for a person. The "would have blocked" records of the lists stay as rows with
`policy_id` 0 that no rule reads, and go with the 90-day removal. A build with V76 that starts on the result runs V76
again: every list that blocks by itself is made live again, also one that was in its trial (its trial records stay,
unread). To go further back, continue with "Rolling back V75". The SQLite steps are run against a real file in
`store/sqlite/tests_list_trial.rs`.

### Rolling back V77

Schema V77 (4.7.0) changes no table on SQLite (a marker step). On PostgreSQL it adds one index, `imported_vulns_external_id_c`,
so that the page of imported scanner findings is read from the index in byte order whatever the database's collation; no
older version uses it and it changes no row. From it on, the client secret of the single sign-on settings
(the settings row `sso`, field `client_secret`) is stored sealed like every other credential ([Security](security.md#the-single-sign-on-client-secret-at-rest-470)).
The step itself keeps the compatibility floor. The secret is sealed at the first start after the upgrade (on a pair: by
the leader), or when it is saved in the console, and **that transaction raises the floor** to
`{"schema": 77, "version": "4.7.0"}`, because an older version would take the sealed text for the secret itself. If the
seal fails, nothing changes: the secret stays in plain text and works, and the next start seals it.

**Without single sign-on** (or without a client secret), and on agents' and tenants' own databases, nothing is sealed
and the floor stays where it was: on SQLite 4.6.x uses such a database as before, unless a threat list is in its trial
("Rolling back V76"). On PostgreSQL 4.6.x refuses every newer schema number anyway (4.6.2, the version before 4.7.0, is at
72). No undo of the secret is needed.

**With single sign-on**, 4.6.x refuses the database once the secret is sealed, before it changes anything (4.6.2):
`database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way
this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with
its secrets.key`. **What you lose by staying on 4.6.x afterwards:** nothing of your data, but the older
version cannot start on that database at all. Take one of the two ways back:

1. **Restore the copy** made before the upgrade (SQLite: `backups/denis-before-<version>-<time>.db`, which the
   built-in updater restores by itself when it rolls back; PostgreSQL: the `pg_dump` taken before the update),
   together with its `secrets.key`. Changes made since the upgrade are lost.
2. **Undo in place.** Stop DENIS (on a pair: both nodes), take a backup, then run once per database:

   ```
   denis secrets undo-v77 --dry-run --db /var/lib/denis/denis.db     # shows what it would do, writes nothing
   denis secrets undo-v77 --db /var/lib/denis/denis.db               # or --database-url (password in DENIS_DATABASE_PASSWORD)
   ```

   In one transaction it writes the client secret back in plain text (it needs `secrets.key` in the data directory for
   that; without a sealed secret it needs no key), puts every threat list that blocks by itself back to
   `prepare_block` unless its stored trial is readable and names a live time (a list in a trial, one with no trial text and one whose
   text cannot be read go back; its blocks wait for a person; "Rolling back V76"), sets the floor row back to
   `{"schema": 65, "version": "4.6.0"}`, the schema to version 76 and adds the audit entry `secrets.undo_v77` (with the
   ids of those lists). A database that is not at 77 is left alone. From 4.8.0 on a database is at 78 or newer: take those off first ("Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79", "Rolling back V78"), then run the command. The last line of a done undo depends on the database: on SQLite it says to start the previous version; on PostgreSQL it says the previous version does not start yet (4.6.2 accepts at most schema 72) and names the two ways on, the restore of the `pg_dump` taken before the update, or the steps "Rolling back V76" to "Rolling back V73" on the main schema and on every tenant schema. On SQLite it refuses while a `denis run` or
   `denis agent` uses the file (`already_running`), and from 4.11.0 on a file system without file locks ([One DENIS per database](#demo-data-and-starting-clean-erase-all-data)), and holds the file's run lock until it is done. Nothing else is lost. On PostgreSQL the findings index of V77 stays (harmless; the SQL below drops it).
   Tenants' and agents' databases hold no single sign-on secret; run the command on them (`--db`) or the SQL below when
   they hold a list in its trial, or to set their schema number back. Do **not** start 4.7.0 or newer on it again unless
   you want the seal made again.

```sql
-- PostgreSQL, a tenant schema (one transaction, with its search_path); the main schema: use the command above
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';  -- the settings table is behind the write fence
UPDATE threat_lists SET action = 'prepare_block', trial = NULL
  WHERE action = 'auto_block'
    AND NOT (trial IS NOT NULL AND trial ~ '"live_at"[[:space:]]*:[[:space:]]*[0-9]');  -- keeps only a list with a live time on record
UPDATE settings SET value = convert_to('{"schema":65,"version":"4.6.0"}', 'UTF8') WHERE key = 'schema.min_reader';
DROP INDEX IF EXISTS imported_vulns_external_id_c;  -- optional: left in place it is harmless, and V77 makes it again
UPDATE schema_version SET version = 76 WHERE version = 77;
COMMIT;
```

```sql
-- SQLite, a database without a single sign-on secret (a tenant's or an agent's)
UPDATE threat_lists SET action = 'prepare_block', trial = NULL
  WHERE action = 'auto_block'
    AND COALESCE(CASE WHEN trial IS NOT NULL AND json_valid(trial) THEN json_type(trial, '$.live_at') END, '') <> 'integer';  -- keeps only a list with a live time on record
UPDATE settings SET value = CAST('{"schema":65,"version":"4.6.0"}' AS BLOB) WHERE key = 'schema.min_reader';
PRAGMA user_version = 76;
```

There is no 4.6.3: 4.7.0 directly follows 4.6.2. Afterwards 4.6.0 to 4.6.2 open the database **on SQLite** as a newer
database their floor allows. **On PostgreSQL** 4.6.x refuses every schema number above its own (4.6.2: 72), so the
command alone does not reach a version that starts: the practical way back is the `pg_dump` taken before the update;
without it, continue by hand with "Rolling back V76", "Rolling back V75", "Rolling back V74" and "Rolling back V73" on
the main schema and every tenant schema. On SQLite, to go further back, continue with "Rolling back V76". The command is tested against a real file in `store/sqlite/tests_v77.rs` and against
PostgreSQL in `store/pg/tests/floor_tests.rs`.

### Rolling back V78

Schema V78 (4.8.0) adds two tables for planned devices (devices that are ordered but not yet on the network, [Asset
management](asset-management.md#planned-devices)): `planned_devices` (one row per planned device: what was entered, its
state, the device it is linked to and what the link copied into it) and `planned_suggestions` (the candidates the match job
found that a person decides on, and the pairs a person rejected or unlinked), with their indexes. Nothing else changes,
and V78 keeps the compatibility floor: a 4.7.x build that does not know V78 uses such a database as it is (SQLite; on
PostgreSQL an older build refuses it, [Going back without a restore](updates.md#going-back-without-a-restore-from-460)), it
just does not know the planned devices. To remove the tables by hand anyway, stop DENIS first (on a database at V79 or
newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81", "Rolling back V80", "Rolling back V79"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE planned_suggestions;
DROP TABLE planned_devices;
UPDATE schema_version SET version = 77 WHERE version = 78;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE planned_suggestions;
DROP TABLE planned_devices;
PRAGMA user_version = 77;
```

V78 also adds one unique index, `planned_devices_linked` (one matched record per device). The lists of `origin`, `state` and the suggestion's `rule` are CHECK constraints of the two tables: a new value later needs a rebuild of the table on SQLite, so it is not an additive change; the state table in the code is what decides a move.

What is lost: every planned device and every suggestion and rejected pair. What a link wrote into a device (its name,
owner and so on, where the device had none) stays on the device: it is the device's own data from then on, and can be
corrected like any other entry. No device, address, alert or history is touched. The next start of a build with V78
creates the tables again, empty. To go further back, continue with "Rolling back V77". The SQLite steps are run against a
real file in `store/sqlite/tests_v78.rs`.

### Rolling back V79

Schema V79 (4.8.0) adds one table, `host_jobs`: DENIS's record of what it asked the host helper ([Looking after the
computer](host-care.md)), one row per host job with its number, its state, who asked and what came back, and one index.
Nothing else changes, and V79 keeps the compatibility floor: a build that does not know V79 uses such a database as it is
(SQLite; on PostgreSQL an older build refuses it, [Going back without a restore](updates.md#going-back-without-a-restore-from-460)),
it just does not know the host jobs. The state of a row has no CHECK constraint, so a state a later version adds needs no
rebuild of the table. To remove the table by hand anyway, stop DENIS first (on a database at V80 or newer, take those off
first), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE host_jobs;
UPDATE schema_version SET version = 78 WHERE version = 79;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE host_jobs;
PRAGMA user_version = 78;
```

What is lost: the record of host jobs (the host helper keeps its own record of its 200 newest jobs, which is not touched).
No device, alert or setting is touched. The next start of a build with V79 creates the table again, empty. To go further
back, continue with "Rolling back V78". The SQLite steps are run against a real file in `store/sqlite/tests_v79.rs`.

### Rolling back V80

Schema V80 (4.8.0) adds one table, `syslog_messages`: the lines the syslog input received from the senders an administrator
listed, with four indexes. Nothing else changes, and V80 keeps the compatibility floor: a build that does not know V80 uses
such a database as it is (SQLite; on PostgreSQL an older build refuses it, [Going back without a restore](updates.md#going-back-without-a-restore-from-460)),
it just does not show the syslog lines. The kind, transport and format of a row have no CHECK constraint, so a value a
later version adds needs no rebuild of the table. To remove the table by hand anyway, stop DENIS first (on a database at
V81 or newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85", "Rolling back V84", "Rolling back V83", "Rolling back V82", "Rolling back V81"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE syslog_messages;
UPDATE schema_version SET version = 79 WHERE version = 80;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE syslog_messages;
PRAGMA user_version = 79;
```

What is lost: the stored syslog lines. The alerts the two syslog rules raised stay (an alert keeps its own evidence); no
device or setting is touched, and the receiver's settings row stays. The next start of a build with V80 creates the table
again, empty. To go further back, continue with "Rolling back V79". The SQLite steps are run against a real file in
`store/sqlite/tests_v80.rs`.

### Rolling back V81

Schema V81 (4.8.0) adds one column and one index to `syslog_messages`: `text_no_names`, the text of each stored line
with the user name a recogniser read replaced by `[hidden]` (empty when the line held no such name), and
`syslog_messages_no_names_todo`, an index over the lines that do not have it yet. A person or token who may not see user
names searches that column instead of the text (see [Syslog input](syslog-input.md)). Nothing else changes, and V81 keeps
the compatibility floor: a build that does not know V81 uses such a database as it is (SQLite; on PostgreSQL an older
build refuses it). Its new lines leave the column empty; the hourly retention pass of a build with V81 fills it. To
remove the column by hand anyway, stop DENIS first, then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX IF EXISTS syslog_messages_no_names_todo;
ALTER TABLE syslog_messages DROP COLUMN text_no_names;
UPDATE schema_version SET version = 80 WHERE version = 81;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX IF EXISTS syslog_messages_no_names_todo;
ALTER TABLE syslog_messages DROP COLUMN text_no_names;
PRAGMA user_version = 80;
```

The index goes first because it names the column. What is lost: only the stored text without names; the lines stay.
The next start of a build with V81 adds the column and the index again, and the retention pass fills the column again
in batches; until a line is filled, a search by someone who may not see names finds it only when DENIS read no typed
fields from it. To go further back, continue with "Rolling back V80". The SQLite steps are run against a real file in
`store/sqlite/tests_v81.rs`.

### Rolling back V85

Schema V85 (4.10.0) adds two tables and nothing else: `alert_evidence`, one row per alert that names another side, with
[the record of its connections](alerting.md#the-connections-behind-an-alert), and `alert_evidence_state`, one row that
says how far the job that writes them has got. No older table changes, and V85 keeps the compatibility floor: a build that
does not know V85 uses such a database as it is (SQLite; on PostgreSQL an older build refuses it, [Going back without a
restore](updates.md#going-back-without-a-restore-from-460)). It writes no records, and an alert it deletes takes its record
along. To remove the tables by hand anyway, stop DENIS first (on a database at V86 or newer, take those off first:
"Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE alert_evidence_state;
DROP TABLE alert_evidence;
UPDATE schema_version SET version = 84 WHERE version = 85;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE alert_evidence_state;
DROP TABLE alert_evidence;
PRAGMA user_version = 84;
```

What is lost: the stored records of the connections behind the alerts. The alerts, the connection lines and the looked-up
names stay. The next start of a build with V85 creates the tables again, empty; it writes records for new alerts only. To
go further back, continue with "Rolling back V84". The SQLite steps are run against a real, filled file in
`store/sqlite/tests_v85.rs`.

### Rolling back V86

Schema V86 (4.10.0) adds four columns and nothing else. On `connection_lines`: `packets_out` (the packets the device sent)
and `tcp_seen` (which TCP segments were seen in each direction). On `dns_names`: `ttl` (the smallest lifetime in the newest
answer, in seconds) and `chain` (the CNAME names that led to the address). An empty column means "not recorded", as in every
row from before. V86 keeps the compatibility floor: a build that does not know V86 uses such a database as it is (SQLite;
on PostgreSQL an older build refuses it, [Going back without a
restore](updates.md#going-back-without-a-restore-from-460)) and leaves the columns empty. To remove them by hand anyway,
stop DENIS first (on a database at V87 or newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90",
"Rolling back V89", "Rolling back V88", "Rolling back V87"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE dns_names DROP COLUMN chain;
ALTER TABLE dns_names DROP COLUMN ttl;
ALTER TABLE connection_lines DROP COLUMN tcp_seen;
ALTER TABLE connection_lines DROP COLUMN packets_out;
UPDATE schema_version SET version = 85 WHERE version = 86;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE dns_names DROP COLUMN chain;
ALTER TABLE dns_names DROP COLUMN ttl;
ALTER TABLE connection_lines DROP COLUMN tcp_seen;
ALTER TABLE connection_lines DROP COLUMN packets_out;
PRAGMA user_version = 85;
```

What is lost: only those four figures; the connection lines, the names and the records kept with alerts stay. The next
start of a build with V86 adds the columns again, empty. To go further back, continue with "Rolling back V85". The SQLite
steps are run against a real, filled file in `store/sqlite/tests_v86.rs`.

### Rolling back V87

Schema V87 (4.10.1) adds one table and nothing else: `sign_in_addresses`, the addresses each account signed in from in the
last 30 days (at most 8 for an account), which the [sign-in limits](security.md#sign-in-limits-and-lock-out) use. V87 keeps
the compatibility floor: a build that does not know V87 uses such a database as it is (SQLite; on PostgreSQL an older build
refuses it, [Going back without a restore](updates.md#going-back-without-a-restore-from-460)). It keeps the known addresses
in memory only, and an account it deletes takes its rows along. To remove the table by hand anyway, stop DENIS first (on a
database at V88 or newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE sign_in_addresses;
UPDATE schema_version SET version = 86 WHERE version = 87;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE sign_in_addresses;
PRAGMA user_version = 86;
```

What is lost: only those addresses; the accounts and everything else stay. The next start of a build with V87 creates the
table again, empty, and fills it as people sign in. To go further back, continue with "Rolling back V86". The SQLite steps
are run against a real, filled file in `store/sqlite/tests_v87.rs`.

### Rolling back V88

Schema V88 (4.10.1) adds one column and nothing else: `switch_polls.poe_limit_pct`, how near the [PoE
group](switches.md) nearest to its own usage threshold was at a reading, in percent of that threshold. An empty column
means "not known", as in every row from before. V88 keeps the compatibility floor: a build that does not know V88 uses
such a database as it is (SQLite; on PostgreSQL an older build refuses it, [Going back without a
restore](updates.md#going-back-without-a-restore-from-460)) and leaves the column empty. To remove it by hand anyway,
stop DENIS first (on a database at V89 or newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE switch_polls DROP COLUMN poe_limit_pct;
UPDATE schema_version SET version = 87 WHERE version = 88;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE switch_polls DROP COLUMN poe_limit_pct;
PRAGMA user_version = 87;
```

What is lost: only that figure of the last readings. The next start of a build with V88 adds the column again, empty, and
`poe_budget` is judged again after three readings. To go further back, continue with "Rolling back V87". The SQLite steps
are run against a real, filled file in `store/sqlite/tests_v88.rs`.

### Rolling back V89

Schema V89 (4.10.1) adds one index and nothing else: `syslog_messages_entry`, the stored [syslog lines](syslog-input.md)
by sender entry, so the row cap can take the oldest lines of the entry that holds more than its share. V89 keeps the
compatibility floor: a build that does not know V89 uses such a database as it is (SQLite; on PostgreSQL an older build
refuses it, [Going back without a restore](updates.md#going-back-without-a-restore-from-460)). To remove it by hand
anyway, stop DENIS first (on a database at V90 or newer, take those off first: "Rolling back V92", "Rolling back V91", "Rolling back V90"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX syslog_messages_entry;
UPDATE schema_version SET version = 88 WHERE version = 89;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX syslog_messages_entry;
PRAGMA user_version = 88;
```

What is lost: nothing; an index holds no data of its own. The next start of a build with V89 makes it again. To go
further back, continue with "Rolling back V88". The SQLite steps are run against a real, filled file in
`store/sqlite/tests_v89.rs`.

### Rolling back V90

Schema V90 (4.10.1) adds three columns and one index: `switch_hourly.cpu_n`, `mem_n` and `poe_n`, how many readings of a
[switch](switches.md) the hour's processor, memory and PoE averages stand for, and `agent_outbox_weight`, the time and
size of each report in a remote agent's queue. An empty column means "not known", as in every row from before: the
charts then weigh such an hour by its answered readings, as they did before. V90 keeps the compatibility floor: a build
that does not know V90 uses such a database as it is (SQLite; on PostgreSQL an older build refuses it, [Going back
without a restore](updates.md#going-back-without-a-restore-from-460)). To remove it by hand anyway, stop DENIS first
(on a database at V91 or newer, take those off first: "Rolling back V92", "Rolling back V91"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX agent_outbox_weight;
ALTER TABLE switch_hourly DROP COLUMN poe_n;
ALTER TABLE switch_hourly DROP COLUMN mem_n;
ALTER TABLE switch_hourly DROP COLUMN cpu_n;
UPDATE schema_version SET version = 89 WHERE version = 90;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX agent_outbox_weight;
ALTER TABLE switch_hourly DROP COLUMN poe_n;
ALTER TABLE switch_hourly DROP COLUMN mem_n;
ALTER TABLE switch_hourly DROP COLUMN cpu_n;
PRAGMA user_version = 89;
```

What is lost: only those counts; the averages stay. To go further back, continue with "Rolling back V89". The SQLite
steps are run against a real, filled file in `store/sqlite/tests_v90.rs`.

### Rolling back V91

Schema V91 (4.11.0) adds one table, `equipment_config_files`: the [configuration files](config-files.md) stored for a piece
of equipment, compressed and encrypted. Their key is the settings row `config_files.key`, which exists only while there is a
file. V91 keeps the compatibility floor: a build that does not know V91 uses such a database as it is (SQLite; on PostgreSQL
an older build refuses it, [Going back without a restore](updates.md#going-back-without-a-restore-from-460)). It does
not show the files, and it **refuses** `denis secrets rotate`, a change of the data key and `denis secrets
downgrade-envelope` while the row `config_files.key` is there, because it does not know what that sealed row is; nothing is
changed by the refusal. Delete the files in the console of 4.11.0 first (the row goes with the last one), or remove both by
hand: stop DENIS first (on a database at V92, take that off first: "Rolling back V92"), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';
DROP TABLE equipment_config_files;
DELETE FROM settings WHERE key = 'config_files.key';
UPDATE schema_version SET version = 90 WHERE version = 91;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE equipment_config_files;
DELETE FROM settings WHERE key = 'config_files.key';
PRAGMA user_version = 90;
```

What is lost: every stored configuration file. Download those you still need before. To go further back, continue with
"Rolling back V90". The SQLite steps are run against a real, filled file in `store/sqlite/tests_v91.rs`.

### Rolling back V92

Schema V92 (4.11.0) adds one table, `finding_origins`: which interface each finding of a [linked
device](asset-management.md#one-device-several-interfaces) came from, and the work item it had, so that *Unlink* gives both
back. Nothing else changes, and V92 keeps the compatibility floor: a build that does not know V92 uses such a database as it
is (SQLite; on PostgreSQL an older build refuses it, [Going back without a
restore](updates.md#going-back-without-a-restore-from-460)). It links and unlinks as before: the findings and the work stay
with the device, and a record of a link it ended is not used later. To remove the table by hand anyway, stop DENIS first,
then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE finding_origins;
UPDATE schema_version SET version = 91 WHERE version = 92;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE finding_origins;
PRAGMA user_version = 91;
```

What is lost: only those records, with the copies of work items that were joined with the device's at a link: an interface
unlinked later leaves its findings and the work on them with the device. The findings and the work items themselves stay. To go further back,
continue with "Rolling back V91". The SQLite steps are run against a real, filled file in `store/sqlite/tests_v92.rs`.

### Rolling back V84

Schema V84 (4.9.0) adds the stored revision of the Traffic records and nothing else: a value that changes whenever a
relation, a looked-up name or a connection line is deleted (retention, a deleted device, deleting the connection
history) and whenever a lost connection record is counted, by whatever writes it, moved by triggers of the database
itself. On SQLite it is one settings row, `traffic.revision` (sixteen random bytes); on PostgreSQL it is a sequence,
`traffic_revision_seq`, which a write moves without locking a row. The Traffic page's Auto refresh compares it, so a
deleted record is never answered "unchanged". No table or column changes, and V84 keeps the compatibility floor: a
build that does not know V84 uses such a database as it is (SQLite; on PostgreSQL an older build refuses it, [Going
back without a restore](updates.md#going-back-without-a-restore-from-460)); its deletes fire the triggers, which
change only that revision. To remove it by hand anyway, stop DENIS first (on a database at V85 or newer, take that off
first: "Rolling back V92", "Rolling back V91", "Rolling back V90", "Rolling back V89", "Rolling back V88", "Rolling back V87", "Rolling back V86", "Rolling back V85"), then (the triggers first):

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TRIGGER IF EXISTS denis_traffic_revision ON edges;
DROP TRIGGER IF EXISTS denis_traffic_revision ON dns_names;
DROP TRIGGER IF EXISTS denis_traffic_revision ON connection_lines;
DROP TRIGGER IF EXISTS denis_traffic_revision ON connection_line_loss;
DROP FUNCTION IF EXISTS denis_traffic_revision();
DROP SEQUENCE IF EXISTS traffic_revision_seq;
UPDATE schema_version SET version = 83 WHERE version = 84;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TRIGGER IF EXISTS traffic_revision_edges_delete;
DROP TRIGGER IF EXISTS traffic_revision_names_delete;
DROP TRIGGER IF EXISTS traffic_revision_lines_delete;
DROP TRIGGER IF EXISTS traffic_revision_losses_insert;
DROP TRIGGER IF EXISTS traffic_revision_losses_update;
DROP TRIGGER IF EXISTS traffic_revision_losses_delete;
DELETE FROM settings WHERE key = 'traffic.revision';
PRAGMA user_version = 83;
```

Nothing is lost: without the row (SQLite) or the sequence (PostgreSQL) every Auto refresh of the Traffic page reads
the rows, as a press on **Refresh** does. **What V84 costs on SQLite:** every deleted relation, name or line row (a
retention pass, a deleted device) and every counted lost minute also rewrites the one settings row, in the same
transaction (best guess: a few microseconds a row; not measured). A new record fires no trigger. To go further back,
continue with "Rolling back V83". The SQLite steps are run against a real file in `store/sqlite/tests_v84.rs`.

### Rolling back V83

Schema V83 (4.9.0) adds two tables and three columns. `connection_lines` holds the record of each connection (one row
per connection or run of activity: device, other side, ports, start, duration, bytes when they can be told), with two
indexes; `connection_line_loss` counts, per minute and reason, the records that were not written. `edges` gets three
nullable columns, `protocol`, `protocol_why` and `port_basis`. Nothing an older program reads changes, and V83 keeps
the compatibility floor: a build that does not know V83 uses such a database as it is (SQLite; on PostgreSQL an older
build refuses it, [Going back without a restore](updates.md#going-back-without-a-restore-from-460)). It does not write,
delete or prune connection lines, so the space they take stays taken (and is in every backup) until a build with V83
runs again or the tables are dropped. To remove them by hand, stop DENIS first (on a database at V84 or newer, take
those off first), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE connection_line_loss;
DROP TABLE connection_lines;
ALTER TABLE edges DROP COLUMN port_basis;
ALTER TABLE edges DROP COLUMN protocol_why;
ALTER TABLE edges DROP COLUMN protocol;
UPDATE schema_version SET version = 82 WHERE version = 83;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's own database; SQLite 3.35 or newer for DROP COLUMN, which DENIS bundles)
DROP TABLE connection_line_loss;
DROP TABLE connection_lines;
ALTER TABLE edges DROP COLUMN port_basis;
ALTER TABLE edges DROP COLUMN protocol_why;
ALTER TABLE edges DROP COLUMN protocol;
PRAGMA user_version = 82;
```

Dropping a table drops its indexes with it. The file does not shrink: the freed pages are reused, or given back by
`VACUUM`. What is lost: the connection lines, the record of what was lost, and the protocol stored on relations. The
relations themselves stay, and nothing on the network changes. The next start of a build with V83 creates the tables
and columns again, empty. To go further back, continue with "Rolling back V82". The SQLite steps are run against a
real, filled file in `store/sqlite/tests_v83.rs`.

### Rolling back V82

Schema V82 (4.8.0) adds one table, `ai_use_daily`: the AI use overview, one line per device, AI service and day
(connections, bytes out and in, first and last time), with two indexes. No domain name, address or user name is in it.
Nothing else changes, and V82 keeps the compatibility floor: a build that does not know V82 uses such a database as it
is (SQLite; on PostgreSQL an older build refuses it, [Going back without a restore](updates.md#going-back-without-a-restore-from-460)),
it just does not record or show AI use. The two settings keys (`ai_use.enabled`, `ai_use.retention_days`) are ignored
by an older program. To remove the table by hand anyway, stop DENIS first (on a database at V83 or newer, take those
off first), then:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE ai_use_daily;
UPDATE schema_version SET version = 81 WHERE version = 82;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE ai_use_daily;
PRAGMA user_version = 81;
```

What is lost: the AI use overview's lines. The alerts of the AI service rules stay (an alert keeps its own evidence),
and the decisions per AI service are a setting and stay; no device is touched. The next start of a build with V82
creates the table again, empty. To go further back, continue with "Rolling back V81". The SQLite steps are run
against a real file in `store/sqlite/tests_v82.rs`.

### The delivery outbox has no switch

From 4.4 the channel messages (the alert stream, grouped incidents) are written to the outbox in the same database
step that moves the channel's cursor, and a sender sends them with retries; a receiver that is down, a restart or a
failover no longer loses a message, and a message is sent at least once, never exactly once (after a crash between the
send and the note that it was sent, the receiver may get it twice, with the same `Idempotency-Key` on a generic webhook).
There is no setting to turn the outbox off and no second, inline sending path: a switch that only stopped the sender
would leave messages piling up unsent. The way back is the rollback above (the cursors are not touched, so an older
build resumes from them). Notices (enforcement actions, MSP sessions, connector and capture problems) go through the
same outbox, one row per channel, so a channel that is down is retried on its own and the others are not held up.
Enforcement and MSP messages are sent in their own lane per channel, ahead of the alert stream: an alert that keeps
failing never delays them, and they are never folded into a summary. The figures are on
`/metrics` (`denis_delivery_queued`, `denis_delivery_oldest_seconds`, `denis_delivery_dead_total`,
`denis_delivery_dropped_total`, `denis_delivery_attempts_total`) and as Health warnings.

In the console, *Settings → Notifications* shows the same figures per channel (messages waiting and the age of the
oldest, delivered and given up on in 24 hours, the last success and error, from the database so they survive a
restart). **Send again those not delivered** on a channel, and **Send again** on a row of the *Deliveries* list, queue
a given-up message once more (alerts up to 7 days old); both are audited. The SIEM incidents stream and the command-line
webhook are channels of the same queue. A message is kept 30 days after it was delivered and 90 days after it was given
up on; waiting messages are never pruned by count.

### Rolling back control schema C2 (4.10.0)

4.10.0 adds one column to the MSP's operators in the control store: `must_change` (a technician made or given a new
password in the console must choose their own first). It is the version 8 of the SQLite `control.db` and the control
schema `C2` of PostgreSQL (`denis_control`). The step is additive and runs again without harm.

* **SQLite:** nothing to do. An older DENIS opens a `control.db` of version 8, neither reads nor writes the column and
  keeps working (tested: `schema_v8_adds_the_password_change_flag_runs_twice_and_an_older_build_still_works`). A
  technician who still had to change the password can then sign in with the one-time password without being asked.
  A control store from a 4.10.0 backup is refused by an older restore (its version is higher); restore it with 4.10.0.
* **PostgreSQL:** an older DENIS refuses a control schema newer than its own (`C2`, newer than this build). Stop DENIS
  on every node, then take the column off and the marker back:

  ```
  ALTER TABLE denis_control.operators DROP COLUMN IF EXISTS must_change;
  UPDATE denis_control.schema_version SET version = 1;
  ```

  Then start the older DENIS. (documented; the PostgreSQL step was compiled, not run against a server in this change.)

### Rolling back control schema C3 (4.10.1)

4.10.1 adds one table to the control store: `operator_addresses`, the addresses an MSP technician signed in from in the last
30 days (at most 8 for a technician). It is the version 9 of the SQLite `control.db` and the control schema `C3` of
PostgreSQL (`denis_control`). The step is additive and runs again without harm.

* **SQLite:** nothing to do. An older DENIS opens a `control.db` of version 9, neither reads nor writes the table and keeps
  working. A control store from a 4.10.1 backup is refused by an older restore (its version is higher); restore it with
  4.10.1.
* **PostgreSQL:** an older DENIS refuses a control schema newer than its own (`C3`, newer than this build). Stop DENIS on
  every node, then take the table off and the marker back:

  ```
  DROP TABLE IF EXISTS denis_control.operator_addresses;
  UPDATE denis_control.schema_version SET version = 2;
  ```

  Then start the older DENIS (to go before 4.10.0, continue with "Rolling back control schema C2"). (documented; the
  PostgreSQL step was compiled, not run against a server in this change.)

### Rolling back control schema C4 (4.10.1)

4.10.1 adds a second table to the control store: `remote_used_hosts`, the portal names that customers who had connected gave
up; such a name is never given to another customer. It is the version 10 of the SQLite `control.db` and the control schema
`C4` of PostgreSQL (`denis_control`). The step is additive and runs again without harm.

* **SQLite:** nothing to do. An older DENIS opens the file, does not read the table and keeps working; a name released while
  the older DENIS runs is not kept.
* **PostgreSQL:** stop DENIS on every node, then take the table off and the marker back (the names kept are lost):

  ```
  DROP TABLE IF EXISTS denis_control.remote_used_hosts;
  UPDATE denis_control.schema_version SET version = 3;
  ```

  Then start the older DENIS (to go before 4.10.1, continue with "Rolling back control schema C3"). (documented; the
  PostgreSQL step was compiled, not run against a server in this change.)

### Recovery codes after going back (4.10.0)

4.10.0 stores the recovery codes of the authenticator app in a new form and converts the existing ones about a minute after
its start (after an update: once the new version is confirmed). There is no schema step and the compatibility floor stays, so
an older DENIS opens the database, but it does not know the new form: it **refuses** every converted recovery code
and every one made with 4.10.0. Nothing is let through that should not be.

* **Not affected:** the password with a code from the app, passkeys, single sign-on.
* **An update that goes back by itself** before it was confirmed has converted nothing; only codes made with 4.10.0 in those
  minutes are refused afterwards.
* **Before you go back by hand:** make sure that at least one administrator can sign in with the app or a passkey, not only
  with a recovery code.
* **After going back:** everybody who wants recovery codes makes new ones (*My account* → *New recovery codes*, with the
  password and a code from the app). Somebody without the app is reset by an administrator (*Users* → *Reset*) or on the
  host with `denis user reset-mfa <name>`. The next update to 4.10.0 or later converts such codes again; converted codes that
  were not used or replaced work again there.
* **Restoring the copy made before the update** brings back the codes as they were then, for the older version too. Codes
  used since that copy work again.
* **High-availability pair:** update both nodes. If a node with an older version takes over, it refuses recovery codes
  until a node with 4.10.0 leads again.

There is no command that changes the codes back: the earlier form cannot be worked out from the new one.

## Refreshing the threat list

`--threat-list bad-ips.txt` is re-read whenever the file changes, so refreshing it is a cron job that replaces the
file (write to a temporary name and rename, so DENIS never reads a half-written file). If the new file is broken,
DENIS keeps the old list and logs a warning. For the public blocklists (abuse.ch Feodo Tracker, ThreatFox and URLhaus, Spamhaus DROP and
ASN-DROP, the Tor exit list) DENIS can fetch and
refresh itself, opt-in under *Settings* → **Data** → **Threat list sources**, see
[Detection rules › `threat_list_match`](detection-rules.md#threat_list_match-contact-with-a-known-bad-address-needs---flows-and-a-threat-list).

## Logs

DENIS logs to standard error (systemd: `journalctl -u denis`). `RUST_LOG=debug` adds detail. Secrets (webhook
URLs, keys, passwords, tokens) are never logged.

## Details from the console

Explanations that used to be printed on the console screens. The console shows a short version behind the small (i) button after the label it explains; "More in the docs" in it leads here.

* Health: problems come first, in groups. Then one row for each function, also for the ones that are off, then this server and its background work. See [The Health page](#the-health-page).
* How often the newest local backup is also pushed to your configured backup upstream, independent of the schedule above.
* 1 to 1095 days (3 years). 180 days (6 months) is a reasonable default; a busy network with flow accounting on can generate a large database over long periods, so keep this as short as your reporting needs allow.
