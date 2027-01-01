# Zrkadlenie cez VLAN a tunely (RSPAN, ERSPAN, VXLAN)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/tunnel-mirroring.md).*

DENIS zisťuje, čo je v sieti, z rámcov, ktoré vidí. Najjednoduchší spôsob, ako mu ukázať prevádzku switcha, je
miestny zrkadlový (SPAN) port zapojený do voľnej sieťovej karty (`--mirror-iface`, alebo Nastavenia > Zachytávanie >
Sieťové rozhranie). Táto stránka opisuje ostatné spôsoby, ako sa zrkadlo dostane k DENIS:

| Doručenie | Čo kolektor dostáva | Voľba DENIS |
| --- | --- | --- |
| Miestny SPAN port | zrkadlené rámce tak, ako boli | `--mirror-iface` |
| RSPAN | zrkadlené rámce nesené vo vyhradenej VLAN (tag 802.1Q) cez switche | `--mirror-iface` (netreba nič ďalšie zapínať) |
| ERSPAN | zrkadlené rámce v GRE/IP, smerované na IP adresu kolektora | `--tunnel-mirror erspan` |
| AWS VPC Traffic Mirroring, Azure vTAP, iné zrkadlá VXLAN | zrkadlené rámce vo VXLAN (UDP 4789) | `--tunnel-mirror vxlan` |

Stav tejto funkcie: nová v 4.1.0, **overená iba na ručne zostavených rámcoch a verejných vzorových záznamoch, zatiaľ
nie na skutočných switchoch ani cloudových zrkadlách**. Pozri „Overené a neoverené“ na konci.

## RSPAN a rámce s VLAN tagom

RSPAN (Remote SPAN) kopíruje zrkadlenú prevádzku do špeciálnej VLAN, ktorá sa prenáša cez trunky k switchu, ktorý má
kolektor na jednom zo svojich portov. Kolektor potom vidí obyčajné ethernetové rámce, každý s tagom 802.1Q, ktorého
VLAN ID je RSPAN VLAN (niektoré návrhy používajú vonkajšie tagy 802.1ad „QinQ“ alebo dva tagy 802.1Q). DENIS na to
nepotrebuje nič zapínať: tag prečíta.

Čo DENIS s tagmi robí:

- Zachytávací filter jadra prijme ARP, IPv4, IPv6, DHCP, mDNS/SSDP, LLDP, CDP, PROFINET alebo GOOSE rámec **bez
  tagu, s jedným tagom (802.1Q alebo 802.1ad) alebo dvoma tagmi** všade, kde prijíma netagovaný rámec. Tretí tag sa
  neprijíma a nedekóduje.
- Každý dekodér (ARP, DHCP, mDNS, SSDP, TCP signatúry, toky, pasívne DNS, IPv6, LLDP/CDP, priemyselné protokoly)
  číta ten istý rámec rovnako, či nesie 0, 1 alebo 2 tagy.
- Od 4.1 DENIS **zaznamenáva** VLAN ID zrkadleného rámca (jeho najvonkajší tag, alebo pri ERSPAN rámci bez
  vlastného tagu VLAN z hlavičky ERSPAN) ako **dôkaz** pri zariadení („Videné vo VLAN 10, 20 cez eth1“ v paneli
  zariadenia). Nemení to, čo zariadenie *je*: zariadenie je stále jeho MAC adresa v jednej lokalite a jedna MAC
  videná v dvoch VLAN je **jedno zariadenie**, označené „viac VLAN: skontrolujte, či ide o jedno zariadenie“ (brána,
  smerovač ani switch vrstvy 3 sa nikdy neoznačí: má rozhranie v každej VLAN). Pri dvojito tagovanom rámci sa číta
  iba vonkajší tag. Pozri [čo sa anotuje a čo sa nespája](#vlan-v-41-čo-sa-anotuje-a-čo-sa-nespája). (SNMP údaje
  switcha stále dávajú VLAN každého zariadenia, pozri *Sieť → Sieťové prvky*.)

Linux oproti macOS a Windows: mnohé linuxové sieťové karty odstránia najvonkajší tag 802.1Q skôr, než rámec dôjde do
zachytávacej knižnice, takže filter jadra vidí netagovaný rámec. Na macOS, s Npcap na Windows a na linuxových
kartách bez VLAN offloadu tag ostáva v bajtoch a vonkajší EtherType je 0x8100 (alebo 0x88a8). Filter aj parser DENIS
zvládajú oboje. Ak chcete na Linuxe tagy vidieť, `ethtool -K <iface> rxvlan off` ich ponechá v rámci. Dekódovanie to
nepotrebuje, ale **zaznamenanie VLAN áno**: ak vaša sieťová karta tag odstráni skôr, než rámec vidí zachytávacia
knižnica, DENIS žiadnu VLAN nevidí, žiadnu nezaznamená a každé nárokovanie adresy posudzuje presne ako pred 4.1
(bezpečný smer). Či daná karta a verzia libpcap tag doručia, závisí od ovládača; skontrolujte to na vlastnom
vybavení a vypnite offload na zachytávacom rozhraní, ak panel zariadenia neukazuje VLAN, hoci ich zrkadlo nesie.

### VLAN v 4.1: čo sa anotuje a čo sa nespája

- **Tá istá adresa v dvoch VLAN.** ARP neprekračuje hranicu VLAN, takže dve zariadenia, ktoré si nárokujú tú istú
  adresu z dvoch *rôznych* VLAN, sú zvyčajne dve siete, ktoré používajú rovnaký súkromný rozsah, nie otrávenie.
  DENIS konflikt stále vyvolá (predvolené `alert`, závažnosť nezmenená), ale povie to v upozornení: „videné v rôznych
  VLAN (10 a 20); zvyčajne opätovné použitie adresy, nie podvrhnutie“. Správca môže zvoliť `quiet` (nastavenie
  `cross_vlan_conflicts` nastavení šumu, API `PUT /api/noise {"cross_vlan_conflicts": "quiet"}`): taký konflikt sa
  potom uloží do tichého prúdu s dôvodom `other_vlan`. **Nikdy** nie je tichý, keď je nárokovaná adresa adresou
  brány alebo si nárokujúci nárokuje tri a viac adries, v oboch režimoch. Rámec bez viditeľnej VLAN sa počíta ako
  „rovnaká VLAN ako čokoľvek“, takže netagované zachytávanie sa správa presne ako doteraz.
- **Zrkadlá oddelených sietí (4.3).** Dve zrkadlové rozhrania jedného DENIS, ktoré nesú dve rôzne siete, môžu obe
  používať VLAN 10. Predvolene sú všetky rozhrania jedna sieť (zrkadlo a hlavné rozhranie zvyčajne vidia tú istú),
  takže tá istá adresa vo VLAN 10 na oboch je obyčajný konflikt, ako doteraz. Umiestnite rozhrania do oddelených
  sietí (`PUT /api/interfaces/capture/l2-domains`, napríklad
  `{"networks": {"eth1": "Plant A", "eth2": "Plant B"}}`) a DENIS ich berie ako dve siete: upozornenie povie „videné
  v dvoch oddelených sieťach (VLAN 10 siete Plant A a VLAN 10 siete Plant B)“, platí rovnaká voľba `quiet` a v rámci
  jednej siete sa netagovaný rámec stále počíta ako „rovnaká VLAN ako čokoľvek“.
- **Nespájané, nehádané.** Kým si adresu nárokujú dve VLAN, výsledok, ktorý menuje zariadenie iba adresou (sken
  portov, banner, sonda služby), sa preskočí a spočíta (`denis_identity_ambiguous_ip_skips_total`), namiesto toho,
  aby sa pripísal jednému z dvoch zariadení. Index adries si ponechá prvého držiteľa; nejednoznačnosť sa skončí
  hodinu po poslednom nárokovaní naprieč VLAN.
- **Smerované zachytávacie miesto.** Zrkadlo linky smerovač–firewall nesie odchádzajúce pakety každého hostiteľa s
  MAC *smerovača*. Pred 4.1 to spôsobovalo, že smerovač si „nárokoval“ každú adresu hostiteľa, a vyvolalo
  `arp_conflict` s menom smerovača. Zdrojová adresa odchádzajúceho paketu teraz iba priviaže adresu, ktorú nikto
  nedrží, nikdy nevyvolá konflikt, a zariadenie, ktorého pakety nesú osem a viac rôznych zdrojových adries v priebehu
  desiatich minút, sa berie ako preposielač: nič sa naň neviaže. **Obmedzenie:** hostiteľ, ktorý falšuje zdrojové
  adresy iba v odchádzajúcej prevádzke, sa preto touto cestou už nehlási (jeho vlastné ARP nárokovanie áno).
- **Vo 4.1 nie:** adresové priestory (VRF), L2 doména ako súčasť identity zariadenia, rozdelenie jednej MAC na dve
  zariadenia, vnútorný tag dvojito tagovaného rámca, zdroje po jednotlivých tunelových reláciách. MAC adresa, ktorú
  zdieľajú dva klonované stroje, je stále jedno zariadenie (označené, nerozdelené).

### Neprekrývajte zrkadlá

Každý zdroj zachytávania (hlavné rozhranie, každé `--mirror-iface`) počíta vlastnú prevádzku a počty sa
**sčítavajú**. Dva zdroje, ktoré vidia tie isté pakety (relácia switcha zrkadlená na dve sieťové karty, TAP a SPAN tej
istej linky, ERSPAN doručený na dve rozhrania), preto každý bajt počítajú dvakrát. DENIS duplikáty predvolene
neodstraňuje ([Duplicitné pakety zo zrkadla](deployment.md#duplicitné-pakety-zo-zrkadla) to dokážu, na rozhranie aj
medzi rozhraniami). Prekrytie odhaduje: keď sa najväčšie konverzácie dvoch zdrojov zhodujú v bajtoch (v rozmedzí 10 %)
v
troch desaťsekundových oknách po sebe, Stav povie „Zdroje zachytávania eth0 a eth1 zrejme vidia rovnakú prevádzku;
objemy prevádzky sa počítajú dvakrát“ a `denis_capture_source_overlap_ratio{a,b}` ukáže pomer. TAP, ktorý dáva každý
smer na vlastnom rozhraní, to nespustí (každý smer existuje iba na jednom zdroji). Najlepšia oprava je na switchi: zrkadlite
každú linku raz. Odhad je približný (najväčších 2 000 konverzácií na okno, nezarovnané okná): nápoveda, nikdy
oprava.

Filter je ten istý výraz trikrát: pre netagovaný rámec, potom za `vlan and` pre jeden tag, potom za druhým `vlan and`
pre dva tagy. Kľúčové slovo `vlan` v libpcap posúva offset každého termu za ním a posuny sa sčítavajú, takže
tagované klauzuly sú vždy posledné termy. So zapnutým účtovaním tokov (na každom zrkadlovom rozhraní) filter prijíma
aj stále tagovaný rámec podľa jeho vnútorného EtherType na pevných offsetoch, bez kľúčového slova `vlan`, takže
zachytávanie, ktorého ovládač necháva tag v rámci, nezávisí od toho, ako libpcap na Linuxe zaobchádza s `vlan`.

### Nastavenie RSPAN (Cisco Catalyst, IOS / IOS-XE)

Overte podľa dokumentácie svojho firmvéru; príkazy sa líšia podľa modelu a vydania (niektoré prístupové switche
potrebujú reflektorový port).

Na každom switchi na ceste (aj na zdrojovom) definujte RSPAN VLAN:

    vlan 999
     name RSPAN
     remote-span

Na zdrojovom switchi:

    monitor session 1 source interface Gi1/0/1 both
    monitor session 1 destination remote vlan 999

Na cieľovom switchi (s kartou DENIS na porte Gi1/0/24):

    monitor session 1 source remote vlan 999
    monitor session 1 destination interface Gi1/0/24

Prepojte Gi1/0/24 so sieťovou kartou uvedenou v `--mirror-iface`. Karta IP adresu nepotrebuje.

## Zrkadlá doručované ako IP pakety (ERSPAN, VXLAN, Geneve, GRE)

Switch môže zrkadliť port na kolektor, ktorý nie je na tom istom kábli: ERSPAN zabalí každý zrkadlený rámec do GRE
paketu adresovaného na IP adresu kolektora. Cloudy robia to isté s VXLAN (AWS VPC Traffic Mirroring, Azure virtual
network TAP). K DENIS to prichádza ako obyčajná IP prevádzka na bežnej sieťovej karte. So zapnutým tunelom sa DENIS
pozrie do týchto paketov a analyzuje **zrkadlený** rámec presne, ako keby prišiel z miestneho zrkadlového portu.

Čo to robí a nerobí:

- Vonkajší paket (loopback switcha ku kolektoru alebo cloudové sieťové rozhranie ku kolektoru) sa analýze **nikdy**
  neukazuje. Switch a kolektor sa nestanú zariadeniami a ich adresy sa v záznamoch tokov neobjavia. Pakety sa iba
  počítajú (pozri „Počítadlá“).
- Dekódujú sa iba rámce druhov, ktoré zapnete. Pre zachytávanie, ktoré tunely nežiada, sa nič nemení a zachytávací
  filter jadra sa rozšíri iba o druhy, ktoré zapnete.
- Iba jedna úroveň tunela. Zrkadlený rámec, ktorý je sám jedným z týchto tunelov (prekryvná sieť nesená v zrkadle),
  sa zahodí a spočíta ako `nested`.
- VLAN ID zrkadleného rámca (ERSPAN ho nesie vo svojej hlavičke) sa zaznamenáva ako dôkaz pri zariadení, keď
  vnútorný rámec nemá vlastný tag (pozri vyššie); id relácie ERSPAN je iba označenie počítadla.

### Zapnutie

Príkazový riadok, pri `run` aj `agent`:

    denis run --iface eth0 --tunnel-mirror erspan
    denis run --iface eth0 --tunnel-mirror erspan,vxlan --flows

`--tunnel-mirror` berie zoznam oddelený čiarkami. `--erspan` je skrytá skratka za `--tunnel-mirror erspan`; v
dokumentácii a skriptoch používajte zoznam.

| Hodnota | Dekóduje | Pridaný term filtra jadra |
| --- | --- | --- |
| `erspan` | GRE protokol 0x88BE (ERSPAN Type II) a 0x22EB (ERSPAN Type III) | `ip proto 47` (a `ip6 proto 47` s `--ipv6`) |
| `gre` | GRE protokol 0x6558 (transparentné premosťovanie Ethernetu, ako ho posielajú linuxové `gretap` a Open vSwitch) | `ip proto 47` |
| `vxlan` | UDP port 4789 (RFC 7348) | `ip and udp dst port 4789` (a podoba `ip6`) |
| `geneve` | UDP port 6081 (RFC 8926) | `ip and udp dst port 6081` (a podoba `ip6`) |

Voliteľné zoznamy povolených:

- `--erspan-session <ID>` (opakovateľné, 0-1023): analyzujú sa iba zrkadlové relácie s týmito id relácií ERSPAN.
  Všetko ostatné sa zahodí a spočíta ako `filtered`.
- `--tunnel-vni <VNI>` (opakovateľné, 0-16777215): to isté pre sieťové identifikátory VXLAN a Geneve.
- `--tunnel-source <IP or CIDR>` (opakovateľné): rozbaľujú sa iba tunelové pakety, ktorých vonkajšia zdrojová adresa
  je v zozname (pôvodná adresa ERSPAN switcha, cloudové rozhranie); paket z iného zdroja sa spočíta ako `source` a
  analyzuje ako obyčajný paket, ktorým je, takže sa ukáže ako spojenie zariadenia, ktoré ho poslalo (od 4.10.1;
  predtým sa preskočil).
- `--tunnel-dest <IP or CIDR>` (opakovateľné, od 4.10.1): rozbaľujú sa iba tunelové pakety poslané na adresu v
  zozname, zvyčajne na vlastnú adresu kolektora; pakety na iné adresy sú obyčajná prevádzka. Nastavte ho, keď DENIS
  vidí aj tunely iných, napríklad na zrkadlovom porte.

**Tunel sa neautentifikuje.** Bez týchto zoznamov DENIS rozbalí každý GRE alebo VXLAN paket zapnutých druhov, ktorý
jeho zachytávanie vidí, nech je poslaný na akúkoľvek adresu, nielen pakety na adresu kolektora. Kto dokáže dostať taký paket tam, kde ho zachytávanie vidí, môže vložiť rámce, ktoré DENIS analyzuje ako zrkadlenú prevádzku: vymyslené zariadenie,
falošnú ARP odpoveď alebo DHCP odpoveď. Stav vám to pripomína, kým je tunel zapnutý a `--tunnel-source` nie je
nastavený. Miestny zrkadlový port má rovnakú dôveru iba voči tým, ktorí sa vedia zapojiť do sledovanej siete. Nastavte
`--tunnel-source` na adresu odosielateľa (adresu môže sfalšovať zariadenie v tej istej sieti, preto nastavte aj
`--tunnel-dest`) a obmedzte aj firewallom, kto sa ku kolektoru dostane (a v cloude bezpečnostnou skupinou alebo
network security group, ktorá povoľuje UDP 4789 iba zo zdroja zrkadla).

Pri `run` **Nastavenia > Zachytávanie > Sieťové rozhranie > Rozšírené > Zrkadlové tunely (ERSPAN, VXLAN)** zapína a
vypína tie isté štyri druhy. Uložená voľba vyhráva nad príkazovým riadkom (aj uložené „žiadne“); uplatní sa po
reštarte DENIS, rovnako ako voľba rozhrania, pretože filter jadra sa zostavuje pri otvorení zachytávania. Zoznamy
povolených relácií, VNI, zdrojov a cieľov sú iba na príkazovom riadku.

Na vonkajšie pakety IPv6 sa pozerá iba s `--ipv6`. Tunel sa dekóduje na každom zachytávacom rozhraní (hlavnom aj na
každom `--mirror-iface`); aby sa zrkadlená prevádzka účtovala ako toky alebo dekódovala ako priemyselné protokoly,
potrebuje zachytávanie široký filter, ako pri akomkoľvek zrkadle (`--flows`, zrkadlové rozhranie alebo
`--profile ot`).

### Čo presne sa prijíma

Všetko ostatné na týchto protokoloch sa počíta ako zahodené, nikdy sa neodhaduje.

- **Vonkajší**: Ethernet (prehliadajú sa najviac dva VLAN tagy), potom IPv4, alebo IPv6 s `--ipv6` a bez rozširujúcej
  hlavičky okrem fragmentačnej. Protokol 47 (GRE) alebo UDP.
- **GRE** (RFC 2784 s poľami kľúča a poradia RFC 2890): polia kontrolného súčtu, kľúča a poradia sa preskočia podľa
  svojich príznakových bitov a prítomný kontrolný súčet sa overí (nesprávny sa zahodí ako `checksum`; na zázname
  skrátenom dĺžkou snímky ho overiť nemožno). Bit smerovania, bit striktnej zdrojovej cesty, bity riadenia
  rekurzie a nenulová verzia GRE sa odmietajú (`unsupported`).
- **ERSPAN Type II** (GRE protokol 0x88BE): 8-bajtová hlavička, ktorej pole verzie musí byť 1 (inak `version`);
  čítajú sa 10-bitové id relácie a bit skrátenia. Nasleduje zrkadlený ethernetový rámec.
- **ERSPAN Type III** (GRE protokol 0x22EB): 12-bajtová hlavička, ktorej pole verzie musí byť 2, typ rámca musí byť 0
  (Ethernet; typ 2, IP paket bez hlavičky Ethernet, je `unsupported`), 8-bajtová platformová podhlavička, keď je
  nastavený bit O, potom ethernetový rámec. Smer (vstup alebo výstup) sa číta, ale nepoužíva.
- **ERSPAN „Type I“** (GRE paket s protokolom 0x88BE bez akejkoľvek hlavičky ERSPAN) sa **neprijíma**: nedá sa
  odlíšiť od poškodenej hlavičky Type II a nie je po ruke špecifikácia, podľa ktorej by sa to overilo.
- **Obyčajný GRE** (`gre`, protokol 0x6558): ethernetový rámec nasleduje priamo za hlavičkou GRE.
- **VXLAN**: bajt príznakov 0x08 (VNI platné) alebo 0x88 (s bitom skupinovej politiky); rezervované bajty sa
  ignorujú, ako vyžaduje RFC 7348; čokoľvek iné (VXLAN-GPE, rezervované príznakové bity) je `unsupported`.
  Kontrolný súčet UDP sa neoveruje (odosielatelia VXLAN bežne posielajú 0).
- **Geneve**: verzia 0, typ protokolu 0x6558, voľby sa preskočia podľa ich dĺžky; rámec OAM alebo rámec s bitom
  kritických volieb je `unsupported` (ich význam sa nechápe, takže sa obsah rámca neodhaduje).
- **Značkovacie pakety ERSPAN** (UDP 8880, prvé bajty 00 40 22 eb), ktoré switch Cisco Nexus posiela popri svojich
  reláciách, nesú časovú značku, nie zrkadlený rámec: počítajú sa ako `marker`. (Rozpoznané z dvoch záznamov Nexus na
  wiki Wiresharku; rozloženie polí nie je zdokumentované nikde, kde by to DENIS mohol overiť, takže sa porovnáva iba
  táto predpona.)
- **Hranice**: zrkadlený rámec musí mať najmenej 14 a najviac 9 216 bajtov (`inner_size`); každé pole dĺžky sa
  kontroluje proti paketu a proti dĺžke na linke, ktorú zachytávanie hlási („klamúca“ dĺžka je `malformed`); vonkajší
  paket, ktorý je IP **fragment**, sa neskladá (`fragment`; neskoršie fragmenty datagramu nehovoria, čo nesú: so zoznamom zdrojov alebo cieľov vyššie
  sa preskočí každý neskorší fragment GRE alebo UDP z adries a na adresy v zoznamoch; bez zoznamu iba fragmenty datagramu,
  ktorého prvý fragment bol tunelový paket, a ostatné sa čítajú ako bežná prevádzka (4.10.1)); na paket sa nič nealokuje.

### Počítadlá, Stav a metriky

`/metrics` (formát Prometheus, ako ostatné metriky `denis_`):

| Metrika | Význam |
| --- | --- |
| `denis_tunnel_frames_total{kind}` | zrkadlené rámce rozbalené a analyzované; `kind` je `erspan2`, `erspan3`, `gre`, `vxlan`, `geneve` |
| `denis_tunnel_dropped_total{reason}` | preskočené tunelové pakety: `fragment`, `malformed`, `unsupported`, `version`, `checksum`, `filtered`, `inner_size`, `nested`, `marker`; a `source`, ktorý sa tu počíta, ale analyzuje sa ako obyčajný paket |
| `denis_tunnel_session_frames{kind,session}` | rámce na id relácie ERSPAN alebo VNI VXLAN/Geneve od spustenia (sleduje sa najviac 1 024 relácií; ďalšie sa neuvádzajú) |
| `denis_tunnel_seen_while_off_total{kind}` | pakety ERSPAN alebo VXLAN, ktoré prišli, kým bol ten dekodér vypnutý |

Stránka Stav to povie, keď tunelová prevádzka dôjde ku kolektoru, kým je vypnutá („GRE/ERSPAN traffic is reaching this
collector, but decoding of it is switched off ... --tunnel-mirror erspan“), keď stály podiel tunelových paketov
prichádza fragmentovaný (pozri MTU nižšie), a keď sa rozbaľujú tunely od ktoréhokoľvek odosielateľa.

`denis replay capture.pcap` dekóduje každý druh tunela nájdený v súbore zachytávania a vypíše riadok „mirror
tunnels: N mirrored frames decoded, M tunnel packets skipped (...)“. Záznam urobený cez
`tcpdump -i eth0 -w erspan.pcap 'ip proto 47 or udp port 4789'` na kolektore sa prehrá ako zrkadlená sieť.

### Ktoré rozhranie a čo kolektor potrebuje

- Tunel je adresovaný na **IP adresu kolektora**. Zdroj zrkadla k nej musí vedieť smerovať. Zachytávajte na
  rozhraní, ktoré tú adresu vlastní: zvyčajne tá istá sieťová karta ako `--iface`, obyčajné rozhranie, nie zrkadlový
  port. Promiskuitný režim nepotrebuje (pakety sú adresované jemu); DENIS oň aj tak požiada, kde to ovládač
  dovoľuje.
- Jadro kolektora na GRE ani VXLAN nepočúva, takže na každý paket odpovie switchu ICMP „protocol/port unreachable“.
  Zachytávanie prebieha pred firewallom, takže ich zahodením sa nič nestratí a odpovede sa zastavia:

      iptables -I INPUT -p gre -j DROP
      iptables -I INPUT -p udp --dport 4789 -j DROP

- Zrkadlové rozhranie bez IP adresy (`--mirror-iface`, pre miestny SPAN) tunel prijať nemôže: použite rozhranie,
  ktoré adresu má.
- ERSPAN potrebuje zrkadlenú prevádzku každej relácie, ktorú switch posiela (na jeden kolektor môže ísť viac
  relácií, odlíšených id relácie a zdrojovou adresou).

### MTU a fragmentácia

Tunel pridá ku každému zrkadlenému rámcu hlavičku: ERSPAN Type II je 20 (IPv4) + 8 (GRE s číslom poradia) + 8
(ERSPAN) = **36 bajtov** navyše k zrkadlenému ethernetovému rámcu, Type III 40 alebo 48, VXLAN 20 + 8 + 8 = 36 (50 s
vonkajšou hlavičkou Ethernet, číslo, ktoré uvádzajú výrobcovia). Zrkadlený rámec s 1 514 bajtmi sa preto stane
paketom asi 1 550 bajtov, ktorý sa nezmestí do bežnej cesty s 1 500 bajtmi. Čo potom nastane, závisí od
odosielateľa: vonkajší paket fragmentuje (DENIS fragmenty **neskladá**, takže tieto rámce sa stratia a počítajú ako
`fragment`), alebo zrkadlený rámec skráti (bit ERSPAN `T`), alebo ho zahodí.

Opravte to na ceste: zvýšte MTU medzi zdrojom zrkadla a kolektorom aspoň o 60 bajtov nad najväčší zrkadlený rámec
(čistým riešením sú 9 000-bajtové jumbo rámce od konca po koniec), alebo povedzte switchu, aby zrkadlené rámce
skracoval tam, kde vie (mnohé zdroje ERSPAN majú nastavenie `mtu` alebo skrátenia; zariadenie identifikujú
hlavičky). Samotné zachytávanie si ponecháva prvých 1 600 bajtov každého paketu; väčší zrkadlený rámec sa analyzuje
z prvej časti a jeho plná dĺžka sa stále počíta z vonkajších hlavičiek.

### Priepustnosť

Každý zrkadlený bajt príde znova ako bajty tunela plus asi 50 bajtov na rámec, na bežnej sieťovej karte. Port
10 Gbit/s zrkadlený na kartu kolektora 1 Gbit/s stráca pakety a strata je na switchi tichá; DENIS ukazuje
zahodenia jadra na stránke Stav. Merajte pomocou `examples/tunnel_decap_bench.rs`
(`cargo run --release --example tunnel_decap_bench`): rozbalenie rámca stojí malý násobok ceny pozretia sa na
obyčajný. Uprednostnite zrkadlenie portov, ktoré potrebujete (uplinky, porty serverov), nie všetkého, a keď switch
posiela na jeden kolektor viac relácií, použite zoznam povolených relácií.

### Nastavenie odosielateľa

Každý príklad overte podľa dokumentácie svojho firmvéru: syntax sa medzi vydaniami a modelmi líši a tieto príklady
sa nespúšťali proti skutočnému hardvéru (pozri „Overené a neoverené“). `192.0.2.10` je kolektor, `192.0.2.1` switch.

**Cisco IOS-XE (Catalyst 9000 a iné, ktoré podporujú zdrojové relácie ERSPAN)**

    monitor session 1 type erspan-source
     source interface GigabitEthernet1/0/1
     destination
      erspan-id 100
      ip address 192.0.2.10
      origin ip address 192.0.2.1
     no shutdown

**Cisco NX-OS (Nexus)**

    monitor session 1 type erspan-source
      erspan-id 100
      vrf default
      destination ip 192.0.2.10
      source interface ethernet 1/1 both
      no shut

NX-OS na vydaniach, ktoré podporujú Type III, vyberá aj typ hlavičky na reláciu (`header-type 2` alebo `3`); obe sa
dekódujú. Switch Nexus navyše posiela značkovacie pakety (pozri vyššie).

**Arista EOS** vie na niektorých platformách zrkadliť na cieľ GRE tunela (`monitor session ... destination tunnel
mode gre ...`). Presné voľby a to, ktorý typ GRE protokolu sa posiela, sa medzi platformami líšia; **skontrolujte,
že posiela ERSPAN (GRE protokol 0x88BE) alebo obyčajný Ethernet-in-GRE (0x6558)**, a podľa toho zapnite `erspan`
alebo `gre`.

**Juniper, MikroTik, Ubiquiti, FS a iní**: nepokryté. Streaming packet-sniffera MikroTik používa TZSP (UDP 37008) a
**nie je** podporovaný. Použite zrkadlo ERSPAN alebo Ethernet-in-GRE od výrobcu, ak ho má, a v hlásení chyby povedzte
ktoré, so záznamom urobeným na kolektore:
`tcpdump -i <iface> -w erspan.pcap -c 200 'ip proto 47 or udp port 4789'`.

**Linuxový hostiteľ ako odosielateľ** (užitočné na prvý test bez switcha; dokumentujú to iproute2 a jadro):

    # ERSPAN Type II toward the collector, session id 100
    ip link add dev erspan1 type erspan local 192.0.2.1 remote 192.0.2.10 seq key 100 erspan_ver 1 erspan 123
    ip link set erspan1 up
    # mirror everything arriving on eth1 into it
    tc qdisc add dev eth1 ingress
    tc filter add dev eth1 parent ffff: matchall action mirred egress mirror dev erspan1

    # the same as plain Ethernet-in-GRE or VXLAN (VNI 42)
    ip link add dev gretap1 type gretap local 192.0.2.1 remote 192.0.2.10
    ip link add dev vxlan1 type vxlan id 42 dstport 4789 local 192.0.2.1 remote 192.0.2.10

### AWS VPC Traffic Mirroring

AWS kopíruje prevádzku zdrojového sieťového rozhrania na cieľ ako VXLAN (UDP 4789). Cieľom môže byť sieťové
rozhranie inštancie, na ktorej beží DENIS. Zdroje a ciele musia byť podporované typy inštancií (AWS dokumentuje
ktoré; v čase písania inštancie založené na Nitro).

    aws ec2 create-traffic-mirror-target --network-interface-id eni-0target...
    aws ec2 create-traffic-mirror-filter --description "all"
    aws ec2 create-traffic-mirror-filter-rule --traffic-mirror-filter-id tmf-... \
        --traffic-direction ingress --rule-number 100 --rule-action accept \
        --source-cidr-block 0.0.0.0/0 --destination-cidr-block 0.0.0.0/0
    aws ec2 create-traffic-mirror-filter-rule --traffic-mirror-filter-id tmf-... \
        --traffic-direction egress --rule-number 100 --rule-action accept \
        --source-cidr-block 0.0.0.0/0 --destination-cidr-block 0.0.0.0/0
    aws ec2 create-traffic-mirror-session --network-interface-id eni-0source... \
        --traffic-mirror-target-id tmt-... --traffic-mirror-filter-id tmf-... \
        --session-number 1 --virtual-network-id 42

Na inštancii DENIS: v jej security group povoľte prichádzajúce UDP 4789 z adresy zdroja, spustite
`denis run --iface <the target's interface> --tunnel-mirror vxlan --tunnel-vni 42 --tunnel-source <the source interface's private address>`
a pakety zahoďte vo firewalle hostiteľa ako vyššie. Čo cloudové zrkadlo ukazuje, je IP prevádzka: **vo VPC nie sú
žiadne ARP ani DHCP broadcasty**, takže DENIS sa o zrkadlenej inštancii dozvie jej toky a protokoly a (z vnútorného
rámca) adresu jej rozhrania, nie susedov. AWS pridá asi 50 bajtov na paket; pozri sekciu MTU (voľba
`--packet-length` relácie zrkadlené pakety skracuje).

### Azure virtual network TAP (vTAP)

Virtual network TAP v Azure kopíruje prevádzku sieťového rozhrania na cieľ (sieťové rozhranie alebo frontend
interného load balancera) zapuzdrenú vo VXLAN. Microsoft pre ňu dokumentuje pevný identifikátor VXLAN a dostupnosť
funkcie sa menila (preview alebo všeobecná dostupnosť podľa regiónu a času): prečítajte si aktuálnu dokumentáciu
Microsoftu a potom spustite `denis run --iface <the destination's interface> --tunnel-mirror vxlan`, pričom network
security group povolí UDP 4789 na kolektor. Rovnako ako pri AWS čakajte IP prevádzku, nie ARP ani DHCP.

## Overené a neoverené

Poctivo, v poradí istoty:

**Overené (automatizované testy a čo pokrývajú)**

- libpcap skompiluje každý reťazec filtra, ktorý DENIS zostaví, a skompilovaný filter prijíma rovnako tagované
  (802.1Q, 802.1ad, dvojité) aj netagované rámce každého protokolu a iba vonkajšie pakety každého zapnutého druhu
  tunela. Je to libpcap na neživom ethernetovom handle: **linuxová cesta VLAN offload v libpcap sa netestuje**.
- Každý parser protokolu číta ten istý rámec rovnako s 0, 1 alebo 2 VLAN tagmi a VLAN id každého (vonkajšie,
  vnútorné a pole hlavičky ERSPAN II/III) sa číta, ako hovoria unit testy.
- Ručne zostavené ERSPAN II a III (s platformovou podhlavičkou aj bez), GRE (každá kombinácia kontrolného súčtu,
  kľúča, poradia), VXLAN, Geneve (s voľbami), vonkajšie pakety IPv6, vonkajšie rámce s VLAN tagom, fragmenty, klamúce
  dĺžky, vnorené tunely, skrátenie na každom bajtovom offsete, tisíce náhodne poškodených paketov a fuzz cieľ
  (`fuzz/fuzz_targets/tunnel.rs`).
- Dva skutočné verejné záznamy: značkovacie pakety ERSPAN Cisco Nexus na wiki Wiresharku (dekodér ich rozpozná a
  nepremení na prevádzku). **Žiadny verejný záznam skutočných rámcov zapuzdrených v ERSPAN** sa na tej wiki
  nenašiel: formáty dátových paketov vyššie boli zostavené zo špecifikácie ERSPAN a implementácie jadra Linux, nie
  overené proti záznamu od výrobcu.
- `denis replay` súboru zachytávania s každým druhom tunela.

**Neoverené**

- Akýkoľvek skutočný switch, smerovač alebo cloudová služba ako odosielateľ: presné bajty, ktoré posielajú Cisco,
  Arista, AWS a Azure (hodnoty polí, použitie príznakov GRE, voliteľné polia, formát značkovania za prvými štyrmi
  bajtmi), sa overujú iba proti špecifikáciám a dokumentácii.
- Správanie klauzúl `vlan` libpcap na živom linuxovom rozhraní s VLAN offloadom aj bez neho.
- Priepustnosť na rýchlosti linky na skutočnom hardvéri (benchmark meria iba cenu rozbalenia na rámec).
- Typy rámcov ERSPAN Type III iné než Ethernet, smerovanie GRE, VXLAN-GPE, voľby Geneve: zámerne sa nedekódujú.
- Správanie pri path-MTU jednotlivých odosielateľov (fragmentovať, skrátiť alebo zahodiť).

Testy na skutočnom hardvéri sú naplánované; kým sa neurobia, berte zrkadlo od výrobcu, ktorý ste nevideli fungovať,
ako neoverené a ak sa nedekóduje, pošlite záznam (pozri vyššie).

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým tlačili na obrazovkách konzoly. Konzola ukazuje skrátenú verziu za malým tlačidlom (i)
za popisom, ktorý vysvetľuje; „Viac v dokumentácii“ v nej vedie sem.

* Zrkadlové rozhrania sú voliteľné a iba na zachytávanie: nikdy sa nesondujú a nikdy sa nepoužívajú na objavovanie. Jedno použite na zrkadlovom alebo SPAN porte switcha, aby ste videli prevádzku medzi inými zariadeniami. Ukladá sa tlačidlom Uložiť vyššie.

<!-- source-sha256: 077f2821d72869de1445097bc7f3f898bb98f5a20155c5c8f7205066a4302873 -->
