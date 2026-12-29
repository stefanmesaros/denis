# Bezpečnostné nástroje, ktoré môžu upozorniť na DENIS

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/security-tools.md).*

DENIS nachádza zariadenia počúvaním a, ak mu to nezakážete, aj pýtaním sa. Pýtanie vyzerá pre systém detekcie alebo
prevencie prienikov (IDS/IPS), produkt na ochranu koncových bodov (EDR/antivírus so sieťovým modulom) alebo firewall
s prevenciou hrozieb ako prvý krok útoku: jeden stroj kontaktuje veľa adries a veľa portov. Ak taký nástroj beží na
serveri DENIS alebo stojí medzi ním a zariadeniami, môže o DENIS vyvolať upozornenie „sken portov“ alebo „ARP“. Táto stránka hovorí, čo zisťovanie posiela zariadeniam vo vašej sieti, a menuje, čo ešte DENIS posiela, aby ste upozornenie rozpoznali, zámerne ho povolili alebo ho obmedzili.

## Čo DENIS posiela

Všetko v tabuľke sa posiela iba zo servera DENIS. Prechody idú na hostiteľov vo **vlastnej podsieti hlavného
rozhrania** (zariadenia videné na zrkadlovom porte alebo v inej sledovanej sieti sa nikdy neprechádzajú). Jedinou
výnimkou je jedno známe zariadenie, ktoré sa na požiadanie skenuje znova (**Skenovať znova**, potvrdenie opravy,
opätovná kontrola rizika, overenie úlohy): skenujú sa jeho porty a keď neodpovie, pingne sa, nech je kdekoľvek, ako
to dovolia prepínače skenu portov a pingu jeho siete, a nikdy, keď je priemyselné. Nič z toho sa neposiela s `--passive-only` ani v profile OT, ak nie je zadané `--active`.

| Čo | Kedy | Podrobnosti |
|---|---|---|
| ARP sweep | každých 300 s (`--sweep-interval`, najmenej 30 s) | ARP „who-has“ na každú adresu podsiete (do 1 022 hostiteľov, /22; z väčšej siete len vlastná /24, v ktorej je DENIS), dva prechody, s odstupom 2 ms (50 ms v profile OT) |
| Ping (ICMP echo) | pri každom prechode, ak ping nie je vypnutý | jedna echo požiadavka na každého hostiteľa, ktorý odpovedal na ARP sweep, časový limit 800 ms |
| Sken TCP portov | na hostiteľa najviac raz za 1 800 s (`--rescan-interval`) a na každého hostiteľa, keď niekto stlačí **Skenovať teraz** (`POST /api/scan`); nikdy, kým je sken portov vypnutý | obyčajné TCP spojenie (celý handshake, žiadny polootvorený SYN sken) na každý z 81 bežných portov (zoznam v `SCAN_PORTS`, `src/fingerprint.rs`), najviac 64 spojení naraz, časový limit 800 ms na každé |
| Čítanie bannerov | po skene portov, na portoch zistených ako otvorené (teda nikdy, kým je sken portov vypnutý) | jedno spojenie na každý z portov 21, 22, 25, 80, 8000, 8080 a 8888, ktoré sú otvorené (prečíta sa uvítanie alebo hlavička HTTP); aj porty 23, 445, 1433 a 3306 (Telnet, SMB, MSSQL, MySQL/MariaDB), ak nie je `--no-extended-banners`. SMB a MSSQL posielajú krátke pevné vyjednávanie (nič sa neoveruje) |
| Sonda certifikátu a webovej stránky | **predvolene vypnutá**; po zapnutí každých 24 h alebo 7 dní | TLS handshaky (plus dve krátke kontroly, či server stále prijíma staré verzie TLS alebo slabé šifry, a jedna navyše, keď sa neprečítal žiadny certifikát) a jedno `GET /` na portoch, ktoré sken portov už zistil ako otvorené; najviac 8 zariadení naraz |
| IPv6 discovery | iba s `--ipv6` | jedna all-nodes echo požiadavka a najviac 1 024 odstupovaných Neighbor Solicitations na prechod, iba link-local |

**Viac posiela len to, čo nastavíte vy**, aj s `--passive-only`: čítanie switchov, ktoré ste pridali (SNMP, UDP 161), [kontroly služieb](service-checks.md) a test stability spojenia a požiadavky na firewally, kontroléry a cloudové služby, ktoré ste pripojili. Každá ide len na adresu, ktorú ste zadali.

Nie je tu žiadne zneužitie, hádanie hesiel ani sondovanie zraniteľností. „Zraniteľnosti“ v DENIS vznikajú
porovnaním bannerov a portov, ktoré už prečítal, s jeho vlastnými údajmi, alebo importom výsledkov skenera; ani
jedno neposiela zariadeniam nič navyše.

Priemyselné zariadenia (OT) sa v žiadnom profile nikdy nepingujú, neskenujú ani z nich nečítajú bannery. Zariadenie
sa počíta ako priemyselné, keď ho tak DENIS identifikoval alebo keď mu správca v registri nastavil priemyselný typ
(od 4.6.2; zariadenie videné iba vzdialeným agentom je chránené tým, čo agent identifikuje).

## Prečo môže bezpečnostný nástroj reagovať

* **Sken portov.** Funkcia detekcie skenovania počíta, koľko rôznych portov (alebo hostiteľov) sa jeden zdroj
  dotkne v krátkom čase. Server DENIS, ktorý sa pri jednom prechode pripája na 81 portov na každom z mnohých
  hostiteľov, tieto prahy zámerne prekračuje. Keďže DENIS dokončí handshake a potom číta alebo zatvorí spojenie,
  vyzerá to ako connect sken.
* **ARP.** ARP požiadavka na každú adresu podsiete z jedného hostiteľa vyzerá nástrojom, ktoré ju sledujú, ako ARP
  prieskum.
* **Ping sweep.** Echo požiadavky na veľa hostiteľov po sebe sú klasický vzor prechodu.
* **Sondy bannerov a TLS.** Krátke spojenie, ktoré pošle pevnú správu a zatvorí sa, sa môže zhodovať so signatúrami
  skenerov pre SMB, MSSQL alebo kontroly verzie TLS.

Typickými príkladmi sú produkty na ochranu koncových bodov na samotnom serveri DENIS (správa „network threat
blocked: port scanning attack“), IPS na firewalle medzi serverom DENIS a VLAN, sieťové detekčné systémy, ktoré
sledujú zrkadlový port, a cloudom spravovaná detekcia koncových bodov. Názvy produktov sa líšia; príčina je rovnaká.

## Čo robiť

1. **Potvrďte zdroj.** Upozornenie uvádza ako útočníka adresu servera DENIS. Ak áno, je to DENIS, ktorý robí to, na
   čo je nastavený. Ak je zdrojom akákoľvek iná adresa, berte to ako skutočné zistenie a na základe tejto stránky ho
   nezamietajte.
2. **Povoľte server DENIS iba pre tú detekciu.** V bezpečnostnom nástroji pridajte adresu servera DENIS do
   vylúčenia alebo zoznamu povolených pre detekcie skenu portov, ARP sweepu a ping sweepu (názvy sa medzi produktmi
   líšia: dôveryhodné adresy, výnimky IDS, vylúčenia z detekcie skenovania). Uprednostnite pravidlo, ktoré menuje
   jednu adresu a jednu detekciu. Bezpečnostný nástroj **nevypínajte** a nevylučujte celú podsieť.
3. **Povedzte bezpečnostnému tímu**, že server DENIS je autorizovaný skener, aby sa neskoršie upozornenie z iného
   zdroja spolu s ním neodmávlo.
4. **Obmedzte, čo sa posiela**, ak povolenie nie je možné, pozri nižšie.

## Ako obmedziť sondovanie

Prepínače sú voľby `denis run` a `denis agent`
([Nasadenie](deployment.md#prepínače-denis-run-a-denis-agent)); prvé dve sú jediné, ktoré prevádzku zastavia úplne.
Sken portov a ping sa dajú vypnúť aj v konzole, pre každú sieť alebo pre jednu
(pozri [Prepínače skenu portov a pingu](#prepínače-skenu-portov-a-pingu) nižšie).

| Cieľ | Ako |
|---|---|
| Neposielať vôbec nič | `--passive-only`. DENIS potom iba počúva: ARP, DHCP, mDNS, SSDP, LLDP/CDP a podobne. V inventári potom chýbajú zariadenia, ktoré sa nikdy neohlásia, zoznamy portov, bannery a sonda certifikátov |
| Iba počúvať v priemyselnej alebo citlivej sieti | `--profile ot` (žiadny sweep, ping, sken portov ani čítanie bannerov). `--active` pridá späť pomalý, odstupovaný ARP sweep |
| Neposielať nič, z konzoly | Nastavenia → Zachytávanie → Aktívne sondovanie, **ARP sweep** vypnuté (4.4; rovnaké robí *Nie, iba počúvať* v rýchlom štarte). Ping, sken portov a sonda certifikátov a webových stránok nasledujú sweep, takže sa zastavia tiež. Zariadenia sa potom objavia, keď komunikujú. Prejaví sa od ďalšieho prechodu, bez reštartu |
| Zastaviť sken portov, ARP sweep a ping ponechať | Nastavenia → Zachytávanie → Aktívne sondovanie, **Sken portov** vypnutý, alebo `--no-port-scan`. S ním sa zastaví čítanie bannerov. Zoznamy portov a bannery sa potom už neobnovujú |
| Zastaviť ping, ARP sweep ponechať | **Ping** vypnutý na tom istom mieste alebo `--no-ping` |
| Zastaviť jedno z nich iba pre jednu sieť | Nastavenia → Zachytávanie → Sledované siete, **Sondovanie…** pri tej sieti: sken portov a ping každé *ako globálne nastavenie*, *zapnuté* alebo *vypnuté* |
| Niektoré rozsahy nikdy nesondovať | `--exclude 10.20.0.0/24` (opakovateľné). Hostitelia tam sa stále sledujú pasívne |
| Sondovať menej často | `--sweep-interval` (sekundy medzi prechodmi, najmenej 30) a `--rescan-interval` (najmenej sekúnd medzi skenmi portov jedného hostiteľa). Ich zvýšenie napríklad na 3600 a 86400 zníži počet upozornení, nie ich povahu |
| Preskočiť čítanie bannerov Telnet, MySQL/MariaDB, SMB a MSSQL | `--no-extended-banners` |
| Nechať sondu certifikátov a webových stránok vypnutú | je vypnutá, ak ju správca nezapne (Nastavenia → Zachytávanie → Certifikáty a webové stránky) |
| Vyhnúť sa prevádzke IPv6 discovery | nezapínajte `--ipv6` (predvolené) |
| Vyhnúť sa ručným úplným skenom | nestláčajte **Skenovať teraz**; vynúti sken portov každého hostiteľa bez ohľadu na interval opätovného skenu |

Pri službe systemd dajte prepínače do argumentov služby alebo do `/etc/denis/env`, ako je opísané v
[Nasadení](deployment.md). Prepínače nastavujú počiatočné hodnoty; uplatňujú sa pri štarte DENIS.

### Prepínače skenu portov a pingu

Úplne nová inštalácia 4.4 alebo novšej začína s **vypnutým skenom portov**: rýchly štart sa najprv opýta a kontrola portov je zapnutá, iba ak ju správca zaškrtne. ARP a ping sú zapnuté od začiatku. Inštalácia, ktorá existovala predtým, sa nemení.

Dva prepínače, každý predvolene zapnutý (inštalácia, ktorá ich nikdy nemení, posiela presne to, čo posielala pred
4.2):

* **Sken portov**: TCP connect sken 81 portov, podľa plánu, pri **Skenovať teraz** a keď sa jedno zariadenie skenuje
  znova (**Skenovať znova**, potvrdenie opravy, opätovná kontrola rizika, overenie úlohy; zariadenie s vypnutým
  skenom portov sa namiesto toho nahlási ako vylúčené zo sondovania). Čítanie bannerov je jeho súčasťou: pripája sa
  iba na porty, ktoré sken práve zistil ako otvorené.
* **Ping**: ICMP echo požiadavka na každého hostiteľa, ktorý odpovedal na ARP sweep, a ping, ktorý jedno zariadenie
  dostane, keď neodpovie na svoj opätovný sken. S `--ipv6` sa prepínačom riadia aj IPv6 echo požiadavky: idú iba,
  kým je globálny prepínač pingu zapnutý, nikdy na zariadenie, ktorého IPv4 adresa má pre svoju sieť ping vypnutý, a
  IPv6 all-nodes echo sa neposiela, kým má ping vypnutý ktorákoľvek sledovaná sieť.

Jedno zariadenie sa nikdy neskenuje znova, kým živý inventár drží na jeho adrese priemyselné zariadenie alebo kým si
tú adresu nárokujú dve VLAN, nech požiadavka hovorí čokoľvek (rovnaké pravidlo ako pri prechode).

Odkiaľ pochádza hodnota pre hostiteľa, pre každý prepínač:

1. **Vlastné nastavenie siete.** V Nastavenia → Zachytávanie → Sledované siete má každá IPv4 sieť **Sondovanie…**:
   sken portov a ping každé *ako globálne nastavenie* (predvolené), *zapnuté* alebo *vypnuté*. Pri prekrývajúcich sa
   sieťach rozhoduje tá najšpecifickejšia, ktorá má vlastnú hodnotu. Prechody pokrývajú iba vlastnú podsieť hlavného
   rozhrania (iba jej vlastnú /24, keď má viac ako 1022 adries); pri zvyšku tabuľka hovorí „neprechádza sa“ alebo
   „čiastočne prechádzaná“. Nastavenie siete tam stále platí pre jedno zariadenie, ktoré sa skenuje znova. Nastavenie
   siete zanikne, keď sa sieť už nesleduje (odstránená v Nastaveniach, alebo zmizla z rozhraní a príkazového
   riadka), takže sa samo nevráti, keď sa sieť neskôr znova začne sledovať.
2. **Nastavenie konzoly** (Nastavenia → Zachytávanie → Aktívne sondovanie), keď ho správca už raz uložil.
3. **Štartovací prepínač**, `--no-port-scan` alebo `--no-ping`, inak zapnuté.

Pri `denis run` je prepínač iba počiatočná hodnota: keď konzola uloží voľbu, vyhráva konzola (neskorší reštart s
iným prepínačom ju nezmení). **Použiť hodnoty zo štartovacieho príkazu** pod Aktívnym sondovaním vymaže uloženú
voľbu, takže znova platí prepínač (`PUT /api/interfaces/probing` s `"default"`). Pri `denis agent`, ktorý vlastnú
konzolu nemá, je prepínač jediný ovládač: voľba alebo nastavenie siete, ktoré v tom istom dátovom adresári uložil
skorší `denis run`, sa ignoruje. `--passive-only` (a profil OT bez `--active`) zastaví všetko, nech prepínače
hovoria čokoľvek. Zmeny platia od ďalšieho prechodu (už bežiaci prechod sa dokončí tak, ako začal), bez reštartu, a
zapisujú sa do auditného záznamu so starou aj novou hodnotou. Meniť ich smú iba správcovia; ako prepínač
východ–západ nežiadajú heslo (pridanie alebo odstránenie sledovanej siete ho žiada).

Uložené nastavenie, ktoré sa nedá prečítať (poškodená hodnota, chyba databázy), nikdy nezapne sondovanie späť: sken
portov a ping sú potom vypnuté všade, kde by to nastavenie rozhodovalo (nastavenie siete, ktorej sieť je stále
známa, sa pre tú sieť počíta ako vypnuté; globálna voľba alebo zoznam, ktorý sa vôbec nedá prečítať, vypne obe
všade, alebo, kým DENIS beží, ponechá hodnoty, ktoré už platia). Log a stránka Stav to hovoria, kým sa nastavenie
neuloží znova.

### Ďalšie sondy, ktoré sa riadia prepínačmi

**Sonda certifikátov a webových stránok** (vlastný voliteľný prepínač, Nastavenia → Zachytávanie → Certifikáty a
webové stránky) poslúcha prepínač skenu portov: nepripája sa na hostiteľa v sieti, ktorej sken portov je vypnutý.
Pri vypnutom ARP sweepe sa nepripája na nič (4.10.1).
**Test stability pripojenia** neposiela pingy, keď je ping vypnutý pre sieť jeho cieľa (brána alebo verejný
resolver), s `--passive-only` alebo na konzole, ktorá sama nezachytáva (prehliadač, alebo konzola tenanta napájaná
agentmi); test potom hlási prázdny úsek WAN a hodnotí iba úsek prehliadača.

### Čo prepínače nepokrývajú

* **IPv6 Neighbor Solicitations** IPv6 discovery (`--ipv6`) patria k prechodu, ako ARP sweep, a stále sa posielajú,
  kým je ping vypnutý; zastaví sa iba IPv6 all-nodes echo. Pozri IPv6 discovery.

### Čo sa nedá vypnúť samostatne

* ARP sweep sa vypína ako celok (**ARP sweep** v Nastavenia → Zachytávanie, alebo `--passive-only`, alebo profil OT): neexistuje nastavenie, ktoré by ponechalo ping a sken portov, ale vynechalo sweep, pretože pracujú na hostiteľoch, ktorých sweep našiel. Opätovný sken, o ktorý požiadate (**Skenovať znova**, potvrdenie opravy), sa aj tak pošle.
* Zoznam skenovaných portov, limit spojení (64 naraz) a časový limit (800 ms) sú pevne v programe.
* Odstup ARP sweepu je pevný (2 ms, alebo 50 ms v profile OT) a nedá sa meniť.
* Čítanie bannerov vždy zapnutých druhov (SSH, FTP, SMTP a HTTP) sa nedá samostatne vypnúť, kým je sken portov
  zapnutý; dajú sa iba štyri rozšírené druhy. Vypnutie skenu portov zastaví všetky.
* `--passive-only`, `--exclude`, intervaly a `--no-extended-banners` sú štartovacie voľby, nie nastavenia konzoly.

## Zariadenia s viacerými MAC adresami

Druhý typ upozornenia nemá s vlastnou prevádzkou DENIS nič spoločné. Prístupový bod, mesh uzol, smerovač alebo
switch má často niekoľko hardvérových adries: jednu pre káblový port a jednu na rádio, líšiace sa v poslednej
číslici či dvoch. Keď zariadenie odpovedá za tú istú IP adresu z jednej z nich a potom z inej, nástroj, ktorý sleduje
ARP, vidí, že IP adresa mení majiteľa, čo tiež vyzerá ako otrávenie ARP cache alebo falšovanie MAC. Takéto
upozornenie o prístupovom bode je zvyčajne falošný poplach, ktorý spôsobuje prístupový bod, nie DENIS ani nič v
sieti.

DENIS sleduje to isté (pravidlo `arp_conflict`) a vie také zariadenie ukázať ako **jedno zariadenie** s viacerými
rozhraniami: keď zariadenie hlási vlastné adresy (napríklad cez SNMP alebo konektor), alebo keď správca riadky
prepojí ručne. Pozri „one device per physical box“ v [API](api.md) a [Koncepty](concepts.md). Otvorený
ARP konflikt pozastaví automatické prepájanie, kým sa nevyrieši. Ak chcete utíšiť iný nástroj, použite jeho vlastnú
výnimku pre adresy toho prístupového bodu; najprv skontrolujte, či obe hardvérové adresy naozaj patria tomu istému
prístupovému bodu, napríklad na jeho štítku alebo stránke správy.

## Pozri aj

[Rýchly štart](quickstart.md) · [Nasadenie](deployment.md) · [Sprievodca OT](ot-guide.md) · [Koncepty](concepts.md) ·
[Riešenie problémov](troubleshooting.md)

<!-- source-sha256: 13b7ba15997408e650df7d8d152b27158b23cb850e5c9f9e8f89959d206d5ff9 -->
