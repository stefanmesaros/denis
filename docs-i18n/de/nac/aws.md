# Durchsetzung: Amazon Web Services Sicherheitsgruppen (AWS)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/aws.md).*

Status: **In einem Labor-AWS-Konto (eu-central-1) verifiziert, 3. November 2026: die Host-Sperre über die Isolations-Sicherheitsgruppe und die Quarantäne, über die private IP-Adresse gefunden, mit den Tags `denis-owner`, `denis-action`, `denis-prior-groups` und `denis-sg`, Aufheben beim Ablauf, die Ablehnung für eine Adresse, die keine Instanz hat, und die Ablehnungen für geschützte Instanz-IDs und geschützte Netzwerke.** Der Rest wurde aus der EC2-API-Referenz gebaut und gegen ein nachgebildetes EC2 in den eigenen Tests von DENIS geprüft.

Laborbetrieb: Beide Aktionen sind verifiziert und brauchen keine Labor-Einstellung. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für eine Instanz auf der Schutzliste dieses Konnektors und für eine Adresse in einer offenen `arp_conflict`-Warnung (sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen), bevor irgendetwas gesendet wird. Das Aufheben wird aus diesen Gründen nie abgelehnt.

## Was die alte „Sperre“ wirklich ist

Vor 4.1 verschob die Sperre dieses Konnektors jede Netzwerkschnittstelle einer EC2-Instanz in eine Sicherheitsgruppe, die Sie für die Quarantäne angelegt haben. Das war immer eine **Quarantäne der Instanz**, keine Sperre einer Adresse, und DENIS nennt es jetzt so (*Quarantäne*, Methode `security_group_swap`). Die alten Wege gibt es nicht mehr (*Blockieren …* seit 4.7.0, *Entsperren …* seit 4.9.0). Eine Aktion lehnt eine Instanz-ID ab, die die Geräteliste von DENIS nicht kennt (der AWS-Cloud-Import hat sie nicht aufgeführt): Ohne sie kann DENIS nicht prüfen, dass die Instanz nicht DENIS selbst, das Gateway oder ein geschütztes Gerät ist. Führen Sie zuerst den Cloud-Import für das Konto aus.

## Was DENIS auf AWS tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Quarantäne** (`security_group_swap`) | Jede Netzwerkschnittstelle der Instanz bekommt genau eine Sicherheitsgruppe: die, die Sie für die Quarantäne angelegt haben. DENIS merkt sich die Gruppen, die jede Schnittstelle hatte, und versieht jede Schnittstelle mit Tags (siehe unten). | Es legt nie eine Sicherheitsgruppe oder Regel an und ändert keine. Was eine Instanz in Quarantäne erreichen darf, entscheiden die Regeln in Ihrer Gruppe (DHCP, DNS, ein Remediation-Server). DENIS prüft sie nicht. |
| **Gerät blockieren** (`isolation_sg`) | Derselbe Tausch, in eine zweite Gruppe, die Sie **ganz ohne Regeln** angelegt haben, eingehend und ausgehend, sodass die Instanz weder neue Verbindungen senden noch empfangen kann. | Ebenso: DENIS legt nie eine Regel darin an und prüft keine. Eine Regel darin lässt diesen Datenverkehr durch. |
| Datenfluss sperren | **Nicht verfügbar, und wird es nie sein.** | Eine Sicherheitsgruppe erlaubt nur Datenverkehr: Sie hat keine Sperrregel und kann daher keinen Datenfluss sperren. Eine Netzwerk-ACL kann sperren, aber sie gilt für das ganze Subnetz und gehört Ihnen: DENIS fasst sie nicht an. |
| Sitzungen beenden | Nicht verfügbar: AWS hat keinen Aufruf, mit dem DENIS Sitzungen beendet. | |
| Port deaktivieren | Nicht verfügbar: Eine Cloud-Instanz hat keinen Switch-Port. | |

## Einrichtung

1. **IAM-Benutzer oder -Rolle.** Legen Sie für DENIS einen eigenen IAM-Benutzer mit einem Zugriffsschlüssel und der minimalen Richtlinie unten an.
2. **Quarantäne-Sicherheitsgruppe** und, wenn Sie die Host-Sperre wollen, eine **Isolations-Sicherheitsgruppe**: Legen Sie sie im VPC der Instanzen an und geben Sie DENIS ihre IDs. **Entfernen Sie für die Isolationsgruppe auch die standardmäßige ausgehende Regel „alles erlauben“**, sonst kann die Instanz weiterhin Verbindungen öffnen. DENIS legt ihre Regeln nie an und ändert sie nie.
3. Füllen Sie den Konnektor aus: *IAM-Zugriffsschlüssel-ID*, *Geheimer Zugriffsschlüssel* (Geheimnis), *Region*, *Quarantäne-Security-Group-ID*, optional *Id der Isolations-Sicherheitsgruppe* und die Instanz-IDs, die nie gesperrt werden sollen.

## Minimale IAM-Berechtigungen

```json
{
  "Version": "2012-10-17",
  "Statement": [
    { "Effect": "Allow",
      "Action": ["ec2:DescribeNetworkInterfaces"],
      "Resource": "*" },
    { "Effect": "Allow",
      "Action": ["ec2:ModifyNetworkInterfaceAttribute", "ec2:CreateTags", "ec2:DeleteTags"],
      "Resource": "arn:aws:ec2:<region>:<account>:network-interface/*" },
    { "Effect": "Allow",
      "Action": ["ec2:ModifyNetworkInterfaceAttribute"],
      "Resource": "arn:aws:ec2:<region>:<account>:security-group/*" }
  ]
}
```

**Warum jede Sicherheitsgruppe des Kontos und der Region, nicht nur die zwei, die Sie angelegt haben.** AWS prüft `ModifyNetworkInterfaceAttribute` gegen
jede Sicherheitsgruppe, die einer Schnittstelle *gegeben* wird. Die Schnittstelle in die Quarantäne- oder Isolationsgruppe zu setzen, braucht diese zwei, aber **sie
zurückzusetzen, braucht die Gruppe, die sie vorher hatte**, und das ist jede Gruppe, die eine Instanz von Ihnen verwendet. Eine Richtlinie, die nur die zwei DENIS-Gruppen nennt, verschiebt die
Instanz weg und kann sie dann nicht zurückbringen (AWS antwortet mit `UnauthorizedOperation` auf die alte Gruppe; beim ersten Lauf gegen ein echtes AWS-Konto gefunden, 3. November 2026, Region eu-central-1). Wenn Sie `security-group/*` nicht wollen, führen Sie jede Gruppe auf, die Ihre Instanzen tragen können. Beschränken Sie diese
Anweisung nie auf die zwei DENIS-Gruppen.

**Eine halb ausgeführte Aktion rückgängig machen (4.10.1).** Lehnt AWS die Änderung einer späteren Schnittstelle ab, setzt DENIS nur die Schnittstellen zurück, die es in dieser Aktion geändert hat, und nur, solange sie die von DENIS gegebene Gruppe oder ihre früheren haben: Eine Änderung, die jemand anderes dazwischen gemacht hat, bleibt. Lassen sich die Schnittstellen der Instanz nicht auflisten, sagt die regelmäßige Prüfung „nicht feststellbar“, nie „in Kraft“.

**DENIS prüft das, bevor es irgendetwas isoliert.** Für jede Netzwerkschnittstelle der Instanz sendet es einen *Probelauf* der Änderung (`ModifyNetworkInterfaceAttribute` mit `DryRun`: AWS antwortet mit `DryRunOperation`, wenn der Aufruf erlaubt wäre, und ändert nichts), einmal für das Zurücksetzen der Schnittstelle in die Gruppen, die sie jetzt hat, und einmal für das Geben der Quarantäne- oder Isolationsgruppe. Würde AWS eines davon ablehnen, sagt DENIS das in klaren Worten und fasst die Instanz nicht an: Es isoliert nie eine Instanz, die es nicht wieder aufheben könnte. Die Probeläufe sind zwei zusätzliche Anfragen je Schnittstelle, nur wenn eine Aktion angewendet wird, und sie zählen wie jeder andere Aufruf gegen die Anfragerate des Kontos (eine gedrosselte wird wie unten beschrieben abgewartet).

`DescribeNetworkInterfaces` lässt sich in EC2 nicht auf Ressourcen beschränken. **[verify]** in Ihrem Konto die genauen Ressourcen-ARNs, gegen die `ModifyNetworkInterfaceAttribute` geprüft wird (die Schnittstelle und jede ihr gegebene Sicherheitsgruppe). `ec2:CreateTags` und `ec2:DeleteTags` brauchen nur die neuen Aktionen (die alten Wege schreiben keine Tags): Ohne `CreateTags` wird eine neue Aktion abgelehnt und nimmt ihren Tausch zurück, sodass es nie einen Tausch ohne Markierung gibt. DENIS braucht nie `AuthorizeSecurityGroup*`, `RevokeSecurityGroup*`, `CreateSecurityGroup`, `DeleteSecurityGroup` oder irgendeine Netzwerk-ACL-Berechtigung, und ein Test stellt fest, dass der Code sie nie aufruft. Eine Bedingung auf den Tag `denis-owner` kann `DeleteTags` weiter einengen.

## Wie eine Instanz gefunden wird

Die alten Wege nehmen eine Instanz-ID. Die neuen Aktionen nehmen die **private IP-Adresse** der Instanz: DENIS fragt EC2 nach den Netzwerkschnittstellen mit dieser Adresse in der Region des Konnektors, findet die Instanz, an der sie hängen, und lehnt ab, wenn keine oder mehr als eine Instanz (zwei Netzwerke, die einen Bereich nutzen) sie hat. Es wendet dann die allgemeine Adressprüfung auf **jede** Adresse jeder Schnittstelle dieser Instanz an (eine zweite Schnittstelle kann DENIS selbst oder das Gateway tragen) und wendet die Schutzliste auf die Instanz-ID an.

## Markierungen an den Netzwerkschnittstellen

Jede Schnittstelle, die DENIS über die neuen Aktionen ändert, bekommt vier Tags: `denis-owner` (der Eigentümer-Tag dieser Installation), `denis-action` (die Aktions-ID), `denis-prior-groups` (die Gruppen, die sie hatte, durch Komma getrennt, oder `unknown`, wenn sie nicht in die 256 Zeichen passen, die ein Tag-Wert haben darf) und `denis-sg` (die Gruppe, die DENIS dort eingesetzt hat). Ihre eigenen Tags bleiben erhalten. DENIS entfernt seine eigenen, wenn die Aktion endet. Die Tags machen einen Tausch in der Konsole sichtbar und lassen DENIS einen Tausch finden, dessen Aktion beendet ist oder dessen Datensatz verloren ging (ein verwaistes Objekt, unter *Zustand* aufgeführt). DENIS setzt ein verwaistes Objekt nur anhand seines eigenen Datensatzes der Aktion zurück und nur, solange es noch die Gruppe trägt, die DENIS hineingetauscht hat. Ist der Datensatz verloren, lehnt DENIS ab und zeigt, was das Tag `denis-prior-groups` sagt: Prüfen Sie es und setzen Sie es selbst zurück, denn jeder, der Tags schreiben darf, kann es ändern.

**Ein Wiederherstellen überschreibt nie die Änderung eines anderen.** Wenn eine Aktion endet, setzt DENIS eine Schnittstelle nur zurück, solange sie noch nur die Gruppe trägt, die DENIS hineingetauscht hat. Hat ein Administrator ihr inzwischen andere Gruppen gegeben, lässt DENIS sie in Ruhe, nimmt nur seine eigenen Tags ab und sagt das im Ergebnis des Aufhebens: welche Schnittstelle, welche Gruppen sie statt der von DENIS gesetzten Gruppe (dem Tag `denis-sg`) trug, und dass DENIS sie nicht zurückgeändert hat. Ein solches Aufheben wird nie als schlichtes „entfernt“ gemeldet: Der Person wird gesagt, sich diese Schnittstelle in AWS anzusehen.

## Während eine Aktion aktiv ist

* **Die Isolierung hält nur, solange kein anderer Administrator die Gruppen ändert.** Eine Änderung der Sicherheitsgruppen von Hand (zum Beispiel eine offene Gruppe zur isolierten Schnittstelle hinzufügen) hebt die Isolierung auf, und AWS hat keinen Weg, das zu verbieten. DENIS kämpft nicht dagegen an.
* **Der Durchlauf.** Der Abgleich-Job liest jede aktive Aktion mindestens einmal pro Stunde und einmal nach jedem Start von AWS zurück. Trägt eine Schnittstelle einer isolierten Instanz die DENIS-Gruppe **und** eine weitere, hält DENIS die Aktion aktiv (sodass sie weiterhin zu ihrer Zeit endet), schreibt den Befund in die Verifikation der Aktion, hält `nac.drift_partial` im Audit-Protokoll fest und löst eine Benachrichtigung hoher Schwere aus, die die Schnittstelle und die Gruppen nennt. Derselbe Befund wird beim nächsten Durchlauf nicht erneut gemeldet. Ist die DENIS-Gruppe ganz verschwunden, wird die Aktion als von jemand anderem entfernt festgehalten, wie bei jedem Konnektor. **DENIS repariert es nicht von selbst:** Die Gruppen zurückzusetzen würde eine Änderung einer Person überschreiben, möglicherweise absichtlich, und welche der beiden richtig ist, muss die Person sagen. Die Schaltfläche *Jetzt prüfen* der Aktion führt dasselbe Lesen sofort aus.
* **Das Aufheben kann verzögert sein.** Der Ablauf-Job beginnt ein Aufheben 30 Sekunden nach der Endzeit (später, nie früher) und liest dann AWS zurück, bis er die alten Gruppen sieht, sodass die Gruppen etwa 30 bis 45 Sekunden nach der angezeigten Zeit zurückkommen (45 Sekunden wurden im Laborkonto gesehen, vor 4.7.0; seit 4.7.0 wacht der Job zur fälligen Sekunde auf, statt alle 10 Sekunden nachzusehen, auf AWS noch nicht gemessen). Ein Druck auf *Aufheben* wartet nicht die 30 Sekunden.

## Bereits offene Verbindungen

Eine Sicherheitsgruppe entscheidet über **neue** Verbindungen. AWS hält die bereits verfolgten Verbindungen am Leben, nachdem sich die Gruppen einer Schnittstelle geändert haben, sodass ein `ping` oder eine SSH-Sitzung, die vor der Aktion lief, eine Weile weiter funktionieren kann, während eine neue Verbindung sofort abgelehnt wird. Das wurde beim ersten Lauf gegen ein echtes AWS-Konto gesehen (3. November 2026, eu-central-1): Ein laufender `ping` lief nach dem Tausch weiter; ihn anzuhalten und einen neuen zu starten, zeigte die Sperre. Muss eine laufende Verbindung sofort enden, beenden Sie sie auch auf der Instanz, oder verwenden Sie die Isolationsgruppe, die auch keine ausgehende Regel hat, und starten Sie die Aktion vor der Sitzung, die Ihnen wichtig ist.

## Verhalten der Cloud

* **Letztendliche Konsistenz.** EC2 ist letztendlich konsistent: Ein Lesen unmittelbar nach einem Schreiben kann noch die alten Gruppen zeigen. DENIS liest erneut, höchstens viermal mit einer Pause, bis es sieht, was es geschrieben hat, und die Markierungen von DENIS. Ein Lesen, das weiterhin nicht übereinstimmt, lässt die Aktion *nicht bestätigt*, nie „durchgesetzt“.
* **Drosselung.** EC2 antwortet mit `RequestLimitExceeded` (HTTP 503) oder `Throttling`, wenn ein Konto zu schnell fragt. DENIS wartet mit einem Backoff von 0,5, 1 und 2 Sekunden und wiederholt die Anfrage höchstens dreimal. Eine weiterhin abgelehnte Anfrage hat nichts geändert.
* **Kein Vergleichen-und-Tauschen.** `ModifyNetworkInterfaceAttribute` ersetzt die Liste der Gruppen ohne Revision. Eine Änderung, die ein Administrator im Augenblick zwischen dem Lesen und dem Schreiben von DENIS macht, wird überschrieben; DENIS prüft unmittelbar vor dem ersten Schreiben, dass die Schnittstellen noch haben, was es gelesen hat, und lehnt ab, wenn nicht.
* **Region.** Ein Konnektor arbeitet in einer Region. Eine Instanz in einer anderen Region wird nicht gefunden.

## Was verifiziert ist

**In einem Labor-AWS-Konto (eu-central-1), 3. November 2026:** die Host-Sperre über die Isolationsgruppe und die Quarantäne nach privater IP-Adresse, die vier Tags, das Aufheben beim Ablauf, die Ablehnung für eine Adresse, die keine Instanz hat, die Ablehnung für geschützte Instanz-IDs und geschützte Netzwerke und (siehe *Bereits offene Verbindungen* oben), dass eine laufende Verbindung den Tausch überlebt, während eine neue abgelehnt wird. Dort nicht ausprobiert: IPv6, eine Instanz mit mehreren Netzwerkschnittstellen, eine Instanz hinter einem Load Balancer, eine zweite Region, Drosselung.

**Gegen das nachgebildete EC2 in `src/nac_aws/tests.rs`:** der Tausch jeder Schnittstelle mit ihren Markierungen, ein Wiederherstellen genau dessen, was da war (Ihre eigenen Tags bleiben), die Host-Sperre mit ihrer Isolationsgruppe, das Finden der Instanz nach Adresse (keine, zwei, eine Auflistung in Seiten), die Schutzliste auf die ID und auf jede Adresse der Instanz, ein bereits bestehender Tausch, ein abgelehnter Schreibvorgang, ein abgelehnter Tag (der Tausch wird zurückgenommen), eine verlorene Antwort, die zweite Schnittstelle abgelehnt (die Aktion bleibt teilweise angewendet, bis sie aufgehoben wird), Drosselung (begrenzt), ein nachhinkendes Lesen (begrenzt), ein Wiederherstellen, das eine geänderte Schnittstelle in Ruhe lässt, für einen Tag zu lange frühere Gruppen, die alten Wege (dieselben Aufrufe, dieselbe Wirkung, Zeilen aus früheren Versionen), verwaiste Objekte, die über die Markierung gefunden und nur zurückgesetzt werden, wenn sie sie tragen, die Ablehnungen durch Probeläufe (eine alte Gruppe, die DENIS nicht zurückgeben darf, eine Tauschgruppe, die es nicht geben darf), eine während der Sperre von Hand hinzugefügte Gruppe (das Aufheben sagt das und ändert nichts, der Durchlauf bemerkt es einmal und behält die Aktion) und der Ablauf.

Verhaltensweisen, die im Laborkonto nicht ausprobiert wurden und noch unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* Der IPv6-Filter `ipv6-addresses.ipv6-address` von `DescribeNetworkInterfaces` und der Filter `tag:<key>`, mit dem DENIS ein verwaistes Objekt über seine Markierung findet.
* Ein gedrosselter Aufruf wird mit dem Fehlercode `RequestLimitExceeded` oder `Throttling` beantwortet.
* Die IAM-Ressourcen-ARNs in der Richtlinie oben, außer `security-group/*`.

## Grenzen

* Sicherheitsgruppen sind **zustandsbehaftet**: Eine bereits verfolgte Verbindung kann weiterlaufen, bis sie inaktiv wird, und DENIS kann sie nicht beenden.
* Eine Instanz mit mehr Schnittstellen, als die Region in einer Auflistung meldet, wird in Seiten gelesen, bis zu 20 davon.
* Eine Instanz mit einer Sicherheitsgruppe je Schnittstelle behält nach dem Tausch eine Gruppe je Schnittstelle (die hineingetauschte Gruppe, an jeder Schnittstelle).
* Instanzen hinter einem Load Balancer oder einem NAT-Gateway werden über ihre eigene private Adresse gefunden, nicht über die Adresse, die ein Client sieht.

## Zugangsdaten

Eine langlebige IAM-Zugriffsschlüssel-ID (einfache Konfiguration) und ein geheimer Zugriffsschlüssel (`nac.aws.secret_access_key`), signiert mit AWS Signature Version 4. Eine angenommene Rolle wurde erwogen und verworfen: Sie verschiebt das langlebige Geheimnis nur um einen Schritt. Das Geheimnis wird nie in das Journal, das Audit-Protokoll oder eine Benachrichtigung geschrieben.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter, und für sie ändert sich nichts: derselbe Tausch jeder Schnittstelle nach Instanz-ID, dieselben Aufrufe (keine Tags, keine Adresssuche), dasselbe Wiederherstellen der ursprünglichen Gruppen jeder Schnittstelle. Ein Unterschied im Datensatz: Die ursprünglichen Gruppen einer Schnittstelle werden jetzt vor der ersten Änderung in die Undo-Daten des Datensatzes geschrieben und nicht mehr in sein Ziel; ein von einer früheren Version angelegter Datensatz behält sie im Ziel und wird trotzdem aufgehoben. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Id der Isolations-Sicherheitsgruppe (optional)**: Die Sicherheitsgruppe, die Sie für die Host-Sperre angelegt haben: gar keine Regeln, eingehend und ausgehend (entfernen Sie auch die standardmäßige ausgehende Regel „alles erlauben“), sodass eine Instanz, deren Schnittstellen nur diese Gruppe tragen, weder neue Verbindungen senden noch empfangen kann. DENIS tauscht nur die Gruppen der Schnittstellen und setzt die alten zurück und legt nie eine Regel darin an oder ändert eine. Lassen Sie das Feld leer, um die Host-Sperre auszuschalten.

## 4.5.0: Prüfungen und Aufhebungen

* **Die Region und der Zugriffsschlüssel werden** im Datensatz der Aktion festgehalten (`region`, `access_key_id`). Ihr Aufheben und
  Zurücklesen signieren für die Region, in der die Aktion gemacht wurde, auch nachdem sich die Region des Konnektors geändert hat. Die Schnittstellen werden
  nach ID angefragt: EC2 sagt dann, ob eine nicht existiert. Solange der Konnektor den Zugriffsschlüssel nutzt, mit dem die Aktion
  gemacht wurde, ist eine nicht existierende Schnittstelle verschwunden (eine beendete Instanz), wie zuvor; mit einem anderen Schlüssel (vielleicht
  einem anderen Konto) kann DENIS es nicht feststellen, daher bleibt die Prüfung *unbekannt*, und das Aufheben wird mit einem Satz abgelehnt, der
  sagt warum („put the old access key back, or check the interface and Resolve the action by hand“). Eine vor 4.5.0
  gemachte Aktion verwendet wie bisher die heutige Region und den heutigen Schlüssel.
* **In Kraft bezieht sich auf die Gruppen.** Eine Schnittstelle, die noch nur die Gruppe von DENIS trägt, ist isoliert, ob die Tags von DENIS
  noch daran sind oder nicht: Von einem Aufräumskript entfernte Tags lassen die Aktion mit einem Hinweis aktiv („DENIS's tags were
  removed ... the block is still in force“), und das Aufheben setzt die alten Gruppen wie festgehalten zurück. Einigen Schnittstellen
  die Gruppen zurückgegeben, während andere noch die Gruppe von DENIS tragen, und eine nach der Sperre ohne die Gruppe von DENIS an die Instanz
  angehängte Schnittstelle lassen die Aktion ebenfalls mit einem Hinweis aktiv. Erst wenn keine festgehaltene Schnittstelle die
  Gruppe mehr trägt, wird die Aktion als anderswo entfernt festgehalten.
* **Ein Rückgängigmachen unmittelbar nach einem abgelehnten Schritt** (ein abgelehnter Tag, eine abgelehnte zweite Schnittstelle) liest, bis es den eigenen
  Tausch von DENIS sieht, und setzt die alten Gruppen zurück, auch wenn die Antwort von EC2 noch nachhinkt.
* **Der alte Weg lehnt** eine Instanz ab, deren irgendeine Schnittstelle die Quarantäne- oder die Isolationsgruppe oder einen DENIS-Tag aus einer anderen Aktion trägt: Sein Aufheben würde sonst die Gruppe jener Aktion zurücksetzen.

## 4.6.2: nur EC2s „nicht gefunden“ beweist, dass eine Schnittstelle verschwunden ist

Aus dem Code dokumentiert. Eine erfolgreiche Antwort, die eine festgehaltene Schnittstelle nicht auflistet (eine leere oder abgeschnittene Antwort, eine andere
Form), ist „nicht feststellbar“; nur `InvalidNetworkInterfaceID.NotFound` von EC2, dort gefragt, wo die Aktion gemacht wurde, beweist, dass sie verschwunden ist. Eine
Antwort ohne die Menge der Schnittstellen ist ein Fehler, nie eine leere Liste. Die Aktion hält auch den Endpunkt fest, über den sie gemacht wurde;
nutzt der Konnektor einen anderen, ist „nicht gefunden“ ebenfalls „nicht feststellbar“.

## 4.10.1: Gateway-Fehler und Aufhebungen

Aus dem Code dokumentiert.

* Ein Fehler ohne EC2-Fehlercode (`502` oder `504` eines Gateways) lässt den Ausgang einer Änderung offen: Die Aktion
  ist nicht bestätigt und kann aufgehoben werden. Vorher wurde sie als abgelehnt festgehalten.
* Ein Aufheben versucht jede Schnittstelle der Instanz. Eine, die nicht zurückgesetzt werden kann (ihre frühere
  Sicherheitsgruppe wurde gelöscht, der Schlüssel darf keine Tags entfernen), hält die Aktion offen und wird genannt;
  die anderen werden zurückgesetzt.

<!-- source-sha256: 2be8184a0450821c892b0a3eace237a37cbd423371ab55a564a77f85692d0f4d -->
