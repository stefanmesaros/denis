# Configuration files (keep a copy of a device's configuration)

From 4.11.0 you can keep configuration files with your equipment: the running configuration of a switch, the export of a
firewall, the backup file of a controller. You save the file from the device yourself and store it in DENIS under
*Network → Equipment*; when you need it, you download it again.

* **DENIS does not fetch the file from the device and never sends one to a device.** It is a safe place for a file you
  made. To restore a configuration, download the file and use the device's own way of loading it.
* **DENIS does not look into the file.** It shows its name, size, time and who stored it, and says when a file has the
  same content as an earlier one of the same equipment. It shows no difference between two files.
* Being told *that* a configuration changed is another function: [Configuration changes](config-changes.md).

## Who can read the files

A configuration file often holds passwords, SNMP communities, VPN keys and hashes. Treat the right to download it like the
right to know those.

| Who | List | Store | Download, delete |
|---|---|---|---|
| Administrator of the whole installation | yes | yes | yes, with the password again (or the proof the account has instead) |
| Site administrator, editor, viewer | no | no | no |
| API token, AI assistant (MCP) | no | no | no |
| **An MSP with Full access** | **yes** | **yes** | **yes**, with a second factor of the last 10 minutes |
| An MSP with Read only, or Read and write | yes (the list, not the contents) | no | no |
| A console started with `--insecure-no-auth` | yes (the list) | no | no |

**If a company manages your DENIS through the MSP connection and you gave it Full access, it can read the stored
configurations, with every password in them.** There is no separate switch for this. If you do not want it, lower the
[level](msp-management.md#levels) or do not store such files here. An MSP that hosts your console on its own DENIS can open
that console as an administrator, and then has the same rights.

**Every download is in the audit log**, with the name of the person (or `msp:<MSP>:<technician>`), the equipment, the file
name and its SHA-256. The entry is written before the file leaves: if it cannot be written, there is no file. Storing and
deleting are recorded too. Nothing of a file's content is ever in the audit log, in a log file, in the
[diagnostic bundle](operations.md), in a report or in an export.

## Store a file

1. Save the configuration from the device (for example `show running-config`, an export, or the backup function of the web
   page). If the device can leave out or encrypt the secrets in it, prefer that.
2. *Network → Equipment*, the menu **⋯** of the row, **Configuration files…**. When there are files already, the row shows
   how many; a press on that opens the same window.
3. Choose the file, write a note if you like ("before the VLAN change"), **Store the file**.

Limits:

| What | Limit |
|---|---|
| One file | 8 MB (8,388,608 bytes) |
| Files for one piece of equipment | 20. The oldest is never removed by itself: DENIS refuses the next one until you delete one |
| Files of an installation (or of one tenant) | 2,000, and 1 GB as stored (compressed) |
| File name, note | 120 and 200 characters |

An MSP stores files of the same size through the connection. That needs 4.11.0 on both sides: when the customer's DENIS is
older, a file above 2 MB is refused with a sentence that says so. Only one such file at a time is sent to a customer.

## Download and delete

**Download…** and **Delete…** ask for your password. An account that signs in with single sign-on, or only with a passkey,
needs a sign-in of the last 10 minutes instead; an MSP's technician needs a second factor of the last 10 minutes.

When you delete a switch or a connector, its files stay, and the dialog says so. They are then listed under the table, as
files of equipment that is no longer set up, until an administrator deletes them. Files are not removed by age, and not by
a device being merged or deleted. *Erase all data* keeps them, as it keeps the other settings and the equipment itself.

## How they are stored

Each file is compressed and encrypted (AES-256-GCM) in DENIS's own database, under a key made only for these files. That key
is encrypted like every other secret, so in the end `secrets.key` opens it ([Key management](key-management.md)).

* **Backups** of DENIS contain the files and their key, both encrypted, also a backup made without secrets: nobody could
  enter such a file again. They open after a restore only with the same `secrets.key`. The files make each backup larger.
* **Changing the data key or the master key** works as before; the files themselves are not rewritten.
* **When `secrets.key` is not the right one** DENIS starts, the list is shown, and storing and downloading are refused with
  the reason. Nothing is removed: put the right `secrets.key` back. A delete still works. Until then a change of the keys is
  refused as well. If the right key is lost, the files are lost: delete them, and with the last one the unusable key goes
  too, so new files can be stored. The same is true after `denis tenant import` of a tenant from another installation without
  its key: the files came along, and nothing here can open them.
* **Going back to 4.10.** An older version does not show the files and leaves them alone. It refuses to change or convert the
  keys while the files' key is there, because it does not know that row; nothing is damaged by the refusal. See [Rolling back
  V91](operations.md#rolling-back-v91) to remove the files first.

## API

The routes are in the [API reference](api.md#configuration-files-4110). They need a signed-in administrator; an API token
is refused.
