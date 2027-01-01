# Zóny a politiky

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/segmentation.md).*

DENIS pozoruje a upozorňuje; vašu sieť nemení. **Zóny a politiky opisujú, ako má byť vaša
sieť rozdelená. DENIS proti nim kontroluje prevádzku, ktorú vidí, a povie vám, keď
niečo prekročí hranicu. Túto prevádzku neblokuje** — pozri [Zabezpečenie](security.md) o tom, čo
DENIS vie a nevie urobiť so samotnou sieťou. „Politika“ tu znamená *to, proti čomu DENIS kontroluje
prevádzku*, nikdy pravidlo, ktoré DENIS sieti vnucuje.

Toto je polovica segmentácie o viditeľnosti a overovaní: aké sú zóny, ktoré cesty
medzi nimi existujú, ktoré cesty sú schválené a ktorá pozorovaná prevádzka schválenie porušuje. Miestom je
karta **Zóny** v konzole (administrátori vytvárajú a upravujú; ktokoľvek s prístupom do konzoly môže prezerať),
medzi *Sieť* a *OT*.

## Zóny: každé zariadenie a adresa patrí práve do jednej

**Zóna** je pomenovaná skupina koncových bodov, s ktorými sa má na hranici siete zaobchádzať rovnako — zóna
IEC 62443, VLAN s kamerami, „Kancelária“, „Servery“, „Hosťovská Wi-Fi“, „Bunka linky 1“.
Členstvo určujú **selektory**, nie uložený zoznam členov, takže nová kamera so štítkom
`cctv` alebo nová adresa v `10.0.20.0/24` sa do svojej zóny pridá bez toho, aby niekto zónu upravoval:

| selektor | zhoduje sa s |
|---|---|
| `device` | jedným konkrétnym zariadením |
| `tag` | zariadením, ktorého štítky v registri ho obsahujú |
| `meta_zone` | zariadením, ktorého pole registra „Zóna / bunka“ sa mu rovná |
| `purdue` | zariadením, ktorého úroveň Purdue v registri sa mu rovná |
| `site` | každým zariadením na tej lokalite |
| `type` | efektívnym typom zariadenia |
| `cidr` | zariadením, ktorého aktuálna adresa IPv4 patrí do siete, alebo holou adresou protistrany v nej; sieť IPv6 (`2001:db8:5::/48`) umiestňuje len adresy protistrán IPv6 |

Zóna má tiež zoznam **výnimiek** v rovnakých tvaroch selektorov: „10.0.20.0/24 okrem tlačiarne“.

Každé zariadenie a každá adresa protistrany patrí do **práve jednej** zóny, takže obraz zostáva
rozkladom, nie prekrývajúcim sa zmätkom: zariadenie s výslovným pripnutím `device` vyhráva hneď;
inak vyhráva prvá zóna (v poradí zobrazenia) so zhodným selektorom a bez zhodnej výnimky;
zariadenie, ktoré sa nezhoduje s ničím, skončí v pseudozóne **Bez zóny**. Adresa, ktorá nie je
známym zariadením, patrí do prvej zóny so selektorom `cidr`, ktorý ju obsahuje, inak do pseudozóny
**Internet** (verejná) alebo **Iné súkromné siete** (súkromná) — vrátane protistrán IPv6, keď sú zapnuté toky IPv6:
jedinečné lokálne adresy (`fc00::/7`) sú súkromné, globálne verejné. Vlastný hostiteľ DENIS sa rozlišuje ako
každé zariadenie, ale nikdy sa neposudzuje (nižšie). Editor zón prekrytia ukazuje, namiesto aby ich zakazoval
(„14 zariadení sa zhoduje s touto aj skoršou zónou; sú zaradené do *Servery*“), pretože ich zákaz by
znemožnil používať zónu podľa CIDR a zónu podľa štítku vedľa seba.

Každá zóna tiež nesie:

* **dôveru** (`untrusted` / `internal` / `restricted`) — len kontext zobrazenia a skóre;
* **predvolené správanie dnu a von** (`observe`, predvolené, alebo `deny`) — pozri „Posudzovanie prevádzky“ nižšie;
* **úroveň** (voliteľnú, na radenie, napr. v štýle Purdue) — len na zobrazenie, nikdy sa neposudzuje;
* **poznámky**, voľný text.

Pri aktualizácii sa žiadne zóny nevytvárajú automaticky — ani z existujúcich voľných textových hodnôt `zone`
v registri, ani z úrovní Purdue; každú zónu pridáva administrátor. Štartéry, ktoré by z týchto hodnôt
postavili návrh na kontrolu, zatiaľ nie sú postavené. Pole registra „Zóna / bunka“ tým nie je dotknuté
a ponecháva si súčasný popis; panel zariadenia ukazuje *vyriešenú* segmentačnú zónu samostatne
(„Segmentačná zóna: *CCTV*, podľa štítku `cctv`“), takže sa tie dve nikdy nepomýlia.

## Politiky: politiky zón, zoznamy povolení a vaše pravidlá IT a OT

**Politika** je jedného zo štyroch druhov, všetky uložené v tej istej tabuľke s revíziami pre optimistickú súbežnosť
a históriou, do ktorej sa len pridáva (takže „politika 17 v revízii 3“ je trvalý odkaz a každá úprava či obnova sa dá
vziať späť z jej histórie; zmazanie cez *Späť* v správe, ktorá po ňom nasleduje, 4.11.0, alebo neskôr cez `POST
/api/zones/{id}/restore` alebo `/api/policies/{id}/restore`. Obnovená politika iba oznamuje, kým jej reakciu znova
nenastavíte). Od 4.5 sa zóna nedá zmazať, kým ju pomenúva akákoľvek politika, zapnutá
či nie (409):

* **`zone_rule`** — „prevádzka zo zóny A do zóny B je povolená / zakázaná“, voliteľne len pre uvedené
  služby (protokol a porty; `tcp` alebo `udp` bez portov pokrýva aj priemyselné protokoly na tomto
  transporte). Na jednej strane je povolené `any`. `bidirectional: true` pokrýva oba
  smery jedným pravidlom.
* **`allow_list`** — „tieto zariadenia komunikujú **len** s týmito protistranami a službami“: prípad kamier a
  záznamníka, a to, čo vytvára [zmrazenie správania zariadenia](#zmrazenie-pozorovaného-správania-zariadenia).
  Protistrany môžu byť zariadenie, typ, štítok, CIDR, zóna (vrátane
  pseudozóny), `public`, `private` alebo `any`; každá položka môže vyžadovať aj **rolu** (spojenie
  otvoril subjekt, protistrana, alebo ktorýkoľvek), kontrolovanú len vtedy, keď je smer hrany
  potvrdený.
* **`it_watch` / `ot_watch`** — vaše existujúce pravidlá IT a OT, **presunuté doslovne**
  s bajt po bajte rovnakým porovnávaním a limitmi zvýšenými z 30 na 500 každé. Stále posudzujú len
  to, čo vždy posudzovali: tok (miestne zariadenie na adresu **mimo** sietí, ktoré DENIS
  monitoruje) pri `it_watch`, dekódovanú priemyselnú konverzáciu pri `ot_watch`. Upravujú sa na
  stránke *Pravidlá* ako predtým. Zobrazenie **Politiky** na karte Zóny ich vypisuje tiež, len na čítanie, každé
  so štítkom „IT pravidlo“ alebo „OT pravidlo“, s tým, čo hľadá a koho sa týka, a tlačidlom
  **Upraviť v Pravidlách**, ktoré otvorí stránku Pravidlá na tom pravidle; stránka Pravidlá odkazuje späť
  (**Politiky zón**), takže všetko, čo vie upozorniť na prevádzku, je v jednom zozname. Prečo pravidlo IT nie je riešením pre „tieto dve zariadenia by mali hovoriť len medzi sebou“, keď sú obe
  v sieťach, ktoré DENIS monitoruje, pozri v [Detekčné pravidlá › vaše vlastné pravidlá IT](detection-rules.md#it_watch-vaše-it-pravidlá-potrebuje---flows)
  — riešením je `zone_rule` alebo `allow_list`.

Pravidlo IT alebo OT a politika zóny sa prekrývajú len v úzkom prípade: „tento druh zariadenia nesmie hovoriť s
týmto druhom miesta“. Pravidlo IT (kamery do internetu) a `zone_rule` (CCTV do Internetu: zakázať) môžu
existovať obe a obe sa spustiť; vyvolajú rôzne upozornenia (`it_watch`, `segmentation_violation`) s
vlastnými dobami útlmu. Vaše pravidlo je „povedz mi, keď sa to stane“ nad jedným tokom alebo jedným príkazom; politika zóny je
„táto cesta je (nie je) schválená“ nad cestami, ktoré DENIS videl, dá sa vyskúšať v režime `record` a cituje sa
podľa revízie. Stlmenie upozornenia pre určité zariadenia je tretia vec, **výnimka**, na stránke
Pravidlá. Výber „ktoré zariadenia“ je na oboch stránkach rovnaký: zariadenie, typ, štítok, sieť a
(pri zónach a vašich pravidlách) úroveň Purdue, pole registra „Zóna / bunka“ alebo lokalita.

<a id="a-zone-as-a-watchs-subject"></a>
### Zóna ako subjekt pravidla

Pravidlo IT alebo OT môže vo svojich zoznamoch zariadení pomenovať **zónu** (pri pravidle IT *pre tieto zariadenia* a *nikdy pre*,
pri pravidle OT *ciele* a *povolení odosielatelia*; nikdy vo výnimke). Ukladá sa ako `{"kind": "zone", "value": "z:<id>"}`
a znamená presne to, čo znamená zóna: zariadenia, ktoré sa do nej vyriešia (prvá zhodná zóna podľa pozície, pripnutie
zariadenia prvé). Čo je dobré vedieť pred použitím:

* **Pravidlo sleduje zónu.** Úprava zóny, úprava inej zóny, ktorá z nej berie zariadenia (vyhráva prvá zhodná zóna),
  alebo presun zariadenia (štítok, pole registra, úroveň Purdue, adresa) menia, ktoré zariadenia pravidlo pokrýva, bez
  úpravy pravidla. Vlastné atribúty zariadenia sa čítajú v čase porovnania, ako pri každom inom subjekte pravidla;
  definície zón sú tie, ktoré segmentačný modul skompiloval pri poslednom načítaní (do sekúnd po úprave zóny). Živý
  detektor si zóny tiež prestavuje raz za minútu, takže zariadenie, ktorému sa zmenil štítok, typ alebo adresa, alebo
  nové zariadenie v sieti zóny sa do minúty posudzuje v novej zóne (dovtedy to, čo robí nové zariadenie, neposudzuje
  žiadna politika); načítanie, ktoré zlyhá (databáza bola krátko nedostupná), sa skúsi znova o 5 sekúnd.
* **Pozorované zaradenia sa počítajú.** Zariadenie, ktoré je v zóne len podľa adresy (`cidr`) alebo detegovaného typu, je
  pokryté ako každé iné; náhľad hlási, koľko ich je v zóne len týmto spôsobom, keďže tieto veci si zariadenie môže
  zmeniť samo.
* **Pravidlá IT vidia len vonkajšiu prevádzku.** Zóna v pravidle IT znamená prevádzku týchto zariadení na adresy
  mimo sietí, ktoré DENIS monitoruje. Karta, formulár a zoznam Politiky majú popis *iba vonkajšia prevádzka*.
  Pravidlá OT vidia dekódované priemyselné konverzácie medzi zariadeniami, vrátane východ-západ.
* **Chýbajúca zóna pravidlo pozastaví.** Pravidlo, ktoré pomenúva zónu, ktorá neexistuje (zmazaná, zóny ešte
  neskompilované alebo nenájdená po importe), sa nezhoduje s ničím a na stránke Pravidlá sa ukazuje ako pozastavené; nikdy sa
  nerozšíri. Konzola odmietne zmazať zónu, ktorú pravidlo sleduje (`409`, s vymenovaním pravidiel), a *nový* subjekt zóny
  musí pri uložení pomenovať existujúcu zónu. Zóny sa nedajú vypnúť; len vstavané miesta (Bez zóny, Internet, Iné
  súkromné siete) sa nedajú pomenovať.
* **Strana zóny hovorí, kto ju sleduje.** Zoznam zón, editor zóny a jej história pomenúvajú pravidlá, ktoré
  zónu sledujú, a po úprave, zmazaní alebo obnove zóny konzola hlási, koľko zariadení každá sledovaná zóna
  získala alebo stratila (zapisuje sa aj do auditného záznamu, `watches_following`), pretože presun zariadenia z jednej zóny ho môže
  presunúť do inej.
* **Prečo sa zhodovalo, neskôr.** Upozornenie pravidla nemá revíziu politiky, preto to, ktoré sa zhodovalo cez zónu, zaznamená v podrobnostiach
  id, meno a revíziu zóny, ako bolo zariadenie zaradené, a snímku segmentácie (`zone_subject`); obsah
  revízie je v histórii zóny.
* **Export a import.** `GET /api/rules/export` zapisuje pri každom subjekte zóny meno zóny do `note`. Import
  súboru, ktorého id zóny tu existuje pod iným menom, je odmietnutý (id zón sa medzi inštaláciami líšia), rovnako ako
  taký, ktorý pomenúva neexistujúcu zónu. Starší DENIS nový druh pri importe odmietne s „unknown subject kind“. Ak sa DENIS zníži
  na staršiu verziu s uloženým takým pravidlom, staršia verzia berie subjekt zóny ako nezhodný so žiadnym zariadením: pravidlo, ktorého zoznam *pre tieto zariadenia*
  alebo *ciele* pomenúva len zóny, potom nenájde nič, ale zóna v zozname *nikdy pre* alebo *povolení odosielatelia* nevylúči
  nikoho, takže také pravidlo bude upozorňovať na viac. Pred znížením verzie odstráňte subjekty zón.

`zone_rule` alebo `allow_list` má **režim**: `alert` (predvolený po ručnom uložení) alebo `record`. V režime `record`
sa presne tie isté porušenia ukladajú so závažnosťou `info` — viditeľné v Udalostiach a v počte porušení samotnej
politiky — a nikdy sa nevyvolajú ako upozornenie ani sa nikam neposielajú. Takto sa politika vyskúša skôr, než niekoho
vie zobudiť. Politika v režime `record` nikdy nestojí pred inou (4.10.1): keď to isté spojenie porušuje aj politiku v
režime `alert` alebo predvoľbu hranice, tá svoje upozornenie vyvolá, a čo sa iba zaznamená, nemíňa hodinový počet
upozornení klienta.

Limity (zvýšenie tých, ktoré mali vaše pravidlá predtým, nie ich odstránenie): 500 `it_watch`, 500 `ot_watch`,
1000 `zone_rule`, 500 `allow_list` (každý do 200 položiek), 64 zón.

## Posudzovanie prevádzky: `segmentation_violation`

DENIS posudzuje každú **hranu**, ktorú pozoruje — záznamy východ-západ (miestne ↔ miestne, predvolene vypnuté, vyžaduje
zachytávanie tokov), toky (miestne ↔ von) a dekódované priemyselné konverzácie — proti aktuálnym
zónam a politikám, naživo, v detektore, kde sa každá už pozoruje. Je to zovšeobecnenie
tvaru existujúceho pravidla `ot_purdue_skip` (po dvojiciach, bez učenia, pevná doba útlmu), ale
číta *zóny*, nie len úrovne Purdue, a číta každý zdroj hrán, nie len dekódovanú priemyselnú
prevádzku.

Pre hranu so stranou klienta C a stranou servera S:

1. **Kontrola zoznamu povolení.** Pre každý zapnutý `allow_list`, ktorý pomenúva C alebo S ako subjekt: ak nič v
   jeho zozname `allowed` nezodpovedá prevádzke z pohľadu toho subjektu, je to porušenie.
2. **Kontrola zón** (len keď sa C a S vyriešia do rôznych zón):
   * zapnuté `zone_rule` **deny** pokrývajúce dvojicu a službu vyhráva priamo (kontroluje sa pred každým
     povolením, takže širšie povolenie nikdy nemôže prebiť výslovný zákaz);
   * inak zapnuté `zone_rule` **allow**, ktoré ju pokrýva, prevádzku prepustí;
   * inak, ak je **predvolené správanie dnu** cieľovej zóny alebo **predvolené správanie von** zdrojovej
     zóny `deny`, prechod je porušením („hranica zóny, ktorú nič nepovoľuje“);
   * inak je prechod jednoducho *neposúdené* — opísaný, bez upozornenia.
   * Keď smer hrany nie je potvrdený (tok, alebo uhádnutá zhoda portu), kontrolujú sa obe orientácie
     a **porušenie sa vyvolá, len keď to hovoria obe** — pochybnosť ide v prospech
     prevádzky, takže uhádnutý smer nikdy nezmení povolenú cestu opačne na
     „zóna X dosiahla zónu Y“.
3. Prevádzka vnútri zóny sa na úrovni zón nikdy neposudzuje (`allow_list` ju môže stále pokryť). Vlastná prevádzka
   DENIS a hrany nasiate základnou líniou bez skutočného pozorovania sa nikdy neposudzujú.

Každé porušenie nesie pevné, zdokumentované skóre: **+70** za výslovný zákaz, **+(vlastné skóre
politiky, predvolene 60)** za minutie zoznamu povolení, **+55** za predvolenú hranicu, ktorú nič
nepovoľuje; o **+15** viac za dekódovaný príkaz zápisu/riadenia, **+10**, keď je zóna na vzdialenej strane hodnotená ako
*restricted*, **+10**, keď je zóna na blízkej strane hodnotená ako *untrusted*. Upozornenie pomenúva zariadenia,
zóny (so zaradením každej strany — potvrdeným štítkom/typom/atď., alebo len pozorovaným z
adresy), politiku a jej revíziu a istotu smeru, v tej istej časti *Segmentácia*
dialógu upozornenia.

Obmedzenie šumu: doba útlmu `segmentation_cooldown_hours` (predvolene 6) na (klient, protistrana, protokol,
port, príčina); všetky nové porušenia toho istého klienta a príčiny v jednej dávke príjmu sa stanú **jedným**
upozornením („a ďalších N“); po šiestich upozorneniach na jedného klienta za hodinu sa ďalšie v tej hodine ukladajú
len ako `info`. `segmentation_violation` sa pridáva do existujúceho vzoru incidentu `ot_intrusion` a
spolu so skenovaním siete (`lan_scan`/`lan_sweep`) na tom istom zariadení tvorí vlastný incident **`lateral_movement`**
— pozri [Incidenty](incidents.md).

`ot_purdue_skip` zostáva presne tak, ako je. Keď existujú zóny podľa úrovní Purdue (štartér Purdue),
OT konverzácia mimo úrovne môže spustiť obe pravidlá — to sa očakáva, nie je to chyba, a `ot_purdue_skip`
možno na stránke Pravidlá vypnúť, ak sa pre lokalitu stane nadbytočným.

## Bezpečnostný model

* **Posudzovanie prevádzky, vyvolávanie upozornení a určovanie členstva v zónach sú automatické** — sú to
  pozorovania, rovnaká latka, akú DENIS uplatňuje všade inde.
* **Vytvorenie, úprava, zmazanie či obnova zóny alebo politiky je vždy na administrátorovi**, cez konzolu, s náhľadom
  zmeny pred uložením a verzovaním po ňom (`revision`, 409 pri zastaranej úprave, história a obnova). Žiadne opätovné
  potvrdenie heslom — toto mení to, čo DENIS *hovorí*, nie sieť, rovnaká latka ako pri `PUT /api/rules`.
* **DENIS sa politiku nikdy nenaučí sám.** Nič nepovýši pozorovanú prevádzku na „povolenú“ samo;
  politiku vytvorí alebo rozšíri len uloženie človekom.
* **Nič tu predvolene neblokuje ani nemení nič v sieti.** Žiadna zóna, politika ani porušenie
  samo nespôsobí blokovanie: blokovania robí administrátor, po jednom, cez konektory
  vynucovania opísané nižšie v [Konektory vynucovania](#konektory-vynucovania). To, čo
  zóny a politiky do toho dodávajú, je len *návrh* (ďalšia odrážka). Jedinou výnimkou je
  automatické vynucovanie podľa pravidiel (úroveň (b), experimentálne, predvolene vypnuté): keď ho administrátor
  zapne a označí preň politiku, táto politika môže zablokovať alebo dať do karantény zariadenie, ktoré ju
  opakovane porušuje (pozri [Vynucovanie, automatizácia](enforcement.md#automatizácia)).
* **Keď sa táto politika splní** (4.2, [Akcie pravidiel](enforcement.md#akcie-pravidiel)). Uložená politika zóny alebo zoznam povolení
  má voľbu vo formulári: *Len ma upozorniť* (predvolené), *Pripraviť reakciu na moje schválenie* alebo *Reagovať
  automaticky* (experimentálny). Pri „pripraviť“ DENIS počíta, ako často zariadenie politiku opakovane porušuje, a keď
  to urobilo opakovane (predvolene v 3 samostatných minútach vzdialených aspoň 10 minút, v priebehu dňa), pripraví
  reakciu: zariadenie, reakciu (zablokovať zariadenie alebo ho dať do karantény), na ako dlho a konektor na ceste
  zariadenia. Čaká na vás pod „Čaká na vaše schválenie“ (Sieť → Reakcia, stránka Upozornenia, panel zariadenia a
  zvonček). **Skontrolovať…** len otvorí dialóg plánu, vyplnený; nič sa neblokuje, kým nenapíšete dôvod a
  nepotvrdíte heslom, presne ako pri každej inej akcii. Blokovanie z neho vytvorené ho zavrie. Reakcie sa
  pripravujú len vtedy, keď je vynucovanie zapnuté a konektor alebo switch by na zariadenie mohol konať; nikdy pre
  samotný DENIS, bránu, sieťové zariadenia a servery, priemyselné zariadenia, zariadenie s otvoreným konfliktom adries alebo
  na zozname Nezasahovať, nie kým DENIS na zariadení koná, a nie pre zariadenie, ktoré pokrýva výnimka segmentačného pravidla
  (zariadenie alebo zariadenie, ktoré dosiahlo), ani kým to pravidlo beží ako skúšobné (4.5: nevyvoláva sa ani jeho upozornenie), a porušenie so skóre pod vlastným
*Upozorniť až od skóre* pravidla sa doň nepočíta. Zatvárajú sa samy po 3 dňoch bez nového
  porušenia. Pripravuje ju len politika, ktorá je zapnutá a v režime `alert` (nie `record`). Prahy sú uložené
  pod nastavením `nac_prompts` a `GET /api/nac/prompts` ukazuje platné hodnoty. Nastavenie 4.1 „Offer to block
  devices that violate this“ (`offer_block`) sa číta ako „pripraviť“.

  *Overené a neoverené:* počítanie, brány, výber konektora a ukladanie pokrývajú testy s
  ručne postavenými porušeniami a simulovanými konektormi a bežia na SQLite aj PostgreSQL; na živej sieti
  zatiaľ nič videné nebolo.

## Matica zón

Predvolené zobrazenie karty Zóny: úloha na pozadí raz za 5 minút prejde `edges`, posúdi každý riadok
tým istým `segmentation::judge`, ktorý používa živý detektor, a výsledok zoskupí podľa dvojice zón. Bunka ukazuje
*porušenie* (červená), *neposúdené* (jantárová), *povolené* alebo *zamietnuté, nič nezaznamenané* (zelená — to druhé
je bunka pre dôkaz o súlade: zakazujúce pravidlo alebo predvolená hranica dvojicu pokrýva a vo zvolenom okne
nič neprešlo), *nič nezaznamenané* (prázdna — žiadne pravidlo, žiadna prevádzka) alebo **nepokryté** (šrafovaná sivá).

**Nepokryté je jediný stav, ktorý sa oplatí čítať pozorne.** Prevádzka miestne ↔ miestne iná než dekódované
priemyselné protokoly je viditeľná len tam, kde je zapnuté účtovanie východ-západ (Nastavenia → Zachytávanie → Sieťové
rozhranie; predvolene vypnuté). Dvojica zón tej istej lokality, ktorej jediným možným dôkazom je prevádzka
východ-západ
a ktorej lokalita ho nemá zapnutý, ukazuje *nepokryté* — nikdy *nič nezaznamenané* a nikdy *zamietnuté, nič
nezaznamenané* — lebo DENIS naozaj nemá dôkaz ani jedným smerom. Záhlavie matice to hovorí
jednoduchými slovami vždy, keď niektorá lokalita nie je pokrytá. Okno sa počíta ako pokryté iba vtedy, keď sa táto prevádzka zaznamenávala
počas celého okna: vypnuté účtovanie alebo DENIS či agent, ktorý viac než deň nebežal, ho začne odznova
a dlhšie okno ukazuje *nepokryté*, kým neprejde dosť dní. Dvojica naprieč zónami, ktorú by sa cez dvojicu zariadení tej istej
lokality nikdy nedalo pozorovať (žiadna lokalita nemá členov v oboch zónach), tejto bráne nepodlieha: ukazuje
svoj obyčajný stav, keďže nebolo nikdy čo skrývať.

Kliknutím na bunku sa otvorí zásuvka s dvojicami zariadení a službami za ňou (najnovšie prvé,
obmedzené na lokality rovnako ako iné vzťahové dopyty prehliadača) a tlačidlá *Povoliť…*/*Zamietnuť…*,
ktoré otvoria formulár pravidla zóny predvyplnený tou dvojicou a rozhodnutím — ten istý skontrolovaný formulár, ktorým
prechádza každá iná politika zóny, nikdy sa nepoužije automaticky. Vlastná časť
*Segmentácia* upozornenia `segmentation_violation` (zóny, príčina, politika, istota smeru) má to isté tlačidlo *Povoliť toto…*,
predvyplnené z uloženého dôkazu upozornenia.

Výber okna (1/7/30 dní) a úvaha o pokrytí a súlade vyššie platia rovnako pre
celú maticu aj zásuvku jednej bunky.

Od 4.5 si každá bunka ponecháva **naposledy videné** hrany (do 200) a z porušení a neskontrolovaných hrán
každé vlastných 200 najnovších, od 4.11.0 pre každú dvojicu lokalít osobitne, takže stav bunky v ľubovoľnom okne, aj
pre čitateľa jednej lokality, je ten, ktorý dáva celý prechod: stará hrana s nízkym číslom,
ktorá je dnes stále aktívna, nikdy nevypadne kvôli novším riadkom. Odpoveď nesie `truncated: true`, keď sa prechod zastavil na
svojom limite (2 000 000 hrán) a staršie hrany neboli preskúmané.

## Zmrazenie pozorovaného správania zariadenia

Blok Segmentácia v okne zariadenia (sekcia Sieť) má *Zmraziť správanie tohto zariadenia…* (administrátori). Prečíta
vlastné `edges` toho zariadenia za posledných 1 až 30 dní (predvolene 14) a zmení ich na
návrh `allow_list` na kontrolu: jeden kandidát na (protistrana, protokol, port, rola), so svojím
dôkazom (prvé a posledné videnie, okná zachytávania, istota smeru, ktoré zdroje ho napájali). Kandidát
videný len v jednom okne zachytávania je predvolene odškrtnutý („videné raz — často šum alebo jednorazovka“) a
viac ako päť rôznych verejných adries zdieľajúcich jeden protokol/port sa zbalí do jednej položky „akákoľvek verejná
adresa“ (rotujúca služba, aby zoznam zostal skontrolovateľný). **Výpočtom návrhu sa nič nezapisuje.**
Zobrazí sa na kontrolu — každú položku možno zaškrtnúť či odškrtnúť a upraviť meno, režim, skóre a
útlm — a skutočnou politikou sa stane, až keď ho administrátor cez *Uložiť* pošle na ten istý
`POST /api/policies`, cez ktorý ide každá ručne písaná politika. Predvolene sa ukladá v režime `record`:
porušenia sa ukladajú a ukazujú, nikdy sa neoznamujú, kým ho administrátor neprepne na `alert`.

Lokalita s vypnutým účtovaním východ-západ dostane v návrhu upozornenie: zmrazený zoznam obsahuje len
prevádzku na vonkajšie adresy a dekódované priemyselné konverzácie a začal by hlásiť
prevádzku s miestnymi zariadeniami hneď, ako sa účtovanie východ-západ zapne.

„Zmraziť každý {type} na tejto lokalite“ (vlastný filter typu zoznamu zariadení, rovnaký dialóg) vyrieši každé
zhodné zariadenie — okrem hostiteľa DENIS a vyradených či stratených zariadení — a každé výslovne pomenuje
ako subjekt `device` (dnešný slovník selektorov nemá jediný selektor „typ A lokalita“,
preto sa ohraničená skupina konkrétnych zariadení vyjadruje výslovným zoznamom). Nad 50 zhodnými zariadeniami
je to odmietnuté, nie ticho skrátené („zmrazte menšiu skupinu, alebo radšej napíšte politiku
zóny“), rovnako nad 200 rôznych protistrán/služieb v skupine.

## Konektory vynucovania

*Nastavenia → Politika reakcie* je miesto, kde administrátor dovolí DENIS zablokovať zariadenie. Je oddelené od zón a politík:
žiadna politika sama nič neblokuje. Všetko je vypnuté, kým to niekto nezapne, a každé blokovanie je rozhodnutím
jedného administrátora, urobeným pre jedno zariadenie naraz.

* **Prepínač.** *Správcom povoliť blokovanie zariadení z DENIS* je predvolene vypnutý. Jeho vypnutie hneď zastaví nové blokovania
  a žiadne nevráti. Na tej istej stránke sa nastavuje najviac blokovaní za hodinu (predvolene 10, najviac 100, za všetkých
  administrátorov spolu). Prepínač a limit platia pre porty switchov aj pre každý konektor nižšie.
* **Kto a ako.** Len prihlásený administrátor (nikdy API token, nikdy `--insecure-no-auth`). Blokovanie sa začína
  **skúšobným behom**, ktorý ukáže, čo by sa stalo, a každé upozornenie či odmietnutie, potom potrebuje **dôvod** (3 až 200 znakov)
  a znova **heslo** administrátora. Kontrola hesla sa počíta do [limitov
  prihlásenia](security.md#limity-prihlásenia-a-zablokovanie) účtu. Každé blokovanie sa audituje (`nac.<connector>.block…`), drží v účtovnej knihe a
  oznamuje na výstražných kanáloch.
* **Uvoľnenie** je vždy možné: prepínač ani hodinový limit ho **nezastavia** a ochrany nižšie ho nikdy
  neodmietnu. Blokovania, ktoré DENIS urobil a nevrátil, sú uvedené pod *Momentálne blokované systémom DENIS* s
  tlačidlom **Uvoľniť** a v paneli zariadenia. Blokovanie konektora, ktorý bol odvtedy odstránený alebo pozastavený, zostáva
  uvedené, bez tlačidla. Blokovanie vytvorené cez starú požiadavku *Blokovať…* konektora (do 4.6) DENIS od 4.9.0
  neuvoľňuje (staré *Odblokovať…* odpovedá `410 retired`): uvoľnite ho na zariadení a potom záznam zavrite cez
  *Vyriešené ručne…* ([Vynucovanie](enforcement.md)).
* **Konektory.** Zapojených je všetkých dvadsaťdva druhov v kóde: porty switchov cez SNMP, FortiGate, Palo Alto, Check
  Point, Juniper SRX, Cisco ASA, Cisco FTD cez FDM a cez FMC, SonicWall, WatchGuard, OPNsense, MikroTik RouterOS
  (zoznam adries a dve pravidlá forward drop cez REST API),
  NSX-T, UniFi, TP-Link Omada, Meraki, Cisco Catalyst 9800, AWS, Azure, Hyper-V, Proxmox a RADIUS Disconnect. Každý má
  stránku nastavenia v `docs/nac/` (uvedenú pod *Setup notes* konektora). Firewally blokujú adresu zmenou skupiny
  alebo zoznamu, ktorý vlastníte; UniFi, Omada a Meraki blokujú MAC; AWS, Azure, Hyper-V a Proxmox presunú VM do
  karanténnej skupiny alebo firewallu; RADIUS a Catalyst 9800 ukončia reláciu. Ktoré akcie sú označené *Experimentálne* a
  potrebujú laboratórne prepínače a ktoré nie, je po jednotlivých akciách v [matici schopností](enforcement.md#matica-schopností).
* **Chránené zoznamy.** Každý konektor má vlastný zoznam *Never block these ...* (adresy, MAC, mená VM, id inštancií,
  hostia alebo ciele). Dajte naň samotný DENIS, bránu a svojich správcovských hostiteľov; pri Hyper-V a Proxmox musí uvádzať
  VM alebo hosťa, v ktorom DENIS beží.
* **Ochrany, ktoré nepotrebujú nastavenie.** Pri každom konektore, ktorý berie adresu alebo MAC, je blokovanie odmietnuté skôr, než sa niečo
  odošle, pre loopback, nešpecifikovanú, broadcastovú či multicastovú adresu, pre samotný DENIS a pre bránu, a keď sa
  nedá prečítať zoznam adries, proti ktorému DENIS kontroluje. Pre adresu alebo MAC uvedenú v **otvorenom upozornení na konflikt
  adries (`arp_conflict`) za posledných 24 hodín** a od 4.7.0 aj pre adresu, ktorú na lokalite konektora **teraz držia dve zariadenia podľa
  inventára zariadení**, nech upozornenia hovoria čokoľvek (potvrdené upozornenie sa nepočíta, inventár
  áno). „Teraz drží“ sa riadi pravidlom [adries, ktoré má zariadenie teraz](enforcement.md): vyhráva najnovší
  nárok, takže zariadenie videné s adresou pred dňami, než ju prevzalo iné zariadenie, nie je druhým držiteľom; dve zariadenia
  sa počítajú len vtedy, keď boli obe s ňou videné do dvoch minút od seba (pätnástich minút pri IPv6). Skúšobný beh
  ukáže upozornenie a políčko **Rozumiem, že túto adresu si nárokujú dve zariadenia a blokovanie môže zasiahnuť nesprávne**, ktoré administrátor musí zaškrtnúť; ak
  DENIS nevie prečítať upozornenia alebo zariadenia, blokovanie je odmietnuté bez políčka. Zaškrtnutie sa zaznamená do auditu. Ciele typu VM a
  inštancia nie sú adresy, takže platí len ich chránený zoznam.

**Experimentálne akcie.** Konzola označí akciu *Experimentálna* tam, kde taká je; čo bolo overené, kde a kedy, je v
[Overení](nac/validation.md). **Laboratórne prepínače:** kým sú *Povoliť experimentálne konektory (laboratórne použitie)* a
*Povoliť experimentálne akcie (laboratórne použitie)* (Nastavenia → Politika reakcie, len administrátori, auditované) vypnuté, čo je predvolené
pri novej inštalácii, DENIS experimentálnu akciu odmietne, v náhľade aj znova pri použití; testovanie, čítanie a uvoľňovanie fungujú. **Akcia,
ktorá nie je experimentálna, sa na tieto prepínače nepýta:** každé nové blokovanie zastaví prepínač *Správcom povoliť blokovanie zariadení z DENIS*. Inštalácia,
ktorá už mala konektor pri aktualizácii, dostane prepínač jednorazovo zapnutý, s oznámením v konzole a
auditným záznamom (`nac.lab.auto_enabled`), takže nič ticho neprestane fungovať; administrátor ho môže vypnúť. Prvé blokovanie cez každý konektor berte ako skúšku na zariadení, ktoré môžete stratiť, a uvoľnite ho, aby ste overili
cestu späť.

Bezpečnostný model, päť akcií, karanténu, trvania, oprávnenia a tabuľku toho, čo ktorý konektor vie,
pozri v [Vynucovaní](enforcement.md).

## Ako zóny a politiky napájajú blokovanie

Zóny a politiky samy nič neblokujú. Napájajú blokovanie dvoma spôsobmi:

* **Dôvod zobrazený človeku.** Segmentačná časť panela zariadenia (`GET /api/assets/{id}/segmentation`)
  ukazuje zaradenie zariadenia do zóny, jeho otvorené porušenia (každé s politikou a jej revíziou) a ktoré politiky
  na ňom závisia ako na schválenej protistrane, takže vidíte, *prečo* by bolo blokovanie podložené politikou a či by blokovanie
  zariadenia zároveň neporušilo schválený tok, ktorý na ňom závisí („Kamery → záznamník“, 15 zariadení).
* **Automatické vynucovanie podľa pravidiel** (úroveň (b), experimentálne, predvolene vypnuté). Politika sa zúčastní, len keď je
  zapnutá, v režime `alert`, ponúka blokovanie zariadení, ktoré ju porušujú, a administrátor ju na automatizáciu
  označil heslom; každá úprava politiky značku zruší. Samotné uloženie politiky ju nikdy neurobí
  vynutiteľnou. Zariadenie si blokovanie nikdy nezaslúži len zmenou vlastnej adresy: DENIS nikdy nekoná na samotnom
  DENIS, bráne, priemyselných (OT) zariadeniach ani sieťovej infraštruktúre a každá automatická akcia je časovo
  obmedzená a auditovaná. Pozri [Vynucovanie, automatizácia](enforcement.md#automatizácia).

<!-- source-sha256: f5497ccf9650d49c9b70fe2d9f50d59279d4cd9e8fa859fde3b53bbaeabb1573 -->
