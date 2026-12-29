# Durchsetzung: Microsoft Azure Netzwerksicherheitsgruppen (NSG)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/azure.md).*

Status: **Experimentell.** Alles Folgende wurde aus der veröffentlichten REST-Referenz von Microsoft Azure Resource Manager (ARM) gebaut und gegen einen nachgebildeten ARM in den eigenen Tests von DENIS geprüft. Es wurde nie gegen ein echtes Abonnement ausgeführt. Nichts hier ist als auf Hardware validiert geführt.

Laborbetrieb: Die Quarantäne (der Tausch, der vor 4.1 „Sperre“ hieß) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Die in 4.1 neuen Aktionen (Host-Sperre über die Isolationsgruppe, Datenflusssperre) brauchen zusätzlich *Experimentelle Aktionen erlauben (Laborbetrieb)*. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für eine Maschine auf der Schutzliste dieses Konnektors und für eine Adresse in einer offenen `arp_conflict`-Warnung (sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen), bevor irgendetwas gesendet wird. Das Aufheben wird aus diesen Gründen nie abgelehnt.

## Was die alte „Sperre“ wirklich ist

Vor 4.1 verschob die Sperre dieses Konnektors jede Netzwerkschnittstelle einer VM in eine Netzwerksicherheitsgruppe (NSG), die Sie für die Quarantäne angelegt haben. Das war immer eine **Quarantäne der Maschine**, keine Sperre einer Adresse, und DENIS nennt es jetzt so (*Quarantäne*, Methode `nsg_swap`). Die alten Wege gibt es nicht mehr (*Blockieren …* seit 4.7.0, *Entsperren …* seit 4.9.0). Eine Aktion lehnt einen VM-Namen ab, den die Geräteliste von DENIS nicht kennt (durch den Azure-Cloud-Import oder einen Hostnamen): Ohne ihn kann DENIS nicht prüfen, dass die VM nicht DENIS selbst, das Gateway oder ein geschütztes Gerät ist. Führen Sie zuerst den Cloud-Import für das Abonnement aus.

## Was DENIS auf Azure tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Quarantäne** (`nsg_swap`) | Jede Netzwerkschnittstelle der Maschine wird auf die NSG gerichtet, die Sie für die Quarantäne angelegt haben. DENIS merkt sich die NSG, die jede Schnittstelle hatte (oder keine), und versieht jede Schnittstelle mit Tags (siehe unten). | Es legt nie eine Regel an und ändert keine. Was eine Maschine in Quarantäne erreichen darf, entscheiden die Regeln in Ihrer NSG (DHCP, DNS, ein Remediation-Server). DENIS prüft sie nicht. |
| **Gerät blockieren** (`isolation_nsg`) | Derselbe Tausch, in eine zweite NSG, die Sie **ganz ohne Erlaubnisregeln** angelegt haben, sodass die Maschine weder senden noch empfangen kann. | Ebenso: DENIS legt nie eine Regel darin an und prüft keine. Eine Regel darin, die Datenverkehr erlaubt, lässt diesen Datenverkehr durch. |
| **Datenfluss sperren** (`deny_rule`) | Eine **eingehende** und eine **ausgehende** Sperrregel für eine Quelle, ein Ziel, ein Protokoll und einen Port, in der NSG, die Sie für die Regeln von DENIS benannt haben: `denis-<tag>-<id>` (eingehend) und `denis-<tag>-<id>-o` (ausgehend) sowie `-r` und `-ro` für den Rückweg, wenn beide Richtungen verlangt werden. | Nur mit dem Schalter je Instanz *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. Nur `access: Deny`: Kein Codepfad baut eine Erlaubnisregel. Nie `*` oder ein Netzwerk als Quelle oder Ziel. Es hängt die NSG nirgends an. Offene Verbindungen können kurz weiterlaufen. |
| Sitzungen beenden | Nicht verfügbar: Azure hat keinen Aufruf, mit dem DENIS Sitzungen beendet. | |
| Port deaktivieren | Nicht verfügbar: Eine Cloud-Instanz hat keinen Switch-Port. | |

Warum eine eingehende und eine ausgehende Regel: DENIS kann nicht wissen, ob Ihre NSG an der Schnittstelle oder am Subnetz der Quelle oder des Ziels hängt. Eine ausgehende Regel deckt das Erste ab, eine eingehende das Zweite. Ein Datenfluss in beide Richtungen sind vier Regeln.

## Einrichtung

1. **App-Registrierung.** Registrieren Sie in Entra ID (Azure AD) eine App (Dienstprinzipal) für DENIS und erstellen Sie ein Client-Secret.
2. **Rolle.** Geben Sie dem Dienstprinzipal eine Rolle in der **einen Ressourcengruppe**, in der DENIS arbeitet. Die minimalen Berechtigungen sind unten aufgeführt. Die eingebaute Rolle *Network Contributor* deckt sie (und mehr) ab; eine benutzerdefinierte Rolle ist besser.
3. **Quarantäne-NSG** und, wenn Sie die Host-Sperre wollen, eine **Isolations-NSG**: Legen Sie sie an und geben Sie DENIS ihre vollständigen Ressourcen-IDs. DENIS legt ihre Regeln nie an und ändert sie nie.
4. **NSG für die Sperrregeln von DENIS (nur für Datenflusssperren).** Legen Sie eine NSG an, die für die Regeln von DENIS gedacht ist, **hängen Sie sie** an die Netzwerkschnittstellen oder Subnetze der Maschinen, die sie schützen soll, und geben Sie DENIS ihre vollständige Ressourcen-ID. DENIS verwendet darin ein Band von 100 Prioritätsnummern (standardmäßig ab 100, in den Konnektor-Einstellungen als *Erste Prioritätsnummer für DENIS-Regeln* von 100 bis 3997 einstellbar): die niedrigsten freien Nummern des Bandes. **DENIS lehnt ab, wenn eine Regel von Ihnen, die Datenverkehr erlaubt, eine niedrigere Nummer hat** als die Nummer, die es verwenden würde, weil diese Regel den Datenverkehr noch durchlassen könnte. Geben Sie Ihren eigenen Erlaubnisregeln höhere Nummern (ein Standard ab 300 ist in Ordnung).
5. Füllen Sie den Konnektor aus: *Mandanten-ID*, *Client-ID*, *Client-Secret* (Geheimnis), *Abonnement-ID*, *Ressourcengruppe*, *Quarantäne-NSG*, optional *Isolations-NSG* und *NSG für DENIS-Sperrregeln* sowie die VM-Namen, die nie gesperrt werden sollen.
6. **Datenflusssperren:** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Regeln in dieser NSG schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Regel an; eine vorher angelegte wird beim Aufheben ihrer Aktion trotzdem entfernt. Es braucht die NSG-ID oben. Ein Ändern braucht Ihr Passwort. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## Minimale Berechtigungen

| Benötigt für | Der Dienstprinzipal muss (in der Ressourcengruppe) dürfen |
|---|---|
| Alle Tausche und das Finden einer Maschine über ihre Adresse | `Microsoft.Compute/virtualMachines/read`, `Microsoft.Network/networkInterfaces/read`, `Microsoft.Network/networkInterfaces/write` (das Schreiben deckt auch die Tags ab) |
| Datenfluss sperren | `Microsoft.Network/networkSecurityGroups/read`, `Microsoft.Network/networkSecurityGroups/securityRules/read`, `.../write`, `.../delete` auf der einen NSG für die Regeln von DENIS |
| Asynchrone Schreibvorgänge | `Microsoft.Network/locations/operations/read` (um eine Antwort `202` zu verfolgen) |

**[verify]** die genauen Aktionsnamen gegen Ihre Azure-RBAC-Version. DENIS legt nie selbst eine NSG an oder ändert eine und schreibt nie auf eine Ressource, die hier nicht aufgeführt ist.

## Wie eine Maschine gefunden wird

Die alten Wege nehmen einen VM-Namen. Die neuen Aktionen nehmen die **private IP-Adresse** der Maschine: DENIS listet die Netzwerkschnittstellen der Ressourcengruppe auf, findet die mit dieser Adresse und nimmt die VM, an der sie hängen. Hat keine Maschine oder mehr als eine Maschine die Adresse, lehnt DENIS ab und sagt das. Es wendet dann die allgemeine Adressprüfung auf **jede** private Adresse dieser VM an (eine zweite Schnittstelle kann DENIS selbst oder das Gateway tragen) und wendet die Schutzliste auf den Namen der VM an.

## Markierungen an den Netzwerkschnittstellen

Jede Schnittstelle, die DENIS über die neuen Aktionen ändert, bekommt vier Tags: `denis-owner` (der Eigentümer-Tag dieser Installation), `denis-action` (die Aktions-ID), `denis-prior-nsg` (die NSG, die sie hatte, oder `none`) und `denis-nsg` (die NSG, die DENIS dort eingesetzt hat). Ihre eigenen Tags bleiben erhalten. Sie entfernen sich selbst, wenn die Aktion endet. Die Tags machen einen Tausch im Portal sichtbar und lassen DENIS einen Tausch finden, dessen Aktion beendet ist oder dessen Datensatz verloren ging (ein verwaistes Objekt, unter *Zustand* aufgeführt). DENIS setzt ein verwaistes Objekt nur anhand seines eigenen Datensatzes der Aktion zurück und nur, solange es noch die Gruppe trägt, die DENIS hineingetauscht hat. Ist der Datensatz verloren, lehnt DENIS ab und zeigt, was das Tag `denis-prior-nsg` sagt: Prüfen Sie es und setzen Sie es selbst zurück, denn jeder, der Tags schreiben darf, kann es ändern. NSG-Regeln können keine Tags tragen, daher trägt eine Regel `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` in ihrer Beschreibung (höchstens 140 Zeichen) und den Namen `denis-<tag>-<id>`. Text, den Sie als Begründung eingetippt haben, wird nie an Azure gesendet. DENIS löscht nur Regeln, die seine eigene Eigentümermarkierung tragen. Eine Regel mit einem Namen im DENIS-Stil, die sie nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt.

**Ein Wiederherstellen überschreibt nie die Änderung eines anderen.** Wenn eine Aktion endet, setzt DENIS eine Schnittstelle nur zurück, solange sie noch die NSG trägt, die DENIS hineingetauscht hat. Hat ein Administrator sie inzwischen anderswohin gerichtet, lässt DENIS sie in Ruhe, nimmt nur seine eigenen Tags ab und vermerkt das in den Schritten der Aktion.

## Verhalten der Cloud

* **Letztendliche Konsistenz.** Azure beantwortet einen Schreibvorgang, während die Ressource noch `Updating` ist. DENIS liest die Schnittstelle oder die Regeln erneut, höchstens viermal mit einer Pause, bis `provisioningState` `Succeeded` ist und der Inhalt dem entspricht, was es geschrieben hat. Ein `Updating`, das nicht endet, lässt die Aktion *nicht bestätigt*, nie „durchgesetzt“. Ein angenommener (`202`) Schreibvorgang wird bis zu 30 Sekunden lang abgefragt.
* **Gleichzeitige Änderungen.** Jeder Schreibvorgang auf eine Schnittstelle trägt das zuvor gelesene `etag` (`If-Match`). Hat jemand anderes die Schnittstelle dazwischen geändert, antwortet Azure mit `412`, die Änderung wird nicht vorgenommen, und ein Wiederherstellen wird nach frischem Lesen wiederholt (höchstens dreimal).
* **Drosselung.** Azure antwortet mit `429` (und `503` mit `Retry-After`), wenn ein Abonnement zu schnell fragt. DENIS wartet, jedes Mal höchstens 10 Sekunden, und wiederholt die Anfrage bis zu dreimal. Eine weiterhin abgelehnte Anfrage hat nichts geändert.
* **Prioritätskollisionen.** Ein anderer Schreiber, der die Nummer nimmt, die DENIS gewählt hat, wird von Azure mit einer Ablehnung beantwortet, die die Priorität nennt. DENIS liest die Regeln erneut und wählt erneut, höchstens dreimal, und lehnt danach ab.
* **Regelgrenze.** Eine NSG fasst höchstens 1000 Regeln. DENIS lehnt es ab, Regeln in einer fast vollen anzulegen.
* **Region und Abonnement.** Ein Konnektor arbeitet in einem Abonnement und einer Ressourcengruppe. Eine VM außerhalb davon wird nicht gefunden.

## Ablehnungen, die sich nicht abschalten lassen

* Ein Datenfluss, der an einem Ende eine Azure-Plattformadresse hat (168.63.129.16, der Wire Server, und 169.254.169.254, der Metadatendienst): Eine Sperrregel dafür würde die VM kaputt machen.
* Ein ICMP-Datenfluss zwischen IPv6-Adressen: DENIS kann nicht verifizieren, dass eine Azure-Regel darauf passt.
* Eine Maschine mit einer Schnittstelle, die bereits die Quarantäne- oder die Isolationsgruppe trägt oder einen Tag, der mit `denis-owner` beginnt: DENIS übernimmt nie.

## Was verifiziert ist

Nur gegen den nachgebildeten ARM in `src/nac_azure/tests.rs`: der Tausch jeder Schnittstelle mit ihren Markierungen und `etag`, ein Wiederherstellen genau dessen, was da war (eine Gruppe oder keine; Ihre eigenen Tags bleiben), das Finden der Maschine über die Adresse (keine, zwei, eine Auflistung in Seiten), die Schutzliste auf den Namen und auf jede Adresse der VM, ein bereits bestehender Tausch, ein abgelehnter Schreibvorgang, ein verlorenes Wettrennen (`412`), Drosselung (begrenzt), Lesungen mit `Updating` (begrenzt), asynchrone Schreibvorgänge (abgefragt, fehlschlagend, *teilweise angewendet* zurückgelassen), die Datenflussregeln (beide Richtungen, TCP, UDP, ICMP, IPv6, im Band, Kollisionen, Erlaubnisregeln davor, ein volles Band, eine fast volle NSG, eine mit anderer Nummer gespeicherte Regel, eine abgelehnte Regel, eine verlorene Antwort, die zweite von zwei abgelehnt) und deren Entfernen, verwaiste Objekte, die über die Markierung gefunden und nur entfernt werden, wenn sie sie tragen, Regeln einer anderen DENIS-Installation, die in Ruhe gelassen werden, die alten Wege (dieselben Aufrufe, dieselbe Wirkung, Zeilen aus früheren Versionen), die Ablehnungen wegen fehlender Zustimmung und Laborschalter und der Ablauf. **Auf keinem echten Abonnement verifiziert.**

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `PUT` einer Netzwerkschnittstelle nimmt `If-Match` mit dem `etag` des `GET` an und antwortet bei Abweichung mit `412`, und es nimmt das zurückgegebene Objekt `tags` mit den vier von DENIS hinzugefügten an.
* `GET .../networkInterfaces` in einer Ressourcengruppe listet `properties.ipConfigurations[].properties.privateIPAddress` und `properties.virtualMachine.id` auf.
* `PUT .../networkSecurityGroups/{nsg}/securityRules/{name}` legt eine Regel an und antwortet mit `201` oder `202` mit `Azure-AsyncOperation`, und `GET` der NSG listet ihre Regeln mit ihrem `provisioningState` auf.
* Regelprioritäten sind je Richtung eindeutig (DENIS hält sie sicherheitshalber über beide Richtungen eindeutig).
* Eine Prioritätskollision wird mit einer `4xx` beantwortet, deren Text die Priorität nennt.
* Das Regelprotokoll `Icmp` deckt nur ICMPv4 ab.
* Eine Sperrregel in einer NSG, die an einer Netzwerkschnittstelle hängt, stoppt auch Datenverkehr innerhalb eines Subnetzes.
* Die Azure-RBAC-Aktionsnamen in der Tabelle oben.

## Grenzen

* IPv4 und IPv6 für Datenflüsse; die Quarantäne und die Host-Sperre finden eine Maschine über eine private Adresse beider Arten.
* NSGs sind **zustandsbehaftet**: Neue Verbindungen werden sofort gestoppt, aber eine bereits offene Verbindung kann kurz weiterlaufen. DENIS kann sie nicht beenden.
* Eine Datenflussregel wirkt nur dort, wo die NSG angehängt ist. DENIS prüft nicht, wo.
* Eine NSG an einem Subnetz und eine an einer Netzwerkschnittstelle werden beide nacheinander ausgewertet: Eine Sperre in einer der beiden sperrt. Der Tausch ändert nur die Gruppe der Schnittstelle.
* NAT: Eine NSG sieht die privaten Adressen der Schnittstelle.

## Zugangsdaten

Azure-AD-OAuth2 nur für Apps, Client-Credentials-Grant: `tenant_id` und `client_id` sind einfache Konfiguration, das Client-Secret wird nur im verschlüsselten Secret-Speicher (`nac.azure.client_secret`) gespeichert. Für jeden Aufruf wird ein neues Token geholt und nie zwischengespeichert. Das Secret wird nie in das Journal, das Audit-Protokoll oder eine Benachrichtigung geschrieben.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter, und für sie ändert sich nichts: derselbe Tausch jeder Schnittstelle nach VM-Name, dieselben Aufrufe (keine Tags, kein `If-Match`), dasselbe Wiederherstellen der ursprünglichen Gruppe jeder Schnittstelle. Ein Unterschied im Datensatz: Die ursprünglichen Gruppen einer Schnittstelle werden jetzt vor der ersten Änderung in die Undo-Daten des Datensatzes geschrieben und nicht mehr in sein Ziel; ein von einer früheren Version angelegter Datensatz behält sie im Ziel und wird trotzdem aufgehoben. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Ressourcen-ID der Isolations-NSG (optional)**: Die Netzwerksicherheitsgruppe, die Sie für die Host-Sperre angelegt haben: gar keine Erlaubnisregeln, sodass eine Maschine, deren Netzwerkschnittstellen sie tragen, weder senden noch empfangen kann. DENIS tauscht nur die Gruppe der Schnittstelle und setzt die alte zurück und legt nie eine Regel darin an oder ändert eine. Lassen Sie das Feld leer, um die Host-Sperre auszuschalten.
- **NSG für DENIS-Sperrregeln (optional)**: Die Netzwerksicherheitsgruppe, die Sie für die Sperrregeln von DENIS benannt haben, als vollständige Ressourcen-ID. Hängen Sie sie an die Netzwerkschnittstelle oder das Subnetz der Maschinen, die sie schützen soll. DENIS fügt nur seine eigenen Regeln darin hinzu und löscht nur diese und ändert die Gruppe nie. Nur nötig für „DENIS erlauben, Sperrregeln zu erstellen“.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS Sperrregeln für eine Datenflusssperre in der oben genannten Gruppe anlegen (eine eingehende und eine ausgehende Regel für jede Richtung), mit dem Namen denis-... und dem Vermerk DENIS managed in der Beschreibung, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an. Eine falsche Sperrregel kann Datenverkehr abschneiden.
- **Erste Prioritätsnummer für DENIS-Regeln (optional)**: DENIS verwendet für seine Sperrregeln in der obigen Gruppe die 100 Prioritätsnummern ab dieser (100 bis 3997, Standard 100) und nimmt die niedrigsten freien. Es lehnt ab, wenn eine Regel von Ihnen, die Datenverkehr erlaubt, eine niedrigere Nummer hat, halten Sie also Ihre eigenen Erlaubnisregeln bei höheren Nummern.

## 4.5.0: Prüfungen und Aufhebungen

* **Vor einem Tausch fragt DENIS Azure**, ob der Dienstprinzipal jede NSG anhängen darf, die es abnimmt (und die, die es
  aufsetzt): `Microsoft.Network/networkSecurityGroups/join/action`, gelesen aus
  `{nsg}/providers/Microsoft.Authorization/permissions`. Sagt Azure Nein, wird der Plan abgelehnt und nichts geändert
  („DENIS could isolate this VM but not put it back“); eine Berechtigungsliste, die DENIS nicht lesen kann, ändert nichts (beste Vermutung:
  Die Form dieser Antwort ist dokumentiert, nicht in einem echten Mandanten ausprobiert).
* **In Kraft bezieht sich auf die NSG.** Eine Netzwerkschnittstelle, die die NSG von DENIS trägt, aber in Azure `Failed` oder noch `Updating`
  ist, lässt die Aktion mit einem Hinweis aktiv, der ihren Zustand nennt; sie wird nicht mehr als entfernt festgehalten. Einigen
  Schnittstellen die NSG zurückgegeben, während andere noch die von DENIS tragen, und eine nach der
  Sperre an die VM angehängte Schnittstelle lassen die Aktion ebenfalls mit einem Hinweis aktiv.
* **Eine von Hand gelöschte Regel-NSG** lässt das Aufheben einer Datenflusssperre schließen: Nichts von DENIS bleibt darin.
* **Zwei Schreibvorgänge auf eine NSG zugleich** (`409 AnotherOperationInProgress`) werden abgewartet und bis zu dreimal wiederholt; ein
  Schreibvorgang, der dann immer noch darauf trifft, wird mit einem Satz über die NSG abgelehnt, nicht über eine Netzwerkschnittstelle.
* **Der alte Weg lehnt** eine VM ab, deren irgendeine Schnittstelle die Quarantäne- oder die Isolations-NSG oder eine DENIS-Markierung
  aus einer anderen Aktion trägt.

## 4.6.2: Datenflusssperren, andere Verzeichnisse und Statusantworten

Aus dem Code dokumentiert; nicht auf Azure ausprobiert.

* Eine Datenflusssperre, bei der eine Regel fehlt, bearbeitet, unfertig oder von einer Erlaubnisregel überholt ist, während eine andere ihrer Regeln noch
  da ist, ist eine Abweichung, nie „verschwunden“. Das Aufheben entfernt weiterhin, was übrig ist.
* Eine Aktion hält die Adresse des Resource Manager und das Verzeichnis fest, in dem sie gemacht wurde. Nutzt der Konnektor ein anderes, ist eine
  nicht gefundene Schnittstelle oder NSG „nicht feststellbar“: Das Aufheben entfernt nichts, und die Aktion bleibt offen.
* Eine Statusantwort `Azure-AsyncOperation` ohne Status ist nicht „erfolgreich“: DENIS fragt weiter ab, und ein auslaufendes Abfragen ist
  unbekannt.
* Die alten Wege schreiben eine Schnittstelle mit ihrem `etag`, sodass eine seit dem Lesen durch DENIS gemachte Änderung abgelehnt, nicht überschrieben wird.

## 4.10.1: angenommene Schreibvorgänge und Aufhebungen

Aus dem Code dokumentiert; nicht auf Azure ausprobiert.

* Ein Schreibvorgang, den Azure angenommen hat (`202`) und der mit *Fehlgeschlagen* oder *Canceled* endet oder dessen Status
  nicht abgefragt werden kann, ist „nicht bekannt“, nie „abgelehnt, nichts wurde geändert“: Azure kann die
  Schnittstelle auf der neuen NSG lassen. Die Aktion bleibt offen und kann aufgehoben werden.
* Ein Aufheben versucht jede Schnittstelle der Maschine. Eine, die nicht zurückgesetzt werden kann, hält die Aktion
  offen und wird genannt; die anderen werden zurückgesetzt.
* Wurde die NSG, die eine Schnittstelle vor der Quarantäne hatte, inzwischen gelöscht, sagt das Aufheben das und
  ändert an dieser Schnittstelle nichts: Setzen Sie in Azure eine andere NSG darauf, und heben Sie dann erneut auf.
* **Aufheben ohne NSG.** Nach einer solchen Ablehnung bietet die Aktion *Ohne NSG aufheben…* an. Das braucht ein
  Häkchen und Ihr Passwort, wird ins Audit-Protokoll geschrieben und nimmt die Gruppe von DENIS von dieser
  Schnittstelle, ohne eine andere zu setzen. Dann filtert nur die NSG des Subnetzes, falls es eine gibt, die Maschine,
  und sie kann zum Internet offen sein. DENIS tut das nur bei einer Schnittstelle, deren frühere NSG laut Azure
  gelöscht ist, nur für das eine Aufheben, das die Person verlangt hat, und nie, wenn die Zeit abläuft, bei *Jetzt
  erneut versuchen* oder in der Automatisierung.

<!-- source-sha256: 966d560176861ea3785605992c49bbfa66818fe33e376f239b8c22844ee0f305 -->
