# Vynucovanie: Check Point Management API

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/checkpoint.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa zverejnenej referencie Management API spoločnosti Check Point a skontrolované proti simulovanému Management Serveru vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému Security Management Serveru. Správanie výrobcu, ktoré je stále neoverené, je uvedené nižšie v časti *Overené a neoverené*.

Laboratórne použitie: staré blokovanie (*Zablokovať zariadenie*, skupina adries) je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Karanténa a blokovanie tokov sú nové vo verzii 4.1 a potrebujú tento prepínač a tiež *Povoliť experimentálne akcie (laboratórne použitie)*. Blokovanie toku potrebuje aj zaškrtnuté *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* na tomto konektore. Testovanie, čítanie a uvoľnenie fungujú vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre DNS a adresárové servery, pre všetko v *Tieto IP adresy nikdy neblokovať* a pre adresu, cez ktorú sa dostávate ku konzole. Uvoľnenie sa z týchto dôvodov nikdy neodmietne.

## Čo DENIS dokáže na Check Point

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (skupina) | Jeden objekt hostiteľa (na novej ceste `denis-<tag>-<id>`, na starých cestách `denis-block-<ip>`) pridaný do skupiny, ktorú ste vytvorili na blokovanie, potom publish a inštalácia balíka politík. | Nevytvára pravidlo, vďaka ktorému by skupina niečo blokovala: to robí **vaše vlastné zakazujúce pravidlo**, ktoré na skupinu odkazuje. Neukončuje otvorené spojenia. |
| **Karanténa** (skupina) | Ten istý objekt hostiteľa, pridaný do druhej skupiny, ktorú ste vytvorili na karanténu, potom publish a inštalácia. | Nevytvára **vôbec žiadne pravidlo** a nikdy povoľujúce. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné pravidlá. |
| **Zablokovať tok** (zakazujúce pravidlo) | Dva objekty hostiteľa (`denis-<tag>-<id>-src` a `-dst`), objekt služby TCP alebo UDP `denis-<tag>-<id>-svc` pre protokol a port a jedno prístupové pravidlo `denis-<tag>-<id>` s akciou **Drop**, umiestnené navrchu prístupovej vrstvy, potom publish a inštalácia. Pri oboch smeroch druhé pravidlo `denis-<tag>-<id>-r`. | Nikdy nezapisuje Accept ani iné povoľujúce pravidlo, nikdy sieť, zdroj ani cieľ `Any` a nikdy pravidlo pre vlastné adresy brány. ICMP je odmietnuté (DENIS nevytvára objekty služieb ICMP). Len so zaškrtnutým *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle*. |
| Ukončiť relácie | **Cez Management API nie je možné.** | Management API nedokumentuje žiadne volanie, ktoré ukončí otvorené spojenie. Vlastné príkazy SAM na bráne sú iný produktový povrch, ktorý DENIS nepoužíva. |
| Vypnúť port | Na firewalle nie je možné. | |

Každý objekt, ktorý DENIS vytvorí, nesie vo svojom komentári značku (`DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`), takže odstránenie je presné: DENIS odstraňuje len to, čo nesie jeho vlastnú značku, podľa mena, a objektu s tagom inej inštalácie sa nikdy nedotkne. Text, ktorý ste napísali (dôvod), sa na Check Point nikdy nezapisuje.

## Publish a inštalácia sú súčasťou akcie

Úpravy relácie Management sú súkromné pre danú reláciu, kým nie sú **publikované**, a brána vynucuje len to, čo na ňu dostala **inštalácia** politiky. DENIS preto robí a zaznamenáva ako krok, ktorý si môžete prečítať v podrobnostiach akcie, toto:

1. **Prihlási sa** (jedna relácia na akciu).
2. **Najprv číta.** Skupinu (musí existovať a už musí mať člena, preto do nej vložte zástupný) a pri pravidle prístupovú vrstvu. **DENIS odmietne, keď má iný administrátor nepublikované zmeny**: prečíta otvorené relácie a ak niektorá cudzia drží zmeny, plán povie čia a nič sa nezapíše. Ak vaša verzia nevie DENIS takýto zoznam poskytnúť, DENIS tiež odmietne, pokiaľ nezaškrtnete *Nekontrolovať nepublikované zmeny iných administrátorov* (predvolene vypnuté; prečítajte si jeho upozornenie).
3. **Urobí úpravy** v relácii.
4. **Pri pravidle: prečíta bázu pravidiel späť vnútri relácie a skontroluje, že pravidlo je navrchu, skôr než sa čokoľvek publikuje.** Ak nie je, relácia sa zahodí a nič sa nikdy nepublikuje.
5. **Publikuje** a počká na jeho úlohu.
6. **Nainštaluje balík politík na brány**, ktoré ste uviedli, a počká na jeho úlohu. Číslo úlohy sa uchová v kroku, takže neskoršia kontrola sa Check Pointu môže opýtať znova.
7. **Odhlási sa.**

* **Ak čokoľvek zlyhá pred publishom, DENIS reláciu zahodí** (`discard`), takže sa nič rozrobené nepublikuje a žiadny iný administrátor to neuvidí.
* **Ak sa stratí odpoveď na publish,** nič sa nezahadzuje (mohol byť publikovaný): akcia je *nepotvrdená* a DENIS sa pýta znova.
* **Zmena, ktorá je publikovaná, ale nenainštalovaná, sa nevynucuje.** DENIS hovorí *nepotvrdené*, kým spätné čítanie neukáže zmenu a inštalačná úloha neuspela. Neskoršie *Skontrolovať teraz* sa Check Pointu spýta, či inštalačná úloha skončila.
* **Inštalácia posunie na brány všetko, čo je v balíku už publikované**, vrátane publikovaných zmien iných administrátorov, ktoré ešte neboli nainštalované. DENIS to ukazuje v každom pláne (a existujúce upozornenie, že inštalácia zverejní aj akúkoľvek inú čakajúcu zmenu politiky v balíku, zostáva).
* Publish aj inštalácia môžu trvať minúty. Časový limit akcie sa začína, keď sa inštalácia skončila.

Uvoľnenie odstráni člena (a objekt hostiteľa), publikuje a nainštaluje. Uvoľnenie, ktorého skorší pokus publikoval, ale nenainštaloval, už len inštaluje. DENIS inštaluje iba na brány, ktoré menujú nastavenia konektora; keď bolo blokovanie nainštalované aj na bráne, ktorá už menovaná nie je, akcia zostane otvorená a túto bránu pomenuje, kým sa na ňu nenainštaluje politika bez blokovania (4.10.1). Ak Check Point odmietne alebo prekážajú nepublikované zmeny iného administrátora, akcia zostáva aktívna a DENIS to skúša znova s rastúcimi prestávkami a povie vám to.

## Nastavenie na Check Point

Skôr než sa na to spoľahnete, overte si toto v dokumentácii Check Point pre svoju verziu.

1. **Blokovacia skupina a vaše vlastné pravidlo.** Vytvorte **skupinu** určenú pre blokovania DENIS (so zástupným členom, napríklad objektom hostiteľa pre `192.0.2.255`) a **pravidlo Drop**, ktoré na ňu odkazuje, navrchu bázy pravidiel. DENIS toto pravidlo nikdy nevytvára ani neupravuje.
2. **Karanténa (voliteľná).** Druhá skupina (so zástupným členom) a **vaše vlastné pravidlá**, ktoré ju používajú: povoľte, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zahoďte. DENIS tieto pravidlá nikdy nevytvára, nekontroluje ani neupravuje. Prevádzka vnútri vlastnej podsiete zariadenia neprechádza bránou a nie je dotknutá.
3. **Blokovanie tokov (voliteľné).** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS tu zapisuje prístupové pravidlá. Predvolene je vypnuté; jeho zapnutie vyžaduje znova vaše heslo, ako zapnutie vynucovania. Uveďte **prístupovú vrstvu** (predvolene `Network`), do ktorej DENIS dáva svoje pravidlá navrch. Pravidlo vo vyššej vrstve alebo zdedené pravidlo z vyššej politiky môže prevádzku stále prepustiť skôr, než sa na pravidlo DENIS pozrie, a DENIS to nevidí.
4. **Administrátor pre DENIS** (alebo **API kľúč**, R81.20 a novší) s profilom oprávnení, ktorý smie čítať a upravovať objekty a prístupovú vrstvu, publikovať, inštalovať politiku na brány a **čítať relácie iných administrátorov** (kvôli kontrole vyššie; či profil smie čítať relácie, je **[verify]**). Použite samostatný účet a zapnite Management API (*Manage & Settings → Blades → Management API*).
5. **Balík politík a brány.** Uveďte balík politík a objekty brán alebo klastrov, na ktoré inštalácia mieri (aspoň jeden).
6. **V DENIS** (*Sieť → Sieťové prvky → Pridať konektor → Check Point*): **základná URL**, **režim overovania**, **používateľské meno** (režim s heslom), **tajomstvo** (ukladá sa zapečatené ako `nac.checkpoint.password` alebo `nac.checkpoint.api_key`), **doména** (len Multi-Domain), **balík politík**, **brány**, **blokovacia skupina**, voliteľná **karanténna skupina** a **prístupová vrstva** a adresy, ktoré sa nikdy neblokujú. Kým má konektor aktívne akcie, zmena domény je odmietnutá ako zmena základnej URL: ich uvoľnenie by sa pozeralo do druhej domény.

## Čo DENIS zaznamenáva

Riadok účtovnej knihy sa zapíše skôr, než sa čokoľvek zmení (`unconfirmed`), auditný záznam skôr, než sa konektora dotkne, a každá požiadavka, ktorá niečo mení, je krok (vytvorený hostiteľ, pridaný člen, vytvorené pravidlo a skontrolovaná jeho poloha, publish a inštalácia s číslami a časmi úloh, zahodenie). Uvoľnenie alebo automatický koniec odstraňuje podľa mena a značky.

Objekty a pravidlá, ktoré nesú značku vašej inštalácie DENIS, ale nepatria žiadnej aktívnej akcii (napríklad po obnovení databázy), sú uvedené ako osirelé s tlačidlom na ich odstránenie. Odstránenie takého objektu ho vyberie zo skupín, zmaže ho, publikuje a nainštaluje, takže ho zadrží tá istá kontrola nepublikovaných zmien iných administrátorov. Objekty s tagom inej inštalácie a čokoľvek bez značky sa nikdy neuvádzajú ako objekty DENIS a nikdy sa neodstraňujú.

## Staré cesty

Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)).

## Odstránenie všetkého ručne

V SmartConsole najprv odstráňte člena zo svojej skupiny, zmažte objekty hostiteľov a služieb s menom `denis-...` a pravidlá s menom `denis-...` a potom politiku publikujte a nainštalujte.

## Overené a neoverené

* **Overené (proti lokálnemu simulovanému Management Serveru cez TLS, v sade testov):** poradie požiadaviek a to, že je rovnaké pri starých cestách, odmietnutie, kým má iný administrátor nepublikované zmeny (aj keď sa relácie nedajú prečítať a keď je kontrola vypnutá), zahodenie po každom odmietnutí pred publishom, žiadne zahodenie po stratenej odpovedi na publish, to, že sa pravidlo kontroluje navrchu vnútri relácie a pravidlo, ktoré tam nepristálo, sa zahodí a nikdy nepublikuje, že sa vytvárajú len pravidlá Drop, že karanténa posiela len volania na členstvo, inštalácia, ktorá sa nikdy neskončí (nepotvrdené, potom vyriešené opätovným opýtaním na jej úlohu), neúspešná inštalácia, uvoľnenie, ktoré len inštaluje, uvádzanie a odstraňovanie osirelých objektov len podľa značky, cudzí objekt pod menom DENIS ponechaný na pokoji a že odmietnutia neposielajú nič.
* **Neoverené: všetko na skutočnom Security Management Serveri.** Konkrétne správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):
  * `login` odpovie `sid` a `uid` relácie; `X-chkp-sid` sa prijíma pri každom ďalšom volaní; prihlásenie API kľúčom funguje na R81.20 a novších.
  * **`show-sessions` (s `view-published-sessions` false) vypíše otvorené relácie s `user-name`, `uid` a počtom `changes`** a relácia iného administrátora so zmenami je nepublikovaná práca. Zdokumentované: referencia API Check Point (2.0) uvádza pri relácii `changes` („Number of pending changes“). Najlepší odhad: že ho server posiela vždy; DENIS si pýta úplné podrobnosti, aby ho určite dostal tam, kde existuje, a relácia bez neho sa počíta ako „nedá sa prečítať“. Ak vaša verzia odpovedá inak, DENIS odmieta, kým nezaškrtnete voľbu vyššie.
  * `add-host`, `add-service-tcp` a `add-service-udp` prijímajú text `comments` a `set-group` prijíma `members.add` a `members.remove`; `delete-host` je odmietnuté, kým na objekt ešte odkazuje skupina; **prázdna skupina sa prijme** (DENIS ju nikdy nevytvorí: odmietne pridávať do prázdnej skupiny).
  * `add-access-rule` s `position` `top` a `action` `Drop` dá pravidlo na prvé miesto vo vrstve; **`show-access-rulebase` ukazuje vlastné nepublikované úpravy relácie** a vnára pravidlá do záznamov `access-section` (DENIS nimi prechádza). DENIS kontroluje polohu vlastným čítaním bázy pravidiel, takže verzia, ktorá pravidlo umiestni inde, spôsobí zlyhanie akcie namiesto jej publikovania.
  * `publish` a `install-policy` odpovedia `task-id` a `show-task` hlási `succeeded`, `failed`, `partially succeeded` alebo `in progress`. API Check Point nemá volanie, ktoré by čítalo, čo brána práve vynucuje, takže *v platnosti* znamená, že inštalačná úloha uspela a databáza ukazuje zmenu, nie že DENIS videl bránu zahadzovať prevádzku.
  * Či `discard` v každom prípade nič nenechá; či relácia, ktorá sa nikdy neodhlási, stále drží zámky (DENIS sa vždy odhlási).

## Obmedzenia

* Len IPv4.
* Zmena platí až po inštalácii, o niekoľko minút neskôr, a uvoľnenie tiež. Dialóg Reagovať, plán aj uvoľnenie to hovoria (4.11.0). Zvoľte časový limit aspoň niekoľko minút.
* Zablokovanie zariadenia a karanténa nerobia nič, kým na skupinu neodkazuje **vaše vlastné** pravidlo.
* Blokovanie zastaví nové spojenia; otvorené spojenia zostanú otvorené. Prevádzku vnútri jednej podsiete nezastaví.
* Vrstvy nad vrstvou DENIS, zdedené pravidlá a pravidlá v iných balíkoch politík DENIS nevidí.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Názov karanténnej skupiny (voliteľné)**: Skupina, ktorú ste vytvorili pre karanténu. DENIS do nej presunie zariadenie a späť, a nič iné: o tom, kam skupina dosiahne, rozhodujú vaše vlastné pravidlá na Check Point. DENIS nikdy nevytvára povoľujúce pravidlo. Ak ho necháte prázdny, karanténa je pre tento Check Point vypnutá.
- **Prístupová vrstva pre zamietacie pravidlá (predvolene Network)**: Prístupová vrstva vášho balíka politík, kde DENIS dáva zakazujúce pravidlo navrch, keď blokujete jeden tok. Ak ho necháte prázdne, použije sa Network.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže pre každé blokovanie toku vytvoriť jedno pravidlo Drop navrchu prístupovej vrstvy, s menom denis-... a označené DENIS managed, a po skončení akcie ho znova zmazať. Povoľujúce pravidlo nikdy nevytvára a nikdy nepoužíva inú adresu než dvoch hostiteľov toku. Nesprávne zakazujúce pravidlo môže odrezať prevádzku: zapnite to len vtedy, ak to prijímate.
- **Nekontrolovať nepublikované zmeny iných administrátorov**: Predvolene vypnuté. Inštalácia politiky posunie na brány všetko, čo je v balíku už publikované, a DENIS odmietne publikovať a inštalovať, kým má iný administrátor nepublikované zmeny v otvorenej relácii, alebo keď nevie prečítať otvorené relácie. Zaškrtnite to len vtedy, ak vaša verzia nevie DENIS takýto zoznam poskytnúť a prijímate, že DENIS môže konať, kým niekto iný upravuje.

## 4.5.0: kontroly, inštalácie a relácie

* **Publikované, ale nenainštalované.** Akcia, ktorej hostiteľ alebo pravidlo je na Management Serveri podľa plánu, ale ktorej
  inštalácia zlyhala, zostáva aktívna a nepotvrdená („... not installed on the gateways yet“) namiesto zavretia; inštalácia,
  ktorá ešte beží, znamená „nevie určiť“. Pravidlo, ktoré už nie je prvé alebo už nie je podľa plánu, ponecháva akciu aktívnu s
  oznámením.
* **„install started“** sa zaznamená s id úlohy skôr, než DENIS čaká, takže neskoršia kontrola sa po zastavení opýta na úlohu.
* **Odstránenie blokovania, ktoré nikdy nebolo nainštalované,** nepotrebuje vlastnú inštaláciu: žiadne opakované pokusy
  inštalovať len celý balík.
* **Uvoľnenie toku**, ktorého objekt služby alebo hostiteľa sa nedá zmazať (používa ho pravidlo administrátora), pravidlá aj tak odstráni
  a publikuje; objekty sú uvedené ako ponechané.
* **Vlastná skoršia relácia DENIS.** DENIS svoje relácie Management pomenúva „DENIS“. Skoršia relácia vlastného účtu DENIS
  s týmto menom, ktorá stále drží zmeny (stratená odpoveď na publish, zastavenie), sa pred ďalším zápisom zahodí podľa svojho id;
  taká, ktorú zahodiť nemožno, je pomenovaná ako vlastná relácia DENIS („An earlier Management session of DENIS ...“).
  Od verzie 4.6.0 sa to deje len pri zápise DENIS (použitie, uvoľnenie, odstránenie), ako prvý zaznamenaný krok tejto
  akcie; vytvorenie plánu relácie len číta a na Management Serveri nič nemení.
  **[verify]** na skutočnom serveri, že `show-sessions` vracia meno relácie.

## 4.6.2: premenovaná skupina a upravený hostiteľ

Zdokumentované z kódu. Blokovacia skupina, ktorá sa nenájde pod svojím menom, kým objekt hostiteľa DENIS tam stále je, znamená „nevie určiť“:
uvoľnenie nič neodstráni a zostane otvorené, kontrola ukáže, že to nevie určiť. Hostiteľ DENIS v skupine s upraveným
komentárom alebo adresou je odchýlka, nie preč; uvoľnenie ho zo skupiny vyberie.

Skupina, na ktorú sa odpovie bez zoznamu členov, je odpoveď, ktorú DENIS nedokáže prečítať, nikdy prázdna skupina (aj pri riadku starej
cesty: jeho uvoľnenie potom nič neodstráni a nie je „uvoľnené“). Pravidlo Drop blokovania toku premenované v SmartConsole (stále nesie komentár DENIS a pomenúva
vlastných hostiteľov akcie) je odchýlka, nikdy „preč“; uvoľnenie ho odstráni.

## 4.10.1: upravené pravidlo a odstránenie, ktoré nie je nainštalované

Zdokumentované podľa kódu; neskúšané na skutočnom Management Serveri.

* **Pravidlo, ktoré vytvoril DENIS a upravil človek, sa nezmaže.** Keď sa v SmartConsole zmenil komentár, akcia,
  adresy alebo služba pravidla DENIS, uvoľnenie sa odmietne, povie, ktoré pravidlo to je, a akcia zostane otvorená ako
  odchýlka. Skontrolujte pravidlo, zmažte ho v SmartConsole, ak ho netreba, publikujte a akciu uvoľnite znova.
  Pravidlo, ktoré sa iba presunulo, vyplo alebo premenovalo, uvoľnenie stále odstráni. To isté platí pre upravené
  pravidlo, ktoré bolo aj premenované: DENIS ho nájde podľa vlastných objektov hostiteľov.
* **Prevzatie upraveného pravidla.** Keď si chcete pravidlo ponechať, po odmietnutom uvoľnení zvoľte *Vyriešené
  ručne…* a potvrďte, že ho preberáte. Vyžaduje dôvod a vaše heslo a zapíše sa do auditného záznamu. Záznam sa zavrie
  ako *Zmenené mimo DENIS*; pravidlo a objekty DENIS, ktoré používa, zostanú a DENIS ich už nesleduje ani neukončí.
  Pravidlo, ktoré je stále také, ako ho DENIS nastavil, sa odmietne: namiesto toho ho uvoľnite.
* **Odstránenie, ktoré nie je nainštalované, nie je „preč“.** Keď DENIS publikoval odstránenie blokovania a inštalácia
  zlyhala, brány blokovanie stále vynucujú: pravidelná kontrola odpovedá „nevie určiť“, kým tam nie je politika brány
  novšia než posledné publikovanie. Uvoľnite akciu znova.
* **Ani odstránenie, ktoré publikoval niekto iný a nenainštaloval, nie je „preč“.** DENIS porovnáva čas posledného
  publikovania (`show-last-published-session`) s dátumom inštalácie politiky každej brány v nastaveniach
  (`show-gateways-and-servers`). Kým nie sú všetky novšie, akcia je *nepotvrdená*; dátumy, ktoré sa nedajú prečítať,
  znamenajú „nevie určiť“. Nainštalujte politiku v SmartConsole alebo akciu uvoľnite: DENIS ju potom nainštaluje.
  Počíta sa aj každé neskoršie publikovanie, takže na serveri s mnohými publikovaniami môže akcia zostať otvorená až
  do ďalšej inštalácie. Publikovanie urobené počas inštalácie môže vyzerať ako nainštalované (najlepší odhad: Check
  Point datuje inštaláciu, nie revíziu, ktorá sa skompilovala).
* **Brána, ktorá mala blokovanie a Management Server ju neuvádza** (premenovaná, skrytá pred účtom DENIS alebo vyradená
  z prevádzky), znamená „nevie určiť“: DENIS nevie, či ešte blokuje. Akcia zostáva otvorená a uvádza názov brány.
  Skontrolujte ju; ak neblokuje, označte akciu ako *Vyriešené ručne*.

<!-- source-sha256: cb66f9256bd056f2ace79dcec338da233adf856969ce1d9d16228a8b236f605f -->
