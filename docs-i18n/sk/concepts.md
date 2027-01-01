# Základné pojmy

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/concepts.md).*

## Ako sa zariadenia nachádzajú

| Technika | Druh | Čo prináša |
|---|---|---|
| ARP (požiadavky, odpovede, sweep) | pasívne + aktívne | dvojicu MAC ↔ IP, chrbtovú kosť zoznamu zariadení |
| DHCP | pasívne | vlastný názov zariadenia (hostname), vendor class („MSFT 5.0“, „android-dhcp“) a zoznam volieb, ktoré si jeho DHCP klient vyžaduje, čo identifikuje klientsky softvér (Windows, macOS, iOS, Android, Linux), aj keď má zariadenie súkromnú MAC a žiadny názov |
| mDNS / SSDP | pasívne | názvy, služby (tlačiareň, AirPlay, Chromecast), reťazce s modelom; pri zapnutom IPv6 sa čítajú aj cez IPv6 |
| DHCPv6 (len IPv6, voliteľné) | pasívne | názov zariadenia (FQDN klienta), vendor class, voľby, ktoré si vyžaduje, a identifikátor klienta; DENIS len počúva |
| LLDP / CDP / PROFINET DCP | pasívne | switche, prístupové body a priemyselné zariadenia, ktoré sa ohlasujú |
| TCP handshake, odpovede na ping | pasívne + aktívne | rodinu operačného systému (TTL, veľkosť okna, poradie volieb) |
| Priemyselné protokoly | pasívne | ktoré zariadenia sú PLC/HMI a kto s kým komunikuje ([Sprievodca OT](ot-guide.md)) |
| Sken portov (81 bežných portov) | aktívne | otvorené služby |

Výrobca pochádza z registra IEEE zakompilovaného do programu (funguje offline). Telefóny a notebooky,
ktoré používajú **súkromnú/náhodnú MAC adresu**, nemajú výrobcu; DENIS ich označuje *(súkromná MAC)*.

Každý odhad typu zariadenia a OS je súbor vážených pravidiel a stránka zariadenia vypisuje tie, ktoré zapôsobili,
pod **Prečo tento odhad**. Ak sa DENIS mýli, opravte to (Upraviť zariadenie → Typ zariadenia); vaša hodnota platí všade.

## Viditeľnosť: čo sa dá vidieť odkiaľ

Sieťový switch posiela každému počítaču len prevádzku adresovanú jemu a k tomu broadcasty. Preto:

* **Objavovanie** funguje z ktoréhokoľvek počítača v segmente siete (broadcast/multicast vidia všetci).
* **Analýza prevádzky** (`--flows`: kto komunikuje s internetom, koľko, na ktorých portoch; priemyselné
  konverzácie) vidí len prevádzku, ktorá *prechádza rozhraním, na ktorom DENIS počúva*. Aby ste videli celú sieť,
  umiestnite kolektor tam, kde prevádzka je:
  * na samotnom **routeri/firewalle**, alebo
  * na **zrkadlovom porte (SPAN)** či sieťovom odbočovači (TAP) switcha, alebo
  * jeden kolektor na segment.
* Na bežnom serveri na bežnom porte `--flows` vidí len prevádzku toho servera.
* **`--mirror-iface`** (opakovateľné) umožňuje jednej inštancii robiť oboje naraz: `--iface` naďalej
  objavuje presne ako vyššie a ľubovoľný počet ďalších rozhraní len na zachytávanie (každé zapojené do
  zrkadlového portu SPAN, povedzme jeden na VLAN) sa dekóduje do tej istej evidencie tokov; netreba samostatný
  proces `denis` pre každú VLAN. Zrkadlo na *inej* podsieti/VLAN než `--iface` potrebuje aj
  **`--mirror-subnet`**, ktorým sa tento rozsah pomenuje (port SPAN zvyčajne nemá vlastnú adresu, podľa ktorej
  by sa dal zistiť); bez neho je prevádzka tejto VLAN neviditeľná: nerozpozná sa ako miestna, takže sa z nej nič
  nedekóduje a žiadna chyba sa nehlási. Pozri
  [Nasadenie](deployment.md#jedno-alebo-viac-zrkadlových-rozhraní-pre-prehľad-tokov-celej-siete).
* **Východo-západná prevádzka** (prevádzka medzi dvoma vašimi zariadeniami: notebook a súborový server, HMI a PLC) sa
  **predvolene nezaznamenáva**, ani s `--flows`: ukazuje vnútorné správanie, ktoré DENIS inak nikdy nevidí. Zapnite ju
  pre kolektor v Nastavenia → Zachytávanie → Sieťové rozhranie (platí hneď), alebo cez `--east-west` na vzdialenom
  agentovi. Potom sa uchováva ako *hrany vzťahov*: kto s kým komunikoval, ktorým protokolom a portom, prvé a posledné
  videnie a či bolo vidieť, že klient otvoril TCP spojenie (`initiator: syn`), alebo sa to len odhadlo z čísel portov
  (`ports`). Obmedzené na každom kroku (20 000 dvojíc zariadení na 10-sekundové okno zachytávania, 256 hrán na
  zariadenie pre partnerské zariadenia a 256 pre vonkajšie adresy, všeobecná doba uchovávania); čo ktorý limit
  odrezal, je na stránke Stav. Aj po dosiahnutí limitu okna má každé ďalšie zariadenie ešte trochu miesta (asi 60
  dvojíc), takže jedno zariadenie, ktoré okno zaplní, neskryje ostatné (4.10.1; rovnako pri spojeniach do internetu,
  vyhľadávaniach mien a spojeniach z internetu). Pravidlá, ktoré ju používajú: `lan_scan`, `admin_into_critical` a
  `segmentation_violation` ([Detekčné pravidlá](detection-rules.md)). Keď je vypnutá,
  nezaznamenáva sa medzi dvoma vašimi zariadeniami nič okrem priemyselných konverzácií, ktoré DENIS už dekóduje; pozri
  [Vzťahy](#vzťahy-a-časť-preskúmať) nižšie.
* **Pasívne DNS** (tiež voliteľné, predvolene vypnuté) číta odpovede DNS, ktoré prechádzajú tým istým rozhraním, a
  pamätá si, ktorý názov ktoré zariadenie vyhľadalo, ale len vyhľadávania, ktoré cez rozhranie naozaj prejdú: zrkadlo na strane
  LAN (alebo DENIS bežiaci priamo na resolveri) vidí vlastné vyhľadávania každého zariadenia, zrkadlo na uplinku do
  WAN pripíše všetky názvy routeru, bežný port switcha nevidí nič a šifrované DNS
  (DoH, DoT) sa nevidí nikdy. Pozri [Pasívne DNS](passive-dns.md).

Dajte **jeden kolektor na segment siete**. Dva kolektory v tom istom segmente (napríklad vlastné zachytávanie
hlavného servera a agent v tej istej LAN) hlásia každé zariadenie dvakrát, raz za každú lokalitu: identita zariadenia je
zámerne `(site, MAC)`. Ak sa to stane, správca môže povedať, že agent sleduje tú istú sieť ako miestne
zachytávanie (*Lokality* → *Rovnaká sieť ako…*), a potom zlúčiť kópie, ktoré už nahlásil, do miestnych zariadení; pozri
[Riešenie problémov](troubleshooting.md).

## IPv6 (voliteľné)

IPv6 je **predvolene vypnutý**; inštalácia len s IPv4 sa tým nemení. Zapnete ho cez `--ipv6` pri `denis run` alebo
`denis agent` (len prepínač príkazového riadka: v konzole preň prepínač nie je) a pridáte `--ipv6-subnet <prefix>`
(opakovateľné), aby ste povedali, ktoré prefixy IPv6 sú vaše. Na rozdiel od IPv4 môže mať rozhranie naraz viacero
globálnych prefixov a link-local adresu, takže DENIS „tú podsieť“ neháda. Pozri [Nasadenie](deployment.md#prepínače-denis-run-a-denis-agent).

| Zadáte | DENIS urobí |
|---|---|
| len `--ipv6` | číta IPv6 Neighbor Discovery a Router Advertisements (adresy IPv6 zariadenia sa objavia na jeho paneli, len na čítanie, a v stĺpci `ipv6` v Zariadenia CSV), číta ohlásenia mDNS, SSDP a DHCPv6 pre názvy a identitu a zisťuje konflikty adries, sfalšovaného suseda a nový IPv6 router. Ak nie je `--passive-only`, hľadá aj zariadenia IPv6 na vlastnej linke (nižšie) |
| aj `--ipv6-subnet` | navyše eviduje prevádzku IPv6 (potrebuje `--flows` alebo zrkadlové rozhranie): prevádzku opúšťajúcu sieť, prevádzku medzi vašimi zariadeniami (s `--east-west`), pasívne DNS a dekódované priemyselné protokoly cez IPv6 |

Čo je pokryté:

* **Detekcia.** Prevádzka IPv6 sa posudzuje rovnakými pravidlami ako IPv4: [`new_destination_v6`](detection-rules.md#new_destination_v6--ndp_mismatch-obdoby-pre-ipv6)
  (IPv6 forma `new_destination`), `new_port`, `lan_scan`, `outbound_fanout`, `threat_list_match`,
  `segmentation_violation`, `dns_resolver_changed`, IT pravidlá a priemyselné pravidlá. IPv6 má vlastné
  obdobie učenia: pri novo zapnutých tokoch IPv6 sa prvé obdobie učenia na nič neupozorňuje a inštalácia,
  ktorá mala toky IPv6 už z 4.0.2, sa ich po aktualizácii naučí ešte raz.
* **Konflikty adries.** Dve zariadenia, ktoré si nárokujú jednu adresu IPv6, vyvolajú `arp_conflict` (upozornenie hovorí `family: ipv6`).
  Je zámerne tichý: počíta sa len jasný spor (vyzývateľ adresy IPv6 routera hneď; každá iná
  adresa len vtedy, keď si ju dve zariadenia do piatich minút prehadzujú). Anycast a proxy ohlásenia,
  odovzdanie po tichu a adresa, ktorá raz zmení majiteľa, nie sú konflikty, lebo súkromné adresy IPv6
  sa neustále menia.
* **Hľadanie zariadení.** Pasívne objavovanie sa adresu naučí len z Neighbor Discovery, nikdy z obsahu paketu.
  Navyše raz za sweep (nie s `--passive-only` a nie v profile OT, ak nie je `--active`) DENIS pošle jednu
  echo požiadavku na všetky uzly (vynecháva sa, kým je známe priemyselné zariadenie: tie sa nikdy nepingujú) a najviac 1 024
  rozložených Neighbor Solicitation na adresy, ktoré by *známe* zariadenie malo, keby používalo svoju hardvérovú adresu
  (link-local a každá /64, o ktorej je známe, že ju sieť používa, najviac štyri). Nikdy neskenuje rozsah adries a zariadenia s náhodnými hardvérovými
  adresami sa nesondujú. Zariadenia používajúce len súkromné adresy odpovedia svojou link-local adresou (takže sa
  nájdu); ich globálne adresy sa naučia, keď prehovoria.
* **Identita.** IPv6 mDNS, SSDP a *klientske* správy DHCPv6 napĺňajú rovnaké polia názvu, modelu a výrobcu ako ich
  verzie IPv4. DHCPv6 dáva názov klienta (FQDN), jeho vendor class a voľby, ktoré si vyžaduje; preposlané (relayed) správy sa
  čítajú len vtedy, keď relay uvedie hardvérovú adresu klienta, a (od 4.6.2) len pridávajú názov zariadeniu, ktoré DENIS už
  podľa názvu pozná: preposlaná správa nikdy nepridá zariadenie, nedá zariadeniu prvý názov ani nenastaví vendor class, lebo
  hardvérová adresa v nej je len tvrdenie relay. Odpovede servera sa nikdy nečítajú.
  Adresa IPv6 odosielateľa sa z týchto správ nezaznamenáva.
* **NAT64.** Zariadenie v sieti len s IPv6, ktoré cez bránu NAT64 kontaktuje IPv4 adresu zo zoznamu
  (`64:ff9b::/96` alebo `64:ff9b:1::/48`), vyvolá `threat_list_match`. Prefix NAT64 špecifický pre lokalitu sa nerozpozná.
* **Vzdialení agenti** hlásia svoje údaje IPv6 hlavnému serveru ako údaje IPv4; starší hlavný server ignoruje záznamy IPv6, ktoré
  nevie prečítať, namiesto odmietnutia celého hlásenia.

Čo je stále len IPv4: ARP sweep, skeny portov a čítanie bannerov (takže služby a verzie softvéru sa nachádzajú
len na adresách IPv4). LLMNR cez IPv6 a prevádzka na detekciu duplicitných adries sa nečítajú.

**Overené a neoverené.** Toto všetko je otestované ručne zostavenými rámcami a integračnými testami. Nebežalo to
v skutočnej sieti s dvojitým protokolovým zásobníkom (dual-stack) a odosielanie cez raw socket pri aktívnom objavovaní bolo skontrolované len na rozloženie správy a
spracovanie chýb, nie na hardvéri. Skóre upozornení pre IPv6 preberá skóre IPv4 a na skutočnej prevádzke IPv6 ho možno bude treba doladiť.

Zrkadlo môže do DENIS prísť aj vo VLAN (RSPAN) alebo ako pakety ERSPAN, VXLAN či Geneve: pozri [Zrkadlenie cez tunel](tunnel-mirroring.md).

## Obdobie učenia

Úplne nové nasadenie nič nevie, takže by všetko vyzeralo „nové“. Prvých **24 hodín** (nastaviteľné
cez `--learning-minutes`) sa DENIS len učí. Každá vzdialená lokalita má vlastné obdobie učenia a takisto ho má
základná línia prevádzky každého zariadenia. Výnimky: konflikty ARP, priemyselné riadiace príkazy a priemyselné protokoly
prekračujúce hranicu siete upozorňujú okamžite. Hodiny, ktoré sa počas obdobia nastavia správne (počítač spustený
so zastaraným časom), ho neskrátia: DENIS si všimne skok a ponechá zostávajúci čas.

## Základné línie

Pre každé zariadenie s prevádzkou sa DENIS učí: adresy, s ktorými komunikuje, porty, ktoré používa, koľko posiela za
5-minútové okno (priemer a rozptyl) a v ktorých hodinách dňa je aktívne. Upozornenia sú odchýlky od
*vlastnej* bežnej prevádzky daného zariadenia, nie od globálneho prahu.

## Skóre, závažnosť a ladenie

Každé upozornenie má **skóre od 0 do 100** a zoznam faktorov, ktoré ho tvoria (viditeľný v konzole aj v
upozorneniach na kanáloch). Závažnosť vyplýva zo skóre: pod `--min-score` (30) sa udalosť len zapíše (*info*), 30–49 *nízka*,
50–69 *stredná*, 70+ *vysoká*.

Priveľa hluku? **Pravidlo radšej stlmte, než vypnite:** `--rule-weight new_destination=0.5` zníži jeho skóre na polovicu; váha
`0` ho vypne. Zvýšte `--min-score`, aby ste videli menej, ale dôležitejších upozornení. Pozri [Pravidlá detekcie](detection-rules.md).

Súvisiace upozornenia o tom istom zariadení (alebo o tom istom rozpoznateľnom vzore útoku) sa tiež zoskupujú do jedného
**[incidentu](incidents.md)** s vlastnou prioritou, takže viacfázová udalosť je jedna vec na spracovanie, nie niekoľko
samostatných riadkov.

## Skóre rizika

Každé zariadenie má aj **skóre rizika** (0–100) zostavené z toho, čo vystavuje a čo robilo: otvorené Telnet/RDP/ FTP…,
neidentifikovaný typ, kategórie „neopraviteľné z povahy“ (IoT, kamery) a jeho *nepotvrdené* upozornenia (nedávne a
závažné sa počítajú viac). Faktory sú vypísané na stránke zariadenia. **Potvrdenie** upozornenia odstráni jeho
príspevok: postup je *preskúmať → potvrdiť → riziko klesne*. Od 4.10.1 každé pravidlo hovorí, koľko jeho upozornenia
vážia: znaky útoku (sken, zmenená predvolená brána, ťažba kryptomien, cudzí DHCP server) a veci neobvyklé pre dobre
vedenú sieť môžu zo zariadenia urobiť zariadenie s vysokým rizikom; nové ciele, nešifrované protokoly a podobné
každodenné veci, a to, čo iba hlási odosielateľ syslogu, spolu pridajú najviac 30 bodov. Kritickosť (Upraviť
zariadenie) spôsobí, že upozornenia na dôležitom zariadení vážia viac. Nečíta vlastné
[Zistenia](detection-rules.md#zistenia-pretrvávajúce-problémy-s-opravou) ani výsledky skenerov daného zariadenia:
zhoda so známou zneužívanou zraniteľnosťou alebo s koncom životnosti sama toto skóre nezvyšuje. Tieto trvalé
skutočnosti zoraďuje [Najväčšie expozície dnes](#najväčšie-expozície-dnes).

## Najväčšie expozície dnes

Krátka odpoveď na otázku „na ktoré zariadenia sa mám pozrieť ako prvé?“. Zariadenie je v zozname, len ak má aspoň jednu
**kotvu**, trvalú skutočnosť sama o sebe dosť závažnú; každá skutočnosť za jeho miestom je vypísaná ako vlastný
riadok `+N reason` s tým, odkiaľ pochádza (banner, import zo skenera, zistenie, incident, register
zariadení). Body sú pevné:

| Kotva (ktorákoľvek z nich dá zariadenie do zoznamu) | Body |
|---|---|
| Známa zneužívaná zraniteľnosť (CISA KEV alebo váš vlastný zoznam CVE; riadok hovorí, ktorý), z bannera softvéru alebo zhodného CVE zo skenera | 40 |
| Otvorený incident so stavom *Konať hneď* alebo *Preskúmať dnes* | 35 |
| Kritický výsledok skenera (ak už nie je započítaný ako zneužívaný) | 30 |
| Otvorený incident so stavom *Skontrolovať* alebo *Môže počkať* | 20 |
| Výsledok skenera s vysokou závažnosťou (len keď nie je kritický) | 20 |
| Nepodporovaný softvér (ukončená podpora) | 20 |
| Akékoľvek iné zistenie s vysokou závažnosťou (otvorený Telnet, zariadenie označené ako stratené videné online…) | 20 |

| Kontext (pridáva sa len zariadeniu, ktoré už má kotvu) | Body |
|---|---|
| Priemyselné zariadenie na úrovni Purdue 0–2 | +25 |
| Hodnotené ako *kritické* | +20 |
| Hodnotené ako *vysoké*, alebo zariadenie triedy server / úroveň Purdue 3 | +10 |
| Hodnotené ako *nízke* | −10 |
| Bez zaznamenaného vlastníka pri zariadení hodnotenom nad normálnu úroveň | +5 |

Kontext je rovnaké posúdenie „čo je v hre“, podľa ktorého sa priorizujú [incidenty](incidents.md), takže sa tie dve veci
nikdy nerozchádzajú v tom, ako veľmi na zariadení záleží. Každý druh skutočnosti sa počíta raz na zariadenie: dvanásť riadkov skenera s vysokou závažnosťou
je jeden riadok s „+11 more“, nie dvanásť. Zistenie, ktorého riziko bolo akceptované, nie je kotva a
potvrdený incident nie je otvorený. Súčet je len kľúč na zoradenie, nie skóre 0–100. Nič o
dosiahnuteľnosti („vie sa k nemu útočník dostať?“) sa zatiaľ nepočíta.

Zobrazuje sa na Prehľade ako **Najväčšie expozície dnes** (najviac päť zariadení, po jednom riadku s najsilnejším dôvodom a
„+N more“; pod zoznamom **Otvoriť ohrozené zariadenia**) a pri zariadení, ktoré má kotvu, ako **Prečo ide o jednu z najväčších
expozícií** v časti Prehľad okna zariadenia so všetkými dôvodmi. Vidíte len zariadenia na lokalitách, ktoré smiete čítať. API:
`GET /api/exposures` ([API](api.md)).

## Poradie práce

*Zistenia → Poradie práce* zoraďuje tie isté skutočnosti podľa toho, čo s nimi treba urobiť, jeden riadok na každú
vec, ktorú treba opraviť, so zariadeniami, ktoré ju potrebujú. Zistenie je v prvej skupine, ktorá sedí:

| Skupina | Čo v nej je |
|---|---|
| **Potvrdiť opravu** | Niekto označil jeho pracovnú úlohu za opravenú alebo DENIS opravu potvrdil pred menej než 30 dňami a ešte ju sleduje |
| **Opraviť najprv** | Jeho CVE je na zozname zneužívaných zraniteľností (riadok hovorí, na čom zozname), **a** platí aspoň jedno z tohto: za posledných 30 dní sa nadviazalo spojenie z internetu na zariadenie; zariadenie je aktérom otvoreného incidentu; priemyselné zariadenie na úrovni Purdue 0-2, zariadenie ohodnotené ako *kritické* alebo *vysoké*, zariadenie triedy server alebo úroveň Purdue 3; CISA hovorí, že sa používa v ransomvérových kampaniach |
| **Overiť** | Nie je isté, že sa to zariadenia týka: odporúčanie ICS-CERT priradené podľa mena výrobcu. Jeden riadok na každé odporúčanie |
| **Naplánovať** | Všetko ostatné, čo by zariadenie dostalo medzi *Najväčšie expozície* |

Pri softvéri prečítanom z bannera sa počíta iba spojenie na port danej služby. Výsledok skenera nehovorí, ktorej
služby sa týka; tam sa počíta ľubovoľný port a riadok to povie. Keď sa uložený zoznam zneužívaných zraniteľností nedá
prečítať, DENIS povie „nedá sa určiť“ a riadok nikdy nezaradí do *Opraviť najprv*. Riziko, ktoré ste prijali, nie je v
žiadnej skupine. Riadky sa spoja, keď ich opraví jedna zmena: rovnaká kontrola skenera alebo rovnaké CVE v tom istom
produkte.

DENIS nemá model toho, čo sa dá odkiaľ dosiahnuť. Nadviazané spojenie z internetu je skutočnosť, ktorú videl; nie je
to dôkaz, že sa služba dá zneužiť.

## Vzťahy a časť Preskúmať

DENIS uchováva jeden **vzťah** pre zariadenie, partnera (iné zariadenie alebo vonkajšiu adresu), protokol a port s
prvým a posledným videním, množstvom prevádzky a počtom okien zachytávania. Vzťahy vznikajú z prevádzky na vonkajšie
adresy (`--flows`), z priemyselných konverzácií, ktoré DENIS dekóduje, z prevádzky východ–západ, keď je
zapnutá (vyššie), a raz pri aktualizácii na 3.2.0 z naučených cieľov základnej línie každého zariadenia (tie nemajú port).
Každý hovorí, odkiaľ ho DENIS pozná: **pozorované** (DENIS videl prevádzku) alebo **odvodené** (len zo základnej línie), a
či je strana klienta **potvrdená** (bol videný TCP handshake alebo to hovorí protokol), **odhadnutá** (z
čísel portov) alebo **neznáma** (zariadenie a vonkajšia adresa).

Dialóg upozornenia má zbaliteľnú časť **Preskúmať**, ktorá sa načíta pri prvom otvorení: ostatné udalosti
zariadenia v hodine pred a po upozornení, čo DENIS zaznamenal medzi zariadením a druhou stranou upozornenia
(so sieťovým kontextom tej adresy), ktoré ďalšie zariadenia kontaktovali tú istú stranu, a incident, do ktorého upozornenie
patrí. Len číta; nič nemení. Ak je prevádzka východ–západ vypnutá, kontakt medzi dvoma vašimi zariadeniami
tam nebude a časť to povie.

Otázka „komunikovalo niekedy niečo s…?“ v Spýtať sa DENIS prehľadáva aj vzťahy, takže nájde miestne ciele, ktoré základná línia
nikdy neuvádza. Berie IP adresu, rozsah CIDR alebo, kde je zapnuté pasívne DNS, názov domény ([lov
domény](passive-dns.md#lov-domény)).

## Lokality, agenti a hlavný server

Malej sieti stačí jeden proces: `denis run`. Pre viac lokalít spustite na každej vzdialenej `denis agent`; zbiera
miestne a posiela súhrny hlavnému serveru (len odchádzajúce spojenie, takže funguje za NAT).
Pozri [Nasadenie](deployment.md#viac-lokalít-agenti).

### Čo je zariadenie: lokalita, VLAN, MAC

Zariadenie je jeho **MAC adresa na jednej lokalite** (miestny kolektor alebo agent, ktorý ho hlási). Tento kľúč
sa v 4.1 nezmenil a nič o VLAN nie je jeho súčasťou:

- **Lokalita.** Dve lokality môžu používať rovnaký súkromný rozsah (obe 10.0.0.0/24). Ich zariadenia sú samostatné
  zariadenia, aj s rovnakou adresou alebo rovnakou MAC. Switch alebo konektor vynucovania možno
  **priradiť k lokalite** (Sieť → Sieťové prvky, Nastavenia → Politika reakcie; voľba sa objaví, keď má tenant
  dve a viac lokalít): DENIS potom hľadá zariadenie len na switchoch jeho vlastnej lokality a nikdy nekoná na
  zariadení jednej lokality cez firewall inej ([Switche](switches.md), [Vynucovanie](enforcement.md)).
  Switch alebo konektor, ktorý **nie je priradený**, funguje ako predtým a je označený „Nepriradené k lokalite“,
  kým má tenant viacero lokalít.
- **VLAN.** VLAN, po ktorej rámec putoval, sa na zariadení zaznamenáva ako dôkaz („Videné v“ na paneli
  zariadenia), keď zachytávanie vidí značku. Rovnaká MAC na dvoch VLAN je **jedno zariadenie**, označené (nezlúči sa,
  nerozdelí): router alebo switch vrstvy 3 je legitímne vo viacerých VLAN a hostiteľ, ktorý mení VLAN (802.1X,
  karanténna VLAN), si musí zachovať základnú líniu. Tá istá adresa nárokovaná z dvoch VLAN sa v upozornení na
  konflikt anotuje („seen in different VLANs ... usually address reuse, not spoofing“), pozri
  [VLAN vo verzii 4.1](tunnel-mirroring.md#vlan-v-41-čo-sa-anotuje-a-čo-sa-nespája).
- **Virtuálne adresy routerov** (VRRP, HSRP, GLBP) sa rozpoznávajú podľa vyhradených rozsahov adries: nikdy
  sa neoznačujú ako „viacero VLAN“, počítajú sa ako preposielače, presun portu pri nich sa anotuje ako pravdepodobné prepnutie pri výpadku
  a DENIS ich nikdy nezablokuje.
- **Zdroj zachytávania.** Hlavné rozhranie a každé zrkadlové rozhranie sú očíslované zdroje zachytávania. Dva zdroje,
  ktoré vidia tú istú prevádzku, ju počítajú dvakrát; Stav to hovorí
  ([Zrkadlá neprekrývajte](tunnel-mirroring.md#neprekrývajte-zrkadlá)).
- **Sieť vrstvy 2 (4.3).** Číslo VLAN niečo znamená len vnútri jednej siete vrstvy 2. Predvolene každé
  rozhranie zachytávania lokality vidí **jednu** sieť, takže zrkadlo a hlavné rozhranie, ktoré vidia tú istú
  sieť, sa správajú presne ako predtým. Keď má jeden DENIS zrkadlá dvoch samostatných sietí (závod A a závod B,
  obe s VLAN 10 a 10.0.0.0/24), správca umiestni rozhrania do samostatných sietí
  (`PUT /api/interfaces/capture/l2-domains`, pozri [API](api.md)). DENIS potom posudzuje nárok na adresu podľa siete
  a VLAN spolu: rovnaká adresa v dvoch sieťach sa hlási ako opätovné použitie adresy (upozornenie pomenúva obe
  siete), nikdy ako prevzatie adresy jedného zariadenia druhým, a výsledok, ktorý zariadenie pomenúva len
  adresou, sa neháda. Samostatné siete nikdy neuvoľňujú ochranu vynucovania: blokovanie stále kontroluje každé
  zariadenie na lokalite, ktoré adresu drží. Rozhranie, ktoré nie je uvedené, zostáva v predvolenej sieti.
  Nastavenia → Zachytávanie → *Oddelené siete* vypisuje každé rozhranie zachytávania podľa lokality (vlastné tejto inštalácie aj
  každého agenta) a nastavuje sieť každého; agent dostane svoje nastavenie s odpoveďou na svoje ďalšie
  hlásenie.

  ![Nastavenia → Zachytávanie → Oddelené siete: rozhranie eth2 vidí iný závod](../../docs/img/settings-capture-networks.png)

  Keď dve samostatné siete používajú **rovnakú adresu brány** (každá sieť má vlastnú bránu), DENIS to stále
  hlási, raz za ochladzovací čas ako každý konflikt adries, ale s nižším skóre: dodatočná váha
  nároku na bránu (pozícia man-in-the-middle) sa nepridáva a upozornenie pomenúva obe siete. Správca
  ich môže stíšiť nastavením, ktoré stíši konflikty naprieč VLAN a sieťami
  (`cross_vlan_conflicts: quiet`); potom idú do tichého prúdu s dôvodom `gateway_other_network`
  („Adresa brány sa používa v dvoch oddelených sieťach, každá s vlastnou bránou.“). Zariadenie, ktoré si nárokuje tri a viac adries, sa nikdy nestíši. Vnútri jednej siete a
  pri predvolenom nastavení jednej siete na lokalitu sa nárok na bránu váži a nikdy nie je tichý, ako predtým. Nič z toho
  neodovzdá adresu brány druhému zariadeniu ani neznižuje jej ochranu: vynucovanie stále odmieta
  konať na bráne a kontroluje každé zariadenie na lokalite, ktoré adresu drží.
- **Adresný priestor (4.4).** Správca môže vyhlásiť, že niektoré VLAN (jednej siete alebo viacerých) zdieľajú
  **jednu smerovaciu tabuľku**, VRF: Nastavenia → Zachytávanie → *Adresné priestory*, pre lokalitu (`GET` a `PUT
  /api/network/address-spaces`, pozri [API](api.md)). Predvolene nie je vyhlásené nič a DENIS posudzuje každú VLAN
  ako vlastnú sieť, presne ako v 4.3: rovnaká adresa nárokovaná v dvoch VLAN sa anotuje ako dve siete používajúce
  jeden rozsah. Keď sa VLAN vyhlásia za jeden priestor, rovnaká adresa nárokovaná v dvoch z nich je obyčajný konflikt
  adries (jedna sieť), ako vnútri jednej VLAN. Naprieč dvoma priestormi sa nič nezahadzuje: nárok zostáva anotovaný,
  dve zariadenia zostávajú dvoma zariadeniami (priestor nikdy nezlučuje ani nerozdeľuje zariadenie) a DENIS si pamätá, kto drží
  adresu v každom priestore, takže vyhľadanie, ktoré povie, z ktorej VLAN pochádza, nájde správne zariadenie, kým vyhľadanie,
  ktoré to povedať nevie, stále odmieta hádať. VLAN, ktorá nie je v žiadnom priestore, zostáva vlastnou sieťou. Priestory zariadenia sa zisťujú
  pri zobrazení, z VLAN a rozhraní, cez ktoré bolo videné (`spaces` v zozname zariadení, `spaces` a
  `space` v `GET /api/assets/{id}/l2`). Adresné priestory nikdy neuvoľňujú ochranu vynucovania; jednu pridávajú:
  akcia, ktorá pomenúva **adresu** držanú zariadeniami dvoch rôznych priestorov jednej lokality, sa odmietne a veta
  povie, ktorých priestorov. Pomenujte zariadenie jeho hardvérovou adresou, alebo konajte na porte switcha. Lokalita, ktorá nevyhlásila žiadny
  priestor, sa posudzuje presne ako predtým. Agent dostane priestory svojej lokality s odpoveďou na ďalšie hlásenie.
  Vyhlásenie sa kontroluje (VLAN patrí do jedného priestoru, najviac 32 priestorov a 4 096 VLAN na lokalitu), mení sa s
  verziou, ktorá bola prečítaná (zmena od niekoho iného je konflikt, nie prepísanie), a zapisuje do auditného záznamu.
- **Zdieľaná hardvérová adresa (4.3).** Jedna hardvérová adresa videná v tom istom čase (do 24 hodín) v dvoch
  samostatných sieťach lokality alebo na dvoch lokalitách sa označí ako „zdieľaná hardvérová adresa“ v zozname zariadení a v
  okne zariadenia aj s dôvodom. Je to značka na preverenie (skopírovaný virtuálny počítač, adresa z výroby):
  DENIS zariadenie nerozdeľuje, nezlučuje zariadenia rôznych lokalít ani sietí a kvôli tomu nemení
  žiadne rozhodnutie o vynucovaní. Brána, router alebo iný preposielač sa vo viacerých sieťach očakáva
  a preto sa neoznačuje; virtuálna adresa routera (VRRP, HSRP, GLBP) sa neoznačuje nikdy. Iná lokalita sa
  spomína len tomu, kto ju smie vidieť.
- **Používa ju viac zariadení (4.3, potvrdené).** Správca lokality zariadenia môže s uvedením dôvodu potvrdiť,
  že hardvérovú adresu naozaj používa viac zariadení (okno zariadenia, **Viac**, „Používa ju viac
  zariadení“). Odvtedy DENIS pri nej zlyháva bezpečne (fail closed): každá akcia, ktorá pomenúva zariadenie touto hardvérovou adresou, sa
  odmietne, pri pláne aj znova pri aplikovaní (konajte na porte switcha alebo na adrese); akcia s portom pre
  zariadenie už neverí portu, na ktorom bola adresa videná; úloha identity riadok nikdy neprepojí ani nenavrhne.
  Zariadenia zostávajú v jednom riadku (vrátane upozornení a histórie), kým neexistuje skutočné rozdelenie; odstránenie značky sa audituje
  rovnako ako jej nastavenie. Značka na ktorejkoľvek lokalite sa počíta pre zariadenia každej lokality (prísnejšie, nikdy voľnejšie), takže správca
  obmedzený na niektoré lokality ju môže nastaviť len vtedy, keď žiadne zariadenie na lokalite, ktorú meniť nemôže, nemá rovnakú hardvérovú adresu. Najviac 1 000
  značiek na lokalitu.
  ![Nastavenia, Zachytávanie, Adresné priestory: dva adresné priestory, Production s VLAN 10 až 20 v dvoch sieťach a Guest s VLAN 30](../../docs/img/settings-address-spaces.png)

- **Rozdelenie na samostatné zariadenia (4.4, potvrdené).** Vyššie uvedená značka ponecháva zariadenia v jednom riadku. Keď
  správca vie, že druhé zariadenie naozaj žije v jednej zo **samostatných sietí** lokality (Nastavenia →
  Zachytávanie → *Oddelené siete*), okno zariadenia ponúkne *Rozdeliť na samostatné zariadenia…* (pod **Viac** na lište akcií): siete, v ktorých je druhé
  zariadenie, sa vyberajú z vlastného zoznamu lokality (s tým, čo tento riadok v každej videl), vyžaduje sa dôvod a
  musí sa vrátiť odtlačok toho, čo bolo zobrazené, takže zmena medzitým je konflikt, nie prepísanie. DENIS potom
  drží **jeden riadok pre každú uvedenú sieť** popri pôvodnom. Druhý riadok dostane vždy len adresa, ktorú potvrdil správca,
  nikdy automaticky: každá iná hardvérová adresa zostáva jedným zariadením, nech je videná v akomkoľvek počte VLAN.
  Čo je počuť v uvedenej sieti, patrí do riadka tej siete: nárok na adresu (ARP, DHCP,
  zdrojová adresa toku) nesie svoju sieť a názov, služba alebo odtlačok bez siete nasleduje
  sieť posledného nároku adresy (do 15 minút), inak ide do pôvodného riadka, ktorý si tiež ponecháva
  všetko videné pred rozdelením (udalosti, históriu, základnú líniu) a každú neuvedenú sieť. To je pri
  názvoch a odtlačkoch najlepší odhad a okno to hovorí. Dve zariadenia môžu vo svojich dvoch sieťach mať tú istú IP adresu
  bez konfliktu medzi nimi.
  Čo zostáva prísne: adresa je označená aj ako používaná viacerými zariadeniami a značka zostáva, keď sa rozdelenie
  zruší. Každá akcia, ktorá pomenúva zariadenie touto hardvérovou adresou, sa odmietne a tabuľka switcha nemá
  sieť, takže hardvérová adresa videná na porte sa nepriradí ani jednému riadku (fakty o porte rozdelenej adresy sú
  nejednoznačné a akcia s portom sa pre ňu odmietne). Detekcia sa stále vedie podľa hardvérovej adresy: upozornenia
  (vrátane tých z nárokov na adresu, napríklad konflikt adries), naučené bežné správanie (s čím
  zariadenie komunikuje), toky a priemyselné konverzácie zostávajú na pôvodnom riadku. Druhé zariadenie dostane
  vlastný riadok s vlastnými adresami, názvami, službami, otvorenými portmi, odtlačkom a dôkazmi vrstvy 2. *Zrušiť rozdelenie* (alebo *Zlúčiť toto zariadenie späť* na
  dodatočnom riadku) zloží dodatočné riadky do pôvodného: história, názvy, adresy a upozornenia dodatočného riadka
  sa na ňom zachovajú; záznam odíde, značka zostane. Zrušenie, ktoré sa zastaví na polceste, povie, koľko riadkov je ešte oddelených, otvorí
pôvodné zariadenie a ponechá formulár otvorený na opätovné zrušenie. Kolektor vzdialenej lokality dostane rozdelenie s odpoveďou na
  svoje ďalšie hlásenie; dodatočné riadky pripojeného kolektora sa presunú do miestnej lokality so zariadením a prinesú rozdelenie aj
  značku. Najviac 200 rozdelených adries na lokalitu a 8 dodatočných sietí na adresu; každá zmena sa audituje
  (`identity.mac_split`, `identity.mac_unsplit`).

  ![Panel zariadenia správcu s tlačidlom Rozdeliť na samostatné zariadenia](../../docs/img/device-split.png)

  (Tento obrázok je z obdobia pred 4.8.0: tlačidlo je dnes pod **Viac** na lište akcií okna zariadenia.)

  ![Dialóg Rozdeliť na samostatné zariadenia: siete, v ktorých je druhé zariadenie, a dôvod](../../docs/img/device-split-dialog.png)

## Časové pásma

Pravidlá podľa hodiny dňa používajú *miestne časové pásmo servera*, alebo pri zariadeniach vzdialenej lokality vlastné časové
pásmo tejto lokality, keď ho správca nastavil (stránka Lokality, „Časové pásmo“; názov IANA ako Europe/Bratislava,
vrátane letného času: zmena času sa zachytí do minúty; pevný posun ako UTC-05:00 sa stále
prijíma, ale letný čas nesleduje; predvolené je pásmo servera; databáza pásem
pochádza z operačného systému, ak ju má, inak z kópie vnútri DENIS). Časové značky v konzole používajú pásmo prehliadača; exporty a
report používajú UTC a uvádzajú to.

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým vypisovali na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popisom, ktorý vysvetľuje; odkaz „Viac v dokumentácii“ v ňom vedie sem.

* Zariadenia s aspoň jednou závažnou trvalou skutočnosťou (známa zneužívaná alebo kritická zraniteľnosť, nepodporovaný softvér, otvorený incident, zistenie s vysokou závažnosťou), zoradené podľa týchto skutočností a toho, čo je na zariadení v hre. Každý bod je uvedený s tým, odkiaľ pochádza.
* Každý produkt a verzia, ktoré DENIS prečítal z bannera služby zariadenia (SSH, HTTP, FTP, SMTP, MySQL/MariaDB), zoskupené podľa softvéru namiesto zariadenia; tie isté údaje, ktoré stránka Zistenia už porovnáva so známymi zneužívanými zraniteľnosťami a dátumami ukončenia podpory, v pohľade na celú sieť.
* Trvalé slabiny a problémy v poriadku vo vašom zozname zariadení: na rozdiel od upozornení zostávajú, kým neodstránite príčinu, a po odstránení zmiznú samy.
* Zistenia, s ktorými sa niekto rozhodol žiť, a prečo. Počítajú sa znova, keď uplynie čas alebo keď správca rozhodnutie odvolá.
* DENIS ich naďalej sleduje: upozorní 14 dní a 3 dni pred koncom rozhodnutia, raz za deň znova preskenuje tie o otvorených portoch a zapíše do protokolu udalostí, keď problém zmizne.

<!-- source-sha256: d6566e4ce0dbdefc86d886c22db19d163740b84a33b476ae07950cca1403b896 -->
