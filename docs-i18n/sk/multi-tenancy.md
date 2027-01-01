# Viac tenantov: oddelení zákazníci na jednej inštalácii

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/multi-tenancy.md).*

Inštalácia, ktorá nikdy nepridá tenanta, sa správa presne ako predtým: nič z toho, čo je nižšie, nič nezmení, kým
nespustíte `denis tenant add`. S tenantom DENIS dáva druhému (alebo stému) zákazníkovi vlastnú databázu, detektor,
úlohy na pozadí a konzolu, obsluhované tým istým bežiacim procesom, pričom z jedného zákazníka sa nedá dostať k
ničomu druhého.

## Pridanie tenanta

```bash
denis tenant add acme --name "Acme"
denis tenant set-hosts acme acme.msp.example
```

`add` tenanta iba zaznamená; ďalšie spustenie `denis run` vytvorí jeho databázu (`<data dir>/tenants/acme.db`),
spustí jeho runtime a konzolu a vytvorí jeho prvého správcu s jednorazovým heslom, rovnako ako pri prvom spustení
samotnej inštalácie. Heslo sa zapíše do `first-admin-password` vo vlastnom dátovom priečinku tenanta
(`<data dir>/tenants/acme/first-admin-password`, čitateľné iba pre servisný účet; log hovorí iba, kde je), treba ho
zmeniť pri prvom prihlásení na hostiteľskom mene tenanta a súbor sa potom odstráni.
`set-hosts` mu dá hostiteľské meno, na ktorom odpovedá jeho konzola (tenanta vyberá hlavička `Host` požiadavky);
ak nezadáte žiadne hostiteľské mená, vymažú sa, a hostiteľské meno, ktoré si už nárokoval iný tenant, sa odmietne.
Tenant pridaný, kým DENIS beží, sa obsluhuje od ďalšieho reštartu.

Po pridaní má tenant vlastné:

* databázu, detektor a úlohy na pozadí (zachytávanie, dotazovanie, upozorňovanie, zálohy);
* používateľov, branding, nastavenia, integrácie, notifikačné kanály a auditný záznam;
* tokeny agentov, vydávané v konzole toho tenanta alebo cez `denis agent-token issue --tenant acme`, ktoré hlásia
  iba do toho tenanta, cez ten istý prijímací port ako všetci ostatní tenanti.

**Nastavenia celej inštalácie** (aktualizácie, reštart, TLS, zachytávacie rozhrania, licencia (jedna na inštaláciu:
aktívne zariadenia všetkých tenantov sa sčítavajú voči nej, pozri
[Licencovanie](licensing.md#tenanti-v-jednej-inštalácii)), údaje KEV/GeoIP, jednotné prihlásenie) sa v konzole
tenanta odmietajú: odpovedajú „managed by the operator of this installation“. Riadenie portov (NAC) sa nastavuje pre
každého tenanta zvlášť.

Ďalšie príkazy: `denis tenant list`, `denis tenant suspend <id>` / `resume <id>` a
`denis tenant limit <id> [key] [value]` (nižšie).

**Pozastavenie tenanta zastaví všetko bez reštartu.** Bežiaci `denis run` si zmenu všimne do niekoľkých sekúnd: agenti
tenanta dostanú `503`, jeho konzola odmieta požiadavky a každá z jeho úloh na pozadí (notifikačné kanály, export do
SIEM, konektory riadenia portov, importy z cloudu a skenerov, zálohy, Autopilot a jeho telefónni odberatelia) sa
zastaví. Dve úlohy bežia ďalej, pretože pozastavenie zastaví novú prácu a nikdy cestu späť: tá, ktorá uvoľňuje
vynucovacie akcie, keď im uplynie čas, a tá, ktorá porovnáva záznamovú knihu akcií so zariadeniami. Blokovanie
nastavené na hodinu skončí po hodine aj, kým je tenant pozastavený. Od 4.6.2 druhá úloha číta a uvoľňuje iba, kým je
tenant pozastavený (alebo už nie je v riadiacom úložisku): blokovanie, ktoré bolo na zariadení oslabené, sa nevráti a
akcia povie prečo (*Tento nájomca je pozastavený*). Od 4.10.1 to platí aj vtedy, keď sa DENIS spustí, kým je tenant
pozastavený: tenant sa načíta iba s tými dvoma bežiacimi úlohami a obnovenie nepotrebuje reštart. Nič sa neodstraňuje
a agenti si nechajú svoju frontu a pošlú ju po obnovení. `resume` agentov hneď znova prijme a spustí úlohy, ktoré sa
dajú znova vytvoriť; niekoľko tých, ktoré vlastnia niečo, čo sa nedá znova vytvoriť (jednorazové úlohy), ostane
zastavených do ďalšieho reštartu DENIS.

### Limity a odchádzajúci zoznam povolených (nastavuje MSP, nie tenant)

Vlastní správcovia tenanta ich nemôžu meniť; žijú v riadiacom úložisku:

```bash
denis tenant limit acme                                  # show all, with their defaults
denis tenant limit acme ingest.agent_backup_quota_mb 5000
denis tenant limit acme egress.allow "10.20.0.0/16, siem.acme.example"
denis tenant limit acme ingest.agent_backup_quota_mb     # no value: back to the default
```

| Kľúč | Význam | Predvolené |
|---|---|---|
| `ingest.max_concurrent_applies` | Hlásenia agentov, ktoré sa naraz spracúvajú (alebo čakajú na zámok spracovania tenanta). Ďalšie dostanú `429` s `Retry-After`; agenti to skúsia znova. Jeden agent má z nich najviac jedno (4.10.1). Číta sa pri štarte. | 4 (1-64) |
| `ingest.max_requests_per_minute` | Požiadavky za minútu na jeden token agenta (nad to `429`). `0` = bez limitu. | 120 |
| `ingest.agent_backup_quota_mb` | Celková veľkosť záloh, ktoré smú agenti tohto tenanta nahrať (počíta sa to, čo uvoľní orezanie na počet ponechávaných). Nad to nahrávanie dostane `507` a Stav tomuto tenantovi zobrazí varovanie. `0` = bez limitu. Jedno nahratie je aj tak obmedzené na 500 MiB. | 20480 |
| `storage.own_backups_max` | Koľko vlastných záloh smie tenant mať, ručných a naplánovaných spolu, na všetkých miestach (4.10.1). Pri dosiahnutí limitu sa ručná záloha odmietne (`507`, kód `tenant_backup_limit`) a naplánovaná nahradí najstaršiu naplánovanú (keď žiadna nie je, odmietne sa a ohlási ako neúspešná záloha). Zníženie limitu nič neodstráni. Nezávisle od neho sa neurobí záloha, po ktorej by zostalo voľných menej než 5 % disku (najviac 5 GiB). `0` = bez limitu. | 30 |
| `egress.allow` | Adresy, siete CIDR alebo hostiteľské mená, ku ktorým sa integrácie tenanta smú dostať, hoci sú súkromné (pozri nižšie). | prázdne |

Limity sa na bežiacom DENIS uplatnia do niekoľkých sekúnd. Ak sa riadiace úložisko chvíľu nedá čítať, tenant si
ponechá limity a zoznam povolených, ktoré mal (chyba čítania sa nikdy neberie ako „nič nenastavené“), pozastavenie
či obnovenie sa aj tak uplatní a Stav po troch neúspešných pohľadoch za sebou zobrazí *Limity nájomcu z riadiaceho
úložiska*; ďalší úspešný pohľad uplatní aktuálne hodnoty. Ak sa nedá čítať pri štarte DENIS, tenant začne so
zabudovanými predvolenými hodnotami a bez ďalšieho zoznamu povolených (najprísnejší stav, aký kód má; nič sa
nerozširuje), kým sa to nepodarí. Nahrávanie sa prúdi na disk (nikdy sa nedrží celé v pamäti) a odmietne sa hneď,
ako prekročí strop alebo kvótu, a nenechá po sebe čiastočný súbor.

### K čomu sa smú integrácie tenanta pripájať

Každému tenantovi okrem `default` sa sieťová poloha hostiteľa MSP nedôveruje. Pre webhooky a notifikačné kanály
tenanta (vrátane poštových serverov), export do SIEM, konektory riadenia portov (HTTP API a SNMP switche), importy z
cloudu, CMDB a skenerov, adresárové (LDAP) servery a koncové body AI DENIS odmieta spojenie s: loopbackom,
link-local (vrátane adresy cloudových metadát 169.254.169.254), nešpecifikovanými, multicast a broadcast adresami,
**vlastnými adresami hostiteľa DENIS** a súkromnými rozsahmi (RFC 1918, 100.64.0.0/10, IPv6 unique-local fc00::/7),
ak ich MSP pre toho tenanta nezaradí do zoznamu povolených cez `egress.allow`. Hostiteľské meno sa preloží a **každá**
adresa, na ktorú sa preloží, sa skontroluje, v čase spojenia a na adrese skutočne použitej (meno, ktoré druhýkrát
odpovie inak, sa na zakázanú adresu nedostane); meno, ktoré čiastočne ukazuje na zakázanú adresu, sa odmietne celé.
Tenant `default` je nezmenený.

Switche a firewally tenanta sú zvyčajne v súkromnej sieti zákazníka: zaraďte pre tenanta do zoznamu povolených
rozsah zákazníka (a nič širšie), napríklad `10.20.0.0/16`. Nedosiahnuteľný cieľ ukáže odmietnutie vo vlastnom
chybovom texte konektora alebo kanála.

## Presun zákazníka dnu alebo von

```bash
denis tenant export acme --to acme-2026-10-01.db
denis tenant import acme --from acme-2026-10-01.db --name "Acme"
```

`export` zapíše databázu tenanta ako samostatnú databázu DENIS: dá sa bezpečne spustiť, kým DENIS beží, otvoriť cez
`denis serve --db`, prevádzkovať ako vlastnú inštaláciu alebo importovať inde. `default` exportuje vlastnú databázu
inštalácie. `import` prinesie samostatnú databázu (`denis.db` inštalácie, zálohu, export inej inštalácie) ako nového
tenanta; zdrojový súbor sa nikdy nemení. Po importe sa všetci prihlásia znova (od 4.10.1); účty a heslá sú také, aké
boli pri vytvorení súboru, takže ich prejdite, ak sa odvtedy niektorý účet vypol alebo zmenil. Agentom importovaného
zákazníka treba prepísať existujúci token s predponou tenanta (`dat_<id>_…` namiesto `dat_…`): tokeny sa ukladajú ako
hash, takže to DENIS za vás urobiť nemôže.

**Odstránenie tenanta.** Najprv DENIS zastavte (kým beží, príkaz odmietne). `denis tenant delete acme --yes` odstráni registráciu (hostiteľské mená konzoly, limity,
členstvá operátorov) a premenuje databázový súbor tenanta na `acme.db.deleted`; ten súbor odstráňte sami, keď si
budete istí. Na inštalácii s PostgreSQL (`--database-url`, experimentálne) zruší schému a rolu tenanta so všetkým, čo
v nich je, natrvalo. `default` sa odstrániť nedá. Od 4.10.1 sa premenujú aj priečinky tenanta (jeho zálohy a zálohy
jeho agentov, na každom mieste pre zálohy), na `acme.deleted-<time>`; miesto, ktorého disk tam nie je, sa pomenuje a
jeho vyčistenie zostáva na vás. Odstránenie je v auditnom zázname inštalácie (`tenant.delete`; to, ktoré zlyhalo v
polovici, je `tenant.delete_failed`, 4.11.0).

Keď akcie vynucovania tenanta na jeho zariadeniach ešte platia (blokovania, karantény, porty), DENIS ich po odstránení
tenanta nikdy neuvoľní, preto sa príkaz od 4.10.1 zastaví a žiada, aby ste si vybrali:

* `denis tenant delete acme --yes --release-first`: príkaz každú akciu uvoľní, zariadenie spätne
  prečíta, znova spočíta, čo platí, a potom tenanta odstráni. Ak sa niektorá nedá uvoľniť (zariadenie, ktoré
  neodpovedá) alebo počet nie je nula, nič sa neodstráni a DENIS to po spustení skúsi znova.
* `denis tenant delete acme --yes --leave-actions-in-force`: odstráni tenanta a akcie nechá na zariadeniach natrvalo;
  vrátite ich tam ručne. Ich počet sa zapíše do auditného záznamu.

Ak tenant už nie je v zozname tenantov, ale jeho databázový súbor (na PostgreSQL: jeho schéma) tam stále je,
príkaz nevie spočítať jeho akcie a nič neodstráni. Skontrolujte jeho zariadenia a potom pridajte `--delete-uncounted` (4.10.1).

Najprv ich môžete uvoľniť aj v konzole tenanta. Uvoľnenie sa testovalo proti náhradám, nie týmto príkazom na skutočnom
zariadení (používa rovnakú cestu ako uvoľnenie časovanej akcie).

**Opätovné použitie id (4.10.1).** `denis tenant add` a `denis tenant import` odmietnu id, kým existujú súbory
skoršieho tenanta s týmto id, a pomenujú ich: nový zákazník nikdy neuvidí zálohy predchádzajúceho. Bežiaci DENIS,
ktorý ešte drží odstráneného tenanta, z neho nového neobsluhuje: konzola nového tenanta odpovedá `503
tenant_not_running` a jeho agenti dostávajú `503`, kým sa DENIS nereštartuje.

**Tenanti v PostgreSQL (experimentálne).** `denis tenant move-to-postgres --database-url ...` skopíruje riadiace
úložisko a súbory SQLite tenantov do databázy inštalácie, ktorá beží s `--database-url`, takže dvojica uzlov môže
prevádzkovať tých istých tenantov. Najprv DENIS zastavte; `--dry-run` ukáže, čo by sa stalo. Súbory SQLite ostanú
nedotknuté, každá tabuľka sa potom skontroluje a príkaz možno po prerušení spustiť znova. Pozri
[Vysokú dostupnosť](high-availability.md#riadiaca-schéma-a-schémy-tenantov-na-postgresql-44).

**Tajomstvá z inej inštalácie sa neprenášajú.** Zapečatené tajomstvá (prihlasovacie údaje konektorov, webhooky a heslá
kanálov, kľúče AI) sa dajú čítať iba kľúčom inštalácie, ktorá ich zapečatila. Pri importe sa tajomstvo, ktoré táto
inštalácia nevie prečítať, odstráni a uvedie ako „zadajte znova“ (Nastavenia ukazujú, čo chýba, rovnaké oznámenie ako
po obnovení zálohy) a auditný záznam `tenant.secrets.reentry_required` ich pomenúva. Nikdy to nezastaví import.
Tajomstvá, ktoré sa dešifrujú (export z tej istej inštalácie), sa ponechajú. Pri neskoršom spustení sa pre nesprávny
kľúč nič neodstráni: keď sa dátový kľúč tenanta súčasným `secrets.key` nedá otvoriť alebo ten súbor chýba, tenant sa
neotvorí (503) a jeho databáza zostane, ako je, kým sa správny kľúč nevráti (4.10.1).

**Databáza vie, ktorému tenantovi patrí.** Každá databáza tenanta nesie id tenanta (označí sa pri vytvorení alebo
importe tenanta; staršie databázy sa označia pri prvom otvorení). Súbor umiestnený do slotu iného tenanta (napríklad
obnovenie `acme.db` cez `globex.db`) sa odmietne s jasnou chybou a ten tenant sa vynechá, 503, namiesto toho, aby
obsluhoval údaje nesprávneho zákazníka.

## Účty operátorov MSP

Oddelene od vlastných používateľov každého tenanta je **operátor** technik, ktorý pracuje naprieč zákazníkmi bez
samostatného prihlásenia do každého:

```bash
denis operator add alex                  # prints a one-time password, shown once
denis operator grant alex acme editor    # role: viewer, editor or admin
denis operator revoke alex acme
denis operator disable alex              # ends their sessions; enable reverses it
denis operator reset-password alex
denis operator delete alex
```

Operátor sa prihlasuje na `/operator.html` na vlastnej konzole inštalácie, vidí tenantov, ku ktorým mu bol udelený
prístup, a pre každého počet zariadení, otvorené upozornenia, lokality a posledné hlásenie agenta a jedného otvorí,
aby v ňom pracoval s udelenou rolou. Operátor, ktorý má druhý faktor, vidí tieto čísla až po jeho preukázaní v tejto
relácii (4.10.1). Vlastný auditný záznam toho tenanta ho zapisuje ako `operator:<name>`, nie ako jedného z vlastných
používateľov tenanta; vlastná prihlasovacia politika tenanta (SSO, povinné 2FA) sa na neho nevzťahuje a vlastné
stránky účtu tenanta používať nemôže. Prístup sa znova kontroluje pri každej požiadavke, takže odvolanie alebo
vypnutie pôsobí hneď, nie až pri ďalšom prihlásení.

**Príkazy fungujú, kým DENIS beží (4.9.0).** Operátori, zákazníci MSP, tenanti, doména portálu a podpisový kľúč MSP
sa držia v riadiacom úložisku, v súbore `control.db` v dátovom adresári (s `--database-url` v schéme
`denis_control`). DENIS súbor vytvorí pri prvom spustení a každý príkaz `denis operator`, `denis tenant` a
`denis msp` zapisuje do toho istého súboru, takže bežiaci DENIS vidí zmenu pri ďalšej požiadavke: pridaný a
oprávnený operátor sa prihlási hneď, bez reštartu (overené testom, ktorý spustí DENIS a operátora pridá až potom).
Dajte príkazom dátový adresár bežiaceho DENIS (`--data-dir` alebo `DENIS_DATA_DIR`; bez neho `denis operator` a
`denis tenant` používajú aktuálny priečinok, `denis msp` priečinok z `--db`): keď ukazujú inam, príkaz zapíše
vlastný `control.db`, ktorý bežiaci DENIS nikdy nečíta. Do 4.8 inštalácia, ktorá pri spustení DENIS nemala
`control.db`, bežala na úložisku v pamäti a neskôr pridaný operátor bol odmietnutý (`invalid_credentials`) až do
reštartu. Pre 4.9.0 netreba nič presúvať: čo do súboru zapísal príkaz, sa prečíta pri prvom spustení a úložisko v
pamäti bolo pri každom spustení prázdne.

**Keď sa súbor nedá vytvoriť** (dátový adresár, do ktorého DENIS nesmie zapisovať, jeho oprávnenia), DENIS sa aj tak
spustí a konzola funguje, ale každá zmena riadiaceho úložiska sa odmietne namiesto toho, aby sa držala v pamäti do
ďalšieho reštartu: cesty správy MSP odpovedajú `503` s kódom `control_store_not_durable` a Stav zobrazí varovanie s
tým istým kódom, súborom a dôvodom. Dajte službe DENIS právo zapisovať do dátového adresára a reštartujte DENIS.
`control.db`, ktorý tam je, ale nedá sa otvoriť, zastaví spustenie, ako doteraz.

**Riadiace úložisko v zálohách (4.9.0).** Každá záloha vlastnej databázy inštalácie na SQLite nesie snímku
`control.db` (operátori a ich druhé faktory, vzdialení zákazníci, podpisové kľúče prepojení, tenanti a ich
hostiteľské mená, nastavenia MSP), vzatú konzistentne, zapečatené hodnoty stále zapečatené kľúčom `secrets.key`, bez
relácií a odovzdávacích kódov. Záloha tenanta, export tenanta a kópia posielaná MSP s `--backup-upstream` ju nikdy
nenesú: kópia u MSP obnovuje iba databázu a operátori a prepojenia zákazníkov sa vrátia z vlastnej miestnej zálohy
inštalácie; záloha importovaná ako tenant stratí riadiacu časť. Keď sa riadiace úložisko nedá vziať, záloha databázy
sa urobí aj tak, bez neho, a to sa povie v samotnej zálohe, v auditnom zázname a v Stave
(`backup_without_control_part`). `denis restore <backup>` (DENIS zastavený, spustené ako používateľ služby) najprv
skontroluje zálohu a jej riadiacu časť, potom obe dá na miesto a súbory, ktoré tam boli, ponechá ako
`*.before-restore-<time>`; záloha urobená pred 4.9.0 obnoví databázu a `control.db` nechá tak. Čo obnovenie riadiacej
časti vráti a čo vezme (medzitým odstránení operátori sú späť, medzitým spárovaní zákazníci sa musia párovať znova,
medzitým vytvorení tenanti už nie sú uvedení) a čo sa stane na kľúči inej inštalácie (autentifikačná aplikácia
operátora, ktorá sa neotvorí, odmieta kódy až do `denis operator reset-factors <name>`; kľúč prepojenia, ktorý sa
neotvorí, nič nepodpisuje), je v [Prevádzke](operations.md#zálohovanie-a-obnova). Na PostgreSQL je riadiace
úložisko schéma `denis_control` v databáze: záloha konzoly vypíše iba vlastnú schému úložiska a neobsahuje ho;
uchováva ho výpis pred aktualizáciou a vlastná záloha databázy (zdokumentované; neskúšané na skutočnom serveri
PostgreSQL).

**Druhý faktor (4.1).** Každý operátor si môže na stránke operátora zaregistrovať druhý faktor: autentifikačnú
aplikáciu (TOTP) alebo passkey, registrované a odstraňované iba s heslom (a s čerstvým preukázaním, keď už nejaký
faktor existuje). Je povinný, nie voliteľný, všade, kde sa operátor dostáva k zákazníkovi na diaľku: otvorenie
zákazníka MSP a každá požiadavka po ňom potrebujú zaregistrovaný faktor a preukázanie v aktuálnej relácii a nebezpečné
požiadavky preukázanie z posledných 10 minút. Zmena zoznamu zákazníkov MSP potrebuje faktor, čerstvé preukázanie a
heslo. Od 4.7.0 operátor, ktorý má faktor zaregistrovaný, ho preukáže v aktuálnej relácii aj pred prácou v tenantovi
tejto inštalácie (vrátane `default`). Od 4.10.1 si ho operátorská stránka žiada hneď po hesle: do preukázania neukáže
žiadneho zákazníka, tenanta ani číslo a každá iná požiadavka tej relácie sa odmietne (kód `stepup_required` na
vlastných cestách operátorskej stránky, `operator_stepup_required` v konzole tenanta).

**Vyžadovanie faktora.** `denis operator require-factor on` žiada od každého operátora druhý faktor, aj pre tenantov
tejto inštalácie: kto ho nemá, môže si ho iba nastaviť (`operator_second_factor_required`). Inštalácia, ktorej prvý
operátor vznikne s 4.10.1 alebo novšou, začína so zapnutým; existujúca zostáva, ako je, kým to nezapnete (hovorí to
karta Technici). Kým je to vypnuté, operátor bez faktora stále otvorí tenanta tejto inštalácie iba heslom, preto nech
si ho nastaví každý operátor. `off` to vráti a bez slova príkaz povie, čo je nastavené. Faktor sa dá nastaviť a
preukázať aj s vypnutou vzdialenou správou zákazníkov; potrebuje iba tajný kľúč inštalácie. Nastavenie prvého faktora
operátora sa ohlási na každom kanáli notifikácií, lebo dovtedy naň stačí samotné heslo.

`denis operator reset-factors <name>` odstráni faktory operátora a od 4.10.1 ho všade odhlási. Nesprávne kódy zamknú
reláciu, v ktorej boli zadané, a 25 nesprávnych zo všetkých relácií spolu zamkne ostatné relácie operátora (s
ohlásením: heslo možno niekto pozná), nikdy však tú, ktorá už faktor preukázala. Operátor má najviac 20 relácií;
ďalšie prihlásenie ukončí najstaršiu. Čo `denis operator` zmení zo shellu, je v auditnom zázname inštalácie ako zmena
urobená v konzole (`msp.technician.*`, `command line`). Časy preukázania sa držia iba v pamäti, takže reštart alebo
prepnutie žiada nové preukázanie. Pozri [Správu MSP](msp-management.md).

## Čo izolácia znamená v praxi

Každá cesta sa kontroluje proti prihlásenému tenantovi: žiadna odpoveď, export, záloha, notifikačný kanál ani
upozornenie nikdy neobsahuje údaje iného tenanta a požiadavka, ktorá uvádza id iného tenanta (zariadenie, agent,
používateľ), sa odmietne, akoby neexistovala. Obohacovacie údaje celej inštalácie (reverzné DNS, GeoIP) sú zdieľané
zámerne, pretože opisujú verejný internet, nie zákazníka.

## Známe obmedzenia

Izolácia *údajov* je zabudovaná do štruktúry (každý tenant má vlastnú databázu, používateľov, detektor, upozornenia a
konzolu a požiadavka sa kontroluje proti tenantovi jej hostiteľského mena). Izolácia *kapacity* a niektorých
prevádzkových ovládačov úplná nie je. Počítajte s približne desiatimi dôveryhodnými tenantmi na inštaláciu; viac
funguje, ale tieto obmedzenia sa začínajú prejavovať.

* **Tenant, ktorý sa nenačíta, nezastaví ostatných.** Ak sa databáza jedného tenanta nedá otvoriť (napríklad je
  poškodená, ostala na novšej schéme alebo patrí inému tenantovi), DENIS to zaloguje, spustí všetko ostatné a na
  hostiteľskom mene toho tenanta odpovedá 503, kým sa príčina neopraví a DENIS nereštartuje. Skontrolujte log po
  každom spustení a po každej aktualizácii. Automatická záloha urobená pred aktualizáciou pokrýva databázu
  **každého** tenanta a automatický návrat obnoví všetky (novšie súbory sa ponechajú vedľa nich), takže starý program
  nikdy nenarazí na databázu, ktorú odmietne.
* **Zdieľané obmedzovače.** Brána kontroly hesla (Argon2; najviac štyri kontroly naraz, jedno miesto vyhradené pre
  ľudí, ktorí sú už prihlásení) a tlmenie na nesprávne tokeny agentov (podľa zdrojovej
  adresy) sú zdieľané, takže prihlasovacia búrka alebo hádanie tokenov jedného tenanta môže spomaliť alebo
  zablokovať iného. Samotný príjem agentov má pre každého tenanta zámky spracovania, súbežnosť, rýchlosť požiadaviek a
  kvótu záloh (vyššie).
* **Jeden hlavný kľúč pre celú inštaláciu, jeden dátový kľúč na tenanta (4.4).** Zapečatené tajomstvá každého
  tenanta sú zašifrované jeho dátovým kľúčom, ktorý otvára jeden kľúč inštalácie (`secrets.key`), takže ktokoľvek,
  kto drží ten kľúč a databázu, stále môže čítať tajomstvá všetkých tenantov. Šifrový text skopírovaný z databázy
  jedného tenanta do databázy iného sa neotvorí (tenant je súčasťou toho, čo sa overuje). Dátový kľúč možno zmeniť
  pre každého tenanta a hlavný kľúč na požiadanie ([Správa kľúčov](key-management.md)). Inštalácie, ktoré ešte
  nespustili 4.4, majú stále jeden kľúč pre všetkých; prvé spustenie 4.4 ich presunie
  ([Bezpečnosť](security.md#povýšenie-formátu-tajomstiev-44)). Tenant importovaný z **inej inštalácie** prináša
  tajomstvá zapečatené jej kľúčom: prihlasovacie údaje konektorov sa odstránia a uvedú na opätovné zadanie a
  autentifikačné aplikácie (ktoré sa nikdy neodstraňujú: to by vyplo druhý krok) sa tu neotvoria, takže kódy tých
  ľudí sa odmietajú. Auditované oznámenie importu (`tenant.secrets.reentry_required`) uvádza oboje; každú uvedenú
  autentifikačnú aplikáciu resetujte (*Používatelia* alebo `denis user reset-mfa`), aby si ju človek nastavil znova.
* **Využitie disku je obmedzené iba čiastočne.** Zálohy agentov majú bajtovú kvótu na tenanta, vlastné zálohy tenanta
  majú obmedzený počet a neurobí sa záloha, po ktorej by zostalo voľných menej než 5 % disku (najviac 5 GiB); vlastný
  rast údajov tenanta obmedzujú jeho nastavenia retencie, nie strop veľkosti, takže jeden tenant môže zaplniť disk
  všetkým.
* **Nový tenant potrebuje reštart**, aby sa spustili jeho úlohy a konzola (tenanti sa načítavajú pri štarte DENIS).
  `denis tenant delete` odstráni tenanta (vyššie).
* **Zdieľané obohacovacie údaje.** Reverzné DNS a vyhľadávania GeoIP sú zámerne pre celú inštaláciu.
* **V e-mailoch nie je odkaz na konzolu tenanta.** `--public-url` je adresa tenanta `default`. Plánované e-mailové
  reporty tenanta a automatické oznámenia o vynucovaní neobsahujú odkaz na konzolu; oznámenie namiesto toho povie,
  kde akciu nájsť.
* **Vysoká dostupnosť s tenantmi je experimentálna (4.4).** S `--database-url` žijú tenanti v databáze (schéma a
  databázová rola pre každého) a oba uzly dvojice ich prevádzkujú; tenanti, ktorí sú ešte v súboroch SQLite, sa pri
  štarte odmietnu, kým ich `denis tenant move-to-postgres` neskopíruje. S mnohými tenantmi zatiaľ neodmerané. Pozri
  [Vysokú dostupnosť](high-availability.md#riadiaca-schéma-a-schémy-tenantov-na-postgresql-44).
* **Meno loopback odinakiaľ nevedie k žiadnemu tenantovi** (4.10.1): pri tenantoch patrí požiadavka, ktorej `Host` je
  `localhost` alebo adresa loopback, predvolenému tenantovi iba vtedy, keď prichádza zo samotného počítača (alebo
  DENIS počúva iba na loopbacku). Za zverejneným portom kontajnera prichádza požiadavka zo siete kontajnera a dostane
  404, ktorá to povie: spustite DENIS s `--allowed-host localhost` (`DENIS_ALLOWED_HOSTS`) a port zverejnite iba na
  `127.0.0.1`.
* **Účty, ktoré vytvoril technik, zostávajú** (4.10.1): účet, ktorý technik operátora vytvoril v konzole tenanta, sa
  neskončí, keď technik odíde. Stránka Používatelia ho označí („vytvoril technik, ktorý už odišiel“); rozhoduje
  správca tenanta. Účty vytvorené pred 4.10.1 značku nemajú (ich autora menuje auditný záznam).
* **Reverzné proxy musia prepúšťať hostiteľské meno** (`proxy_set_header Host $host;`). Proxy, ktoré prepíše
  hostiteľa na `127.0.0.1`, pošle premávku každého tenanta na predvolenú konzolu, kde prihlasovacie údaje nesedia
  (zlyhá zatvorene, ale nikto sa neprihlási).

## Zatiaľ nepostavené

* Jednotné prihlásenie a passkey vo vlastnej konzole tenanta.
* Konzola tenanta zobrazuje ovládače celej inštalácie ako „managed by the operator of this installation“, namiesto
  toho, aby ich úplne skryla.

* Tenanti na PostgreSQL sú postavení, ale **experimentálni** (4.4): pozri obmedzenie vyššie. Neurobené: meranie 10, 50
  a 100 tenantov a beh na spravovanej službe PostgreSQL. Na PostgreSQL sa nesľubuje žiadny počet tenantov na server.

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým tlačili na obrazovkách konzoly. Konzola ukazuje skrátenú verziu za malým tlačidlom (i)
za popisom, ktorý vysvetľuje; „Viac v dokumentácii“ v nej vedie sem.

* Riadok na lokalitu (počet zariadení, otvorené upozornenia, posledné hlásenie). Užitočné, keď spravujete viac než
  pár lokalít: MSP s viacerými zákazníkmi alebo jedna firma s viacerými pobočkami.
* Koľko nahratých záloh každého zákazníka si táto inštalácia ponecháva: najprv najnovšiu z každého dňa, potom ďalšie (4.10.1); čo je nad počet, sa odstráni automaticky. Dôležité iba, keď sem zákazníci posielajú zálohy.

<!-- source-sha256: 06dc3c4fe1def62abd29c6267f03325951e8c8cb79858a37d12a60e282a145be -->
