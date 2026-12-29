# Vynucovanie: skupiny zabezpečenia siete Microsoft Azure (NSG)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/azure.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa zverejnenej referencie REST rozhrania Azure Resource Manager (ARM) spoločnosti Microsoft a skontrolované proti simulovanému ARM vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému predplatnému. Nič z toho nie je uvedené ako validované na hardvéri.

Laboratórne použitie: karanténa (výmena, ktorá sa pred 4.1 nazývala „blokovanie“) je povolená len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Akcie nové vo verzii 4.1 (blokovanie hostiteľa cez izolačnú skupinu, blokovanie toku) navyše potrebujú *Povoliť experimentálne akcie (laboratórne použitie)*. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre stroj na chránenom zozname tohto konektora, pre adresu v otvorenom upozornení `arp_conflict` (ak administrátor nezaškrtne políčko, že to prijíma), a to skôr, než sa čokoľvek odošle. Uvoľnenie sa z týchto dôvodov nikdy neodmietne.

## Čo staré „blokovanie“ naozaj je

Pred 4.1 blokovanie tohto konektora presunulo každé sieťové rozhranie jedného VM do jednej skupiny zabezpečenia siete (NSG), ktorú ste vytvorili na karanténu. To bola vždy **karanténa stroja**, nie blokovanie jednej adresy, a DENIS to teraz tak aj nazýva (*Karanténa*, metóda `nsg_swap`). Staré cesty už neexistujú (*Blokovať…* od 4.7.0, *Odblokovať…* od 4.9.0). Akcia odmietne meno VM, ktoré zoznam zariadení DENIS nepozná (z importu cloudu Azure alebo mena hostiteľa): bez neho DENIS nemôže overiť, že VM nie je sám DENIS, brána alebo chránené zariadenie. Najprv spustite import cloudu pre predplatné.

## Čo DENIS dokáže v Azure

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Karanténa** (`nsg_swap`) | Každé sieťové rozhranie stroja sa nasmeruje na NSG, ktorú ste vytvorili na karanténu. DENIS si zapamätá NSG, ktorú každé rozhranie malo (alebo žiadnu), a každé rozhranie otaguje (pozri nižšie). | Nikdy nevytvára ani neupravuje pravidlo. O tom, kam stroj v karanténe dosiahne, rozhodujú pravidlá vo vašej NSG (DHCP, DNS, nápravný server). DENIS ich nekontroluje. |
| **Zablokovať zariadenie** (`isolation_nsg`) | Tá istá výmena do druhej NSG, ktorú ste vytvorili **úplne bez povoľujúcich pravidiel**, takže stroj nemôže posielať ani prijímať. | To isté: DENIS v nej nikdy nevytvára ani nekontroluje pravidlo. Pravidlo v nej, ktoré prevádzku povoľuje, tú prevádzku prepustí. |
| **Zablokovať tok** (`deny_rule`) | **Prichádzajúce** a **odchádzajúce** zakazujúce pravidlo pre jeden zdroj, cieľ, protokol a port v NSG, ktorú ste určili pre pravidlá DENIS: `denis-<tag>-<id>` (prichádzajúce) a `denis-<tag>-<id>-o` (odchádzajúce) a `-r` a `-ro` pre cestu späť, keď sa žiadajú oba smery. | Len s prepínačom *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* pre danú inštanciu. Len `access: Deny`: žiadna cesta v kóde nevytvára povoľujúce pravidlo. Ako zdroj ani cieľ nikdy `*` ani sieť. NSG nikam nepripája. Otvorené spojenia môžu ešte krátko pokračovať. |
| Ukončiť relácie | Nedostupné: Azure nemá volanie, ktoré by DENIS použil na ukončenie relácií. | |
| Vypnúť port | Nedostupné: cloudová inštancia nemá port switcha. | |

Prečo prichádzajúce aj odchádzajúce pravidlo: DENIS nemôže vedieť, či je vaša NSG pripojená na rozhranie alebo podsieť zdroja alebo cieľa. Odchádzajúce pravidlo pokryje prvé, prichádzajúce druhé. Tok v oboch smeroch sú štyri pravidlá.

## Nastavenie

1. **Registrácia aplikácie.** V Entra ID (Azure AD) zaregistrujte pre DENIS aplikáciu (service principal) a vytvorte client secret.
2. **Rola.** Dajte service principal rolu v **jednej skupine prostriedkov**, v ktorej DENIS pracuje. Minimálne oprávnenia sú uvedené nižšie. Vstavaná rola *Network Contributor* ich pokrýva (a viac); vlastná rola je lepšia.
3. **Karanténna NSG** a, ak chcete blokovanie hostiteľa, **izolačná NSG**: vytvorte ich a dajte DENIS ich úplné id prostriedkov. DENIS nikdy nevytvára ani neupravuje ich pravidlá.
4. **NSG pre zakazujúce pravidlá DENIS (len pre blokovanie tokov).** Vytvorte NSG určenú pre pravidlá DENIS, **pripojte ju** na sieťové rozhrania alebo podsiete strojov, ktoré má chrániť, a dajte DENIS jej úplné id prostriedku. DENIS v nej používa pásmo 100 čísel priority (predvolene od 100, nastaviteľné od 100 do 3997 ako *First priority number for DENIS rules* v nastaveniach konektora): najnižšie voľné čísla pásma. **DENIS odmietne, keď vaše pravidlo, ktoré prevádzku povoľuje, má nižšie číslo** než číslo, ktoré by použil, lebo to pravidlo by prevádzku stále mohlo prepustiť. Vlastné povoľujúce pravidlá dávajte na vyššie čísla (predvolených 300 a vyššie je v poriadku).
5. Vyplňte konektor: *tenant id*, *client id*, *client secret* (tajomstvo), *subscription id*, *resource group*, *quarantine NSG*, voliteľne *isolation NSG* a *NSG for DENIS deny rules* a mená VM, ktoré sa nikdy neblokujú.
6. **Blokovanie tokov:** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS v tej NSG zapisuje pravidlá. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne pravidlo nevytvorí; pravidlo vytvorené skôr sa pri uvoľnení jeho akcie napriek tomu odstráni. Potrebuje id NSG vyššie. Jeho zmena vyžaduje vaše heslo. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## Minimálne oprávnenia

| Potrebné na | Service principal musí smieť (v skupine prostriedkov) |
|---|---|
| Všetky výmeny a nájdenie stroja podľa adresy | `Microsoft.Compute/virtualMachines/read`, `Microsoft.Network/networkInterfaces/read`, `Microsoft.Network/networkInterfaces/write` (zápis pokrýva aj tagy) |
| Blokovanie toku | `Microsoft.Network/networkSecurityGroups/read`, `Microsoft.Network/networkSecurityGroups/securityRules/read`, `.../write`, `.../delete` na jednej NSG pre pravidlá DENIS |
| Asynchrónne zápisy | `Microsoft.Network/locations/operations/read` (na sledovanie odpovede `202`) |

**[verify]** presné názvy akcií proti vašej verzii Azure RBAC. DENIS sám nikdy nevytvára ani neupravuje NSG a nikdy nezapisuje do prostriedku, ktorý tu neuvádza.

## Ako sa stroj nájde

Staré cesty berú meno VM. Nové akcie berú **súkromnú IP adresu** stroja: DENIS vypíše sieťové rozhrania skupiny prostriedkov, nájde tie s touto adresou a vezme VM, ku ktorému sú pripojené. Ak adresu nemá žiadny stroj alebo ju má viac než jeden, DENIS odmietne a povie to. Potom spustí všeobecnú ochranu adries na **každej** súkromnej adrese tohto VM (druhé rozhranie môže niesť sám DENIS alebo bránu) a na meno VM uplatní chránený zoznam.

## Značky na sieťových rozhraniach

Každé rozhranie, ktoré DENIS zmení cez nové akcie, dostane štyri tagy: `denis-owner` (tag vlastníka tejto inštalácie), `denis-action` (id akcie), `denis-prior-nsg` (NSG, ktorú malo, alebo `none`) a `denis-nsg` (NSG, ktorú tam DENIS dal). Vaše vlastné tagy zostanú. Po skončení akcie sa samy odstránia. Tagy robia výmenu viditeľnou v portáli a umožňujú DENIS nájsť výmenu, ktorej akcia sa skončila alebo ktorej záznam sa stratil (osirelú, uvedenú v *Stav*). Osirelú DENIS vráti iba podľa vlastného záznamu akcie a len vtedy, keď ešte nesie skupinu, ktorú tam vymenil DENIS. Ak sa záznam stratil, DENIS odmietne a ukáže, čo hovorí tag `denis-prior-nsg`: skontrolujte to a vráťte skupinu sami, lebo tag môže zmeniť každý, kto smie zapisovať tagy. Pravidlá NSG tagy niesť nemôžu, takže pravidlo nesie `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` vo svojom popise (najviac 140 znakov) a meno `denis-<tag>-<id>`. Text, ktorý ste napísali ako dôvod, sa do Azure nikdy neposiela. DENIS maže len pravidlá, ktoré nesú jeho vlastnú značku vlastníka. Pravidla s menom v štýle DENIS, ktoré ju nenesie, sa nikdy nedotkne a akcia je odmietnutá.

**Obnovenie nikdy neprepíše zmenu niekoho iného.** Keď akcia skončí, DENIS vráti rozhranie len vtedy, keď ešte nesie NSG, ktorú tam vymenil DENIS. Ak ho administrátor medzitým nasmeroval inam, DENIS ho nechá na pokoji, odstráni len svoje tagy a zaznamená to v krokoch akcie.

## Správanie cloudu

* **Konzistencia s oneskorením.** Azure odpovedá na zápis, kým je prostriedok stále `Updating`. DENIS znova prečíta rozhranie alebo pravidlá, najviac štyrikrát s prestávkou, kým `provisioningState` nie je `Succeeded` a obsah nie je to, čo zapísal. `Updating`, ktoré neskončí, necháva akciu *nepotvrdenú*, nikdy nie „v platnosti“. Prijatý (`202`) zápis sa dopytuje najviac 30 sekúnd.
* **Súbežné zmeny.** Každý zápis rozhrania nesie `etag` prečítaný pred ním (`If-Match`). Ak medzitým rozhranie zmenil niekto iný, Azure odpovie `412`, zmena sa neurobí a obnovenie sa zopakuje z nového čítania (najviac trikrát).
* **Obmedzovanie (throttling).** Azure odpovie `429` (a `503` s `Retry-After`), keď sa predplatné pýta príliš rýchlo. DENIS počká, zakaždým najviac 10 sekúnd, a požiadavku zopakuje najviac trikrát. Požiadavka, ktorá je stále odmietnutá, nič nezmenila.
* **Kolízie priorít.** Na to, že iný zapisovateľ obsadil číslo, ktoré DENIS zvolil, Azure odpovie odmietnutím, ktoré uvádza prioritu. DENIS znova prečíta pravidlá a zvolí znova, najviac trikrát, a potom odmietne.
* **Limit pravidiel.** NSG drží najviac 1000 pravidiel. DENIS odmietne vytvárať pravidlá v takej, ktorá je takmer plná.
* **Región a predplatné.** Jeden konektor pracuje v jednom predplatnom a jednej skupine prostriedkov. VM mimo nej sa nenájde.

## Odmietnutia, ktoré sa nedajú vypnúť

* Tok, ktorý má na jednom konci platformovú adresu Azure (168.63.129.16, wire server, a 169.254.169.254, služba metadát): zakazujúce pravidlo pre ne by VM pokazilo.
* Tok ICMP medzi adresami IPv6: DENIS nevie overiť, že ho pravidlo Azure zachytí.
* Stroj s rozhraním, ktoré už nesie karanténnu alebo izolačnú skupinu, alebo tag začínajúci sa `denis-owner`: DENIS nikdy nepreberá.

## Čo je overené

Len proti simulovanému ARM v `src/nac_azure/tests.rs`: výmena každého rozhrania s jeho značkami a `etag`, obnovenie presne toho, čo tam bolo (skupina alebo žiadna; vaše vlastné tagy zachované), nájdenie stroja podľa adresy (žiadny, dva, výpis na stránky), chránený zoznam na mene aj na každej adrese VM, výmena, ktorá už je na mieste, odmietnutý zápis, prehraté preteky (`412`), obmedzovanie (ohraničené), čítania `Updating` (ohraničené), asynchrónne zápisy (dopytované, zlyhávajúce, ponechané *čiastočne použité*), pravidlá tokov (oba smery, TCP, UDP, ICMP, IPv6, v pásme, kolízie, povoľujúce pravidlá pred nimi, plné pásmo, takmer plná NSG, pravidlo uložené s iným číslom, odmietnuté pravidlo, stratená odpoveď, druhé z dvoch odmietnuté) a ich odstránenie, osirelé objekty nájdené podľa značky a odstránené len vtedy, keď ju nesú, pravidlá inej inštalácie DENIS ponechané na pokoji, staré cesty (tie isté volania, ten istý účinok, riadky zo starších verzií), odmietnutia pri voliteľnom povolení a laboratórnom prepínači a vypršanie. **Na žiadnom skutočnom predplatnom neoverené.**

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `PUT` sieťového rozhrania prijíma `If-Match` s `etag` z `GET` a pri nezhode odpovie `412` a prijíma objekt `tags` vrátený späť so štyrmi pridanými od DENIS.
* `GET .../networkInterfaces` v skupine prostriedkov vypisuje `properties.ipConfigurations[].properties.privateIPAddress` a `properties.virtualMachine.id`.
* `PUT .../networkSecurityGroups/{nsg}/securityRules/{name}` vytvorí pravidlo a odpovie `201`, alebo `202` s `Azure-AsyncOperation`, a `GET` NSG vypisuje jej pravidlá s ich `provisioningState`.
* Priority pravidiel sú jedinečné v rámci smeru (DENIS ich pre istotu drží jedinečné v oboch smeroch).
* Kolízia priority sa zodpovie `4xx`, ktorého text uvádza prioritu.
* Protokol pravidla `Icmp` pokrýva len ICMPv4.
* Zakazujúce pravidlo v NSG pripojenej na sieťové rozhranie zastaví aj prevádzku vnútri jednej podsiete.
* Názvy akcií Azure RBAC v tabuľke vyššie.

## Obmedzenia

* Pre toky IPv4 aj IPv6; karanténa a blokovanie hostiteľa nachádzajú stroj podľa jednej súkromnej adresy ktoréhokoľvek druhu.
* NSG sú **stavové**: nové spojenia sa zastavia hneď, ale spojenie, ktoré už bolo otvorené, môže ešte krátko pokračovať. DENIS ho nevie ukončiť.
* Pravidlo toku funguje len tam, kde je NSG pripojená. DENIS nekontroluje, kde.
* NSG na podsieti aj NSG na sieťovom rozhraní sa vyhodnocujú obe, za sebou: zakázanie v ktorejkoľvek zakáže. Výmena mení len skupinu rozhrania.
* NAT: NSG vidí súkromné adresy rozhrania.

## Prihlasovacie údaje

Azure AD app-only OAuth2, grant client-credentials: `tenant_id` a `client_id` sú obyčajná konfigurácia, client secret sa ukladá len do šifrovaného úložiska tajomstiev (`nac.azure.client_secret`). Token sa získava nový pre každé volanie a nikdy sa neukladá do medzipamäte. Tajomstvo sa nikdy nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej a nič sa im nemení: tá istá výmena každého rozhrania podľa mena VM, tie isté volania (žiadne tagy, žiadne `If-Match`), to isté obnovenie pôvodnej skupiny každého rozhrania. Jeden rozdiel v zázname: pôvodné skupiny rozhrania sa teraz zapisujú do údajov záznamu na vrátenie, pred prvou zmenou, a už nie do jeho cieľa; záznam vytvorený staršou verziou ich drží v cieli a stále sa uvoľní. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Záznamy nových akcií sa uvoľňujú cez zoznam akcií.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Id zdroja izolačného NSG (voliteľné)**: Skupina zabezpečenia siete, ktorú ste vytvorili na blokovanie hostiteľa: úplne bez povoľujúcich pravidiel, takže stroj, ktorého sieťové rozhrania ju nesú, nemôže posielať ani prijímať. DENIS len vymení skupinu rozhrania a vráti starú a nikdy v nej nevytvára ani neupravuje pravidlo. Ak ho necháte prázdne, blokovanie hostiteľa je vypnuté.
- **NSG pre zakazujúce pravidlá DENIS (voliteľné)**: Skupina zabezpečenia siete, ktorú ste určili pre zakazujúce pravidlá DENIS, ako jej úplné id prostriedku. Pripojte ju na sieťové rozhranie alebo podsieť strojov, ktoré má chrániť. DENIS v nej pridáva a maže len svoje pravidlá a samotnú skupinu nikdy neupravuje. Potrebné len pre „Povoliť DENIS vytvárať zakazujúce pravidlá“.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže v uvedenej skupine vytvárať zakazujúce pravidlá pre blokovanie toku (prichádzajúce a odchádzajúce pravidlo pre každý smer) s menom denis-... a v popise označené DENIS managed a po skončení akcie ich znova zmazať. Povoľujúce pravidlo nikdy nevytvára. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.
- **Prvé číslo priority pre pravidlá DENIS (voliteľné)**: DENIS používa 100 čísel priority od tohto (100 až 3997, predvolene 100) pre svoje zakazujúce pravidlá vo vyššie uvedenej skupine a berie najnižšie voľné. Odmietne, keď vaše pravidlo, ktoré prevádzku povoľuje, má nižšie číslo, preto vlastné povoľujúce pravidlá dávajte na vyššie čísla.

## 4.5.0: kontroly a uvoľnenia

* **Pred výmenou sa DENIS pýta Azure**, či service principal smie pripojiť každú NSG, ktorú odoberá (a tú, ktorú
  dáva): `Microsoft.Network/networkSecurityGroups/join/action`, čítané z
  `{nsg}/providers/Microsoft.Authorization/permissions`. Keď Azure povie nie, plán je odmietnutý a nič sa nezmení
  („DENIS could isolate this VM but not put it back“); zoznam oprávnení, ktorý DENIS nedokáže prečítať, nič nemení (najlepší odhad:
  tvar tej odpovede je zdokumentovaný, na skutočnom tenante nevyskúšaný).
* **„V platnosti“ sa týka NSG.** Sieťové rozhranie, ktoré nesie NSG od DENIS, ale je v Azure `Failed` alebo stále `Updating`,
  necháva akciu aktívnu s oznámením, ktoré uvádza jeho stav; už sa nezaznamenáva ako odstránené. Keď niektoré
  rozhrania dostali svoju NSG späť, kým iné stále nesú tú od DENIS, alebo keď bolo k VM po blokovaní pripojené
  rozhranie, akcia tiež zostáva aktívna s oznámením.
* **Ručne zmazaná NSG pravidiel** umožní uvoľneniu blokovania toku sa zavrieť: nič od DENIS v nej nezostalo.
* **Dva zápisy do jednej NSG naraz** (`409 AnotherOperationInProgress`) sa prečkajú a zopakujú najviac trikrát; zápis,
  ktorý na to stále narazí, je odmietnutý s vetou o NSG, nie o sieťovom rozhraní.
* **Stará cesta odmieta** VM, ktorého niektoré rozhranie nesie karanténnu alebo izolačnú NSG alebo značku DENIS
  z inej akcie.

## 4.6.2: blokovanie tokov, iné adresáre a odpovede o stave

Zdokumentované z kódu; v Azure nevyskúšané.

* Blokovanie toku, z ktorého niektoré pravidlo chýba, je upravené, nedokončené alebo ho predbehlo povoľujúce pravidlo, kým iné jeho pravidlo
  tam stále je, je odchýlka, nikdy „preč“. Uvoľnenie stále odstráni, čo zostalo.
* Akcia si zaznamenáva adresu Resource Manager a adresár, v ktorom vznikla. Keď konektor používa iný,
  rozhranie alebo NSG, ktoré sa nenájde, znamená „nevie určiť“: uvoľnenie nič neodstráni a akcia zostáva otvorená.
* Odpoveď o stave `Azure-AsyncOperation` bez stavu nie je „succeeded“: DENIS sa dopytuje ďalej a dopyt, ktorý vyprší, je
  neznámy.
* Staré cesty zapisujú rozhranie s jeho `etag`, takže zmena urobená od čítania DENIS sa odmietne, neprepíše.

## 4.10.1: prijaté zápisy a uvoľnenia

Zdokumentované podľa kódu; neskúšané na Azure.

* Zápis, ktorý Azure prijal (`202`) a ktorý sa skončí *Zlyhalo* alebo *Canceled*, alebo na stav ktorého sa nedá opýtať,
  je „neznámy“, nikdy nie „odmietnutý, nič sa nezmenilo“: Azure môže rozhranie nechať na novej NSG. Akcia zostáva
  otvorená a dá sa uvoľniť.
* Uvoľnenie skúsi každé rozhranie počítača. Rozhranie, ktoré sa nedá vrátiť, nechá akciu otvorenú a pomenuje sa;
  ostatné sa vrátia.
* Keď bola NSG, ktorú malo rozhranie pred karanténou, medzitým zmazaná, uvoľnenie to povie a na tom rozhraní nič
  nezmení: nastavte na ňom v Azure inú NSG a potom uvoľnite znova.
* **Uvoľnenie bez NSG.** Po takom odmietnutí akcia ponúkne *Uvoľniť bez NSG…*. Potrebuje zaškrtnutie a vaše heslo,
  zapíše sa do auditného záznamu a sníme z toho rozhrania skupinu DENIS bez toho, aby naň dalo inú. Počítač potom
  filtruje iba NSG podsiete, ak nejaká je, a môže byť otvorený do internetu. DENIS to robí iba pri rozhraní, o ktorého
  skoršej NSG Azure hovorí, že je zmazaná, iba pri tom jednom uvoľnení, o ktoré človek požiadal, a nikdy po vypršaní
  času, pri *Skúsiť znova teraz* ani v automatizácii.

<!-- source-sha256: 966d560176861ea3785605992c49bbfa66818fe33e376f239b8c22844ee0f305 -->
