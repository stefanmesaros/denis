# Vynucovanie: MikroTik RouterOS

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/mikrotik.md).*

Stav: **Overené na MikroTik E50UG, RouterOS 7.21.4: zablokovanie zariadenia (zoznam adries), zablokovanie toku, karanténa podľa adresy, ukončenie relácií (potrebuje vypnuté voľné sledovanie TCP a pravidlá drop-invalid, pozri poznámky k nastaveniu) a ich uvoľnenie; na novom zásobníku `wifi` s jedným prístupovým bodom pod správcom CAPsMAN (4.5): zablokovanie Wi-Fi klienta podľa MAC, jeho uvoľnenie a odpojenie Wi-Fi klienta; netestované: vypnutie portu.** Testované na skutočnom MikroTik E50UG (rodina hEX, RouterOS 7.21.4) s notebookom za ním: zablokovanie toku (pravidlo vytvorené, prevádzka zastavená, počítadlá routera potvrdzujú zahodenia, vypršanie pravidlo odstránilo); zablokovanie zariadenia (ping prestal do 3 s, DENIS položku prečítal späť a potvrdil, ručné uvoľnenie do 3 s a uvoľnilo ju aj automatické vypršanie; oprava spätného čítania zo 4.2 funguje); karanténa podľa adresy (v platnosti do 3 s, uvoľnenie do 3 s, predĺženie času, opakovaná karanténa odmietnutá ako konflikt, vypršanie); ukončenie relácií (nadviazaná SSH relácia bola prerušená, ale len s vypnutým voľným sledovaním TCP a pravidlom drop-invalid v reťazcoch input a forward; plán upozorní, keď chýbajú); a odmietnutie blokovania tokov, kým je *Povoliť DENIS vytvárať zakazujúce pravidlá* vypnuté. Netestované: vypnutie portu, odstraňovanie spojení adresy IPv6, stratené odpovede, reštart, súbežná úprava iným administrátorom, 24-hodinové držanie, opakované cykly, iné verzie RouterOS ani modely. Overené akcie nenesú označenie *Experimentálny* a nepotrebujú ani jedno laboratórne nastavenie; vypnutie portu zostáva *Experimentálne* a potrebuje laboratórne prepínače nižšie.

Laboratórne použitie: *Zablokovať zariadenie*, *Zablokovať spojenie*, karanténa podľa adresy a *Ukončiť relácie* sú validované na skutočnom vybavení a nepotrebujú laboratórne nastavenie. Vypnutie portu je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* aj *Povoliť experimentálne akcie (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy. Čítanie Wi-Fi klientov a prístupových bodov je *Experimentálne*. *Zablokovať Wi-Fi klienta podľa adresy MAC* a *Odpojiť Wi-Fi klienta* sú overené na novom zásobníku `wifi` (jeden prístupový bod pod správcom CAPsMAN) a nepotrebujú laboratórne nastavenie; klient na starom zásobníku (nepodporovaný) je odmietnutý, pokiaľ nie sú zapnuté obe laboratórne nastavenia (pozri *Wi-Fi* nižšie).

Okrem vlastných odmietnutí konektora je každé blokovanie cez neho odmietnuté pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre DNS a adresárové servery, pre všetko v *protected networks* konektora a pre adresu v otvorenom upozornení `arp_conflict`, pokiaľ administrátor nezaškrtne políčko, že to prijíma, a to skôr, než sa čokoľvek odošle. Odblokovanie sa nikdy neodmietne pre žiadny z týchto dôvodov.

## Rýchle nastavenie (približne 10 minút)

Testované na MikroTik E50UG s RouterOS 7.21.4 (zablokovanie zariadenia, blokovanie toku, karanténa podľa adresy, ukončenie relácií, uvoľnenie, vypršanie a
predĺženie). Ostatné verzie RouterOS 7 majú to isté REST API a očakáva sa, že budú fungovať; nevyskúšali sa.
RouterOS 6 nemá REST API a nie je podporovaný.

**Čo musí byť v ceste prevádzky.** Zariadenia, ktoré chcete zastaviť, musia byť **smerované týmto MikroTikom**: blokovanie pracuje v
reťazci `forward` firewallu, takže prevádzka, ktorá zostáva vnútri jedného mostíka alebo switcha (dve zariadenia v tej istej podsieti na portoch
mostíka), sa k nemu nikdy nedostane, a rovnako ani prevádzka, ktorú switch čip preposiela hardvérovo. DENIS sa dostáva k HTTPS
adrese routera (`www-ssl`) zo servera DENIS.

**Skôr než začnete:** buďte pripojení k routeru cez WinBox (aj cez MAC adresu) alebo SSH, najlepšie v *Safe Mode* (Ctrl-X), aby
sa chyba sama vrátila; poznajte IP adresu servera DENIS; najprv urobte zálohu
(`/system backup save name=pre-denis` a `/export file=pre-denis`).

1. **HTTPS a API používateľ.** V termináli RouterOS (nahraďte `<router address>` a `<DENIS address>`). **Certifikát
   nie je voliteľný**: RouterOS nemá na `www-ssl` predvolene žiadny certifikát a bez neho router prijme TCP
   spojenie, ale TLS handshake zlyhá, takže sa DENIS nemôže pripojiť. Obmedzenie `address=` necháva službu aj používateľa
   dostupnými len z DENIS. (Ak sa DENIS k routeru dostáva cez iné rozhranie, reťazec `input` firewallu routera
   musí tiež povoliť TCP 443 zo servera DENIS.)
   ```
   /certificate add name=denis-rest common-name=<router address> subject-alt-name=IP:<router address> days-valid=3650 key-usage=key-cert-sign,crl-sign,digital-signature,key-encipherment,tls-server
   /certificate sign denis-rest
   /ip service set www-ssl certificate=denis-rest disabled=no address=<DENIS address>/32
   /user group add name=denis-api policy=read,write,rest-api
   /user add name=denis group=denis-api password=<a long random password> address=<DENIS address>/32
   ```
2. **Pravidlo karantény (len ak chcete *Karanténu*; urobte to raz, ručne).** Pravidlo musí stáť v `forward` **pred
   pravidlom fasttrack**, inak sa už otvorené spojenia neprerušia:
   ```
   /ip firewall filter add chain=forward action=drop src-address-list=denis-quarantine place-before=[find where action=fasttrack-connection] comment="DENIS quarantine"
   ```
   *Zablokovať zariadenie* nepotrebuje vaše vlastné pravidlo (DENIS vytvorí svoje dve pravidlá drop navrchu tabuľky filtrov).
3. **V DENIS:** *Sieť → Sieťové prvky → + Pridať konektor…* → *MikroTik RouterOS (zoznam adries)*: **Základná URL (služba www-ssl)**
   `https://<router address>`, **Používateľ REST API** `denis` a jeho **Heslo**, **Názov zoznamu adries na blokovanie** `denis-blocked`,
   **Názov karanténneho zoznamu adries (voliteľné)** `denis-quarantine` (len ak ste pravidlo v kroku 2 vytvorili) a pod **Tieto IP
   adresy nikdy neblokovať** vlastné adresy routera, brána a DENIS. Pre certifikát ho buď vložte do **Pripnutý
   certifikát routera** (export: `/certificate export-certificate denis-rest type=pem`, potom otvorte súbor
   `cert_export_denis-rest.crt` vo *Files* ako text) alebo v laboratóriu odškrtnite **Overovať TLS certifikát**. Stlačte **Testovať
   pripojenie**: prečíta identitu, verziu a vlastné adresy routera a nič nezapisuje.
   Potom v *Nastavenia → Politika reakcie* zaškrtnite *Správcom povoliť blokovanie zariadení z DENIS*. Zablokovanie zariadenia,
   zablokovanie toku, karanténa podľa adresy a ukončenie relácií sú validované a nepotrebujú laboratórne nastavenie; vypnutie portu potrebuje
   oba laboratórne prepínače (*Povoliť experimentálne konektory (laboratórne použitie)* a *Povoliť experimentálne
   akcie (laboratórne použitie)*). Aby Ukončiť relácie prerušilo bežiace TCP relácie, nastavte router podľa *Ukončiť relácie: čo
   musí mať router* nižšie (voľné sledovanie TCP vypnuté, pravidlá drop-invalid v input a forward).
4. **Vyskúšajte na neškodnom zariadení:** *Reagovať → Zablokovať zariadenie* na 5 minút na testovacom klientovi za MikroTikom. Klient musí
   stratiť spojenie a na konci ho znova získať (alebo pri **Uvoľniť**). **Zablokovať tok** (jeden tok) potrebuje zaškrtnuté *Povoliť DENIS vytvárať zakazujúce
   pravidlá na tomto firewalle* (znova žiada vaše heslo); plán ukazuje protokol a port a „any“, keď neboli
   zadané. Vo WinBoxe *IP → Firewall → Filter Rules* ukazuje pravidlá DENIS s ich počítadlami paketov a *Address Lists*
   ukazuje položku.

Ak niečo zlyhá: HTTP 403 znamená, že skupine chýba `rest-api` alebo *address* používateľa neobsahuje server DENIS;
spojenie zlyhá v kroku TLS, keď `www-ssl` nemá priradený certifikát alebo certifikát
nepomenúva adresu v Základnej URL; „prijaté, ale stále dostupné“ znamená, že prevádzka neprechádza reťazcom forward
alebo pravidlo karantény nie je pred `fasttrack`.

### Čo sa na routeri deje, po poradí

* **Zablokovať zariadenie:** DENIS zabezpečí, že existujú jeho dve pravidlá drop (`chain=forward`, jedno pre `src-address-list`, jedno pre
  `dst-address-list`, umiestnené pred prvým pravidlom, teda pred fasttrack), pridá zariadenie do `denis-blocked`, odstráni
  otvorené spojenia zariadenia a prečíta zoznam a pravidlá späť. **Uvoľnenie** (alebo koniec času) odstráni položku zoznamu.
  Dve pravidlá drop zostávajú (kým je zoznam prázdny, nič nezachytávajú).
* **Karanténa podľa adresy:** rovnaký druh položky v `denis-quarantine`; zahadzovanie robí **vaše** pravidlo (krok 2), ktoré musí
  stáť pred pravidlom fasttrack, inak sa už otvorené spojenia neprerušia. DENIS preň nevytvára žiadne pravidlo.
* **Zablokovať tok:** jedno pravidlo drop pre presne jeden zdroj, cieľ, protokol a port navrchu tabuľky filtrov, prečítané
  späť na kontrolu polohy, na konci odstránené.
* **Predĺžiť** predvolene pridá zvolený čas k tomu, čo zostáva (akcia so 4 zostávajúcimi minútami predĺžená o 15 skončí o
  19); druhá voľba, *od teraz*, nastaví nový koniec tak ďaleko od okamihu potvrdenia. Dialóg ukazuje nový koniec
  ako čas na hodinách skôr, než zadáte heslo. Úloha vypršania uvoľňuje asi 30 sekúnd po konci. (Na testovanom
  builde pred 4.2 sa Predĺžiť počítalo vždy od teraz.)
* **Opakovaná akcia** na tej istej adrese je odmietnutá ako konflikt (žiadna duplicitná položka).
* **Trvalosť:** RouterOS uplatňuje zmeny cez REST do konfigurácie okamžite. DENIS na konci odstráni, čo vytvoril;
  príkazy v časti *Odstránenie všetkého ručne* nižšie to urobia manuálne.

### Známe problémy v testovanom builde a čo mení 4.2

Toto sa pozorovalo na E50UG s buildom pred 4.2. 4.2 mení kód pre každý z nich; oprava spätného čítania pri zablokovaní zariadenia bola potvrdená na samotnom routeri (2026-10-21), ostatné sú testované proti odpovediam postaveným z dokumentácie RouterOS.

* **Spätné čítanie pri zablokovaní zariadenia.** Na E50UG bolo zariadenie zablokované (prevádzka zastavená, pakety spočítané, vypršanie obnovilo
  klienta), ale DENIS hlásil spätné čítanie položky ako neúspešné: spätné čítanie počítalo predvolené pravidlá reťazca input
  nad pravidlami drop DENIS. 4.2 počíta len pravidlá reťazca forward, ktoré môžu prevádzku prepustiť. Oprava bola potvrdená na E50UG (RouterOS 7.21.4): DENIS položku prečítal späť a blokovanie nahlásil ako potvrdené. Ak stále vidíte neúspešné
  spätné čítanie, pred opakovaním skontrolujte router (*Address Lists* a počítadlá paketov pravidiel) a kroky akcie.
* **Karanténa podľa hardvérovej adresy** z dialógu Reagovať bola odmietnutá, keď stará adresa zariadenia ležala v sieti
  uvedenej v *Nikdy neblokovať adresy v týchto sieťach*. Vo verzii 4.2 je adresa, ktorú zariadenie opustilo pred viac než dňom, s
  čerstvou adresou mimo týchto sietí odvtedy, upozornením, ktoré zaškrtnete (plán pomenuje starú adresu); nedávna stále
  odmietne.
* Tok zadaný bez protokolu a portu sa zablokuje pre **všetky** protokoly a porty medzi dvoma adresami. Vo verzii 4.2
  to plán hovorí („Covers traffic of any protocol and to any port ...“).

## Čo DENIS dokáže na MikroTik

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (zoznam adries) | Jednu položku v zozname adries, ktorý uvediete (predvolene `denis-blocked`), jej komentár začína `denis-<tag>-<id>`; dve pravidlá drop DENIS (`chain=forward`, `src-address-list` a `dst-address-list`), ak ešte neexistujú, navrchu reťazca forward; odstráni otvorené spojenia zariadenia. | Nikdy neupravuje, nepresúva, nezapína ani nemaže žiadne iné pravidlo. Dve pravidlá drop po uvoľnení zostávajú (kým je zoznam prázdny, nič nezachytávajú). |
| **Karanténa** (karanténny zoznam) | Rovnaký druh položky v druhom zozname adries, ktorý ste vytvorili pre karanténu. Odstráni otvorené spojenia zariadenia. | Nevytvára **vôbec žiadne pravidlo** a nikdy povoľujúce. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné pravidlá firewallu, ktoré ten zoznam používajú (DHCP, DNS, NTP, nápravný server). DENIS ich nekontroluje. |
| **Zablokovať tok** (pravidlo drop) | Jedno filtrovacie pravidlo `chain=forward action=drop` pre presne jedného zdrojového hostiteľa, cieľového hostiteľa, protokol a port, umiestnené navrchu tabuľky filtrov (nad každým fast-track pravidlom), s komentárom `denis-<tag>-<id> DENIS managed; owner <tag>; ...`; otvorené spojenia toku sa odstránia. | Len s prepínačom inštancie *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle*. Len zahadzovanie: žiadna cesta v kóde nevytvára pravidlo accept, fast-track ani iné. Nikdy sieť, zoznam ani meno. Nikdy reťazec `input` ani `output`, takže vlastnú správu routera nemožno odrezať. |
| **Vypnúť port** (Ethernet) | `PATCH interface/ethernet/<id>` s `disabled=true` pre jeden port Ethernet, po napísanom potvrdení jeho mena; uvoľňuje sa cez `disabled=false`. | Nikdy uplink, trunk, člen agregácie liniek, smerovaný port, port, cez ktorý sa dosahuje DENIS, port brány ani linka na iné sieťové vybavenie (pozri nižšie). Keď to DENIS nevie určiť, odmietne. Nikdy port, za ktorým je [zariadenie Nezasahovať](../enforcement.md#zariadenia-nezasahovať): DENIS číta zariadenia z tabuľky hostiteľov bridge (`interface/bridge/host`). |
| **Ukončiť relácie** (odstránenie spojení) | Odstráni záznamy tabuľky spojení jednej adresy, najviac minútu. Keď niektoré ešte zostanú, akcia je „Nepotvrdená“ a povie, koľko ich je. | Nedá sa vrátiť. Zariadenie môže hneď otvoriť nové spojenia. Nikdy vlastné adresy routera. |
| **Zablokovať Wi-Fi klienta podľa adresy MAC** (`block_client_mac`) | Jednu položku v prístupovom zozname Wi-Fi routera, ktorá odmieta MAC adresu klienta, prvú v zozname, s komentárom začínajúcim `denis-<tag>-<id>`; potom sa riadok klienta odstráni z registračnej tabuľky, takže sa odpojí. | Nikdy neupravuje inú položku. Len Wi-Fi klienti; drôtové zariadenie, prístupový bod CAPsMAN, sused a samotný router sú odmietnuté. Pozri *Wi-Fi* nižšie. |
| **Odpojiť Wi-Fi klienta** (`disconnect_client`) | Odstráni riadok klienta z registračnej tabuľky Wi-Fi. | Nič neblokuje: klient sa môže hneď znova pripojiť. |
| Presunúť do karanténnej VLAN | V tejto verzii nepostavené. | |

Každý objekt, ktorý DENIS vytvorí na novej ceste, nesie v komentári `denis-<tag>-<id> DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` (RouterOS nemá pri pravidle ani položke zoznamu pole s menom, takže menom je komentár). Text, ktorý ste napísali ako dôvod, sa do routera nikdy neposiela. DENIS maže len objekty, ktorých komentár začína jeho vlastným menom a tagom vlastníka. Objektu s menom v štýle DENIS, ktorý značku nenesie, sa nikdy nedotkne a akcia je odmietnutá.

### Päť akcií dialógu Reagovať, jednoducho povedané

Dialóg pomenúva akciu podľa toho, čo robí zariadeniu, a potom podľa toho, ako to konektor robí. Pod *Zablokovať zariadenie* MikroTik ponúka *Pridať do blokovacieho zoznamu adries* (drôtové alebo akékoľvek zariadenie za routerom) alebo *Zablokovať Wi-Fi klienta podľa adresy MAC* (Wi-Fi klient); pod *Ukončiť jeho relácie* ponúka *Odstrániť otvorené spojenia zariadenia* alebo *Odpojiť Wi-Fi klienta*. Karanténa má jeden spôsob. Príkazy nižšie sú terminálové príkazy RouterOS na pozretie výsledku na routeri; len čítajú.

| V dialógu | Čo to znamená | Čo DENIS urobí na routeri | Ako to vidieť | Čo nerobí |
|---|---|---|---|---|
| **Zablokovať zariadenie: Pridať do blokovacieho zoznamu adries** | Zariadenie už nemôže **cez tento router** nič posielať ani prijímať, kým sa neuvoľní alebo kým čas neskončí. | Pridá adresu zariadenia do zoznamu adries `denis-blocked` (komentár `denis-<tag>-<id> DENIS managed; ...`), zabezpečí, že existujú jeho dve pravidlá drop (zdroj v zozname, cieľ v zozname, navrchu reťazca `forward`, pred fast-track), a odstráni otvorené spojenia zariadenia. Overené na skutočnom vybavení. | `/ip firewall address-list print where list=denis-blocked` a `/ip firewall filter print where comment~"DENIS managed"` | Len jedna adresa (plán vypíše, čo nie je pokryté: iná adresa, IPv6, iná sieť). Prevádzka, ktorá neprechádza reťazcom forward routera (dve zariadenia na jednom switchi alebo mostíku, hardvérovo presmerovaná prevádzka), sa nezastaví. Dve pravidlá drop po uvoľnení zostávajú. |
| **Zablokovať zariadenie: Zablokovať Wi-Fi klienta podľa adresy MAC** | Wi-Fi klient sa už nemôže pripojiť do Wi-Fi siete, nech používa akúkoľvek adresu, a teraz je odpojený. | Pridá jednu položku do prístupového zoznamu Wi-Fi routera (`reject`, prvá v zozname, označená `denis-<tag>-<id>`), potom klienta odstráni z registračnej tabuľky. Overené na novom zásobníku `wifi` s jedným prístupovým bodom pod správcom CAPsMAN. | `/interface/wifi/access-list print where comment~"denis-"` a `/interface/wifi/registration-table print` | Drôtové zariadenia a vlastné rozhrania routera sú odmietnuté. Telefón so súkromnou (náhodnou) MAC sa môže znova pripojiť pod inou adresou (plán upozorní). Starý `wireless` a starý CAPsMAN nie sú podporované. |
| **Ukončiť jeho relácie: Odstrániť otvorené spojenia zariadenia** | Každé spojenie, ktoré router pre adresu sleduje, sa teraz preruší. Zariadenie nie je zablokované a môže hneď otvárať nové. | Odstráni položky adresy z tabuľky spojení (zdroj, cieľ a strana odpovede). Overené na skutočnom vybavení, s vypnutým voľným sledovaním TCP a pravidlom drop-invalid (plán upozorní, keď chýbajú). | `/ip firewall connection print where src-address=<address>` pred a po | Nedá sa vrátiť a nič neblokuje. Bežiaci prúd TCP sa naozaj preruší len vtedy, keď router zahadzuje neplatné pakety (pozri *Ukončiť relácie: čo musí mať router*). |
| **Ukončiť jeho relácie: Odpojiť Wi-Fi klienta** | Wi-Fi klient je teraz vyhodený z prístupového bodu. | Odstráni riadok klienta z registračnej tabuľky Wi-Fi. Overené na novom zásobníku `wifi` s CAPsMAN. | `/interface/wifi/registration-table print` | Nič neblokuje: mnoho zariadení sa hneď pripojí znova, čo je normálne, nie zlyhanie. |
| **Dať zariadenie do karantény** | Zariadenie sa dá do karanténneho zoznamu adries. Čo to znamená, určuje **vaše** firewallové pravidlo: zvyčajne sa zahadzuje všetko okrem DHCP, DNS, NTP a nápravného servera. | Pridá adresu do zoznamu adries, ktorý ste uviedli pre karanténu (predvolene `denis-quarantine`), a odstráni jej otvorené spojenia. **Nevytvára žiadne pravidlo.** Overené na skutočnom vybavení s ručne vytvoreným pravidlom drop pred fast-track. | `/ip firewall address-list print where list=denis-quarantine` a `/ip firewall filter print where src-address-list=denis-quarantine` | Bez vášho pravidla položka zoznamu nič nerobí. Pravidlo musí stáť pred fast-track pravidlom, inak sa už otvorené spojenia neprerušia. DENIS vaše pravidlá nekontroluje. |

Každá akcia sa končí prečítaním routera späť. *Uvoľniť*, koniec času a úloha vypršania odstraňujú len objekty, ktorých komentár nesie vlastnú značku DENIS pre tú akciu, a nikdy sa nedotknú inej položky, ani s menom ako od DENIS. Blokovanie, ktoré ste na routeri odstránili ručne, nahlási ďalšie úplné spätné čítanie ako *Zmenené mimo DENIS* (po reštarte sa to čítanie deje o dve minúty neskôr, potom každú hodinu).

## Blokovanie domény (4.5, Experimentálne)

Označenia dôkazov pre túto časť: **zdokumentované** (na zverejnených stránkach výrobcu), **najlepší odhad** (z produktu alebo kódu iných ľudí, neskontrolované na zverejnenej stránke), **overené** (vyskúšané na skutočnom vybavení, s dátumom). **Nič v tejto časti nie je overené**; bolo to postavené a vyskúšané len proti simulovanému zariadeniu DENIS, preto je akcia Experimentálna a potrebuje oba laboratórne prepínače.

**Čo DENIS zapisuje** (metóda `dns_static`): statický záznam DNS (`ip/dns/static`) pre meno s `type=FWD`, `forward-to` = prvý DNS server, ktorý router používa, `match-subdomain=yes` pri *a všetko pod ním*, `address-list` = **vlastný zoznam mien DENIS** `<block list>-names` (nikdy zoznam blokovania hostiteľov, ktorého dve pravidlá zahadzujú oba smery), s komentárom `denis-<tag>-<id> DENIS managed; owner <tag>; ...`. Prvé blokovanie mena vytvorí aj reťazec DENIS s tým istým menom: skok navrchu reťazca forward pre prevádzku **na** adresu v zozname mien (`dst-address-list`), potom v reťazci jedno pravidlo `return` na každú adresu, ktorá sa nikdy nezahadzuje (súkromné, zdieľané, loopback, link-local, multicastové a rezervované rozsahy IPv4, *protected addresses* a *protected networks* konektora, vlastné DNS servery routera a známe verejné resolvery), potom jedno pravidlo `drop`. `return` sa vracia do reťazca forward pod skokom, takže na tú prevádzku stále platia vaše vlastné pravidlá a ostatné pravidlá DENIS. Uvoľnenie zmaže záznam a uvoľnenie posledného blokovania mena odstráni skok aj reťazec. Potrebuje *Povoliť DENIS vytvárať zakazujúce pravidlá*. Statického záznamu pre to isté meno, ktorý DENIS nevytvoril, ani pravidla v reťazci DENIS, ktoré DENIS nevytvoril, sa nikdy nedotkne a akcia je odmietnutá.

**Adresy, na ktoré sa meno prekladá.** Keďže meno na adresy prekladá router, plán meno preloží teraz a odmietne blokovanie, keď ktorákoľvek odpoveď je adresa, ktorú DENIS nikdy neblokuje (súkromná, interná alebo špeciálna, chránená adresa, adresa DENIS, relácie administrátora alebo routera, alebo DNS resolver), a adresy vypíše. Plán tiež hovorí, že adresy sa môžu po uplatnení blokovania zmeniť: pravidlá return vyššie sú to, čo bráni, aby sa neskoršia odpoveď toho druhu zahodila. Od 4.6.2 je meno, ktoré DENIS pri pláne alebo použití nedokáže preložiť, odmietnuté a hodinová kontrola prekladá mená aktívnych blokovaní znova a oznámi to, ktorého meno sa teraz prekladá na takú adresu (raz pre každú sadu adries); blokovanie zostáva v platnosti, kým ho človek neuvoľní, nech ho vytvoril ktokoľvek, a pravidlá `return` medzitým bránia zahodeniu takej adresy. Hodinové spätné čítanie posudzuje blokovanie mena podľa toho, čo vlastní DENIS: chýbajúci označený statický záznam DNS znamená, že blokovanie je preč; vypnutý záznam, záznam napájajúci iný zoznam alebo so zmeneným nastavením subdomény sa hlási ako odchýlka (blokovanie zostáva v účinnosti, upozornenie povie, čo sa líši, a uvoľnenie stále záznam odstráni). Keď sa dnešná sada ponechávaných adries rozrástla (pridaná chránená adresa alebo sieť, zmenené DNS servery routera, napríklad nový resolver od poskytovateľa, alebo resolver pridaný do zoznamu DENIS), spätné čítanie hlási blokovanie ako zmenené a nezapisuje (4.6.0: kontrola len číta). Pri zapnutom *Povoliť DENIS vytvárať zakazujúce pravidlá* hodinová kontrola DENIS potom pridá chýbajúce pravidlá `return` do reťazca DENIS ako vlastný krok (zaznamenaný ako `reapply`, auditovaný `nac.reapplied`; pravidlo `return` len prepustí viac, takže netreba človeka), len kým je vynucovanie zapnuté, tento uzol je líder a žiadna aktualizácia DENIS nečaká na potvrdenie, a prečíta blokovanie znova. *Skontrolovať teraz* a *Vyriešené ručne* len čítajú. Reťazec, ktorý niekto zmenil (pravidlo, ktoré DENIS nevytvoril, vypnuté pravidlo, chýbajúci skok alebo pravidlo drop), sa hlási ako odchýlka: akcia zostáva v účinnosti, upozornenie povie, čo sa líši, DENIS ho nemení a uvoľnenie stále odstráni záznam.

**Čo robí:** všetkým zariadeniam za týmto routerom, ktoré ho používajú ako svoj DNS server.

**Čo nerobí:** funguje len pre mená, ktoré prekladá samotný router (*IP, DNS, allow remote requests* zapnuté a zariadenia nasmerované na router). Zariadenie s iným resolverom, šifrovaným DNS alebo priamym pripojením po adrese sa nezastaví (router meno nemôže poznať). Už naučené adresy zostávajú v zozname, kým neskončí ich DNS životnosť, **aj po uvoľnení**. Len IPv4. **Najlepší odhad, neskontrolované na zverejnenej stránke ani na routeri:** že `address-list` funguje na statickom zázname `FWD` v používanej verzii RouterOS a že sa naň vzťahuje `match-subdomain`.

**Čo sme vyskúšali:** simulovaný router v testoch DENIS (vytvorenie záznamu a reťazca a ich spätné čítanie, druhé meno zdieľajúce reťazec, uvoľnenie a odstránenie reťazca s posledným menom, odstránenie osirelých, cudzí záznam alebo pravidlo reťazca odmietnuté, žiadny DNS server odmietnutý, meno prekladajúce sa na súkromnú, chránenú alebo resolverovú adresu odmietnuté). Na skutočnom RouterOS nič. **Zdokumentované, nie overené:** že pravidlo `return` v reťazci, do ktorého sa skočilo, pokračuje v reťazci forward pod skokom (akcie `jump` a `return` filtra firewallu RouterOS); na routeri nevyskúšané.

## Ako funguje blokovanie hostiteľa (stará metóda, stále rovnaká)

Blokovanie jednej adresy IPv4 alebo IPv6 cez **REST API RouterOS 7.1+** routera (`https://<router>/rest/...`):

1. **Zabezpečí, že existujú dve pravidlá drop DENIS**, pre každú rodinu adries, a vytvorí ich, keď neexistujú: `chain=forward action=drop src-address-list=<list>` a `chain=forward action=drop dst-address-list=<list>`, každé s komentárom `DENIS managed (...)`, umiestnené **pred prvým existujúcim pravidlom** (navrchu reťazca forward).
2. **Pridá adresu** do zoznamu. Pri starých tlačidlách je komentár `DENIS <ledger id> <timestamp>`, pri nových akciách `denis-<tag>-<id> DENIS managed; ...`.
3. **Odstráni spojenia cieľa** z tabuľky sledovania spojení (`/ip/firewall/connection` alebo `/ipv6/firewall/connection`): sledované alebo fast-tracked spojenie nové pravidlo znova neposudzuje. Najprv odstráni tie fast-tracked, tabuľku prečíta znova a pokračuje, kým žiadne nezostane, najviac minútu. Keď niektoré zostanú, tabuľka sa nedá prečítať alebo router odstránenie odmietne, blokovanie zostáva v platnosti a dá sa uvoľniť, ale je „Nepotvrdené“ a povie prečo. Karanténa a blokovanie toku robia so svojimi spojeniami to isté.
4. **Prečíta späť** položku zoznamu a dve pravidlá. Až potom je blokovanie „Blokované“; inak je „Nepotvrdené“. Spätné
   čítanie tiež kontroluje, že nič nad dvoma pravidlami DENIS nemôže prevádzku adresy prepustiť: pravidlo `accept`,
   `fasttrack-connection`, `jump` alebo `return` reťazca **forward**. Pravidlá reťazcov `input` a `output` sa
   nepočítajú (nikdy nevidia prevádzku, ktorá prechádza routerom), ani vypnuté pravidlá, vlastné dynamické počítacie
   pravidlo RouterOS, ani pravidlá, ktoré zahadzujú alebo len zaznamenávajú. Predvolené pravidlá `accept in ipsec
   policy` a `accept out ipsec policy` sa počítajú len vtedy, keď má router platnú politiku IPsec. Keď je také
   pravidlo nad pravidlami DENIS, blokovanie zostáva „Nepotvrdené“ a kroky akcie pravidlo pomenujú. Hodinová kontrola
   blokovania a blokovania toku sa routera pýta aj na jeho fast-tracked spojenia. Kým je ešte otvorené také, ktoré by
   blokovanie malo zastaviť, akcia to povie a zostane aktívna. (Najlepší odhad, neoverené na routeri: že REST API
   filtruje spojenia podľa `fasttrack`.) Karanténa sa takto nekontroluje, lebo vaše vlastné pravidlá môžu také
   spojenie povoliť.

Odblokovanie odstráni položky DENIS tej adresy zo zoznamu a zoznam prečíta späť. Ak bolo vlastné pravidlo drop DENIS na routeri vypnuté, blokovanie je odmietnuté s vetou, ktorá to hovorí, namiesto tichej zmeny.

### Čo blokovanie hostiteľa pokrýva a čo nie

Dve pravidlá drop sedia v reťazci `forward`, takže blokovanie zastaví všetko, čo **prechádza routerom** z adresy alebo na ňu: internet a ostatné siete, ktoré router smeruje (zdokumentované: účel reťazca; internet bol overený, iné siete sa neskúšali). Nezastaví:

* **Prevádzku, ktorá neprechádza routerom.** Zariadenie na tom istom switchi alebo prístupovom bode, v tej istej sieti, hovorí so susedmi priamo, takže blokovanie cez router ho od nich neizoluje. Na odrezanie zariadenia od susedov dajte do karantény jeho port switcha (drôtové zariadenie) alebo použite karanténnu VLAN, alebo ho zablokujte na jeho prístupovom bode (Wi-Fi klient: prístupový bod, ktorý má vlastný konektor, alebo správca CAPsMAN).
* **Prevádzku na samotný router** (DHCP, DNS pýtané od routera, ping jeho adresy). Tie pakety patria do reťazca `input`, ktorého sa pravidlá DENIS nikdy nedotknú: zariadenie si ponechá adresu a môže sa routera stále pýtať na mená, ale nedostane sa na to, čo odpovede pomenúvajú.
* **Asociáciu Wi-Fi.** Prístupový bod za routerom o blokovaní nevie; zariadenie zostáva pripojené k Wi-Fi.

Vyskúšané 6. novembra 2026 na E50UG vlastníka (RouterOS 7.21.4) s klientom pripojeným cez samostatný prístupový bod MikroTik (cAP lite): jeho prevádzka sa zastavila do približne dvoch až troch sekúnd, počítadlá pravidla `drop from list` rástli a uvoľnenie obnovilo prevádzku do približne dvoch až troch sekúnd a nechalo zoznam prázdny.

## Pravidlo toku a kam ide

Blokovanie toku zapíše jedno pravidlo (dve, keď sa blokujú oba smery: druhé je `denis-<tag>-<id>-r`) s `chain=forward action=drop src-address=<src> dst-address=<dst>`, plus `protocol` a `dst-port`, keď ich tok má. DENIS žiada RouterOS, aby ho dal pred prvé pravidlo tabuľky filtrov (`place-before`), prečíta tabuľku späť a skontroluje, že žiadne pravidlo pred ním nemôže tok prepustiť (rovnaká kontrola ako pri pravidlách blokovania hostiteľa vyššie). Router, ktorý `place-before` ignoruje, je raz požiadaný pravidlo presunúť; ak pravidlo stále nie je navrchu, DENIS ho odstráni a akcia skončí ako *zlyhalo*. Pravidlá navrchu sú nad predvoleným pravidlom `fasttrack-connection`, čo je to, čo umožňuje pravidlu drop vidieť pakety spojení, ktoré boli predtým fast-tracked. DENIS tiež odstráni otvorené spojenia toku z tabuľky spojení (len položky medzi dvoma adresami a toho protokolu a portu; spojenie, ktoré prišlo cez presmerovanie portu, sa rozpozná podľa vnútornej adresy a portu, ktoré naň odpovedajú), pretože nadviazané alebo fast-tracked spojenie nové pravidlo znova neposudzuje.

RouterOS kontroluje reťazec forward **po cieľovom NAT a pred zdrojovým NAT**: cieľ za presmerovaním portu sa porovnáva podľa vnútornej adresy a zdroj za maskarádou podľa adresy pred prekladom.

## Vypnutie portu: čo DENIS odmietne

DENIS koná len na porte uvedenom v *Interfaces, Ethernet* a len po prečítaní routera. Odmietne a nič nepošle, keď port:

* je členom rozhrania bonding (agregácia liniek);
* má IP adresu alebo je rozhraním DHCP klienta či PPPoE klienta (smerovaný alebo uplink port);
* má na sebe videného suseda (LLDP, MNDP alebo CDP: linka na iné sieťové vybavenie);
* je tagovaný na bridge VLAN, nesie rozhranie VLAN alebo je portom mostíka, ktorý prijíma tagované rámce (trunk);
* je port, cez ktorý sa dosahuje DENIS: DENIS nájde rozhranie pripojenej siete, v ktorej je adresa DENIS, alebo trasu k nej, a keď je to mostík, vyhľadá hostiteľa DENIS v ARP tabuľke a tabuľke hostiteľov mostíka, aby našiel presný port; ak ho nenájde, každý port toho mostíka je odmietnutý;
* je portom predvolenej brány, nájdeným rovnako (IPv4 a, kde má router balík IPv6, IPv6);
* je už vypnutý, neexistuje, alebo jeho meno obsahuje niečo iné než písmená, číslice, bodky, pomlčky a podčiarkovníky.

Keď niektoré z týchto čítaní zlyhá, DENIS odmietne („could not tell“); nikdy nepredpokladá, že port je obyčajný prístupový port. Kontrola sa robí, keď si vyžiadate plán, a znova tesne pred zápisom. Meno portu treba napísať do potvrdenia. Port zostáva v konfigurácii routera vypnutý, aj po reštarte, kým sa znova nezapne.

## Ukončiť relácie: čo musí mať router

*Ukončiť relácie* odstráni záznamy adresy z tabuľky spojení routera. Bežiaci prúd TCP tým samým neskončí: kým je zapnuté **voľné sledovanie TCP**, RouterOS vytvorí nový záznam, keď príde ďalší paket prúdu, a prúd, ktorý router už nesleduje, sa zastaví len vtedy, keď jeho pakety zahodí pravidlo **drop invalid**. Na takto nastavenom routeri sa potvrdilo, že odstránenie záznamov ukončí nadviazanú SSH reláciu (RouterOS 7.21.4, E50UG):

`/ip firewall connection tracking set loose-tcp-tracking=no`
`/ip firewall filter add chain=input action=drop connection-state=invalid place-before=0`
`/ip firewall filter add chain=forward action=drop connection-state=invalid place-before=0`

Predvolená konfigurácia RouterOS už má dve pravidlá drop-invalid (*defconf: drop invalid*); router, ktorý bol resetovaný alebo postavený bez nej, ich nemá. Od 4.2.1 plán *Ukončiť relácie* číta obe nastavenia a ukáže upozornenie, ktoré zaškrtnete, keď je voľné sledovanie zapnuté alebo v reťazci input či forward chýba zapnuté pravidlo drop-invalid (upozornenie hovorí, ktoré); keď sa router nedá prečítať, upozornenie to povie a plán stále funguje. *Testovať pripojenie* ukazuje rovnaké upozornenie. Automatické akcie upozornenie nikdy neprijmú.

DENIS hlási, čo urobil: „removed N of M connection records“ v krokoch a „no connection records for this address“ len keď žiadne neboli. Aj s nastaveniami vyššie je **Zablokovať zariadenie spoľahlivý spôsob, ako prerušiť relácie**: zároveň bráni adrese otvárať nové.

## Čo nerobí

* **Žiadne blokovanie drôtových zariadení podľa MAC.** Akcie so zoznamom adries odmietnu cieľ len s MAC. Blokovanie podľa MAC na vrstve 2 (`/interface/bridge/filter`, hostitelia mostíka) nie je súčasťou tohto konektora. Akcie Wi-Fi nižšie používajú MAC adresu, len pre Wi-Fi klientov.
* **Zastaví sa len prevádzka, ktorá prechádza reťazcom `forward` routera.** Dve zariadenia hovoriace vnútri jedného mostíka alebo switcha bez bridge-firewall (`use-ip-firewall`) sa k nemu nikdy nedostanú a prevádzka, ktorú switch čip routera preposiela hardvérovo (hardware offload), sa k firewallu v CPU vôbec nedostane. Blokovanie sleduje adresu: DHCP prenájom môže adresu neskôr presunúť na iné zariadenie, preto tesne pred blokovaním potvrďte, že adresa je stále tá správna.
* **Nespravuje ostatné firewallové pravidlá, NAT, DHCP ani používateľov routera.**
* **Nevytvára používateľa, skupinu ani certifikát** (nižšie) a nezapína službu `www-ssl`.

## Nastavenie na routeri

Príkazy sú CLI RouterOS (Terminal vo WinBoxe alebo SSH); to isté sa dá urobiť vo WinBoxe. Skôr než sa na ne spoľahnete, overte ich v dokumentácii MikroTik pre svoju verziu RouterOS.

1. **Certifikát pre `www-ssl`.** RouterOS nemá na `www-ssl` predvolene žiadny certifikát. Vytvorte samopodpísaný, ktorý pomenúva adresu, na ktorú sa DENIS pripája:
   `/certificate add name=denis-rest common-name=192.168.88.1 subject-alt-name=IP:192.168.88.1 days-valid=3650 key-usage=key-cert-sign,crl-sign,digital-signature,key-encipherment,tls-server`, potom `/certificate sign denis-rest`.
2. **Zapnite službu** s tým certifikátom, dostupnú len z DENIS:
   `/ip service set www-ssl certificate=denis-rest disabled=no address=<DENIS address>/32`
   (REST API sa obsluhuje na porte `www-ssl`, predvolene 443; obsluhuje ho aj obyčajné `www`, ale DENIS hovorí len HTTPS).
3. **Skupina a používateľ s najmenšími oprávneniami.** Politiky, ktoré DENIS potrebuje, sú **`read`, `write` a `rest-api`**: `read` na čítanie, `write` na zoznam adries, filtrovacie pravidlá, tabuľku spojení a porty Ethernet, `rest-api` na používanie REST API vôbec. `policy` (správa používateľov a skupín) a `test`, `ssh`, `winbox` a ostatné netreba. Toto je sada použitá pri teste na E50UG. Ak router odpovie HTTP 403, najprv skontrolujte `address=` používateľa; až potom pridávajte po jednom `api` a potom `web` a povedzte nám, ktorá bola potrebná.
   `/user group add name=denis-api policy=read,write,rest-api`
   `/user add name=denis group=denis-api password=<a long random password> address=<DENIS address>/32`
4. **Karanténa (voliteľná).** Vytvorte druhý zoznam adries pre karanténu (môže byť prázdny) a **vlastné firewallové pravidlá**, ktoré ho používajú: povoľte, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zahoďte, nad pravidlami, ktoré by ho inak prepustili. DENIS ich nikdy nevytvára. Meno zoznamu zadajte do *Názov karanténneho zoznamu adries (voliteľné)*. Ak ho necháte prázdny, karanténa je vypnutá.
5. **V DENIS** (*Sieť → Sieťové prvky → + Pridať konektor… → MikroTik RouterOS (zoznam adries)*): **Základná URL (služba www-ssl)** `https://<router address>` (pridajte `:port`, ak ste ho zmenili), **Používateľ REST API** a **Heslo** (uložené zapečatené ako `nac.mikrotik.password`), **názov zoznamu adries** (predvolene `denis-blocked`), adresy, ktoré sa nikdy neblokujú, a nastavenia TLS nižšie. Použite **Testovať pripojenie**: prečíta identitu, verziu a vlastné adresy routera a pravidlá DENIS a nič nezapisuje.
6. **Blokovanie tokov:** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS na tomto routeri zapisuje filtrovacie pravidlá. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne pravidlo toku nevytvorí. Jeho zapnutie vyžaduje znova vaše heslo a zapisuje sa do auditného záznamu. Nesprávne pravidlo drop môže odrezať prevádzku.
7. **Vypnutie portu:** ako názov zariadenia portu použite názov tohto konektora (alebo identitu routera) a názov portu, napríklad `ether3`.

## TLS

RouterOS dodáva samopodpísané certifikáty, preto DENIS ponúka dva spôsoby:

* **Pripnutý certifikát (odporúčané).** Nechajte *Overovať TLS certifikát* zaškrtnuté a vložte certifikát routera (PEM) do *Pripnutý certifikát routera*. Exportujte ho na routeri cez `/certificate export-certificate denis-rest type=pem` (vytvorí `cert_export_denis-rest.crt` vo *Files*) a súbor otvorte ako text. S pripnutím DENIS dôveruje **len** tomu certifikátu. Certifikát musí pomenúvať adresu v Základnej URL (`subject-alt-name=IP:...` vyššie), inak je spojenie odmietnuté.
* **Vypnuté overovanie.** V laboratóriu odškrtnite *Overovať TLS certifikát*. Spojenie je šifrované, ale neoverené.

Zmena Základnej URL, nastavení TLS alebo pripnutého certifikátu pri zachovanom uloženom hesle potrebuje vaše heslo do DENIS (rovnaké pravidlo ako pre každý konektor).

## Prihlasovacie údaje

Meno používateľa (obyčajná konfigurácia) a heslo (`nac.mikrotik.password`), posielané ako HTTP Basic overenie pri každej požiadavke. Heslo sa nikdy nezaznamenáva, neaudituje ani nevracia.

## Čo DENIS zaznamenáva

Riadok účtovnej knihy sa zapíše skôr, než sa čokoľvek zmení (`unconfirmed`), auditný záznam skôr, než sa konektora dotkne, a auditný záznam výsledku nesie identitu routera a verziu RouterOS. Každý krok akcie (pravidlo vytvorené, pravidlo presunuté, kontrola navrchu, spojenia odstránené, port vypnutý) sa zaznamenáva so svojím výsledkom. Zápis, ktorého odpoveď sa stratila (časový limit, reset, 5xx), sa prečíta späť a zaznamená ako `unconfirmed`, ak spätné čítanie nesúhlasí; jednoznačné odmietnutie (4xx) po skoršom kroku sa kompenzuje (skoršie kroky sa vrátia) a akcia skončí ako *zlyhalo* alebo *čiastočná* a stále uvoľniteľná, ak je odmietnuté aj vrátenie.

## Odmietnutia špecifické pre tento konektor

**Vlastné adresy** routera (IPv4 z `/ip/address`, IPv6 z `/ipv6/address`; ak sa nedajú prečítať, blokovanie je odmietnuté), pri blokovaní toku aj konca toku a aj pri ukončovaní relácií; adresa v Základnej URL, keď ide o doslovnú IP, adresa, z ktorej samotný DENIS posiela smerom k routeru, zoznam *Tieto IP adresy nikdy neblokovať*, RouterOS starší než 7.1 (bez REST API), vypnuté alebo neplatné pravidlo drop DENIS a položka zoznamu pre adresu, ktorú DENIS nevytvoril.

## Keď sa blokovanie na routeri zmení (4.5)

Hodinová kontrola a **Skontrolovať** rozlišujú blokovanie, ktoré je preč, od toho, ktoré je len oslabené. *Preč* (zavreté ako odstránené
mimo DENIS) len vtedy, keď vlastný objekt DENIS už tam nie je: označená položka zoznamu adries, pravidlo (pravidlá) drop
blokovania toku, označená položka prístupového zoznamu Wi-Fi. Keď objekt stále je, ale už neplatí, akcia zostáva
v účinnosti s upozornením a jej uvoľnenie objekt stále odstráni:

* blokovanie hostiteľa, ktorého položka je v zozname, kým jedno z dvoch pravidiel drop DENIS chýba alebo je vypnuté;
* blokovanie toku, ktorého pravidlo už nie je prvé v reťazci forward, bolo zmenené alebo vypnuté, alebo zostal len jeden z jeho dvoch
  smerov;
* Wi-Fi blokovanie, ktorého klient je znova pripojený (prepustí ho položka nad položkou DENIS alebo iný zásobník Wi-Fi) alebo
  ktorého položka bola vypnutá.
* blokovanie mena, ktorého statický záznam DNS bol vypnutý, presunutý do iného zoznamu adries alebo mu bolo zmenené nastavenie
  subdomény (záznam stále je, takže uvoľnenie ho stále odstráni).

Skôr než DENIS znova vytvorí svoje dve pravidlá drop (pretože ich niekto zmazal), odstráni zo zoznamu položky, ktoré
nesú jeho značku a ktorých riadok účtovnej knihy je prečítaný a skončil (položka, ktorej riadok chýba, nedá sa prečítať alebo ktorej meno
nenesie id akcie, sa nechá na mieste): znova vytvorené pravidlo by ich blokovalo ešte raz bez akcie, ktorá by
to ukončila. Každý zápis do routera drží ten router, takže dve akcie si na zdieľanom reťazci, pravidlách ani poradí prístupového
zoznamu nikdy neprekladajú prácu; druhá kópia pravidla drop DENIS v reťazci mien je jeho vlastná a ďalšie blokovanie mena ju odstráni.
Uvoľnený port sa nájde podľa id rozhrania zaznamenaného pri blokovaní, takže port sa zapne aj po premenovaní routera, konektora alebo portu. Uvoľnenie
Wi-Fi blokovania číta aj prístupový zoznam zaznamenaný pri blokovaní a prístupový zoznam, ktorý sa nedá prečítať, uvoľnenie zastaví
bez zmeny (za preč sa počíta len ponuka, ktorú router už nemá). Pravidlo toku pod menom DENIS, ktorého komentár
stratil značku DENIS, sa neodstráni: uvoľnenie to povie; odstráňte ho ručne a akciu označte ako vyriešenú.

## Odstránenie všetkého ručne

* Položky: `/ip firewall address-list remove [find comment~"^DENIS"]` a `... [find comment~"^denis-"]` (a `/ipv6 firewall address-list ...`).
* Pravidlá: `/ip firewall filter remove [find comment~"^DENIS managed"]` a `... [find comment~"^denis-"]` (a `/ipv6 firewall filter ...`).
* Port: `/interface ethernet enable ether3`.
* Wi-Fi položky: `/interface wifi access-list remove [find comment~"^denis-"]`, `/interface wireless access-list remove [find comment~"^denis-"]` a `/caps-man access-list remove [find comment~"^denis-"]`.

## Overené a neoverené

* **Na skutočnom E50UG (RouterOS 7.21.4), 6. novembra 2026, pre klienta za prístupovým bodom:** zablokovanie zariadenia cez zoznam adries zastavilo prevádzku iPhonu pripojeného k samostatnému prístupovému bodu MikroTik (cAP lite) zapojenému káblom do LAN routera do približne dvoch až troch sekúnd, počítadlá pravidla drop rástli a uvoľnenie obnovilo prevádzku do približne dvoch až troch sekúnd a nechalo zoznam prázdny (pozri *Čo blokovanie hostiteľa pokrýva a čo nie*).
* **Na skutočnom E50UG (RouterOS 7.21.4):** zablokovanie toku (pravidlo drop navrchu, prevádzka zablokovaná, počítadlá potvrdzujú zahodenia,
  vypršanie pravidlo odstránilo a obnovilo prevádzku); zablokovanie zariadenia (v platnosti, pravidlá pred fasttrack, tisíce paketov
  zahodených, vypršanie obnovilo klienta a nechalo zoznam prázdny; spätné čítanie sa hlásilo ako neúspešné, pozri vyššie);
  karanténa podľa adresy s ručne vytvoreným pravidlom pred fasttrack (v platnosti so spätným čítaním, ručné uvoľnenie obnovilo hneď,
  predĺženie fungovalo, opakovaná karanténa odmietnutá ako konflikt, vypršanie); prepínač *Povoliť DENIS vytvárať
  zakazujúce pravidlá* vynucovaný serverom. 21. októbra 2026, s opraveným spätným čítaním:
  zablokovanie zariadenia potvrdené a uvoľnené a ukončenie relácií (otvorená relácia SSH bola prerušená, s predpokladmi, ktoré
  menuje plán). **Zatiaľ neurobené:** vypnutie portu, stratené
  odpovede, reštart, súbežná úprava, 24-hodinové držanie, opakované cykly. Výsledok: zablokovanie zariadenia, blokovanie
  toku, karanténa podľa adresy a ukončenie relácií sú overené; vypnutie portu a blokovanie domény nie.
* **Vo vlastných testoch DENIS proti simulovanému REST serveru RouterOS cez TLS:** postupnosť požiadaviek, tvar pravidiel (len forward, len drop, navrchu reťazca, vytvorené raz), komentáre položky a pravidiel, idempotentné druhé blokovanie, odstraňovanie spojení pre všetky štyri polia adries a pre vlastné spojenia toku, odblokovanie, ktoré nechá pravidlá blokovania hostiteľa, karanténa, ktorá nezapíše žiadne pravidlo, kontrola polohy a záložný presun, pravidlo, ktoré sa nedá dať navrch a odstráni sa, cudzí objekt pod menom DENIS odmietnutý a nikdy sa nedotknutý, odmietnutý zápis po skorších krokoch (kompenzovaný alebo čiastočný), stratená odpoveď (prečítaná späť, uvoľniteľná), odmietnutia portov jedno po druhom, napísané meno portu, vypnutie a zapnutie portu, odmietnutie vlastných adries routera, pripnutý certifikát, zlyhania overenia a oprávnení, 4xx, 5xx a časové limity, cesty IPv6, osirelé nájdené podľa značky a odstránené len vtedy, keď ju nesú.

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* **`place-before` v REST `PUT`** na `ip/firewall/filter` umiestni pravidlo pred dané pravidlo. Ak nie, DENIS skúsi `POST ip/firewall/filter/move` s `numbers` a `destination` a skontroluje znova.
* **Hardware offload a fast-track.** Prevádzka, ktorú switch čip preposiela hardvérovo, a fast-tracked spojenia môžu obísť firewall v CPU; DENIS sledované spojenia odstráni, ale nedokáže zastaviť hardvérovo preposielaný tok medzi dvoma portami jedného mostíka.
* `PATCH interface/ethernet/<id>` s `disabled=true` (a `false`) port vypne a zapne a `disabled` sa číta späť ako `true` alebo `false`.
* `GET` s `name=`, `interface=`, `address=` alebo `mac-address=` filtruje riadky.
* `ip/neighbor` vypisuje susedov LLDP, MNDP a CDP s rozhraním, na ktorom boli videní, a sused obyčajného hostiteľa (nie sieťového vybavenia) môže port vydávať za infraštruktúru; DENIS potom odmietne, nikdy naopak.
* Riadky `ip/route` nesú `immediate-gw` (`<address>%<interface>` alebo meno rozhrania) a `dst-address` a `active=true` vyberá aktívne.
* `interface/bridge/host` vypisuje port, na ktorom bola MAC adresa naučená, v `on-interface` a tabuľka susedov IPv6 je `ipv6/neighbor`.
* RouterOS prijíma dopyt `.proplist` a JSON s reťazcovými hodnotami, ktorý kód číta, a 404 pri mazaní znamená, že objekt je už preč.
* Pole komentára prijme 255-znakovú značku.

## Obmedzenia

* Klasifikácia portov číta vždy trasy a adresy IPv4, IPv6 len tam, kde má router balík IPv6. Router, ktorého jediná cesta von je niečo, čo DENIS nevie vyriešiť, je odmietnutý pre každý port, ktorý by mohol byť v ceste.
* Presun do prístupovej VLAN nie je postavený.
* IPv4 a IPv6 sú podporované pre blokovanie hostiteľa, karanténu, blokovanie tokov a ukončovanie relácií.

## Wi-Fi: klienti, prístupové body, blokovanie a odpojenie

Od 4.4 konektor dokáže čítať Wi-Fi klientov a prístupové body routera RouterOS a zablokovať alebo odpojiť Wi-Fi klienta. Blokovanie podľa MAC, jeho uvoľnenie a odpojenie sú **overené** na novom zásobníku `wifi` s jedným prístupovým bodom pod správcom CAPsMAN (4.5) a nepotrebujú laboratórny prepínač. Na starom zásobníku sú odmietnuté, pokiaľ nie sú zapnuté oba laboratórne prepínače (*Povoliť experimentálne konektory (laboratórne použitie)* a *Povoliť experimentálne akcie (laboratórne použitie)* v *Nastavenia → Politika reakcie*). Čítanie je *Experimentálne* a za vlastným zaškrtnutím. Kde táto stránka hovorí „zdokumentované“, zdrojom sú stránky pomoci MikroTik (stránky RouterOS WiFi, REST API a CAPsMAN); kde hovorí „assumed“, bod pochádza z príkazov konzoly alebo odpovedí na fórach a treba ho overiť na routeri.

### Dva zásobníky Wi-Fi

RouterOS 7 má dva zásobníky Wi-Fi. DENIS podporuje nový balík `wifi` (ten, ktorý sa dodáva na súčasných prístupových bodoch MikroTik a jediný vyskúšaný na skutočnom vybavení). Starý balík `wireless` a starý CAPsMAN **nie sú podporované**: kód pre ne existuje a bol testovaný len proti simulovanému routeru, môže a nemusí fungovať a neponúka sa ako podporovaný spôsob prevádzky DENIS. Od 4.5 plán odmietne blokovanie alebo odpojenie klienta, ktorého DENIS nájde na starom zásobníku, pokiaľ nie sú zapnuté oba laboratórne prepínače. Tabuľka uvádza, čo každý zásobník používa:

| | Nový balík `wifi` | Starý balík `wireless` |
|---|---|---|
| Rozhrania | `/interface/wifi` | `/interface/wireless` |
| Registrovaní klienti | `/interface/wifi/registration-table` (zdokumentované: `mac-address`, `interface`, `ssid`, `signal`, `uptime`, `tx-rate`, `rx-rate`) | `/interface/wireless/registration-table` (assumed, že nesie rovnaké polia; signál môže byť zapísaný `-62dBm@5GHz`) |
| Prístupový zoznam | `/interface/wifi/access-list`, `action=reject` (zdokumentované: `accept`, `reject`, `query-radius`; vyhráva prvé zodpovedajúce pravidlo; implicitné reject neexistuje) | `/interface/wireless/access-list`, `authentication=no` a `forwarding=no` (z odpovedí na fórach, platí, kým má rozhranie `default-authentication=yes`) |
| CAPsMAN | V tom istom balíku: `/interface/wifi/capsman/remote-cap` (zdokumentované: `identity`, `base-mac`, `address`, `board-name`) | Starý CAPsMAN: `/caps-man/remote-cap`, `/caps-man/registration-table`, `/caps-man/access-list` (zdokumentované: `accept`, `reject`, `query-radius`) |
| Názvy balíkov, ktoré DENIS hľadá | `wifi-qcom`, `wifi-qcom-ac`, `wifiwave2` (assumed) | `wireless` |

DENIS zisťuje, ktorý zásobník router má, z `/system/package` (vypnutý balík sa nepočíta). Router môže mať oba. Keď sa zoznam balíkov nedá prečítať, čítanie vyskúša oba a ignoruje ten, ktorý chýba; akcie odmietnu, pretože musia vedieť, kde klient je.

### Mnoho prístupových bodov: použite CAPsMAN, jeden konektor

Ak prevádzkujete mnoho prístupových bodov MikroTik, spôsob, ako ich pokryť **jedným** konektorom, je CAPsMAN: prístupové body (CAP) spravuje jeden router (správca) a DENIS číta a koná cez konektor toho správcu. CAP nepotrebuje vlastný konektor.

* **Starý CAPsMAN** (`/caps-man`) spravuje prístupové body s balíkom `wireless`. **Nový CAPsMAN** (`/interface/wifi/capsman`) spravuje prístupové body s balíkom `wifi` (`wifi-qcom`, `wifi-qcom-ac`; `wifiwave2` pred RouterOS 7.13). Zdokumentované: manuál MikroTik k novému CAPsMAN pokrýva balíky `wifi-qcom` a `wifi-qcom-ac` a balík `wireless` nemôže bežať spolu s `wifi-qcom` na jednom routeri (help.mikrotik.com, stránky WiFi a Packages).
* **Ktorý balík potrebuje samotný router správcu**: vyskúšané v laboratóriu na hEX (E50UG, RouterOS 7.21.4), ktorého jediný balík je `routeros`: ponuka `/interface/wifi/capsman` tam je a hAP ax lite (RouterOS 7.20.8) sa k nemu pripojil ako CAP, bol nakonfigurovaný a telefón sa cez neho pripojil a dostal adresu zo siete správcu. Od 4.4.3 DENIS hľadá ponuku `/interface/wifi` aj vtedy, keď nie je pomenovaný žiadny Wi-Fi balík, takže taký správca sa nehlási ako „no Wi-Fi package“. Blokovanie podľa MAC, jeho uvoľnenie a odpojenie klienta, ktorý je na CAP nového balíka, fungujú cez prístupový zoznam a registračnú tabuľku správcu: overené s jedným prístupovým bodom pod správcom (4.5); nastavenie s viacerými prístupovými bodmi sa neskúšalo.
* **Nastavenie nového CAPsMAN** (kroky, ktoré fungovali v laboratóriu, správca RouterOS 7.21.4, CAP hAP ax lite): na správcovi `/interface/wifi/capsman set enabled=yes interfaces=bridge`, profil `security`, `configuration` s SSID, `security` a `datapath.bridge=bridge` a pravidlo `provisioning` s `action=create-dynamic-enabled`; na CAP `/interface/wifi/cap set enabled=yes discovery-interfaces=bridge` a `/interface/wifi set wifi1 configuration.manager=capsman` (CAP, ktorý stále má miestnu konfiguráciu *Quick Set > Home AP*, si ponechá svoje SSID a neprevezme sa); ak sa rádio na správcovi ukazuje (`/interface/wifi/radio print`), ale žiadne SSID sa nevysiela, `/interface/wifi/radio provision 0`. V laboratóriu sa rozhranie Wi-Fi CAP nedostalo do svojho mostíka cez `datapath.bridge` a klienti nedostali adresu, kým sa na CAP nepridalo `/interface/bridge/port add bridge=bridge interface=wifi1`; skontrolujte tam `/interface/bridge/port print`.
* **Samostatný** prístupový bod (RouterOS s vlastným rádiom, nie pod CAPsMAN) zatiaľ potrebuje vlastný konektor. Každý je normálny konektor s tým istým REST používateľom. Hromadný spôsob ich pridávania zatiaľ nie je.
* Router **bez balíka Wi-Fi** (napríklad hEX) nemá vlastného Wi-Fi klienta. Keď ho DENIS prečíta a zistí to, *Reagovať* uvádza *Zablokovať Wi-Fi klienta podľa adresy MAC* a *Odpojiť Wi-Fi klienta* toho konektora pod „not available“ s dôvodom „no Wi-Fi package“ a nikdy ich nepredvyberá. Pred prvým čítaním nie je nič známe a možnosti sa zobrazujú ako zvyčajne; plán stále odmietne s tou istou vetou.

### Čítanie klientov a prístupových bodov

Vo formulári konektora zaškrtnite *Čítať Wi-Fi klientov a prístupové body tohto routera (iba na čítanie, Experimentálny)* (pre konektor vytvorený pred 4.4 je vypnuté a pre nový zapnuté). DENIS potom číta každých 120 sekúnd, len požiadavkami `GET`, s tým istým používateľom a heslom ako ostatné akcie. Vypisuje:

* **Klientov:** MAC adresu, IP adresu (z ARP tabuľky routera a DHCP prenájmov, keď ich má), meno hostiteľa (z prenájmu), SSID, signál, rozhranie Wi-Fi a prístupový bod (samotný router alebo CAP). Drôtoví klienti sa nevypisujú a nič sa nevymýšľa: pole, ktoré router nedal, zostáva prázdne.
* **Prístupové body:** CAP správcu CAPsMAN (identita, základná MAC, adresa, doska), visiace pod routerom, ktorý ich spravuje; a keď má router rádiá a žiadne CAP, samotný router ako prístupový bod. Samostatný prístupový bod visí na susedovi z `/ip/neighbor` (switch alebo router s MAC adresou), keď je presne jeden taký sused videný na porte, ktorý nie je rozhraním Wi-Fi; pri žiadnom alebo viacerých sa nadradený nekreslí.
* Na ktorom CAP je klient nového CAPsMAN, sa predpokladá z `radio-name` riadka alebo z MAC rádia jeho rozhrania oproti základnej MAC CAP (prvých päť oktetov); klient, ktorého DENIS nevie umiestniť, sa ukazuje na routeri.

Čítanie potrebuje pre používateľa politiku `read`. Údaje používajú rovnaké nastavenia pripojenia (pripnutie certifikátu alebo *Overovať TLS*) ako akcie. Čítanie je ohraničené: najviac 5000 klientov a 1000 prístupových bodov, časový limit na čítanie, limit veľkosti na odpoveď a čiastočné čítanie nikdy nevyvodí, že klient je preč.

### Zablokovať Wi-Fi klienta podľa MAC

1. DENIS nájde klienta v registračných tabuľkách (vlastné rádiá routera a cez CAPsMAN jeho CAP). Požiadavka len s IP sa preloží na MAC cez ARP tabuľku a DHCP prenájmy len vtedy, keď sa nájde presne jedna MAC; inak je odmietnutá.
2. Pridá jednu položku do prístupového zoznamu, ktorý klienta riadi, ako prvú položku (`place-before` prvej položky; to je zdokumentované pre firewallové pravidlá a predpokladané pre prístupové zoznamy): nový zásobník a starý CAPsMAN `action=reject`, miestne rádiá starého zásobníka `authentication=no forwarding=no`. Komentár začína `denis-<tag>-<id> DENIS managed; owner <tag>; ...`, ako pri položkách zoznamu adries. DENIS skontroluje, že položka je prvá; ak router `place-before` ignoroval, skúsi sa jeden presun (`POST .../move`, assumed); ak položka stále nie je prvá, odstráni sa a akcia zlyhá.
3. Odstráni riadok klienta z registračnej tabuľky, takže sa klient odpojí (zdokumentované). Samotná nová položka už asociovanú stanicu neodpojí, preto je tento krok súčasťou blokovania.
4. **Spätné čítanie:** položka je v zozname a MAC už nie je v registračných tabuľkách. **Uvoľnenie** (alebo koniec času) odstráni len položky, ktoré nesú značku DENIS pre tú akciu; každú inú položku, aj s menom ako od DENIS, nechá na pokoji.

Položka reject vždy začne platiť: nový zásobník nemá implicitné pravidlo reject, vyhráva prvé zodpovedajúce pravidlo a DENIS dáva svoju položku ako prvú. Ak sa akcia položky neskôr zmení alebo sa nad ňu dá položka, ktorá môže klienta pustiť dnu, kontrola povie, že blokovanie je oslabené (4.10.1); uvoľnenie položku aj tak odstráni. Ak prístupový zoznam už má pre tú MAC nejakú položku, ktorú DENIS nevytvoril, plán je odmietnutý. Telefón so súkromnou (náhodnou) MAC adresou dostane upozornenie, ktoré zaškrtnete: môže sa znova pripojiť s inou adresou.

**Odmietnuté** (plán povie prečo a nič sa nezapíše): MAC na zozname konektora *Nikdy neblokovať tieto adresy MAC (Wi-Fi klienti)*, niektoré z vlastných rozhraní routera, prístupový bod CAPsMAN alebo sused, ktorého router vidí, klient s adresou DENIS alebo routera, MAC, ktorá nie je pripojeným Wi-Fi klientom (drôtový klient alebo ten, ktorý tam nie je), IP adresa bez jedinej MAC a čokoľvek, čo DENIS nedokázal prečítať.

### Odpojiť Wi-Fi klienta

Odstráni riadok klienta z registračnej tabuľky (`DELETE /rest/interface/wifi/registration-table/<id>`, REST tvar zdokumentovaného `remove`). Nič neblokuje. Do krokov sa zapíše pohľad potom: klient je preč alebo sa hneď znova pripojil (normálne pre mnoho zariadení; nie zlyhanie). Ak router nenašiel žiadny riadok klienta na odstránenie a klienta stále uvádza, nič sa neodpojilo a akcia zlyhá.

### Nastavenie používateľa routera

Čítanie a akcie Wi-Fi používajú toho istého REST používateľa ako zvyšok tejto stránky: politiky skupiny `read,write,rest-api`. `read` číta tabuľky, `write` pridáva a odstraňuje položky prístupového zoznamu a riadky registrácie, `rest-api` je potrebné pre každé volanie REST. Nič ďalšie netreba (assumed; ak router odpovie HTTP 403, najprv skontrolujte *address* používateľa, ako vyššie, a potom nám povedzte, ktorá ďalšia politika bola potrebná). Pri účte len na čítanie čítanie funguje a každú akciu router odmietne.

### Obmedzenia

* Len prevádzka, ktorú prenášajú vlastné rádiá routera alebo jeho prístupové body CAPsMAN. Prístupový bod, ktorý CAPsMAN nespravuje, router nevidí (pridajte ho ako vlastný konektor, ak beží RouterOS).
* Klient na CAP *nového* balíka sa objaví v `/interface/wifi/registration-table` správcu a prístupový zoznam správcu sa naň vzťahuje: overené s jedným prístupovým bodom pod správcom (4.5), nie s viacerými.
* Blokovanie podľa MAC nezastaví zariadenie, ktoré sa pripojí s inou MAC adresou, a drôtové pripojenie toho istého zariadenia nie je dotknuté.
* Položka DENIS je prvá, takže žiadne skoršie pravidlo (napríklad `query-radius` alebo `ssid-regexp`) nemôže klienta vpustiť; pravidlá pod ňou sa nečítajú ani nemenia.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej a nič sa im nemení: ten istý blokovací zoznam, tie isté dve pravidlá drop, tie isté položky (komentár `DENIS <ledger id> <timestamp>`), tie isté riadky účtovnej knihy. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Záznamy nových akcií sa uvoľňujú cez zoznam akcií.

## Zmeny konfigurácie (4.6.0, Experimentálne)

Vypnuté, kým pre tento router nezaškrtnete *Upozorniť ma, keď sa zmení jeho konfigurácia (Experimentálne)*. Každých 15 minút DENIS číta
vlastnú históriu zmien konfigurácie routera (`GET /rest/system/history?.proplist=.id,time`) a jeho dobu behu
(`GET /rest/system/resource?.proplist=uptime`) používateľom konektora (len GET, nič sa nezapisuje) a hovorí, **že
sa konfigurácia medzi dvoma čítaniami zmenila aspoň raz**. Nikdy nečíta príkazy histórie ani to, kto ich
urobil. RouterOS uplatňuje zmenu okamžite, takže „neuložené“ neexistuje. RouterOS 6 nie je podporovaný (bez REST API).
Namerané na hEX E50UG s RouterOS 7.21.4 (overené); podrobnosti, obmedzenia a čo je stále otvorené:
[Zmeny konfigurácie](../config-changes.md#mikrotik-história-zmien-smerovača).

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Názov karanténneho zoznamu adries (voliteľné)**: Zoznam adries, ktorý ste vytvorili pre karanténu. DENIS do neho pridá zariadenie a znova ho vyberie, a nič iné: o tom, kam zoznam dosiahne, rozhodujú vaše vlastné firewallové pravidlá na routeri. DENIS preň nikdy nevytvára pravidlo. Ak ho necháte prázdne, karanténa je pre tento router vypnutá.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže pre každé blokovanie toku vytvoriť jedno pravidlo drop v reťazci forward tohto routera, navrchu tabuľky filtrov, označené denis-... a DENIS managed, a po skončení akcie ho znova zmazať. Povoľujúce pravidlo nikdy nevytvára a nikdy nepoužíva inú adresu než dvoch hostiteľov toku. Nesprávne pravidlo drop môže odrezať prevádzku: zapnite to len vtedy, ak to prijímate.
- **Upozorniť ma, keď sa zmení jeho konfigurácia (Experimentálne)** (4.6.0): Predvolene vypnuté. Len čítanie: každých 15 minút DENIS číta id a čas každej položky vlastnej histórie zmien konfigurácie routera (`/system/history`) a jeho dobu behu, tým istým používateľom, a povie, kedy sa história pohla. Nikdy nečíta príkazy histórie ani to, kto ich urobil. Len RouterOS 7: RouterOS 6 nemá REST API a nie je podporovaný. Pozri [Zmeny konfigurácie](../config-changes.md#mikrotik-história-zmien-smerovača).

## 4.6.2: upravená položka, vypnutá položka a zúžené pravidlo

Zdokumentované z kódu; na routeri nevyskúšané.

* Položka pre blokovanú adresu v zozname DENIS, ktorej komentár už nenesie značku DENIS (upravená vo WinBoxe alebo
  pridaná niekým), a pravidlo drop tvaru toku, ktorého komentár už nezačína menom akcie, stále blokujú: kontrola
  ukazuje odchýlku a necháva akciu otvorenú a uvoľnenie objekt neodstráni a nehovorí „uvoľnené“ (*... no longer
  carries DENIS's marker, so DENIS does not remove it*). Skontrolujte ho na routeri, odstráňte ho, ak je to blokovanie
  DENIS, a potom akciu označte ako vyriešenú. Pravidlo drop rovnakého tvaru, ktoré bolo na routeri pred naplánovaním
  blokovania toku, patrí niekomu inému a nepočíta sa. Pravidlo pridané, kým blokovanie platí: pozri 4.10.1 nižšie.
* Položka zoznamu DENIS vypnutá na routeri (príznak X) nič neblokuje: odchýlka, nie v platnosti; uvoľnenie ju stále
  odstráni. Blokovanie, ktoré nájde vlastnú položku DENIS vypnutú, je odmietnuté namiesto „už tam je“.
* Jedno z dvoch pravidiel drop DENIS zúžené iným porovnávačom (rozhranie, adresa, port) sa počíta ako vypnuté pravidlo,
  a pravidlo toku s porovnávačom, ktorý DENIS nikdy nenastavuje (rozhranie, zdrojový port), nie je v platnosti podľa plánu.
* Čítanie tabuľky zodpovedané 200 a niečím, čo nie je zoznam, je „zariadenie odpovedalo, ale nie niečím, čo DENIS dokáže
  prečítať“, nikdy prázdna tabuľka. To isté platí pre vlastné adresy routera (akcia na adrese routera je
  potom odmietnutá, nikdy prepustená) a pre jeho politiky IPsec (potom „nevie určiť“, nikdy „žiadna politika IPsec“).

### 4.6.2: Wi-Fi a statické záznamy DNS

Položka prístupového zoznamu pre blokovanú MAC alebo statický záznam DNS blokovaného mena, ktorý napája zoznam DENIS, ktorých komentár
už nenesie značku DENIS, sú odchýlka, nikdy „preč“; uvoľnenie ich neodstráni, povie to a zostáva otvorené (ostáva aj
reťazec mien). Skontrolujte to na routeri a potom akciu označte ako vyriešenú ručne. Zdokumentované z kódu.

### 4.10.1

* **Vypnutá, upravená alebo neoznačená karanténna položka (bez značky DENIS) je odchýlka**, rovnako ako pri
  *Zablokovať zariadenie*: akcia zostane otvorená a zavrie ju iba adresa, ktorá už v karanténnom zozname nie je.
* **Každá podmienka, ktorú niekto pridá k niektorému pravidlu DENIS** (stav spojenia, čas, obmedzenie rýchlosti,
  veľkosť paketu, príznaky TCP a podobne, nielen rozhranie, adresa alebo port), robí pravidlo užším, než je
  blokovanie: je to odchýlka a nové blokovanie to pravidlo nepočíta ako fungujúce.
* **Vaše vlastné pravidlo drop pre ten istý tok, pridané, kým blokovanie DENIS platí**, uvoľnenie nezdrží: keď router
  potvrdí, že pravidlo DENIS je zmazané, zvyšné pravidlo je vaše a DENIS sa ho nedotkne. Bez tohto potvrdenia
  (pravidlo DENIS niekto upravil alebo odstránil, alebo sa stratila odpoveď na jeho vytvorenie či odstránenie) DENIS
  nevie určiť, čie pravidlo to je, a akcia zostane otvorená. DENIS sa riadi vlastným odstránením, nie zapamätaným id
  pravidla, lebo RouterOS nedokumentuje, že id zostane po reštarte alebo obnove zálohy rovnaké (najlepší odhad:
  zostane). Zdokumentované podľa kódu; neskúšané na routeri.

<!-- source-sha256: 7a104a43fdc19400e0fabeac0a7352d6db83529a750a29b5a6bc4cb84568a034 -->
