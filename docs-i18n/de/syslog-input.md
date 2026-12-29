# Syslog-Empfang

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/syslog-input.md).*

**Experimentell** (4.8.0, standardmäßig aus). DENIS kann die Protokollzeilen (Syslog) empfangen, die Ihre Switches, Firewalls und Linux-Hosts ohnehin senden, sie eine Weile aufbewahren, in einer Liste zeigen und eine Warnung auslösen, wenn ein Gerät eine Häufung
fehlgeschlagener Anmeldungen oder eine Konfigurationsänderung **meldet**. Noch wurde nichts auf echten Geräten verifiziert: Die eigenen Tests von DENIS senden Zeilen nur von
127.0.0.1.

Wie sicher jede Aussage auf dieser Seite ist:

* **dokumentiert**: Ein RFC oder ein Herstellerdokument sagt es (genannt);
* **verifiziert**: im Quellcode von DENIS gelesen oder durch die eigenen Tests von DENIS auf 127.0.0.1 geprüft; auf echten Geräten nur, wenn
  Datum, Gerät und Version genannt sind (noch keine);
* **beste Vermutung**: keines von beidem; es muss noch auf dem Prüfstand geprüft werden.

Diese Seite handelt von **eingehendem** Syslog. Die eigenen Ereignisse von DENIS an ein SIEM hinauszusenden ist die andere Richtung und wird unter
[Export & SIEM](export.md) beschrieben.

## Was es ist und was nicht

* **Eine Zeile wird gemeldet, nicht beobachtet.** Eine Syslog-Zeile ist, was ein Absender *sagt*. DENIS hat es nicht im Netzwerk gesehen. Eine Zeile
  legt also nie ein Gerät im Inventar an, ändert oder markiert keines, macht ein Gerät nie „gesehen“, erledigt nie einen Schritt des Einrichtungsassistenten, zählt nie für eine Lizenz und ist nie Auslöser oder Ziel einer Aktion (verifiziert).
* **Nur eine erkannte Zeile kann warnen.** DENIS liest eine kleine feste Menge von Zeilenformen (siehe *Erkannte Geräte* unten). Nur eine
  Zeile, die eine davon gelesen hat, bekommt eine Art (Anmeldung fehlgeschlagen, Anmeldung erfolgreich, Konfiguration geändert, Link up, Link down,
  Administratorrechte genutzt) und typisierte Felder. Alles andere wird als ungelesene Zeile gespeichert: Sie können sie auflisten, durchsuchen und exportieren,
  und sie wird nie beurteilt (verifiziert).
* **Zwei Regeln nutzen sie**, beide Experimentell: [`syslog_login_failures`](detection-rules.md#syslog_login_failures-per-syslog-gemeldete-anmeldefehler-braucht-den-syslog-empfang-experimentell)
  (mindestens 10 für ein Gerät gemeldete fehlgeschlagene Anmeldungen innerhalb von 5 Minuten) und
  [`syslog_config_change`](detection-rules.md#syslog_config_change-eine-per-syslog-gemeldete-konfigurationsänderung-braucht-den-syslog-empfang-experimentell)
  (gehalten, bis ein Administrator sie akzeptiert). Keine ist je Quelle einer automatischen Aktion: Regelreaktionen, automatische
  Durchsetzung und Autopilot lehnen sie mit dem Code `reported_evidence` ab. Eine Person kann weiterhin von Hand aus der Warnung heraus handeln
  (verifiziert).
* **Nie selbst eine Warnung:** eine ungelesene Zeile, das Syslog-Feld für den Schweregrad (ein Absender kann `emerg` schreiben), eine fehlgeschlagene Anmeldung,
  Link up und Link down (sie werden gespeichert und angezeigt; das Flattern gehört der Portzustandsüberwachung über SNMP), eine Zeile ohne Gerätezuordnung und ein
  Absender, der aufgehört hat zu senden (das ist eine Zustandswarnung) (verifiziert).
* **Die Uhr des Absenders wird nicht verwendet.** Die Zeit im Kopf der Zeile wird gespeichert und nie verwendet: RFC-3164-Zeiten haben kein Jahr und keine
  Zeitzone (dokumentiert), und die Uhren von Geräten laufen auseinander. Jedes Zeitfenster und jedes „wann“ ist die Zeit, zu der DENIS die Zeile empfangen hat (verifiziert).
* **Nur die Hauptinstallation.** Gehostete Mandanten haben keinen Empfänger, und ihre Konsole sagt das; ein Agent empfängt oder
  leitet in 4.8.0 kein Syslog weiter: Geräte am Standort eines Agenten senden an den Master (TLS ist über ein WAN die vernünftige Wahl) oder an ein Relay,
  das weiterleitet (verifiziert).
* **Nicht in 4.8.0:** DHCP-, VPN-, WLAN-Zuordnungs- und Firewall-Verkehrszeilen, Zeilen, die ein Administrator DENIS zu lesen beibringt,
  Sperrlisten für Client-Zertifikate, RELP und das Verbinden von Syslog-Link-Zeilen mit dem Portzustand.

## Einrichten

*Netzwerk → Protokollmeldungen → Einrichtung* (ein Administrator der gesamten Installation; vor 4.9.0 war das *Einstellungen → Integrationen → Syslog-Empfang*, und `#settings/syslog-input` führt immer noch dorthin). Der Reiter *Meldungen* derselben Seite führt die Zeilen für jede angemeldete Person auf: Sie sieht die Standorte, die sie lesen darf, und Benutzernamen nur, wenn sie Namen sehen darf (die Regel von *Netzwerk → Anmeldungen*). Alles gibt es auch in der
[API](api.md#syslog-empfang-über-tls-480-experimentell).

1. **Wählen Sie die Empfangsadresse.** Sie bleibt leer, bis Sie wählen; das Formular schlägt die eigene Adresse dieses Rechners vor. Das Empfangen auf
   jeder Adresse (`0.0.0.0` oder `::`) wird nur akzeptiert, wenn Sie *Auf allen Adressen lauschen* anhaken (verifiziert).
2. **Wählen Sie die Übertragungswege und ihre Ports.** UDP ist an, wenn Sie den Empfänger erstmals einschalten; TCP und TLS sind aus. Die Standardports sind **5514** (UDP), **5514** (TCP) und **6514** (TLS; 6514 ist der für Syslog über TLS registrierte Port, dokumentiert: RFC
   5425). Jeden können Sie ändern (1 bis 65535). TCP-Port und TLS-Port müssen verschieden sein (beide sind TCP). Ein Port, den ein
   Empfänger von DENIS selbst belegt (die Konsole, die Agentenverbindung, der RADIUS-Accounting-Empfänger auf UDP), wird mit Nennung
   des Empfängers abgelehnt. Ein Port unter 1024 wird mit einer Warnung akzeptiert: Der Dienst hat nicht das Recht, ihn zu öffnen, sodass das Öffnen
   abgelehnt wird, sofern Sie es nicht gewähren (in der Service-Unit verifiziert; DENIS fügt das Recht nicht hinzu).
3. **Führen Sie die Absender auf.** Nur aufgeführte Absender werden gelesen (siehe unten).
4. **Einschalten.** Das Einschalten verlangt erneut Ihr Passwort; ein Konto, das sich mit Single Sign-on oder nur mit seinem Passkey anmeldet, wird nach keinem Passwort gefragt und braucht stattdessen eine Anmeldung der letzten zehn Minuten. Das Ausschalten ist ein einziger Schritt ohne dies.

Die Seite Zustand zeigt dann für jeden Übertragungsweg, ob er lauscht. **Ein Weg, der seinen Port nicht öffnen kann, stoppt allein; die anderen
empfangen weiter**, und DENIS versucht es alle 5 Sekunden erneut (verifiziert).

### Absender

Ein Absendereintrag ist eine Adresse oder ein Netzwerk (mindestens /8 für IPv4, /32 für IPv6, nie /0; höchstens 64 Einträge), der Standort, zu dem er
gehört, ein Name und eine Art:

* **Das Gerät selbst** (`device`): Eine Zeile wird dem Gerät über die **Adresse des Absenders** zugeordnet (genau ein Gerät des Standorts
  hat diese Adresse jetzt). Der Hostname in der Zeile wird gespeichert und angezeigt, aber nie zum Zuordnen verwendet, weil der Absender ihn gewählt hat.
* **Ein Protokollserver, der weiterleitet** (`relay`): Die Adresse des Absenders ist das Relay; eine Zeile wird über den **Hostnamen in ihrem
  Kopf** zugeordnet, abgeglichen wie DENIS Namen anderswo abgleicht (ein vollständiger Name exakt oder ein Kurzname, der auf beiden Seiten eindeutig ist).

Der spezifischste Eintrag, der eine Adresse enthält, gewinnt, sodass Einträge verschachtelt sein dürfen; dasselbe Netzwerk zweimal wird abgelehnt. Eine Zeile von einer
nicht aufgeführten Adresse wird verworfen, **bevor auch nur ein Oktett davon ausgewertet wird** und bevor ein TLS-Handshake beginnt; DENIS zählt sie und
zeigt die letzten acht solchen Adressen auf der Seite Zustand (verifiziert). Ein Eintrag kann als **Nur TLS** markiert werden: Seine UDP- und einfachen TCP-Zeilen werden
verworfen und gezählt.

Eine Zeile, die zu keinem Gerät oder zu mehreren passt, wird ohne Gerät gespeichert und gezählt; die Seite Zustand sagt, wenn mehr als die Hälfte der
Zeilen eines Absenders zu keinem passt. Ein Gerät, das Mitglied eines anderen ist, wird durch sein primäres ersetzt. Die Zuordnung sagt, welches Gerät die
Adresse **beim Eintreffen der Zeile** hatte; sie wird später nie geändert (verifiziert). Ein gefälschtes Datagramm aus einem aufgeführten Netzwerk kann
jedem Gerät dieses Netzwerks zugeordnet werden: Deshalb handelt hier nichts aufgrund einer Zeile.

## Die drei Ports und die Umleitung von 514

Viele Geräte können nur an Port 514 senden. Port 514 liegt unter 1024, deshalb öffnet DENIS ihn nicht. Leiten Sie ihn auf dem DENIS-Rechner auf
den Port um, auf dem DENIS lauscht. **Die Umleitung ändert nur den Zielport; die Adresse des Absenders bleibt**, sodass die Absenderliste
und die Zuordnung weiter funktionieren (dokumentiert: `redirect` bei nftables und iptables ist Ziel-NAT; beste Vermutung, dass es auf
Ihrer Distribution stimmt, mit `logger` unten prüfen).

```
# nftables (UDP 514 to 5514; repeat with tcp for TCP)
nft add table ip denis_syslog
nft 'add chain ip denis_syslog pre { type nat hook prerouting priority dstnat; }'
nft add rule ip denis_syslog pre udp dport 514 redirect to :5514

# iptables
iptables -t nat -A PREROUTING -p udp --dport 514 -j REDIRECT --to-ports 5514
```

Machen Sie die Regel so dauerhaft, wie Ihre Distribution es tut. Die Alternative ist ein Relay: ein Linux-Host mit rsyslog, der
auf 514 empfängt und an DENIS weiterleitet.

Zum Testen von einem beliebigen Linux-Host (dokumentiert: util-linux `logger`; `-T` ist TCP):

```
logger -n <address of DENIS> -P 5514 -d "denis test"
logger -n <address of DENIS> -P 5514 -T "denis test"
```

Die Zeile erscheint sofort unter *Syslog-Zeilen*, wenn der Absender aufgeführt ist. *Testzeilen und Absendereinstellungen zum Kopieren* in der Konsole zeigt
dasselbe mit ausgefüllter Adresse und Ports.

## Wie Zeilen gelesen werden

* **Rahmung** (dokumentiert: RFC 5426, RFC 6587, RFC 5425): Über UDP ist ein Datagramm eine Nachricht. Über TCP ist ein Frame *oktettgezählt* (`LEN SP MESSAGE`), wenn das erste Oktett eine Ziffer ist, und sonst durch Zeilenumbruch beendet (auch ein NUL beendet einen). **Über TLS wird nur
  Oktettzählung akzeptiert** (RFC 5425): Ein TLS-Frame, der anders beginnt, schließt die Verbindung. Stellen Sie beim
  Absender Oktettzählung ein (rsyslog: `TCP_Framing="octet-counted"`).
* **Formate:** RFC 5424 und RFC 3164, wie Absender sie schreiben. DENIS speichert die Kopffelder (Facility, Severity, Hostname, App-Name, Prozess-ID, Meldungs-ID), auf die Längen von RFC 5424 gekürzt, und für eine erkannte Zeile die typisierten Felder.
* **Schranken** (verifiziert, `src/syslog_in/limits.rs`): Höchstens 8.192 Oktette einer Nachricht werden gelesen und
  höchstens 1.024 Zeichen gespeichert (eine längere Zeile wird als gekürzt markiert); ein TCP-Frame, der mehr als
  65.536 Oktette ankündigt, schließt die Verbindung; höchstens 64 TCP-Verbindungen und 64 TLS-Verbindungen, 8 je
  Adresse und je Absendereintrag höchstens die Hälfte davon, wenn mehrere aufgeführt sind; 10 Minuten Leerlauf
  schließen eine TCP- oder TLS-Verbindung (30 Sekunden bei einer, die noch nichts gesendet hat, solange mindestens die
  Hälfte der Verbindungen ihres Eintrags offen ist); ein Absendereintrag darf 1.000 Zeilen pro Sekunde senden (eine
  Spitze von 4.000) und der gesamte Empfänger 5.000 (20.000). **Über dem Budget werden UDP-Zeilen verworfen und
  gezählt; TCP und TLS werden gebremst** (der eigene Puffer des Absenders hält die Zeilen), wählen Sie für eine
  ausgelastete Firewall also TCP oder TLS.

## Erkannte Geräte

Siebzehn Deklarationen lesen diese Zeilenformen. Jede sagt, wie sicher ihr Autor ist, getrennt für den **Meldungsnamen** (den
Bezeichner `%FACILITY-SEVERITY-MNEMONIC` oder den Feldnamen) und für den **Text** darum. **Nichts ist verifiziert**: Noch wurde keine Zeile
von echten Geräten abgelesen.

| Gerät | Zeilenform | Art | Name | Text |
|---|---|---|---|---|
| Cisco IOS, IOS XE | `%LINK-3-UPDOWN: Interface X, changed state to up/down` | Link up, Link down | dokumentiert (Cisco-Leitfäden zu Systemmeldungen) | beste Vermutung |
| Cisco IOS, IOS XE | `%LINEPROTO-5-UPDOWN: Line protocol on Interface X, changed state to ...` | Link up, Link down | dokumentiert | beste Vermutung |
| Cisco IOS, IOS XE | `%SYS-5-CONFIG_I: Configured from ... by ...` | Konfiguration geändert | dokumentiert | beste Vermutung |
| Cisco IOS, IOS XE | `%PARSER-5-CFGLOG_LOGGEDCMD: User:... logged command:...` (der Befehl wird nie gespeichert) | Konfiguration geändert | dokumentiert | beste Vermutung |
| Cisco IOS, IOS XE | `%SEC_LOGIN-4-LOGIN_FAILED: ... [user: ...] [Source: ...]` | Anmeldung fehlgeschlagen | dokumentiert | beste Vermutung |
| Cisco IOS, IOS XE | `%SEC_LOGIN-5-LOGIN_SUCCESS: ... [user: ...] [Source: ...]` | Anmeldung erfolgreich | dokumentiert | beste Vermutung |
| MikroTik RouterOS | `login failure for user X from A via V` | Anmeldung fehlgeschlagen | beste Vermutung | beste Vermutung |
| MikroTik RouterOS | `user X logged in from A via V` | Anmeldung erfolgreich | beste Vermutung | beste Vermutung |
| MikroTik RouterOS | `<interface> link up` und `link down` | Link up, Link down | beste Vermutung | beste Vermutung |
| MikroTik RouterOS | `... changed by X`, `added by X`, `removed by X` | Konfiguration geändert | beste Vermutung | beste Vermutung |
| FortiGate | key=value, `type="event" subtype="system" action="login" status="failed"` oder `"success"` | Anmeldung fehlgeschlagen, Anmeldung erfolgreich | dokumentiert (Fortinet-Protokollreferenz) | beste Vermutung |
| FortiGate | key=value, `type="event" subtype="system" action="add"/"edit"/"delete"` mit `cfgpath` (`cfgattr`, was gesetzt wurde, wird nie gespeichert) | Konfiguration geändert | dokumentiert | beste Vermutung |
| Linux (OpenSSH) | `Failed password for [invalid user] X from A port P` | Anmeldung fehlgeschlagen | dokumentiert (OpenSSH-Quellcode) | beste Vermutung |
| Linux (OpenSSH) | `Invalid user X from A` | Anmeldung fehlgeschlagen | dokumentiert | beste Vermutung |
| Linux (OpenSSH) | `Accepted <method> for X from A` | Anmeldung erfolgreich | dokumentiert | beste Vermutung |
| Linux (sudo) | `pam_unix(sudo:auth): authentication failure; ... ruser=...` | Anmeldung fehlgeschlagen | dokumentiert (Ausgabe von PAM und sudo) | beste Vermutung |
| Linux (sudo) | `X : TTY=... ; PWD=... ; USER=... ; COMMAND=...` (der Befehl wird nie gespeichert) | Administratorrechte genutzt | dokumentiert | beste Vermutung |

Wissenswert:

* Cisco-Zeilen `SEC_LOGIN` erscheinen nur, wenn das Gerät angewiesen wird, sie zu protokollieren (`login on-failure log`, `login on-success log`;
  dokumentiert). Ein Stack-Mitglied oder manche IOS-Versionen schreiben einen anderen Schweregrad oder eine Switch-Nummer in den Namen
  (`%LINK-SW1-3-UPDOWN`): Eine solche Zeile wird **nicht gelesen** und als ungelesene Zeile gespeichert (verifiziert).
* Ein Benutzername in einer fehlgeschlagenen Cisco-Anmeldung wird nur behalten, wenn er wie ein Benutzername aussieht (Buchstaben, Ziffern und `._@-$`, höchstens 64);
  Cisco schreibt, was in das Namensfeld getippt wurde, es kann also ein Passwort sein. Alles andere wird als `[unknown user]` gespeichert. Dasselbe
  gilt für den Benutzer einer Zeile `invalid user` in `sshd` (verifiziert).
* Die Formulierungen von FortiGate und MikroTik unterscheiden sich zwischen Versionen. Solange keine Zeile Ihres Geräts gelesen wurde, behandeln Sie eine
  stille Regel als „nichts passte“, nicht als „nichts passierte“.
* Ein App-Name `sshd-session` (OpenSSH 9.8 und später) wird wie `sshd` gelesen (in den Tests verifiziert).
* Ein `sshd`-Satz zählt nur am Anfang der Meldung: Ein Benutzername, den ein Fremder eingetippt hat, kann nicht sagen,
  dass sich jemand angemeldet hat (4.10.1, in den Tests verifiziert).

## TLS und Zertifikate

TLS wird separat eingeschaltet (standardmäßig aus). Es ist Syslog über TLS nach **RFC 5425**: nur TLS 1.3 und 1.2, nur oktettgezählte Rahmung,
keine Sitzungswiederaufnahme (dokumentiert). Der Absender wird weiterhin zuerst nach seiner Adresse beurteilt, bevor ein Handshake beginnt.

* **Welches Zertifikat DENIS vorzeigt.** *Das Zertifikat der Konsole* (der Standard): das, das die Konsole ausliefert (die eigene
  lokale CA von DENIS und ein Zertifikat für die Namen und Adressen dieses Rechners, oder das Zertifikat, das Sie für die Konsole hochgeladen haben, oder die
  mit `--tls-cert` und `--tls-key` angegebenen Dateien). Es erneuert sich selbst, und DENIS liest es jede Stunde erneut. Wird die Konsole
  mit `--no-tls` gestartet, gibt es keines, und TLS braucht dann *Mein eigenes Zertifikat*. *Mein eigenes Zertifikat*: Sie laden die Kette
  (Serverzertifikat zuerst) und ihren Schlüssel hoch, beides PEM, den Schlüssel ohne Kennphrase. DENIS prüft, dass der Schlüssel passt, dass
  das Zertifikat jetzt gültig ist, dass es kein CA-Zertifikat ist und dass der Schlüssel RSA mit mindestens 2048 Bit oder EC P-256,
  P-384 oder Ed25519 ist. **Der Schlüssel wird versiegelt gespeichert und ist in keinem Backup**: Nach einer Wiederherstellung bleibt TLS aus, die Seite Zustand sagt das, und Sie
  laden Zertifikat und Schlüssel erneut hoch (verifiziert). Das Zertifikatsfeld nimmt nur Zertifikate an: Eine Datei mit Kette und
  Schlüssel zusammen wird abgelehnt (`key_in_certificate`); fügen Sie den Schlüssel in das Schlüsselfeld ein. Vom Zertifikatstext werden nur seine
  `CERTIFICATE`-Blöcke gespeichert (durch Tests verifiziert).
* **Wie ein Absender ihm vertraut.** Geben Sie dem Absender die CA von DENIS (die Seite *Zertifikate* der Konsole bietet sie zum Herunterladen an) oder, bei
  Ihrem eigenen Zertifikat, Ihre Firmen-CA. Ein Absender, der einen Fingerabdruck fixiert, kann den SHA-256-Fingerabdruck des Zertifikats von der
  Karte kopieren.
* **Client-Zertifikate (optional).** *Nicht verlangt* ist der Standard: TLS bietet dann Vertraulichkeit und beweist
  DENIS gegenüber dem Absender, und der Absender wird weiterhin nach seiner Adresse beurteilt. *Erforderlich*: Der
  Absender muss ein Zertifikat vorzeigen, das zu einer der von Ihnen eingefügten CA-Zertifikate (höchstens 8) führt
  **oder** dessen SHA-256-Fingerabdruck Sie auflisten (höchstens 64). Erforderlich mit beiden Listen leer wird
  abgelehnt. Ein abgelaufenes Zertifikat wird abgelehnt; eine aufgeführte CA, die seither abgelaufen ist, bleibt in
  der Liste, ohne eine andere Änderung aufzuhalten (seit 4.10.1). Eine Zeile, die über TLS von einem Absender kam, der
  ein Zertifikat nachgewiesen hat, wird als „über TLS, der Absender hat sein Zertifikat nachgewiesen“ angezeigt. **Sie
  ist trotzdem eine gemeldete Zeile**: Ein echter Absender kann sich irren oder übernommen sein.
* **Keine Sperrliste.** Um einem Zertifikat nicht mehr zu vertrauen, entfernen Sie seine CA oder seinen Fingerabdruck. Das Speichern der CA-Liste *ersetzt* sie, und
  DENIS zeigt die CA-Texte nicht zurück, fügen Sie also jede CA, die Sie noch wollen, erneut ein.
* **Schranken.** Höchstens 16 Handshakes gleichzeitig, je Absendereintrag höchstens die Hälfte davon, wenn mehrere
  aufgeführt sind, 10 Sekunden für einen Handshake. Fehlgeschlagene Handshakes werden nach Grund gezählt (kein Client-Zertifikat, unbekannte CA, Fingerabdruck nicht aufgeführt, abgelaufen, Protokoll, Zeitüberschreitung, Grenze), und
  die Seite Zustand warnt ab 10 in einer Stunde.
* **Der rsyslog-Block eines Absenders** steht in der Konsole (*Testzeilen und Absendereinstellungen zum Kopieren*). Er ist für `omfwd` von rsyslog
  mit dem Stream-Treiber `gtls` dokumentiert und wurde **nicht** mit einem echten rsyslog gegen diesen Empfänger ausprobiert.

## Datenschutz und Schwärzung

* **Vor dem Speichern werden Geheimnisse maskiert.** Eine von einem Erkenner gelesene Zeile behält ihre wörtlichen Teile und ihre geprüften Felder; alles
  andere und jede ungelesene Zeile geht durch den Schwärzer: Werte nach Wörtern wie `password`, `secret`, `key`, `community`,
  `psk`, `pre-shared-key`, `passphrase`, `key-string` und `enable`, `Authorization`-Werte, `key=`-Formen, bekannte Schlüsselpräfixe und lange tokenartige Folgen werden zu `[redacted]`. Ein Steuerzeichen zwischen einem Wort und seinem Wert (ein als `\x0a`
  gespeicherter Zeilenumbruch oder `#011` von rsyslog für einen Tabulator) trennt sie wie ein Leerzeichen. Die Schwärzung läuft über etwas mehr als die gespeicherten
  1.024 Zeichen, und der Schnitt kommt danach, sodass ein Token über das Ende ganz geschwärzt wird. Übermäßiges Schwärzen wird in Kauf genommen
  (durch Tests verifiziert; die genauen Wörter stehen im Quellcode).
* **Nie gespeichert:** der Befehl jeder Zeile, gelesen oder nicht: Alles nach `COMMAND=` (sudo) oder `logged command:`
  (Cisco) wird zu `[not stored]`; ein `cfgattr`-Wert von FortiGate; der Benutzer eines ungültigen Benutzers (von sshd
  und seit 4.10.1 eine FortiGate-Anmeldung mit `reason="name_invalid"`) (durch Tests verifiziert).
* **Steuer- und Richtungszeichen** werden als sichtbare Escapes gespeichert (`\x1b`, `\u202e`), und die Konsole
  zeichnet jede Zeile als Text, nie als HTML. Ein umgekehrter Schrägstrich, den der Absender vor etwas geschrieben
  hat, das sich wie ein solches Escape lesen würde, wird verdoppelt (4.10.1), damit sich beide unterscheiden lassen;
  jeder andere bleibt, wie er gesendet wurde. Der Text einer Zeile wird **nie in das eigene Protokoll von DENIS**
  geschrieben, in eine Audit-Zeile, eine Fehlerantwort oder ein Diagnosepaket (verifiziert). Rohtext von Zeilen geht
  nie in einen KI-Prompt.
* **Benutzernamen.** Wer einen Benutzernamen sehen darf, ist die Einstellung des RADIUS-Accounting (*wer Benutzernamen sieht*, standardmäßig ein Bearbeiter). Ein
  API-Token und der entfernte Techniker des MSP tun es nie. Für sie zeigen Konsole und API den Benutzer als **verborgen**
  (`identity_hidden: true`), der Name wird im Text durch `[hidden]` ersetzt, und eine Textsuche trifft keinen Namen (verifiziert).
  Ihre Suche liest eine Kopie des Textes jeder Zeile, die DENIS mit schon ersetztem Namen speichert (4.8.0, Schema V81), nie
  den Text mit dem Namen, sodass ein geratener Name nichts findet und eine Ergebnisseite nie durch einen Namen verkürzt wird. Was dies
  verbirgt und was nicht:
  * **Verborgen:** der Benutzername, den ein Erkenner aus der Zeile gelesen hat (das Feld `user`), überall, wo er im
    Text dieser Zeile als ganzes Wort vorkommt, unabhängig von Groß- und Kleinschreibung (seit 4.10.1; eine vorher
    gespeicherte Zeile wird so durchsucht, wie sie gespeichert wurde). Die Suche nach `[hidden]` findet solche Zeilen.
  * **Nicht verborgen:** ein Name in einer Zeile, die kein Erkenner gelesen hat, ein Name in einer erkannten Zeile, der nicht ihr Feld `user` ist (zum
    Beispiel ein zweites Konto, das in der Meldung genannt ist, oder ein Hostname, der den Namen einer Person enthält), sowie die Felder Absender, Host
    und Programm. Das ist Text wie jeder andere und wird so durchsucht und angezeigt, wie er ist.
  * **Vor V81 gespeicherte Zeilen** haben die Kopie noch nicht. Der stündliche Aufbewahrungsdurchlauf fügt sie in Stapeln hinzu (bis zu 200.000 Zeilen
    pro Stunde), neueste zuerst. Solange eine Zeile sie nicht hat, findet eine Suche von jemandem, der Namen nicht sehen darf, diese Zeile nur, wenn DENIS
    keine typisierten Felder aus ihr gelesen hat; eine Zeile mit typisierten Feldern wird aus seiner Suche ausgelassen, nicht mit ihrem Namen gezeigt.
  Eine fehlgeschlagene Anmeldung behält den getippten Namen, und das ist manchmal ein in das Namensfeld getipptes Passwort.
* **Warnungstext** enthält nur geprüfte Felder (Schnittstelle, wie, entfernte Adresse), nie rohen Syslog-Text und **nie einen Benutzernamen**: Eine Warnung erreicht API-Tokens, den MSP-Techniker, Benachrichtigungen, den SIEM-Export, KI-Prompts und MCP. Die Warnung sagt
  „a named user“ und zählt die Namen (`user_count`); öffnen Sie die Zeilen dahinter (`message_ids`), um zu sehen, wer, nach der obigen
  Regel (durch Tests verifiziert).

## Zeilen aufbewahren und kürzen

* **Wie lange, wie viele.** Zeilen werden standardmäßig **7 Tage** und höchstens **500.000** Zeilen aufbewahrt. Beides
  können Sie einstellen: 1 bis 90 Tage, 10.000 bis 5.000.000 Zeilen. Die ältesten Zeilen gehen zuerst, wenn der
  Zeitraum überschritten wird. Über der Zeilenobergrenze gehen zuerst die ältesten Zeilen des Absendereintrags, der
  mehr als seinen Anteil hält (4.10.1; sein Anteil: die Obergrenze geteilt durch die Einträge, die Zeilen haben,
  mindestens 10.000), dann die ältesten von allen: Ein Absender, der flutet oder dessen UDP-Adresse gefälscht wird,
  verdrängt seine eigenen Zeilen und nicht die der anderen. Die Zeilenobergrenze wird eingehalten, während Zeilen
  ankommen: Liegt die Tabelle mehr als 10.000 Zeilen über der Grenze, löscht der Empfänger Zeilen in dieser
  Reihenfolge in Stapeln von 10.000 (je eine Transaktion) direkt nach dem Speichern, sodass selbst das Höchste, was
  der Empfänger annimmt (5.000 Zeilen pro Sekunde), die Tabelle innerhalb der Grenze plus etwa 10.000 Zeilen hält. Der
  stündliche Aufbewahrungsdurchlauf entfernt den Rest jenseits der Grenze und des Zeitraums bis zum Ende, höchstens 10
  Minuten je Durchlauf (durch Tests verifiziert).
* **Nie eine volle Platte.** Solange die Platte der Datenbank weniger als 1 GiB frei hat (eine absolute Grenze; die Platten-Warnung der Seite Zustand kommt früher, auch bei
  unter 10 % frei, sodass eine große Platte mit 10 % Rest weiter speichert), speichert der Empfänger keine neuen Zeilen: Sie werden verworfen und als *konnte nicht gespeichert werden* gezählt
  (`syslog_in_store_failing` unter Zustand, neben der Platten-Warnung), und er speichert wieder, sobald Platz da ist (alle 10
  Sekunden geprüft). Bei PostgreSQL lässt sich die Platte des Servers von DENIS aus nicht feststellen, sodass dort nur die Zeilenobergrenze die Tabelle hält.
* **Wie groß.** Etwa 700 Byte je Zeile ist die **beste Vermutung**, die DENIS verwendet, solange die Tabelle leer ist. Danach misst es den
  gespeicherten Text der 1.000 neuesten Zeilen und addiert feste 250 Byte für die anderen Spalten und die vier Indizes (beste Vermutung; noch nicht
  auf einer großen Tabelle gemessen). Die Karte zeigt die Schätzung an der Obergrenze gegenüber dem freien Speicher der Platte der Datenbank und
  warnt, wenn sie mehr als **20 %** davon ist (eine Warnung, keine Ablehnung). Bei PostgreSQL lässt sich die Platte des Servers von
  DENIS aus nicht feststellen, deshalb sagt die Karte das.
* **Das Senken eines der Werte löscht Zeilen.** Vor dem Speichern sagt die Konsole, wie viele (*„123.456 Syslog-Zeilen werden gelöscht. Das lässt sich nicht rückgängig machen.“*), und Sie bestätigen und geben Ihr Passwort erneut ein. Dann löscht DENIS in Stapeln von 10.000, je eine Transaktion, sodass ein großes Kürzen die Datenbank nie lange hält; eine Audit-Zeile hält Grund, Anzahl (seit 4.10.1 auch nach einem Neustart mittendrin) und Person fest. Das Anheben eines Werts braucht keine Bestätigung, und während DENIS noch löscht, hält es beim angehobenen Wert an (seit 4.10.1): Was noch nicht gelöscht ist, bleibt.
* **Backups und Wiederherstellung.** Die Zeilen sind in der Datenbank und damit in einem Backup; der versiegelte Schlüssel Ihres eigenen Zertifikats nicht (siehe
  oben). Die Tabelle wird durch Schema V80 angelegt; das Zurückgehen ist unter [Betrieb › V80 zurückrollen](operations.md#v80-zurückrollen) beschrieben.

## Zustand

Die Seite Zustand hat eine Zeile *Syslog-Empfang* (Überwachung) mit dem Zustand jedes Übertragungswegs, den Zahlen der letzten Stunde und jeder Warnung;
die Warnungen stehen auch unter Probleme. Jede sagt, was verloren ging und wo man es ändert.

| Code | Wann | Was es bedeutet |
|---|---|---|
| `syslog_in_port_busy` | ein Übertragungsweg kann seinen Port nicht öffnen, ein anderes Programm nutzt ihn | über dieses Protokoll wird nichts empfangen; die anderen empfangen weiter. Wählen Sie einen anderen Port oder stoppen Sie das andere Programm |
| `syslog_in_port_denied` | das System verweigert den Port (unter 1024 ohne das Recht) | wählen Sie 1024 oder höher, oder leiten Sie 514 um (oben) |
| `syslog_in_listen_failed` | ein anderer Grund | der Grund steht im Text |
| `syslog_in_unknown_sender` | mindestens 10 Zeilen oder Verbindungen von nicht aufgeführten Adressen in der letzten Stunde | ungelesen verworfen; führen Sie das Gerät auf oder stoppen Sie sein Senden (ein Hinweis) |
| `syslog_in_rate_limited` | UDP-Zeilen über dem Budget eines Absenders | verloren; senden Sie über TCP oder senden Sie weniger |
| `syslog_in_queue_full` | die Warteschlange zur Datenbank war voll | verloren; die Datenbank ist womöglich zu langsam |
| `syslog_in_store_failing` | Zeilen konnten nicht gespeichert werden, oder ein Anhalten hat nicht auf sie gewartet | verloren; sehen Sie sich die Datenbankwarnungen an |
| `syslog_in_sender_silent` | ein Eintrag, der in den letzten 7 Tagen gesendet hat, hat 24 Stunden nichts gesendet | prüfen Sie das Gerät (ein Hinweis) |
| `syslog_in_unbound` | mehr als die Hälfte der Zeilen eines Absenders passt zu keinem Gerät | ohne Gerät gespeichert, kann nicht warnen; prüfen Sie Standort und Art des Eintrags (ein Hinweis) |
| `syslog_in_near_cap` | 90 % der Zeilenobergrenze | heben Sie die Grenze an oder verkürzen Sie den Verlauf (ein Hinweis) |
| `syslog_in_disk` | die Schätzung an der Obergrenze liegt über 20 % des freien Speicherplatzes | senken Sie die Grenze oder schaffen Sie Platz (ein Hinweis) |
| `syslog_in_conn_limit` | Verbindungen wurden abgelehnt, weil zu viele offen waren | suchen Sie nach einem Absender, der Verbindungen öffnet und nicht schließt |
| `syslog_in_tls_handshakes` | mindestens 10 fehlgeschlagene Handshakes in der letzten Stunde | nach Grund; siehe TLS oben |
| `syslog_in_tls_cert_expiring` | Ihr eigenes Zertifikat endet innerhalb von 30 Tagen | laden Sie ein neues hoch (das der Konsole erneuert sich selbst); ein abgelaufenes stoppt den TLS-Weg, auch im Betrieb (sein Zustand wird *kann nicht empfangen*, `certificate_expired`, bis ein Speichern es ersetzt) |
| `syslog_in_tls_no_key` | der versiegelte Schlüssel fehlt (nach einer Wiederherstellung) | TLS startet nicht; laden Sie Zertifikat und Schlüssel erneut hoch |
| `syslog_in_tls_client_ca_expiring` | eine Client-CA endet innerhalb von 30 Tagen | ersetzen Sie sie |

`/metrics` fügt die Zähler `denis_syslog_in_received_total`, `denis_syslog_in_dropped_total{reason}`,
`denis_syslog_in_stored_total`, `denis_syslog_in_recognised_total`, `denis_syslog_in_queue_depth`,
`denis_syslog_in_connections{transport}`, `denis_syslog_in_tls_handshakes_total{result}`, `denis_syslog_in_listening{transport}`
und `denis_syslog_in_rows` hinzu, solange der Eingang in Gebrauch ist. Nichts wird gesendet, solange er aus ist und kein Absender aufgeführt ist.

## Fehlersuche

* **Nichts kommt an.** Zustand: Sagt jeder Übertragungsweg *empfängt*? Ist der Absender mit der Adresse aufgeführt, von der die Zeile wirklich
  kommt (hinter NAT ist es die Adresse des NAT)? Ist eine Firewall dazwischen? Probieren Sie `logger` aus dem Netzwerk des Absenders. Die Angabe
  *Adressen, die gesendet haben, aber nicht aufgeführt sind* auf der Karte nennt eine Adresse, die es versucht hat.
* **Zeilen kommen an, aber nichts warnt.** Eine ungelesene Zeile warnt nie. Sehen Sie sich die Liste mit *Nur Zeilen, die ein Erkenner gelesen hat* an; wenn die
  Zeile dort als ungelesen ist, gehört die Formulierung Ihrer Version nicht zu denen, die DENIS liest (siehe *Erkannte Geräte*). Eine Zeile ohne
  Gerätezuordnung kann ebenfalls nicht warnen: Prüfen Sie Standort und Art des Eintrags.
* **Alles ist „keinem Gerät zugeordnet“.** Bei selbst sendenden Geräten muss die Adresse die sein, die DENIS für das Gerät kennt;
  bei einem Relay muss der Hostname in der Zeile zum Namen des Geräts passen.
* **Eine Regel hat ausgelöst, aber der Benutzer wird als verborgen angezeigt.** Die Warnung nennt den Benutzer nie; öffnen Sie ihre Zeilen. Zeigen sie den Benutzer als
  verborgen, liegt Ihre Rolle unter der Einstellung für Benutzernamen, oder Sie haben ein API-Token verwendet.
* **Ein Speichern wird abgelehnt.** Jede Ablehnung trägt einen stabilen `code` (die Liste steht in der [API](api.md#syslog-empfang-über-tls-480-experimentell)): zum
  Beispiel `syslog_in_port_used_by_denis` (mit dem Empfänger), `syslog_in_loop` (die Empfangsadresse und der Port sind das Ziel
  Ihres eigenen SIEM-Exports), `syslog_in_trim_not_confirmed` (mit der Anzahl), `syslog_in_tls_no_certificate`,
  `syslog_in_tls_no_key`, `syslog_in_tls_bad_certificate` (mit einem Grund wie `key_mismatch` oder `expired`).
* **TLS-Absender können sich nicht verbinden.** Prüfen Sie die Zahlen fehlgeschlagener Handshakes nach Grund auf der Karte und unter Zustand: *kein Client-Zertifikat* und
  *unbekannte CA* bedeuten, dass das Zertifikat oder das Vertrauen des Absenders falsch ist; *Protokoll* bedeutet oft, dass der Absender einfaches TCP an den TLS-Port spricht oder Rahmung durch Zeilenumbruch sendet.
* **Nach einer Wiederherstellung ist TLS aus.** Der versiegelte Schlüssel war nicht im Backup; laden Sie Zertifikat und Schlüssel erneut hoch.

## Grenzen

* Experimentell: standardmäßig ausgeschaltet, und eine Zeile ist eine Aussage, keine Beobachtung.
* UDP hat keine Anmeldung (dokumentiert: RFC 5426, RFC 3164). Wer von einem aufgeführten Netzwerk senden kann, kann jede Zeile schreiben; führen Sie nur
  die Adressen auf, die senden, nutzen Sie TCP oder TLS, wo das Gerät es kann, und lesen Sie [Sicherheit](security.md#der-syslog-empfang-experimentell).
* Ein Empfänger für die Installation, auf dem führenden Knoten eines Paars (beste Vermutung, dass das genügt; auf einem Paar nicht ausprobiert).
* Höchstens 64 Absender, 8 Client-CA-Zertifikate und 64 Client-Fingerabdrücke.
* Zeilen werden höchstens 90 Tage und 5.000.000 Zeilen aufbewahrt.
* Die Liste zeigt höchstens 500 Zeilen je Seite und ein CSV-Export höchstens 50.000 Zeilen (10.000 mit einem API-Token), 500 auf einmal geschrieben; die Textsuche blickt höchstens 7 Tage zurück.

<!-- source-sha256: d9c1e8e105885eb8971eaafac6f0b03bd458f639af633dc77f0cdb8352fef218 -->
