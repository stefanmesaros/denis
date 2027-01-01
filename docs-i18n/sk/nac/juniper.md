# Vynucovanie: Juniper SRX

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/juniper.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa dokumentácie NETCONF a Junos XML API spoločnosti Juniper a skontrolované proti simulovanému SRX vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému SRX. Nič z toho nie je uvedené ako validované na hardvéri.

Laboratórne použitie: blokovanie hostiteľa (množina adries) je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Akcie nové vo verzii 4.1 (blokovanie toku, karanténa, ukončenie relácií) navyše potrebujú *Povoliť experimentálne akcie (laboratórne použitie)*. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre adresy na chránenom zozname tohto konektora, pre adresu v otvorenom upozornení `arp_conflict` (ak administrátor nezaškrtne políčko, že to prijíma) a pre každú adresu, ktorá patrí samotnému SRX, a to skôr, než sa čokoľvek odošle. Uvoľnenie sa z týchto dôvodov nikdy neodmietne.

DENIS so SRX komunikuje cez **NETCONF cez SSH**, programom `ssh` samotného hostiteľa (a `sshpass` pre heslo alebo chránený kľúč): sám SSH neimplementuje. Oba programy musia byť v systémovom priečinku a oni aj ich priečinok musia patriť používateľovi root bez práva zápisu pre kohokoľvek iného (4.10.1); `sshpass` z Homebrew na macOS sa preto odmietne. Od 4.10.1 platia iba nastavenia konektora: DENIS nečíta konfiguračné súbory `ssh` hostiteľa ani používateľa služby a neponúka žiadny kľúč zo SSH agenta. Na Junos neexistuje REST API, ktoré by bolo rovnako univerzálne.

## Čo DENIS dokáže na SRX

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (množina adries) | Jeden objekt adresy `denis-<tag>-<id>` (adresa zariadenia, `/32`) v globálnom adresári, pridaný do množiny adries, ktorú ste vytvorili na blokovanie. Potom ukončí otvorené relácie zariadenia, nech ich je koľkokoľvek. Keď to SRX odmietne alebo je preň nedosiahnuteľné, blokovanie zostáva v platnosti a dá sa uvoľniť, ale je „Nepotvrdené“ a povie prečo. | Nikdy nevytvára ani neupravuje politiku, ktorá množinu používa. Adresa, ktorá už je v množine pod iným menom, je odmietnutá: DENIS nikdy nepreberá položku, ktorú nevytvoril. |
| **Karanténa** (karanténna množina adries) | To isté, do druhej množiny adries, ktorú ste vytvorili na karanténu. | Nikdy nevytvára povoľujúcu politiku a nikdy neupravuje vaše politiky. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné politiky pre túto množinu (DHCP, DNS, NTP, nápravný server). DENIS ich nekontroluje. |
| **Zablokovať tok** (zakazujúce pravidlo) | Jedna bezpečnostná politika `denis-<tag>-<id>` (`then deny`, zaznamenávaná) pre presne jeden zdroj, cieľ, protokol a port, **na prvom mieste v zozname politík dvojice zón**, cez ktorú sa dve adresy dosahujú, plus dva objekty adries jediných hostiteľov a pri porte jedna vlastná aplikácia, všetko pomenované podľa nej. Tok v oboch smeroch sú dve politiky v dvoch dvojiciach zón. | Len s prepínačom *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* pre danú inštanciu. Len zakazujúce: žiadna cesta v kóde nevytvára povoľujúcu politiku ani politiku reject. Pre adresu nikdy `any`. Nikdy globálna politika (pozri nižšie). Už otvorené relácie pokračujú, kým neskončia alebo nebudú zrušené: politika zastaví nové. |
| **Ukončiť relácie** (zrušenie relácií) | `clear security flow session source-prefix <ip>/32` a `destination-prefix <ip>/32`, po tom, čo boli relácie adresy spočítané (najviac 2000). | Nedá sa vrátiť. Zariadenie môže hneď otvoriť nové relácie. Ak sa počet nedá prečítať alebo je nad 2000, DENIS neukončí žiadnu. |
| Vypnúť port | Nedostupné: SRX nemá prístupový port, ktorý by DENIS mohol vypnúť. (Switche EX sú iný konektor.) | |

Každý objekt, ktorý DENIS vytvorí, nesie vo svojom `description` text `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`. Text, ktorý ste napísali ako dôvod, sa na SRX nikdy neposiela. DENIS maže len objekty, ktoré nesú jeho vlastný tag vlastníka. Objektu s menom v štýle DENIS, ktorý tag nenesie, sa nikdy nedotkne a akcia je odmietnutá.

## Commit je súčasťou akcie

Junos drží vedľa bežiacej konfigurácie **kandidátsku** konfiguráciu a **commit** zverejní celého kandidáta. DENIS to berie ako súčasť akcie a zaznamenáva každý krok:

1. Kandidáta **zamkne** a **porovná** s bežiacou konfiguráciou. Ak v ňom má niekto iný nepotvrdené zmeny, DENIS odmietne a nič nezmení: commit by zverejnil jeho nedokončenú prácu. Týchto zmien sa nedotkne ani ich nezahodí.
2. **Upraví** kandidáta a **skontroluje** výsledok (`commit check`), takže zmenu, ktorú by SRX odmietol, odmietne bez toho, aby sa čokoľvek potvrdilo. Zlyhanie po úprave necháva kandidáta, ako bol (`discard-changes`, aj z druhej relácie, keď sa prvá stratila, a len vtedy, keď rozdiel spomína vlastné mená DENIS).
3. Zmena, ktorá niečo **pridáva** (člen množiny, politika), sa potvrdzuje cez **`commit confirmed 2`**: ak ju DENIS nepotvrdí, SRX zmenu po dvoch minútach sám vezme späť. Ak teda DENIS spadne, stratí reláciu alebo zistí, že bežiaca konfigurácia nie je podľa plánu, zlá politika nezostane.
4. DENIS prečíta **bežiacu** konfiguráciu späť (politika tam je, prvá vo svojej dvojici, podľa plánu) a až potom pošle **potvrdzujúci commit**, zaznamenaný ako krok *confirm the commit*. Spätné čítanie akcie počíta zmenu za platnú len vtedy, keď tento krok skončil. Odmietnuté alebo stratené potvrdenie necháva akciu *nepotvrdenú* (alebo *čiastočne použitú*, keď sa nedá potvrdiť ani upratanie), aktívnu a viditeľnú, a SRX zmenu vezme späť.
5. Zmena, ktorá niečo **odstraňuje**, je obyčajný commit: odobratie blokovania nikoho nemôže vymknúť. Pod zámkom DENIS prečíta bežiacu konfiguráciu znova; keď to nie je tá, z ktorej sa odstránenie pripravilo, nič sa neodstráni a akcia povie, aby ste to skúsili znova (4.10.1).
6. Zámok sa vždy uvoľní.

DENIS nepoužíva potvrdenie commitu ako vlastné vrátenie: to, čo vytvoril, odstraňuje podľa mena a tagu vlastníka.

## Ako blokovanie toku nájde svoje zóny

Bezpečnostná politika patrí dvojici zón. DENIS nikdy nezapíše politiku, ktorú k niektorej nevie priradiť. Pre každú adresu hľadá **priamo pripojenú sieť** (najšpecifickejšiu) medzi adresami rozhraní SRX a vezme **zónu** tohto rozhrania. Ak adresa nie je v pripojenej sieti, opýta sa smerovacej tabuľky (`get-route-information`) na rozhranie, cez ktoré trasa odchádza. Ak to nevie určiť, rozhranie nie je v žiadnej zóne alebo sú obe adresy za tým istým rozhraním, odmietne a povie prečo. Odmietnutie je normálna odpoveď, nie chyba.

**Prečo nikdy globálna politika.** Junos vyhodnocuje najprv politiky dvojice zón a **globálne** politiky až po nich. Zakázanie v globálnej politike by nezastavilo prevádzku, ktorú politika dvojice zón povoľuje, takže by vyzeralo ako blokovanie a nezastavilo by nič. DENIS namiesto toho odmietne tok, ktorého zóny nevie určiť.

## Nastavenie

1. **Blokovacia množina.** V `security address-book global` vytvorte **address-set** pre blokovania DENIS a **zakazujúcu politiku** (alebo reject), ktorá ju používa, vysoko v zozname politík. DENIS túto politiku nikdy nevytvára ani neupravuje. Junos neuchová množinu adries bez člena, preto do nej vložte jednu zástupnú adresu (napríklad `192.0.2.255/32`, dokumentačnú adresu, ktorá sa nikdy nesmeruje). DENIS odmietne množinu, ktorá nemá člena, a nikdy z nej nevyberie posledného člena.
2. **Karanténna množina (voliteľná).** Rovnako vytvorte druhú množinu adries, znova so zástupnou adresou, a **vlastné politiky** pre ňu: povoľte, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zakážte. DENIS ich nikdy nevytvára. Jej meno zadajte do *Quarantine address-set name*. Ak ho necháte prázdne, karanténa je vypnutá.
3. **Účet.** Vytvorte pre DENIS používateľa s triedou prihlásenia, ktorá smie používať NETCONF cez SSH (`set system services netconf ssh`; DENIS používa subsystém NETCONF na porte 830, alebo na porte SSH, ak sa NETCONF poskytuje tam). Dajte mu len to, čo potrebuje: konfiguračný prístup k `security address-book`, `security policies` a `applications` (blokovanie tokov), oprávnenie `commit`, `view` na rozhrania, zóny a trasy a prevádzkové príkazy `show security flow session` a `clear security flow session`. Kľúč alebo heslo (*SSH heslo*; pri chránenom kľúči prístupová fráza). Hostiteľ, na ktorom DENIS beží, potrebuje `ssh` a pre heslo alebo chránený kľúč `sshpass`.
4. **Kľúč hostiteľa.** Vložte kľúč hostiteľa SRX do súboru `known_hosts`, ktorý proces DENIS vie prečítať, a zadajte jeho cestu. DENIS nikdy nedôveruje neznámemu kľúču pri prvom použití. Overovanie vypnite len pri laboratórnom zariadení.
5. *Sieť → Sieťové prvky* → **Juniper SRX** → **Pridať…**: adresa, port, používateľ, overovanie, tajomstvá, meno blokovacej množiny adries, *Tieto IPv4 adresy nikdy neblokovať* (samotný DENIS, brána, SRX) a voliteľne karanténna množina.
6. **Blokovanie tokov:** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS na tomto SRX zapisuje politiky. Predvolene je vypnuté a kým je vypnuté, DENIS žiadnu politiku nevytvorí; politika, ktorú vytvoril predtým, sa pri uvoľnení jej akcie stále odstráni. Jeho zmena vyžaduje vaše heslo. Nesprávna zakazujúca politika môže odrezať prevádzku; potvrdenie commitu ju vezme späť, ak ju DENIS nevie potvrdiť.

## Čo je overené

Len proti simulovanému serveru SRX v `src/nac_juniper/tests.rs` (kandidátska a bežiaca konfigurácia ako stromy XML, upravované tými istými požiadavkami, ktoré posiela DENIS; potvrdený commit, ktorý sa vezme späť, ak nie je potvrdený; priechod CLI): vytvorenie, nájdenie podľa mena, umiestnenie na prvé miesto a zmazanie politiky, adries a aplikácie v oboch smeroch; presun do karantény a obnovenie; odmietnutia členov (chýbajúca množina, prázdna množina, posledný člen, adresa, ktorá už v množine je); ukončenie relácií podľa prefixu; celý model commitu (znečistený kandidát, odmietnutý zámok, odmietnutá kontrola, odmietnutý commit, odmietnuté alebo stratené potvrdenie, stratená odpoveď na úpravu alebo commit, zariadenie, ktoré neodpovie načas); odmietnutia pri voliteľnom povolení a laboratórnom prepínači; osirelé objekty nájdené podľa tagu vlastníka a odstránené len vtedy, keď ho nesú; a to, že staré cesty stále robia tie isté volania. **Na žiadnom skutočnom SRX neoverené.**

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `<commit-configuration>` s `<confirmed/>` a `<confirm-timeout>` (minúty), `<check/>` a `<log>` funguje cez NETCONF a nepotvrdený `commit confirmed` zariadenie samo vezme späť.
* `<get-configuration compare="rollback" rollback="0" format="text"/>` odpovie prázdnym výstupom, keď sa kandidát rovná bežiacej konfigurácii. Keď sa to nedá opýtať, DENIS odmietne.
* Globálny adresár je `<address-book><name>global</name>...` (jedna úroveň). Kód, ktorý bol v DENIS pred 4.1, zapisuje prvok dvakrát a nikdy nebežal na skutočnom SRX: staré cesty to stále robia, DENIS číta obe podoby a nové akcie zapisujú jednu úroveň. **Ak váš SRX odpovedá na staré cesty chybou, toto je prvé miesto, kam sa pozrieť.**
* Adresa prijíma `description` a `ip-prefix`; vlastná `application` prijíma `protocol` a `destination-port` (aj rozsah ako `5000-5010`); preddefinované aplikácie `junos-tcp-any`, `junos-udp-any` a `junos-icmp-all` existujú.
* `<policy insert="first">` dá politiku na prvé miesto v zozname dvojice zón a `then { deny; log { session-init; } }` sa prijme.
* Množinu bez člena Junos pri commite odmietne.
* `<get-route-information><destination>` odpovie rozhraním vo `via`.
* `clear security flow session source-prefix <ip>/32` (a `destination-prefix`) ukončí relácie len tejto adresy, `show security flow session ... summary` vypíše `Total sessions: N` a priechod `<command format="text">` spustí oboje. Staré cesty používajú iný príkaz (`destination-address`), ktorý tiež nikdy nebol potvrdený, a zostali, ako boli.
* Politiky platia len pre nové relácie; otvorené relácie pokračujú, kým nie sú zrušené (pokiaľ nie je zapnutý `policy-rematch`).
* Čas commitu na SRX môže byť dlhý: DENIS čaká na commit najviac 180 sekúnd a potom necháva akciu *nepotvrdenú*.

## Obmedzenia

* Len IPv4 (flow-based preposielanie IPv6 je na SRX samostatné nastavenie).
* Upravuje sa len **globálny** adresár.
* Prevádzka medzi dvoma zariadeniami v tej istej podsieti neprechádza firewallom a žiadna politika na ňom ju nezastaví.
* Politika sa umiestňuje len na prvé miesto dvojice zón. Iná kotva sa neponúka.
* Kandidát je zdieľaný: kým DENIS drží zámok, nikto iný nemôže urobiť commit, a drží ho po dobu zmeny (sekundy až minútu či dve pri pomalom commite). Commit robí aj uvoľnenie. Dialóg Reagovať, plán aj uvoľnenie to hovoria (4.11.0).
* V klastri šasi ide commit na celý klaster; DENIS sa na uzly nepozerá.
* NAT: Junos porovnáva politiky po statickom a cieľovom NAT a pred zdrojovým NAT.

## Prihlasovacie údaje

Heslo SSH (`nac.juniper.password`) a prístupová fráza kľúča (`nac.juniper.key_passphrase`) sa ukladajú len do šifrovaného úložiska tajomstiev a odovzdávajú sa podriadenému procesu `ssh` v jeho prostredí, nikdy v argumentoch, účtovnej knihe, auditnom zázname ani oznámení. Súkromný kľúč je cesta k súboru, ktorý DENIS musí vedieť čítať.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej a nič sa im nemení: tá istá blokovacia množina adries, tie isté objekty adries (`denis-block-<ip>`), ten istý obyčajný commit, tie isté riadky účtovnej knihy. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Záznamy nových akcií sa uvoľňujú cez zoznam akcií.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Názov karanténnej množiny adries (voliteľné)**: Množina adries, ktorú ste vytvorili pre karanténu v globálnom adresári. DENIS do nej presunie jednu adresu a späť, a nič iné: o tom, kam množina dosiahne, rozhodujú vaše vlastné bezpečnostné politiky na SRX. DENIS nikdy nevytvára povoľujúcu politiku. Ak ho necháte prázdny, karanténa je vypnutá.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže na tomto SRX pre každé blokovanie toku vytvoriť jednu zakazujúcu bezpečnostnú politiku, prvú v zozname politík dvojice zón, s menom denis-... a označenú DENIS managed, potvrdiť ju commitom s automatickým vrátením, ktoré zruší, keď bežiaca konfigurácia politiku ukáže, a po skončení akcie ju znova zmazať. Povoľujúcu politiku nikdy nevytvára. Nesprávna zakazujúca politika môže odrezať prevádzku.

## 4.5.0: kandidát a poradie politík

* **Vlastný zvyšok DENIS v kandidátovi** (zastavenie medzi úpravou a commitom) sa odstráni na začiatku ďalšej zmeny,
  keď každý zmenený riadok pomenúva objekty tejto inštalácie, a povie sa to v kroku; čokoľvek iné v kandidátovi sa stále
  odmieta. Upratanie po stratenej relácii si zámok vypýta niekoľkokrát, kým to vzdá.
* Za „politiky DENIS pred touto“ sa počítajú len vlastné zakazujúce politiky tejto inštalácie (meno, značka a akcia).

## 4.6.2: premenovaná množina adries a upravený popis

Zdokumentované z kódu; na SRX nevyskúšané.

* Odpoveď `get-config` bez prvku konfigurácie je chyba, nikdy prázdna konfigurácia.
* Množina adries, ktorá sa nenájde pod svojím menom, kým objekt adresy DENIS tam stále je, znamená „nevie určiť“: uvoľnenie
  nič neodstráni a zostane otvorené.
* Pravidelná kontrola teraz rozlišuje zmeneného člena od odstráneného: meno DENIS v množine s inou adresou alebo upraveným
  popisom je odchýlka, preč je len vtedy, keď meno v množine nie je.
* Uvoľnenie sa už neodmieta natrvalo, keď bol upravený popis objektu adresy DENIS: meno sa vyberie
  z množiny (blokovanie), objekt sa ponechá na mieste a uvedie sa ako ponechaný. Od 4.10.1 to isté platí, keď tento objekt používa iná množina
  adries alebo vaša politika: Junos by odmietol jeho zmazanie a s ním celé uvoľnenie.
* To isté pri blokovaní toku: zakazujúca politika s menom akcie, ktorej popis bol upravený, patrí stále DENIS, keď je
  zložená len z vlastných objektov adries akcie, a uvoľnenie ju odstráni; adresa alebo aplikácia, ktorej popis
  bol upravený, sa ponechá na mieste a uvedie ako ponechaná a už nezadržiava spätné čítanie. Politika s týmto menom zložená
  z iných objektov sa stále odmieta.
* Odpoveď, ktorá má konfiguráciu, ale vynechá jej bezpečnostnú časť (globálny adresár), o množine nič nehovorí:
  uvoľnenie nič neodstráni a zostane otvorené, kontrola ukáže, že to nevie určiť. Odpoveď, ktorá má bezpečnostnú časť,
  ale žiadny globálny adresár (jeho posledná adresa bola na SRX zmazaná), nedrží nič od DENIS: uvoľnenie nemá čo
  odstrániť a je uvoľnené (4.6.2; najlepší odhad pre to, čo Junos vtedy odpovie, treba prečítať na laboratórnom SRX).
* Uvoľnenie riadka starej cesty (vytvoreného pred cestou akcií) sa potvrdí len z odpovede, ktorá obsahuje adresár,
  a množina, ktorá sa nenájde, kým jej objekt adresy `denis-block-...` tam stále je, znamená „nevie určiť“, nikdy uvoľnené.

## 4.10.1: zmenená politika toku

* **Politika toku presunutá pod inú, deaktivovaná alebo upravená, alebo zmazaný jeden z dvoch smerov, je odchýlka:**
  akcia zostane otvorená s oznámením. Ako preč sa zavrie iba vtedy, keď v bežiacej konfigurácii už nie je ani jedna z
  politík. Odpoveď bez časti security znamená „nevie určiť“.
* **Deaktivovaná časť konfigurácie neplatí.** Keď sa politika, adresa alebo množina adries DENIS na SRX deaktivovala,
  pravidelná kontrola ukáže odchýlku a nové blokovanie do deaktivovanej množiny sa odmietne. Uvoľnenie stále odstráni,
  čo tam je. To, že Junos takú časť vo svojej odpovedi označí, je zdokumentované, nie overené na skutočnom SRX.
* **Premenovaný objekt sa nájde podľa značky DENIS.** Keď sa adresa alebo politika, ktorú vytvoril DENIS, premenovala,
  kontrola ukáže odchýlku a uvoľnenie ju odstráni pod menom, ktoré má teraz.
* **Kontrola počas času na potvrdenie nič nepotvrdzuje.** Keď DENIS nevie, či jeho potvrdzujúci commit dorazil, SRX
  môže zmenu ešte vziať späť; kým ten čas neuplynie, kontrola odpovedá „nevie určiť“.

<!-- source-sha256: c16a8c8c89ff6e0cba332541eef4647b10b5b5dc05d2a42891afdf89f788ce41 -->
