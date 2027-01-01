# Vynucovanie: Cisco Adaptive Security Appliance (ASA)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/asa.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa zverejnenej referencie príkazov ASA od Cisco a skontrolované proti skriptovanému simulovanému ASA vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému ASA. Správanie výrobcu, ktoré je stále neoverené, je uvedené nižšie v časti *Overené a neoverené*.

Laboratórne použitie: každá akcia tohto konektora je povolená len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* aj *Povoliť experimentálne akcie (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Tento konektor je nový vo verzii 4.1 a nemá staršie tlačidlo blokovania. Všetko prechádza dialógom Reagovať: plán, ktorý si prečítate, potvrdenie, časový limit (predvolene jedna hodina) a uvoľnenie, ktoré DENIS urobí aj sám, keď čas uplynie.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre DNS a adresárové servery, pre všetko v *protected networks* konektora a v *Tieto IP adresy nikdy neblokovať*, pre adresu, cez ktorú sa dostávate ku konzole, a pre každú adresu samotného ASA (jeho rozhrania, rozhranie na správu a standby adresu failover páru, ktoré DENIS zakaždým číta z ASA).

## Čo DENIS dokáže na ASA

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (skupina objektov) | Jeden sieťový objekt `denis-<tag>-<id>` (`host <address>`, jeho popis začína značkou `DENIS managed; owner <tag>; action <id>; ...`), pridaný cez `network-object object` do `object-group network`, ktorú ste vytvorili na blokovanie. | Nevytvára prístupové pravidlo, vďaka ktorému by skupina niečo blokovala: to robí **vaše vlastné prístupové pravidlo**, ktoré na skupinu odkazuje. Neukončuje otvorené spojenia (použite *Ukončiť relácie*). |
| **Karanténa** (skupina objektov) | Ten istý sieťový objekt, pridaný do druhej `object-group network`, ktorú ste vytvorili na karanténu. | Nevytvára **vôbec žiadny riadok prístupového zoznamu** a nikdy povoľujúci. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné prístupové pravidlá. |
| **Zablokovať tok** (zakazujúci riadok) | Dva sieťové objekty (`denis-<tag>-<id>-src` a `-dst`) a navrchu prístupového zoznamu, ktorý uvediete, jeden remark `DENIS managed denis-<tag>-<id>` a jeden riadok `extended deny`, ktorý odkazuje na oba objekty, pre jedného zdrojového a jedného cieľového hostiteľa, protokol a port. Pri oboch smeroch druhý remark a riadok `denis-<tag>-<id>-r`. | Nikdy nezapisuje povoľujúci riadok, sieť ani `any`, ani riadok pre vlastné adresy ASA. Len so zaškrtnutým *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle*. |
| **Ukončiť relácie** (clear conn) | `clear conn address <address>` pre jednu IPv4 adresu, po spočítaní, že pre ňu nie je otvorených viac ako 2000 spojení. | Nedá sa vrátiť a zariadenie môže hneď otvoriť nové spojenia. Nikdy `clear conn all`, nikdy adresa samotného ASA. |
| Vypnúť port | Na firewalle nie je možné. | |

Každý objekt, ktorý DENIS vytvorí, nesie značku vo svojom popise (a v remarku riadka), takže odstránenie je presné: DENIS odstraňuje len to, čo nesie jeho vlastnú značku, podľa mena, a objektu s tagom inej inštalácie sa nikdy nedotkne. Text, ktorý ste napísali (dôvod), sa na ASA nikdy nezapisuje: značka obsahuje len vlastný tag DENIS, číslo akcie, vaše prihlasovacie meno a plánovaný čas konca.

## Žiadny commit, žiadny časovač na vrátenie: čo to znamená

ASA nemá kandidátsku konfiguráciu. **Každý príkaz začne platiť v bežiacej konfigurácii v okamihu, keď ho ASA prijme**, a neexistuje zámok ani časovač, ktorý by ho vrátil. DENIS preto:

* zaznamenáva **každý príkaz** ako krok akcie (môžete si ich prečítať v podrobnostiach akcie);
* zapisuje **najprv značku** (popis objektu pred jeho adresou), takže objekt, ktorý bol vytvorený len spolovice, je stále rozpoznateľne od DENIS a znova sa odstráni;
* vracia prijaté kroky, keď je neskorší krok odmietnutý, a ak sa to nedá, nechá akciu aktívnu a označenú ako čiastočnú, aby ju dokončilo uvoľnenie (alebo ďalší automatický pokus);
* potom konfiguráciu prečíta späť: člena skupiny a objekt pri akcii s členstvom a pri blokovaní toku **polohu riadkov v prístupovom zozname** (prvé riadky zoznamu musia byť vlastný remark a riadok DENIS, nad nimi nič okrem iných riadkov DENIS). Riadok, ktorý nepristál navrchu, sa znova odstráni a akcia zlyhá. **Počty zásahov sa nikdy nepoužívajú ako dôkaz.**

### `write memory`

DENIS predvolene `write memory` **nespúšťa**. Jeho zmeny žijú len v bežiacej konfigurácii, takže reload ASA ich
odstráni, čo sa hodí k akcii, ktorá sa skončí sama. `write memory` uloží každú neuloženú zmenu na ASA, vrátane zmien,
ktoré iní administrátori nedokončili, preto to DENIS za vás neurobí, pokiaľ o to nepožiadate. Po uvoľnení sa DENIS
pozrie do uloženej konfigurácie a varuje, keď by reštart blokovanie vrátil: iba keď objekt ešte používa uložená
skupina alebo aktívny uložený zakazujúci riadok (4.11.0; samotný objekt nič neblokuje).

Ak zaškrtnete *Uložiť konfiguráciu po každej zmene (write memory)*, DENIS spustí `write memory` po zmene a po jej odstránení a plán hovorí, že sa tým uloží aj všetko ostatné neuložené. Uloženie, ktoré zlyhá, zmenu nevracia: akcia zostáva v platnosti a neúspešné uloženie je krok v jej podrobnostiach. V režime viacerých kontextov ukladá kontext sám seba.

## Kontexty, failover a oprávnenia

* **Režim viacerých kontextov.** Kontext uveďte v *Bezpečnostný kontext*. DENIS prečíta `show mode`, prepne sa cez `changeto context <name>` a skontroluje, že prompt ukazuje `hostname/<name>`, čo je predvolený prompt v režime viacerých kontextov. V systémovom kontexte nikdy nezapisuje a odmietne, ak prompt kontext neukazuje. Na ASA v režime jedného kontextu musí byť pole prázdne.
* **Failover.** DENIS mení len **aktívnu** jednotku; keď narazí na standby jednotku, odmietne. Konektor nasmerujte na adresu aktívnej jednotky. Aktívna jednotka replikuje zmeny konfigurácie na svojho partnera.
* **Oprávnenie.** Účet potrebuje úroveň oprávnení 15, aby sa po prihlásení dostal na `hostname#` (s `aaa authorization exec ... auto-enable`, alebo lokálny používateľ s privilege 15, kde to vaša verzia ASA robí), alebo uložte enable heslo účtu (*Enable password*, zapečatené ako `nac.asa.enable_password`). Bez jedného z toho DENIS odmietne.

## Nastavenie na ASA

Príkazy sú CLI ASA; skôr než sa na ne spoľahnete, overte ich v dokumentácii Cisco pre svoju verziu softvéru.

1. **SSH z hostiteľa DENIS.** `ssh <DENIS address> 255.255.255.255 <interface name>` (napríklad `ssh 192.0.2.5 255.255.255.255 inside`) a `aaa authentication ssh console LOCAL`. Hostiteľ DENIS potrebuje klienta OpenSSH (`ssh`) a `sshpass` v ceste, ako pri konektore Juniper. ASA, ktoré ponúka len staré algoritmy SSH (napríklad `diffie-hellman-group1-sha1`), súčasní klienti OpenSSH odmietajú: povoľte na ASA súčasnú výmenu kľúčov (`ssh key-exchange group dh-group14-sha256`).
2. **Používateľ.** `username denis password <a long random password> privilege 15`. Cisco nemá rolu na čítanie a zápis pod 15, ktorá by pokrývala príkazy, ktoré DENIS posiela, bez autorizácie príkazov; ak autorizáciu príkazov používate (TACACS+ alebo lokálnu), povoľte aspoň: `terminal`, `show mode`, `show failover`, `show version`, `show running-config` (object, object-group, access-list, access-group, interface), `show interface ip brief`, `show conn`, `changeto context`, `configure terminal` a v ňom `object network`, `object-group network`, `network-object`, `host`, `description`, `access-list`, `no`, `exit`, `end`, `clear conn` a `write memory`, ak zaškrtnete voľbu ukladania.
3. **Blokovacia skupina a vaše vlastné pravidlo.** `object-group network DENIS-BLOCK` (skôr než ju DENIS použije, musí mať aspoň jedného člena: DENIS odmietne pridávať do prázdnej skupiny; pridajte zástupný, napríklad sieťový objekt pre `192.0.2.255`) a **vaše vlastné** prístupové pravidlo, ktoré skupinu zakazuje, vysoko v zozname, ktorý používa vaše rozhranie: `access-list OUTSIDE_IN extended deny ip object-group DENIS-BLOCK any` (a to isté so skupinou ako cieľom, ak chcete zastaviť prevádzku k nej).
4. **Karanténa (voliteľná).** Druhá `object-group network` (so zástupným členom) a **vaše vlastné prístupové pravidlá**, ktoré ju používajú: povoľte, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zakážte. DENIS tieto pravidlá nikdy nevytvára, nekontroluje ani neupravuje.
5. **Blokovanie tokov (voliteľné).** Uveďte rozšírený prístupový zoznam, na ktorého vrch smie DENIS dávať zakazujúce riadky. Musí byť viazaný na rozhranie cez `access-group <list> in interface <name>` (alebo `global`). DENIS odmietne zoznam, ktorý takto viazaný nie je, a zoznam viazaný aj s `control-plane`. Riadok zastaví len prevádzku, ktorá vstupuje do rozhrania, na ktoré je zoznam viazaný, a len **nové** spojenia: otvorené zostanú otvorené (použite aj *Ukončiť relácie*). *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS na tomto ASA zapisuje riadky prístupového zoznamu. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne pravidlo toku nevytvorí. Jeho zapnutie vyžaduje znova vaše heslo, ako zapnutie vynucovania.
6. **V DENIS** (*Sieť → Sieťové prvky → Pridať konektor → Cisco ASA*): **Adresa zariadenia**, **Port SSH**, **SSH používateľské meno** a **SSH heslo** (zapečatené ako `nac.asa.password`), **blokovacia skupina objektov**, voliteľná karanténna skupina, prístupový zoznam a kontext a nastavenia kľúča hostiteľa nižšie.

## Kľúče hostiteľa

Overovanie je predvolene **zapnuté**: DENIS spúšťa `ssh` s `StrictHostKeyChecking=yes` proti súboru `known_hosts`, ktorý uvediete, takže spojenie na zariadenie, ktorého kľúč v tom súbore nie je, je odmietnuté. DENIS nikdy neprijíma kľúč pri prvom použití. Kľúč ASA tam vložte sami, napríklad cez `ssh-keyscan -t ecdsa <address>` skontrolovaný proti odtlačku, ktorý ukazuje ASA (`show ssh fingerprint`, kde ho vaša verzia má). Odškrtnutie *Overovať SSH kľúč hostiteľa* je len pre laboratórium: každé spojenie potom prijme akýkoľvek kľúč, ktorý odpovie.

## Ako DENIS komunikuje s ASA

DENIS spúšťa `ssh` a `sshpass` iba zo systémového priečinka a iba vtedy, keď program aj jeho priečinok patria používateľovi root a nikto iný do nich nesmie zapisovať (4.10.1). Program nainštalovaný vo vlastnom priečinku používateľa, napríklad `sshpass` z Homebrew na macOS, sa s týmto dôvodom odmietne.

Každé volanie otvorí jednu reláciu SSH vlastným `ssh` hostiteľa (`-tt`, jeden pokus o heslo, žiadny agent, žiadny konfiguračný súbor používateľa, `TERM=dumb`; `ssh` aj `sshpass` musia byť v systémovom priečinku a patriť používateľovi root, takže `sshpass` z Homebrew na macOS sa odmietne, 4.10.1), prihlási sa, nastaví `terminal pager 0` a `terminal width 511`, urobí svoju prácu a zavrie ju. Heslo sa odovzdá podriadenému procesu len cez jeho prostredie (`sshpass -e`), nikdy na príkazovom riadku. Každé čakanie má termín (25 sekúnd na príkaz, 60 sekúnd na `write memory`, 4 minúty na celú reláciu), odpoveď príkazu sa orezáva na 2 MB a relácia, ktorá sa zastaví na otázke (`[confirm]`, heslo, `--More--`), sa ukončí a nikdy sa na ňu neodpovedá. Riadok, ktorý DENIS posiela, obsahuje len písmená, číslice a interpunkciu mena alebo adresy, nikdy otáznik (ktorým sa ASA žiada o pomoc). Mená, ktoré sa dostanú na príkazový riadok (skupiny, zoznam, kontext), sú pri ukladaní nastavení obmedzené na písmená, číslice, bodky, pomlčky a podčiarkovníky.

DENIS spúšťa naraz jednu reláciu na konektor ASA, takže dve jeho vlastné akcie si neprekladajú čítania a zápisy.

## Prihlasovacie údaje

Meno používateľa (obyčajná konfigurácia), heslo (`nac.asa.password`) a voliteľne enable heslo (`nac.asa.enable_password`). Obe sa ukladajú zapečatené, nikdy sa nezaznamenávajú, neauditujú ani nevracajú.

## Čo DENIS zaznamenáva

Riadok účtovnej knihy sa zapíše skôr, než sa čokoľvek zmení (`unconfirmed`), auditný záznam skôr, než sa konektora dotkne, a každý príkaz je krok. Uvoľnenie alebo automatický koniec odstraňuje podľa mena a značky a konfiguráciu prečíta späť; ak ASA odmietne, akcia zostáva aktívna a DENIS to skúša znova s rastúcimi prestávkami a povie vám to.

Pravidelná kontrola aktívnych akcií (4.6.1) číta ASA rovnako. Zakazujúci riadok, ktorý v zozname stále je, ale už nie
navrchu, alebo už nie tak, ako ho DENIS zapísal (napríklad s pridaným `log` alebo `inactive`), a objekt DENIS, ktorý
je stále v blokovacej skupine, ale bola zmenená jeho adresa alebo značka, nechávajú akciu aktívnu a ukazujú sa ako
zmenené mimo DENIS; od 4.11.0 to isté platí pre zakazujúci riadok, ktorého adresné objekty boli zmenené, a také
blokovanie sa nehlási ako platné; uvoľnenie ich stále odstráni. Akcia sa zavrie ako odstránená mimo DENIS len vtedy,
keď nezostal žiadny remark ani zakazujúci riadok akcie (tok), alebo skupina už nedrží objekt DENIS (členstvo).
Prístupový zoznam alebo skupina, ktoré sa nedajú prečítať alebo sa nenájdu pod svojím menom, znamenajú *nedá sa
určiť*, nikdy *odstránené*.

Objekty a riadky, ktoré nesú značku vašej inštalácie DENIS, ale nepatria žiadnej aktívnej akcii (napríklad po obnovení databázy), sú uvedené ako osirelé s tlačidlom na ich odstránenie. Objekty s tagom inej inštalácie a čokoľvek bez značky sa nikdy neuvádzajú ako objekty DENIS a nikdy sa neodstraňujú.

## Odstránenie všetkého ručne

* Objekty: `show running-config object network | include denis-` a `no object network denis-<tag>-<id>` (najprv ho odstráňte zo svojej skupiny: `object-group network DENIS-BLOCK`, `no network-object object denis-<tag>-<id>`).
* Riadky: `show running-config access-list <list>`, potom `no access-list <list> ...` s textom každého riadka, ktorý nesie `DENIS managed` alebo odkazuje na objekt `denis-`.
* Relácie sa obnoviť nedajú.

## Overené a neoverené

* **Overené (proti skriptovanému simulovanému ASA a vrstva SSH proti zástupnému skriptu `ssh`, v sade testov):** poradie príkazov každej akcie, značka, poradie (značka pred adresou), členstvo v skupine, to, že sa nikdy nezapisuje povoľujúci riadok, kontrola polohy a odstránenie riadka, ktorý nepristál navrchu, kompenzácia neúspešného kroku a čiastočný stav, keď sa nedá vrátiť, stratená odpoveď vyriešená spätným čítaním, odmietnutia (vlastné adresy, prázdna alebo chýbajúca skupina, neviazaný prístupový zoznam, control plane, cudzí objekt alebo riadok pod menom DENIS, objekty inej inštalácie), kontexty, standby jednotka, enable heslo, politika ukladania, uvádzanie a odstraňovanie osirelých objektov a to, že odmietnutia neposielajú nič.
* **Neoverené: všetko na skutočnom ASA.** Konkrétne správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):
  * Prompty po prihlásení (`hostname#`, `hostname(config)#`, `hostname(config-network-object)#`, `hostname(config-network-object-group)#`, `hostname/context#`) a to, že sa `terminal pager 0`, `terminal width 511` a `show mode` prijmú.
  * `show running-config object-group id <name>` a `show running-config object network <name>` nevypíšu nič (alebo chybu, ktorá to hovorí) pre objekt, ktorý neexistuje.
  * `show running-config access-list <name>` vypisuje remarky a rozšírené riadky v poradí vyhodnocovania, TCP alebo UDP port vypíše jeho kľúčovým slovom (`eq https` pre 443; DENIS pozná asi 80 kľúčových slov a čokoľvek iné číta ako „nedá sa určiť“) a odkaz na objekt vypíše ako `object <name>`.
  * `access-list <name> line 1 extended deny ... object A object B` a `access-list <name> line 1 remark ...` vkladajú navrch, remark sa počíta ako samostatný riadok a `no access-list <name> <the line as shown>` ho zmaže.
  * `no object network <name>` je odmietnuté, kým naň ešte odkazuje prístupový zoznam alebo skupina (DENIS najprv odstráni odkazy).
  * `clear conn address <address>` ukončí spojenia, ktorých zdrojom alebo cieľom je táto adresa, a odpovie `N connection(s) deleted.`.
  * Prístupové zoznamy na ASA 8.3 a novších porovnávajú skutočné (nepreložené) adresy: tok, ktorého cieľ sedí za statickým NAT, sa porovnáva podľa skutočnej adresy.
  * `show failover | include This host` obsahuje na standby jednotke slovo Standby.
  * Či prístupové pravidlá, ktoré používajú práve vyprázdnenú skupinu objektov, s ňou nakladajú tak, ako očakávate (dôvod, prečo DENIS skupinu nikdy nenechá prázdnu).
  * Či sa text remarku prijme so znakmi, ktoré DENIS používa, a maximálne dĺžky mien objektov (64), popisov (200) a remarkov (100); značka a mená DENIS sú pod nimi.

## Obmedzenia

* Len IPv4.
* Blokovanie toku, ktorého riadky sú stále navrchu zoznamu, ktorý už nie je viazaný na rozhranie ani global (nahradený iným `access-group`), nezastaví nič: od 4.6.2 to kontrola ukazuje ako odchýlku, nie v platnosti, a uvoľnenie riadky stále odstráni. Väzba, ktorú nemožno prečítať, znamená „nedá sa určiť“.
* Blokovanie toku, ktoré prišlo o svoju poznámku (remark) alebo o jeden zo svojich riadkov, je odchýlka (4.10.1). Zoznam, ktorý sa prečíta ako prázdny, kým tam objekty DENIS stále sú, znamená „nevie určiť“.
* Pravidlo toku zastaví nové spojenia, ktoré vstupujú do rozhrania, na ktoré je zoznam viazaný. Nezastaví prevádzku vnútri jednej podsiete a neprerušuje otvorené spojenia.
* Zablokovanie zariadenia a karanténa nerobia nič, kým na skupinu neodkazuje **vaše vlastné** prístupové pravidlo.
* Naraz jedno ASA na konektor; failover pár je jeden konektor nasmerovaný na aktívnu jednotku.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Bezpečnostný kontext (iba v režime viacerých kontextov)**: Na ASA v režime jedného kontextu nechajte prázdny. Na ASA v režime viacerých kontextov uveďte kontext, v ktorom DENIS pracuje. DENIS skontroluje, že sa doň dostal, a v systémovom kontexte nikdy nezapisuje.
- **Názov skupiny objektov pre blokovanie**: Skupina objektov (network), ktorú ste vytvorili na blokovanie. DENIS do nej pridá sieťový objekt zariadenia a znova ho vyberie, a nič iné: či skupina niečo blokuje, rozhoduje vaše vlastné prístupové pravidlo, ktoré na ňu odkazuje. Otvorené spojenia zostávajú otvorené, kým neskončia alebo kým neukončíte aj relácie.
- **Názov skupiny objektov karantény (voliteľné)**: Skupina objektov (network), ktorú ste vytvorili pre karanténu. DENIS do nej presunie zariadenie a späť, a nič iné: o tom, kam skupina dosiahne, rozhodujú vaše vlastné prístupové pravidlá na ASA. DENIS nikdy nevytvára povoľujúce pravidlo. Ak ho necháte prázdne, karanténa je pre tento ASA vypnutá.
- **Zoznam prístupu pre blokovanie tokov (voliteľné)**: Prístupový zoznam, na ktorého vrch DENIS dáva zakazujúce riadky, keď blokujete jeden tok. Musí byť viazaný na rozhranie (in) alebo global. Pravidlo zastaví len prevádzku, ktorá vstupuje do rozhrania, na ktoré je zoznam viazaný. Ak ho necháte prázdne, blokovanie tokov je pre tento ASA vypnuté.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže pre každé blokovanie toku dať na vrch uvedeného prístupového zoznamu jeden zakazujúci riadok, pred ktorým je remark, že ho spravuje DENIS, a po skončení akcie ho znova zmazať. Povoľujúci riadok nikdy nevytvára a nikdy nepoužíva inú adresu než dvoch hostiteľov toku. Nesprávny zakazujúci riadok môže odrezať prevádzku: zapnite to len vtedy, ak to prijímate.
- **Uložiť konfiguráciu po každej zmene (write memory)**: Predvolene vypnuté: DENIS mení len bežiacu konfiguráciu, takže reload jeho zmeny odstráni. Keď je zapnuté, DENIS spustí write memory po zmene a po jej odstránení. Write memory uloží každú neuloženú zmenu na ASA, vrátane zmien, ktoré iní administrátori nedokončili.

## 4.5.0: uvoľnenia

* **Uložená konfigurácia.** Pri vypnutom ukladaní sa uvoľnenie pozrie na uloženú konfiguráciu: keď vlastný
  `write memory` administrátora uložil objekt DENIS, výsledok povie, že blokovanie sa po reload vráti („The ASA's saved
  configuration still holds DENIS's object ...“).
* **Objekt používaný inde** (`no object network` odmietnuté) už uvoľnenie nezlyhá: členstvo alebo riadky ACL
  sú blokovaním; objekt je uvedený ako ponechaný. Spätné čítanie uvoľnenia sa pýta len na tie.
* Za riadky DENIS nad jeho pravidlom sa počítajú len vlastné riadky `extended deny` DENIS.

## 4.6.2: skupina alebo prístupový zoznam, ktoré sa nenájdu pod svojím menom

Zdokumentované z kódu. Uvoľnenie, ktorého blokovacia skupina sa nenájde pod menom, ktoré akcia zaznamenala, kým objekt DENIS
na ASA stále je, alebo ktorého prístupový zoznam sa číta prázdny, kým objekty toku DENIS tam stále sú (skupina alebo zoznam
premenované alebo prebudované), nič neodstráni a nie je „uvoľnené“: akcia zostáva otvorená (*The firewall has no group … any more*,
*The firewall has no access list … any more*). Spätné čítanie takého uvoľnenia je „nedá sa určiť“.

<!-- source-sha256: ed09014ebf9aed0e495d221a4f4c7ed5bfe8b836eeec034be497591baf2e4d23 -->
