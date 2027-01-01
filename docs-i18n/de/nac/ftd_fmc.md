# Durchsetzung: Cisco Secure Firewall Management Center (FMC)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/ftd_fmc.md).*

Steuert Cisco-Secure-Firewall-Threat-Defense-Firewalls (FTD), die zentral verwaltet werden (früher Firepower Management Center).

Status: **Gerät blockieren über das dynamische Objekt ist in der Cisco-DevNet-Sandbox auf einem virtuellen FMC 7.7.12 am 29. Oktober 2026 verifiziert. Alles andere an diesem Konnektor ist Experimentell.** „Verifiziert“ bedeutet genau das, was ausgeführt wurde: *Verbindung testen*; der Plan; das Anwenden, das `enforced` endete (die Adresszuordnung wurde dem dynamischen Objekt hinzugefügt, bestätigt durch das Zurücklesen von DENIS und durch eine unabhängige, neue Anmeldung am FMC); das Aufheben, das `restored` endete (die Zuordnung war wieder weg, auf dieselbe Weise bestätigt); und das Testobjekt wurde danach gelöscht. Es war ein virtuelles FMC, kein physisches Gerät, und DENIS nennt es nicht echte Ausrüstung. Noch Experimentell, nur gegen ein nachgebildetes FMC in den eigenen Tests von DENIS geprüft: die Sperre über eine Netzwerkgruppe (mit Deployment), die Quarantäne (dynamisches Objekt und Netzwerkgruppe) und die Datenflusssperre mit einer Sperrregel. Sitzungen beenden ist über die REST-API von FMC nicht möglich.

Laborbetrieb: Gerät blockieren über das dynamische Objekt braucht keinen der beiden Laborschalter. Jede andere Aktion dieses Konnektors braucht beide Schalter unter *Einstellungen → Reaktionsrichtlinie*: *Experimentelle Konnektoren erlauben (Laborbetrieb)* und *Experimentelle Aktionen erlauben (Laborbetrieb)*, und trägt das Experimentell-Kennzeichen. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

Diese Seite ist für ein FTD-Gerät, das von einem FMC verwaltet wird. Ein auf dem Gerät selbst verwaltetes FTD (FDM) ist ein anderer Konnektor.

## Zwei Wege zu handeln, und welcher zu wählen ist

| | Dynamische Objekte | Netzwerkgruppen und Deployments |
|---|---|---|
| Verwendet für | Gerät blockieren, Quarantäne | Gerät blockieren, Quarantäne, **Datenfluss sperren** |
| Was DENIS schreibt | Eine Adresse, die den *Zuordnungen* eines von Ihnen angelegten dynamischen Objekts hinzugefügt (und später daraus entfernt) wird | Ein Host-Objekt, in eine von Ihnen angelegte Netzwerkgruppe aufgenommen (oder für einen Datenfluss eine sperrende Zugriffsregel oben in der Zugriffsrichtlinie), dann ein **Deployment** |
| Deployment | **Keines.** FMC überträgt die Änderung an die Geräte (braucht FMC 7.0 oder neuer, **[verify]**) | **Ja.** Ein Job, der Sekunden bis etwa zehn Minuten dauert |
| Ausstehende Änderungen anderer | Nicht angefasst | Ein Deployment trägt jede ausstehende Änderung auf den aufgeführten Geräten mit, daher **lehnt DENIS ab**, solange ein anderer Administrator welche hat |
| Geschwindigkeit | Sekunden | Minuten |

Verwenden Sie dynamische Objekte, wenn Sie können. Verwenden Sie Netzwerkgruppen, wenn Ihre FMC-Version keine API für dynamische Objekte hat oder wenn Sie einen einzelnen Datenfluss sperren wollen. Auf einem FMC, auf dem auch andere arbeiten, bevorzugen Sie dynamische Objekte: Ein Deployment veröffentlicht die ausstehenden Änderungen aller auf den aufgeführten Geräten, und DENIS weigert sich bereitzustellen, solange es welche gibt.

## Was DENIS tun kann

| Aktion | Methode | Was DENIS schreibt | Was es nicht tut |
|---|---|---|---|
| **Gerät blockieren** | `dynamic_object` | Die Adresse des Geräts als Zuordnung des dynamischen Objekts, das Sie für Sperren benannt haben. | Es legt nie die Zugriffsregel an oder ändert sie, die das Objekt verwendet. Es entfernt nur eine Adresse, die es selbst eingesetzt hat, und lehnt eine Adresse ab, die bereits im Objekt ist. |
| **Gerät blockieren** | `network_group` | Ein Host-Objekt `denis-<tag>-<id>`, in die von Ihnen für Sperren benannte Netzwerkgruppe aufgenommen, dann ein Deployment auf die von Ihnen aufgeführten Geräte. | Es legt nie die Regel an oder ändert sie, die die Gruppe verwendet. Es lehnt eine leere Gruppe ab und nimmt nie das letzte Mitglied aus einer Gruppe. |
| **Quarantäne** | `quarantine_dynamic_object`, `quarantine_network_group` | Dasselbe, in ein zweites dynamisches Objekt oder eine Netzwerkgruppe, das Sie für die Quarantäne angelegt haben. | Es legt nie eine Erlaubnisregel an und ändert Ihre Regeln nie. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Zugriffsregeln für dieses Objekt oder diese Gruppe (DHCP, DNS, ein Remediation-Server). DENIS prüft sie nicht. |
| **Datenfluss sperren** | `deny_rule` | Eine **sperrende** Zugriffsregel `denis-<tag>-<id>` für genau einen Quellhost, Zielhost und optional ein Protokoll und einen Port oder Portbereich, oben in die von Ihnen benannte Zugriffsrichtlinie gesetzt und dort geprüft, plus ein Host-Objekt je Adresse, dann ein Deployment. Bei beiden Richtungen: eine zweite Regel `denis-<tag>-<id>-r`. | Nur mit dem Schalter je Instanz *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. Nur sperren: Kein Codepfad baut eine Allow-, Trust- oder Monitor-Regel. Nie ein Netzwerk, ein Name oder eine andere Adresse als die beiden Hosts. ICMP wird nicht gebaut. |
| Port deaktivieren | Nicht verfügbar | | Eine Firewall hat keinen Access-Port, den DENIS ausschalten kann. |
| Sitzungen beenden | Nicht verfügbar | | FMC hat keinen REST-Aufruf, der die Verbindungen einer Adresse beendet. |

Jedes Objekt, das DENIS anlegt, trägt `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` in seiner Beschreibung (ein Host-Objekt) oder seinem Kommentar (eine Zugriffsregel). Den Text, den Sie als Begründung eingetippt haben, sendet DENIS nie an das FMC. DENIS löscht nur Objekte, die seinen eigenen Eigentümer-Tag tragen. Ein Objekt mit einem Namen im DENIS-Stil, das den Tag nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt.

Eine Zuordnung in einem dynamischen Objekt ist nur eine Adresse: Sie hat keinen Namen und keine Beschreibung und trägt daher keine Markierung. DENIS hält in den Undo-Daten der Aktion fest, dass die Adresse vorher nicht im Objekt war, und nimmt sie nur aufgrund dieses Datensatzes wieder heraus. Zuordnungen werden daher nicht als verwaiste Objekte aufgeführt.

## Das Deployment

Eine Änderung in der Konfiguration des FMC bewirkt auf einem Gerät nichts, bis ein Deployment-Job sie überträgt, und **ein Deployment trägt jede ausstehende Änderung auf den genannten Geräten mit, wer auch immer sie gemacht hat, und betrifft jedes Gerät darin.** Das ist die wichtigste Tatsache über Netzwerkgruppen und Regeln auf einem FMC, und DENIS behandelt das Deployment als Teil der Aktion, nicht als Fußnote:

* **DENIS weigert sich bereitzustellen, solange jemand anderes ausstehende Änderungen hat.** Vor dem ersten Schreiben liest es die ausstehenden Änderungen der von Ihnen aufgeführten Geräte (`deployabledevices` und `pendingchanges`, wer jede gemacht hat) und lehnt ab, wenn eine zu einem anderen Konto gehört. Kann es nicht lesen, wer sie gemacht hat, lehnt es ebenfalls ab. Es liest sie direkt vor dem Bereitstellen erneut. Ihre eigene frühere unfertige DENIS-Arbeit, mit demselben FMC-Konto gemacht, zählt nicht.
* **Auf das Deployment wird gewartet.** DENIS startet den Job und fragt seinen Status bis zu zehn Minuten lang ab, auch beim Aufheben. Der Dialog Reagieren, der Plan und das Aufheben sagen das (4.11.0). Die Aktion bleibt *ausstehend*, während es wartet, und die Schritte halten fest, wie lange es dauerte.
* **Ein Deployment wird nie angenommen.** Die Aktion ist nur *enforced*, wenn der Job Erfolg gemeldet hat, die aufgeführten Geräte nichts Ausstehendes zeigen und die Konfiguration so zurückgelesen wird, wie DENIS sie geschrieben hat. Ein Job, der beim Ende des Wartens noch läuft oder dessen Antwort verloren geht, lässt die Aktion *unconfirmed*: Sie bleibt aktiv, läuft wie jede andere ab, und eine spätere Prüfung oder ein Aufheben klärt es.
* **Ein fehlschlagendes Deployment veröffentlicht nichts.** DENIS löscht seine eigenen ausstehenden Objekte (dafür ist kein Deployment nötig, weil nichts bereitgestellt wurde). Die Aktion endet *failed*. Wird selbst dieses Entfernen abgelehnt, endet sie *partial* und bleibt aufhebbar.
* **Das Aufheben** stellt den Rückzug erneut bereit, wenn etwas von der Aktion die Geräte erreicht haben kann (ein Deployment, das ohne brauchbare Antwort endete, zählt). Ein Aufheben, das ein Deployment braucht, während ein anderer Administrator ausstehende Änderungen hat, **ändert nichts und bleibt aktiv**, laut, und wird später erneut versucht.
* **Welche Geräte.** Das Deployment geht an die Geräte, die in den Einstellungen des Konnektors nach Name oder ID aufgeführt sind, und nur an sie. Eine Zugriffsrichtlinie, die auch anderen Geräten zugewiesen ist, lässt diese Geräte mit einer ausstehenden Änderung zurück, die niemand bereitstellt; weisen Sie sie nur den aufgeführten Geräten zu.
* **Unterbrechung.** Je nachdem, was sonst ausstehend ist, kann ein Deployment die Datenverkehrsprüfung auf einem Gerät kurz unterbrechen (FMC startet bei manchen Änderungen den Prüfprozess neu, **[verify]**). Der Plan sagt das für jede Aktion, die bereitstellt.

Änderungen an dynamischen Objekten brauchen nichts davon und werden nicht durch die ausstehenden Änderungen anderer zurückgehalten.

## Einrichtung

1. **Ein eigenes FMC-Konto** für DENIS mit REST-API-Zugriff. Seine Rolle muss Objekte lesen und schreiben (Netzwerkobjekte, Netzwerkgruppen und für dynamische Objekte dynamische Objekte), die Zugriffsrichtlinie lesen und schreiben (nur für Datenflusssperren), Geräte lesen und Konfiguration bereitstellen (nur für Netzwerkgruppen und Datenflusssperren) dürfen. Eine benutzerdefinierte Rolle mit genau diesen Rechten ist besser als Administrator (**[verify]** die genauen Berechtigungsnamen Ihrer FMC-Version). Beschränken Sie die Anmeldung des Kontos auf den DENIS-Rechner, wenn Ihr FMC das erlaubt. Verwenden Sie ein anderes Konto als die, die Personen in der Weboberfläche verwenden: Ausstehende Änderungen werden nach Kontoname unterschieden, und die eigenen von DENIS sind die, die es nicht stören. Eine neue Anmeldung mit demselben Konto kann außerdem das Token der früheren Sitzung beenden (auf FMC 7.7.12 gesehen: „Access token invalid“, während eine Person mit dem Konto von DENIS angemeldet war).
2. **Sperrobjekt (Modus dynamisches Objekt).** Legen Sie im FMC ein dynamisches Objekt vom Typ IP an (*Objects → Object Management → Dynamic Objects*) und **Ihre eigene Zugriffsregel**, die Datenverkehr von oder zu ihm sperrt, weit oben in der Richtlinie. Tragen Sie seinen Namen unter *Name des dynamischen Sperr-Objekts* ein.
3. **Sperrgruppe (Modus Netzwerkgruppe, optional).** Legen Sie eine Netzwerkgruppe mit **mindestens einem Mitglied** an (ein Platzhalterhost wie 192.0.2.255, eine nie geroutete Dokumentationsadresse) und Ihre eigene Regel, die sie sperrt. FMC behält keine leere Gruppe, und DENIS weigert sich, eine leere zu verwenden. Tragen Sie ihren Namen unter *Name der Sperr-Netzwerkgruppe* ein.
4. **Quarantäneobjekt oder -gruppe (optional).** Dasselbe für die Quarantäne, und **Ihre eigenen Zugriffsregeln**, die erlauben, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und den Rest sperren. Leer lassen, um die Quarantäne auszuschalten.
5. **Geräte für die Bereitstellung** (Modi Netzwerkgruppe und Datenfluss): die FTD-Geräte nach Name oder ID, wie das FMC sie anzeigt.
6. **Zugriffsrichtlinie** (nur Datenflusssperren): der Name der Zugriffsrichtlinie, in die DENIS seine Sperrregeln schreibt.
7. *Netzwerk → Ausstattung* → **Cisco Secure Firewall Management Center (FMC)** → **Hinzufügen…**: Basis-URL, Benutzername, Passwort, optional die Domäne, die Objekte und Gruppen oben, die Geräte, die Richtlinie, *Diese IP-Adressen nie blockieren* (DENIS selbst, das Gateway, das FMC, die Verwaltungsadressen der FTDs). Bei einem selbstsignierten FMC-Zertifikat fügen Sie das Zertifikat unter *Angeheftetes FMC-Zertifikat* ein, statt die Prüfung auszuschalten.
8. **Datenflusssperren:** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Zugriffsregeln auf dieser Firewall schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Regel an; eine vorher angelegte wird beim Aufheben ihrer Aktion trotzdem entfernt. Das Einschalten braucht erneut Ihr Passwort und wird ins Audit-Protokoll geschrieben. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## Wie eine Datenflusssperre aussieht

Die Regel ist `denis-<tag>-<id>`, Aktion **BLOCK** (nicht Blockieren mit Reset), Quelle ein Host-Objekt `denis-<tag>-<id>-src`, Ziel `denis-<tag>-<id>-dst` und für ein Protokoll das Zielport-Literal (TCP ist Protokoll 6, UDP 17, ein einzelner Port oder ein Bereich, oder das ganze Protokoll, wenn kein Port angegeben ist), am Anfang der Verbindung protokolliert. Sie wird im verbindlichen (mandatory) Abschnitt mit *insert before rule 1* angelegt und steht damit zuerst. DENIS liest dann die Regeln zurück: Nur die eigenen Regeln von DENIS (gleicher Eigentümer-Tag) dürfen davor stehen. Ist sie nicht oben gelandet, entfernt DENIS sie, und die Aktion endet *failed*. Nach dem Deployment prüft es dasselbe erneut. Eine leere Richtlinie nimmt keine Position an. Die regelmäßige Prüfung aktiver Aktionen liest die Regeln in der Zugriffsrichtlinie, in die die Aktion sie geschrieben hat (ihre ID wird festgehalten), nicht in der, die die Einstellungen heute nennen; ein FMC, das nicht erreicht werden kann, die Anmeldung ablehnt oder einen Fehler antwortet, ist *nicht feststellbar*, nie *entfernt* (4.6.1).

Regeln, die die Richtlinie von einer übergeordneten Zugriffsrichtlinie erbt, und Prefilter-Regeln werden vor den Regeln dieser Richtlinie ausgewertet und können den Datenfluss trotzdem erlauben. DENIS kann sie nicht sehen; der Plan sagt das. FTD-Zugriffsregeln gleichen die echten (nicht übersetzten) Adressen ab, sodass ein Ziel hinter einem statischen NAT über seine echte Adresse getroffen wird, nicht über seine öffentliche: Nennen Sie in der Sperre die echte Adresse (von Cisco für die ASA dokumentiert und in seinen Beispielen für die FTD gezeigt; von uns nicht auf einem Gerät verifiziert). Bereits offene Verbindungen können weiterlaufen, bis das Gerät sie neu bewertet.

## Tokens, Domänen und Grenzen der API

* **Anmeldung.** DENIS meldet sich zu Beginn jeder Aktion mit Name und Passwort des Kontos an (Basic-Authentifizierung, eine Token-Anfrage) und behält danach kein Token. Verwenden Sie ein Konto nur für DENIS: Eine weitere Anmeldung mit demselben Konto kann das Token von DENIS mitten in einer Aktion beenden. Ein Token gilt 30 Minuten; läuft eines mitten in einer Aktion ab, erneuert DENIS es (bis zu drei Erneuerungen) und meldet sich dann erneut an. Das Passwort geht nur in den Header `Authorization` der Token-Anfrage, wird aus dem verschlüsselten Secret-Speicher gelesen und nie protokolliert oder in das Journal geschrieben.
* **Domänen.** Ohne Domänennamen wird die Standarddomäne des Kontos verwendet. Eine nach Name oder UUID angegebene Domäne wird in der Liste nachgeschlagen, die das FMC bei der Anmeldung zurückgibt, und DENIS weigert sich zu laufen, wenn das Konto keinen Zugriff darauf hat. Solange der Konnektor aktive Aktionen hat, wird eine Änderung der Domäne wie eine Änderung der Adresse abgelehnt (*active enforcement actions*): Ihr Aufheben würde in der anderen Domäne suchen. Dasselbe gilt für die Domäne eines Check-Point-Multi-Domain-Servers.
* **Ratenbegrenzung.** Die FMC-API nimmt von einer Adresse etwa 120 Anfragen pro Minute an (**[verify]**). DENIS drosselt sich darunter. Antwortet das FMC mit 429, wartet es die angegebene `Retry-After` ab (höchstens 30 Sekunden, höchstens dreimal) und wiederholt die Anfrage, die nicht verarbeitet wurde. Läuft das Warten aus, wird die Aktion ohne Änderung abgelehnt und nie als „unbekannt“ markiert.
* **Listen** werden Seite für Seite gelesen, höchstens 40 Seiten zu 200.
* **Verlorene Antworten.** Ein Schreibvorgang, den das FMC angenommen hat, dessen Antwort aber verloren ging, ist *unbekannt*: DENIS liest das Ergebnis zurück, und die Objektnamen sind deterministisch, sodass ein erneuter Versuch findet, was schon da ist, statt ein zweites anzulegen.
* **Eines nach dem anderen.** Für eine Netzwerkgruppe (als Ganzes ersetzt) und für Regeln hält DENIS je Konnektor eine Sperre, während es arbeitet, liest die Gruppe direkt vor dem Schreiben erneut und prüft danach, dass nichts fehlt, was in der Gruppe war. Hat jemand anderes die Gruppe in diesem Moment geändert und ging ein Eintrag verloren, setzt DENIS ihn zurück und hält an.

## Verwaiste Objekte

DENIS listet Host-Objekte und Zugriffsregeln auf, die seinen Eigentümer-Tag tragen, aber zu keiner aktiven Aktion gehören, und entfernt eines nur, wenn Sie das verlangen, und nur, wenn es den Tag trägt. Ein entferntes Host-Objekt wird zuerst aus Ihren Sperr- und Quarantänegruppen genommen (ohne je eine Gruppe leer zu lassen). Das Entfernen eines verwaisten Objekts stellt bereit, wenn Geräte aufgeführt sind, mit derselben Ablehnung, solange ein anderer Administrator ausstehende Änderungen hat. Objekte mit einem anderen Eigentümer-Tag gehören zu einer anderen DENIS-Installation und werden ignoriert.

## Was verifiziert ist

**Gegen ein laufendes FMC, 29. Oktober 2026.** Secure Firewall Management Center 7.7.12 in der Cisco-DevNet-Sandbox (ein geteiltes FMC mit einem verwalteten virtuellen FTD 7.2.9), mit dem veröffentlichten DENIS 4.3.0. Dies war ein Test der REST-API: Dort wurde nichts bereitgestellt, und es ist kein Test auf Hardware.

* `POST /api/fmc_platform/v1/auth/generatetoken` mit Basic-Authentifizierung antwortet mit 204 und dem Access-Token, dem Refresh-Token und `DOMAIN_UUID` in Headern, deren Namen in anderer Schreibweise kommen als dokumentiert (DENIS liest Header-Namen ohne Beachtung der Groß- und Kleinschreibung).
* Auflistungen von Serverversion, Geräten, Netzwerkgruppen, Hosts, Netzwerken, dynamischen Objekten und Zugriffsrichtlinien; das Anlegen und Löschen eines dynamischen Objekts.
* Die Zuordnungsaufrufe. DENIS 4.3.0 sendete `POST .../object/dynamicobjects/{id}/mappings?action=add` (und `?action=remove`), was FMC 7.7.12 mit HTTP 400 ablehnt („Invalid query parameter for the POST operation“): FMC hat keinen Parameter `action`, und jedes `DELETE` auf den Zuordnungen wird ebenfalls abgelehnt. Die Formen, die funktionieren und die DENIS jetzt verwendet:
  * hinzufügen: `POST .../object/dynamicobjects/{id}/mappings` mit `{"mappings": ["192.0.2.77"]}` (201);
  * entfernen: `POST .../object/dynamicobjectmappings` mit `{"remove": [{"mappings": ["192.0.2.77"], "dynamicObject": {"id": "...", "name": "...", "type": "DynamicObject"}}]}` (201); derselbe Endpunkt nimmt `{"add": [...]}`;
  * zurücklesen: `GET .../object/dynamicobjects/{id}/mappings` (DENIS liest `items[]` als einfache Adressen oder Objekte mit `mapping` sowie `mappings[]`).
* Ein Plan für eine Sperre über ein dynamisches Objekt.

**Gegen das nachgebildete FMC** in `src/nac_ftd_fmc/tests.rs` und `src/nac_ftd_fmc/tests/orch_tests.rs` (die Nachbildung lehnt den Parameter `action` wie das echte ab): Anmeldung, das Nachschlagen der Domäne, Token-Erneuerung und -Verlängerung, Blättern, Drosselung, Behandlung von 429 und das angeheftete Zertifikat; *Verbindung testen* der Konsole (nur lesend); Zuordnungen in dynamischen Objekten (Hinzufügen, Entfernen über den Sammelendpunkt, das Zurücklesen von Vorhandensein und Fehlen, eine bereits vorhandene Adresse, ein fehlendes Objekt oder eines vom falschen Typ, verlorene Antworten); Sperren und Quarantäne über Netzwerkgruppen mit Deployment (Host-Objekt, Gruppenschreiben, Deployment, Aufheben mit einem zweiten Deployment); ausstehende Änderungen eines anderen Administrators (zur Planzeit, zwischen Plan und Anwenden, nicht lesbar und beim Aufheben); ein Deployment, das langsam ist, fehlschlägt, abgelehnt wird oder nie endet; eine leere Gruppe und das letzte Mitglied; eine Gruppe, die beim Schreiben ein Mitglied verliert; fremde Objekte mit Namen im DENIS-Stil; Datenflussregeln (Position, beide Richtungen, Port, leere Richtlinie, eine nicht oben gelandete Regel, abgelehntes Anlegen, verlorene Antwort); verwaiste Objekte nach Markierung.

**Nicht verifiziert:** ob die verwalteten Geräte dann die Zuordnung des dynamischen Objekts durchsetzen; die Quarantäne; der Modus Netzwerkgruppe und Datenflussregeln (sie brauchen ein Deployment, das auf dem geteilten Sandbox-FMC nicht durchgeführt wurde); verwaiste Objekte; Hochverfügbarkeit.

Verhaltensweisen, die noch unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* Die Geräte erhalten eine Änderung der Zuordnung in einem dynamischen Objekt **ohne Deployment** (FMC 7.0 oder neuer).
* Ein `PUT` auf eine Netzwerkgruppe ersetzt die Liste `objects` und nimmt den Body so an, wie er gelesen wurde, ohne `links` und `metadata`. FMC behält keine leere Gruppe.
* `POST .../policy/accesspolicies/{id}/accessrules?section=mandatory&insertBefore=1` setzt die Regel an die erste Stelle; das Auflisten der Regeln gibt sie in Auswertungsreihenfolge zurück; `newComments` kommen als `commentHistoryList` zurück. Ein Regelname darf 50 Zeichen lang sein (die von DENIS sind höchstens 40).
* `GET .../deployment/deployabledevices` listet die Geräte mit ausstehenden Änderungen auf; `GET .../deployabledevices/{id}/pendingchanges` nennt, wer sie gemacht hat (`lastUser`); `POST .../deployment/deploymentrequests` antwortet mit einem Task, dessen Status `GET .../job/taskstatuses/{id}` meldet (Erfolg, läuft, fehlgeschlagen).
* Das Anlegen oder Löschen eines Host-Objekts, das keine Richtlinie verwendet, lässt ein Gerät keine ausstehenden Änderungen zeigen.
* Die Zahl der Anfragen, die die API erlaubt (120 pro Minute), die Lebensdauer des Tokens (30 Minuten) und die drei Erneuerungen.
* Ob ein Deployment den Prüfprozess neu startet und was währenddessen mit dem Datenverkehr geschieht, hängt von den Änderungen ab, die es trägt, und von Ihren FTD-Einstellungen.

## Grenzen

* Nur Netzwerkobjekte und -gruppen, Zugriffsregeln und dynamische Objekte. Keine NAT-, Prefilter-, Intrusion- oder Datei-Richtlinie wird gelesen oder geschrieben.
* Die Regelposition ist oben im verbindlichen Abschnitt einer Zugriffsrichtlinie. Kein anderer Anker wird angeboten.
* IPv4- und IPv6-Hosts, nie ein Netzwerk, ein Bereich oder ein Name.
* Datenverkehr zwischen zwei Geräten im selben Subnetz läuft nicht durch die Firewall, und keine Regel darauf stoppt ihn.
* Eine Zuordnung in einem dynamischen Objekt hat keine Markierung, daher kann DENIS Zuordnungen, die es aus den Augen verloren hat, weder auflisten noch aufräumen.
* Keine Vererbungslogik für Multi-Domain-Unterdomänen: Objekte werden in der einen Domäne gelesen und geschrieben, die Sie nennen.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Multi-Domain-Domänenname (optional)**: Die FMC-Domäne, in der DENIS arbeitet, nach Name oder UUID. Leer lassen, um die Standarddomäne dieses Kontos zu verwenden. Das Konto muss Objekte in dieser Domäne lesen und schreiben dürfen.
- **Name des dynamischen Sperr-Objekts**: Das dynamische Objekt, das Sie für Sperren angelegt haben. DENIS fügt seinen Zuordnungen eine gesperrte Adresse hinzu und nimmt sie wieder heraus. FMC überträgt die Änderung ohne Deployment an die Geräte (braucht FMC 7.0 oder neuer). Sie schreiben die Zugriffsregel, die Datenverkehr von oder zu diesem Objekt sperrt; DENIS legt sie nie an und ändert sie nie. Leer lassen, um diese Art des Sperrens auszuschalten.
- **Name des dynamischen Quarantäne-Objekts (optional)**: Das dynamische Objekt, das Sie für die Quarantäne angelegt haben. DENIS verschiebt ein Gerät hinein und zurück, und sonst nichts: Was es erreichen darf, entscheiden Ihre eigenen Zugriffsregeln. DENIS legt nie eine Erlaubnisregel an. Leer lassen, um diese Art der Quarantäne auszuschalten.
- **Name der Sperr-Netzwerkgruppe (optional)**: Eine Netzwerkgruppe, die Sie für Sperren angelegt haben, mit einem Deployment statt eines dynamischen Objekts verwendet. DENIS fügt ihr ein Host-Objekt hinzu und stellt dann auf die unten aufgeführten Geräte bereit. Die Gruppe muss bereits mindestens ein Mitglied haben. Ein Deployment trägt jede ausstehende Änderung auf diesen Geräten mit, daher weigert sich DENIS zu schreiben, solange ein anderer Administrator dort ausstehende Änderungen hat.
- **Name der Quarantäne-Netzwerkgruppe (optional)**: Eine Netzwerkgruppe, die Sie für die Quarantäne angelegt haben, mit Deployment verwendet. DENIS fügt ihr ein Host-Objekt hinzu und nimmt es wieder heraus und stellt jedes Mal bereit. Was die Gruppe erreichen darf, entscheiden Ihre eigenen Zugriffsregeln. Die Gruppe muss bereits mindestens ein Mitglied haben.
- **Geräte für die Bereitstellung (Namen oder IDs)**: Die FTD-Geräte, die nach einer Änderung im Modus Netzwerkgruppe oder Zugriffsregel ein Deployment erhalten. Ein Deployment ändert jedes ausstehende Element auf diesen Geräten, nicht nur die von DENIS, und kann etwa zehn Minuten dauern. Nicht mit dynamischen Objekten verwendet.
- **Zugriffsrichtlinie für Sperrregeln (optional)**: Die Zugriffsrichtlinie, oben in die DENIS seine Sperrregeln für Datenflüsse schreibt. Nur für Datenflusssperren nötig. Sie muss den oben aufgeführten Geräten zugewiesen sein, sonst behalten diese Geräte eine ausstehende Änderung, die niemand bereitstellt.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine sperrende Zugriffsregel (zwei für beide Richtungen) oben in der oben genannten Zugriffsrichtlinie anlegen, mit denis-... und DENIS managed markiert, sie bereitstellen und wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an und verwendet nie eine andere Adresse als die beiden Hosts des Datenflusses. Ein Deployment betrifft jedes Gerät darin und kann etwa zehn Minuten dauern. Eine falsche Sperrregel kann Datenverkehr abschneiden: Schalten Sie dies nur ein, wenn Sie das hinnehmen.

## 4.5.0: Prüfungen, Deployments und das Token

* **Eingerichtet, aber noch nicht bereitgestellt.** Bei der Netzwerkgruppe und der Datenflusssperre behält die stündliche Prüfung eine Aktion, die
  wie geplant auf dem FMC steht, aber nicht bereitgestellt ist, aktiv und unbestätigt, statt sie zu schließen; ausstehende Änderungen an der
  Gruppe oder der Zugriffsrichtlinie zählen nur dann als die dieser Aktion, wenn kein Deployment davon abgeschlossen ist. Eine Datenflussregel, die nicht
  mehr an erster Stelle oder nicht mehr wie geplant ist, lässt die Aktion mit einem Hinweis aktiv.
* **Ein Stopp während des Wartens auf das Deployment**: „deploy started“ wird vor dem Warten festgehalten, sodass das Aufheben seine
  Entfernung bereitstellt.
* **Ein fehlgeschlagenes Deployment auf mehrere Geräte** kann auf einigen davon durchgegangen sein: Die Aktion bleibt offen
  (unbestätigt), und ihr Aufheben stellt die Entfernung bereit („The FMC reported that the deployment failed, on at least one
  of the devices ...“). Bei einem Gerät gilt ein fehlgeschlagenes Deployment weiterhin als „nichts wurde bereitgestellt“.
* **Ein Token je FMC und Benutzer.** Die Clients von DENIS teilen sich im Prozess ein Token (beste Vermutung aus dem
  dokumentierten Verhalten, dass eine neue Anmeldung desselben Benutzers das frühere Token beenden kann), sodass ein Zurücklesen nicht mehr
  das Token einer Aktion beendet, die auf ihr Deployment wartet. Das Drosselungsfenster ist weiterhin je Client.

## 4.6.2: umbenannte Objekte und unlesbare Antworten

Aus dem Code dokumentiert; nicht auf einem FMC ausprobiert.

* Das dynamische Objekt und die Netzwerkgruppe einer Aktion werden nach ihrem Namen, dann nach der von der Aktion festgehaltenen ID gefunden, sodass eine
  Umbenennung im FMC vom Aufheben mitverfolgt wird. Eines, das unter keinem gefunden wird, während der Host von DENIS noch da ist, ist „nicht feststellbar“:
  Nichts wird entfernt, und die Aktion bleibt offen.
* Der Host von DENIS in der Gruppe mit einer anderen Adresse oder bearbeiteten Beschreibung ist eine Abweichung, nicht verschwunden; ein Host, der
  wegen bearbeiteter Beschreibung stehen gelassen wird, hält das Aufheben nicht zurück.
* Eine 200-Antwort, deren Body nicht gelesen werden kann, eine Zuordnungsliste, die in einer Antwort fehlt, die nicht sagt, dass sie leer ist
  (`paging.count` 0), und eine Zuordnung, deren Adresse DENIS nicht lesen kann, sind Fehler, nie „keine Zuordnung“.

* Eine im FMC umbenannte Sperrregel einer Datenflusssperre (sie trägt noch die Markierung von DENIS und nennt die eigenen Hosts der Aktion) ist eine
  Abweichung, nie „verschwunden“; das Aufheben entfernt sie. Ein Host des Datenflusses, dessen Beschreibung bearbeitet wurde, wird vom Aufheben stehen gelassen und
  hält sein Zurücklesen nicht mehr zurück.
* „Nie bereitgestellt“ wird nicht mehr allein aus den eigenen Schritten von DENIS entschieden. Halten sie kein Deployment fest, hat die Sperre aber
  die Gruppe oder die Zugriffsrichtlinie geändert, liest das Aufheben (oder das Rückgängigmachen einer fehlgeschlagenen Sperre) zuerst die ausstehenden Änderungen: Ist die
  Änderung der Sperre auf keinem Gerät mehr ausstehend, hat ein Deployment, das DENIS nicht gemacht hat, sie veröffentlicht. DENIS hält das fest
  (*published by another deployment*), stellt die Entfernung nach der üblichen Prüfung auf Änderungen anderer bereit, und das
  Aufheben ist erst bestätigt, wenn nichts davon mehr ausstehend ist. Seit 4.6.2 stoppt die Prüfung auf Änderungen anderer
  ein solches Aufheben vor jeder Änderung nur, wenn die Änderung der Sperre nachweislich nirgends ausstehend ist (die ausstehende Liste jedes Geräts
  gelesen). Kann DENIS es nicht sagen (eine Liste, die es nicht lesen kann, ein Gerät, das nichts über die Sperre zeigt), nimmt es
  seine eigene Änderung trotzdem aus der ausstehenden Konfiguration, damit niemandes nächstes Deployment die Sperre in
  Kraft setzt; sein Deployment wartet dann wie bei Änderungen anderer, und das Aufheben bleibt offen, bis es bereitgestellt ist. Beste
  Vermutung: Was ein FMC nach einem Hinzufügen und Entfernen, die nie bereitgestellt wurden, als ausstehend aufführt, wurde nicht ausprobiert.
* Eine Datenflusssperre, deren Zugriffsrichtlinie (die mit der Aktion festgehaltene) auf dem FMC gelöscht wurde: Ihre Regeln gingen mit ihr. Die
  Prüfung liest die Sperre als verschwunden (wie immer nach der zweiten Lesung geschlossen), und ein Aufheben entfernt die Hosts und ist
  bestätigt. Jeder andere Fehler beim Lesen der Richtlinie bleibt „nicht feststellbar“ und eine Ablehnung. Seit 4.6.2 hält die Aktion außerdem
  die FMC-Domäne fest, in der sie gemacht wurde: Eine Richtlinie, die nicht gefunden wird, während DENIS sich in einer anderen Domäne anmeldet (die Einstellung
  *Domäne* des Konnektors wurde geändert oder die Standarddomäne des Kontos), ist „nicht feststellbar“, weil die Regeln in der
  ersten Domäne noch sperren können. Eine vor 4.6.2 gemachte Sperre hält keine Domäne fest und liest „verschwunden“ nur, solange DENIS sich in der
  Standarddomäne des Kontos anmeldet; in einer anderen Domäne ist sie „nicht feststellbar“ mit einem eigenen Satz (nichts muss sich geändert haben:
  DENIS kann nicht sagen, in welcher Domäne die Sperre gemacht wurde), und eine Person prüft auf dem FMC und markiert die Aktion als gelöst.

## 4.10.1: was auf ein Deployment wartet, umbenannte Geräte und Richtlinien

Aus dem Code dokumentiert; nicht auf einem echten FMC ausprobiert, sofern oben nichts anderes steht.

* **Eine Entfernung, die nicht deployt ist, ist kein Aufheben.** Hat DENIS während eines Deployments angehalten und
  schlägt das Deployment der Entfernung dann fehl oder wird nicht fertig, bleibt die Aktion offen, wie oft das
  Aufheben auch versucht wird. Solange eine Änderung der Gruppe oder der Zugriffsrichtlinie noch auf das Deployment
  wartet, antwortet die regelmäßige Prüfung „nicht feststellbar“, nie „verschwunden“.
* **Direkt nach einer Änderung nichts zu deployen.** Führt das FMC keine zu deployende Änderung auf, obwohl DENIS die
  Gruppe oder die Richtlinie gerade geändert hat, liest DENIS die Liste ein paarmal erneut. Bleibt sie leer, ist der
  Ausgang offen (nicht bestätigt), nicht erledigt: Entweder kommt die Liste verspätet, oder keines der Geräte in den
  Einstellungen benutzt diese Gruppe oder Richtlinie.
* **Geräte** werden über ihre ID gemerkt, sodass ein auf dem FMC umbenanntes Gerät kein Aufheben verhindert. Führt das
  FMC eines der Geräte der Aktion nicht mehr auf, entfernt das Aufheben die Sperre und deployt auf die anderen, die
  Aktion bleibt aber offen und nennt das fehlende Gerät: DENIS kann nicht feststellen, ob dieses noch sperrt. Prüfen
  Sie es, schließen Sie dann die Aktion mit *Von Hand gelöst* und haken Sie an, dass Sie sie entfernt haben; das
  Audit-Protokoll hält fest, dass DENIS das Gerät nicht prüfen konnte. Vor 4.10.1 gemachte Aktionen haben nur die
  Namen.
* **Eine umbenannte Gruppe oder Zugriffsrichtlinie** wird über ihre ID gefunden, und die eigene ausstehende Änderung
  von DENIS wird unter dem neuen Namen erkannt.
* **Der auf dem FMC umbenannte Host von DENIS** bleibt in der Gruppe und sperrt weiter. DENIS findet ihn dort an der Kennung in seiner
  Beschreibung, zeigt eine Abweichung, die ihn nennt, und das Aufheben nimmt ihn aus der Gruppe, löscht ihn und stellt bereit. Beste
  Vermutung (nicht an einem FMC ausprobiert): Die Gruppe führt den Host unter seinem neuen Namen.
* **Verwaiste Objekte:** Schlägt das Deployment eines entfernten Objekts fehl, bleibt das Objekt als „Entfernung nicht
  deployt“ in der Liste, und ein erneutes Entfernen wiederholt das Deployment. Ohne Geräteliste wird eine Regel oder
  ein Host, der in der Gruppe ist, nicht entfernt.
  Seit 4.11.0 wird das Entfernen abgelehnt, solange eine Änderung von DENIS (an diesem Objekt oder von einer anderen
  Aktion: Das FMC zeigt beide unter derselben Gruppe oder Richtlinie) auf das Deployment auf einem Gerät wartet, das nicht
  in der Liste des Konnektors steht. Führen Sie das Deployment auf dieses Gerät aus oder nehmen Sie es in die Liste auf,
  und versuchen Sie es dann erneut.

<!-- source-sha256: c88260b9582815b22544408461691c6c1edcc3bc3486190ce6aa342de27ba93e -->
