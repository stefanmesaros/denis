# Aktualizácie

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/updates.md).*

DENIS vám vie povedať, že vyšla nová verzia, ukázať, čo sa zmenilo, a nainštalovať ju za vás: **hneď alebo v čase, ktorý
si zvolíte**, najprv so zálohou a bez zásahu do vašich údajov. **Bezpečnostné aktualizácie sa inštalujú samy** (pri novej
inštalácii od verzie 4.2 predvolene zapnuté, vypnete ich jedným prepínačom): pozri
[Automatické bezpečnostné aktualizácie](#automatické-bezpečnostné-aktualizácie).

## Ako to funguje pre vás

1. Každých pár hodín sa DENIS opýta GitHubu, či existuje novšie **vydanie**. Ak áno, pod hlavičkou sa objaví pruh:
   *„DENIS 4.11.0 je dostupný. Čo je nové“* (vidí ho každý; inštalovať môžu len administrátori).
2. **Čo je nové** otvorí zoznam zmien a vaše možnosti:
   * **Nainštalovať teraz**: zoznam priebehu ukazuje každý krok; stránka sa znova načíta na novej verzii.
   * **Naplánovať**: vyberte čas (napríklad dnes v noci o 03:00); DENIS nainštaluje vtedy.
   * **Pripomenúť o 3 dni** alebo **Preskočiť túto verziu**.
3. **Nastavenia → Systém → Aktualizácie** ukazuje aktuálnu verziu, kedy DENIS naposledy kontroloval, a **Skontrolovať aktualizácie teraz**.

## Čo sa deje počas inštalácie a prečo je bezpečná

| Krok | Podrobnosť |
|---|---|
| Overenie | Zoznam kontrolných súčtov vydania musí niesť platný **podpis** jedného z [dvoch kľúčov vydaní](#dva-kľúče-vydaní) projektu (verejné kľúče sú zabudované vo vašom DENIS). Súbor, ktorý nezodpovedá podpísanému kontrolnému súčtu, sa odmietne. Samotný kompromitovaný účet na GitHube vám nedokáže podsunúť kód. |
| Test | Skôr než sa čokoľvek nahradí, nový program sa opýta na svoju verziu; ak sa na tomto počítači nedá spustiť, aktualizácia sa zastaví a nič sa nezmení. |
| Záloha | **Od verzie 4.6.0 na SQLite patrí kópia k migrácii:** nový program pri prvom štarte, skôr než čokoľvek zmení, zapíše overenú kópiu každej databázy, ktorú sa chystá povýšiť, do priečinka `backups` (`denis-before-<version>-<time>.db`, prístupná len vlastníkovi; v každom priečinku sa ponecháva päť najnovších; tenanti v `backups/tenants/<id>/`). Platí to pre každý spôsob aktualizácie (toto tlačidlo, balík, obraz kontajnera, človek, ktorý program nahradí) a medzi kópiou a povýšením sa nedá nič zapísať. Inštalátor len vopred skontroluje, že sa kópie zmestia, a inak aktualizáciu nezačne: dvojnásobok veľkosti každej databázy (s jej logom zápisov vopred, write-ahead log), ktorú nový program povyšuje, spočítaný za všetky databázy, ktorých kópie idú na ten istý disk; databáza, ktorú nový program nepovyšuje, miesto nepotrebuje. Nový program skontroluje pred každou kópiou znova: dvojnásobok veľkosti databázy, alebo jednonásobok, ak už aktualizácia nainštalovaná verziou 4.5.x drží kópiu tejto databázy (pozri [Voľné miesto na aktualizáciu](#voľné-miesto-na-aktualizáciu)). Ak sa kópiu pri štarte nepodarí urobiť, databáza sa **nepovýši** a štart zlyhá (predchádzajúci program nedotknutý súbor stále otvorí); `DENIS_MIGRATE_WITHOUT_COPY=1` povýši bez kópie, na vaše vlastné riziko (Stav to uvádza). Na PostgreSQL inštalátor pred prepnutím stále robí `pg_dump` (tenanti: vedľa neho po jednom archíve; ak niektorý z nich zlyhá, aktualizácia sa nezačne); aktualizácia urobená mimo zabudovaného aktualizátora tam žiadny nerobí, urobte si ho sami. Aktualizácie nainštalované verziou 4.5.x robili kópiu v starom programe, ako predtým. |
| Prepnutie | Starý program sa ponechá ako `denis.previous`, nový zaujme jeho miesto a DENIS sa reštartuje **na mieste** (ten istý proces, tie isté argumenty). |
| Potvrdenie | Aktualizácia sa považuje za dokončenú, keď nová verzia bežala aspoň minútu **a** fungujú jej povinné časti (pozri [Ako sa aktualizácia potvrdzuje](#ako-sa-aktualizácia-potvrdzuje)); samotný čas ju nepotvrdí. Dovtedy (najviac asi jedenásť minút po dokončení štartu novej verzie) DENIS nespúšťa sám od seba žiadnu automatickú reakciu; pozri [Nikdy uprostred vynucovacej akcie](#nikdy-uprostred-vynucovacej-akcie). Ak sa nová verzia dvakrát nespustí, **predchádzajúca verzia sa vráti automaticky**. Od verzie 4.6.0 sa databáza vracia z kópie len vtedy, keď predchádzajúca verzia nedokáže použiť povýšenú databázu ([Návrat bez obnovy](#návrat-bez-obnovy-od-460)); konzola vám povie, čo sa stalo. |

### Dva podpisy (4.11.0)

Od 4.11.0 nesie vydanie na svojom zozname kontrolných súčtov **dva** podpisy: podpis Ed25519 z procesu vydania
(`SHA256SUMS.sig`) a postkvantový, **SLH-DSA-SHA2-256s** (FIPS 205; `SHA256SUMS.sig2`), ktorý tvorca DENIS pridáva na
vlastnom počítači po zostavení vydania. Podpísané zoznamy a zoznam verzií na usedenis.com dostanú kópiu s oboma
(`lists-v2.json`, `latest-v2.json`).

* **V 4.11.0 rozhoduje prvý podpis, ako doteraz.** DENIS skontroluje druhý podpis každého vydania, ktoré inštaluje, a
  povie výsledok: v *Nastavenia → Systém → Aktualizácie*, v logu a v `GET /api/update` (`second_signature`: `good`,
  `missing`, `unread` alebo `bad`). Vydanie, ktoré ho ešte nemá alebo ktorého druhý podpis sa nedá overiť, sa aj tak
  nainštaluje. Ak DENIS povie, že sa niektorý overiť nepodarilo, dajte prosím vedieť projektu DENIS.
* 4.11.0 kontroluje prvý podpis zoznamov a zoznamu verzií a kópie s oboma nečíta.
* **Neskoršia verzia bude vyžadovať oba**, aby na podstrčenie programu nestačilo ani uniknuté tajomstvo zostavovania,
  ani prelomenie jedného algoritmu. Plánuje sa to pre 4.11.1.
* **Inštalátor druhý podpis oznámi a nikdy ho nevyžaduje**, a kontroluje ho iba vtedy, keď má počítač OpenSSL 3.5
  alebo novší (staršie tento algoritmus nepoznajú). Ručná inštalácia teda ostáva vždy možná.
* Kým najnovšiemu vydaniu ešte chýba niektorý zo súborov, kontrola aktualizácií ponúkne najnovšie úplné pred ním,
  takže vydanie, ktoré sa práve dokončuje, nezdržiava to, ktoré si môžete nainštalovať.
* DENIS 4.10 a staršie kontrolujú iba prvý podpis a na 4.11.0 sa aktualizujú ako zvyčajne.
* **Vlastná kópia súborov vydania** (zrkadlo vo vašej sieti) pre 4.11.0 nič nové nepotrebuje. Pridajte
  `SHA256SUMS.sig2`, `lists-v2.json` a `latest-v2.json` skôr, než nainštalujete verziu, ktorá ich vyžaduje.

### Dva kľúče vydaní

Od 4.10.1 DENIS prijíma podpis ktorýmkoľvek z dvoch kľúčov, ktoré sú v ňom zabudované. **Hlavný kľúč** podpisuje každé
vydanie. **Záložný kľúč** nepodpisuje nič, kým je hlavný kľúč v bezpečí; jeho súkromná časť sa drží offline. Ak sa
hlavný kľúč niekedy stratí alebo unikne, ďalšie vydanie sa podpíše záložným kľúčom, nainštaluje sa ako každé iné a
starý hlavný kľúč už neprijíma. Čokoľvek táto dokumentácia hovorí o „kľúči vydaní“, platí pre oba: tlačidlo
aktualizácie, automatické aktualizácie, náhradný hostiteľ, vzdialení agenti, podpísané zoznamy aj inštalátor. DENIS
starší ako 4.10.1 pozná iba hlavný kľúč a potom by sa musel aktualizovať ručne inštalátorom. Kľúče, ktoré podpisujú
licencie, sú iné.

Aktualizácia vaše údaje nemení: nová verzia databázu migruje dopredu presne tak ako pri každom ručnom povýšení,
a až potom, čo záloha existuje. Ponúkajú sa len novšie verzie; staršia sa nikdy neinštaluje.

## Keď automatický návrat nie je možný

### Návrat bez obnovy (od 4.6.0)

Každá databáza nesie **hranicu kompatibility**: najstarší DENIS, ktorý ju ešte dokáže používať (riadok nastavení
`schema.min_reader`, napríklad `{"schema": 65, "version": "4.6.0"}`). Väčšina zmien formátu len niečo pridáva (tabuľku,
stĺpec s predvolenou hodnotou), čo si starší DENIS jednoducho nevšíma; tie hranicu nemenia. Zvýši ju len zmena, ktorú by
starší DENIS čítal nesprávne, a poznámky k vydaniu hovoria, kedy to vydanie robí. DENIS na hranici alebo nad ňou otvorí
databázu aj vtedy, keď je jej číslo formátu novšie než jeho vlastné: nič sa nemigruje, číslo sa nemení, jedno varovanie
v logu to povie a `GET /api/health` ukáže formát databázy, programu a hranicu (pole
`ha.schema`).

Keď teda aktualizácia hranicu nezvýšila a nová verzia sa musí vrátiť, **vymení sa len program: nič sa neobnovuje
a nič zaznamenané od aktualizácie sa nestratí** (upozornenia, nastavenia, záznam o blokovaniach, ktoré na zariadeniach
stále sú). Keď hranicu zvýšila, ako predtým sa vráti kópia urobená pred povýšením; všetko zaznamenané po tej kópii
v obnovenej databáze nie je. Rozhoduje sa pre každú databázu osobitne (hlavná a každého tenanta) a poznámka o návrate
pri každej uvádza, či bola ponechaná alebo obnovená. Kým aktualizácia nie je potvrdená, stav aktualizácie v API
hovorí, čo by to bolo (`rollback_kind`: `swap`, `restore` s `copy_at`, časom kópie, alebo `manual`; box
aktualizácie v konzole to vo verzii 4.6.0 ešte neukazuje).

Vo verzii 4.7.0 dva druhy údajov zvyšujú hranicu v transakcii, ktorá ich zapisuje (nič iné z 4.7.0 to nerobí): zapečatené
tajomstvo klienta jednotného prihlásenia a zoznam hrozieb zaradený do skúšobnej doby (starší DENIS skúšobnú dobu nepozná
a takému zoznamu by dovolil blokovať každú zhodu samostatne). Databáza, ktorá neobsahuje ani jedno, si hranicu ponecháva
a 4.6.x ju na SQLite stále používa; databáza, ktorá obsahuje niektoré, sa pri návrate aktualizácie obnoví z kópie. Bez obnovy:
zastavte DENIS a spustite
`denis secrets undo-v77` ([Prevádzka](operations.md#návrat-z-v77)).

4.10.0 hranicu nezvyšuje, ale staršia verzia odmieta obnovovacie kódy autentifikačnej aplikácie, ktoré 4.10.0
previedla alebo vytvorila (prihlásenie samotnou aplikáciou dotknuté nie je):
[Obnovovacie kódy po návrate](operations.md#záchranné-kódy-po-návrate-4100).

Obmedzenia, povedané priamo:

* Funguje to medzi dvoma verziami, ktoré obe poznajú hranicu: **4.6.0 a novšie, na SQLite**. Návrat zo 4.6.0 na
  4.5.x funguje ako predtým (obnoví sa kópia), pretože 4.5.x odmieta každé novšie číslo formátu. Prvá aktualizácia, ktorá
  sa môže vrátiť bez obnovy, je zo 4.6.0 na nasledujúcu verziu.
* **PostgreSQL:** vo verzii 4.6.0 bez zmeny. Hranica sa zaznamená a program pod ňou sa odmietne so správou, ktorá
  uvedie potrebnú verziu, ale starší program stále odmieta novšie číslo schémy a **po zmene schémy neexistuje automatický
  návrat** (pozri prvú odrážku nižšie).
* To, že starší DENIS funguje nad novšou aditívnou databázou, je **otestované automatickými testami** (celý zoznam kontraktu
  úložiska sa spúšťa proti takej databáze), zatiaľ nie na skutočnej inštalácii: prvým skutočným prípadom bude 4.6.0
  a nasledujúca verzia.

### Keď sa nedokáže vrátiť sám

Štarty sa počítajú, až keď nový program prečítal svoje voľby, získal zámok a našiel svoje údaje. Verzia, ktorá zlyhá
skôr (napríklad odmietne voľbu, ktorú používate), sa nepočíta: starý program vráťte ručne.

Po prepnutí musí nový program bežať aspoň minútu a ukázať, že funguje (pozri nižšie). Ak sa dvakrát nespustí, tretí štart
vráti predchádzajúci program (a na SQLite aj databázu spred aktualizácie, ak sa zmenil jej formát). Od verzie 4.6.1 sa štart
počíta ako zlyhaný len do 24 hodín od inštalácie a nie vtedy, keď beží agent a čaká na svoj master (stav *confirmed pending
master*): reštarty po výpadku napájania alebo po reboote počas dlhého výpadku už predchádzajúcu verziu nevracajú. Verzia
vyhodnotená ako zhoršená (pozri [Ako sa aktualizácia potvrdzuje](#ako-sa-aktualizácia-potvrdzuje)) sa stále vráti pri ďalšom
štarte. Od verzie 4.5.0 sa dva prípady (a od 4.5.2 tretí, posledný v tomto zozname) namiesto polovičného
vykonania odmietnu a nový program sa naďalej spúšťa:

* **PostgreSQL, schéma bola migrovaná.** Starý program odmieta schému novšiu než jeho vlastná (aj vo verzii 4.6.0,
  nech hranica kompatibility hovorí čokoľvek: PostgreSQL hranicu zatiaľ nepoužíva), takže jeho vrátenie by spôsobilo,
  že by sa nespustil ani jeden z uzlov. DENIS zaznamená verziu schémy pred aktualizáciou a tú, ktorú nový program
  našiel po otvorení databázy; ak sa líšia, starý program nevracia. Poznámka (v boxe aktualizácie v konzole a v logu
  pri každom štarte) uvádza obe verzie a dump spred aktualizácie. Ručný návrat: zastavte DENIS na oboch uzloch,
  obnovte tento dump pomocou `pg_restore --clean` a potom spustite predchádzajúcu verziu. Dump obsahuje hlavnú schému
  a riadiacu schému. Od 4.10.1 má každá schéma tenanta vlastný archív vedľa neho, v priečinku
  `denis-before-<version>-<time>.db.tenants` (od 4.5 do 4.10.0 boli v samotnom dumpe). S tenantmi obnovujte do novej,
  prázdnej databázy: najprv dump ako používateľ, ktorým sa DENIS pripája, potom každý `t_<id>.dump` ako administrátor
  databázy príkazom `pg_restore --dbname=<new database>`: jeho tabuľky patria role tenanta, ktorá musí existovať (na
  tom istom serveri existuje). Nová verzia, ktorá zlyhá skôr, než otvorí databázu, sa vráti ako predtým.
* **Chýba `denis.previous`.** Nič sa nemení (ani databáza) a poznámka to hovorí.
* **Kópiu na obnovu sa nedá urobiť alebo neprejde kontrolou** (nedostatok miesta, poškodená záloha, chýbajúca záloha
  databázy, ktorej formát sa zmenil). Od verzie 4.5.2 sa kópia na obnovu každej databázy (predvolenej aj každého
  tenanta) zapíše vedľa databázy, zosynchronizuje a skontroluje kontrolou integrity SQLite *predtým*, než sa čokoľvek
  zmení; ak ktorákoľvek zlyhá, nič sa nezmení, program sa nevráti a poznámka databázu pomenuje. Od 4.10.1 dôvod, ktorý
  môže pominúť (nedostatok miesta, databáza, do ktorej zapisuje iný program), nie je konečný: ďalšie štarty to skúsia
  znova, spolu päťkrát.

Keď sú kópie pripravené, značka sa prepíše na „restoring“ a program sa vráti; každá databáza sa potom prepne
jedným premenovaním (nahradená zostane vedľa nej aj so svojím logom zápisov vopred ako `...failed-<time>`;
obnovená databáza sa so starým logom nikdy nestretne). Návrat sa považuje za dokončený a značka sa odstráni, až keď je
každá databáza potvrdená späť. Od verzie 4.6.1 sa poznámka aj záznam, ktorý bráni automatickej aktualizácii znova
nainštalovať tú istú verziu, zapíšu (a zosynchronizujú) pred odstránením značky a inštalátor pred prepnutím
zosynchronizuje nový program aj `denis.previous` na disk, takže výpadok napájania v nevhodnej chvíli nemôže zanechať
prázdny súbor programu. Ak sa preruší alebo sa niektorý tenant nedá prepnúť, značka zostane a ďalší štart obnovu dokončí;
poznámka hovorí, čo ešte zostáva. Značka tiež zaznamenáva, ktoré databázy chce návrat vrátiť a v akom formáte vtedy
každá bola, a opakovanie sa toho drží:

* Databáza sa vráti, len ak je stále vo formáte, ktorý mala na začiatku návratu. Takú, ktorá sa medzitým posunula ďalej
  (migroval ju novší program), záloha spred aktualizácie nikdy nenahradí.
* Chýbajúca databáza sa vráti, len ak ju tento návrat sám odložil, čo dokazuje odložený súbor (značka pred premenovaním
  uvedie súbor, pod ktorý sa databáza odkladá, a opakovanie obnoví chýbajúcu databázu, len keď ten súbor existuje
  a je to presne ten naplánovaný); tenant, ktorý bol zmazaný, alebo databáza, ktorá zmizla z iného dôvodu, zostáva
  chýbajúca a poznámka to povie spolu so zálohou, z ktorej ju obnoviť ručne.
* Návrat, ktorý sa práve začína, berie len databázu, ktorú aktualizácia migrovala: jej formát musí byť nad tým spred
  aktualizácie a nie nad tým, čo zapisuje program, ktorý sa vracia. Staršia alebo taká, ktorú migroval neskorší program,
  zostane presne tak a poznámka to povie. Bezprostredne pred odložením sa databáza skontroluje ešte raz (formát a identita
  súboru); databáza, ktorá sa od plánu zmenila, zostáva nedotknutá.
* Starý program sa spustí až po overení výmeny: značka zaznamenáva hash `denis.previous` a súbor na ceste programu ho
  musí mať. Po neúspešnej výmene (aj spolu s neúspešným zápisom značky) sa nikdy nespustí program, ktorý sa práve vracal,
  a samotné chýbajúce `denis.previous` nie je dôkazom, že je na mieste starý program; ďalší štart to skúsi znova.
* Návrat môže dokončiť len program, ktorý sa vracal, a verzia, na ktorú sa vracalo. Ak beží tretia verzia (medzitým
  bolo urobené povýšenie balíkom alebo obrazom), značka sa s poznámkou zahodí a databázy zostanú tak, ako sú; zálohy
  urobené pred aktualizáciou zostávajú v priečinku záloh.
* Ak je na mieste stále nový program (starý sa nedal vrátiť, napríklad pre plný disk), naďalej beží namiesto toho, aby sa
  reštartoval; po treťom neúspešnom štarte sa návrat s poznámkou vzdá, podobne ako pri návrate bez `denis.previous`.
* **Keď databáza po návrate nie je späť** (4.11.0). Databáza, ktorá bola odložená bokom a ktorej kópiu sa zatiaľ nepodarilo dať na
  jej miesto (plný disk, kópia, ktorá zmizla), zastaví každý štart, aj keď ide o databázu jediného tenanta: DENIS by tam
  vytvoril prázdnu. Poznámka uvádza miesto a súbor, pod ktorým je novšia databáza uchovaná (`...failed-<time>`). Odstráňte
  príčinu (uvoľnite miesto, vráťte zálohu tam, kde ju poznámka uvádza) a spustite DENIS: návrat pokračuje. Ak je záloha
  nenávratne preč, zastavte DENIS a buď dajte na miesto databázy inú zálohu, ktorú urobila predchádzajúca verzia, alebo
  pokračujte s novšou verziou: premenujte uchovaný súbor späť (aj jeho súbor `-wal`, ak existuje) a znova nainštalujte
  program novšej verzie.
* **Návrat na verziu pred 4.5.2.** Tieto programy nepoznajú značku „restoring“ a pri prvom štarte ju odstránia.
  Databáza, ktorú sa nepodarilo prepnúť späť (poznámka uvádza ju aj jej zálohu), sa potom neskúša znova: pred spustením
  staršieho programu ju obnovte ručne zo zálohy uvedenej v poznámke.

V oboch prípadoch sa aktualizácia už nezapočítava do ďalších štartov; po potvrdení verzie poznámka zmizne. Uzol
dvojice, ktorý sa po aktualizácii vráti ako záložný (standby), je potvrdený, keď odpovedá jeho health responder (po
aspoň minúte), takže reštarty, kým vedie druhý uzol, už funkčnú verziu nevracajú.

**Čo návrat kontroluje a hlási (4.5.3).**

* *Jedno čítanie na databázu.* Návrat prečíta každý súbor databázy raz (zariadenie a inode, veľkosť, čas úpravy
  a `user_version` SQLite, spolu) a rozhoduje o spôsobilosti, robí kópiu na obnovu, zapisuje plán do značky
  a tesne pred výmenou porovnáva s tým istým snímkom. Súbor, ktorý medzitým zaujal cestu (iný program, povýšenie
  balíkom, ručná obnova), je iný snímok a zostáva nedotknutý, značka ostáva. Po premenovaní sa súbor pod odloženým
  menom porovná ešte raz; ak sa medzitým vsunul iný súbor, vráti sa späť. Databáza, ktorá chýba, sa obnoví len
  s dôkazom vo forme vlastného odloženého súboru návratu a len kým je cesta stále prázdna. Zostáva čas medzi dvoma
  systémovými volaniami (samotné premenovanie sa nedá podmieniť); počas návratu nespúšťajte nad dátovým adresárom iný
  program.
* *Starý program je ten zaznamenaný.* Inštalácia zaznamená SHA-256 programu, ktorý ponechala ako `denis.previous`;
  návrat odmietne `denis.previous` s iným hashom aj taký, ktorý je zhodný s bežiacim programom (nie je sa kam
  vrátiť). Zaznamenaný odtlačok sa nikdy nenahrádza novším čítaním, ani pri pokračujúcom návrate. Program sa tesne pred
  spustením hashuje znova a musí to stále byť ten overený.
* *Program a databázy sa hlásia osobitne.* Poznámka hovorí, že program bol vrátený, a osobitne, ktoré databázy
  boli obnovené, a vymenúva tie, ktorých sa návrat nedotkol, lebo nedokázal preukázať, že sú z aktualizácie
  (`DATABASES LEFT FOR MANUAL RESTORATION`, každá so svojou zálohou). Zoznam sa uchováva aj v
  `update-manual-restore.txt` v priečinku záloh. Tie obnovte ručne, so zastaveným DENIS.
* *Obmedzenie.* DENIS starší než 4.5.2 nepozná plán v značke a značku pri prvom štarte zahodí (pozri vyššie).
  Návrat na takú verziu vyžaduje ručný postup obnovy.

### Ako sa aktualizácia potvrdzuje

Od verzie 4.5.3 je minútový časovač len spodnou hranicou. Značka aktualizácie sa odstráni (aktualizácia je potvrdená), keď
bežiaca verzia ukáže, že jej povinné časti fungujú:

| Režim | Potvrdené, keď |
|---|---|
| Kolektor (konzola) | konzola odpovedá na požiadavku na svojej adrese (od 4.10.1; dovtedy stačil otvorený port) celou odpoveďou HTTP, cez HTTPS, keď ho poskytuje (od 4.11.0; spojenie, ktoré sa iba zavrie, odpoveďou nie je), databáza prijme zápis a zachytávanie nie je nefunkčné na všetkých rozhraniach. Tichá sieť je zdravá: na počet paketov sa nepozerá. |
| Záložný uzol dvojice | odpovedá health responder. |
| Agent | prvé hlásenie bolo doručené masteru. |

* **Master, ktorý sa nedá dosiahnuť** (odmietnuté spojenie, vypršanie času, žiadna trasa: výpadok WAN), nie je chybou
  novej verzie. Stav agenta je **confirmed pending master** (pole `update` v `/api/health`, poznámka v konzole a
  `update-status.json` v priečinku záloh). Značka zostáva, **nič sa nevracia**, nech výpadok trvá akokoľvek dlho,
  a verziu potvrdí prvé doručené hlásenie. Od 4.6.1 sa reštart agenta v tomto stave (výpadok napájania, reboot)
  tiež nepočíta ako zlyhaný štart. (Najlepší odhad: DENIS z agenta nevie zistiť, či master nebeží z vlastného
  dôvodu; každé zlyhanie prenosu posudzuje rovnako.) Master, ktorý odpovedal a hlásenie odmietol
  (odmietnutá dávka, HTTP 500, odmietnutý token), je neúspešné odoslanie: zhoršené.
* **Zhoršený** je povinná časť, ktorá zlyhala po prvej minúte, alebo ktorá nie je pripravená ani po desiatich minútach.
  Čo to je, hovorí poznámka v konzole, log a pole health `update: degraded`. Ak je automatický návrat **zapnutý**
  (predvolene), s aktualizáciou sa zaobchádza ako so zlyhaným štartom: DENIS sa raz reštartuje a štartovací strážca
  vráti predchádzajúcu verziu. S `--auto-rollback off` sa nič nereštartuje ani neobnovuje; o návrate rozhodnite ručne
  (poznámka uvádza kroky). Verzia, ktorá sa neskôr zotaví, sa potvrdí.
* Potvrdenie je viazané na aktualizáciu, pre ktorú bolo spustené (obe verzie a zaznamenané odtlačky starého aj nového
  programu); značku inej aktualizácie ním nikdy neodstráni. Značka, ktorá tam je a nedá sa prečítať, sa nepovažuje za
  dokončenú aktualizáciu (4.11.0): ostane a pozrie sa na ňu znova. Stav, ktorý sa nepodarilo zapísať do
  `update-status.json`, sa zapíše pri ďalšom pohľade.
* **Do potvrdenia DENIS nespúšťa sám od seba žiadnu automatickú reakciu** (pozastavenie (b), pozri
  [Nikdy uprostred vynucovacej akcie](#nikdy-uprostred-vynucovacej-akcie)); uvoľnenia a vypršania
  bežia a človek môže naďalej blokovať, pokiaľ by návrat z aktualizácie nevrátil databázu z jej kópie (vtedy
  čaká aj nové ručné blokovanie, od 4.6.1). Pozastavenie sa končí potvrdením, najneskôr však jedenásť minút po začiatku
  potvrdzovania (desať minút lehoty plus rezerva). Tieto minúty sa počítajú od okamihu, keď nová verzia dokončila štart
  (databázy skopírované a povýšené, všetci tenanti načítaní), od toho istého okamihu, od ktorého sa počíta
  desaťminútová lehota: až do revízie 4.6.0 sa pozastavenie počítalo od štartu procesu, takže štart dlhší než minútu
  (veľké databázy na kopírovanie a povýšenie) skončil pozastavenie ešte pred lehotou, kým verziu ešte bolo možné
  vrátiť a jej databázu obnoviť z kópie, čím by sa stratil záznam o reakcii spustenej medzitým. Pri verzii, ktorá
  sa tak ďaleko nikdy nedostane (štart, ktorý zamrzne), sa pozastavenie skončí 30 minút po jej štarte.

### Voľné miesto na aktualizáciu

Každá databáza, ktorú aktualizácia povyšuje, sa najprv skopíruje (na SQLite, pozri *Záloha* vyššie). Pred prepnutím
inštalátor žiada **dvojnásobok** veľkosti každej takej databázy a jej logu zápisov vopred (súbor `-wal` vedľa nej) voľný,
spočítaný za všetky databázy, ktorých kópie idú na ten istý disk; databáza, ktorej formát nový program nemení, miesto
nepotrebuje (nový program povie, na aký formát povyšuje). Dvojnásobok preto, že kópia databázy, do ktorej sa stále
zapisuje, môže počas vytvárania narásť a disk musí mať potom ešte miesto aj pre samotnú databázu.

Pri prvom štarte nový program kontroluje znova, databázu po databáze: dvojnásobok veľkosti, alebo **jednonásobok**, ak
prebiehajúcu aktualizáciu nainštaloval DENIS 4.5.x a jeho inštalátor už drží úplnú kópiu presne tejto databázy
v jej súčasnom formáte. Dôvod: inštalátor 4.5.x tú kópiu urobil pred prepnutím bez kontroly miesta, takže disk
s jedno- až trojnásobkom veľkosti databázy voľného miesta by inak nedal naštartovať nové vydanie a štartovací strážca by
vrátil 4.5.x. Pri pravidle jednonásobku má kópia z tohto štartu stále miesto; ak sa disk počas kopírovania zaplní,
kópia sa odstráni a databáza sa nepovýši (zlyhá bezpečne). (Overené testmi tohto buildu so simulovaným voľným miestom.)

### Vypnutie automatického návratu

Niektorí prevádzkovatelia chcú obnovovať ručne. `denis run --auto-rollback off` (aj `denis agent`; premenná prostredia
`DENIS_AUTO_ROLLBACK=off`) vypne automatický návrat na predchádzajúcu verziu. **Predvolene je zapnutý** (spoliehajú sa naň
bezobslužné inštalácie). Vypnutý: keď sa čerstvo nainštalovaná verzia dvakrát nespustí, nič sa neobnoví a žiadny starý
program sa nespustí; značka aktualizácie zostane presne tak, ako ju zapísala inštalácia, log a konzola ukazujú poznámku
(pri každom štarte) s krokmi na ručný návrat (zastavte DENIS, vráťte `denis.previous` ako program, obnovte zálohu
databázy, ktorú poznámka uvádza) a nová verzia sa naďalej spúšťa. Už začatý návrat sa dokončí tak či tak,
aby žiadna databáza nezostala vrátená napoly. Ak chcete, aby sa DENIS vracal sám, odstráňte nastavenie a reštartujte.
Nastavenie sa číta z príkazového riadka alebo z prostredia, pretože strážca beží pred otvorením databázy.

## Automatické bezpečnostné aktualizácie

**Automatické bezpečnostné aktualizácie sú predvolene zapnuté a môžete ich vypnúť:** *Nastavenia → Systém → Aktualizácie →
Inštalovať bezpečnostné aktualizácie automaticky* (len administrátori, jedno nastavenie pre celú inštaláciu, auditované ako
`update.auto` s hodnotou pred a po).

Bezpečnostné aktualizácie sú vždy bezplatné.

**Čo sa inštaluje samo.** Stabilné vydanie **toho radu verzií, ktorý beží**: na 4.2.1 vydania 4.2.2,
4.2.3 a tak ďalej; na 4.1.6 vydanie 4.1.7. Sú to vydania, ktoré nesú opravy pre daný rad, vrátane bezpečnostných.
**Nikdy samo:** nová vedľajšia alebo hlavná verzia (4.3.0 alebo nová hlavná verzia), predbežná verzia (ani keď sú predbežné
verzie zapnuté; vydanie sa za ňu považuje, keď má v tagu `-` alebo ho GitHub označí ako pre-release), verzia, ktorú ste
preskočili, ani verzia, ktorú bolo treba po nainštalovaní vrátiť (automaticky alebo ručne). Tie sa ponúkajú v pruhu
aktualizácie ako predtým a čakajú na vás.

**Presne tá verzia, ktorú si vybral.** Automatická inštalácia umiestni na miesto vydanie, ktoré si vybrala, a nič iné. Ak
GitHub nedokáže dodať súbory tohto vydania, usedenis.com sa použije len vtedy, keď ponúka presne tú verziu; inak pokus
zlyhá bez akejkoľvek zmeny a neskôr sa skúsi znova. Namiesto nej nikdy nezoberie z náhradného hostiteľa inú verziu.

**Preskočenie opravnej verzie.** *Preskočiť túto verziu* v okne aktualizácie platí pre vydanie, ktoré sa tam ponúka. Keď
pruh aktualizácie ponúka novší rad (4.3.0) a samo by sa nainštalovalo opravné vydanie bežiaceho radu (4.2.4), samotné
toto opravné vydanie preskočiť nemožno: ak ho chcete zadržať, vypnite automatické bezpečnostné aktualizácie alebo zvoľte
denné okno.

**Ako.** Presne kroky ručnej inštalácie, nič sa nevynecháva ani neoslabuje: podpis na `SHA256SUMS` sa musí
overiť kľúčom vydaní zabudovaným v programe, podpísaný zoznam musí byť zoznamom práve inštalovaného vydania
(od 4.6.1 je jeho prvý riadok `# denis-release <version>`; zoznam verzie 4.6.1 alebo novšej bez tohto riadka alebo s
názvom iného vydania sa odmietne, zatiaľ čo zoznam staršieho vydania, podpísaný skôr, než ten riadok existoval, sa stále
prijme), súbor musí zodpovedať podpísanému kontrolnému súčtu, nový program musí ohlásiť svoju verziu, databáza sa zálohuje,
starý program sa ponechá a ak sa nový nespustí, predchádzajúca verzia sa vráti sama. DENIS hľadá vydanie pri pravidelnej
kontrole (každých šesť hodín a hneď, keď nastavenie zapnete); keď je najnovším vydaním na GitHube nová vedľajšia verzia,
prečíta zoznam vydaní na GitHube, aby našiel najnovšie vydanie bežiaceho radu (z usedenis.com je dostupné len najnovšie
stabilné vydanie, takže keď je GitHub nedostupný, opravné vydanie staršieho radu sa nájde pri najbližšej kontrole, ktorá sa
na GitHub dostane).

**Kedy.** Predvolene sa vhodné vydanie nainštaluje **hneď, ako sa nájde**. V časti *Kedy* môžete namiesto toho zvoliť
**Iba v dennom časovom okne** a zadať hodiny (od, do; miestny čas tohto servera, napríklad 2 až 5; okno môže prechádzať
cez polnoc, 22 až 4): vydanie nájdené mimo okna čaká na jeho najbližšie otvorenie. Okno platí len pre automatické
bezpečnostné aktualizácie. (Tlačidlo *Naplánovať* v okne aktualizácie, ktoré existovalo už predtým, nainštaluje jednu
ponúknutú verziu raz v čase, ktorý vyberiete; zostáva tak, ako je, a je to spôsob, ako načasovať novú vedľajšiu verziu.)
Zmena *Kedy* sa audituje ako `update.auto_timing` s hodnotou pred a po. Zmena prepínača a *Kedy* v jednom uložení sa
skontroluje ako celok a uloží spolu, alebo vôbec. V noc, keď začína letný čas, sa okno, ktorého hodinu posun hodín
preskočí (v strednej Európe 2 až 3), otvorí v hodine po skoku; v noc, keď sa končí, je opakovaná hodina jednoducho o
hodinu viac.

### Nikdy uprostred vynucovacej akcie

Aktualizácia pozastavuje vynucovanie dvoma spôsobmi, pomenovanými osobitne (4.6.0):

| | Pozastavenie (a): výmena | Pozastavenie (b): nepotvrdené |
|---|---|---|
| Ako dlho | sekundy: tesne pred nahradením programu až do spustenia nového | minúty: od okamihu, keď inštalátor kontroluje miesto, po prepnutie, a v novej verzii od jej štartu po potvrdenie aktualizácie, **najviac asi jedenásť minút po dokončení štartu** (30 minút od štartu, ak sa štart nikdy nedokončí) |
| Čo čaká | každý zápis na zariadenie: blokovanie, karanténa, zmena portu, jej odstránenie, vypršanie, predĺženie, *Znova zapnúť port*, test zápisu na prepínač | to, čo DENIS spúšťa sám a nie je zrušením: automatické blokovanie pravidlom alebo Autopilotom, automatické predĺženie blokovania, opätovná registrácia na Palo Alto. Od 4.6.1 aj **nové** blokovanie, karanténa alebo vypnutie portu človekom, ale len kým by návrat z aktualizácie vrátil databázu z jej kópie (stav aktualizácie hovorí `rollback_kind: restore`) |
| Čo beží vždy | čítania | **uvoľnenie, vypršanie, *Znova zapnúť port*, predĺženie, kontrola zariadenia** a nová zmena človeka, kým by návrat len vymenil program |
| Bežiace akcie | čaká sa na ne, najviac minútu (nové blokovanie, karanténa alebo port vypnutý ručne medzitým čaká, uvoľnenie nie, 4.10.1); inak sa aktualizácia zastaví bez zmeny. Automatická aktualizácia to skúsi znova po 15 minútach, plánovaná o 10 minút neskôr (spolu tri pokusy); ručne spustenú spustíte znova ručne | nečaká sa na ne: len zastaví nové |
| Čo vidíte | „DENIS inštaluje aktualizáciu a o chvíľu sa reštartuje“ (kód `updating`) | pri automatickej reakcii: „DENIS bol pred niekoľkými minútami aktualizovaný a novú verziu ešte nepotvrdil. Dovtedy sám nespúšťa reakcie. Človek to stále môže uplatniť ručne, pokiaľ by návrat z aktualizácie nevrátil databázu z jej kópie.“ (kód `update_unconfirmed`); pri novej zmene človeka, kým by návrat obnovil kópiu: „... Ak sa aktualizácia teraz vráti, DENIS vráti databázu z kópie urobenej pred aktualizáciou a na túto zmenu zabudne, hoci ju zariadenie ponechá, preto nové blokovania, karantény a vypnutia portov čakajú, kým sa aktualizácia potvrdí (najviac asi jedenásť minút). Uvoľnenia a vypršania bežia ďalej. Nič sa nezmenilo; po potvrdení to skúste znova.“ (kód `update_unconfirmed_restore`) |

Pozastavenie (a) je pozastavenie z predchádzajúcich verzií; uvoľnenie, ktoré sa v tých sekundách odmietne, sa znova spustí
pri ďalšom prechode úlohy vypršania. Pozastavenie (b) existuje preto, aby verzia, ktorá neukázala, že funguje, sama nemenila
vašu sieť: ak sa vráti, nespustila žiadnu automatickú reakciu. Automatická reakcia, ktorú odmietne, sa neradí do frontu;
zaznamená sa ako neuplatnená a koná sa pri ďalšej zhode po potvrdení. Končí sa, keď je aktualizácia potvrdená, keď už
automatický návrat nemôže nastať, alebo v každom prípade asi jedenásť minút po dokončení štartu (30 minút od štartu, ak sa
nikdy nedokončí); v posledných dvoch prípadoch Stav hovorí, že automatické reakcie boli obnovené, hoci aktualizácia nie
je potvrdená. `GET /api/health` ukazuje platné pozastavenie (`ha.update_hold`: `swap` alebo `unconfirmed`) a rovnako aj
stav aktualizácie (`update_hold`). Upozornenia a notifikácie neovplyvňuje ani jedno pozastavenie.

**Prečo čaká aj nové blokovanie človekom (4.6.1).** Keď nová verzia povýšila databázu, návrat z nej vráti databázu z kópie
urobenej tesne pred povýšením. Všetko zaznamenané po kópii z DENIS zmizne, ale blokovanie, karanténa alebo vypnutý port
z tých minút zostane na zariadení: DENIS by o ňom už nevedel, neukazoval by ho ani neukončil. Do 4.6.0 na to odmietavý
text len upozorňoval; od 4.6.1 sa takáto zmena odmietne bez akejkoľvek zmeny (žiadny záznam, žiadna požiadavka na
zariadenie), kým je ten návrat stále možný, a dá sa urobiť znova hneď po potvrdení aktualizácie. Uvoľnenie, vypršanie,
*Znova zapnúť port* a predĺženie sa nikdy nepozastavujú: zrušenie musí byť vždy možné. Kým by návrat len vymenil program
(formát databázy sa nezmenil alebo predchádzajúca verzia dokáže čítať povýšený), návratom sa nič nestratí a zmena človeka
prebehne ako predtým. Dva prípady pokryté nie sú: s `--auto-rollback off` po skončení pozastavenia (b) návrat, ktorý
spustíte ručne a ktorý obnoví kópiu, stále zabudne na to, čo sa medzitým uplatnilo (skontrolujte potom zariadenie);
a inštalácia na PostgreSQL, ktorej schéma sa zmenila, sa obnovuje ručne z dumpu (`rollback_kind: manual`), takže tam platí
to isté. (Overené testmi tohto buildu; na skutočnej aktualizácii neskúšané.)

(4.6.0 pridáva pozastavenie (b) a jeho dve triedy; ktoré vynucovacie volanie je automatické a ktoré od človeka, rozhoduje
brána vynucovania podľa toho, kto ho spustil: pravidlo, Autopilot alebo automatické predĺženie je automatické,
uplatnenie alebo schválenie človekom nie; overené čítaním kódu tohto buildu.)

**Čo sa dozviete** (zvonček a vaše kanály notifikácií podľa ich minimálnej úrovne):

| Čo sa stalo | Oznámenie |
|---|---|
| Nainštalované | *Aktualizácia X bola nainštalovaná* (info), s verziou predtým a „installed automatically“ |
| Zlyhalo skôr, než sa čokoľvek nahradilo (stiahnutie, podpis, test nového programu) | *Automatická aktualizácia na X zlyhala* (vysoká), s dôvodom. Nič sa nezmenilo; skúsi sa znova o deň |
| Nová verzia sa nespustila a predchádzajúca sa vrátila | *Aktualizácia X sa nespustila a bola vrátená späť* (vysoká); od 4.10.1 *Aktualizácia X nefungovala a bola vrátená späť*, keď sa spustila a bola vyhodnotená ako [zhoršená](#ako-sa-aktualizácia-potvrdzuje), aj s dôvodom. Táto verzia sa automaticky už neskúša; po zistení príčiny ju nainštalujte ručne |
| Nová verzia sa nespustila a predchádzajúca sa nemohla vrátiť | Box aktualizácie v konzole a log hovoria prečo (pozri [Keď automatický návrat nie je možný](#keď-automatický-návrat-nie-je-možný)); nová verzia beží ďalej |
| Vydanie označené ako bezpečnostná oprava, ktoré sa neinštaluje samo (automatické aktualizácie sú vypnuté alebo začína nový rad) | *Bezpečnostná aktualizácia X je k dispozícii* (vysoká). Aj pri bezpečnostnom vydaní bežiaceho radu, kým pruh aktualizácie ponúka novší rad |

**Nová a existujúca inštalácia.** Databáza vytvorená verziou DENIS 4.2 alebo novšou začína s automatickými bezpečnostnými
aktualizáciami **zapnutými**. Inštalácia, ktorá existovala predtým, si ponechá svoje správanie: zostávajú **vypnuté**,
kým sa administrátor nerozhodne, a DENIS sa opýta raz (oznámenie vo zvončeku, banner a otázka s tlačidlami *Zapnúť* a
*Nechať vypnuté* v *Nastavenia → Systém → Aktualizácie*). Bez tejto voľby sa nič nezapne. Predvolená hodnota sa
rozhodne pri prvom štarte, ktorý kontroluje aktualizácie: program spustený s `--no-update-check` nič nerozhoduje ani
neukladá (pokiaľ nie je zadané `--auto-security-updates`), ukazuje automatické bezpečnostné aktualizácie ako vypnuté
a nehovorí svojim agentom, aby sa kvôli nim aktualizovali. Ak sa uloženú voľbu pri štarte nedá prečítať (chyba
databázy), nič sa nerozhodne ani neuloží a nič sa nenainštaluje, kým sa nedá prečítať; uložená hodnota, ktorej sa
nedá rozumieť, sa považuje za vypnutú, kým sa administrátor nerozhodne znova.

**Kým sú vypnuté,** stránka Stav ukazuje upozornenie „Bezpečnostné aktualizácie sa neuplatňujú automaticky“ s
odkazom na nastavenie; *Skryť na 30 dní* ho na 30 dní skryje. Hovorí to aj vtedy, keď sú zapnuté, ale táto
inštalácia nedokáže nahradiť vlastný program (pozri požiadavky nižšie). `--no-update-check` stále znamená, že sa nič
nekontaktuje, a teda sa ani nič neinštaluje; pri takom builde sa upozornenie nezobrazuje.

**Bezpečnostné vydania.** Správca projektu označí vydanie, ktoré opravuje bezpečnostný problém (procesom vydávania
správcu): vydanie potom nesie súbor `SECURITY-RELEASE` a konzola ho ukazuje ako bezpečnostnú aktualizáciu. Na
usedenis.com je značka súčasťou podpísaného zoznamu toho, čo hostiteľ drží; na GitHube je to prítomnosť tohto súboru
medzi súbormi vydania, ktorá sa proti podpisu nekontroluje. V oboch prípadoch je značka len nálepkou: oznámenie robí
hlasnejším a nikdy nerozhoduje o tom, čo sa nainštaluje; či sa vydanie nainštaluje samo, závisí len od jeho radu verzií
a každá inštalácia sa overuje kľúčom vydaní ako vždy.

**Vzdialení agenti** sa riadia voľbou mastera cez vlastné režimy aktualizácie (pozri
[Aktualizácia vzdialených agentov](#aktualizácia-vzdialených-agentov)): kým pre nich nebol uložený žiadny režim, nasledujú master
v rámci jeho radu verzií, kým sú automatické bezpečnostné aktualizácie zapnuté, a čakajú na vás, kým sú vypnuté.

**Pre skriptované inštalácie:** `denis run --auto-security-updates on|off` (alebo `DENIS_AUTO_SECURITY_UPDATES`) nastaví
voľbu pri štarte, kým sa žiadny administrátor nerozhodol v konzole: existujúca inštalácia s ním spustená sa nepýta
a neskorší štart s inou hodnotou ju zmení. **Keď administrátor voľbu uloží v konzole, platí uložená voľba**, ako pri
ostatných nastaveniach uchovávaných v databáze (`--update-channel` funguje rovnako). Bez prepínača začína nová inštalácia
so zapnutými a existujúca sa opýta.

**Dvojica uzlov (PostgreSQL).** Sám inštaluje iba vedúci uzol. Záložný, kým čaká, aktualizátor nespúšťa: zostáva na
starej verzii, kým ho neaktualizujete ručne (`denis update` na tom počítači) alebo kým sa nestane vedúcim, keď
prevezme verziu, ktorú druhý uzol prevádzkoval šesť hodín. Záložný aktualizujte skoro po vedúcom: verzia, ktorá
zmenila databázu, môže staršiemu záložnému zabrániť v prevzatí. Počas šiestich hodín sa na dvojici začne najviac jedna
automatická inštalácia, nech ide o akúkoľvek verziu, a štart sa zaznamená operáciou compare-and-set v zdieľanej
databáze, takže oba uzly ju nikdy nemôžu začať naraz. Toto poradie pokrývajú testy; na skutočnej dvojici sa neskúšalo.

**Zákazníci MSP.** Nastavenie patrí inštalácii, ako ostatné nastavenia aktualizácií (konzola zákazníka ho nemôže zmeniť).
Agenti zákazníka sa ním riadia rovnako ako vlastní agenti inštalácie, kým administrátor zákazníka neuloží vo svojej
konzole vlastný režim; jeho uložený režim vždy platí a konzola ukazuje, ktorý režim sa dedí, kým nie je uložený žiadny.

## Povýšenie na 4.11

* **Najprv si urobte zálohu.** Databáza dostane dve nové tabuľky (schéma 92). Na SQLite ju 4.6.0 a novšie stále
  otvoria ([Návrat bez obnovy](#návrat-bez-obnovy-od-460)); na PostgreSQL ju staršia verzia odmietne, kým sa neurobia
  kroky v [Prevádzke](operations.md#návrat-z-v92).
* **MSP: najprv vlastná konzola, potom zákazníci a agenti.** Zákazník na 4.11.0 páruje iba s pozvánkou (`dml3.`) a iba
  cez `https://`. `denis msp customer add` teraz vytvára pozvánku: skript, ktorý číta jeho výstup, nájde iný kód.
  Existujúce prepojenia fungujú ďalej ([Správa cez MSP](msp-management.md)).
* **MSP s Plným prístupom môže čítať uložené [konfiguračné súbory](config-files.md)** aj s heslami v nich.
* **Agenti:** aktualizujte aj ich, aby ich lokality dostali rozpoznávanie DNS a ostatných protokolov podľa obsahu a
  sledovanie tichých cieľov.
* **Skóre EPSS už neprichádza s DENIS.** Do prvého denného stiahnutia žiadne nie je
  ([podrobnosti](detection-rules.md#verzie-softvéru-koniec-podpory-a-známe-zneužitia)).
* **Vypnuté, kým to nezapnete:** pravidlo `bittorrent_use`, [tiché ciele](quiet-targets.md) (experimentálne) a
  [šifrované zálohy](operations.md#zálohovanie-a-obnova).

## Povýšenie na 4.4

Pred aktualizáciou zálohujte databázu DENIS a súbor `secrets.key`; aktualizácia robí aj vlastnú zálohu, ale urobte si
svoju. Pri prvom štarte 4.4 v jednom kroku zmení formát uložených hesiel a kľúčov a 4.3 ho nevie čítať, preto je bezpečný
obvyklý spôsob návratu (obnovenie zálohy, ktorú aktualizácia urobila). Príkazy pre ostatné spôsoby návratu a poradie
krokov pre dvojicu na PostgreSQL sú v [Vysokej dostupnosti](high-availability.md#povýšenie-dvojice-na-44) a
[Prevádzke](operations.md); `denis secrets migrate --dry-run` ukáže, čo by sa skonvertovalo, bez toho, aby to urobil. Toto
si prečítajte, skôr než aktualizujete produkčnú inštaláciu:

* **Uložené tajomstvá menia formát (jednosmerne).** Každý zákazník dostane vlastný dátový kľúč pod hlavným kľúčom; pozri
  [Správa kľúčov](key-management.md). Rotácia dátového alebo hlavného kľúča a uchovanie kópie hlavného kľúča s heslom
  fungujú za behu DENIS.
* **Schéma databázy prechádza na verziu 60.** Starší program odmietne databázu, pre ktorú nebol postavený.
* **Nové detekcie prichádzajú vypnuté.** Po povýšení nové pravidlá čakajú na stránke Pravidlá na vaše rozhodnutie; nič
  nové nevyvoláva upozornenia, kým to nezapnete ([pravidlá detekcie](detection-rules.md)). Počty a sekvencie vo vašich
  vlastných pravidlách sú experimentálne a predvolene vypnuté.
* **Licencovanie počíta zariadenia videné za posledných 30 dní** v úrovniach DENIS 500, DENIS 5000 a DENIS 20000
  ([Licencovanie](licensing.md)).
* **Správa MSP už nie je označená ako Experimentálny.** Pravidlá, ktoré vám pošle MSP, sú *nepovolené*, kým nezmeníte
  nastavenie (ďalšie možnosti sú *opýtať sa* a *nové pravidlá prevziať hneď*; prídu vypnuté) ([Správa
  MSP](msp-management.md)).
* **Dodávané zoznamy sa dokážu aktualizovať samy; predvolene je to vypnuté.** Zoznamy abuse.ch používajú aktuálne
  rozhrania ThreatFox a URLhaus s vaším Auth-Key.
* **Upozornenia a oznámenia idú cez trvalý front.** Príjemca, ktorý nebeží, reštart ani prepnutie už správu nestratí;
  môže prísť dvakrát, nikdy nulakrát ([Vysoká dostupnosť](high-availability.md#doručenie-je-aspoň-raz-nie-presne-raz)).
* **Adresné priestory deklarujete vy.** Nič sa nezmení, kým ich nedeklarujete v *Nastavenia → Zachytávanie*
  ([pojmy](concepts.md#čo-je-zariadenie-lokalita-vlan-mac)).

## Známe obmedzenia vo 4.4.0

Čo 4.4.0 nerobí alebo nepreukázala, aby vás tu nič neprekvapilo:

* **PostgreSQL a vysoká dostupnosť sú experimentálne.** Dvojica, zápisový plot a tenanti na PostgreSQL boli otestovaní s
  PostgreSQL 16 v kontajneroch, s dvoma procesmi na jednom počítači a v lokálnom laboratóriu porúch. Na spravovanej
  službe PostgreSQL ani mnoho hodín neboli spustené a s 10, 50 ani 100 tenantmi sa nič nemeralo. Dva laboratórne
  scenáre (poloootvorené spojenie s databázou) sú opravené, ale v laboratóriu ešte nepotvrdené
  ([podrobnosti](high-availability.md#kde-veci-stoja)).
* **Nové konektory sú experimentálne:** TP-Link Omada, MikroTik Wi-Fi a Cisco Catalyst 9800 neboli vo 4.4.0 vyskúšané na
  skutočných zariadeniach. Od 4.4.2 je TP-Link Omada overený na skutočnom controlleri a štítok nenesie. Azure zostáva
  experimentálny. Blokovanie UniFi Wi-Fi, firewally Cisco FDM a FMC (virtuálne) a AWS boli otestované v laboratóriu a
  štítok nenesú ([overenie](nac/validation.md)). Hyper-V a NSX sú len na čítanie.
* **Tri nové detekcie sú experimentálne** (otrávenie názvov a priemyselné siete), rovnako ako počty a sekvencie vo vašich
  vlastných pravidlách.
* **Rozdelenie jednej hardvérovej adresy** potvrdzuje administrátor; upozornenia, základné línie a toky pre každé
  rozdelené zariadenie zatiaľ hotové nie sú.
* **Dimenzovanie:** nameraná tabuľka dimenzovania zatiaľ neexistuje; akékoľvek číslo je odhad.
* **Stránka Štart** nebola meraná externými testermi, preto sa netvrdí nič o tom, ako dlho trvá.

## Povýšenie na 4.3

DENIS najprv urobí obvyklú zálohu a pri štarte databázu migruje dopredu; databázu, ktorú 4.3 povýšila, staršia verzia
nemusí otvoriť, preto na návrat obnovte zálohu, ktorú aktualizácia urobila. Toto si prečítajte, skôr než aktualizujete
produkčnú inštaláciu:

* **Administrátori obmedzení na niektoré lokality sa stanú administrátormi lokalít.** Pred 4.3 prístup administrátora k
  lokalitám nič nemenil. Od prvého štartu 4.3 je administrátor s prístupom *len na čítanie* alebo *bez prístupu* na
  niektorú lokalitu **administrátorom lokality**: spravuje len lokality, ktoré smie meniť, a už nevidí *Používatelia*,
  *Auditný záznam* ani nastavenia celej inštalácie. Deje sa to automaticky. Stránka *Používatelia* také účty označuje
  *len vlastné lokality* a Stav ich 30 dní menuje. Aspoň jeden administrátor celej inštalácie vždy zostáva: keby sa
  administrátormi lokalít stali všetci povolení administrátori, celú inštaláciu si ponechá najstarší (jeho obmedzenia sa
  odstránia a auditný záznam to uvedie). Ak vám nezostane žiadny (obnovená záloha, úprava databázy), Stav varuje a na
  serveri `denis user sites-clear <name>` odstráni obmedzenia lokalít jedného účtu
  ([podrobnosti](tour.md#používatelia-správcovia), [príkaz](deployment.md#používatelia-a-roly)). Po aktualizácii skontrolujte
  stránku *Používatelia*.
* **Čítanie klientov controllera je zapnuté len pre nové konektory.** Nový konektor UniFi alebo Meraki číta klientov,
  ktorých jeho controller vidí (len na čítanie), a ukazuje ich na mape. Konektor UniFi vytvorený pred 4.3 nečíta nič,
  kým administrátor nezaškrtne *Čítať klientov, ktorých vidí tento controller* v nastaveniach konektora
  ([UniFi](nac/unifi.md#viditeľnosť-klientov-len-čítanie-43), [Meraki](nac/meraki.md#viditeľnosť-klientov-len-čítanie-43-experimentálne)).
* **Zoznam známych škodlivých domén potrebuje bezplatný kľúč abuse.ch.** ThreatFox teraz uvádza aj malvérové domény a
  abuse.ch na tieto stiahnutia žiada Auth-Key. Vytvorte si ho vo svojom účte abuse.ch a vložte v *Nastavenia → Dáta →
  Zdroje zoznamov hrozieb*; ukladá sa zašifrovaný a už sa neukáže. Bez kľúča sa ThreatFox nesťahuje (zoznamy, ktoré už
  máte, zostávajú) a box to hovorí. Ostatné zoznamy kľúč nepotrebujú.
* **Kontakt s výstupným relé Tor je teraz vlastné upozornenie**, `anonymizer_contact` (stredné), už nie
  `threat_list_match`. Výnimka, ktorú ste urobili pre staré upozornenie, nové nepokrýva.
* **API tokeny si ponechávajú, čo mali.** Token vytvorený pred 4.3 si ponechá každú oblasť, ktorú dovoľuje jeho rola.
  Ak chcete, zúžte ho v *Používatelia → API tokeny*; nové tokeny sú obmedzené na oblasti, ktoré zaškrtnete, a po 90
  dňoch vypršia, ak nezvolíte inak ([API](api.md#api-tokeny-pre-skripty-a-integrácie)).
* **Menu Sieť sa zmenilo.** *Topológia*, *Prepínače* a konektory sú teraz *Sieť → Mapa*, *Sieťové prvky*, *Reakcia*
  a *Nastavenie*; staré adresy stále otvárajú správnu stránku. *Nastavenia → Sieť* je *Nastavenia → Zachytávanie* a
  *Nastavenia → Vynucovanie* je *Nastavenia → Politika reakcie*.
* **Import CSV kontroluje prístup k lokalitám.** Každý riadok importu sa kontroluje proti lokalitám, ktoré importujúci
  účet smie meniť.
* **Nové detekcie sa najprv učia.** Niekoľko zo 40 nových detekcií sa pred upozorňovaním deň učí, čo je normálne, a
  niektoré potrebujú okrem pravidla ešte niečo (analýzu prevádzky, pasívne DNS, zrkadlový port, rozvrh): pozri
  [pravidlá pridané vo 4.3](detection-rules.md#pravidlá-pridané-vo-43-v-skratke).

## Známe obmedzenia vo 4.3.0

Čo 4.3.0 nerobila alebo čo nemala preukázané. Neskoršie verzie viaceré z toho zmenili (konektor Cisco Catalyst 9800 a
deklarované adresné priestory prišli napríklad so 4.4); čo platí teraz, hovorí stránka každej funkcie.

* **Nie je vo 4.3.0:** Cisco Catalyst 9800 a iné bezdrôtové controllery (číta sa len UniFi a Meraki); adresné priestory
  a VRF (tá istá adresa v dvoch smerovacích doménach: *Oddelené siete* pokrývajú len záznamové rozhrania a hardvérová
  adresa videná v dvoch sieťach sa označí, nerozdelí); karta vrstvy 2 v paneli zariadenia.
* **Meraki je len na čítanie a otestovaný len proti simulátoru.** Čítanie jeho klientov je označené ako *Experimentálny*.
  Pri UniFi boli na skutočnom controlleri skontrolované hardvérová adresa klienta a príznak káblového či bezdrôtového
  pripojenia; polia prístupového bodu, SSID, VLAN, signálu, prepínača a portu nie.
* **Generické riadenie cez SNMP je experimentálne.** Ľubovoľný spravovaný prepínač sa dá čítať štandardným SNMP; vypnutie
  portu a jeho presun do karanténnej VLAN na prepínači, ktorý nie je Cisco Catalyst, sú predvolene vypnuté, najprv
  vyžadujú test zápisu a vyskúšali sa len proti simulovaným prepínačom. Žiadny model prepínača nie je overený.
* **Overenie vynucovania je bez zmeny:** čo sa vyskúšalo na skutočných zariadeniach, je na
  [stránke overenia](nac/validation.md); každý iný konektor je experimentálny.
* **PostgreSQL:** kód PostgreSQL vo 4.3 (nové tabuľky a nastavenia na zdieľanej databáze) sa skompiluje a prešiel
  revíziou, zatiaľ nebežal proti produkčnej databáze. Skôr než ho nasadíte do produkcie, vyskúšajte 4.3.0 na
  testovacej dvojici ([Vysoká dostupnosť](high-availability.md)).
* **Čo DENIS nevidí** v tejto verzii neprijíma počítadlá zachytávania zo vzdialených lokalít; píše pri nich
  *zatiaľ nemerané* ([podrobnosti](visibility.md#vzdialené-lokality)).
* **Administrátori lokalít** v konzole nepridávajú ani neupravujú zariadenia a nemôžu meniť nastavenia celej inštalácie.
* **Detekcie:** zoznam portov nástrojov vzdialeného prístupu nebol porovnaný s dokumentáciou výrobcov; priemyselné
  pravidlo mimo pracovného času nerobí nič, kým sa nenastaví rozvrh; nahrávania S7comm-plus (TIA Portal) sa nevidia.

## Požiadavky a obmedzenia

* Program musí byť v priečinku, do ktorého smie zapisovať používateľ DENIS. `install.sh` to nastaví za vás: program sídli
  v `/usr/local/lib/denis/denis` (vlastní ho používateľ `denis`, s pomocným symbolickým odkazom v `/usr/local/bin/denis`)
  a `ReadWritePaths` v systemd unite dovoľuje zápisy tam a nikde inde. Vďaka tomu je vyššie opísaná aktualizácia jedným
  kliknutím možná pri `ProtectSystem=strict`. Inštalácia spred tohto usporiadania (program priamo v
  `/usr/local/bin/denis`, vlastnený rootom) sa ešte nevie aktualizovať sama: konzola to povie a odkáže na vydanie na
  ručnú aktualizáciu — spustite **raz** `sudo bash install.sh`, aby sa presunula do nového usporiadania (pozri
  [Nasadenie](deployment.md#inštalácia-na-server-s-linuxom-trvalá-služba)); každá ďalšia aktualizácia je na jedno
  kliknutie.
* Inštalácia PostgreSQL (build `denis-pg-*` vydania pre vysokú dostupnosť, od 4.2.1) sa aktualizuje na súbor `denis-pg-*` nového vydania, overený tým istým podpísaným zoznamom, a nikdy na štandardný build: príchuť nesie názov súboru. `denis --version` pri nej ukazuje `(postgresql)`. Štandardná inštalácia nikdy nevyberie súbor PostgreSQL. Program PostgreSQL, ktorý ste si sami postavili zo zdrojov 4.2.1 na inej platforme než statický Linux, nemá súbor vydania a aktualizácie sa mu neponúkajú (konzola to povie a odkáže na `install.sh --postgres`). **Inštalácia PostgreSQL postavená ručne z verzie 4.2.0 alebo staršej nesmie použiť tlačidlo Aktualizovať v konzole:** ten starší program príchuť nepozná, zobral by štandardný build nového vydania a potom by odmietal `--database-url`, kým by ho štartovací strážca nevrátil. Raz prejdite na nové usporiadanie cez `sudo bash install.sh --postgres`; každá neskoršia aktualizácia môže byť na jedno kliknutie. Build PostgreSQL pred aktualizáciou zálohuje databázu pomocou `pg_dump`: bez tohto programu (klient PostgreSQL verzie vášho servera) to konzola povie a aktualizáciu neponúkne.
* Build bez kľúča vydaní (build, ktorý ste si skompilovali skôr, než ste nejaký nastavili) nové verzie *vidí*, ale
  nemôže ich nainštalovať.
* Agenti na vzdialených lokalitách sú samostatné programy. Aktualizujú sa z mastera v režime, ktorý zvolíte (kým si
  nezvolíte, riadia sa automatickými bezpečnostnými aktualizáciami mastera), alebo ručne
  ([Aktualizácia vzdialených agentov](#aktualizácia-vzdialených-agentov)). Master ukazuje verziu každého agenta v časti **Lokality**.
* Aktualizácie prichádzajú z `https://github.com/<owner>/<repo>/releases`. Len ak GitHub nie je dostupný, DENIS skúsi
  `https://usedenis.com` ([nižšie](#ak-github-nie-je-dostupný)); nikde inde.

## Predbežné verzie (pre testerov)

DENIS sa zverejňuje v dvoch druhoch vydaní. **Stabilné** vydanie dostane každý. Skôr než sa verzia stane stabilnou,
zverejní sa ako **predbežná verzia** (*release candidate*, s tagom napríklad `v4.1.0-rc.1`, alebo *beta*): ten istý
kód, ktorý sa stane stabilným, ak sa bude správať dobre, pre ľudí, ktorí ho chcú vyskúšať skôr. **Vaša inštalácia
predvolene ponúka len stabilné vydania** a nič z nasledujúceho to nemení.

Testeri sa môžu prihlásiť: **Nastavenia → Systém → Aktualizácie → Zahrnúť predbežné verzie (beta/kandidáti na vydanie)**
(len administrátori, predvolene vypnuté, jedno nastavenie pre celú inštaláciu; konzola zaznamená, kto a kedy ho zmenil,
v auditnom zázname ako `update.channel`). Uplatní sa pri ďalšej kontrole (alebo stlačte **Skontrolovať aktualizácie
teraz**). Kým je zapnuté alebo kým je nainštalovaná predbežná verzia, box ukazuje **Beta kanál** a predbežná verzia je v
okne aktualizácie vedľa čísla verzie označená ako **predbežná verzia**, s poznámkami k vydaniu z GitHubu a varovaním.

**Kto by ho mal zapnúť:** ľudia, ktorí DENIS testujú a sú pripravení hlásiť, čo zistia (pozri
[príručku pre komunitné testovanie](community-testing.md)); nie produkčná sieť, na ktorej si nemôžete dovoliť problém.

**Varovanie v plnom znení:**

* predbežná verzia slúži na testovanie a môže obsahovať chyby;
* databáza povýšená predbežnou verziou sa od 4.6.0 otvorí aj starším programom, **pokiaľ predbežná verzia nezvýšila
  hranicu kompatibility** (poznámky k vydaniu hovoria kedy; [Návrat bez obnovy](#návrat-bez-obnovy-od-460));
  programom pred 4.6.0 sa neotvorí;
* cestou späť je automatická záloha, ktorú DENIS robí pred každou aktualizáciou (nižšie);
* problémy, prosím, nahláste na GitHube.

**Všetko ostatné je rovnaké ako pri stabilnej aktualizácii:** podpisuje ju ten istý kľúč vydaní, bežia tie isté
kontroly (podpis, kontrolný súčet, nový program sa opýta na verziu, overená záloha databázy, automatický návrat, ak sa
nespustí) a odloženie, preskočenie aj plánovanie fungujú pre každú verziu. Keď pred plánovaným časom vyjde novšia
verzia, plán sa zruší a oznámenie to povie; pokus, ktorý zlyhal, lebo bežala sieťová akcia alebo neodpovedalo
sťahovanie, sa o desať minút zopakuje, spolu tri pokusy (4.10.1).

**Ako sa vyberá najnovšia verzia.** S vypnutým nastavením sa DENIS GitHubu pýta na *najnovšie* (latest) vydanie ako
predtým a predbežná verzia sa nikdy neponúkne. So zapnutým prečíta zoznam vydaní, ignoruje koncepty a ponúkne najnovšiu
podľa poradia verzií: `4.1.0` je novšia než `4.1.0-rc.2`, tá je novšia než `4.1.0-rc.1` (a `rc.10` je novšia než
`rc.2`). Verzia sa počíta, až keď je zverejnený jej podpísaný zoznam kontrolných súčtov. Staršia verzia sa nikdy
neponúkne.

**Keď príde finálna stabilná verzia.** Ak bežíte na `4.1.0-rc.2` a vyjde `4.1.0`, ponúkne sa `4.1.0` ako bežná
aktualizácia, **bez ohľadu na to, či je nastavenie zapnuté**: stabilné vydanie je vždy novšie než jeho kandidáti.
Nainštalujte ho a ste späť na stabilnom kanáli. Potom, s vypnutým nastavením, sa ďalšie predbežné verzie neponúkajú.

**Návrat na stabilnú verziu bez novšieho stabilného vydania.** Vypnite nastavenie (ponuka predbežnej verzie sa ihneď zruší a inštalácia naplánovaná pre ňu sa zruší). Už nainštalovaný program zostane, kým ho nenahradíte: zastavte DENIS,
obnovte automatickú zálohu z priečinka `backups` (`denis-before-<version>-<time>.db`, urobenú tesne pred inštaláciou
predbežnej verzie; pozri [Prevádzka](operations.md#zálohovanie-a-obnova)), vráťte predchádzajúci program (aktualizácia ho
ponechala ako `denis.previous`, alebo preinštalujte stabilné vydanie cez `install.sh`) a spustite DENIS. Údaje zozbierané
počas behu predbežnej verzie v tej zálohe nie sú.

**Príkazový riadok:** `denis run --update-channel prerelease` (alebo `DENIS_UPDATE_CHANNEL=prerelease`; predvolene
`stable`) zapne nastavenie pri štarte pre novú inštaláciu. Keď administrátor nastavenie uloží v konzole, **platí uložená
voľba**, ako pri ostatných nastaveniach uchovávaných v databáze.

**Agenti.** Kanál sa na agentov sám nevzťahuje: agent sa privedie na verziu svojho mastera, nikdy za ňu, takže master na
predbežnej verzii privedie svojich agentov na ňu len vtedy, keď o to požiadate (alebo keď je zapnutý automatický režim).
Pozri [Aktualizácia vzdialených agentov](#aktualizácia-vzdialených-agentov).

## Ak GitHub nie je dostupný

Niektoré siete GitHub blokujú a spoločnú adresu môže obmedziť z dôvodu počtu požiadaviek. Ak bežná kontrola verzie alebo
stiahnutie zlyhá, DENIS skúsi druhého hostiteľa, `https://usedenis.com`. Používa sa **len keď zlyhá GitHub**, pri
kontrole verzie aj pri sťahovaní, a nikdy, kým GitHub odpovedá.

Na druhého hostiteľa sa vzťahujú presne tie isté pravidlá ako na GitHub:

* **Rozhoduje kľúč vydaní.** Hostiteľ zverejňuje zoznam toho, čo drží (`latest.json`), podpísaný tým istým kľúčom vydaní,
  a ten istý podpísaný `SHA256SUMS` pre každú verziu. DENIS oboje overí kľúčom zabudovaným v programe. Súbor, ktorý sa
  neoverí alebo ktorého kontrolný súčet nie je ten podpísaný, sa odmietne; kompromitovaný hostiteľ vám nedokáže podsunúť
  kód o nič viac než kompromitovaný účet na GitHube.
* **Len novšie verzie**, **len HTTPS**, limit veľkosti na všetko a **žiadne presmerovania**: odpoveď, ktorá presmeruje na
  iného hostiteľa, sa odmietne, nesleduje sa.
* **Rešpektujú sa odchádzajúce pravidlá zákazníka.** Na inštalácii MSP sa spojenie nadväzuje podľa vlastnej odchádzajúcej
  politiky tenanta (`egress.allow`, pozri [Multi-tenancy](multi-tenancy.md)), ako každé iné spojenie, ktoré DENIS
  nadväzuje v mene zákazníka.

Ak je najnovšia verzia na hostiteľovi staršia než tá, ktorú ponúkol GitHub, DENIS ju neinštaluje: konzola ukazuje
„usedenis.com zaostáva za GitHubom“, takže sa zastaraný mirror všimne namiesto tichého nečinnosti. (Na verziu sa
hostiteľa pýta až po zlyhaní GitHubu, takže sa to ukáže, keď GitHub raz odpovedal a potom zlyhal, napríklad pri
sťahovaní.)

**Nastavenie:** *Nastavenia → Systém → Aktualizácie → Ak GitHub nie je dostupný, skúsiť usedenis.com*, len
administrátori, **predvolene zapnuté**, jedno nastavenie pre celú inštaláciu (auditované ako `update.mirror`). Povýšenie
na 4.1 o ňom jednorazovo zobrazí oznámenie; prečítaním oznámenia alebo voľbou zmizne. `--update-mirror ""` (alebo
`DENIS_UPDATE_MIRROR=`) náhradného hostiteľa úplne odstráni; `--no-update-check` stále znamená, že sa nič nekontaktuje.

Keď odpovedal náhradný hostiteľ, konzola to povie („GitHub nebol dostupný, preto odpovedal usedenis.com.“) a okno
aktualizácie ukazuje, odkiaľ verzia prišla.

## Aktualizácia vzdialených agentov

Agent je samostatný program v inej sieti s vlastnou kópiou kľúča vydaní. **Nikdy sa nemení sám, pokiaľ to nedovolí
administrátor mastera**, a každé vydanie si overí sám, nech master povie čokoľvek. Odpoveď mastera na hlásenie agenta je
jediné miesto, odkiaľ sa číta príkaz: to isté spojenie, ktoré agent už používa, na adresu mastera, s ktorou bol spustený,
s CA a tokenom, ktoré už má. Na agentovi sa nič neotvára.

**Nastavenia → Systém → Aktualizácie vzdialených agentov** (administrátori; na inštalácii MSP jedna voľba na zákazníka):

| Režim | Čo sa stane |
|---|---|
| **Iba manuálne** | V časti **Lokality** agent starší než master ukazuje **zastaraný**, výsledok poslednej aktualizácie a pre administrátora tlačidlo **Aktualizácia** (a **Aktualizovať všetkých zastaraných** nad tabuľkou). Master si požiadavku zapamätá a na ďalšie hlásenie agenta (do asi minúty) odpovie „update to version X“. |
| **Automaticky** | Master dáva ten istý príkaz každému agentovi staršiemu než master, bez kliknutia. Zastavíte to prepnutím späť na *Iba manuálne*. Neúspešný pokus sa deň nechá, kým sa skúsi znova. |
| **Iba bezpečnostné aktualizácie** (4.2) | Ten istý príkaz, ale len agentovi v rovnakom rade verzií ako master (agent na 4.2.1, keď master beží na 4.2.3; nie na 4.1.x) a len kým master beží stabilné vydanie. Neúspešný pokus čaká deň, ako vyššie. |

**Kým režim neuložíte,** vlastní agenti inštalácie sa riadia [automatickými bezpečnostnými
aktualizáciami](#automatické-bezpečnostné-aktualizácie) mastera: *Iba bezpečnostné aktualizácie*, kým sú zapnuté, *Iba manuálne*,
kým sú vypnuté (inštalácia, ktorá existovala pred 4.2 a nezapla ich, sa teda správa presne ako predtým). Po uložení režim
zostáva uložený a konzola hovorí, ktorý režim sa dedí, kým nie je uložený žiadny. Platí to aj pre konzolu zákazníka na
inštalácii MSP: jeho agenti sa riadia voľbou inštalácie, kým administrátor zákazníka neuloží vlastný režim, ktorý potom
vždy platí. Príkaz, ktorý agent dostane, je v každom režime rovnaký, takže mu rozumejú aj agenti 4.1.

Agenti sa vždy privedú na **verziu mastera**, nikdy za ňu: aktualizujte najprv master a potom jeho agentov. Od 4.10.1
to platí aj vtedy, keď je GitHub nedostupný a agent použije usedenis.com: ak ten hostiteľ neponúka presne tú verziu,
nič sa nenainštaluje a pokus sa ukáže ako neúspešný. Plánovaná inštalácia sa svojej verzie drží rovnako.

**Odkiaľ agent novú verziu berie** (tá istá stránka):

| Zdroj | Čo sa stane |
|---|---|
| **Z internetu** (predvolene) | Agent si podpísané vydanie stiahne sám: z GitHubu a, ak je náhradné nastavenie vyššie zapnuté, z usedenis.com, keď GitHub nie je dostupný. |
| **Z tohto masteru** | Pre lokality bez prístupu na internet. Master si vydanie stiahne sám, overí ho presne ako pri vlastnej aktualizácii, uloží ho a odovzdá ho len agentom, ktorých ste požiadali aktualizovať, autentifikovaným vlastným tokenom, cez to isté spojenie. Nič sa nepodáva agentovi, ktorý nebol požiadaný, agentovi iného zákazníka ani pre inú platformu, než akú agent ohlásil. Agent pred inštaláciou podpis overí znova. Každý agent si za hodinu môže stiahnuť niekoľko buildov a master uchováva len vlastnú verziu pre každého zákazníka (najviac 1,5 GB). |

**Čo agent robí**, tým istým kódom ako aktualizácia mastera: stiahne súbory, skontroluje podpis na `SHA256SUMS` proti
kľúču vydaní zabudovanému v agentovi, skontroluje SHA-256 programu proti tomuto zoznamu, opýta sa nového programu na
verziu, ponechá si kópiu starého programu a vlastnej databázy, prepne, reštartuje sa na mieste a ak sa nový nespustí,
sám vráti starú verziu. **Odmietne**:

* akúkoľvek verziu, ktorá nie je striktne novšia než jeho vlastná (príkaz nikdy nemôže zostarnúť verziu);
* čokoľvek, čoho podpis alebo kontrolný súčet sa neoverí alebo čo je postavené pre inú platformu;
* všetko, ak bol spustený s `--no-self-update` (vlastný prepínač lokality, aj `DENIS_AGENT_NO_SELF_UPDATE=1`).

Ak aktualizácia zlyhá, agent beží ďalej na starej verzii a chybu ohlási; master ju ukazuje v časti **Lokality** a tú istú
verziu znova netlačí. Ak sa agent zastavil alebo reštartoval, kým novú verziu ešte sťahoval alebo kontroloval (pred
nahradením programu), po štarte to povie („did not finish ... nothing was changed“) a o aktualizáciu možno požiadať
znova (od 4.6.1; predtým sa to čítalo ako „nainštalované, ale stále beží stará verzia“).

**Potrebná ručná aktualizácia.** Kde agent nedokáže nahradiť vlastný program, povie to namiesto toho, aby to skúšal, a
konzola ukazuje **Potrebná ručná aktualizácia** s dôvodom:

* do priečinka programu nemôže používateľ agenta zapisovať, napríklad systemd unit s `ProtectSystem=strict` bez záznamu
  `ReadWritePaths=` pre ten priečinok (usporiadanie, ktoré `install.sh` nastavuje pre master, to dovoľuje; agent
  nainštalovaný iným spôsobom nemusí);
* program nesie súborové capabilities (`setcap`), o ktoré by aktualizovaný súbor prišiel (použite namiesto nich
  `AmbientCapabilities` v systemd);
* pre platformu nie je zverejnené podpísané vydanie (napríklad Windows) alebo build nemá kľúč vydaní.

Požiadavka zadaná skôr, než to agent povedal, sa zruší jeho ďalším hlásením, nech je zdroj buildu akýkoľvek, takže
agent nezostane navždy ukázaný ako **vyžiadaný** (od 4.6.1; požiadavka na stiahnutie z internetu predtým zostávala,
kým niekto nestlačil Zrušiť).

Agent starší než 4.1 tento stav nehlási a nedokáže prijať príkaz: master ukazuje „older than 4.1“ a aktualizujete ho raz
ručne; každá neskoršia aktualizácia sa dá urobiť z konzoly.

## Súkromie a vypnutie

Kontrola posiela každých šesť hodín jednu anonymnú požiadavku HTTPS na `api.github.com` (zoznam vydaní namiesto
najnovšieho vydania, keď sú predbežné verzie zapnuté); GitHub vidí vašu adresu, nič o vašej sieti ani údajoch. **Len ak
GitHub nie je dostupný**, ide tá istá kontrola alebo sťahovanie na `usedenis.com`, ktorý potom rovnako vidí vašu adresu
a nič iné. Agent, ktorému sa povie aktualizovať, kontaktuje tých istých hostiteľov raz kvôli tej aktualizácii (alebo len
svoj master, keď je zdrojom master). Aby sa GitHub ani náhradný hostiteľ nikdy nekontaktovali (sieť bez pripojenia alebo
radšej aktualizujete ručne; potom sa nič neinštaluje ani automaticky):

```bash
denis run --no-update-check      # or DENIS_NO_UPDATE_CHECK=1
```

## Ručne

Stiahnite z vydania `denis-<platform>` a `SHA256SUMS`, porovnajte `sha256sum`, urobte zálohu
(`denis backup FILE`), zastavte DENIS, nahraďte binárny súbor a spustite ho. Pozri [Prevádzka](operations.md#aktualizácia).

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa kedysi tlačili na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popisom, ktorý vysvetľuje; „Viac v dokumentácii“ v ňom vedie sem.

* Agenti v iných sieťach sú samostatné programy. Kým tu nezvolíte režim, riadia sa automatickými bezpečnostnými aktualizáciami tohto mastera: pri zapnutých sa agent v rade verzií tohto mastera privedie na jeho verziu; pri vypnutých sa im nič nestane, kým pre agenta v časti Lokality nestlačíte Aktualizácia. Agent sa vždy privedie na verziu tohto mastera, nikdy za ňu, a pred akoukoľvek inštaláciou sám kontroluje podpis každého vydania.

<!-- source-sha256: f013a9a5813a87243a5ea4725d78ca5cf316137a34e71327f2cbb8660e2c0f51 -->
