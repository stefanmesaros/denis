# Viditeľnosť AI

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/ai-visibility.md).*

DENIS vám vie povedať, ktoré zariadenia vo vašej sieti komunikujú s ktorými službami AI a na ktorých zariadeniach
beží vlastný server AI. Robí to **iba z metadát**: z názvov, ktoré zariadenie vyhľadáva, z názvu servera pri
zabezpečenom spojení a z toho, koľko bajtov odišlo a prišlo späť. Nikdy nečíta, neuchováva ani nezobrazuje, čo
sa povedalo.

Táto stránka pokrýva **katalóg služieb AI** (zoznam názvov, ktoré DENIS pozná ako služby AI), vašu **politiku pre
jednotlivé služby AI** (rozhodnutie o každej službe, v konzole „Vaše rozhodnutie“) a **upozornenia**, ktoré
využívajú oboje, voliteľný **prehľad používania AI** (ktoré zariadenie použilo v ktorý deň ktorú službu AI;
predvolene vypnutý) s jeho stránkou, nastaveniami a sekciou v uložených reportoch a **lokálne servery AI**. Veta,
ktorú nesie každá jeho obrazovka: **DENIS vidí, že zariadenie komunikovalo so službou AI, nikdy nie, čo sa
povedalo.**

Kde to v konzole nájdete: **Riadenie, Služby AI** (`#ai-services`), prepínač a dobu uchovávania v **Nastavenia,
Dáta, Prehľad používania AI** (`#settings/data/ai-use`), riadok v okne zariadenia, kartu na Prehľade, riadok v
Stave a sekciu „Používanie AI“ v každom reporte, ktorý uložíte. AI, ktorú DENIS používa sám (Nastavenia, Funkcie
AI), je iná vec: pozri „Vlastné volania DENIS“ nižšie.

## Čo je vidieť a čo nie

| Vidieť | Nevidieť |
|---|---|
| Ktoré zariadenie vyhľadalo názov, ktorý je v katalógu (vyžaduje [pasívne DNS](passive-dns.md)) | Čo sa poslalo: otázka, odpoveď, súbor, obrázok, hlas |
| Názov servera pri zabezpečenom spojení, keď je zapnuté nastavenie zachytávania názvov na linke | Ktorý model odpovedal |
| Koľko zariadenie poslalo na adresu, ktorú vyhľadalo, a koľko z nej prijalo (vyžaduje `--flows`) | Ktorý účet: firemný a osobný účet používajú rovnaké názvy |
| Na ktorých zariadeniach vo vašej sieti beží server AI (sken portov) a či sa naň dostal internet | Či názov zdieľaný s iným použitím (balík služieb, firemná stránka) bol časťou AI: DENIS napíše „môže obsahovať AI“ a nedokáže to určiť |
| | Názvy skryté cez DNS cez HTTPS, Encrypted Client Hello alebo VPN |
| | Asistenta, ktorý beží vnútri aplikácie na zariadení (bez sieťovej prevádzky) |
| | Čo agent urobil potom: samostatné spojenia sú samostatné riadky |

Všetko, čo ide do cloudovej služby AI, je šifrované a DENIS šifrovanie neprelamuje. Nesľubuje, že uvidí, „čo sa
posiela do“ ktorejkoľvek služby. Vidí, že niečo odišlo, koľko a z ktorého zariadenia.

## Katalóg

Katalóg je krátky zoznam so zdrojmi: `data/ai_services.json`, vytvorený nástrojom `tools/ai-services/gen.py` z
`tools/ai-services/services.tsv`. Každá služba má:

* `names`: názvy domén. Názov pokrýva všetko pod sebou (`chatgpt.com` pokrýva `files.chatgpt.com`); vyhráva
  najkonkrétnejší uvedený názov, takže sa odlíši hostiteľ API pod zdieľaným firemným názvom. Porovnávajú sa celé
  časti názvu, nikdy časť slova.
* `kind`: `chat`, `api`, `coding`, `media`, `agent`, `suite`, `device` alebo `router`.
* `ai_only`: `true`, keď sa cez názvy prenáša iba používanie AI. `false` označuje názov zdieľaný s iným použitím.
  Zobrazuje sa ako „môže obsahovať AI“ a nikdy sa nepočíta ako používanie AI.
* `basis`, `source`, `read`: nakoľko je riadok istý, adresa, odkiaľ pochádza, a dátum, kedy bol prečítaný.
  **zdokumentované** znamená, že to hovorí dokument výrobcu alebo norma; **najlepší odhad** znamená prax, zdroj tretej
  strany alebo úsudok; **overené** znamená videné na skutočnej prevádzke alebo zariadení. V katalógu zatiaľ nič
  overené nie je. Riadok je len taký istý ako jeho najslabší názov. Generátor odmietne riadok bez zdrojovej
  adresy alebo dátumu prečítania.

Zoznam **nie je úplný a byť ani nemôže**: názvy sa menia, objavujú sa nové služby a niektoré používajú zdieľané
názvy. Katalóg obsahuje veľké služby a tie, ktoré zverejňujú svoje sieťové názvy; služby na obrázky, hlas a video,
väčšina nástrojov na programovanie, asistenti písania, asistenti v prehliadači, asistenti inteligentných
reproduktorov a hostované platformy agentov v ňom **zatiaľ nie sú**, pretože ich názvy neboli od každého výrobcu
prečítané. Pridajte ich ako vlastné riadky (nižšie).

Katalóg sa dodáva spolu s programom. DENIS nikdy nesťahuje zoznam tretej strany. Kým máte zapnuté **Nastavenia,
Dáta, „Automaticky aktualizovať dodávané zoznamy“**, novší katalóg príde cez ten istý podpísaný súbor ako ostatné
dodávané zoznamy (`lists.json`, overený kľúčom vydania; starší alebo oveľa menší súbor sa odmietne a ostáva
predchádzajúci zoznam). Keď kontrolou neprejde iba časť súboru týkajúca sa AI, ostatné zoznamy v ňom sa aj tak
prevezmú, doteraz používaný zoznam služieb AI ostáva (dodávaný, ak sa predtým žiadny neprevzal) a Stav uvedie
odmietnutú časť (kód `ai_catalogue_refused`) aj s dôvodom. Keď je tento prepínač vypnutý, katalóg je ten, ktorý
prišiel s vašou verziou.

### Vaše vlastné riadky a vypnutie dodávaného riadku

`GET /api/ai-services` zobrazí používaný katalóg. `PUT /api/ai-services` (správca prihlásený do konzoly, nikdy
nie API token) nahradí vaše vlastné riadky a zoznam vypnutých dodávaných služieb:

```json
{"own": [{"name": "Our model server", "names": ["models.example.org"], "kind": "api", "ai_only": true}],
 "off": ["poe"]}
```

Celá zmena sa odmietne, ak je chybná ktorákoľvek jej časť. Odpoveď je `400` s `{error, code, detail}`:

| Kód | Význam |
|---|---|
| `ai_catalogue_name_invalid` | Názov nie je doména, ktorú DENIS vie porovnať: adresa, jediné slovo alebo verejná prípona ako `co.uk`. `detail` ho uvedie. |
| `ai_catalogue_row_invalid` | Riadok nemá meno, nemá doménu alebo má druh, ktorý nie je jedným z ôsmich. |
| `ai_catalogue_too_many` | Viac ako 40 vlastných riadkov alebo 400 vlastných názvov. |
| `ai_catalogue_duplicate` | Názov alebo riadok je uvedený dvakrát. |
| `ai_catalogue_unknown_service` | Vypnuté id nie je v dodávanom zozname. |

Zmena sa zapíše do auditného záznamu ako `ai_catalogue.change` iba s počtami, bez názvov. Katalóg je jeden na
inštaláciu: konzola tenanta ho meniť nemôže.

V konzole je to karta **Zoznam služieb AI** v Nastavenia → Dáta (`#settings/data/ai-list`; stránka Služby AI na
ňu odkazuje cez „Zmeniť zoznam“). Zobrazuje dátum zoznamu a odkiaľ pochádzajú dodávané riadky, vaše vlastné riadky
(meno, výrobca, druh, názvy domén) a dodávané riadky, ktoré ste vypli. Správca celej inštalácie pridáva, upravuje
a odstraňuje vlastné riadky a dodávaný riadok vypína a znova zapína; každá úprava ostáva na karte, kým ju
**Uložiť zoznam** neodošle ako jednu zmenu, takže pri odmietnutí ostane všetko tak, ako ste to napísali, a chyba
sa pomenuje vlastnou vetou. Limity (40 vlastných riadkov, 400 názvov) sú tie, ktoré uvádza server. Všetci ostatní,
vrátane správcu lokality a technika MSP, kartu čítajú, ale meniť ju nemôžu. V prehliadači sa nič neuchováva.

### Vlastné volania DENIS

Keď nastavíte kľúč pre „Vysvetliť pomocou AI“, počítač, na ktorom DENIS beží, volá poskytovateľa AI. To DENIS
pracuje pre vás, nie je to služba AI používaná vo vašej sieti. Hostiteľ DENIS je vylúčený podľa vlastných adries:
názov, ktorý vyhľadá, sa nikdy neposudzuje ako používanie AI, nech je názov akýkoľvek.

### Keď je zoznam starý

Ak je používaný katalóg starší ako 180 dní, Stav zobrazí upozornenie. Uvedie vek a čo robiť: aktualizovať DENIS
alebo zapnúť automatickú aktualizáciu dodávaných zoznamov. Netvrdí, že s vašou sieťou je niečo v neporiadku.

## Vaša politika pre jednotlivé služby AI

Pri každej službe katalógu sa rozhodnete pre jednu z troch možností, pre celého tenanta a tam, kde to potrebujete,
pre jednotlivé lokality:

| Rozhodnutie | Čo DENIS robí |
|---|---|
| **Povolené** | Počíta používanie. Za používanie nikdy nevznikne upozornenie. |
| **Nepovolené** | Upozornenie (stredné) raz za zariadenie a deň, v každý deň, keď ju zariadenie používa, aj kým sa DENIS ešte učí. |
| **Neposúdené** (predvolené pre každú službu) | Kým sa DENIS učí vašu sieť, učí sa potichu; potom upozornenie (nízke) pri prvom použití každým zariadením, potom už pre to zariadenie nikdy. |

`GET /api/ai-services/policy` (každý prihlásený používateľ, vrátane API tokenov) zobrazí každú službu katalógu s
rozhodnutím pre celého tenanta, rozhodnutiami pre lokality, ktoré smiete vidieť, a tým, kto politiku uložil a
kedy. `PUT /api/ai-services/policy` (správca všetkých lokalít prihlásený do konzoly, nikdy nie API token) ju
nahradí:

```json
{"services": {"openai-chatgpt": "allowed", "deepseek": "not_allowed"},
 "sites": {"branch-office-agent-id": {"openai-chatgpt": "not_allowed"}},
 "quiet_allowed_uploads": false}
```

Lokalita sa pomenúva id jej agenta; `""` je miestna lokalita. Rozhodnutie lokality má pre danú službu prednosť pred
rozhodnutím tenanta. Celá zmena sa odmietne, ak je chybná ktorákoľvek jej časť, s `400` a `{error, code, detail}`:

| Kód | Význam |
|---|---|
| `ai_policy_decision_invalid` | Rozhodnutie nie je `allowed`, `not_allowed` ani `not_reviewed`. |
| `ai_policy_unknown_service` | Id služby nie je v používanom katalógu (dodávané riadky a vaše vlastné). |
| `ai_policy_unknown_site` | Lokalita nie je ani `""`, ani id niektorého z vašich agentov. |
| `ai_policy_too_many` | Viac ako 64 lokalít alebo v jednom rozsahu viac rozhodnutí, ako má katalóg služieb. |
| `ai_policy_changed` (`409`) | Telo uvádza `if_at` (`at`, ktoré volajúci prečítal) a uložená politika je novšia: zmenil ju niekto iný. Prečítajte ju znova. Bez `if_at` sa politika nahradí ako predtým. |

Zmena sa zapíše do auditného záznamu ako `ai_policy.change` iba s počtami, bez názvov služieb a lokalít, a do
detekcie sa premietne v priebehu niekoľkých sekúnd. Politika patrí každému tenantovi: na inštalácii MSP
rozhoduje každý zákazník o svojej sám a technik MSP ju môže čítať a nikdy ju nemôže zmeniť.

## Upozornenia

| Pravidlo | Kedy | Potrebuje |
|---|---|---|
| [`ai_service_first_use`](detection-rules.md#ai_service_first_use-služba-ai-použitá-prvýkrát-potrebuje-pasívne-dns-alebo-zachytávanie-názvov-serverov) | Zariadenie používa službu AI, posúdené podľa vašej politiky (vyššie). | pasívne DNS alebo zachytávanie názvov serverov |
| [`upload_to_ai_service`](detection-rules.md#upload_to_ai_service-veľké-nahratie-do-služby-ai-potrebuje---flows-a-pasívne-dns) | Zariadenie pošle za deň 20 MB alebo viac jednej službe AI; pri službe označenej ako Povolené až od 200 MB, alebo nikdy, keď je nastavené `quiet_allowed_uploads`. Obe prahové hodnoty sú najlepší odhad a dajú sa zmeniť na stránke Pravidlá. | `--flows` a pasívne DNS |
| [`ai_service_from_unusual_device`](detection-rules.md#ai_service_from_unusual_device-službu-ai-používa-server-alebo-priemyselné-zariadenie-potrebuje-pasívne-dns-alebo-zachytávanie-názvov-serverov) | Server, NAS, hypervízor, úložný systém, kamera, tlačiareň, priemyselné zariadenie alebo zariadenie na úrovni Purdue 3 či nižšej používa službu AI. Vaša politika ho neutíši. Pri priemyselných zariadeniach sa nikdy nestlmuje. | pasívne DNS alebo zachytávanie názvov serverov |

Nakoľko je upozornenie isté: priradenie názvu k službe je **zdokumentované** pri riadkoch, ktorých základ to uvádza, a
**najlepší odhad** pri ostatných (každé upozornenie uvádza základ riadku). Že bol názov videný, je to, čo DENIS
pozoroval. Žiadne z týchto pravidiel zatiaľ nebolo **overené** na skutočnej prevádzke.

Čo dodržiava každé pravidlo AI:

* **Iba názvy.** Názov sa porovná s katalógom v pamäti a zabudne; názov, ktorý v ňom nie je, sa nikdy neuchová.
  Pravidlá používajú iba názvy, ktoré DENIS už číta (pasívne DNS a názov servera z TLS, keď je zapnuté
  zachytávanie názvov na linke); zachytávanie nikdy nerozširujú.
* **Zdieľaný názov nie je nikdy dôkazom.** Riadok s `ai_only: false` („môže obsahovať AI“) nikdy nevyvolá
  upozornenie. Ak chcete, aby sa takýto názov posudzoval, pridajte vlastný riadok s `ai_only: true`.
* **V upozorneniach nie sú mená používateľov.** Upozornenie putuje k API tokenom, technikovi MSP, do notifikácií a
  exportov. Ktorý používateľ stál za zariadením, sa zobrazuje v okne zariadenia podľa nastavenia identity
  (`identity_visible_to`), nie v upozornení.
* **Žiadne hodnotenie ľudí.** Pravidlá posudzujú zariadenie a službu, nikdy povahu alebo produktivitu človeka.
* **Hostiteľ DENIS sa nikdy neposudzuje** a ani vyhľadávania lokálneho DNS servera (patria jeho klientom).
* **Nové pravidlá sa pozdržia.** Na inštalácii, ktorá už existovala, prichádzajú vypnuté s označením *Nové vo
  verzii 4.8.0*; na novej inštalácii sú `ai_service_first_use` a `upload_to_ai_service` vypnuté, kým ich
  neprijmete, pretože ide o sledovanie ľudí pri práci. `ai_service_from_unusual_device` je na novej inštalácii
  zapnuté: posudzuje servery a priemyselné zariadenia, nie ľudí.

## Prehľad používania AI

Predvolene vypnutý. Keď ho správca zapne, DENIS uchováva **jeden riadok na zariadenie, službu AI a deň**:
spojenia, odoslané a prijaté bajty, ako boli názvy videné, hodiny dňa, v ktorých sa používala, a prvý a posledný
čas. Neuchováva žiadny názov, ktorý nie je v zozname služieb AI, žiadnu adresu, žiadne meno používateľa a žiadny
obsah. Upozornenia na služby AI fungujú aj bez neho.

* **Deň** je deň lokality samotného zariadenia (jej časové pásmo), alebo tohto servera, keď lokalita žiadne nemá.
* **Videné a priradené** sa držia oddelene. Služba je *videná*, keď zariadenie vyhľadalo názov zo zoznamu
  (odpoveď DNS) alebo ho odoslalo ako názov servera v TLS. Bajty sú *priradené*: počítajú sa podľa adresy, ktorú
  zariadenie vyhľadalo, takže keď jedna adresa obsluhuje viac názvov, niektoré bajty môžu patriť inej stránke
  (najlepší odhad, `bytes_basis: "dns_answer_of_address"`). Kým je sledovanie spojení vypnuté, bajty sa nepočítajú
  (`null`, nikdy 0).
* **Nikdy sa nezaznamenávajú**: názvy zdieľané s iným použitím (riadky „môže obsahovať AI“), hostiteľ DENIS,
  vyhľadávania lokálneho DNS servera. Servery a priemyselné zariadenia sa zaznamenávajú.
* **Limity**: najviac 32 služieb na zariadenie a deň a 500 000 riadkov na tenanta. Pri dosiahnutí limitu sa
  existujúci riadok ešte aktualizuje a nový sa nezaznamená; vynechané sa počítajú (`limits.dropped_24h`).
  Zariadenie, ktoré skrýva názvy, ktoré vyhľadáva (DNS cez HTTPS, Encrypted Client Hello, VPN), tu chýba, nie je
  nulové.
* **Ako dlho**: predvolene 30 dní, 1 až 90, nikdy dlhšie ako všeobecná doba uchovávania. **Vypnutie nič
  nezmaže**: nič nové sa nezaznamená a riadky zostarnú. Hneď ich odstráni iba „Odstrániť všetko“
  (`DELETE /api/ai-use`); znova sa pýta na vaše heslo (alebo pri účte bez hesla na prihlásenie z posledných desiatich
  minút) a zahodí aj riadky, ktoré ešte čakajú na zápis, takže sa žiadny neobjaví dodatočne. Odstránením
  zariadenia alebo lokality sa odstránia riadky týchto zariadení vrátane čakajúcich; zlúčením dvoch zariadení sa
  riadky sčítajú rovnako na SQLite aj na PostgreSQL; „Vymazať všetky údaje“ ho vyprázdni.
* **Mená používateľov** sa nikdy neukladajú. Pripájajú sa pri čítaní z prihlásení (RADIUS accounting) zariadenia,
  ktoré sa prekrývajú s daným dňom, a zobrazujú sa iba osobe, ktorej rola je aspoň taká, ako je nastavená pre
  prihlásenia (`identity_visible_to`; predvolene editori). API token a technik MSP ich nikdy nevidia
  (`identity: "hidden"`); bez zdroja prihlásení odpoveď uvádza `identity: "none"`. Súhrn pre Prehľad nikdy
  neobsahuje meno používateľa.

**V okne zariadenia a na Prehľade.** Kým je prehľad zapnutý, okno zariadenia zobrazuje, čo zariadenie používalo. V
**Prehľade** jeden riadok pod informáciami o zariadení pomenúva najviac tri služby AI, každú ako odkaz na jej
riadok na stránke Služby AI: **denne** znamená, že sa používala v 5 alebo viacerých z posledných 7 dní, inak sa
uvádza počet dní, počas ktorých sa v období používala (**3 dni**, **1 deň**); viac ako tri končia slovami „a ďalšie
2“. V **Prevádzke** nad spojeniami karta **Služby AI** pre každú službu uvádza vaše rozhodnutie (značka, slovo a
tvar rámčeka, nikdy iba farba), dni, v ktorých sa používala, hodiny dňa, v ktorých sa používala (vždy slovami,
napríklad „medzi 08:00 a 19:00“, s pásom 24 buniek vedľa; žiadna hodina sa nenazýva neskorou ani nezvyčajnou),
prvý a posledný čas, odoslané a prijaté bajty (s označením **≈**: najlepší odhad, počítané podľa adresy, ktorú
zariadenie vyhľadalo; „nepočíta sa“, kým je sledovanie spojení vypnuté), ako DENIS názov videl, a odkaz na otvorené
upozornenie, keď zariadenie poslalo službe za jeden deň 20 MB alebo viac. Pod tabuľkou: kto bol v tom čase na
zariadení prihlásený (iba pre osobu, ktorej to nastavenie identity dovoľuje; inak riadok hovorí, že je to skryté;
keď nie je zdroj prihlásení, nič), veta, že DENIS vidí, že zariadenie komunikovalo so službou AI, a nikdy nie, čo
sa povedalo, a odkaz na všetky služby AI. Kým je prehľad vypnutý, riadok v Prehľade hovorí „nezaznamenávané
(prehľad použitia AI je vypnutý)“ s odkazom na *Nastavenia, Dáta* a Prevádzka nevykreslí nič. Karta **AI vo vašej
sieti** na **Prehľade** (tretia karta posledného riadka) existuje iba vtedy, keď je prehľad zapnutý: „4 zariadenia
použili tento týždeň 6 služieb AI“, najviac šesť služieb s ich prvými zariadeniami a pri každej *V poriadku*
(správca celej inštalácie; nastaví Povolené pre celú sieť, s možnosťou **Späť**), *Povedali ste, že je to v
poriadku*, *Povedali ste nie* alebo pre ostatných *Zatiaľ nerozhodnuté*. Keď má zariadenie nastaveného vlastníka,
**Zobraziť pre** pridá *Zariadenia <vlastník>* a každá služba potom nesie jeden vecný riadok („Použitá v 5 z
posledných 7 dní, naposledy …“); nič sa neporovnáva, neposudzuje ani neblokuje. Tieto obrazovky sú pohľady iba na
čítanie na vyššie opísaný záznam. Nakoľko si je DENIS istý číslami: zdokumentované pre zoznam, najlepší odhad pre bajty;
nič zatiaľ nie je overené na skutočnej prevádzke.

| Cesta | Kto | Čo |
|---|---|---|
| `GET /api/ai-use?days=&site=&department=&device_type=` | každý, kto číta (API tokeny: oblasť inventár) | jeden riadok na službu použitú v období, s vaším rozhodnutím, zariadeniami, používateľmi, lokalitami, aktívnymi dňami, bajtmi |
| `GET /api/ai-use/services/{id}` | každý, kto číta | zariadenia jednej služby |
| `GET /api/ai-use/summary?days=&owner=` | každý, kto číta | karta na Prehľade (bez mien používateľov) |
| `GET /api/ai-use/export.csv` | každý, kto číta | jeden riadok na zariadenie, službu a deň; najviac 50 000 riadkov (10 000 pre token) |
| `GET /api/assets/{id}/ai-use` | každý, kto číta lokalitu zariadenia | okno zariadenia |
| `GET /api/ai-use/settings` | každý, kto číta (oblasť nastavenia) | prepínač, doba uchovávania, čo sa teraz zaznamenáva |
| `PUT /api/ai-use/settings` | správca všetkých lokalít, prihlásený (nikdy nie token, nikdy nie technik MSP) | `{enabled?, retention_days?}` |
| `DELETE /api/ai-use` | správca všetkých lokalít, so znova zadaným heslom (technik MSP na úrovni Admin s druhým faktorom z posledných desiatich minút) | odstráni všetky riadky |

Zapnutie a vypnutie, doba uchovávania a odstránenie všetkého sa zapisujú do auditného záznamu (`ai_use.settings`,
`ai_use.purge`, export ako `ai_use.export`) iba s počtami. **Povedzte to svojim používateľom** skôr, ako ho
zapnete: pozri Súkromie nižšie. Nič o prevádzke AI zatiaľ nie je overené na skutočnej sieti: čísla sú to, čo
obsahuje záznam, nie meranie, ktoré DENIS skontroloval.

### Stránka, nastavenia a Stav

* **Stránka** (Riadenie, Služby AI; pozri [prehliadku konzoly](tour.md#služby-ai)) má jeden riadok na službu použitú
  v období: vaše rozhodnutie, zariadenia, používateľov (iba kde ich smiete vidieť), lokality, dni používania a bajty
  označené ako najlepší odhad. Kliknutím na službu rozbalíte jej zariadenia. Správca celej inštalácie nastavuje
  rozhodnutie priamo v riadku; stránka funguje pre rozhodnutia aj vtedy, keď je prehľad vypnutý. Zdieľané názvy
  („môže obsahovať AI“) sa uvádzajú a nikdy sa nepočítajú. **Exportovať CSV** dáva jeden riadok na zariadenie,
  službu a deň (stĺpce v [API](api.md)).
* **Nastavenia, Dáta, Prehľad používania AI** obsahuje prepínač (predvolene vypnutý; **zapnutie** sa raz opýta, s
  vetou o sledovaní zamestnancov), dobu, po ktorú sa riadky uchovávajú (1 až 90 dní, predvolene 30, nikdy dlhšie ako
  všeobecná doba uchovávania), čo sa teraz zaznamenáva, ktoré názvy DENIS číta (pasívne DNS, názvy serverov na
  linke, sledovanie spojení) a **Odstrániť všetky záznamy o používaní AI**. Meniť ich môže iba vlastný správca
  zákazníka; technik MSP nie.
* **Stav** má riadok „Prehľad používania AI“ (zapnutý alebo vypnutý, zaznamenané riadky a zariadenia) a dve
  upozornenia, z ktorých žiadne netvrdí, že so sieťou je niečo v neporiadku: `ai_use_no_source` (prehľad je
  zapnutý, ale DENIS nečíta žiadne názvy, takže nezaznamenáva nič: zapnite pasívne DNS alebo zachytávanie názvov
  serverov) a `ai_use_at_limit` (riadky sa vynechali pri limite 500 000: skráťte dobu uchovávania riadkov alebo ich
  odstráňte).

### V uloženom reporte

Každý report, ktorý uložíte (ručne alebo podľa plánu), dostane sekciu **Používanie AI** za upozorneniami. Vytvorí
sa pri uložení reportu a potom je **zmrazená** ako každá iná časť stránky: rozhodnutie, ktoré zmeníte neskôr, alebo
riadky, ktoré neskôr odstránite, nezmenia už uložený report. Aktuálny report („Otvoriť aktuálny report bez
uloženia“) ju neobsahuje.

* Obdobie a „Rozhodnutia tak, ako platili pri uložení tohto reportu (naposledy uložil … dňa …)“ a dátum zoznamu
  služieb AI.
* „10 zariadení použilo 6 služieb AI. Rozhodnutia: 2 povolené, 1 nepovolená, 3 neposúdené.“ a jeden riadok na
  službu: druh, rozhodnutie, zariadenia, dni používania, odoslané a prijaté bajty (najlepší odhad, alebo „nepočíta sa“,
  kým je sledovanie spojení vypnuté) a nakoľko je riadok zoznamu istý (zdokumentované, najlepší odhad alebo overené).
* **Zariadenia podľa služby**: najviac desať názvov zariadení pre každú, najprv tie s najviac dňami, s lokalitou,
  potom „a ďalších N“.
* **Nahrávania nad prahovou hodnotou**: upozornenia `upload_to_ai_service` z obdobia (deň, zariadenie, služba,
  bajty v ten deň, prahová hodnota, číslo upozornenia a či je potvrdené).
* **Servery AI v sieti**: zariadenia, na ktorých sken portov nejaký našiel, nakoľko je to isté (potvrdené jeho
  odpoveďou alebo odhad z portu) a či sa naň v období dostal internet.
* **Čo táto sekcia nedokáže ukázať**: päť limitov nižšie a veta „Toto je inventár, nie vyhlásenie o súlade s
  ktorýmkoľvek zákonom alebo normou.“

**Nikdy meno používateľa**, pretože uložený report sa posiela e-mailom a zdieľa odkazom. Keď je v tej chvíli prehľad
vypnutý, časť o službách je jediná veta, ktorá to hovorí; nahrávania a servery AI ostávajú (pochádzajú z upozornení
a skenu portov, ktoré fungujú bez prehľadu). Keď nie je vôbec čo povedať, sekcia sa vynechá. Report je taký starý
ako jeho dátum: rozhodnutia a čísla sú tie z daného dňa.

### Nakoľko je to isté, na jednom mieste

Na tejto stránke a v konzole sa používajú rovnaké tri slová. **zdokumentované**: hovorí to dokument výrobcu alebo
norma. **najlepší odhad**: prax, zdroj tretej strany alebo úsudok (každý údaj o bajtoch je taký, pretože bajty sa
počítajú podľa adresy, ktorú zariadenie vyhľadalo). **overené**: videné na skutočnej prevádzke alebo zariadení.
Nič o prevádzke AI, pravidlách AI, prehľade ani lokálnych serveroch AI zatiaľ nie je overené na skutočnej sieti.
Prehľad nenesie označenie „experimentálny“: je voliteľný a predvolene vypnutý.

### Limity, povedané priamo

* DENIS nevidí, čo sa povedalo, ktorý model odpovedal ani či sa použil firemný, alebo osobný účet.
* Zariadenie, ktoré skrýva názvy, ktoré vyhľadáva (DNS cez HTTPS, Encrypted Client Hello, VPN), chýba, nie je
  nulové.
* Časť AI v balíku služieb sa nepočíta; asistent vnútri aplikácie nevytvára vlastnú prevádzku.
* Zoznam služieb AI je krátky a so zdrojmi, nie úplný, a bajty sa počítajú podľa adresy, ktorú zariadenie
  vyhľadalo.
* Prehľad je inventár, nie vyhlásenie o súlade s ktorýmkoľvek zákonom alebo normou.

## Súkromie

Používanie AI je osobný údaj. Vo firme je to, ktorú službu AI človek používa a kedy, sledovaním zamestnancov.
Mnohé krajiny vyžadujú právny základ, test primeranosti pred začatím a informovanie zamestnancov; v niektorých
krajinách má slovo zamestnanecká rada. **Toto nie je právne poradenstvo**: opýtajte sa toho svojho. Čo robí DENIS,
aby toho bolo málo:

* Je **predvolene vypnutý** a pri zapnutí sa raz opýta a povie to.
* Uchováva **iba metadáta**: jeden riadok na zariadenie, službu a deň s počtami a časmi. Žiadny obsah, žiadnu
  adresu, žiadny názov, ktorý nie je v zozname služieb AI, a **žiadne meno používateľa** (používateľ sa pripája z
  prihlásení až pri čítaní, a iba pre osobu, ktorej rola ho smie vidieť).
* Riadky uchováva **30 dní**, ak nezvolíte 1 až 90, a môžete ich všetky naraz odstrániť.
* Nikdy ľudí nezoraďuje ani nehodnotí: neexistuje zoznam „najaktívnejších používateľov“.
* Katalóg neobsahuje žiadne údaje zákazníka a DENIS neposiela žiadne názvy ani počty do žiadnej vonkajšej služby na
  ich zatriedenie.

## Servery AI vo vlastnej sieti

Mnohí si server AI prevádzkujú sami (Ollama, LM Studio, ComfyUI, vektorová databáza, automatizačný nástroj). Takýto
server je často dostupný pre každé zariadenie v sieti a niekedy aj z internetu, bez hesla. DENIS ich nachádza dvoma
spôsobmi a povie vám, nakoľko si je istý:

| Formulácia | Čo znamená | Nakoľko isté |
|---|---|---|
| `Ollama (port guess)` | Zariadenie má otvorený port, ktorý Ollama zvyčajne používa (11434). Porty sa dajú zmeniť a číslo portu nikdy nedokazuje, že ide o danú službu. | najlepší odhad (IANA registruje 11434 pre Ollama, takže port je zdokumentované; že ho toto zariadenie prevádzkuje, je odhad) |
| `Ollama, confirmed by its answer` | Služba v poslednom skene portov zariadenia odpovedala na jedinú obyčajnú požiadavku `GET /` textom `Ollama is running`. DENIS uchováva čas skenu spolu s odpoveďou; po neskoršom skene, pri ktorom sa odpoveď nepodarilo znova prečítať (port neodpovedal včas alebo tam teraz odpovedá iná služba), je to opäť odhad z portu, kým Ollama neodpovie ešte raz. | zdokumentované (to je odpoveď, ktorú opisuje vlastná dokumentácia Ollama); DENIS ju na skutočnom zariadení zatiaľ nevidel |

Porty sú: 11434 (Ollama), 1234 (LM Studio), 7860 (Gradio, tiež text-generation-webui a Langflow), 8188 (ComfyUI), 6333
(Qdrant), 19530 (Milvus), 5678 (n8n), 9931 (server llama.cpp). Okrem Ollama sú tieto porty **najlepší odhad**. Porty 3000,
8000, 8080 a 8888 nie sú porty AI (používa ich mnoho iných vecí): tam rozhoduje iba titulok stránky a iba vtedy, keď
je zapnuté sondovanie služieb (Nastavenia, Zachytávanie, Certifikáty a webové stránky): takto sa rozpoznávajú „Open
WebUI“, „ComfyUI“, „vLLM“ a „Jupyter“. Názov stránky sa počíta, kým ho sondovanie prečítalo najviac 14 dní pred
najnovším skenom portov zariadenia; starší názov, alebo názov prečítaný pred 4.10.1 a odvtedy už nie, neznamená nič,
kým ho sondovanie neprečíta znova. Jupyter je server notebookov, nie server AI: pomenuje sa rovnako, ale jeho rola je
„server notebookov“ a upozornenie hovorí **Server notebookov dostupný z internetu, heslo: nedá sa určiť**.

Ako to funguje a čo to nerobí:

* Sken portov kontroluje tieto porty ako ktorýkoľvek iný. Nikdy nebeží s `--passive-only`, nikdy na priemyselných
  zariadeniach a nikdy na rozsahoch, ktoré ste vylúčili, presne ako predtým.
* Pri Ollama pošle DENIS jednu obyčajnú požiadavku `GET /` na port 11434 zariadenia, ktorého sken našiel ten port
  otvorený. Nepýta sa na nič iné: žiadny zoznam modelov, žiadny prompt.
* Zariadenie s potvrdeným serverom AI nesie v dôvodoch odhadu typu rolu „server AI“ („server notebookov“ pri
  Jupyter). Jeho typ sa nemení. Samotný odhad z portu nikdy nevytvorí rolu. V podrobnostiach upozornenia je
  `ai_server.kind` `ai` alebo `notebook`.
* Upozornenie „inbound from public“ (spojenie otvorené z internetu na zariadenie) uvedie server medzi svojimi
  dôkazmi. Keď odpoveď dokazuje, že sa nepýtalo žiadne heslo (Ollama nemá prihlásenie a odpovedala na anonymnú
  požiadavku), upozornenie hovorí: **Server AI bez hesla dostupný z internetu**. Keď DENIS server pomenoval podľa
  titulku stránky, hovorí „heslo: nedá sa určiť“; pri odhade z portu o hesle nepridáva nič.
* Od 4.11.0 je potvrdený server AI aj trvalým [zistením](detection-rules.md#servery-ai-ako-zistenia) na svojom
  zariadení: `ai_server_present` (nízka) a `ai_server_open` (stredná), lebo jeho úvodná stránka odpovedá bez
  prihlásenia. Samotný odhad podľa portu alebo názov stránky zistenie nevytvorí.
* Náprava je na strane toho, kto server prevádzkuje: nechať ho počúvať iba na lokálnej adrese alebo ho dať za proxy,
  ktorá žiada heslo. DENIS server nemení.

<!-- source-sha256: 266a3be233c1d6874b80b1a2c7432280fae301472d073b480e05fa8c3da86f25 -->
