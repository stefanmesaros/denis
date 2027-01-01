# Upozorňovanie: ako dostať upozornenia k vášmu tímu

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/alerting.md).*

Upozornenia sa vždy zobrazujú v konzole. **Upozorňovanie** (*Nastavenia → Oznámenia*, správcovia) ich posiela aj von, takže konzolu nemusí nikto
sledovať. Pridajte toľko kanálov, koľko chcete; každý má vlastné minimálne skóre.

| Kanál | Čo potrebujete | Poznámky |
|---|---|---|
| **Slack** | URL *Incoming Webhook* | jedna správa na upozornenie so zariadením, dôvodom skóre a tým, čo robiť |
| **Microsoft Teams** | URL webhooku z **Workflows** („Send webhook alerts to a channel“ alebo tok spúšťaný udalosťou *When a Teams webhook request is received*) | posiela sa ako Adaptive Card. Microsoft staré Office 365 Connectors zrušil, preto použite Workflows |
| **Discord** | URL webhooku kanála | zmienky sú vypnuté, takže zariadenie pomenované `@everyone` nikoho nevyrozumie |
| **PagerDuty** | integračný kľúč *Events API v2* | na privolávanie. Predvolené minimálne skóre je 70; opakovania o tom istom zariadení sa zbalia do jedného incidentu; závažnosť sa mapuje na critical / error / warning / info |
| **Pushover** | token aplikácie (pushover.net/apps) a váš kľúč používateľa alebo skupiny | push notifikácie na telefóny. Upozornenia s *vysokou* závažnosťou idú s vysokou prioritou (obídu tiché hodiny), stredné s normálnou, nízke s nízkou; nič nežiada potvrdenie |
| **ntfy** | adresa vašej témy, napríklad `https://ntfy.sh/your-topic` (alebo téma na vlastnom serveri ntfy); prístupový token, ak je téma chránená | push notifikácie bez účtu. Priorita sa riadi závažnosťou (urgentná pri skóre 90 a viac). Na verejnom serveri je názov témy jediné tajomstvo: urobte ho dlhý a náhodný. Token sa nikdy neposiela cez obyčajné `http://` |
| **E-mail** | server SMTP (STARTTLS alebo TLS), adresy Od a Komu | textový e-mail s rovnakým obsahom |
| **Jira** | adresa vašej stránky Jira, e-mail účtu, API token a kľúč projektu | pre každé upozornenie založí jeden skutočný ticket cez Cloud REST API. DENIS ho potom nikdy neaktualizuje ani nezatvára; to sa deje v Jire ako pri každom tickete |
| **ServiceNow** | adresa vašej inštancie, používateľské meno a heslo | pre každú správu založí jeden skutočný incident cez Table API. Závažnosť sa mapuje na urgency/impact. DENIS incident, ktorý založil skôr, nevyhľadáva ani neaktualizuje: každá správa je nový incident a opakovania o tom istom zariadení alebo akcii nesú rovnaké `correlation_id` (ten istý kľúč ako v PagerDuty), takže ich obchodné pravidlo alebo filter na tomto poli v ServiceNow dokáže zoskupiť |
| **Generický webhook** | ľubovoľná URL, ktorá prijme JSON cez POST | Mattermost, Zapier, vlastný kód. Voliteľné podpisovacie tajomstvo |

Stlačením **Test** na kanáli pošlete testovaciu správu a hneď uvidíte, či funguje.

## Samostatne, alebo zoskupené do incidentov

Každý kanál má aj vlastnú voľbu **Doručovanie**:

* **Každé upozornenie samostatne** (predvolené): jedna správa na upozornenie, ako je opísané nižšie.
* **Zoskupovať súvisiace upozornenia do incidentov**: jedna správa vo chvíli, keď sa [incident](incidents.md) otvorí, vystupňuje alebo
  znova otvorí, a k tomu každé upozornenie, ktoré sa do žiadneho nezaradilo. Upozornenie, ktoré už pohltil incident nahlásený
  tomuto kanálu, nikdy neposiela druhú správu. Upozornenie, ktoré sa pripojí k incidentu, o ktorom kanál nikdy nepočul (incident
  sa otvoril pod minimálnym skóre kanála alebo sa jeho správu nepodarilo doručiť či bola zrušená), sa pošle samostatne,
  takže závažné upozornenie nikdy nepohltí mierny incident (4.5). PagerDuty pri vystupňovaní aktualizuje ten istý incident namiesto otvorenia nového,
  rovnaká myšlienka ako jeho vlastné zbaľovanie opakovaní nižšie; incident v ServiceNow založený pre vystupňovanie nesie rovnaké
  `correlation_id` ako prvý.

Úplné vypnutie incidentov (**Zoskupovať súvisiace upozornenia do incidentov** hore v *Nastavenia → Oznámenia*, predvolene
zapnuté) sa doručovania netýka: znamená to len, že kanál nastavený na „zoskupené“ nemá čo zoskupovať,
takže sa potichu správa ako „samostatne“, kým sa incidenty znova nezapnú.

## Čo sa posiela a kedy

* Len skutočné upozornenia (nie udalosti nízkej úrovne `info`) s aspoň **minimálnym skóre** kanála. O dvoch prevádzkových
  správach rozhoduje len nastavenie kanála *Ktoré upozornenia*, bez ohľadu na jeho minimálne skóre (4.5): denný prehľad
  (len na kanáli „iba dôležité“, keď menuje nového poskytovateľa infraštruktúrneho alebo priemyselného zariadenia) a
  upozornenia na licenciu (*licencia čoskoro vyprší*, *ochranná lehota*). Ich skóre (10 až 55) nič nehovoria o nebezpečenstve
  a predvolený kanál (minimum 50, PagerDuty 70) by ich inak nikdy nedostal. Webhook z príkazového riadka si ponecháva
  svoje `--webhook-min-score`.
* **Jedna správa na upozornenie**, pokiaľ na kanál nečaká viac než päť; potom sa odošlú ako **jeden súhrn**
  so zoznamom najzávažnejších. Nápor upozornení nikdy nezaplaví chat. (Toto je správanie pri samostatných upozorneniach; kanál nastavený
  na doručovanie zoskupených incidentov sa riadi pravidlom vyššie.)
* Kanál, ktorý nefunguje, o upozornenia neprichádza: skúša to znova s rastúcou prestávkou (najviac 15 minút) a po obnovení
  dobehne, aj po reštarte DENIS alebo po prevzatí iným uzlom. Upozornenia staršie než 24 hodín sa neposielajú neskoro:
  označia sa ako nedoručené, započítajú sa a sú vypísané v *Doručenia* (nižšie). **Doručenie je aspoň raz, nikdy
  presne raz.**
* Nový kanál začína *od teraz*; históriu neprehráva.
* **Demo údaje sa nikdy neposielajú.** Upozornenia z *Načítať demo údaje* (Nastavenia → Dáta) sú vymyslené: nedostane ich žiadny kanál, žiadny export do SIEM ani
  syslogu a žiadne prepojenie s MSP, ani na inštalácii, ktorá obsahuje len demo (4.9.0; overené
  testami v rámci procesu). Naďalej sa zobrazujú v konzole a v dennom prehľade, ako je opísané nižšie.
* **Zvýšené upozornenie dorazí aj na kanál, ktorý ho vynechal (4.9.0).** Keď DENIS zvýši závažnosť upozornenia, lebo po ňom prišla
  nová skutočnosť (pravidlo tunela, [pravidlá detekcie](detection-rules.md)), kanál, ktorého minimálne skóre alebo
  nastavenie *iba dôležité* upozornenie pri prvom skóre vynechalo, ho dostane raz pri vyššom ako obyčajnú
  správu o upozornení s riadkom „Raised from“ (napríklad `Raised from: MEDIUM 55`). Posiela sa len raz: správa má kľúč
  podľa upozornenia a kanála, takže opakovanie, reštart ani prevzatie iným uzlom ju nepošle znova. Kanál,
  ktorý upozornenie už poslal (alebo ho ešte má čakajúce), sa znova neinformuje: druhá správa o tom istom
  upozornení by ho len zopakovala. Ostatné filtre stále platia (režim údržby, dátum stíšenia zariadenia, vek 24 hodín,
  zoskupovanie do incidentov, demo údaje). Zvýšenie upozornenia, ktoré kanál ešte neprečítal, nič navyše nepotrebuje: kanál
  ho prečíta tak, ako je teraz. Kanál pridaný po zvýšení ho nedostane (overené testami v rámci procesu). V
  *Doručeniach* sa takáto správa uvádza ako *Alert #n, raised*.
* **Režim údržby** (*Nastavenia → Oznámenia*): stíši *všetky* kanály na 30 minút až 7 dní počas plánovaných prác. Kým
  je zapnutý, na každej obrazovke je pruh a upozornenia a oznámenia, ktoré medzitým vzniknú, sa **neposielajú** ani potom.
  Správy, ktoré už čakali, keď sa začal (upozornenie opakujúce sa proti nedostupnému prijímaču, týždenný
  súhrn), sa zadržia, nezahodia, a odídu po skončení údržby, pokiaľ dovtedy nie sú staršie než 24 hodín (4.5).
  Ak DENIS nedokáže nastavenie údržby prečítať alebo mu porozumieť (databáza neodpovedá alebo je uložená hodnota poškodená), neháda „vypnuté“: správy čakajú ako počas údržby, odošlú sa, keď sa nastavenie dá prečítať, a Stav po troch neúspešných pokusoch za sebou uvedie *Nastavenie údržby pre upozornenia*. Správy o vynucovaní a od MSP sa počas údržby posielajú ako predtým a takisto tok **incidentov** do SIEM: je to
  export, podobne ako tok udalostí do SIEM, ktorý režim údržby tiež nezastavuje.
* **Stíšenie jedného zariadenia**: vo formulári úprav zariadenia *Stíšiť upozornenia do* dátumu (do konca toho dňa vo
  vlastnom časovom pásme lokality, pre vlastnú sieť konzoly v pásme konzoly; pred 4.5 sa deň končil o polnoci UTC).
  Upozornenia zariadenia sa v konzole stále zobrazujú.
* **Vypnutie kanála** (a opätovné zapnutie) zruší jeho čakajúce upozornenia (vrátia sa od miesta kanála v
  toku upozornení, ktoré sa počas vypnutia neposúva), ale jeho správy o vynucovaní a od MSP **zadrží**: odošlú sa,
  keď sa kanál znova zapne, alebo sa po 24 hodinách vzdajú (4.5; predtým sa rušili natrvalo). **Vymazanie**
  kanála zruší všetko, čo naň čaká.
* Úprava adresy kanála pošle to, čo naň ešte čaká, na novú adresu.
* Každá zmena kanálov a režimu údržby je v auditnom zázname.

## Čo sa stalo so správou

Každá správa pre kanál (upozornenie, súhrn, incident, oznámenie o vynucovaní alebo systémové) sa zapíše do frontu v
databáze a odosiela sa odtiaľ, takže vidíte, v akom je stave.

![Nastavenia, Upozornenia: každý kanál s tým, čo čaká a čo bolo doručené za 24 hodín, a zoznam Doručenia](../../docs/img/settings-notifications.png)

* **Pri upozornení alebo incidente** má dialóg blok **Oznámenia**: jeden riadok na kanál so stavom slovami
  (*Delivered 12:03*, *Waiting, next try in 4 minutes*, *Nedoručené: v čase odoslania už príliš staré*, *In a
  summary of 7 alerts, delivered 12:05*), počtom pokusov a kľúčom ticketu, ak ho prijímač vrátil. Kanál,
  ktorý v zozname nie je, upozornenie neprijal: zabránilo tomu jeho minimálne skóre, nastavenie *Ktoré upozornenia*, režim údržby alebo stíšené
  zariadenie. Kanál a stav vidí každý, kto smie upozornenie čítať; text chyby prijímača
  je pre správcov.
* **Nastavenia → Oznámenia** pre každý kanál ukazuje, koľko správ čaká a ako dlho, koľko sa
  doručilo a koľko sa vzdalo za posledných 24 hodín, posledný úspech a poslednú chybu. Tieto údaje pochádzajú
  z databázy, takže prežijú reštart. **Odoslať znova nedoručené** skúsi znova vzdané správy kanála
  (upozornenia do 7 dní). Zoznam **Doručenia** nižšie ukazuje front od najnovších, filtrovaný podľa kanála a
  stavu, a každý čakajúci alebo vzdaný riadok má **Odoslať znova**. **Test** stále pošle jednu správu hneď a nie je vo
  fronte.
* **Opakovania:** neúspešné odoslanie sa skúsi znova po 15 sekundách, potom so zdvojujúcou sa prestávkou do 15 minút. Prijímač,
  ktorý povie *skúste neskôr* (HTTP 429 alebo 503 s `Retry-After`), sa poslúchne, najviac na 15 minút. Odmietnutie, ktoré ďalšie
  pokusy nenapravia (nesprávny kľúč alebo URL: 400, 401, 403, 404, 413), sa po troch pokusoch vzdá; úprava
  kanála dá jeho nedávno vzdaným správam ďalší pokus. Odpovede Telegramu sa čítajú rovnako (4.5): zablokovaný
  bot, zrušený token, neexistujúci chat a ešte nespárovaný kanál sú odmietnutia a vlastné
  *retry after N* Telegramu sa dodržiava.
* **Úprava e-mailového kanála:** prázdne pole hesla ponechá uložené heslo (4.10.1; predtým konzola posielala
  prázdne, ktoré ho odstránilo: ak pošta po úprave kanála prestala chodiť, zadajte heslo znova).
* **Telegram** (*Nastavenia → Oznámenia*, 4.10.1): vložte token bota vytvoreného cez @BotFather. Kanál neposiela
  nič, kým sa jeho chat nespáruje v *Autopilot → Schválenie telefónom*.
* **Súhrny do PagerDuty:** každý súhrn (nápor upozornení, nahromadené) je samostatný incident PagerDuty a súhrn
  nahromadených nesie závažnosť a skóre najzávažnejšieho upozornenia v ňom, nie prvého (4.5).
* **Test** kanála PagerDuty testovací incident hneď po otvorení vyrieši; test generického webhooku
  nesie `delivery_id` a `Idempotency-Key` (`test-<time>`) ako skutočná správa (4.5). Test Jiry alebo
  ServiceNow založí skutočný ticket.
* **Záplava:** keď na kanál už čaká 50 správ, nové upozornenia pre neho sa zbalia do jedného súhrnu, ktorý ich
  počíta; pri 1 000 čakajúcich správach na jeden kanál (20 000 na všetky) sa nové odmietajú a počítajú. Správy o vynucovaní a
  od MSP sa nikdy nezbaľujú a posielajú sa prvé, vlastným pruhom, pred tokom upozornení.
* **Stav** varuje, keď sa v poslednej hodine niečo vzdalo, keď najstaršia správa kanála čaká viac než
  15 minút a keď sa správy odmietli, lebo ich čakalo priveľa.
* Tok **incidentov** do SIEM (pozri [export do SIEM](export.md)) používa ten istý front ako kanál s názvom *Tok incidentov
  do SIEM*, zobrazený len na čítanie, keď mal aspoň jeden záznam.

## Ktoré upozornenia kanál dostáva: každé, alebo iba dôležité

Každý kanál má nastavenie **Ktoré upozornenia**:

* **Iba dôležité** (predvolené pre nový kanál) posiela, čo stojí za vyrušenie: skóre 70 a viac,
  druhy, ktoré sa nikdy nestíšia (zhoda so zoznamom hrozieb, falošný server DHCP alebo router advertisement, zmena volieb DHCP,
  vyčerpávanie DHCP, zmena resolvera, rozvetvenie spojení (fan-out), konflikt adries na bráne, porušenia segmentácie a
  podobne) pri strednej závažnosti a vyššej, konflikt adries, priemyselné riadiace a zapisovacie príkazy a nové neznáme zariadenie
  od skóre 50. Denný prehľad sa posiela, len keď menuje poskytovateľa, ktorého infraštruktúrne alebo priemyselné
  zariadenie nikdy nepoužilo. Bežné udalosti sa neposielajú nikdy: sú v konzole a v dennom prehľade.
* **Každé upozornenie od minimálneho skóre** je to, čo kanál robil vždy. Kanál, ktorý existoval pred týmto
  nastavením, si ho ponecháva; aktualizácia nemení nič, čo pager dostáva, kým to na kanáli nezmeníte.

Kanál, ktorý berie len denný súhrn, alebo ktorého politika je *Autopilot*, nedostáva správy o incidentoch
(4.10.1): nesie ich súhrn a vlastné správy Autopilota. Kanál, ktorý berie len dôležité upozornenia a je nastavený na
incidenty, dostane incident len vtedy, keď je aspoň jedno jeho upozornenie dôležité alebo je jeho priorita *konať teraz* (4.10.1;
predtým každý incident od minimálneho skóre kanála). Incident, ktorý sa stane *konať teraz* neskôr, sa pošle vtedy, a
dôležité upozornenie, ktoré sa pridá k incidentu, ktorý kanál nedostal, sa pošle samostatne.

## Autopilot a vaše kanály

[Autopilot](autopilot.md) (experimentálne, predvolene vypnutý) triedi upozornenia na „vyrušiť teraz“, denný
prehľad, týždenný report a „založiť“ a pýta sa vás skôr, než čokoľvek zmení. Nemení, čo
robia vaše kanály: kanál si ponechá politiku, ktorú ste mu dali (každé upozornenie alebo iba dôležité), presne
ako predtým a v tieňovom režime sa neposiela vôbec nič. Čo Autopilot k správam pridáva, je
jednoriadkové vysvetlenie, jedna navrhnutá odpoveď a prehľad, a používa rovnaký test „iba dôležité“
ako vlastná politika kanála, takže sa tie dve veci nikdy nerozchádzajú v tom, čo je dôležité.

Upozornenie, ktoré ste Autopilotovi povedali prijať ako normálne pre jedno zariadenie, sa **nezahodí**: uloží sa ako
tichý záznam a uvedie v dennom prehľade (pozri „Čo DENIS necháva potichu“ nižšie) a stránka Pravidlá
vypisuje každé takéto prijatie s jeho vypršaním a tlačidlom na jeho vzatie späť.

## Čo DENIS necháva potichu

Bežná udalosť (nová adresa poskytovateľa, ktorého zariadenie už používa, náhodné porty peer-to-peer, telefón, ktorý je preč,
objem hlboko v rámci toho, čo zariadenie zvyčajne posiela, a podobne) sa nevymaže ani neskryje: **ponechá sa potichu**. Uloží sa ako
udalosť `info` so záznamom o dôvode (`raw_details.quiet`: kód dôvodu, profil ticha zariadenia, jedna zrozumiteľná veta
a čím by bola), započíta sa a uvedie v **dennom prehľade**. Nič tiché sa nikdy neposiela
na kanál.

* **Zobraziť tiché** na stránke Upozornenia vypíše tiché udalosti priamo v zozname, sivo, každú s dôvodom. Riadok nad
  zoznamom hovorí, koľko upozornení treba skontrolovať a koľko sa dnes ponechalo potichu.
* **Denný prehľad** je jeden uložený report za lokalitu a miestny deň (Prehľad ukazuje včerajší, jeho dialóg
  ukazuje každé zariadenie: čo vyvolalo, čo sa ponechalo potichu a prečo, na ktorých poskytovateľov dosiahlo a ktorí z nich
  boli noví). Sú to údaje, nie upozornenie: nepočíta sa ako otvorené upozornenie a nepodieľa sa na incidentoch.
* **Dôvody**, ktorých kódy sa nikdy nemenia: `known_owner`, `p2p_udp`, `port_coincidence`, `off_scope_private`,
  `smb_fallback`, `within_peak`, `profile_floor`, `same_device`, `known_pair`, `mac_rotation`, `personal_presence`,
  `personal_hours`, `learning_digest`, `watch_quiet`.
* **Nikdy sa nenechávajú potichu:** bez ohľadu na profil, vlastníka či nastavenie sa zhoda so zoznamom hrozieb, falošný server DHCP alebo
  router advertisement, zmena voľby DHCP, vyčerpávanie DHCP, zmena resolvera, rozvetvenie odchádzajúcich spojení, sweep vašej
  siete, priemyselné riadiace a zapisovacie príkazy, porušenia segmentácie, nové zariadenie na sledovanom porte,
  zmena odtlačku, konflikt na adrese brány a nové zariadenie s MAC výrobcu vyvolajú vždy. Rovnako
  každá udalosť s rizikovým portom, adresou zo zoznamu hrozieb, s 10 MB a viac k novému poskytovateľovi alebo 200 MB a viac za päť minút
  zo zariadenia, ktoré nie je server.
* **Profily ticha** (štandardné, cloudové IoT, osobné zariadenie, infraštruktúra, priemyselné) rozhodujú, ktoré bežné udalosti sa pre
  zariadenie ponechajú potichu. DENIS jeden navrhne podľa typu zariadenia; zmeníte ho na paneli zariadenia. Stránka Pravidlá
  vypisuje každý profil, koľko zariadení ho má a čo mení.
* **Povoliť tohto poskytovateľa pre toto zariadenie** (v dialógu upozornenia): zaznamená poskytovateľa ako takého, ktorého zariadenie používa, takže čo urobí
  potom, sa ponechá potichu. Nepridáva výnimku a je v auditnom zázname. Správca ho môže povoliť pre všetky zariadenia
  profilu. **Potvrdiť všetky podobné** uzavrie každé otvorené upozornenie toho istého druhu o tom istom poskytovateľovi za
  posledných 7 dní (nikdy pri vyššie uvedených druhoch).
* **Toto je normálne** (dialóg upozornenia; editori a správcovia): potvrdí upozornenie ako očakávané správanie a
  uloží výnimku na 90 dní (1 až 365; správca celej inštalácie môže zvoliť aj *Bez vypršania*,
  s upozornením, že natrvalo skryje neskoršie upozornenia rovnakého druhu, kým ju neodstránite, 4.6.2). *Toto pravidlo na tomto
  zariadení*, *toto pravidlo, toto zariadenie a tento
  cieľ* alebo *všetko bežné na tomto zariadení*. Neskoršie upozornenie, ktoré pokrýva, sa ponechá potichu (dôvod
  `owner_exception`, s tým, kto výnimku urobil), nikdy sa nezahodí: vypíše ho **Zobraziť tiché**, denný prehľad aj
  počítadlá ho počítajú a `GET /api/rules/normal/suppressed` ich vypisuje po výnimkách. Výnimku odstránite na stránke
  Pravidlá (správcovia) a pravidlo znova upozorňuje; po vypršaní urobí to isté. Nikdy nepokrýva vyššie uvedené druhy,
  ktoré sa nikdy nenechávajú potichu, upozornenia o nárokoch na adresu a nových zariadeniach, upozornenie s rizikovým portom, adresou zo zoznamu hrozieb alebo
  veľkým prenosom, vaše vlastné pravidlá (majú vlastné výnimky) ani priemyselné upozornenie s vysokou závažnosťou; voľba
  pre celé zariadenie navyše nikdy nepokrýva žiadne priemyselné ani vysoko závažné upozornenie. Pri upozornení, ktoré nikdy
  nemôže pokryť, to dialóg povie a uvedie dôvod hneď po otvorení, bez formulára (4.10.1); administrátor tam namiesto toho dostane
  cestu k *Stlmiť toto pravidlo pre toto zariadenie…*, ktorého upozornenia sa potom vôbec neukladajú.
* **Ako často sa na každé pravidlo konalo**: DENIS uchováva pre každé pravidlo a deň, koľko upozornení sa vyvolalo, ponechalo potichu,
  potvrdilo ako vyriešené, falošné alebo očakávané, uzavrelo automaticky alebo zaradilo do incidentu a koľko ich po týždni nikto
  neskontroloval. Sú to len počty (bez adries), uchovávané 400 dní nezávisle od doby uchovávania udalostí.
  Vaše vlastné pravidlá sa počítajú po jednom. Číta ich `GET /api/rules/outcomes` (a `.csv`).
* **Vypnuté pravidlá** nič neposudzujú, takže nič nevyvolávajú a žiadny kanál o nich nepočuje: pravidlo nové v
  vydaní prichádza vypnuté (pozri [Nové pravidlá vo vydaní](detection-rules.md#nové-pravidlá-vo-vydaní)). Skúšobné behy pravidiel, ktoré boli vo 4.4.0, boli
  vo 4.4.1 odstránené ([Skúšobné behy (odstránené vo 4.4.1)](detection-rules.md#skúšobné-behy-odstránené-vo-441)).
* **Automaticky uzatvárať nízke upozornenia** (*Nastavenia → Oznámenia → Tiché bežné upozornenia*, predvolene vypnuté): nízke upozornenie, ktoré sa
  znova nestalo (rovnaké zariadenie, druh a poskytovateľ) 3 až 30 dní (predvolene 7), potvrdí systém.
  História upozornenia to hovorí a dá sa to vrátiť. Stredné a vysoké upozornenia, vyššie uvedené druhy a upozornenia incidentu,
  ktorý ešte nikto nevyriešil (otvorený alebo potvrdený, nech vznikol akokoľvek dávno), sa takto nikdy neuzatvárajú.
* **Núdzový vypínač**: *Udržať bežné udalosti v tichosti* v tom istom boxe. Pri vypnutí sa každá udalosť vyvolá ako upozornenie, ako predtým.
  Platí do niekoľkých sekúnd.
* Zoznam upozornení je predvolene zoradený podľa **priority**: najprv upozornenia v incidente, potom druhy, ktoré sa nikdy nenechávajú
  potichu, potom najvyššie skóre a potom najnovšie.
* `GET /api/quiet/counters`, `GET /api/digest` a `GET/PUT /api/noise` to všetko čítajú a menia
  (pozri referenciu API); `/metrics` má `denis_alerts_quieted_total{kind,reason}` a `denis_digest_devices` (najnovší prehľad každej lokality, spočítané spolu).

Offline vlastný nástroj projektu na prehrávanie šumu prehrá túto politiku nad exportom upozornení CSV a druhý nástroj
upraví export tak, aby sa dal bezpečne zdieľať. Ani jeden nie je súčasťou balíka vydania.

## Správy o akciách vynucovania

Keď DENIS niečo zablokuje, dá do karantény, uvoľní alebo predĺži, alebo keď blokovanie skončí podľa plánu, každý zapnutý kanál
dostane správu, bez ohľadu na minimálne skóre a aj v režime údržby. Titulok hovorí, čo sa stalo
(`Blocked: laptop-anna`, `Released: …`, `Block extended: …`, `Block ended on schedule: …`,
`Block ended later than planned: …`, `Check: …`, keď sa
zmenu nepodarilo potvrdiť). Riadky menujú:

* zariadenie: názov, názov hostiteľa, ktorý sa DENIS naučil vo vašej sieti, IP adresu a MAC adresu;
* pri toku alebo adrese mimo vašej siete: adresu, jej reverzný názov DNS, krajinu (vlajka a
  kód krajiny v chate a push správach, názov krajiny v e-mailoch a ticketoch) a vlastníka siete. Pochádzajú
  z obohatenia IP, ktoré DENIS už uchováva (Nastavenia → Zachytávanie → Sieťová inteligencia): odoslanie správy nikdy
  nečaká na vyhľadávanie a vnútorná adresa sa nikdy nevyhľadáva. Reverzný názov, ktorý ešte nie je známy, sa vyžiada
  na pozadí (najviac 30 adries za minútu, len pri zapnutom reverznom DNS), takže v prvej správe
  môže chýbať;
* firewall alebo switch, čas konca, kto to urobil (osoba, politika automatizácie, Autopilot alebo plán) a
  dôvod, ktorý tá osoba napísala.

Dve možnosti na kanál (**Upraviť…**): **Vynechať dôvod a osobu** (pre kanál, ktorý číta veľa ľudí) a
**Kratšie správy** (bez MAC adresy a vlastníka siete). Pri Pushoveri správa odkazuje na akciu, keď DENIS
pozná vlastnú adresu (`--public-url`). PagerDuty zbalí všetky správy o jednej akcii do jedného incidentu;
ServiceNow založí každú správu ako samostatný incident s kľúčom akcie ako `correlation_id`. **Vynechať dôvod
a osobu** ich odstráni aj z podrobností, ktoré dostane generický webhook (`by`, `reason` a podobne), a
správy o portoch switcha menujú osobu len na vlastnom riadku *By*.

## Centrum upozornení

Zvonček v hornej lište medzi prepínačom svetlého/tmavého režimu a vaším účtom vypisuje, čo by ste mali vedieť: akcie, ktoré DENIS
urobil alebo nevedel potvrdiť, blokovania, ktoré boli uvoľnené, predĺžené alebo skončili, čo urobila automatizácia alebo Autopilot, dosiahnutie
hodinového limitu akcií, konektor, na ktorý sa DENIS nedostal, zmeny núdzového vypínača, laboratórnych prepínačov a
zoznamu Nezasahovať, lokalita, ktorej agent prestal hlásiť, zlyhaná záloha, dostupná alebo
nainštalovaná aktualizácia, licencia a otvorenie vzdialenej relácie zo strany MSP. Aj rozhranie zachytávania, ktoré vypadne a vráti sa,
sa tu zobrazí.

* Číslo na zvončeku počíta, čo ste neprečítali (červené, keď niečo vyžaduje akciu). Oznámenie sa prečíta, keď ho
  otvoríte alebo zvolíte **Označiť všetko ako prečítané**; otvorením zvončeka sa nič neoznačí.
* **Zobraziť všetko** otvorí celý zoznam s filtrami podľa kategórie, závažnosti a neprečítaných. V **Zobraziť v zvončeku** môžete
  kategórie skryť z vlastného zvončeka (kanály ich naďalej posielajú). Vzdialená relácia MSP sa zobrazuje vždy.
* Každý vidí, čo jeho rola dovoľuje na lokalitách, ktoré smie čítať. Správy o vynucovaní a automatizácii (čo
  bolo zablokované, kým a prečo, na ktorom firewalle alebo switchi, hodinový limit) sú pre správcov, ako
  stránky akcií; editori vidia aj rozhrania zachytávania a lokality, ktoré prestali hlásiť; správcovia vidia všetko
  vrátane konektorov, licencie, záloh, aktualizácií a oznámení MSP. Oznámenie patrí lokalite zariadenia, switcha
  alebo konektora, ktorého sa týka. Každý technik MSP má vlastný stav prečítania a nastavenie zvončeka a označiť ako prečítané smie
  aj na úrovni MSP *Čítanie*.
* Ten istý text ide na kanály. Opakovania sa zbalia do jedného záznamu s počtom a znova sa neposielajú. Správa o
  vynucovaní sa posiela na všetky kanály naraz; ostatné oznámenia rešpektujú minimálne skóre kanála a
  režim údržby a čisto informačné (je dostupná aktualizácia) sa zobrazujú len v zvončeku. Kanál
  dostane za desať minút najviac 30 bežných oznámení a potom jednu správu, že ďalšie čakajú; správy o vynucovaní a
  od MSP (vrátane vzdialenej relácie MSP) a od 4.5 aj každé oznámenie s úrovňou `high` (zlyhaná záloha, konektor, na ktorý sa DENIS
  nedostane) tento limit nikdy nezadrží a nepočítajú sa doň. Limit sa počíta v pamäti a
  po reštarte začína znova. Keď DENIS nedokáže prečítať zoznam kanálov (databáza neodpovedá alebo sa
  zapečatené tajomstvo kanála nedá otvoriť, napríklad po obnove s iným kľúčom) alebo úpravy zariadení, oznámenie sa nepovažuje
  za „pre nikoho“: zostane *Čaká na odoslanie*, protokol povie prečo a odošle sa, keď sa zoznam dá prečítať (4.6.2).
* Každé oznámenie pod sebou hovorí, či dorazilo na kanály (4.5): *Čaká na odoslanie*, *Odoslané do kanálov*, *Nedoručené
  do všetkých kanálov*, *Nepodarilo sa doručiť do žiadneho kanála* alebo *Neodoslané: bol zapnutý režim údržby*. Oznámenie
  zobrazené len v zvončeku alebo také, ktoré žiadny kanál neberie, nehovorí nič.
* PagerDuty: oznámenie, ktoré sa netýka akcie ani zariadenia (konektor, na ktorý sa DENIS nedostane, lokalita offline), používa
  vlastný kľúč `denis-notice-<key>` a oznámenie, ktoré stav ukončí (lokalita je späť), incident vyrieši.
  Obnovenie také krátke, že ho DENIS ukáže len v zvončeku, incident nevyrieši: vyriešte to v PagerDuty. Stav,
  ktorý skončí bez vlastnej správy (konektor znova odpovedá, rozhranie zachytávania vypnuté, lokalita
  odstránená), od 4.5 vyrieši svoj incident PagerDuty tým istým kľúčom; ostatné kanály nedostanú nič.
* Zlyhávajúca záloha je jedno oznámenie denne. Lokalita, ktorá bola offline pri reštarte DENIS, je stále známa ako
  offline; odstránenej lokalite sa oznámenie zatvorí. Lokality z demo údajov nikdy nehlásia a nikdy sa neoznamujú
  ako offline (4.5) a denný prehľad demo zariadenia vynecháva, keď sú tam skutočné zariadenia (inštalácia len s
  demom ich ukazuje), rovnako ako reporty.
* Oznámenia sa uchovávajú 90 dní (to, ktoré ešte platí, napríklad lokalita offline, kým neskončí).

### Oznámenia infraštruktúry (4.6.0)

*Infraštruktúra* je kategória centra upozornení (zvonček a jeho filtre), ktorú používa [stav portov](switches.md#zdravie-portov-prevádzka-chyby-a-reštarty-experimentálne-460)
(experimentálne): sledované pripojenie, ktoré je nefunkčné, switch, ktorý sa reštartoval, switch, ktorý sa z tohto servera nedá prečítať, a
značky *errors* a *silne vyťažený* na porte. Sú to **oznámenia, nie upozornenia**: nemajú skóre, nikdy neotvárajú incident,
nikdy nespúšťajú pravidlo detekcie, reakciu, návrh na blokovanie ani návrh Autopilota a nikdy nič na
switchi nemenia. Ktoré oznámenie dorazí ktorej osobe a na ktorý kanál, je v tabuľke v časti
[čo sa oznamuje](switches.md#zdravie-portov-ako-sa-switch-číta-a-čo-sa-oznamuje-460). Ako každú kategóriu ju možno
skryť z vlastného zvončeka v *Zobraziť v zvončeku*; kanály ju naďalej posielajú.

### Disk s údajmi DENIS je preč (4.10.0)

Len keď boli údaje presunuté na iný disk ([Uchovávanie údajov na inom disku](operations.md#uchovávanie-údajov-na-inom-disku-denis-storage-4100-experimentálny), experimentálne):
keď tento disk počas behu DENIS zmizne, každý zapnutý kanál dostane jednu správu (`kind` `storage_lost`, závažnosť vysoká) a DENIS sa zastaví. Posiela
sa bez ohľadu na minimálne skóre kanála, politiku a režim údržby, raz a bez opakovania, lebo zoznam správ na odoslanie je tiež na tom disku.

## Generický webhook

Telo je JSON:

```json
{
  "version": 1, "sent_at": 1789940568, "test": false,
  "event":  { "id": 42, "type": "new_port", "severity": "high", "score": 80, "timestamp": 1789940560,
              "summary": "…", "reasons": ["+40 …"], "details": { } },
  "device": { "id": 7, "name": "Reception printer", "ip": "10.0.0.5", "mac": "00:11:22:33:44:55", "site": null },
  "advice": "What to do about this kind of alert…"
}
```

Správa o akcii vynucovania alebo iné oznámenie (pozri nižšie) navyše nesie `subject` (`asset_id`, `name`,
`hostname`, `ip`, `mac`, `external`, `action_id`), `title`, `lines` (`label` a `value`) a, keď je známa adresa konzoly,
`link`. Vyššie uvedené polia sa nemenia.

Ak nastavíte **podpisovacie tajomstvo** (16 a viac znakov), každá požiadavka nesie `X-Denis-Signature: sha256=<hex>`,
HMAC-SHA256 presného tela požiadavky. Pred dôverovaním správe ho overte porovnaním v konštantnom čase
a na odmietnutie starých prehratí použite `sent_at`.

Správa, ktorá sa opakuje (prijímač bol nedostupný alebo sa DENIS reštartoval skôr, než vedel, že správa dorazila), sa posiela znova
s rovnakou hlavičkou **`Idempotency-Key`** a jej telo nesie `delivery_id` (rovnaká hodnota) a `event_id` (ID
upozornenia alebo incidentu, ktorého sa týka), oboje vnútri podpísaného tela. `sent_at` sa s každým pokusom mení, takže na ignorovanie
opakovania si deň pamätajte `delivery_id` a zahoďte správu, ktorej `delivery_id` ste už spracovali; telá
neporovnávajte.

### Tickety a pošta pri opakovaní

* **Jira:** každý ticket dostane štítok `denis-` a 16 znakov kľúča doručenia. Pri opakovaní správy DENIS
  najprv v projekte hľadá ticket s týmto štítkom a ak ho nájde, ďalší nezaloží. Hľadanie potrebuje
  oprávnenie „Browse projects“; ak je odmietnuté alebo nič nenájde, ticket sa založí. Vyhľadávanie Jiry môže za novým
  ticketom niekoľko sekúnd meškať, takže veľmi rýchle opakovanie môže aj tak vytvoriť druhý. Experimentálne, kým sa nevyskúša
  proti Jira Cloud.
* **ServiceNow:** popis sa končí riadkom `DENIS delivery: <key>`. Pri opakovaní DENIS najprv hľadá incident
  s rovnakým correlation id a týmto riadkom a ak ho nájde, nezaloží nič. Účet potrebuje prístup na čítanie
  `incident`; bez neho sa incident založí znova. Experimentálne, kým sa nevyskúša na skutočnej inštancii.
* **E-mail:** `Message-ID` je pre správu pevné, takže opakovanie nesie rovnaké; poštový systém, ktorý zahadzuje
  opakované ID, opakovanie zahodí.
* Slack, Teams, Discord, Pushover, ntfy a Telegram nevedia opakovanie rozpoznať: po páde medzi odoslaním
  a zaznamenaním sa tá istá správa môže objaviť dvakrát.

## Bezpečnosť

* URL webhookov, integračné kľúče, heslá SMTP a podpisovacie tajomstvá sú **tajomstvá**. Ukladajú sa do
  databázy zapečatené kľúčom inštalácie (od 4.5 aj adresa kanála Slack, Teams, Discord, generický webhook
  alebo ntfy, ktorého cesta či téma dovoľuje každému posielať; zapečatí sa pri prvom spustení 4.5), vynechávajú sa
  zo záloh (obnovená záloha ich vypíše medzi tajomstvami na opätovné zadanie), **nikdy sa znova nezobrazujú** (konzola povie len „set“), nikdy sa neobjavia
  v protokoloch ani chybových správach a nezapisujú sa do auditného záznamu. Zmeníte ich cez **Upraviť…** kanála:
  pole s tajomstvom ponechané pri uložení prázdne zachová už uložené.
* URL pre Slack, Teams a Discord musia byť `https://`. Obyčajné `http://` sa prijíma pre generický webhook do
  vlastného systému (a na miestne testovanie). Heslo cez SMTP bez šifrovania sa odmietne.
* Text zo siete (názvy zariadení, hostiteľov) sa pre každý cieľ escapuje, takže nemôže vložiť zmienky ani
  formátovacie značky.
* Správa ide na adresu v kanáli a nikam inam: od 4.6.1 sa prijímač, ktorý odpovie presmerovaním
  (HTTP 3xx), nenasleduje. Pokus sa počíta ako odmietnutý (neopakuje sa) a kanál ukazuje stav.
  Nasmerujte kanál na konečnú adresu.

### Lokálne ciele

**Nastavenia → Oznámenia → Lokálne ciele → Odmietať lokálne ciele** (4.6.1): kým je zapnuté, kanály upozornení,
integrácie (CMDB, cloud, skenery, SIEM, AI) a konektory vynucovania sa nepripájajú k samotnému hostiteľovi (loopback,
adresy vlastných rozhraní), na link-local adresy (napríklad služba metadát cloudu `169.254.169.254`) ani na
`0.0.0.0/8`. Súkromné siete (10/8, 172.16/12, 192.168/16, fd00::/8) zostávajú povolené: tam žijú vaše switche, firewally a
prijímače. Odmietnutý test odpovie kódom `outbound_local_refused` a povie, kde to zmeniť.

* **Nová inštalácia** 4.6.1 alebo novšia začína so **zapnutým** nastavením. Inštalácia **aktualizovaná** zo staršej verzie
  sa pripája ako predtým (prepínač je vypnutý), kým ho správca nezapne.
* Prijímač alebo relay priamo na hostiteľovi DENIS (miestny poštový relay na `localhost:25`, ntfy na tom istom počítači) potrebuje
  vypnutý prepínač.
* DENIS spustený s proxy v prostredí (`HTTPS_PROXY`) proxy naďalej používa; pripojenie potom robí
  proxy, takže pre webové požiadavky cez ňu sa pravidlo nedá uplatniť (zdokumentované obmedzenie).
* Meniť to môžu len správcovia inštalácie, nikdy MSP cez prepojenie na správu, a platí hneď.
  Konzola zákazníka na viacnájomnej inštalácii sa namiesto toho riadi pravidlami MSP
  ([viacnájomný režim](multi-tenancy.md)).

## Tiež dostupné

* `--webhook <url>` na príkazovom riadku: jednoduchý textový webhook kompatibilný so Slackom/Discordom (starší; vyššie uvedené kanály
  dokážu viac a dajú sa upraviť bez reštartu). Od 4.4 sa uchováva v databáze ako každý
  kanál: upozornenia prežijú reštart aj výpadok do 24 hodín a každá požiadavka nesie hlavičky `Idempotency-Key` a
  `X-Denis-Event-Id` (telo sa nemení). Ako kanály mlčí počas režimu údržby a
  pre stíšené zariadenie. Voľba `--webhook-volatile` (front v pamäti
  z verzie 4.3) od 4.10.1 nerobí nič. 4.11.0 ju ešte prijíma; neskoršia verzia ju odstráni, preto ju odstráňte z
  volieb služby.
* [Export do SIEM (CEF/LEEF/JSON) a OpenObserve](export.md) pre SIEM a platformy protokolov: má vlastný, samostatný
  tok **incidentov** popri vyššie opísanom zoskupovaní na kanál.
* [Incidenty](incidents.md): ako sa súvisiace upozornenia vôbec zoskupujú a čo znamená priorita pri zoskupenej
  správe.

## Čo videlo upozornenie o konflikte adries

Upozornenie `arp_conflict`, `arp_mismatch` alebo `ndp_mismatch` menuje svoj dôkaz: dialóg upozornenia ukazuje riadok typu „Seen as: an ARP reply on enx020000000001, VLAN 150“ pod „Dôkazy“ (pred 4.6.0 pod „Prečo toto skóre“; druh rámca, ktorý nárok urobil, rozhranie zachytávania, VLAN, keď bol rámec označený, zdroj Ethernetu, agent, ktorý ho nahlásil, a posledný nárok držiteľa, keď si ho kolektor pamätá). Tie isté fakty sú uložené v `raw_details.evidence` upozornenia, takže sa dostanú na webhook aj do API. Upozornenia uložené pred 4.4.2 takýto riadok nemajú. Druhy a presný tvar sú uvedené pod `arp_conflict` v [detection-rules.md](detection-rules.md).

## Spojenia za upozornením

Od 4.10.0 DENIS uchováva s každým upozornením, ktoré menuje druhú stranu (adresu alebo iné zariadenie), záznam
spojení medzi zariadením a touto stranou okolo času upozornenia. [Riadky spojení](operations.md#riadky-spojení)
a vyhľadané názvy, z ktorých sa skladá, sa mažú skôr: po uplynutí doby uchovávania alebo pre limit miesta, keď je upozornenie
potvrdené. Záznam žije tak dlho ako upozornenie, potvrdené či nie, a je v zálohách.

Dialóg upozornenia ho ukazuje v časti **Dôkazy** ako **Spojenia za týmto upozornením**; skripty ho čítajú cez
`GET /api/events/{id}/evidence` ([API](api.md)).

* **Čo vidíte:** tabuľku spojení (čas a ako sa skončilo, kto ho otvoril, služba a porty, adresa druhej
  strany, bajty a pakety, poznámky), vyhľadané názvy s tým, odkiaľ každý pochádza, a slovami, čo sa nezaznamenalo alebo
  sa nedá určiť. Prázdne pole hovorí „nezaznamenané“. Kým záznam nie je zapísaný, dialóg hovorí, kedy sa očakáva;
  upozornenie bez záznamu hovorí prečo. Záznam, ktorý sa nedá prečítať, sa tak aj zobrazí, s **Skúsiť znova**, nikdy ako prázdny zoznam.
* **Otvoriť v Prevádzke** otvorí stránku [Prevádzka](traffic.md) filtrovanú na zariadenie upozornenia a adresu druhej strany,
  za všetko, čo sa ešte uchováva. Prevádzka môže obsahovať menej než záznam (riadky sa mažú skôr) alebo viac. Spojenie,
  ktoré otvorilo druhé zariadenie, je tam uvedené pod tým zariadením.
* **Stiahnuť záznam (JSON)** uloží odpoveď API ako súbor vytvorený vo vašom prehliadači. Obsahuje názvy a adresy
  (osobné údaje, keď zariadenie patrí osobe) a DENIS opustí s tým, kto ho stiahne; stiahnutie sa
  do auditného záznamu nezapisuje.

* **Kedy sa zapisuje:** dve minúty po čase upozornenia, raz. Neskôr sa nemení: spojenie, ktoré bolo vtedy
  ešte otvorené, to hovorí (`open_when_written`) a jeho počítadlá bajtov sú z chvíle, keď sa otvorený riadok uložil.
* **Čo obsahuje:** riadky spojení zasahujúce do času od 15 minút pred po 1 minútu po upozornení, najviac
  **20** (najprv tie na vlastnom porte upozornenia, potom časovo najbližšie; `total` hovorí, koľko ich bolo), každý so
  začiatkom, koncom, smerom, transportom, protokolom, oboma portmi, bajtmi von a dnu, paketmi, ktoré zariadenie poslalo a prijalo, a
  pri TCP s tým, [ako ďaleko bol videný handshake](traffic.md#pakety-v-každom-smere-a-tcp-handshake); a najviac **8** názvov, ktoré zariadenie
  vyhľadalo pre adresu, najnovšie prvé. Názov je odvodenie: zariadenie dostalo pre ten názov túto adresu, čo
  nedokazuje, na čo spojenie bolo. Spojenie, ktoré otvorilo druhé zariadenie, sa opisuje z pohľadu zariadenia upozornenia.
* **Viac cieľov:** keď upozornenie uvádza viacero, záznam je o prvom a `other_destinations` je medzi
  tým, čo sa nezaznamenalo.

**Čo chýba, to sa povie.** `connections` a `names` majú každý `status` a `why` uvádza príčiny kódom:

| `status` | Význam |
|---|---|
| `recorded` | v zázname je aspoň jedno |
| `none_found` | DENIS zaznamenal celé okno a žiadne v ňom nie je |
| `cannot_tell` | nenašlo sa žiadne, ale mohlo sa prehliadnuť: história začína neskôr (`history_starts_later`), nie je uložené vôbec žiadne spojenie (`no_history`), záznamy sa stratili (`records_lost`, s časmi a dôvodmi), zariadenie malo viac než 20 000 riadkov a prehľadali sa len najnovšie (`search_cut`), upozornenie pochádza od agenta, ktorého nastavenie zachytávania táto konzola nepozná (`agent_capture_not_known`), alebo má upozornenie dátum v budúcnosti (`clock_ahead`) |
| `not_recorded` | pri vytváraní záznamu sa nič nezaznamenávalo: riadky spojení sú vypnuté, nepotvrdené, ešte nerozhodnuté alebo pozastavené (`lines_switched_off`, `lines_not_confirmed`, `lines_not_decided`, `lines_paused`), táto konzola nepočíta toky (`flows_off`), pasívne DNS je vypnuté (`passive_dns_off`) alebo upozornenie nemá adresu (`no_address`) |

Či bolo zaznamenávanie zapnuté, sa číta pri vytváraní záznamu, dve minúty po upozornení; prepnutie medzitým nie je vidieť.
Pole, ktoré riadok spojenia nemá, je prázdne a uvedené v jeho `missing`. Čo DENIS nezaznamenáva o žiadnom
spojení, je uvedené v `not_recorded`: rozhranie zachytávania.
Vyhľadaný názov hovorí, ako dlho sa jeho odpoveď smie uchovávať (DNS time-to-live) a ktoré názvy CNAME viedli k adrese, alebo že
sa to nezaznamenalo; pozri [Pasívne DNS](passive-dns.md#čas-životnosti-a-reťazec-cname).

**Upozornenie bez záznamu** hovorí prečo (`reason`): nemenuje druhú stranu (`no_other_side`); je to záznam protokolu,
tichá udalosť alebo skúšobný beh (`not_an_alert`); vzniklo pred touto verziou (`before_records`); bolo skopírované zo zákazníckeho
DENIS, kde boli jeho spojenia zaznamenané (`copied_alert`: záznam sa cez prepojenie MSP neposiela); alebo bola tabuľka plná
(`records_full`). Upozornenie, ktoré ešte nemá dve minúty, je `waiting`.

**Obmedzenie.** Uchováva sa najviac 50 000 záznamov, každý najviac 24 KB (najlepší odhad: 1 až 5 KB pre väčšinu). Kým ich je toľko,
uložené zostávajú a nové upozornenie žiadny nedostane; Stav to hovorí a počíta ich. Miesto sa uvoľní, keď upozornenia odídu po
uplynutí doby uchovávania. Kto smie záznam čítať, je v [Bezpečnosti](security.md#mená-na-drôte-súkromie).

## Dialóg upozornenia

Od 4.6.0 sa upozornenie otvára v jednom rozložení, v tomto poradí (overené vlastnými kontrolami konzoly, `tools/ui-smoke.mjs`):

* **Hlavička:** názov pravidla ako titulok, závažnosť slovom, skóre, čas a stav (*Otvoriť*,
  *Potvrdené* alebo *Držané potichu*) a **×** na zatvorenie. Čítačka obrazovky ohlasuje dialóg týmto titulkom.
* **Jedna veta** upozornenia a pri tichej udalosti dôvod, prečo sa ponechala potichu.
* **Fakty:** **zariadenie** (jeho názov ho otvorí, hardvérová adresa, profil ticha), **cieľ** alebo **druhá strana**,
  keď upozornenie nejakú má (pri skene: súkromná adresa vo vašej sieti alebo v žiadnej z vašich sledovaných sietí), čo bolo
  **videné** (porty, adresy; pri pravidle bez vlastných faktov jeho bodované dôvody) a **predtým**: koľko upozornení
  tohto pravidla pre toto zariadenie je v zozname, ktorý konzola načítala (nie počet za celý čas).
  Adresa v riadku faktov sa opisuje slovami, ktoré DENIS vie podložiť: *súkromná adresa vo vašej sieti*, *súkromná
  adresa v žiadnej z vašich sledovaných sietí* (vlastné znenie pravidla pre sken), *zdieľaná adresa (NAT operátora alebo VPN), nie
verejná*, *verejná adresa*. Trieda sa vypočíta v konzole zo samotnej adresy (overené v
  `ui/alert-dialog.js`); dlhý zoznam sa zastaví po niekoľkých položkách a povie „a ďalších {n}“.
* **Usmernenie**, najviac tri riadky: **Ak je to skutočné**, **Normálne, ak** a **Ďalší krok**, po jednej vete napísanej pre dané pravidlo.
  Má ho 15 pravidiel, ktoré upozorňujú najčastejšie (najlepší odhad, ktoré pravidlá to sú: údaje z praxe sa nezbierajú); pri
  ostatných je tretí riadok odkaz *Čo robiť* na úplnú radu pravidla, ktorá je pre každé pravidlo v časti *Preskúmať*
  a naďalej ide do e-mailu a ostatných kanálov bez zmeny.
* **Dôkazy**, keď má pravidlo vlastné (dôkaz o spojení, spojenie z internetu, sieťový kontext,
  segmentácia, zóna v tom čase).
* Zbalené časti, každá s jednoriadkovým súhrnom v hlavičke: **Preskúmať** (ostatné upozornenia zariadenia okolo tohto,
  druhá strana, kto ďalší ju kontaktoval, incident; otvorí sa sama, keď upozornenie patrí do incidentu),
  **Názor AI** (pozri nižšie), **Skóre a podrobnosti pravidla** (každý bodovaný dôvod a ako pravidlo upozornenie posúdilo) a
  **Oznámenia** (čo sa stalo s každou správou; otvorí sa sama, keď sa niektorá vzdala). **História** vypisuje, kto čo
  rozhodol, keď niekto rozhodol.
  Keď je zapnutý [RADIUS accounting](radius-accounting.md) (experimentálne) a zaznamenané sieťové prihlásenie zariadenia pokrýva
  čas upozornenia, *Preskúmať* má jeden riadok *Prihlásené v čase upozornenia: používateľ, ako, na ktorom prístupovom zariadení a
  porte*; ak záznam môže patriť zariadeniu bez istoty, riadok to povie. Otvorí blok zariadenia
  *Sieťové prihlásenia*. Pri vypnutom accountingu alebo bez prihlásenia v tom čase riadok nie je.
* **Tlačidlá**, ktoré zostávajú na očiach: **Potvrdiť** (ponuka s dôvodom: vyriešené, očakávané, falošný poplach alebo žiadny;
  potom tlačidlo znie *Zrušiť potvrdenie*), **Toto je normálne…**, **Reagovať…** len keď DENIS dokáže s týmto
  zariadením práve niečo urobiť (inak *Preskúmať* povie prečo), **Viac** (Stlmiť toto pravidlo pre toto zariadenie…, Otvoriť pravidlo, Otvoriť zariadenie a
  akcie pomenovaného poskytovateľa) a **Zavrieť**. Čitateľ má len Zavrieť. Na telefóne dialóg zaplní obrazovku a Potvrdiť
  zaberie celú šírku.

Čo sa presunulo a kde sú staré cesty teraz:

* *Nikdy na to znovu neupozorňovať…* je **Viac → Stlmiť toto pravidlo pre toto zariadenie…** pre správcov. Formulár teraz uvádza
  platnosť, ktorú naozaj uplatní (predvolene 90 dní, alebo 30 dní, 1 rok, bez vypršania); predtým hovoril „permanent“, kým výnimka
  bežného pravidla končila po 90 dňoch. Podrobnosti v [Výnimkách](detection-rules.md#výnimky).
* Potvrdenie ako *Očakávané* alebo *Falošný poplach* už samo neotvára formulár výnimky (v dialógu ani v
  zozname); oznámenie ponúkne *Takéto upozornenia ponechať v tichosti…*, ktoré otvorí *Toto je normálne*.
* *Prečo toto skóre* a *Prečo ste to dostali* sú jedna časť, *Skóre a podrobnosti pravidla*. Riadok „This alert scored N“ je
  skóre v hlavičke. Vlastný riadok upozornenia sa už v jeho vlastnej časovej osi v *Preskúmať* neopakuje.
* Akcie poskytovateľa (*Povoliť tohto poskytovateľa pre toto zariadenie*, *Povoliť pre všetky zariadenia tohto profilu*, *Potvrdiť všetky
  podobné*) sú položky **Viac** s vysvetlením na druhom riadku.
* *Posúdiť a vysvetliť pomocou AI* je **Požiadať AI o názor**, v tele za *Preskúmať*. Odpoveď je zbalený panel,
  ktorého hlavička uvádza riziko slovami, zaradenie AI a poskytovateľa („not DENIS's own severity“). Vnútri: jej
  stručné zdôvodnenie, čo odporúča skontrolovať, a *Položiť otázku k tomuto upozorneniu…* na doplnenie. Vlastné
  „Čo to znamená“ a „Ak sa ignoruje“ od AI sa už nezobrazujú, lebo vyššie uvedené usmernenie hovorí oboje slovami, ktoré DENIS preveril;
  API (`POST /api/ai/assess`) stále vracia `meaning` a `consequences`. Odpoveď sa s upozornením neukladá.
* Riadok v zozname upozornení si ponecháva tlačidlo Potvrdiť a výber dôvodu.

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým vypisovali na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popisom, ktorý vysvetľuje; odkaz „Viac v dokumentácii“ v ňom vedie sem.

* Zapnuté (odporúčané): bežné veci, napríklad nová adresa poskytovateľa, ktorého zariadenie už používa, sa ukladajú ako tiché udalosti, počítajú v dennom prehľade a nikdy sa neposielajú, namiesto toho, aby sa stali upozorneniami. Nič sa nemaže a rizikové udalosti (zhody so zoznamom hrozieb, falošný DHCP, skeny portov, priemyselné zápisy a podobne) sa nikdy nenechávajú potichu. Vypnuté: každá udalosť sa vyvolá ako upozornenie, ako predtým.
* Predvolene vypnuté. Po zapnutí systém potvrdí nepotvrdené nízke upozornenie, ktoré sa znova nestalo (rovnaké zariadenie, rovnaký druh, rovnaký poskytovateľ) zvolený počet dní, v histórii ho označí ako automaticky uzavreté a dá sa to vrátiť. Stredné a vysoké upozornenia, rizikové druhy a upozornenia v otvorenom incidente sa takto nikdy neuzatvárajú.

<!-- source-sha256: f6859243ad444a968c09384459d6ab71ac66becf8ac7772d1aaa06535f820140 -->
