# Durchsetzung: RADIUS Change of Authorization / Disconnect, RFC 5176 (CoA)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/radius_coa.md).*

Status: **Experimentell.** Alles Folgende wurde aus RFC 2865, 2866, 2869 und 5176 gebaut und gegen ein nachgebildetes Zugangsgerät über UDP in den eigenen Tests von DENIS geprüft. Es wurde nie gegen einen echten WLAN-Controller, Switch, Cisco ISE, Aruba ClearPass oder FreeRADIUS ausgeführt. Nichts hier ist als auf Hardware validiert geführt.

Laborbetrieb: Das Beenden einer Sitzung (die Aktion dieses Konnektors aus der Zeit vor 4.1) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Es ist die „Sperre“ von vor 4.1 unter neuem Namen, daher ist der zweite Schalter für neue Aktionen nicht nötig. Das Aufheben funktioniert immer. *Diese Netzwerkanmeldung beenden* ist eine neue Aktion und braucht daher **beide** Schalter: diesen und *Experimentelle Aktionen erlauben (Laborbetrieb)*.

Neben den eigenen Ablehnungen dieses Konnektors durchläuft jede Aktion über ihn die gemeinsamen Schutzprüfungen von DENIS, bevor irgendetwas gesendet wird: Loopback-, unspezifizierte, Broadcast- und Multicast-Adressen, DENIS selbst, das Gateway sowie eine Adresse oder MAC in einer offenen `arp_conflict`-Warnung werden abgelehnt, und eine Liste, die DENIS nicht lesen kann, führt zur Ablehnung der Aktion.

**Ein Protokoll, kein einzelner Hersteller.** DENIS spricht mit dem, was die Sitzung bereits authentifiziert hat: einem WLAN-Controller, einem Switch mit RADIUS davor, Cisco ISE, Aruba ClearPass, FreeRADIUS oder allem anderen, das RFC 5176 umsetzt.

## Was jede Aktion tut und was sie nicht tut

| Aktion | Was DENIS tut | Was es nicht tut |
|---|---|---|
| **Sitzungen beenden** (`radius_disconnect`) | Sendet einen **Disconnect-Request** über UDP an das Zugangsgerät, das die Sitzung authentifiziert hat, und liest dessen Antwort. | Es beendet **eine Sitzung** und lässt nichts auf dem Gerät zurück. Das Gerät kann sich sofort wieder anmelden, und was die eigene Richtlinie des Zugangsgeräts ihm dann gibt, entscheidet nicht DENIS. **Es ist keine Sperre.** |
| **Diese Netzwerkanmeldung beenden** (`radius_disconnect_session`, seit 4.10.0) | Sendet einen **Disconnect-Request** für **eine aufgezeichnete Anmeldung** des Geräts ([RADIUS-Accounting](../radius-accounting.md)) und wartet dann auf den eigenen Datensatz des Zugangsgeräts über das Ende. Siehe [unten](#diese-netzwerkanmeldung-beenden-eine-aufgezeichnete-sitzung). | Wie oben: eine Sitzung, nichts bleibt auf dem Gerät, keine Sperre. Nie automatisch: Keine Regel und kein Autopilot nutzt sie. |
| Gerät blockieren | **Nicht unterstützt.** Ein RADIUS Disconnect beendet eine Sitzung. Es ist keine Sperre. | |
| Eine Verbindung sperren | **Nicht unterstützt.** RADIUS kann keinen Datenverkehr filtern. | |
| Quarantäne | **Nicht unterstützt.** Eine CoA-Quarantäne wird bei der nächsten Anmeldung vom RADIUS-Server erneut angewendet. Eine echte Quarantäne gehört in Ihren Richtlinienserver (ISE, ClearPass, FreeRADIUS). | |
| Port deaktivieren | **Nicht unterstützt.** RADIUS steuert keinen Switch-Port. | |

**Der CoA-Request aus RFC 5176 ist nicht gebaut.** Er ändert die Attribute einer Sitzung, ohne sie zu beenden, zum Beispiel um sie in ein Quarantäne-VLAN zu verschieben. Die Attribute, die das tun, sind herstellerspezifisch (Cisco `Filter-Id` und AV-Paare, VSAs von Aruba und HPE), sie brauchen eine ACL oder ein VLAN, die auf dem Zugangsgerät bereits existieren, und der RADIUS-Server wendet bei der nächsten Authentifizierung wieder seine eigene Richtlinie an. Ihn hier zu bauen, würde den Konnektor eines Herstellers unter das Etikett „Protokoll, kein einzelner Hersteller“ stellen. Wenn Sie ihn brauchen, gehört er in einen eigenen Herstellerkonnektor oder in Ihren Richtlinienserver.

### Es gibt nichts zurückzunehmen

Ein Disconnect hat kein Rückgängig und hinterlässt keinen Zustand auf dem Gerät. Also:

* seine **Beständigkeit ist keine**: Nichts bleibt auf dem Gerät;
* der Datensatz wird als **abgeschlossen** geschlossen, sobald das Zugangsgerät bestätigt (Disconnect-ACK); es gibt keine Endzeit und nichts, was der Ablauf-Job tun müsste;
* ein **Aufheben sendet nichts** und hat nichts wiederherzustellen. Auf dem Aktionsweg lässt sich eine abgeschlossene Aktion nicht aufheben („nicht aktiv“). Die alte Anfrage *Entsperren* wurde in 4.9.0 eingestellt (`410 retired`); ein Datensatz des alten Weges wird mit *Von Hand gelöst* geschlossen, was ebenfalls kein Paket sendet.

## Diese Netzwerkanmeldung beenden: eine aufgezeichnete Sitzung

**Experimentell, nie auf echten Geräten ausgeführt.** Mit [RADIUS-Accounting](../radius-accounting.md) weiß DENIS, welche Sitzung ein Gerät auf einem Zugangsgerät hat. Die Schaltfläche **Diese Netzwerkanmeldung beenden** bei einer aktuellen Anmeldung im Fenster des Geräts (*Netzwerkanmeldungen*) öffnet den üblichen Plan für genau diese Sitzung. Die Schaltfläche wird nur angezeigt, wenn alles Folgende zutrifft und Sie dazu berechtigt sind.

**Wann DENIS ablehnt (und nichts sendet).** Die Prüfung läuft im Plan, erneut beim Anwenden und noch einmal in demselben Schritt, der die Sitzung unmittelbar vor dem Paket markiert:

| Code | Bedeutung |
|---|---|
| `session_not_current` | Die Anmeldung ist beendet, oder das Zugangsgerät hat sie nicht innerhalb seines Zeitfensters gemeldet; oder der Empfänger ist aus oder die Quelle wurde entfernt. |
| `session_unclear` | Ihre Datensätze widersprechen sich (zum Beispiel ein Interim-Datensatz eines anderen Geräts unter derselben Nummer). |
| `session_not_this_device` | Sie ist nicht über ihre Hardwareadresse mit genau diesem einen Gerät verknüpft. |
| `session_incomplete` | Das Zugangsgerät hat keine Sitzungsnummer und keine Calling-Station-Id gesendet, die DENIS genau wie gesendet hält. |
| `nas_mismatch` | Die NAS-Adresse des Konnektors ist nicht das Zugangsgerät, das die Anmeldung gemeldet hat. Hinter einem Relay (zum Beispiel FreeRADIUS) zählt die NAS-IP-Address des Datensatzes, nicht das Relay. |
| `session_changed` | Seit dem Plan wurde daraus eine andere Sitzung: andere Nummer, anderer Benutzer, anderes Gerät oder Zugangsgerät. |
| `disconnect_pending` | DENIS hat bereits das Ende dieser Anmeldung angefordert, und diese Aktion ist noch offen. |
| `protected_connector` | Ihre Hardwareadresse, ihr Benutzername, ihre Adresse oder Sitzungsnummer steht auf der Liste der nie zu trennenden Ziele des Konnektors. |
| `session_needed`, `session_value`, `session_unreadable` | Die Anfrage nennt keine Sitzung oder bringt einen eingetippten Wert mit; oder DENIS konnte seine eigenen Datensätze nicht lesen. |

Die gemeinsamen Schutzprüfungen von DENIS (das Gateway, DENIS selbst, die Hands-off-Liste und so weiter) gelten wie für jede Aktion.

**Was gesendet wird.** Acct-Session-Id und Calling-Station-Id genau so, wie das Zugangsgerät sie geschrieben hat, NAS-IP-Address, wenn der Datensatz eine IPv4-Adresse hat, Event-Timestamp und ein signierter Message-Authenticator. Zwei Kästchen in den Einstellungen des Konnektors, beide standardmäßig aus, fügen die Cisco-*audit-session-id* und den User-Name hinzu. Das Zugangsgerät muss eine Sitzung finden, die zu allen passt (dokumentiert: RFC 5176 Abschnitt 3). Der Plan listet die Attribute auf; er sagt, dass ein User-Name gesendet wird, nie welcher.

**Eine Bestätigung ist kein Beweis.** Nach einem Disconnect-ACK schaut DENIS bis zu 10 Sekunden nach einem der folgenden, und nur sie machen die Aktion **abgeschlossen**:

* der eigene Stop-Datensatz des Zugangsgeräts zu dieser Sitzung, zum Zeitpunkt der Anfrage oder danach (5 Sekunden Uhrenabweichung sind erlaubt; bis zu 5 Minuten, wenn DENIS den Datensatz nach der Anfrage erhalten hat);
* ein Start-Datensatz einer neuen Sitzung derselben Hardwareadresse auf demselben Zugangsgerät nach der Anfrage.

Sonst ist die Aktion **nicht bestätigt**: „Das Zugangsgerät hat die Anfrage bestätigt, das Ende der Sitzung aber noch nicht gemeldet.“ Kommt der Datensatz später an, wird die Aktion von selbst abgeschlossen. Meldet das Zugangsgerät die Sitzung weiter, sagt die Aktion das. Nach 10 Minuten ohne Beweis wird der Datensatz als nie bestätigt geschlossen. Ein Disconnect-NAK ist **fehlgeschlagen**, Schweigen oder eine nicht echte Antwort ist **nicht bestätigt**; Wiederholungen und Antworten sind dieselben wie unten. Eine Sitzung, die nur still wurde, ein Zugangsgerät, das neu gestartet ist, oder eine Sitzung, die DENIS selbst als abgelaufen geschlossen hat, beweisen nichts. Geht die Uhr des Zugangsgeräts mehr als 5 Sekunden nach, zählt eine neue Anmeldung allein nicht als Beweis, und die Aktion kann nicht bestätigt bleiben: Lassen Sie NTP eingeschaltet.

**Ein Aufheben sendet nichts** und schließt den Datensatz; die Anmeldung kann dann erneut versucht werden.

**Datenschutz.** Der Benutzername der Sitzung wird in den Audit-Protokolleintrag der Anfrage (`nac.radius_coa.session_disconnect`) geschrieben und nirgendwo sonst: nicht in den Plan, den Datensatz der Aktion, ihre Schritte oder eine Benachrichtigung.

## Die andere Methode hat keine Sitzungsdaten, daher sagt der Plan, was er sendet

*Sitzungen beenden* (`radius_disconnect`) nutzt **keine RADIUS-Sitzungsdaten**, auch wenn DENIS Accounting empfängt. Ein Disconnect-Request muss die Sitzung durch ein Attribut benennen, das das Zugangsgerät aufgezeichnet hat, daher benennt DENIS sie durch **ein Attribut**, das im Konnektor als *Sitzungsattribut* eingestellte:

| Sitzungsattribut | Gesendet als | Woher DENIS den Wert nimmt |
|---|---|---|
| `calling_station_id` | Calling-Station-Id (31) | die **MAC-Adresse** des Geräts, geschrieben in dem Format, das unter *MAC-Adressformat in der Calling-Station-Id* eingestellt ist (standardmäßig `dash_upper` `AA-BB-CC-DD-EE-FF`, `dash_lower`, `colon_upper`, `colon_lower`, `dot_lower` `aabb.ccdd.eeff`, `plain_lower`). Verwenden Sie das Format, das Ihr Zugangsgerät aufzeichnet; es vergleicht das Attribut so, wie es es gespeichert hat. |
| `framed_ip_address` | Framed-IP-Address (8) | die **IPv4-Adresse** des Geräts |
| `user_name` | User-Name (1) | **Sie tippen ihn ein** (DENIS kennt keinen Benutzernamen für ein Gerät) |
| `acct_session_id` | Acct-Session-Id (44) | **Sie tippen sie ein** (DENIS kennt keine Accounting-Sitzung) |

* Ein eingetippter Wert ist `params.value` der Aktion (API) und wird genau wie eingetippt gesendet. Ohne ihn werden `user_name` und `acct_session_id` **mit Begründung abgelehnt**, und nichts wird gesendet. Für `calling_station_id` und `framed_ip_address` braucht eine Aktion von einem Gerät aus keinen eingetippten Wert.
* Jedes Paket trägt außerdem **NAS-IP-Address** (nur wenn der Konnektor eine festlegt) und einen mit dem gemeinsamen Geheimnis signierten **Message-Authenticator**. Sonst nichts.
* Der **Plan** listet genau das auf: den Disconnect-Request, die Adresse und den Port des Zugangsgeräts, das Attribut und seinen Wert, die NAS-IP-Address, die Zahl der Versuche und die Wartezeit, und dass nichts rückgängig zu machen bleibt. Das gemeinsame Geheimnis wird nie angezeigt.
* Ein Zugangsgerät, das keine Sitzung mit diesem Wert hält, antwortet mit einem Disconnect-NAK (`Session Context Not Found`, 503): Die Aktion **schlägt** dann mit dieser Ursache **fehl**, und nichts hat sich geändert.

## Wiederholungen und Antworten

Ein UDP-Versand, dann höchstens **5** weitere Versuche desselben Pakets (derselbe Identifier: eine Neuübertragung, keine neue Anfrage), wobei jeder höchstens **30 Sekunden** wartet (die Einstellungen: *Wiederholungen* 0 bis 5, *Zeitlimit* 100 bis 30000 ms). Die Wartezeit ist begrenzt und nie offen.

* **Disconnect-ACK**: Die Sitzung wurde beendet. Abgeschlossen.
* **Disconnect-NAK**: Das Zugangsgerät hat abgelehnt. Fehlgeschlagen, mit seiner Error-Cause in der Meldung. Nicht wiederholt. Seit 4.5 ist ein
  NAK mit Error-Cause 503 (Session Context Not Found), das auf eine **erneut gesendete** Kopie antwortet, **nicht bestätigt**, nicht fehlgeschlagen:
  Die erste Kopie könnte die Sitzung beendet haben, und ihre Antwort ging verloren.
* **Signierte Antworten** (seit 4.1.3): Trägt eine Antwort einen Message-Authenticator, muss er zum gemeinsamen Geheimnis passen, sonst gilt die Antwort als nicht echt (**nicht bestätigt**). Eine Antwort **ohne** einen solchen wird allein anhand ihres Response Authenticator angenommen, weil viele Zugangsgeräte ihre Antworten nicht signieren; die Signaturprüfung schützt also nur vor einer gefälschten signierten Antwort. Signiert Ihr Zugangsgerät jede Antwort, kreuzen Sie **Signierte Antwort verlangen (Message-Authenticator)** an: Eine unsignierte Antwort wird dann ebenfalls als nicht echt behandelt. Seit 4.1.4 merkt sich DENIS außerdem je Konnektor, dass das Gerät eine Antwort signiert hat: Von da an gilt eine unsignierte Antwort ohne jeden Haken als nicht echt, sodass niemand auf dem Weg eine unsignierte unterschieben kann. Ein Gerät, das nie signiert, funktioniert wie zuvor. Hat ein Gerät wirklich aufgehört zu signieren (neue Firmware, ein anderes Gerät an derselben Adresse), kreuzen Sie **Mein Zugangsgerät signiert seine Antworten nicht mehr** an: Unsignierte Antworten werden wieder angenommen.
* **Keine brauchbare Antwort nach jedem Versuch** oder eine Antwort, deren Authenticator nicht zum Geheimnis passt: **nicht bestätigt**. DENIS weiß nicht, ob das Zugangsgerät gehandelt hat. Eine Antwort, die die Authenticator-Prüfung nicht besteht, wird nicht gelesen und nicht wiederholt (sie bedeutet ein falsches Geheimnis oder eine Antwort, die nicht vom konfigurierten Gerät stammt).
* Gar nichts wird gesendet, wenn der Plan abgelehnt wird, wenn ein Laborschalter aus ist oder wenn der Sitzungswert fehlt.

**Jede Kopie fragt zuerst das Gatter (4.6.0).** Das erste Paket und jede Neuübertragung gehen nur mit einem Ticket der
Erlaubnis des Gatters für diese Aktion hinaus, und das Ticket fragt unmittelbar vor der Kopie erneut, ob dieses DENIS
noch dasjenige ist, das handeln darf (die Hochverfügbarkeits-Lease). Ist es das nicht, wird nichts gesendet: Vor der
ersten Kopie schlägt die Aktion mit „DENIS sent nothing to the device“ fehl; zwischen zwei Kopien hört sie auf und ist
**nicht bestätigt**, weil die erste Kopie die Sitzung beendet haben könnte. Das ändert sonst nichts: dasselbe Paket,
dieselben Versuche, dieselben Antworten (dokumentiert; durch Tests gegen das simulierte Zugangsgerät und durch
Quelltextprüfungen geprüft, nicht auf echten Geräten).

## Einrichtung

1. Aktivieren Sie auf dem Zugangsgerät **RFC 5176 Dynamic Authorization** (CoA / Disconnect) für die Adresse von DENIS und notieren Sie dessen Listening-Port (UDP 3799, bei manchen 1700) und das **gemeinsame Geheimnis**, das DENIS verwenden muss. Das Zugangsgerät muss Disconnect-Requests von DENIS annehmen **[verify per vendor]**.
2. Entscheiden Sie, welches Attribut eine Sitzung auf Ihrem Zugangsgerät identifiziert: **User-Name**, **Calling-Station-Id** (bei den meisten eine MAC-Adresse), **Acct-Session-Id** (am genauesten, aber DENIS kennt sie nicht) oder **Framed-IP-Address**. Bevorzugen Sie `calling_station_id` oder `framed_ip_address`: DENIS kann diese von einem Gerät nehmen.
3. *Netzwerk → Ausstattung* → **RADIUS CoA** → **Hinzufügen…**: die **NAS-Adresse** (eine reine IP-Adresse, kein Hostname), der **Port**, eine optionale **NAS-IP-Address**, das **gemeinsame Geheimnis** (ein versiegeltes Geheimnis), das **Sitzungsattribut**, das **MAC-Adressformat**, Ziele, die nie getrennt werden sollen (DENIS selbst, Ihre Verwaltungsgeräte; MACs werden unabhängig vom verwendeten Trennzeichen verglichen), ein **Zeitlimit** und eine **Zahl der Wiederholungen** sowie, ob jede Antwort signiert sein muss.

## Verwaiste Objekte und das Geheimnis

Ein Disconnect legt kein Objekt auf dem Zugangsgerät an, es gibt also nichts aufzulisten oder zu entfernen. Das **gemeinsame Geheimnis** wird für die eine Aktion aus dem verschlüsselten Secret-Speicher gelesen und nie in das Journal, das Audit-Protokoll, einen Schritt oder eine Benachrichtigung geschrieben.

## Was verifiziert ist

Nur gegen das nachgebildete Zugangsgerät in `src/nac_radius_coa/orch_tests.rs` (und die Authenticator-Tests in `src/nac_radius_coa.rs`, die das HMAC-MD5 aus RFC 2202 und einen von Hand abgeleiteten Request und Response Authenticator prüfen): die Calling-Station-Id in jedem Format, die Framed-IP-Address, eingetippter User-Name und eingetippte Acct-Session-Id; die Ablehnung, wenn DENIS keinen Wert für das Attribut hat, bei einem Gerät ohne MAC oder ohne IPv4-Adresse und bei einem geschützten Wert; die Aussage des Plans dazu, was gesendet wird; NAK mit seiner Ursache, Schweigen nach den begrenzten identischen Versuchen, ein verlorenes erstes Paket wiederholt, eine Antwort mit dem falschen Geheimnis; ein Aufheben, das nichts sendet; das Geheimnis in keiner Zeile, keinem Schritt und keinem Audit-Eintrag; die Labor-Ablehnungen, die null Pakete senden; jede nicht unterstützte Aktion mit null Paketen abgelehnt; immer nur Disconnect-Requests gebaut. **Auf keinem echten Zugangsgerät verifiziert.**

*Diese Netzwerkanmeldung beenden* (`src/nac_radius_coa/session_tests.rs`, `src/radius/target_tests.rs`, `src/radius/confirm_tests.rs`): das Paket Byte für Byte gegen eine außerhalb von DENIS berechnete Referenz, jede Ablehnung mit null Paketen, eine Sitzung, die sich zwischen Plan und Anwenden ändert, jede Antwort mit und ohne den Accounting-Datensatz, der späte Datensatz, die verlorene Hochverfügbarkeits-Lease, das Aufheben und dass der Benutzername nur im Audit-Protokoll steht. **Auf keinem echten Zugangsgerät verifiziert**: ob es diese Attribute zusammen annimmt, ob es nach einem Disconnect den Stop-Datensatz sendet und mit welcher Ursache.

Verhaltensweisen, die unbewiesene Herstellerangaben sind (mit **[verify]** markiert):

* Ob ein bestimmtes Zugangsgerät den Message-Authenticator verlangt (DENIS sendet ihn immer) und ob es Disconnect-Requests für das von Ihnen gewählte Attribut annimmt.
* Wie ein Hersteller die Calling-Station-Id schreibt (daher die Formateinstellung) und ob er sie ohne Beachtung der Groß- und Kleinschreibung vergleicht.
* Ob ein Zugangsgerät bei einem Disconnect-ACK die Sitzung wirklich fallen lässt und wie lange es dauert, bis sich der Supplicant erneut authentifiziert.
* IPv6: NAS-IPv6-Address (RFC 3162) ist nicht umgesetzt, die NAS-IP-Address ist also nur IPv4. Framed-IP-Address ist nur IPv4.

## Grenzen

* Vorübergehend: Es beendet eine Sitzung; das Gerät kann sich sofort wieder anmelden.
* Ein Zugangsgerät je Konnektor-Instanz.
* Eine MAC-Adresse in einem Format, das das Zugangsgerät nicht erkennt, benennt keine Sitzung; das NAK sagt das.
* Um einen Client dauerhaft draußen zu halten, lehnen Sie ihn in der Richtlinie Ihres RADIUS-Servers ab; das gilt auch für einen Cisco-Catalyst-9800-WLAN-Controller (der [Catalyst-9800-Konnektor](../nac/ciscowlc.md) beendet ebenfalls nur eine Sitzung und schreibt keine Sperre).

## Zugangsdaten

Ein einzelnes gemeinsames RADIUS-Geheimnis (`nac.radius_coa.shared_secret`) im verschlüsselten Secret-Speicher.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **MAC-Adressformat in der Calling-Station-Id (dash_upper, dash_lower, colon_upper, colon_lower, dot_lower oder plain_lower)**: Wie DENIS die MAC-Adresse eines Geräts in die Calling-Station-Id schreibt, wenn Sie von einem Gerät aus eine Sitzung beenden. Ihr Zugangsgerät vergleicht das Attribut so, wie es es aufgezeichnet hat, verwenden Sie also sein Format: AA-BB-CC-DD-EE-FF ist dash_upper (der Standard), aabb.ccdd.eeff ist dot_lower. Ein von Ihnen selbst eingetippter Wert wird genau wie eingetippt gesendet.
- **Signierte Antwort verlangen (Message-Authenticator)**: Kreuzen Sie dies an, wenn Ihr Switch oder Access Point jede Antwort mit einem Message-Authenticator signiert. DENIS behandelt dann eine unsignierte Antwort als gefälscht, sodass niemand auf dem Weg eine Sitzung als beendet melden kann. Bleibt es aus, wird eine unsignierte Antwort angenommen.
- **Mein Zugangsgerät signiert seine Antworten nicht mehr**: Sobald Ihr Switch oder Access Point eine Antwort signiert hat, erwartet DENIS, dass jede spätere Antwort signiert ist, und behandelt eine unsignierte als gefälscht. Kreuzen Sie dies nur an, wenn das Gerät wirklich aufgehört hat zu signieren (neue Firmware, ein anderes Gerät an derselben Adresse): Unsignierte Antworten werden wieder angenommen, bis es eine signiert: Die erste signierte Antwort danach entfernt den Haken wieder (im Audit als `nac.radius.signing_resumed` erfasst). Den Konnektor auf ein anderes Zugangsgerät zu richten oder ihn zu entfernen, vergisst, dass das alte signiert hat.
- **Auch die Cisco Audit-Session-ID senden**: Nur für *Diese Netzwerkanmeldung beenden*. Kreuzen Sie es an, wenn ein Cisco-Zugangsgerät antwortet, dass es die Sitzung nicht findet (Error-Cause 503). DENIS fügt dann die `audit-session-id` hinzu, mit der die Anmeldung gemeldet wurde, wenn es eine gab.
- **Auch den Benutzernamen senden**: Nur für *Diese Netzwerkanmeldung beenden*. Kreuzen Sie es an, wenn Ihr Zugangsgerät den User-Name in einem Disconnect-Request haben will. DENIS fügt den Namen hinzu, mit dem die Anmeldung gemeldet wurde; ein Name, der länger ist, als DENIS vollständig behält, führt stattdessen zur Ablehnung der Aktion.
- **Auch die Uhrzeit senden (Event-Timestamp)** (seit 4.10.1): standardmäßig aus. DENIS setzt dann die Zeit auch in die gewöhnliche Disconnect-Request, damit jemand, der eine aufgezeichnet hat, sie nicht später erneut senden kann; das hilft nur, wenn das Zugangsgerät die Zeit prüft (RFC 5176, Abschnitt 6.3). Ein Gerät mit falscher Uhr ignoriert dann jede Anfrage ohne Antwort (die Aktion bleibt *unbestätigt*), stellen Sie dort also NTP ein und versuchen Sie es zuerst mit einem Gerät. *Diese Netzwerkanmeldung beenden* sendet die Zeit immer.

<!-- source-sha256: 9def2964211e316d072d426de6c992707cf4b50c1208b6fc8c196f6b41ef1cf9 -->
