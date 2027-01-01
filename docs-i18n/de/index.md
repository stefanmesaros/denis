# DENIS-Dokumentation

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/index.md).*

**DENIS** (*Device Enumeration & Network Inventory Security*) findet jedes Gerät in Ihrem Netzwerk, führt ein
Inventar, das Sie bearbeiten und exportieren können, lernt, was für jedes Gerät normal ist, und sagt Ihnen, wenn
etwas nicht normal ist. Es funktioniert in Büro- und Heimnetzen (IT) und in Industrienetzen (OT).

**Dinge finden:** Das Suchfeld oben auf jeder Dokumentationsseite durchsucht alle Seiten, einschließlich der
Einrichtungsseiten für jeden Connector zur Portsteuerung (im Menü unter *Zonen und Richtlinien* aufgeführt). Geben Sie
ein oder mehrere Wörter ein und drücken Sie die Eingabetaste; jedes Wort muss im selben Abschnitt vorkommen.
Groß- und Kleinschreibung und Akzente spielen keine Rolle, und ein Wort passt auch auf längere Wörter, die es
enthalten („switch“ findet „switches“). Jedes Ergebnis zeigt die Seite, den Abschnitt und die gefundenen Wörter und
verlinkt direkt zu diesem Abschnitt. Drücken Sie irgendwo auf einer Dokumentationsseite `/`, um zum Suchfeld zu
springen (es funktioniert auch ohne JavaScript als gewöhnliches Formular: `/docs/search?q=your+words`).

| Ich möchte … | Lesen Sie |
|---|---|
| Es installieren und mein Netzwerk sehen | [Schnellstart](quickstart.md) |
| Mich in der Konsole Reiter für Reiter zurechtfinden | [Rundgang durch die Konsole](tour.md) |
| Verstehen, was die Zahlen und Warnungen bedeuten | [Konzepte](concepts.md) |
| Ein Geräteregister führen (Besitzer, Seriennummern, Garantien, Symbole) | [Asset-Management](asset-management.md) |
| Sehen, welche Verbindungen ein Gerät hatte und wie sicher DENIS ist (durch Inhalt bestätigt, Port-Vermutung, nicht entschieden) | [Was eine Verbindung war](connection-protocols.md) |
| Sehen, welche Namen jedes Gerät nachgeschlagen hat (Passive DNS) | [Passive DNS](passive-dns.md) |
| In einer Liste durchsuchen, womit alle Geräte gesprochen haben: nach Adresse, Port, Transport, Richtung oder nachgeschlagenem Namen | [Datenverkehr](traffic.md) |
| Sehen, mit welchen KI-Diensten Ihr Netzwerk spricht, entscheiden, welche erlaubt sind, dies in gespeicherten Berichten sehen und sehen, auf welchen Geräten ein KI-Server läuft (nur Namen und Byte-Zahlen, niemals Inhalte) | [KI-Sichtbarkeit](ai-visibility.md) |
| Sehen, was zuerst zu beheben ist (exponierte Dienste, ausgemusterte Geräte online, fehlende Besitzer …) | [Reihenfolge der Arbeit](concepts.md#reihenfolge-der-arbeit), [Erkennungsregeln › Befunde](detection-rules.md#befunde-bestehende-probleme-mit-behebung) |
| Genau wissen, welche Erkennungen es gibt und wie man sie einstellt | [Erkennungsregeln](detection-rules.md) |
| Einen zusammengefassten Vorfall bearbeiten statt eines Dutzends einzelner Warnungen, mit einer Priorität, die sagt, was zuerst zu tun ist | [Vorfälle](incidents.md) |
| Beschreiben, wie Ihr Netzwerk aufgeteilt sein soll, und benachrichtigt werden, wenn Datenverkehr eine Grenze überschreitet, die er nicht überschreiten sollte | [Zonen und Richtlinien](segmentation.md) |
| Ein Gerät blockieren oder unter Quarantäne stellen, einen Datenfluss blockieren oder einen Switch-Port über einen Firewall-, Controller-, Cloud- oder Switch-Connector abschalten; die experimentellen Automatisierungsstufen | [Durchsetzung](enforcement.md) |
| Sehen, welche Geräte Ihre Verwaltungs-, Verzeichnis-, Scan- und Endpoint-Schutz-Werkzeuge nicht erreichen und ob die Zahlen besser werden | [Kontrollabdeckung und Verlauf der Sicherheitslage](coverage.md) |
| Es in einem Industrienetz (OT/ICS) einsetzen | [OT-Leitfaden](ot-guide.md) |
| Es für einen Kunden betreiben: Benutzer, Agenten, TLS, Sicherungen | [Bereitstellung und Administration](deployment.md) |
| Zwei Knoten auf PostgreSQL mit automatischem Failover betreiben | [Hochverfügbarkeit](high-availability.md) |
| Es für mehrere Kunden auf einer Installation betreiben, mit MSP-Technikerkonten | [Mandantenfähigkeit](multi-tenancy.md) |
| Die eigenen DENIS-Installationen der Kunden aus der Ferne von einer MSP-Konsole aus verwalten und einen Regelsatz senden, den sie annehmen | [MSP-Verwaltung](msp-management.md) |
| Warnungen an Slack, Teams, E-Mail, PagerDuty, Pushover, ntfy, Jira, ServiceNow oder einen Webhook senden; Wartungsmodus | [Alarmierung](alerting.md) |
| DENIS Warnungen sortieren und erklären und Ihnen jeweils eine Frage stellen lassen (experimentell); Schattenmodus, Freigabe per Telefon, KI-Optionen | [Autopilot](autopilot.md) |
| Ereignisse, Audit-Protokoll und Inventar an OpenObserve, Ereignisse/Befunde/Audit an ein SIEM (Syslog: CEF/LEEF/JSON) oder ECS-Dokumente an Elasticsearch/OpenSearch senden | [Export](export.md) |
| Sehen, an welchem Switch-Port jedes Gerät angeschlossen ist (SNMP) | [Switches](switches.md) |
| Vom DENIS-Server aus prüfen, ob ein Dienst antwortet: ein Ping, ein TCP-Port, eine DNS-Anfrage oder eine Webseite, und wann sein Zertifikat abläuft (experimentell) | [Dienstprüfungen](service-checks.md) |
| Benachrichtigt werden, wenn sich die Konfiguration eines Cisco-Switches geändert hat und ob sie gespeichert wurde, oder teilweise die eines FortiGate, Palo Alto, MikroTik, UniFi oder Omada (nicht was geändert wurde oder wer; experimentell) | [Konfigurationsänderungen](config-changes.md) |
| Erfahren, wenn jemand nach einer Adresse fragt, die nichts verwenden sollte (experimentell) | [Stille Ziele](quiet-targets.md) |
| Konfigurationsdateien von Switches, Firewalls und Controllern beim Gerät aufbewahren, verschlüsselt | [Konfigurationsdateien](config-files.md) |
| Aus den Accounting-Datensätzen Ihrer Switches oder RADIUS-Server sehen, wer an welchem Gerät angemeldet ist (802.1X, experimentell) | [RADIUS-Accounting](radius-accounting.md) |
| Die Protokollzeilen (Syslog) von Switches, Firewalls und Linux-Hosts empfangen, sie als das sehen, was der Absender gemeldet hat, und über wiederholte fehlgeschlagene Anmeldungen oder eine Konfigurationsänderung benachrichtigt werden (experimentell, standardmäßig aus) | [Syslog-Empfang](syslog-input.md) |
| Sehen, wie ausgelastet meine Switch-Ports sind, ihre Fehler und Neustarts, und benachrichtigt werden, wenn eine ausgewählte Verbindung ausfällt (experimentell) | [Switches › Port-Zustand](switches.md#portzustand-datenverkehr-fehler-und-neustarts-experimentell-460) |
| Die Liste „Braucht Aufmerksamkeit“ in der Übersicht lesen | [Schnellstart › Braucht Aufmerksamkeit](quickstart.md#2a-der-einrichtungsassistent-ihr-erster-blick-auf-das-netzwerk), [Switches](switches.md#auf-der-übersicht-und-der-seite-zustand) |
| DENIS einen Mirror über RSPAN, ERSPAN, VXLAN oder einen anderen Tunnel zuführen | [Tunnel-Mirroring](tunnel-mirroring.md) |
| Sehen, was DENIS nicht sehen kann und wo der Sensor hingehört | [Was DENIS nicht sehen kann](visibility.md) |
| Verstehen, warum ein IDS, IPS oder Endpoint-Produkt DENIS als Portscan meldet und was zu tun ist | [Sicherheitswerkzeuge, die DENIS melden können](security-tools.md) |
| Einen KI-Assistenten DENIS über MCP lesen lassen (welche Vorfälle offen sind, was über ein Gerät bekannt ist) und das Protokoll jedes Aufrufs sehen (experimentell, standardmäßig aus) | [KI-Assistenten (MCP)](mcp.md) |
| Es in Docker betreiben | [Docker](docker.md) |
| Sichern und wiederherstellen, Demodaten laden, DENIS selbst überwachen, eine Installation dimensionieren | [Betrieb](operations.md) |
| Logo, Farben und Tag-/Nachtmodus des Kunden auf dem Portal anbringen | [Branding](branding.md) |
| DENIS aktuell halten (Änderungsprotokoll, jetzt oder später installieren, automatische Sicherung, entfernte Agenten, wenn GitHub nicht erreichbar ist) | [Aktualisierungen](updates.md) |
| Auf 4.11 aktualisieren (die Datenbank, Reihenfolge der Aktualisierungen beim MSP und Einladungen, zweite Signatur) | [Upgrade auf 4.11](updates.md#upgrade-auf-411) |
| Auf 4.6 aktualisieren (die Kopie, bevor die Datenbank geändert wird, automatische Reaktionen zurückgehalten, bis die Aktualisierung bestätigt ist, Zurückgehen ohne Wiederherstellung) | [Zurückgehen ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460), [Nie mitten in einer Durchsetzungsaktion](updates.md#nie-mitten-in-einer-durchsetzungsaktion) |
| Auf 4.4 aktualisieren (die einseitige Änderung gespeicherter Geheimnisse, der Weg zurück, neue Regeln, die ausgeschaltet ankommen) und sehen, was 4.4.0 nicht kann | [Upgrade auf 4.4](updates.md#upgrade-auf-44), [Bekannte Grenzen in 4.4.0](updates.md#bekannte-grenzen-in-440) |
| Auf 4.3 aktualisieren (was sich für Administratoren ändert, der abuse.ch-Schlüssel) und sehen, was 4.3.0 nicht kann | [Upgrade auf 4.3](updates.md#upgrade-auf-43), [Bekannte Grenzen in 4.3.0](updates.md#bekannte-grenzen-in-430) |
| Sehen, was auf echter Hardware getestet wurde und was nur an einem Simulator | [Validierung der Durchsetzung](nac/validation.md) |
| Seine Sicherheit bewerten oder härten | [Sicherheit](security.md) |
| Die Schlüssel ändern, die gespeicherte Geheimnisse schützen, eine mit Passphrase geschützte Kopie des Hauptschlüssels aufbewahren, einen Mandanten mit seinen Geheimnissen umziehen | [Schlüsselverwaltung](key-management.md) |
| Die Software-Stückliste (SBOM) erhalten oder sehen, wie DENIS auf den EU Cyber Resilience Act vorbereitet wird (nicht zertifiziert) | [SBOM](https://github.com/stefanmesaros/denis/blob/main/docs/compliance/SBOM.md), [CRA-Bereitschaft](https://github.com/stefanmesaros/denis/blob/main/docs/compliance/CRA.md) |
| Beim Testen von DENIS helfen und melden, was ich finde | [DENIS testen](community-testing.md) |
| Wissen, was die Community-Edition abdeckt und wie eine kommerzielle Lizenz funktioniert | [Lizenzierung](licensing.md) |
| Automatisieren oder integrieren | [API-Referenz](api.md) |
| Etwas funktioniert nicht | [Fehlerbehebung](troubleshooting.md) |

## Was DENIS tut

1. **Entdeckt** Geräte passiv (es hört zu: ARP, DHCP, mDNS, SSDP, LLDP/CDP, Industrieprotokolle) und optional
   aktiv (ein schonender ARP-Durchlauf, Ping und ein leichter Portscan gewöhnlicher Geräte).
2. **Erstellt einen Fingerabdruck** für jedes: Hersteller, Gerätetyp, Betriebssystem, offene Dienste, mit einer
   Erklärung, *warum* es das glaubt.
3. **Verfolgt** es: ein Name, Besitzer, Standort, eine Seriennummer, Inventarnummer, Garantiedatum, Kritikalität
   und ein Symbol, die *Sie* pflegen, mit vollständigem Änderungsverlauf.
4. **Lernt** das normale Verhalten jedes Geräts und löst **bewertete Warnungen** (0–100) aus, wenn es sich ändert.
5. **Berichtet**: nach Risiko geordnete Geräteliste, Warnungen, stehende Befunde, Compliance-Nachweise, Trends,
   CSV-Exporte sowie gespeicherte oder druckbare Berichte.

## Was DENIS nicht ist

* Kein System zur Verhinderung von Eindringlingen (Intrusion *Prevention*): Es sitzt nicht inline, und
  standardmäßig beobachtet und warnt es und blockiert nichts von sich aus. Wenn ein Administrator die Durchsetzung
  einschaltet, kann DENIS über 22 Arten von Connectoren ein Gerät blockieren oder unter Quarantäne stellen, einen
  Datenfluss blockieren, seine Sitzungen beenden oder einen Switch-Port abschalten, wobei jede Aktion von einem
  Administrator bestätigt wird ([Durchsetzung](enforcement.md), [Einen Port deaktivieren](switches.md#einen-port-deaktivieren)).
  Die automatische Durchsetzung durch Regeln (Stufe (b)) und das Blockierenlassen durch den Autopilot (Stufe (c)) sind
  experimentell und standardmäßig aus.
* Kein Schwachstellenscanner: Es testet keine Passwörter und nutzt nichts aus. Es markiert exponierte riskante
  Dienste (Telnet, RDP, …) und ungewöhnliches Verhalten.
* Es sieht nur, was bei ihm ankommt. In einem normalen geswitchten Netzwerk sieht ein Collector den
  Broadcast-Verkehr und seinen eigenen Verkehr. Für die Verkehrsanalyse des ganzen Netzwerks stellen Sie ihn an
  einen **Mirror-/SPAN-Port** oder auf das Gateway
  (siehe [Konzepte › Sichtbarkeit](concepts.md#sichtbarkeit-was-von-wo-aus-gesehen-werden-kann)).

<!-- source-sha256: 9cf29d3a258c0402bb09c926af7bad9278588c577b74f820a56f203945fb317b -->
