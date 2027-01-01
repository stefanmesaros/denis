# Incidenty

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/incidents.md).*

Rušná sieť môže pre jednu skutočnú udalosť vyvolať desiatky upozornení: napadnuté zariadenie môže spustiť upozornenie na nový cieľ,
potom na nový port, potom anomáliu objemu, každé ako samostatný riadok na stránke Upozornenia, ak ich nikto nezoskupí.
**Incidenty** (vlastná stránka v ponuke hneď za Upozorneniami) toto zoskupenie urobia za vás: súvisiace upozornenia sa stanú jedným incidentom s
vlastnou prioritou, takže pracujete s incidentom namiesto hádania, ktoré upozornenia patria k sebe. Samotné upozornenia sa
nemenia: naďalej sa zobrazujú na stránke Upozornenia, rovnako spúšťajú upozornenia na kanáloch a naďalej sa počítajú do
skóre rizika zariadenia; incident je druhý, vyšší pohľad na tie isté údaje, nie ich náhrada. Upozornenie,
ktoré zostane samostatné, ostáva na stránke Upozornenia; krátku verziu uvidíte na prázdnej stránke Incidenty v texte **No incidents. DENIS groups related alerts into one
incident when a recognised pattern (or several unrelated signals about the same device) shows up**.

Toto celé beží na vlastných pravidlách DENIS: pri otváraní, rozširovaní ani priorizovaní incidentu sa AI nepoužíva. Poskytovateľ AI
môže voliteľne pridať druhý názor na incident, na ktorý sa už pozeráte (pozri
[Posúdiť dôsledky pomocou AI](#posúdiť-dôsledky-pomocou-ai) nižšie), ale vlastný verdikt DENIS vidíte ako prvý a
ten riadi upozorňovanie.

## Čo otvára incident

Spustiť ho môžu tri rôzne veci a DENIS podľa obsahu incidentu povie, ktorá to bola:

* **Rozpoznaný viacfázový vzor.** Určité postupnosti upozornení z toho istého zariadenia (alebo tej istej lokality pri
  problémoch celej siete) v zodpovedajúcom časovom okne sú dosť konkrétne na pomenovanie:
  * *Niekto sa snaží stať sa bránou alebo DNS serverom siete*: stupňujúca sa činnosť falošného DHCP/RA,
    teraz doplnená aj o zariadenia, ktoré naozaj prešli na nový resolver (`dns_resolver_changed`, pozri
    [Pasívne DNS](passive-dns.md)), čo z falošného ohlásenia robí skutočné presmerovanie.
  * *Neautorizovaná stanica komunikuje s priemyselným kontrolérom a následne ho mení*
  * *Zariadenie mapuje sieť a rozosiela smerom von port typický pre červa*
  * *Zariadenie preskenovalo sieť a potom prvýkrát použilo niečo nové*
  * *Zariadenie prehľadalo sieť a potom prekročilo do zóny, do ktorej nemá povolený prístup* (`lateral_movement`:
    sken alebo ARP sweep, po ktorom na tom istom zariadení nasleduje `segmentation_violation`, pozri
    [Zóny a politiky](segmentation.md)).
  * *Zariadenie kontaktovalo známu škodlivú infraštruktúru a vykazuje ďalšie známky kompromitácie*
  * *Zariadenie, ktoré sa práve pripojilo, okamžite preskúmalo sieť alebo sa za ňu vydávalo*
  * *Viacero spoľahlivo online zariadení naraz prestalo komunikovať*

  Jedno upozornenie môže byť krokom viacerých z nich (sken patrí do štyroch): od 4.10.1 sa každý vzor posudzuje sám, s
  vlastným časovým limitom, a upozornenie sa počíta iba ako jeden krok.

  Každý má vlastnú logiku priority (nižšie); názov na stránke Incidenty je presne uvedený zrozumiteľný
  opis, nie je čo dekódovať.
* **Jedno samostatné upozornenie s vysokou závažnosťou**, pre druh upozornenia dosť závažný na to, aby nikdy
  nepotreboval druhé upozornenie na odôvodnenie vlastného incidentu (kontakt so známou škodlivou adresou, falošný
  server DHCP, konflikt ARP na bráne…). Platí to aj vtedy, keď to isté zariadenie už malo skorší nesúvisiaci znak,
  ktorý ešte čakal na druhý (4.10.1): incident potom obsahuje oba.
* **Viacero nesúvisiacich druhov upozornení o tom istom zariadení krátko po sebe**: aj keď ani jedno z nich samo
  nezodpovedá pomenovanému vzoru vyššie, dva a viac skutočne rôznych druhov upozornení o jednom zariadení v krátkom okne samy
  stoja za pozretie, preto DENIS preň otvorí obyčajný incident „súvisiacich upozornení“.

Dva druhy upozornení nikdy neotvoria incident ani sa k nemu nepripoja (4.11.0): upozornenia [tichého
cieľa](quiet-targets.md), ktorých adresa odosielateľa sa dá sfalšovať, a [`bittorrent_use`](detection-rules.md),
domáce pravidlo. Dotknutý tichý cieľ sa ukazuje vedľa incidentu.

Incident ďalej pohlcuje zodpovedajúce upozornenia (a môže vystupňovať zo vzoru s nižšou prioritou na vyšší), kým
prichádzajú; prestane rásť, keď sa nejaký čas nič nové nepripojí. Ak sa nové upozornenie pripojí k incidentu, ktorý
už niekto potvrdil alebo vyriešil, incident sa sám vráti do stavu **Otvoriť** a povie prečo; nové upozornenie
je tiež otvorené a uzavreté upozornenia zostávajú uzavreté.

## Práca s incidentom: potvrdiť, vyriešiť, znova otvoriť

Incident má tri stavy zobrazené ako pruh na vrchu jeho podrobností s tým, kto a kedy urobil každý krok:

| Stav | Význam | Ako sa doň vstupuje |
|---|---|---|
| **Otvoriť** | nikto ho neprevzal | DENIS ho otvoril, pripojilo sa nové upozornenie alebo ho človek znova otvoril |
| **Potvrdené** | niekto na ňom pracuje | **Potvrdiť incident** (dôvod netreba) |
| **Vyriešené** | bolo prijaté rozhodnutie | **Vyriešiť…**: zvolíte *Vyriešené*, *Falošný poplach* alebo *Očakávané správanie* (povinné) a môžete pridať poznámku |

Tlačidlá hovoria presne, čo urobia, lebo tú istú vetu zaznamená história: *Vyriešiť…* sa otvorí
s „12 open alerts will be closed with this decision; 3 already closed keep theirs“. Pravidlá:

* **Rozhodnutie ide na upozornenia incidentu a nikam inam.** Potvrdenie uzavrie jeho ešte otvorené upozornenia ako
  videné (bez dôvodu); vyriešenie im dá vaše rozhodnutie vrátane tých, ktoré tento incident uzavrel, keď bol len
  potvrdený. Nikdy nemení zistenie, položku práce ani iný incident.
* **Vlastné skoršie rozhodnutie človeka sa neprepisuje.** Upozornenie, ktoré už niekto uzavrel s vlastným dôvodom, si ho
  ponecháva; dialóg ich počíta („3 already closed keep theirs“).
* **Všetko je zaznamenané.** Každý krok je jeden riadok v histórii, do ktorej sa len pridáva (kto, kedy, z čoho na čo, dôvod,
  vaša poznámka a pri upozornení, že bolo uzavreté *cez incident č. 12*), zobrazený v **Rozhodnutiach** v
  incidente a v **Histórii** každého jeho upozornenia (pred 4.6.0 tam tiež **Rozhodnutia**), uchovaný v auditnom zázname (`incident.ack`, `incident.resolve`, `incident.reopen`)
  a, ak ste zapli tok incidentov, každé rozhodnutie o incidente sa pošle aj do vášho SIEM. Poznámka je voľný text a
  vždy sa zobrazuje ako text.
* **Omyl sa lacno vráti.** **Znovu otvoriť** jedným kliknutím vráti incident do stavu otvorený (poznámka je voliteľná) a zanechá
  riadok; uzavreté upozornenia zostávajú uzavreté, lebo to bolo ich rozhodnutie. Zrušenie potvrdenia jedného upozornenia funguje
  rovnako: skoršie rozhodnutie zostáva v histórii.
* **Stav, ktorý táto verzia nepozná, sa ponechá tak.** Incident zapísaný novšou verziou DENIS (napríklad po
  návrate na staršiu) s iným stavom než tri uvedené nevykoná žiadnu akciu: potvrdenie, vyriešenie aj opätovné otvorenie
  odpovedia, že stav je neznámy a že DENIS treba aktualizovať na verziu, ktorá ho zapísala, a nové upozornenie,
  ktoré sa k nemu pripojí, ho znova neotvorí.

Zoznam incidentov filtruje *Otvoriť*, *Potvrdené*, *Vyriešené* alebo *Všetky*; odznak v bočnom paneli počíta len otvorené incidenty so stavom
*Konať hneď* alebo *Preskúmať dnes*. Potvrdenie ani vyriešenie incidentu neodstráni jeho upozornenia z histórie
stránky Upozornenia: sú jednoducho potvrdené s uvedeným incidentom.

## Súvisiace zistenia

Incident je prípad, na ktorom niekto pracuje; [zistenie](detection-rules.md#zistenia-pretrvávajúce-problémy-s-opravou) je
trvalý stav, ktorý platí, kým nezmizne jeho príčina. Sú prepojené, nikdy zlúčené: **uzavretie incidentu nikdy
neuzavrie zistenie a odstránenie zistenia nikdy neuzavrie incident.**

Prepojenia sa vypočítajú pri pohľade, zo zariadení, o ktorých incident je (zariadenie za každým upozornením, nie
zariadenie, na ktorom sa niečo urobilo):

* **Súvisiace zistenia** incidentu vypisujú otvorené zistenia na týchto zariadeniach (so stavom akceptovaného rizika a
  položkou práce, ak existujú) a tie, ktoré boli od začiatku incidentu odstránené („no longer present since 2 Oct“): pobádajú
  pozrieť sa na incident znova, nič viac. Zistenie, ktoré sa objavilo až po poslednom upozornení incidentu, je uvedené
  a povie to.
* **Sledovať nápravu…** vedľa zistenia vytvorí [položku práce](operations.md#sledovanie-opravy-pracovné-položky), ktorá si pamätá, že bola
  sledovaná z tohto incidentu („Z incidentu č. 12“), čo je odpoveď na otázku „čo ste s tým urobili“.
* Keď riešite incident, kým sú niektoré súvisiace zistenia otvorené bez položky práce, dialóg to povie a ponúkne
  **Sledovať nápravu…**; nikdy vás nezastaví.
* V opačnom smere zistenie na stránke **Zistenia** alebo na paneli zariadenia ukazuje **Videné v incidente č. 12** pre
  každý incident, v ktorom sa zariadenie objavilo a ktorý je stále otvorený alebo bol aktívny za posledných 30 dní.

Vidíte vždy len prepojenia medzi vecami, ktoré smiete čítať: incident z lokality, ktorú čítať nesmiete, sa nikdy neuvedie vedľa
zistenia a zariadenie z takej lokality sa nikdy neobjaví v zisteniach incidentu.

## Priorita: čo robiť najprv

Každý incident dostane jednu zo štyroch priorít, zobrazenú ako farebný štítok, z dvoch vecí, ktoré o ňom DENIS už vie:
**istota** (ako si je istý zhodou vzoru: vysoká/stredná/nízka) a **dopad** (čo je v hre: celá
sieť alebo fyzický/priemyselný proces na vrchu, nižšie kritické, zvýšené, bežné alebo málo dôležité
zariadenie). Kombinácia sa mapuje na:

| | Priorita | Význam |
|---|---|---|
| 🔴 | **Konať hneď** | vysoká istota a vážne dôsledky (alebo jedno z toho dotiahnuté do krajnosti); pozrite sa na to skôr než na čokoľvek iné |
| 🟠 | **Preskúmať dnes** | stále si zaslúži pozornosť v ten istý deň, ale nie je to pohotovosť |
| 🟡 | **Skontrolovať** | stojí za pozretie, keď sa k tomu dostanete |
| ⚪ | **Môže počkať** | nízka istota a malé dôsledky: pravdepodobne šum, ale zaznamenané pre prípad, že nie |

Od 4.10.1 je dopad najvyšší z dopadov zariadenia, ktoré to urobilo, **a zariadenia, ktorému sa to stalo**: notebook,
ktorý zapisuje do riadiaceho systému na úrovni Purdue 1, je *Konať hneď*, hoci na samotnom notebooku veľmi nezáleží.
Incident spred 4.10.1 sa prehodnotí, keď sa k nemu pripojí ďalšie upozornenie.

Zoznam incidentov sa zoraďuje najprv podľa priority, takže *Konať hneď* a *Preskúmať dnes* sú vždy navrchu bez ohľadu na to,
kedy prišli; odznak pri **Incidentoch** v bočnom paneli počíta len tieto dve. Kliknutím na incident uvidíte celý obraz:
časovú os všetkých členských upozornení v poradí, ktoré zariadenia sú dotknuté, a tie isté faktory skóre/istoty/dopadu
rozpísané vo vete.

## Posúdiť dôsledky pomocou AI

Ak je nastavený poskytovateľ AI a zapnuté **Nastavenia → Funkcie AI → Dôsledky incidentu**, podrobnosti incidentu
dostanú tlačidlo **Posúdiť dôsledky pomocou AI**: po kliknutí pošle vlastné upozornenia incidentu (druhy, skóre, dôvody,
vek) a dotknuté zariadenia (typ, kritickosť, úroveň Purdue a zóna; nikdy vlastníka, sériové číslo, štítky ani žiadny
iný údaj z inventára, ktorý ste zadali) vášmu zvolenému poskytovateľovi a zobrazí, čo by sa realisticky mohlo stať, ak sa
incident ignoruje, nevinné vysvetlenia, pri ktorých by nebolo dôvodu na obavy, a jeden fakt, ktorý by to rozhodol
tak či onak. Je to druhý, jasne označený názor popri vlastnej priorite DENIS založenej na pravidlách, nikdy nie jej náhrada
a nikdy nie to, čo riadi upozorňovanie. Ak sa odhad AI a priorita DENIS rozchádzajú,
odpoveď to výslovne povie, namiesto aby ich nechala stáť vedľa seba. Novšie upozornenie, ktoré sa k incidentu pripojí po
napísaní posúdenia, ho označí ako zastarané s ponukou spýtať sa znova. Potvrdenie, vyriešenie ani opätovné otvorenie človekom
to nerobí (od 4.5.0: predtým ktorýkoľvek takýto krok ukázal posúdenie ako zastarané).

**Nastavenia → Funkcie AI → Dôsledky incidentu, automaticky** (nemá zmysel bez zapnutého aj vyššie uvedeného tlačidla) píše
to isté posúdenie na pozadí pre otvorené incidenty, ktoré sú už na *Konať hneď* alebo *Preskúmať dnes*: keď incident
päť minút neprijíma nové upozornenia, najviac raz na incident a zmenu, s limitom 50 volaní denne
za všetky incidenty, takže odhad AI vidíte hneď po otvorení závažného incidentu namiesto čakania na kliknutie.

## Vypnutie a posielanie incidentov von

**Nastavenia → Oznámenia → Zoskupovať súvisiace upozornenia do incidentov** (predvolene zapnuté) je jediný prepínač pre
všetko vyššie: vypnutím sa novú koreláciu okamžite zastaví; samotné upozornenia a ich doručovanie do
vašich kanálov to v žiadnom prípade neovplyvní; existujúce incidenty zostanú, ako sú.

Každý kanál upozornení (Slack, Teams, e-mail, PagerDuty, …) si vo vlastnom nastavení **Doručovanie** volí medzi
*Každé upozornenie samostatne* (predvolené) a *Zoskupovať súvisiace upozornenia do incidentov*: druhá možnosť pošle jednu správu
vo chvíli, keď sa incident otvorí alebo vystupňuje, a k tomu každé upozornenie, ktoré sa do žiadneho nezaradilo, nikdy nie opakovanie za každé upozornenie už
pohltené do už nahláseného incidentu. Od 4.5.0 pošle aj jednu správu, keď nové upozornenie znova otvorí
incident, ktorý človek vyriešil (pod vlastným minimálnym skóre kanála), aby toto upozornenie nebolo tiché. Incident, ktorého
najnovšie upozornenie je v čase korelácie v DENIS staršie než deň (korelácia zapnutá po čase alebo po dlhom
zastavení), sa uloží, ale neodošle, ako pri limite toku jednotlivých upozornení. PagerDuty a ServiceNow pri vystupňovaní aktualizujú ten istý incident/ticket
namiesto otvorenia nového. O samotných kanáloch pozri [Upozorňovanie](alerting.md).

Export do SIEM/protokolov má rovnakú myšlienku: zapnite tok **incidentov** (Nastavenia → Integrácie), aby sa posielal jeden záznam na
otvorený, vystupňovaný, potvrdený, vyriešený alebo znova otvorený incident (so stavom a pri vyriešenom s tým, ako skončil),
popri toku jednotlivých upozornení alebo namiesto neho; pozri [Export](export.md).

## API

`GET /api/incidents` ich vypisuje (filtrované podľa lokality ako všetko ostatné; po stranách s `?limit=`); `GET
/api/incidents/{id}` vráti jeden s úplnou časovou osou a súvisiacimi zisteniami; `POST /api/incidents/{id}/ack`,
`/resolve` (s povinným `reason`) a `/reopen` vykonajú vyššie uvedené rozhodnutia; `GET /api/incidents/{id}/log` a `GET
/api/events/{id}/log` čítajú históriu. História má vlastnú dobu uchovávania (predvolene 3 roky, správcovia ju môžu
zmeniť alebo ju uchovávať navždy v *Nastavenia → Dáta → Retencia dát*) a prežíva upozornenia aj incidenty: každý
riadok upozornenia zaznamenáva druh, závažnosť, skóre, zariadenie a lokalitu upozornenia, takže na otázku „kto uzavrel
upozornenie 123, kedy a prečo“ sa dá odpovedať aj po jeho vyradení. `PUT /api/incidents/settings` prepína vyššie
uvedený prepínač zoskupovania. Pozri [referenciu API](api.md).

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým vypisovali na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popisom, ktorý vysvetľuje; odkaz „Viac v dokumentácii“ v ňom vedie sem.

* DENIS na pozadí koreluje súvisiace upozornenia do incidentov s pomenovanými vzormi (stránka Incidenty). Vypnutím sa korelácia okamžite zastaví; upozornenia a ich doručovanie to v žiadnom prípade neovplyvní.

<!-- source-sha256: e497632b508c65a80282db3a404fd34bcd0a0408807d8e9c6ee03da769435532 -->
