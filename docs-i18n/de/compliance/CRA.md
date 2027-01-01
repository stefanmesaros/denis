# Stand zum Cyber Resilience Act

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/compliance/CRA.md).*

Diese Seite beschreibt, wie DENIS auf die **Cyberresilienz-Verordnung (Cyber Resilience Act)** (Verordnung (EU) 2024/2847, der
„CRA“) vorbereitet wird. Sie ist für Kunden, deren Sicherheitsprüfer und Auditoren geschrieben. Sie sagt, was heute existiert, wo
die Belege sind und was noch offen ist. Nichts auf dieser Seite ist eine Konformitätserklärung.

**DENIS ist nicht CRA-konform, nicht zertifiziert und nicht CE-gekennzeichnet.** Es ist so gestaltet, dass es sich an den
Anforderungen des CRA ausrichtet, und wird auf eine Konformitätsbewertung vorbereitet. Wo diese Seite „Beleg“ sagt, verweist sie
auf eine Datei oder ein Dokument, das ein Leser öffnen und prüfen kann.

## Zweck und Geltungsbereich

* **Produkt.** DENIS (Device Enumeration & Network Inventory Security) ist Software zur Netzwerkerkennung und -reaktion mit einer
  optionalen Funktion zur Netzwerkzugangskontrolle (Durchsetzung): Es entdeckt Geräte passiv und aktiv, löst Warnungen aus und
  sperrt oder isoliert, wenn ein Administrator es erlaubt, Geräte über Firewalls, Switches und Controller. Es ist ein Produkt mit
  digitalen Elementen im Sinne des CRA: Software mit Datenverbindung, die auf der eigenen Hardware des Kunden oder in einem
  Container läuft. Ein entfernter Agent ist dasselbe Programm in einem anderen Modus.
* **In der Europäischen Union (Slowakei) entwickelt.**
* **Hersteller:** Štefan Mesároš, vorerst eine natürliche Person. DENIS wird noch nicht verkauft, und es gibt keine juristische
  Person; eine juristische Person wird vor dem ersten Verkauf gegründet, und diese Seite nennt sie dann. Sicherheitskontakt:
  mail@usedenis.com. Die Postanschrift für die EU-Konformitätserklärung ist **vom Hersteller anzugeben**, wenn die Erklärung
  erstellt wird.
* **Was diese Seite abdeckt:** die Community-Edition und die kommerzielle Lizenz, die dasselbe Programm sind, in allen Modi
  (eigenständig, Master, Agent), das Installationsprogramm, den Aktualisierungsmechanismus und das Container-Image.
* **Was sie nicht abdeckt:** die nur für den Anbieter bestimmten Lizenzwerkzeuge (`license_issuer`, `license_portal`, nie
  ausgeliefert), Drittdienste, mit denen DENIS spricht, und Ihre eigene Bereitstellung (Netzwerk, Härtung des Hosts, Backups).

## Stand heute

* DENIS wird **derzeit nicht verkauft.** Lizenzen werden auf Anfrage manuell ausgestellt. Die Community-Edition wird unter der
  DENIS Community License auf GitHub veröffentlicht.
* Der CRA ist am **10. Dezember 2024** in Kraft getreten. Die Meldepflichten für Hersteller (aktiv ausgenutzte Schwachstellen und
  schwerwiegende Sicherheitsvorfälle, Artikel 14) gelten ab dem **11. September 2026**, und die Verordnung gilt vollständig ab dem
  **11. Dezember 2027.**
* Der Meldetermin ist bereits vorbei. Ob er für ein Produkt gilt, das nicht verkauft, aber als kostenlose Edition verteilt wird,
  ist eine Frage für eine Rechtsberatung; **diese Seite nimmt an, dass er gilt**, und der Prozess unten ist so gebaut, dass er vom
  ersten Tag an befolgt werden kann (siehe [Umgang mit Schwachstellen](#umgang-mit-schwachstellen-und-meldungen)).
* Daten und Artikelnummern auf dieser Seite stammen aus der Verordnung, wie der Maintainer sie liest. Sie sind eine Lesehilfe,
  keine Rechtsberatung. Prüfen Sie sie am amtlichen Text, bevor Sie sich darauf stützen.

## Produkteinstufung (Annahme)

Der CRA ordnet Produkte in eine Standardklasse, **Klasse I** und **Klasse II** (Anhang III). Unter anderem führt Anhang III
Firewalls sowie Systeme zur Angriffserkennung und -verhinderung in Klasse II und Netzwerkmanagementsysteme sowie Systeme für das
Sicherheitsinformations- und Ereignismanagement (SIEM) in Klasse I.

DENIS macht Netzwerkerkennung und -reaktion, und seine Durchsetzungsfunktion wirkt auf Firewalls, Switches und Controller. Es wird
daher **vorsorglich angenommen, dass es in Klasse II fällt**, die eine **Konformitätsbewertung durch Dritte** (durch eine benannte
Stelle) statt der eigenen Bewertung des Herstellers verlangt.

Die **endgültige Einstufung und der Weg der Konformitätsbewertung sind mit einer benannten Stelle oder einer Rechtsberatung zu
bestätigen.** Bis dahin erhebt DENIS keinen Anspruch auf Konformität, Zertifizierung oder CE-Kennzeichnung.

## Wie DENIS den grundlegenden Anforderungen entspricht (Anhang I)

Anhang I Teil I führt die Sicherheitseigenschaften auf, die ein Produkt haben muss; Teil II, wie Schwachstellen zu behandeln sind.
Die Tabelle gruppiert sie nach Themen. „Beleg“ ist, wo der Mechanismus beschrieben ist oder geprüft werden kann. „Stand“ ist die
ehrliche Lesart des Maintainers; „teilweise“ bedeutet, dass ein benannter Teil fehlt.

### Teil I: Eigenschaften des Produkts

| Anforderung (Thema) | Mechanismus in DENIS | Beleg | Stand |
|---|---|---|---|
| Sicher durch Gestaltung, risikobasiert | Bedrohungsmodell mit einer Tabelle der Maßnahmen je Wert; Design- und Code-Reviews vor Versionen; das Sicherheitsmodell der Durchsetzung ist aufgeschrieben | [docs/security.md](../security.md) (Bedrohungsmodell), [NAC.md](../../../NAC.md), Review-Aufzeichnungen, die der Maintainer aufbewahrt und Prüfern auf Anfrage gibt | teilweise: noch keine unabhängige Bewertung |
| Sicher durch Voreinstellung | Die Konsole lauscht standardmäßig auf Loopback; HTTPS ist standardmäßig mit einem erzeugten Zertifikat an; keine Standard-Zugangsdaten, das erste Administratorpasswort ist zufällig, wird einmal in eine nur vom Dienstkonto lesbare Datei geschrieben (nie ins Protokoll) und muss geändert werden; die Durchsetzung ist aus, bis ein Administrator sie einschaltet; experimentelle Connectoren und Aktionen liegen hinter Laborschaltern, die bei einer Neuinstallation aus sind und von einem Upgrade nie eingeschaltet werden; Autopilot und Regelaktionen standardmäßig aus | [docs/security.md](../security.md), [docs/deployment.md](../deployment.md), [docs/enforcement.md](../enforcement.md), `src/nac_lab.rs` | erledigt für die genannten Punkte |
| Keine bekannten ausnutzbaren Schwachstellen beim Inverkehrbringen | Tägliches `cargo audit` und `cargo deny` gegen die RustSec-Datenbank; CI-Audit-Job; ein akzeptierter Hinweis braucht eine schriftliche Begründung (ab 4.9.0 keiner) | `.github/workflows/dependency-audit.yml`, `.github/workflows/ci.yml`, `.cargo/audit.toml`, `deny.toml` | erledigt: Beide laufen auf GitHub, das Audit täglich; ab 4.9.0 ist kein Hinweis akzeptiert (RUSTSEC-2023-0071 verschwand mit den Single-Sign-on-Bibliotheken aus dem Baum) |
| Zugriffskontrolle und Authentifizierung | Rollen (Betrachter, Bearbeiter, Administrator), Berechtigungen je Standort, Argon2id-Passwort-Hashes, Sperren und Ratenbegrenzungen, Passkeys, Codes aus Authenticator-Apps, optionales Single Sign-on (OpenID Connect), Sitzungstoken nur als SHA-256 gespeichert, API-Token an das erzeugende Konto gebunden und widerrufbar; Durchsetzungsaktionen brauchen eine eigene Berechtigung und das Passwort der Person | [docs/security.md](../security.md) (Anmeldegrenzen, Passkeys, TOTP), `src/auth.rs`, `src/access.rs`, `src/nac_perm.rs` | erledigt; Single Sign-on wurde nicht gegen einen echten Identitätsanbieter ausgeführt (in docs/security.md angegeben) |
| Vertraulichkeit der Daten | HTTPS für Konsole und Agentenkanal (TLS 1.2/1.3; Agenten pinnen die CA des Masters, keine Option, die Prüfung zu überspringen); Zugangsdaten der Integrationen und Authenticator-App-Geheimnisse als AES-256-GCM-Chiffrat unter einem Schlüssel außerhalb der Datenbank; Geheimnisse standardmäßig nicht in Backups | [docs/security.md](../security.md), `src/secrets.rs` | teilweise: **keine Verschlüsselung ruhender Daten** für die Inventardatenbank (Festplattenverschlüsselung verwenden); die Datenbankdatei wird durch Dateirechte nur für den Eigentümer geschützt (Modus 0600) |
| Integrität von Daten und Programmen | Versionen werden mit zwei Signaturen über `SHA256SUMS` geprüft (Ed25519 und, ab 4.11.0, SLH-DSA; Schlüssel ins Programm eingebaut); das Installationsprogramm verifiziert die Signatur vor der Installation; der Aktualisierungsmechanismus verifiziert sie, bevor er das Programm ersetzt; gespeicherte Durchsetzungspläne werden einmal verbraucht; jede Durchsetzungsaktion wird in ein Journal geschrieben, bevor das Gerät berührt wird | [docs/updates.md](../updates.md), [RELEASING.md](../../../RELEASING.md), `packaging/install.sh`, `src/update.rs`, `src/nac_plan.rs` | erledigt |
| Datenminimierung | Passive Beobachtung; keine Telemetrie; die ausgehenden Anfragen, die eine Standardinstallation von sich aus stellt, sind aufgeführt und jede lässt sich abschalten | [docs/security.md](../security.md) (Ausgehende Verbindungen) | erledigt |
| Verfügbarkeit und Widerstandsfähigkeit | Die Mitschnittaufsicht versucht fehlende oder ausgefallene Mitschnittschnittstellen selbst erneut; lang laufende Aufgaben werden überwacht und neu gestartet; begrenzte Tabellen und Grenzen je Anfrage; Ratenbegrenzungen für Anmeldung und Token; Hochverfügbarkeit mit zwei Knoten auf PostgreSQL | `src/capture_supervisor.rs`, `src/supervisor.rs`, [docs/high-availability.md](../high-availability.md) | teilweise: Hochverfügbarkeit ist auf einer Maschine gemessen; noch keine Epochen-Sperre der Datenbankschreibvorgänge (geplant) |
| Begrenzte Angriffsfläche | Läuft als unprivilegierter Benutzer mit nur `CAP_NET_RAW` und `CAP_NET_ADMIN`, `NoNewPrivileges`, `ProtectSystem=strict` in der Dienstdatei; jeder Paketparser prüft seine Grenzen und ist fuzz-getestet; strikte Content-Security-Policy; jede Route hat eine Rolle und eine Remote-Klasse, und ein Test lässt den Build scheitern, wenn eine fehlt | `packaging/install.sh`, [docs/security.md](../security.md) (Durchgeführte Verifikation), `src/web/policy.rs`, `src/web/remote_policy.rs`, `fuzz/` | erledigt; die Fuzzing-Läufe waren kurz (in docs/security.md angegeben) |
| Die Auswirkung eines Vorfalls mindern | Notschalter der Durchsetzung und Stundenlimit; geschützte Netze und Finger-weg-Liste; zeitlich begrenzte Aktionen werden zurückgenommen; ein Connector wirkt nie auf sein eigenes Gerät; automatische Aktionen nur über abgesicherte, experimentelle Wege mit Probezeit; Mandantenisolation (eine Datenbank je Kunde) | [docs/enforcement.md](../enforcement.md), [NAC.md](../../../NAC.md), [docs/multi-tenancy.md](../multi-tenancy.md) | in der Simulation erledigt; **die meisten Durchsetzungsfähigkeiten sind noch nicht an echten Geräten validiert** (siehe unten) |
| Protokollierung und Überwachung | Audit-Protokoll der Anmeldungen, der Konfiguration und jeder Durchsetzungsaktion mit alten und neuen Werten; Benachrichtigungszentrale; Export von Ereignissen, Befunden und Audit-Protokoll an ein SIEM (Syslog CEF/LEEF/JSON) | [docs/export.md](../export.md), [docs/alerting.md](../alerting.md), `src/notice.rs` | erledigt; das Audit-Protokoll ist weder signiert noch nur einmal beschreibbar |
| Sicheres Entfernen von Daten und Einstellungen | `denis erase`, *Alle Daten löschen* in der Konsole, `--uninstall --purge` im Installationsprogramm (und `--purge-storage` für andere Platten) | [docs/deployment.md](../deployment.md), [docs/operations.md](../operations.md) | erledigt |
| Sicherheitsaktualisierungen | **Automatische Sicherheitsaktualisierungen sind standardmäßig an, Abwahl möglich** (4.2): Eine signierte, stabile Version der laufenden Minor-Linie wird von selbst installiert, über dieselben Schritte aus Signatur, Prüfsumme, Backup und Rollback wie eine manuelle Installation, nie während eine Durchsetzungsaktion läuft; neue Minor- oder Major-Versionen warten auf den Administrator. Eine Einstellung schaltet es ab (Administratoren, mit altem und neuem Wert auditiert); solange es aus ist, zeigt der Zustand einen stehenden Hinweis. Eine vor 4.2 vorhandene Installation behält ihr Verhalten und wird einmal gefragt. Die Konsole prüft alle 6 Stunden und installiert alles andere auf Aktion eines Administrators oder zu einer gewählten Zeit; entfernte Agenten folgen der Wahl des Masters innerhalb seiner Versionslinie, sofern für sie kein Modus gespeichert ist | [docs/updates.md](../updates.md#automatische-sicherheitsaktualisierungen), `src/update/auto.rs`, `src/update.rs`, `src/agent_update.rs` | im Code und in Tests erledigt (4.2); bestehende Installationen sind erst an, nachdem der Administrator zustimmt |

### Teil II: Umgang mit Schwachstellen

| Anforderung (Thema) | Mechanismus in DENIS | Beleg | Stand |
|---|---|---|---|
| Komponenten ermitteln und dokumentieren (SBOM) | Stücklisten im Format CycloneDX und SPDX aus `Cargo.lock` plus den statischen libpcap und musl, jeder Version beigefügt | [SBOM.md](SBOM.md), `tools/sbom.sh`, `tools/sbom-extra.json` | erledigt: Der Release-Job fügt sie bei (an den veröffentlichten Versionen ab 4.2.0 verifiziert) |
| Unverzüglich beheben; Sicherheitsaktualisierungen | Behebungen werden als Patch-Versionen der betroffenen Minor-Linie über den signierten Aktualisierungsweg veröffentlicht und installieren sich dort automatisch, wo automatische Sicherheitsaktualisierungen an sind; eine Version, die ein Sicherheitsproblem behebt, ist markiert (`SECURITY-RELEASE`, in ihrer signierten Prüfsummenliste aufgeführt; auf usedenis.com im signierten Manifest; ein Etikett nur für die Konsole, [RELEASING.md](../../../RELEASING.md)) und wird mit einem hohen Hinweis angekündigt, wo sie sich nicht selbst installiert | `CHANGELOG.md`, [docs/updates.md](../updates.md#automatische-sicherheitsaktualisierungen), [RELEASING.md](../../../RELEASING.md) | erledigt; kein eigener Strom nur für Sicherheitsversionen |
| Regelmäßige Tests und Reviews | Etwa 12.700 automatisierte Tests, Fuzz-Targets für die Parser nicht vertrauenswürdiger Eingaben, clippy mit Warnungen als Fehlern, ein Pre-Release-Skript, das beim ersten Fehler anhält, Code-Reviews vor Versionen | `tools/pre-release.sh`, `.github/workflows/ci.yml`, `fuzz/`, [RELEASING.md](../../../RELEASING.md) | teilweise: **noch kein unabhängiger Penetrationstest** |
| Behobene Schwachstellen öffentlich bekannt geben | GitHub-Sicherheitshinweise für bestätigte Probleme; Meldende werden genannt, sofern sie nichts anderes wünschen | [SECURITY.md](../../../SECURITY.md) | Prozess besteht; aus diesem Prozess wurde noch kein Hinweis veröffentlicht |
| Richtlinie zur koordinierten Offenlegung von Schwachstellen | Private Meldung über GitHub; Bestätigung innerhalb von 3 Arbeitstagen; Bewertung und ein Plan zur Behebung oder Minderung innerhalb von 30 Tagen bei ernsten Problemen; bis zu 90 Tage vor Veröffentlichung | [SECURITY.md](../../../SECURITY.md) | erledigt |
| Kontaktadresse für Meldungen | Private Schwachstellenmeldung von GitHub im Reiter Security des Repositorys oder mail@usedenis.com | [SECURITY.md](../../../SECURITY.md) | erledigt: private Schwachstellenmeldung von GitHub oder E-Mail an mail@usedenis.com für Meldende ohne GitHub-Konto |
| Sichere Verteilung der Aktualisierungen | Signierte Prüfsummenliste, HTTPS, ein zweiter Downloadhost, der nur genutzt wird, wenn GitHub nicht erreichbar ist (dieselben Signaturregeln, keine Weiterleitungen) | [docs/updates.md](../updates.md), `tools/mirror-hosting.md` | erledigt |
| Sicherheitspatches mit Hinweisen | Behebungen werden in normalen Versionen ausgeliefert; die Aktualisierungsleiste und das Änderungsprotokoll sagen dem Administrator, was sich geändert hat | [docs/updates.md](../updates.md), `CHANGELOG.md` | als Zusage erledigt: Sicherheitsbehebungen sind immer kostenlos (siehe Unterstützungszeitraum); es gibt keinen eigenen Strom nur für Sicherheitsversionen |

## Umgang mit Schwachstellen und Meldungen

**Meldungen entgegennehmen (heute).** Meldungen kommen über die private Schwachstellenmeldung von GitHub oder per E-Mail an
mail@usedenis.com ([SECURITY.md](../../../SECURITY.md)). Der Maintainer bestätigt innerhalb von 3 Arbeitstagen und gibt bei
ernsten Problemen innerhalb von 30 Tagen eine Bewertung und einen Plan zur Behebung oder Minderung.

**Selbst finden.** Eine Abhängigkeitsprüfung läuft täglich (`cargo audit`, `cargo deny`); ein fehlgeschlagener Lauf wird von
GitHub an den Eigentümer des Repositorys gemeldet (gemäß den Benachrichtigungseinstellungen des Eigentümers). Die Stückliste
erlaubt Kunden, eigene Scanner laufen zu lassen (siehe [SBOM.md](SBOM.md)).

**Meldung an die Behörden (Artikel 14).** Der CRA verlangt von Herstellern, aktiv ausgenutzte Schwachstellen und schwerwiegende
Sicherheitsvorfälle über eine einheitliche Meldeplattform zu melden, die von ENISA und dem nationalen CSIRT betrieben wird: eine
Frühwarnung innerhalb von 24 Stunden nach Kenntnis, eine Meldung innerhalb von 72 Stunden und danach ein Abschlussbericht (14 Tage,
nachdem eine Behebung für eine Schwachstelle verfügbar ist, einen Monat nach der Meldung bei einem Vorfall; prüfen Sie die genauen
Fristen am amtlichen Text). **Entschieden:** Der Hersteller (Štefan Mesároš) reicht diese Meldungen ein und entscheidet, ob eine
Schwachstelle aktiv ausgenutzt wird. Der Prozess:

1. Eine Meldung oder ein Befund (eigene Prüfung, Abhängigkeitsaudit, Meldung von außen) wird am Tag des Eingangs bewertet.
2. Der Hersteller entscheidet, ob es Belege gibt, dass die Schwachstelle in freier Wildbahn ausgenutzt wird. Wenn ja, startet
   dieser Moment die 24-Stunden-Frist; die Entscheidung und ihre Zeit werden aufgeschrieben.
3. Die Frühwarnung, die 72-Stunden-Meldung und der Abschlussbericht werden auf der Meldeplattform der ENISA eingereicht.
4. Betroffene Benutzer werden über die Aktualisierungsleiste und `CHANGELOG.md` sowie durch einen GitHub-Sicherheitshinweis
   informiert.

**Noch offen, vom Hersteller zu entscheiden:**

* eine benannte Vertretung, wenn der Hersteller nicht verfügbar ist;
* das koordinierende nationale CSIRT und die Registrierung auf der Meldeplattform der ENISA, sobald sie verfügbar ist;
* ob eine Mailingliste für Sicherheitshinweise angeboten wird (es gibt keine).

**Benutzer informieren.** Eine behobene Schwachstelle wird in `CHANGELOG.md` beschrieben und, wenn sie bestätigt und ernst ist, in
einem GitHub-Sicherheitshinweis. Die Aktualisierungsleiste in der Konsole sagt Administratoren, dass eine neue Version verfügbar
ist.

## Unterstützungszeitraum

**Entschiedener Unterstützungszeitraum:**

* Jede Hauptversion (zum Beispiel 4.x) erhält **mindestens fünf Jahre** ab ihrer ersten Veröffentlichung Sicherheitsbehebungen.
* Neue Funktionen kommen nur in die neueste Version.
* Die aktuelle und die vorherige Minor-Linie erhalten immer Sicherheitsbehebungen.
* Sicherheitsbehebungen sind **immer kostenlos**.

Bis [SECURITY.md](../../../SECURITY.md) und die Download-Seite entsprechend aktualisiert sind, beschreiben sie noch die frühere,
engere Formulierung („nur die neueste Version und der Zweig `main`“, solange das Projekt jung ist); diese Seite nennt die
beabsichtigte Zusage. **Noch zu tun:** das Ende der Unterstützung jeder Version auf der Download-Seite und in der Konsole angeben
und entscheiden, was „unterstützt“ über Sicherheitsbehebungen hinaus umfasst.

## Bekannte Lücken und nächste Schritte

1. **Konformitätsbewertung.** Die Klasse bestätigen und für die Bewertung durch Dritte eine benannte Stelle wählen; noch keine
   wurde angesprochen. Harmonisierte Normen für den CRA sind noch nicht verfügbar, die Bewertung wird also direkt gegen die
   grundlegenden Anforderungen (oder gegen eine gemeinsame Spezifikation, falls eine veröffentlicht wird) erfolgen.
2. **Unabhängiger Penetrationstest.** Geplant, durch unabhängige Personen, nach dem Einfrieren des Funktionsumfangs; noch nicht
   durchgeführt. Danach wird eine Zusammenfassung ohne technische Details veröffentlicht
   ([SECURITY.md](../../../SECURITY.md), [docs/security.md](../security.md)).
3. **Hardwarevalidierung der Durchsetzung.** Von den 22 Connector-Arten wurden 25 Fähigkeiten (auf SNMP-Switches, Omada,
   MikroTik, UniFi, FortiGate, Palo Alto, AWS und Cisco FTD) an echten Geräten, in der Sandbox des Herstellers oder in einem
   Laborkonto validiert, jede auf der in [Validierung](../nac/validation.md) genannten Stufe; alles andere ist gegen
   Simulationen der dokumentierten Schnittstelle des Herstellers getestet und als experimentell gekennzeichnet
   ([NAC_HARDWARE_VALIDATION.md](../../../NAC_HARDWARE_VALIDATION.md)).
4. **Unterstützungszeitraum:** entschieden (siehe oben); die Enddaten veröffentlichen und SECURITY.md angleichen.
5. **Automatische Sicherheitsaktualisierungen als Standard**: seit 4.2 für Neuinstallationen vorhanden (Abwahl möglich); eine
   schon vorhandene Installation wird einmal gefragt und bleibt, wie sie war, bis der Administrator wählt (siehe Tabelle).
6. **Paket der technischen Dokumentation** (Anhang VII): Beschreibung von Design und Entwicklung, Risikobewertung,
   Testnachweise, die Liste der angewandten Normen. Die Teile existieren über das Repository verteilt; sie sind noch nicht zu
   einem gelenkten Paket zusammengestellt.
7. **EU-Konformitätserklärung und CE-Kennzeichnung:** nicht ausgestellt; sie folgen auf eine erfolgreiche Bewertung.
8. **Einheitliche Meldeplattform:** Registrierung und interner Prozess (siehe oben).
9. **Verschlüsselung ruhender Daten** für die Inventardatenbank stellt DENIS nicht bereit; Festplattenverschlüsselung wird
   empfohlen. (Zugangsdaten der Integrationen und seit 4.2 die Geheimnisse der Authenticator-Apps werden versiegelt gespeichert,
   mit einem außerhalb der Datenbank aufbewahrten Schlüssel.)
10. **Signiertes Audit-Protokoll:** Das Audit-Protokoll kann an ein SIEM exportiert werden, lässt aber für sich allein
    Manipulationen nicht erkennen.
11. **SBOM und täglicher Audit-Lauf:** Der Release-Job fügt die SBOM-Dateien jeder Version bei (an den veröffentlichten
    Versionen ab 4.2.0 verifiziert), und die tägliche Abhängigkeitsprüfung läuft nach Zeitplan; ein fehlgeschlagener Lauf wird vom
    Maintainer gelesen und beantwortet.
12. **Angaben zum Hersteller** für die Erklärung: Name und Kontakt stehen fest (siehe Geltungsbereich); die vor dem ersten Verkauf
    zu gründende juristische Person und die Postanschrift sind offen.

## Informationen für Prüfer

| Was | Wo |
|---|---|
| Produktbeschreibung, Funktionen, Grenzen der Edition | [README.md](../../../README.md), [docs/index.md](../index.md), [docs/licensing.md](../licensing.md) |
| Architektur, wo jedes Teilsystem liegt, was verifiziert ist | [ARCHITECTURE.md](../../../ARCHITECTURE.md) |
| Bedrohungsmodell, Maßnahmen, bekannte Einschränkungen, durchgeführte Verifikation | [docs/security.md](../security.md) |
| Sicherheitsmodell der Durchsetzung | [NAC.md](../../../NAC.md), [docs/enforcement.md](../enforcement.md) |
| Stand der Hardwarevalidierung | [NAC_HARDWARE_VALIDATION.md](../../../NAC_HARDWARE_VALIDATION.md), die erzeugte Matrix in [docs/enforcement.md](../enforcement.md) |
| Mandantenfähigkeit und Isolation | [docs/multi-tenancy.md](../multi-tenancy.md) |
| Hochverfügbarkeit | [docs/high-availability.md](../high-availability.md), [HA_DEPLOYMENT.md](../../../HA_DEPLOYMENT.md) |
| Richtlinie zur Schwachstellenmeldung | [SECURITY.md](../../../SECURITY.md) |
| Aktualisierungsmechanismus und Signierung | [docs/updates.md](../updates.md), [RELEASING.md](../../../RELEASING.md), `SHA256SUMS`, `SHA256SUMS.sig` und `SHA256SUMS.sig2` jeder Version |
| Software-Stückliste | [SBOM.md](SBOM.md); die Dateien liegen jeder Version ab 4.2.0 bei |
| Lizenzen von Drittanbietern | [THIRD-PARTY-LICENSES.md](../../../THIRD-PARTY-LICENSES.md), `deny.toml` |
| Abhängigkeitsprüfungen | `.github/workflows/dependency-audit.yml`, `.github/workflows/ci.yml`, `.cargo/audit.toml` |
| Release-Prozess und Prüfungen vor der Veröffentlichung | [RELEASING.md](../../../RELEASING.md), `tools/pre-release.sh`, `.github/workflows/release.yml` |
| Tests | `src/` (Unit-Tests neben dem Code), `tests/` (Integrationstests), `fuzz/` (Fuzz-Targets) |
| Änderungshistorie | `CHANGELOG.md` |
| Offene Arbeiten | [ROADMAP.md](../../../ROADMAP.md) |

Interne Code-Reviews werden nicht veröffentlicht. Die Review-Aufzeichnungen und die Dateien, die nur im Quell-Repository liegen (ältere Entwürfe in
`archive/`), erhalten Prüfer auf Anfrage unter einer Vertraulichkeitsvereinbarung. Eine öffentliche Zusammenfassung der
Review-Praxis steht im nächsten Abschnitt.

## Prüfpraxis

* **Automatisierte Tests:** etwa 12.700 Testfunktionen im Quellbaum (Unit-Tests in `src/`, Integrationstests in
  `tests/`, gezählt
  am 2027-01-01), etwa 130 Testskripte für die Konsole und 43 Fuzz-Targets für die Parser nicht vertrauenswürdiger
  Eingaben. Clippy
  läuft mit Warnungen als Fehlern, und `tools/pre-release.sh` hält beim ersten Fehler an.
* **Code-Reviews vor Versionen.** Die Version 4.2 hatte ein Review mit maximalem Aufwand der 4.2-Änderungen durch mehrere
  unabhängige Prüfer, und 4.6.0 bis 4.6.2 hatten jeweils ein Review des gesamten Codes (4.6.2 zusätzlich ein unabhängiges
  technisches Review). Jeder Befund wurde verifiziert und mit einem Regressionstest behoben oder für eine spätere Version
  festgehalten.
* **Abhängigkeiten:** täglich gegen die RustSec-Datenbank geprüft; jeder Version liegt eine Stückliste bei.
* **Nicht veröffentlicht:** die vollständigen Review-Berichte. Sie erhalten Prüfer auf Anfrage unter einer
  Vertraulichkeitsvereinbarung.
* **Unabhängiger Penetrationstest:** geplant, durch unabhängige Personen, nach dem Einfrieren des Funktionsumfangs; danach wird
  eine Zusammenfassung ohne technische Details veröffentlicht.

## Zusammenfassung der Entscheidungen

Vom Hersteller entschieden: Hersteller und Entwicklungsort (oben); Sicherheitskontakt mail@usedenis.com und private Meldung über
GitHub; Meldungen nach Artikel 14 durch den Hersteller; fünf Jahre Sicherheitsunterstützung je Hauptversion, Sicherheitsbehebungen
immer kostenlos; interne Reviews nicht veröffentlicht, Zusammenfassung hier; Penetrationstest geplant. Automatische
Sicherheitsaktualisierungen sind bei Neuinstallationen standardmäßig an und lassen sich abschalten (der Abschnitt zum
Aktualisierungsmechanismus beschreibt die Umsetzung). Noch offen: Vertretung für die Meldungen, Registrierung beim CSIRT,
juristische Person und Postanschrift, endgültige Einstufung und benannte Stelle.

<!-- source-sha256: 7cce8776fdd08790056f9007cc1469e0bcd8873d00fd0ba4266da293181524f9 -->
