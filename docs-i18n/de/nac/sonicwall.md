# Durchsetzung: SonicWall SonicOS

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/sonicwall.md).*

Status: **Experimentell.** Alles Folgende wurde aus der veröffentlichten SonicOS-7-API-Dokumentation und den Knowledge-Base-Artikeln von SonicWall gebaut und gegen eine nachgebildete SonicWall in den eigenen Tests von DENIS geprüft. Es wurde nie gegen eine echte SonicWall ausgeführt. Die noch unbewiesenen Verhaltensweisen des Herstellers stehen unten unter *Verifiziert und nicht verifiziert*.

**Nur SonicOS Gen7 / SonicOSX 7.x.** Jedes funktionierende Beispiel für Adressobjekte und Adressgruppen, das SonicWall veröffentlicht, ist für die 7.X-Firmware gekennzeichnet. Gen6 ist nicht umgesetzt, und es wird nicht angenommen, dass es funktioniert.

Laborbetrieb: Die alte Sperre (*Gerät blockieren*, die Adressgruppe) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Die Quarantäne ist neu in 4.1 und braucht diesen Schalter und außerdem *Experimentelle Aktionen erlauben (Laborbetrieb)*. Testen, Lesen und Aufheben funktionieren immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für DNS- und Verzeichnisserver, für alles in *Diese IP-Adressen nie blockieren* und für die Adresse, mit der Sie die Konsole erreichen. Das Aufheben wird aus diesen Gründen nie abgelehnt.

## Was DENIS auf einer SonicWall tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (Adressgruppe) | Ein Host-Adressobjekt (`denis-<tag>-<id>` auf dem neuen Weg, `denis-block-<ip>` auf den alten Wegen) in der von Ihnen festgelegten Zone, in die Adressgruppe aufgenommen, die Sie für Sperren angelegt haben, dann ein Commit. | Es legt nicht die Zugriffsregel an, durch die die Gruppe etwas sperrt: Das tut **Ihre eigene Sperrregel**, die auf die Gruppe verweist. Es beendet keine offenen Verbindungen. |
| **Quarantäne** (Adressgruppe) | Dasselbe Adressobjekt, in eine zweite Adressgruppe aufgenommen, die Sie für die Quarantäne angelegt haben, dann ein Commit. | Es legt **gar keine Zugriffsregel** an und nie eine Erlaubnisregel. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Zugriffsregeln. |
| Einen Datenfluss mit einer Sperrregel sperren | **Nicht möglich und als nicht verfügbar angezeigt.** | Zugriffsregeln in SonicOS gehören zu einem Zonenpaar, und die REST-API dokumentiert keinen Weg, eine neue Regel an die erste Stelle der Liste dieses Paares zu setzen. DENIS könnte nicht sicher sein, dass eine Sperrregel vor einer Erlaubnisregel geprüft wird, und schreibt deshalb keine Regeln auf eine SonicWall. |
| Sitzungen beenden | **Nicht möglich.** | Die Dokumentation von SonicWall zeigt keinen REST-Aufruf, der die offenen Verbindungen einer Adresse beendet, und DENIS rät keinen. |
| Port deaktivieren | Auf einer Firewall nicht möglich. | |

Auf dem neuen Weg wird das Adressobjekt nach der Aktionsnummer benannt, sodass das Entfernen exakt ist: DENIS entfernt nur ein Adressobjekt, dessen Name den Tag der eigenen Installation trägt (`denis-<tag>-`), anhand des Namens. Ein Objekt mit dem Tag einer anderen Installation und die alten `denis-block-<ip>`-Objekte werden vom neuen Weg nie angefasst. SonicOS-Adressobjekte erhalten von DENIS keine Beschreibung (das nicht verifizierte Feld `comment` wird nicht gesendet), daher ist der Name die Markierung. Von Ihnen eingetippter Text (die Begründung) wird nie auf die SonicWall geschrieben.

## Die Konfigurationssitzung und der Commit gehören zur Aktion

SonicOS hält **eine** Konfigurationssitzung zur Zeit, und eine über die API gemachte Änderung ist nur *ausstehend*, bis sie committet wird. Der neue Weg tut daher Folgendes und hält jeden Teil als Schritt fest, den Sie in den Details der Aktion lesen können:

1. **Zuerst nur lesen, noch nichts übernommen.** DENIS liest die Gruppe (sie muss existieren und bereits ein Mitglied haben: DENIS fügt nichts in eine leere Gruppe ein, legen Sie also ein Platzhalter-Adressobjekt hinein) und die ausstehenden Änderungen der Firewall.
2. **Es lehnt ab, solange Änderungen ausstehen.** Ein Commit wendet **jede** ausstehende Änderung an, und wenn DENIS die Sitzung übernimmt, wird ein Administrator, der gerade bearbeitet, abgemeldet. Zeigt die Firewall ausstehende Änderungen oder kann DENIS sie nicht lesen, sagt der Plan das, und nichts wird geschrieben. Bitten Sie den Administrator, sie zuerst zu committen oder zu verwerfen. Kann Ihre SonicOS-Version DENIS diese Liste nicht geben, kreuzen Sie *Vor Konfigurationsänderungen nicht auf ausstehende Änderungen prüfen* an (standardmäßig aus; lesen Sie die Warnung dazu).
3. **Es übernimmt die Sitzung** (`POST auth` mit `override`). **Damit wird ein Administrator abgemeldet, der in diesem Moment an der Konfiguration angemeldet ist.** Diese Warnung wird in jedem Plan angezeigt und ist gegenüber den alten Wegen unverändert.
4. **Es nimmt jede Bearbeitung vor und committet dann einmal.** Die gesamte Mitgliederliste der Gruppe wird zurückgeschrieben (siehe unten), dann folgt ein Commit nach der letzten Bearbeitung.
5. **Wird eine Bearbeitung oder der Commit abgelehnt, verwirft DENIS die ausstehenden Änderungen** (`DELETE config/pending`), bevor es die Sitzung beendet, sodass nichts Halbfertiges für den Commit des nächsten Administrators ausstehend bleibt. Ging die Antwort auf den Commit verloren (er könnte angewendet worden sein), wird nichts verworfen: Die Aktion ist *nicht bestätigt*, und DENIS liest die Firewall zurück.
6. **Es beendet die Sitzung.**
7. **Bestätigung.** Die Aktion ist erst *durchgesetzt*, wenn die zurückgelesene Gruppe das Objekt zeigt **und nichts mehr aussteht**. Eine gemachte, aber nicht committete Änderung ist nicht in Kraft, und DENIS sagt *nicht bestätigt*.

Ein angenommener Schreibvorgang, der mit leerem Antwortkörper antwortet, wird als *unbekannt* behandelt, nicht als Erfolg.

Ein Aufheben entfernt das Objekt aus der Gruppe, löscht das Objekt und committet einmal. Wird das Löschen abgelehnt (SonicOS lehnt ab, solange noch etwas anderes auf das Objekt verweist), gelingt das Aufheben trotzdem, denn das Verlassen der Gruppe beendet die Sperre; das übrig gebliebene Objekt wird als verwaistes Objekt aufgeführt. Eine Gruppe, deren einziges Mitglied das Objekt von DENIS ist, wird nie geleert: Das Aufheben wird zurückgehalten, die Aktion bleibt aktiv, und DENIS sagt es Ihnen (fügen Sie ein Platzhaltermitglied hinzu und heben Sie erneut auf).

## Einrichtung auf der SonicWall

Prüfen Sie diese Punkte anhand der Dokumentation von SonicWall für Ihre Firmware-Version, bevor Sie sich darauf verlassen.

1. **Die Sperrgruppe und Ihre eigene Regel.** Legen Sie eine **Adressgruppe** an, die den Sperren von DENIS gewidmet ist (mit einem Platzhaltermitglied, zum Beispiel einem Adressobjekt für `192.0.2.255`), und eine **Sperr-Zugriffsregel**, die ganz oben in der Richtlinie darauf verweist. DENIS legt diese Regel nie an und ändert sie nie. Reservieren Sie die Gruppe für die IPv4-Sperren von DENIS: DENIS schreibt die gesamte Mitgliederliste als IPv4-Adressobjekte neu und lehnt deshalb eine Gruppe ab, die auch IPv6-, MAC- oder FQDN-Objekte oder eine andere Gruppe enthält (der Plan sagt das, und nichts wird geschrieben), statt diese Mitglieder zu verlieren.
2. **Quarantäne (optional).** Eine zweite Adressgruppe (mit einem Platzhaltermitglied) und **Ihre eigenen Zugriffsregeln**, die sie verwenden: Erlauben Sie, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und sperren Sie den Rest. DENIS legt diese Regeln nie an, prüft oder ändert sie nicht. Datenverkehr innerhalb des eigenen Subnetzes des Geräts läuft nicht durch die Firewall und ist nicht betroffen.
3. **Ein Administratorkonto für DENIS** in der Gruppe *SonicWall Administrators*, mit eingeschalteter SonicOS-API und HTTP-Basic-Authentifizierung nach RFC 2617 (*Device | Settings | Administration*). Es muss Adressobjekte und -gruppen lesen und ändern und committen können. Verwenden Sie ein eigenes Konto.
4. **Eine Zone.** SonicOS verlangt, dass jedes Host-Adressobjekt eine Zone trägt. Verwenden Sie den Namen einer vorhandenen Zone; er hat keinen Einfluss darauf, welchen Datenverkehr Ihre Sperrregel erfasst.
5. **In DENIS** (*Netzwerk → Ausstattung → Connector hinzufügen → SonicWall*): **Basis-URL**, **Benutzername**, **Passwort** (versiegelt als `nac.sonicwall.password` gespeichert), der **Name der Block-Adressgruppe**, die **Zone**, der optionale **Name der Quarantäne-Adressgruppe** und die Adressen, die nie blockiert werden sollen.

## Was DENIS festhält

Die Journalzeile wird geschrieben, bevor sich etwas ändert (`unconfirmed`), der Audit-Eintrag, bevor der Konnektor angefasst wird, und jede Anfrage, die etwas ändert, ist ein Schritt (Sitzung übernommen, Objekt angelegt, Gruppe geschrieben, Commit, Verwerfen, Sitzung beendet). Ein Aufheben oder ein automatisches Ende entfernt anhand des Namens und committet; lehnt SonicOS ab oder stehen ausstehende Änderungen im Weg, bleibt die Aktion aktiv, und DENIS versucht es erneut, mit wachsenden Pausen, und sagt es Ihnen. Das Aufheben einer Aktion, deren Commit-Antwort verloren ging, lehnt nicht wegen ausstehender Änderungen ab, da diese die eigenen sein können; sobald DENIS die Änderung zurückgelesen hat und nichts mehr aussteht, endet das, und ausstehende Änderungen eines anderen Administrators halten das Aufheben wie üblich auf (4.10.1).

Bekommt der Commit eines Aufhebens keine Antwort, sendet das nächste Aufheben den Commit erneut, wenn die Liste des Ausstehenden das Objekt von DENIS oder die Gruppe nennt. Solange etwas aussteht, ist eine Sperre, die nicht mehr in der Gruppe ist, „nicht feststellbar“, nicht „verschwunden“, und eine Sperre, die noch in der Gruppe ist, wird nie als entfernt gelesen. Wenn DENIS die ausstehenden Änderungen nicht liest oder nicht lesen kann, zählt ein Entfernen nur, wenn der Commit, der darauf folgte, angenommen wurde (4.10.1; aus dem Code dokumentiert, nicht auf einer echten SonicWall ausprobiert).

Adressobjekte, die den Tag Ihrer DENIS-Installation tragen, aber zu keiner aktiven Aktion gehören (zum Beispiel nach einer Datenbankwiederherstellung), werden als verwaiste Objekte aufgeführt, mit einer Schaltfläche zum Entfernen. Das Entfernen nimmt das Objekt aus der Block- und der Quarantänegruppe, löscht es und committet. Objekte mit dem Tag einer anderen Installation, Objekte ohne Tag und die alten `denis-block-<ip>`-Objekte werden nie als die von DENIS aufgeführt und dadurch nie entfernt.

## Die alten Wege

Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)).

## Alles von Hand entfernen

In SonicOS unter *Object | Match Objects | Addresses*: Entfernen Sie zuerst das Mitglied aus Ihrer Gruppe, löschen Sie dann die Adressobjekte mit dem Namen `denis-...` und committen Sie.

## Verifiziert und nicht verifiziert

* **Verifiziert (gegen eine lokale nachgebildete SonicWall über TLS, in der Testsuite):** die Anfragefolge und dass sie für die alten Wege dieselbe ist, ein Commit nach jeder Bearbeitung, die Ablehnung, solange Änderungen eines anderen Administrators ausstehen (und wenn die Liste nicht lesbar ist, und mit ausgeschalteter Prüfung), das Verwerfen nach einer abgelehnten Bearbeitung oder einem abgelehnten Commit, sodass nichts ausstehend bleibt, kein Verwerfen nach einer verlorenen Commit-Antwort, eine leere Antwort als unbekannt gelesen, ein Zurücklesen, das eine committete Änderung voraussetzt, das Aufheben nach einer verlorenen Antwort, ein übrig gebliebenes Objekt nach einem abgelehnten Löschen, dass das letzte Mitglied nie entfernt wird, dass eigene Mitglieder und Objekte eines Administrators unberührt bleiben, Auflisten und Entfernen verwaister Objekte nur nach Tag, dass die Quarantäne nur Mitgliedschaftsaufrufe sendet, dass nie eine Zugriffsregel gesendet wird und dass Ablehnungen nichts senden.
* **Nicht verifiziert: alles auf einer echten SonicWall.** Insbesondere Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):
  * `POST auth` mit `{"override": true}` startet die einzige Konfigurationssitzung und antwortet irgendwo im Körper mit `success: true` (DENIS durchsucht den ganzen Körper); `DELETE auth` beendet sie.
  * **`GET config/pending` liefert die ausstehenden Änderungen in derselben Form wie die Konfiguration und nichts außer `status`, wenn nichts aussteht.** DENIS behandelt jeden anderen Inhalt als ausstehende Änderungen und lehnt ab (die sichere Richtung). Antwortet Ihre Version anders, lehnt DENIS jede Aktion ab, bis Sie die obige Option ankreuzen.
  * **`DELETE config/pending` verwirft die ausstehenden Änderungen** der Sitzung.
  * `PUT address-groups/ipv4/name/<group>` ersetzt die Mitgliederliste (DENIS sendet immer die ganze Liste), und eine Gruppe, die auch MAC- oder FQDN-Mitglieder enthält, behält sie.
  * `POST address-objects/ipv4` braucht eine Zone; `DELETE address-objects/ipv4/name/<name>` gelingt in derselben Sitzung, sobald die Gruppe nicht mehr auf das Objekt verweist; `GET address-objects/ipv4` listet jedes Objekt mit seinem `name` und `host.ip` auf.
  * Eine leere Adressgruppe wird von SonicOS angenommen (DENIS erzeugt nie eine: Es weigert sich, in eine leere Gruppe einzufügen, und entfernt nie das letzte Mitglied).
  * Ein Commit speichert die Konfiguration, sodass die Änderung einen Neustart übersteht.
  * **Regeln und Sitzungen:** ob SonicOS einen Weg hat, eine Zugriffsregel an die erste Stelle der Liste eines Zonenpaares zu setzen, und ob ein REST-Aufruf die offenen Verbindungen einer Adresse beendet. DENIS hat keines von beidem gefunden und zeigt beides als nicht verfügbar an.

## Grenzen

* Nur IPv4. SonicOS führt IPv6-Adressobjekte und -gruppen an eigenen Endpunkten, die nicht umgesetzt sind.
* Gerät blockieren und Quarantäne tun nichts, bis **Ihre eigene** Zugriffsregel auf die Gruppe verweist.
* Eine Sperre stoppt neue Verbindungen; offene Verbindungen bleiben offen.
* Der Commit wendet jede ausstehende Änderung auf der Firewall an, weshalb DENIS nicht beginnt, solange es welche sehen kann.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Name der Quarantäne-Adressgruppe (optional)**: Die Adressgruppe, die Sie für die Quarantäne angelegt haben. DENIS verschiebt ein Gerät hinein und wieder heraus, und sonst nichts: Was die Gruppe erreichen darf, entscheiden Ihre eigenen Zugriffsregeln auf der SonicWall. DENIS legt nie eine Erlaubnisregel an. Lassen Sie das Feld leer, um die Quarantäne für diese SonicWall auszuschalten.
- **Vor Konfigurationsänderungen nicht auf ausstehende Änderungen prüfen**: Standardmäßig aus. DENIS übernimmt die Konfigurationssitzung der Firewall und committet, was jede ausstehende Änderung anwendet und einen Administrator abmeldet, der gerade bearbeitet; deshalb beginnt es nicht, solange es ausstehende Änderungen sehen oder sie nicht lesen kann. Kreuzen Sie dies nur an, wenn Ihre SonicOS-Version DENIS diese Liste nicht geben kann und Sie hinnehmen, dass ein Commit ausstehende Änderungen anderer anwenden kann.

## 4.5.0: ausstehende Änderungen, die Gruppe und die Gerätesperre

* **Ausstehende Änderungen anderer** lassen eine laufende Sperre nicht mehr als entfernt erscheinen: Die stündliche Prüfung sagt, sie könne es nicht
  feststellen, und behält die Aktion. Nur ein eigener verlorener Commit von DENIS macht eine ausstehende Sperre „nicht in Kraft“.
* **Die Ausstehend-Prüfung eines Aufhebens** wird nur nach einem eigenen verlorenen Commit von DENIS übersprungen, nicht nach einem beliebigen Schritt ohne
  Antwort.
* **Die Gruppe wird innerhalb der Konfigurationssitzung erneut gelesen**, unmittelbar vor dem Schreiben der ganzen Liste, sodass ein Commit eines Administrators
  seit dem ersten Lesen von DENIS nicht überschrieben wird; die Regel zum letzten Mitglied wird auch bei diesem Lesen geprüft.
* Jeder Schreibweg nimmt dieselbe Gerätesperre wie FortiGate und PAN-OS (je Firewall-Adresse, nicht je Konnektor-Instanz).

## 4.6.2: eine umbenannte Gruppe und ein geändertes Adressobjekt

Aus dem Code dokumentiert. Eine Sperrgruppe, die unter ihrem Namen nicht gefunden wird, während das Adressobjekt von DENIS noch vorhanden ist, ist „nicht
feststellbar“: Das Aufheben entfernt nichts und bleibt offen. Die regelmäßige Prüfung unterscheidet ein geändertes Mitglied von einem entfernten: Der Name von DENIS
in der Gruppe mit einer anderen Adresse ist eine Abweichung, verschwunden erst, wenn der Name nicht in der Gruppe ist. Seit 4.10.1 gilt dasselbe für ein
umbenanntes Adressobjekt: Enthält die Gruppe ein anderes Objekt mit derselben Adresse, entfernt das Aufheben nichts, nennt dieses Objekt und
bleibt offen, bis Sie es aus der Gruppe nehmen oder ihm den Namen von DENIS zurückgeben. Zwei Arten von Mitgliedern werden nicht
dafür gehalten und bleiben unberührt in der Gruppe: eines, das die Adresse schon vor der Sperre hatte (beim Setzen der Sperre notiert), und jedes, das
noch da ist, nachdem DENIS sein eigenes Objekt selbst herausgenommen hat. Solange ein solches Objekt in der Gruppe ist, bleibt die Adresse durch es gesperrt.

## 4.10.1: Commits eines Aufhebens

Nach einem Commit, dessen Antwort verloren ging, committet ein Aufheben nur, wenn jede Änderung, die auf der SonicWall wartet, das eigene
Objekt von DENIS oder die Gruppe nennt. Eine Änderung von jemand anderem hält das Aufheben zurück und wird weder committet noch verworfen.
Eine Antwort über ausstehende Änderungen, die DENIS nicht lesen kann, ist „nicht feststellbar“, nie „nichts wartet“. Ist die Prüfung
ausstehender Änderungen in den Einstellungen ausgeschaltet, fragt DENIS nicht.

<!-- source-sha256: e02238abe939a97e506ed90c4548f3610d1dd274063d3af7e02de10e9c98e803 -->
