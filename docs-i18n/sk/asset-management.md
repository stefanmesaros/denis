# Správa zariadení

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/asset-management.md).*

DENIS uchováva o zariadení dva druhy informácií a zámerne ich oddeľuje:

* **Objavené**: čo ukazuje sieť (MAC, IP, názvy hostiteľa, porty, odtlačky). Aktualizujú sa samy.
* **Zadané**: čo viete vy (názov, vlastník, sériové číslo…). DENIS ich **nikdy neprepíše**, nech sa zariadenie
  preskenuje akokoľvek často.

Kde sa rozchádzajú, *platí vaša hodnota*: opravený typ zariadenia alebo OS sa použije v zozname, v skóre rizika,
v exportoch aj reportoch (pôvodný odhad zostáva viditeľný ako „Discovery guessed…“).

## Otvorenie zariadenia

Jedno pravidlo: **kliknutie na zariadenie otvorí veľké okno zariadenia**, nech sa zariadenie zobrazuje kdekoľvek (zoznamy Zariadenia a OT zariadenia,
Najväčšie expozície dnes na Prehľade, odkaz v upozornení, incidente, zistení alebo na mape). Okno ukazuje všetko
o zariadení v piatich častiach vľavo (Prehľad, Upozornenia a incidenty, Sieť, Prevádzka, História), s názvom
zariadenia, čipmi a lištou akcií nad nimi. **Dôkazy** (prečo si DENIS myslí, že zariadenie je tým, čím je, otvorené porty,
odtlačok) a **Zdroje** (ktoré kolektory ho videli, záznamy z adresára, správy zariadení a skenera) sú dve karty na
konci Prehľadu, každá s jednoriadkovým súhrnom; sú otvorené a jednu môžete zatvoriť stlačením jej nadpisu.
Adresy `#device/<id>/evidence` a `#device/<id>/sources` otvoria Prehľad a posunú danú kartu do zorného poľa. Escape, **×**
alebo tlačidlo Späť v prehliadači okno
zatvoria.

* **Ako sú karty rozložené.** Na Prehľade, v Upozorneniach a incidentoch a v Sieti stoja karty v dvoch stĺpcoch (v jednom stĺpci,
  keď je okno užšie než asi 870 pixelov). Karta ide do stĺpca, ktorý je zatiaľ kratší, takže krátka karta
  nikdy nenechá biele miesto vedľa vysokej. Poradie kariet je na každom zariadení rovnaké: najprv, či je to
  problém (Priorita, potom Informácie o zariadení, dôvody, Zistenia), potom podrobnosti a nakoniec nastavenia zariadenia.
  Karty sa umiestnia pri zobrazení časti, ešte raz po dočítaní a pri zmene veľkosti okna;
  nepohnú sa pri obnovení časti, pri otvorení či zatvorení karty ani kým v nejakej pracujete. Karta **Upozornenia** je
  jedna karta na celú šírku, lebo každé upozornenie je veta. **Prevádzka** je jeden stĺpec kariet na celú šírku.
* **Prevádzka a Sieť: Automatická obnova je vypnutá.** Tieto dve časti sa čítajú pri otvorení a znova po stlačení
  **Obnoviť** (riadok vedľa hovorí, kedy sa čítalo, „Prečítané o …“). V Sieti **Obnoviť** prečíta každú kartu
  časti vrátane *Komunikuje v tejto sieti s*. Stlačením **Automatická obnova: vypnutá** otvoríte tú istú ponuku ako na stránke Prevádzka
  (Vypnuté, 5 s, 10 s, 30 s, 1 min, 5 min); časť sa prečíta hneď a potom znova o jeden interval po skončení každého
  čítania. Zvolením iného intervalu ho zmeníte, **Vypnuté** ho zastaví. Kým je vypnutá, na pozadí sa v časti nič
  nečíta; na čítanie, ktoré ešte nedobehlo, sa čaká (čítania sa nikdy neprekrývajú; čítanie bez odpovede po 45 sekundách sa vzdá a
  karta povie *Server je nedostupný*), a nič sa nečíta, kým je karta prehliadača
  skrytá, kým je zobrazená iná časť alebo po zatvorení okna. Voľba patrí otvorenému oknu, jedna voľba
  pre obe časti (jeden časovač, ten, čo číta časť, ktorú vidíte): pre každé ďalšie zariadenie je opäť vypnutá
  (aj po **Predošlé** alebo **Ďalej**) a po zatvorení okna. Kým je zapnutá, karta pod ukazovateľom alebo s
  označeným textom sa ponechá tak, ako je, kým sa nepresuniete preč. Tabuľka **Nedávne spojenia** si pri opätovnom čítaní časti zachová zoradenie, čip a
  „Zobraziť viac“. Hlavička, čipy a pruh nad časťami (čo sa na zariadení práve uplatňuje)
  sa naďalej aktualizujú každých 10 sekúnd, nech je zobrazená ktorákoľvek časť.
* **Ikona na začiatku riadka** (Zariadenia, OT zariadenia a každý riadok Najväčších expozícií) zapína a vypína **rýchly bočný
  panel**: úzky súhrn vedľa zoznamu (priorita, najnovšie upozornenia, otvorené zistenia, kde je zariadenie zapojené,
  kľúčové fakty a lišta akcií). Ikona je stlačená, kým je jeho panel otvorený; opätovným stlačením alebo stlačením Escape
  ho zatvoríte. Ikona iného riadka presunie panel na to zariadenie. Kliknutie na riadok (nie na ikonu) namiesto toho
  otvorí veľké okno a panel sa zatvorí. Panel sa zatvorí aj vtedy, keď odídete zo stránky alebo riadok zmizne zo zoznamu
  (filtrom). Nemá adresu.
* **Shift** s kliknutím na riadok (alebo Shift+Enter na jeho názve) urobí to isté ako ikona.
* **Na telefóne** (šírka 640 pixelov a menej) sa ikona nezobrazuje a rýchly bočný panel nie je: ťuknutie otvorí veľké
  okno na celú obrazovku.
* **Adresa.** Otvorené okno má adresu `#device/<id>` alebo `#device/<id>/<section>`, kde časť je
  `overview`, `activity` (Upozornenia a incidenty), `network`, `traffic`, `evidence`, `history` alebo `sources`. Bez
  časti alebo s názvom, ktorý DENIS nepozná, sa otvorí na Prehľade. Otvorenie adresy alebo opätovné načítanie stránky na nej
  otvorí okno. Zatvorením sa vrátite na stránku, z ktorej ste prišli.
* **Predošlé a ďalšie.** Keď bolo okno otvorené zo zoznamu, **Predošlé** a **Ďalej** (klávesy **K** a **J**) ukážu
  zariadenie pred ním a po ňom v tom zozname, v poradí a s filtrami, aké mal pri otvorení okna, s jeho pozíciou
  („3 of 40“). Na koncoch sa nezacykľujú. Okno otvorené z odkazu v upozornení alebo z vloženej adresy nemá
  zoznam ani tieto tlačidlá.
* **Zriedka používané akcie sú pod Viac.** Lišta akcií zobrazuje **Upraviť zariadenie**, **Označiť ako známe** (keď zariadenie treba
  skontrolovať), **Reagovať…** a **Výnimky a základný profil**. Pod **Viac**: *Toto je to isté zariadenie ako…*, značky a
  rozdelenia hardvérovej adresy používanej viacerými zariadeniami, *Zrušiť zlúčenie* a **Odstrániť**. Ktoré z nich vidíte, závisí od
  vašej roly; osoba, ktorá nesmie nič meniť, nevidí žiadnu. V rýchlom bočnom paneli je aj **Výnimky a základný profil** pod
  **Viac**.
* Pri prvom otvorení veľkého okna v prehliadači riadok pod jeho hlavičkou vysvetľuje ikonu; **Rozumiem** ho v tomto
  prehliadači natrvalo ukončí.

**Čím spojenie bolo.** V časti **Prevádzka** zoznam *Nedávne spojenia* (pred 4.8.0 *Posledné ciele*) a v
**Sieti** *Komunikuje v tejto sieti s* pomenúvajú protokol každého spojenia na jednej z troch úrovní, ktoré sa nikdy nemiešajú:
**potvrdené obsahom** (DENIS ho rozpoznal v prvých paketoch, na akomkoľvek porte), **odhad podľa portu** (číslo portu zvyčajne
patrí nejakému protokolu; je to náznak, nikdy nie protokol) a **nerozhodnuté**. Upozornenia, ktoré menujú protokol známy len z portu,
nesú značku *(odhad z portu)*. Úrovne, dôvody a obmedzenia sú v [Čím spojenie bolo](connection-protocols.md).

## Jedno zariadenie, viac rozhraní

Notebook na Wi-Fi a v dokovacej stanici alebo server s dvoma sieťovými kartami má viac hardvérových adries. **Toto je
to isté zariadenie ako…** (pod **Viac**), návrh, ktorý potvrdí správca, alebo vlastné hlásenie zariadenia ich prepojí
do jedného zariadenia: jeden riadok v zozname, jedno riziko, jedna sada zistení. **Zrušiť prepojenie** (alebo *Zrušiť
zlúčenie* v okne zariadenia) z hardvérovej adresy znova urobí samostatné zariadenie.

**Čo zrušenie prepojenia vráti** (od 4.11.0). Zistenia, ktoré rozhranie malo pri prepojení, sa mu vrátia aj s prácou
na nich: zodpovedná osoba, poznámky, termín, stav a ticket, vrátane toho, čo sa odvtedy urobilo. Keď mali obe to isté
zistenie, dve pracovné úlohy sa pri prepojení spojili; zrušenie prepojenia ich rozdelí: zariadenie si nechá svoju a
rozhranie dostane svoju takú, aká bola pri prepojení, s jej ticketom. Zistenie, ktoré sa na zariadení objavilo po
prepojení, zostáva zariadeniu, rovnako ako práca na ňom; ak patrí rozhraniu, DENIS ho tam sám nájde znova. Upozornenia
sa nepresúvajú nikdy. Pri prepojení spred 4.11.0 DENIS nezaznamenal, odkiaľ zistenia prišli, takže jeho zistenia a
práca na nich zostávajú zariadeniu, ako predtým. *Zlúčiť* dva záznamy zariadenia, ktoré zmenilo hardvérovú adresu, je
niečo iné a nedá sa to vrátiť.

**„Môžu to byť dve zariadenia“** (od 4.11.0). Keď zariadenie s viacerými rozhraniami bolo aspoň 30 dní ticho a potom
sa ukáže iba jedno z jeho rozhraní, s adresou IPv4, ktorú dostalo až vtedy, jeho okno ukáže varovanie, pre správcu so
**Zrušiť zlúčenie**: adresu alebo sieťový adaptér mohlo prevziať iné zariadenie (notebook, ktorý dostal adresu
vypnutého servera). *Sieť → Nastavenie siete*, krok *To isté zariadenie?*, uvádza tie isté zariadenia. DENIS iba
varuje; zlúčenie nikdy nezruší sám. Varovanie skončí, keď sa znova objaví iné rozhranie zariadenia, keď aktívne
rozhranie deň nevidno, keď zlúčenie zrušíte alebo keď rozhrania znova prepojíte.

**Čo DENIS vynecháva podľa toho, čo zariadenie ukazuje** (od 4.11.0). Zariadenie, ktoré vyzerá ako priemyselné (podľa
protokolu, výrobcu alebo typu), sa nikdy nepinguje, neskenujú sa jeho porty a neposielajú sa mu sondy. Pri zariadení,
ktoré vyzerá ako router, DENIS nehlási, že sa jeho hardvérová adresa objavuje vo viacerých sieťach; skenuje sa ako
každé iné. Zariadenie môže predstierať jedno aj druhé, preto okno povie, keď jedno z toho platí, a prečo. Pri routeri
sa poznámka neukáže, keď ho DENIS sám určil ako bránu alebo keď jeho typ nastavil človek. Poznámka nemení nič na tom,
čo sa skenuje.

## Úprava zariadenia

Otvorte zariadenie (kliknite na riadok) → **Upraviť zariadenie** (vyžaduje rolu *editor*).

| Pole | Účel |
|---|---|
| Názov | zobrazuje sa všade namiesto objaveného názvu hostiteľa |
| Ikona | viac než 120 ikon v desiatich skupinách (počítače, sieť, kancelária, video a audio, inteligentná domácnosť, spotrebiče a roboty, energetika, priemysel…). Tlačidlo **Zmeniť…** je hneď vedľa ikony a otvorí okno s vyhľadávaním („robot“ nájde vysávač, kosačku aj priemyselného robota); *Automaticky* vyberie ikonu, ktorá sa hodí k typu zariadenia. Výber ikony nastaví aj zodpovedajúci typ zariadenia |
| Typ zariadenia | zoznam viac než 120 typov zoradených podľa názvu. Prvá položka **Automaticky (zistené: …)** sa naďalej riadi tým, čo nájde objavovanie; na opravu nesprávneho odhadu vyberte iný (ikona ho nasleduje, pokiaľ ste si ju nevybrali ručne). Výber ikony doplní typ, ktorý k nej patrí |
| Operačný systém, Výrobca | oprava nesprávneho odhadu (voľný text) |
| Stav | `active`, `spare`, `retired`, `lost`, `stolen` |
| Kritickosť | `low`, `normal`, `high`, `critical`: ako veľmi upozornenia tohto zariadenia vážia v jeho riziku |
| Vlastník, Oddelenie, Umiestnenie | kto zodpovedá a kde sa nachádza |
| Zóna / bunka, Úroveň Purdue | sieťová zóna; úroveň Purdue (0–5, 3,5 = DMZ) pre priemyselné zariadenia |
| Inventárne číslo, Sériové číslo, Model, Dodávateľ | identifikátory v inventári |
| Dátum nákupu, Cena, Záruka do | životný cyklus |
| Stíšiť upozornenia do | do konca zadaného dátumu žiadne upozornenia o tomto zariadení v chate, e-mailom ani do PagerDuty (v konzole sa upozornenia stále zobrazujú) |
| Štítky | voľné štítky (ukladajú sa malými písmenami) |
| Poznámky | voľný text |
| Vlastné polia | ľubovoľné dvojice názov/hodnota, ktoré potrebujete („Cost centre“, „VLAN“…) |

Pole vymažete tak, že ho vyprázdnite. Každá zmena sa zaznamená s tým, **kto, kedy, stará hodnota → nová hodnota**, a zobrazuje sa na
karte **História** na stránke zariadenia (správcovia vidia aj globálnu stránku **Auditný záznam**).

## Front kontroly

Objavovanie nájde zariadenia; len človek môže povedať *„áno, to sem patrí“*. Každé zariadenie začína ako **neskontrolované**.
Na karte Zariadenia zaškrtnite **treba skontrolovať**, aby ste ich videli (číslo v zátvorke je počet). Novoprichádzajúce nesú prvé dva
týždne aj malý štítok **nové**.

* Otvorte zariadenie a stlačte **Označiť ako známe**, alebo **Upraviť zariadenie** a uložte (uloženie ho označí ako skontrolované).
* Prijali ste celý zoznam? Vyfiltrujte a stlačte **Označiť všetky zobrazené ako známe**.
* Zariadenia pridané ručne sa počítajú ako skontrolované.

Karta **Zistenia** vypisuje zariadenia, ktoré ešte čakajú, a karta **Súlad** meria, na koľko z registra sa
pozrel človek, čo je to, na čo sa pýta audítor („ako riešite neoprávnené zariadenia?“).

## Zariadenia, ktoré (ešte) nie sú v sieti

**+ Pridať zariadenie** zaregistruje zariadenie ručne, napríklad náhradný notebook v skrini, vypnutý switch v racku alebo
zariadenie, o ktorom viete, že príde. MAC adresa je voliteľná:

* S MAC si DENIS záznam *osvojí*, keď sa zariadenie objaví, a **nenahlási** ho ako „nové zariadenie“.
* Bez nej mu DENIS dá súkromnú zástupnú adresu (`02:54:42:…`); neskôr môžete vytvoriť nový záznam so skutočnou
  MAC.

Ručne vytvorené zariadenia sú označené **ručne**. *Správca* môže vymazať zariadenie, vytvorené ručne alebo objavené,
na ktoré nič neodkazuje (žiadne pravidlo, výnimka, sledovanie, zóna ani politika segmentácie ho nemenuje, nie je
potvrdené ako brána, nie je v zozname Nezasahovať ani súčasťou zariadenia s viacerými rozhraniami a žiadna akcia
vynucovania, upozornenie ani udalosť sa ho netýka); objavené zariadenie sa pri ďalšom videní vráti ako nové
zariadenie. Zariadenie, na ktoré niečo odkazuje, sa odmietne (`409`, odpoveď povie čo): nastavte mu namiesto toho stav
`retired`. Okno zariadenia ponúka správcovi **Odstrániť** (pod **Viac**) pre každé zariadenie okrem samotného DENIS a
pri odmietnutí vymazania ukáže tento dôvod v dialógu. Vymazanie odstráni zariadenie aj z pamäte bežiaceho objavovania,
takže jeho ďalšie uloženie nezakopne o chýbajúci riadok.

## Plánované zariadenia

Zariadenie objednané, ale ešte nie v sieti, je **plánované zariadenie**: vlastný záznam mimo registra.
Nie je to zariadenie v inventári. Nemá zástupnú hardvérovú adresu, nepočíta sa do licencie, nedokončí krok na
stránke Štart, nevyvolá upozornenie ani incident, nikdy nie je cieľom akcie a nikdy nenastaví „prvýkrát videné“ zariadenia. Prečo:
plán je to, čo máte v úmysle, nie to, čo ukazuje sieť; samostatný záznam drží oboje oddelene a databáza s plánovanými
zariadeniami je stále čitateľná predchádzajúcou verziou. Všetko nižšie je dostupné aj cez API: [API](api.md).

**V konzole.** Plánované zariadenia sú druhý pohľad na stránke **Zariadenia**: prepínač s dvoma kompaktnými tlačidlami, **V sieti**
a **Plánované** (s počtom plánovaných zariadení), je prvý ovládací prvok v riadku nástrojov oboch pohľadov, vedľa vyhľadávania.
Pohľad **Plánované** má ovládací prvok **Zoskupiť**, **Podľa stavu** (tabuľka) alebo **Podľa očakávaného dátumu** (karty pre človeka stojaceho pri
zariadení, pozri nižšie), a jeden výber lokality spoločný s tabuľkou zariadení. Adresy sú `#assets`, `#assets/planned` (zoskupené podľa
stavu), `#assets/planned/arrivals` (zoskupené podľa očakávaného dátumu; to bola adresa bývalej karty Arrivals a stále funguje),
`#assets/planned/<id>` pre záznam a `#assets/planned/import`. Tabuľka zariadení
plánované zariadenie nikdy nevypíše a jej počet (`Devices (n)`) ho nikdy nezahŕňa. Správca, ktorému plánované zariadenia čakajú na
rozhodnutie, vidí nad tabuľkou zariadení jeden nevýrazný riadok „{n} plánovaných zariadení čaká na vaše potvrdenie.“ s tlačidlom **Zobraziť**;
odznak tam nie je, lebo návrh nie je upozornenie.

![Pohľad Plánované na stránke Zariadenia](../../docs/img/planned-devices.png)

![Plánované zariadenie s kandidátom](../../docs/img/planned-device-record.png)

* **Plánované** vypisuje záznamy so súhrnným riadkom („12 planned devices: 10 observed, 1 waiting for confirmation, 1 not seen yet“),
  vyhľadávaním (názov, sériové číslo, inventárne číslo, adresa, referencia), filtrom podľa stavu a zoraditeľnými stĺpcami; 100 riadkov na stránku. Stav je
  tvar a slovo: *Plánované*, *Čaká na potvrdenie* (DENIS našiel kandidáta), *Zaznamenané* (prepojené), *Stiahnuté*. Plánované
  zariadenie, ktorého dátum uplynul, hovorí „Očakávané {date}, zatiaľ nevidené“, v rovnakom neutrálnom vzhľade ako každý riadok: oneskorená dodávka nie je
  porucha siete. Na telefóne je tabuľka zoznam kariet.
* **Pridávanie a úprava.** **+ Pridať plánované zariadenie** (editori) otvorí jeden formulár: lokalita, názov, typ, model, vlastník, oddelenie, umiestnenie, ako ho DENIS
  rozpozná (očakávaná hardvérová adresa, sériové číslo, inventárne číslo, očakávaný názov hostiteľa, očakávaná IP adresa), očakávaný dátum
  s prepínačom pre oznámenie (vyžaduje dátum), vaša referencia, poznámky. Uveďte aspoň jedno z: názov, referencia, sériové číslo, inventárne
  číslo alebo očakávaná adresa. Každá správa sa zobrazí pod svojím poľom. **Pridať zariadenie** v tabuľke zariadení, odoslané **bez hardvérovej
  adresy**, nevytvorí zástupné zariadenie: otvorí tento formulár s poľami spoločnými pre oba a vymenuje tie, ktoré plán
  neuchováva (kritickosť, stav, štítky, vlastné polia a podobne), aby sa na zariadení nastavili po prepojení. S adresou sa
  **Pridať zariadenie** nemení.
* **Záznam** sa otvorí v dialógu: plán, odkiaľ pochádza (napísaný, importovaný, vytvorený cez API) a pri prepojenom zázname
  zariadenie, s ktorým je prepojený, s tabuľkou toho, čo hovorí plán, čo ukazuje zariadenie (*rovnaké* alebo *iné*, slovami) a
  odkiaľ pochádza hodnota zariadenia; čo prepojenie do zariadenia zapísalo; a rozdiely, ktoré teraz existujú (zobrazujú sa, nikdy sa neriešia).
  **Stiahnuť** (záznam, ktorý je plánovaný alebo čaká) sa najprv spýta a dá sa vrátiť cez **Obnoviť**; **Odstrániť** (správca, pre
  plánovaný alebo stiahnutý záznam) hovorí, že sa to nedá vrátiť a že celý záznam zostáva v auditnom zázname. Na prepojenom zázname
  sa obe zobrazujú, ale sú vypnuté, s dôvodom „Najprv zrušte prepojenie.“. Okno prepojeného zariadenia ukazuje „Plánované ako: {name}“ a
  tlačidlo na plán.
* **Návrh** (správcovia lokality) ukazuje kandidáta s tou istou tabuľkou a pred tlačidlami, ktoré polia by „áno“
  zapísalo do zariadenia („where the device has none; nothing the network showed is changed“). **Áno, je to toto zariadenie** prepojí dvojicu
  a zatvorí ostatné návrhy záznamu; **Nie toto zariadenie** sa zapamätá a už sa nenavrhne. Editori a čitatelia namiesto tlačidiel vidia,
  kto rozhoduje. **Prepojiť so zariadením...** prepojí záznam ručne: vypíše voľné zariadenia lokality záznamu (najviac 50,
  s vyhľadávaním), ukáže porovnanie s rozdielmi na prvom mieste a pred potvrdením povie, čo sa zapíše.
* **Zrušiť prepojenie** (správcovia) najprv povie, čo sa stane: plán sa vráti do stavu *Plánované*, ktoré skopírované polia sa vrátia,
  lebo sú stále tak, ako ich prepojenie zapísalo, ktoré zostanú, lebo ich medzitým zmenil človek, a že DENIS dvojicu už sám neprepojí.
  Potom oznámenie uvedie, čo server urobil.
* **Podľa očakávaného dátumu** je pre človeka stojaceho pri zariadení s telefónom: tie isté záznamy ako karty zoskupené podľa očakávaného dňa:
  dnes, tento týždeň, očakávané skôr a zatiaľ nevidené, neskôr, bez dátumu, nedávno zaznamenané (posledných 7 dní), zaznamenané skôr a
  stiahnuté (posledné dve skupiny sú na začiatku zbalené). Vyhľadávanie a filter **Zobraziť** platia ako v tabuľke. **Je tu: zadajte jeho
  hardvérovú adresu** prevezme adresu zo štítku zariadenia a uloží len ju; DENIS zariadenie prepojí, keď uvidí presne túto
  adresu, a karta dovtedy hovorí „Waiting for DENIS to see {address} on the network...“. Neexistuje tlačidlo, ktoré by zariadenie označilo
  ako doručené: plán nikdy nie je dôkaz. Záznam s kandidátom ukazuje **Skontrolovať a potvrdiť** (správca) alebo hovorí,
  že potvrdzuje správca. **Nepríde: stiahnuť** je cesta pre záznam, ktorý nepríde.
* **CSV.** **Šablóna CSV** a **Exportovať CSV** stiahnu súbory; **Importovať CSV...** (editori) otvorí dialóg v troch krokoch: vyberte
  súbor (nad 5 MB sa odmietne skôr, než sa čokoľvek pošle), *Náhľad* (počty, potom riadky, ktoré najprv potrebujú pozornosť: čo by sa
  vytvorilo, zmenilo alebo ponechalo, so starou a novou hodnotou každej zmeny, nič sa ešte nezapisuje), *Použiť*. Riadok bez kľúča
  sa vynechá, pokiaľ pre neho (alebo pre všetky takéto riadky) nezvolíte **Napriek tomu vytvoriť**; každá voľba vytvorí nový náhľad, lebo
  ju zahŕňa odtlačok náhľadu. Riadky s konfliktom alebo chybou sú vymenované a neimportujú sa; zvyšok sa použije. Ak sa plánované zariadenie alebo
  súbor zmenili od náhľadu, neimportuje sa nič a dialóg to povie s **Znova zobraziť náhľad**.

Čo smie každá osoba: čitatelia vidia všetko a sťahujú šablónu a export; editori pridávajú, upravujú, sťahujú, obnovujú a
importujú; správcovia lokality a správcovia navyše potvrdzujú alebo odmietajú návrh, prepájajú ručne, rušia prepojenie a mažú. Ovládací prvok,
ktorý rola nikdy nemôže použiť, sa nekreslí; ten, ktorý zakazuje stav, sa kreslí vypnutý s dôvodom; pri lokalite, ktorú smiete čítať, ale nie meniť,
sa na mieste zobrazí odpoveď servera („Túto lokalitu môžete čítať, ale nie meniť.“). API token nikdy neprepája, neruší prepojenie, nerozhoduje ani
nemaže.

**Čo záznam obsahuje.** Názov, typ, vlastníka, oddelenie, umiestnenie, model, sériové číslo, inventárne číslo,
očakávanú hardvérovú adresu, očakávanú IP adresu, očakávaný názov hostiteľa, očakávaný dátum (`YYYY-MM-DD`), prepínač pre
oznámenie „planned but not seen“, poznámky a voliteľnú vlastnú referenciu (napríklad riadok objednávky; jedinečnú v rámci
lokality). Každý záznam patrí jednej lokalite a tú si ponecháva. Najviac 25 000 na tenanta (na inštaláciu, keď nemá tenantov).

**Stavy.** `planned` (čaká), `suggested` (DENIS našiel kandidáta, ktorým si nemôže byť istý, a pýta sa človeka),
`matched` (prepojený so zariadením), `withdrawn` (nepríde). Prepojený záznam sa dá stiahnuť alebo vymazať len po zrušení
prepojenia; vymazať sa dá len `planned` alebo `withdrawn` záznam (správcom). „Po termíne“ nie je stav, ale filter
vypočítaný pri čítaní: záznam je stále `planned` alebo `suggested`, jeho oznámenie je zapnuté a od očakávaného dátumu uplynulo 7 dní.
Pred dátumom je „planned for ...“, nikdy nie porucha.

**Párovanie.** Úloha (každých 5 minút na vedúcom uzle a raz po každej úprave) porovná záznamy lokality so
zariadeniami tej istej lokality, nikdy naprieč lokalitami:

* **Jasná zhoda** sa prepojí sama (`linked_by` je `auto:mac`): presne jeden záznam lokality má očakávanú
  hardvérovú adresu, presne jedno zariadenie lokality ju má, toto zariadenie nie je prepojené s iným záznamom ani
  nie je zhodou druhého (dve rozhrania jedného zariadenia), dvojica nebola nikdy odmietnutá a zariadenie neukazuje inú hodnotu tam, kde ju plán má (IP adresa, názov hostiteľa, sériové číslo,
  inventárne číslo).
* Všetko ostatné je **návrh**, ktorý správca prijme alebo odmietne: dva záznamy pre dve rozhrania jedného
  zariadenia (`mac`, 4.11.0), rovnaká hardvérová adresa s inou hodnotou
  (`mac_conflict`), očakávaná IP adresa, ktorú teraz drží presne jedno zariadenie (`ip`), očakávaný názov hostiteľa
  (úplný názov, inak prvý štítok, keď je jedinečný na oboch stranách, `hostname`), sériové číslo, ktoré nie je
  zástupné a rovná sa sériovému číslu zariadenia (`serial`), inventárne číslo rovné číslu zariadenia (`asset_tag`).
  Návrh uchováva hodnotu plánu, hodnotu zariadenia, odkiaľ hodnota zariadenia pochádza (zaznamenaná, ohlásená
  zariadením alebo napísaná), kedy, a každú hodnotu plánu, ktorej zariadenie odporuje (4.10.1, pri každom z týchto
  dôvodov). Záznam má najviac 10 otvorených návrhov.
* Hardvérová adresa spravovaná lokálne (vrátane zástupnej `02:54:42:...` zariadenia pridaného bez
  adresy) alebo taká, ktorú správca označil ako používanú viacerými zariadeniami, nikdy nie je dôkazom. Zástupné sériové číslo
  (`N/A`, `0000`, ...) tiež nikdy.
* Zariadenie, ktoré sa jasne zhoduje s plánom, stále vyvolá bežné upozornenie na nové zariadenie: plán detekciu nestíši.

**Prepojenie.** Nemení žiadne sieťové údaje: adresy, názvy, história, základné línie a upozornenia zariadenia zostávajú tak, ako ich
vytvorila sieť. Zadané polia plánu (názov, typ, vlastník, oddelenie, umiestnenie, model, sériové číslo, inventárne číslo) sa
skopírujú do zariadenia **len tam, kde je pole zariadenia prázdne**: čo človek napísal na zariadenie, sa nikdy neprepíše.
Každé skopírované pole je uvedené s predchádzajúcou hodnotou. Rozdiel zostáva viditeľný a nerieši sa. História zariadenia
ukazuje prepojenie ako každú úpravu (kto: osoba alebo `planned-match`).

**Cesta späť.** Správca zruší prepojenie: záznam sa vráti do `planned`, dvojica sa zapamätá (úloha ju už nikdy
sama neprepojí; človek to stále môže), a každé skopírované pole, ktoré je stále tak, ako ho prepojenie zapísalo, sa vráti. Pole,
ktoré medzitým niekto zmenil, sa nechá a v odpovedi sa vymenuje. Ak sa prepojené zariadenie vymaže, záznam sa sám vráti do
`planned` (nie je čo vracať).

**Oznámenie „planned but not seen“.** So zapnutým oznámením záznam, ktorý je po očakávanom dátume a 7 dňoch stále `planned` alebo `suggested`,
vyvolá jedno oznámenie v zvončeku (editorom a správcom na jeho lokalite; nikdy nie upozornenie); kliknutím naň sa otvorí záznam (`#assets/planned/<uid>`).
Zatvorí sa (len v zvončeku), keď sa záznam prepojí, stiahne alebo vymaže, alebo sa jeho dátum posunie. Dátumy sa počítajú v dňoch
UTC, takže okolo polnoci môže oznámenie pri lokalite ďaleko od UTC prísť až o deň skôr alebo neskôr.

**Ktoré zariadenia a sériové čísla sa počítajú.** Zariadenie, ktoré nikdy nebolo videné v sieti (pridané ručne, `last seen`
prázdne), sa nikdy neprepojí jasnou zhodou; stále ho možno navrhnúť podľa adresy, názvu, sériového čísla alebo inventárneho čísla.
Sériové čísla zariadenia sú to, ktoré človek napísal do jeho polí, a tie, ktoré nahlásil switch alebo konektor pre
zariadenie, na ktoré je viazaný (cez overený kanál alebo vlastným vyhlásením správcu); návrh povie, ktoré.
Sériové číslo, ktoré zariadenie hlási a líši sa od plánu, zmení jasnú zhodu na návrh. Prepojený riadok, ktorý sa stane
rozhraním iného zariadenia (pravidlá identity alebo zlúčenie), si prepojenie odnesie do nového zariadenia.

**CSV: šablóna, export, náhľad, použitie, opätovný import.** `GET /api/planned-devices/template.csv` je hlavičkový riadok
(`uid, external_ref, site, name, type, owner, department, location, model, serial, asset_tag, expected_mac, expected_ip,
expected_hostname, expected_date, notice, notes`, oddelené čiarkami, UTF-8); vyplňte po jednom riadku na zariadenie. Export
(`export.csv`) má rovnaké stĺpce, obsahuje vaše záznamy a dá sa importovať späť bez zmeny. Import má dva kroky.
**Náhľad** hovorí pre každý riadok, čo by sa stalo: *vytvoriť*, *aktualizovať* (s poľami a ich starými a novými hodnotami),
*bez zmeny*, *potrebuje rozhodnutie* alebo *chyba*, a dáva odtlačok; nič nemení a DENIS si z neho nič neuchováva.
**Použitie** pošle ten istý súbor s týmto odtlačkom a zapíše všetko v jednej transakcii; ak sa plánované zariadenie alebo súbor
od náhľadu zmenili, odpovie `planned_import_preview_stale` a nezapíše nič a urobíte náhľad znova. Riadky, ktoré
potrebujú rozhodnutie alebo majú chybu, sa vynechajú; zvyšok sa použije.

*Opätovný import nič nezmení dvakrát.* Riadok pomenúva svoj záznam cez `uid`, inak cez vašu referenciu
(`external_ref`), inak cez sériové číslo (zástupné ako `N/A` sa nepočíta), inak cez inventárne číslo, vždy v rámci
lokality riadka. Takže ten istý súbor importovaný dvakrát nevytvorí duplikáty a zmenená bunka aktualizuje len dané
pole. Prázdna bunka nikdy nevymaže pole (vymažte ho na samotnom zázname) a stĺpec, ktorý súbor nemá, nič nemení.
Všetky kľúče na riadku sa musia zhodovať: nová referencia so sériovým alebo inventárnym číslom, ktoré už patrí
záznamu, potrebuje rozhodnutie (bol by to druhý záznam toho istého zariadenia). Riadok bez týchto kľúčov by sa pri
každom importe pridal znova: potrebuje rozhodnutie a môžete zvoliť „create anyway“ pre všetky takéto riadky alebo pre
vymenované. Dva riadky pre jeden záznam alebo sériové číslo či štítok spoločný dvom záznamom lokality tiež potrebujú
rozhodnutie (uveďte `uid`). `uid`, ktorý DENIS nepozná alebo ktorý patrí lokalite, ktorú nesmiete meniť, je chyba s
rovnakou odpoveďou v oboch prípadoch. Stĺpec site prijíma `local`, názov lokality alebo ID lokality; prázdna bunka
lokality znamená miestnu lokalitu (riadok s `uid` si ponecháva lokalitu záznamu), takže ten, kto miestnu lokalitu
čítať nesmie, ju musí vyplniť. Importujete len do lokalít, ktoré smiete meniť; riadok, ktorý nič nemení v lokalite,
ktorú smiete len čítať, je jednoducho *bez zmeny*. Najviac 5 000 riadkov (a 64 buniek na riadok, 5 MiB) na súbor a 25
000 plánovaných zariadení na tenanta; číslo riadka je riadok, ktorý ukazuje tabuľkový program (prázdne riadky sa
počítajú). Bunky, ktoré by tabuľkový program spustil ako vzorec (začínajúce na `=`, `+`, `-` alebo `@`), sa exportujú
s úvodným apostrofom, ktorý import opäť odstráni. Import sa audituje ako jeden riadok `planned.import` s počtami a
odtlačkami, nikdy s obsahom, a zobudí párovanie. Takto vytvorené záznamy majú pôvod `csv`. Existujúci **Importovať
CSV** pre zariadenia (potrebuje stĺpec `mac`) sa nemení.

## Adresy vašich sietí

*Sieť → Adresy* (4.10.0) ukazuje pre každú sieť, ktorú DENIS sleduje, s ktorými adresami bolo v poslednom čase videné zariadenie a ktoré sú
bez záznamu. Je to čítanie toho, čo DENIS uchoval: do siete sa nič neposiela, nič sa neprideľuje ani nerezervuje a DENIS
nečíta server DHCP. Každá prihlásená osoba vidí siete lokalít, ktoré smie čítať.

**Čo znamená „bez záznamu“.** Adresa je *bez záznamu*, keď DENIS nemá za posledných N dní žiadne videnie zariadenia s ňou
(30, pokiaľ nezvolíte 7, 90 alebo 365). **Neznamená** to, že ju nikto nepoužíva. DENIS počúva, takže adresa zostane bez
záznamu, keď je jej zariadenie vypnuté alebo nehovorí nič tam, kde ho DENIS počuje, keď je za routerom, alebo keď niekto
zariadenie odstránil z registra. Adresu pred pridelením zariadeniu overte. Zoznam rozlišuje tri druhy:

| Stav | Význam |
|---|---|
| Videné predtým | zariadenie s ňou bolo videné, ale dávnejšie; zobrazí sa čas a zariadenie |
| Plánované, nevidené | žiadne videnie sa neuchováva a očakáva ju [plánované zariadenie](#plánované-zariadenia), ktoré ešte nie je spárované |
| Žiadny záznam | neuchováva sa o nej vôbec nič; susedné adresy tohto druhu sú jeden riadok |

**Kedy DENIS hovorí „Nedá sa určiť“.** Vtedy nevie povedať ani „nevidené N dní“ a dôvod stojí vedľa siete:

* v tomto čase nebolo v sieti videné žiadne zariadenie, takže DENIS ju pravdepodobne nepočuje;
* záznam je mladší než zvolený počet dní: DENIS alebo sledovanie tejto siete sa začalo neskôr, alebo boli jej najstaršie zariadenia
  odstránené. Začiatok je najstaršie videnie, ktoré sa v tejto sieti ešte uchováva, takže môže byť len príliš neskorý, nikdy príliš skorý;
* DENIS bol v tomto čase viac než 24 hodín vypnutý alebo tak dlho nepočul žiadny paket (vlastné siete tejto inštalácie;
  najviac za posledných 90 dní);
* nefunguje rozhranie zachytávania, agent nehlási alebo z celej lokality nebolo 24 hodín videné žiadne zariadenie;
* zariadenie v sieti použilo v tomto čase viac než asi 20 adries: DENIS uchováva z každého zariadenia 20 najnovších;
* lokalita má takmer toľko zariadení, koľko DENIS uchováva (45 000 z 50 000);
* IPv6: sieť má priveľa adries na počítanie, takže sa vypisujú len tie, ktoré boli videné.

Sieť, ktorú DENIS vidí len cez zrkadlenú prevádzku, je tak označená: za routerom DENIS vidí hardvérovú adresu routera
a zariadenia mu môžu ujsť. Čo DENIS v tomto prípade nevie zaznamenať: dni
uprostred obdobia, v ktorých nebežal agent.

**Čísla.** *Adresy* je to, čo môžu mať zariadenia v sieti (IPv4 bez adresy siete a broadcastu). Je to súčet
*Videné* a *Bez záznamu*. Dve zariadenia videné s jednou adresou sa počítajú ako jedna adresa; obe sa vypíšu, najnovšie prvé. Siete, ktoré
sa prekrývajú, sa počítajú každá zvlášť. Zariadenie, ktoré vaša licencia neuvádza, sa počíta bez názvu, aby jeho adresa nevyzerala
nevyužitá. Siete sú tie z Nastavenia, Zachytávanie a pre vzdialenú lokalitu sieť, ktorú hlási jej agent.

To isté je v [API](api.md): `GET /api/network/addresses` a `GET /api/network/addresses/list`.

## Životný cyklus a stav

* Zariadenia so **zárukou**, ktorá uplynula alebo uplynie do 60 dní, sú v reporte uvedené pod
  *Lifecycle: needs attention* a stránka zariadenia ukazuje odpočet.
* Zariadenie so stavom **lost** alebo **stolen** je uvedené v tej istej časti.
* Vyradené a náhradné zariadenia sa očakávajú offline a nikdy nevyvolávajú upozornenia „went silent“.

## Zoskupenie a filtrovanie zoznamu

**Zoskupiť podľa** (hore na karte Zariadenia) rozdelí zoznam na časti podľa **typu**, **umiestnenia** alebo **vlastníka**,
každú s počtom; zariadenia bez zadanej hodnoty poľa skončia v skupine „unset“ na konci. **Filtre**
kombinujú viacero podmienok naraz (typ, umiestnenie, výrobca a vlastník, vyberané z toho, čo naozaj máte v
registri, plus časť textu z odhadu OS), takže „type is computer, location is Office 11, OS contains Unix“ zúži presne
na toto. Oboje je pre každý prehliadač a mení len to, čo sa *zobrazuje*; **Zariadenia CSV** vždy exportuje všetko.

**Prvýkrát videné {from} – {to}**: pruh **Nových zariadení** na Prehľade otvorí zoznam obmedzený na zariadenia prvýkrát videné
v tom čase, s čipom, ktorý to hovorí; **×** na čipe znova zobrazí celý zoznam. Ten istý zoznam má vlastnú adresu,
`#assets/first/<from>-<to>` (unixové sekundy, koniec nie je zahrnutý), takže si ju môžete uložiť alebo poslať kolegovi. Zariadenie
medzitým vymazané alebo zlúčené nie je ani v pruhu, ani v zozname.

Vo veľkej sieti sa zoznam vykresľuje lenivo: nad niekoľko stoviek zariadení filtrovanie, zoraďovanie a zoskupovanie stále
prebiehajú nad všetkými zariadeniami, ale kreslia sa len riadky blízko miesta, kam ste posunutí, takže tabuľka zostáva plynulá
aj s tisíckami zariadení. Menšie siete vyzerajú a správajú sa presne ako predtým.

## Export a import CSV

**Zariadenia CSV** (tlačidlo na karte Zariadenia vedľa **Importovať CSV**) exportuje všetky zariadenia, objavené aj zadané
stĺpce spolu, bez ohľadu na práve použité zoskupenie alebo filter.
Stĺpec `ipv6` vypisuje adresy IPv6 zariadenia (najnovšie prvé, oddelené bodkočiarkami); je prázdny, pokiaľ DENIS nebeží s `--ipv6`, a import ho ignoruje.

Na **úpravu v tabuľkovom programe a spätný import**:

1. Exportujte, otvorte v Exceli/LibreOffice/Google Sheets, upravte upraviteľné stĺpce (`display_name`, `asset_tag`,
   `serial_number`, `owner`, `location`, `warranty_expires`, `tags`, `custom.<name>`…).
2. Uložte ako CSV a kliknite na **Importovať CSV** (rola *editor*).

Pravidlá:

* Stĺpec **`mac`** identifikuje zariadenie; je povinný. Neznáme MAC vytvoria ručné zariadenia.
* **Prázdne bunky nič nemenia.** Na vymazanie hodnoty použite formulár úprav.
* Stĺpce, ktoré opisujú objavovanie (`ip`, `vendor`, `risk_score`, …), môžu v súbore zostať; ignorujú sa.
* **`site`** je voliteľný: `local`, názov lokality alebo ID lokality (export zapisuje názov). Vyberá zariadenie, keď je
  rovnaká MAC známa na viacerých lokalitách (bez neho sa takýto riadok odmietne), a nastavuje lokalitu nového ručného
  záznamu (bez neho miestnu lokalitu). Neznáma lokalita alebo názov zdieľaný dvoma lokalitami je chyba riadka. Každý riadok sa
  kontroluje proti vášmu prístupu k jeho lokalite: riadok pre lokalitu, ktorú smiete len čítať, sa odmietne s vlastnou chybou a
  ostatné riadky sa aj tak použijú.
* `tags` sa oddeľujú znakom `;`. Vlastné polia používajú predponu `custom.` a zachovávajú veľkosť písmen.
* Dátumy sú `YYYY-MM-DD`. `status`, `criticality`, `icon`, `purdue_level` musia byť platné hodnoty.
* Súbor musí mať ≤ 5 MB a ≤ 5 000 riadkov. Súhrn ukáže, koľko riadkov sa vytvorilo, aktualizovalo, zostalo bez zmeny
  a ktoré riadky mali problémy (s dôvodom). Dobré riadky sa aj tak použijú.
* Od 4.11.0 je riadok s viac hodnotami než stĺpcami chybou (hodnotu, ktorá obsahuje čiarku, dajte do úvodzoviek; prázdne bunky na
  konci riadka sa nepočítajú) a súbor, v ktorom je ten istý stĺpec dvakrát, sa odmietne.
* Dvojitý import toho istého súboru nič nezmení.

**Bezpečnosť:** názvy pochádzajú zo siete a môžu obsahovať vzorce. V exportoch dostanú bunky začínajúce na `=`, `+`,
`-` alebo `@` predponu apostrof, aby ich tabuľkový program nespustil; import ho znova odstráni.

## Vyhľadávanie

Filtrovacie pole na karte Zariadenia prehľadáva IP, MAC, názov, výrobcu, typ, OS, porty, lokalitu **a** vlastníka, sériové
číslo, inventárne číslo, umiestnenie, oddelenie, zónu, stav a štítky.

Na zistenie, **ktoré zariadenie malo adresu v danom čase**, napíšte do toho istého poľa adresu, `@` a čas:
`10.0.20.15 @ 2026-10-21 14:02` (váš miestny čas). DENIS vypíše každé zariadenie, ktoré adresu používalo do piatich minút
od tohto času, s oknom, v ktorom ju malo, portom switcha, na ktorom bolo vtedy videné, a zariadeniami, ktoré ju používali
potom. Keď je uvedených viac zariadení (presunutý prenájom DHCP), porovnajte okná: DENIS za vás nikdy nevyberá jedno.
Zariadenie, ktoré preposiela prevádzku iným (router, firewall), je označené, lebo adresa môže patriť
počítaču za ním.

## Karta História

Od 4.8.0 je História zariadenia časť veľkého okna zariadenia, nie karta bočného panela. Tento nadpis zostáva,
aby staršie odkazy ďalej fungovali; text je pod [Časťou História](#časť-história).

## Časť História

Časť **História** zariadenia (šiesta v zozname okna, adresa `#device/<id>/history`) dáva všetko, čo DENIS o zariadení vie, do jedného zoznamu od najnovšieho, po 200 záznamov na
stránku („Zobraziť staršie záznamy“ prečíta ďalšiu). Číta tabuľky, ktoré DENIS už uchováva, a nič nové neukladá:

![Časť História zariadenia](../../docs/img/device-timeline.png)

| Skupina | Čo ukazuje | Odkiaľ pochádza |
|---|---|---|
| Adresy | adresa sa začala používať, bola naposledy videná | história IPv4 a IPv6 zariadenia |
| Port a VLAN | port switcha, na ktorom bolo videné, presuny, zmeny VLAN | tabuľky portov switchov a protokol zmien |
| Kontakty | prvý kontakt s partnerom (raz za deň a za partnerské zariadenie), prvýkrát kontaktované | vzťahy z prevádzky |
| Upozornenia a udalosti | upozornenia, tiché upozornenia, iné udalosti, zmeny odtlačku | udalosti |
| Incidenty | incident otvorený pre zariadenie | incidenty |
| Reakcie | čo DENIS alebo človek so zariadením urobil a každý krok | evidencia vynucovania |
| Identita | prepojené rozhrania, zlúčené kópie, návrhy a rozhodnutia o nich | prepojenia zariadení, zlúčenia, návrhy |
| Zmeny | úpravy, potvrdenia a iné zmeny stavu | auditný záznam a protokol rozhodnutí |

Každý záznam hovorí, odkiaľ pochádza (senzor, switch, konektor, osoba, DENIS) a odkiaľ to DENIS vie
(zaznamenané, nahlásené iným systémom, odvodené, zadané alebo rozhodnuté). Zariadenie zložené z viacerých rozhraní ukazuje
históriu všetkých. Zariadenie na lokalite, ktorú nesmiete čítať, sa nenájde a partner alebo navrhnutý partner na takej
lokalite sa zo záznamov vynechá, ako všade inde. Tlačidlá filtrov a výber obdobia zoznam zužujú.

Udalosti, upozornenia a presuny portov staršie než doba uchovávania (Nastavenia → Dáta → Retencia dát, 90 dní, pokiaľ ste ju
nezmenili) sa mažú a časť to na konci zoznamu povie. Adresy, „first seen“ a „last seen“ sa nikdy nemažú.
Pri zariadení s viac než 2 000 vzťahmi z prevádzky alebo 500 úpravami časť číta najnovšie z nich a povie, že
niektoré staršie nemusia byť uvedené.
V zozname nie sú: zmeny názvu hostiteľa a zmeny odpovede na otázku „spravuje niečo toto zariadenie“, ktoré DENIS
neukladá.

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým vypisovali na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popisom, ktorý vysvetľuje; odkaz „Viac v dokumentácii“ v ňom vedie sem.

* Kto od začiatku svojej základnej línie prevádzky odoslal a prijal najviac: živý rebríček, nie graf v čase. Brána a tento monitorovací hostiteľ sa vynechávajú automaticky; kliknutím na × pri zariadení ho skryjete aj z týchto troch zoznamov.
* Krížovo porovnáva vlastné objavovanie DENIS s inventárom stiahnutým z týchto zdrojov: páruje podľa názvu hostiteľa, zobrazuje ako doplnkový kontext, nikdy nezapisuje späť a nikdy sa nepoužije na prepísanie vlastnej identity zariadenia podľa odtlačku.

<!-- source-sha256: 1252202325cf8551e4308c97e419f8740b8a8fa9066fceb668a54dd79098c4de -->
