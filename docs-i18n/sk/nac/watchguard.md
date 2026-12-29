# Vynucovanie: WatchGuard Firebox

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/watchguard.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa zverejnenej dokumentácie API od WatchGuard a skontrolované proti simulovanému koncovému bodu WatchGuard Cloud vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému účtu ani Fireboxu. Nič z toho nie je uvedené ako validované na hardvéri. Na Fireboxe potrebuje **Fireware v12.5.3 alebo novší**.

Laboratórne použitie: blokovanie (akcia spred 4.1 a jediná akcia tohto konektora) je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Keďže je to akcia druhu spred 4.1, druhý prepínač pre nové akcie netreba. Jej uvoľnenie funguje vždy.

Okrem vlastných odmietnutí tohto konektora prechádza každá akcia cez neho spoločnými ochranami DENIS, a to skôr, než sa čokoľvek odošle: lokálna slučka, nešpecifikované, všesmerové a multicastové adresy, samotný DENIS, brána a adresa v otvorenom upozornení `arp_conflict` sú odmietnuté a zoznam, ktorý DENIS nedokáže prečítať, akciu odmietne.

## Čo ktorá akcia robí a čo nerobí

| Akcia | Čo DENIS robí | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (`blocked_sites`) | Pridá jednu IPv4 adresu do natívneho zoznamu **Blocked Sites** Fireboxu cez WatchGuard Cloud (`POST .../exceptions/blockedsite`, typ adresy `ipv4_host`, akcia `block`, pre jedno nakonfigurované zariadenie), prečíta zoznam späť a po skončení akcie položku odstráni (`DELETE`). | **Len IPv4**: WatchGuard nedokumentuje žiadny typ adresy IPv6 pre blokovanú lokalitu a MAC adresa alebo meno hostiteľa sú odmietnuté. Nikdy nevytvára rozsah ani sieť. Nezatvára už otvorené spojenie: WatchGuard na to nedokumentuje žiadne volanie. |
| Zablokovať spojenie | **Nepodporované.** Blocked Sites funguje len po adresách a DENIS na tomto zariadení nepoužíva žiadne rozhranie pravidiel. Zobrazuje sa sivé s týmto dôvodom. | |
| Karanténa | **Nepodporovaná.** WatchGuard cez rozhranie, ktoré DENIS používa, neponúka skupinu, na ktorú by sa administrátor mohol odkázať. | |
| Vypnúť port | **Nepodporované.** Firewall nemá prístupový port, ktorý by DENIS mohol vypnúť. | |
| Ukončiť relácie | **Nepodporované.** Tento konektor nedáva DENIS žiadny spôsob, ako ukončiť relácie. | |

Blocked Sites zahadzuje priamo Firebox: na rozdiel od ostatných firewallových konektorov netreba najprv vytvoriť žiadnu politiku ani skupinu adries.

## Model WatchGuard Policy Manager a čo tu znamená „uložené“

Firebox sa dá spravovať z **WatchGuard Cloud**, lokálne cez **Policy Manager z WatchGuard System Manager** (konfigurácia sa upravuje ako kópia a **ukladá do Fireboxu**) alebo z jeho vlastného webového rozhrania. **DENIS komunikuje len s Firebox Management API cloudu WatchGuard, nikdy s Fireboxom.** To má dva dôsledky a plán hovorí oba:

* **Blokovanie je „vyžiadané“, kým WatchGuard Cloud neukáže, že sa dostalo na Firebox (4.6.1, čítanie nasadení od 4.6.2).** WatchGuard dokumentuje, že zmena uložená vo WatchGuard Cloud sa na Firebox dostáva cez **nasadenie** a že každé nasadenie zanecháva pre každé zariadenie záznam o transakcii so stavom (**zdokumentované**, na zariadení neoverené). Po zápise DENIS prečíta zoznam Blocked Sites späť a potom záznamy nasadení tohto Fireboxu (`GET /v1/commands/<account>/transactions/?device=<device>&tx_type=deployment`, len čítanie). Akcia je `enforced` len vtedy, keď je položka na zozname **a** po vytvorení položky začalo nasadenie tohto Fireboxu so stavom `complete`, dátumom potvrdenia a nie staged (najmenej jednu sekundu po vlastnom čase `created` položky od WatchGuard, lebo časy sú v celých sekundách; keď ho odpoveď nemá, čas zápisu DENIS plus dve minúty pre rozdiel hodín). Dovtedy je `unconfirmed` (*Nepotvrdené*) s „Requested: … WatchGuard Cloud shows no completed deployment to the Firebox since the entry was made …“, alebo, keď sa záznamy nasadení nedajú prečítať, „… DENIS could not read the deployments …“. **Skontrolovať teraz** a hodinová kontrola ju potvrdia, keď tam nasadenie je. **DENIS sám nikdy nenasadzuje**: nasadenie pošle každú uloženú zmenu Fireboxu, aj zmeny iných ľudí. Konfiguráciu na Firebox nasaďte vo WatchGuard Cloud sami.
* **Uvoľnenie sa nikdy nezadržiava a „uvoľnené“ hovorí len vtedy, keď môže.** Uvoľnenie odstráni položku zo zoznamu hneď (núdzový vypínač, limit ani laboratórne prepínače ho nezadržia). Potvrdí sa len vtedy, keď položka na zozname nie je **a** po tom, ako ju DENIS odstránil, začalo dokončené nasadenie na tento Firebox: podľa vlastného času odpovede WatchGuard Cloudu na odstránenie, ak ho uviedol (4.7.0), inak aspoň dve minúty po ňom podľa hodín DENIS. Uvoľnenie hovorí, od kedy sa nasadenie počíta. Dovtedy uvoľnenie skončí ako `rollback_failed` (stále aktívne; DENIS to sám skúša znova) s dôvodom („… WatchGuard Cloud shows no completed deployment to this Firebox since, so DENIS cannot tell whether the Firebox still blocks the address …“); akcia zostáva otvorená a neskoršie uvoľnenie (po vašom nasadení) ju zavrie bez druhého odstránenia.
* **Položka, ktorá už nie je na zozname, znamená „nevie určiť“, nikdy „preč“ (4.6.2).** Kontrola, ktorá zistí, že položka chýba v zozname WatchGuard Cloudu, nezavrie akciu ako odstránenú inde: Firebox si ju môže nechať do ďalšieho nasadenia. Akcia zostane, ako bola, s „The entry is no longer on WatchGuard Cloud's Blocked Sites list …“; ukončíte ju uvoľnením.
* **Treba potvrdiť na zariadení:** či sa položka zo zoznamu WatchGuard Cloudu dostane na Firebox bez nasadenia a či lokálne spravovaný Firebox (taký, ktorý pre toto API potrebuje zapnuté *global exceptions*) necháva rovnaké záznamy nasadení. Ak sa položka uplatní bez nasadenia, DENIS stále hovorí „vyžiadané“, kým sa neobjaví záznam nasadenia: opatrná strana. Stará cesta *Blokovať…* zo starších verzií si necháva svoju skoršiu odpoveď.
* **Uloženie zo staršej kópie položku odstráni.** Položka Blocked Sites je súčasťou konfigurácie Fireboxu. Ak administrátor otvoril konfiguráciu v Policy Manager pred zápisom DENIS a neskôr ju z tej staršej kópie uloží do Fireboxu, položka je znova preč (a položka, ktorú DENIS odstránil, sa vráti). Keď je položka preč aj zo zoznamu WatchGuard Cloudu, pravidelná kontrola DENIS to povie („nevie určiť“, pozri vyššie); položku sama znova **nezapíše**. (WatchGuard dokumentuje, že položky vytvorené cez toto API sa pri lokálne spravovanom Fireboxe v Policy Manager neobjavujú; či ich také uloženie odstráni, treba potvrdiť na zariadení.) Dohodnite sa s tým, kto Policy Manager používa, že pred úpravou obnoví konfiguráciu z Fireboxu.
* Firebox spravovaný lokálne, ktorý do WatchGuard Cloudu len **hlási**: WatchGuard uvádza, že Blocked Sites API je preň podporované, ale DENIS ho nevidel fungovať **[verify]**. Najprv to vyskúšajte s neškodnou adresou.

## Nastavenie

1. Uistite sa, že Firebox je pripojený a hlási sa do účtu **WatchGuard Cloud** (lokálne spravované Fireboxy sa dajú pridať na viditeľnosť bez odovzdania kontroly nad konfiguráciou).
2. Vo WatchGuard Cloud vytvorte prihlasovacie údaje API: dvojicu **AccessID** a **access password** a **API kľúč** (Account → API Access, alebo ako to dokumentuje váš plán WatchGuard Cloud). Dvojici údajov dajte najmenšiu rolu, ktorá smie spravovať výnimky Blocked Sites toho jedného zariadenia **[verify role names]**.
3. Poznačte si **id účtu** (zobrazené vo vlastnom URL účtu, napríklad `WGC-1-123abc456`) a **id alebo sériové číslo zariadenia** toho jedného Fireboxu (napríklad `FBCL-12345`). Blokovanie vždy uvádza jedno zariadenie: DENIS nikdy nevytvára výnimku pre celý účet.
4. *Sieť → Sieťové prvky* → **WatchGuard** → **Pridať…**: **základná URL** (regionálny koncový bod cloudu, napríklad `https://api.usa.cloud.watchguard.com`), Access ID, access password, API kľúč, id účtu, id zariadenia a IP adresy, ktoré sa nikdy neblokujú (samotný DENIS, brána, vaše adresy na správu).

## Odblokovanie, uvoľnenie a vypršanie

* Uvoľnenie prečíta položky Blocked Sites (celý zoznam a položku, ktorú si DENIS zaznamenal podľa jej id, keď to zoznam nevie povedať), odstráni položku tejto adresy na tomto zariadení a prečíta ich znova (pozri nižšie *Stránkovanie*). Na **ceste akcií** odstraňuje len položku, ktorá nesie značku DENIS (pozri nižšie): položku, ktorú pre tú istú adresu vytvoril administrátor ručne, nikdy neodstráni a DENIS to povie v krokoch.
* Uvoľnenie, ktoré cloud odmietne, necháva akciu aktívnu, označenú a skúša sa znova; nikdy sa nezavrie.
* **Vypršanie** vráti akciu po jej trvaní, nech hovorí núdzový vypínač, hodinový limit aj oba laboratórne prepínače čokoľvek.
* Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)).

## Osirelé položky a značka na položke

Položka vytvorená na ceste akcií má popis `DENIS managed; owner <tag>; action <id>`. Nikdy neobsahuje dôvod, ktorý ste napísali: voľný text sa na zariadenie nezapisuje. `<tag>` je vlastný tag tejto inštalácie, takže DENIS rozozná svoje položky od položiek inej inštalácie DENIS a od vašich. Hodinová kontrola vypisuje položky so značkou tejto inštalácie, ktoré nezodpovedajú žiadnej aktívnej akcii (*osirelé*): ukazujú sa, nikdy sa neodstraňujú automaticky a odstránenie jednej potrebuje vaše potvrdenie. Položky starých ciest nesú `DENIS: <reason>` a zodpovedá za ne ich riadok účtovnej knihy.

## Stránkovanie a čítanie zoznamu do konca (4.7.0)

Odpoveď so zoznamom nesie príznak `more` a, keď je viac, id `start_after` pre ďalšiu stránku (WatchGuard dokumentuje `limit`, `more` a `start_after` na zozname v2; **zdokumentované**, na účte nevidené). DENIS číta 500 položiek na stránku a pokračuje stránku po stránke, najviac 20 stránok (10 000 položiek).

* DENIS hovorí, že adresa **nie je** na zozname, len keď prečítal zoznam do konca (posledná stránka hovorí `more: false`) a každá iná položka jasne súvisí s inou adresou, iným zariadením, iným typom adresy alebo zmazanou položkou. Stránka, ktorej príznak `more` chýba alebo nie je boolean, stránka, ktorá hovorí, že je viac, ale nepovie, kde pokračuje, viac stránok, než DENIS číta, alebo položka bez svojho id, zariadenia, adresy alebo popisu robia odpoveď „nevie určiť“, nikdy „nie je tam“.
* Nové blokovanie je odmietnuté, keď sa zoznam nedá prečítať do konca („… more entries than DENIS reads at once …“ alebo „DENIS could not read WatchGuard Cloud's Blocked Sites list in full …“). Staré cesty odmietajú v rovnakých prípadoch.
* **Uvoľnenie odstráni položku len na aktuálnom dôkaze**: položka tam teraz je, na tomto zariadení, pre túto adresu a nesie vlastnú značku tejto akcie, nech je v zozname kdekoľvek. DENIS číta celý zoznam a, keď to zoznam nevie povedať, položku, ktorú si zaznamenal podľa id (`GET …/exceptions/blockedsite/<id>`, zdokumentované, len čítanie). Položka pre adresu, ktorá nenesie značku DENIS, sa nechá na pokoji, na prvej aj na inej stránke. Od 4.7.0 to platí len pre položku, ktorú DENIS nevytvoril: položka, ktorú si DENIS zaznamenal (podľa jej id), stále pre túto adresu na tomto Fireboxe, ale s upravenou značkou, je zmenená položka DENIS, odchýlka a nikdy „mimo zoznamu“: uvoľnenie nič neodstráni, akcia zostáva otvorená (`rollback_failed`, opakuje sa) a hovorí „The entry DENIS made for this address on this Firebox is still on WatchGuard Cloud's Blocked Sites list, but its description no longer carries DENIS's mark … then release again.“ Kontrola hovorí to isté (nevie určiť). Od 4.7.0 sa položka so značkou tejto akcie odstráni, nech je v zozname kdekoľvek, aj keď bola zaznamenaná položka DENIS zmenená; a uvoľnenie **nikdy nezavrie akciu, kým je na zozname položka so značkou DENIS**, ktorú DENIS neodstraňuje (značka tejto akcie na inej adrese alebo Fireboxe, alebo značka inej akcie DENIS na tejto adrese): nič neodstráni, akcia zostáva otvorená (`rollback_failed`, opakuje sa) a hovorí „An entry with DENIS's mark is still on WatchGuard Cloud's Blocked Sites list, but it is not this action's entry as DENIS made it … Check the entry in WatchGuard Cloud: remove it there if it should go, deploy the configuration to the Firebox, then release again.“ Kontrola hovorí to isté (nevie určiť). Položka, ktorú WatchGuard ukazuje ako zmazanú (`inactive: true`, ako je zdokumentované pre odpoveď na odstránenie), sa počíta ako mimo zoznamu; samotné „not found“ pri čítaní podľa id sa nepočíta.
* Keď to nevie povedať ani zoznam, ani čítanie podľa id, uvoľnenie **nič neodstráni**, akcia zostáva otvorená (`rollback_failed`, opakuje sa) a DENIS povie, čo robiť: „DENIS cannot tell from WatchGuard Cloud's answers whether the entry it made for this address is still on the Blocked Sites list and still DENIS's … Check the entry in WatchGuard Cloud: remove it there if it is DENIS's, deploy the configuration to the Firebox, then release again.“

## Čo DENIS zaznamenáva pri uvoľnení (4.7.0)

Každý krok akcie WatchGuard zaznamenáva okrem svojho znenia aj to, čím bol (vytvorené, odstránené, zistené mimo zoznamu, ponechané na pokoji), id položky a vlastný čas WatchGuard Cloudu z odpovede, o ktorú sa opiera (`Date` odpovede). Neskoršie uvoľnenie číta tieto údaje, nie znenie krokov, takže uvoľnenie funguje aj po aktualizácii, ktorá kroky formuluje inak. Kroky zapísané pred 4.7.0 sa čítajú podľa znenia ako predtým.

* **Od kedy nasadenie potvrdí uvoľnenie.** Keď odpoveď WatchGuard Cloudu na odstránenie (alebo na čítanie, ktoré zistilo, že položka je preč) uviedla vlastný čas, uvoľnenie potvrdí dokončené nasadenie, ktoré začalo v sekunde po ňom alebo neskôr: dvojminútová rezerva netreba, lebo oba časy sú WatchGuard Cloudu (**najlepší odhad**: `Date` jeho odpovedí a čas začiatku jeho nasadení pochádzajú z tých istých hodín). Keď taký čas zaznamenaný nie je, počíta sa vlastný čas odstránenia DENIS plus dve minúty, ako predtým.
* **Ten čas spúšťa len odstránenie, na ktoré WatchGuard odpovedal** (4.7.0). Odstránenie, ktorého odpoveď sa stratila alebo ktoré WatchGuard odmietol, možno neodstránilo nič: nasadenie po ňom a pred ďalším odstránením odišlo s položkou stále na zozname, takže nič nepotvrdzuje. Čas sa začína pri odstránení, na ktoré WatchGuard odpovedal („not found“ sa počíta: položka už bola preč), alebo pri neskoršom čítaní, ktoré zistilo, že položka nie je na zozname.
* Kým také nasadenie nie je, uvoľnenie hovorí, od kedy sa počíta, napríklad „A completed deployment to this Firebox that starts at 2026-11-30 08:21:11 UTC or later confirms the release …“, a zostáva otvorené. Po tomto čase nasaďte konfiguráciu na Firebox vo WatchGuard Cloud a uvoľnite znova.

## Čo je overené

Len proti simulovanému koncovému bodu v `src/nac_watchguard/orch_tests.rs` (a starších testov v `src/nac_watchguard.rs`): staré cesty robia tie isté volania, ten istý popis a ten istý riadok účtovnej knihy ako kód spred 4.1; odmietnutie IPv6, MAC, chránenej adresy a odblokovanie položky, ktorú DENIS nevytvoril; značka cesty akcií a dôvod, ktorý sa nikdy nedostane na zariadenie; adresa, ktorá už je na zozname; zoznam s viacerými stránkami; položka, ktorá nie je od DENIS, ponechaná na pokoji pri uvoľnení, na prvej aj na neskorších stránkach; vlastná položka tejto akcie na druhej stránke odstránená, hoci zaznamenaná položka bola zmenená, a uvoľnenie, ktoré sa nezavrie, kým zostáva položka so značkou DENIS (presunutá na inú adresu alebo značka inej akcie) (4.7.0); odstránenie, ktorého odpoveď sa stratila, nespúšťa čas pre potvrdzujúce nasadenie (4.7.0); vlastná položka DENIS odstránená na neskoršej stránke a, pri zozname, ktorý sa nedá prečítať za prvou stránkou, podľa jej id; zoznam s chýbajúcim alebo nesprávnym príznakom `more`, položka bez id, zariadenia, adresy alebo popisu, alebo viac stránok, než DENIS číta, chápané ako „nevie určiť“ (uvoľnenie potom nič neodstráni a povie, čo robiť); stránkovanie pevných stránok v zdokumentovanom tvare; nasadenie sekundu po odstránení podľa času WatchGuard potvrdzujúce uvoľnenie; uvoľnenie krokov s iným znením a krokov zapísaných pred 4.7.0; položka, ktorá zmizla zo zoznamu, videná ako „nevie určiť“ a znova nezapísaná; blokovanie potvrdené len dokončeným nasadením po položke, uvoľnenie potvrdené len nasadením po odstránení, a obe to hovoria, keď sa nasadenia nedajú prečítať; stratená odpoveď na vytvorenie vyriešená spätným čítaním; odmietnuté vytvorenie, chyba servera s uplatnenou zmenou aj bez nej; uvoľnenie, ktoré cloud odmietne, a jeho opakovanie; vypršanie, ktoré ignoruje núdzový vypínač, limit a oba laboratórne prepínače; osirelé položky vypísané a odstránené len podľa tagu; laboratórne odmietnutia, ktoré neposielajú žiadne požiadavky; každá nepodporovaná akcia odmietnutá bez požiadaviek. **Na žiadnom skutočnom účte WatchGuard Cloud ani Fireboxe neoverené.**

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* Či Firebox, ktorý do WatchGuard Cloudu len hlási (lokálne spravovaný), prijíma toto API voči svojmu účtu.
* Či Firebox položku vytvorenú cez API uplatní hneď, alebo len cez nasadenie (WatchGuard dokumentuje nasadenie; treba potvrdiť na zariadení), a ako dlho to trvá.
* Záznamy nasadení (`commands/<account>/transactions`, `tx_type=deployment`): ich polia, aké id zariadenia nesú a že `complete` s dátumom potvrdenia znamená, že Firebox zmenu uplatnil. Či záznamy prichádzajú po stránkach a v akom poradí a že `inception_time` je v sekundách: DENIS číta stranu po strane (najviac 20) ako pri zozname Blocked Sites, až po záznam, ktorý začal dosť neskoro; keď strana hovorí, že je viac (`more`), ale nie, kde to pokračuje, DENIS povie, že nasadenia nedokázal prečítať (nikdy „žiadne nasadenie“), a čas začiatku viac ako 30 dní po vlastných hodinách DENIS (čas v milisekundách alebo pokazený záznam) robí celú odpoveď nečitateľnou (4.6.2, najlepší odhad pre to, čo WatchGuard Cloud odpovedá).
* Či aj `/oauth/token` potrebuje hlavičku `WatchGuard-API-Key` (DENIS ju posiela aj tam).
* Stránkovanie za prvou stránkou (`start_after`, prečítané z dokumentácie a skontrolované proti pevným stránkam v tvare príkladu WatchGuard), čítanie jednej položky podľa id a čo odpovie pre id, ktoré je preč, že `Date` odpovedí WatchGuard Cloudu a čas začiatku jeho nasadení zdieľajú jedny hodiny, a presné chybové odpovede (DENIS číta stav HTTP a zdokumentované polia, nikdy znenie chyby).
* Či API ukladá a vracia `description` výnimky tak, ako bol napísaný (značka DENIS sa na to spolieha).

## Obmedzenia

* Jeden Firebox na inštanciu konektora.
* Prevádzka, ktorá nikdy neprejde Fireboxom (vnútri jednej prepínanej siete), nie je dotknutá.
* Otvorené spojenie sa nezatvára.

## Prihlasovacie údaje

AccessID (obyčajná konfigurácia), access password (`nac.watchguard.access_password`) a API kľúč (`nac.watchguard.api_key`), oba v šifrovanom úložisku tajomstiev. Získavajú OAuth token z `/oauth/token`; token sa vyžiada pre každú akciu a po jej skončení sa zahodí. Žiadny z nich sa nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia.

## 4.5.0: uvoľnenia a zvyšky

* **Id položky sa zaznamenáva** s krokom, ktorý položku vytvoril; uvoľnenie odstráni presne túto položku (404 na
  odstránenie znamená „už preč“) a od 4.7.0 len po prečítaní, že je stále od DENIS (pozri *Stránkovanie*). Akcie vytvorené
  pred 4.5.0 sa nachádzajú podľa adresy ako predtým.
* **Vlastníctvo je presné**: za položku DENIS na ceste akcií sa počíta len položka, ktorej popis je vlastnou značkou tejto akcie
  (položka inej inštalácie, inej akcie ani starej cesty nie).
* **Zvyšky sa dajú odstrániť**: sú uvedené ako `denis-<tag>-<action>-blockedsite-<address>`, čo spoločné
  odstránenie na stránke Stav prijíma.

<!-- source-sha256: 6c4bd8b7194487fa80153e27bef4ab388327d3d398628641c847552205fc2db2 -->
