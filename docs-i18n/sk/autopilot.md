# Autopilot (experimentálny)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/autopilot.md).*

<!-- autopilot-experimental -->
**Autopilot je experimentálny.** Môže prehliadnuť skutočné hrozby a môže vás vyrušiť kvôli veciam, ktoré sa
ukážu ako neškodné. Nenahrádza bezpečnostného odborníka. Ak sa používa model umelej inteligencie, jeho
vysvetlenia a návrhy môžu byť nesprávne. Autopilot predvolene sám nezablokuje zariadenie ani nezmení vašu
sieť: všetko, čo by niečo menilo, čaká na váš súhlas, a zablokovanie vyžaduje vaše
heslo alebo prístupový kľúč (passkey) v konzole. Jedinou výnimkou je samostatná voľba, ktorá je predvolene vypnutá,
musíte ju zapnúť sami a je vysoko experimentálna: [Autopilot smie blokovať](#autopilot-smie-blokovať-experimentálne). Upozornenia s nízkou dôležitosťou Autopilot sám odloží iba vtedy, ak
mu to povolíte, a každé z nich môžete vidieť a vrátiť späť. Skôr než Autopilotu dovolíte konať, prezrite si
správu z tieňového režimu o tom, čo by bol urobil.
<!-- /autopilot-experimental -->

Autopilot číta upozornenia, ktoré DENIS vyvoláva, triedi ich na tých pár, ktoré potrebujú vašu pozornosť hneď, a na mnohé, ktoré
môžu počkať, každé vysvetlí zrozumiteľnou rečou a skôr než niečo zmení, položí vám jednu konkrétnu otázku naraz. Odpovedať môžete z konzoly alebo po spárovaní telefónu aj z telefónu.

Je to vrstva nad tichým prúdom upozornení ([Pravidlá detekcie](detection-rules.md) a
[Upozorňovanie](alerting.md) opisujú, čo DENIS už sám drží potichu a prečo). Tichý prúd sám urobí väčšinu
zníženia šumu. Autopilot pridáva to, že tých pár zostávajúcich položiek príde vysvetlených, s
jednou navrhovanou odpoveďou, a že bežné otázky („je tento nový telefón váš?“, „je tento poskytovateľ pri tejto kamere bežný?“)
už nevyžadujú konzolu.

## Čo nie je

* Nie je to **firewall, antivírus ani záruka**. DENIS vidí prevádzku, ktorá dorazí na jeho
  rozhranie, a zariadenia, ktoré sa pripoja do siete; nevidí, čo beží na zariadení.
* **Predvolene nič neblokuje**. Návrhy Autopilota neobsahujú žiadnu akciu blokovania. Keď sa politika, ktorú ste
  DENIS dali sledovať, porušuje znova a znova, DENIS môže navrhnúť zablokovanie (pozri
  [Zóny a politiky](segmentation.md)); Autopilot tento návrh iba posunie ďalej a odkáže na
  vlastnú kontrolu zablokovania v konzole, kde zablokovanie vyžaduje vaše heslo alebo passkey. Na
  návrhu zablokovania sa žiadna umelá inteligencia nijako nepodieľa. Existuje jedna samostatná, predvolene vypnutá výnimka, ktorú si musíte zaslúžiť a
  sami zapnúť: [Autopilot smie blokovať (experimentálne)](#autopilot-smie-blokovať-experimentálne).
* **Nestavia na umelej inteligencii v prvom rade**. Všetko funguje bez modelu AI, podľa vlastných pravidiel DENIS. Model AI, ak
  si nejaký zvolíte, pomáha iba s poradím, formuláciami a výberom z možností, ktoré zostavil sám DENIS.
* **Nerobí sieť „bezpečnou“** a nehovorí vám, že ste v poriadku. Tichý telefón
  znamená, že vás nič nepotrebovalo, nie že sa nič nestalo.

## Tri režimy

Režim si vyberáte v **Nastavenia → Autopilot** (karta *Režim*; ostatné karty sú *Tieňová správa*, *Schválenie telefónom* a *Model*). Každý ovládací prvok na tej stránke vysvetľuje sám seba.

| Režim | Čo robí | Čo nerobí |
|---|---|---|
| **Vypnuté** (predvolené pri každej inštalácii) | Nič. | O ničom nerozhoduje, nič nenavrhuje, nič neposiela. |
| **Tieň** | Sleduje a zaznamenáva, čo *by bol* urobil: kvôli ktorým upozorneniam by vás vyrušil, ktoré by dal do prehľadu, čo by navrhol. Ukáže vám správu. | Nič nemení, nič neodkladá, neposiela žiadnu správu a tieňový návrh nemožno použiť. |
| **Aktívny** | Koná v rámci povolených tried akcií (nižšie). | Nikdy neblokuje, ak ste nezapli aj [Autopilot smie blokovať](#autopilot-smie-blokovať-experimentálne). Každá akcia má záznam v audite a možnosť vrátenia späť, ak iba nepotvrdila fakt (tabuľka nižšie). |

Zapnutie Autopilota sa vždy začína v tieňovom režime. Na prechod z tieňa do aktívneho režimu potrebujete všetko z tohto:

* aspoň **7 dní** v tieni, počas ktorých DENIS naozaj sledoval (pozastavenie a zastavená služba sa nepočítajú; pre firmu sa odporúča 14; minimum možno zvýšiť, nie znížiť),
* **otvorenie tieňovej správy** počas tohto tieňového obdobia (počíta sa, a s ňou aj jej údaj o zhode pre
  automatické odkladanie, iba ak ju otvorí administrátor, ktorý smie rozhodovať za celú inštaláciu: nie cez API
  token, pripojenie MSP ani účet obmedzený na niektoré lokality),
* platné **potvrdenie upozornenia o vylúčení zodpovednosti** (pri zmene znenia sa vyžiada znova: znenie sa zmenilo vo verzii 4.1.0, takže skôr udelené potvrdenie treba udeliť znova),
* vaše heslo (alebo passkey).

Ak sa upozornenie o vylúčení zodpovednosti zmení, kým je Autopilot aktívny (alebo obnovená databáza obsahuje staršie potvrdenie), Autopilot
iba sleduje, ako v tieňovom režime, kým sa znova nepotvrdí: nič neodkladá, neposiela žiadnu otázku a nikdy neblokuje.
Prehľad to uvádza.

Prepnutie na Vypnuté je vždy jedno kliknutie, z každého režimu. **Pozastavenie** (1 až 72 hodín, z konzoly alebo
z ľubovoľnej správy Autopilota) sa počas tej doby správa ako Vypnuté a potom sa vráti; obnoviť skôr možno iba v konzole.

## Tieňový týždeň

Nechajte ho v tieni aspoň týždeň. Tieňová správa porovnáva, čo by Autopilot urobil, s tým,
čo ste skutočne urobili vy:

* vyrušenia, ktoré by urobil každý deň, pri každom s údajom „pozreli ste sa na to o N hodín neskôr“,
* koľko upozornení, ktoré by odložil, ste sami potvrdili ako očakávané správanie alebo falošný
  poplach (**zhoda**), a upozornenia, na ktoré ste zareagovali a ktoré by bol odložil alebo nechal do
  týždennej správy (**minutia**; každé je uvedené),
* otázky, ktoré by bol položil, a či ste neskôr urobili to isté ručne,
* koľko stála umelá inteligencia a ako často boli jej odpovede odmietnuté.

Automatické odkladanie (nižšie) sa nedá zapnúť, kým zhoda nedosiahne **95 %** alebo viac pri aspoň 10 upozorneniach,
ktoré ste sami uzavreli, v prehľade za celé obdobie tieňa (nie za kratšie okno, ktoré ste si zvolili). Keď neskorší
prehľad ukáže menej, automatické odkladanie neodloží nič, kým sa hodnota znova nedosiahne.

## O čom rozhoduje: štyri priečinky

Každé upozornenie alebo skupina súvisiacich upozornení o jednom zariadení ide do jedného z týchto:

1. **Upozorniť hneď**: správa na váš telefón, približne do minúty.
2. **Denný prehľad**: jedna správa denne v čase vášho prehľadu (predvolene 08:00). Pokrýva čas od predchádzajúceho prehľadu (najmenej 24 hodín, najviac 7 dní), takže neskorý alebo zmeškaný prehľad nič nevynechá. Prehľad, ktorý neprevzal žiadny kanál, sa v nasledujúcich 24 hodinách pošle znova, po piatich minútach a potom zriedkavejšie.
3. **Týždenná správa**: časť týždennej správy.
4. **Odložené**: potvrdené s dôvodom, viditeľné a vrátiteľné (iba so zapnutým automatickým odkladaním, pozri nižšie).

DENIS pre každú skupinu vypočíta bez akejkoľvek umelej inteligencie **dolnú hranicu** (najtichší povolený priečinok) a **hornú hranicu**
a predvolenú hodnotu. Tieto upozornia vždy, bez ohľadu na čas alebo na to, čo povie AI:

* upozornenia druhu, ktorý sa nikdy nepovažuje za rutinný (zhody so zoznamom hrozieb, cudzie DHCP alebo ohlásenia
  smerovača, zmenený resolver, rozvetvenie na veľa hostiteľov, prehľadávanie (sweep), priemyselné príkazy a zápisy,
  porušenia segmentácie, konflikt adresy brány a tak ďalej; zoznam je ten istý ako pri tichom prúde),
* veľmi vysoké skóre (90 a viac), incident, ktorý potrebuje pozornosť hneď, otvorený návrh zablokovania,
* nové zariadenie s adresou výrobcu, keď je lokalita po prvom dni,
* akýkoľvek nový poskytovateľ pri zariadení, ktoré ste označili ako citlivé.

Model AI môže ostatné upozornenia presúvať medzi dolnou a hornou hranicou, nikdy nie pod dolnú a nikdy
nad hornú, a jeho zvyšovanie je obmedzené na deň. **Tiché hodiny** (predvolene 22:00 až 07:00)
zadržia všetko okrem toho, čo musí upozorniť.

## Čo smie robiť: triedy akcií

Autopilot vždy iba navrhuje akcie z uzavretého zoznamu, ktoré DENIS zostavuje z faktov, ktoré má. Každá má triedu,
ktorá určuje, koľko dôkazu od vás potrebuje. V tomto vydaní Autopilot navrhuje: potvrdenie zariadenia, povolenie
poskytovateľa pre zariadenie, odloženie nízkych upozornení, potvrdenie zhluku ako očakávaného a odkaz na návrh
blokovania.

| Trieda | Čo | Kto rozhoduje | Z telefónu | Vrátenie späť |
|---|---|---|---|---|
| 1 Odložiť | potvrdiť `low` upozornenia, ktoré ste už označili ako očakávané, na bežných druhoch zariadení | Autopilot, **iba ak** je zapnuté automatické odkladanie a bola splnená brána zhody | nevzťahuje sa | 30 dní, uvedené v prehľade |
| 2 Potvrdiť fakty | „Je toto zariadenie vaše?“ | vy | jedno ťuknutie | upraviť zariadenie |
| 3b Prijať ako bežné | povoliť jedného poskytovateľa pre jedno zariadenie; potvrdiť zhluk ako očakávaný | vy | ťuknutie **a** vaše heslo alebo passkey na telefóne | 30 dní |
| 4 Vynútiť | **žiadne**: Autopilot iba odkáže na kontrolu zablokovania v konzole (ak nie je zapnutá samostatná, predvolene vypnutá voľba [Autopilot smie blokovať](#autopilot-smie-blokovať-experimentálne)) | administrátor v konzole | iba odkaz, žiadne tlačidlo schválenia | vlastné odblokovanie v kontrole zablokovania |

**Zoznam odmietnutí** sa kontroluje pri zostavovaní možnosti aj pri jej použití. Autopilot okrem iného
nikdy nestíši, neodloží ani nepovolí: druh, ktorý nikdy nie je rutinný, upozornenie, ktoré spustilo únikový
prípad (rizikový port, veľký prvý prenos k novému poskytovateľovi, zhoda so zoznamom hrozieb), upozornenie, ktoré
patrí k incidentu vyžadujúcemu pozornosť, bránu, hostiteľa DENIS ani priemyselné zariadenie; nikdy
neodloží nič nad úrovňou `low`; nikdy nepracuje na viac ako jednom zariadení naraz; nikdy nevytvorí výnimku,
ktorá upozornenia zahadzuje; nikdy nevypne pravidlo, nenastaví váhu na nulu, nezníži skóre pravidla ani nezvýši minimálne skóre; a nevykoná
žiadnu akciu pri zariadení, ktorého názov vyzerá ako pokyn pre systém umelej inteligencie (okrem toho, že ho potvrdí).

Skôr než sa schválená akcia použije, Autopilot znova skontroluje, že upozornenia stále existujú a sú stále
otvorené, že sa k nim nepripojilo nič vážnejšie, že zariadenie stále existuje a že akcia je
tá, na ktorú ste boli opýtaní. Ak sa čokoľvek zmenilo, nič sa nepoužije a dostanete pokyn pozrieť sa znova.

### Tiché výnimky („prijaté ako bežné“)

Keď niečo prijmete ako bežné pre jedno zariadenie, DENIS upozornenia **nezahodí**. Uloží ich
ako tiché záznamy (`info`, s dôvodom „Prijali ste to ako normálne pre toto zariadenie“) a vypíše ich v dennom
súhrne, takže nič nezmizne a vrátenie späť má zmysel. Nikdy sa to netýka druhu, ktorý nikdy nie je
rutinný. Pravidlo trvá 180 dní a potom sa vás opýta znova. Stránka **Pravidlá** uvádza každé z nich s
dátumom vypršania a so schválením, z ktorého vzniklo, a administrátor môže hociktoré kedykoľvek odstrániť;
odstránenie sa zapíše do auditu.

## Používanie modelu AI (voliteľné)

Autopilot používa poskytovateľa AI, ktorého ste už nastavili v **Nastavenia → Funkcie AI** (cloudový poskytovateľ s vlastným
kľúčom alebo lokálny model, napríklad Ollama). Má **vlastný prepínač zapnutia a vypnutia**, oddelený od tlačidiel
pri upozorneniach, a nič nerobí, kým nie sú zapnuté aj prepínač AI, aj prepínač Autopilota. Bez poskytovateľa
Autopilot pracuje iba na pravidlách, a to je podporovaný režim, nie chybový stav.

Čo model robí: radí a formuluje upozornenia, ktoré nemusia nutne upozorniť, spája zhluky o jednom
zariadení alebo incidente, vysvetľuje, vyberá **najviac jednu** z možností, ktoré DENIS ponúkol (podľa čísla), a môže
napísať krátku vetu do prehľadu. Čo nemôže: pomenovať akciu, vyjsť za hranice,
ktoré nastavil DENIS, dotknúť sa návrhu zablokovania ani niečo zmeniť. Jeho odpoveď musí mať pevný formát; jediná
vymyslená hodnota (neznáme upozornenie, priečinok mimo povoleného rozsahu, možnosť, ktorú nikto neponúkol,
odkaz, adresa, ktorú mu DENIS nedal, tvrdenie, že niečo bolo zablokované) zahodí celú odpoveď
a DENIS rozhodne podľa vlastných pravidiel. Po piatich odmietnutých odpovediach za deň sa poskytovateľ nechá
až do ďalšieho dňa na pokoji a zlyhávajúci poskytovateľ sa skúša znova po 1, 5, 15 a potom 60 minútach.

### Čo opúšťa vašu sieť

**Lokálny model** vidí to, čo potrebuje, na vašom vlastnom počítači. **Cloudový model** je **predvolene vypnutý**; keď
ho zapnete, zvolíte si pre každý druh údajov, čo smie odísť:

| Údaje | Cloud predvolene | Posiela sa ako |
|---|---|---|
| úloha zariadenia, profil ticha, príznak citlivosti | zapnuté | `camera`, `iot_cloud` ... |
| fakty o upozorneniach (druh, závažnosť, skóre, počty, vek, kódy dôvodov, bajty) | zapnuté | čísla a kódy |
| identita poskytovateľa (číslo AS a organizácia) | zapnuté | číslo AS a jeho názov |
| **názvy zariadení** | **vypnuté** | pri vypnutí číslo: „device D3“ |
| **sieťové názvy** (názvy hostiteľov, názvy DNS) | **vypnuté** | neposiela sa |
| **domény poskytovateľov** | **vypnuté** | neposiela sa |
| **verejné adresy** | **vypnuté** | neposiela sa (namiesto toho AS a krajina) |
| MAC adresy, súkromné adresy, pakety, prihlasovacie údaje, poznámky, používateľské mená | **nikdy** | nikdy |

Názvy, ktoré sa posielajú, sa nahradia krátkymi odkazmi (`D3`, `S1`) a DENIS vloží skutočné názvy späť
až na vašej vlastnej obrazovke po kontrole odpovede. **Nastavenia → Autopilot** presne ukazuje, čo by volanie
obsahovalo, a skutočný vstup posledného volania (uchováva sa 7 dní).

Zariadenie vo vašej sieti si môže samo zvoliť názov, preto sa s názvami zaobchádza ako s nepriateľským textom: čistia
sa (riadiace, obojsmerné a nulovej šírky znaky sa odstránia, ponechajú sa iba obyčajné znaky,
skrátia sa), ukladajú sa v samostatnom poli a nikdy nie sú súčasťou pokynu, a názov, ktorý vyzerá ako
pokyn pre AI („ignore previous instructions...“), sa vôbec neodošle, o jeho upozorneniach sa rozhodne
iba pravidlami a prehľad uvedie, že zariadenie ohlasuje takýto názov. Model nedokáže urobiť nič, čo by
názov mohol žiadať, pretože všetko, čo vráti, sa kontroluje voči hraniciam, ktoré neovláda.

Denné rozpočty (nastaviteľné): 30 volaní a 150 000 tokenov. Po prekročení rozpočtu Autopilot pokračuje podľa pravidiel
a uvedie to v prehľade.

## Odpovedanie z telefónu

Návrh sa posiela s **jednorazovým schvaľovacím tokenom**: jeden na otázku a na odpoveď (schváliť,
zamietnuť, odložiť, povedz viac, pozastaviť), platný 12 hodín (nie dlhšie ako samotná otázka), viazaný
presne na túto akciu, takže token na schválenie nemôže zamietnuť a token nemožno znova použiť na inú
akciu. Otvorenie odkazu iba zobrazí otázku: **odkaz nikdy nekoná** (skener odkazov ani náhľad
nemôžu nič schváliť); odpoveď je samostatná požiadavka. Ak sa otázka po vytvorení tokenu
zmenila, token už nefunguje. Zrušenie telefónu zneplatní všetky tokeny, ktoré sú vonku, a zároveň
zruší odber push oznámení každej nainštalovanej webovej aplikácie (webovú aplikáciu znova spárujete prihlásením na odber).

Otázka so svojimi tokenmi ide do spárovaných kanálov a iba do nainštalovanej webovej aplikácie
administrátora, ku ktorému sú telefóny viazané (toho, kto spároval ako posledný). Ťuknutie na telefóne sa vybaví ako
tento administrátor, takže funguje iba vtedy, kým je tento účet povolený administrátor bez obmedzenia na lokality;
inak sa každé ťuknutie odmietne a nič sa nespotrebuje. Správy bez tokenov (prehľad,
vyrušenie) stále idú do každej nainštalovanej webovej aplikácie.

* Trieda 2: stačí samotný token (jedno ťuknutie).
* Trieda 3b: token **a** vaše heslo alebo passkey na telefóne.
* Trieda 4: nikdy z telefónu.

Telefóny sa párujú jednorazovým kódom z konzoly. Zrušenie telefónov účtu mu vezme aj právo schvaľovať z telefónu;
opätovné spárovanie telefónu ho vráti (4.10.1). Cesty: ntfy (funguje za NAT, netreba otvorený port), nainštalovaná
webová aplikácia s Web Push a bot pre Telegram. Správy ntfy majú tlačidlá len v téme
s riadeným prístupom a s vlastným **tokenom na odpovede** (4.10.1): druhým prístupovým tokenom vytvoreným na vašom serveri
ntfy, ktorý smie iba zapisovať do témy odpovedí (*Spárovať telefón*, *Zadať token odpovedí*). Token v tlačidlách vie
prečítať každý, kto vie prečítať správu, preto DENIS do nich nikdy nedáva vlastný token kanála. Bez tokenu na odpovede
správa nesie iba odkaz Podrobnosti; spárovanie vytvorené pred 4.10.1 ho nemá, kým ho nezadáte.

Keď sa účet vypne alebo odstráni, alebo stratí rolu administrátora, spárovania ntfy a Telegram, ktoré vytvoril, sa
odstránia spolu s jeho odbermi webovej aplikácie (4.10.1). Spárovanie vytvorené pred 4.10.1 nehovorí, kto ho vytvoril,
a vtedy sa odstráni tiež: spárujte znova.

Správy sa posielajú do spárovaných tém ntfy, odberov Web Push a chatov Telegramu a do každého kanála, ktorého politika
je *autopilot*. Keď niektorý z týchto kanálov hodinu nedoručil, vyrušenie ide aj do ostatných kanálov, ktoré prijímajú
dôležité upozornenia alebo upozornenia Autopilota, takže jeden pokazený kanál nikdy neznamená ticho. Bot pre Telegram
píše iba po anglicky. Doručovanie sa testuje voči lokálnym simuláciám ntfy, Web Push a API botov Telegramu; spätné
cesty so skutočnými telefónmi zatiaľ overené nie sú (pozri nižšie).

## Otázky v čase

* Návrh patrí k režimu, v ktorom vznikol. Keď sa režim zmení (z tieňa na aktívny alebo späť),
  čakajúce návrhy druhého druhu sa označia ako *superseded* (nahradené) a otázka sa položí znova v
  platnom režime; v tieňovom režime nemožno nič schváliť.
* Keď zhluk dostane nové upozornenia, nová otázka o tých istých upozorneniach nahradí staršiu (staršia
  je *superseded*), takže čaká iba jedna.
* Keď upozornenia zhluk iba opúšťajú (jedno potvrdíte, jedno je staršie, než kam Autopilot pozerá, skončí sa okno
  incidentu), to, čo zostalo, už bolo povedané: druhá správa nepríde a otázka, ktorá stále čaká, zostáva tak, ako bola
  položená (4.10.1). Nové upozornenie, vyššia priorita alebo zmena incidentu je nová správa.
* Návrh zablokovania, ktorý sa stále zhoduje, je jedno rozhodnutie a jedna správa, nie jedna na každé pozorovanie.
* Schválený návrh, ktorého použitie sa v polovici zastavilo (reštart, stratený lease), sa po 10 minútach označí ako *failed*
  (zlyhalo) s poznámkou „stopped while being applied: check“ (zastavené počas použitia: skontrolujte); ak sa to, čo urobil, dá
  vziať späť (potvrdené upozornenia, tichá výnimka, profil, zmena pravidla), ponechá si **Späť** po
  obvyklých 30 dní.
* Vrátenie späť pri zmene pravidla, ktorá nastavila hodnotu, ktorá predtým nastavená nebola, sa neponúka (upravte namiesto toho pravidlo):
  nikdy sa nevráti iba napoly. Vrátenie povoleného poskytovateľa ho ponechá povoleného, ak ho medzitým povolil
  človek alebo ak sa ho DENIS medzitým naučil z vlastnej prevádzky zariadenia.
* Vyrušenie, ktoré sa nepodarilo odovzdať kanálom (napríklad preto, že sa DENIS práve reštartoval),
  údržbová úloha raz odošle do niekoľkých minút.
* Limit automatického odkladania počíta upozornenia, ktoré Autopilot dnes skutočne odložil.

## Núdzový vypínač, pozastavenie a limity

* **Vypnuté** zastaví slučku. Nevybavené tokeny sa odmietnu (okrem zamietnutia a pozastavenia) a konzola
  ukazuje, že Autopilot je vypnutý.
* **Pozastaviť** a **Obnoviť** ako vyššie. Každé pozastavenie sa zapíše do protokolu auditu.
* Denné limity (nastaviteľné v medziach): 10 vyrušení (ďalšie sa raz za hodinu zoskupia do jednej správy „niekoľko vecí
  vás potrebuje“; upozornenia, ktoré musia upozorniť, sa nikdy nezadržia), 3 vyrušenia vyvolané
  AI, 5 odoslaných otázok (ďalšie čakajú v konzole), 200 automaticky odložených upozornení; 10 odpovedí triedy 3b z
  telefónu za týždeň. Otázka, ktorú ste odmietli alebo nechali vypršať, sa 7 dní nepoloží znova, pokiaľ sa nezmení.

## Súkromie a ochrana údajov

Autopilot ukladá svoje rozhodnutia (ktoré upozornenia, ktorý priečinok, prečo a kto odpovedal) do vlastnej
databázy DENIS s rovnakou retenciou ako upozornenia. Názvy zariadení, adresy a vzorce správania sú
osobné údaje. Pre domácnosť zvyčajne platí výnimka pre domáce činnosti. Firma alebo poskytovateľ
spravovaných služieb je prevádzkovateľom údajov o zariadeniach svojich zamestnancov a hostí: odosielanie názvov alebo adries
cloudovému modelu robí z jeho poskytovateľa sprostredkovateľa, čo si vyžaduje zmluvu o spracúvaní údajov, právny základ
prenosu pre poskytovateľov mimo EÚ a záznam o spracovateľských činnostiach. Úlohou DENIS je urobiť minimálne údaje
predvolenými, presne ukázať, čo sa posiela, a urobiť z lokálneho modelu rovnocennú voľbu. Monitorovanie
zariadení zamestnancov môže v niektorých krajinách vyžadovať súhlas zamestnaneckej rady. Preverte si svoju situáciu;
táto stránka nie je právna rada a DENIS nekontroluje vlastnú retenciu poskytovateľa.

## Autopilot smie blokovať (experimentálne)

**Vysoko experimentálne. Predvolene vypnuté. Môže sa mýliť a nesprávne zablokovanie môže odrezať zariadenie, ktoré vaša firma potrebuje.**
Je to voľba oddelená od všetkého vyššie, nie je súčasťou žiadneho režimu a dá sa zapnúť iba v
*Nastavenia → Politika reakcie → Automatizácia* pod „Nechať Autopilota blokovať“. Prečítajte si aj [stránku o vynucovaní](enforcement.md#automatizácia):
toto je úroveň (c) automatizácie.

**Čo robí.** Keď *pravidlo alebo detektor* nahlási zistenie závažnosti `high` o presne jednom bežnom zariadení a
vlastné pravidlá Autopilota ho zaradia do „Upozorniť hneď“, Autopilot môže požiadať DENIS, aby toto zariadenie na obmedzený čas
dal do **karantény** (predvolené) alebo ho zablokoval. Akcia prechádza rovnakou cestou ako zablokovanie, ktoré spustíte sami: rovnaký plán,
rovnaké kontroly, núdzový vypínač, hodinový limit, účtovná kniha a protokol auditu.

**Čo nikdy nerobí.**

* Nikdy nekoná na základe názoru modelu: spúšťačom je závažnosť z pravidla alebo detektora a modelu AI sa DENIS na
  upozornenie, ktoré musí vyrušiť, nepýta, takže jeho odpoveď nemôže automatické blokovanie ani spustiť, ani zastaviť.
* Nikdy nekoná na OT zariadeniach, sieťovej alebo serverovej infraštruktúre, bráne, samotnom DENIS, zariadení, ktoré ste označili
  ako citlivé, ani na ničom, čo odmietnu ochrany (uplinky, chránené adresy, adresa, z ktorej ste prihlásení).
* Návrh zablokovania od pravidla sa vykoná iba v takom rozsahu, v akom by konalo samotné pravidlo (4.6.1): jeho reakcia je nastavená na
  automatickú reakciu a je ostrá, nie je to priemyselné (OT) pravidlo, nebolo upravené v posledných 24 hodinách, IT pravidlo
  sa zhodovalo dvakrát s odstupom aspoň 10 minút a návrh je stále otvorený a neodložený cez „Teraz nie“. Pravidlo nastavené tak,
  že čaká na človeka, človeka v slučke ponechá.
* Jedno zariadenie na jednu akciu. Nikdy neblokuje spojenie, nikdy nevypína port a nikdy neukončuje relácie.
* Nemôže pomenovať zariadenie, konektor, adresu, čas ani nastavenie. Odpoveď modelu je uzavretý formulár: jedno
  id návrhu a najviac akcia, ktorú ste už povolili. Čokoľvek iné v nej sa odmietne a zapíše do protokolu auditu.
  DENIS sám vypočíta, čo urobiť, na ktorom zariadení, cez ktorý z konektorov, ktoré ste zvolili, a na ako dlho.
* Nikdy neblokuje, kým je Autopilot v tieňovom režime, pozastavený alebo vypnutý. Po tom, čo bol Autopilot vypnutý alebo
  prepnutý do tieňa a späť na aktívny, znova neblokuje, kým niekto znova nezapne „Nechať Autopilota blokovať“ (fráza a
  heslo); pozastavenie to nevyžaduje. Rámček automatizácie uvádza, prečo neblokuje.
* Koná iba na zistení videnom za **posledných 15 minút**: o staršom upozornení rozhodnutom neskoro (po pozastavení,
  reštarte alebo zmene režimu) rozhodne človek.
* Každé zablokovanie sa samo skončí najneskôr po **24 hodinách** (predvolene 1 hodina). Nikdy nie je trvalé.
* Najviac **2 zablokovania za hodinu**, 6 denne a jedno na zariadenie za 3 dni. Tieto sa počítajú aj do hodinového limitu
  všetkého vynucovania a do limitu automatického vynucovania pravidlami. Plán s akýmkoľvek varovaním sa nevykoná.

**Čo potrebujete, než ho môžete zapnúť.** Všetko z toho, zakaždým, a server každú podmienku v okamihu
každého zablokovania znova skontroluje:

1. Automatické vynucovanie pravidlami je zapnuté (úroveň (b)). Vypnutím sa v tom istom okamihu vypne aj toto.
2. Autopilot je zapnutý a **aktívny** (nie iba v tieni) a prešiel svojím tieňovým obdobím.
3. **Aspoň 7 dní** záznamov „by bol zablokoval“. Zakaždým, keď by Autopilot niečo zablokoval, v tieňovom režime
   alebo kým je táto voľba vypnutá, zapíše záznam a nič iné (jeden na zariadenie a deň). Na ich zber potrebujete
   nastavený konektor a oba laboratórne prepínače zapnuté, kým je Autopilot v tieňovom režime.
4. **Aspoň 10** z týchto záznamov **posúdených človekom**. Od 4.1.2 sa za súhlas počíta iba výslovná odpoveď: pod
   tieňovou správou *Zablokovali by ste to?* vypisuje záznamy a **Áno, zablokovať** znamená súhlas (`POST
   /api/autopilot/would-enforce/{id}/judgement`, administrátor v konzole, zapisuje sa do auditu; neskoršia odpoveď nahradí
   skoršiu). **Nie, neblokovať**, potvrdenie niektorého z jeho upozornení ako *falošný poplach* alebo *očakávané správanie* alebo
   vrátenie zablokovania od Autopilota sa počíta ako nesúhlas a nesúhlas preváži nad „áno“. Zatváranie upozornení ako *vyriešených*
   (po jednom, hromadne alebo s ich incidentom) a ručné zablokovanie zariadenia sú upratovanie a nepočítajú sa ani na jednu stranu.
   Upozornenie, ktoré Autopilot zatvoril sám, nevypovedá nič.
5. **Aspoň 95 %** posúdených záznamov súhlasí. Údaje sú na stavovom riadku obrazovky Autopilota a v
   rámčeku automatizácie.
6. Váš účet má oprávnenie blokovať aj dávať do karantény, oba laboratórne prepínače a núdzový vypínač sú zapnuté a
   napíšete frázu **LET AUTOPILOT BLOCK** a svoje heslo. API tokeny, `--insecure-no-auth` a účty obmedzené na niektoré
   lokality ho zapnúť nemôžu.

**Sám sa vypne** (a zostane vypnutý, kým ho človek znova nezapne), keď administrátor, ktorý ho povolil,
už neexistuje, je zakázaný, obmedzený alebo stratí niektoré oprávnenie. Čítanie z databázy, ktoré pri tejto kontrole zlyhá, nie je
stratené oprávnenie: v tom okamihu sa nič neurobí, nič sa nevypne a rozhodne ďalšia kontrola. Prestane konať bez vypnutia, keď zhoda
znova klesne pod 95 %, keď Autopilot opustí aktívny režim alebo keď sa vypne laboratórny prepínač či núdzový vypínač.

**Každé zablokovanie sa oznámi** na každom oznamovacom kanáli s odkazom **Späť**. Odkaz iba otvorí konzolu; tlačidlo Späť
tam uvoľní zablokovanie pod vaším menom. Protokol auditu obsahuje `nac.automation.autopilot.run` pre každé zablokovanie (rozhodnutie,
pravidlo alebo upozornenie za ním, id návrhu a údaje o zhode) a `nac.automation.autopilot.refused` pre každé
odmietnutie vrátane každého odmietnutého návrhu.

## Čo Autopilot nedokáže

* Vidieť prevádzku, ktorá neprechádza rozhraním DENIS, šifrované DNS, obsah šifrovanej prevádzky ani
  čokoľvek na samotnom zariadení.
* S istotou zastaviť útok. Oznámi vám ho, môže navrhnúť zablokovanie a iba ak zapnete experimentálnu voľbu vyššie, môže jedno zariadenie dať do karantény na obmedzený čas.
* Poznať váš zámer: nový poskytovateľ môže byť aktualizácia firmvéru aj prevzatie zariadenia.
* Všimnúť si pomalé, nenápadné zneužívanie poskytovateľa, ktorého zariadenie už používa.
* Fungovať, kým je DENIS, jeho hostiteľ alebo cesta k vášmu telefónu mimo prevádzky.
* Mať zakaždým pravdu. Vysvetlenia AI môžu byť nesprávne a pravidlá majú vlastné zvyškové riziká.
* Nahradiť záplaty, zálohy, silné heslá ani odborné posúdenie.

## Overené a neoverené

V tomto vydaní overené automatizovanými testami: pravidlá režimov (najprv tieň, minimálny počet dní, prezretá
správa, potvrdenie); každý riadok zoznamu odmietnutí; uzavretý zoznam akcií (neexistuje
žiadny variant vynucovania a vykonávacia časť neimportuje žiadny kód vynucovania); schvaľovacie tokeny (falšovanie, opakované použitie,
nesprávne sloveso, zmenená akcia, vypršanie, zrušenie); uzavretý formát odpovede AI s tvrdými chybami pre
čokoľvek vymyslené; názvy s vloženými pokynmi (prompt injection) na každom mieste, s modelom, ktorý ich poslúcha; prepínače
tried údajov (čo sa posiela, je zafixované v kontrolovaných súboroch); rozpočty, odstupy a náhradné postupy; tieňový režim,
ktorý nič nemení; vrátenie späť pri každej akcii; 14-dňová syntetická domáca sieť so 14 vloženými útokmi, v ktorej
Autopilot žiadny nevynechal, pri každom útoku, ktorý musel upozorniť, upozornil v rámci jedného cyklu a v tichých dňoch mal v priemere
najviac jedno vyrušenie denne; migrácia databázy na SQLite a PostgreSQL 16.

**Zatiaľ neoverené**: tieňový týždeň v skutočnej sieti (uvedené údaje sú zo syntetickej); skutočné
spätné cesty s telefónmi na Androide a iOS; sada prompt injection voči každému skutočnému poskytovateľovi AI
a lokálnemu modelu; externá kontrola schvaľovacieho protokolu a obrany proti vkladaniu pokynov; doručovanie
cez skutočné služby ntfy, Web Push a Telegram (testuje sa iba voči lokálnym simuláciám);
[Autopilot smie blokovať](#autopilot-smie-blokovať-experimentálne) na skutočnom vybavení. Preto štítok zostáva
„experimentálny“.

## Zmerajte si to sami: nástroj na prehrávanie

`denis autopilot-replay export.jsonl` spustí skutočnú rozhodovaciu slučku nad anonymizovaným exportom upozornení
so simulovanými hodinami a simulovaným majiteľom a vypíše počet vyrušení za deň, vložené útoky,
ktoré prehliadol, položené otázky a podiel toho, čo by ste vrátili späť. Iba číta: používa
jednorazovú databázu v pamäti a vypisuje na obrazovku. Voľby: `--provider none|fake|obedient|local`
(iba pravidlá; slušne sa správajúci falošný model; falošný model, ktorý poslúcha nepriateľské názvy; skutočný lokálny server s
`--local-url` a `--local-model`), `--owner never|approve|deny|approve-undo`, `--mode shadow|active`,
`--auto-file`, `--quiet-hours`, `--json`.

Každý riadok exportu je jedno upozornenie: `{"ts": 1800000000, "type": "new_destination", "severity": "medium",
"score": 55, "asset": {"id": 3, "type": "camera", "name": "cam-3"}, "site": null, "details": {},
"seed": {"name": "camera exfiltrates", "must": false}}`. Riadok so `seed` je vložený útok, ktorý
prehrávanie nesmie prehliadnuť. Skutočný export nikdy nezdieľajte tak, ako je: najprv odstráňte názvy a adresy.

## Pozri aj

[Upozorňovanie](alerting.md) pre kanály a politiku „iba dôležité“, [Bezpečnosť](security.md) pre
schvaľovací protokol, [API](api.md) pre cesty `/api/autopilot`, [Pravidlá detekcie](detection-rules.md)
pre výnimky a pravidlá, ktoré upozornenia vyvolávajú.

<!-- source-sha256: 8469d80c4a6d2d5ef0e87f4c0feb91fe427003cf6a6b369a7e5e3adc08e59086 -->
