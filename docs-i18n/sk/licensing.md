# Licencovanie

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/licensing.md).*

Edícia Community sa distribuuje ako hotové, podpísané binárne súbory pod licenciou DENIS Community License.
Úplné podmienky sú v `LICENSE` v koreni repozitára; táto stránka je súhrn, nie náhrada za
ich prečítanie.

## Edícia Community

Bezplatná na **osobné alebo iné nekomerčné účely**, na jednej inštalácii
sledujúcej **najviac 100 zariadení**. Pokrýva domácu sieť alebo vyskúšanie DENIS.

## Vyhodnotenie organizáciou

Firma, nezisková organizácia, verejný orgán alebo iná organizácia môže používať edíciu Community **bezplatne
30 dní, počítaných od prvej inštalácie**, na vyhodnotenie a predvedenie DENIS, najviac na 100 zariadeniach. Obdobie
sa nezačína znova, ak sa DENIS nainštaluje na iný počítač. Je určené na vyhodnotenie, nie na prevádzku vašich činností
na DENIS: po 30 dňoch ho prestaňte používať alebo si obstarajte komerčnú licenciu. DENIS sa po 30
dňoch sám nevypne a kontrola licencie ich nepočíta: podmienka je v licencii (`LICENSE`, bod 2A).

## Komerčné použitie

Nad rámec uvedeného vyhodnotenia potrebuje **komerčnú licenciu** akékoľvek použitie firmou, neziskovou organizáciou, verejným orgánom alebo inou organizáciou či v ich mene, bez ohľadu na
počet zariadení, a každá inštalácia nad limit 100 zariadení. Ako ju získať, pozri
`LICENSE-COMMERCIAL.md` v koreni repozitára.

## Úrovne

| Edícia | Počítané zariadenia |
| --- | --- |
| Community | 100 |
| DENIS 500 | 500 |
| DENIS 5000 | 5 000 |
| DENIS 20000 | 20 000 |
| Viac | na vyžiadanie |

Každá licencia môže slúžiť aj ako licencia MSP: samostatná edícia ani príznak MSP neexistuje (pozri
[Zákazníci MSP](#zákazníci-msp-pokrytí-licenciou-msp)).

DENIS sa zatiaľ nepredáva. Komerčné licencie sa vydávajú individuálne a bezplatne na požiadanie; samoobslužný
nákup neexistuje. Podpora sa neponúka ako služba. Ak máte záujem, ozvite sa cez kontaktný formulár na
<https://usedenis.com/evaluation/>.

## Ako sa počítajú zariadenia

**Zariadenie** je jedno fyzické zariadenie, nie jedna hardvérová adresa: riadky, ktoré DENIS zlúčil do jednej identity, sa počítajú raz
(pozri skupiny identít v časti Sieť). Zariadenie sa **počíta, kým je aktívne**: videné za posledných **30 dní**.
Licencia môže niesť iné okno (`count_window_days`, 7 až 365); konzola ukazuje platné okno.

![Nastavenia, Systém, Licencia: úroveň DENIS 500, zariadenia aktívne za posledných 30 dní a koľko ich je známych](../../docs/img/settings-license.png)

* Kým sa aktívne zariadenia zmestia do limitu, zoznam Zariadenia zostáva **úplný**: vypísané sú aj zariadenia, ktoré
  nejaký čas neboli videné, len sa nepočítajú.
* Nad limitom sa zoznam (a jeho CSV, tlačiteľný report, inventár softvéru a ostatné zoznamy z neho postavené)
  skráti na limit. Ponechané zariadenia sa vyberajú vždy rovnako: **najprv aktívne**, potom podľa triedy,
  **servery, potom zariadenia OT/ICS, potom notebooky a stolové počítače, potom telefóny a tablety, potom všetko ostatné** (tlačiarne,
  IoT, kamery, zariadenia neznámeho typu) a **sieťová infraštruktúra naposledy** (switche, prístupové body, routery,
  firewally: počítajú sa, ale zo zoznamu vypadávajú prvé); potom najnižšie ID. Množina sa nemení
  z hodiny na hodinu; zariadenie z nej odíde, len keď prestane byť aktívne alebo sa objaví dôležitejšie. Ak sa DENIS v type
  zariadenia zmýlil, nastavte ho v jeho podrobnostiach.
* **Detekcia, upozorňovanie a ochrana sa nikdy nezastavia.** Každé zariadenie sa sleduje, či je v zozname, alebo nie.

Pruh ukazuje počty („Showing 100 of 140 devices. 120 were active in the last 30 days ...“) a pri prvom prekročení
limitu sa raz vyvolá upozornenie s nízkou závažnosťou.

## Čo sa mení bez licencie

Nič nie je okyptené. Detekcia, upozorňovanie a všetko, čo vás chráni, funguje presne
rovnako na každom zariadení, ktoré DENIS nájde. Obmedzený je **prehliadateľný zoznam**: nad limitom 100 zariadení
stránka Zariadenia (a jej CSV a tlačiteľný report) ukazuje 100 zariadení, vybraných vyššie opísaným spôsobom, takže sú to vždy
tie isté, nie zakaždým iných 100. Pruh s počtami vysvetľuje prečo, kedykoľvek
ste nad limitom alebo sa súbor licencie nedá overiť (vypršal, bol upravený alebo vydaný pre
iné zostavenie).

## Inštalácia licencie

Licencia je malý podpísaný textový súbor: licencia, jej podpis a od 4.11.0 druhý, postkvantový podpis
(SLH-DSA-SHA2-128s) na treťom riadku. Súbor s dvoma riadkami zostáva platný. Rozhoduje prvý podpis: keď tretí riadok
je a neoverí sa, DENIS to povie a licencia platí ďalej. DENIS pred 4.11.0 číta len prvé dva riadky a jeho konzola
dlhší text odmietne: vložte tam iba tie dva. Najjednoduchšie: **Nastavenia → Systém → Licencia** (správca),
vložte celý obsah súboru a uložte; overí sa okamžite, reštart netreba, a
ak sa neoverí, stránka povie prečo. To by mala používať väčšina inštalácií.

Rovnako funguje súbor na disku, ktorý sa uplatní pri štarte:

```bash
denis serve --db denis.db --license-file /path/to/license.key
# or, for the full discovery/detection mode:
denis run --license-file /path/to/license.key
```

`DENIS_LICENSE_FILE` funguje rovnako ako premenná prostredia. Licencia vložená v
Nastavenia → Systém → Licencia má vždy prednosť pred `--license-file`, ak sú prítomné obe. Od 4.5 sa vložená
licencia, ktorá sa overí, ale neplatí (vypršala po ochrannej lehote alebo je určená pre inú inštaláciu),
odmietne s dôvodom a nič sa nezmení, takže vložením starého súboru sa už nedá nahradiť platná.

Platnosť licencie sa počíta od prvého overenia na tejto inštalácii (čas aktivácie, uložený v
databáze). Od 4.5 sa tento čas zapisuje len raz: chvíľa, keď sa databáza nedá prečítať (zaneprázdnené úložisko,
failover), ani uložená hodnota, ktorá sa nedá prečítať, už platnosť nespustia znova.

Licencia patrí na inštaláciu najvyššej úrovne, ktorá má konzolu: na vašu vlastnú inštanciu, ak ste
jedna firma, alebo na hlavný server MSP, ak ste MSP. Agenti hlásiaci hlavnému serveru nikdy
nepotrebujú vlastnú licenciu; limit a podmienky platia pre inštaláciu ako celok, nie pre agenta. Zákazník, ktorý
prevádzkuje vlastný hlavný server a je prepojený s MSP, je pokrytý licenciou MSP (nižšie).

Platnosť licencie sa počíta **od prvého overenia na tej inštalácii**, nie od
dňa vydania.

**Licencia sa vydáva pre jednu inštaláciu.** Nastavenia → Systém → Licencia ukazuje ID tejto inštalácie (náhodný
identifikátor, ktorý si raz vytvorila; nikdy sa nemení a nie je tajný). Pošlite ho s objednávkou
a licencia, ktorú dostanete, funguje len na tejto inštalácii: skopírovaná na iný server sa tam
odmietne a ten server zostane na edícii Community. Nič sa na to neposiela online:
ID odovzdávate sami, takže to funguje aj úplne bez pripojenia (air-gapped). ID je uložené v databáze DENIS, takže
obnovenie zálohy na náhradný server ho zachová (a s ním aj licenciu). Licencie vydané pred
zavedením ID inštalácie nie sú naň viazané a fungujú presne ako predtým.

Vypršanie sa posudzuje podľa licenčných hodín, ktoré nikdy nejdú dozadu: posunutie systémového času dozadu
licenciu nepredĺži. Malé korekcie (NTP a podobne, do 10 minút) sa tolerujú.

**Keď hodiny servera skočia dopredu** o viac než 31 dní (4.10.1), dátum môže byť jednoducho nesprávny, napríklad po
vybití batérie hodín. DENIS vtedy nový čas sám neprevezme: licencia sa ďalej posudzuje podľa času, ktorý DENIS
napočítal, takže jeden štart v roku 2030 nespôsobí, že platná licencia vyprší. Nový čas sa prevezme, keď ho potvrdí
jedno z nasledujúceho:

* **Časový server**, ktorý udáva rovnaký čas ako server (rozdiel najviac 10 minút). Pýta sa ho cez NTP (UDP port 123)
  a iba kým je čas pochybný, najviac raz za hodinu; `time.cloudflare.com`, ak do poľa nezadáte iný, napríklad vlastný.
  Pri prázdnom poli sa nepýta žiadneho. Nikdy sa nepýta pri `--passive-only` (ani pri `--no-capture`, ani v profile OT
  bez `--active`) a iba tam, kde to dovoľuje politika odchádzajúcej komunikácie. Odpovede NTP nie sú podpísané;
  odpoveď sa použije iba pre licenciu a hodiny servera nemení.
* **Správca.** Nastavenia, Systém, Licencia ukazujú oba časy a pýtajú sa, či je čas servera správny. Odpoveď vyžaduje
  heslo správcu a zapíše sa do auditného záznamu.

Ak sa namiesto toho opravia hodiny, po skoku nič nezostane.

Potvrdený čas sa zaznamená a čas licencie sa pred neho nikdy nevráti. Ak sa potvrdil nesprávny čas, treba novú
licenciu: jej dni sa počítajú od jej nainštalovania. Inštalácia, ktorej čas licencie posunul nesprávny dátum už pred
4.10.1, sa raz napraví, keď súčasný čas potvrdí časový server; bez časového servera potrebuje novú licenciu. Aj na
server, ktorý bol naozaj vypnutý viac než 31 dní, sa DENIS opýta; kým niekto neodpovie, tie dni sa licencii
nepočítajú.

**Zariadenia sa počítajú za celú inštaláciu**: všetko, čo táto konzola drží (vlastné zariadenia, zariadenia každého
agenta a lokality do nej preposlané z iného DENIS cez `denis run --report-to`) a každý tenant vnútri
inštalácie (nižšie).

## Zákazníci MSP pokrytí licenciou MSP

Vlastný hlavný server zákazníka, ktorý je **prepojený s MSP** (spárovaný v Nastavenia, MSP), nepotrebuje **žiadnu vlastnú
licenciu**, kým je licencia MSP platná. V Nastavenia, Licencia sa zobrazuje ako **Licensed through <MSP>**.

* **Ako to funguje.** Každých 15 minút hlavný server zákazníka povie svojmu MSP cez už overené a pripnuté
  prepojenie, koľko zariadení je aktívnych (číslo: žiadne údaje o zariadeniach s ním nejdú), a dostane späť krátke **podpísané vyhlásenie**,
  že je pokrytý. Vyhlásenie je podpísané kľúčom prepojenia MSP, ktorý si zákazník pripol pri párovaní, a nesie
  zákazníkovu vlastnú čerstvú náhodnú hodnotu, takže starú odpoveď nemožno prehrať. Platí **14 dní** po poslednej
  úspešnej výmene, meraných licenčnými hodinami zákazníka: ak linka nefunguje, konzola je pokrytá
  dva týždne a po dni ticha zobrazí pruh. Pokrytie funguje aj po tom, ako zákazník stlačí Odpojiť
  (to preruší správu, nie licencovanie). Nič nepotrebuje sieťové spojenie s dodávateľom, takže fungujú aj odpojené (air-gapped) inštalácie.
* **Dodávateľ potvrdzuje MSP (4.10.1).** Vlastný podpis MSP hovorí iba to, že MSP zákazníka pokrýva. Zákazník
  **nainštalovaný s 4.10.1 alebo novšou** potrebuje aj certifikát, ktorý dodávateľ podpísal pre kľúč prepojenia MSP,
  tým istým kľúčom, ktorým sa podpisuje každá licencia. Príde s odpoveďou MSP, takže ani tu nič nejde online. Bez neho
  (alebo po jeho dátume) má zákazník 30-dňovú skúšobnú dobu uvedenú nižšie a Nastavenia, Licencia povedia, aby sa
  obrátil na MSP. Inštalácia spred 4.10.1 si pokrytie ponechá aj bez certifikátu a iba ukazuje, že MSP nie je
  potvrdený. **MSP** spustí na svojom masteri `denis msp coverage`, pošle dodávateľovi kľúč prepojenia, ktorý ukáže, a
  súbor, ktorý dostane späť, uloží cez `denis msp coverage --set <file>`. Po `denis msp key rotate` zostanú už
  potvrdení zákazníci potvrdení; zákazníci spárovaní odvtedy potrebujú certifikát pre nový kľúč. Obnovte ho spolu s
  licenciou.
* **Čo MSP počíta.** Hlavný server MSP sčíta vlastné aktívne zariadenia, aktívne zariadenia nahlásené pokrytými
  zákazníkmi a zariadenia svojich tenantov oproti svojmu limitu. Zákazník s **vlastnou platnou licenciou** ju používa a
  do spoločného fondu sa nepočíta. Ak zákazník zrkadlí svoje zariadenia aj cez `--report-to`, použije sa väčšie z nahláseného
  čísla a počtu samotného zrkadla a zrkadlené riadky nie sú súčasťou vlastného zoznamu MSP.
* **Nad limitom fondu** sa skracuje len vlastný zoznam hlavného servera MSP (nikdy pod 100 zariadení); **zákazníci nie sú
  postihnutí** a nikto neplatí za iného. MSP vidí pruh s číslami. V časti Operátor, Zákazníci pri každom
  zákazníkovi vidno nahlásené aktívne zariadenia a či je pokrytý, má vlastnú licenciu alebo nie je pokrytý (len čísla).
* **Zákazník** vidí len svoj vlastný počet, nikdy súčet fondu ani iných zákazníkov.
* MSP na edícii Community nemôže pokrývať zákazníkov: je potrebná komerčná licencia.
* Ak licencia MSP skončí (po ochrannej lehote), ďalšia výmena to zákazníkovi povie a ďalší postup je nižšie.

### Odchod od MSP alebo strata pokrytia

Keď zákazník zruší prepojenie, MSP ho odstráni, licencia MSP skončí alebo uplynie 14 dní bez kontaktu, konzola
sa hneď stane edíciou Community s **30-dňovou skúšobnou dobou**: počas nej sa zoznam zariadení neskracuje a
pruh odpočítava dni. Po skúšobnej dobe sa zoznam obmedzí na 100 (najprv aktívne, ako vyššie); detekcia pokračuje,
údaje zostávajú a kedykoľvek môžete vložiť vlastnú licenciu. Skúšobná doba sa dáva **raz na inštaláciu za
365 dní** (aj keď je druhá strata pokrytia datovaná pred prvou; skúšobná doba a jej záznam sa ukladajú
spolu, 4.5). Je oddelená od 30-dňového vyhodnotenia, ktoré začína pri prvej inštalácii.

## Tenanti v jednej inštalácii

Zariadenia všetkých tenantov jednej inštalácie (`denis tenant add`) sa **sčítavajú so zariadeniami predvolenej konzoly** oproti
jednej licencii inštalácie, teda licencii vloženej alebo zadanej cez `--license-file` v predvolenej konzole.
Konzoly tenantov sa zobrazujú ako „Zahrnuté v licencii tejto inštalácie“ a nikdy sa neskracujú; pri prekročení limitu súčtom
sa skracuje len vlastný zoznam predvolenej konzoly (nikdy pod 100 zariadení). Bez komerčnej
licencie si konzola tenanta zachováva správanie Community.

## Vypršanie a 7-dňová ochranná lehota

Nič sa nemení náhle. Nastavenia → Systém → Licencia vždy ukazuje, kedy súčasná licencia vyprší, a
keď sa to blíži, koľko dní zostáva:

* **30 dní pred vypršaním**: všetko zostáva presne podľa licencie. Na vrchu
  konzoly sa zobrazí pruh a raz sa vyvolá upozornenie s nízkou závažnosťou (neopakuje sa každý deň), aby sa to
  neprehliadlo, aj keby nikto neotvoril Nastavenia.
* **Po vypršaní**: stále sa nič neskrýva. Začne sa **7-dňová ochranná lehota**, počas ktorej
  licencia funguje v plnom rozsahu; je zámerne štedrá, aby prebiehajúce obnovenie (spracúvaná
  faktúra, ešte znova nenainštalovaný súbor) nikdy nespôsobilo prekvapenie
  počas pracovného času. Začiatok ochrannej lehoty označí upozornenie s vyššou závažnosťou.
* **Po uplynutí aj ochrannej lehoty** sa inštalácia vráti na edíciu Community (limit
  100 zariadení a všetko vyššie opísané), kým sa znova nenainštaluje platná licencia.

<!-- source-sha256: d67a42e593cca8379b9d124077919120092f73979f66cc28b33584b55290aee4 -->
