# Leitfaden für Tester: beim Testen von DENIS helfen

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/community-testing.md).*

**[Treten Sie unserer Discord-Community bei →](https://discord.gg/QznSz2tCn)**, um Fragen zu stellen, Notizen zu vergleichen und anderen Testern zu erzählen, was Sie gefunden haben.

Danke, dass Sie DENIS testen. Diese Seite sagt Ihnen, wie Sie es installieren, was Sie zuerst ausprobieren sollten und wie
Sie Ihre Funde so melden, dass sie dem Entwickler nützen. Programmiererfahrung brauchen Sie nicht.

**Worauf Sie sich einlassen.** DENIS Community ist für private Netzwerke mit bis zu 100 Geräten kostenlos.
Es wird selbst gehostet: Es läuft auf Ihrem Rechner, und Ihr Netzwerkverkehr bleibt in Ihrem Netzwerk. Es hat keine
Telemetrie. Neben der Aktualisierungsprüfung (`api.github.com` alle 6 Stunden, und `usedenis.com` nur, wenn GitHub nicht
erreichbar ist; `--no-update-check` schaltet sie ab) ruft es einige Datenlisten ab und schlägt Namen externer Adressen nach;
nichts davon meldet, wie Sie DENIS nutzen. Siehe [Sicherheit](security.md#bedrohungsmodell).

**Ehrlicher Stand.** Die [Integrationsstatus-Tabelle der README](https://github.com/stefanmesaros/denis/blob/main/README.md#integration-status-what-is-validiert-and-what-is-not) sagt, was validiert ist und was nicht. Die Integrationen mit Firewalls, Switches, Cloud- und Verzeichnisdiensten wurden
anhand von Herstellerdokumentation und Test-Fixtures gebaut. Einige Aktionen hat der Maintainer danach auf echten Geräten geprüft
([Validierung](nac/validation.md) nennt jede); unabhängig hat sie bisher niemand validiert. Wenn Sie ein Gerät haben, ist das genau das, worüber wir hören möchten, und ein Bericht
„hat nicht funktioniert“ ist genauso nützlich wie ein „funktioniert“.

## 1. Installieren

Unterstützt: Linux (x86-64 und ARM64, einschließlich Raspberry Pi OS) und macOS (Intel und Apple silicon).
Es gibt außerdem ein [Docker-Image](docker.md). Einen paketierten Windows-Collector gibt es noch nicht.

* **Schnellster Blick, kein echtes Netzwerk:** Laden Sie die Binärdatei für Ihre Plattform von der
  [neuesten Version](https://github.com/stefanmesaros/denis/releases/latest) herunter und starten Sie die Demo (unten).
* **Dauerhafter Linux-Dienst:** das signierte Installationsprogramm, siehe [Bereitstellung](deployment.md):

  ```bash
  sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install
  ```

* **Docker:** `docker compose up demo` für die Demo; echte Erfassung braucht Host-Netzwerkmodus, siehe
  [Docker](docker.md).

Prüfen Sie die Version, die Sie ausführen (Sie brauchen sie für jeden Bericht): `denis --version` oder die Kopfzeile
der Konsole.

## 2. Zuerst die Demo starten

```bash
./denis demo --db demo.db load && ./denis serve --db demo.db --insecure-no-auth
```

Damit wird ein fiktives Unternehmen geladen und die Konsole nur auf Ihrem eigenen Rechner bereitgestellt, ohne Anmeldung
und ohne Erfassung. Klicken Sie durch die Seiten Geräte, Warnungen, Befunde und Netzwerk, um zu sehen, was DENIS zeigt,
wenn es arbeitet. Nichts, was Sie dort tun, berührt ein echtes Netzwerk. Siehe den [Konsolen-Rundgang](tour.md).

## 3. In Ihrem echten Netzwerk testen

```bash
./denis run
```

Es schreibt ein einmaliges Administratorpasswort in die Datei `first-admin-password` neben der Datenbank und stellt die
Konsole unter `https://localhost:8080` bereit (standardmäßig mit selbstsigniertem Zertifikat).

**Brauche ich einen Mirror-/SPAN-Port?** Ein Spiegelport (SPAN) oder ein Netzwerk-Tap ist **empfohlen**, weil DENIS nur so
den Verkehr zwischen *anderen* Geräten sehen kann. Er ist **nicht zwingend**. Ohne ihn findet DENIS trotzdem Geräte durch
den Broadcast- und Multicast-Verkehr, der seine eigene Netzwerkkarte erreicht (ARP, DHCP, mDNS, SSDP, LLDP), plus einen
aktiven Suchlauf; das reicht für die Geräteerkennung. Mit einem Spiegelport erhalten Sie zusätzlich Baselines des Verkehrs
je Gerät, wer mit wem spricht, und industrielle (OT-)Gespräche. Um einen zu nutzen, richten Sie den Spiegel auf Ihrem
Switch ein, wählen die Schnittstelle unter *Einstellungen → Erfassungsschnittstellen* und starten mit `--flows` (oder
`--profile ot` in einem Industrienetz). Einzelheiten:
[Konzepte › Sichtbarkeit](concepts.md#sichtbarkeit-was-von-wo-aus-gesehen-werden-kann).

Wenn nichts erscheint, siehe [Fehlerbehebung](troubleshooting.md) (Berechtigungen zur Erfassung, falsche Schnittstelle,
WLAN-Client-Isolation).

## 4. Was Sie in den ersten 30 Minuten testen

1. **Erkennung (5 Min.).** Öffnen Sie Geräte. Ist jedes Gerät aufgeführt, das Sie kennen? Gibt es Geräte, die Sie nicht
   erkennen? Zählen Sie sie gegen die Client-Liste Ihres Routers.
2. **Fingerprints (10 Min.).** Vergleichen Sie bei zehn Geräten Typ, Hersteller und Betriebssystem, die DENIS zeigt, mit
   der Wirklichkeit. Öffnen Sie die Geräteseite und lesen Sie *Warum diese Vermutung*. Melden Sie die falschen (Abschnitt 5).
3. **Ungewöhnliche Hardware (5 Min.).** Schauen Sie gezielt nach IoT, Druckern, Kameras, Fernsehern, Spielekonsolen,
   Smart-Home-Hubs, NAS-Geräten, Industriesteuerungen und allem Ungewöhnlichen. Das sind die wertvollsten Berichte.
4. **Netzwerkkarte (5 Min.).** Öffnen Sie Netzwerk → Karte. Entspricht das Bild dem, wie Ihr Netzwerk tatsächlich
   verbunden ist? Wenn Sie VLANs haben, sind sie so getrennt, wie Sie es erwarten? Wenn Sie IPv6 nutzen, sind Ihre
   IPv6-Geräte da und am richtigen Gerät angehängt?
5. **Warnungen (5 Min.).** Sehen Sie sich die ersten Warnungen an. Jede zeigt die Gründe hinter ihrer Bewertung. Waren sie
   sinnvoll oder Rauschen? (In den ersten 24 Stunden lernt DENIS, was normal ist, deshalb sind Warnungen von vornherein
   begrenzt.)

Prüfen Sie nach dem ersten Tag erneut auf neue Fehlalarme und notieren Sie, ob etwas fehlt, das DENIS hätte melden sollen
(zum Beispiel ein neues Gerät, das beitritt, oder ein Gerät, das plötzlich mit etwas Neuem spricht).

Längerfristig sind nützliche Signale: CPU- und Speicherverbrauch über mehrere Tage, ob die Erfassung in einem ausgelasteten
Netzwerk mithält und ob etwas abstürzt oder neu startet. Die Seite *Zustand* zeigt Warnungen an.

## 5. Wie Sie melden, was Sie finden

Eröffnen Sie ein Issue auf [GitHub Issues](https://github.com/stefanmesaros/denis/issues/new/choose) und wählen Sie die
passende Vorlage:

| Sie haben gefunden … | Vorlage |
|---|---|
| Einen Absturz, einen Fehler oder etwas, das nicht wie dokumentiert funktioniert | **Bug report** |
| Ein Gerät mit falschem Typ, Hersteller, Betriebssystem oder Namen | **Incorrect device fingerprint** |
| Eine Firewall-, Switch-, Cloud-, Verzeichnis- oder andere Integration, ob sie funktioniert oder nicht | **Integration testing feedback** |
| Etwas, das DENIS tun sollte und nicht tut | **Feature request** |
| Eine Sicherheitslücke | **Legen Sie kein Issue an.** Siehe [SECURITY.md](https://github.com/stefanmesaros/denis/blob/main/SECURITY.md) |

**Ein Fehlalarm** (eine Warnung, die nicht hätte ausgelöst werden sollen) ist ein Fehlerbericht: Nennen Sie die Art der
Warnung, das Gerät (nur der Typ reicht), was das Belegfeld aufgelistet hat und warum das Verhalten normal war.
**Eine fehlende Erkennung** ist ebenfalls ein Fehlerbericht: Sagen Sie, was im Netzwerk passiert ist und was DENIS Ihrer
Erwartung nach hätte sagen sollen.

### Nützliche Angaben zu Hardware und Hersteller

Bei einem falschen oder fehlenden Fingerprint hilft Folgendes am meisten (alles ist freiwillig, teilen Sie, was Sie können):

* Die echte Marke und das Modell des Geräts und, falls bekannt, seine Firmware-Version.
* Was DENIS zeigt: Typ, Hersteller, Betriebssystem und den Text *Warum diese Vermutung* von der Geräteseite.
* Die **ersten drei Bytes der MAC-Adresse** (zum Beispiel `3C:5A:B4`). Das kennzeichnet den Hersteller, ohne das Gerät zu
  identifizieren. Die vollständige Adresse müssen Sie nicht teilen.
* Wie das Gerät verbunden ist: WLAN, Ethernet, hinter einer Bridge oder einem Repeater, VLAN.
* Offene Ports oder Banner des Geräts, falls die Geräteseite sie zeigt.
* Bei einem ungewöhnlichen Protokoll: der Protokollname und eine kurze Beschreibung, was das Gerät tut.

### Was Sie vor dem Teilen von Protokollen und Screenshots entfernen

Bitte entfernen oder verwischen Sie Folgendes, bevor Sie etwas öffentlich posten. **Posten Sie niemals Zugangsdaten, und
hängen Sie keine ungeschwärzten Paketmitschnitte an.** Wird ein Mitschnitt gebraucht, fragen wir Sie privat und sagen
Ihnen, wie Sie ihn kürzen.

* Passwörter, API-Token und -Schlüssel, Lizenzschlüssel, SNMP-Communities, Sitzungscookies, den Inhalt von
  `secrets.key` und das einmalige Administratorpasswort (die Datei `first-admin-password`; DENIS vor 4.7.0 hat es ins
  Protokoll geschrieben)
* Öffentliche IP-Adressen (Ihre WAN-Adresse, VPN-Endpunkte, Server, mit denen Sie sich verbinden)
* Vollständige MAC-Adressen (die ersten drei Bytes sind in Ordnung)
* WLAN-Namen und -Passwörter, Hostnamen und Gerätenamen, die Sie, Ihren Haushalt oder Ihre Firma erkennen lassen,
  Benutzernamen und E-Mail-Adressen
* Seriennummern, Domainnamen interner Dienste und Kennungen von Cloud-Konten oder -Mandanten
* Alles in der Adresszeile des Browsers oder in der Kopfzeile der Konsole, das einen internen Namen zeigt

Private IP-Adressen (`192.168.x.x`, `10.x.x.x`, `172.16–31.x.x`) dürfen stehen bleiben.

Tipp: Ersetzen Sie Werte durch `<redacted>`, statt die Zeile zu löschen, damit die Struktur lesbar bleibt.

## Andere Möglichkeiten zu helfen

* Korrekturen an Übersetzungen: siehe [CONTRIBUTING.md](https://github.com/stefanmesaros/denis/blob/main/CONTRIBUTING.md).
* Sagen Sie uns, was Sie verwirrt hat. Reibung bei der ersten Installation ist ein gültiger Fehler.
* Treten Sie der [Discord-Community](https://discord.gg/QznSz2tCn) bei und erzählen Sie anderen Testern, was auf Ihrer Hardware funktioniert hat.

<!-- source-sha256: 1cece139c814d5524ed7a1472baa3743ac4f55c930652dc79ab7dfbc11d65d5d -->
