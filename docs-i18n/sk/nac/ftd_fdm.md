# Vynucovanie: Cisco Secure Firewall Device Manager (FDM)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/ftd_fdm.md).*

Ovláda jeden firewall Cisco Secure Firewall Threat Defense (FTD), ktorý sa spravuje lokálne jeho Device Managerom.

Stav: **Zablokovanie zariadenia cez sieťovú skupinu je overené v pieskovisku Cisco DevNet na virtuálnom FTD 7.0.1-84, 29. októbra 2026. Všetko ostatné na tomto konektore je Experimentálne.** „Overené“ tu znamená presne to, čo sa spustilo (nižšie); bolo to virtuálne zariadenie, nie fyzický FTD, a DENIS ho nenazýva skutočným vybavením. Overené: zablokovanie zariadenia cez sieťovú skupinu (`network_group`), vrátane nasadenia, uvoľnenia a *Testovať pripojenie*. Stále Experimentálne, skontrolované len proti simulovanému FDM vo vlastných testoch DENIS: karanténna skupina (`quarantine_group`) a blokovanie toku zakazujúcim pravidlom (`deny_rule`). Ukončenie relácií nie je cez REST API FDM možné. Čo bolo a nebolo overené, je uvedené nižšie v časti *Overené a neoverené*.

Táto stránka je pre FTD, ktorý spravujete **lokálne cez FDM** (správca priamo na zariadení). FTD spravovaný cez Firewall Management Center (FMC) je iný konektor.

Laboratórne použitie: zablokovanie zariadenia cez sieťovú skupinu nepotrebuje žiadny laboratórny prepínač. Karanténna skupina a blokovanie toku (zakazujúce pravidlo) sú povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* aj *Povoliť experimentálne akcie (laboratórne použitie)* v *Nastavenia → Politika reakcie*, a nesú označenie Experimentálny. Tento konektor je nový vo verzii 4.1 a nemá staršie tlačidlo blokovania. Všetko prechádza dialógom Reagovať: plán, ktorý si prečítate, potvrdenie, časový limit (predvolene jedna hodina) a uvoľnenie, ktoré DENIS urobí aj sám, keď čas uplynie.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre DNS a adresárové servery, pre všetko v *protected networks* konektora a v *Tieto IP adresy nikdy neblokovať*, pre adresu, cez ktorú sa dostávate ku konzole, pre adresu v Základnej URL konektora a pre každú adresu samotného FTD (jeho rozhrania a standby adresu dvojice s vysokou dostupnosťou, ktoré DENIS zakaždým číta z FDM).

## Čo DENIS dokáže na FTD

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (sieťová skupina) | Jeden sieťový objekt `denis-<tag>-<id>` (`HOST`, jeho popis začína značkou `DENIS managed; owner <tag>; action <id>; ...`), pridaný do sieťovej skupiny, ktorú ste vytvorili na blokovanie, potom nasadenie. | Nevytvára prístupové pravidlo, vďaka ktorému by skupina niečo blokovala: to robí **vaše vlastné prístupové pravidlo**, ktoré na skupinu odkazuje. Neukončuje otvorené spojenia. |
| **Karanténa** (sieťová skupina) | Ten istý sieťový objekt pridaný do druhej sieťovej skupiny, ktorú ste vytvorili na karanténu, potom nasadenie. | Nevytvára **vôbec žiadne prístupové pravidlo** a nikdy povoľujúce. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné prístupové pravidlá. |
| **Zablokovať tok** (zakazujúce pravidlo) | Dva sieťové objekty (`denis-<tag>-<id>-src` a `-dst`), objekt portu `denis-<tag>-<id>-svc` pre protokol a port a jedno prístupové pravidlo `denis-<tag>-<id>` s akciou DENY, umiestnené navrchu prístupovej politiky, potom nasadenie. Pri oboch smeroch druhé pravidlo `denis-<tag>-<id>-r`. | Nikdy nezapisuje povoľujúce ani trust pravidlo, sieť ani `any`, ani pravidlo pre vlastné adresy FTD. ICMP je odmietnuté (FDM ho porovnáva cez protokolové objekty, ktoré DENIS nevytvára). Len so zaškrtnutým *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle*. |
| Ukončiť relácie | **Nie je možné cez REST API FDM.** | DENIS na to nespúšťa príkazový riadok. |
| Vypnúť port | Na firewalle nie je možné. | |

Každý objekt, ktorý DENIS vytvorí, nesie značku vo svojom popise, takže odstránenie je presné: DENIS odstraňuje len to, čo nesie jeho vlastnú značku, podľa mena, a objektu s tagom inej inštalácie sa nikdy nedotkne. Prístupové pravidlo v FDM nemá popis, takže pravidlo toku sa rozpoznáva podľa mena `denis-<tag>-...` spolu s tým, že odkazuje len na vlastné objekty DENIS. Pravidlo, ktoré niekto premenoval, stále patrí DENIS, keď odkazuje presne na dva vlastné objekty adries akcie (4.10.1); uvoľnenie ho odstráni pod novým menom. Text, ktorý ste napísali (dôvod), sa na FTD nikdy nezapisuje: značka obsahuje len vlastný tag DENIS, číslo akcie, vaše prihlasovacie meno a plánovaný čas konca.

## Nasadenie je súčasťou akcie

FDM drží každú zmenu ako **čakajúcu zmenu**, kým neprebehne nasadenie, a nasadenie zverejní **každú** čakajúcu zmenu každého administrátora. Trvá od približne minúty po niekoľko minút. Takže:

* **Zmena neplatí, kým sa nasadenie nedokončí.** DENIS spustí úlohu nasadenia, počká na ňu (najviac asi desať minút) a zaznamená číslo úlohy a čas ako krok. Kým výsledok neprečíta späť, akcia je **nepotvrdená**. Len spätné čítanie, ktoré ukáže zmenu nasadenú, ju robí *v platnosti*.
* **DENIS odmietne urobiť zmenu, kým iný administrátor má čakajúce zmeny.** Pred akýmkoľvek zápisom prečíta zoznam čakajúcich zmien; ak ukazuje zmenu, ktorú urobil niekto iný, alebo zmenu, pri ktorej sa nedá preukázať, že je od DENIS, plán to povie a nič sa nezapíše, pretože nasadenie od DENIS by ju zverejnilo. Zoznam číta znova tesne pred nasadením. FTD 7.0.1 pri čakajúcej zmene neukazuje autora, preto tam DENIS prijíma presne tie entity, ktoré zapísala jeho vlastná akcia (jeho objekt `denis-<tag>-<id>` podľa id a blokovaciu alebo karanténnu skupinu, kým verzia skupiny je stále tá, ktorú jej dala posledná vlastná zmena DENIS), a čokoľvek iné odmietne. Keď DENIS stiahne zmenu, ktorá nikdy nebola nasadená, FDM si ponecháva čakajúcu aktualizáciu skupiny, ktorej obsah sa rovná nasadenému: DENIS ju podľa tej verzie rozpozná ako vlastnú a jeho ďalšie nasadenie ju zverejní. Keď vaša verzia FDM uvádza autora čakajúcej zmeny, DENIS použije autora. Požiadajte tú osobu, aby ju najprv nasadila alebo zahodila. Uvoľnenie, ktoré musí nasadzovať, sa zadrží rovnako: akcia zostáva aktívna, DENIS vám to povie a skúsi neskôr znova. Ak vaša verzia FDM nedokáže DENIS dať ten zoznam, DENIS tiež odmietne, pokiaľ nezaškrtnete *Nasadiť bez kontroly čakajúcich zmien iných správcov* (predvolene vypnuté; prečítajte si jeho varovanie).
* **Neúspešné nasadenie nezverejní nič.** DENIS stiahne svoje čakajúce objekty a pravidlá, znova nenasadzuje a akcia zlyhá.
* **Nasadenie, ktoré ešte beží, keď DENIS prestane čakať, alebo ktorého odpoveď sa stratí,** necháva akciu *nepotvrdenú*. Uvoľnenie (alebo ďalší automatický pokus) potom nasadí odstránenie.
* **Tokeny.** DENIS sa prihlasuje heslom používateľa (`POST /fdm/token`) a drží bearer token v pamäti pre každé volanie na tento FTD (plán, zmenu, spätné čítania a uvoľnenie), obnovuje ho refresh tokenom pred vypršaním a vždy, keď FDM odpovie 401, takže dlhé nasadenie nezlyhá na vypršanom tokene. FDM zruší skorší token používateľa, keď sa ten istý používateľ prihlási znova: keď FDM povie, že token bol zrušený, DENIS sa prihlási ešte raz a požiadavku raz zopakuje. Osoba (alebo druhý konektor), ktorá sa prihlási používateľom DENIS, ukončí reláciu DENIS a naopak, preto dajte DENIS vlastného používateľa. *Testovať pripojenie* uloženého konektora používa reláciu tohto konektora (4.6.0) a heslom sa prihlasuje len vtedy, keď tá relácia nemá platný token, takže test neukončí reláciu bežiacej akcie.
* Nasadenie môže krátko prerušiť kontrolu prevádzky na FTD, podľa toho, čo ďalšie sa zmenilo (plán to hovorí).
* Zmena, ktorá **nikdy nebola nasadená** (nasadenie zlyhalo alebo sa nespustilo), sa stiahne z čakajúcich zmien bez nasadenia. Zmena, ktorá nasadená bola alebo mohla byť, sa odstráni a nasadí.

## Nastavenie na FTD

Skôr než sa na ne spoľahnete, overte ich v dokumentácii Cisco pre svoju verziu softvéru.

1. **Používateľ pre DENIS.** V FDM v *System Settings → Management Access → AAA* (alebo *Device → System Settings → Local users*) vytvorte lokálneho používateľa s rolou, ktorá smie meniť objekty a politiky a nasadzovať (**Administrator**; či smie nasadzovať rola čítanie a zápis, je **[verify]**). **Dajte DENIS vlastného používateľa**, ktorého nepoužíva nikto iný: nové prihlásenie toho istého používateľa zruší token skoršej relácie v FDM, takže osoba a DENIS na jednom účte sa navzájom stále odhlasujú, a na verziách, ktoré uvádzajú autora čakajúcej zmeny, by osoba na účte DENIS vyzerala ako DENIS. Tri nesprávne heslá za sebou spôsobia, že FDM na niekoľko minút odmieta prihlásenia, takže heslo skontrolujte, skôr než ho uložíte.
2. **REST API.** REST API FDM obsluhuje webové rozhranie FDM na jeho porte HTTPS (predvolene 443). Povoľte adresu DENIS v *System Settings → Management Access → Management Interface* / prístupových zoznamoch dátových rozhraní pre HTTPS.
3. **Blokovacia skupina a vaše vlastné pravidlo.** Vytvorte sieťovú skupinu (napríklad `DENIS-BLOCK`) aspoň s jedným členom (FDM neudrží prázdnu skupinu; DENIS odmietne pridávať do prázdnej, takže do nej dajte zástupný objekt, napríklad `192.0.2.255`) a **vaše vlastné** prístupové pravidlo, ktoré skupinu zakazuje, vysoko v prístupovej politike.
4. **Karanténa (voliteľná).** Druhá sieťová skupina (so zástupným členom) a **vaše vlastné prístupové pravidlá**, ktoré ju používajú: povoľte, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zakážte. DENIS tieto pravidlá nikdy nevytvára, nekontroluje ani neupravuje.
5. **Blokovanie tokov (voliteľné).** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS na tomto FTD zapisuje prístupové pravidlá. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne pravidlo toku nevytvorí. Jeho zapnutie vyžaduje znova vaše heslo, ako zapnutie vynucovania. Prefilter pravidlo fastpath alebo trust pravidlo vyššie môže prevádzku stále prepustiť skôr, než sa pozrie na prístupovú politiku, a DENIS prefilter politiku nevidí.
6. **V DENIS** (*Sieť → Sieťové prvky → Pridať konektor → Cisco FTD (FDM)*): **Základná URL** (`https://<FTD address>`, pridajte `:port`, ak ste ho zmenili), **Používateľské meno** a **Heslo** (uložené zapečatené ako `nac.ftd_fdm.password`), **názov sieťovej skupiny pre blokovanie**, voliteľná karanténna skupina a názov prístupovej politiky (prázdne = jediná prístupová politika zariadenia) a nastavenia TLS nižšie.

## TLS

* **Pripnutý certifikát (odporúčané).** Nechajte *Overovať TLS certifikát* zaškrtnuté a vložte certifikát FTD (PEM) do *Pripnutý certifikát zariadenia*. Samopodpísanému certifikátu sa dôveruje, len ak je to ten pripnutý.
* **Vypnuté overovanie.** V laboratóriu odškrtnite *Overovať TLS certifikát*. Spojenie je šifrované, ale neoverené.

Zmena Základnej URL, nastavení TLS alebo pripnutého certifikátu pri zachovanom uloženom hesle potrebuje vaše heslo do DENIS (rovnaké pravidlo ako pre každý konektor).

## Čo DENIS zaznamenáva

Riadok účtovnej knihy sa zapíše skôr, než sa čokoľvek zmení (`unconfirmed`), auditný záznam skôr, než sa konektora dotkne, a každá požiadavka, ktorá niečo mení, je krok (objekt vytvorený, pridaný do skupiny, pravidlo vytvorené, nasadenie s číslom úlohy a časom). Uvoľnenie alebo automatický koniec odstraňuje podľa mena a značky a nasadzuje; ak FDM odmietne alebo v ceste stojí čakajúca zmena niekoho iného, akcia zostáva aktívna a DENIS to skúša znova s rastúcimi prestávkami a povie vám to.

Objekty, objekty portov a pravidlá, ktoré nesú značku vašej inštalácie DENIS (alebo meno a objekty), ale nepatria žiadnej aktívnej akcii (napríklad po obnovení databázy), sú uvedené ako osirelé s tlačidlom na ich odstránenie. Odstránenie nasadzuje, takže ho zadržiava tá istá kontrola čakajúcich zmien iných administrátorov. Objekty s tagom inej inštalácie a čokoľvek bez značky sa nikdy neuvádzajú ako objekty DENIS a nikdy sa neodstraňujú.

## Odstránenie všetkého ručne

V FDM v *Objects → Networks* (filtrujte podľa `denis-`) najprv odstráňte člena zo svojej skupiny, potom zmažte objekty; zmažte pravidlá s menom `denis-...` v *Policies → Access Control*; zmažte objekty portov s menom `denis-...` v *Objects → Ports*; potom nasaďte.

## Overené a neoverené

* **Overené v pieskovisku Cisco DevNet na virtuálnom FTD 7.0.1-84, 29. októbra 2026: zablokovanie zariadenia cez sieťovú skupinu, celý cyklus.** S opravami 4.3.1: *Testovať pripojenie* (prihlásenie, prístupová politika, skupina s členom, žiadne čakajúce zmeny iných administrátorov); plán blokovania (žiadne odmietnutie); použitie, ktoré skončilo `enforced` („confirmed by reading the device back“, 66 s: objekt vytvorený, pridaný do skupiny, nasadenie `DEPLOYED`; FDM potom ukazoval objekt v skupine a žiadne čakajúce zmeny); uvoľnenie, ktoré skončilo `restored` (63 s: skupina späť na svoj zástupný objekt, objekt odstránený, žiadne čakajúce zmeny); a upratanie. Toto je jediná overená vec, na virtuálnom zariadení, nie na hardvéri, a len na tejto verzii.
* **Overené proti živému FTD (virtuálnemu), 29. októbra 2026, prvé kolo s vydaným DENIS 4.3.0.** Ten istý virtuálny FTD, test REST API:
  * `POST /fdm/token` s `grant_type` `password` odpovie `access_token`, `refresh_token`, `expires_in` (1800) a `refresh_expires_in` (2400); bearer token sa prijíma pri ostatných volaniach.
  * Zoznamy odpovedajú `{"items": [...], "paging": {...}}` a rešpektujú `limit`.
  * `POST /object/networks` so `subType` `HOST` a sieťová skupina s `objects` zadanými ako `{id, type, version, name}`.
  * `POST /operational/deploy` spustí úlohu a `GET /operational/deploy/{id}` odpovie `QUEUED`, potom `DEPLOYING`, potom `DEPLOYED`, pri malej zmene asi 80 sekúnd.
  * *Testovať pripojenie* v konzole (prihlásenie, prístupová politika, blokovacia skupina, čakajúce zmeny) a plán blokovania.
  * `GET /operational/pendingchanges` existuje a jeho položky na 7.0.1 nenesú **žiadneho autora** (`entityId`, `entityName`, `entityType`, `type`, `links`, `referencesAdded`, `valuesAdded`). DENIS 4.3.0 preto odmietol nasadiť vlastnú zmenu a vrátil ju; DENIS teraz svoje vlastné entity rozpozná, ako je opísané vyššie. Po tom vrátení FDM stále držal čakajúcu aktualizáciu blokovacej skupiny.
  * Nové prihlásenie toho istého používateľa zruší skorší token („Password-granted access-token has been either revoked or obsolete“); tri nesprávne heslá zablokujú prihlásenia na niekoľko minút.
* **Overené proti lokálnemu simulovanému FDM cez TLS, v sade testov** (simulátor odpovedá na čakajúce zmeny bez autora a ruší tokeny ako skutočný): postupnosť požiadaviek, značka, to, že sa nikdy nezapisuje povoľujúce pravidlo a pravidlo toku ide prvé, kontrola polohy a odstránenie pravidla, ktoré nepristálo navrchu, nasadenie (mnoho dopytov, neúspešná úloha, úloha, ktorá nikdy neskončí, „nothing to deploy“), odmietnutie, kým iný administrátor má čakajúce zmeny (s poľom autora aj bez neho, pred zápisom aj medzi zápisom a nasadením, a keď sa zoznam nedá prečítať), zvyšná aktualizácia skupiny po stiahnutí, stiahnutie nenasadenej zmeny bez nasadenia, uvoľnenie zadržané čakajúcou zmenou iného administrátora a dokončené, keď zmizne, jedno spoločné prihlásenie na FTD, zrušený token nahradený jedným novým prihlásením, obnova tokenu pred vypršaním a po 401, stránkovanie za 100 objektov pri zariadení, ktoré ignoruje filter, stratené odpovede, výpis a odstránenie osirelých a to, že odmietnutia neposielajú nič.
* **Zatiaľ neoverené na skutočnom FTD (virtuálnom ani fyzickom).** Karanténa cez sieťovú skupinu, pravidlá toku (prístupové pravidlá), odstraňovanie osirelých, iné verzie FDM, vysoká dostupnosť a tieto fakty o výrobcovi (v kóde označené **[verify]**):
  * Prihlásenie cez `refresh_token` na skutočnom zariadení a `offset` a `filter=name:<name>` pri zoznamoch (DENIS aj sám porovnáva mená a sleduje `paging.next`).
  * `PUT /object/networkgroups/{id}` s celým objektom a `version` skupiny vráti skupinu s novou `version`, `DELETE` a `POST /object/tcpports` a `/object/udpports` s `port` ako číslom alebo `from-to`.
  * `POST /policy/accesspolicies/{id}/accessrules?at=0` dá pravidlo ako prvé a zoznam pravidiel sa vracia v poradí vyhodnocovania.
  * Neúspešné nasadenie odpovie `FAILED`; nasadenie bez čakajúcich zmien odpovie chybou, ktorá to hovorí.
  * Čakajúce zmeny na verziách FDM iných než 7.0.1 (či uvádzajú autora; názvy polí, ktoré DENIS číta, sú `userName`, `username`, `user`, `modifiedBy`, `lastModifiedBy` a `createdBy`).
  * `GET /devices/default/interfaces` ukazuje adresu každého rozhrania a standby adresu dvojice s vysokou dostupnosťou (DENIS číta každú IPv4 adresu v odpovedi okrem masiek; adresa, ktorú rozhranie získa cez DHCP, nie je v konfigurácii a nevidí sa) a `GET /devices/default/subinterfaces` nemusí existovať.
  * Prístupové pravidlá porovnávajú skutočné (nepreložené) adresy.
  * FTD v dvojici s vysokou dostupnosťou môže potrebovať nasadenie na oboch jednotkách; DENIS komunikuje len s jednotkou, na ktorú je nasmerovaný.
  * Či FDM má volanie REST, ktoré ukončí otvorené spojenia: DENIS žiadne nenašiel, takže schopnosť je nepodporovaná, nikdy nie predstieraná.

## Obmedzenia

* Len IPv4.
* Zmena platí až po nasadení, o niekoľko minút, a uvoľnenie tiež. Dialóg Reagovať, plán aj uvoľnenie to hovoria (4.11.0). Časový limit akcie začína, keď sa nasadenie dokončí, takže krátky limit je stále skutočný, ale zvoľte aspoň niekoľko minút.
* Zablokovanie zariadenia a karanténa nerobia nič, kým na skupinu neodkazuje **vaše vlastné** prístupové pravidlo.
* Pravidlo toku zastaví nové spojenia; otvorené spojenia zostávajú otvorené. Nezastaví prevádzku vnútri jednej podsiete.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Názov sieťovej skupiny pre blokovanie**: Sieťová skupina, ktorú ste vytvorili na blokovanie. DENIS do nej pridá sieťový objekt zariadenia a znova ho vyberie, a nič iné: či skupina niečo blokuje, rozhoduje vaše vlastné prístupové pravidlo, ktoré na ňu odkazuje. Zmena platí až po nasadení, ktoré trvá niekoľko minút.
- **Názov sieťovej skupiny karantény (voliteľné)**: Sieťová skupina, ktorú ste vytvorili pre karanténu. DENIS do nej presunie zariadenie a späť, a nič iné: o tom, kam skupina dosiahne, rozhodujú vaše vlastné prístupové pravidlá na FTD. DENIS nikdy nevytvára povoľujúce pravidlo. Ak ho necháte prázdne, karanténa je pre tento FTD vypnutá.
- **Názov prístupovej politiky (voliteľné)**: Prístupová politika, na ktorej vrch DENIS dáva zakazujúce pravidlá, keď blokujete jeden tok. Nechajte prázdne a použije sa jediná prístupová politika zariadenia.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže pre každé blokovanie toku vytvoriť jedno zakazujúce pravidlo navrchu prístupovej politiky, s menom denis-... , a po skončení akcie ho znova zmazať. Povoľujúce pravidlo nikdy nevytvára a nikdy nepoužíva inú adresu než dvoch hostiteľov toku. Nesprávne zakazujúce pravidlo môže odrezať prevádzku: zapnite to len vtedy, ak to prijímate.
- **Nasadiť bez kontroly čakajúcich zmien iných správcov**: Predvolene vypnuté. Nasadenie zverejní každú čakajúcu zmenu na FTD, vrátane zmien, ktoré iný administrátor nedokončil, preto DENIS odmietne nasadiť, kým vidí zmeny, ktoré nie sú jeho vlastné, alebo keď zoznam nedokáže prečítať. Zaškrtnite to len vtedy, keď vaša verzia FDM nedokáže DENIS ten zoznam dať a prijímate, že nasadenie môže zverejniť čakajúce zmeny iných ľudí.

## 4.5.0: kontroly a uvoľnenia

* **Nastavené, ale ešte nenasadené.** Hodinová kontrola a *Skontrolovať* už nezavrú akciu ako „už nie je na zariadení“,
  keď je objekt alebo pravidlo DENIS na FDM podľa plánu, ale nenasadené: akcia zostáva aktívna a nepotvrdená
  („DENIS's change is on FDM as planned but not deployed to the FTD yet“) a potvrdí sa, keď nasadenie
  prebehne. Aktualizácia skupiny, ktorú DENIS nechal čakajúcu po stiahnutí inej akcie, sa za toto blokovanie nepovažuje.
  Odstránenie, ktoré čaká na svoje nasadenie, nech ho urobil ktokoľvek, tiež neznamená „preč“ (4.10.1).
* **Pravidlo, ktoré niekto presunul.** Pravidlo toku, ktoré tam stále je, ale už nie prvé alebo už nie také, ako ho DENIS nastavil, necháva
  akciu aktívnu s upozornením; uvoľnenie ho odstráni. Akciu zavrie len pravidlo, ktoré je preč.
* **Zastavenie počas čakania na nasadenie.** DENIS pred čakaním zaznamená „deploy started“ s id úlohy. Po
  aktualizácii alebo reštarte v tom okne uvoľnenie nasadí svoje odstránenie (pred 4.5.0 mohlo nasadenie preskočiť).
  Úloha, ktorá skončila FAILED, sa stále stiahne bez nasadenia, ako predtým.
* Za „pravidlá DENIS nad jeho pravidlom“ sa počítajú len vlastné **zakazujúce** pravidlá DENIS (pravidlo s menom ako od DENIS, ktoré
  povoľuje, sa nepočíta).

## 4.6.2: premenované skupiny, upravené objekty a dôkaz nasadenia

Zdokumentované z kódu; na FTD nevyskúšané.

* Blokovacia skupina, ktorá sa nenájde pod svojím menom, kým objekt DENIS stále je, znamená pre kontrolu aj uvoľnenie „nevie určiť“
  (nič sa neodstráni). Objekt DENIS v skupine s inou adresou alebo upraveným popisom je odchýlka, nie „preč“;
  uvoľnenie ho zo skupiny vyberie, objekt nechá a potvrdí sa bez čakania, kým objekt zmizne.
* Uvoľnenie potvrdzuje jeho vlastné nasadenie (alebo zoznam čakajúcich zmien, ktorý neobsahuje nič od DENIS), nikdy nasadenie
  blokovania.
* Keď vlastné kroky DENIS nezaznamenávajú žiadne nasadenie blokovania, ale zoznam čakajúcich zmien obsahuje odstránenie objektu DENIS (zverejnilo ho nasadenie
  niekoho iného), uvoľnenie alebo vrátenie neúspešného blokovania odstránenie nasadí, po kontrole zmien iných
  ľudí. Takéto uvoľnenie je potvrdené len vtedy, keď nič z akcie nečaká; zoznam, ktorý sa nedá prečítať, znamená
  „nevie určiť“.

* Zakazujúce pravidlo blokovania toku premenované na zariadení (stále pomenúva vlastné objekty akcie) je odchýlka, nikdy „preč“;
  uvoľnenie ho odstráni. Objekt toku, ktorého popis bol upravený, uvoľnenie nechá a už nezadržiava
  jeho spätné čítanie.
* **Objekt, ktorý niečo vaše ešte používa, sa nechá (4.10.1).** Keď vaše vlastné prístupové pravidlo (napríklad kópia zakazujúceho
  pravidla DENIS) používa objekt akcie alebo ho FDM odmietne zmazať, uvoľnenie odstráni vlastné pravidlo alebo člena skupiny od
  DENIS, nasadí to a skončí. Objekt zostane a je uvedený ako osirelý. Vaša kópia zakazujúceho pravidla blokuje tok ďalej, kým ju
  neodstránite. Vyskúšané len proti napodobenému FDM z testovacej sady; že skutočný FDM odmietne zmazať používaný objekt, je najlepší odhad.
* **Premenovaný sieťový objekt sa nájde podľa značky DENIS.** Keď sa objekt, ktorý vytvoril DENIS, na zariadení
  premenoval, kontrola ukáže odchýlku a uvoľnenie ho zo skupiny vyberie pod menom, ktoré má teraz.
* **Odstránenie, ktoré nie je nasadené, nie je „preč“.** Kým odstránenie blokovania čaká na nasadenie alebo DENIS
  nevie prečítať čakajúce zmeny, kontrola odpovedá „nevie určiť“: firewall môže blokovanie stále vynucovať.

<!-- source-sha256: 4e641c46de1c435c2a52f8ed8c6eb420235c8b9f6b0f1033dd381d345a64e041 -->
