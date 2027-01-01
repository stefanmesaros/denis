# Konfigurationsdateien (eine Kopie der Konfiguration eines Geräts aufbewahren)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/config-files.md).*

Ab 4.11.0 können Sie Konfigurationsdateien bei Ihrer Ausstattung aufbewahren: die laufende Konfiguration eines
Switches, den Export einer Firewall, die Backup-Datei eines Controllers. Sie sichern die Datei selbst vom Gerät und
speichern sie in DENIS unter *Netzwerk → Ausstattung*; wenn Sie sie brauchen, laden Sie sie wieder herunter.

* **DENIS holt die Datei nicht vom Gerät und sendet nie eine an ein Gerät.** Es ist ein sicherer Ort für eine Datei,
  die Sie erstellt haben. Um eine Konfiguration wiederherzustellen, laden Sie die Datei herunter und laden sie auf dem
  Weg, den das Gerät dafür vorsieht.
* **DENIS schaut nicht in die Datei.** Es zeigt ihren Namen, ihre Größe, die Zeit und wer sie gespeichert hat, und
  sagt, wenn eine Datei denselben Inhalt hat wie eine frühere desselben Geräts. Einen Unterschied zwischen zwei
  Dateien zeigt es nicht.
* Zu erfahren, *dass* sich eine Konfiguration geändert hat, ist eine andere Funktion:
  [Konfigurationsänderungen](config-changes.md).

## Wer die Dateien lesen kann

Eine Konfigurationsdatei enthält oft Passwörter, SNMP-Communitys, VPN-Schlüssel und Hashes. Behandeln Sie das Recht,
sie herunterzuladen, wie das Recht, diese zu kennen.

| Wer | Auflisten | Speichern | Herunterladen, löschen |
|---|---|---|---|
| Administrator der gesamten Installation | ja | ja | ja, mit erneuter Eingabe des Passworts (oder dem Nachweis, den das Konto stattdessen hat) |
| Standortadministrator, Bearbeiter, Betrachter | nein | nein | nein |
| API-Token, KI-Assistent (MCP) | nein | nein | nein |
| **Ein MSP mit Vollzugriff** | **ja** | **ja** | **ja**, mit einem zweiten Faktor aus den letzten 10 Minuten |
| Ein MSP mit „Nur lesen“ oder „Lesen und Schreiben“ | ja (die Liste, nicht die Inhalte) | nein | nein |
| Eine mit `--insecure-no-auth` gestartete Konsole | ja (die Liste) | nein | nein |

**Wenn ein Unternehmen Ihr DENIS über die MSP-Verbindung verwaltet und Sie ihm Vollzugriff gegeben haben, kann es die
gespeicherten Konfigurationen lesen, mit jedem Passwort darin.** Einen eigenen Schalter dafür gibt es nicht. Wenn Sie
das nicht wollen, senken Sie die [Stufe](msp-management.md#stufen) oder speichern Sie solche Dateien nicht hier. Ein
MSP, der Ihre Konsole auf seinem eigenen DENIS betreibt, kann diese Konsole als Administrator öffnen und hat dann
dieselben Rechte.

**Jedes Herunterladen steht im Audit-Protokoll**, mit dem Namen der Person (oder `msp:<MSP>:<technician>`), der
Ausstattung, dem Dateinamen und seinem SHA-256. Der Eintrag wird geschrieben, bevor die Datei hinausgeht: Kann er
nicht geschrieben werden, gibt es keine Datei. Auch das Speichern und das Löschen werden aufgezeichnet. Vom Inhalt
einer Datei steht nie etwas im Audit-Protokoll, in einer Logdatei, im [Diagnosepaket](operations.md), in einem Bericht
oder in einem Export.

## Eine Datei speichern

1. Sichern Sie die Konfiguration vom Gerät (zum Beispiel mit `show running-config`, einem Export oder der
   Backup-Funktion der Weboberfläche). Kann das Gerät die Geheimnisse darin weglassen oder verschlüsseln, ziehen Sie
   das vor.
2. *Netzwerk → Ausstattung*, das Menü **⋯** der Zeile, **Konfigurationsdateien…**. Gibt es schon Dateien, zeigt die
   Zeile, wie viele; ein Klick darauf öffnet dasselbe Fenster.
3. Wählen Sie die Datei, schreiben Sie bei Bedarf eine Notiz („vor der VLAN-Änderung“), **Datei speichern**.

Grenzen:

| Was | Grenze |
|---|---|
| Eine Datei | 8 MB (8.388.608 Byte) |
| Dateien für ein Gerät der Ausstattung | 20. Die älteste wird nie von selbst entfernt: DENIS lehnt die nächste ab, bis Sie eine löschen |
| Dateien einer Installation (oder eines Mandanten) | 2.000, und 1 GB, wie gespeichert (komprimiert) |
| Dateiname, Notiz | 120 und 200 Zeichen |

Ein MSP speichert über die Verbindung Dateien derselben Größe. Das braucht 4.11.0 auf beiden Seiten: Ist das DENIS des
Kunden älter, wird eine Datei über 2 MB mit einem Satz abgelehnt, der das sagt. An einen Kunden wird jeweils nur eine
solche Datei zur gleichen Zeit gesendet.

## Herunterladen und löschen

**Herunterladen…** und **Löschen …** fragen nach Ihrem Passwort. Ein Konto, das sich mit Single Sign-on oder nur mit
einem Passkey anmeldet, braucht stattdessen eine Anmeldung aus den letzten 10 Minuten; der Techniker eines MSP braucht
einen zweiten Faktor aus den letzten 10 Minuten.

Wenn Sie einen Switch oder einen Konnektor löschen, bleiben seine Dateien, und der Dialog sagt das. Sie stehen dann
unter der Tabelle, als Dateien von Ausstattung, die nicht mehr eingerichtet ist, bis ein Administrator sie löscht.
Dateien werden nicht nach Alter entfernt, und nicht dadurch, dass ein Gerät zusammengeführt oder gelöscht wird. *Alle
Daten löschen* behält sie, wie es auch die anderen Einstellungen und die Ausstattung selbst behält.

## Wie sie gespeichert werden

Jede Datei wird komprimiert und verschlüsselt (AES-256-GCM) in der eigenen Datenbank von DENIS abgelegt, unter einem
Schlüssel, der nur für diese Dateien gemacht ist. Dieser Schlüssel ist verschlüsselt wie jedes andere Geheimnis, am
Ende öffnet ihn also `secrets.key` ([Schlüsselverwaltung](key-management.md)).

* **Backups** von DENIS enthalten die Dateien und ihren Schlüssel, beides verschlüsselt, auch ein Backup ohne
  Geheimnisse: Eine solche Datei könnte niemand erneut eingeben. Nach einer Wiederherstellung lassen sie sich nur mit
  derselben `secrets.key` öffnen. Die Dateien machen jedes Backup größer.
* **Den Datenschlüssel oder den Hauptschlüssel zu wechseln** funktioniert wie zuvor; die Dateien selbst werden nicht
  neu geschrieben.
* **Wenn `secrets.key` nicht die richtige ist**, startet DENIS, die Liste wird gezeigt, und Speichern und
  Herunterladen werden mit dem Grund abgelehnt. Nichts wird entfernt: Legen Sie die richtige `secrets.key` zurück.
  Löschen geht weiterhin. Bis dahin wird auch ein Wechsel der Schlüssel abgelehnt. Ist der richtige Schlüssel
  verloren, sind die Dateien verloren: Löschen Sie sie, und mit der letzten verschwindet auch der unbrauchbare
  Schlüssel, sodass neue Dateien gespeichert werden können. Dasselbe gilt nach `denis tenant import` eines Mandanten
  aus einer anderen Installation ohne deren Schlüssel: Die Dateien sind mitgekommen, und nichts hier kann sie öffnen.
* **Zurück zu 4.10.** Eine ältere Version zeigt die Dateien nicht und lässt sie in Ruhe. Sie lehnt es ab, die
  Schlüssel zu wechseln oder umzuwandeln, solange der Schlüssel der Dateien da ist, weil sie diese Zeile nicht kennt;
  durch die Ablehnung wird nichts beschädigt. Siehe [V91 zurückrollen](operations.md#v91-zurückrollen), um die Dateien
  vorher zu entfernen.

## API

Die Routen stehen in der [API-Referenz](api.md#konfigurationsdateien-4110). Sie brauchen einen angemeldeten
Administrator; ein API-Token wird abgelehnt.

<!-- source-sha256: 1ead06c2026dced4fd4081faee8fc75d440621a41873b971f9e69d7fe8dbc17f -->
