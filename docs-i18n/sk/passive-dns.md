# Pasívne DNS

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/passive-dns.md).*

**Predvolene vypnuté.** Keď ho zapnete (Nastavenia → Zachytávanie → Sieťové rozhranie), DENIS číta DNS odpovede,
ktoré zariadenia dostávajú, keď vyhľadávajú meno (napríklad `updates.vendor.example`), a pamätá si, ktoré mená každé
zariadenie vyhľadalo, počas doby uchovávania, ktorú zvolíte (1–90 dní, predvolene 30, nikdy dlhšie ako všeobecná
retencia). Mená sa potom objavujú vedľa adries v upozorneniach, na vlastnej stránke každého zariadenia a vo
vyhľadávaní [Spýtať sa DENIS](tour.md) („ktoré zariadenia vyhľadali example.com?“).

Ide o funkciu citlivú na súkromie. Mená, ktoré zariadenie vyhľadáva, môžu prezradiť, čo ľudia, ktorí ho používajú,
robia (webové stránky, ktoré navštevujú, služby, ktoré používajú), spôsobom, akým samotná IP adresa zvyčajne nevie.
Zapnite ju iba tam, kde je to prijateľné a vaši používatelia boli informovaní, a retenciu držte krátku. Mená putujú
všade, kam putujú upozornenia (notifikačné kanály, export do SIEM, OpenObserve), pretože sú pripojené priamo k
dôkazom upozornenia.

Vyhľadávania cez IPv6 sa zaznamenávajú tiež, keď DENIS beží s `--ipv6` a `--ipv6-subnet` uvádza vaše prefixy
([Koncepty](concepts.md#ipv6-voliteľné)); `dns_resolver_changed` potom posudzuje aj IPv6 resolvery zariadenia.

## Čo DENIS vidí: o všetkom rozhoduje umiestnenie

Pasívne DNS číta iba odpovede, ktoré prechádzajú rozhraním, na ktorom DENIS skutočne zachytáva. Prázdna mapa mien
pri inštalácii na obyčajnom porte switcha je očakávaný výsledok, nie chyba: skôr než predpokladáte, že niečo nie je
v poriadku, pozrite kartu Stavu (nižšie).

| Kde DENIS počúva | Čo pasívne DNS zaznamenáva |
|---|---|
| Zrkadlo/SPAN prístupového switcha alebo LAN portu smerovača | Odpovede každého klienta, z miestneho resolvera aj od vonkajších resolverov. Úplný obraz. |
| DENIS beží na samotnom resolveri (hostiteľ Pi-hole, smerovací box) | Každú odpoveď, ktorú posiela: vlastné rámce, zámerne prijaté. Úplný obraz. |
| Iba zrkadlo uplinku WAN | Iba vlastné vyhľadávania smerovača smerom hore. Každé meno sa priradí **smerovaču** (na tomto úseku je klientom): presné, ale pre jednotlivé zariadenia zbytočné. |
| Obyčajný port switcha, bez zrkadla | Nič o iných zariadeniach. Karta Stavu vysvetlí prečo. |
| Akékoľvek umiestnenie, klienti používajúci DoH alebo DoT (bezpečné DNS prehliadačov, Súkromné DNS v Androide, šifrované DNS profily Apple) | Pri týchto vyhľadávaniach nič: sú to HTTPS alebo TLS, nie obyčajné DNS. DoT sa objaví ako hrana toku `tcp/853`, ale jej obsah je neviditeľný; DoH vôbec nie. `dns_resolver_changed` (nižšie) je slepý voči zariadeniu, ktoré úplne prešlo na niektoré z nich. |
| Akékoľvek umiestnenie, resolver na inom porte než 53 | Spojenie sa ukáže ako DNS, rozpoznané podľa obsahu (4.11.0), ale jeho názvy sa nečítajú: DENIS číta názvy iba z UDP portu 53 |

Potrebuje účtovanie prevádzky (`--flows`) alebo zrkadlové rozhranie, rovnaká požiadavka ako pri
[premávke východ–západ](concepts.md#viditeľnosť-čo-sa-dá-vidieť-odkiaľ). Vzdialení agenti sa zapínajú cez
`--passive-dns`.

## Kde sa mená objavujú

* **Vedľa adresy**, všade, kde sa už nejaká objavuje so sieťovým kontextom (geolokácia, reverzné DNS): v sekcii
  *Sieťový kontext* dialógu upozornenia a zobrazenia Udalosti, v okne zariadenia v *Nedávne spojenia* (naučená
  základná línia, sekcia Prevádzka; pred 4.8.0 sa volali *Posledné ciele*) a v sekcii *Preskúmať* a v
  `talks-to`/`talked-to-by`/`contacted` v API. Vždy formulované ako **„vyhľadané ako `vendor.example`“**, nikdy „je
  `vendor.example`“: riadok mena sľubuje iba to, že zariadeniu niekedy **povedali**, že meno je na tej adrese, nikdy
  že neskoršie spojenie na tú adresu **bolo** kvôli tomu menu. Adresy sa znova používajú a zdieľajú (CDN, cloudový
  load balancer), preto sa ukazujú najviac 3 mená, naposledy vyhľadané ako prvé.
* **V dôkazoch upozornení** `new_destination`, `new_destination_v6`, `new_port`, `threat_list_match`,
  `threat_list_address`, `it_watch` a `segmentation_violation`: pole `names` vedľa adresy, vyplnené iba, keď pasívne
  DNS nedávno niečo vyhľadalo pre presne tú dvojicu (zariadenie, adresa). Inak sa úplne vynechá, takže inštalácia s
  vypnutou funkciou (alebo upozornenie spred existencie tejto funkcie) vyzerá presne ako vždy. Samotné
  `dns_resolver_changed` (nižšie) mená zámerne nikdy neobsahuje: pravidlo je o resolveri a vzorka vyhľadaných mien v
  tom jednom upozornení by vyviezla údaje o prehliadaní bez hodnoty pre detekciu.
* **Stav** uvádza zariadenia, ktoré DENIS považuje za servery DNS iných zariadení (odpovede od nich dostali tri zariadenia alebo
  viac). Ich vlastné vyhľadávania sa nezaznamenávajú, preto si zoznam pozrite: zariadenie, ktoré nie je serverom DNS, by v ňom nemalo byť.
* **Vlastný blok okna zariadenia „Vyhľadané názvy“ (sekcia Prevádzka)**: každé meno zaznamenané pre to jedno
  zariadenie, naposledy videné ako prvé, každé označené **kontaktované** alebo **len vyhľadané** (pozri nižšie).
* **Spýtať sa DENIS a `GET /api/relationships/contacted?name=`**: lov domény, nižšie.

## Lov domény

Položte Spýtať sa DENIS otázku s menom domény („has anything talked to evil.example?“, „which devices looked up
vendor.example?“) a spustí rovnaké hľadanie, aké robí vyhľadávanie adresy pre IP alebo CIDR, iba viazané na meno.
Prijíma:

* `example.com`: meno a všetko pod ním (vrátane subdomén);
* `*.example.com`: iba mená *pod* ním, nie samotné holé meno;
* `=example.com` alebo `"example.com"`: iba presne to meno;
* vloženú URL (`https://evil.example/path`): jej hostiteľa, najbežnejší spôsob vloženia.

Ak pasívne DNS nikdy nebolo zapnuté nikde, kam táto konzola vidí, Spýtať sa DENIS to povie otvorene („DENIS only
knows which names devices looked up where passive DNS is switched on … and it has not been on here. I can search for
an IP address instead“), namiesto toho, aby potichu hľadal nič.

**Iba vyhľadané oproti kontaktované je najdôležitejšie rozlíšenie v odpovedi a nie je to kozmetika.** Prehliadače
vopred vyhľadávajú mená, na ktoré sa nikdy nepripoja, a filtrujúci resolver odpovie na zablokované meno `0.0.0.0`,
čo sa zaznamená ako „vyhľadané, zablokované“. Pri love indikátorov hrozieb sa oplatí vedieť aj „vyhľadalo známu zlú
doménu, ale nikdy sa na ňu nedostalo“: zariadenie (alebo niečo na ňom) to skúsilo. DENIS má vo vlastnom prompte, že
samotné vyhľadanie nikdy nemá opisovať ako kontakt.

Keď je pokrytie čiastočné (pasívne DNS je nastavenie jednotlivých kolektorov), odpoveď upozorní, že mená sa
zaznamenávajú iba na kolektoroch, ktoré ho majú zapnuté, vždy, keď ho aspoň jedna lokalita, ktorú smiete čítať, má
vypnuté.

## Upozornenie `dns_resolver_changed`

Zariadenie dostane DNS odpoveď z adresy resolvera, ktorú nikdy predtým nepoužilo, po tom, čo jeho vlastná množina
resolverov mala čas sa ustáliť (učí sa potichu počas bežnej učiacej doby, počítanej od chvíle, keď ho pasívne DNS
prvýkrát videlo, nie od chvíle, keď sa objavilo samotné zariadenie, takže zapnutie funkcie okamžite neposudzuje
resolver, ktorý zariadenie už používalo). Posudzuje iba *zmenu*, nikdy to, ktorý resolver zariadenie používa samo
od seba: zariadenie, ktoré sa vždy pýta tej istej adresy, za to nikdy neupozorní.

Skórovanie slovami: základných 40 bodov za resolver, ktorý toto zariadenie nikdy nepoužilo, potom:

| nový resolver je… | body |
|---|---|
| verejná adresa, ktorú nepoužíva žiadne iné zariadenie v tejto sieti | +25 |
| miestne zariadenie, ktoré nie je ani brána, ani DNS server, ktorý rozdáva vaše DHCP | +15 |
| známy verejný resolver (Google, Cloudflare, Quad9, OpenDNS a podobne) | −10 |
| DNS server, ktorý teraz rozdáva váš vlastný DHCP server (pravdepodobne iba obnova prenájmu) | −30 |
| už ho tu používajú aspoň 3 iné zariadenia (zavedený resolver) | −20 |

Jedno upozornenie na zariadenie za šesť hodín. Ďalší nový resolver, ktorý zariadenie použije počas tých šiestich
hodín, sa nezabudne (od 4.10.1): nahlási sa, keď ho zariadenie použije znova po ich uplynutí, a každý resolver sa
nahlási raz. Keď na *ten istý* nový resolver počas hodiny prejdú tri a viac zariadení, zaznamenajú sa všetky, ale
upozornenie vyvolajú iba prvé tri, ostatné dostanú poznámku, že to vyzerá ako zámerná zmena v celej sieti, spolu s
`dhcp_options_changed`. Spustenie tohto pravidla na desať minút potlačí zodpovedajúce upozornenie `new_destination` na
porte 53, takže jedna zmena resolvera vytvorí jedno upozornenie, nie dve a k tomu falošný spojený incident.

*Typický falošný poplach:* vy (alebo používateľ) ste zmenili poskytovateľa DNS, zapli klienta VPN alebo vymenili
smerovač. Upozornenie to vo svojom texte „bezpečne ignorovať, ak“ povie otvorene a keď sa stalo práve toto, netreba
nič robiť. Inak presne takto malvér a útoky meniace DNS presmerujú zariadenie, takže skontrolujte jeho sieťové
nastavenia a nainštalovaný softvér a či resolver uvedený v upozornení naozaj patrí vám alebo vášmu poskytovateľovi.
Celý záznam pozri v [Detekčných pravidlách](detection-rules.md) a v [Incidentoch](incidents.md), ako sa
pripája k vzoru „niekto sa snaží stať bránou alebo DNS serverom siete“ popri aktivite neoprávneného DHCP/RA.

## Čas životnosti a reťazec CNAME

Od 4.10.0 zaznamenané meno v podrobnosti svojho záznamu na stránke [Prevádzka](traffic.md) a v
[spojeniach uchovaných s upozornením](alerting.md#spojenia-za-upozornením) hovorí aj:

* **Doba platnosti DNS**: koľko sekúnd smie zariadenie odpoveď používať, kým sa musí opýtať znova. Je to najmenšia
  hodnota spomedzi adresových záznamov odpovedí v najnovšom 10-sekundovom okne, v ktorom sa meno zodpovedalo.
  Resolver, ktorý odpovedá z vlastnej vyrovnávacej pamäte, odpočítava, takže hodnota sa líši od jedného
  vyhľadania k druhému; 0 je skutočná hodnota;
* **reťazec CNAME**: mená, ktorými odpoveď prešla, v poradí. Prvé štyri sa ponechajú; pri viacerých sa posledné z
  celého reťazca ukáže za „…“.

**Nezaznamenané** (nikdy 0 ani „žiadne“) stojí pri menách zaznamenaných pred 4.10.0 a pri menách od staršieho
agenta. [Vyrovnávacia pamäť odpovedí](#limity-a-retencia) nemení ani jednu hodnotu: opakovaná odpoveď povie svoj
vlastný čas životnosti.

## Limity a retencia

* Najviac 1 024 mien na zariadenie, najstaršie a najmenej opakované sa vyhadzujú ako prvé: dosť na zhruba 2 milióny
  riadkov naprieč 2 000 zariadeniami, zvládnuteľná veľkosť.
* Zachytávanie, fronta a príjem majú každé vlastný limit (viditeľný na stránke Stav ako riadky zaznamenané,
  vyhodené a zahodené na každom z nich), v rovnakej podobe ako vlastné limity premávky východ–západ.
* Zariadenie, ktoré odpovedá na DNS aj pre iné zariadenia (vlastný resolver), má zo zaznamenávania vylúčené *vlastné*
  mená: zaznamenávajú sa iba klienti, pre ktorých preklad robí, nikdy vlastná premávka resolvera k nadradeným
  serverom.
* Odpovedi sa verí iba spolu s jej otázkou a iba, keď je odpoveď adresovaná na hardvérovú adresu, z ktorej otázka
  prišla, takže jedno zariadenie v sieti nemôže podstrčiť falošné odpovede inému. Otázka a jej odpoveď videné na
  rôznych rozhraniach jedného DENIS (TAP s jedným rozhraním na smer) sa spárujú. Každý klient môže mať najviac 256
  otázok čakajúcich na odpoveď.
* Odpovedajúce resolvery lokality sa pamätajú 24 hodín od ich poslednej odpovede (4.10.1), takže počítač, ktorý raz
  odpovedal na DNS iným, nezostane navždy vynechaný zo zaznamenávania.
* **Zoznamy hrozieb (4.5).** So zapnutým pasívnym DNS vyhľadanie mena, ktoré drží niektorý z vašich
  [zoznamov hrozieb](threat-lists.md), vyvolá [`threat_list_domain`](detection-rules.md). Kým existuje
  zoznam s menami, DENIS v pamäti desať minút drží pre každé zariadenie aj adresy, ktorými mu bolo odpovedané
  (najviac 128 na zariadenie, spolu 50 000; do databázy sa nikdy nezapisujú, po reštarte sú preč), aby upozornenie
  mohlo ako *odhad* povedať, pre koľko ďalších mien zariadenie dostalo tú istú adresu. S vypnutým pasívnym DNS nič
  z toho neexistuje.
* **Vyrovnávacia pamäť odpovedí (4.9.0).** Zariadenie, ktoré dostane tú istú odpoveď znova (tá istá správa okrem
  id transakcie a času životnosti záznamov odpovede) v čase platnosti vyrovnávacej pamäte, sa nečíta znova: použijú
  sa mená, CNAME a adresy prečítané prvýkrát. Odpoveď sa stále spáruje s otázkou a stále sa zaznamenáva, počíta a
  posudzuje presne ako bez vyrovnávacej pamäte; ušetrí sa iba čítanie mien. Vo vyrovnávacej pamäti sa nedrží žiadny
  verdikt, takže aktualizácia zoznamu hrozieb, zmena pravidla ani odstránené zariadenie nikdy nenarazí na starú
  odpoveď. Nastavenie: **Answer cache time** na karte pasívneho DNS (Nastavenia → Zachytávanie), 0 = vypnuté, 5 až
  3 600 sekúnd, predvolene 300; zmena sa prejaví hneď a vyrovnávaciu pamäť vyprázdni. Odpoveď sa ponechá od jej
  druhého videnia (prvé iba zapíše odtlačok, takže odpovede, ktoré sa neopakujú, nič navyše nestoja); každé
  zachytávacie vlákno drží najviac 8 192 odpovedí a 2 MiB plus pevnú tabuľku 192 KiB. Namerané na Macu vývojára
  (najlepší odhad pre iné stroje): nájdená odpoveď sa prečíta asi o štvrtinu rýchlejšie a prvé videnie stojí asi o 4 %
  viac, takže zisk je najviac asi 2 % zachytávacieho vlákna a iba tam, kde sa väčšina odpovedí opakuje. Stav ukazuje
  uchovávané odpovede a koľko vyhľadaní sa našlo (`passive_dns.answer_cache`).
* Retencia: 1–90 dní, podľa vašej voľby, ohraničená všeobecnou retenciou konzoly. Orezáva sa každú hodinu ako
  všetko ostatné.
* **„Vymazať všetky zaznamenané názvy…“** (správca, s potvrdzovacím dialógom) hneď vymaže každé zaznamenané meno.
  Vypnutie funkcie **nevymaže** nič už zaznamenané: vypnuté znamená „prestaň zaznamenávať“, tlačidlo mazania
  znamená „zabudni“. Držia sa oddelene, aby chvíľkové vypnutie, omylom alebo na pozastavenie zberu, nikdy nezničilo
  dôkazy vyšetrovania.

## API

Presné tvary pozri v [API](api.md): `GET/PUT /api/interfaces/passive-dns` (prepínač a retencia),
`GET /api/assets/{id}/dns-names` (riadky jedného zariadenia), `GET /api/relationships/contacted?name=` (lov),
`DELETE /api/dns-names` (tlačidlo vymazania) a pole `names`, ktoré nesú `talks-to`/`talked-to-by`/`contacted` aj
koncové body základnej línie.

## Názvy serverov a webové adresy sú samostatný prepínač

Pasívne DNS je jediné miesto, kde DENIS mená **zaznamenáva**. Čítanie TLS názvu servera spojenia a hostiteľa a cesty
obyčajnej požiadavky HTTP (4.5, pre
[správcovské zoznamy hrozieb](threat-lists.md#čítanie-názvov-serverov-a-webových-adries-voliteľné)) je iný, druhý
prepínač (*Nastavenia -> Zachytávanie -> Sieťové rozhranie -> Rozšírené -> Názvy serverov a webové adresy*;
`--capture-names` na agentovi), predvolene vypnutý, a sám **nič** nezaznamenáva: mená sa porovnajú s vašimi
zoznamami a zabudnú, takže nemá retenciu ani tlačidlo „vymazať všetko“. Od 4.5.0 sa názov servera prečítaný v
spojení na adresu, ktorá vyvolá upozornenie zoznamu hrozieb podľa adresy, skopíruje do dôkazov spojení toho
upozornenia, označený *Zaznamenané TLS SNI* alebo *Zaznamenaný HTTP Host*; aby to bolo možné, master drží mená v pamäti
15 minút, kým je taký zoznam načítaný, sám ich nikdy neukladá a keď žiadny nie je, nedrží nič
([Zoznamy hrozieb](threat-lists.md#dôkazy-o-spojeniach-450)). V tých istých dôkazoch je meno z pasívneho DNS
označené *Priradené cez DNS (odvodené)*. Zapnutie alebo vypnutie pasívneho DNS to nemení a naopak. Nápoveda, ktorá
spája tok s uvedenou DNS odpoveďou, potrebuje pasívne DNS; tie dva zdroje mien sa navzájom nepotrebujú.

## Poznámka k osobným údajom

V domácej sieti alebo sieti malej kancelárie sú weby a služby, ktoré používateľ zariadenia navštevuje, osobné údaje,
nie len technické metadáta: rovnaká úvaha, ktorá platí pre prístupový log webovej proxy alebo DNS log smerovača.
Pasívne DNS tento log sprístupňuje v DENIS. Skôr než ho zapnete, uistite sa, že to tam, kde ho prevádzkujete, je
prijateľné a že ľudia, ktorých zariadenia sú v sieti, boli informovaní, rovnako ako pri akomkoľvek inom sledovaní,
ktoré zavádzate. Krátka retencia a vypnutie (alebo vymazanie zaznamenaného), keď už nie je potrebné, sú dva
najjednoduchšie spôsoby, ako obmedziť, koľko takých údajov zostáva uložených.

<!-- source-sha256: 958a90824a7ea8e8e30ef020d40f0ad762e005e8e46395bff9d8c607953fe4dc -->
