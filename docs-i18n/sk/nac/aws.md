# Vynucovanie: bezpečnostné skupiny Amazon Web Services (AWS)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/aws.md).*

Stav: **Overené v laboratórnom účte AWS (eu-central-1), 3. novembra 2026: blokovanie hostiteľa cez izolačnú bezpečnostnú skupinu a karanténa, nájdenie podľa súkromnej IP adresy, s tagmi `denis-owner`, `denis-action`, `denis-prior-groups` a `denis-sg`, uvoľnenie pri vypršaní, odmietnutie pre adresu, ktorú nemá žiadna inštancia, a odmietnutia pre chránené id inštancií a chránené siete.** Zvyšok bol postavený podľa referencie API EC2 a skontrolovaný proti simulovanému EC2 vo vlastných testoch DENIS.

Laboratórne použitie: obe akcie sú overené a nepotrebujú žiadne laboratórne nastavenie. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre inštanciu na chránenom zozname tohto konektora, pre adresu v otvorenom upozornení `arp_conflict` (ak administrátor nezaškrtne políčko, že to prijíma), a to skôr, než sa čokoľvek odošle. Uvoľnenie sa z týchto dôvodov nikdy neodmietne.

## Čo staré „blokovanie“ naozaj je

Pred 4.1 blokovanie tohto konektora presunulo každé sieťové rozhranie jednej inštancie EC2 do jednej bezpečnostnej skupiny, ktorú ste vytvorili na karanténu. To bola vždy **karanténa inštancie**, nie blokovanie jednej adresy, a DENIS to teraz tak aj nazýva (*Karanténa*, metóda `security_group_swap`). Staré cesty už neexistujú (*Blokovať…* od 4.7.0, *Odblokovať…* od 4.9.0). Akcia odmietne id inštancie, ktoré zoznam zariadení DENIS nepozná (import cloudu AWS ho neuviedol): bez neho DENIS nemôže overiť, že inštancia nie je sám DENIS, brána alebo chránené zariadenie. Najprv spustite import cloudu pre účet.

## Čo DENIS dokáže v AWS

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Karanténa** (`security_group_swap`) | Každé sieťové rozhranie inštancie dostane presne jednu bezpečnostnú skupinu: tú, ktorú ste vytvorili na karanténu. DENIS si zapamätá skupiny, ktoré každé rozhranie malo, a každé rozhranie otaguje (pozri nižšie). | Nikdy nevytvára ani neupravuje bezpečnostnú skupinu ani pravidlo. O tom, kam inštancia v karanténe dosiahne, rozhodujú pravidlá vo vašej skupine (DHCP, DNS, nápravný server). DENIS ich nekontroluje. |
| **Zablokovať zariadenie** (`isolation_sg`) | Tá istá výmena do druhej skupiny, ktorú ste vytvorili **úplne bez pravidiel**, prichádzajúcich aj odchádzajúcich, takže inštancia nemôže posielať ani prijímať nové spojenia. | To isté: DENIS v nej nikdy nevytvára ani nekontroluje pravidlo. Pravidlo v nej prevádzku prepustí. |
| Zablokovať tok | **Nedostupné a dostupné nebude.** | Bezpečnostná skupina prevádzku len povoľuje: nemá zakazujúce pravidlo, takže nemôže zablokovať jeden tok. Network ACL zakazovať vie, ale platí pre celú podsieť a patrí vám: DENIS sa ho nedotýka. |
| Ukončiť relácie | Nedostupné: AWS nemá volanie, ktoré by DENIS použil na ukončenie relácií. | |
| Vypnúť port | Nedostupné: cloudová inštancia nemá port switcha. | |

## Nastavenie

1. **IAM používateľ alebo rola.** Vytvorte pre DENIS vyhradeného IAM používateľa s prístupovým kľúčom a minimálnou politikou nižšie.
2. **Karanténna bezpečnostná skupina** a, ak chcete blokovanie hostiteľa, **izolačná bezpečnostná skupina**: vytvorte ich vo VPC inštancií a dajte DENIS ich id. Pri izolačnej skupine **odstráňte aj predvolené odchádzajúce pravidlo povoľujúce všetko**, inak inštancia stále môže otvárať spojenia. DENIS nikdy nevytvára ani neupravuje ich pravidlá.
3. Vyplňte konektor: *ID prístupového kľúča IAM*, *secret access key* (tajomstvo), *region*, *quarantine security group id*, voliteľne *isolation security group id* a id inštancií, ktoré sa nikdy neblokujú.

## Minimálne oprávnenia IAM

```json
{
  "Version": "2012-10-17",
  "Statement": [
    { "Effect": "Allow",
      "Action": ["ec2:DescribeNetworkInterfaces"],
      "Resource": "*" },
    { "Effect": "Allow",
      "Action": ["ec2:ModifyNetworkInterfaceAttribute", "ec2:CreateTags", "ec2:DeleteTags"],
      "Resource": "arn:aws:ec2:<region>:<account>:network-interface/*" },
    { "Effect": "Allow",
      "Action": ["ec2:ModifyNetworkInterfaceAttribute"],
      "Resource": "arn:aws:ec2:<region>:<account>:security-group/*" }
  ]
}
```

**Prečo každá bezpečnostná skupina účtu a regiónu, nielen dve, ktoré ste vytvorili.** AWS kontroluje `ModifyNetworkInterfaceAttribute` proti
každej bezpečnostnej skupine, ktorú rozhranie *dostáva*. Vložiť rozhranie do karanténnej alebo izolačnej skupiny potrebuje tie dve, ale **vrátiť ho
späť potrebuje skupinu, ktorú malo predtým**, a to je ktorákoľvek skupina, ktorú používa niektorá vaša inštancia. Politika, ktorá menuje len dve skupiny DENIS, inštanciu
presunie preč a potom ju nevie vrátiť (AWS odpovie `UnauthorizedOperation` na starú skupinu; zistené pri prvom behu proti skutočnému účtu
AWS, 3. novembra 2026, región eu-central-1). Ak nechcete `security-group/*`, vymenujte každú skupinu, ktorú vaše inštancie môžu niesť. Toto
vyhlásenie nikdy neobmedzujte na dve skupiny DENIS.

**Vrátenie napoly vykonanej akcie (4.10.1).** Keď AWS odmietne zmenu niektorého ďalšieho rozhrania, DENIS vráti iba rozhrania, ktoré v tejto akcii zmenil, a iba kým majú skupinu, ktorú im dal DENIS, alebo svoje skoršie: zmena, ktorú medzitým urobil niekto iný, zostáva. Keď sa rozhrania inštancie nedajú vypísať, pravidelná kontrola povie „nevie určiť“, nikdy „platí“.

**DENIS to skontroluje skôr, než čokoľvek izoluje.** Pre každé sieťové rozhranie inštancie pošle *skúšobný beh* zmeny (`ModifyNetworkInterfaceAttribute` s `DryRun`: AWS odpovie `DryRunOperation`, keď by volanie bolo povolené, a nič nezmení), raz pre vrátenie rozhrania do skupín, ktoré má teraz, a raz pre pridelenie karanténnej alebo izolačnej skupiny. Ak by AWS niektoré z nich odmietlo, DENIS to povie jasnými slovami a inštancie sa nedotkne: nikdy neizoluje inštanciu, ktorú by nevedel uvoľniť. Skúšobné behy sú dve požiadavky navyše na rozhranie, len keď sa akcia používa, a počítajú sa do limitu požiadaviek účtu ako každé iné volanie (obmedzované sa prečká, ako je opísané nižšie).

`DescribeNetworkInterfaces` sa v EC2 nedá obmedziť na prostriedky. **[verify]** presné ARN prostriedkov, proti ktorým sa `ModifyNetworkInterfaceAttribute` vo vašom účte kontroluje (rozhranie a každá bezpečnostná skupina, ktorú dostáva). `ec2:CreateTags` a `ec2:DeleteTags` potrebujú len nové akcie (staré cesty žiadne tagy nezapisujú): bez `CreateTags` sa nová akcia odmietne a svoju výmenu vezme späť, takže výmena bez značky nikdy neexistuje. DENIS nikdy nepotrebuje `AuthorizeSecurityGroup*`, `RevokeSecurityGroup*`, `CreateSecurityGroup`, `DeleteSecurityGroup` ani žiadne oprávnenie na network ACL a test zaručuje, že ich kód nikdy nevolá. Podmienka na tag `denis-owner` môže `DeleteTags` ešte zúžiť.

## Ako sa inštancia nájde

Staré cesty berú id inštancie. Nové akcie berú **súkromnú IP adresu** inštancie: DENIS sa EC2 opýta na sieťové rozhrania s touto adresou v regióne konektora, nájde inštanciu, ku ktorej sú pripojené, a odmietne, keď ju nemá žiadna inštancia alebo ju má viac než jedna (dve siete, ktoré používajú jeden rozsah). Potom spustí všeobecnú ochranu adries na **každej** adrese každého rozhrania tejto inštancie (druhé rozhranie môže niesť sám DENIS alebo bránu) a na id inštancie uplatní chránený zoznam.

## Značky na sieťových rozhraniach

Každé rozhranie, ktoré DENIS zmení cez nové akcie, dostane štyri tagy: `denis-owner` (tag vlastníka tejto inštalácie), `denis-action` (id akcie), `denis-prior-groups` (skupiny, ktoré malo, oddelené čiarkou, alebo `unknown`, keď sa nezmestia do 256 znakov, ktoré hodnota tagu môže mať) a `denis-sg` (skupina, ktorú tam DENIS dal). Vaše vlastné tagy zostanú. DENIS svoje odstráni po skončení akcie. Tagy robia výmenu viditeľnou v konzole a umožňujú DENIS nájsť výmenu, ktorej akcia sa skončila alebo ktorej záznam sa stratil (osirelú, uvedenú v *Stav*). Osirelú DENIS vráti iba podľa vlastného záznamu akcie a len vtedy, keď ešte nesie skupinu, ktorú tam vymenil DENIS. Ak sa záznam stratil, DENIS odmietne a ukáže, čo hovorí tag `denis-prior-groups`: skontrolujte to a vráťte skupiny sami, lebo tag môže zmeniť každý, kto smie zapisovať tagy.

**Obnovenie nikdy neprepíše zmenu niekoho iného.** Keď akcia skončí, DENIS vráti rozhranie len vtedy, keď ešte nesie iba skupinu, ktorú tam vymenil DENIS. Ak mu administrátor medzitým dal iné skupiny, DENIS ho nechá na pokoji, odstráni len svoje tagy a povie to vo výsledku uvoľnenia: ktoré rozhranie, ktoré skupiny niesolo namiesto skupiny, ktorú nastavil DENIS (tag `denis-sg`), a že ich DENIS nezmenil späť. Takéto uvoľnenie sa nikdy nehlási ako obyčajné „odstránené“: človeku sa povie, aby sa na to rozhranie pozrel v AWS.

## Kým je akcia aktívna

* **Izolácia drží len vtedy, kým skupiny nemení iný administrátor.** Ručná zmena bezpečnostnej skupiny (napríklad pridanie otvorenej skupiny na izolované rozhranie) izoláciu zruší a AWS nemá spôsob, ako to zakázať. DENIS s tým nebojuje.
* **Prechod.** Úloha zosúladenia prečíta každú aktívnu akciu späť z AWS aspoň raz za hodinu a raz po každom štarte. Ak rozhranie izolovanej inštancie nesie skupinu DENIS **a** ešte inú, DENIS necháva akciu aktívnu (takže stále skončí v svojom čase), zapíše zistenie do overenia akcie, zaznamená `nac.drift_partial` v auditnom zázname a vyvolá jedno oznámenie s vysokou závažnosťou, ktoré uvádza rozhranie a skupiny. To isté zistenie sa pri ďalšom prechode znova neohlási. Ak skupina DENIS úplne zmizla, akcia sa zaznamená ako odstránená niekým iným, ako pri každom konektore. **DENIS to sám neopraví:** vrátenie skupín by prepísalo zmenu, ktorú urobil človek, možno zámerne, a o tom, ktorá z dvoch je správna, rozhoduje on. Tlačidlo *Skontrolovať teraz* pri akcii urobí to isté čítanie hneď.
* **Uvoľnenie môže meškať.** Úloha vypršania začne uvoľnenie 30 sekúnd po čase konca (neskoro, nikdy skoro) a potom číta AWS späť, kým neuvidí staré skupiny, takže skupiny sa vrátia asi 30 až 45 sekúnd po zobrazenom čase (45 sekúnd bolo videných v laboratórnom účte, pred 4.7.0; od 4.7.0 sa úloha prebudí v danej sekunde namiesto kontroly každých 10 sekúnd, v AWS zatiaľ nemerané). Stlačenie *Uvoľniť* na 30 sekúnd nečaká.

## Spojenia, ktoré už boli otvorené

Bezpečnostná skupina rozhoduje o **nových** spojeniach. AWS spojenia, ktoré už sleduje, udržiava nažive aj po zmene skupín rozhrania, takže `ping` alebo relácia SSH, ktorá bežala pred akciou, môže ešte chvíľu fungovať, a nové spojenie je odmietnuté hneď. Videlo sa to pri prvom behu proti skutočnému účtu AWS (3. novembra 2026, eu-central-1): bežiaci `ping` po výmene pokračoval; po jeho zastavení a spustení nového sa blokovanie ukázalo. Ak sa bežiace spojenie musí skončiť hneď, ukončite ho aj na inštancii, alebo použite izolačnú skupinu, ktorá nemá ani odchádzajúce pravidlo, a akciu spustite pred reláciou, o ktorú vám ide.

## Správanie cloudu

* **Konzistencia s oneskorením.** EC2 je konzistentné s oneskorením: čítanie hneď po zápise môže ešte ukázať staré skupiny. DENIS číta znova, najviac štyrikrát s prestávkou, kým neuvidí, čo zapísal, a značky DENIS. Čítanie, ktoré stále nesúhlasí, necháva akciu *nepotvrdenú*, nikdy nie „v platnosti“.
* **Obmedzovanie.** EC2 odpovie `RequestLimitExceeded` (HTTP 503) alebo `Throttling`, keď sa účet pýta príliš rýchlo. DENIS počká s odstupom 0,5, 1 a 2 sekundy a požiadavku zopakuje najviac trikrát. Požiadavka, ktorá je stále odmietnutá, nič nezmenila.
* **Žiadne porovnaj-a-vymeň.** `ModifyNetworkInterfaceAttribute` nahradí zoznam skupín bez revízie. Zmena, ktorú administrátor urobí v okamihu medzi čítaním a zápisom DENIS, sa prepíše; DENIS tesne pred prvým zápisom skontroluje, že rozhrania stále majú to, čo prečítal, a odmietne, ak nie.
* **Región.** Jeden konektor pracuje v jednom regióne. Inštancia v inom regióne sa nenájde.

## Čo je overené

**V laboratórnom účte AWS (eu-central-1), 3. novembra 2026:** blokovanie hostiteľa cez izolačnú skupinu a karanténa podľa súkromnej IP adresy, štyri tagy, uvoľnenie pri vypršaní, odmietnutie pre adresu, ktorú nemá žiadna inštancia, odmietnutie pre chránené id inštancií a chránené siete a (pozri vyššie *Spojenia, ktoré už boli otvorené*) že bežiace spojenie výmenu prežije, kým nové je odmietnuté. Tam nevyskúšané: IPv6, inštancia s viacerými sieťovými rozhraniami, inštancia za load balancerom, druhý región, obmedzovanie.

**Proti simulovanému EC2 v `src/nac_aws/tests.rs`:** výmena každého rozhrania s jeho značkami, obnovenie presne toho, čo tam bolo (vaše vlastné tagy zachované), blokovanie hostiteľa s jeho izolačnou skupinou, nájdenie inštancie podľa adresy (žiadna, dve, výpis na stránky), chránený zoznam na id aj na každej adrese inštancie, výmena, ktorá už je na mieste, odmietnutý zápis, odmietnutý tag (výmena sa vezme späť), stratená odpoveď, odmietnuté druhé rozhranie (akcia ostane čiastočne použitá, kým sa neuvoľní), obmedzovanie (ohraničené), oneskorené čítanie (ohraničené), obnovenie, ktoré necháva zmenené rozhranie na pokoji, predchádzajúce skupiny príliš dlhé na tag, staré cesty (tie isté volania, ten istý účinok, riadky zo starších verzií), osirelé objekty nájdené podľa značky a vrátené len vtedy, keď ju nesú, odmietnutia pri skúšobnom behu (stará skupina, ktorú DENIS nesmie vrátiť, skupina na výmenu, ktorú nesmie dať), skupina pridaná ručne počas blokovania (uvoľnenie to povie a nič nezmení, prechod si to všimne raz a akciu ponechá) a vypršanie.

Správanie, ktoré nebolo vyskúšané v laboratórnom účte a je stále neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* Filter IPv6 `ipv6-addresses.ipv6-address` v `DescribeNetworkInterfaces` a filter `tag:<key>`, ktorý DENIS používa na nájdenie osirelého objektu podľa značky.
* Obmedzované volanie sa zodpovie kódom chyby `RequestLimitExceeded` alebo `Throttling`.
* ARN prostriedkov IAM v politike vyššie, okrem `security-group/*`.

## Obmedzenia

* Bezpečnostné skupiny sú **stavové**: spojenie, ktoré sa už sleduje, môže pokračovať, kým nezostane nečinné, a DENIS ho nevie ukončiť.
* Inštancia s viac rozhraniami, než región uvádza v jednom výpise, sa číta po stránkach, najviac 20.
* Inštancia s bezpečnostnou skupinou na rozhranie si po výmene nechá jednu skupinu na rozhranie (vymenenú skupinu, na každom rozhraní).
* Inštancie za load balancerom alebo bránou NAT sa nachádzajú podľa vlastnej súkromnej adresy, nie podľa adresy, ktorú vidí klient.

## Prihlasovacie údaje

Dlhodobé id prístupového kľúča IAM (obyčajná konfigurácia) a secret access key (`nac.aws.secret_access_key`), podpisované AWS Signature Version 4. Prevzatá rola bola zvážená a zamietnutá: len by presunula dlhodobé tajomstvo o krok ďalej. Tajomstvo sa nikdy nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej a nič sa im nemení: tá istá výmena každého rozhrania podľa id inštancie, tie isté volania (žiadne tagy, žiadne hľadanie podľa adresy), to isté obnovenie pôvodných skupín každého rozhrania. Jeden rozdiel v zázname: pôvodné skupiny rozhrania sa teraz zapisujú do údajov záznamu na vrátenie, pred prvou zmenou, a už nie do jeho cieľa; záznam vytvorený staršou verziou ich drží v cieli a stále sa uvoľní. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Záznamy nových akcií sa uvoľňujú cez zoznam akcií.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Id izolačnej bezpečnostnej skupiny (voliteľné)**: Bezpečnostná skupina, ktorú ste vytvorili na blokovanie hostiteľa: úplne bez pravidiel, prichádzajúcich aj odchádzajúcich (odstráňte aj predvolené odchádzajúce pravidlo povoľujúce všetko), takže inštancia, ktorej rozhrania nesú len túto skupinu, nemôže posielať ani prijímať nové spojenia. DENIS len vymení skupiny rozhraní a vráti staré a nikdy v nej nevytvára ani neupravuje pravidlo. Ak ho necháte prázdne, blokovanie hostiteľa je vypnuté.

## 4.5.0: kontroly a uvoľnenia

* **Región a prístupový kľúč sa zaznamenávajú** v zázname akcie (`region`, `access_key_id`). Jej uvoľnenie a
  spätné čítanie sa podpisujú pre región, v ktorom akcia vznikla, aj keď sa región konektora zmenil. Na rozhrania
  sa pýta podľa id: EC2 potom povie, či niektoré neexistuje. Kým konektor používa prístupový kľúč, s ktorým
  akcia vznikla, rozhranie, ktoré neexistuje, je preč (ukončená inštancia), ako predtým; s iným kľúčom (možno
  iný účet) to DENIS nevie povedať, takže kontrola zostáva *neznáme* a uvoľnenie je odmietnuté s vetou, ktorá
  hovorí prečo („put the old access key back, or check the interface and Resolve the action by hand“). Akcia vytvorená
  pred 4.5.0 používa dnešný región a kľúč, ako predtým.
* **„V platnosti“ sa týka skupín.** Rozhranie, ktoré stále nesie len skupinu DENIS, je izolované, či na ňom tagy DENIS
  sú alebo nie: tagy odstránené upratovacím skriptom nechávajú akciu aktívnu s oznámením („DENIS's tags were
  removed ... the block is still in force“) a uvoľnenie vráti staré skupiny podľa záznamu. Keď niektoré rozhrania
  dostali svoje skupiny späť, kým iné stále nesú skupinu DENIS, alebo keď bolo k inštancii po blokovaní pripojené
  rozhranie bez skupiny DENIS, akcia tiež zostáva aktívna s oznámením. Až keď žiadne zaznamenané rozhranie skupinu
  nenesie, akcia sa zaznamená ako odstránená inde.
* **Vrátenie hneď po odmietnutom kroku** (odmietnutý tag, odmietnuté druhé rozhranie) číta, kým neuvidí vlastnú výmenu
  DENIS, a vráti staré skupiny aj vtedy, keď odpoveď EC2 ešte mešká.
* **Stará cesta odmieta** inštanciu, ktorej niektoré rozhranie nesie karanténnu alebo izolačnú skupinu alebo tag DENIS
  z inej akcie: jej uvoľnenie by inak vrátilo skupinu tej akcie.

## 4.6.2: že je rozhranie preč, dokazuje len „not found“ od EC2

Zdokumentované z kódu. Úspešná odpoveď, ktorá neuvádza zaznamenané rozhranie (prázdna alebo skrátená odpoveď, iný
tvar), znamená „nevie určiť“; že je preč, dokazuje len `InvalidNetworkInterfaceID.NotFound` od EC2, opýtaného tam, kde akcia vznikla.
Odpoveď bez množiny rozhraní je chyba, nikdy prázdny zoznam. Akcia zaznamenáva aj koncový bod, cez ktorý vznikla;
keď konektor používa iný, „not found“ tiež znamená „nevie určiť“.

## 4.10.1: chyby brány a uvoľnenia

Zdokumentované podľa kódu.

* Chyba bez chybového kódu EC2 (`502` alebo `504` od brány) necháva výsledok zmeny otvorený: akcia nie je potvrdená a
  dá sa uvoľniť. Predtým sa zaznamenala ako odmietnutá.
* Uvoľnenie skúsi každé rozhranie inštancie. Rozhranie, ktoré sa nedá vrátiť (jeho skoršia bezpečnostná skupina bola
  zmazaná, kľúč nesmie odstraňovať tagy), nechá akciu otvorenú a pomenuje sa; ostatné sa vrátia.

<!-- source-sha256: 2be8184a0450821c892b0a3eace237a37cbd423371ab55a564a77f85692d0f4d -->
