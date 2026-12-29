# Vynucovanie: Fortinet FortiGate

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/fortigate.md).*

Stav: **Overené na FortiGate 40F, FortiOS 7.2.3: zablokovanie zariadenia (skupina adries), uvoľnenie, vypršanie, predĺženie, zablokovanie toku, ukončenie relácií (otvorená SSH relácia bola prerušená za 1 – 2 s) a karanténa cez karanténnu skupinu adries (blokuje prístup na web; o tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné politiky); netestované: IPv6, HA, režim VDOM.** Testované na tom FortiGate (2026-10-15 až 2026-10-21): zablokovanie zariadenia a jeho uvoľnenie (ručne za 3 s), vypršanie po 5 minútach, predĺženie času, blokovanie toku so spätným čítaním a zastavenou skutočnou prevádzkou (účinok aj uvoľnenie ihneď), ukončenie relácií (aktívny SSH kanál bol prerušený do 1 až 2 s), karanténa cez karanténnu skupinu adries (zariadenie bolo v skupine hneď, spätne prečítané v poriadku, prístup na web bol zablokovaný, po 5 minútach sa automaticky uvoľnilo a prevádzka bola späť do 1 s) a upratanie všetkého, čo DENIS vytvoril. Na zariadení zatiaľ netestované: IPv6, HA, režim VDOM, stratená odpoveď alebo reštart počas akcie, súbežná úprava iným administrátorom, 24-hodinové držanie, opakované cykly blokovania a uvoľnenia a iné verzie FortiOS alebo modely. Žiadna zo štyroch akcií nenesie označenie *Experimentálny* a nepotrebuje ani jedno laboratórne nastavenie.

Laboratórne použitie: žiadna z akcií FortiGate (*Zablokovať zariadenie*, *Zablokovať spojenie*, *Karanténa*, *Ukončiť relácie*) nepotrebuje laboratórne nastavenie: všetky štyri sú validované na skutočnom vybavení. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

## Rýchle nastavenie (približne 10 minút)

Testované na FortiGate 40F s FortiOS 7.2.3 (blokovanie, uvoľnenie, vypršanie, predĺženie, blokovanie toku, ukončenie relácií a karanténa). Ostatné
verzie FortiOS 7.x používajú to isté REST API a očakáva sa, že budú fungovať; nevyskúšali sa.

**Skôr než začnete:**

* FortiGate musí byť **v ceste prevádzky** (pozri nižšie) a jeho HTTPS adresa na správu musí byť dostupná zo
  servera DENIS (napríklad `wan` alebo rozhranie na správu s `https` v *Administrative access*).
* Potrebujete administrátora FortiOS, ktorý smie meniť konfiguráciu firewallu, a IP adresu servera DENIS.
* Naplánujte si prvý test: jeden neškodný klient za FortiGate a voľných 5 minút.

**Čo potrebujete:** FortiGate musí byť **v ceste prevádzky**, ktorú chcete zastaviť (zariadenie za ním, smerované cez
neho). DENIS sa dostáva k HTTPS adrese na správu FortiGate zo servera DENIS; samotné REST API nedokáže zastaviť prevádzku, ktorá
neprechádza firewallom.

1. **Objekty a zakazujúca politika** (raz; DENIS ich nikdy nevytvára). V CLI FortiGate (*>_* vo webovej konzole) upravte
   názvy rozhraní `lan` a `wan`:
   ```
   config firewall address
       edit "denis-placeholder"
           set subnet 192.0.2.255 255.255.255.255
       next
   end
   config firewall addrgrp
       edit "DENIS-BLOCK"
           set member "denis-placeholder"
       next
   end
   config firewall policy
       edit 0
           set name "DENIS-BLOCK-deny"
           set srcintf "lan"
           set dstintf "wan"
           set srcaddr "DENIS-BLOCK"
           set dstaddr "all"
           set action deny
           set schedule "always"
           set service "ALL"
           set logtraffic all
       next
   end
   ```
   Presuňte `DENIS-BLOCK-deny` na **vrch** tabuľky politík (*Policy & Objects → Firewall Policy*, potiahnite ju, alebo
   `config firewall policy` a potom `move <id> before <first id>`).
2. **API používateľ** (najmenšie oprávnenia, obmedzený na server DENIS). Nahraďte `<DENIS address>`:
   ```
   config system accprofile
       edit "denis-api"
           set sysgrp read-write
           set netgrp read
           set fwgrp custom
           config fwgrp-permission
               set policy read-write
               set address read-write
               set service read-write
           end
       next
   end
   config system api-user
       edit "denis"
           set accprofile "denis-api"
           config trusthost
               edit 1
                   set ipv4-trusthost <DENIS address> 255.255.255.255
               next
           end
       next
   end
   execute api-user generate-key denis
   ```
   Posledný príkaz ukáže **token raz**: skopírujte ho rovno do DENIS (krok 3), nevkladajte ho nikam inam. Ak ho
   stratíte, spustite príkaz znova; starý token prestane fungovať.
   * **Prečo System read-write?** Ukončenie relácií (časť *Ukončiť relácie* blokovania a rovnomenná akcia) potrebuje
     `System: Read/Write` na FortiOS 7.2.3; len s *Read* FortiOS na toto volanie odpovedá 401/403. **System read-write je
     silné oprávnenie**: obmedzte REST API administrátora na server DENIS cez *Trusted Hosts* (urobené vyššie) a token
     držte v tajnosti. Všetky ostatné oprávnenia zostávajú *None*; nikdy nepoužívajte `super_admin`.
   * *Zablokovať zariadenie* a *Karanténa* potrebujú oprávnenie na adresy *Firewall* (read-write); *Block flow* pridáva politiky a služby
     (read-write); čítanie *Network* je potrebné na vyhľadanie trasy pri blokovaní toku.
   * **Dôveryhodné hostitele v praxi nie sú voliteľné.** Keďže profil je široký, REST API administrátor by mal byť
     použiteľný len z adresy servera DENIS (`trusthost` vyššie). Ak DENIS pri každom volaní hlási 401 alebo 403, adresa,
     *z ktorej* sa DENIS pripája, pravdepodobne nie je tá, ktorú ste zadali.
3. **V DENIS:** *Sieť → Sieťové prvky → + Pridať konektor…* → *Fortinet FortiGate (skupina adries)*: **Základná URL**
   `https://<FortiGate address>`, **VDOM (ponechajte prázdne pre globálny režim)** (prázdne, ak sú VDOM vypnuté), **Názov blokovacej skupiny adries**
   `DENIS-BLOCK`, **API token**, **Názov skupiny adries karantény (voliteľné)** (nechajte prázdne, ak ste túto skupinu nevytvorili) a pod
   **Tieto IP adresy nikdy neblokovať** vlastné adresy FortiGate, brána a DENIS. Nechajte **Overovať TLS certifikát**
   zaškrtnuté a ak môžete, urobte certifikát FortiGate dôveryhodným (predvolený certifikát je samopodpísaný: odškrtnite len v
   laboratóriu). Stlačte **Testovať pripojenie**: musí uspieť a nič nezapisuje.
   Potom v *Nastavenia → Politika reakcie* zaškrtnite *Správcom povoliť blokovanie zariadení z DENIS*. Všetky štyri akcie
   (zablokovanie zariadenia, blokovanie toku, karanténa, ukončenie relácií) sú validované a nepotrebujú laboratórne nastavenie.
4. **Vyskúšajte na neškodnom zariadení:** *Reagovať → Zablokovať zariadenie* pre testovacieho klienta za FortiGate na 5 minút. Klient musí
   stratiť spojenie a na konci ho znova získať (DENIS odstráni všetko, čo vytvoril). *Povoliť DENIS vytvárať zakazujúce pravidlá*
   zaškrtnite len vtedy, ak chcete *Zablokovať tok*.

Ak niečo zlyhá: HTTP 401/403 pri ukončovaní relácií znamená, že *System* nie je read-write alebo Trusted Host neobsahuje
server DENIS; „žiadny účinok“ pri prijatom blokovaní znamená, že zakazujúca politika nie je prvá alebo prevádzka neprechádza týmto
FortiGate (skontrolujte rozhrania, NAT a poradie politík); blokovanie odmietnuté s „the group has no member“ znamená,
že v `DENIS-BLOCK` chýba zástupný objekt (FortiOS neudrží prázdnu skupinu adries).

### Čo sa na FortiGate deje, po poradí

* **Zablokovať zariadenie** na určitý čas: DENIS vytvorí jeden objekt adresy pre zariadenie (`denis-<tag>-<id>`, so značkou
  DENIS v komentári), pridá ho do `DENIS-BLOCK`, ukončí otvorené relácie zariadenia a prečíta skupinu späť. Zakazujúca
  politika, ktorú ste vytvorili, potom prevádzku zahadzuje. **Uvoľnenie** (alebo koniec času) objekt zo skupiny vyberie a
  zmaže ho a skupinu prečíta späť. Ničoho iného na FortiGate sa nedotkne.
* **Predĺžiť** pridá čas k zostávajúcemu alebo nastaví nový koniec od teraz ([ako](../enforcement.md#aktívne-reakcie)); potrebuje vaše heslo. Úloha vypršania počká asi 30
  sekúnd po konci a potom uvoľní.
* **Zablokovať tok** (potrebuje *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle*) vytvorí navrchu tabuľky zakazujúcu politiku `denis-<tag>-<id>` pre jeden
  zdroj, cieľ, protokol a port, prečíta tabuľku späť na kontrolu polohy a na konci ju
  odstráni. Tok zadaný bez protokolu a portu sa zablokuje pre **všetky** protokoly a porty medzi dvoma adresami;
  plán to hovorí.
* **Trvalosť:** zmeny cez REST API sa okamžite zapisujú do konfigurácie FortiGate; DENIS na konci odstráni, čo vytvoril.
  Objekt, ktorý medzitým niekto odstránil, sa zaznamená ako odstránený inde (použite **Skontrolovať teraz**).

### Známe správanie, ktoré možno očakávať

* **Ukončenie relácií** FortiGate prijíma s *System: Read/Write*; nedá sa vrátiť a zariadenie sa môže hneď znova pripojiť.
  Nová zakazujúca politika alebo nový člen skupiny nemusí prerušiť už otvorené relácie, v závislosti od globálneho
  nastavenia `firewall-session-dirty` (predvolené `check-all`, ktoré ich prerušuje); DENIS ho nemení.
* Na jednom FortiGate naraz jedna zmena: druhá akcia počká najviac dve minúty a potom je odmietnutá bez zmeny.

## Čo DENIS dokáže na FortiGate

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (skupina adries) | Jeden objekt adresy pre zariadenie, pridaný do skupiny adries, ktorú ste vytvorili na blokovanie. Ukončí otvorené relácie zariadenia. | Nikdy nevytvára ani neupravuje zakazujúcu politiku, ktorá skupinu používa. |
| **Karanténa** (karanténna skupina) | To isté, do druhej skupiny adries, ktorú ste vytvorili pre karanténu. | Nikdy nevytvára povoľujúce pravidlo a nikdy neupravuje vaše politiky. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné politiky pre tú skupinu (DHCP, DNS, NTP, nápravný server). DENIS ich nekontroluje. |
| **Zablokovať tok** (zakazujúce pravidlo) | Jedna zakazujúca politika `denis-<tag>-<id>` pre presne jeden zdroj, cieľ, protokol a port, umiestnená navrchu tabuľky politík, plus objekty adries jednotlivých hostiteľov (a jedna vlastná služba, keď je zadaný port) pomenované podľa nej. | Len s prepínačom inštancie *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle*. Len zakazujúce: žiadna cesta v kóde nevytvára pravidlo allow, accept ani permit. Nikdy `any` pre rozhranie ani adresu, nikdy sieť ani meno. |
| **Ukončiť relácie** (vyčistenie relácií) | `firewall/session/close-multiple` pre adresu zariadenia, raz ako zdroj a raz ako cieľ: najviac dve volania, nikdy volanie bez filtra. | Nedá sa vrátiť. Zariadenie môže hneď otvoriť nové relácie. Len IPv4. |
| Vypnúť port | Nedostupné: firewall nemá prístupový port, ktorý by DENIS mohol vypnúť. | |

Každý objekt, ktorý DENIS vytvorí, nesie v komentári `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`. Text, ktorý ste napísali ako dôvod, sa do FortiGate nikdy neposiela. DENIS maže len objekty, ktoré nesú jeho vlastný tag vlastníka. Objektu s menom v štýle DENIS, ktorý tag nenesie, sa nikdy nedotkne a akcia je odmietnutá.

## Blokovanie domény (4.5, Experimentálne)

Označenia dôkazov pre túto časť: **zdokumentované** (na zverejnených stránkach výrobcu), **najlepší odhad** (z produktu alebo kódu iných ľudí, neskontrolované na zverejnenej stránke), **overené** (vyskúšané na skutočnom vybavení, s dátumom). **Nič v tejto časti nie je overené**; bolo to postavené a vyskúšané len proti simulovanému zariadeniu DENIS, preto je akcia Experimentálna a potrebuje oba laboratórne prepínače.

**Čo DENIS zapisuje** (metóda `fqdn_group`): objekt adresy `denis-<tag>-<id>` typu `fqdn` s menom (zdokumentované: typ adresy firewallu FortiOS „FQDN“) a pri *a všetko pod ním* druhý objekt `denis-<tag>-<id>-w` typu `wildcard-fqdn` s `*.name` (zdokumentované: typ wildcard FQDN; najlepší odhad, že wildcard objekt nezodpovedá holému menu, preto sa vytvárajú oba). Oba sa pridajú do **skupiny adries na blokovanie domén**, ktorú vytvoríte sami a uvediete v nastaveniach konektora (*Názov skupiny adries na blokovanie domén (voliteľné)*). Uvoľnenie ich zo skupiny vyberie a objekty zmaže. Každý objekt nesie v komentári `DENIS managed; owner <tag>; ...`; objektu s rovnakým menom, ktorý ho nenesie, sa nikdy nedotkne a akcia je odmietnutá.

**Čo nastavíte najprv:** skupinu (s jedným zástupným členom, FortiOS neudrží prázdnu skupinu) a **vlastnú zakazujúcu politiku, ktorá skupinu používa ako cieľ**, nad vašimi povoľujúcimi politikami. Blokovanie „nič nerobí“, ak tá politika chýba alebo je pod povoľujúcou: to je mimo DENIS, ako pri ostatných skupinách. Skupina sa musí líšiť od blokovacej skupiny a karanténnej skupiny (tie sa používajú ako zdroj).

**Adresy, na ktoré sa meno prekladá.** FortiOS premení FQDN objekt na adresy, na ktoré sa meno prekladá, a zakazujúca politika potom tie adresy blokuje pre všetko za firewallom. Plán meno preloží teraz a **odmietne** blokovanie, keď ktorákoľvek odpoveď je adresa, ktorú DENIS nikdy neblokuje (súkromná, interná alebo špeciálna, chránená adresa alebo sieť, adresa DENIS, relácie administrátora alebo firewallu, alebo DNS resolver), a adresy vypíše. **Varovanie:** adresy sa môžu po uplatnení blokovania zmeniť a FortiOS sleduje meno, nie kontrolu DENIS: meno, ktoré sa neskôr preloží na internú adresu, by tú adresu zablokovalo. Od 4.6.2 je meno, ktoré DENIS pri pláne alebo použití nedokáže preložiť, odmietnuté a hodinová kontrola DENIS prekladá mená aktívnych blokovaní podľa mena znova: blokovanie, ktorého meno sa teraz prekladá na takú adresu, sa oznámi (raz pre každú sadu adries) a zostáva v platnosti, kým ho človek neuvoľní, nech ho vytvoril ktokoľvek (pozri [Blokovanie podľa doménového mena](../enforcement.md#blokovanie-podľa-doménového-mena-45-experimentálne)). Kým sa neuvoľní, firewall sleduje meno, preto blokovanie podľa mena používajte len pre mená, pri ktorých očakávate, že zostanú na verejných adresách.

**Čo robí:** všetkým zariadeniam za týmto FortiGate zabráni dostať sa na meno, nielen zariadeniu, ktoré ho navštívilo. Plán to hovorí.

**Čo nerobí:** FortiOS si meno prekladá sám, takže zariadenie, ktoré ho preloží inde (DoH/DoT) alebo sa pripája po adrese, sa môže dostať cez (najlepší odhad). Neukončuje otvorené relácie. Preklad IPv4 a IPv6 je vlastný FortiOS (nevyskúšané). Webová adresa s cestou sa tu neponúka (žiadny objekt URL).

**Čo sme vyskúšali:** simulovaný FortiGate v testoch DENIS: vytvorenie/opätovné použitie objektov, pridanie do skupiny, spätné čítanie, uvoľnenie, vypršanie, cudzí objekt pod menom (odmietnuté), posledný člen (odmietnuté), odstránenie osirelých, chýbajúca skupina a prázdna skupina (odmietnuté). Na skutočnom FortiGate nič.

## Nastavenie

1. **Blokovacia skupina.** Vo FortiOS vytvorte skupinu adries pre blokovania DENIS (*Policy & Objects → Addresses*) a **zakazujúcu politiku**, ktorá ju používa ako zdroj, navrchu tabuľky politík. FortiOS neudrží skupinu adries bez člena, preto do skupiny dajte jednu zástupnú adresu (napríklad objekt adresy pre `192.0.2.255/32`, dokumentačnú adresu, ktorá sa nikdy nesmeruje). DENIS odmietne použiť skupinu bez člena a povie to.
2. **Karanténna skupina (voliteľná).** Vytvorte druhú skupinu adries, opäť so zástupným členom, a **vlastné politiky** pre ňu: povoľte, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zakážte. DENIS ich nikdy nevytvára. Meno skupiny zadajte do *Názov skupiny adries karantény (voliteľné)*. Ak ho necháte prázdny, karanténa je vypnutá.
3. **API používateľ.** Vytvorte ho ako v rýchlom nastavení vyššie (*System → Administrators → REST API Admin* alebo príkazmi CLI tam): administrátorský profil so *System* read-write (potrebné na ukončovanie relácií na FortiOS 7.2.3), *Firewall* politiky, adresy a služby read-write, *Network* read, všetko ostatné *None* a dôveryhodné hostitele obmedzené na stroj DENIS. Vygenerujte jeho token.
4. **VDOM.** Ak sú VDOM zapnuté, uveďte ten, ktorý obsahuje skupiny; inak nechajte prázdne.
5. *Sieť → Sieťové prvky* → **+ Pridať konektor…** → **Fortinet FortiGate (skupina adries)**: Základná URL, VDOM, Názov blokovacej skupiny adries, API token, *Tieto IP adresy nikdy neblokovať* (samotný DENIS, brána, FortiGate) a voliteľne Názov skupiny adries karantény.
6. **Blokovanie tokov:** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS na tomto FortiGate zapisuje politiky. Predvolene je vypnuté a kým je vypnuté, DENIS žiadnu politiku nevytvorí; politika vytvorená skôr sa pri uvoľnení jej akcie napriek tomu odstráni. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## Príklad karanténnych politík

DENIS zariadenie do karanténnej skupiny adries len presúva; politiky pre tú skupinu sú vaše. Toto je to, čo fungovalo na
FortiGate 40F (upravte názvy rozhraní `lan` a `wan` a adresu člena; člen je zástupný objekt, ktorý drží
skupinu neprázdnu, rovnako ako pri blokovacej skupine):

```
config firewall address
    edit "denis-q-placeholder"
        set subnet 192.0.2.254 255.255.255.255
    next
end
config firewall addrgrp
    edit "DENIS-QUARANTINE"
        set member "denis-q-placeholder"
    next
end
config firewall policy
    edit 0
        set name "DENIS-Q-allow"
        set srcintf "lan"
        set dstintf "wan"
        set srcaddr "DENIS-QUARANTINE"
        set dstaddr "all"
        set action accept
        set schedule "always"
        set service "DNS" "NTP" "PING"
        set nat enable
    next
    edit 0
        set name "DENIS-Q-deny"
        set srcintf "lan"
        set dstintf "any"
        set srcaddr "DENIS-QUARANTINE"
        set dstaddr "all"
        set action deny
        set schedule "always"
        set service "ALL"
    next
end
```

Obe politiky musia byť **nad** vašimi bežnými povoľujúcimi politikami (použite *move* v CLI alebo ich potiahnite v *Policy & Objects →
Firewall Policy*), pričom `DENIS-Q-allow` je prvá a `DENIS-Q-deny` hneď za ňou. Ak je server DNS v inej sieti,
ku ktorej sa zariadenie v karanténe dostáva cez FortiGate (napríklad laboratórny server), môže potrebovať vlastnú povoľujúcu politiku
bez NAT. Zadajte `DENIS-QUARANTINE` ako *Názov skupiny adries karantény (voliteľné)*.

## Ako blokovanie toku nájde svoje rozhrania

Politika FortiOS potrebuje zdrojové a cieľové rozhranie. DENIS nikdy nepoužíva `any`: či tam váš build FortiOS `any` prijíma, nie je overené, preto DENIS namiesto toho vyhľadá rozhranie každej adresy. Najprv hľadá priamo pripojenú sieť (tú najšpecifickejšiu) medzi rozhraniami FortiGate, potom sa pýta smerovacej tabuľky (`monitor/router/lookup`). Ak je rozhranie členom zóny, politika pomenuje zónu. Ak to DENIS nevie určiť alebo sú obe adresy za tým istým rozhraním, odmietne a povie prečo. Odmietnutie je normálna odpoveď, nie chyba.

## Čo je overené

**Na skutočnom FortiGate 40F (FortiOS 7.2.3):** zablokovanie zariadenia so spätným čítaním, uvoľnenie (ručne za 3 s), vypršanie po 5 minútach, predĺženie času, blokovanie toku so spätným čítaním a zastavenou skutočnou prevádzkou (klient na verejnú adresu na porte 443; účinok aj uvoľnenie ihneď), ukončenie relácií (prijaté so *System: Read/Write*; aktívny SSH kanál bol prerušený do 1 až 2 s), karanténa cez karanténnu skupinu adries (hneď v nej a spätne prečítané, prístup na web zablokovaný, po 5 minútach automaticky uvoľnené s prevádzkou späť do 1 s) a upratanie, ktoré na zariadení nič nezanechalo. Prvý laboratórny beh prešiel aj odmietnutiami chránených cieľov. **Neukázané:** IPv6, HA, režim VDOM, stratené odpovede, správanie pri reštarte a súbežnej úprave, 24-hodinové držanie a opakované cykly. Výsledok: všetky štyri akcie validované po akciách (rozhodnutie vlastníka, 4.2 a 2026-10-21).

**Vo vlastných testoch DENIS proti simulovanému FortiGate:** vytvorenie, nájdenie podľa mena, presunutie a zmazanie politiky, objektov adries a služby; presun do karantény a obnovenie; ukončenie relácií; stratené odpovede (akcia je *nepotvrdená* a stále sa dá uvoľniť); odmietnutý krok po skorších krokoch (kompenzovaný, nič nezostane, alebo *čiastočný* a stále uvoľniteľný); odmietnutia pri voliteľnom povolení a laboratórnom prepínači; osirelé nájdené podľa tagu vlastníka a odstránené len vtedy, keď ho nesú.

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `PUT cmdb/firewall/policy/<id>?action=move&before=<id>` umiestni politiku navrch a nová politika dostane najbližšie voľné id. DENIS skontroluje polohu po presune a politiku odstráni, ak nepristála navrchu.
* `GET monitor/router/lookup?destination=<ip>` odpovie rozhraním v `results.interface`.
* Členovia zóny sú uvedení v `cmdb/system/zone` ako `interface[].interface-name` a na člena zóny sa treba odkazovať cez jeho zónu.
* Preddefinované služby `ALL`, `ALL_TCP`, `ALL_UDP` a `ALL_ICMP` existujú.
* FortiOS neudrží skupinu adries bez člena (preto treba zástupný objekt). DENIS neodstráni svoju vlastnú položku, ak je jediným členom, a povie vám, aby ste pridali zástupný.
* `firewall/session/close-multiple` s parametrami dopytu `saddr` alebo `daddr` uzavrie relácie tej adresy.
* Či nová zakazujúca politika preruší už otvorené relácie, závisí od globálneho nastavenia `firewall-session-dirty` (predvolené `check-all`). DENIS ho nemení.
* FortiOS porovnáva pôvodnú zdrojovú adresu (pred zdrojovým NAT). Cieľ za virtuálnou IP sa porovnáva podľa virtuálnej IP.
* Polia `comments` politiky a `comment` adresy prijmú 255-znakovú značku.

**Čo hlási Ukončiť relácie.** DENIS hovorí, čo odpovedal FortiOS, a len to:

* **Dokončené** znamená, že FortiOS požiadavku *prijal* (`status: success`) aspoň pre jeden smer a neodmietol
  ani jeden (druhý smer možno nemal čo uzavrieť). Nie je to nezávislá kontrola, že skončila každá otvorená
  relácia; DENIS potom tabuľku relácií nečíta.
* **Dokončené, nič otvorené**: FortiOS pre oba smery odpovedal, že žiadna relácia nezodpovedala (takto sa číta len odpoveď, ktorá to
  hovorí). Nič sa neuzavrelo, lebo nič nebolo otvorené; správa to hovorí a od 4.2 sa nezapočítava
  do hodinového limitu (pred 4.2 sa to hlásilo ako zlyhanie a počítalo).
* **Zlyhalo** s „HTTP 401 or 403“: API token je nesprávny alebo vypršal, Trusted Host neobsahuje server
  DENIS alebo administrátorskému profilu chýba *System* read-write. „HTTP 424“: filter relácií chýbal alebo nebol
  prijatý. V oboch prípadoch sa nič neuzavrelo.
* **Nepotvrdené**, keď FortiOS prijal jeden smer, ale nie druhý (správa uvádza oba), alebo nedal použiteľnú
  odpoveď (žiadne spojenie, časový limit, nevysvetlená chyba servera alebo kód úspechu bez potvrdenia): relácie
  sa mohli, ale nemuseli uzavrieť. Skontrolujte na FortiGate (*Dashboard → FortiView Sessions* alebo
  `diagnose sys session filter src <ip>` a `diagnose sys session list`).

Tá istá požiadavka sa posiela, keď sa uplatňuje *Zablokovať zariadenie*; tam sa jej odpoveď zaznamená ako poznámka v krokoch
akcie a nikdy nemení výsledok samotného blokovania.

## Obmedzenia

* Len IPv4. FortiOS drží objekty IPv6 na osobitných koncových bodoch, ktoré DENIS nepoužíva.
* Prevádzka medzi dvoma zariadeniami v tej istej podsieti neprechádza firewallom a žiadne pravidlo na ňom ju nezastaví.
* Umiestnenie politiky je len vrch tabuľky. Iné ukotvenie sa neponúka.
* Zakazujúca politika pre tok v oboch smeroch sú dve politiky (`denis-<tag>-<id>` a `denis-<tag>-<id>-r`).
* Na jednom FortiGate naraz jedna zmena (4.1.2): blokovanie, uvoľnenie alebo odstránenie osirelého drží firewall počas
  celého behu; ďalší počká najviac dve minúty a potom je odmietnutý bez zmeny. Ukončenie relácií ho
  nedrží.

## Kde je zapojený (4.4)

So zaškrtnutým **Čítať, čo tento firewall spravuje (len čítanie)** (pre nový konektor je zaškrtnuté; konektor vytvorený pred 4.4 zostáva vypnutý, kým to nezaškrtnete) DENIS číta, ktoré jednotky FortiAP a FortiSwitch tento FortiGate spravuje a ktorých Wi-Fi klientov majú jeho FortiAP. Mapa potom nakreslí spravovanú jednotku pod FortiGate, s rozhraním, ktoré FortiGate uvádza, namiesto toho, aby ju nechala voľne, a stránka zariadenia Wi-Fi klienta hovorí, na ktorom FortiAP je, SSID a signál. DENIS posiela len požiadavky `GET`, s tým istým API tokenom, adresou, VDOM a nastavením certifikátu ako zvyšok tohto konektora. Stačí administrátorský profil len na čítanie (prístup na čítanie k Wireless, Switch controller a System). Každé tvrdenie o FortiOS nižšie nesie označenie:

* **zdokumentované** (skontrolované 2026-11-02): konfiguračný objekt switcha `GET /api/v2/cmdb/switch-controller/managed-switch` a jeho polia `switch-id`, `name`, `sn` a `fsw-wan1-peer` (rozhranie FortiGate, cez ktoré je switch pripojený) a obálka odpovede s `results`. Vlastná referencia odpovedí Fortinet pre monitorovacie volania je za vývojárskym prihlásením Fortinet, ktoré nebolo k dispozícii.
* **najlepší odhad** (z hlásení z praxe, **neskontrolované**): monitorovacie volania `GET /api/v2/monitor/wifi/managed_ap` (`wtp_id`, `name`, `connecting_from`, `connecting_interface`, `mesh_uplink`), `GET /api/v2/monitor/switch-controller/managed-switch/status` (`serial`, `name`, `connecting_from`, `fgt_peer_port_name`, `peer_device_name`, `peer_port_name`) a `GET /api/v2/monitor/wifi/client` (`mac`, `ip`, `ssid`, `wtp_id`, `wtp_name`, `signal`, `vlan`) a že rozhranie FortiAP sa uvádza v `connecting_interface`.
* **overené**: zatiaľ nič. Na tieto volania pre DENIS ešte žiadny FortiGate neodpovedal.

Čo mapa ukazuje a čo nie:

* Jednotka sa nakreslí pod FortiGate len vtedy, keď odpoveď pre ňu uvádza rozhranie. FortiSwitch, ktorého odpoveď uvádza ako partnera iný spravovaný switch, sa nakreslí pod tým switchom, s portom partnera. FortiAP, ktorý hovorí, že je na mesh linke, sa nenakreslí pod nič (jeho nadradený prístupový bod nie je pomenovaný).
* Odpoveď uvádza rozhranie, cez ktoré sa jednotka pripája, nie kábel za ním: FortiAP zapojený do FortiSwitch sa stále kreslí pod FortiGate, kým sa DENIS port nedozvie od samotného switcha: keď je ten FortiSwitch aj jedným zo switchov, ktoré DENIS číta cez SNMP, port doplní [spojenie portu](../switches.md#spojenie-portu-port-prístupového-bodu-alebo-switcha-ktorý-kontrolér-neuviedol) (riadok potom hovorí *port sa zistil z ... cez LLDP* alebo *z tabuľky MAC*); inak riadok hovorí *hlásené controllerom*.
* Drôtoví klienti za FortiSwitch sa v tejto verzii nečítajú. Ak sa na jeden z troch zoznamov neodpovie, ukáže sa to, na čo sa odpovedalo, a čítanie sa počíta ako čiastočné.
* Vlastná hardvérová adresa FortiGate nie je známa, takže uzol konektora na mape je to, pod čím jednotky visia.

## Prihlasovacie údaje

API token sa ukladá len do šifrovaného úložiska tajomstiev (`nac.fortigate.api_token`) a posiela sa ako `Authorization: Bearer <token>`. Nikdy sa nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej a nič sa im nemení: tá istá blokovacia skupina, tie isté objekty adries (`denis-block-<ip>`), tie isté riadky účtovnej knihy. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Záznamy nových akcií sa uvoľňujú cez zoznam akcií.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Názov skupiny adries karantény (voliteľné)**: Skupina adries, ktorú ste vytvorili pre karanténu. DENIS do nej presunie zariadenie a späť, a nič iné: o tom, kam skupina dosiahne, rozhodujú vaše vlastné politiky na FortiGate. DENIS nikdy nevytvára povoľujúce pravidlo. Ak ho necháte prázdne, karanténa je pre tento FortiGate vypnutá.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže pre každé blokovanie toku vytvoriť na tomto FortiGate jednu zakazujúcu politiku navrchu tabuľky politík, s menom denis-... a otagovanú DENIS managed, a po skončení akcie ju znova zmazať. Povoľujúce pravidlo nikdy nevytvára a nikdy nepoužíva ľubovoľné rozhranie ani ľubovoľnú adresu. Nesprávne zakazujúce pravidlo môže odrezať prevádzku: zapnite to len vtedy, ak to prijímate.
- **Upozorniť ma, keď sa zmenia sledované časti jeho konfigurácie (Experimentálne)**: Predvolene vypnuté. Len čítanie: každých 15 minút DENIS tým istým API tokenom prečíta značku `revision` 16 častí konfigurácie (politiky, adresy, služby, rozhrania, trasy, IPsec VPN, DHCP, používatelia, administrátori, systémové nastavenia) a povie, kedy sa niektorá zmenila, nikdy nie čo. Zmenu v inej časti nevidí. Pozri [Zmeny konfigurácie](../config-changes.md#fortigate-čiastočné-sledovanie).

## 4.5.0: kontroly a uvoľnenia

* **VDOM sa zaznamenáva** v zázname akcie (`vdom`); jej uvoľnenie a spätné čítanie idú do tohto VDOM aj po tom, čo sa
  zmenilo nastavenie VDOM konektora. Akcia vytvorená pred 4.5.0 používa dnešné nastavenie, ako predtým.
* **Zakazujúca politika, ktorú niekto presunul** pod povoľujúcu, vypol alebo upravil, necháva akciu aktívnu s upozornením
  („DENIS's policy ... is still on the FortiGate, but no longer on top ...“); uvoľnenie ju odstráni. Akciu zavrie len politika,
  ktorá je preč.
* Uvoľnenie toku, ktoré nedokáže zmazať alebo prečítať svoje objekty služby alebo adries, ich hneď uvedie ako ponechané.

## 4.10.1: zmenené objekty

* **Objekt DENIS, ktorý je stále v skupine s inou adresou alebo typom, alebo vybratý jeden z dvoch objektov blokovania
  podľa mena, je odchýlka:** akcia zostane otvorená s oznámením. Zavrie ju iba skupina, v ktorej nie je žiadny z
  objektov akcie.
* Aj blokovanie toku, ktoré prišlo o jednu zo svojich dvoch politík, je odchýlka, nie „nevie určiť“. Rovnako aj také, ktorého objekty adries alebo
  služba už neobsahujú tie dve adresy a port.
* **Kópia sa nechá tak.** Kópia politiky DENIS pod iným menom sa nezmaže, kým je tam vlastná politika DENIS, ani po tom, čo ju
  uvoľnenie zmazalo. Iba keď meno od DENIS chýba, považuje sa tá druhá za premenovanú politiku.
* **Premenovaný objekt sa nájde podľa značky DENIS.** Keď sa politika alebo objekt adresy, ktorý vytvoril DENIS, na
  FortiGate premenoval, pravidelná kontrola ukáže odchýlku a uvoľnenie ho odstráni pod menom, ktoré má teraz. To, že
  FortiOS ukazuje nové meno v skupine, je zdokumentované, nie overené.

<!-- source-sha256: 15ca4a6d9c364820910c7b0d378134603b9193d33df34dbd2bdbac8625bd5a16 -->
