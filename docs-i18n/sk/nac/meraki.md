# Vynucovanie: Cisco Meraki

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/meraki.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa zverejnenej dokumentácie Dashboard API spoločnosti Meraki a skontrolované proti simulovanému Dashboardu vo vlastných testoch DENIS. Nič z toho nie je uvedené ako validované, na hardvéri ani v pieskovisku.

Kontroly len na čítanie proti skutočnému Dashboardu (pieskovisko Cisco DevNet Meraki, 2. decembra 2026, DENIS 4.6.2): overené boli *Testovať pripojenie*, kontrola siete a organizácie, zoznam skupinových politík a zoznamy zariadení a klientov. Overené boli aj odmietnutia pre neznámeho klienta, nesprávne id siete, nesprávne id organizácie, chýbajúcu skupinovú politiku, IP adresu namiesto MAC a trunk port. **Nespustilo sa žiadne blokovanie, karanténa ani akcia s portom.** Pieskovisko nemalo žiadneho klienta a každý port switcha bol trunk, ktorý účet pieskoviska nemohol zmeniť. Zablokovanie zariadenia, karanténa a vypnutie portu zostávajú experimentálne. Pozri nižšie *Čo je overené*.

Laboratórne použitie: blokovanie klienta (akcia spred 4.1) je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Akcie nové vo verzii 4.1 (karanténa skupinovou politikou, vypnutie portu switcha) navyše potrebujú *Povoliť experimentálne akcie (laboratórne použitie)*. Uvoľnenie akcie funguje vždy.

Okrem vlastných odmietnutí tohto konektora prechádza každá akcia cez neho spoločnými ochranami DENIS, a to skôr, než sa čokoľvek odošle: lokálna slučka, nešpecifikované, všesmerové a multicastové adresy, samotný DENIS, brána a adresa alebo MAC v otvorenom upozornení `arp_conflict` sú odmietnuté a zoznam, ktorý DENIS nedokáže prečítať, akciu odmietne.

## Tri možnosti Meraki

Meraki dáva DENIS tri rôzne spôsoby, ako konať, a nie sú rovnocenné. DENIS používa prvé dva a tretí zámerne nepoužíva.

| Možnosť | Na čo sa používa | Čo DENIS zapíše | Čo nerobí |
|---|---|---|---|
| **1. Politika klienta** `Blocked` | **Zablokovať zariadenie** | `PUT /networks/{id}/clients/{mac}/policy` s `devicePolicy = "Blocked"`. Politika, ktorú klient mal (vrátane id skupinovej politiky), sa zaznamená a po skončení akcie sa vráti. | Blokuje podľa MAC adresy, nie podľa IP adresy. Na každom produktovom rade neprerušuje už otvorené spojenie (pozri nižšie). |
| **2. Skupinová politika** | **Karanténa** | Ten istý koncový bod s `devicePolicy = "Group policy"` a `groupPolicyId` skupinovej politiky, ktorú ste **vy** vytvorili na karanténu. Po skončení akcie sa vráti predchádzajúca politika. | Nikdy nevytvára ani neupravuje skupinovú politiku. Čo skupinová politika povoľuje, je vaša vlastná definícia a DENIS to nekontroluje. Zablokovaný klient je odmietnutý (presun do karantény by blokovanie uvoľnil). |
| **3. Firewallové pravidlá MX vrstvy 3** | nič | nič | **Nepostavené, ani pre blokovanie toku, ani pre blokovanie hostiteľa.** `PUT .../appliance/firewall/l3FirewallRules` nahrádza celý zoznam pravidiel jedným volaním bez čísla revízie. Dvaja zapisovatelia si navzájom strácajú pravidlá a zoznam, ktorý vyjde zle, môže sieť zamknúť. DENIS by musel prečítať celý zoznam, pridať jedno otagované pravidlo a zapísať celý zoznam späť a nič v API mu nedovoľuje odmietnuť, keď sa zoznam medzitým zmenil. Blokovanie hostiteľa cez zakazujúce pravidlo `/32` sa zvážilo a z toho istého dôvodu vynechalo. |

Ešte dve veci, obe na **switchoch MS**:

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Vypnúť port** | `PUT /devices/{serial}/switch/ports/{portId}` s `enabled = false` na jednom porte switcha MS v nakonfigurovanej sieti, potom port prečíta späť. Uvoľňuje sa cez `enabled = true`, len keď je port stále vypnutý a switch je stále v sieti, v ktorej bol vypnutý (4.10.1; inak port skontroluje človek a akciu označí ako *vyriešenú ručne*). | Nikdy uplink (port, cez ktorý sa Dashboard dostáva k switchu), trunk, člen agregácie liniek, port so susedom LLDP alebo CDP ani port, o ktorom DENIS nevie ukázať, že je obyčajný prístupový. Odmietne sa aj vtedy, keď je port už vypnutý. |
| Karanténa cez VLAN (`access_vlan`) | V tomto vydaní nepostavená. | |
| Ukončiť relácie | Nedostupné: Meraki nedokumentuje žiadny spôsob, ako ukončiť reláciu na MX alebo MS. | |

Blokovanie toku (zakazujúce pravidlo pre dvoch hostiteľov) je na Meraki **nepodporované**, z dôvodu v možnosti 3. Zobrazuje sa sivé s týmto dôvodom.

## Nastavenie

1. **API kľúč.** V Dashboarde vytvorte API kľúč pre **vyhradený administrátorský účet** (Organization → Settings → Dashboard API access, potom vlastný profil používateľa → API access). Rola je *Network admin* (čítanie a zápis) na tej jednej sieti, ktorú DENIS spravuje. *Read-only* stačí na testovanie a čítanie, ale blokovať nevie. Nepoužívajte administrátora organizácie. Kľúč nedávajte nikam okrem DENIS: posiela sa v hlavičke `X-Cisco-Meraki-API-Key` pri každom volaní a ukladá sa len do šifrovaného úložiska tajomstiev (`nac.meraki.api_key`).
2. **Organizácia a sieť.** Poznačte si **id organizácie** a **id siete** (obe sú v URL Dashboardu; id siete vyzerá ako `L_646829496481099333`). DENIS kontroluje, že sieť patrí organizácii (`GET /networks/{id}` vracia `organizationId`), a nové akcie odmietne, ak nie, a akcia s portom potrebuje sieť, ktorá má switche.
3. **Karanténna skupinová politika (voliteľná).** V Dashboarde vytvorte skupinovú politiku (Network-wide → Group policies) a nastavte, čo smie klient v karanténe: DHCP, DNS, nápravný server, nič iné. DENIS ju nikdy nevytvára ani neupravuje. Jej **meno alebo id** zadajte do *Quarantine group policy*. Ak ho necháte prázdne, karanténa je pre túto sieť vypnutá.
4. *Sieť → Sieťové prvky* → **Cisco Meraki** → **Pridať…**: adresa Dashboard API (`https://api.meraki.com`; regionálny shard ako `api.meraki.cn` alebo `api.gov-meraki.com` len vtedy, keď tam žije vaša organizácia), id organizácie, id siete, API kľúč, MAC adresy, ktoré sa nikdy neblokujú (samotný DENIS, brána, vaše prístupové body a switche), a karanténna skupinová politika.
5. **Pri akcii s portom:** cieľom je **sériové číslo** switcha a **id portu**, ako ho ukazuje Dashboard (napríklad `7`). Prijíma sa len switch MS nakonfigurovanej siete.

## Limity rýchlosti

Dashboard API povoľuje asi desať požiadaviek za sekundu na organizáciu a pri prekročení odpovie `429` s `Retry-After` (sekundy). `429` znamená, že požiadavka **nebola spracovaná**, takže DENIS počká udaný čas (najviac 10 sekúnd, najviac trikrát) a pošle ju znova. Keď čakanie vyčerpá, akcia je odmietnutá bez zmeny, nikdy sa nezaznamená ako „neznáme“. Staré cesty čakajú rovnako. Akcia s portom urobí pred zápisom štyri až šesť čítacích volaní; akcia s klientom dve.

## Odblokovanie a uvoľnenie

* **Blokovanie klienta:** predchádzajúca politika sa prečíta **pred** blokovaním a zapíše sa do riadka účtovnej knihy **skôr**, než sa Dashboardu dotkne, takže stratená odpoveď nemôže nechať klienta zablokovaného so zabudnutou starou politikou. Uvoľnenie tú politiku vráti presne (vrátane id skupinovej politiky). Ak klient už nie je zablokovaný (niekto ho zmenil), DENIS ho nechá na pokoji a povie to v krokoch. DENIS odmietne odstrániť blokovanie, o ktorom nemá záznam.
* **Karanténa:** to isté, len kým je klient stále v skupinovej politike DENIS.
* **Port:** len kým je port stále vypnutý.
* Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)).

### Zmeny od 4.5

* Klient v karanténnej skupinovej politike sa navrch neblokuje: najprv uvoľnite karanténu. Uvoľnenie ktorejkoľvek
  by inak klientovi vrátilo stav tej druhej.
* Uvoľnenie, ktorého predchádzajúca skupinová politika bola v Dashboarde zmazaná, dá klientovi politiku Normal a krok to povie.
* Klient, ktorého Dashboard už nepozná (404), nie je čítaním blokovania: hodinová kontrola necháva akciu v platnosti.
* Uvoľnenie nezastaví MAC pridaná na chránený zoznam po blokovaní.
* Blokovanie súkromnej (náhodnej) MAC adresy v pláne hovorí, že zariadenie sa môže vrátiť s inou.

## Osirelé objekty a prečo sa politika klienta nedá vypísať

Politika klienta nemá meno a nemôže niesť značku, takže DENIS z Dashboardu samotného nedokáže nájsť klienta, ktorého nechal zablokovaného. Záznamom je účtovná kniha: cieľ riadka a údaje na vrátenie držia MAC, predchádzajúcu politiku a predchádzajúcu skupinovú politiku a klient, ktorého DENIS zablokoval, zostáva viditeľný v *Aktívne reakcie*, kým sa neuvoľní alebo nevyprší. Jediný objekt Meraki s menom je skupinová politika a DENIS žiadnu nevytvára. Kontrola osirelých preto vypisuje skupinové politiky s menom `denis-<tag>-...` (meno, ktoré tvrdí, že ho vytvorila táto inštalácia) a nikdy žiadnu nemaže: ak sa nepoužíva, odstráňte ju v Dashboarde.

## Čo je overené

Len proti simulovanému Dashboardu v `src/nac_meraki/orch_tests.rs` (a starších testov v `src/nac_meraki.rs`): staré cesty robia tie isté volania a ten istý riadok účtovnej knihy ako kód spred 4.1; blokovanie a uvoľnenie s predchádzajúcou politikou (normálna, na bielom zozname, skupinová politika); odmietnutie neznámeho, už zablokovaného alebo chráneného klienta a IP adresy; karanténa skupinovou politikou podľa mena aj id, obnovenie predchádzajúcej skupinovej politiky, odmietnutie zablokovaného klienta, klienta, ktorý tam už je, a chýbajúcej skupinovej politiky; uvoľnenie, ktoré necháva na pokoji klienta, ktorého zmenil niekto iný; stratené odpovede, odmietnuté zápisy a chyby servera; sieť v nesprávnej organizácii; vypnutie portu (prečítaný späť, uvoľnený, ponechaný na pokoji, keď ho niekto zapol), každé tvrdé odmietnutie (uplink, trunk, LLDP, CDP, agregácia liniek, už vypnutý, nie switch, switch inej siete, neznámy port, zlé id portu, nečitateľné stavy); port, ktorý sa zmení medzi plánom a použitím; čakania `429` a nekonečné `429`; laboratórne odmietnutia, ktoré neposielajú žiadne požiadavky. **Žiadny zápis nebol overený na žiadnej skutočnej organizácii Meraki.**

**Overené len na čítanie proti skutočnému Dashboardu** (pieskovisko Cisco DevNet Meraki, 2. decembra 2026, DENIS 4.6.2; MX100,
MS350-48LP, MR52 a MV12W, žiadni klienti):

* API kľúč v `X-Cisco-Meraki-API-Key` sa prijíma a *Testovať pripojenie* odpovedá.
* `GET /networks/{id}/clients/{mac}/policy` odpovie `404` pre klienta, ktorého sieť nepozná. DENIS povie, že o klientovi nemá
  záznam.
* `GET /networks/{id}` vracia `organizationId` ako reťazec. Sieť inej organizácie je odmietnutá a neznáme id siete
  odpovie `404` a je odmietnuté.
* `GET /networks/{id}/groupPolicies` sa dá čítať. Meno skupinovej politiky, ktoré neexistuje, je odmietnuté.
* Čítanie klientov: `GET /organizations/{id}/devices?networkIds[]=...` (tvar poľa funguje) vypísalo štyri zariadenia
  a `GET /networks/{id}/clients` dal prázdny zoznam.
* Vypnutie portu je pre trunk porty switcha odmietnuté.

Tam nespustené: každý zápis (blokovanie, karanténa, port, uvoľnenie, predĺženie, vypršanie), čakania `429` a oneskorenie, kým
zmena začne platiť. To zostáva, ako je opísané vyššie, skontrolované len proti simulovanému Dashboardu.

Ten beh tiež ukázal, že Dashboard odpovedá `404` pre neznámeho klienta aj pre neznámu sieť. *Testovať pripojenie*
preto s nesprávnym id siete prešlo. Ďalšie vydanie číta aj sieť, keď čítanie klienta
odpovie `404`, takže nesprávne id siete alebo organizácie test zlyhá.

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `GET /networks/{id}` vracia `productTypes`; `GET /networks/{id}/groupPolicies` vypisuje `groupPolicyId` a `name` (to, že sa vracia `organizationId` a že sa zoznam dá čítať, je overené vyššie).
* `GET /devices/{serial}` vracia `networkId` a `model` (`MS...` pre switch).
* `GET` a `PUT /devices/{serial}/switch/ports/{portId}` čítajú a menia `enabled` a `type` (`access` alebo `trunk`) a `PUT` odpovie portom, aký je teraz. `PUT`, ktorý odpovie bez portu, DENIS berie ako neznámy, nie ako hotový.
* `GET /devices/{serial}/clients?timespan=86400` vypíše klientov, ktorých switch videl za posledný deň, každého s jeho `mac` a `switchport`. DENIS to číta pred akciou s portom, aby vedel, ktoré zariadenia sú za portom ([zariadenia Nezasahovať](../enforcement.md#zariadenia-nezasahovať)). Keď Dashboard pre switch taký zoznam nemá alebo na porte nemenuje žiadneho klienta, plán má upozornenie na zaškrtnutie.
* `GET /devices/{serial}/switch/ports/statuses` hlási pre každý port `isUplink`, `lldp` a `cdp`. Port bez `isUplink` je neznámy a odmietnutý.
* `GET /networks/{id}/switch/linkAggregations` vypisuje `serial` a `portId` členov každej agregácie.
* Či politika klienta `Blocked` ukončí už otvorené spojenie, závisí od produktového radu: prístupový bod zablokovaného klienta odstráni zo SSID, switch alebo appliance uplatní politiku prevádzky, ktorá zastaví novú prevádzku, ale nie je zdokumentovaná ako rušiaca otvorenú reláciu.
* Limit asi desiatich požiadaviek za sekundu a hlavička `Retry-After` v sekundách.

## Obmedzenia

* Jedna sieť na inštanciu konektora.
* Klient sa pomenúva **MAC adresou**. Cieľ len s IP adresou je odmietnutý. Prevádzka vnútri vlastnej podsiete klienta neprechádza cez MX a politika tam vynucovaná ju neovplyvňuje.
* Prístupové body MR sa blokujú politikou klienta; ich porty nie sú porty.
* Porty switchov len na switchoch MS nakonfigurovanej siete. Id portu pri stacku alebo modulárnom switchi sa prijíma, ako ho ukazuje Dashboard.

## Prihlasovacie údaje

Jeden API kľúč Dashboardu (`nac.meraki.api_key`), posielaný v hlavičke `X-Cisco-Meraki-API-Key` pri každom volaní: nie je žiadna relácia a medzi volaniami sa nič neuchováva. Nikdy sa nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia.

## Viditeľnosť klientov (len čítanie, 4.3, experimentálne)

So zaškrtnutým **Čítať klientov, ktorých vidí táto sieť (len čítanie, experimentálne)** (pre nový konektor Meraki predvolene zapnuté) DENIS vypisuje klientov
jedinej siete konektora a ukazuje ich na *Sieť → Mapa* (klienta Wi-Fi pod jeho prístupovým bodom s jeho SSID
a VLAN, drôtového klienta na jeho switchi MS a porte, keď ho žiadny switch, ktorý DENIS číta, neumiestňuje), v paneli zariadenia na mape a ako
*N videných klientov · Experimentálny* v riadku Zariadenia. **Nikdy nezapisuje**: každá požiadavka je `GET`, v Dashboarde sa nič
neblokuje ani nemení a nič z toho, čo prečíta, nerozhoduje o reakcii ani ju neuvoľňuje.

* **Čo sa číta**, každých 5 minút (Dashboard aktualizuje zoznam klientov najviac každých päť minút), len vedúcim
  uzlom: `GET /api/v1/organizations/{organizationId}/devices?networkIds[]={networkId}` (mená a typy produktov
  prístupových bodov, switchov a appliance) a `GET /api/v1/networks/{networkId}/clients?perPage=1000&timespan=86400`
  (MAC, IP, popis, prvé a posledné videnie, VLAN, SSID, port switcha, zariadenie, na ktorom bol videný, drôtový alebo bezdrôtový,
  online alebo offline). Oba zoznamy sa stránkujú podľa hlavičky `Link` (`rel=next`); odkaz na iného hostiteľa sa nikdy nesleduje.
  `GET /devices/{serial}/clients` netreba a nepoužíva sa; `GET /networks/{id}/devices` Cisco označilo ako zastarané a
  nepoužíva sa.
* **Kde je prístupový bod zapojený (4.4):** pre každý prístupový bod (najviac 30 na čítanie, po jednej požiadavke)
  `GET /api/v1/devices/{serial}/lldpCdp` dá suseda LLDP alebo CDP na jeho drôtovom porte. Keď je tým susedom presne
  jedno iné zariadenie siete (najprv podľa adresy na správu, potom podľa mena), prístupový bod sa na mape nakreslí pod ním,
  s portom suseda. Neznámy sused alebo nejednoznačné meno nenakreslí nič.
  Pre každý switch (najviac 20 na čítanie, po prístupových bodoch) sa číta `GET /api/v1/devices/{serial}/switch/ports/statuses`
  a použije sa len port s `isUplink` true: rodičom je jeho sused LLDP alebo CDP, keď je to presne jedno iné zariadenie
  siete. Žiadny port označený, dva a viac označených (agregácia, dvojitý uplink) alebo neznámy sused nenakreslí nič;
  DENIS nikdy nevezme downlink za uplink. Zdokumentované: odpoveď má `isUplink`, `lldp` a `cdp` pre port (nemá
  pole s menom `uplink`). Najlepší odhad: že sused označeného portu je vždy vyplnený. Ak sa nejaký switch nedal
  opýtať (limit volaní, časový rozpočet, odmietnutá odpoveď), snímka nesie poznámku, že čítanie bolo čiastočné.
  **Neoverené** na skutočnej organizácii.
* **Oprávnenia:** na čítanie stačí API kľúč administrátora organizácie s prístupom **len na čítanie**.
* **Limity rýchlosti:** Dashboard povoľuje asi desať požiadaviek za sekundu na organizáciu, spoločných so všetkými ostatnými nástrojmi
  organizácie. Čítanie 2 000 klientov sú tri požiadavky, plus jedna na prístupový bod (najviac 30). `429` sa prečká po dobu `Retry-After`, ktorú udá (najviac
  10 s, najviac trikrát na požiadavku); potom čítanie zlyhá a ďalšie čaká dlhšie (až 30 minút).
* **Hranice:** najviac 6 stránok a 5 000 klientov, 1 000 zariadení, 8 MB na odpoveď, 20 s na požiadavku, každý text orezaný na 96
  znakov. Zoznam orezaný hranicou je *čiastočný* a nikdy sa z neho nevyvodzuje, že klient je preč. Po troch vynechaných
  čítaniach Stav povie, že Dashboard sa nedal prečítať; posledný zoznam zostáva zobrazený, označený ako *neaktuálne*.
* **Overené pomocou:** len simulátora (`src/controller_clients/tests.rs`): 2 000 klientov na dvoch stránkach, zariadenia
  inej siete vynechané, čakania `429` a nekonečné `429`, `Link` na iného hostiteľa, chybné odpovede. Skontrolované
  proti aktuálnej referencii API od Cisco (2026-10-28). **Neoverené** na skutočnej organizácii: jednotka `firstSeen` a
  `lastSeen` (čítané ako unixové sekundy, z príkladov referencie) a tvar poľa parametra `networkIds[]`.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Skupinová politika karantény (názov alebo ID, voliteľné)**: Skupinová politika, ktorú ste v Dashboarde vytvorili pre karanténu. DENIS na ňu nastaví politiku klienta a vráti starú politiku, a nič iné: čo skupinová politika povoľuje, je vaša vlastná definícia a DENIS nikdy nevytvára ani neupravuje skupinovú politiku. Ak ho necháte prázdne, karanténa je pre túto sieť vypnutá.

## 4.6.2: sieť blokovania, neznámi klienti a politiky, ktoré sa nedajú vrátiť

Zdokumentované z kódu; na Dashboarde nevyskúšané.

* Uvoľnenie a jeho spätné čítanie sa pozerajú do siete, v ktorej blokovanie vzniklo (zaznamenanej s akciou), nie do siete, ktorú
  konektor uvádza dnes.
* Uvoľnenie klienta, ktorého tam Dashboard nepozná (404: zabudnutý, alebo ho API kľúč nevidí), znamená „nevie určiť“,
  nikdy „uvoľnené“: akcia zostáva otvorená. Skontrolujte politiku klienta a akciu označte ako vyriešenú ručne.
* Zoznam agregácií liniek, ktorý nie je zoznam, odmietne port; zoznam skupinových politík, ktorý sa nedá prečítať, odmietne blokovanie
  klienta, ktorý je v skupinovej politike.
* Blokovanie klienta, ktorého politiku DENIS nevie zapísať späť v pôvodnej podobe (čokoľvek okrem Normal, Whitelisted alebo skupinovej politiky, napríklad
  politika pre každé SSID), je odmietnuté v pláne, takže uvoľnenie nikdy nezlyhá natrvalo.
* Port, ktorý DENIS vypol, sa nájde podľa sériového čísla switcha (4.10.1), takže jeho uvoľnenie funguje aj po tom, čo
  sa konektor nasmeroval na inú sieť alebo sa switch do inej presunul. Nová akcia stále vyžaduje, aby bol switch v
  sieti konektora.

<!-- source-sha256: 0f4918ed6de44a0a6c99b9f7ba9144196b66764a058b1692c9b7a5049a66b4be -->
