# Čo DENIS nevidí

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/visibility.md).*

DENIS sa o vašej sieti učí z paketov, ktoré dorazia na jeho porty zachytávania. Vidí len tie. Táto
stránka vysvetľuje časť **Čo DENIS nevidí** na stránke Stav (Stav > Čo DENIS nevidí) a to, ako
nastaviť zachytávanie, aby DENIS videl viac z toho, na čom vám záleží. Je napísaná ako návod na nasadenie: každé
zistenie na stránke odkazuje na odsek nižšie, ktorý ho vysvetľuje.

Časť ukazuje, čo DENIS vidí a o čom vie, že to nevidí. Nikdy netvrdí, že DENIS vidí
všetko, a nikdy neuvádza jedno číslo pokrytia. Niektoré straty DENIS vôbec nedokáže zmerať: paket,
ktorý switch alebo zrkadlová relácia zahodili skôr, než dorazil na port zachytávania, nezanechá stopu.

Každý riadok hovorí, ako je si istý:

| Slovo | Význam |
| --- | --- |
| Nameraný | DENIS to spočítal na porte zachytávania. |
| Odhadnutý | Odvodené zo zariadení, ktoré DENIS videl (napríklad „v tejto sieti nebolo tri dni videné žiadne zariadenie“). Môže sa mýliť: tichá sieť vyzerá ako chýbajúce zrkadlo. |
| Nemerateľný | DENIS to nemá ako vedieť (napríklad stratu v switchi skôr, než paket dorazí na port zachytávania). |

Obrázok ukazuje túto časť pre vzorovú sieť (čísla sú vymyslené): jedno zrkadlo, ktoré stráca pakety a
mnohé z nich doručuje dvakrát, VLAN, ktorá neprichádza, a sledovaná sieť bez zariadenia.

![Čo DENIS nevidí](../../docs/img/visibility.png)

## Čo časť ukazuje

* **Zdroje.** Jeden riadok na rozhranie zachytávania (hlavné rozhranie a každé zrkadlo): jeho stav, kedy prišiel posledný
  paket, pakety, ktoré doručil, a čo sa po ceste stratilo alebo nedalo prečítať. Čísla
  sa počítajú od spustenia DENIS a za posledných 24 hodín, keď už existujú hodinové vzorky. Hodiny bez
  vzorky znamenajú, že DENIS nebežal, nie že nič neprišlo.
* **Zistenia.** Zrozumiteľné vety s tým, čo robiť. Najprv problémy, ktoré DENIS nameral; potom nasledujú informačné
  poznámky.
* **Siete.** Siete, o ktorých ste DENIS povedali, že ich má sledovať, so zariadeniami videnými v každej a s tým, kedy bolo
  videné najnovšie. Siete, ktorých prevádzka dorazí na port zachytávania, ale nie sú sledované, sú vypísané s
  tlačidlom **Pridať ako monitorovanú…**. DENIS sám sieť nikdy nepridá.
* **VLAN.** VLAN, ktoré má každé rozhranie podľa očakávania niesť (môžete ich vypísať), oproti VLAN videným na ňom
  za posledných 24 hodín. Zoznam videných je odhad: DENIS vie, v ktorých VLAN bolo každé zariadenie videné a
  cez ktoré rozhranie, nie ktorá VLAN prišla na ktorom rozhraní.
* **História.** Počítadlá sa vzorkujú každých pár minút a uchovávajú po hodinách 90 dní, takže na otázku typu
  „prijímalo to minulý utorok prevádzku“ existuje odpoveď.

Vzdialené lokality (agenti) ukazujú svoju poslednú správu. Ich počítadlá zachytávania sa v tejto verzii hlavnému serveru
neposielajú, preto stránka pre ne hovorí „not measured“.

## Linka

DENIS hlási rozhranie zachytávania bez linky, také, ktoré neexistuje, alebo také, ktoré sa mu nepodarilo otvoriť.

* Kábel môže byť odpojený alebo port switcha vypnutý či v chybovom stave.
* Pri zrkadle mohla byť monitorovacia relácia na switchi odstránená alebo zmenená; skontrolujte, že jej
  cieľom je port, do ktorého je kábel zapojený.
* Adaptér, ktorý bol odpojený, alebo premenované rozhranie je „missing“. Zapojte ho alebo opravte
  názov v Nastavenia > Zachytávanie.
* „Could not be opened“ zvyčajne znamená chýbajúce oprávnenie na zachytávanie. Stav ukáže presnú chybu.

Rozhranie, ktoré 15 minút nemalo žiadny paket, sa zobrazuje ako tiché. Tak sa správa tichá sieť, ale aj
zrkadlová relácia, ktorá nič neposiela.

## Zahodené pakety

* **Zahodené počítačom** (zahodenia v jadre): DENIS nečítal pakety dosť rýchlo. Zrkadlite menej
  prevádzky, napríklad menej portov alebo jeden smer, alebo použite rýchlejší počítač.
* **Zahodené sieťovou kartou**: prijímací kruh karty bol plný. Veľkosť kruhu zistíte cez
  `ethtool -g <interface>` a zväčšíte cez `ethtool -G <interface> rx <size>`.

Zdroj sa nahlási, keď zahodenia tvoria aspoň 0,1 % paketov a aspoň 100 paketov. Všetko, čo DENIS
pri zdroji ukazuje, vychádza z paketov, ktoré prečítal.

## Čas zachytenia a oneskorenie analýzy

DENIS posudzuje každý paket podľa času, kedy bol zachytený, nie podľa chvíle, keď sa k nemu dostane. Desaťsekundové
okná prevádzky, časy zariadenia „first seen“ a „last seen“, tiché obdobia medzi opakovanými upozorneniami aj hodiny
pravidla sa riadia časom zachytenia. Po nápore prevádzky môže DENIS analyzovať trochu za sieťou; potom
dobehne a má dôjsť k rovnakým oknám a upozorneniam, k akým by došiel v reálnom čase, len neskôr. Keď je
detekcia o 256 okien prevádzky pozadu, ďalšie okno namiesto zahodenia čaká na miesto (od 4.8.0); kým
čaká, čaká aj zachytávanie, a ak vtedy sieťová karta alebo jadro zahodí pakety, tento čas sa zaznamená ako
medzera (nižšie). Okno, ktoré ani po minúte nenájde miesto (detekcia uviazla, nie je len pomalá), sa započíta
(`denis_flow_windows_dropped_total`) a zaznamená ako medzera. Jedno obmedzenie zostáva: správy vzdialených agentov a
pravidelné kontroly, kým 30 sekúnd nebol zachytený žiadny paket, sa posudzujú podľa vlastných hodín servera.

Pri viacerých rozhraniach zachytávania (hlavné a zrkadlá) DENIS analyzoval po čas zachytenia rozhrania,
ktoré je najviac pozadu. Rozhranie, ktorého zachytávanie 5 sekúnd nič nedoručí, kým ostatné áno, sa označí
ako **stalled** a už analýzu nezdržiava; čo doručí neskôr, sa stále analyzuje (počíta sa ako oneskorené, nikdy sa
nezahodí).

### Medzery v pokrytí

Obdobie, ktoré DENIS neanalyzoval úplne, sa zaznamená ako **medzera**, nikdy sa nečíta ako ticho: rámce, ktoré sieťová karta alebo
jadro zahodili skôr, než ich zachytávanie prečítalo (s počtom; medzera siaha po prvý rámec prečítaný po
strate), zaseknuté zachytávanie, rozhranie, ktorého zachytávanie nebežalo alebo bolo vypnuté, a okno
prevádzky, ktoré nebolo posúdené. Stav ukazuje počet a najnovšiu medzeru pod **Medzery v pokrytí**; `GET /api/health`
vypisuje 20 najnovších (`capture.analysis.gaps`: rozhranie, druh, od, do, počet; časy zachytenia sú unixové sekundy).
Zoznam sa drží v pamäti (1 000 najnovších) a po reštarte začína prázdny; čas, keď DENIS nebežal, sa
ako medzera nezaznamenáva. Medzera hlavného rozhrania (iná než vypnutie) a okno prevádzky, ktoré na niektorom rozhraní
nebolo posúdené, spôsobia, že zariadenia tejto inštalácie sa po medzere počas okna prítomnosti nehlásia ako
utíchnuté; rovnako aj analýza, ktorá je o viac než okno prítomnosti pozadu. Zrkadlo, ktoré je odpojené, odstránené,
vypnuté, stráca rámce alebo sa zasekáva, sa zobrazuje, ale prítomnosť ani automatizáciu celej lokality nepozastaví.
Automatické vynucovanie odmieta dôkazy, ktoré takáto medzera zasahuje (pozri [Vynucovanie](enforcement.md)).

**Čo stojí čakanie.** Keď je detekcia trvalo pomalšia než prevádzka (viac než desať sekúnd na posúdenie každého okna),
čakanie na ňu spomalí kolektor a potom samotné zachytávanie: kruh zachytávania sa zaplní a jadro zahadzuje rámce
každého druhu (aj prevádzku o adresách, DHCP a nových zariadeniach, nielen toky), pričom každá takáto strata sa zaznamená ako medzera. Pred 4.8.0
sa strácali len okná prevádzky. Stav to ukazuje ako okná, ktoré čakali (`flow_windows_waited`), a ako čakania na
plnom fronte pozorovaní.

Stav to ukazuje ako **Oneskorenie analýzy**: aktuálny čas mínus čas zachytenia, po ktorý DENIS analyzoval, a ten
čas zachytenia (`analysis_delay_seconds` a `analysed_until` v `GET /api/health`, `denis_analysis_delay_seconds` v
`/metrics`). Bežne je blízko nuly. Upozornenie si v `timestamp` ponecháva čas, kedy bolo vyvolané; keď sa líši
od času, podľa ktorého bolo posúdené, jeho podrobnosti nesú `observed_at` (unixové sekundy): pri okne prevádzky koniec
okna, pri ostatných upozorneniach čas zachytenia, po ktorý DENIS analyzoval, keď ich posudzoval. Konzola ho ukazuje ako
„observed …“ vedľa času upozornenia, keď sa tie dva líšia o viac než desať sekúnd.

## Nečitateľné a skrátené rámce

* **Nečitateľné** rámce majú sieťovú hlavičku, ktorú DENIS nevie prečítať. Zvyčajnou príčinou je zrkadlo, ktoré pridáva
  hlavičku, ktorú DENIS nerozbaľuje: tunel ERSPAN, GRE, VXLAN alebo Geneve (pozri [Zrkadlenie cez
  tunel](tunnel-mirroring.md)) alebo značku výrobcu. Poškodené rámce sa správajú rovnako.
* **Skrátené** rámce boli zachytené s menším počtom bajtov, než mali na linke. Chýba im obsah,
  takže sa nedajú prečítať názvy, odtlačky zariadení ani priemyselné správy. Zvýšte limit veľkosti paketu
  zrkadlovej relácie alebo na switchi vypnite orezávanie paketov (packet slicing).

Zdroj sa nahlási, keď je postihnutých aspoň 1 % jeho paketov a aspoň 100 rámcov.

## Promiskuitný režim odmietnutý

Keď ovládač zrkadlového rozhrania odmietne promiskuitný režim, DENIS tam vidí len broadcasty a prevádzku vlastného
počítača a Stav to hovorí (4.11.0). Použite inú sieťovú kartu alebo pri virtuálnom počítači povoľte promiskuitný režim na
jeho virtuálnom prepínači.

## Receive offload

Sieťová karta s receive offload (GRO alebo LRO) zlúči viacero paketov do jedného veľkého rámca skôr, než ho DENIS
uvidí. Rámec je väčší, než sieť dokáže prenášať. Počítanie bajtov stále funguje, ale priemyselné
dekodéry strácajú hranice pôvodných paketov a môžu prehliadnuť správy. DENIS to nahlási, keď zdroj
dostal aspoň 20 takýchto rámcov a posledný do jedného dňa. Vypnite offload na rozhraní
zachytávania:

```
ethtool -K <interface> gro off lro off
```

Urobte to trvalým vo svojej sieťovej konfigurácii, lebo reštart to neprežije. Rovnaká rada je v
[Sprievodcovi OT](ot-guide.md).

## Duplicitné pakety

Zrkadlová relácia, ktorá kopíruje oba smery dvoch portov komunikujúcich medzi sebou, odovzdá DENIS každý paket
dvakrát. Objemy prevádzky toho zdroja sa potom započítajú privysoko. DENIS predvolene kópie počíta (Nastavenia >
Zachytávanie, duplicitné pakety: počítať) a žiadne neodstraňuje. Varuje, keď je kópiami viac než 5 % skontrolovaných paketov.
Retransmisia nie je kópia: zvyčajne príde o stovky milisekúnd neskôr (a odstraňovanie sa nikdy nedotkne
paketov IPv6, paketov IPv4 s ID 0, segmentov TCP bez dát ani fragmentov, kde druhý paket môže vyzerať
presne ako kópia).

Najlepšia oprava je na switchi: zrkadlite jeden smer na port, alebo zrkadlite VLAN namiesto jej portov. Keď sa
switch zmeniť nedá, správca môže pre dané rozhranie zapnúť **Odstraňovať kópie** (Nastavenia >
Zachytávanie, odstraňovanie duplikátov po rozhraniach). DENIS potom druhú kópiu zahodí pred akoukoľvek analýzou a riadok
zdroja ukazuje, koľko ich odstránil. Nikdy neodstraňuje:

* priemyselnú správu (GOOSE, Sampled Values, PROFINET alebo TCP a UDP na priemyselnom porte), aby sa nestratil
  žiadny priemyselný príkaz;
* kópiu, ktorá prišla po inej linke (iné adresy Ethernetu alebo iná VLAN, ako na oboch stranách routera):
  nesie dôkaz vrstvy 2 o zariadení na tej strane, preto sa počíta a ponecháva;
* prvú kópiu ani nič na rozhraní, ktoré len počíta alebo je vypnuté.

Odstraňovanie nie je nikdy predvolene zapnuté a zapína sa po rozhraniach s potvrdením. Ak sa ukáže, že viac než 60 %
paketov rozhrania sú kópie (zdvojený prúd má 50 %), alebo jeho pevná tabuľka musí priskoro uvoľniť viac
než 10 % svojich paketov, DENIS to rozhranie prepne späť na samotné počítanie, zapíše to do
auditného záznamu a varuje v Stave, kým správca odstraňovanie znova nezapne.

Dve rozhrania zachytávania toho istého DENIS, ktoré vidia tú istú prevádzku, sa hlásia ako odhad („appear to see
the same traffic“). Pri zapnutom **Zlúčiť kópie naprieč rozhraniami zachytávania** DENIS hľadá paket aj v
tabuľke rozhrania s vyšším poradím (to označené, aby si kópiu ponechalo, potom hlavné rozhranie, potom podľa názvu):
rozhranie nastavené na odstraňovanie kópií zahodí paket, ktorý vyššie zaradené už doručilo; to, ktoré len počíta,
ho započíta. Funguje to len v rámci jedného DENIS. Kópie medzi agentom vzdialenej lokality a hlavným serverom sa
nezlučujú.

## Kam umiestniť senzor

* DENIS vidí prevádzku, ktorá dorazí na jeho port zachytávania. Na switchi k nemu prevádzka medzi dvoma inými zariadeniami
  nedorazí, pokiaľ ju switch nezrkadlí. S jediným sieťovým portom DENIS vidí to, čo ten port prijíma
  (broadcasty a prevádzku na počítač a z neho).
* Použite **zrkadlový port (SPAN)** na switchi alebo sieťový odbočovač (**TAP**) pripojený káblom do voľnej sieťovej karty
  počítača s DENIS a pridajte ho ako zrkadlo v Nastavenia > Zachytávanie. TAP doručí každý paket jednej linky,
  pod záťažou nikdy nič nezahodí a stojí zariadenie navyše. Port SPAN je zadarmo, ale môže zahadzovať pakety, keď zrkadlené
  porty nesú viac než cieľový port.
* Zrkadlo doručované cez sieť (RSPAN, ERSPAN, VXLAN) je opísané v [Zrkadlení cez
  tunel](tunnel-mirroring.md). ERSPAN a ostatné tunely sú predvolene vypnuté.
* Siete za routerom: ak zrkadlíte len porty jedného switcha, prevádzku smerovanej siete
  vidíte len tam, kde cez tie porty prechádza. Smerovaná sieť, na ktorej záleží, potrebuje vlastné zrkadlo (port
  routera alebo switch, ktorý ju nesie), alebo vlastný počítač na zachytávanie či agenta.
* Senzor umiestnite tam, kde prechádza prevádzka, na ktorej vám záleží: uplink k routeru vidí prevádzku medzi
  sieťami a do internetu, ale nie prevádzku vnútri jednej siete.

## Oba smery

Zrkadlo môže niesť prijaté pakety portu, odoslané pakety alebo oboje. DENIS nevie zmerať, čo z toho. Zrkadlo
jedného smeru ukazuje požiadavky, ale nie odpovede, alebo naopak, a toky potom vyzerajú
jednostranne. Na switchi zrkadlite oba smery každého portu (prijaté aj odoslané), ale každý paket raz (pozri
duplikáty vyššie). Na switchi Cisco je to kľúčové slovo `both`; iní výrobcovia to nazývajú „rx and tx“ alebo „ingress and
egress“.

DENIS to **odhaduje** z TCP konverzácií, ktoré vidí. TCP konverzácia má vždy dva smery (aj
jednosmerný prenos dostáva späť potvrdenia), takže konverzácia s aspoň 10 paketmi s bajtmi v jednom smere a žiadnymi
v druhom je znakom jednostranného pohľadu. Pre každé rozhranie zachytávania a vzdialenú sieť (/24) za posledných 30
minút: keď bolo videných aspoň 50 takýchto konverzácií a viac než 80 % z nich ukazuje ten istý jediný smer,
časť dvojicu uvedie pod **Prevádzka videná iba v jednom smere** a pridá zistenie, napríklad „on eth1
DENIS sees traffic from 10.0.20.0/24 towards 10.0.30.0/24 but almost none coming back“. Miestna strana sú
siete zúčastnených zariadení.

Je to odhad, takto označený, a nikdy nie upozornenie: niektoré siete smerujú odpovede zámerne cez inú linku
(asymetrické smerovanie) a vtedy rada neplatí. Kde platí, zrkadlite oba smery portu
alebo VLAN. Nič sa kvôli tomu nemeria po paketoch: DENIS počíta okná tokov, ktoré už uchováva. Konverzácie
vzdialenej lokality sa na hlavnom serveri neposudzujú.

## Siete

* **V sledovanej sieti nebolo videné žiadne zariadenie.** DENIS to odhaduje zo zariadení, ktoré pozná. Sieť môže byť
  tichá, nová alebo jej prevádzka nemusí dorazať na port zachytávania. Skontrolujte, že existuje zrkadlo portov alebo VLAN,
  ktorá ju nesie. Ak sa sieť už nepoužíva, odstráňte ju v Nastavenia > Zachytávanie, sledované
  siete.
* **Prevádzka zo siete, ktorá sa nesleduje.** DENIS videl rámce z adries mimo každej sledovanej
  siete a žiadne zariadenia z nich nezaznamenáva. Ak je to vaša sieť, pridajte ju (tlačidlo **Pridať ako monitorovanú…**
  otvorí nastavenie); ak je to vonkajšia prevádzka, napríklad internetová strana routera, nechajte ju.

## VLAN

Ak vypíšete VLAN, ktoré má rozhranie niesť (na stránke **Očakávané VLAN…**), DENIS porovná zoznam s
VLAN videnými za posledných 24 hodín:

* VLAN zo zoznamu, ktorá nebola videná: switch ju možno nezrkadlí. Pridajte ju do monitorovacej relácie alebo
  skontrolujte, že ju nesie trunk. Tichá VLAN vyzerá rovnako;
* videná VLAN, ktorá v zozname nie je: len informácia.

DENIS pozná VLAN len vtedy, keď k nemu rámce dorazia so značkou VLAN (pozri [Zrkadlenie cez
tunel](tunnel-mirroring.md#rspan-a-rámce-s-vlan-tagom)); sieťová karta na Linuxe môže značku odstrániť.

## IPv6

Prevádzka IPv6, ktorá dorazí na port zachytávania, kým DENIS beží s vypnutým IPv6, sa neanalyzuje. DENIS ju
spočíta v krátkej vzorke a povie vám to. Aby sa zahrnula, spustite DENIS s `--ipv6`.

## Vzdialené lokality

Agent vzdialenej lokality posiela hlavnému serveru svoje zariadenia a toky, ale v tejto verzii nie svoje
počítadlá zachytávania. Jeho zdroje zachytávania uvidíte v konzole danej lokality. Stránka ukazuje, kedy agent naposledy
hlásil, a varuje, keď mlčí viac než 15 minút.

## Pre integrácie

`GET /api/visibility?site=` vráti tú istú správu ako JSON (pozri [referenciu API](api.md)): zdroje,
siete, VLAN, zistenia s ich textom, hodnotami a odkazom na tohto sprievodcu a históriu. Token
potrebuje na čítanie oblasť Network.

<!-- source-sha256: 9eb00ec57570d3c1d1a9f9fb982b0928ddd62268198ce402a0ff58aed945897d -->
