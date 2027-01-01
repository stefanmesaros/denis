# Správa MSP

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/msp-management.md).*

> Vzdialená správa zákazníckeho mastera jeho MSP je vypnutá, kým sa administrátor zákazníka nespáruje s MSP, a je
> postavená tak, aby mal veci pod kontrolou zákazník. Držte ju na najnižšej úrovni, ktorá stačí na prácu, a prečítajte si
> [Čo MSP nikdy nemôže](#čo-msp-nikdy-nemôže).

MSP (firma, ktorá sa stará o siete iných) prevádzkuje hlavný (master) DENIS. Každý z jeho zákazníkov prevádzkuje vlastný
master s vlastnými agentmi vo vlastných segmentoch a zónach. So správou MSP otvorí technik MSP z konzoly MSP konzolu
zákazníka a pracuje v nej: tie isté stránky, tie isté nastavenia, tie isté zoznamy, ako ich vidí zákazník, vo vlastnej
verzii zákazníka.

* **Rozhoduje master zákazníka.** On určuje, čo smie vzdialená požiadavka urobiť, vedie vlastný auditný záznam
  a spojenie môže kedykoľvek prerušiť.
* **Zákazník sa pripája smerom von.** Master zákazníka vytáča príjmovú adresu MSP. U zákazníka nič nenačúva, takže to
  funguje za NAT aj firewallom.
* **Nič sa nespravuje, kým to administrátor zákazníka nepovie.** Vloží kód spojenia, ktorý mu dal MSP, porovná odtlačok
  kľúča MSP, vyberie úroveň a potvrdí to svojím heslom.
* **Zákazníka, ktorý je offline, nemožno meniť.** MSP stále vidí zrkadlo zariadení a upozornení (len na čítanie), ktoré
  zapne párovanie (4.10.0) alebo ktoré posiela `--report-to`. Nič sa neradí do frontu.

## Pre zákazníkov

![Stránka správy MSP v konzole zákazníka, spojená na úrovni Čítanie a zápis](../../docs/img/msp-management.png)

### Párovanie

**Pozvánkou (4.4).** Váš MSP vám pošle **odkaz** (alebo kód začínajúci `dml3.` alebo `dml2.`, alebo QR kód odkazu) a
po telefóne vám prečíta **štyri slová**. Otvorte odkaz vo svojej konzole DENIS (ak treba, najprv sa prihláste: kód sa
uchováva pre túto kartu prehliadača): dostanete sa na *Nastavenia, MSP* s už vloženým kódom a ukáže sa stránka so
súhlasom. **Napíšte štyri slová**, ktoré vám MSP prečítal (konzola ich neukazuje), skontrolujte, čo môže robiť (návrh
MSP je vyplnený, rozhodujete vy), napíšte svoje heslo a stlačte *Povoliť „<názov MSP>“*. *Teraz nie* kód zabudne a nič
neuloží. Slová sú náhodné tajomstvo, ktoré MSP vytvoril pre túto jedinú pozvánku; nie sú v žiadnom kóde, odkaze ani
zázname. Kód nesie len záväzok k nim, takže vaša konzola dokáže overiť, čo ste napísali, proti kódu: kód, ktorý sa po
ceste zmenil (iný kľúč MSP, iný odkaz, iný záväzok), sa nemôže zhodovať so slovami, ktoré prečítal skutočný MSP, a
uniknutý kód si nemôže nárokovať nikto, kto ich nepočul (MSP povolí päť nesprávnych pokusov a potom pozvánku odvolá).
Odkaz funguje **raz**, počas **24 hodín**. Bez odkazu: *Štart, Mám kód od svojho MSP*, alebo vložte kód v *Nastavenia,
MSP*. Kód je vo fragmente odkazu (`#join=`), ktorý žiadny server, log proxy ani Referer nikdy nevidí; konzola ho hneď
presunie mimo adresného riadka. Pozvánka obsahuje len jednorazový token: vlastný relay token vašej konzoly sa vydá až
pri použití pozvánky, nie skôr, a použitá, odvolaná alebo vypršaná pozvánka nemá žiadnu hodnotu. Veta, ktorá sa
nezhoduje (nesprávne slová, vypršaná alebo použitá pozvánka), všetko zastaví skôr, než sa čokoľvek uloží. Zo shellu:
`DENIS_LINK_CODE=<code> denis msp-link connect --phrase "<the four words, typed>"` (bez `--phrase` len ukáže, od koho
kód je, a nič neuloží; pri pozvánke samotný odtlačok nestačí). Ak sa spojenie preruší presne vo chvíli, keď konzola
MSP pozvánku prijíma, pozvánka je tam použitá a vaša konzola nič neuložila: požiadajte MSP o novú.

**Stránka so súhlasom (4.10.0).** Jedna stránka, jedno potvrdenie, v tomto poradí:

* **Adresa, na ktorú sa tento DENIS pripojí**, veľkým písmom (hostiteľ, pod ním celá adresa). Je to jediná vec v kóde,
  ktorú dokážete rozpoznať sami: vlastná doména vášho MSP. **Názov**, ktorý si odosielateľ dal sám, je uvedený malým
  písmom a v úvodzovkách: kód môže niesť akýkoľvek názov, takže názov nič nedokazuje.
* **Štyri slová**, ktoré vám MSP povedal.
* **Čo smú robiť**: *Iba na čítanie*, *Čítanie a zápis* alebo *Plný prístup*, so zaškrtnutým jeho návrhom, vetou
  o zvolenej úrovni pod tým a *Čo znamená každá úroveň* pre všetky tri.
* Políčko **zrkadla**, nezaškrtnuté (nižšie).
* *Viac*: čo smie MSP robiť s pravidlami, ktoré pošle, dlhý odtlačok, verzia kódu a vypršanie.
* *Kontrolu máte vy* (váš auditný záznam, Odpojiť je jedno kliknutie), vaše heslo, *Povoliť „<name>“* a *Teraz nie*.

Slová kontroluje tento DENIS, keď stlačíte *Povoliť* (kontrola potrebuje server; nesprávne slovo nič neuloží ani
neodošle, `words_mismatch`). Po *Povoliť* stránka povie, čo slová dokázali (*Slová sa zhodujú: táto pozvánka je
nezmenená, vrátane adresy* pri kóde `dml3.`), a zmení sa na stavový blok: odkaz, spojenie a riadok zrkadla, ktorý do
minúty prejde zo *spúšťa sa* na *odosiela*.

**Súkromná CA od MSP (4.10.0).** Keď adresa vášho MSP používa certifikát vlastnej certifikačnej autority, pozvánka tú CA
pomenuje (jej SHA-256 a adresu konzoly MSP, ktorá ju zverejňuje na `/tls/ca.pem`). Po zhode slov tam tento DENIS
certifikát stiahne, použije ho len vtedy, ak je jeho SHA-256 presne ten v kóde, dôveruje mu pre párovanie a uchová ho
s odkazom pre každé ďalšie spojenie aj pre zrkadlo. Ak sa nedá stiahnuť alebo sa nezhoduje, párovanie sa zastaví s
`msp_ca_unavailable` a nič sa nenárokuje: ten istý kód bude fungovať, keď to váš MSP opraví. Pred 4.10.0 sa CA
neuchovávala, takže MSP so súkromnou CA sa nedal spárovať pozvánkou. Keď nárok vôbec neprejde, správa uvedie
pravdepodobné dôvody: názov sa z vašej siete neprekladá, firewall alebo certifikát, ktorému tento DENIS nedôveruje
(vtedy váš MSP nastaví svoju CA v *Adresy pre pozvánky* a vytvorí novú pozvánku).

**Zrkadlo sa zapne s párovaním (4.10.0).** Na stránke párovania je políčko *Uchovávať kópiu zoznamu zariadení a
upozornení u MSP (zrkadlo)*, od 4.10.1 nezaškrtnuté. Keď ho zaškrtnete, váš master posiela svoje zariadenia a
upozornenia MSP, s ktorým sa spároval, cez tú istú adresu a s tým istým tokenom, ktoré párovanie uložilo: žiadny druhý
token, žiadny súbor prostredia, žiadna štartovacia voľba a žiadny reštart. Prvá kópia (celý zoznam zariadení, aký je,
a upozornenia vyvolané **od okamihu spárovania**; staršie upozornenia sa neposielajú, MSP ich vidí vo vašej konzole
cez spojenie) odíde do minúty. Stavový blok v *Nastavenia, MSP* potom hovorí *Zrkadlo: odosiela* s časom poslednej
kópie alebo prečo neodosiela (pozri [Stav zrkadla](#stav-zrkadla)). Zo shellu párovanie prijíma `--mirror on|off`
(výstup hovorí, čo bolo; od 4.10.1 je predvolene vypnuté a volanie API bez tohto poľa ho tiež nechá vypnuté). Kópia
zostáva u MSP, aj keď je tento DENIS offline, a aj po Odpojiť: to je zmysel zrkadla a dôvod, prečo má vlastný súhlas.

**Čo pokrývajú štyri slová (4.6.2).** Kód pozvánky má dve verzie a konzola ukazuje, ktorá to je, v riadku *Kód* pred
párovaním a v *Spárované pomocou* potom:

* **`dml3.`** (od 4.6.2): štyri slová pokrývajú **všetko v kóde okrem jeho jednorazového tokenu**: adresu, na ktorú sa váš
  master pripája, súkromnú CA (jej SHA-256 a kde je zverejnená), názov a kľúč MSP, odkaz a vypršanie a návrhy pozvánky.
  Ak sa slová zhodujú, adresa je tá, ktorú váš MSP vložil do kódu; kód, v ktorom sa čokoľvek z toho zmenilo, sa odmietne
  s kódom `words_mismatch`, rovnako ako preklep v slovách, a nič sa neuloží ani neodošle.
* **`dml2.`** (4.4 až 4.6.1 a pre zákazníka, ktorého MSP označil ako bežiaceho na staršom DENIS): štyri slová pokrývajú
  kľúč MSP a odkaz, nie adresu. Konzola vás požiada, aby ste adresu porovnali s tou, ktorú MSP prečíta.

DENIS vášho MSP vytvorí kód `dml3.`, pokiaľ váš master neohlásil DENIS starší než 4.6.2 alebo váš MSP nepožiadal o
`dml2.` (4.10.0; predtým zákazník, ktorého verzia nebola známa, dostal `dml2.`). Keď sa tento master raz spároval s
MSP kódom `dml3.`, starší kód (`dml2.` alebo kód spojenia `dml1.`) toho istého MSP alebo pre to isté spojenie sa tu
odmietne (`code_downgrade`), aj po Odpojiť a po spárovaní s iným MSP (tento master si pamätá svojich posledných 32
takých párovaní) a konzola MSP vám ho nevytvorí. **Od 4.11.0 sa DENIS spáruje iba kódom `dml3.`** (v 4.10.1 to platilo
pre nové inštalácie): starší kód sa odmietne s `code_too_old`, v konzole aj zo shellu. Spojenie, ktoré takým kódom
vzniklo, funguje ďalej. **Takisto od 4.11.0 nejde žiadne nové spojenie na obyčajnú adresu `http://`**
(`msp_link_plain_http`, okrem tohto počítača), ani s `--allow-plain-http`; staršie také spojenie funguje ďalej a Stav
vás požiada o nové spárovanie. DENIS starší než 4.6.2 nedokáže kód `dml3.` overiť: jeho konzola povie, že kód nie je
platný
(alebo ho pri otvorení ako odkaz nezachytí). Od 4.6.2 sa na kód novšej verzie, než akú tento DENIS pozná, odpovie
*Aktualizujte DENIS, aby ste sa mohli spárovať s týmto kódom* (`newer_code`).

**Kódom spojenia (`dml1.`; iba na DENIS staršom než 4.11.0, ktorý bol nainštalovaný pred 4.10.1).**

1. Váš MSP vám dá **kód spojenia** (začína `dml1.`) a po telefóne alebo osobne vám povie **odtlačok jeho kľúča**.
2. V konzole otvorte **Nastavenia, MSP**, vložte kód a stlačte *Skontrolovať kód*. Stránka ukáže názov MSP, jeho adresu
   a odtlačok kľúča **prečítaný z kódu**.
3. Porovnajte odtlačok s tým, ktorý vám povedal MSP. Ak sa líšia, zastavte: kód vám mohol poslať niekto iný.
4. Vyberte úroveň (pozri nižšie) a čo smie MSP robiť s **pravidlami, ktoré pošle** (*Nepovolené*, *Opýtať sa*
   (predvolené) alebo *Nové pravidlá prevziať hneď; prídu vypnuté*; pozri [Posielanie pravidiel
   zákazníkom](#posielanie-pravidiel-zákazníkom)), zaškrtnite, že odtlačky sú zhodné, napíšte heslo a stlačte *Spárovať*.

Kľúč MSP sa pripne. Od tej chvíle musí byť ním podpísaná každá požiadavka. Relay token vnútri kódu sa uloží zapečatený
tajným kľúčom tejto inštalácie a už sa nikdy neukáže.

Zo shellu, bez konzoly: `DENIS_LINK_CODE=<code> denis msp-link connect` vypíše odtlačok a nič neuloží; spárujete
opätovným spustením s `--fingerprint "<what you compared>"` (`--level read|configure|full`, `--rule-push off|ask|accept`,
`--replace` na opätovné spárovanie). Bežiaci master si spojenie prevezme do desiatich sekúnd (spojenie spárované
v konzole hneď).

Nové spojenie začína na úrovni **Čítanie a zápis** (`configure`). Políčka vynucovania začínajú **nezaškrtnuté**.
Spoluschvaľovanie začína **vypnuté**.

### Úrovne

Vy vyberáte, čo smie MSP robiť. Rola, ktorú MSP dá technikovi na svojej strane, to môže len zúžiť, nikdy rozšíriť.

| Úroveň | Čo smie MSP robiť |
| --- | --- |
| Vypnuté | Nič. Aj zrkadlo zariadení a upozornení (riadené spojením, 4.10.0, alebo spustené s `--report-to`) sa zastaví, kým je úroveň Vypnuté (4.6.2), a čo sa stane, kým je Vypnuté, sa neskôr nikdy nepošle. |
| Iba na čítanie | Pozerať sa na všetko, čo ukazuje konzola, okrem účtov, tokenov API a agentov a politiky prihlasovania (4.10.1). Voliteľne len na niektoré z vašich vzdialených lokalít. |
| Čítanie a zápis (`configure`) | Aj vidieť účty a tokeny (nikdy nie tajomstvo) a meniť pravidlá, politiky, zóny, integrácie, upozornenia, incidenty, reporty, retenciu, kanály notifikácií, nastavenia vašich lokalít a režim aktualizácie vašich agentov. Tajomstvá sa dajú zapísať, ale nikdy čítať. |
| Plný prístup | Aj spravovať používateľov, ktorí nie sú administrátori, **vytvárať administrátorov**, vydávať tokeny agentov, **reštartovať a aktualizovať tento master**, **čítať, ukladať a odstraňovať uložené [konfiguračné súbory](config-files.md) vašich sieťových prvkov aj s heslami v nich** (4.11.0) a, len pre akcie, ktoré zaškrtnete, vynucovanie. Každá z nich vyžaduje u MSP dôkaz druhého faktora z posledných 10 minút. |

**Políčka vynucovania** (blokovať zariadenie, blokovať tok, karanténa, vypnúť port, ukončiť relácie) existujú len na
Plnom prístupe a sú vypnuté, kým ich nezaškrtnete. MSP so zaškrtnutým políčkom môže odrezať zariadenia a prevádzku od
vašej siete. Každá akcia potrebuje aj konektor nastavený v Nastavenia, Politika reakcie. Zaškrtnúť môžete iba akcie,
ktoré smie vykonať váš vlastný účet (4.10.1, `enforce_right_required`); už zaškrtnuté políčko môže zostať a
odškrtnutie nepotrebuje nič. **Obmedzenie lokalít** (len Iba na čítanie): zaškrtnite lokality, ktoré smie MSP vidieť;
vlastná lokalita mastera je skrytá, kým obmedzenie platí.

Zníženie úrovne, nezaškrtnutie ničoho, pridanie obmedzenia lokalít alebo zablokovanie technika platí ihneď a nevyžaduje
heslo. **Čokoľvek, čo dáva MSP viac, žiada v tej istej požiadavke heslo vášho administrátora.**

### Čo MSP nikdy nemôže

Vzdialene, na žiadnej úrovni (požiadavka sa odmietne skôr, než sa vykoná, nech MSP pošle čokoľvek):

1. Čítať ani meniť samotné spojenie: úroveň, políčka, obmedzenie lokalít, zablokovaných technikov, párovanie, kľúč MSP.
2. Čítať ani meniť auditný záznam, skracovať jeho retenciu ani meniť, kam sa posiela.
3. Meniť, zakazovať ani mazať vašich vlastných administrátorov ani obnovovať ich heslá, druhé faktory, passkeys či
   relácie. (Vytvorenie nového administrátora je na Plnom prístupe dovolené, je hlasné a môže čakať na vaše schválenie.)
4. Prihlásiť sa ako niektorý z vašich používateľov, odstrániť alebo nastaviť cudzí autentifikátor či passkeys ani
   vytvárať API tokeny. Účet, ktorý MSP vytvorí na Plnom prístupe alebo ktorému obnovil dočasné heslo, patrí MSP len
   dovtedy, kým je MSP pripojený na Plnom prístupe: **vypne sa** (nezmaže sa) a jeho relácie sa skončia, keď stlačíte
   Odpojiť, zrušíte spojenie s MSP alebo znížite úroveň, a je uvedený v Nastavenia, MSP s „Znova zapnúť“ (pýta si vaše
   heslo). V jednom prípade zostane zapnutý: keď je to posledný povolený administrátor inštalácie, pretože DENIS vás
   nikdy nevymkne z vlastnej konzoly. Odpojiť, zmena úrovne aj `denis msp-link off` to potom povedia (`code`
   `msp_made_not_all_off`, vysoké oznámenie „Účty vytvorené MSP sú stále zapnuté“); vytvorte si vlastného
   administrátora a DENIS účet do piatich minút vypne. Účet, ktorý ste pred skončením spojenia už sami vypli, zostane,
   ako je, a jeho opätovné zapnutie na stránke Používatelia je vaše rozhodnutie. Od 4.6.2 sa účet, ktorý MSP znova
   zapne alebo mu dá vyššiu rolu, uvádza rovnako (*zapnutý*, *rola zvýšená*), nový reset alebo zapnutie od MSP z
   uvedeného účtu opäť urobí účet MSP, a keď ho na stránke Používatelia zapne niektorý z vašich administrátorov, je
   váš a zo zoznamu vypadne. Od 4.10.1 taký účet nemôže rozšíriť to, čo smie MSP (úroveň, políčka, párovanie),
   schvaľovať požiadavky MSP ani dávať iným účty, heslá či jednotné prihlásenie, a to ani vtedy, keď sa ním niekto
   prihlási tu (`403`, `code` `msp_made_account`). Ak je to váš jediný administrátor, prevezmite ho na serveri: `denis
   user enable NAME`. [Spoluschvaľovanie](#spoluschvaľovanie-štyri-oči) odporúčame pri každom zákazníkovi s Plným prístupom.
5. Meniť jednotné prihlásenie ani žiadne pravidlo prihlasovania.
6. Meniť certifikát TLS, adresy, na ktorých sa načúva, povolených hostiteľov, verejnú adresu ani záznamové rozhrania.
7. Sťahovať, nahrávať ani obnovovať zálohy, exportovať tenanta, mazať údaje ani prepínať ukážkový režim. Smie zvýšiť počet
   uchovávaných záloh, ale nikdy ho znížiť (zníženie hneď zmaže najstaršie). Rovnako (4.6.2) smie predĺžiť retenčné
   obdobie (*Nastavenia → Retencia dát*), nikdy skrátiť: kratšie pri najbližšom čistení zmaže staršiu históriu
   (`403`, `code` `msp_retention_shorter`).
8. Dať DENIS spôsob, ako meniť prepínač, alebo mu ho vziať (4.6.2): pridanie, zmena alebo vymazanie zapisovacej
   community prepínača alebo zapisovacieho používateľa SNMPv3, odstránenie prepínača, ktorý ho má, alebo zmena jeho
   adresy sa odmietne na každej úrovni (`403`, `code` `msp_switch_write`). Váš administrátor potvrdí „DENIS už nemôže
   zrušiť vlastné blokovania na tomto prepínači“; MSP to nikdy neurobí. MSP stále smie pridávať prepínače, ktoré DENIS len
   číta, a upravovať ich ostatné nastavenia. Karanténna VLAN prepínača a jeho
   označenie „otestované“ patria ku karanténe (4.10.1): ich zmena potrebuje Full so zaškrtnutou *karanténou* a čerstvý druhý
   faktor (`403`, `code` `msp_enforce`, alebo `401`, `code` `msp_stepup_required`).
9. Čítať uložené tajomstvá ani presúvať tajomstvo medzi inštaláciami. (Uložený [konfiguračný súbor](config-files.md) v
   tomto zozname nie je: pri plnom prístupe si ho MSP môže stiahnuť, aj s každým heslom v ňom.) To zahŕňa nasmerovanie
   integrácie na inú adresu pri
   ponechaní uloženého kľúča: lokálnu adresu poskytovateľa AI a adresu konektora treba poslať spolu so všetkými
   prihlasovacími údajmi znova, alebo to urobí administrátor u vás.
10. Meniť, kam tento master posiela svoje údaje (`--report-to`, `--backup-upstream`), ani, od 4.10.1, komu sa e-mailom
    posielajú naplánované reporty (`403`, `code` `msp_report_recipients`). Naplánované reporty sa neposielajú ani cez
    e-mailový kanál, ktorý MSP pridal alebo presmeroval. Raz si pozrite príjemcov, ktorých máte teraz (*Reporty*):
    zoznam môže byť starší než toto pravidlo.
11. Čokoľvek, čo sa podáva niekomu bez relácie (zdieľané odkazy na reporty, schvaľovacie odkazy pre telefón), a stránky
    operátora.
12. Čokoľvek, čo by sa samo preposlalo cez ďalší kanál správy (len jeden skok).
13. Opýtať sa zariadenia vo vašej sieti, čo je zač (Sieť → Sieťové prvky → **Pridať zariadenie** → *Zistiť*, novinka v 4.3).
    Táto požiadavka vychádza z vašej siete a ide na adresu zariadenia, preto ju môže urobiť len niektorý z vašich vlastných
    administrátorov, nikdy vzdialene a nikdy s API tokenom.

14. Vziať späť pravidlá, ktoré poslal. (Vaša voľba, ktoré pravidlá smie posielať, je vaša, ale technik s rolou
    administrátora, cez spojenie na úrovni *Čítanie a zápis* alebo vyššej, smie ponuku odmietnuť a zmeniť túto voľbu, s čerstvým druhým faktorom pre voľnejšiu voľbu, a je to vo vašom
    auditnom zázname; od 4.10.1 ju môže zmeniť len vtedy, keď nemáte vlastný zapnutý účet administrátora; ak chcete nechať každé rozhodnutie vlastným ľuďom, držte spojenie na *Iba na čítanie*. Pozri
    [Posielanie pravidiel zákazníkom](#posielanie-pravidiel-zákazníkom).)

15. Meniť vaše servisné okno ani zoznam technikov, ktorí smú žiadať o úlohy na hostiteľovi, zapínať „Starostlivosť o
    počítač“ ani jeho automatický reštart, meniť adresu správy ani vypnúť počítač (4.8.0; pozri
    [Úlohy na hostiteľovi od MSP](#úlohy-na-hostiteľovi-od-msp)).

Toto všetko zostáva vám, aby ste vždy videli, čo sa stalo, mohli prístup odobrať a zotaviť sa.

### Úlohy na hostiteľovi od MSP

Od 4.8.0 sa DENIS vie starať o počítač, na ktorom beží, prostredníctvom hostiteľského pomocníka ([Starostlivosť o
počítač](host-care.md), experimentálny, predvolene vypnutý). Váš MSP smie o niektoré z týchto úloh (inštalácia
bezpečnostných aktualizácií operačného systému, reštart služby DENIS alebo počítača, procesory, ktoré smie DENIS používať)
žiadať len vtedy, keď platia **všetky štyri** podmienky:

1. spojenie je na **Plnom prístupe**;
2. technik je na **vašom zozname** pre tento počítač, pre **súčasné** spojenie (zoznam vytvorený pre skoršie spojenie sa
   počíta ako nikto, takže zrušenie spojenia alebo nové spojenie nevyžaduje upratovanie);
3. technik za posledných 10 minút potvrdil svoj druhý faktor (ako pri každej požiadavke triedy Admin; so zapnutým
   spoluschvaľovaním čaká na vaše schválenie ako obvykle);
4. práve je otvorené vaše **servisné okno**: dni v týždni a hodiny vlastného času tohto počítača, napríklad pondelok až
   piatok 22:00 až 04:00 (okno, ktoré prechádza cez polnoc, patrí dňu, v ktorom sa začína; prechod na letný čas a z neho
   sa rieši ako v okne aktualizácií). **Bez okna znamená nikdy.**

Oboje nastavíte v **Nastavenia → Tento počítač → Kto môže žiadať cez MSP → Zmeniť…**, len vo vlastnej konzole (s vaším
heslom). Technik je známy podľa čísla, ktoré mu dal MSP; editor ponúka čísla a mená, ktoré videl váš auditný záznam. Každá
zmena sa audituje (`host.service_window`, `host.msp_operators`) s hodnotou pred a po. MSP môže okno a zoznam čítať (aby
vedel, kedy žiadať), ale nikdy ich nemôže meniť a nikdy nemení prepínač „Starostlivosť o počítač“, automatický reštart,
adresu správy ani vypnutie počítača. Mimo okna technik vidí úlohy a zoznamy len na čítanie s vetou „Mimo servisného okna
zákazníka“.

### Posielanie pravidiel zákazníkom

MSP môže poslať **jeden súbor pravidiel** (`denis.rules/1`, súbor, ktorý vytvorí *Exportovať pravidlá*) viacerým zo svojich
zákazníkov. MSP len posiela; **každé rozhodnutie je na zákazníkovi** (jedinou výnimkou je zákazník bez vlastného
administrátora: pozri nižšie).

![Stránka Pravidlá zákazníka: ponuka od MSP, ktorá čaká na rozhodnutie, a pravidlá, ktoré MSP doručil, označené Spravuje MSP](../../docs/img/rule-managed.png)

**O čom rozhoduje zákazník** (Nastavenia, MSP, *Pravidlá od vášho MSP*). Voľba sa robí **pri vytvorení spojenia**:
dialóg párovania (a `denis msp-link connect --rule-push off|ask|accept`) ju ponúka a pre zákazníka spárovaného s MSP je
predvolené *Opýtať sa*. Neskôr ju mení administrátor prihlásený v konzole zákazníka alebo technik MSP (pozri nižšie):

| Voľba | Čo sa stane |
| --- | --- |
| *Nepovolené* | Poslanie sa odmietne, aj ako kontrola. Nič sa neuloží. |
| *Opýtať sa* | Poslané čaká ako **ponuka**. Administrátor ju otvorí na stránke Pravidlá, vidí plán importu (nové, už tu existuje, odlišné, v konflikte, odmietnuté, každé s dôvodom), vyberá po pravidlách a prijme alebo odmietne. Každé prijaté pravidlo príde vypnuté. |
| *Nové pravidlá prevziať hneď; prídu vypnuté* | Nové pravidlá sa prevezmú hneď a **prídu vypnuté**: zákazník si každé zapne, keď bude pripravený. Pravidlo, ktoré by nejaké **nahradilo** alebo je v konflikte, stále čaká ako ponuka: nič sa nenahrádza potichu. |

* **Kto odpovedá na ponuku.** Na ponuku odpovedá zákazník: **prijatie** je pre vlastného administrátora zákazníka
  prihláseného v konzole zákazníka. Cez spojenie ju žiadny technik neprijíma, nech má u MSP akúkoľvek rolu
  (`403 accept_needs_customer`), ako pri zoznamoch. Technik, ktorý má u daného zákazníka rolu **administrátora**, cez
  spojenie na úrovni *Čítanie a zápis* alebo *Plný prístup*, smie ponuku **odmietnuť** a audit uvedie
  `msp:<MSP>:<technician>` (`rules.push.offered`, `rules.push.declined`; prijatie administrátorom zákazníka je
  `rules.push.accepted` a `rules.import`). Ten istý technik smie zmeniť vyššie uvedenú voľbu a **jej uvoľnenie**
  (Opýtať sa, alebo prevziať nové pravidlá hneď) vyžaduje jeho čerstvý druhý faktor z posledných 10 minút, podobne ako
  vyžaduje heslo u vlastného administrátora zákazníka; opatrnejšia voľba nevyžaduje nič. Technik pod rolou administrátora a
  spojenie pod *Čítanie a zápis* nemôžu ani jedno. **Vziať späť doručené** zostáva vlastným administrátorom zákazníka.
  Ak chcete nechať každé rozhodnutie vlastným ľuďom, držte spojenie na *Iba na čítanie*: na *Čítanie a zápis* môže
  technik s rolou administrátora dovoliť MSP posielať pravidlá zákazníkovi.
  Od 4.10.1 to môže len u zákazníka bez vlastného zapnutého účtu administrátora: inak sa každá zmena voľby cez spojenie
  odmietne (`403 customer_has_admin`), aj opatrnejšia.
* **Uvoľnenie voľby žiada heslo.** V konzole zákazníka zmena *Pravidlá od vášho MSP* na voľnejšiu voľbu
  (*Nepovolené* na *Opýtať sa* alebo na *Nové pravidlá prevziať hneď*, alebo *Opýtať sa* na *Nové pravidlá prevziať
  hneď*) žiada heslo administrátora, ako zvýšenie úrovne prístupu; zníženie nežiada nič.
* **MSP sa to dozvie.** Kanály notifikácií MSP (cez frontu doručovania) dostanú jedno oznámenie, keď je poslanie
  **doručené**, **ponúknuté** alebo **odmietnuté**, a jedno, keď zákazník pravidlá **prijme**, **odmietne** alebo **vezme
  späť**: počty a názvy, nikdy pravidlo. Odpovede zákazníka idú s ďalším dopytom kanála správy (sekundy). Administrátori
  zákazníka dostanú oznámenie (`msp_rules_offer`), keď príde ponuka.
* **Vlastná skupina.** Doručené pravidlá sa zobrazujú v skupine **„Odoslal <MSP>“** vnútri karty *Vaše pravidlá* na
  stránke Pravidlá, oddelene od vlastných pravidiel zákazníka, každé označené tým, kto ho poslal (názov MSP z
  pripnutého spojenia, nikdy z požiadavky). Zákazník ich môže zapínať a vypínať, prezerať a mazať, ale nie upravovať
  na mieste. **Vziať späť všetky** vezme späť jedno doručenie: pravidlo, ktoré pridalo, sa zmaže, a pravidlo, ktoré iba aktualizovalo, dostane späť svoju
  predošlú verziu a zostane zapnuté alebo vypnuté tak, ako je teraz (4.10.1; predtým sa zmazalo aj také pravidlo); história revízií každého pravidla zostáva. Doručené pravidlo
  beží ako každé iné.
* **Postupné zavádzanie.** Doručené pravidlo príde **vypnuté** a samo sa nikdy nezapne.
* **Bez vynucovania.** Doručené pravidlo nikdy nenesie reakciu ani vynucovaciu akciu: súbor, ktorý nejakú má, sa odmietne.
* **Vhodné pre každého zákazníka.** Pravidlo, ktoré pomenúva zariadenie alebo lokalitu číslom, sa odmietne (čísla sa
  u zákazníkov líšia); zóna sa priraďuje podľa **názvu** (zóna toho názvu u zákazníka; žiadna alebo dve znamenajú
  odmietnutie). Konzola MSP to skontroluje skôr, než niekomu niečo pošle; zákazník kontroluje znova so svojimi zónami
  a obmedzeniami.
* **Roly.** Technik potrebuje u MSP pre daného zákazníka rolu **administrátora** (trasy zákazníckych pravidiel sú
  administrátorské) a zákazník musel udeliť aspoň *Čítanie a zápis*. Skutočné poslanie potrebuje dôkaz druhého faktora
  z posledných 10 minút; kontrola potrebuje faktor a dôkaz v relácii. Zákazník, ktorého master nie je pripojený, dostane
  odpoveď *nepripojený*: nič sa neradí do frontu.
* **Audit.** U zákazníka sa poslaný import zapíše ako `rules.import` od `msp:<MSP>:<technician>` (len identifikátory),
  prijatá ponuka od administrátora, ktorý ju prijal, s `push` a `managed_by`; ponuky, odmietnutia a zmeny súhlasu sú
  `rules.push.offered`, `rules.push.declined`, `rules.push.consent`. U MSP `msp.rules.push` pre každého zákazníka,
  s krátkym hashom súboru a nikdy s jeho pravidlami.

Na stránke operátora MSP, pod zákazníkmi: **Poslať pravidlá zákazníkom**: vyberte súbor, zákazníkov a voliteľnú poznámku,
**Skontrolovať** (nič sa neposiela ani nemení) a **Poslať**. **Poslať** je dostupné až po **Skontrolovať** presne toho
súboru, zákazníkov a poznámky, ktoré sú teraz vybrané; zmena ktoréhokoľvek z nich žiada najprv nové Skontrolovať (4.5).
Odpoveď má jeden riadok na zákazníka. To isté cez API: `POST /api/operator/msp/rules/push` ([API](api.md)).

### Posielanie zoznamov hrozieb zákazníkom

Novinka v 4.5. MSP môže poslať vybraným zákazníkom **definíciu** zoznamu hrozieb (pozri
[Zoznamy hrozieb](threat-lists.md)): odkiaľ pochádza (webová adresa, kolekcia TAXII alebo kanál MISP), ako sa číta, čo
urobí zhoda, ako často sa sťahuje. Zoznam sa u zákazníka stane **spravovaným zoznamom**: zákazník ho vidí označený
*Odoslal <MSP>* a nemôže zmeniť jeho zdroj. Platí rovnaké pravidlo ako pre pravidlá: MSP len posiela; **každé rozhodnutie
je na zákazníkovi.**

* **Súhlas je ten istý ako pre pravidlá** (*Pravidlá od vášho MSP*: *Nepovolené*, *Opýtať sa*, *Nové prevziať
  hneď*). *Nepovolené* odmietne poslanie, aj ako kontrolu. *Opýtať sa* ho drží ako **ponuku** v Nastavenia, Dáta,
  Zdroje zoznamov hrozieb, ktorú administrátor zákazníka prijme alebo odmietne (technik s rolou administrátora ju môže
  len odmietnuť, presne ako pri pravidlách, a je to v auditnom zázname). Kým je súhlas *Nepovolené*, na ponuku,
  ktorá ešte čaká, sa cez spojenie neodpovedá; administrátor u zákazníka stále môže.
  *Nové prevziať hneď* prevezme **nové** zoznamy hneď (vypnuté); zmena zoznamu, ktorý má zákazník **zapnutý**, tiež čaká
  ako ponuka, ako nahradenie pravidla, takže sa v používanom zozname bez zákazníka nič nezmení.
* **Príde vypnutý.** Nič sa nesťahuje, kým zákazník zoznam nezapne. Poslaný zoznam nikdy nepovolí adresu vnútri siete
  zákazníka, nikdy nepovolí obyčajné http a nedá sa nastaviť, aby sám blokoval: poslať sa dá *upozornenie* a
  *pripraviť blokovanie na schválenie*, automatické blokovanie (experimentálne) je vlastná voľba zákazníka.
* **Žiadne prihlasovacie údaje, nikdy.** Definícia nemá pole pre kľúč, token ani heslo a definícia, ktorá má pole, ktoré
  tak vyzerá, sa odmietne (`push_list_credential`) v konzole MSP a znova u zákazníka. Webová adresa s dotazom alebo
  fragmentom sa tiež odmietne, pretože kľúč v nej by putoval nešifrovane (`push_list_url_query`). Kľúče a tokeny patria do
  prihlasovacieho údaja, nikdy do adresy ani poznámky: adresa a poznámka definície sa ukladajú tak, ako sú, nezapečatené.
  Zákazník si nastaví vlastný prihlasovací údaj **ručne** na svojej stránke Zoznamy hrozieb; na tej inštalácii sa
  zapečatí, posiela sa len na adresu zoznamu a nikdy sa neukazuje, neexportuje, nevkladá do balíka podpory ani neposiela
  späť MSP (MSP sa dozvie len, či je nejaký nastavený). Keď neskoršie poslanie presunie zoznam na **iný server**,
  prihlasovací údaj nastavený pre starý sa odstráni a zoznam sa vypne, takže údaj zadaný pre jeden server sa nikdy nepošle
  inému len preto, že to MSP žiadal.
* **Čo môže zákazník naďalej:** zapnúť a vypnúť ho, nastaviť alebo odstrániť prihlasovací údaj, obnoviť ho, zmazať ho.
  Nemôže meniť adresu, akciu ani rozvrh. Zmazanie zoznamu patrí len zákazníkovi: cez spojenie správy sa nedá dosiahnuť (MSP
  berie vlastné zoznamy späť podľa kľúča).
* **Idempotentné.** Opätovné poslanie tej istej definície nič nezmení (`unchanged`); zmenená definícia aktualizuje zoznam
  na mieste a zachová jeho zapnutie, prihlasovací údaj aj položky. Zoznam sa priraďuje podľa MSP a **kľúča**, ktorý mu MSP
  dal, nikdy len podľa názvu: poslanie iného MSP s tým istým kľúčom sa odmietne a zoznam s tým istým názvom, ktorý si
  zákazník vytvoril sám, sa odmietne (`push_list_name_taken`). Doručenie, ktoré presúva zoznam na iný server, sa odmietne
  `push_list_busy`, kým beží sťahovanie tohto zoznamu (pošlite ho neskôr znova).
* **Vziať späť.** MSP, ktorý zoznam poslal, ho môže vziať späť podľa kľúča: zoznam, jeho položky aj zapečatený
  prihlasovací údaj sa u zákazníka zmažú a ponuka, ktorá naň ešte čaká (kľúč, ktorý má len ponuku, vezme ponuku späť), tiež
  (aj keď sa medzitým znížil súhlas, pretože to len uberá z toho, čo MSP dal). Neskoršie poslanie toho istého kľúča nahradí
  čakajúcu ponuku. Pravidlo, ktoré zoznam menovalo, si ponechá podmienku, ktorá potom nikdy neplatí; editor pravidiel to
  povie. Ak zákazník zoznam zmaže sám, záznam MSP o ňom zmizne s ním.
* **Tenanti.** Medzi zákazníkmi sa nič nezdieľa: poslanie zasiahne len zákazníkov menovaných v požiadavke (1 až 50,
  každého technik spravuje) a to, čo zapíše, žije vo vlastných zoznamoch tej inštalácie. MSP nemá u seba žiadne položky
  zákazníka.
* **Porovnávanie zostáva u zákazníka.** Master zákazníka porovnáva a vyvoláva upozornenia, ktoré zoznam menujú; MSP ich
  vidí v konzole zákazníka a cez relay ako každé iné upozornenie.
* **Audit.** U zákazníka: `threat_list.managed.push` (od `msp:<MSP>:<technician>`: kľúč, id zoznamu, výsledok),
  `.offered`, `.accepted`, `.declined`, `.revoke`, `.refused`. U MSP: `msp.lists.push` a `msp.lists.revoke` pre každého
  zákazníka, s kľúčom a hashom definície, nikdy s jej adresou.
* **Roly.** Ako pre pravidlá: rola administrátora u zákazníka na strane MSP, spojenie *Čítanie a zápis* alebo vyššie,
  dôkaz druhého faktora z posledných 10 minút pre poslanie a vzatie späť (kontrola a *Čo majú?* potrebujú ľubovoľný dôkaz
  v relácii). Zákazník, ktorý nie je pripojený, dostane odpoveď *nepripojený*: nič sa neradí do frontu.

Na stránke operátora MSP, pod *Poslať pravidlá zákazníkom*: **Poslať zoznam hrozieb zákazníkom**: opíšte zoznam, vyberte
zákazníkov, **Skontrolovať**, **Poslať**, **Vziať späť** alebo **Čo majú?**. Z API: `POST /api/operator/msp/lists/push`,
`/revoke` a `/status` ([API](api.md)).

### Oznámenia

Činy MSP sa ihneď oznamujú všetkým zapnutým kanálom notifikácií (filter skóre kanála ich neskryje) a zapisujú sa do
auditného záznamu ako `msp.notified`: účet vytvorený alebo heslo obnovené zo strany MSP; zmena úrovne, políčok alebo
obmedzenia lokalít (z ktorejkoľvek strany); požiadavka čakajúca na vaše schválenie; vynucovacia požiadavka, ktorá bola
vykonaná (od 4.11.0 nie plán ani požiadavka, ktorú DENIS odmietol). Každý z nich je vo zvončeku aj v auditnom zázname.
Posielanie na kanály je obmedzené na päť na druh za desať
minút: tie nad limit idú len do zvončeka, zložené do jedného riadka za desať minút („repeated n times“), a započítajú
sa do ďalšej poslanej správy. Účet administrátora vytvorený MSP sa posiela vždy. Od 4.10.1 sa rovnako oznamuje aj
účet, ktorý MSP povýšil, zapol alebo prepojil s jednotným prihlásením. Ak sa spojenie preruší, kým MSP vytvára účet,
účet sa vypne hneď po zaznamenaní.

Automatické vynucovanie, ktoré technik zapol pre politiku, sa so spojením tiež končí: odstráni sa, keď sa MSP odpojí, zruší
spojenie alebo sa zníži pod Plný prístup, takže sa doň musíte znova prihlásiť sami.

**Kanály notifikácií, ktoré MSP pridal alebo presmeroval** (4.6.1). Na úrovni Čítanie a zápis smie technik pridať alebo
zmeniť kanál notifikácií; na kanál ide každé upozornenie a oznámenie, takže kanál, ktorý MSP **pridal**, alebo ktorého
**cieľ** zmenil (adresu, príjemcov, účet), sa ihneď ohlási a pošle („MSP pridal alebo zmenil kanál notifikácií“,
`msp_channel_made`) a uvádza sa v Nastavenia, MSP. **Vypne sa** (nezmaže), keď MSP odpojíte alebo zrušíte spojenie, alebo
znížite úroveň na Iba na čítanie alebo Vypnuté, s vysokým oznámením „Kanály notifikácií, ktoré vytvoril MSP, boli vypnuté“
a auditnou položkou `msp.channels.disabled`; zníženie z Plného prístupu na Čítanie a zápis ho ponechá. Znova ho zapnete
v Nastavenia, Oznámenia (**Povoliť**): akákoľvek úprava kanála niektorým z vašich vlastných administrátorov ho urobí
vaším (`msp.channel.vouched`) a od tej chvíle zostane zapnutý. Päťminútová kontrola vypne taký kanál, ktorý je stále zapnutý,
kým je úroveň pod Čítaním a zápisom. Zmena len názvu, skóre alebo znenia nie je nový cieľ a nezaznamenáva sa. Ak sa zoznam
nedá prečítať, kanál, ktorý technik práve pridal, sa hneď vypne (`msp.channel.unrecorded`).

**Opätovné párovanie** (4.6.2). Spárovanie s iným spojením (*replace*: iný MSP alebo nová pozvánka) najprv ukončí staré
spojenie tak, ako to robí Odpojiť, s auditnou položkou `msp.disconnected`: účty, ktoré vytvoril starý MSP, sa vypnú a jeho
prihlásenia do automatického vynucovania sa odstránia, takže nič, čo vytvoril alebo zapol, neprechádza do súhlasu, ktorý
dávate novému spojeniu. Opätovné spárovanie toho istého spojenia alebo spojenia toho istého MSP (tá istá adresa) ponechá
technikov, ktorých ste zablokovali. Pravidlo, ktoré technik prepol na automatické, koná len pod súhlasom MSP toho istého
technika.

**Prerušenie v polovici sa opraví** (4.6.1). Zmena úrovne, jej auditná položka (`msp.level.changed`, `msp.disconnected`,
`msp.unlinked`) a vypnutie toho, čo MSP vytvoril, sú samostatné zápisy. Úroveň sa vždy zapíše prvá, takže MSP stratí
prístup skôr než čokoľvek iné, a zmena sa eviduje, kým nie je hotový každý krok. Ak sa DENIS zastaví uprostred (pád,
reštart, chyba databázy), zmenu dokončí pri ďalšom štarte a znova kontroluje každých päť minút: zníženie, Odpojiť alebo
Zrušiť spojenie sa dokončí, zvýšenie, ktoré sa nikdy nezapísalo, sa zahodí a auditný záznam dostane
`msp.link_change.repaired` (auditná položka zapísaná opravou nesie `"repaired": true`). Nová zmena urobená pred opravou
najprv dokončí prerušenú. Tá istá kontrola vypne každý účet, ktorý MSP vytvoril a je stále zapnutý, kým je úroveň pod
Plným prístupom, nech ho nechalo zapnutý čokoľvek. Ak sa zoznam účtov, ktoré MSP vytvoril, nedá prečítať, DENIS to povie
namiesto toho, aby ukázal prázdny zoznam (`made_users_unreadable` v `GET /api/msp-link`), nikdy ho neprepíše a nový účet,
ktorý MSP vytvorí, hneď vypne (`msp.user.unrecorded`), pretože neskôr by sa vypnúť nedal. Je to zdokumentované a pokryté
testmi; proti databáze, ktorá zlyhá na skutočnom hardvéri, sa to neoverovalo.

### Spoluschvaľovanie („štyri oči“)

V časti *Schválenie správcom tu* môžete nechať **vynucovacie požiadavky MSP a požiadavky na vytvorenie
administrátora** čakať, kým ich niektorý z vašich administrátorov schváli svojím heslom. Požiadavka MSP dostane
odpoveď `202 awaiting approval`; front ukazuje, kto žiadal, čo a dokedy (10 minút). Schválenie spustí uloženú
požiadavku cez vašu konzolu znova ako technika MSP, pričom sa každá kontrola zopakuje proti úrovni, aká je *teraz*.
Zamietnutie ju zahodí. Predvolene je vypnuté; jeho vypnutie žiada vaše heslo. Požiadavka, ktorá je príliš veľká na to,
aby sa uchovala na schválenie, sa odmietne (`msp_hold_too_big`, 4.10.1), nikdy sa nevykoná bez neho.

### Stav zrkadla

Zrkadlo je kópia vášho zoznamu zariadení a upozornení uchovávaná u MSP (`msp_relay`, tie isté údaje, aké posiela
`--report-to`). Od 4.10.0 ho riadi spojenie správy. Pred každým cyklom (60 sekúnd, `--report-to-interval`) váš master
rozhodne, kam posiela:

1. **Spustený s `--report-to`** a jeho tokenom: tam, presne ako predtým. Je zadržané, kým je spojenie vypnuté alebo
   uvádza inú adresu (`other_msp`, 4.7.0), a aj kým ste zrkadlo v konzole vypli (*Vypnuté* od administrátora nikdy
   neprebije štartovacia voľba). Obmedzenie lokalít ho nezadržiava (ako pred 4.10.0; pozri nižšie).
2. **Inak, spojenie na úrovni Iba na čítanie alebo vyššej so zapnutým zrkadlom**: na vlastnú adresu spojenia, s tokenom a CA,
   ktoré uložilo párovanie.
3. **Inak** nič a stránka povie prečo.

*Nastavenia, MSP* ukazuje jeden riadok *Zrkadlo* s *Zapnúť zrkadlo* (vaše heslo: dáva to MSP viac) alebo *Vypnúť
zrkadlo* (ktorýkoľvek administrátor, bez hesla, ďalšie posielanie sa zastaví). Zo shellu: `denis msp-link mirror
on|off` a `denis msp-link status` vypíše riadok zrkadla (nakoľko to shell vie zistiť: nepozná štartovacie voľby služby
ani jej poslednú kópiu). `GET /api/msp-link` má objekt `mirror` s `wanted`, `source` (`start_option` alebo `link`),
`state`, `reason`, `address` (len schéma, hostiteľ a port), `last_ok_at`, `last_try_at`, `last_devices`,
`last_alerts`, `alerts_refused` (od 4.10.1: upozornenia, na ktoré MSP odpovedal, že ich neprijal, zvyčajne preto, že
to zariadenie nemá), `error` a `choice` (`on`, `off`, `absent`); `PUT /api/msp-link/mirror` prijíma `{on, password}`.

**Keď MSP nemá pre zariadenie miesto (4.11.0).** MSP vymenuje zariadenia, ktoré neprijal (limit zariadení alebo lokalít).
DENIS zákazníka ich ponúka znova v každom cykle a číta kvôli tomu celý svoj zoznam zariadení. Ich upozornenia čakajú na
zariadenie najviac deň (po reštarte sa počíta odznova) a potom sa započítajú do `alerts_refused`; upozornenia iných
zariadení idú ďalej. Skončí sa to, keď sa u MSP uvoľní miesto.

| `state` / `reason` | Čo to znamená |
| --- | --- |
| `off` / `mirror_off` | Zrkadlo je pre toto spojenie vypnuté: vypnuli ste ho alebo nikdy nebolo zapnuté. **Spojenie spárované pred 4.10.0 nemá voľbu** a aktualizácia sama zrkadlo nespustí: ak ho chcete, zapnite ho. |
| `waiting` / `first_cycle` | Odošle do minúty. |
| `sending` | Posledná kópia odišla v `last_ok_at`. |
| `held` / `disconnected`, `unlinked`, `unreadable` | Spojenie je vypnuté alebo odstránené, alebo sa spojenie či nastavenie zrkadla nedá prečítať. |
| `held` / `other_msp` | `--report-to` uvádza inú adresu než spárovaný MSP. Odstráňte `--report-to` zo služby a spojenie bude posielať MSP, s ktorým ste spárovaní. |
| `held` / `site_limit` | Obmedzili ste MSP na niektoré lokality (úroveň Iba na čítanie). Zrkadlo by kopírovalo všetky, preto spojenie neposiela (pri pochybnosti zatvorené). Zrkadlo spustené s `--report-to` obmedzenie lokalít nezadržiava a posiela každú lokalitu, ako pred 4.10.0. |
| `held` / `not_leader`, `process_disabled` | Tento uzol nie je aktívny; správa MSP je pre tento program vypnutá (`--no-msp-management`). |
| `held` / `no_address`, `token_unreadable`, `plain_http` | Spojenie nemá použiteľnú adresu; uložený token sa nedá prečítať (spárujte znova); adresa MSP je `http://` na iný hostiteľ (len s `--report-to-allow-plain-http`). |
| `failing` / `refused_token` | MSP odpovedal 401 alebo 403: možno vás odstránil alebo pozastavil. |
| `failing` / `msp_unreachable`, `msp_error`, `local_error` | MSP sa nedal dosiahnuť, kópiu neprijal alebo ju tento master nedokázal pripraviť. Skúša to znova v každom cykle a nič sa nestratí: čo neodišlo, pôjde s ďalšou kópiou. |

Vypnutie zrkadla funguje ako úroveň Vypnuté: čo sa vyvolá, kým je vypnuté, sa neskôr nikdy nepošle, ani keď ho znova
zapnete (začína sa od toho okamihu). Zapnutie alebo vypnutie zapíše `msp.mirror.on` alebo `msp.mirror.off` do auditného
záznamu (kto, id spojenia) a `msp.paired` nesie `mirror`. Cez spojenie MSP sa voľba nedá ani čítať, ani meniť (*Čo MSP
nikdy nemôže*, bod 1). **Stav** varuje, keď sa zrkadlo chce, ale je zadržané pre problém (`other_msp`, `site_limit`,
`unreadable`, `no_address`, `token_unreadable`, `plain_http`) alebo 10 minút zlyháva; vypnuté vlastnou voľbou, vypnuté
spojenie, iný aktívny uzol ani `--no-msp-management` varovaním nie sú.

**Presun existujúceho nastavenia `--report-to` na spojenie.** Zapnite zrkadlo v konzole, odstráňte zo služby
`--report-to` a súbor prostredia s jeho tokenom a raz reštartujte. Ak mal ručne vydaný token iné relay id než spojenie,
MSP má potom vašu lokalitu dvakrát (stará kópia sa prestane aktualizovať): MSP odstráni starý token
(`denis agent-token revoke`) a jeho lokalitu.

### Vidieť to a zastaviť

* **Banner na každej stránke** hovorí *Spravuje <MSP>*, úroveň a kedy sa MSP naposledy ozval, s *Zobraziť, čo urobili* a
  *Odpojiť*. Technik pracujúci vo vašej konzole vidí banner s vlastným menom a názvom MSP.
* **Čo MSP urobil** vypisuje auditné položky, ktoré MSP spôsobil: jeho zmeny (`msp.request`, jedna na každú zapisujúcu
  požiadavku, s tým istým id požiadavky ako vlastné položky obsluhy, ktoré nesú používateľa `msp:<MSP>:<technician>`),
  odmietnutia, zablokovaných technikov, schválenia, zmeny úrovne a jeden súhrn `msp.session.reads` na technika za päť minút
  s počtom čítaní (čítania sa sumarizujú, nezapisujú sa po jednom).
* **Zablokovať tohto technika** zastaví požiadavky jedného technika. Technikov identifikuje číslo, ktoré im dáva MSP, a to
  číslo si uvádza sám MSP: blokovanie nezastaví MSP, ktorý klame. Ak mu neveríte, použite Odpojiť.
* **ODPOJIŤ** (ktorýkoľvek administrátor, jedno kliknutie, bez hesla) nastaví úroveň na Vypnuté. Kanál do sekúnd padne a
  ďalšia požiadavka sa odmietne. `denis msp-link off` robí to isté zo shellu a funguje aj s nedostupnou konzolou.
  Návrat MSP potrebuje heslo administrátora. Od 4.6.2 Odpojiť, Zrušiť spojenie aj `denis msp-link off` zastavujú aj
  zrkadlo, hneď a bez reštartu: master spustený s `--report-to` od okamihu zaznamenania zmeny neposiela MSP žiadne
  zariadenia ani upozornenia (pred každým posielaním číta spojenie) a stránka MSP v konzole hovorí *Neposiela*.
  Opätovné zvýšenie úrovne alebo spárovanie po Zrušiť spojenie (s tým istým alebo iným MSP) spustí zrkadlo znova **od toho
  okamihu**: upozornenia vyvolané a zmeny zariadení urobené, kým bolo spojenie vypnuté, sa nikdy nepošlú, ani neskôr. Táto
  časť je pre MSP zámerne stratená: vypnutie spojenia znamená, že MSP sa nedozvie, čo sa medzitým stalo. Pravidelná úplná
  kópia registra (každých šesť hodín) potom pošle zariadenia tak, ako sú v tom čase. Od 4.7.0 prvá zmena zariadenia po
  opätovnom zapnutí spojenia začne nový beh revízií zrkadla
  ([Nasadenie](deployment.md#msp-živé-zariadenia-a-upozornenia-z-vlastného-mastera-zákazníka)), takže MSP, ktorý nemá kópiu
  skorších, ani v tom okamihu nežiada celý register. Master, ktorý posiela cez `--report-to` a nikdy nebol spárovaný, tým
  dotknutý nie je. Stav spojenia (`GET /api/msp-link`) dáva `relay_held`: `disconnected`, `unlinked`, `unreadable`
  (spojenie sa nedá prečítať, takže sa nič neposiela, kým sa nedá), `other_msp` (nižšie, 4.7.0), `mirror_off` alebo
  `site_limit` (4.10.0, [Stav zrkadla](#stav-zrkadla)), alebo `null`.
* **Zrkadlo ide len MSP, s ktorým je spojenie spárované (4.7.0).** Kód spojenia nesie adresu MSP. Kým je spojenie
  spárované s MSP na inej adrese, než akú uvádza `--report-to` (napríklad po Zrušiť spojenie a spárovaní s iným MSP,
  keď `--report-to` stále uvádza starý), master neposiela žiadne zariadenia ani upozornenia na adresu `--report-to`: log raz
  povie `MSP relay stopped (other_msp): --report-to names <address>, but this master is paired with the MSP at <address>
  (the address in its link code)`, `relay_held` je `other_msp` a `relay_addresses` dáva `{report_to, paired}` a stránka
  MSP v konzole hovorí *Neposiela* a menuje obe adresy. Adresy sa porovnávajú podľa schémy, hostiteľa a portu, ako sú
  napísané (`https://msp.example` a `https://msp.example:443/` sú tá istá adresa; názov hostiteľa a jeho IP adresa nie, ani
  interný a verejný názov či dva porty). **Pri aktualizácii na 4.7.0** to zastaví aj master, ktorý vždy posielal tomu istému
  MSP pod iným zápisom než kód spojenia (napríklad `--report-to https://10.8.0.1:9000` cez VPN oproti kódu spojenia s
  `https://msp.example:9000`): `--report-to` musí používať tú istú adresu ako párovacie spojenie. Posielanie obnovíte
  spustením mastera s `--report-to` nastaveným na adresu spárovaného MSP presne tak, ako ju uvádza log a konzola, alebo
  spárovaním s MSP, ktorého menuje `--report-to` (nový kód spojenia vytvorený s `--url` nastavenou na adresu, ktorú
  zákazník dosiahne). Upozornenia vyvolané medzitým sa uchovajú: spárovanému MSP sa pošlú, keď ho `--report-to` pomenuje
  (spárovanie s iným MSP namiesto toho začína od toho okamihu, ako každé spárovanie po Odpojiť alebo Zrušiť spojenie).
  Spojenie spárované bez adresy (adresou je samotné `--report-to`) sa neporovnáva. Zdokumentované a overené testmi proti
  simulovanému MSP na loopbacku.
* **Zrušiť prepojenie** úplne zabudne MSP (jeho kľúč, uložený token, zoznam zablokovaných) aj ponuky pravidiel, ktoré poslal
  a na ktoré nikto neodpovedal. Spárovanie s iným spojením urobí to isté s ponukami starého spojenia: ponuka sa vždy len
  ukazuje a prijíma v spojení, ktoré ju poslalo.
* `denis run --no-msp-management` (alebo `DENIS_NO_MSP_MANAGEMENT=1`) vypne celú funkciu pre proces, nech konzola hovorí
  čokoľvek: tento master sa kvôli nej nikdy nepripája von (odmietne sa aj spárovanie) a konzola, ktorá patrí MSP, zákazníkom nikdy neslúži.
* **Stav** varuje, keď je spojenie zapnuté, ale tento uzol nie je aktívnym uzlom svojej dvojice, alebo keď tento master 10
  minút nedosiahol MSP.

### Vysoká dostupnosť

MSP vytáča a na jeho požiadavky odpovedá len vedúci uzol dvojice; záložný nikdy. Požiadavka, ktorá beží počas prepnutia,
zlyhá a technik ju zopakuje. Zákazník odmietne požiadavku podpísanú pred jeho štartom (kontrola opakovania); hodiny, ktoré
sa po štarte posunú dozadu (zariadenie bez hodín reálneho času, ktorým sa čas opravil neskoro), už nespôsobia, že by
odmietal čerstvé požiadavky po veľkosť opravy. Od 4.7.0 každá požiadavka na zmenu (čokoľvek okrem čítania), ktorú zákazník
prijal, zanechá v jeho databáze potvrdenku, ktorú zdieľajú oba uzly dvojice: tá istá požiadavka sa nevykoná druhýkrát po
reštarte ani potom, čo prevezme druhý uzol. Na požiadavku, ktorej potvrdenku nemožno zapísať, sa odpovie
`503 msp_receipt_unavailable` a nič sa nezmení; technik to skúsi znova.

Potvrdenka dokazuje, že požiadavka bola **prijatá**, nie že jej zmena bola **vykonaná**: zapíše sa pred spustením
požiadavky a zastavenie medzi nimi (alebo tesne po zmene) nezanechá záznam o výsledku. Opakovanie prijatej požiadavky sa
preto zodpovie `401` s `code: msp_frame_already_accepted` a `result: unknown`, nič nespustí a veta povie technikovi, aby si
u zákazníka prečítal súčasnú hodnotu a ak je zmena stále potrebná, poslal novú požiadavku (nová požiadavka má vlastné
číslo, takže sa vykoná). Každá potvrdenka, stará či nová, znamená „výsledok neznámy“; potvrdenka nenesie výsledok.

**Párovanie.** Pozvánka sa spotrebuje hneď, ako ju MSP prijme: ak sa odpoveď cestou stratí alebo sa spojenie potom nedá
uložiť, párovanie to povie a potrebujete od MSP novú pozvánku.

### Licencovanie

Master spojený s MSP nepotrebuje vlastnú licenciu, kým je licencia MSP platná: Nastavenia, Licencia ukazuje
**Licencované cez <MSP>**. Každých 15 minút (aj keď je úroveň Vypnuté) váš master pošle svojmu MSP číslo, koľko zariadení
bolo aktívnych za posledných 30 dní, a dostane späť podpísané vyhlásenie, že je pokrytý. O vašich zariadeniach sa nič iné
neposiela. Ak sa MSP nedá dosiahnuť, vyhlásenie platí 14 dní. Potom, alebo keď zrušíte spojenie, alebo keď MSP pokrytie
ukončí, sa konzola stane komunitnou edíciou s 30-dňovou skúšobnou dobou (zoznam zariadení sa počas nej neskracuje, banner
počíta dni), po ktorej je zoznam obmedzený na 100; detekcia pokračuje a vaše údaje zostávajú. Ak máte vlastnú licenciu,
použije sa a MSP vaše zariadenia nepočíta. Podrobnosti:
[Licencovanie](licensing.md#zákazníci-msp-pokrytí-licenciou-msp).

## Pre MSP

### Čo potrebujete

* Príjmový listener svojho mastera (`--ingest-listen`) dosiahnuteľný pre zákazníkov cez **HTTPS** (zákazník smie použiť
  obyčajné `http://` len s `--report-to-allow-plain-http`, pre testy a dôveryhodné tunely). Kód spojenia nesie jeho adresu.
* `--public-url https://denis.msp.example`: adresa vašej vlastnej konzoly a to, na čo sa viažu passkeys.
* **Portálovú doménu** s wildcard certifikátom a wildcard DNS záznamom, jednu adresu na zákazníka
  (`acme.portal.example`), smerujúcu na listener vašej konzoly. Pozri nasledujúcu časť.
* Operátorov (technikov) s **druhým faktorom** (autentifikačná aplikácia alebo passkey) pre **každého** operátora, ktorý
  otvára zákazníka, vrátane tých len na čítanie: otvorenie zákazníka a každá požiadavka po ňom potrebuje zaregistrovaný
  faktor a dôkaz v aktuálnej relácii. Vytvorte ich v *Nastavenia, MSP, Technici* (4.10.0, pozri nižšie) alebo cez
  `denis operator add`.

### Nastavenie tohto DENIS ako MSP (4.10.0)

*Nastavenia, MSP* začína kontrolným zoznamom toho, čo MSP potrebuje, v poradí, každý riadok *Hotovo*, *Treba urobiť*,
*Vyžaduje pozornosť* alebo *DENIS to nevie zistiť*, s jednou vetou o tom, čo urobiť: zapnutá vzdialená správa, riadiace
úložisko uchovávané na disku, druhý krok na vašom vlastnom účte, adresa, na ktorú sa zákazníci pripájajú (príjmový
listener: uložený v *Nastavenia, Zachytávanie* a uplatní sa pri ďalšom štarte; „uložené, ale zatiaľ nenačúva“ znamená,
že čaká reštart), že nezdieľa port konzoly, adresa tejto konzoly (`--public-url`), mená a dátum konca certifikátu, ktorý
predkladá samotný DENIS (porovnané s adresou konzoly a portálovou doménou), adresa vkladaná do pozvánok, doména portálu
(doména zdieľaná s konzolou sa nikdy neukáže ako hotová: funguje, ale je menej bezpečná), podpisový kľúč a technik s
druhým krokom. `--public-url` a `--no-msp-management` sú štartovacie voľby: DENIS povie, aký riadok nastaviť, a sám sa s
inými voľbami reštartovať nevie. Za reverzným proxy DENIS certifikát nepredkladá, preto povie, že to nevie zistiť.

*Otestovať teraz* kontroluje z tohto servera adresu v pozvánkach a adresu konzoly: preloží názov a, len keď názov
smeruje na adresu tohto počítača, nadviaže k nemu spojenie TLS a nič viac neposiela. Keď certifikát, ktorý odpovie, je
ten, ktorý podáva sám DENIS, riadok povie *dosiahnuté z tohto servera*; iný certifikát (proxy pred ním) alebo názov,
ktorý smeruje inde (router, NAT), je *DENIS to nevie zistiť*: DENIS nič neposiela mimo tohto počítača, preto otestujte zo
siete zákazníka. Testujú sa vždy len uložené adresy. (zdokumentované z kódu: samotest sa spúšťal proti dvom lokálnym
testovacím serverom, nie proti skutočnému nastaveniu MSP.)

DENIS nerobí: certifikát, DNS názvy, firewall a inštaláciu služby.

### Technici (4.10.0)

*Nastavenia, MSP, Technici* je miesto, kde administrátor konzoly inštalácie vytvára a mení technikov MSP, bez shellu a
bez reštartu: pridá technika (heslo sa vytvorí a ukáže **raz**), vyberie, ktorých zákazníkov smie otvárať a s akou rolou,
vypne ich alebo zapne, dá im nové heslo, odstráni ich druhé kroky (stratený telefón) a zmaže ich. *Pridať seba ako
technika* vyplní vaše vlastné meno: účet technika zostáva samostatnou identitou s vlastným heslom a druhým krokom,
pretože auditný záznam zákazníka, zoznam blokovaných a zoznam úloh na hostiteľovi menujú technika, nikdy váš účet
konzoly.

Kto to smie: administrátor celej inštalácie, prihlásený do vlastnej konzoly inštalácie svojím vlastným účtom (nie API
tokenom, nie administrátor lokality, nie technik pracujúci v konzole, nie konzola iného tenanta). Čo zmena potrebuje:

* Zmeny, ktoré niečo **dávajú** (nový technik, pridaný zákazník alebo zvýšená rola, zapnutie, nové heslo, odstránenie
  druhých krokov, zmazanie), potrebujú v tomto poradí: autentifikačnú aplikáciu nastavenú na vašom vlastnom účte, jej kód
  zadaný v tejto prihlasovacej relácii za posledných 10 minút (dialóg *Potvrďte, že ste to vy* si ho v prípade potreby
  vyžiada) a vaše heslo v tej istej požiadavke. Účet, ktorý sa prihlasuje cez jednotné prihlásenie alebo len passkey, dáva
  namiesto hesla prihlásenie z posledných 10 minút. Passkeys sa na tento dôkaz zatiaľ použiť nedajú: nastavte si
  autentifikačnú aplikáciu.
* Od 4.10.1 musí byť autentifikačná aplikácia aspoň deň stará na zmenu, ktorá niečo dáva (`msp_admin_factor_too_new`):
  kto prevzal reláciu alebo heslo, nemôže si nastaviť aplikáciu a hneď ju použiť. Prvý deň použite `denis operator` na
  hostiteľovi. Zmeny, ktoré berú, zmazanie technika a odstránenie zákazníka nečakajú.
* Zmeny, ktoré **uberajú** (vypnutie, odstránenie zákazníka alebo zníženie roly), nepotrebujú nič z toho: uberanie nikdy
  nie je ťažšie ako dávanie.
* Heslo technika sa ukazuje len cez HTTPS alebo na počítači, na ktorom DENIS beží, v jednej odpovedi, ktorú prehliadače
  neuchovávajú, a nikdy v auditnom zázname ani v oznámení. Nový technik nemá na vašej konzole **žiadnu** rolu, kým ju
  nevyberiete pod *Viac*, a nemôže otvoriť žiadneho zákazníka, kým si nenastaví druhý krok na stránke operátora.
* Nové heslo alebo odstránené druhé kroky hneď ukončia relácie technika. Vypnutie ho hneď odhlási.
* Posledný zapnutý technik, ktorý spravuje túto inštaláciu (rola administrátora na *tejto konzole*, potrebná pre zoznam
  zákazníkov na stránke operátora), sa nezmaže: najprv vytvorte ďalšieho alebo ho vypnite. Chráni to len pred preklepom;
  nie je to záruka (rolu možno najprv odobrať a nového technika môžete vytvoriť kedykoľvek).
* Každá zmena sa audituje ako `msp.technician.created`, `.access`, `.disabled`, `.enabled`, `.password_reset`,
  `.factors_reset` alebo `.deleted` pod vaším menom a každá zmena, ktorá niečo dáva, sa ohlási na každom kanáli
  notifikácií (`msp_technician_changed`), bez ohľadu na filtre kanála. Rovnako aj prístup udelený v konzole zo stránky
  zákazníka alebo pri pridávaní zákazníka; odobratie alebo zníženie prístupu nie.

* MSP, ktorý chce, aby hostiteľ zostal jediným koreňom dôvery, spustí DENIS s `--no-msp-console-admin` (alebo
  `DENIS_NO_MSP_CONSOLE_ADMIN=1`): každá zmena na tejto karte sa potom odmietne (`msp_console_admin_off`), zoznam sa
  stále dá čítať a Stav to hovorí (ako informáciu, nie ako varovanie: je to voľba hostiteľa). Z webu sa to nedá znova
  zapnúť. Odmietne tiež zmeny zákazníkov z konzoly (nižšie); stránka operátora dotknutá nie je.
* Čo to nedokáže zaručiť: administrátor, ktorý ešte nemá autentifikačnú aplikáciu, si ju môže nastaviť len s heslom a
  o deň neskôr vytvárať technikov. Stav takých administrátorov menuje, kým má inštalácia technikov (4.10.1), a DENIS
  nastavenie alebo vypnutie autentifikačnej aplikácie každého administrátora ohlási na každom kanáli notifikácií,
  takže cudzie nastavenie je hneď vidieť. Nastavte si vlastnú autentifikačnú aplikáciu hneď po inštalácii a v
  *Nastavenia, Bezpečnosť prihlásenia* vyžadujte pre administrátorov druhý krok. Vypnutie vlastnej autentifikačnej
  aplikácie potrebuje jej kód alebo obnovovací kód (alebo dôkaz o ňom v tejto prihlasovacej relácii), nikdy len heslo,
  aj na stránke *Používatelia*; bez nich ju odstráni iný administrátor alebo shell (`denis user reset-mfa`).
  Aplikácia, ktorú tento server už nedokáže otvoriť (stratil sa jej kľúč), sa vypne obnovovacím kódom, iným
  administrátorom alebo zo shellu. Odstránenie aplikácie administrátora na stránke *Používatelia* aj to, že sa z
  používateľa s aplikáciou urobí administrátor, sa tiež ohlasuje na každom kanáli.
* Technik vytvorený alebo s novým heslom si tu musí pri prvom prihlásení na stránke operátora zvoliť vlastné heslo
  (4.10.0): dovtedy každá trasa operátora okrem prihlásenia, odhlásenia a zmeny hesla odpovedá
  `operator_password_change_required` a nič (žiadny zákazník, žiadny tenant) sa nedá otvoriť. To isté platí od 4.10.1
  pre heslo z `denis operator add` a `denis operator reset-password`; účty vytvorené predtým sa na to nepýtajú. Zoznam
  *Technici* ukazuje, kto to ešte neurobil.

Zmena urobená cez `denis operator ...` za behu DENIS sa prejaví pri ďalšej požiadavke, bez reštartu (4.9.0: riadiace
úložisko `control.db` sa vytvorí pri prvom štarte).

### Kde sa podávajú konzoly zákazníkov: doména portálu

Konzola zákazníka spúšťa stránky, ktoré podáva vlastný master zákazníka. Ak sa niekto toho mastera zmocní, tieto stránky
bežia v prehliadači vášho technika. DENIS preto odporúča podávať konzoly zákazníkov na **samostatnej doméne**, oddelenej
od vašej vlastnej konzoly (`portal.example` vedľa `denis.example`), s:

* **wildcard certifikátom** pre `*.portal.example`. DENIS certifikáty nezískava. Buď dajte konzole certifikát, ktorého
  mená obsahujú vlastnú adresu konzoly aj `*.portal.example` (`--tls-cert` a `--tls-key`, alebo *Nastavenia,
  Prihlasovanie a zabezpečenie, Certifikát HTTPS*; vygenerovaná lokálna CA pokrýva len vlastné mená konzoly), alebo
  ukončujte TLS v reverznom proxy, ktoré drží
  wildcard certifikát a preposiela pôvodnú hlavičku `Host` (pozri
  [Nasadenie](deployment.md#bezpečný-prístup-k-rozhraniu-https-je-predvolene-zapnuté));
* **wildcard DNS záznamom** `*.portal.example` smerujúcim na tento listener;
* doménou nastavenou na stránke operátora v časti *Doména portálu*, alebo `denis msp portal --domain portal.example`.

Malý MSP môže namiesto toho použiť doménu vlastnej konzoly. DENIS potom žiada, aby ste riziko potvrdili
(`denis msp portal --allow-same-domain`, alebo zaškrtávacie políčko na stránke operátora), a ponechá ochranu, ktorá
zostáva: `__Host-` cookies viazané len na hostiteľa a na reláciu technika, prísnu content policy a žiadne zdieľanie
cookies. DENIS vždy odmietne adresu zákazníka, ktorá sa rovná adrese vašej konzoly alebo leží pod ňou, a odmietne adresu
na registrovateľnej doméne vašej konzoly, pokiaľ nie je nastavené potvrdenie (heuristika bez zoznamu verejných prípon).
Čomu žiadna hlavička na zdieľanej doméne nezabráni: nepriateľská stránka zákazníka môže nastaviť cookie pre zdieľanú
nadradenú doménu (cookie tossing). Od 4.10.0 sa session cookie konzoly a vlastná operátorská cookie technika za TLS
volajú `__Host-denis_session` a `__Host-denis_operator`, ktoré taká cookie nedokáže nastaviť, nahradiť ani zatieniť (na
obyčajnom HTTP si ponechávajú staré názvy a táto ochrana neplatí; [podrobnosti](security.md#session-cookie-4100)).
Samostatná doména je stále silnejšie nastavenie: ak môžete, použite ju.

### Pridanie zákazníka

**V konzole (4.4; 4.10.0: bez prihlásenia operátora).** *Nastavenia, MSP*, *Zákazníci MSP*. Od 4.10.0 to administrátor
konzoly inštalácie robí priamo reláciou konzoly, pri rovnakom dôkaze ako pri technikoch (autentifikačná aplikácia na
vašom účte, jej kód z posledných 10 minút, vaše heslo v tej istej požiadavke; dialóg *Potvrďte, že ste to vy* sa opýta na
to, čo chýba); panel prihlásenia operátora zmizol. Platia rovnaké pravidlá a rovnaké auditné akcie ako na stránke
operátora (`operator.msp.customer_add`, `.invite`, `.invite_revoke`, `.member_set`, `.customer_update`, `.customer_remove`,
`.defaults`, `.portal`, `.key_rotate`), s vaším menom konzoly ako aktérom a `"via": "console"` v detaile; pozvánka
vytvorená tu zaznamená `console:<your name>` ako toho, kto ju vytvoril. Z konzoly tiež nastavíte, kto smie zákazníka
otvoriť (*Technici*), pozastavíte ho alebo obnovíte, odstránite ho (napísaným menom), nastavíte doménu portálu a otočíte
podpisový kľúč. Starší kód spojenia, posielanie pravidiel a posielanie zoznamov zostávajú na stránke operátora.
`--no-msp-console-admin` odmietne aj tieto zmeny. Najprv nastavte adresu, na ktorú sa vaši zákazníci pripájajú, a ak váš
agentský listener používa súkromnú CA, jej SHA-256 a adresu tejto konzoly, ktorá certifikát zverejňuje na `/tls/ca.pem`
(*Adresy pre pozvánky*; idú do každej pozvánky). Konzola zákazníka certifikát z tejto adresy stiahne po zhode štyroch slov
a použije ho len vtedy, ak je jeho SHA-256 presne ten v pozvánke; párovanie a každé ďalšie spojenie sa potom kontrolujú
len proti tomuto certifikátu. Potom *Pridať zákazníka*: meno, vlastná adresa konzoly zákazníka (nepovinná: použije sa len
na vytvorenie odkazu), navrhovaná úroveň prístupu (predvolene *Iba na čítanie*), čo smiete posielať ako pravidlá a
technici, ktorí smú zákazníka otvoriť.

**Dialóg od 4.10.0.** *Pridať zákazníka* ukazuje tri polia: **meno** (jediné, ktoré musíte vyplniť), **prístup, ktorý
navrhujete** (*Iba na čítanie*) a **poznámka** len pre vás (zákazníkovi sa nikdy neposiela; *Poznámka* v riadku ju zmení).
Pod *Viac*: adresa konzoly zákazníka (pre odkaz, na ktorý môže kliknúť), zaškrtnutie *Tento zákazník prevádzkuje DENIS
starší než 4.6.2* (vytvorí kód `dml2.`; bez neho je kód `dml3.`), technici, ktorí ho smú otvoriť (nikto tu nie je
predvybraný; zoznam potom hovorí *Tohto zákazníka zatiaľ nesmie otvoriť žiadny technik*), pravidlá, ktoré smiete posielať,
id zákazníka, jeho adresa na portáli a relay id. Adresa, na ktorú sa zákazníci pripájajú, v dialógu nie je: pochádza z
*Adresy pre pozvánky*. Keď žiadna nie je uložená, *Pridať zákazníka* sa na ňu najprv opýta s predvyplneným návrhom
(hostiteľ verejnej adresy tejto konzoly a port, na ktorom DENIS počúva pre zákazníkov); ak je DENIS za NAT, skontrolujte
port, raz ju uložte (to isté potvrdenie) a dialóg sa otvorí. Výsledok sa ukáže raz: **štyri slová**, ktoré prečítate
zákazníkovi po telefóne (neposielajte ich s odkazom; ukazujú sa len teraz a nikde sa neuchovávajú, takže ak sa stratia,
vytvorte novú pozvánku), **odkaz**, **QR kód** a kód, platné **24 hodín** a na **jedno** použitie. Vytvorenie pozvánky
nemení nič, čo už funguje: zákazník, ktorý je už spojený, si ponechá spojenie, kým sa nepoužije nová pozvánka (požiada o
*replace*), a pozvánka, ktorá sa nikdy nepoužije, vyprší alebo sa odvolá, nechá všetko, ako bolo. Tabuľka zákazníkov
ukazuje pozvánku každého zákazníka (čakajúca, vypršaná, odvolaná), či je spárovaný a kedy bol naposledy videný, úroveň,
ktorú ohlásil, jeho licenciu (pokrytý, vlastná, nepokrytý) a jeho aktívne zariadenia (len čísla). *Nová pozvánka* odvolá
čakajúcu a vytvorí novú; *Odvolať pozvánku* ju hneď ukončí. Stránka operátora funguje ako predtým.

**Čakanie na zákazníka (4.10.0).** Pozvánka zostáva otvorená v paneli: *1* odkaz (s *Kopírovať* a QR kódom), *2* štyri
slová na prečítanie po telefóne, *3* riadok čakania, ktorý sa pýta každých 5 sekúnd, kým je panel otvorený a stránka
viditeľná: *Čaká sa na zákazníka, zostáva 23 h. Vyskúšané nesprávne slová: 0 z 5*. Sám sa zmení na *Spárované o 14:12 z
203.0.113.7. Čaká sa na prvé spojenie*, potom *Spárované o 14:12 z 203.0.113.7. Vybraná úroveň: Iba na čítanie.
Spárované a pripojené. Čaká sa na prvé zariadenia a upozornenia* a prestane sledovať pri *Spárované. Zariadenia a
upozornenia prichádzajú: posledná kópia 14:13*. Končí sa vetou *Niekto päťkrát vyskúšal nesprávne slová. Táto pozvánka sa
skončila: vytvorte novú a odkaz pošlite inou cestou* alebo *Pozvánka vypršala*. *Spárované* pochádza len z vlastných
záznamov MSP (pozvánka bola použitá a DENIS zákazníka sa potom pripojil), nikdy z toho, čo hlási zákazník. Štyri slová
zmiznú zo stránky, keď sa pozvánka nárokuje alebo skončí a keď sa panel zavrie. Adresa za *z* je tá, odkiaľ listener
tohto DENIS videl nárok prísť: za reverzným proxy je to adresa proxy a nikdy to nie je dôkaz, kto sa spároval.

**Vždy jeden odkaz, hotová správa a jeden príkaz (4.10.0).** Keď má táto konzola verejnú https adresu (`--public-url`),
každá pozvánka má aj odkaz na **pripájaciu stránku** tejto konzoly, `https://<your console>/join#<code>`; panel ju ukáže
ako odkaz, keď ste nezadali adresu vlastnej konzoly zákazníka, a QR kód ju obsahuje. Kód je v časti za `#`, ktorú
prehliadač neposiela žiadnemu serveru, ani vášmu. Pripájacia stránka nevyžaduje prihlásenie a nedrží žiadne údaje vašej
inštalácie: veľkým písmom ukazuje adresu vašej konzoly (zákazník vidí v adresnom riadku *vašu* doménu skôr, než niečo
urobí, čo je jediná kontrola, ktorá pomáha proti falošnej pozvánke), *Kopírovať kód* s tromi kliknutiami na vloženie
(Nastavenia, správa MSP) a jedno pole *Adresa vášho DENIS*, ktoré otvorí `https://<what they typed>/#join=<code>`. Nič iné
neurčuje, kam smeruje: žiadna časť vlastnej adresy stránky, žiadny dotaz ani hlavička, takže stránka nemôže nikoho poslať
inam. Stránka neurobí vôbec žiadnu požiadavku (jej content policy hovorí `connect-src 'none'` a `form-action 'none'`),
neposiela referrer a nemá vložený skript; podáva sa len na vašej konzole, nikdy na portálovej adrese zákazníka, a kanál MSP
ju nikdy nesmie volať. *Kopírovať správu* skopíruje hotový text pre administrátora zákazníka: čo urobiť (otvoriť odkaz
alebo vložiť kód) a dokedy; nikdy neobsahuje štyri slová. Pre zákazníka, ktorý má len shell, *Pre zákazníka bez konzoly*
obsahuje jeden príkaz, `DENIS_LINK_CODE='<code>' denis msp-link connect --level read --phrase "<the four words>"`, s
úrovňou, ktorú ste navrhli; štyri slová v ňom nie sú, zákazník ich napíše namiesto zástupného textu.

**Čo hovorí zoznam zákazníkov (4.10.0).** Jedna veta na zákazníka, len z vašich vlastných záznamov (pozvánka, kedy sa
zákazník naposledy pripojil, kedy naposledy dorazili jeho zariadenia a upozornenia); prehľad ju nesie ako `state`:

| `state` | Veta |
|---|---|
| `invitation_pending` | Čaká sa na zákazníka (zostáva 23 h). Vyskúšané nesprávne slová: 0 z 5. |
| `paired_not_connected` | Spárované o 14:12 z 203.0.113.7. Čaká sa na prvé spojenie. |
| `waiting_first_data` | Spárované a pripojené. Čaká sa na prvé zariadenia a upozornenia (prvé 3 minúty po spárovaní). |
| `no_data` | Spárované a pripojené, ale žiadne zariadenia ani upozornenia neprichádzajú. Konzola zákazníka povie prečo v Nastavenia, správa MSP (zrkadlo môže byť vypnuté alebo obmedzené na niektoré lokality). |
| `older_customer` | Spárované a pripojené. Žiadne zariadenia ani upozornenia: zákazník prevádzkuje DENIS starší než 4.10.0, kde sa zrkadlo nastavuje ručne na jeho hostiteľovi (`--report-to`). |
| `receiving` | Spárované. Zariadenia a upozornenia prichádzajú: posledná kópia 14:27. |
| `stale` | Pripojené, ale posledné zariadenia a upozornenia sú staršie než 15 minút. |
| `waiting_first_data`, `no_data`, `older_customer`, `receiving` alebo `stale`, bez spojenia 10 minút | Spárované, ale bez spojenia od 14:27. Overte, že DENIS zákazníka beží a dosiahne na vás. (4.10.1, v konzole; `state` si ponechá svoju hodnotu, hovoria to `online` a `last_poll_at`) |
| `invitation_wrong_words`, `invitation_expired`, `invitation_revoked` | Pozvánka sa skončila (päť nesprávnych slov, vypršala, odvolaná). |
| `suspended`, `not_paired` | Pozastavili ste ho; nikdy nebol pozvaný ani pripojený. |

**Čo hovorí zákazník (4.10.0).** Zákazník na 4.10.0 alebo novšej tiež v každom kole svojho spojenia hovorí, čo robí jeho
zrkadlo (stav a dôvod z jeho vlastných Nastavení, správa MSP: vypnuté, čaká, posiela, zadržané alebo zlyháva, s dôvodom,
napríklad vypnuté alebo obmedzené na niektoré lokality). Kde zariadenia a upozornenia chýbajú alebo sú staré
(`waiting_first_data`, `no_data`, `stale`), veta to doplní, vždy s označením: *Zákazník hovorí: zrkadlo vypnuté
(vypnutím)*. Je to len na zobrazenie: nikdy nerozhoduje o stave, ktorý pochádza z vašich vlastných záznamov, a zákazník
tam môže povedať čokoľvek. Uchováva sa v pamäti bežiaceho programu (`customer_says` v prehľade), takže po reštarte sa
vráti s ďalším spojením zákazníka; starší zákazník nič nehovorí a starší MSP to ignoruje.

Riadok, ktorého zákazníka nesmie nikto otvoriť, hovorí *Tohto zákazníka zatiaľ nesmie otvoriť žiadny technik*. 3 a 15
minút sú najlepšie odhady. Zo shellu: `denis msp customer list` má stĺpce *INVITATION*, *MIRROR LAST* a *STATE* (a *LAST
POLL*, kedy sa naposledy pripojil) a `denis msp customer status acme` vypíše vetu so záznamami, o ktoré sa opiera (kedy a
odkiaľ sa spároval, posledný dopyt, posledná kópia, verzia, poznámka).

![Nastavenia, zákazníci MSP: zákazníci, ich stav, úroveň, ktorú ohlásili, a aktívne zariadenia, ktoré každý hlási](../../docs/img/msp-customers.png)

![Dialóg Pridať zákazníka](../../docs/img/msp-add-customer.png)

![Pozvánka, ukázaná raz: štyri slová na prečítanie po telefóne, odkaz a kód](../../docs/img/msp-invitation.png)

Zo shellu s rovnakým účinkom:

```
denis msp defaults set --ingest-url https://msp.example:9000 [--ca-sha256 <hex> --ca-url https://msp.example:8443]
denis msp defaults show
denis msp customer add acme --name "Acme" --host acme.portal.example
denis msp customer invite acme [--replace] [--address https://denis.acme.example:8443] [--code dml3|dml2]
denis msp customer list
denis msp customer status acme
```

`denis msp defaults set` (4.10.0) ukladá rovnaké tri *Adresy pre pozvánky* ako konzola, s rovnakými pravidlami (len https,
súkromná CA potrebuje adresu, ktorá ju zverejňuje); `--url` a `--ca-sha256` pri `customer add` a `customer invite` ich
stále pre jednu pozvánku prebijú.

**Mená portálu (4.10.1).** Meno portálu, ktoré mal zákazník, kým bol pripojený, sa nikdy nedá inému zákazníkovi,
tenantovi ani vašej vlastnej konzole, ani po odstránení zákazníka (`portal_name_used`): jeho stránky pod tým menom
bežali v prehliadačoch vašich technikov. Ten istý zákazník si môže svoje meno vziať späť; zákazník, ktorý sa odstráni
a pridá znova, je nový a potrebuje nové meno. Meno zákazníka, ktorý sa nikdy nepripojil, je znova voľné.

`customer add` od 4.11.0 vytvorí pozvánku sám (`--invite` sa stále prijíma a nič nemení). Predtým vypísal starší kód
spojenia `dml1.`, pokiaľ nebolo zadané `--invite`: skript, ktorý číta jeho výstup, teraz nájde kód `dml3.` a štyri
slová. Ak už zákazník posiela cez `--report-to` a znova použijete jeho relay id, ten token sa nahradí, keď zákazník
pozvánku prijme; dajte namiesto toho spojeniu správy vlastné id (`--relay-id acme-link`), aby fungovalo oboje.

Oba vypíšu štyri slová, dlhý odtlačok, kód (a odkaz, keď je zadané `--address`).

**Ktorý kód (4.6.2; 4.10.0).** Pozvánka je kód `dml3.`, ktorého štyri slová pokrývajú aj adresu v ňom, takže zákazník ju
nemusí porovnávať. Od 4.10.0 to platí aj vtedy, keď verzia zákazníka nie je známa (nový zákazník alebo taký, ktorý sa
nikdy nepripojil); predtým taký zákazník dostal `dml2.`. Zákazník, ktorý ohlásil DENIS starší než 4.6.2, dostane kód
`dml2.` sám; pre nového zákazníka, o ktorom viete, že beží na 4.4 až 4.6.1, zaškrtnite *Tento zákazník prevádzkuje DENIS
starší než 4.6.2* (`--code dml2`): potom zákazníkovi prečítajte aj adresu (pozvánka ju ukazuje). Starší DENIS, ktorý
dostane kód `dml3.`, povie, že kód nie je platný, alebo ho z odkazu nezachytí. V API si `code: "auto"` ponecháva názov;
zmenil sa len jeho význam pre neznámu verziu. Kód `dml2.` sa odmietne pre zákazníka, ktorý vie overiť `dml3.`
(`dml3_required`). Tabuľka zákazníkov ukazuje verziu poslednej pozvánky každého zákazníka.

**Starší kód** je iba pre zákazníka s DENIS 4.10 alebo starším: od 4.11.0 sa zákazník páruje pozvánkou (`dml3.`) a
tento kód odmietne. Na stránke operátora (`/operator.html`), ako administrátor predvoleného tenanta s druhým faktorom
potvrdeným v posledných 10 minútach: *Spravovať vašich zákazníkov, Pridať zákazníka* (shell od 4.11.0 vytvára iba
pozvánky). Ukáže **kód spojenia** raz a **odtlačok kľúča**. Kód dajte administrátorovi zákazníka (obsahuje tajomstvo)
a **odtlačok mu prečítajte po telefóne alebo osobne**: porovná ho pred spárovaním. Tento kód nevie uviesť súkromnú CA:
na to použite pozvánku (`dml2.` alebo `dml3.`). Ak už zákazník posiela cez `--report-to` a znova použijete jeho relay
id, nový kód sa nevytvorí (jeho token zostáva); dajte namiesto toho spojeniu správy vlastné id (`acme-link`), aby si
relay aj kanál ponechali svoj token.

Potom dajte každému technikovi u zákazníka rolu (`denis msp customer grant alex acme editor`, alebo *Kto ho smie otvoriť*
na stránke operátora): `viewer`, `editor` alebo `admin`. Rola len zužuje to, čo zákazník udelil.

### Vaša licencia pokrýva vašich zákazníkov

Každá licencia môže slúžiť ako licencia MSP; samostatná edícia neexistuje. Mastery vašich zákazníkov, ktoré sú s vami
spojené, pokrýva vaša licencia (vlastnú nepotrebujú) a ich aktívne zariadenia sa pripočítavajú do vášho fondu: vaše
vlastné aktívne zariadenia, ohlásené čísla vašich pokrytých zákazníkov (len čísla: žiadne údaje o zariadeniach) a čísla
vašich tenantov. Číslo každého zákazníka je na stránke operátora v časti *Zákazníci* s tým, či je pokrytý, má vlastnú
licenciu (potom vo vašom fonde nie je) alebo pokrytý nie je. Zrkadlo zákazníka (`--report-to`) sa počíta ako väčšie z
ohláseného čísla a vlastného počtu zrkadla a nie je súčasťou vášho zoznamu. Nad limit sa skracuje len váš vlastný zoznam
(nikdy pod 100 zariadení); zákazníkov to nikdy nezasiahne. MSP s komunitnou edíciou nemôže pokrývať zákazníkov. Pozri
[Licencovanie](licensing.md#zákazníci-msp-pokrytí-licenciou-msp).

### Otvorenie zákazníka

Technik sa prihlási na vašej konzole (`/operator.html`) heslom a druhým faktorom, vidí zákazníkov, ktorých smie otvoriť
(stav online, verzia, úroveň, ktorú zákazník naposledy ohlásil: len na zobrazenie) a stlačí **Otvoriť**. DENIS odovzdá
prehliadaču jednorazovú adresu na portálovom hostiteľovi zákazníka (platnú 60 sekúnd). Táto adresa najprv ukáže stránku,
ktorá hovorí „You are opening the customer as the technician“, a čaká na jedno kliknutie v tom istom prehliadači (takže
odkaz poslaný kolegovi ani podvrhnutá požiadavka z inej stránky nikoho neprihlási). Kliknutie nastaví `__Host-` cookie
a ukáže konzolu zákazníka. Banner menuje technika a MSP.

Ak master zákazníka nie je pripojený, technik vidí stránku, ktorá hovorí, kedy bol naposledy pripojený, s odkazom na
zrkadlené zariadenia a upozornenia (len na čítanie). Nič sa neradí do frontu.

**Dve karty.** Karta konzoly pracuje v zákazníkovi, pre ktorého bola otvorená. Ak technik vyberie v inej karte iného
zákazníka, ďalšia požiadavka prvej karty (aj čítanie) sa odmietne s `409 tenant_switched`: jej dialógy sa zavrú,
obnovovanie sa zastaví a banner ponúkne, že ju znova načíta do práve vybraného zákazníka. Nič, čo ešte mala na
obrazovke, sa k inému zákazníkovi nedostane. Keď technik už nepracuje v žiadnom zákazníkovi (odhlásil sa alebo sa v
inej karte vrátil na zoznam zákazníkov, relácia vypršala, prístup mu bol odobratý), karta sa odmietne s `409
tenant_not_open` a nikdy nedostane odpoveď z vlastných údajov MSP; karta vlastnej konzoly MSP sa rovnako odmietne
(`409 tenant_switched`), keď sa v inej karte vyberie zákazník. (Klient, ktorý neposiela zákazníka karty, napríklad
skript, funguje ako predtým.)

### Zvýšenie overenia (step-up)

Požiadavky tried Admin a Enforce (používatelia, tokeny, reštart, aktualizácia, vynucovanie, noví administrátori)
potrebujú dôkaz druhého faktora z posledných 10 minút. Keď je zastaraný, konzola zákazníka ukáže *Potvrďte na konzole
svojho MSP* a otvorí step-up stránku vašej konzoly (`/operator.html#stepup=<customer>`) vo vlastnom okne, kde sa
skontroluje kód autentifikačnej aplikácie alebo passkey. Passkeys preto fungujú: obrad beží na vlastnej adrese vašej
konzoly, nikdy na adrese portálu. Dôkaz žije v pamäti: po reštarte technik dokazuje znova.

### Kľúče, pozastavenie, odstránenie

* `denis msp key rotate` (alebo stránka operátora) vytvorí nový podpisový kľúč. Zákazníci ho do 7 dní prevezmú sami
  (starý kľúč podpíše oznámenie o novom). `--revoke-old` starý kľúč hneď zmaže: každý zákazník sa musí spárovať znova s
  novým kódom. Použite to, ak kľúč mohol uniknúť.
* *Pozastaviť* (`denis msp customer suspend acme`) zastaví kanál zákazníka a odmietne ho otvárať. Od 4.10.0 odmietne aj
  zrkadlo zákazníka: `POST /api/v1/msp-sync` odpovedá 403 s kódom `customer_suspended` a konzola zákazníka hovorí
  *Zrkadlo: zlyháva. MSP odmietol tento DENIS*. Po *Obnoviť* sa kópie znova prijímajú. Zrkadlo posielané s relay tokenom,
  ktorý nepatrí vzdialenému zákazníkovi (`--report-to` bez spárovania), dotknuté nie je. *Odstrániť* ho zabudne a s
  `--revoke-token` ukončí aj jeho zrkadlo.
* Technik, ktorý stratil telefón: `denis operator reset-factors <name>`.

### Čo MSP posiela a čo sa vracia

Metóda, cesta a dotaz, štyri hlavičky (`content-type`, `accept`, `accept-language`, `if-none-match`) a telo, podpísané
kľúčom spojenia MSP spolu s identitou a rolou technika a časom jeho posledného dôkazu druhého faktora. Cookies
prehliadača a hlavičky `Authorization` nikdy neprechádzajú. Čo sa vracia: stav, telo a najviac šesť hlavičiek
(`content-type`, `content-disposition`, `etag`, `cache-control`, `content-language` a od 4.7.0 `x-denis-next`, ktorá
menuje ďalšiu stránku stránkovaného zoznamu, napríklad zistení skenera). `Set-Cookie`, presmerovania a vlastné
bezpečnostné hlavičky zákazníka sa zahadzujú; MSP pridáva vlastné (content policy, ktorá stránke dovolí hovoriť len so
svojou portálovou adresou, žiadne vkladanie do rámov, žiadny referrer, `nosniff`, izolácia rovnakého pôvodu; svoju
adresu uvádza iba vlastná stránka portálu, ktorá sa pýta pred otvorením zákazníka, a to samotnému portálu).

Zmene, ktorá do 30 sekúnd od zákazníka nedostane odpoveď, sa odpovie `504 customer_timeout` s `may_have_committed:
true` a „The change may have been carried out: look before you try again“: mohla sa vykonať a opakovanie je nová
požiadavka, ktorá ju vykoná znova. Požiadavke, ktorej obsluha u zákazníka zlyhá, sa odpovie `500 customer_error`;
kanál zákazníka pokračuje. Keď zákazník zmenu prijal a jeho odpoveď sa nikdy nevrátila (spojenie sa prerušilo alebo to
trvalo dlhšie, než MSP čaká), konzola MSP odpovie rovnako: kód chyby, `may_have_committed: true` a `rid`, id
požiadavky, ktoré majú oba auditné záznamy (4.10.1). To isté platí pre poslanie pravidiel alebo zoznamov, ktoré
nedostane odpoveď včas.

Limity: 2 MiB tela požiadavky, 16 MiB odpovede, 40 sekúnd na požiadavku, 32 požiadaviek naraz na zákazníka. Na
technika a zákazníka: trvale 20 požiadaviek za sekundu, 2 zápisy za sekundu a päťminútová pauza po 30 odmietnutiach od
zákazníka. U zákazníka: 60 zápisov a 20 požiadaviek Admin alebo Enforce za minútu. Každá zmena (`POST`, `PUT`,
`PATCH`, `DELETE`) sa zapíše do auditného záznamu MSP s technikom, zákazníkom, id požiadavky a stavom, nikdy s telami
ani dotazmi. Odmietnutá požiadavka prihláseného technika sa zapíše s dôvodom, najviac raz za minútu na dôvod a
zákazníka (bez prístupu, zákazník pozastavený, chýba druhý krok, priveľa požiadaviek, príliš veľká, použitý alebo
cudzí otvárací odkaz); požiadavka bez relácie nikoho nemenuje a nezapisuje sa. Čítania sa počítajú a sumarizujú päť
minút po prvom z nich a keď technik odíde; reštart DENIS u MSP stratí počet najviac za týchto päť minút.

## Ako sa posudzuje požiadavka

Rozhoduje vlastná konzola zákazníka, ktorá si nastavenia spojenia číta pri každej požiadavke znova (nie je tam cache,
takže núdzový vypínač platí od ďalšej požiadavky). V poradí: prepínač procesu, spojenie a jeho úroveň, zablokovaní
technici, trieda trasy (každá trasa ju má; trasa bez nej sa odmietne), rola technika, vek step-up pre Admin a Enforce,
zaškrtnuté políčka pre Enforce, limity rýchlosti, nedotknuteľní administrátori, spoluschvaľovanie. Potom požiadavka beží
cez vlastné obsluhy konzoly ako používateľ `msp:<MSP>:<technician>`, pod každou kontrolou, pod ktorou je miestny
používateľ. Vzdialená požiadavka sa nikdy nepovažuje za prichádzajúcu z miestneho počítača.

## Čo nie je možné

* Podpis dokazuje, že master MSP tvrdil identitu technika, nie že konkrétny človek sedel za klávesnicou. Váš auditný
  záznam dokazuje, že to žiadal MSP.
* Zákazníka, ktorý je offline, nemožno meniť a požiadavky sa neradia do frontu.
* Konzoly zákazníkov sa nevnárajú: MSP nemôže spravovať zákazníka, ktorý je sám vzdialeným zákazníkom MSP, a reťazec
  predajcov nie je postavený.
* Veľké nahrávania (nad 2 MiB) sa odmietajú: urobte ich vo vlastnej konzole zákazníka. Jedinou výnimkou je, od 4.11.0
  na oboch stranách, [konfiguračný súbor](config-files.md) do 8 MB (8 MiB), pre jedného zákazníka vždy iba jeden
  naraz; pri staršom zákazníkovi sa odmietne s `413` a `code` `upload_needs_newer_customer`.
* Jeden MSP na zákazníka a len predvolený tenant zákazníka.
* Asistenti AI (MCP, experimentálny) nikdy nejdú cez kanál správy. Vlastný administrátor zákazníka zapne MCP a vytvorí
  token asistenta v konzole zákazníka; asistent číta jedného zákazníka na konverzáciu s tokenom tohto zákazníka. Technik
  smie čítať nastavenia MCP, vypísať a skontrolovať súbory volaní a MCP vypnúť (úroveň Admin), nikdy ho zapnúť ani
  exportovať súbory ([Asistenti AI (MCP)](mcp.md)).
* Jednoklikové „Povoliť správu“ z návrhu pre zákazníka, ktorý už posiela cez `--report-to`, postavené nie je: taký
  zákazník sa páruje novým kódom spojenia ako každý iný.

## Verzie

Zákazník podáva vlastnú konzolu a beží na vlastnom API, takže MSP nepotrebuje poznať trasy zákazníka: novší MSP a starší
zákazník 4.1 (alebo naopak) jednoducho fungujú. Verzuje sa len protokol kanála (rozumie sa tejto a predchádzajúcej
verzii). Zákazník starší než 4.1 správu nemá a naďalej posiela do zrkadla.

## Bezpečnostné poznámky

* **Mená portálu** (4.10.1). Konzola podávaná na adrese portálu nemôže nainštalovať service worker a prehliadaču sa
  povie, aby zabudol, čo stránka uložila, keď technik odíde alebo sa relácia skončí. Dajte každému zákazníkovi vlastné
  meno portálu a meno odstráneného zákazníka nepoužite pre iného. Heslo MSP sa na adrese portálu nikdy nepíše.
* Od 4.10.1 patria značka a logo zákazníka, jeho licencia, nastavenia sondovania služieb a aktualizácie agentov do
  triedy Admin: spojenie na ne potrebuje úroveň Plný prístup.
* Počet požiadaviek, ktoré smie jedno spojenie správy priniesť za minútu, je obmedzený, od 4.10.1 aj pri čítaní (`429`, `code` `msp_rate_limited`).
* Kanál iniciuje zákazník, podpisuje ho MSP (Ed25519) s oknom proti opakovaniu dve minúty, množinou nonce, hashom tela a
  id spojenia, ktoré sa musí zhodovať. Rámec, ktorý niečo z toho nesplní, sa nikdy nevykoná. Požiadavka na zmenu
  potrebuje aj svoju potvrdenku v databáze zákazníka (uchovávanú hodinu), takže sa prijme raz, aj cez reštart a zmenu
  aktívneho uzla (potvrdenka dokazuje prijatie, nie že zmena bola vykonaná: pozri Vysoká dostupnosť).
* Každá trasa konzoly zákazníka má triedu (Read, Configure, Admin, Enforce alebo Never); test úplnosti zhodí build, keď ju
  nejaká trasa nemá, a trasa bez nej sa za behu odmietne.
* Zapečatené tajomstvá zákazníka nikdy neopustia: žiadne API ich nevracia. Uložené [konfiguračné
  súbory](config-files.md) zákazníka opustia, keď si niektorý stiahne technik s plným prístupom: každé stiahnutie
  potrebuje druhý faktor z posledných 10 minút a je v auditnom zázname zákazníka skôr, než sa súbor odošle.
* Ak sa niekto zmocní mastera MSP, môže útočník u každého zákazníka robiť, čo ten zákazník dovolil, kým je online a v
  rámci limitov rýchlosti, a každý čin sa objaví v auditnom zázname a bannere zákazníka. Zákazník sa môže lokálne odpojiť a
  zotaviť, pretože jeho administrátorov, pravidlá prihlásenia, auditný záznam a zálohy nemožno vzdialene zasiahnuť.
* Ak sa niekto zmocní mastera zákazníka, môže MSP klamať (ako mohol vždy) a podávať technikovi nepriateľské stránky, čo
  obmedzuje samostatná doména portálu, `__Host-` cookies a content policy proxy.

Pozri aj [Bezpečnosť](security.md#správa-msp) a [Nasadenie](deployment.md#msp-vzdialená-správa-vlastného-mastera-zákazníka).

## Príkazy

| Príkaz | Kde | Čo |
| --- | --- | --- |
| `denis msp customer add\|list\|remove\|set-hosts\|suspend\|resume\|grant\|revoke` | MSP | Zákazníci, ich adresy a kto ich smie otvárať |
| `denis msp key rotate [--revoke-old]` · `denis msp key show` | MSP | Podpisový kľúč a odtlačok, ktorý zákazníci porovnávajú |
| `denis msp coverage [--set FILE \| --clear]` | MSP | Certifikát dodávateľa, že vaša licencia pokrýva vašich zákazníkov ([Licencovanie](licensing.md#zákazníci-msp-pokrytí-licenciou-msp), 4.10.1) |
| `denis msp portal [--domain D \| --clear] [--allow-same-domain \| --no-same-domain]` | MSP | Kde sa podávajú konzoly zákazníkov |
| `denis operator reset-factors <name>` | MSP | Odstrániť druhé faktory operátora |
| `denis operator require-factor [on\|off]` | MSP | Žiadať od každého operátora druhý faktor, aj v tenantoch tejto inštalácie (4.10.1) |
| `denis msp-link connect\|off\|status` | zákazník | Párovanie zo shellu (`--mirror on\|off`, od 4.10.1 predvolene vypnuté), núdzový vypínač, stav |
| `denis msp-link mirror on\|off` | zákazník | Zrkadlo zariadení a upozornení u MSP (4.10.0) |
| `denis run --no-msp-management` · `DENIS_NO_MSP_MANAGEMENT=1` | ktorýkoľvek | Vypnúť funkciu pre proces |

<!-- source-sha256: c8414c2dcee76c91b4121d03d2de85eea9993e332e715fcf0d68c07f0cabf5a8 -->
