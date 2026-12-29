# Vynucovanie: VMware NSX-T Data Center (NSX-T)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/nsx.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa zverejnenej referencie Policy API NSX-T od VMware a skontrolované proti simulovanému NSX Manageru vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému NSX Manageru. Nič z toho nie je uvedené ako validované na hardvéri.

Laboratórne použitie: blokovanie hostiteľa (skupina) je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Akcie nové vo verzii 4.1 (karanténa, blokovanie toku) navyše potrebujú *Povoliť experimentálne akcie (laboratórne použitie)*. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre adresy na chránenom zozname tohto konektora, pre adresu v otvorenom upozornení `arp_conflict` (ak administrátor nezaškrtne políčko, že to prijíma) a pre adresu samotného NSX Managera, a to skôr, než sa čokoľvek odošle. Uvoľnenie sa z týchto dôvodov nikdy neodmietne.

Cieli na **NSX-T 3.x a 4.x** cez Policy API jedného NSX Managera bez federácie („Local Manager“), nie Global Managera, ktorý zastrešuje viac lokalít.

## Čo DENIS dokáže na NSX-T

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (skupina) | Jednu IPv4 adresu pridanú do statického `IPAddressExpression` skupiny, ktorú ste vytvorili na blokovanie. Zápis nesie `_revision` skupiny a potom počká, kým NSX nahlási zmenu ako realizovanú. | Nikdy nevytvára ani neupravuje pravidlo, ktoré skupinu používa, politiku ani doménu. Otvorené spojenia neprerušuje: distribuovaný firewall si drží tabuľku stavov, takže blokovanie zastaví nové spojenia. |
| **Karanténa** (karanténna skupina) | To isté, do druhej skupiny, ktorú ste vytvorili na karanténu. **Len členstvo.** | Nikdy nevytvára povoľujúce pravidlo a nikdy neupravuje vaše pravidlá. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné pravidlá distribuovaného firewallu pre túto skupinu (DHCP, DNS, NTP, nápravný server). DENIS ich nekontroluje. |
| **Zablokovať tok** (zakazujúce pravidlo) | Jedno pravidlo distribuovaného firewallu na smer v bezpečnostnej politike, ktorú uvediete, `denis-<tag>-<id>` (a `-r`): akcia `DROP`, oboma smermi, zaznamenávané, pre presne jeden zdroj, cieľ, protokol a port, s najnižšími voľnými poradovými číslami tejto politiky. Potom DENIS prečíta pravidlá späť a skontroluje, že pravidlo je na mieste a pred každým pravidlom, ktoré nie je od DENIS. | Len s prepínačom *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* pre danú inštanciu. Len zakazujúce: žiadna cesta v kóde nevytvára povoľujúce pravidlo. Ako zdroj ani cieľ nikdy `ANY`, nikdy skupina ani sieť. Nové pravidlo neprerušuje už otvorené spojenia. |
| Ukončiť relácie | Nedostupné. | NSX Manager nemá volanie, ktoré ukončí otvorené spojenia adresy. To sa dá urobiť len na vlastnom príkazovom riadku hostiteľa ESXi, kam DENIS nedosiahne. |
| Vypnúť port | Nedostupné: NSX nemá port switcha, ktorý by DENIS mohol vypnúť. | |

Každé pravidlo, ktoré DENIS vytvorí, má id a zobrazované meno `denis-<tag>-<id>`, dva tagy NSX (`denis-owner` s tagom vlastníka tejto inštalácie a `denis-action` s id akcie) a popis `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`. Text, ktorý ste napísali ako dôvod, sa do NSX nikdy neposiela. DENIS maže len pravidlá, ktoré nesú jeho vlastný tag `denis-owner`. Pravidla s menom v štýle DENIS, ktoré tag nenesie, sa nikdy nedotkne a akcia je odmietnutá. Položka skupiny nemôže niesť tag, takže položka skupiny sa nikdy neuvádza ako osirelá: ak sa záznam o niektorej stratí, odstráňte adresu zo skupiny ručne.

## Nastavenie

1. **Blokovacia skupina.** V NSX Manageri vytvorte **skupinu** (*Inventory, Groups*) určenú pre DENIS so statickým výrazom IP adries (môže začať prázdna; keď DENIS vyberie poslednú adresu, odstráni celý výraz, lebo NSX v ňom žiada aspoň jednu adresu: najlepší odhad, neoverené na manageri) a **zakazujúce pravidlo** distribuovaného firewallu, ktoré skupinu používa, blízko vrchu bezpečnostnej politiky. Skupinu nechajte pre DENIS. Adresa, ktorú do nej pridáte ručne, v nej zostane: DENIS pridáva a odstraňuje iba vlastnú adresu a všetko ostatné v skupine zapíše späť tak, ako to prečítal. Skupina, ktorej zoznam adries je spojený s inou podmienkou cez **AND**, sa pre blokovanie odmietne, lebo adresa v nej by sama osebe nebola blokovaná.
2. **Karanténna skupina (voliteľná).** Vytvorte druhú skupinu toho istého druhu a vlastné pravidlá pre ňu (povoľte DHCP, DNS, NTP a nápravný server, zvyšok zakážte). Dajte DENIS jej id. Ak nastavenie necháte prázdne, karanténa je vypnutá.
3. **Bezpečnostná politika pre zakazujúce pravidlá (len pre blokovanie tokov).** Vytvorte bezpečnostnú politiku (*Security, Distributed Firewall*) určenú pre pravidlá DENIS, v tej istej doméne, a dajte DENIS jej id:
   * jej **applied to** musí byť celý distribuovaný firewall (`DFW`). DENIS odmietne politiku s obmedzeným rozsahom, lebo pravidlo v nej by nepokrylo každú záťaž. Keď sa rozsah obmedzí až po vytvorení blokovania, pravidelná kontrola povie, že blokovanie je oslabené (4.10.1);
   * musí byť **prvou politikou svojej kategórie**. DENIS odmietne politiku, pred ktorou je iná politika tej istej kategórie. Kategória **Emergency** sa vyhodnocuje pred všetkými ostatnými a je správnym miestom. Politika skoršej kategórie (Ethernet, Emergency, Infrastructure, Environment idú pred Application) sa vyhodnocuje skôr a stále môže rozhodnúť skôr: DENIS na to môže len upozorniť;
   * DENIS dáva svoje pravidlá na najnižšie voľné poradové čísla pod každé pravidlo, ktoré nie je od DENIS. Ak vaše vlastné pravidlá v tejto politike začínajú číslom 0 alebo pred nimi nenechávajú voľné číslo, DENIS odmietne. Najjednoduchšia politika je taká, ktorá neobsahuje nič okrem pravidiel DENIS.
4. **Účet NSX Managera.** Vytvorte účet pre DENIS a dajte mu rolu, ktorá smie čítať a zapisovať skupiny a bezpečnostné politiky domény. **[verify]** Vstavaná rola *Security Engineer* to robí; je širšia, než DENIS potrebuje, a NSX-T nemá spôsob, ako užšiu rolu vytvoriť ručne. Pre konektor, ktorý blokuje a dáva do karantény len cez skupiny (bez pravidiel), treba na zápis skupiny tú istú rolu. Čítanie, testovanie a uvoľnenie potrebujú ten istý účet.
5. **Id domény.** Predvolené id pre jednu lokalitu v NSX-T je `default`. Každá akcia zaznamenáva doménu, v ktorej vznikla, a jej uvoľnenie
   a spätné čítanie idú tam. Kým má konektor aktívne akcie, zmena id domény potrebuje rovnaké potvrdenie
   ako zmena skupín alebo politiky.
6. Vyplňte konektor: *Základná URL*, *username*, *password* (tajomstvo), *domain id*, *block group id*, voliteľne *quarantine group id* a *security policy for DENIS deny rules* a IP adresy, ktoré sa nikdy neblokujú. Ak má NSX Manager samopodpísaný certifikát, nechajte *Overovať TLS certifikát* zaškrtnuté a vložte ho ako PEM do poľa *Pripnutý certifikát*.
7. **Blokovanie tokov:** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS na tomto NSX Manageri zapisuje pravidlá. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne pravidlo nevytvorí; pravidlo vytvorené skôr sa pri uvoľnení jeho akcie napriek tomu odstráni. Potrebuje id bezpečnostnej politiky vyššie. Jeho zmena vyžaduje vaše heslo. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## Realizácia a čo znamená „hotovo“

NSX ukladá to, čo DENIS zapíše, ako *zámer* a o chvíľu ho realizuje na hostiteľoch. DENIS preto po každom zápise zaznamenáva **wait for realization** ako samostatný krok a pýta sa na realizovaný stav skupiny alebo politiky, po sekunde, najviac 30-krát:

* `success` je hotovo;
* `partial_success` nechá akciu *nepotvrdenú*: NSX hlási, že niektorí hostitelia zmenu nemajú;
* `failed` je odmietnutá akcia: zmena, ktorú DENIS uložil, sa vezme späť, akcia skončí ako *zlyhalo* a ak sa ani toto upratanie nedá realizovať, akcia je *čiastočne použitá* a zostáva aktívna, kým sa neuvoľní;
* dopytovanie, ktoré vyprší bez odpovede, necháva akciu *nepotvrdenú*: zmena je v NSX uložená a môže byť v platnosti, ale DENIS to netvrdí. Stále sa dá uvoľniť a úloha zosúladenia sa pozrie znova.

Spätné čítanie po zápise znova prečíta skupinu alebo zoznam pravidiel, niekoľkokrát s krátkou prestávkou (manažér, ktorý odpovedá z repliky, môže o chvíľu meškať), a zmenu počíta za platnú len vtedy, keď ju vidí a vlastný krok realizácie akcie skončil.

## Súbežné úpravy a limity rýchlosti

* **Zápis skupiny nesie prečítanú `_revision`.** Ak medzitým skupinu zmenil niekto iný, NSX zápis odmietne (`409` alebo `412`) a DENIS skupinu znova prečíta a zmenu zopakuje, najviac trikrát, namiesto toho, aby cudziu úpravu prepísal. Po treťom pokuse odmietne a povie to; skupina je nezmenená.
* **Limity rýchlosti.** NSX Manager odpovie `429` s `Retry-After`, keď sa klient pýta príliš rýchlo. DENIS počká (zakaždým najviac 10 sekúnd) a požiadavku zopakuje najviac trikrát. `429`, ktorý nezmizne, je odmietnutie, ktoré nič nezmenilo.

## Minimálne oprávnenia

| Potrebné na | Čo musí byť účtu NSX Managera povolené |
|---|---|
| Zablokovanie zariadenia, karanténa | Čítanie a zápis na oboch skupinách (`GET` a `PATCH /policy/api/v1/infra/domains/{domain}/groups/{group}`) a čítanie realizovaného stavu (`GET /policy/api/v1/infra/realized-state/status`) |
| Blokovanie toku | Navyše: čítanie bezpečnostnej politiky a výpis politík domény; výpis, vytvorenie a zmazanie pravidiel tej jednej politiky (`GET`, `PUT`, `DELETE .../security-policies/{policy}/rules/{rule}`) |

**[verify]** názvy rolí a či je vo vašej verzii NSX-T možný rozsah obmedzený na jednu doménu. DENIS nikdy nevytvára skupinu ani politiku a nikdy nemení vlastné nastavenia politiky.

## Čo je overené

Len proti simulovanému NSX Manageru v `src/nac_nsx/tests.rs`: zápis skupiny s revíziou, prehraté preteky (zopakované, potom odmietnuté), čakania `429` (ohraničené), oneskorené spätné čítanie (ohraničené), krok realizovaného stavu s jeho zlyhaním, vypršaním dopytovania a kompenzáciou, karanténna skupina (len `PATCH` skupiny, nič iné sa nikdy neposiela), vytvorenie, nájdenie podľa mena, kontrola polohy a zmazanie pravidla (oba smery, TCP, UDP a ICMP pre IPv4 a IPv6, rozsahy portov, výpis na viacerých stránkach), odmietnuté pravidlo (nič nezostane), stratená odpoveď pri pravidle (akcia je *nepotvrdená* a stále sa dá uvoľniť), odmietnuté druhé pravidlo toku (prvé sa vezme späť), manažér, ktorý prečísluje pravidlo za vašimi, kontroly politiky (chýbajúca, obmedzený rozsah, nie prvá vo svojej kategórii, žiadne voľné poradové číslo), odmietnutia pri voliteľnom povolení a laboratórnom prepínači, osirelé objekty nájdené podľa tagu a odstránené len vtedy, keď ho nesú, pravidlá inej inštalácie DENIS ponechané na pokoji a vypršanie. **Na žiadnom skutočnom NSX Manageri neoverené.**

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `PUT /infra/domains/{d}/security-policies/{p}/rules/{id}` vytvorí pravidlo s týmto id a `GET .../rules` vypíše pravidlá jednej politiky (s `cursor` pre ďalšiu stránku).
* `source_groups` a `destination_groups` prijímajú jednu IP adresu (IPv4 aj IPv6), `service_entries` prijímajú `L4PortSetServiceEntry` (`l4_protocol`, `destination_ports`) a `ICMPTypeServiceEntry` (`protocol` `ICMPv4` alebo `ICMPv6`) a `services: ["ANY"]` znamená každú službu.
* Nižšie `sequence_number` sa vnútri politiky vyhodnocuje skôr a `category` a `sequence_number` politiky zoraďujú politiky tak, ako ich číta DENIS.
* `PATCH` skupiny s predtým prečítanou `_revision` odpovie `409` alebo `412`, keď sa skupina medzitým zmenila.
* Dotaz na realizovaný stav odpovedá pre cestu bezpečnostnej politiky aj pre cestu skupiny, so `state` `success`, `partial_success`, `failed` alebo inou hodnotou, kým prebieha.
* Nové pravidlo neukončí už otvorené spojenia (distribuovaný firewall si drží tabuľku stavov).
* `PATCH` `expression` skupiny nahradí zoznam (JSON merge patch) a ostatné polia nechá na pokoji.

## Obmedzenia

* Blokovacia a karanténna skupina držia len adresy **IPv4** (akcia so skupinou odmietne adresu IPv6). Tok môže byť IPv4 alebo IPv6.
* Distribuovaný firewall filtruje aj prevádzku medzi dvoma strojmi jednej podsiete (vynucuje sa na virtuálnej sieťovej karte hostiteľa), takže pravidlo toku tu môže zastaviť prevádzku východ–západ, ktorú firewall brány nikdy neuvidí.
* Pravidlo toku je prvé vo svojej politike, nie prvé zo všetkých politík. Pozri nastavenie vyššie.
* Zakazujúce pravidlo pre tok v oboch smeroch sú dve pravidlá (`denis-<tag>-<id>` a `denis-<tag>-<id>-r`).
* NAT: distribuovaný firewall vidí adresy vlastného rozhrania virtuálneho stroja, pred akýmkoľvek NAT na edge bráne.
* Hostitelia IPv4 sa blokujú a dávajú do karantény podľa adresy, nie podľa virtuálneho stroja: stroj, ktorého adresa sa zmení, uniká do ďalšej akcie.

## Prihlasovacie údaje

Meno používateľa je obyčajná konfigurácia. Heslo sa ukladá len do šifrovaného úložiska tajomstiev (`nac.nsx.password`) a posiela sa ako HTTP Basic overenie pri každej požiadavke. Nikdy sa nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej a nič sa im nemení: tá istá blokovacia skupina, to isté čítanie a `PATCH` jej `expression`, to isté dopytovanie realizácie, ktoré je len poznámkou, tie isté riadky účtovnej knihy. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Záznamy nových akcií sa uvoľňujú cez zoznam akcií.

## Kde je zapojený (4.4)

So zaškrtnutým **Čítať virtuálne stroje tohto hostiteľa (len čítanie)** (pre nový konektor zaškrtnuté; konektor vytvorený pred 4.4 zostáva vypnutý, kým to nezaškrtnete) DENIS číta z NSX Managera virtuálne stroje, ich virtuálne rozhrania, logické porty a segmenty a kreslí každý virtuálny stroj pod hostiteľom (transportným uzlom), na ktorom beží, s jeho segmentom ako portom. Posielajú sa len požiadavky `GET`, s tou istou adresou, používateľom, heslom a nastavením certifikátu ako zvyšok tohto konektora. Stačí účet len na čítanie (Auditor). Označenia dôkazov:

* **zdokumentované** (skontrolované 2026-11-02, príručka NSX API od Broadcom): odpoveď so zoznamom sa stránkuje cez `cursor`, ktorý sa vracia pre ďalšiu stránku, s `result_count`. HTTP Basic je to, čo tento konektor už používa.
* **najlepší odhad** (cesty koncových bodov pomenúvajú nástroje tretích strán, napríklad matica NSX-T od IP Fabric; zoznamy polí sa nepodarilo získať, sú v súbore OpenAPI bežiaceho manažéra na `/api/v1/spec/openapi/nsx_api.json`): `GET /api/v1/fabric/virtual-machines` (`external_id`, `display_name`, `host_id`, `power_state` = `VM_RUNNING`), `GET /api/v1/fabric/vifs` (`owner_vm_id`, `mac_address`, `lport_attachment_id`), `GET /api/v1/logical-ports` (`attachment.id`, `logical_switch_id`, `address_bindings[]` s `ip_address` a `vlan`), `GET /policy/api/v1/infra/segments` (`unique_id`, `display_name`, `vlan_ids`) a väzby medzi nimi (`external_id` VM = `owner_vm_id` rozhrania; `lport_attachment_id` rozhrania = `attachment.id` portu; `logical_switch_id` portu = `unique_id` segmentu).
* **overené**: zatiaľ nič. Na tieto volania pre DENIS ešte žiadny NSX Manager neodpovedal.

Obmedzenia a čo sa vynecháva:

* Najviac 5 000 riadkov z každého zoznamu strojov, rozhraní a portov (a 4 000 segmentov), čítaných po stránkach 1000, po jednej požiadavke, v časovom limite; číta sa každých 5 minút. Dlhší zoznam sa zastaví na hranici (od 4.6.2: predtým sa čítalo až 20 stránok a všetko nad 5 000 riadkov sa bez slova zahodilo); dlhší zoznam, chýbajúca stránka alebo časový limit robia čítanie čiastočným, takže odrezaný stroj sa nikdy neoznačí ako preč. Každý zoznam sa pred čítaním ďalšieho zúži na to, čo si DENIS ponecháva.
* Zoznamy virtuálnych strojov a rozhraní sú potrebné; ak chýba zoznam portov alebo segmentov, čítanie je čiastočné a neukazuje žiadnu adresu ani segment.
* Hostiteľ sa ukazuje podľa svojho NSX `host_id` (jeho zobrazované meno sa nečíta). Ukazuje sa len prvá väzba IPv4 adresy portu; VLAN sa ukazuje z tejto väzby, inak zo segmentu s presne jedným id VLAN.
* Len inventár Local Managera; federácia, kontajnery (Kubernetes), fyzické servery a uzly Edge sa nečítajú.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Id karanténnej skupiny (voliteľné)**: Skupina, ktorú ste vytvorili pre karanténu. DENIS do nej presunie jednu adresu a späť, a nič iné (adresa, ktorú ste pridali ručne, zostáva): o tom, kam skupina dosiahne, rozhodujú vaše vlastné pravidlá distribuovaného firewallu. DENIS nikdy nevytvára povoľujúce pravidlo. Ak ho necháte prázdne, karanténa je vypnutá.
- **Bezpečnostná politika pre zakazujúce pravidlá DENIS (voliteľné)**: Bezpečnostná politika, ktorú ste vytvorili pre zakazujúce pravidlá DENIS, v tej istej doméne, uplatnená na celý distribuovaný firewall a prvá vo svojej kategórii. DENIS v nej pridáva a maže len svoje pravidlá a samotnú politiku nikdy neupravuje. Potrebné len pre „Povoliť DENIS vytvárať zakazujúce pravidlá“.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže v uvedenej bezpečnostnej politike vytvoriť jedno pravidlo drop na blokovanie toku, s najnižšími poradovými číslami tejto politiky, s menom denis-... a otagované denis-owner, a po skončení akcie ho znova zmazať. Povoľujúce pravidlo nikdy nevytvára. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## 4.5.0: kontroly a uvoľnenia

* **Ručne zmazaná skupina** umožní uvoľneniu blokovania hostiteľa alebo karantény sa zavrieť: nič od DENIS v nej nezostalo
  (predtým sa odmietalo navždy). Od 4.6.1 to platí v doméne, v ktorej akcia vznikla (plán ju zaznamenáva);
  uvoľnenie a spätné čítanie idú do tejto domény, aj keby sa doména konektora medzitým upravila. Akcia staršej cesty blokovania
  doménu nezaznamenáva: skupina, ktorá sa tam nenájde, znamená „nevie určiť“ a akcia zostáva otvorená na vašu kontrolu a vyriešenie
  ručne.
* **4.6.1: cez čítanie skupiny, ktoré DENIS nedokáže prečítať, sa nikdy nezapisuje.** Odpoveď, ktorá nie je skupina s revíziou, je
  chyba, nie prázdna skupina; každá úprava skupiny nesie revíziu, z ktorej bola postavená (NSX ju odmietne, keď sa skupina
  medzitým zmenila: najlepší odhad z dokumentácie, na skutočnom NSX Manageri neoverené), a DENIS upravuje skupinu po jednom.
* **`partial_success` nie je „realizované“.** NSX Manager hlási, že niektorí hostitelia zmenu nemajú; krok je *neznáme* s
  „realized on some hosts only“ a akcia zostáva *nepotvrdená*, kým NSX nenahlási úplný úspech.

### 4.10.1

* **Blokovanie toku, ktorého pravidlá niekto v NSX Manageri presunul, vypol alebo upravil, alebo ktoré prišlo o jedno
  zo svojich dvoch pravidiel, je odchýlka:** akcia zostane otvorená s oznámením. Ako preč sa zavrie iba vtedy, keď v
  politike už nie je ani jedno pravidlo alebo samotná politika v doméne akcie už nie je.
* **Politika pre pravidlá DENIS potrebuje nižšie poradové číslo než každá iná politika jej kategórie.** Odmietne sa aj
  rovnaké číslo, lebo NSX nehovorí, ktorú z dvoch uplatní ako prvú (najlepší odhad, neoverené na skutočnom NSX
  Manageri). Keď sa pred ňu neskôr dostane iná politika, pravidelná kontrola ukáže odchýlku.

<!-- source-sha256: 4baf93bde3fe9072caa86eaef7f2b5ef3f59da3a0a63eb5667cde8f6ba50c649 -->
