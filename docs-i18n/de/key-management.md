# Schlüsselverwaltung (4.4)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/key-management.md).*

DENIS verschlüsselt jedes gespeicherte Geheimnis: Zugangsdaten von Integrationen, Passwörter der Benachrichtigungskanäle,
KI-Schlüssel, SNMP-Communities, die Authenticator-Apps Ihrer Benutzer, die Autopilot-Schlüssel und die Push-Abonnements.
Diese Seite ist für die Person, die sich um diese Schlüssel kümmert: was die Schlüssel sind, wie man sie wechselt, wie man
eine Kopie aufbewahrt, die einen Plattenausfall überlebt, und wie man einen Mandanten samt seinen Geheimnissen auf eine
andere Installation umzieht.

**Die Aktualisierung von 4.3 geht für die Geheimnisse nur in eine Richtung.** Der erste Start von 4.4 ändert das Format der
gespeicherten Geheimnisse (`enc1:` zu `enc2:`); eine ältere Version kann es nicht lesen. Machen Sie vorher Ihr eigenes
Backup. Die Wege zurück sind `denis secrets downgrade-envelope` oder das Wiederherstellen der vor der Aktualisierung
gemachten Kopie ([Sicherheit](security.md#das-format-der-geheimnisse-aktualisieren-44)); für ein PostgreSQL-Paar steht die
ganze Checkliste unter [Ein Paar auf 4.4 aktualisieren](high-availability.md#ein-paar-auf-44-aktualisieren).

Nichts auf dieser Seite muss getan werden, damit DENIS funktioniert. Sie ist für den Tag da, an dem ein Schlüssel
durchgesickert sein könnte, ein Administrator, der einen Schlüssel kannte, geht oder eine Platte ausfällt.

## Die zwei Schlüssel

| Schlüssel | Wo er liegt | Was er schützt | Wenn er verloren geht |
|---|---|---|---|
| **Hauptschlüssel** | Die Datei `secrets.key` im Datenverzeichnis, Modus `0600`, außerhalb jeder Datenbank | Öffnet den Datenschlüssel jedes Mandanten und einige Werte, die er selbst versiegelt (Authenticator-Apps der Operatoren und MSP-Verbindungsschlüssel im Control Store, das Relay-Token der MSP-Verbindung) | Alle Zugangsdaten der Integrationen und alle Authenticator-Apps jedes Mandanten müssen neu eingegeben werden. Inventar und Verlauf sind nicht betroffen. |
| **Datenschlüssel** (einer je Mandant) | In der eigenen Datenbank dieses Mandanten, mit dem Hauptschlüssel verschlüsselt | Jedes Geheimnis dieses Mandanten | Ohne den Hauptschlüssel lässt er sich nicht wiederherstellen; mit dem Hauptschlüssel liegt er in der Datenbank |

Der Schlüssel der gespeicherten [Konfigurationsdateien](config-files.md) (4.11.0) ist eines dieser Geheimnisse: Ein
Wechsel des Datenschlüssels oder des Hauptschlüssels verschlüsselt diesen einen Schlüssel neu und lässt die Dateien,
wie sie sind. Lässt er sich mit der vorhandenen `secrets.key` nicht öffnen, behält DENIS ihn und die Dateien, sagt es
dort, wo die Dateien gezeigt werden, und lehnt einen Wechsel der Schlüssel ab, bis die richtige `secrets.key` wieder
da ist oder die Dateien gelöscht sind.

Bewahren Sie `secrets.key` getrennt von Ihren Datenbanksicherungen auf (nicht am selben Ort und nicht im selben Archiv).
Sein Verlust ist der eine Verlust, den DENIS nicht reparieren kann. Zu den Formaten siehe
[Sicherheit](security.md#das-format-der-geheimnisse-aktualisieren-44).

**Ab 4.7.0 akzeptiert ein Mandant, der auf seinen Datenschlüssel umgestellt ist, keine Geheimnisse im alten Format mehr.**
Der Start, der die Geheimnisse auf den Datenschlüssel umstellt (oder der erste Start von 4.7.0 auf einer Datenbank, die eine
ältere Version umgestellt hat), hält in derselben Transaktion fest, dass die Datenbank kein `enc1:`-Geheimnis mehr enthält.
Von da an wird ein Geheimnis im alten Format, das darin auftaucht (es kann nur von Hand hineingesetzt oder aus einer anderen
Datenbank kopiert worden sein), abgelehnt statt geöffnet: Der Start sagt, welches und warum (Code `secret_old_format`), der
Start eines Mandanten verwirft es und führt es unter *neu eingeben* auf, und weder die Start-Migration noch ein Wechsel des
Datenschlüssels übernehmen es. Geben Sie das Geheimnis in der Konsole neu ein. `denis secrets downgrade-envelope` entfernt
den Vermerk zusammen mit dem Datenschlüssel, sodass der Weg zurück zum alten Format wie bisher funktioniert.

`denis secrets status` (mit denselben `--db`, `--data-dir` und bei PostgreSQL `--database-url` wie `denis run`) zeigt die
ID des Hauptschlüssels, den Datenschlüssel jedes Mandanten, eine unvollendete Rotation, einen aufbewahrten vorherigen
Schlüssel und die Treuhandkopie. Die Schlüssel-ID ist eine kurze, harmlose Kennzeichnung (sie lässt sich nicht in den
Schlüssel zurückrechnen); sie ist das, was der Prüfpfad verwendet.

## Den Datenschlüssel eines Mandanten wechseln

```
denis secrets rotate --tenant acme            # one tenant
denis secrets rotate --tenant default         # the installation's own database
denis secrets rotate --all                    # the installation's own database and every registered tenant
denis secrets rotate --tenant acme --dry-run  # only count
```

Ein neuer Datenschlüssel wird erzeugt, und jedes Geheimnis dieses Mandanten wird darunter verschlüsselt, in **einer
Transaktion** (alle oder keines; ändert sich dazwischen ein Wert, schlägt sie fehl und ändert nichts, dann führen Sie sie
erneut aus). Der alte Schlüssel wird einige Sekunden aufbewahrt (`--grace-seconds`, Standard 5), damit ein Speichern, das
gerade eben noch unterwegs war, noch lesbar ist; dann werden die in diesen Sekunden geschriebenen Werte unter dem neuen
Schlüssel verschlüsselt und der alte Schlüssel wird gelöscht. Nichts außerhalb dieses Mandanten wird angefasst.

* **Er ist sicher, während DENIS läuft.** Kein Neustart, keine Ausfallzeit. Führen Sie ihn möglichst in einem ruhigen
  Moment aus; ein zweiter Lauf ist harmlos.
* **Wird er unterbrochen** (der Befehl wird beendet, der Rechner bleibt stehen), führen Sie ihn erneut aus: Er beendet
  zuerst die frühere Rotation (er sieht den aufbewahrten alten Schlüssel) und rotiert dann noch einmal.
  `denis secrets status` sagt, wann eine unvollendet ist.
* **Er verweigert** eine Datenbank, die noch keinen Datenschlüssel hat (führen Sie `denis secrets migrate` aus oder starten
  Sie DENIS 4.4 einmal), und eine Datenbank, die für einen anderen Mandanten gestempelt ist als den genannten.
* Der Prüfpfad erhält einen Eintrag `secrets.rotate_dek` mit dem Mandanten, den Anzahlen und der neuen Schlüssel-ID, nie
  einen Wert.

Wann Sie es tun sollten: nachdem eine Person gegangen ist, die die Datenbank lesen konnte, nachdem eine Datenbanksicherung
unbekannter Sicherheit offengelegen hat. Das Rotieren des Datenschlüssels hilft nicht gegen jemanden, der auch
`secrets.key` und eine Kopie der Datenbank von **vor** der Rotation hat.

## Den Hauptschlüssel wechseln

```
denis secrets rotate-master --dry-run
# stop DENIS (on a pair: stop both nodes)
denis secrets rotate-master --confirm-stopped
```

Nur die kleinen Zeilen mit den Datenschlüsseln werden erneut verschlüsselt (ein Schreibvorgang je Mandant, die Geheimnisse
selbst werden nicht angefasst), dazu die wenigen Werte, die der Hauptschlüssel selbst versiegelt. Der Reihe nach:

1. Zuerst wird alles mit beiden Schlüsseln geprüft. Ein Speicher, der sich mit keinem Schlüssel öffnet, ein übrig
   gebliebenes `secrets.key.new` ohne Vermerk oder ein nicht ausgemusterter vorheriger Schlüssel stoppen den Befehl,
   **bevor irgendetwas geschrieben wird**.
2. Der neue Schlüssel wird nach `secrets.key.new` (Modus `0600`) geschrieben, und ein kleines Journal `secrets.rotation`
   wird angelegt. Das Journal enthält nur Prüfwerte, nie einen Schlüssel.
3. Jede Datenbank wird in ihrer eigenen Transaktion neu verschlüsselt, auch der Control Store. Jeder Wert wird mit dem
   alten Schlüssel versucht und, falls der ihn nicht öffnet, mit dem neuen, sodass ein erneuter Lauf nach jeder
   Unterbrechung einfach weitermacht.
4. Alles wird mit dem neuen Schlüssel zurückgelesen.
5. Erst dann wird `secrets.key` ersetzt (atomar). Der vorherige Schlüssel bleibt als **`secrets.key.old`**: Vor der
   Rotation gemachte Backups lassen sich nur mit ihm öffnen. Der Prüfwert des Paares in der gemeinsamen Datenbank wird
   aktualisiert.

Schlägt etwas fehl, ist `secrets.key` weiterhin der alte Schlüssel, und die Datenbanken sind entweder noch auf ihm
oder teilweise auf dem neuen; **führen Sie den Befehl erneut aus** (löschen Sie weder `secrets.key.new` noch das
Journal). Bis dahin wird ein Mandant, dessen Datenschlüssel schon unter dem neuen Hauptschlüssel liegt, nicht mit dem
alten geöffnet, und in seiner Datenbank wird nichts geändert. `denis secrets status` sagt, wann eine Rotation
unvollendet ist.

Wenn Sie keine Backups von vor der Rotation mehr brauchen und ein Start gezeigt hat, dass alles funktioniert:

```
denis secrets retire-old-key --confirm
```

Er prüft, dass nichts in der Installation den alten Schlüssel noch braucht, überschreibt die Datei und löscht sie.

**Ein Mandant ohne seine Datenbank** (4.10.1). Fehlt die Datenbank eines registrierten Mandanten (eine nicht
eingehängte Platte, eine beiseitegelegte Datei), nennen `rotate-master` und `retire-old-key` ihn und halten an: Seine
Geheimnisse blieben unter dem alten Schlüssel und gingen mit ihm verloren. Legen Sie die Datenbank zurück, oder fügen
Sie `--without-missing` hinzu, wenn dieser Mandant keine hat. Ein Mandant, dessen Datenschlüssel sich mit der
aktuellen `secrets.key` nicht öffnen lässt, wird nicht geöffnet, und in seiner Datenbank wird nichts geändert.

Bei SQLite werden `rotate-master`, `migrate` und `downgrade-envelope` abgelehnt, solange DENIS auf der Datenbank
läuft, und DENIS startet nicht, bis sie fertig sind (4.10.1). Ab 4.11.0 werden sie auch auf einem Dateisystem ohne
Dateisperren abgelehnt (einige Netzwerkfreigaben), wo DENIS nicht sagen kann, ob es läuft: siehe
[Betrieb](operations.md#demodaten-und-ein-sauberer-neustart-alle-daten-löschen).

**Auf einem PostgreSQL-Paar** (das Paar ist experimentell, wie in [Hochverfügbarkeit](high-availability.md)):

1. Stoppen Sie DENIS auf dem Standby, dann auf dem Leader ([die Befehle](high-availability.md#beide-knoten-für-ein-befehlszeilenwerkzeug-stoppen)).
2. Auf dem Leader: `denis secrets rotate-master --confirm-stopped` mit seiner `--database-url` und `--data-dir`.
3. Kopieren Sie die neue `secrets.key` in das Datenverzeichnis des Standby (Modus `0600`, Eigentümer ist der
   Dienstbenutzer). Kopieren Sie `secrets.key.old` nicht auf den Standby, es sei denn, dort sollen sich dieselben
   Backups öffnen lassen.
4. Starten Sie den Leader, dann den Standby. Ein Standby, der noch die alte Datei hat, verweigert den Start mit der üblichen
   Meldung über den Schlüssel; das ist der Schutz bei der Arbeit.

Warum DENIS gestoppt sein muss: Ein laufender Prozess hält den alten Schlüssel im Speicher und könnte seine Geheimnisse
nicht mehr lesen, sobald sich die Zeilen mit den Datenschlüsseln ändern. Das Rotieren des Datenschlüssels (oben) hat diese
Grenze nicht.

## Eine Kopie des Hauptschlüssels aufbewahren, die einen Plattenausfall überlebt

```
denis secrets key-export --to /safe/place/denis-master-key.json
```

Sie werden zweimal nach einer Passphrase gefragt (mindestens 12 Zeichen). Sie wird am Terminal getippt, nie aus einem
Argument, einer Datei oder der Umgebung genommen, und DENIS speichert sie nicht. Die Datei enthält den Hauptschlüssel,
verschlüsselt mit AES-256-GCM unter einem Schlüssel, der mit Argon2id (64 MiB, 3 Durchläufe) aus der Passphrase erzeugt
wird. Ohne die Passphrase ist sie nutzlos, und **niemand kann eine vergessene Passphrase wiederherstellen**, auch wir nicht.

* `denis secrets key-check --file ...` fragt nach der Passphrase und sagt, ob sie die Datei öffnet und ob der Schlüssel
  darin der ist, den diese Installation jetzt verwendet. Er ändert nichts. Tun Sie das einmal, nachdem Sie die Datei
  erzeugt haben.
* `denis secrets key-import --from ...` legt `secrets.key` auf einem neuen Rechner wieder an (er verweigert, eine
  vorhandene `secrets.key` zu ersetzen). Dann die Datenbank wiederherstellen und starten.
* Nach `rotate-master` enthält die Datei den **alten** Schlüssel. Erzeugen Sie eine neue.

### Optionale Treuhandkopie (Escrow)

Eine Treuhandkopie ist dieselbe Datei, absichtlich bei jemand anderem oder an einem anderen Ort verwahrt (ein Tresor, ein
zweiter Administrator), damit ein verlorener `secrets.key` nicht das Ende aller Zugangsdaten ist. **Sie ist standardmäßig
aus.** Um anzugeben, dass es eine gibt, fügen Sie `--escrow` hinzu:

```
denis secrets key-export --to /safe/place/denis-master-key.json --escrow
```

DENIS hält dann eine Notiz fest (Zeitpunkt und Schlüssel-ID, nie die Passphrase), und `denis secrets status` sagt, ob die
Kopie nach einer Rotation aktuell oder veraltet ist. DENIS sendet die Datei nirgendwohin und kann sie ohne die Passphrase
nicht öffnen. Die Passphrase muss von der Person oder an dem Ort verwahrt werden, den Sie wählen; bewahren Sie sie nicht bei
der Datei auf.

## Einen Mandanten samt Geheimnissen umziehen

Ein Mandantenexport enthält normalerweise Geheimnisse, die nur diese Installation öffnen kann (die importierende
Installation fragt erneut nach ihnen). Um sie mitzunehmen:

```
denis tenant export acme --to acme.db --with-secrets     # on the source: you type a passphrase twice
denis tenant import acme --from acme.db --name "Acme" --with-secrets   # on the target: you type it once
```

Der Export enthält den Datenschlüssel des Mandanten, unter der Passphrase verschlüsselt (dasselbe Argon2id und AES-256-GCM
wie oben), und jedes Geheimnis des Mandanten unter diesem Datenschlüssel. Der Import öffnet den Datenschlüssel mit der
Passphrase, verschlüsselt ihn unter dem Hauptschlüssel des Ziels und fährt wie bei jedem Import fort. Eine falsche
Passphrase stoppt den Import **nicht**: Die Geheimnisse werden in der Konsole des Mandanten erneut abgefragt, genau wie ohne
das Flag, und der Befehl sagt das. Die Passphrase wird nur gebraucht, bis der Import fertig ist; auf keiner Seite bleibt
etwas davon zurück.

Der laufende Mandant auf der Quelle wird nicht verändert. Die Exportdatei ist trotzdem sensibel (wer sie und die Passphrase
hat, kann die Geheimnisse öffnen): Bewegen Sie sie so, wie Sie die Geheimnisse bewegen würden.

## Was dies nicht leistet

* Es schützt nicht gegen jemanden mit root auf dem DENIS-Host, gegen einen Speicherabzug des laufenden Prozesses oder gegen
  jemanden, der Hauptschlüssel und Datenbank zusammen besitzt.
* Es verschlüsselt früher gemachte Backups nicht neu. Bewahren Sie `secrets.key.old` auf, solange Sie noch eine
  wiederherstellen könnten.
* Für diese Befehle gibt es noch keine Schaltfläche in der Konsole. Sie laufen auf dem DENIS-Host.
* Das Eintippen einer Passphrase funktioniert unter Linux und macOS.

## Belege

Getestet mit SQLite und mit PostgreSQL 16: Eine Rotation liest jeden Wert zurück (Zugangsdaten von Konnektoren,
KI-Schlüssel, Benachrichtigungskanäle, SNMP-Communities, Autopilot-Schlüssel, Push-Abonnements, Authenticator-Apps), ein
Fehler mitten darin ändert nichts, die Rotation des Hauptschlüssels kann unterbrochen und beendet werden, und unsichere
Zustände werden abgelehnt, bevor etwas geschrieben wird. Nicht getestet: eine Rotation einer sehr großen Installation
(beste Vermutung: Sekunden), der Ablauf für das Paar auf zwei echten Knoten.

<!-- source-sha256: b976f462f0d68697c5a7fd893c948d8d5f5eefaa8aafe68b413929bf8f8aaee8 -->
