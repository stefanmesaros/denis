# Používanie DENIS v priemyselnej (OT) sieti

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/ot-guide.md).*

Priemyselné siete sa od kancelárskych líšia spôsobmi, ktoré menia, ako sa musí monitorovací nástroj správať:

* Zariadenia sú **krehké**. Niektorý firmvér PLC/RTU spadne pri nečakaných spojeniach, záplavách pingu alebo skenoch
  portov.
* Prevádzka je **prevažne vnútorná**: zaujímavá otázka nie je „kto komunikuje s internetom“, ale „**kto komunikuje s
  ktorou riadiacou jednotkou a číta, alebo niečo mení?**“
* Zmena je **zriedkavá a zámerná**. Nové zariadenie, nová komunikačná cesta alebo príkaz STOP/download sú významné.

DENIS preto má režim OT postavený na **pasívnom pozorovaní**.

## Štart v režime OT

```bash
denis run --profile ot --iface eth1
```

`--profile ot` znamená:

* **Iba počúvanie.** Žiadny ARP sweep, ping ani sken portov (pridajte `--active`, ak chcete povoliť *pomalý* ARP
  sweep, s odstupom 50 ms na adresu).
* **Analýza prevádzky zapnutá**: priemyselné protokoly sa dekódujú a zostavuje sa komunikačná matica.
* V *každom* profile sa zariadenia identifikované ako priemyselné (podľa protokolu, výrobcu alebo typu; okno
  zariadenia to od 4.11.0 hovorí aj s dôvodom) **nikdy
  nepingujú ani neskenujú**, a ani zariadenie, ktorého typ správca v registri nastavil na priemyselný (PLC, HMI, RTU
  a ostatné; od 4.7.0 od chvíle, keď sa uloží v konzole, jednou úpravou, hromadnou úpravou alebo importom; inak do
  minúty; kým DENIS po štarte tie typy raz neprečíta, žiadne zariadenie z registra sa nepinguje ani neskenuje).
  Použite `--exclude 10.20.0.0/24` (opakovateľné), ak chcete zakázať sondy do celých rozsahov; stále sa sledujú
  pasívne.

Priemyselné dekódovanie je **predvolene zapnuté** v každom profile. V sieti bez priemyselného vybavenia ho možno
vypnúť v *Nastavenia → Zachytávanie → Sieťové rozhranie → Rozšírené → Priemyselné protokoly* (hneď, bez reštartu)
alebo cez `--industrial-decoding=false`; potom sa žiadny rámec nedostane do priemyselného dekodéra, priemyselné
pravidlá nevidia žiadne nové konverzácie a účtovanie tokov, LLDP a CDP ostávajú, ako sú. Kým je vypnuté, stránka
Stav to hovorí v jednej poznámke (nie problém) s odkazom na nastavenie a `/metrics` má
`denis_industrial_decoding 0`.

Keď sa **7 dní zachytávania nevidel žiadny priemyselný protokol ani priemyselné zariadenie**, kým je dekódovanie
zapnuté, DENIS potichu navrhne ho vypnúť, na tej karte a ako poznámku v Stave: „Za 7 dní nebol zachytený žiadny
priemyselný protokol. Vypnúť dekódovanie priemyselných protokolov? Ušetrí to čas procesora. Kedykoľvek ho môžete
znova zapnúť.“ s jedným tlačidlom. DENIS ho sám nikdy nevypne: urobí to iba kliknutie správcu. „Nechať zapnuté“ (na
karte, alebo *Skryť na 30 dní* v Stave) sa zapamätá a návrh sa 30 dní nevráti. Tých 7 dní počíta iba čas
zachytávania: stroj, ktorý bol vypnutý, ani skok hodín tichý týždeň nevytvorí a počítanie začína od nuly, keď sa
vidí priemyselná konverzácia alebo priemyselné zariadenie, alebo keď sa dekódovanie znova zapne. MQTT, CoAP a TLS,
ktoré nie je identifikované ako priemyselné, sa tu ako priemyselné nepočítajú (zdokumentované:
`src/industrial_quiet.rs`).

Dekodéry stoja na prevádzke, ktorá nie je priemyselná, málo: skôr než dekodér beží, predbežná kontrola portov a
prvých bajtov obsahu rozhodne, že paket priemyselný byť nemôže (nie je na priemyselnom porte a nie je to TLS), a
taký paket ďalej nejde (4.9.0; rovnaké priemyselné operácie, identity, upozornenia a dôkazy ako pri úplnom
dekódovaní, ukázané testom rovnosti na korpuse fuzz a vygenerovanej prevádzke).

### Kde sa pripojiť

Priemyselné konverzácie sú viditeľné iba, keď prechádzajú rozhraním kolektora. Pripojte DENIS na **SPAN /
zrkadlový port** alebo **sieťový TAP** switcha, ktorý prenáša prevádzku bunky alebo oblasti. Ak môžete, použite
vyhradené zachytávacie rozhranie bez vlastnej IP adresy a prevádzkujte jeden kolektor na segment (alebo na bunku).
Zrkadlový port iba na čítanie nemôže narušiť procesnú sieť.

### Prevádzka vrstvy 2: GOOSE, Sampled Values, PROFINET

Niektorá priemyselná prevádzka vôbec nie je IP a ostáva v jednom switchi alebo VLAN, takže **kde zrkadlíte, o tom
rozhoduje, čo uvidíte**:

* **IEC 61850 GOOSE** (multicast, EtherType 0x88B8) ostáva na **staničnej zbernici**. **Sampled Values** (0x88BA)
  ostávajú na **procesnej zbernici**. Zrkadlo uplinku do riadiaceho centra nesie MMS a IEC 104, ale zvyčajne **žiadny
  GOOSE**. Ak chcete vidieť publikátorov GOOSE, zrkadlite switch staničnej zbernice (alebo jeho medziswitchovú
  linku); pre Sampled Values switch procesnej zbernice.
* Prevádzka **PROFINET** v reálnom čase a DCP ostávajú v bunke: zrkadlite switch bunky. Správa spojení (UDP 34964)
  prechádza smerovačom iba v neobvyklých zostavách.
* GOOSE sa dekóduje predvolene vždy, keď je zapnuté OT dekódovanie (má malú rýchlosť). **Sampled Values sú predvolene
  vypnuté**: každý prúd posiela asi 4 000 rámcov za sekundu a procesná zbernica nesie 10–30 prúdov. Zapnite ich v
  *Nastavenia → Zachytávanie → Sieťové rozhranie → Rozšírené → IEC 61850 Sampled Values* (alebo začnite s `--ot-sv`);
  zmena sa
  uplatní po reštarte. DENIS potom číta najviac jeden rámec na prúd za sekundu, ale zachytávacie rozhranie dostáva
  stále každý rámec, takže kolektor naň nadimenzujte.
* Rámce s VLAN tagom (bežné pri GOOSE a PROFINET) sa prijímajú. Ktoré rámce sa na danej sieťovej karte dostanú do
  programu, závisí od jej VLAN offloadu; skontrolujte, že sa publikátori, ktorých čakáte, do niekoľkých minút objavia
  na karte **OT**.
* Redundantné siete: duplikáty PRP sa parsujú normálne. Rámce s HSR tagom (EtherType 0x892F) sa zatiaľ
  **nerozbaľujú**.
* Správa vrstvy 2 nemá IP adresu. Publikátori GOOSE a Sampled Values sa objavia ako zariadenia bez adresy a
  multicastová publikácia nikdy nie je „konverzácia“ (nemá klienta), takže nie je v komunikačnej matici. Zóny
  zložené z rozsahov adries nevedia posúdiť prevádzku vrstvy 2.

## Čo rozpoznáva

Dekódované pasívne (nikdy sa nič neposiela):

| Protokol | Port | Rozpoznané čítania / zápisy / riadenie | Zistená identita |
|---|---|---|---|
| Modbus/TCP | 502 | čítanie, zápis (s registrami, ktoré zápis adresuje, 4.4), diagnostika (reštart/iba počúvanie); odmietnuté požiadavky (odpovede s výnimkou) sa počítajú po cestách | výrobca, kód produktu, revízia na unit id (odpoveď na čítanie identifikácie zariadenia, 43/14) |
| Siemens S7comm (S7-300/400, S7-1200/1500 s PUT/GET) | 102 | čítanie/zápis premennej, **nahratie programu**, **stiahnutie programu**, **štart/stop PLC**, čítanie zoznamu stavu systému (SZL) | – |
| Siemens S7comm-plus (S7-1200/1500: TIA Portal, väčšina HMI) | 102 | nadviazanie relácie, čítanie, zápis. **Stop/štart a nahratie programu sa nehlásia ako riadiace príkazy** (pozri nižšie). Označené `s7plus` | inžiniersky klient alebo HMI |
| EtherNet/IP + CIP | 44818 | čítanie/zápis CIP, reset/štart/**stop** | výrobca, produkt, sériové číslo, revízia (ListIdentity) |
| DNP3 | 20000 | čítanie, zápis, select/operate, reštarty, zastavenie aplikácie | – |
| BACnet/IP | 47808 | ReadProperty, WriteProperty, **ReinitializeDevice**, DeviceCommunicationControl, Who-Is/Who-Has | inštancia zariadenia, výrobca (I-Am) |
| OPC UA (binárny, `opc.tcp`) | 4840 | čítanie, prehliadanie, subscribe/publish, **zápis**, úprava histórie, zmeny adresného priestoru, **volanie metódy (počíta sa ako zápis)**, relácia a druh identity používateľa (anonymný, meno, certifikát, vydaný token). Iba, keď kanál nie je šifrovaný: pozri *Šifrovaná prevádzka* | adresa koncového bodu, o ktorú klient žiadal |
| IEC 61850 MMS (rozvodne; aj ICCP/TASE.2) | 102 | čítanie, zápis, **operate / select** (riadiaci model IEC 61850), štart/stop/reset/kill vyvolania programu, stiahnutie domény, prenos súborov, zmeny datasetov. Zariadenie IEC 61850 sa už neuvádza ako PLC Siemens iba preto, že odpovedá na porte 102 | výrobca, model, revízia (odpoveď Identify) |
| IEC 61850 GOOSE | linková vrstva (0x88B8) | kto publikuje, nie čo: GOOSE je multicast, takže „konverzácia“ neexistuje | riadiace bloky, ktoré každý publikátor ohlasuje (najviac 8 na zariadenie) |
| IEC 61850 Sampled Values | linková vrstva (0x88BA) | predvolene vypnuté: pozri *Prevádzka vrstvy 2*. Overené iba na ručne zostavených rámcoch (verejný záznam neexistuje) | prúdy, ktoré každý publikátor ohlasuje |
| PROFINET IO | UDP 34964 (správa spojení), linková vrstva (DCP Set) | pripájanie riadiacej jednotky k IO zariadeniu, čítanie/zápis záznamov, **DCP nastavenie názvu stanice / IP adresy**, **DCP obnovenie z výroby** | objednávacie číslo, sériové číslo a firmvér (údaje I&M; overené iba na ručne zostavených rámcoch: verejný záznam ukazuje čítanie záznamu, nie jeho odpoveď) |
| CODESYS V2 / V3 | TCP 1200, 2455, 11740, UDP 1740–1743 | **iba identifikované**: rozpozná sa runtime a zobrazí cesta, nič sa nečíta, nezapisuje ani neriadi v zmysle príkazu | – |
| IEC 60870-5-104 | 2404 | príkazy (typy 45–64), synchronizácia času, reset | – |
| Omron FINS (iba UDP) | 9600 | čítanie/zápis pamäte/oblasti parametrov/programu, **zápis/vymazanie oblasti programu** (riadiaci príkaz od 4.3), **vynútené nastavenie/zrušenie (forced set/reset)** (od 4.10.1), **run/stop** | – |
| HART-IP | 5094 | iba protokol a relácia (pozri nižšie) | – |
| MQTT | 1883 | PUBLISH od klienta (zápis; to, čo broker posúva odberateľovi, ním nie je), SUBSCRIBE (čítanie) | – |
| CoAP | 5683 | GET (čítanie), POST/PUT/DELETE (zápis) | – |
| KNXnet/IP | 3671 | iba protokol a druh správy (pozri nižšie) | – |
| LLDP, CDP | linková vrstva | – | názov/popis systému, port, schopnosti |
| PROFINET DCP | linková vrstva | odpovede Identify/Hello (a Set, vyššie) | názov stanice, výrobca, rola, IP |

Koľko z prúdu príkazov každý dekodér sleduje (TCP; „úplné správy“ = každá v segmente, najviac 16):

| Protokol | Správ na segment | Rozdelené cez segmenty | Fragmenty na úrovni protokolu |
|---|---|---|---|
| Modbus/TCP | všetky úplné | podržané a dokončené | neuplatňuje sa |
| S7comm | všetky úplné (TPKT) | podržané a dokončené | kusy COTP (EOT nenastavené) sa spoja a dekódujú, keď príde posledný (do 4 KB) |
| S7comm-plus | všetky úplné (TPKT); **stop/štart/nahratie sa zámerne nikdy nehlásia ako riadenie** | podržané a dokončené | kusy COTP sa spájajú ako pri S7comm; vlastné pokračovacie fragmenty S7comm-plus sa nesledujú |
| IEC 61850 MMS | všetky úplné (TPKT); kontroluje sa každá položka zápisu (`Oper` ako druhá položka sa počíta) | podržané a dokončené | kusy COTP sa spájajú ako pri S7comm |
| EtherNet/IP + CIP | všetky úplné; Multiple Service Packet (0x0A) a Unconnected Send (0x52) sa otvárajú (2 úrovne, 16 služieb) | podržané a dokončené | neuplatňuje sa |
| DNP3 | všetky úplné linkové rámce, v TCP segmente alebo UDP datagrame | podržané a dokončené | transportné segmenty (FIR až FIN) sa spoja: funkčný kód sa číta zo spojených dát, nech ho rámce dajú kamkoľvek, a neskoršie rámce správy sa nepočítajú ako samostatné správy |
| IEC 104 | všetky úplné APDU (dohľadový rámec pred príkazom nevadí) | podržané a dokončené | neuplatňuje sa |
| OPC UA | všetky úplné chunky; **bez triedy riadenia**: volanie metódy je zápis | podržané; dlhé chunky klasifikované z prvého 1 KB | prvý chunk viacchunkovej správy sa klasifikuje, stredné sú „message chunk“ |
| MQTT | všetky úplné pakety | podržané a dokončené | neuplatňuje sa |
| BACnet, FINS, CoAP, KNX (UDP) | prvá správa datagramu (tieto protokoly nesú jednu správu na datagram) | neuplatňuje sa | nesledované |
| HART-IP, CODESYS | iba prvá správa (pomenovaná, nečítaná) | nie | nie |

**IP fragmenty** (od 4.1.2): pre každý protokol vyššie, cez TCP aj UDP, IPv4 aj IPv6 (rozširujúca hlavička
Fragment), sa datagram medzi dvoma miestnymi zariadeniami, ktorý bol rozdelený na IP fragmenty, pred dekódovaním
poskladá, keď ide na niektorý z týchto portov alebo z neho prichádza, v ľubovoľnom poradí fragmentov. Limity a
odmietnutia sú v [Obmedzeniach, ktoré treba poznať](#obmedzenia-ktoré-treba-poznať).

Každý dekodér overuje vlastný podpis protokolu (magické bajty, pole dĺžky, ktoré musí sedieť, deklarovanú verziu).
**Žiadny dekodér nekontroluje kontrolný súčet ani CRC** a DENIS neoveruje čísla poradia TCP proti stavu príjemcu,
takže sfalšovaný rámec, ktorý vyzerá správne, sa dekóduje ako skutočný. Bežná prevádzka, ktorá iba používa rovnaké
číslo portu, sa teda nezamieňa za priemyselnú, a **samotné číslo portu sa nikdy nepovažuje za identifikáciu**.
**HART-IP**, **KNXnet/IP** a **CODESYS** sú pomenované a ich smer je známy, ale ďalej sa nečítajú: tabuľka príkazov
HART a rozloženie cEMI/APCI v KNX by potrebovali záznam na overenie presných bajtových offsetov, ktorý DENIS nemal,
takže skončí pri „toto je HART-IP“ / „toto je KNXnet/IP“, namiesto hádania čítania oproti zápisu. CODESYS je to
isté, s ďalšou výhradou: CODESYS nezverejňuje popis protokolu a **verejný záznam jeho prevádzky sa nenašiel**, takže
signatúry CODESYS sú zostavené z výskumných prác tretích strán a testované iba na ručne písaných bajtových
ukážkach, nikdy na skutočnom runtime. Kontrola UDP (1740–1743) je slabšia než TCP. Ak port 1200 vo vašej sieti
ukazuje falošné cesty CODESYS, povedzte nám: zdieľa ho nesúvisiaci softvér a V2 na tomto porte sa dá vypustiť.
Ostatné dekodéry (vrátane HART-IP a KNXnet/IP) boli overené na skutočnom zázname toho protokolu, z verejných zbierok
záznamov priemyselného riadenia; OPC UA sa overuje na prevádzke nezávislej open-source implementácie.

Na čom boli dekodéry z roku 2026 overené, poctivo. **Skutočné nahrávky**: čítania, zápisy a požiadavky explore
S7comm-plus (S7-1200 a S7-1511 s TIA Portal a HMI), čítanie, zápis, zoznam mien, identify a prvý zápis MMS,
publikátori GOOSE, PROFINET DCP nastavenie IP adresy a čítanie záznamu connection managera. **Iba ručne zostavené
rámce** (verejná nahrávka neexistuje alebo dostupné sú nepoužiteľné): MMS operate/select, štart/stop a stiahnutie
domény, Sampled Values, identita PROFINET I&M a DCP obnovenie z výroby, druh klienta S7comm-plus a ochrana pred
zámenou šifrovaného OPC UA za zápis. **Iba rozpoznané, nedekódované**: CODESYS (bez verejného záznamu). Keď sa
niektorý z ručne zostavených prípadov prvýkrát objaví vo vašej sieti, potvrďte ho a povedzte nám, ak je nesprávny.

Koľko ktorý protokol ukáže, obyčajnými slovami:

* **Dekódované**: funkcia (čítanie, zápis, riadenie) sa určí z linky: Modbus, S7comm, EtherNet/IP, DNP3, BACnet,
  OPC UA (nešifrované alebo podpísané kanály), IEC 61850 MMS, IEC 104, FINS, MQTT, CoAP, správa spojení PROFINET a
  DCP Set.
* **Dekódované čiastočne**: S7comm-plus. Čítania, zápisy a nadviazanie relácie sa rozlíšia (nadviazanie relácie sa
  nikdy nepočíta ako zápis). S TLS je vidno iba cestu. Zastavenie/štart CPU alebo nahratie programu z TIA Portal
  vyzerá pre pasívneho pozorovateľa ako akýkoľvek iný zápis, ak neexistuje nahrávka, na ktorej to overiť, a žiadna
  nebola k dispozícii, takže sa **nehlásia** ako riadiace príkazy (pravidlo `ot_control_command` sa pre S7-1200/1500
  cez S7comm-plus nespustí). Klasický S7comm na tom istom PLC ich stále hlási.
* **Iba identifikované**: HART-IP, KNXnet/IP, CODESYS. Zobrazí sa cesta a protokol; príkazy nie.
* **Iba publikátor**: GOOSE a Sampled Values ukazujú, kto publikuje a ktoré riadiace bloky alebo prúdy ohlasuje;
  procesné hodnoty vnútri (polohy vypínačov, merania) sa nikdy nečítajú ani neukladajú.

Porty, ktorých protokol **nemá verejný, overiteľný podpis** (Niagara Fox 1911, GE SRTP 18245, MELSEC 5007, PCWorx
1962, brána CODESYS V3 1217), sa používajú **iba** pre zistenie *„priemyselný port prekračuje hranicu“* nižšie:
vidieť ten port opustiť sieť stojí za pohľad, nech na ňom skutočne beží čokoľvek, ale DENIS nikdy nepomenuje
konverzáciu ani neposúdi čítanie oproti zápisu iba z čísla portu. Porty runtime CODESYS (11740, 2455) sú v tom
zozname *aj* dekódované ako vyššie, takže zistenie sa spustí aj len z portu.

Z toho DENIS automaticky odvodzuje **roly** (server/PLC oproti klient/HMI), typy (`plc`, `rtu`, `hmi`,
`building controller`, `industrial switch`, `industrial device`…) a ikony a ukazuje ich na karte **OT**.

## Karta OT

* **Priemyselné zariadenia**: meno, IP, úroveň Purdue, zóna, typ, protokoly s rolami (`S` server, `C` klient) a
  identita, ktorú zariadenie ohlásilo (produkt, výrobca, sériové číslo).
* **Komunikačná matica**: `client → server`, protokol, počty **čítaní, zápisov, riadiacich príkazov**, naposledy
  videné. Riadky s riadiacimi príkazmi sú červené, so zápismi jantárové. Filtrujte podľa protokolu alebo zobrazte iba
  zápisy/riadenie. **Zaznamenané príkazy** vypisuje funkcie, ktoré cesta použila, a ako často
  (`write single register (6)` ×1200, `PLC stop (0x29)` ×1). Kliknite na jednu a vytvoríte pre ňu
  [OT pravidlo](#ot-pravidlá), predvyplnené tým protokolom a cieľom.

Nastavte **Úroveň Purdue** (0–5, 3,5 pre DMZ) a **Zóna / bunka** pre zariadenie (Upraviť zariadenie). Zobrazujú sa
na karte OT, v matici a v reportoch, takže môžete zbadať napríklad zariadenie kancelárskej úrovne (L4), ktoré
komunikuje priamo s riadiacou jednotkou (L1).

Vlastný stav switcha nie je OT pravidlo: linka, ktorá spadla, switch, ktorý sa reštartoval, port s chybami prídu ako
oznámenia [zdravia portov](switches.md#zdravie-portov-prevádzka-chyby-a-reštarty-experimentálne-460)
(experimentálne, 4.6.0, vypnuté, kým ich nezapnete pre switch) a v zozname *Vyžaduje pozornosť* na Prehľade; na
switchi nikdy nič nezmenia.

## OT upozornenia

| Pravidlo | Kedy | Skóre |
|---|---|---|
| `ot_new_conversation` | objaví sa cesta klient/server/protokol, ktorá počas učiacej doby neexistovala | 50; +20 zápisy; +25 riadiace príkazy; +10 cieľom je riadiaca jednotka; +10 sám klient je nový (<1 h); −15 iba nadviazanie relácie |
| `ot_control_command` | DENIS **vidí** STOP/START, nahratie programu, reštart alebo príkaz operate (nie každý príkaz sa dá vidieť: prečítajte si *Obmedzenia, ktoré treba poznať*; stop a stiahnutie S7comm-plus sa nikdy nehlásia). Zostavenie spojenia CIP (Forward Open), ktoré robí každý operátorský panel, nie je príkaz (od 4.10.1; starší agent ho ako príkaz hlási, kým sa neaktualizuje). Učením sa nikdy nepotláča | 85 prvýkrát, keď to tento zdroj urobí tomuto cieľu; 45, ak to už urobil; 60 počas učenia; +10 pri priemyselných cieľoch. Opakovania sa držia 10 minút |
| `ot_goose_conflict` | ten istý **riadiaci blok GOOSE** (`gocbRef`) publikujú dve rôzne zdrojové MAC adresy: sfalšovaný alebo zdvojený publikátor. Kópie PRP (jedna adresa) sa nepočítajú; bloky, ktoré obe adresy publikovali počas učenia, sú bežná prevádzka | 60; +15 vymyslená (lokálne spravovaná) adresa; +10 rôzni výrobcovia; +10 novší publikátor je nový (<1 h). Raz za 6 h na zariadenie, zaradené pod novšieho publikátora; confRev a príznak simulácie sú iba dôkazy |
| `ot_internet_exposure` | prevádzka priemyselného protokolu medzi zariadením a adresou **mimo miestnej siete** (od 4.3 aj Unitronics PCOM 20256, Red Lion 789, Niagara Fox TLS 4911, MELSEC 5006 cez TCP a EtherNet/IP I/O 2222 cez UDP) | 90, bez učiacej doby; 35, keď sa obsah prečítal a je to iný protokol (od 4.10.1); raz za 6 h na zariadenie |
| `ot_new_function` | **naučená** cesta (klient, riadiaca jednotka, protokol) použije **funkciu, ktorú nikdy nepoužila**: zápis viacerých registrov Modbus na ceste, ktorá iba čítala, nová služba CIP. Posudzuje sa, až keď lokalita aj cesta sú každá aspoň jednu učiacu dobu staré; riadiace príkazy a stiahnutia majú vlastné pravidlá | 30; +25, keď to isté okno nieslo zápisy alebo riadiace príkazy. Raz na cestu za hodinu |
| `ot_program_upload` | klient **kopíruje program von** z riadiacej jednotky (upload S7comm, upload domény MMS). Nikdy stíšené | 70 prvýkrát, keď to tento klient urobí tejto jednotke; 45, ak to už urobil, alebo počas učenia. Raz na dvojicu za hodinu |
| `ot_concurrent_masters` | **dvaja klienti zapisujú do jedného priemyselného zariadenia do 10 minút**, z toho jeden nie je zavedený zapisovateľ (cesta, ktorá zapisovala už predtým a je aspoň jednu učiacu dobu stará). Nikdy stíšené | 65; +15 s riadiacimi príkazmi. Redundantná dvojica zavedených zapisovateľov nikdy neupozorní. Raz na zariadenie a dvojicu za 6 h |
| `ot_identity_changed` | **vlastná identifikačná odpoveď** zariadenia (EtherNet/IP ListIdentity, MMS Identify, PROFINET I&M0, Modbus 43/14) teraz dáva inú **revíziu firmvéru**, **sériové číslo**, produkt alebo výrobcu. Nikdy stíšené | 65 nová revízia; 75 iné sériové číslo/produkt/výrobca; +10 viac polí. Raz na zariadenie a pole za deň; nie počas učenia |
| `ot_recon` | zariadenie **sa priemyselných zariadení pýta, kto sú** (Modbus 43/17, ListIdentity, Who-Is/Who-Has, MMS Identify, objavovanie OPC UA, čítanie S7 SZL): päť a viac do desiatich minút, alebo prvýkrát vôbec. Objavovatelia z učiacej doby sa naučia s obvyklou veľkosťou prechodu, najviac 256 zariadení za desať minút (4.10.1; predtým 16): zariadenie, ktoré sa bežne pýta viac než toľkých, upozornenie na prechod nevyvolá | 65 prechod; +10 začatý v poslednej hodine; 45 prvá požiadavka. Raz na zariadenie za hodinu |
| `ot_cross_cell` | **zápis alebo riadiaci príkaz medzi dvoma bunkami** registra („Zóna / bunka“), pričom o dvojici nerozhoduje žiadna politika zón. Cesta, ktorá zapisovala celú učiacu dobu, je naučená | 55; +15 riadenie. Raz na dvojicu za 6 h |
| `ot_new_protocol` | priemyselné zariadenie **obsluhuje alebo hovorí protokolom, ktorým nikdy nehovorilo**: nový priemyselný protokol alebo IT služba (SSH, Telnet, web, SMB, RDP, VNC, ...) videná v premávke východ–západ. Učí sa na zariadenie počas učiacej doby | 50; +15 obsluhovanie služby vzdialenej správy. Raz na zariadenie a protokol |
| `ot_remote_access_path` | **RDP, VNC, TeamViewer, AnyDesk alebo RustDesk do riadiacej bunky**: z úrovne Purdue 4+ na úroveň 2 a nižšie (východ–západ), alebo z internetu na úroveň 2 a nižšie alebo na priemyselné zariadenie bez úrovne | 70; 80 z internetu. Raz na cieľ, zdroj a port za 6 h |
| `ot_write_rate` | cesta **zapisuje viac ako päťkrát viac než v svojej najväčšej hodine** za posledných 14 dní (a aspoň 100 za hodinu) | 55; +10 pri dvadsaťnásobku. Raz na cestu za 6 h |
| `ot_offhours_command` | zápis alebo riadiaci príkaz priemyselnému zariadeniu **mimo vyhláseného prevádzkového rozvrhu** lokality (čas lokality). Bez rozvrhu: neaktívne | 60; +15 riadenie. Raz na dvojicu za hodinu |
| `ot_exception_burst` | zariadenie **do desiatich minút odmietne 20 a viac požiadaviek na jednej ceste** (odpovede Modbus s výnimkou), viac ako trojnásobok naučeného maxima cesty | 45; +10 pri 200 a viac. Raz na cestu za hodinu |
| `ot_time_source_changed` (4.4) | priemyselné zariadenie **berie čas zo zdroja, ktorý predtým nepoužívalo**: na jeho požiadavky NTP odpovedá iné zariadenie (východ–západ), server mimo siete (tok NTP, IPv4) alebo riadiaca stanica, ktorá mu posiela synchronizáciu času IEC 104. Prvý zdroj zariadenia po učení sa naučí bez upozornenia | 45; +15 zdroj mimo siete; +10 zariadenie hodnotené ako vysoké alebo kritické. Raz na zariadenie za deň |
| `ot_register_range` (4.4) | **požiadavka Modbus na zápis adresuje registre, do ktorých cesta nikdy nezapisovala**, kým sa učila (počiatočná adresa a počet sa čítajú z požiadavky). Zápis, ktorý sa prekrýva s naučeným rozsahom, je vnútri | 55; +10 o sto a viac registrov ďalej; +10 zapisovateľ nie je inžinierska ani operátorská stanica. Raz na cestu za deň |

*Učenie:* prvých 24 hodín (`--learning-minutes`) sa bežné cesty zaznamenávajú potichu. Skôr než sa spoľahnete na
`ot_new_conversation`, nechajte DENIS bežať počas **reprezentatívneho výrobného obdobia** (vrátane servisných okien,
ak inžinieri nahrávajú programy).

*Učenie v pravidlách 4.3:* `ot_new_function` potrebuje naučené funkcie cesty: lokalita po učiacej dobe a sama cesta
aspoň jednu učiacu dobu stará (cesta, ktorá sa objaví neskôr, sa funkcie učí prvý deň). `ot_concurrent_masters`
nazýva klienta *zavedeným zapisovateľom*, keď jeho cesta zapisovala a je učiacu dobu stará. `ot_identity_changed`
porovnáva s hodnotou, ktorú zariadenie ohlásilo predtým; prvá odpoveď sa naučí. Aktualizácia firmvéru cez
EtherNet/IP (verejný záznam zmeny firmvéru EtherNet/IP ukazuje tisíce zápisov tagov a reset) sa vidí ako reset
pravidlom `ot_control_command` a keď zariadenie znova odpovie na ListIdentity, ako nová revízia pravidlom
`ot_identity_changed`; DENIS nemá pre CIP samostatný názov príkazu „aktualizácia firmvéru“, pretože žiadny záznam
samotnej služby na jej overenie nebol k dispozícii. BACnet DeviceCommunicationControl a ReinitializeDevice sú
riadiace príkazy (umlčia alebo reštartujú riadiacu jednotku) a dostanú sa k `ot_control_command`.

*Učenie v pravidlách balíka 2 z 4.3:* `ot_recon` sa učí, ktoré zariadenia identifikujú iné (SCADA servery,
inventárne nástroje) a koľkých zariadení sa zvyčajne pýtajú; zariadenie, ktoré to začne robiť po učiacej dobe, sa
posúdi hneď. `ot_new_protocol` sa učí protokoly každého priemyselného zariadenia jednu učiacu dobu od chvíle, keď
ho prvýkrát uvidí (priemyselné protokoly z konverzácií, IT služby z premávky východ–západ). `ot_write_rate` a
`ot_exception_burst` sa učia najväčšiu hodinu zápisov a najväčších desať minút odmietnutých požiadaviek každej cesty
za 14 dní a posudzujú cestu, keď ju poznajú učiacu dobu; naučené hodnoty sa ukladajú každých desať minút.
`ot_cross_cell` sa učí zapisovateľov medzi bunkami z učiacej doby. `ot_remote_access_path` a `ot_offhours_command`
sa nič neučia: posudzujú to, čo hovorí register a váš rozvrh.

*Prevádzkový rozvrh (`ot_offhours_command`):* Pravidlá → *Zabudované OT pravidlá* → *OT: príkaz mimo prevádzkových
hodín* → podrobnosti → *Prevádzkový rozvrh*. Vyberte lokalitu, pracovné dni a začiatok a koniec pracovného dňa vo
vlastnom čase lokality (časové pásmo lokality nastavte na stránke Lokality). Nočná zmena sa píše s koncom pred
začiatkom (22:00 až 06:00 začína v dňoch, ktoré zaškrtnete). To isté nastavenie je `ot_schedules` v
`PUT /api/rules`, napríklad
`{"ot_schedules": {"local": {"days": ["mon","tue","wed","thu","fri"], "start": "06:00", "end": "22:00"}}}`
(`local` je vlastná lokalita tohto servera, lokalita agenta je jeho id; `null` rozvrh odstráni).

*Učenie v pravidlách balíka 3 z 4.4:* `ot_time_source_changed` uchováva v základnej línii najviac štyri zdroje času
na zariadenie (odtlačok zariadenia alebo adresy NTP servera, alebo riadiacej stanice IEC 104) a učí sa ich potichu,
kým sa učí lokalita; posudzuje iba zariadenia, ktoré sú priemyselné, a pri NTP medzi zariadeniami iba stranu, ktorú
DENIS berie za klienta (UDP nemá handshake, takže je to odhad z čísel portov). `ot_register_range` uchováva najviac
štyri intervaly registrov na cestu Modbus, ukladané každých desať minút; dekodér číta adresu a počet požiadaviek na
zápis (funkcie 5, 6, 15, 16, 22, 23) a nič ďalšie sa z nich nedrží. Obe pravidlá sú experimentálne: testované na
syntetickej prevádzke a scenároch šumu, nie na dlhej nahrávke závodu. Predvolene sa neodporúčajú: pri povýšení
prídu vypnuté, so značkou *Nové v 4.4.0*, kým ich nezapnete.

*Preťaženie:* žiadne z pravidiel balíka 2 z 4.3 nie je v zozname nikdy stíšených ani nikdy pozastavených. Pri
predvolenom nastavení preťaženia priemyselných pravidiel (*iba upozorniť*) sa nikdy nepozastavia; s rozšíreným
súhlasom možno pravidlo balíka 2, ktoré stále prekračuje svoj rozpočet, pozastaviť ako každé iné nekritické
priemyselné pravidlo.

### Pravidlá 4.4 a údaje, ktoré každé potrebuje

Dve z dvanástich pravidiel 4.4 sú priemyselné (`ot_time_source_changed`, `ot_register_range`, obe experimentálne);
ostatných desať je v [prehľade detekčných pravidiel](detection-rules.md#pravidlá-pridané-vo-44-v-skratke).
Pri povýšení prídu vypnuté. Ani jedno nie je v zozname nikdy stíšených, takže „Toto je normálne“ a tichý profil ich
môžu umlčať; pri predvolenom nastavení preťaženia priemyselných pravidiel (*iba upozorniť*) sa ani jedno
nepozastaví a s rozšíreným súhlasom ich môže istič pozastaviť.

| Pravidlo | Údaje, ktoré potrebuje | Odkiaľ prichádzajú | Keď údaje chýbajú |
|---|---|---|---|
| `ot_time_source_changed` | výmenu NTP (UDP 123) medzi dvoma vašimi zariadeniami, alebo tok NTP z priemyselného zariadenia na vonkajšiu adresu, alebo príkaz synchronizácie času IEC 104 (typ 103) | účtovanie východ–západ alebo zrkadlový port, ktorý nesie prevádzku medzi zariadeniami; analýza prevádzky (`--flows`); dekodér IEC 104 | chýbajúci druh dôkazu sa neposudzuje; pravidlo pre neho mlčí. Prvý zdroj zariadenia sa naučí bez upozornenia |
| `ot_register_range` | počiatočnú adresu a počet registrov požiadaviek na zápis Modbus/TCP (funkcie 5, 6, 15, 16, 22, 23) | priemyselné dekodéry (Nastavenia → Zachytávanie → Sieťové rozhranie → Rozšírené), na zrkadlovom porte alebo tape, ktorý vidí prevádzku Modbus | bez dekodéra sa nič neposudzuje; cesta, ktorá počas učenia lokality nikdy nezapisovala, sa prvý rozsah naučí potichu |

Všetko ostatné z požiadavky ostáva neprečítané (hodnoty sa neuchovávajú).

*Inžinierske pracovné stanice* programy legitímne nahrávajú. Po prvom upozornení má upozornenie pre rovnaký zdroj a
cieľ skóre 45 namiesto 85 a drží sa 10 minút; ak je to u vás rutina, znížte
`--rule-weight ot_control_command=…` alebo ho potvrďte.

<a id="command-watches"></a>
## OT pravidlá

![Zabudované OT pravidlá na stránke Pravidlá, od nadpisu OT dole (vaše vlastné OT pravidlá sú na karte Vaše pravidlá vyššie)](../../docs/img/ot-watches.png)

*Pravidlá → Vaše pravidlá.* OT pravidlo hovorí: **keď tento príkaz dôjde na to zariadenie, povedz mi**. **+ Nové pravidlo → OT pravidlo** (na karte *Vaše pravidlá* alebo navrchu stránky) otvorí dialóg opísaný v [Vlastných pravidlách](detection-rules.md#vaše-vlastné-pravidlá-it-pravidlá-a-ot-pravidlá), so šablónou pre každý bežný prípad a ukážkou, ako často by sa pravidlo spustilo.

| Pole | Význam |
|---|---|
| Názov | Zobrazuje sa v upozornení: `Stop commands to line 1: HMI sent PLC stop (0x29) to PLC Line 1 (s7)`. |
| Protokol | jeden protokol (Modbus, Siemens S7, S7comm-plus, EtherNet/IP, DNP3, BACnet, OPC UA, IEC 104, IEC 61850 MMS / GOOSE / Sampled Values, PROFINET IO / DCP, CODESYS, alebo *ľubovoľný TLS* a zabezpečené varianty) alebo ľubovoľný. |
| Čo | **akákoľvek komunikácia** (aj šifrovaná: pozri nižšie), **ľubovoľný riadiaci príkaz** (stop, štart, nahratie, reštart, operate), **ľubovoľný zápis** (registre, cievky, tagy, nastavené hodnoty) a/alebo **funkcie, ktorých názov obsahuje** slová, ktoré napíšete (`PLC stop`, `write single register`, `0x29`, `restart`). Stačí, keď zodpovedá ktorékoľvek. Formulár ponúka funkcie skutočne videné vo vašej sieti. |
| Ciele | iba keď je prijímajúce zariadenie jedno z týchto: zariadenia, typy zariadení, značky, siete (adresa, ktorú má teraz, IPv4 alebo IPv6), úroveň Purdue, hodnota „Zóna / bunka“ v registri alebo lokalita. Prázdne = ľubovoľné zariadenie. |
| Povolení odosielatelia | nikdy pre týchto odosielateľov (rovnaké voľby ako Ciele): napríklad vaša **inžinierska stanica**. |
| Skóre / odstup | skóre, ktoré upozornenie dostane (1-100; vyvolá sa aj pod globálnym minimom, lebo ste o to požiadali), a najviac jedno upozornenie na odosielateľa, cieľ a protokol za toľkoto minút. |

Začnite z hotového („Siemens S7: zastavenie CPU“, „Modbus: ľubovoľný zápis“, „DNP3: reštart“, „BACnet:
reinicializovať zariadenie“, „IEC 61850: operate alebo select (spínanie)“, „OPC UA: akýkoľvek zápis alebo volanie
metódy“, „PROFINET: zariadenie premenované, s novou adresou alebo vrátené na výrobné nastavenia (DCP)“…) a upravte
ho. Keďže volania metód OPC UA sa počítajú ako zápisy, „ľubovoľný zápis“ ich pokrýva tiež; volanie metódy môže robiť
čokoľvek od „spusti linku“ po „vráť zoznam“, takže DENIS ho nenazýva riadiacim príkazom a správca, ktorý vie, na
ktorých metódach záleží, použije OT pravidlo. OT pravidlá fungujú aj počas učiacej doby. Sú na rovnakej úrovni ako
zabudované pravidlá: *váha* `ot_command_watch` ich všetky škáluje alebo vypne a ich upozornenia nesú rovnaké rady a
idú do rovnakých kanálov. OT pravidlo zodpovedá tomu, čo DENIS dekóduje z linky (pozri *Čo rozpoznáva*);
**akákoľvek komunikácia** nepotrebuje dekódovanie obsahu (ďalšia sekcia), ale stále potrebuje správu, ktorú DENIS
vie orámovať (segment, z ktorého sa nedá nič rozumné, nevytvorí nič).

## Šifrovaná prevádzka: kto s kým komunikuje je stále vidno

Keď je protokol šifrovaný (OPC UA cez TLS, Modbus/TCP Security, IEC 104 alebo DNP3 cez TLS, MQTT cez TLS, alebo
obyčajné TLS na webový či správcovský port riadiacej jednotky), DENIS nevie prečítať, čo sa hovorí, ale hlavičky sú
v otvorenej podobe a pre bezpečnosť OT to často stačí: **zariadenie, ktoré by nikdy nemalo komunikovať s klientom a
komunikuje, je problém, nech hovorí čokoľvek.**

DENIS vidí medzi dvoma miestnymi zariadeniami bez čítania akéhokoľvek obsahu:

* **že komunikujú**, na ktorom porte, ktorým smerom (kto otvoril reláciu), koľko paketov a bajtov a kedy;
* **protokol**, keď ho port zabezpečený TLS pomenúva: `opcua-tls` (4843), `modbus-tls` (802), `iec104-tls` (19998),
  `dnp3-tls` (19999), `mqtt-tls` (8883), alebo obyčajné `tls` na akomkoľvek inom porte;
* z **TLS handshaku**: verziu protokolu (1.0 až 1.3: riadiaca jednotka ešte na TLS 1.0 stojí za vedomie) a **názov
  servera**, o ktorý klient žiadal (SNI). Objavujú sa v stĺpci *Zaznamenané príkazy* na karte OT, napríklad
  `TLS 1.3 handshake (server name plc1.plant.local)`.

### Čo ktorý druh ochrany naozaj skrýva

* **OPC UA (`opc.tcp`, port 4840).** Rozhoduje *režim* zabezpečenia. Pri **None** sú služby čitateľné. Pri **Sign**
  sú správy podpísané, ale **nešifrované**, takže ich DENIS číta presne ako pri None (Sign nie je „šifrovaný“). Pri
  **Sign & Encrypt** DENIS vidí spojenie, bezpečnostnú politiku (uvedenú v správe otvárajúcej kanál, napríklad
  `Basic256Sha256`), veľkosti a počty správ, ale **nie to, či správa číta alebo zapisuje**: tieto správy sa uvádzajú
  ako `encrypted or unrecognised message` a nepočítajú sa ako ani jedno. DENIS nazve správu čítaním alebo zápisom iba,
  keď sa aj celá hlavička požiadavky za ňou parsuje s hodnovernými hodnotami, takže šifrované bajty sa nikdy
  nezamenia za zápis. Cez TLS (port 4843) sú viditeľné iba verzia TLS a názov servera, ako vyššie.
* **S7comm-plus.** Starší firmvér S7-1200/1500 a verzie TIA Portal pred V17 používajú ochranu integrity, ktorá
  **nie je** šifrovaním: čítania a zápisy sú viditeľné. So „secure PG/HMI communication“ (TIA Portal V17 a novší) sa
  relácia po nadviazaní prepne na TLS: DENIS ukáže, kto s ktorým PLC komunikuje (`s7plus-tls`), a verziu TLS,
  **nie to, čo sa hovorí**.
* **IEC 61850 MMS** cez TLS (port 3782, IEC 62351-4) sa zobrazuje ako `mms-tls`: cesta, nie obsah. GOOSE a Sampled
  Values so zabezpečením IEC 62351-6 sa stále rozpoznávajú ako publikátori; ich autentifikačné údaje sa
  nekontrolujú.
* **CODESYS** V3 má šifrovaný variant; DENIS vie rozpoznať, že kanál je CODESYS a (keď je) šifrovaný, nič viac.

Tieto cesty napájajú rovnaké pravidlá ako dekódované: `ot_new_conversation` upozorní, keď sa objaví cesta, ktorá
nikdy neexistovala (s dôvodom „obsah je šifrovaný: DENIS vidí, kto s kým komunikuje, nie čo sa hovorí“, a bez
zrážky za „iba prevádzku nadviazania“), a **matica OT** ich uvádza. TLS medzi dvoma obyčajnými strojmi (dvoma
kancelárskymi PC) sa **nezaznamenáva**: iba cesty, ktoré sa týkajú priemyselného zariadenia alebo známeho
priemyselného portu. Obyčajné TLS na porte, ktorý nepoužíva žiadny priemyselný protokol (povedzme 8443), sa počíta
ako priemyselná konverzácia iba, keď má jedno z dvoch zariadení vlastný priemyselný dôkaz (dekódovaný priemyselný
protokol alebo priemyselný typ zariadenia; meno výrobcu nestačí), a potom sa zobrazuje ako *TLS (nerozpoznané ako
priemyselné)*. Cesta nikdy sama neoznačí zariadenie ako priemyselné.

### Zoznam povolených: iba tieto zariadenia s ním smú komunikovať

Najsilnejšie pravidlo pre šifrované OT nie je o obsahu, ale o tom, **kto**. Pridajte OT pravidlo (*Pravidlá* →
*Nové OT pravidlo*, alebo začnite z **Iba tieto zariadenia s ním smú komunikovať**), zaškrtnite **akákoľvek
komunikácia**, nastavte **ciele** na riadiacu jednotku a **povolených odosielateľov** na zariadenia, ktoré s ňou
majú komunikovať (HMI, inžinierska pracovná stanica). Akékoľvek iné zariadenie, ktoré s tou jednotkou komunikuje,
ľubovoľným protokolom, šifrovane či nie, vyvolá upozornenie `ot_command_watch` s názvom pravidla, odosielateľom,
cieľom a „komunikácia“ alebo „šifrovaná komunikácia“. Spúšťa sa od prvej minúty, kým sa všetko ostatné ešte učí.
Uveďte protokol (napríklad *OPC UA (TLS)*), ak ho chcete zúžiť, alebo nechajte *ľubovoľný protokol*.

Potrebuje to, aby zrkadlový port niesol prevádzku medzi zariadeniami (rovnaká požiadavka ako pri všetkom v režime
OT).

## Vyskúšanie bez závodu

* **`denis replay capture.pcap`** prevedie ľubovoľný ethernetový záznam paketov rovnakými dekodérmi, inventárom a
  pravidlami pre priemyselné konverzácie, aké používa živý kolektor, a vypíše zariadenia, konverzácie (s použitými
  funkciami) a upozornenia. Pravidlá pre inú prevádzku (spojenia do internetu, skeny) sa na súbor nepoužijú, takže
  prázdny zoznam upozornení o tej prevádzke nič nehovorí. Odrezaný alebo poškodený súbor sa prečíta až po to miesto a
  výstup to povie. Nič sa neukladá. `--subnet` zužuje, čo sa počíta ako miestne; `--learning-secs` nastavuje, ako dlho
  sa nové cesty prijímajú potichu (predvolene 0, takže každá nová cesta upozorní).
* **Kontrola vzoriek** (skript vlastnej testovacej sady projektu, nie je súčasťou vydaného balíka) stiahne skutočné
  záznamy z verejných zbierok [ICS-pcap](https://github.com/automayt/ICS-pcap) a ITI ICS-Security-Tools (Modbus,
  Siemens S7 a S7comm-plus, IEC 61850 MMS a GOOSE, PROFINET, IEC 104, BACnet, zmena firmvéru EtherNet/IP…) a
  skontroluje, že DENIS nájde, o čom je známe, že každý obsahuje, a urobí záznam šifrovanej prevádzky zo skutočných
  handshakov OpenSSL. Kontroluje aj OPC UA na prevádzke open-source stacku `asyncua` (po jednej relácii v režimoch
  None, Sign a Sign & Encrypt, s čítaním, zápisom a volaním metódy; keď `asyncua` nie je nainštalované, preskočí sa s
  oznámením). Beží pred každým vydaním. Rovnaký účinok dosiahnete cez `denis replay` na ľubovoľnom zázname, ktorý
  máte.
* Na *živý* testovací stôl existujú open-source simulátory (napríklad Conpot, ICS honeypot, ktorý hovorí Modbus, S7
  a BACnet, a OpenPLC, softvérové PLC so servermi Modbus, DNP3 a EtherNet/IP); spustite jeden vo virtuálnom stroji,
  DENIS dajte na zrkadlo jeho virtuálneho switcha a nasmerujte naň klienta. DENIS sa tu proti nim nespúšťal;
  záznamy vyššie sú to, na čom sa overoval.

## Obmedzenia, ktoré treba poznať

* Dekódovanie je **zámerne plytké**: stačí na to, aby povedalo *aký protokol, kto je server, je to čítanie, zápis alebo zmena stavu*, a pri Modbuse, ktorých registrov sa zápis týka. Tagy ani hodnoty nedekóduje, takže nevie
  povedať, *čo* sa zapísalo.
* **Chýbajúce upozornenie nie je dôkaz, že sa príkaz neposlal.** DENIS dekóduje **po TCP segmentoch**, s malou,
  ohraničenou pomocou pre správy, ktoré sa do jedného segmentu nezmestia; prúdy TCP **neskladá**. Čo presne je
  pokryté:
  * **Viac správ v jednom segmente** (Modbus/TCP, S7comm a ostatné protokoly ISO-on-TCP, EtherNet/IP, DNP3, IEC 104,
    OPC UA, MQTT): prečíta sa každá úplná správa, najviac 4 096 na segment, a segment sa hlási ako najsilnejšia správa v
    ňom (riadenie, potom zápis, potom čítanie). Neškodná správa pred príkazom ho neskryje.
  * **Jedna správa rozdelená cez dva a viac segmentov**: drží sa jedna neúplná správa na smer spojenia (najviac 4 KB,
    najviac 30 s, v najviac 1 024 spojeniach, vyhadzuje sa najdlhšie nepoužité) a dokončí ju **ďalší segment v
    poradí**. Príkaz rozrezaný na ktoromkoľvek bajte, vrátane hlavičky, je videný. Čokoľvek mimo poradia, s medzerou,
    prekrytím alebo po časovom limite zahodí držané a spočíta sa (`reassembly gap`): DENIS segmenty nikdy
    nepreusporadúva. Tieto počítadlá sú na `/metrics` (`denis_ot_stream_*`, `denis_ot_conversations_dropped_total`) a
    Stav varuje, keď sa stavy spojení museli zabudnúť, segment obsahoval viac správ, než sa číta, alebo sa stratilo
    tisíc pokračovaní. Správa dlhšia než 4 KB sa neklasifikuje (OPC UA áno, z prvého 1 KB); bajty za ňou sa
    preskočia, aby sa našla ďalšia správa.
  * Zachytávanie, ktoré začne **uprostred prúdu**, zachytí prúd na prvom segmente, ktorý začína platnou hlavičkou.
  * **Presný duplikát** segmentu (opätovný prenos alebo zdvojená kópia zo SPAN) sa nepočíta dvakrát.
  * **Správa poslaná v kusoch COTP** (dátové TPDU ISO-on-TCP s nenastaveným bitom konca prenosu: veľká správa S7comm
    alebo MMS) sa poskladá z kusov, v poradí, do 4 KB, a dekóduje sa, keď príde posledný. Správa, ktorá 4 KB
    prerastie, sa zahodí spolu so zvyšnými kusmi (počíta sa ako príliš dlhá na prečítanie).
  * **Správa DNP3 cez niekoľko linkových rámcov** (transport FIR až FIN) sa poskladá rovnako: funkčný kód sa číta zo
    spojených aplikačných dát, takže príkaz, ktorého funkčný kód sedí v druhom rámci, alebo za prvým rámcom s iba
    transportným bajtom, sa stále vidí a pokračovacie rámce sa nepočítajú ako samostatné správy. Rámce mimo
    transportného poradia sa čítajú starým spôsobom (ako „continuation fragment“).
  * **Viac rámcov DNP3 v jednom UDP datagrame** sa prečítajú všetky (hlási sa najsilnejší). Ostatné protokoly UDP
    nesú presne jednu správu na datagram a číta sa iba tá.
  * **Správa rozrezaná IP fragmentáciou** (od 4.1.2) sa poskladá, IPv4 aj IPv6, v ľubovoľnom poradí fragmentov, keď
    datagram ide na priemyselný port alebo z neho prichádza (porty v tabuľke vyššie); ostatná prevádzka sa nikdy
    neskladá a nefragmentované pakety idú rovnakou cestou ako predtým. Tvrdé limity na zachytávacie vlákno: najviac 64
    datagramov skladaných naraz a 16 na zdrojovú adresu (nad to sa zahodí najstarší), 1 MB bufferov spolu a 256 KB na
    zdrojovú IP adresu (od 4.1.3; zdroj nad svojím podielom vytlačí najprv vlastné najstaršie datagramy), 64
    fragmentov a 65 535 bajtov na datagram a 5 sekúnd od prvého fragmentu po posledný. **Fragmenty, ktoré prepisujú už
    prijaté bajty inými bajtmi** (úniky overlap a teardrop), alebo dva rôzne konce jedného datagramu zahodia celý
    datagram a jeho zvyšné fragmenty sa ignorujú: DENIS nikdy neháda, ktorej kópii zariadenie uverí. Presné opakovanie
    fragmentu sa prijíma. **Drobné fragmenty** sa odmietajú: prvý fragment bez celej hlavičky TCP alebo UDP, alebo
    fragment iný než posledný s menej než 48 bajtmi. Keď dôjde miesto, datagramy, ktorých prvý fragment neprišiel, idú
    pred priemyselným, a iná prevádzka priemyselný nikdy nevytlačí. Od 4.1.3: zložený datagram **UDP** sa číta iba po
    dĺžku v poli UDP, ako ho číta prijímajúce zariadenie (bajty za ňou sa ignorujú; dĺžka UDP pod 8 alebo za
    datagramom ho zahodí, `malformed`). **Kontrolný súčet** TCP alebo UDP zloženého datagramu sa kontroluje cez
    pseudohlavičku IPv4 alebo IPv6; nesprávny dekódovanie **nezastaví** (zariadenie, ktorého stack súčty neoveruje,
    taký príkaz vykoná), počíta sa (`denis_ot_checksum_mismatch_total{reassembled="true"}`) a zobrazí v upozornení
    Stavu. **Ten istý datagram videný dvakrát** (rovnaké adresy, protokol, IP identifikácia a bajty do 5 sekúnd) pod
    inou zdrojovou MAC, ako ho doručí zrkadlo, ktoré vidí obe strany smerovača, sa dekóduje raz
    (`denis_ot_fragments_duplicate_total`); presné opakovanie pod rovnakou zdrojovou MAC sa dekóduje znova. Počítadlá
    sú na `/metrics` (`denis_ot_fragments_reassembled_total`,
    `denis_ot_fragments_dropped_total{reason="timeout|limit|overlap|oversize|tiny|malformed|truncated"}`) a počítajú
    iba datagramy, ktorých porty sú priemyselné; Stav varuje pri prvom prekrývajúcom sa, drobnom, priveľkom alebo
    vytlačenom datagrame, pri prvom s nesprávnym kontrolným súčtom alebo po sto neúplných. Známe obmedzenia: podiel
    pamäte je na zdrojovú IP adresu, takže odosielateľ s mnohými miestnymi adresami dostane veľa podielov, a za
    limitom 1 MB sa vytlačí najstarší otvorený datagram ktoréhokoľvek zdroja (počíta sa `limit` a varuje sa); kópia
    datagramu z inej MAC sa nedá odlíšiť od kópie od smerovača (počíta sa ako duplikát, nedekóduje).
  * **Nepokryté**: fragmentácia vnútri protokolu nad týmito vrstvami (viacchunkové správy S7comm-plus a OPC UA sa
    klasifikujú z prvého chunku); HART-IP a CODESYS (iba pomenované); čokoľvek šifrované. Zariadenie v sieti bunky
    môže ktorýkoľvek z týchto použiť zámerne a zachytávacia karta s GRO/LRO rámce spája sama. **Vypnite GRO/LRO na
    zachytávacom rozhraní**: pozri
    [Nasadenie, receive offload](deployment.md#receive-offload-grolro-na-záznamovom-rozhraní), ako na to, ako to
    zachovať po reštarte a o upozornení Stavu, ktoré povie, keď je stále zapnutý.
  * **Žiadny kontrolný súčet, CRC ani kontrola platnosti TCP dekódovanie nezastaví**, takže sfalšovaný alebo
    poškodený rámec sa číta ako skutočný (sfalšovaný rámec môže spustiť 10-minútový odstup opakovania
    `ot_control_command`). Kontrolné súčty TCP/UDP sa iba počítajú (`denis_ot_checksum_mismatch_total`,
    `reassembled="false"` pre nefragmentované pakety, ktorých súčet môže offload a spájanie pri príjme na
    zachytávajúcom hostiteľovi nechať nedokončený; `"true"` pre zložené).
  * Šifrované alebo nepriehľadné kanály (TLS, Sign & Encrypt, S7comm-plus s TLS) ukazujú iba spojenie, nikdy
    príkazy.
  * Počty sú „videné správy“, nie súčty. S7comm-plus a MMS prijímajú aj segment, ktorý začína bez obvyklej hlavičky
    ISO-on-TCP (pokračovanie COTP bez hlavičky); klasický S7comm túto toleranciu **nedostáva** (samotnú hlavičku
    TPKT s ostatkom v ďalšom segmente rieši držanie vyššie).
* Čítania, zápisy a volania metód OPC UA sa dekódujú iba, keď je kanál None alebo Sign; pri Sign & Encrypt nie sú
  viditeľné (pozri *Šifrovaná prevádzka*). Správa, ktorá sa rozprestiera cez viac chunkov, sa počíta ako jeden
  „message chunk“. OPC UA PubSub, mapovania HTTPS a WebSocket a OPC Classic (DCOM) sa nedekódujú. Pri Reverse Connect
  (server volá klienta) sa smer berie z typu správy.
* S7comm-plus sa odlišuje od klasického S7comm, ale zastavenie/štart CPU a nahratie programu sa nehlásia ako riadiace
  príkazy a relácie chránené TLS sa zobrazujú iba ako cesty. Siemens nezverejňuje špecifikáciu, takže dekodér hlási
  iba to, čo overil na nahrávkach, a inak hovorí „unrecognised“.
* IEC 61850 GOOSE a Sampled Values: iba publikátori a ich riadiace bloky a iba, keď zrkadlo nesie staničnú zbernicu
  (GOOSE) alebo procesnú zbernicu (Sampled Values): pozri *Prevádzka vrstvy 2*. DENIS nesleduje stavové ani poradové
  čísla, takže nezisťuje prehrané GOOSE; hlási však ten istý riadiaci blok publikovaný z dvoch zdrojových adries
  (`ot_goose_conflict`). R-GOOSE / R-SV (cez UDP) a rámce s HSR tagom sa nedekódujú.
* PROFINET: dekóduje sa správa spojení, čítania a zápisy záznamov, DCP Set a identita I&M. Cyklické údaje v reálnom
  čase a alarmy sa **nehlásia** (nepridali by nič, čo nadviazanie spojenia už nepovie).
* CODESYS sa iba identifikuje (pozri *Čo rozpoznáva*).
* Šifrované priemyselné protokoly (OPC UA so Sign & Encrypt, S7comm-plus s TLS, čokoľvek v TLS) sa zobrazujú ako
  **cesty** (kto s kým, koľko, verzia TLS a názov servera), nikdy ako príkazy: pozri *Šifrovaná prevádzka*.
  Šifrové sady, certifikáty a časové vzory prevádzky sa neanalyzujú.
* Po aktualizácii, ktorá naučí DENIS dekódovať viac z protokolu (napríklad čítania a zápisy OPC UA alebo
  S7comm-plus), sa novo objavené cesty jednu učiacu dobu učia potichu, takže samotná aktualizácia upozornenia
  nevyvolá. Riadiace príkazy sa tým nikdy nezdržujú. Po povýšení vzdialeného kolektora platí to isté pre cesty,
  ktoré nanovo hlási.
* IPv4 a (s `--ipv6`) IPv6; vrstva reálneho času PROFINET a EtherCAT sa neanalyzujú.
* Čo na zrkadlovom porte nie je viditeľné, sa nevidí. Overte, že port skutočne nesie prevádzku, na ktorej vám záleží
  (karta **OT** by do niekoľkých minút mala ukázať očakávané riadiace jednotky).
* DENIS je **monitorovací** nástroj. Riadiacim jednotkám nikdy neposiela príkazy a predvolene sám nikdy nič
  neblokuje (správca z neho môže voliteľne vypnúť port switcha; pozri [Vypnutie portu](switches.md#vypnutie-portu);
  automatické vynucovanie je samostatný, experimentálny, predvolene vypnutý prepínač, pozri
  [Vynucovanie](enforcement.md)).

## Import SCL (inžiniersky súbor IEC 61850)

Rozvodňu IEC 61850 opisuje **súbor SCL** z inžinierskeho nástroja (SCD pre celú stanicu, alebo CID, ICD či IID pre
jedno IED). Menuje každé IED, kde každé sedí v sieti a ktoré riadiace bloky GOOSE, Sampled Values a reportov má podľa
projektu publikovať. DENIS ho vie importovať a použiť ako **kontext**: ukáže, ktoré videné zariadenia sú v súbore a
ktoré nie a ktoré projektované IED nevidel. Zo súboru upozornenie **nevyvolá** a nič neblokuje. (Pravidlo so
zoznamom povolených postavené na ňom, „GOOSE zo zdroja, ktorý nie je v súbore“, je možný neskorší krok.)

**Import.** Na karte **OT** pod *Inžiniersky súbor (IEC 61850 SCL)* vyberte súbor a stlačte *Importovať súbor SCL*.
Importovať alebo odstraňovať smie iba správca. Každá lokalita (miestna konzola a lokalita každého vzdialeného
kolektora) má vlastný import a opätovný import **nahradí** predchádzajúci tej lokality. *Odstrániť import* ho
odstráni. Každý import a odstránenie sa zapíše do auditného záznamu s tým, kto to urobil, SHA-256 súboru a počtami,
nikdy s obsahom súboru. Samotný súbor sa neukladá: iba získaný kontext.

**Čo sa číta.**

| Zo súboru | Použitie |
|---|---|
| každé IED: meno, typ, výrobca, verzia konfigurácie | zoznam projektovaných IED; zobrazuje sa v riadku a paneli zariadenia ako *Projektované v SCL* |
| adresa IED v sekcii `Communication` (IP, podsieť, brána a jeho MAC, keď ju súbor uvádza) | priradenie IED k objavenému zariadeniu |
| každý riadiaci blok GOOSE: meno, dataset, `confRev`, GOOSE id a adresa `GSE` (multicast MAC, APPID, VLAN id a priorita) | určenie, či je pozorovaný publikátor projektovaný; referencia riadiaceho bloku sa skladá tak, ako ju nesie linka (`<IED name><LDevice inst>/LLN0$GO$<name>`, alebo `ldName` logického zariadenia) |
| každý riadiaci blok Sampled Values: meno, `smvID`, dataset, `confRev`, vzorkovacia frekvencia a adresa `SMV` | to isté pre prúdy Sampled Values |
| riadiace bloky reportov a či prístupový bod má `Server` | počet blokov reportov a ktoré IED sú servery MMS |

**Čo sa nikdy nečíta ani neuchováva.** Hodnoty akéhokoľvek druhu (`Val`, teda žiadne nastavenie, žiadaná hodnota ani
hodnota dátového atribútu), šablóny dátových typov, členovia datasetov, sekcia rozvodne a čokoľvek zo súkromného
rozšírenia výrobcu. Tieto časti súboru sa iba skontrolujú na správnu formu a zahodia.

**Čo karta OT ukazuje po importe.**

* Zoznam projektovaných IED s objaveným zariadením, ku ktorému bolo každé priradené (podľa IP adresy, alebo podľa
  MAC, keď súbor uvádza vlastnú MAC IED). Priradené zariadenie v tabuľke OT zariadení aj v paneli podrobností tiež
  ukazuje *Projektované v SCL: meno IED, výrobca, riadiace bloky*.
* **Pozorovaní publikátori a servery: v SCL alebo nie.** Jeden riadok na zariadenie a protokol (GOOSE, Sampled Values,
  MMS server): *v SCL*, *čiastočne v SCL* (niektoré videné riadiace bloky sú projektované, niektoré nie) alebo *nie
  je v SCL*. Publikátor GOOSE alebo Sampled Values sa posudzuje podľa riadiaceho bloku, ktorý publikuje (`gocbRef`
  alebo `svID` videné na linke), takže zariadenie, ktoré publikuje blok, čo súbor nemá, *nie je v SCL*, aj keď jeho
  adresa zodpovedá IED. Podrobnosti povedia aj, keď sa APPID bloku alebo jeho revízia konfigurácie líši od súboru
  (zmenená revízia znamená, že publikátor bol od vytvorenia súboru prekonfigurovaný). Server MMS sa posudzuje podľa
  adresy.
* **Očakávané v SCL, ale nevidené**: IED, ktoré má súbor publikovať alebo obsluhovať niečo, čo DENIS v tejto lokalite
  nevidel, s tým, čo chýbalo a či je zariadenie s tou adresou vôbec v sieti.

**Obmedzenia, ktoré treba poznať.**

* Je to súbor, ktorý poskytujete, nie niečo, čo DENIS overuje. Ak je súbor zastaraný, zariadenia budú správne vyzerať
  ako „nie je v SCL“. Zariadenie uvedené ako *nie je v SCL* je otázka, ktorú treba položiť, nie zistenie.
* Sampled Values sa dekódujú iba, keď je to zapnuté (Nastavenia, Zachytávanie, Sieťové rozhranie, Rozšírené), a
  zrkadlový port musí niesť segment: IED uvedené ako nevidené môže byť jednoducho v segmente, ktorý zrkadlo
  nepokrýva.
* Multicastová adresa v prvku `GSE` alebo `SMV` je *cieľová*. DENIS cieľ rámca nezaznamenáva, takže projektovaná MAC
  sa uloží a zobrazí pre informáciu, ale publikátor sa priraďuje podľa referencie riadiaceho bloku a vlastnej adresy,
  nie podľa multicastovej MAC.
* Čítač je zámerne prísny: iba UTF-8, najviac 5 MB, súbor s `DOCTYPE` alebo akoukoľvek deklaráciou entity sa odmietne
  (tým sa uzavrú útoky externými entitami a „billion laughs“), rovnako súbory vnorené hlbšie než 64 úrovní, s viac
  než 400 000 prvkami, viac než 64 atribútmi na jednom prvku, viac než 1 000 IED alebo viac než 4 000 riadiacimi
  blokmi jedného druhu. Súbor musí byť v mennom priestore IEC 61850 SCL (`http://www.iec.ch/61850/2003/SCL`). Prvky z
  iných menných priestorov (rozšírenia výrobcov) sa preskočia. Odmietnutý súbor nič nezmení a zobrazí sa dôvod.
* Čo bolo overené: parser na malých ručne napísaných súboroch, ktoré sledujú štruktúru verejnej schémy
  IEC 61850-6, a tvar referencie riadiaceho bloku GOOSE na nahrávkach GOOSE, ktoré sekcia OT už používa. Na
  skutočných súboroch SCD z každého inžinierskeho nástroja vyskúšaný **nebol**; súbor, ktorý DENIS číta inak než váš
  nástroj, sa oplatí nahlásiť. Poznámky, ktoré DENIS o súbore vypíše (duplikáty, adresa, ktorá nie je adresa, adresa
  pre riadiaci blok, ktorý IED nemá), sa zobrazujú pod importom.

<!-- source-sha256: df92a41289c13ec91dff521ce06ff5041fcbb7ac7c372cb3c41df57cb45f6ae7 -->
