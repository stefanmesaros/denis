# Validácia vynucovania

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/validation.md).*

Táto stránka hovorí, čo bolo pri každom vynucovacom konektore otestované, na akej úrovni, a čo nie. Netvrdí nič, čo nie je
otestované. Má dve časti: výsledky **validačného postroja** (zoznam scenárov, ktorý beží vo vlastnej sade testov DENIS
proti simulovanému zariadeniu každého konektora, ktorý pokrýva) a **laboratórny kontrolný zoznam**
pre testy, na ktoré vie odpovedať len skutočné zariadenie.

## Štyri úrovne

| Úroveň | Čo sa urobilo | Čo to môže ukázať |
|---|---|---|
| **Otestované jednotkovo** | Malé časti samostatne: kontroly konfigurácie, kontroly adries, parsery, ochrany. | Časť robí to, čo hovorí jej test. |
| **Otestované integračne so simuláciou** | Skutočný konektor, skutočný kód plánu, použitia, uvoľnenia, vypršania, zosúladenia a účtovnej knihy proti **simulovanému** zariadeniu (zástupný server, ktorý hovorí protokolom výrobcu, napísaný podľa dokumentácie výrobcu). Matica nižšie je na tejto úrovni. | Vlastný kód DENIS sa správa tak, ako hovorí scenár, keď sa zariadenie správa tak, ako je simulované. **Nič** nehovorí o tom, ako sa správa skutočné zariadenie alebo jeho softvér. |
| **Validované proti živému API** | Konektor proti skutočnej službe výrobcu alebo virtuálnemu zariadeniu bez účinku na produkciu. | Čo API výrobcu naozaj odpovedá, pre verziu, ktorá bola testovaná. Zatiaľ len čiastočné výsledky: switche Cisco Catalyst cez SNMP a Cisco FTD cez FDM a cez FMC v pieskovisku Cisco DevNet (pozri tabuľky nižšie). Zariadenie v pieskovisku môže byť fyzické alebo virtuálne; každý výsledok hovorí, ktoré, a virtuálne sa nikdy nenazýva skutočným zariadením. |
| **Validované na skutočnom hardvéri** | Laboratórium majiteľa: skutočné zariadenie, testovací klient, sonda, ktorá vidí, či prevádzka naozaj ustala. Zaznamenáva sa po akciách (zariadenie, akcia, metóda, verzia) vo vlastnom validačnom zázname projektu a v tabuľkách *Validované* na stránkach konektorov. | Čo zariadenie naozaj urobilo, pre verziu, ktorá bola testovaná. |

Prejdenie na jednej úrovni sa nestáva prejdením na ďalšej. Výsledok pre jednu akciu sa neprenáša na inú akciu
toho istého konektora.

## Scenáre

Každý scenár beží v databáze a s vlastným simulovaným zariadením, tou istou cestou ako konzola:
plán s jeho odmietnutiami, použitie, spätné čítanie, uvoľnenie, úloha vypršania a úloha zosúladenia. Scenár
nikdy nevypína ochranu: núdzový vypínač a hodinový limit sa nastavujú tak, ako ich nastavuje stránka nastavení, a
nič iné sa nemení okrem simulovaného zariadenia.

| Scenár | Čo kontroluje | Laboratórny riadok |
|---|---|---|
| Núdzový vypínač | Keď je vypínač vypnutý, na zariadenie sa nič nedostane. Plán vytvorený pred vypnutím vypínača je pri použití odmietnutý (vypínač sa kontroluje znova). Uvoľnenie stále funguje aj s vypnutým vypínačom. | T14 |
| Hodinový limit | Pri limite jedna je druhá akcia odmietnutá a zariadenia sa nedotkne. | T15 (súbežný prípad len v laboratóriu) |
| Nesprávne prihlasovacie údaje | Údaje, ktoré zariadenie neprijme: žiadna zmena na zariadení, žiadny falošný úspech a bajty údajov sa neobjavia v žiadnom výsledku, auditnom riadku ani riadku účtovnej knihy (skontrolované bez ich vytlačenia). Potom správne údaje znova fungujú. | T02 |
| Prihlasovacie údaje len na čítanie | Údaje, ktoré smú čítať, ale nie zapisovať: nikdy sa nehlási ako v platnosti, na zariadení sa nič nedrží. | T02 |
| Spojenie stratené pred zápisom | Na zariadenie sa nedostane žiadna požiadavka: nehlási sa ako v platnosti, nič sa nedrží a keď je linka späť, všetko skončí tam, kde začalo, a nová požiadavka funguje. | T13 |
| Spojenie stratené po ktoromkoľvek kroku použitia | Pri zariadeniach cez HTTPS sa linka prereže po každom spojení použitia postupne (preposielač medzi DENIS a simulovaným zariadením). Nech je miesto rezu akékoľvek: ak zariadenie zmenu drží, aktívny riadok účtovnej knihy ju vie vrátiť; „v platnosti“ sa hlási len vtedy, keď ju zariadenie drží; keď je linka späť, spätné čítanie a uvoľnenie vrátia zariadenie tam, kde začalo. | T13 |
| Odpoveď stratená po úspešnom zápise | Zariadenie zápis uplatní a odpoveď nikdy nepríde: DENIS povie nepotvrdené alebo v platnosti (nikdy zlyhalo), zariadenie zmenu drží, aktívny riadok ju vie vrátiť, DENIS neposiela druhý zápis, spätné čítanie pri zosúladení riadok nezavrie ako zlyhaný a uvoľnenie obnoví stav. | T11 |
| Nezhoda pri spätnom čítaní | Zariadenie odpovie úspechom a zmenu neuplatnilo: nikdy sa nehlási ako v platnosti. | T05 |
| Uvoľnenie po reštarte DENIS | Databáza sa otvorí znova, v pamäti sa nič nedrží; aktívny riadok tam je a uvoľnenie zariadenie obnoví. | T25 |
| Čas vypršal, kým bol DENIS vypnutý | Po reštarte po čase konca prvý prechod vypršania uvoľní akciu po lehote. | T26 |
| Hodnota medzitým zmenená | Niekto iný zmení zariadenie po tom, ako DENIS konal (vyberie položku alebo nastaví inú VLAN). Uvoľnenie neprepíše, čo urobil druhý človek, a nenechá akciu aktívnu. | T19 |
| Duplicitná požiadavka | Ten istý plán použitý dvakrát je jedna zmena (druhá odpoveď je prehratie prvej). Nová požiadavka na cieľ, ktorý má aktívnu akciu, je odmietnutá. | T09 |
| Chránený cieľ | Cieľ na vlastnom chránenom zozname konektora je odmietnutý v pláne a zariadenia sa nedotkne. | T16 |
| Cieľ na zozname Nezasahovať | Cieľ na zozname Nezasahovať je odmietnutý v pláne. | T16 |
| Cieľ z infraštruktúry | Cieľ, ktorý inventár pozná ako bránu alebo uplink switcha, je odmietnutý v pláne. | T16 |

Postroj kontroluje sám seba: jeho vlastné testy naraz pokazia jednu vec v simulovanom zariadení (prihlasovacie údaje, ktoré sa objavia
v zázname, cieľ, ktorý nič nechráni, zariadenie, ktoré neskončí tam, kde začalo, zariadenie, ktoré zmenu neukáže)
a vyžadujú, aby zodpovedajúci scenár sčervenal.

## Výsledky postroja

Spustite ho cez `cargo test --lib validation` (asi pol minúty). Každý stĺpec je jeden konektor a **jeho primárna
akcia v simulácii**:

* Cisco: presunúť prístupový port do karanténnej VLAN (`vmVlan`), odpovede simulovaného Catalyst 2960-X.
* Všeobecné SNMP: presunúť prístupový port do karanténnej VLAN (`dot1qPvid`) na simulovanom switchi, ktorý odpovedá na celú
  štandardnú sadu, so spätným čítaním zoznamov portov VLAN.
* Palo Alto: zablokovať zariadenie cez **statickú** skupinu adries (zmena kandidáta, čiastočný commit).
* FortiGate: zablokovať zariadenie cez skupinu adries.
* MikroTik: zablokovať zariadenie cez zoznam adries.
* UniFi: zablokovať drôtového klienta podľa jeho hardvérovej adresy (`block_sta`).

<!-- matrix:start -->
| Scenár | Cisco | Všeobecné SNMP | Palo Alto | FortiGate | MikroTik | UniFi |
|---|---|---|---|---|---|---|
| Núdzový vypínač blokuje zápisy (pri použití sa kontroluje znova); uvoľnenie stále funguje | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Hodinový limit drží | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Nesprávne prihlasovacie údaje: nič nezapísané, údaje v žiadnom zázname | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Údaje len na čítanie: nič nezapísané, žiadny falošný úspech | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Spojenie stratené pred zápisom | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Spojenie stratené po ktoromkoľvek kroku použitia (každé miesto rezu) | nepokryté | nepokryté | prešlo | prešlo | prešlo | prešlo |
| Odpoveď stratená po úspešnom zápise: neznámy stav, zosúladenie, žiadny druhý zápis | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Nezhoda pri spätnom čítaní: úspech ohlásený, nič neuplatnené | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Uvoľnenie po reštarte DENIS | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Čas vypršal, kým bol DENIS vypnutý: uvoľnené po opätovnom štarte | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Hodnota medzitým zmenená niekým iným: žiadne prepísanie | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Duplicitná požiadavka: len jedna zmena | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Chránený cieľ odmietnutý | nepokryté | nepokryté | prešlo | prešlo | prešlo | prešlo |
| Cieľ na zozname Nezasahovať odmietnutý | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
| Cieľ z infraštruktúry odmietnutý | prešlo | prešlo | prešlo | prešlo | prešlo | prešlo |
<!-- matrix:end -->

„Nepokryté“ znamená, že simulácia takú situáciu nevie vytvoriť. Nič sa ticho nepreskakuje: každý konektor vo svojom teste vyhlasuje
svoje nepokryté scenáre a test zlyhá, keď sa vyhlásený zoznam a skutočný výsledok líšia.
Dôvody:

<!-- reasons:start -->
- Cisco / Spojenie stratené po ktoromkoľvek kroku použitia (každé miesto rezu): k zástupnému zariadeniu nevedie linka, ktorú by sa dalo prerezať (nie je TCP spojenie na prerezanie)
- Cisco / Chránený cieľ odmietnutý: zástupné zariadenie nemá chránený cieľ
- Všeobecné SNMP / Spojenie stratené po ktoromkoľvek kroku použitia (každé miesto rezu): k zástupnému zariadeniu nevedie linka, ktorú by sa dalo prerezať (nie je TCP spojenie na prerezanie)
- Všeobecné SNMP / Chránený cieľ odmietnutý: zástupné zariadenie nemá chránený cieľ
<!-- reasons:end -->

Ako čítať tabuľku a čo neukazuje:

* Prejdenie je len na úrovni integrácie so simuláciou (pozri tabuľku úrovní). Simulované zariadenia boli napísané podľa
  dokumentácie výrobcov a tam, kde existujú, podľa odpovedí zaznamenaných na skutočných zariadeniach; o skutočnom
  zariadení sa môžu mýliť.
* SNMP beží cez UDP. Nesprávna community, stratená požiadavka aj stratená odpoveď vyzerajú ako ticho, preto pri dvoch stĺpcoch SNMP
  končia nesprávne prihlasovacie údaje ako **nepotvrdené** (nikdy v platnosti, zariadenie nedotknuté, uvoľnenie ho zavrie) namiesto
  odmietnutých a „spojenie stratené“ je stratená požiadavka. Samotný transport môže poslať jeden identický, absolútny SET najviac
  trikrát, keď nepríde odpoveď; scenár povoľuje presne to a nič viac.
* Switch nemá vlastný zoznam chránených adries; zariadenie za portom chráni zoznam Nezasahovať
  a infraštruktúrne pravidlá, ktoré majú vlastné riadky.
* Použitie, ktoré sa zastaví v polovici, môže zanechať nepoužívaný objekt vytvorený DENIS (napríklad objekt adresy FortiGate, ktorý
  nie je v žiadnej skupine). Nič nevynucuje; zosúlaďovací prechod ho uvedie ako osirelý a človek ho odstráni zo stránky
  Stav. Postroj také objekty odstraňuje tak, ako to robí tá stránka, a potom porovná zariadenie s tým, kde
  začalo. MikroTik si po uvoľnení zámerne ponecháva dve pravidlá zahodenia `DENIS managed`, preto nie sú súčasťou
  porovnania.
* Postroj netestuje súbežné akcie (dve karty prehliadača v tej istej sekunde), reštart zariadenia, 24-hodinové držanie
  ani opakované cykly. To sú laboratórne riadky (T15 súbežne, T18, T22, T23, T24).

### Konektory, ktoré v matici nie sú

Tieto majú vlastné testy so simulovaným zariadením, spúšťané tým istým kódom plánu, použitia a uvoľnenia, ale zatiaľ nebežia
cez spoločný zoznam scenárov. To je medzera, nie prejdenie.

- Meraki <!-- not-in-matrix:Meraki -->
- AWS <!-- not-in-matrix:Aws -->
- OPNsense <!-- not-in-matrix:Opnsense -->
- Hyper-V <!-- not-in-matrix:Hyperv -->
- SonicWall <!-- not-in-matrix:Sonicwall -->
- NSX <!-- not-in-matrix:Nsx -->
- WatchGuard <!-- not-in-matrix:Watchguard -->
- Check Point <!-- not-in-matrix:Checkpoint -->
- RADIUS Disconnect <!-- not-in-matrix:RadiusCoa -->
- Juniper SRX <!-- not-in-matrix:Juniper -->
- Azure <!-- not-in-matrix:Azure -->
- Proxmox <!-- not-in-matrix:Proxmox -->
- Cisco ASA <!-- not-in-matrix:Asa -->
- Cisco FTD cez FDM <!-- not-in-matrix:FtdFdm -->
- Cisco FTD cez FMC <!-- not-in-matrix:FtdFmc -->
- TP-Link Omada <!-- not-in-matrix:Omada -->
- Bezdrôtový kontrolér Cisco Catalyst 9800 <!-- not-in-matrix:Ciscowlc -->

## Čo je otestované na akej úrovni, podľa konektora

Posledný stĺpec opakuje, čo zaznamenáva validačný záznam projektu a stránka konektora; táto stránka
nepridáva vlastný výsledok z hardvéru. Čokoľvek, čo tam nie je uvedené, na skutočnom zariadení validované nie je.

| Konektor | Jednotkové testy | Integrácia so simuláciou (táto matica) | Živé API | Skutočný hardvér |
|---|---|---|---|---|
| Cisco Catalyst (SNMP) | áno (posúdenie portu, pravidlá o trunku a susedovi) | áno, karanténna VLAN | **Overené v pieskovisku Cisco DevNet, 29. októbra 2026, DENIS 4.3.0:** Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) a Catalyst C9200CX-12P-2X2G (IOS XE 26.02.1, fyzický kompaktný switch, SNMPv3). Na každom: čítanie tabuliek portov, MAC a VLAN, test zápisu, vypnutie a zapnutie portu a presun portu do karanténnej VLAN a späť, každé potvrdené spätným prečítaním switcha. Pozri nižšie. | Catalyst 2960-X (WS-C2960X-48TS-L, IOS 15.2(7)E4), SNMPv2c a v3: vypnutie portu, karanténna VLAN, uvoľnenie, odmietnutie uplinku. Riadky o poruchách a bezpečnosti nižšie zaznamenané nie sú. |
| Všeobecné ovládanie SNMP (`dot1qPvid`) | áno | áno, simulovaný switch, ktorý odpovedá na celú štandardnú sadu | nič zaznamenané | **Nič.** Žiadny model switcha nie je validovaný; D-Link DGS-1100-08V2 dal čiastočný výsledok (vypnutie portu funguje; bez tabuľky preposielania a objektov VLAN cez SNMP). |
| Palo Alto | áno | áno, blokovanie cez **statickú** skupinu adries (a ostatné cesty so statickou skupinou vo vlastných testoch konektora) | nič zaznamenané | PA-220, PAN-OS 10.1.14-h9: blokovanie cez dynamickú skupinu adries, blokovanie toku, ukončenie relácií, karanténa cez dynamickú skupinu. **Blokovanie cez statickú skupinu na hardvéri otestované nie je.** Natívny časový limit bol na PA-220 otestovaný (F6/F7) len ako záchranná sieť. |
| FortiGate | áno | áno, blokovanie cez skupinu adries | nič zaznamenané | FortiGate 40F, FortiOS 7.2.3: zablokovanie zariadenia, blokovanie toku, ukončenie relácií, karanténa. Neotestované: IPv6, HA, režim VDOM, T02, T04, T11 až T15, T21 až T23. |
| MikroTik | áno | áno, blokovanie cez zoznam adries | nič zaznamenané | E50UG, RouterOS 7.21.4: zablokovanie zariadenia, blokovanie toku, karanténa podľa adresy, ukončenie relácií (s predpokladmi); blokovanie podľa MAC a odpojenie Wi-Fi klienta cez CAPsMAN (hAP ax lite, 6. a 9. novembra 2026, nižšie); blokovanie klienta za prístupovým bodom MikroTik zabralo asi do troch sekúnd (6. novembra 2026). Neotestované: vypnutie portu. |
| UniFi | áno | áno, **blokovanie klienta podľa MAC** (`block_sta`) | nič zaznamenané | Cloud Gateway Ultra (UniFi OS 5.1.33, Network 10.6.106): dve akcie s firewallovou politikou; a s prístupovým bodom nanoHD, 29. októbra 2026, **len pre bezdrôtových klientov**: blokovanie podľa MAC (nepripojil sa znova, uvoľnenie ručne a automatické vypršanie po 5 minútach) a odpojenie Wi-Fi. **Blokovanie drôtového klienta podľa MAC validované nie je** (na skúšobnom stole sa prevádzka vrátila skôr, než čas uplynul); akcie s portmi otestované nie sú. |
| AWS | áno | nie je v matici (vlastné testy so simulovaným EC2, spúšťané kódom plánu, použitia, uvoľnenia a vypršania) | **Overené v laboratórnom účte AWS (eu-central-1), 3. novembra 2026:** blokovanie hostiteľa cez izolačnú bezpečnostnú skupinu a karanténa, nájdenie podľa súkromnej IP adresy, štyri tagy `denis-`, uvoľnenie pri vypršaní, odmietnutie pre adresu, ktorú nemá žiadna inštancia, odmietnutia pre chránené id inštancií a siete. Neotestované: IPv6, viac rozhraní na jednej inštancii, obmedzovanie (throttling). | Kategória: cloud (laboratórny účet). Žiadny hardvér v tom nie je. |
| Cisco FTD cez FDM | áno | nie je v matici (vlastné testy so simulovaným zariadením) | **Zablokovanie zariadenia cez skupinu sietí overené v pieskovisku.** Virtuálny FTD 7.0.1-84 v pieskovisku Cisco DevNet, 29. októbra 2026, DENIS 4.3.1: *Testovať pripojenie*, plán, použitie (`enforced`, spätne prečítané, nasadenie asi 66 s), uvoľnenie (`restored`, asi 63 s), upratanie; prihlásenie a tokeny, zoznamy, vytvorenie objektu a skupiny. Nespustené: karanténa, pravidlá tokov, HA, iné verzie FTD. Pozri [ftd_fdm.md](ftd_fdm.md). | **Nič.** (Nie je to fyzický FTD; DENIS túto metódu ukazuje ako „Overené v pieskovisku“, bez značky Experimentálny a bez laboratórnych prepínačov, a ostatné akcie FDM zostávajú experimentálne.) |
| Cisco FTD cez FMC | áno | nie je v matici (vlastné testy so simulovaným zariadením) | **Zablokovanie zariadenia cez dynamický objekt overené v pieskovisku.** Virtuálny FMC 7.7.12 v pieskovisku Cisco DevNet, 29. októbra 2026: *Testovať pripojenie*, plán, použitie (`enforced`) a uvoľnenie (`restored`), potvrdené spätným čítaním DENIS a novým prihlásením do FMC (mapovanie po použití prítomné, po uvoľnení chýba); testovací objekt bol zmazaný. Nespustené: blokovanie cez skupinu sietí, karanténa, pravidlá tokov, nasadenie. Pozri [ftd_fmc.md](ftd_fmc.md). | **Nič.** (Nie je to fyzický FMC; DENIS túto metódu ukazuje ako „Overené v pieskovisku“ a ostatné akcie FMC zostávajú experimentálne.) |
| Bezdrôtový kontrolér Cisco Catalyst 9800 | áno (prihlásenie, klienti a prístupové body čítané cez RESTCONF, odmietnutia, odpojenie a jeho poznámka o tabuľke klientov) | nie je v matici (vlastné testy so simulovaným kontrolérom) | nič zaznamenané | **Nič.** Žiadny skutočný Catalyst 9800 nebol použitý. Modely YANG, listy a RPC na odpojenie sú zdokumentované vo verejných súboroch YANG od Cisco; tvar URL a odpoveď volania RPC, oprávnenie potrebné pre používateľa len na čítanie, `ip http authentication local`, výber `fields` a význam `neigh-mac` sú najlepšie odhady (pozri [ciscowlc.md](ciscowlc.md)). Obraz 9800-CL skontroluje modely a prihlásenie; klienti a susedia potrebujú skutočný prístupový bod. |
| TP-Link Omada | áno (prihlásenie, lokalita, blokovanie a uvoľnenie, odmietnutia, čítanie klientov) | nie je v matici (vlastné testy so simulovaným kontrolérom) | **Overené na skutočnom kontroléri, 5. novembra 2026:** Omada Controller 5.15.24.19 s ER605 v2.30 a EAP110(EU) v4.0. Stránka identity, prihlásenie, lokalita, zariadenia, klienti (zoznam v1; tento kontrolér na zoznam v2 odpovedá 404) a vlastný príznak `blocked` jedného klienta; vlastné volanie blokovania kontroléra odpojilo klienta Wi-Fi asi za dve sekundy a klient sa mohol hneď po uvoľnení znova pripojiť. | **Už nie je experimentálny (4.4.2, rozhodnutie majiteľa).** Ešte nevyskúšané: blokovanie drôtového klienta cez DENIS a meraný účinok na jeho prevádzku. |

### Prístupové body MikroTik: jeden konektor alebo viac

CAPsMAN je spôsob, ako pokryť veľa prístupových bodov MikroTik jedným konektorom (konektor správcu číta klientov CAP a koná na nich); samostatný prístupový bod potrebuje vlastný konektor, kým nebude existovať hromadný postup. Nový CAPsMAN bol 6. novembra 2026 nastavený na skutočnom E50UG (RouterOS 7.21.4, len balík `routeros`: ponuka je jeho súčasťou) s hAP ax lite ako prístupovým bodom a cez neho sa pripojil telefón; DENIS 4.4.3 takého správcu číta ako s novým zásobníkom Wi-Fi. Blokovanie telefónu podľa MAC cez tento konektor ho odhlásilo z Wi-Fi, pripojenie počas blokovania bolo odmietnuté, po skončení blokovania (5 minút) sa telefón mohol znova pripojiť a samotné odpojenie telefón zhodilo asi za 3 sekundy (hneď sa znova pripojil, ako sa očakávalo): **overené** 9. novembra 2026 (blokovanie podľa MAC, uvoľnenie a odpojenie, s jedným prístupovým bodom pod správcom CAPsMAN). Nevyskúšané: veľa prístupových bodov pod jedným správcom. Starší balík `wireless` a starší CAPsMAN nie sú podporované. Router, ktorý nemá vôbec ponuku Wi-Fi, odpovie, že nemá balík Wi-Fi: Reagovať mu metódy Wi-Fi ukazuje ako nedostupné. Pozri [mikrotik.md](mikrotik.md).

## Switche Cisco Catalyst v pieskovisku Cisco DevNet (29. októbra 2026)

Spustené s vydaným DENIS 4.3.0 proti switchu rezervovanému v pieskovisku Cisco DevNet, s voľným testovacím portom, karanténnou VLAN a statickou položkou MAC na porte, aby mal DENIS zariadenie, ktoré umiestniť. Všetko vytvorené na switchoch bolo potom odstránené a nič sa neuložilo do štartovacej konfigurácie. Sú to výsledky z pieskoviska: nie sú to výsledky z laboratória majiteľa a do testovacieho portu nebol zapojený žiadny klient.

| Switch | Čítanie | Test zápisu | Vypnutie portu, potom uvoľnenie | Karanténna VLAN, potom uvoľnenie |
|---|---|---|---|---|
| Catalyst C9300-24UX, IOS XE 17.15.1, SNMPv2c | porty, tabuľka MAC, tabuľky pre každú VLAN, tabuľka trunkov | prešiel (zápis rovnakej hodnoty stavu portu a prístupovej VLAN) | prešlo, potvrdené spätným prečítaním switcha | prešlo, potvrdené spätným prečítaním switcha |
| Catalyst C9200CX-12P-2X2G, IOS XE 26.02.1, SNMPv3 (authPriv, SHA-1 a AES-128, samostatní používatelia na čítanie a zápis) | porty, tabuľka MAC, tabuľky pre každú VLAN, umiestnenie po dvoch plánovaných čítaniach | prešiel cez používateľa na zápis | prešlo, potvrdené spätným prečítaním switcha | prešlo, potvrdené spätným prečítaním switcha |
| Stack Catalyst 9200L, dva C9200L-24P-4G, IOS XE 26.02.1, SNMPv3 (authPriv, SHA-1 a AES-128, samostatní používatelia na čítanie a zápis), 5. novembra 2026, DENIS 4.4.0 | porty oboch členov cez jednu adresu (Gi1/0/x a Gi2/0/x), stackové porty, tabuľka MAC, zoznam VLAN, PoE | prešiel cez používateľa na zápis | prešlo na porte druhého člena, potvrdené spätným prečítaním switcha | prešlo na tom istom porte, potvrdené spätným prečítaním switcha |

Čo behy v pieskovisku ešte ukázali:

* **Stack** odpovedá za všetkých svojich členov na jednej adrese. DENIS odmieta stackové porty (nie sú to fyzické porty), port pre správu a uplink, ktorého cesta môže niesť vlastné spojenie DENIS; obyčajný prístupový port druhého člena sa vypne a presunie do karanténnej VLAN ako port prvého. Nevyskúšané: klient na porte, odstránenie alebo opätovné načítanie člena, LLDP.

* Ochrany fungovali podľa návrhu: test zápisu je odmietnutý, kým je vynucovanie vypnuté, voľby portu zostávajú skryté, kým účet nemá oprávnenie, a plán potrebuje napísané meno portu a heslo.
* Na C9200CX nedostalo dopytovanie SNMPv2c s community žiadnu odpoveď (switch beží v zabezpečenom režime a správa je v samostatnom VRF; príčina nebola ďalej izolovaná). SNMPv3 cez toto VRF fungoval. Pre novšie IOS XE používajte SNMPv3.
* Rodina switchov sa pre IOS XE ukazuje ako „IOS“: kozmetická chyba.
* **Neotestované:** skutočný klient na porte a účinok na jeho prevádzku, vybratie alebo reštart člena stacku, odmietnutia agregácie liniek a trunku na skutočných portoch, LLDP, SHA-256 a AES-256 pre SNMPv3.
* **Cisco IOL v pieskovisku Cisco Modeling Labs od Cisco DevNet (virtuálne switche): netvrdí sa nič.** Virtuálny L2 switch IOL nevracia cez SNMP žiadnu tabuľku preposielania, takže DENIS čítal len jeho porty a odmietol každú akciu s portom, podľa návrhu (neháda). Používatelia SNMPv3 týmto obrazom neboli prijatí, takže tam žiadny test SNMPv3 nebol možný.

## Laboratórny kontrolný zoznam pre majiteľa

Pre každý konektor, na skutočnom zariadení, s projektovými poznámkami na testovanie hardvéru (testovací klient, záznam toho, čo zariadenie
odpovedalo) a spôsobom, ako vyvolať poruchy (prerezaná linka, stratená odpoveď). Najprv spustite riadený samotest
(`denis nac selftest`, pričom DENIS beží nad tou istou databázou: od 4.11.0 jeho kontrola vypršania zlyhá, keď server
blokovanie neukončil včas); riadky nižšie sú
tie, na ktoré matica nevie odpovedať. Každý výsledok zaznamenajte podľa zariadenia, akcie, metódy a verzie do validačného záznamu, nie do tejto matice.

1. **T02 zlyhanie prihlasovacích údajov.** Zadajte nesprávne tajomstvo, Test, potom Zablokovať. Očakávané: odmietnuté, nič nezapísané, tajomstvo v žiadnom
   zázname. (Matica ukazuje správanie DENIS proti simulovanému zariadeniu, ktoré údaje odmietne.)
2. **T11 a T12 stratená odpoveď, T13 spadnuté spojenie.** Zdržte odpoveď na zápis za časový limit DENIS; samostatne zahoďte
   prevádzku na zariadenie počas zápisu. Očakávané: *nepotvrdené* (nikdy „odmietnuté, nič sa nezmenilo“), sonda ukazuje
   skutočný stav, spätné čítanie riadok zavrie, uvoľnenie funguje.
3. **T14 núdzový vypínač, T15 hodinový limit.** Vrátane súbežného prípadu (dve karty, tá istá sekunda), ktorý matica
   nepokrýva.
4. **T25 uvoľnenie po reštarte.** Zablokujte, zastavte DENIS, spustite ho, uvoľnite. Očakávané: zariadenie je späť tam, kde začalo.
5. **T26 vypršanie, kým je DENIS vypnutý.** Zablokujte na päť minút, zastavte DENIS pred koncom, spustite ho potom. Očakávané:
   akcia sa uvoľní pri štarte. Na **Palo Alto** so zapnutým natívnym časovým limitom: tag musí zmiznúť asi
   15 minút po konci blokovania, aj keď sa DENIS nikdy nevráti; potom predĺžte blokovanie so zapnutým limitom a skontrolujte,
   že tag žije do nového konca. (Natívny limit zostáva predvolene vypnutý, kým sa toto nespustí.)
6. **T19 súbežná úprava.** Zmeňte zariadenie ručne, kým DENIS koná, aj po tom, ako konal; DENIS vašu zmenu nesmie vrátiť.
7. **Prerušené použitie.** Prerežte linku k zariadeniu medzi dvoma zápismi jednej akcie (FortiGate: po objekte
   adresy, pred členom skupiny; Palo Alto: po zmene kandidáta, pred commitom). Očakávané: stránka
   Stav uvedie nepoužívaný objekt ako osirelý, jeho odstránenie funguje a zariadenie blokovanie nedrží.
8. **Len SNMP.** So zachytávaním paketov na switchi, pri jednej stratenej odpovedi: ten istý SET tej istej VLAN príde najviac
   trikrát a žiadna iná hodnota sa nezapíše. Potom nesprávna community na zápis: na switchi sa nič nezmení.
9. **T18 reštart, T22 opakovanie (20 cyklov), T23 dlhodobý test (24 hodín), T24 dve inštancie.** Reštart zariadenia a DENIS počas akcie, dvadsať cyklov použitia a uvoľnenia za sebou, 24-hodinový dlhodobý test a dve inštancie DENIS proti jednému zariadeniu; každý musí skončiť tak, že zariadenie spätne prečítané je v očakávanom stave.

Keď laboratórny riadok prejde, matica sa nemení: hardvérový výsledok ide do validačného záznamu pre toto zariadenie, akciu
a verziu. Keď laboratórny riadok zlyhá, najprv doplňte situáciu do simulovaného zariadenia (aby zostala nájdená) a potom opravte
konektor.

<!-- source-sha256: 843942e2189cc8575a4cbe0494d1eb1797a07407e08e234eb72ff90ea7987c03 -->
