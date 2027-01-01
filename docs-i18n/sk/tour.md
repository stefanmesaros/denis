# Konzola, karta po karte

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/tour.md).*

Všetko, čo DENIS ukazuje alebo robí, v poradí, v akom sa s tým stretnete. Karty, ktoré vidí len správca, sú označené.
Adresy ako `#rules` alebo `#device/12` si môžete uložiť do záložiek alebo vložiť do správy.
Malé okrúhle **i** za nadpisom, popisom alebo zaškrtávacím políčkom otvorí krátke vysvetlenie priamo pod ním (kliknutie, Enter alebo
medzerník); Escape alebo druhé kliknutie ho zatvorí a otvorenie iného zatvorí prvé. Ak je čo dodať, vysvetlenie
končí odkazom *Viac v dokumentácii*.

## Sprievodca nastavením (prvé spustenie)

Pre správcu je **Sprievodca nastavením** prvou položkou ponuky, kým ho niekto neoznačí ako hotového (od 4.6.0 je to jedna stránka:
rýchly štart a kontrolný zoznam sprievodcu nastavením zo starších verzií spolu). Na novej inštalácii sa pýta, odkiaľ má DENIS
získať vašu sieť (kontrolér alebo firewall, ktorý číta, vlastná sieť tohto počítača, zrkadlový port, vzorové údaje),
dokáže čítať kontrolér pomocou kľúča len na čítanie, nastaví jednu e-mailovú adresu s voliteľným **týždenným súhrnom** (len v angličtine,
počty bez adries) a zobrazí jeden kontrolný zoznam prvých krokov (beží zachytávanie, zoznam zariadení, niekto dostáva
upozornenia, jeden switch len na čítanie s počítadlami prevádzky a chýb, prvé vyšetrovanie), pričom každý je hotový, treba ho urobiť alebo je preskočený,
a potom prvý pohľad: zariadenia, neznáme zariadenia, čo DENIS nevidí a čo je zapnuté a vypnuté. **Označiť sprievodcu nastavením ako
hotového** ho odstráni z ponuky; vráti ho *Nastavenia → Systém → Sprievodca nastavením → Otvoriť sprievodcu nastavením*. Podrobnosti:
[Rýchly štart](quickstart.md#2a-sprievodca-nastavením-váš-prvý-pohľad-na-sieť).

Dve novinky verzie 4.6.0, s ktorými sa môžete stretnúť: zoznam **Vyžaduje pozornosť** na Prehľade (vrátane značiek
[stavu portov](switches.md#na-prehľade-a-na-stránke-stav), experimentálne) a, keď je nastavený [RADIUS accounting](radius-accounting.md) (experimentálne),
**Sieťové prihlásenia** v okne zariadenia (časť Sieť) a stránka *Sieť → Prihlásenia*.

## MSP pohľad (voliteľné)

Predvolene vypnutý. Správca ho zapne v **Nastavenia → Vzhľad → MSP pohľad** pri inštaláciách, ktoré
spravujú viac než niekoľko lokalít: MSP s viacerými zákazníkmi alebo jedna firma s viacerými
pobočkami. Jeden riadok na lokalitu (miestna sieť a každý vzdialený agent, ktorého vidíte, s ohľadom na
váš vlastný prístup k lokalitám): stav pripojenia, počet zariadení, otvorené upozornenia podľa závažnosti, čas poslednej správy. Kliknutím na
riadok otvoríte zariadenia danej lokality.

## Hlavička

Názov produktu a logo (vaše, pozri [Branding](branding.md)), stavový štítok (bodka a „sweep 3m ago“ alebo
„sweeping…“, s čipom „export ok“ / „export FAILING“, ak je nastavený export; po prejdení myšou uvidíte celú
vetu (režim, sieť, zariadenia, posledný sweep, stav exportov), ktorá je aj na stránke [Stav](#stav)),
výber **jazyka**, tlačidlo **farebného motívu** (auto / deň / noc), vaše meno (kliknutím otvoríte [Môj účet](#môj-účet)),
**Pomocník** (táto dokumentácia, s vyhľadávacím poľom na každej stránke: stlačte `/`, pozri [Prehľad](index.md)), **Odhlásiť sa** a **Skenovať teraz** (okamžitý sweep a sken portov; v pasívnom režime vypnuté).
**Nájsť zariadenie** je pole v hlavičke každej stránky (na úzkej obrazovke tlačidlo s lupou; stlačením `/` sa naň dostanete,
keď práve nepíšete do iného poľa). Hľadá len zariadenia podľa názvu, názvu hostiteľa, ľubovoľnej adresy alebo hardvérovej adresy
(hardvérovú adresu možno napísať s dvojbodkami aj bez nich, na veľkosti písmen nezáleží; od štyroch číslic) a zobrazí osem najlepších
zhôd s typom, adresou, hardvérovou adresou a bodkou online: najprv presná adresa, potom názvy začínajúce tým,
čo ste napísali, a potom ostatné. Šípkami sa pohybujete, **Enter** alebo kliknutie otvorí zariadenie vo veľkom okne a posledný
riadok, *Zobraziť všetkých N v Zariadeniach*, otvorí stránku Zariadenia s vyplneným hľadaním. **Escape** zatvorí zoznam, potom
vyprázdni pole. Vidíte len zariadenia lokalít, ktoré smiete vidieť. Prehľadáva zoznam, ktorý konzola už
načítala, takže počas písania od servera nič nežiada.
**Spýtať sa DENIS** sa zobrazí vedľa *Skenovať teraz*, keď je táto funkcia AI zapnutá ([Nastavenia → Funkcie AI](#nastavenia-správcovia)):
plávajúce pole na otázky, ktoré zostane otvorené, kým prechádzate medzi stránkami. Robí päť vecí, pričom každú zodpovedá z
vlastných skutočných údajov alebo skutočnej dokumentácie DENIS, nikdy z toho, čo model už „vie“ o sieťach vo všeobecnosti:

* **Hľadá v nedávnych upozorneniach.** *„Boli dnes nejaké upozornenia s vysokou závažnosťou?“*, *„nové ciele z finančnej VLAN
  tento týždeň“*: náhrada filtrov stránky Upozornenia v bežnej reči.
* **Hľadá cieľ v histórii všetkých zariadení.** *„Komunikovalo niekedy niečo s 203.0.113.9?“*, *„ktoré
  zariadenia kontaktovali 10.0.5.0/24?“*: prehľadá vlastnú naučenú základnú líniu každého zariadenia a jeho zaznamenané
  [vzťahy](concepts.md#vzťahy-a-časť-preskúmať), nielen nedávne upozornenia. IP adresu, rozsah
  CIDR alebo, kde je zapnuté pasívne DNS, doménové meno ([lov domény](passive-dns.md#lov-domény)).
* **Naviguje.** *„Vezmi ma na mapu siete“*, *„otvor nastavenia SSO“*, *„ukáž mi OT zariadenia“*: skočí priamo
  tam, rovnako ako po zadaní adresy, a nie je potom čo čítať.
* **Odpovedá na otázky „ako na to“ a o konfigurácii** práve z tejto dokumentácie. *„Ako pridám switch?“*, *„ako
  nastavím jednotné prihlásenie?“*: odpovedá z jednej skutočnej stránky, ktorá to pokrýva, nikdy nehádá.
* **Povie, čo dokáže**, pravdivo a podľa prepínačov funkcií na tejto inštalácii: *„čo dokážeš?“* vymenuje
  presne päť vecí vyššie a k tomu funkcie AI na kliknutie (posúdenie, vysvetlenia správania, dôsledky
  incidentu…), ktoré máte naozaj zapnuté, nikdy viac.

Nikdy nemení nastavenie, nepotvrdzuje upozornenie ani sám nevykoná žiadnu akciu; len vyhľadáva, naviguje
alebo opisuje, čo tam naozaj je. Žltý pruh sa zobrazuje, kým **režim údržby** stíši upozornenia; modrý,
kým sú načítané demo údaje alebo je dostupná aktualizácia.

Ponuka vľavo obsahuje *Prehľad* (nad ním *Sprievodca nastavením*, kým nie je označený ako hotový, a *MSP pohľad* na konzole MSP),
*Zariadenia* (pohľady *V sieti* a *Plánované*), *Upozornenia*, *Incidenty*, *Zistenia* (Zistenia, Poradie práce,
Pokrytie, Bezpečnostný postoj) a *Sieť* (Mapa, Sieťové prvky, Adresy, Kontroly služieb,
Prihlásenia, Správy denníka, Zmeny konfigurácie, Reakcia, Nastavenie siete; číslo pri *Sieti* je počet reakcií, ktoré DENIS práve uplatňuje), potom skupiny
*Záznamy* (Prevádzka, Udalosti, Auditný záznam), *Segmentácia* (Zóny, OT), *Riadenie* (Súlad, Reporty, Softvér, Služby AI) a *Správa* (Pravidlá, Lokality, Používatelia, Stav,
Nastavenia; kanály upozornení sú v *Nastavenia → Oznámenia*). Tlačidlo na vrchu ponuky (a tlačidlo ☰ v hlavičke) ju zbalí do
**pruhu ikon**, aby mala stránka viac miesta: zostanú len ikony, prejdením myšou alebo tabulátorom na ikonu sa vedľa pruhu zobrazí názov stránky, čísla, ktoré
vyžadujú pozornosť (otvorené upozornenia, incidenty, zistenia, stav), sa zmenia na malé odznaky na ikone a nadpisy skupín na tenké čiary. Otvorená stránka
vypíše v tej istej bubline svoje podstránky (napríklad dvanásť kategórií *Nastavení*). Voľba sa uchováva pre každú osobu, v tomto prehliadači aj na serveri, takže
vás sprevádza do iného prehliadača; ponuka je na začiatku rozbalená. Na telefóne si ponuka zachováva svoje správanie. *Nastavenia* majú dvanásť kategórií uvedených
[nižšie](#nastavenia-správcovia).

**Vzor stránky (4.10.0).** Všetky stránky konzoly majú rovnaké rozloženie (najprv Upozornenia, Zariadenia, Zistenia, Nastavenia a Prehľad, od 4.10.0 aj ostatné: Incidenty, Sieť, Pravidlá, OT, Súlad, Reporty, Softvér, Služby AI, Udalosti, Auditný záznam, Lokality, Používatelia, Zóny, Stav, Plánované zariadenia, Centrum upozornení a Môj účet): hlavička s názvom a počtom, jeden riadok,
ktorý hovorí, čo stránka je, jeden stavový riadok a vpravo hlavné tlačidlo stránky; potom jeden riadok ovládacích prvkov; potom zoznam alebo karty s medzerou 12 px.
Zoznamy sa pri šírke 1024 px a viac nikdy neposúvajú do strán (výnimkou sú matica Pokrytia s pevným prvým stĺpcom a stránka Prevádzka): stĺpec,
ktorý sa nezmestí, ustúpi a povie to pod tabuľkou; keď už žiadny stĺpec nemá kam ustúpiť, bunky sa zalomia a nadpis sa nikdy neláme uprostred slova. Oznámenia (licencia, aktualizácia, demo, návrh pravidla…) majú najviac **jeden riadok**: to najnaliehavejšie,
s *N ďalšie oznámenia*, ktoré otvorí zvyšok. Riadok vysvetľujúci upozornenie, incident a zistenie sa dá natrvalo zavrieť (pre každú osobu). **Spýtať sa DENIS** vie skočiť na ktorúkoľvek z týchto stránok podľa názvu.

## Prehľad

![Prehľad na demo údajoch: ľavá ponuka so skupinou Záznamy (Prevádzka, Udalosti, Auditný záznam), počty otvorených
incidentov, otvorených upozornení a zariadení, čo vyžaduje pozornosť, najväčšie expozície a
trendy](../../docs/img/dashboard.png)

Domovská obrazovka a prvá vec, ktorú po prihlásení uvidíte. Zhora nadol odpovedá: potrebuje ma niečo
teraz, čo to je a čo táto sieť robila. Všetko je na stránke; len Trendy sú na obrazovke s výškou pod 1 000 px
zbalené (kliknutie na *Trendy* ich otvorí; na vyššej obrazovke sú otvorené).

* **Oznámenia**, po jednom riadku: obdobie učenia, čakajúce nové pravidlá, Autopilot (experimentálne).
* **Šesť čísel**, vždy tých istých: otvorené incidenty (a aký starý je najnovší), otvorené upozornenia (koľko s vysokou a
  strednou závažnosťou), zariadenia s vysokým rizikom (zo všetkých), zistenia vyžadujúce pozornosť (podľa závažnosti), treba skontrolovať (a nové zariadenia za
  posledných 24 hodín), zariadenia (teraz online a offline). Každé je odkaz na filtrovaný zoznam. Červená je vyhradená pre otvorené
  incidenty a otvorené upozornenie s vysokou závažnosťou, jantárová pre trvalú prácu a farba vždy prichádza so značkou a slovom. Číslo,
  ktoré ešte nie je známe, je sivý pruh; to, ktoré sa nedalo prečítať, hovorí „nezistené“, nikdy nie 0.
* **Vyžaduje pozornosť**, hneď pod šiestimi číslami (4.10.0): čo potrebuje človeka, v skupinách (bezpečnostné incidenty, poruchy, monitorovanie, medzery v údajoch, poznámky), jeden
  riadok na položku: závažnosť slovom a značkou, čo to je (incident podľa čísla, názvu, zariadenia a počtu
  upozornení), jeho stav, odkedy a **Otvoriť**. Kliknutím na riadok sa zobrazia podrobnosti: kde, odkedy, odkiaľ to DENIS
  vie a ďalší krok. Zobrazujú sa najviac tri riadky na skupinu a sedem spolu; **Zobraziť všetko** otvorí skupinu. Riadok
  o samotnom DENIS („DENIS itself: 1 problem. Open Health“) je vpravo pri nadpise.
* **Súhrn**: včerajšok v jednej vete a fakty, ktoré nie sú čísla (čo ešte dnes treba skontrolovať,
  nesplnené ciele stavu zabezpečenia, lokality, ktoré posielajú správy, OT zariadenia). Ak je nastavený poskytovateľ AI a je zapnuté **Nastavenia → Funkcie AI →
  AI súhrn na stránke Prehľad**, vpravo je prepínač **AI | Fakty**, pričom najprv je zvolené AI; vaša voľba sa pamätá v
  tomto prehliadači. Text od AI sa píše len keď sa upozornenia zmenia, nikdy pri načítaní stránky, a nikdy neriadi upozorňovanie.
  Pri vypnutom AI prepínač nie je a nikde sa o AI nehovorí.
* **Jeden panel s tromi zoznamami**: **Najväčšie expozície dnes** (zariadenia so závažnou trvalou skutočnosťou, každé s jeho
  najsilnejším dôvodom; [ako sa zoraďuje](concepts.md#najväčšie-expozície-dnes); okno zariadenia ukazuje všetky dôvody),
  **Nedávne upozornenia** a **Zistenia vyžadujúce pozornosť**. Všetky tri stĺpce majú rovnaký počet riadkov (dva až päť),
  takže krátky zoznam nikdy nenechá dieru; **Zobraziť všetko** otvorí celú stránku.
* **Trendy** (pod obrazovkou 1 000 px zbalené; nadpis ich otvorí), s obdobím vpravo v prvom riadku vnútri (predvolene posledných 24 hodín, 7 dní, 30 dní): **Zariadenia
  online** (so zariadeniami v registri ako prerušovanou čiarou; priestor medzi nimi je offline), **Nové zariadenia**,
  **Zariadenia podľa typu** (jeden pruh; časť alebo jej legenda otvorí Zariadenia s daným typom a **OT zariadenia** otvorí stránku
  OT), **Prevádzka** (prijaté a odoslané mimo sieť; vyžaduje `--flows`) a **Vyvolané upozornenia**, potom **Najzhovorčivejšie
  zariadenia** a **Bezpečnostný postoj**. Najzhovorčivejšie zariadenia sú súčty od vlastnej základnej línie prevádzky každého zariadenia, nie za obdobie (po prejdení
  myšou na pruh uvidíte začiatok daného zariadenia); brána a tento monitorovací hostiteľ sa vynechávajú automaticky a **×** skryje
  zariadenie pre všetkých. Bezpečnostný postoj je vždy za 30 dní.

Časový graf je jeden ovládací prvok: ukážte naň, ťuknite alebo sa naň dostaňte klávesom **Tab** a čas vyberte pomocou **←**, **→**, **Home**
a **End**. Riadok pod grafom uvádza daný čas, jeho hodnotu a čo kliknutie otvorí. Pruh v **Nových zariadeniach** otvorí
Zariadenia obmedzené na zariadenia vtedy prvýkrát videné a pruh vo **Vyvolaných upozorneniach** otvorí stránku Upozornenia obmedzenú na upozornenia
vtedy vyvolané (každé s čipom, ktorý to hovorí; kliknutie myšou otvorí hneď, ťuknutie najprv zobrazí riadok s odkazom, **Enter**
otvorí z klávesnice). Pruhy týchto dvoch grafov sa počítajú z časov prvého videnia zariadení a vlastných časov
upozornení, rovnako ako sa filtrujú zoznamy, takže pruh a jeho zoznam uvádzajú to isté číslo. **Zobraziť ako zoznam** pod nimi vypíše
každý čas, ktorý nie je prázdny. Minulý bod v **Zariadeniach online** a pruh v **Prevádzke** nič neotvoria a povedia prečo:
pre minulý čas sa uchovávajú len počty, nie ktoré zariadenia boli online ani ktoré zariadenie poslalo bajty (Najzhovorčivejšie
zariadenia tie zariadenia ukazujú).

Časti Trendov sa čítajú, keď sa priblížia k obrazovke, a znova najviac raz za minútu, kým sú na nej a
karta prehliadača nie je skrytá (iné obdobie alebo iná lokalita sa prečíta hneď); AI súhrn sa číta najviac raz za
minútu. Čísla a Vyžaduje pozornosť sa obnovujú ako zvyčajne. Časť, ktorú sa nepodarilo prečítať, to povie
s tlačidlom **Skúsiť znova** a ponechá to, čo ukazovala predtým: nikdy sa nezobrazí ako prázdna alebo vypnutá.

![Najzhovorčivejšie zariadenia](../../docs/img/top-talkers.png)

Čísla a zoznamy sa kreslia zo stavu, ktorý konzola už má; Trendy stoja vlastné požiadavky len keď sa k nim
posuniete. Všetky ostatné karty sú stále na jedno kliknutie v bočnom paneli.

## Tabuľky: stĺpce

Každá tabuľka so štyrmi a viac stĺpcami má nad sebou tlačidlo **Stĺpce**. **Zaškrtnite** stĺpce, ktoré chcete vidieť,
**presuňte** ich šípkami (alebo potiahnutím nadpisu na iný) a **zmeňte šírku** potiahnutím pravého okraja
nadpisu (keď je ukazovateľ nad nadpisom, zobrazí sa tam tenká čiara; dvojklik na okraj prispôsobí stĺpec obsahu, alebo na ňom použite šípky vľavo a vpravo). **Obnoviť stĺpce** vráti všetko späť.
Vaša voľba sa uchováva **len v tomto prehliadači**, pre každú tabuľku: nemení to, čo vidia iní, a vymazanie
údajov stránky v prehliadači ju zruší. Zoradenie podľa nadpisu funguje ako predtým a rozloženie zostane aj pri aktualizácii zoznamov.

Zoznam sa nikdy neposúva do strán (stránka [Prevádzka](traffic.md) je jediná zámerná výnimka): keď sa zvolené stĺpce nezmestia na šírku obrazovky, najprv sa vynechajú
najmenej dôležité (na stránke Zariadenia: odhad OS, typ, MAC, otvorené porty, umiestnenie, naposledy videné, výrobca a riziko, potom IP) a
riadok pod zoznamom ich vymenuje; na širšej obrazovke sa vrátia. Stĺpce, ktorých šírku ste nastavili ručne, zostanú, ako ste ich nastavili.

## Zariadenia

![Zariadenia](../../docs/img/devices.png)

Každé nájdené zariadenie. Stĺpce: bodka online, skóre rizika, IP, MAC, výrobca, názov (s ikonou), typ, umiestnenie,
odhad OS, otvorené porty, naposledy videné. Kliknutím na hlavičku zoraďujete; písaním do filtrovacieho poľa hľadáte
IP, MAC,
názvy, vlastníkov, sériové čísla, značky a ďalšie. Zariadenie s viacerými adresami zobrazuje ostatné v druhom riadku
pod IP (skrátené na šírku; prejdením myšou ich prečítate všetky).

* **Zoskupiť podľa** (typu, umiestnenia alebo vlastníka) rozdelí zoznam na časti, každú s vlastným počtom; zariadenie bez
  vyplnenej hodnoty poľa spadne do skupiny „unset“ na konci. Zoraďovanie funguje aj vnútri skupín.
* **Filtre** kombinujú viacero podmienok naraz (typ **a** umiestnenie **a** výrobca **a** vlastník **a** časť
  textu z odhadu OS); odznak na tlačidle ukazuje, koľko ich je nastavených; **Vymazať filtre** ich zruší.
* **iba online** skryje tiché zariadenia; **treba skontrolovať** zobrazí [front kontroly](asset-management.md#front-kontroly). Obe voľby aj **Nespravované
  žiadnym nástrojom** nižšie sú v okienku **Filtre**, takže od šírky 1280 px je riadok ovládacích prvkov na jeden riadok; odznak na **Filtre** ich počíta spolu s ostatnými podmienkami.
* **Nespravované žiadnym nástrojom** odpovedá na otázku *čo je v mojej sieti a nič to nespravuje?* z toho, čo DENIS už vie:
  zariadenia, ktoré nehlási žiadny nástroj na správu, adresárový, skenovací ani koncový nástroj, a žiadny switch ani konektor, ktorý DENIS číta. Ak sa
  nástroja nedalo spýtať, hovorí *Nedá sa určiť* a takéto zariadenie nikdy neoznačí ako spravované ani nespravované
  ([podrobnosti](coverage.md#nespravované-žiadnym-nástrojom)).

![Nespravované žiadnym nástrojom](../../docs/img/not-managed.png)

* **Zariadenia CSV** a **Importovať CSV** sú tlačidlá vedľa seba; **+ Pridať zariadenie** pridá jedno ručne.

Zoskupenie a filtre sú vlastné pre každý prehliadač, ako stĺpce tabuľky; zužujú, čo sa zobrazuje, nie čo sa exportuje (**Zariadenia
CSV** vždy exportuje všetky zariadenia).

**Plánované zariadenia** (4.8.0). Zariadenie objednané, ale ešte nie v sieti je *plánované zariadenie*, vlastný záznam
mimo registra. Pohľad Plánované má vlastnú hlavičku (počet a vpravo **+ Pridať plánované zariadenie**, **Import CSV…**, **Šablóna CSV** a **Exportovať CSV**); prvým ovládacím prvkom
riadka pod ňou je prepínač s dvoma tlačidlami, **V sieti** a **Plánované**; pohľad Plánované ich vypisuje podľa stavu alebo očakávaného dátumu a tabuľka zariadení žiadne nevypíše. Adresy sú `#assets`,
`#assets/planned`, `#assets/planned/arrivals` a `#assets/planned/import`. Podrobnosti: [Správa zariadení](asset-management.md#plánované-zariadenia).

**Skóre rizika** (0–100) je na stránke zariadenia vysvetlené faktor po faktore: vystavené služby (Telnet, RDP…),
ako dobre je zariadenie identifikované a jeho otvorené upozornenia. Zariadenia, ktoré označíte ako *kritické*, vážia viac.

### Zariadenie

![Veľké okno zariadenia na demo údajoch: časť Prehľad s prioritou, dôvodom, prečo ide o jednu z najväčších expozícií, zisteniami a informáciami o zariadení; ostatné časti sú Upozornenia a incidenty, Sieť, Prevádzka a História](../../docs/img/device-detail.png)

Všetko, čo DENIS vie: vaše údaje (vlastník, sériové číslo, záruka…), čo *objavil* a **dôkazy
pre každý odhad** („Prečo tento odhad“), história IP, otvorené porty, naučená **základná línia prevádzky** (obvyklé
ciele, porty, objem, aktívne hodiny), upozornenia a **história zmien** vašich úprav. Zariadenie v zozname
Najväčšie expozície dnes na Prehľade má na karte Prehľad aj časť **Prečo ide o jednu z najväčších expozícií**, riadok po riadku.

Kliknutie na zariadenie ho otvorí vo **veľkom okne** s piatimi časťami vľavo (Prehľad, Upozornenia a incidenty, Sieť, Prevádzka, História; Dôkazy a Zdroje sú dve karty na konci Prehľadu, otvorené, kým ich nezatvoríte; karty stoja v dvoch stĺpcoch bez medzier, Prevádzka má jeden stĺpec; Prevádzka a Sieť sa načítavajú ručne, kým nezvolíte interval Automatickej obnovy, rovnaká ponuka ako na stránke Prevádzka); Escape alebo **×** ho zatvorí a **Predošlé** a **Ďalej** (klávesy **K** a **J**) prechádzajú zoznamom, z ktorého bolo otvorené. Ikona na začiatku riadka (alebo kliknutie so Shiftom) namiesto toho zobrazí užší **rýchly bočný panel** vedľa zoznamu; opätovným stlačením sa zatvorí. Zriedka používané akcie (to isté zariadenie ako…, rozdeliť, zrušiť zlúčenie, Odstrániť) sú pod **Viac**. Na telefóne ťuknutie otvorí okno na celú obrazovku. Podrobnosti: [Otvorenie zariadenia](asset-management.md#otvorenie-zariadenia).

Časť **História** je jeden zoznam všetkého, čo DENIS o zariadení vie, od najnovšieho: jeho adresy, porty switchov
a VLAN, na ktorých bolo videné, prvé kontakty, upozornenia, incidenty a čo sa s ním robilo. Zúžite ho výberom skupiny alebo obdobia;
nič sa preň neukladá, číta sa z toho, čo DENIS už uchováva ([podrobnosti](asset-management.md#časť-história)).
Vyhľadávacie pole odpovie aj na *kto mal vtedy túto adresu*: napíšte `10.0.20.15 @ 2026-10-21 14:02`.

![Časť História veľkého okna zariadenia: adresy, kontakty, upozornenia, incidenty a reakcie zariadenia v časovom poradí s filtrami nad zoznamom](../../docs/img/device-timeline.png)

### Úprava zariadenia

![Úprava zariadenia](../../docs/img/edit-asset.png)

Názov, ikona, typ zariadenia, stav, kritickosť, vlastník, oddelenie, umiestnenie, zóna, úroveň Purdue, inventárne číslo, sériové
číslo, model, dodávateľ, dátumy nákupu a záruky, značky a vaše vlastné polia. **Stíšiť upozornenia
do** zastaví upozornenia v chate a e-maile o tomto jednom zariadení do zadaného dátumu (pre skúšobné pracovisko alebo plánované práce); upozornenia sa stále
zobrazujú v konzole. Uloženie označí zariadenie ako skontrolované. Objavovanie nikdy neprepíše, čo ste napísali.

Riadok ikon ukazuje aktuálnu ikonu a hneď vedľa **Zmeniť…**; to otvorí okno s viac než 120 ikonami zoskupenými podľa druhu a s vyhľadávacím poľom a **Automaticky** nechá DENIS vybrať podľa typu zariadenia. Výber ikony nastaví zodpovedajúci typ zariadenia; typ zariadenia je zoznam (prvá položka: *Automaticky (zistené: …)*).

![Výber ikony](../../docs/img/icon-picker.png)

## Upozornenia

![Stránka Upozornenia na demo údajoch: vlastná stránka v položke ponuky Upozornenia s otvorenými upozorneniami, ich skóre, typom, zariadením, tým, čo sa stalo, a odkazom na incident, do ktorého upozornenie patrí](../../docs/img/alerts.png)

**Upozornenia** je zoznam všetkých signálov; číslo vedľa v ponuke sú otvorené upozornenia (nepotvrdené, nie tiché; aj
staré, do 1 000, potom stránka povie, že je ich viac), v obyčajnej farbe, lebo samotné upozornenie ešte nie je volanie
po človeku. Hlavička stránky hovorí, koľko je otvorených a koľko z nich patrí do incidentu, s odkazom na
[Incidenty](#incidenty). Každé upozornenie je **jeden riadok s dvoma linkami** (54 px): závažnosť a skóre, jedna veta
(s čipom *Incident č. N*), potom zariadenie, druh a čas a **Potvrdiť**; dôvody skóre sú v dialógu upozornenia, nie v
riadku. *Kompaktné riadky* (prepínač v riadku ovládacích prvkov, pre každú osobu) z neho urobia jeden riadok s 36 px.
Zoradenie je ponuka v riadku ovládacích prvkov (podľa priority, najnovšie, najvyššie skóre, druh, zariadenie, čo sa
stalo). Riadok patriaci do incidentu má čip *Incident č. N*, ktorý ho otvorí; **Len upozornenia mimo incidentov**
takéto riadky skryje. Čakajúce reakcie a otázky Autopilota sa zobrazujú v kartách na vrchu tejto stránky.

Veci, ktoré sa zmenili, so skóre 0–100 (vysoká ≥ 70, stredná ≥ 50, nízka ≥ 30; pod minimálnym skóre sa udalosť len
zapíše). Kliknutím na upozornenie uvidíte celý príbeh:

![Upozornenie](../../docs/img/alert-dialog.png)

názov pravidla ako titulok, jedna veta, fakty (zariadenie, cieľ, čo bolo vidieť, ako často predtým), tri riadky
usmernenia (*Ak je to skutočné*, *Normálne, ak*, *Ďalší krok*) a zbalené časti *Preskúmať*, *Skóre a podrobnosti pravidla*
a *Oznámenia* ([rozloženie](alerting.md#dialóg-upozornenia)). Keď je upozornenie vybavené, **Potvrďte** ho,
voliteľne s dôvodom (vyriešené / falošný poplach / očakávané správanie); potvrdené upozornenia sa už nezapočítavajú
do skóre rizika zariadenia. Zaškrtnutím viacerých riadkov ich potvrdíte naraz, alebo **Potvrdiť všetky**. Ten istý
druh upozornenia opakujúci sa pre to isté zariadenie je zbalený do jedného riadka („×12, opakuje sa od…“), ktorý sa kliknutím rozbalí.
**Viac → Stlmiť toto pravidlo pre toto zariadenie…** (správcovia; pred 4.6.0 *Nikdy na to znovu neupozorňovať*) zastaví dané pravidlo
pre dané zariadenie bez cesty na stránku Pravidlá; neskoršie upozornenia sa po zvolený čas neukladajú.
**Toto je normálne…** (editori a správcovia) uzavrie upozornenie ako očakávané správanie a podobné neskoršie upozornenia
po zvolený čas (predvolene 90 dní) drží mimo zoznamu upozornení, pre toto pravidlo na tomto zariadení, pre toto zariadenie a
cieľ alebo pre všetko bežné na zariadení. Nič sa nemaže: tiché upozornenia sa stále ukladajú a počítajú
a správca výnimku odstráni v *Pravidlá → Potlačené voľbou „Toto je normálne“*
([podrobnosti](detection-rules.md#toto-je-normálne-a-ako-je-každé-pravidlo-užitočné)).

![Toto je normálne](../../docs/img/this-is-normal.png)

Ak je nastavený poskytovateľ AI, v dialógu sa objaví **Požiadať AI o názor** (pred 4.6.0 *Posúdiť a vysvetliť pomocou
AI*): jedno kliknutie dá vlastný odhad rizika a zaradenie od AI, jej zdôvodnenie, čo odporúča skontrolovať, a navyše
pri upozorneniach o zmene oproti vlastnej základnej línii zariadenia vysvetlenie zmeny správania. Odpoveď je zbalený panel,
ktorého hlavička vyjadruje riziko slovami; fakty nikdy neposúva. Vlastné usmernenie DENIS hovorí, čo upozornenie znamená a čo
sa stane, ak ho ignorujete, preto sa verzie AI týchto dvoch vecí nezobrazujú. AI sa dozvie, akého druhu je každá adresa
upozornenia (toto zariadenie, súkromná a či je v sledovanej sieti, alebo verejná), takže súkromnú adresu nenazve
externou.
Editori môžu pod touto odpoveďou o upozornení ďalej hovoriť (*Položiť otázku k tomuto upozorneniu…*, najviac šesť otázok na vlákno): vyberte navrhnutú
otázku alebo napíšte vlastnú a pridajte **Čo viem**, fakt, ktorý máte len vy, napríklad „telefón sa hneď potom
vypol“; posiela sa s otázkou ako neoverené tvrdenie a nikdy nemení vlastnú závažnosť ani skóre DENIS.
**Čo sa odošle** ukáže presný text pred odoslaním. Konverzácia sa po zatvorení upozornenia neuchováva;
zaškrtnite *Uložiť to aj ako poznámku k upozorneniu* (alebo použite *Uložiť iba poznámku*) a svoju poznámku dáte do *Histórie*, kde
ju číta každý, kto upozornenie vidí. **Pokračovať v „Spýtať sa DENIS“** prenesie upozornenie so sebou do panela Spýtať sa DENIS.
**CSV upozornení** (tlačidlo vedľa *zobraziť potvrdené*) exportuje zoznam. Pruh **Vyvolaných upozornení** na Prehľade otvorí
stránku Upozornenia obmedzenú na upozornenia vyvolané v tom čase, vrátane potvrdených, s čipom **Vyvolané od – do**
(**×** ho zruší); adresa je `#alerts/time/<since>-<until>` (unixové sekundy, koniec nie je zahrnutý) a čas
starší než upozornenia, ktoré konzola drží, sa prečíta zo servera.

Dialóg upozornenia, ktoré patrí do incidentu, začína **Súčasť incidentu č. N: názov (stav).** a odkazom
**Otvoriť incident**. **Zobraziť týchto N upozornení v zozname upozornení** v incidente (adresa
`#alerts/incident/<id>`) obmedzí zoznam na upozornenia daného incidentu vrátane potvrdených, s čipom **Incident č. N** (**×** ho zruší). Adresy `#alerts/<id>` a `#incidents/<id>` sú krátke tvary `#alert/<id>` a `#incident/<id>`;
každá adresa, ktorá fungovala predtým, funguje aj teraz. Upozornenie, ktoré nie je v načítanom zozname, sa hľadá medzi
najnovšími 10 000; keď sa tam nenájde, správa to povie (4.10.1).

**Preskúmať**, zbaliteľná časť v tom istom dialógu, ukazuje upozornenie v kontexte: ostatné udalosti zariadenia hodinu
pred a po, čo DENIS zaznamenal medzi zariadením a druhou stranou upozornenia, ktoré ďalšie zariadenia kontaktovali
tú istú stranu, a incident, do ktorého patrí. Prevádzka medzi dvoma vašimi zariadeniami sa tam zobrazí len so
zapnutou prevádzkou východ–západ (Nastavenia → Zachytávanie → Sieťové rozhranie; predvolene vypnuté). Každý riadok vzťahu hovorí, kto otvoril
spojenie (**Otvorila**: toto zariadenie, druhá strana alebo neznáme, potvrdené alebo odhadnuté, s bublinou), a jeho
šípka tomu zodpovedá, alebo smeruje oboma smermi, keď je to neznáme. Pozri
[Vzťahy](concepts.md#vzťahy-a-časť-preskúmať).

Upozornenie na **spojenie z internetu** (`inbound_from_public`) má v dialógu vlastnú časť s
dôkazmi pre každý zdroj: adresa, názov, krajina, sieť, príznak zoznamu hrozieb, služba a port, pokusy a dokončené
nadviazania spojenia (handshake), prvé a posledné videnie, bajty v oboch smeroch a ďalšie zariadenia, ktoré dosiahol. Správcovia môžu jedným kliknutím
odtiaľ označiť port ako očakávaný; zdrojovú sieť pokrýva **Povoliť tohto poskytovateľa pre toto zariadenie**. Pozri
[Pravidlá detekcie](detection-rules.md#inbound_from_public-pripojila-sa-verejná-adresa-potrebuje---flows).

Každá verejná IP adresa, ktorú upozornenie spomína, má vlastnú časť **Sieťový kontext**: adresu, jej krajinu/ASN/ISP
(alebo „private“/„loopback“ a podobne, ak nie je verejná), názov hostiteľa z reverzného DNS a po kliknutí úplný
panel podrobností so súradnicami, typom pripojenia a tým, ktorá databáza GeoIP odpovedala. Odkiaľ tieto údaje
pochádzajú a ako ich nastaviť, pozri [Obohatenie IP](#obohatenie-ip) nižšie. Tá istá časť
je na stránke Udalosti (rovnaký dialóg) a pre históriu adresy na paneli zariadenia.

## Incidenty

![Stránka Incidenty s otvoreným jedným incidentom: jeho stav, časová os upozornení, dotknuté zariadenia a tlačidlá na potvrdenie alebo vyriešenie](../../docs/img/incidents.png)

**Incidenty** sú vlastná stránka v ponuke hneď za Upozorneniami (červené číslo na nej počíta otvorené incidenty, ktoré potrebujú
človeka: *Konať hneď* alebo *Preskúmať dnes*). Súvisiace upozornenia sa zoskupia do jedného incidentu s vlastnou prioritou (*Konať hneď* /
*Preskúmať dnes* / *Skontrolovať* / *Môže počkať*), takže zariadenie prechádzajúce viacerými fázami problému je jeden riadok na prácu
namiesto niekoľkých rozhádzaných po stránke [Upozornenia](#upozornenia). Riadok na vrchu hovorí, koľko je otvorených a ako sa
radia; tlačidlá pod ním (*Otvoriť*, *Potvrdené*, *Vyriešené*, *Všetky*, každé s počtom, na telefóne zoznam) vyberajú, ktoré
vypísať. Upozornenie, ktoré zostáva samostatné, ostáva na Upozorneniach; incidenty tam nikdy nič neskrývajú ani nenahrádzajú.
Reakcia čakajúca na vaše schválenie ostáva na stránke Upozornenia; kým nejaká čaká, riadok na Incidentoch to hovorí a odkazuje
na ňu. Kliknutím na incident uvidíte jeho časovú os, dotknuté zariadenia, zistenia na týchto zariadeniach a, ak je nastavený
poskytovateľ AI, **Posúdiť dôsledky pomocou AI**; pod časovou osou **Zobraziť týchto N upozornení v zozname upozornení** otvorí Upozornenia
obmedzené na daný incident (`#alerts/incident/<id>`). Na incidente sa pracuje v troch krokoch (*Otvoriť*, *Potvrdené*,
*Vyriešené*), pri každom sa zaznamená kto a kedy; **Vyriešiť…** vyžaduje dôvod a nič, čo s incidentom urobíte, nikdy neuzavrie
zistenie. Všetky podrobnosti, vrátane toho, čo spúšťa zoskupovanie a ako incidenty dorazia do vašich kanálov upozornení, sú v
[Incidentoch](incidents.md).

## Zistenia

![Zistenia](../../docs/img/findings.png)

Stránka sa otvára zisteniami (prvých 30, potom **Zobraziť ďalších 30**), potom **Položkami práce** a potom akceptovanými rizikami. Čas, po ktorom DENIS potvrdí
opravu správania, je odkaz v hlavičke *Položiek práce* (správcovia), nie nastavenie na stránke.

Každé zistenie je jeden riadok: závažnosť, názov s počtom zariadení a dátumom prvého videnia, jeden riadok dôkazov a tlačidlá **Skontrolovať znova** a
**Akceptovať toto riziko…**. **Podrobnosti** otvoria, prečo na tom záleží, čo robiť, dôkazy pre každé zariadenie, čipy zariadení a incidenty, ktoré ich zahŕňali.

Trvalé slabiny a problémy v poriadku, ktoré zostávajú, kým neodstránite príčinu: otvorený Telnet alebo RDP, zariadenie
označené ako *stratené* stále v sieti, kritické zariadenia bez vlastníka, zariadenia, ktoré nikto neskontroloval, končiace
záruky. Zariadenia s rovnakým problémom sú zoskupené, každá skupina s tým, prečo na tom záleží a čo robiť
([zoznam](detection-rules.md#zistenia-pretrvávajúce-problémy-s-opravou)).

Zistenia o verziách softvéru (ukončená podpora, zneužívaný rozsah verzií) pre každé zariadenie uvádzajú produkt, verziu
prečítanú z jeho bannera a čo to znamená ([podrobnosti](detection-rules.md#verzie-softvéru-koniec-podpory-a-známe-zneužitia)).

Každé zistenie má dve tlačidlá. **Skontrolovať znova** (editori a správcovia) sa pozrie znova: DENIS zariadenia hneď
preskenuje a zariadenie po
zariadení povie, či problém zmizol. **Akceptovať toto riziko…** (správcovia) zaznamená rozhodnutie s ním žiť, s
dôvodom a zvyčajne s dátumom ukončenia; zariadenie zo zistenia zmizne a objaví sa nižšie v **Akceptovaných rizikách** s tým, kto
to akceptoval a prečo ([podrobnosti](detection-rules.md#overenie-opravy-a-akceptovanie-rizika)).

![Akceptované riziká](../../docs/img/accepted-risks.png)

**Poradie práce** (4.11.0), druhý pohľad stránky, triedi to, čo je otvorené, do štyroch skupín: *Opraviť najprv*,
*Overiť*, *Naplánovať* a *Potvrdiť opravu*. Každý riadok hovorí, prečo je tam, kde je, a zariadenia, ktoré by opravila
jedna zmena, sú v jednom riadku ([ako sa o skupinách rozhoduje](concepts.md#poradie-práce)). **Pokrytie** a
**Bezpečnostný postoj** opisuje [Pokrytie kontrol a história bezpečnostného postoja](coverage.md).

## Pravidlá

![Pravidlá](../../docs/img/rules.png)

Každá detekcia s tým, čo robí, čo potrebuje, či je zapnutá, jej váhou (`0` = vypnuté, `2` = dvakrát hlasnejšia),
prahmi a vlastným minimálnym skóre, plus **výnimky** (zariadenia, typy zariadení, značky alebo siete, o ktorých pravidlo
mlčí), vaše vlastné **IT pravidlá** (ktoré zariadenia smú komunikovať s ktorými adresami a portmi) a vlastné
**OT pravidlá**. Stránka zobrazuje IT a potom OT; v každej časti sú najprv vaše vlastné pravidlá a vstavané nasledujú
v tematických skupinách, zbalených, pokiaľ neupozorňovali v posledných 7 dňoch. Lišta na vrchu hľadá (`/`), filtruje a má jednu
ponuku **+ Nové pravidlo**; prepínač pravidla sa ukladá hneď, Tichšie / Normálne / Hlasnejšie a prahy prechádzajú cez lištu na uloženie.
**+ Nové IT pravidlo** a **+ Nové OT pravidlo** otvoria dialóg, ktorý sa číta ako veta, so šablónami, náhľadom toho, čo by pravidlo urobilo, a tlačidlom Späť
po uložení ([podrobnosti](detection-rules.md#vaše-vlastné-pravidlá-it-pravidlá-a-ot-pravidlá)). Stránku môže čítať každý;
meniť ju môžu správcovia. Zmeny sa prejavia
do niekoľkých sekúnd, prežijú reštart a zapíšu sa do auditného záznamu ([podrobnosti](detection-rules.md)). Správcovia
tu nájdu aj **Pokračovať v učiacom režime** a **Zabudnúť všetky naučené dáta o základnom profile** a môžu nastavenia pravidiel
exportovať do súboru a inde importovať.

Nad zoznamom sú ďalšie dve časti. **Potlačené voľbou „Toto je normálne“** vypisuje, čo tlačidlo vyššie stíšilo, s možnosťou
každú výnimku vziať späť. **Aké užitočné je každé pravidlo** počíta pre každé pravidlo, koľko upozornení vyvolalo a čo sa s nimi stalo
(vybavené, označené ako normálne, uzavreté automaticky, konalo sa na nich, stále otvorené po týždni), za 30 alebo 90 dní, s CSV; len
počíta, nič neopustí systém, a pravidlo, na ktorého upozornenia sa málokedy koná, dostane návrh na stíšenie
([podrobnosti](detection-rules.md#toto-je-normálne-a-ako-je-každé-pravidlo-užitočné)). Box **Ochrana výkonu** na vrchu hovorí,
čo DENIS urobí, keď pravidlo spôsobí oneskorenie detekcie: pozastaví dané pravidlo a povie to (predvolené pre vaše vlastné IT pravidlá a
novšie vstavané), alebo ho nechá bežať; pri priemyselných pravidlách len upozorní, pokiaľ nezvolíte inak
([podrobnosti](detection-rules.md#keď-je-detekcia-preťažená)).

![Aké užitočné je každé pravidlo](../../docs/img/rule-outcomes.png)

Stránka má druhý pohľad, **Výnimky, akceptované riziká a základný profil** (podpoložka v ponuke): každé miesto, kde
sa pravidlu alebo zisteniu povedalo, aby mlčalo, a každý naučený cieľ základnej línie, zoskupené podľa zariadenia v
jednom prehľadávateľnom zozname. Odstránenie odtiaľto má presne rovnaký účinok ako odstránenie tam, kde bolo pridané.

## Súlad

![Súlad](../../docs/img/compliance.png)

Ako úplný je váš register (skontrolované, s typom, s vlastníkom, s hodnotením, úrovne Purdue) a ako sa schopnosti DENIS vzťahujú
na kontroly **CIS Controls v8**, **NIST CSF 2.0**, **IEC 62443-3-3**, **NIST SP 800-82** (cez jeho kontroly NIST
SP 800-53), **ISO/IEC 27001:2022 Annex A**, **NIS2 Article 21**, **DORA**, **PCI DSS v4.0**,
**HIPAA Security Rule**, **SOC 2** (Trust Services Criteria) a **CMMC 2.0** (cez NIST SP 800-171): ktoré sú
zavedené, čiastočne alebo zatiaľ nie, a prečo. Je to dôkazový materiál pre vaše vlastné posúdenie, nie certifikácia. Stránku si vytlačte,
ak ju chcete uchovať. Od 4.5 sa monitorovacie kontroly počítajú ako zavedené, len kým detektor naozaj beží (keď
v poslednom čase nevykonal pravidelnú kontrolu, hovoria *čiastočne* s dôvodom). Kontrola bez dôkazov, podľa ktorých ju
posúdiť, hovorí **nehodnotené** s dôvodom, nikdy nie *zavedené*: na konzole, ktorá ešte nevidela žiadne zariadenie (nebeží zachytávanie
a žiadna lokalita nedodala údaje), každá kontrola, ktorá sa opiera o videné, a segmentácia, keď nie je žiadne priemyselné
zariadenie ani zóna či politika, podľa ktorej by sa posúdila (pred 4.5 hovorila *zavedené*). Kontroly založené na nastaveniach (auditný
záznam, druhý krok prihlásenia, doručovanie upozornení) si stav ponechávajú. Ukazovateľ, pri ktorom nie je čo počítať, ukazuje *n/a* namiesto
100 %. Nadpisy skupín počítajú *zavedené* medzi hodnotenými kontrolami a nehodnotené uvádzajú osobitne. Ten istý
stav je v API (`not_applicable` a `not_applicable: true` na ukazovateli) a v uložených reportoch.

## Sieť

*Sieť* je skupina v ľavej ponuke s deviatimi stránkami: **Mapa**, **Sieťové prvky**, **Adresy**, **Kontroly služieb**,
**Prihlásenia**, **Správy denníka**, **Zmeny konfigurácie**, **Reakcia** a **Nastavenie siete** ([Kontroly
služieb](service-checks.md), [RADIUS accounting](radius-accounting.md) a [Zmeny konfigurácie](config-changes.md)
opisujú tri z nich).

**Mapa** kreslí vaše sieťové prvky (switche, firewally, routery, prístupové body, kontroléry) s káblami medzi nimi, stranu k internetu
hore, a zariadenia pod každým portom switcha alebo prístupovým bodom; od 40 zariadení na lokalite sa zoskupia do jedného boxu, ktorý môžete otvoriť.
Posúvajte a približujte myšou, štipnutím na trackpade alebo tlačidlami +/-; **Prispôsobiť** ukáže všetko; box umiestnite potiahnutím; **Skryť z mapy**
odstráni šum (nič sa nemaže); vyhľadávanie, filtre a minimapa udržia veľkú lokalitu použiteľnú; **Celá obrazovka** dá mape celé
okno. Kliknutím na box uvidíte jeho podrobnosti, porty a akcie, ktoré s ním smiete urobiť. Každý kábel hovorí, odkiaľ ho DENIS pozná: potvrdený (zariadenie
ho ohlasuje cez LLDP alebo CDP), najlepší odhad z prepínacích tabuliek alebo nastavený ručne ([podrobnosti](switches.md)).
Správcovia ukladajú rozloženie pre všetkých (ukladá sa samo); ostatní si mapu môžu preusporiadať pre vlastný pohľad.
Vyhľadanie ukáže zariadenie zo zavretej skupiny alebo pri skrytom boxe iba dočasne: uložené rozloženie sa nezmení.
Na obrázku je vygenerovaná vzorová sieť so skupinami: je vybraný box *18 Wi-Fi klientov* pod prístupovým
bodom, na ktorom sú, a bočný panel ich vypisuje.

![Mapa siete so skupinou Wi-Fi klientov pod ich prístupovým bodom](../../docs/img/network-map.png)

Z klávesnice sa tabulátorom dostanete na box, Enterom ho vyberiete a šípkami ho posuniete o 10 px (so Shiftom o 50). Na dotykovej obrazovke jeden prst posúva mapu (alebo ťahá box) a dva prsty štipnutím približujú. Pri viac než 1 500 otvorených zariadeniach naraz sa zariadenia kreslia na plátno pod mapou, aby bola rýchla; stále na ne možno kliknúť, ťahať ich a posúvať šípkami, ale takto nakreslené zariadenie nemá bublinu a nie je v poradí klávesu Tab (použite vyhľadávacie pole).

**Sieťové prvky** sú jedna tabuľka: každý switch, ktorý DENIS číta, a každý firewall, kontrolér alebo cloudová platforma, cez ktorú koná, so stavom
slovami, časom posledného čítania a tým, čo s ním DENIS vie robiť. Otvorením riadka uvidíte porty ako mriežku; riadok kontroléra (UniFi, Meraki)
sa otvorí na prístupové body a switche, ktoré spravuje, len na čítanie, s počtom klientov na každom. Značka *Experimentálny* označuje
produkt, cez ktorý DENIS zatiaľ nemôže konať bez laboratórnych nastavení ([čo bolo overené](nac/validation.md)).
Správca celej inštalácie tam môže uchovávať konfiguračné súbory prvku, zašifrované (**Konfiguračné súbory…**, 4.11.0;
[podrobnosti](config-files.md)).

![Zariadenia](../../docs/img/equipment.png)

**Adresy** vypisujú vaše sledované siete s tým, koľko ich adries bolo videných so zariadením za posledných 7, 30, 90 alebo 365 dní, koľko
je bez záznamu a kde to DENIS nevie povedať; *Zobraziť adresy* otvorí zoznam jednej siete
([čo znamená „bez záznamu“](asset-management.md#adresy-vašich-sietí)).

![Otvorený riadok kontroléra: prístupový bod, ktorý spravuje, a koľko klientov na ňom je](../../docs/img/network-equipment.png)

**+ Pridať zariadenie…** začína produktom: DENIS potom žiada len to, čo daný produkt potrebuje, otestuje pripojenie a povie,
čo s ním vie robiť (čítať káble, umiestňovať zariadenia na porty, blokovať, dávať do karantény, ukončovať relácie). Napíšte výrobcu alebo produkt do
vyhľadávacieho poľa alebo vyberte kartu; brána, ktorú DENIS už videl, sa navrhne na vrchu. *Ľubovoľný prepínač so SNMP* číta akýkoľvek spravovaný
switch cez štandardné tabuľky; jeho akcie s portmi sú experimentálne. *Neviem* sa jednej adresy spýta, čo je (SNMP, jej webová
stránka, LLDP); na konzole spustenej len v pasívnom režime vopred povie, že táto sonda adresu napriek tomu kontaktuje (výslovná,
auditovaná akcia, neodmieta sa).

![Pridanie zariadenia: výber produktu](../../docs/img/network-add-equipment.png)

**Nastavenie siete** je sprievodca v siedmich krokoch: *Objaviť* (čo DENIS už pasívne našiel), *Potvrdiť bránu*, *Pridať zariadenie*,
*To isté zariadenie?* (rozhrania jedného počítača), *Káble, ktorými si DENIS nie je istý*, *Prístupové údaje na zápis* a *Skúšobný beh*. Do každého kroku sa dá
neskôr vrátiť. Konektor, ktorého test to nevedel vyskúšať naozaj (*Pred skutočnou akciou sa nedá otestovať*), nechá *Prístupové
údaje na zápis* čakať na vás: DENIS cez neho zatiaľ nemôže konať. Na zariadenie sa nezapíše nič, kým nestlačíte jeho vlastné tlačidlo, a skúšobný beh len zisťuje, čo je možné.

![Nastavenie v siedmich krokoch](../../docs/img/network-setup.png)

**Reakcia** začína jedným pruhom: či je vynucovanie zapnuté, hodinový limit, čo smie váš účet a či sú povolené experimentálne akcie.
Pod ním sú všetky platné reakcie (*Momentálne blokované systémom DENIS*, s **Uvoľniť**, **Predĺžiť** a **Podrobnosti**),
reakcie čakajúce na vaše schválenie a zariadenia, na ktoré sa nesiaha ([Vynucovanie](enforcement.md)). Obrázok používa náhradné
údaje, pretože demonštračná konzola vynucovanie nikdy nezapína.

![Sieť → Reakcia: pruh, platné reakcie a zariadenia, na ktoré sa nesiaha](../../docs/img/network-response.png)

## Zóny

Ako má byť vaša sieť rozdelená a či sa toho prevádzka drží ([Zóny a politiky](segmentation.md)). Pozrieť sa môže
každý s prístupom do konzoly; vytvárajú a upravujú správcovia. Tri pohľady:

* **Matica** (predvolený): každá dvojica zón s tým, čo medzi nimi prešlo vo zvolenom okne (posledný deň, 7 dní alebo
  30 dní): porušenie, neposúdená prevádzka, povolená alebo nič nezaznamenané. Kliknutím na bunku uvidíte, čo je za ňou, a ako
  správca danú dvojicu povolíte alebo zakážete.
* **Zóny**: pomenované skupiny zariadení s úrovňou dôvery, predvolenými pravidlami pre prichádzajúci a odchádzajúci smer a počtom zariadení
  v každej; *Pridať zónu…* (správcovia).
* **Politiky**: politiky zón a zoznamy povolených a vaše IT a OT pravidlá, ktoré používajú zónu, každé s históriou.

Nič z toho samo nič neblokuje. Politika môže napájať blokovanie len vtedy, keď ju správca označí aj na
automatické vynucovanie, ktoré je experimentálne a predvolene vypnuté ([Vynucovanie, automatizácia](enforcement.md#automatizácia)).

## OT

![OT](../../docs/img/ot.png)

Pre priemyselné siete ([Sprievodca OT](ot-guide.md)): priemyselné zariadenia s úrovňou Purdue, zónou a
protokolmi, ktorými hovoria (S = odpovedá na požiadavky, C = posiela ich), **komunikačná matica** (kto s kým komunikuje cez
Modbus, S7, EtherNet/IP, DNP3, BACnet, OPC UA, IEC 104, s počtami čítaní, zápisov a riadiacich príkazov),
funkcie, ktoré každá cesta používa (**Zaznamenané príkazy**: kliknutím na niektorý sa dozviete o každom jeho odoslaní), a otvorené OT upozornenia.
Filtrom *writes / control commands only* uvidíte, kto môže meniť proces.
Pod maticou *Inžiniersky súbor (IEC 61850 SCL)* importuje SCL súbor stanice (správcovia) a ukáže, ktorí pozorovaní
vydavatelia a servery v ňom sú a ktoré navrhnuté IED neboli videné ([Sprievodca OT](ot-guide.md#import-scl-inžiniersky-súbor-iec-61850)).

## Softvér

Každý produkt a verzia, ktoré DENIS prečítal z bannera služby (SSH, HTTP, FTP, SMTP, MySQL/MariaDB), zoskupené podľa
softvéru namiesto zariadenia, so stavom v každom riadku: zneužívaný, ukončená podpora, podpora čoskoro skončí alebo
žiadny známy problém; tie isté údaje, aké kontroluje stránka Zistenia, v pohľade na celú sieť. Kliknutím na počet zariadení uvidíte, ktoré
zariadenia túto verziu používajú.

## Služby AI

Stránka skupiny *Riadenie* hneď za *Softvérom* (4.8.0; adresy sú `#ai-services` a
`#ai-services/<service id>`, ktorá otvorí jednu službu rozbalenú). Otvoriť ju smie každý čitateľ. Odpovedá na otázku *ktoré služby AI
zariadenia v mojej sieti používajú a ako som o každej rozhodol?* Nie je to funkcia so štítkom: ide o dobrovoľné zaznamenávanie ako pri
pasívnom DNS a nemá značku *Experimentálny*.

* **Jeden riadok na službu AI**, ktorá sa použila vo zvolenom období (7 alebo 30 dní): služba s dodávateľom a druhom a
  či je riadok zoznamu *zdokumentované* alebo *najlepší odhad*, **Vaše rozhodnutie**, počet zariadení, používateľov, lokalít, prvé
  a posledné videnie, dni, v ktorých sa používala (pruh dní s vetou), a odoslané a prijaté bajty. Bajty sú označené
  znakom **≈**: počítajú sa podľa adresy, ktorú zariadenie vyhľadalo, takže ide o najlepší odhad, a stránka hovorí *nepočíta sa*,
  kým je sledovanie spojení vypnuté. Kliknutím na názov služby rozbalíte zariadenia, ktoré ju používali, s lokalitou, oddelením,
  typom, dňami, bajtmi a tým, ako ich DENIS videl (odpoveď DNS alebo názov servera v TLS), a odkazom, ktorý otvorí okno zariadenia.
* **Vaše rozhodnutie** je *Povolené*, *Nepovolené* alebo *Neposúdené*, každé so značkou, slovom a tvarom orámovania, nikdy len
  farbou. Správca celej inštalácie ho mení v riadku (uloží sa hneď, oznámenie ponúkne **Späť**; pri
  zvolenej lokalite sa mení vlastné rozhodnutie tejto lokality a *Rovnaké ako všade* ho odstráni); ostatní ho vidia. Rozhodnutie
  mení upozornenia, nie prevádzku: nič sa neblokuje. Stránka pracuje s rozhodnutiami, aj keď je prehľad vypnutý.
* **Filtre**: vyhľadávanie (služba alebo dodávateľ), obdobie, lokalita, oddelenie, typ zariadenia a rozhodnutie.
  **Exportovať CSV** dá jeden riadok na zariadenie, službu a deň ([API](api.md)).
* **Zdieľané názvy (môžu obsahovať AI)** a **V zozname, v tomto období nevidené** sú zbalené zoznamy pod tabuľkou. Prvé
  sú názvy, ktoré Microsoft 365 alebo Google zdieľajú s inými službami: sú vypísané, nikdy sa nepočítajú.
* **Používateľské mená** sa zobrazujú len osobe, ktorej to dovoľuje nastavenie identity (*Sieť → Prihlásenia → Nastavenie*); API token a
  technik MSP ich nikdy nevidia a žiadny report ich neobsahuje.
* **Čo nevidí**, v každom stave stránky: DENIS vidí, že zariadenie komunikovalo so službou AI, nikdy nie, čo sa povedalo;
  zariadenie, ktoré skrýva vyhľadávané názvy (DNS cez HTTPS, Encrypted Client Hello, VPN), chýba, nie je nulou; časť AI
  balíka a asistent v aplikácii nevytvárajú samostatnú prevádzku; zoznam je krátky a so zdrojmi, nie úplný.

V **okne zariadenia**, kým je prehľad zapnutý, Prehľad obsahuje riadok **Služby AI** (najviac tri, napríklad „ChatGPT
(daily), Anthropic API (3 days)“, každá s odkazom na svoj riadok tu, potom „and 2 more“) a Prevádzka kartu **Služby AI**: pre každú
službu vaše rozhodnutie, dni, hodiny dňa slovami (s pruhom vedľa, nikdy len farbou), bajty so znakom **≈**
(najlepší odhad), ako ju DENIS videl, a odkaz na otvorené upozornenie, keď sa za deň odoslalo 20 MB a viac. Kým je vypnutý, Prehľad hovorí
„nezaznamenávané (prehľad použitia AI je vypnutý)“ s odkazom na *Nastavenia → Dáta* a Prevádzka nič neukazuje. Zariadenie, ktoré odpovedalo ako
server AI (napríklad Ollama), má v Prehľade aj kartu **AI server na tomto zariadení**: službu, **✓ potvrdené jeho
odpoveďou** alebo **≈ (odhad podľa portu)** a, ak sa k nemu dostal internet, zistenie z otvoreného upozornenia s odkazom naň (DENIS
server nemení). Potvrdený server je aj [zistením](detection-rules.md#servery-ai-ako-zistenia) (4.11.0). **Prehľad** má
kartu **AI vo vašej sieti** (tretia karta posledného radu), len kým je prehľad
zapnutý: koľko zariadení používalo koľko služieb AI tento týždeň a pre každú službu **V poriadku** (správcovia; Povolené pre celú
sieť, so **Späť**), *Povedali ste, že je to v poriadku*, *Povedali ste nie* alebo *Zatiaľ nerozhodnuté* a **Zobraziť pre** zariadenia osoby.

Prepínač a doba uchovávania riadkov sú v *Nastavenia → Dáta → Prehľad používania AI* (`#settings/data/ai-use`), predvolene
vypnuté, s dialógom, ktorý otvorene hovorí, že ide o záznam, kto čo používal, a vo firme o monitorovanie zamestnancov.
Nič o prevádzke AI zatiaľ nie je overené v skutočnej sieti. Viac: [Viditeľnosť AI](ai-visibility.md#prehľad-používania-ai).

## Prevádzka

Jeden zoznam toho, s čím komunikovali všetky zariadenia, od najnovšieho (skupina *Záznamy*, pred *Udalosťami*): vzťah spojenia na
zariadenie, vzdialenú adresu, transport a port služby a názvy, ktoré zariadenia vyhľadávali. Filtrujte podľa adresy, rozsahu, portu,
transportu, smeru alebo názvu; **Obnoviť** alebo **Automatická obnova**; vyberte a zoraďte stĺpce a potiahnutím okraja nadpisu zmeňte
šírku stĺpca (dvojklik ju prispôsobí obsahu; toto je jediný zoznam, ktorý sa posúva do strán, keď sú stĺpce širšie než okno). Kliknutím na riadok
(alebo stlačením Enter na ňom) otvoríte dialóg so všetkými poľami záznamu vrátane skrytých stĺpcov, každé s tlačidlom Kopírovať. Riadok je vzťah, nie
jedno spojenie. Podrobnosti a obmedzenia: [Prevádzka](traffic.md).

## Udalosti

Každá udalosť vrátane tých s nízkym skóre, ktoré sa nikdy nestali upozorneniami. Užitočné, keď vás zaujíma *„všimol si
to?“*. Kliknutím na riadok uvidíte celý príbeh.

## Stav

![Stav](../../docs/img/health.png)

Stránka **Stav** (v skupine *Správa*) odpovedá na otázku „je samotný DENIS v poriadku?“. Problémy sú prvé, v bežných slovách: zachytávanie
nebeží, pakety sa zahadzujú (DENIS je na prevádzku príliš pomalý alebo zrkadlový port nesie viac, než jeden
počítač dokáže spracovať), sweep siete mešká, disk s databázou je takmer plný alebo chýba nedávna záloha,
a aj tie tichšie, keď DENIS funguje, ale niektoré údaje chýbajú: analyzátor paketov spadol na pakete,
hodiny vzdialeného agenta idú tak zle, že sa jeho záznamy zahadzujú, switch sa dal prečítať len čiastočne, upozornenia
sa zahodili ([Prevádzka](operations.md#varovania-stavu-ktoré-ukazujú-na-údaje-ktoré-nevidíte)). Ponuka ukazuje, koľko problémov je. Nižšie: verzia a doba behu, veľkosť databázy (a koľko
z nej je voľné miesto), voľný disk, zahodené pakety, posledný sweep a koľko riadkov má každá tabuľka (na čo sa pozrieť,
keď je databáza väčšia, než sa čakalo). **Sledovanie spojení z internetu** počíta pakety, ktoré zachytávanie preskočilo, keď
nápor internetového skenovania dosiahol limity na okno (bežne nula).

**Čo DENIS nevidí** je časť tejto stránky (predvolene otvorená): pre každé rozhranie na zachytávanie, čo dorazilo a čo sa po ceste stratilo alebo
nedalo prečítať, siete a VLAN, ktoré mal DENIS sledovať, oproti tým, ktoré naozaj videl, a jedna zrozumiteľná veta
rady ku každému problému. Každý riadok hovorí, či bol *Nameraný*, *Odhadnutý* alebo *Nemerateľný*; stránka nikdy netvrdí, že vidí
všetko ([podrobnosti](visibility.md)). Čísla na obrázku sú vymyslené ako príklad. **Detekčné pravidlá** nižšie ukazujú,
koľko stojí každá detekcia a ktoré pravidlá boli pozastavené, lebo boli príliš pomalé ([podrobnosti](operations.md#čo-stojí-každé-pravidlo-detekcie)).

![Čo DENIS nevidí](../../docs/img/visibility.png)

Časť **Prehľad** zariadenia má prepínač **Upozorniť na každé spojenie z internetu**, pre zariadenie, ktoré nikdy nesmie
byť dostupné zvonka; a **Nedávne spojenia** (Prevádzka) ukazujú pre každú adresu a službu, kto prevádzku začal
(**Otvorila**) a čo spojenie bolo, na jednej z troch úrovní istoty: potvrdené obsahom, odhad podľa portu alebo
nerozhodnuté ([podrobnosti](connection-protocols.md)).

**Tento počítač** (4.8.0, časť tejto stránky): údaje o počítači, na ktorom DENIS beží (využitie procesora, pamäť, swap, disky,
sieťové rozhrania a hodiny), prečítané z operačného systému, s odkazom na *Nastavenia → Systém*, kde je počítač a
starostlivosť oň. **Voliteľné zaznamenávanie** vypisuje záznamy, ktoré sú predvolene vypnuté, každý v jednom riadku so stavom a jedným údajom
(prevádzka východ–západ, pasívne DNS, sledovanie internetového pripojenia, dodané zoznamy a prehľad používania AI, s odkazom na
nastavenie).

Samotné zálohy (denná, *Zálohovať teraz*, zoznam na stiahnutie alebo zmazanie) sú v *Nastavenia → Dáta → Zálohy*
([Prevádzka](operations.md#zálohovanie-a-obnova)); táto stránka ukazuje, koľko ich je a aká stará je najnovšia.

## Lokality

![Lokality](../../docs/img/sites.png)

Miestny kolektor a každý vzdialený **agent**, ktorý hlási tomuto hlavnému serveru (len odchádzajúce spojenia).
Správca tu vydáva a ruší jeden **token na agenta** a môže **vymazať lokalitu** spolu so všetkými
zariadeniami, ktoré nahlásila (na potvrdenie treba napísať ID lokality; od 4.5 sa s ňou ruší aj token agenta lokality, takže
bežiaci agent lokalitu pri ďalšom hlásení nevráti, pokiaľ nie je zaškrtnuté *Ponechať token agenta*). Každý agent ukazuje
svoju verziu, **zastaraný**, keď je staršia než hlavný server, výsledok poslednej aktualizácie, ako bolo zašifrované
jeho posledné hlásenie (4.11.0), a pre správcu
tlačidlo **Aktualizácia** (a **Aktualizovať všetkých zastaraných** nad tabuľkou); ako sa agenti aktualizujú, sa nastavuje v *Nastavenia →
Systém → Aktualizácie vzdialených agentov* ([Aktualizácie](updates.md#aktualizácia-vzdialených-agentov)). Pozri
[Nasadenie](deployment.md#viac-lokalít-agenti).

## Upozorňovanie (správcovia)

*Nastavenia → Oznámenia.*

![Upozorňovanie](../../docs/img/alerting.png)

Kam idú upozornenia mimo konzoly: Slack, Microsoft Teams, Discord, PagerDuty, Pushover, ntfy, e-mail, Jira, ServiceNow a podpísaný webhook, každý
s vlastným minimálnym skóre, vlastnou voľbou **Doručovanie** (každé upozornenie samostatne alebo zoskupené do
[incidentov](incidents.md#vypnutie-a-posielanie-incidentov-von)), tlačidlom **Test** a živým stavom doručenia.
**Režim údržby** stíši všetko na 30 minút až 7 dní a **Zoskupovať súvisiace upozornenia do incidentov** (predvolene
zapnuté) zapína alebo vypína samotnú koreláciu pre celú sieť ([podrobnosti](alerting.md)).

## Používatelia (správcovia)

![Používatelia](../../docs/img/users.png)

Účty a roly (*čitateľ* číta, *editor* navyše upravuje zariadenia a potvrdzuje upozornenia, *správca* navyše spravuje
používateľov, nastavenia a pravidlá) a **API tokeny** pre skripty a Grafanu.

**API tokeny (4.3)** dosiahnu len oblasti, ktoré zaškrtnete (zariadenia, upozornenia, sieť, reporty, metriky a podobne), každú na úrovni *Čítanie* alebo
*Čítať a meniť*, a nikdy nič nespravujú. Token vyprší (predvolene po 90 dňoch; *Nikdy nevyprší* je povolené s
upozornením), možno ho neskôr **zúžiť**, nikdy rozšíriť, **rotovať** (stará hodnota funguje ešte počas zvolenej prechodnej doby)
a **zrušiť**. *Koná ako* nechá token pracovať ako servisný účet (účet čitateľa alebo editora, ktorý ste preň vytvorili) s prístupom
k lokalitám tohto účtu, takže token možno obmedziť na niektoré lokality. Samotný token sa zobrazí raz, pri vytvorení ([API](api.md#api-tokeny-pre-skripty-a-integrácie)).

![API tokeny: formulár a dva tokeny vytvorené ako príklad](../../docs/img/tokens.png)

**Lokality** (pre používateľa) otvoria, ktoré lokality (miestnu sieť alebo vzdialeného agenta) smie daná osoba vidieť alebo meniť:
**plný prístup**, **len na čítanie** alebo **bez prístupu**. Predvolene nie je nič nastavené, čo znamená plný prístup všade,
rovnako ako predtým, než toto existovalo; správca používateľa obmedzí len tým, že toto otvorí a zvolí inak.
Užitočné pre MSP, ktorého technici majú vidieť len vlastných zákazníkov, alebo na to, aby citlivá lokalita zostala úplne
mimo dohľadu čitateľa.

![Konzola správcu lokality: v ponuke nie sú Používatelia ani Auditný záznam](../../docs/img/site-admin.png)

**Správcovia lokalít (4.3).** Správca s *len na čítanie* alebo *bez prístupu* na niektorej lokalite je správcom
len ostatných lokalít, v zozname označený *len vlastné lokality*. Vidí a mení len lokality, ktoré smie meniť, koná
(plánuje, aplikuje, vracia späť, predlžuje) len cez switche a konektory viazané na tieto lokality a len na zariadení, ktoré DENIS
tam pozná, môže vynucovanie vypnúť, ale nie zapnúť, a potvrdzuje otázky identity (prepojenia, návrhy, zdieľaná hardvérová
adresa) pre svoje riadky. Používatelia, Audit, Nastavenia celej inštalácie, pravidlá, Autopilot, pripojenia a pridávanie alebo
viazanie zariadení zostávajú správcom celej inštalácie; server ich odmietne (`403`), konzola
skryje Používateľov a Audit. Lokalita bez záznamu pre účet sa počíta ako plný prístup, aj lokalita pridaná neskôr (nový
agent): dajte správcovi lokality *bez prístupu* na každú lokalitu, ktorú nemá spravovať, a skontrolujte jeho záznamy vždy, keď
pribudne lokalita. Aspoň jeden povolený správca celej inštalácie zostane vždy: obmedzenie,
degradácia alebo zablokovanie posledného sa odmietne. Ak k tomu napriek tomu dôjde (po obnove), Stav to povie a
`denis user sites-clear <name>` na serveri zruší obmedzenia lokalít účtu.

*Aktualizácia zo 4.2 alebo staršej:* pred 4.3 prístup správcu k lokalitám nič nemenil; od prvého spustenia 4.3
je správca s *len na čítanie* alebo *bez prístupu* na niektorej lokalite správcom lokalít. Stav tieto účty pomenúva
30 dní (správcom celej inštalácie; ostatní čitatelia vidia, koľko ich je). Ak by sa takým stal každý povolený správca,
najstarší správca si ponechá celú inštaláciu: jeho záznamy *len na čítanie* a *bez prístupu* sa
odstránia a auditný záznam to ukáže. Po aktualizácii skontrolujte stránku Používatelia.

## Nastavenia (správcovia)

![Nastavenia → Systém na demo údajoch: licencia, aktualizácie a ako sa aktualizujú vzdialení agenti; ostatné kategórie sú v podponuke pod Nastaveniami](../../docs/img/settings.png)

Všetko o inštalácii, čo sa netýka ľudí, v dvanástich kategóriách zobrazených ako podponuka pod
*Nastaveniami*: Systém, Tento počítač, Upozornenia, Prihlasovanie a zabezpečenie, Zachytávanie, Politika reakcie, Dáta, Integrácie, Funkcie AI, Autopilot,
MSP a Vzhľad. (Pred 4.9.0 bol *Tento počítač* súčasťou *Systému* a *MSP* a *Vzhľad* boli tri kategórie s názvami *Správa cez MSP*, *Zákazníci MSP* a *Branding a MSP*; každá stará adresa stále otvorí správne miesto.) Pod *MSP* vypisujú *Technici* (4.10.0) technikov MSP: pridajte technika
(jeho heslo sa zobrazí raz), vyberte zákazníkov, ktorých smie otvoriť, zablokujte ho, dajte mu nové heslo alebo odstráňte jeho druhé
kroky; zmeny, ktoré dávajú prístup, žiadajú *Potvrďte, že ste to vy* (vaše heslo a kód z overovacej aplikácie). Nad tým *Nastaviť
tento DENIS ako MSP* (4.10.0, časť 2) vypisuje, čo MSP potrebuje, každý riadok hotový, treba urobiť, vyžaduje pozornosť alebo DENIS to
nevie zistiť, s *Otestovať teraz*; pod ním zoznam zákazníkov pracuje s vašou vlastnou reláciou konzoly (bez prihlásenia operátora):
pridajte zákazníka pozvánkou a sledujte, ako sa naňho čaká (*Čaká sa na zákazníka, zostáva 23 h*, vyskúšané nesprávne
slová, *Spárované*), dajte technikom prístup, pozastavte, odstráňte, nastavte doménu portálu a rotujte podpisový kľúč.

* **Systém**: licencia, aktualizácie (kontrola, inštalácia teraz alebo neskôr, zahrnutie predbežných verzií a „Ak je
  GitHub nedostupný, skúsiť usedenis.com“; výsledok druhého podpisu vydania, 4.11.0), ako sa aktualizujú vzdialení
  agenti (predvolene ručne, automaticky, z internetu alebo z tohto
  hlavného servera), reštart / vypnutie a sprievodca nastavením (stránka prvého spustenia, ktorú tu môžete znova otvoriť).
* **Tento počítač**: počítač, na ktorom DENIS beží, **Starostlivosť o počítač** (pomocný program hostiteľa: jeho prepínač,
  aktualizácie operačného systému, reštarty, procesory, ktoré smie DENIS používať, a úlohy hostiteľa; experimentálne, predvolene vypnuté,
  [podrobnosti](host-care.md)) a **diagnostický balík** (súbor vytvorený na tomto počítači po tom, čo ste videli, čo presne obsahuje, s vynechanými adresami, pokiaľ ich nezaškrtnete).
* **Oznámenia**: kanály, do ktorých sa posielajú upozornenia ([Upozorňovanie](alerting.md)).
* **Prihlasovanie a zabezpečenie**: kto musí použiť druhý krok, prihlásenie len prístupovým kľúčom, jednotné prihlásenie (OIDC), certifikát
  HTTPS (stiahnite miestnu CA alebo použite vlastnú).
* **Zachytávanie**: čo DENIS vidí: rozhrania na objavovanie a zrkadlenie a listener pre agentov (pod *Rozšírené*: prevádzka východ–západ,
  pasívne DNS a IEC 61850 Sampled Values, každé predvolene vypnuté), duplicitné pakety (predvolene sa počítajú), **Oddelené siete**
  (nižšie), sledované VLAN, sledované siete a aktívne sondovanie, certifikáty a webové stránky, test stability
  pripojenia, **Tiché ciele** (4.11.0, experimentálne, predvolene vypnuté; [podrobnosti](quiet-targets.md)), Sieťová
  inteligencia (GeoIP / reverzný DNS) a na Linuxe karta **Spôsob zachytávania a procesy** (kruh AF_PACKET alebo
  libpcap, koľko procesov zachytávania na rozhranie a od 4.9.0 jadrá procesora, ktoré smú vlákna zachytávania
  používať; pozri [Nasadenie](deployment.md#zachytávací-backend-kruh-af_packet-na-linuxe) a [Jadrá procesora na
  zachytávanie](deployment.md#jadrá-procesora-pre-zachytávanie)). Switche a konektory sú v *Sieť → Sieťové prvky*.
* **Politika reakcie**: čo smie DENIS robiť: prepínač, ktorý správcom umožňuje zablokovať zariadenie (predvolene vypnutý), jeho hodinový limit,
  laboratórne nastavenia pre experimentálne akcie a automatizáciu. Čo platí, je v *Sieť → Reakcia*
  ([podrobnosti](enforcement.md)).
* **Dáta**: zálohy, ich plán a ich šifrovanie prístupovou frázou (4.11.0;
  [podrobnosti](operations.md#zálohovanie-a-obnova)), uchovávanie údajov, **miesto pre záznamy spojení** a karta
  **riadky spojení** (prepínač *Zaznamenávať každé spojenie*,
  limit nových záznamov za sekundu, čo sa zaznamená a čo stratí, *Vymazať všetky riadky spojení*; [podrobnosti](operations.md#riadky-spojení)), **prehľad používania AI** (4.8.0: prepínač, predvolene vypnutý, s dialógom o monitorovaní
  zamestnancov, doba uchovávania riadkov a *Odstrániť všetky záznamy o používaní AI*; stránka je *Služby AI*), údaje o
  verziách softvéru (obnovovanie koncov podpory, zneužívaných zraniteľností a EPSS, vlastné
  CVE), zdroje zoznamov hrozieb (automaticky sťahované blokovacie zoznamy abuse.ch, Spamhaus a výstupných uzlov Tor, každý s vlastným plánom, a
  bezplatný **abuse.ch Auth-Key**, ktorý potrebuje ThreatFox) a demo údaje: načítajte vymyslenú firmu na preskúmanie, odstráňte ju alebo **vymažte všetky údaje**, keď ste pripravení
  na skutočnú sieť ([podrobnosti](operations.md#demo-údaje-a-čistý-štart-vymazanie-všetkých-údajov)).

  ![Nastavenia → Dáta → Riadky spojení: prepínač Zaznamenávať každé spojenie, limit nových záznamov za sekundu a Vymazať všetky riadky spojení](../../docs/img/settings-connection-lines.png)
* **Integrácie**: export do SIEM / protokolov, import z CMDB (Entra ID, Intune, Active Directory, Jamf Pro, Azure, AWS,
  GCP) a skener zraniteľností (Nessus). **Príjem syslogu** (4.8.0, experimentálne, predvolene vypnutý: DENIS prijíma
  riadky protokolu, ktoré posiela vaše zariadenie, vypisuje ich a prehľadáva a upozorňuje na hlásený nápor neúspešných prihlásení alebo
  zmenu konfigurácie; [podrobnosti](syslog-input.md)) je od 4.9.0 v *Sieť → Správy denníka*; v Integráciách naň ostáva odkazovací riadok.
* **Funkcie AI** (text v ponuke bol pred 4.8.0 „AI“; adresa `#settings/ai` sa nezmenila): voliteľné funkcie AI s
  vlastným kľúčom, každá s vlastným prepínačom, zoskupené podľa toho, kedy volajú poskytovateľa (len keď kliknete, alebo na pozadí), a počítadlá ich použitia. Ide o AI, ktorú používa samotný DENIS, a hovorí, kde nájsť
  *Služby AI*. Pod tým je **karta MCP** (4.8.0, experimentálne): asistenti, ktorí čítajú DENIS cez Model
  Context Protocol, s vlastným prepínačom, napísanou frázou a heslom ([podrobnosti](mcp.md)).
* **Autopilot** (označený *Experimentálny*): režim (predvolene vypnutý, tieňový, aktívny), tieňová správa, čo smie robiť
  sám, odpovedanie z telefónu a voliteľný model AI ([Autopilot](autopilot.md)).
* **MSP**: spárovanie tejto inštalácie s MSP pomocou pozvánky, úroveň, ktorú MSP
  dostane, spoluschvaľovanie, *Čo MSP urobil*, *Odpojiť* a *Zrušiť prepojenie* ([Správa cez MSP](msp-management.md)); na vlastnej konzole MSP aj jeho zákazníci a ako sú nastavení.
* **Vzhľad**: názov, logo, farba, predvolený motív a jazyk; MSP pohľad.

Priame odkazy ako `#settings/tls` stále otvoria správnu kategóriu.

**Orientácia v Nastaveniach (4.10.0).** Každý box Nastavení je karta s viditeľným okrajom a názvom; textové stĺpce končia pri
približne 70 znakoch a karta pri 880 pixeloch, takže dlhá stránka sa číta ako stĺpec kariet. Nad kartami:

* titulok pomenúva kategóriu, v ktorej ste (*Nastavenia · Dáta*);
* **Nájsť nastavenie…** prehľadá naraz všetky kategórie podľa slov v názvoch kategórií, titulkoch kariet a popisoch polí, v jazyku
  konzoly (diakritika a veľké písmená nehrajú rolu; každé napísané slovo sa musí v texte nachádzať). Šípkami a Enterom vyberiete výsledok, Escape vyprázdni
  pole; výsledok otvorí svoju kategóriu a posunie kartu alebo pole do zorného poľa, na dve sekundy zvýraznené. Nájde, čo stránka už zobrazuje:
  karty, ktoré DENIS kreslí zo servera pri otvorení ich kategórie (miesto pre záznamy spojení, zoznamy AI, MSP, MCP), sa nájdu podľa
  titulkov, kým sa daná kategória raz neotvorí, a potom aj podľa polí;
* **Na tejto stránke** je riadok odkazov na karty zobrazenej kategórie (na stránke s jednou kartou, napríklad Upozornenia, na jej časti).
  Na Autopilotovi, ktorý má karty, sa nezobrazuje.

**Autopilot má štyri karty**: *Režim* (režim, čo na vás čaká, triedy akcií a limity, kontrolný zoznam ochrany a sprievodca nastavením),
*Tieňová správa* (správa a protokol rozhodnutí), *Schválenie telefónom* (kanály, telefón, tiché hodiny a denný prehľad) a *Model* (voliteľný model
AI a čo smie opustiť tento počítač). Stavový riadok, upozornenie o experimentálnom stave, pozastavenie a tlačidlo **Vypnúť Autopilota** zostávajú nad kartami
na ktorejkoľvek karte. Adresy sú `#settings/autopilot` (Režim), `#settings/autopilot/report`, `#settings/autopilot/phone` a
`#settings/autopilot/model`; stará adresa `#settings/autopilot` stále otvorí Autopilota.

**Oddelené siete.** Rozhrania, ktoré vidia tú istú sieť, zdieľajú jedno číslovanie VLAN a jeden rozsah adries. Keď jeden DENIS sleduje
zrkadlá dvoch závodov, ktoré oba používajú VLAN 10 a 10.0.0.0/24, dajte tu rozhraniam druhého závodu názov siete: rovnaká
VLAN a adresa sú potom iná sieť, nie konflikt ([podrobnosti](concepts.md#lokality-agenti-a-hlavný-server)). Ponechaný
prázdny názov znamená *tá istá sieť ako ostatné rozhrania lokality*; nikdy neuvoľňuje kontrolu vynucovania.

![Nastavenia → Zachytávanie → Oddelené siete](../../docs/img/settings-capture-networks.png)

**Kľúč abuse.ch.** Zoznam ThreatFox (adresy serverov malvéru a od 4.3 aj doménové názvy) a od 4.4 zoznam URLhaus potrebujú bezplatný Auth-Key z vášho
účtu abuse.ch (jeden kľúč pre oba). Vložte ho v *Nastavenia → Dáta → Zdroje zoznamov hrozieb*: ukladá sa zašifrovaný, posiela sa len na threatfox-api.abuse.ch a urlhaus-api.abuse.ch
a už sa nikdy nezobrazí (box ukazuje len to, či je nejaký uložený). Bez kľúča sa nesťahuje ani jeden a box to povie.
Obrázok ukazuje box bez kľúča.

![Nastavenia → Dáta → Zdroje zoznamov hrozieb: box kľúča abuse.ch bez kľúča](../../docs/img/settings-abusech.png)

**Vaše vlastné zoznamy.** Pod vstavanými zdrojmi je v *Nastavenia → Dáta → Zdroje zoznamov hrozieb → Vaše vlastné zoznamy* miesto, kde správca pridáva
vlastné zoznamy adries, sietí, doménových názvov a webových adries: súbor na webovom serveri, server TAXII 2.1 (každá zaškrtnutá kolekcia
sa stane zoznamom), feed MISP, vložený text alebo nahraný súbor, koľkokoľvek chcete. Každý zoznam ukazuje stav, posledné stiahnutie,
položky podľa druhu, akciu, ďalšie stiahnutie a pamäť a má **Test** (nič nemení), **Aktualizovať teraz**, **Upraviť** a **Odstrániť**;
prístupové údaje sa dajú len zapísať. Stránka, dialógy a koľko každý prepínač stojí sú opísané v [Zoznamoch hrozieb](threat-lists.md#používanie-obrazovky).

## Obohatenie IP

![Sieťová inteligencia](../../docs/img/network-intelligence.png)

Každá verejná IP adresa, ktorú konzola ukazuje (Upozornenia, Udalosti, Nedávne spojenia a história IP zariadenia), má hneď vedľa seba
vlajku, organizáciu AS, ASN a názov hostiteľa z reverzného DNS, bez ďalšieho kliknutia. Vlajka je prvá,
názov krajiny sa zobrazí po prejdení myšou namiesto vypísania textom; názov z reverzného DNS, zvyčajne zďaleka najdlhšia
časť, je na samostatnom riadku pod tým. Súkromná, loopback, link-local, multicast alebo rezervovaná adresa sa
nikdy negeolokuje, len sa tak zaradí. Kliknutím na samotnú adresu sa otvorí úplný panel s podrobnosťami, so
súradnicami, typom pripojenia a tým, ktorá databáza GeoIP odpovedala.

V *Nastavenia* → **Zachytávanie** → **Sieťová inteligencia**:

* **Reverzný DNS**: predvolene zapnutý (resolver `1.1.1.1`, sekundárny `1.0.0.1`, časový limit 2000 ms); resolver(y)
  a limit môžete zmeniť alebo ho úplne vypnúť.
* **GeoIP databáza**: predvolene **DB-IP Lite** (bezplatná, [CC BY 4.0](https://db-ip.com)), alebo ju nasmerujte na vlastné
  súbory `.mmdb` vo formáte MaxMind, ak máte licencovanú databázu; DENIS vám žiadnu nikdy nedodáva.
  **Automaticky aktualizovať** je predvolene zapnuté (mesačne): DB-IP Lite si sám stiahne a nainštaluje aktuálne vydanie,
  takže čerstvá inštalácia nikdy nemusí čakať, kým si niekto všimne ručné tlačidlo. Zvoľte Denne/Týždenne/
  Mesačne, alebo to vypnite a aktualizujte len na požiadanie („Aktualizovať teraz“). Poskytovateľ, verzia a dátum poslednej aktualizácie sa zobrazujú naživo
  a uloženie v Nastaveniach platí hneď, bez reštartu.
* **Vyrovnávacia pamäť**: odpovede GeoIP sa predvolene uchovávajú 30 dní, odpovede reverzného DNS 24 hodín; oboje sa dá upraviť.
  Tá istá adresa sa nikdy nevyhľadáva dvakrát, kým je jej uložená odpoveď čerstvá, nech ju spomína akokoľvek veľa upozornení.
* Nič z toho nikdy nespomaľuje ani neblokuje objavovanie zariadení, upozorňovanie ani spracovanie udalostí: obohacovanie prebieha
  na pozadí a stránka upozornení ukazuje, čo je už známe, namiesto čakania na vyhľadávanie.
* **Vyhľadané vopred (4.9.0)**: každých 5 minút DENIS vezme vonkajšie adresy, ktoré vaše zariadenia za poslednú hodinu
  používali najviac (najviac 500, najprv tie s najväčším počtom zariadení), a vyžiada tie, ktoré nie sú čerstvo vo vyrovnávacej pamäti, takže
  stránka Prevádzka a API väčšinou nájdu názov, krajinu a vlastníka siete už pripravené. Žiada sa len o verejné adresy,
  cez ten istý front, resolver, odchádzajúce pravidlo a doby uchovávania ako vyššie; pri vypnutom reverznom DNS a
  bez databázy GeoIP nerobí nič. Beží ako samostatná úloha na pozadí, nikdy na ceste zachytávania (procesy zachytávania,
  linka tokov, detektor). `GET /api/ip-enrichment` ukazuje, kedy bežal naposledy (`last_warm_at`) a o koľko adries
  žiadal (`warmed`).

## Používatelia: druhý krok a Prihlasovanie a zabezpečenie

Stránka *Používatelia* ukazuje, ako sa každá osoba prihlasuje (overovacia aplikácia, prístupové kľúče), a **Resetovať** odstráni niekomu
overovaciu aplikáciu po strate telefónu. V *Nastavenia* → **Prihlasovanie a zabezpečenie** môže správca vyžadovať druhý
krok pre správcov alebo pre všetkých a osobitne vyžadovať **len prístupový kľúč** (keď si ho dotknutá osoba
pridá, jej heslo už neotvorí reláciu).

## Auditný záznam (správcovia)

![Auditný záznam](../../docs/img/audit.png)

Každé prihlásenie, zmena, úprava používateľa, tokenu, kanála a pravidla s tým, kto ju urobil, s filtrom podľa textu a
podľa rozsahu. Naraz sa načíta najnovších 2 000 záznamov rozsahu; **Načítať staršie záznamy** pod tabuľkou načíta
ďalších 2 000 (4.10.1).

## Môj účet

![Môj účet](../../docs/img/account.png)

Kliknite na svoje meno v hlavičke. Každý box na stránke je karta. Tu meníte **heslo** a spravujete **prístupové kľúče**: prihlasujte sa
odtlačkom prsta, tvárou, PIN kódom zariadenia alebo bezpečnostným kľúčom namiesto hesla, po jednom na zariadenie ([podrobnosti](security.md#passkeys)),
a **overovaciu aplikáciu** ako druhý krok po hesle, so záložnými kódmi ([podrobnosti](security.md#autentifikačná-aplikácia-totp)).

## Reporty

![Reporty](../../docs/img/reports.png)

Stránka **Reporty** (*Riadenie*) uchováva na serveri DENIS snímky stavu vašej siete. Report je samostatná
stránka: súhrn, prehľad súladu, zistenia, akceptované riziká, trendy, zariadenia podľa rizika, upozornenia a životný cyklus. Nesie
váš branding. **Otvorte** ho, **stiahnite** ako jeden HTML súbor alebo vytlačte (či uložte ako PDF) a odovzdajte
klientovi alebo audítorovi.

* **Vytvoriť report teraz** (editori a správcovia) za posledných 7 dní až rok. Report sa uloží, takže minulomesačný je
  tam aj budúci mesiac, presne taký, aký bol. Keď je hotový, stránka to povie tlačidlom **Otvoriť**; žiadne okno sa
  neotvorí samo.
* **Naplánovať** (správcovia): každý týždeň alebo mesiac, za zvolené obdobie, voliteľne po dokončení poslaný e-mailom
  ako odkaz. Zoznam pod každým naplánovaným reportom hovorí, či bol odoslaný („E-mailed to 3“) alebo prečo nie
  (nie je verejná URL, žiadny e-mailový kanál, alebo chyba poštového servera); na report sa robí jeden pokus. DENIS uchováva N najnovších naplánovaných reportov a staršie odstraňuje; z ručne
  vytvorených uchováva 500 najnovších (*Ponechať najnovšie ručne vytvorené reporty*, 1 až 1 000; pred 4.7.0 to bolo 50), každý druh samostatne. Najstaršie nad tieto počty sa odstránia pri uložení nového reportu (aj prvýkrát po aktualizácii, keď sa uchováva viac než 500 ručne vytvorených), a každé takéto odstránenie je jeden záznam v auditnom zázname (`report.prune`: koľko a aký limit). Vymazanie reportu je akcia správcu a ide do auditného záznamu.
* **Zdieľať…** (správcovia) zapne odkaz, ktorý otvorí report **bez prihlásenia**; dialóg to otvorene povie;
  **Zastaviť zdieľanie** ho okamžite zneplatní.
* Pri zapnutých *Nastavenia → Funkcie AI → Bezpečnostné reporty* uložený report obsahuje aj krátky súhrn napísaný AI; živý
  `/report` nikdy.
* Uložený report obsahuje aj časť **Používanie AI** (4.8.0; za Upozorneniami): použité služby AI, vaše rozhodnutie pre každú tak,
  ako platilo v ten deň, nahratia nad prahom a nájdené servery AI. Je zmrazená ako zvyšok, neobsahuje žiadne
  používateľské meno a vynecháva sa, keď niet čo povedať ([Viditeľnosť AI](ai-visibility.md#v-uloženom-reporte)).
* Reporty sa uchovávajú v databáze DENIS, takže sú súčasťou záloh, a **Vymazať všetky údaje** ich tiež odstráni.

`/report?days=7` stále dáva živý report, ktorý sa neukladá (pozri [API](api.md)).

<!-- source-sha256: 85415dbe1cdda7bbf9f060c5e7198d7f0dbc3bb9eb29228f45b8bd39c91c1a49 -->
