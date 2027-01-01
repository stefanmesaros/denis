# Zoznamy hrozieb

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/threat-lists.md).*

Zoznamy hrozieb sú zoznamy adries, sietí, doménových mien a webových adries, ktoré pridávate sami, popri zdrojoch v
*Nastavenia → Dáta → Zdroje zoznamov hrozieb*, čítané zo súboru, ktorý vložíte alebo nahráte, z webovej
adresy, zo servera TAXII 2.1 alebo zo zdroja MISP. DENIS nedodáva žiadny zoznam a zo zoznamu, ktorý ste
nevytvorili, nič nesťahuje. Za zoznamy, ktoré pridáte, zodpovedáte vy. Táto stránka opisuje, čo v tejto verzii
existuje: zoznamy, ich limity a nastavovacie API, obrazovku, na ktorej ich spravujete, formáty a pravidlá
sťahovania, detekčné pravidlá, ktoré ich používajú, blokovanie zo zoznamu a čo to stojí.

## Zoznamy, limity a nastavovacie API

**Zoznam** má názov (1 až 60 znakov, jedinečný bez ohľadu na veľkosť písmen), zdroj, akciu a niekoľko nastavení.

| Nastavenie | Význam | Predvolené |
|---|---|---|
| Zdroj | `paste`, `file`, `url`, `taxii` alebo `misp`: odkiaľ prichádzajú záznamy | žiadne, vyberáte vy |
| Akcia | `alert`; `prepare_block` (upozorniť a pripraviť blokovanie, ktoré čaká na schválenie); `auto_block` (automatické blokovanie, **experimentálne**; od 4.7.0 jeho výber potrebuje správcu, ktorý smie blokovať meno, a heslo, pozri nižšie) | `alert` |
| Interval obnovovania | 15 minút až 30 dní, pre zdroje, ktoré sa sťahujú | denne |
| Vekový limit | dni, po ktorých sa záznam, ktorý už nebol videný a nemá vlastnú expiráciu, prestane počítať; 0 nikdy | 30 |
| Typy záznamov | ktoré z adresa, doména a url smie zoznam obsahovať | všetky |
| Stĺpec CSV | pre formát `csv`: stĺpec so záznamami, názov v hlavičke alebo pozícia od 0 | prvý |
| Povoliť internú adresu | adresa, z ktorej sa zoznam sťahuje, smie byť vo vašej sieti | vypnuté |
| Povoliť obyčajné http | adresa, z ktorej sa zoznam sťahuje, smie byť `http` | vypnuté |
| HTTPS adresa sa počíta ako jej hostiteľ | pozri „Čo senzor vidí“ | vypnuté |
| Holá doména pokrýva aj to pod ňou | pozri „Záznamy“ | vypnuté |
| Skóre | skóre upozornenia zo zoznamu | 80 |

Od 4.7.0 si výber `auto_block` pýta od človeka to, čo automatická voľba pravidla: správcu, ktorý smie konať a má
oprávnenie blokovať meno, a heslo (`password` v požiadavke; bez neho `400 password_required`). To isté platí pre
zmenu zoznamu, ktorý už blokuje sám, ktorá mení, čo blokuje: jeho zdroj (druh, adresa, súbor, zbierka), ako sa číta
(formát, stĺpec CSV, typy záznamov, zaškrtnutia) alebo jeho opätovné zapnutie, a pre opätovné zapnutie *Používať
moje vlastné zoznamy*, keď je taký zoznam zapnutý (všetky zoznamy boli vypnuté, takže začne znova blokovať). Jeho
názov, skóre, interval ani vypnutie nič navyše nežiadajú. V konzole prepínač alebo zmena, ktorá potrebuje heslo,
oň požiada v malom dialógu. Záznamy vloženého alebo súborového zoznamu, ktorý blokuje sám, posiela iba správca,
ktorý smie blokovať meno. Auditný záznam `threat_list.update` zaznamenáva akciu pred a po.

### Skúšobné obdobie zoznamu, ktorý blokuje sám

Od 4.7.0 zoznam nastavený na `auto_block` prechádza rovnakým skúšobným obdobím ako pravidlo nastavené na
automatickú reakciu. Počas neho zoznam sám nič neblokuje: keď by automatizácia zablokovala meno zo zoznamu, DENIS
zapíše, čo by urobil (cez ktorý konektor, na ako dlho, alebo prečo by nekonal), najviac raz na pripravené
blokovanie a deň, a pripravené blokovanie ďalej čaká na človeka ako pri `prepare_block`. Skúšobné obdobie prejde po
najmenej 7 dňoch, najmenej 3 záznamoch „by zablokoval“ (záznamy zariadenia z jedného dňa sa počítajú raz), najmenej
jednom posúdenom zázname a najmenej 90 % z posúdených správnych a žiadnom posúdení „nesprávne zariadenie“ za
posledných 7 dní. Potom ho správca, ktorý smie konať a má oprávnenie blokovať meno, zapne naozaj heslom a napísanou
frázou AUTOMATIC ENFORCEMENT, kým sú zapnuté vynucovanie, oba laboratórne prepínače aj automatizácia pravidlami.
Od tej chvíle zoznam blokuje sám, za každou bránou automatizácie, to, čo sa s ním zhoduje od toho okamihu;
blokovanie pripravené počas skúšobného obdobia ďalej čaká na človeka, aj keď sa zariadenie so zoznamom zhodne znova
po spustení zoznamu naostro (od 4.7.0 DENIS porovnáva okamih, keď bolo blokovanie pripravené, nie poslednú zhodu;
blokovanie pripravené v tej istej sekunde, keď sa zoznam spustil naostro, tiež čaká na človeka). Keď o ňom človek
rozhodol, nová zhoda pripraví nové blokovanie, ktoré zoznam použije sám. Tesne pred prvým zápisom DENIS zoznam
prečíta ešte raz: zoznam, ktorý bol medzitým vypnutý, odstránený, nastavený na inú akciu alebo vložený do nového
skúšobného obdobia, nepošle nič (od 4.7.0).

* **Čo začne nové skúšobné obdobie:** výber `auto_block` a zmena toho, čo taký zoznam blokuje: jeho zdroj (druh,
  adresa, súbor, zbierka), ako sa číta (formát, stĺpec CSV, typy záznamov, zaškrtnutia), od 4.7.0 vekový limit,
  ktorý záznamy drží dlhšie (zvýšený alebo nastavený na nikdy), a zadanie alebo nahradenie jeho prihlasovacieho
  údaja (iný účet zdroja môže vidieť iné záznamy; DENIS nevie odlíšiť obnovený kľúč od iného účtu). Jeho názov,
  skóre, interval, nižší vekový limit, odstránenie prihlasovacieho údaja, vypnutie či opätovné zapnutie skúšobné
  obdobie (alebo stav naostro) zachovajú. Výber inej akcie ho ukončí.
* **Návrat na staršiu verziu, kým je zoznam v skúšobnom období:** starší DENIS skúšobné obdobie nepozná a
  zablokoval by každú zhodu takého zoznamu sám. Preto od 4.7.0 prvé uloženie, ktoré zoznam vloží do skúšobného
  obdobia, zvýši spodnú hranicu kompatibility databázy na 4.7.0 ([Prevádzka](operations.md), „Návrat z V76“): 4.6.x
  databázu namiesto toho odmietne a zabudovaný aktualizátor pri návrate obnoví kópiu urobenú pred aktualizáciou.
  Zoznam spustený naostro (človekom alebo povýšením) ju nezvyšuje a databáza bez zoznamu v skúšobnom období si
  hranicu ponechá. Ak sa chcete vrátiť bez obnovy, zastavte DENIS a spustite `denis secrets undo-v77`: vráti každý
  zoznam, ktorý blokuje sám, na `prepare_block` (každé blokovanie čaká na človeka), pokiaľ jeho uložené skúšobné
  obdobie nie je čitateľné a neuvádza čas spustenia naostro (zoznam v skúšobnom období, zoznam bez textu skúšobného
  obdobia a zoznam, ktorého text sa nedá prečítať, sa vrátia všetky), a v jednej transakcii hranicu zníži.
* **Zoznam bez skúšobného obdobia** (zapísaný staršou verziou DENIS do tej istej databázy) sám neblokuje; jeho
  uloženie skúšobné obdobie začne.
* **Zoznamy, ktoré blokovali samy pred 4.7.0**, blokujú samy od začiatku ďalej, bez skúšobného obdobia: povýšenie
  spustí naostro každý zoznam nastavený na `auto_block`, zapnutý aj vypnutý, a koná pri každej zhode, aj pri takej,
  ktorú videl pred povýšením, ako predtým. Konzola hovorí „Blokuje sám, ako pred DENIS 4.7.0.“ Zoznam nastavený na
  `auto_block` po povýšení, alebo zmena toho, čo taký zoznam blokuje, začne skúšobné obdobie ako vyššie.
* **Uvoľnenie** blokovania, ktoré zoznam urobil, je vždy možné, nech sa jeho stav skúšobného obdobia zmení
  akokoľvek.

V konzole zoznam ukazuje svoj stav skúšobného obdobia vedľa akcie; **Skúšobné obdobie** otvorí záznamy, kde sa
každý posúdi (správne, nemal konať, nesprávne zariadenie), a keď skúšobné obdobie prejde, formulár na spustenie
naostro. Schválenie alebo zamietnutie pripraveného blokovania zo zoznamu záznam neposudzuje, na rozdiel od
pravidla. API: `GET /api/threat-lists/{id}/trial` a `POST /api/threat-lists/{id}/trial/go-live`
([API](api.md)); záznam sa posudzuje cez `POST /api/nac/rule-trials/{id}/judge`. Záznamy sa uchovávajú
90 dní. Auditné záznamy: `nac.list_trial.would` (každý záznam), `nac.rule_trial.judged` (s `list_id`) a
`threat_list.trial.live`.

Akcia sa ukladá a zobrazuje. Upozornenie vytvárajú detekčné pravidlá a pre `prepare_block` a `auto_block` zaradia
do fronty pripravené blokovanie (pozri „Pravidlá“ a „Čo robí blokovanie zo zoznamu“). Stav zoznamu ukazuje, kedy bol
naposledy stiahnutý, poslednú chybu, koľko záznamov každého druhu obsahuje a koľko pamäte používa skompilovaný
index.

API dáva každému zoznamu jeden `state` s `reason` a `next_actions` (4.5): `all_off` (globálny prepínač je vypnutý;
ďalšia akcia `enable_lists`), `off` (`enable`), `fetching`, `problem` (`refresh` alebo `send_entries` a `edit`),
`waiting_first_fetch` (`refresh`), `no_entries` (`send_entries`), `rule_off`, `rule_unknown` (4.10.1), `stale` a `working`. `rule_off` sa
uvádza namiesto `working`, keď nebeží žiadne detekčné pravidlo, ktoré používa typy záznamov zoznamu: dôvod
`rule_not_switched_on` pre pravidlo, ktoré je v tomto vydaní nové a nikto ho ešte nezapol (pri povýšení tri
pravidlá zoznamov prídu vypnuté), `rule_switched_off` pre vypnuté; ďalšia akcia `open_rules`. Stačí jedno bežiace
pravidlo (zoznam mien a adries so zapnutým pravidlom adries nie je `rule_off`). `rule_unknown` (dôvod `rules_unreadable`) sa tam uvádza vtedy, keď sa nastavenia pravidiel
nedali prečítať, takže DENIS nevie určiť, či zoznam nejaké pravidlo používa. `stale` sa uvádza namiesto
`working` pre sťahovaný zoznam, ktorého posledné úspešné stiahnutie je staršie než tri intervaly a hodina (dôvod
`no_recent_success`, ďalšia akcia `refresh`); vložený alebo nahraný zoznam nikdy nie je zastaraný.

**Obmedzenia** (celkový počet môžete znížiť, žiadny zvýšiť): 100 zoznamov; 500 000 záznamov v jednom zozname;
2 000 000 záznamov vo všetkých zoznamoch; 64 MiB textu záznamov v jednom zozname; jedno stiahnutie najviac 32 MiB.
Zápis, ktorý by limit prekročil, sa odmietne celý a staré záznamy ostanú. O pamäti a rýchlosti pozri „Čo to
stojí“.

**Prihlasovací údaj.** Zoznam, ktorý ho potrebuje (token, API kľúč alebo `user:password`), ukladá iba *názov*
zapečateného tajomstva, `threat_list.credential.<id>`. Tajomstvo sa zapečatí ako každé tajomstvo konektora, zo
zálohy sa predvolene vynecháva (oznámenie po obnovení oň požiada znova), API ho nikdy nevráti a nikdy sa nezapíše do
riadka logu ani do auditného záznamu. Nastavuje ho správca v konzole, nie API token a nikdy cez správcovský kanál
MSP. Adresa, z ktorej sa zoznam sťahuje, sa zobrazuje bez reťazca dotazu, pretože v ňom býva token, a nesmie
obsahovať používateľské meno ani heslo; cez správcovský kanál MSP sa aj segment cesty, ktorý vyzerá ako token
(dlhý, písmená zmiešané s číslicami), zobrazuje ako `***`. Od 4.8.0 riadok zoznamu drží adresu bez dotazu a
používateľského mena; úplná adresa je zapečatená ako prihlasovací údaj (`threat_list.url.<id>`) a vynechaná zo zálohy
urobenej bez tajomstiev: po takom obnovení ju oznámenie po obnovení uvedie a zoznam sa nesťahuje, s hlásením „enter
the address again“, kým sa adresa nezadá znova (od 4.9.0; 4.8.0 stiahol adresu bez dotazu a zlyhal). Po návrate na
4.7.x na tej istej databáze zoznam, ktorého adresa mala dotaz, sťahuje adresu bez neho a zlyhá v Stave, kým sa
adresa nezadá znova. **Prihlasovací údaj sa posiela iba cez https**: zoznam s obyčajnou adresou `http` ho mať
nemôže (vytvorenie s ním, jeho nastavenie alebo volanie „Načítať zbierky“ s ním sa odmietne vetou, ktorá to hovorí,
a zoznam, ktorý ho má ešte zo staršej verzie, sa nesťahuje, kým adresa nie je https alebo sa údaj neodstráni). Pred
4.5.0 sa prihlasovací údaj zoznamu so zaškrtnutým „povoliť obyčajné http“ posielal cez obyčajné http. Adresa
servera TAXII alebo zdroja MISP (nie jednej exportovanej udalosti `.json`) nemá časť s dotazom, pretože
nasledujúce požiadavky sa z nej skladajú bez dotazu: kľúč dajte do poľa pre prihlasovací údaj.

**Záznamy.** Každý záznam sa ukladá v jednej kanonickej podobe, takže tá istá vec napísaná dvoma spôsobmi je jeden
záznam:

* *Adresa a sieť*: `203.0.113.9`, `198.51.100.0/24`, `2001:db8::/48`. Hostiteľské bity siete sa vynulujú, `/32` a
  `/128` sú jednotlivé adresy, IPv4-mapovaná adresa je IPv4 adresa, `/0` sa odmietne, sieť širšia než `/8` (IPv4)
  alebo `/16` (IPv6) sa odmietne ako „príliš široká“ (jeden zlý riadok by pokryl veľkú časť internetu), rovnako
  nešpecifikované, loopback, multicast a broadcast adresy.
* *Doména*: malé písmená, bez koncovej bodky, medzinárodné názvy v Punycode (`bücher.de` je `xn--bcher-kva.de`).
  `*.example.com` a `.example.com` znamenajú meno a všetko pod ním; holé meno znamená iba to meno, ak zoznam nemá
  zaškrtnuté „holá doména pokrýva aj to pod ňou“. Meno uvedené aj holé, aj s `*.` je jeden záznam, ktorý pokrýva to
  pod ním, nech je v poradí prvé ktorékoľvek, pri obnovení aj pri prírastkovom stiahnutí. Jednoslovné meno (`com`)
  a verejná prípona (`co.uk`) sa odmietnu, aby jeden zlý riadok nemohol zodpovedať každému menu. Mapovanie
  medzinárodných mien je zjednodušené (bez úplnej tabuľky UTS 46): mená, ktoré nemapuje, sa odmietnu alebo ponechajú,
  ako boli napísané, nikdy sa nezhodnú ako iné meno.
* *Webová adresa*: iba `http` a `https`. Hostiteľ malými písmenami, predvolený port a fragment sa vypustia,
  používateľské meno a heslo sa vypustia, cesta sa normalizuje a koncová lomka sa vypustí. Bez dotazu záznam
  pokrýva svoju cestu a všetko pod ňou; s dotazom iba presne ten dotaz.

Záznamy, ktoré možno odmietnuť, sa počítajú podľa dôvodu a nikdy sa potichu nezahadzujú.

**Čo senzor vidí.** Senzor vidí meno v DNS odpovedi, názov servera TLS spojenia, keď nie je skrytý, a hostiteľa a
cestu obyčajnej požiadavky HTTP. Cestu požiadavky HTTPS nevidí. Webová adresa `https` preto nezodpovedá ničomu a
zoznam ukazuje, koľko ich obsahuje. Zaškrtnutie „HTTPS adresa sa počíta ako jej hostiteľ“ namiesto toho urobí z
hostiteľa takého záznamu presné meno (alebo adresu).

**Porovnávanie.** Zapnuté zoznamy sa skompilujú do jedného indexu iba na čítanie, ktorý sa pri prestavbe vymení
celý, takže vyhľadávanie nikdy nevidí rozpracovaný zoznam. Meno sa zhoduje na hraniciach častí (`notevil.com` sa
nikdy nezhodne s `evil.com`); vyhráva najšpecifickejší záznam a pri rovnakom mene zoznam vytvorený ako prvý.

**Nastavovacie API.** Pozri [stránku API](api.md): `GET/PUT /api/threat-lists` (prepínače, limity a každý
zoznam), `POST /api/threat-lists`, `GET/PUT/DELETE /api/threat-lists/{id}` a
`PUT/DELETE /api/threat-lists/{id}/credential`, `POST /api/threat-lists/{id}/test` a `.../refresh` (pozri
„Obnovovanie a starnutie“), `POST /api/threat-lists/{id}/entries` (pozri „Vložené a nahraté zoznamy“) a
`POST /api/threat-lists/collections` (pozri „Výber zbierok TAXII“). Patria správcovi, vrátane čítaní; API token sa k
žiadnemu nedostane; vytvorenie či zmena zoznamu a každý prihlasovací údaj sa cez správcovský kanál MSP odmietnu.

## Formáty

Každý formát sa číta rovnako: zoznam sa skontroluje proti limitom, každý záznam sa ponechá tak, ako ho zoznam dal
(orezaný, zneškodnenia zrušené, ohraničený), a odovzdá normalizátoru a čokoľvek, čo sa nedá použiť, sa **spočíta
podľa dôvodu** a po stiahnutí zobrazí („12 riadkov: nie je adresa, sieť, meno ani URL“). Jeden zlý riadok zoznam
nikdy nezhodí. Zoznam, ktorý sa nedá prečítať ako celok (nie je JSON, ktorý formát potrebuje, je uťatý uprostred,
vnorený príliš hlboko, nad limit veľkosti), zlyhá a predchádzajúca sada sa používa ďalej.

Limity platné pre každý formát (konzola ich môže pre zoznam znížiť, nikdy zvýšiť):

| Limit | Hodnota |
|---|---|
| Veľkosť stiahnutia alebo súboru (po rozbalení) | 32 MiB |
| Záznamy na zoznam | 500 000 (ďalšie sa zahodia a zoznam sa označí ako orezaný) |
| Jedna hodnota | 4 KiB |
| Jeden textový riadok | 8 KiB (dlhšie riadky sa preskočia bez čítania) |
| Vnorenie JSON | 16 úrovní |
| Prezerané stĺpce CSV | 64 |
| Strany TAXII na stiahnutie | 100 |
| Udalosti MISP na stiahnutie | 1 000, každá najviac 5 MiB |

Text musí byť UTF-8; riadok, ktorý nie je, sa preskočí. Značka poradia bajtov a konce riadkov Windows nevadia.

### Obyčajný text

Jeden záznam na riadok. Prijíma sa: adresa IPv4 alebo IPv6, sieť v zápise CIDR (`203.0.113.0/24`), DNS meno, URL so schémou (`http`, `https`) alebo bez nej (`bad.example/path`, číta sa ako `http`), `address:port` a `name:port` (port sa
vypustí), `*.example.com` a `.example.com` (meno a všetko pod ním) a riadky súboru hosts (`0.0.0.0 bad.example`,
berie sa každé meno za adresou; `localhost` a podobné sa preskočia). Zneškodnené podoby sa čítajú ako skutočné:
`hxxp://`, `hxxps://`, `evil[.]example`, `evil(.)example`, `evil[dot]example`, `[:]`, `[://]`.

Riadky komentárov začínajú `#`, `;` alebo `//`; ` # note` alebo ` ; note` za záznamom sa odreže. Z bežného riadka
sa použije iba prvý token. Preskočené a spočítané: riadky príliš dlhé alebo nie v UTF-8, jednoslovné mená
(`localhost`, hashe), neplatné adresy (`999.1.1.1`), iné schémy URL (`ftp:`, `javascript:`, `file:`).

### CSV a iný oddeľovaný text

Vyberte stĺpec s indikátorom podľa **názvu v hlavičke** (bez ohľadu na veľkosť písmen) alebo podľa **pozície** (od
0); voliteľne stĺpec pre označenie a stĺpec pre čas expirácie (RFC 3339, napríklad `2030-01-01T00:00:00Z`,
`2030-01-01 10:00:00`, alebo sekundy Unix). Oddeľovač (čiarka, tabulátor, bodkočiarka, zvislá čiara) sa zistí
sám, ak ho nenastavíte. Riadok hlavičky sa zistí, keď vyberáte podľa názvu, alebo keď bunka prvého riadka nie je
indikátor; môžete aj povedať, či tam je, alebo nie je. Hlavičke zapísanej ako komentár tesne nad údajmi
(`# first_seen,dst_ip,...`, ako to robia niektoré verejné zdroje) sa rozumie, keď vyberáte podľa názvu. Zoznam môžete
obmedziť na jeden druh (všetky hodnoty iných druhov sa potom preskočia).

Polia môžu byť v úvodzovkách (`"a,b"`, `""` pre úvodzovku). Záznam je jeden riadok: pole v úvodzovkách, ktoré
pokračuje cez zalomenie riadka, sa nepodporuje. Bunky sú text, nikdy sa nevyhodnocujú: bunka, ktorá začína `=`
alebo `@`, je iba hodnota, ktorá nie je indikátor, a preskočí sa. Riadky s príliš málo stĺpcami sa preskočia a
spočítajú.

### STIX 2.1

Balík (`{"type":"bundle","objects":[...]}`), `objects` odpovede TAXII alebo pole objektov. Používajú sa iba objekty
`indicator` a iba sieťové indikátory. Vzor číta malý čítač, ktorý pozná:

* `[ipv4-addr:value = '198.51.100.1']`, aj so sieťou (`'198.51.100.0/24'`) alebo `ISSUBSET '...'`,
* `ipv6-addr:value`, `domain-name:value`, `url:value`,
* `IN ('a.example','b.example')`,
* `OR` medzi porovnaniami v jednej zátvorke alebo medzi výrazmi v zátvorkách. Vetva, ktorá je niečo iné (hash
  súboru), sa spočíta a čitateľné vetvy sa ponechajú.

Vzory, ktoré čítač nevie prečítať, sa **preskočia a spočítajú, nikdy sa nehádajú**: `AND` a `FOLLOWEDBY` (kombinácia
sama nie je indikátor), `NOT`, `!=`, `LIKE`, `MATCHES`, zátvorky, časové kvalifikátory (`START ... STOP`), hashe
súborov, procesy, kľúče registra a hodnoty, ktoré nezodpovedajú svojmu typu. Preskočia sa a spočítajú aj: odvolané
(`revoked`) indikátory, zastarané (`x_mitre_deprecated`, `deprecated` true alebo štítok `deprecated`),
`pattern_type` iný než `stix` (Snort, YARA, ...), expirované (`valid_until` v minulosti) a, ak nastavíte minimum,
tie s nižšou `confidence` (indikátory bez nej sa ponechajú). `valid_from`, `valid_until`, `modified`, `confidence`,
`name` a id objektu sa prenášajú ďalej.

### TAXII 2.1

Zadajte objavovaciu adresu (`https://taxii.example/taxii2/`) alebo priamo koreň API a voliteľne zbierku (id alebo
názov; ak má server presne jednu čitateľnú zbierku, použije sa). DENIS sa pýta s
`Accept: application/taxii+json;version=2.1`, nasleduje `more` / `next` stranu po strane a po prvom úplnom
stiahnutí posiela `added_after`, takže prichádzajú iba nové objekty. Zbierka väčšia než jedno stiahnutie (100 strán,
32 MiB alebo 120 s) sa načíta po častiach: čo jedno stiahnutie prečítalo, sa uloží, odpoveď a log úlohy povedia, že
zoznam je **načítaný iba čiastočne**, a ďalšie stiahnutie pokračuje za poslednou prečítanou stranou (`added_after`
tej strany), kým sa zbierka neprečíta celá. Stiahnutie takto orezané bez dátumu, od ktorého pokračovať, nič nezmení
a povie prečo. Zastaví sa hneď, ako dosiahne limit záznamov, namiesto čítania zvyšných strán. Prihlasovacie údaje:
basic, bearer token alebo hlavička s API kľúčom. Posielajú sa iba hostiteľovi, ktorého ste zadali; koreň API na
inom hostiteľovi sa žiada bez nich.

### Zdroj MISP

Dve rozloženia. **Rozloženie zdroja** je `manifest.json` plus jeden `<uuid>.json` na udalosť (zadajte adresu
manifestu alebo jeho priečinka); udalosti sa čítajú od najnovších a neskoršie stiahnutie číta iba udalosti zmenené
od posledného. Jedno stiahnutie prečíta najviac 1 000 najnovších udalostí: zdroj, ktorý ich uvádza viac, sa uloží s
nimi, odpoveď a log úlohy povedia, že je **načítaný iba čiastočne**, a neskoršie stiahnutia čítajú udalosti zmenené
od najnovšej prečítanej (staršie udalosti sa nečítajú, rovnako ako pri limite záznamov). **Jedna udalosť alebo
export atribútov** sa číta priamo: `{"Event":{...}}`, `{"response":[{"Event":...}]}`, `{"Attribute":[...]}`,
`{"response":{"Attribute":[...]}}` alebo obyčajné pole atribútov. Jeden prvok dokumentu (napríklad obal udalosti v
obyčajnom poli) smie obsahovať najviac 200 000 vnorených atribútov, objektov a udalostí; dokument nad to sa odmietne
(„a MISP event holds more nested elements than the limit“) a v zdroji sa ten súbor udalosti počíta ako súbor,
ktorý sa nepodarilo prečítať.

Použité typy atribútov: `ip-src`, `ip-dst`, `domain`, `hostname`, `url` a zložené `ip-src|port`, `ip-dst|port`,
`hostname|port` podľa prvej časti a `domain|ip` podľa oboch častí (meno aj adresa). Atribúty vo vnútri objektov
udalosti sa zahŕňajú. Používajú sa iba atribúty s nastaveným `to_ids`, pokiaľ to pre zoznam nevypnete; odstránené
atribúty sa preskočia. Iné typy (hashe, e-maily, ...) sa počítajú ako „typ atribútu sa nepodporuje“. `timestamp`
atribútu sa ponecháva pre vekový limit. REST vyhľadávanie MISP, OpenIOC, zónové súbory RPZ, pravidlá Suricata/Snort
a hashe sa v tejto verzii nečítajú.

## Vložené a nahraté zoznamy

Zoznam so zdrojom `paste` alebo `file` nemá adresu: jeho záznamy posiela správca, ako text vložený do konzoly alebo
súbor vybraný v počítači (`POST /api/threat-lists/{id}/entries`, telo požiadavky je text alebo súbor; `path` zoznamu
`file` je iba názov, ktorý konzola zobrazuje, DENIS na stroji žiadny súbor nečíta). Záznamy prejdú čítačom zvoleného
formátu (`?format=`, predvolene vlastný formát zoznamu: `auto` rozpozná obyčajný text, STIX alebo MISP; zoznam CSV
používa svoj `csv_column`), normalizátorom, typmi záznamov a vekovým limitom zoznamu a potom rovnakým zápisom v
jednej transakcii a výmenou indexu ako obnovenie. `?mode=replace` (predvolené) urobí z tela celý zoznam, `?mode=add`
pridá k tomu, čo zoznam má, `?column=` pomenuje stĺpec CSV iba pre toto volanie, `?dry_run=true` číta a počíta a nič
nemení. Limity sú ako pri sťahovanom zozname: 32 MiB na telo (nad to `413`), 500 000 záznamov v zozname, 2 000 000
vo všetkých zoznamoch. Telo, ktoré sa nedá prečítať, nemá použiteľný záznam alebo by prekročilo limit, nič nezmení:
staré záznamy ostanú, odpoveď povie prečo (`ok: false`) a zoznam ukáže chybu. Najviac desať ručných volaní (test,
refresh, entries, collections) za minútu. Auditný záznam (`threat_list.entries`) obsahuje id zoznamu, režim,
veľkosť, áno alebo nie a počty, nikdy ani bajt obsahu. Prijíma sa iba telo bez formulára (`415` pre `multipart`):
konzola posiela súbor samotný.

## Výber zbierok TAXII

`POST /api/threat-lists/collections` sa pýta servera TAXII 2.1, aké zbierky má, pre tlačidlo „Načítať zbierky“.
Telo je `{"url", "credential"?, "allow_http"?, "allow_internal"?}`; odpoveď uvádza `id`, `title`, `description` a či
ich účet môže čítať. Nič sa neukladá (žiadny zoznam, nastavenie ani tajomstvo), adresa ani prihlasovací údaj nie sú
v žiadnej odpovedi ani auditnom zázname a volanie používa rovnaký sťahovač a pravidlá adries ako zoznam, s dvoma
zaškrtnutiami danými pre toto volanie. Konzola potom každú zaškrtnutú zbierku pridá ako samostatný zoznam s
prihlasovacím údajom zapečateným raz pre každý zoznam.

## Používanie obrazovky

*Nastavenia → Dáta → Zdroje zoznamov hrozieb*, pod zabudovanými zdrojmi (abuse.ch, Spamhaus, Tor),
skupina **Vaše vlastné zoznamy**. Iba správcovia; editor alebo čitateľ namiesto nej uvidí krátku poznámku.

**Hore.** *Používať moje vlastné zoznamy* je prepínač pre všetky vaše zoznamy (vypnuté: nič sa neporovnáva ani
nesťahuje, zoznamy a ich záznamy ostávajú). Pod ním riadok hovorí, čo prepínač stojí: pamäť, ktorú práve používa,
vzatú z porovnávacej tabuľky (`index.memory_bytes`), a namerané čísla z „Čo to stojí“ nižšie. Potom *{n} z {max}
použitých záznamov* voči stropu, pruh, pamäť na porovnávanie a koľko zo 100 zoznamov existuje. Poznámka hovorí, že
zoznam niečo robí iba, keď ho používa detekčné pravidlo, s tlačidlom na stránku Pravidlá, kde pravidlá pre zoznamy
čakajú vypnuté, kým ich nezapnete.

**Tabuľka.** Jeden riadok na zoznam: *Názov* (s adresou bez dotazu alebo id zbierky), *Zdroj*, *Stav* (*V poriadku*,
*Vypnuté*, *Práve sa sťahuje*, *Čaká na prvé stiahnutie*, *Zatiaľ žiadne záznamy*, *Problém pri poslednom sťahovaní*
s krátkou chybou, *Nepoužíva sa: detekčné pravidlo pre tento zoznam je vypnuté* s tlačidlom na stránku Pravidlá
alebo *Dlho žiadne úspešné stiahnutie*; zaškrtávacie políčko *Zapnuté* vedľa zoznam prepína), *Posledné
stiahnutie*, *Záznamy* (podľa druhu; `https` adresy sa počítajú, pretože senzor ich cestu porovnať nevie), *Akcia*
(*Iba upozorniť*, *Upozorniť a pripraviť blokovanie*, *Automatické blokovanie* so značkou experimentálne),
*Ďalšie stiahnutie* a *Pamäť* (podiel zoznamu na tabuľke, odhad). Úzka obrazovka zobrazí každý zoznam ako kartu.
Tlačidlá pre zoznam:

* **Test** stiahne a prečíta zoznam a ukáže, čo by ponechal a čo preskočil, podľa druhu a dôvodu, s niekoľkými
  vzorkami bez častí dotazu. Nič nemení. Pri vloženom alebo nahranom zozname otvorí dialóg záznamov, ktorého
  *Otestovať (nič nemeniť)* urobí to isté pre zadaný text alebo súbor.
* **Aktualizovať teraz** stiahne hneď (webová adresa, TAXII, MISP). **Poslať záznamy** (vložené a nahraté zoznamy)
  záznamy nahradí alebo k nim pridá.
* **Upraviť** mení všetko okrem druhu zdroja. Adresa a prihlasovací údaj sa dajú iba zapisovať: dialóg ukazuje
  adresu bez dotazu a prihlasovací údaj nikdy; *Zachovať uložené prístupové údaje* je predvolené, *Odstrániť* a
  *Používateľské meno a heslo* / *Kľúč alebo token* ho menia. Prihlasovací údaj patrí jednému serveru: keď úprava
  zoznam nasmeruje na iný server (iná schéma, hostiteľ alebo port v adrese) alebo iný druh zdroja, uložený údaj sa
  odstráni a zoznam sa vypne (`credential_cleared: true` v odpovedi); zadajte údaj pre nový server a zoznam znova
  zapnite. Zmena adresy, druhu, zbierky, formátu, stĺpca CSV, typov záznamov alebo dvoch volieb čítania urobí zoznam
  hneď splatným a jeho ďalšie stiahnutie úplným, bez validátorov a kurzora (`source_changed: true`); keď sa zmení
  samotný zdroj (adresa, druh alebo zbierka), záznamy starého zdroja sa odstránia.
* **Odstrániť** sa najprv opýta a povie, čo zmizne: zoznam, jeho záznamy a prihlasovací údaj.

**Pridať zoznam.** Vyberte, odkiaľ záznamy prichádzajú:

* *Webová adresa*: adresa súboru, voliteľne s používateľským menom a heslom alebo kľúčom; formát (zistený,
  obyčajný text, CSV so stĺpcom, STIX, MISP).
* *Server TAXII 2.1*: adresa servera, voliteľne prihlásenie, potom **Načítať zbierky**. Zbierky servera sa zobrazia s
  políčkom pri každej (*Označiť všetky*; tá, ktorú účet nemôže čítať, je zosivená); každá zaškrtnutá zbierka sa
  stane samostatným zoznamom pomenovaným *názov servera – názov zbierky*. Ak server svoje zbierky nevypíše, id
  zbierky možno napísať ručne.
* *Zdroj MISP*: adresa zdroja alebo jednej exportovanej udalosti, voliteľne kľúč.
* *Vložený text* a *Nahraný súbor*: záznamy; ak sa z nich nedá nič prečítať, zoznam sa nevytvorí.

Pre každý zoznam: názov; ktoré záznamy smie obsahovať (adresy a siete, doménové mená, webové adresy); **čo zhoda
urobí** (*Iba upozorniť*, predvolené; *Upozorniť a pripraviť blokovanie*, ktoré čaká na schválenie; *Automatické
blokovanie*, experimentálne, s varovaním, vypnuté, ak ho nevyberiete); ako často sťahovať (15 minút až 30 dní);
vekový limit v dňoch; **Povoliť adresu vo vlastnej sieti** (vypnuté a dialóg hovorí prečo: DENIS odmieta adresy,
ktoré vedú do vašej vlastnej siete, aby sa adresa zoznamu nedala zneužiť na to, aby DENIS siahol na vaše ostatné
zariadenia; zapnite to iba pre server, ktorý prevádzkujete vo vnútri, napríklad server MISP); **Povoliť obyčajné
http (nešifrované)** (vypnuté, s varovaním, že zoznam stiahnutý bez šifrovania možno cestou zmeniť). Pod *Ďalšie
možnosti*: holá doména pokrýva aj všetko pod ňou a https adresa sa počíta ako jej hostiteľ. Vedľa každého prepínača
sivý riadok hovorí, čo stojí; čísla pochádzajú z „Čo to stojí“ a zo živých čísel API, obrazovka žiadne
neodhaduje. Upozornenia pochádzajú z pravidiel pre zoznamy na stránke Pravidlá; čo robí pripravené blokovanie, je
opísané pod „Čo robí blokovanie zo zoznamu“.

## Čo robí blokovanie zo zoznamu (4.5, experimentálne)

Zoznam s akciou *Upozorniť a pripraviť blokovanie* urobí z každého zhodného záznamu **jedno pripravené blokovanie** v
stave *Čaká na vaše schválenie* (Reagovať; najviac 50 čakajúcich, a od 4.10.1 najviac 10 na jedno zariadenie; po
obvyklom počte dní bez schválenia sa zatvorí). Nikdy sa nevykoná sám: otvoríte ho, prečítate plán a zadáte heslo.

* Uvedené **meno**: *Zablokovať doménu* na firewalle alebo smerovači, ktorý vie blokovať podľa mena (FortiGate, Palo
  Alto, MikroTik; UniFi a Omada nevedia, pozri [Vynucovanie](enforcement.md)). Je to blokovanie **pre celú sieť**:
  všetky zariadenia za tým vybavením, nielen zariadenie, ktoré meno navštívilo. Keď žiadne vybavenie nevie meno
  blokovať, pripraveným blokovaním sú **adresy**, na ktoré sa preloží, ako blokovanie spojenia zo zariadenia, ktoré
  sa pýtalo, s označením **iba adresy, môžu sa zmeniť** a s počtom ďalších mien, ktoré pasívne DNS videlo na tých
  istých adresách; plán nesie varovania, ktoré zaškrtnete.
* Uvedená **obyčajná HTTP adresa**: blokovanie mena s cestou, iba na vybavení s objektom URL (PAN-OS), iba pre HTTP.
  Keď žiadne neexistuje, nič sa nepripraví. HTTPS adresa s cestou nezodpovedá ničomu a nič neblokuje: stránku možno
  zablokovať podľa mena.
* Uvedená **adresa**: existujúce blokovanie spojenia zo zariadenia na ňu.
* DENIS nikdy nepripraví blokovanie mena, ktoré chráni (vlastné koncové body, verejné resolvery, vlastné meno
  konektora, vaše chránené mená).

Zoznam nastavený na *Automatické blokovanie* použije blokovanie **mena** sám, **experimentálne a predvolene vypnuté**:
iba, kým je zapnuté automatické vynucovanie s oboma laboratórnymi prepínačmi, na vybavení, ktoré blokovanie mena
ponúka, na obmedzený čas, v rámci hodinového limitu automatických akcií, najviac raz na meno za deň a nikdy, keď má
plán varovanie alebo odmietnutie (teda nikdy záložné blokovanie adries). Každé sa audituje
(`nac.automation.lists.run`) a oznámi s odkazom na vrátenie. Dôvod, ktorý môže pominúť (firewall neodpovedá, hodinový
limit je vyčerpaný), sa skúsi znova najviac päťkrát, zakaždým po dlhšom čakaní (4.10.1). Keď to DENIS vzdá, zapíše do
auditného záznamu `nac.automation.lists.skipped` a pošle správu, a pripravené blokovanie zostane pre človeka.
Pripravené blokovanie nezavrie ani blokovanie, ktoré DENIS poslal, ale na zariadení ho nevedel potvrdiť (4.11.0):
zostane pre človeka, automatika zaň znova nekoná a zavrie sa, keď sa akcia potvrdí.

## Bezpečné sťahovanie

Každý zoznam sťahovaný cez sieť prechádza jedným sťahovačom s pevnými pravidlami:

* **https**, pokiaľ pre zoznam nezaškrtnete obyčajné http (konzola varuje: neoverený obyčajný zdroj možno cestou
  zmeniť). Žiadna iná schéma; žiadne prihlasovacie údaje vo vnútri adresy.
* Meno sa preloží raz a DENIS sa pripojí na adresu, ktorú skontroloval, takže meno sa medzi kontrolou a spojením
  nedá nasmerovať na internú adresu. Loopback, link-local (vrátane adresy cloudových metadát), súkromné, multicast,
  nešpecifikované, rezervované, zdieľané (carrier-grade NAT) a unique-local adresy sa odmietnu, aj keď sú zapísané
  ako IPv4-mapované IPv6 alebo NAT64 / 6to4, **pokiaľ pre ten zoznam nezaškrtnete „internú adresu“** (server MISP
  vo vašej sieti je skutočný prípad). Ak má meno viac adries a jedna sa odmietne, odmietne sa meno.
* Najviac 3 presmerovania, každý cieľ sa skontroluje znova, nikdy z https na http. Prihlasovací údaj sa posiela iba
  hostiteľovi, pre ktorého bol zoznam nastavený, nie cieľu presmerovania, a iba cez https.
* Vyhľadanie mena trvá najviac časový limit spojenia a nikdy nepresiahne celkový časový limit stiahnutia.
* Jeden celkový časový limit (120 s) a limit veľkosti, ktorý sa uplatňuje počas prúdenia odpovede; komprimovaná
  odpoveď (gzip) sa obmedzí po rozbalení, takže „zip bomba“ sa zastaví na limite.
* Ďalšie stiahnutie sa opýta „zmenilo sa to?“ (`ETag`, `Last-Modified`) a odpoveď 304 nechá zoznam tak, ako je.
* Prihlasovacie údaje sa nikdy netlačia, nelogujú, nedávajú do chybovej správy ani auditného záznamu; chybové správy
  nesú triedu (`refused`, `timed out`, `server answered HTTP 503`) a nikdy adresu ani jej reťazec dotazu.
* Pri sťahovaní zoznamov sa nepoužíva proxy z prostredia, pretože by presunulo spojenie od adresy, ktorá bola
  skontrolovaná.

## Obnovovanie a starnutie

**Plán.** DENIS sa na zoznamy pozrie raz za minútu (miestny pohľad; siete sa dotkne iba pri splatnom zozname).
Zoznam sťahovaný zo siete je splatný, keď od posledného pokusu uplynul jeho interval obnovovania; každý zoznam je
posunutý pevným odstupom najviac 5 percent intervalu, aby zoznamy s rovnakým intervalom nesťahovali v tej istej
minúte. Po neúspešnom stiahnutí sa čaká 15 minút, pri každom ďalšom neúspechu dvojnásobok, a nikdy nie dlhšie ako
interval. Naraz beží iba jedno stiahnutie zoznamu. Na dvojici s vysokou dostupnosťou sťahuje iba vedúci uzol; druhý
nerobí nič a uzol, ktorý preberá, najprv zostaví porovnávací index z uložených záznamov a potom pokračuje. Vypnutý
zoznam alebo všetky vypnuté zoznamy sa nesťahujú. Adresa, prihlasovací údaj a povolená interná adresa či obyčajné
http pochádzajú iba z vlastných nastavení zoznamu.

**Jedno obnovenie.** DENIS zoznam stiahne, prečíta podľa formátu (`auto` sa pozrie na prvé bajty: STIX, MISP alebo
obyčajný text; zoznam TAXII sa číta klientom TAXII a zoznam MISP čítačom zdroja MISP, alebo ako jeden export, keď
adresa končí súborom `.json` iným než `manifest.json`), normalizuje každý záznam, ponechá typy záznamov, ktoré
zoznam povoľuje, zahodí zastarané, oreže zoznam na 500 000 záznamov a zapíše celú sadu v **jednej transakcii**.
Porovnávací index sa prestaví mimo horúcej cesty a vymení sa celý. Zaznamená čas, veľkosť a validátory (`ETag`,
`Last-Modified`). Zoznam CSV sa číta zo svojho `csv_column` (názov v hlavičke alebo pozícia od 0; prázdne: prvý
stĺpec). Prihlasovací údaj `user:password` sa posiela ako basic autentifikácia, akýkoľvek iný ako bearer token; pri
zozname MISP sa kľúč posiela ako hlavička `Authorization` MISP. Zoznam so zdrojom `paste` alebo `file` sa
nesťahuje: jeho záznamy sa posielajú (ďalší oddiel).

**Keď sa niečo pokazí, ostáva stará sada.** Neúspešné stiahnutie, odpoveď, ktorá sa nedá prečítať, zdroj, ktorý
nedá ani jeden platný záznam, stiahnutie, ktoré sa zastaví na limite strán, času alebo veľkosti bez bodu na
pokračovanie (server TAXII, ktorý nedáva dátum; pozri „TAXII 2.1“ pre ten, ktorý ho dáva), sada, ktorá by prekročila
limit (100 zoznamov, 500 000 v jednom zozname, celkový strop všetkých zoznamov, 64 MiB textu záznamov): nič sa
nezmení, zoznam sa používa ďalej a zaznamená krátku chybu, napríklad `fetch: server answered HTTP 503`,
`fetch: timed out`, `parse: no valid entries` alebo `limit: ...`. Chyba nikdy neobsahuje adresu, reťazec dotazu ani
prihlasovací údaj. Zoznam ukazuje, kedy naposledy fungoval (`last_ok_at`), poslednú chybu a kedy je ďalší termín
(`next_fetch_at`).

**Nezmenené zdroje.** Ďalšie stiahnutie jedného súboru sa opýta „zmenilo sa to od tohto `ETag` / `Last-Modified`?“.
Pri „nie“ záznamy ostanú a keďže sú stále uvedené, počítajú sa ako znova videné, takže nezmenený zdroj nikdy
nezostarne. Zoznam TAXII sa pýta iba na to, čo pribudlo po kurzore posledného úplného stiahnutia; zdroj MISP číta iba
udalosti zmenené od posledného úplného stiahnutia. Tieto prírastkové stiahnutia **pridávajú**: záznam, ktorý zdroj
označí ako stiahnutý (STIX `revoked`, MISP `deleted`), opustí zoznam pri najbližšom stiahnutí (od 4.10.1); ten, ktorý
zdroj odstránil bez slova, odíde cez vlastné `valid_until`, alebo, keď žiadne nemá, cez vekový limit. (Takým zoznamom
nastavte vekový limit.) Od 4.10.1 DENIS taký zdroj počas vekového limitu trikrát prečíta odznova, takže záznam, ktorý
zdroj stále uvádza, nezostarne; pri zdroji MISP je to 1 000 najnovších udalostí.

**Bod, od ktorého pokračovať.** Kurzor, ktorý zdroj pošle (dátum TAXII `X-TAXII-Date-Added-Last`, čas najnovšej
udalosti MISP), sa pred uložením skontroluje: musí to byť platný čas (pri TAXII `YYYY-MM-DDTHH:MM:SS[.fraction]Z`),
najviac deň pred hodinami servera a nie starší než už uložený. Inak ostane predchádzajúci kurzor, prečítané sa uloží
ako obvykle a stav zoznamu hovorí „the source sent a point to continue from that is not usable ... the previous
point was kept“: ďalšie stiahnutie potom znova číta od starého bodu, takže pokazený alebo nesprávny zdroj nemôže
odložiť neskoršie stiahnutia do budúcnosti.

**Starnutie.** Záznam má expiráciu od zdroja (STIX `valid_until`) alebo sa počíta, kým od posledného videnia
neuplynie jeho vekový limit. „Naposledy videný“ je posledné stiahnutie, ktoré ho uvádzalo (odpoveď 200 aj „nezmenené“
rovnako); vlastný čas zdroja (STIX `modified`, `timestamp` atribútu MISP) sa uchováva ako čas prvého videnia
záznamu, takže starý indikátor, ktorý zdroj stále uvádza, nezostarne, kým je uvedený. Predvolený vekový limit je 30
dní, 0 nikdy. Vekový limit je pre sťahované zoznamy; záznamy zoznamu `paste` alebo `file`, ktoré žiadne stiahnutie
znova neuvidí, ho opustia iba cez vlastnú expiráciu alebo keď sa zoznam nahradí či vymaže. Zastarané záznamy
obnovenie neuloží, vynechajú sa z porovnávacieho indexu a tá istá úloha ich raz za hodinu odstráni.

**Test, nič nemeniť.** `POST /api/threat-lists/{id}/test` stiahne a prečíta zoznam presne ako obnovenie, s
ohraničeným stiahnutím (najviac 10 strán TAXII alebo 50 najnovších udalostí MISP) a ukáže, koľko záznamov každého
druhu by ponechal, koľko preskočil a prečo, a niekoľko vzoriek (webová adresa sa zobrazí bez dotazu a
používateľského mena). Nič nezapisuje: žiadny záznam, stav, validátor ani kurzor. `POST
/api/threat-lists/{id}/refresh` spustí obnovenie hneď. Obe patria správcovi, spolu najviac desať ručných stiahnutí
za minútu, naraz jedno stiahnutie zoznamu, ohraničené limitmi sťahovača (120 s, 32 MiB). Každé sa zapíše do
auditného záznamu (`threat_list.test`, `threat_list.refresh`) s id zoznamu, áno alebo nie a počtami, nikdy s
adresou, záznamom ani prihlasovacím údajom; keď odpoveď po 180 s prestane čakať (`424`), záznam hovorí
`timed_out: true` (stiahnutie sa môže dokončiť na pozadí a zoznam zmeniť). Na dvojici s vysokou dostupnosťou sa
obnovenie a uložené záznamy na uzle, ktorý nie je aktívny, odmietnu s `409`; test beží na ktoromkoľvek. Obnovenie
zoznamu (alebo všetkých), ktorý je vypnutý, nič nestiahne a povie to. Pri serveri TAXII sa adresa najprv číta ako
objavovací dokument a ako koreň API iba, keď tento krok povie, že to nie je objavovací dokument; chyba po tom kroku
sa zobrazí tak, ako je.

## Pravidlá

Tri detekčné pravidlá posudzujú vaše zoznamy. Sú nové vo verzii 4.5, takže na inštalácii, ktorá existovala predtým,
prídu **vypnuté** a nesú značku *Nové v 4.5.0* (žiadne sa neodporúča); nikdy nie sú stíšené ani pozastavené a kým
neexistuje zoznam, nemajú čo robiť. Sú oddelené od `threat_list_match` a `dns_threat_domain`, ktoré naďalej
posudzujú zoznamy dodávané s produktom a súbor `--threat-list`, nezmenene. Každé upozornenie uvádza zoznam, zhodný
záznam, zariadenie a dôkazy. Podrobnosti, skóre a falošné poplachy sú v
[Detekčných pravidlách](detection-rules.md).

| Pravidlo | Posudzuje | Dôkazy, ktoré upozornenie nesie |
|---|---|---|
| `threat_list_domain` | meno DNS vyhľadávania a jeho posledný cieľ CNAME; neskôr aj názov servera TLS a hostiteľa obyčajnej požiadavky HTTP | zoznam, záznam a či zhoda bola „aj pod ním“, pýtané meno, či prišlo cez CNAME, čo odpovedalo, resolver, čas |
| `threat_list_url` | obyčajnú HTTP adresu: hostiteľa a prefix cesty alebo cestu s presným dotazom | zoznam, uvedená adresa (nikdy navštívená), server |
| `threat_list_address` | vonkajšiu adresu každého okna tokov | zoznam, uvedený rozsah a či je to jedna adresa (`match_kind` `exact` alebo `range`), snímka spojenia (nižšie), bajty; nápoveda, keď existuje |

* **Meno sa zhoduje na hraniciach častí**, najprv najšpecifickejší záznam a pri rovnakom mene zoznam vytvorený ako
  prvý. CNAME, ktorý vedie na uvedené meno, sa počíta a upozornenie to povie. Meno, ktoré je iba dlhšie slovo
  (`notevil.com`), sa nikdy nezhodne.
* **Čo sa nedá vidieť.** Iba obyčajné DNS: DNS cez HTTPS alebo TLS a resolver na linke, ktorú DENIS nezachytáva,
  meno skryjú. Webová adresa `https` nezodpovedá ničomu, pretože cesta požiadavky HTTPS je neviditeľná; jej
  hostiteľa možno porovnávať ako meno.
* **Jedno upozornenie na zariadenie a záznam za šesť hodín.** Nič sa neučí: pravidlá posudzujú od prvého videnia,
  aj počas učiacej doby. Šesť hodín začne až po zostavení upozornenia: zariadenie, ktoré sa chvíľu nedá prečítať, sa
  posúdi znova pri ďalšom videní.
* **Akcia zoznamu** rozhoduje, čo ešte nastane. `alert`: nič. `prepare_block` a `auto_block` (experimentálne,
  predvolene vypnuté): pravidlo zaradí aj pripravené blokovanie, jedno na zoznam a záznam a najviac 50 čakajúcich,
  aby otrávený zoznam nezahltil frontu. Frontu číta krok blokovania (nižšie), ktorý návrh zmení na pripravené
  blokovanie iba, keď je jeho upozornenie uložené ako vyvolané: zhoda, ktorej upozornenie zahodila výnimka, ktorá sa
  ponechala ako skúšobná zhoda alebo pod vlastným minimálnym skóre pravidla, alebo ktorej vloženie zlyhalo,
  nepripraví nič. Návrh čaká na svoje upozornenie najviac dve minúty. Výnimka pridaná po upozornení tiež zabráni
  pripraveniu blokovania. Upozornenie v `response` hovorí, či cesta existuje (`offered`, a `path`: `name` alebo
  `addresses`). Automatické blokovanie (iba pre zoznam, ktorého skúšobné obdobie prešlo alebo ktorý blokoval sám už
  pred povýšením na 4.7.0, pozri „Skúšobné obdobie zoznamu, ktorý blokuje sám“; zoznam v skúšobnom období iba
  zapisuje, čo by zablokoval) skúša najviac tri pripravené blokovania na prechod; meno, ktoré automatizácia už v
  priebehu dňa zablokovala, a pripravené blokovania prechodu, ktorý dosiahol hodinový limit, tieto pokusy
  nespotrebujú.
* **Podľa zákazníka.** Pravidlá čítajú zoznamy svojej inštalácie (na serveri s tenantmi svojho tenanta) a žiadne
  iné.
* **Názvy serverov a obyčajné požiadavky HTTP** sa posudzujú aj tam, kde je zapnuté ich zachytávanie: pozri
  [Čítanie názvov serverov a webových adries](#čítanie-názvov-serverov-a-webových-adries-voliteľné).

### Použitie zoznamu vo vlastných pravidlách

Okrem troch pravidiel vyššie sa zoznam dá použiť v pravidle, ktoré píšete sami (Pravidlá, **+ Nové pravidlo**,
**Pravidlo s viacerými podmienkami**): podmienka **Adresa, s ktorou sa komunikuje, je na zozname** (pre pravidlá o
prevádzke do internetu) alebo **Vyhľadávaný názov je na zozname** (pre pravidlá o vyhľadávaniach). Zoznamy vyberiete
podľa názvu z tých, ktoré ste pridali; pravidlo si drží ich id. Kombinuje sa s ostatnými podmienkami (skupina
zariadení, čas dňa, port), takže *kamery sa mimo pracovného času nesmú rozprávať s adresou na zozname „Acme ISAC“*
je jedno pravidlo. Vyhľadanie je to isté, aké používajú pravidlá vyššie, a stojí rovnako: žiadna alokácia na
záznam. Zoznam, ktorý odstránite alebo vypnete, už nemôže zodpovedať a pravidlo to povie v editore aj na stránke
Pravidlá (pozri [Detekčné pravidlá](detection-rules.md#custom_rule-vaše-pravidlá-s-viacerými-podmienkami)).
Pravidlo, ktoré píšete, nepripraví blokovanie; to robí iba akcia zoznamu cez pravidlá vyššie.

### Zoznamy od vášho MSP

MSP vám môže poslať **definíciu** zoznamu (odkiaľ sa sťahuje, ako sa číta, čo urobí zhoda, ako často), nikdy záznamy
a nikdy prihlasovací údaj. Príde ako spravovaný zoznam s označením *Sent by <MSP>*, **vypnutý**, iba ak ste svojmu
MSP posielanie povolili (nastavenie pre pravidlá, predvolene vypnuté; pri *Opýtať sa* zoznam čaká ako ponuka navrchu
tejto stránky). Môžete ho zapínať a vypínať, nastaviť prihlasovací údaj, ktorý potrebuje (ručne, iba na tejto
inštalácii), obnoviť a odstrániť ho, ale nie zmeniť jeho zdroj. MSP ho môže vziať späť. Podrobnosti:
[Správa MSP](msp-management.md#posielanie-zoznamov-hrozieb-zákazníkom).

### Nápoveda od toku k menu

Tok nesie iba adresy, takže tok nikdy nemôže zodpovedať menu. Aby sa upozornenie lepšie čítalo, DENIS v pamäti drží
pre každé zariadenie adresy, ktorými mu DNS odpovedalo, a pre ktoré mená, desať minút (päť minút plus päť minút rezervy; vlastný čas životnosti odpovede sa tu nepoužíva). Je to ohraničené:
najviac 128 adries na zariadenie a 50 000 spolu (plná mapa nové záznamy odmieta a počíta ich), do databázy sa nič
nezapisuje a reštart ju vyprázdni.

* Iba **pridáva slová k upozorneniu**, ktoré vyvolala zhoda mena alebo uvedená adresa, a hovorí, že je to **odhad**.
  Sama nikdy upozornenie nevyvolá ani nepripraví blokovanie.
* Počíta **ďalšie mená**, pre ktoré to isté zariadenie dostalo tú istú adresu. Adresa siete na doručovanie obsahu
  zdieľaná mnohými menami je slabé znamenie: upozornenie ukazuje počet, aby ste nezablokovali adresu, ktorú
  používajú iné mená.
* Keď sa zariadenie potom pripojí na odpovedanú adresu uvedeného mena, zaznamená sa to; upozornenie
  `threat_list_address` pre tú adresu hovorí „this device asked for *name* (list *L*) and then connected to
  *address*“. Uložené upozornenie sa neskôr nedopĺňa a upozornenie mena sa vyvolá pri posúdení vyhľadania, pred jeho
  tokmi, takže na upozornení mena sa spojenie objaví iba, ak ho ukázalo už skoršie okno.
* S vypnutým pasívnym DNS žiadna nápoveda nie je; upozornenie meno nespomína.

## Čo senzor vidí a nevidí

Zoznam môže obsahovať adresy, siete, mená a URL, ale senzor vidí iba to, čo prechádza rozhraním, na ktorom
zachytáva. Adresy a siete sa porovnávajú s tokmi. Mená sa porovnávajú tam, kde ich DENIS číta, tromi spôsobmi:

| Ako senzor meno vidí | Čo číta | Čo nevidí |
|---|---|---|
| DNS vyhľadanie (pasívne DNS, [jeho vlastný prepínač](passive-dns.md)) | pýtané meno, posledný CNAME, odpovede, zariadenie a resolver | DNS cez HTTPS a cez TLS, odpovede, ktoré malo zariadenie vo vyrovnávacej pamäti, vyhľadávania, ktoré senzorom nikdy neprejdú |
| Názov servera TLS (SNI), prepínač *Názvy serverov a webové adresy* | meno, ktoré zariadenie uvedie v prvom pakete šifrovaného spojenia, v otvorenej podobe | meno pod Encrypted Client Hello (v otvorenej podobe je iba vonkajšie meno poskytovateľa), QUIC a HTTP/3, hello, ktorého názov servera leží za prvým segmentom TCP (nie je zostavovanie), spojenia na adresu bez mena, čokoľvek vo vnútri spojenia |
| Obyčajná požiadavka HTTP, rovnaký prepínač | hostiteľa a cestu **prvej** požiadavky spojenia, na porte 80, 8000, 8008, 8080, 8081 a 8888 | reťazec dotazu (odreže sa pri čítaní), cookies, `Authorization` a každú inú hlavičku (nikdy sa nečítajú), telo, neskoršie požiadavky udržiavaného spojenia, HTTP na iných portoch |

**Senzor nevidí cestu požiadavky HTTPS.** Záznam URL s cestou preto zodpovedá iba obyčajnému HTTP; pri HTTPS sa
porovnáva iba adresa a meno (SNI a meno DNS vyhľadania). Webová adresa `https` nezodpovedá ničomu; zoznam môže
zaškrtnúť „HTTPS adresa sa počíta ako jej hostiteľ“, aby sa porovnával jej hostiteľ. V spojeniach IPv6 sa názvy
serverov zatiaľ nečítajú (pasívne DNS áno). Zhoda mena hovorí, že zariadenie ho vyhľadalo alebo ho kontaktovalo, nie
že obsah bol zlý.

### Čítanie názvov serverov a webových adries (voliteľné)

Predvolene vypnuté, správca ho zapína **pre každý kolektor**, ako pasívne DNS: *Nastavenia -> Zachytávanie ->
Sieťové rozhranie -> Rozšírené -> Názvy serverov a webové adresy* pre vlastné zachytávanie tejto konzoly (prejaví sa
hneď, uloží sa), `--capture-names` pre vzdialeného agenta (nastavenie konzoly sa agentovi neposiela; agent rozhoduje
sám). Niečo robí iba so širokým zachytávaním tokov (`--flows`, zrkadlové rozhranie) a iba, kým aspoň jeden zoznam
obsahuje mená (inak sa meno neporovná s ničím a zahodí sa).

**Čo sa uchováva: nič.** Senzor meno prečíta, porovná s vašimi zoznamami a zabudne ho. Nie je tabuľka mien, nie je
čo nastaviť ako retenciu a nie je tlačidlo „vymazať všetko“, pretože nie je čo vymazať (od 4.5.0 s jednou
ohraničenou výnimkou iba v pamäti: pozri [Dôkazy o spojeniach](#dôkazy-o-spojeniach-450)); je to voľba, nie
opomenutie: mená hovoria, čo ľudia za zariadením robia (pozri poznámku o osobných údajoch v
[Pasívnom DNS](passive-dns.md)), a zoznamy potrebujú vedieť iba, či je meno na nich. Po **zhode** ostáva
upozornenie: uvedený záznam, zoznam, meno (alebo pri zhode obyčajného HTTP *uvedená* adresa a hostiteľ, nikdy
navštívená cesta a nikdy dotaz), zariadenie, adresa servera a čas. Žije tak dlho ako upozornenia (všeobecná
retencia) a odstraňuje sa s nimi. Meno, ktoré nie je na žiadnom zozname, sa nikdy nikam nezapíše: ani do databázy,
ani do riadka logu, ani do auditnej stopy. Kým putuje, drží sa iba v pamäti: na kolektore po dobu jedného
zachytávacieho okna (10 sekúnd), na vzdialenom agentovi aj, kým sa nedá dosiahnuť master (najviac 20 000 záznamov,
najstaršie sa zahodia a spočítajú), a na masteri po dobu, ktorú trvá posúdenie hlásenia.

**Čo presne sa číta.**

* *TLS:* rozšírenie `server_name` správy ClientHello, ktoré leží celé v prvom segmente hello; iba hostiteľské mená
  (iné typy mien sa preskočia), iba písmená, číslice, `-`, `_` a bodky, najviac 253 bajtov, najmenej dve časti a
  nikdy zamaskovaná adresa. Veľkosť písmen, koncová bodka a medzinárodné mená (Punycode, ako sú na linke) sa
  normalizujú pri porovnávaní mena, presne ako záznamy zoznamov.
* *Obyčajné HTTP:* riadok požiadavky (`GET`, `HEAD`, `POST`, `PUT`, `DELETE`, `OPTIONS`, `PATCH`; HTTP/1.0 alebo
  1.1) a hlavičku `Host` v prvých 2 048 bajtoch prvého obsahu; absolútny cieľ (klient hovoriaci s proxy) menuje
  svojho hostiteľa. **Reťazec dotazu a fragment sa hneď odrežú**, takže token v URL sa nikdy neuchová; správca
  konzoly môže zaškrtnúť *Uchovať v pamäti na porovnanie aj reťazec dotazu nešifrovanej požiadavky HTTP* pre záznamy
  zoznamov, ktoré uvádzajú presný dotaz, a potom sa drží iba v pamäti, na porovnanie, a nie je v upozornení. Agent
  dotaz nikdy neposiela a master odreže každý, ktorý dostane. Cesta dlhšia než 512 bajtov sa nečíta.
  **`Authorization`, `Cookie`, `Set-Cookie` a každá iná hlavička sa nikdy neinterpretujú**: parser hľadá iba koniec
  každého riadka a `Host`.
* Meno videné znova pre to isté zariadenie do 30 sekúnd sa nehlási znova; okno obsahuje najviac 4 096 rôznych mien
  (ďalšie sa spočítajú, neuchovajú); hlásenie najviac 10 000.

**Na linke.** Nový voliteľný zoznam `names` hlásenia agenta (`kind` `tls_name` alebo `http`, meno, cesta pre `http`,
klient, adresa a port servera, počet, okno): v hláseniach agentov zostavených pred 4.5 chýba a neposiela sa, keď je
prázdny, a master zostavený pred ním pole ignoruje. Master každý záznam skontroluje (meno, ktoré nie je
hodnoverný hostiteľ, sa zahodí, cesta sa odreže na `?` a `#`, záznam TLS nemá cestu, mená sa prevedú na malé
písmená) a odovzdá ho rovnakému porovnávaču ako vyhľadanie.

**Čo to stojí**, je v ďalšom oddieli („Zachytávanie mien“), namerané a zobrazené vedľa prepínača.

## Dôkazy o spojeniach (4.5.0)

Upozornenia na adresy zo zoznamov (`threat_list_match` pre dodávané zoznamy a súbor `--threat-list`,
`threat_list_address` pre vaše vlastné zoznamy) nesú v dialógu upozornenia sekciu **Dôkazy o spojení**, zostavenú
iba z toho, čo upozornenie uložilo (`raw_details.connection`, pozri [API](api.md#zmeny-od-verzie-40)),
takže staré upozornenie sa neskôr číta rovnako:

* **Spojenie**: zariadenie a jeho adresa, vzdialená adresa, port služby a protokol, bajty odoslané a prijaté v tom
  10-sekundovom okne (tak, ako ich vidí zariadenie), celkový počet paketov (oba smery spolu), okno a agent (alebo
  vlastné zachytávanie tohto servera), ktorý to videl. V tejto verzii sa nezaznamenáva, a tak sa to aj povie:
  zdrojový port, pakety po smeroch, prvý a posledný paket v okne, či sa dokončil TCP handshake a zachytávacie
  rozhranie. (Čas životnosti DNS a reťazec CNAME sa od 4.10.0 zaznamenávajú pri samotnom mene, pozri [Pasívne DNS](passive-dns.md#čas-životnosti-a-reťazec-cname).)
* **Doména alebo služba**: každé meno so svojím zdrojom. *Zaznamenané TLS SNI* a *Zaznamenaný HTTP Host* sú mená,
  ktoré zachytávanie mien prečítalo v spojení z tohto zariadenia na túto adresu. *Priradené cez DNS (odvodené)* je
  meno, pre ktoré pasívne DNS dalo tomuto zariadeniu adresu: je to odvodenie, nikdy „zariadenie navštívilo túto
  stránku“; keď na adresu ukazuje niekoľko mien (bežné pri sieťach na doručovanie obsahu), všetky sa ponechajú a
  sekcia povie, že je to nejednoznačné. *Neznáme*, keď nič nebolo videné, s tým, prečo to môže byť (zachytávanie
  mien alebo pasívne DNS je vypnuté, Encrypted Client Hello, DNS cez HTTPS alebo TLS). Vlastník adresy je jej
  hostingová sieť, nie nevyhnutne webová stránka.
* **Zoznam hrozieb**: zoznam, druh zhody (presná adresa, sieť uvedená ako celok alebo autonómny systém uvedený ako
  celok, s číslom AS) a záznam.
* **Súvisiaca aktivita**: čo DENIS zaznamenal medzi zariadením a adresou a ktoré ďalšie zariadenia ju kontaktovali
  (rovnaké údaje ako *Preskúmať*). Kontakt videný iba v jednom okne sa tam nemusí uchovať; snímka áno.
* **Zo samotnej siete nie je známe**: ktorý program spojenie urobil (to potrebuje softvér na zariadení) a ktorá
  webová stránka bola otvorená (jedna adresa obsluhuje veľa stránok; šifrované mená sú neviditeľné).

**Čo sa pre to drží a kedy.** Kým je načítaný dodávaný zoznam hrozieb alebo váš zoznam s adresami, master drží názvy
serverov prichádzajúce zo zachytávania mien v pamäti 15 minút na zariadenie a adresu (najviac 3 na dvojicu a 8 192
dvojíc, asi 2 MB; plná tabuľka nové dvojice odmieta a počíta ich). Nič z toho sa samo neukladá, neloguje ani
nezobrazuje: meno sa skopíruje do upozornenia iba, keď niektoré z týchto dvoch pravidiel vyvolá upozornenie práve
pre tú adresu, a potom žije tak dlho ako upozornenie. Bez takého načítaného zoznamu sa nedrží nič a s vypnutým
zachytávaním mien nič neprichádza. DNS mená pochádzajú z vlastného pamäťového označenia pasívneho DNS (posledné tri
mená na zariadenie a adresu), ako predtým `names`.

## Čo to stojí

Merané benchmarkom v `src/threat_lists/bench.rs` (`cargo test --release --lib -- --ignored --nocapture
threat_lists::bench`), na jednom stroji a so syntetickými menami; vaše čísla sa budú líšiť.

Release zostavenie, Apple M1 Pro, jedno vlákno, syntetické mená z troch častí, polovica záznamov „a aj pod ním“;
každé vyhľadanie sa skontrolovalo, že odpovie tak, ako bolo zostavené.

| | 500 000 mien | 2 000 000 mien |
|---|---|---|
| Pridanie záznamov do builderu | 162 ms | 564 ms |
| Skompilovanie tabuľky | 17 ms | 79 ms |
| Pamäť, ktorá ostáva (tabuľky) | 12 MiB (25,2 bajtu na záznam) | 48 MiB (25,2 bajtu na záznam) |
| Rast procesu počas zostavovania | 46 MiB | 216 MiB |
| Vyhľadanie uvedeného mena | 103 ns | 140 ns |
| Vyhľadanie mena pod uvedeným menom | 130 ns | 219 ns |
| Vyhľadanie mena, ktoré nie je uvedené | 143 ns | 172 ns |

500 000 sietí: zostavené za 125 ms, vyhľadanie trvá na náhodných adresách asi 3 ns (3 percentá z nich uvedené).
200 000 obyčajných HTTP adries: zostavené za 174 ms, vyhľadanie vrátane normalizácie požiadavky trvá asi 1,2
mikrosekundy. Zostavovanie prebieha mimo horúcej cesty a nový index sa vymení celý. Cena čítania záznamov z
databázy a parsovania zdrojov v týchto číslach nie je; čo stojí senzor zachytávanie mien, je v „Zachytávaní mien“
nižšie.

### Zachytávanie mien (názvy serverov TLS a obyčajné požiadavky HTTP)

Merané cez `cargo test --release --test names_seen_hot_path -- --ignored --nocapture`
(`tests/names_seen_hot_path.rs`) na tom istom Apple M1 Pro, cez skutočnú cestu parsovania (`parse_frame_into`) s
vypnutým a zapnutým zachytávaním, 400 000 rámcov každého druhu; syntetické rámce, takže vaše čísla sa budú líšiť.
Tabuľka sa generuje z konštánt, ktoré konzola ukazuje vedľa prepínača (test zlyhá, keď sa líši).

<!-- names-cost:begin -->
| Čo | Cena (Apple M1 Pro, jedno vlákno, release zostavenie) |
|---|---|
| Paket, ktorý nenesie meno (parsovanie rámca trvá asi 50 ns) | asi o 5 ns viac |
| Čítanie názvu servera TLS hello, meno už videné v posledných 30 s | asi o 55 ns viac (odtlačok JA3, ktorý sa už bral, stojí asi 1,7 mikrosekundy) |
| Čítanie hostiteľa a cesty obyčajnej požiadavky HTTP, meno už videné v posledných 30 s | asi o 190 ns viac |
| Pamäť, kým je okno otvorené | najviac 4 MB na kolektor (4 096 záznamov po najviac 900 bajtov), 16 KB na filter nedávnych mien |
| Disk | žiadny |
<!-- names-cost:end -->

Surové merania, nanosekundy na paket s vypnutým a zapnutým zachytávaním: paket bez mena (TLS aplikačné údaje,
odpoveď HTTP, binárne na porte 80, veľké písmená na porte 8080) 49,7 a 54,2; požiadavka HTTP, ktorej meno bolo
videné v posledných 30 s, 48,5 a 239,1; TLS ClientHello, ktorého meno bolo videné v posledných 30 s, 1 717 a 1 773
(väčšiu časť tvorí odtlačok JA3, ktorý sa bral už predtým). Samotné parsery: názov servera 0,7 KB aj 1,3 KB hello
32 ns; požiadavka HTTP 95 ns, aj s 80 výplňovými hlavičkami (slučka hlavičiek je ohraničená na 24 riadkov a prvých
2 048 bajtov); 1,4 KB náhodných bajtov 1,6 ns (TLS) a 3,8 ns (HTTP), pretože rozhodne prvý bajt. Meno, ktoré je
nové, alokuje raz (vlastnené meno a pri HTTP cestu) a vezme zámok filtra nedávnych mien; to je raz na zariadenie,
meno a 30 sekúnd, nie na paket.

* **Žiadna alokácia na paket.** `tests/names_seen_hot_path.rs` počíta alokácie počítajúcim alokátorom: 120 000
  rámcov bez mena (so zachytávaním vypnutým aj zapnutým, vrátane voľby dotazu), 50 000 opakovaní jednej požiadavky a
  600 nepriateľských aj typických vstupov (každý prefix a mutácia hello a požiadavky) cez oba parsery nealokuje nič.
  `fuzz/` má ciele `tls_client_hello_sni` a `http_request_line` (žiadny panic, hodnoverné meno vo vnútri vstupu,
  žiadne `#`, žiadny dotaz, pokiaľ sa nežiada, a výsledok zapísaný späť do čerstvej požiadavky alebo hello sa číta
  ako on sám).
* **Ohraničená pamäť.** Okno obsahuje najviac 4 096 rôznych kľúčov (zariadenie, druh, meno, cesta); ďalšie sa
  spočítajú (`dropped` v `GET /api/interfaces/capture-names`), nikdy sa nezaraďujú do fronty. Vzdialený agent si
  ukladá najviac 20 000 záznamov, kým je master preč (najstaršie sa zahodia a spočítajú), a posiela najviac 5 000 na
  hlásenie; master prijme najviac 10 000 na hlásenie. Filter nedávnych mien má 1 024 slotov po 16 bajtov.
* **Zahodenia pri zachytávaní.** V prostredí zostavovania nie je živé zachytávanie, takže vplyv na počítadlá
  zahodení zaťaženého rozhrania sa nemeral; meraný je čas pridaný na paket vyššie (asi 5 ns tam, kde parsovanie trvá
  asi 50 ns, nič na jadre ani čítaní zachytávacieho vlákna) a záplavové testy v `tests/flood_resilience.rs`, ktoré
  púšťajú celú cestu rámca so zapnutým zachytávaním (všetky bity). Po zapnutí na vyťaženej linke sledujte
  `capture_dropped` na stránke Stav a ak sa hýbe, vypnite ho.

### Čo stoja pravidlá

Merané cez `cargo test --release --lib list_rules_cost -- --ignored --nocapture` (`src/detect/tests/list_rules.rs`)
na tom istom Apple M1 Pro, na referenčnej lokalite s 1 000 zariadeniami, so zoznamom 50 000 mien a 50 000 sietí,
najhoršie z 20 okien:

| Pravidlo | Okno | Čas na okno |
|---|---|---|
| `threat_list_domain`, nápoveda zapnutá | 5 000 DNS záznamov, po dve odpovede | 1,4 ms |
| `threat_list_address` | 20 000 tokov | 0,7 ms |

* **Nič sa nealokuje na záznam.** `tests/threat_list_hot_path.rs` počíta alokácie počítajúcim alokátorom: 800 000
  vyhľadaní (uvedené, pod uvedeným menom, neuvedené, IPv4, IPv6, webová adresa) nealokuje nič, alokácie okna
  nezávisia od počtu jeho záznamov a 10 000 rôznych neuvedených mien stojí niekoľko desiatok (rast memo pre okno).
  Okno bez zoznamu s menami, alebo s vypnutým pravidlom, stojí jedno prečítanie počítadla referencií.
* **Mapa nápovedy** je jediná pamäť, ktorú pravidlá pridávajú: najviac 50 000 odpovedaných adries (128 na
  zariadenie), deklarovaných po 160 bajtov, teda najviac asi 8 MB, na disku nič. Plní sa iba, kým zoznam obsahuje
  mená a pasívne DNS je zapnuté; je to cena vedľa prepínača pasívneho DNS.
* Pravidlá sú lacné (Cheap; rozpočet 1 ms na okno) a nikdy sa nepozastavia; okno nad štvornásobkom rozpočtu v troch
  zo šiestich okien hlási Stav ako pri každom pravidle. Povolenka mapy nápovedy sa pripočíta k stropu pre stav
  nových pravidiel (`list_rules::STATE_ALLOWANCE_BYTES`).

<!-- source-sha256: 015fbfb6ffd712609183c3cb5dc32b77c9a3d740cc1cba13a4d91099f06da3f7 -->
