# Durchsetzung: Cisco Secure Firewall Device Manager (FDM)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/ftd_fdm.md).*

Steuert eine Cisco Secure Firewall Threat Defense (FTD), die lokal mit ihrem Device Manager verwaltet wird.

Status: **Gerät blockieren über die Netzwerkgruppe ist in der Cisco-DevNet-Sandbox auf einer virtuellen FTD 7.0.1-84 am 29. Oktober 2026 verifiziert. Alles andere an diesem Konnektor ist Experimentell.** „Verifiziert“ bedeutet hier genau das, was ausgeführt wurde (unten); es war ein virtuelles Gerät, keine physische FTD, und DENIS nennt es nicht echte Ausrüstung. Verifiziert: Gerät blockieren über die Netzwerkgruppe (`network_group`), einschließlich Deployment, Aufheben und *Verbindung testen*. Noch Experimentell, nur gegen ein nachgebildetes FDM in den eigenen Tests von DENIS geprüft: die Quarantänegruppe (`quarantine_group`) und die Datenflusssperre mit einer Sperrregel (`deny_rule`). Sitzungen beenden ist über die REST-API von FDM nicht möglich. Was verifiziert wurde und was nicht, steht unten unter *Verifiziert und nicht verifiziert*.

Diese Seite ist für eine FTD, die Sie **lokal mit FDM** (dem Manager auf dem Gerät) verwalten. Eine von einem Firewall Management Center (FMC) verwaltete FTD ist ein anderer Konnektor.

Laborbetrieb: Gerät blockieren über die Netzwerkgruppe braucht keinen der beiden Laborschalter. Die Quarantänegruppe und die Datenflusssperre (Sperrregel) sind nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* sowohl *Experimentelle Aktionen erlauben (Laborbetrieb)* als auch *Experimentelle Aktionen erlauben (Laborbetrieb)* eingeschaltet hat, und sie tragen das Experimentell-Kennzeichen. Dieser Konnektor ist neu in 4.1 und hat keine ältere Schaltfläche zum Blockieren. Alles läuft über den Dialog Reagieren: ein Plan, den Sie lesen, eine Bestätigung, eine Zeitbegrenzung (standardmäßig eine Stunde) und ein Aufheben, das DENIS auch selbst vornimmt, wenn die Zeit abgelaufen ist.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für DNS- und Verzeichnisserver, für alles in den *geschützten Netzwerken* des Konnektors und in *Diese IP-Adressen nie blockieren*, für die Adresse, mit der Sie die Konsole erreichen, für die Adresse in der Basis-URL des Konnektors und für jede Adresse der FTD selbst (ihre Schnittstellen und die Standby-Adresse eines Hochverfügbarkeitspaars, die DENIS jedes Mal von FDM liest).

## Was DENIS auf einer FTD tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (Netzwerkgruppe) | Ein Netzwerkobjekt `denis-<tag>-<id>` (`HOST`, seine Beschreibung beginnt mit der Markierung `DENIS managed; owner <tag>; action <id>; ...`), in die von Ihnen für Sperren angelegte Netzwerkgruppe aufgenommen, dann ein Deployment. | Es legt nicht die Zugriffsregel an, durch die die Gruppe etwas sperrt: Das tut **Ihre eigene Zugriffsregel**, die auf die Gruppe verweist. Es beendet keine offenen Verbindungen. |
| **Quarantäne** (Netzwerkgruppe) | Dasselbe Netzwerkobjekt, in eine zweite Netzwerkgruppe aufgenommen, die Sie für die Quarantäne angelegt haben, dann ein Deployment. | Es legt **gar keine Zugriffsregel** an und nie eine Erlaubnisregel. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Zugriffsregeln. |
| **Datenfluss sperren** (Sperrregel) | Zwei Netzwerkobjekte (`denis-<tag>-<id>-src` und `-dst`), ein Portobjekt `denis-<tag>-<id>-svc` für ein Protokoll und einen Port und eine Zugriffsregel `denis-<tag>-<id>` mit Aktion DENY, oben in die Zugriffsrichtlinie gesetzt, dann ein Deployment. Bei beiden Richtungen: eine zweite Regel `denis-<tag>-<id>-r`. | Es schreibt nie eine Allow- oder Trust-Regel, ein Netzwerk oder `any` oder eine Regel für die eigenen Adressen der FTD. ICMP wird abgelehnt (FDM gleicht es über Protokollobjekte ab, die DENIS nicht baut). Nur mit angekreuztem *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. |
| Sitzungen beenden | **Über die REST-API von FDM nicht möglich.** | DENIS führt dafür nicht die Befehlszeile aus. |
| Port deaktivieren | Auf einer Firewall nicht möglich. | |

Jedes Objekt, das DENIS anlegt, trägt die Markierung in seiner Beschreibung, daher ist das Entfernen exakt: DENIS entfernt anhand des Namens nur, was seine eigene Markierung trägt, und ein Objekt mit dem Tag einer anderen Installation wird nie angefasst. Eine Zugriffsregel hat in FDM keine Beschreibung, daher wird eine Datenflussregel an ihrem Namen `denis-<tag>-...` zusammen damit erkannt, dass sie nur auf die eigenen Objekte von DENIS verweist. Eine Regel, die jemand umbenannt hat, gehört weiterhin DENIS, wenn sie auf genau die zwei eigenen Adressobjekte der Aktion verweist (4.10.1); ein Aufheben entfernt sie unter ihrem neuen Namen. Von Ihnen eingetippter Text (die Begründung) wird nie auf die FTD geschrieben: Die Markierung enthält nur den eigenen Tag von DENIS, die Aktionsnummer, Ihren Anmeldenamen und die geplante Endzeit.

## Das Deployment ist Teil der Aktion

FDM hält jede Änderung als **ausstehende Änderung**, bis ein Deployment gelaufen ist, und ein Deployment veröffentlicht **jede** ausstehende Änderung jedes Administrators. Es dauert etwa eine bis mehrere Minuten. Also:

* **Eine Änderung ist erst wirksam, wenn das Deployment abgeschlossen ist.** DENIS startet den Deployment-Job, wartet auf ihn (bis zu etwa zehn Minuten) und hält die Jobnummer und die Zeit als Schritt fest. Bis es das Ergebnis zurückgelesen hat, ist die Aktion **unconfirmed**. Nur ein Zurücklesen, das die Änderung bereitgestellt zeigt, macht sie *enforced*.
* **DENIS weigert sich, eine Änderung zu machen, solange ein anderer Administrator ausstehende Änderungen hat.** Es liest vor jedem Schreiben die Liste der ausstehenden Änderungen; zeigt sie eine Änderung, die jemand anderes gemacht hat oder die nicht nachweislich von DENIS stammt, sagt der Plan das, und nichts wird geschrieben, weil ein Deployment von DENIS sie veröffentlichen würde. Es liest die Liste direkt vor dem Deployment erneut. FTD 7.0.1 zeigt bei einer ausstehenden Änderung keinen Urheber, daher nimmt DENIS dort genau die Elemente an, die seine eigene Aktion geschrieben hat (sein Objekt `denis-<tag>-<id>`, nach ID, und die Sperr- oder Quarantänegruppe, solange die Version der Gruppe noch die ist, die die eigene letzte Änderung von DENIS ihr gegeben hat), und lehnt alles andere ab. Nachdem DENIS eine nie bereitgestellte Änderung zurückgezogen hat, behält FDM ein ausstehendes Update der Gruppe, dessen Inhalt dem bereitgestellten gleicht: DENIS erkennt es anhand dieser Version als sein eigenes, und sein nächstes Deployment veröffentlicht es. Nennt Ihre FDM-Version den Urheber einer ausstehenden Änderung, verwendet DENIS den Urheber. Bitten Sie diese Person, sie zuerst bereitzustellen oder zu verwerfen. Ein Aufheben, das bereitstellen muss, wird auf dieselbe Weise zurückgehalten: Die Aktion bleibt aktiv, DENIS sagt es Ihnen und versucht es später erneut. Kann Ihre FDM-Version DENIS die Liste nicht geben, lehnt DENIS ebenfalls ab, sofern Sie nicht *Bereitstellen, ohne auf ausstehende Änderungen anderer Administratoren zu prüfen* ankreuzen (standardmäßig aus; lesen Sie die Warnung dazu).
* **Ein fehlgeschlagenes Deployment veröffentlicht nichts.** DENIS zieht seine eigenen ausstehenden Objekte und Regeln zurück, stellt nicht erneut bereit, und die Aktion schlägt fehl.
* **Ein Deployment, das noch läuft, wenn DENIS nicht mehr wartet, oder dessen Antwort verloren geht,** lässt die Aktion *unconfirmed*. Ein Aufheben (oder der nächste automatische Versuch) stellt dann die Entfernung bereit.
* **Tokens.** DENIS meldet sich mit dem Passwort des Benutzers an (`POST /fdm/token`) und hält das Bearer-Token für jeden Aufruf an diese FTD (Plan, Änderung, Zurücklesen und Aufheben) im Speicher, erneuert es mit dem Refresh-Token, bevor es ausläuft, und immer, wenn FDM mit 401 antwortet, sodass ein langes Deployment nicht an einem abgelaufenen Token scheitert. FDM widerruft das frühere Token eines Benutzers, wenn sich derselbe Benutzer erneut anmeldet: Sagt FDM, das Token sei widerrufen, meldet sich DENIS noch einmal an und wiederholt die Anfrage einmal. Eine Person (oder ein zweiter Konnektor), die sich mit dem Benutzer von DENIS anmeldet, beendet die Sitzung von DENIS und umgekehrt, geben Sie DENIS also einen eigenen Benutzer. *Verbindung testen* für einen gespeicherten Konnektor verwendet die Sitzung dieses Konnektors (4.6.0) und meldet sich nur dann mit dem Passwort an, wenn diese Sitzung kein gültiges Token hat, sodass ein Test nicht die Sitzung einer laufenden Aktion beendet.
* Ein Deployment kann die Datenverkehrsprüfung auf der FTD kurz unterbrechen, je nachdem, was sonst geändert wurde (der Plan sagt das).
* Eine **nie bereitgestellte** Änderung (das Deployment schlug fehl oder wurde nie gestartet) wird ohne Deployment aus den ausstehenden Änderungen zurückgezogen. Eine Änderung, die bereitgestellt wurde oder vielleicht wurde, wird entfernt und bereitgestellt.

## Einrichtung auf der FTD

Prüfen Sie diese anhand der Dokumentation von Cisco für Ihre Softwareversion, bevor Sie sich darauf verlassen.

1. **Ein Benutzer für DENIS.** Legen Sie in FDM, *System Settings → Management Access → AAA* (oder *Device → System Settings → Local users*), einen lokalen Benutzer mit einer Rolle an, die Objekte und Richtlinien ändern und bereitstellen darf (ein **Administrator**; ob eine Lese-Schreib-Rolle bereitstellen darf, ist **[verify]**). **Geben Sie DENIS einen eigenen Benutzer**, den niemand sonst verwendet: Eine neue Anmeldung mit demselben Benutzer widerruft in FDM das Token der früheren Sitzung, sodass eine Person und DENIS auf einem Konto sich gegenseitig abmelden, und auf Versionen, die den Urheber einer ausstehenden Änderung nennen, sähe eine Person auf dem Konto von DENIS wie DENIS aus. Drei falsche Passwörter in Folge lassen FDM Anmeldungen für mehrere Minuten ablehnen, prüfen Sie also das Passwort, bevor Sie es speichern.
2. **Die REST-API.** Die REST-API von FDM wird von der FDM-Weboberfläche auf ihrem HTTPS-Port bereitgestellt (standardmäßig 443). Lassen Sie die Adresse von DENIS in den Zugriffslisten von *System Settings → Management Access → Management Interface* / Datenschnittstelle für HTTPS zu.
3. **Die Sperrgruppe und Ihre eigene Regel.** Legen Sie eine Netzwerkgruppe an (zum Beispiel `DENIS-BLOCK`) mit mindestens einem Mitglied (FDM behält keine leere Gruppe; DENIS fügt nichts in eine leere ein, setzen Sie also ein Platzhalterobjekt hinein, zum Beispiel `192.0.2.255`), und **Ihre eigene** Zugriffsregel, die die Gruppe sperrt, weit oben in der Zugriffsrichtlinie.
4. **Quarantäne (optional).** Eine zweite Netzwerkgruppe (mit einem Platzhaltermitglied) und **Ihre eigenen Zugriffsregeln**, die sie verwenden: Erlauben Sie, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und sperren Sie den Rest. DENIS legt diese Regeln nie an, prüft oder ändert sie nicht.
5. **Datenflusssperren (optional).** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Zugriffsregeln auf dieser FTD schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Datenflussregel an. Das Einschalten braucht erneut Ihr Passwort, wie das Einschalten der Durchsetzung. Eine Fastpath-Regel im Prefilter oder eine Trust-Regel darüber kann Datenverkehr noch durchlassen, bevor die Zugriffsrichtlinie angesehen wird, und DENIS kann die Prefilter-Richtlinie nicht sehen.
6. **In DENIS** (*Netzwerk → Ausstattung → Connector hinzufügen → Cisco FTD (FDM)*): **Basis-URL** (`https://<FTD address>`, ergänzen Sie `:port`, wenn Sie ihn geändert haben), **Benutzername** und **Passwort** (versiegelt als `nac.ftd_fdm.password`), der **Name der Sperr-Netzwerkgruppe**, die optionale Quarantänegruppe und der Name der Zugriffsrichtlinie (leer = die eine Zugriffsrichtlinie des Geräts) sowie die TLS-Einstellungen unten.

## TLS

* **Angeheftetes Zertifikat (empfohlen).** Lassen Sie *TLS-Zertifikat prüfen* angekreuzt und fügen Sie das Zertifikat der FTD (PEM) in *Angeheftetes Gerätezertifikat* ein. Ein selbstsigniertes Zertifikat wird nur vertraut, wenn es das angeheftete ist.
* **Prüfung aus.** Entfernen Sie den Haken bei *TLS-Zertifikat prüfen* für ein Labor. Die Verbindung ist verschlüsselt, aber nicht authentifiziert.

Das Ändern der Basis-URL, der TLS-Einstellungen oder des angehefteten Zertifikats, während das gespeicherte Passwort behalten wird, braucht Ihr DENIS-Passwort (dieselbe Regel wie für jeden Konnektor).

## Was DENIS festhält

Die Journalzeile wird geschrieben, bevor sich etwas ändert (`unconfirmed`), der Audit-Eintrag, bevor der Konnektor angefasst wird, und jede Anfrage, die etwas ändert, ist ein Schritt (Objekt angelegt, zur Gruppe hinzugefügt, Regel angelegt, Deployment mit seiner Jobnummer und Zeit). Ein Aufheben oder ein automatisches Ende entfernt anhand von Name und Markierung und stellt bereit; lehnt FDM ab oder steht eine ausstehende Änderung von jemand anderem im Weg, bleibt die Aktion aktiv, und DENIS versucht es erneut, mit wachsenden Pausen, und sagt es Ihnen.

Objekte, Portobjekte und Regeln, die die Markierung (oder Name und Objekte) Ihrer DENIS-Installation tragen, aber zu keiner aktiven Aktion gehören (zum Beispiel nach einer Datenbankwiederherstellung), werden als verwaiste Objekte aufgeführt, mit einer Schaltfläche zum Entfernen. Das Entfernen eines solchen stellt bereit, sodass es durch dieselbe Prüfung auf ausstehende Änderungen anderer Administratoren zurückgehalten wird. Objekte mit dem Tag einer anderen Installation und alles ohne die Markierung werden nie als die von DENIS aufgeführt und nie entfernt.

## Alles von Hand entfernen

Entfernen Sie in FDM, *Objects → Networks* (nach `denis-` filtern), zuerst das Mitglied aus Ihrer Gruppe und löschen Sie dann die Objekte; löschen Sie die Regeln mit dem Namen `denis-...` unter *Policies → Access Control*; löschen Sie Portobjekte mit dem Namen `denis-...` unter *Objects → Ports*; stellen Sie dann bereit.

## Verifiziert und nicht verifiziert

* **Verifiziert in der Cisco-DevNet-Sandbox auf einer virtuellen FTD 7.0.1-84 am 29. Oktober 2026: Gerät blockieren über die Netzwerkgruppe, ganzer Zyklus.** Mit den Korrekturen aus 4.3.1: *Verbindung testen* (Anmeldung, Zugriffsrichtlinie, die Gruppe mit ihrem Mitglied, keine ausstehenden Änderungen anderer Administratoren); der Plan für eine Sperre (keine Ablehnung); das Anwenden, das `enforced` endete („confirmed by reading the device back“, 66 s: Objekt angelegt, zur Gruppe hinzugefügt, Deployment `DEPLOYED`; FDM zeigte dann das Objekt in der Gruppe und keine ausstehenden Änderungen); das Aufheben, das `restored` endete (63 s: die Gruppe wieder bei ihrem Platzhalter, das Objekt entfernt, keine ausstehenden Änderungen); und die Bereinigung. Dies ist das Einzige, das verifiziert ist, auf einem virtuellen Gerät, nicht auf Hardware, und nur auf dieser Version.
* **Verifiziert gegen eine laufende FTD (virtuell), 29. Oktober 2026, erste Runde mit dem veröffentlichten DENIS 4.3.0.** Dieselbe virtuelle FTD, ein Test der REST-API:
  * `POST /fdm/token` mit `grant_type` `password` antwortet mit `access_token`, `refresh_token`, `expires_in` (1800) und `refresh_expires_in` (2400); das Bearer-Token wird bei den anderen Aufrufen angenommen.
  * Listen antworten mit `{"items": [...], "paging": {...}}` und beachten `limit`.
  * `POST /object/networks` mit `subType` `HOST` und eine Netzwerkgruppe mit `objects`, als `{id, type, version, name}` angegeben.
  * `POST /operational/deploy` startet einen Job, und `GET /operational/deploy/{id}` antwortet mit `QUEUED`, dann `DEPLOYING`, dann `DEPLOYED`, etwa 80 Sekunden für eine kleine Änderung.
  * *Verbindung testen* der Konsole (Anmeldung, Zugriffsrichtlinie, Sperrgruppe, ausstehende Änderungen) und ein Plan für eine Sperre.
  * `GET /operational/pendingchanges` existiert, und seine Einträge tragen auf 7.0.1 **keinen Urheber** (`entityId`, `entityName`, `entityType`, `type`, `links`, `referencesAdded`, `valuesAdded`). DENIS 4.3.0 weigerte sich daher, seine eigene Änderung bereitzustellen, und machte sie rückgängig; DENIS erkennt seine eigenen Elemente jetzt wie oben beschrieben. Nach diesem Rückgängigmachen hielt FDM noch ein ausstehendes Update der Sperrgruppe.
  * Eine neue Anmeldung desselben Benutzers widerruft das frühere Token („Password-granted access-token has been either revoked or obsolete“); drei falsche Passwörter sperren Anmeldungen für mehrere Minuten.
* **Verifiziert gegen ein lokales nachgebildetes FDM über TLS, in der Testsuite** (die Nachbildung beantwortet ausstehende Änderungen ohne Urheber und widerruft Tokens wie das echte): die Anfragefolge, die Markierung, dass nie eine Erlaubnisregel geschrieben wird und eine Datenflussregel an erster Stelle steht, die Positionsprüfung und das Entfernen einer Regel, die nicht oben gelandet ist, das Deployment (viele Abfragen, ein fehlgeschlagener Job, ein Job, der nie endet, „nichts bereitzustellen“), die Ablehnung, solange ein anderer Administrator ausstehende Änderungen hat (mit und ohne Urheberfeld, vor dem Schreiben und zwischen Schreiben und Deployment und wenn die Liste nicht gelesen werden kann), das übrig gebliebene Gruppenupdate nach einem Zurückziehen, das Zurückziehen einer nicht bereitgestellten Änderung ohne Deployment, ein Aufheben, das durch die ausstehende Änderung eines anderen Administrators zurückgehalten und abgeschlossen wird, wenn sie weg ist, eine gemeinsame Anmeldung je FTD, ein widerrufenes Token, durch eine neue Anmeldung ersetzt, Token-Erneuerung vor dem Ablauf und nach einem 401, Blättern über 100 Objekte hinaus mit einem Gerät, das den Filter ignoriert, verlorene Antworten, Auflisten und Entfernen verwaister Objekte und dass Ablehnungen nichts senden.
* **Noch nicht auf einer echten FTD (virtuell oder physisch) verifiziert.** Quarantäne über die Netzwerkgruppe, Datenflussregeln (Zugriffsregeln), das Entfernen verwaister Objekte, andere FDM-Versionen, Hochverfügbarkeit und diese Herstellerangaben (im Code mit **[verify]** markiert):
  * Anmeldung mit `refresh_token` auf einem echten Gerät sowie `offset` und `filter=name:<name>` bei Listen (DENIS vergleicht auch selbst die Namen und folgt `paging.next`).
  * `PUT /object/networkgroups/{id}` mit dem ganzen Objekt und der `version` der Gruppe antwortet mit der Gruppe und ihrer neuen `version`, `DELETE` sowie `POST /object/tcpports` und `/object/udpports` mit `port` als Zahl oder `from-to`.
  * `POST /policy/accesspolicies/{id}/accessrules?at=0` setzt die Regel an die erste Stelle, und die Regelliste kommt in Auswertungsreihenfolge zurück.
  * Ein fehlschlagendes Deployment antwortet mit `FAILED`; ein Deployment ohne etwas Ausstehendes antwortet mit einem Fehler, der das sagt.
  * Ausstehende Änderungen auf anderen FDM-Versionen als 7.0.1 (ob sie den Urheber nennen; die Feldnamen, die DENIS liest, sind `userName`, `username`, `user`, `modifiedBy`, `lastModifiedBy` und `createdBy`).
  * `GET /devices/default/interfaces` zeigt die Adresse jeder Schnittstelle und die Standby-Adresse eines Hochverfügbarkeitspaars (DENIS liest jede IPv4-Adresse in der Antwort außer Netzmasken; eine Adresse, die eine Schnittstelle per DHCP lernt, steht nicht in der Konfiguration und wird nicht gesehen), und `GET /devices/default/subinterfaces` existiert möglicherweise nicht.
  * Zugriffsregeln gleichen echte (nicht übersetzte) Adressen ab.
  * Eine FTD in einem Hochverfügbarkeitspaar braucht möglicherweise ein Deployment auf beiden Einheiten; DENIS spricht nur mit der Einheit, auf die es zeigt.
  * Ob FDM einen REST-Aufruf hat, der offene Verbindungen beendet: DENIS fand keinen, daher ist die Fähigkeit nicht unterstützt und wird nie vorgetäuscht.

## Grenzen

* Nur IPv4.
* Eine Änderung ist erst nach dem Deployment wirksam, Minuten später, ein Aufheben ebenso. Der Dialog Reagieren, der Plan und das Aufheben sagen das (4.11.0). Die Zeitbegrenzung einer Aktion beginnt, wenn das Deployment abgeschlossen ist, sodass eine kurze Begrenzung immer noch echt ist, wählen Sie aber mindestens mehrere Minuten.
* Gerät blockieren und Quarantäne tun nichts, bis **Ihre eigene** Zugriffsregel auf die Gruppe verweist.
* Eine Datenflussregel stoppt neue Verbindungen; offene Verbindungen bleiben offen. Sie stoppt keinen Datenverkehr innerhalb eines Subnetzes.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Name der Sperr-Netzwerkgruppe**: Die Netzwerkgruppe, die Sie für Sperren angelegt haben. DENIS fügt ihr ein Netzwerkobjekt für das Gerät hinzu und nimmt es wieder heraus, und sonst nichts: Ob die Gruppe etwas sperrt, entscheidet Ihre eigene Zugriffsregel, die darauf verweist. Eine Änderung ist erst nach dem Deployment wirksam, das Minuten dauert.
- **Name der Quarantäne-Netzwerkgruppe (optional)**: Die Netzwerkgruppe, die Sie für die Quarantäne angelegt haben. DENIS verschiebt ein Gerät hinein und zurück, und sonst nichts: Was die Gruppe erreichen darf, entscheiden Ihre eigenen Zugriffsregeln auf der FTD. DENIS legt nie eine Erlaubnisregel an. Lassen Sie das Feld leer, um die Quarantäne für diese FTD auszuschalten.
- **Name der Zugriffsrichtlinie (optional)**: Die Zugriffsrichtlinie, oben in die DENIS Sperrregeln setzt, wenn Sie einen Datenfluss sperren. Lassen Sie das Feld leer, um die eine Zugriffsrichtlinie des Geräts zu verwenden.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Sperrregel oben in der Zugriffsrichtlinie anlegen, mit dem Namen denis-... , und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an und verwendet nie eine andere Adresse als die beiden Hosts des Datenflusses. Eine falsche Sperrregel kann Datenverkehr abschneiden: Schalten Sie dies nur ein, wenn Sie das hinnehmen.
- **Bereitstellen, ohne auf ausstehende Änderungen anderer Administratoren zu prüfen**: Standardmäßig aus. Ein Deployment veröffentlicht jede ausstehende Änderung auf der FTD, einschließlich Änderungen, die ein anderer Administrator noch nicht abgeschlossen hat, daher weigert sich DENIS bereitzustellen, solange es Änderungen sieht, die nicht seine eigenen sind, oder wenn es die Liste nicht lesen kann. Kreuzen Sie dies nur an, wenn Ihre FDM-Version DENIS diese Liste nicht geben kann und Sie hinnehmen, dass ein Deployment ausstehende Änderungen anderer veröffentlichen kann.

## 4.5.0: Prüfungen und Aufhebungen

* **Eingerichtet, aber noch nicht bereitgestellt.** Die stündliche Prüfung und *Jetzt prüfen* schließen eine Aktion nicht mehr als „nicht mehr auf dem Gerät“, wenn das Objekt oder die Regel von DENIS wie geplant auf FDM steht, aber nicht bereitgestellt ist: Die Aktion bleibt aktiv und unbestätigt („DENIS's change is on FDM as planned but not deployed to the FTD yet“) und wird bestätigt, sobald das Deployment gelaufen ist. Ein Gruppenupdate, das DENIS nach dem Zurückziehen einer anderen Aktion ausstehend ließ, wird nicht als das dieser Sperre genommen. Auch ein Entfernen, das auf sein Deployment wartet, wer auch immer es vorgenommen hat, ist nicht „weg“ (seit 4.10.1).
* **Eine Regel, die jemand verschoben hat.** Eine Datenflussregel, die noch da, aber nicht mehr an erster Stelle oder nicht mehr so ist, wie DENIS sie gesetzt hat, lässt
  die Aktion mit einem Hinweis aktiv; das Aufheben entfernt sie. Erst eine verschwundene Regel schließt die Aktion.
* **Ein Stopp während des Wartens auf das Deployment.** DENIS hält „deploy started“ mit der Job-ID fest, bevor es wartet. Nach einem
  Update oder Neustart in diesem Fenster stellt das Aufheben seine Entfernung bereit (vor 4.5.0 konnte es das Deployment überspringen).
  Ein Job, der FAILED endete, wird wie zuvor ohne Deployment zurückgezogen.
* Nur die eigenen **deny**-Regeln von DENIS zählen als „Regeln von DENIS über seiner Regel“ (eine wie die von DENIS benannte Regel, die erlaubt,
  nicht).

## 4.6.2: umbenannte Gruppen, bearbeitete Objekte und Deployment-Nachweis

Aus dem Code dokumentiert; nicht auf einer FTD ausprobiert.

* Eine Sperrgruppe, die unter ihrem Namen nicht gefunden wird, während das Objekt von DENIS noch da ist, ist für die Prüfung und das Aufheben „nicht feststellbar“
  (nichts wird entfernt). Das Objekt von DENIS in der Gruppe mit einer anderen Adresse oder einer bearbeiteten Beschreibung ist eine Abweichung, nicht verschwunden;
  das Aufheben nimmt es aus der Gruppe, lässt das Objekt und ist bestätigt, ohne darauf zu warten, dass das Objekt verschwindet.
* Ein Aufheben wird durch sein eigenes Deployment (oder durch eine ausstehende Liste, die nichts von DENIS enthält) bestätigt, nie durch das Deployment
  der Sperre.
* Wenn die eigenen Schritte von DENIS kein Deployment der Sperre festhalten, die ausstehende Liste aber die Entfernung des Objekts von DENIS enthält (das Deployment
  eines anderen hat sie veröffentlicht), stellt das Aufheben oder das Rückgängigmachen einer fehlgeschlagenen Sperre die Entfernung bereit, nach der Prüfung auf Änderungen
  anderer. Ein solches Aufheben ist erst bestätigt, wenn nichts von der Aktion ausstehend ist; eine nicht lesbare Liste ist
  „nicht feststellbar“.

* Eine auf dem Gerät umbenannte Sperrregel einer Datenflusssperre (sie nennt noch die eigenen Objekte der Aktion) ist eine Abweichung, nie „verschwunden“;
  das Aufheben entfernt sie. Ein Objekt des Datenflusses, dessen Beschreibung bearbeitet wurde, wird vom Aufheben stehen gelassen und hält
  sein Zurücklesen nicht mehr zurück.
* **Ein Objekt, das etwas von Ihnen noch verwendet, bleibt stehen (4.10.1).** Wenn eine eigene Zugriffsregel von Ihnen (zum Beispiel eine
  Kopie der Sperrregel von DENIS) ein Objekt der Aktion verwendet oder FDM das Löschen ablehnt, entfernt das Aufheben die eigene Regel
  oder das eigene Gruppenmitglied von DENIS, stellt das bereit und endet. Das Objekt bleibt und wird als verwaistes Objekt aufgeführt.
  Ihre Kopie einer Sperrregel sperrt den Datenfluss weiter, bis Sie sie entfernen. Nur gegen das nachgebildete FDM der Testsuite
  ausprobiert; dass ein echtes FDM das Löschen eines verwendeten Objekts ablehnt, ist eine beste Vermutung.
* **Ein umbenanntes Netzwerkobjekt wird über das Kennzeichen von DENIS gefunden.** Wurde das Objekt von DENIS auf dem
  Gerät umbenannt, zeigt die Prüfung eine Abweichung, und das Aufheben nimmt es unter dem Namen, den es jetzt hat, aus
  der Gruppe.
* **Eine Entfernung, die nicht deployt ist, ist nicht „verschwunden“.** Solange die Entfernung einer Sperre auf ihr
  Deployment wartet oder DENIS die ausstehenden Änderungen nicht lesen kann, antwortet die Prüfung „nicht
  feststellbar“: Die Firewall kann die Sperre noch durchsetzen.

<!-- source-sha256: 4e641c46de1c435c2a52f8ed8c6eb420235c8b9f6b0f1033dd381d345a64e041 -->
