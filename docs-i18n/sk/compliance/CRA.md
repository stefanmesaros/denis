# Pripravenosť na Akt o kybernetickej odolnosti (Cyber Resilience Act)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/compliance/CRA.md).*

Táto stránka opisuje, ako sa DENIS pripravuje na **Akt o kybernetickej odolnosti** (Cyber Resilience Act,
nariadenie (EÚ) 2024/2847, „CRA“). Je určená zákazníkom, ich bezpečnostným posudzovateľom a audítorom. Hovorí, čo
existuje dnes, kde sú dôkazy a čo je ešte otvorené. Nič na tejto stránke nie je vyhlásením o zhode.

**DENIS nie je v súlade s CRA, nie je certifikovaný a nemá značku CE.** Je navrhnutý tak, aby bol v súlade s
požiadavkami CRA, a pripravuje sa na posúdenie zhody. Kde táto stránka hovorí „dôkaz“, odkazuje na súbor alebo
dokument, ktorý si čitateľ môže otvoriť a skontrolovať.

## Účel a rozsah

* **Produkt.** DENIS (Device Enumeration & Network Inventory Security) je softvér na detekciu a reakciu v sieti s
  voliteľnou funkciou riadenia prístupu do siete (vynucovanie): pasívne a aktívne zisťuje zariadenia, vytvára
  upozornenia a keď to správca povolí, blokuje alebo dáva do karantény zariadenia cez firewally, switche a
  kontroléry. Je to produkt s digitálnymi prvkami v zmysle CRA: softvér s dátovým pripojením, ktorý beží na
  vlastnom hardvéri zákazníka alebo v kontajneri. Vzdialený agent je ten istý program spustený v inom režime.
* **Vyvíjaný v Európskej únii (na Slovensku).**
* **Výrobca:** Štefan Mesároš, zatiaľ fyzická osoba. DENIS sa zatiaľ nepredáva a neexistuje žiadny právny subjekt;
  právny subjekt bude založený pred prvým predajom a táto stránka ho potom uvedie. Bezpečnostný kontakt:
  mail@usedenis.com. Poštovú adresu pre EÚ vyhlásenie o zhode **uvedie výrobca**, keď sa vyhlásenie bude
  pripravovať.
* **Čo táto stránka pokrýva:** edíciu Community a komerčnú licenciu, ktoré sú tým istým programom, vo všetkých
  režimoch (samostatný, master, agent), inštalátor, mechanizmus aktualizácií a obraz kontajnera.
* **Čo nepokrýva:** licenčné nástroje určené iba dodávateľovi (`license_issuer`, `license_portal`, nikdy sa
  nedodávajú), služby tretích strán, s ktorými DENIS komunikuje, a vaše vlastné nasadenie (sieť, spevnenie
  hostiteľa, zálohy).

## Súčasný stav

* DENIS sa **momentálne nepredáva.** Licencie sa vydávajú ručne na požiadanie. Edícia Community je zverejnená na
  GitHube pod licenciou DENIS Community License.
* CRA nadobudol účinnosť **10. decembra 2024.** Povinnosti výrobcov hlásiť (aktívne zneužívané zraniteľnosti a
  závažné incidenty, článok 14) platia od **11. septembra 2026** a nariadenie sa v plnom rozsahu uplatňuje od
  **11. decembra 2027.**
* Termín hlásenia už uplynul. Či sa vzťahuje na produkt, ktorý sa nepredáva, ale šíri sa ako bezplatná edícia, je
  otázka pre právneho poradcu; **táto stránka predpokladá, že áno** a postup nižšie je postavený tak, aby sa dal
  dodržať od prvého dňa (pozri [Riešenie zraniteľností](#riešenie-a-hlásenie-zraniteľností)).
* Dátumy a čísla článkov na tejto stránke sú z nariadenia tak, ako ho číta správca projektu. Sú pomôckou pri
  čítaní, nie právnym poradenstvom. Pred tým, než sa na ne spoľahnete, ich overte s oficiálnym textom.

## Klasifikácia produktu (predpoklad)

CRA rozdeľuje produkty do predvolenej triedy, **triedy I** a **triedy II** (príloha III). Príloha III okrem iného
uvádza firewally a systémy na detekciu a prevenciu prienikov v triede II a systémy na správu siete a systémy na
správu bezpečnostných informácií a udalostí (SIEM) v triede I.

DENIS vykonáva detekciu a reakciu v sieti a jeho funkcia vynucovania zasahuje firewally, switche a kontroléry.
Preto sa **konzervatívne predpokladá, že patrí do triedy II**, ktorá vyžaduje **posúdenie zhody treťou stranou**
(notifikovaným orgánom) namiesto vlastného posúdenia výrobcu.

**Konečnú klasifikáciu a postup posúdenia zhody je potrebné potvrdiť s notifikovaným orgánom alebo právnym
poradcom.** Dovtedy DENIS netvrdí, že je v súlade, certifikovaný, má značku CE ani že je zhodný.

## Ako DENIS zodpovedá základným požiadavkám (príloha I)

Časť I prílohy I uvádza bezpečnostné vlastnosti, ktoré produkt musí mať; časť II uvádza, ako sa musia riešiť
zraniteľnosti. Tabuľka ich zoskupuje podľa tém. „Dôkaz“ je miesto, kde je mechanizmus opísaný alebo sa dá
skontrolovať. „Stav“ je poctivé hodnotenie správcu projektu; „čiastočne“ znamená, že chýba pomenovaná časť.

### Časť I: vlastnosti produktu

| Požiadavka (téma) | Mechanizmus DENIS | Dôkaz | Stav |
|---|---|---|---|
| Bezpečný už od návrhu, podľa rizika | Model hrozieb s tabuľkou opatrení po jednotlivých aktívach; posudzovania návrhu a kontroly kódu pred vydaniami; bezpečnostný model vynucovania je spísaný | [docs/security.md](../security.md) (Model hrozieb), [NAC.md](../../../NAC.md), záznamy z posudzovania, ktoré uchováva správca projektu a audítorom ich dá na požiadanie | čiastočne: zatiaľ žiadne nezávislé posúdenie |
| Bezpečný v predvolenom nastavení | Konzola predvolene počúva na loopbacku; HTTPS je predvolene zapnuté s vygenerovaným certifikátom; žiadne predvolené prihlasovacie údaje, prvé heslo správcu je náhodné, zapíše sa raz do súboru, ktorý môže čítať iba servisný účet (nikdy do logu), a musí sa zmeniť; vynucovanie je vypnuté, kým ho správca nezapne; experimentálne konektory a akcie sú za laboratórnymi prepínačmi, ktoré sú na novej inštalácii vypnuté a povýšenie ich nikdy nezapne; Autopilot a akcie pravidiel sú predvolene vypnuté | [docs/security.md](../security.md), [docs/deployment.md](../deployment.md), [docs/enforcement.md](../enforcement.md), `src/nac_lab.rs` | hotové pre uvedené body |
| Žiadne známe zneužiteľné zraniteľnosti pri uvedení na trh | Denné `cargo audit` a `cargo deny` proti databáze RustSec; auditná úloha v CI; akceptované upozornenie vyžaduje písomné zdôvodnenie (od 4.9.0 žiadne) | `.github/workflows/dependency-audit.yml`, `.github/workflows/ci.yml`, `.cargo/audit.toml`, `deny.toml` | splnené: obe bežia na GitHube, audit každý deň; od 4.9.0 nie je akceptované žiadne upozornenie (RUSTSEC-2023-0071 opustil strom spolu s knižnicami jednotného prihlásenia) |
| Riadenie prístupu a overovanie | Roly (čitateľ, editor, správca), oprávnenia po lokalitách, haše hesiel Argon2id, zablokovanie a limity rýchlosti, passkeys, kódy autentifikačnej aplikácie, voliteľné jednotné prihlásenie (OpenID Connect), session tokeny uložené iba ako SHA-256, API tokeny naviazané na účet, ktorý ich vytvoril, a zrušiteľné; vynucovacie akcie vyžadujú samostatné oprávnenie a heslo danej osoby | [docs/security.md](../security.md) (Limity prihlásenia, Passkeys, TOTP), `src/auth.rs`, `src/access.rs`, `src/nac_perm.rs` | hotové; jednotné prihlásenie nebolo vyskúšané proti skutočnému poskytovateľovi identity (uvedené v docs/security.md) |
| Dôvernosť údajov | HTTPS pre konzolu a kanál agenta (TLS 1.2/1.3; agenti pripínajú CA mastera, neexistuje možnosť preskočiť kontrolu); prihlasovacie údaje integrácií a tajomstvá autentifikačnej aplikácie uložené ako šifrový text AES-256-GCM pod kľúčom mimo databázy; tajomstvá sú predvolene vynechané zo záloh | [docs/security.md](../security.md), `src/secrets.rs` | čiastočne: **žiadne šifrovanie v pokoji** pre databázu inventára (použite šifrovanie disku); databázový súbor je chránený oprávneniami iba pre vlastníka (režim 0600) |
| Integrita údajov a programov | Vydania sa kontrolujú dvoma podpismi nad `SHA256SUMS` (Ed25519 a od 4.11.0 SLH-DSA; kľúče sú zabudované v programe); inštalátor overí podpis pred inštaláciou; aktualizačný mechanizmus ho overí pred nahradením programu; uložené plány vynucovania sa spotrebujú raz; každá vynucovacia akcia sa zapíše do knihy záznamov skôr, než sa zariadenia dotkne | [docs/updates.md](../updates.md), [RELEASING.md](../../../RELEASING.md), `packaging/install.sh`, `src/update.rs`, `src/nac_plan.rs` | hotové |
| Minimalizácia údajov | Pasívne pozorovanie; žiadna telemetria; odchádzajúce požiadavky, ktoré predvolená inštalácia robí sama, sú vymenované a každá sa dá vypnúť | [docs/security.md](../security.md) (Odchádzajúce spojenia) | hotové |
| Dostupnosť a odolnosť | Dozorca zachytávania sám opakuje chýbajúce alebo zlyhané zachytávacie rozhrania; dlhodobé úlohy sú dozorované a reštartované; ohraničené tabuľky a limity na požiadavku; limity rýchlosti prihlásení a tokenov; vysoká dostupnosť dvoch uzlov na PostgreSQL | `src/capture_supervisor.rs`, `src/supervisor.rs`, [docs/high-availability.md](../high-availability.md) | čiastočne: vysoká dostupnosť je odmeraná na jednom stroji; zatiaľ žiadne ohraničenie zápisov do databázy epochou (plánované) |
| Obmedzená plocha útoku | Beží ako neprivilegovaný používateľ iba s `CAP_NET_RAW` a `CAP_NET_ADMIN`, `NoNewPrivileges`, `ProtectSystem=strict` v súbore služby; každý parser paketov kontroluje hranice a je fuzz testovaný; prísna Content-Security-Policy; každá cesta má rolu a vzdialenú triedu a test zlyhá zostavenie, ak niektorá chýba | `packaging/install.sh`, [docs/security.md](../security.md) (Vykonané overenia), `src/web/policy.rs`, `src/web/remote_policy.rs`, `fuzz/` | hotové; behy fuzzingu boli krátke (uvedené v docs/security.md) |
| Zmiernenie dopadu incidentu | Núdzový vypínač vynucovania a hodinový limit; chránené siete a zoznam Nezasahovať; časovo obmedzené akcie sa vracajú; konektor nikdy nezasahuje vlastné zariadenie; automatické akcie iba cez ohraničené experimentálne cesty so skúšobným obdobím; izolácia tenantov (jedna databáza na zákazníka) | [docs/enforcement.md](../enforcement.md), [NAC.md](../../../NAC.md), [docs/multi-tenancy.md](../multi-tenancy.md) | hotové v simulácii; **väčšina schopností vynucovania zatiaľ nie je overená na skutočnom zariadení** (pozri nižšie) |
| Zaznamenávanie a monitorovanie | Auditný záznam prihlásení, konfigurácie a každej vynucovacej akcie so starými a novými hodnotami; centrum notifikácií; export udalostí, zistení a auditného záznamu do SIEM (syslog CEF/LEEF/JSON) | [docs/export.md](../export.md), [docs/alerting.md](../alerting.md), `src/notice.rs` | hotové; auditný záznam nie je podpísaný ani zapisovateľný iba raz |
| Bezpečné odstránenie údajov a nastavení | `denis erase`, *Vymazať všetky údaje* v konzole, inštalátor `--uninstall --purge` (a `--purge-storage` pre iné disky) | [docs/deployment.md](../deployment.md), [docs/operations.md](../operations.md) | hotové |
| Bezpečnostné aktualizácie | **Automatické bezpečnostné aktualizácie sú predvolene zapnuté, s možnosťou vypnutia** (4.2): podpísané stabilné vydanie vedľajšej vetvy, ktorá beží, sa nainštaluje samo, cez rovnaké kroky podpisu, kontrolného súčtu, zálohy a návratu ako ručná inštalácia, nikdy počas behu vynucovacej akcie; nové vedľajšie alebo hlavné verzie čakajú na správcu. Jedno nastavenie ich vypne (správcovia, auditované so starou a novou hodnotou); kým sú vypnuté, Stav zobrazuje trvalé upozornenie. Inštalácia, ktorá existovala pred 4.2, si zachová správanie a opýta sa raz. Konzola kontroluje každých 6 hodín a všetko ostatné inštaluje na akciu správcu alebo v zvolenom čase; vzdialení agenti sa riadia voľbou mastera v rámci jeho vetvy verzií, pokiaľ pre nich nie je uložený iný režim | [docs/updates.md](../updates.md#automatické-bezpečnostné-aktualizácie), `src/update/auto.rs`, `src/update.rs`, `src/agent_update.rs` | hotové v kóde a testoch (4.2); existujúce inštalácie sú zapnuté až po súhlase správcu |

### Časť II: riešenie zraniteľností

| Požiadavka (téma) | Mechanizmus DENIS | Dôkaz | Stav |
|---|---|---|---|
| Identifikácia a dokumentovanie komponentov (SBOM) | Zoznamy softvérových komponentov CycloneDX a SPDX z `Cargo.lock` a navyše statické libpcap a musl, priložené ku každému vydaniu | [SBOM.md](SBOM.md), `tools/sbom.sh`, `tools/sbom-extra.json` | hotové: release úloha ich prikladá (overené na zverejnených vydaniach od 4.2.0) |
| Oprava bez zbytočného odkladu; bezpečnostné aktualizácie | Opravy vychádzajú ako opravné vydania zasiahnutej vedľajšej vetvy cez podpísanú aktualizačnú cestu a inštalujú sa automaticky tam, kde sú zapnuté automatické bezpečnostné aktualizácie; vydanie, ktoré opravuje bezpečnostný problém, je označené (`SECURITY-RELEASE`, uvedené v jeho podpísanom zozname kontrolných súčtov; na usedenis.com v podpísanom manifeste; iba označenie pre konzolu, [RELEASING.md](../../../RELEASING.md)) a ohlásené vysokým oznámením tam, kde sa neinštaluje samo | `CHANGELOG.md`, [docs/updates.md](../updates.md#automatické-bezpečnostné-aktualizácie), [RELEASING.md](../../../RELEASING.md) | hotové; neexistuje samostatný prúd vydaní iba s bezpečnostnými opravami |
| Pravidelné testy a kontroly | Asi 12 700 automatických testov, fuzz ciele pre parsery nedôveryhodného vstupu, clippy s varovaniami ako chybami, skript pred vydaním, ktorý sa zastaví pri prvom zlyhaní, kontroly kódu pred vydaniami | `tools/pre-release.sh`, `.github/workflows/ci.yml`, `fuzz/`, [RELEASING.md](../../../RELEASING.md) | čiastočne: **zatiaľ žiadny nezávislý penetračný test** |
| Verejné zverejnenie opravených zraniteľností | Bezpečnostné upozornenia GitHubu pre potvrdené problémy; ohlasovateľom sa priznáva zásluha, ak si neželajú inak | [SECURITY.md](../../../SECURITY.md) | postup existuje; z tohto postupu zatiaľ nebolo zverejnené žiadne upozornenie |
| Politika koordinovaného zverejňovania zraniteľností | Súkromné hlásenie cez GitHub; potvrdenie do 3 pracovných dní; posúdenie a plán opravy alebo zmiernenia do 30 dní pri závažných problémoch; najviac 90 dní do zverejnenia | [SECURITY.md](../../../SECURITY.md) | hotové |
| Kontaktná adresa na hlásenia | Súkromné hlásenie zraniteľností GitHubu na karte Security repozitára alebo mail@usedenis.com | [SECURITY.md](../../../SECURITY.md) | hotové: súkromné hlásenie zraniteľností GitHubu alebo e-mail na mail@usedenis.com pre ohlasovateľov bez účtu GitHub |
| Bezpečná distribúcia aktualizácií | Podpísaný zoznam kontrolných súčtov, HTTPS, druhý server na sťahovanie používaný iba vtedy, keď GitHub nie je dostupný (rovnaké pravidlá podpisu, žiadne presmerovania) | [docs/updates.md](../updates.md), `tools/mirror-hosting.md` | hotové |
| Bezpečnostné záplaty s upozorneniami | Opravy prichádzajú v bežných vydaniach; lišta aktualizácie a changelog povedia správcovi, čo sa zmenilo | [docs/updates.md](../updates.md), `CHANGELOG.md` | hotové ako záväzok: bezpečnostné opravy sú vždy bezplatné (pozri obdobie podpory); neexistuje samostatný prúd vydaní iba s bezpečnostnými opravami |

## Riešenie a hlásenie zraniteľností

**Prijímanie hlásení (dnes).** Hlásenia prichádzajú cez súkromné hlásenie zraniteľností GitHubu alebo e-mailom na
mail@usedenis.com ([SECURITY.md](../../../SECURITY.md)). Správca projektu potvrdí prijatie do 3 pracovných dní a pri závažných
problémoch dá posúdenie a plán opravy alebo zmiernenia do 30 dní.

**Vlastné vyhľadávanie.** Kontrola závislostí beží denne (`cargo audit`, `cargo deny`); zlyhaný beh GitHub ohlási
vlastníkovi repozitára (podľa nastavení notifikácií vlastníka). Zoznam softvérových komponentov umožňuje zákazníkom spúšťať vlastné skenery (pozri [SBOM.md](SBOM.md)).

**Hlásenie úradom (článok 14).** CRA od výrobcov žiada oznamovať aktívne zneužívané zraniteľnosti a závažné
incidenty cez jednotnú platformu na hlásenie, ktorú prevádzkuje ENISA a národný CSIRT: včasné varovanie do 24 hodín
od zistenia, oznámenie do 72 hodín a potom záverečnú správu (14 dní po tom, ako je k dispozícii oprava
zraniteľnosti, pri incidente mesiac po oznámení; presné lehoty overte s oficiálnym textom). **Rozhodnuté:**
výrobca (Štefan Mesároš) tieto hlásenia podáva a rozhoduje, či sa zraniteľnosť aktívne zneužíva. Postup:

1. Hlásenie alebo zistenie (vlastná kontrola, audit závislostí, hlásenie zvonka) sa posúdi v deň, keď príde.
2. Výrobca rozhodne, či existujú dôkazy, že sa zraniteľnosť zneužíva v praxi. Ak áno, týmto okamihom začína plynúť
   24-hodinová lehota; rozhodnutie a jeho čas sa zapíšu.
3. Včasné varovanie, oznámenie do 72 hodín a záverečná správa sa podajú na platforme ENISA.
4. Zasiahnutých používateľov informuje lišta aktualizácie a `CHANGELOG.md` a bezpečnostné upozornenie GitHubu.

**Stále otvorené, rozhodne výrobca:**

* menovaný zástupca pre prípad, že výrobca nie je k dispozícii;
* koordinujúci národný CSIRT a registrácia na platforme ENISA, keď bude k dispozícii;
* či sa ponúkne mailing list pre bezpečnostné oznámenia (žiadny neexistuje).

**Informovanie používateľov.** Opravená zraniteľnosť je opísaná v `CHANGELOG.md` a, keď je potvrdená a závažná, v
bezpečnostnom upozornení GitHubu. Lišta aktualizácie v konzole povie správcom, že je dostupná nová verzia.

## Obdobie podpory

**Rozhodnuté obdobie podpory:**

* Každá hlavná verzia (napríklad 4.x) dostáva bezpečnostné opravy **najmenej päť rokov** od prvého vydania.
* Nové funkcie prichádzajú iba do najnovšej verzie.
* Aktuálna a predchádzajúca vedľajšia vetva vždy dostávajú bezpečnostné opravy.
* Bezpečnostné opravy sú **vždy bezplatné**.

Kým sa [SECURITY.md](../../../SECURITY.md) a stránka na sťahovanie neaktualizujú, aby hovorili to isté, stále opisujú
skoršiu, užšiu formuláciu („iba najnovšie vydanie a vetva `main`“, kým je projekt mladý); táto stránka uvádza
zamýšľaný záväzok. **Ešte treba urobiť:** uviesť dátum ukončenia podpory každého vydania na stránke na
sťahovanie a v konzole a rozhodnúť, čo „podporované“ zahŕňa okrem bezpečnostných opráv.

## Známe medzery a ďalšie kroky

1. **Posúdenie zhody.** Potvrdiť triedu a vybrať notifikovaný orgán na posúdenie treťou stranou; žiadny zatiaľ
   nebol oslovený. Harmonizované normy pre CRA ešte nie sú k dispozícii, takže posúdenie sa bude vykonávať priamo
   proti základným požiadavkám (alebo proti spoločnej špecifikácii, ak bude zverejnená).
2. **Nezávislý penetračný test.** Plánovaný, vykonajú ho nezávislí ľudia po zmrazení sady funkcií; zatiaľ nebol vykonaný. Potom bude zverejnené zhrnutie bez technických detailov ([SECURITY.md](../../../SECURITY.md), [docs/security.md](../security.md)).
3. **Overenie vynucovania na hardvéri.** Z 22 druhov konektorov bolo 25 schopností (na SNMP switchoch, Omada,
   MikroTik, UniFi, FortiGate, Palo Alto, AWS a Cisco FTD) overených na skutočnom zariadení, v pieskovisku výrobcu
   alebo v laboratórnom účte, každá na úrovni uvedenej v [overovaní](../nac/validation.md); všetko ostatné
   je otestované proti simuláciám dokumentovaného rozhrania výrobcu a označené ako experimentálne
   ([NAC_HARDWARE_VALIDATION.md](../../../NAC_HARDWARE_VALIDATION.md)).
4. **Obdobie podpory:** rozhodnuté (pozri vyššie); zverejniť dátumy ukončenia podpory a zosúladiť SECURITY.md.
5. **Automatické bezpečnostné aktualizácie v predvolenom nastavení**: poskytované od 4.2 pre nové inštalácie (s
   možnosťou vypnutia); inštalácia, ktorá existovala predtým, sa opýta raz a ostáva, ako bola, kým si správca
   nevyberie (pozri tabuľku).
6. **Balík technickej dokumentácie** (príloha VII): opis návrhu a vývoja, posúdenie rizík, dôkazy z testov, zoznam
   použitých noriem. Jednotlivé časti existujú v repozitári; zatiaľ nie sú zostavené do jedného riadeného balíka.
7. **EÚ vyhlásenie o zhode a značka CE:** nevydané; nasledujú po úspešnom posúdení.
8. **Jednotná platforma na hlásenie:** registrácia a interný postup (pozri vyššie).
9. **Šifrovanie v pokoji** pre databázu inventára DENIS neposkytuje; odporúča sa šifrovanie disku.
   (Prihlasovacie údaje integrácií a od 4.2 aj tajomstvá autentifikačnej aplikácie sú uložené zapečatené kľúčom
   uchovávaným mimo databázy.)
10. **Podpísaný auditný záznam:** auditný záznam sa dá exportovať do SIEM, ale sám o sebe nie je odolný voči zásahom.
11. **SBOM a denný audit:** release úloha prikladá súbory SBOM ku každému vydaniu (overené na zverejnených
    vydaniach od 4.2.0) a denná kontrola závislostí beží podľa plánu; zlyhaný beh číta a rieši správca projektu.
12. **Údaje o výrobcovi** pre vyhlásenie: meno a kontakt sú určené (pozri Rozsah); právny subjekt, ktorý sa má založiť pred prvým predajom, a poštová adresa sú otvorené.

## Informácie pre audítorov

| Čo | Kde |
|---|---|
| Opis produktu, funkcie, limity edícií | [README.md](../../../README.md), [docs/index.md](../index.md), [docs/licensing.md](../licensing.md) |
| Architektúra, kde sa jednotlivé podsystémy nachádzajú, čo je overené | [ARCHITECTURE.md](../../../ARCHITECTURE.md) |
| Model hrozieb, opatrenia, známe obmedzenia, vykonané overenia | [docs/security.md](../security.md) |
| Bezpečnostný model vynucovania | [NAC.md](../../../NAC.md), [docs/enforcement.md](../enforcement.md) |
| Stav overenia na hardvéri | [NAC_HARDWARE_VALIDATION.md](../../../NAC_HARDWARE_VALIDATION.md), generovaná matica v [docs/enforcement.md](../enforcement.md) |
| Multi-tenancy a izolácia | [docs/multi-tenancy.md](../multi-tenancy.md) |
| Vysoká dostupnosť | [docs/high-availability.md](../high-availability.md), [HA_DEPLOYMENT.md](../../../HA_DEPLOYMENT.md) |
| Politika hlásenia zraniteľností | [SECURITY.md](../../../SECURITY.md) |
| Mechanizmus aktualizácií a podpisovanie | [docs/updates.md](../updates.md), [RELEASING.md](../../../RELEASING.md), `SHA256SUMS`, `SHA256SUMS.sig` a `SHA256SUMS.sig2` pri každom vydaní |
| Zoznam softvérových komponentov | [SBOM.md](SBOM.md); súbory sú priložené ku každému vydaniu od 4.2.0 |
| Licencie tretích strán | [THIRD-PARTY-LICENSES.md](../../../THIRD-PARTY-LICENSES.md), `deny.toml` |
| Kontroly závislostí | `.github/workflows/dependency-audit.yml`, `.github/workflows/ci.yml`, `.cargo/audit.toml` |
| Postup vydania a kontroly pred vydaním | [RELEASING.md](../../../RELEASING.md), `tools/pre-release.sh`, `.github/workflows/release.yml` |
| Testy | `src/` (jednotkové testy vedľa kódu), `tests/` (integračné testy), `fuzz/` (fuzz ciele) |
| História zmien | `CHANGELOG.md` |
| Otvorená práca | [ROADMAP.md](../../../ROADMAP.md) |

Interné kontroly kódu sa nezverejňujú. Záznamy z posudzovania a súbory, ktoré sú iba v zdrojovom repozitári (staršie návrhy v `archive/`), sa audítorom poskytujú na požiadanie na základe dohody o mlčanlivosti. Verejné zhrnutie praxe
posudzovania je v nasledujúcej časti.

## Prax posudzovania

* **Automatické testy:** asi 12 700 testovacích funkcií v zdrojovom strome (jednotkové testy v `src/`, integračné
  testy v `tests/`, spočítané 2027-01-01), asi 130 testovacích skriptov konzoly a navyše 43 fuzz cieľov pre parsery
  nedôveryhodného vstupu. Clippy beží s varovaniami ako chybami a
  `tools/pre-release.sh` sa zastaví pri prvom zlyhaní.
* **Kontroly kódu pred vydaniami.** Vydanie 4.2 prešlo kontrolou zmien 4.2 s maximálnym úsilím od viacerých
  nezávislých posudzovateľov a 4.6.0 až 4.6.2 každé prešli kontrolou celého kódu (4.6.2 aj nezávislým inžinierskym
  posúdením). Každé zistenie bolo overené a opravené s regresným testom alebo zaznamenané pre neskoršie vydanie.
* **Závislosti:** denne kontrolované proti databáze RustSec; ku každému vydaniu patrí zoznam softvérových
  komponentov.
* **Nezverejnené:** úplné správy z posudzovania. Audítorom sa poskytujú na požiadanie na základe dohody o
  mlčanlivosti.
* **Nezávislý penetračný test:** plánovaný, vykonajú ho nezávislí ľudia po zmrazení sady funkcií; potom bude
  zverejnené zhrnutie bez technických detailov.

## Zhrnutie rozhodnutí

Rozhodol výrobca: výrobca a miesto vývoja (vyššie); bezpečnostný kontakt mail@usedenis.com a súkromné hlásenie
GitHubu; hlásenia podľa článku 14 podáva výrobca; päťročná bezpečnostná podpora na hlavnú verziu, bezpečnostné
opravy vždy bezplatné; interné posudky sa nezverejňujú, zhrnutie je tu; penetračný test plánovaný. Automatické
bezpečnostné aktualizácie sú na nových inštaláciách predvolene zapnuté a dajú sa vypnúť (časť o aktualizačnom
mechanizme opisuje implementáciu). Stále otvorené: zástupca pre hlásenia, registrácia u CSIRT, právny subjekt a
poštová adresa, konečná klasifikácia a notifikovaný orgán.

<!-- source-sha256: 7cce8776fdd08790056f9007cc1469e0bcd8873d00fd0ba4266da293181524f9 -->
