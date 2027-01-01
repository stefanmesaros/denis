# Vynucovanie: Cisco Secure Firewall Management Center (FMC)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/ftd_fmc.md).*

Ovláda firewally Cisco Secure Firewall Threat Defense (FTD), ktoré sa spravujú centrálne (predtým Firepower Management Center).

Stav: **Zablokovanie zariadenia cez dynamický objekt je overené v pieskovisku Cisco DevNet na virtuálnom FMC 7.7.12, 29. októbra 2026. Všetko ostatné na tomto konektore je Experimentálne.** „Overené“ znamená presne to, čo sa spustilo: *Testovať pripojenie*; plán; použitie, ktoré skončilo `enforced` (mapovanie adresy sa pridalo do dynamického objektu, potvrdené spätným čítaním DENIS a nezávislým novým prihlásením do FMC); uvoľnenie, ktoré skončilo `restored` (mapovanie bolo znova preč, potvrdené rovnako); a testovací objekt sa potom zmazal. Bol to virtuálny FMC, nie fyzické zariadenie, a DENIS ho nenazýva skutočným vybavením. Stále Experimentálne, skontrolované len proti simulovanému FMC vo vlastných testoch DENIS: blokovanie cez sieťovú skupinu (s nasadením), karanténa (dynamický objekt a sieťová skupina) a blokovanie toku zakazujúcim pravidlom. Ukončenie relácií nie je cez REST API FMC možné.

Laboratórne použitie: zablokovanie zariadenia cez dynamický objekt nepotrebuje žiadny laboratórny prepínač. Každá ďalšia akcia tohto konektora potrebuje oba prepínače v *Nastavenia → Politika reakcie*: *Povoliť experimentálne konektory (laboratórne použitie)* a *Povoliť experimentálne akcie (laboratórne použitie)* a nesie označenie Experimentálny. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

Táto stránka je pre zariadenie FTD, ktoré spravuje FMC. Zariadenie FTD spravované priamo na zariadení (FDM) je iný konektor.

## Dva spôsoby, ako konať, a ktorý zvoliť

| | Dynamické objekty | Sieťové skupiny a nasadenia |
|---|---|---|
| Používa sa na | Zablokovať zariadenie, Karanténu | Zablokovať zariadenie, Karanténu, **Zablokovať tok** |
| Čo DENIS zapíše | Jednu adresu pridanú do (a neskôr odstránenú z) *mapovaní* dynamického objektu, ktorý ste vytvorili | Objekt hostiteľa pridaný do sieťovej skupiny, ktorú ste vytvorili (alebo pri toku zakazujúce prístupové pravidlo navrchu prístupovej politiky), potom **nasadenie** |
| Nasadenie | **Žiadne.** FMC pošle zmenu do zariadení (potrebuje FMC 7.0 alebo novší, **[verify]**) | **Áno.** Úloha, ktorá trvá sekundy až približne desať minút |
| Čakajúce zmeny iných ľudí | Nedotknuté | Nasadenie nesie každú čakajúcu zmenu na uvedených zariadeniach, takže DENIS **odmietne**, kým iný administrátor nejakú má |
| Rýchlosť | Sekundy | Minúty |

Použite dynamické objekty, keď môžete. Sieťové skupiny použite, keď vaša verzia FMC nemá API dynamických objektov alebo keď chcete zablokovať jeden tok. Na FMC, na ktorom pracujú aj iní ľudia, uprednostnite dynamické objekty: nasadenie zverejní čakajúce zmeny všetkých na uvedených zariadeniach a DENIS odmietne nasadiť, kým nejaké sú.

## Čo DENIS dokáže

| Akcia | Metóda | Čo DENIS zapíše | Čo nerobí |
|---|---|---|---|
| **Zablokovať zariadenie** | `dynamic_object` | Adresu zariadenia ako mapovanie dynamického objektu, ktorý ste uviedli na blokovanie. | Nikdy nevytvára ani neupravuje prístupové pravidlo, ktoré objekt používa. Odstraňuje len adresu, ktorú tam sám vložil, a odmietne adresu, ktorá v objekte už je. |
| **Zablokovať zariadenie** | `network_group` | Jeden objekt hostiteľa `denis-<tag>-<id>` pridaný do sieťovej skupiny, ktorú ste uviedli na blokovanie, potom nasadenie na zariadenia, ktoré ste uviedli. | Nikdy nevytvára ani neupravuje pravidlo, ktoré skupinu používa. Odmietne prázdnu skupinu a nikdy zo skupiny nevyberie posledného člena. |
| **Karanténa** | `quarantine_dynamic_object`, `quarantine_network_group` | To isté, do druhého dynamického objektu alebo sieťovej skupiny, ktoré ste vytvorili pre karanténu. | Nikdy nevytvára povoľujúce pravidlo a nikdy neupravuje vaše pravidlá. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné prístupové pravidlá pre ten objekt alebo skupinu (DHCP, DNS, nápravný server). DENIS ich nekontroluje. |
| **Zablokovať tok** | `deny_rule` | Jedno **blokovacie** prístupové pravidlo `denis-<tag>-<id>` pre presne jedného zdrojového a jedného cieľového hostiteľa a voliteľne jeden protokol a port alebo rozsah portov, umiestnené navrchu prístupovej politiky, ktorú ste uviedli, a tam skontrolované, plus objekt hostiteľa pre každú adresu, potom nasadenie. Pri oboch smeroch druhé pravidlo `denis-<tag>-<id>-r`. | Len s prepínačom inštancie *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle*. Len zakazujúce: žiadna cesta v kóde nevytvára pravidlo allow, trust ani monitor. Nikdy sieť, meno ani iná adresa než tí dvaja hostitelia. ICMP sa nevytvára. |
| Vypnúť port | Nedostupné | | Firewall nemá prístupový port, ktorý by DENIS mohol vypnúť. |
| Ukončiť relácie | Nedostupné | | FMC nemá volanie REST, ktoré ukončí spojenia jednej adresy. |

Každý objekt, ktorý DENIS vytvorí, nesie `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` v popise (objekt hostiteľa) alebo v komentári (prístupové pravidlo). Text, ktorý ste napísali ako dôvod, sa do FMC nikdy neposiela. DENIS maže len objekty, ktoré nesú jeho vlastný tag vlastníka. Objektu s menom v štýle DENIS, ktorý tag nenesie, sa nikdy nedotkne a akcia je odmietnutá.

Mapovanie dynamického objektu je len adresa: nemá meno ani popis, takže nenesie značku. DENIS v údajoch na vrátenie akcie zaznamená, že adresa v objekte predtým nebola, a vyberá ju len kvôli tomuto záznamu. Mapovania sa preto neuvádzajú ako osirelé.

## Nasadenie

Zmena v konfigurácii FMC na zariadení nič nerobí, kým ju úloha nasadenia neprenesie, a **nasadenie nesie každú čakajúcu zmenu na zariadeniach, ktoré uvádza, nech ju urobil ktokoľvek, a ovplyvňuje každé zariadenie v ňom.** To je najdôležitejší fakt o sieťových skupinách a pravidlách na FMC a DENIS zaobchádza s nasadením ako so súčasťou akcie, nie ako s poznámkou pod čiarou:

* **DENIS odmietne nasadiť, kým má niekto iný čakajúce zmeny.** Pred prvým zápisom prečíta čakajúce zmeny zariadení, ktoré ste uviedli (`deployabledevices` a `pendingchanges`, kto každú urobil), a odmietne, keď nejaká patrí inému účtu. Keď nedokáže prečítať, kto ich urobil, tiež odmietne. Číta ich znova tesne pred nasadením. Vaša vlastná skoršia nedokončená práca DENIS, urobená tým istým účtom FMC, sa nepočíta.
* **Na nasadenie sa čaká.** DENIS spustí úlohu a dopytuje sa na jej stav najviac desať minút, aj pri uvoľnení. Dialóg Reagovať, plán aj uvoľnenie to hovoria (4.11.0). Akcia zostáva počas čakania *pending* a kroky zaznamenávajú, ako dlho to trvalo.
* **Nasadenie sa nikdy nepredpokladá.** Akcia je *v platnosti* len vtedy, keď úloha nahlásila úspech, uvedené zariadenia neukazujú nič čakajúce a konfigurácia sa prečíta tak, ako ju DENIS zapísal. Úloha, ktorá po skončení čakania stále beží alebo ktorej odpoveď sa stratila, necháva akciu *nepotvrdenú*: zostáva aktívna, vyprší ako každá iná a neskoršia kontrola alebo uvoľnenie ju vyrieši.
* **Neúspešné nasadenie nezverejní nič.** DENIS zmaže svoje vlastné čakajúce objekty (netreba na to nasadenie, lebo nič nebolo nasadené). Akcia skončí ako *zlyhalo*. Ak je odmietnuté aj toto odstránenie, skončí ako *čiastočne použitá* a zostáva uvoľniteľná.
* **Uvoľnenie** znova nasadí stiahnutie, keď sa niečo z akcie mohlo dostať na zariadenia (počíta sa nasadenie, ktoré skončilo bez použiteľnej odpovede). Uvoľnenie, ktoré potrebuje nasadenie, kým iný administrátor má čakajúce zmeny, **nič nezmení a zostáva aktívne**, hlasné, a skúša sa neskôr znova.
* **Ktoré zariadenia.** Nasadenie ide na zariadenia uvedené v nastaveniach konektora, podľa názvu alebo ID, a len na ne. Prístupová politika, ktorá je priradená aj ďalším zariadeniam, nechá na tých zariadeniach čakajúcu zmenu, ktorú nikto nenasadí; priraďte ju len uvedeným zariadeniam.
* **Prerušenie.** Podľa toho, čo ďalšie čaká, nasadenie môže krátko prerušiť kontrolu prevádzky na zariadení (FMC pri niektorých zmenách reštartuje proces kontroly, **[verify]**). Plán to hovorí pri každej akcii, ktorá nasadzuje.

Zmeny dynamických objektov nič z toho nepotrebujú a čakajúce zmeny iných ľudí ich nezadržia.

## Nastavenie

1. **Vyhradený účet FMC** pre DENIS s prístupom k REST API. Jeho rola musí čítať a zapisovať objekty (sieťové objekty, sieťové skupiny a pri dynamických objektoch dynamické objekty), čítať a zapisovať prístupovú politiku (len pre blokovanie tokov), čítať zariadenia a nasadzovať konfiguráciu (len pre sieťové skupiny a blokovanie tokov). Vlastná rola s presne týmito právami je lepšia než Administrator (**[verify]** presné názvy oprávnení vašej verzie FMC). Prihlásenie účtu obmedzte na stroj DENIS, ak to váš FMC dovoľuje. Použite iný účet než tie, ktoré ľudia používajú vo webovom rozhraní: čakajúce zmeny sa rozlišujú podľa názvu účtu a tie vlastné DENIS mu nevadia. Nové prihlásenie tým istým účtom môže tiež ukončiť token skoršej relácie (videné na FMC 7.7.12: „Access token invalid“, kým bola osoba prihlásená účtom DENIS).
2. **Blokovací objekt (režim dynamického objektu).** V FMC vytvorte dynamický objekt typu IP (*Objects → Object Management → Dynamic Objects*) a **vlastné prístupové pravidlo**, ktoré blokuje prevádzku z neho alebo doň, vysoko v politike. Jeho meno zadajte do *Názov dynamického objektu blokovania*.
3. **Blokovacia skupina (režim sieťovej skupiny, voliteľný).** Vytvorte sieťovú skupinu **aspoň s jedným členom** (zástupný hostiteľ ako 192.0.2.255, dokumentačná adresa, ktorá sa nikdy nesmeruje) a vlastné pravidlo, ktoré ju blokuje. FMC neudrží prázdnu skupinu a DENIS odmietne použiť prázdnu. Jej meno zadajte do *Názov sieťovej skupiny pre blokovanie*.
4. **Karanténny objekt alebo skupina (voliteľné).** To isté pre karanténu a **vaše vlastné prístupové pravidlá**, ktoré povoľujú, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok blokujú. Ak necháte prázdne, karanténa je vypnutá.
5. **Zariadenia na nasadenie** (režimy sieťovej skupiny a toku): zariadenia FTD podľa názvu alebo ID, ako ich ukazuje FMC.
6. **Prístupová politika** (len pre blokovanie tokov): meno prístupovej politiky, do ktorej DENIS zapisuje svoje zakazujúce pravidlá.
7. *Sieť → Sieťové prvky* → **Cisco Secure Firewall Management Center (FMC)** → **Pridať…**: základná URL, meno používateľa, heslo, voliteľne doména, objekty a skupiny vyššie, zariadenia, politika, *Tieto IP adresy nikdy neblokovať* (samotný DENIS, brána, FMC, adresy na správu FTD). Pri samopodpísanom certifikáte FMC vložte certifikát do *Pripnutý certifikát FMC* namiesto vypnutia overovania.
8. **Blokovanie tokov:** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS na tomto firewalle zapisuje prístupové pravidlá. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne pravidlo nevytvorí; pravidlo vytvorené skôr sa pri uvoľnení jeho akcie napriek tomu odstráni. Jeho zapnutie vyžaduje znova vaše heslo a zapisuje sa do auditného záznamu. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## Ako vyzerá blokovanie toku

Pravidlo je `denis-<tag>-<id>`, akcia **BLOCK** (nie block-with-reset), zdroj jeden objekt hostiteľa `denis-<tag>-<id>-src`, cieľ `denis-<tag>-<id>-dst` a pri protokole literál cieľového portu (TCP je protokol 6, UDP 17, jeden port alebo rozsah, alebo celý protokol, keď port nie je zadaný), zaznamenávané na začiatku spojenia. Vytvára sa v povinnej sekcii s *insert before rule 1*, takže stojí prvé. DENIS potom prečíta pravidlá späť: pred ním smú stáť len vlastné pravidlá DENIS (ten istý tag vlastníka). Ak nepristálo navrchu, DENIS ho odstráni a akcia skončí ako *zlyhalo*. Po nasadení skontroluje to isté znova. Prázdna politika nemá žiadnu polohu. Pravidelná kontrola aktívnych akcií číta pravidlá v prístupovej politike, do ktorej ich akcia zapísala (jej id je zaznamenané), nie v tej, ktorú uvádzajú nastavenia dnes; FMC, ktorý sa nedá dosiahnuť, odmietne prihlásenie alebo odpovie chybou, znamená *nedá sa určiť*, nikdy *odstránené* (4.6.1).

Pravidlá, ktoré politika dedí z nadradenej prístupovej politiky, a prefilter pravidlá sa vyhodnocujú pred pravidlami tejto politiky a môžu tok stále povoliť. DENIS ich nevidí; plán to hovorí. Prístupové pravidlá FTD porovnávajú skutočné (nepreložené) adresy, takže cieľ za statickým NAT sa porovnáva podľa svojej skutočnej adresy, nie podľa verejnej: v blokovaní uveďte skutočnú adresu (Cisco to dokumentuje pre ASA a ukazuje vo svojich príkladoch pre FTD; na zariadení sme to neoverili). Už otvorené spojenia môžu pokračovať, kým ich zariadenie znova nevyhodnotí.

## Tokeny, domény a limity API

* **Prihlásenie.** DENIS sa na začiatku každej akcie prihlasuje menom a heslom účtu (Basic overenie, jedna požiadavka o token) a potom žiadny token neuchováva. Použite účet len pre DENIS: iné prihlásenie tým istým účtom môže ukončiť token DENIS uprostred akcie. Token platí 30 minút; keď niektorý vyprší uprostred akcie, DENIS ho obnoví (najviac tri obnovenia) a potom sa prihlási znova. Heslo ide len do hlavičky `Authorization` požiadavky o token, číta sa zo šifrovaného úložiska tajomstiev a nikdy sa nezaznamenáva ani nezapisuje do účtovnej knihy.
* **Domény.** Bez názvu domény sa použije predvolená doména účtu. Doména zadaná názvom alebo UUID sa vyhľadá v zozname, ktorý FMC vráti pri prihlásení, a DENIS odmietne bežať, keď k nej účet nemá prístup. Kým má konektor aktívne akcie, zmena domény je odmietnutá ako zmena adresy (*active enforcement actions*): ich uvoľnenie by sa pozeralo do druhej domény. To isté platí pre doménu servera Check Point Multi-Domain.
* **Limit rýchlosti.** API FMC prijíma približne 120 požiadaviek za minútu z jednej adresy (**[verify]**). DENIS sa drží pod ním. Keď FMC odpovie 429, počká udaný `Retry-After` (najviac 30 sekúnd, najviac trikrát) a požiadavku, ktorá nebola spracovaná, zopakuje. Keď čakanie vyčerpá, akcia je odmietnutá bez zmeny, nikdy sa neoznačí ako „neznáma“.
* **Zoznamy** sa čítajú po stránkach, najviac 40 stránok po 200.
* **Stratené odpovede.** Zápis, ktorý FMC prijal, ale jeho odpoveď sa stratila, je *neznámy*: DENIS prečíta výsledok späť a mená objektov sú deterministické, takže opakovanie nájde, čo tam už je, namiesto vytvorenia druhého.
* **Po jednom.** Pri sieťovej skupine (nahrádza sa celá) a pri pravidlách drží DENIS počas práce zámok na konektor, prečíta skupinu znova tesne pred zápisom a potom skontroluje, že nechýba nič, čo v skupine bolo. Ak niekto iný v tej chvíli skupinu zmenil a položka sa stratila, DENIS ju vráti a zastaví sa.

## Osirelé objekty

DENIS vypisuje objekty hostiteľov a prístupové pravidlá, ktoré nesú jeho tag vlastníka, ale nepatria žiadnej aktívnej akcii, a niektorý odstráni len na vašu požiadavku a len keď nesie tag. Odstraňovaný objekt hostiteľa sa najprv vyberie z vašich blokovacích a karanténnych skupín (skupina nikdy nezostane prázdna). Odstránenie osirelého nasadzuje, keď sú zariadenia uvedené, s rovnakým odmietnutím, kým iný administrátor má čakajúce zmeny. Objekty s iným tagom vlastníka patria inej inštalácii DENIS a ignorujú sa.

## Čo je overené

**Proti živému FMC, 29. októbra 2026.** Secure Firewall Management Center 7.7.12 v pieskovisku Cisco DevNet (zdieľaný FMC s jedným spravovaným virtuálnym FTD 7.2.9), s vydaným DENIS 4.3.0. Bol to test REST API: nič sa tam nenasadilo a nie je to test na hardvéri.

* `POST /api/fmc_platform/v1/auth/generatetoken` s Basic overením odpovie 204 s prístupovým tokenom, refresh tokenom a `DOMAIN_UUID` v hlavičkách, ktorých mená prichádzajú v inej veľkosti písmen, než je zdokumentované (DENIS číta mená hlavičiek bez rozlišovania veľkosti písmen).
* Výpisy verzie servera, zariadení, sieťových skupín, hostiteľov, sietí, dynamických objektov a prístupových politík; vytvorenie a zmazanie dynamického objektu.
* Volania mapovania. DENIS 4.3.0 posielal `POST .../object/dynamicobjects/{id}/mappings?action=add` (a `?action=remove`), ktoré FMC 7.7.12 odmieta s HTTP 400 („Invalid query parameter for the POST operation“): FMC nemá parameter `action` a každý `DELETE` na mapovaniach je tiež odmietnutý. Tvary, ktoré fungujú a ktoré DENIS teraz používa:
  * pridanie: `POST .../object/dynamicobjects/{id}/mappings` s `{"mappings": ["192.0.2.77"]}` (201);
  * odstránenie: `POST .../object/dynamicobjectmappings` s `{"remove": [{"mappings": ["192.0.2.77"], "dynamicObject": {"id": "...", "name": "...", "type": "DynamicObject"}}]}` (201); ten istý koncový bod prijíma `{"add": [...]}`;
  * spätné čítanie: `GET .../object/dynamicobjects/{id}/mappings` (DENIS číta `items[]` ako obyčajné adresy alebo objekty s `mapping` a `mappings[]`).
* Plán blokovania cez dynamický objekt.

**Proti simulovanému FMC** v `src/nac_ftd_fmc/tests.rs` a `src/nac_ftd_fmc/tests/orch_tests.rs` (simulátor odmieta parameter `action` ako skutočný): prihlásenie, vyhľadanie domény, obnova a opätovné získanie tokenu, stránkovanie, dodržiavanie tempa, spracovanie 429 a pripnutý certifikát; *Testovať pripojenie* v konzole (len čítanie); mapovania dynamického objektu (pridanie, odstránenie cez hromadný koncový bod, spätné čítanie prítomnosti a neprítomnosti, adresa, ktorá tam už je, chýbajúci objekt alebo objekt nesprávneho typu, stratené odpovede); blokovanie a karanténa sieťovou skupinou s nasadením (objekt hostiteľa, zápis skupiny, nasadenie, uvoľnenie s druhým nasadením); čakajúce zmeny iného administrátora (pri pláne, medzi plánom a použitím, nečitateľné a pri uvoľnení); nasadenie, ktoré je pomalé, zlyhá, je odmietnuté alebo nikdy neskončí; prázdna skupina a posledný člen; skupina, ktorá počas zápisu stratí člena; cudzie objekty s menami v štýle DENIS; pravidlá toku (poloha, oba smery, port, prázdna politika, pravidlo, ktoré nepristane navrchu, odmietnuté vytvorenie, stratená odpoveď); osirelé podľa značky.

**Neoverené:** či spravované zariadenia potom mapovanie dynamického objektu vynucujú; karanténa; režim sieťovej skupiny a pravidlá toku (potrebujú nasadenie, ktoré sa na zdieľanom FMC pieskoviska neurobilo); osirelé objekty; vysoká dostupnosť.

Správanie, ktoré je stále neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* Zariadenia dostanú zmenu mapovania dynamického objektu **bez nasadenia** (FMC 7.0 alebo novší).
* `PUT` sieťovej skupiny nahradí zoznam `objects` a prijme telo, ako bolo prečítané, bez `links` a `metadata`. FMC neudrží prázdnu skupinu.
* `POST .../policy/accesspolicies/{id}/accessrules?section=mandatory&insertBefore=1` dá pravidlo ako prvé; výpis pravidiel ich vracia v poradí vyhodnocovania; `newComments` sa vracajú ako `commentHistoryList`. Meno pravidla môže mať 50 znakov (mená DENIS majú najviac 40).
* `GET .../deployment/deployabledevices` vypisuje zariadenia, ktoré majú čakajúce zmeny; `GET .../deployabledevices/{id}/pendingchanges` uvádza, kto ich urobil (`lastUser`); `POST .../deployment/deploymentrequests` odpovie úlohou, ktorej stav hlási `GET .../job/taskstatuses/{id}` (success, in progress, failed).
* Vytvorenie alebo zmazanie objektu hostiteľa, ktorý žiadna politika nepoužíva, nespôsobí, že zariadenie ukáže čakajúce zmeny.
* Počet požiadaviek, ktoré API povoľuje (120 za minútu), životnosť tokenu (30 minút) a tri obnovenia.
* Či nasadenie reštartuje proces kontroly a čo sa medzitým deje s prevádzkou, závisí od zmien, ktoré nesie, a od nastavení vášho FTD.

## Obmedzenia

* Len sieťové objekty a skupiny, prístupové pravidlá a dynamické objekty. NAT, prefilter, intrusion ani file politika sa nečítajú ani nezapisujú.
* Umiestnenie pravidla je vrch povinnej sekcie jednej prístupovej politiky. Iné ukotvenie sa neponúka.
* Hostitelia IPv4 a IPv6, nikdy sieť, rozsah ani meno.
* Prevádzka medzi dvoma zariadeniami v tej istej podsieti neprechádza firewallom a žiadne pravidlo na ňom ju nezastaví.
* Mapovanie dynamického objektu nemá značku, takže DENIS nedokáže vypísať ani upratať mapovania, o ktorých stratil prehľad.
* Žiadna logika dedenia podradených domén Multi-Domain: objekty sa čítajú a zapisujú v jednej doméne, ktorú uvediete.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Názov domény Multi-Domain (voliteľné)**: Doména FMC, v ktorej DENIS pracuje, podľa názvu alebo UUID. Nechajte prázdne a použije sa predvolená doména tohto účtu. Účet musí smieť čítať a zapisovať objekty v tejto doméne.
- **Názov dynamického objektu blokovania**: Dynamický objekt, ktorý ste vytvorili na blokovanie. DENIS do jeho mapovaní pridá blokovanú adresu a znova ju vyberie. FMC pošle zmenu do zariadení bez nasadenia (potrebuje FMC 7.0 alebo novší). Prístupové pravidlo, ktoré blokuje prevádzku z tohto objektu alebo doň, napíšete vy; DENIS ho nikdy nevytvára ani neupravuje. Nechajte prázdne a tento spôsob blokovania je vypnutý.
- **Názov dynamického objektu karantény (voliteľné)**: Dynamický objekt, ktorý ste vytvorili pre karanténu. DENIS do neho presunie zariadenie a späť, a nič iné: o tom, kam dosiahne, rozhodujú vaše vlastné prístupové pravidlá. DENIS nikdy nevytvára povoľujúce pravidlo. Nechajte prázdne a tento spôsob karantény je vypnutý.
- **Názov sieťovej skupiny blokovania (voliteľné)**: Sieťová skupina, ktorú ste vytvorili na blokovanie, používaná s nasadením namiesto dynamického objektu. DENIS do nej pridá jeden objekt hostiteľa a potom nasadí na nižšie uvedené zariadenia. Skupina už musí mať aspoň jedného člena. Nasadenie nesie každú čakajúcu zmenu na tých zariadeniach, takže DENIS odmietne zapisovať, kým tam iný administrátor má čakajúce zmeny.
- **Názov sieťovej skupiny karantény (voliteľné)**: Sieťová skupina, ktorú ste vytvorili pre karanténu, používaná s nasadením. DENIS do nej pridá jeden objekt hostiteľa a znova ho vyberie a zakaždým nasadí. O tom, kam skupina dosiahne, rozhodujú vaše vlastné prístupové pravidlá. Skupina už musí mať aspoň jedného člena.
- **Zariadenia na nasadenie (názvy alebo ID)**: Zariadenia FTD, ktoré dostanú nasadenie po zmene v režime sieťovej skupiny alebo prístupového pravidla. Nasadenie zmení každú čakajúcu položku na týchto zariadeniach, nielen od DENIS, a môže trvať približne desať minút. Pri dynamických objektoch sa nepoužíva.
- **Politika prístupu pre blokovacie pravidlá (voliteľné)**: Prístupová politika, do ktorej DENIS zapisuje svoje zakazujúce pravidlá tokov, navrch. Potrebná len pre blokovanie tokov. Musí byť priradená zariadeniam uvedeným vyššie, inak si tie zariadenia nechajú čakajúcu zmenu, ktorú nikto nenasadí.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže pre každé blokovanie toku vytvoriť jedno zakazujúce prístupové pravidlo (pri oboch smeroch dve) navrchu vyššie uvedenej prístupovej politiky, označené denis-... a DENIS managed, nasadiť ho a po skončení akcie ho znova zmazať. Povoľujúce pravidlo nikdy nevytvára a nikdy nepoužíva inú adresu než dvoch hostiteľov toku. Nasadenie ovplyvňuje každé zariadenie v ňom a môže trvať približne desať minút. Nesprávne zakazujúce pravidlo môže odrezať prevádzku: zapnite to len vtedy, ak to prijímate.

## 4.5.0: kontroly, nasadenia a token

* **Nastavené, ale ešte nenasadené.** Pri sieťovej skupine a blokovaní toku hodinová kontrola necháva akciu, ktorá
  je na FMC podľa plánu, ale nenasadená, aktívnu a nepotvrdenú namiesto zavretia; čakajúce zmeny o
  skupine alebo prístupovej politike sa počítajú ako patriace tejto akcii len vtedy, keď sa žiadne jej nasadenie nedokončilo. Pravidlo toku, ktoré už nie je
  prvé alebo už nie podľa plánu, necháva akciu aktívnu s upozornením.
* **Zastavenie počas čakania na nasadenie**: „deploy started“ sa zaznamená pred čakaním, takže uvoľnenie nasadí svoje
  odstránenie.
* **Neúspešné nasadenie na viac zariadení** mohlo na niektorých z nich prejsť: akcia zostáva otvorená
  (nepotvrdená) a jej uvoľnenie nasadí odstránenie („The FMC reported that the deployment failed, on at least one
  of the devices ...“). Pri jednom zariadení je neúspešné nasadenie stále „nič nebolo nasadené“.
* **Jeden token na FMC a používateľa.** Klienti DENIS zdieľajú v procese jeden token (najlepší odhad zo
  zdokumentovaného správania, že nové prihlásenie toho istého používateľa môže ukončiť skorší token), takže spätné čítanie už neukončí
  token akcie, ktorá čaká na svoje nasadenie. Okno dodržiavania tempa je stále na klienta.

## 4.6.2: premenované objekty a nečitateľné odpovede

Zdokumentované z kódu; na FMC nevyskúšané.

* Dynamický objekt a sieťová skupina akcie sa hľadajú podľa mena a potom podľa id, ktoré akcia zaznamenala, takže
  premenovanie v FMC uvoľnenie sleduje. Objekt, ktorý sa nenájde ani tak, kým hostiteľ DENIS stále je, znamená „nevie určiť“:
  nič sa neodstráni a akcia zostáva otvorená.
* Hostiteľ DENIS v skupine s inou adresou alebo upraveným popisom je odchýlka, nie „preč“; hostiteľ ponechaný na mieste,
  pretože bol jeho popis upravený, uvoľnenie nezadržiava.
* Odpoveď 200, ktorej telo sa nedá prečítať, zoznam mapovaní chýbajúci v odpovedi, ktorá nehovorí, že je prázdny
  (`paging.count` 0), a mapovanie, ktorého adresu DENIS nedokáže prečítať, sú chyby, nikdy „žiadne mapovanie“.

* Zakazujúce pravidlo blokovania toku premenované v FMC (stále nesie značku DENIS a pomenúva vlastných hostiteľov akcie) je
  odchýlka, nikdy „preč“; uvoľnenie ho odstráni. Hostiteľa toku, ktorého popis bol upravený, uvoľnenie nechá a
  už nezadržiava jeho spätné čítanie.
* „Nikdy nenasadené“ sa už nerozhoduje len z vlastných krokov DENIS. Keď nezaznamenávajú žiadne nasadenie, ale blokovanie zmenilo
  skupinu alebo prístupovú politiku, uvoľnenie (alebo vrátenie neúspešného blokovania) najprv prečíta čakajúce zmeny: ak zmena
  blokovania už nečaká na každom zariadení, zverejnilo ju nasadenie, ktoré DENIS neurobil. DENIS to zaznamená
  (*published by another deployment*), po obvyklej kontrole zmien iných ľudí nasadí odstránenie a
  uvoľnenie je potvrdené len vtedy, keď už nič z neho nečaká. Od 4.6.2 kontrola zmien iných ľudí takéto
  uvoľnenie zastaví skôr, než sa čokoľvek zmení, len keď zmena blokovania pozitívne nikde nečaká (prečítaný
  zoznam čakajúcich zmien každého zariadenia). Keď to DENIS nevie určiť (zoznam, ktorý nedokáže prečítať, zariadenie, ktoré o blokovaní nič neukazuje), aj tak vyberie
  vlastnú zmenu z čakajúcej konfigurácie, aby ďalšie nasadenie kohokoľvek neuviedlo blokovanie do
  platnosti; jeho nasadenie potom čaká ako pri zmenách iných ľudí a uvoľnenie zostáva otvorené, kým sa nenasadí. Najlepší odhad: čo FMC vypisuje ako čakajúce po pridaní a odstránení, ktoré nikdy neboli nasadené, sa neskúšalo.
* Blokovanie toku, ktorého prístupová politika (zaznamenaná s akciou) bola na FMC zmazaná: jeho pravidlá zmizli s ňou.
  Kontrola číta blokovanie ako preč (zavreté po druhom čítaní, ako vždy) a uvoľnenie odstráni hostiteľov a je
  potvrdené. Akékoľvek iné zlyhanie čítania politiky zostáva „nevie určiť“ a odmietnutím. Od 4.6.2 akcia zaznamenáva aj
  doménu FMC, v ktorej vznikla: politika, ktorá sa nenájde, kým sa DENIS prihlasuje do inej domény (zmenilo sa nastavenie
  *Doména* konektora alebo predvolená doména účtu), znamená „nevie určiť“, pretože pravidlá môžu v prvej
  doméne stále zakazovať. Blokovanie vytvorené pred 4.6.2 nezaznamenáva žiadnu doménu a číta sa ako „preč“ len vtedy, keď sa DENIS prihlasuje do
  predvolenej domény účtu; v inej doméne je to „nevie určiť“ s vlastnou vetou (nič sa nemuselo zmeniť:
  DENIS nevie určiť, v ktorej doméne blokovanie vzniklo) a človek to skontroluje na FMC a akciu označí ako vyriešenú.

## 4.10.1: čo čaká na nasadenie, premenované zariadenia a politiky

Zdokumentované podľa kódu; neskúšané na skutočnom FMC, pokiaľ sa vyššie neuvádza inak.

* **Odstránenie, ktoré nie je nasadené, nie je uvoľnenie.** Keď sa DENIS zastavil počas nasadenia a nasadenie
  odstránenia potom zlyhá alebo sa nedokončí, akcia zostáva otvorená, nech sa uvoľnenie skúša akokoľvek často. Kým
  zmena skupiny alebo prístupovej politiky ešte čaká na nasadenie, pravidelná kontrola odpovedá „nevie určiť“, nikdy
  „preč“.
* **Hneď po zmene nie je čo nasadiť.** Keď FMC neuvádza žiadnu zmenu na nasadenie, hoci DENIS práve zmenil skupinu
  alebo politiku, DENIS zoznam niekoľkokrát prečíta znova. Ak zostane prázdny, výsledok je otvorený (nepotvrdený), nie
  hotový: buď zoznam mešká, alebo žiadne zo zariadení v nastaveniach tú skupinu či politiku nepoužíva.
* **Zariadenia** sa pamätajú podľa id, takže zariadenie premenované na FMC uvoľnenie nezastaví. Keď FMC už neuvádza
  niektoré zo zariadení akcie, uvoľnenie blokovanie odstráni a nasadí na ostatné, ale akcia zostane otvorená a
  chýbajúce zariadenie pomenuje: DENIS nevie určiť, či to ešte blokuje. Skontrolujte ho, potom akciu zavrite cez
  *Vyriešené ručne* a zaškrtnite, že ste ho odstránili; auditný záznam uvedie, že DENIS zariadenie nedokázal
  skontrolovať. Akcie vytvorené pred 4.10.1 majú iba mená.
* **Premenovaná skupina alebo prístupová politika** sa nájde podľa id a vlastná čakajúca zmena DENIS sa rozpozná pod
  novým menom.
* **Hostiteľ DENIS premenovaný na FMC** zostáva v skupine a stále blokuje. DENIS ho tam nájde podľa značky v jeho popise,
  ukáže odchýlku, ktorá ho menuje, a uvoľnenie ho zo skupiny vyberie, zmaže a nasadí. Najlepší odhad (nevyskúšané na
  FMC): skupina uvádza hostiteľa pod jeho novým menom.
* **Osirelé objekty:** keď nasadenie odstráneného objektu zlyhá, objekt zostane v zozname ako „odstránenie nenasadené“
  a jeho opätovné odstránenie nasadenie zopakuje. Bez zoznamu zariadení sa pravidlo ani hostiteľ, ktorý je v skupine,
  neodstráni. Od 4.11.0 sa odstránenie odmietne, kým zmena, ktorú urobil DENIS (tohto objektu alebo inej akcie: FMC ukazuje
  obe pod tou istou skupinou alebo politikou), čaká na nasadenie na zariadení, ktoré nie je v zozname konektora. Nasaďte na
  toto zariadenie alebo ho pridajte a potom to skúste znova.

<!-- source-sha256: c88260b9582815b22544408461691c6c1edcc3bc3486190ce6aa342de27ba93e -->
