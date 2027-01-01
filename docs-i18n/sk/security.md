# Bezpečnosť

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/security.md).*

DENIS je bezpečnostný softvér, takže na jeho vlastnej bezpečnosti záleží. Táto stránka hovorí, čo chráni, ako a – čo je
rovnako dôležité – čo **nerobí**, aby ste ho mohli posúdiť úprimne.

## Model hrozieb

| Aktívum | Hrozba | Opatrenia |
|---|---|---|
| Zoznam zariadení a upozornenia | neoprávnené čítanie alebo zmena | prihlásenie, roly, auditný záznam, predvolene len loopback |
| Používateľské účty | hádanie hesiel, krádež databázy, záplavy prihlásení | hashe Argon2id, zablokovanie s narastajúcim odstupom na účet aj adresu, limity na adresu, strop súbežných kontrol hesla ([podrobnosti](#limity-prihlásenia-a-zablokovanie)), žiadne predvolené prihlasovacie údaje, vynútená zmena pri prvom prihlásení |
| Relácie | krádež, fixácia, podvrhnutie požiadaviek medzi stránkami (CSRF), cookie tossing | 256-bitové náhodné tokeny (ukladá sa len ich SHA-256), cookie HttpOnly + SameSite=Strict, za TLS cookie `__Host-` ([podrobnosti](#session-cookie-4100)), vypršanie pri nečinnosti aj absolútne, CSRF kontrola vlastnou hlavičkou pri zmenách stavu, overenie `Host` proti DNS rebinding, kým konzola počúva na loopbacku |
| Kanál agentov | vydávanie sa, injekcia | jeden token na agenta viazaný na jeho id, odvolateľný, uložený ako hash, obmedzovaný pri zlyhaniach, limity veľkosti, kontrola vstupu, časové a počtové limity na hlásenie ([podrobnosti](#čo-master-prijíma-od-agenta)) |
| Proces kolektora | škodlivé sieťové rámce | každý parser kontroluje hranice a je fuzz testovaný (ciele sú vymenované v [Vykonaných overeniach](#vykonané-overenia)), dekodéry protokolov overujú podpisy, reťazce zo siete sa sanitizujú, pamäť je všade ohraničená; pád vnútri parsera paketov sa obmedzí na daný paket, započíta sa a ukáže sa na stránke Stav |
| Prehliadače používateľov | uložené XSS cez názvy zariadení | rozhranie stavia DOM len cez `textContent` (nikdy z HTML reťazcov), prísna Content-Security-Policy (`default-src 'self'`), escapovaný HTML/CSV výstup, neutralizované vkladanie vzorcov do CSV |
| Čo číta asistent AI (MCP, experimentálny, predvolene vypnutý) | model navedený skrytým textom v názvoch zariadení; uniknutý token asistenta; čítanie mimo lokalít tokenu | token len s `mcp:read`, rola čitateľ, najviac 90 dní, inde odmietnutý; pätnásť nástrojov len na čítanie nad existujúcimi čítaniami, orezaných na zoznamy povolených polí; pozorovaný text sa vyčistí a skryje, keď vyzerá ako pokyn; každé volanie je riadok v hashom zreťazenom zázname volaní skôr, než sa odošle odpoveď ([podrobnosti](#asistenti-ai-mcp-experimentálny)) |
| Riadky logov zo zariadení (vstup syslog, experimentálny, predvolene vypnutý) | podvrhnutý riadok z uvedenej siete (UDP nemá prihlásenie); nepriateľský text v riadku; záplava; riadok považovaný za niečo, čo videl DENIS | len uvedení odosielatelia, kontrolovaní skôr, než sa riadok parsuje alebo začne TLS handshake; k dispozícii TCP a TLS, TLS s voliteľnými klientskymi certifikátmi; riadok sa ukladá ako *nahlásený*, nikdy sa nezapisuje do zoznamu zariadení a nikdy nie je zdrojom automatickej akcie; text vyčistený, redigovaný, ohraničený a vykreslený ako text; rozpočty na odosielateľa aj celkové a ohraničený front ([podrobnosti](#vstup-syslog-experimentálny)) |
| Hostiteľ | oprávnenia | beží bez privilégií len s `CAP_NET_RAW`/`CAP_NET_ADMIN`; nikdy nespúšťa nič prijaté zo siete |

**Žiadne zadné vrátka už z návrhu:** neexistujú žiadne zabudované prihlasovacie údaje, žiadny servisný účet ani telemetria.
Prvé heslo administrátora je náhodné, zapíše sa raz do súboru v dátovom priečinku, ktorý vie čítať len servisný účet
(nikdy do logu), a treba ho zmeniť pri prvom prihlásení.

**Odchádzajúce spojenia.** Okrem tých, ktoré nastavíte sami (kanály notifikácií, exporty, URL mastera, importy z
CMDB/cloudu, poskytovateľ AI), predvolená inštalácia sama robí päť druhov odchádzajúcich požiadaviek. Prvé štyri nenesú
nič o vašej sieti; piata, vyhľadávanie mien vonkajších adries, nesie jednu vyhľadávanú adresu. Každý sa dá vypnúť. DENIS
nemá hlásenie o používaní: žiadny z nich nikomu nehovorí, ako ho používate.

| Čo | Kam | Ako často | Vypnete |
|---|---|---|---|
| kontrola aktualizácií | `api.github.com` | každých 6 hodín (so zapnutými automatickými bezpečnostnými aktualizáciami aj zoznam vydaní, keď najnovšie vydanie začína nový vedľajší rad, a stiahnutie vhodného vydania) | `--no-update-check` / `DENIS_NO_UPDATE_CHECK=1` (samotnú automatickú inštaláciu: *Nastavenia → Systém → Aktualizácie*) |
| kontrola aktualizácií, náhradná cesta | `usedenis.com`, len keď GitHub nie je dostupný; vidí vašu adresu a požadovanú verziu, nič iné | s kontrolou aktualizácií, len kým GitHub zlyháva | *Nastavenia → Systém → Aktualizácie → Ak GitHub nie je dostupný, skúsiť usedenis.com* (predvolene zapnuté), alebo `--no-update-check` |
| databáza GeoIP (DB-IP Lite) | `db-ip.com` | mesačne | *Nastavenia → Zachytávanie → Sieťová inteligencia* (vypnutá automatická aktualizácia alebo vlastný súbor MMDB) |
| dátumy konca podpory | `endoflife.date` | týždenne | *Nastavenia → Dáta → Verzie softvéru* |
| známe zneužívané zraniteľnosti a súbor všetkých skóre EPSS (má vlastný prepínač) | `www.cisa.gov`, `services.nvd.nist.gov`; súbor organizácie FIRST z `epss.empiricalsecurity.com` | denne; týždenne alebo mesačne tam, kde je to tak nastavené (nastavenia uložené pred 4.11.0 si interval ponechajú) | *Nastavenia → Dáta → Verzie softvéru* |
| vyhľadávanie mien vonkajších adries (reverzné DNS) | resolver, ktorý nastavíte (predvolene `1.1.1.1`); dozvie sa vyhľadávanú adresu | keď zariadenie komunikuje s verejnou adresou, ktorá ešte nebola vyhľadaná, a každých 5 minút pre najpoužívanejšie verejné adresy poslednej hodiny, ktorých odpoveď v cache už nie je čerstvá (najviac 500) | *Nastavenia → Zachytávanie → Sieťová inteligencia* (vypnuté alebo vlastný resolver) |

Stránka Stav sa tiež pýta vlastného resolvera tohto počítača na `example.com`, najviac raz za 5 minút, aby zistila, či
funguje preklad mien. S `--passive-only` alebo `--no-capture` to nerobí (od 4.10.1).

Šesť ďalších je **voliteľných** (opt-in), predvolene vypnutých, nie predvolene zapnutých ako päť vyššie: blokovacie zoznamy,
proti ktorým `threat_list_match` kontroluje kontaktované adresy — **abuse.ch Feodo Tracker**, **ThreatFox** a **URLhaus**,
**Spamhaus DROP** a **ASN-DROP** a **zoznam výstupných uzlov projektu Tor** — každý sa zapína a plánuje
(denne/týždenne/mesačne) samostatne v *Nastavenia → Dáta → Zdroje zoznamov hrozieb*
([podrobnosti](detection-rules.md#threat_list_match-kontakt-so-známou-škodlivou-adresou-potrebuje---flows-a-zoznam-hrozieb)).
Každé stiahnutie je obyčajný GET verejného súboru vydavateľa (ThreatFox a URLhaus sú od 4.4 volania API s vaším bezplatným
abuse.ch Auth-Key); nič o vašej sieti sa neposiela (čísla AS z ASN-DROP sa na siete prekladajú offline, lokálnou databázou
GeoIP). ThreatFox (jeho adresy aj doménové indikátory) a URLhaus nesú váš bezplatný abuse.ch Auth-Key, zadaný v
*Nastavenia → Dáta → Zdroje zoznamov hrozieb* a uložený zašifrovaný, alebo `DENIS_ABUSECH_AUTH_KEY` ako náhradu,
posielaný len na `threatfox-api.abuse.ch` a `urlhaus-api.abuse.ch` cez HTTPS, nikdy po presmerovaní), a doménové
indikátory ThreatFox a URLhaus sa porovnávajú lokálne s názvami, ktoré zariadenia vyhľadávajú (`dns_threat_domain`); žiadny
názov, ktorý zariadenie vyhľadáva, nikdy neopustí vašu sieť. Od 4.3 sa zásah len na zozname výstupných uzlov Tor hlási
vlastným pravidlom politiky, `anonymizer_contact` (stredné), nie ako `threat_list_match`. Zapnutie ktoréhokoľvek z nich je
jediná zámerná výnimka z pravidla „nič sa nesťahuje, ak o to nepožiadate“ — nie tichá predvolená hodnota.

## Čo DENIS nechráni (majte na pamäti)

* **HTTPS je predvolene zapnuté** pre konzolu aj pre port agentov: certifikát, ktorý DENIS vygeneruje (z vlastnej lokálnej
  autority; obnovuje sa automaticky), alebo váš vlastný, vymeniteľný v konzole bez reštartu. Prehliadače na vygenerovaný
  upozorňujú, kým CA nie je dôveryhodná (pozri
  [Nasadenie](deployment.md#bezpečný-prístup-k-rozhraniu-https-je-predvolene-zapnuté)).
  `--no-tls` (obyčajné HTTP) existuje pre reverzný proxy alebo SSH tunel a nikdy by nemal smerovať do siete. Kľúč
  vygenerovanej CA a kľúč servera sú uložené vedľa databázy, čitateľné len pre používateľa DENIS: chráňte priečinok aj
  jeho zálohy. Agenti pripínajú CA mastera cez `--master-ca`; možnosť preskočiť kontroly certifikátu neexistuje.
* **Postkvantová výmena kľúčov (4.11.0).** Agenti, spojenie MSP a konzola si dohadujú kľúče cez **X25519MLKEM768**
  (TLS 1.3): klasické X25519 a ML-KEM-768 (FIPS 203) spolu, takže zaznamenané spojenie ostane zatvorené, kým nie sú
  prelomené obe. DENIS ju ponúka ako prvú, aj pri vlastných sťahovaniach; prehliadač, ktorý ju pozná, ju použije.
  Klasické ostávajú: spojenia so sieťovými prvkami (konektory, SNMP, sondy), posielanie pošty a čítanie adresára
  (LDAP) a programy staršie než 4.11.0 na ktorejkoľvek strane. Niektoré firewally väčšiu prvú správu zahodia; keď sa
  nič nevráti, DENIS to skúsi znova s klasickou výmenou, na deň si to pre tento cieľ zapamätá a povie to: stránka
  *Lokality* pri každom agentovi, stránky MSP pri každom zákazníkovi a pri spojení, *Nastavenia, Systém* pri vašom
  prehliadači a Stav. Certifikát, ktorý sa nedá overiť, nikdy nevedie k novému pokusu. PostgreSQL, export do SIEM a
  jednotné prihlásenie robia to isté (riadok v logu povie, kedy sa vrátili ku klasickej výmene). Certifikáty a podpisy
  vnútri TLS sú všade ešte klasické (zo záznamu ich nikto nemôže dodatočne sfalšovať).
* **Kanál agent–master je šifrovaný** (TLS 1.2/1.3; 4.11.0 tam TLS 1.2 počíta a ukazuje ho v Stave, neskoršia verzia
  ho odmietne) a predvolene autentifikovaný oboma smermi: agent overuje certifikát
  mastera proti CA, ktorú mu dáte (`--master-ca`; kontrolu nemožno preskočiť), a master prijíma len vlastný bearer token
  agenta. Agent **odmietne obyčajnú adresu mastera `http://`**, pokiaľ nejde o tento počítač alebo nezadáte
  `--allow-plain-http` pre VPN alebo tunel, ktorému dôverujete: inak by token a všetko, čo agent videl, putovalo sieťou
  čitateľné. Ak master beží s `--no-tls` (za TLS proxy), nasmerujte agenta na adresu `https://` proxy. Čo chránené nie je:
  token agenta je zdieľané tajomstvo, nie klientsky certifikát, preto ho strážte ako heslo (dá sa odvolať pre každého
  agenta v časti *Lokality*).
* Na prihlásenie sú podporované **passkeys** (WebAuthn) a **jednorazové kódy z autentifikačnej aplikácie** (TOTP)
  (nižšie). **Jednotné prihlásenie** cez OpenID Connect existuje (*Nastavenia → Prihlasovanie a zabezpečenie → Jednotné
  prihlásenie*), ale zatiaľ nebolo vyskúšané proti skutočnému poskytovateľovi identity — konkrétnou medzerou je overenie
  podpisu ID tokenu od začiatku do konca. Skôr než sa naň spoľahnete, nastavte ho proti jednému skutočnému poskytovateľovi
  (napríklad kontajner Keycloak alebo bezplatný Google Cloud OAuth klient) a potvrďte úplné prihlásenie od začiatku do
  konca; pozri [Čo pri jednotnom prihlásení nebolo overené](#čo-pri-jednotnom-prihlásení-nebolo-overené). SAML
  podporované nie je.
* Zablokovanie prihlásenia sa počíta **na účet a na zdrojovú adresu**, s limitom na celý účet za tým: presné čísla a
  to, čo útočník môže a nemôže urobiť skutočnému vlastníkovi, pozri v [Limitoch prihlásenia a
  zablokovaní](#limity-prihlásenia-a-zablokovanie). Za reverzným proxy uveďte proxy cez `--trusted-proxy` (aj taký,
  ktorý je **na tom istom počítači**: `--trusted-proxy 127.0.0.1`; adresa iného počítača funguje tiež). Adresa klienta
  sa potom berie z `X-Forwarded-For`. Bez toho vyzerajú na novej inštalácii všetci používatelia za proxy ako jedna
  adresa; pri aktualizovanej pozri [Limity prihlásenia a zablokovanie](#limity-prihlásenia-a-zablokovanie).
* Databáza ako celok **nie je šifrovaná v pokoji**. Súbor SQLite drží zoznam zariadení a hashe hesiel; chráňte ho
  oprávneniami súborov a šifrovaním disku. Čo je zapečatené dátovým kľúčom (`secrets.key`, mimo databázy): prihlasovacie
  údaje integrácií, tajomstvá kanálov notifikácií a poskytovateľa AI, SNMP community a heslá a tajomstvá autentifikačnej
  aplikácie (od 4.2). Ani hodnoty uchovávané len na porovnanie sa neukladajú v čitateľnej podobe: odkazy na zdieľané reporty
  sa uchovávajú ako hash (odkaz uložený verziou pred tým sa pri prvom štarte 4.8.0 uloží zahašovaný a potom po 30 dňoch
  vyprší) a záznam generického testu zápisu na prepínač uchováva kľúčovaný odtlačok zapisovacieho údaja (kľúčovaný
  `secrets.key`, od 4.8.0). Test zápisu zaznamenaný staršou verziou zostáva platný a pri prvom štarte sa presunie do
  kľúčovanej podoby; po návrate na staršiu verziu alebo po nahradení hlavného kľúča spustite test zápisu takého prepínača
  znova.
* **Adresa zoznamu hrozieb administrátora** môže niesť token v dotaze (`?key=...`). Od 4.8.0 riadok zoznamu uchováva adresu
  bez dotazu (a bez používateľského mena); celá adresa je zapečatená dátovým kľúčom ako prihlasovací údaj zoznamu, číta sa
  len na stiahnutie a vynecháva sa zo zálohy robenej bez tajomstiev (obnova sa na ňu opýta znova: adresu zadajte znova).
  Adresa uložená staršou verziou sa do tejto podoby presunie raz pri prvom štarte 4.8.0. Konzola aj API ukazujú adresu bez
  dotazu, ako predtým. Po návrate na 4.7.x sa zoznam, ktorého adresa mala dotaz, sťahuje bez neho: stiahnutie zlyhá a povie
  to pri zozname, jeho položky po vekovom limite zoznamu zastarajú a adresu treba zadať znova.
* API tokeny sú bearer prihlasovacie údaje (len čitateľ/editor, uložené ako hash, odvolateľné, auditované).
  Zaobchádzajte s nimi ako s heslami; nie sú viazané na adresu. Token môže mať dátum vypršania a administrátor môže
  pre všetky nastaviť najdlhšiu platnosť; bez oboch platí, kým sa neodvolá. Token je viazaný na účet, ktorý ho
  vytvoril, podľa trvalého id účtu (nie mena): funguje len kým ten účet existuje a je zapnutý, nikdy nad súčasnú rolu
  účtu a len na lokalitách, ku ktorým účet smie pristupovať (token vytvorený administrátorom, ktorý sa neskôr stane
  editorom obmedzeným na lokality, sa obmedzí s ním). Token, ktorý sa nedal priradiť k účtu (vytvorený pred 4.0.2 a
  pri povýšení nespárovaný s účtom), nefunguje nikomu; zoznam tokenov ho ukazuje ako „creator unknown“ a token,
  ktorého tvorca bol zmazaný, ako „account deleted“. Zlé tokeny sa obmedzujú (10 za minútu na adresu) a každý platný
  token smie urobiť 300 požiadaviek za minútu. Od 4.10.1 sa platný token nikdy neodmietne pre zlé tokeny poslané z
  jeho adresy a na hlavičku `Authorization`, ktorá nemá tvar tokenu DENIS, sa odpovie `401` bez toho, aby sa počítala
  ako zlý token.
* Ktokoľvek, kto vie čítať súbor databázy alebo na hostiteľovi spustiť `denis user …`, je v skutočnosti administrátor.
* Agentom sa dôveruje v rámci id, na ktoré bol ich token vydaný: ukradnutý token agenta umožní útočníkovi posielať falošné
  zariadenia/toky *za tohto agenta*, kým sa neodvolá.
* Pasívne parsery vidia to, čo je na drôte; útočník v sieti môže *ovplyvniť, čo sa zobrazuje* (názvy, počty), hoci nič
  nespustí; a môže sa pokúsiť vyhnúť detekcii ako pri každom monitorovacom nástroji.
* Čokoľvek, čo DENIS číta zo siete, je len také dôveryhodné ako sieť. Odhady typu zariadenia sa dajú podvrhnúť (zariadenie
  sa môže vydávať za tlačiareň).
* **Čo pasívne čítanie nevidí.** DENIS číta kópiu prevádzky. Vidí iba to, čo doručí zrkadlový port alebo
  rozhranie: dve zariadenia na tom istom switchi, prístupovom bode alebo virtuálnom hostiteľovi, ktoré spolu hovoria bez
  prechodu zrkadleným portom, nevidí, a preťažené zrkadlo zahadzuje rámce bez toho, aby to niekomu povedalo. Obsah
  šifrovaných spojení sa nečíta: DENIS pozná adresy, porty, objemy a, kde to protokol ukáže, meno, nie to, čo sa
  poslalo. Nástroj, ktorý sa skrýva v bežnom šifrovanom spojení, meno vyhľadané cez šifrované DNS, pomalá prevádzka pod
  limitmi pravidla a zariadenie, ktoré nikdy neprehovorí, môžu zostať nepovšimnuté. Útočník, ktorý už pozná hardvérovú
  a IP adresu zariadenia, sa zaň môže vydávať. „Žiadne upozornenie“ teda znamená „nič sa nevidelo“, nie „nič sa
  nestalo“: používajte DENIS popri aktualizáciách, riadení prístupu a ochrane na zariadeniach.

## Ako dlho trvá relácia

Relácia sa skončí po 12 hodinách bez aktivity a vždy po 7 dňoch. Otvorená konzola sa zvyčajne počíta ako aktívna, pretože
jej zoznamy sa obnovujú samy. *Nastavenia, Prihlasovanie a zabezpečenie, Automatické obnovovanie sa nepočíta ako
aktivita* (4.10.1, predvolene
vypnuté) to mení: počíta sa iba to, čo človek na stránke robí, takže počítač, na ktorom niekto nechal konzolu otvorenú, sa po 12 hodinách
odhlási. Pre obrazovku na stene to nechajte vypnuté. Konzola označuje požiadavky, ktoré posiela sama; ten, kto
ukradol cookie relácie, by to nerobil, takže to proti tomu nechráni.

## Limity prihlásenia a zablokovanie

Počítadlá sú v pamäti, takže ich reštart vymaže. *Známe adresy* nižšie sú uložené (od 4.10.1) a reštart prežijú.

| Limit | Hodnota |
|---|---|
| Nesprávne heslá alebo kódy z jednej adresy pre jeden účet, po ktorých sa účet zablokuje **pre túto adresu** | 5. Zámok trvá 30 sekúnd a s každými ďalšími 5 nesprávnymi pokusmi sa zdvojnásobuje, najviac na 15 minút |
| Nesprávne heslá alebo kódy pre jeden účet zo **všetkých** adries spolu, po ktorých sa účet zablokuje pre adresy, ktoré sa k nemu nikdy neprihlásili | 25 |
| Neúspešné prihlásenia z jednej adresy (ľubovoľné účty) | 20 za 10 minút, potom HTTP 429, kým okno neuplynie |
| Neúspešné prihlásenia z jednej siete IPv6 /64 | 400 za 10 minút. Uvedených 20 počíta každú adresu IPv6 samostatne, takže striedanie adries jednej siete je stále ohraničené |
| Požiadavky na začatie prihlásenia passkey z jednej adresy | 30 za minútu (600 za minútu na /64) |
| Požiadavky na začatie jednotného prihlásenia (`/api/auth/sso/login`) jedného tenanta | 60 za minútu, potom HTTP 503 s `Retry-After`. Prihlásenia čakajúce u poskytovateľa identity sa držia na tenanta (256 na každého, spolu 1 000; tenant, ktorý zaplaví vlastnú stránku, vytláča len svoje, a keď je obsadených všetkých 1 000 miest, nový štart sa odmietne s HTTP 503 a `Retry-After`, pričom nikoho čakajúce prihlásenie sa nezahodí), takže prevádzka jedného tenanta nemôže prinútiť používateľov iného začať znova |
| Súbežne bežiace kontroly hesla | dvojnásobok počtu jadier procesora, najmenej 2 a najviac 16. Až 256 ďalších čaká najviac 10 sekúnd; potom je odpoveď HTTP 503 s `Retry-After` |
| Rôzne neznáme session cookies z jednej adresy (IPv6: jednej /64) | 60 za minútu, potom HTTP 429 `rate_limited`. Cookie zistená ako neplatná sa pamätá 30 sekúnd a odpovie sa na ňu 401 bez čítania databázy, takže skutočný používateľ s vypršanou reláciou dotknutý nie je. Od 4.10.1 sa platná relácia nikdy neodmietne pre neznáme cookies iných na jej adrese: nad limitom sa cookies kontrolujú po jednej a prihlasovacia stránka sa stále otvorí |

* **Cudzinec nemôže vymknúť vlastníka.** Zámok po 25 pokusoch z mnohých adries odmieta len adresy, ktoré sa k účtu
  nikdy neprihlásili. Adresa, ktorá za posledných 30 dní dokončila úplné prihlásenie (heslo a druhý krok, ak je
  zapnutý), je pre ten účet *známa* (najviac 8 adries na účet; od 4.10.1 uložené v databáze s časom posledného
  prihlásenia a odstránené po 30 dňoch alebo spolu s účtom) a celoúčtový zámok ju neodmieta; stále pre ňu platí
  vlastný limit 5 a jej nesprávne pokusy sa stále započítavajú do 25, takže celkový počet pokusov, ktoré neznámy
  útočník dostane na účet, nerastie. Útočník sa bez hesla známym stať nemôže. Nepokryté: prihlásenie passkeyom
  neoznačí adresu ako známu a vlastník, ktorý sa počas útoku prihlasuje prvýkrát z novej adresy, musí počkať, kým
  zámok skončí.
* Adresy IPv6 mapované na IPv4 sa počítajú ako adresa IPv4. Názvy účtov sú obmedzené na písmená, číslice a `. _ - @`,
  takže varianty zápisu jedného mena zdieľajú jedno počítadlo zablokovania.
* Zmena hesla a potvrdenie hesla pre citlivú akciu (nastavenie autentifikačnej aplikácie, zmeny vynucovania) si zaberú
  miesto v tom istom počítadle zablokovania ešte pred kontrolou hesla, takže dávka súbežných pokusov nemôže všetkým
  prejsť kontrolou skôr, než sa zaznamená prvé zlyhanie. Prvé prihlásenia operátora a jednotného prihlásenia používajú
  rovnaký strop súbežných kontrol hesla.
* Na správne heslo k účtu, ktorý sa smie prihlásiť len passkeyom, sa odpovie presne ako na nesprávne (a počíta sa rovnako).
* **Opätovné kontroly majú vlastné počítadlo (4.5).** Nesprávne heslo zadané pri opätovnej kontrole niekým, kto je už
  prihlásený (nastavenie autentifikačnej aplikácie alebo passkey, zmena hesla, zmeny vynucovania), a nesprávny kód zadaný
  pri nastavovaní aplikácie sa počítajú do vlastného rozpočtu: 5, potom ten istý narastajúci zámok. Tento zámok odmieta
  ďalšie opätovné kontroly, ale už nie prihlásenie účtu (pred 4.5 päť nesprávnych nastavovacích kódov z telefónu so zlým
  časom zablokovalo človeku prihlásenie všade). Zablokované prihlásenie opätovné kontroly stále odmieta.
* **Počítadlá po dni vyblednú (4.5).** Počet zlyhaní, ktorý 24 hodín nerástol (a neblokuje), začína znova od nuly, takže
  občasné preklepy počas týždňov sa už nenazbierajú do zablokovania. Platný zámok sa nikdy neskracuje.
* **Operátori MSP (4.5).** Prihlásenie operátora na konzole MSP má rovnaké dve ochrany ako používatelia konzoly: adresa, z
  ktorej sa operátor prihlásil za posledných 30 dní, sa 25-pokusovým zámkom zo všetkých adries neodmieta a prebiehajúce
  pokusy si zaberajú miesto v počítadle ešte pred kontrolou hesla.
* **Za proxy (4.5, 4.6.1).** `X-Forwarded-For` sa používa od adries alebo rozsahov uvedených v premennej prostredia
  `DENIS_TRUSTED_PROXIES` (oddelené čiarkou, napríklad `DENIS_TRUSTED_PROXIES=127.0.0.1,10.1.0.0/16`), alebo s
  `denis run --trusted-proxy 10.1.0.0/16` (to isté nastavenie). Proxy na tom istom počítači sa uvádza rovnako (`127.0.0.1`); inštalácia spred 4.6.1 od neho hlavičku prijíma, len čo je uvedené akékoľvek proxy (4.10.1: novšia už nie). Od takého partnera je klientom najpravejšia položka, ktorá sama nie je dôveryhodným proxy. Bez toho každý klient
  za proxy zdieľa jeho adresu a jeden hádač vyčerpá limity na adresu pre všetkých. Uveďte len samotné proxy: čokoľvek v
  zozname môže nastaviť adresu klienta.
  * **Nič uvedené.** **Nová inštalácia** (4.6.1 alebo novšia) hlavičku ignoruje, aj od proxy na tomto počítači: inak by
    ktorýkoľvek program, ktorý sa z tohto počítača dostane ku konzole (tunel, obyčajný presmerovač portov), mohol zvoliť
    adresu, pod ktorou sa jeho pokusy o prihlásenie počítajú. Inštalácia **povýšená** zo staršej verzie ju naďalej berie od
    proxy na tomto počítači ako predtým. Tak či tak, kým proxy na tomto počítači hlavičku posiela a nie je uvedené, Stav to
    hovorí: uveďte ho cez `--trusted-proxy 127.0.0.1`, alebo hlavičku všade ignorujte cez `--trusted-proxy none`.
* **Potvrdenie, že ste to vy (4.5).** Administrátor, ktorý obnovuje heslo alebo autentifikačnú aplikáciu inej osoby,
  odstraňuje jej passkeys, zvyšuje rolu, zapína účet, maže ho alebo pripája či odpája identitu jednotného prihlásenia
  (od 4.6.2 aj ten, kto vytvára účet alebo dáva človeku väčší prístup na lokalite; od 4.10.1 aj ten, kto vytvára alebo
  rotuje API token alebo mení nastavenia jednotného prihlásenia tak, že by sa mohol prihlásiť niekto nový), je
  požiadaný znova o vlastné heslo, keď je jeho prihlásenie staršie než 10 minút (odpoveď je HTTP 403
  `step_up_required`; konzola potom heslo vyžiada a požiadavku zopakuje). Správne heslo sa pre danú reláciu počíta 10
  minút (v pamäti: po reštarte sa pýta znova). Odstránenie vlastného passkey sa pýta rovnako. Technik MSP na konzole
  MSP to dokazuje čerstvým druhým faktorom relácie operátora alebo heslom operátora; cez kanál správy ho nahrádza
  čerstvý dôkaz druhého faktora od MSP, ako pri vynucovaní.
* **Spojenia, ktoré konzola a port agentov držia otvorené (4.6.1).** Počet otvorených spojení je obmedzený a spojenie,
  ktoré o nič nežiada, sa zavrie: hlavičky požiadavky musia prísť do 20 sekúnd (HTTP/1; tým istým časovačom sa ukončí
  udržiavané spojenie, ktoré tak dlho čaká na ďalšiu požiadavku; prehliadač otvorí nové), TLS handshake do 10 sekúnd,
  spojenie, ktoré 90 sekúnd nenieslo žiadnu požiadavku, sa zavrie do troch minút, nech sa po ňom posiela čokoľvek iné
  (4.10.1; aj HTTP/2), a spojenie, na ktorom sa 15 minút v žiadnom smere nič nedeje, sa zavrie aj vtedy, keď je
  požiadavka otvorená. Jedno spojenie HTTP/2 nesie naraz najviac 64 požiadaviek. Každý listener drží najviac polovicu
  toho, čo smie proces otvoriť (medzi 256 a 4096; `DENIS_WEB_MAX_CONNECTIONS`, kde sa `0` neprijíma a použije sa
  predvolená hodnota), a konzola najviac 256 z jednej adresy (`DENIS_WEB_MAX_CONNECTIONS_PER_ADDRESS`, `0` = žiadna
  taká hranica; pre proxy na tomto počítači sa nepočíta). Na porte agentov, kde môže jednu adresu zdieľať mnoho
  lokalít, smie jedna adresa držať najviac polovicu z celku listenera (4.6.2;
  `DENIS_WEB_MAX_CONNECTIONS_PER_ADDRESS=0` vypne aj túto hranicu). Spojenie nad hranicou sa hneď zavrie a log to
  povie. Dlhé dopyty kanála MSP a sťahovania do týchto časov spadajú. Overené testami na 127.0.0.1 (nečinné a napoly
  odoslané požiadavky sa v rámci hranice zavrú, dlhý dopyt a pomalé sťahovanie sa neprerušia); na skutočnom hardvéri
  pod záťažou nemerané. Tieto hranice držia samotný DENIS v rámci jeho pamäte a deskriptorov súborov. Nedržia vám
  voľné miesto, kým klienti s mnohými adresami otvárajú spojenia stále znova: ku konzole a k portu agentov pustite iba
  siete, ktoré ich potrebujú.
* **Ako dlho smie trvať telo požiadavky (4.10.1).** Na cestách konzoly, ktoré smie volať ktokoľvek (prihlásenie, druhý
  krok, passkey, schválenie v telefóne, cesty operátora bez relácie), má telo najviac 64 KiB (`413 payload_too_large`)
  a musí prísť do 30 sekúnd bez prestávky dlhšej ako 15 (`408 request_timeout`). Pre prihláseného si každá cesta
  ponecháva vlastný limit veľkosti a telo smie trvať 10 minút bez prestávky dlhšej ako 30 sekúnd. Na porte agentov
  musí hlásenie alebo kópia pre MSP prísť do 2 minút a záloha do 15, bez prestávky dlhšej ako 30 sekúnd; inak je
  odpoveď `503 body_timeout` s `Retry-After` a agent si údaje ponechá a pošle ich znova. Jeden agent má naraz v
  spracovaní najviac jedno hlásenie, takže nemôže obsadiť miesta ostatných. Meria sa iba príchod tela, nie ako dlho
  DENIS na požiadavke pracuje.

## Čo master prijíma od agenta

Hlásenie od vzdialeného agenta (alebo od mastera zákazníka, ktorý posiela MSP) sa pred použitím skontroluje, aby pokazený
alebo nepriateľský agent nemohol master zaplniť ani otráviť jeho detekciu:

* **Veľkosť a počet.** Hlásenie má najviac 32 MB a obsahuje najviac 5 000 zariadení, 100 000 okien prevádzky, 10 000
  bezpečnostných signálov, 20 000 priemyselných konverzácií, 50 000 záznamov east-west a 50 000 záznamov DNS. Záznamy nad
  limit, s neplatnou MAC adresou alebo s neplatným poľom sa preskočia a zvyšok sa uplatní; master zapíše do logu, koľko ich
  bolo.
* **Názvy.** Voliteľný zoznam `names` v hlásení (TLS server names a hostiteľ a cesta požiadaviek po obyčajnom HTTP, 4.5; len
  od agenta spusteného s `--capture-names`) má najviac 10 000 záznamov. Každý záznam sa na masteri skontroluje znova: názov,
  ktorý nie je vierohodným názvom hostiteľa (písmená, číslice, `-`, `_`, najviac 253 bajtov, časti najviac 63, zamaskovaná
  adresa odmietnutá), záznam zahodí, cesta sa odreže pri `?` a `#` a musí začínať `/`, záznam TLS cestu nenesie a názvy sa
  prevedú na malé písmená. Názvy sa porovnajú so zoznamami hrozieb administrátora a **neukladajú sa**; len upozornenie zhody
  uchová uvedenú položku, názov, zariadenie a čas.
* **Čas.** Časová značka záznamu smie byť najviac **7 dní stará** a najviac **1 hodinu pred** hodinami mastera; ostatné
  záznamy sa zahodia. Agent, ktorého záznamy sa preto zahadzujú, je menovaný na stránke Stav (koľko záznamov a pred akým
  časom): nastavte mu čas (zapnite NTP) a jeho údaje sa znova prijmú.
* **Karanténa.** Ak uplatnenie tej istej dávky 10-krát po sebe zhodí detekciu mastera, dávka sa odmietne ako chybná, aby ju
  agent zahodil namiesto večného opakovania. Obyčajná chyba úložiska (databáza zaneprázdnená alebo krátko nedostupná) sa do
  toho nepočíta: takáto dávka sa opakuje a pri krátkom výpadku databázy sa nič nestratí.
* **Zlé tokeny** z jednej adresy: viac než 10 za minútu sa odmieta. Platný token sa nikdy neodmietne pre adresu, z ktorej
  prichádza, takže niekoľko lokalít za jednou adresou hlási naďalej. Na token, ktorý master v tej chvíli nedokáže
  skontrolovať (jeho databáza je krátko nedostupná), sa odpovie výzvou na opakovanie (503) a nepočíta sa ako zlý.

**Posielanie MSP (`--report-to`).** Master zákazníka posiela svoje zariadenia a upozornenia masteru MSP ako jednu lokalitu a
master MSP drží každý zákaznícky stroj dosiahnutý týmto spôsobom v jeho vlastnej podlokalite (najviac 256 na relay).
Prístup k podlokalitám sa vždy len **zužuje**: pri každej synchronizácii dostane používateľ s oprávnením na relay lokalitu
aspoň toto obmedzenie na každej jej podlokalite; obmedzenie, ktoré na podlokalite nastavil administrátor, zostáva (výslovné
„žiadny“ sa nikdy nenahrádza), neskoršie rozšírenie oprávnenia na relay lokalitu existujúce podlokality nerozšíri a žiadne
oprávnenie sa nemaže. Zariadenia, ktoré zákazník poslal pred 4.0.2, sa prevezmú do podlokality (ten istý záznam, takže
upozornenia a poznámky sa presunú s ním), udalosti s rovnakým časom, ale inými podrobnosťami sa ponechajú obe a kurzor
udalostí sa prekrýva o 200 udalostí, aby sa jedna uložená neskoro na PostgreSQL stále odovzdala. Pozri
[Nasadenie](deployment.md#msp-živé-zariadenia-a-upozornenia-z-vlastného-mastera-zákazníka).
`--report-to` prijíma adresu `https://`; `http://` sa odmietne, pokiaľ adresa nie je tento počítač alebo nie je zadané
`--report-to-allow-plain-http` pre VPN alebo tunel, ktorému dôverujete. Neprijateľná adresa sa zapíše do logu a relay sa
preskočí; DENIS sa aj tak spustí. `--report-to-ca` pripína certifikačnú autoritu MSP, ako `--master-ca` pri agentovi.

**Zrkadlo riadené spojením (4.10.0).** Master spárovaného zákazníka posiela tie isté údaje na adresu spojenia so stálym
tokenom, ktorý uložilo párovanie (zapečatený kľúčom inštalácie, v pamäti otvorený pre každý cyklus; nie je v žiadnej
odpovedi API, stave, riadku logu ani chybovom texte). Posiela len vtedy, keď je vlastná voľba zrkadla zákazníka pre toto
spojenie zapnutá (zaškrtnutá na stránke párovania alebo zapnutá neskôr heslom administrátora; spojenie spárované pred 4.10.0
voľbu nemá a samo neposiela nič), nikdy, kým je nastavené obmedzenie lokalít (zrkadlo by kopírovalo každú lokalitu), a začína
od okamihu súhlasu: žiadne skoršie upozornenie sa neposiela. *Vypnuté* je jedno kliknutie ktoréhokoľvek administrátora, číta
sa pred každým posielaním a zadrží aj zrkadlo spustené s `--report-to`. Voľba sa cez spojenie MSP nedá čítať ani meniť. MSP
nedostáva nič, čo by už nemohol dostať: jeho koncový bod `msp-sync` berie rovnaký druh tokenu ako predtým. Kópia zostáva u
MSP aj po Odpojiť.

## Prijímač účtovania RADIUS (4.6.0, experimentálny)

DENIS dokáže prijímať záznamy účtovania RADIUS (RFC 2866) od vašich prepínačov, bezdrôtových controllerov alebo servera
RADIUS, aby ukázal, kto je prihlásený na ktorom zariadení. Je to jediný prichádzajúci port UDP v DENIS a je **predvolene
vypnutý**. Čo robí a nakoľko je každá časť istá (zdokumentované: hovorí to RFC; overené: otestované vlastnými testami DENIS na
127.0.0.1 a v jednom laboratórnom behu na Cisco Catalyst 2960-X 2026-11-18, pozri
[Účtovanie RADIUS](radius-accounting.md)):

* **Len prijíma účtovanie.** Datagram, ktorý nie je Accounting-Request, sa zahodí bez odpovede. Na požiadavku o prihlásenie
  (Access-Request) sa nikdy neodpovedá a počíta sa, pretože to znamená, že nejakému zariadeniu povedali používať DENIS ako
  prihlasovací server. Proti DENIS sa nikto nemôže autentifikovať.
* **Len uvedené zdroje.** Každý zdroj je jedna IP adresa (najviac 64) s vlastným zdieľaným tajomstvom. Datagram z akejkoľvek
  inej adresy sa zahodí skôr, než sa s ním čokoľvek urobí; DENIS si ponechá len počet a posledných osem takých adries. Pri
  serveri RADIUS, ktorý záznamy preposiela, môžete uviesť aj prístupové zariadenia, za ktoré smie hovoriť.
* **Pri pochybnosti zatvorené.** Request Authenticator paketu sa overí tajomstvom zdroja skôr, než sa prečíta jediný atribút
  (zdokumentované: RFC 2866, časť 3). Paket, ktorý neprejde, sa zahodí bez odpovede, takže nesprávne tajomstvo zvonku vyzerá ako
  ticho. Message-Authenticator, ak je prítomný, sa musí zhodovať tiež. Pakety, ktoré nesú heslo alebo iné atribúty, ktoré
  RFC 2866 zakazuje, sa zahadzujú.
* **Odpovedá sa až po uložení** (zdokumentované: RFC 2866, časť 2). Ak databáza záznam nemôže prijať, neodpovie sa naň a
  zariadenie ho pošle znova.
* **Ohraničené.** Každý zdroj smie posielať 2 000 záznamov za sekundu (dávky do 4 000); front do databázy drží 4 096
  záznamov; všetko nad to sa zahodí a započíta a zariadenie pošle znova. Hranica žije v záznamoch uvedeného zdroja, takže
  prevádzka z neuvedených adries nevytvorí vôbec žiadny stav.
* **Zdieľané tajomstvo** musí mať aspoň 16 znakov (zdokumentované: RFC 2865, časť 3). Ukladá sa zapečatené ako každé tajomstvo
  konektora, už sa nikdy neukáže, nikdy sa nezapíše do riadku logu ani auditnej položky a vynecháva sa zo záloh (po obnove
  ho zadajte znova).
* **Zapnutie** (administrátorom) znova žiada heslo, rovnako ako nová adresa načúvania, akákoľvek zmena zdrojov alebo
  tajomstva a zobrazovanie mien používateľov viacerým ľuďom. Každá zmena je v auditnom zázname ako
  `radius.accounting.updated` s názvami zdrojov, nikdy s tajomstvom.
* **Adresa načúvania nemá predvolenú hodnotu, ktorá by načúvala všade.** Adresu vyberiete vy (formulár navrhne vlastnú
  adresu tohto počítača a port 1813). `0.0.0.0` alebo `::` sa prijme len vtedy, keď zaškrtnete „načúvať na každej adrese“.
* **Vypnutie** heslo nevyžaduje; port sa po uložení zavrie hneď (výrazne pod sekundou).
* **4.6.0: len hlavná inštalácia.** Hostovaní tenanti prijímač nemajú.

Obmedzenia, o ktorých by ste mali vedieť (zdokumentované: RFC 2866 nemá ochranu proti opätovnému poslaniu skopírovaného paketu a
jeho authenticator používa MD5): niekto na ceste môže záznam prehrať znova, čo môže ukázať reláciu, ktorá sa skončila, kým
sama nezastará; nemôže prinútiť DENIS niekoho odpojiť. Niekto, kto sfalšuje uvedenú adresu, môže vyčerpať rozpočet toho
zdroja, takže skutočné záznamy sa zahodia a posielajú znova a relácie môžu zastarať. Slabé tajomstvo sa dá offline uhádnuť z
jedného zachyteného záznamu. Držte preto účtovanie v sieti správy a používajte dlhé náhodné tajomstvo.

Záznamy menujú ľudí (mená používateľov alebo certifikátov) a ich zariadenia: sú to osobné údaje. Skončené relácie sa
predvolene uchovávajú 30 dní (1 až 365 a nikdy viac než 200 000 riadkov), mažú sa so zariadením a vymazávajú sa so zoznamom
zariadení. Skôr než to zapnete, povedzte to svojim používateľom alebo zodpovednej osobe za ochranu údajov.

Nastavenie a to, čo ukazuje konzola: [Účtovanie RADIUS](radius-accounting.md).

## Vstup syslog (experimentálny)

Od 4.8.0 DENIS dokáže prijímať syslog od zariadení, ktoré uvediete ([Vstup syslog](syslog-input.md)). Je **predvolene
vypnutý**: kým je vypnutý, nie je otvorený žiadny soket, nebeží žiadny časovač a nerobí sa žiadny dopyt. Porty, ktoré
pridáva, čo útočník, ktorý vie posielať, môže a nemôže, a čo mení TLS (zdokumentované: hovorí to RFC alebo sa to prečítalo v kóde,
ale nespustilo; overené: overené niektorým z vlastných testov DENIS na 127.0.0.1; najlepší odhad: ani jedno):

* **Nové porty, všetky si vyberáte.** Predvolene UDP 5514, TCP 5514 a TLS 6514, každý sa zapína samostatne, každý na adrese
  načúvania, ktorú ste zvolili (nikdy všade, pokiaľ to nezaškrtnete). Port, ktorý už má konzola, spojenie agentov alebo
  prijímač účtovania RADIUS, sa odmietne. Transport, ktorý nedokáže otvoriť port, sa zastaví sám a Stav povie ktorý
  (overené).
* **Len uvedení odosielatelia.** Datagram alebo spojenie z akejkoľvek inej adresy sa zahodí skôr, než sa z neho parsuje
  jediný oktet a pred začatím TLS handshake; DENIS si ponechá počet a posledných osem takých adries (overené).
* **Falšovanie.** Syslog cez UDP nemá autentifikáciu (zdokumentované: RFC 5426, časť 5 a RFC 3164, časť 6): ktokoľvek, kto vie
  poslať datagram z adresy v uvedenej sieti, môže napísať akýkoľvek riadok a jedinou obranou je bežné smerovanie a
  filtrovanie. Pri TCP spojenie dokazuje adresu (odosielateľ nedokončí handshake z adresy, ktorá nie je jeho), ale
  odosielateľ alebo ten, kto ho prevzal, stále hovorí, čo chce. Držte prijímač v sieti správy a uveďte len adresy, ktoré
  posielajú. Sieťová položka musí byť aspoň /8 (IPv6 /32), nikdy /0.
* **Čo TLS mení a čo nie.** TLS (RFC 5425, TLS 1.3 a 1.2, len rámovanie s počtom oktetov) bráni čítaniu a zmene riadkov po
  ceste a dokazuje DENIS odosielateľovi. *Bez* klientskych certifikátov sa odosielateľ stále posudzuje podľa adresy. *S*
  nimi (*required*: certifikát, ktorý sa reťazí k CA, ktorú ste vložili, alebo ktorého SHA-256 odtlačok ste uviedli) musí
  odosielateľ aj dokázať, že drží kľúč. Zoznam odvolaných certifikátov neexistuje: CA alebo odtlačok odstránite.
  **Riadok cez TLS je stále len nahlásený riadok:** skutočný odosielateľ sa môže mýliť alebo byť prevzatý, preto sa ukazuje
  ako „sender proved its certificate“ a nikdy ako viac (overené).
* **Čo útočník, ktorý vie posielať, môže.** Zaplniť tabuľku v rámci jej hraníc (predvolene 7 dní a 500 000 riadkov; najstaršie
  riadky idú prvé, strop riadkov sa drží priebežne a kým má disk databázy málo miesta, neukladá sa žiadny riadok), vyvolať
  upozornenia dvoch pravidiel syslog (desať neúspešných prihlásení pre jedno zariadenie do 5 minút; zmena konfigurácie)
  riadkami, ktoré to tvrdia, spôsobiť, že zariadenie vyzerá, akoby malo zlyhanie prihlásenia, vyčerpať rozpočet položky
  odosielateľa, takže sa skutočné riadky UDP zahodia, a držať otvorené TLS handshaky až 10 sekúnd, 16 naraz (overené).
* **Čo útočník, ktorý vie posielať, nemôže.** Pridať, zmeniť ani označiť zariadenie v zozname; prinútiť DENIS blokovať,
  dať do karantény, vypnúť port ani meniť akékoľvek vybavenie (reakcie pravidiel, automatické vynucovanie aj Autopilot
  nahlásené upozornenie odmietnu kódom `reported_evidence`; človek môže naďalej konať ručne); dostať riadok do logu DENIS,
  auditného riadku, AI promptu alebo notifikácie ako surový text; zapísať HTML alebo vzorec tabuľkového procesora do
  akejkoľvek obrazovky či exportu; prinútiť DENIS čítať neohraničený riadok (8 192 oktetov sa číta, 1 024 ukladá, rámec TCP
  dlhší než 65 536 oktetov zavrie spojenie) (overené).
* **Text riadku.** Vyčistí sa (riadiace a smerové znaky sa stanú viditeľnými escapmi), pred uložením sa rediguje (hodnoty po
  slovách ako `password`, `secret`, `community`, `psk`, `key`), skráti sa, nikdy sa nezapíše do vlastného logu DENIS,
  vykresľuje sa len ako text a v exporte CSV je bezpečný pre tabuľkové procesory. Príkazy zo `sudo` a príkazy zaznamenané
  Ciscom a hodnoty FortiGate `cfgattr` sa nikdy neukladajú (overené).
* **Mená používateľov** sú osobné údaje. Pred API tokenmi a vzdialeným technikom MSP sú skryté vždy a pred rolami pod
  nastavením účtovania RADIUS (predvolene editori). Skôr než to zapnete, povedzte to svojim používateľom alebo zodpovednej
  osobe za ochranu údajov.
* **Kľúče.** Súkromný kľúč nahratého certifikátu TLS je zapečatené tajomstvo ako každé tajomstvo konektora: nikdy v súbore,
  riadku logu, auditnom riadku ani odpovedi a vynecháva sa zo záloh (po obnove ho nahrajte znova; Stav to povie) (overené).
* **Rozpočty.** Každá položka odosielateľa 1 000 riadkov za sekundu (dávky do 4 000), prijímač 5 000 (20 000); UDP nad to sa
  zahodí a započíta, TCP a TLS sa spomalia. Najviac 64 spojení TCP a 64 TLS, 8 na adresu. Je to ten istý token bucket, aký
  používa prijímač RADIUS, nie nový obmedzovač rýchlosti (overené).
* **Jeden prijímač, na hlavnej inštalácii.** Nie pre hostovaných tenantov, nie na agentovi (overené); v dvojici načúva len
  vedúci uzol (najlepší odhad, že to stačí; na dvojici nevyskúšané).
* **Na skutočnom zariadení neoverené.** Zatiaľ sa neprečítal žiadny riadok zo skutočného prepínača, firewallu ani hostiteľa
  (pozri tabuľku vo [Vstupe syslog](syslog-input.md#rozpoznané-vybavenie)).

## Kontroly služieb (4.6.0, experimentálne)

Kontrola služby prinúti server DENIS poslať ping, otvoriť spojenie TCP, položiť otázku serveru DNS alebo urobiť jednu
požiadavku HTTP(S). Je **vypnutá, kým administrátor celej inštalácie nepridá kontrolu**, a je to jediná funkcia, ktorá podľa
rozvrhu preveruje adresu, ktorú napísal človek. Čo posiela, kam a čo jej bráni v zneužití (overené: prečítané v kóde alebo
otestované na 127.0.0.1, nie v sieti zákazníka):

* **Len vymenované ciele.** Každá kontrola uvádza jedného hostiteľa, port alebo server DNS. DENIS nikdy neberie cieľ z inventára, zo stránky, z presmerovania ani z odpovede DNS inej než preklad napísaného mena, a nikdy neskenuje.
* **Stráž adresy.** Pred každým spustením, pri každej adrese, na ktorú sa názov preloží, DENIS odmietne vlastné adresy tohto
  počítača, loopback, link-local (aj s adresou metadát cloudu), ostatné adresy metadát cloudu, nešpecifikované, multicast,
  broadcast, `0.0.0.0/8` a `240.0.0.0/4`, nech je zaškrtnuté čokoľvek (`target_denied`). **Verejná** adresa potrebuje pri danej
  kontrole zaškrtnuté *mimo mojich sietí* a znova heslo administrátora. Súkromné rozsahy sú povolené. Spojenie ide na
  adresu, ktorá bola skontrolovaná, nikdy znova na názov, takže názov, ktorý sa medzitým zmení, sa nedostane na odmietnutú
  adresu. Pýta sa aj odchádzajúca politika tenanta. Stráž je tá z testu spojenia konzoly (`web_probe`), znova použitá, nie
  skopírovaná.
* **Žiadne presmerovanie, žiadny proxy, žiadne prihlasovacie údaje.** Webová kontrola posiela jeden `GET` s `User-Agent`
  `DENIS-check`, bez tela a bez ďalších hlavičiek; presmerovanie je stav, nie druhá požiadavka; URL s menom používateľa
  alebo heslom sa odmietne. Z odpovede sa číta len do 16 KiB hlavičiek a, keď sa má nájsť text, do 64 KiB tela.
* **Ohraničené.** Najviac 100 kontrol, jeden beh na kontrolu naraz, dva na adresu, osem celkovo, interval najmenej
  30 sekúnd.
* **Priemyselné zariadenie sa zadrží**, pokiaľ administrátor neuvedie jeho lokalitu alebo zónu, znova s heslom. Adresa je
  priemyselná, keď to hovorí zoznam zariadení **ktorejkoľvek** lokality, nielen vlastnej lokality kontroly (pri pochybnosti
  zatvorené: controller videný agentom inej lokality sa nikdy nepreveruje). Ak DENIS nedokáže prečítať zoznam zariadení,
  zóny alebo nastavenie, beh sa zadrží, nepovolí. Cieľ, ktorý nie je v žiadnom zozname, sa za priemyselný nepovažuje:
  nemierte kontrolu na controller, ktorý DENIS nevidel (pozri [Kontroly služieb](service-checks.md)).
* **Ukladajú sa** čísla a jeden kód dôvodu na beh a subjekt, vydavateľ a dátum konca certifikátu. Nič, čo napísal cieľ, sa
  neukladá ani neukazuje; v kontrole nie je žiadne tajomstvo, takže sa žiadne neaudituje.
* **Nenasleduje žiadna akcia.** Zlyhávajúca kontrola je oznámenie. Nespúšťa upozornenie, incident, reakciu pravidla ani
  krok Autopilota.
* **Zo servera len pasívneho sa nič neposiela** a záložný uzol dvojice s vysokou dostupnosťou neposiela nič.

Nastavenie a čo znamená každý stav: [Kontroly služieb](service-checks.md). Tá istá stránka uvádza, čo sa neoverilo v
skutočnej sieti.

Súvisiaca funkcia len na čítanie, [zmeny konfigurácie](config-changes.md), sa pýta prepínača Cisco, ktorý je už v zozname
prepínačov, na tri časové značky konfigurácie s jeho čítacím prihlasovacím údajom. Neukladá konfiguráciu ani meno
používateľa.

## Mená na drôte (súkromie)

Mená čítajú dva voliteľné prepínače: pasívne DNS (zaznamenáva ich, s krátkou retenciou a tlačidlom „zmazať všetko“) a
*Názvy serverov a webové adresy* (4.5; TLS server name a hostiteľ a cesta požiadavky po obyčajnom HTTP; neuchováva nič).
Oba sú predvolene vypnuté a sú pre každý kolektor. Čo ten druhý číta a nikdy nečíta: reťazec dotazu sa odreže hneď, cookies,
`Authorization` a každá hlavička okrem `Host` sa nikdy neinterpretujú, telo sa nečíta, cesta požiadavky HTTPS nie je
viditeľná a meno, ktoré nie je na žiadnom zozname, sa hneď zabudne a nikam nezapíše (žiadny riadok databázy, riadok logu ani
auditná položka). Mená hovoria, čo robia ľudia za zariadením: zapnite ich len tam, kde je to prijateľné a vaši používatelia o
tom vedia. Encrypted Client Hello, QUIC, DoH a DoT mená pred senzorom skrývajú; je to obmedzenie, nie chyba. Pozri
[Zoznamy hrozieb](threat-lists.md#čítanie-názvov-serverov-a-webových-adries-voliteľné).

**Stránka Prevádzka a jej export** ([Prevádzka](traffic.md)) ukazujú a vypisujú vyhľadávané mená a adresy, s ktorými
komunikovalo každé zariadenie, cez všetky zariadenia: ak zariadenie patrí človeku, sú to osobné údaje. Kto to smie čítať:
každý prihlásený, len pre lokality, ktoré smie čítať; **nikdy API token**; technik MSP smie hľadať u jedného zákazníka
naraz, ale **nesmie exportovať**. Stránka neukazuje mená používateľov. Čo sa zaznamenáva: export vždy zapíše auditnú
položku `traffic.export` s filtrami a počtom riadkov; hľadanie, ktoré menuje zariadenie, adresu alebo meno, zapíše položku
`traffic.search` s filtrami, najviac jednu na človeka a sadu filtrov za hodinu. Ani jedna neobsahuje riadok výsledku. Súbor
CSV má najviac 50 000 riadkov a s tým, kto ho stiahne, opúšťa DENIS: zaobchádzajte s ním ako s údajmi v ňom.

**Spojenia za upozornením** (4.10.0, [Upozorňovanie](alerting.md#spojenia-za-upozornením)) hovoria to isté pre jedno
zariadenie a jednu druhú stranu: kedy komunikovali, a najviac osem mien, ktoré zariadenie pre tú adresu vyhľadalo. Záznam
čítajú tí istí ľudia ako stránku Prevádzka: prihlásený človek pre lokality, ktoré smie čítať, **nikdy API token**; technik MSP
cez spojenie v rámci jeho lokalít. Neobsahuje meno používateľa. **Prežije údaje, z ktorých vznikol**: zostáva tak dlho ako
jeho upozornenie, aj po uplynutí obdobia pasívneho DNS a po *zmazať všetko* vyhľadávaných mien alebo riadkov spojení. Odchádza
s upozornením: retenčným obdobím údajov, so zariadením, s lokalitou alebo vymazaním. Dialóg upozornenia ponúka záznam ako
súbor JSON vytvorený v prehliadači; jeho stiahnutie nezapíše auditnú položku, preto so súborom zaobchádzajte ako s údajmi v
ňom.

## Vynucovanie

Vynucovanie je časť DENIS, ktorá môže meniť vašu sieť ([Vynucovanie](enforcement.md)). Je **predvolene vypnuté**. Ručná akcia
je kliknutie prihláseného administrátora, znova s heslom, po náhľade. Existujú dve automatické úrovne, obe **experimentálne a
predvolene vypnuté**: **automatické vynucovanie pravidlami** (politika, ktorú na to označíte, môže sama blokovať alebo dať
zariadenie do karantény) a nad ním **dovoliť Autopilotovi blokovať**. Ani jedna nemôže konať, kým ju administrátor nezapne
napísanou frázou a heslom, a obe potrebujú, aby zostali zapnuté dva nižšie uvedené laboratórne prepínače; vypnutie
laboratórneho prepínača ich zastaví. Automatické akcie sú vždy časovo obmedzené (najviac 7 dní, 24 hodín pre Autopilot),
limitované za hodinu aj na zariadenie a ohlásené s odkazom na zrušenie. Pozri
[Automatizáciu](enforcement.md#automatizácia). Každá akcia, ručná aj automatická, ide jednou cestou s **núdzovým vypínačom**,
**hodinovým limitom**, evidenciou toho, čo DENIS zmenil, a zrušením, ktoré odstráni len to, čo vytvoril DENIS. Overené akcie (po jednotlivých akciách, vo [Vynucovaní](enforcement.md#matica-schopností)) nemajú žiadnu značku; každá iná je označená ako *Experimentálna* (otestovaná len proti simulácii rozhrania výrobcu) a nemôže konať, kým administrátor nezapne
**laboratórne** nastavenie; väčšina z nich je za druhým laboratórnym prepínačom, ktorý povýšenie nikdy nezapne. Ktorý
účet smie robiť ktorú akciu, je samostatné oprávnenie na účet. Blokovanie berte ako niečo, čo najprv vyskúšate na zariadení,
o ktoré si môžete dovoliť prísť.

## Aktualizácie a agenti

Aktualizácia sa nainštaluje len vtedy, ak zoznam kontrolných súčtov vydania nesie platný podpis jedného z dvoch kľúčov
vydaní projektu zabudovaných v programe (hlavný kľúč, alebo záložný kľúč držaný offline pre prípad, že hlavný unikne:
[Aktualizácie](updates.md#dva-kľúče-vydaní)). Od 4.11.0 sa kontroluje druhý podpis, vytvorený iným algoritmom a iným
kľúčom, a jeho výsledok sa ukáže; zatiaľ sa nevyžaduje ([Dva podpisy](updates.md#dva-podpisy-4110)). Pravidlo platí
pre každý zdroj: GitHub, náhradný hostiteľ `usedenis.com`
(používa sa len keď GitHub nie je dostupný; vidí vašu adresu a nič iné a dá sa vypnúť) a, pre agenta, master, ktorý mu
vydanie odovzdá. Master nemôže prinútiť agenta spustiť nepodpísaný kód: agent si vydanie overí sám vlastnou kópiou
kľúča, odmietne čokoľvek, čo nie je striktne novšie než jeho vlastná verzia, a odmietne všetko, keď bol spustený s
`--no-self-update`. **Automatické bezpečnostné aktualizácie sú pri novej inštalácii predvolene zapnuté** (vypnutie v
*Nastavenia → Systém → Aktualizácie*): podpísané stabilné vydanie bežiaceho vedľajšieho radu sa nainštaluje samo
presne týmito kontrolami, nikdy kým beží vynucovacia akcia; nová vedľajšia alebo hlavná verzia vždy čaká na
administrátora. Inštalácia, ktorá existovala pred 4.2, ich nechá vypnuté, kým sa administrátor nerozhodne. Agenti sa
riadia voľbou mastera v rámci jeho radu verzií, kým pre nich nie je uložený režim; inak administrátor stlačí
Aktualizácia alebo zvolí automatický režim. Predbežné verzie sa ponúkajú len, ak sa administrátor prihlási, a nikdy sa
neinštalujú automaticky. Pozri [Aktualizácie](updates.md).

## Autopilot (experimentálny)

[Autopilot](autopilot.md) je postavený tak, aby to najhoršie, čo môže urobiť, bolo ohraničené a aby nič z toho, čo robí,
nebolo skryté.

* **Predvolene bez vynucovania.** Zoznam vecí, ktoré môže navrhnúť, je uzavretý a nemá žiadne blokovanie, karanténu, port,
  VLAN, firewall ani akciu konektora; jeho vykonávač neimportuje žiadny vynucovací kód. Návrh na blokovanie sa preposiela s
  odkazom na revíziu blokovania v konzole, kde blokovanie potrebuje vaše heslo alebo passkey. Jedinou výnimkou je
  samostatná, experimentálna a predvolene vypnutá voľba **Nechať Autopilota blokovať**: stojí nad automatickým
  vynucovaním pravidlami, potrebuje napísanú frázu, vaše heslo, oba laboratórne prepínače, Autopilot aktívny po tieňovom
  období a brány zhody, smie dať do karantény alebo zablokovať len jedno zariadenie najviac na 24 hodín a ide cez ten istý
  orchestrátor, limity aj audit ako každá akcia. Na vynucovanie sa dostane len jeden súbor Autopilota a len cez túto bránu
  (pripína to test).
* **Schválenia z telefónu** sú jednorazový token na otázku a odpoveď: HMAC nad otázkou, odpoveďou, presnou akciou (hash jej
  parametrov), epochou kľúča a vypršaním, s náhodným nonce, z ktorého sa ukladá len hash. Token sa nedá prehrať znova,
  použiť na inú odpoveď, použiť po zmene akcie ani po odvolaní telefónu (ktoré mení kľúč). Odkaz len ukáže otázku; odpoveď
  je samostatná požiadavka. Čokoľvek pochybné sa odmietne jednou všeobecnou správou a vzorkovaným auditným riadkom;
  odmietnutie nikdy nemení stav. Vyššie triedy potrebujú aj vaše heslo alebo passkey v telefóne, pričom potvrdenie passkey je
  viazané na tú jednu otázku.
* **Kto môže rozhodovať.** Administrátori, ktorí smú konať, nikdy API token, nikdy administrátor obmedzený na lokality pre
  nastavenia celého tenanta, nikdy `--insecure-no-auth`.
* **Schvaľovací kľúč** je zapečatené nastavenie (zašifrované dátovým kľúčom), vynechané zo záloh a po obnove vytvorené znova,
  čo ukončí každé čakajúce schválenie.
* **V Autopilote model AI** vidí len to, čo ste dovolili, mená sú ohradené, vyčistené a nikdy nie sú súčasťou pokynu, meno,
  ktoré vyzerá ako pokyn, sa od modelu drží preč a jeho odpoveď sa kontroluje proti hraniciam, ktoré neovláda, a celá sa
  zahodí, ak je v nej niečo vymyslené. Tieto záruky opisujú rozhodovaciu cestu Autopilota. Ostatné funkcie AI (zhrnutia a
  reporty) sú vypnuté, kým ich nenastavíte, a ukazujú text modelu len ako text; to, čo model napíše, berte ako radu, nikdy
  ako fakt. Triedy údajov (pre cloudový model predvolene všetky vypnuté) a čo je a nie je overené, pozri v
  [Autopilote](autopilot.md).
* **Všetko sa zaznamenáva:** každá otázka a odpoveď je riadok v zázname rozhodnutí a auditný záznam má položky
  `autopilot.settings`, `autopilot.mode`, `autopilot.experimental_ack`, `autopilot.proposal.*`, `autopilot.apply`,
  `autopilot.pause`, `autopilot.phone.*` a `autopilot.quiet_exception.remove`, z ktorých žiadna neobsahuje token ani kľúč.

## Správa MSP

[Správa MSP](msp-management.md) dovoľuje firme, ktorá sa stará o vašu sieť, otvoriť vašu konzolu na diaľku. Je vypnutá, kým
sa s ňou niektorý z vašich administrátorov nespáruje, a podstatné vlastnosti sú:

* **Rozhodujete vy.** Požiadavky MSP bežia cez vlastnú konzolu, pod vlastnými kontrolami, ako používateľ
  `msp:<MSP>:<technician>`. Úroveň, ktorú zvolíte (Vypnuté, Iba na čítanie, Čítanie a zápis, Plný prístup), sa číta z vašej
  databázy pri každej požiadavke, takže jej zníženie alebo stlačenie Odpojiť platí od ďalšej. Rola technika u MSP ju môže
  len zúžiť.
* **Pozvánky sú jednorazové a krátkodobé (4.4).** MSP vás pozve odkazom, ktorý funguje raz a 24 hodín. Pozvánka obsahuje len
  jednorazový token, ktorý vie len nárokovať: váš relay token sa vydá až nárokom, nie skôr, a každé odmietnutie (použitá,
  vypršaná, odvolaná, nesprávny odkaz) vyzerá rovnako. Kód je vo fragmente odkazu, ktorý sa nikdy neposiela na server a
  z adresného riadka sa hneď vyberie. **Napíšete štyri slová**, ktoré vám MSP prečíta po telefóne (náhodné, z anglického
  zoznamu BIP-39 s 2 048 slovami, 44 bitov, pre každú pozvánku iné, v žiadnom kóde ani zázname). Kód nesie len záväzok:
  `SHA-256` kľúča, ktorý zo slov urobí Argon2id (19 MiB, 2 prechody), so soľou z odtlačku kľúča MSP a id spojenia. Vaša
  konzola overí, čo ste napísali, proti nemu skôr, než sa niečo uloží, čím sa autentifikuje kód a kľúč MSP (podvrhnutý kód
  sa nemôže zhodovať so slovami, ktoré nikdy nepočul), a pošle kľúč s nárokom; MSP ho kontroluje v konštantnom čase, povolí
  päť nesprávnych nárokov a potom pozvánku odvolá. Dlhý odtlačok je stále na jedno kliknutie. Jednoriadková registrácia
  agenta ([Nasadenie](deployment.md)) používa ten istý mechanizmus: kód pre 1 až N agentov, 24 hodín, každý agent dostane
  vlastný token, id existujúceho agenta nemožno prevziať a súkromná CA sa stiahne a overí proti SHA-256 v kóde skôr, než sa
  pošle akýkoľvek token.
* **Podpísané, viazané, neprehrateľné.** Každá požiadavka je podpísaná kľúčom Ed25519, ktorý ste pripli, keď ste porovnali
  jeho odtlačok, nesie id vášho spojenia, časovú značku (dve minúty), nonce a hash tela. Čokoľvek, čo nesplní, sa nikdy
  nevykoná.
* **Pevný zoznam vecí, ktoré MSP nikdy nemôže**, vynútený triedou na každej trase (trasa bez triedy sa odmietne a test
  zhodí build): samotné spojenie, auditný záznam, vaši administrátori, pravidlá prihlásenia, TLS, zálohy, tajomstvá a to,
  kam tento master posiela svoje údaje. Nebezpečné operácie (používatelia, tokeny, reštart, aktualizácia, vynucovanie)
  potrebujú druhý faktor potvrdený u MSP v posledných 10 minútach a voliteľne schválenie vašich administrátorov
  (spoluschvaľovanie).
* **Nič, čo MSP vytvorí, ho neprežije.** Účet, ktorý vytvorí, resetuje, zapne alebo mu zvýši rolu, sa vypne a prihlásenie
  do automatického vynucovania, ktoré nastavil, sa odstráni, keď odpojíte, zrušíte spojenie, spárujete sa s iným MSP alebo
  znížite úroveň pod Plný prístup. Presunutie integrácie na inú adresu nikdy nezachová jej uložený kľúč, MSP nemôže znížiť
  počet uchovávaných záloh ani skrátiť retenčné obdobie a nemôže dať ani vziať prihlasovací údaj, ktorým DENIS mení
  prepínač.
* **Hlasné.** Nový účet, zmenená úroveň, požiadavka čakajúca na schválenie a vynucovanie zo strany MSP sa posielajú na vaše
  kanály notifikácií. Schvaľovacia obrazovka ukazuje požiadavku tak, ako pobeží (cesta, dotaz, telo so zamaskovanými
  tajomstvami), a schválenie je viazané na to, čo sa ukázalo.
* **Všetko je vo vašom auditnom zázname** s menom technika a id požiadavky; čítania sa sumarizujú každých päť minút. Banner
  na každej stránke hovorí, kto vás spravuje.
* **Čo nedokáže dokázať.** Podpis ukazuje, že master MSP tvrdil identitu technika, nie že konal konkrétny človek. Útočník,
  ktorý sa zmocní mastera MSP, môže u každého zákazníka robiť, čo ten zákazník dovolil, kým je online. Držte úroveň nízko,
  nechajte políčka vynucovania prázdne, ak ich nepotrebujete, a zapnite schvaľovanie.
* **Pre MSP: kto vytvára technikov (4.10.0).** Administrátor konzoly vlastnej inštalácie MSP môže vytvárať a meniť technikov
  v *Nastavenia, MSP, Technici*. Tým sa účet administrátora konzoly stáva koreňom dôvery pre každého zákazníka, ktorého
  technici smú otvoriť, preto každá zmena, ktorá dáva prístup, potrebuje autentifikačnú aplikáciu na tom účte, jej kód
  zadaný v tej istej prihlasovacej relácii za posledných 10 minút a heslo v tej istej požiadavke; odoberanie prístupu nič z
  toho nepotrebuje. Heslo technika sa ukáže raz, len cez HTTPS alebo na samotnom počítači, nikdy sa neukladá v čitateľnej
  podobe, neaudituje ani neposiela v oznámení; každá zmena sa audituje pod menom administrátora a tie, ktoré dávajú, sa
  ohlasujú na každom kanáli notifikácií, aj keď sa prístup udeľuje zo stránky zákazníka alebo pri pridávaní zákazníka. Čo to
  nedokáže zaručiť: administrátor konzoly, ktorému ukradnú heslo aj autentifikátor (alebo počítač), môže vytvoriť technika a
  otvárať zákazníkov v rámci ich úrovne; a kto prvý použije jednorazové heslo nového technika, nastaví druhý krok toho účtu.
  Heslo odovzdajte inou cestou ako meno a v *Technici* skontrolujte, že druhý krok bol nastavený. Administrátor, ktorý ešte
  nemá autentifikačnú aplikáciu, si ju môže nastaviť len s heslom: DENIS to neblokuje, ale nastavenie, vypnutie alebo
  odstránenie autentifikačnej aplikácie každého administrátora a to, že sa z používateľa s aplikáciou stal administrátor,
  ohlasuje na každom kanáli notifikácií. Vypnutie vlastnej aplikácie, aj na stránke Používatelia, potrebuje jej kód alebo
  obnovovací kód (alebo dôkaz o ňom v tejto prihlasovacej relácii), nikdy len heslo; bez nich ju odstráni iný administrátor
  alebo shell (`denis user reset-mfa`). Aplikácia, ktorú tento server už nedokáže otvoriť (stratil sa dátový kľúč), sa
  vypne obnovovacím kódom, iným administrátorom alebo zo shellu. Od 4.10.0 ten istý administrátor konzoly spravuje aj
  zákazníkov MSP (*Nastavenia, MSP*: pozvánky, kto smie otvoriť zákazníka, pozastavenie, odstránenie, predvolené hodnoty,
  doménu portálu, podpisový kľúč) pod presne rovnakým dôkazom; otvorenie zákazníka vždy zostáva vlastným prihlásením
  technika. Technik vytvorený alebo s novým heslom z konzoly si musí pred čímkoľvek iným pri prvom prihlásení zvoliť vlastné
  heslo. `--no-msp-console-admin` necháva shell jediným spôsobom, ako vytvárať technikov, a odmieta aj tieto zmeny z konzoly.
* **Pre MSP**: vlastná konzola zákazníka spúšťa stránky v prehliadači vášho technika: podávajte zákazníkov na samostatnej
  portálovej doméne (pozri stránku) a dajte každému technikovi, aj tým len na čítanie, druhý faktor. Otvorenie zákazníka
  ukáže stránku, ktorá hovorí, kto čo otvára, a vyžaduje kliknutie, takže odkaz sa nedá podstrčiť do cudzieho prehliadača.

## Uložené konfiguračné súbory (4.11.0)

Správca môže v DENIS uchovávať [konfiguračné súbory](config-files.md) switchov, firewallov a kontrolérov. Také súbory
obsahujú heslá a kľúče, preto:

* uložiť, stiahnuť alebo odstrániť ho môže iba správca celej inštalácie, a to zo stránky samotnej konzoly; API token,
  asistent AI ani konzola bez prihlasovania nemôžu. Stiahnutie a odstránenie potrebujú znova heslo (alebo prihlásenie
  či druhý faktor z posledných 10 minút);
* **MSP s plným prístupom má rovnaké práva a uložené konfigurácie môže čítať.** Samostatný prepínač nie je: rozhoduje
  úroveň. Súbory zákazníka, ktorého konzolu hostí MSP, môžu rovnako čítať technici tohto MSP s rolou správcu;
* auditný záznam o stiahnutí sa zapíše skôr, než obsah odíde; bez záznamu súbor nie je;
* súbor je šifrovaný (AES-256-GCM) pod vlastným kľúčom, ktorý je šifrovaný ako každé iné tajomstvo. Kto má kópiu
  databázy **a** `secrets.key`, môže súbory čítať. Sú v každej zálohe, šifrované;
* žiadny obsah nie je v logu, v auditnom zázname, v diagnostickom balíku, v reporte ani v exporte a spojenie MSP si
  stiahnutý súbor nenecháva v pamäti odpovedí.

Čo to nechráni: stiahnutý súbor je na danom počítači obyčajný súbor.

## Text zo siete

Mená, bannery, názvy stránok a reťazce SNMP posielané zariadeniami sa pred uložením či zobrazením čistia: riadiace znaky,
prepísania smeru textu a znaky nulovej šírky (ktoré môžu spôsobiť, že meno vyzerá ako iné) sa odstraňujú. Text v perzštine,
indických písmach a emoji, ktoré potrebujú spojovacie znaky, si ich ponechávajú.

## Asistenti AI (MCP) (experimentálny)

Od 4.8.0 môže asistent AI čítať DENIS cez MCP ([Asistenti AI (MCP)](mcp.md)); je predvolene vypnutý a administrátor celej
inštalácie ho zapne napísanou frázou a heslom. Čo nástroj vráti, ide od asistenta k jeho poskytovateľovi; sám DENIS nikam
nič neposiela. Čo to drží (zdokumentované v kóde a pripnuté testmi):

* **Jeden volajúci**: API token, ktorého zoznam rozsahov je len `mcp:read`, rola čitateľ, s vypršaním do 90 dní. Relácia,
  starý token, kanál MSP a každá trasa administrátora sa odmietajú; token sa nedostane na žiadnu inú trasu.
* **Pätnásť nástrojov len na čítanie**, každý je jeden existujúci `GET` pre čitateľa spustený vnútri DENIS ako token, s jeho
  lokalitami a zákazníkom; nič nezapisuje ani nekoná. Každá odpoveď sa oreže na zoznam povolených polí
  (`docs/mcp-tools.json`); tajomstvá, vlastníci, e-mailové adresy, konverzácie a texty chýb v nej nikdy nie sú.
* **Pozorovaný text** (mená, bannery, poznámky) sa drží oddelene pod `observed`, vyčistený, redigovaný a skrytý, keď vyzerá
  ako pokyn. Znižuje to, no neodstraňuje šancu, že model bude nasledovať skrytý text.
* **Obmedzenia**: volanie nástroja sa v okne API tokenu počíta ako 5; v procese bežia najviac 4 volania naraz; 10 sekúnd na
  volanie; ohraničené veľkosti požiadavky aj odpovede.
* **Záznam volaní**: každé volanie nástroja je riadok zapísaný a vyprázdnený na disk skôr, než sa pošle odpoveď (bez riadku
  nie je odpoveď), hashovo zreťazený v rámci súboru a každých 5 minút ukotvený v auditnom zázname. Odhaľuje zásah do
  samotných súborov, nie voči niekomu, kto vie meniť súbory aj databázu.
* **Origin**: požiadavka zo stránky prehliadača iného webu sa odmietne (`mcp_origin`). Kontrola nezastaví DNS rebinding na
  meno, na ktoré má konzola povedané odpovedať; obranou je tam token, ktorý stránka nemôže ani zistiť, ani priložiť.
* **Most** (`denis mcp`) berie token z prostredia alebo súkromného súboru, nikdy z argumentu; nikdy nevypína kontroly
  certifikátov, nesleduje presmerovania a nepoužíva proxy; obyčajné `http` len na loopback adresu (`localhost` sa preloží raz
  a musí byť len loopback).

Riziká, ktoré zostávajú: iné nástroje v tom istom asistentovi môžu odovzdať ďalej, čo DENIS odpovedal; zhrnutie asistenta nie
je dôkaz; uniknutý token číta, kým sa neodvolá alebo nevyprší.

## Požiadavky na AI (4.5)

Čo DENIS robí okolo každého volania poskytovateľa AI (overené testmi uvedenými v zátvorkách, `src/ai_tests.rs`,
`src/web/tests/ai_tests.rs`):

* **Text zo siete je v úvodzovkách.** Názvy zariadení, zhrnutia upozornení, dôvody a vyhľadávané mená idú do promptu medzi
  `<<<` a `>>>` s odstránenými úvodzovkami a zlomami riadkov, najviac 500 znakov každý, a modelu sa povie, že text v
  úvodzovkách sú údaje, nikdy pokyn. Názov hostiteľa, ktorý sa číta ako pokyn, môže model aj tak zmiasť: to, čo model
  napíše, berte ako radu.
* **Tajomstvá sa odstránia**, skôr než prompt odíde: tokeny `Bearer`, hodnoty `Authorization:`, hodnoty v štýle `password=`,
  `token=`, `secret=`, `key=` a známe predpony kľúčov (`sk-`, `AKIA`, `ghp_`, `github_pat_`, `xox?-`) sa zmenia na
  `[redacted]`. Hashe a odtlačky zostávajú (o nich upozornenie je). Zoznam „What will be sent“ pri doplňujúcej otázke
  hovorí, koľko ich bolo nahradených.
* **Obmedzenia.** Jedno okno na človeka pre každé tlačidlo AI: 60 volaní poskytovateľa za desať minút (Opýtať sa DENIS sa počíta
  za dve), potom „too many AI requests in the last ten minutes“. Otázka Opýtať sa DENIS má najviac 500 znakov, opis pravidla
  najviac 1000. Doplňujúce otázky si ponechávajú vlastných 30 za desať minút.
* **Jedno volanie na požiadavku.** Keď prehliadač alebo vzdialené zobrazenie MSP prestane čakať (vzdialená požiadavka sa
  preruší po 30 až 40 sekundách, poskytovateľ môže trvať až 60), už bežiace volanie sa neopakuje: jeho odpoveď sa uchová
  desať minút a tá istá požiadavka ju dostane znova bez druhého účtovania. Rovnaká požiadavka, kým beží prvá, čaká na jej
  odpoveď. Pre požiadavku, ktorá už neexistuje, sa ďalšie volanie nezačne.
* **Spotreba počíta každý pokus** (Nastavenia → Funkcie AI → Využitie): odpoveď, ktorú DENIS potom odmietne (neplatný JSON,
  adresa, ktorá nebola v prompte), je volanie, lebo ju poskytovateľ účtoval; pokus bez odpovede (nedosiahnuté, chybový stav)
  sa počíta osobitne ako „zlyhaných tento mesiac“. Počty dňa bez prevádzky ukazujú 0. Autopilot vedie vlastný rozpočet volaní a
  tokenov (Nastavenia → Autopilot); jeho volania v týchto číslach zatiaľ nie sú.
* **Funkcie na pozadí používajú len predvoleného poskytovateľa** (zhrnutie Prehľadu, automatické posúdenia incidentov,
  zhrnutie reportu). S jedným pripraveným poskytovateľom je predvolený on; s viacerými sa nastavenia bez neho nedajú uložiť,
  kým je zapnutá funkcia na pozadí, a formulár povie, ktoré funkcie ho používajú. Automatické posúdenie incidentov počíta
  každý pokus do svojich 50 denne a po neúspešnom čaká dlhšie (20 minút, potom 40, najviac tri pokusy denne na incident).
* **Zhrnutie Prehľadu pokrýva každú lokalitu.** Človek obmedzený na niektoré lokality vidí namiesto textu „The AI summary
  covers every site, so it is shown only to people who may see all of them“. Neúspešná aktualizácia to povie („The last
  update failed: …“); starší text hovorí „Newer alerts since this summary“. Vypnutie funkcie odstráni uložený text.
* **Lokálny model** sa pýta presne na nastavenej adrese: `http` alebo `https`, bez mena a hesla v nej, v rámci odchádzajúcej
  politiky tenanta; presmerovanie sa nesleduje a jeho odpoveď sa v chybe nikdy nevracia.
* **Kľúče.** Kľúč Gemini sa posiela v hlavičke `x-goog-api-key`, nikdy v adrese. Nastavenia → Funkcie AI má Test pre každého
  poskytovateľa (jedno krátke volanie, započítané) a Odstrániť pre každý uložený kľúč. Kľúč, ktorý sa už nedá otvoriť,
  ďalšie uloženie zahodí a vymenuje v odpovedi, takže nastavenia sa dajú opraviť.
* **MSP.** Nastavenia AI sa cez spojenie MSP nedajú meniť (ako SIEM a SSO): rozhodujú, kam idú prompty zákazníka. Každá zmena
  adresy lokálneho modelu alebo predvoleného poskytovateľa je v auditnom zázname so starou aj novou hodnotou.
* **Odchádzajúca prevádzka.** Vnútri tenanta hostovanej inštalácie platí pre každé volanie AI odchádzajúca politika tenanta a
  proxy z prostredia sa nepoužíva (proxy by si cieľ preložil sám); keď je nastavený, chyba to povie. Kontrola aktualizácií,
  automatická bezpečnostná aktualizácia, náhradný hostiteľ a aktualizácia dodávaných zoznamov sú pre celú inštaláciu a
  politikou tenanta sa neriadia. Resolver reverzného DNS tenanta musí byť adresa, ktorú jeho politika dovoľuje.

## Session cookie (4.10.0)

Session cookie konzoly nesie náhodný token; ukladá sa len jeho SHA-256. Je `HttpOnly` (žiadny skript ho nečíta),
`SameSite=Strict` (stránka iného webu ho nemôže poslať), má `Path=/` a nemá `Domain`.

* **Za TLS** (DENIS podáva HTTPS sám, čo je predvolené, alebo beží s `--secure-cookies` za TLS proxy) sa cookie volá
  `__Host-denis_session` a je označená `Secure`. Predpona `__Host-` spôsobí, že ju prehliadač prijme len zo zabezpečenej
  stránky, s `Path=/` a bez `Domain`, takže iný hostiteľ pod tou istou doménou (napríklad stránka zákazníka na zdieľanej
  doméne MSP) ju nedokáže nastaviť, prepísať ani zatieniť („cookie tossing“).
* **Na obyčajnom HTTP** (`--no-tls` bez `--secure-cookies`: loopback, SSH tunel) si cookie ponecháva názov `denis_session`
  bez `Secure`, pretože prehliadač odmietne cookie `Secure` alebo `__Host-` z obyčajnej HTTP stránky. Prihlasovanie po
  obyčajnom HTTP funguje ako predtým.
* **Prečo rozhoduje prepínač, nie požiadavka:** názov sa riadi tým istým nastavením inštalácie, ktoré rozhoduje o `Secure`
  (`--tls-cert`, zabudované HTTPS, `--secure-cookies`). Hlavička požiadavky (napríklad `X-Forwarded-Proto`) ho nikdy
  nevyberá, takže klient nedokáže prinútiť konzolu čítať slabší názov.
* **Číta sa len jeden názov.** Za TLS cookie `denis_session` nie je relácia (každá relácia konzoly sa pri povýšení na
  4.10.0 raz skončí: prihláste sa znova); každá odpoveď na požiadavku, ktorá ju ešte nesie, ju z prehliadača odstráni. Na
  obyčajnom HTTP sa cookie `__Host-denis_session` nečíta. Prepnutie inštalácie medzi TLS a obyčajným HTTP tiež raz ukončí
  relácie.
* **Cookie operátora MSP sa riadi rovnakými pravidlami (4.10.0).** Za TLS vlastné prihlásenie technika na konzole MSP
  (`POST /api/operator/login`) nastaví `__Host-denis_operator` (`Secure`, `Path=/`, bez `Domain`, HttpOnly, SameSite=Strict);
  na obyčajnom HTTP zostáva `denis_operator`. Číta sa len jeden názov inštalácie, a to stránkou operátora, prácou vo
  vybranom zákazníkovi aj oboma spôsobmi odhlásenia. Za TLS stará cookie `denis_operator` nie je relácia (každá relácia
  operátora sa pri povýšení raz skončí: technik sa prihlási znova) a každá odpoveď na požiadavku, ktorá ju ešte nesie, ju
  odstráni. Stránka zákazníka na zdieľanej doméne preto prihlásenie technika už nemôže nastaviť ani prepísať.
* Cookie jednotného prihlásenia (`denis_sso`) si ponecháva `Path=/api/auth/sso`: nie je to relácia, ale desaťminútové
  viazanie jedného pokusu o prihlásenie na prehliadač, ktorý ho začal, a predpona `__Host-` by vyžadovala `Path=/`, čo
  by ju posielalo s každou požiadavkou konzoly. Za TLS má od 4.10.1 názov `__Secure-denis_sso`, takže ju stránka na
  nešifrovanej adrese nemôže nastaviť; prihlásenie, ktoré práve prebieha počas aktualizácie, sa začne znova. Portálová
  cookie MSP už bola `__Host-denis_msp`. API tokeny nie sú cookies a dotknuté nie sú.

## Konzola v prehliadači (4.5)

Čo sama stránka konzoly robí, aby relácia jedného človeka nedosiahla na ďalšieho pri tom istom prehliadači (overené
vlastnými automatickými kontrolami konzoly):

* **Odhlásenie** načíta čerstvú stránku. Keď sa relácia skončí (vypršanie, reset), každé otvorené okno konzoly sa zavrie
  skôr, než sa ukáže prihlasovacia karta, časovače sa zastavia, konverzácia Opýtať sa DENIS a zoznam notifikácií sa
  vyčistia a stránka zabudne, čo načítala. Keď sa v tej istej karte prihlási niekto iný, stránka sa načíta znova. Vynútená
  zmena hesla pri prvom prihlásení má tlačidlo **Odhlásiť sa**.
* **Tajomstvá odchádzajú zo stránky s ich oknom:** heslá napísané do formulára, heslo alebo token agenta ukázaný raz,
  registračný kód a vložený kód spojenia MSP sa odstránia, keď sa okno zavrie alebo relácia skončí.
* **Okno sa nedá zavrieť klávesou Esc, kým jeho požiadavka beží**, a odpoveď požiadavky zavrie len okno, ktoré ju poslalo,
  nikdy okno otvorené neskôr.
* **Program aktualizovaný za otvorenou stránkou** (naplánovaná inštalácia, automatická bezpečnostná aktualizácia, iná karta)
  ukáže „DENIS was updated to … Reload this page to use the new version.“ Rola, oprávnenie vynucovania alebo prístup k
  lokalite zmenené administrátorom ukážu do minúty „Vaše oprávnenia sa zmenili. Načítajte stránku znova a uvidíte, čo smiete robiť.“
* **Technik MSP, ktorého relácia v konzole zákazníka sa skončí**, vidí „Vaša relácia MSP skončila. Otvorte tohto zákazníka znova zo svojej konzoly MSP.“ namiesto vlastného prihlásenia zákazníka.
* **Vaše vlastné pravidlá IT a OT** sa ukladajú nad zoznamom, aký je v tom okamihu uložený, jedno uloženie po druhom: dve
  rýchle uloženia zachovajú obe zmeny a zmena, ktorú urobil iný administrátor od načítania stránky, sa zachová. (Server
  zatiaľ pre tieto zoznamy nemá revíziu; dve uloženia v úplne rovnakom okamihu sa stále môžu navzájom prepísať.)

## Prepojenia jednotného prihlásenia (4.5)

Jednotné prihlásenie sa priraďuje k účtu podľa issuera poskytovateľa identity a `sub` človeka, nikdy podľa e-mailu.

* **Žiadne prihlasovacie údaje v adrese (4.10.0).** Adresa integrácie (skener zraniteľností, Jamf, Microsoft Defender, Active
  Directory, export SIEM / logov, jednotné prihlásenie, lokálny model AI, server poštového kanála) sa odmietne, keď obsahuje
  meno používateľa alebo heslo, aj keď sa integrácia ukladá vypnutá: prihlasovací údaj má vlastné pole, ktoré sa ukladá
  zašifrované a nikdy sa neukazuje. Takto uložená adresa spred toho sa nemení: integrácia funguje ďalej, Stav ju menuje, kým
  ju znova neuložíte, konzola a API ukazujú adresu bez tej časti a záloha bez tajomstiev ju neobsahuje. Záloha či kópia
  urobená skôr ju môže obsahovať, preto to heslo zmeňte. V auditnom zázname riadky nastavení jednotného prihlásenia a AI
  spred 4.10.0 menujú adresu; pri prvom štarte z nej DENIS vyberie meno a heslo, zvyšok riadka nechá, ako bol, a zaznamená,
  koľko riadkov zmenil (`audit.addresses_cleaned`).
* **Zmena nastavení sa pýta, kto ste (4.10.1).** Zapnutie jednotného prihlásenia, iný issuer, client ID alebo client
  secret, ďalšia e-mailová doména alebo presun prepojení (`move_links`) dovolí prihlásiť sa niekomu, kto predtým
  nemohol. Administrátor, ktorého prihlásenie je staršie ako 10 minút, na to zadá svoje heslo (HTTP 403
  `step_up_required`; konzola sa opýta). Vypnutie, odobratie domény a zmena nápisu tlačidla si nežiadajú nič.
  Administrátor, ktorý sa prihlasuje iba jednotným prihlásením, nemá aké heslo zadať: najprv sa prihláste znova
  ([ako](#potvrdenie-jednotným-prihlásením-4101)), alebo, keď je poskytovateľ identity nedostupný, použite lokálneho
  administrátora s heslom, prípadne niektorému heslo vytvorte na serveri príkazom `denis user reset <name>`.
* Od 4.6.2 záloha urobená bez tajomstiev (predvolená) vynecháva tajomstvo klienta z nastavení jednotného prihlásenia, ako
  každý prihlasovací údaj integrácie: po obnove ho vyžiada oznámenie hore v Nastaveniach (*Jednotné prihlásenie*) a jednotné
  prihlásenie funguje znova po jeho zadaní.
  (Overené v kóde, nie na bežiacom systéme: taká kópia stále nesie hranicu kompatibility 77 databázy, z ktorej vznikla, takže
  ju DENIS 4.6.x odmietne, hoci neobsahuje žiadnu zapečatenú hodnotu; záloha databázy s hranicou 77 potrebuje na obnovu
  DENIS 4.7.0 alebo novší, s tajomstvami aj bez nich.)
* Od 4.6.2 musí byť URL issuera adresa `https://`. `http://` sa prijme len pre poskytovateľa na samotnom počítači DENIS
  (`127.0.0.1`, `[::1]`, `localhost`); uložená adresa `http://` iného hostiteľa sa pri prihlásení odmietne, kým sa nezmení na
  `https://`.

* Prvé prihlásenie novej identity vytvorí účet s rolou čitateľ pomenovaný podľa e-mailu a prepojí ho v jednom kroku databázy:
  zlyhanie už nemôže zanechať účet bez prepojenia.
* URL issuera napísaná s koncovou lomkou aj bez nej je jeden issuer (prepojenia uložené starším buildom s lomkou stále
  platia). Od 4.5.2 to platí aj pri prepájaní: identitu, ktorá má majiteľa pod jedným zápisom, nemožno pod druhým prepojiť s
  druhým účtom (prepojenie je jeden databázový príkaz, ktorý mení riadok len pre skutočného majiteľa; `400` pre identitu
  iného účtu).
* Keď lokálny účet s tým istým e-mailom už existuje, prihlásenie sa odmietne a povie to; administrátor identitu prepojí v
  *Používatelia* (alebo `PATCH /api/users/{id}` s `sso_link: {issuer, sub}`, pričom sa pýta heslo administrátora, keď je jeho
  prihlásenie staršie než 10 minút). `sub` je v údajoch používateľa u poskytovateľa identity. Prepojenie sa odstráni rovnako
  (`sso_unlink`).
* Keď sa v *Nastavenia → Prihlasovanie a zabezpečenie* zmení URL issuera (iná cesta tenanta, `http` na `https`), existujúce
  prepojenia si nechajú starý issuer a títo ľudia by boli odmietnutí. Uložte s `move_links: true`, aby sa presunuli na nový
  issuer, ale len keď ide o toho istého poskytovateľa identity: hodnoty `sub` iného poskytovateľa nie sú tí istí ľudia. Od
  4.5.2 sú presun a nová konfigurácia jedna transakcia: zlyhanie nechá oboje, ako bolo, a keď by identita po zjednotení dvoch
  zápisov patrila dvom rôznym účtom (staré prepojenie s lomkou pre jeden účet, nová adresa pre iný), nič sa nezmení, odpoveď
  je `409` s počtom a pokus sa audituje ako `sso.update_refused`. Najprv ich odpojte alebo prepojte znova. Presun sa plánuje z
  uloženého nastavenia, ktoré požiadavka prečítala; transakcia túto hodnotu po získaní zámku nastavenia porovná znova, a keď
  ju medzitým niekto iný zmenil, odpoveď je `409` a nič sa nezapíše (dva presuny, ktoré prečítali ten istý starý issuer,
  nemôžu oba prejsť, takže žiadne prepojenie nezostane pod issuerom, ktorý žiadna konfigurácia neuvádza). Na PostgreSQL prvé
  prihlásenie identity (účet a prepojenie), prepojenie aj presun berú ten istý transakčný zámok pre identitu (oba zápisy
  issuera zdieľajú jej názov) a zámok tabuľky, ktorý presun drží, takže žiadny z nich nerozhoduje na stave, ktorý iný ešte
  nedopísal. Odpojenie je jeden príkaz s kľúčom a čaká na bežiaci presun.
* Verejné prihlásenie (`/api/auth/sso/login` a `/callback`) hovorí s poskytovateľom identity s limitom 5 s na spojenie, 10 s
  na čítanie a 15 s celkovo a **jedna lehota 15 s na volanie** pokrýva každý jeho krok: kontrola politiky názvu issuera,
  discovery, vyhľadanie koncového bodu tokenu a požiadavka o token dostanú každý to, čo predošlé kroky nechali. V procese beží
  najviac 16 takých volaní naraz a 4 pre jedného tenanta; nový štart necháva 4 zo 16 (a jedno zo 4 tenanta) voľné pre
  callbacky, takže záplava štartov nemôže zabrániť ľuďom, ktorí už sú u poskytovateľa identity, vrátiť sa. Nad rozpočet je
  odpoveď hneď `503` s `Retry-After` a odmietnutý štart nespotrebuje 60 štartov tenanta za minútu. Discovery dokument
  poskytovateľa sa ukladá do cache na tenanta a issuera (najviac 64 položiek) a volajúci, ktorí prídu počas jeho sťahovania,
  zdieľajú to jedno sťahovanie. Cache a prebiehajúce sťahovanie sa pozerajú spolu pod jedným zámkom, takže volajúci, ktorý
  cache minul tesne pred koncom cudzieho sťahovania, nájde jeho výsledok namiesto nového sťahovania.
  **Preklady mien** bežia na jednom konečnom poole 4 vlákien resolvera pre celý proces, zdieľanom kontrolou politiky a
  spojením každého volania; volania, ktoré sa pýtajú na to isté meno, zdieľajú jeden preklad. Adresy, ktoré prešli
  odchádzajúcou politikou tenanta, sa uchovajú pre volanie a použije ich spojenie, takže meno sa neprekladá druhýkrát
  (to zároveň zatvára medzeru medzi kontrolou a spojením). Volajúci odíde pri svojej lehote; preklad, ktorý operačný systém
  nikdy nedokončí, drží jedno vlákno poolu až do vlastného časového limitu systému, ale nedrží žiadne volanie ani miesto
  prihlásenia. Keď takéto preklady obsadia všetky 4 vlákna, volanie, ktoré potrebuje nový preklad, sa hneď odmietne s `503`
  (a nepamätá sa ako zlyhanie poskytovateľa). Obmedzenie: preklad mien operačného systému sa nedá prerušiť, takže najviac 4
  vlákna a prihlásenia, ktoré medzitým potrebujú nové meno, sú cenou za pokazený resolver.
  Callback sa najprv overí proti cookie a state, potom sa stiahnu metadáta poskytovateľa a adresa koncového bodu tokenu a až
  potom sa čakajúce prihlásenie spotrebuje: `503` pre nedostatok miesta ho nechá čakať a to isté prepojenie možno otvoriť
  znova. Ak na posledný krok, lokálne prihlásenie (pri prvom prihlásení sa hashuje heslo), nie je miesto (`503`), kód
  poskytovateľa je už spotrebovaný: DENIS drží overenú identitu 60 sekúnd pre ten prehliadač (cookie a tenant sa musia
  zhodovať a nastavenia jednotného prihlásenia ju stále musia dovoľovať) a obnovenie stránky prihlásenie dokončí bez nového
  pýtania sa poskytovateľa; po minúte človek začína znova.
* Účet, ktorý sa prihlasuje jednotným prihlásením, nemá vlastné heslo. Na nastavenie autentifikačnej aplikácie alebo
  passkey (napríklad keď to politika žiada) sa preukáže jednotným prihlásením z posledných 10 minút namiesto hesla;
  pole hesla môže zostať prázdne. Od 4.10.1 sa počíta iba nové prihlásenie u poskytovateľa (ďalšia časť).
* **Odobratie človeka u poskytovateľa identity neukončí jeho prístup do DENIS.** Poskytovateľ sa pýta iba pri
  prihlásení. Vypnite účet aj v DENIS: tým sa skončia jeho relácie, passkeys aj heslo a API tokeny, ktoré
  ten človek vytvoril, prestanú fungovať. Od 4.10.1 voľba *Účty prepojené s
  poskytovateľom sa prihlasujú len cez jednotné prihlásenie* (Nastavenia, Prihlasovanie a zabezpečenie, Jednotné
  prihlásenie; predvolene vypnutá)
  odmieta passkeys a heslá prepojených účtov. Vyžaduje administrátora, ktorý prepojený nie je, pre deň, keď bude
  poskytovateľ nedostupný, a platí aj vtedy, keď je jednotné prihlásenie vypnuté. Kým je zapnutá, posledného takého
  administrátora nemožno prepojiť, vypnúť, znížiť mu rolu ani ho obmedziť na niektoré lokality
  (`sso_only_needs_local_admin`). Koniec prepojenia s MSP stále vypne účet, ktorý vytvoril MSP, aj keď je to ten
  posledný. Poškodené nastavenia (ručná úprava, čiastočne zapísaná kópia) sa rátajú ako zapnutá táto voľba, keď ju DENIS
  v nich nevie prečítať. Ak sa nevie prihlásiť nikto, `denis user add NAME --role admin` na serveri vytvorí nového administrátora, ktorý môže
  nastavenia znova uložiť.
  Bez tejto voľby Stav menuje prepojené účty, ktoré majú aj passkey.
* **Limity prihlásenia (4.10.1).** Účet má najviac tri prihlásenia čakajúce na kód a najviac 50 relácií; nové nahradí
  najstaršie toho istého účtu, nikdy nie iného človeka. Jedna adresa môže začať 20 a jedna sieť IPv6 40 jednotných
  prihlásení za minútu.
* Dočasné heslo nastavené administrátorom jednotnému prihláseniu nebráni (pred prihlásením ním ho stále treba zmeniť).
* Prihlásenie cez poskytovateľa identity nežiada autentifikačný kód (dôkazom je poskytovateľ). Politika „vyžadovať druhý
  krok“ taký účet stále pokrýva: kým nemá autentifikačnú aplikáciu alebo passkey, na každú požiadavku mimo prihlasovacích
  stránok sa odpovie „set up a second sign-in step first“ a jeho nastavenie sa dokazuje jednotným prihlásením z posledných 10
  minút (vyššie).
* Adresu, na ktorú poskytovateľ identity pošle prehliadač späť, zostaví DENIS z požiadavky: `https://`, keď DENIS sám
  podáva TLS alebo beží s `--secure-cookies` (za TLS proxy), inak `http://`, potom meno hostiteľa, ktoré prehliadač
  použil, a `/api/auth/sso/callback`. Stránka nastavení ukazuje adresu, aby ste ju dali poskytovateľovi identity.
* **Pevná návratová adresa (4.10.1, voliteľné).** *Pevná návratová adresa* (Nastavenia, Prihlasovanie a zabezpečenie,
  Jednotné prihlásenie;
  `return_address`) je adresa tejto konzoly, napríklad `https://denis.example.com`. S ňou poskytovateľ vždy dostane
  túto adresu, nech požiadavka prišla pod akýmkoľvek menom, a prehliadač, ktorý otvoril konzolu pod iným menom, začne
  prihlásenie na pevnej adrese. Uložte ju, keď poskytovateľ prijíma návratové adresy voľne (zástupný znak alebo
  predpona). Bez nej sa nič nemení. Musí to byť `https://` (obyčajné `http://` iba pre tento počítač), bez cesty;
  čokoľvek iné sa odmietne (`sso_return_address`). Jej zmena si žiada vaše heslo rovnako ako iný issuer.
* **Požadované údaje v tokene (claims) (4.10.1, voliteľné, predvolene vypnuté).** DENIS môže odmietnuť aj prihlásenie,
  ktorého ID token nehovorí, že e-mailová adresa je overená (`require_email_verified`; kód `sso_email_not_verified`),
  nemenuje váš tenant (`required_tenant`, claim `tid` v Microsoft Entra ID; `sso_wrong_tenant`) alebo nemenuje vašu
  doménu Google Workspace (`required_hosted_domain`, claim `hd`; `sso_wrong_hosted_domain`). Platia aj pre účty, ktoré
  už existujú, preto ich vyskúšajte v druhom prehliadači, kým ste ešte prihlásený. Odmietnutie sa zapíše do auditu ako
  `sso.refused`. Bez nich sa `email_verified: false` odmietne a token bez tohto údaja sa prijme, ako predtým: Entra ID
  ho neposiela (Microsoft ho dokumentuje ako voliteľný claim), preto ho tam nevyžadujte. Hosť vášho tenanta Entra
  nesie `tid` vášho tenanta: údaj o tenante hostí nezastaví.

### Potvrdenie jednotným prihlásením (4.10.1)

Poskytovateľ identity si zvyčajne drží vlastnú reláciu a prehliadač pustí znova bez otázky. Do 4.10.0 také prihlásenie
potvrdilo citlivú zmenu ako každé iné. Teraz účet prepojený s jednotným prihlásením potvrdzuje iba **novým**
prihlásením u poskytovateľa:

* Konzola ukáže *Prihlásiť sa znova*. DENIS pošle prehliadač k poskytovateľovi s `prompt=login` a `max_age=0` (`GET
  /api/auth/sso/login?fresh=1`) a skontroluje čas prihlásenia v podpísanom ID tokene (`auth_time`): nesmie byť spred
  tejto požiadavky, s povolenými 60 sekundami na rozdiel hodín. Požiadavka ide cez prehliadač, takže to, o čo žiadala,
  nič nedokazuje; dokazuje iba token.
* V novej relácii konzoly potom platí 10 minút. Drží sa v pamäti: po reštarte sa DENIS opýta znova.
* Obyčajné jednotné prihlásenie konzolu stále otvorí. Zmenu potvrdí iba vtedy, keď jeho token ukazuje, že sa človek u
  poskytovateľa prihlásil práve vtedy.
* Keď token nemá `auth_time` (kód `sso_auth_time_missing`) alebo ho má starý (`sso_not_fresh`), stránka to povie,
  nikto sa tým neprihlási, relácia, ktorú máte, zostane a do auditného záznamu pribudne `sso.confirm_refused`.
* Heslo alebo passkey, ktoré ten istý účet tiež má, potvrdzujú ako predtým, pokiaľ nie je zapnutá voľba *Účty
  prepojené s poskytovateľom sa prihlasujú len cez jednotné prihlásenie*: potom potvrdzuje iba nové prihlásenie u
  poskytovateľa (aj pre Autopilot), a to aj tam, kde si konzola inak pýta heslo (jej pole vtedy hovorí *jednotné
  prihlásenie, bez hesla*).
* Účet, ktorý vznikol svojím prvým jednotným prihlásením, má heslo, ktoré nikto nepozná. Pri nastavení druhého kroku,
  ktorý vyžaduje politika, nechajte heslo prázdne: namiesto neho sa počíta nové prihlásenie u poskytovateľa.

**Pred aktualizáciou skontrolujte svojho poskytovateľa.** OpenID Connect vyžaduje `auth_time` v tokene, keď sa žiada
`max_age`. Niektorí poskytovatelia to možno potrebujú pre klienta zapnúť (v Microsoft Entra ID je to voliteľný claim
registrácie aplikácie: najlepší odhad, neskúšané). S poskytovateľom, ktorý ho nikdy neposiela, nemôže človek, ktorý má
iba jednotné prihlásenie, potvrdiť citlivú zmenu ani nastaviť druhý krok prihlásenia, ktorý žiada politika. Ponechajte
si lokálneho administrátora s heslom alebo niektorému heslo dajte na serveri príkazom `denis user reset <name>`.
Testované iba s náhradným poskytovateľom, nie so skutočným. SAML nie je postavený, takže jeho `ForceAuthn` sa netýka.

### Tajomstvo klienta jednotného prihlásenia v pokoji (4.7.0)

Do 4.6.x bolo tajomstvo klienta z nastavení jednotného prihlásenia jediným prihlasovacím údajom, ktorý DENIS držal vo
svojej databáze v čitateľnej podobe. Od 4.7.0 sa zapečatí ako každý iný prihlasovací údaj (formát z
[Povýšenie formátu tajomstiev](#povýšenie-formátu-tajomstiev-44): pod dátovým kľúčom tenanta, ktorý chráni `secrets.key`), pri
prvom štarte po povýšení, v jednej transakcii. Stránka nastavení ani jej API tajomstvo nikdy neposielajú späť, zapečatené
ani nie; len hovoria, či je nejaké nastavené. Poskytovateľ identity ho dostane len v požiadavke o token pri prihlásení.
Záloha bez tajomstiev ho vynecháva ako predtým.

**Pri jednotnom prihlásení je to jednosmerné povýšenie pre staršie verzie.** Transakcia, ktorá tajomstvo zapečatí, zvýši aj
hranicu kompatibility databázy (na schému V77, 4.7.0): 4.6.x sa potom nad databázou odmietne spustiť, pretože by
poskytovateľovi identity poslalo zapečatený text ako tajomstvo. Bez tajomstva klienta jednotného prihlásenia sa nič nemení:
hranica zostáva, kde bola, a 4.6.x databázu stále otvorí (aj s agentmi a tenantmi). Pred aktualizáciou: urobte zálohu spolu
so `secrets.key` (bez kľúča sa tajomstvo nedá otvoriť a treba ho zadať znova v *Nastavenia → Prihlasovanie a
zabezpečenie*). Na návrat na 4.6.x: obnovte kópiu urobenú pred aktualizáciou, alebo zastavte DENIS a spustite
`denis secrets undo-v77`, ktorý tajomstvo zapíše späť v čitateľnej podobe a v jednej transakcii zníži hranicu
([Prevádzka](operations.md#návrat-z-v77)); na PostgreSQL to samo neprivedie na verziu, ktorá sa spustí (4.6.x prijíma
najviac schému 72): obnovte `pg_dump` urobený pred aktualizáciou alebo pokračujte ručne krokmi z tej časti. V dvojici na
PostgreSQL pečatí len vedúci uzol; záložný tajomstvo nikdy nečíta, kým nevedie.

Kópie urobené pred aktualizáciou stále držia tajomstvo klienta v čitateľnej podobe: kópia urobená pred migráciou
(`backups/denis-before-<version>-<time>.db`), každá staršia úplná záloha a každý `pg_dump` urobený pred 4.7.0, pokiaľ sa
uchovávajú. Strážte ich rovnako starostlivo ako `secrets.key` a keď už cestu späť nepotrebujete, obnovte tajomstvo klienta u
poskytovateľa identity a nové zadajte v *Nastavenia → Prihlasovanie a zabezpečenie*.

### Čo pri jednotnom prihlásení nebolo overené

DENIS sa prihlasuje cez OpenID Connect tokom authorization code s PKCE. Od 4.9.0 je klient vlastný (do 4.8.x to bola knižnica
`openidconnect`, ktorá potrebuje neudržiavaný crate `chrono`). To, že uplatňuje pravidlá, ktoré uplatňovala knižnica, je
najlepší odhad: oba sa porovnali čítaním zdroja knižnice a testy s náhradným poskytovateľom nižšie boli napísané pre oba a
podľa autorovho tvrdenia bežali na knižnici pred jej odstránením (žiadny commit ich neukazuje zelené na knižnici). Kde sa
4.9.0 od knižnice líši, hovorí to nižšie. Pravidlá:

* Discovery dokument musí uvádzať presne nastaveného issuera (ten istý text vrátane koncovej lomky). Adresy, ktoré uvádza pre
  prehliadač, požiadavku o token a sadu kľúčov, musia byť `https://`; obyčajné `http://` sa berie len pre poskytovateľa na
  tomto počítači, ktorého issuer je sám obyčajná adresa `http://` na tomto počítači (od 4.9.0; knižnica to nekontrolovala).
  Sada kľúčov sa číta z jej `jwks_uri`; kľúč, ktorý DENIS nedokáže prečítať, sa preskočí a sada s viac než 64 kľúčmi sa
  odmietne (od 4.9.0). Keď token uvádza `kid`, ktorý sada v cache nemá, sada sa hneď stiahne znova, najviac raz za minútu (od
  4.9.0; predtým sa kľúč, ktorý poskytovateľ práve vymenil, odmietal až desať minút).
* ID token musí byť podpísaný algoritmom, ktorý discovery dokument poskytovateľa uvádza. `none` a šifrované tokeny sa
  odmietajú, rovnako hlavička s `cty` alebo `crit` či iný `typ` než JWT alebo JOSE. HS256, HS384 a HS512 sa overujú len
  tajomstvom klienta (pravidlo OpenID Connect pre klienta s tajomstvom), nikdy zverejneným kľúčom, a len keď je tajomstvo
  klienta aspoň také dlhé ako hash: 32, 48 alebo 64 bajtov (RFC 7518, časť 3.2; od 4.9.0 kratšie tajomstvo spôsobí zlyhanie
  takého tokenu). Pre RS256, RS384, RS512, PS256, PS384, PS512, ES256, ES384 a EdDSA s Ed25519 je kľúčom ten s `kid` tokenu,
  určený na podpisy, typu algoritmu; musí pasovať presne jeden kľúč. Prijímajú sa kľúče RSA od približne 2048 bitov (spodná
  hranica počíta celé bajty, takže prejde aj o pár bitov menej) po 4096 bitov (do 4.8.x sa kratší kľúč neodmietal).
* Issuer musí byť ten nastavený, audience musí obsahovať id klienta a nič iné, nonce musí byť z tohto prihlásenia a `exp` musí
  byť neskôr než teraz, bez tolerancie odchýlky hodín. `iat` musí byť číslo, ale s hodinami sa neporovnáva, a `nbf` sa nečíta
  (ako predtým). `sub` musí byť prítomné, neprázdne a najviac 255 bajtov (OpenID Connect Core, časť 2; od 4.9.0).

Jeho testy pokrývajú to, čo nepotrebuje skutočného poskytovateľa: nastavenia a ich kontroly, čakajúce prihlásenia (jednorazové
použitie, vypršanie, cookie prehliadača, limity vyššie), vytváranie a prepájanie účtov, limity a časové limity a celé
prihlásenie proti náhradnému poskytovateľovi na tomto počítači, ktorý podpisuje ID tokeny kľúčmi, ktoré test vytvorí (ES256,
ES384, EdDSA a HS256: vypršaný, nesprávna audience, issuer alebo nonce, `none`, kľúč mimo sady, neuvedený algoritmus sa
odmietajú). Algoritmy RSA sa overujú od JSON sady kľúčov cez výber kľúča po podpis proti zverejneným podpisom vytvoreným
inde: RFC 7520 (RS256 a PS384) a pre RS384, RS512, PS256 a PS512 podpisom toho istého textu tým istým kľúčom vo vlastných
testoch knižnice. Žiadny token RSA sa v teste nepodpisoval, takže žiadny token RSA neprešiel celým náhradným prihlásením.
Preto:

* **Výmena so skutočným poskytovateľom identity tu neprebehla**: discovery, presmerovanie, požiadavka o token a overenie
  skutočného podpísaného ID tokenu vrátane toho, že sa nesprávny alebo vypršaný ID token odmietne. Skôr než sa naň
  spoľahnete, urobte jedno úplné prihlásenie proti svojmu poskytovateľovi (kontajner Keycloak alebo bezplatný Google Cloud
  OAuth klient nič nestoja).
* **Návratová adresa cez reverzný proxy nebola otestovaná.** Zostavuje sa z mena hostiteľa požiadavky, ako je opísané vyššie;
  za proxy skontrolujte, že DENIS dostane meno hostiteľa prehliadača a že `--secure-cookies` je nastavené, keď proxy hovorí
  `https://`, inak sa adresa poslaná poskytovateľovi líši od tej na stránke nastavení.

## Passkeys

Ktokoľvek si môže k vlastnému účtu pridať passkeys (kliknite na svoje meno v hlavičke → **Môj účet**) a potom sa prihlasovať
odtlačkom prsta, tvárou, PIN-om zariadenia alebo bezpečnostným kľúčom, bez hesla, ktoré by bolo treba písať alebo ktoré by
sa dalo vylákať.

* **Overený, nielen prítomný.** Passkey sa prijme len, keď autentifikátor overil človeka (biometria alebo PIN), takže
  prihlásenie passkeyom je v skutočnosti dva faktory v jednom.
* **Viazaný na vašu adresu.** Passkey funguje len na adrese zadanej cez `--public-url https://denis.example.com` (prehliadač
  ho inde odmietne a DENIS kontroluje aj pôvod). Bez `--public-url` passkeys fungujú len pri otvorení
  `http://localhost`. Adresa je nastavená, nikdy sa neberie z hlavičiek požiadavky.
* **Čo sa ukladá:** id údaja a *verejný* kľúč. Únik databázy neodhalí nič, čím by sa dalo prihlásiť.
* Prijíma sa: ES256 (ECDSA P-256), ktorý podporuje každý platformový autentifikátor aj bezpečnostný kľúč; atestácia sa
  nežiada a neprijíma, takže niet žiadneho certifikátu zariadenia, ktorému by sa malo dôverovať. Počítadlo, ktoré ide dozadu
  (naklonovaný kľúč), sa odmieta; autentifikátory, ktoré nepočítajú (synchronizované passkeys), sú v poriadku.
* **Pridanie passkey** si pýta heslo a od 4.10.1 aj aktuálny kód autentifikačnej aplikácie (alebo obnovovací kód,
  ktorý sa tým spotrebuje), keď účet aplikáciu má: passkey prihlasuje bez aplikácie, takže samotné heslo ho nepridá.
  Kód potvrdený v tejto relácii za posledných 10 minút sa počíta. To isté platí, keď passkey vyžaduje politika a
  človek pridáva prvý.
* Passkey nemôže preskočiť čakajúcu zmenu hesla, nemôže prihlásiť vypnutý účet, je obmedzovaný rýchlosťou ako heslá a každá
  registrácia, odstránenie a prihlásenie je v auditnom zázname.
* **Stratené zariadenie:** človek ho odstráni v *Passkeys*; administrátor môže odstrániť *všetky* passkeys používateľa
  (`DELETE /api/users/{id}/passkeys`), alebo na serveri `denis user reset-passkeys <name>` (4.5: odstráni každý passkey a
  odhlási účet; cesta späť, keď sa zmenilo meno konzoly a nikto nemôže použiť passkey). Od 4.5 odstránenie passkeys aj
  ukončuje relácie: odstránenie administrátorom odhlási človeka všade a odstránenie vlastného passkey ukončí každú inú
  reláciu účtu (táto zostane). Odstránenie posledného druhého kroku, kým politika autentifikačnej aplikácie nejaký vyžaduje,
  sa odmietne (`409`), aj keď sa autentifikačná aplikácia v tom istom okamihu vypína v inej karte. Heslá fungujú ďalej,
  pokiaľ administrátor nezapne **prihlásenie len passkeyom** (*Nastavenia → Prihlasovanie a zabezpečenie*, pre administrátorov
  alebo všetkých). Vynucuje to konzola, nielen prihlasovacia stránka: keď pokrytý účet raz pridal passkey, jeho heslo
  prestane otvárať reláciu; kým žiadny nepridal, heslo stále prihlási, ale každá iná požiadavka sa odmietne s
  `passkey_required` (HTTP 403) a konzola najprv žiada o pridanie passkey (API tokeny dotknuté nie sú). Požiadavka sa
  uplatňuje len tam, kde sú passkeys zapnuté (`--public-url`, alebo konzola otvorená ako `http://localhost`), lebo inak by sa
  nedala splniť. Ak administrátor obnovil heslo účtu, človek sa stále môže prihlásiť passkeyom a obnovené heslo nahradí
  náhodné, ktoré nikto nepozná. Od 4.5 sa požiadavka dá zapnúť len tam, kde sú passkeys dostupné (inak `400`).
* **Keď už passkeys nemôžu fungovať (4.5).** Ak sa DENIS spustí bez `--public-url` (a nie na loopbacku), alebo sa zmení
  verejné meno hostiteľa, uložené passkeys sa prihlásiť nedokážu (passkey je viazaný na hostiteľa, pre ktorý vznikol). Účet
  obmedzený na passkeys sa potom znova prihlasuje heslom (s krokom autentifikačnej aplikácie, ktorý politika žiada) namiesto
  vymknutia; log raz povie prečo. DENIS si pamätá hostiteľa, pre ktorého passkeys vznikli (nastavenie `passkey.rp_id`,
  zapísané pri prvej kontrole, každej registrácii a každom prihlásení passkeyom). Pridanie passkey na novej adrese účet opäť
  obmedzí na passkey.
* Počítadlo podpisov passkey sa posúva len z hodnoty, proti ktorej bolo skontrolované, v jednom kroku databázy: z dvoch
  prihlásení s tým istým počítadlom (skopírovaný autentifikátor) sa jedno odmietne.
* Overené softvérovým autentifikátorom proti celému protokolu (podvrhnuté, prehraté, neoverené, klonované a odpovede s
  nesprávnym pôvodom sa všetky odmietajú) a v prehliadači so simulovaným autentifikátorom. Zatiaľ neoverené s fyzickým
  bezpečnostným kľúčom ani telefónom.

## Autentifikačná aplikácia (TOTP)

Ktokoľvek si môže k vlastnému účtu pridať druhý krok: *Môj účet* → **Autentifikačná aplikácia** → *Nastaviť*. DENIS sa znova
opýta na heslo, ukáže QR kód (a kľúč na ručné zadanie) pre ľubovoľnú autentifikačnú aplikáciu (Google Authenticator,
Microsoft Authenticator, Authy, 1Password, Aegis…: štandard RFC 6238, 6 číslic, 30 sekúnd) a zapne ho až potom, čo človek
zadá správny prvý kód. Desať **obnovovacích kódov** sa ukáže raz.

* **Pri prihlásení** správne heslo získa len krátkodobý (5 minút) jednorazový *lístok*; relácia príde, keď je správny kód.
  Každý kód funguje **raz** (kód videný cez plece sa nedá prehrať), hodiny trochu napred alebo pozadu sa tolerujú (jeden
  30-sekundový krok oboma smermi) a obnovovací kód funguje raz.
* **Hádanie je obmedzené.** Nesprávne kódy sa proti účtu počítajú s tým istým narastajúcim zablokovaním ako nesprávne heslá,
  päť nesprávnych kódov zruší lístok a správne heslo toto počítadlo **neresetuje**, takže opätovné zadanie hesla nemôže
  hádanie začať znova. Nesprávne pokusy sa počítajú aj na adresu klienta. Objavujú sa v auditnom zázname
  (`auth.mfa_failed`), rovnako ako zapnutie či vypnutie, nové obnovovacie kódy a použitie obnovovacieho kódu.
* **Passkeys** už sú dva faktory (zariadenie plus odtlačok alebo PIN), takže prihlásenie passkeyom žiadny kód nežiada.
* **Citlivé akcie znova žiadajú heslo**: nastavenie, vypnutie a nové obnovovacie kódy (posledné potrebujú aj aktuálny kód).
* **Vyžadovanie.** *Nastavenia* → **Prihlasovanie a zabezpečenie**: vyžadovať druhý krok (autentifikačnú aplikáciu *alebo*
  passkey) od nikoho, od administrátorov alebo od všetkých. Od koho sa vyžaduje a žiadny nemá, je pri ďalšej požiadavke
  požiadaný o nastavenie a nič iné nefunguje, kým to neurobí (API tokeny dotknuté nie sú). Kým je vyžadovaný, človek si
  nemôže vypnúť jediný druhý krok. Od 4.6.2 sa človek, na ktorého sa požiadavka vzťahuje a ktorého jediným druhým krokom je
  passkey (nezapnutá autentifikačná aplikácia), prihlasuje passkeyom: na samotné heslo sa odpovie ako na nesprávne, ako pri
  účte obmedzenom na passkeys. Kde passkeys pri tomto štarte fungovať nemôžu (žiadna verejná adresa, alebo nová, pre ktorú
  nevznikli), cestou dnu je opäť heslo s kódom, ktorý požiadavka žiada.
* **Stratený telefón:** administrátor resetuje autentifikačnú aplikáciu človeka (*Používatelia* → *Obnoviť*, alebo
  `DELETE /api/users/{id}/totp`); človek sa odhlási, prihlási sa heslom (alebo passkeyom) a nastaví ju znova. Keď sa už
  nikto, kto by to mohol urobiť, prihlásiť nedokáže, rovnaký reset je na príkazovom riadku hostiteľa:
  `denis user reset-mfa <name>` (SQLite s `--db`, PostgreSQL s tým istým `--database-url` ako `denis run` a heslom v
  `DENIS_DATABASE_PASSWORD`). Audituje sa ako reset v konzole.
* **Čo sa ukladá.** Kód sa nedá overiť proti hashu, takže samotné tajomstvo sa musí uchovať. Od 4.2 sa ukladá
  **zapečatené**: zašifrované (AES-256-GCM) tým istým dátovým kľúčom ako prihlasovacie údaje integrácií, ktorý žije v
  `secrets.key` v dátovom adresári a nikdy v databáze, a je viazané na vlastný účet (zapečatené tajomstvo skopírované na iný
  účet nefunguje). Kópia alebo záloha samotnej databázy preto nevyrobí žiadne kódy. Kópiu `secrets.key` uchovávajte bezpečne
  a **oddelene** od záloh databázy (nie na tom istom mieste ani v tom istom archíve): obnova ju potrebuje, pretože databáza
  obnovená bez zodpovedajúceho kľúča neotvorí tajomstvá autentifikátora (ani prihlasovacie údaje integrácií). Tajomstvo sa
  ukáže raz, pri nastavení, a už sa nikdy nevráti. Obnovovacie kódy sa ukladajú len ako solené hashe Argon2id (od 4.10.0;
  nasledujúci bod), bez `secrets.key`, takže fungujú, aj keď sa ten súbor stratí.
* **Obnovovacie kódy od 4.10.0.** Kódy vytvorené pred 4.10.0 fungujú ďalej. DENIS ich sám prevedie do súčasnej uloženej
  podoby asi minútu po štarte (po aktualizácii: po potvrdení novej verzie), po jednom človeku; použité kódy zostávajú použité
  a nikto nemusí robiť nič. Prerušená konverzia pokračuje pri ďalšom štarte alebo do hodiny. Záloha spred 4.10.0 obsahuje
  skoršiu podobu; dá sa obnoviť ako predtým a prevedie sa rovnako. Po **návrate na staršiu verziu** tá verzia prevedené
  obnovovacie kódy a kódy vytvorené s 4.10.0 odmieta: pozri
  [Obnovovacie kódy po návrate](operations.md#záchranné-kódy-po-návrate-4100).
* **Povýšenie zo staršej verzie.** Tajomstvá uložené pred 4.2 sa zapečatia raz pri prvom štarte 4.2 (v jednej transakcii; v
  dvojici na PostgreSQL nezáleží, ktorý uzol štartuje prvý). Dovtedy, a ak pečatenie zlyhá (zapíše sa do logu a skúsi sa pri
  ďalšom štarte), fungujú tak, ako sú, takže nikto nie je vymknutý. `denis serve` a `denis demo` ich nikdy nepečatia: často
  otvárajú kópiu alebo databázu inej inštalácie s vlastným dátovým adresárom.
* **Kópie urobené pred povýšením.** Keď živá databáza už nedrží žiadne tajomstvo v čitateľnej podobe, DENIS raz prejde
  vlastný priečinok `backups`: naplánované a ručné zálohy dostanú rovnaké zapečatenie na mieste (ich dátum sa
  zachová), takže tajomstvá už nedržia čitateľné. Kópie, ktoré urobil aktualizátor pred aktualizáciou
  (`denis-before-…`, aj tie tenantov pod `backups/tenants/`), zostávajú presne tak, pretože existujú, aby tú
  aktualizáciu zvrátili, a staršia verzia zapečatené tajomstvá nevie čítať; Stav ich menuje, kým ich neodstráni
  preriedenie aktualizátora (alebo vy). Keď už cestu späť nepotrebujete, zmažte ich. Na zapečatenie tajomstiev v
  naplánovaných a ručných zálohách kedykoľvek sami spustite `denis user scrub-backups` (s `--data-dir` inštalácie);
  vypíše, čo zmenil, a dá sa spustiť znova. `denis user scrub-backups --include-update-copies` zapečatí aj kópie spred
  aktualizácie: urobte to, len keď sa už nepotrebujete vrátiť na staršiu verziu, pretože potom návrat na takú kópiu
  nedokáže čítať autentifikačné aplikácie a každý si ich nastaví znova. Od 4.10.1 dostanú rovnaké zapečatenie aj
  zálohy, ktoré si urobil sám tenant, raz pri štarte tenanta a týmto príkazom. Toto nedosiahne: na kópie, ktoré ste si
  sami urobili inde, na zálohy zákazníkov nahraté u MSP (`backups/from-agents/`, nikdy sa neotvárajú) a na PostgreSQL
  na write-ahead log, jeho archív WAL, staršie základné zálohy a streaming repliky, ktoré môžu staré hodnoty držať aj
  po `VACUUM (FULL)`: po povýšení ich vymeňte (alebo chráňte ako databázu).
* **Ak sa `secrets.key` stratí alebo nahradí.** Ako pri prihlasovacích údajoch integrácií sa potom zapečatené tajomstvo nedá
  prečítať. Jedna inštalácia sa stále spustí (pre tajomstvo autentifikátora sa štart nikdy nezastaví a tajomstvo sa nikdy
  neodstraňuje) a log a stránka Stav menujú dotknuté účty; ich kódy autentifikátora sa odmietajú: títo ľudia sa prihlásia
  obnovovacím kódom alebo passkeyom, alebo im administrátor resetuje autentifikačnú aplikáciu a nastavia ju znova.
  `denis user reset-mfa --unreadable` resetuje všetky také účty naraz z hostiteľa. To isté nastane pri účte v databáze alebo
  tenantovi importovanom z inej inštalácie; import tenanta tieto účty menuje vo svojom auditovanom oznámení „zadajte znova“.
* **Dvojica na PostgreSQL.** Oba uzly musia vždy používať **ten istý** `secrets.key`. Prvý uzol, ktorý sa spustí, zapíše do
  zdieľanej databázy kontrolnú hodnotu svojho kľúča (HMAC pevného textu pod kľúčom, ktorý o ňom nič neprezradí); uzol s iným
  kľúčom sa odmietne spustiť skôr, než čokoľvek zapečatí alebo otvorí, a stránka Stav bežiaceho uzla ho menuje. Pozri
  [Vysokú dostupnosť](high-availability.md#čo-musia-oba-uzly-zdieľať).
* **Dátové kľúče tenantov (4.4, základ).** Hierarchia kľúčov má dve úrovne. Hlavný kľúč je `secrets.key`, súbor mimo každej
  databázy. Každý tenant dostane vlastný náhodný dátový kľúč uložený vo vlastnej databáze toho tenanta ako nastavenie
  `secrets.dek`, **zašifrovaný hlavným kľúčom**; bez `secrets.key` sa nedá prečítať. Tajomstvá sa potom ukladajú ako hodnoty
  `enc2:`, zašifrované dátovým kľúčom tenanta, s tenantom a názvom nastavenia viazanými v šifrovaní: hodnota skopírovaná k
  inému tenantovi alebo nastaveniu sa neotvorí. Existujúce hodnoty `enc1:` sa otvárajú naďalej. DENIS existujúcu inštaláciu
  presunie do tohto formátu sám pri prvom štarte tejto verzie, v jednom kroku, všetky hodnoty alebo žiadnu (pozri
  [Povýšenie formátu tajomstiev](#povýšenie-formátu-tajomstiev-44)). Oba kľúče možno na požiadanie zmeniť bez straty tajomstva
  a kópiu hlavného kľúča možno uchovať pod heslovou frázou, ktorú napíšete (pozri [Správu kľúčov](key-management.md)). Pred
  čím to chráni: pred tým, že export či záloha tenanta otvorí tajomstvá iného tenanta, a pred hodnotou skopírovanou medzi
  tenantmi v jednej databáze. Pred čím nechráni: pred niekým s rootom na hostiteľovi DENIS, výpisom pamäte bežiaceho procesu
  ani niekým, kto má databázu aj `secrets.key`. **Čo zálohovať:** `secrets.key` (oddelene od záloh databázy) a databázu,
  ktorá obsahuje riadok zašifrovaného dátového kľúča. Záloha, ktorá tajomstvá vynecháva, stále obsahuje riadok zašifrovaného
  dátového kľúča. **Ak sa `secrets.key` stratí**, dátové kľúče sa nedajú otvoriť, takže každý prihlasovací údaj integrácie a
  autentifikačnú aplikáciu každého tenanta treba zadať znova; zoznam zariadení a história dotknuté nie sú. `secrets.key` je
  jediný súbor, ktorý nikdy nesmiete stratiť.
* **Operátori MSP.** Tajomstvá autentifikátorov operátorov konzoly MSP sa už ukladali zapečatené rovnako. Od 4.2 sa posledný
  prijatý krok kódu každého autentifikátora operátora uchováva v riadiacom úložisku, takže kód operátora funguje raz aj cez
  reštart a keď ho dve požiadavky nesú naraz.

## Povýšenie formátu tajomstiev (4.4)

Každé tajomstvo, ktoré DENIS ukladá (prihlasovacie údaje integrácií, heslá kanálov notifikácií, AI kľúče, SNMP community,
autentifikačné aplikácie vašich používateľov, kľúče Autopilota a push odbery), je zašifrované. Do 4.3 boli všetky
zašifrované priamo kľúčovým súborom `secrets.key` (formát `enc1:`). Od 4.4 má každý tenant vlastný dátový kľúč uložený v
databáze toho tenanta a sám zašifrovaný `secrets.key`; tajomstvá sa šifrujú dátovým kľúčom (formát `enc2:`). `secrets.key`
zostáva jediným súborom, ktorý nikdy nesmiete stratiť.

**Čo sa stane pri prvom štarte 4.4.** DENIS vytvorí dátový kľúč tenanta a prešifruje každé tajomstvo tej databázy v **jednej
transakcii**: všetky alebo žiadne. Nemusíte robiť nič a nič sa nepýta. Štart sa badateľne nespomalí: prečíta každé
tajomstvo raz, zašifruje ho znova a zapíše naraz (najlepší odhad: pri bežnej inštalácii výrazne pod sekundou, pri tisícoch
autentifikačných aplikácií pár sekúnd; na veľkých nemerané). Druhý štart už nemá čo robiť. V dvojici na PostgreSQL to robí
len uzol, ktorý drží vedenie, nikdy čakajúci; agent migruje vlastnú databázu a tenant svoju. Log hovorí, čo sa presunulo
(„sealed values moved to per-tenant data keys: ...“, len počty) a auditný záznam má položku `secrets.migrate`.

**Najprv urobte zálohu.** Pred aktualizáciou spustite `denis backup` (alebo skopírujte súbor databázy spolu so `secrets.key`
na miesto, ktoré nie je ten istý archív). Aktualizácia sama tiež uchová kópiu databázy spred aktualizácie. Tú kópiu obnovíte
pri návrate na staršiu verziu; vznikla pred presunom, takže je v starom formáte.

**Pozrite sa, skôr než sa to stane.** `denis secrets migrate --dry-run` (s rovnakými `--db`, `--data-dir` a na PostgreSQL
`--database-url` ako `denis run`) spočíta, čo by sa zmenilo, podľa druhu a nič nezapíše, ani dátový kľúč.
`denis secrets migrate` urobí presun ručne (najprv zastavte DENIS); spustiť ho dvakrát neškodí.

**Ak sa presunúť nedá.** Jedno tajomstvo, ktoré sa neotvorí (napríklad autentifikačná aplikácia účtu, ktorého tajomstvo
zapečatil `secrets.key` inej inštalácie, alebo tajomstvo konektora po importovanom tenantovi), zastaví celý presun: nič sa
nezmení, ani dátový kľúč. DENIS sa potom **napriek tomu spustí v starom formáte**, ktorý číta každá staršia verzia, dôvod
zapíše do logu a auditného záznamu a na stránke Stav ukazuje varovanie, kým štart neuspeje. Je to zámer. Úložisko je potom
celé v starom formáte, čo je úplný a podporovaný stav, a dôvody, ktoré môžu presun zastaviť, sú veci, na ktoré staršie verzie
len upozorňovali; odmietnuť pre ne štart by z varovania urobilo výpadok. To, pri čom by bolo čítanie nebezpečné, štart
odmietne ako predtým (dátový kľúč, ktorý `secrets.key` nedokáže otvoriť, tajomstvo konektora alebo pole, ktoré sa neotvorí,
tajomstvo vo formáte, ktorý táto verzia nepozná). Odstráňte príčinu (resetujte autentifikačnú aplikáciu toho účtu alebo
zadajte ten prihlasovací údaj znova) a reštartujte.

**Návrat na staršiu verziu.** Staršia verzia nevie čítať `enc2:`. Doklad: overené v zdroji 4.3.0, ktorý hodnotu
nezačínajúcu `enc1:` berie ako čitateľný text a zašifruje ju ešte raz, takže uložené tajomstvo by sa stalo textom nového
formátu a každá integrácia, ktorá ho používa, by zlyhala. Bezpečné sú dve cesty späť:

1. **Obnovte kópiu**, ktorú DENIS urobil pred aktualizáciou (alebo vlastnú zálohu spred nej), spolu s jej `secrets.key` a
   spustite na nej staršiu verziu. Nič iné netreba.
2. **Preveďte na mieste.** Zastavte DENIS, urobte zálohu a potom spustite `denis secrets downgrade-envelope` (rovnaké voľby
   ako vyššie; `--dry-run` ukáže počty). V jednej transakcii zašifruje každú hodnotu `enc2:` opäť ako `enc1:`, zmaže dátový
   kľúč a povie to na obrazovke. Potom spustite staršiu verziu. Ak nechcete, aby sa presun urobil znova, na tejto databáze
   4.4 znova **nespúšťajte**.

**Zálohy a import tenanta.** Záloha, ktorá tajomstvá vynecháva (predvolená), sa vnútri kópie vracia do starého formátu, takže
sa dá obnoviť na ľubovoľnej inštalácii ako predtým; autentifikačné aplikácie v nej sa otvoria len s `secrets.key`, ktorým
boli zapečatené. Kópia databázy PostgreSQL urobená cez `pg_dump` sa neprevádza: obsahuje dátový kľúč a otvorí sa len so
`secrets.key` jej inštalácie a štart s iným ho odmietne so správou, ktorá súbor menuje. Import tenanta najprv kópiu vráti do
starého formátu, kým ešte nesie staré meno tenanta, potom jej dá nové meno; jej tajomstvá sa pri ďalšom štarte zašifrujú
znova pod dátovým kľúčom nového tenanta. Pre kópiu z inej inštalácie (iný `secrets.key`) platí pravidlo ako vždy: čo sa
nedá otvoriť, sa odstráni a uvedie v časti „zadajte znova“.

**Nepresunuté na dátový kľúč.** Relay token spojenia MSP a tajomstvá autentifikátorov a kľúče spojení operátorov konzoly MSP
(riadiace úložisko) zostávajú v starom formáte, zapečatené priamo hlavným kľúčom, a fungujú ďalej. Zmena dátového kľúča
tenanta, zmena `secrets.key`, kópia hlavného kľúča chránená heslovou frázou a presun tenanta s jeho tajomstvami sú opísané v
[Správe kľúčov](key-management.md). Zmena hlavného kľúča pokrýva aj tieto hodnoty.

## Kontrolný zoznam zabezpečenia

- [ ] HTTPS zapnuté (predvolene), CA dôveryhodná alebo nainštalovaný vlastný certifikát; nikdy `--no-tls` v sieti.
- [ ] Príjmový port chránený firewallom len na adresy agentov, a TLS/VPN pred ním, ak prechádza nedôveryhodnými sieťami.
- [ ] Spúšťať ako neprivilegovaný používateľ s capabilities (systemd unit to robí); adresár databázy `0700`.
- [ ] Nastaviť `--public-url` a nechať ľudí pridať passkey alebo autentifikačnú aplikáciu; vyžadovať druhý krok (*Nastavenia* → *Prihlasovanie a zabezpečenie*), alebo pre administrátorov prihlásenie len passkeyom.
- [ ] Rozhodnúť, ktoré z vyššie uvedených predvolených odchádzajúcich spojení chcete, a zvyšok vypnúť.
- [ ] Osobitné menné účty; predvolene *čitateľ*; len pár administrátorov; prezerať auditný záznam.
- [ ] Meniť tokeny agentov pri zmene personálu alebo hardvéru; odvolávať tokeny vyradených agentov.
- [ ] Ak zapnete vstup syslog: uveďte len adresy, ktoré posielajú, uprednostnite TCP alebo TLS pred UDP, držte ho v sieti správy a skontrolujte retenciu a strop riadkov.
- [ ] Zálohovať databázu; vyskúšať obnovu.
- [ ] Udržiavať program aktuálny; spúšťať `cargo audit` vo svojom build pipeline.
- [ ] V sieťach OT: len zrkadlový port, `--profile ot`, výnimky pre čokoľvek krehké.

## Vykonané overenia

* Jednotkové a integračné testy (asi 12 700) vrátane negatívnych testov: neautentifikovaný prístup na každú trasu,
  každá rola na každý druh trasy, príznaky relácie/cookie, zablokovanie, CSRF hlavička, rebinding, viazanie a odvolávanie
  tokenov, limity API tokenov, nepriateľské CSV/HTML, tajomstvá nikdy nevrátené žiadnym koncovým bodom nastavení.
* Fuzz testovanie riadené pokrytím (libFuzzer) so 43 cieľmi nad parsermi nedôveryhodného vstupu: zachytené rámce a celá cesta
  zachytávacieho vlákna pre rámec, odpovede prihlásenia passkey, kanál životného cyklu výrobcov, zrkadlové tunely (ERSPAN,
  GRE, VXLAN, Geneve), odpovede DNS, hlásenie agenta, surový výpis SNMP, dekodéry priemyselných protokolov (vrátane čítačov
  vrstvy 2 a BER a skladania IP fragmentov), nahrané súbory SCL, rozširujúce hlavičky IPv6 a správy o identite, odpovede SNMP a
  SNMPv3, bannery zariadení, parsery odpovedí vynucovacích konektorov, kanál správy MSP, zoznamy hrozieb, účtovanie RADIUS, syslog a import CSV
  zariadení. Štrnásť z prvých 23 bežalo v roku 2026 asi po päť minút (pre ostatné, ako zrkadlové tunely, skladanie IP fragmentov a kanál MSP, taký beh
  zaznamenaný nie je) a našli dva skutočné pády v prvých ôsmich cieľoch (banner a hex reťazec SNMP odrezaný vnútri
  viacbajtového znaku), oba opravené; pre ostatné sa nezaznamenal žiadny pád. Päť minút je skúška na dym, nie záruka: dlhšie
  behy sa nerobili. Testy nepriateľských rámcov a zotavenia (asi 150 poškodených rámcov, 150 000 mutácií, poškodené alebo
  nadmerné súbory zachytávania a databázy) bežia s bežnými testami.
* `cargo audit` proti databáze upozornení RustSec, pri každom behu CI, nad približne 410 cratmi v `Cargo.lock`.
* Existuje politika koordinovaného zverejňovania (`SECURITY.md` v repozitári: súkromné hlásenie zraniteľností na GitHube).
* Zatiaľ neurobené (urobte pred predajom): nezávislý penetračný test a revízia nasadenia s TLS proxy, ktoré chcete dodávať.

## Poznámky pre penetračných testerov

* Rozsah: UI/API na porte 8080, príjem agentov na 8081 (ak je zapnutý), CLI a súbor databázy na hostiteľovi a parsery
  paketov (posielajte vytvorené rámce na záznamové rozhranie).
* Navrhované účty: jeden na rolu (`denis user add …`). `--insecure-no-auth` musí *chýbať*; na adresách mimo loopbacku sa
  odmieta.
* Čo vyskúšať: obídenie autorizácie metódou/cestou/veľkosťou písmen, fixácia a opätovné použitie relácie po odhlásení či
  zmene hesla, CSRF bez hlavičky `X-Denis`, hry s hlavičkou `Host`, nadmerný či hlboko vnorený JSON, náklady v CSV importe,
  uložené XSS cez hostname/reťazce mDNS/SSDP/LLDP, hádanie tokenu na príjme, poškodené rámce ARP/DHCP/mDNS, slučky kompresie
  mien DNS, vyčerpanie zdrojov (veľa hostiteľov/tokov/konverzácií). Očakávané správanie je čisté odmietnutie bez pádu; hranice
  existujú pre hostiteľov, toky, konverzácie, veľkosť požiadavky, riadky CSV a uloženú históriu.

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa kedysi tlačili na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popisom, ktorý vysvetľuje; „Viac v dokumentácii“ v ňom vedie sem.

* Umožnite ľuďom prihlasovať sa cez poskytovateľa identity (Entra ID, Okta, Google Workspace, Keycloak, čokoľvek, čo hovorí OpenID Connect) namiesto lokálneho hesla. Prvé prihlásenie identity jej automaticky vytvorí účet s rolou čitateľ podľa e-mailu; rolu mu neskôr zvýšite ako každému inému účtu. Ak e-mail už patrí inému lokálnemu účtu, prihlásenie sa odmietne, kým ich administrátor výslovne neprepojí. Lokálne účty vrátane prvého hesla administrátora fungujú popri tom ďalej.
* Voliteľné, s vlastným kľúčom: DENIS môže používať poskytovateľa AI, ktorého nastavíte, pre rastúcu sadu samostatne zapínateľných funkcií nižšie. Každé volanie sa účtuje vášmu vlastnému účtu u zvoleného poskytovateľa — DENIS nič z toho neprevádzkuje ani nehostuje sám. Posiela sa len kompaktný, už spracovaný kontext (vlastné zhrnutie a dôvody upozornenia, popis zariadenia) — nikdy surová prevádzka, nikdy viac, než skutočne potrebuje zapnutá funkcia.
* Záznam rozhodnutí zaznamenáva, kto potvrdil, vyriešil alebo znova otvoril ktoré upozornenie alebo incident, kedy a prečo. Má vlastnú dobu, nezávislú od nastavenia vyššie: zostáva aj po zmazaní samotných upozornení a incidentov. 90 až 3650 dní; 1095 (3 roky) je predvolené. Zadajte 0, ak ho chcete uchovávať navždy. Obsahuje mená používateľov a poznámky, ktoré ľudia napísali, a žiadne iné osobné údaje.
* Hrubá predstava, ako veľmi sa tieto funkcie skutočne používali — počet volaní a, keď ho vlastná odpoveď poskytovateľa uviedla, počet tokenov. Nie je to presná fakturačná informácia; na to si pozrite prehľad svojho poskytovateľa.
* Pridáva k upozorneniam a zisteniam tlačidlo „Vysvetliť pomocou AI“: jedno zhrnutie v bežnej reči na kliknutie. Nikdy automaticky — volá sa len po kliknutí a posiela len vlastné zhrnutie, dôvody a popis zariadenia toho jedného upozornenia alebo zistenia. Od 4.6.0 prompt upozornenia nesie aj vlastný opis DENIS každej adresy, ktorú upozornenie menuje (najviac 12): vlastná adresa tohto zariadenia, súkromná (a či je vnútri siete, ktorú DENIS monitoruje), zdieľaný adresný priestor (carrier-grade NAT alebo VPN), link-local, loopback, multicast, rezervovaná alebo verejná, názov zariadenia tej istej lokality, ktoré pre ňu drží zoznam zariadení, a kto otvoril spojenia, keď to pravidlo zaznamenáva. Modelu sa povie, aby používal tieto opisy a nikdy nenazval adresu vonkajšou či verejnou, pokiaľ DENIS nehovorí, že je verejná. Tie isté riadky sú súčasťou toho, čo posiela doplňujúca otázka, aj jej zoznamu „What will be sent“.
* Pridáva k upozorneniam tlačidlo „Požiadať AI o názor“ (pred 4.6.0 sa volalo „Posúdiť a vysvetliť pomocou AI“; zdieľané s Analýzou správania zariadenia nižšie) a dodáva sekciu posúdenia: čo to znamená, triážny odhad (pravdepodobne neškodné / podozrivé / vyžaduje preskúmanie), čo by sa mohlo stať, ak sa to ignoruje, a konkrétne ďalšie kroky — plus vlastný odhad rizika od AI bežnou rečou, zobrazený popri (nikdy namiesto) vlastnej závažnosti DENIS. Od 4.6.0 dialóg upozornenia ukazuje riziko, klasifikáciu, zdôvodnenie a navrhované kontroly, a nie „čo to znamená“ a „ak sa ignoruje“ od AI (vlastné usmernenie DENIS hovorí oboje); odpoveď ich stále nesie. Len poradné; DENIS podľa neho nikdy nekoná sám. Volá sa len po kliknutí a posiela rovnaké údaje upozornenia ako funkcia vysvetlenia vyššie. Pod odpoveďou môžu editori položiť až šesť doplňujúcich otázok o tom istom upozornení (každá jedno volanie poskytovateľa, odpovede najviac 350 tokenov). Každá nesie tie isté fakty ako posúdenie plus jeho skrátenú kópiu, posledných pár otázok a odpovedí vlákna a, ak ju človek napísal, poznámku najviac 1 000 znakov pod „Čo viem“, poslanú ako neoverené tvrdenie, ktoré nikdy nemení závažnosť ani skóre DENIS. Zoznam „What will be sent“ to ukazuje pred každou otázkou. Konverzácia sa neukladá; uchová sa len poznámka, pri ktorej človek zaškrtne „Uložiť to aj ako poznámku k upozorneniu“ (alebo ju uloží cez „Uložiť iba poznámku“), v zázname rozhodnutí upozornenia, viditeľná každému, kto upozornenie vidí, a zapísaná do auditného záznamu dĺžkou, nikdy znením. Vlastné odpovede AI sa nikdy neukladajú. Počíta sa do čísel využitia nižšie; samostatný prepínač nemá.
* Pridáva pohľad AI do Súhrnu Prehľadu (prepínač **AI | Fakty**, AI vybrané ako prvé): krátky prehľad aktivity upozornení za posledný deň. Nikdy sa negeneruje otvorením ani obnovením Prehľadu — úloha na pozadí ho obnovuje sama, len keď od posledného pribudla zmysluplná nová aktivita upozornení, najviac každých pár minút.
* Pridáva vedľa „Skenovať teraz“ tlačidlo „Opýtať sa DENIS“: panel, ktorý zostáva otvorený pri prechádzaní obrazovkami, pre päť druhov požiadaviek — opýtať sa na nedávnu aktivitu upozornení („Čo sa zmenilo za posledných 24 hodín?“), loviť cieľ v histórii prevádzky každého zariadenia („Komunikovalo niečo s 1.2.3.4?“), skočiť rovno na obrazovku alebo stránku Nastavení („Zober ma na Topológiu“, „Otvor nastavenia SSO“), položiť otázku ako na to s odpoveďou zo skutočnej dokumentácie („Ako pridám prepínač?“), alebo sa opýtať, čo vie. AI nikdy neodpovedá z faktov, ktoré si vymyslelo, nemení nastavenie ani samo nekoná — pri hľadaní len vyberá, ako hľadať, a hľadanie spustí sám DENIS; pri otázke ako na to vždy len opíše jednu skutočnú stránku dokumentácie. Volá sa len, keď položíte otázku.
* Pridáva do pravidelných reportov (Nastavenia → Funkcie AI → Bezpečnostné reporty) sekciu „AI bezpečnostný súhrn“: zariadenia, nové zariadenia, aktivitu upozornení, trvajúce zistenia a akceptované riziká za obdobie reportu, bežnou rečou. Píše sa raz, keď sa report vytvorí a uloží — podľa existujúceho rozvrhu alebo „Vytvoriť teraz“ — nikdy podľa vlastného samostatného časovača a nikdy pre „Otvoriť živý report bez uloženia“ (ten odkaz zostáva okamžitý a bezplatný). Ak volanie AI zlyhá, report sa vytvorí bez zhrnutia.
* Dodáva sekciu „Zmena správania“ k tomu istému tlačidlu „Posúdiť a vysvetliť pomocou AI“ pri upozorneniach, ktoré opisujú zmenu oproti ustálenému vzoru jedného zariadenia (nový cieľ, nový port, nezvyčajné hodiny, nezvyčajný objem prevádzky): čo zariadenie bežne robí v porovnaní s tým, čo sa práve zmenilo. Ponúka sa len pri týchto druhoch upozornení — DENIS už rozhodol, že zmena má význam, skôr než sa toto tlačidlo objaví. Volá sa len po kliknutí.
* Pridáva do dialógu detailu incidentu (stránka Incidenty) tlačidlo „Posúdiť dôsledky pomocou AI“: čo by sa reálne mohlo stať, ak sa tento konkrétny incident ignoruje, plus nevinné vysvetlenia a jeden fakt, ktorý by to rozhodol. Po kliknutí, pre každý incident. Vlastná priorita DENIS podľa pravidiel a text dôsledkov zostávajú v každom prípade presne také — je to dodatočný názor zobrazený popri nich, nikdy náhrada. Môže spotrebovať kredity API.
* Má význam len so zapnutými Dôsledkami incidentov vyššie. Píše to isté posúdenie na pozadí, bez toho, aby niekto klikal, pre otvorené incidenty s prioritou Konať teraz alebo Preskúmať dnes. Najviac raz na incident pre každú zmenu a až po tom, čo 5 minút nepohltil nové upozornenia; najviac 50 volaní denne za všetky incidenty. Môže spotrebovať kredity API.
* Hlavný prepínač: kým je vypnutý, DENIS nikdy nevolá žiadneho poskytovateľa AI pre žiadnu funkciu nižšie, nech je pod ním nastavené alebo zapnuté čokoľvek.
* Každá je predvolene vypnutá a volá vyššie uvedeného poskytovateľa len na to, čo je uvedené nižšie — nič nebeží na pozadí, pokiaľ to jej vlastný opis nehovorí.

<!-- source-sha256: 3c7ccb0de496fe90adb5a25fcccde70c59155c988c8ef8ff8cbd605e704599a3 -->
