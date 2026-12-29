# Ovládanie portov: SNMP v2c a v3 (vypnutie portu a karanténna VLAN) na switchoch (Cisco Catalyst, D-Link a iné)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/snmp.md).*

Stav podľa switcha:

| Switch | Stav |
|---|---|
| **Cisco Catalyst 2960-X** (testovaný: WS-C2960X-48TS-L, IOS 15.2(7)E4) | **Validovaný na skutočnom vybavení**, s SNMPv2c aj SNMPv3 (SHA-1, AES-128, `authPriv`): čítanie, vypnutie portu, presun portu do karanténnej VLAN, uvoľnenie, predĺženie času, tlačidlo Uvoľniť, odmietnutie uplinku a umiestnenie zariadenia, ktoré sa ohlasuje cez LLDP. |
| **D-Link DGS-1100** (testovaný: DGS-1100-08V2, firmvér 1.00.015) | **Čiastočne testovaný.** Čítanie portov a vypnutie a zapnutie portu cez `ifAdminStatus` fungujú. Tento model odpovedá na SNMP len pre skupinu system a tabuľku rozhraní: žiadna tabuľka preposielania a žiadne LLDP, takže DENIS za ním sám nedokáže umiestniť zariadenia (umiestnite ich ručne), a nemá objekty VLAN, takže neexistuje karanténna VLAN. Je to obmedzenie modelu. |
| Akýkoľvek iný spravovateľný switch | Čítanie cez SNMPv2c a SNMPv3 a `ifAdminStatus` sa riadia tými istými štandardnými tabuľkami a očakáva sa, že budú fungovať. Na iných značkách **netestované**. Presun VLAN na switchi, ktorý nie je Cisco IOS (`dot1qPvid`), beží len cez **[experimentálne všeobecné ovládanie SNMP](#experimentálne-všeobecné-ovládanie-snmp-ľubovoľný-switch-ktorý-nie-je-cisco-ios)** (4.3): predvolene vypnuté, po úspešnom teste zápisu. Testované len proti simulovaným switchom; **zatiaľ nie je validovaný žiadny model**. |

Konfiguruje sa pre každý switch, nie cez všeobecný zoznam *Pridať konektor* (ten vznikol neskôr): *Sieť → Sieťové prvky → + Pridať
switch…*. Dve akcie, ktoré menia switch, sú **Vypnúť port** a **Presunúť port do karanténnej VLAN**. Na
stránke je rýchle nastavenie pre každý testovaný switch a potom podrobnosti, ktoré platia pre každý switch.

* [Rýchle nastavenie: Cisco Catalyst 2960-X](#rýchle-nastavenie-cisco-catalyst-2960-x)
* [Rýchle nastavenie: D-Link DGS-1100](#rýchle-nastavenie-d-link-dgs-1100)
* [Čo každá akcia robí na switchi](#čo-každá-akcia-robí-na-switchi)
* [Experimentálne: všeobecné ovládanie SNMP (ľubovoľný switch, ktorý nie je Cisco IOS)](#experimentálne-všeobecné-ovládanie-snmp-ľubovoľný-switch-ktorý-nie-je-cisco-ios)

## Čo blokuje

Jeden fyzický prístupový port switcha, vypnutím `ifAdminStatus` (MIB-II, OID `1.3.6.1.2.1.2.2.1.7`) pre
`ifIndex`, na ktorom sa MAC zariadenia naučila pri poslednom čítaní. Odpojí sa aj všetko ostatné zapojené do toho istého
portu: dialóg pred potvrdením vypíše, čo o tom DENIS vie.

## Rýchle nastavenie: Cisco Catalyst 2960-X

**Overené s:** Cisco Catalyst 2960-X, IOS 15.2, SNMPv3 `authPriv` (SHA-1, AES-128) a SNMPv2c so zapisovacou
community; vypnutie portu a jeho presun do karanténnej VLAN boli overené v laboratóriu vlastníka.

Testované na Catalyst WS-C2960X-48TS-L s IOS 15.2(7)E4, SNMPv2c a SNMPv3 (SHA-1, AES-128, `authPriv`). Iné
modely Catalyst a vydania IOS 15.x používajú tie isté MIB a očakáva sa, že budú fungovať; neboli vyskúšané.

**Čo musí byť v ceste.** Akcia s portom switcha pôsobí na port, do ktorého je zariadenie zapojené, takže zariadenie musí byť
pripojené k **prístupovému portu tohto switcha** (priamo alebo cez nespravovaný mini switch, na čo DENIS upozorní).
DENIS sa dostáva k adrese na správu switcha cez UDP 161 zo servera DENIS. Zariadenie, ktoré sa do siete dostáva len
cez iný switch, potrebuje pridať aj ten switch. Prevádzka nemusí prechádzať firewallom.

1. **Na switchi** (príklad servera DENIS `192.0.2.10`; nahraďte mená, heslá a adresu). Kde môžete, použite SNMPv3;
   riadky v2c sú pre switch, ktorý na v3 prestaviť nemôžete.

   SNMPv3 (IOS 15.x ponúka len SHA-1 a AES-128):
   ```
   lldp run
   ip access-list standard DENIS-SNMP
    permit 192.0.2.10
    deny any log
   snmp-server view DENIS-READ iso included
   snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
   snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
   snmp-server group DENIS-RO v3 priv read DENIS-READ access DENIS-SNMP
   snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ access DENIS-SNMP
   snmp-server group DENIS-RW v3 priv read DENIS-READ write DENIS-WRITE access DENIS-SNMP
   snmp-server user denis-ro DENIS-RO v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
   snmp-server user denis-rw DENIS-RW v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
   ```
   SNMPv2c:
   ```
   lldp run
   ip access-list standard DENIS-SNMP
    permit 192.0.2.10
    deny any log
   snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
   snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
   snmp-server community <long random read community> RO DENIS-SNMP
   snmp-server community <long random write community> view DENIS-WRITE RW DENIS-SNMP
   ```
   Čo to robí: používateľ alebo community na čítanie číta všetko, čo DENIS dopytuje (porty, tabuľku MAC pre každú VLAN, LLDP, CDP, režim
   trunku, zoznam VLAN); používateľ alebo community na zápis smie zapisovať **len** `ifAdminStatus` (vypnúť port) a `vmVlan`
   (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`, presun prístupového portu do inej VLAN). **Riadok `vmVlan` je potrebný pre karanténnu
   VLAN**: bez neho je presun odmietnutý. Oboje je prístupovým zoznamom obmedzené na adresu servera DENIS. Riadok
   `vmVlan` vynechajte, ak karanténnu VLAN nikdy nepoužijete. `lldp run` umožňuje DENIS umiestniť zariadenie, ktoré sa ohlasuje
   cez LLDP (telefón, prístupový bod, notebook s LLDP), podľa mena; CDP nechajte zapnuté (predvolené), pretože DENIS ho používa len na
   odmietnutie portu, za ktorým je sieťové vybavenie. `snmp-server ifindex persist` drží čísla portov rovnaké po
   reštarte a je rozumným doplnkom.

   Riadky `snmp-server user` sa v `show running-config` neukazujú; vypisuje ich `show snmp user`. Zmena
   `snmp-server engineID` ich zneplatní: vytvorte používateľov znova.
2. **Karanténna VLAN (len ak ju chcete).** Vytvorte VLAN, dajte jej rozsah DHCP a služby, ktoré zariadenie v karanténe
   potrebuje (DNS, NTP, váš nápravný server), plus pravidlá, ktoré tam chcete. DENIS nič z toho nikdy nevytvára.
   ```
   vlan 99
    name denis-quarantine
   ```
   Ručne dajte testovacie zariadenie na port v tejto VLAN a skontrolujte, že dostane adresu a dosiahne na tieto služby.
3. **V DENIS:** *Sieť → Sieťové prvky → + Pridať switch…*: **Názov**, **Adresa** (`192.0.2.2` alebo `192.0.2.2:1161` pre iný
   port), **Verzia SNMP**.
   * *SNMPv3:* pod **Používateľ na čítanie**: **Používateľské meno** `denis-ro`, **Úroveň zabezpečenia** `authPriv`, **Autentifikačný protokol**
     *SHA-1* (obyčajné `sha` na switchi znamená SHA-1, nie SHA-256), **Autentifikačné heslo**, **Protokol súkromia (šifrovanie)**
     *AES-128*, **Heslo súkromia**. Otvorte **Povoliť DENIS vypínať porty na tomto switchi** a zadajte **používateľa na zápis**
     `denis-rw` s tou istou úrovňou a protokolmi a jeho heslá.
   * *SNMPv2c:* **SNMP community (iba na čítanie)**; otvorte **Povoliť DENIS vypínať porty na tomto switchi** a zadajte
     **Zapisovacia SNMP community**.
   * **Cisco: preposielacia tabuľka pre každú VLAN** nechajte na *Automaticky*. **Tento switch pravidelne čítať** nechajte zaškrtnuté (ovládanie portov
     potrebuje, aby sa switch čítal; inak by si DENIS nevšimol, že sa port vrátil).
   * Pre karanténu: otvorte **Karanténa cez VLAN**, zadajte **Karanténnu VLAN** (`99`) a zaškrtnite **Túto VLAN som otestoval**
     až po tom, čo fungoval krok 2. Bez zaškrtnutia switch neponúka žiadnu karanténu.
   * Uložte a potom stlačte **Načítať teraz**. Musí nahlásiť porty, susedov a MAC adresy. Ak chýba iná VLAN než 1,
     pozri *Ak niečo zlyhá* nižšie.
4. **Nastavenia → Politika reakcie:** zaškrtnite *Správcom povoliť blokovanie zariadení z DENIS* (a pozrite si limit
   blokovaní za hodinu). Vypnutie portu a presun VLAN sú na tomto switchi validované, s SNMPv2c aj SNMPv3 (SHA-1,
   AES-128), a nepotrebujú laboratórny prepínač.
5. **Vyskúšajte na neškodnom zariadení.** Otvorte panel testovacieho klienta, *Reagovať…* → *Vypnúť port*, trvanie **5 minút**, napíšte
   názov portu (napríklad `Gi1/0/5`), svoj dôvod a heslo. Očakávajte: klient stratí linku;
   `show interfaces Gi1/0/5 status` hovorí *disabled*; `show running-config interface Gi1/0/5` ukazuje `shutdown`. Po piatich
   minútach (plus asi 30 sekundách) sa port sám vráti. Potom vyskúšajte **Uvoľniť** pred koncom a **Predĺžiť…** (pridajte čas k
   zostávajúcemu alebo nastavte nový koniec od teraz). Pre karanténu: *Reagovať…* → presuňte port do karanténnej VLAN;
   `show vlan id 99` port vypíše; uvoľnenie ho vráti do jeho VLAN presne, ako bol.

**Ak niečo zlyhá**

* *Switch odmietne presun do karantény alebo chyba Načítať teraz hovorí, že zápis bol odmietnutý:* zapisovací pohľad musí
  obsahovať `1.3.6.1.4.1.9.9.68.1.2.2.1.2` (`vmVlan`, `vmMembershipEntry.2`) rovnako ako `ifAdminStatus`
  (`1.3.6.1.2.1.2.2.1.7`). Zapisovací pohľad len s `ifAdminStatus` vypína porty, ale každý presun do karantény zlyhá.
  Skontrolujte `show snmp group` (ktorý pohľad používa zapisovacia skupina) a `show snmp view | include DENIS`.
* *V dialógu Reagovať chýbajú Vypnúť port a presun do karantény:* switch nemá v DENIS zapisovacie prihlasovacie údaje.
  Pri SNMPv2c akcie s portami potrebujú **Zapisovaciu SNMP community**; bez nej sa jednoducho neobjavia, bez chyby.
* *„The switch rejected the authentication“:* autentifikačný protokol na switchi a v DENIS musí byť rovnaký. IOS
  15.x: len SHA-1 a AES-128. Nesprávne **heslo súkromia** zvyčajne nedá vôbec žiadnu odpoveď namiesto chyby.
* *„No answer from the device“:* UDP 161 zo servera DENIS, prístupový zoznam, používateľské meno alebo community.
* *Zariadenia vo VLAN 20 sa neumiestňujú:* pri SNMPv3 skupina na čítanie potrebuje riadok
  `snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ ...` vyššie; pri v2c čítanie pre každú VLAN
  používa `<community>@<vlan>`. Stlačte **Načítať teraz** a pozrite sa na kartu switcha.
* *Karta switcha uvádza VLAN, ktoré neodpovedali:* VLAN bez zapnutého portu nemá na IOS tabuľku preposielania a mlčí
  (`show spanning-tree vlan 20` hovorí, že inštancia neexistuje); to je normálne. DENIS číta ostatné VLAN a
  od 4.2.4 odmietne akciu s portom len na porte, ktorý nesie VLAN, ktorú nedokázal prečítať.
* Celá tabuľka (text na karte switcha, príčina, kontrola, oprava) s príkazmi `show` a testom `snmpwalk` je v
  [Switche: riešenie problémov so switchom Cisco](../switches.md#riešenie-problémov-so-switchom-cisco).
* *Port je odmietnutý:* port, za ktorým je DENIS alebo brána, cesta k samotnému switchu, `Fa0`, zrkadlový port; pri
  presune VLAN aj trunk, člen EtherChannel, viac než jedno zariadenie, hlasová VLAN, 802.1X alebo overenie MAC.
  Plán uvádza dôvod. Uplink, trunk, člen EtherChannel alebo port so susedom CDP sa dá vypnúť
  **len ručne**, s upozornením na zaškrtnutie pre každý (pozri [Switche](../switches.md#porty-ktoré-nie-sú-obyčajné-prístupové-porty-len-ručne-s-upozorneniami-na-zaškrtnutie)).
* *Port sa vrátil po reštarte switcha:* DENIS mení len bežiacu konfiguráciu a nikdy neukladá; reload vráti
  port do uloženého stavu. DENIS zaznamená dobu behu switcha (`sysUpTime`) pri použití; keď spätné čítanie zistí, že
  zmena je preč a doba behu je nižšia, akcia sa zavrie ako odstránená s dôvodom *zariadenie sa reštartovalo* (záznam stavov
  hovorí `device_restarted`).
* *„Potvrdiť nové engine ID“ na riadku switcha:* SNMP engine ID switcha sa zmenilo (vymenený, resetovaný alebo niekto
  za neho odpovedá). Skontrolujte a potom ho potvrďte v *Sieť → Sieťové prvky*.

## Rýchle nastavenie: D-Link DGS-1100

Testované na DGS-1100-08V2, firmvér 1.00.015, SNMPv2c. Iné modely DGS-1100 a firmvéry by sa mali správať rovnako,
ale neboli vyskúšané. Táto séria nemá SNMPv3.

**Čo tento switch pre DENIS dokáže a nedokáže.** Cez SNMP poskytuje len skupinu system a tabuľku rozhraní. Takže:

* DENIS číta jeho **porty** (mená `port1` až `port8`, linka, zapnutý alebo vypnutý) a dokáže port **vypnúť a zapnúť** cez
  `ifAdminStatus`. Vyskúšalo sa to so zapisovacou community: SET bol prijatý a spätne prečítaný a port sa vrátil
  SETom späť na zapnutý. SET s **čítacou** community nedostane vôbec žiadnu odpoveď (ticho, nie chyba) a nič nezmení.
* Neposkytuje **žiadnu tabuľku preposielania, žiadne LLDP ani objekty VLAN**, takže DENIS **nevidí, ktoré zariadenie je na ktorom porte**. Plán
  z panela zariadenia je odmietnutý so „žiadna tabuľka preposielania“, kým zariadenie neumiestnite na port ručne
  (nižšie). Na tomto switchi **neexistuje karanténna VLAN**.

**Čo musí byť v ceste.** Zariadenie musí byť zapojené do tohto switcha a DENIS sa musí dostať na adresu switcha cez
UDP 161.

1. **Na switchi:** vo webovom rozhraní zapnite SNMP a vytvorte dve community: jednu **len na čítanie** a **osobitnú
   na čítanie aj zápis**, dlhé a náhodné; ak ich switch dokáže obmedziť na adresu servera DENIS, urobte to. (Názvy ponúk
   sa líšia medzi verziami firmvéru; použite sekciu SNMP webového rozhrania alebo manuál vášho firmvéru.) Ak môžete, použite
   VLAN na správu: SNMPv2c posiela community nešifrované.
2. **V DENIS:** *Sieť → Sieťové prvky → + Pridať switch…*: **Názov**, **Adresa**, **Verzia SNMP** *SNMPv2c*, **SNMP community
   (iba na čítanie)**. **Cisco: preposielacia tabuľka pre každú VLAN** nechajte, ako je (neuplatňuje sa). Otvorte **Povoliť DENIS vypínať
   porty na tomto switchi** a zadajte **Zapisovacia SNMP community**. Uložte a stlačte **Načítať teraz**: nahlási porty a žiadne
   MAC adresy.
3. **Nastavenia → Politika reakcie:** zaškrtnite *Správcom povoliť blokovanie zariadení z DENIS*. Ovládanie portov (Sieť → Sieťové prvky,
   karta portu switcha) je na tomto switchi validované. Ručné umiestnenie zariadenia je **experimentálne** a potrebuje *Povoliť experimentálne akcie (laboratórne použitie)*.
4. **Umiestnite zariadenie ručne.** Otvorte panel zariadenia, *Miesto a reakcia* → **Umiestniť ručne…**: zvoľte switch a
   port (zoznam ukazuje obyčajné prístupové porty, ktoré majú linku), pridajte poznámku, uložte. Panel potom hovorí *umiestnené ručne*.
   Umiestnenie platí **30 dní** alebo kým sa nezmení linka portu (DENIS číta `ifLastChange`) a dá sa zmeniť,
   znova potvrdiť alebo vymazať.
5. **Prvý test.** *Reagovať…* → *Vypnúť port* na **5 minút** na testovacom klientovi. Plán ukáže upozornenie, ktoré treba
   zaškrtnúť („DENIS cannot verify what is on this port“); napíšte názov portu (`port3`), svoj dôvod a heslo. Klient
   stratí linku a dostane ju späť na konci alebo pri **Uvoľniť**.

**Ak niečo zlyhá:** „žiadna tabuľka preposielania“ znamená, že zariadenie nie je umiestnené; „naučené na viac než jednom porte“ a podobné
tu neplatia. Umiestnenie je odmietnuté, keď port nemá linku, keď je to uplink alebo má suseda, alebo keď
iný switch, ktorý DENIS číta, hovorí, že zariadenie je inde. Ak switch na väčšiu požiadavku odpovie `tooBig`, DENIS si vyžiada
menej riadkov (tento switch to robí).

## Čo každá akcia robí na switchi

| Akcia | Čo DENIS zapíše | Vrátenie | Ako overené |
|---|---|---|---|
| **Vypnúť port** | `ifAdminStatus` **jedného** portu na *down*, po napísanom názve portu, hesle a čerstvom prečítaní switcha. | Port sa nastaví späť na *up* na konci času, pri **Uvoľniť** alebo pri **Povoliť**. Zapína sa len port, ktorý vypol DENIS. | DENIS po zápise prečíta port späť; hodinová úloha ho prečíta znova. |
| **Presunúť do karanténnej VLAN** (Cisco) | `vmVlan` **jedného** prístupového portu na vašu karanténnu VLAN. Na switchi, ktorý nie je Cisco: `dot1qPvid`, len cez [experimentálne všeobecné ovládanie SNMP](#experimentálne-všeobecné-ovládanie-snmp-ľubovoľný-switch-ktorý-nie-je-cisco-ios) (na skutočnom vybavení nevyskúšané). | Predchádzajúca VLAN portu sa zaznamená a zapíše späť **len vtedy, ak je port stále v karanténnej VLAN**. | Rovnaké spätné čítanie a hodinová kontrola. |
| Zablokovať zariadenie, zablokovať tok, ukončiť relácie | Neponúka sa: switch ich nedokáže. | | |

* **Trvanie** (minúty, hodiny, dni alebo natrvalo; predvolené je jedna hodina). Trvalá akcia potrebuje zaškrtnutie. Keď
  čas uplynie, DENIS port vráti, aj keď je ovládanie portov vypnuté; úloha vypršania počká o 30 sekúnd dlhšie
  než nastavený čas a beží len na aktívnom uzle HA.
* **Predĺžiť** pridá čas k zostávajúcemu alebo nastaví nový koniec od teraz ([ako](../enforcement.md#aktívne-reakcie)) a potrebuje vaše heslo. **Uvoľniť** heslo nepotrebuje.
* **Odchýlka:** port, ktorý medzitým niekto zmenil (`no shutdown`, iná VLAN), sa zaznamená ako *odstránený inde* a
  DENIS ho nikdy nezmení späť. Odpoveď, ktorá neprišla, necháva akciu *nepotvrdenú*: použite **Skontrolovať teraz**.
* **Trvalosť:** zmena je len v bežiacej konfigurácii; DENIS ju nikdy neukladá. Reštart switcha vráti port do
  uloženého stavu.

## Nastavenie všeobecne

1. Na switchi vytvorte **osobitné zapisovacie prihlasovacie údaje**: najlepšie **SNMPv3 používateľa na zápis** (pozri
   [switches.md](../switches.md#snmpv3) a kroky pre Cisco IOS vyššie), inak osobitnú **zapisovaciu community** (nepoužite
   znova čítaciu na dopytovanie). Obmedzte ju prístupovým zoznamom, ktorý povoľuje len adresu servera DENIS, a ak
   switch podporuje pohľady SNMP, na zápis len `ifAdminStatus` (na switchi Cisco aj `vmVlan`,
   `1.3.6.1.4.1.9.9.68.1.2.2.1.2`, pre presun do karanténnej VLAN).
2. *Sieť → Sieťové prvky* → upravte switch → otvorte „Povoliť DENIS vypínať porty na tomto switchi“ →
   zadajte používateľa na zápis a jeho heslá (SNMPv3) alebo zapisovaciu community (SNMPv2c).
3. *Nastavenia → Politika reakcie*: zapnite „Správcom povoliť blokovanie zariadení z DENIS“.

## Prihlasovacie údaje

Pre každý switch jeden z dvoch druhov, uložený vedľa čítacích prihlasovacích údajov toho switcha:

* **SNMPv3 (odporúčané):** **používateľ na zápis** s vlastnou úrovňou zabezpečenia, protokolmi a heslami, oddelený od
  používateľa na čítanie. Správa je podpísaná (a pri `authPriv` zašifrovaná), takže pri vypnutí alebo zapnutí portu necestuje
  nič užitočné v čitateľnom texte. Heslá sa ukladajú zašifrované, nikdy sa nevracajú ani nezaznamenávajú. Na switch nastavený na SNMPv3 sa
  nikdy nezapisuje s community.
* **SNMPv2c:** jeden reťazec zapisovacej community. Cestuje **nešifrovaný** zakaždým, keď sa port vypína alebo zapína, presne
  ako čítacia community pri dopytovaní; formulár switcha to hovorí.

Ovládanie portov cez SNMPv3 je validované na Catalyst 2960-X (SHA-1, AES-128, `authPriv`) a už nie je experimentálne:
od 4.2 nepotrebuje *Povoliť experimentálne akcie (laboratórne použitie)*, ako SNMPv2c. Iné modely switchov zostávajú, ako je opísané vyššie
(očakáva sa, že budú fungovať, netestované).

Ak switch odmietne prihlasovacie údaje skôr, než sa pozrie na požiadavku (nesprávny používateľ, heslo alebo úroveň), DENIS nahlási
odmietnutie a nič sa nezmenilo; ak nepríde žiadna odpoveď, výsledok je „nepotvrdené“ a port sa prečíta znova.

### SNMPv3 na inom switchi

Vytvorte druhého používateľa SNMPv3 s `authPriv` (SHA-256 alebo SHA-512 a AES-128, kde sú ponúkané), dajte ho do skupiny, ktorej zapisovací
pohľad obsahuje len `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) a pre presun do karanténnej VLAN na switchi Cisco `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`), povoľte jeho používanie len adrese servera DENIS a zadajte
ho do formulára switcha. DES a MD5 nie sú podporované.

## Cisco IOS (Catalyst 2960-X a rodina)

* **Poloha v každej VLAN.** Tabuľka preposielania sa číta raz na VLAN cez `<community>@<vlan>` (SNMPv3:
  kontext `vlan-<n>` s tým istým používateľom; nastavenie *Cisco: preposielacia tabuľka pre každú VLAN*, predvolene automaticky), takže sa nájde zariadenie vo VLAN 20, nielen vo VLAN 1.
* **Odmietnuté, nech sa potvrdí čokoľvek:** samotný Port-channel (nie je to fyzický port); port na správu `Fa0`.
* **Len ručne, s upozornením na zaškrtnutie pri pláne a znova pri použití** (4.2; nikdy sa nenavrhuje, nikdy neautomatizuje):
  802.1Q trunk (CISCO-VTP-MIB `vlanTrunkPortDynamicStatus`), aj s jednou MAC; port, ktorého režim trunku switch nenahlásil,
  pokiaľ za ním nie je presne jedno zariadenie a žiadny sused (koncový hostiteľ, ktorý sa ohlasuje, napríklad notebook, je
  zariadením, nie susedom); člen EtherChannel; port so susedom CDP (aj port IP telefónu Cisco); viac
  než 24 MAC (dá sa znížiť, `trunk_mac_threshold`).
* **Opätovné čítanie pri potvrdení.** Tesne pred SET sa tabuľka preposielania switcha prečíta znova; zariadenie, ktoré bolo
  odpojené, vymenené alebo presunuté, alebo druhé zariadenie, ktoré sa pripojilo, zastaví blokovanie bez zmeny.
* **Zapisovací pohľad.** `snmp-server community <rw> view <view> RW <acl>` (SNMPv2c) alebo zapisovacia skupina vyššie (SNMPv3), s
  pohľadom, ktorý obsahuje len `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) a pre presun do karanténnej VLAN `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`); SET mení len bežiacu konfiguráciu a DENIS ju nikdy neukladá.
* MIB objekty pre zoznam VLAN, režim trunku, agregáciu liniek a CDP odpovedali na 2960-X podľa očakávania; na inom
  modeli alebo vydaní IOS tabuľka, ktorá neodpovie, spôsobí, že DENIS na porte upozorní (`class_unknown`), namiesto hádania.

## Dialóg reakcie (4.1): vypnúť port alebo ho presunúť do karanténnej VLAN

Každý switch sa objavuje aj v dialógu reakcie (Reagovať, zo zariadenia, portu alebo incidentu) ako
konektor `snmp:<switch id>`. Postavené sú dve akcie; tlačidlá portov na karte portu switcha (Sieť → Sieťové prvky) fungujú presne ako
predtým a zdieľajú tie isté odmietnutia. Dialóg pridáva to, čo má každá reakcia (pozri [Vynucovanie](../enforcement.md)):

* **Trvanie**: minúty, hodiny, dni alebo natrvalo. Predvolené je **jedna hodina**. Trvalá akcia nesie dodatočné
  upozornenie a políčko na zaškrtnutie. Keď čas uplynie, DENIS port vráti **presne tak, ako bol**, aj keď je ovládanie portov
  vypnuté; úloha vypršania počká o 30 sekúnd dlhšie než nastavený čas a beží len na aktívnom uzle HA. Niekto
  ju tiež môže kedykoľvek uvoľniť ručne (Aktívne reakcie).
* **Uložený plán**, ktorý sa dá použiť raz, do dvoch minút, len osobou, pre ktorú vznikol.
* **Jedna akcia na fyzický port.** Druhý plán na porte, ktorý má aktívnu akciu, je odmietnutý, nech je to ktorákoľvek
  akcia, a takisto port, ktorý vypli staré cesty.
* **Názov portu napísaný** na potvrdenie (je to akcia s vysokým rizikom).
* **Kroky a údaje na vrátenie**: čo DENIS prečítal pred zápisom (predchádzajúci administratívny stav portu alebo VLAN), sa uchováva s
  akciou a je tým, čo uvoľnenie obnoví. DENIS prečíta port znova tesne pred zápisom.
* **Spätné čítanie a odchýlka**: po zápise DENIS prečíta port; hodinová úloha zosúladenia ho prečíta znova. Port, ktorý
  medzitým niekto zmenil, sa zaznamená ako *odstránený inde* a **DENIS ho nikdy nezmení späť**.

Obe akcie potrebujú zapisovacie prihlasovacie údaje switcha (SNMPv3 používateľa na zápis alebo zapisovaciu community v2c, ako vyššie) a switch sa musí
pravidelne čítať.

### Vypnúť port (`if_admin_status`)

Rovnaké odmietnutia, rovnaké opätovné čítanie tabuľky preposielania a rovnaké upozornenia na zaškrtnutie (viac
zariadení, sused, ktorý nie je switch, nič nevidené) ako pri starom tlačidle, a od 4.10.1 aj jedno pre DNS alebo
adresárový server za portom. Je validované na Catalyst 2960-X a skôr bolo validované pre SET a spätné čítanie na
switchi D-Link (2026-10-01). Údaje na vrátenie: port bol **zapnutý** (DENIS nikdy nevypína port, ktorý je už vypnutý).

### Karanténa cez VLAN (`access_vlan`)

DENIS presunie **jeden prístupový port** do karanténnej VLAN, ktorú ste vytvorili **vy**, a presunie ho späť. Nikdy nevytvára VLAN, jej
rozsah DHCP, jej bránu ani žiadne pravidlo a nikdy neupravuje zoznam VLAN.

Nastavenie pre každý switch (*Sieť → Sieťové prvky* → upravte switch → *Karanténa cez VLAN*):

1. Na switchi vytvorte VLAN (napríklad 99) a dajte jej DHCP a služby, ktoré zariadenie v karanténe potrebuje (DNS,
   NTP, váš nápravný server), plus pravidlá, ktoré na nej chcete. Nič z toho nie je vecou DENIS.
2. Dajte testovacie zariadenie na port v tejto VLAN a skontrolujte, že dostane adresu a dosiahne na tieto služby.
3. Zadajte číslo VLAN (2 až 4094, nie 1002 až 1005) a zaškrtnite *Túto VLAN som otestoval*. **Bez zaškrtnutia switch
   neponúka žiadnu karanténu.** Zmena čísla zaškrtnutie zruší.

Čo DENIS zapisuje: na switchi **Cisco IOS** `vmVlan` (CISCO-VLAN-MEMBERSHIP-MIB, `1.3.6.1.4.1.9.9.68.1.2.2.1.2.<ifIndex>`,
INTEGER); na **každom inom switchi** `dot1qPvid` (Q-BRIDGE-MIB, `1.3.6.1.2.1.17.7.1.4.5.1.1.<bridge port>`, Gauge32), pričom
bridge port sa nájde cez `dot1dBasePortIfIndex`. Na switchi, ktorý nie je Cisco, sa mení len VLAN portu. Niektoré switche
potrebujú aj to, aby port bol netagovaným členom novej VLAN, čo DENIS nerobí (pozri zoznam nižšie). Presun na
switchi Cisco je validovaný na 2960-X; zápis `dot1qPvid` **nebol** vyskúšaný na žiadnom skutočnom switchi a od 4.3 beží
len cez [experimentálne všeobecné ovládanie SNMP](#experimentálne-všeobecné-ovládanie-snmp-ľubovoľný-switch-ktorý-nie-je-cisco-ios),
s vlastným voliteľným povolením, testom zápisu, dôkazmi a spätným čítaním zoznamov portov VLAN.

**Odmietnuté, nech zaškrtnete čokoľvek** (rovnaký tvrdý zoznam ako pri vypnutí portu, plus tieto):

* port trunk alebo člen EtherChannel či agregácie liniek (žiadna jediná prístupová VLAN, ktorú by sa dalo zmeniť: namiesto toho ho vypnite
  ručne), port na správu, zrkadlový port, port, kde sedí samotný DENIS alebo brána;
* uplink, port so susedom CDP alebo port, ktorého druh switch nepovedal, nesie rovnaké upozornenia na zaškrtnutie ako pri
  vypínaní portu a aj tak je odmietnutý, keď je za ním viac než jedno zariadenie (nižšie);
* port s **viac než jedným zariadením** za ním (hub, telefón s PC) alebo s akýmkoľvek susedom LLDP (telefón alebo
  prístupový bod), alebo s prevádzkou z viac než jednej VLAN naučenou na ňom, alebo s tabuľkami, ktoré sa prečítali len čiastočne;
* **hlasová VLAN** na porte (Cisco `vmVoiceVlanId`); switch Cisco, ktorý neodpovie, je tiež odmietnutý;
* port, ktorého VLAN nie je jedna pevná prístupová VLAN (Cisco `vmVlanType` iný než static, teda VMPS alebo viac VLAN), alebo
  ktorého VLAN switch nepovedal;
* **802.1X alebo overenie MAC** aktívne na porte (IEEE8021-PAE-MIB `dot1xAuthAuthControlledPortControl` číta *auto*,
  kým je `dot1xPaeSystemAuthControl` zapnuté). Switch Cisco, ktorý neodpovie, je odmietnutý; na switchi iného výrobcu to DENIS
  nevie určiť a ide namiesto toho o upozornenie, ktoré musíte zaškrtnúť;
* karanténna VLAN, ktorá **na switchi neexistuje** (čítané zo zoznamu VLAN switcha, Cisco `vtpVlanState`), alebo
  ktorú DENIS nedokázal vyhľadať;
* port, ktorý **už je v karanténnej VLAN**;
* pre switch nie je nastavená karanténna VLAN alebo chýba zaškrtnutie *otestované*.

Upozornenie, ktoré musíte zaškrtnúť: zariadenie **OT** za portom (profil ticha OT) a prípady vyššie označené ako
upozornenia. Takým upozornením je aj **DNS alebo adresárový server** za portom, pri karanténe aj pri *Vypnúť port*
(4.10.1, kód `server_behind_port`): zo siete zmizne spolu s portom.

**Odraz (bounce)** (predvolene vypnutý). Dialóg môže po presune port raz vypnúť a zapnúť (`ifAdminStatus` down, potom up),
aby si zariadenie znova vyžiadalo adresu, a to isté urobí po presune späť. Pre zariadenie so
statickou adresou alebo zariadenie OT ho nechajte vypnutý: jednoducho je odrezané, kým sa port neobnoví. Ak je na porte aktívne 802.1X alebo overenie MAC,
switch môže zmenu sám vrátiť; DENIS potom zaznamená zmenu ako odstránenú inde a
neopakuje ju. Ak sa port po odraze nedá znova zapnúť, DENIS presun vráti a pokúsi sa ho zapnúť.
Odraz nebol vyskúšaný na skutočnom zariadení.

**Vrátenie.** Predchádzajúca VLAN portu sa zaznamená. Pri uvoľnení alebo na konci času DENIS presunie port späť **len vtedy, ak je
stále v karanténnej VLAN**; port, ktorý presunul niekto iný, sa nechá, kde je. Zmena je len v bežiacej
konfigurácii (DENIS ju nikdy neukladá), takže reštart switcha vráti port do uloženej VLAN.

### Uvoľnenie a spätné čítanie: čo DENIS kontroluje (4.5)

Tieto pravidlá pribudli vo verzii 4.5 (audit stavov). Testovali sa proti zástupnému switchu vo vlastných testoch DENIS, nie na
skutočnom switchi.

* **Prerušený odraz sa dokončí.** Ak DENIS skončí medzi „port vypnutý“ a „port zapnutý“ odrazu (reštart, aktualizácia,
  pád), kroky akcie to hovoria. Uvoľnenie presunie VLAN späť a port znova zapne, s krokom
  „the bounce that DENIS started was not finished“. Port, ktorý niekto vypol po odraze, ktorý sa dokončil, zostane vypnutý.
  Kým sa neuvoľní, takáto akcia sa ukazuje ako **Čiastočne hotové**, nikdy ako v platnosti: port je v karanténnej VLAN,
  ale stále vypnutý (4.6.1). Skontrolovať teraz a hodinová kontrola to hovoria; DENIS port sám nezapne.
* **Odraz, ktorého „vypnutie“ sa neudialo, to hovorí** s výsledkom: zariadenie si môže ponechať starú adresu, kým ju neobnoví.
* **Rovnaký switch, rovnaká adresa.** Každá akcia zaznamenáva adresu switcha. Keď položka switcha v Nastaveniach odvtedy ukazuje
  na inú adresu, uvoľnenie a spätné čítanie odmietnu („the switch's settings changed“) a na novú adresu
  nič neposielajú. Uloženie takejto zmeny adresy upozorní, že DENIS tie porty na novej adrese nezmení.
* **Odpoveď s chybou sa prečíta späť.** Keď switch na SET odpovie chybovým stavom, DENIS prečíta port
  čítacími údajmi. Ak ukazuje hodnotu, o ktorú DENIS žiadal, zmena sa počíta ako urobená (poznámka kroku „the switch answered with
  an error but shows the change“). Ak ukazuje hodnotu z predtým, je to odmietnutie, ktoré switch povedal. `undoFailed` alebo
  nič čitateľné je „nepotvrdené“, nikdy „nič sa nezmenilo“.
* **Prečíslovaný port sa nájde podľa mena.** Keď index akcie už nenesie meno portu (bez trvalosti ifIndex,
  člen stacku prečíslovaný alebo vymenený), uvoľnenie a spätné čítanie hľadajú jeden port s tým menom
  a konajú tam (krok „port ... moved from index A to index B“). Žiadny port alebo viac než jeden s tým menom: DENIS nič
  nezmení a povie, aby ste port skontrolovali a použili *Vyriešené ručne*. Pre port, ktorý vyplo prvé ovládanie portov (pred 4.2), je to isté *Vyriešené ručne* (4.7.0) spôsob, ako zavrieť záznam, ktorý DENIS už nedokáže uvoľniť: port najprv prečíta a na switch nikdy nezapisuje. Nová akcia na tom istom porte na jeho novom indexe je odmietnutá.
* **Bridge port musí byť rovnaký** (switche, ktoré nie sú Cisco). Keď switch mapuje port na iný bridge port
  než vtedy, keď ho DENIS presunul, uvoľnenie odmietne a nič nezmení.
* **Všeobecné uvoľnenie sa prečíta späť aj so zoznamami portov VLAN**: port, ktorý je späť vo svojej VLAN, ale stále netagovaným
  členom karanténnej VLAN, sa nehlási ako uvoľnený.
* **Viac portov na správu.** Okrem `Fa0`, `Gi0/0`, `mgmt0` a `Management*` sú portom na správu switcha aj mená `me0`, `me1`, `em0`, `fxp0`,
  `eth0`, `oobm` a `mgmt-intf` a sú odmietnuté. Takisto port, ktorý drží adresu, na ktorej DENIS
  dosahuje switch (`ipAdEntIfIndex`, len IPv4), smerovaný port.
* **Jedna zapisovacia postupnosť na switch naraz.** Blokovanie, uvoľnenie a štandardný test zápisu jedného switcha na seba
  čakajú (blokovanie alebo uvoľnenie počká až 30 sekúnd a potom sa odmietne skôr, než sa čokoľvek pošle; pred 4.6.1 pokračovalo). Test zápisu nikdy nevyberie port, ktorého sa týka
  aktívna akcia DENIS.
* **Druhá akcia na porte** je odmietnutá s tým, čo tam DENIS robí: vypnutý, presunutý do karanténnej VLAN alebo beží test
  zápisu.
* **SNMPv3 používateľ na zápis.** Odtlačok, ktorý viaže plán a test zápisu všeobecného ovládania na zapisovacie údaje, teraz
  pokrýva aj autentifikačný protokol, protokol súkromia a heslo súkromia. Po aktualizácii na 4.5 spustite
  všeobecný test zápisu znova na switchi s SNMPv3, ktorý používa všeobecné ovládanie.

DENIS si reštart switcha všimne pri ďalšom spätnom čítaní (pozri vyššie o porte, ktorý sa po reštarte switcha vrátil); nepozerá sa na to, či niekto uložil bežiacu konfiguráciu.

### Čo je overené a čo nie

Testované na skutočnom Catalyst WS-C2960X-48TS-L (IOS 15.2(7)E4), SNMPv2c a SNMPv3 (SHA-1, AES-128): port sa presunul do
karanténnej VLAN (`show vlan id` to potvrdilo), pri uvoľnení sa vrátil, čas sa dal predĺžiť, tlačidlo Uvoľniť
fungovalo, uplink bol odmietnutý a zariadenie, ktoré sa ohlasuje cez LLDP, bolo umiestnené podľa mena. Zvyšok sa testoval proti
zástupnému switchu vo vlastných testoch DENIS (plán, použitie, vypršanie, odchýlka, každé odmietnutie, stratená odpoveď alebo požiadavka, opätovné čítanie
pred zápisom, pravidlo jednej akcie na port). Na 2960-X:

* `vmVlan` sa dá zapisovať s community na čítanie aj zápis alebo s SNMPv3 používateľom na zápis, zápis potrebuje, aby pohľad obsahoval
  `1.3.6.1.4.1.9.9.68.1.2.2.1.2`, a nová VLAN začne platiť v bežiacej konfigurácii.
* `vmVlanType` číta static(1) na prístupovom porte; `vmVoiceVlanId` odpovedá a bez hlasovej VLAN číta „žiadna“ (DENIS berie 4095 a 4096
  a čokoľvek mimo 1 až 4094 ako žiadnu).
* `dot1xPaeSystemAuthControl` a `dot1xAuthAuthControlledPortControl` odpovedajú a port MAB alebo 802.1X číta *auto*. (Na IOS
  potrebuje MAB `dot1x system-auth-control`.) Ak neodpovedia, karanténa na switchi Cisco je odmietnutá: to je
  bezpečný výsledok, nie chyba.
* `vtpVlanState` pre management domain 1 hovorí operational(1) pre existujúcu VLAN (aj pri VTP transparent switchi).

**Nevyskúšané:** `dot1qPvid` na switchi, ktorý nie je Cisco (niektoré switche potrebujú aj egress členstvo); odraz na
skutočnom zariadení; či blokovanie prežije reštart switcha na ktoromkoľvek switchi.

## Experimentálne: všeobecné ovládanie SNMP (ľubovoľný switch, ktorý nie je Cisco IOS)

**Experimentálne (4.3). Testované len proti simulovaným switchom. Zatiaľ nie je validovaný žiadny model switcha.** DENIS má adaptér výrobcu
len pre Cisco IOS. Na každom inom spravovateľnom switchi ide akcia *Presunúť port do karanténnej VLAN* cez
**všeobecné ovládanie SNMP**: jeden štandardný zápis, Q-BRIDGE-MIB `dot1qPvid` (RFC 4363), a nič iné. Switch môže
ten zápis prijať a urobiť niečo iné (zmeniť port len čiastočne, nechať ho aj v starej VLAN, odmietnuť ho, kým port ešte
nie je členom novej VLAN), preto je táto cesta strážená prísnejšie než ktorákoľvek iná.

*Vypnúť port* (`ifAdminStatus`) sa tým **nemení**: je to ten istý štandardný zápis na každej značke, validovaný na
D-Link DGS-1100-08V2, so všetkými obvyklými ochranami.

### Čo musí platiť, skôr než DENIS presunie port

Všetko z tohto, kontrolované pri tvorbe plánu a znova tesne pred zápisom:

1. **Všeobecné ovládanie je pre tento switch zapnuté.** Je **predvolene vypnuté**. *Sieť → Sieťové prvky* → ponuka ⋯ switcha
   → **Experimentálne všeobecné ovládanie…** → **Zapnúť…**. Dialóg pomenuje riziká; napíšete názov switcha a
   svoje heslo. Viaže sa na adresu switcha. Vypnutie je jedno kliknutie a nič viac nepotrebuje. Audituje sa ako
   `nac.generic.control`.
2. **Všeobecný test zápisu prešiel** na tomto switchi, ako je teraz (nižšie). Nová adresa, nové zapisovacie údaje alebo
   iná značka či model v odpovediach switcha test zneplatnia a DENIS odmieta, kým znova neprejde. Nový
   test, ktorý sa nedokončí alebo ktorého výsledok sa nedá uložiť, pozastaví aj staršie úspešné absolvovanie (4.10.1).
3. **Experimentálne akcie sú povolené** (*Nastavenia → Politika reakcie*, *Povoliť experimentálne akcie (laboratórne
   použitie)*), pokiaľ model nie je v tabuľke validovaných (dnes prázdna).
4. **Žiada o to osoba.** Pravidlo ani Autopilot všeobecné ovládanie nikdy nepoužijú.
5. **DENIS dokáže preukázať, že port je prístupový**, z toho, čo sám switch odpovie (pozri
   [switches.md](../switches.md#akýkoľvek-spravovateľný-switch-so-štandardným-snmp-experimentálny-43)):
   * switch sa číta na úrovni *porty, kto je do ktorého zapojený a VLAN každého zariadenia*;
   * jeho zoznamy portov VLAN (`dot1qVlanStaticEgressPorts`/`UntaggedPorts` alebo dvojica `Current`) boli prečítané do konca a
     jeho mapa bridge portov (`dot1dBasePortIfIndex`) ich viaže na rozhrania;
   * port je netagovaným členom **presne jednej** VLAN, tagovaným v žiadnej, a tá VLAN je VLAN portu
     (`dot1qPvid`); živá VLAN portu tesne pred zápisom je tá, ktorá bola prečítaná;
   * miesto zariadenia sa prečítalo zo switcha, neumiestnilo ručne ani neodhadlo;
   * nič ho neoznačuje za čokoľvek iné než obyčajný prístupový port: žiadny uplink, trunk, agregácia, sused (LLDP alebo CDP) ani
     iné vybavenie za ním.
6. Všetko, čo [karanténa cez VLAN](#karanténa-cez-vlan-access_vlan) už odmieta, odmieta stále (samotný DENIS,
   brána, cesta k switchu, port na správu alebo zrkadlový port, zoznam „nezasahovať“, viac než jedno zariadenie, neznáma alebo
   chýbajúca karanténna VLAN) a núdzový vypínač, hodinový limit a jedna akcia na port platia ako pri každej akcii.

Čokoľvek, čo sa nedá ukázať, je odmietnutie s dôvodom v pláne; nič sa neháda.

### Čo DENIS robí a ako to kontroluje

1. Plán zaznamená VLAN portu (hodnotu na obnovenie) do záznamu akcie **skôr**, než sa čokoľvek zapíše.
2. DENIS zapíše `dot1qPvid.<bridge port> = <quarantine VLAN>` so zapisovacími údajmi.
3. Prečíta späť VLAN portu **aj** zoznamy portov VLAN: port musí byť netagovaným (a egress) členom
   karanténnej VLAN a už nie netagovaným členom svojej starej VLAN. Ak switch VLAN portu prijal, ale jeho zoznamy
   nenasledovali, DENIS port hneď presunie späť a akcia **zlyhá**. Žiadna odpoveď alebo spätné čítanie, ktoré zmenu neukáže,
   necháva akciu **nepotvrdenú**; nikdy sa nehlási ako použitá.
4. **Uvoľnenie** (ručne, na konci času, po reštarte DENIS) zapíše späť **zaznamenanú VLAN**, nikdy
   predvolenú, a len kým je port stále v karanténnej VLAN: port, ktorý medzitým niekto presunul, sa nechá, kde je.

Plán, záznam akcie, zoznam *Aktívne reakcie* a auditné záznamy hovoria **Experimentálny** pri každom presune
urobenom týmto spôsobom na modeli, ktorý nie je validovaný.

### Test zápisu (spustite ho na voľnom porte, skôr než switchu uveríte)

*Sieť → Sieťové prvky* → ponuka ⋯ switcha → **Experimentálne všeobecné ovládanie…** → **Spustiť test zápisu…**. Potrebuje
zapnuté vynucovanie, zapnuté všeobecné ovládanie, zapisovacie údaje a nastavenú (a existujúcu) karanténnu VLAN na
switchi.

* DENIS vyberie **voľný port**: fyzický port, ktorý je **zapnutý**, ale **nemá linku**, nič sa na ňom nenaučilo, nemá
  suseda, nie je linkou na iný switch, nie je zrkadlový a nepoužíva ho žiadna akcia. (API tiež prijme port, ktorý
  zvolíte, `{"ifindex": 7}`, a odmietne ho, ak nie je voľný.) Ak žiadny nie je, pred začatím odpojte nepoužívaný port.
* Na rozdiel od *Test zápisu* tento test voľný port na okamih **naozaj mení**: vypne ho a zapne, potom ho presunie
  do karanténnej VLAN a späť a každý krok prečíta späť zo switcha, vrátane zoznamov portov VLAN. Pôvodné
  hodnoty sa pred prvým zápisom zapíšu do auditného záznamu (`nac.generic.write_test.start`); ak sa počas testu na porte
  objaví linka, DENIS sa zastaví.
* Od 4.3.0 ide každý druh zápisu (vypnutie, presun VLAN) aj **do záznamu akcií ako skutočná
  akcia**: riadok s pôvodnou hodnotou sa zapíše pred zápisom a zavrie sa až vtedy, keď sa port prečíta späť, ako
  bol. Riadok, ktorý zostane otvorený (DENIS skončil uprostred alebo switch nepotvrdil, že je port späť), ukončí
  tá istá úloha vypršania ako každú akciu, najneskôr asi o desať minút a znova po reštarte: port
  zapne a presunie späť do zaznamenanej VLAN a port, ktorý medzitým zmenil niekto iný, nechá, ako je. Tieto
  riadky sú v *Aktívne reakcie* označené **Test zápisu** a v auditnom zázname `test: true`, nenesú žiadne zariadenie a nepočítajú sa
  druhýkrát do hodinového limitu (samotný test sa počíta raz).
* Výsledok hovorí jednoduchými slovami: či switch odmietol (community len na čítanie alebo nesprávna, pohľad bez
  `ifAdminStatus` alebo `dot1qPvid`), či bol presun VLAN čistý, či zoznamy portov VLAN switcha nasledovali novú
  VLAN portu a či je port späť, ako bol. Ak nie je, hneď ten port na switchi skontrolujte.

Až úspešný test umožní všeobecnému ovládaniu konať. Výsledok sa uchováva pre každý switch so značkou, modelom a `sysObjectID`, proti
ktorým bol spustený, a audituje sa ako `nac.generic.write_test`.

### Ako nahlásiť, čo váš switch urobil

Pomôže každý výsledok, neúspešný rovnako ako úspešný: tabuľka validovaných rastie len zo skutočných testov. Nahláste ho,
prosím, šablónou **Integration testing feedback**, ako je opísané v [príručke testera](../community-testing.md#5-ako-nahlásiť-zistenia):

* značka, model a verzia firmvéru switcha a to, čo hovorí jeho karta (*Rozpoznaný ako …*, úroveň, *Odpovedá: …*);
* výsledok testu zápisu: vety, ktoré ukázal, a hodnoty `admin` a `vlan` (`done`, `refused`, `unconfirmed`,
  `inconsistent`, `skipped`);
* ak môžete, výstup kontrol `snmpwalk` zo [switches.md](../switches.md#akýkoľvek-spravovateľný-switch-so-štandardným-snmp-experimentálny-43)
  pre `dot1qPvid` a `dot1qVlanStatic` pred testom a po ňom;
* či zariadenie v karanténe naozaj stratilo svoju starú VLAN a dostalo adresu v karanténnej VLAN.

Skôr než čokoľvek zverejníte, odstráňte SNMP community a heslá SNMPv3 (pozri *What to remove before sharing* v
príručke testera).

## Upozornenia

Pozri [Switche](../switches.md#vypnutie-portu) pre bezpečnostný model (opätovné čítanie pred plánom, rozsah dosahu, odmietnutia
proti zamknutiu seba, upozornenia na uplink a LAG na zaškrtnutie, zisťovanie odchýlok).

## 4.6.2: štandardný test zápisu potrebuje odpoveď na svoj SET

Štandardný test zápisu zapíše hodnotu, ktorú voľný port už má, takže prečítanie portu späť nedokáže odlíšiť uplatnený zápis od
takého, na ktorý switch nikdy neodpovedal (agent SNMPv2c pri nesprávnej community mlčí). Od 4.6.2 test prejde len vtedy, keď
switch na SET odpovedal bez chyby; žiadna odpoveď alebo odpoveď, ktorá hodnotu nepotvrdila, je „nepotvrdené“ s
vlastnou vetou SET (zdokumentované z kódu; nesprávna community zodpovedaná mlčaním je zdokumentované správanie SNMP, pre
daný switch najlepší odhad).

## 4.10.1: vypnutie a zapnutie portu, ktoré sa nedokončilo

Zdokumentované podľa kódu; neskúšané zastavením DENIS na skutočnom switchi.

Karanténa alebo jej uvoľnenie môže port vypnúť a zapnúť. Keď sa DENIS medzi oboma polovicami zastaví alebo príde o
svoje vedenie (lease), port zostane vypnutý kvôli DENIS. Teraz sa to rozpozná pri uvoľnení aj pri karanténe: akcia nie
je „uvoľnená“, kým je port vypnutý, pravidelná kontrola to ukáže ako odchýlku a ďalšie uvoľnenie port zapne. Port,
ktorý po dokončenom vypnutí a zapnutí vypol človek, zostane vypnutý ako predtým. Keď switch nepovie, či je port
zapnutý, hovorí to krok; nezaznamená sa ako „vypnutý“.

## 4.10.1: DNS alebo adresárový server za portom

Vypnutie portu a jeho presun do karanténnej VLAN varujú, keď je za portom DNS alebo adresárový server (Active
Directory): taký, ktorému typ nastavil človek, alebo taký, ktorý tak iba vyzerá podľa otvoreného portu alebo
odhadnutého typu. Ak chcete pokračovať, upozornenie zaškrtnete; automatizácia to nikdy neurobí. Keď sa podrobnosti
zariadenia za portom nedajú prečítať, plán odmietne. Server, ktorý sa stal známym medzi plánom a použitím, použitie
zastaví a switchu sa nič nepošle.

<!-- source-sha256: 07a813d13f10a13efee0019fec5bd332cedabeb8cfc08de8b0a11e045608fbde -->
