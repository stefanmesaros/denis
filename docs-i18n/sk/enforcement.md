# Vynucovanie

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/enforcement.md).*

<!-- enforcement-experimental -->
**Väčšina vynucovania je experimentálna.** Na skutočnom zariadení sú overené ovládanie portov na switchi Cisco Catalyst 2960-X (vypnutie portu, jeho presun do
karanténnej VLAN; tie isté dve akcie boli overené aj na Catalyst C9300 a C9200CX v pieskovisku Cisco DevNet) a niektoré akcie štyroch konektorov: UniFi na Cloud Gateway Ultra
(zablokovanie zariadenia firewallovou politikou, zablokovanie toku), FortiGate na 40F (zablokovanie zariadenia, zablokovanie toku, karanténa, ukončenie relácií), Palo Alto na
PA-220 (zablokovanie zariadenia a karanténa cez dynamickú skupinu adries, zablokovanie toku, ukončenie relácií) a MikroTik na E50UG (zablokovanie toku, karanténa
podľa adresy), každá aj so svojím uvoľnením (pozri tabuľku nižšie). Každá iná akcia bola otestovaná len proti lokálnej
simulácii zdokumentovaného rozhrania výrobcu. Akcia môže zariadenie odrezať od vašej siete a chyba vo vlastnom nastavení karantény môže odrezať
viac, než ste zamýšľali. Každý konektor najprv vyskúšajte na zariadení, ktoré môžete stratiť, a uvoľnite ho, aby ste overili cestu späť.
<!-- /enforcement-experimental -->

Vynucovanie je časť DENIS, ktorá niečo mení vo vašej sieti: blokuje zariadenie, dáva ho do karantény, vypína port
switcha alebo ukončuje jeho relácie. Všetko ostatné v DENIS sa len pozerá. Vynucovanie je **predvolene vypnuté**, funguje len
cez zariadenia, ktoré ste zámerne pripojili, a každá akcia je rozhodnutím jedného prihláseného administrátora, ktoré sa mu pred
vykonaním zobrazí celé a potom sa zaznamená.

Táto stránka vysvetľuje, ako vynucovanie funguje, čo ktorá akcia robí a čo nerobí, čo musíte pripraviť na svojej strane a
čo je dnes k dispozícii. Nastavenie každého typu zariadenia je na vlastnej stránke, uvedenej na konci.

*Skontrolované proti kódu 2026-10-13, po zlúčení posledného balíka výrobcu.*

## Čo je dnes k dispozícii

* **Porty switchov cez SNMP.** Vypnutie portu a presun portu do karanténnej VLAN sú overené na Cisco Catalyst
  2960-X (IOS 15.2(7)E4, SNMPv2c a SNMPv3). Na D-Link DGS-1100 funguje len vypnutie a zapnutie portu; tento model nevie
  povedať, ktoré zariadenie je na ktorom porte. Pozri [Ovládanie portov cez SNMP](nac/snmp.md) a [Switche](switches.md#vypnutie-portu).
  Od verzie 4.3 sa dá čítať aj akýkoľvek iný spravovateľný switch so štandardným SNMP a jeho akcie vypnutia portu a karanténnej VLAN
  existujú ako **experimentálne**: predvolene vypnuté, najprv vyžadujú test zápisu a boli otestované len proti simulovaným switchom
  ([podrobnosti](switches.md#akýkoľvek-spravovateľný-switch-so-štandardným-snmp-experimentálny-43)).
* **Blokovanie, karanténa a ukončenie relácií cez konektory** (firewally, UniFi, Meraki, AWS, Azure, NSX-T,
  Hyper-V, Proxmox, RADIUS Disconnect), všeobecnou cestou nižšie.
  Niektoré akcie UniFi, FortiGate, Palo Alto a MikroTik sú overené na skutočných zariadeniach (ktoré, hovorí tabuľka nižšie);
  ostatné konektory sú experimentálne.
* **Všeobecná cesta** s plánmi, trvaniami, vypršaním, oprávneniami pre jednotlivé akcie, účtovnou knihou a API
  (`/api/nac/actions/...`) je postavená na serveri a **je na nej teraz všetkých 22 druhov konektorov** (blokovanie tokov, karanténa,
  ukončenie relácií a, tam, kde ich zariadenie má, akcie s portmi; pre SNMP overené na switchi Cisco, po jednotlivých
  akciách overené na UniFi, FortiGate, Palo Alto a MikroTik, pre ostatné experimentálne). V
  konzole sa k nej dostanete tlačidlom **Reagovať…** pri zariadení, incidente, porte switcha alebo spojení, ktoré otvorí dialóg reakcie
  (pozri [Reagovať](#reagovať) a [Dialóg plánu](#dialóg-plánu)), a cez API.

## Otestované na skutočnom zariadení

| Zariadenie | Otestované | Stav |
|---|---|---|
| Cisco Catalyst 2960-X (WS-C2960X-48TS-L, IOS 15.2(7)E4), SNMPv2c a SNMPv3 | čítanie, vypnutie portu, karanténna VLAN, uvoľnenie, predĺženie, odmietnutie uplinku (od 4.2 upozornenie, ktoré treba ručne zaškrtnúť, na switchi zatiaľ nevyskúšané), umiestnenie cez LLDP | **Overené** ([nastavenie](nac/snmp.md#rýchle-nastavenie-cisco-catalyst-2960-x)) |
| D-Link DGS-1100-08V2 (firmvér 1.00.015), SNMPv2c | čítanie, vypnutie a zapnutie portu; bez tabuľky preposielania, bez LLDP, bez VLAN cez SNMP (obmedzenie modelu, zariadenia sa umiestňujú ručne) | **Čiastočne otestované**: vypnutie a zapnutie portu funguje; ručné umiestnenie je experimentálne ([nastavenie](nac/snmp.md#rýchle-nastavenie-d-link-dgs-1100)) |
| Fortinet FortiGate 40F (FortiOS 7.2.3) | zablokovanie zariadenia (skupina adries, ručné uvoľnenie za 3 s), blokovanie toku (účinok aj uvoľnenie okamžite), vypršanie, predĺženie, Ukončiť jeho relácie (otvorená relácia SSH prerušená za 1-2 s), karanténa cez skupinu adries (naskočí okamžite, webový prístup zablokovaný, uvoľnená po 5 minútach a prevádzka späť do 1 s), upratanie | **Overené** pre tieto akcie; neotestované: IPv6, HA, režim VDOM ([nastavenie](nac/fortigate.md#rýchle-nastavenie-približne-10-minút)) |
| MikroTik E50UG (RouterOS 7.21.4) | zablokovanie zariadenia, zablokovanie toku, karanténa podľa adresy, odstránenie spojení (s predpokladmi), uvoľnenie, vypršanie, predĺženie; s hAP ax lite za ním: zablokovanie a odpojenie Wi-Fi klienta cez CAPsMAN | **Overené** pre tieto akcie; neotestované: vypnutie portu, IPv6 ([nastavenie](nac/mikrotik.md#rýchle-nastavenie-približne-10-minút)) |
| Palo Alto PA-220 (PAN-OS 10.1.14-h9) | test pripojenia, zablokovanie zariadenia cez dynamickú skupinu adries (bez commitu, v účinnosti do 10 s, uvoľnené za 8 s), zablokovanie toku statickým zakazujúcim pravidlom a commitom (predčasné uvoľnenie asi 2,5 minúty), automatické vypršanie, predĺženie, Ukončiť jeho relácie (otvorená relácia SSH zrušená, Hotovo za 3 s), karanténa cez dynamickú skupinu (dnu aj von asi za 10 s), tag prežíva reštart firewallu s aktívnym blokovaním | **Overené** pre tieto akcie; neotestované: blokovanie cez statickú skupinu adries, karanténa cez statickú skupinu, opätovná registrácia strateného tagu, HA, IPv6 ([nastavenie](nac/paloalto.md)) |
| Ubiquiti UniFi Cloud Gateway Ultra (UniFi OS 5.1.33, Network 10.6.106), API kľúč | zablokovanie zariadenia (firewallová politika), zablokovanie toku, uvoľnenie ručne, predčasne aj pri vypršaní; s prístupovým bodom nanoHD v laboratóriu majiteľa, 29. októbra 2026, **len pre bezdrôtových klientov**: blokovanie podľa MAC klienta (telefón sa nevedel znova pripojiť; uvoľnené ručne; automatické vypršanie po 5 minútach) a odpojenie bezdrôtového klienta | **Overené** pre tieto akcie; neoverené: blokovanie drôtového klienta podľa MAC, akcie s portmi ([nastavenie](nac/unifi.md)) |
| Cisco Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) a C9200CX-12P-2X2G (IOS XE 26.02.1, SNMPv3), pieskovisko Cisco DevNet, 29. októbra 2026 | čítanie, test zápisu, vypnutie portu a uvoľnenie, karanténna VLAN a uvoľnenie, každé potvrdené spätným prečítaním switcha; do testovacieho portu nebol zapojený žiadny klient | **Overené v pieskovisku** (tie isté metódy sú overené na 2960-X); neotestované: prevádzka klienta, stacky, odmietnutia LAG a trunku, LLDP |
| Cisco FTD 7.0.1-84 cez FDM, pieskovisko Cisco DevNet, 29. októbra 2026 (virtuálne) | test pripojenia, zablokovanie zariadenia cez skupinu sietí vrátane nasadenia, uvoľnenie, upratanie | **Overené v pieskovisku**, virtuálne zariadenie, nie skutočné; každá iná akcia FDM je experimentálna ([nastavenie](nac/ftd_fdm.md)) |
| Cisco Secure Firewall Management Center 7.7.12 cez FMC, pieskovisko Cisco DevNet, 29. októbra 2026 (virtuálne) | prihlásenie, výpisy, dynamické objekty, zablokovanie zariadenia cez dynamický objekt a uvoľnenie (pozri stránku konektora) | **Overené v pieskovisku**, virtuálne zariadenie, nie skutočné; každá iná akcia FMC je experimentálna ([nastavenie](nac/ftd_fmc.md)) |
| Amazon Web Services, laboratórny účet (eu-central-1), 3. novembra 2026 | zablokovanie servera cez izolačnú skupinu, karanténa výmenou jeho bezpečnostných skupín, uvoľnenie pri vypršaní, odmietnutie adresy bez servera a chránených serverov a sietí | **Overené** pre tieto akcie, v cloudovom laboratóriu ([nastavenie](nac/aws.md)) |
| Kontrolér TP-Link Omada 5.15.24.19 s ER605 a EAP110 | čítanie a vlastné blokovanie klienta v kontroléri; **zablokovanie a uvoľnenie cez DENIS sa zatiaľ nevyskúšali** | Blokovanie klienta nepotrebuje žiadne laboratórne nastavenie; čo sa vyskúšalo, je na [jeho stránke](nac/omada.md) |

Matica nižšie hovorí po jednotlivých akciách, čo je *Built* a čo je *Experimental*.

**Overenie je po jednotlivých akciách** (4.2). Akcia overená na skutočnom zariadení nemá značku *Experimentálny* a nepotrebuje ani
*Povoliť experimentálne konektory (laboratórne použitie)*, ani *Povoliť experimentálne akcie (laboratórne použitie)*, na základe
rozhodnutia majiteľa. Ostatné akcie toho istého konektora značku a laboratórne nastavenia zachovávajú: pri UniFi blokovanie podľa MAC pre klienta,
ktorý nie je bezdrôtový, a akcie s portmi; FortiGate už žiadne nemá; pri Palo Alto
blokovanie cez statickú skupinu adries, statická karanténna skupina a blokovanie domény; pri MikroTik vypnutie portu a
blokovanie domény. Značka *Experimentálny* sa v dialógu reakcie objaví ako štítok v nadpise, v hodnote *Cez* a pri metóde, ktorá je
v zozname *Cez* experimentálna, a len tam, kde platí.

## Matica schopností

*Napísaná z tabuliek schopností v kóde (`CAPS` v každom `src/nac_*.rs`) nástrojom `tools/gen-enforcement-matrix.py`; test zlyhá, keď sa tabuľka nižšie líši od toho, čo generátor zapíše.* Stavy:

* **Built**: kód existuje a bol overený na skutočnom zariadení. Metóda označená *(sandbox only)* bola overená v pieskovisku výrobcu na virtuálnom zariadení, nie na fyzickom: už nie je experimentálna a nepotrebuje laboratórny prepínač, ale pre hardvér sa to netvrdí.
* **Experimental**: kód existuje a nebol overený na skutočnom zariadení. Potrebuje laboratórne prepínače.
* **Not built**: konektor to v tejto verzii zatiaľ nerobí.
* **Unsupported**: zariadenie alebo jeho rozhranie to nedokáže poctivo urobiť, preto to DENIS neponúka. Zobrazuje sa ako
  nedostupné a nikdy sa nepredstiera.

Každá bunka tiež uvádza metódu, teda názov DENIS pre spôsob, ako sa akcia vykoná. Kde má konektor pre jednu akciu dve metódy
(napríklad karanténa pri MikroTik, Meraki a Palo Alto), sú uvedené obe s vlastným stavom. „Built“ a „Experimental“ znamenajú, že kód existuje; každý
konektor ponúka svoje akcie cez cestu plán a použitie (pozri *Čo je dnes k dispozícii*).

<!-- matrix:begin -->

| Konektor | Zablokovať zariadenie | Zablokovať tok | Zablokovať doménu | Karanténa | Vypnúť port | Ukončiť relácie |
|---|---|---|---|---|---|---|
| [SNMP v2c & v3 (port shutdown & quarantine VLAN)](nac/snmp.md) | Unsupported | Unsupported | Unsupported | Built: `access_vlan` | Built: `if_admin_status` | Unsupported |
| [Fortinet FortiGate](nac/fortigate.md) | Built: `address_group` | Built: `deny_rule` | Experimental: `fqdn_group` | Built: `quarantine_group` | Unsupported | Built: `session_clear` |
| [Palo Alto PAN-OS](nac/paloalto.md) | Built: `dynamic_group`; Experimental: `address_group` | Built: `deny_rule` | Experimental: `url_category` | Built: `quarantine_dynamic_group`; Experimental: `quarantine_group` | Unsupported | Built: `session_clear` |
| [OPNsense](nac/opnsense.md) | Experimental: `alias` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_alias` | Unsupported | Experimental: `state_kill` |
| [SonicWall](nac/sonicwall.md) | Experimental: `address_group` | Unsupported | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Check Point](nac/checkpoint.md) | Experimental: `group` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Juniper SRX](nac/juniper.md) | Experimental: `address_set` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_set` | Unsupported | Experimental: `session_clear` |
| [WatchGuard Firebox](nac/watchguard.md) | Experimental: `blocked_sites` | Unsupported | Not built: `name_block` | Unsupported | Unsupported | Unsupported |
| [MikroTik RouterOS](nac/mikrotik.md) | Built: `address_list`, `block_client_mac` | Built: `deny_rule` | Experimental: `dns_static` | Built: `quarantine_list`; Not built: `access_vlan` | Experimental: `ethernet_disable` | Built: `disconnect_client`, `conntrack_remove` |
| [Ubiquiti UniFi](nac/unifi.md) | Built: `fw_policy`, `block_sta` | Built: `fw_flow` | Unsupported | Experimental: `port_profile` | Experimental: `port_disable` | Built: `kick_sta` |
| [Cisco Meraki](nac/meraki.md) | Experimental: `client_policy_blocked` | Unsupported | Unsupported | Experimental: `group_policy`; Not built: `access_vlan` | Experimental: `port_disable` | Unsupported |
| [TP-Link Omada](nac/omada.md) | Built: `client_block` | Unsupported | Unsupported | Not built: `client_vlan` | Not built: `port_disable` | Unsupported |
| [Cisco Catalyst 9800 wireless controller (WLC)](nac/ciscowlc.md) | Unsupported | Unsupported | Unsupported | Unsupported | Unsupported | Experimental: `client_delete` |
| [Cisco Adaptive Security Appliance (ASA)](nac/asa.md) | Experimental: `object_group` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Experimental: `clear_conn` |
| [Cisco Secure Firewall Device Manager (FDM)](nac/ftd_fdm.md) | Built: `network_group (sandbox only)` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Cisco Secure Firewall Management Center (FMC)](nac/ftd_fmc.md) | Built: `dynamic_object (sandbox only)`; Experimental: `network_group` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_dynamic_object`, `quarantine_network_group` | Unsupported | Unsupported |
| [VMware NSX-T Data Center (NSX-T)](nac/nsx.md) | Experimental: `dfw_group` | Experimental: `deny_rule` | Unsupported | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Amazon Web Services security groups (AWS)](nac/aws.md) | Built: `isolation_sg` | Unsupported | Unsupported | Built: `security_group_swap` | Unsupported | Unsupported |
| [Microsoft Azure network security groups (NSG)](nac/azure.md) | Experimental: `isolation_nsg` | Experimental: `deny_rule` | Unsupported | Experimental: `nsg_swap` | Unsupported | Unsupported |
| [Microsoft Hyper-V](nac/hyperv.md) | Experimental: `port_acl_deny_all` | Experimental: `deny_rule` | Unsupported | Experimental: `access_vlan` | Experimental: `vnic_disconnect` | Unsupported |
| [Proxmox Virtual Environment (VE)](nac/proxmox.md) | Experimental: `vm_firewall_drop` | Experimental: `deny_rule` | Unsupported | Experimental: `quarantine_ipset` | Experimental: `link_down` | Unsupported |
| [RADIUS Change of Authorization (CoA)](nac/radius_coa.md) | Unsupported | Unsupported | Unsupported | Unsupported | Unsupported | Experimental: `radius_disconnect`, `radius_disconnect_session` |

Zo 132 buniek (22 konektorov, 6 akcií; bunka s dvoma metódami sa počíta podľa lepšej): 22 je Built, 47 Experimental, 10 Not built a 53 Unsupported.
22 z 22 konektorov má kód aspoň pre jednu akciu.

<!-- matrix:end -->

`block_client_mac` a `disconnect_client` pri MikroTik sú overené na novom zásobníku `wifi` (jeden prístupový bod pod
správcom CAPsMAN, 4.5). Klient na staršom balíku `wireless` alebo na staršom CAPsMAN nie je podporovaný a je odmietnutý,
ak nie sú zapnuté oba laboratórne prepínače ([MikroTik](nac/mikrotik.md)).

Prečo je v bunke Unsupported, stručne:

* **Firewall, SRX, NSX-T ani cloudová služba nemajú prístupový port**, preto sa *Vypnúť port* neponúka. Ani cloudová inštancia nemá
  port switcha.
* **Switch** nedokáže na porte zablokovať jedno zariadenie a cez štandardné tabuľky, ktoré DENIS používa, neposkytuje žiadne filtrovanie prevádzky;
  vypnutím a zapnutím portu sa neukončia relácie jedného zariadenia.
* Skupiny zabezpečenia **AWS** prevádzku len povoľujú, takže neudržia zakazujúce pravidlo.
* **Meraki** nahrádza celý zoznam firewallových pravidiel MX jedným volaním a DENIS neprepisuje pravidlá, ktoré nevlastní. Meraki
  nedokumentuje žiadny spôsob, ako ukončiť reláciu.
* **Zablokovať doménu**: switch, cloudová skupina zabezpečenia, hypervízor ani RADIUS nepoznajú názvy hostiteľov; UniFi a Omada sa neponúkajú, lebo DENIS nenašiel žiadne zdokumentované rozhranie na vytvorenie pravidla s názvom (pozri *Blokovanie podľa doménového mena*); ostatné firewally zatiaľ nie sú postavené.
* **WatchGuard** Blocked Sites funguje len po adresách a cez rozhranie, ktoré DENIS používa, neponúka žiadnu skupinu, na ktorú by sa mohol
  administrátor odkázať.
* **RADIUS** Disconnect ukončí reláciu a nie je to blokovanie, RADIUS nevie filtrovať prevádzku a karanténu cez CoA pri ďalšom prihlásení
  znova uplatní server RADIUS, takže skutočná karanténa patrí do vášho servera politík.
* Kde rozhranie neponúka ukončenie relácie (SonicWall, Check Point, FDM, FMC, NSX-T, Hyper-V, Proxmox, AWS, Azure), *Ukončiť
  relácie* sa neponúka.

## Blokovanie podľa doménového mena (4.5, experimentálne)

*Zablokovať doménu* (`block_domain`) zabráni každému zariadeniu za firewallom alebo routerom dostať sa na **meno** (`example.com`, voliteľne „a
pod ním“: `www.example.com`, `cdn.example.com` ...). Je určené pre mená na jednom z vašich vlastných zoznamov hrozieb (*Upozorniť a pripraviť blokovanie*, pozri
[Zoznamy hrozieb](threat-lists.md)) a pre meno, ktoré napíšete alebo vyberiete v reakcii. **Všetko tu je experimentálne: blokovanie mena
ani jedného konektora nebolo vyskúšané na skutočnom zariadení** (len na simulovaných zariadeniach DENIS), takže každé potrebuje oba laboratórne prepínače a žiadny riadok
overenej tabuľky ho neuvádza.

**Ide o politiku pre celú sieť, nie o blokovanie jedného zariadenia.** Plán to hovorí jasnými slovami („Všetky zariadenia za týmto firewallom“):
blokovanie nezávisí od toho, ktoré zariadenie meno navštívilo. Použitie vyžaduje oprávnenie **blokovať spojenia** (blokovanie mena je
pravidlo rovnakého druhu ako blokovanie spojenia; samostatné oprávnenie neexistuje), znova heslo, dôvod, časový limit,
núdzový vypínač, hodinový limit a laboratórne prepínače, presne ako každá iná akcia. Uvoľnenie, vypršanie a upratanie zvyškov fungujú ako
pri ostatných: objekty nesú meno `denis-<tag>-<id>` a značku v komentári alebo popise a nachádzajú sa znova ako
osirelé.

| Konektor | Ako (metóda) | Dôkaz |
|---|---|---|
| FortiGate | `fqdn_group`: objekt adresy typu `fqdn` (a pri „a pod ním“ objekt `wildcard-fqdn` `*.name`) v skupine adries, ktorú ste vytvorili **vy** a používate ju ako cieľ vlastnej zakazujúcej politiky. Potrebuje nastavenie *Domain block address group*. | zdokumentované (typy adries FortiOS); neoverené |
| Palo Alto PAN-OS | `url_category`: vlastná kategória URL `denis-<tag>-<id>` a zakazujúce bezpečnostné pravidlo úplne hore, ktoré ju používa, potom commit (rovnaké pravidlá pre ohraničený commit ako pri blokovaní toku; potrebuje *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle*). | najlepší odhad (položky vlastnej kategórie URL a `*.` pre subdomény); neoverené |
| MikroTik RouterOS | `dns_static`: statický záznam DNS (`type=FWD`, `match-subdomain`, `address-list` = vlastný zoznam mien DENIS `<block list>-names`), takže adresy, ktoré sa router pre meno naučí, idú do tohto zoznamu; reťazec DENIS s rovnakým menom zahadzuje prevádzku **na** ne, okrem súkromných, interných a chránených adries a DNS resolverov. Potrebuje *Allow DENIS to create deny rules*. | najlepší odhad (`address-list` na statickom zázname DNS); neoverené |
| UniFi | **Neponúka sa.** Konzola má vo firewallových politikách porovnávanie domény, ale DENIS v rozhraní, ktoré používa, nenašiel dokumentáciu tohto poľa; názvy polí by boli najlepší odhad. | zdokumentované, že konzola to vie; rozhranie zdokumentované nie je |
| TP-Link Omada | **Neponúka sa.** Filtrovanie URL je nastavenie kontroléra; DENIS nenašiel žiadne zdokumentované volanie rozhrania, ktoré by takéto pravidlo vytvorilo. | najlepší odhad, že žiadne zdokumentované nie je |
| Každý iný konektor | Neponúka sa (OPNsense, Check Point, Juniper, SonicWall, WatchGuard, ASA, FTD: *not built*; switche, cloudy, hypervízory, RADIUS: v tejto vrstve pojem mena neexistuje). | |

**FortiGate a MikroTik blokujú meno podľa jeho adries.** Oba premenia meno na adresy, na ktoré sa prekladá, takže plán meno
preloží teraz a blokovanie odmietne, keď je niektorá odpoveď adresou, ktorú DENIS nikdy neblokuje (súkromná, interná alebo špeciálna, chránená
adresa, adresa DENIS, administrátora alebo vlastného zariadenia, DNS resolver), a adresy vymenuje. Plán hovorí, že adresy
sa po použití blokovania môžu zmeniť. Na MikroTik reťazec DENIS tieto adresy nikdy nezahodí ani neskôr; na FortiGate je neskoršia odpoveď
vecou samotného FortiOS (pozri [FortiGate](nac/fortigate.md)). PAN-OS porovnáva meno v kategórii URL a netýka sa ho to.
Kým je takéto blokovanie v platnosti, hodinová kontrola akcií meno prekladá znova (resolver, ktorý do niekoľkých
sekúnd neodpovie, znamená na túto hodinu „nevie určiť“; kontrola, ktorá trvá dlho, pokračuje ďalšími menami v nasledujúcu hodinu). Keď sa
meno teraz preloží na adresu, ktorú DENIS nikdy neblokuje, DENIS to povie v oznámení, raz pre každú množinu adries. Blokovanie zostáva
v platnosti, kým ho neuvoľní človek (oznámenie to hovorí), nech ho vytvoril ktokoľvek: človek, pravidlo alebo autopilot. DENIS ho kvôli tomu sám
nikdy nezruší; ručné uvoľnenie je vždy možné a časovo obmedzené blokovanie sa aj tak skončí po uplynutí času.

Čo blokovanie mena **nerobí**: funguje na mene, o ktoré zariadenie požiada. Zariadenie, ktoré mená prekladá inde (DoH, DoT), používa
uloženú odpoveď, pripája sa podľa adresy alebo skrýva meno servera (ECH), sa stále môže dostať cez. Blokuje **celé sídlo, nikdy nie cestu**: webovú
adresu s cestou cez **HTTPS** nemožno zablokovať (DENIS aj firewall vidia len meno), preto je odmietnutá s touto vetou;
webová adresa s cestou cez obyčajné **HTTP** sa môže stať blokovaním len na konektore s objektom URL (PAN-OS vyššie).

**Mená, ktoré DENIS nikdy neblokuje** (každé odmietnutie povie, ktoré): vlastné koncové body DENIS pre aktualizácie, licencie a AI, mená známych verejných
DNS resolverov, mená pre správu samotného konektora, lokálne pomenovanie (`localhost`, `home.arpa` ...) a vaše **chránené mená**
(`protected_names` v `GET /api/nac` a `PUT /api/nac/settings`). Blokovanie „example.com a pod ním“ je odmietnuté aj vtedy, keď by pokrylo chránené meno. Verejná
prípona (`com`, `co.uk`) alebo jediný štítok sú odmietnuté.

**Záloha, ktorá existuje vždy: zablokovať adresy.** DENIS meno preloží teraz a ponúkne existujúce blokovanie na úrovni adries pre
adresy, ktoré dostal. Má označenie **iba adresy, môžu sa zmeniť** a uvádza, koľko iných mien videlo pasívne DNS na tých istých
adresách (obsahová sieť zdieľa jednu adresu medzi mnohými sídlami). Plán nesie dve upozornenia, ktoré zaškrtnete: že adresy sa môžu
zmeniť a (ak sú tam iné mená) že môžu byť zablokované aj tieto sídla. Zo zoznamu, keď žiadny konektor nevie zablokovať meno, je
pripraveným blokovaním blokovanie spojenia zo zariadenia, ktoré sa pýtalo, na prvú preloženú adresu.

**Zo zoznamu.** Zoznam nastavený na *Upozorniť a pripraviť blokovanie* vytvorí jedno pripravené blokovanie na (zoznam, položku) v *Čaká na vaše schválenie*,
najviac 50 naraz (otrávený zoznam nemôže zahltiť front). Nikdy sa nevykoná samo: otvoríte ho v reakcii, prečítate plán a zadáte
heslo. Zoznam nastavený na *Automatické blokovanie* (**experimentálne, predvolene vypnuté**) použije blokovanie mena sám len vtedy, keď je zapnuté *automatické
vynucovanie* s oboma laboratórnymi prepínačmi, len na konektore, ktorý blokovanie mena ponúka, najviac na automatické trvanie, v rámci
hodinového limitu automatických akcií, raz na meno za deň a nikdy, keď má plán upozornenie alebo odmietnutie (teda nikdy zálohu
adresami). Od 4.10.1 plán upozorní, keď meno **za posledných 7 dní použilo 5 alebo viac zariadení**, takže automatika také meno nechá
na človeka: môže to byť meno, s ktorým vaša sieť pracuje, alebo bol zoznam sfalšovaný. DENIS počíta zariadenia z
[pasívneho DNS](passive-dns.md); kým je vypnuté alebo ešte nič nezozbieralo, DENIS to nevie povedať a automatizácia nechá každý názov na človeka (človek to číta ako poznámku plánu). Každé automatické blokovanie sa audituje (`nac.automation.lists.run`) a oznámi sa s odkazom na vrátenie.

## Nastavenia pre blokovanie tokov na konektore

Konektor, ktorý vie zablokovať jeden tok zakazujúcim pravidlom, má vo svojom formulári ešte dve nastavenia (v časti Bezpečnosť):

* **Najviac toľko zakazujúcich pravidiel od DENIS** (`max_managed_rules`, predvolene 50, od 1 do 1000). DENIS odmietne nové blokovanie toku (kód `max_rules`), keď už na tomto konektore spravuje toľko pravidiel. Uvoľnením blokovania sa miesto uvoľní.
* **Siete, medzi ktorými tento firewall smeruje** (`routed_networks`, zoznam sietí, napríklad `10.0.0.0/24`; len na firewalloch, ktoré sedia na ceste prevádzky: MikroTik, FortiGate, PAN-OS, OPNsense, Check Point, Juniper SRX, ASA, FDM a FMC a od 4.2 aj UniFi, SonicWall a WatchGuard). Keď je nastavené a zariadenie toku nie je v žiadnej z uvedených sietí, plán zobrazí upozornenie, že pravidlo túto prevádzku možno nikdy neuvidí. Prázdne znamená, že DENIS nevie povedať, či je firewall na ceste: jeho akcie sú v dialógu reakcie uvedené pod *Ďalšie zariadenia*, nikdy sa neodporúčajú a automatizácia ich nikdy nepoužije. Hyper-V, Proxmox, Azure, AWS, NSX-T, Meraki, TP-Link Omada, Cisco Catalyst 9800 a RADIUS ho nemajú: konajú na samotnom zariadení alebo skupine a len na vlastných hosťoch alebo klientoch, ktorých DENIS vo verzii 4.2 nepozná, preto sú tiež pod *Ďalšie zariadenia* („nepozná toto zariadenie“).

Kam sa pravidlo zapíše, nie je nastavenie: každý konektor dá svoje pravidlo na prvé miesto (navrch politiky, vrstvy alebo zoznamu prístupu, ktorý uvediete v jeho formulári, alebo s najvyššou prioritou, akú zariadenie dovolí), pretože zakazujúce pravidlo pod povoľujúcim nerobí nič.

## Riešenie problémov

Keď DENIS odmietne, plán vypíše každé odmietnutie s kódom a dialóg ukáže len odmietnutie: kým platí, nič sa nedá použiť.

![Dialóg reakcie, keď DENIS odmietne: adresa je bránou siete a odmietnutie nemožno obísť](../../docs/img/respond-refused.png)

Tie bežné:

| Kód | Čo znamená a čo robiť |
|---|---|
| `enforcement_unreadable` | DENIS nedokázal prečítať, či je vynucovanie zapnuté, preto nič neblokuje. Skúste to znova; ak sa to opakuje, skontrolujte databázu. |
| `connectors_unreadable` | DENIS nedokázal prečítať nastavenia svojich konektorov, preto nič nezmenil. Skúste to znova; ak sa to opakuje, skontrolujte databázu. |
| `enforcement_off` | Núdzový vypínač je vypnutý. Administrátor ho zapne v *Nastavenia → Politika reakcie*. |
| `needs_lab` | Chýba laboratórny prepínač. Text povie, ktorý. |
| `needs_config` | Konektor najprv potrebuje nastavenie, napríklad karanténnu skupinu alebo VLAN. Nastavte ho v nastaveniach konektora. |
| `needs_rule_opt_in` | Blokovanie tokov potrebuje na tomto konektore *Allow DENIS to create deny rules*. |
| `paused`, `not_wired` | Konektor je pozastavený (obnovte ho v *Nastavenia → Politika reakcie*) alebo v tejto verzii zatiaľ nevie konať. Pozastavený konektor nerobí žiadnu novú zmenu, ale uvoľnenie a vypršanie cez neho stále prejdú (4.5). |
| `not_built`, `unsupported` | Pozri maticu. Text pri `unsupported` hovorí prečo. |
| `not_orchestrated` | Konektor nie je na ceste plán a použitie. V tejto verzii ho už žiadny konektor nevracia; zostáva pre konektor pridaný neskôr. |
| `nac_permission` (HTTP 403) | Vášmu účtu chýba oprávnenie na túto akciu. Administrátor ho udelí v *Používatelia*. |
| `unknown_capability` | Konektor pre túto akciu takú metódu nemá. |
| `reason`, `duration` | Dôvod musí mať 3 až 200 znakov. Trvanie musí byť 5 minút až 365 dní, v celých minútach, alebo trvalé. |
| `target_kind`, `target` | Akcia sa nehodí na cieľ (zariadenie, tok alebo port), alebo požiadavka neuvádza použiteľnú adresu. |
| `target_pair` | Adresa a hardvérová adresa cieľa nepatria k sebe. Od 4.2.1 text hovorí, o ktorý prípad ide: adresa nie je tá, ktorú zariadenie má teraz (text uvádza jeho súčasnú adresu; vyberte zariadenie z inventára), po tomto zariadení bola s adresou videná iná hardvérová adresa (text ju uvádza), DENIS nevie povedať, ktorú adresu má zariadenie teraz, lebo tá, s ktorou bolo videné naposledy, patrí aj inému zariadeniu (4.11.0), vybrané zariadenie už túto hardvérovú adresu nemá, alebo DENIS nedokázal prečítať inventár. Starý riadok iného zariadenia ani adresa, ktorú zariadenie malo pred presunom, už neodmietajú. |
| `own_session`, `protected_self`, `protected_gateway`, `protected_infra` | Cieľom je vaša vlastná adresa (pri porte switcha: zariadenie, ktoré používate, je za ním), alebo sám DENIS, brána (aj tá, ktorú potvrdil človek), alebo DNS či adresárový server: zariadenie, ktorému tento typ nastavil človek. To sa nikdy nemení. Pri AWS a Azure `protected_infra` odmietne aj server, ktorý tak iba vyzerá (pozri `protected_infra_unconfirmed`), lebo tie akcie sa na to nepýtajú. |
| `protected_infra_unconfirmed` (upozornenie na zaškrtnutie) | Zariadenie vyzerá ako DNS alebo adresárový server iba podľa otvoreného portu (53, 88 s 389, 636, 3268, 3269) alebo podľa typu, ktorý DENIS odhadol (4.10.1; predtým sa to odmietlo). Taký port môže otvoriť každé zariadenie, preto môže administrátor pokračovať, keď overil, že sieť od neho nezávisí: zablokovanie skutočného servera vyradí preklad mien alebo prihlasovanie. Automatizácia pri tom nikdy nekoná. Nastavte svojim skutočným serverom typ *DNS server* alebo *Domain controller* a DENIS ich vždy odmietne. |
| `server_behind_port` (upozornenie na zaškrtnutie) | Za portom switcha, ktorý chcete vypnúť alebo presunúť cez SNMP, je DNS alebo adresárový server: taký, ktorému typ nastavil človek, alebo taký, ktorý tak vyzerá podľa otvoreného portu alebo odhadnutého typu (4.10.1; predtým to plán neuvádzal). Počíta sa každý záznam zariadenia. Automatizácia pri tom nikdy nekoná. Keď sa server stal známym až po vytvorení plánu, použitie sa odmietne a nový plán ukáže upozornenie. Akcie s portom cez kontrolér si pri serveri, ktorému typ nastavil človek, ponechávajú vlastnú odpoveď: odmietnu ho (`protected_infra`). |
| `protected_net` | Adresa je v sieti, ktorú má tento konektor nastavenú ako nikdy neblokovať (jeho nastavenie *protected networks*). Toto nastavenie môžete zmeniť. Keď je zariadenie uvedené hardvérovou adresou (karanténa zo stránky zariadenia), text uvádza adresu, ktorá sa zhodovala, a kedy bola naposledy videná: jeho najnovšiu adresu alebo adresu videnú do dňa od jeho najnovšieho pozorovania (pri IPv6 sedem dní). |
| `protected_net_earlier` (upozornenie na zaškrtnutie) | Zariadenie, uvedené hardvérovou adresou, bolo skôr v chránenej sieti a odvtedy bolo dnes videné na inej adrese vnútri siete, ktorou konektor smeruje (keď má nastavené *routed networks*). Upozornenie uvádza obe adresy aj časy; zaškrtnite ho len vtedy, keď zariadenie starú adresu už nepoužíva. Bez takéhoto čerstvého pozorovania je akcia namiesto toho odmietnutá. |
| `protected_earlier` (upozornenie na zaškrtnutie) | DENIS sám, brána alebo DNS či adresárový server boli s adresou videné len viac ako deň pred ich vlastným najnovším pozorovaním a odvtedy s ňou bolo videné iné zariadenie tej istej lokality (4.2.1). Zaškrtnite ho po overení, že chránené zariadenie adresu už nepoužíva. Automatizácia na ňu nikdy nekoná. |
| `address_in_two_spaces` | Adresu používajú zariadenia v dvoch rôznych adresných priestoroch lokality (Nastavenia → Zachytávanie → *Adresné priestory*, 4.4), takže blokovanie by mohlo zasiahnuť nesprávne. Uveďte zariadenie hardvérovou adresou alebo konajte na porte switcha. Posudzuje sa len lokalita, ktorá adresné priestory vyhlásila. |
| `protected_connector` | Cieľ je na vlastnom zozname tohto konektora, ktorý nikdy neblokovať, alebo je to adresa virtuálneho routera. |
| `protected_list` | Cieľ je na vašom zozname Nezasahovať (*Sieť → Pripravenosť → Zariadenia „Nezasahovať“*). Ak je akcia zamýšľaná, odstráňte ho tam zo zoznamu pomocou hesla. |
| `site`, `egress` | Cieľ patrí inej lokalite než konektor, alebo tenant nesmie na túto adresu dosiahnuť. |
| `port_class` | Konektor, ktorý hlási vlastné druhy portov (Meraki, UniFi, MikroTik, Proxmox, Hyper-V), koná len na prístupovom porte. Odmietne trunk, uplink, člena port-channelu, port pre správu alebo port, ktorého druh nevie určiť. |
| `port_list_missing` | Kontrolér UniFi nevrátil zoznam nastavení jednotlivých portov (4.11.0; predtým upozornenie na zaškrtnutie). DENIS tento zoznam zapisuje späť celý, takže by sa nastavenia ostatných portov mohli stratiť. Skúste to znova alebo zmeňte port v kontroléri. Pozri [UniFi](nac/unifi.md). |
| `self`, `gateway`, `own_switch`, `management_port`, `mirror_port` | Akcia s portom switcha, ktorá by odrezala DENIS: port, za ktorým je sám DENIS, brána alebo cesta k switchu, port pre správu switcha, alebo zrkadlový port (SPAN), ktorý nesie kópiu prevádzky, ktorú DENIS číta (jeho vypnutie by DENIS oslepilo). To sa nikdy nemení. |
| `denis_path` | Port switcha smerom k inému switchu, ktorý DENIS číta, alebo smerom ku koreňu spanning-tree, kde DENIS nevie ukázať, že jeho vlastná cesta k switchu vedie cez iný port (jeho vlastná hardvérová adresa, alebo adresa brány, keď je DENIS v inej sieti, naučená na inom porte tohto switcha). Odmietnutie, nie upozornenie (4.2). Pozri [Switche](switches.md#čo-denis-odmietne-nech-potvrdíte-čokoľvek). |
| `snapshot_truncated`, `unreadable` | Tabuľka preposielania switcha bola prečítaná len čiastočne, alebo sa nepodarilo prečítať zoznam, podľa ktorého DENIS port posudzuje. Prečítajte switch znova; ak to trvá, pozri *Stav*. |
| `multiple_ports`, `arp_conflict`, `already_down`, `already_disabled`, `no_fdb`, `fdb_unmapped` a ďalšie kódy switcha | Od 4.2 má každé odmietnutie switcha vlastný kód (predtým prichádzali ako jeden `observe`). Text hovorí, čo robiť. |
| `uplink`, `switch_behind`, `trunk`, `trunk_port`, `lag_member`, `cdp_neighbour`, `class_unknown`, `behind_port` (upozornenia na zaškrtnutie) | Port switcha, ktorý nie je obyčajný prístupový port: uplink k inému switchu, ktorý DENIS číta, trunk, člen agregácie, sused CDP, port Cisco neznámeho druhu alebo zariadenia naučené za ním. Od 4.2 sa už neodmietajú: administrátor môže takýto port vypnúť **len ručne**, po zaškrtnutí každého upozornenia v pláne a znova pri použití, s dôvodom, heslom a napísaným názvom portu. Každé upozornenie hovorí, čo je za portom a čo sa odreže. DENIS takýto port nikdy nenavrhne a automatizácia ani Autopilot na ňom nikdy nekonajú. Pozri [Switche](switches.md#porty-ktoré-nie-sú-obyčajné-prístupové-porty-len-ručne-s-upozorneniami-na-zaškrtnutie). |
| `conflict` | Na tomto cieli už beží iná akcia DENIS. Uvoľnite ju alebo predĺžte. Od 4.5 je switch uvedený hardvérovou adresou jedným cieľom, nech je adresa zapísaná akokoľvek, a klient blokovaný hardvérovou adresou (UniFi, Meraki, Omada, MikroTik Wi-Fi) je jedným cieľom, či bola akcia naplánovaná z jeho adresy alebo z hardvérovej adresy. |
| `max_rules` | Konektor už má najviac povolených pravidiel DENIS (predvolene 50). |
| `cap_reached` | Hodinový limit je vyčerpaný. Počkajte alebo ho zvýšte v *Nastavenia → Politika reakcie*. |
| `same_subnet`, `no_endpoint_here` | Odmietnutia tokov, vysvetlené pri *Zablokovať spojenie*. |
| `no_effect`, `effect`, `observe` | Konektor nevedel povedať, čo by zmenil alebo čím by to vrátil, preto DENIS nebude konať. |

Každé miesto, ktoré sa pýta „je to chránené zariadenie“, sa pýta na celé zariadenie (4.10.1): na všetky riadky, ktoré
má DENIS pre jeho hardvérovú adresu, na každej lokalite, a na ostatné rozhrania, ktoré sú s ním prepojené. Jeden
riadok, ktorý hovorí brána, samotný DENIS, nezasahovať alebo priemyselné, chráni všetky, pre zariadenie, pre port, na
ktorom je, a pre každý konektor.

Ostatné situácie:

* **`unconfirmed`.** DENIS nedostal jasnú odpoveď. Použite *skontrolovať* pri akcii (alebo *Skontrolovať teraz* pri porte switcha), aby sa zariadenie
  prečítalo späť. Potvrdená zmena zostáva aktívna; taká, ktorá zmizla, sa zmení na `restored_elsewhere` (od 4.6.1 až po druhom
  čítaní, ktoré súhlasí, pozri *Odchýlka*).
* **Zariadenie to nevedelo povedať (4.6.1).** Odpoveď, ktorú DENIS nedokáže prečítať (prázdna alebo nespracovateľná odpoveď na čítanie), alebo skupina, ktorá
  sa už nenájde pod menom, ktoré akcia zaznamenala (premenovaná či zmazaná na PAN-OS alebo FortiGate, alebo skupina NSX mimo
  domény, v ktorej akcia vznikla), znamená „nevie určiť“, nikdy „uvoľnené“: uvoľnenie nič neodstráni a akcia zostáva
  otvorená (*The firewall has no group … any more*). Skontrolujte zariadenie; ak adresa už nie je blokovaná, označte akciu
  ako vyriešenú ručne. DENIS tiež nikdy z takej odpovede nezapisuje skupinu.
* **Viac druhov, ktoré rozlišujú „nevie určiť“ od „uvoľnené“ (4.6.2).** To isté pravidlo platí teraz pre Cisco ASA (blokovacia skupina alebo
  zoznam prístupu, ktorý sa nenájde pod svojím menom alebo sa prečíta prázdny, hoci objekty DENIS tam stále sú), FDM, Check Point,
  Juniper SRX a SonicWall (skupina alebo množina adries nenájdená pod svojím menom, hoci objekt DENIS tam je), FMC (skupina alebo
  dynamický objekt sa hľadá podľa mena a potom podľa id, ktoré akcia zaznamenala, takže premenovanie v FMC sa sleduje; objekt nenájdený
  ani pod jedným znamená „nevie určiť“) a MikroTik (čítanie tabuľky zodpovedané niečím, čo nie je zoznam). Odpoveď FMC, ktorú
  nemožno prečítať, alebo mapovanie, ktorého adresu DENIS nedokáže prečítať, nikdy neznamená „žiadne mapovanie“ (zdokumentované z kódu).
* **Prítomné, ale zmenené je odchýlka (4.6.2).** Objekt, ktorý stále platí, ale bol upravený na zariadení, necháva
  akciu otvorenú ako odchýlku; nikdy sa nečíta ako zmiznutý a druhé čítanie ju nezavrie: objekt DENIS stále v
  blokovacej skupine s inou adresou alebo upraveným popisom či komentárom (Check Point, Juniper SRX, SonicWall, FDM, FMC),
  položka zoznamu alebo pravidlo toku MikroTik, ktorých komentár už nenesie značku DENIS, vypnutá položka zoznamu MikroTik a
  zakazujúce pravidlo MikroTik zúžené iným porovnávačom (rozhranie, port). Položku alebo pravidlo MikroTik, ktoré značku stratili, uvoľnenie
  neodstráni, povie to a zostane otvorené: skontrolujte to na routeri. Na Juniper SRX uvoľnenie vyberie objekt,
  ktorého popis bol upravený, z množiny adries a objekt ponechá (uvedený ako ponechaný); pred 4.6.2 bolo takéto uvoľnenie
  odmietnuté natrvalo.
* **Zúžené pravidlo je odchýlka (4.10.1).** Pravidlo DENIS, ktoré niekto otočil, naplánoval na určitý čas alebo
  obmedzil na používateľov, služby či miesta, už neblokuje to, čo hovorí akcia, preto sa ukáže ako odchýlka (OPNsense,
  FortiGate, Palo Alto, Check Point, FDM; FMC, UniFi a WatchGuard to robili už predtým). Neporovnáva sa: obsah
  objektov adries vo vašej vlastnej skupine. Testované na simulovaných odpovediach, nie na zariadeniach.
* **Kontroléry a cloudy sa čítajú rovnako (4.6.2).** Uvoľnenie, ktoré nenájde, čo má vrátiť, znamená „nevie určiť“ aj pri
  týchto druhoch: kontrolér TP-Link Omada alebo Meraki Dashboard, ktorý klienta už nepozná (Meraki sa pýta aj v
  sieti, v ktorej bolo blokovanie vytvorené, nie v dnešnom nastavení), odpoveď AWS, ktorá neuvádza zaznamenané rozhranie (to, že
  zmizlo, dokazuje len vlastné „not found“ od EC2), rozhranie alebo NSG v Azure nenájdené, kým konektor teraz používa inú adresu Resource
  Manager alebo iný adresár, než s akým akcia vznikla, a karanténna množina IP v Proxmoxe, ktorá nie je uvedená pod svojím
  menom. Akcia zostáva otvorená; skontrolujte zariadenie a označte ju ako vyriešenú ručne. Odpoveď, ktorú DENIS nedokáže prečítať, nikdy neznamená prázdny
  zoznam: zoznam ACL portu Hyper-V (prečítaný s dvoma poľami ako text), množiny IP Proxmoxu, zoznamy kontroléra Cisco 9800
  a agregácie liniek Meraki (port je potom odmietnutý). Blokovanie klienta v Meraki, ktorého politiku DENIS nevie zapísať
  späť v pôvodnej podobe (politika pre každé SSID), je odmietnuté už v pláne. Voľba hosťa v Proxmoxe, ktorá pred izoláciou nebola nastavená,
  sa vráti ako nenastavená, nikdy ako ACCEPT. Zdokumentované z kódu; body o Hyper-V a Proxmoxe čakajú na skúšku v laboratóriu.
* **WatchGuard číta celý svoj zoznam (4.7.0, experimentálne).** Konektor WatchGuard číta zoznam Blocked Sites stránku po
  stránke až do konca a povie, že adresa na ňom nie je, len keď bola prečítaná každá stránka a každá iná položka jasne súvisí s
  niečím iným; chýbajúci alebo chybný príznak stránkovania, položka bez id, zariadenia, adresy alebo popisu, alebo viac stránok, než
  DENIS prečíta, znamená „nevie určiť“. Uvoľnenie odstráni položku DENIS až po prečítaní, že tam stále je a stále nesie
  značku akcie, nech je v zozname kdekoľvek (cez zoznam, alebo cez položku prečítanú podľa zaznamenaného id); keď to nevie
  určiť, neodstráni nič, akcia zostane otvorená a uvoľnenie povie, čo robiť. Uvoľnenie potvrdí dokončené
  nasadenie, ktoré začalo po vlastnom čase odpovede WatchGuard Cloudu na odstránenie, ak ho uviedol, a povie, od
  kedy sa nasadenie počíta. Pozri [WatchGuard Firebox](nac/watchguard.md). Zdokumentované z kódu a z dokumentácie
  výrobcu; na skutočnom účte nespustené.
* **Akciu zavrie iba zmena, ktorá je naozaj preč (4.10.1).** Každá schopnosť hovorí presne, čo je na zariadení: v
  platnosti, tam zmenené, nastavené, ale nenasadené, alebo preč. Odpoveď, ktorá hovorí iba „nie tak, ako to nastavil
  DENIS“, znamená „nevie určiť“ a nechá akciu otvorenú. Samotné „nie je tam“ znamená „preč“ iba tam, kde je zmena
  jedinou hodnotou na zariadení (klient je zablokovaný alebo nie je, port je zapnutý alebo vypnutý).
* **Polovica blokovania je odchýlka (4.6.2).** Blokovanie zložené z viacerých častí, z ktorých niektoré tam ešte sú, je odchýlka,
  nikdy „preč“: blokovanie toku v Azure s chýbajúcim, upraveným alebo povoľujúcim pravidlom predbehnutým pravidlom, polovica izolácie alebo
  blokovania toku v Hyper-V, blokovanie toku v Proxmoxe s chýbajúcim alebo nižšie posunutým pravidlom a izolácia v Proxmoxe, z ktorej
  pri zapnutom firewalle zostala jedna politika DROP. Rovnako sa číta položka zoznamu prístupu Wi-Fi alebo statický záznam DNS MikroTik,
  ktorých komentár stratil značku DENIS, a zakazujúce pravidlo FDM alebo FMC premenované na zariadení (stále pomenúvajúce vlastné objekty
  akcie); premenované pravidlo uvoľnenie odstráni, položky MikroTik ostávajú na kontrolu človekom.
* **Nasadenia FDM a FMC (4.6.2).** Uvoľnenie blokovania FDM potvrdzuje vlastné nasadenie uvoľnenia, alebo
  zoznam čakajúcich zmien, ktorý neobsahuje nič od DENIS; nasadenie samotného blokovania už dôkazom nie je. Keď vlastné
  kroky DENIS nezaznamenali žiadne nasadenie, ale blokovanie zverejnilo nasadenie niekoho iného (na FDM potom zoznam čakajúcich zmien drží odstránenie
  objektu DENIS), uvoľnenie alebo vrátenie neúspešného blokovania odstránenie nasadí, po obvyklej kontrole zmien
  iných ľudí, a uvoľnenie je potvrdené len vtedy, keď nič z akcie nečaká.
* **Switch, ktorý ostáva zaneprázdnený (4.6.1).** DENIS robí na každom switchi naraz len jednu zmenu. Blokovanie alebo uvoľnenie, ktoré aj po
  30-sekundovom čakaní nájde na switchi inú bežiacu zmenu DENIS, je odmietnuté skôr, než sa čokoľvek odošle (*Another DENIS change is still
  running on this switch*); skúste znova. Pred 4.6.1 po čakaní pokračovalo.
* **Záznam sa nepodarilo zapísať (4.6.1).** Na zmenu, ktorá odišla na zariadenie, ale ktorej výsledok databáza neprijala, sa
  odpovedá *nepotvrdené*, nikdy hotovo. Automatická akcia (pravidlo, Autopilot, zoznam) sa tesne pred zápisom znova pýta, či jej zdroj ešte
  smie konať (automatizácia zapnutá, pravidlo nezmenené a stále automatické, jeho administrátor alebo prepojenie MSP stále povolené), a ak nie,
  neodošle nič. Ak sa nedá prečítať tag, ktorý označuje objekty DENIS na zariadeniach, akcia je odmietnutá (`owner_tag`); nikdy sa namiesto neho
  nevytvorí nový.
* **Port switcha vypnutý prvým ovládaním portov (pred 4.2).** Takýto záznam nemá čas konca: vypršanie aj
  zosúlaďovacia úloha ho nechávajú tak a *Stav* ho počíta v poznámke o akciách bez konca (pozri *Akcie bez času konca*). *Povoliť* (alebo *Uvoľniť*) port znova zapne
  a prečíta ho späť. DENIS to odmietne, keď bol switch odstránený, nemá prístupové údaje na zápis alebo má inú adresu, alebo port
  na tom indexe má teraz iné meno; záznam potom zostáva. Zapnite port sami na switchi a záznam zavrite
  cez *Vyriešené ručne* (vyžaduje sa heslo; 4.7.0). DENIS port najprv prečíta: ak je stále vypnutý, nič sa nezavrie
  (`still_present`); ak je zapnutý, záznam sa zavrie ako skontrolovaný; ak ho DENIS nevie prečítať, zavrie ho len vaše zaškrtnutie, „na vaše slovo“. Na switch
  sa nič nezapisuje. Dôvod v protokole stavov je `resolved_by_hand`; uvoľnenie samotným DENIS je
  `legacy_port_release` (pred 4.7.0 sa čítalo tiež `resolved_by_hand`).
* **`rollback_failed`.** DENIS to nedokázal vrátiť a stále to platí. DENIS to skúša sám znova; môžete skúsiť znova
  hneď alebo, ak ste to na zariadení odstránili sami, označiť ako vyriešené ručne (vyžaduje sa heslo). Predtým sa
  pozrite na zariadenie a na kroky akcie. *Vyriešené ručne* zariadenie najprv prečíta a je odmietnuté
  (`still_present`), kým tam je čokoľvek zo zmeny DENIS: platná, niekým zmenená (odchýlka), nastavená a ešte
  nenasadená, alebo tag PAN-OS stále registrovaný, hoci skupina adresu neuvádza (4.7.0; predtým sa zmenená alebo
  nenasadená zmena zodpovedala ako *nevie určiť* a zaškrtnutie záznam zavrelo). Namiesto toho ho uvoľnite: uvoľnenie
  ho odstráni a prečíta späť. Od 4.10.1 má jeden prípad východisko: keď niekto upravil to, čo vytvoril DENIS, a
  uvoľnenie to preto nechá (pravidlo Check Point, niektoré z možností firewallu hosťa Proxmox), požiadavka odpovie
  `edited_on_device` a môžete potvrdiť, že to preberáte. Záznam sa potom zavrie ako *Zmenené mimo DENIS* (dôvod v
  zázname stavov `taken_over`, vlastný auditný záznam); na zariadenie sa nič nepošle a DENIS už nesleduje ani
  neukončí, čo tam zostalo. Odstránenie, ktoré čaká, lebo niekto iný má na zariadení nevykonané zmeny (PAN-OS bez
  ohraničených commitov, Check Point, FDM, sieťové skupiny FMC, Juniper, SonicWall: commit alebo nasadenie, ktoré
  DENIS potrebuje, by zverejnilo ich prácu), to povie (*The removal waits: …*, kód `held_by_pending` v overení riadka)
  a skúša sa znova každých 5 minút namiesto predlžujúceho sa odstupu; plán takejto akcie to povie vopred.
* **`restored_elsewhere` po reštarte.** Switch, ktorý sa od akcie reštartoval, stratil zmenu DENIS (je len v
  bežiacej konfigurácii). Keď je doba behu switcha kratšia než pri použití, riadok to povie a protokol stavov
  nesie dôvod `device_restarted` namiesto `drift`.
* **Je uvedený osirelý objekt.** Objekt s menom `denis-...` na zariadení nie je zaevidovaný. Overte, že je naozaj od DENIS,
  a potom ho odstráňte cez API.
* **Odchýlka (`restored_elsewhere`).** Niekto zmenil zariadenie ručne, alebo sa reštartovalo. DENIS zmenu neuplatní znova. Ak ju stále chcete,
  začnite novú akciu. Od 4.6.1 jedno čítanie bez zmeny akciu nezavrie: riadok zostáva ako je
  a povie to (*The device did not show DENIS's change this time*, `absent_once` v jeho overení) a ďalšia kontrola (aspoň
  o minútu neskôr, zvyčajne pri najbližšom hodinovom prechode) ju zavrie len vtedy, ak tam zmena stále nie je. Čítanie, ktoré medzitým zmenu
  ukáže, začína odznova. Uvoľnenie je po celý čas možné.
* **Opakovaná požiadavka.** Požiadavka odoslaná dvakrát vráti prvú odpoveď s `"replayed": true` a zariadenia sa druhýkrát
  nedotkne. Použitie odmietnuté skôr, než sa čokoľvek zapísalo (chýbajúce zaškrtnutie, príliš krátky dôvod, hodinový
  limit), svoj plán nespotrebuje: opätovné odoslanie vráti to isté odmietnutie, alebo, keď príčina pominie, prejde (4.5).
* **DENIS sa zastavil uprostred (aktualizácia, reštart, strata prenájmu HA)** (4.5). Akcia si drží koniec, ktorý mala
  mať, od chvíle, keď je zapísaná, takže prerušená akcia sa aj tak skončí načas (v najhoršom prípade neskoro, a povie
  to). Akcia v stave *Spúšťa sa* alebo *Odstraňuje sa*, ktorá sa dve minúty nepohne, povie, že trvá dlhšie ako
  zvyčajne a kedy sa na ňu DENIS pozrie znova (`stalled_until` v API): desať minút po zastavení, keď ju zanechal iný
  štart DENIS, 45 minút, keď na nej možno ešte pracuje tento (commit alebo nasadenie firewallu môže trvať tak dlho). Keď je čas zapísaný pri
  akcii v budúcnosti (hodiny, ktoré išli napred), desať minút sa počíta od chvíle, keď sa tento DENIS prvýkrát pozrel na ktorúkoľvek takú akciu, a na dvojici HA nie skôr, než sa tento uzol stal vedúcim (4.10.1).
  Prerušené použitie, ktoré urobilo niektoré kroky, sa zmení na *Čiastočne hotové*, uvoľní sa na svojom konci a dá sa
  uvoľniť hneď; také, ktoré nemá zaznamenaný žiadny krok, sa zmení na *Nepotvrdené*, ponechá si svoj koniec a na
  *Zlyhalo* sa zmení až vtedy, keď zmenu nenájde ani druhé čítanie pri neskoršej kontrole (4.10.1: pomalé zariadenie
  ju ešte mohlo urobiť; tag na Palo Alto sa zavrie už pri prvom). *Vyriešené ručne* pri akcii *Čiastočne hotové* sa
  prijme len na vaše slovo (zaškrtnutie), lebo čítaním zariadenia sa nedá ukázať časť, ktorá sa vykonala. *Ukončiť
  relácie*, ktoré bolo prerušené alebo nepotvrdené, opustí zoznam aktívnych samo (nemá čo vracať).
* **Počas aktualizácie** (4.6.0). Každá zmena, ktorú DENIS robí na zariadení, sa začína cez jeden kontrolný bod. Kým DENIS vymieňa svoj
  program (sekundy), každé použitie, uvoľnenie, predĺženie, odstránenie zvyšného objektu, test zápisu a zapnutie portu je odmietnuté
  s `updating` a nič sa neodošle: skúste o minútu; úloha vypršania a hodinové kontroly to skúsia
  znova samy. Kým čerstvo nainštalovaná verzia ešte nie je potvrdená (pár minút), čaká len to, čo by DENIS spustil
  sám: automatické blokovanie pravidlom, zoznamom alebo Autopilotom sa nevytvorí (`update_unconfirmed`, návrh zostáva
  pre človeka, nič sa nezaradí do frontu) a opätovná registrácia strateného tagu Palo Alto a oprava reťazca mien MikroTik
  čakajú na ďalšiu kontrolu po potvrdení. Uvoľnenia, vypršania a to, čo si vyžiada človek, bežia, s jednou
  výnimkou od 4.6.1: kým by návrat z tejto aktualizácie vrátil databázu z jej kópie, odmietne sa aj nové
  blokovanie, karanténa alebo vypnutie portu od človeka (`update_unconfirmed_restore`, nič sa neodošle ani nezaznamená;
  obnovená kópia by o ňom nevedela, hoci zariadenie by si ho ponechalo; pozri docs/updates.md). Test zápisu
  switcha a odstránenie zvyšného objektu sú odmietnuté na uzle klastra, ktorý nie je lídrom (`not_leader`),
  a predĺženie je odmietnuté, keď bolo vynucovanie vypnuté po otvorení dialógu.
* **Odstránenie, ktoré odpovie chybou.** Skôr než sa odstránenie označí za neúspešné, DENIS zariadenie prečíta späť: keď je zmena
  preč (už bola odstránená, alebo zariadenie odpovedalo „not found“), akcia je *Uvoľnené* a odpoveď zariadenia
  sa cituje (4.5).
* **Zmena objektu, do ktorého konektor zapisuje, kým má aktívne akcie** (4.6.2). Zmena nastavenia objektu (alias,
  skupina adries, zoznam adries, tag alebo skupina zabezpečenia, do ktorých konektor dáva blokovania) je rovnako odmietnutá
  (`409 live_actions`, zmenené kľúče v `settings`), kým má konektor aktívne akcie. Kým platia blokovania vytvorené starou
  cestou *Blokovať…*, je odmietnutá s `409 legacy_object_in_use`, čo sa nedá potvrdením obísť: tieto záznamy
  svoj objekt nepomenúvajú, takže ich uvoľnenie by hľadalo v novom. Najprv ich uvoľnite, potom nastavenie zmeňte.
* **Odstránenie konektora alebo zmena jeho adresy, kým má aktívne akcie** (4.5). Odmietnuté s `409`
  (`code: live_actions`, id akcií v `actions`): najprv ich uvoľnite, aby DENIS odstránil, čo na zariadenie zapísal.
  Ak chcete napriek tomu pokračovať a zmeny na zariadení nechať, potvrďte to: `DELETE /api/nac/connectors/{id}?acknowledge=live_actions`,
  alebo `"acknowledged": ["live_actions_elsewhere"]` v úprave. Pošlite s ním id akcií, ktoré vám boli ukázané
  (`&actions=4,5` alebo `"acknowledged_actions": [4, 5]`): keď medzitým začala ďalšia akcia, DENIS to znova odmietne a
  vymenuje všetky (4.11.0). Akcia vytvorená cez konektor, ktorý teraz ukazuje na iné
  zariadenie, sa tam nikdy neuvoľní, neprečíta ani nepredĺži: jej uvoľnenie skončí ako *Odstránenie zlyhalo* s dôvodom a zmenu na
  starom zariadení odstránite a akciu označíte ako vyriešenú ručne. Miesto, na ktorom konektor koná, sa počíta rovnako ako jeho adresa: zmena
  tenanta, predplatného alebo skupiny prostriedkov (Azure) je tiež „iné zariadenie“, a rovnako zmena lokality kontroléra
  UniFi (4.9.0; akcia zaznamenaná predtým sa posudzuje podľa lokality, ktorú uvádza jej záznam; Omada zaznamenáva lokalitu
  blokovania a tam aj uvoľňuje). Konektor, ktorý si s akciou zaznamenáva vlastné miesto (región AWS, VDOM FortiGate, virtuálny systém PAN-OS),
  uvoľňuje tam aj po zmene nastavenia. Akcia zaznamenaná skôr, než sa tieto údaje ukladali, sa posudzuje len podľa adresy.
* **Zvyšky po zmene nastavení** (4.10.1): pri FortiGate, Palo Alto, Check Point, NSX, Proxmox, UniFi (politiky
  firewallu) a WatchGuard Cloud sa pri hľadaní zvyšných objektov pozerá aj na miesta (VDOM, vsys, vrstva, politika,
  množina IP, lokalita, Firebox), ktoré zaznamenali skoršie akcie konektora, nielen na tie, ktoré jeho nastavenia
  menujú teraz.
* **Odstránenie osirelého objektu** (objekt so značkou DENIS a id akcie) je odmietnuté, keď sa riadok účtovnej knihy tejto akcie
  nedá prečítať: DENIS potom nevie, že objekt nepatrí žiadnej živej akcii.
* **Návrh medzitým zavretý.** Návrh blokovania, ktorý niekto schválil, zamietol alebo ktorý vypršal, sa už nedá
  naplánovať ani použiť (`prompt_closed`, `409`). Namiesto toho naplánujte akciu zo zariadenia (4.5).
* **Zmena, ktorá je nastavená, ale nenasadená** (4.5). Konektor, ktorý to vie zistiť (zatiaľ žiadny; dodajú to balíky výrobcov), povie, keď je
  zmena DENIS na zariadení nakonfigurovaná, ale ešte neplatí, alebo tam stále je, ale oslabená (už nie je prvá, je vypnutá,
  zmenená). Akcia potom zostáva aktívna (*Nepotvrdené*, alebo v platnosti s uvedeným rozdielom) a nikdy sa nezavrie ako
  *Zmenené mimo DENIS*.
* **Cesta do účtu, ktorý smie viac** (4.10.1). Nikto neudelí oprávnenia, ktoré sám nemá, a nikto ani neprevezme účet,
  ktorý ich má: znova z neho urobiť zapnutého administrátora, obnoviť jeho heslo alebo k nemu pripojiť identitu jednotného prihlásenia môže iba volajúci, ktorý má každé oprávnenie preň uložené (`nac_holder_protected`, `403`). Inak mu najprv
  oprávnenia odoberte (zapíše sa do auditu) alebo na serveri použite `denis user reset` a `denis user enable`.
* **Posledný človek, ktorý smie uvoľniť.** Vypnutie, zníženie role alebo zmazanie posledného administrátora, ktorý
  smie uvoľniť akcie typu, ktoré sú ešte aktívne, je odmietnuté, rovnako ako odobratie oprávnenia (`nac_last_holder`,
  `409`) (4.5). Administrátor obmedzený na niektoré lokality sa počíta iba pre akcie, ktoré smie uvoľniť (zariadenia
  viazané na lokalitu, ktorú smie meniť), a obmedzenie účtu na niektoré lokality sa odmietne rovnako (4.10.1). Zrušiť
  takéto obmedzenie sa dá vždy.

Všeobecnejšia pomoc je na stránke [Riešenie problémov](troubleshooting.md).

## Automatizácia

**Vysoko experimentálne. Predvolene vypnuté.** Automatizácia znamená, že DENIS zariadenie zablokuje alebo dá do karantény bez toho, aby sa niekoho pýtal.
Sú tri úrovne:

* **Úroveň (a), nič.** Takto DENIS funguje, kým to nezmeníte. Každú akciu naplánuje, potvrdí a použije človek.
* **Úroveň (b), automatické vynucovanie podľa pravidiel.** Politika, ktorú na to označíte, môže sama zablokovať alebo dať zariadenie do karantény,
  keď zariadenie túto politiku opakovane porušuje. Žiadna AI v tom nie je: pravidlo je to, ktoré ste napísali.
* **Úroveň (c), Autopilot smie blokovať.** Ešte experimentálnejšie a samostatný prepínač pod úrovňou (b): vyžaduje zapnutú úroveň (b),
  vlastné upozornenie, napísanú vetu **LET AUTOPILOT BLOCK**, vaše heslo, aktívneho Autopilota po jeho tieňovom období, aspoň
  7 dní záznamov „by som zablokoval“, z ktorých aspoň 10 posúdil človek a 95 % súhlasí. Autopilot potom
  môže dať jedno obyčajné zariadenie do karantény (alebo ho zablokovať) najviac na 24 hodín, keď pravidlo alebo detektor hlási zistenie
  s vysokou závažnosťou. Nikdy nekoná len na základe názoru modelu, nikdy na zariadeniach OT alebo infraštruktúry a všetko prechádza
  tou istou cestou, limitmi, núdzovým vypínačom a auditom ako každá akcia. Pozri [Autopilot smie blokovať](autopilot.md#autopilot-smie-blokovať-experimentálne).

### Zapnutie úrovne (b)

*Nastavenia → Politika reakcie → Automatizácia (experimentálna)* má jeden prepínač. Na jeho zapnutie treba naraz:

* prihláseného administrátora, ktorý smie konať v sieti (nie API token, nie `--insecure-no-auth`, nie účet obmedzený na
  niektoré lokality) a ktorý má oprávnenia zablokovať zariadenie **aj** dať ho do karantény;
* znova heslo administrátora;
* napísanú vetu **AUTOMATIC ENFORCEMENT** (na veľkosti písmen nezáleží, medzery okolo nezáležia, čokoľvek iné je odmietnuté);
* zapnuté oba laboratórne prepínače (experimentálne konektory a experimentálne akcie) a zapnutý prepínač vynucovania.

**Vypnutie** je pre každého administrátora jedno kliknutie, bez hesla. Vypne aj úroveň (c). Akcie, ktoré už
bežia, si držia čas konca a dajú sa kedykoľvek uvoľniť.

### Ktoré pravidlá sa zúčastňujú

Zapnutie automatizácie samo nič nerobí. Pravidlo sa zúčastní, len keď pod pravidlom vyberiete **Reagovať automaticky**
(„Keď sa toto pravidlo splní“, pozri [Automatické reagovanie](#automatické-reagovanie)): akciu,
konektor a jeho metódu, ako dlho, a skúšobné obdobie aspoň 7 dní, než začne konať. Tlačidlo *Mark a policy...* z verzie 4.1 vo verzii 4.2
zmizlo a API politík už značku nenastavuje (politika kvôli nej konala hneď, bez skúšobného obdobia).
**Každá úprava politiky značku zruší** a pravidlo sa vráti do „pripraviť“, pretože to, čo ste schválili, bola
politika v pôvodnej podobe. Značka koná len popri vlastnom automatickom nastavení pravidla, zapnutom naostro, ktoré uvádza tú istú
akciu, konektor a metódu.

### Čo DENIS robí sám a čo nikdy nerobí

Keď označená politika vytvorí návrh blokovania, DENIS zostaví rovnaký plán, aký by videl človek, a použije ho tou istou
cestou, s pravidlom ako vykonávateľom:

* **Vždy časovo obmedzené.** Akcia trvá najkratší z času politiky, najdlhšieho automatického času, ktorý nastavíte, a
  7 dní. Predvolene 1 hodinu. Automatická akcia nikdy nie je trvalá.
* **Žiadne upozornenia.** Ak má plán akékoľvek odmietnutie alebo upozornenie, nič sa neurobí a návrh zostane otvorený pre človeka.
  DENIS vám povie „Automatic enforcement skipped“ a prečo.
* **Obmedzenia.** Automatické akcie sa počítajú do hodinového limitu všetkého vynucovania aj do vlastného limitu (1 až 10 za
  hodinu, predvolene 3). Jedna politika môže spôsobiť najviac 2 za hodinu. Zariadenie dostane najviac jednu automatickú akciu za 24 hodín, aj keď
  ste prvú zrušili. Záplava upozornení tieto limity nemôže prekročiť.
* **Čerstvé a po označení.** Spustiť ju môže len porušenie videné za posledných 15 minút a po označení politiky.
* **Len na dôkazoch, ktoré DENIS videl celé** (4.8.0). Automatizácia čaká a návrh ponecháva človeku,
  kým analýza vlastného zachytávania tejto inštalácie zaostáva za sieťou o viac ako 60 sekúnd (kód
  `analysis_behind`; koná, keď analýza dobehne); keď medzera v pokrytí hlavného rozhrania (stratené
  rámce, zachytávanie zastavené alebo nebežiace) alebo neposúdené okno prevádzky prekrýva desaťsekundové okno
  posledného porušenia (pri sledovacom pravidle IT alebo OT od skoršej z dvoch zhôd), alebo je takáto medzera otvorená teraz (kód
  `analysis_behind`; tam sa počíta každý stratený rámec, lebo by to mohol byť ten, ktorý by ukázal niečo iné; pozri
  [Viditeľnosť](visibility.md)); a keď súčasná adresa zariadenia bola prvýkrát videná až po porušení (IPv4; pri
  zariadení len s adresami IPv6, keď sú všetky novšie než porušenie; čítané z uloženého zariadenia, ktoré nasleduje
  živý inventár do asi dvoch sekúnd; kód `target_changed_since_evidence`). Porušenie staršie ako
  15 minút nesie kód `evidence_stale`. Kód je v auditnom zázname `nac.automation.rules.skipped` a,
  vedľa vety, v čakajúcej reakcii (`auto_skipped_code`). Na vlastnú akciu človeka sa tieto
  kontroly nevzťahujú. Odpojené, odstránené alebo vypnuté zrkadlo automatizáciu nezastaví. Blokovanie Autopilotom (úroveň (c),
  experimentálne) prechádza rovnakými kontrolami, nad oknom zistenia, na ktorom koná. 60-sekundová kontrola meria oneskorenie zberu, nie zaostávanie
  detekčnej linky: porušenie nájdené v okne posúdenom neskoro zadrží len 15-minútové pravidlo čerstvosti.
* **Nie počas aktualizácie.** Kým DENIS inštaluje aktualizáciu a kým sa nová verzia nepotvrdí (pár minút), nespustí
  žiadnu automatickú akciu; návrh zostane otvorený pre človeka a nič sa nezaradí do frontu (4.6.0).
* **Nikdy na** samotnom DENIS, bráne, priemyselných (OT) zariadeniach ani na sieťovej a serverovej infraštruktúre (routery, switche,
  firewally, prístupové body, servery). Ochrany, ktoré platia pre všetkých, platia aj tu: porty pre správu, port, za ktorým je DENIS alebo
  brána, a adresy na vašich zoznamoch „nikdy neblokovať“. Uplink, trunk alebo iný port, ktorý nie je
  obyčajný prístupový port, vždy nesie upozornenie, takže automatizácia na ňom nikdy nekoná (človek môže, ručne).
* **Nie na zariadení, ktoré niekto iný práve presunul pod pravidlo** (4.10.1). Tagy, typ, zóna, úroveň Purdue a profil
  hlučnosti zariadenia rozhodujú, ktoré pravidlá naň platia, a editor alebo API token ich smie meniť. DENIS
  zaznamenáva, kto niektoré z týchto polí zmenil naposledy. Keď to bol ktokoľvek iný než úplný administrátor (editor,
  administrátor obmedzený na niektoré lokality, API token, odkaz plánovaného zariadenia, schválenie telefónom,
  sprostredkovaný zákazník), automatizácia nechá zariadenie na človeka 24 hodín a dovtedy, kým sa pravidlo po zmene
  znova neoznačí (kód `placement_changed`, na tých istých miestach ako kódy vyššie). Pravidlo znova označíte tak, že
  ho otvoríte, zadáte svoje heslo pri *Reagovať automaticky* a uložíte bez zmeny: skúšobné obdobie aj stav naostro
  zostanú. Pri blokovaní Autopilotom ho vypnite a znova zapnite. Označenie potvrdzuje každé zariadenie zmenené
  dovtedy, preto si ich najprv pozrite (história zariadenia hovorí, kto čo zmenil). Vlastná akcia človeka sa nezdrží a
  zariadenie naposledy zmenené pred 4.10.1 tiež nie.
* **Zakaždým sa kontroluje znova.** Administrátor, ktorý automatizáciu zapol, musí stále existovať, byť povoleným
  administrátorom bez obmedzenia na lokality a stále mať oprávnenie. Inak sa automatizácia sama zastaví, povie to na každom
  oznamovacom kanáli a zapíše `nac.automation.suspended` do auditného záznamu. Čítanie databázy, ktoré počas tejto
  kontroly zlyhá, nič nezastaví: tento prechod nič neurobí a ďalší skontroluje znova. To isté spraví vypnutý laboratórny prepínač.
  Vypnutý prepínač vynucovania ju zastaví bez pozastavenia. Kontroluje sa aj administrátor, ktorý zapol automatickú reakciu pravidla
  naostro: ten, kto stratil oprávnenie alebo bol vypnutý, vráti pravidlo do „pripraviť“, s
  oznámením. Pravidlo ešte v skúšobnom období len zapisuje, čo by urobilo, takže automatizáciu nikdy nepozastaví.
* **Len líder.** V klastri koná len líder. Databáza odmietne zápisy lídra, ktorý stratil prenájom
  (zápisová bariéra, experimentálna ako celá dvojica), ale zmenu, ktorá už je na ceste na zariadenie, nemožno odvolať.
  Od 4.6.2 každá požiadavka automatického vynucovania, ktorá niečo mení, sa tesne pred odchodom znova pýta na
  prenájom (pozri [Aktívne reakcie](#aktívne-reakcie)). S automatizáciou na klastri zaobchádzajte mimoriadne opatrne.

### Vrátenie späť

Každá automatická akcia sa oznámi na každom oznamovacom kanáli (vysoká závažnosť, nikdy sa nefiltruje) so zariadením,
politikou, časom konca a odkazom **Späť**: `<public address>/#/enforcement/action/<id>?undo=1`. Odkaz len otvorí
konzolu. Nič sa nezmení, kým tam prihlásený nestlačíte **Späť**, takže náhľad odkazu v e-maile alebo chate nemôže nič vrátiť. Vrátenie
je obyčajné uvoľnenie tou istou cestou (funguje aj pri vypnutom vynucovaní a potrebuje oprávnenie danej akcie).
Odkaz pomenúva jednu akciu a funguje raz.

### Úroveň (c): nechať Autopilota blokovať

Pod „Nechať Autopilota blokovať“ v tom istom rámčeku. Prepínač je sivý, kým každý riadok nad ním nehovorí *Áno*. Audituje sa ako
`nac.automation.autopilot` (zapnuté, vypnuté, kto, napísaná veta, údaje o zhode), `nac.automation.autopilot.run` pre každé
blokovanie, `nac.automation.autopilot.refused` pre každé odmietnutie (vrátane odmietnutého návrhu modelu) a
`nac.automation.suspended`, keď sa sám zastaví. Blokovania Autopilota sú v účtovnej knihe s vykonávateľom `autopilot` a rozhodnutím ako
pôvodom. Počítajú sa do hodinového limitu všetkého vynucovania aj do automatického limitu úrovne (b); navyše
Autopilot smie 2 za hodinu, 6 za deň a jedno na zariadenie za 3 dni, a nikdy na viac ako 24 hodín. Vypnutie úrovne (b)
vypne úroveň (c) tým istým zápisom. Úroveň (c) koná len na zistení videnom za posledných 15 minút a po tom, čo bol Autopilot
vypnutý alebo prepnutý do tieňového režimu a späť, čaká, kým sa úroveň (c) znova zapne; rámček ukazuje „On, but not
blocking right now“ s dôvodom. Každý prepínač a zmena limitu sa zapisuje ako jeden krok nad uloženým nastavením, takže
„Vypnúť teraz“ sa nikdy nezruší zmenou, ktorú v rovnakej chvíli uložil niekto iný. Dosiahnutý limit sa do
auditného záznamu zapíše raz na čakajúcu reakciu a hodinu.

### Audit

Zapnutie alebo vypnutie, každá zmena limitu, každý preskočený návrh a každá automatická akcia sú v auditnom zázname:
`nac.automation.rules`, `nac.automation.rules.run` (s id politiky a revíziou), `nac.automation.rules.skipped`,
`nac.automation.suspended`, `policies.auto_enforce` a samotná akcia ako `nac.<connector>.<action>` od `rule:<policy id>`.

Každá zmena bezpečnostných volieb konektora je v auditnom zázname tiež, ako `nac.connector.safety_options`, s tým, kto
ju urobil, a pre každú voľbu so starou a novou hodnotou: *Allow DENIS to create deny rules*, chránené adresy a
siete, smerované siete, najviac pravidiel, ktoré smie DENIS držať, zoznamy, skupiny a VLAN, s ktorými pracuje, overovanie TLS a kľúča hostiteľa,
pripnutý certifikát (pomenovaný krátkym odtlačkom) a to, či sa konektor používa. Heslá a
tokeny sa tam nikdy nezapisujú. Núdzový vypínač a hodinový limit (`nac.settings`) a laboratórne prepínače (`nac.lab`)
sa tiež zaznamenávajú s predchádzajúcou hodnotou. Keď je voľba zakazujúcich pravidiel vypnutá, alebo uložená ako čokoľvek iné než skutočné
„on“, DENIS blokovanie toku odmietne v pláne aj znova pri použití.

## Zariadenia „Nezasahovať“

DENIS na niektorých zariadeniach nikdy nekoná, nech žiadate čokoľvek: na vlastnej adrese, bráne, DNS alebo adresárovom serveri (podľa typu, ktorý ste mu dali) a na switchoch, ktoré číta. Každý konektor má tiež vlastné zoznamy nikdy neblokovať (adresy, siete, hardvérové adresy, mená VM). Tie zostávajú presne tak, ako sú.

Nad nimi je jeden zoznam pre celú inštaláciu, **zoznam Nezasahovať**, v časti *Zariadenia „Nezasahovať“* v **Sieť → Pripravenosť**: zariadenia, na ktorých DENIS nikdy nekoná. Zariadenie na ňom odmietne každý konektor a každá akcia s portom switcha („nikdy sa nedotýkaj môjho bezpečnostného PLC“, povedané raz). Položka je zariadenie z registra, IP adresa, MAC adresa alebo sieť. Tá istá obrazovka tiež ukazuje, len na čítanie, vstavané pravidlá DENIS a zoznamy konektorov, takže odpoveď na otázku „je toto zariadenie chránené a prečo?“ je na jednom mieste.

Akcia na porte switcha sa pýta aj na zariadenia **za portom**. Tam, kde ich zariadenie menuje (porty UniFi, Meraki a MikroTik, sieťový adaptér hosťa Proxmox alebo počítača Hyper-V), DENIS port odmietne, keď je jedno z nich na zozname Nezasahovať, je to DENIS, brána alebo infraštruktúra, je na vlastnom zozname nikdy neblokovať daného konektora, alebo je to zariadenie, z ktorého ste prihlásený. Plán menuje zariadenia, ktoré budú odrezané. Tesne pred zápisom sa prečítajú znova, takže sa zohľadní aj zariadenie, ktoré sa na zoznam dostalo alebo sa pripojilo až po pláne; zoznam, ktorý sa nedá prečítať, port odmietne. Keď zariadenie nemenuje žiadne alebo ich je viac ako 100, plán má upozornenie, ktoré zaškrtnete, a automatizácia nechá port na človeka. Uvoľnenie toto nikdy nezdrží.

Položka zariadenia sa drží zariadenia: keď sa dve kópie jedného zariadenia zlúčia (kópia z pripojenej lokality do miestnej) alebo sa rozdelená hardvérová adresa zloží späť, položka potom pomenúva zariadenie, ktoré zostane, rovnako ako výnimky z pravidiel a sledovania. Od 4.6.2 to isté platí pre člena zóny a pre subjekty, vyňaté subjekty a protistrany zoznamu povolení, ktoré vyberajú zariadenie (každá zmena s vlastným riadkom histórie), a pre skúšobné záznamy pravidla a pripravený plán. Robí sa to zo záznamu o zlúčení, takže k tomu dôjde aj po reštarte medzitým.

Zoznam môže len pridávať odmietnutia. Pridanie položky nevyžaduje heslo, lebo robí DENIS opatrnejším. Odstránenie vyžaduje vaše heslo, lebo znova umožňuje blokovanie; ten, kto položku pridal, ju môže počas prvých desiatich minút vziať späť bez hesla. Obe sa auditujú (`nac.hands_off.add`, `nac.hands_off.remove`). API je pod `/api/network/hands-off` (pozri referenciu API).

## Reagovať

V paneli zariadenia, v incidente, na mape a na porte switcha otvorí **Reagovať…** jeden dialóg. Nežiada vás vybrať
zo zoznamu: otvorí sa s odpoveďou už vyplnenou, nakreslenou ako tri označené riadky, ktoré vyzerajú ako výberové prvky.
Pod nadpisom jeden riadok len na čítanie hovorí, o ktoré zariadenie ide, akú má adresu a kde je.

* **Čo DENIS urobí**: reakcia, napríklad *Zablokovať zariadenie*. Poznámka pod ním hovorí *Odporúčané.* alebo *Vybrali ste vy.*
* **Cez**: zariadenie a ako to urobí, napríklad *UniFi Gateway · blocks the Wi-Fi client by its MAC address*. Metóda
  sa zobrazuje vždy, aj keď má zariadenie len jednu. Poznámka pod ňou hovorí prečo: *Recommended: the controller
  shows it connected on Wi-Fi at Office AP, and UniFi Gateway routes its network (checked).* Experimentálne metódy nesú
  značku *Experimentálny* v hodnote aj v nadpise.
* **Ako dlho**: päť prednastavení a **Viac** (Vlastná…, Trvalé), s časom, kedy sa skončí. Pri *Ukončiť jeho relácie* riadok hovorí,
  že trvanie netreba.

Pod riadkami **Čo sa zmení** hovorí v jednom krátkom bloku, čo plán mení, čo pokrýva a jeho prvé obmedzenie; riadok
**Podrobnosti** otvorí všetko (presné riadky, čo odreže, obmedzenia, vedľajšie účinky). Upozornenia, ktoré treba zaškrtnúť, sú
priamo pod ním, pred dôvodom. Bežný prípad má štyri kroky: prečítať riadky, ak chcete, zmeniť trvanie,
napísať dôvod, zadať heslo a stlačiť **Použiť**. Dovtedy sa nič nemení.

![Dialóg reakcie pre notebook na Wi-Fi: tri riadky, čo sa zmení, dôvod a heslo](../../docs/img/respond-plan.png)

Zmena jedného riadka znova odvodí to, čo od neho závisí, a povie to. Keď zmeníte reakciu, sieťové zariadenie zostáva, ak
vie novú reakciu urobiť (svojou preferovanou metódou), inak sa vezme odporúčanie pre novú reakciu a poznámka
pod *Cez* sa začína *Zmenené podľa tejto reakcie.* Keď ju nič neurobí a nič nie je odporúčané, *Cez*
sa zmení na **Vyberte sieťové zariadenie** a jeho zoznam sa otvorí.

**Čo DENIS odporúča a čo za vás nikdy neurobí.** Odporúčané sieťové zariadenie sa vyberá len zo sieťových zariadení, o ktorých sa vie,
že sú na ceste zariadenia: firewall alebo brána, ktorých *smerované siete* obsahujú adresu zariadenia (overené alebo z vašich
nastavení), alebo port switcha, ktorý DENIS pozná s istotou. Kontrolér, ktorý ukazuje zariadenie ako online, nie je dôkazom cesty.
Pri zariadení, ktoré kontrolér ukazuje ako pripojené na Wi-Fi, sa vyberie blokovanie klienta tohto kontroléra, keď je jeho metóda
overená (UniFi: overené na nanoHD za Cloud Gateway Ultra); pri drôtovom alebo neznámom klientovi sa vyberie vlastná
politika brány a blokovanie klienta vyžaduje laboratórny prepínač ako predtým. Keď majú dve sieťové zariadenia rovnaký dôkaz
(„Two gateways can stop this device“), keď sa nič nepovažuje za cestu, alebo keď je zariadenie videné len za
zdieľaným portom, **nevyberie sa nič**: riadok *Cez* hovorí **Vyberte sieťové zariadenie** a jeho zoznam sa hneď otvorí. Firewall, o ktorom
sa nevie, že je na ceste, zdieľaný alebo neprístupový port, trvalé trvanie a experimentálna metóda sa vždy dajú vybrať
ručne, nikdy za vás: každé si pýta vlastné zaškrtnutie, slovami, aké vždy malo. Automatizácia nikdy nekoná na pláne s
upozornením.

**Zoznamy.** Kliknutím na hodnotu riadka sa priamo pod ním otvorí zoznam; naraz je otvorený len jeden a zvyšok
dialógu zostáva na mieste. Hlavička zoznamu je krátka (*Šípky presúvajú, Enter vyberie*), takže tlačidlo zavrieť zostáva vo svojom riadku.

* *Čo DENIS urobí*: reakcie, ktoré server pre tento cieľ ponúka (zablokovať zariadenie, vypnúť jeho port, ukončiť jeho
  relácie, dať zariadenie do karantény, **Zablokovať jedno spojenie…**), každá so zariadením, cez ktoré ide, a značkou *Odporúčané*
  tam, kde platí.
* *Cez*: jedna položka na zariadenie. Zariadenie s jednou metódou je jedna voľba s metódou pod názvom;
  zariadenie s dvoma a viac metódami je nadpis s jednou voľbou na metódu, takže výberom metódy vyberiete aj zariadenie.
  Každá položka hovorí, ako DENIS vie, že je na ceste zariadenia (alebo prečo nie je). *Na ceste tohto zariadenia* je otvorené;
  **Ďalšie zariadenia (n)** (mená sa objavia po otvorení), **Iba ručne (n)** (zdieľaný alebo neprístupový port, za ktorým je zariadenie
  videné, s počtom) a **Tu nie je dostupné (n)** sú zatvorené riadky s počtami. Pri viac ako desiatich
  zariadeniach sa objaví filtračné pole.

Šípky prechádzajú voľbami otvoreného zoznamu (aj tými vnútri skupiny), Enter vyberá, Esc zavrie najprv zoznam
a potom dialóg. Na úzkej obrazovke sú popisy nad hodnotami, zoznam má celú šírku a päta je
poskladaná v poradí Heslo, Použiť, Zrušiť.

Keď DENIS odmietne, odmietnutie je vnútri **Čo sa zmení** s dôvodom a polia **Dôvod** a **Heslo**
sú vypnuté: odmietnutie nemožno obísť, takže cesta von je vyššie, v riadkoch (zmeňte, čo DENIS urobí, alebo
zariadenie), alebo dialóg zavrieť.

![Dialóg reakcie, keď DENIS nevie, ktoré zariadenie prenáša prevádzku](../../docs/img/enforcement-respond-hand.png)

Keď nie je nič možné, dialóg neukáže žiadne riadky, len prvý krok, ktorý by to zmenil („Zapnúť vynucovanie“,
„Pridať konektor firewallu“, „Povedať DENIS, ktoré siete smeruje …“, „Otvoriť prístupové údaje na zápis“, „Umiestniť ručne na port
prepínača…“) a každú príčinu pod **Tu nie je k dispozícii**. Zariadenie, ktoré je **Nezasahovať**, to povie, aj s tým, ako ho
zo zoznamu odstrániť.

To, čo nie je k dispozícii, je zložené do **Tu nie je dostupné (n)**, s **jedným riadkom na príčinu**, nie jedným na reakciu: štítok, ktorý slovami hovorí, o aký druh príčiny ide, jednoduchá veta a odkaz **Riešenie:** na presný ovládací prvok, ktorý to zmení. Štítky:

| Štítok | Význam |
|---|---|
| Hardvér | Zariadenie to nevie (switch nedokáže zablokovať jedno zariadenie). Nikdy sa nemení. |
| Verzia | V tejto verzii DENIS nie je postavené. |
| Nastavenie | Môžete to zmeniť: pozastavený konektor, chýbajúce nastavenie, switch bez prístupových údajov na zápis, vypnuté vynucovanie. |
| Len laboratórne | Laboratórny prepínač v *Nastavenia → Politika reakcie* je vypnutý. |
| Oprávnenie | Vášmu účtu chýba oprávnenie; udelí ho iný administrátor v *Používatelia*. |
| Bezpečnosť | DENIS odmieta zámerne, napríklad preto, že zariadenie je Nezasahovať. |
| Dáta | DENIS nemá informácie, napríklad zariadenie nevidel na porte switcha. |

**Adresy, ktoré má zariadenie teraz (4.2.1).** Všade, kde sa DENIS pýta, kde je zariadenie teraz, sa používa jedno pravidlo: ktorý
firewall je na jeho ceste, na ktorú adresu dialóg reakcie a automatizácia konajú, a kontrola, či adresa a
hardvérová adresa cieľa patria k sebe. Rozhoduje najnovšie pozorovanie. Súčasná adresa IPv4 zariadenia je jeho
najnovšia; iná adresa IPv4 sa počíta za súčasnú len vtedy, keď bola videná do dvoch minút od nej (jedno rozhranie, ktoré
naozaj drží dve adresy, sa vidí na oboch stále). Každá staršia adresa je história: notebook presunutý z portu na
port alebo zo siete do siete sa posudzuje podľa toho, kde je teraz. Pri IPv6 sa najnovšia adresa počíta, keď bola videná
do dňa od najnovšieho pozorovania zariadenia, a každá iná, ktorá bola videná do 15 minút od najnovšieho pozorovania.
Sieťové zariadenia (brána, router, firewall, switch, prístupový bod alebo kontrolér) si ponechávajú každú adresu z posledného
dňa, lebo adresy ich rozhraní sa vidia zriedka a v rôznych časoch. Keď DENIS pozná zariadenie cez
niekoľko senzorov jednej lokality, všetky ich pozorovania sa počítajú ako jedno zariadenie; senzor inej lokality adresu nikdy nepridá
(dve lokality môžu používať tie isté súkromné adresy). Adresa videná s dvoma hardvérovými adresami patrí tej, s ktorou bola videná
naposledy; dve zariadenia videné s ňou v rovnakom čase sú rozpor a plán odmietne. Ochrana proti konfliktu adries
(4.7.0: dve zariadenia, ktoré držia adresu cieľa teraz, len podľa inventára) používa to isté pravidlo: riadok videný
s adresou predtým, než ju prevzalo iné zariadenie, je história a nikdy nie druhý držiteľ; dve zariadenia sú držitelia teraz len
vtedy, keď boli obe videné s adresou do dvoch minút od seba pre IPv4, do pätnástich minút pre IPv6. Otvorené
upozornenie na konflikt adries odmietne blokovanie adresy, o ktorej je, a blokovanie podľa hardvérovej adresy
zariadenia, ktoré menuje; upozornenie o inej adrese zariadenia nie, a ani konflikt, ktorý sa iba zaznamenal (4.11.0).
Zariadenie s
drôtovým a Wi-Fi rozhraním má dve hardvérové adresy, teda dve súčasné adresy: plán uvádza druhé rozhranie
pod tým, čo akcia nepokrýva. Keď reagujete na zariadenie, akcia vezme jeho najnovšiu súčasnú
adresu v sieti, ktorú firewall smeruje, inak najnovšiu súčasnú adresu IPv4; plán ukazuje adresu, na ktorú koná.
Keď bolo s najnovšou adresou videné iné zariadenie do 15 minút pred týmto alebo odvtedy, DENIS nevie povedať, či toto zariadenie na ňu
prešlo, alebo s ňou len raz odpovedalo: vtedy preň nemá žiadnu adresu IPv4 a nepoužije ani túto adresu, ani staršiu (4.11.0). Skúste to
znova, keď bude zariadenie videné na vlastnej adrese. Adresa, ktorú zdieľajú dve prepojené rozhrania jedného zariadenia, je vlastnou
adresou zariadenia, nie konfliktom dvoch zariadení, a akcia sa týka rozhrania, ktoré s ňou bolo videné naposledy; metóda, ktorá koná
podľa hardvérovej adresy, pokrýva len toto rozhranie. Keď sa prepojenia medzi rozhraniami nedajú prečítať, plán odmietne alebo sa
opýta ako pri dvoch zariadeniach.
Plán posudzuje cestu podľa každej súčasnej adresy zariadenia, nie len podľa tej: firewall, ktorý smeruje len
staršiu, na ceste nie je a plán vás žiada zaškrtnúť jeho upozornenie. Kým zariadenie používa naraz dve adresy IPv4
(videné do dvoch minút od seba), toto upozornenie nesie každý firewall, ktorý smeruje len jednu z nich, nech bola
ktorákoľvek adresa videná naposledy (4.10.1), takže automatika vtedy nekoná. Keď sa zoznam zariadení nedá prečítať, DENIS sa
neuchýli k jednému riadku: cesta je neznáma.

Odmietnutia pre samotný DENIS, bránu a DNS alebo adresárové servery (od 4.10.1 upozornenie, keď to hovorí iba otvorený
port alebo odhadnutý typ) stále pozerajú na každú adresu, ktorú takéto zariadenie kedy malo. Adresa, s ktorou bolo
videné len viac ako deň pred vlastným najnovším pozorovaním a s ktorou bolo odvtedy videné iné zariadenie tej istej
lokality, už neodmieta: plán namiesto toho nesie upozornenie `protected_earlier`, ktoré človek zaškrtne po overení, že
chránené zariadenie ju už nepoužíva; automatizácia na ňu nikdy nekoná. Lokálna linková adresa IPv6 (`fe80::`) takto
ochranu nikdy nestráca. Adresa brány, ktorú DENIS našiel (ručne, s istotou alebo pravdepodobne), vždy odmieta, nech s
ňou bol videný ktokoľvek naposledy, keď ju ukazuje niečo okrem odpovedí DHCP (človek ju potvrdil, zachytávajúci
hostiteľ cez ňu smeruje, nesie internetovú prevádzku, alebo tam smeruje pravidelne dopytovaný switch). Adresa, ktorú
ako router uvádzajú len odpovede DHCP (za posledné dva týždne), nesie upozornenie `protected_dhcp_router`: človek ho
zaškrtne po overení, že to nie je brána; automatizácia na ňu nikdy nekoná. Keď sa údaje o bráne nedajú prečítať, akcia
je odmietnutá (4.2.2).

**Vlastné zariadenie konektora (4.2.1).** Konektor nikdy nekoná na zariadení, ktoré spravuje: na adrese, ktorú má nastavenú na
pripojenie, na každej adrese, ktorú jeho zariadenie samo uvedie cez overené spojenie, na každej hardvérovej adrese zariadenia
a na každej adrese, ktorú ktorýkoľvek riadok jednej z týchto hardvérových adries (z každého senzora) držal do dňa od najnovšieho pozorovania
toho riadka, vrátane lokálnych linkových. Takáto adresa prestane byť vlastnou adresou zariadenia len vtedy, keď ju teraz drží iné zariadenie
lokality konektora a bolo s ňou videné viac ako hodinu (najväčší rozdiel hodín, aký DENIS medzi senzormi prijíma)
po tom, ako zariadenie konektora; čokoľvek menej odmietne. Adresa, ktorú zariadenie držalo len krátko dávno,
nie je jeho vlastná.

**Ktorý konektor je na ceste zariadenia (4.2).** Hlavné skupiny obsahujú len to, o čom DENIS vie, že na zariadenie pôsobí:
firewall, ktorého *smerované siete* obsahujú jednu zo súčasných adries zariadenia, a port switcha, ktorý DENIS pozná s
istotou. Rozhoduje, kde je zariadenie **teraz**: keď sa
zariadenie presunulo zo siete jedného firewallu do siete druhého, firewall, ktorý smeruje len jeho staršiu adresu, je uvedený pod
*Ďalšie zariadenia* (adresa druhej rodiny prehrá len vtedy, keď bola naposledy videná o hodinu alebo viac skôr). Kontroly, ktorým
nesmie ujsť adresa, ktorú zariadenie nedávno držalo (otvorený konflikt ARP, chránená sieť, v ktorej zariadenie bolo skôr),
si zachovávajú dlhšie spätné hľadanie. Všetko ostatné je stále uvedené, nikdy skryté, každé na vlastnom riadku s dôvodom, a
automatizácia to nikdy neodporučí ani nepoužije; plán vás žiada zaškrtnúť jeho upozornenie:

* **Zariadenie smeruje iná brána** („192.168.12.10 is routed by Palo Alto PA-220, not by FortiGate 40F“).
* **Neuvádza sieť tohto zariadenia / nemá nastavenú žiadnu sieť**: DENIS to nevie určiť, lebo firewall nemá žiadne smerované
  siete, ktoré by adresu obsahovali, alebo žiadne.
* **Nepozná toto zariadenie**: konektor koná na samotnom zariadení (hypervízor, cloudová skupina, NSX, Meraki,
  RADIUS) a DENIS nemá nič, čo by hovorilo, že zariadenie patrí k jeho.

Každé je položkou pod **Ďalšie zariadenia** s týmto dôvodom; jej výber je ručná voľba.

UniFi (zónová firewallová politika brány a blokovanie klienta), SonicWall a WatchGuard sa na ceste počítajú ako firewally
s vlastnými smerovanými sieťami, rovnako ako FortiGate alebo Palo Alto: nastavte ich na konektore, inak zostanú
pod *Ďalšie zariadenia*. **Vypnúť port** a **Presunúť port do karanténnej VLAN** pri zariadení idú len
cez switch, o ktorom DENIS vie, že je zariadenie doň zapojené: vlastná akcia s portom routera, kontroléra alebo hypervízora
nikdy nepôsobí na switch iného výrobcu a zoznam schopností ju označí *not the switch of this device*.

**Poloha.** Dialóg hovorí, kde je zariadenie zapojené (v riadku pod nadpisom aj v zozname zariadení), ako to DENIS vie (*oznámené zariadením*
cez LLDP, alebo *naučené z tabuľky preposielania switcha*) a ako staré je čítanie („switch read 3 minutes ago“). Oznámenie
LLDP na porte, na ktorom tabuľka preposielania toho istého switcha zariadenie už neuvádza, hoci ho uvádza na
inom porte, je miesto, kde zariadenie bolo, nie kde je: vyhráva tabuľka preposielania. Umiestnenie na inom porte v
posledných dvoch čítaniach robí polohu neistou, kým sa čítania nezhodnú, takže medzitým sa žiadna akcia s portom nenavrhuje. Od 4.6.2 akcia s portom vyžaduje aj to, aby toto zariadenie bolo jediné, ktoré switch na ten port za posledných 7
dní umiestnil (jeho história umiestnení): tichý prístupový bod alebo malý nespravovaný switch ukazuje v noci pár
čítaní jedného hovoriaceho klienta a vypnutie portu by vypalo aj všetko za ním. Takýto port je *Zdieľané*, s
vetou „The switch also placed n other devices on … in the last 7 days“, a žiadna akcia s portom sa nenavrhuje; telefón,
ktorý sa na porte sám ohlási, sa nepočíta, a zariadenie, ktoré switch umiestnil *za* port (v deň, keď port
vyzeral ako stolový switch alebo vyťažený port), sa počíta. Vlastná história zariadenia na tomto porte musí siahať 7 dní dozadu: na
nedávno pridanom switchi alebo porte prečítanom po prvý raz je história portu kratšia ako 7 dní, dialóg to povie a
žiadna akcia s portom sa nenavrhuje, kým nebude. Keď sa história nedá prečítať, akcia s portom sa tiež nenavrhuje.
Otestované proti náhradným dátam switcha v testoch; na skutočnom zariadení neoverené.

**Pomalé metódy.** Metóda, ktorá potrebuje commit na firewalle (PAN-OS: zakazujúce pravidlo pri *Zablokovať spojenie*, statické blokovacie
a karanténne skupiny), to povie v svojom riadku aj v dialógu plánu: commit trvá na PA-220 minúty. Na rýchle
obmedzenie použite *Zablokovať zariadenie* s dynamickou skupinou adries, ktorá nepotrebuje commit a zaberie za
sekundy. Keď je pri takej metóde zvolených menej než 10 minút, plán povie, že je to krátky čas (4.11.0): commit môže
trvať 3 minúty a uvoľnenie ďalšie také.

Zariadenie, ktoré je **Nezasahovať**, nedostane nič než toto oznámenie. Každé odmietnutie a upozornenie v pláne nesie ten istý štítok a odkaz **Riešenie:** ako riadky *Tu nie je k dispozícii*.

## Switche, ktoré nevedia povedať, kde zariadenie je

Switch, ktorý nedáva tabuľku preposielania (D-Link DGS-1100-08V2 je jeden taký), nevie DENIS povedať, na ktorom porte je zariadenie, preto sú na ňom akcie s portmi odmietnuté. Administrátor môže zariadenie na port umiestniť ručne (**Experimentálne**, pozri [rýchle nastavenie D-Link](nac/snmp.md#rýchle-nastavenie-d-link-dgs-1100) a príručku o switchoch): odmietnutie sa potom zmení na upozornenie na zaškrtnutie, možné je len vypnutie portu a umiestnenie skončí po 30 dňoch alebo pri zmene linky portu.

## Dialóg plánu

Každá akcia sa začína plánom. Dialóg ukazuje, čo by DENIS urobil, v troch riadkoch, umožní vybrať konektor a
trvanie, vypíše, čo by odrezal, ukáže každé odmietnutie a upozornenie a pýta si váš dôvod a heslo.
Na zariadení sa nič nezmení, kým nestlačíte Použiť.

**Na čo sa to vzťahuje.** Plán presne hovorí, kam akcia dosiahne. Akcia na adresu (zablokovanie zariadenia na
firewalle, karanténny zoznam adries, ukončenie relácií podľa adresy) pokrýva **túto jednu adresu**, IPv4 alebo IPv6, ako je uvedená:
ostatné adresy zariadenia (druhé rozhranie, jeho IPv6 adresa vedľa IPv4, adresa v inej
sieti) nepokrýva a plán vypíše tie, ktoré DENIS videl za posledných sedem dní, s tým, ako dávno, aby ste
na ne mohli konať samostatne; adresa, ktorú má teraz iné zariadenie, samotný DENIS alebo brána, sa vynechá. Pri zariadení s viacerými
rozhraniami (4.11.0) koná akcia, ktorá menuje zariadenie, na rozhraní, ktoré je aktívne: keď bol jeho vlastný riadok naposledy videný
viac ako 15 minút pred iným jeho rozhraním, plán menuje hardvérovú adresu, adresu a port switcha tohto rozhrania. Automatická akcia
neprechádza na iné rozhranie: čaká na človeka. Konektor, ktorý koná na hardvérovú adresu, povie, že pokrýva zariadenie podľa nej.
Blokovanie toku uvádza protokol a port, alebo povie, že pokrýva akýkoľvek protokol a akýkoľvek port, keď tok žiadny neuvádza,
a či je pokrytý opačný smer. Tie isté vety sa držia s akciou (*Aktívne reakcie* a
podrobnosti akcie), v auditnom zázname a v oznámení.

V dialógu je plán jeden krátky blok **Čo sa zmení** (čo robí, čo pokrýva, jeho prvé obmedzenie) s **Podrobnosti** pod ním: presné riadky, čo pokrýva a nepokrýva, čo odreže, každé obmedzenie, či prežije reštart, ako sa vracia späť, poznámky a či bola metóda otestovaná na skutočnom zariadení alebo v pieskovisku výrobcu. Nasledujú upozornenia, len ak nejaké sú, so zaškrtávacími políčkami, ktoré smie zaškrtnúť len človek, ako prvými. Pri **jednom** upozornení je jeho zaškrtnutie potvrdením; pri dvoch a viacerých nasleduje ešte jeden riadok, *Prečítal som si týchto n upozornení a chcem pokračovať*. **Dôvod** je povinný (5 až 200 znakov, vlastnými slovami, lebo ide do auditného záznamu; narastie na štyri riadky a nikdy sa neoreže) a začína prázdny. Päta je jeden riadok: *Nič sa nezmení, kým nepoužijete*, koľko z hodinového limitu je použité, *Skontrolovať znova*, vaše heslo, **Zrušiť** a **Použiť** (na telefóne sa päta poskladá s **Použiť** ako prvým). **Zablokovať spojenie…** si svoje polia (zaznamenané spojenie, protokol, port, oba smery) necháva v kompaktnom riadku, každé so štítkom, ktorý hovorí, odkiaľ hodnota pochádza.

## Aktívne reakcie

*Sieť → Reakcia* vypisuje, čo platí, neúspešné odstránenie ako prvé. Každý riadok má **Uvoľniť** (bez hesla), **Predĺžiť**
(heslo; nie pri *Ukončiť relácie*, ktoré nenecháva nič trvalé, ani pri zázname spred 4.1) a, keď DENIS
nevedel zmenu potvrdiť, **Skontrolovať teraz**. To isté pre dané zariadenie ukazuje jeho okno
(od 4.11.0 aj zablokované spojenie zariadenia) a *Zobraziť na stránke Reakcia* vedie na riadok tu. Od 4.11.0 zoznam
zariadení každé také zariadenie označí *Aktívna reakcia*, pre tých, ktorí smú akcie vidieť; aj označenie vedie sem.
*Ukončiť relácie*, ktoré DENIS
nevedel potvrdiť, zostane v zozname desať minút, bez času konca a bez Uvoľniť: stane sa raz a nenecháva nič v platnosti.

Časový limit akcie sa počíta od chvíle, keď zmena platí, nie od kliknutia: kým sa akcia spúšťa (commit alebo nasadenie môže trvať
minúty), zoznam neukazuje odpočet. Ak DENIS prestane čakať skôr, než zariadenie odpovie, akcia je *nepotvrdená* a jej čas sa počíta
odvtedy.

**Predĺžiť** ponúka dva spôsoby a skôr, než zadáte heslo, ukáže nový koniec ako čas na hodinách:

* **Pridať k zostávajúcemu času** (predvolené): pri 4 zostávajúcich minútach sa pridaním 15 minút skončí o 19 minút.
* **Skončiť o tento čas odteraz**: akcia skončí 15 minút od teraz. To ju nikdy nemôže ukončiť skôr, než bolo plánované;
  DENIS to povie a odmietne.

Voľbou *Trvalé* ju necháte, kým ju niekto neuvoľní (zaškrtnite políčko). Auditný záznam zapíše, ktorý spôsob sa použil, a
starý aj nový čas konca. Zostávajúci čas sa drží v celých minútach (zaokrúhlených nahor), takže akciu stratenú na zariadení
možno s ním vrátiť, a keď dvaja ľudia predlžujú tú istú akciu v rovnakej chvíli, zapíše sa len prvý: druhému
sa povie, že sa akcia posunula, a môže to skúsiť znova nad novým koncom.

**Skontrolovať teraz len číta** (4.6.0). Kontrola akcie, spätné čítanie v hodinovej kontrole ani plán zariadenie nikdy nemenia.
Tam, kde DENIS sám vracia chýbajúcu časť vlastnej zmeny (reťazec mien MikroTik, stratený tag Palo Alto), je to
samostatný krok hodinovej kontroly, zaznamenaný s akciou a auditovaný, a čaká na zapnuté vynucovanie a na
potvrdenie aktualizácie. Je to nový zápis akcie, preto sa riadi aj tým, čím sa riadi nové blokovanie (4.6.2): kým je
konektor pozastavený alebo sú vypnuté laboratórne prepínače, ktoré akcia potrebuje, nič sa nevráti; akcia zaznamená prečo
(`repair_held` v overení) a oznámenie o odchýlke povie, že DENIS ju nezmenil. Uvoľnenie stále funguje.

**Predĺženie sa znova pýta ochrán (4.10.1).** Predĺženie sa odmietne (`409 not_extendable`), kým je konektor
pozastavený, a keď sa zo zariadenia medzitým stalo také, ktoré DENIS nikdy neblokuje (Nezasahovať, brána, samotný
DENIS). Uvoľnenie stále funguje.

**Predĺženie najprv prečíta zariadenie.** Skôr než sa koniec posunie, DENIS blokovanie prečíta zo zariadenia (okrem prípadu, keď
konektor obnovuje koniec na samotnom zariadení, ako Palo Alto pri časovanom tagu). V platnosti, alebo zmenené, ale stále tam:
predĺženie pokračuje. Na zariadení už nie je (napríklad odstránené ručne), alebo nastavené, ale ešte neplatné: predĺženie je odmietnuté,
koniec zostáva a odpoveď to povie (`409`, kód `block_not_on_device` pre blokovanie, ktoré je preč, s cieľom, akciou a
zariadením pod `respond`). Žiadna odpoveď zo zariadenia: odmietnuté ako nepotvrdené (`extend_unconfirmed`), koniec zostáva.

**Predĺženie sa najprv zapíše (4.5.2).** Skôr než sa zariadenie opýta, DENIS zaznamená zámer (nový koniec, kto požiadal, ktorý
proces) ako otvorený krok akcie `extend_intent`, v tej istej transakcii, ktorá kontroluje stav a koniec akcie; otvorené môže byť len jedno predĺženie
akcie, takže zápisy na zariadenie pre jednu akciu sa nikdy neprelínajú (`409 extend_in_progress`). Keď je strana zariadenia hotová, jedna transakcia
zámer zavrie a posunie koniec, len ak je zámer stále otvorený a akcia má stále koniec, z ktorého sa požiadavka počítala. Koniec v účtovnej knihe tak
nikdy neprekročí koniec na zariadení: ak zariadenie nový koniec prijalo, ale účtovnú knihu sa nepodarilo zapísať, alebo sa proces medzitým zastavil, odpoveď je
„neisté“, koniec zostáva a zámer sa zavrie bez opätovného odoslania predĺženia. Od 4.6.2 predĺženie, ktorého volanie na zariadenie sa vrátilo,
vždy pred odpoveďou zavrie svoj zámer: vyriešením prečítaním zariadenia, alebo, keď zariadenie neodpovedá alebo sa koniec nedá
uložiť, zavretím s ponechaním skoršieho konca. Uvoľnenie ani koniec blokovania tak nikdy nebrzdí predĺženie, ktoré skončilo. Otvorený zostane len zámer,
ktorý nechal zastavený proces (alebo volanie zariadenia, ktoré sa nikdy nevráti), a zavrie sa *prečítaním* zariadenia (ďalšie predĺženie po čakaní,
alebo zosúlaďovacia úloha). Firewallu, ktorý neukazuje zostávajúci čas, sa možno opýtať len na to, či blokovanie tam je; DENIS ponechá skorší koniec a
vtedy uvoľní.

**Predĺženie a uvoľnenie nikdy nezapisujú obe (4.5.2, tretia revízia).** Nárok uvoľnenia na akciu je jediné porovnaj-a-nastav v databáze, ktoré
je odmietnuté, kým je predĺženie akcie otvorené (`extend_open`: „Another extend of this action is still running ...“), takže uvoľnenie sa nemôže začať
medzi záznamom predĺženia a jeho zavretím. Posledná kontrola predĺženia pred požiadavkou (stav a koniec akcie a to, že jeho vlastný záznam je
stále otvorený) sa robí tesne pred opýtaním zariadenia; uvoľnenie, ktoré začalo skôr, alebo záznam, ktorý vyrovnanie zavrelo, lebo jeho proces
posúdilo ako preč, zastaví predĺženie skôr, než sa čokoľvek odošle. Otvorený záznam, ktorého proces je preč, sa zavrie prečítaním zariadenia (blokovanie preč alebo stále
tam; skorší koniec zostáva) a uvoľnenie pokračuje. Výsledok uvoľnenia zaznamená len nárok, ktorý ho odoslal (nárok nesie
generáciu v overení akcie): prevzatie, ktoré nárok nahradilo, kým sa zariadenie pýtalo, sa neprepíše. Čo databáza
nedokáže rozhodnúť, je čas medzi poslednou kontrolou a vlastnou požiadavkou konektora a účinok už odoslanej požiadavky, ktorú zariadenie uplatní
neskoro: pre ne účtovná kniha ponechá skorší koniec a povie to („DENIS keeps the earlier end“), nikdy netvrdí neskorší, ktorý nepotvrdil.

**Natívne predĺženie sa po každom čakaní znova pýta na vlastnú operáciu (4.5.3, štvrtá revízia).** Povolenie pre predĺženie, ktoré obnovuje koniec na samotnom
zariadení (časovaná registrácia Palo Alto), nesie záznam denníka predĺženia a generáciu nároku akcie, aké boli pri
kontrole databázy. Po zámku procesu a prečítaní registrovaných tagov (oboje môže trvať tak dlho, koľko potrebuje firewall) a tesne
pred jedinou požiadavkou sa konektor databázy pýta znova: záznam musí stále byť otvoreným predĺžením akcie a generácia nároku
rovnaká. Vyrovnaný alebo nahradený záznam, alebo uvoľnenie, ktoré si akciu nárokovalo, neodošle nič. Požiadavku, ktorá už odišla, nemožno odvolať:
výsledok potom hovorí, že firewall prijal nový časový limit, kým sa akcia posunula ďalej, účtovná kniha drží skorší koniec a DENIS adresu uvoľní
vtedy (firewall ju môže dovtedy držať dlhšie).

**„Nič nebolo odoslané“ sa dokazuje, nepredpokladá (4.5.3, štvrtá revízia).** Transport konektora, ktorý sa na prenájom pýta v poslednej chvíli
(ASA, FMC, FDM, Check Point, UniFi, FortiGate, od 4.5.3 Palo Alto a od 4.6.0 MikroTik a RADIUS CoA), rozlišuje: kontrolný bod odmietol pred prvou
požiadavkou zápisovej cesty (typované `NotSent`: „DENIS sent nothing to the device, so nothing was changed“), požiadavka, na ktorú zariadenie odpovedalo
odmietnutím (nič sa nezmenilo, takže prenájom stratený pri jej opakovaní stále znamená „neodoslané“), spojenie, ktoré zlyhalo pred prenosom požiadavky (DNS,
pripojenie, handshake TLS alebo politika: tiež „neodoslané“, videné sondou okolo transportu HTTP agenta, `nac_kit::wire`), a všetko ostatné, čo
zostáva „neznáme“ a prečíta sa späť (požiadavka, ktorej prvý bajt odišiel, skoršia požiadavka, ktorá môže platiť, transport bez sondy). Skorší
možný účinok je samostatný príznak, takže odmietnuté opakovanie nikdy neskryje skoršiu požiadavku, ktorá mohla byť uplatnená. Uloženie, ktoré ASA neprijala
(`write memory`), necháva zmenu v bežiacej konfigurácii; výsledok to teraz povie slovami, nie len ako preskočený krok.

**Brána medzi krokmi zmeny (4.6.2).** Od 4.6.2 si každý konektor berie lístok na každú požiadavku (deväť vyššie od 4.6.0,
ostatných trinásť od 4.6.2). Lístok požiadavky, ktorá používa alebo predlžuje, sa tesne pred odchodom požiadavky pýta na tri veci: prenájom,
núdzový vypínač a zadržanie pre aktualizáciu. Vypnutý núdzový vypínač, aktualizácia, ktorá začne zadržiavať zmeny, alebo stratený prenájom uprostred
zmeny s viacerými krokmi ju teda zastaví pred ďalším krokom. Nič ďalšie sa neodošle; to, čo urobili skoršie kroky, zostáva na zariadení,
DENIS zariadenie prečíta späť a akcia je „nepotvrdené“ (alebo „partial“, keď krok, ktorý sa mal vrátiť, stále platí),
nikdy „v platnosti“ a nikdy „uvoľnené“, aj keď zariadenie prečíta späť celú zmenu (vrátane kroku vynechaného, ktorý bol len
z najlepšej snahy, napríklad ukončenie otvorených spojení). Odpoveď povie prečo („Enforcement was switched off while this action was under way, so DENIS
stopped before the next step“). Uvoľnenie, vypršanie, odstránenie osirelého objektu a vrátenie neúspešného kroku núdzový vypínač,
hodinový limit ani laboratórne prepínače nikdy nezastavia (uvoľnenie je vždy možné); zastavia sa len pri strate prenájmu, lebo uzol,
ktorý nie je lídrom, nesmie zapisovať. Na switchi SNMP sa pri odraze karantény (vypnutie a zapnutie portu) „off“
pýta ako použitie a „on“ ako uvoľnenie: núdzový vypínač nastavený medzi nimi nikdy nenechá port vypnutý. Zdokumentované a
overené testami proti simulovaným zariadeniam (scenár 4 zostavy vynucovania a náhradné zariadenie každého konektora); na
skutočnom zariadení zatiaľ nespustené.

Čo každý konektor počíta ako jednu požiadavku, po konektoroch (zdokumentované z kódu, 4.6.2):

| Konektor | Požiadavka, ktorá berie lístok | Čo sa stane, keď ju kontrolný bod zastaví medzi krokmi |
|---|---|---|
| ASA, Check Point, FMC, FDM, FortiGate, MikroTik, Palo Alto, RADIUS CoA, UniFi | každá požiadavka, ktorá niečo mení, a každé opakovanie | prečíta sa späť; nepotvrdené |
| switche SNMP | každý SET (port, VLAN, obe polovice odrazu) | „on“ odrazu núdzový vypínač nikdy nezastaví |
| OPNsense, NSX-T | každá požiadavka, ktorá niečo mení, a každé opakovanie po obmedzení rýchlosti | prečíta sa späť; nepotvrdené |
| Cisco Catalyst 9800 (WLC), Meraki, TP-Link Omada, WatchGuard | jediný zápis akcie a každé opakovanie (obmedzenie rýchlosti, nové prihlásenie) | nič nebolo odoslané |
| SonicWall | objekt adresy, skupina, commit | úpravy ešte necommitnuté sa zahodia (zahodenie núdzový vypínač nikdy nezastaví) |
| AWS | každé volanie, ktoré nie je čítanie ani skúšobný beh (výmena skupiny, značky) | prečíta sa späť; rozhranie vymenené bez značiek sa aj tak uvoľní podľa záznamu |
| Azure, Proxmox | každý `PUT`, `POST` a `DELETE` | prečíta sa späť; nepotvrdené |
| Hyper-V | spustenie každého skriptu, ktorý niečo mení | prečíta sa späť; nepotvrdené |
| Juniper SRX | úprava, commit, potvrdzujúci commit, každé vymazanie relácií | pred commitom: úprava sa zahodí; pred potvrdením: SRX zmenu vráti sám po uplynutí potvrdzovacieho času a nikdy sa nepočíta ako platná |

Zadržanie zariadenia pri SonicWall, OPNsense a NSX-T sa na prenájom a, pri použití, na núdzový vypínač pýta znova, keď zariadenie drží.

**Aj staré cesty SNMP berú lístok na každý SET (4.7.0).** Opätovné zapnutie portu z riadka zapísaného pred 4.2 (obnovenie portu),
test zápisu switcha, „Test zápisu karanténnej VLAN“ a experimentálny všeobecný test zápisu sa kontrolného bodu pýtali raz, na začiatku. Od 4.7.0
každý ich SET berie vlastný lístok tesne pred odchodom, ako SETy konektora switcha. Lístok testu zápisu sa pýta na
prenájom, núdzový vypínač a zadržanie pre aktualizáciu: nastavený núdzový vypínač, aktualizácia, ktorá začne zadržiavať zmeny, alebo stratený prenájom po začatí testu
ho zastaví pred ďalším SET, nič viac sa nezapíše a odpoveď to povie (zápis VLAN pri „Test zápisu karanténnej VLAN“ je potom
„skipped“; všeobecný test zápisu povie „skipped“ pre krok, ktorý nezapísal, a zavrie jeho záznam). SET, ktorý vracia to,
čo test zápisu pred chvíľou zmenil („on“ odrazu všeobecného testu, vrátená VLAN), a obnovenie portu sa pýtajú len na prenájom:
núdzový vypínač ich nikdy nezastaví (uvoľnenie je vždy možné). Uzol, ktorý stratil prenájom, neodošle nič a záznam nechá, ako
bol. Zdokumentované a overené testami proti simulovanému switchu na loopbacku; na skutočnom zariadení zatiaľ nespustené.

Od 4.6.0 deväť konektorov, ktoré sa na prenájom pýtajú v poslednej chvíli, nemôže zmenu odoslať žiadnym iným spôsobom (od 4.6.2 každý konektor): požiadavka, ktorá niečo mení, potrebuje lístok, ktorý
vydá len povolenie kontrolného bodu pre danú akciu, a požiadavka bez neho je odmietnutá skôr, než sa čokoľvek odošle (zdokumentované; overené
prehľadávaním zdrojového kódu a testami proti simulovaným zariadeniam, nie na skutočnom zariadení). Takto sa našli dva zápisy, ktoré teraz idú cez kontrolný bod:
hodinová kontrola Palo Alto ukončovala otvorené relácie nepotvrdeného blokovania tagom bez toho, aby sa opýtala na zadržania pre aktualizáciu, prenájom alebo núdzový
vypínač (teraz sa pýta na všetky tri; kým niektorý odmieta, relácie sa neukončujú a riadok sa potvrdí ako pred 4.6.0, lebo
firewall blokovanie vynucuje), a MikroTik sa teraz na prenájom pýta pred každou požiadavkou namiesto iba medzi krokmi.

**Keď akcia končí (4.7.0).** Akcia je splatná 30 sekúnd po konci, ktorý zobrazuje (neskoro, nikdy skoro: rezerva
pokrýva prepnutie na uzol, ktorého hodiny idú dopredu). Úloha vypršania sa už nepozerá každých 10 sekúnd. Pri štarte
DENIS, po každom svojom prechode a vždy, keď tento DENIS zapíše akciu, ktorá dostane koniec, skorší koniec, nový stav alebo nový čas
opakovania, číta z databázy najbližší termín; potom spí do tej chvíle, ale prechod nikdy nezačne
skôr ako 10 sekúnd po predchádzajúcom (20 sekúnd po štarte), takže akcia skončí do 10 sekúnd od splatnosti,
najviac 30. Ako záloha
beží aspoň raz za 30 sekúnd plný prechod, takže koniec zapísaný iným uzlom alebo stratené prebudenie sa vybaví najneskôr
30 sekúnd po splatnosti akcie. Odstránenie, ktoré zlyhalo alebo bolo odmietnuté, sa skúša znova podľa vlastného rozvrhu (minúta,
päť minút, štvrťhodina, potom každú hodinu); akcia, ktorú prechod nemohol prevziať (predĺženie ešte otvorené),
sa ponúkne znova o 10 sekúnd. Prvý prechod po štarte čaká 20 sekúnd, ako predtým. Zdokumentované a overené
testami s testovacími hodinami (`nac_jobs_tests`); na skutočnom zariadení nemerané.

**Jedno pomalé zariadenie nezdrží ostatné (4.10.1).** Úloha vypršania uvoľňuje naraz na najviac štyroch zariadeniach;
uvoľnenia na jednom zariadení idú po jednom. Kým čaká na pomalé zariadenie (nasadenie na firewall Cisco trvá minúty),
každých 10 sekúnd znova číta účtovnú knihu a uvoľní, čomu medzitým vypršal čas na iných zariadeniach. Hodinová
kontrola nechá zariadenie, ktoré minútu nič nepovedalo, na ďalší prechod a pokračuje ostatnými. Po reštarte firewallu
Palo Alto, ktorý prišiel o tagy, DENIS najprv označí každé dotknuté blokovanie ako nepotvrdené a potom tagy znova
zaregistruje, najviac dve minúty v jednom prechode; ďalší prechod pokračuje. Obmedzenia: viac ako štyri zariadenia,
ktoré naraz neodpovedajú, ostatné stále zdržia a viac uvoľnení na jednom Cisco FTD sa nasadzuje jedno po druhom.

**Úlohy prechádzajú celú množinu naprieč tikmi (4.5.3, štvrtá revízia).** Prechod úlohy vypršania prečíta najviac 40 stránok po 50 riadkov. Prechod, ktorý
tam skončí, si pamätá miesto (`nac.expiry_cursor`, nastavenie v úložisku, takže prežije reštart aj failover); ďalší prechod pokračuje za ním, a keď
dosiahne koniec množiny, pokračuje od začiatku až po miesto, kde začal, a miesto vymaže. Riadky, ktoré zostávajú splatné po pokuse (otvorené
predĺženie, záznam, ktorému táto verzia nerozumie), preto nemôžu zabrániť, aby sa riadky za nimi niekedy ponúkli: každý splatný riadok sa ponúkne
do (riadky / 2 000) + 1 prechodov. `more` v súhrne prechodu znamená presne „celá množina nebola pokrytá“. Doplnenie chýbajúcich koncov
(`nac.backfill_cursor`), vyrovnanie otvorených predĺžení (`nac.settle_cursor`) a štartový prechod zosúlaďovacej úlohy (`nac.sweep_cursor`, pod
id štartu procesu) si miesto držia rovnako. Či je akcia vo vracaní splatná, závisí od toho, kto si ju nárokoval; to sa z JSON riadka
číta tou jedinou funkciou, ktorú používa aj každá iná časť DENIS (reťazec `claimed_by` na najvyššej úrovni), v Ruste, po ohraničenom predfiltri SQL, takže SQLite a
PostgreSQL sa nemôžu líšiť na starom zápise, a prahy hodín sa počítajú v Ruste (extrémne hodiny už nepretečú PostgreSQL
`bigint`). Hodinový prechod zosúlaďovacej úlohy sa stále spolieha na vlastný `last_checked_at` každého riadka (riadok, ktorého kontrolu sa nepodarí uložiť,
sa vráti na začiatok prechodu v nasledujúcu hodinu) a číta najviac 100 000 riadkov na prechod.

**Podrobnosti zotavenia (4.5.2).** Výsledok, ktorý databáza odmietne, sa nikdy neohlási ako úspech, ktorý nepotvrdila: použitie odpovie `unconfirmed`
(kód `not_recorded`) a riadok zostane `pending` s koncom, kým zosúlaďovacia úloha neprečíta zariadenie; odstránenie odpovie `rollback_failed` (kód
`not_recorded`) a zostane `rolling_back` do ďalšieho pokusu. Dočasná akcia, ktorú staršia verzia nechala aktívnu s trvaním, ale bez konca, dostane
koniec, ktorý mala mať (čas účinku plus trvanie; keď je to dávno preč, o hodinu od teraz, aby sa dala ešte predĺžiť), jeden raz, s auditom
`nac.end_backfilled`. Dopyt úlohy vypršania uplatňuje to isté čakanie ako jej pravidlo prevzatia (10 minút pre vracanie, ktoré zanechal iný štart procesu, 45 pre
tento) pred svojím limitom, takže vracania, ktoré nie sú splatné, nemôžu zakryť tie, ktoré sú. Zosúlaďovacia úloha prečíta najviac 200 zariadení na prechod, najprv
riadky v pochybnosti, potom tie, ktoré boli čítané najdávnejšie; prvý prechod po štarte pokračuje cez ďalšie päťminútové tiky, kým neprečíta každý riadok. Keď je
blokovanie preč, konzola sa pýta *Znova zablokovať…*: pri áno sa otvorí obyčajný dialóg **Reagovať** pre ten istý cieľ, akciu a
zariadenie s trvaním, ktoré ste vybrali pri predĺžení (inak pôvodným), takže platia plán, upozornenia, potvrdenia, heslo,
núdzový vypínač, limity a laboratórne prepínače ako pri každom novom blokovaní; pri *Zrušiť* sa nič nezmení. DENIS nikdy sám
nové blokovanie nevytvorí. Stará akcia zostáva, ako je, kým ju ďalšie spätné čítanie nezavrie ako zmenenú mimo DENIS, alebo kým ju neuvoľníte.

Keď plán v dialógu vyprší a vytvorí sa znova, upozornenie, ktoré ste zaškrtli, zostane zaškrtnuté len vtedy, keď znova hovorí tie isté
slová; *Prečítal som si týchto n upozornení* sa pýta znova vždy, keď sa upozornenia zmenili.

![Zoznam aktívnych reakcií](../../docs/img/enforcement-active.png)

### Akcie bez času konca (4.7.0)

Dva druhy akcií vznikli cestou, ktorú DENIS už nepoužíva, a obidva nemajú čas konca, jeden z nich ani typ akcie (riadok portu z prvého ovládania portov s typom akcie, ale bez cieľového kľúča sa zavrie rovnako): platia,
kým ich neuvoľní človek, a DENIS ich nikdy neuvoľní sám (čakací čas sa na ne nevzťahuje). Stav
ukazuje **jednu** poznámku pre oba (kód `nac_no_end`), „N actions made by DENIS through a route it no longer uses have no end time“,
s celkovým počtom a počtom podľa druhu konektora; `GET /api/nac` nesie počty ako `without_end`, za lokality, ktoré čitateľ vidí (poznámka počíta každú lokalitu)
(`snmp_port`, `old_block`). Poznámka zmizne, keď sa posledná takáto akcia uvoľní alebo zavrie. Akcie s portmi sa uvoľňujú zo
zoznamu v *Sieť, Reakcia, Momentálne blokované systémom DENIS*; blokovania starej požiadavky Block sa uvoľňujú na zariadení ručne
(od 4.9.0, pozri nižšie). Obe sa dajú zavrieť cez *Vyriešené ručne…*, keď ich DENIS nevie uvoľniť (heslo, dôvod a zaškrtnutie tam, kde DENIS nevie prečítať zariadenie; rovnaká požiadavka,
`POST /api/nac/actions/{id}/resolved-by-hand`).

**Blokovania starej požiadavky Block pri aktualizácii na 4.9.0.** Pri každom štarte sa DENIS 4.9.0 pozrie do každej databázy (SQLite a
PostgreSQL, každý tenant) na blokovania z vlastnej požiadavky Block konektora (do 4.6), ktoré stále platia. Kvôli tomu sa
nikdy nedotkne zariadenia, nikdy nezavrie záznam a nikdy ho nezmaže:

* **Blokovania klientov UniFi** sa premenia na obyčajné akcie ponuky reakcie (*Zablokovať zariadenie*, metóda `block_sta`, bez času
  konca), keď záznam uvádza kontrolér a lokalitu, na ktoré konektor teraz ukazuje. Ich *Uvoľniť* potom ide
  tou istou cestou ako pri každej inej akcii: to isté `unblock-sta` na kontroléri ako predtým a kontrolér sa prečíta späť,
  kým záznam povie *restored*. Záznam si ponecháva číslo a staré podrobnosti a získa kontrolér a lokalitu
  (tak, ako ich zaznamenáva každá nová akcia), takže uvoľnenie po presmerovaní konektora na iný kontrolér alebo lokalitu je
  odmietnuté (*Odstránenie zlyhalo*) a nikdy sa tam neodošle; auditný záznam má jeden záznam `nac.unifi.legacy_converted` na záznam. Záznam,
  ktorý uvádza iný kontrolér alebo lokalitu, alebo nehovorí ktorý, sa nepremení na akciu: označí sa *needs
  attention* (`nac_old_row_other_destination`, nižšie). Záznamu, ktorý pred touto kontrolou premenilo na akciu zostavenie 4.9.0,
  sa doplní kontrolér a lokalita, ktoré uvádzajú jeho vlastné podrobnosti (`nac.unifi.legacy_destination` v auditnom zázname).
* **Každý iný záznam** sa označí *needs attention* a Stav pomenuje každý s číslom záznamu, čo blokuje,
  konektorom a ručným krokom: uvoľnite blokovanie na zariadení sami (meno alebo komentár položky sa začína `DENIS`;
  pozri stránku konektora), potom záznam zavrite cez *Vyriešené ručne*. Kód hovorí prečo: `nac_old_row_manual_release`
  pre záznam akéhokoľvek iného druhu (FortiGate, PAN-OS, SonicWall, OPNsense, Check Point, Juniper, NSX, MikroTik, WatchGuard,
  Meraki, AWS, Azure, Hyper-V, Proxmox, RADIUS CoA) a pre záznam UniFi, ktorého klienta už drží iná platná akcia
  alebo ktorého adresa nie je hardvérová; `nac_old_row_other_destination` pre záznam UniFi, ktorý uvádza iný
  kontrolér alebo lokalitu než konektor teraz, alebo nehovorí ktoré (blokovanie odstráňte na kontroléri a lokalite, kde
  vzniklo); `nac_old_row_connector_gone`, keď bol jeho konektor odstránený alebo je druhu, ktorý táto verzia nepozná;
  `nac_old_row_no_target`, keď záznam nehovorí, čo bolo blokované. Od 4.9.0
  DENIS takéto blokovanie sám už neuvoľňuje: uvoľnenie starej požiadavky Block bolo odstránené (rozhodnutie z 2026-12-15,
  ADR 0023), lebo žiadna inštalácia ho nemala otvorené a cesta akcií by viaceré druhy uvoľnila nesprávne.

Keď v databáze taký záznam už nezostáva, DENIS to zaznamená raz (kľúč nastavenia `nac.legacy_rows.none_left`). Návrat na
4.8 po aktualizácii je bezpečný: 4.8 číta premenený záznam UniFi ako akciu a uvoľní ho tým istým volaním kontroléra (prečítané v kóde, na kontroléri neskúšané).

**Akcie s portmi vytvorené pred 4.2.** Prvé ovládanie portov (4.0 a 4.1) vypínalo porty switchov. *Povoliť* (alebo *Uvoľniť*)
port znova zapne a prečíta ho späť. Kde to DENIS nevie (pozri *Port switcha vypnutý prvým ovládaním portov*
vyššie), *Vyriešené ručne* najprv prečíta port: stále vypnutý, nič sa nezavrie (`still_present`); zapnutý, záznam sa
zavrie ako skontrolovaný; nečitateľný, zavrie ho len vaše zaškrtnutie. Na switch sa nič nezapisuje. Kým switch drží iná akcia
(napríklad beží *Povoliť* toho istého záznamu), nič sa nezavrie, so zaškrtnutím ani bez: odpoveď je `switch_busy`;
o chvíľu to skúste znova. Záznam o zavretí (jeho položka v protokole stavov a auditný záznam) hovorí, či DENIS port
prečítal (`device_checked: true`), alebo bolo zavretie na vaše slovo (`device_checked: false`).

*Známe obmedzenie (najlepší odhad z kódu, na switchi neskúšané).* Záznam zapísaný verziou 4.0.x nedrží žiadnu adresu switcha, len
jeho id, takže DENIS nevie zistiť, že id teraz pomenúva iné zariadenie. Ak si položka switcha ponechala id, ale dostala iné
zariadenie a port s rovnakým menom na rovnakom indexe tam je zapnutý, *Vyriešené ručne* zavrie starý záznam ako
skontrolovaný (`device_checked: true`) a *Povoliť* by zapol ten port. Záznamy od 4.1.0 držia adresu a v takom prípade sú
odmietnuté (`switch_changed`, `cannot_tell`). Kód 4.0.x je zmrazený a nezmenený; ak ste vymenili switch pod
tým istým id, pozrite si pred zavretím switch a port záznamu.

**Blokovania vytvorené starou požiadavkou Block.** Do 4.6 sa blokovanie dalo vytvoriť aj cez vlastnú požiadavku
*Blokovať…* konektora (zrušenú v 4.7.0). Zoznam každé z nich označí „Stará požiadavka Block“ (`legacy: true` v
`GET /api/nac/connectors/blocked` aj v `GET /api/nac/actions`). Od 4.9.0 ich DENIS neuvoľňuje (okrem blokovaní klientov
UniFi, ktoré štartová kontrola premení na obyčajné akcie): *Uvoľniť* na takom zázname odpovie `409` s
`code: legacy_row` a vetou, že záznam potrebuje ručné uvoľnenie, a na žiadne zariadenie sa nič neodošle.
`POST /api/nac/connectors/{id}/plan` a `/apply` s `action: unblock` odpovedajú `410` s `code: retired`, ako blokovanie od
4.7.0. Uvoľnite blokovanie na zariadení sami, potom záznam zavrite cez *Vyriešené ručne…*: dôvod, vaše heslo a
zaškrtnutie, ktoré hovorí, že ste ho odstránili. DENIS neodošle nič a nič neskontroluje; záznam zavrie ako *Zmenené mimo DENIS*, nie
ako uvoľnený, a audituje to (`nac.<kind>.closed_by_hand`).

### Stavy akcie

Každá akcia má jeden stav. Skripty ho čítajú ako `state` v `GET /api/nac/actions` (slová nižšie sú v `state_info`
vedľa neho). `disabled` je historický názov pre „platné a potvrdené“. *Aktívne* stavy môžu ešte na zariadení pôsobiť
a cieľ má naraz len jednu aktívnu akciu; ostatné sú história. Stĺpec *Smie robiť* je to, čo v danom stave prijímajú
tlačidlá a API, a *Prechádza do* je každá zmena, ktorú z neho kód robí. Tabuľka je napísaná
z kódu (`src/nac_state.rs`) a test zlyhá, keď sa líši. Od 4.6.0 DENIS kontroluje každú zmenu
stavu proti tejto tabuľke: zmena, ktorú neuvádza, sa v tomto vydaní stále zaznamená a označí sa v histórii stavov
akcie (`unlisted_move`, dôvod `unlisted`) a v logu, aby sa dala nájsť; Stav počíta tie z posledných
30 dní; vlastné testy DENIS na nej zlyhajú.

<!-- states:begin -->

| Stav (`state`) | Slová | Aktívne | Farba | Slovo výsledku | Smie robiť | Prechádza do |
|---|---|---|---|---|---|---|
| `pending` | Spúšťa sa | áno | warn | `pending` | nič | `disabled`, `unconfirmed`, `partial`, `failed`, `completed` |
| `disabled` | V platnosti | áno | neutral | `enforced` | `check`, `release`, `extend`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `unconfirmed` | Nepotvrdené | áno | warn | `unconfirmed` | `check`, `release`, `extend`, `resolve_by_hand` | `disabled`, `partial`, `rolling_back`, `restored`, `restored_elsewhere`, `failed`, `completed` |
| `partial` | Čiastočne hotové | áno | warn | `partial` | `check`, `release`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `rolling_back` | Odstraňuje sa | áno | warn | `rolling_back` | nič | `disabled`, `unconfirmed`, `partial`, `rolling_back`, `rollback_failed`, `restored`, `completed` |
| `rollback_failed` | Odstránenie zlyhalo | áno | bad | `rollback_failed` | `release`, `retry`, `resolve_by_hand` | `rolling_back`, `restored`, `restored_elsewhere` |
| `restored` | Uvoľnené | nie (história) | ok | `restored` | nič | nič |
| `restored_elsewhere` | Zmenené mimo DENIS | nie (história) | neutral | `restored` | nič | nič |
| `failed` | Zlyhalo | nie (história) | bad | `failed` | nič | `unconfirmed` |
| `completed` | Hotovo | nie (história) | ok | `completed` | nič | nič |

<!-- states:end -->

Okno s podrobnosťami akcie sa číta jednoduchými slovami: časová os hovorí „Spúšťa sa → V platnosti“ a každý krok na zariadení hovorí
*Hotovo*, *Zariadenie to odmietlo*, *Netreba* alebo *Žiadna jasná odpoveď*. Ukázaním na slovo uvidíte surovú hodnotu, ktorú si môže
vyžiadať podpora. Odstránenie, ktoré nájde vec už preč (klient Wi-Fi, ktorý odišiel skôr, než mu zmazali riadok), sa počíta ako *Netreba*,
nie ako odmietnutie.

Na SQLite sa každý zápis záznamu akcie (zámer zapísaný pred zmenou zariadenia, každý krok, každá zmena
stavu, prevzatý plán) pred odpoveďou alebo pokračovaním DENIS synchronizuje na disk (4.6.0): výpadok napájania nezoberie späť akciu,
na ktorej DENIS už konal. Zvyšok databázy (zariadenia, prevádzka, metriky) sa synchronizuje menej často, ako predtým, takže výpadok
napájania môže prísť o jej posledné okamihy. PostgreSQL synchronizuje každý commit podľa vlastných nastavení.

## Akcie pravidiel

**Nové v 4.2.** „Pripraviť reakciu na moje schválenie“ samo nič nerobí. „Reagovať automaticky“ je
**experimentálne**: bolo otestované len proti simulovaným konektorom, nie na skutočnom zariadení. API je v
[API: akcie pravidiel](api.md#akcie-pravidiel).

Každé vaše vlastné pravidlo (pravidlo IT alebo OT na stránke Pravidlá) a každá politika zóny a zoznam povolení má jedno
nastavenie, **Keď sa toto pravidlo splní**, s tromi voľbami. Objaví sa po uložení pravidla.

* **Len ma upozorniť** (predvolené). Dostanete upozornenie. DENIS vo vašej sieti nič nezmení.
* **Pripraviť reakciu na moje schválenie.** DENIS pripraví blokovanie; nič sa nestane, kým ho neschválite
  heslom.
* **Reagovať automaticky** (*Experimentálny*). DENIS blokuje sám, na obmedzený čas, a povie vám to; môžete to vrátiť
  späť.

Pod voľbou **Čo by to urobilo** ukazuje, ako často by sa pravidlo splnilo za posledných 7 dní, na ktorých
zariadeniach, čo by sa každému stalo a cez ktorý konektor, a zhruba koľko reakcií denne by na vás
čakalo. Pri uloženom pravidle počíta jeho vlastné upozornenia; pri pravidle IT alebo OT, ktoré upravujete, je to odhad
z toho, čo sa DENIS naučil (rovnaké čísla ako vlastný skúšobný beh pravidla). Zariadenie, pre ktoré DENIS reakciu nikdy nepripravuje,
je uvedené ako *Nikdy* s dôvodom: priemyselné zariadenia (okrem odosielateľa, ktorého pomenúva pravidlo OT), samotný DENIS,
brána, sieťové zariadenia a servery a zoznam Nezasahovať. Pravidlo, ktoré by pripravilo viac ako 20 reakcií denne,
vás požiada najprv zaškrtnúť políčko.

**Ktoré pravidlo čo vie.**

| Pravidlo | Koná na | Pripraviť na schválenie | Automaticky |
|---|---|---|---|
| Politika zóny (zakázať) | zariadenie, ktoré ju porušilo | zablokovať zariadenie, karanténa | zablokovať zariadenie, karanténa |
| Zoznam povolení | zariadenie, ktoré ho porušilo | zablokovať zariadenie, karanténa | zablokovať zariadenie, karanténa |
| Pravidlo IT | zariadenie, alebo len jeho spojenie na tú adresu a port | zablokovať spojenie (predvolené), zablokovať zariadenie, karanténa | zablokovať spojenie, zablokovať zariadenie |
| Pravidlo OT | **odosielateľa** príkazu, nikdy cieľ (PLC) | zablokovať spojenie odosielateľa na cieľ (predvolené), dať odosielateľa do karantény | nikdy |

Vstavané pravidlá zostávajú vo verzii 4.2 „len upozorniť“.

**Po aktualizácii.** Politika, ktorá ponúkala blokovanie zariadení (nastavenie 4.1), sa nastaví na „pripraviť“, cez najlepší
konektor na ceste zariadenia. Politika označená vo verzii 4.1 na automatické vynucovanie zostáva automatická a živá: aktualizácia
zámerné označenie nezruší.

### Čaká na vaše schválenie

Pravidlo nastavené na „pripraviť“ zmení zhodu na reakciu, ktorá čaká na vás: v **Sieť → Reakcia** (prvá časť),
na stránke Upozornenia, v paneli zariadenia a za zvončekom („Laptop-17 broke 'Cameras: no internet'. A response is
ready for your approval.“). Politika zóny alebo zoznam povolení ju pripraví po 3 samostatných minútach v priebehu 10 minút;
pravidlo IT alebo OT pri prvej zhode. Každý riadok hovorí, ktoré pravidlo sa splnilo, ako často a kedy naposledy, a čo je pripravené:
reakcia, na ako dlho (1 hodina, ak pravidlo nehovorí inak) a cez ktorý konektor, s dôvodom, prečo ho DENIS vybral:

1. firewall na ceste zariadenia (*overené*: smeruje sieť zariadenia a je jeho bránou), najkonkrétnejšia
   sieť najskôr. Adresa, ktorú pre zariadenie hlási kontrolér (UniFi, Meraki, Omada a ďalšie, ktoré čítajú klientov), sa počíta
   ako miesto, kde zariadenie teraz je, takže zariadenie presunuté za router, ktorý DENIS nevidí, sa stále umiestni; karta hovorí, ako
   a kde ho kontrolér vidí;
2. konektor, ktorý *ovláda toto zariadenie priamo* (kontrolér alebo hypervízor), len keď ho práve teraz uvádza medzi vlastnými
   klientmi: DENIS číta klientov konektorov, ktoré to ponúkajú (zapnite *Čítať klientov*), porovnáva
   ich podľa hardvérovej adresy a verí čítaniu, ktoré nie je zastarané, a klientovi, ktorý je online a kontrolér ho videl
   do troch intervalov čítania. Konektor neviazaný na lokalitu sa počíta len vtedy, keď hardvérová adresa patrí zariadeniam
   jednej lokality: zariadenie známe na dvoch lokalitách uvádza len konektor viazaný na správnu lokalitu. Karta hovorí, ako ho kontrolér vidí (na Wi-Fi na prístupovom bode, alebo drôtom za switchom). To je indícia, nie dôkaz, že sa prevádzka zastaví: výsledkom akcie je vlastné spätné čítanie kontroléra. Konektor, ktorý
   zariadenie neuvádza, sa za vás nikdy nevyberie; môžete ho vybrať pri kontrole reakcie, s jeho upozornením;
3. firewall *nastavený na smerovanie tejto siete (neoverené)*;
4. pre karanténu *port prepínača, na ktorom je zariadenie*, len keď DENIS ten port pozná s istotou a nič iné
   za ním nie je.

Keď DENIS nevie povedať, ktorý firewall je na ceste zariadenia, reakcia sa aj tak pripraví a firewall vyberiete vy
pri jej kontrole; dialóg plánu vás potom požiada zaškrtnúť upozornenie o ceste. Konektor vybraný v pravidle sa
použije, keď vie konať, a riadok povie, keď nevie.

* **Skontrolovať…** otvorí obyčajný dialóg plánu, vyplnený. Vlastný dôvod, každé zaškrtnutie upozornenia a heslo zostávajú
  povinné: jedno kliknutie otvorí pripravený dialóg, samo nikdy neblokuje.
* **Teraz nie** ju skryje na 4 hodiny, 1 deň alebo 3 dni. Vráti sa, len keď sa pravidlo po tom splní znova. Ani pravidlo
  nastavené na automatické reagovanie medzitým na nej nekoná.
* **Zamietnuť**: *Pre toto zariadenie je to normálne* alebo *Pravidlo tu nesedí*. Pre toto zariadenie a pravidlo nebude nová reakcia,
  kým sa pravidlo nezmení; druhá voľba ponúkne pridať výnimku.

Jedno zariadenie a pravidlo majú najviac jednu čakajúcu reakciu. Pravidlo má naraz najviac 20 čakajúcich a 10 nových za hodinu;
nad to zoznam povie, že pravidlo môže byť príliš široké, a ponúkne **Prepnúť pravidlo na len upozorňovanie**. Reakcia sa
nepripraví pre zariadenie na zozname Nezasahovať, pre zariadenie konektora alebo switcha, ani kým má DENIS na
zariadení akciu a hodinu po jej skončení. DENIS čakajúcu reakciu kontroluje každých 5 minút: zavrie sa, keď sa
pravidlo vypne, zmaže alebo nastaví na len upozorňovanie, keď sa zariadenie stane Nezasahovať, alebo keď už je
zariadenie blokované. Neschválená reakcia vyprší 3 dni po pripravení, aj keď sa zariadenie stále zhoduje; ďalšia
zhoda pripraví novú. Každá pripravená reakcia vyvolá vlastné oznámenie, ktoré pomenúva zariadenie a otvára tú
reakciu, a za hodinu ich do vašich oznamovacích kanálov dorazí najviac 6. Z oznámenia, odkazu ani telefónu sa nič neschvaľuje:
odkazy len otvárajú konzolu.

### Automatické reagovanie

**Experimentálne.** Automatická voľba zostáva sivá, s jedným riadkom na dôvod a odkazom **Riešenie:**, kým neplatí všetko:
vynucovanie je zapnuté, oba laboratórne prepínače sú zapnuté, automatizácia podľa pravidiel je zapnutá (pozri [Automatizácia](#automatizácia)),
váš účet smie reakciu použiť, je vybraný jeden pevný konektor a metóda (nikdy „najlepší na ceste“) a druh pravidla to
dovoľuje.

* **Najprv skúšobné obdobie.** Voľba si vyžiada heslo a spustí skúšobné obdobie aspoň 7 dní. Počas neho DENIS
  ďalej pripravuje reakcie na vaše schválenie a celé automatické rozhodnutie prejde bez použitia: zapíše,
  čo by urobil (alebo prečo by nekonal). **Záznamy skúšobného obdobia…** pod voľbou ich vypíše;
  každý posúďte: *Správne*, *Nemal konať* alebo *Nesprávne zariadenie*. Schválenie zodpovedajúcej reakcie sa počíta ako správne, jej
  zamietnutie ako nesprávne (jedno schválenie alebo zamietnutie posúdi jeden záznam, a schválenie sa počíta ako správne, len keď ste
  použili to, čo by urobilo pravidlo: rovnaká reakcia, konektor a zariadenie). Reakcia, ktorá sa stále zhoduje, je
  jeden záznam za deň. Sama môže konať až po skúšobnom období, keď by konala aspoň 3-krát (záznamy zariadenia z
  jedného dňa sa počítajú raz), aspoň 90 % toho, čo ste posúdili, súhlasí, a za posledných 7 dní ste neoznačili žiadne „nesprávne zariadenie“.
  Zapnutie naostro
  (v tom istom zozname) vyžaduje heslo a napísanú vetu **AUTOMATIC ENFORCEMENT**. Zoznam zostáva čitateľný
  potom 90 dní, na porovnanie.
* **Dve zhody.** Pravidlo IT koná samo až po 2 zhodách vzdialených aspoň 10 minút. Blokovanie spojenia navyše
  vyžaduje, aby administrátor, ktorý automatizáciu zapol, mal oprávnenie blokovať spojenia.
* **Iba to, čo zariadenie otvorilo samo.** Spojenie s vonkajšou adresou sa zaznamená pri lokálnom zariadení bez ohľadu
  na to, kto ho otvoril. Politika zóny, pravidlo IT a Autopilot pri návrhu blokovania preto konajú samy iba vtedy, keď
  DENIS videl TCP handshake a zariadenie otvorilo dosť zo spojení, o ktoré sa reakcia opiera: toľko, koľko stačí na
  návrh blokovania (predvolene 3) pri politike zóny, 2 zhody s odstupom aspoň 10 minút pri pravidle IT. Keď ich
  otvorila druhá strana, keď DENIS nevidel začiatok (spojenie otvorené už dlho, starší agent), alebo pri UDP a iných
  protokoloch bez handshaku, reakcia zostane pripravená a čaká na vás (kód `opener_not_confirmed`).
* **Spojenia pravidla IT.** Záznamy tokov DENIS nedržia smer (port je menší z oboch), takže
  blokovanie spojenia, ktoré pravidlo IT pripraví, hovorí, že smer je odhad DENIS. Plán na to upozorňuje, takže také blokovanie
  vždy čaká na vás; ak sa má stať samo, blokujte radšej zariadenie. Spojenie na adresu IPv6 sa
  blokuje z adresy IPv6 zariadenia.
* **Obmedzenia.** Najviac 1 alebo 2 automatické reakcie na pravidlo za hodinu (predvolene 1), v rámci limitov z
  [Čo DENIS robí sám](#čo-denis-robí-sám-a-čo-nikdy-nerobí). Nikdy dlhšie ako 7 dní. Nikdy, keď
  má plán upozornenie: vtedy reakcia čaká na vás a riadok hovorí, prečo DENIS nekonal.
* **Každá úprava pravidla** alebo ktorejkoľvek zóny (zóny môže pomenovať každý druh pravidla) vráti „automaticky“ na „pripraviť“,
  s oznámením, ktoré povie prečo. To isté spraví zmiznutie konektora. Pravidlo upravené za posledných 24 hodín samo
  nekoná.
* **Uvoľnenie toho, čo urobilo** môže pravidlo aj pozastaviť: *Pozastaviť aj …* v dialógu uvoľnenia ho vráti na „pripraviť“
  (rovnakú reakciu), bez hesla.
* **Vypnutie automatizácie** pozastaví každé automatické pravidlo: namiesto toho pripravujú reakcie na schválenie.
* **Z konzoly MSP** je „pripraviť“ zmena na úrovni Configure; „automaticky“ a jeho zapnutie naostro sú zmeny na úrovni Enforce.
  Automatická reakcia, ktorú vybral alebo naostro zapol technik, sa vráti na „pripraviť“, keď sa prepojenie MSP
  skončí.

Každá zmena nastavenia je v auditnom zázname so starou a novou hodnotou (`policies.response`, od `denis` pri
automatických zmenách) a rovnako `policies.response.live`, `nac.prompt.dismissed`, `nac.prompt.reviewed`,
`nac.rule_trial.would` a `nac.rule_trial.judged`. Samotná akcia je `nac.<connector>.<action>`, od vás (schválené)
alebo od `rule:<policy id>` (automatické), ako pri každej inej akcii.

**Zoznam hrozieb nastavený na samočinné blokovanie** prechádza od 4.7.0 rovnakým skúšobným obdobím (aspoň 7 dní, aspoň 3 záznamy „by som
zablokoval“, 90 % posúdených správnych, žiadne „nesprávne zariadenie“ za posledných 7 dní, potom heslo a
**AUTOMATIC ENFORCEMENT**), s dvoma rozdielmi: jeho záznamy posudzujete vo vlastnom dialógu skúšobného obdobia zoznamu (schválenie alebo
zamietnutie pripraveného blokovania žiadny neposúdi) a po zapnutí naostro blokuje len to, čo sa zhodovalo po ňom. Zoznam,
ktorý blokoval sám už pred 4.7.0, v tom pokračuje od začiatku, bez skúšobného obdobia (zapnutý alebo vypnutý pri aktualizácii). Pozri
[Zoznamy hrozieb](threat-lists.md#skúšobné-obdobie-zoznamu-ktorý-blokuje-sám).

![Reakcia čakajúca na schválenie na stránke Upozornenia](../../docs/img/enforcement-prompts.png)

## Zatiaľ nedostupné

* **Akcie pravidiel** pre vstavané pravidlá, schválenie z telefónu a riadok v samotnom upozornení hovoriaci, že reakcia je
  pripravená.

* **Vynucovanie z konzoly MSP** na miestnom hlavnom serveri zákazníka nie je pre akcie na zariadeniach postavené nad to, čo dovoľujú úroveň
  a políčka [Správy MSP](msp-management.md).

## Testovanie konektora a čo znamená výsledok (4.5)

* **Testovať pripojenie číta zariadenie**, aj keď je vynucovanie vypnuté a keď je dosiahnutý hodinový limit:
  tie dve chránia zmeny a test nič nemení. Nesprávny token, nesprávne heslo alebo nedosiahnuteľné zariadenie test
  zlyhá (pred 4.5 test FortiGate a druhov testovaných skúšobným blokovaním prešiel bez kontaktovania
  zariadenia, kým bolo vynucovanie vypnuté, a zlyhané prihlásenie FortiGate alebo UniFi mohlo stále ukazovať ✓).
* **Výsledok drží DENIS, nie konzola.** Uloženie, ktoré nemení nastavenia ani prístupové údaje (premenovanie,
  pozastavenie, obnovenie), výsledok ponechá; každé iné uloženie ho vymaže na *Netestované*, lebo už neopisuje
  to, čo je uložené. Test, ktorého konektor bol počas behu upravený, sa nezaznamená. Keď pridávate konektor, ponechá sa výsledok
  testu presne týchto nastavení z poslednej polhodiny.
* **Pridať zariadenie uloží neotestované alebo neúspešné pripojenie pozastavené** (políčko *Uložiť pozastavený* je zaškrtnuté, kým test
  presne týchto hodnôt neprejde; odškrtnite ho, ak ho chcete aj tak uložiť aktívny). Zmena hodnoty po teste výsledok
  vymaže.
* RADIUS CoA nemá neškodnú sondu: jeho test len skontroluje nastavenia a povie to; DENIS prístupové zariadenie kontaktuje pri
  prvej skutočnej akcii.
* Zlyhané prihlásenie SSH hovorí prečo, keď to ssh povie: odmietnuté meno alebo heslo, kľúč hostiteľa sa zmenil alebo ešte
  nie je známy, zariadenie nedosiahnuteľné.

## Kde to nájdete v konzole

**Sieť** je skupina v ľavej ponuke, ako Nastavenia, so siedmimi stránkami: Mapa, Zariadenia, Kontroly služieb, Prihlásenia, Zmeny konfigurácie, Reakcia a Nastavenie siete (tri stránky z 4.6.0 sú opísané v [Kontrolách služieb](service-checks.md), [Účtovaní RADIUS](radius-accounting.md) a [Zmenách konfigurácie](config-changes.md)). Tie o zariadeniach a reakciách:

* *Sieť → Mapa* (predtým *Topológia*): brána, ktorú DENIS pozná, vaše switche a káble medzi nimi; kliknutím na switch zobrazíte jeho porty s rolou a dôvodom (uplink, trunk, agregácia liniek, správa, infraštruktúra, prístup). **Načítať teraz** je na každom switchi (v *Sieťové prvky*).
* *Sieť → Sieťové prvky*: každý switch, ktorý DENIS číta, a každý firewall, kontrolér alebo cloudová platforma, cez ktoré koná, v jednej tabuľke (toto boli *Nastavenia → Prepínače* a *Nastavenia → Konektory*). Pridajte switch alebo konektor, niektorý prečítajte alebo otestujte, a urobte **test zápisu** switcha. Kde DENIS rozpozná vašu bránu ako firewall, ponúkne nastavenie toho konektora.
  Jeden riadok na fyzické zariadenie: switch, ktorý DENIS číta, a konektor, cez ktorý koná, sú jeden riadok s dvoma rolami (*Ports · SNMP*, *Enforcement · kind*), keď vrstva identity hovorí, že sú jedno zariadenie, alebo keď sú oba nastavené na rovnakej adrese (riadok hovorí, čo z toho: *rovnaká adresa*, *hlásené zariadením*, *spojené administrátorom*); riadok preberá meno konektora, nastavenia, prístupové údaje, Upraviť a Odstrániť zostávajú po rolách. Riadok ukazuje stav krátkymi slovami (*read 2m ago*, *Tested 1d ago*, *bez tabuľky preposielania*, *Simulator only*); šípka otvorí podrobnosti s celými vetami, čo vie, poslednou akciou, lokalitou a kde je zapojený. *Načítať teraz*, *Test* a *Upraviť* zostávajú viditeľné, zvyšok (*Test zápisu*, *Blokovať…*, *Umiestnené ručne…*, *Odstrániť…*) je v ponuke **⋯**.
* *Sieť → Reakcia*: pás s tým, či je vynucovanie zapnuté, hodinovým limitom a tým, čo váš účet smie a nesmie, *Momentálne blokované systémom DENIS* (každá platná reakcia s pôvodom: človek, politika automatizácie podľa mena, Autopilot; uvoľnením automatickej možno pozastaviť aj jej politiku), reakcie čakajúce na vaše schválenie a *Zariadenia „Nezasahovať“* (zoskupené: vstavané, váš zoznam, zoznamy konektorov). Čo ktoré zariadenie vie, je v *Sieť → Sieťové prvky*.
* *Sieť → Nastavenie siete*: sprievodca nastavením v siedmich krokoch (objaviť, potvrdiť bránu, pridať zariadenie, to isté zariadenie?, káble, o ktorých si DENIS nie je istý, prístupové údaje na zápis, skúšobný beh).

![Sieť → Reakcia: pás, platné reakcie a zariadenia „Nezasahovať“](../../docs/img/network-response.png)

![Sieť → Sieťové prvky s dvoma nastavenými konektormi firewallu](../../docs/img/enforcement.png)

Oba obrázky pochádzajú z demonštračných údajov; reakcie a dva konektory v nich sú náhrady, lebo demonštračná konzola nikdy nezapína vynucovanie.

*Nastavenia → Politika reakcie* drží to, čo DENIS **smie** robiť: núdzový vypínač a hodinový limit, laboratórne prepínače a *Automatizáciu*, pod stavovým pásom. Panel zariadenia má blok **Miesto a reakcia** a ponuku **Reagovať…**. *Používatelia* ukazujú oprávnenia každého administrátora na vynucovanie.

Staré adresy stále fungujú: `#topology` otvorí *Sieť → Mapa*, `#settings/switches` a `#settings/connectors` (a ich tvary `/<id>/<field>`) otvoria *Sieť → Sieťové prvky* a `#settings/enforcement`, `#settings/nac` a `#settings/automation` otvoria *Nastavenia → Politika reakcie*.

## Podrobnosti z konzoly

Polia, ktoré zdieľa každý konektor firewallu. Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku; úplné vysvetlenie je tu. Polia, ktoré patria jednému konektoru, sú vysvetlené na stránke toho konektora.

- **Najviac toľko zakazujúcich pravidiel od DENIS**: DENIS odmietne nové blokovanie toku, keď už na tomto konektore spravuje toľko zakazujúcich pravidiel (predvolene 50, od 1 do 1000). Uvoľnením blokovania sa miesto uvoľní.
- **Siete, medzi ktorými tento firewall smeruje (CIDR, napr. 10.0.0.0/24)**: Voliteľné. Keď je nastavené, DENIS pred blokovaním toku upozorní, ak zariadenie nie je v žiadnej z týchto sietí, lebo prevádzka týmto firewallom možno nikdy neprejde. Prázdne znamená, že DENIS nevie povedať, či je firewall v ceste: jeho akcie sú potom uvedené pod *Ďalšie zariadenia*, nikdy sa neodporúčajú a automatizácia ich nikdy nepoužije.

## Stránky konektorov

[SNMP v2c a v3 (vypnutie portu a karanténna VLAN)](nac/snmp.md), [Fortinet FortiGate](nac/fortigate.md), [Palo Alto PAN-OS](nac/paloalto.md),
[OPNsense](nac/opnsense.md), [SonicWall](nac/sonicwall.md), [Check Point](nac/checkpoint.md),
[Juniper SRX](nac/juniper.md), [WatchGuard Firebox](nac/watchguard.md), [MikroTik RouterOS](nac/mikrotik.md),
[Ubiquiti UniFi](nac/unifi.md), [Cisco Meraki](nac/meraki.md), [TP-Link Omada](nac/omada.md), [bezdrôtový kontrolér Cisco Catalyst 9800](nac/ciscowlc.md), [VMware NSX-T Data Center (NSX-T)](nac/nsx.md),
[skupiny zabezpečenia Amazon Web Services (AWS)](nac/aws.md), [skupiny zabezpečenia siete Microsoft Azure (NSG)](nac/azure.md), [Microsoft Hyper-V](nac/hyperv.md),
[Proxmox Virtual Environment (VE)](nac/proxmox.md) a [RADIUS Change of Authorization (CoA)](nac/radius_coa.md). Čo je testované na akej úrovni a kontrolný zoznam
laboratória majiteľa sú v [Overení vynucovania](nac/validation.md). Prehľad konektorov je v
[Zónach a politikách](segmentation.md#konektory-vynucovania); API akcií je v [API](api.md).

<!-- source-sha256: b661a68af809d5481c86a2348b3ef9c91853bac746609a2dffb3a6526e41da1d -->
