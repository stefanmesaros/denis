# Prevádzka: zálohy, demo údaje, monitorovanie, aktualizácie

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/operations.md).*

## Zálohovanie a obnova

**V konzole** (*Nastavenia → Dáta → Zálohy*, administrátori): DENIS zálohuje vlastnú databázu **každý deň** a uchováva
najnovších 7 (rozvrh zmeníte alebo vypnete na karte *Plán záloh* pod tým, uchovať sa dá až 60). *Zálohovať teraz* vytvorí
jednu ručne; každú zálohu možno **stiahnuť** alebo zmazať. Zapisujú sa do priečinka `backups` vedľa databázy
(`/var/lib/denis/backups/` pri usporiadaní inštalátora), s názvami `denis-auto-…`, `denis-manual-…`; vypísané sú aj kópie
urobené pred aktualizáciou (`denis-before-…`), ale tie spravuje aktualizátor. Automaticky sa odstraňujú len naplánované
zálohy. DENIS odmietne vytvoriť zálohu, keď by sa na disk nezmestila, a stránka Stav varuje, keď je najnovšia záloha príliš
stará. Záloha na tom istom disku disk neprežije: stiahnite si kópie inam, alebo nechajte DENIS zapisovať zálohy na iný disk
počítača ([nižšie](#zálohy-na-inom-disku-4100-experimentálny)). Záloha sa píše pod vlastným dočasným názvom (`….partial`) a
skutočný názov dostane až po dokončení a odstránení tajomstiev integrácií; dve zálohy spustené v tej istej sekunde (dve
kliknutia, alebo kliknutie a rozvrh) dostanú každá vlastný súbor (druhá s názvom `…-2.db`) a záloha nikdy nenahradí už
existujúci súbor. Ak sa priečinok hneď po pomenovaní zálohy nedá zapísať na disk, záloha sa ponechá a označí ako
nepotvrdená na disku: pri zálohe vytvorenej cez **Zálohovať teraz** konzola povie, že po výpadku napájania môže chýbať
(po ďalšom štarte skontrolujte zoznam); naplánovaná záloha len zapíše varovanie do logu (žiadna správa v konzole, žiadny riadok
v Stave). Ak zlyhá v polovici (napríklad sa zaplní disk), nedokončený súbor sa odstráni a súbor po páde alebo výpadku
napájania sa nikdy nevypíše, nepočíta ako posledná naplánovaná záloha, nenahrá MSP a pri ďalšom štarte ho zálohovacia úloha
odstráni (aj so súborom journalu, ktorý pri ňom SQLite môže nechať). Zoznam nikdy neponúkne čiastočnú kópiu na obnovu.
Poškodený súbor databázy sa pri štarte ohlási s cestou.

**Kto môže kópie čítať (4.10.0).** Na Linuxe a macOS každú kópiu databázy, ktorú DENIS v priečinku `backups` vytvorí, smie
čítať a zapisovať len používateľ DENIS (mód `0600`), a rovnako kópie, ktoré dá na miesto import tenanta a automatický návrat
aktualizácie. Priečinok `backups` a priečinky v ňom sa vytvárajú s módom `0700` a každý štart nastaví existujúci priečinok
`backups`, `backups/tenants` a priečinky v ňom a priečinok `backups` každého tenanta späť na `0700`. Priečinok, ktorý zmeniť
nemôže (odkaz na iné miesto, iný vlastník, súborový systém bez módov), sa pomenuje v logu a štart pokračuje. Úloha iného
používateľa, ktorá sťahuje zálohy, musí bežať ako používateľ DENIS alebo ako root.

**Šifrované zálohy (4.11.0).** V *Nastavenia → Dáta → Plán záloh* môže správca nastaviť prístupovú frázu (aspoň 12
znakov, s vlastným heslom správcu). Dovtedy je to vypnuté. S ňou:

* Každá nová plánovaná alebo ručná záloha je šifrovaná (AES-256-GCM) a volá sa `denis-….denisbk`. DENIS hotový súbor
  spätne prečíta, skôr než sa počíta ako záloha. Staršie nešifrované zálohy ostávajú, ako sú; keď ich už
  nepotrebujete, odstráňte ich.
* **Táto inštalácia otvára vlastné zálohy bez prístupovej frázy**: kľúč je v databáze, zapečatený pomocou
  `secrets.key`. **Každý iný počítač frázu potrebuje.** DENIS ju neukladá a nikto ju nevie obnoviť: zapíšte si ju a
  držte ju mimo záloh. Nová fráza platí pre nové zálohy; staršie si nechávajú tú, s ktorou vznikli.
* **Obnova:** `denis restore denis-….denisbk` ako nižšie. Keď kľúč na tomto počítači nie je, opýta sa na frázu. Keď je
  na mieste `secrets.key` tejto inštalácie, šifrovanie potom pokračuje samo, s frázou, ktorá tu platila pred obnovou;
  fráza staršieho súboru otvára iba ten súbor. Obnova nešifrovanej zálohy spred zapnutia šifrovania ho nevypne.
* **Keď kľúč chýba** (napríklad preto, že niekto na miesto databázy ručne vložil jej nešifrovanú kópiu), DENIS
  **nespraví žiadnu zálohu** a na stránke Stav to hovorí (`backup_key_missing`), kým znova nenastavíte frázu alebo
  šifrovanie nevypnete. Nikdy neprejde na nešifrovanú zálohu.
* **Aj kópia posielaná MSP** (`--backup-upstream`) odchádza šifrovaná: MSP ju môže uchovávať a vrátiť, ale nie čítať.
  MSP potrebuje DENIS 4.11.0 alebo novší; starší súbor odmietne a DENIS namiesto neho nič nešifrované nepošle.
* **Nešifrované:** kópie, ktoré DENIS robí pred aktualizáciou (`denis-before-…`, cesta späť musí fungovať bez
  človeka), a `denis backup` na príkazovom riadku.
* **Návrat na 4.10** šifrovanie ukončí: tá verzia robí nešifrované zálohy a nešifrované aj posiela MSP. Ak na tom
  záleží, vypnite predtým plán aj odosielanie. DENIS pred 4.11.0 súbor `.denisbk` nezobrazí v zozname ani neobnoví.
  `denis backup-decrypt FILE.denisbk OUT.db` zapíše nešifrovanú kópiu; zaobchádzajte s ňou ako s databázou.
* Šifrovaná záloha potrebuje počas vytvárania miesto na ešte jednu kópiu databázy.

**Riadky spojení nie sú súčasťou zálohy (4.9.0).** Každá záloha, naplánovaná aj ručná, vynechá riadky
[riadkov spojení](#riadky-spojení) (`connection_lines`) a záznam o stratených (`connection_line_loss`); samotné tabuľky v nej sú.
Obnovená databáza má teda riadky spojení prázdne a od tej chvíle ich začne zaznamenávať znova; každý iný riadok (zariadenia,
upozornenia, vzťahy, mená, nastavenia) je v zálohe ako predtým a oznámenie obnovenej databázy to povie. Na SQLite sa kópia
stavia tabuľku po tabuľke z jednej snímky databázy (tak, ako funguje vlastný `VACUUM` SQLite) a riadky tých dvoch tabuliek sa
nikdy nečítajú ani nezapisujú, takže súbor žiadny neobsahuje a počas zálohovania riadky nezaberajú miesto; na PostgreSQL sa
`pg_dump` spúšťa s `--exclude-table-data` pre obe tabuľky. Záloha potrebuje na disku zálohy voľný dvojnásobok veľkosti
databázy **bez** riadkov spojení (kópia a jej zhutnenie po odstránení tajomstiev); riadky na svojom limite miesta nespôsobia
odmietnutie zálohy.

**Záloha, kým DENIS ďalej zaznamenáva (SQLite, od 4.5.4).** Kópia sa číta cez vlastné databázové spojenie, takže
zachytávanie, detekcia a konzola počas nej ďalej zapisujú; pred 4.5.4 každý zápis čakal na celú kópiu (merané pri 374 MiB:
najdlhší zápis 2,7 až 8,5 s). Stojí to namiesto toho: write-ahead log databázy (súbor `denis.db-wal` vedľa nej) sa nedá
vrátiť do databázy, kým sa kópia neskončí, takže rastie o to, čo sa medzitým zapíše, a potrebuje na to miesto na disku; zápisy
po kópii ho vrátia späť a súbor sa skráti na 32 MiB. Stránka Stav menuje kópiu, ktorá trvala 10 minút alebo dlhšie alebo
zanechala log 1 GiB a viac, a log, ktorý je práve teraz 1 GiB a viac. Naplánovaná záloha, ktorá zlyhá (napríklad sa počas
kópie zaplní disk), nič neodstráni: staršie zálohy sa orezávajú až po dokončení novej, takže posledná dobrá záloha zostane,
nech sa pokus zlyhá koľkokrát.

Z príkazového riadka:

```bash
sudo -u denis denis backup /safe/place/denis-2026-09-21.db --db /var/lib/denis/denis.db   # a verified copy, made while DENIS keeps running
```

* Kópia je konzistentná (snímka), pred ohlásením úspechu je **skontrolovaná na integritu** a čitateľná len pre vlastníka.
  Obsahuje hashe hesiel a tajomstvá notifikácií: ukladajte ju ako tajomstvo. Od 4.9.0 nesie aj riadiace úložisko, keď je
  `control.db` v priečinku `--db` (pozri nižšie).
* Príkaz odmietne prepísať existujúci súbor.
* Na serveri nastavenom inštalátorom beží ako používateľ `denis`, takže ten musí smieť do priečinka zapisovať.
* Naplánujte ho, napríklad nočnou cron úlohou používateľa `denis` (`sudo crontab -u denis -e`) alebo systemd timerom:

```bash
0 2 * * *  /usr/local/bin/denis backup /backups/denis-$(date +\%F).db --db /var/lib/denis/denis.db && find /backups -name 'denis-*.db' -mtime +14 -delete
```

**Pri viacerých tenantoch** ([Viacnájomnosť](multi-tenancy.md)): záloha z konzoly, `denis backup` a záloha pri aktualizácii
pokrývajú každá jednu databázu. Automatická záloha pred aktualizáciou (a jej automatický návrat) pokrýva aj **každú** databázu
tenanta pod `tenants/`, uchovávanú v `backups/tenants/<id>/`. Ručne zálohujte jedného tenanta cez
`denis tenant export <id> --to <file>`. Databáza tenanta je opečiatkovaná jeho tenant id: obnova súboru jedného tenanta do
slotu iného sa pri štarte odmietne (ten tenant odpovedá 503 a log povie prečo) a import súboru ako tenanta ho prepečiatkuje.
Tajomstvá zapečatené kľúčom inej inštalácie sa pri importe zahodia a zadávajú znova.

**Riadiace úložisko je súčasťou zálohy (4.9.0).** `control.db` v dátovom priečinku drží operátorov MSP a ich druhé faktory,
vzdialených zákazníkov MSP a podpisový kľúč spojení, tenantov a názvy ich hostiteľov a nastavenia MSP
([Viacnájomnosť](multi-tenancy.md)). Do 4.8 ho žiadna záloha neobsahovala: po strate disku sa každý zákazník musel párovať
znova a každý operátor vytvoriť znova. Každá záloha vlastnej databázy inštalácie na SQLite, ktorá zostáva na tomto počítači
(naplánovaná, *Zálohovať teraz* aj `denis backup`), teraz nesie jednu jeho snímku vnútri súboru zálohy (takže stiahnutie je
stále jeden súbor):

* Urobí sa tak ako kópia databázy (`VACUUM INTO`, jedna konzistentná snímka, kým DENIS beží, nikdy kópia živého súboru) a
  skontroluje (`integrity_check`), so SHA-256, ktorý obnova overí.
* Rovnaké pravidlá ako vlastná kópia databázy, nikdy slabšie: autentifikačné aplikácie operátorov a podpisový kľúč spojení
  zostávajú **zapečatené kľúčom `secrets.key` tejto inštalácie**, ktorý nie je v žiadnej zálohe (presne ako autentifikačné
  aplikácie účtov databázy); prihlasovacie relácie operátorov a jednorazové kódy odovzdania portálu sa vynechávajú a kópia sa
  zhutní, aby odstránené riadky nezostali vo voľných stránkach. Hashe hesiel operátorov v nej sú, ako hashe používateľov v
  databázovej časti: ukladajte zálohu ako tajomstvo.
* **Takú zálohu si môže stiahnuť iba človek s účtom tejto konzoly** (4.10.1): technik MSP, ktorý pracuje v
  konzole samotnej inštalácie, sa odmietne (`msp_admin_person_only`), lebo sú v nej hashe hesiel ostatných technikov.
  Na PostgreSQL to isté platí pre kópie urobené pred aktualizáciou.
* **Kópia poslaná MSP cez `--backup-upstream` ho nikdy neobsahuje.** Pred odoslaním najnovšej zálohy DENIS urobí jej kópiu
  bez riadiacej časti a zhutní ju (`secure_delete`, `VACUUM`), takže v odchádzajúcich bajtoch nie je žiadny operátor, hash
  hesla, zapečatená hodnota ani spojenie zákazníka, ani vo voľnej stránke; miestna záloha si svoju časť ponechá. Obnova kópie
  MSP vráti len databázu a `control.db` nechá, ako je: operátorov a spojenia zákazníkov obnovte z vlastnej miestnej zálohy.
* Záloha tenanta, export tenanta (`denis tenant export`) a support bundle ho nikdy neobsahujú; záloha inštalácie importovanej
  ako tenant (`denis tenant import`) pri vstupe o riadiacu časť príde. Kópia urobená pred aktualizáciou (`denis-before-…`) ho
  tiež neobsahuje: je to kópia na návrat jedného databázového súboru a automatický návrat `control.db` nikdy nevracia (starší
  DENIS novší `control.db` otvorí).
* Záloha potrebuje miesto aj preň: dvojnásobok databázy bez riadkov spojení **plus dvojnásobok** riadiaceho úložiska.
* **Riadiace úložisko, ktoré sa nedá zobrať, nezastaví zálohu databázy.** Keď snímka zlyhá (`control.db` poškodený,
  nečitateľný, zaneprázdnený viac než 10 sekúnd alebo väčší než 256 MiB, ktoré obnova načíta), záloha sa urobí bez riadiacej
  časti, a to nikdy potichu: súbor zálohy to zaznamená (s dôvodom), odpoveď *Zálohovať teraz* nesie `control_part: "missing"`,
  `denis backup` to povie, auditný záznam má `backup.control_part_missing` s názvom zálohy a dôvodom a Stav ukazuje varovanie
  `backup_without_control_part`, kým niektorá záloha riadiace úložisko znova nenesie. Obnova takej zálohy obnoví databázu,
  `control.db` nechá, ako je, a povie, prečo časť chýba.
* **PostgreSQL:** riadiace údaje sú schéma `denis_control` v samotnej databáze, takže sa do súboru zálohy nič nepridáva.
  Kópia urobená pred aktualizáciou dumpuje `denis_control` so všetkým ostatným; záloha z konzoly (a teda kópia poslaná cez
  `--backup-upstream`) dumpuje len vlastnú schému úložiska, takže **`denis_control` v nej nie je**: na PostgreSQL riadiace
  údaje uchováva dump pred aktualizáciou a vlastná záloha databázy (napríklad spravovanej služby). Od 4.10.1 sa záloha inštalácie PostgreSQL z konzoly neposiela MSP vôbec, pozri
  [Nasadenie](deployment.md#msp-uchovávanie-kópie-zákazníkových-záloh). Toto je zdokumentované, v 4.9.0
  nezmenené, a záloha `denis_control` na PostgreSQL sa na skutočnom serveri PostgreSQL nespustila.

**Obnova cez `denis restore` (4.9.0)**, DENIS zastavený. Spustite ho ako používateľ, pod ktorým beží služba: pri balíkovej
inštalácii (služba beží ako `denis`):

```bash
sudo systemctl stop denis
sudo -u denis denis restore /var/lib/denis/backups/denis-manual-20261216T020000Z.db --db /var/lib/denis/denis.db
```

(Alpine s OpenRC: `rc-service denis stop`, potom `su -s /bin/sh denis -c 'denis restore … --db /var/lib/denis/denis.db'`.)
Súbor zálohy musí byť pre toho používateľa čitateľný (zálohu odinakiaľ skopírujte do `/var/lib/denis/backups/` a
`chown denis:` ju).

* **Používateľ.** Keď ho spustí root (alebo iný používateľ) nad údajmi patriacimi používateľovi služby, obnova sa odmietne
  skôr, než sa čohokoľvek dotkne (`restore_wrong_user`), s príkazom, ktorý spustiť namiesto toho: súbory, ktoré by dal na
  miesto, by patrili rootovi, čitateľné len pre roota, a služba by ich neotvorila. Odmietnutie `run_lock_invalid` (zámkový
  súbor iného používateľa, alebo taký, ktorý môžu čítať iní) má zvyčajne rovnakú príčinu: spustite príkaz ako používateľ
  služby, zámkový súbor neodstraňujte.
* **Dátový priečinok.** Obnova používa rovnaký dátový priečinok ako `denis run`: `--data-dir`, inak `DENIS_DATA_DIR`, inak
  priečinok databázy. Ak služba dostáva dátový priečinok z `/etc/denis/env` (`DENIS_DATA_DIR`) alebo z príkazového riadka,
  zadajte ten istý cez `--data-dir` (ten súbor shell nečíta). Keď sa priečinok berie len z priečinka databázy a neobsahuje
  pri existujúcej databáze ani `control.db`, ani `secrets.key`, nie je to priečinok, ktorý služba používa, a obnova sa zastaví
  (`restore_data_dir_unsure`): uveďte ho cez `--data-dir`.
* **PostgreSQL.** S nastaveným `DENIS_DATABASE_URL` sa obnova odmietne (`restore_postgres`): inštalácia PostgreSQL sa obnovuje
  cez `pg_restore --clean` (ako v [Aktualizáciách](updates.md)) a SQLite `control.db` zapísaný do jej dátového priečinka by
  zastavil ďalší štart. Bez tejto premennej príkaz nevie rozpoznať dátový priečinok inštalácie PostgreSQL: nespúšťajte ho tam.
* Odmieta sa, kým na týchto údajoch beží DENIS (`already_running`). Zámok behu drží, kým neskončí, takže medzitým žiadny
  neštartuje.
* Všetko sa skontroluje **skôr, než sa čokoľvek nahradí**: súbor SQLite (`backup_unreadable`), žiadny pohľad, trigger, virtuálna
  tabuľka ani vypočítaný stĺpec, ktorý nie je vlastný DENIS (`backup_schema_unknown`, od 4.10.1), `integrity_check`
  (`backup_damaged`), databáza DENIS (`backup_not_denis`) so schémou, ktorú táto verzia pozná (`backup_too_new`), vlastná
  databáza inštalácie, nie tenanta (`backup_of_a_tenant`: tú importujte cez `denis tenant import`); a riadiaca časť: jej
  kontrolný súčet, `integrity_check`, tabuľky riadiaceho úložiska (`control_part_damaged`) a formát a schéma, ktoré táto verzia
  pozná (`control_part_too_new`). Odmietnutie nič nemení.
* Súbor zálohy nesmie byť jedným zo súborov, ktoré obnova nahrádza alebo zapisuje (databáza, `control.db`, ich `-wal` a
  `-shm`, `restore.journal`, `restore.staging`, alebo pripravený či ponechaný súbor obnovy, ktorá sa zastavila v polovici):
  taká obnova sa odmietne skôr, než sa čohokoľvek dotkne (`restore_input_collides`); zálohu najprv skopírujte pod iný názov.
* Oba súbory sa najprv zapíšu vedľa cieľov pod názvami len tejto obnovy (`denis.db.restoring-<time>-<process>`,
  `control.db.restoring-<time>-<process>`; súboru, ktorý ste pomenovali `denis.db.restoring`, sa nikdy nedotkne), uvedené v
  `restore.staging` v dátovom priečinku skôr, než sa každý vytvorí. Obnova zastavená pred svojím journalom ich nechá; ďalšia
  obnova odstráni presne súbory, ktoré zoznam menuje (nečitateľný zoznam sa odstráni a jeho súbory zostanú, log to povie). Až
  potom sa súbory na mieste (so svojimi `-wal` a `-shm`) premenujú na `denis.db.before-restore-<time>` a
  `control.db.before-restore-<time>`, **ponechajú sa**, a obnovené sa premenujú na ich miesto. Ponechané súbory zmažte, keď
  obnovený DENIS funguje; dovtedy sa obnova dá vrátiť ich premenovaním späť (DENIS zastavený).
* Chyba počas premenovaní vráti hneď všetky súbory späť. Ak sa obnova zastaví v polovici (výpadok napájania, kill), súbor
  `restore.journal` zostane v dátovom priečinku a `denis run` sa odmietne spustiť (`restore_unfinished`):
  `denis restore --undo` vráti každý súbor, ktorý tam bol, alebo opätovné spustenie `denis restore` najprv zruší zastavenú
  obnovu a potom obnoví. Journal menuje každý súbor celou cestou, takže `--undo` funguje z ľubovoľného priečinka. Ak databáza
  nie je ani pod vlastným názvom, ani pod tým, pod ktorým bola ponechaná, `--undo` nič nezmení, journal ponechá a
  odmietne sa (`restore_undo_files_missing`), aj keď chýba súbor `-wal`, ktorý patril k databáze už odloženej nabok
  (jej posledné zmeny môžu byť iba tam): súbory `*.before-restore-*` vráťte ručne (každý cez názov pred
  `.before-restore`), potom
  zmažte `restore.journal`.
* Ak sa všetko dalo na miesto, ale `restore.journal` sa potom nedal zmazať, odpoveď hovorí, že obnova je dokončená
  (`restore_journal_left`): zmažte `restore.journal` ručne. Vtedy **nespúšťajte** `--undo`: vrátil by staré súbory.
* **Záloha bez riadiacej časti** (urobená pred 4.9.0, alebo `denis-before-…`) obnoví len databázu a súčasný `control.db` nechá,
  ako je; príkaz to povie.
* **Čo riadiaca časť vráti a čo vezme (bod bez návratu po zmazaní ponechaných súborov).** Operátori, ich členstvá a druhé
  faktory, vzdialení zákazníci, podpisové kľúče spojení, tenanti a názvy ich hostiteľov a nastavenia MSP sú tie zo zálohy.
  Medzitým zmazaní operátori sa vrátia (skontrolujte ich ako používateľov databázovej časti); medzitým pridaní operátori,
  zákazníci a tenanti sú preč. Zákazník spárovaný po zálohe sa musí párovať znova; po rotácii kľúča od zálohy sa musia znova
  párovať zákazníci, ktorí už nasledujú novší kľúč. Nikto nie je prihlásený. Príkaz vypíše tenantov, ktorých obnovené úložisko
  menuje a ktorých databáza v `tenants/` nie je: ďalší štart DENIS pre každého vytvorí **novú prázdnu** databázu (jeho údaje
  tam nie sú), preto pred štartom DENIS dajte súbor tenanta späť ako `tenants/<id>.db`, alebo tenanta odstráňte
  (`denis tenant delete <id>`). Vypíše aj databázy tenantov v `tenants/`, ktoré obnovené úložisko nemenuje: zostávajú, ako sú;
  ak chcete niektorú vrátiť, najprv ju presuňte z `tenants/`, potom `denis tenant import <id> <file>` (import odmietne súbor,
  ktorý už je na svojom cieli).
* **Na kľúči inej inštalácie** (nový stroj bez starého `secrets.key`): zapečatené hodnoty sa ponechávajú, nikdy neodstraňujú a
  nikdy neotvárajú v čitateľnej podobe. Operátor, ktorého autentifikačná aplikácia sa neotvorí, sa nemôže prihlásiť kódom
  (druhý krok sa nikdy nepreskočí), kým `denis operator reset-factors <name>`, a potom sa znova zaregistruje; passkeys stále
  fungujú. Podpisový kľúč spojení, ktorý sa neotvorí, nepodpisuje nič: vráťte starý `secrets.key`, alebo spustite
  `denis msp key rotate --revoke-old` a znova spárujte každého zákazníka. Príkaz, log a auditná položka
  `control.secrets.reentry_required` (v obnovenej databáze) menujú operátorov a počítajú kľúče; každá obnova zapíše auditnú
  položku `backup.restore`. Bez akéhokoľvek `secrets.key` v dátovom priečinku príkaz povie, že nevie, či sa zapečatené hodnoty
  otvoria; vráťte kľúč inštalácie **pred** štartom: štart bez `secrets.key` vytvorí nový kľúč, keď databáza nedrží žiadnu
  zapečatenú hodnotu, a zapečatené hodnoty obnoveného riadiaceho úložiska sa potom neotvoria (operátori potrebujú
  `denis operator reset-factors`, kľúče spojení nepodpisujú nič).
* Ponechané súbory `*.before-restore-<time>` obsahujú všetko, čo databáza a riadiace úložisko mali, vrátane prihlasovacích
  relácií, a DENIS ich nikde nevypisuje ani nepočíta: zmažte ich, keď obnovený DENIS funguje.

**Obnova skopírovaním súboru** (len databáza, ako pred 4.9.0): zastavte DENIS (nikdy nekopírujte cez databázu bežiaceho
DENIS), zmažte `denis.db-wal` a `denis.db-shm` vedľa databázy, ak tam sú (patria k nahrádzanej databáze a SQLite by ich
uplatnil na obnovený súbor), skopírujte zálohu cez súbor databázy (`denis.db`), spustite DENIS. `control.db` zostane, ako je:
riadiaca časť v skopírovanom súbore sa nepoužije (používa ju `denis restore`). Obnova vráti účty a tokeny tak, ako boli pri
zálohe: potom skontrolujte používateľov. API tokeny, tokeny agentov a pozvánky odvolané po vytvorení kópie sa pri štarte
znova odvolajú (pozri journal odvolaní nižšie).

**Bloky starej požiadavky Block v obnovenej kópii (4.9.0).** Záloha urobená 4.6 alebo starším môže niesť bloky vytvorené cez
vlastnú požiadavku Block konektora, ktoré stále platia. Pri štarte po obnove DENIS premení bloky klientov UniFi na bežné akcie
a každý iný takýto záznam označí *vyžaduje pozornosť*; Stav každý menuje (číslo záznamu, čo blokuje, konektor). DENIS ich sám
už neuvoľňuje: blok na zariadení uvoľnite ručne a potom záznam zatvorte v *Sieť* → *Reakcia* → *Momentálne blokované systémom DENIS* cez
*Vyriešené ručne* (dôvod, vaše heslo a zaškrtnutie). Pozri [Akcie bez času skončenia](enforcement.md#akcie-bez-času-konca-470).

Čo obnova vrátiť nedokáže a čo si DENIS všimne (4.5):

* **Žiadne relácie.** Záloha nedrží prihlasovacie relácie (z kópie sa vynechávajú), takže obnovený súbor nikoho neprihlási.
* **Staršia kópia sa rozpozná.** DENIS drží číslo generácie v databáze a v súbore `db-generation` dátového priečinka a posúva
  ho pri každom štarte a pri každom odobratí údaja (odvolaný API alebo agentný token, zakázaný, degradovaný alebo zmazaný
  používateľ, obnovené alebo zmenené heslo, odstránený passkey alebo autentifikačná aplikácia). Keď štart zistí, že databáza
  je za dátovým priečinkom (vrátila sa staršia kópia), skončia všetky relácie, skončí sa aj každý odkaz na zdieľaný report (4.10.1: odkaz
  ukončený po vytvorení kópie by znova fungoval; tie, ktoré potrebujete, vytvorte nanovo), log to povie ako chybu, auditný záznam má
  `store.restore_detected` a nastavenie `store.restored_from_older_copy` zaznamená kedy; stránka Stav to ukazuje 30 dní.
  Potom skontrolujte, čo kópia vrátila: zmazaní používatelia a odstránené passkeys či autentifikačné aplikácie sú späť,
  použité záložné kódy znova fungujú. Odvolajte alebo odstráňte ich ešte raz. Obnova na čerstvý dátový priečinok (bez súboru
  `db-generation`) sa nerozpozná. Dump PostgreSQL urobený DENIS tiež vynecháva relácie (tabuľka tam je, prázdna).
* **Odvolané tokeny a pozvánky zostávajú odvolané (4.5.2).** Každé odvolanie API tokenu, tokenu agenta (aj toho odobratého
  rotáciou alebo opakovanou registráciou) alebo pozvánky (odvolaná, prevzatá, všetky použitia spotrebované) sa pripíše aj do
  `revoked.journal` v dátovom priečinku, **mimo databázy a teda mimo každej zálohy**. Jeden riadok na odvolanie: druh,
  SHA-256, ktorý už drží tabuľka tokenov (alebo id pozvánky), čas a uzatváracie `ok`; nikdy token. Riadok sa číta len, keď je
  úplný (všetky polia, `ok`, nový riadok): riadok prerezaný pádom alebo plným diskom sa ignoruje. Riadok sa zapíše **pred**
  potvrdením odvolania v databáze, takže pád môže nechať riadok bez odvolania (neškodné), ale nie odvolanie bez riadka; ak sa
  journal nedá zapísať, odvolanie aj tak prejde a stránka Stav to povie. Súbor je súkromný (mód 600), len sa dopisuje a
  uchováva sa najnovších 10 000 odvolaní. Dopisovanie a prepísanie berú zámkový súbor (`revoked.journal.lock`) vedľa neho,
  takže konzola a nástroj príkazového riadka môžu bežať naraz. Pri každom štarte ho DENIS otvorí, len ak je bežným súborom
  používateľa DENIS (alebo roota), ktorý nikto iný nemôže čítať ani zapisovať (nikdy cez odkaz), prečíta ho a znova odvolá, čo
  má databáza otvorené; log to povie ako chybu a auditný záznam má `tokens.revocations_reapplied` s počtami. Token, ktorý
  databáza odmietla znova odvolať, sa **odmieta**, kým sa to niektorému neskoršiemu štartu nepodarí, a Stav aj auditný záznam
  (`tokens.revocation_replay_incomplete`) to povedia; journal, ktorý sa nedá prečítať alebo je neplatný, sa v Stave a auditnom
  zázname ukáže rovnako (údaje, ktoré by menoval, vtedy nie sú známe: skontrolujte tokeny). `denis serve` a `denis demo`, ktoré
  otvárajú kópiu na prezeranie, journal tiež prehrajú. Takže token odvolaný po zálohe sa po obnove zálohy znova odvolá.
  Čo **nepokrýva**: obnovu do dátového priečinka bez journalu (čerstvý stroj; pri presune dátového priečinka skopírujte
  `revoked.journal` spolu so `secrets.key`), odvolania staršie než najnovších 10 000, tokeny, ktorých platnosť rotácia len
  skrátila, viacnásobný registračný kód použitý niekoľkokrát, ale nie všetky, a (v 4.5.2) riadok zatvorenej pozvánky, ktorý sa
  zapíše hneď po uložení pozvánky. Zmazaní používatelia, passkeys, autentifikačné aplikácie a záložné kódy v journale tiež
  nie sú (pozri vyššie). Journal píše konzola aj nástroje príkazového riadka, ktoré niečo odvolávajú (`denis agent-token`,
  `denis user`, `denis msp ...`; dátový priečinok nájdu z `--data-dir` alebo priečinka `--db`; proces, ktorý ho nepozná, to raz
  povie v logu), a uplatňuje sa na databázu každého tenanta pri jeho otvorení, nielen na predvolenú. **Pri PostgreSQL dvojici
  má každý uzol vlastný `revoked.journal`**: odvolanie urobené cez uzol A je len v súbore A a obnova databázy so štartom na B
  by o ňom nevedela. Pred obnovou dumpu PostgreSQL zlúčte oba súbory na oba uzly. V priečinku s `a/revoked.journal` a
  `b/revoked.journal` (kópie súborov oboch uzlov) spustite
  `cat a/revoked.journal b/revoked.journal | sort -k4,4nr | awk '!seen[$2 " " $3]++' | sort -k4,4n > merged`
  (ponechá najnovší čas na odvolanie, najstaršie prvé), skopírujte `merged` cez `revoked.journal` na každom uzle a nastavte
  mód 600.
  DENIS to nerobí sám: akúkoľvek kópiu uchovanú v databáze by vrátila späť práve tá obnova, ktorú má prežiť. Riadok
  prerezaný plným diskom alebo pádom sa pred zápisom ďalšieho uzavrie novým riadkom (a zostáva ignorovaný), bajt, ktorý nie je
  textom, stojí len vlastný riadok, a journal, ktorý sa nedá prečítať, sa pri štarte zapíše do logu ako chyba.
  **Čo journal zaručuje a čo vidí operátor (4.5.3).**
  * *Zámerne najprv journal.* Riadok sa zapíše pred potvrdením odvolania. Ak potom potvrdenie zlyhá (alebo proces zomrie
    medzi nimi), riadok zostáva platný a ďalší štart ten token odvolá, hoci odvolanie nikdy nebolo potvrdené. Je to voľba
    „zlyhaj zatvorene“: odvolanie sa nikdy nestratí obnovou. Vidieť to je: token funguje do toho štartu a auditná položka štartu
    `tokens.revocations_reapplied` má `restore_detected: false` (`true` hovorí, len keď štart zároveň rozpoznal staršiu kópiu
    databázy). Ak ste token vydali znova a náhrada sa nikdy nedoručila, po takom štarte vydanie zopakujte.
  * *Odvolanie, ktoré sa nedalo zapísať do journalu* (plný disk, zlé oprávnenia, alebo iný proces drží zámok dlhšie než 5
    sekúnd), sa aj tak vykoná, pretože ukradnutý token sa musí dať odvolať vždy. Nikdy nie je tiché: v logu je chyba, stránka
    Stav varuje, kým sa DENIS nereštartuje, auditná položka volania konzoly, ktoré token odvoláva, má `journaled: false` a
    odpoveď nesie hlavičku `X-Denis-Journal: not-written`. Ten token **nie je** proti obnove chránený, kým sa neodvolá ešte raz
    so zapisovateľným journalom.
  * *Zámok je obmedzený.* `revoked.journal.lock` sa otvára bez nasledovania odkazu (musí byť bežným súborom používateľa DENIS,
    mód 600, s jedným menom; čokoľvek iné sa odmietne s chybou, nikdy sa na to nečaká) a čaká sa naň najviac 5 sekúnd na každej
    platforme (`flock` na Unixe, `LockFileEx` na Windows). Zastavený alebo zaseknutý proces, ktorý ho drží, odvolanie zdrží
    najviac o tie sekundy; štart naň nikdy nečaká, pretože prehrávanie journal len číta a riadok, ktorý v ňom už je, sa znova
    nepíše.
  * *Opakovanie prehrávania je bezpečné.* Štart dvakrát po sebe druhýkrát nič nezmení: žiadna druhá auditná položka, žiadny
    druhý riadok journalu.
  * *Zhutňovanie* uchováva najnovších 10 000 rôznych odvolaní **podľa času** (pri zhode vyhráva neskorší riadok) a zapisuje ich
    od najstaršieho, potom priečinok zapíše na disk; journal zlúčený z dvoch uzlov v ľubovoľnom poradí si ponechá správne
    riadky.
  * *Prehratie, ktoré nevie dokázať, že bolo úplné*, sa ukáže, nikdy sa nepovažuje za čisté: Stav a auditná položka
    `tokens.revocation_replay_incomplete` to povedia, keď sa journal nedá prečítať, keď sa údaj nepodarilo znova odvolať
    (odmieta sa, kým sa to nepodarí, na úložisko; vrátane bootstrap tokenu pozvánky) alebo keď sa záznamy pozvánok nedali
    úplne prečítať (`invitations_unverified`). **Čo vtedy robiť:** odstráňte príčinu, ktorú log menuje (vlastník a mód súboru,
    databáza), reštartujte DENIS a skontrolujte, že varovanie zmizlo. Kým nezmizne, považujte každý token aj registračný alebo
    spojovací kód po obnove za možno otvorený: odvolajte a vydajte znova API a agentné tokeny, na ktoré sa spoliehate, a zmažte
    otvorené registračné a spojovacie kódy (Lokality, Pridať agenta), ktoré nepoznáte. Ak je journal nenávratne stratený, nie
    je čo prehrať: tokeny skontrolujte ručne.
* **Tajný kľúč.** `secrets.key` nie je v zálohách databázy. Keď pri štarte chýba a databáza drží hodnoty zapečatené kľúčom
  (prihlasovacie údaje integrácií, tajomstvá autentifikačných aplikácií, dátový kľúč), DENIS sa odmietne spustiť a povie to,
  namiesto vytvorenia nového kľúča, ktorý by žiadnu z nich neotvoril (4.5; predtým sa nový kľúč vytvoril potichu). Vráťte
  `secrets.key` inštalácie do dátového priečinka (mód 0600) a spustite znova. Databáza, v ktorej nie je nič zapečatené, dostane
  pri prvom štarte nový kľúč ako predtým. Otestujte obnovu raz skôr, než ju budete potrebovať:
  `denis serve --db /backups/denis-2026-09-21.db` otvorí zálohu v konzole **bez zachytávania čohokoľvek**, takže ju bezpečne
  skontrolujete (pozri nižšie).

## Uchovávanie údajov na inom disku: `denis storage` (4.10.0, experimentálny)

DENIS drží údaje v jednom priečinku (balíkovo `/var/lib/denis`). `denis storage` vie údaje presunúť do priečinka na inom disku
toho istého počítača a späť. **Presun údajov je experimentálny**: nič sa nepresunie, kým administrátor o presun nepožiada
napísanou frázou a heslom. Dá sa urobiť v konzole ([nižšie](#úložisko-v-konzole-nastavenia-dáta-úložisko-a-disky)), z
príkazového riadka alebo cez [API](api.md#úložisko-4100-experimentálne). Testovalo sa so zastavením po každom kroku presunu, ale
ešte nie na skutočnom hardvéri s druhým diskom.

Čo sa presúva: `denis.db`, `control.db`, databázy a priečinky tenantov, `backups`, súbory GeoIP a buildy agentov. Čo zostáva v
priečinku, kde bolo (*systémový priečinok*): `secrets.key`, záznam odvolaní, certifikát a malý súbor `storage.json`, ktorý
hovorí, kde sú údaje. Kľúč teda nikdy nie je na disku, ktorého hodnoty otvára.

```bash
denis storage status                      # where everything is, how the last move ended, which old copies are kept
denis storage move --to /mnt/disk2/denis  # DENIS makes /mnt/disk2/denis/denis-data
denis storage move --to home              # back to the system folder
denis storage backups --to /mnt/disk2/denis  # only the backups, see below
denis storage cancel                      # take back a move that has not begun
denis storage use-old-copy                # the other disk is lost: use the copy the move left
denis storage remove-old-copy             # delete the old copies
```

Príkazy spúšťajte ako používateľ, pod ktorým beží DENIS, s tým istým `--db` (a `--data-dir`) ako služba:
`sudo systemctl stop denis`, potom `sudo -u denis denis storage move --to /mnt/disk2/denis --db /var/lib/denis/denis.db`.
Ak služba dostáva dátový priečinok z `/etc/denis/env` (`DENIS_DATA_DIR`), zadajte ho cez `--data-dir`: ten súbor shell nečíta.
`storage move` a `storage backups` sa zastavia, keď priečinok neobsahuje `secrets.key` (`storage_data_dir_unsure`), lebo vtedy
to nie je priečinok, ktorý služba používa. Príkazy, ktoré vypíše `install.sh --storage`, majú správny priečinok.

* **Predtým.** Urobte zálohu a pripravte disk (ďalšia časť). Sieťové disky, FAT, exFAT a NTFS a súborové systémy v pamäti sa
  odmietajú. Bez prípravy balíková služba systemd nemusí smieť na disk zapisovať a DENIS sa po presune nespustí
  (`storage_read_only`).
  [Automatický reštart](host-care.md) môže zostať zapnutý: DENIS mu na začiatku štartu povie, že sa spúšťa, a ten
  počká, kým DENIS beží (4.10.1).
* **Počas.** DENIS je zastavený a počas kopírovania sieť nesleduje: minúty, podľa veľkosti. Každý súbor sa porovná so zdrojom a
  každá databáza sa skontroluje skôr, než sa kópia použije. Samotná zmena je jeden zápis `storage.json`. Ak presun zlyhá alebo
  počítač stratí napájanie, DENIS pokračuje s údajmi tam, kde boli; `status` a auditný záznam (`storage.moved`,
  `storage.move_failed`) povedia, ako sa to skončilo. Ostatné zmeny sa tiež auditujú, z príkazového riadka aj API:
  `storage.move_cancelled`, `storage.old_copy_removed`, `storage.backup_place_changed` a `storage.move_requested` pri presune
  požadovanom cez API. Prerušený presun sa sám neopakuje.
* **Potom.** Stará kópia zostane pod inými názvami (`denis.db.moved-<time>` atď.), kým ju nezmažete. Od prvej minúty je
  zastaraná. Na starých názvoch `denis.db` a `control.db` je teraz krátky textový súbor. Nechajte ho tam: spôsobí, že DENIS,
  ktorý nenájde `storage.json`, alebo staršia verzia, sa zastaví namiesto štartu s prázdnou databázou. Druhý presun čaká, kým
  všetky súbory poslednej starej kópie nebudú mať iné názvy (`storage_old_copy_not_aside`). Každý štart DENIS to skúsi znova a
  log povie, čo prekáža. Ak bola stará kópia na disku, ktorý je nenávratne stratený, vytvorte na ceste, kde bol, prázdny
  priečinok a spustite `denis storage remove-old-copy`.
* **Disk tam nie je.** DENIS sa nespustí (`storage_not_mounted`) a na systémový disk nič nezapíše. Pripojte disk a spustite
  znova. Ak je disk stratený, obnovte zálohu, alebo spustite `denis storage use-old-copy`: v tej kópii chýba všetko zaznamenané
  od presunu. Bloky a karantény nastavené po tom čase jej nie sú známe: skontrolujte ich na zariadeniach. Ak boli údaje pri
  použití starej kópie na inom disku v systémovom priečinku, to, čo tam bolo, sa ponechá ako nová stará kópia.
* **Disk zmizne, kým DENIS beží.** DENIS kontroluje disk s údajmi každú minútu. Keď je preč (tri kontroly po sebe, 5 sekúnd od
  seba, alebo žiadna odpoveď), DENIS zapíše do logu chybu s kódom `storage_lost`, pošle jednu správu na každý povolený
  notifikačný kanál a skončí s chybou, aby sa na systémový disk namiesto neho nič nezapísalo. Správa je len najlepšia snaha:
  posiela sa z nastavení, ktoré DENIS drží v pamäti, má 10 sekúnd a neopakuje sa. Ignoruje minimálne skóre kanála, jeho politiku
  a režim údržby. Zmena kanálov sa preň prejaví do minúty. Od straty po koniec to trvá menej než dve minúty, menej než tri, keď
  disk visí. Správca služby, ktorý DENIS reštartuje, dostáva `storage_not_mounted`, kým sa disk nevráti. Auditná položka
  nevznikne, lebo auditný záznam je na tom disku. Agent (`denis agent`) sa zastaví rovnako bez vlastnej správy; jeho master
  nahlási, že stíchol.
* **Disk sa za behu DENIS zmenil na len na čítanie.** DENIS pokračuje, ale nič nevie uložiť; Stav to povie
  (`storage_read_only`).
* **Návrat na verziu pred 4.10.0.** Najprv presuňte údaje domov. Staršia verzia nevie čítať `storage.json`; zastaví sa na
  textovom súbore.
* **PostgreSQL.** Databáza je na svojom serveri, takže údaje nemožno presunúť preč (`storage_database_external`). Údaje
  presunuté pred prechodom na PostgreSQL sa dajú vrátiť domov; zadajte `--database-url` a zastavte každý uzol, ktorý priečinok
  používa.
* **Nepresúva sa:** databáza, ktorá nie je priamo v dátovom priečinku (`storage_database_elsewhere`), súbory, ktoré uchovala
  obnova (`*.before-restore-*`), a čokoľvek, čo DENIS nevytvoril. Odkazy v dátovom priečinku sa odmietajú
  (`storage_source_not_plain`). Po presune z iného disku sú takéto súbory v priečinku starej kópie a zmažú sa s ňou.

### Úložisko v konzole: Nastavenia, Dáta, Úložisko a disky

Administrátor celej inštalácie prihlásený do jej hlavnej konzoly (nie API tokenom, nie cez MSP, nie konzolou tenanta) vidí
kartu **Úložisko a disky** v Nastavenia, Dáta (adresa `#settings/storage`; nájde ju aj vyhľadávanie v Nastaveniach). Ukazuje
pre údaje a pre zálohy, kde sú, disk (súborový systém, voľné miesto), veľkosť, ktorú DENIS zaberá, problémy, požadovaný presun,
ako sa skončil posledný presun, staré kópie, miesta, kde sa zálohy ukladali predtým, a ostatné disky počítača. Veľkosť alebo
počet, ktoré DENIS nevie prečítať, sa ukazujú ako *neznáme*, nikdy ako žiadne.

* **Skontrolovať** (v každom dialógu) spustí tie isté kontroly ako zmena a nič nemení.
* **Presun dát na iný disk** a **Presun dát späť na systémový disk** (Experimentálne) žiadajú napísanú frázu, ktorú
  dialóg ukáže, a vaše heslo (účet s jednotným prihlásením alebo len s passkey potrebuje namiesto toho prihlásenie z
  posledných 10 minút). DENIS sa reštartuje a skopíruje údaje; stránka čaká a povie, ako sa to skončilo. **Zrušiť presun**
  zruší presun, ktorý sa nezačal. **Odstránenie starých kópií** ich natrvalo zmaže.
* **Ukladanie záloh na iný disk** a **Ukladanie záloh opäť k dátam** účinkujú hneď.
* Najprv pripravte disk (ďalšia časť); keď nie je uvedený použiteľný disk, karta menuje príkaz inštalátora.

V Nastavenia, Dáta, Zálohy je záloha zo skoršieho miesta označená a zoznam povie, keď sa miesto nedá prečítať. Varovania Stavu
o diskoch majú tlačidlo, ktoré kartu otvorí.

### Príprava disku: `install.sh --storage` (4.10.0)

DENIS ani jeho inštalátor disk neformátujú, nepartitionujú ani nepripájajú. To je vaša časť, raz:

1. Vytvorte na disku súborový systém (napríklad ext4 alebo xfs) a priečinok, kde bude pripojený: `sudo mkdir -p /mnt/disk2`.
2. Pridajte ho do `/etc/fstab` podľa UUID (ukáže ho `lsblk -f`) s `nofail`, aby počítač nabehol aj bez disku:
   `UUID=<uuid> /mnt/disk2 ext4 defaults,nofail,x-systemd.device-timeout=30s 0 2`
3. `sudo systemctl daemon-reload && sudo mount /mnt/disk2`, potom `findmnt /mnt/disk2` musí ukázať disk.
4. S [inštalátorom](deployment.md) 4.10.0 alebo novším: `sudo bash install.sh --storage /mnt/disk2/denis`

Krok 4 vytvorí priečinok, dá ho používateľovi `denis` (mód 700) a pri systemd dovolí službe tam zapisovať drop-inom
`/etc/systemd/system/denis.service.d/storage.conf`. Ak DENIS beží, reštartuje sa. Kde je nainštalovaný DENIS 4.10.0 alebo
novší, nič sa nesťahuje ani neaktualizuje; starší DENIS alebo počítač bez neho dostane inštaláciu alebo aktualizáciu ako
obvykle. Žiadne údaje sa nepresúvajú: inštalátor vypíše príkazy ďalšieho kroku. `--dry-run` len kontroluje. Pre druhý disk ho
spustite znova; neskoršie aktualizácie drop-in zachovajú.

* **Ktorý priečinok.** Úplná cesta na pripojenom disku, ktorý nie je systémovým. Vytvorí sa len posledný priečinok cesty. Ak
  zadáte samotný bod pripojenia, DENIS v ňom dostane priečinok `denis`. Každý priečinok nad ním musí patriť rootovi, smie doň
  zapisovať len root a musí pustiť ostatných (mód 755). Odmieta sa: odkaz kdekoľvek v ceste, priečinky systému, `/home`, `/tmp`
  a `/run` (služba ich nevidí tak ako vy), úvodzovky, `\`, `%`, `$` a spätné apostrofy v ceste a priečinok s cudzími súbormi.
  Medzera v ceste je možná.
* **Ak disk pri štarte počítača nie je.** Služba počká na pripojenie a potom sa aj tak spustí: bez disku záloh DENIS beží a
  zlyhávajú len zálohy; bez disku údajov sa DENIS sám odmietne a log povie prečo. Po pripojení disku spustite
  `sudo systemctl reset-failed denis; sudo systemctl restart denis`, aby doň služba mohla zapisovať.
* **Ručne** (inštalácia bez inštalátora): `sudo install -d -o denis -g denis -m 700 /mnt/disk2/denis` a
  `sudo systemctl edit denis` s `[Service]` a `ReadWritePaths=-/mnt/disk2/denis`, potom reštart.
* **OpenRC (Alpine), `--no-service`:** stačí priečinok. **Docker:** pozri [Docker](docker.md#údaje-alebo-zálohy-na-inom-disku).
* **Odinštalovanie.** `--uninstall` ponechá všetko. `--uninstall --purge` zmaže `/var/lib/denis` s kľúčom a **nechá a
  vymenuje**, čo je na iných diskoch, a vlastný systémový priečinok (`DENIS_DATA_DIR` v `/etc/denis/env`). Priečinky DENIS tam
  zmaže len `--uninstall --purge --purge-storage` (`denis-data`, `denis-backups` a staré kópie, žiadny iný súbor). Ak niektorý z
  diskov nie je pripojený, alebo priečinok nepatrí tejto inštalácii, zastaví sa skôr, než sa čokoľvek odstráni.
* **Staršia verzia.** Inštalátor odmietne `--version` pred 4.10.0, kým sú údaje na inom disku: najprv presuňte údaje domov.

Ako sme si istí: kroky inštalátora sa testovali s náhradami systémových príkazov. Ako sa systemd správa s diskom, ktorý pri
štarte chýba alebo je pomalý, je najlepší odhad, kým sa to neskontroluje na skutočnom hardvéri.

### Zálohy na inom disku (4.10.0, experimentálny)

Zálohy môžu ísť na vlastný disk; údaje zostanú, kde sú, a DENIS beží ďalej:

```bash
denis storage backups --to /mnt/disk2/denis   # DENIS makes /mnt/disk2/denis/denis-backups (also: Settings, Data, Storage and disks)
denis storage backups --to home               # new backups go to the data's own folder again
denis storage status                          # the place in use, and the places used before
```

Je to experimentálne, pretože sa to ešte neskontrolovalo na skutočnom hardvéri s druhým diskom. Pravidlá pre priečinok sú tie
isté ako pri presune údajov (pripojený, prázdny, vlastnený používateľom, pod ktorým beží DENIS, mód 700, miestny súborový
systém, nie systémový disk). Aj tu najprv pripravte disk (`sudo bash install.sh --storage /mnt/disk2/denis`, časť vyššie); bez
toho balíková služba systemd nemusí smieť tam zapisovať: každá záloha zlyhá a Stav to povie.

* **Čo tam ide.** Každá záloha vytvorená od tej chvíle, ručne alebo podľa rozvrhu: vlastná záloha inštalácie (SQLite alebo dump
  PostgreSQL), zálohy každého tenanta (`denis-backups/of-tenants/<tenant>/`) a na MSP zálohy, ktoré nahrávajú zákazníci a agenti
  (`denis-backups/from-agents/<agent>/`). `denis backup <file>` zapisuje do súboru, ktorý uvediete, ako predtým.
* **Čo zostáva.** Kópie pred aktualizáciou alebo migráciou (`denis-before-…`) zostávajú v priečinku `backups` pri údajoch: návrat
  na predchádzajúcu verziu musí fungovať aj bez druhého disku. Existujúce zálohy sa nekopírujú ani nemažú. Konzola ich stále
  vypisuje, sťahuje a maže. Rozvrh počíta a odstraňuje len to, čo je na práve používanom mieste, takže zálohy zo skoršieho miesta
  zostanú, kým ich nezmaže človek. Prvá naplánovaná záloha na novom mieste sa urobí pri ďalšej kontrole, do asi 15 minút. Limit
  nahraných záloh počíta len používané miesto.
* **Disk tam nie je, alebo sa zmenil na len na čítanie.** DENIS sa spustí a sleduje sieť ako predtým. Žiadna záloha sa neurobí a
  **žiadna sa nezapíše inam**; pod prázdnym priečinkom pripojenia sa nič nevytvorí. *Zálohovať teraz* odpovie
  `backup_place_unavailable`, naplánovaná záloha sa ohlási ako neúspešná a skúsi každých 15 minút, nahratie sa odmietne s
  `503`, auditný záznam dostane `backup.failed` a Stav varuje (`backup_place_unavailable`). Zoznam ukazuje, čo je na miestach,
  ktoré sa dajú prečítať. Pripojte disk, alebo zmeňte miesto; ani jedno nepotrebuje reštart.
* **Obnova.** `denis restore <file>` prijme ľubovoľný súbor zálohy z ľubovoľného disku a miesto záloh nepotrebuje.
* **Na tom istom disku ako údaje.** Ak sa údaje presunuli na iný disk, `--to home` znamená priečinok `backups` pri údajoch na tom
  disku. Príkaz to povie, keď je zvolený priečinok na tom istom disku ako presunuté údaje: taká záloha disk neprežije.
* **Dva uzly (PostgreSQL).** Miesto patrí jednému počítaču. Príkaz spustite na každom uzle.
* **Návrat na verziu pred 4.10.0.** Staršia verzia `storage.json` nečíta: zálohy zapisuje opäť do vlastného priečinka údajov a tie
  na druhom disku nevypisuje.

## Prezeranie databázy bez zachytávania: `denis serve`

```bash
denis serve --db copy.db --listen 127.0.0.1:8080
```

Konzola nad existujúcou databázou **bez zachytávania, preverovania a detekcie**: na kontrolu zálohy, prezeranie údajov na inom
počítači, školenia a ukážky. Čítanie a úpravy registra fungujú; živé objavovanie nie.

## Demo údaje a čistý štart (vymazanie všetkých údajov)

**Nastavenia → Dáta → Demo údaje a obnovenie** (administrátori) má tri tlačidlá:

* **Načítať demo údaje**: fiktívna firma, aby ste si mohli prejsť každú obrazovku. Označené ako demo; kolektor a detektory ich
  ignorujú; banner hovorí, že sú načítané. (API: `POST /api/demo`; príkazový riadok: `denis demo load`.)
* **Odstrániť demo údaje**: zmaže len demo záznamy. (`DELETE /api/demo`; `denis demo remove`.)

  Načítanie dema na konzole, ktorá už drží skutočné údaje, je bezpečné a odstránenie vezme len to, čo pridalo:

  * **Prepínače**: tri demo switche sa pridajú len vtedy, keď je zoznam switchov prázdny. Konzola so switchmi si ponechá zoznam,
    SNMP komunity a topológiu presne, ako boli (potom nemá demo topológiu switchov). Odstránenie vyberie presne tri demo switche
    a ich topológiu; medzitým pridaný switch zostane. Demo switche
    majú aj týždeň vymyslených údajov o portoch pre [zdravie portov](switches.md) (4.10.1); zostávajú vypnuté, takže sa nič
    nečíta a nevzniká žiadne oznámenie. Odstránia sa so switchmi.
  * **Sieťové prihlásenia a plánované zariadenia** (4.10.1): niekoľko vymyslených [relácií RADIUS](radius-accounting.md) demo
    počítačov (prijímač zostane vypnutý) a tri [plánované zariadenia](asset-management.md) na demo lokalitách. Oboje sa
    odstráni s demo lokalitami.
  * **Upozornenia o vzdialenom prístupe** (4.10.0 „Rozpoznané podľa“): jeden nástroj rozpoznaný podľa obsahu spojenia a jeden iba
    podľa portu, čo je odhad.
  * **História postoja**: šesťdesiat dní demo histórie sa zapíše len pre dni, ktoré ešte vzorku nemajú; deň so skutočnou vzorkou
    si ju ponechá (pridajú sa len riadky vlastných demo lokalít). Kým je demo načítané, denná vzorka počíta demo zariadenia len v
    riadkoch demo lokalít; riadok „všetky lokality“ počíta skutočné zariadenia (na konzole, kde je len demo, počíta demo).
    Odstránenie vezme len demo riadky, aj za dni, keď bolo demo načítané.
  * **Reporty a prehľad súladu**: keď sú prítomné skutočné zariadenia, demo zariadenia, ich lokality a upozornenia sa vynechajú.
    Na konzole, kde je len demo, report ukazuje demo, navrchu hovorí „Demo data.“ a jeho názov sa končí „(demo data)“.
  * Dve demo lokality sa nepočítajú v riadku „Hlásenia agentov“ na stránke Stav.
  * **Prevádzka**: demo naplní [stránku Prevádzka](traffic.md) a sekciu Prevádzka svojich zariadení (asi dvesto riadkov spojení,
    vzťahy, ktoré tvoria, a vyhľadané mená za posledných päť dní pre notebooky, súborový a ERP server, kameru, tlačiareň a
    firewall). Vonkajšie adresy sú dokumentačné rozsahy (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`) a mená sa končia
    `.example`, takže sa nič nevyhľadáva ani neposiela; riadky sa zapisujú len do databázy a detektory ich nevidia, takže
    nevyvolávajú upozornenia. Patria demo zariadeniam a **Odstrániť demo údaje** zmaže presne tieto riadky (riadky spojení dema
    podľa zariadenia, vzťahy a mená so zariadením); riadky skutočných zariadení zostávajú.

  Ak sa odstránenie zastaví v polovici (chyba databázy), demo sa stále ukazuje ako načítané; stlačte **Odstrániť demo údaje**
  znova a dokončí sa: každý krok vezme len to, čo tam ešte je.
* **Vymazať všetky údaje**: keď ste skončili so skúmaním, alebo prechádzate zo skúšky na skutočnú sieť. Zmaže **každé zariadenie,
  úpravu, upozornenie, základný profil, komunikačný záznam, vzorku trendu a vzdialenú lokalitu** a (od 4.6.2) importované riadky
  z adresára, cloudu a skenerov, testy spojení, históriu zlúčených zariadení a cache vyhľadávaní adries a (od 4.10.1) riadky, ktoré zariadenia poslali na vstup syslogu, hodinové počty zachytávania a to, čo sa našlo pre plánované zariadenia; zabudne naučené (vrátane
  známych DHCP, DHCPv6 a router advertisement serverov, sweeperov, dvojíc adries a vlastných učiacich hodín pravidiel) a začne
  **nové obdobie učenia**. Ponechá používateľské účty a spôsoby prihlásenia (passkeys, API tokeny), notifikačné kanály, branding, nastavenia pravidiel, zóny a politiky, zoznamy hrozieb, plánované zariadenia, ktoré ste zadali,
kontroly služieb a ich výsledky, záznam vynucovacích akcií, denník rozhodnutí, tokeny agentov a **auditný záznam** (ktorý zaznamená, že vymazanie prebehlo a kto ho urobil). Na
  potvrdenie musíte napísať `ERASE ALL DATA`. **Nedá sa vrátiť: najprv urobte zálohu.** (`POST /api/data/erase` s
  `{"confirm": "ERASE ALL DATA"}`; so zastaveným DENIS `denis erase --yes`, ktorý tiež zabudne naučené. Od 4.6.1 `denis erase`
  odmietne, kým na tej databáze beží DENIS, a od 4.10.1 aj vtedy, keď na `--db` žiadna databáza nie je, a na inštalácii
  PostgreSQL, kde to robí konzola.)

**Jeden DENIS na databázu (4.6.1).** `denis run` na SQLite a `denis agent` držia zámok po celý čas behu: `denis-run.lock` v
dátovom priečinku a `<database>.run.lock` vedľa súboru databázy. Druhý `denis run` na tom istom dátovom priečinku alebo tom
istom súbore databázy sa hneď zastaví s „another DENIS process is already running on this data“ a nič nezmení. Zámok je zámok
operačného systému na otvorenom súbore, takže zmizne, keď sa proces akokoľvek skončí (aj pádom alebo výpadkom napájania);
súbory zostávajú a použijú sa znova. Na súborovom systéme, ktorý zamykať nevie (niektoré sieťové zdieľania), DENIS zapíše
varovanie a spustí sa bez kontroly; príkazy, ktoré potrebujú zastavený DENIS (`denis erase`, `denis demo`, `denis tenant remove` a
z `denis secrets`: `migrate`, `downgrade-envelope`, `rotate-master` a `undo-v77`), tam od 4.11.0 odmietnu („cannot tell whether DENIS is
running on this database“), lebo nič nehovorí, či beží. Je to zámer: zastavte DENIS, presuňte celý dátový priečinok na disk, ktorý
zámky súborov poskytuje (lokálny), a príkaz spustite tam. PostgreSQL dvojica takýto zámok neberie (jej uzly môžu zdieľať priečinok; rozhoduje zámok
vedúceho v databáze). Ak DENIS nevie nastaviť signály na zastavenie (SIGTERM, Ctrl-C), log to povie a beží ďalej; pred 4.6.1
to vyzeralo ako čisté zastavenie hneď po štarte.

## Retencia

Každá tabuľka databázy má jedno deklarované pravidlo, ako dlho sa jej riadky uchovávajú (4.6.2): *Nastavenia → Dáta →
Retencia dát → Čo sa uchováva a ako dlho* ich vypisuje, `GET /api/retention` ich vracia ako `tables[]` a zhrnutie je v
[Nasadení](deployment.md#dáta-zálohy-a-retencia). Auditný záznam, história segmentácie a zlúčenia zariadení sa uchovávajú
navždy: zatiaľ ich nič nemaže. Z testov spojení sa uchováva najnovších 200.

*Nastavenia → Dáta → Retencia dát* (administrátori) nastavuje, ako dlho sa uchovávajú udalosti, upozornenia a vzorky trendov (1
až 1095 dní), kým ich DENIS sám zmaže, do hodiny, bez reštartu. Kým tam nie je uložená hodnota, platí prepínač
`--retention-days` (predvolene 90). Register zariadení, základné profily, prijaté riziká a auditný záznam retencia neovplyvňuje;
uložené reporty si ponechávajú najnovšie, plánované podľa počtu v rozvrhu a ručne vytvorené 500, ak administrátor nezvolí iný
počet (4.6.2, *Reporty*; pred 4.7.0 to bolo 50). Tá istá stránka nastavuje, ako dlho sa uchováva **rozhodovací záznam** (kto,
kedy a prečo potvrdil, vyriešil alebo znova otvoril ktoré upozornenie alebo incident): predvolene 1095 dní (3 roky), 90 až 3650
dní, alebo 0 pre navždy. Je nezávislý od obdobia vyššie, takže rozhodnutie sa dá prečítať aj po zmazaní upozornenia. Riadky
rozhodovacieho záznamu nič iné neodstraňuje: ani zmazanie či zlúčenie zariadenia, ani *Vymazať všetky údaje* (riadky okrem
používateľského mena a poznámky, ktorú človek napísal, neobsahujú osobné údaje).

Upozornenie patriace incidentu, ktorý ešte nikto nevyriešil, a ten incident sa uchovávajú až rok nad obdobie, aby pomalé
vyšetrovanie neprišlo o doklady; po tom roku idú ako všetko ostatné. Platí to na SQLite a od 4.5 aj na PostgreSQL (predtým ich
PostgreSQL mazal v termíne obdobia). Každé hodinové orezanie je samostatný krok: ten, ktorý zlyhá (napríklad časový limit
príkazu pri veľkom prvom orezaní na PostgreSQL), sa zapíše do logu ako „pruning ... failed“ a ostatné bežia ďalej; skúsi sa
ďalšiu hodinu. Na PostgreSQL mazania bežia po dávkach 2 000 riadkov, ako na SQLite.

Evidencia prijatých hlásení agentov (4.5.4) si drží vlastných 7 dní, nech je obdobie vyššie nastavené akokoľvek; na lokalitu
najviac 2 000 riadkov hlásení uplatnených celých a najviac 20 000 ostatných (od 4.6.0: uplatnené riadky už nevytláčajú medzery)
([Medzery v tom, čo vzdialená lokalita nahlásila](#medzery-v-tom-čo-vzdialená-lokalita-nahlásila)).

História zdravia portov switchov (4.6.0: vzorky prevádzky a chýb každého portu a záznam každého čítania switcha) má vlastné
obdobie: predvolene 8 dní, 1 až 30, orezáva sa každú hodinu po dávkach. Nastavuje sa v *Retencia dát* v konzole alebo cez
`port_history_days` v `PUT /api/retention`. Ručne uložená hodnota mimo 1 až 30 sa číta ako 8. Riadok nastavenia, ktorý sa nedá
prečítať, v tú hodinu nič neoreže. Otvorené stavy (sledovaná linka, ktorá je dole) sa podľa veku nikdy neorezávajú. Pri 50
switchoch so 48 portami čítaných každých 5 minút je 8 dní asi 200 až 400 MB (najlepší odhad, zatiaľ nezmerané); pozri
[Switche](switches.md#história-a-jej-veľkosť).

### Miesto pre záznamy o spojeniach

*Nastavenia → Dáta → Miesto pre záznamy spojení* (4.9.0, administrátori celej inštalácie) obmedzuje miesto na disku, ktoré
smú zabrať záznamy o spojeniach: [riadky spojení](#riadky-spojení) (`connection_lines`, 4.9.0), vzťahy (`edges`) a vyhľadané
mená (`dns_names`), ktoré ukazuje stránka [Prevádzka](traffic.md) a okno každého zariadenia. Keď zaberajú viac než limit, DENIS
maže najstaršie záznamy, kým nezaberajú menej než 90 % limitu: **najprv najstaršie riadky spojení** (podľa začiatku), a vzťahy a
mená (podľa času posledného videnia), len keď neostala žiadny riadok, ktorý možno zmazať, takže na „toto zariadenie komunikovalo
s tou adresou“ sa dá odpovedať aj po zmiznutí riadkov. Obdobie retencie údajov vyššie stále platí: maže ten limit, ktorý sa
dosiahne skôr. Netýka sa to priemyselných konverzácií (držia sa so zariadením), základných profilov ani upozornení.

* **Hodnota.** 1 až 2 000 GB (1 GB = 10^9 bajtov). Predvolene menšie z 10 GB a 10 % disku s databázou (10 GB na PostgreSQL,
  ktorého disk DENIS nevidí). Uloženie, ktoré limit **zvyšuje** (alebo prvé uloženie), sa odmietne
  (`record_space_above_free`), keď je limit nad 85 % toho, čo záznamy teraz zaberajú, plus voľné miesto toho disku, takže
  záznamy nikdy nezaberú posledný zvyšok disku; na PostgreSQL sa kontroluje len rozsah. Uloženie, ktoré limit zachováva alebo
  znižuje, sa voči disku nekontroluje, takže na plnom disku sa prepínač *Zaznamenávať každé spojenie* dá stále vypnúť a limit
  znížiť.
* **Inštalácia povýšená z verzie bez tohto nastavenia len varuje.** Prvý priechod po aktualizácii zapíše predvolenú hodnotu s
  režimom `warn`, keď databáza už obsahuje záznam alebo upozornenie staršie než deň: Stav ukáže poznámku a od 90 % limitu
  varovanie a pre miesto sa nič nezmaže, kým administrátor nepotvrdí nastavenie tlačidlom *Vymazať najstaršie, keď je plné*;
  *Uložiť* ponechá režim, ktorý karta ukazuje, a mazanie nepotvrdzuje. Nová inštalácia začína s `delete`.
* **Kedy beží.** Každú hodinu po časových orezaniach a skôr, keď vyprázdnenie hrán od posledného priechodu zapísalo 100 000
  riadkov, alebo 1 000 000 riadkov spojení, na tej istej úlohe na pozadí ako hodinové orezania (nikdy na ceste zachytávania).
  Maže po dávkach najviac 2 000 riadkov, každá dávka je jedna krátka transakcia s pauzou 15 ms po nej, najviac 2 500 dávok riadkov
  a 200 dávok vzťahov a mien na priechod; zvyšok čaká na ďalší priechod. Riadky zmazaného zariadenia maže priechod v tých istých
  dávkach, nie mazanie samotného zariadenia (môžu ich byť milióny). Riadky zariadenia, ktoré sa **zlúčilo** do iného (dva záznamy
  jedného zariadenia), priechod v tých istých dávkach odovzdá zariadeniu, do ktorého sa zlúčilo, namiesto zmazania. Reštart v
  polovici nič nestratí: dávka sa zmaže celá alebo vôbec a ďalší priechod začne znova od najstarších.
* **Pre miesto sa nikdy nezmaže:** vzťah medzi zariadením a druhou stranou upozornenia, ktoré nie je potvrdené, alebo
  upozornenia patriaceho incidentu, ktorý nikto nevyriešil, a vyhľadané mená toho zariadenia pre tú adresu. Čiara spojenia toho
  zariadenia a druhej strany sa ponechá len vtedy, keď začala v rozmedzí 7 dní pred až 1 deň po takom upozornení (inak by jedna
  zhovorčivá dvojica s nepotvrdeným upozornením udržala milióny riadkov a limit by prestal niečo znamenať); Stav varuje
  (`record_space_protected`), keď ponechané riadky zaberajú viac než 20 % limitu. Keď sú samotné ponechané riadky nad cieľom
  priechodu (90 % limitu), mazanie vzťahov a mien by záznamy pod limit nedostalo, preto priechod kvôli tomu žiadne nezmaže:
  záznamy zostanú nad limitom, kým sa upozornenia nepotvrdia, incidenty nevyriešia, alebo časová retencia riadky neodstráni.
  Časová retencia ich všetky odstráni po skončení ich obdobia.
* **Disk.** Priechod zakaždým kontroluje voľné miesto disku databázy. Keď ho zapĺňa iný program, priestor pre záznamy sa s ním
  zmenšuje (85 % toho, čo zaberajú, plus voľné) a v režime `delete` odchádzajú najstaršie skôr; Stav to povie
  (`record_space_disk`). Na SQLite sa ako voľné počítajú aj bajty vnútri súboru databázy, ktoré nič nedržia (voľné stránky a
  nevyužitá časť stránok záznamov): mazanie ich tam necháva pre nové záznamy, kým voľné miesto disku zostáva rovnaké, takže
  priechod, ktorý raz zmazal, nemaže znova, keď sa nič nové nezapísalo. V režime `warn` sa nič nemaže a Stav varuje.
* **Hodiny.** Keď sa hodiny tohto počítača vrátili dozadu, záznamy napísané odvtedy by vyzerali ako najstaršie. DENIS to
  zistí zo záznamov: viac než 20 záznamov jedného druhu (vzťahy, vyhľadané mená, riadky spojení) a viac než jeden z 20
  z nich nesie čas viac než 10 minút po hodinách. Potom sa pre miesto nič nemaže, kým hodiny nedobehnú, a Stav to povie
  (`record_space_clock`). Menší počet takých záznamov (zapísaných raz so zlými hodinami) priechod
  nezastaví: zostanú a zmažú sa najstaršie z ostatných. Vzťah alebo meno, ktoré hlási agent s rýchlymi hodinami,
  sa uloží s časom tohto počítača.
* **Ako sa meria.** Na SQLite stránky vzťahov a mien a ich indexov (tabuľka `dbstat` SQLite), čítané cez vlastné spojenie, aby
  zápisy zachytávania nečakali, kým sa prechádza každá stránka. Riadky spojení sa merajú rovnako, kým majú pod asi 256 MB; nad
  tým sa **odhadujú** (riadky spočítané pri poslednom presnom meraní, plus zapísané odvtedy, mínus zmazané priechodom odvtedy,
  krát bajty, ktoré vtedy riadok zaberala; presné meranie sa opakuje raz denne) a údaj to povie. Priechod nikdy nemaže na
  základe odhadu: keď je odhad nad limitom, riadky sa najprv presne zmerajú a o mazaní rozhoduje len ten údaj. Zmazané záznamy
  uvoľňujú stránky vnútri databázy, ktoré nové záznamy využijú; súbor sa nezmenšuje (`VACUUM` so zastaveným DENIS vráti miesto
  disku). Na PostgreSQL `pg_total_relation_size` troch tabuliek v schéme tenanta vrátane indexov; zmazané riadky sa počítajú,
  kým neprebehne autovacuum, s čím ráta 90 % cieľ.
* **Stav** ukazuje riadok *Miesto pre záznamy spojení* v *Práca na pozadí* (využité z limitu, najstarší záznam, posledné
  mazanie pre miesto) a vyššie uvedené poznámky. `GET /api/retention/connection-records` vracia tie isté údaje; `PUT` nastaví
  hodnotu ([API](api.md)). Pri limitoch vzťahov a mien na zariadenie (512 vzťahov a 1 024 mien) sa predvolená hodnota nimi len
  zriedka dosiahne; zapĺňajú ju riadky spojení.

### Riadky spojení

Od 4.9.0 DENIS zaznamenáva **riadok spojenia**: jeden uložený riadok na úsek aktivity zariadenia s jednou vzdialenou službou
(zariadenie, druhá strana, transport, port služby, začiatok, trvanie, bajty a pakety, protokol prečítaný z obsahu). Úsek sa
skončí po 60 sekundách ticha svojej služby a po hodine sa rozreže (ďalší riadok povie, že pokračuje). Riadky sa robia z
desaťsekundových okien tokov, ktoré analýza už má, po zachytení. Jediná vec, ktorú zachytávanie pre ne pridáva, je poznámka o
**zdrojovom porte**: pre prvý paket každého zariadenia, druhej strany, transportu a portu služby v okne port na strane klienta
(vlastný port zariadenia, keď spojenie otvorilo ono, port druhej strany, keď ho otvorila druhá strana). Čiara vezme zdrojový
port svojho prvého paketu a nesie poznámku *možné ďalšie zdrojové porty*, lebo neskoršie pakety sa neporovnávajú
(zdokumentované). Poznámka sa robí, len kým sa riadky zaznamenávajú, nestojí nič pre ostatné pakety a nemení nič iné, čo
zachytávanie zaznamenáva. Riadky zapísané pred zavedením tejto poznámky, riadky prevádzky medzi dvoma zariadeniami a riadky od
agentov nemajú zdrojový port. Smer riadka je známy len pre prevádzku medzi dvoma zariadeniami (potvrdený, keď bol videný
handshake). Stránka [Prevádzka](traffic.md) ich vypisuje (*Pripojenia*).

* **Len kým nastavenie miesta maže najstaršie.** Riadky sa zaznamenávajú len kým je *Miesto pre záznamy o spojeniach* v režime
  `delete` a jeho prepínač *Zaznamenávať každé spojenie* zapnutý (predvolene). Inštalácia povýšená z verzie bez nastavenia,
  ktorá len varuje, **žiadne** riadky nezaznamenáva, kým administrátor nastavenie nepotvrdí, takže si disk nezaplní; Stav to
  povie (`connection_lines_not_confirmed`).
* **Zachytávanie ani upozornenia na ne nikdy nečakajú.** Analýza odovzdá záznamy každého okna do frontu najviac 131 072
  položiek a pokračuje; zapisovač na pozadí ich zapisuje každé 2 sekundy v krátkych transakciách (500 riadkov na
  transakciu). Keď je front plný, odchádza jeho **najstaršia** položka, takže zoznam vždy siaha po prítomnosť a medzera je
  jeden úsek minulosti. Najviac *n* nových riadkov za sekundu sa prijme (`lines_per_second`, predvolene 2 000, 100 až 50 000); čo
  je nad tým, sa počíta ako stratené. Čiara stále otvorená 30 sekúnd po začiatku sa zapíše otvorená a raz sa aktualizuje, keď
  skončí. Keď sa DENIS zastaví, zapíše sa, čo je ešte vo fronte, a otvorený riadok sa zapíše otvorený a zostane otvorený
  (jej koniec sa nevidel); tento posledný zápis má 3 sekundy a čo dovtedy nestihne, počíta sa ako stratené (`shutdown`).
* **Každá strata sa počíta s dôvodom a časom:** `queue_full`, `rate`, `write_failed` (transakcia, ktorá zlyhala, sa
  neopakuje), `device_unknown` (zariadenie ešte neuložené, ktoré nedostane ani vzťah), `window_dropped` (okno tokov, ktoré
  analýza nikdy neposúdila), `shutdown` (DENIS sa zastavil pred koncom posledného zápisu), `paused` (záznamy, ktoré prišli
  počas pauzy zapisovača). Uchovávajú sa na minútu a dôvod (`connection_line_loss`), takže odpoveď Prevádzky hovorí, kde
  záznamy chýbajú (`lost`). Stratu zapíše ďalší beh zapisovača (asi do 2 sekúnd), aj keď po nej žiadny záznam nenasleduje.
  Po troch zlyhaných behoch zapisovača za sebou sa zaznamenávanie pozastaví na päť minút (`connection_lines_paused`), a tak
  to urobí aj, skôr než zapíše, kým má disk databázy SQLite menej než 1 GiB voľného; záznamy tých minút sa počítajú ako stratené `paused`.
* **Čo počítadlá počítajú.** `offered` počíta **záznamy okien** odovzdané do frontu (jeden na zariadenie, službu a
  desaťsekundové okno; nie riadky a nie značky konca okna, ktoré front tiež nesie). Každý buď začne riadok (`started`, čo
  počíta aj riadok, ktorý pokračuje za riadok rozrezaný po hodine), vloží sa do už otvoreného riadka (`merged`), je nad limitom rýchlosti
  (`rate`), zahodí sa z plného frontu (`queue_full`), alebo ešte čaká vo fronte, takže
  `offered = started + merged + rate + queue_full + queued`. `written` počíta vložené riadky (riadok
  otvorený na viac okien je jeden riadok); `device_unknown` a `window_dropped` sú záznamy, ktoré do frontu nikdy nedorazili.
* **Stav** ukazuje riadok *Riadky spojení* (zapísané, front, otvorené riadky, stratené za poslednú hodinu a od štartu podľa
  dôvodu, posledná strata) a varovanie `connection_lines_lost`, keď sa za poslednú hodinu stratili záznamy; `/metrics` má
  `denis_connection_lines_offered_total` (záznamy okien, ako `offered`), `denis_connection_lines_started_total`,
  `denis_connection_lines_merged_total`, `denis_connection_lines_written_total`,
  `denis_connection_lines_lost_total{reason}` a `denis_connection_lines_queue_items`.
* **Veľkosť a zálohy.** Čiara zaberá na SQLite s dvoma indexmi asi 100 bajtov (merané na syntetických riadkoch): 1 000 nových
  spojení za sekundu je asi 0,36 GB za hodinu. Riadky sú v hlavnej databáze, ale **nie v jej zálohách**
  ([Zálohovanie a obnova](#zálohovanie-a-obnova)): obnova ich začne prázdne. Uchovávajú sa po všeobecné obdobie retencie a skôr
  ich maže limit miesta, pred vzťahmi a menami.
* **Kto ich číta.** Tí istí ľudia ako stránku Prevádzka; nikdy API token. Riadky zariadenia sa mažú po zariadení (priechodom
  pre miesto). Zaznamenávanie zastavíte vypnutím *Zaznamenávať každé spojenie* (`PUT /api/retention/connection-records` s
  `"lines": false`); zaznamenané zostáva, kým to neodstráni retencia alebo limit miesta.
* **Karta v Nastaveniach.** *Nastavenia → Dáta → Riadky spojení* (administrátor celej inštalácie) má prepínač *Zaznamenávať
  každé spojenie*, pole *Najviac toľko nových záznamov za sekundu* (100 až 50 000) a jedno **Uložiť**. Nad nimi slovami
  hovorí, čo DENIS práve robí: *Zaznamenáva sa*, *Pozastavené* (po opakovaných chybách zápisu alebo kým je disk takmer plný, na päť minút) alebo *Vypnuté* s
  dôvodom (vypnuté, nastavenie miesta len varuje a ešte nie je potvrdené, alebo ešte nerozhodnuté). Nižšie sú počítadlá
  Stavu (zapísané, začaté, vložené do otvoreného riadka, čakajúce, ponúknuté, otvorené, stratené od štartu podľa dôvodu a za
  poslednú hodinu). Uložiť posiela limit a režim miesta tak, ako sú uložené, a nemení ich, s revíziou prečítaného nastavenia:
  keď ho medzitým uložil iný administrátor, uloženie sa odmietne (`record_space_changed`) a nič sa neprepíše; prečítajte
  kartu znova a uložte ešte raz. Strop, ktorý nie je celé číslo od 100 do 50 000 (prázdne, desatinné), sa ukáže pri poli a nič
  sa neodošle. Dve uloženia nikdy nenechajú zaznamenávanie v inom stave než uloženom: uloženie a prepnutie zaznamenávania po
  ňom sú pre tenanta jeden krok. Nedá sa použiť, kým nie je rozhodnuté o nastavení miesta. Karta tiež hovorí, že riadky sú v
  hlavnej databáze, počítajú sa do miesta pre záznamy o spojeniach a nie sú v zálohách.
* **Zmazanie všetkých naraz.** *Nastavenia → Dáta → Riadky spojení → Odstrániť všetky riadky spojení* (administrátor celej
  inštalácie; nikdy API token, nikdy cez kanál MSP) po potvrdení zmaže každý dovtedy zapísaný riadok a dovtedy spočítaný
  záznam stratených, **vrátane riadkov uchovaných pre upozornenia a incidenty** (je to výslovné zmazanie, nie limit miesta).
  [Záznamy už uchované s upozorneniami](alerting.md#spojenia-za-upozornením) zostávajú (4.10.0). Nedá sa vrátiť. Beží
  na pozadí po dávkach 2 000 s pauzou 15 ms, takže zaznamenávanie aj zachytávanie pokračujú; po skončení sa audituje ako
  `connection_lines.delete_all` s počtom riadkov a Stav znova ukáže miesto (samotná požiadavka sa audituje hneď,
  `connection_lines.delete_all.started`, takže zastavenie pred koncom o nej nechá záznam). Vzťahy a vyhľadané mená zostávajú.
  Hranica je daná pri začiatku: záznam stratených sa vymaže naraz, v tej istej transakcii, ktorá poznačí najnovší riadok,
  takže riadky zapísané a záznamy stratené počas behu zostávajú (aj počet pridaný k minúte, ktorá tam už bola). Požiadavka
  prerušená pred začatím mazania (prehliadač odišiel) neblokuje ďalšiu.

Ku zdravotným funkciám 4.6.0 patria ešte štyri obdobia. Každé je kľúčom uloženého nastavenia retencie, má vlastné hranice a
predvolenú hodnotu a číta sa samostatne: hodnota mimo rozsahu sa číta ako predvolená toho kľúča a nikdy nespôsobí, že iné sa
vráti na predvolenú. Predvolené sú najlepším odhadom, nemerané. Riadok nastavenia, ktorý sa nedá prečítať, v tom cykle nič
neoreže. **Všetkých päť sa dá nastaviť v *Retencia dát* v konzole a cez `PUT /api/retention` (administrátori); uloženie
zachová kľúče, ktoré nedostalo.**

| Kľúč | Čo uchováva | Rozsah | Predvolené |
|---|---|---|---|
| `port_history_days` | surové vzorky prevádzky a chýb portov switchov | 1 až 30 dní | 8 |
| `port_rollup_days` | hodinové údaje portov a switchov (dlhá história, až rok) | 30 až 400 dní | 90 |
| `check_history_days` | surové behy [kontrol služieb](service-checks.md) | 1 až 30 dní | 8 |
| `check_rollup_days` | hodinové údaje kontrol služieb | 30 až 800 dní | 400 |
| `config_history_days` | udalosti [zmien konfigurácie](config-changes.md) | 30 až 1 825 dní | 400 |

Surové vzorky portov sa mažú len pre hodiny, ktoré sa už zhrnuli (pozri [Switche](switches.md#história-a-jej-veľkosť)). Hodinové
tabuľky portov majú strop 5 000 000 riadkov a udalosti konfigurácie 100 000 riadkov, najstaršie odchádzajú prvé.

Bez časového limitu sa uchovávajú (zdokumentované, žiadne obdobie ich neorezáva): auditný záznam, záznam zlúčených zariadení
(mapuje staré id zlúčeného zariadenia na to, ktorým sa stalo), história zmien segmentácie a odvolané API tokeny, tokeny agentov
a push odbery. Rastú s tým, čo ľudia robia, nie s prevádzkou. Z výsledkov ručne spustených testov spojení sa uchováva
najnovších 200, najstaršie odchádzajú prvé.

## Záznam volaní MCP (4.8.0, experimentálny)

Keď sú zapnutí AI asistenti (MCP), každé volanie nástroja je riadok v
`<data directory>/tenants/<customer id>/mcp-calls/calls-<day>-<start>-<random>.jsonl` (`default` pri inštalácii bez
zákazníkov; priečinok mód 700, súbory mód 600). Nový súbor sa začína pri každom štarte DENIS, pri zmene dňa v UTC a pri 8 MiB.
Súbory sa mažú, keď sú staršie než retencia na karte (predvolene 90 dní, 7 až 730), a od najstarších, keď priečinok zákazníka
prekročí 256 MiB; každé zmazanie je auditný riadok `mcp.log_pruned`. Bežné zastavenie DENIS
zatvorí otvorený súbor s auditným riadkom `mcp.log_closed`; súbor, ktorý zanechal otvorený spadnutý proces, sa pri ďalšom
štarte skontroluje a zatvorí (`unclean: true`, keď bol jeho posledný riadok odrezaný).

**Súbory volaní nie sú v zálohe databázy** a obnova ich nevráti. Ak ich chcete uchovať, pridajte priečinok do zálohy súborov.
Ak sa do priečinka nedá zapísať (žiadne miesto, zlý vlastník alebo mód, na jeho mieste odkaz), volania nástrojov sa odmietajú
s `mcp_log_unavailable` a Stav to povie; nič iné v DENIS to neovplyvní. Podrobnosti:
[AI asistenti (MCP)](mcp.md#záznam-o-každom-volaní).

## Prijímač účtovania RADIUS (4.6.0, experimentálny)

Jediný prichádzajúci port UDP DENIS; predvolene vypnutý. Čo prijíma a prečo je bezpečné ho nechať vypnutý, je v
[Bezpečnosti](security.md#prijímač-účtovania-radius-460-experimentálny). Ako ho nastaviť na DENIS a na zariadeniach, je v
[Účtovaní RADIUS](radius-accounting.md).

* **Zapnutie.** Administrátor vymenuje zdroje (po jednej IP adrese a zdieľanom tajomstve aspoň 16 znakov, najviac 64
  zdrojov), zvolí adresu načúvania (napríklad adresu tohto počítača a port 1813) a zapne prijímač; to znova žiada heslo a
  audituje sa. Hneď (výrazne pod sekundu) log služby povie
  `RADIUS accounting: receiving on udp <address> from <n> source(s)`. Potom na zariadeniach nasmerujte tú adresu ako ďalší
  účtovací server. Váš firewall musí dovoliť UDP z uvedených zdrojov na tento port.
* **Keď adresu nevie otvoriť** (používa sa, nie je adresou tohto počítača, `0.0.0.0` bez výslovnej voľby), log raz povie
  `RADIUS accounting: cannot listen on udp ...` s dôvodom; DENIS beží ďalej a skúša to znova každých pár sekúnd.
* **Zmena zdroja alebo tajomstva** účinkuje hneď (výrazne pod sekundu): prijímač prestane prijímať, uloží a zodpovie už
  prijaté záznamy (najviac dve sekundy) a znova otvorí port s novým zoznamom. Záznamy poslané počas reštartu zariadenie pošle
  znova.
* **Vypnutie** nepotrebuje heslo; port sa zavrie hneď (výrazne pod sekundu), po uložení a zodpovedaní už prijatých záznamov.
  Už zaznamenané relácie zostávajú, zastarajú, keď nič nepríde, a po siedmich dňoch ticha samy skončia.
* **Retencia.** Skončené relácie sa uchovávajú `history_days` (predvolene 30, 1 až 365) vlastných nastavení prijímača a nad
  200 000 riadkov odchádzajú najstaršie skončené prvé; otvorené relácie sa nikdy neorezávajú. Robí to hodinový retenčný
  priechod (najviac 10 000 riadkov na priechod); riadok nastavenia, ktorý sa nedá prečítať, v tú hodinu nič nezmaže.
* **Po obnove** zdieľané tajomstvá v zálohe nie sú: zadajte každé znova, inak sa záznamy z toho zdroja nečítajú (zahadzujú a
  počítajú sa).
* **Vysoká dostupnosť:** úlohy spúšťa len vedúci uzol, preto počúva len on (najlepší odhad, že viac netreba: zariadenie musí
  posielať na adresu, ktorá nasleduje vedúceho; na dvojici netestované).
* **4.6.0: len hlavná inštalácia.**

## Monitorovanie samotného DENIS (Prometheus)

`GET /metrics` vystavuje počty a zdravie v textovom formáte Prometheus: zariadenia (spolu, online, podľa typu), otvorené
upozornenia podľa závažnosti, zistenia podľa závažnosti, zostávajúci čas učenia, vzdialené lokality a ako dávno každá hlásila,
zlyhávajúce exporty a notifikačné kanály, režim údržby, čas behu. Neobsahuje **žiadne názvy zariadení, adresy ani text
upozornení**. Naraz sa počíta jeden scrape: scrape, ktorý príde počas počítania iného, naň počká a dostane ten istý text.

Potrebuje to isté prihlásenie ako konzola. Počty sú za každú lokalitu, preto ich dostane len ten, kto smie čítať každú
lokalitu: osoba odopretá z lokality, alebo ňou vytvorený token, dostane `403`. Pre Prometheus vytvorte **API token s rolou čitateľ**
(*Používatelia* → API tokeny) ako účet, ktorý číta každú lokalitu, a dajte ho ako bearer token:

```yaml
scrape_configs:
  - job_name: denis
    scheme: https
    authorization:
      credentials: dnt_…            # the token, ideally from a file: credentials_file
    static_configs:
      - targets: ["denis.example.com"]
```

Užitočné upozornenia: `denis_channel_failing == 1` (notifikačný kanál je pokazený; označenie `channel` je názov kanála a od
4.6.2 označenie `channel_id` nesie jeho id ako v Nastaveniach), `denis_metrics_section_failed` (4.10.1: časť metrík,
ktorú pomenúva označenie `section`, sa nedala prečítať a v tomto zbere chýba), `denis_export_failing == 1` (označenie `export` hovorí ktorý: `openobserve` alebo `siem`),
`denis_site_last_report_age_seconds > 900` (vzdialená lokalita stíchla), `denis_alerts_unacknowledged{severity="high"} > 0`,
`denis_health_warnings > 0` (stránka Stav má čo povedať: od 4.6.2 počíta každé varovanie, ktoré stránka uvádza
administrátorovi každej lokality, vrátane RADIUS, kontrol služieb, stráženia konfigurácie, spojenia MSP, hlučných pravidiel a
aktualizácií; `denis_health_warnings_by_level{level="warning"}` počíta len tie, ktoré farbia odznak Stavu na červeno, a
`{level="advisory"}` upratovacie), `denis_channels_unreadable == 1` (od 4.6.2: uložené notifikačné kanály sa nedajú prečítať,
napríklad po obnove s iným tajným kľúčom, takže sa neposiela žiadne oznámenie; scrape pokračuje bez ukazovateľov kanálov),
`denis_backup_age_seconds > 172800` (dva dni bez zálohy), rastúci `denis_capture_dropped_packets` (zachytávanie nestíha).
Vystavené sú aj `denis_database_bytes` a `denis_disk_free_bytes`.

Ukazovatele a počítadlá pre stavy v ďalšej sekcii: `denis_capture_parser_panics`,
`denis_panics_caught_total{stage="capture_parse|capture_thread|flow_detection|new_asset_detection|detector_tick|agent_ingest"}`
(každá panika, ktorú DENIS zachytil a prežil; čokoľvek nad 0 je chyba na nahlásenie; počítadlá celého procesu ako toto nesú
hodnoty len na vlastnej konzole inštalácie; konzola tenanta ich vypisuje bez hodnoty), `denis_signal_buffer_saturated`,
`denis_clock_skewed_agents`, `denis_snmp_incomplete_switches`, `denis_notifications_dropped` a pre priemyselné dekodéry vrstvy
2 `denis_ot_sv_sampled_out_total` (rámce Sampled Values preskočené vzorkovaním jeden za sekundu) a
`denis_ot_l2_appid_refused_total` (riadiace bloky odmietnuté, lebo zariadenie už má najviac, koľko ich drží), a pre IP
fragmenty priemyselnej prevádzky `denis_ot_fragments_reassembled_total`,
`denis_ot_fragments_dropped_total{reason="timeout|limit|overlap|oversize|tiny|malformed|truncated"}`,
`denis_ot_fragments_duplicate_total` a `denis_ot_checksum_mismatch_total{reassembled="false|true"}` (priemyselné správy s
chybným kontrolným súčtom TCP/UDP, stále dekódované; pozri limity OT príručky). Od 4.6.2 aj `denis_industrial_decoding` (`1`,
kým vlastné zachytávanie tejto konzoly dekóduje priemyselné protokoly, `0`, kým je to vypnuté), `denis_new_asset_queue_depth`
(vyprázdnenia inventára čakajúce na detekciu nových zariadení; nad stropom si novšie ponechajú len svoje nové zariadenia) s
`denis_new_asset_queue_trimmed_total` (vyprázdnenia, ktorých iné signály sa zahodili, lebo detekcia nových zariadení bola
priveľmi pozadu). Od 4.7.0 je front obmedzený aj veľkosťou: `denis_new_asset_queue_bytes` (odhadované bajty čakajúcich
vyprázdnení; nad odhadovanými 64 MiB si novšie ponechajú len nové zariadenia, ako nad 512 vyprázdneniami; údaj je odhad, nie
tvrdý limit pamäte frontu), `denis_new_asset_queue_trimmed_by_bytes_total` (z orezaných vyprázdnení tie orezané pre veľkosť) a
`denis_new_asset_queue_dropped_total{kind="signals|signals_v6|identity"}` (záznamy, ktoré orezané vyprázdnenia zahodili). Aj
`denis_topology_ambiguous_mac_total` (hardvérová adresa videná na switchi neviazanom na lokalitu, ktorú zdieľajú zariadenia
dvoch a viac lokalít: nič sa k nej nepripojilo).

Pre switche, ktoré DENIS číta (4.6.0, zdravie portov): `denis_switch_read_fail_streak{switch="<id>"}`, neúspešné pokusy po sebe
prečítať switch z tohto servera (hovorí, že tento server nedostal odpoveď, nie že switch je dole; jedna vzorka na switch v
zozname), a `denis_switch_read_lag_seconds{switch="<id>"}`, o koľko neskoro sa najnovšie naplánované čítanie switcha začalo po
termíne (žiadna vzorka pre switch ešte bez naplánovaného čítania). Označením je id switcha, nikdy jeho adresa ani komunita.
Užitočné upozornenia: `denis_switch_read_fail_streak >= 3` (bod, kde sa otvorí „nedá sa prečítať“),
`denis_switch_read_lag_seconds > 600` (pri predvolenom intervale 5 minút: viac než dva intervaly neskoro, ako varovanie
Stavu). Pozri [Čítanie switchov](#čítanie-switchov-zdravie-portov-460).

Pre kontroly služieb (4.6.0): `denis_checks_runs_total{outcome}` (behy od štartu podľa výsledku: `ok`, `slow`, `wrong_answer`,
`warning`, `no_answer`, `not_run`), `denis_checks_state{state}` (koľko kontrol je v každom zo štyroch stavov, bez vzorky na
kontrolu), `denis_checks_skipped_total` (behy, ktoré čakali, lebo ich bolo priveľa naraz) a `denis_checks_last_pass_seconds`
(sekundy od posledného dokončeného priechodu úlohy; pred prvým žiadna vzorka; hodnota, ktorá stále rastie, znamená, že úloha
stojí). Pre zmeny konfigurácie: `denis_config_events_total{kind}` (`changed`, `saved`, `restart_unsaved`, `log_reset`) a
`denis_config_unsaved` (switche, ktorých zmeny nie sú uložené). Mená a adresy nikdy nie sú označeniami.

Na záznamové rozhranie (označenie `iface`): `denis_capture_dropped_packets_by_iface` (zahodené medzi jadrom a DENIS) a
`denis_capture_if_dropped_packets` (zahodené sieťovou kartou alebo ovládačom skôr, než ich zachytávanie videlo; neoznačený
`denis_capture_dropped_packets` zostáva ako súčet), `denis_capture_unparsed_frames_total` (rámce IPv4, ARP alebo IPv6,
ktorých hlavičku nebolo možné prečítať), `denis_capture_truncated_frames_total` (rámce skrátené zachytávaním) a
`denis_capture_oversize_frames_total` (rámce dlhšie, než sieť prenesie: karta zlučuje pakety, pozri
[Nasadenie, receive offload](deployment.md#receive-offload-grolro-na-záznamovom-rozhraní)) a, kým je IPv6 vypnuté,
`denis_capture_ipv6_while_off_packets` (pakety IPv6 v poslednej 10-sekundovej vzorke).
`denis_ot_unclassified_segments_total` počíta TCP segmenty na priemyselnom porte, ktoré žiadny dekodér nerozpoznal (pri CODESYS a HART-IP sa počíta aj druhý segment dlhšej správy, lebo DENIS ich správy nesleduje naprieč segmentmi).

Duplicitné pakety na zdroj zachytávania (označenie `source`, názov rozhrania; 4.3): SPAN relácia zrkadliaca oba smery dvoch
portov podá DENIS každý paket medzi nimi dvakrát. DENIS takéto kópie počíta a žiadne neodstraňuje (Nastavenia → Zachytávanie →
Duplicitné pakety, predvolene zapnuté, uplatní sa hneď). `denis_capture_dedup_checked_total` (rámce IPv4, IPv6 a priemyselné
vrstvy 2, na ktoré sa pozrelo), `denis_capture_duplicates_total` (kópie bežného paketu v okne, predvolene 2 ms),
`denis_capture_ot_duplicates_total` (kópie priemyselného rámca: GOOSE, Sampled Values, PROFINET alebo priemyselný port,
počítané osobitne a nikdy neodstraňované) a `denis_capture_dedup_evicted_total` (položky, ktorých sa pevná tabuľka 65 536 na
zdroj vzdala ešte vnútri okna); `denis_capture_dedup_observing` je 1 počas počítania. Kópia je ten istý IP paket (TTL alebo hop
limit, DSCP/ECN, kontrolný súčet hlavičky a značka VLAN sa môžu líšiť: ten istý paket videný na oboch stranách routera), s
rovnakou hlavičkou L4 a prvými 64 bajtmi obsahu. Retransmisia TCP zvyčajne príde o stovky milisekúnd neskôr a kópiou nie je.
Pri zapnutom odstraňovaní sa pakety, ktorých bajty nedokážu, že sú kópiami, počítajú, ale nikdy neodstraňujú: každý paket
IPv6, IPv4 s ID 0, UDP bez kontrolného súčtu s viac než 64 bajtmi, segmenty TCP bez obsahu a IP fragmenty. Stav varuje (`W_DUPLICATES`), keď boli kópiami viac než 5 % paketov,
ktoré rozhranie dostalo za poslednú minútu, pokiaľ ich rozhranie neodstraňuje. Od 4.3.0 môže administrátor odstraňovanie
zapnúť na rozhranie (`denis_capture_dedup_removed_total`: rámce odstránené pred parsovaním, nikdy priemyselný) a zlučovať
kópie naprieč záznamovými rozhraniami jedného DENIS (`denis_capture_dedup_merged_total` a na dvojicu
`denis_capture_dedup_merged_pair_total{source,kept}`); pozri
[Duplicitné pakety zo zrkadla](deployment.md#duplicitné-pakety-zo-zrkadla). Poistný ventil vracia odstraňovanie na počítanie
(`W_DEDUP_AUTO_OFF`, audit `capture.dedup.auto_off`). Cenu meria `cargo run --release --example capture_dedup_bench`.

### Keď databáza nestíha

DENIS zapisuje to, čo sa o zariadeniach dozvedel, do databázy každé dve sekundy. Ten zápis beží na vlastnom vlákne, takže
pomalý disk alebo databáza DENIS nezastaví v čítaní paketov: pozorovania sa prijímajú ďalej a zmenené zariadenia sa zapíšu v
ďalšom kole (viac zmien jedného zariadenia sa stane jedným zápisom). Ak zápis stále beží, keď má prísť ďalšie kolo, to kolo sa
preskočí a započíta. Len keď sa zaplní front medzi zachytávaním a zvyškom DENIS, musí zachytávanie čakať a potom môže
sieťová karta pakety zahadzovať.

Tieto počítadlá to ukazujú, oddelene od paketov, ktoré zahadzuje jadro (`denis_capture_dropped_packets`):

| Metrika | Význam |
|---|---|
| `denis_capture_not_read_total{reason}` | Čo zachytávanie neodovzdalo inventáru a pravidlám. `sender`: jedno zariadenie menovalo za päť sekúnd viac adries, než sa prečíta z jedného zariadenia (nároky na adresu routera sa čítajú vždy). `full`: viac odosielateľov, než sa naraz pamätá, ako pri záplave vymyslených adries. `ipv6_chain`: paket IPv6 s viac než 16 rozširujúcimi hlavičkami; jeho tok sa ponechá bez portov. |
| `denis_observation_queue_full_total` | Koľkokrát muselo zachytávanie čakať, lebo front k zvyšku DENIS bol plný. Rastie: databáza alebo disk je na prevádzku pomalý. |
| `denis_flow_windows_dropped_total` | Desaťsekundové okná prevádzky neposúdené, lebo detekcia minútu nevzala žiadne okno (zaseknutá, nie pomalá). Každé chýba v pohľadoch na prevádzku a zaznamená sa ako medzera v pokrytí. Od 4.8.0 okno najprv čaká na miesto. |
| `denis_flow_windows_waited_total` | Okná prevádzky, ktoré čakali na miesto, lebo detekcia zaostávala o 256 okien (4.8.0). Kým okno čaká, čaká aj zachytávanie. |
| `denis_analysis_gaps_total`, `denis_analysis_late_items_total` | Medzery v pokrytí zaznamenané od štartu (obdobia, ktoré sa neanalyzovali: rámce stratené skôr, než ich zachytávanie prečítalo, zaseknuté alebo zastavené zachytávanie, vypnuté rozhranie, neposúdené okno; Stav vypisuje najnovšie) a pozorovania zaseknutého zachytávania, ktoré prišli potom, ako analýza ich čas prešla (stále analyzované). |
| `denis_flow_detection_windows_total`, `denis_flow_detection_seconds_last`, `denis_flow_detection_seconds_max`, `denis_flow_detection_seconds_sum` | Okná prevádzky skontrolované pravidlami detekcie a ako dlho trvalo posledné, najpomalšie a všetky. Detekcia beží na vlastnom vlákne, takže pomalá kontrola oneskorí upozornenia, ale nikdy nezastaví zachytávanie. |
| `denis_flow_window_lag_seconds`, `denis_flow_window_queue_depth` | O koľko neskoro sa skontrolovalo posledné okno prevádzky (sekundy po jeho zatvorení, merané od času zachytenia jeho paketov) a koľko okien čakalo. Oneskorenie, ktoré stále rastie, znamená, že detekcia je pomalšia než prevádzka; pri 256 čakajúcich oknách ďalšie čakajú na miesto a s nimi zachytávanie. |
| `denis_analysis_delay_seconds` | O koľko analýza zaostáva za sieťou: čas teraz mínus čas zachytenia, po ktorý kolektor analyzoval (0, kým sa 30 sekúnd nezachytil žiadny paket). Bežne blízko nuly; rastie, kým DENIS dobieha po dávke. DENIS posudzuje každý paket podľa času zachytenia, takže oneskorenie má upozornenia spomaliť, nie zmeniť; okno prevádzky, ktoré detekcia nevzala do minúty (`denis_flow_windows_dropped_total`), chýba a zaznamená sa ako medzera a hlásenia vzdialených agentov sa posudzujú podľa hodín servera. Pri viacerých záznamových rozhraniach sa meria po to, ktoré zaostáva najviac. |
| `denis_ot_conversations_dropped_total`, `denis_ot_control_conversations_dropped_total` | Priemyselné správy nezapočítané, lebo tabuľka konverzácií desaťsekundového okna bola plná, a koľko z nich boli riadiace príkazy (držia sa ako prvé, takže bežne nula). Stránka Stav varuje, kým je prvé nad nulou. |
| `denis_ot_stream_carried_total`, `_completed_total`, `_gaps_total`, `_oversize_total`, `_duplicates_total`, `_capped_total`, `_evicted_total` | Čo robilo sledovanie správ priemyselných protokolov: neúplné správy držané pre ďalší TCP segment a dokončené, pokračovania stratené pre chýbajúce alebo nezoradené pakety, správy priveľké na prečítanie, ignorované presné duplicitné segmenty, segmenty s viac správami, než sa čítajú, a stavy spojení zabudnuté, lebo ich bolo otvorených priveľa. Stav varuje pri akomkoľvek capped alebo evicted a pri tisícke medzier alebo pridlhých správ. |
| `denis_db_flush_total`, `denis_db_flush_failures_total`, `denis_db_flush_overruns_total` | Vykonané zápisy zariadení, neúspešné (ich riadky sa držia a skúsia znova) a kolá preskočené, lebo predchádzajúci zápis ešte bežal. |
| `denis_db_flush_seconds_last`, `denis_db_flush_seconds_max`, `denis_db_flush_seconds_sum` | Ako dlho trval posledný, najpomalší a všetky zápisy zariadení. Zápis pravidelne blízko dvoch sekúnd je signál pozrieť sa na disk. |
| `denis_inventory_flush_snapshot_seconds_last`, `denis_inventory_flush_snapshot_seconds_max` | Ako dlho DENIS držal zoznam zariadení zamknutý, aby skopíroval zmenené zariadenia na zápis (posledný a najdlhší od štartu). Kým ho drží, z frontu sa neberú pozorovania; kópia pravidelne nad pár desiatok milisekúnd na rušnom zrkadle stojí za nahlásenie. |
| `denis_capture_busy_ratio{iface}` | Podiel času, ktorý worker každého záznamového rozhrania trávi paketmi namiesto čakania na ďalší (0 až 1, odhad z jedného paketu z 1 024; 0 po tichej polsekunde). Blízko 1 worker s rozhraním nestíha a jadro zahadzuje pakety: porovnajte s `denis_capture_dropped_packets_by_iface`. |
| `denis_capture_worker_packets_total{iface,worker}`, `denis_capture_worker_dropped_total{iface,worker}`, `denis_capture_worker_busy_ratio{iface,worker}`, `denis_capture_worker_queue_wait_seconds_total{iface,worker}` | 4.8.0: na zachytávacieho workera rozhrania (jeden s jedným workerom; viac s `--capture-workers`, pozri [Zachytávacie workery](deployment.md#zachytávacie-workery-jedno-rozhranie-čítané-viacerými-jadrami-procesora-linux)): prečítané rámce a rámce zahodené jeho kruhom od otvorenia rozhrania, podiel vyťaženia a čas čakania na miesto vo fronte pozorovaní. Jeden worker blízko 1, kým iné stoja, znamená, že prevádzka dopadá na jednu dvojicu adries. |

### Čo stojí každé pravidlo detekcie

Každé pravidlo detekcie sa meria na beh: jedno desaťsekundové okno prevádzky jedného záznamového rozhrania, jeden zápis zoznamu
zariadení (každé dve sekundy) alebo jedno hlásenie agenta. Meranie sú dve čítania hodín na pravidlo a beh (pri pravidlách
prevádzky na zariadenie), nikdy na paket, a drží sa v obyčajných počítadlách; zachytávacie vlákna sa nezúčastňujú. Stránka
Stav ho ukazuje v **Detekčné pravidlá** (čas na beh, najdlhší za posledných päť minút, rozpočet, posledné upozornenie a stav
každého pravidla) a `/metrics` ho exportuje s označením `rule`:

| Metrika | Význam |
|---|---|
| `denis_rule_evaluations_total{rule}` | Behy, v ktorých sa pravidlo skontrolovalo. |
| `denis_rule_records_total{rule}` | Preskúmané záznamy (prevádzka, DNS, priemyselné alebo záznamy medzi zariadeniami, signály, zariadenia). |
| `denis_rule_eval_seconds_total{rule}` | Čas, ktorý to trvalo, spolu. |
| `denis_rule_window_seconds_last{rule}`, `denis_rule_window_seconds_max{rule}` | Čas posledného behu a najdlhší beh za posledných päť minút. |
| `denis_rule_budget_seconds{rule}` | Rozpočet na beh (pozri nižšie). |
| `denis_rule_errors_total{rule}` | Zlyhania zachytené v kóde pravidla. Jeho výsledok pre tie dáta sa stratí; ostatné pravidlá bežia ďalej. |
| `denis_rule_skipped_total{rule}` | Behy, v ktorých sa preskočilo, lebo je pozastavené. |
| `denis_rule_budget_trips_total{rule}` | Koľkokrát bolo pre pomalosť pozastavené alebo naň upozornené. |
| `denis_rule_paused{rule}` | 1, kým je pozastavené (len pre pravidlá, ktoré sa dajú pozastaviť). |
| `denis_rule_alerts_total{rule}` | Upozornenia, ktoré vyvolalo od štartu (každé pravidlo, aj periodické). |
| `denis_detection_breaker_enabled` | 1, kým sa vstavané IT pravidlo, ktoré je pomalé, smie pozastaviť (nastavenie vstavaných IT pravidiel `pause_rule`). |
| `denis_detection_breaker_own_enabled` | 1, kým sa vaše vlastné pravidlo (IT) smie pozastaviť (nastavenie vašich pravidiel `pause_rule`). |
| `denis_detection_breaker_industrial_enabled` | 1, kým sa priemyselné pravidlo, ktoré nie je bezpečnostne kritické, smie pozastaviť (nastavenie priemyselných pravidiel `pause_rule`). |

Niektoré pravidlá zdieľajú jeden kus kódu, ktorý sa potom meria raz pod názvom zdieľanej časti: `flow_baselines` (nový cieľ,
nový cieľ cez IPv6, nový port, objem, nezvyčajné hodiny, priemyselný protokol do internetu), `passive_dns` (zmena DNS
resolvera), `ot_conversations` (všetky pravidlá priemyselných konverzácií vrátane vašich OT pravidiel), `link_signals` (ARP,
NDP, DHCP a router advertisement pravidlá, sweepy hostiteľov), `identity` (zmena odtlačku, konflikt GOOSE) a `new_device` (nové
zariadenia a pravidlo dávky). Pravidlá, ktoré bežia podľa rozvrhu (zariadenie stíchlo, agent offline, pravidlá switchov), sa
počítajú, keď vyvolajú upozornenie, ale nemerajú sa.

**Rozpočty.** Každé pravidlo má rozpočet na beh daný jeho triedou nákladov v jednej tabuľke (`src/detect/meter.rs`,
`RULE_TABLE`) s číslami z výkonnostnej analýzy:

| Trieda nákladov | Rozpočet na beh | Použitie |
|---|---|---|
| lacné | 1 ms | nové pravidlá s pevným množstvom práce na záznam |
| stredné | 5 ms | nové pravidlá, ktoré držia stav v čase |
| zákaznícke | 50 ms | všetky vaše IT pravidlá spolu (`it_watch`), všetky vaše OT pravidlá spolu |
| vstavané | 250 ms | pravidlá DENIS 4.2 a starších a zdieľané časti vyššie |

### Keď sa pravidlo pozastaví alebo je detekcia preťažená

Pravidlo **prepne**, keď jeden beh trvá viac než **4-násobok** rozpočtu v **3 z posledných 6 behov** (behy, v ktorých sa
nekontrolovalo, sa nepočítajú). Jeden pomalý beh, napríklad po dávke prevádzky, ho nikdy neprepne.

**Čo sa potom stane, je vaša voľba** (stránka Pravidlá, box **Ochrana výkonu** navrchu; administrátori ho menia a audituje sa,
všetci ostatní ho čítajú; Stav, Pravidlá detekcie, naň odkazuje cez **Zmeniť nastavenia ochrany** a nemá druhú kópiu
ovládačov). Sú tri nastavenia, jedno na druh pravidiel, každé s jednoduchým vysvetlením a poznámkou (i):

| Riadok na stránke Pravidlá | Nastavenie | Voľby | Predvolené |
|---|---|---|---|
| **Vstavané IT pravidlá** (pravidlá dodávané s DENIS) | `detection.overload_policy` | **Pozastaviť pravidlo, ktoré preťažuje detekciu (odporúčané: chráni zachytávanie paketov)** (`pause_rule`), alebo **Nechať bežať všetky pravidlá a akceptovať, že sa môžu stratiť pakety** (`accept_drops`) | `pause_rule` |
| **Vaše vlastné IT pravidlá** (sieťové pravidlá, ktoré ste definovali, `it_watch`) | `detection.overload_policy_own` | tie isté dve voľby | `pause_rule` a kým sa neuloží, riadi sa nastavením vstavaných |
| **Priemyselné (OT) pravidlá** (pokročilé: každé pravidlo `ot_*`, aj tie vaše, `ot_command_watch`) | `detection.overload_policy_ot` | **Priemyselné pravidlo nikdy nepozastaviť, iba varovať** (`warn_only`), alebo **Pozastaviť priemyselné pravidlo, ktoré nie je kritické pre bezpečnosť** (`pause_rule`, so silným varovaním a najprv otázkou) | `warn_only` |

Prečo pozastaviť: pravidlo oveľa pomalšie než rozpočet oneskoruje celú detekciu; keď detekcia dostatočne zaostane, okná
prevádzky sa zahadzujú a zachytávanie musí čakať, takže jadro zahadzuje pakety. Pozastavenie jedného pomalého pravidla
zachová zachytávanie celé. Prečo ho nechať bežať: pozastavené pravidlo nič nenájde a niektoré lokality radšej stratia pakety
než pravidlo. **Pozastavené priemyselné pravidlo prestáva chrániť vašu priemyselnú sieť**: preto sa na priemyselné pravidlá
len varuje, pokiaľ to sami nepovolíte, a konzola sa pri tom pýta znova.

**Rozsah pozastavenia.** Nech nastavenia hovoria čokoľvek, tieto pravidlá sa **nikdy nepozastavia**, len sa na ne varuje:

* každé pravidlo, ktoré sa nikdy nestíši (`quiet::NEVER_QUIET`): zoznam hrozieb, falošný DHCP a router advertisements, voľby
  DHCP, vyčerpanie DHCP, zmeny DNS resolvera, sweepy a fan-out, segmentácia, nové zariadenie na sledovanom porte, zmeny
  odtlačku, mená zo zoznamu (`dns_threat_domain`), mená, webové adresy a adresy zo zoznamov, ktoré ste pridali
  (`threat_list_domain`, `threat_list_url`, `threat_list_address`, 4.5), vystavená služba nasledovaná stiahnutím
  (`inbound_then_fetch`), a priemyselný príkaz, zápis, neočakávaný zapisovateľ, vaše OT pravidlá a konflikty GOOSE;
* bezpečnostne kritické pravidlá (`NEVER_PAUSED` v `src/detect/meter.rs`): `ot_program_upload`, `ot_concurrent_masters`,
  `ot_identity_changed`, `dns_threat_domain`, `inbound_then_fetch` a `lifecycle_device_seen`;
* pravidlá, z ktorých je také pravidlo postavené (`FEEDS` v `src/detect/meter.rs`): pozastavenie jedného by ho vyhladovalo, kým
  by ho Stav stále ukazoval ako bežiaci. Dnes to drží v behu `inbound_bruteforce` a `anonymizer_contact` (napájajú
  `inbound_then_fetch`);
* každé vstavané pravidlo z 4.2 a starších a každý zdieľaný priechod (trieda nákladov `builtin`): `lan_scan`,
  `outbound_fanout`, `inbound_from_public`, `new_device` a dávka nových zariadení, základné profily tokov a ostatné sa merajú a
  varuje sa na ne, nikdy sa nepozastavujú;
* zdieľaný priechod, ktorý meria niektoré z týchto pravidiel, pretože jeho pozastavenie by stíšilo aj to: priemyselné
  konverzácie (`ot_conversations`), pasívny DNS (`passive_dns`, meria zmenu resolvera), signály linky (`link_signals`, DHCP a
  router advertisements) a identita (`identity`, odtlačok a GOOSE);
* pravidlá, ktoré sa samostatne nemerajú (pozastavujú sa alebo nie so svojím priechodom), a periodické pravidlá.

Čo sa dnes môže pozastaviť: s predvolenými hodnotami **vaše vlastné IT pravidlá** (`it_watch`, ako celok) a IT pravidlá 4.3,
ktoré nie sú na zozname nikdy nepozastavovaných (`iot_initiates_admin`, `admin_into_critical`, `remote_access_tool`,
`dns_nxdomain_burst`, `mining_pool`, `vpn_tunnel_start`, `admin_spread`, `new_admin_listener`, `daily_upload_new_owner`). S
priemyselným nastavením `pause_rule` aj každé priemyselné pravidlo 4.3, ktoré nie je na zozname (`ot_new_function` a pravidlá
druhého priemyselného balíka). Priechod, ktorý meria pravidlá viac druhov, sa pozastaví, len keď to dovoľujú všetky dotknuté
nastavenia. Každé nastavenie riadi len vlastné pravidlá: s `accept_drops` pre vaše IT pravidlá sa vstavané IT pravidlá stále
môžu pozastaviť a naopak; priemyselné nastavenie nikdy nemení, čo sa stane s IT pravidlom. Stav ukazuje verdikt každého
pravidla (`may_pause` a `not_paused`: `never` alebo `policy`).

**Prepínač 4.3.0.** Inštalácie, ktoré v 4.3.0 istič vypli (`detection.breaker` = `off`), si voľbu ponechajú: bez uloženého
`detection.overload_policy` sa `off` číta ako `accept_drops` pre vstavané aj vaše IT pravidlá. Rovnako `detection.overload_policy`
znamenalo v 4.3.0 vstavané **aj** vaše IT pravidlá a stále to tak je, kým sa neuloží `detection.overload_policy_own` (prvýkrát,
keď administrátor vyberie hodnotu pre vaše pravidlá); potom sú nezávislé. Uloženie nastavení drží `detection.breaker` v súlade a
`PUT /api/rules/breaker` stále funguje (nastaví obe IT nastavenia, priemyselné ostane).

**Čo sa počíta.** Pravidlo sa posudzuje podľa vlastnej práce: procesorového času detekčného vlákna počas behu, bez času
čakania (na databázu, kým do nej zapisuje iná časť DENIS, na disk) a bez načítania údajov o zariadení, ktoré využije aj každé
neskoršie pravidlo okna. Stav ukazuje plný čas behu. Pomalá alebo zaneprázdnená databáza teda nikdy nerobí pravidlo pomalým a
pravidlo, ktoré naozaj počíta pridlho, stále prepne. Druhá poistka: pravidlo prepne aj vtedy, keď plný čas jedného behu je
20-násobok rozpočtu a aspoň jedna sekunda v troch z posledných šiestich behov: zachytí sa aj pravidlo, ktoré detekciu drží
čakaním, kým bežné čakania zostávajú hlboko pod limitom.

Pravidlo, ktoré prepne, sa **pozastaví**, keď to nastavenia dovoľujú: DENIS ho od ďalšieho behu preskakuje, takže jedno pomalé
pravidlo nemôže oneskoriť celú detekciu a všetky ostatné bežia ďalej. Pozastavené pravidlo nič nenájde. Preto pozastavenie
nikdy nie je tiché: zapíše sa do logu a auditného záznamu (`rule.paused_performance`, od `denis`), stránka Stav varuje
(„The detection rule ... was paused automatically ...“, s časom, ktorý trvalo, a rozpočtom), stránka Pravidlá označí pravidlo
**Pozastavené: príliš pomalé** (vo vašich nastaveniach zostáva zapnuté) a v detailoch ponúkne **Spustiť znova** a
`denis_rule_paused{rule}` je 1. Pozastavenie sa ukladá a prežije reštart. Po 30 minútach sa pozastavené pravidlo **skúsi
znova**: beží pár jednotiek práce a keď tri po sebe zostanú v limite, samo sa spustí (zapísané a auditované ako
`rule.resumed_automatically`, od `denis`). Skúšobný beh s oveľa menším počtom záznamov než beh, ktorý ho pozastavil (tiché
okno), sa nepočíta ani tak, ani onak. Jeden skúšobný beh nad limit ho znova pozastaví a zdvojnásobí čakanie pred ďalšou
skúškou (1 hodina, potom najviac 2 hodiny); pravidlo znova pozastavené do dvoch hodín od samostatného spustenia čaká rovnako
dlhšie. Naozaj pomalé pravidlo tak stojí jeden beh na skúšku a nekmitá medzi pozastaveným a bežiacim. Administrátor ho môže
kedykoľvek zapnúť **Znova zapnúť** v riadku pravidla v Stav, Pravidlá detekcie, alebo **Spustiť znova** v detailoch na stránke
Pravidlá (oboje `POST /api/rules/paused/{rule}/resume`, audit `rule.resumed`); pravidlo potom začne s čistou históriou. Pred
zapnutím zistite, prečo bolo pomalé: pri vlastných IT pravidlách zvyčajne veľký počet pravidiel alebo uvedených sietí a portov.

Pravidlo, ktoré prepne a nesmie sa pozastaviť, beží ďalej a Stav naň varuje: „The detection rule ... is too slow ...“
(nikdy sa nepozastavuje), alebo „... It keeps running because of the overload setting ...“ (drží ho nastavenie).

**Zmena nastavenia** platí hneď (`PUT /api/rules/overload-policy` s `detection_overload_policy`,
`detection_overload_policy_own` a/alebo `detection_overload_policy_ot`; neznáma hodnota sa odmietne a nič sa nezmení;
audituje sa ako `rule.overload_policy` s hodnotami pred a po a oznámenie dostanú administrátori). Hneď nič nepozastaví.
Pozastavené pravidlo, ktoré nové nastavenia už nedovoľujú pozastaviť (napríklad priemyselné po `warn_only` alebo vstavané IT po
`accept_drops`), sa spustí s ďalšou jednotkou práce, audit `rule.resumed_automatically` s dôvodom `setting`; to isté sa stane s
uloženým pozastavením pri štarte. Nastavenia sú v úložisku nastavení (`detection.overload_policy`,
`detection.overload_policy_own`, `detection.overload_policy_ot`), pozastavené pravidlá v `detection.paused_rules`.

**Oznámenia.** Okrem Stavu to DENIS povie administrátorom cez zvonček a každý nastavený notifikačný kanál (Slack, Teams,
e-mail, ...; minimálne skóre kanála, režim údržby a strop platia ako pri každom oznámení). Tri udalosti:

| Udalosť | Kedy | Závažnosť |
|---|---|---|
| `rule_paused` | istič pozastavil pravidlo | varovanie (priemyselné pravidlo: vysoká) |
| `rule_over_budget` | pravidlo prepnulo a len sa naň upozornilo (nikdy sa nepozastavuje, alebo ho drží nastavenie) | varovanie |
| `overload_packet_loss` | prevádzka sa stratila, kým detekcia bola ďaleko pozadu: aspoň 5 minút mala každá vzorka (každých 30 s) oneskorenie detekcie 60 s alebo viac, alebo čakalo 64 a viac okien prevádzky, a aspoň v dvoch z týchto intervalov sa zahodili pakety (jadro alebo rozhranie) alebo sa zahodili okná prevádzky (zachytávanie, ktoré muselo iba čakať, tým nič nestratilo; správa uvádza aj toto číslo) | vysoká |

Každá správa menuje pravidlo, čas jedného behu a rozpočet, nastavenie preťaženia, ktoré rozhodlo (vstavané IT, vaše IT alebo
priemyselné pravidlá), a čo robiť (znova zapnúť pravidlo v Stav, Pravidlá detekcie; alebo zmeniť nastavenie na stránke
Pravidlá, Ochrana výkonu). Neobsahuje údaje o zariadeniach, adresách ani lokalitách. **Najviac jedna správa na pravidlo a
udalosť za 6 hodín** (a jedna za 6 hodín pre stratu paketov): opakovanie v tom čase sa len započíta do záznamu zvončeka už
poslanej správy a ďalšia správa po 6 hodinách povie, koľkokrát sa to medzitým stalo. Pravidlo, ktoré kmitá (pozastavené, zapnuté,
znova pozastavené), sa preto do kanálov dostane najviac štyrikrát denne. Správa o strate paketov sa posiela, keď stav nastane,
nie pri každej vzorke, kým trvá. Chladnúca doba sa drží v `detection.overload_notices` (reštart ju neresetuje).

Prahy sú konštanty v `src/detect/meter.rs`: `TRIP_FACTOR` = 4, `TRIP_WINDOWS` = 3, `TRIP_OF_LAST` = 6 a rozpočty tried vyššie.
Zlyhanie (panika) vnútri jedného pravidla sa zachytí a započíta (`denis_rule_errors_total`); ostatné pravidlá toho behu bežia
ďalej.

Stránka Stav varuje (hodinu po poslednom výskyte), keď muselo zachytávanie čakať („Packet capture had to wait N times ...“),
alebo sa zahodili okná prevádzky („N traffic windows ... were dropped ...“). Oboje zmizne, keď príčina pominie; reštart
počítadlá vynuluje.

Upratovacie mazania (hodinové odstraňovanie starých udalostí, vzoriek trendov, vzťahov, mien a histórie switchov) bežia po
dávkach 2 000 riadkov s krátkou pauzou medzi dávkami, takže už nedržia databázu po celé mazanie.

**Samostatné čítacie spojenie (SQLite).** Každá databáza (predvolená lokalita aj každý tenant, každá vlastnú) má druhé
spojenie len na čítanie, ktoré používajú čítania zoznamov a detailov konzoly (register, upozornenia, incidenty, vzťahy, vzorky
trendov, audit, história switchov, mená). Dlhý dotaz konzoly neoneskorí zápisy a zápisy neoneskoria jeho.
Vidí každú potvrdenú zmenu. Čítanie na ňom, ktoré trvá dlhšie než 60 sekúnd, sa zastaví (`503 read_too_long`), aby jeden
dotaz nezdržal konzolu všetkým ani nebránil zloženiu write-ahead logu späť. Od 4.10.1 je predvolene zapnuté
(predtým sa muselo zapnúť); `DENIS_SQLITE_READ_CONNECTION=0` pred štartom DENIS ho odoberie.
S PostgreSQL nemá účinok.

## Čo znamenajú štyri stavy

Od 4.6.0 sa každá vec, ktorú DENIS monitoruje z tohto servera (switch, port, [kontrola služby](service-checks.md),
[konfigurácia](config-changes.md) switcha), zobrazuje v jednom zo štyroch stavov z jedného miesta v programe, takže Prehľad,
Stav a stránky zariadení nikdy nehovoria rôzne veci. Každý stav sa posudzuje **z tohto servera** a nesie čas, kedy bol
posúdený a odkedy trvá.

| Stav (kód) | Zobrazuje sa ako | Znamená |
|---|---|---|
| `healthy` | V poriadku | tento server ho posúdil v poslednom očakávanom intervale a nenašiel nič zlé |
| `degraded` | Zhoršené | odpovedal tomuto serveru a niečo je s ním zle: platný stav, chybná odpoveď, pomalá odpoveď, certifikát pred koncom, neuložené zmeny konfigurácie |
| `not_reachable` | Nedostupné z tohto servera | tento server sa opýtal a od samotnej veci nedostal odpoveď. Vždy sa hovorí „z tohto servera“. Nikdy nehovorí „dole“ alebo „offline“, lebo iné miesto sa k nej stále môže dostať |
| `unknown` | Neznáme | teraz sa nedá posúdiť: ešte sa neopýtalo, posledný úsudok je starší, než je dovolené, samotný server sa nemohol opýtať (bez oprávnenia na ping, zlyhal jeho resolver, zlyháva jeho hlavné rozhranie; switch, ktorý politika odchádzajúcich spojení tenanta nedovoľuje, dôvod `not_allowed`), alebo uložený stav, ktorý program nepozná |

* **Prečo?** Vedľa stavu, ktorý nie je *V poriadku*, v tabuľkách Stavu, na Zmeny konfigurácie a na Kontroly služieb otvorí
  *Prečo?* malý panel: dôvod, ktorý server uvádza, odkedy, kde a kedy bol posúdený, a cesty k údajom v Stave a k nastaveniu
  toho monitora.
* **Piaty stav neexistuje.** „Offline“ a „dole“ v programe ako stavy neexistujú (overené: žiadna cesta kódu ich nevie
  vytvoriť a test prehľadáva formulácie).
* **Bez údajov je to *Nie je známe*, nikdy „offline“.** Niečo, čo nič nemonitoruje (vypnuté zdravie switcha, vypnutá kontrola,
  switch s vypnutým strážením), je *Nie je známe* a zobrazené sivo ako „Nesleduje sa“; to nikdy nie je položka *Vyžaduje
  pozornosť*. Niečo zapnuté, čo ešte nebolo posúdené, je tiež *Nie je známe*.
* **Priveľmi starý úsudok je *Nie je známe*.** Po troch intervaloch (kontrola: tri intervaly plus jej časový limit) sa posledný stav
  už neukazuje ako aktuálny, takže zastavená úloha alebo pohotovostný uzol, ktorý prevzal, nikdy neukáže staré „V poriadku“.
  Úsudok datovaný ďalej pred hodinami tohto servera než ten vek (aspoň 10 minút) je tiež *Nie je známe*: hodiny sa po jeho
  vytvorení vrátili dozadu (pozri „Keď sa hodiny servera posunú dozadu“ v [switches.md](switches.md)) a o súčasnosti nič
  nehovorí.
* **Keď je niečo *Nedostupné*, to, čo visí pod ním, sa medzitým neposudzuje.** Porty switcha, ktorý sa nedá prečítať, sa
  zložia do jednej položky „Strata monitorovania“, nevypisujú sa ako vlastné poruchy.
* **„Tento server nevie skontrolovať“ nie je „Nedostupné“.** Prvé znamená, že z tohto servera neodišla žiadna otázka (napríklad
  nesmie poslať ping): *Nie je známe*. Druhé znamená, že otázka odišla a nič sa nevrátilo.
* **Stav je všade rovnaký.** Neznáma uložená hodnota sa číta ako *Nie je známe*, nikdy ako *V poriadku*.

## Stránka Stav

Stav odpovedá na jednu otázku: vie DENIS vidieť, zaznamenávať a povedať vám to? Čo je zle v samotnej sieti (incident, linka,
ktorá spadla, kontrola, ktorá zlyháva), je v **Vyžaduje pozornosť** na Prehľade; každá z oboch stránok nesie jeden riadok,
ktorý ukazuje na druhú. Od 4.6.0 má stránka päť častí, vždy v tomto poradí:

1. **Verdikt**: „Všetko, čo DENIS potrebuje, funguje.“ alebo počet problémov a poznámok a kedy sa Stav čítal.
2. **Problémy** (`#health/problems`), len keď nejaký je, v skupinách: *Sieťové prihlásenia*, *Kontroly služieb*, *Zmeny
   konfigurácie*, *Prepínače* a *DENIS samotný* (všetko ostatné vrátane disku a záloh). **Problém** treba preveriť; **Poznámka**
   je upratovanie a nefarbí odznak ponuky na červeno. Každá má svoju cestu, napríklad *Otvoriť Prihlásenia*, ktoré otvorí
   Sieť → Prihlásenia na karte Nastavenie. Od 4.7.0 má zoznam tvar Vyžaduje pozornosť: jeden riadok na položku (kliknutím na
   vetu ju prečítate celú), najviac tri riadky na skupinu s **Zobraziť všetko** a nad skupinami dve tlačidlá, **Problémy** a
   **Poznámky**, ktoré jednotlivé druhy ukazujú alebo skrývajú. Kým je nejaký problém, poznámky sú skryté, kým nestlačíte
   **Poznámky**; riadok vedľa tlačidiel hovorí, koľko sa neukazuje.
3. **Monitorovanie** (`#health/monitoring`): jeden riadok na funkciu, aj na vypnutú: *Zachytávanie*, *Čítania prepínačov*,
   *Kontroly služieb*, *Sieťové prihlásenia*, *Zmeny konfigurácie* a *Príjem syslogu*, každá so stavom slovami a jedným riadkom. Vypnutá funkcia
   hovorí sivo **Vypnuté** s **Nastaviť**: vypnutie je rozhodnutie, nie porucha. Riadok sa otvorí do podrobnej tabuľky tej
   funkcie (`#health/capture`, `#health/switches`, `#health/checks`, `#health/sign-ins`, `#health/config`,
   `#health/syslog-in`); riadok, ktorého
   funkcia nemôže pracovať (switch nedostupný z tohto servera, prijímač, ktorý nemôže načúvať), sa otvorí sám.
4. **Tento server** (`#health/server`): verzia, databáza, voľný disk, zálohy, zahodené pakety, posledný sken siete;
   voliteľné zaznamenávanie (prevádzka medzi zariadeniami, pasívny DNS, stráženie internetového pripojenia, dodávané zoznamy)
   s tým, kde sa každé nastavuje; *Čo DENIS nevidí* (jeden riadok, kým nie je čo hlásiť, otvorené samo, keď je) a *Detekčné
pravidlá*.
5. **Práca na pozadí** (`#health/jobs`): periodické úlohy, služby a strážené úlohy (otvorené samo, keď má niektorá chybu), čo
   je v databáze a vlastný stavový riadok tejto konzoly.

Stránka sa každú minútu číta znova, kým je otvorená. Čo ste otvorili, zostane otvorené a stránka sa nepohne.

Žiadna tabuľka na stránke sa neposúva vodorovne. Keď sa tabuľka nezmestí na šírku obrazovky, ako prvé sa vynechajú najmenej
dôležité stĺpce (pri čítaniach switchov: procesor, pamäť, vzorkované porty, potom ostatné údaje) a riadok pod tabuľkou menuje
neukázané stĺpce; na širšej obrazovke sa vrátia. Na telefóne je každý riadok tabuľky krátka karta: názov v prvom riadku,
hlavné hodnoty v druhom.

## Vlastné údaje počítača (4.8.0)

DENIS číta, ako sa darí počítaču, na ktorom beží, zo súborov, ktoré Linux ponúka každému používateľovi (`/proc` a `/sys`).
Nepotrebuje žiadne práva navyše, nič nezapisuje ani neposiela. Najnovšie čítanie drží v pamäti a každý volajúci dostane toto;
požiadavka nikdy DENIS neprinúti počítač čítať. Administrátor celej inštalácie ho číta cez `GET /api/host/figures` (API token
nikdy; konzola tenanta odpovie `404` s kódom `not_available_here`; v prvej sekunde po štarte je odpoveď `503` s
`host_figures_not_ready`).

Čo obsahuje a odkiaľ to je:

* **Procesor**: vyťaženie celého počítača v percentách, každého logického CPU a najvyťaženejšieho (z dvoch čítaní, takže prvé
  ho nemá); priemerná záťaž; na hybridnom procesore Intel, ktoré CPU sú *výkonné* a ktoré *úsporné* (`/sys/devices/cpu_core` a
  `cpu_atom`; inde „neponúka“, nikdy neodhadnuté z frekvencií); frekvencia každého CPU a či jadro frekvenciu obmedzilo (počty
  throttle, len Intel).
* **DENIS samotný**: jeho CPU (100 je jedno celé CPU), rezidentná a špičková pamäť, vlákna a CPU, ktoré smie používať.
* **Pamäť**: celková, dostupná, využitý swap a stránky odswapované a naswapované za sekundu.
* **Voľné miesto** priečinka databázy a priečinka záloh (jeden riadok, keď sú na jednom súborovom systéme).
* **Čas behu** počítača a procesu DENIS, oddelene.
* **Teploty a ventilátory**, kde ich `hwmon` alebo tepelné zóny ponúkajú (procesor, každý NVMe disk); mnohé malé počítače
  ventilátor neponúkajú.
* **Synchronizácia času**: či sú hodiny synchronizované, čítané z jadra bez práv (s odhadovanou chybou), inak zo súboru-značky
  časovej služby.
* **Sieťové rozhrania**: linka, rýchlosť, duplex, ovládač a MTU (nie `lo`), najviac 64, skutočné adaptéry prvé; a vlastné
  počítadlá karty ako rýchlosti: `card_rx_per_s` (rámce, ktoré karta prijala, `statistics/rx_packets`, bez ohľadu na to, či ich
  DENIS prečítal) a `card_dropped_per_s` (`rx_dropped`, `rx_missed_errors` a `rx_fifo_errors` spolu, tie, ktoré ovládač
  ponúka). Počítadlo, ktoré sa vrátilo (ovládač sa znova načítal), dá `first_sample`, nikdy zápornú rýchlosť.
* **Prostredie**: operačný systém a verzia, jadro, model procesora, celková pamäť, názov hostiteľa a stroj (výrobca a produkt z
  `/sys/class/dmi/id`, nikdy sériové číslo; zástupné texty ako „To Be Filled By O.E.M.“ nie sú názvom; v kontajneri `container`).
  `scope` hovorí, či údaje opisujú `host`, `virtual_machine` alebo `container`.
* **Vyžadovaný reštart** (`reboot_wanted`): existuje `/run/reboot-required`. Ten súbor vedú balíkové nástroje Debianu a Ubuntu;
  na systéme bez ich databázy balíkov údaj hovorí `not_offered` (najlepší odhad: také systémy súbor nevedú), v kontajneri
  `container`.
* **Rad pre graf** drží posledných 120 čítaní (10 minút): vyťaženie celého počítača a najvyťaženejšieho CPU a zachytávanie DENIS
  ako `packets_per_s` a `losses_per_s` (prijaté rámce a rámce zahodené jadrom alebo rozhraním za sekundu: počítadlá, ktoré
  ukazuje Stav). Oba zoznamy zachytávania sa vynechajú, kým niektorý bod z 10 minút takú rýchlosť nemá (zachytávanie sa
  reštartovalo, DENIS žiadne nemá), a konzola potom kreslí vlastné.

### Problémy počítača v Stave (4.8.0)

Z týchto údajov sa posudzuje päť problémov a uvádzajú sa medzi varovaniami Stavu pre každého, kto Stav číta (samotné údaje
zostávajú pre administrátorov celej inštalácie). Každý sa vyvolá a zruší tým istým pravidlom pri každom čítaní, každých 5
sekúnd: žiadna zámka, a prvé čítanie, ktoré nesedí, ho zruší.

| Kód | Vyvolaný, kým | Úroveň |
|---|---|---|
| `host_clock_unsynchronised` | hodiny hovorili „nesynchronizované“ v každom čítaní za posledných 15 minút (čítanie, ktoré to nevie, začne počítanie znova) a počítač beží viac než 15 minút | problém |
| `host_capture_not_reading` | na záznamovom rozhraní 3 minúty po sebe: linka je hore, `rx_packets` karty rástlo, vlastné počítadlo prijatých záznamového socketu rástlo (rámce, ktoré prešli filtrom jadra DENIS), DENIS na ňom neprečítal žiadny rámec a nečakal na plný front (ani workery toho rozhrania, ani iný producent); medzera viac než 90 sekúnd medzi čítaniami začne počítanie znova | problém |
| `host_swap_pressure` | swap-out nad 0 stránok za sekundu v každom čítaní posledných 5 minút a vlastná pamäť DENIS vzrástla za posledných 10 minút o viac než 10 % | problém |
| `host_backup_space_low` | zálohy sú na inom súborovom systéme než databáza a ten má pod 1 GB alebo pod 10 % voľného (limit varovania o disku databázy) | problém |
| `host_restart_wanted` | existuje `/run/reboot-required` | upozornenie |

Keď sa 90 sekúnd nič neprečíta (disk záloh, ktorý neodpovedá, môže čítanie zdržať), týchto päť
sa už neposudzuje zo starých údajov; Stav to namiesto toho povie kódom `host_figures_old` (4.10.1).

`host_clock_unsynchronised` číta vlastný príznak jadra (`adjtimex`). Virtuálny stroj, ktorého hodiny nastavujú nástroje
hypervízora (synchronizácia času Hyper-V, VMware Tools) bez služby NTP, môže príznak držať, hoci má správny čas (najlepší
odhad z toho, ako tie nástroje hodiny nastavujú); varovanie hovorí „the kernel reports“ a na takom stroji pred zapnutím NTP
porovnajte čas s iným zdrojom, aby sa dva zdroje nebili.

`host_capture_not_reading` používa to isté pravidlo ako strážený automatický reštart hostiteľského pomocníka („zachytávanie
uviazlo“, jedna funkcia, `src/host/stuck.rs`), takže Stav a stráž si nikdy neprotirečia. Nenahrádza varovanie, že
zachytávanie nebeží vôbec. Tichá linka (ani karta nepočíta rámce) tento problém nikdy nie je, ani linka, ktorej rámce vlastný
filter jadra DENIS zámerne vynecháva (IPv6 bez `--ipv6`, GOOSE alebo Sampled Values s vypnutými prepínačmi, väčšina prevádzky,
kým sú vypnuté toky): tam socket nedostáva nič a reštart by nič nezmenil. Že počítadlo socketu počíta len rámce, ktoré prešli
filtrom, je najlepší odhad z kódu jadra, na bežiacom linuxovom počítači zatiaľ nekontrolovaný. Teplota, throttling, zaneprázdnený
procesor, priemerná záťaž a swap, ktorý sa len používa, sa ukazujú, nie posudzujú. Pamäť, ktorú tieto pravidlá držia, je
obmedzená: dva časy, najviac 121 čítaní pamäte DENIS a jeden malý stav na záznamové rozhranie (najviac 64). Čas „for“ hodín a
uviaznutého zachytávania je to, čo DENIS videl od štartu, takže je aspoň taký dlhý.

Zdokumentované pravidlá; overené na pevných čítaniach v testoch, zatiaľ nie na bežiacom linuxovom počítači.

Každý údaj je `{"available": true, "value": ...}` alebo `{"available": false, "why": ...}`; údaj, ktorý sa nedá zmerať, nikdy
nie je nula. Dôvody: `not_linux` (kolektor číta len linuxové súbory; na inom systéme to hovorí každý údaj), `not_offered`
(súbor neexistuje: žiadny senzor, žiadna podpora ovládača, staršie jadro), `needs_rights` (súbor existuje a tento používateľ ho
nesmie čítať), `cannot_tell` (text sa nedal spracovať; log služby súbor raz menuje), `container`, `first_sample` (rýchlosť
potrebuje dve čítania) a `no_link`.

Dve pravidlá o adaptéroch. **Rozhranie bez linky nemá rýchlosť**: ovládač stále ukazuje svoju poslednú alebo predvolenú
hodnotu (USB adaptér `r8152` bez kábla stále hovorí 10 Mb/s), preto sa rýchlosť a duplex uvádzajú len pri linke hore a
odpoveď hovorí `no_link`; vypnuté rozhranie hovorí `admin_down`. **Rýchlosť, ktorú ovládač hlási ako pevnú hodnotu**, je
označená `speed_basis: "reported_by_driver"` (nedojednaná): USB adaptéry sieťovej triedy ako `cdc_ncm`, `cdc_ether` a
`rndis_host` (adaptér `cdc_ncm` ukazuje 1000 Mb/s half duplex, nech je skutočná linka akákoľvek), adaptéry virtuálneho stroja,
virtuálne zariadenia bez vlastného `device` a half duplex pri 1000 Mb/s alebo viac, ktorý ako dojednaná linka neexistuje. Každá
iná rýchlosť je `negotiated` (najlepší odhad: súbory nehovoria, či je auto-negotiation zapnutá).

**V kontajneri** sú údaje procesora hostiteľove (`cpu.scope` je `host`) a `cpu.limit_cores` dáva vlastný limit CPU kontajnera,
keď ho má. Pamäť sa meria voči limitu pamäte kontajnera (`memory.scope` je `cgroup_limit`; swap hovorí `container`); bez limitu
je hostiteľova (`memory.scope` je `host`). Teploty, ventilátory, frekvencie a throttling opisujú hostiteľa a hovoria
`container`.

Zdokumentované súbory jadra; overené len na zaznamenaných stromoch v testoch, zatiaľ nie na bežiacom linuxovom počítači.

### Kde ich konzola ukazuje (4.8.0)

Administrátor celej inštalácie vidí údaje na dvoch miestach. Ostatní z nich nevidia nič a inštalácia bez kolektora (konzola
tenanta) to povie jedným riadkom namiesto panela.

**Stav, Tento server, „Tento počítač“** (číta sa každých 10 sekúnd, kým je Stav otvorený, a s minútovým čítaním):

* Karty: vyťaženie procesora (s najvyťaženejším CPU, priemernou záťažou, vlastným podielom DENIS na jednom CPU a poznámkou, keď
  jadro od posledného čítania obmedzilo frekvenciu), využitá pamäť, využitý swap, voľné miesto (jedna karta pre databázu a
  zálohy, alebo po jednej), ako dlho beží počítač a ako dlho DENIS (oddelene), teplota (najteplejší senzor) a či sú hodiny
  synchronizované.
* Jeden graf posledných 10 minút s tromi pásmami na jednej časovej osi: *Paketov za sekundu* (čiara), *Najvyťaženejší procesor* v
  percentách (čiara, pevne 0 až 100) a *Stratené pakety za sekundu* (stĺpce, len kde je nad nulou). Každé pásmo má vlastnú
  mierku a aktuálnu hodnotu; druhá os neexistuje. Jedna veta pod grafom ho číta („Za posledných 10 minút sa nestratil žiadny paket.“
  alebo „Packets were lost for 10 s, 2 min ago. The busiest CPU was at 97 % then. One CPU was the limit, not the whole
  computer.“), pretože straty vedľa najvyťaženejšieho CPU sú otázkou, na ktorú spoločná os odpovedá. Server, ktorý plní
  `series.packets_per_s` a `series.losses_per_s`, urobí graf plný už pri otvorení stránky; starší server to nerobí a stránka
  potom obe pásma kreslí z počítadiel, ktoré Stav už číta (prijaté rámce a rámce zahodené zachytávaním DENIS alebo sieťovou
  kartou), zbieraných, kým je stránka otvorená, takže začínajú prázdne a zapĺňajú sa. Reštart, odstránené rozhranie alebo
  medzera dlhšia než minúta a pol čiaru ukončí; nikdy sa nenakreslí špička.
* Za *Procesor po jadrách* nasleduje jeden riadok, „DENIS môže použiť: CPU 0 až 15 (všetky).“, z CPU, na ktorých smie proces bežať.
* *Procesor po jadrách*: jeden riadok na logické CPU s jeho vyťažením (jadro na 90 % a viac je zvýraznené a číslo sa vždy píše),
  jeho frekvencia, kde sa ponúka, a **P** alebo **E** pre výkonné a úsporné jadrá, kde to jadro systému povie. Kde nie, žiadne
  písmená sa neodhadujú a dôvod sa napíše raz.
* *Sieťové rozhrania*: rozhrania, na ktorých DENIS zachytáva, prvé (linka, rýchlosť, ovládač, kedy prišiel posledný rámec,
  **Karta prijíma**, **DENIS číta** a **Neprečítané**, všetko v rámcoch za sekundu), ostatné v zbalenej časti. Rozhranie **bez
  linky ukazuje „Bez linky“**, nikdy rýchlosť. Rýchlosť, ktorú ovládač hlási ako pevnú hodnotu, sa píše **„(hlásené
  ovládačom)“** a riadok pod tabuľkou hovorí, že nehovorí, čo bolo dojednané. Pod zachytávaným rozhraním sa objaví jedna z dvoch
  viet, keď platí: **tichá linka** (ani karta nepočíta rámce; nikdy porucha) alebo **karta počíta rámce, ktoré DENIS nečíta**
  (porucha: zachytávanie na tom rozhraní mohlo uviaznuť). Obe počítadlá sa čítajú o chvíľu od seba, takže malý rozdiel porucha
  nie je. Oba stĺpce sa ukazujú len, keď server má počítadlo karty (`interfaces[].card_rx_per_s`).
* *Záťaž na worker zachytávania*: rozhranie, worker, rámce za sekundu, jeho CPU („38 % jedného CPU“) a či čakal na analýzu
  („čaká teraz“, „čakal 6 krát od štartu“ alebo „nie“). Ukazuje sa, len keď má rozhranie viac než jedného workera.
* Karta teploty hovorí v druhom riadku, či sa procesor od posledného čítania spomalil.

Každý údaj, ktorý nie je dostupný, ukazuje namiesto čísla dôvod slovami, nikdy nulu: dôvody sú tie z tabuľky vyššie (*Iba na
Linuxe*, *Tento počítač to neponúka*, *Tento počítač nedovolí DENIS to čítať*, *DENIS to nedokázal prečítať*, *V kontajneri sa
nezobrazuje*, *Meria sa*). V prvej sekunde po štarte panel povie, že údaje ešte nie sú pripravené, a skúsi znova. Vo virtuálnom
stroji alebo kontajneri riadok povie, čo údaje opisujú.

**Nastavenia, Tento počítač**: operačný systém a verzia, jadro, procesor a počet logických CPU, nainštalovaná pamäť, či DENIS
beží na počítači, virtuálnom stroji alebo v kontajneri, sieťové adaptéry s ovládačmi a zoznam údajov, ktoré tento počítač
neponúka, každý s dôvodom. Číta sa pri otvorení stránky.

Overené na zaznamenaných stromoch v testoch konzoly (`tools/host-panel-test.mjs`); na bežiacom linuxovom počítači so skutočným
prehliadačom zatiaľ nepozreté.

## Varovania Stavu, ktoré ukazujú na údaje, ktoré nevidíte

Stránka **Stav** uvádza najprv problémy obyčajnými slovami a `denis_health_warnings` ich počíta. Časť databázy, ktorú pri
stavbe stránky nemožno prečítať, sa povie („Part of the database could not be read for this page“), nikdy sa neukáže ako „nič
nie je zle“; od 4.6.2 to platí pre každé čítanie stránky. Keď sa nedajú prečítať vynucovacie akcie, stránka povie, že DENIS
nevie povedať, či sú porty vypnuté alebo sú akcie po termíne či sa ich nepodarilo odstrániť, a keď sa nedajú prečítať
notifikačné kanály, povie to tiež. Toto sú tie, ktoré znamenajú, že DENIS funguje, ale niečo z toho, čo by mal vidieť, chýba:

| Varovanie hovorí | Význam a čo robiť |
|---|---|
| Analyzátor paketov spadol na N paketoch | Parser zachytil paniku na pakete, preskočil ho a pokračoval, takže ten paket sa neanalyzoval. Detekciu môže obchádzať neobvyklý alebo zámerne chybný paket. Uchovajte log služby a nahláste to; reštart príčinu neodstráni. |
| Vzdialení agenti posielajú záznamy s časom, ktorému DENIS nemôže veriť | Hodiny agenta sú viac než 1 hodinu pred masterom, alebo sú jeho záznamy staršie než 7 dní; tie záznamy sa zahadzujú. Varovanie menuje každého agenta, koľko záznamov sa zahodilo a kedy. Nastavte na tom stroji čas (zapnite NTP); potom sa znova prijíma. Ukazuje sa, kým k zahodeniu došlo za poslednú hodinu. |
| Niektoré prepínače vrátili len časť svojich tabuliek SNMP | Tabuľka bola priveľká na prečítanie v bezpečnostných limitoch (riadky, čas alebo bajty). Z topológie môžu chýbať porty, MAC adresy alebo susedia, takže zariadenie môže vyzerať odpojené. Karta switcha ukazuje „Neúplné údaje“ a menuje tabuľky. |
| Vyrovnávacia pamäť signálov zachytávania bola N-krát plná | Medzi dvoma kontrolami prišlo viac ARP a DHCP signálov, než buffer pojme (napríklad DHCP záplava alebo sweep). Konflikty adries a falošné ARP či DHCP servery sa držia pred bežnými požiadavkami, takže zahodené bolo väčšinou rutinné. |
| Zachytávanie paketov muselo N-krát čakať | Front pozorovaní čakajúcich na uloženie sa zaplnil, takže zachytávanie na chvíľu prestalo čítať pakety a sieťová karta mohla niektoré zahodiť. Databáza alebo disk je pomalý: pozri [Keď databáza nestíha](#keď-databáza-nestíha). Ukazuje sa hodinu. |
| N okien prevádzky bolo zahodených | Desaťsekundové súhrny prevádzky sa zahodili, lebo časť, ktorá prevádzku ukladá, zaostávala; tie toky chýbajú v pohľadoch na prevádzku. Rovnaká príčina a sekcia. Ukazuje sa hodinu. |
| Nevytvára sa žiadna záloha: miesto na zálohy na inom disku sa nedá použiť (4.10.0) | Disk zvolený cez `denis storage backups --to` nie je pripojený, je len na čítanie, alebo drží priečinok inej inštalácie; ak je disk preč, zmeňte miesto v Nastavenia, Dáta, Úložisko a disky. Varovanie menuje príčinu (`storage_not_mounted`, `storage_read_only`, `storage_marker_mismatch`). DENIS beží ďalej a zálohy nezapisuje inam. Pozri [Zálohy na inom disku](#zálohy-na-inom-disku-4100-experimentálny). |
| Disk s údajmi DENIS je teraz len na čítanie (4.10.0) | Disk, na ktorý sa údaje presunuli (`denis storage move`), sa za behu DENIS zmenil na len na čítanie, často po chybe disku. Nič sa neukladá. Kód `storage_read_only`. Pozri [Uchovávanie údajov na inom disku](#uchovávanie-údajov-na-inom-disku-denis-storage-4100-experimentálny). |
| N oznámení sa za poslednú hodinu nepodarilo doručiť | Prijímateľ ich odmietol, alebo bolo upozornenie priveľmi staré, keď sa dalo poslať. Vzdávajú sa, sú vypísané v Nastavenia → Notifikácie → Doručenia a odtiaľ sa dajú poslať znova. |
| Oznámenia pre kanál čakajú už N | Najstaršia správa kanála čaká viac než 15 minút, lebo prijímateľ nie je dosiahnuteľný alebo ju neprijíma. Posielajú sa znova automaticky. |
| N oznámení sa nezaradilo do frontu, lebo ich čakalo príliš veľa | Dlho nefunkčný kanál dosiahol 1 000 čakajúcich správ (20 000 pre všetky kanály); upozornenia sú stále v konzole. |
| Hlásenia agentov (riadok služby) | Agenti sú zaregistrovaní, ale 6 hodín žiadny nehlásil. Upozornenie. Dve demo lokality sa nepočítajú. |
| Ukladanie zariadení a pozorovaní (alebo spojení východ-západ, alebo mien pasívneho DNS) do databázy zlyhalo N-krát | Zápis do databázy zlyhal v posledných 15 minútach: čo sa vtedy videlo, nie je uložené. Skontrolujte voľné miesto na disku a databázu (na PostgreSQL: prijíma primárny zápisy?); log služby menuje chybu. Kým zápisy zlyhávajú, riadok služby **Zápisy do databázy** sa posudzuje z posledného vyprázdnenia bez nového zlyhania. |
| Posledná záloha potrebovala *čas* na skopírovanie databázy a zápisový žurnál databázy … medzitým narástol na *veľkosť* (4.5.4) | Upozornenie, SQLite. Posledná záloha od štartu DENIS trvala 10 minút alebo viac, alebo súbor `denis.db-wal` počas nej dosiahol 1 GiB. Zaznamenávanie počas kópie pokračovalo; log sa po nej zloží späť. Skontrolujte voľné miesto: log to miesto potrebuje pri každej zálohe. Ukazuje sa, kým sa DENIS nereštartuje alebo ďalšia záloha nie je rýchla a malá. |
| Týchto tenantov sa pri spustení DENIS nepodarilo načítať a nebežia (4.6.1) | Master MSP s tenantmi: tenant, ktorého databáza alebo nastavenia sa pri štarte nedali otvoriť, nebeží a jeho konzola a agenti dostávajú HTTP 503, kým sa DENIS nereštartuje. Log hovorí pre každého prečo (kód `tenants_not_loaded`). |
| Títo pozastavení tenanti nebežia, lebo chýba súbor ich databázy (4.10.1) | Pozastavený tenant sa pri štarte načíta, aby sa jeho časované vynucovacie akcie aj tak skončili. Keď jeho databázový súbor tam nie je, DENIS namiesto neho neurobí prázdny: vráťte súbor alebo pripojte disk, na ktorom je, a reštartujte DENIS (kód `tenant_database_missing`). Ak sú údaje navždy preč, `denis tenant resume <id>` a reštart začnú s prázdnou databázou. |
| DENIS pri štarte nemohol vytvoriť svoje riadiace úložisko … (4.9.0, kód `control_store_not_durable`) | `control.db` sa pri štarte nedal vytvoriť v dátovom priečinku (priečinok, do ktorého DENIS nesmie zapisovať, jeho oprávnenia). DENIS beží ďalej, ale každá zmena operátorov, zákazníkov MSP, tenantov a podpisového kľúča MSP sa odmieta (`503 control_store_not_durable`), namiesto toho, aby sa držala v pamäti do reštartu. Dajte službe DENIS právo zápisu do dátového priečinka a reštartujte DENIS. Pozri [Viacnájomnosť](multi-tenancy.md#účty-operátorov-msp). |
| Dekódovanie priemyselných protokolov je na tomto kolektore vypnuté (4.6.2) | Poznámka, nie problém: niekto ho vypol v *Nastavenia → Zachytávanie → Sieťové rozhranie → Rozšírené → Priemyselné protokoly*, alebo spustil DENIS s `--industrial-decoding=false`. Priemyselné protokoly sa nedekódujú a priemyselné pravidlá nevidia nič nové; evidencia prevádzky, LLDP a CDP sú nedotknuté. Poznámka odkazuje na nastavenie a zmizne, len čo sa dekódovanie zase zapne (kód `industrial_decoding_off`; `/metrics` `denis_industrial_decoding 0`). |
| Zápisový žurnál databázy … má *veľkosť* (4.5.4) | Upozornenie, SQLite. `denis.db-wal` má teraz 1 GiB alebo viac. Zloží sa späť, keď nič nečíta starší stav databázy; ak zostane taký veľký, hľadajte program, ktorý drží databázu otvorenú (iný príkaz `denis`, nástroj na kopírovanie alebo zálohu) a skontrolujte voľné miesto. |
| Časť databázy sa pre túto stránku nepodarilo prečítať | Stránka Stav nedokázala prečítať štatistiky databázy alebo nastavenia záloh. Zvyšok stále ukazuje; údaje, ktoré potrebujú databázu, sú prázdne. |
| Pravidlo *X* je zapnuté, ale táto verzia DENIS ho nevie spustiť (4.10.1) | Pravidlo uložila iná verzia alebo sa zmenilo mimo konzoly a jeho podmienky tu nie sú platné. Nič nevyvoláva. Otvorte ho v Pravidlách, opravte, čo editor menuje, a uložte, alebo ho vypnite. |
| Zoznam hardvérových adries používaných viacerými zariadeniami sa nedá prečítať (4.10.1) | Uložené nastavenie je poškodené alebo databáza neodpovedala. DENIS nevie určiť, ktoré hardvérové adresy sú zdieľané, preto odmietne každú akciu, ktorá pomenúva zariadenie jeho hardvérovou adresou. Akcia na porte switcha alebo na adrese stále funguje. Ak varovanie zostane, hoci databáza funguje, obnovte nastavenie zo zálohy. |
| Uložená kópia zoznamu hrozieb sa nedá prečítať (4.10.1) | Uložený zoznam je poškodený. DENIS proti tomu zoznamu nič neporovnáva; ostatné zoznamy fungujú ďalej. Obnovte ho v Nastavenia, Dáta, Zdroje zoznamov hrozieb. DENIS ho tiež sám znova stiahne pri ďalšej kontrole, každých 6 hodín. |
| Učenie celej siete je pozastavené už … (4.10.1, kód `learning_paused`) | Niekto pozastavil *Reštartovať režim učenia* na stránke Pravidlá. Pozastavenie zastaví odpočet, nie ticho: DENIS nevyvolá upozornenie pre žiadne zariadenie, kým človek obdobie nepokračuje alebo neukončí. Po 7 dňoch to hovorí aj zoznam *Vyžaduje pozornosť* na Prehľade. |
| *Úloha*: posledných N pokusov zlyhalo | Periodická úloha (Zistenia, Vzorky postoja, Plánované reporty, Sonda služby, Limity tenantov z riadiaceho úložiska, Nastavenie údržby pre notifikácie; pri Údajoch o zraniteľnostiach, aktualizácii databázy GeoIP, importe z Entra ID a Intune, importe zo skenera zraniteľností a od 4.5 pri importoch Active Directory, Jamf Pro, Microsoft Defender, AWS, Azure a Google Cloud len upozornenie) zlyhala trikrát po sebe. Čo udržiava aktuálne, je z posledného dokončeného behu. Chyba je vo varovaní a v **Práca na pozadí**. |
| Úloha na pozadí *X* zlyhala N-krát za sebou (4.5) | Jedna z úloh, ktoré zosúlaďujú pracovné položky alebo zlučujú spojené zariadenia, stále zlyháva. Chyba je vo varovaní; log služby má viac. |
| Úloha na pozadí *X* beží už … a neskončila (4.10.1) | Jeden beh úlohy na pozadí trvá viac než šesť hodín, preto sa úloha znova nespustí. Log služby menuje, čo robila naposledy; reštart služby DENIS ju spustí nanovo. |
| Passkeys sú na tejto konzole vypnuté / Uložené passkeys boli vytvorené pre *predtým* (4.5) | Povie sa pri štarte a zostane na stránke: politika prihlásenia žiada passkeys, ale pri tomto štarte sa nedajú použiť (chýba `--public-url`, alebo nová verejná adresa). Účty obmedzené na passkeys sa prihlasujú heslom, kým passkeys zase nefungujú; `denis user reset-passkeys <name>` odstráni staré passkeys účtu. Od 4.7.0 aj vtedy, keď je politika passkeys vypnutá, ale politika *povinný druhý krok* pokrýva účty, ktorých jediný druhý krok je passkey (bez autentifikačnej aplikácie): kým sú passkeys vypnuté, prihlasujú sa len heslom. Počíta sa aj účet, ktorého autentifikačná aplikácia sa nedá prečítať (DENIS nevie zistiť, že ju má). Len oznámenie; prihlasovanie sa správa ako predtým. |
| Táto databáza je staršia než tá, ktorú táto inštalácia naposledy používala (4.5) | Pri štarte bola zistená obnova zo staršej kópie (pozri vyššie). Ukazuje sa 30 dní. |
| Záložný uzol *host* používa DENIS *verzia* … (4.5) | Pohotovostný uzol PostgreSQL dvojice nevie otvoriť schému databázy a neprevzal by. Aktualizujte ho. |
| Export do *cieľ* nefunguje už *čas* / Uložené nastavenia exportu SIEM neprejdú kontrolami tejto verzie (4.5) | Export do SIEM alebo OpenObserve zlyháva 15 minút, alebo jeho uložené nastavenia neprejdú kontrolou tejto verzie (export beží ďalej, ako je nastavený). |
| Uložené nastavenia exportu do SIEM sa nedajú prečítať (4.11.0) | DENIS nevie prečítať, čo je uložené, takže sa nič neposiela. Ukáže sa to hneď, aj keď bol export vypnutý. Zadajte nastavenia znova a uložte ich. |
| Miestna autorita TLS v *priečinok* sa nedá prečítať (4.5) | `ca.pem`/`ca.key` tam sú, ale neotvoria sa; samy sa nenahradzujú (agenti ich pripínajú). Obnovte ich, alebo zmažte oba a vytvorí sa nová. |
| N zariadení bolo zmazaných z databázy, kým ich zisťovanie ešte malo / N zariadení … bolo odstránených (4.5, odporúčanie) | Živý inventár zahodil riadky, ktoré databáza už nemala, alebo prechod starnutím takmer plnej lokality odstránil zariadenia, na ktoré nič neodkazuje. Keď ich znova uvidí, vrátia sa ako nové zariadenia. |
| Hlásenia týchto agentov sa cestou stratili / Vzdialení agenti zahodili N záznamov tokov / Dva kolektory sa hlásia ako ten istý agent (4.5) | Medzera v postupnosti hlásení agenta (od 4.5.4 z evidencie dávok, takže ju reštart mastera nevymaže; ukazuje sa deň, s počtom hlásení a vekom poslednej medzery), záznamy, ktoré vytlačili jeho plné buffre, kým ich master nevedel prevziať, alebo dva procesy s jedným id agenta (klonovaný stroj). |
| Hlásenia týchto lokalít boli na tomto masteri prerušené / zlyhali pri každom pokuse a boli odložené / tento master ich odmietol (4.5.4) | Časť alebo celé hlásenie, ktoré vzdialená lokalita poslala, v tejto databáze nie je. Každé varovanie menuje lokality s počtom a vekom najnovšieho prípadu, deň; **Lokality** vypisujú každý prípad za posledných 7 dní s časovým rozpätím a dôvodom. Pozri [Medzery v tom, čo vzdialená lokalita nahlásila](#medzery-v-tom-čo-vzdialená-lokalita-nahlásila). |
| DENIS nemohol tieto prepínače prečítať z tohto servera pri N čítaniach za sebou (4.6.0) | Tri alebo viac pokusov po sebe prečítať zapnutý switch zlyhali. Tento server nedostáva odpoveď; to nehovorí, že switch je dole. Skontrolujte adresu, údaje SNMP a trasu z tohto servera ([Riešenie problémov](troubleshooting.md)). |
| Uložená adresa týchto integrácií obsahuje používateľské meno alebo heslo: … (4.10.0, kód `address_with_credentials`) | Integrácia bola uložená skôr, než DENIS takú adresu začal odmietať. Funguje ďalej. Otvorte každú v *Nastaveniach*: adresa sa ukáže bez tej časti. Zadajte údaje do polí na to určených, uložte a heslo zmeňte, lebo ho môžu obsahovať skoršie zálohy a kópie. |
| N akcií, ktoré DENIS urobil cestou, ktorú už nepoužíva, nemá čas konca (4.7.0, kód `nac_no_end`) | Dva druhy záznamov, ktoré žiadna úloha neukončí: úlohy expirácie a zosúladenia ich nechávajú, takže to môže len človek. Porty switchov, ktoré vypla prvá správa portov (4.0 a 4.1), a bloky vytvorené cez vlastnú požiadavku Block konektora (do 4.6, v zozname označené „Stará požiadavka Block“). Poznámka počíta stále platné záznamy podľa druhu a konektora. Akcie portov uvoľnite v *Sieť* → *Reakcia* → *Momentálne blokované systémom DENIS*; kde to DENIS už nevie (switch bol odstránený, nemá údaj na zápis, má inú adresu alebo sa port premenoval), zatvorte záznam cez *Vyriešené ručne*. Bloky starej požiadavky Block sa od 4.9.0 uvoľňujú na zariadení ručne a potom zatvoria cez *Vyriešené ručne*. Poznámka tesne pred ňou v zozname, „N enforcement actions by DENIS are in force“ (kód `nac_ports_disabled`), počíta každú platnú akciu každého druhu a končí, keď skončí každá. |
| Záznam N: DENIS nemôže uvoľniť / už neuvoľňuje / neuvoľní blokovanie … urobené cez … starou požiadavkou Block (4.9.0, kódy `nac_old_row_manual_release`, `nac_old_row_connector_gone`, `nac_old_row_no_target` a `nac_old_row_other_destination`) | Jedno varovanie na záznam (najviac desať), ktorý kontrola pri štarte 4.9.0 našla stále platný a ktorý DENIS neuvoľňuje: od 4.9.0 neuvoľňuje žiadny z nich (`nac_old_row_manual_release`; bloky klientov UniFi sa namiesto toho menia na bežné akcie) a tri prípady menuje osobitne: jeho konektor bol odstránený alebo je druhu, ktorý táto verzia nepozná (`nac_old_row_connector_gone`), záznam nehovorí, čo bolo zablokované (`nac_old_row_no_target`), alebo záznam UniFi menuje iný controller alebo lokalitu, než má konektor teraz, alebo nehovorí ktorú (`nac_old_row_other_destination`: odstráňte blok na tom controlleri a lokalite, kde vznikol). Blok na zariadení odstráňte ručne (položka, ktorú DENIS vytvoril, má názov alebo komentár začínajúci `DENIS`) a potom záznam zatvorte v *Sieť* → *Reakcia* → *Momentálne blokované systémom DENIS* cez *Vyriešené ručne* (heslo, dôvod a zaškrtnutie). Varovanie zmizne po zatvorení záznamu. Pozri [Akcie bez času skončenia](enforcement.md#akcie-bez-času-konca-470). |
| Čítania prepínača meškajú (4.6.0) | Najnovšie naplánované čítanie switcha sa začalo viac než dva intervaly po termíne. Switche sa čítajú jeden po druhom, takže pomalý alebo mlčiaci switch zdržuje ostatné. |
| Počítadlá prevádzky … boli pri niektorých čítaniach vynechané (4.6.0) | Aspoň v 3 z posledných 12 čítaní switcha počítadlá trvali dlhšie než svojich 5 sekúnd a preskočili sa. Zoznam portov a topológia sa stále prečítali. |
| … neposkytuje žiadne počítadlá prevádzky, ktoré by DENIS mohol použiť (4.6.0) | Zdravie portov je zapnuté a najnovšie čítanie switcha nenašlo žiadne počítadlo bajtov (ani 64-bitové, ani 32-bitové). Port, ktorého jediné počítadlá sú 32-bitové, priveľmi malé na jeho rýchlosť pri tomto intervale, hovorí „Tento prepínač to neponúka“ vo vlastnom riadku bez tohto varovania. |
| … sa nečíta: *dôvod* (4.6.0) | Najnovší pokus z posledného intervalu nedovolila politika tejto inštalácie (politika odchádzajúcich spojení tenanta). |
| Kontroly služieb (4.6.0, kódy `checks_job_stalled`, `checks_late`, `checks_icmp_not_permitted`, `checks_store_failing`; odporúčania: `checks_passive_only`, `checks_near_limit`) | Úloha nedokončila priechod celé minúty; kontroly meškajú; tento server nesmie posielať ping (dajte službe `CAP_NET_RAW` alebo nastavte `net.ipv4.ping_group_range`); kontroly sa nedajú prečítať z databázy; server bol spustený len pasívne; uvedených je 90 a viac z najviac 100 kontrol. Každé je vysvetlené v [Kontrolách služieb](service-checks.md#varovania-stavu-kontrol-služieb). |
| Zmeny konfigurácie (4.6.0, kódy `config_partial`, `config_read_failing`; odporúčanie: `config_not_supported`) | Prečítala sa len časť časových pečiatok konfigurácie switcha; viac než 3 čítania sa nedali prečítať; switch žiadne neponúka. Neprečítané sa neporovnáva. Pozri [Zmeny konfigurácie](config-changes.md#upozornenia-a-stavy-v-stave). |

Tieto riadky Stavu vytvárajú samy kontroly a stráženie konfigurácie a ukazujú sa na stránke Stav ako v konzole; ich kódy sa
nemenia. Aj ostatné varovania nové v 4.6.0 nesú stabilný `code` (od revízie 4.6.0): `switch_unreadable`, `switch_reads_late`,
`switch_counters_skipped`, `switch_counters_not_offered`, `switch_not_allowed`, `db_migrated_without_copy`,
`backup_copy_heavy`, `db_wal_large`, `east_west_capped`, `passive_dns_capped`, `flows_unchecked`, `nac_unlisted_moves`,
`nac_ports_disabled`, `nac_no_end` (4.7.0), `nac_old_row_connector_gone` a `nac_old_row_no_target` (4.9.0),
`nac_plain_credentials`, `nac_invalid_config`, `address_with_credentials`, `msp_mirror_not_sending` a `storage_read_only`
(4.10.0), `agent_batch_interrupted`, `agent_batch_set_aside`, `agent_batch_refused`, `agent_batches_dropped`,
`agent_batches_lost`. Problémy počítača (4.8.0) sú `host_clock_unsynchronised`, `host_capture_not_reading`,
`host_swap_pressure`, `host_backup_space_low`, `host_restart_wanted` (upozornenie) a `host_figures_old` (4.10.1); pozri
[Problémy počítača v Stave](#problémy-počítača-v-stave-480). Skript porovnáva kód, nikdy vetu.

Osoba, ktorá smie čítať len niektoré lokality, vidí varovania, ktoré menujú agentov (hlásenia, ktoré chýbajú, boli prerušené,
odložené, odmietnuté alebo vzdané na lokalite, zahodené záznamy tokov, dva kolektory ako jeden agent), len pre tie lokality;
ostatné sa vynechávajú, nepočítajú sa. Počet zmien stavov vynucovania mimo tabuľky stavov DENIS sa ukazuje na stránke Stav,
nepočíta sa do odznaku ponuky.

**Tabuľky stavov.** Každý stav, ktorý DENIS drží (vynucovacia akcia, značka aktualizácie, návrh Autopilota, návrh identity,
posielanie oznámenia, pracovná položka, tenant, správa v doručovacom fronte), má dovolené zmeny v jednej tabuľke. Od 4.7.0 sa
vynucovacia akcia neposunie dopredu zmenou, ktorú jej tabuľka neuvádza: nič sa nezapíše a log to povie kódom `unlisted_move`.
Uvoľnenie, vypršanie alebo kontrola, ktorá zistí, že zmena je preč, sa nikdy neodmietne; keď nie je v tabuľke, zapíše sa,
poznačí v zázname stavu akcie a započíta na stránke Stav ako predtým. Od 4.10.1 platí to isté pravidlo pre návrhy Autopilota, návrhy identity,
oznámenia, pracovné položky a tenantov: zmena, ktorú ich tabuľka neuvádza, sa odmietne a zaloguje s týmto
kódom. Výnimkou je značka aktualizácie: neuvedená zmena sa zapíše a zaloguje ako `error`, lebo
odmietnutie by tam mohlo zastaviť aktualizáciu alebo návrat na predchádzajúcu verziu v polovici. Pozrieť sa: `grep unlisted_move` v
logu služby (`journalctl -u denis` na Linuxe). Správu v doručovacom fronte už
databázové príkazy posúvali len podľa jej tabuľky; od 4.7.0 sa posielanej správy môže vzdať len uzol, ktorý ju posiela (v
dvojici uzol, ktorého nárok prevzal druhý, už nemôže ukončiť posielanie druhého).

**Práca na pozadí** (naspodku stránky Stav, zbalená) vypisuje každú periodickú úlohu s posledným dokončeným behom, posledným
pokusom a poslednou chybou; každý riadok služby so stavom a posledným dobrým časom; a každú stráženú úlohu so stavom,
reštartami a poslednou chybou. Periodické úlohy vedú záznam v databáze (nastavenia `jobrun.<job>`), takže prežije reštart.
Keď sa samotná stránka Stav nedá prečítať (`/api/system` zlyhá), stránka povie „Stav sa nepodarilo načítať“ s dôvodom a odznak
ponuky ukáže **!**, namiesto ponechania poslednej dobrej stránky.

Tieto varovania zmiznú, keď príčina pominie. Reštart počítadlá vynuluje (nie príčinu).

## Čítanie switchov (zdravie portov, 4.6.0)

Zdravie portov je experimentálne; čo číta a ukazuje, je vo [Switchoch](switches.md#zdravie-portov-prevádzka-chyby-a-reštarty-experimentálne-460).
Pre toho, kto prevádzkuje DENIS:

* **Tabuľka Stavu *Čítania switchov*** má jeden riadok na switch v zozname: jeho zdravie portov (zapnuté, vypnuté, alebo
  nerozhodnuté pri switchi spred 4.6.0), posledné čítanie a posledné dobré, o koľko neskoro sa začalo najnovšie naplánované,
  zlyhania po sebe, čas, ktorý trval, čo sa stalo s počítadlami (prečítané, čiastočne, preskočené, neponúkané, ešte nie je čas,
  vypnuté), vzorkované porty a posledných 24 hodín (zlyhané, preskočené, nedovolené). Stavia sa z jedného riadku na pokus
  prečítať switch (tabuľka `switch_polls`), zapísaného pre každý switch so zdravím portov zapnutým aj vypnutým. Hovorí, ako sa
  tomuto serveru darí čítať switch, nikdy, či switch funguje.
* **Rozpočet čítania.** Switche sa čítajú jeden po druhom, jeden zámok na switch (opätovné čítanie pri akcii portu čaká na tom
  istom zámku). Počítadlá sa čítajú vnútri čítania switcha, hneď po zozname portov, s časovým limitom 5 sekúnd na všetky a
  jedným opakovaním na požiadavku; keď vyprší, počítadlá sú pre to čítanie „preskočené“ a zvyšok switcha sa číta ako vždy.
  Čítajú sa len, keď je posledné meranie portu staré aspoň 4 minúty, takže **Načítať teraz** hneď po naplánovanom čítaní,
  alebo interval 60 sekúnd, nepridá druhé meranie. 5 sekúnd a 4 minúty sú v 4.6.0 pevné.
* **Spomaľovanie.** Switch, ktorý zlyhal v troch naplánovaných čítaniach po sebe, sa číta len v každom druhom intervale, kým
  čítanie neuspeje; úspešné **Načítať teraz** ho hneď vráti do bežného rozvrhu. Čítanie, ktoré politika odchádzajúcich spojení
  tenanta nedovoľuje, zapíše najviac jeden riadok „nedovolené“ za interval.
* **Vysoká dostupnosť.** Switche číta len aktívny uzol; uzol, ktorý stratí prenájom, kým switch odpovedá, z toho čítania nič
  nezapíše.
* **Ďalšie čítania (4.6.0).** So zapnutým zdravím portov čítanie žiada aj údaje procesora, pamäte a PoE a so zapnutým strážením
  konfigurácie switcha Cisco tri časové pečiatky. Bežia vo vlastnej fáze s limitom 3 sekundy, ktorý leží vnútri času, ktorý
  počítadlá už mali (takže zámok switcha sa nedrží dlhšie než predtým), s jedným opakovaním na požiadavku a každá tabuľka
  orezaná na 256 riadkov. Keď počítadlá spotrebovali celý čas, doplnky sa pre to čítanie preskočia („neznáme“, nikdy 0 %).
  Čítanie nikdy nezlyhajú. Pozri [Switche](switches.md#údaje-zariadenia-procesor-pamäť-doba-behu-460).
* **Hodinové zhrnutie** beží v hodinovom retenčnom cykle na aktívnom uzle, najviac 48 hodín na switch na priechod. Zlyhanie sa
  zapíše do logu a skúsi ďalšiu hodinu; surové vzorky, ktoré pokrýva, sa držia, kým neuspeje.
  Keď sú uložené hodiny (portov alebo kontrol služieb) novšie než hodiny tohto počítača, riadok v logu povie, aby ste skontrolovali hodiny,
  a zhrnutie pokračuje od najnovšej hodiny pred hodinami počítača. Z novších hodín sa tie, ktorých surové vzorky sa ešte držia, odstránia a spočítajú
  znova, keď príde ich čas; ostatné zostávajú, takže hodiny, ktoré meškajú, nestratia žiadnu históriu.
* **Metriky**: `denis_switch_read_fail_streak` a `denis_switch_read_lag_seconds`, pozri
  [Monitorovanie samotného DENIS](#monitorovanie-samotného-denis-prometheus).
* **Záloha a obnova.** Tabuľky zdravia portov (`port_samples`, `port_last`, `switch_polls`, `infra_conditions` a od 4.6.0
  `port_link_changes`, `poe_ports`, `port_hourly`, `switch_hourly`) sú súčasťou databázy a každej zálohy; neobsahujú žiadny
  údaj (text chyby čítania sa ukladá bez tajomstiev). Komunity SNMP a heslá SNMPv3 sa zo záloh vynechávajú ako ostatné
  tajomstvá integrácií: po obnove ich zadajte znova, inak čítania tých switchov zlyhajú a po troch sa otvorí „nedá sa
  prečítať“ (najlepší odhad toho, čo operátor uvidí; neskúšané). Obnovená história končí v čase zálohy: keď je diera dlhšia než
  tri intervaly (aspoň hodina), prvé čítanie po obnove ukáže „Nie je známe: od predchádzajúceho čítania uplynulo príliš veľa času“ namiesto priemeru
  cez ňu a ďalšie čítanie sa zase meria. Stavy sú také, aké boli v čase zálohy, a posúdia sa znova od ďalšieho čítania.
* **Vymazať všetky údaje** zmaže štyri tabuľky so zvyškom inventára; odstránenie switcha zo zoznamu zmaže jeho riadky; hodinové
  orezanie dodržiava [obdobie histórie portov](#retencia).
* **Návrat.** Schéma V66 drží minimálnu kompatibilitu: na SQLite build, ktorý podlahu pozná, ale končí pri V65, otvorí databázu
  s tabuľkami zdravia portov, ako je, a nechá ich aj riadky na pokoji, takže návrat je výmena programu a história tam pre ďalšiu
  aktualizáciu zostáva ([Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)). Na PostgreSQL build pod číslom
  schémy databázy ju v 4.6.0 odmietne, nech minimum hovorí čokoľvek, a cestou späť je dump urobený pred aktualizáciou. Ak
  chcete tabuľky odstrániť ručne, pozri [Návrat z V66](#návrat-z-v66) a pre neskoršie tabuľky [V68](#návrat-z-v68).

## Kontroly služieb a zmeny konfigurácie (4.6.0, experimentálne)

Obe sú experimentálne a vypnuté, kým administrátor nepridá kontrolu alebo nezapne stráženie switcha. Čo robia, je v
[Kontrolách služieb](service-checks.md) a [Zmenách konfigurácie](config-changes.md). Pre toho, kto prevádzkuje DENIS:

* **Vysoká dostupnosť.** Kontroly spúšťa, switche číta a oznámenia vyvoláva len aktívny uzol. Výsledok, ktorý príde po tom, ako
  uzol stratil prenájom, sa zahodí, nezapíše.
* **Len pasívne.** Server spustený s `--passive-only` kontroly nespúšťa (Stav to povie); switch nastavený administrátorom stále
  číta a to čítanie nesie časové pečiatky konfigurácie, keď je stráženie zapnuté.
* **Čo kontrola posiela.** Len na uvedené ciele, z vlastných adries tohto servera, pozri
  [Bezpečnosť](security.md#kontroly-služieb-460-experimentálne). Ak filtrujete odchádzajúcu prevádzku, naplánujte pravidlo
  firewallu pre ICMP, uvedené TCP porty a DNS z tohto servera.
* **Záloha a obnova.** Tabuľky kontrol (`check_runs`, `check_state`, `check_hourly`) a zmien konfigurácie (`config_state`,
  `config_events`) sú súčasťou databázy a každej zálohy. Zoznam kontrol je nastavenie (`checks.list`) a je súčasťou nastavení;
  priemyselné nastavenie je `checks.ot_policy`. V žiadnom z nich nie je heslo, tajomstvo ani konfigurácia. Po obnove kontroly
  znova bežia od ďalšieho termínu a prvé čítanie konfigurácie switcha po obnove je zase prvé (nevytvorí udalosť).
* **Vymazať všetky údaje** zmaže tabuľky oboch; odstránenie kontroly alebo switcha zmaže jeho riadky.
* **Návrat.** Schémy V68, V69, V70, V71 a V72 držia minimum kompatibility: build 4.6.0, ktorý ich nepozná, takú databázu
  používa, ako je, a nové tabuľky, stĺpce a indexy nechá na pokoji (pozri
  [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)). Ak ich chcete odstrániť ručne:
  [V72](#návrat-z-v72), [V71](#návrat-z-v71), [V70](#návrat-z-v70), [V69](#návrat-z-v69),
  [V68](#návrat-z-v68).

## Je to vaše pripojenie, alebo DENIS?

Ikonové tlačidlo vedľa **Skenovať teraz** v hlavičke otvorí 10 až 20-sekundový **test stability pripojenia** — nie test
rýchlosti. Meria stratu paketov, jitter a latenciu na dvoch úsekoch naraz: vlastné pripojenie tohto prehliadača k DENIS a
vlastné pripojenie DENIS k vašej bráne alebo verejnému resolveru (vaša voľba v nastaveniach samotného testu — v sieti bez
prístupu na internet zvoľte „len brána“). Keďže sa merajú oba úseky, výsledok vie povedať, *ktorá strana* bola nestabilná,
nielen že niečo bolo.

Výsledok hodnotí pripojenie samostatne pre prehliadanie webu, videohovor a 1080p/4K streaming — každé má inú toleranciu straty
a jitteru, takže jedno je často v poriadku a iné na hrane alebo zlé, každé s konkrétnym číslom, ktoré ho prekročilo. Hovorí
tiež, či sa vlastná nedávna sieťová aktivita DENIS (sweep alebo sken) prekryla s testom a zhoršila veci merateľne, nemala vplyv,
alebo vôbec nebežala (počíta sa aj sweep, ktorý už bežal, keď test začal) — to je otázka, na ktorú táto funkcia odpovedá. Každý výsledok sa uloží a ukáže na stránke **Stav** s
krátkou históriou, takže vzor naprieč testami (povedzme sweep, ktorý vždy koreluje s problémom) sa časom ukáže.

## Sledovanie opravy: pracovné položky

Zistenie alebo položku z Najväčšie riziká možno zmeniť na **pracovnú položku** (*Sledovať nápravu…*, z panela zariadenia alebo
zo stránky Zistenia): vlastník, stav, termín a poznámky a voliteľne prepojený lístok Jira alebo ServiceNow (DENIS ho môže
vytvoriť, alebo existujúci prepojíte ručne). Keď bol lístok založený, ale jeho odpoveď sa stratila, ďalší pokus ten lístok nájde a prepojí namiesto založenia druhého (od 4.10.1). DENIS opravu potvrdí sám jednou z troch metód podľa toho, čo dáva pre dané
zistenie zmysel: opätovným skenom zariadenia, kontrolou, že podkladový záznam je jednoducho preč, alebo sledovaním, že
nastavený počet hodín (predvolene 24, administrátor ho vie zmeniť) nedošlo k ďalšiemu kontaktu zodpovedajúcemu problému, kým
zariadenie zostáva online. Potvrdená oprava sa sleduje 30 dní a sama sa znova otvorí, ak sa problém vráti.

Pracovná položka vytvorená zo *Súvisiacich zistení* [incidentu](incidents.md#súvisiace-zistenia) si pamätá, z ktorého incidentu
sa sleduje („From incident #12“, odkaz), a ponechá to, keď sa incident neskôr vyrieši alebo zostarne; pracovná položka
vytvorená zo stránky Zistenia alebo panela zariadenia žiadny nemá.

## Čo DENIS robí, kým je funkcia vypnutá (4.6.2)

Funkcia, ktorá je vypnutá alebo nemá na čom pracovať, na pozadí nerobí nič okrem občasného krátkeho pohľadu. Merané testom,
ktorý spúšťa úlohy na pozadí novej inštalácie (žiadny kanál, switch, vynucovacia akcia, Autopilot vypnutý, žiadne spojenie MSP)
desať simulovaných minút: asi 420 prístupov do databázy namiesto asi 1 640 (overené testom `idle_cost_tests`; zlyhá, keď sa
niektorá úloha zase rozbehne viac). Čo si môžete všimnúť:

| Úloha | Kým nečinná | Kedy začne pracovať |
|---|---|---|
| Oznámenia | čakajúce oznámenia sa stále posielajú; zoznam zariadení sa číta, len keď má kanál nové upozornenia | nezmenené |
| Doručovací front | prázdny front sa pozrie raz za minútu namiesto každých 5 sekúnd | hneď, keď DENIS zaradí správu; čakajúce opakovanie drží 5 sekúnd |
| Časované vynucovacie akcie | bez akcie v evidencii jedno čítanie každých 30 sekúnd a žiadny zápis (4.7.0; predtým každých 10 sekúnd) | úloha sa zobudí, keď akcia dostane koniec alebo skorší, a spí po najskorší koniec; akcia skončí do 10 sekúnd po termíne, najviac 30 |
| Autopilot (vypnutý) | upratovanie beží raz za hodinu namiesto každej minúty | znova každú minútu, kým je ešte otvorený, odložený alebo schválený návrh spred vypnutia, takže skončí načas |
| Odpovede Autopilota z telefónu (ntfy) | hľadajú sa raz za minútu, kým je Autopilot vypnutý alebo žiadny spárovaný kanál ntfy neschvaľuje | každých 5 sekúnd, keď niektorý schvaľuje |
| Čítanie switchov | bez switcha v zozname jedno čítanie zoznamu každých 30 sekúnd a úplný priechod každých 10 minút | switch uložený do zoznamu sa číta pri ďalšom priechode |
| Spojenie MSP | bez spojenia alebo pri vypnutom sa spojenie číta každých 10 sekúnd namiesto 2 | párovanie v konzole sa pripojí hneď; z príkazového riadka do 10 sekúnd |

## Aká veľká môže byť jedna inštalácia?

Merané na jednom notebooku (8 jadier, SQLite, release build, syntetická lokalita), nie na serveri a bez skutočných
prehliadačov, preto to čítajte ako rádový odhad:

| Zariadenia v jednej databáze | Používatelia konzoly súčasne | Výsledok |
|---|---|---|
| do 10 000 | do 4 | pohodlné: 2-sekundový zapisovací cyklus skončí pod 0,2 s a stránky konzoly odpovedajú výrazne pod sekundu |
| do 1 000 | 16 | pohodlné |
| 10 000 | 16 | zapisovací cyklus trvá do 1,9 s (celý cyklus) a stránky do 1,3 s |
| 50 000 | 1 občasný | zapisovací cyklus trvá 1,1 s, najhoršie 1,9 s; so štyrmi používateľmi zaostáva. Nepodporované |

Tieto čísla sú spred 4.10.1, keď všetka práca zdieľala jedno databázové spojenie: jedna pomalá stránka (zoznam zariadení pri 50 000 trvá 0,25 až 0,45 s, report až 1,5 s) zdržiavala zápisy za sebou. Samotný engine limitom nebol. Od 4.10.1 majú čítania zoznamov a detailov vlastné spojenie (vyššie) a zápisy už nezdržujú; tabuľka sa znova nemerala. Zásoba viacerých čítacích spojení nie je postavená (prototyp v testovacom prípravku držal zapisovací cyklus na 0,3 až 0,4 s so 16 používateľmi pri 50 000 zariadeniach). Oddelené databázy (jedna na tenanta) majú oddelené spojenia; viac lokalít v jednej databáze sa nemeralo.

**So živým zachytávaním (4.5.1).** Druhá sada meraní spustila naraz celý reťazec na tom istom notebooku: syntetickú prevádzku
35 000 rámcov za sekundu, detektor, 2-sekundový zapisovací cyklus a čítačov konzoly (jednotlivé 60-sekundové behy na
zaneprázdnenom stroji, takže rozdiely pod asi 30 % sú šum):

| Zariadenia | Čítači konzoly | Najdlhší zapisovací cyklus | Zoznam zariadení (95. percentil) | Špička pamäte |
|---|---|---|---|---|
| 20 000 | 0 / 4 / 16 | 0,6 / 1,1 / 1,9 s | - / 0,26 / 0,53 s | 0,6 / 1,2 / 1,4 GB |
| 30 000 | 0 / 4 / 16 | 0,9 / 1,2 / 2,3 s | - / 0,35 / 0,79 s | 0,8 / 1,9 / 2,0 GB |

V žiadnom z týchto behov sa nestratil rámec. Pred 4.5.1 bol najdlhší zapisovací cyklus pri týchto veľkostiach 3,3 až 3,9 s,
pretože čakal za dlhými zápismi spojení a mien pasívneho DNS a za periodickým ukladaním detektora; tie teraz idú do databázy po
malých krokoch. Pri 149 000 rámcoch za sekundu a pri 50 000 zariadeniach sa rovnaké nastavenie s 4.5.1 neopakovalo a treba ho
čítať z údajov 4.5.0, ktoré sa tam zastavili. **Overené do 30 000 zariadení pri 35 000 rámcoch za sekundu. Čítajte to ako
najväčšiu veľkosť, pri ktorej sa jedna inštalácia SQLite na tomto notebooku preukázala; ďalej nie je zmerané.** Čítači tohto
testu pri každom volaní načítajú celý zoznam zariadení, ako konzola bez stropu, a každé dekódovanie je veľké: pre 30 000
zariadení s viacerými ľuďmi v konzole rátajte s 2 GB pamäte a viac. Volania stavu a expozície konzoly, ktoré 4.5.1 číta bez
dekódovania každého zariadenia, v samostatnom teste samotného servera zostávajú okolo 0,1 až 0,3 GB.

**Čo je táto tabuľka, obyčajnými slovami.** Pochádza zo syntetického testovacieho prípravku, nie zo skutočnej siete, a čísla sú
orientáciou, nie sľubom:

* Prevádzka sú **generované rámce podané zachytávaciemu workeru**. Žiadna sieťová karta, ovládač ani jadro, takže „nestratil sa
  rámec“ znamená, že sa nestratil *vnútri DENIS*. Strata v jadre alebo ovládači na skutočnom rozhraní sa nepočíta: prípravok má
  len vlastné softvérové počítadlá DENIS.
* **Pozorovania DNS sa vkladajú pred detektor**, neparsujú sa z paketov.
* **Čítači konzoly volajú úložisko priamo, nie cez HTTP.** V ich čase nie je webový server, TLS, prihlásenie ani prehliadač,
  takže skutočné stránky sú pomalšie než údaje.
* **„Najdlhší zapisovací cyklus“ je čas samotného zápisu do databázy** (`FlushPlan::write`, krok, ktorý ukladá zmenené
  zariadenia), nie celý cyklus s detektorom a vzorkovaním okolo.
* Každá bunka je **jeden 60-sekundový beh** na jednom notebooku, ktorý robil aj iné veci. Rozdiely pod asi 30 % sú šum;
  neporovnávajte bunky medzi sebou ako trend.

**PostgreSQL nie je zrýchlením pre jednu lokalitu.** Zostáva voľbou pre vysokú dostupnosť. Zápis zmeneného zariadenia je jedna
obrátka a PostgreSQL potvrdzuje raz na blok: zapisovací cyklus (`FlushPlan::write`) podáva zmenené zariadenia úložisku v blokoch
do 500 (`save_assets_batch`) a PostgreSQL potvrdí každý blok ako jednu transakciu (asi 4 ms na obrátku oproti 0,1 ms na
SQLite). Zmerané údaje sú však **spred** tohto: boli urobené, keď zapisovací cyklus ešte potvrdzoval raz na zariadenie, na
testovacom nastavení (PostgreSQL v Dockeri na notebooku, teda pomalší než natívny server): 1,5 s pri 10 000 zariadeniach bez
používateľov a nad 2-sekundový cyklus pri 50 000. Blokový zápis **sa znova nezmeral**, takže odhad asi 5 000 zariadení na
lokalitu na PostgreSQL je **staré meranie na starej zapisovacej ceste**; dnes je pravdepodobne konzervatívny a na serverovom
hardvéri neoverený.

### Medzery v tom, čo vzdialená lokalita nahlásila

Vzdialený agent posiela pozorovania v číslovaných hláseniach a hlásenie posiela znova, kým ho master nepotvrdí. Od 4.5.4
master zapisuje jeden riadok na hlásenie do evidencie (tabuľka `agent_batches`): ktorá lokalita, ktorý beh a číslo, SHA-256
tela, časové rozpätie záznamov a **ako ďaleko sa s ním master dostal**. Samotné hlásenie sa neukladá. Evidencia robí tieto
prípady viditeľnými a obmedzenými:

| Čo sa stalo | Čo master robí | Čo vidíte |
|---|---|---|
| Master sa počas uplatňovania hlásenia zastavil alebo zlyhal (pád, reštart, chyba databázy) | Agent hlásenie pošle znova. Master pokračuje za poslednou začatou časťou. Časť začatá, keď sa zastavil, sa **neuplatní znova** (nevie povedať, či skončila, a nič sa nikdy nepočíta dvakrát); všetko po nej sa uplatní. | Hlásenie je uvedené ako neúplné s chýbajúcou časťou (napríklad „záznamy tokov“). Ak sa zastavil pred začiatkom akejkoľvek počítanej časti, opätovné poslanie uplatní všetko a nič sa neuvádza. |
| Master sa zastavil a agent hlásenie už neposlal (vzdal to, alebo ho preinštalovali) | Po 6 hodinách bez opätovného poslania sa hlásenie uzavrie. | Uvedené ako „interrupted and not sent again“ od časti, kde sa zastavilo. Predtým, od 10 minút, ako „waiting for the site to send it again“. |
| Hlásenie zlyhalo 10-krát po sebe chybou programu (panika), aj cez reštarty mastera | Odloží sa: agentovi sa povie, aby ho zahodil, a nič ďalšie z neho sa neuplatní. Chyba vnútri jednej počítanej časti stojí len tú časť: opätovné poslanie ju vynechá a uplatní zvyšok. | Uvedené ako „set aside“. Uchovajte log služby a nahláste to. |
| Hlásenia nikdy neprišli (agent ich zahodil: master bol priveľmi dlho preč, hlásenie bolo priveľké alebo odmietnuté) | Ďalšie hlásenie, ktoré príde, ukáže dieru v číslach. | Uvedené ako „N reports never arrived“ s časovým rozpätím medzi hlásením pred a po. |
| Pod číslom, ktoré už jedno má, prišlo druhé, iné telo | Odmietne sa (jedno číslo, jedno telo). Ak bolo prvé telo ešte nedokončené, uzavrie sa ako neúplné. | Uvedené ako „refused“. Obvyklou príčinou sú dva kolektory s konfiguráciou jedného agenta (klonovaný stroj s frontom). |

Kde: **Lokality** ukazujú pod časom posledného hlásenia lokality „Incomplete data: N“ s jedným riadkom na prípad (časové
rozpätie, dôvod, číslo hlásenia) 7 dní; **Stav** varuje deň; zvonček dostane oznámenie kategórie *agent* na lokalitu (najviac
jedno za hodinu, opakovania započítané), ktoré nasleduje vaše notifikačné kanály ako každé oznámenie. Samotný čas „posledného
hlásenia“ lokality to nepovie: lokalita môže hlásiť každých pár sekúnd a aj tak mať medzeru.

Čo to nerobí (zdokumentované): nevracia chýbajúcu časť a nerobí trvalou vlastnú pamäť detektora. Počty objemu a základných
profilov sa držia v pamäti a ukladajú podľa rozvrhu detektora, ako pri miestnom zachytávaní, takže pád mastera môže stratiť ich
pár minút pre hlásenia, ktoré evidencia nazýva uplatnenými. Krok, ktorého dokončenie sa nedalo zapísať (databáza vtedy zmizla),
sa považuje za prerušený: evidencia sa mýli na stranu „neúplné“, nikdy na stranu dvojitého počítania.

Riadky evidencie sa uchovávajú 7 dní po poslednej zmene, orezávajú sa každú hodinu. Na lokalitu najviac najnovších 2 000
riadkov hlásení uplatnených celých (pri hlásení každých 15 sekúnd asi 8 hodín; slúžia len na rozpoznanie opätovného poslania) a
najviac najnovších 20 000 ostatných, takže medzera zostane uvedená svojich 7 dní (od 4.6.0; predtým sa uplatnené riadky počítali
do tých istých 2 000 a medzeru vytlačili asi po 8 hodinách). Pri asi 150 bajtoch na riadok je to najviac asi 3 MB na lokalitu
(najlepší odhad, nezmerané). Zmazanie lokality zmaže jej riadky. **Lokality** a **Stav** čítajú najviac 100 prípadov na
lokalitu (Lokality vypisujú najnovších 20), takže jedna lokalita s mnohými odmietnutými hláseniami neskryje ostatné; keď sa
evidencia nedá prečítať, **Lokality** aj tak vypisujú lokality a povedia, že nevedia povedať, čo chýba.

## Aktualizácia

DENIS sa vie aktualizovať z vydaní na GitHube (alebo, keď GitHub nie je dostupný, z náhradného hostiteľa), najprv so zálohou,
a z konzoly vie aktualizovať vzdialených agentov ([Aktualizácie](updates.md)). Ručná aktualizácia:

1. Urobte zálohu (vyššie).
2. Nahraďte program `denis` a reštartujte službu. Na linuxovej službe nainštalovanej cez `install.sh` stačí spustiť najnovší
   `install.sh` znova: urobí oba kroky ([Nasadenie](deployment.md#inštalácia-na-server-s-linuxom-trvalá-služba)).

Databáza sa povýši na mieste, v jednej transakcii na štart na SQLite aj PostgreSQL (4.5; predtým SQLite potvrdzoval každý krok
zvlášť): krok, ktorý zlyhá, alebo pád uprostred povýšenia nechá databázu na verzii pred štartom, ktorú program, ktorý ste
spúšťali predtým, stále otvorí. Krok sa môže spustiť dvakrát: stĺpec, tabuľka alebo index, ktorý pridáva a už tam je (databáza
ručne vrátená na staršiu verziu), sa vynechá namiesto zlyhania štartu.

**Databáza novšia než program** (4.6.0, SQLite): závisí to od jej minima kompatibility, najstaršieho DENIS, ktorý ju ešte vie
používať ([Aktualizácie](updates.md#návrat-bez-obnovy-od-460)).

* Minimum tento program dovoľuje: databáza sa otvorí a používa, ako je. Nič sa nemigruje a číslo formátu sa nezapíše; jedno
  varovanie v logu to povie a `GET /api/health` ukazuje `ha.schema` (`version` nad `build`).
* Minimum je nad týmto programom, alebo databáza nemá čitateľné minimum: odmietne sa skôr, než sa v súbore čokoľvek zmení (ani
  režim journalu), so správou, ktorá zachováva slová, ktoré nástroje hľadajú, a menuje potrebnú verziu:
  `database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way
  this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with
  its secrets.key`. Program pred 4.6.0 odmieta každé novšie číslo formátu. Na PostgreSQL sa novšie číslo schémy v 4.6.0
  odmieta, nech minimum hovorí čokoľvek.

**Kópia pred povýšením** (4.6.0, SQLite). Program, ktorý povyšuje databázu, najprv zapíše jej overenú kópiu, presne takú, aká
bola, do `<data dir>/backups/` (tenanti: `backups/tenants/<id>/`; databáza otvorená príkazom bez dátového priečinka: priečinok
`backups` vedľa nej) s názvom `denis-before-<version>-<time>.db`, len pre vlastníka. Na priečinok sa uchováva najnovších päť;
`pre-migration.json` v tom istom priečinku zaznamenáva, ktorá kópia patrí ktorému povýšeniu. Počas povyšovania drží zámok
(`.pre-migration.lock`): druhý program DENIS, ktorý chce povýšiť tú istú databázu, čaká do dvoch minút a potom sa zastaví s
„another DENIS program is upgrading this database“. Ak iný program zapíše do databázy medzi kópiou a povýšením, kópia sa urobí
znova; po troch kolách sa štart zastaví s „another DENIS program is writing to this database“ a nič sa nezmení (najprv zastavte
druhý program). Ak v tom priečinku nie je voľný dvojnásobok veľkosti databázy, alebo kópia neprejde kontrolou, **databáza sa
nepovýši a štart zlyhá**; program, ktorý ste spúšťali predtým, ju stále otvorí. `DENIS_MIGRATE_WITHOUT_COPY=1` (len prostredie)
povýši bez kópie na vlastné riziko: návrat na predchádzajúcu verziu potom nevie tú databázu obnoviť a Stav aj log to povedia.
Kópia sa nerobí z novej, pamäťovej alebo aktuálnej databázy, z importu alebo zálohovej kópie, ktorá sa otvára, ani na
PostgreSQL (pred aktualizáciou mimo vstavaného aktualizátora si urobte `pg_dump` sami).

**Návrat zo 4.4.** Schéma V57 (4.4, počty skúšobného režimu, ktorý 4.4.1 odstránil: žiadne pravidlo sa už do skúšky dať nedá,
stĺpec zostáva) pridáva jeden stĺpec, `rule_outcomes_daily.trial` (`INTEGER`/`BIGINT NOT NULL DEFAULT 0`, na SQLite aj
PostgreSQL), a nič iné; samotné záznamy o skúškach sú v uložených pravidlách (nastavenie `rules`, pole `rule_modes`), ktoré
migráciu nepotrebujú. Návrat na 4.3 teda znamená obnoviť zálohu urobenú pred aktualizáciou (aktualizácia to pri zlyhaní robí
sama); databázu už na V57 4.3 odmietne („newer than this build“) namiesto otvorenia. Ak musíte 4.3 spustiť na databáze V57 bez
zálohy, stĺpec 4.3 neublíži a môže zostať; ručné vrátenie schémy: zastavte DENIS a nastavte ju na 56: SQLite
`PRAGMA user_version = 56;`, PostgreSQL `UPDATE schema_version SET version = 56;`. Neskoršia inštalácia 4.4 alebo novšej
povýši databázu ako obvykle (od 4.5 SQLite vynechá stĺpec, ktorý už tam je; samotná 4.4 sa zastavila s „duplicate column name:
trial“, preto choďte rovno na 4.5 alebo stĺpec najprv odstráňte). Nič iné sa nemení a záznamy o skúškach v pravidlách 4.3
ignoruje (odmietlo by súbor pravidiel, ktorý ich nesie, preto ich export pravidiel nikdy neobsahuje). Pravidlá, ktoré boli v
skúške, potom jednoducho vyvolávajú upozornenia ako obvykle: nič nezostane skryté.

**Pred aktualizáciou na 4.4 zálohujte; dve ďalšie zmeny 4.3 nevie čítať.** Okrem V57 a V59 (nižšie) 4.4 pridáva V58 na
PostgreSQL (ohradenie zápisu; `denis db undo-v58`) a pri prvom štarte mení formát uložených tajomstiev (`enc1:` na `enc2:`,
jednosmerne; `denis secrets downgrade-envelope` prevedie späť). Poradie krokov pre PostgreSQL dvojicu, príkazy záloh a ako
zastaviť oba uzly sú vo [Vysokej dostupnosti](high-availability.md#povýšenie-dvojice-na-44); tajomstvá sú v
[Bezpečnosti](security.md#povýšenie-formátu-tajomstiev-44). Najjednoduchšia cesta späť zostáva: obnoviť kópiu urobenú pred
aktualizáciou spolu s jej `secrets.key`.

**Cesty späť od V65.** Od kroku po V65 krok schémy, ktorý drží minimum kompatibility, nepotrebuje ručný postup: predchádzajúca
verzia (4.6.0 alebo novšia) databázu otvorí, ako je, takže návrat je **spustenie predchádzajúcej verzie**. Kroky V66 až V76
minimum držia (`src/store/compat.rs`) a každý má stále nižšie sekciu „Návrat z Vnn“ na ručné odstránenie toho, čo pridal;
krok, ktorý minimum zvyšuje, ju má vždy a poznámky k vydaniu hovoria ktorý. V77 (4.7.0) minimum drží tiež, ale databáza, ktorá
drží zapečatené klientske tajomstvo jednotného prihlásenia, alebo zoznam hrozieb zaradený do skúšky, má minimum zvýšené v tej
istej transakcii: staršia verzia takú databázu odmietne a minimum zostane zvýšené aj po skončení skúšky. Cestou späť je obnova
alebo `denis secrets undo-v77` („Návrat z V77“
nižšie). Pred V65 (kroky nižšie) má každý krok vlastný postup.

### Návrat z V59

Schéma V59 (4.4, trvalé doručovanie upozornení) pridáva dve tabuľky a nič iné: `deliveries` (jeden riadok na správu do
jedného kanála: jej stav, opakovania a posielaný text, nikdy URL, kľúč ani token) a `delivery_events` (ktoré upozornenia
riadok nesie). Nemení žiadnu existujúcu tabuľku, takže sa dá vziať späť samostatne. Build, ktorý V59 nepozná, databázu
odmietne („newer than this build“); jednoduchou cestou späť je obnova zálohy urobenej pred aktualizáciou. Ručný návrat:
najprv zastavte DENIS na každom uzle (na databáze, ktorá je už na V60, najprv vezmite späť V60, „Návrat z V60“ nižšie), potom:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE delivery_events;
DROP TABLE deliveries;
UPDATE schema_version SET version = 58 WHERE version = 59;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
PRAGMA foreign_keys = ON;
DROP TABLE delivery_events;
DROP TABLE deliveries;
PRAGMA user_version = 58;
```

Čo sa stratí: správy, ktoré ešte čakali na odoslanie (zaradené alebo opakované), a história doručených, zlyhaných a
vzdaných. Upozornenia, incidenty, zariadenia a nastavenia sa nedotknú a ani kurzory kanálov, takže build bez frontu z nich
pokračuje a pošle to, čo je novšie než kurzor. Správa čakajúca na prijímač, ktorý nebežal, sa po návrate nepošle, pokiaľ jej
upozornenie nie je stále novšie než kurzor. Ďalší štart buildu 4.4 s V59 obe tabuľky znova vytvorí prázdne. Na PostgreSQL
`denis db undo-v58` odmietne databázu na verzii 59: najprv urobte kroky vyššie. Príkazy sa spustili proti skutočnému súboru
SQLite a skutočnému PostgreSQL 16 v testoch (`store/sqlite/tests_v59.rs`, `store/pg/tests/deliveries_tests.rs`).

### Návrat z V60

Schéma V60 (4.4, skutočné rozdelenie jednej hardvérovej adresy) pridáva jeden stĺpec, `assets.l2_domain` (každý existujúci
riadok dostane prázdnu hodnotu), a nahrádza jedinečný kľúč riadka zariadenia, `(lokalita, hardvérová adresa)`, kľúčom
`(lokalita, sieť, hardvérová adresa)`. Nič iné sa nemení. Build, ktorý V60 nepozná, databázu odmietne („newer than this
build“); jednoduchou cestou späť je obnova zálohy urobenej pred aktualizáciou. Ručný návrat: najprv zastavte DENIS na každom
uzle. Ak administrátor rozdelil hardvérovú adresu, sú tam riadky navyše (`l2_domain` nie je prázdny) a starý kľúč by ich
odmietol: najprv každé rozdelenie zrušte v konzole (okno zariadenia, **Viac**, *Zrušiť rozdelenie*), alebo skontrolujte, že
žiadne nezostalo:

```sql
SELECT COUNT(*) FROM assets WHERE l2_domain <> '';   -- must be 0
```

Na databáze V61 alebo novšej najprv zrušte novšie kroky od najnovšieho; konkrétne „Návrat z V72“ odstraňuje index
`assets_agent_mac_dom`, ktorý menuje `l2_domain` (SQLite odmietne stĺpec odstrániť, kým existuje).

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP INDEX assets_agent_dom_mac;
ALTER TABLE assets DROP COLUMN l2_domain;
CREATE UNIQUE INDEX assets_agent_mac ON assets ((COALESCE(agent_id, '')), mac);
UPDATE schema_version SET version = 59 WHERE version = 60;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
DROP INDEX assets_agent_dom_mac;
ALTER TABLE assets DROP COLUMN l2_domain;
CREATE UNIQUE INDEX assets_agent_mac ON assets (COALESCE(agent_id, ''), mac);
PRAGMA user_version = 59;
```

Čo sa stratí: len sieť riadkov (všetky sú opäť pôvodnými riadkami). Nastavenie `identity.mac_split` zostáva v tabuľke
nastavení a build bez V60 ho ignoruje. Ďalší štart buildu 4.4 s V60 stĺpec znova pridá, prázdny. Na PostgreSQL
`denis db undo-v58` odmietne databázu na verzii 60: najprv urobte kroky vyššie, potom zrušte V59, ako je tam opísané. Kroky sa
spustili proti skutočnému súboru SQLite v testoch (`store/sqlite/tests_v60.rs`); migráciu PostgreSQL pokrývajú spoločné
konformančné prípady úložiska.

### Návrat z V61

Schéma V61 (4.5, administrátorské zoznamy hrozieb) pridáva dve tabuľky a nič iné: `threat_lists` (jeden riadok na zoznam:
jeho zdroj, akcia, nastavenia obnovovania a veku, názov jeho zapečatených údajov a stav posledného stiahnutia, nikdy údaje) a
`threat_list_entries` (položky každého zoznamu). Nemení žiadnu existujúcu tabuľku, takže sa dá vziať späť samostatne. Build,
ktorý V61 nepozná, databázu odmietne („newer than this build“); jednoduchou cestou späť je obnova zálohy urobenej pred
aktualizáciou. Ručný návrat: najprv zastavte DENIS na každom uzle, potom:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE threat_list_entries;
DROP TABLE threat_lists;
UPDATE schema_version SET version = 60 WHERE version = 61;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
PRAGMA foreign_keys = ON;
DROP TABLE threat_list_entries;
DROP TABLE threat_lists;
PRAGMA user_version = 60;
```

Čo sa stratí: každý administrátorský zoznam a jeho položky. Zapečatené údaje zostávajú v tabuľke nastavení
(`threat_list.credential.<id>`) a starší build ich ignoruje; ak ich nechcete uchovať, zmažte ich cez
`DELETE FROM settings WHERE key LIKE 'threat_list.credential.%'`. Aj riadok nastavenia `threat_lists` (globálne prepínače) sa
ignoruje. Ďalší štart buildu 4.5 tabuľky znova vytvorí prázdne. Na PostgreSQL `denis db undo-v58` odmietne databázu na verzii
61 (na verzii 62 najprv vezmite späť V62, nižšie): najprv urobte kroky vyššie. Kroky SQLite sa spúšťajú proti skutočnému
súboru v `store/sqlite/tests_v61.rs`.

### Návrat z V62

Schéma V62 (4.5, konzola zoznamov hrozieb) pridáva jeden stĺpec, `threat_lists.csv_column` (stĺpec CSV zoznamu, ktorý nesie
indikátor; prázdne znamená prvý). Nič iné sa nemení. Build, ktorý V62 nepozná, databázu odmietne („newer than this build“);
jednoduchou cestou späť je obnova zálohy urobenej pred aktualizáciou. Ručný návrat: najprv zastavte DENIS na každom uzle,
potom:

```sql
-- PostgreSQL (one transaction)
BEGIN;
ALTER TABLE threat_lists DROP COLUMN csv_column;
UPDATE schema_version SET version = 61 WHERE version = 62;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, version 3.35 or later)
ALTER TABLE threat_lists DROP COLUMN csv_column;
PRAGMA user_version = 61;
```

Čo sa stratí: voľba stĺpca každého CSV zoznamu (tie zoznamy zase čítajú prvý stĺpec). Ak chcete ísť ďalej späť, pokračujte
„Návratom z V61“. Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v62.rs`.

### Návrat z V63

Schéma V63 (4.5.4, evidencia prijatých hlásení agentov) pridáva jednu tabuľku, `agent_batches`, s tromi indexmi a nič iné:
žiadna existujúca tabuľka sa nemení. Build, ktorý V63 nepozná, databázu odmietne („newer than this build“); jednoduchou cestou
späť je obnova zálohy urobenej pred aktualizáciou. Ručný návrat: najprv zastavte DENIS na každom uzle, potom:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE agent_batches;
UPDATE schema_version SET version = 62 WHERE version = 63;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
DROP TABLE agent_batches;
PRAGMA user_version = 62;
```

Čo sa stratí: evidencia (ktoré hlásenia boli za posledných 7 dní prerušené, odmietnuté alebo neprišli). Žiadne zariadenie,
upozornenie ani nastavenie sa nedotkne; starší build potom opätovne poslané hlásenie potvrdí len podľa čísla, ako predtým.
Ďalší štart buildu 4.5.4 tabuľku znova vytvorí prázdnu (na databáze na V73 s ňou zmizne aj stĺpec `step_list`). Ak chcete ísť
ďalej späť, pokračujte „Návratom z V62“. Na PostgreSQL `denis db undo-v58` odmietne databázu na verzii 63: najprv urobte kroky
vyššie. Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v63.rs`.

### Návrat z V64

Schéma V64 (4.5.4) pridáva dve tabuľky, `agent_outbox` a `agent_outbox_dropped`: diskový front, v ktorom vzdialený agent drží
hlásenia, kým ich master nepotvrdí (pozri
[Lokalita zbiera ďalej, aj keď je master preč](deployment.md#lokalita-zbiera-ďalej-aj-keď-je-master-preč)). Vytvárajú sa
v každej databáze a na masteri zostávajú prázdne. Nič iné sa nemení. Build, ktorý V64 nepozná, databázu odmietne („newer than
this build“). Ručný návrat: najprv zastavte DENIS, potom:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE agent_outbox_dropped;
DROP TABLE agent_outbox;
UPDATE schema_version SET version = 63 WHERE version = 64;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, or the agent's own database)
DROP TABLE agent_outbox_dropped;
DROP TABLE agent_outbox;
PRAGMA user_version = 63;
```

Čo sa stratí: na agentovi hlásenia, ktoré ešte čakali na master, a počet tých, ktorých sa front už vzdal; ak sa dá, najprv
ich pošlite (spustite agenta s dosiahnuteľným masterom a počkajte, kým log neprestane hovoriť, že hlásenia čakajú). Na masteri
sa nič nestratí: tabuľky sú tam prázdne. Ďalší štart buildu 4.5.4 tabuľky znova vytvorí prázdne. Ak chcete ísť ďalej späť,
pokračujte „Návratom z V63“. Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v64.rs`.

### Návrat z V65

Schéma V65 (4.6.0) je značkovací krok: nemení žiadnu tabuľku. Jediným účinkom je jeden riadok nastavenia, `schema.min_reader`
(`{"schema": 65, "version": "4.6.0"}`, minimum kompatibility), zapísaný v tej istej transakcii na SQLite aj PostgreSQL (na
PostgreSQL v hlavnej schéme aj v schéme každého tenanta). V65 minimum zvyšuje: build, ktorý V65 nepozná, databázu odmietne
(„newer than this build“). Ručný návrat: najprv zastavte DENIS, potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';  -- the settings table is behind the write fence
DELETE FROM settings WHERE key = 'schema.min_reader';
UPDATE schema_version SET version = 64 WHERE version = 65;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DELETE FROM settings WHERE key = 'schema.min_reader';
PRAGMA user_version = 64;
```

Nič sa nestratí. Ďalší štart buildu 4.6.0 riadok znova zapíše. Ak chcete ísť ďalej späť, pokračujte „Návratom z V64“. Kroky
SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v65.rs`.

### Návrat z V66

Schéma V66 (4.6.0) pridáva štyri tabuľky pre zdravie switchov, ktoré DENIS číta: `port_samples` (história prevádzky a chýb
každého portu), `port_last` (posledné čítanie každého portu), `switch_polls` (jeden riadok na pokus o prečítanie switcha) a
`infra_conditions` (otvorené poruchy, napríklad sledovaná linka, ktorá je dole), a jeden index na notifikáciách
(`notifications_open`). Nič iné sa nemení a V66 drží minimum kompatibility: build 4.6.0, ktorý V66 nepozná, takú databázu
používa, ako je (SQLite; na PostgreSQL ju starší build odmietne; pozri
[Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)), len tie štyri tabuľky nezapisuje ani neorezáva. Ak ich
chcete aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V67 alebo novšej najprv zrušte novšie kroky od najnovšieho,
až po „Návrat z V67“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX notifications_open;
DROP TABLE infra_conditions;
DROP TABLE switch_polls;
DROP TABLE port_last;
DROP TABLE port_samples;
UPDATE schema_version SET version = 65 WHERE version = 66;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX notifications_open;
DROP TABLE infra_conditions;
DROP TABLE switch_polls;
DROP TABLE port_last;
DROP TABLE port_samples;
PRAGMA user_version = 65;
```

Čo sa stratí: história portov a záznam čítaní switchov; otvorená porucha linky alebo switcha sa zabudne a jej oznámenie
zostane v centre notifikácií označené ako otvorené (už ho nič nezatvorí). Ďalší štart buildu s V66 tabuľky znova vytvorí
prázdne. Ak chcete ísť ďalej späť, pokračujte „Návratom z V65“. Kroky SQLite sa spúšťajú proti skutočnému súboru v
`store/sqlite/tests_v66.rs`.

### Návrat z V67

Schéma V67 (4.6.0) pridáva jednu tabuľku pre účtovanie RADIUS: `radius_sessions`, jeden riadok na sieťové prihlásenie, ktoré
nahlásili uvedené switche, controllery alebo RADIUS servery (kto sa prihlásil, z ktorej hardvérovej adresy, na ktorom
prístupovom zariadení a porte, odkedy a ako sa skončilo), s jej indexmi. Nič iné sa nemení a V67 drží minimum kompatibility:
build 4.6.0, ktorý V67 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne; pozri
[Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)), len tú tabuľku nezapisuje, neorezáva ani neukazuje.
Ak ju chcete aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V68 alebo novšej najprv zrušte novšie: „Návrat
z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z V86“,
„Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“, „Návrat z V81“, „Návrat z V80“, „Návrat z V79“,
„Návrat z V78“, „Návrat z V77“, „Návrat z V76“, „Návrat z V75“, „Návrat z V74“, „Návrat z V73“, „Návrat z V72“,
„Návrat z V71“, „Návrat z V70“, „Návrat z V69“, „Návrat z V68“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE radius_sessions;
UPDATE schema_version SET version = 66 WHERE version = 67;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE radius_sessions;
PRAGMA user_version = 66;
```

Odstránením tabuľky zmiznú aj jej indexy. Čo sa stratí: záznam sieťových prihlásení (otvorené aj história skončených). V sieti
sa nič nemení a poslaný Disconnect zostáva v zozname akcií. Ďalší štart buildu s V67 tabuľku znova vytvorí prázdnu;
prístupové zariadenia ju znova zaplnia ďalšími účtovacími záznamami. Ak chcete ísť ďalej späť, pokračujte „Návratom z V66“.
Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v67.rs`.

### Návrat z V68

Schéma V68 (4.6.0) rozširuje zdravie switchov, ktoré DENIS číta: šesť stĺpcov v `switch_polls` (procesor, pamäť, napájanie
Power over Ethernet a ktorý zdroj odpovedal), dva v `port_last` (ako často sa linka zmenila a kedy naposledy) a štyri tabuľky:
`port_link_changes` (jeden riadok na čítanie, v ktorom sa zmenila linka portu), `poe_ports` (najnovší stav každého PoE portu),
`port_hourly` a `switch_hourly` (hodinové údaje, ktoré udržujú dlhú históriu malú). Nič iné sa nemení a V68 drží minimum
kompatibility: build 4.6.0, ktorý V68 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne;
pozri [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)); nové stĺpce nechá prázdne a štyri tabuľky
nezapisuje ani neorezáva. Ak chcete tabuľky aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V69 alebo novšej najprv
zrušte novšie: „Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat
z V86“, „Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“, „Návrat z V81“,
„Návrat z V80“, „Návrat z V79“, „Návrat z V78“, „Návrat z V77“, „Návrat z V76“, „Návrat z V75“, „Návrat z V74“,
„Návrat z V73“, „Návrat z V72“, „Návrat z V71“, „Návrat z V70“, „Návrat z V69“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE switch_hourly;
DROP TABLE port_hourly;
DROP TABLE poe_ports;
DROP TABLE port_link_changes;
UPDATE schema_version SET version = 67 WHERE version = 68;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE switch_hourly;
DROP TABLE port_hourly;
DROP TABLE poe_ports;
DROP TABLE port_link_changes;
PRAGMA user_version = 67;
```

Osem pridaných stĺpcov zostáva: SQLite nevie stĺpec odstrániť na každej verzii, ktorú DENIS podporuje, a build bez V68 ich
nikdy nemenuje. Odstránením `port_hourly` zmizne jeho index. Čo sa stratí: hodinová história portov a switchov, záznam zmien
liniek a stavy PoE portov. V sieti sa nič nemení. Ďalší štart buildu s V68 tabuľky znova vytvorí prázdne a stĺpce nájde, ako
boli. Ak chcete ísť ďalej späť, pokračujte „Návratom z V67“. Kroky SQLite sa spúšťajú proti skutočnému súboru v
`store/sqlite/tests_v68.rs`.

### Návrat z V69

Schéma V69 (4.6.0) pridáva tri tabuľky pre kontroly dostupnosti služieb: `check_runs` (jeden riadok na beh kontroly: kedy,
výsledok, kód dôvodu a čísla ako čas odpovede, nikdy text, ktorý poslal cieľ), `check_state` (stav každej kontroly a kedy je na
rade) a `check_hourly` (hodinové údaje). Samotné kontroly sú nastavenie (`checks.list`), nie tabuľka, a zostávajú. Nič iné sa
nemení a V69 drží minimum kompatibility (SQLite; na PostgreSQL starší build novšiu databázu odmietne). Ak chcete tabuľky aj tak
odstrániť ručne, najprv zastavte DENIS (na databáze V70 alebo novšej najprv zrušte novšie: „Návrat z V92“, „Návrat z
V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z V86“, „Návrat z V85“,
„Návrat z V84“, „Návrat z V83“, „Návrat z V82“, „Návrat z V81“, „Návrat z V80“, „Návrat z V79“, „Návrat z V78“,
„Návrat z V77“, „Návrat z V76“, „Návrat z V75“, „Návrat z V74“, „Návrat z V73“, „Návrat z V72“, „Návrat z V71“,
„Návrat z V70“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE check_hourly;
DROP TABLE check_state;
DROP TABLE check_runs;
UPDATE schema_version SET version = 68 WHERE version = 69;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE check_hourly;
DROP TABLE check_state;
DROP TABLE check_runs;
PRAGMA user_version = 68;
```

Čo sa stratí: výsledky a história kontrol; otvorené oznámenie kontroly zostane v centre notifikácií označené ako otvorené (už
ho nič nezatvorí). Zoznam kontrol zostáva. Ďalší štart buildu s V69 tabuľky znova vytvorí prázdne a kontroly znova bežia od
ďalšieho termínu. Ak chcete ísť ďalej späť, pokračujte „Návratom z V68“. Kroky SQLite sa spúšťajú proti skutočnému súboru v
`store/sqlite/tests_v69.rs`.

### Návrat z V70

Schéma V70 (4.6.0) pridáva dve tabuľky pre sledovanie zmien konfigurácie: `config_state` (pre každé strážené zariadenie
výsledok najnovšieho zberu a vlastné časové pečiatky zariadenia, voči ktorým sa porovnáva) a `config_events` (jeden riadok na
zmenu, uloženie alebo reštart s neuloženými zmenami), s dvoma indexmi. Neukladá sa žiadna konfigurácia, príkaz ani meno
používateľa. Nič iné sa nemení a V70 drží minimum kompatibility (SQLite; na PostgreSQL starší build novšiu databázu odmietne).
Ak chcete tabuľky aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V71 alebo novšej najprv zrušte novšie:
„Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z V86“,
„Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“, „Návrat z V81“, „Návrat z V80“,
„Návrat z V79“, „Návrat z V78“, „Návrat z V77“, „Návrat z V76“, „Návrat z V75“, „Návrat z V74“, „Návrat z V73“,
„Návrat z V72“, „Návrat z V71“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE config_events;
DROP TABLE config_state;
UPDATE schema_version SET version = 69 WHERE version = 70;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE config_events;
DROP TABLE config_state;
PRAGMA user_version = 69;
```

Odstránením tabuliek zmiznú aj ich indexy. Čo sa stratí: záznam zmien konfigurácie a stav, voči ktorému sa každé zariadenie
porovnávalo; prvý zber po povýšení je potom zase prvý (nevytvorí udalosť). V sieti sa nič nemení. Ak chcete ísť ďalej späť,
pokračujte „Návratom z V69“. Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v70.rs`.

### Návrat z V71

Schéma V71 (4.6.0) pridáva tri indexy a nič iné: `radius_sessions_heard` (úloha času relácií, ktorá posudzuje podľa vlastných
hodín DENIS), `radius_sessions_last` (poradie zoznamu Prihlásenia) a `config_events_detected` (odstraňovanie starých udalostí
konfigurácie). Žiadna tabuľka, stĺpec ani riadok sa nemení a V71 drží minimum kompatibility: build, ktorý V71 nepozná, takú
databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne). Ak chcete indexy aj tak odstrániť ručne, najprv
zastavte DENIS, potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX radius_sessions_heard;
DROP INDEX radius_sessions_last;
DROP INDEX config_events_detected;
UPDATE schema_version SET version = 70 WHERE version = 71;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX radius_sessions_heard;
DROP INDEX radius_sessions_last;
DROP INDEX config_events_detected;
PRAGMA user_version = 70;
```

Nič sa nestratí: len tieto čítania sú na veľkej tabuľke pomalšie. Ďalší štart buildu s V71 indexy znova vytvorí. Na databáze V72
alebo novšej najprv zrušte novšie („Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“,
„Návrat z V87“, „Návrat z V86“, „Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“,
„Návrat z V81“, „Návrat z V80“, „Návrat z V79“, „Návrat z V78“, „Návrat z V77“, „Návrat z V76“, „Návrat z V75“,
„Návrat z V74“, „Návrat z V73“, „Návrat z V72“). Ak chcete ísť ďalej späť, pokračujte „Návratom z V70“. Kroky SQLite sa
spúšťajú proti skutočnému súboru v `store/sqlite/tests_v71.rs`.

### Návrat z V72

Schéma V72 (4.6.1) pridáva šesť indexov a nič iné: `assets_agent_mac_dom` (nájdenie zariadenia podľa hardvérovej adresy, raz na
adresu pri každom čítaní switcha), `state_log_ts` (odstraňovanie starej histórie stavov), `sessions_expires` (odstraňovanie
vypršaných prihlásení), `asset_sightings_collector` (zariadenia, ktoré jeden kolektor nedávno videl),
`deliveries_state_updated` (odstraňovanie starých doručení a počet vzdaných) a `nac_action_steps_open` (predĺženia reakcie ešte
čakajúce na zariadenie). Žiadna tabuľka, stĺpec ani riadok sa nemení a V72 drží minimum kompatibility: build, ktorý V72
nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne). Ak chcete indexy aj tak odstrániť
ručne, najprv zastavte DENIS, potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX assets_agent_mac_dom;
DROP INDEX state_log_ts;
DROP INDEX sessions_expires;
DROP INDEX asset_sightings_collector;
DROP INDEX deliveries_state_updated;
DROP INDEX nac_action_steps_open;
UPDATE schema_version SET version = 71 WHERE version = 72;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX assets_agent_mac_dom;
DROP INDEX state_log_ts;
DROP INDEX sessions_expires;
DROP INDEX asset_sightings_collector;
DROP INDEX deliveries_state_updated;
DROP INDEX nac_action_steps_open;
PRAGMA user_version = 71;
```

Nič sa nestratí: len tieto čítania sú na veľkej tabuľke pomalšie. Ďalší štart buildu s V72 indexy znova vytvorí. Na databáze V73
alebo novšej najprv zrušte novšie („Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“,
„Návrat z V87“, „Návrat z V86“, „Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“,
„Návrat z V81“, „Návrat z V80“, „Návrat z V79“, „Návrat z V78“, „Návrat z V77“, „Návrat z V76“, „Návrat z V75“,
„Návrat z V74“, „Návrat z V73“). Ak chcete ísť ďalej späť, pokračujte „Návratom z V71“. Kroky SQLite sa spúšťajú proti
skutočnému súboru v `store/sqlite/tests_v72.rs`.

### Návrat z V73

Schéma V73 (4.7.0) pridáva jeden stĺpec a nič iné: `agent_batches.step_list`, kroky riadka evidencie prijatých hlásení agentov
(ktoré časti skončili, ktoré chýbajú) ako krátky zoznam vedľa dôvodu riadka, ktorý si ponecháva starú podobu. Žiadna tabuľka,
index ani riadok sa nemení a V73 drží minimum kompatibility: build, ktorý V73 nepozná, takú databázu používa, ako je (SQLite; na
PostgreSQL ju starší build odmietne). Jeho nové riadky stĺpec nechávajú prázdny a riadok, ktorý zmení, sa zase číta podľa
dôvodu (zoznam nesie kópiu stavu a dôvodu, pre ktoré bol zapísaný, a nepoužije sa, keď sa líšia). Ak chcete stĺpec aj tak
odstrániť ručne, najprv zastavte DENIS, potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE agent_batches DROP COLUMN step_list;
UPDATE schema_version SET version = 72 WHERE version = 73;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE agent_batches DROP COLUMN step_list;
PRAGMA user_version = 72;
```

Nič, čo ľudia vidia, sa nestratí: stránka Lokality, Stav a oznámenia čítajú tie isté časti z dôvodu. Ďalší štart buildu s V73
stĺpec znova pridá, prázdny; riadky zapísané predtým sa čítajú podľa dôvodu. Na databáze V74 alebo novšej najprv zrušte novšie
(„Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z V86“,
„Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“, „Návrat z V81“, „Návrat z V80“,
„Návrat z V79“, „Návrat z V78“, „Návrat z V77“, „Návrat z V76“, „Návrat z V75“, „Návrat z V74“). Ak chcete ísť ďalej späť,
pokračujte „Návratom z V72“. Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v73.rs`.

### Návrat z V74

Schéma V74 (4.7.0) pridáva jednu tabuľku a jej index a nič iné: `msp_frame_receipts`, jeden riadok na požiadavku na zmenu, ktorú
spojenie MSP vykonalo za poslednú hodinu (spojenie, id požiadavky, jednorazové číslo požiadavky, jej čas), aby sa tá istá
požiadavka po reštarte alebo zmene aktívneho uzla nevykonala dvakrát (`msp_frame_receipts_ts` slúži na odstraňovanie starých
riadkov). Žiadna iná tabuľka sa nemení a V74 drží minimum kompatibility: build, ktorý V74 nepozná, takú databázu používa, ako
je (SQLite; na PostgreSQL ju starší build odmietne) a potvrdenia nezapisuje ani nekontroluje. Ak chcete tabuľku aj tak
odstrániť ručne, najprv zastavte DENIS, potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE msp_frame_receipts;
UPDATE schema_version SET version = 73 WHERE version = 74;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE msp_frame_receipts;
PRAGMA user_version = 73;
```

Odstránením tabuľky zmizne aj jej index. Čo sa stratí: potvrdenia poslednej hodiny; build s V74, ktorý sa na výsledku spustí,
tabuľku vytvorí znova prázdnu a požiadavky tej hodiny nepozná (ich rámce sa aj tak odmietnu, keď sú staršie než dve
minúty). Na databáze V75 alebo novšej najprv zrušte novšie („Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z
V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z V86“, „Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“,
„Návrat z V81“, „Návrat z V80“, „Návrat z V79“, „Návrat z V78“, „Návrat z V77“, „Návrat z V76“, „Návrat z V75“). Ak chcete ísť
ďalej späť, pokračujte „Návratom z V73“. Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v74.rs`.

### Návrat z V75

Schéma V75 (4.7.0) pridáva uloženú revíziu registra zariadení a nič iné: hodnotu, ktorá sa zmení vždy, keď sa riadok `assets`
alebo `asset_meta` (zariadenie alebo jeho údaje) pridá, zmení alebo odstráni, nech ho zapíše čokoľvek, posúvanú triggermi
samotnej databázy. Na SQLite je to jeden riadok nastavenia, `devices.revision` (šestnásť náhodných bajtov); na PostgreSQL
sekvencia `devices_revision_seq`, ktorú zápis posunie bez zamknutia riadka, takže zapisovatelia registra na seba kvôli nej
nikdy nečakajú. MSP relay (`denis run --report-to`) ju číta v každom cykle a, kým je to hodnota, ktorú videl v poslednom,
vynechá čítanie celého registra: nič, čo by poslal, sa nezmenilo. Žiadna tabuľka ani stĺpec sa nemení a V75 drží minimum
kompatibility: build, ktorý V75 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne); jeho
zápisy do registra spúšťajú triggery, ktoré menia len tú revíziu. Ak ju chcete aj tak odstrániť ručne, najprv zastavte DENIS,
potom (najprv triggery):

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TRIGGER IF EXISTS denis_devices_revision ON assets;
DROP TRIGGER IF EXISTS denis_devices_revision ON asset_meta;
DROP FUNCTION IF EXISTS denis_devices_revision();
DROP SEQUENCE IF EXISTS devices_revision_seq;
UPDATE schema_version SET version = 74 WHERE version = 75;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TRIGGER IF EXISTS devices_revision_assets_insert;
DROP TRIGGER IF EXISTS devices_revision_assets_update;
DROP TRIGGER IF EXISTS devices_revision_assets_delete;
DROP TRIGGER IF EXISTS devices_revision_meta_insert;
DROP TRIGGER IF EXISTS devices_revision_meta_update;
DROP TRIGGER IF EXISTS devices_revision_meta_delete;
DELETE FROM settings WHERE key = 'devices.revision';
PRAGMA user_version = 74;
```

Nič sa nestratí: bez riadka (SQLite) alebo sekvencie (PostgreSQL) relay číta celý register v každom cykle, ako pred 4.7.0, a
posiela tie isté zariadenia. Na SQLite riadok nemažte, kým triggery zostávajú: je neškodný (triggery potom nič nemenia) a relay
číta register v každom cykle až do ďalšieho štartu buildu s V75, ktorý riadok znova zapíše, keď triggery sú (od 4.7.0; bez nich
nezapíše nič).

**Čo V75 stojí na SQLite.** Každý zapísaný riadok `assets` alebo `asset_meta` (videné zariadenie, zmenené údaje) prepíše v tej
istej transakcii aj jeden riadok nastavenia, bez ohľadu na to, či relay beží: o jednu indexovanú aktualizáciu malého riadka na
zapísaný riadok zariadenia navyše (najlepší odhad: pár mikrosekúnd každá; na SQLite nezmerané). Keďže `last_seen` zariadenia sa
zapisuje vždy, keď je videné, sieť s aktívnymi zariadeniami posúva revíziu medzi väčšinou cyklov relay, takže vynechané čítanie
pomáha hlavne tichému registru. Zúženie triggerov na stĺpce, ktoré relay posiela, potrebuje nový krok schémy a je naplánované,
neurobené. Na PostgreSQL odstráňte triggery a funkciu pred sekvenciou: zápis registra zlyhá, kým trigger menuje zmiznutú
sekvenciu. Ak chcete ísť ďalej späť, pokračujte „Návratom z V74“. Kroky SQLite sa spúšťajú proti skutočnému súboru v
`store/sqlite/tests_v75.rs`. Na databáze V76 alebo novšej najprv zrušte novšie („Návrat z V92“, „Návrat z V91“,
„Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z V86“, „Návrat z V85“, „Návrat z V84“,
„Návrat z V83“, „Návrat z V82“, „Návrat z V81“, „Návrat z V80“, „Návrat z V79“, „Návrat z V78“, „Návrat z V77“,
„Návrat z V76“).

### Návrat z V76

Schéma V76 (4.7.0) pridáva skúšku zoznamu hrozieb, ktorý blokuje sám: stĺpec `threat_lists.trial` (stav skúšky), stĺpec
`nac_rule_trial.list_id` (ku ktorému zoznamu patrí záznam „by zablokoval“; taký záznam má `policy_id` 0) a index
`nac_rule_trial_list`. Pri spustení urobí každý zoznam, ktorý blokuje sám, zapnutý či vypnutý, ostrým, takže funguje ďalej ako
predtým bez skúšky (`{"started_at":0,"live_at":0,"live_by":"upgrade"}`; zapisujú sa len zoznamy bez skúšky). Samotný krok drží
minimum kompatibility: build, ktorý V76 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build
odmietne), a nechá každý zoznam, ktorý blokuje sám, konať ako predtým. **Zoznam v skúške je iný:** starší build skúšky nepozná a
blokoval by sám každú jeho zhodu. Preto od 4.7.0 uloženie, ktoré dá prvý zoznam do skúšky, ktorá ešte nejde naostro (voľba
„blokovať samostatne“ alebo zmena toho, čo taký zoznam blokuje), v tej istej transakcii **zvýši minimum** na
`{"schema": 76, "version": "4.7.0"}` a 4.6.x databázu odmietne skôr, než čokoľvek zmení (`database schema v77 is newer than
this build (v72) and needs DENIS 4.7.0 or newer ...`); návrat vstavaného aktualizátora potom obnoví kópiu urobenú pred
aktualizáciou. Zoznam prepnutý naostro (človekom alebo aktualizáciou) ho nezvyšuje a databáza bez zoznamu v skúške si minimum
ponechá. Minimum zostane zvýšené, keď skúška skončí; cestou späť je obnova, alebo `denis secrets undo-v77` („Návrat z V77“),
ktorý vráti každý zoznam, ktorý blokuje sám, na `prepare_block` (jeho bloky čakajú na človeka), pokiaľ uložená skúška nie je
čitateľná a neuvádza čas ostrého spustenia (zoznam v skúške, zoznam bez textu skúšky a zoznam s nečitateľným textom sa vracajú
všetky), a v jednej transakcii zníži minimum. Ak chcete stĺpce aj tak odstrániť ručne, najprv zastavte DENIS (a na databáze V77
najprv zrušte V77), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';
UPDATE threat_lists SET action = 'prepare_block'
  WHERE action = 'auto_block'
    AND NOT (trial IS NOT NULL AND trial ~ '"live_at"[[:space:]]*:[[:space:]]*[0-9]');  -- keeps only a list with a live time on record
UPDATE settings SET value = convert_to('{"schema":65,"version":"4.6.0"}', 'UTF8')
  WHERE key = 'schema.min_reader' AND convert_from(value, 'UTF8') = '{"schema":76,"version":"4.7.0"}';
DROP INDEX nac_rule_trial_list;
ALTER TABLE nac_rule_trial DROP COLUMN list_id;
ALTER TABLE threat_lists DROP COLUMN trial;
UPDATE schema_version SET version = 75 WHERE version = 76;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
UPDATE threat_lists SET action = 'prepare_block'
  WHERE action = 'auto_block'
    AND COALESCE(CASE WHEN trial IS NOT NULL AND json_valid(trial) THEN json_type(trial, '$.live_at') END, '') <> 'integer';  -- keeps only a list with a live time on record
UPDATE settings SET value = CAST('{"schema":65,"version":"4.6.0"}' AS BLOB)
  WHERE key = 'schema.min_reader' AND CAST(value AS TEXT) = '{"schema":76,"version":"4.7.0"}';
DROP INDEX IF EXISTS nac_rule_trial_list;
ALTER TABLE nac_rule_trial DROP COLUMN list_id;
ALTER TABLE threat_lists DROP COLUMN trial;
PRAGMA user_version = 75;
```

Čo sa stratí: stav skúšky každého zoznamu; zoznam, ktorý bol v skúške, pripravuje bloky pre človeka. Záznamy „by zablokoval“
zoznamov zostávajú ako riadky s `policy_id` 0, ktoré žiadne pravidlo nečíta, a zmiznú s 90-dňovým odstraňovaním. Build s V76,
ktorý sa na výsledku spustí, V76 spustí znova: každý zoznam, ktorý blokuje sám, sa zase urobí ostrým, aj ten, ktorý bol v skúške
(jeho záznamy skúšky zostanú, nečítané). Ak chcete ísť ďalej späť, pokračujte „Návratom z V75“. Kroky SQLite sa spúšťajú proti
skutočnému súboru v `store/sqlite/tests_list_trial.rs`.

### Návrat z V77

Schéma V77 (4.7.0) na SQLite nemení žiadnu tabuľku (značkovací krok). Na PostgreSQL pridáva jeden index,
`imported_vulns_external_id_c`, aby sa stránka importovaných nálezov skenera čítala z indexu v bajtovom poradí bez ohľadu na
collation databázy; žiadna staršia verzia ho nepoužíva a nemení žiadny riadok. Od neho sa klientske tajomstvo nastavení
jednotného prihlásenia (riadok nastavení `sso`, pole `client_secret`) ukladá zapečatené ako každý iný údaj
([Bezpečnosť](security.md#tajomstvo-klienta-jednotného-prihlásenia-v-pokoji-470)). Samotný krok drží minimum kompatibility. Tajomstvo sa
zapečatí pri prvom štarte po aktualizácii (na dvojici: vedúcim), alebo keď sa uloží v konzole, a **tá transakcia zvýši
minimum** na `{"schema": 77, "version": "4.7.0"}`, lebo staršia verzia by zapečatený text považovala za samotné tajomstvo. Ak
zapečatenie zlyhá, nič sa nemení: tajomstvo zostáva v čitateľnej podobe a funguje a ďalší štart ho zapečatí.

**Bez jednotného prihlásenia** (alebo bez klientského tajomstva) a na vlastných databázach agentov a tenantov sa nič
nezapečatí a minimum zostáva, kde bolo: na SQLite 4.6.x takú databázu používa ako predtým, pokiaľ nie je zoznam hrozieb v skúške
(„Návrat z V76“). Na PostgreSQL 4.6.x aj tak odmieta každé novšie číslo schémy (4.6.2, verzia pred 4.7.0, je na 72). Žiadne
zrušenie tajomstva netreba.

**S jednotným prihlásením** 4.6.x databázu odmietne, len čo je tajomstvo zapečatené, skôr než čokoľvek zmení (4.6.2):
`database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way
this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with
its secrets.key`. **Čo stratíte, ak potom zostanete na 4.6.x:** zo svojich údajov nič, ale staršia verzia sa na tej databáze
vôbec nespustí. Vyberte jednu z dvoch ciest späť:

1. **Obnovte kópiu** urobenú pred aktualizáciou (SQLite: `backups/denis-before-<version>-<time>.db`, ktorú vstavaný
   aktualizátor pri návrate obnoví sám; PostgreSQL: `pg_dump` urobený pred aktualizáciou) spolu s jej `secrets.key`. Zmeny od
   aktualizácie sa stratia.
2. **Zrušte na mieste.** Zastavte DENIS (na dvojici: oba uzly), urobte zálohu a spustite raz na databázu:

   ```
   denis secrets undo-v77 --dry-run --db /var/lib/denis/denis.db     # shows what it would do, writes nothing
   denis secrets undo-v77 --db /var/lib/denis/denis.db               # or --database-url (password in DENIS_DATABASE_PASSWORD)
   ```

   V jednej transakcii zapíše klientske tajomstvo späť v čitateľnej podobe (potrebuje na to `secrets.key` v dátovom priečinku;
   bez zapečateného tajomstva kľúč nepotrebuje), vráti každý zoznam hrozieb, ktorý blokuje sám, na `prepare_block`, pokiaľ
   uložená skúška nie je čitateľná a neuvádza čas ostrého spustenia (zoznam v skúške, zoznam bez textu skúšky a zoznam s
   nečitateľným textom sa vrátia; jeho bloky čakajú na človeka; „Návrat z V76“), nastaví riadok minima späť na
   `{"schema": 65, "version": "4.6.0"}`, schému na verziu 76 a pridá auditnú položku `secrets.undo_v77` (s id tých zoznamov).
   Databáza, ktorá nie je na 77, sa nechá na pokoji. Od 4.8.0 je databáza na 78 alebo novšej: najprv zrušte novšie
   („Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z V86“,
„Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“, „Návrat z V81“, „Návrat z V80“,
   „Návrat z V79“, „Návrat z V78“) a potom spustite príkaz. Posledný riadok hotového zrušenia závisí od databázy: na SQLite
   hovorí spustiť predchádzajúcu verziu; na PostgreSQL hovorí, že predchádzajúca verzia sa zatiaľ nespustí (4.6.2 prijíma
   najviac schému 72) a menuje dve cesty ďalej, obnovu `pg_dump` urobeného pred aktualizáciou, alebo kroky „Návrat z V76“ až
   „Návrat z V73“ na hlavnej schéme a na každej schéme tenanta. Na SQLite sa odmietne, kým súbor používa `denis run` alebo
   `denis agent` (`already_running`), a od 4.11.0 aj na súborovom systéme bez zámkov súborov ([Jeden DENIS na databázu](#demo-údaje-a-čistý-štart-vymazanie-všetkých-údajov)), a drží zámok behu súboru, kým neskončí. Nič iné sa nestratí. Na PostgreSQL index nálezov
   z V77 zostáva (neškodný; SQL nižšie ho odstraňuje). Databázy tenantov a agentov nemajú tajomstvo jednotného prihlásenia;
   príkaz na nich (`--db`) alebo SQL nižšie spustite, keď obsahujú zoznam v skúške, alebo na nastavenie ich čísla schémy späť.
   **Nespúšťajte** na nej znova 4.7.0 alebo novšiu, ak nechcete, aby sa zapečatilo znova.

```sql
-- PostgreSQL, a tenant schema (one transaction, with its search_path); the main schema: use the command above
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';  -- the settings table is behind the write fence
UPDATE threat_lists SET action = 'prepare_block', trial = NULL
  WHERE action = 'auto_block'
    AND NOT (trial IS NOT NULL AND trial ~ '"live_at"[[:space:]]*:[[:space:]]*[0-9]');  -- keeps only a list with a live time on record
UPDATE settings SET value = convert_to('{"schema":65,"version":"4.6.0"}', 'UTF8') WHERE key = 'schema.min_reader';
DROP INDEX IF EXISTS imported_vulns_external_id_c;  -- optional: left in place it is harmless, and V77 makes it again
UPDATE schema_version SET version = 76 WHERE version = 77;
COMMIT;
```

```sql
-- SQLite, a database without a single sign-on secret (a tenant's or an agent's)
UPDATE threat_lists SET action = 'prepare_block', trial = NULL
  WHERE action = 'auto_block'
    AND COALESCE(CASE WHEN trial IS NOT NULL AND json_valid(trial) THEN json_type(trial, '$.live_at') END, '') <> 'integer';  -- keeps only a list with a live time on record
UPDATE settings SET value = CAST('{"schema":65,"version":"4.6.0"}' AS BLOB) WHERE key = 'schema.min_reader';
PRAGMA user_version = 76;
```

Verzia 4.6.3 neexistuje: 4.7.0 nasleduje priamo po 4.6.2. Potom 4.6.0 až 4.6.2 otvoria databázu **na SQLite** ako novšiu
databázu, ktorú jej minimum dovoľuje. **Na PostgreSQL** 4.6.x odmieta každé číslo schémy nad vlastným (4.6.2: 72), takže
samotný príkaz sa k verzii, ktorá sa spustí, nedostane: praktickou cestou späť je `pg_dump` urobený pred aktualizáciou; bez
neho pokračujte ručne „Návratom z V76“, „Návratom z V75“, „Návratom z V74“ a „Návratom z V73“ na hlavnej schéme a každej schéme
tenanta. Na SQLite, ak chcete ísť ďalej späť, pokračujte „Návratom z V76“. Príkaz sa testuje proti skutočnému súboru v
`store/sqlite/tests_v77.rs` a proti PostgreSQL v `store/pg/tests/floor_tests.rs`.

### Návrat z V78

Schéma V78 (4.8.0) pridáva dve tabuľky pre plánované zariadenia (zariadenia objednané, ale ešte nie v sieti,
[Správa zariadení](asset-management.md#plánované-zariadenia)): `planned_devices` (jeden riadok na plánované zariadenie: čo bolo
zadané, jeho stav, zariadenie, s ktorým je prepojené, a čo doň prepojenie skopírovalo) a `planned_suggestions` (kandidáti,
ktorých našla párovacia úloha a rozhoduje o nich človek, a dvojice, ktoré človek odmietol alebo rozpojil), s ich indexmi. Nič
iné sa nemení a V78 drží minimum kompatibility: build 4.7.x, ktorý V78 nepozná, takú databázu používa, ako je (SQLite; na
PostgreSQL ju starší build odmietne, [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)), len plánované
zariadenia nepozná. Ak chcete tabuľky aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V79 alebo novšej najprv
zrušte novšie: „Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat
z V86“, „Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“, „Návrat z V81“,
„Návrat z V80“, „Návrat z V79“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE planned_suggestions;
DROP TABLE planned_devices;
UPDATE schema_version SET version = 77 WHERE version = 78;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE planned_suggestions;
DROP TABLE planned_devices;
PRAGMA user_version = 77;
```

V78 pridáva aj jeden jedinečný index, `planned_devices_linked` (jeden spárovaný záznam na zariadenie). Zoznamy `origin`,
`state` a `rule` návrhu sú obmedzenia CHECK dvoch tabuliek: nová hodnota neskôr potrebuje na SQLite prestavbu tabuľky, takže to
nie je doplnková zmena; o posune rozhoduje tabuľka stavov v kóde.

Čo sa stratí: každé plánované zariadenie a každý návrh a odmietnutá dvojica. Čo prepojenie zapísalo do zariadenia (meno,
vlastník a podobne, kde zariadenie žiadne nemalo), zostáva na zariadení: od tej chvíle sú to vlastné údaje zariadenia a dajú sa
opraviť ako každý iný záznam. Žiadne zariadenie, adresa, upozornenie ani história sa nedotkne. Ďalší štart buildu s V78
tabuľky znova vytvorí prázdne. Ak chcete ísť ďalej späť, pokračujte „Návratom z V77“. Kroky SQLite sa spúšťajú proti
skutočnému súboru v `store/sqlite/tests_v78.rs`.

### Návrat z V79

Schéma V79 (4.8.0) pridáva jednu tabuľku, `host_jobs`: záznam DENIS o tom, čo žiadal od hostiteľského pomocníka
([Starostlivosť o počítač](host-care.md)), jeden riadok na hostiteľskú úlohu s jej číslom, stavom, kto žiadal a čo sa vrátilo,
a jeden index. Nič iné sa nemení a V79 drží minimum kompatibility: build, ktorý V79 nepozná, takú databázu používa, ako je
(SQLite; na PostgreSQL ju starší build odmietne, [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)), len
hostiteľské úlohy nepozná. Stav riadka nemá obmedzenie CHECK, takže stav, ktorý pridá neskoršia verzia, nepotrebuje prestavbu
tabuľky. Ak chcete tabuľku aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V80 alebo novšej najprv zrušte novšie),
potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE host_jobs;
UPDATE schema_version SET version = 78 WHERE version = 79;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE host_jobs;
PRAGMA user_version = 78;
```

Čo sa stratí: záznam hostiteľských úloh (hostiteľský pomocník vedie vlastný záznam 200 najnovších úloh, ten sa nedotkne).
Žiadne zariadenie, upozornenie ani nastavenie sa nedotkne. Ďalší štart buildu s V79 tabuľku znova vytvorí prázdnu. Ak chcete
ísť ďalej späť, pokračujte „Návratom z V78“. Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v79.rs`.

### Návrat z V80

Schéma V80 (4.8.0) pridáva jednu tabuľku, `syslog_messages`: riadky, ktoré syslog vstup prijal od odosielateľov uvedených
administrátorom, so štyrmi indexmi. Nič iné sa nemení a V80 drží minimum kompatibility: build, ktorý V80 nepozná, takú
databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne,
[Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)), len syslog riadky neukazuje. Druh, transport a formát
riadka nemajú obmedzenie CHECK, takže hodnota, ktorú pridá neskoršia verzia, nepotrebuje prestavbu tabuľky. Ak chcete tabuľku
aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V81 alebo novšej najprv zrušte novšie: „Návrat z V92“,
„Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z V86“,
„Návrat z V85“, „Návrat z V84“, „Návrat z V83“, „Návrat z V82“, „Návrat z V81“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE syslog_messages;
UPDATE schema_version SET version = 79 WHERE version = 80;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE syslog_messages;
PRAGMA user_version = 79;
```

Čo sa stratí: uložené syslog riadky. Upozornenia, ktoré vyvolali dve syslog pravidlá, zostávajú (upozornenie si drží vlastné
doklady); žiadne zariadenie ani nastavenie sa nedotkne a riadok nastavenia prijímača zostáva. Ďalší štart buildu s V80 tabuľku
znova vytvorí prázdnu. Ak chcete ísť ďalej späť, pokračujte „Návratom z V79“. Kroky SQLite sa spúšťajú proti skutočnému súboru
v `store/sqlite/tests_v80.rs`.

### Návrat z V81

Schéma V81 (4.8.0) pridáva do `syslog_messages` jeden stĺpec a jeden index: `text_no_names`, text každého uloženého riadka, v
ktorom je používateľské meno prečítané rozpoznávačom nahradené `[hidden]` (prázdny, keď riadok také meno neobsahoval), a
`syslog_messages_no_names_todo`, index nad riadkami, ktoré ho ešte nemajú. Osoba alebo token, ktorý nesmie vidieť používateľské
mená, hľadá v tomto stĺpci namiesto textu (pozri [Syslog vstup](syslog-input.md)). Nič iné sa nemení a V81 drží minimum
kompatibility: build, ktorý V81 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne). Jeho
nové riadky stĺpec nechávajú prázdny; hodinový retenčný priechod buildu s V81 ho zaplní. Ak chcete stĺpec aj tak odstrániť
ručne, najprv zastavte DENIS, potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX IF EXISTS syslog_messages_no_names_todo;
ALTER TABLE syslog_messages DROP COLUMN text_no_names;
UPDATE schema_version SET version = 80 WHERE version = 81;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX IF EXISTS syslog_messages_no_names_todo;
ALTER TABLE syslog_messages DROP COLUMN text_no_names;
PRAGMA user_version = 80;
```

Index ide prvý, lebo menuje stĺpec. Čo sa stratí: len uložený text bez mien; riadky zostávajú. Ďalší štart buildu s V81 stĺpec a
index znova pridá a retenčný priechod stĺpec po dávkach znova zaplní; kým riadok nie je zaplnený, hľadanie osobou, ktorá mená
vidieť nesmie, ho nájde, len keď z neho DENIS neprečítal žiadne typované polia. Ak chcete ísť ďalej späť, pokračujte „Návratom
z V80“. Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v81.rs`.

### Návrat z V85

Schéma V85 (4.10.0) pridáva dve tabuľky a nič iné: `alert_evidence`, jeden riadok na upozornenie, ktoré menuje druhú stranu, so
[záznamom jeho spojení](alerting.md#spojenia-za-upozornením), a `alert_evidence_state`, jeden riadok, ktorý hovorí, ako
ďaleko sa úloha, ktorá ich zapisuje, dostala. Žiadna staršia tabuľka sa nemení a V85 drží minimum kompatibility: build, ktorý
V85 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne,
[Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)). Záznamy nezapisuje a upozornenie, ktoré zmaže, si
svoj záznam vezme so sebou. Ak chcete tabuľky aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V86 alebo novšej ich najprv zrušte:
„Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z V86“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE alert_evidence_state;
DROP TABLE alert_evidence;
UPDATE schema_version SET version = 84 WHERE version = 85;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE alert_evidence_state;
DROP TABLE alert_evidence;
PRAGMA user_version = 84;
```

Čo sa stratí: uložené záznamy spojení za upozorneniami. Upozornenia, riadky spojení a vyhľadané mená zostávajú. Ďalší štart
buildu s V85 tabuľky znova vytvorí prázdne; záznamy zapisuje len pre nové upozornenia. Ak chcete ísť ďalej späť, pokračujte
„Návratom z V84“. Kroky SQLite sa spúšťajú proti skutočnému naplnenému súboru v `store/sqlite/tests_v85.rs`.

### Návrat z V86

Schéma V86 (4.10.0) pridáva štyri stĺpce a nič iné. V `connection_lines`: `packets_out` (pakety, ktoré zariadenie poslalo) a
`tcp_seen` (ktoré TCP segmenty boli videné v každom smere). V `dns_names`: `ttl` (najmenšia životnosť v najnovšej odpovedi, v
sekundách) a `chain` (mená CNAME, ktoré viedli k adrese). Prázdny stĺpec znamená „nezaznamenané“, ako v každom riadku spred. V86
drží minimum kompatibility: build, ktorý V86 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build
odmietne, [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)), a stĺpce nechá prázdne. Ak ich chcete aj tak
odstrániť ručne, najprv zastavte DENIS (na databáze V87 alebo novšej najprv zrušte novšie: „Návrat z V92“, „Návrat z
V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE dns_names DROP COLUMN chain;
ALTER TABLE dns_names DROP COLUMN ttl;
ALTER TABLE connection_lines DROP COLUMN tcp_seen;
ALTER TABLE connection_lines DROP COLUMN packets_out;
UPDATE schema_version SET version = 85 WHERE version = 86;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE dns_names DROP COLUMN chain;
ALTER TABLE dns_names DROP COLUMN ttl;
ALTER TABLE connection_lines DROP COLUMN tcp_seen;
ALTER TABLE connection_lines DROP COLUMN packets_out;
PRAGMA user_version = 85;
```

Čo sa stratí: len tie štyri údaje; riadky spojení, mená a záznamy uchované s upozorneniami zostávajú. Ďalší štart buildu s V86
stĺpce znova pridá, prázdne. Ak chcete ísť ďalej späť, pokračujte „Návratom z V85“. Kroky SQLite sa spúšťajú proti skutočnému
naplnenému súboru v `store/sqlite/tests_v86.rs`.

### Návrat z V87

Schéma V87 (4.10.1) pridáva jednu tabuľku a nič iné: `sign_in_addresses`, adresy, z ktorých sa každý účet za posledných
30 dní prihlásil (najviac 8 na účet), ktoré používajú [limity prihlásenia](security.md#limity-prihlásenia-a-zablokovanie). V87 drží
minimum kompatibility: build, ktorý V87 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build
odmietne, [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)). Známe adresy drží
iba v pamäti a účet, ktorý zmaže, si svoje riadky vezme so sebou. Ak chcete tabuľku aj tak odstrániť ručne, najprv zastavte DENIS (na
databáze V88 alebo novšej najprv zrušte novšie: „Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“,
„Návrat z V88“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE sign_in_addresses;
UPDATE schema_version SET version = 86 WHERE version = 87;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE sign_in_addresses;
PRAGMA user_version = 86;
```

Čo sa stratí: len tie adresy; účty a všetko ostatné zostáva. Ďalší štart buildu s V87 tabuľku znova
vytvorí, prázdnu, a napĺňa ju, ako sa ľudia prihlasujú. Ak chcete ísť ďalej späť, pokračujte „Návratom z V86“. Kroky SQLite
sa spúšťajú proti skutočnému naplnenému súboru v `store/sqlite/tests_v87.rs`.

### Návrat z V88

Schéma V88 (4.10.1) pridáva jeden stĺpec a nič iné: `switch_polls.poe_limit_pct`, ako blízko bola pri čítaní
[skupina PoE](switches.md) najbližšia k svojmu vlastnému prahu využitia, v percentách toho prahu. Prázdny stĺpec
znamená „neznáme“, ako v každom riadku predtým. V88 drží minimum kompatibility: build, ktorý V88 nepozná,
takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne, [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)) a stĺpec nechá prázdny. Ak ho chcete aj tak odstrániť ručne,
najprv zastavte DENIS (na databáze V89 alebo novšej najprv zrušte novšie: „Návrat z V92“, „Návrat z V91“, „Návrat z
V90“, „Návrat z V89“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE switch_polls DROP COLUMN poe_limit_pct;
UPDATE schema_version SET version = 87 WHERE version = 88;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE switch_polls DROP COLUMN poe_limit_pct;
PRAGMA user_version = 87;
```

Čo sa stratí: len ten údaj posledných čítaní. Ďalší štart buildu s V88 stĺpec znova pridá, prázdny, a
`poe_budget` sa znova posudzuje po troch čítaniach. Ak chcete ísť ďalej späť, pokračujte „Návratom z V87“. Kroky SQLite
sa spúšťajú proti skutočnému naplnenému súboru v `store/sqlite/tests_v88.rs`.

### Návrat z V89

Schéma V89 (4.10.1) pridáva jeden index a nič iné: `syslog_messages_entry`, uložené [riadky syslogu](syslog-input.md)
podľa položky odosielateľa, aby strop riadkov vedel zobrať najstaršie riadky položky, ktorá drží viac než svoj podiel. V89 drží
minimum kompatibility: build, ktorý V89 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build
odmietne, [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)). Ak ho chcete
aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V90 alebo novšej najprv zrušte novšie: „Návrat z V92“,
„Návrat z V91“, „Návrat z V90“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX syslog_messages_entry;
UPDATE schema_version SET version = 88 WHERE version = 89;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX syslog_messages_entry;
PRAGMA user_version = 88;
```

Čo sa stratí: nič; index nedrží vlastné údaje. Ďalší štart buildu s V89 ho znova vytvorí. Ak chcete
ísť ďalej späť, pokračujte „Návratom z V88“. Kroky SQLite sa spúšťajú proti skutočnému naplnenému súboru v
`store/sqlite/tests_v89.rs`.

### Návrat z V90

Schéma V90 (4.10.1) pridáva tri stĺpce a jeden index: `switch_hourly.cpu_n`, `mem_n` a `poe_n`, za koľko čítaní
[switcha](switches.md) stoja hodinové priemery procesora, pamäte a PoE, a `agent_outbox_weight`, čas a
veľkosť každého hlásenia vo fronte vzdialeného agenta. Prázdny stĺpec znamená „neznáme“, ako v každom riadku predtým: grafy
potom takú hodinu vážia jej zodpovedanými čítaniami, ako predtým. V90 drží minimum kompatibility: build,
ktorý V90 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne, [Návrat bez
obnovy](updates.md#návrat-bez-obnovy-od-460)). Ak ho chcete aj tak odstrániť ručne, najprv zastavte DENIS (na databáze
V91 alebo novšej najprv zrušte novšie: „Návrat z V92“, „Návrat z V91“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX agent_outbox_weight;
ALTER TABLE switch_hourly DROP COLUMN poe_n;
ALTER TABLE switch_hourly DROP COLUMN mem_n;
ALTER TABLE switch_hourly DROP COLUMN cpu_n;
UPDATE schema_version SET version = 89 WHERE version = 90;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX agent_outbox_weight;
ALTER TABLE switch_hourly DROP COLUMN poe_n;
ALTER TABLE switch_hourly DROP COLUMN mem_n;
ALTER TABLE switch_hourly DROP COLUMN cpu_n;
PRAGMA user_version = 89;
```

Čo sa stratí: len tie počty; priemery zostávajú. Ak chcete ísť ďalej späť, pokračujte „Návratom z V89“. Kroky SQLite
sa spúšťajú proti skutočnému naplnenému súboru v `store/sqlite/tests_v90.rs`.

### Návrat z V91

Schéma V91 (4.11.0) pridáva jednu tabuľku, `equipment_config_files`: [konfiguračné súbory](config-files.md) uložené k
sieťovému prvku, komprimované a šifrované. Ich kľúčom je riadok nastavení `config_files.key`, ktorý existuje iba
vtedy, keď nejaký súbor je. V91 drží minimum kompatibility: build, ktorý V91 nepozná, takú databázu používa, ako je
(SQLite; na PostgreSQL ju starší build odmietne, [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)). Súbory
nezobrazí a kým je tam riadok `config_files.key`, **odmietne** `denis secrets rotate`, zmenu dátového kľúča aj `denis
secrets downgrade-envelope`, lebo nevie, čo ten zapečatený riadok je; odmietnutím sa nič nezmení. Najprv súbory
odstráňte v konzole 4.11.0 (riadok zmizne s posledným), alebo oboje odstráňte ručne: najprv zastavte DENIS (na
databáze V92 ju najprv zrušte: „Návrat z V92“), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';
DROP TABLE equipment_config_files;
DELETE FROM settings WHERE key = 'config_files.key';
UPDATE schema_version SET version = 90 WHERE version = 91;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE equipment_config_files;
DELETE FROM settings WHERE key = 'config_files.key';
PRAGMA user_version = 90;
```

Čo sa stratí: každý uložený konfiguračný súbor. Tie, ktoré ešte potrebujete, si predtým stiahnite. Ak chcete ísť ďalej
späť, pokračujte „Návratom z V90“. Kroky SQLite sa spúšťajú proti skutočnému naplnenému súboru v
`store/sqlite/tests_v91.rs`.

### Návrat z V92

Schéma V92 (4.11.0) pridáva jednu tabuľku, `finding_origins`: z ktorého rozhrania prišlo každé zistenie [prepojeného
zariadenia](asset-management.md#jedno-zariadenie-viac-rozhraní) a akú malo pracovnú položku, aby *Zrušiť prepojenie*
vrátilo oboje. Nič iné sa nemení a V92 drží minimum kompatibility: build, ktorý V92 nepozná, takú databázu používa,
ako je (SQLite; na PostgreSQL ju starší build odmietne, [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)).
Prepája a ruší prepojenia ako predtým: zistenia aj práca ostávajú pri zariadení a záznam o prepojení, ktoré ukončil,
sa neskôr nepoužije. Ak chcete tabuľku aj tak odstrániť ručne, najprv zastavte DENIS, potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE finding_origins;
UPDATE schema_version SET version = 91 WHERE version = 92;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE finding_origins;
PRAGMA user_version = 91;
```

Čo sa stratí: iba tieto záznamy, s kópiami pracovných položiek, ktoré sa pri prepojení spojili s položkami zariadenia:
rozhranie, ktorého prepojenie sa zruší neskôr, nechá svoje zistenia aj prácu na nich pri zariadení. Samotné zistenia a
pracovné položky ostanú. Ak chcete ísť ďalej späť, pokračujte „Návratom z V91“. Kroky SQLite sa spúšťajú proti
skutočnému naplnenému súboru v `store/sqlite/tests_v92.rs`.

### Návrat z V84

Schéma V84 (4.9.0) pridáva uloženú revíziu záznamov Prevádzky a nič iné: hodnotu, ktorá sa zmení vždy, keď sa zmaže vzťah,
vyhľadané meno alebo riadok spojenia (retencia, zmazané zariadenie, zmazanie histórie spojení) a vždy, keď sa započíta stratený
záznam spojenia, nech to zapíše čokoľvek, posúvanú triggermi samotnej databázy. Na SQLite je to jeden riadok nastavenia,
`traffic.revision` (šestnásť náhodných bajtov); na PostgreSQL sekvencia `traffic_revision_seq`, ktorú zápis posunie bez
zamknutia riadka. Automatické obnovovanie stránky Prevádzka ju porovnáva, takže na zmazaný záznam sa nikdy neodpovie
„nezmenené“. Žiadna tabuľka ani stĺpec sa nemení a V84 drží minimum kompatibility: build, ktorý V84 nepozná, takú databázu
používa, ako je (SQLite; na PostgreSQL ju starší build odmietne,
[Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)); jeho mazania spúšťajú triggery, ktoré menia len tú
revíziu. Ak ju chcete aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V85 alebo novšej ju najprv zrušte:
„Návrat z V92“, „Návrat z V91“, „Návrat z V90“, „Návrat z V89“, „Návrat z V88“, „Návrat z V87“, „Návrat z
V86“, „Návrat z V85“), potom (najprv triggery):

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TRIGGER IF EXISTS denis_traffic_revision ON edges;
DROP TRIGGER IF EXISTS denis_traffic_revision ON dns_names;
DROP TRIGGER IF EXISTS denis_traffic_revision ON connection_lines;
DROP TRIGGER IF EXISTS denis_traffic_revision ON connection_line_loss;
DROP FUNCTION IF EXISTS denis_traffic_revision();
DROP SEQUENCE IF EXISTS traffic_revision_seq;
UPDATE schema_version SET version = 83 WHERE version = 84;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TRIGGER IF EXISTS traffic_revision_edges_delete;
DROP TRIGGER IF EXISTS traffic_revision_names_delete;
DROP TRIGGER IF EXISTS traffic_revision_lines_delete;
DROP TRIGGER IF EXISTS traffic_revision_losses_insert;
DROP TRIGGER IF EXISTS traffic_revision_losses_update;
DROP TRIGGER IF EXISTS traffic_revision_losses_delete;
DELETE FROM settings WHERE key = 'traffic.revision';
PRAGMA user_version = 83;
```

Nič sa nestratí: bez riadka (SQLite) alebo sekvencie (PostgreSQL) každé automatické obnovenie stránky Prevádzka číta riadky,
ako stlačenie **Obnoviť**. **Čo V84 stojí na SQLite:** každý zmazaný riadok vzťahu, mena alebo riadka spojenia (retenčný priechod,
zmazané zariadenie) a každá započítaná stratená minúta prepíše v tej istej transakcii aj jeden riadok nastavenia (najlepší
odhad: pár mikrosekúnd na riadok; nezmerané). Nový záznam nespustí žiadny trigger. Ak chcete ísť ďalej späť, pokračujte
„Návratom z V83“. Kroky SQLite sa spúšťajú proti skutočnému súboru v `store/sqlite/tests_v84.rs`.

### Návrat z V83

Schéma V83 (4.9.0) pridáva dve tabuľky a tri stĺpce. `connection_lines` drží záznam každého spojenia (jeden riadok na spojenie
alebo úsek aktivity: zariadenie, druhá strana, porty, začiatok, trvanie, bajty, keď sa dajú zistiť), s dvoma indexmi;
`connection_line_loss` počíta na minútu a dôvod záznamy, ktoré sa nezapísali. `edges` dostane tri nulovateľné stĺpce,
`protocol`, `protocol_why` a `port_basis`. Nič, čo starší program číta, sa nemení a V83 drží minimum kompatibility: build,
ktorý V83 nepozná, takú databázu používa, ako je (SQLite; na PostgreSQL ju starší build odmietne,
[Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)). Riadky spojení nezapisuje, nemaže ani neorezáva, takže
miesto, ktoré zaberajú, zostane obsadené (a je v každej zálohe), kým znova nebeží build s V83 alebo sa tabuľky neodstránia. Ak
ich chcete odstrániť ručne, najprv zastavte DENIS (na databáze V84 alebo novšej ich najprv zrušte), potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE connection_line_loss;
DROP TABLE connection_lines;
ALTER TABLE edges DROP COLUMN port_basis;
ALTER TABLE edges DROP COLUMN protocol_why;
ALTER TABLE edges DROP COLUMN protocol;
UPDATE schema_version SET version = 82 WHERE version = 83;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's own database; SQLite 3.35 or newer for DROP COLUMN, which DENIS bundles)
DROP TABLE connection_line_loss;
DROP TABLE connection_lines;
ALTER TABLE edges DROP COLUMN port_basis;
ALTER TABLE edges DROP COLUMN protocol_why;
ALTER TABLE edges DROP COLUMN protocol;
PRAGMA user_version = 82;
```

Odstránením tabuľky zmiznú aj jej indexy. Súbor sa nezmenšuje: uvoľnené stránky sa využijú, alebo ich vráti `VACUUM`. Čo sa
stratí: riadky spojení, záznam toho, čo sa stratilo, a protokol uložený pri vzťahoch. Samotné vzťahy zostávajú a v sieti sa nič
nemení. Ďalší štart buildu s V83 tabuľky a stĺpce znova vytvorí prázdne. Ak chcete ísť ďalej späť, pokračujte „Návratom z
V82“. Kroky SQLite sa spúšťajú proti skutočnému naplnenému súboru v `store/sqlite/tests_v83.rs`.

### Návrat z V82

Schéma V82 (4.8.0) pridáva jednu tabuľku, `ai_use_daily`: prehľad používania AI, jeden riadok na zariadenie, AI službu a deň
(spojenia, odoslané a prijaté bajty, prvý a posledný čas), s dvoma indexmi. Nie je v nej doménové meno, adresa ani meno
používateľa. Nič iné sa nemení a V82 drží minimum kompatibility: build, ktorý V82 nepozná, takú databázu používa, ako je
(SQLite; na PostgreSQL ju starší build odmietne, [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460)), len
používanie AI nezaznamenáva ani neukazuje. Dva kľúče nastavení (`ai_use.enabled`, `ai_use.retention_days`) starší program
ignoruje. Ak chcete tabuľku aj tak odstrániť ručne, najprv zastavte DENIS (na databáze V83 alebo novšej ich najprv zrušte),
potom:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE ai_use_daily;
UPDATE schema_version SET version = 81 WHERE version = 82;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE ai_use_daily;
PRAGMA user_version = 81;
```

Čo sa stratí: riadky prehľadu používania AI. Upozornenia pravidiel AI služieb zostávajú (upozornenie si drží vlastné doklady) a
rozhodnutia pre jednotlivé AI služby sú nastavenie a zostávajú; žiadne zariadenie sa nedotkne. Ďalší štart buildu s V82 tabuľku
znova vytvorí prázdnu. Ak chcete ísť ďalej späť, pokračujte „Návratom z V81“. Kroky SQLite sa spúšťajú proti skutočnému súboru
v `store/sqlite/tests_v82.rs`.

### Doručovací front nemá prepínač

Od 4.4 sa správy kanálov (prúd upozornení, zoskupené incidenty) zapisujú do frontu v tom istom databázovom kroku, ktorý posúva
kurzor kanála, a odosielateľ ich posiela s opakovaniami; prijímač, ktorý nebeží, reštart ani failover už správu nestratia a
správa sa posiela aspoň raz, nikdy presne raz (po páde medzi odoslaním a poznačením, že bola odoslaná, ju prijímač môže
dostať dvakrát, pri všeobecnom webhooku s tým istým `Idempotency-Key`). Nastavenie na vypnutie frontu neexistuje a ani druhá,
priama cesta odosielania: prepínač, ktorý by len zastavil odosielateľa, by nechal správy hromadiť neodoslané. Cestou späť je
návrat vyššie (kurzorov sa nedotkne, takže starší build z nich pokračuje). Oznámenia (vynucovacie akcie, relácie MSP, problémy
konektorov a zachytávania) idú tým istým frontom, jeden riadok na kanál, takže kanál, ktorý nebeží, sa opakuje samostatne a
ostatné nezdržuje. Správy vynucovania a MSP sa posielajú vo vlastnom pruhu na kanál, pred prúdom upozornení: upozornenie,
ktoré stále zlyháva, ich nikdy neoneskorí a nikdy sa nezložia do súhrnu. Údaje sú na `/metrics` (`denis_delivery_queued`,
`denis_delivery_oldest_seconds`, `denis_delivery_dead_total`, `denis_delivery_dropped_total`,
`denis_delivery_attempts_total`) a ako varovania Stavu.

V konzole *Nastavenia → Oznámenia* ukazuje tie isté údaje na kanál (čakajúce správy a vek najstaršej, doručené a vzdané za 24
hodín, posledný úspech a chyba, z databázy, takže prežijú reštart). **Odoslať znova nedoručené** na kanáli a **Odoslať znova**
na riadku zoznamu *Doručenia* zaradia vzdanú správu ešte raz (upozornenia staré najviac 7 dní); obe sa auditujú. Prúd
incidentov SIEM a webhook z príkazového riadka sú kanály toho istého frontu. Správa sa uchováva 30 dní po doručení a 90 dní po
vzdaní; čakajúce správy sa nikdy neorezávajú podľa počtu.

### Návrat riadiacej schémy C2 (4.10.0)

4.10.0 pridáva operátorom MSP v riadiacom úložisku jeden stĺpec: `must_change` (technik vytvorený alebo s novým heslom v konzole
si musí najprv zvoliť vlastné). Je to verzia 8 SQLite `control.db` a riadiaca schéma `C2` PostgreSQL (`denis_control`). Krok je
doplnkový a opakované spustenie neublíži.

* **SQLite:** netreba nič. Starší DENIS otvorí `control.db` verzie 8, stĺpec nečíta ani nezapisuje a funguje ďalej (testované:
  `schema_v8_adds_the_password_change_flag_runs_twice_and_an_older_build_still_works`). Technik, ktorý ešte musel heslo zmeniť,
  sa potom môže prihlásiť jednorazovým heslom bez výzvy. Riadiace úložisko zo zálohy 4.10.0 staršia obnova odmietne (jeho
  verzia je vyššia); obnovte ho s 4.10.0.
* **PostgreSQL:** starší DENIS odmietne riadiacu schému novšiu než vlastnú (`C2`, newer than this build). Zastavte DENIS na
  každom uzle, potom odstráňte stĺpec a vráťte značku:

  ```
  ALTER TABLE denis_control.operators DROP COLUMN IF EXISTS must_change;
  UPDATE denis_control.schema_version SET version = 1;
  ```

  Potom spustite starší DENIS. (zdokumentované; krok PostgreSQL sa skompiloval, v tejto zmene sa proti serveru nespustil.)

### Návrat z riadiacej schémy C3 (4.10.1)

4.10.1 pridáva do riadiaceho úložiska jednu tabuľku: `operator_addresses`, adresy, z ktorých sa technik MSP za posledných
30 dní prihlásil (najviac 8 na technika). Je to verzia 9 SQLite `control.db` a riadiaca schéma `C3`
PostgreSQL (`denis_control`). Krok je aditívny a dá sa spustiť znova bez škody.

* **SQLite:** netreba nič robiť. Starší DENIS otvorí `control.db` verzie 9, tabuľku nečíta ani nezapisuje a
  funguje ďalej. Riadiace úložisko zo zálohy 4.10.1 staršia obnova odmietne (jeho verzia je vyššia); obnovte ho s
  4.10.1.
* **PostgreSQL:** starší DENIS odmietne riadiacu schému novšiu než vlastnú (`C3`, newer than this build). Zastavte DENIS na
  každom uzle, potom odstráňte tabuľku a vráťte značku:

  ```
  DROP TABLE IF EXISTS denis_control.operator_addresses;
  UPDATE denis_control.schema_version SET version = 2;
  ```

  Potom spustite starší DENIS (ak chcete ísť pred 4.10.0, pokračujte „Návratom z riadiacej schémy C2“). (zdokumentované; krok
  PostgreSQL sa skompiloval, v tejto zmene sa proti serveru nespustil.)

### Návrat z riadiacej schémy C4 (4.10.1)

4.10.1 pridáva do riadiaceho úložiska druhú tabuľku: `remote_used_hosts`, mená portálov, ktoré uvoľnili zákazníci, ktorí sa už
pripojili; také meno sa nikdy nedá inému zákazníkovi. Je to verzia 10 SQLite `control.db` a riadiaca schéma
`C4` PostgreSQL (`denis_control`). Krok je aditívny a dá sa spustiť znova bez škody.

* **SQLite:** netreba nič robiť. Starší DENIS súbor otvorí, tabuľku nečíta a funguje ďalej; meno uvoľnené, kým
  beží starší DENIS, sa neuchová.
* **PostgreSQL:** zastavte DENIS na každom uzle, potom odstráňte tabuľku a vráťte značku (uchované mená sa stratia):

  ```
  DROP TABLE IF EXISTS denis_control.remote_used_hosts;
  UPDATE denis_control.schema_version SET version = 3;
  ```

  Potom spustite starší DENIS (ak chcete ísť pred 4.10.1, pokračujte „Návratom z riadiacej schémy C3“). (zdokumentované; krok
  PostgreSQL sa skompiloval, v tejto zmene sa proti serveru nespustil.)

### Záchranné kódy po návrate (4.10.0)

4.10.0 ukladá záložné kódy autentifikačnej aplikácie v novej podobe a existujúce prevedie asi minútu po štarte (po
aktualizácii: keď sa nová verzia potvrdí). Krok schémy neexistuje a minimum kompatibility zostáva, takže starší DENIS databázu
otvorí, ale novú podobu nepozná: **odmietne** každý prevedený záchranný kód a každý vytvorený v 4.10.0. Neprejde nič, čo by
nemalo.

* **Nedotknuté:** heslo s kódom z aplikácie, passkeys, jednotné prihlásenie.
* **Aktualizácia, ktorá sa sama vráti** pred potvrdením, nič neprevedla; odmietnuté sú potom len kódy vytvorené v 4.10.0 v tých
  minútach.
* **Skôr, než sa vrátite ručne:** uistite sa, že aspoň jeden administrátor sa vie prihlásiť aplikáciou alebo passkey, nie len
  záchranným kódom.
* **Po návrate:** kto chce záložné kódy, vytvorí si nové (*Môj účet* → *Nové záložné kódy*, s heslom a kódom z aplikácie).
  Niekoho bez aplikácie resetuje administrátor (*Používatelia* → *Resetovať*) alebo na hostiteľovi
  `denis user reset-mfa <name>`. Ďalšia aktualizácia na 4.10.0 alebo novšiu také kódy znova prevedie; prevedené kódy, ktoré
  neboli použité ani nahradené, tam znova fungujú.
* **Obnovenie kópie urobenej pred aktualizáciou** vráti kódy, aké boli vtedy, aj pre staršiu verziu. Kódy použité od tej kópie
  znova fungujú.
* **Dvojica s vysokou dostupnosťou:** aktualizujte oba uzly. Ak prevezme uzol so staršou verziou, záložné kódy odmieta, kým
  zase nevedie uzol s 4.10.0.

Žiadny príkaz kódy nezmení späť: staršia podoba sa z novej nedá vypočítať.

## Obnovovanie zoznamu hrozieb

`--threat-list bad-ips.txt` sa číta znova, kedykoľvek sa súbor zmení, takže obnovovanie je cron úloha, ktorá súbor nahradí
(zapíšte pod dočasným názvom a premenujte, aby DENIS nikdy nečítal napoly zapísaný súbor). Keď je nový súbor poškodený, DENIS
ponechá starý zoznam a zapíše varovanie. Verejné blocklisty (abuse.ch Feodo Tracker, ThreatFox a URLhaus, Spamhaus DROP a
ASN-DROP, zoznam výstupných uzlov Tor) si DENIS vie sťahovať a obnovovať sám, po zapnutí v *Nastavenia* → **Dáta** →
**Zdroje zoznamov hrozieb**, pozri
[Pravidlá detekcie › `threat_list_match`](detection-rules.md#threat_list_match-kontakt-so-známou-škodlivou-adresou-potrebuje---flows-a-zoznam-hrozieb).

## Logy

DENIS loguje na štandardný chybový výstup (systemd: `journalctl -u denis`). `RUST_LOG=debug` pridá podrobnosti. Tajomstvá (URL
webhookov, kľúče, heslá, tokeny) sa nikdy nelogujú.

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým vypisovali na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) pri
popisku, ktorý vysvetľuje; „Viac v dokumentácii“ v ňom vedie sem.

* Stav: problémy sú prvé, v skupinách. Potom jeden riadok na každú funkciu, aj na vypnutú, potom tento server a jeho práca na
  pozadí. Pozri [Stránku Stav](#stránka-stav).
* Ako často sa najnovšia miestna záloha posiela aj na nastavený cieľ nahrávania záloh, nezávisle od rozvrhu vyššie.
* 1 až 1095 dní (3 roky). 180 dní (6 mesiacov) je rozumná predvolená hodnota; rušná sieť so zapnutou evidenciou tokov môže za
  dlhé obdobia vytvoriť veľkú databázu, preto ju držte tak krátku, ako dovoľujú vaše potreby reportovania.

<!-- source-sha256: 4b721f56c2d7ce125b39191f5d635ecda4598cb74fff906281199dc509523db6 -->
