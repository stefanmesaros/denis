# Passives DNS

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/passive-dns.md).*

**Standardmäßig aus.** Wenn Sie es einschalten (Einstellungen → Erfassung → Netzwerkschnittstelle), liest DENIS die
DNS-Antworten, die Geräte erhalten, wenn sie einen Namen nachschlagen — zum Beispiel `updates.vendor.example` — und merkt
sich, welche Namen jedes Gerät nachgeschlagen hat, für eine Aufbewahrungszeit, die Sie wählen (1–90 Tage, Standard 30, nie
länger als die allgemeine Aufbewahrung). Namen erscheinen dann neben Adressen in Warnungen, auf der Seite jedes Geräts und
in der Suche von [DENIS fragen](tour.md) („welche Geräte haben example.com nachgeschlagen?“).

Dies ist eine datenschutzrelevante Funktion. Die Namen, die ein Gerät nachschlägt, können verraten, was die Menschen, die es
benutzen, tun — welche Websites sie besuchen, welche Dienste sie nutzen —, auf eine Weise, wie es eine nackte IP-Adresse
meist nicht kann. Schalten Sie es nur ein, wo das akzeptabel ist und Ihre Benutzer informiert wurden, und halten Sie die
Aufbewahrung kurz. Namen wandern überallhin, wohin Warnungen wandern (Benachrichtigungskanäle, SIEM-Export, OpenObserve),
weil sie direkt an die Belege der Warnung angehängt sind.

Auch Abfragen über IPv6 werden aufgezeichnet, wenn DENIS mit `--ipv6` läuft und `--ipv6-subnet` Ihre Präfixe nennt
([Konzepte](concepts.md#ipv6-optional)); `dns_resolver_changed` bewertet dann auch die IPv6-Resolver eines Geräts.

## Was DENIS sehen kann: Die Platzierung entscheidet alles

Passives DNS liest nur die Antworten, die eine Schnittstelle überqueren, auf der DENIS tatsächlich mitschneidet. Eine leere
Namenszuordnung bei einer Installation an einem gewöhnlichen Switch-Port ist das erwartete Ergebnis, kein Fehler — prüfen
Sie die Zustandskarte (unten), bevor Sie annehmen, dass etwas nicht stimmt.

| Wo DENIS lauscht | Was passives DNS aufzeichnet |
|---|---|
| Ein Mirror/SPAN des Access-Switches oder des LAN-Ports des Routers | Die Antworten jedes Clients, vom lokalen Resolver und von externen Resolvern. Das vollständige Bild. |
| DENIS läuft auf dem Resolver selbst (ein Pi-hole-Rechner, eine Router-Box) | Jede Antwort, die er sendet — seine eigenen Frames, bewusst akzeptiert. Vollständiges Bild. |
| Nur ein Mirror des WAN-Uplinks | Nur die eigenen Upstream-Abfragen des Routers. Jeder Name wird dem **Router** zugeschrieben (er ist der Client auf dieser Strecke) — richtig, aber pro Gerät nutzlos. |
| Ein gewöhnlicher Switch-Port, kein Mirror | Nichts über andere Geräte. Die Zustandskarte erklärt, warum. |
| Jede Platzierung, Clients mit DoH oder DoT (sicheres DNS der Browser, Android Privates DNS, verschlüsselte DNS-Profile von Apple) | Nichts für diese Abfragen: Sie sind HTTPS oder TLS, kein reines DNS. DoT erscheint als `tcp/853`-Flusskante, aber sein Inhalt ist unsichtbar; DoH gar nicht. `dns_resolver_changed` (unten) ist blind für ein Gerät, das ganz auf eines davon gewechselt ist. |
| Jede Platzierung, ein Resolver auf einem anderen Port als 53 | Die Verbindung wird als DNS gezeigt, am Inhalt erkannt (4.11.0), aber ihre Namen werden nicht gelesen: DENIS liest Namen nur von UDP-Port 53 |

Braucht die Verkehrserfassung (`--flows`) oder eine Mirror-Schnittstelle, dieselbe Anforderung wie beim
[Ost-West-Verkehr](concepts.md#sichtbarkeit-was-von-wo-aus-gesehen-werden-kann). Entfernte Agenten werden mit
`--passive-dns` eingeschaltet.

## Wo Namen erscheinen

* **Neben einer Adresse**, überall dort, wo schon eine mit ihrem Netzwerkkontext erscheint (Geolokalisierung, Reverse-DNS):
  der Abschnitt *Netzwerkkontext* im Warnungsdialog und in der Ansicht Ereignisse, die *Letzten Verbindungen* im
  Gerätefenster (gelernte Baseline, Abschnitt Datenverkehr; vor 4.8.0 *Letzte Ziele* genannt) und der Abschnitt
  *Untersuchen*, sowie `talks-to`/`talked-to-by`/`contacted` in der API. Immer formuliert als **„nachgeschlagen als
  `vendor.example`“**, nie „ist `vendor.example`“ — eine Namenszeile verspricht nur, dass einem Gerät irgendwann *gesagt*
  wurde, der Name liege an dieser Adresse, nie, dass eine spätere Verbindung zu dieser Adresse *für* diesen Namen war.
  Adressen werden wiederverwendet und geteilt (ein CDN, ein Cloud-Load-Balancer), deshalb werden bis zu 3 Namen gezeigt,
  zuletzt nachgeschlagene zuerst.
* **In den Belegen der Warnung** für `new_destination`, `new_destination_v6`, `new_port`, `threat_list_match`,
  `threat_list_address`, `it_watch` und `segmentation_violation`: ein Feld `names` neben der Adresse, nur gefüllt, wenn
  passives DNS für genau dieses Paar (Gerät, Adresse) kürzlich etwas nachgeschlagen hat. Sonst wird es ganz weggelassen, sodass
  eine Installation mit ausgeschalteter Funktion — oder eine Warnung von vor dieser Funktion — genauso aussieht wie immer.
  `dns_resolver_changed` selbst (unten) enthält bewusst nie Namen: Die Regel handelt vom Resolver, und eine Stichprobe
  nachgeschlagener Namen in dieser einen Warnung würde Browserdaten ohne Erkennungswert exportieren.
* **Zustand** führt die Geräte auf, die DENIS als DNS-Server anderer Geräte behandelt (drei oder mehr Geräte bekamen Antworten von
  ihnen). Ihre eigenen Abfragen werden nicht aufgezeichnet, sehen Sie sich die Liste also an: Ein Gerät, das kein DNS-Server ist, sollte nicht darauf stehen.
* **Der eigene Block „Nachgeschlagene Namen“ im Gerätefenster (Abschnitt Datenverkehr)**: jeder für dieses eine Gerät
  aufgezeichnete Name, zuletzt gesehene zuerst, jeweils mit **kontaktiert** oder **nur nachgeschlagen** (siehe unten).
* **DENIS fragen und `GET /api/relationships/contacted?name=`** — die Domainsuche, unten.

## Die Domainsuche

Stellen Sie DENIS fragen eine Frage, die eine Domain nennt („hat irgendetwas mit evil.example gesprochen?“, „welche Geräte
haben vendor.example nachgeschlagen?“), und es führt dieselbe Suche aus, die die Adresssuche für eine IP oder ein CIDR
ausführt, nur nach dem Namen. Es akzeptiert:

* `example.com` — den Namen und alles darunter (Subdomains eingeschlossen);
* `*.example.com` — nur Namen *darunter*, nicht den bloßen Namen selbst;
* `=example.com` oder `"example.com"` — nur genau diesen Namen;
* eine eingefügte URL (`https://evil.example/path`) — ihren Host, die häufigste Art, eine einzufügen.

Wurde passives DNS nirgendwo eingeschaltet, was diese Konsole sehen kann, sagt DENIS fragen das deutlich („DENIS knows
only which names devices looked up where passive DNS is switched on … and it has not been on here. I can search for an IP
address instead“ — sinngemäß: DENIS kennt nachgeschlagene Namen nur dort, wo passives DNS an ist, hier war es nie an, ich
kann stattdessen nach einer IP-Adresse suchen), statt still nach nichts zu suchen.

**Nur nachgeschlagen oder kontaktiert ist die wichtigste Unterscheidung in der Antwort, und sie ist nicht kosmetisch.**
Browser laden Namen vorab, mit denen sie sich nie verbinden, und ein filternder Resolver antwortet `0.0.0.0` für einen
blockierten Namen — aufgezeichnet als „nachgeschlagen, blockiert“. Für die Suche nach einem Bedrohungsindikator ist „hat
eine bekannt schädliche Domain nachgeschlagen, sie aber nie erreicht“ trotzdem wissenswert: Das Gerät (oder etwas darauf) hat
es versucht. DENIS wird in seinem eigenen Prompt angewiesen, eine bloße Abfrage nie als Kontakt zu beschreiben.

Ist die Abdeckung unvollständig — passives DNS ist eine Einstellung je Collector —, vermerkt die Antwort, dass Namen nur auf
Collectors aufgezeichnet werden, die es eingeschaltet haben, sobald mindestens ein Standort, den Sie lesen können, es
ausgeschaltet hat.

## Die Warnung `dns_resolver_changed`

Ein Gerät erhält eine DNS-Antwort von einer Resolver-Adresse, die es noch nie benutzt hat, nachdem seine eigene
Resolver-Menge Zeit hatte, sich einzupendeln (während der normalen Lernphase still gelernt, gerechnet ab dem Zeitpunkt, als
passives DNS das Gerät erstmals sah — nicht ab dem ersten Erscheinen des Geräts —, sodass das Einschalten der Funktion nicht
sofort den schon bestehenden Resolver jedes Geräts bewertet). Sie bewertet nur die *Änderung*, nie, welchen Resolver ein
Gerät an sich nutzt: Ein Gerät, das immer dieselbe Adresse fragt, löst dafür nie eine Warnung aus.

Bewertung in Worten — Grundwert 40 Punkte für einen Resolver, den dieses Gerät nie benutzt hat, dann:

| der neue Resolver ist … | Punkte |
|---|---|
| eine öffentliche Adresse, die kein anderes Gerät in diesem Netzwerk verwendet | +25 |
| ein lokales Gerät, das weder das Gateway noch ein von Ihrem DHCP ausgegebener DNS-Server ist | +15 |
| ein bekannter öffentlicher Resolver (Google, Cloudflare, Quad9, OpenDNS und ähnliche) | −10 |
| der DNS-Server, den Ihr eigener DHCP-Server derzeit ausgibt (vermutlich nur eine Lease-Erneuerung) | −30 |
| schon von mindestens 3 anderen Geräten hier genutzt (ein etablierter Resolver) | −20 |

Eine Warnung je Gerät alle sechs Stunden. Ein weiterer neuer Resolver, den das Gerät in diesen sechs Stunden benutzt,
wird nicht vergessen (seit 4.10.1): Er wird gemeldet, wenn das Gerät ihn nach ihrem Ablauf wieder benutzt, und jeder
Resolver wird einmal gemeldet. Wechseln drei oder mehr Geräte innerhalb einer Stunde zum *selben* neuen Resolver,
werden alle aufgezeichnet, aber nur die ersten drei lösen eine Warnung aus — die übrigen erhalten den Hinweis, dass
dies nach einer bewussten netzwerkweiten Änderung aussieht, neben `dhcp_options_changed`. Das Auslösen dieser Regel
unterdrückt die passende Warnung `new_destination` auf Port 53 für zehn Minuten, sodass ein Resolver-Wechsel eine
Warnung erzeugt, nicht zwei plus einen überflüssigen zusammengefassten Vorfall.

*Typischer Fehlalarm:* Sie (oder der Benutzer) haben den DNS-Anbieter gewechselt, einen VPN-Client eingeschaltet oder den
Router ersetzt. Die Warnung sagt das deutlich in ihrem Text „Unbedenklich, wenn“, und wenn das passiert ist, ist nichts zu
tun. Sonst ist genau das die Art, wie Schadsoftware und DNS-Changer-Angriffe ein Gerät umleiten; prüfen Sie also seine
Netzwerkeinstellungen und installierte Software und ob der in der Warnung genannte Resolver tatsächlich Ihnen oder Ihrem
Provider gehört. Den vollständigen Eintrag finden Sie unter [Erkennungsregeln](detection-rules.md), und unter
[Vorfälle](incidents.md), wie er neben Rogue-DHCP-/RA-Aktivität in das Muster „jemand versucht, das Gateway oder der
DNS-Server des Netzwerks zu werden“ eingeht.

## Time-to-live und CNAME-Kette

Seit 4.10.0 sagt ein aufgezeichneter Name auch, im Detail seines Eintrags auf der Seite [Datenverkehr](traffic.md) und in den
[mit einer Warnung gespeicherten Verbindungen](alerting.md#die-verbindungen-hinter-einer-warnung):

* die **DNS-Gültigkeitsdauer**: wie viele Sekunden das Gerät die Antwort verwenden darf, bevor es erneut fragen muss. Es ist der
  kleinste Wert unter den Adresseinträgen der Antworten im neuesten 10-Sekunden-Fenster, in dem der Name beantwortet wurde.
  Ein Resolver, der aus seinem eigenen Cache antwortet, zählt herunter, sodass sich der Wert von Abfrage zu Abfrage
  unterscheidet; 0 ist ein echter Wert;
* die **CNAME-Kette**: die Namen, durch die die Antwort ging, in Reihenfolge. Die ersten vier werden behalten; bei mehr wird
  nach „…“ der letzte der ganzen Kette gezeigt.

**Nicht erfasst** (nie 0 oder „keine“) steht bei Namen, die vor 4.10.0 aufgezeichnet wurden, und bei Namen von einem
älteren Agenten. Der [Antwort-Cache](#grenzen-und-aufbewahrung) ändert keinen der beiden Werte: Eine wiederholte Antwort nennt
ihre eigene Time-to-live.

## Grenzen und Aufbewahrung

* Höchstens 1.024 Namen je Gerät, die ältesten und am seltensten wiederholten werden zuerst verdrängt — genug für rund
  2 Millionen Zeilen über 2.000 Geräte, eine handhabbare Größe.
* Erfassung, Spool und Aufnahme haben jeweils eine eigene Grenze (auf der Zustandsseite als aufgezeichnete, verdrängte und
  an jeder Stelle verworfene Zeilen sichtbar), in derselben Form wie die eigenen Grenzen des Ost-West-Verkehrs.
* Ein Gerät, das auch DNS für andere Geräte beantwortet (ein eigener Resolver), hat seine *eigenen* Namen von der
  Aufzeichnung ausgenommen — aufgezeichnet werden nur die Clients, für die es auflöst, nie der eigene Verkehr des Resolvers zu
  vorgelagerten Servern.
* Eine Antwort wird nur zusammen mit ihrer Abfrage geglaubt, und nur, wenn die Antwort an die Hardwareadresse gerichtet ist,
  von der die Abfrage kam, sodass ein Gerät im Netzwerk keine gefälschten Antworten für ein anderes einschleusen kann. Eine
  Abfrage und ihre Antwort, die auf verschiedenen Schnittstellen desselben DENIS gesehen werden (ein TAP mit einer
  Schnittstelle je Richtung), werden zugeordnet. Jeder Client kann höchstens 256 auf eine Antwort wartende Abfragen haben.
* Die antwortenden Resolver eines Standorts werden 24 Stunden nach ihrer letzten Antwort gemerkt (4.10.1), sodass ein
  Computer, der einmal für andere DNS beantwortet hat, nicht für immer von der Aufzeichnung ausgenommen bleibt.
* **Bedrohungslisten (4.5).** Ist passives DNS an, löst die Abfrage eines Namens, den eine Ihrer
  [Bedrohungslisten](threat-lists.md) enthält, [`threat_list_domain`](detection-rules.md) aus. Solange es eine Liste
  mit Namen gibt, hält DENIS im Speicher außerdem je Gerät zehn Minuten lang die Adressen, mit denen ihm geantwortet wurde
  (höchstens 128 je Gerät, 50.000 insgesamt; nie in die Datenbank geschrieben, nach einem Neustart weg), damit die Warnung als
  *Schätzung* sagen kann, für wie viele andere Namen das Gerät dieselbe Adresse bekommen hat. Ist passives DNS aus, gibt es
  nichts davon.
* **Antwort-Cache (4.9.0).** Ein Gerät, das innerhalb der Cache-Zeit dieselbe Antwort erneut erhält (dieselbe Nachricht, bis
  auf ihre Transaktions-ID und die Time-to-live der Antwort-Records), wird nicht erneut gelesen: Die beim ersten Mal gelesenen
  Namen, CNAME und Adressen werden verwendet. Die Antwort wird weiterhin ihrer Abfrage zugeordnet und genau wie ohne Cache
  aufgezeichnet, gezählt und bewertet; gespart wird nur das Lesen der Namen. Im Cache wird kein Urteil gehalten, sodass eine
  Aktualisierung der Bedrohungsliste, eine Regeländerung oder ein gelöschtes Gerät nie auf eine alte Antwort treffen.
  Einstellung: **Antwort-Cache-Zeit** in der Karte für passives DNS (Einstellungen → Erfassung), 0 = aus, 5 bis 3.600
  Sekunden, Standard 300; eine Änderung wirkt sofort und leert den Cache. Eine Antwort wird ab ihrem zweiten Auftreten behalten
  (beim ersten wird nur ein Fingerabdruck vermerkt, sodass sich nie wiederholende Antworten nichts extra kosten); jeder
  Erfassungsthread hält höchstens 8.192 Antworten und 2 MiB, plus eine feste Tabelle von 192 KiB. Auf dem Mac des
  Entwicklers gemessen (beste Vermutung für andere Rechner): Eine gefundene Antwort wird etwa ein Viertel schneller gelesen,
  und ein erstes Auftreten kostet etwa 4 % mehr, sodass der Gewinn höchstens etwa 2 % eines Erfassungsthreads beträgt, und
  nur dort, wo sich die meisten Antworten wiederholen. Der Zustand zeigt die gehaltenen Antworten und wie viele Abfragen
  gefunden wurden (`passive_dns.answer_cache`).
* Aufbewahrung: 1–90 Tage, Ihre Wahl, gedeckelt durch die allgemeine Aufbewahrung der Konsole. Wird stündlich bereinigt wie
  alles andere.
* **„Alle aufgezeichneten Namen löschen…“** (Administrator, mit Bestätigungsdialog) löscht sofort jeden aufgezeichneten
  Namen. Das *Ausschalten* der Funktion löscht **nichts** bereits Aufgezeichnetes — aus heißt „nicht mehr aufzeichnen“, die
  Löschschaltfläche heißt „vergessen“. Beides ist getrennt, damit ein kurzes Ausschalten, aus Versehen oder um die Sammlung
  zu pausieren, nie die Belege einer Untersuchung vernichtet.

## API

Die genauen Formen stehen in der [API](api.md): `GET/PUT /api/interfaces/passive-dns` (der Schalter und die
Aufbewahrung), `GET /api/assets/{id}/dns-names` (die eigenen Zeilen eines Geräts),
`GET /api/relationships/contacted?name=` (die Suche), `DELETE /api/dns-names` (die Löschschaltfläche) und das Feld `names`,
das `talks-to`/`talked-to-by`/`contacted` und die Baseline-Endpunkte alle mitführen.

## Servernamen und Webadressen sind ein eigener Schalter

Passives DNS ist die einzige Stelle, an der DENIS Namen **aufzeichnet**. Das Lesen des TLS-Servernamens einer Verbindung und
von Host und Pfad einer unverschlüsselten HTTP-Anfrage (4.5, für die
[Bedrohungslisten des Administrators](threat-lists.md#servernamen-und-webadressen-lesen-opt-in)) ist ein anderer, zweiter
Schalter (*Einstellungen -> Erfassung -> Netzwerkschnittstelle -> Erweitert -> Servernamen und Webadressen*;
`--capture-names` auf einem Agenten), standardmäßig aus, und er zeichnet selbst **nichts** auf: Die Namen werden mit Ihren
Listen verglichen und vergessen, er hat also keine Aufbewahrung und keine Schaltfläche „Alle löschen“. Seit 4.5.0 wird ein
Servername, der in einer Verbindung zu einer Adresse gelesen wird, die eine Adresswarnung einer Bedrohungsliste auslöst, in den
Verbindungsnachweis dieser Warnung kopiert, beschriftet mit *Beobachtete TLS-SNI* oder *Beobachteter HTTP-Host*; damit das
möglich ist, hält der Master die Namen 15 Minuten im Speicher, solange eine solche Liste geladen ist, speichert sie nie für
sich und hält nichts, solange keine geladen ist
([Bedrohungslisten](threat-lists.md#verbindungsnachweise-450)). In denselben Nachweisen ist ein Name aus passivem DNS als *Über DNS
zugeordnet (abgeleitet)* beschriftet. Das Ein- oder Ausschalten von passivem DNS ändert ihn nicht und umgekehrt. Der Hinweis,
der eine Verbindung mit einer gelisteten DNS-Antwort verknüpft, braucht passives DNS; die beiden Namensquellen brauchen
einander nicht.

## Ein Hinweis zu personenbezogenen Daten

In einem Heim- oder kleinen Büronetz sind die Websites und Dienste, die der Benutzer eines Geräts besucht, personenbezogene
Daten, nicht nur technische Metadaten — dieselbe Überlegung, die für das Zugriffsprotokoll eines Webproxys oder das
DNS-Protokoll eines Routers gilt. Passives DNS macht dieses Protokoll in DENIS verfügbar. Vergewissern Sie sich vor dem
Einschalten, dass dies dort, wo Sie es betreiben, zulässig ist und dass die Menschen, deren Geräte im Netzwerk sind, informiert
wurden, wie bei jeder anderen Überwachung, die Sie einführen. Die Aufbewahrung kurz zu halten und es auszuschalten (oder das
Aufgezeichnete zu löschen), wenn es nicht mehr gebraucht wird, sind die beiden einfachsten Wege, die Menge dieser Daten zu
begrenzen.

<!-- source-sha256: 958a90824a7ea8e8e30ef020d40f0ad762e005e8e46395bff9d8c607953fe4dc -->
