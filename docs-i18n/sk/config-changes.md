# Zmeny konfigurácie (kedy sa zmenila konfigurácia switcha)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/config-changes.md).*

**Experimentálne** (4.6.0, vypnuté, kým ho pre switch nezapnete). Pri switchi Cisco, ktorý DENIS už číta cez
SNMP, a čiastočne pri piatich firewalloch a kontroléroch (nižšie) vám DENIS vie povedať, **že** sa konfigurácia
zmenila, **kedy** a pri switchi Cisco **či bola bežiaca konfigurácia uložená**. **Nepovie** vám, čo sa zmenilo ani
kto to zmenil, a žiadnu konfiguráciu neukladá. Časť pre Cisco bola otestovaná iba so zástupným switchom na
127.0.0.1: **proti skutočnému switchu zatiaľ nebežala.** Časti pre firewally a kontroléry vychádzajú z meraní v
laboratóriu majiteľa (uvedených v každej časti).

Nakoľko je každé tvrdenie na tejto stránke isté:

* **zdokumentované**: hovorí to text MIB alebo dokument výrobcu (menovaný);
* **overené**: prečítané v zdrojovom kóde DENIS, skontrolované vlastnými testami DENIS na 127.0.0.1 alebo videné na
  skutočnom zariadení (vtedy je uvedený dátum a zariadenie);
* **najlepší odhad**: ani jedno; ešte to treba overiť na skutočnom zariadení.

## Čo robí a čo nerobí

* **Úroveň 1: že sa zmenila, nie čo.** Konzola na každom pohľade hovorí „DENIS vie povedať, kedy sa konfigurácia
  zmenila, nie čo sa zmenilo.“ (overené). Sťahovanie konfigurácií zo zariadenia a zobrazovanie rozdielu medzi dvoma z
  nich (úroveň 2) **nie je postavené**. Od 4.11.0 môžete uložiť súbor, ktorý ste si uložili sami: [Konfiguračné
  súbory](config-files.md).
* **Žiadny text konfigurácie, žiadny príkaz, žiadne meno používateľa.** Neukladá sa nič, čo zariadenie pošle, okrem
  niekoľkých časových pečiatok. Tabuľka histórie Cisco, ktorá uvádza aj používateľa zmeny, sa nečíta, pretože meno
  používateľa je osobný údaj (overené: udalosť obsahuje iba surové čísla časových pečiatok a jeden príznak, či DENIS
  sám v tom čase zmenil port na tom switchi).
* **Iba na čítanie.** DENIS posiela požiadavky `GET` s prihlasovacími údajmi switcha na čítanie, rovnako ako pri zdraví
  portov. Na switch sa nič nezapisuje (overené).
* **Zo switchov v 4.6.0 iba Cisco.** Časové pečiatky sa žiadajú iba od switcha, ktorý DENIS rozpozná ako Cisco.
  Iná značka zobrazí „nepodporované“ a nič sa netvrdí (overené). FortiGate sa sleduje **iba čiastočne**, pozri
  [FortiGate: čiastočné sledovanie](#fortigate-čiastočné-sledovanie); firewall Palo Alto podľa commitov, pozri
  [Palo Alto: commity a zmeny, ktoré naň čakajú](#palo-alto-commity-a-zmeny-ktoré-naň-čakajú); smerovač MikroTik
  podľa vlastnej histórie, pozri [MikroTik: história zmien smerovača](#mikrotik-história-zmien-smerovača); kontrolér
  UniFi **čiastočne**, podľa toho, čo posiela do svojich zariadení, pozri
  [UniFi: konfigurácia poslaná do zariadenia](#unifi-konfigurácia-poslaná-do-zariadenia); kontrolér Omada podľa
  auditného záznamu lokality, pozri [Omada: auditný záznam lokality](#omada-auditný-záznam-lokality).
* **Žiadne upozornenie, žiadny incident, žiadna akcia.** Zmena je notifikácia (zvonček a vaše kanály), nikdy
  bezpečnostné upozornenie, a nevychádza z nej žiadne pravidlo, reakcia ani Autopilot (overené). Či bola zmena
  oprávnená, musí povedať človek.
* **Pre jednotlivé switche, predvolene vypnuté.** Switch, ktorý tu bol pred aktualizáciou, je „nerozhodnutý“ a
  neoslovuje sa, kým ho správca celej inštalácie nezapne (overené).

## Ako to funguje

Každé čítanie switcha so zapnutým sledovaním (bežný plán alebo *Načítať teraz*) si od switcha navyše v jednej
požiadavke vyžiada štyri hodnoty z CISCO-CONFIG-MAN-MIB a jeho dobu behu (zdokumentované: MIB ich pomenúva; že daný
model Catalyst na ne odpovedá, je najlepší odhad):

| Hodnota | Význam (zdokumentované) |
|---|---|
| `ccmHistoryRunningLastChanged` (`1.3.6.1.4.1.9.9.43.1.1.1.0`) | doba behu switcha v okamihu poslednej zmeny bežiacej konfigurácie |
| `ccmHistoryRunningLastSaved` (`...43.1.1.2.0`) | kedy sa bežiaca konfigurácia naposledy kamkoľvek skopírovala (nielen do štartovacej) |
| `ccmHistoryStartupLastChanged` (`...43.1.1.3.0`) | kedy sa naposledy zmenila štartovacia konfigurácia |
| `sysUpTime` | doba behu v čase čítania, aby sa hodnoty dali premeniť na časy |

DENIS uchováva jeden riadok na switch (najnovšie čítanie a surové čísla, s ktorými sa porovnáva) a jeden riadok na
udalosť. Porovnáva **iba surové čísla jedného spustenia switcha**, nikdy hodinové časy, takže posun hodín servera
DENIS alebo kalendárových hodín switcha nemôže zmenu vytvoriť ani skryť (overené v testoch).

Udalosti:

| Udalosť | Znamená | Nakoľko je čas istý |
|---|---|---|
| `changed` | bežiaca konfigurácia sa od predchádzajúceho čítania zmenila | vlastná časová pečiatka switcha, alebo „zistené medzi dvoma čítaniami“, keď žiadnu nedal |
| `saved` | štartovacia konfigurácia bola zapísaná | rovnako |
| `restart_unsaved` | switch sa reštartoval, kým zmeny neboli uložené | zistené medzi dvoma čítaniami |
| `log_reset` (4.10.1) | auditný záznam lokality Omada bol vymazaný alebo sa vrátil späť, alebo sa reštartoval router MikroTik: zmenu urobenú tesne predtým nevidno | zistené medzi dvoma čítaniami |

**Uložená, alebo nie.** DENIS hovorí, že bežiaca konfigurácia je *uložená*, keď sa štartovacia konfigurácia zapísala
v čase poslednej zmeny bežiacej alebo neskôr. Za uloženú ju považuje aj vtedy, keď sa bežiaca konfigurácia naposledy
zmenila do piatich minút od spustenia switcha (to je načítanie štartovacej konfigurácie pri štarte; najlepší odhad,
konštanta v programe). `ccmHistoryRunningLastSaved` sa na to nepoužíva, pretože sa mení aj vtedy, keď sa
konfigurácia kopíruje na súborový server (zdokumentované v MIB). Ak sa niektorá potrebná hodnota neprečítala, odpoveď je
*nie je známe*, nikdy „neuložená“ (overené).

### Čo sa nikdy nestane zmenou

* **Zlyhané čítanie.** Switch, ktorý neodpovedal alebo odpovedal iba čiastočne, dá vlastný výsledok (`failed`,
  `partial`, `not_supported`, `ok`). Neprečítaná hodnota sa nikdy neporovnáva s prečítanou, takže zlyhané čítanie
  nikdy nemôže vytvoriť „zmenu“ a nikdy neskryje základ porovnania (overené; test na každé pravidlo).
* **Prvé čítanie** po zapnutí sledovania nevytvorí udalosť: nie je s čím porovnávať (overené).
* **Reštart switcha.** Doba behu sa vráti späť, takže staré čísla nič neznamenajú: DENIS začne nový základ a
  nenazve to zmenou (overené). Od 4.6.1 sa za reštart považuje aj doba behu kratšia ako čas od predchádzajúceho
  čítania (switch sa spustil po tom čítaní, aj keď odvtedy beží dlhšie ako pri základe; najlepší odhad z kódu, na
  skutočnom switchi zatiaľ nevidené). Rovnaký test používajú čítania portov. Ak pri reštarte neboli zmeny uložené,
  povie to udalosť `restart_unsaved` a otvorené oznámenie „neuložené“ sa zavrie bez druhej správy (nikdy nepovie
  „teraz uložené“: zmeny sú stratené). Pretečenie doby behu po 497 dňoch nie je reštart: nový základ, žiadne
  `restart_unsaved` a čakajúce zmeny si ponechajú svoj čas (overené v testoch DENIS).
* **Čítanie bez doby behu.** Bez nej sa reštart nedá vylúčiť, takže sa nič neporovnáva a „uložená“ je v tomto čítaní
  „nie je známe“ (overené v testoch DENIS).
* **Zariadenie, ktoré sa nedá čítať**, nikdy neukazuje „zmenené“ ani „neuložené“ ako aktuálny fakt. Ukazuje „teraz
  neznáme“ a to, čo bolo naposledy známe, s časom (overené).

DENIS vidí len to, že sa niečo zmenilo **medzi dvoma čítaniami**, takže viac zmien medzi dvoma čítaniami je jedna
udalosť (najlepší odhad; porovnáva sa časová pečiatka switcha, ktorá by sa mala posunúť pri každej zmene).

## Nastavenie

1. Uistite sa, že switch je v zozname ([Switche](switches.md)) a že ho DENIS vie čítať (stačia prihlasovacie údaje na
   čítanie; údaje na zápis netreba).
2. V *Sieť*, v riadku switcha v *Sieťové prvky*, je pri switchi riadok „Konfigurácia“ (ako v konzole); správca celej
   inštalácie zapne sledovanie pre jeden alebo viac switchov (`PUT /api/switches/config-watch`). Vypnutím ostane
   história a otvorené oznámenie „neuložené“ sa zavrie bez správy (switch už nič nečíta, takže by ho nič nezavrelo);
   rovnako pri odstránení alebo pozastavení switcha alebo pri vypnutí sledovania konektora.
3. *Sieť → Zmeny konfigurácie* (ako v konzole) sa otvorí so stavovým riadkom („Sleduje sa 2 z 3 prepínačov a 1
   FortiGate (čiastočne)“, čo sa nedalo prečítať, čo nie je uložené) a so záložkou **Zmeny**: zariadenia, ktorých
   zmeny nie sú uložené, potom najnovšie zmeny, od najnovšej, všetkých sledovaných zariadení alebo jedného, ktoré
   vyberiete. Jeho záložka **Nastavenie** (`#network/config-changes/setup`) uvádza každé zariadenie v troch
   stĺpcoch: zariadenie a čo z neho DENIS číta, sledovanie (zaškrtávacie políčko switcha; firewall, router alebo
   kontrolér sa zapína vo vlastnom formulári; značka, ktorá ho neponúka, hovorí „Pre túto značku nie je
   podporované“) a stav s posledným čítaním a riadkom o uložení.
4. Na záložke Nastavenie zvoľte, po koľkých hodinách neuložených zmien sa otvorí oznámenie „neuložené“: 1 až 168,
   predvolene 1 (`unsaved_after_hours`, `PUT /api/config-watch/settings`).

Kto čo môže: každý prihlásený, kto smie čítať lokalitu switcha, číta zoznam a udalosti, a to aj API token oblasti
Sieť. Sledovanie zapína a vypína a nastavenie mení iba správca celej inštalácie (žiadny token, žiadny správca
lokality); obe sa auditujú (`switches.config_watch`, `config_watch.settings`).

## Oznámenia

Všetky v kategórii *infrastructure*, pre editorov a správcov (overené):

| Oznámenie | Kedy | Kanály |
|---|---|---|
| `config_changed` | konfigurácia sa zmenila | zvonček a kanály, zlúčené (pozri nižšie) |
| `config_saved` | štartovacia konfigurácia bola zapísaná | iba zvonček |
| `config_unsaved` / `config_unsaved_cleared` | zmeny sú neuložené zvolený počet hodín / boli uložené | zvonček a kanály |
| `config_restart_unsaved` | switch sa reštartoval s neuloženými zmenami | zvonček a kanály, vysoká závažnosť |
| `config_log_reset` (4.10.1) | to isté pre auditný záznam Omada alebo router MikroTik; opakovania počas hodiny sú jeden riadok | zvonček a kanály, varovanie |

Oznámenie uvádza, kedy, a nakoľko je čas istý („vlastná časová pečiatka switcha“ alebo „zistené medzi dvoma
čítaniami“). Keď DENIS v tom čase sám zmenil port na tom switchi (z vlastného záznamu akcií), oznámenie to povie,
aby ste vedeli odlíšiť svoju akciu od cudzej. Akcia, ktorú DENIS zaznamenal ako zlyhanú bez akejkoľvek zmeny na
zariadení, sa nepočíta a skúmaný čas nikdy nie je dlhší ako posledných 24 hodín (overené v testoch DENIS).
Oznámenie sa vydá aspoň raz, aj keď sa DENIS zastaví medzi zápisom a oznámením, a opakovanie sa zlúči do rovnakého
riadka (overené). Oznamuje iba aktívny uzol dvojice s vysokou dostupnosťou.

**Zlučovanie** (overené v testoch DENIS). Zmena sa zlučuje do oznámenia o predchádzajúcej zmene, kým prichádzajú s
odstupom kratším ako hodina, takže pracovná seansa je jedno oznámenie, ktoré pripočítava: každá zmena posunie
hodinu ďalej. Jedno oznámenie nikdy nepokrýva viac ako deň: nové sa začne najneskôr o polnoci UTC. Dôvodom je, že
zlúčená zmena sa do kanálov neposiela znova: bez limitu by zariadenie, ktoré sa mení pri väčšine čítaní, ostalo
jedným oznámením celé dni a poslala by sa vždy iba jeho prvá zmena. Zmena počas vlastnej akcie DENIS je
samostatné oznámenie, takže zmena človeka urobená po zmene DENIS sa do nej nikdy nepozorovane nezlúči. Uloženia
(`config_saved`) sa zlučujú rovnako.

## Upozornenia a stavy v Stave

Sledovaný switch je v jednom zo štyroch stavov ([Čo znamenajú štyri stavy](operations.md#čo-znamenajú-štyri-stavy)):
*Zhoršený* (dôvod `config_unsaved`), kým platí „neuložené“; *Nie je známe* (dôvod `config_not_read`), keď čítanie zlyhalo
a posledné čítanie, ktoré dostalo odpoveď (úplnú alebo čiastočnú), je staršie ako tri intervaly; *Nie je známe* ako
„Nesledované“, keď je sledovanie vypnuté. Stav zobrazuje tieto upozornenia, každé so stabilným kódom:

| Kód | Hovorí |
|---|---|
| `config_not_supported` (rada) | Sledovanie konfigurácie je zapnuté, ale tento switch neponúka časové pečiatky konfigurácie. |
| `config_partial` | Podarilo sa prečítať iba časť časových pečiatok; neprečítaná hodnota sa nikdy neporovnáva. |
| `config_read_failing` | Časové pečiatky sa nepodarilo prečítať vo viac ako 3 čítaniach; zmeny urobené medzitým sa nájdu pri ďalšom čítaní. |

`/metrics` obsahuje `denis_config_events_total{kind}` a `denis_config_unsaved` (počet sledovaných zariadení, ktorých
„neuložené“ platí; odstránené alebo už nesledované zariadenie sa nepočíta) (overené v kóde).

## Uchovávanie

Udalosti sa uchovávajú `config_history_days` (30 až 1 825, predvolene 400; nastavuje sa v *Retencia dát* v konzole
alebo cez `PUT /api/retention`, pozri [Prevádzka](operations.md#retencia)) a najviac 100 000 riadkov, najstaršie
odchádzajú prvé. Odstránenie switcha zo zoznamu alebo konektora, alebo *Vymazať všetky údaje*, odstráni jeho
riadky. Záznam neobsahuje žiadne tajomstvo ani konfiguráciu.

## FortiGate: čiastočné sledovanie

**Experimentálne**, vypnuté, kým vo vlastnom formulári konektora FortiGate nezaškrtnete *Upozorniť ma, keď sa zmenia
sledované časti jeho konfigurácie (Experimentálne)* (Sieť → Sieťové prvky, FortiGate, potom Upraviť). DENIS potom hovorí
„zmena v jednej zo sledovaných častí konfigurácie“, **nikdy** „konfigurácia sa zmenila“: číta pevný zoznam častí a
zmenu kdekoľvek inde nevidí.

**Čo bolo odmerané** (overené na skutočnom zariadení: FortiGate 40F majiteľa, 2026-11-18, sondou iba na čítanie,
ktorú majiteľ spustil v laboratóriu; verzia FortiOS sa s meraním nezaznamenala, ten istý kus v skorších testoch
bežal na 7.2.3, najlepší odhad, že stále beží):

* Každá odpoveď tabuľky `cmdb` cez REST API nesie vlastný token `revision` (32 hexadecimálnych znakov) a token sa
  posunie presne pri zmene tej tabuľky: komentár k pravidlu zmenil token `firewall/policy` a nie token
  `system/global`; názov hostiteľa zmenil `system/global` a nie `firewall/policy`. Dve čítania bez zmeny dali rovnaké
  tokeny.
* Čítanie s filtrom `format=` (`?format=policyid|name`) token stále nesie, takže DENIS žiada iba kľúčové polia.
* Žiadne jedno čítanie nepokrýva celú konfiguráciu: `monitor/system/ha-checksums` na samostatnej jednotke nič
  neodpovedá a `monitor/system/config-revision` vypisuje uložené revízie a po zmene pravidla ani názvu hostiteľa sa
  neposunul.
* Po opakovaných odmietnutých volaniach (HTTP 403, zdrojová adresa nebola dôveryhodný hostiteľ) FortiGate odpovedá
  HTTP 429.

**Ako ho DENIS číta.** Každých 15 minút, iba na uzle, ktorý smie konať, pošle DENIS jednu požiadavku `GET` na každú
sledovanú tabuľku s vlastnou adresou, API tokenom a nastavením TLS konektora, s 2 sekundami medzi dvoma čítaniami
(overené v testoch DENIS proti zástupnému FortiGate na 127.0.0.1). Na FortiGate sa nič nezapisuje. Porovná každý
token s tokenom z posledného čítania a ukladá iba názvy tabuliek a krátky hash každého tokenu, nikdy token, názov
objektu ani konfiguráciu (overené v tých istých testoch).

Sledované časti (16 tabuliek; prvé dve overené, o ostatných je najlepší odhad, že sa správajú rovnako):

| Časť | Tabuľky |
|---|---|
| pravidlá firewallu | `firewall/policy` (overené) |
| systémové nastavenia | `system/global` (overené) |
| adresy, skupiny adries a virtuálne IP | `firewall/address`, `firewall/addrgrp`, `firewall/vip` |
| služby a skupiny služieb | `firewall.service/custom`, `firewall.service/group` |
| rozhrania a zóny | `system/interface`, `system/zone` |
| statické trasy | `router/static` |
| tunely IPsec VPN | `vpn.ipsec/phase1-interface`, `vpn.ipsec/phase2-interface` |
| servery DHCP | `system.dhcp/server` |
| miestni používatelia a skupiny používateľov | `user/local`, `user/group` |
| administrátori | `system/admin` |

**Čo to znamená a aké to má limity:**

* **„Neuložené“ sa netýka.** FortiOS ukladá zmenu v predvolenom režime hneď (`cfg-save automatic`: zdokumentované), takže
  konzola zobrazuje „Ukladá sa hneď pri zmene“ a oznámenie „neuložené“ neexistuje.
* **Kedy:** „medzi“ dvoma čítaniami (zistené DENIS), nikdy čas z FortiGate.
* **Nepokryté:** všetko mimo 16 tabuliek (napríklad bezpečnostné profily, SD-WAN, logovanie, certifikáty, iné VDOM).
  Zmenu tam nevidno.
* **VDOM:** VDOM, ktorý uvádza konektor, inak predvolený VDOM FortiGate (root). Iné VDOM sa nečítajú (najlepší odhad, že
  globálne tabuľky odpovedajú v každom VDOM rovnako).
* **Tabuľka, ktorú tento model nemá** (HTTP 404 alebo 424), je „neponúkaná“ a nikdy nie je zmenou.
* **Odmietnuté alebo zlyhané čítanie sa nikdy nestane zmenou.** HTTP 401 alebo 403 čítanie okamžite zastaví, bez
  opakovania. HTTP 429 sa po 2 sekundách zopakuje raz, potom čítanie počká na ďalší cyklus. Čo sa neprečítalo, si
  ponechá poslednú hodnotu a porovná sa pri ďalšom prečítaní, takže zmena urobená medzitým sa nájde vtedy. Čítanie,
  ktoré neprečítalo nič, je „nepodarilo sa prečítať“; také, ktoré prečítalo iba niektoré časti, je „prečítané
  čiastočne“ (overené v testoch DENIS).
* **API token** potrebuje prístup na čítanie ku každej uvedenej tabuľke; tabuľka, ktorú nesmie čítať, to čítanie
  zastaví (HTTP 403), takže časti za ňou sa prečítajú iba čiastočne. Tabuľka administrátorov sa preto číta posledná.
* **Prvé čítanie** iba zaznamená tokeny; zmena sa nájde od druhého čítania.
* **Vlastné zmeny DENIS.** Každé zablokovanie a uvoľnenie, ktoré DENIS urobí cez tento FortiGate, zapisuje do
  sledovaných tabuliek (adresy, skupiny adries, pravidlá, služby). Keď DENIS použil alebo uvoľnil akciu cez tento
  konektor medzi dvoma čítaniami, udalosť a oznámenie hovoria „DENIS sám v tom čase urobil zmenu cez tento
  konektor“; udalosť sa aj tak zobrazí, pretože v tých istých minútach mohol niečo zmeniť aj človek (overené v
  testoch DENIS). Čítanie prečítané iba čiastočne ponechá čas posledného úplného ako začiatok „medzi“, takže ten
  začiatok môže byť ďaleko v minulosti; či DENIS konal, sa stále hľadá iba v posledných 24 hodinách.
* **Čas každého čítania** je čas, keď sa začalo (čítanie 16 tabuliek trvá asi minútu), takže zmenu urobenú počas
  jeho behu nájde ďalšie čítanie so správnym „medzi“ (overené v testoch DENIS). To isté platí pre každý konektor
  nižšie.

## Palo Alto: commity a zmeny, ktoré naň čakajú

**Experimentálne**, vypnuté, kým vo vlastnom formulári konektora Palo Alto nezaškrtnete *Upozorniť ma, keď prebehne
commit alebo zmeny naň čakajú (Experimentálne)* (Sieť → Sieťové prvky, firewall, potom Upraviť). DENIS potom hovorí,
**že prebehol commit** a **či zmeny čakajú na commit**. Nehovorí, čo sa zmenilo ani kto urobil commit.

**Čo bolo odmerané** (overené na skutočnom zariadení: PA-220 majiteľa s PAN-OS 10.1.14-h9, jeden vsys, samostatný,
2026-11-18, sondou iba na čítanie a API kľúčom roly s prístupom cez XML API k prevádzkovým požiadavkám a čítaniu
konfigurácie):

* Odpoveď `show system last-commit-info` (`type=op`, asi 6 kB) bola rovnaká pri každom čítaní bez commitu, po commite
  sa zmenila a pri nepotvrdenej zmene sa **nezmenila**.
* Odpoveď `show config list change-summary` bola krátka a pevná (55 bajtov), keď nečakala žiadna zmena, iná
  (95 bajtov), kým existovala nepotvrdená zmena, a po commite sa vrátila na prvú.
* `show system info` sa mení pri každom čítaní (obsahuje dobu behu): nepoužíva sa.

**Ako ho DENIS číta.** Každých 15 minút, iba na uzle, ktorý smie konať, pošle DENIS tieto dva príkazy ako `GET
/api/?type=op&cmd=…` s adresou, API kľúčom (v hlavičke `X-PAN-KEY`, nikdy v adrese) a nastavením TLS konektora, s
odstupom 2 sekúnd (overené v testoch DENIS proti zástupnému firewallu na 127.0.0.1). Na firewall sa nič nezapisuje
a žiadny commit sa nerobí.

* **Commit** je zmena prvej odpovede od posledného čítania: udalosť `changed`, „zistené medzi dvoma čítaniami“.
  DENIS uchováva iba krátky odtlačok (16 hexadecimálnych znakov SHA-256) tej odpovede, nikdy jej text. Odpoveď
  menuje správcu, ktorý urobil commit, a čas (najlepší odhad: jej polia sa nečítali), takže DENIS sa dozvie iba „medzi
  týmito dvoma čítaniami prebehol commit“.
* **Bez commitu** („uložené“ slovami switcha): zmeny čakajú, keď `<result>` druhej odpovede nie je prázdny. Že
  prázdna odpoveď je prázdny prvok `<result>`, je najlepší odhad z jej nameranej veľkosti; test ignoruje biele znaky,
  poradie atribútov a `<result/>`. Odpoveď, ktorú sa nepodarilo prečítať, je „nie je známe, či zmeny čakajú na
  commit“, nikdy „potvrdené commitom“ a nikdy „bez commitu“ (overené v testoch DENIS). Keď zmeny čakajú počet hodín,
  ktorý ste zvolili (`unsaved_after_hours`, predvolene 1), otvorí sa oznámenie „má zmeny, ktoré nie sú potvrdené
  commitom“; zavrie sa, keď už nič nečaká (commit, alebo sa zmeny vrátili).
* **Vlastné commity DENIS.** Zablokovanie cez statickú skupinu adries robí commit. Keď DENIS použil alebo uvoľnil
  akciu cez tento konektor medzi dvoma čítaniami (vlastný záznam akcií), udalosť a oznámenie hovoria „DENIS sám v tom
  čase urobil zmenu cez tento konektor“. Udalosť sa aj tak zobrazí: v tých istých minútach mohol urobiť commit aj
  človek (overené v testoch DENIS). Zablokovanie cez dynamickú skupinu commit nerobí.
* **Viac commitov medzi dvoma čítaniami** je jedna udalosť.
* **Odmietnuté alebo zlyhané čítanie sa nikdy nestane zmenou.** HTTP 401 alebo 403, alebo vlastná odpoveď PAN-OS
  „Invalid Credential“, čítanie okamžite zastaví, bez opakovania; HTTP 429 sa po 2 sekundách zopakuje raz, potom
  čítanie počká na ďalší cyklus. Čo sa neprečítalo, si ponechá poslednú hodnotu (overené v testoch DENIS).
* **Prvé čítanie** iba zaznamená odtlačok; commit sa nájde od druhého čítania.

**Otvorené (najlepší odhad, neodmerané):** či odpoveď menuje správcu (zámerne sa nepozeralo); či commit, ktorý PAN-OS
robí sám po reštarte, posunie prvú odpoveď (ak áno, reštart sa prejaví ako jedno `changed`); či čiastočný commit
alebo commit poslaný z Panorama vyzerá rovnako (najlepší odhad: áno); dvojica s vysokou dostupnosťou (každý firewall je
vlastný konektor a hlási vlastné commity); multi-vsys (príkazy sú pre celé zariadenie, najlepší odhad); iné verzie
PAN-OS a modely.

## MikroTik: história zmien smerovača

**Experimentálne**, vypnuté, kým vo vlastnom formulári konektora MikroTik nezaškrtnete *Upozorniť ma, keď sa zmení
jeho konfigurácia (Experimentálne)* (Sieť → Sieťové prvky, router, potom Upraviť). DENIS potom hovorí, **že sa
konfigurácia zmenila, aspoň raz, medzi dvoma čítaniami**. Nehovorí, čo sa zmenilo ani kto to zmenil. **Iba
RouterOS 7**: RouterOS 6 nemá REST API (iba binárne API) a nie je podporovaný.

**Čo bolo odmerané** (overené na skutočnom zariadení: hEX E50UG majiteľa s RouterOS 7.21.4, 2026-11-18, sondou iba
na čítanie):

* `GET /rest/system/history` (aj s `?.proplist=time`) odpovedal pri každom čítaní bez zmeny rovnako; každá zmena
  konfigurácie urobená v termináli (pridanie položky do address-list, jej odstránenie) pridala jednu položku (id
  `*6`, `*7`, od najnovšej) a zmenila odpoveď.
* `GET /rest/system/resource?.proplist=uptime` sa mení s časom (číta sa iba kvôli dobe behu).
* Log routera tiež rástol pri každej zmene, ale je hlučný a drží sa v pamäti: nepoužíva sa.

**Ako ho DENIS číta.** Každých 15 minút, iba na uzle, ktorý smie konať, pošle DENIS `GET
/rest/system/history?.proplist=.id,time` a o 2 sekundy `GET /rest/system/resource?.proplist=uptime`, s adresou,
používateľom, heslom, pripnutým certifikátom a nastavením TLS konektora (overené v testoch DENIS proti zástupnému
routeru na 127.0.0.1). Žiadosť iba o `.id` a `time` znamená, že príkazy z histórie a mená používateľov sa do DENIS
nikdy neposielajú (`.proplist` je zdokumentované syntax REST; že táto verzia odpovedá na `.id,time` rovnako ako na
samotné `time`, je najlepší odhad). Na router sa nič nezapisuje.

* **Zmena** je nová najnovšia položka alebo iný odtlačok id všetkých položiek: udalosť `changed`, „zistené medzi
  dvoma čítaniami“. DENIS uchováva najnovšie id a 16-znakový odtlačok, nikdy text položky. Časy položiek v odtlačku
  nie sú: či RouterOS zapisuje čas staršej položky relatívne k dnešku (takže sa jej text o polnoci zmení), nie je
  odmerané, a samotné id sa posunie pri každej novej položke. Odtlačok zapísaný skorším testovacím zostavením sa
  pri prvom čítaní nahradí bez udalosti (overené v testoch DENIS).
* **História drží najviac 100 položiek** (zdokumentované, MikroTik „Configuration Management“). Keď je plná, nová položka
  vytlačí najstaršiu a počet ostáva 100. DENIS preto **nikdy neporovnáva počet položiek**; porovnáva najnovšie id a
  odtlačok, ktoré sa posunú oba (overené v testoch DENIS). Viac zmien medzi dvoma čítaniami je jedna udalosť
  („aspoň raz“).
* **„Neuložené“ sa netýka.** RouterOS zmenu použije a uchová hneď (zdokumentované), takže konzola zobrazuje „Ukladá sa
  hneď pri zmene“ a oznámenie „neuložené“ neexistuje.
* **Reštart.** Keď sa doba behu vrátila späť, alebo z nej vyplývajúci začiatok leží viac ako 2 minúty po známom,
  DENIS si urobí nový základ a nenazve to zmenou, nech história hovorí čokoľvek (overené v testoch DENIS). Druhý test
  používa hodiny servera DENIS: posun tých hodín dopredu môže vyzerať ako reštart, čo vytvorí iba nový základ (zmena
  sa môže prehliadnuť, žiadna sa nevymyslí). História sa porovnáva iba v čítaní, ktoré prečítalo aj dobu behu.
  Od 4.10.1 je to udalosť `log_reset` s vlastným oznámením: zmenu urobenú medzi posledným čítaním a reštartom
  nevidno.
* **Vlastné zmeny DENIS.** Keď DENIS použil alebo uvoľnil akciu cez tento konektor medzi dvoma čítaniami, udalosť a
  oznámenie to povedia; udalosť sa aj tak zobrazí.
* **Odmietnuté alebo zlyhané čítanie sa nikdy nestane zmenou.** HTTP 401 alebo 403 čítanie okamžite zastaví, bez
  opakovania; HTTP 429 sa po 2 sekundách zopakuje raz, potom čítanie počká na ďalší cyklus. Čo sa neprečítalo, si
  ponechá poslednú hodnotu (overené v testoch DENIS).
* **Prvé čítanie** iba zaznamená históriu; zmena sa nájde od druhého čítania.

**Otvorené (najlepší odhad, neodmerané):** či sa zmena urobená cez REST API (ako vlastné blokovania DENIS) objaví v
histórii; či reštart históriu vymaže (tak či tak sa to rieši: reštart je nový základ); či zmeny v bezpečnom režime,
ktoré sa vrátia, nechajú položku; iné verzie RouterOS 7 a modely; či skupina používateľa potrebuje na čítanie
histórie viac ako politiky `read`, `api` a `rest-api` (používateľ konektora ich má viac, takže to vie).

## UniFi: konfigurácia poslaná do zariadenia

**Experimentálne**, vypnuté, kým vo formulári konektora UniFi nezaškrtnete *Upozorniť ma, keď sa zmení konfigurácia
poslaná do zariadenia (Experimentálne)* (Sieť → Sieťové prvky, konektor UniFi, potom Upraviť). DENIS potom hovorí,
**že sa zmenila konfigurácia, ktorú kontrolér poslal do zariadenia lokality**, a pre koľko zariadení. Nehovorí, ktoré
zariadenie, čo sa zmenilo ani kto to zmenil. Toto je **čiastočné** sledovanie: vidí to, čo kontrolér posiela do
svojich zariadení, nie každé nastavenie kontroléra.

**Čo bolo odmerané** (overené na skutočnom zariadení: UniFi Cloud Gateway Ultra majiteľa s prístupovým bodom nanoHD,
2026-11-18, sondou iba na čítanie a lokálnym účtom iba na čítanie (Network: View Only); verzia aplikácie Network sa
nezaznamenala):

* Každý riadok `GET /proxy/network/api/s/default/stat/device` nesie `cfgversion` (16 hexadecimálnych znakov). Pri
  každom čítaní bez zmeny ostal rovnaký (zvyšok odpovede sa mení pri každom čítaní: počítadlá).
* Premenovanie prístupového bodu posunulo `cfgversion` **oboch** zariadení. Zmena doby prenájmu DHCP predvolenej
  siete ho posunula iba pre **jedno** zariadenie (bránu, najlepší odhad z pozorovaného správania).
* Aktualizácia kontroléra ho posunula znova (pre jedno zariadenie počas aktualizácie, pre obe po nej): aktualizácia
  sa javí ako poslaná konfigurácia. **Zmena teda môže nasledovať aj po aktualizácii kontroléra alebo zariadenia.**
* Pridanie a premenovanie klienta neposunulo nič: mená klientov nie sú konfiguráciou zariadenia.
* Vrátenie doby prenájmu **nevrátilo** skoršiu hodnotu. Hodnota hovorí „konfigurácia bola poslaná znova“, nie je to
  odtlačok nastavení: DENIS nikdy nepovie „vrátená späť“.

**Ako ho DENIS číta.** Každých 15 minút, iba na uzle, ktorý smie konať, pošle DENIS `GET
{prefix}/api/s/<site>/stat/device` s lokálnym účtom konektora (rovnaké prihlásenie a relácia ako pri akciách
konektora, takže kým relácia žije, žiadne ďalšie prihlásenie), adresou, lokalitou a nastavením TLS, s 2 sekundami
medzi dvoma konektormi (overené v testoch DENIS proti zástupnej konzole na 127.0.0.1). Z každého riadka berie iba
`_id` a `cfgversion`; zvyšok riadka (mená, MAC a IP adresy, porty, počítadlá) preskočí a nikdy neuchová. DENIS
uchováva pre každé zariadenie krátky odtlačok jeho id a ďalší z id a verzie a tiež počet zariadení (overené v
testoch DENIS). Nikdy nečíta nastavenia lokality (`rest/setting`) ani siete Wi-Fi (`rest/wlanconf`): obsahujú
tajomstvá, napríklad kľúče Wi-Fi. Na kontrolér sa nič nezapisuje.

* **Zmena** je zariadenie prítomné v oboch čítaniach, ktorého verzia sa posunula: udalosť `changed`, „zistené medzi
  dvoma čítaniami“, s počtom zmenených a počtom sledovaných zariadení. Viac zmien medzi dvoma čítaniami je jedna
  udalosť.
* **Zariadenie, ktoré pribudne alebo zmizne** (adoptované, odstránené alebo jeho riadok chýba), je zmena toho, čo je
  na lokalite, nie konfigurácie: DENIS ho vezme do záznamu alebo ho pustí **bez** udalosti (overené v testoch
  DENIS). Zmena iného zariadenia v tom istom čítaní sa stále ohlási a počíta iba to zariadenie. Samotné zariadenia
  ukazuje mapa siete.
* **Zariadenie, ktorého riadok nemá verziu**, si ponechá poslednú hodnotu a neporovnáva sa (čítanie sa zobrazí ako
  „prečítané čiastočne“); zoznam, v ktorom ju nedá žiadne zariadenie, alebo konektor, ktorý sa prihlasuje iba API
  kľúčom, zobrazuje „neponúkané“: či Integration API verziu dáva, nie je odmerané.
* **„Neuložené“ sa netýka.** Kontrolér zmenu použije hneď. Riadky nesú aj `known_cfgversion` a
  `last_config_applied_*`; čo znamenajú, je najlepší odhad, preto ich DENIS nečíta a o „uložení“ nehovorí nič.
* **Vlastné zmeny DENIS.** Akcia DENIS s portom (profil portu, vypnutý port) mení konfiguráciu switcha. Keď DENIS
  použil alebo uvoľnil akciu cez tento konektor medzi dvoma čítaniami, udalosť a oznámenie hovoria „DENIS sám v tom
  čase urobil zmenu cez tento konektor“; udalosť sa aj tak zobrazí.
* **Odmietnuté alebo zlyhané čítanie sa nikdy nestane zmenou.** HTTP 401 (zabudnutá relácia: jedno nové prihlásenie,
  vlastné tej relácie) alebo 403 čítanie zastaví; HTTP 429 sa po 2 sekundách zopakuje raz, potom čítanie počká na
  ďalší cyklus. Čo sa neprečítalo, si ponechá poslednú hodnotu (overené v testoch DENIS).
* **Prvé čítanie** iba zaznamená verzie; zmena sa nájde od druhého čítania.

**Otvorené (najlepší odhad, neodmerané):** zmena Wi-Fi, firewallu alebo profilu portu (najlepší odhad: kontrolér ich posiela
a verzia sa posunie); klasický (nie UniFi OS) kontrolér; či Integration API s API kľúčom dáva verziu; iné verzie
aplikácie Network; veľké lokality (číta sa najviac 2 000 zariadení; dlhší zoznam sa nečíta).

## Omada: auditný záznam lokality

**Experimentálne**, vypnuté, kým vo formulári konektora Omada nezaškrtnete *Upozorniť ma, keď sa v auditnom zázname
tejto lokality zaznamená zmena (Experimentálne)* (Sieť → Sieťové prvky, konektor Omada, potom Upraviť). DENIS potom
hovorí, **že v auditnom zázname kontroléra pre túto lokalitu bola medzi dvoma čítaniami zaznamenaná zmena**.
Nehovorí, čo sa zmenilo ani kto to zmenil.

**Čo bolo odmerané** (overené na skutočnom zariadení: softvérový kontrolér Omada majiteľa s routerom ER605 a
prístupovým bodom EAP110, 2026-11-18, sondou iba na čítanie a aplikáciou Open API s rolou Viewer; verzia kontroléra
sa tentoraz nezaznamenala):

* `GET /openapi/v1/{omadacId}/sites/{siteId}/audit-logs?page=1&pageSize=1` odpovedal jedným riadkom, ktorého polia
  obsahujú `time` (milisekundy od roku 1970). Riadok obsahuje aj to, čo sa zmenilo, staré a nové hodnoty, kto to
  urobil a odkiaľ.
* Pred akoukoľvek zmenou bol záznam prázdny. Po premenovaní prístupového bodu, zablokovaní klienta, jeho odblokovaní
  a spätnom premenovaní prístupového bodu sa objavil nový najnovší riadok.
* Obyčajné webové prihlásenie a odhlásenie záznam lokality **neposunulo**. **Globálny** auditný záznam
  (`/openapi/v1/{omadacId}/audit-logs`) sa pri webových prihláseniach posunul, takže nie je znakom zmeny konfigurácie
  a DENIS ho nikdy nečíta.
* Zoznam zariadení lokality nemá verziu konfigurácie: nepoužíva sa.

**Ako ho DENIS číta.** Každých 15 minút, iba na uzle, ktorý smie konať, sa DENIS opýta na zoznam lokalít (aby našiel
id lokality, ako to robí konektor) a o 2 sekundy na najnovší riadok auditného záznamu lokality, s aplikáciou Open API
konektora (`Authorization: AccessToken=…`; token sa zdieľa v pamäti s akciami konektora), adresou, Omada ID,
lokalitou, pripnutým certifikátom a nastavením TLS (overené v testoch DENIS proti zástupnému kontroléru na
127.0.0.1). Z odpovede berie iba `time` riadka a zvyšok zahodí neprečítaný: čo riadok hovorí, jeho staré a nové
hodnoty a meno osoby sa nikdy neukladajú, nelogujú ani nezobrazujú (overené v testoch DENIS, ktoré vložia hodnotu
do každého iného poľa a hľadajú ju vo všetkom, čo DENIS ukladá a odpovedá). Na kontrolér sa nič nezapisuje.

* **Zmena** je najnovší riadok neskorší ako známy, alebo prvý riadok v zázname, ktorý bol prázdny: udalosť
  `changed`, „zistené medzi dvoma čítaniami“. Viac riadkov medzi dvoma čítaniami je jedna udalosť.
* **Prázdny záznam** je východiskový bod „zatiaľ žiadna položka“, nie chyba.
* **Prerezaný alebo vymazaný záznam.** Keď sa najnovší čas vráti späť alebo sa záznam vyprázdni, DENIS si urobí nový
  východiskový bod a **nenazve** to zmenou (zmena sa môže prehliadnuť, žiadna sa nevymyslí; overené v testoch
  DENIS). **Ako dlho kontrolér auditný záznam uchováva, nebolo odmerané.**
  Od 4.10.1 je to udalosť `log_reset` s vlastným oznámením: novšie záznamy chýbajú, takže predtým zaznamenanú
  zmenu nemožno rozoznať.
* **Vlastné blokovania a odblokovania DENIS** sa zapisujú do toho istého záznamu (overené). Keď DENIS použil alebo
  uvoľnil akciu cez tento konektor medzi dvoma čítaniami, udalosť a oznámenie hovoria „DENIS sám v tom čase urobil
  zmenu cez tento konektor“; udalosť sa aj tak zobrazí, pretože v tých istých minútach mohol niečo zmeniť aj človek.
* **„Neuložené“ sa netýka.** Kontrolér zmenu použije hneď (najlepší odhad), takže „neuložené“ neexistuje.
* **Odmietnuté alebo zlyhané čítanie sa nikdy nestane zmenou.** Odmietnutý token sa raz obnoví a čítanie sa raz
  zopakuje; HTTP 403 čítanie okamžite zastaví; HTTP 429 sa po 2 sekundách zopakuje raz, potom čítanie počká na
  ďalší cyklus. Čo sa neprečítalo, si ponechá poslednú hodnotu (overené v testoch DENIS).
* **Prvé čítanie** iba zaznamená najnovší čas; zmena sa nájde od druhého čítania.

**Otvorené (najlepší odhad, neodmerané):** doba uchovávania auditného záznamu; či sa dá auditný záznam na kontroléri
vypnúť (vtedy sa nikdy nič neuvidí); či sa zaznamenáva každý druh zmeny; či rola Viewer smie čítať záznam na každej
verzii kontroléra (tu mohla); cloudový kontrolér (najlepší odhad: rovnaký tvar, iná adresa); iné verzie kontroléra.

## Čo je overené a čo nie

Overené (vlastné testy DENIS proti zástupnému switchu na 127.0.0.1): každý prípad porovnania (prvé čítanie, zlyhané
alebo čiastočné čítanie, reštart, časová pečiatka, ktorá ide dozadu, zmena medzi dvoma čítaniami, posuny hodín), že
sa neukladá nič okrem čísel časových pečiatok, oznámenia a ich zlučovanie a roly.

**Neoverené:** žiadny skutočný switch. Ktoré modely Catalyst a iné modely Cisco a verzie IOS alebo IOS XE odpovedajú
na tie tri objekty a akými číslami; či sa `ccmHistoryRunningLastChanged` posunie pri každom druhu zmeny (vrátane
zmeny urobenej kontrolérom alebo skriptom); ako to hlási zostava switchov; a či päťminútové pravidlo pre štartovaciu
konfiguráciu pri štarte sedí so skutočnými modelmi (najlepší odhad). Proti skutočnému switchu sa nič nespustilo.

Nepostavené: ukladanie konfigurácií, zobrazenie toho, čo sa zmenilo, menovanie toho, kto to zmenil, iné značky
(FortiGate sa sleduje iba čiastočne, firewall Palo Alto podľa commitov, router MikroTik s RouterOS 7 podľa histórie,
kontrolér UniFi čiastočne podľa toho, čo posiela do zariadení, kontrolér Omada podľa auditného záznamu lokality,
pozri vyššie; RouterOS 6 nie je podporovaný) a pravidlo detekcie „neočakávaná zmena konfigurácie“.

<!-- source-sha256: 6d1c531f8180e5613c1bd8f2eaac90c1af30a6bd31cf333855238c78f1033346 -->
