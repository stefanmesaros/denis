# Kontroly služieb (dostupnosť z tohto servera)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/service-checks.md).*

**Experimentálne** (4.6.0). Administrátor uvedie služby a DENIS sa každej z nich znova a znova pýta zo servera
DENIS: ping, port TCP, dotaz DNS alebo webová stránka. Každá odpoveď sa stane jedným zo štyroch jednoduchých stavov a
služba, ktorá prestane odpovedať, vyvolá jedno oznámenie. Testovalo sa iba voči náhradným službám na 127.0.0.1 a
vlastnými testami DENIS. **V sieti zákazníka sa zatiaľ nespustilo.**

Ako isté je každé tvrdenie na tejto stránke:

* **zdokumentované**: hovorí to RFC alebo dokument výrobcu (s menom);
* **overené**: prečítané v zdrojovom kóde DENIS alebo skontrolované vlastnými testami DENIS na 127.0.0.1, nikdy na skutočnom vybavení;
* **najlepší odhad**: ani jedno; ešte to treba skontrolovať v skutočnej sieti.

## Čo robí a čo nie

* **Iba to, čo administrátor napíše.** DENIS sa pýta hostiteľa, portu alebo servera DNS zapísaného v kontrole a nič iné.
  Nikdy neprehľadáva sieť, nikdy si neberie cieľ z inventára, z webovej stránky, z presmerovania ani z odpovede DNS
  okrem prekladu napísaného názvu (overené).
* **Iba z tohto servera.** Každý stav je „ako ho vidí server DENIS“. Kontrola nehovorí, čo vidí používateľ na inom
  mieste (overené). Čítanie vzdialeným agentom nie je súčasťou 4.6.0.
* **Iba na čítanie, bez prihlasovacích údajov.** Webová kontrola pošle jeden `GET`, bez tela, bez ďalších hlavičiek a bez prihlásenia; URL s
  menom používateľa alebo heslom sa odmietne. Kontrola, ktorá vyžaduje prihlásenie, v 4.6.0 nie je možná (overené).
* **Žiadne upozornenie, žiadny incident, žiadna akcia.** Zlyhávajúca kontrola je oznámenie (zvonček a vaše oznamovacie kanály), nikdy
  bezpečnostné upozornenie, a nespúšťa sa z nej žiadne pravidlo, reakcia ani Autopilot (overené).
* **Iba hlavná inštalácia.** Hosťovaný tenant dostane `404 not_available_here` (overené).
* **Nespúšťajú sa s `--passive-only`.** Server spustený iba pasívne kontroly nevykonáva a stránka Stav to uvádza (overené).
  V dvojici s vysokou dostupnosťou ich spúšťa iba aktívny uzol; záložný sa nepýta nič (overené).

## Štyri stavy a „tento server nemôže kontrolovať“

Kontrola je vždy v jednom zo štyroch stavov opísaných v časti [Čo znamenajú štyri stavy](operations.md#čo-znamenajú-štyri-stavy):
*V poriadku*, *Zhoršený*, *Z tohto servera nedostupné* a *Nie je známe*. Dva prípady si vyžadujú pozornosť.

| Čo sa stalo | Stav | Prečo |
|---|---|---|
| Služba odpovedala podľa očakávania | V poriadku | |
| Odpovedala, ale pomalšie ako „pomalé nad“, so stavom, ktorý ste nečakali, bez textu, o ktorý ste žiadali, s certifikátom, ktorý vypršal, čoskoro vyprší alebo nie je dôveryhodný, alebo s odpoveďou DNS bez očakávanej hodnoty | Zhoršený | tomuto serveru odpovedala a na odpovedi niečo nie je v poriadku |
| Nič neodpovedalo: žiadna echo odpoveď, spojenie vypršalo alebo bolo odmietnuté, žiadny stavový riadok HTTP, žiadna odpoveď DNS alebo názov neexistuje | Z tohto servera nedostupné | otázka tento server opustila a nič sa nevrátilo. Nikdy sa nehovorí „vypnuté“ ani „offline“ |
| Tento server sa nemohol opýtať: nemá oprávnenie poslať ping, jeho vlastný resolver zlyhal, hlavné sieťové rozhranie nemá linku alebo chýba, lokálny sieťový zásobník odmietol odoslať alebo cieľová adresa nie je povolená | Nie je známe | žiadna otázka neodišla, alebo DENIS vie, že chyba je na jeho strane, takže o službe nič nehovorí |

**„Z tohto servera nedostupné“ a „Tento server teraz nemôže kontrolovať“ sú dve rôzne veci** (overené). Prvé znamená,
že otázka bola poslaná a nič sa nevrátilo. Druhé znamená, že žiadna otázka poslaná nebola, alebo tento server vie, že
chyba je na jeho strane; stav je potom *Nie je známe* a DENIS vyvolá **jedno** oznámenie „Tento server momentálne
nemôže vykonávať svoje kontroly“ namiesto jedného pre každú kontrolu. DENIS o tom rozhoduje iba na základe pozitívneho
dôkazu o lokálnej poruche (chyba sieťového zásobníka tohto servera, stav jeho hlavného rozhrania, jeho vlastný
resolver). Neháda, že „všetko zlyhalo naraz, takže to musí byť tento server“: presne tak vyzerá aj skutočný výpadok
cieľovej siete. Iba porucha tohto servera ako celku (hlavné rozhranie bez linky alebo chýbajúce, zlyhávajúci vlastný
resolver) vyvolá to jedno oznámenie. Resolver sa počíta ako zlyhávajúci, keď zlyhal pri dvoch rôznych menách a
medzitým neprišla odpoveď na žiadne meno; pri jedinom mene môže ísť o vlastné servery tej domény a iba jej kontrola je
*Nie je známe* (4.10.1). Zlyhávajúce zachytávanie je vec stránky Stav, nie kontrol: tie sa pýtajú ďalej. Porucha cesty
k jednému cieľu (žiadna trasa na tú adresu, napríklad cieľ IPv6 na serveri bez IPv6, alebo odoslanie, ktoré sieťový
zásobník odmietol) spraví iba tú jednu kontrolu *Nie je známe* s jej dôvodom, aby jedna taká kontrola neotvárala a
nezatvárala oznámenie za všetky ostatné.

Kontrola, ktorá je vypnutá alebo ešte neprebehla, je *Nie je známe*, zobrazuje sa sivo ako „Nemonitorované“ alebo „Nie je známe“, nikdy ako
porucha a nikdy ako offline (overené). Kontrola, ktorej posledné posúdenie je staršie ako tri intervaly plus jej limit čakania,
sa tiež číta ako *Nie je známe*, takže zastavená úloha nikdy neukazuje staré „V poriadku“ (overené).

Na otvorenie stavu treba **dva zlé behy po sebe** a na zatvorenie **dva dobré behy po sebe**, rovnaké pravidlo ako pri zdraví portov
(overené). Certifikát pred vypršaním sa otvorí po jednom behu, pretože dátum nekolíše.

## Štyri druhy kontrol

| Druh | Čo robí jeden beh | Nastavenia |
|---|---|---|
| Ping (ICMP) | až 3 echo požiadavky s odstupom 1 sekundy, 16 bajtov dát | „pomalé nad“ (milisekundy) |
| Port TCP | otvorí spojenie na port a zatvorí ho | port; „pomalé nad“ |
| Dotaz DNS | opýta sa jedného servera DNS (napísaného ako IP adresa, predvolene port 53) jednu otázku typu A, AAAA, CNAME, MX, TXT alebo NS; voliteľne očakáva hodnotu v odpovedi | server, názov, typ, „očakávať“ |
| Webová stránka (HTTP alebo HTTPS) | jeden `GET` jednej cesty na napísanom hostiteľovi a porte s `User-Agent` `DENIS-check`; žiadne presmerovanie sa nenasleduje (presmerovanie je stav ako každý iný); žiadna proxy | cesta (najviac 1 024 bajtov, môže niesť dotaz: nedávajte do nej token, cestu vidí každý, kto smie čítať lokalitu kontroly), očakávaný stav (napríklad `200-399`, `200` alebo `200,204`), hľadaný text, „overovať certifikát“, „upozorniť toľko dní pred skončením platnosti certifikátu“, „pomalé nad“ |

Pri webovej stránke cez HTTPS DENIS číta certifikát servera z toho istého spojenia, ktoré nesie požiadavku, a
ukazuje dátum konca, subjekt a vydavateľa (očistené a skrátené na 200 znakov). Bez „overovať certifikát“ sa prijme akýkoľvek
certifikát a posudzuje sa iba dátum konca; s ním o tom, či je dôveryhodný a či sa zhoduje názov, rozhodujú verejné
koreňové certifikáty, ktoré DENIS nesie. Súkromná certifikačná autorita je preto v 4.6.0 „nedôveryhodná“
(overené v kóde; ako sa to správa so skutočnou internou autoritou, je najlepší odhad).

DENIS si neuchováva nič, čo cieľ zapísal, okrem toho textu certifikátu. Beh ukladá čísla a jeden kód dôvodu.

## Limity

Všetko sú to konštanty v programe, ktoré konzole ukazuje `GET /api/checks` (`limits`) (overené):

| Limit | Hodnota |
|---|---|
| Kontroly v inštalácii | 100 (najlepší odhad pre jeden server, nemerané) |
| Interval | 30 sekúnd až 24 hodín; predvolene 5 minút |
| Čas čakania (timeout) | 1 až 10 sekúnd, nikdy viac ako tretina intervalu; predvolene 5 sekúnd. Počíta sa od začiatku behu vrátane vyhľadania názvu a obmedzuje každý jeho krok (aj TLS handshake a odpoveď, ktoré prichádzajú po bajtoch); ping toľko čaká na každé echo |
| Súbežné behy | spolu 8, 1 na kontrolu, 2 na cieľ tak, ako je napísaný (názov a jeho adresa sa počítajú ako dva ciele) |
| Čítaná webová odpoveď | stavový riadok a hlavičky najviac 16 KiB; telo najviac 64 KiB, a iba keď sa má hľadať text |
| Hľadaný text alebo očakávaná hodnota | najviac 200 bajtov; hľadaný text sa porovnáva po bajtoch, hodnota DNS tak, ako ju DNS zapisuje (adresa v ktorejkoľvek podobe, názov v akejkoľvek veľkosti písmen a s koncovou bodkou alebo bez nej, hodnota TXT po bajtoch) |
| Odpoveď DNS | najviac 4 KiB |
| Názov kontroly | 1 až 80 znakov |
| „Spustiť teraz“ | odmietnuté 30 sekúnd po poslednom behu (`409 too_soon`) a pri kontrole, ktorá je vypnutá (`409 check_disabled`) |
| Reťazec závislostí | najviac 4 úrovne |

Pri najkratšom intervale je 100 kontrol asi 3 behy za sekundu (aritmetika, overené). Kontroly uložené spolu sa nespúšťajú všetky
naraz: rozvrh každej kontroly dostane malý posun do 10 % jej intervalu a nová kontrola sa prvý raz spustí do
10 sekúnd (overené).

## Ktorých adries sa smie kontrola pýtať

Súkromné adresy sú zmyslom tejto funkcie, takže sú povolené. Pravidlá sa uplatňujú pri uložení kontroly a
znova **pri každom behu, na každej adrese, na ktorú sa názov preloží** (názov sa môže zmeniť) (overené):

* Nikdy, nech je zaškrtnuté čokoľvek: vlastné adresy tohto počítača, loopback, link-local (s adresou cloudových metadát),
  ostatné adresy cloudových metadát, nešpecifikovaná, multicast, broadcast, `0.0.0.0/8` a `240.0.0.0/4`. To isté platí
  pre takú adresu IPv4 zapísanú vnútri adresy IPv6 (NAT64 `64:ff9b::/96` a `64:ff9b:1::/48`, 6to4 `2002::/16`,
  staré IPv4-kompatibilné `::a.b.c.d`). Odmietnutie je `target_denied`.
* **Verejná adresa** potrebuje na tej kontrole zaškrtnutie *mimo mojich sietí* a požiadanie o ňu znova vyžaduje vaše heslo
  (`target_outside`, `reauth_required`, `bad_password`).
* Názov sa prekladá raz za beh, každá odpoveď musí prejsť a spojenie ide na skontrolovanú adresu, nikdy znova na
  názov, takže názov, ktorý sa medzi kontrolou a spojením zmení, nemôže dosiahnuť odmietnutú adresu. Názov
  sa stále posiela v hlavičke `Host` a pre TLS.
* Kontrola DNS je strážená na svojom **serveri** (ktorý musí byť IP adresa); názov, na ktorý sa pýta, sú dáta, nie cieľ.
* Pýta sa aj politika odchádzajúcej komunikácie tenanta.

Beh, ktorý stráž odmietne, je *Nie je známe* (dôvod `target_denied` alebo `target_outside`): DENIS sa nepýtal, takže o
cieli nič nehovorí.

## Priemyselné siete: vypnuté, kým ich nezapnete

Kontrola je aktívna sonda a DENIS drží aktívnu prevádzku ďalej od priemyselného vybavenia. Kontrola sa považuje za
priemyselnú a **zadrží sa**, keď (overené):

* jej cieľová adresa patrí zariadeniu, ktoré DENIS identifikoval ako priemyselné (keď má adresu teraz viac zariadení,
  stačí jedno z nich), alebo
* vlastná úroveň Purdue zariadenia alebo úroveň jeho zóny je 3 alebo nižšia (úroveň 3.5 podľa tohto pravidla priemyselná nie je), alebo
* inštalácia bola spustená s `--profile ot --active` (každá kontrola je potom priemyselná; pri
  `--profile ot` bez `--active` sa nespúšťa žiadna kontrola).

Zadržaná kontrola neposiela nič. Ukazuje „Nespustené: cieľ je priemyselné zariadenie a kontroly nie sú zapnuté pre
jeho lokalitu ani zónu“ so stavom *Nie je známe*. Nastavenie, ktoré dovoľuje kontrolám dosiahnuť priemyselné vybavenie, je na každej
inštalácii prázdne a aktualizácia ho nikdy nevyplní. Administrátor celej inštalácie uvedie lokality a zóny v
*Kontroly na priemyselné zariadenia* v konzole (`PUT /api/checks/ot-policy`), znova s heslom; zmena sa
zapíše do auditu. Pingová kontrola na adresu v sieti, kde je ping vypnutý, sa tiež zadrží. Ak DENIS nevie prečítať
inventár, zóny alebo nastavenie, beh sa zadrží (`ot_unknown`): nikdy sa neprepadne na „povolené“.

Pýta sa inventár **každej** lokality, nie iba inventár vlastnej lokality kontroly: keď je ktorékoľvek zariadenie, ktoré teraz má
cieľovú adresu, priemyselné, kontrola sa zadrží, aby sa nikdy nesondoval controller, ktorý vidí agent inej lokality.
Lokalita kontroly rozhoduje iba o tom, ktorá položka v *Kontroly na priemyselné zariadenia* ju prepustí. Kde dve lokality
používajú rovnaké súkromné adresy, môže byť kontrola zadržaná kvôli zariadeniu druhej lokality; uveďte lokalitu alebo zónu,
aby mohla bežať.

Cieľ, ktorý nie je v inventári, podľa tohto pravidla priemyselný nie je, pretože DENIS to nemá ako vedieť. Neuvádzajte adresu
controllera, ktorý DENIS zatiaľ nevidel.

## Závislosti a „ovplyvnené“

Bez pomoci by server DNS, ktorý prestane odpovedať, vyvolal jedno oznámenie za seba a po jednom za každú z tridsiatich kontrol,
ktoré ho potrebujú. Kontrola preto môže uviesť **jedného** rodiča: inú kontrolu tej istej lokality alebo switch, ktorý DENIS číta
(overené: žiadna slučka, najviac štyri úrovne; zmazanie rodiča vyprázdni pole u jeho závislých).

* Závislá kontrola, ktorá zlyhá, **kým zlyháva jej rodič**, nevyvolá vlastné oznámenie. Stále prechádza vlastnými
  stavmi, takže jej história je pravdivá, a konzola pri nej ukazuje „Ovplyvnené kontrolou *rodič*“.
* Nadradená kontrola, ktorá **odpovedala**, len pomaly alebo s certifikátom, ktorý končí, skončil alebo nie je
  dôveryhodný, nie je príčinou: závislé od nej vyvolajú vlastné oznámenia (4.10.1). Nadradená kontrola s nesprávnym
  stavom HTTP alebo textom, nesprávnou odpoveďou DNS alebo neúspešným TLS handshakom príčinou byť môže a svoje závislé
  zdrží rovnako ako tá, ktorá neodpovedá.
* Závislá kontrola, ktorá zlyhá, kým jej nadradená **nezlyháva**, čaká na najbližšiu odpoveď nadradenej. DENIS kvôli
  tomu spustí nadradenú kontrolu hneď, nech je jej interval akýkoľvek (4.10.1).
* Oznámenie rodiča a jeho položka v konzole uvádzajú, koľko kontrol je ovplyvnených.
* Závislá kontrola, ktorá zlyháva ďalej aj **po** zotavení rodiča, vyvolá potom vlastné oznámenie.
* DENIS nikdy nezisťuje závislosti sám: použije sa iba to, čo ste vyhlásili. Dve kontroly, ktoré zlyhajú pre spoločnú príčinu, ktorú nikto
  nevyhlásil, vyvolajú dve oznámenia. Aby ste tomu predišli, vyhláste závislosť od kontroly, ktorá testuje spoločnú príčinu.

## Nastavenie

*Sieť → Kontroly služieb* v konzole, tak ako v konzole (administrátori celej inštalácie kontroly pridávajú, menia,
odstraňujú a spúšťajú; každý prihlásený človek, ktorý smie čítať lokalitu, ich vidí a API token oblasti Sieť
ich číta). Stránka sa otvorí stavovým riadkom: či na tomto serveri beží úloha kontrol, koľko kontrol si vyžaduje
pozornosť, kedy prebehla posledná, *Načítať znova* a *Podrobnosti v Stave*. Jej karta **Kontroly** obsahuje *Pridať kontrolu* a zoznam,
najhoršie prvé; jej karta **Nastavenie** (`#network/checks/setup`) obsahuje *Kontroly na priemyselné zariadenia* a to, kam sa
zlyhávajúca kontrola hlási. Prázdny zoznam vysvetľuje, čo je kontrola a že DENIS sa pýta iba tam, kam ho nasmerujete;
administrátor môže začať z príkladu (*Pingnúť zariadenie*, *DNS dotaz na môj DNS server*, *Webová stránka*), ktorý otvorí
formulár s týmto druhom. Formulár odmietne hodnoty mimo limitov skôr, než ich odošle.

1. Pridajte kontrolu: názov, druh, cieľ, interval a čas čakania. Zvyšok nechajte zo začiatku predvolený.
2. Zvoľte lokalitu, ktorej ľudia smú kontrolu vidieť. Kontrola bez lokality patrí celej inštalácii a číta ju
   iba niekto, kto smie čítať každú lokalitu.
3. Stlačte *Spustiť teraz*, aby ste videli prvú odpoveď (nie častejšie ako raz za 30 sekúnd).
4. Pri službe za inou službou (napríklad za serverom DNS) zvoľte rodiča.

## Čo uvidíte

* **Tabuľka**: názov, druh, cieľ, lokalita, stav ako slovo (pri *Nedostupné* s vypísaným „z tohto servera“),
  odkedy, čas poslednej odpovede a pri HTTPS počet dní do konca platnosti certifikátu.
* **Graf histórie** každej kontroly: 24 hodín, 7, 30 a 90 dní a rok, najviac 300 intervalov. Stav nesie farba aj slovo.
  Krátke rozsahy sa kreslia zo surových behov a dlhšie z hodinových údajov; odpoveď hovorí, z ktorých
  (`source`) a od kedy údaje existujú (`kept_from`).
* **Služba, ktorá bola pomalá a potom prestane odpovedať** (4.10.1): keď je už oznámený miernejší stav (*Zhoršený*,
  certifikát) a dva behy za sebou nedostanú odpoveď, vyvolá sa `check_not_reachable` a miernejšie oznámenie sa zavrie.
  Za nadradenou kontrolou, ktorá zlyháva tiež, čaká ako každá iná závislá.
* **Oznámenia** (kategória *services*): `check_not_reachable` (vysoká), `check_degraded` (varovanie), `check_cert_expiring` (varovanie,
  pre editorov a administrátorov), `check_recovered` (informácia, tým istým čitateľom ako oznámenie, ktoré zatvára; žiadne, keď
  nebolo otvorené žiadne oznámenie), `checks_vantage_cannot_check` a `checks_vantage_can_check`.
  Každé nesie názov kontroly a hovorí „z tohto servera“. Oznámenie sa deduplikuje podľa id kontroly a
  druhu problému, nikdy podľa názvu alebo adresy. Oznámenie sa vyvolá aspoň raz, aj keď sa DENIS zastaví medzi zápisom
  a oznámením (overené).
* **Stav** (tak ako v konzole): jedna sekcia pre kontroly služieb s varovaniami nižšie.

### Varovania stavu kontrol služieb

Každé varovanie má stabilný kód. Prvé štyri sú poruchy; posledné dve sú rady.

| Kód | Hovorí | Čo robiť |
|---|---|---|
| `checks_job_stalled` | Úloha kontrol služieb nedokončila prechod N minút (viac ako 2 minúty, kým by mala bežať). | Pozrite protokol služby; ak sa nezotaví, reštartujte DENIS. |
| `checks_late` | N kontrol služieb beží oneskorene (termín pred viac ako 2 minútami). | Priveľa kontrol na súbežné behy alebo pomalá sieť: zvýšte intervaly alebo kontroly odstráňte. |
| `checks_icmp_not_permitted` | Tento server nesmie posielať echo požiadavky, takže pingové kontroly nemôžu bežať. Zobrazuje sa hodinu po tom, čo sa to zistilo. | Na Linuxe dajte službe schopnosť `CAP_NET_RAW` alebo povoľte neprivilegovaný ping (`net.ipv4.ping_group_range`). |
| `checks_store_failing` | Kontroly služieb sa od určitého času nedajú prečítať z databázy; medzitým nebeží žiadna kontrola. | Skontrolujte databázu a voľné miesto na disku. |
| `checks_passive_only` (rada) | Kontroly nebežia: server bol spustený iba pasívne. | Ak kontroly chcete, spustite ho bez `--passive-only`. |
| `checks_near_limit` (rada) | Uvedených je N z najviac 100 kontrol (zobrazuje sa od 90). | Odstráňte kontroly, ktoré nepotrebujete. |

### Metriky

`/metrics` nesie `denis_checks_runs_total{outcome}`, `denis_checks_state{state}` (počty kontrol, žiadny štítok pre jednotlivú kontrolu),
`denis_checks_skipped_total` a `denis_checks_last_pass_seconds` (overené v kóde; pozri
[Prevádzka](operations.md#monitorovanie-samotného-denis-prometheus)).

## História a retencia

Každý beh uloží jeden malý riadok: čas, výsledok, jeden kód dôvodu a čísla, napríklad čas odpovede. Surové behy sa
uchovávajú `check_history_days` (1 až 30, predvolene 8) a hodinové údaje z nich vytvorené `check_rollup_days`
(30 až 800, predvolene 400). Obe sa nastavujú pod *Retencia dát* v konzole alebo cez `PUT /api/retention`
([Prevádzka](operations.md#retencia)). Pri odstránení
kontroly sa s ňou zmažú aj jej riadky. *Vymazať všetky údaje* ich zmaže tiež.

## Súkromie a bezpečnosť

Kontrola neobsahuje žiadne tajomstvo, takže celá kontrola sa audituje (`checks.created`, `checks.updated`, `checks.deleted`,
`checks.run_now` a `checks.ot_policy` s lokalitami a zónami pred zmenou aj po nej). Heslo vyžadované pre verejnú
adresu alebo priemyselné nastavenie sa nikdy neukladá, nezapisuje do protokolu ani do auditu. Čo DENIS posiela a kam, je v
[Bezpečnosti](security.md#kontroly-služieb-460-experimentálne).

## Čo je overené a čo nie

Overené (vlastnými testami DENIS voči náhradným službám na 127.0.0.1): stráž na každej preloženej adrese a
odmietnutie názvu, ktorý sa medzi kontrolou a spojením zmení; priemyselné zadržanie; pravidlo dva a dva; jedno oznámenie pre
rodiča a jeho závislých; že zlyhávajúca lokálna strana otvorí jedno oznámenie a žiadne pre jednotlivé kontroly; vyššie uvedené medze.

**Neoverené:** akýkoľvek beh v sieti zákazníka; pingová kontrola na serveri bez práva posielať echo požiadavky
(varovanie je postavené, správanie na jednotlivých operačných systémoch je najlepší odhad); reťazec certifikátov od súkromnej
autority; sieť iba s IPv6; ako 100 kontrol pri spodnej hranici 30 sekúnd zaťaží malý server (najlepší odhad, nemerané);
ako firewall alebo systém prevencie prienikov reaguje na ping, spojenie TCP a požiadavku `DENIS-check` (pozri
[Bezpečnostné nástroje, ktoré môžu DENIS označiť](security-tools.md)).

<!-- source-sha256: 2a91d47e9b1ba0d1537b33d2b8c66d9df8006041f35351e38c60d965159313be -->
