# Durchsetzung: Proxmox Virtual Environment (VE)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/proxmox.md).*

Status: **Experimentell.** Alles Folgende wurde aus der veröffentlichten API-Referenz von Proxmox VE gebaut und gegen einen nachgebildeten Proxmox-Cluster in den eigenen Tests von DENIS geprüft. Es wurde nie gegen einen echten Cluster ausgeführt. Nichts hier ist als auf Hardware validiert geführt.

Laborbetrieb: Die Gast-Isolierung (die Sperre, die vor 4.1 bestand) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Die in 4.1 neuen Aktionen (Datenflusssperre, Quarantäne, Link down) brauchen zusätzlich *Experimentelle Aktionen erlauben (Laborbetrieb)*. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für die Adressen auf der Schutzliste dieses Konnektors, für einen Gast, der eine solche Adresse hat, für einen Gast auf der Liste **Diese Gäste nie unter Quarantäne stellen** und für eine Adresse in einer offenen `arp_conflict`-Warnung (sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen), bevor irgendetwas gesendet wird. Das Aufheben wird aus diesen Gründen nie abgelehnt.

## Was DENIS auf einem Proxmox-Cluster tun kann

Ein Gast ist eine virtuelle Maschine (`qemu`) oder ein Container (`lxc`). Der alte Weg benennt ihn als `node/qemu/ID` oder `node/lxc/ID`. Die neuen Aktionen benennen ein Gerät nach seiner **Adresse**, und DENIS findet den Gast, dem sie gehört (siehe *Wie ein Gast gefunden wird*).

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (den Gast isolieren) | Die eigenen Firewall-Optionen des Gastes: `enable=1`, `policy_in=DROP`, `policy_out=DROP`. Die Optionen, wie sie waren, werden zuerst festgehalten und beim Ende der Aktion exakt zurückgesetzt. | Es trennt keine bereits offene Verbindung (siehe die Grenzen unten). Es schreibt nie eine Regel. |
| **Quarantäne** (Cluster-IP-Set) | Eine Adresse des Gastes, in ein **von Ihnen angelegtes Cluster-IP-Set** aufgenommen (Datacenter, Firewall, IPSet), mit einem Kommentar, der sie als die von DENIS markiert. Beim Ende der Aktion wieder entfernt. | Es legt das Set nie an und ändert es nie und **schreibt nie eine Erlaubnisregel**. Was ein Gast in Quarantäne erreichen darf, entscheiden Ihre eigenen Firewall-Regeln, die das Set verwenden (eine Sicherheitsgruppe oder Regeln auf Datacenter-Ebene). DENIS prüft sie nicht. |
| **Datenfluss sperren** (Sperrregel) | Eine `DROP`-Regel je Richtung in der Firewall des Gastes, dem ein Ende des Datenflusses gehört, an Position 0 eingefügt, für genau eine Quelle, ein Ziel, ein Protokoll und einen Port, im Kommentar `denis-<tag>-<id>` genannt. Zurückgelesen. | Nur mit dem Schalter je Instanz *DENIS darf auf diesem Proxmox Sperrregeln anlegen*. Nur sperren: Kein Codepfad baut eine Accept-Regel. Nie `any`, nie ein Netzwerk, nie ein Name. Es schaltet nie eine Firewall ein. Eine Regel trennt keine bereits offenen Verbindungen. |
| **Port deaktivieren** (Link down) | Die Netzwerkschnittstelle `netN` des Gastes bekommt `link_down=1`, wie das Ziehen des Steckers. Beim Ende der Aktion aus dem aktuellen Wert des Geräts zurückgesetzt, sodass eine Änderung, die jemand anderes an einer anderen Eigenschaft gemacht hat, erhalten bleibt. | Nur eine Netzwerkschnittstelle eines Gastes: nie ein Knoten oder seine Verwaltungsschnittstelle. Es fasst die anderen Eigenschaften des Geräts nicht an. |
| Sitzungen beenden | Nicht verfügbar: Proxmox hat keinen Aufruf, mit dem DENIS die Sitzungen eines Gastes beenden kann. | |

Jede Regel und jeder IP-Set-Eintrag, den DENIS anlegt, trägt `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` in seinem Kommentar. Text, den Sie als Begründung eingetippt haben, wird nie an den Proxmox gesendet. DENIS löscht nur Objekte, die seine eigene Eigentümermarkierung tragen. Eine Regel oder ein Eintrag mit einem Namen im DENIS-Stil, der die Markierung nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt.

## Wie ein Gast gefunden wird

Der Aktionsweg benennt ein Gerät nach seiner IP-Adresse (und der Hardwareadresse, wenn die Anfrage eine hat). DENIS liest `GET /cluster/resources?type=vm`, dann die Konfiguration jedes Gastes, der keine Vorlage ist (die Hardwareadresse und feste Adresse jeder `netN`, das cloud-init `ipconfigN`), und für einen laufenden Gast mit eingeschaltetem Agent das, was der Gastagent meldet (und für einen Container seine Schnittstellenliste). Es handelt nur, wenn **genau ein** Gast die Adresse hat:

* kein Gast hat sie: abgelehnt;
* mehr als ein Gast hat sie: abgelehnt, DENIS handelt an keinem;
* die Adresse und die Hardwareadresse gehören verschiedenen Gästen: abgelehnt;
* ein Gast, dessen Konfiguration DENIS nicht lesen kann: abgelehnt (er könnte der Besitzer sein);
* mehr als 400 Gäste: abgelehnt (zu viele, um nach Adresse zu suchen).

An einer Vorlage wird nie gehandelt. An einem Gast auf der Schutzliste wird nie gehandelt. An einem Gast, der eine Adresse von DENIS selbst, des Gateways, eines DNS- oder Verzeichnisservers oder eines geschützten Netzwerks hat, wird nie gehandelt, welche seiner Adressen auch genannt wurde.

**Live-Migration.** Ein Gast wechselt zwischen Knoten, und der API-Pfad enthält den Knoten. DENIS schlägt den Gast daher jedes Mal nach seiner ID nach und verwendet den Knoten, auf dem er **jetzt** ist, für die Änderung und für das Aufheben. Vor einem Aufheben prüft es, dass die Maschine hinter der ID noch die Hardwareadressen hat, die sie beim Planen der Aktion hatte: Wurde die ID von einer anderen Maschine wiederverwendet, fasst DENIS sie nicht an, und das Aufheben bleibt offen und laut. Ein nicht mehr existierender Gast hat nichts mehr wiederherzustellen, und das Aufheben sagt das.

## Einrichtung

1. **API-Token.** Legen Sie in Proxmox VE einen Benutzer für DENIS und ein **API-Token** dafür an (Datacenter, Permissions). Geben Sie dem Token eine Rolle mit nur dem, was DENIS braucht, auf dem Pfad `/vms` (oder auf einzelnen Gästen):
   * `VM.Audit`, um Gäste, ihre Konfiguration und ihre Firewall zu lesen,
   * `VM.Config.Network`, um die Firewall-Optionen und Regeln eines Gastes und den Link einer Netzwerkschnittstelle zu ändern (die alte Isolierung braucht es ebenfalls),
   * `VM.Monitor` (Proxmox 7) oder `VM.GuestAgent.Audit` (Proxmox 8), damit DENIS den Gastagent nach Adressen fragen kann (optional; ohne sie wird ein Gast nur über die Adressen in seiner Konfiguration gefunden) **[verify]**.
   Für das Quarantäne-IP-Set und für die Prüfungen, dass die Firewall an ist, braucht das Token außerdem `Sys.Audit` auf `/` (um die Cluster-Firewall-Optionen und die IP-Sets zu lesen) und `Sys.Modify` auf `/` (um ein IP-Set zu ändern). Proxmox hat für die Cluster-Firewall kein engeres Recht **[verify]**. Verwenden Sie die Quarantäne nicht, genügt `Sys.Audit` allein. Entfernen Sie den Haken bei *Privilege Separation* oder geben Sie dem Token selbst die Rolle.
2. **Konnektor-Einstellungen** unter *Netzwerk → Ausstattung* → **Proxmox VE** → **Hinzufügen…**: die **Basis-URL** (`https://<host>:8006`), der **Token-Benutzer** (`user@realm`, zum Beispiel `denis@pve`), die **Token-ID**, das **Token-Secret**, ob das **TLS-Zertifikat geprüft** werden soll (lassen Sie es angekreuzt; Proxmox liefert auf jedem Knoten ein selbstsigniertes Zertifikat, fügen Sie also die CA des Clusters, `/etc/pve/pve-root-ca.pem`, in *Fest hinterlegtes Zertifikat* ein, oder entfernen Sie den Haken im Labor) und *Diese Gäste nie unter Quarantäne stellen*: `100`, `qemu/100`, `pve1/100` oder `pve1/lxc/100`. Der Knoten in einem Eintrag ist nur eine Notiz für Sie: Die Nummer ist im Cluster eindeutig, und ein Gast, der auf einen anderen Knoten umgezogen ist, bleibt geschützt. **Setzen Sie den Gast, in dem DENIS selbst läuft, auf diese Liste.**
3. **Quarantäne-IP-Set (optional).** Legen Sie ein Cluster-IP-Set an (Datacenter, Firewall, IPSet) und **Ihre eigenen Regeln**, die es verwenden: zum Beispiel eine Sicherheitsgruppe, die erlaubt, was ein Gast in Quarantäne braucht (DHCP, DNS, NTP, einen Remediation-Server), und den Rest verwirft, in die Firewall der Gäste eingebunden, oder Datacenter-Regeln. DENIS legt diese nie an. Tragen Sie den Namen des Sets unter *Name des Quarantäne-IP-Sets* ein. Lassen Sie ihn leer, um die Quarantäne auszuschalten.
4. **Die Firewall muss an sein.** Proxmox wendet die Firewall-Einstellungen eines Gastes nur an, wenn die Firewall für das Datacenter (Datacenter, Firewall, Options), für den Knoten und für den Gast eingeschaltet ist, und eine Netzwerkschnittstelle wird nur gefiltert, wenn bei diesem Gerät *Firewall* angekreuzt ist. Für die neuen Aktionen prüft DENIS das und lehnt ab, wenn es nicht so ist (eine Datenflusssperre braucht auch die eigene Firewall des Gastes an; DENIS schaltet dafür nie eine Firewall ein). Die alte Isolierung prüft nicht, wie bisher: Sie setzt die eigenen Optionen des Gastes und nichts sonst.
5. **Datenflusssperren:** Kreuzen Sie *DENIS darf auf diesem Proxmox Sperrregeln anlegen* nur an, wenn Sie hinnehmen, dass DENIS Regeln in die Firewalls Ihrer Gäste schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Regel an; eine vorher angelegte wird beim Aufheben ihrer Aktion trotzdem entfernt. Ein Ändern braucht Ihr Passwort. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## Wie eine Datenflusssperre platziert wird

Eine Regel wird mit `pos=0` angelegt, sie ist also die erste Regel des Gastes. DENIS liest dann die Regeln des Gastes zurück: Ist die Regel nicht da, ist sie nicht wie geplant oder steht eine aktivierte Regel, die nicht die eigene von DENIS ist, davor, lehnt DENIS ab und entfernt sie wieder. Die Regel kommt auf den Gast, dem ein Ende des Datenflusses gehört: eine `out`-Regel auf den Gast der Quelle und eine `in`-Regel auf den Gast des Ziels (beide, wenn beide Gäste sind, bei Bedarf auf verschiedenen Knoten). Bei beiden Richtungen wird dasselbe für den umgekehrten Datenfluss getan. Ein Datenfluss, bei dem keines der Enden ein Gast dieses Proxmox ist, wird abgelehnt. Die Regeln einer Aktion heißen `denis-<tag>-<id>`, `-2`, `-3`, `-4`.

## Was verifiziert ist

Nur gegen den nachgebildeten Proxmox-Server in `src/nac_proxmox/connector/tests.rs`: das Finden des Gastes (eine feste Adresse, der Agent, ein Container, die Hardwareadresse, Mehrdeutigkeit, ein Widerspruch, ein nicht lesbarer Gast, ein verschwundener Gast, zu viele Gäste), die alte Isolierung mit denselben Aufrufen wie zuvor, Anlegen, Finden, Positionieren und Löschen einer Regel mit dem Digest (TCP, UDP und ICMP, Bereiche, beide Richtungen, zwei Gäste auf zwei Knoten), das IP-Set (Hinzufügen, ein fremder Eintrag, ein fehlendes Set, ein von einem Administrator übernommener Eintrag), der Link (ein qemu-Gerät und ein Container-Gerät, eine beim Aufheben erhaltene Änderung, eine ausstehende Änderung, die nicht zählt), die Ablehnungen wegen fehlender Zustimmung und Laborschalter, die Firewall-Prüfungen, verlorene und verworfene Antworten bei jedem Schreibvorgang (die Aktion ist *nicht bestätigt* und lässt sich noch aufheben), ein abgelehnter Schritt (kompensiert, nichts zurückgelassen, oder *teilweise angewendet* und noch aufhebbar), ein migrierender Gast, eine ID, die jetzt zu einer anderen Maschine gehört, ein gelöschter Gast, verwaiste Objekte, der Ablauf und dass die Secrets nie im Journal oder Audit-Protokoll erscheinen.

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `GET /cluster/resources?type=vm` listet jeden Gast auf, den das Token sehen darf, mit `node`, `vmid`, `type`, `status` und `template`.
* Die Konfiguration listet `netN` als `model=MAC,bridge=...,firewall=1,link_down=1` (qemu) oder `name=eth0,hwaddr=MAC,ip=A.B.C.D/N,...` (lxc), die cloud-init-Adressen als `ipconfigN` und trägt ein `digest`, das `PUT .../config` als Absicherung annimmt.
* `GET .../agent/network-get-interfaces` (qemu) und `GET .../lxc/{id}/interfaces` listen die Adressen eines laufenden Gastes auf.
* `POST .../firewall/rules` nimmt `pos=0` an; `GET .../firewall/rules` listet `pos`, `type`, `action`, `source`, `dest`, `proto`, `dport`, `enable` und `comment` auf; `DELETE .../firewall/rules/{pos}` nimmt `digest`. Ein Kommentar von bis zu 255 Zeichen wird angenommen.
* Die Firewall-Regel `proto` nimmt `tcp`, `udp`, `icmp` und für IPv6 `ipv6-icmp` an; `dport` nimmt `80` und `5000:5010` an.
* `GET /cluster/firewall/options` und `/nodes/{node}/firewall/options` sagen, ob die Firewall an ist; die Einstellung des Knotens ist standardmäßig an.
* `POST /cluster/firewall/ipset/{name}` mit `cidr` und `comment` und `DELETE .../ipset/{name}/{cidr}`; ein Eintrag behält den Kommentar.
* `link_down` ist bei beiden Gastarten eine Eigenschaft von `netN`, ein laufender qemu-Gast wendet sie sofort an, und `GET .../config?current=1` zeigt, was angewendet ist (DENIS zählt eine Änderung nur als erledigt, wenn beide Ansichten sie zeigen; lehnt Proxmox die Frage ab, vertraut es der Konfiguration).
* Ein Cluster-IP-Set filtert den Gastverkehr nur durch Regeln, die es verwenden, und welche Regeln den Verkehr eines Gastes erreichen, hängt von Ihrer Proxmox-Version und Firewall ab (iptables oder nftables).
* Eine neue Regel oder Richtlinie stoppt neue Verbindungen. Der Paketfilter nimmt Pakete in den Connection-Tracking-Zuständen `ESTABLISHED` und `RELATED` vor der Richtlinie an, sodass eine bereits offene Verbindung bestehen bleiben kann. Die API hat keinen Aufruf, der die Tracking-Tabelle eines Gastes leert. Das Zurücklesen bestätigt die gespeicherte Konfiguration; `pve-firewall` kompiliert den Regelsatz nach eigenem Zeitplan neu, und kein Aufruf bestätigt, dass er nachgezogen hat.
* Das Ändern der Firewall-Optionen oder einer Regel braucht nur `VM.Config.Network` auf dem Gast.

* `GET /nodes` listet die Knoten mit ihrem `status` auf (`online`, `offline` oder `unknown`; im API-Viewer dokumentiert, nicht auf einem Cluster geprüft).

## Grenzen

* Während ein Knoten des Clusters ausgefallen ist, können die Gäste darauf nicht gelesen werden. DENIS lässt sie nur dann aus, wenn der Cluster selbst den Knoten als offline meldet und genau ein lesbarer Gast die Adresse hat (seit 4.10.1); der Plan nennt den Knoten. Wenn kein lesbarer Gast die Adresse hat oder ein Gast aus einem anderen Grund nicht gelesen werden kann, lehnt er ab.

* Eine Adresse je Anfrage: IPv4 und IPv6 werden beide für Host-Aktionen und Datenflüsse angenommen.
* Datenverkehr zwischen zwei Gästen an derselben Bridge wird nur gefiltert, wenn die Firewall für beide an ist, und eine Regel auf dem einen deckt den anderen nicht ab.
* Die alte Isolierung setzt die Optionen des Gastes für alle seine Netzwerkschnittstellen; ob ein Gerät ohne Haken bei *Firewall* gefiltert wird, entscheidet Proxmox, und DENIS prüft es auf dem alten Weg nicht.
* Eine Datenflusssperre ist eine Gast-Firewallregel: Sie ändert nicht, was die Firewall des Knotens oder Datacenters tut.
* Sitzungen beenden ist nicht verfügbar.

## Zugangsdaten

Ein Proxmox-API-Token: *Token-Benutzer* und *Token-ID* (im Klartext) und das *Token-Secret*, nur im verschlüsselten Secret-Speicher (`nac.proxmox.token_secret`) gespeichert und als `Authorization: PVEAPIToken=user@realm!tokenid=secret` gesendet. Es wird nie in das Journal, das Audit-Protokoll oder eine Benachrichtigung geschrieben.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter, und für sie ändert sich nichts: dieselbe Gastadresse (`node/qemu/ID`), dieselben API-Aufrufe in derselben Reihenfolge (die Optionen lesen, schreiben, zurücklesen), dieselbe Journalzeile mit den Optionen, wie sie waren. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Der Verbindungstest prüft nur, dass die Konfiguration vollständig ist: Es gibt keine harmlose Anfrage, die keinen Gast nennt, daher wird der Cluster erst beim Planen einer Sperre kontaktiert. Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben. Geändert hat sich nur, wer den Datensatz schreibt: Die Journalzeile schreibt jetzt der Durchsetzungs-Orchestrator, der auch die Stundenobergrenze und den Notschalter anwendet und die Zeile mit der Konnektor-Instanz stempelt.

## Wo ist es angeschlossen (4.4)

Ist **Virtuelle Maschinen dieses Hosts lesen (nur lesend)** angekreuzt (bei einem neuen Konnektor angekreuzt; ein vor 4.4 angelegter Konnektor bleibt aus, bis Sie es ankreuzen), liest DENIS die virtuellen Maschinen und Container des Clusters und zeichnet jede unter den Host (Knoten), auf dem sie läuft, mit der Bridge ihrer Netzwerkschnittstelle als Port. Es werden nur `GET`-Anfragen gesendet, mit demselben Token, derselben Adresse und derselben Zertifikatseinstellung wie im Rest dieses Konnektors. Ein Token mit der Rolle PVEAuditor auf `/` (nur lesend) genügt. Belegkennzeichnungen:

* **dokumentiert** (geprüft am 2026-11-02): `GET /api2/json/cluster/resources?type=vm` und seine Felder `node`, `vmid`, `name`, `status`, `type` (`qemu` oder `lxc`) und `template`, aus dem generierten API-Schema-Client gelesen (die Seite des offiziellen API-Viewers war zu groß, um sie ganz zu lesen); der Antwortumschlag `{"data": ...}` und der Header `PVEAPIToken=user@realm!tokenid=secret` (Proxmox-Wiki); die Zeile der Netzwerkschnittstelle `netN: virtio=AA:BB:CC:DD:EE:FF,bridge=vmbr0,tag=10` und das cloud-init `ipconfigN: ip=10.1.2.3/24` (Proxmox-Handbuch `qm.conf`).
* **beste Vermutung** (nicht auf einem Cluster geprüft): die Container-Form `netN: name=eth0,bridge=vmbr0,hwaddr=...,ip=...` und dass `GET /api2/json/nodes/{node}/{qemu|lxc}/{vmid}/config` diesem Token darauf antwortet.
* **verifiziert**: noch nichts. Kein Proxmox-Cluster hat diese Aufrufe für DENIS beantwortet.

Grenzen und was ausgelassen wird:

* Höchstens 200 Gastkonfigurationen werden in einem Durchlauf gelesen, eine Anfrage zur Zeit, innerhalb einer Zeitgrenze; laufende Gäste kommen zuerst. Ist die Liste länger oder die Grenze erreicht, zählt die Lesung als teilweise: Nicht gelesene Gäste behalten, was zuvor gelesen wurde, und die Notizen des Konnektors sagen das.
* Vorlagen werden übersprungen. Ein gestoppter Gast wird aus seiner Konfiguration aufgeführt und als offline angezeigt.
* Eine Adresse wird nur angezeigt, wenn die Konfiguration eine feste enthält (`ip=` eines Containers, cloud-init `ipconfigN`). Der Gastagent wird nicht gefragt (ein Aufruf mehr je Gast, und seine Antwort wurde nicht geprüft). Der Name des Clusters wird ebenfalls nicht gelesen.
* Der Host hat keine bekannte Hardwareadresse, er erscheint daher als Kasten mit dem Namen des Knotens unter dem Kasten des Konnektors.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Name des Quarantäne-IP-Sets (optional)**: Das Cluster-IP-Set, das Sie für die Quarantäne angelegt haben (Datacenter, Firewall, IPSet). DENIS fügt ihm eine Gastadresse hinzu und nimmt sie wieder heraus, und sonst nichts: Was das Set erreichen darf, entscheiden Ihre eigenen Firewall-Regeln, die es verwenden. DENIS legt das Set nie an und schreibt nie eine Erlaubnisregel. Lassen Sie das Feld leer, um die Quarantäne auszuschalten.
- **DENIS darf auf diesem Proxmox Sperrregeln anlegen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine DROP-Regel in der Firewall des Gastes anlegen, dem ein Ende des Datenflusses gehört, an erster Stelle der Regeln dieses Gastes, mit dem Namen denis-... und dem Vermerk DENIS managed, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an. Es braucht die Proxmox-Firewall eingeschaltet für das Datacenter, den Knoten, den Gast und seine Netzwerkschnittstellen. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## 4.5.0: Prüfungen und Aufhebungen

* **Die Cluster-Adresse wird** im Datensatz der Aktion festgehalten (`base_url`). Ein Gast, den `/cluster/resources` nicht
  auflistet, ist nur dann verschwunden, wenn sein eigener Status auf dem Knoten, auf dem er war, „existiert nicht“ antwortet (404 oder das HTTP 500, das Proxmox
  dafür verwendet, während die eigene Gastliste dieses Knotens antwortet und die ID nicht mehr enthält; ein 500, während diese Liste unlesbar ist oder
  die ID noch enthält, ist eine Störung, kein Löschen); einer, den das Token nicht mehr
  sehen darf (403), oder einer hinter einem Konnektor, der auf eine andere Adresse gerichtet ist, lässt die Prüfung *unbekannt*, und das Aufheben wird
  mit einem Satz abgelehnt, der sagt warum.
* **Ein Aufheben findet den Gast nach seiner ID und einer festgehaltenen Hardwareadresse**: Eine seitdem hinzugefügte oder neu erzeugte
  Netzwerkschnittstelle lässt das Aufheben nicht mehr dauerhaft fehlschlagen; das Ergebnis sagt das. Plan und Anwenden behalten die exakte Prüfung.
* **Das Aufheben der Isolierung schaut zuerst.** Es setzt die alten Firewall-Optionen nur zurück, solange der Gast
  noch die Isolierung von DENIS hat (`enable=1`, `DROP`, `DROP`). Optionen, die jemand seitdem gesetzt hat, bleiben,
  wie sie sind, und das Ergebnis sagt das; DENIS schaltet nie eine Gast-Firewall aus, die jemand inzwischen
  eingeschaltet hat. Seit 4.10.1 bleibt die Aktion offen, solange einige davon noch so sind, wie DENIS sie gesetzt hat
  (unten).
* **Eine Netzwerkschnittstelle, deren Firewall nicht angekreuzt ist** (nach einer Isolierung hinzugefügt oder geändert), lässt die Aktion mit
  einem Hinweis aktiv: Datenverkehr darüber wird nicht gefiltert.
* **Eine Quarantäne eines Gastes, die nichts filtert** (Firewall des Gastes oder des Knotens aus oder eine
  Netzwerkschnittstelle ohne Häkchen), wird im Plan als Warnung angezeigt. Der Eintrag wird angelegt, und die Aktion ist
  *nicht bestätigt*, bis die Firewall an ist.
* **Die Quarantäne per IP-Set folgt der Adresse.** Der Eintrag ist die Adresse des Gastes zum Zeitpunkt der Sperre. Zeigt
  die Konfiguration oder der Agent des Gastes, dass er diese Adresse nicht mehr hat, bleibt die Aktion mit einem Hinweis aktiv;
  der Eintrag kann nun eine andere Maschine treffen. Heben Sie sie auf und stellen Sie den Gast erneut unter Quarantäne.

## 4.6.2: nicht gesetzte Optionen, umbenannte Sets und eine halbe Sperre

Aus dem Code dokumentiert; ein Laborlauf klärt, was eine nicht gesetzte eingehende Richtlinie auf einem Gast bedeutet.

* Der Plan hält fest, welche Firewall-Optionen der Gast nicht gesetzt hatte; das Aufheben setzt diese wieder als nicht gesetzt (das `delete`
  der API), nie als ACCEPT. Eine vor 4.6.2 angelegte Zeile wird wie zuvor wiederhergestellt.
* Ein Quarantäne-IP-Set, das unter seinem Namen nicht aufgeführt ist (umbenannt oder gelöscht), ist „nicht feststellbar“: Das Aufheben entfernt nichts,
  und die Aktion bleibt offen. Eine IP-Set-Liste oder Eintragsliste, die keine Liste ist, ist ein Fehler, nie „kein solches Set“.
* Eine Datenflusssperre, bei der eine Regel fehlt, deaktiviert, bearbeitet oder nach unten geschoben ist, während eine andere Regel von DENIS noch da ist, und eine
  Isolierung, bei der eine DROP-Richtlinie übrig ist, während die Firewall an ist, oder bei der die DROP-Richtlinien erhalten sind, während die Firewall des Gastes
  ausgeschaltet wurde (sie wirken wieder, sobald sie eingeschaltet wird), sind Abweichungen, nie „verschwunden“.
* Kann DENIS seinen eigenen Aktionsdatensatz nicht lesen, lehnen die Prüfungen „bereits gehalten“ ab.

## 4.10.1: eigene Regeln des Gastes und später geänderte Optionen

Aus dem Code dokumentiert; nicht auf einem echten Cluster ausprobiert.

* **Ein Gast mit eigenen aktivierten Firewall-Regeln, die Verkehr durchlassen, kann nicht isoliert werden.** Proxmox
  wendet eine Regel vor der Richtlinie an, sodass eine `ACCEPT`-Regel oder eine Sicherheitsgruppe weiterhin Verkehr
  durch die Isolierung ließe. Der Plan wird abgelehnt, listet die Regeln auf und ändert am Gast nichts. Schalten Sie
  die Regeln in Proxmox aus, und planen Sie erneut.
* **Die Prüfung fragt, ob die Sperre wirkt, nicht nur, ob die Einstellungen von DENIS da sind.** Eine Isolierung oder Datenflusssperre ist eine Abweichung, wenn die Firewall für das Rechenzentrum, den Knoten, den Gast (Datenflusssperre) oder ein Netzwerkgerät ausgeschaltet wurde (beides auch bei einer Quarantäne), und eine Isolierung auch, wenn seither eine Regel hinzukam, die Verkehr durchlässt.
* **Jemand hat nur einige der Optionen geändert, die DENIS gesetzt hat** (*Firewall*, *Input Policy*, *Output
  Policy*), zum Beispiel die Firewall des Gastes ausgeschaltet und die beiden `DROP`-Richtlinien stehen lassen. Das
  Aufheben lässt sie alle, nennt die, die noch so sind, wie DENIS sie gesetzt hat, und die Aktion bleibt offen; die
  regelmäßige Prüfung meldet es als Abweichung. Setzen Sie die Optionen in Proxmox VE so, wie Sie sie wollen, und
  heben Sie die Aktion erneut auf: Sie schließt, sobald nichts mehr übrig ist, was DENIS gesetzt hat. Ist das, was
  übrig ist, was Sie wollen, wählen Sie *Von Hand gelöst …* und bestätigen Sie, dass Sie es übernehmen
  ([Durchsetzung](../enforcement.md)).
* **Jemand hat alle geändert**: Die Optionen gehören dieser Person, das Aufheben lässt sie, sagt das und schließt, wie
  zuvor.

<!-- source-sha256: e14c9d7e0da4f018a6fdb9d4f0937bea1d986e4b1fa63021ea1a125ff2168de7 -->
