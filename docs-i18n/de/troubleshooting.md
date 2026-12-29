# Fehlerbehebung

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/troubleshooting.md).*

**„cannot open en0 for capture … Permission denied“**
Der Paketmitschnitt braucht Rechte. Linux: `sudo setcap cap_net_raw,cap_net_admin=eip ./denis` (oder als root bzw.
über die systemd-Unit ausführen). macOS: ChmodBPF von Wireshark installieren oder mit `sudo` ausführen.

**„binding web UI on 127.0.0.1:8080 … Address already in use“**
Ein anderes DENIS (oder ein anderes Programm) hält den Port; besonders Port 8080 ist beliebt. Dabei wird nichts übernommen und
nichts ins Netzwerk gesendet. Starten Sie DENIS auf einem freien Port: `--listen 127.0.0.1:9000` (oder `0.0.0.0:9443`,
um es aus dem Netzwerk zu erreichen). `ss -ltnp` (Linux) oder `lsof -nP -iTCP -sTCP:LISTEN` (macOS) zeigt, wer einen Port hält.
Beim systemd-Dienst setzen Sie `DENIS_LISTEN` in `/etc/denis/env` und starten ihn neu ([Bereitstellung](deployment.md#installation-auf-einem-linux-server-ein-dauerhafter-dienst)).

**Es erscheinen keine Geräte**
Prüfen Sie `denis interfaces` und übergeben Sie `--iface`. Im WLAN isolieren manche Access Points die Clients (kein Broadcast zwischen
ihnen). Die passive Erkennung findet nur Geräte, die sich selbst ankündigen; ohne `--passive-only` findet ein ARP-Durchlauf
den Rest innerhalb von Sekunden. Virtuelle/VPN-Schnittstellen (`utun`, `docker0`) werden standardmäßig nicht überwacht.

**Ich habe das Administratorpasswort vergessen**
Auf dem Server: `denis user reset admin`. Es gibt ein neues Einmalpasswort aus.

**Die Oberfläche zeigt immer wieder die Anmeldeseite**
Die Sitzung ist abgelaufen (12 h inaktiv / 7 Tage), Sie wurden durch eine Passwortänderung an anderer Stelle abgemeldet, oder das Cookie ist
als `Secure` markiert, aber Sie sind auf einfachem HTTP (`--secure-cookies` erfordert davor HTTPS). Nach dem Upgrade auf 4.10.0
endet jede Konsolensitzung einmal: Hinter TLS hat das Sitzungscookie einen neuen Namen (`__Host-denis_session`); melden Sie sich erneut an.
Dasselbe gilt für die Operator-Anmeldung eines MSP-Technikers (`__Host-denis_operator`).

**403 „unexpected Host header“** (`code: unexpected_host`)
DENIS beantwortet nur Anfragen, deren `Host` `localhost`, `127.0.0.1` oder `[::1]` ist, wenn es an Loopback gebunden ist (Schutz
gegen DNS-Rebinding). Hinter einem Reverse Proxy geben Sie den ursprünglichen `Host` weiter (`proxy_set_header Host $host;`).

**„No traffic baseline yet“ / die Verkehrsdiagramme der Übersicht und der Reiter OT sind leer**
Die Verkehrsanalyse braucht `--flows` (oder `--profile ot`) und Verkehr, der den Collector erreicht. Siehe
[Konzepte › Sichtbarkeit](concepts.md#sichtbarkeit-was-von-wo-aus-gesehen-werden-kann).

**Zu viele Warnungen**
Normal in den ersten Tagen in einem belebten Netzwerk. Verwenden Sie `--rule-weight new_destination=0.5`, erhöhen Sie `--min-score`,
bevorzugen Sie die Regeln bei ruhigen Geräten und bestätigen Sie, was Sie bearbeitet haben. In den ersten 24 Stunden werden neue
Dinge gelernt, nicht gemeldet.

**Ein Gerät hat den falschen Typ oder das falsche Betriebssystem**
Gerät bearbeiten → Gerätetyp / Betriebssystem. Ihr Wert wird überall verwendet. *Warum diese Vermutung* auf der Geräteseite
zeigt, was DENIS gesehen hat.

**Jedes Gerät doppelt unter Standorte (oder in der Geräteliste „Alle Standorte“)**
Zwei Collectoren im selben Netzsegment, jeder meldet dieselben Geräte unter seinem eigenen Standort. Standorte →
*Gleiches Netzwerk wie…* in der Zeile des Agenten (ein Administrator; die Seite Standorte schlägt es auch vor, wenn ein Agent die
meisten derselben Geräte sieht wie die lokale Erfassung) zeigt vorab, was ein Zusammenschluss tut, und sendet dann die künftigen
Meldungen dieses Agenten in den lokalen Standort. Die schon aufgeführten Kopien bleiben unter seinem eigenen Standort und werden nicht mehr aktualisiert, bis Sie sie zusammenführen: Kreuzen Sie im
Zusammenschluss-Dialog *Auch die … bereits gemeldeten Geräte zusammenführen* an, oder verwenden Sie bei einem früher gemachten Zusammenschluss *Zurückgelassene Kopien zusammenführen…* auf der Seite Standorte (es zeigt zuerst eine Vorschau,
läuft im Hintergrund, und die eigenen Änderungen an den Kopien werden nicht übernommen). Ein Standort, der
eine MSP-Relay-Synchronisation erhalten hat, kann nicht zusammengeschlossen werden.

**Ein Agent verbindet sich nicht**
Prüfen Sie `denis agent-token list` (widerrufen?), die `--ingest-listen`-Adresse und die Firewall des Masters, dass die Agenten-ID
zum Token passt und dass der Agent `https://MASTER:8081/api/v1/ping` mit dem Token erreicht (und die CA des Masters hat: `--master-ca`).
Seit 4.5.4 unterscheidet der Agent die beiden Fälle beim Start. `the master ... rejected the token (401)` (oder `refused
this agent (HTTP 403)`) bricht den Start ab: Stellen Sie auf dem Master ein neues Token aus (Standorte, Agent hinzufügen). Dieselbe Antwort, während
der Agent läuft (ein inzwischen widerrufenes Token), lässt ihn `collecting, the master refuses this agent since ...` melden: Er sammelt
weiter und behält seine Meldungen auf der Festplatte, bis er mit einem Token gestartet wird, das der Master akzeptiert. Alles andere
(`collecting, master unreachable since ...` mit dem Grund: ein Name, der nicht aufgelöst wird, Verbindung abgelehnt, ein
Timeout, ein TLS-Fehler) stoppt ihn nicht: Der Agent sammelt und behält seine Meldungen auf der Festplatte. Ein **TLS-Fehler, der nicht
verschwindet** (`certificate`, `UnknownIssuer`), ist ein falsches oder fehlendes `--master-ca`, kein Ausfall: Der Agent sammelt
72 Stunden lang und liefert nichts, bis die CA korrigiert ist, lesen Sie also den Grund in der Protokollzeile.

**Ein Standort war vom Master abgeschnitten: was behalten wird, was verloren geht**
Sehen Sie in `agent-status.json` im Datenordner des Agenten (`/var/lib/denis-agent/` beim installierten Dienst) oder in das
Protokoll des Agenten (`journalctl -u denis-agent`): `collecting, master unreachable since ...; N report(s) (X MiB) wait on disk`
wird alle zehn Minuten wiederholt. Nichts geht verloren, solange die Warteschlange unter ihren Grenzen ist (standardmäßig 512 MiB,
`DENIS_AGENT_OUTBOX_MAX_MB`, und 72 Stunden). Wird eine Grenze erreicht, sagt das Protokoll `report(s) waiting for the master
were dropped, oldest first`; nachdem die Verbindung wieder da ist, nennt **Zustand** auf dem Master den Standort mit der Anzahl der
Meldungen und der Zeitspanne, und das Audit-Protokoll hat `agent.batches_dropped`. Die Verkehrsdatensätze dieser Zeitspanne können nicht
wiederhergestellt werden. Nachdem die Verbindung wieder da ist, leert sich die Warteschlange mit etwa einer Meldung pro Sekunde: Ein Ausfall von einem Tag braucht ungefähr
fünfundzwanzig Minuten zum Aufholen (beste Vermutung aus dem Tempo, nicht gemessen). Ist die Festplatte des Agenten voll, sagt das Protokoll
`a report could not be written to the queue on disk`; der Agent hält dann eine Meldung im Arbeitsspeicher, wie vor
4.5.4, bis die Festplatte wieder Platz hat. Siehe
[A site keeps collecting while the master is away](deployment.md#ein-standort-sammelt-weiter-während-der-master-nicht-erreichbar-ist).

**Datenbankprobleme**
Stellen Sie das neueste Backup mit `denis restore` wieder her oder kopieren Sie die Datei, genau wie [Betrieb](operations.md#backup-und-wiederherstellung)
es beschreibt: Zwei Dateien neben der Datenbank müssen auch weg, sonst beschädigen sie die wiederhergestellte Kopie. Bearbeiten Sie die Datenbank nie.

**Die Anmeldung sagt „too many attempts“, oder das Konto ist gesperrt**
Fünf falsche Passwörter oder Codes von einer Adresse sperren dieses Konto für diese Adresse: 30 Sekunden, mit je fünf weiteren falschen
Versuchen verdoppelt, bis zu 15 Minuten. Eine Adresse, die sich in den letzten 30 Tagen erfolgreich angemeldet hat, wird durch die falschen
Versuche anderer nicht ausgesperrt, eine, die das nie getan hat, aber schon, nach 25 falschen Versuchen von irgendwo (sie wartet
auf das Ende der Sperre). 20 Fehlversuche von einer Adresse
in 10 Minuten werden mit HTTP 429 beantwortet, bis das Fenster vorbei ist. Eine Häufung von Anmeldungen zur selben Zeit kann HTTP 503 mit
`Retry-After` liefern: Warten Sie und versuchen Sie es erneut. Details: [Sicherheit](security.md#anmeldegrenzen-und-sperren). Ein Neustart löscht alles davon.

**„passkey required“ nach der Anmeldung**
Ein Administrator hat einen Passkey verpflichtend gemacht (*Einstellungen → Anmeldung & Sicherheit*), und Ihr Konto hat keinen. DENIS setzt
das jetzt selbst bei jeder Anfrage durch: Fügen Sie unter *Mein Konto* einen Passkey hinzu und fahren Sie dann fort. Sind Passkeys auf dieser
Konsole ausgeschaltet, wird die Anforderung nicht angewendet, weil sie nicht erfüllt werden könnte. Ein reines Passkey-Konto, dessen Passwort ein
Administrator zurückgesetzt hat, kann sich weiterhin mit dem Passkey anmelden.

**Ein API-Token sieht plötzlich weniger Standorte oder funktioniert nicht mehr**
Ein Token folgt dem Konto, das es erstellt hat: Es funktioniert nicht, solange dieses Konto deaktiviert oder gelöscht ist, überschreitet nie
dessen Rolle und übernimmt dessen Zugriffseinstellungen je Standort ([API](api.md#api-token-für-skripte-und-integrationen)).

**Die Seite Zustand sagt, der Paket-Parser sei abgestürzt oder ein Signalpuffer sei übergelaufen**
Beides bedeutet, dass einige Pakete übersprungen und nicht analysiert wurden. Bewahren Sie das Dienstprotokoll auf (der Parser schreibt je
Absturz eine ratenbegrenzte Zeile) und melden Sie es mit der Uhrzeit. Ein voller Signalpuffer bedeutet meist, dass etwas im Netzwerk
es durchsucht oder mit DHCP-Anfragen überflutet. Siehe [Betrieb](operations.md#warnungen-der-zustandsseite-die-auf-daten-zeigen-die-sie-nicht-sehen-können).

**Ereignisse oder Verkehr eines entfernten Standorts fehlen, und die Seite Zustand nennt seinen Agenten**
Die Uhr des Agenten geht falsch: Datensätze, die mehr als 1 Stunde vor dem Master liegen oder mehr als 7 Tage alt sind, werden verworfen. Schalten
Sie dort NTP ein. Daten von vor der Korrektur bleiben fehlend.

**Ein Gerät wurde gelöscht und kam als neues Gerät zurück**
Ein Gerät, das jemand von Hand registriert und gelöscht hat, nachdem die Erkennung es schon gefunden hatte, wird beim nächsten Schreiben aus
dem Live-Inventar entfernt (das Protokoll sagt „deleted from the database while discovery still had them“). Ist es noch
im Netzwerk, wird es wieder als neues Gerät gespeichert. Frühere Versionen hörten an dieser Stelle bis zu einem Neustart auf, das lokale
Inventar zu schreiben.

**Das Protokoll sagt „two collectors report as agent ...“**
Zwei Maschinen laufen mit der Konfiguration und dem Token eines Agenten (eine kopierte virtuelle Maschine oder ein kopiertes Image). Ihre Geräte überschreiben
sich an diesem Standort gegenseitig. Melden Sie die Kopie als eigenen Agenten an.

**Ein Switch wirkt unvollständig oder ein Gerät wirkt ausgesteckt**
Die Seite Zustand sagt, der Switch habe nur einen Teil seiner SNMP-Tabellen zurückgegeben. Eine Tabelle war zu groß, um innerhalb der Sicherheitsgrenzen
(Zeilen, Zeit oder Bytes) gelesen zu werden, und die Switch-Karte nennt sie. Die Topologie dieses Switches ist nicht vollständig.

**„DENIS konnte Switch … von diesem Server aus nicht lesen“ oder „Überwachung ausgefallen“ in der Übersicht**
Dieser Server bekam keine Antwort vom Switch oder einen Fehler; das sagt **nicht**, dass der Switch oder die Geräte dahinter
ausgefallen sind, und ihr Zustand ist in der Zwischenzeit nicht bekannt. Die Zeile des Switches und die Tabelle *Lesungen der Switches* der Seite Zustand nennen den Grund
des letzten Versuchs und die Fehlschläge in Folge. Prüfen Sie, vom DENIS-Server selbst aus (nicht von Ihrem Schreibtisch): die
Verwaltungsadresse des Switches, die Lese-Community oder den SNMPv3-Lesebenutzer und seine Passwörter (nach einer Wiederherstellung müssen sie
erneut eingegeben werden), dass der Switch SNMP von der Adresse dieses Servers zulässt und, bei einem Switch an einem entfernten Standort, dass dieser Server
eine Route oder ein VPN zu dieser Adresse hat und UDP-Port 161 durchgelassen wird. Nach drei fehlgeschlagenen Lesungen in Folge liest DENIS
den Switch nur noch jedes zweite Intervall; **Jetzt lesen** versucht es sofort, und eine gute Lesung setzt ihn wieder auf den normalen
Zeitplan und schließt den Hinweis. Ein fehlgeschlagenes **Jetzt lesen** öffnet den Hinweis nie (siehe
[Switches](switches.md#portzustand-wie-ein-switch-gelesen-wird-und-was-gemeldet-wird-460)).

**„Switch … is not read: …“ (nicht erlaubt)**
Die Richtlinie des Mandanten für ausgehende Verbindungen erlaubt diesem Server nicht, die Adresse des Switches zu erreichen. Ändern Sie die Richtlinie oder die
Adresse; `--passive-only` und das OT-Profil halten das Lesen eines von Ihnen hinzugefügten Switches nicht an.

**„Switch readings are late“**
DENIS liest die Switches nacheinander, sodass ein langsamer Switch oder einer, der nicht antwortet und auf sein Zeitlimit wartet,
die anderen verzögert. Die Seite Zustand nennt den Switch mit der längsten Verzögerung. Reparieren oder pausieren Sie den Switch, der nicht antwortet, oder stellen Sie
ein längeres Intervall ein.

**Die Verkehrszähler sind „Übersprungen“**
Das Lesen der Zähler dauerte länger als die 5 Sekunden, die ihnen gegeben werden, sodass sie bei dieser Lesung ausgelassen wurden; die Portliste
und die Topologie wurden trotzdem gelesen, und die nächste Lesung misst die ganze Zeitspanne. Die Seite Zustand warnt, wenn das bei 3 der
letzten 12 Lesungen eines Switches geschieht. Ein Switch mit vielen Ports oder ein langsamer SNMP-Agent ist die übliche Ursache (beste Vermutung); ein
längeres Intervall ändert nichts an den 5 Sekunden.

**Ein Port sagt „Von diesem Switch nicht angeboten“**
Der Switch liefert für den Port keine Byte-Zähler oder nur 32-Bit-Zähler, denen DENIS auf einem Port mit mehr als
10 Mbit/s bei 5-Minuten-Intervall nicht vertraut (sie können zwischen zwei Lesungen unbemerkt mehr als einmal wieder bei null beginnen). Prüfen Sie,
ob die Firmware oder die SNMP-Einstellungen des Switches die 64-Bit-Zähler (`ifHCInOctets`) anbieten; bei SNMPv2c und SNMPv3 sind sie
Teil der Standard-IF-MIB. DENIS zeigt stattdessen keine geratene Zahl.

**Ein Port sagt „Nicht bekannt“, oder ein Diagramm hat eine Lücke**
Die Worte daneben nennen den Grund: Der Switch wurde neu gestartet oder seine Zähler haben neu begonnen, der Switch hat die Portnummer
einem anderen Port gegeben, die Lesung war nicht plausibel, die vorherige Lesung liegt zu lange zurück, teilweise gelesen oder übersprungen. Die
Liste *Lücken in diesem Diagramm* unter dem Diagramm des Ports gibt jede Lücke mit ihrem Grund und der Zeit der letzten gültigen
Messung an. Eine Lesung nach der Ursache ist der Wert normalerweise wieder da (dazwischen „Wird gemessen: braucht zwei Lesungen“). Eine
lange Lücke mit der Markierung „Überwachung ausgefallen“ bedeutet, dass der Switch in dieser Zeit gar nicht gelesen wurde: siehe den ersten Eintrag oben. Ein Port, der
keine Verbindung hatte, wird als gemessene Null gezeichnet, nicht als Lücke.

**IPv6-Geräte erscheinen nicht**
IPv6 ist aus, sofern `--ipv6` nicht angegeben ist. Die aktive Erkennung neuer IPv6-Adressen läuft nicht mit `--passive-only` oder im
OT-Profil (ohne `--active`) und findet nur Geräte, die von einer aus ihrer Hardwareadresse gebildeten Adresse antworten.
IPv6-Flows und dekodierter industrieller Verkehr brauchen außerdem `--ipv6-subnet` für Ihre Präfixe. Siehe
[Konzepte](concepts.md#ipv6-optional).

**Ein Industrieprotokoll zeigt keine GOOSE-, Sampled-Values- oder PROFINET-Geräte**
Layer-2-Verkehr bleibt innerhalb seines Switches oder VLANs: Spiegeln Sie den Stationsbus (GOOSE), den Prozessbus (Sampled Values) oder den
Zellen-Switch (PROFINET). Sampled Values sind aus, bis sie unter *Einstellungen → Erfassung → Netzwerkschnittstelle* eingeschaltet werden (ein Neustart ist
nötig). Siehe [OT-Leitfaden](ot-guide.md#layer-2-verkehr-goose-sampled-values-profinet).

**Ein Stopp oder Programm-Download bei einem Siemens S7-1200/1500 hat keine Steuerbefehl-Warnung ausgelöst**
Bei S7comm-plus wird das bewusst nicht gemeldet (siehe [OT-Leitfaden](ot-guide.md#grenzen-die-man-kennen-sollte)). Beim klassischen S7comm weiterhin.

**Eine Blockierung wird abgelehnt**
Der Testlauf sagt warum. Häufige Gründe: Das Ziel ist DENIS selbst oder das Gateway, es steht in der Liste *Never
block these ...* dieses Connectors, die Durchsetzung ist ausgeschaltet oder das stündliche Limit erreicht, oder die Adresse ist in einer offenen
`arp_conflict`-Warnung genannt oder zwei Geräte halten sie im Geräteinventar jetzt (haken Sie die Bestätigung an, wenn Sie akzeptieren, dass das falsche Gerät getroffen werden kann). Eine Aufhebung wird
aus diesen Gründen nie abgelehnt. Siehe [Zonen und Richtlinien](segmentation.md#durchsetzungs-konnektoren).

**`--report-to` tut nichts**
Suchen Sie im Protokoll nach „--report-to ignored“: Eine `http://`-Adresse (ohne `--report-to-allow-plain-http`) oder eine andere
unzulässige Adresse schaltet das Relay aus, und DENIS läuft ohne es weiter.

## Der Browser sagt, die Verbindung sei nicht privat / Zertifikatswarnung

DENIS verwendet HTTPS mit einem Zertifikat, das es selbst erstellt hat und das Browser nicht kennen. Vertrauen Sie entweder einmal der DENIS-CA (*Einstellungen → Anmeldung & Sicherheit → HTTPS-Zertifikat → CA-Zertifikat herunterladen*, oder `tls/ca.pem` neben der Datenbank) oder installieren Sie dort ein eigenes Zertifikat. Öffnen Sie die Konsole über einen Namen oder eine Adresse, die das Zertifikat abdeckt (`localhost`, der Name dieser Maschine, ihre IP-Adressen oder ein `--tls-name`); sonst meldet der Browser eine Namensabweichung. Ein `curl` braucht `--cacert tls/ca.pem`.

## Das Diagnosepaket (4.8.0)

Wenn Ihnen jemand hilft, geben Sie ihm das Diagnosepaket, statt das Problem zu beschreiben: **Einstellungen, Dieser Computer, Diagnosepaket**
(Administratoren der gesamten Installation). Es ist eine Datei, `denis-diagnostics-<date>.json.gz`, auf diesem
Computer erzeugt und nirgendwohin gesendet; Sie entscheiden, wer sie bekommt. **Anzeigen, was die Datei enthält** zeigt genau das JSON, das
**Datei herunterladen** speichert.

Was darin ist (eine feste Liste, nichts anderes wird je gelesen):

* `version`: die Version des Programms, wie es gebaut wurde, die Schemanummer der Datenbank und ihre Kompatibilitäts-Untergrenze;
* `environment` und `host`: die eigenen Zahlen des Computers (siehe [Betrieb](operations.md#die-eigenen-werte-des-computers-480)), eine
  Stichprobe und die letzten 10 Minuten der Prozessordiagramme;
* `health`: die Antwort der Seite Zustand, wie ein Administrator sie liest (die Hintergrundaufgaben haben ihren eigenen Abschnitt);
* `capture`: jede Erfassungsschnittstelle, ihr Zustand und ihre Zähler sowie ihre letzten Zustandsänderungen;
* `jobs`: der Zustand der Hintergrundaufgaben und ihr letzter Fehler;
* `settings`: eine kurze feste Liste von Einstellungen (Erfassung, die Erkennungsschalter, der Update-Kanal), keine anderen;
* `log`: die letzten 1.000 Warn- und Fehlerzeilen des Programms, jede auf 256 Zeichen gekürzt. Sie werden nur im Arbeitsspeicher gehalten
  (nach einem Neustart leer), und ein Wert nach einem Wort wie password oder token wird ersetzt, bevor eine Zeile gehalten wird.

Was nie darin ist: Benutzer, Passwort-Hashes, Sitzungen, API-Token, Authenticator-Geheimnisse, die Einstellungen einer Integration oder eines
Connectors, ein Benachrichtigungskanal, die SNMP-Community eines Switches, der Datenschlüssel, irgendeine Geräte- oder Warnungszeile.

**Adressen.** Standardmäßig wird jede IPv4- und IPv6-Adresse, Hardwareadresse (MAC) und jeder Hostname (auch die in den Sätzen der Seite Zustand und
in den Protokollzeilen) durch einen Platzhalter ersetzt, `ip-1`, `mac-3`, `host-2`, dieselbe Adresse innerhalb einer Datei immer mit demselben
Platzhalter; so kann ein Leser erkennen, dass zwei Zeilen dasselbe Gerät betreffen, aber nicht welches. Ein Hostname ist ein
Name eines Switches oder Agenten, den die Seite Zustand aufführt, oder jeder Name mit Punkten, der nicht wie eine Datei endet (`core.example.net`);
die Regel nimmt eher zu viel als zu wenig. Kreuzen Sie **Adressen einschließen (IP-, Hardware- und Hostnamen)** an, um sie zu behalten. Ein Abschnitt, der nicht gelesen werden konnte,
sagt `{"available": false, "why": "cannot_tell"}`, und der Grund ist eine Warnzeile in derselben Datei.

Jeder Download wird im Audit-Protokoll als `diagnostics.bundle` festgehalten (welche Abschnitte, mit oder ohne Adressen, wie viele
Bytes). Ein API-Token kann es nicht erzeugen, der MSP auch nicht; die Konsole eines Kunden antwortet nur dem eigenen Administrator.
Schnittstelle: `GET /api/diagnostics/preview`, `POST /api/diagnostics/bundle` ([API](api.md)). Sehen Sie sich die Datei an, bevor Sie sie
weitergeben. Wie sicher wir sind: *verifiziert* für Geheimnisse (ein Test baut ein Paket aus einem Speicher mit jeder Art von Geheimnis, die DENIS
hält), *beste Vermutung* für private Namen, die keine Hostnamen sind (ein von Ihnen selbst eingegebener Freitextwert wird nicht erkannt).

<!-- source-sha256: eb735c7fd3666b1915132dbdd5365c7dbdf719be8312e50463f172eb0ccf2596 -->
