# Switche a fyzická topológia (SNMP)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/switches.md).*

*Sieť* → **Mapa** je jedna mapa: vaše zariadenia (switche, firewally, routery, prístupové body, kontroléry) s káblami
medzi nimi, z ktorých každý je označený ako potvrdený, najlepší odhad alebo nastavený ručne (pozri nižšie), a keď si ich vyžiadate, zariadenia pod
každým portom switcha. Kliknutím na switch zobrazíte jeho porty a čo je do každého zapojené; **Sieťové prvky** majú tie isté porty ako mriežku. Potrebujú,
aby vaše switche odpovedali na SNMP, preto DENIS poviete, ktoré má čítať.

![Sieť → Sieťové prvky: switche, ktoré DENIS číta, a otvorený riadok kontroléra UniFi](../../docs/img/network-equipment.png)

## Čo DENIS číta

Z každého switcha, ktorý pridáte (*Sieť* → **Sieťové prvky** → **Pridať zariadenie…**), DENIS každých pár minút číta, a iba číta:

| MIB | Na čo |
|---|---|
| system (`sysDescr`, `sysName`) | meno a popis switcha |
| IF-MIB (`ifName`, inak `ifDescr`; `ifAlias`, `ifOperStatus`, `ifAdminStatus`, `ifType`, `ifHighSpeed`) | porty: meno, popis, ktorý niekto napísal, zapnutá či vypnutá linka, zapnutý alebo vypnutý administratívne, fyzický alebo nie, rýchlosť |
| LLDP-MIB (`lldpRemTable`, `lldpLocChassisId`) | čo každý port vidí na druhom konci kábla: iný switch, prístupový bod, telefón: tak, ako sa to zariadenie samo ohlasuje |
| Q-BRIDGE-MIB (`dot1qTpFdbPort`), inak BRIDGE-MIB (`dot1dTpFdbPort`) | tabuľka preposielania: ktorá MAC adresa bola naučená na ktorom porte |

Kde ich switch má, čítanie zisťuje aj to, na čo je port: agregácia liniek (IEEE8023-LAG-MIB
`dot3adAggPortAttachedAggID`, IF-MIB `ifStackStatus`) a susedia CDP (CISCO-CDP-MIB `cdpCacheTable`), a na **Cisco
IOS** režim trunku 802.1Q každého portu (CISCO-VTP-MIB `vlanTrunkPortDynamicStatus`) a zoznam VLAN (CISCO-VTP-MIB
`vtpVlanTable`, inak prístupové VLAN portov). Ovládanie portov ich používa na upozornenia o trunkoch, členoch agregácie a
infraštruktúre (len ručne, s upozorneniami na zaškrtnutie); nič iné z nich nečerpá.

So zapnutým zdravím portov na switchi (experimentálne, 4.6.0) to isté čítanie berie aj počítadlá prevádzky a chýb
jeho portov a dobu behu switcha, len na čítanie: pozri [Zdravie portov](#zdravie-portov-prevádzka-chyby-a-reštarty-experimentálne-460).

Čítanie vždy len číta, vždy s komunitou na čítanie (SNMPv2c) alebo používateľom na čítanie (SNMPv3). DENIS zapisuje
**tri objekty** a nič iné: `ifAdminStatus` **jedného portu** (vypnutie a zapnutie) a pre karanténnu VLAN `vmVlan`
(Cisco IOS) alebo `dot1qPvid` (iné switche, experimentálne) **jedného portu**. Len na switch, ktorému ste dali
samostatnú **komunitu na zápis** alebo **používateľa na zápis**, a len keď o to **administrátor požiada a potvrdí**
heslom (pozri [Vypnutie portu](#vypnutie-portu)), keď uplynie trvanie, ktoré ste nastavili, alebo keď to necháte robiť
[automatizáciu](enforcement.md#automatizácia). Na switch bez komunity na zápis sa nikdy nezapisuje. SNMPv2c svoje odpovede nešifruje ani
nepodpisuje (zdokumentované, RFC 3584 a RFC 3414): kto je na ceste medzi DENIS a switchom, môže ich čítať aj meniť,
vrátane tabuliek o tom, kto je kde zapojený. Pri switchi, ktorého porty smie DENIS vypínať, použite SNMPv3 s
autentifikáciou a šifrovaním, alebo nechajte jeho správu vo vlastnej sieti. Hovorí to aj plán akcie s portom na
switchi čítanom cez SNMPv2c (4.10.1). Tabuľka, ktorú switch neimplementuje, sa jednoducho vynechá; chybou je len
switch, ktorý vôbec neodpovedá, zobrazený na riadku switcha s dôvodom.

## Akýkoľvek spravovateľný switch so štandardným SNMP (experimentálny, 4.3)

Switch, ktorý nie je Cisco IOS, nepotrebuje na **čítanie** žiadnu osobitnú podporu. DENIS číta štandardné tabuľky uvedené vyššie pre
každú značku, značku pomenuje a v podrobnostiach switcha (*Sieť* → *Sieťové prvky*, otvorte riadok switcha) povie, čo
zistil a čo s týmto switchom nevie. Nič v tomto kroku na switch nezapisuje.

**Značka** pochádza zo `sysObjectID` (číslo za `1.3.6.1.4.1.` je podnikové číslo výrobcu v SNMP) a
`sysDescr`, cez jednu tabuľku s asi 80 riadkami v programe (`src/snmp_profile/vendors.tsv`): Cisco, HPE a Aruba
(ArubaOS-Switch, ArubaOS-CX), Juniper, MikroTik, Ubiquiti, Netgear, TP-Link, D-Link, Zyxel, Dell, Extreme, Huawei, Fortinet
(FortiSwitch) a niekoľko ďalších. Model je najlepší odhad z popisu (alebo z ENTITY-MIB `entPhysicalModelName`) a môže byť
prázdny. Switch, ktorý nikto neuviedol, sa aj tak prečíta: podrobnosti hovoria „Make not recognised“ a pokračuje sa štandardnými tabuľkami.
Značka nemení správanie; len sa zobrazuje.

**Čo sa číta a čo ktorá tabuľka dáva:**

| Tabuľka | Čo z nej DENIS získa |
|---|---|
| IF-MIB `ifTable` / `ifXTable` | porty: meno, linka, rýchlosť, zapnutý alebo vypnutý |
| BRIDGE-MIB `dot1dBasePortIfIndex`, `dot1dTpFdbPort` | ktoré rozhranie je ktorý port mosta; staršia tabuľka preposielania |
| Q-BRIDGE-MIB `dot1qTpFdbPort`, `dot1qVlanFdbId`, `dot1qPvid`, `dot1qVlanStaticName` | kto je zapojený do ktorého portu, v ktorej VLAN; prístupová VLAN každého portu |
| Q-BRIDGE-MIB `dot1qVlanStaticEgressPorts`, `dot1qVlanStaticUntaggedPorts` (inak `dot1qVlanCurrentEgressPorts` a `dot1qVlanCurrentUntaggedPorts`) | ktorých VLAN je každý port **tagovaným** a **netagovaným** členom |
| LLDP-MIB | susedia, ktorých každý port vidí |
| ENTITY-MIB `entPhysicalModelName`, POWER-ETHERNET-MIB | opýtané po jednom raze, len na zaznamenanie, či ich switch má (a meno modelu) |

**Prístupové a trunkové porty.** Port, ktorý je tagovaný v **dvoch alebo viacerých** VLAN, sa považuje za trunk (upozornenie pri akciách s portmi,
žiadny presun VLAN). Port, ktorý je len netagovaným členom, a to len keď boli oba zoznamy portov prečítané do konca a každý
port mosta sa dal priradiť k rozhraniu, sa zaznamená ako nie trunk. Jedna tagovaná VLAN na trunk nestačí, lebo
port telefónu vyzerá rovnako. Všetko ostatné zostáva neznáme ako predtým.

**Obmedzenia.** Každá požiadavka je ohraničená rovnako ako zvyšok čítania (riadky, čas a bajty na tabuľku; zoznamy portov
VLAN sa režú po 1 024 bajtoch, na 2 000 portoch a 4 094 VLAN). Tabuľka, ktorú switch neponúka, sa vynechá a uvedie v
podrobnostiach switcha, nikdy ako chyba; tabuľka useknutá na limite sa ukáže ako neúplná a tabuľka, ktorá je len čiastočne (napríklad zoznamy
portov, ktoré sa nedajú zviazať s rozhraniami, lebo switch nedáva mapu portov mosta), sa počíta ako čiastočná: DENIS to potom povie a
na tých portoch nekoná. Jednoduché „smart“ switche (príkladom je rodina D-Link DGS-1100) často implementujú len časť
Q-BRIDGE-MIB, alebo z neho nič nad tabuľku rozhraní.

**Ovládanie portov na týchto switchoch.** Vypnutie portu používa štandardný zápis `ifAdminStatus` na každej značke (overené
na D-Link DGS-1100-08V2). Presun portu do karanténnej VLAN na switchi, ktorý nie je Cisco IOS, ide len cez
**experimentálne všeobecné ovládanie SNMP** (4.3): predvolene vypnuté a zapínané pre každý switch administrátorom, len po
úspešnom teste zápisu na voľnom porte, len na prístupových portoch, ktoré toto čítanie dokazuje (úplné zoznamy portov VLAN, jedna netagovaná VLAN,
ktorá je `dot1qPvid` portu, žiadna tagovaná, miesto zariadenia prečítané zo switcha), so zoznamami portov prečítanými späť
po zápise. Postup, test zápisu a ako nahlásiť, čo váš switch urobil, pozri v [Ovládaní portov: switche SNMP](nac/snmp.md#experimentálne-všeobecné-ovládanie-snmp-ľubovoľný-switch-ktorý-nie-je-cisco-ios).

**Ako skontrolovať, čo váš switch odpovedá**, z akéhokoľvek počítača, ktorý sa ho smie pýtať (nahraďte komunitu a adresu; pre SNMPv3
pridajte voľby `-v3`). Ak niektorý riadok nič nevypíše, DENIS tú tabuľku tiež nedostane:

```
snmpget  -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.1.2.0                  # sysObjectID: the make
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.31.1.1.1.1             # ifName: the ports
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.1.4.1.2             # dot1dBasePortIfIndex: bridge port -> interface
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.2.2.1.2         # dot1qTpFdbPort: who is plugged in where, with the VLAN
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.4.3.1.2             # dot1dTpFdbPort: the older table
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.4.5.1.1         # dot1qPvid
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.4.3.1           # dot1qVlanStatic: names, egress and untagged port lists
snmpwalk -v2c -c COMMUNITY SWITCH 1.0.8802.1.1.2.1.4.1.1.9           # lldpRemSysName: LLDP neighbours
```

Tie isté odpovede sa dajú uložiť ako surový výpis pre hlásenie chyby (administrátorské *Načítať teraz* s `?raw=1`, pozri stránku API);
nikdy neobsahuje komunitu.

### Čo DENIS vie zo switcha prečítať

Po každom čítaní podrobnosti switcha (*Sieť* → *Sieťové prvky*, otvorte riadok) jednoduchými slovami vypíšu, čo tento switch odpovedal
a čo nie, pre každú značku, uvedenú aj neuvedenú. Značka, ktorú nikto neuviedol, sa číta cez štandardné tabuľky rovnako, je
označená **Čítanie portov cez SNMP: Experimentálne** a nedostane ovládanie portov. Značka sa neukazuje na routeri ani firewalle, ktorý DENIS nepoužíva ako switch, na
zariadení, ktoré má vlastný konektor, ani na D-Link DGS-1100, ktorého vypnutie a zapnutie portu je overené. Riadok sa ukazuje len pre to, čo switch naozaj odpovedal:

* **Porty** (IF-MIB): meno, linka, rýchlosť, zapnutý alebo vypnutý.
* **Kto je zapojený do ktorého portu** (BRIDGE-MIB `dot1dTpFdbPort`, Q-BRIDGE-MIB `dot1qTpFdbPort`; na Cisco IOS jedna tabuľka na VLAN, čítaná s `community@vlan` alebo kontextom SNMPv3 `vlan-<id>`) a **VLAN každého zariadenia**.
* **VLAN**: zoznam a mená (`dot1qVlanStaticName`) a do ktorých VLAN ktorý port patrí, tagovane či netagovane (`dot1qVlanStaticEgressPorts` / `dot1qVlanStaticUntaggedPorts`, `dot1qPvid`).
* **Susedia**: LLDP (LLDP-MIB `lldpRemTable`) a CDP na Cisco.
* **Napájanie cez Ethernet** (POWER-ETHERNET-MIB): či switch odpovedá. Len na čítanie.

Keď tabuľka chýba, namiesto nej sa zobrazí krátky dôvod (napríklad *no forwarding table over SNMP*, *LLDP is off or not
offered*, *the VLAN table answered only in part*). Dôkaz: **zdokumentované** (názvy tabuliek a OID sú štandardné MIB, RFC 4188,
RFC 4363, RFC 3621, IEEE 802.1AB); **overené** (2026-10: Cisco Catalyst 2960-X a D-Link DGS-1100-08V2, pozri nižšie); každá iná značka
**najlepší odhad**, kým neodpovie skutočný switch tej značky.

### Spojenie portu: port prístupového bodu alebo switcha, ktorý kontrolér neuviedol

Kontrolér (FortiGate, Meraki, Omada, UniFi, Catalyst 9800) často povie, na ktorom switchi prístupový bod visí, ale nie na ktorom
porte. Keď je to switch, ktorý DENIS číta cez SNMP, DENIS doplní port z toho, čo ukazuje sám switch. Používa to, čo
už je prečítané (bez dodatočného dopytovania), a len keď je odpoveď istá:

* **Najprv podľa LLDP:** switch uvádza prístupový bod ako suseda na jednom porte (jeho chassis ID je MAC adresa zariadenia, alebo
  jeho systémové meno je meno zariadenia). **Inak podľa tabuľky MAC:** MAC adresa zariadenia je naučená na práve jednom porte,
  ktorý je obyčajným prístupovým portom.
* **Nikdy sa nehádá:** port zostáva prázdny, keď je MAC adresa videná na dvoch portoch, len na uplinkoch alebo trunkoch, alebo vôbec; keď
  kontrolér už port dal; keď je linka Wi-Fi mesh; alebo keď nadradený uzol nie je switch, ktorý DENIS číta (port iného
  switcha by bol nesprávna krabica).
* **Na mape:** linka ukazuje port a riadok hovorí *port learned from <switch> by LLDP* (alebo *by the MAC table*) namiesto
  *hlásené controllerom*. Je to len zobrazenie; kvôli nemu sa nič neblokuje ani nemení a zmizne, keď
  switch zariadenie už neukazuje. `GET /api/topology/controller-clients` to nesie ako `infra[].uplink.port`, s
  `uplink.via` nastaveným na `learned from <switch> by lldp` alebo `learned from <switch> by mac table`.
* **Limity:** **najlepší odhad**: MAC adresa, ktorú kontrolér pre prístupový bod uvádza, je tá, ktorú sa jeho switch naučí. Niektoré prístupové
  body používajú na ethernetovom porte inú základnú MAC adresu; vtedy sa nič nenájde a port zostane prázdny. **overené**: zatiaľ
  nie na skutočnom zariadení (testované len so zaznamenanými dátami).

### Overené s

**Na skutočnom zariadení neoverené.** Všeobecné čítanie switcha je testované so simulovaným switchom a len so zaznamenanými odpoveďami:
simulované switche v štýle HPE ProCurve, Juniper EX, MikroTik CRS a D-Link DGS-1100 (vrátane takého, ktorý implementuje len
časť Q-BRIDGE-MIB), ručne postavená kópia odpovedí D-Link DGS-1100-08V2 a nepriateľské odpovede (nezmysly, príliš veľké zoznamy,
nesprávne typy). Riadok switcha preto nesie značku **Čítanie portov cez SNMP: Experimentálne** pre každú značku, ktorá nie je Cisco IOS (okrem D-Link DGS-1100, ktorého čítanie portov je overené, a routerov a firewallov, ktoré DENIS nepoužíva ako switche). Skutočné čítania Cisco
Catalyst 2960-X a D-Link DGS-1100-08V2 opísané v časti [Čo je overené a čo nie](#čo-je-overené-a-čo-nie)
sú staršie a týkajú sa čítania špecifického pre Cisco a portov toho D-Link; zoznamy portov VLAN, tabuľka značiek a
pravidlo pre trunk vyššie zatiaľ neboli videné na žiadnom skutočnom switchi. Experimentálny všeobecný presun VLAN a jeho test zápisu sú testované
len rovnako (switch podobný D-Link DGS-1100, ktorého zoznamy portov sledujú zápis `dot1qPvid`, jeden, ktorého zoznamy nie, jeden s
časťou Q-BRIDGE-MIB, zaznamenané odpovede DGS-1100-08V2, stratené a odmietnuté zápisy, komunity len na čítanie a nesprávne); žiadny model
nie je overený. Nahláste, prosím, čo ukazuje váš switch.

### TP-Link bez kontroléra (4.4)

Malé zariadenia TP-Link (prístupové body Omada EAP v samostatnom režime, switche Easy Smart a JetStream, routery Archer) nemajú žiadne
rozhranie REST, o ktorom by DENIS vedel, a **DENIS si ho nevymýšľa**. S nimi robí to, čo s každým zariadením:
štandardné SNMP, kde ho zariadenie ponúka, LLDP a to, čo vidí na drôte. Každé tvrdenie na tejto stránke má štítok
**zdokumentované** (na stránke, ktorú TP-Link zverejňuje, prečítanej 2. novembra 2026), **najlepší odhad** (pamäť, hlásenia z terénu, názvy výrobkov:
neoverené) alebo **overené** (na skutočnom zariadení, s dátumom). **Nič tu nie je overené: DENIS neprečítal žiadny switch ani prístupový bod
TP-Link.**

| Čo | Štítok | Zdroj a podrobnosti |
|---|---|---|
| Podnikové číslo TP-Link v SNMP je 11863. | zdokumentované | TP-Link FAQ 1330 (objekty CPU a pamäte switchov T1600/T2600, `1.3.6.1.4.1.11863.6.4...`). DENIS pomenuje zariadenie `TP-Link` podľa `sysObjectID` pod `1.3.6.1.4.1.11863` (`src/snmp_profile/vendors.tsv`). |
| Switche JetStream ponúkajú SNMP v1/v2c (Maintenance, SNMP), s komunitami len na čítanie alebo na čítanie aj zápis. | zdokumentované | TP-Link FAQ 3282 (VLAN cez SNMP na switchi JetStream). SNMP v3 sa tam len spomína, s odkazom na príručku. |
| To isté FAQ číta VLAN switcha JetStream vlastnými súbormi MIB od TP-Link, stiahnutými podľa modelu. | zdokumentované | DENIS namiesto toho číta štandardný Q-BRIDGE-MIB; či ho model JetStream vypĺňa, je **najlepší odhad**. |
| Samostatný EAP má medzi funkciami správy stránku SNMP (menované sú EAP225 3.0 a EAP245 3.0). | zdokumentované | Rýchla príručka TP-Link pre samostatný EAP. Na ktoré MIB odpovedá, **nie je zdokumentované** v tom, čo DENIS mohol skontrolovať. |
| Modely JetStream odpovedajú na štandardné tabuľky preposielania IF-MIB, BRIDGE-MIB/Q-BRIDGE-MIB a LLDP-MIB. | najlepší odhad | Testovacie dáta DENIS sú postavené z názvov výrobkov TP-Link, nie zachytené. DENIS číta každú tabuľku, ktorá odpovie, a v podrobnostiach switcha povie, ktoré odpovedali. |
| Switche Easy Smart (`TL-SG105E`, `TL-SG108E`, `TL-SG1016DE`, ...) cez SNMP odpovedajú málo alebo vôbec. | najlepší odhad | Ponuky obchodov a jedno hlásenie používateľa si odporujú. DENIS číta, čo odpovie; switch, ktorý odpovie len na `ifTable`, sa číta ako „len porty“, bez umiestnenia. |
| Samostatný EAP nie je switch SNMP; DENIS ho vidí pasívnym zachytávaním, DHCP a LLDP. | najlepší odhad | Pozri nižšie. |
| Zápis `ifAdminStatus` (vypnutie portu) funguje na ktoromkoľvek modeli TP-Link. | **nezdokumentované** | Žiadna stránka TP-Link, ktorú DENIS našiel, to nehovorí. Ovládanie portov cez všeobecnú cestu zostáva **experimentálne** pre každý model TP-Link. |

**Ako sa zariadenie TP-Link rozpozná.** Tri nezávislé náznaky, každý hlas, žiadny príkaz: **značka** zo `sysObjectID` a
`sysDescr` (riadky pre podnik 11863: `t1600`, `t2600` a `t3700` JetStream, `sg3` JetStream spravovaný, `sg2` JetStream smart,
`sg10` Easy Smart, `eap` samostatný prístupový bod, `archer` router: slová sú **najlepší odhad** z názvov výrobkov); **hardvérová
adresa** (dodávateľ podľa OUI, „TP-LINK TECHNOLOGIES“ je slabý náznak „sieťové zariadenie“, „TP-Link Systems“ je podnik domácej automatizácie Kasa/Tapo
a číta sa ako IoT); a **meno hostiteľa**, ktoré zariadenie oznamuje, keď si berie adresu (`EAP245`, `TL-SG3428`,
`Archer_C7`: model nasledovaný číslom, **najlepší odhad**). Samotné `eap` alebo `tl-` v mene nestačí.

**EAP v samostatnom režime.** Bez Omady DENIS preň nemá zoznam klientov: samostatný EAP vypisuje klientov len na vlastnej webovej
stránke (**najlepší odhad**; TP-Link dokumentuje, že samostatná webová stránka spravuje samotný prístupový bod a počas správy kontrolérom je nedostupná). DENIS vidí prístupový bod ako
zariadenie (adresu z DHCP alebo zachytávania, model z mena), vidí klientov, ako sa objavujú na drôte, a vidí jeho
polohu, keď prístupový bod alebo switch, na ktorom visí, oznamuje LLDP. Nevie vypísať klientov Wi-Fi tohto prístupového bodu,
nevie povedať, ktoré SSID klient používa, a nevie cezeň klienta zablokovať ani odpojiť. Na to prijmite prístupový bod do
kontroléra Omada a použite [konektor Omada](nac/omada.md). Ak prístupový bod odpovedá na SNMP, štandardné tabuľky, ktoré ponúka, sa
čítajú ako pri každom switchi; či to robí, je **najlepší odhad**.

**Modely TP-Link, o ktorých sa vie, že odpovedajú / neskúšané.** *Známe, že odpovedajú:* žiadne. Žiadne zariadenie TP-Link nebolo dopytované; testy používajú postavené
dáta. *Zdokumentované, že ponúkajú SNMP:* switche JetStream (FAQ 3282: T1600/T2600 menované pri objektoch CPU a pamäte v FAQ 1330) a samostatné EAP (EAP225 3.0, EAP245 3.0 menované v rýchlej príručke). *Vôbec neskúšané:* každý model, najmä
rodiny JetStream SG2/SG3/T3700, Easy Smart (TL-SG105E, TL-SG108E, TL-SG1016DE a podobné), samostatné EAP každej
generácie a routery Archer. Hlásenie, čo `snmpwalk` ukazuje na niektorom z nich (príkazy vyššie), je najrýchlejší spôsob, ako
model z tohto odseku vyradiť.

## Nastavenie

Pre dva switche otestované na skutočnom zariadení existuje rýchle nastavenie krok za krokom s príkazmi switcha, poľami DENIS, prvým testom a bežnými problémami: [Cisco Catalyst 2960-X](nac/snmp.md#rýchle-nastavenie-cisco-catalyst-2960-x) a [D-Link DGS-1100](nac/snmp.md#rýchle-nastavenie-d-link-dgs-1100). Všeobecné kroky nasledujú.

1. Na switchi vytvorte **používateľa SNMPv3 len na čítanie** (odporúčané, pozri [SNMPv3](#snmpv3)) alebo **komunitu
   SNMP v2c len na čítanie** a dovoľte ju používať **len adrese servera DENIS** (zoznam prístupu na switchi). Pri v2c
   komunita putuje nešifrovaná, preto jej dajte dlhé náhodné meno a zaobchádzajte s ňou ako s heslom, ktoré sa môže dozvedieť ktokoľvek, kto vie sledovať
   túto linku.
2. *Sieť* → *Sieťové prvky* → **+ Pridať zariadenie…**, *Pridať switch*: meno, adresa switcha (`192.168.1.2`, alebo `192.168.1.2:1161` pre
   iný port), **verzia SNMP** (nový switch začína na SNMPv3, 4.10.1) a komunita, alebo pri SNMPv3 používateľ a jeho
   heslá. Komunita a heslá sa ukladajú šifrované, nikdy sa už nezobrazia (pri úprave ich nechajte prázdne, aby sa
   zachovali) a nikdy sa neobjavia v auditnom zázname.
3. Stlačte **Načítať teraz**. Povie, koľko portov, susedov a MAC adries sa prečítalo, alebo prečo nie („no answer from the
   device“: skontrolujte, že SNMP je zapnuté, komunitu a že UDP 161 je zo servera DENIS dosiahnuteľné).
4. Otvorte **Sieť** → *Mapa*, aby ste videli switche a káble, a **Sieť** → *Sieťové prvky* (otvorte riadok switcha), aby ste videli, čo sa prečítalo. Panel zariadenia má blok **Miesto a reakcia**, ktorý hovorí, do ktorého portu je zapojené. *Sieť* → *Nastavenie* prejde tieto kroky pre viac switchov a firewall.

![Pridanie zariadenia: vyberte výrobok a DENIS sa opýta len na to, čo potrebuje](../../docs/img/network-add-equipment.png)

Dopytovanie beží zo zberača DENIS (nie v zobrazovači `denis serve`). Predvolený interval je 5 minút (60 až 3600 sekúnd).

## Vypnutie portu

Toto je jedna z akcií opísaných na stránke [Vynucovanie](enforcement.md), ktorá pokrýva aj trvania, oprávnenia
a ostatné konektory.

**DENIS predvolene sám nikdy nič neblokuje** (automatické vynucovanie je samostatný, experimentálny, predvolene vypnutý
prepínač, pozri [Vynucovanie](enforcement.md)). O každé blokovanie žiada človek s rolou administrátora, vždy o jeden port.
Presne vidí, čo sa odreže, skôr než potvrdí. Potvrdí heslom. Každé blokovanie sa
zaznamená, oznámi na každom výstražnom kanáli a uvedie, kým ho niekto nevráti.

### Zapnutie (dvakrát)

1. *Nastavenia* → **Politika reakcie**: *Správcom povoliť blokovanie zariadení z DENIS* (predvolene vypnuté; tento jeden prepínač pokrýva aj
   konektory firewallov a cloudov, pozri [Zóny a politiky](segmentation.md#konektory-vynucovania)) a najviac blokovaní
   za hodinu za všetkých administrátorov (predvolene 10). Jeho vypnutie hneď zastaví nové blokovania; porty, ktoré
   sú už vypnuté, nezapne a ich zapnutie z DENIS funguje naďalej.
2. Pre každý switch: *Sieť* → *Sieťové prvky* → switch → *Upraviť* → **Povoliť DENIS vypínať porty na tomto switchi** a zadajte
   **komunitu na zápis**. Riadok každého switcha potom hovorí *Ovládanie portov* (alebo *Port control (off)*, kým je krok 1 vypnutý)
   namiesto *Iba na čítanie*. Ako komunita na čítanie sa už nikdy nezobrazí, nikdy sa nezapíše do logu ani auditu (auditný záznam
   hovorí len `port_control: true`); nechajte ju prázdnu, aby sa zachovala, alebo zaškrtnite *Remove the write community*, aby sa vymazala. Môže
   byť rovnaká ako komunita na čítanie (niektoré lacné switche majú len jednu), ale potom každé pravidelné čítanie posiela
   komunitu, ktorá smie zapisovať, a formulár to povie.

Odporúčané na switchi, **zatiaľ neoverené pre jednotlivých výrobcov**:

* **samostatná komunita na zápis**, obmedzená zoznamom prístupu na adresu servera DENIS;
* kde switch podporuje pohľady SNMP, pohľad, ktorý dovoľuje zapisovať **len `ifAdminStatus`** (`1.3.6.1.2.1.2.2.1.7`);
* ideálne SNMP na správcovskej VLAN.

SNMP v2c posiela komunitu na zápis **nešifrovanú** pri každom vypnutí alebo zapnutí portu: rovnaká výhrada ako pri
čítaní, ale pri prístupových údajoch, ktoré vedia porty vypnúť. SNMPv3 (nižšie) tento problém nemá.

### Kto môže a ako

Len prihlásený **administrátor** s oprávnením vypínať porty: nikdy čitateľ ani editor, nikdy API token,
nikdy pod `--insecure-no-auth`. Port sa vypína z ponuky **Reagovať** (panel zariadenia, alebo port z tabuľky
portov switcha), cez dialóg reakcie a API akcií (`POST /api/nac/actions/plan`, potom
`/api/nac/actions/apply`). Cesty spred 4.2 (`POST /api/nac/plan` a `/api/nac/apply`) sú zrušené: odpovedajú
HTTP 410 a odkazujú na API akcií (jedno zaškrtnutie tam potvrdilo všetky upozornenia a použitie port neposudzovalo
znova). Port, ktorý DENIS vypol pred 4.2, sa stále znova zapne a skontroluje z *Aktívnych reakcií*.

DENIS najprv **znova prečíta switch, práve teraz**, a ukáže plán zostavený z tohto čítania: switch a port, každé
zariadenie, ktoré vie za portom pomenovať, koľko MAC adries pomenovať nevie, a každé upozornenie a odmietnutie. Plán platí
**dve minúty** a dá sa potvrdiť raz, len tým, kto o neho požiadal. Potvrdenie vyžaduje **dôvod** (3 až 200 znakov) a vaše **heslo** (nesprávne
odpovede sa počítajú do zablokovania účtu, ako pri reštarte DENIS). Tesne pred konaním DENIS port prečíta ešte raz
a odmietne, ak teraz tento index nesie meno iného portu (niektoré switche po reštarte alebo výmene modulu porty
prečíslujú). Potom pošle SET a **port prečíta späť**:

* **vypnutý**: switch ho číta ako vypnutý;
* **nepotvrdené**: SET ani spätné čítanie nedostali jasnú odpoveď; port môže, ale nemusí byť vypnutý. Skontrolujte switch, alebo
  použite **Skontrolovať teraz**;
* **odmietnuté**: switch odpovedal chybou (napríklad „this community cannot write“); nič sa nezmenilo.

### Čo DENIS odmietne, nech potvrdíte čokoľvek

* odrezanie seba samého (samozamknutie): port, za ktorým je **sám DENIS** (jeho vlastné pripojenie, a tak aj cesta, ktorou
  dosahuje switch), port, za ktorým je **brána**, port, za ktorým sa dosahuje samotný **menený switch**
  (tam je naučená jeho vlastná adresa pre správu), **port pre správu** switcha (`Fa0`/`FastEthernet0`,
  `Gi0/0`, `mgmt0`) podľa mena a port označený ako **cieľ zrkadlenia (SPAN)**: jeho vypnutie oslepí DENIS, zo
  siete by už nevidel nič, ani to, čo robí samotná akcia;
* port, ktorý **vedie k inému switchu, ktorý DENIS číta** (sused LLDP, alebo adresa chassis či správy toho switcha
  naučená za ním), alebo je portom **smerom ku koreňu spanning-tree**, ak DENIS nevie ukázať, že jeho vlastná cesta k switchu
  vedie cez iný port: jeho vlastná hardvérová adresa je naučená na inom porte tohto switcha, alebo, keď je DENIS v
  inej sieti a switch ju vôbec neučí, adresa brány (a nie na tomto porte). Kód `denis_path`
  (4.2). DENIS nečíta tabuľku ARP switcha, takže brána, ktorú DENIS pozná, zastupuje adresu, cez ktorú switch
  smeruje prevádzku DENIS; keď je DENIS v registri sám ako on a je naučený na inom porte, uplink zostáva
  možný ručne s upozorneniami (D-Link za Catalystom, keď je DENIS zapojený do Catalystu);
* port **zariadenia, ktoré používate** práve na túto požiadavku (adresa vašej relácie patrí zariadeniu za
  portom: `own_session`);
* **tabuľka preposielania prečítaná len čiastočne** (`snapshot_truncated`): prechod Q-BRIDGE alebo BRIDGE, ktorý sa
  zastavil na limite, alebo orezané tabuľky po VLAN switcha Cisco (limit riadkov, kontexty VLAN, ktoré neodpovedali,
  alebo VLAN, ku ktorej sa nedošlo a ktorú ešte žiadne čítanie neprečítalo). Ako čiastočne prečítaná sa počíta aj
  tabuľka, ktorú switch vracia mimo poradia, pri ktorej prestane odpovedať alebo na ktorú neodpovie, hoci pri skoršom
  čítaní odpovedal; tabuľku Q-BRIDGE, ktorá neodpovedá, nikdy nenahradí kratšia z BRIDGE-MIB. VLAN, ku ktorým sa
  nedošlo a ktoré sú prenesené z čítania, ktoré ich čítalo naposledy, sú úplné. Čítanie tesne pred akciou s portom
  prechádza VLAN switcha Cisco ako pravidelné čítanie (vlastné *VLAN na jedno čítanie*, pokračuje tam, kde skončilo
  posledné čítanie);
* zoznam, ktorý DENIS nedokáže prečítať (register, upozornenia na konflikt adries, aktívne akcie, potvrdené brány,
  značky portov a rozhrania zariadenia: `unreadable`): nikdy sa nečíta ako prázdny. Na upozornenia na konflikt adries
  sa pýta len o zariadeniach za portom (jeho tabuľka preposielania, susedia LLDP, ručne umiestnené zariadenie):
  upozornenie, ktoré DENIS nedokáže prečítať, alebo viac upozornení o jednom zariadení, než jedna odpoveď obsiahne bez takého, ktoré ho pomenúva,
  odmietne port toho zariadenia, nie zvyšok switcha. Keď ponuka Reagovať port nedokáže posúdiť, povie to
  (`unreadable`), namiesto aby ho ukázala bez odmietnutí;
* zariadenie, ktorého identita je spochybnená: otvorené upozornenie na **konflikt adries**, alebo jeho MAC naučená na **viac ako jednom prístupovom
  porte** práve teraz (klonovanie MAC, útok typu man in the middle: port môže patriť obeti). Správny port nájdite ručne;
* zariadenie alebo adresa na zozname **Nezasahovať**, alebo chránené zariadenie za portom;
* čokoľvek okrem **fyzického ethernetového portu** (`ifType` 6): žiadne rozhrania VLAN, port-channels (`ifType` 161), loopbacky ani
  CPU;
* zariadenie, ktoré sa **medzi náhľadom a potvrdením zmenilo**: tesne pred SET DENIS prečíta tabuľku preposielania switcha
  ešte raz a zastaví sa, bez zmeny a bez zápisu, ak plánované zariadenie už na porte nie je
  (odpojené, vymenené), je naučené niekde inde, alebo je na porte iné zariadenie;
* switch, ktorý nevrátil **žiadnu tabuľku preposielania**, alebo položky preposielania bez mapy portov mosta: DENIS nevie povedať,
  čo je na porte, a nebude hádať. **Mnohé lacné „smart“ switche sú také** (D-Link DGS-1100-08V2
  je jeden z nich): DENIS ich porty číta, ale žiadny z nich nevie vypnúť;
* zariadenie, ktoré DENIS práve teraz **nevidí** na žiadnom prístupovom porte;
* port, ktorý je **na switchi už vypnutý** (aby vrátenie blokovania nikdy nemohlo zapnúť port, ktorý niekto
  zámerne vypol), alebo ktorého stav switch neuvádza;
* viac než hodinový limit, iná akcia na tom istom switchi v chode, switch bez komunity na zápis, alebo switch,
  ktorý sa pravidelne nečíta (DENIS by si nemohol všimnúť, že sa port vrátil).

Povolené, ale len po zaškrtnutí, že rozumiete, čo sa odreže navyše (napríklad *Rozumiem, že to odreže všetko za týmto portom.*): **viac MAC** za
portom (stolový telefón s PC za ním, malý switch pod stolom), **sused LLDP, ktorý nie je switch** (prístupový
bod: každý bezdrôtový klient za ním), alebo práve teraz **nič nezaznamenané** na porte.

### Porty, ktoré nie sú obyčajné prístupové porty: len ručne, s upozorneniami na zaškrtnutie

Do 4.2 sa odmietali. Teraz rozhoduje administrátor a DENIS dôrazne upozorňuje (rozhodnutie majiteľa z 19. októbra
2026). Každé z nich je **samostatné upozornenie, ktoré treba zaškrtnúť v pláne a znova pri jeho použití**, popri
povinnom dôvode, vašom hesle a napísanom názve portu na potvrdenie. Každé upozornenie pomenúva port, hovorí, koľko MAC
adries je na ňom naučených a ktoré switche, prístupové body alebo iné zariadenia sú za ním, a čo jeho
vypnutie odreže:

| Upozornenie (kód) | Kedy |
| --- | --- |
| `uplink` | sused LLDP na porte je iný switch, ktorý DENIS číta (len keď je ukázané, že DENIS dosahuje switch cez iný port; inak odmietne `denis_path`) |
| `switch_behind` | MAC chassis alebo adresa správy iného switcha, ktorý DENIS číta, je naučená na porte (rovnaká podmienka) |
| `trunk` | za portom je viac MAC, než má prístupový port (predvolene 24; administrátor ich môže znížiť, 1 až 24, cez `trunk_mac_threshold`, nikdy zvýšiť) |
| `trunk_port` | switch hovorí, že port je **trunk 802.1Q** (Cisco IOS), aj s jednou MAC za ním |
| `lag_member` | port je členom **EtherChannel/LAG** (na každom switchi, ktorý to hlási) |
| `cdp_neighbour` | zariadenie Cisco sa na porte ohlasuje cez **CDP** (switch, prístupový bod, router, IP telefón Cisco) |
| `class_unknown` | port Cisco IOS, ktorého režim trunku switch neuviedol, pokiaľ za ním nie je práve jedno zariadenie a žiadny sused; alebo ktorýkoľvek port, keď switch dal iba časť tabuľky, ktorá menuje susedov, trunky alebo agregáciu liniek (keď DENIS nevie ukázať, že jeho vlastná cesta k switchu ide cez iný port, čiastočne prečítaná tabuľka susedov odmieta s `denis_path`) |
| `behind_port` | každý port, ktorý jediné pravidlo portu nenazýva obyčajným prístupovým portom (uplink, trunk, tam naučené sieťové zariadenia, spanning tree, port označený ako nespravované zariadenie), s počtom a menami toho, čo je za ním |

Tieto porty DENIS **nikdy nenavrhuje** (dialóg reakcie ich uvádza pod *Iba ručne*, s upozornením, nikdy ako
odporúčanú voľbu) a **automatizácia ani Autopilot na nich nikdy nekonajú**: nikdy neprijímajú plán, ktorý má upozornenie.
Tesne pred zápisom DENIS port prečíta ešte raz; ak potom nájde druh portu, na ktorý plán, ktorý ste potvrdili,
neupozornil, nič nezmení a požiada vás naplánovať znova. Presun VLAN zostáva na trunku a člene agregácie odmietnutý
(nemajú jedinú prístupovú VLAN, ktorú by bolo možné zmeniť) a na každom porte s viac ako jedným zariadením za ním.

Členstvo v LAG sa číta z `dot3adAggPortAttachedAggID` a `ifStackStatus`, keď ich switch má; switch, ktorý
nemá ani jedno, nevie ukázať, že port je členom agregácie.

### Cisco IOS: jedna tabuľka preposielania na VLAN

Cisco IOS poskytuje BRIDGE-MIB po VLAN: komunita `public@20` ukazuje tabuľku VLAN 20, obyčajné `public` len
tabuľku VLAN 1 (a IOS neposkytuje tabuľky Q-BRIDGE). Keď switch povie, že je Cisco IOS (`sysObjectID` pod
1.3.6.1.4.1.9 a `sysDescr` pomenúvajúci IOS, nie NX-OS ani ASA), DENIS vypíše VLAN (CISCO-VTP-MIB, inak prístupové
VLAN portov) a mapu portov mosta a tabuľku preposielania prečíta raz pre každú, s `<community>@<vlan>`.
Číta najviac 64 VLAN na čítanie (nastavuje sa pre switch pod *VLAN prečítané na jedno čítanie*, 2 až 512) a najviac 30 sekúnd,
zastaví sa po dvoch VLAN za sebou bez odpovede (zariadenie neindexuje podľa komunity) a to, čo vynechalo,
zaznamená v podrobnostiach switcha (Sieť → Sieťové prvky) ako neúplné čítanie; obyčajná tabuľka sa používa vždy, keď čítanie po VLAN nič nedá.
**Switch s viacerými VLAN sa číta naprieč čítaniami:** VLAN 1 sa číta zakaždým (naposledy, po ostatných: jeho obyčajná tabuľka
sa číta aj tak, takže mu nikdy neberie čas z čítania pred nimi) a ostatné striedavo, každé čítanie pokračuje tam, kde
skončilo predchádzajúce (limit alebo 30 sekúnd), takže každá VLAN sa prečíta do niekoľkých čítaní. VLAN, ku ktorým čítanie
nedôjde, si ponechávajú položky z čítania, ktoré ich čítalo naposledy, okrem zariadenia, ktoré toto čítanie videlo inde (ukazuje sa len
tam, kde je teraz), a podrobnosti switcha hovoria, ktoré VLAN to sú. Keď každú VLAN niekedy prečítalo nejaké čítanie, tabuľka takého
switcha sa počíta ako úplná (poznámka v podrobnostiach switcha, nie neúplné čítanie): akcie s portom a karanténa cez VLAN kvôli tomu
neodmietajú. Dovtedy (prvé čítania po pridaní switcha alebo aktualizácii) je to neúplné čítanie. Nastavenie
pre switch vo formulári switcha (`cisco_per_vlan`):
*Automaticky* (predvolené), *Always* alebo *Never*. Ostatné switche sa takto nikdy nečítajú. Otestované na
Catalyst WS-C2960X-48TS-L (IOS 15.2(7)E4) s SNMPv2c a SNMPv3.

### Cisco IOS: čo switch potrebuje na akcie s portmi

* **SNMPv3:** používateľ na zápis v skupine, ktorej pohľad na zápis obsahuje **oboje**, `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) a
  `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`), pozri [kroky SNMPv3](#nastavenie-snmpv3-na-switchi-cisco-ios-catalyst-2960-x).
  Len s `ifAdminStatus` v pohľade *Vypnúť port* funguje a *Presunúť port do karanténnej VLAN* na switchi zlyhá.
* **SNMPv2c:** **Zapisovacia SNMP community** vo formulári switcha (*Povoliť DENIS vypínať porty na tomto switchi*), s
  pohľadom na zápis, ktorý obsahuje tie isté dva objekty. **Bez komunity na zápis switch neponúka žiadne akcie s portmi:**
  *Vypnúť port* a *Presunúť port do karanténnej VLAN* jednoducho v dialógu reakcie chýbajú, bez chyby.
  Ak akcie chýbajú, skontrolujte najprv komunitu na zápis.
* Pre karanténnu VLAN aj samotnú VLAN a zaškrtnutie *Túto VLAN som otestoval* (pozri
  [dialóg reakcie](#dialóg-reakcie-a-karanténa-cez-vlan-41)).

### Cisco IOS: VLAN, ktoré mlčia

Niektoré VLAN nedajú tabuľku preposielania, aj keď všetko ostatné funguje. Bežné dôvody:

* **VLAN nemá aktívny port.** IOS drží tabuľku preposielania (a inštanciu spanning-tree) len pre VLAN, ktorá má
  aspoň jeden port zapnutý v nej. VLAN bez zapojeného zariadenia, alebo taká, ktorá existuje len na trunkoch, neodpovie nič.
  `show spanning-tree vlan 20` potom povie, že inštancia neexistuje. To je normálne a nie je čo opravovať.
* **VLAN nemá kontext SNMP pre používateľa DENIS.** Pri SNMPv3 je každá VLAN kontextom `vlan-<n>` a skupina na čítanie
  potrebuje riadok `snmp-server group <RO group> v3 priv context vlan- match prefix read <read view>`. Bez neho mlčí každá VLAN
  okrem VLAN 1. Pri SNMPv2c musí switch prijať `<community>@<vlan>`.

  Riadok, ktorý DENIS ukazuje na karte switcha s tlačidlom na kopírovanie, je rovnaký:

  ```
  snmp-server group <group> v3 priv context vlan- match prefix read <view>
  ```

  **Overené** na Catalyst 2960-X, IOS 15.2(7)E4, SNMPv3, 3. novembra 2026: skupiny `DENIS-RO` a `DENIS-RW` nemali
  kontext `vlan-`. Po pridaní riadka do nich čítania po VLAN fungovali: čítanie narástlo z 20 na 29 MAC adries
  a VLAN každého zariadenia bola k dispozícii. Pri SNMPv2c je ekvivalentom to, že komunita sa prijíma s
  `<community>@<vlan>` (zdokumentované, neoverené).

Čo DENIS potom robí: prečíta zvyšok. VLAN, ktoré odpovedali, sa používajú ako zvyčajne a podrobnosti switcha pomenúvajú VLAN,
ktoré neodpovedali. Od 4.2.4 sa akcia s portom odmietne len na porte, ktorý nesie VLAN, ktorú DENIS nevedel prečítať (DENIS
nevie povedať, čo je tam za ním); každý iný port switcha sa dá vypnúť alebo presunúť ako zvyčajne.

### Riešenie problémov so switchom Cisco

Príkazy switcha spúšťajte v privilegovanom režime switcha. V príkladoch VLAN 20 zastupuje dotknutú VLAN a
`192.0.2.2` switch.

| Text v podrobnostiach switcha (Sieť → Sieťové prvky) | Príčina | Kontrola | Riešenie |
|---|---|---|---|
| „VLANs 20, 30 did not answer their per-VLAN read; the others were read.“ | VLAN nemajú zapnutý port, alebo používateľ na čítanie pre ne nemá kontext | `show vlan brief` (je tam VLAN, ktoré porty), `show interfaces status` (je niektorý z tých portov *connected*), `show spanning-tree vlan 20` (existuje inštancia) | Žiadny zapnutý port: nie je čo opravovať, VLAN sa prečíta, keď v nej bude zariadenie. Porty zapnuté: pridajte riadok `context vlan- match prefix` do skupiny na čítanie (SNMPv3) |
| „The switch did not answer the per-VLAN reads (VLANs ...)“ | Žiadny kontext VLAN pre tohto používateľa alebo komunitu nefunguje | `show snmp group` (skupina na čítanie potrebuje druhý riadok s `context vlan-`), `show snmp user` (používateľ je v tej skupine) | Pridajte `snmp-server group <RO group> v3 priv context vlan- match prefix read <read view>`; pri SNMPv2c overte, že komunita sa prijíma s `@<vlan>` (test nižšie) |
| Vypnúť port a Presunúť port do karanténnej VLAN chýbajú v dialógu reakcie | Vo formulári switcha nie je používateľ na zápis (SNMPv3) ani komunita na zápis (SNMPv2c) | Formulár switcha, *Povoliť DENIS vypínať porty na tomto switchi* | Zadajte používateľa na zápis alebo komunitu na zápis |
| Presun do karantény zlyhá, Vypnúť port funguje | Pohľad na zápis neobsahuje `vmVlan` | `show snmp view \| include DENIS` (pre pohľad na zápis musia byť uvedené `1.3.6.1.2.1.2.2.1.7` aj `1.3.6.1.4.1.9.9.68.1.2.2.1.2`), `show snmp group` (ktorý pohľad používa skupina na zápis) | Pridajte `snmp-server view <write view> 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included` |
| „The switch rejected the authentication ...“ | Protokol alebo heslo sa medzi switchom a DENIS líši | `show snmp user` (protokol overovania a súkromia používateľa) | IOS 15.2: SHA-1 a AES-128 v DENIS; zadajte heslá znova |
| „No answer from the device“ | UDP 161 blokované, zoznam prístupu, nesprávny používateľ alebo komunita, nesprávne heslo súkromia | `show snmp user`, `show snmp group`, zoznam prístupu v nich menovaný | Povoľte adresu servera DENIS v zozname prístupu; skontrolujte používateľa a heslá |
| *Engine ID changed* | Switch bol vymenený alebo jeho konfigurácia SNMP zresetovaná | `show snmp engineID` | Potvrďte nové engine ID v *Sieť → Sieťové prvky* (ak sa engine ID zmenilo zámerne, vytvorte používateľov znova) |

**Test z iného počítača.** Zoznam prístupu povoľuje len server DENIS, preto test spustite tam, alebo do zoznamu prístupu na čas testu pridajte
adresu testovacieho počítača a potom ju odstráňte. Prechod číta tabuľku preposielania VLAN
20 (`dot1dTpFdbPort`); pár riadkov výstupu znamená, že VLAN sa dá čítať, žiadny výstup, že mlčí:

```
# SNMPv2c: the read community with @ and the VLAN number
snmpwalk -v2c -c '<read community>@20' 192.0.2.2 1.3.6.1.2.1.17.4.3.1.2
# SNMPv3: the same user, the context vlan-20
snmpwalk -v3 -l authPriv -u denis-ro -a SHA -A '<auth password>' -x AES -X '<privacy password>' -n vlan-20 192.0.2.2 1.3.6.1.2.1.17.4.3.1.2
```

Nenechávajte heslá v histórii shellu: napíšte ich na výzvu, alebo potom históriu vymažte.

**Overené s:** Cisco Catalyst 2960-X, IOS 15.2, so SNMPv3 `authPriv` (SHA-1 a AES-128) a so SNMPv2c s
komunitou na zápis. Vypnutie portu a presun portu do karanténnej VLAN boli overené v laboratóriu majiteľa.
Tie isté dve akcie, test zápisu a čítanie tabuliek portov, MAC a VLAN boli overené aj v pieskovisku Cisco DevNet 29. októbra 2026, na Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) a na Catalyst C9200CX-12P-2X2G (IOS XE 26.02.1, SNMPv3). Novšie obrazy IOS XE môžu odmietnuť staršiu konfiguráciu SNMPv2c: použite tam SNMPv3 (funguje cez správcovské VRF). Virtuálne laboratórne switche, ktoré cez SNMP nedávajú tabuľku preposielania (Cisco IOL), sa čítajú len pre porty; DENIS ich porty nepresúva ani nevypína.

### Vrátenie späť, odchýlka a čo sa oznamuje

* **Povoliť** (*Sieť* → *Reakcia* → *Momentálne blokované systémom DENIS*, alebo karta portu v *Sieťové prvky*) chce jedno obyčajné potvrdenie a žiadne heslo a
  funguje, aj keď je ovládanie portov vypnuté. DENIS zapína len porty, ktoré vypol **on** (vlastná účtovná kniha), po kontrole, že
  index stále nesie to isté meno portu.
* Odstránenie switcha alebo jeho komunity na zápis, kým sú porty, ktoré DENIS vypol, stále vypnuté, si najprv pýta potvrdenie:
  potom ich DENIS už nevie zapnúť; muselo by sa to urobiť na switchi.
* **Odchýlka**: každé pravidelné čítanie číta `ifAdminStatus`. Port, ktorý DENIS vypol a ktorý je znova zapnutý (`no shutdown` na
  switchi, alebo sa switch reštartoval), sa zaznamená ako *switched on outside DENIS*, zapíše ho `system` a oznámi sa.
  DENIS ho sám nikdy nevypne znova.
* **Reštarty**: na mnohých switchoch je port vypnutý cez SNMP vypnutý len v bežiacej konfigurácii a po reštarte switcha sa
  zapne, pokiaľ niekto konfiguráciu neuloží. **Blokovanie od DENIS nie je zaručené, že reštart switcha
  prežije.** Platí to aj naopak: ak niekto uloží konfiguráciu switcha, kým DENIS drží port vypnutý (alebo v karanténnej
  VLAN), je to aj v uloženej konfigurácii. DENIS vracia len bežiacu konfiguráciu, takže po neskoršom reštarte môže byť port
  znova vypnutý (alebo v karanténnej VLAN). Keď DENIS opatrenie uvoľní, konfiguráciu uložte znova. (Najlepší odhad: podľa toho,
  ako switche uchovávajú konfiguráciu, na switchi neskúšané.)
* Každé blokovanie, zapnutie, výsledok *nepotvrdené* a odchýlka idú do **každého povoleného výstražného kanála**, bez ohľadu na jeho
  minimálne skóre a režim údržby. Kým platí akákoľvek akcia DENIS, **Stav** zobrazuje upozornenie s ich počtom. Porty, ktoré prvé ovládanie portov (4.0 a 4.1, pred 4.2) vypli, nemajú vlastný koniec: **Stav** ich pomenúva v druhej poznámke, „actions made by DENIS through a route it no longer uses have no end time“, s počtom portov switchov (a blokovaní vytvorených cez vlastnú požiadavku Block konektora, iného takého druhu), a `GET /api/nac` nesie počty ako `without_end`, za lokality, ktoré čitateľ vidí (poznámka počíta každú lokalitu). Každý, kto
  vidí *Sieť*, vidí zoznam portov, ktoré DENIS vypol (kto, kedy); dôvod vidia a zapínať môžu len administrátori.
* Auditný záznam zapisuje `nac.plan.refused`, `nac.disable`, `nac.disable.denied` (nesprávne heslo, vypršaný plán, premenovaný
  port), `nac.restore`, `nac.check`, `nac.drift` a `nac.settings`. Žiadna komunita sa v nich nikdy neobjaví.

### Dialóg reakcie a karanténa cez VLAN (4.1)

Každý switch sa ponúka aj v dialógu reakcie (tlačidlo Reagovať), s dvoma akciami. Tlačidlá vyššie fungujú
ďalej ako predtým.

* **Vypnúť port** s **trvaním** (predvolená je jedna hodina; trvalé vyžaduje ďalšie zaškrtnutie). Po uplynutí času
  DENIS port znova zapne a uvoľnenie urobí to isté. Je to jedna akcia na fyzický port, na potvrdenie napíšete meno
  portu, port sa tesne pred zmenou prečíta znova a port, ktorý medzitým niekto zapol, sa
  zaznamená ako *removed elsewhere* a znova sa nevypne.
* **Presunúť port do karanténnej VLAN**. Vo formulári switcha pod *Karanténa cez VLAN* zadajte
  VLAN, ktorú ste postavili pre karanténu (2 až 4094, nie 1002 až 1005), a zaškrtnite *Túto VLAN som otestoval*. Bez zaškrtnutia switch
  karanténu neponúka. DENIS doň presunie **jeden prístupový port** a späť (Cisco IOS: `vmVlan`; ostatné switche:
  `dot1qPvid`, čo je experimentálne); nikdy nevytvára VLAN, jej DHCP, bránu ani žiadne pravidlo. Zariadenie so statickou adresou a každé
  zariadenie OT sa jednoducho odreže, kým sa port neobnoví. Odmietnuté, nech potvrdíte čokoľvek: trunk alebo člen
  EtherChannel (niet jedinej prístupovej VLAN na zmenu: namiesto toho ho vypnite ručne), port pre správu, zrkadlový port, port
  brány alebo samotného DENIS, port s viac ako jedným zariadením alebo susedom (telefón, prístupový bod; to pokrýva
  uplink), hlasová VLAN, overovanie 802.1X alebo podľa MAC, VLAN, ktorá na switchi neexistuje, a port, ktorý
  v nej už je. Voliteľný *bounce* port raz vypne a zapne, aby si zariadenie
  znova vypýtalo adresu; predvolene je vypnutý. Podrobnosti, OID a to, čo nebolo overené, sú v
  [Ovládaní portov cez SNMP](nac/snmp.md#dialóg-reakcie-41-vypnúť-port-alebo-ho-presunúť-do-karanténnej-vlan).

## Switche na viacerých lokalitách

Keď má tenant dve alebo viac lokalít (miestne zachytávanie a jedného alebo viacerých agentov), formulár switcha ponúka
**Lokalita**. Switch viazaný na lokalitu umiestňuje len zariadenia tejto lokality: tá istá MAC adresa na dvoch
lokalitách sú dve zariadenia, každé umiestnené na switchi vlastnej lokality, a zmena topológie (presunuté zariadenie, zmena
VLAN, nové zariadenie na sledovanom porte) sa vyvolá na zariadení lokality switcha. Nové zariadenie
nájdené na sledovanom porte sa vytvorí v lokalite switcha.

Switch, ktorý **nie je viazaný**, funguje ďalej ako predtým (platí pre celého tenanta), ale nevie povedať, ktorej
lokality zariadenie MAC je, keď ju zariadenia dvoch lokalít zdieľajú: k takej MAC sa nepripojí nič (počíta sa v
`denis_topology_ambiguous_mac_total`), namiesto hádania. Keď je viazaný aspoň jeden switch, ovládanie portov (NAC)
sa na polohu zariadenia pýta len switchov viazaných na lokalitu zariadenia a nikdy nekoná na zariadení jednej lokality
cez switch inej. Keď zariadenie vidí len switch, ktorý nie je viazaný na žiadnu lokalitu, dialóg reakcie
to povie („Only a switch that is not bound to this device's site sees it“), kým mapa zariadenie stále kreslí
na tomto switchi (4.5). Keď uložíte zoznam,
konzola ponechá väzbu každého switcha (formulár ju posiela späť): klient API, ktorý zoznam ukladá, musí posielať
aj `site`, inak switche odviaže.

**Dvaja ľudia ukladajú zoznam (4.5).** `GET /api/switches` odpovedá s `revision`; `PUT`, ktorý ju uvedie, je odmietnutý s
409 (`code: stale`, aktuálna `revision`), keď sa zoznam medzitým zmenil, a konzola ho prečíta znova,
takže editor otvorený skôr nikdy neodstráni switch pridaný niekým iným. `PUT` bez `revision` sa nekontroluje (starší
klient API). Auditný záznam pomenúva id switchov, ktoré uloženie pridalo, odstránilo a zmenilo. Uložený zoznam, ktorý sa nedá prečítať,
je chyba, nikdy prázdny zoznam: nič sa nezabudne a dopytovacia slučka čaká, kým sa dá znova prečítať.

## Ako sa zariadenie umiestni

* Zariadenie sa kreslí na porte, na ktorom bola **naučená jeho MAC adresa**. Ak je naučená na viacerých miestach, vyhráva port s
  **najmenším** počtom ďalších MAC za sebou: prístupový port poráža uplink.
* Port, ktorý vedie k **inému switchu, ktorý dopytujete** (hovorí to LLDP), alebo za ktorým je **viac ako 24 MAC**, je
  trunk: to, čo sa naučí, je len „niekde nižšie“, takže sa o žiadnom zariadení netvrdí, že je do neho zapojené. Zariadenie sa objaví
  na svojom skutočnom porte, keď pridáte aj switch, na ktorom visí.
* Sused, ktorý sa **sám ohlasuje cez LLDP** (prístupový bod, telefón), sa nakreslí s tým, čo hovorí, a priradí sa k
  registru podľa MAC chassis.
* MAC na prístupových portoch, ktoré **nie sú v registri**, sa len počítajú (mapa povie koľko).
* **Tabuľka prečítaná napoly (4.5).** Keď switch prestane odpovedať uprostred tabuľky (zaneprázdnený, strata paketov po
  opakovaniach), tabuľka sa označí ako prečítaná len čiastočne (štítok *Neúplné údaje*), každá akcia s portom na tomto switchi je
  kvôli nej odmietnutá a zariadenie z nej umiestnené nie je isté. Tabuľka preposielania Q-BRIDGE, ktorá zlyhala napoly, sa
  nenahradí BRIDGE-MIB (ktorý mnohé takéto switche vyplnia len pre jednu VLAN). Čítanie sa aj tak uloží.
* **Switch, ktorý sa chvíľu nečítal (4.5).** Keď switch, ktorý DENIS čítal nedávno, vidí zariadenie, switch naposledy čítaný viac ako
  dve čítania dozadu (pozastavený, neodpovedá) sa pre dialóg reakcie nepočíta; sám o sebe jeho staré čítanie dáva dôvod „last
  placed ... minutes ago“. Mapa stále kreslí to, čo povedalo staré čítanie.
* **Port nájdený len podľa čísla (4.5).** Keď oznámenie LLDP neuvádza port, ktorý DENIS vie spárovať podľa mena, a port sa nájde
  len podľa lokálneho čísla portu LLDP (ifIndex len na niektorých switchoch), zariadenie sa tam ukáže, ale nikdy ako umiestnenie,
  o ktorom je DENIS istý (`via: lldp_number`, dôvod `location_by_number`).
* **Naučené na porte, ktorý switch nepomenoval (4.10.1).** Keď má druhý, nedávno čítaný switch zariadenie samotné na
  porte, ktorý nepriradil k rozhraniu, zariadenie môže byť zapojené tam: umiestnenie na prvom switchi sa ukáže, ale
  DENIS si ním nie je istý (dôvod `no_ifindex`). Nepomenovaný port, na ktorom sú aj iné zariadenia, vedie inam a
  nepočíta sa.
* **Prenesené VLAN Cisco (4.5).** Položky VLAN, ku ktorej jedno čítanie nedošlo, sa preberajú z predchádzajúceho čítania len vtedy,
  keď to čítanie čítalo to isté zariadenie (chassis id, meno, sysObjectID) a je najviac tri hodiny staré. Inak sa VLAN
  počíta ako neprečítaná a akcie s portom na jej portoch sú odmietnuté.
* **Tiché zariadenie, ktoré switch zabudol (4.6.0).** Switch po čase starnutia (často
  päť minút) zahodí MAC adresu, ktorá nič neposiela, takže televízor alebo prijímač, ktorý je zapnutý, ale tichý, by stratil svoj port na mape a nakreslil by sa pod
  bránou ako „neumiestnený“. Mapa ho potom nakreslí na porte, na ktorom bol naposledy naozaj videný, označený *naposledy videné na tomto porte*
  (`via: "remembered"` v `GET /api/topology`), keď platí všetko toto:
  * DENIS sám videl zariadenie v sieti za posledných 15 minút (zachytávanie, ARP, DHCP alebo agent). Pamäť nikdy
    zariadenie nerobí prítomným; zariadenie, ktoré DENIS za posledných 15 minút nevidel, sa tam nenakreslí.
  * Nič v aktuálnom čítaní ho neumiestňuje: žiadny switch ho neučí na porte, ktorý zariadenia umiestňuje, a samo sa
    neohlasuje. Switch, na ktorom bolo naposledy videné, ho teraz neuvádza na žiadnom porte. Aktuálne čítanie vždy vyhráva.
  * Posledné pozorovanie je staré najviac 30 minút, je to najnovšie uložené pre tú MAC, bolo na prístupovom porte známom podľa
    čísla (ifIndex), tento port je stále zapnutý, jeho linka sa odvtedy nezmenila a teraz je prístupovým portom.
  * Port nie je uplink. Port, ktorý sa niekedy naučil vlastnú adresu iného switcha alebo routera (linka LLDP k
    switchu, ktorý DENIS číta, koreňový port spanning-tree alebo blokovaný port, sused CDP či LLDP, ktorý je sieťové zariadenie,
    alebo adresa sieťového zariadenia v jeho tabuľke preposielania alebo v uloženej histórii portu), zostáva uplinkom
    sedem dní, aj cez zlyhané čítanie. Táto pamäť sa drží v programe (najviac 4 096 portov) a po reštarte sa začína
    znova z uloženej histórie. Pozorovania na takýchto portoch sa nikdy nepoužijú.

  Pozorovanie Wi-Fi z kontroléra vyhráva nad zapamätaným portom. Zapamätané miesto je len pre mapu a panel
  zariadenia: dialóg reakcie, akcie s portmi, záznam zmien a každé pravidlo používajú len aktuálne čítanie. Testované
  proti testovacím dátam, na skutočnom zariadení zatiaľ nie.
* **Vždy jedno čítanie switcha naraz (4.5).** Dopytovacia slučka, *Načítať teraz* a čítanie pred akciou s portom sa striedajú a
  čítanie nikdy nenahradí novšie.

### Testovanie prístupových údajov na zápis

Nesprávna komunita alebo používateľ na zápis sa inak zistí uprostred incidentu. `POST /api/switches/{id}/test-write` (administrátori, ktorí smú konať, a len keď je zapnuté vynucovanie) ich otestuje bez toho, aby čokoľvek zmenil: DENIS vyberie fyzický port, ktorý je vypnutý alebo nemá linku, bez naučeného zariadenia, bez suseda a bez linky k inému switchu, ktorý číta, a ktorý je podľa rovnakých pravidiel ako pri skutočnej akcii obyčajným prístupovým portom. Port prečíta znova, nastaví `ifAdminStatus` na **hodnotu, ktorú port už má**, a prečíta ho späť. Ak switch taký port nemá, DENIS to povie a nič nezapíše; odpojte alebo vypnite nepoužívaný port, switch prečítajte znova a test zopakujte. Test sa audituje (`nac.write_test`), berie zámok switcha na jednu akciu naraz a pri SNMPv3 sa riadi rovnakým pravidlom laboratórneho prepínača ako skutočná akcia.

### Roly portov

Každý port v `GET /api/topology` (`switches[].ports[]`) nesie `role` a `role_reason`: `uplink` (vedie k inému switchu, ktorý DENIS číta), `lag`, `trunk`, `management`, `infrastructure` (CDP alebo LLDP hovorí, že je tam sieťové zariadenie), `unknown` (port Cisco, ktorého režim trunku DENIS nevie určiť) alebo `access`. Slová pochádzajú z jedinej funkcie (`topology::port_role`), ktorá číta tie isté údaje, podľa ktorých ovládanie portov odmieta, takže port nikdy nemá jedno slovo na mape a iné v odmietnutí. Tá istá odpoveď nesie `gateway` (`{asset_id, ip, mac, switch, port, confidence: "likely", evidence[]}` alebo `null`): zariadenie, ktoré DENIS dnes považuje za bránu (z vlastnej trasy), a kde switch hovorí, že je zapojené.

### Brána a ako si je DENIS istý

DENIS hľadá zariadenie, ktoré pripája vašu sieť k internetu, z niekoľkých svedkov a povie, ako si je istý. Už neverí len
adrese, cez ktorú smeruje vlastný hostiteľ (nesprávne na správcovskej VLAN, za druhým routerom, alebo na zberači, ktorý nie je vo
vašej sieti).

* **Čo sa hovorí klientom.** Router, ktorý servery DHCP rozdávajú zariadeniam (voľba 3), počítaný v čase. Tri pozorovania a zariadenie,
  ktoré tú adresu drží, robia bránu **istou**.
* **Kto nesie internetovú prevádzku.** Zariadenie na druhom konci rámcov na verejné adresy a z nich.
* **Vlastná trasa DENIS.** Signál z 4.1, zachovaný ako **pravdepodobný**.
* **Switch, ktorý smeruje.** Switch, ktorý DENIS číta a ktorý hovorí, že smeruje (`ipForwarding`, `sysServices`) a drží adresu brány, sa
  ukazuje ako samotná brána a ako jadro.
* **Virtuálna adresa.** Adresa VRRP, HSRP alebo GLBP je jedna brána, nech za ňou stoja akékoľvek routery.
* **Podobnosť.** Zariadenie, ktoré odtlačok nazýva routerom, keď sa nič iné nevie, je **možné**.

Keď trasa a to, čo sa hovorí klientom, ukazujú na rôzne zariadenia (zberač na správcovskej VLAN, krabička poskytovateľa pred vaším
vlastným firewallom), istá sa ukáže prvá a druhá sa označí **neistá**, s dôvodom slovami. Dve brány, z ktorých každá obsluhuje
vlastné siete, sa ukazujú obe. Každá karta má **Prečo si to DENIS myslí**.

Administrátor môže bránu **Potvrdiť**, **Zmeniť…**, povedať **Je ich viac…**, alebo **Zistiť znova** (zabudnúť, čo bolo
potvrdené ručne). To, čo potvrdil človek, má prednosť pred každým odvodením, audituje sa a robí zariadenie Nezasahovať rovnako ako brána,
ktorú pomenúva trasa; pridáva len odmietnutie. Jadrový switch (switch, do ktorého je brána zapojená, alebo sám switch vrstvy 3) je
vrchol mapy; administrátor môže pomenovať iný. Switche videné cez LLDP, ktoré DENIS nečíta, sa ukazujú ako sivé krabičky s
**Pridať…** (formulár sa otvorí s ich adresou správy) a **Označiť ako nespravované** (hub, hlúpy switch).

Čo DENIS nerobí: neučí sa masku ani VLAN každého prenájmu DHCP (siete sa ukazujú ako skupiny /24), nesonduje
počet skokov, takže druhý router pred vaším sa ukáže len ako nesúlad medzi trasou a tým, čo sa hovorí klientom, a
nečíta predvolenú trasu switcha vrstvy 3.

Spanning tree pomáha pri uplinkoch: port smerom ku koreňovému mostu a porty držané v blokovaní sa považujú za uplinky, takže sa
nikdy nevypnú ani nepresunú. Adresa správy suseda (LLDP) sa uchováva pre krok „pridať ho“.

### Kabeláž medzi vašimi zariadeniami (4.2, mapa od 4.3)

*Sieť* → *Mapa* kreslí vaše switche, firewally, routery a prístupové body s káblami medzi nimi, stranu
internetu navrch (brána, potom to, čo je za ňou). Tu skontrolujete kabeláž: DENIS najprv ukáže svoj najlepší odhad, vy
ho raz pri nastavení opravíte a potom sa už len zobrazuje. Každý kábel hovorí, ako o ňom DENIS vie, slovami aj vzorom čiary (nikdy
len farbou):

* **potvrdený** (plná): zariadenie ho ohlasuje samo, cez LLDP alebo CDP, na porte s jedným susedom, a DENIS vie
  povedať, o ktoré zariadenie ide: podľa adresy jeho chassis, ktorú DENIS pre to zariadenie pozná, alebo, pri switchi, ktorý DENIS číta,
  preto, že ten switch ohlasuje tento naspäť. Od 4.6.2 je sused spárovaný len podľa mena alebo adresy správy,
  ktorú posiela, **najlepší odhad** (stredný: jeden rámec môže niesť ľubovoľné meno či adresu), port neoznačuje ako
  linku medzi switchmi a nebráni tabuľkám preposielania zariadenie umiestniť. Mená a adresy sa
  párujú len na vlastnej lokalite ohlasujúceho switcha, meno zdieľané dvoma switchmi jednej lokality nepatrí ani jednému a každá
  lokalita má na zobrazení vrstvy 3 vlastné sieťové krabičky (dve pobočky, ktoré obe používajú 192.168.1.0/24, sú dve siete).
* **najlepší odhad** (čiarkovaná, s tým, ako isto: vysoko, stredne, nízko): z tabuliek preposielania. Port, ktorý nesie len
  vlastné adresy jedného zariadenia, je káblom toho zariadenia (vysoko). O switchi, ktorý DENIS číta a ktorého vlastná adresa je naučená na zdieľanom porte, sa predpokladá, že je za ním
  (stredne); iné zariadenie videné len tam sa odhaduje za tým switchom, port neznámy (nízko). Switch, ktorý nedáva vlastnú tabuľku
  preposielania (D-Link DGS-1100), sa umiestňuje z pohľadu ostatných switchov. Dvaja a viacerí susedia ohlasujúci sa na jednom porte sú
  prenášaní zariadením medzi nimi, takže sa o nich netvrdí, že sú tam zapojení káblom.
* **nastavený ručne** (bodkovaná): kábel, ktorý nakreslil administrátor, alebo port označený ako vedúci k nespravovanému zariadeniu. Značka
  platí, aj keď port píše inak než switch (`Gi1/0/5` pre `GigabitEthernet1/0/5`): to, čo sa na porte naučí,
  sa kreslí za krabičkou značky (od 4.6.2; predtým sa to z mapy stratilo).

Firewall, ktorý DENIS číta aj ako switch, alebo ktorého rozhrania sú v registri jedno zariadenie, je jedna krabička. Kde si DENIS nie je istý, povie
to pod **Kde si DENIS nie je istý** a ponúkne voľby (*Áno, je to správne*, *Vybrať kábel sám…*, *Switch alebo
prístupový bod, ktorý DENIS nečíta*, *Zdieľaný stolový switch alebo hub*); odhad nikdy nepredkladá ako fakt.

**Oprava kábla** (administrátori): na mape stlačte **Pridať kábel…** (alebo ťahajte z bodky pod krabičkou), kliknite na prvé zariadenie, kliknite
na druhé; dialóg uprostred mapy, *Ktoré porty sú prepojené?*, si vypýta dva porty (zo zoznamu switcha) a
poznámku a vy stlačíte *Potvrdiť kábel* (Esc alebo *Zrušiť* kábel znova odstráni). Krok 5 nastavenia, *Káble, ktorými si DENIS nie je istý*, vás pošle na mapu
a späť. Ručne nakreslený kábel vždy vyhráva nad každým odhadom medzi tým istým zariadením alebo na tom istom porte, uloží sa pre každého
administrátora, prežije reštart, zapíše sa do auditného záznamu so starou a novou hodnotou a vracia sa späť cez **Odstrániť kábel**
na paneli kábla. Keď zariadenie samo oznamuje
niečo iné, použije sa kábel, ktorý ste nakreslili, a mapa ukáže konflikt. Port switcha s ručne nakresleným káblom sa nikdy nepovažuje za
obyčajný prístupový port pre akcie s portmi (viac upozornení, nikdy menej). Od 4.5 si kábel pamätá aj ifIndex portu: keď sa
port neskôr premenuje (prečíslovanie člena stacku), ani port, ktorý je teraz na tom indexe, nie je prístupový port.

Od 4.5 je každá zmena káblov, značiek portov (nespravovaný, zrkadlový), potvrdených brán, jadrového switcha a
vrstiev jeden krok čítaj-zmeň-zapíš: dvaja administrátori meniaci rôzne položky si obaja ponechajú zmenu a uložený
zoznam, ktorý sa nedá prečítať, zmenu odmietne (500), namiesto aby všetko prepísal prázdnym zoznamom.

Nastavenie (Sieť → Nastavenie siete, krok 5, *Káble, ktorými si DENIS nie je istý*) z nich kladie otázky a vypisuje *Siete a firewally* (ktorý firewall smeruje ktorú
sieť a či DENIS tiež vidí, že je bránou tejto siete). API je `GET /api/topology/relations`, `POST /api/topology/links`
a `DELETE /api/topology/links/{id}` (pozri referenciu API).

### Ručné umiestnenie portu (experimentálne)

Niektoré switche nevedia povedať, ktorá MAC adresa je na ktorom porte. **D-Link DGS-1100-08V2** (firmvér 1.00.015) je jeden taký: cez SNMP sprístupňuje len skupinu system a `ifTable`/`ifXTable`. Neodpovedá na BRIDGE-MIB, Q-BRIDGE-MIB (žiadna tabuľka preposielania, žiadne objekty VLAN) ani LLDP, hoci zápis `ifAdminStatus` funguje. Je to obmedzenie modelu, nie DENIS. DENIS potom na ňom odmieta každú akciu s portom („bez tabuľky preposielania“), čo je správne a predtým to nechávalo administrátora bez možností.

Administrátor môže namiesto toho povedať „toto zariadenie je na porte N“:

* **Kde.** V paneli zariadenia, v *Miesto a reakcia*, **Umiestniť ručne…** (switch, port zo zoznamu obyčajných prístupových portov s linkou, zobrazených s rolou, a poznámka). Panel potom ukazuje **umiestnené ručne** s tým, kto to urobil a kedy to skončí, a **Zmeniť**, **Potvrdiť znova** a **Zmazať**. *Sieť → Sieťové prvky* ukazuje **Umiestnené ručne…** (v ponuke **⋯** riadka a v jeho podrobnostiach) pri switchi bez tabuľky preposielania, so zoznamom jeho umiestnení (potvrdiť znova, zmazať). API je `GET/PUT /api/switches/{id}/manual-ports` a `DELETE …/{entry}`; nastavenie vyžaduje administrátora, ktorý smie konať, a každá zmena sa audituje (`nac.manual_port.set`, `nac.manual_port.clear`).
* **Len kde DENIS nemá lepšie slovo.** Umiestnenie je odmietnuté, keď switch hlási tabuľku preposielania (nikdy sa neprepíše; ak sa neskôr objaví, umiestnenie sa ignoruje), keď sa switch nedávno nečítal, keď port nie je obyčajný prístupový port s linkou a ničím, čo by sa ohlasovalo (nie uplink, trunk, agregácia liniek, port pre správu ani port so susedom LLDP či CDP), keď je zariadením samotný DENIS, brána, DNS či adresárový server (podľa typu, ktorý ste mu dali) alebo Nezasahovať, alebo keď switch, ktorý vie viac, hovorí, že zariadenie je inde. Pri dvoch zariadeniach na jednom porte musí administrátor povedať, že zdieľanie je zamýšľané.
* **Čo dovoľuje.** Len **vypnutie** portu. Presun VLAN je pri takom porte odmietnutý (potrebuje to, čo o VLAN portu hovorí switch). V pláne sa odmietnutie „bez tabuľky preposielania“ zmení na **jedno upozornenie, ktoré treba zaškrtnúť** („{who} placed a device on this port by hand on {date}. DENIS cannot verify what is on this port.“), napísaný názov portu zostáva a umiestnené zariadenie sa počíta v „čo to odreže“, takže sám DENIS, brána a zariadenia Nezasahovať sú odmietnuté ako pri každom porte.
* **Ako dlho platí.** 30 dní (koniec sa ukazuje; jedným kliknutím sa potvrdí znova) a nie po zmene linky portu: DENIS číta `ifLastChange` a odmietne umiestnenie urobené pred poslednou zmenou linky, alebo keď ho switch neuvádza. Odmietne sa, keď port nemá linku a keď je sám DENIS za switchom (iný switch učí DENIS na porte, ktorý vedie k nemu), pretože potom by ktorýkoľvek port mohol byť cestou k DENIS. Je **experimentálne**: ako každá nová akcia potrebuje druhý laboratórny prepínač a ako vždy núdzový vypínač, hodinový limit a heslo.
* **Tesne pred zápisom.** Switch sa prečíta znova; linka, susedia, vek a zmena linky sa posúdia znova a `ifAdminStatus` sa prečíta a prečíta späť ako pri každej akcii s portom. Nie je s čím porovnať tabuľku preposielania, preto obvyklé porovnanie „za portom sú stále tie isté zariadenia“ nahrádzajú tieto kontroly.

Čo DENIS tu nemôže vedieť: že zariadenie je naozaj na tom porte. Upozornenie to hovorí a auditný riadok tiež. „Jediná známa cesta k DENIS“ sa posudzuje len podľa toho, čo hlásia iné switche.

## Sledovanie portov a VLAN a čo si DENIS všíma

DENIS drží ohraničenú históriu toho, kde bola ktorá MAC videná (po switchi, porte a VLAN), a záznam zmien a zmene verí
len vtedy, keď sa **dve po sebe idúce čítania zhodnú**, takže jedno nestabilné čítanie nikdy nič nevyvolá. Port alebo VLAN možno
**sledovať** (*Sledovať* na karte portu v *Sieť* → *Sieťové prvky*; len administrátori, najviac 64 z každého, porty podľa ifIndex, takže sa ponúka
len pri switchoch, ktoré odpovedali mapou portov mosta). Čítajú to štyri detekčné pravidlá, pozri
[Detekčné pravidlá](detection-rules.md): `port_move`, `new_on_port` (len sledované porty a VLAN), `vlan_change` a
`fingerprint_changed` (ktoré switch vôbec nepotrebuje). Zmeny konfigurácie na úrovni portu (PVID, administratívny stav zmenený
niekým iným, prichádzajúci a odchádzajúci susedia) sa zaznamenávajú a ukazujú v zásuvke, ale neupozorňujú.
Históriu možno prechádzať: `GET /api/topology/changes` a `GET /api/assets/{id}/locations` ([API](api.md)).

## Zdravie portov: prevádzka, chyby a reštarty (experimentálne, 4.6.0)

So zapnutým zdravím portov na switchi DENIS číta aj to, ako je každý port vyťažený, či počíta chyby a či sa switch
reštartoval; na port drží krátku históriu a povie vám, keď vypadne linka, ktorú ste vybrali, alebo keď sa switch
už nedá prečítať. Je **experimentálne**: bolo testované len proti náhradnému switchu, zatiaľ nie proti
skutočnému (pozri [Čo je overené a čo nie](#čo-je-overené-a-čo-nie)). V tejto verzii to znamená:

* **Vypnuté pre switch, ktorý tam bol pred aktualizáciou**, kým ho administrátor nezapne. Jeho riadok v *Sieť* →
  *Sieťové prvky* hovorí „Vypnuté. DENIS číta porty tohto prepínača, ale nie ich vyťaženie.“ s **Zapnúť**. Karta nad
  tabuľkou (*Prevádzka a chyby*, len administrátori celej inštalácie) ponúka **Zapnúť pre všetky**, **Vybrať…**
  a **Nechať vypnuté** pre každý switch, o ktorom ešte nikto nerozhodol, a [sprievodca nastavením](quickstart.md#2a-sprievodca-nastavením-váš-prvý-pohľad-na-sieť)
  ukazuje krok *Zapnúť počítadlá prevádzky a chýb*, kým nejaký je. *Nechať vypnuté* je tiež rozhodnutie: tieto
  switche kartu opustia a každý sa dá neskôr zapnúť vo svojom riadku.
* **Zapnuté pre switch pridaný neskôr**: zaškrtnutie *Čítať počítadlá prevádzky a chýb (len na čítanie)* je vo formulári pridania
  už nastavené. Odškrtnite ho, aby počítadlá tohto switcha zostali vypnuté.
* **Iba na čítanie.** DENIS posiela len požiadavky na čítanie (`GET`, `GETNEXT`, `GETBULK`) s komunitou na čítanie alebo používateľom na čítanie;
  na switch sa pre to nič nezapisuje a prístupové údaje na zápis sa nikdy nepoužijú.
* **Asi o 30 požiadaviek na čítanie viac na čítanie** (najlepší odhad: závisí od počtu portov a od toho, koľko riadkov
  switch dá do jednej odpovede), len na adresu správy switcha, vnútri obyčajného čítania a s vlastným časovým
  limitom 5 sekúnd.
* **Číta tento server DENIS**, zo správcovskej siete, nikdy agent vzdialenej lokality. Switch na vzdialenej
  lokalite sa prečíta, len ak má tento server trasu alebo VPN k jeho adrese správy (a firewall medzi nimi prepúšťa UDP
  port 161 z tohto servera). Konzola to hovorí ako „Read from this DENIS server“ pri každom switchi a, pri switchi
  viazanom na vzdialenú lokalitu, „Tento server potrebuje trasu alebo VPN k správcovskej adrese prepínača.“
* **Predvolene história 8 dní** vzoriek (1 až 30) a od 4.6.0 hodinové údaje až na rok, pozri
  [História a jej veľkosť](#história-a-jej-veľkosť).
* **Prahy sú v tejto verzii pevné** a nie sú nastaveniami: chyby v 3 z posledných 4 dobrých čítaní, využitie na
  alebo nad 90 % rýchlosti linky v 3 zo 4 (značka skončí, keď sú všetky 4 pod 80 %), sledovaná linka dole pri 2 čítaniach
  za sebou, switch, ktorý sa nedá prečítať po 3 naplánovaných zlyhaných čítaniach za sebou; pozri tiež riadky o procesore, pamäti, PoE
  a zmenách linky nižšie.

### Čo sa číta

Štandardný IF-MIB cez SNMP v2c a v3 (RFC 2863) s dobou behu switcha (RFC 3418 a RFC 2790, kde ju switch
má). Identifikátory sú tie z textov MIB (zdokumentované); ktoré z nich daný model naozaj ponúka, sa nevie,
kým sa neprečíta skutočný switch.

| Objekt | Na čo |
|---|---|
| `ifHCInOctets`, `ifHCOutOctets` (64 bitov) | bajty dnu a von z každého portu: prevádzka. Použijú sa vždy, keď ich switch má |
| `ifInOctets`, `ifOutOctets` (32 bitov) | to isté, len keď switch vôbec nedáva 64-bitové počítadlo |
| `ifInErrors`, `ifOutErrors`, `ifInDiscards`, `ifOutDiscards` | chyby a zahodenia dnu a von |
| `ifCounterDiscontinuityTime` | vlastná značka switcha, že počítadlá portu sa začali odznova |
| `sysUpTime`, `hrSystemUptime` | čas čítania na hodinách switcha a či sa switch reštartoval |

Od 4.6.0 čítanie žiada aj údaje o procesore, pamäti a napájaní cez Ethernet switcha a dôkazy o zmenách linky
každého portu ([Údaje zariadenia](#údaje-zariadenia-procesor-pamäť-doba-behu-460), [Napájanie cez
Ethernet](#napájanie-cez-ethernet-460), [Linka, ktorá sa stále mení](#linka-ktorá-sa-stále-mení-460)); a pri switchi Cisco
so zapnutým sledovaním tri časové pečiatky konfigurácie ([Zmeny konfigurácie](config-changes.md)).

Samotný zoznam portov (meno, popis, linka, zapnutý či vypnutý, typ, rýchlosť) je ten, ktorý berie už každé čítanie
([Čo DENIS číta](#čo-denis-číta)); nič sa nečíta dvakrát. Počítadlá sa čítajú len vtedy, keď je posledné meranie portu
staré asi 4 minúty (pozri *Jedna cesta pre každé čítanie*), takže **Načítať teraz** tesne po naplánovanom čítaní neodošle žiadnu požiadavku na počítadlá.

**32-bitové počítadlá.** 32-bitové bajtové počítadlo sa po 4 GiB začína znova od nuly a DENIS nevidí, ako často sa
to medzi dvoma čítaniami stalo. Takému počítadlu verí len vtedy, keď je čas medzi dvoma čítaniami pod polovicou
toho, čo port potrebuje pri plnej rýchlosti na dopočítanie po vrchol. Pri predvolenom intervale 5 minút to platí len pre
port 10 Mbit/s; rýchlejší port s 32-bitovými počítadlami hlási iba „Tento prepínač to neponúka“ (vypočítané z pravidla v
kóde, zdokumentované). Väčšina spravovateľných switchov má 64-bitové počítadlá (najlepší odhad).

### Čo port ukazuje

Otvorený riadok switcha vypisuje jeho rozhrania v štyroch skupinách: **Porty** (fyzické), **Agregácie liniek**,
**Rozhrania VLAN** a **Iné rozhrania** (most, tunel, loopback a každý typ, ktorý DENIS nepozná). Porty a agregácie
liniek si držia históriu; VLAN a ostatné rozhrania ukazujú len aktuálne čítanie. Port bez popisu na
switchi ukazuje len meno (bez prázdnych zátvoriek). *Zobraziť ako tabuľku* dáva to isté ako tabuľku s triediteľnými stĺpcami.

**Rýchlosť linky a nameraná prevádzka sú dve rôzne veci** a konzola ich nikdy nedá do jedného stĺpca bez
popisu: **rýchlosť linky** je, koľko port unesie (2,5 Gbit/s sa číta „2.5 Gbit/s“; „neznáma“, keď ju switch
nehovorí alebo dá len 32-bitové maximum, čo podľa RFC 2863 znamená „rýchlejšie než toto“); **prevádzka dnu** a **prevádzka von**
sú priemer nameraný medzi dvoma čítaniami a **využitie** je vyššie z oboch ako podiel rýchlosti linky (nevie sa,
keď sa nevie rýchlosť). Chyby a zahodenia sú počty medzi dvoma čítaniami.

Kliknutím na port sa otvorí jeho karta: aktuálne hodnoty (pod „Teraz“ alebo „Posledné známe hodnoty (nie aktuálne)“), grafy
**Posledných 24 hodín** a **Posledných 7 dní**, zmeny, ktoré DENIS na porte videl (linka hore a dole, zapnutý a vypnutý, rýchlosť),
zapojené zariadenia (tiché zariadenie, ktoré si mapa na tomto porte len pamätá, je uvedené zvlášť pod **Naposledy videné tu**:
switch ho teraz neuvádza a ovládanie vypnutia portu nad ním koná na tom, čo je zapojené teraz) a **Upozorniť ma, keď sa táto linka
preruší**.

### Keď hodnota nie je známa

DENIS nikdy neukáže nulu, ktorú nenameral. Čítanie každého portu je v jednom z týchto stavov, slovami, nikdy len
farbou (v zátvorkách `state` z API):

| Konzola hovorí | Znamená |
|---|---|
| číslo (`current`) | posledné dve čítania dali dobré meranie |
| Meria sa: treba dve čítania (`measuring`) | prvé čítanie po zapnutí, po prerušení alebo nového portu: rýchlosť potrebuje dve |
| Neznáme: switch sa reštartoval alebo jeho počítadlá začali odznova (`unknown`, `reset`) | doba behu sa vrátila dozadu alebo sa posunula vlastná značka diskontinuity portu; ďalšie čítanie je znova dobré. Počet chýb alebo zahodení, ktorý reštartové čítanie nemalo, sa počíta z nasledujúcich dvoch čítaní, ktoré ho obe majú |
| Neznáme: zoznam portov switcha sa zmenil (`unknown`, `renumbered`) | switch dal toto číslo portu inému portu (iné meno alebo typ) |
| Neznáme: čítanie nebolo vierohodné (`unknown`, `implausible`) | viac prevádzky, než port unesie, dvoje hodiny nesúhlasia, alebo neuplynul čas: DENIS to neukáže |
| Neznáme: od predchádzajúceho čítania uplynulo priveľa času (`unknown`, `gap`) | medzi dvoma čítaniami viac ako tri intervaly (aspoň hodina), takže priemer by skryl priveľa |
| Prečítané čiastočne (`partial`) | switch odpovedal len na časť bajtových počítadiel |
| Tento switch to neponúka (`unsupported`) | žiadne bajtové počítadlá, alebo len 32-bitové, ktoré sú pre tento port primalé |
| Preskočené (`skipped`) | DENIS počítadlá z tohto čítania vynechal (trvali dlhšie ako 5 sekúnd), alebo čítanie nebolo dovolené |
| Posledné známe *čas* (`stale`) | žiadne novšie meranie viac ako dva odstupy vzoriek a minútu (odstup vzorky je interval, alebo interval plus 4 minúty, keď je interval kratší ako 4 minúty: počítadlá sa merajú najviac každé 4 minúty); zobrazené číslo je staré a tak označené. Port bez linky, ktorého počítadlá sa nepohli, sa počíta ako meraný pri každom čítaní. Meranie datované viac ako dva intervaly (aspoň 10 minút) pred hodinami servera je tiež zastarané (pozri *Keď sa hodiny servera posunú dozadu*) |
| Z tohto servera sa nedalo prečítať (`failed`) | posledný pokus o prečítanie switcha zlyhal; posledné známe čísla sa ukazujú zvlášť, so svojím časom |
| Počítadlá sú pre tento switch vypnuté (`off`) | zdravie portov je pre tento switch vypnuté |

Zlyhané čítanie hovorí „DENIS could not read switch … from this server“. Nikdy nehovorí, že switch alebo zariadenia
za ním sú dole: tento server nedostal odpoveď a to je všetko, čo vie.

**Medzery v grafe.** Úsek grafu bez dobrého merania je nakreslený šrafovane ako medzera, nikdy ako nula, a zoznam
*Medzery v tomto grafe* pod grafom (a bublina) uvádza dôvod slovami (switch sa reštartoval alebo jeho
počítadlá začali odznova, zoznam portov sa zmenil, nevierohodné, priveľa času od predchádzajúceho čítania, prečítané čiastočne, preskočené,
neponúka sa, meria sa) a čas posledného platného merania pred ním. Port bez linky je nameraná
nula, nie medzera („Bez linky“). Úsek dlhší ako tri kroky grafu, v ktorom sa switch vôbec nečítal, je
„Výpadok sledovania: prepínač sa z tohto servera nečítal“. 24-hodinový graf má kroky po 5 minútach, 7-dňový graf
po 35 minútach.

### Sledovanie linky

Na karte portu administrátor celej inštalácie zaškrtne **Upozorniť ma, keď sa táto linka preruší** (najviac 64 liniek
na switch; fyzické porty a agregácie liniek, vrátane uplinkov). DENIS potom povie, že linka je dole, pri dvoch
čítaniach za sebou, a znova, že je hore, pri dvoch čítaniach za sebou („Obnovené po …“). Port, ktorý niekto vypol,
nie je porucha: otvorené oznámenie preň sa stiahne bez „obnovené“. Sledovanie sa drží čísla a mena portu:
keď switch dá portu iné číslo (po reštarte alebo výmene modulu) a práve jeden port má
staré meno, sledovanie sa presunie tam; keď ho nemá žiadny alebo ich má viac, linka sa neposudzuje, kým ju znova nezaškrtnete. Kým
sa switch nedá prečítať, jeho sledované linky sú „neznáme“, nie dole. Porty a VLAN sledované na *presuny* (vyššie)
sú samostatný zoznam.

### Udalosti a čím nie sú

Zvončekom a vašimi kanálmi idú tri udalosti, rovnako ako pri rozhraní zachytávania, ktoré vypadne: **sledovaná
linka je dole**, **switch sa reštartoval** (raz za reštart, len keď sa doba behu vrátila dozadu a dôkazy sú silné, pozri
nižšie) a **switch sa nedá prečítať z tohto servera** (po troch naplánovaných zlyhaných čítaniach za sebou; zavrie sa
prvým dobrým čítaním). Dve značky, **chyby** a **silne vyťažený**, sa ukazujú v Sieťových prvkoch a na Prehľade a idú len do
zvončeka, pre editorov a administrátorov. Čísla a celá tabuľka sú v [Podmienkach zdravia
portov](#podmienky-zdravia-portov-460).

Sú to **oznámenia**, kategória *Infraštruktúra*: nikdy upozornenie, nikdy incident, nikdy začiatok detekčného pravidla,
reakcie pravidla, návrhu blokovania alebo návrhu Autopilota a nikdy dôvod niečo na switchi zmeniť. Kto
ktoré oznámenie vidí a čo ide do kanálov (minimum každého kanála, režim údržby, vyriešenie v PagerDuty), je v
[ako sa switch číta a čo sa oznamuje](#zdravie-portov-ako-sa-switch-číta-a-čo-sa-oznamuje-460).

### Na Prehľade a na stránke Stav

Zoznam **Vyžaduje pozornosť** na Prehľade ukazuje, čo potrebuje človeka: otvorené bezpečnostné incidenty, sledovanú linku, ktorá je
dole, switch alebo lokalitu, ktoré sa nedajú prečítať, rozhranie zachytávania, ktoré je dole, neúplné správy lokality
a značky portov. Položky sú v skupinách, vždy v tomto poradí: bezpečnostné incidenty, poruchy, monitorovanie, medzery v údajoch
a poznámky (neúplné správy lokality sú medzera v údajoch, switch, ktorý tento server nevie prečítať, je monitorovanie). Na
skupinu sa ukazujú najviac tri riadky a celkovo sedem; **Zobraziť všetko** pod skupinou otvorí jej zvyšok. Každý riadok hovorí
závažnosť, čo sa stalo, jeho stav, odkedy a **Otvoriť**; kliknutím na riadok sa ukážu podrobnosti: kde, odkedy,
ako to DENIS vie („Čítané cez SNMP z tohto servera DENIS“, posledný pokus a posledné platné čítanie) a ďalší
krok. Switch, ktorý tento server nevie prečítať, je **Loss of monitoring**: stav samotného switcha sa nevie a podmienky portov toho
switcha sa zbalia do tohto jedného riadka. Prázdny zoznam hovorí, čo sa sleduje a čo nie (prečítané switche, koľko
s počítadlami, sledované linky, hlásiace lokality), nie „všetko v poriadku“. Každý vidí len lokality, ktoré smie čítať. Odpoveď
za tým je [`GET /api/attention`](api.md#vyžaduje-pozornosť).

Otvorený bezpečnostný incident je vždy prvý, nech má akúkoľvek prioritu, a vnútri každej skupiny sa položky radia podľa závažnosti:
záplava prevádzkových položiek (päťdesiat liniek dole, šesťdesiat kontrol, ktoré zlyhávajú) nikdy incident zo zoznamu nevytlačí. Prečo: incident
je človek alebo program konajúci vo vašej sieti a prevádzkové položky okolo neho sú často jeho
dôsledkom alebo šumom; incident označený „na kontrolu“ je stále taký, na ktorý sa musí pozrieť človek. Podmienky switcha,
ktorý je pozastavený alebo má vypnuté zdravie portov, sa nevypisujú: taký switch je „Nemonitorovaný“. Keď sa zoznam kontrol služieb
nedá prečítať, hovorí to jeden riadok, namiesto toho, aby neukázal žiadnu kontrolu.

Stránka **Stav** má tabuľku **Čítania prepínačov**: pre každý switch posledné čítanie, posledné dobré, ako meškajú
čítania, zlyhania za sebou, čo sa stalo s počítadlami a posledných 24 hodín v číslach, s upozorneniami, keď sa switch nedá
prečítať, keď čítania meškajú, keď sa počítadlá preskakujú alebo neponúkajú a keď politika čítanie nedovolí
([Prevádzka](operations.md#varovania-stavu-ktoré-ukazujú-na-údaje-ktoré-nevidíte)).

### Údaje zariadenia: procesor, pamäť, doba behu (4.6.0)

So zapnutým zdravím portov čítanie žiada aj vlastné údaje switcha (len na čítanie, v tom istom čítaní, vo vlastnej fáze
s limitom 3 sekundy, ktorý je vnútri času, ktorý počítadlá už mali, jedno opakovanie na požiadavku a najviac 256 riadkov
z ktorejkoľvek tabuľky). Ktoré z nich daný switch ponúka, je **najlepší odhad**: identifikátory sú tie z textov MIB
(zdokumentované) a nič nebolo prečítané zo skutočného switcha.

| Údaj | Pýta sa v tomto poradí | Objekt |
|---|---|---|
| Zaťaženie procesora | len od switcha, ktorý DENIS rozpozná ako Cisco: `cpmCPUTotal5minRev` (CISCO-PROCESS-MIB, `1.3.6.1.4.1.9.9.109.1.1.1.1.8`); potom `hrProcessorLoad` (HOST-RESOURCES-MIB, priemer cez procesory); potom `100 - ssCpuIdle` (UCD-SNMP-MIB) | percentá |
| Využitie pamäte | len od switcha Cisco: pool 1, „Procesor“, z CISCO-MEMORY-POOL-MIB (`ciscoMemoryPoolUsed` a `Free`; na IOS XE môže opisovať len pool jedného procesu, najlepší odhad); potom riadky `hrStorageRam` z `hrStorageTable`; potom `memTotalReal` a `memAvailReal` (UCD-SNMP-MIB). Switch, na ktorom beží Linux s net-snmp, počíta vyrovnávacie pamäte a cache ako použité; DENIS ich odčíta tam, kde ich switch uvádza (`Memory buffers`, `Cached memory`, `memBuffer`, `memCached`; od 4.10.1, najlepší odhad) | percentá z celku |
| Doba behu | `sysUpTime` a `hrSystemUptime`, ktoré už bralo každé čítanie | od 4.6.0 zobrazovaná ako údaj |

Konzola ukazuje údaj so zdrojom, ktorý odpovedal (`GET /api/switches/{id}/device-health` ho uvádza pod
`sources`). Údaj, ktorý switch neponúka, je „Tento prepínač to neponúka“ a nič sa neposudzuje. Údaj, ktorý
sa tentoraz nepodarilo prečítať (vypršal čas, switch zmĺkol), je „neznámy“: otvorená značka zosivie a zhasnutá
zostane zhasnutá. Ani jedno sa nikdy neukáže ako 0 % a ani jedno nehovorí, že switch je dole. Od 4.11.0 je „neznáma“ aj tabuľka
procesorov dlhšia než 256 riadkov, ktoré DENIS číta: údaj za časť procesorov by nebol údajom switcha.

**Čítanie tabuľky zvyšuje zaťaženie procesora switcha** (Cisco to dokumentuje pre veľké tabuľky SNMP; pre ostatné
značky najlepší odhad), takže údaj odobratý počas čítania zahŕňa aj vlastné čítanie DENIS. Preto sa uprednostňuje 5-minútový údaj a
preto je `cpu_high` **značka** (len zvonček, nikdy správa do kanála): procesor na alebo nad 90 % v 3 z posledných 4
čítaní, ktoré ho poznali, končí, keď sú všetky 4 pod 80 %. `mem_high` je rovnaký s 90 % a 85 %. Prahy sú
v 4.6.0 pevné.

### Napájanie cez Ethernet (4.6.0)

Ak switch ponúka POWER-ETHERNET-MIB (RFC 3621, zdokumentované; ktoré modely ho implementujú, je najlepší odhad), čítanie žiada
aj výkon, stav, spotrebu a prah využitia každej skupiny PoE a, len keď nejaká skupina je, stav detekcie a triedu
každého portu PoE.

* **Stav a trieda, nie watty.** Štandardný MIB nemá údaj o výkone jedného portu, preto DENIS ukazuje stav portu PoE
  (vypnutý, hľadá, dodáva napájanie, porucha, test, iná porucha) a triedu a povie to (zdokumentované).
* **`poe_fault`** (značka, len zvonček): port hlási poruchu, kým je jeho napájanie zapnuté, pri 2 čítaniach za sebou.
  **`poe_budget`** (značka, len zvonček): napájací zdroj hlási poruchu, alebo je využitie jednej skupiny PoE (často
  jeden člen stohu) na alebo nad vlastným prahom tej skupiny (90 % jej výkonu, keď žiadny nedáva) v 3 z posledných 4
  čítaní. Zobrazené watty sú súčtom skupín; značka sa posudzuje po skupinách, takže plného člena neskryjú ostatné. Po
  jednej sa posudzujú aj skupiny, ktoré výkon zdieľajú (najlepší odhad).
* **Ktorý port to je?** RFC 3621 nehovorí, ako port PoE (skupina a číslo) súvisí s rozhraním. DENIS ho priradí len
  vtedy, keď práve jeden názov fyzického rozhrania končí na `/<port>` v rámci daného modulu (z viacerých ten, ktorý
  patrí vstavaným portom, `1/0/5`, a nie `1/1/5`), alebo keď má switch jednu skupinu a toľko portov PoE ako fyzických
  portov; inak sa port PoE uvedie pod vlastným číslom a nepriradí sa. Každá odpoveď hovorí, ako bol priradený (`name`
  alebo `position`), a je to **najlepší odhad** (overené len proti náhrade).
* Switch bez PoE odpovedá „neponúka sa“, nie chybou. `GET /api/switches/{id}/poe` odpovedá `200` s
  `"offered": false`.

### Linka, ktorá sa stále mení (4.6.0)

Čítanie zaznamená **zmenu linky** portu, keď sa jeho stav linky líši od predchádzajúceho čítania, alebo keď sa vlastný
čas „poslednej zmeny“ posunul a switch sa pritom nereštartoval (oba stĺpce sú IF-MIB, RFC 2863, zdokumentované). Porovnávajú sa surové čísla
hodín switcha, takže reštart alebo pretečené počítadlo doby behu je „žiadny dôkaz“, nikdy zmena (overené).
Linka, ktorá medzi dvoma čítaniami trikrát odskočila, je **jedna** zaznamenaná zmena, viac čítanie nevidí.

* Karta portu ukazuje **počet zmien linky za posledných 24 hodín**.
* Pre linku, ktorú sledujete, sa podmienka **`flapping`** otvorí pri 3 zaznamenaných zmenách za 60 minút a zavrie, keď
  60 minút prejde bez jedinej (zvonček a kanály). Switch, ktorý sa číta zriedkavejšie než každých 10 minút, sa
  namiesto toho posudzuje podľa posledných 6 čítaní, lebo jedno čítanie zaznamená jednu zmenu. Pred 4.6.0 linka, ktorá
  medzi čítaniami odskakovala, neotvorila nič; či počet zodpovedá tomu, čo by človek na skutočnom switchi nazval
  flapovaním, je najlepší odhad.

### História a jej veľkosť

Drží sa dvojaká história.

* **Vzorky**, čísla prevádzky a chýb z každého čítania a záznam každého čítania: predvolene **8 dní**, 1 až
  30, každú hodinu premazávané vlastnou dobou (nezávislou od doby pre udalosti a upozornenia). Doba je
  `port_history_days`, nastavuje sa pod *Retencia dát* v konzole alebo cez `PUT /api/retention`.
* **Hodinové údaje** (4.6.0), pre dlhú históriu, ktorá nestojí riadok na port a čítanie: `port_hourly` a
  `switch_hourly` držia jeden riadok na port a hodinu (prevádzka, chyby, koľko sekúnd bolo dobrých alebo neznámych, zmeny linky
  a najvyššie využitie) a jeden na switch a hodinu (procesor, pamäť, PoE). Uchovávajú sa `port_rollup_days` (30 až 400,
  predvolene 90; nastavuje sa rovnako, pozri [Prevádzka](operations.md#retencia)) a najviac 5 000 000
  riadkov, najstaršia hodina prvá.

Hodina sa zosumarizuje, keď je stará aspoň dve hodiny (viac pri dlhom intervale čítania), najviac 48 hodín na switch
a prechod, takže dlhé zastavenie sa dobehne za niekoľko prechodov. Hodina, v ktorej port nemá čítanie, pre ten
port nezapíše žiadny riadok: graf tam ukazuje dieru, nikdy uhádnuté „dole“. **Surové vzorky sa odstraňujú len pre hodiny, ktoré už sú zosumarizované**, takže
zosumarizovanie, ktoré zlyhá alebo zaostane, nestratí nič z toho, čo nastavenia uchovávajú (overené). Zosumarizovanie rozloží čítanie, ktoré
presahuje hodinu, presne tak ako graf, takže graf z hodín sa rovná grafu zo vzoriek za ten istý rozsah až na
zaokrúhlenie (overené).

Graf portu a graf údajov switcha ponúkajú **24 hodín, 7 dní, 30 dní, 90 dní a rok**
(`?range=24h|7d|30d|90d|1y`), najviac 300 košov. Odpoveď hovorí, odkiaľ údaje sú (`source`: `samples`,
`hourly` alebo `mixed`) a odkedy údaje existujú (`kept_from`); rozsah dlhší, než sa uchováva, sa kreslí od `kept_from`,
nedopĺňa sa.

**Veľkosť** (najlepší odhad, nemerané): pri 50 switchoch so 48 portami čítaných každých 5 minút je 8 dní vzoriek asi o 200 až
400 MB viac v databáze. Hodinové údaje jedného 48-portového switcha so všetkými portmi aktívnymi sú 48 x 24 = 1 152 riadkov za
deň, asi 104 000 za 90 dní (aritmetika). Switch odstránený zo zoznamu si berie svoje riadky so sebou; riadky portu, ktorý
switch už neuvádza, zmiznú, keď jeho história vyprší. *Vymazať všetky údaje* ich zmaže tiež.

### Podmienky zdravia portov (4.6.0)

So zapnutým zdravím na switchi si DENIS preň drží tieto druhy podmienok. Každé čítanie switcha sa posúdi ako zlé,
dobré, ani jedno, neznáme alebo nie je čo posúdiť, a podmienka sa pohne podľa tabuľky nižšie (je generovaná z
kódu). Zlyhané čítanie je pre každý port „neznáme“: otvorená porucha zostane a zosivie, čistý port nič neotvorí
a samotný switch „sa nedá prečítať z tohto servera“ až po troch naplánovaných zlyhaniach za sebou. DENIS nikdy
nehovorí, že switch alebo zariadenie za ním je dole, preto, že zlyhalo čítanie. Port, ktorý niekto vypol, je
„nie je čo posúdiť“: otvorená porucha na ňom sa stiahne bez správy „obnovené“. Rovnako značka `errors` alebo `busy` na
porte, ktorého linka už nie je hore (odpojený kábel): port bez linky nemá prevádzku na posúdenie a ponechanie
značky ako „neznámej“ by ho, aj celý switch, nechalo sivé, kým port zostáva odpojený. Testované len proti náhradnému switchu.

<!-- port-conditions:begin -->

| Podmienka | O čom | Zlé, keď | Dobré, keď | Zlé čítania za sebou na otvorenie (B) | Dobré čítania za sebou na zavretie (G) | Kanály |
|---|---|---|---|---|---|---|
| `unreadable` | switch | naplánované čítanie zlyhalo | čítanie uspelo | 3 | 1 | zvonček a kanály |
| `link_down` | sledovaná linka | linka je dole, neprítomná alebo dole nižšia vrstva, kým je port zapnutý | linka je hore | 2 | 2 | zvonček a kanály |
| `errors` | port s históriou | chyby dnu alebo von v aspoň 3 z posledných 4 dobrých vzoriek | žiadna chyba v posledných 4 dobrých vzorkách | 1 | 1 | len zvonček |
| `busy` | port s históriou a známou rýchlosťou | využitie na alebo nad 90 % v aspoň 3 z posledných 4 dobrých vzoriek | využitie pod 80 % v posledných 4 dobrých vzorkách | 1 | 1 | len zvonček |
| `flapping` | sledovaná linka | 3 alebo viac zaznamenaných zmien linky za posledných 60 minút (6 čítaní, keď trvajú dlhšie) | žiadna zmena linky za ten čas | 1 | 1 | zvonček a kanály |
| `cpu_high` | switch, ktorý ponúka zaťaženie procesora | procesor na alebo nad 90 % v aspoň 3 z posledných 4 čítaní, ktoré ho poznali | pod 80 % v posledných 4 čítaniach, ktoré ho poznali | 1 | 1 | len zvonček |
| `mem_high` | switch, ktorý ponúka využitie pamäte | využitie pamäte na alebo nad 90 % v aspoň 3 z posledných 4 čítaní, ktoré ho poznali | pod 85 % v posledných 4 čítaniach, ktoré ho poznali | 1 | 1 | len zvonček |
| `poe_fault` | port PoE | port hlási poruchu, kým je jeho napájanie zapnuté | port dodáva napájanie, hľadá alebo je vypnutý | 2 | 2 | len zvonček |
| `poe_budget` | switch, ktorý ponúka napájací zdroj PoE | zdroj má poruchu, alebo je využitie jednej skupiny PoE na alebo nad jej vlastným prahom (inak 90 % jej výkonu) v aspoň 3 z posledných 4 čítaní | pod tým v posledných 4 čítaniach | 1 | 1 | len zvonček |

| Z | Zlé | Dobré | Ani jedno | Neznáme | Nie je čo posúdiť |
|---|---|---|---|---|---|
| clear | `pending` n=1; pri n = B: `open`, **otvorené** | clear | clear | clear | clear |
| `pending` | `pending` n+1; pri n = B: `open`, **otvorené** | clear | `pending` | clear | clear |
| `open` | `open` | `recovering` n=1; pri n = G: clear, **obnovené** | `open` | `unknown` | clear, **stiahnuté** |
| `recovering` | `open` (bez novej udalosti) | `recovering` n+1; pri n = G: clear, **obnovené** | `recovering` | `unknown` | clear, **stiahnuté** |
| `unknown` | `open` (bez novej udalosti) | `recovering` n=1; pri n = G: clear, **obnovené** | `unknown` | `unknown` | clear, **stiahnuté** |

<!-- port-conditions:end -->

### Zdravie portov: ako sa switch číta a čo sa oznamuje (4.6.0)

Testované len proti náhradnému switchu; zatiaľ ním nebol prečítaný žiadny skutočný switch.

**Jedna cesta pre každé čítanie.** Rozvrh a **Načítať teraz** čítajú switch rovnako, jeden po druhom (jeden
zámok na switch, na ktorý čaká aj opätovné čítanie pred akciou s portom). So zapnutým zdravím sa počítadlá prevádzky a chýb
čítajú vnútri toho istého čítania, hneď po zozname portov, s vlastným časovým limitom 5 sekúnd; keď vyprší,
počítadlá sú pre to čítanie „preskočené“ a zvyšok switcha sa číta ako vždy. Počítadlá sa čítajú len
vtedy, keď je posledné meranie portu staré asi 4 minúty (3 minúty 30 sekúnd: rezerva jedného tiku slučky, keďže
meranie sa robí chvíľu po začiatku čítania), takže **Načítať teraz** tesne po naplánovanom čítaní (alebo interval
dopytovania 60 sekúnd) nepridá druhé meranie: ďalšie čítanie zmeria celé rozpätie. Celé čítanie môže trvať
najviac interval a nikdy viac ako 2 minúty; switch, ktorý prestane uprostred odpovedať, sa tam prestrihne, tabuľky, ku ktorým sa
nedošlo, sa označia ako neúplné (čítanie je „prečítané s useknutou tabuľkou“) a ďalší switch sa číta načas. Len useknutie samotných názvov portov necháva sledovanú linku „neznámu“; useknutá tabuľka
popisov, rýchlostí alebo stavov nie. DENIS len číta
(`GET`, `GETNEXT`, `GETBULK`) s komunitou na čítanie alebo používateľom na čítanie; prístupové údaje na zápis sa na to nikdy nepoužijú.

**Každý pokus sa zaznamená.** Každé čítanie zapíše jeden riadok svojho výsledku: prečítané, žiadna odpoveď z tohto servera, odmietnuté
alebo iná chyba, nedovolené odchádzajúcou politikou tenanta (najviac jeden takýto riadok na interval), alebo prečítané s
useknutou tabuľkou; a čo sa stalo s počítadlami (prečítané, čiastočne, preskočené, switch ich neponúka, ešte nie sú na rade, vypnuté).
Stav a karta portu switcha tieto riadky čítajú. Zapisujú sa pre každý switch, so zdravím zapnutým aj vypnutým.

**Keď čítania zlyhávajú.** Switch, ktorý zlyhal pri troch čítaniach za sebou, sa číta v každom druhom intervale, kým čítanie
neuspeje (úspešné **Načítať teraz** ho hneď vráti na obyčajný rozvrh). „Nedá sa prečítať“ sa otvorí po troch
**naplánovaných** zlyhaniach za sebou; zlyhané **Načítať teraz** ho nikdy neotvorí (niekto skúša nesprávne heslo ručne),
úspešné ho zavrie. Oznámenie hovorí, čo videl tento server: „DENIS could not read switch … from this server“. Nikdy
nehovorí, že switch alebo zariadenie za ním je dole alebo offline.

**Stav switcha** (Stav, Sieť -> Sieťové prvky, mapa, stránka zariadenia) sa posudzuje podľa jeho najnovšieho pokusu.
Switch, ktorého najnovší pokus nedovolila odchádzajúca politika tenanta, je *Nie je známe* (dôvod `not_allowed`: nič sa
nepýtalo), nikdy *V poriadku*; jeho otvorené stavy (linka, ktorá bola dole) sú *nezistené*, kým sa znova neprečíta, a
žiadne oznámenie nehovorí, že sa skončili. Po zlyhanom pokuse, ktorý ho ešte neurobil „nedá sa prečítať“ (menej ako
tri za sebou), si switch ponecháva posledný stav z posledného čítania, ktoré ho prečítalo, a ten stav sám zostarne,
keď žiadne čítanie neuspeje tri intervaly a dve minúty. Druh podmienky, ktorý táto verzia nepozná (zapísaný novšou
verziou), je *Nie je známe*, nikdy sa nevynechá. Upozornenie „nedovolené“ v Stave zostáva, kým prichádzajú odmietnuté
riadky (aj keď sa switch po zlyhaniach skúša v každom druhom intervale), a switch, ktorý nie je dovolený, sa neuvádza
ako „nepodarilo sa prečítať N-krát“.

**Keď sa hodiny servera posunú dozadu.** DENIS označí každé čítanie hodinami tohto servera. Keď tieto hodiny išli
dopredu a potom sa opravili (NTP napraví nesprávne hardvérové hodiny, virtuálny stroj sa obnoví zo snímky), uložené
pečiatky ležia v budúcnosti. Pečiatka viac ako dva intervaly a aspoň 10 minút pred hodinami sa berie ako taký
skok: naplánované čítania a **Načítať teraz** pokračujú, akoby posledné čítanie neexistovalo, snímka switcha sa
uloží znova, počítadlá sú na rade, nové riadky sa označia opraveným časom a stav posúdený z takej pečiatky
znie *Nie je známe* (zastaraný), kým nepríde nové čítanie. Prečo: inak by sa nič nečítalo a zastavená úloha by
stále ukazovala *V poriadku* tak dlho, ako išli hodiny dopredu. Malá oprava (pár sekúnd) nie je skok. Budúce
riadky zostávajú v histórii, kým ich reálny čas neprejde, takže graf môže končiť krátkou medzerou.

**`--passive-only` a profil OT.** Switch, ktorý ste pridali, sa číta, nech hovoria čokoľvek, vrátane počítadiel: je to jedna
adresa, ktorú ste zadali, čítaná len prístupovými údajmi na čítanie, nie sondovanie siete. Ak inštalácia nesmie
posielať vôbec nič, nepridávajte do nej switche. Prepísania sondovania pre jednotlivé siete (žiadne skenovanie portov, žiadny ping) sa na
SNMP na nakonfigurovaný switch tiež nevzťahujú. Odchádzajúca politika tenanta áno: adresa mimo nej sa nečíta.

**Vysoká dostupnosť.** Switche číta len aktívny uzol; uzol, ktorý stratí prenájom, kým switch odpovedá, z
toho čítania nezapíše nič.

**Čo sa oznamuje.** Podmienky vyššie sa stávajú oznámeniami vo zvončeku, kategória **Infraštruktúra**, a idú do
kanálov obvyklou cestou (minimum každého kanála, režim údržby, strop; incident PagerDuty sa vyrieši,
keď podmienka skončí):

| Oznámenie | Kto ho vidí | Kanály |
|---|---|---|
| Switch {switch} sa nedá prečítať z tohto servera, a „opäť sa dá čítať“ | každý, kto smie čítať lokalitu switcha | áno (`warn`) |
| Linka {port} switcha {switch} je dole, a „je znova hore“ | každý, kto smie čítať lokalitu switcha | áno (`high`) |
| Switch {switch} sa reštartoval (doba behu sa vrátila dozadu a väčšina počítadiel začala odznova) | každý, kto smie čítať lokalitu switcha | áno (`warn`) |
| Port {port} switcha {switch} má chyby / je vyťažený, a ich koniec | editori a administrátori | len zvonček |

Podmienka, pri ktorej už nie je čo posúdiť (zdravie vypnuté, switch pozastavený alebo odstránený, linka už
nesledovaná, port vypnutý), zavrie svoje oznámenie bez vlastnej správy. Každá podmienka si po celú dobu drží jedno oznámenie,
nech sa port premenuje na čokoľvek (kľúčom je id switcha a číslo portu). Ak sa DENIS zastaví medzi
zaznamenaním zmeny a vyvolaním oznámenia, oznámenie sa vyvolá pri ďalšom prechode slučky switchov (do 30
sekúnd); oznámenie vyvolané dvakrát je jeden riadok vo zvončeku.

**Nikdy akcia.** Sú to oznámenia, nie upozornenia a nie incidenty: nezačína sa z nich žiadne detekčné pravidlo, reakcia pravidla, návrh
blokovania ani návrh Autopilota a nič sa na switchi kvôli nim nikdy nemení.

**Záznam zmien** (*Zmeny* na switchi, `GET /api/topology/changes`) zaznamenáva aj to, že linka portu šla hore alebo dole
medzi dvoma naplánovanými čítaniami (`port_link`), reštart switcha (`switch_restart`), reštart len jeho SNMP agenta
(`snmp_restart`, bez oznámenia) a pretečenie doby behu po 497 dňoch (`uptime_wrap`).

**História.** Vzorky a riadky čítaní sa uchovávajú predvolene 8 dní (1 až 30 dní, `port_history_days` cez
`PUT /api/retention` alebo stránku *Retencia dát* v konzole) a každú hodinu sa premazávajú; riadky
portu, ktorý switch už neuvádza, zmiznú, keď zmizne jeho história ([História a jej veľkosť](#história-a-jej-veľkosť)).

## Čo je overené a čo nie

Klient SNMP (kódovanie a dekódovanie BER, prechody GET, GETBULK a GETNEXT) je testovaný proti postupnostiam bajtov vypočítaným
zo špecifikácií, proti nepriateľským a poškodeným odpovediam (nikdy nepanikári; každá dĺžka je ohraničená) a proti
dvom nezávislým náhradným switchom (jeden napísaný v Ruste pre testy, jeden v JavaScripte pre test v prehliadači).
Bol vyskúšaný proti **dvom skutočným switchom: Cisco Catalyst WS-C2960X-48TS-L** (IOS 15.2(7)E4, SNMPv2c a SNMPv3 so SHA-1 a AES-128; čítanie, ovládanie portov, presun do karanténnej VLAN, umiestnenie cez LLDP; pozri [Ovládanie portov cez SNMP](nac/snmp.md#rýchle-nastavenie-cisco-catalyst-2960-x)) **a D-Link DGS-1100-08V2** (2026-10-01). D-Link odpovedá na IF-MIB (mená len
v `ifDescr`, „port1“ až „port8“; `ifType`, `ifAdminStatus`, `ifOperStatus`), ale **bez tabuľky preposielania, bez mapy portov
mosta a bez LLDP**, takže DENIS vypisuje jeho porty a nevie na nich umiestniť žiadne zariadenie. Na väčšie požiadavky GETBULK odpovedá
`tooBig` (DENIS teraz pýta menej riadkov na odpoveď) a na GET viacerých premenných, z ktorých jedna mu chýba, len
tou jednou (DENIS teraz páruje odpovede podľa OID a zvyšok pýta znova). Výrobcovia sa líšia (komunity špecifické pre VLAN na
niektorých modeloch Cisco, lokálne číslovanie portov LLDP, mapy portov mosta na rozhrania), preto mapu spočiatku čítajte kriticky a
nahláste, prosím, switch, ktorý ukazuje niečo nesprávne.

Ovládanie portov na D-Link (jeden prázdny port, ručne, vlastným kódom konektora DENIS): SET `ifAdminStatus` s
komunitou na zápis bol prijatý a prečítal sa späť ako vypnutý; port sa zapol SET späť na zapnutý; SET s
komunitou na **čítanie** nedostal **žiadnu odpoveď** (ticho, nie chybový stav) a nič nezmenil; port zapnutý zvonku
DENIS (`snmpset`) si ďalšie čítanie všimlo ako odchýlku. Plán cez konzolu je na každom porte tohto
switcha odmietnutý („bez tabuľky preposielania“), ako má byť. Odmietnutie uplinku bolo videné na Catalyst 2960-X, ktorý tabuľku preposielania má (od 4.2 je uplink namiesto toho upozornenie, ktoré sa zaškrtne ručne; to na switchi zatiaľ skúšané nebolo). **Zatiaľ neoverené:** či blokovanie
prežije reštart switcha (s uložením konfigurácie aj bez) a odmietnutie samozamknutia na skutočnom hardvéri;
tie sú testované len proti náhradným switchom.

Dialóg reakcie 4.1 pre switche (vypršanie, jedna akcia na port, odchýlka prečítaná zosúlaďovacou úlohou) a **karanténa
cez VLAN** boli testované na **Catalyst 2960-X** (`vmVlan`, kontroly VLAN, predĺženie, uvoľnenie, odmietnutie uplinku) so SNMPv2c
a SNMPv3 a inak proti náhradnému switchu. Na žiadnom skutočnom switchi nevyskúšané: samotný zápis `dot1qPvid` z Q-BRIDGE,
ktorý by presunul port na switchi, ktorý nie je Cisco, a čo bounce robí so skutočným zariadením. Preto je karanténa cez VLAN na
switchi, ktorý nie je Cisco, označená ako experimentálna.

**Zdravie portov (4.6.0)** bolo testované len proti náhradnému switchu: počítadlá, vzorky, pravidlo „ešte nie je
na rade“, sledovaná linka, ktorá ide dole a hore, switch, ktorý prestane odpovedať, reštart a kontroly vysokej dostupnosti. Zatiaľ
ním nebol prečítaný žiadny skutočný switch, takže sa nevie, ktoré počítadlá daný model ponúka, ako často ich aktualizuje a ako
hlási reštart.

Doplnky 4.6.0 (procesor, pamäť, PoE, zmeny linky a hodinové zosumarizovanie) boli testované rovnako, len proti
náhradnému switchu: switch, ktorý neponúka žiadny z nich (všetko „neponúka sa“, čítanie aj tak uspeje), switch, ktorý prestane
odpovedať vnútri dodatočnej fázy (čítanie a jeho vzorky sa aj tak zapíšu), tri odskoky linky medzi čítaniami,
ktoré otvoria jedno `flapping`, údaj o pamäti 64 GiB bez pretečenia, zosumarizovanie rovné vzorkám a zosumarizovanie, ktoré zlyhá
a nič nestratí. **Neoverené:** ktorý skutočný model ponúka ktorý objekt o procesore, pamäti alebo PoE a s akými číslami
(Cisco, Hewlett Packard Enterprise, D-Link, TP-Link a ďalší sa líšia); či `cpmCPUTotal5minRev` a pamäťový pool
opisujú celý switch na IOS XE a na stacku; priradenie portu PoE k rozhraniu na ktoromkoľvek skutočnom switchi; a koľko
ďalšej záťaže dodatočné čítania kladú na malý switch.

Čo znamenajú štyri stavy monitorovaného switcha, kontroly alebo konfigurácie, je v [Prevádzke](operations.md#čo-znamenajú-štyri-stavy).

## SNMPv3

Switch sa dá čítať a jeho porty ovládať aj cez **SNMPv3** namiesto SNMPv2c. Vyberte **verziu SNMP** vo
formulári switcha. Na switch nastavený na SNMPv3 sa **nikdy** nepýta cez SNMPv2c: neexistuje záložná cesta a odpoveď so slabšou
úrovňou zabezpečenia než požiadavka sa zahodí.

**Čo je podporované** (User-based Security Model, RFC 3414):

| | Podporované |
|---|---|
| Úrovne zabezpečenia | `authPriv` (podpísané a šifrované, **odporúčané**), `authNoPriv` (len podpísané), `noAuthNoPriv` (nič, len pre izolované laboratórium) |
| Overovanie | HMAC-SHA-1 (RFC 3414) a HMAC-SHA-2: SHA-224, **SHA-256**, SHA-384, **SHA-512** (RFC 7860) |
| Súkromie | **AES-128** (RFC 3826); AES-192 a AES-256 sa ponúkajú, ale sú **experimentálne** (výrobcovia tieto kľúče odvodzujú rôzne, DENIS používa spôsob net-snmp) |
| Nepodporované | súkromie **DES** a overovanie **MD5** (oboje vyradené), trapy a informy (DENIS len dopytuje) |
| Požiadavky | GET, GETNEXT, GETBULK a jediný SET ovládania portov, s ohraničenými opakovaniami, časovými limitmi a veľkosťami správ |

**Odporúčané:** `authPriv`, SHA-256 alebo SHA-512, AES-128, heslá s 8 až 128 znakmi (používajte dlhé). Používajte
najsilnejšie protokoly, ktoré switch ponúka: **Catalyst 2960-X s IOS 15.2 ponúka len SHA-1 a AES-128**, preto preň vyberte
SHA-1 a AES-128; aj to je oveľa lepšie než SNMPv2c.

**Dvaja používatelia, ako pri dvoch komunitách.** **Používateľ na čítanie** sa používa pri každom čítaní a potrebuje len prístup na čítanie.
**Používateľ na zápis** sa používa len na vypnutie a zapnutie portu a na jeho presun do karanténnej VLAN a späť (pozri [Vypnutie portu](#vypnutie-portu));
dajte mu prístup na zápis len do `ifAdminStatus` (na switchi Cisco aj `vmVlan` pre karanténnu VLAN, pozri nižšie) a
nech je to iný používateľ, aby čítanie nikdy nenieslo práva na zápis.
Nechajte meno používateľa na zápis prázdne a DENIS zostane na tom switchi len na čítanie. Ovládanie portov cez SNMPv3 je overené na
Catalyst 2960-X (SHA-1, AES-128) a od 4.2 nepotrebuje *Povoliť experimentálne akcie (laboratórne použitie)*, rovnako ako SNMPv2c; ostatné
modely switchov sú neotestované. Na heslá platia rovnaké pravidlá ako na komunity:
ukladajú sa šifrované tajným kľúčom inštalácie, API ich nikdy nevracia ani už neukazuje,
nikdy sa nezapisujú do logu ani auditu, vynechávajú sa zo záloh (obnova ich znova vyžiada) a prázdne heslo pri uložení
ponechá uložené **len kým adresa switcha a meno používateľa zostávajú rovnaké**. Po zmene adresy alebo
používateľa zadajte heslá znova.

**Ako to funguje.** DENIS sa najprv switcha opýta na jeho **engine ID** (neoverená požiadavka, na ktorú odpovie každý
agent SNMPv3), každé heslo pre tento engine zmení na kľúč (RFC 3414 príloha A.2: heslo sa zahašuje cez 1 MiB,
výsledok sa drží v pamäti, aby ho čítanie neopakovalo), a potom každú požiadavku podpíše a zašifruje. Switch správu
kontroluje proti vlastným hodinám: správa posunutá o viac ako 150 sekúnd alebo spred reštartu sa odmietne s
hlásením `notInTimeWindows`, ktoré je podpísané, takže DENIS z neho prevezme počet štartov a čas switcha a opýta sa znova
(najviac dvakrát). Nesprávne heslo, neznámy používateľ alebo úroveň, ktorú používateľ nesmie, sa ukážu ako jednoduchá veta v
riadku switcha („The switch rejected the authentication. The authentication protocol is the most likely cause ...“; obyčajné
„SHA“ na switchi znamená SHA-1, nie SHA-256, takže skontrolujte najprv protokol a potom heslo). Switch,
ktorý neodpovedá vôbec, hovorí „no answer from the device“. Nesprávne heslo **súkromia** býva často ticho, lebo
mnohí agenti to, čo nevedia rozšifrovať, jednoducho zahodia.

**Engine ID sa pripne (4.1.2).** Keďže prvá požiadavka je neoverená, niekto na ceste by mohol na ňu odpovedať
za iný switch. Preto prvé čítanie, ktorého odpoveď je overená, pripne engine ID switcha a ovládanie portov sa
posiela len na tento engine (switch pridaný pred 4.1.2 sa pripne pri ďalšom čítaní). Ak switch neskôr odpovie
iným engine ID (bol vymenený alebo jeho konfigurácia SNMP zresetovaná, alebo zaň odpovedá niekto), čítania pokračujú,
riadok switcha v *Sieť → Sieťové prvky* sa označí *ID enginu sa zmenilo* a v podrobnostiach sa ukážu obe ID, a vypnutie či zapnutie portu je odmietnuté, kým
administrátor nestlačí **Potvrdiť nové engine ID**. Zmena adresy switcha pripnutie zruší. Dajte každému switchu
vlastné heslo používateľa na zápis: kľúč lokalizovaný pre jeden switch potom nikdy nebude fungovať na inom.

**Čítanie po VLAN pri Cisco.** Pri SNMPv2c dáva switch Cisco IOS tabuľku preposielania každej VLAN cez
`community@vlan`. Pri SNMPv3 DENIS namiesto toho číta **kontext** SNMP `vlan-<n>`, s tým istým používateľom a kľúčmi.
Skupina na switchi musí smieť tieto kontexty používať (pozri kroky pre Cisco nižšie).

### Nastavenie SNMPv3 na switchi Cisco IOS (Catalyst 2960-X)

Príklad pre server DENIS na `192.0.2.10`. Nahraďte mená skupín, používateľov a heslá. Najprv urobte používateľa na čítanie a
stlačte **Načítať teraz** pred pridaním používateľa na zápis.

```
ip access-list standard DENIS-SNMP
 permit 192.0.2.10
!
snmp-server view DENIS-READ iso included
! write view: ifAdminStatus (switch a port off and on) and vmVlan (move a port to the quarantine VLAN)
snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
!
! read group: read-only, authentication and encryption required, also for the per-VLAN contexts
snmp-server group DENIS-RO v3 priv read DENIS-READ access DENIS-SNMP
snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ access DENIS-SNMP
! write group: may write only what the write view contains
snmp-server group DENIS-RW v3 priv read DENIS-READ write DENIS-WRITE access DENIS-SNMP
!
snmp-server user denis-ro DENIS-RO v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
snmp-server user denis-rw DENIS-RW v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
```

Potom v DENIS: *Sieť* → *Sieťové prvky* → pridajte alebo upravte switch → **Verzia SNMP: SNMPv3** → používateľ `denis-ro`,
úroveň `authPriv`, overovanie **SHA-1**, súkromie **AES-128** a obe heslá. Pre ovládanie portov otvorte *Povoliť DENIS vypínať porty na tomto
switchi* a zadajte `denis-rw` a jeho heslá.

**Pohľad na zápis potrebuje oba riadky.** `1.3.6.1.2.1.2.2.1.7` (`ifAdminStatus`) je to, čo zapisuje *Vypnúť port*;
`1.3.6.1.4.1.9.9.68.1.2.2.1.2` (`vmVlan`, CISCO-VLAN-MEMBERSHIP-MIB `vmMembershipEntry.2`) je to, čo zapisuje *Presunúť port do
karanténnej VLAN*. Pohľad na zápis len s `ifAdminStatus` dovolí DENIS porty vypínať a každý presun do karantény
na switchi zlyhá. Druhý riadok vynechajte, len ak karanténnu VLAN nikdy nepoužijete. `show snmp view | include
DENIS` ukazuje, čo ktorý pohľad obsahuje. Druhý riadok kontextu skupiny na čítanie (`context vlan- match prefix`) je to, čo
dovoľuje používateľovi na čítanie čítať tabuľku preposielania každej VLAN; bez neho sa číta len VLAN 1.

Poznámky: riadky používateľov sa neukazujú v `show running-config` (kľúče sa držia v tvare viazanom na engine ID SNMP
switcha, takže zmena `snmp-server engineID` ich zneplatní: vytvorte používateľov znova). `show snmp user` ich vypíše.
Riadky kontextu po VLAN sú to, čo treba skontrolovať na vašej verzii IOS; ak tabuľka preposielania VLAN iných ako 1 zostáva
prázdna, pozrite sa na to ako prvé. DENIS nikdy neukladá konfiguráciu switcha. Toto bolo nastavené a prečítané na
Catalyst WS-C2960X-48TS-L s IOS 15.2(7)E4; celé rýchle nastavenie s pohľadom na zápis pre karanténnu VLAN je v
[Ovládaní portov cez SNMP](nac/snmp.md#rýchle-nastavenie-cisco-catalyst-2960-x).

### Nastavenie SNMPv3 na inom switchi

Mená sa líšia, časti sú tie isté:

1. Vytvorte **používateľa SNMPv3 len na čítanie** s úrovňou zabezpečenia **authPriv**, overovaním SHA-256 alebo SHA-512 (SHA-1, ak
   nič iné nie je), súkromím AES-128 a heslami aspoň s 8 znakmi.
2. Dajte mu pohľad na čítanie aspoň stromov system, interfaces (IF-MIB), LLDP, BRIDGE-MIB a Q-BRIDGE-MIB (alebo celý
   strom `iso`).
3. Dovoľte ho používať len adrese servera DENIS (zoznam prístupu alebo ACL správy, ak ho switch má).
4. Pre ovládanie portov vytvorte **druhého používateľa** priradeného skupine s prístupom na **zápis** len do `ifAdminStatus`
   (`1.3.6.1.2.1.2.2.1.7`). Presun do karanténnej VLAN na switchi, ktorý nie je Cisco, zapisuje `dot1qPvid`
   (`1.3.6.1.2.1.17.7.1.4.5.1.1`), ktorý potom patrí do pohľadu na zápis tiež.
5. Zadajte oboch do DENIS ako vyššie, stlačte **Načítať teraz** a skontrolujte, že sa objavili porty a MAC adresy.

Ak switch ponúka len DES alebo MD5, DENIS s ním nevie použiť SNMPv3: použite SNMPv2c na správcovskej sieti.

**Overenie.** SNMPv3 bolo skontrolované proti testovacím vektorom RFC, proti druhej nezávislej implementácii SNMP
(net-snmp, so SHA-1 a AES-128) a proti náhradným switchom (každá úroveň a protokol, nesprávne heslá, posunuté
hodiny, prehratá správa, pokus o zníženie úrovne) a potom na skutočnom **Catalyst 2960-X** (IOS 15.2(7)E4, SHA-1 a
AES-128, `authPriv`). Na inej značke vyskúšané nebolo, preto prvé čítania z iného switcha berte ako test.

**Zatiaľ nepodporované (len SNMPv2c):** nič z toho sa nemení pre switche SNMPv2c; fungujú presne ako predtým.

## Podrobnosti z konzoly

Vysvetlenia, ktoré bývali vytlačené na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popisom, ktorý vysvetľuje; „Viac v dokumentácii“ v ňom vedie sem.

* Zakrivené čiary ukazujú, za ktorou bránou zariadenie sedí, nie kto s kým komunikuje: jediný zberač nevidí bežnú prevádzku medzi zariadeniami. Čiarkované šípky sú skutočné konverzácie, ktoré DENIS dekódoval pre priemyselné (OT) protokoly, zobrazované na lokalitách do 60 zariadení. Bodkované oblúky zoskupujú zariadenia jedného typu. Farba je úroveň rizika; vyblednuté uzly neboli nedávno videné; červená bodka označuje nepotvrdené upozornenia. Ťahaním posúvate; Ctrl alebo ⌘ + posúvanie (alebo štipnutie) približuje.

<!-- source-sha256: 8c006c7d64aa7aba823d8c7aa94312b2b7b938ed9bcf0789c9094b3836f5e328 -->
