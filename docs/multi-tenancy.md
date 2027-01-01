# Multi-tenancy: separate customers on one installation

An installation that never adds a tenant behaves exactly as before — nothing below changes anything
until you run `denis tenant add`. With a tenant, DENIS gives a second (or hundredth) customer their
own database, detector, background jobs and console, served from the same running process, with
nothing of one customer reachable from another.

## Adding a tenant

```bash
denis tenant add acme --name "Acme"
denis tenant set-hosts acme acme.msp.example
```

`add` only records the tenant; the next start of `denis run` creates its database
(`<data dir>/tenants/acme.db`), starts its runtime and console, and makes its first
administrator with a one-time password — the same way an installation's own first start does. The password is written
to `first-admin-password` in the tenant's own data folder (`<data dir>/tenants/acme/first-admin-password`, readable by
the service account only; the log says only where it is), must be changed at the first sign-in on the tenant's host
name, and the file is removed then.
`set-hosts` gives it the host name its console answers on (a request's `Host` header picks the
tenant); pass no hosts to clear them, and a host already claimed by another tenant is refused.
A tenant added while DENIS is running is served after the next restart.

Once added, a tenant has its own:

* database, detector and background jobs (capture, polling, alerting, backups);
* users, branding, settings, integrations, notification channels and audit log;
* agent tokens — issued in that tenant's console, or with
  `denis agent-token issue --tenant acme`, and reporting into that tenant only, through the same
  ingest port as every other tenant.

**Install-wide settings** (updates, restart, TLS, capture interfaces, the license (one per installation: the active devices of all tenants are summed against it, see [Licensing](licensing.md#tenants-inside-one-installation)), KEV/GeoIP data,
single sign-on) are refused in a tenant's console — they answer "managed by the operator of this
installation". Port control (NAC) is configured per tenant.

Other commands: `denis tenant list`, `denis tenant suspend <id>` / `resume <id>`, and
`denis tenant limit <id> [key] [value]` (below).

**Suspending a tenant stops everything, without a restart.** A running `denis run` notices the change
within a few seconds: the tenant's agents get `503`, its console refuses requests, and every one of
its background jobs (notification channels, SIEM export, port-control connectors, cloud and scanner
imports, backups, Autopilot and its phone subscribers) is stopped. Two jobs keep running, because a
suspension stops new work and never the way back: the one that releases enforcement actions when their
time ends, and the one that compares the action ledger with the equipment. A block set for an hour still
ends after the hour while the tenant is suspended. From 4.6.2 the second one only reads and releases while the tenant
is suspended (or no longer in the control store): a block that was weakened on the device is not put back, and the
action says why (*This tenant is suspended*). Since 4.10.1 this also holds when
DENIS is started while a tenant is suspended: the tenant is loaded with only those two jobs running, and a resume needs
no restart. Nothing is deleted, and the agents
keep their spool and send it after a resume. `resume` accepts the agents again at once and starts the
jobs that can be rebuilt; the few that own something that cannot be rebuilt (one-off tasks) stay
stopped until the next restart of DENIS.

### Limits and the outbound allow-list (set by the MSP, not by the tenant)

A tenant's own administrators cannot change these; they live in the control store:

```bash
denis tenant limit acme                                  # show all, with their defaults
denis tenant limit acme ingest.agent_backup_quota_mb 5000
denis tenant limit acme egress.allow "10.20.0.0/16, siem.acme.example"
denis tenant limit acme ingest.agent_backup_quota_mb     # no value: back to the default
```

| Key | Meaning | Default |
|---|---|---|
| `ingest.max_concurrent_applies` | Agent reports applied (or waiting for the tenant's apply lock) at once. More are answered `429` with `Retry-After`; agents retry. One agent has at most one of them (4.10.1). Read at start. | 4 (1-64) |
| `ingest.max_requests_per_minute` | Requests per minute for one agent token (`429` beyond it). `0` = no limit. | 120 |
| `ingest.agent_backup_quota_mb` | Total size of the backups this tenant's agents may upload (counting what pruning to the keep count frees). Past it an upload gets `507` and Health shows a warning to that tenant. `0` = no limit. A single upload is still capped at 500 MiB. | 20480 |
| `storage.own_backups_max` | How many own backups the tenant may have, by hand and by schedule together, in every place (4.10.1). At the limit a backup by hand is refused (`507`, code `tenant_backup_limit`), and a scheduled one takes the place of the oldest scheduled one (when there is none, it is refused and reported as a failed backup). Lowering the limit removes nothing. Independent of it, no backup is made that would leave less than 5 % of the disk (at most 5 GiB) free. `0` = no limit. | 30 |
| `egress.allow` | Addresses, CIDR networks or host names the tenant's integrations may reach although they are private (see below). | empty |

The limits apply to a running DENIS within seconds. If the control store cannot be read for a moment, the tenant keeps the limits and the allow-list it had (a read error is never taken for "nothing set"), a suspend or resume is still applied, and Health shows *Tenant limits from the control store* after three failed looks in a row; the next successful look applies the current values. If it cannot be read when DENIS starts, the tenant starts with the built-in defaults and no extra allow-list (the most restrictive state the code has; nothing is widened) until it can. An upload is streamed to disk (never held whole in
memory) and refused as soon as it passes the cap or the quota, leaving no partial file.

### What a tenant's integrations may connect to

Every tenant except `default` is untrusted with the MSP host's network position. For a tenant's webhooks
and notification channels (including mail servers), SIEM export, port-control connectors (HTTP APIs and
SNMP switches), cloud, CMDB and scanner imports, directory (LDAP) servers and AI endpoints, DENIS refuses
to connect to: loopback, link-local (including the cloud metadata address 169.254.169.254), unspecified,
multicast and broadcast addresses, **the DENIS host's own addresses**, and private ranges (RFC 1918,
100.64.0.0/10, IPv6 unique-local fc00::/7), unless the MSP allow-lists them for that tenant with
`egress.allow`. A host name is resolved and **every** address it resolves to is checked, at connect time
and on the address actually used (a name that answers differently the second time cannot reach a denied
address); a name pointing partly at a denied address is refused whole. The `default` tenant is unchanged.

A tenant's switches and firewalls usually sit in the customer's private network: allow-list the
customer's range (and nothing wider) for the tenant, for example `10.20.0.0/16`. An unreachable target
shows the refusal in the connector's or channel's own error text.

## Moving a customer in or out

```bash
denis tenant export acme --to acme-2026-10-01.db
denis tenant import acme --from acme-2026-10-01.db --name "Acme"
```

`export` writes a tenant's database out as a standalone DENIS database — safe to run while DENIS
is up, openable with `denis serve --db`, runnable as its own installation, or imported elsewhere.
`default` exports the installation's own database. `import` brings a standalone database (an
installation's `denis.db`, a backup, another installation's export) in as a new tenant; the source
file is never changed. Everyone signs in again after an import (from 4.10.1); accounts and passwords are as they were when
the file was made, so go through them if any was switched off or changed since. An imported customer's agents need their existing token rewritten with the
tenant's prefix (`dat_<id>_…` instead of `dat_…`) — tokens are stored hashed, so DENIS cannot do
this for you.

**Removing a tenant.** Stop DENIS first (the command refuses while it runs). `denis tenant delete acme --yes` removes the registration (console host names, limits, operator
memberships) and renames the tenant's database file to `acme.db.deleted`; delete that file yourself when you are sure.
On a PostgreSQL installation (`--database-url`, Experimental) it drops the tenant's schema and role with everything in
them, for good. `default` cannot be deleted. Since 4.10.1 the tenant's folders (its backups and those of its agents, in
every place for backups) are renamed too, to `acme.deleted-<time>`; a place whose disk is not there is named, and is left
for you to clean. The deletion is in the audit log of the installation (`tenant.delete`; one that failed half way is `tenant.delete_failed`, 4.11.0).

When enforcement actions of the tenant are still in force on its equipment (blocks, quarantines, ports), DENIS never
releases them once the tenant is gone, so since 4.10.1 the command stops and asks you to choose:

* `denis tenant delete acme --yes --release-first`: the command releases each action, reads the device
  back, counts again what is in force and then deletes the tenant. If one cannot be released (a device that does not
  answer) or the count is not zero, nothing is deleted, and DENIS tries it again after it starts.
* `denis tenant delete acme --yes --leave-actions-in-force`: deletes the tenant and leaves the actions on the equipment
  for good; you undo them there by hand. The number is written to the audit log.

If a tenant is no longer in the list of tenants but its database file (on PostgreSQL: its schema) is still there, the
command cannot count its actions and deletes nothing. Check its equipment, then add `--delete-uncounted` (4.10.1).

You can also release them in the tenant's console first. The release was tested against stand-ins, not on real equipment
through this command (it uses the same path as the release of a timed action).

**Using an id again (4.10.1).** `denis tenant add` and `denis tenant import` refuse an id while files of an earlier tenant
with that id are there, and name them: a new customer never sees the backups of the one before. A running DENIS that
still holds the deleted tenant does not serve the new one from it: the new tenant's console answers `503
tenant_not_running` and its agents get `503` until DENIS is restarted.

**Tenants in PostgreSQL (Experimental).** `denis tenant move-to-postgres --database-url ...` copies the control store
and the tenants' SQLite files into the database of an installation that runs with `--database-url`, so a pair of nodes
can run the same tenants. Stop DENIS first; `--dry-run` shows what would happen. The SQLite files stay untouched, every
table is checked afterwards, and the command can be run again after an interruption. See
[High availability](high-availability.md#the-control-schema-and-tenant-schemas-on-postgresql-44).

**Secrets from another installation are not carried over.** Sealed secrets (connector credentials,
channel webhooks and passwords, AI keys) can only be read with the key of the installation that
sealed them. On import, a secret this installation cannot read is removed and listed as "enter again" (Settings shows what is missing, the same notice as after
restoring a backup), and an audit entry `tenant.secrets.reentry_required` names them. It never stops
the import. Secrets that do decrypt (an export from this same installation) are kept. At a later start nothing is removed
because of a wrong key: when a tenant's data key does not open with the current `secrets.key`, or that file is missing,
the tenant is not opened (503) and its database stays as it is until the right key is back (4.10.1).

**A database knows which tenant it belongs to.** Each tenant database carries its tenant id (stamped when
the tenant is created or imported; older databases are stamped at their first open). A file placed in
another tenant's slot (for example restoring `acme.db` over `globex.db`) is refused with a clear error and
that tenant is left out, 503, instead of serving the wrong customer's data.

## MSP operator accounts

Separate from each tenant's own users, an **operator** is a technician who works across customers
without having a separate login in each one:

```bash
denis operator add alex                  # prints a one-time password, shown once
denis operator grant alex acme editor    # role: viewer, editor or admin
denis operator revoke alex acme
denis operator disable alex              # ends their sessions; enable reverses it
denis operator reset-password alex
denis operator delete alex
```

An operator signs in at `/operator.html` on the installation's own console, sees the tenants
they have been granted and each one's device count, open alerts, sites and last agent report, and
opens one to work inside it with the granted role. An operator who has a second factor sees these figures only after
proving it in this session (4.10.1). That tenant's own audit log records them as
`operator:<name>`, not as one of the tenant's own users; the tenant's own sign-in policy (SSO,
required 2FA) does not apply to them, and they cannot use the tenant's own account pages. Access
is re-checked on every request, so a revoke or disable takes effect immediately, not at next
sign-in.

**The commands work while DENIS runs (4.9.0).** Operators, MSP customers, tenants, the portal domain and the MSP
signing key are kept in the control store, the file `control.db` in the data directory (with `--database-url`, the
schema `denis_control`). DENIS creates the file at its first start, and every `denis operator`, `denis tenant` and
`denis msp` command writes that same file, so the running DENIS sees the change at its next request: an operator
added and granted signs in at once, without a restart (verified by a test that starts DENIS and adds the operator
afterwards). Give the commands the data directory of the running DENIS (`--data-dir` or `DENIS_DATA_DIR`; without
it `denis operator` and `denis tenant` use the current folder, `denis msp` the folder of `--db`): pointed elsewhere, a
command writes a `control.db` of its own that the running DENIS never reads. Up to 4.8 an
installation that had no `control.db` when DENIS started ran on a store in memory, and an operator added afterwards
was refused (`invalid_credentials`) until a restart. Nothing has to be moved for 4.9.0: what was written to the file
by a command is read at the first start, and the store in memory was empty at every start.

**When the file cannot be created** (a data directory DENIS may not write, its permissions), DENIS still starts
and the console works, but every change to the control store is refused instead of being kept in memory until the
next restart: the routes of the MSP administration answer `503` with the code `control_store_not_durable`, and
Health shows a warning with the same code, the file and the reason. Give the DENIS service write access to its data
directory and restart DENIS. A `control.db` that is there but cannot be opened stops the start, as before.

**The control store in backups (4.9.0).** Every backup of the installation's own database on SQLite carries a snapshot
of `control.db` (operators and their second factors, remote customers, the link signing keys, tenants and their host
names, MSP settings), taken consistently, sealed values still sealed with `secrets.key`, without sessions and handoff
codes. A tenant's backup, a tenant export and the copy sent to an MSP with `--backup-upstream` never carry it: the
MSP's copy restores the database only, and the operators and customer links come back from the installation's own
local backup; a backup imported as a tenant loses its control part. When the control store cannot be taken, the backup
of the database is still made, without it, and this is said in the backup itself, the audit log and Health
(`backup_without_control_part`). `denis restore <backup>` (DENIS stopped, run as the service's user) checks the
backup and its control part first, then puts both in place and keeps the files that were there as
`*.before-restore-<time>`; a backup made before 4.9.0 restores the database and leaves `control.db` alone. What a
restore of the control part brings back and takes away (operators deleted since are back, customers paired since must
pair again, tenants created since are no longer listed) and what happens on another installation's key (an operator's
authenticator app that does not open refuses codes until `denis operator reset-factors <name>`; a link key that does not
open signs nothing) is in [Operations](operations.md#backup-and-restore). On PostgreSQL the control store is the schema
`denis_control` in the database: the console backup dumps only the store's own schema and does not hold it; it is kept
by the dump before an update and by the database's own backup (documented; not run on a real PostgreSQL server).

**Second factor (4.1).** Every operator can enrol a second factor on the operator page: an
authenticator app (TOTP) or a passkey, enrolled and removed only with
the password (and a fresh proof once a factor exists). It is required, not optional, wherever an
operator reaches a customer remotely: opening an MSP customer and every request after it need an
enrolled factor and a proof in the current session, and dangerous requests need a proof from the last
10 minutes. Changing the MSP's customer list needs a factor, a fresh proof and the password.
Since 4.7.0 an operator who has a factor enrolled also proves it in the current session before working
in a tenant of this installation (including `default`). Since 4.10.1 the operator page asks for it right
after the password: until the proof it shows no customer, tenant or figure, and every other request of
that session is refused (code `stepup_required` on the operator page's own routes, `operator_stepup_required` in the
console of a tenant).

**Requiring it.** `denis operator require-factor on` asks every operator for a second factor, also for
the tenants of this installation: one without it can only set it up (`operator_second_factor_required`).
An installation whose first operator is made with 4.10.1 or newer starts with it on; an existing one stays
as it is until you switch it on (the Technicians card says so). While it is off, an operator without a factor
still opens a tenant of this installation with the password alone, so let every operator enrol one. `off` takes
it back, and without a word the command says what is set. A factor can be set up and proved also with remote
customer management switched off; it needs only the installation's secret key. Setting up the first factor of an
operator is announced on every notification channel, because until then the password alone is enough to do it.

`denis operator reset-factors <name>` removes an operator's factors and, since 4.10.1, signs them out everywhere. Wrong codes lock the session they
were typed in, and 25 wrong ones of all sessions together lock the operator's other sessions (with an
announcement: somebody may know the password), never one that has proved a factor before. An operator keeps
at most 20 sessions; a further sign-in ends the oldest. What `denis operator` changes from the shell is in
the installation's audit log like a change made in the console (`msp.technician.*`, by `command line`). Proof times are kept in memory
only, so a restart or a failover asks for a new proof. See [MSP management](msp-management.md).

## What isolation means in practice

Every route is checked against the signed-in tenant: no response, export, backup, notification
channel or alert ever contains another tenant's data, and a request naming another tenant's ids
(a device, an agent, a user) is refused as if it did not exist. Install-wide enrichment data
(reverse DNS, GeoIP) is shared, by design, since it describes the public internet, not a customer.

## Known limits

Isolation of *data* is built into the structure (each tenant has its own database, users, detector,
alerts and console, and a request is checked against the tenant of its host name). Isolation of
*capacity* and of some operational controls is not complete. Plan for about ten trusted tenants per
installation; more works but these limits start to matter.

* **A tenant that fails to load does not stop the others.** If one tenant's database cannot be opened
  (for example it is corrupt, it was left on a newer schema, or it belongs to another tenant), DENIS
  logs it, starts everything else, and answers 503 on that tenant's host until the cause is fixed and
  DENIS is restarted. Check the log after every start and after every update. The automatic backup
  taken before an update covers **every** tenant's database, and an automatic rollback restores all
  of them (the newer files are kept next to them), so the old program never meets a database it
  refuses.
* **Shared limiters.** The password-check gate (Argon2; at most four checks at once, one place kept for people who are already
  signed in) and the throttle on bad agent tokens (per
  source address) are shared, so one tenant's sign-in storm or token guessing can slow or lock out
  another's. Agent ingest itself has per-tenant apply locks, concurrency, request rate and backup
  quota (above).
* **One master key for the whole installation, one data key per tenant (4.4).** Each tenant's sealed secrets are encrypted
  with a data key of that tenant, which the one installation key (`secrets.key`) opens, so anyone who holds that key and
  the database can still read every tenant's secrets. A ciphertext copied from one tenant's database into another's
  does not open (the tenant is part of what is authenticated). The data key can be changed per tenant and the master key
  on request ([Key management](key-management.md)). Installations that have not yet started 4.4 still have the one key
  for all; the first start of 4.4 moves them ([Security](security.md#upgrading-the-secret-format-44)). A tenant imported from **another installation** brings secrets
  sealed under that installation's key: connector credentials are removed and listed to be entered
  again, and authenticator apps (which are never removed: that would switch the second step off) do
  not open here, so those people's codes are refused. The import's audited notice
  (`tenant.secrets.reentry_required`) lists both; reset each listed authenticator app (*Users*, or
  `denis user reset-mfa`) so the person sets it up again.
* **Disk use is only partly bounded.** Agent backups have a per-tenant byte quota, a tenant's own backups are limited in number, and no
  backup is made that would leave less than 5 % of the disk (at most 5 GiB) free; a tenant's own data
  growth is limited by its retention settings, not by a size cap, so one tenant can still fill the
  disk for all.
* **A new tenant needs a restart** to start its
  jobs and console (tenants are loaded when DENIS starts). `denis tenant delete` removes a tenant (above).
* **Shared enrichment data.** Reverse DNS and GeoIP lookups are installation-wide, by design.
* **No link to a tenant's console in mails.** `--public-url` is the `default` tenant's address. A
  tenant's scheduled report emails and automatic enforcement notices carry no console link; the
  notice says where to find the action instead.
* **High availability with tenants is Experimental (4.4).** With `--database-url` the tenants live in the database
  (a schema and a database role each) and both nodes of a pair run them; tenants still in SQLite files are refused at
  start until `denis tenant move-to-postgres` has copied them. Not measured with many tenants yet. See
  [High availability](high-availability.md#the-control-schema-and-tenant-schemas-on-postgresql-44).
* **A loopback name from elsewhere reaches no tenant** (4.10.1): with tenants, a request whose `Host` is `localhost` or a
  loopback address belongs to the default tenant only when it comes from the computer itself (or DENIS listens on loopback
  only). Behind a published container port the request comes from the container network and gets a 404 that says so: start
  DENIS with `--allowed-host localhost` (`DENIS_ALLOWED_HOSTS`), and publish the port on `127.0.0.1` only.
* **Accounts a technician made stay** (4.10.1): an account that an operator's technician made in a tenant's console does
  not end when the technician leaves. The Users page marks it ("made by a technician who has left"); the tenant's
  administrator decides. Accounts made before 4.10.1 have no mark (the audit log names their maker).
* **Reverse proxies must pass the host name through** (`proxy_set_header Host $host;`). A proxy that
  rewrites the host to `127.0.0.1` sends every tenant's traffic to the default console, where the
  credentials do not match (it fails closed, but nobody can sign in).

## Not yet built

* Single sign-on and passkeys inside a tenant's own console.
* A tenant's console shows install-wide controls as "managed by the operator of this
  installation" rather than hiding them outright.

* Tenants on PostgreSQL are built but **Experimental** (4.4): see the limit above. Not done: measuring 10, 50 and 100
  tenants and a run on a managed PostgreSQL service. No number of tenants per server is promised on PostgreSQL.

## Details from the console

Explanations that used to be printed on the console screens. The console shows a short version behind the small (i) button after the label it explains; "More in the docs" in it leads here.

* A row per site (device count, open alerts, last report). Useful once you manage more than a couple of sites — an MSP with several customers, or one business with several branches.
* How many of each customer's uploaded backups this install keeps: the newest one of each day first, then further ones (4.10.1); what goes over the number is removed automatically. Only relevant once customers push backups here.
