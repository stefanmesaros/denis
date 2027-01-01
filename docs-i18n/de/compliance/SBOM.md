# Software-Stückliste (SBOM)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/compliance/SBOM.md).*

Eine SBOM führt jede Softwarekomponente auf, die Teil einer DENIS-Version ist, mit Version und Lizenz, damit Sie sie
gegen Schwachstellendatenbanken und Lizenzregeln prüfen können, ohne uns einfach glauben zu müssen. Diese Seite sagt,
wo Sie die SBOM von DENIS finden, was darin steht, wie Sie sie scannen und was sie nicht abdeckt.

**Verfügbarkeit:** Die SBOM-Dateien werden vom Release-Workflow ab der ersten Version erzeugt, die nach dem 2026-10-20
erstellt wurde. Frühere Versionen haben keine; für diese können Sie dieselben Dateien selbst aus dem Quellbaum erzeugen
(siehe [Selbst erzeugen](#selbst-erzeugen)). Die Versionen ab 4.2.0 enthalten sie (an den veröffentlichten Versionen
4.2.0, 4.3.0, 4.4.0, 4.5.0 und 4.6.2 verifiziert).

## Wo Sie sie finden

Jede Version bringt neben den Programmen zwei SBOM-Dateien und eine Prüfsummendatei mit:

| Datei | Format |
|---|---|
| `denis-<version>.cdx.json` | CycloneDX 1.6, JSON |
| `denis-<version>.spdx.json` | SPDX 2.3, JSON |
| `SBOM.sha256` | SHA-256 der beiden Dateien oben (`sha256sum -c SBOM.sha256`) |

* Auf GitHub: die Release-Seite der Version unter <https://github.com/stefanmesaros/denis/releases>, unter *Assets*.
* Auf dem Ausweich-Downloadhost: `https://usedenis.com/releases/<version>/` (dieselben Dateien, kopiert, wenn der
  Spiegel konfiguriert ist; der Spiegel ist nur ein Ausweichweg, GitHub ist der primäre Ort).

**Integrität.** Die Programmliste ist signiert (`SHA256SUMS`, mit `SHA256SUMS.sig` und, ab 4.11.0, `SHA256SUMS.sig2`;
siehe [Aktualisierungen](../updates.md)).
Die SBOM-Dateien sind **nicht** Teil dieser signierten Liste: Der Aktualisierungsmechanismus behandelt jeden Eintrag
`denis-*` der signierten Liste als Programm für eine Plattform, deshalb werden die SBOM-Dateien stattdessen mit der
separaten `SBOM.sha256` geprüft, die nicht mit dem Release-Schlüssel signiert ist. Laden Sie sie über HTTPS von der
Release-Seite herunter und vergleichen Sie sie mit der Prüfsumme.

## Was darin steht

* **Jedes Rust-Crate** in `Cargo.lock`: Name, exakte Version, Lizenzausdruck, Package-URL (`pkg:cargo/...`),
  Projekt- und Repository-URLs, wo das Crate sie angibt, und die Abhängigkeitskanten zwischen Crates. Rund 410 Crates,
  für alle unterstützten Plattformen und alle optionalen Features zusammen (sie kann also ein Crate nur für Windows oder
  nur für macOS aufführen, das das Linux-Programm nicht enthält: Sie beschreibt die Quellversion, nicht eine einzelne
  Binärdatei).
* **Komponenten, die keine Rust-Crates sind** und die die beiden statischen Linux-Programme
  (`denis-x86_64-unknown-linux-musl`, `denis-aarch64-unknown-linux-musl`) einbetten: die Paketerfassungsbibliothek
  **libpcap** und die C-Bibliothek **musl**, wie in `tools/sbom-extra.json` aufgeführt. Ihre Versionen sind die der
  Alpine-Pakete im Build-Image `rust:1-alpine` am Build-Tag; dieses Repository legt sie nicht fest, deshalb sagt die SBOM
  das und gibt keine Version an. Die glibc-Programme für Linux und die macOS-Programme betten libpcap nicht ein: Sie laden
  die libpcap des Systems, auf dem sie laufen; diese steht daher nicht in der SBOM, und Sie müssen sie selbst patchen.
* Das Produkt selbst als Hauptkomponente (`denis`, die Version der Veröffentlichung, Lizenz: siehe `LICENSE`).

## Was nicht darin steht

* Das Betriebssystem, die Schichten des Docker-Basisimages, Ihr Datenbankserver (PostgreSQL in der
  Hochverfügbarkeitseinrichtung) und das JavaScript/CSS in der Konsole: Die Konsole besteht aus eigens für DENIS
  geschriebenen einfachen Dateien und lädt kein Skript Dritter aus dem Internet.
* Hashes der einzelnen Crates: Sie stehen in `Cargo.lock`, die Teil des Quelltexts ist. Das SBOM-Werkzeug kopiert sie
  nicht.
* Die CycloneDX/SPDX-Felder `licenseConcluded` sind für Crates `NOASSERTION`: Die gezeigte Lizenz ist die, die das Crate
  angibt, keine rechtliche Prüfung. Die geprüfte Zusammenfassung steht in `THIRD-PARTY-LICENSES.md`.

## Scannen

Jeder Scanner, der CycloneDX oder SPDX liest, funktioniert. Beispiele (installieren Sie den Scanner aus seinem eigenen Projekt):

```sh
# Grype
grype sbom:./denis-4.11.0.cdx.json

# Trivy
trivy sbom ./denis-4.11.0.cdx.json

# OSV-Scanner
osv-scanner --sbom=denis-4.11.0.cdx.json
```

(Ersetzen Sie die Version durch die, die Sie heruntergeladen haben.) Ein Treffer ist eine Crate-Version, die zu einem
Sicherheitshinweis passt. Er ist für sich genommen kein Beweis, dass DENIS betroffen ist: Der Hinweis kann eine Funktion
betreffen, die DENIS nicht aufruft, oder eine Plattform, auf der es nicht läuft. DENIS prüft seine eigenen
Abhängigkeiten jeden Tag gegen die RustSec-Advisory-Datenbank (`cargo audit` und `cargo deny`, der Workflow
`dependency-audit.yml`); ein Hinweis, den DENIS akzeptiert, würde in `.cargo/audit.toml` begründet; ab 4.9.0 wird keiner
akzeptiert. Meldet ein Scanner etwas, das Sie für wichtig halten, melden Sie es wie in
[SECURITY.md](../../../SECURITY.md) beschrieben.

## Selbst erzeugen

Aus einem Checkout der Quellen einer Version (Rust-Toolchain und `python3` erforderlich). Das Skript liegt im Quellbaum
unter `tools/`; die Release-Dateien und diese öffentliche Dokumentation enthalten es nicht:

```sh
sh tools/sbom.sh            # writes target/sbom/denis-<version>.cdx.json and .spdx.json
```

Das Skript installiert `cargo-sbom` in einer festgelegten Version, falls es fehlt, liest `Cargo.lock`, fügt
`tools/sbom-extra.json` ein und prüft, dass beide Ausgaben gültiges JSON mit der erwarteten Anzahl von Einträgen sind.
Die Ausgabe erhält jedes Mal eine frische zufällige Seriennummer und einen neuen Zeitstempel, zwei Läufe unterscheiden
sich also nur in diesen Feldern.

<!-- source-sha256: 8c7e523696c800540f8e09ee24968a38c4e742b1038c1c771aaf97e032de9e7a -->
