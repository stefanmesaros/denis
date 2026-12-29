# Durchsetzung: Microsoft Hyper-V

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/hyperv.md).*

Status: **Experimentell.** Alles Folgende wurde aus der Hyper-V-PowerShell-Referenz und dem WS-Management-Übertragungsformat gebaut und gegen einen nachgebildeten WinRM-Server in den eigenen Tests von DENIS geprüft, der die Skripte interpretiert, die DENIS sendet. Es wurde nie gegen einen echten Hyper-V-Host ausgeführt. Nichts hier ist als auf Hardware validiert geführt.

Laborbetrieb: Die VM-Isolierung (die Sperre, die vor 4.1 bestand) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Die in 4.1 neuen Aktionen (Datenflusssperre, Quarantäne-VLAN, Trennen) brauchen zusätzlich *Experimentelle Aktionen erlauben (Laborbetrieb)*. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für die Adressen auf der Schutzliste dieses Konnektors, für eine VM, die eine solche Adresse hat, für die eigene Adresse des Hyper-V-Hosts, für eine VM auf der Liste **Diese VM-Namen nie unter Quarantäne stellen** (nach Name oder nach ID) und für eine Adresse in einer offenen `arp_conflict`-Warnung (sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen), bevor irgendetwas gesendet wird. Das Aufheben wird aus diesen Gründen nie abgelehnt.

## Was DENIS auf einem Hyper-V-Host tun kann

Der alte Weg benennt eine VM nach ihrem **Namen**. Die neuen Aktionen benennen ein Gerät nach seiner **Adresse** (die VM, der sie gehört, wird gesucht) oder, bei den Aktionen an einem virtuellen Netzwerkadapter, nach der **ID** der VM und dem Namen des Adapters als `<VM id>/<adapter name>`. Jeder Schreibvorgang auf dem neuen Weg spricht die VM über ihre ID an (`Get-VM -Id`), nie über ihren Namen.

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (die VM isolieren) | Zwei Port-ACLs mit `Add-VMNetworkAdapterAcl`: alles IPv4 sperren (`0.0.0.0/0`) und alles IPv6 sperren (`::/0`), in beide Richtungen. Wieder entfernt mit `Remove-VMNetworkAdapterAcl` mit genau diesen Parametern. | Es ändert oder sortiert keine andere ACL um: Die ACLs, die die VM vorher hatte, bleiben unangetastet und sind das, was übrig ist, wenn die Aktion endet. |
| **Quarantäne** (Access-VLAN) | Ein virtueller Netzwerkadapter wird in das **von Ihnen gebaute Quarantäne-VLAN** gesetzt: `Set-VMNetworkAdapterVlan -Access -VlanId <n>`. Der vorherige Modus des Adapters (untagged oder access und seine VLAN-ID) wird festgehalten und exakt zurückgesetzt. | Es legt nie ein VLAN, einen DHCP-Bereich, ein Gateway oder eine ACL an und **schreibt nie eine Erlaubnis-ACL**. Was das VLAN erreichen darf, entscheidet Ihr eigenes Netzwerk. Ein Gerät mit statischer Adresse verliert die Verbindung, bis das VLAN wiederhergestellt ist. |
| **Datenfluss sperren** (Sperr-ACL) | Eine erweiterte ACL je Richtung mit `Add-VMNetworkAdapterExtendedAcl`, Aktion `Deny`, auf der VM, der ein Ende des Datenflusses gehört: eine lokale und eine entfernte Adresse, Protokoll und Port, ein Gewicht aus dem von DENIS reservierten Band, nicht zustandsbehaftet. Zurückgelesen. | Nur mit dem Schalter je Instanz *DENIS darf auf diesem Hyper-V-Host Sperrregeln anlegen*. Nur sperren: Kein Codepfad baut eine Erlaubnis-ACL. Nie `any`, nie ein Netzwerk, nie ein Name. Eine ACL hat keinen Namen und keinen Kommentar, daher ist die Eigentümermarkierung das Gewicht und die exakten Felder (siehe unten). |
| **Port deaktivieren** (Trennen) | `Disconnect-VMNetworkAdapter` für einen virtuellen Netzwerkadapter. Der vorherige Switch-Name wird festgehalten; `Connect-VMNetworkAdapter -SwitchName` stellt ihn wieder her. | Nur ein virtueller Netzwerkadapter einer VM: nie eine Netzwerkschnittstelle des Hosts und nie ein Adapter des Verwaltungsbetriebssystems. Es fasst die VLAN- oder ACL-Einstellungen des Adapters nicht an. |
| Sitzungen beenden | Nicht verfügbar: Hyper-V hat keinen Aufruf, mit dem DENIS die Sitzungen einer VM beenden kann. | |

## Das Gewicht der Fluss-ACL ist ihre Eigentümermarkierung

Eine erweiterte ACL hat keinen Namen und keinen Kommentar, daher kann DENIS seine Eigentümermarkierung nicht hineinschreiben. DENIS **reserviert deshalb die Gewichte 60000 bis 64999**: Die ACL, die es für die Journalzeile `n` anlegt, hat das Gewicht `60000 + (n mod 5000)`. Es identifiziert die ACL anhand ihrer **exakten Felder** (Richtung, Aktion, lokale und entfernte Adresse, Protokoll, lokaler und entfernter Port, Gewicht), liest sie zurück und entfernt sie nur anhand genau dieser Felder. Eine ACL von Ihnen wird nie angefasst.

* Eine VM, die bereits eine ACL mit einem Gewicht von 60000 bis 64999 hat, für die keine aktive DENIS-Aktion zuständig ist, wird abgelehnt (*„Those weights are reserved for DENIS“*). Geben Sie Ihren eigenen ACLs ein anderes Gewicht.
* Eine VM, die eine eigene ACL mit einem Gewicht von 65000 oder mehr hat, wird ebenfalls abgelehnt: Hyper-V kann sie vor der Sperr-ACL von DENIS auswerten **[verify]**. Halten Sie Ihre eigenen ACLs unter 60000.
* Eine Sperr-ACL im Band, für die keine aktive Aktion zuständig ist, ist ein **verwaistes Objekt**, wenn die eigenen Datensätze von DENIS, auch die beendeten, zeigen, dass eine Datenflusssperre sie auf dieser VM zwischen diesen zwei Enden angelegt hat (4.10.1): Der Abgleichjob listet sie auf, und ein Administrator kann sie entfernen, anhand ihrer exakten Felder. Eine ACL im Band, für die kein Datensatz zuständig ist (nach einem verlorenen Datensatz, oder eine, der ein Administrator ein solches Gewicht gegeben hat), wird nicht aufgelistet und nicht entfernt: Entfernen Sie sie in Hyper-V.
* Ein Gerät, das die neue ACL mit einem anderen Gewicht speichert, als DENIS gesendet hat, wird durch das Zurücklesen erkannt: Die Aktion schlägt fehl, und DENIS entfernt die ACL anhand der Felder, die das Gerät angezeigt hat.
* **Lassen Sie nur eine DENIS-Installation einen Hyper-V-Host verwalten.** Der Bereich und die Nummern sind in jeder Installation gleich, sodass ein zweites DENIS eine VM ablehnt, die ACLs des ersten trägt.

## Wie eine VM gefunden wird

Der Aktionsweg benennt ein Gerät nach seiner IP-Adresse (und der Hardwareadresse, wenn die Anfrage eine hat). DENIS liest `Get-VM | Get-VMNetworkAdapter` und handelt nur, wenn **genau eine** VM die Adresse hat:

* keine VM hat sie: abgelehnt. Die Adressen kommen aus den Integrationsdiensten einer laufenden VM, sodass eine ausgeschaltete VM oder eine ohne Integrationsdienste keine hat **[verify]**; die Hardwareadresse ist immer bekannt;
* mehr als eine VM hat sie: abgelehnt, DENIS handelt an keiner;
* die Adresse und die Hardwareadresse gehören verschiedenen VMs: abgelehnt;
* mehr als 2000 Netzwerkadapter: abgelehnt (zu viele, um nach Adresse zu suchen).

An einer VM, die eine Adresse von DENIS selbst, des Gateways, eines DNS- oder Verzeichnisservers oder eines geschützten Netzwerks oder die eigene Adresse des Hyper-V-Hosts hat, wird nie gehandelt, welche ihrer Adressen auch genannt wurde.

**Identität.** Jeder Schreibvorgang benennt die VM über ihre ID. Vor einem Aufheben prüft DENIS, dass die VM hinter der ID noch die Hardwareadressen hat, die sie beim Planen der Aktion hatte: Gehört die ID jetzt zu einer anderen Maschine, fasst DENIS sie nicht an, und das Aufheben bleibt offen und laut. Eine nicht mehr existierende VM hat nichts mehr wiederherzustellen, und das Aufheben sagt das. Eine Umbenennung spielt keine Rolle.

**Live-Migration und Cluster.** Ein Konnektor erreicht einen Host. Eine VM, die auf einen anderen Host oder einen Clusterknoten gewechselt ist, wird auf diesem Host nicht über die ID gefunden: Die Aktion wird abgelehnt, und ein Aufheben einer Aktion, deren VM von diesem Host verschwunden ist, hat nichts wiederherzustellen und schließt. Für einen Failovercluster fügen Sie einen Konnektor je Host hinzu und setzen die wandernden VMs auf die Schutzliste oder nehmen die Ablehnungen hin.

## Einrichtung

1. **WinRM.** Aktivieren Sie WinRM auf dem Hyper-V-Host, über **HTTPS** (Port 5986). **DENIS spricht nur die WinRM-Basic-Authentifizierung**, nicht NTLM oder Kerberos: Aktivieren Sie sie auf dem Host (`Set-Item WSMan:\localhost\Service\Auth\Basic $true`). HTTP (5985) funktioniert nur, wenn der Host `AllowUnencrypted` gesondert zugelassen hat, was das Passwort bei jeder Aktion im Klartext senden würde: Tun Sie das nicht. Kerberos und NTLM sind langfristig die richtige Antwort und eine bekannte Grenze dieses Konnektors.
2. **Ein Windows-Konto für DENIS**, das VM-Netzwerkadapter verwalten kann: ein Mitglied der Hyper-V-Administratoren oder ein enger delegiertes Konto, das VMs und ihre Netzwerkadapter lesen und deren Port-ACLs, erweiterte ACLs, VLAN-Einstellungen und Verbindungen schreiben darf (`Get-VM`, `Get-VMNetworkAdapter*`, `Add/Remove-VMNetworkAdapterAcl`, `Add/Remove-VMNetworkAdapterExtendedAcl`, `Set-VMNetworkAdapterVlan`, `Disconnect/Connect-VMNetworkAdapter`). Bei Basic-Authentifizierung muss dies ein **lokales** Konto auf dem Host sein oder ein Domänenkonto, das der Host für Basic annimmt **[verify]**.
3. **Konnektor-Einstellungen** unter *Netzwerk → Ausstattung* → **Microsoft Hyper-V** → **Hinzufügen…**: der **WinRM-Host**, der **Port**, der **Benutzername** (zum Beispiel `Administrator`), das **Passwort**, ob **HTTPS verwendet** wird, ob das **TLS-Zertifikat geprüft** wird (ein selbstsigniertes Zertifikat des WinRM-Listeners ist der übliche Fall: Fügen Sie es als PEM in *Fest hinterlegtes Zertifikat* ein und lassen Sie die Prüfung angehakt) und *Diese VM-Namen nie unter Quarantäne stellen*: Namen, wie Hyper-V sie anzeigt, oder VM-IDs. **Setzen Sie die VM, in der DENIS selbst läuft, und jede Router- oder Firewall-VM auf diese Liste.**
4. **Quarantäne-VLAN (optional).** Bauen Sie das VLAN selbst, mit seinem DHCP-Bereich, Gateway und ACLs: Erlauben Sie, was eine VM in Quarantäne braucht (DHCP, DNS, NTP, einen Remediation-Server), und sperren Sie den Rest. DENIS legt nichts davon an. Tragen Sie seine ID (1 bis 4094) unter *Quarantäne-VLAN-ID* ein. Lassen Sie das Feld leer, um die Quarantäne auszuschalten. Der virtuelle Switch muss dieses VLAN auf seinem externen Port führen.
5. **Datenflusssperren:** Kreuzen Sie *DENIS darf auf diesem Hyper-V-Host Sperrregeln anlegen* nur an, wenn Sie hinnehmen, dass DENIS ACLs auf Ihren VMs schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine ACL an; eine vorher angelegte wird beim Aufheben ihrer Aktion trotzdem entfernt. Ein Ändern braucht Ihr Passwort. Eine falsche Sperr-ACL kann Datenverkehr abschneiden.

## Ablehnungen, die die VM und den Host schützen

* Quarantäne und Trennen lehnen einen Adapter ab, der **nicht** mit einem Switch **verbunden** ist (es gibt nichts zu tun), und eine Quarantäne lehnt einen Adapter ab, der ein **Trunk** ist oder ein **privates VLAN** verwendet (er gehört zu einer VM, die mehrere Netzwerke führt), und einen, der bereits im Quarantäne-VLAN ist.
* Ein Aufheben verschiebt nie ein VLAN oder einen Switch, den jemand anderes geändert hat: Ist der Adapter nicht in dem Zustand, in dem DENIS ihn verlassen hat (ein drittes VLAN, ein anderer Switch), ist die Änderung von DENIS nicht mehr da. DENIS lässt den Adapter, wie er ist, sagt das und schließt die Aktion. Hat ihn schon jemand zurückgesetzt, schließt das Aufheben nur den Datensatz. Ein Adapter, der noch das VLAN von DENIS hat, jetzt aber an einem anderen virtuellen Switch hängt, bleibt ebenfalls, wie er ist, und das Aufheben wird abgelehnt und sagt das (4.10.1): Das frühere VLAN gehört zum früheren Switch. Ein Switch, der nur umbenannt wurde, wird an seiner Id erkannt, und das VLAN wird zurückgesetzt; bei einer vor 4.10.1 gesetzten Quarantäne, oder wenn der Host die Id nicht meldet, wird nur der Name verglichen.
* Nur eine DENIS-Aktion zur Zeit hält einen virtuellen Netzwerkadapter.

## Was verifiziert ist

Nur gegen den nachgebildeten WinRM-Server in `src/nac_hyperv/connector/tests.rs` (die SOAP-Umschläge sind echt, das PowerShell wird interpretiert): das Finden der VM (eine Adresse, eine Hardwareadresse, Mehrdeutigkeit, ein Widerspruch, eine nicht lesbare Liste), die alte Isolierung mit denselben Cmdlets wie zuvor, die über die ID adressierte Isolierung, das VLAN und das Trennen mit exakter Wiederherstellung (untagged, access), die erweiterte ACL (Anlegen, Identifizieren anhand exakter Felder, Entfernen, beide Richtungen, zwei VMs), das Gewichtsband und die Liste verwaister Objekte, die Ablehnungen wegen fehlender Zustimmung und Laborschalter, verlorene und verworfene Antworten (ein Befehl, der nie seinen beendeten Zustand erreicht, ist *nicht bestätigt* und lässt sich noch aufheben), ein abgelehntes Cmdlet (kompensiert, nichts zurückgelassen, oder *teilweise angewendet* und noch aufhebbar), eine ersetzte oder verschwundene VM, ein VLAN oder Switch, den jemand anderes geändert hat, verwaiste Objekte, der Ablauf und dass das Passwort nie im Journal oder Audit-Protokoll erscheint.

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `Get-VM -Id '<guid>' | Add-VMNetworkAdapterAcl ...` (die VM aus der Pipeline) verhält sich wie `-VMName`, und ohne genannten Adapter gelten die ACLs für jeden Netzwerkadapter der VM. (Das alte Modul nahm einen Adapter je VM an.)
* `Get-VMNetworkAdapter` meldet `VMId`, `VMName`, `Name`, `Id`, `MacAddress`, `SwitchName`, `SwitchId` (beste Vermutung: dieselbe Id, nachdem der Switch umbenannt wurde), `Connected` und `IPAddresses`; `IPAddresses` ist nur für eine laufende VM mit Integrationsdiensten ausgefüllt.
* `Add-VMNetworkAdapterExtendedAcl` nimmt `-Action Deny -Direction Inbound|Outbound -LocalIPAddress -RemoteIPAddress -Protocol -LocalPort -RemotePort -Weight -Stateful` an, und `Remove-VMNetworkAdapterExtendedAcl` mit denselben Parametern entfernt genau diese ACL. Eine ACL mit dem **höheren Gewicht wird zuerst ausgewertet**. `Get-VMNetworkAdapterExtendedAcl` meldet die Felder zurück und schreibt „any“ als `*` oder lässt es leer.
* `Set-VMNetworkAdapterVlan -Access -VlanId` und `-Untagged` setzen einen Adapter wieder so, wie er war; `Get-VMNetworkAdapterVlan` meldet `OperationMode`, `AccessVlanId`, `NativeVlanId` und die erlaubte Liste.
* `Disconnect-VMNetworkAdapter` behält die VLAN- und ACL-Einstellungen des Adapters, und `Connect-VMNetworkAdapter -SwitchName` verbindet ihn wieder.
* Eine neue ACL oder ein neues VLAN stoppt neuen Datenverkehr des Adapters. **Ob eine ACL eine bereits offene Verbindung trennt, ist nicht verifiziert.** Von der ACL wird erwartet, dass sie das nächste Paket verwirft, das eine Seite sendet, weil der Switch jedes Paket des Ports sieht und eine einfache ACL keine Ausnahme „allow established“ hat, aber das wurde nicht ausprobiert, und es kann sich je nach Windows-Server-Version und anderen Switch-Erweiterungen auf dem Host unterscheiden. Das Zurücklesen bestätigt, was die Cmdlets melden; nichts bestätigt, dass der kompilierte Filterzustand des Switches nachgezogen hat.
* Ein Befehl, der nach fünf kurzen Abfragen noch läuft, ist ein unbekannter Ausgang, nie ein Fehlschlag: Er kann auf dem Host noch fertig werden.

## Grenzen

* Ein Host je Konnektor; eine gewanderte VM wird abgelehnt.
* IPv4 und IPv6 werden beide für Host-Aktionen und Datenflüsse angenommen.
* Datenverkehr zwischen zwei VMs auf demselben Host-Switch wird durch eine ACL auf der VM gefiltert, der das Ende gehört; DENIS setzt eine ACL auf jedes Ende, das eine VM dieses Hosts ist.
* Die alte Isolierung gilt für die VM als Ganzes; die Quarantäne und das Trennen für einen Adapter.
* Sitzungen beenden ist nicht verfügbar.

## Zugangsdaten

Das WinRM-Passwort wird nur im verschlüsselten Secret-Speicher (`nac.hyperv.password`) gespeichert und als HTTP-Basic-Zugangsdatum der WinRM-Anfrage gesendet. Es wird nie in das Journal, das Audit-Protokoll oder eine Benachrichtigung geschrieben.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter: derselbe VM-Name als Ziel und dieselben Cmdlets (die ACL-Liste lesen, beide Einträge in einem Skript hinzufügen, zurücklesen). Seit 4.6.2 löst der alte Weg den Namen auf die eine VM auf, die ihn hat (zwei VMs mit einem Namen werden abgelehnt), hält die ID dieser VM bei der Sperre fest und adressiert die Schreibvorgänge, das Zurücklesen und das Aufheben über diese ID (`Get-VM -Id`): Eine später umbenannte VM oder eine andere VM, die ihren alten Namen bekommt, lässt das Aufheben nicht eine andere Maschine erreichen. Eine vor 4.6.2 festgehaltene Sperre hat keine ID; ihr Aufheben geht über den Namen und wird abgelehnt, solange zwei VMs diesen Namen haben. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Der Verbindungstest prüft nur, dass die Konfiguration vollständig ist: Es gibt keine harmlose WinRM-Anfrage, die keine VM nennt, daher wird der Host erst beim Planen einer Sperre kontaktiert. Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben. Geändert hat sich nur, wer den Datensatz schreibt: Die Journalzeile schreibt jetzt der Durchsetzungs-Orchestrator, der auch die Stundenobergrenze und den Notschalter anwendet und die Zeile mit der Konnektor-Instanz stempelt.

## Wo ist es angeschlossen (4.4)

Ist **Virtuelle Maschinen dieses Hosts lesen (nur lesend)** angekreuzt (bei einem neuen Konnektor angekreuzt; ein vor 4.4 angelegter Konnektor bleibt aus, bis Sie es ankreuzen), führt DENIS einen festen, nur lesenden PowerShell-Befehl über den eigenen WinRM-Kanal dieses Konnektors aus (gleicher Host, Benutzer, Passwort, HTTPS-Regel und Ausgangsrichtlinie) und zeichnet jede virtuelle Maschine unter den Host, mit dem virtuellen Switch jedes Netzwerkadapters als Port und seinem VLAN, wenn es ein einzelnes Access-VLAN ist. Der Befehl enthält kein schreibendes Cmdlet und keinen Text von einem Benutzer oder Gerät. Ein Konto, das `Get-VM` und `Get-VMNetworkAdapter` ausführen darf (die Gruppe der Hyper-V-Administratoren oder ein delegiertes Leserecht), genügt. Belegkennzeichnungen:

* **dokumentiert** (geprüft am 2026-11-02, Microsoft Learn, Get-VMNetworkAdapter): die Pipeline `Get-VM | Get-VMNetworkAdapter` (die VM wird aus der Pipeline angenommen) und `ConvertTo-Json`.
* **beste Vermutung** (die Learn-Seite listet die Ausgabeeigenschaften nicht auf; die früheren Skripte des Konnektors verlassen sich auf dieselben Namen): `VMId`, `VMName`, `Name`, `MacAddress` als 12 Hexadezimalziffern ohne Trennzeichen, `SwitchName`, `Connected`, `IPAddresses`, `VlanSetting.OperationMode` und `VlanSetting.AccessVlanId` sowie der `State` der VM. Dass `ConvertTo-Json` für ein Element ein Objekt und kein Array schreibt: Der Befehl verpackt die Liste in ein Objekt, und der Parser nimmt beides an.
* **verifiziert**: noch nichts. Kein Hyper-V-Host hat diesen Befehl für DENIS beantwortet.

Grenzen und was ausgelassen wird:

* Höchstens 2000 Adapter, eine Antwort von höchstens 8 MB, jeder Text gekürzt. Alle 5 Minuten gelesen. Eine längere Liste macht die Lesung teilweise (was nicht gelesen wurde, behält, was zuvor gelesen wurde).
* Nur der Host, mit dem dieser Konnektor spricht: Eine VM auf einem anderen Clusterknoten wird nicht gesehen, und der Cluster wird nicht gelesen.
* Eine Adresse wird nur für eine laufende VM mit Integrationsdiensten angezeigt, nur eine IPv4-Adresse, die nicht link-local ist; eine VM ohne Integrationsdienste zeigt keine. Ein Adapter, der noch keine Hardwareadresse hat (dynamisch, VM nie gestartet), wird ausgelassen.
* Ein Trunk-, Private-VLAN- oder Untagged-Adapter zeigt kein VLAN. Die eigenen Adapter des Verwaltungsbetriebssystems werden nicht gelesen.
* Der Host hat keine bekannte Hardwareadresse; er erscheint als Kasten mit dem Namen des Hosts (`COMPUTERNAME`).

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Diese VM-Namen nie unter Quarantäne stellen**: VM-Namen, wie Hyper-V sie anzeigt, oder VM-IDs. Setzen Sie die VM, in der DENIS selbst läuft, und jede Router- oder Firewall-VM auf diese Liste.
- **Quarantäne-VLAN-ID (optional)**: Das VLAN, das Sie für die Quarantäne gebaut haben (1 bis 4094), mit eigenem DHCP, Gateway und ACLs. DENIS verschiebt einen virtuellen Netzwerkadapter hinein und zurück, und sonst nichts: Was das VLAN erreichen darf, entscheidet Ihr eigenes Netzwerk. DENIS legt nie eine Erlaubnis-ACL an. Lassen Sie das Feld leer, um die Quarantäne auszuschalten.
- **DENIS darf auf diesem Hyper-V-Host Sperrregeln anlegen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Sperr-ACL auf der VM anlegen, der ein Ende des Datenflusses gehört, mit einem Gewicht von 60000 bis 64999, das DENIS reserviert, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnis-ACL an. Eine falsche Sperr-ACL kann Datenverkehr abschneiden.

## 4.5.0: Prüfungen und Aufhebungen

* **Der Host wird** im Datensatz der Aktion festgehalten (`host`). Eine VM, die nicht mehr auf dem Host ist, ist nur dann verschwunden, wenn der
  Konnektor noch auf diesen Host zeigt und der Host kein laufender Knoten eines Failoverclusters (`ClusSvc`) ist. Auf einem Clusterknoten kann die VM mit den ACLs oder dem VLAN von DENIS auf einen anderen Knoten gewechselt sein, daher bleibt die Prüfung *unbekannt*, und das
  Aufheben wird mit einem Satz abgelehnt: Heben Sie auf dem Knoten auf, auf dem sie jetzt läuft, und lösen Sie dann die Aktion von Hand.
* **Ein Aufheben findet die VM nach ihrer ID und einer festgehaltenen Hardwareadresse.** Ein zu einer VM in Quarantäne hinzugefügter Adapter oder eine
  geänderte dynamische Adresse lässt das Aufheben nicht mehr dauerhaft fehlschlagen; das Ergebnis sagt, dass sich die Adapter geändert haben.
  Eine VM, deren ID jetzt zu einer Maschine gehört, die keine der festgehaltenen Adressen teilt, wird weiterhin nie angefasst. Plan
  und Anwenden behalten die exakte Prüfung.
* **Ein nach einer Isolierung hinzugefügter Adapter** (die Sperreinträge wurden je damals vorhandenem Adapter angelegt) lässt die Aktion
  mit einem Hinweis aktiv.
* **Ein VLAN, das jemand anderes geändert hat**, nachdem DENIS es gesetzt hatte: Das Aufheben lässt es, sagt das und schließt die Aktion (früher
  lehnte es dauerhaft ab). Das VLAN von DENIS ist nicht mehr da.
* **WinRM auf einem ausgelasteten Host.** DENIS bittet den Host, jede Abfrage innerhalb von 15 Sekunden zu beantworten (`OperationTimeout`); ein Host, der
  den Befehl noch ausführt, antwortet mit einem Timeout-Fehler, und DENIS fragt insgesamt bis zu eine Minute lang erneut. Ein ausgelasteter
  Host sieht nicht mehr unerreichbar aus. Ein Schreibvorgang, der diese Minute überschreitet, darf auf dem Host zu Ende laufen (seine Shell wird
  nicht beendet); ein Lesevorgang, der sie überschreitet, wird beendet.

## 4.6.2: die Port-ACL-Liste, eine halbe Sperre und der Aktionsdatensatz

Aus dem Code dokumentiert; ein Laborlauf auf dem Host klärt, was `ConvertTo-Json` für die beiden Felder ausgibt.

* Die Port-ACL-Liste wird gelesen, wobei ihre beiden Enum-Felder in Text umgewandelt werden, und eine Antwort, die DENIS nicht lesen kann, ist ein Fehler, nie „keine
  Einträge“: Das Aufheben entfernt dann nichts und sagt das, und die regelmäßige Prüfung ist „nicht feststellbar“.
* Die Hälfte einer Isolierung (einer der beiden Sperreinträge) oder einer Datenflusssperre ist eine Abweichung, nie „verschwunden“.
* Kann DENIS seinen eigenen Aktionsdatensatz nicht lesen, lehnen die Prüfungen „bereits gehalten“ ab, und die Liste verwaister Objekte schlägt fehl, statt
  jede DENIS-ACL als verwaist zu nennen.

## 4.10.1: verlorene Antworten, mehrere Adapter

Aus dem Code dokumentiert; nicht auf einem Hyper-V-Host ausprobiert.

* Eine Antwort, die in mehreren Teilen ankommt, wird Teil für Teil dekodiert. Eine Antwort, die nicht dekodiert werden
  kann, ein Befehl, der ohne Exit-Code endet, und ein Host, der gar keine VM aufführt, sind „nicht feststellbar“, nie
  „verschwunden“ oder „abgelehnt“.
* Eine Sperre, die fehlschlug, nachdem der erste von mehreren Adaptern den Eintrag angenommen hatte, ist *Nicht
  bestätigt* und kann aufgehoben werden; vorher wurde sie als abgelehnt festgehalten.
* Ein Aufheben entfernt jeden Eintrag, den es entfernen kann, und nennt den, bei dem es nicht ging.
* Eine Quarantäne oder Trennung, deren Adapter aus der VM entfernt wurde, kann aufgehoben werden: Es gibt nichts
  zurückzusetzen. Solange ein anderer Adapter der VM getrennt oder im Quarantäne-VLAN ist, kann DENIS nicht
  feststellen, ob es derselbe ist, und die Aktion bleibt für eine Person offen.
* Die Isolierung wird Adapter für Adapter beurteilt: Ein Adapter, auf dem die Sperre gemacht wurde und der seine
  Einträge verloren hat, ist eine Abweichung, weil die VM darüber sprechen kann. Das Aufheben nimmt die Einträge von
  den Adaptern, die sie haben. Das braucht die Adapter-ID in der Antwort auf das Lesen der Port-ACL (beste Vermutung
  für einen echten Host); ohne sie und bei vor 4.10.1 gemachten Aktionen wird die VM als Ganzes beurteilt.

### Sperreinträge, die DENIS nicht gemacht hat (4.10.1)

Eine Port-ACL hat keinen Namen und keinen Kommentar, sodass ein Eintrag von Ihnen, der allen Verkehr verbietet, genau
wie einer von DENIS aussieht. DENIS richtet sich nach seinem eigenen Datensatz und dem Adapter und entfernt nur, was
es als sein Eigenes nachweisen kann. Aus dem Code dokumentiert; nicht auf einem Hyper-V-Host ausprobiert.

* **Vor der Sperre** liest DENIS die Einträge erneut. Hat die VM seit dem Plan einen solchen Eintrag oder einen
  weiteren Netzwerkadapter bekommen, wird die Sperre abgelehnt und nichts geändert. Eine Datenflusssperre wird ebenso
  abgelehnt, wenn eine ACL mit ihrem Gewicht und ihren Feldern schon da ist.
* **Der Schritt jedes Eintrags steht im Datensatz**, auch dass er nach seiner Entfernung als verschwunden gesehen
  wurde. Konnte der andere Eintrag nicht entfernt werden und legen Sie inzwischen einen eigenen an, lässt der nächste
  Versuch Ihren stehen.
* **Ein Eintrag auf einem Adapter, der nach der Sperre hinzukam**, ist Ihrer: Das Aufheben lässt ihn stehen, wartet
  nicht auf ihn und sagt, dass die VM noch abgeschnitten sein kann.
* **Wenn DENIS es nicht feststellen kann**, entfernt es von diesem Eintrag nichts, und die Aktion bleibt offen: Der
  Datensatz zeigt nicht, dass DENIS ihn gesendet hat, ein Adapter führt ihn zweimal auf, oder der Adapter, auf dem die
  Sperre gemacht wurde, ist weg und ein unbekannter hat ihn. Prüfen Sie die Port-ACLs der VM, und schließen Sie dann
  die Aktion mit *Von Hand gelöst*.
* Ein Fall lässt sich nicht unterscheiden: Sie entfernen den Eintrag von DENIS von Hand und legen denselben auf
  demselben Adapter an, während die Sperre in Kraft ist. Das Aufheben entfernt ihn. Heben Sie zuerst die Aktion auf,
  und legen Sie dann Ihren eigenen Eintrag an.

### Zwei virtuelle Maschinen mit einem Namen (4.10.1)

* DENIS erlaubt je virtueller Maschine nur eine Sperre mit Zugriffseinträgen zugleich, weil eine zweite deren
  Rückgängig-Daten vermischen würde. Es unterscheidet die Maschinen jetzt nach ihrer ID. Vorher genügte der Name
  allein, sodass eine Sperre von `WEB01` auf einem Host die Sperre einer anderen `WEB01` auf einem anderen Host
  ablehnte.
* Die ID wird auch hostübergreifend verglichen: Eine virtuelle Maschine, die per Live-Migration auf einen anderen Host
  umgezogen ist, ist weiterhin dieselbe. Eine Kopie, die mit der ID des Originals importiert wurde, zählt als das
  Original und wird abgelehnt, solange das Original gesperrt ist.
* **Früher gemachte Aktionen.** Nichts wird umgewandelt. Jede seit 4.1 im Reaktionsdialog gemachte Aktion, und mit der
  älteren Sperr-Schaltfläche seit 4.6.2, hat die ID schon. Eine Aktion der älteren Schaltfläche von vor 4.6.2 hat nur
  den Namen: Sie zählt für den Host, auf dem sie gemacht wurde, und für einen anderen Konnektor nur, wenn ihr eigener
  Konnektor nicht mehr bekannt ist (DENIS kann es dann nicht feststellen und lehnt die zweite Sperre ab). Heben Sie
  diese Aktion auf, um weiterzumachen.

<!-- source-sha256: 28b345e52ec33ec19d452bb2220b73379cafbd9d6800ea26ecefa0f55e5f59b7 -->
