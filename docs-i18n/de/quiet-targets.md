# Stille Ziele (experimentell)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/quiet-targets.md).*

Ein stilles Ziel ist eine Adresse, die kein Gerät hat, oder ein TCP-Port eines Geräts, den nichts verwenden sollte.
Sie benennen es; von da an sagt DENIS Ihnen, wenn jemand danach fragt. Ein Programm, das im Netzwerk nach Geräten
sucht, findet eine solche Adresse, indem es nach jeder einzelnen fragt, und wer sich bei einer Adresse vertippt, fragt
versehentlich danach.

**DENIS beantwortet nichts und ändert für ein stilles Ziel nichts im Netzwerk.** Es bemerkt nur die Anfrage. Es
beginnt deswegen nie eine Aktion: Eine Absenderadresse kann jeder setzen, der den Frame sendet, eine Anfrage ist also
kein Beweis, welches Gerät sie gesendet hat.

Stille Ziele kamen mit 4.11.0. Sie sind experimentell und standardmäßig aus: erprobt mit aufgezeichnetem und von Hand
erstelltem Verkehr, noch nicht in Netzwerken von Kunden.

## Einschalten

1. *Einstellungen → Erfassung → Stille Ziele → Einschalten…*. DENIS fragt nach Ihrem Passwort. Nur ein Administrator
   der gesamten Installation sieht diese Karte; niemand sonst bekommt die Liste zu sehen.
2. Die Regel *Stilles Ziel berührt* ist neu, sie wartet also auf der Seite *Regeln*, bis Sie sie einschalten. Solange
   sie wartet, sagt die Karte das.
3. *Stilles Ziel hinzufügen*.

## Ein Ziel auswählen

* **Eine Adresse.** Sie muss in einem Netz liegen, das DENIS an diesem Standort überwacht, und kein Gerät darf sie
  haben. DENIS lehnt die eigenen Adressen des Netzes ab, seine eigene Adresse und die eines Routers und eines Agenten.
  **Wählen Sie eine außerhalb jedes DHCP-Bereichs:** DENIS kennt die Bereiche nicht. Bekommt ein Gerät die Adresse
  später, wird das Ziel nicht mehr beobachtet, und die Liste sagt das. Solange DENIS seine Geräteliste nicht lesen
  kann, weiß es nicht, wer die Adresse hat: Es meldet nichts und zählt die Anfrage.
* **Ein Port.** Wählen Sie das Gerät und einen TCP-Port, den darauf nichts verwendet. DENIS sieht Verbindungen
  zwischen lokalen Geräten nur, solange es sie aufzeichnet (*Einstellungen → Erfassung → Netzwerkschnittstelle*), und
  nur dort,
  wo der Verkehr es erreicht, zum Beispiel über einen Mirror-Port. Wenn Sie das Gerät mit einem anderen
  zusammenführen, geht das Ziel auf das Gerät über, das bleibt.
* **IPv6.** Braucht `--ipv6`. Niemand durchsucht ein ganzes IPv6-Netz, wählen Sie also eine Adresse, die jemand
  erraten (eine niedrige) oder irgendwo lesen könnte. Ein Switch gibt eine IPv6-Anfrage unter Umständen nur an die
  Ports weiter, die danach gefragt haben; ein Sensor an einem gewöhnlichen Port sieht sie dann nicht, ein Mirror-Port
  schon (beste Vermutung, nicht an echten Switches erprobt).

Sie können 32 Ziele benennen. Nennen Sie die Geräte, die absichtlich nach anderen suchen, etwa ein
Inventarisierungswerkzeug, unter *Geräte, die ohne Warnung fragen dürfen*, oder nutzen Sie *Dieses Gerät für dieses
Ziel erlauben* an einer Warnung.

## Was die Warnung sagt

| Was gesehen wurde | Bewertung |
|---|---|
| Nach der Adresse wurde gefragt (ARP oder IPv6 Neighbour Discovery) | 40 |
| Eine Verbindung zum Port wurde versucht | 50 |
| Eine Verbindung zum Port wurde vom Gerät angenommen | 60 |

Die Bewertung erreicht nie „hoch“, welches Gewicht die Regel auch hat. Ein Kanal, der nur wichtige Warnungen sendet,
sendet sie trotzdem. Es gibt höchstens fünf Warnungen je Ziel in einer Stunde, eine für jeden Absender, und höchstens
zwanzig insgesamt; der Rest wird gezählt.

Die Warnung nennt das Gerät, das die Anfrage als Absender angab, mit der Schnittstelle und dem VLAN, wo sie bekannt
sind. Sie ist nie Teil eines Vorfalls. Ein Vorfall desselben Geräts zeigt sie unter *Außerdem gesehen*; den Vorfall zu
schließen schließt die Warnung nicht.

## Wer nie eine Warnung auslöst

DENIS selbst und seine Agenten, das Gateway, Router und Access Points sowie die Geräte, die Sie erlaubt haben. Sie
werden auf der Karte gezählt. Eine Anfrage eines Routers bedeutet, dass der Fragende hinter ihm liegt, und DENIS kann
nicht sagen, wer es ist. Ein Gerät gilt hier nur dann als Access Point, Router oder Firewall, wenn eine Person diesen
Typ eingetragen hat; die eigene Vermutung von DENIS zählt nicht, weil sie darauf beruht, was das Gerät über sich
selbst sagt. In einer [hochverfügbaren](high-availability.md) Installation kennt DENIS die Hardwareadresse des anderen
Knotens nicht: Erlauben Sie dieses Gerät, wenn es nach einem Ziel fragt.

Eine Hardwareadresse, zu der DENIS noch kein Gerät hat, wird gezählt und nicht gemeldet.

## Was DENIS sehen kann

Für jedes Ziel sagt die Karte **Anfragen**, **Verbindungen** oder **Nicht feststellbar**. *Nicht feststellbar*
bedeutet, dass DENIS dort im letzten Tag überhaupt keine Anfrage oder keine Verbindung irgendeiner Art gesehen hat.
Dann sagt „nichts gesehen“ nichts aus.

* Nach einer Adresse wird nur in ihrem eigenen Netzsegment gefragt. Eine Anfrage aus einem anderen Segment kommt als
  eine des Routers an.
* Eine Anfrage, deren Schnittstelle nicht bekannt ist oder die von einem Agenten vor 4.11.0 kommt, wird gezählt und
  erzeugt keine Warnung.
* Eine Adresse gehört zu einem Netz eines Standorts. Dieselbe Adresse in einem anderen [getrennten
  Netz](multi-tenancy.md) ist eine andere Adresse.
* Wer sehr viele Anfragen sendet, kann eine verbergen: DENIS verfolgt höchstens 128 Adressen (32 bei IPv6) eines
  Absenders in fünf Sekunden, 50.000 Absender gleichzeitig und 1.000 Beobachtungen zwischen zwei Auswertungen.
* Der Teil eines Kunden in einer Installation hat keine eigene Erfassung; seine Ziele werden über seine Agenten
  beobachtet.
* Mit dem Gewicht 0 der Regel wird nichts betrachtet und nichts gezählt.
* Die Zählwerte liegen im Arbeitsspeicher und beginnen von vorn, wenn DENIS startet.

## Wer was sieht

Die Liste ist für Administratoren der Installation. Sie steht in keinem Export, ist mit keinem API-Token lesbar, kein
Werkzeug für KI-Assistenten, und ein MSP kann sie nicht über seine Verbindung lesen. Eine Warnung nennt das eine Ziel,
um das es geht, und geht dorthin, wohin Ihre Warnungen gehen: an Ihre Kanäle, Ihr SIEM und, falls Sie sie nutzen, an
einen MSP und an KI-Funktionen. Jede Änderung steht im Audit-Protokoll mit der Nummer des Ziels, ohne seine Adresse.

<!-- source-sha256: 602d4fd4545ffa90b2973c7a00c15cecf67db078fe71f723fed5975a4254171b -->
