# Mandantenfähigkeit: getrennte Kunden auf einer Installation

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/multi-tenancy.md).*

Eine Installation, die nie einen Mandanten hinzufügt, verhält sich genau wie zuvor: Nichts von dem Folgenden ändert etwas, bis
Sie `denis tenant add` ausführen. Mit einem Mandanten gibt DENIS einem zweiten (oder hundertsten) Kunden seine eigene Datenbank,
seinen eigenen Detektor, eigene Hintergrundaufgaben und eine eigene Konsole, alles aus demselben laufenden Prozess bedient, ohne
dass etwas eines Kunden von einem anderen erreichbar ist.

## Einen Mandanten hinzufügen

```bash
denis tenant add acme --name "Acme"
denis tenant set-hosts acme acme.msp.example
```

`add` vermerkt nur den Mandanten; der nächste Start von `denis run` legt seine Datenbank an (`<data dir>/tenants/acme.db`),
startet seine Laufzeit und Konsole und erzeugt seinen ersten Administrator mit einem Einmalpasswort, so wie es der erste Start
einer Installation selbst tut. Das Passwort wird in `first-admin-password` im eigenen Datenordner des Mandanten geschrieben
(`<data dir>/tenants/acme/first-admin-password`, nur vom Dienstkonto lesbar; das Protokoll sagt nur, wo es liegt), muss bei der
ersten Anmeldung am Hostnamen des Mandanten geändert werden, und die Datei wird dann entfernt.
`set-hosts` gibt ihm den Hostnamen, unter dem seine Konsole antwortet (der Header `Host` einer Anfrage wählt den Mandanten);
geben Sie keine Hosts an, um sie zu löschen, und ein schon von einem anderen Mandanten beanspruchter Host wird abgelehnt.
Ein bei laufendem DENIS hinzugefügter Mandant wird nach dem nächsten Neustart bedient.

Einmal hinzugefügt, hat ein Mandant sein eigenes:

* Datenbank, Detektor und Hintergrundaufgaben (Mitschnitt, Abfragen, Alarmierung, Backups);
* Benutzer, Branding, Einstellungen, Integrationen, Benachrichtigungskanäle und Audit-Protokoll;
* Agenten-Token, ausgestellt in der Konsole dieses Mandanten oder mit `denis agent-token issue --tenant acme`, die nur in diesen
  Mandanten melden, über denselben Ingest-Port wie jeder andere Mandant.

**Installationsweite Einstellungen** (Aktualisierungen, Neustart, TLS, Mitschnitt-Schnittstellen, die Lizenz (eine je
Installation: Die aktiven Geräte aller Mandanten werden dagegen summiert, siehe
[Lizenzierung](licensing.md#mandanten-innerhalb-einer-installation)), KEV-/GeoIP-Daten, Single Sign-on) werden in der Konsole eines
Mandanten abgelehnt; sie antworten „managed by the operator of this installation“. Die Portsteuerung (NAC) wird je Mandant
konfiguriert.

Weitere Befehle: `denis tenant list`, `denis tenant suspend <id>` / `resume <id>` und
`denis tenant limit <id> [key] [value]` (unten).

**Einen Mandanten zu sperren hält alles an, ohne Neustart.** Ein laufendes `denis run` bemerkt die Änderung innerhalb
weniger Sekunden: Die Agenten des Mandanten erhalten `503`, seine Konsole lehnt Anfragen ab, und jede seiner
Hintergrundaufgaben (Benachrichtigungskanäle, SIEM-Export, Connectoren der Portsteuerung, Cloud- und Scanner-Importe,
Backups, Autopilot und dessen Telefonabonnenten) wird gestoppt. Zwei Aufgaben laufen weiter, weil eine Sperre neue
Arbeit stoppt und nie den Weg zurück: diejenige, die Durchsetzungsaktionen freigibt, wenn ihre Zeit endet, und
diejenige, die das Aktionsjournal mit den Geräten vergleicht. Eine für eine Stunde gesetzte Sperre endet auch nach der
Stunde, während der Mandant gesperrt ist. Seit 4.6.2 liest die zweite nur und gibt nur frei, während der Mandant
gesperrt ist (oder nicht mehr im Control Store steht): Eine auf dem Gerät abgeschwächte Sperre wird nicht
wiederhergestellt, und die Aktion sagt, warum (*Dieser Mandant ist gesperrt*). Seit 4.10.1 gilt das auch, wenn DENIS
gestartet wird, während ein Mandant gesperrt ist: Der Mandant wird nur mit diesen zwei laufenden Aufgaben geladen, und
eine Wiederaufnahme braucht keinen Neustart. Nichts wird gelöscht, und die Agenten behalten ihren Puffer und senden
ihn nach einer Wiederaufnahme. `resume` akzeptiert die Agenten sofort wieder und startet die Aufgaben, die neu
aufgebaut werden können; die wenigen, die etwas besitzen, das sich nicht neu aufbauen lässt (einmalige Aufgaben),
bleiben bis zum nächsten Neustart von DENIS gestoppt.

### Limits und die Positivliste für ausgehende Verbindungen (vom MSP gesetzt, nicht vom Mandanten)

Die eigenen Administratoren eines Mandanten können diese nicht ändern; sie liegen im Control Store:

```bash
denis tenant limit acme                                  # show all, with their defaults
denis tenant limit acme ingest.agent_backup_quota_mb 5000
denis tenant limit acme egress.allow "10.20.0.0/16, siem.acme.example"
denis tenant limit acme ingest.agent_backup_quota_mb     # no value: back to the default
```

| Schlüssel | Bedeutung | Standard |
|---|---|---|
| `ingest.max_concurrent_applies` | Agentenberichte, die gleichzeitig angewendet werden (oder auf die Anwendungssperre des Mandanten warten). Weitere werden mit `429` und `Retry-After` beantwortet; Agenten versuchen es erneut. Ein Agent hat höchstens einen davon (4.10.1). Beim Start gelesen. | 4 (1-64) |
| `ingest.max_requests_per_minute` | Anfragen pro Minute für ein Agenten-Token (`429` darüber hinaus). `0` = kein Limit. | 120 |
| `ingest.agent_backup_quota_mb` | Gesamtgröße der Backups, die die Agenten dieses Mandanten hochladen dürfen (wobei zählt, was das Beschneiden auf die Behaltezahl freigibt). Darüber erhält ein Upload `507`, und Zustand zeigt diesem Mandanten eine Warnung. `0` = kein Limit. Ein einzelner Upload bleibt auf 500 MiB begrenzt. | 20480 |
| `storage.own_backups_max` | Wie viele eigene Backups der Mandant haben darf, von Hand und nach Zeitplan zusammen, an allen Orten (4.10.1). An der Grenze wird ein Backup von Hand abgelehnt (`507`, Code `tenant_backup_limit`), und ein geplantes nimmt den Platz des ältesten geplanten ein (gibt es keines, wird es abgelehnt und als fehlgeschlagenes Backup gemeldet). Das Senken der Grenze entfernt nichts. Unabhängig davon wird kein Backup erstellt, das weniger als 5 % der Platte (höchstens 5 GiB) frei ließe. `0` = keine Grenze. | 30 |
| `egress.allow` | Adressen, CIDR-Netze oder Hostnamen, die die Integrationen des Mandanten erreichen dürfen, obwohl sie privat sind (siehe unten). | leer |

Die Limits gelten für ein laufendes DENIS innerhalb von Sekunden. Kann der Control Store für einen Moment nicht gelesen werden,
behält der Mandant die Limits und die Positivliste, die er hatte (ein Lesefehler wird nie als „nichts gesetzt“ verstanden), ein
Sperren oder Wiederaufnehmen wird trotzdem angewendet, und Zustand zeigt nach drei fehlgeschlagenen Versuchen in Folge
*Mandantenlimits aus dem Kontrollspeicher*; der nächste erfolgreiche Versuch wendet die aktuellen Werte an. Kann er beim Start von
DENIS nicht gelesen werden, startet der Mandant mit den eingebauten Vorgaben und ohne zusätzliche Positivliste (der
restriktivste Zustand, den der Code hat; nichts wird erweitert), bis er es kann. Ein Upload wird auf die Platte gestreamt (nie
ganz im Speicher gehalten) und abgelehnt, sobald er die Grenze oder das Kontingent überschreitet, ohne eine halbe Datei zu
hinterlassen.

### Wohin die Integrationen eines Mandanten verbinden dürfen

Jeder Mandant außer `default` gilt, was die Netzwerkposition des MSP-Hosts angeht, als nicht vertrauenswürdig. Für die Webhooks
und Benachrichtigungskanäle eines Mandanten (einschließlich Mailservern), SIEM-Export, Connectoren der Portsteuerung (HTTP-APIs
und SNMP-Switches), Cloud-, CMDB- und Scanner-Importe, Verzeichnisserver (LDAP) und KI-Endpunkte verweigert DENIS die Verbindung
zu: Loopback, Link-local (einschließlich der Cloud-Metadaten-Adresse 169.254.169.254), unbestimmten, Multicast- und
Broadcast-Adressen, **den eigenen Adressen des DENIS-Hosts** und privaten Bereichen (RFC 1918, 100.64.0.0/10, IPv6 Unique-Local
fc00::/7), sofern der MSP sie nicht für diesen Mandanten mit `egress.allow` auf die Positivliste setzt. Ein Hostname wird
aufgelöst, und **jede** Adresse, zu der er aufgelöst wird, wird geprüft, beim Verbinden und an der tatsächlich benutzten Adresse
(ein Name, der beim zweiten Mal anders antwortet, kann keine verbotene Adresse erreichen); ein Name, der teilweise auf eine
verbotene Adresse zeigt, wird als Ganzes abgelehnt. Der Mandant `default` ist unverändert.

Die Switches und Firewalls eines Mandanten liegen meist im privaten Netz des Kunden: Setzen Sie den Bereich des Kunden (und
nichts Weiteres) auf die Positivliste des Mandanten, zum Beispiel `10.20.0.0/16`. Ein nicht erreichbares Ziel zeigt die
Ablehnung im eigenen Fehlertext des Connectors oder Kanals.

## Einen Kunden herein- oder hinausbewegen

```bash
denis tenant export acme --to acme-2026-10-01.db
denis tenant import acme --from acme-2026-10-01.db --name "Acme"
```

`export` schreibt die Datenbank eines Mandanten als eigenständige DENIS-Datenbank heraus: bei laufendem DENIS sicher
ausführbar, mit `denis serve --db` zu öffnen, als eigene Installation lauffähig oder anderswo importierbar. `default`
exportiert die eigene Datenbank der Installation. `import` holt eine eigenständige Datenbank (die `denis.db` einer
Installation, ein Backup, den Export einer anderen Installation) als neuen Mandanten herein; die Quelldatei wird nie
geändert. Nach einem Import meldet sich jeder neu an (ab 4.10.1); Konten und Passwörter sind so, wie sie beim
Erstellen der Datei waren; gehen Sie sie also durch, wenn seither eines abgeschaltet oder geändert wurde. Bei den
Agenten eines importierten Kunden muss das vorhandene Token mit dem Präfix des Mandanten neu geschrieben werden
(`dat_<id>_…` statt `dat_…`): Token werden als Hash gespeichert, DENIS kann das also nicht für Sie tun.

**Einen Mandanten entfernen.** Stoppen Sie zuerst DENIS (der Befehl lehnt ab, solange es läuft). `denis tenant delete
acme --yes` entfernt die Registrierung (Konsolen-Hostnamen, Limits, Operator-Mitgliedschaften) und benennt die
Datenbankdatei des Mandanten in `acme.db.deleted` um; löschen Sie diese Datei selbst, wenn Sie sicher sind. Auf einer
PostgreSQL-Installation (`--database-url`, Experimentell) löscht es Schema und Rolle des Mandanten mit allem darin,
endgültig. `default` kann nicht gelöscht werden. Seit 4.10.1 werden auch die Ordner des Mandanten umbenannt (seine
Backups und die seiner Agenten, an jedem Ort für Backups), in `acme.deleted-<time>`; ein Ort, dessen Platte nicht da
ist, wird genannt und bleibt Ihnen zum Aufräumen. Die Löschung steht im Audit-Protokoll der Installation
(`tenant.delete`; eine, die auf halbem Weg fehlschlug, ist `tenant.delete_failed`, 4.11.0).

Wenn Durchsetzungsaktionen des Mandanten auf seinen Geräten noch in Kraft sind (Sperren, Quarantänen, Ports), hebt
DENIS sie nie mehr auf, sobald der Mandant weg ist; deshalb hält der Befehl seit 4.10.1 an und lässt Sie wählen:

* `denis tenant delete acme --yes --release-first`: Der Befehl hebt jede Aktion auf, liest das Gerät zurück, zählt erneut, was in Kraft ist, und löscht dann den Mandanten. Lässt sich eine nicht aufheben (ein Gerät, das nicht antwortet) oder ist die Anzahl nicht null, wird nichts gelöscht, und DENIS versucht es nach seinem Start erneut.
* `denis tenant delete acme --yes --leave-actions-in-force`: löscht den Mandanten und lässt die Aktionen endgültig auf
  den Geräten; Sie machen sie dort von Hand rückgängig. Die Anzahl wird ins Audit-Protokoll geschrieben.

Steht ein Mandant nicht mehr in der Mandantenliste, seine Datenbankdatei (auf PostgreSQL: sein Schema) ist aber noch da,
kann der Befehl seine Aktionen nicht zählen und löscht nichts. Prüfen Sie seine Geräte und fügen Sie dann `--delete-uncounted`
hinzu (seit 4.10.1).

Sie können sie auch zuerst in der Konsole des Mandanten aufheben. Die Aufhebung wurde gegen Ersatzgeräte getestet,
nicht über diesen Befehl auf echten Geräten (er benutzt denselben Weg wie die Aufhebung einer zeitlich begrenzten
Aktion).

**Eine ID wieder verwenden (4.10.1).** `denis tenant add` und `denis tenant import` lehnen eine ID ab, solange Dateien
eines früheren Mandanten mit dieser ID da sind, und nennen sie: Ein neuer Kunde sieht nie die Backups des vorigen. Ein
laufendes DENIS, das den gelöschten Mandanten noch hält, bedient den neuen nicht daraus: Die Konsole des neuen
Mandanten antwortet `503 tenant_not_running`, und seine Agenten bekommen `503`, bis DENIS neu gestartet wird.

**Mandanten in PostgreSQL (Experimentell).** `denis tenant move-to-postgres --database-url ...` kopiert den Control Store und die
SQLite-Dateien der Mandanten in die Datenbank einer Installation, die mit `--database-url` läuft, sodass ein Knotenpaar dieselben
Mandanten betreiben kann. Stoppen Sie DENIS zuerst; `--dry-run` zeigt, was geschehen würde. Die SQLite-Dateien bleiben
unberührt, jede Tabelle wird danach geprüft, und der Befehl kann nach einer Unterbrechung erneut ausgeführt werden. Siehe
[Hochverfügbarkeit](high-availability.md#das-control-schema-und-die-mandantenschemas-auf-postgresql-44).

**Geheimnisse einer anderen Installation werden nicht übernommen.** Versiegelte Geheimnisse (Zugangsdaten von
Connectoren, Webhooks und Passwörter von Kanälen, KI-Schlüssel) lassen sich nur mit dem Schlüssel der Installation
lesen, die sie versiegelt hat. Beim Import wird ein Geheimnis, das diese Installation nicht lesen kann, entfernt und
als „erneut eingeben“ aufgeführt (die Einstellungen zeigen, was fehlt, derselbe Hinweis wie nach der Wiederherstellung
eines Backups), und ein Audit-Eintrag `tenant.secrets.reentry_required` nennt sie. Er hält den Import nie auf.
Geheimnisse, die sich entschlüsseln lassen (ein Export aus derselben Installation), bleiben. Bei einem späteren Start
wird wegen eines falschen Schlüssels nichts entfernt: Lässt sich der Datenschlüssel eines Mandanten mit der aktuellen
`secrets.key` nicht öffnen oder fehlt diese Datei, wird der Mandant nicht geöffnet (503), und seine Datenbank bleibt,
wie sie ist, bis der richtige Schlüssel zurück ist (4.10.1).

**Eine Datenbank weiß, zu welchem Mandanten sie gehört.** Jede Mandantendatenbank trägt ihre Mandanten-ID (gestempelt, wenn der
Mandant angelegt oder importiert wird; ältere Datenbanken werden beim ersten Öffnen gestempelt). Eine in den Platz eines anderen
Mandanten gelegte Datei (zum Beispiel `acme.db` über `globex.db` wiederhergestellt) wird mit einem klaren Fehler abgelehnt, und
dieser Mandant wird mit 503 ausgelassen, statt die Daten des falschen Kunden auszuliefern.

## MSP-Operatorkonten

Getrennt von den eigenen Benutzern jedes Mandanten ist ein **Operator** ein Techniker, der über Kunden hinweg arbeitet, ohne in
jedem ein eigenes Konto zu haben:

```bash
denis operator add alex                  # prints a one-time password, shown once
denis operator grant alex acme editor    # role: viewer, editor or admin
denis operator revoke alex acme
denis operator disable alex              # ends their sessions; enable reverses it
denis operator reset-password alex
denis operator delete alex
```

Ein Operator meldet sich unter `/operator.html` an der eigenen Konsole der Installation an, sieht die ihm gewährten
Mandanten und deren jeweilige Geräteanzahl, offene Warnungen, Standorte und den letzten Agentenbericht und öffnet
einen, um darin mit der gewährten Rolle zu arbeiten. Ein Operator mit zweitem Faktor sieht diese Zahlen erst, nachdem
er ihn in dieser Sitzung nachgewiesen hat (4.10.1). Das Audit-Protokoll dieses Mandanten verzeichnet ihn als
`operator:<name>`, nicht als einen Benutzer des Mandanten; die eigene Anmelderichtlinie des Mandanten (SSO,
verpflichtende 2FA) gilt nicht für ihn, und er kann die eigenen Kontoseiten des Mandanten nicht nutzen. Der Zugriff
wird bei jeder Anfrage neu geprüft, sodass ein Entzug oder eine Deaktivierung sofort wirkt, nicht erst bei der
nächsten Anmeldung.

**Die Befehle funktionieren, während DENIS läuft (4.9.0).** Operatoren, MSP-Kunden, Mandanten, die Portal-Domain und der
MSP-Signaturschlüssel werden im Control Store gehalten, der Datei `control.db` im Datenverzeichnis (mit `--database-url` das
Schema `denis_control`). DENIS legt die Datei bei seinem ersten Start an, und jeder Befehl `denis operator`, `denis tenant` und
`denis msp` schreibt dieselbe Datei, sodass das laufende DENIS die Änderung bei seiner nächsten Anfrage sieht: Ein
hinzugefügter und berechtigter Operator meldet sich sofort an, ohne Neustart (durch einen Test verifiziert, der DENIS startet und
den Operator danach hinzufügt). Geben Sie den Befehlen das Datenverzeichnis des laufenden DENIS (`--data-dir` oder
`DENIS_DATA_DIR`; ohne das verwenden `denis operator` und `denis tenant` den aktuellen Ordner, `denis msp` den Ordner von
`--db`): Anderswohin gerichtet, schreibt ein Befehl eine eigene `control.db`, die das laufende DENIS nie liest. Bis 4.8 lief eine
Installation, die beim Start von DENIS keine `control.db` hatte, mit einem Speicher im Arbeitsspeicher, und ein danach
hinzugefügter Operator wurde bis zu einem Neustart abgelehnt (`invalid_credentials`). Für 4.9.0 muss nichts umgezogen werden:
Was ein Befehl in die Datei geschrieben hat, wird beim ersten Start gelesen, und der Speicher im Arbeitsspeicher war bei jedem
Start leer.

**Wenn die Datei nicht angelegt werden kann** (ein Datenverzeichnis, in das DENIS nicht schreiben darf, seine Berechtigungen),
startet DENIS trotzdem und die Konsole funktioniert, aber jede Änderung am Control Store wird abgelehnt, statt bis zum nächsten
Neustart im Arbeitsspeicher gehalten zu werden: Die Routen der MSP-Verwaltung antworten `503` mit dem Code
`control_store_not_durable`, und Zustand zeigt eine Warnung mit demselben Code, der Datei und dem Grund. Geben Sie dem
DENIS-Dienst Schreibzugriff auf sein Datenverzeichnis und starten Sie DENIS neu. Eine vorhandene `control.db`, die sich nicht
öffnen lässt, stoppt den Start wie bisher.

**Der Control Store in Backups (4.9.0).** Jedes Backup der eigenen Datenbank der Installation auf SQLite trägt einen
Schnappschuss von `control.db` (Operatoren und ihre zweiten Faktoren, entfernte Kunden, die Signaturschlüssel der Verbindungen,
Mandanten und ihre Hostnamen, MSP-Einstellungen), konsistent genommen, versiegelte Werte weiterhin mit `secrets.key` versiegelt,
ohne Sitzungen und Übergabecodes. Das Backup eines Mandanten, ein Mandantenexport und die mit `--backup-upstream` an einen MSP
gesendete Kopie tragen ihn nie: Die Kopie beim MSP stellt nur die Datenbank wieder her, und die Operatoren und
Kundenverbindungen kommen aus dem eigenen lokalen Backup der Installation zurück; ein als Mandant importiertes Backup verliert
seinen Control-Teil. Kann der Control Store nicht genommen werden, wird das Backup der Datenbank trotzdem ohne ihn erstellt, und
das steht im Backup selbst, im Audit-Protokoll und im Zustand (`backup_without_control_part`). `denis restore <backup>` (DENIS
gestoppt, als Benutzer des Dienstes ausgeführt) prüft zuerst das Backup und seinen Control-Teil, legt dann beides an seinen
Platz und behält die dort vorhandenen Dateien als `*.before-restore-<time>`; ein vor 4.9.0 erstelltes Backup stellt die
Datenbank wieder her und lässt `control.db` in Ruhe. Was eine Wiederherstellung des Control-Teils zurückbringt und wegnimmt
(seither gelöschte Operatoren sind wieder da, seither gekoppelte Kunden müssen neu koppeln, seither angelegte Mandanten sind
nicht mehr aufgeführt) und was beim Schlüssel einer anderen Installation geschieht (die Authenticator-App eines Operators, die
sich nicht öffnen lässt, verweigert Codes bis `denis operator reset-factors <name>`; ein Verbindungsschlüssel, der sich nicht
öffnet, signiert nichts), steht in [Betrieb](operations.md#backup-und-wiederherstellung). Auf PostgreSQL ist der Control Store das
Schema `denis_control` in der Datenbank: Das Backup der Konsole sichert nur das eigene Schema des Speichers und enthält ihn nicht;
er wird durch den Dump vor einer Aktualisierung und durch das eigene Backup der Datenbank erhalten (dokumentiert; nicht auf einem
echten PostgreSQL-Server ausgeführt).

**Zweiter Faktor (4.1).** Jeder Operator kann auf der Operatorseite einen zweiten Faktor einrichten: eine
Authenticator-App (TOTP) oder einen Passkey, eingerichtet und entfernt nur mit dem Passwort (und einem frischen
Nachweis, sobald ein Faktor besteht). Er ist überall dort verpflichtend, nicht optional, wo ein Operator einen Kunden
aus der Ferne erreicht: Das Öffnen eines MSP-Kunden und jede Anfrage danach brauchen einen eingerichteten Faktor und
einen Nachweis in der aktuellen Sitzung, und gefährliche Anfragen brauchen einen Nachweis aus den letzten 10 Minuten.
Das Ändern der Kundenliste des MSP braucht einen Faktor, einen frischen Nachweis und das Passwort. Seit 4.7.0 weist
ein Operator, der einen Faktor eingerichtet hat, ihn auch in der aktuellen Sitzung nach, bevor er in einem Mandanten
dieser Installation arbeitet (einschließlich `default`). Seit 4.10.1 fragt die Operatorseite direkt nach dem Passwort
danach: Bis zum Nachweis zeigt sie keinen Kunden, keinen Mandanten und keine Zahl, und jede andere Anfrage dieser
Sitzung wird abgelehnt (Code `stepup_required` auf den eigenen Routen der Operatorseite, `operator_stepup_required` in
der Konsole eines Mandanten).

**Ihn verlangen.** `denis operator require-factor on` verlangt von jedem Operator einen zweiten Faktor, auch für die
Mandanten dieser Installation: Wer keinen hat, kann ihn nur einrichten (`operator_second_factor_required`). Eine
Installation, deren erster Operator mit 4.10.1 oder neuer angelegt wird, beginnt damit eingeschaltet; eine bestehende
bleibt, wie sie ist, bis Sie es einschalten (die Karte Techniker sagt es). Solange es aus ist, öffnet ein Operator
ohne Faktor einen Mandanten dieser Installation weiterhin allein mit dem Passwort; lassen Sie also jeden Operator
einen einrichten. `off` nimmt es zurück, und ohne ein Wort sagt der Befehl, was eingestellt ist. Ein Faktor lässt sich
auch bei ausgeschalteter Fernverwaltung von Kunden einrichten und nachweisen; er braucht nur den geheimen Schlüssel
der Installation. Das Einrichten des ersten Faktors eines Operators wird auf jedem Benachrichtigungskanal angekündigt,
weil bis dahin das Passwort allein dafür genügt.

`denis operator reset-factors <name>` entfernt die Faktoren eines Operators und meldet ihn seit 4.10.1 überall ab.
Falsche Codes sperren die Sitzung, in der sie eingegeben wurden, und 25 falsche aus allen Sitzungen zusammen sperren
die anderen Sitzungen des Operators (mit einer Ankündigung: Jemand kennt vielleicht das Passwort), nie eine, die schon
einen Faktor nachgewiesen hat. Ein Operator behält höchstens 20 Sitzungen; eine weitere Anmeldung beendet die älteste.
Was `denis operator` aus der Shell ändert, steht im Audit-Protokoll der Installation wie eine Änderung in der Konsole
(`msp.technician.*`, von `command line`). Die Nachweiszeiten werden nur im Arbeitsspeicher gehalten, sodass ein
Neustart oder ein Failover einen neuen Nachweis verlangt. Siehe [MSP-Verwaltung](msp-management.md).

## Was Isolation in der Praxis bedeutet

Jede Route wird gegen den angemeldeten Mandanten geprüft: Keine Antwort, kein Export, kein Backup, kein Benachrichtigungskanal
und keine Warnung enthält je die Daten eines anderen Mandanten, und eine Anfrage, die die IDs eines anderen Mandanten nennt
(ein Gerät, ein Agent, ein Benutzer), wird abgelehnt, als gäbe es sie nicht. Installationsweite Anreicherungsdaten
(Reverse-DNS, GeoIP) werden bewusst geteilt, weil sie das öffentliche Internet beschreiben, nicht einen Kunden.

## Bekannte Grenzen

Die Isolation der *Daten* ist in die Struktur eingebaut (jeder Mandant hat seine eigene Datenbank, Benutzer, Detektor,
Warnungen und Konsole, und eine Anfrage wird gegen den Mandanten ihres Hostnamens geprüft). Die Isolation der *Kapazität* und
einiger betrieblicher Kontrollen ist nicht vollständig. Planen Sie mit etwa zehn vertrauenswürdigen Mandanten je Installation;
mehr funktioniert, aber dann beginnen diese Grenzen zu zählen.

* **Ein Mandant, der nicht geladen werden kann, hält die anderen nicht auf.** Lässt sich die Datenbank eines Mandanten nicht
  öffnen (zum Beispiel weil sie beschädigt ist, auf einem neueren Schema stehen blieb oder zu einem anderen Mandanten gehört),
  protokolliert DENIS das, startet alles andere und antwortet am Host dieses Mandanten mit 503, bis die Ursache behoben und DENIS
  neu gestartet ist. Prüfen Sie das Protokoll nach jedem Start und nach jeder Aktualisierung. Das vor einer Aktualisierung
  automatisch erstellte Backup deckt die Datenbank **jedes** Mandanten ab, und ein automatisches Rollback stellt alle wieder her
  (die neueren Dateien werden daneben aufbewahrt), sodass das alte Programm nie auf eine Datenbank trifft, die es ablehnt.
* **Geteilte Begrenzer.** Das Tor für Passwortprüfungen (Argon2; höchstens vier Prüfungen gleichzeitig, ein Platz
  freigehalten für bereits angemeldete Personen) und die Drosselung bei falschen Agenten-Token (je
  Quelladresse) werden geteilt, sodass die Anmeldeflut oder das Token-Raten eines Mandanten einen anderen verlangsamen oder
  aussperren kann. Die Agentenaufnahme selbst hat je Mandant Anwendungssperren, Gleichzeitigkeit, Anfragerate und
  Backup-Kontingent (oben).
* **Ein Hauptschlüssel für die ganze Installation, ein Datenschlüssel je Mandant (4.4).** Die versiegelten Geheimnisse jedes
  Mandanten sind mit einem Datenschlüssel dieses Mandanten verschlüsselt, den der eine Installationsschlüssel (`secrets.key`)
  öffnet, sodass jeder, der diesen Schlüssel und die Datenbank besitzt, weiterhin die Geheimnisse jedes Mandanten lesen kann. Ein
  aus der Datenbank eines Mandanten in die eines anderen kopierter Geheimtext lässt sich nicht öffnen (der Mandant ist Teil
  dessen, was authentifiziert wird). Der Datenschlüssel kann je Mandant und der Hauptschlüssel auf Anforderung gewechselt werden
  ([Schlüsselverwaltung](key-management.md)). Installationen, die 4.4 noch nicht gestartet haben, haben noch den einen Schlüssel
  für alle; der erste Start von 4.4 stellt sie um ([Sicherheit](security.md#das-format-der-geheimnisse-aktualisieren-44)). Ein aus
  **einer anderen Installation** importierter Mandant bringt Geheimnisse mit, die unter dem Schlüssel jener Installation
  versiegelt sind: Die Zugangsdaten der Connectoren werden entfernt und zur erneuten Eingabe aufgeführt, und Authenticator-Apps
  (die nie entfernt werden: Das würde den zweiten Schritt abschalten) lassen sich hier nicht öffnen, sodass die Codes dieser
  Personen abgelehnt werden. Der im Audit festgehaltene Hinweis des Imports (`tenant.secrets.reentry_required`) führt beides auf;
  setzen Sie jede aufgeführte Authenticator-App zurück (*Benutzer* oder `denis user reset-mfa`), damit die Person sie neu
  einrichtet.
* **Der Plattenverbrauch ist nur teilweise begrenzt.** Agenten-Backups haben ein Byte-Kontingent je Mandant, die
  eigenen Backups eines Mandanten sind in ihrer Zahl begrenzt, und es wird kein Backup erstellt, das weniger als 5 %
  der Platte (höchstens 5 GiB) frei ließe; das Wachstum der eigenen Daten eines Mandanten wird durch seine
  Aufbewahrungseinstellungen begrenzt, nicht durch eine Größengrenze, sodass ein Mandant die Platte für alle noch
  füllen kann.
* **Ein neuer Mandant braucht einen Neustart**, um seine Aufgaben und seine Konsole zu starten (Mandanten werden beim
  Start von DENIS geladen). `denis tenant delete` entfernt einen Mandanten (oben).
* **Geteilte Anreicherungsdaten.** Reverse-DNS- und GeoIP-Abfragen sind bewusst installationsweit.
* **Kein Link zur Konsole eines Mandanten in Mails.** `--public-url` ist die Adresse des Mandanten `default`. Die geplanten
  Berichtsmails und automatischen Durchsetzungshinweise eines Mandanten tragen keinen Konsolenlink; der Hinweis sagt
  stattdessen, wo die Aktion zu finden ist.
* **Hochverfügbarkeit mit Mandanten ist Experimentell (4.4).** Mit `--database-url` liegen die Mandanten in der Datenbank (je ein
  Schema und eine Datenbankrolle), und beide Knoten eines Paars betreiben sie; Mandanten, die noch in SQLite-Dateien liegen,
  werden beim Start abgelehnt, bis `denis tenant move-to-postgres` sie kopiert hat. Noch nicht mit vielen Mandanten gemessen.
  Siehe [Hochverfügbarkeit](high-availability.md#das-control-schema-und-die-mandantenschemas-auf-postgresql-44).
* **Ein Loopback-Name von anderswo erreicht keinen Mandanten** (4.10.1): Mit Mandanten gehört eine Anfrage, deren
  `Host` `localhost` oder eine Loopback-Adresse ist, nur dann zum Standardmandanten, wenn sie vom Computer selbst
  kommt (oder DENIS nur auf Loopback lauscht). Hinter einem veröffentlichten Container-Port kommt die Anfrage aus dem
  Container-Netzwerk und bekommt eine 404, die das sagt: Starten Sie DENIS mit `--allowed-host localhost`
  (`DENIS_ALLOWED_HOSTS`), und veröffentlichen Sie den Port nur auf `127.0.0.1`.
* **Von einem Techniker angelegte Konten bleiben** (4.10.1): Ein Konto, das ein Techniker eines Operators in der
  Konsole eines Mandanten angelegt hat, endet nicht, wenn der Techniker geht. Die Seite Benutzer kennzeichnet es („von
  einem Techniker angelegt, der gegangen ist“); der Administrator des Mandanten entscheidet. Vor 4.10.1 angelegte
  Konten haben keine Kennzeichnung (das Audit-Protokoll nennt, wer sie angelegt hat).
* **Reverse-Proxys müssen den Hostnamen durchreichen** (`proxy_set_header Host $host;`). Ein Proxy, der den Host in
  `127.0.0.1` umschreibt, schickt den Verkehr jedes Mandanten an die Standardkonsole, wo die Zugangsdaten nicht passen (er
  schlägt sicher fehl, aber niemand kann sich anmelden).

## Noch nicht gebaut

* Single Sign-on und Passkeys innerhalb der eigenen Konsole eines Mandanten.
* Die Konsole eines Mandanten zeigt installationsweite Steuerungen als „wird vom Betreiber dieser Installation verwaltet“, statt
  sie ganz auszublenden.

* Mandanten auf PostgreSQL sind gebaut, aber **Experimentell** (4.4): siehe die Grenze oben. Nicht erledigt: das Messen mit 10,
  50 und 100 Mandanten und ein Lauf auf einem verwalteten PostgreSQL-Dienst. Auf PostgreSQL wird keine Zahl von Mandanten je
  Server zugesagt.

## Details aus der Konsole

Erklärungen, die früher auf den Konsolenbildschirmen abgedruckt waren. Die Konsole zeigt eine Kurzfassung hinter der kleinen Schaltfläche (i) neben der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Eine Zeile pro Standort (Geräteanzahl, offene Warnungen, letzter Bericht). Nützlich, sobald Sie mehr als ein paar Standorte verwalten — ein MSP mit mehreren Kunden oder ein Unternehmen mit mehreren Niederlassungen.
* Wie viele hochgeladene Backups jedes Kunden diese Installation behält: zuerst das neueste jedes Tages, dann weitere (4.10.1); was über die Zahl hinausgeht, wird automatisch entfernt. Nur relevant, sobald Kunden hier Backups hochladen.

<!-- source-sha256: 06dc3c4fe1def62abd29c6267f03325951e8c8cb79858a37d12a60e282a145be -->
