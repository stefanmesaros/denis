# Pravidlá detekcie

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/detection-rules.md).*

**Zobraziť a meniť ich v konzole:** karta **Pravidlá** je jeden zoznam s jedným modelom. Navrchu: panel nástrojov (súhrn,
vyhľadávanie, ktoré nájde pravidlo podľa názvu, ID alebo slov klávesom `/`, filtre *Všetky*, *Zapnuté*, *Vypnuté*,
*Nové vo verzii 4.11.0* (verzia, ktorú ste nainštalovali; len kým
ešte niektoré pravidlo nesie túto značku), *S alertom za 7 dní*, *Zmenené*, *Chýbajú dáta* a jedna ponuka **+ Nové pravidlo**), potom **Nastavenia
pre všetky pravidlá** zbalené do jedného riadka (minimálne skóre, učiaci režim, Ochrana výkonu, profily ticha; vnútri je aj
nastavenie pre odporúčané pravidlá novej verzie a *Postupnosti a počty (experimentálne)*). Nasleduje **jedna karta, Vaše
pravidlá**: všetko, čo ste napísali (IT pravidlá, OT pravidlá, pravidlá s viacerými podmienkami), a v skupine *Poslané od <MSP>* pravidlá,
ktoré dodal váš MSP, každé so značkou, ktorá hovorí, akého je druhu. Pod ňou sú vstavané pravidlá podľa toho, čo odhaľujú: **IT ·
sieť** (*Zariadenia a prítomnosť*, *Prevádzka von*, *Vnútri siete*, *DHCP a DNS*, *Prepínače*) a **OT ·
priemysel** (*Príkazy do riadiacich jednotiek*, *Cesty a hranice*). Skupina je zbalená, pokiaľ niektoré z jej pravidiel nevyvolalo upozornenie za
posledných 7 dní; v jej nadpise sa počítajú pravidlá, koľko z nich je zapnutých, upozornenia, zmenené, nové a tie, ktorým chýbajú
dáta. Na konci stránky sú zbalené oddiely *Autopilot prijal ako normálne*, *Potlačené cez „Toto je normálne“* a *Aké
užitočné je každé pravidlo*.

**Každé pravidlo je jeden riadok a každý riadok má ten istý prepínač s tým istým významom: zapnuté = pravidlo posudzuje a vyvoláva upozornenia;
vypnuté = nerobí nič** (nespúšťa sa a nepočíta sa). Riadok ukazuje prepínač, názov, ID, malé značky
(*Nové vo verzii 4.11.0*, *Odporúčané*, *Experimentálny*, *Pozastavené: príliš pomalé*, *zmenené*, *hlučné*,
*potrebuje analýzu prevádzky*, výnimky,
*n nevyvolaných*), [záťaž spracovania](#záťaž-spracovania) pravidla, **Tichšie / Normálne / Hlasnejšie** (polovica, jednonásobok a dvojnásobok
jeho predvolenej váhy; každá iná váha sa zobrazí ako `×1.5`; na telefóne jedna voľba) a **n upozornení / 7 d**, čo tieto upozornenia otvorí
na stránke Upozornenia. Šípka otvorí podrobnosti: čo pravidlo potrebuje, riadok *Upozorní vždy.*, keď pravidlo nikdy nemožno
nechať potichu, *Pozastavené: príliš pomalé* s tlačidlom **Spustiť znova**, keď ho pozastavila ochrana pred preťažením, váhu (`0` = vypnuté,
`0.5` = polovičná hlasitosť, `2` = dvojnásobná, skóre je obmedzené na 100), *Upozorniť až od skóre*, prahové hodnoty (napríklad koľko
štandardných odchýlok sa počíta ako nezvyčajný prenos alebo ako dlho musí zariadenie mlčať), *Prečo nevyvolalo upozornenie* a
výnimky. **Prepínač ukladá okamžite** (po jednom zázname v auditnom zázname, s voľbou Späť v oznámení, pre každý druh pravidla; opätovné zapnutie
vráti predvolenú váhu). Váhy a prahové hodnoty sa zbierajú v lište dole, „n neuložených zmien · Zahodiť · Uložiť
zmeny“. Keď je analýza prevádzky (`--flows`) vypnutá, jeden pruh navrchu hovorí, koľko pravidiel nemôže nič vyvolať. Zmeny sa prejavia do
niekoľkých sekúnd, prežijú reštart, na serveri sú obmedzené na rozumné rozsahy a zapisujú sa do auditného záznamu; *Obnoviť všetko na predvolené*
vráti predvolené hodnoty. Voľby príkazového riadka (`--min-score`, `--rule-weight`, `--silent-minutes`, …) nastavujú počiatočné hodnoty;
hodnota uložená v konzole má prednosť. Konzola ladí preverené pravidlá uvedené nižšie a pridáva tri vaše vlastné veci,
opísané v časti [Prispôsobenie pravidiel vašej sieti](#prispôsobenie-pravidiel-vašej-sieti). API: `GET/PUT/DELETE /api/rules`.

Všetky pravidlá sú **založené na pravidlách a vysvetliteľné**: každé upozornenie ukazuje faktory, z ktorých vzniklo jeho skóre. Skóre je
0–100; pod `--min-score` (predvolene 30) sa udalosť iba zaznamená. Každé pravidlo možno škálovať alebo vypnúť:
`--rule-weight <rule>=<weight>` (`0` vypne, `0.5` zníži na polovicu, najviac `5`).
Pravidlo s váhou `0` nič nevyvolá. Od 4.6.2 sa pravidlo, ktoré sa počas sledovania nič neučí (`mining_pool`,
`anonymizer_contact`, `dns_threat_domain`, `inbound_then_fetch`, `gateway_changed`, `lifecycle_device_seen`, `mac_flood`,
`ot_cross_cell`, `ot_offhours_command`, `ot_remote_access_path`), pri váhe `0` vôbec nespúšťa, takže nič nestojí a
nedrží žiadny odstup medzi upozorneniami: po opätovnom zapnutí upozorní pri najbližšej zhode. Každé iné pravidlo sa pri
váhe `0` naďalej učí potichu (čo zariadenie zvyčajne kontaktuje, ktoré nástroje a protokoly používa), takže po opätovnom zapnutí nezačne
náporom upozornení typu „prvýkrát“. `anonymizer_contact` sa riadi váhou `threat_list_match`, kým nemá vlastnú.

Názvy pravidiel pre `--rule-weight`: `new_device`, `new_destination`, `volume_anomaly`, `new_port`,
`unusual_hours`, `arp_conflict`, `device_silent`, `rogue_dhcp`, `new_device_burst`, `threat_list_match`,
`lan_scan`, `lan_sweep`, `outbound_fanout`, `dhcp_options_changed`, `dhcp_starvation`, `new_destination_v6`, `ot_new_conversation`, `ot_control_command`, `ot_internet_exposure`,
`ot_purdue_skip`, `ot_unexpected_writer`, `ot_command_watch`, `ot_write_escalation`, `ot_goose_conflict`, `it_watch`, `segmentation_violation`, `inbound_from_public`,
`dns_resolver_changed`, `port_move`, `new_on_port`, `vlan_change`, `fingerprint_changed`, `ot_new_function`, `ot_program_upload`,
`ot_concurrent_masters`, `ot_identity_changed`, `iot_initiates_admin`, `admin_into_critical`, `dns_threat_domain`,
`remote_access_tool`, `ot_recon`, `ot_cross_cell`, `ot_new_protocol`, `ot_remote_access_path`,
`ot_write_rate`, `ot_offhours_command`, `ot_exception_burst`, `inbound_bruteforce`, `inbound_then_fetch`,
`dns_nxdomain_burst`, `mining_pool`, `vpn_tunnel_start`, `anonymizer_contact`, `admin_spread`, `new_admin_listener`,
`daily_upload_new_owner`, `gateway_changed`, `rogue_dhcpv6`, `lifecycle_device_seen`, `mac_flood`, `hostname_clone`,
`rogue_network_device`, `dynamic_dns_first_use`, `new_domain_for_server`, `upload_to_file_share`,
`inbound_new_country`, `slow_scan`, `cleartext_admin_use`, `llmnr_nbns_responder`, `ot_time_source_changed`,
`ot_register_range`, `threat_list_domain`, `threat_list_url`, `threat_list_address`, `custom_rule`,
`protocol_on_unusual_port`, `cleartext_protocol_in_use`, `risky_protocol_to_internet`, `syslog_login_failures`,
`syslog_config_change`, `ai_service_first_use`, `upload_to_ai_service`, `ai_service_from_unusual_device`,
`quiet_target_touched`, `bittorrent_use`.

Každé upozornenie nesie **radu**: kliknite na upozornenie (karta Upozornenia alebo Udalosti) a uvidíte jeho zhrnutie, *prečo* dostalo
také skóre a *čo robiť ďalej*. Rovnaká rada je v `GET /api/meta/options` (`advice`).

## Pravidlá pridané vo 4.3 v skratke

DENIS 4.3 pridáva viac než 40 detekcií. Každá má nižšie vlastnú časť s tým, čo potrebuje, ako sa boduje a čo z nej
robí falošný poplach; toto je jednoduchá verzia, po jednej vete. Vypnuté sú len vtedy, ak im nastavíte váhu `0`.

**Priemyselné siete** (pozri [príručku OT](ot-guide.md)):

* `ot_new_function`: zariadenie použije na riadiacej jednotke funkciu, ktorú predtým nikdy nepoužilo.
* `ot_program_upload`: niekto kopíruje program z riadiacej jednotky. Nikdy sa nestlmuje.
* `ot_concurrent_masters`: dva rôzne počítače zapisujú do tej istej riadiacej jednotky v priebehu desiatich minút. Nikdy sa nestlmuje.
* `ot_identity_changed`: riadiaca jednotka ohlási iný firmvér, sériové číslo, produkt alebo výrobcu. Nikdy sa nestlmuje. Pod minimálnym skóre (reštartované obdobie učenia) sa to oznámi raz, takže sa uloží ako udalosť info.
* `ot_recon`: zariadenie sa pýta mnohých priemyselných zariadení, kto sú, tak ako to robí skener. Pod minimálnym skóre (reštartované
  obdobie učenia) sa prvá požiadavka a väčšie prehľadávanie oznámia raz, takže sa uložia ako udalosti info.
* `ot_cross_cell`: zápis alebo príkaz ide medzi dvoma zariadeniami, ktorých „Zóna / bunka“ v registri sa líši, a nerozhoduje o tom žiadna politika zón.
* `ot_new_protocol`: priemyselné zariadenie začne používať protokol alebo službu, ktorú nikdy nepoužilo. Pod minimálnym skóre (reštartované obdobie učenia) sa to oznámi raz, takže sa uloží ako udalosť info.
* `ot_remote_access_path`: nástroj vzdialenej plochy alebo vzdialenej podpory dosiahne zariadenie v riadiacej bunke.
* `ot_write_rate`: cesta zapisuje oveľa častejšie než kedykoľvek za posledných 14 dní.
* `ot_offhours_command`: zápis alebo príkaz príde mimo pracovného času, ktorý ste pre lokalitu deklarovali. Kým
  rozvrh nie je nastavený, nerobí nič.
* `ot_exception_burst`: zariadenie za pár minút odmietne veľa požiadaviek, ako pri skúšaní registrov.

**Kancelárske a IT siete:**

* `inbound_bruteforce`: jedna vonkajšia sieť opakovane skúša prihlasovací port jedného zariadenia.
* `inbound_then_fetch`: zariadenie, na ktoré sa niekto dostal z internetu, potom sťahuje odniekiaľ, kde nikdy nebolo. Nikdy sa
  nestlmuje.
* `dns_threat_domain`: zariadenie vyhľadá doménu, ktorú zoznam hrozieb uvádza ako infraštruktúru malvéru. Nikdy sa nestlmuje.
  Zoznam potrebuje bezplatný kľúč abuse.ch (pozri [`threat_list_match`](#threat_list_match-kontakt-so-známou-škodlivou-adresou-potrebuje---flows-a-zoznam-hrozieb)).
* `dns_nxdomain_burst`: zariadenie dostáva neúspešné odpovede na veľa domén, ktoré vyzerajú náhodne, ako to robí malvér hľadajúci svoj server. Pod minimálnym skóre (reštartované obdobie učenia) sa nápor uloží ako udalosť info, najviac jedna na zariadenie každých 6 hodín (4.7.0: udalosť info má vlastný odstup, oddelený od odstupu upozornenia).
* `mining_pool`: zariadenie kontaktuje ťažobný pool kryptomien.
* `vpn_tunnel_start`: zariadenie prvýkrát otvorí VPN tunel do internetu.
* `anonymizer_contact`: zariadenie kontaktuje výstupný uzol Tor.
* `remote_access_tool`: zariadenie prvýkrát použije nástroj vzdialeného prístupu (AnyDesk, TeamViewer a ďalšie).
* `iot_initiates_admin`: kamera, tlačiareň alebo iné IoT zariadenie otvorí správcovskú reláciu k inému zariadeniu.
* `admin_into_critical`: zariadenie, ktoré to nikdy nerobilo, otvorí správcovskú reláciu k zariadeniu, ktoré ste ohodnotili ako vysoko alebo kriticky dôležité.
* `admin_spread`: jedno zariadenie za deň otvorí správcovské relácie k mnohým zariadeniam.
* `new_admin_listener`: IoT alebo terénne zariadenie začne ponúkať vzdialenú správu.
* `daily_upload_new_owner`: zariadenie, ktoré nie je server, pošle za deň 500 MB alebo viac poskytovateľovi, ktorého predtým nepoužilo.
* `gateway_changed`: hardvérová adresa predvolenej brány sa natrvalo zmenila. Nikdy sa nestlmuje. Pod minimálnym skóre (reštartované obdobie učenia) sa zmena uloží ako udalosť info, najviac jedna na nové zariadenie brány každých 7 dní (4.7.0: udalosť info má vlastný odstup, oddelený od odstupu upozornenia).
* `rogue_dhcpv6`: nové zariadenie odpovedá ako DHCPv6 server (potrebuje `--ipv6`). Nikdy sa nestlmuje.
* `lifecycle_device_seen`: zariadenie, ktoré ste označili ako stratené, ukradnuté alebo vyradené, je v sieti. Pri stratenom a ukradnutom sa nikdy nestlmuje.

Niekoľko z nich potrebuje okrem samotného pravidla ešte niečo: účtovanie prevádzky (`--flows`), pasívne DNS, zrkadlový port alebo
účtovanie prevádzky východ-západ. Časť každého pravidla hovorí čo a stránka Pravidlá hovorí, koľko pravidiel nemôže nič vyvolať pre chýbajúcu
analýzu prevádzky. Zoznam nástrojov vzdialeného prístupu a ťažobných poolov sa dodáva s DENIS a kontroluje sa s každým vydaním;
zoznam portov nástrojov vzdialeného prístupu nebol overený podľa dokumentácie výrobcov.

## Pravidlá pridané vo 4.4 v skratke

DENIS 4.4 pridáva dvanásť detekcií. Každá má nižšie vlastnú časť. **Na inštalácii, ktorá už existovala, všetky prichádzajú
vypnuté**: nič neposudzuje a nič sa nespúšťa, kým ich nezapnete. Na stránke Pravidlá má každé značku **Nové vo
4.4.0** medzi ostatnými pravidlami svojej skupiny a filter *Nové vo 4.4.0* so svojím pruhom ich zhromažďuje
([ako to funguje](#nové-pravidlá-vo-vydaní)). Nová inštalácia má zapnuté tie, ktoré sú **odporúčané**. *Šum* hovorí,
ako často sa od pravidla očakáva upozornenie v pokojnej bežnej sieti. Koľko zo svojho časového rozpočtu pravidlo na vašom počítači používa,
ukazuje jeho [záťaž spracovania](#záťaž-spracovania).

| Pravidlo | Čo odhaľuje | Odporúčané? | Potrebuje | Šum | Nikdy potichu |
|---|---|---|---|---|---|
| [`mac_flood`](#mac_flood-záplava-nových-hardvérových-adries-netreba-nič-navyše) | viac než 200 nových hardvérových adries z jedného zdroja zachytávania za minútu (zaplavovanie tabuľky adries prepínača) | áno | nič navyše | nízky | **áno** |
| [`hostname_clone`](#hostname_clone-dve-zariadenia-sa-hlásia-pod-jedným-názvom-netreba-nič-navyše) | dve zariadenia s hardvérovými adresami od výrobcu sa naraz hlásia pod jedným názvom | nie | nič navyše | stredný | nie |
| [`rogue_network_device`](#rogue_network_device-nový-prepínač-router-alebo-prístupový-bod-netreba-nič-navyše-prepínače-pridané-pre-snmp-ukážu-port) | prepínač, router alebo prístupový bod sa objaví tam, kde sa čakalo koncové zariadenie | nie | nič navyše; dopytované prepínače ukážu port | stredný | nie |
| [`dynamic_dns_first_use`](#dynamic_dns_first_use-dynamický-dns-názov-použitý-prvýkrát-potrebuje-pasívne-dns) | server, NAS, priemyselné zariadenie alebo pracovná stanica prvýkrát vyhľadá názov dynamického DNS | nie | pasívne DNS | stredný | nie |
| [`new_domain_for_server`](#new_domain_for_server-tiché-zariadenie-vyhľadá-novú-doménu-potrebuje-pasívne-dns) | tiché zariadenie vyhľadá doménu, ktorú v lokalite ešte nikto nevyhľadal | nie | pasívne DNS | stredný | nie |
| [`upload_to_file_share`](#upload_to_file_share-veľké-nahratie-do-služby-na-zdieľanie-súborov-potrebuje---flows-a-pasívne-dns) | 50 MB alebo viac za deň do verejnej služby na zdieľanie súborov | nie | `--flows`, pasívne DNS | stredný | nie |
| [`inbound_new_country`](#inbound_new_country-správcovský-port-dosiahnutý-z-novej-krajiny-potrebuje---flows-na-linke-do-internetu) | správcovský alebo VPN port dosiahnutý z krajiny, ktorá sa nikdy nepripojila | nie | `--flows` na internetovej linke | stredný | nie |
| [`slow_scan`](#slow_scan-pomalé-skenovanie-vnútornej-siete-potrebuje-účtovanie-východ-západ-alebo-zrkadlový-port) | jedno zariadenie dosiahne za deň 50 alebo viac iných, hoci nikdy nedosiahlo viac než 10 | nie | účtovanie východ-západ alebo zrkadlový port | vyšší na serveroch (tie sú vynechané) | nie |
| [`cleartext_admin_use`](#cleartext_admin_use-použitý-nešifrovaný-protokol-správy-potrebuje-účtovanie-východ-západ-alebo-zrkadlový-port) | prvýkrát použitý Telnet, FTP, rlogin alebo obyčajné VNC | nie | účtovanie východ-západ alebo zrkadlový port | stredný (staré vybavenie) | nie |
| [`llmnr_nbns_responder`](#llmnr_nbns_responder-zariadenie-odpovedá-na-dotazy-na-cudzie-názvy-potrebuje---flows-iba-ipv4-experimentálne) | jedno zariadenie odpovedá na dotazy na päť alebo viac názvov, ktoré mu nepatria (nástroj na kradnutie hesiel) | áno | `--flows` na linke, ktorá dotazy prenáša | nízky | **áno** |
| [`ot_time_source_changed`](#ot_time_source_changed-priemyselné-zariadenie-berie-čas-z-nového-zdroja-potrebuje-účtovanie-východ-západ---flows-alebo-dekodér-iec-104-experimentálne) | priemyselné zariadenie berie čas z nového zdroja | nie | účtovanie východ-západ, `--flows` alebo dekodér IEC 104 | nízky až stredný | nie |
| [`ot_register_range`](#ot_register_range-zápis-modbus-mimo-obvyklých-registrov-potrebuje-priemyselné-dekodéry-experimentálne) | zápis Modbus do registrov, do ktorých cesta nikdy nezapisovala | nie | priemyselné dekodéry | stredný | nie |

**Nikdy potichu** znamená, že upozornenia pravidla neskryje žiadne rozhodnutie „Toto je normálne“ ani profil ticha a že ochrana pred
preťažením ho nikdy nepozastaví. Na zozname sú len dve pravidlá, ktorých dôkaz nemá žiadnu bežnú príčinu: zaplavená
tabuľka adries prepínača a otravujúci odpovedač. Ostatných desať sú tie, na ktoré má lokalita bežné dôvody (stolný
prepínač, naklonovaný virtuálny počítač, cestovateľ, staré zariadenie s Telnetom), takže môžete DENIS povedať, že sú pre
dané zariadenie normálne. `llmnr_nbns_responder`, `ot_time_source_changed` a `ot_register_range` sú **experimentálne**. Dáta, ktoré potrebujú tri
priemyselné pravidlá, sú uvedené v [príručke OT](ot-guide.md#pravidlá-44-a-údaje-ktoré-každé-potrebuje).

## Pravidlá pridané vo 4.5 v skratke

DENIS 4.5 pridáva tri detekcie pre [zoznamy hrozieb](threat-lists.md), ktoré pridáte sami. Sú to samostatné pravidlá s
vlastným prepínačom, váhou a výnimkami: `threat_list_match` a `dns_threat_domain` naďalej posudzujú zoznamy dodávané s
produktom a súbor zadaný cez `--threat-list`, presne ako predtým. **Na inštalácii, ktorá už existovala, prichádzajú vypnuté**
a nesú značku **Nové vo 4.5.0**, ako každé nové pravidlo ([ako to funguje](#nové-pravidlá-vo-vydaní)); žiadne nie je
odporúčané, lebo každé má bežné príčiny (názov zdieľaný so sieťou na doručovanie obsahu, položka, ktorá je pre vás nesprávna), a
žiadne nič nerobí, kým nepridáte zoznam.

| Pravidlo | Čo odhaľuje | Potrebuje | Nikdy potichu |
|---|---|---|---|
| [`threat_list_domain`](#threat_list_domain-vyhľadaný-alebo-kontaktovaný-názov-z-vášho-zoznamu-hrozieb-potrebuje-pasívne-dns-alebo-zachytávanie-názvov-serverov-a-zoznam-s-názvami) | zariadenie vyhľadá alebo kontaktuje názov, ktorý obsahuje niektorý z vašich zoznamov (a názvy pod ním, ak to položka hovorí) | pasívne DNS alebo zachytávanie názvov | **áno** |
| [`threat_list_url`](#threat_list_url-cez-obyčajné-http-vyžiadaná-webová-adresa-z-vášho-zoznamu-hrozieb) | zariadenie cez obyčajné HTTP požiada o webovú adresu (hostiteľa a cestu), ktorú obsahuje niektorý z vašich zoznamov | zachytávanie obyčajných požiadaviek HTTP | **áno** |
| [`threat_list_address`](#threat_list_address-kontaktovaná-adresa-z-vášho-zoznamu-hrozieb-potrebuje---flows-a-zoznam-s-adresami) | zariadenie kontaktuje adresu alebo sieť, ktorú obsahuje niektorý z vašich zoznamov | `--flows` | **áno** |

**Čo senzor vidieť môže a čo nie**, rozhoduje o tom, čo každé pravidlo nájde. DENIS vidí názov v *obyčajnej* odpovedi DNS; DNS cez HTTPS
a DNS cez TLS ho skrývajú, a rovnako resolver, ktorý zariadenie používa na linke, ktorú DENIS nezachytáva. Názov servera v TLS
a hostiteľa a cestu obyčajnej požiadavky HTTP vidí tam, kde je zapnuté zachytávanie týchto názvov (predvolene
je vypnuté). **Cestu požiadavky HTTPS vidieť nedokáže**: položka zoznamu s cestou sa zhoduje len s obyčajným HTTP, položka `https`
sa nezhoduje s ničím (zoznam hovorí, koľko ich obsahuje) a pri HTTPS sa môže zhodovať len hostiteľ, čo je pravidlo pre názov.
Encrypted Client Hello a QUIC skrývajú aj názov servera. Zhoda hovorí, že zariadenie požiadalo o názov alebo adresu, nikdy, že
to, čo dostalo, bolo zlé.

## Pravidlá pridané vo 4.8 v skratke

DENIS 4.8 pridáva osem detekcií: tri čítajú **protokol rozpoznaný podľa obsahu** (pozri
[Rozpoznávanie protokolov podľa obsahu](deployment.md#rozpoznávanie-protokolov-podľa-obsahu)), dve čítajú, čo hlási odosielateľ syslog, a tri
sledujú používanie služieb AI. Každá z prvých troch posudzuje len tok, ktorého protokol bol
určený z prvých paketov; tok bez rozhodnutia (spojenie, ktorého začiatok DENIS nevidel, tunel vnútri TLS,
rozpoznávanie vypnuté alebo pozastavené) sa nikdy neposudzuje a žiadna z nich nehádá protokol podľa portu. **Na inštalácii,
ktorá už existovala, prichádzajú vypnuté** a nesú značku **Nové vo 4.8.0** ([ako to funguje](#nové-pravidlá-vo-vydaní));
žiadne nie je odporúčané, lebo každé má bežné príčiny. Prvé tri potrebujú `--flows` na linke do internetu: rozpoznávanie
pracuje na prevádzke medzi zariadením a internetom a **toky medzi dvoma miestnymi zariadeniami sa v tomto vydaní neposudzujú**.

| Pravidlo | Čo odhaľuje | Potrebuje | Nikdy potichu |
|---|---|---|---|
| [`protocol_on_unusual_port`](#protocol_on_unusual_port-známa-služba-na-nezvyčajnom-porte-potrebuje---flows) | SSH, RDP, SMB, Telnet, FTP, MSSQL, Kerberos, LDAP alebo NFS rozpoznaný na inom porte než jeho obvyklom, prvýkrát pre zariadenie a protokol | `--flows` | nie |
| [`cleartext_protocol_in_use`](#cleartext_protocol_in_use-používa-sa-nešifrovaný-protokol-potrebuje---flows) | rozpoznaný Telnet, FTP, POP3, IMAP alebo SMTP, ako jedno zistenie na zariadenie s počtom a prvým a posledným časom | `--flows` | nie |
| [`risky_protocol_to_internet`](#risky_protocol_to_internet-rizikový-protokol-s-internetom-potrebuje---flows) | SMB, NFS, MSSQL, Kerberos, LDAP, RDP, SSH, Telnet alebo SNMP s adresou v internete (pri priemyselnom zariadení aj NTP), prvýkrát pre zariadenie a protokol | `--flows` | nie |
| [`syslog_login_failures`](#syslog_login_failures-neúspešné-prihlásenia-hlásené-cez-syslog-potrebuje-vstup-syslog-experimentálne) | 10 alebo viac neúspešných prihlásení, ktoré uvedený odosielateľ syslogu nahlásil pre jedno zariadenie do 5 minút | vstup syslog | nie |
| [`syslog_config_change`](#syslog_config_change-zmena-konfigurácie-hlásená-cez-syslog-potrebuje-vstup-syslog-experimentálne) | zmena konfigurácie, ktorú uvedený odosielateľ syslogu nahlásil pre zariadenie | vstup syslog | nie |
| [`ai_service_first_use`](#ai_service_first_use-služba-ai-použitá-prvýkrát-potrebuje-pasívne-dns-alebo-zachytávanie-názvov-serverov) | zariadenie používa službu AI zo [zoznamu služieb AI](ai-visibility.md), posudzuje sa podľa vašej politiky pre jednotlivé služby | pasívne DNS alebo zachytávanie názvov serverov | nie |
| [`upload_to_ai_service`](#upload_to_ai_service-veľké-nahratie-do-služby-ai-potrebuje---flows-a-pasívne-dns) | 20 MB alebo viac za deň z jedného zariadenia do jednej služby AI (200 MB pri službe označenej ako Povolené) | `--flows`, pasívne DNS | nie |
| [`ai_service_from_unusual_device`](#ai_service_from_unusual_device-službu-ai-používa-server-alebo-priemyselné-zariadenie-potrebuje-pasívne-dns-alebo-zachytávanie-názvov-serverov) | server, NAS, hypervízor, úložný systém, kamera, tlačiareň, priemyselné zariadenie alebo zariadenie na úrovni Purdue 3 či nižšej používa službu AI | pasívne DNS alebo zachytávanie názvov serverov | pri priemyselných zariadeniach |
| [`quiet_target_touched`](#quiet_target_touched-požiadavka-na-tichý-cieľ-experimentálne) | požiadavka na adresu alebo spojenie na port, ktoré ste pomenovali, lebo by ich nemalo používať nič | zapnuté tiché ciele; pri portoch evidencia prevádzky východ–západ | nie |
| [`bittorrent_use`](#bittorrent_use-v-sieti-sa-používa-bittorrent-potrebuje---flows) | zariadenie si vymieňa prevádzku BitTorrent s internetom, rozpoznanú podľa obsahu; vypnuté, kým ho nezapnete | `--flows` | nie |

**Čo záznam toku povedať nedokáže.** Má dva konce, port služby, bajty v každom smere a protokol, nie to, ktorá strana
spojenie otvorila. Upozornenia preto hovoria „medzi zariadením a“ a uvádzajú bajty v každom smere; nikdy nehovoria „otvorilo
ho“. **Skóre a odstupy sú zámerne nízke** (nič nad stredné, nič kritické): každé pravidlo je otázka, ktorú treba položiť, nie dôkaz
útoku.

## Sieťové pravidlá

### `new_device`: pripojilo sa zariadenie
Spustí sa, keď sa zariadenie prvýkrát objaví **po** období učenia (o ~60 sekúnd neskôr, keď už mala identifikácia
čas pracovať). Skóre 50, +15, ak je typ neurčený, +10, ak je výrobca neznámy, −15 pri súkromnej
(randomizovanej) MAC, **+20, keď sa pripája do priemyselnej bunky**: podsieť (IPv4 /24 alebo IPv6 /64, lokálne adresy linky
vylúčené), kde po odrátaní nováčika sú aspoň dve zariadenia priemyselné a tvoria aspoň polovicu zariadení
podsiete, alebo kde ste zariadenie umiestnili na úroveň Purdue 2 alebo nižšiu. Notebook zapojený do riadiacej bunky je
prvý krok väčšiny incidentov v závode; rovná kancelárska alebo domáca sieť s jedným PLC alebo solárnym meničom nie je bunka
a body navyše nedostane. Podsiete sa z registra čítajú najviac raz za minútu. Zariadenia, ktoré ste zaregistrovali
ručne, ho nikdy nespustia.
*Typický falošný poplach:* telefón návštevy. Ladenie: znížte váhu alebo použite hosťovskú VLAN.

### `new_destination`: prvý kontakt s adresou *(potrebuje `--flows`)*
Zariadenie, ktoré sa pozorovalo dosť dlho, kontaktuje IP, ktorú nikdy nepoužilo. Skóre 35, +15, ak tú adresu
nepoužíva žiadne iné zariadenie, −10, ak je v rovnakej /24 ako adresa, ktorú zariadenie už používa (susedia v CDN), +15 pri
nezvyčajnom porte, +10/+20 pri ≥1 MB/≥50 MB odoslaných v prvom okne, −10/−20 pri zariadeniach, ktoré už komunikujú s
≥100/≥500 hostiteľmi (notebooky a telefóny to robia prirodzene), **+20 pre inžiniersku pracovnú stanicu** (4.3): zariadenie, ktoré
za posledných 30 dní poslalo priemyselný riadiaci príkaz (stop/štart, nahratie programu do PLC), lebo kontakty inžinierskej
stanice s vonkajškom sú najdôležitejšie. To isté +20 platí pre `new_destination_v6` a `new_port`. Zoznam
takých staníc sa po reštarte znova zostaví z uložených priemyselných konverzácií. Jedno upozornenie na zariadenie za
okno.
*Najlepšie pre:* NAS, kamery, tlačiarne, servery. *Hlučné pre:* notebooky a telefóny; dajte im nižšiu váhu.

*Potlačenie rotácie:* tri nové ciele na rovnakom porte do hodiny povýšia tento port pre dané zariadenie na
„rotujúci“ (okraj CDN, ktorý každej relácii dáva čerstvú adresu, nie niekoľko skutočne samostatných
služieb) a ďalšie kontakty na ňom stíchnu. Potlačenie však pohltí len kontakty so slabým signálom:
nový cieľ na rotujúcom porte aj tak upozorní, keď ho v sieti nikto iný nekontaktoval
*a* odoslal sa aspoň 1 MB, alebo keď port patrí k portom vzdialenej správy/zdieľania súborov/databáz, ktoré
označuje aj `new_port` (22, 23, 25, 445, 3389, …) — tie sa na rotujúce nikdy automaticky nepovyšujú, lebo
nápor nových cieľov na nich je sám osebe signálom (šírenie červa cez SSH/SMB/RDP, rozosielanie spamu), nie šumom.
Povýšený port nevyprší. DENIS ich drží najviac 128 na zariadenie a
rodinu adries; nad tento počet sa zabudnú tie, ktoré zariadenie používa najmenej, a upozornia znova.

### `new_port`: servisný port, ktorý sa ešte nepoužil *(potrebuje `--flows`)*
Zobrazuje sa ako **Nový servisný port v použití**. Zariadenie s ustálenou množinou portov použije **nový servisný port TCP alebo UDP**
(pod 32768, nie 53/80/123/443) smerom k známemu cieľu („Toto zariadenie prvýkrát používa UDP port 137
smerom k …“). Ide o pozorovanú komunikáciu, nie o dôkaz, že služba je otvorená. Skóre 40, +15 pre
porty vzdialenej správy/zdieľania súborov/databáz (22, 23, 445, 3389, 3306, …; cez UDP len vtedy, keď sú prvé pakety
vlastným protokolom portu, napríklad SNMP na 161, od 4.10.0: mediálny prúd kamery môže použiť ľubovoľné číslo), +10 pri ≥1 MB; UDP port, ktorý dostal
odpoveď, to uvádza v dôvodoch. DENIS si pamätá najviac 1 024 portov na zariadenie; nad tento počet (napríklad pri zariadení, ktoré skenuje porty) sa
zabudnú najmenej používané, takže ďalšie použitie takého portu sa počíta ako nové a môže upozorniť znova; pravidelne používané porty ostávajú známe.
Protokoly bez portov (ICMP, ICMPv6, GRE, ESP, …) sa tu nikdy neposudzujú: prvý ping
na novú adresu patrí pravidlu `new_destination`.

*Vlastníci, nie adresy (čo DENIS necháva potichu):* jednotkou novosti pre `new_destination` a `new_port` je
**vlastník** vzdialenej adresy: jej sieťový operátor (ASN), keď je nainštalovaná databáza ASN, inak
názov domény, z ktorého si ju zariadenie preložilo, inak /24. Veľkí prevádzkovatelia cloudu a hostingu sa zužujú na
/16, lebo „toto zariadenie už komunikuje s cloudom“ nesmie ospravedlniť každú adresu v ňom. Nová adresa
vlastníka, ktorého zariadenie za posledných 30 dní používalo aspoň šesť hodín (alebo počas obdobia učenia), **nie je
novinka**; rovnako náhodný vysoký port UDP (1024 a vyššie, nie známy servisný port: peer-to-peer a relay prevádzka
si pre každú reláciu vyberá nový) smerom k cieľu, ktorý zariadenie už pozná. DENIS ich nezahadzuje:
ukladajú sa ako udalosti `info` s kódom dôvodu (`known_owner`, `p2p_udp`, `learning_digest`, `off_scope_private`),
počítajú sa a zobrazujú pod „Zobraziť tiché“. Vlastník, ktorého zariadenie nikdy nepoužilo, stále vyvolá jedno upozornenie na zariadenie a
deň; jeho ďalšie adresy v ten deň sú potichu. Rozpočet na striedanie pre `new_port` (3) je teraz na vlastníka, nie na
adresu. Nič z týchto druhov, ktoré sa nikdy nestlmujú, sa neutíši: zhody so zoznamom hrozieb, cudzí DHCP/RA, zmeny
volieb DHCP a vyčerpanie DHCP, zmeny resolvera, rozosielanie von, ARP prehľadávanie, priemyselné riadiace a zapisovacie príkazy,
porušenia segmentácie, príchody na sledovaný port, zmeny odtlačku, konflikty ARP/NDP brány, záplava nových hardvérových
adries (`mac_flood`), zariadenie odpovedajúce na dotazy na cudzie názvy (`llmnr_nbns_responder`) a nové zariadenie
(okrem rozpoznaného opätovného pripojenia so súkromnou MAC). Tok, ktorý používa port vzdialenej správy/databázy, trafí
zoznam hrozieb alebo v prvom okne pošle ≥10 MB vlastníkovi, ktorého zariadenie nikdy nepoužilo, ostáva vyvolaný bez ohľadu na
vlastníka. Jeden prepínač to celé vypne: „Stíšiť rutinné upozornenia“ (nastavenie `noise`, `enabled`, predvolene zapnuté).

*Profily ticha:* každé zariadenie má profil, ktorý hovorí, koľko rutinného šumu jeho rola vytvára, navrhnutý podľa jeho
typu a meniteľný pre jednotlivé zariadenia: **Cloudové IoT zariadenie** (kamery, televízory, reproduktory, drobné prístroje: nový kontakt s nízkym skóre,
MQTT/CoAP a objemy pod 25 MB sa zaznamenajú potichu), **osobné zariadenie** (telefóny, tablety, nositeľná elektronika a
notebook alebo počítač so súkromnou MAC: kontakty so skóre pod 50, nezvyčajné hodiny, neprítomnosť a objemy pod
50 MB sa zaznamenajú potichu), **infraštruktúra** (routery, NAS, servery, tlačiarne: nič navyše sa nestlmuje, NAS,
ktorý dosiahne nového poskytovateľa, je správa), **priemyselné** (nikdy nestlmí priemyselné pravidlo) a **štandardné**. Profil
iba presúva udalosti do zaznamenávaného, počítaného tichého prúdu: druhy, ktoré sa nikdy nestlmujú, a únikové cesty od
neho nezávisia. Nováčik so súkromnou MAC, ktorého názov hostiteľa sa zhoduje so zariadením so súkromnou MAC videným za
posledných 30 dní, dostane skóre 25 ako „pravdepodobne <názov> s novou súkromnou adresou“ a pri osobnom zariadení je potichu;
nováčik s MAC od výrobcu sa takto nikdy neposudzuje.

*Od 4.10.1* to platí len vtedy, keď skoršie zariadenie odišlo prv, než nové prišlo. Kým je stále v sieti, nové je obyčajné nové zariadenie:
meno hostiteľa sa dá ľahko okopírovať.

### `volume_anomaly`: nezvyčajný objem odchádzajúcich dát *(potrebuje `--flows`)*
Bajty odoslané von v 5-minútovom okne presiahnu vlastný priemer zariadenia o ≥3 štandardné odchýlky (odchýlka
má spodnú hranicu, aby veľmi pravidelné zariadenia neupozorňovali na drobné zmeny; úseky pod 5 MB sa ignorujú).
Skóre 40 + 10 za každú ďalšiu odchýlku. Incident sa neučí ako nový normál. Jedno upozornenie na zariadenie za hodinu.
Upozornenie, ktoré sa nedalo uložiť, sa vyvolá znova pri ďalšom takte (najviac trikrát).

*Pamäť a spodné hranice:* priemer si pamätá len približne deň, takže po tichom dni vyzeralo obyčajné nahratie
obrovsky. DENIS preto uchováva aj vlastný **denný vrchol zariadenia za 14 dní**: keď už pozná tri dni, prenos do
1,5-násobku tohto vrcholu sa zaznamená potichu (`within_peak`, „within this device's own 14-day peak (119 MB)“)
namiesto vyvolania. Zariadenie, ktoré takmer nič neprenáša (menej než 24 úsekov po 100 kB za posledný deň a priemer
pod 1 MB), nemá s čím porovnávať: počíta sa len veľkosť, 40 na spodnej hranici a +10 za každé zdvojnásobenie. Spodná
hranica je 5 MB, 25 MB pre cloudové IoT zariadenie smerom k poskytovateľovi, ktorého používa (5 MB smerom k nikdy nepoužitému), a 50 MB
pre osobné zariadenie; menšie prenosy, ktoré by inak upozornili, sa zaznamenajú potichu (`profile_floor`). Nikdy
potichu: väčšina bajtov ide poskytovateľovi, ktorého zariadenie nikdy nepoužilo (+15), a 200 MB alebo viac v jednom úseku zo
zariadenia, ktoré nie je server ani NAS.

*Ohlásený prenos ešte nie je bežný (4.10.1):* vrchol dňa sa počíta od poludnia nasledujúceho dňa. Dovtedy sa rovnaké množstvo ohlási znova,
najviac raz za hodinu.

### `unusual_hours`: aktívne, keď inak nikdy nie je *(potrebuje `--flows`)*
Po týždni histórie aktivita (≥ 50 kB) v hodine dňa, v ktorej bolo zariadenie aktívne **menej než v 3** z posledných
aktívnych dní. Miestny čas. Skóre 40 (dva dni), 50 (jeden) alebo 60 (žiadny). Šesťhodinový odstup. Upozornenie, ktoré sa nedalo
uložiť, sa vyvolá znova pri ďalšom takte (najviac trikrát).

*Dni, nie množstvá (4.10.0):* dovtedy musela hodina obsahovať 2 % aktivity zariadenia, takže televízny box alebo detská pestúnka
s ľahkým, ale pravidelným používaním v určitej hodine upozorňovali znova a znova. Teraz DENIS počíta dni, v ktorých bolo zariadenie v tej
hodine aktívne, spomedzi jeho posledných aktívnych dní (najviac 31; deň bez aktivity sa nepočíta, takže dovolenka nič nezmaže). Od
tretieho dňa je hodina obvyklá a znova sa stane nezvyčajnou, keď sú tie dni viac než 31 aktívnych dní späť. Nastavenie
zvyšuje tri dni pre zariadenie s dlhou históriou: pri 20 % je hodina obvyklá od 7 z 31 dní. *Obmedzenie:* niečo, čo
beží v tej istej nezvyčajnej hodine tri dni, sa štvrtý deň už nenahlási.

*Po aktualizácii na 4.10.0:* uložená história má množstvá, nie dni. Hodina, ktorá bola obvyklá predtým, ostáva obvyklá, iná
hodina sa počíta najmenším počtom dní, z ktorých jej aktivita môže pochádzať. Aktualizácia tak nevyvolá upozornenie, ktoré by staré pravidlo
nevyvolalo, a to, čo sa prevzalo, sa do 31 aktívnych dní nahradí skutočnými dňami.

### `arp_conflict` / `arp_mismatch`: únos adresy
Dve zariadenia si do 5 minút od seba nárokujú jednu IP adresu, alebo má správa ARP nekonzistentnú adresu odosielateľa.
Skóre 70 (nesúlad 45), +25, ak je sporná adresa **predvolená brána**, +15, ak si nárokujúci
do 10 minút vezme ≥3 adresy. Nepodlieha učeniu. Najviac 5 upozornení na nárokujúceho za 10 minút.
*Preskúmajte:* MAC nárokujúceho, na ktorom porte prepínača je a či DHCP server nerozdáva duplicity.

*Vlastná adresa zachytávacieho počítača (4.8.0):* keď na jednu IP odpovedajú obe hardvérové adresy a jedna z nich je vlastná
zachytávacieho počítača, dôkazy pridajú otázku „dve hardvérové adresy jedného počítača?“ (druhé sieťové rozhranie toho počítača, ktoré
odpovedá za tú istú adresu). Je to len nápoveda: upozornenie sa nepotláča a skóre je rovnaké.

*Vlastná adresa DENIS (4.10.1):* nárok na adresu, ktorú používa samotný DENIS, sa číta ako každý iný a tak aj nárok alebo
ohlásenie routera IPv6, ktoré má ako zdroj v Ethernete vlastnú hardvérovú adresu tohto počítača, ale menuje inú. Adresa DENIS ostáva
pri tomto počítači, nech ho nebolo počuť akokoľvek dlho, takže iné zariadenie, ktoré si ju nárokuje, je vždy konflikt. Iné sieťové rozhranie
toho istého počítača, ktoré za ňu odpovedá, nevyvolá nič. DENIS číta adresu počítača pri svojom štarte: keď sa jeho adresa z DHCP zmenila,
zariadenie, ktoré dostalo tú starú, konfliktom nie je.

*Súrodenecké rozhrania:* jeden router alebo prístupový bod často odpovedá za tú istú IP z niekoľkých rádií alebo
rozhraní, ktorých hardvérové adresy sa líšia len v poslednom bajte (pozorované na mesh zariadeniach ASUS). Takáto dvojica má o 50
nižšie skóre, takže sa len zaznamená. Konflikt o adresu brány takúto zľavu nedostane, pre IPv4 (od 4.10.1) rovnako ako pre
IPv6, a ani konflikt o adresu servera, NAS, priemyselného zariadenia alebo zariadenia, ktoré ste ohodnotili ako vysoko dôležité
alebo kritické (od 4.10.1). (Falšovateľ, ktorý si vyberie súrodeneckú adresu iného zariadenia, sa teda len zaznamená.)

*To isté zariadenie a známe dvojice:* keď majú obaja nárokujúci rovnaký názov hostiteľa alebo váš názov z registra, obe adresy
patria jednému zariadeniu (druhé sieťové rozhranie alebo nová súkromná adresa): −40 a udalosť ostáva potichu
(`same_device`). Názov, ktorý ste dali v registri, sa počíta vždy. Názov hostiteľa, ktorý zariadenie oznamuje samo, sa počíta,
len keď je nárokujúci známy dlhšie než čas učenia, a nikdy pri adrese servera, NAS, priemyselného zariadenia alebo zariadenia, ktoré
ste ohodnotili ako vysoko dôležité alebo kritické (od 4.10.1): server s dvoma rozhraniami v jednej sieti preto vyvoláva upozornenia, kým
sa dvojica nestane známou; dajte obom v registri rovnaký názov a stíši sa hneď. Dvojica (nárokujúci, držiteľ, adresa), ktorú ste potvrdili ako očakávané správanie alebo falošný poplach,
alebo ktorá sa zopakovala aspoň trikrát počas dňa, kým obe zariadenia ostávali v prevádzke (typické pre počítač s dvoma
rozhraniami v jednej sieti), je odvtedy potichu (`known_pair`); prvý výskyt sa vždy vyvolá. Správca
tieto dvojice vidí v podrobnostiach pravidla pod *Dvojice zariadení, ktoré sú stíšené* a môže dvojicu **Zabudnúť**
(4.10.1): ďalší konflikt sa posúdi nanovo, nech bolo predtým potvrdené čokoľvek. Dvojica patrí lokalite, na ktorej
bola videná (4.11.0); dvojica uložená staršou verziou platí iba pre vlastnú sieť tohto servera, takže na vzdialenej
lokalite sa vyvolá ešte raz. Zariadenie
so súkromnou (lokálne spravovanou) MAC, ktoré raz prevezme adresu, je odovzdanie, nie konflikt; konfliktom sa
stane len vtedy, keď si predchádzajúci držiteľ adresu hneď zase vezme späť. Brána a nárokujúci, ktorý si
vezme tri alebo viac adries, sa nikdy nestlmia.

*Smerovaná prevádzka a falošné odovzdania (4.0.3):* router, firewall alebo prepínač vrstvy 3 prenáša pakety iných hostiteľov,
takže sa jeho ethernetová adresa vidí vedľa mnohých IP adries, ktoré mu nepatria. Zariadenie, ktoré je bránou, poslalo
Router Advertisement, má typ router alebo firewall, alebo bolo videné v troch či viacerých sieťach /24, sa za adresy
hostiteľov za ním neobviňuje (jeho vlastné známe adresy sa stále počítajú), takže dva routery prenášajúce jedného vzdialeného
hostiteľa už konflikt nevyvolajú. Takto sa ospravedlňujú len odvodené pozorovania: nárok cez ARP, DHCP, mDNS alebo LLDP, ktorý
musí urobiť ten, kto otravuje, sa posudzuje ako predtým. Ustanovená brána si navyše ponecháva adresu hodinu po tom, čo
bola naposledy videná, takže ARP spoofer, ktorý vyčká päťminútové okno, už nemôže adresu prevziať a urobiť zo skutočného
routera obvineného nárokujúceho. Prenájom DHCP pre adresu, ktorej držiteľ na nej bol videný v poslednej minúte, vyvolá
`arp_conflict` a adresu nechá držiteľovi, takže falošné potvrdenie DHCP nemôže potichu presunúť adresu
vyťaženého zariadenia. Správcovské adresy prepínačov ohlasované cez LLDP si zdrojová adresa jednotlivých portov nenárokuje.

*IPv6 (voliteľné, `--ipv6`):* dve zariadenia nárokujúce si jednu IPv6 adresu vyvolajú presne to isté upozornenie `arp_conflict` (rovnaká
váha, odstup, výnimky a zaobchádzanie s bránou; podrobnosti upozornenia uvádzajú `family: ipv6`). IPv6 je zámerne
tichšie, lebo vlastná detekcia duplicitných adries SLAAC už väčšine kolízií zabráni, takže sa hlási len jasný
spor: exkluzívne Neighbor Advertisement (nastavený príznak Override; anycast a proxy advertisements nikdy
nie sú nárok) pre adresu, ktorú práve používalo iné zariadenie, a len keď si ju dve zariadenia do 5 minút
vymenia tam a späť. Jedno odovzdanie nie je konflikt, takže zariadenie so súkromnou adresou, ktoré zmenilo svoju hardvérovú adresu
a už sa nevráti, ostáva potichu. Vyzývateľ adresy **IPv6 routera** (zariadenia, ktoré posiela Router
Advertisements s nenulovou životnosťou; drží sa hodinu ako brána v IPv4) sa nahlási hneď, s
prirážkou +25 za bránu, a adresu nikdy neprevezme. Router, ktorý odpovedá za hostiteľa (proxy ND), a ten istý
`fe80::1` použitý na viacerých VLAN zrkadleného trunku nie sú konflikty. Adresa zostavená z hardvérovej
adresy (EUI-64) dostane o 20 menej pre zariadenie, z ktorého vznikla, a o 10 viac proti akémukoľvek inému nárokujúcemu.

*Dôkazy (4.4.2):* upozornenie menuje, čo videlo. Dialóg upozornenia ukazuje jeden riadok pod „Dôkazy“ (pred 4.6.0 pod „Prečo toto skóre“), napríklad
„Seen as: an ARP reply on enx020000000001, VLAN 150“, a `raw_details.evidence` upozornenia obsahuje tie isté fakty:

```json
"evidence": {
  "via": "arp_reply",
  "interface": "enx020000000001",
  "vlan": 150,
  "ethernet_source": "aa:bb:cc:00:00:01",
  "agent": "site-b",
  "holder": { "via": "arp_request", "interface": "eth0", "vlan": 150, "ethernet_source": "aa:bb:cc:00:00:02" }
}
```

`via` je druh pozorovania, ktoré nárok urobilo: `arp_reply`, `arp_request` (polia odosielateľa požiadavky si nárokujú
rovnako ako polia odpovede), `arp_announce` (gratuitous ARP), `dhcp_ack` (potvrdenie servera), `dhcp_renew` (klient
nesúci adresu, ktorú drží), `mdns`, `ssdp`, `neighbor_advert`, `neighbor_echo` a odvodené nároky
`tcp_source`, `icmp_source` a `flow` (zdrojová IP paketu alebo toku; slabý dôkaz). `interface` je rozhranie
zachytávania (hlavné alebo zrkadlové), na ktorom sa rámec videl; `vlan` je len vtedy, keď zachytávanie videlo značku;
`ethernet_source` je ethernetový zdroj rámca (pri potvrdení DHCP je to zdroj servera, nie klienta);
`agent` je agent, ktorý ho nahlásil (nastavuje hlavný server). `holder` sú tie isté fakty pre posledný nárok držiteľa na
tú adresu, ako si ho kolektor pamätá (len pri IPv4 `arp_conflict`; držiteľ, ktorého nárok sa nezapamätal, napríklad
po reštarte, jednoducho nemá `holder`; pri IPv6 `ndp_conflict` sa zaznamenáva len strana nárokujúceho). Každý
kľúč je voliteľný a upozornenie uložené pred 4.4.2 nemá objekt `evidence`; nikdy neobsahuje dátovú časť paketu a
názov rozhrania a ID agenta sa orezávajú na 64 znakov. `arp_mismatch` a `ndp_mismatch` nesú ten istý objekt. Skóre
a ostatné texty sa nemenia.

*Meno nie je vždy dôkaz (4.10.1):* meno hostiteľa oznamuje zariadenie samo. Spoločné meno hostiteľa sa preto počíta len vtedy, keď nárokujúce
zariadenie poznáme dlhšie ako učiace obdobie, a nikdy pri adrese servera alebo NAS, priemyselného zariadenia alebo zariadenia, ktoré ste ohodnotili
ako vysoké alebo kritické. Rovnaké meno v registri na oboch, ktoré dal človek, sa počíta vždy. Ani nižšie skóre príbuzných rozhraní sa na tieto
adresy nevzťahuje.

### `lan_scan`: skenovanie vnútornej siete *(potrebuje analýzu prevádzky na zrkadlovom porte)*
**Už známe** zariadenie sa náhle dotkne mnohých rôznych miestnych hostiteľov, alebo mnohých rôznych portov na jednom miestnom
hostiteľovi, v krátkom kĺzavom okne — podpis napadnutého zariadenia skenujúceho sieť, ktorý `new_device_burst`
(veľa *nových* zariadení naraz) nepokrýva. Založené na šírke, nie na stave spojení, ako zvyšok stroja
pravidiel: predvolene 8 rôznych miestnych adries alebo 8 rôznych portov na jednej miestnej adrese do 2 minút. Skóre 55,
+3 za každú adresu alebo port nad prah. Jedno upozornenie na zariadenie za hodinu (nastaviteľné), potom sa okno začína
odznova. Keďže posudzuje prevádzku medzi zariadeniami, vidí len to, čo prejde zrkadlovým/SPAN portom; na bežnom
porte vidí len prevádzku k a od samotného kolektora. So zapnutými tokmi IPv6 (`--ipv6`) sa ako miestni hostitelia počítajú aj
unikátne lokálne adresy IPv6 (`fc00::/7`), posudzované tými istými prahmi v tom istom okne — prehľadávanie rozložené
do oboch rodín adries je stále jedno prehľadávanie. Keď počet adries vyzerá ako prehľadávanie, adresy sa najprv
zlúčia do zariadení (IPv4, linkové, unikátne lokálne a globálne adresy jedného zariadenia sú jeden hostiteľ), takže
dvojzásobníkové zariadenie komunikujúce so susedmi sa nepočíta viackrát; podrobnosti upozornenia uvádzajú `addresses`.
Do týchto prahov sa počítajú len adresy, ktoré sú naozaj miestne: siete, ktoré lokalita monitoruje (vlastná /24
zariadenia tam, kde žiadna nie je známa), a každá adresa, ktorú register pozná ako zariadenie lokality. Ostatné súkromné
adresy, vrátane carrier-grade NAT (`100.64.0.0/10`, napríklad `100.100.100.100` mesh VPN) a adries LAN,
ktoré zverejňuje partner peer-to-peer, sa posudzujú v samostatnom okne s **dvojnásobnými** prahmi, takže
skutočné prehľadávanie smerovanej siete stále upozorní a sieť cudzieho nie (upozornenie to hovorí). Na jednom hostiteľovi sa
množina na zdieľanie súborov Windows (porty 135, 137, 138, 139, 445) počíta ako jeden port a porty UDP od 1024 vyššie sa počítajú len
vtedy, keď ich je aspoň 20. Porty TCP z dynamického rozsahu (49152-65535) sa počítajú ako **jeden** port, keď tvoria
väčšinu portov započítaných na tom hostiteľovi (4.6.0): záznamy o prevádzke v DENIS uchovávajú nižší z dvoch portov spojenia a
nie to, ktorá strana ho otvorila, takže nápor krátkych spojení so zariadením, ktoré obsluhuje na dynamickom porte, ukazuje
vlastné, takmer po sebe idúce zdrojové porty klienta. Sken servisných portov stále počíta každý port, aj s primiešanými
dynamickými; sken, ktorý sa dotýka len dynamického rozsahu, sa ako sken portov nehlási (najlepší odhad: zriedkavé,
skener skúša najprv servisné porty). Prehľadávanie hostiteľov (veľa adries) sa nemení. Oba prahy nemožno nastaviť pod 5; uložená nižšia hodnota sa raz
zvýši na 5, so záznamom v auditnom zázname a poznámkou v Stave.
Spojenie, ktorého prvé pakety ukazujú, že ho otvorila druhá strana, sa nepočíta (4.10.1): server, na ktorý sa pripája veľa
klientov, nie je skener. Keď záznam nehovorí, kto ho otvoril, počíta sa ako predtým. Počíta sa aj spojenie, z ktorého bolo vidno
len odpoveď zariadenia (SYN+ACK): zachytávanie, ktoré vidí iba jeden smer (zrkadlový port toho, čo switch posiela
do zariadenia alebo z neho), preto môže rátať odpovede rušného servera jeho klientom. Zrkadlite oba smery.
*Typický falošný poplach:* skener zraniteľností alebo monitorovací server, ktorý sieť prehľadáva oprávnene — pridajte ho
ako výnimku.

### `lan_sweep`: prehľadávanie vnútornej siete cez ARP
Jeden odosielateľ do dvoch minút vyžiada cez ARP aspoň 20 rôznych miestnych adries: podpis `nmap -sn`,
`arp-scan`, Metasploitu alebo červa, ktorý mapuje podsieť pred šírením. Na rozdiel od `lan_scan` nepotrebuje zrkadlový
port — požiadavky ARP sa vysielajú všetkým, takže sú viditeľné z ktoréhokoľvek portu prepínača. Skóre 70, +1 za každú adresu nad
prah (najviac +20). Brána je úplne vyňatá (bežne si znovu preveruje ARP pre celú tabuľku klientov);
nástroj na vyhľadávanie (Fing, funkcia „mapa siete“ samotného routera, Home Assistant, kontrolér UniFi), ktorý bol videný pri
prehľadávaní počas obdobia učenia, sa zapamätá a už sa nikdy neposudzuje. Vidno aj prehľadávanie, ktoré skončí za pár sekúnd:
zachytávanie odovzdá každú rôznu adresu, na ktorú sa odosielateľ pýta (od 4.10.0 najviac 128 na odosielateľa za 5 sekúnd;
starší vzdialený senzor odovzdá 32, takže tam sa prehľadávanie, ktoré skončí za 5 sekúnd, počíta najviac ako 32 adries).
Upozornenie sa vyvolá pri prvej adrese nad limit, takže číslo v ňom je limit, nie veľkosť prehľadávania.

*Prístupové body (4.10.0):* prístupový bod sa pýta za svojich klientov tak ako router. Zariadenie, ktorému **typ nastavil človek** na
*prístupový bod* alebo *mesh uzol* v registri, sa hlási až od **100** rôznych adries za dve minúty. Počíta sa len
typ, ktorý nastavíte: typ, ktorý DENIS háda, vychádza z toho, čo o sebe hovorí samo zariadenie (názov, mDNS, LLDP), a to môže
napodobniť ktokoľvek, takže odhadnutý prístupový bod sa posudzuje ako každé iné zariadenie. Prehľadávanie celej /24 sa pri prístupovom
bode aj tak nahlási. *Obmedzenie:* kto prevezme hardvérovú adresu pomenovaného prístupového bodu, dostane jeho vyšší limit.

*Obvyklé prehľadávania (4.10.0):* zariadenie, ktorého prehľadávanie sa nahlásilo v **štyroch dňoch** (aspoň 20 hodín od seba, bez medzery dlhšej než 14
dní), sa potom hlási až od jedenapolnásobku svojej obvyklej veľkosti. Obvyklá veľkosť je najmenšia z posledných štyroch
nahlásených, meraná do konca prehľadávania. Limit nikdy nepresiahne **64** adries, takže prehľadávanie celej /24 alebo
64 a viac adries sa nahlási zakaždým, nech sa dialo predtým akokoľvek často. Skener pravidlo potichu nenaučí: počítajú sa len
skutočne vyvolané upozornenia (nie tie, ktoré zahodila výnimka, ktoré ostali pod minimálnym skóre alebo sa nedali uložiť),
viaceré v jeden deň sa počítajú raz a prehľadávanie, ktoré ostalo potichu, limit nikdy nezvýši. Po 14 dňoch bez prehľadávania
začína zariadenie odznova. To, čo sa pamätá (najviac 1 000 zariadení, prvé vypadne to, ktoré prehľadávalo najdávnejšie), sa ukladá a
prežije reštart; *Zabudnúť všetky naučené dáta o základnom profile* to zmaže. Nenahlásené prehľadávanie je uvedené v *Prečo nevyvolalo
upozornenie* ako *bežné pre toto zariadenie* alebo *typ zariadenia vynechaný*. *Obmedzenie:* skener, ktorý ostáva malý a akceptuje, že sa o ňom
štyri dni hlási, je potom pod svojím limitom potichu. Čísla 100, 4 a 64 sú najlepší odhad, nemerané vo veľa sieťach.

*Po reštarte (4.8.0):* prístupový bod, telefón alebo akékoľvek zariadenie po reštarte hneď po spustení vyžiada svojich susedov.
Keď tento DENIS zariadenie počul, bolo aspoň 90 sekúnd ticho a ozve sa znova, jeho požiadavky
ARP v nasledujúcich 5 minútach sa označia ako „po vlastnom návrate“ a v tom čase vyvolá upozornenie len nápor aspoň 40
rôznych adries (dvojnásobok obvyklých 20), s rovnakým skóre. Zariadenie videné teraz prvýkrát, zariadenie naposledy videné
pred spustením DENIS (nič nedokazuje, že bolo preč) a zariadenie, ktoré je dlho zapnuté, upozorňujú od 20 adries.
*Obmedzenie (najlepší odhad, nemerané):* zariadenie, ktoré 90 sekúnd mlčí a potom do 5 minút prehľadá menej než 40 adries,
vyzerá pre toto pravidlo ako reštart; prehľadávanie celej /24 alebo väčšie sa stále nahlási.

### `iot_initiates_admin`: zariadenie IoT otvára správcovskú reláciu *(potrebuje účtovanie východ-západ alebo zrkadlový port)*
Kamera, tlačiareň, televízor, prístroj inteligentnej domácnosti, telefón, tablet alebo priemyselné terénne zariadenie (PLC, RTU, pohon, snímač, bezpečnostný alebo
budovový regulátor, robot a podobné; nie HMI, server SCADA, historian ani inžinierska pracovná stanica) **otvorí** SSH (22), Telnet (23), SMB
(445, 139), RDP (3389), VNC (5900-5903), WinRM (5985, 5986) alebo ADB (5555) k inému zariadeniu vo vašej sieti. Takéto
zariadenia takmer nikdy nespravujú iné; napadnutá kamera šíriaca sa dovnútra (štýlom Mirai) áno. Počítajú sa len spojenia,
ktorých otvárača zachytávanie dokázalo TCP handshakom (záznamy východ-západ s potvrdeným iniciátorom), nikdy taký,
ktorý sa hádal z čísel portov; UDP sa nepočíta nikdy. Typ je ten z registra, s vašou opravou: počítač vedený ako
kamera sa opraví opravením typu. IPv4 aj IPv6.

*Pokusy (4.6.0):* SYN, na ktorý protistrana neodpovedala SYN-ACK (odmietnutý, zahodený alebo filtrovaný), je pokus, nie
relácia: upozornenie potom hovorí, že zariadenie sa **pokúsilo otvoriť** službu, dôkazy hovoria, že žiadne spojenie nebolo prijaté
(`accepted: false` v upozornení, aj pre každú protistranu), a pokus sa nikdy nenaučí ako obvyklá dvojica. Skóre je
rovnaké: terénne zariadenie, ktoré skúša správcovské porty u susedov, robí presne to, čo šíriaca sa nákaza, či už
odpovedajú, alebo nie. Spojenie prenesené zo staršieho okna zachytávania a záznam z agenta staršieho než
4.6.0 sa počítajú ako otvorené, ako predtým.

*Učenie:* dvojice, ku ktorým zariadenie otvára správcovské relácie, sa učia, kým je lokalita v období učenia, **a**
ešte prvé obdobie učenia po tom, čo toto pravidlo prvýkrát videlo z lokality dáta východ-západ (takže neskoršie zapnutie
účtovania východ-západ začne dňom učenia, nie náporom upozornení); hodiny učenia sa ukladajú a prežijú reštart.
Potom sa nová dvojica nahlási a naučí; na zariadenie a smer sa drží najviac 8 protistrán (najdávnejšie videná vypadne; základný profil uložený s väčším počtom sa pri čítaní oreže na osem najnovších).

*Skóre:* 70 (vysoké); +10 pri priemyselnom terénnom zariadení; +10, keď v jednom okne dosiahlo tri alebo viac zariadení; o 20
menej pre telefón alebo tablet, ktorý iba otvoril zdieľané priečinky (SMB), čo robia aplikácie správcu súborov, a o 20 menej pre tlačiareň alebo
skener, ktorý iba otvoril zdieľané priečinky (SMB), čo robí skenovanie do priečinka. *Odstup:* jedno upozornenie na
zariadenie za hodinu s menom každej novej protistrany okna; nová protistrana videná počas tej hodiny sa nenaučí a nahlási sa,
keď hodina uplynie. Nie je na zozname tých, čo sa nikdy nestlmujú. Použite `--rule-weight iot_initiates_admin=<weight>`.

### `admin_into_critical`: nový správcovský prístup ku kritickému zariadeniu *(potrebuje účtovanie východ-západ alebo zrkadlový port)*
Zariadenie, ktoré to nikdy predtým nerobilo, otvorí reláciu vzdialenej správy (RDP, SSH, WinRM, VNC alebo Telnet) k zariadeniu,
ktoré ste v registri ohodnotili ako **vysoko** alebo **kriticky** dôležité (dôležitosť v paneli zariadenia): bočný pohyb smerom k
doménovému radiču, súborovému serveru alebo serveru SCADA. Zdieľanie súborov (SMB) sa neposudzuje: väčšina klientov si mapuje zdieľané priečinky a
správcovský zdieľaný priečinok sa od súborového nedá rozlíšiť bez čítania obsahu. Rovnaký dôkaz handshaku ako pri
`iot_initiates_admin`; IPv4 aj IPv6.

*Pokusy (4.6.0):* keď cieľ neodpovedal SYN-ACK na žiadny SYN zdroja (odmietol ich, zahodil alebo filtroval),
upozornenie hovorí, že zdroj sa **pokúsil otvoriť** službu, nie že ju otvoril, dôkazy hovoria, že
spojenie nebolo prijaté (`accepted: false`), a skóre je o 20 nižšie: pokus na zariadenie s vysokou alebo kritickou dôležitosťou
stále stojí za pozornosť, ale nič sa nedosiahlo. Pokus sa nikdy nenaučí ako obvyklý správca, takže neskoršia relácia
z toho istého zdroja sa stále posudzuje; odstup pokusu zadrží len ďalšie pokusy (4.10.1). Známe obmedzenie: SYN v poslednom okamihu okna
zachytávania, ktorého SYN-ACK padne do ďalšieho okna, sa číta ako pokus (najlepší odhad: zriedkavé, delia ich milisekundy).

*Učenie:* zdroje správcovských relácií sa učia pre **každé** zariadenie, ohodnotené či nie, takže neskoršie ohodnotenie servera ako kritického
nenahlási jeho obvyklých správcov. Učí sa ako pri `iot_initiates_admin` (obdobie učenia lokality plus prvé
obdobie učenia dát východ-západ); po ňom sa nový zdroj smerom do zariadenia s vysokou alebo kritickou dôležitosťou nahlási a naučí,
a do akéhokoľvek iného zariadenia len naučí. Zdroj so štítkom **admin-workstation** (panel zariadenia, štítky) sa naučí bez
upozornenia. Na zariadenie sa drží najviac 8 zdrojov (pozri poznámku o učení pri `iot_initiates_admin`). Pri zariadení, ktoré ich malo
viac, upozornenie hovorí, že zdroj nie je medzi poslednými obvyklými, nie že sa nikdy predtým nepripojil, a
skóre je o 20 nižšie (4.10.1); známych správcov označte **admin-workstation**.

*Skóre:* 60 (stredné); +10, keď má cieľ kritickú dôležitosť; +10, keď zdroj nie je počítač, notebook, server,
virtuálny počítač, tenký klient, hypervízor ani inžinierska pracovná stanica; o 20 menej pri pokuse, ktorý cieľ neprijal. *Odstup:* raz na zdroj a cieľ za 24
hodín. Nie je na zozname tých, čo sa nikdy nestlmujú. Upozornenie sa zaraďuje pod kritické zariadenie; incidenty menujú zdroj ako
aktéra. Použite `--rule-weight admin_into_critical=<weight>`.

### `outbound_fanout`: rozosielanie ako červ či spam *(potrebuje `--flows`)*
Už známe zariadenie kontaktuje do piatich minút aspoň 10 rôznych **verejných** adries na jednom porte vzdialenej správy,
zdieľania súborov, databázy alebo s podpisom červa či spamu (tie isté porty, ktoré označuje `new_port`, plus 2323/5555/7547 —
alternatívny Telnet port Mirai, ADB, TR-069): podpis šírenia botnetov rodiny Mirai a
spamových botov. Na rozdiel od `lan_scan` (ktorý verejné adresy zámerne ignoruje) a `new_destination` (ktorého
potlačenie náporu pri rotácii rozosielanie po prvých pár aktívne skrýva) sa toto posudzuje zakaždým odznova —
port sa nikdy nenaučí ako normálny a nikdy sa nepovýši na „rotujúci“. Skóre 75, +1 za každú adresu nad
prah. Zariadenia typu `server` alebo tie, ktorých typ obsahuje „mail“, sú vyňaté (poštový server oprávnene
rozosiela na porte 25). Spojenia, ktoré otvorila vonkajšia adresa k službe, ktorú toto zariadenie ponúka, sa nepočítajú (4.10.1); záznam,
ktorý nehovorí, kto ho otvoril, sa počíta. Verejné adresy IPv6 sa počítajú tiež, keď sú zapnuté toky IPv6, v tom istom okne na port ako adresy IPv4.

### `new_destination_v6` / `ndp_mismatch`: obdoby pre IPv6
*Voliteľné (`--ipv6`); pozri [IPv6](concepts.md#ipv6-voliteľné).*
`new_destination_v6` je IPv6 dvojča pravidla `new_destination` *(potrebuje `--flows`, `--ipv6-subnet`)*: zariadenie kontaktuje
vonkajšiu IPv6 adresu, ktorú nikdy nepoužilo. Boduje sa presne ako `new_destination` (35 za prvý kontakt,
+15, keď adresu nekontaktovalo žiadne iné zariadenie, +15 za port, ktorý zariadenie nikdy nepoužilo, +10/+20 za
1 MB/50 MB odoslaných, -10/-20 pre zariadenie, ktoré už komunikuje so 100/500 hostiteľmi IPv6), s jednou úpravou: adresa
v tej istej /64 ako adresa, ktorú zariadenie už používa, je „sused“ (-10), kde IPv4 používa rovnakú /24. Má
vlastnú váhu a rovnaké potlačenie rotácie: NTP/STUN a ktorýkoľvek port,
na ktorom nápor nových IPv6 adries ukazuje rotujúcu službu, sa po niekoľkých upozorneniach prestanú opakovať, pokiaľ
kontakt nie je silný signál (rizikový port alebo 1 MB a viac odoslaných na adresu, ktorú nikto iný nepoužíva). Tento stav sa
drží oddelene od IPv4, takže nápor v IPv6 nikdy neutíši upozornenia IPv4 na rovnakom porte, a ciele IPv6 sa
učia vo vlastnom zozname, takže sa nikdy nezapočítavajú do zľavy IPv4 „už komunikuje s mnohými hostiteľmi“. So
zapnutými tokmi IPv6 posudzujú zoznam hrozieb, `lan_scan`, `outbound_fanout`, `ot_internet_exposure` a
`segmentation_violation` prevádzku IPv6 presne ako prevádzku IPv4 a každá konverzácia IPv6 sa zaznamenáva
ako vzťah. IT pravidlá (`it_watch`, ktoré prijímajú siete IPv6), `new_port` (jedna naučená množina
portov pre obe rodiny) a `dns_resolver_changed` (resolver IPv6 posudzovaný voči vlastným resolverom IPv6
zariadenia, naučeným vlastnými hodinami) pokrývajú IPv6 tiež. Priemyselné konverzácie medzi dvoma zariadeniami IPv6 sa
dekódujú ako tie IPv4 (platia všetky OT pravidlá nižšie), zoznam hrozieb zhoduje aj položku IPv4 dosiahnutú cez
adresu NAT64 (`64:ff9b::/96`, `64:ff9b:1::/48`) a pri zapnutom účtovaní východ-západ sa z prevádzky IPv6 medzi dvoma
miestnymi zariadeniami stávajú vzťahy, ktoré `segmentation_violation` posudzuje ako IPv4. `ndp_mismatch` je
IPv6 dvojča `arp_mismatch`: Neighbor Advertisement (odpoveď ARP v IPv6) nesie hardvérovú adresu, ktorá nesúhlasí
s jej vlastným ethernetovým zdrojom. Skóre 45, zahrnuté do váhy `arp_conflict` — jeho IPv4 dvojčaťa, nie
`new_destination_v6` (nemá vlastnú položku `--rule-weight`, tá istá skratka, akú `arp_mismatch` používa s
váhou `arp_conflict`, takže stíšenie rotačného šumu IPv6 nikdy potichu nevypne aj tento signál L2 spoofingu).
Najviac jedno upozornenie na dvojicu nárokujúci/adresa za okno odstupu. Hypervízor, notebook dokujúci virtuálny počítač
alebo opakovač Wi-Fi, ktorý prekladá adresy svojich hostí, posiela takéto advertisements pre mnoho adries pod
vlastnou hardvérovou adresou: od **tretej** rôznej adresy, na ktorej jedna hardvérová adresa do hodiny nesedí, sa s ňou
zaobchádza ako s mostom, skóre klesne zo 45 na 15 (upozornenie vysvetlí prečo, s počtom adries a rôznych hardvérových
adries v nich) a na hardvérovú
adresu pripadne jedno upozornenie za odstup namiesto jedného na hosťa. Prvé dve ostávajú v plnej sile a nesúlad na adrese
IPv6 routera sa nikdy neznižuje.

### `rogue_ra`: neznámy IPv6 router
*Voliteľné (`--ipv6`); pozri [IPv6](concepts.md#ipv6-voliteľné).*
IPv6 dvojča `rogue_dhcp`, rovnakého tvaru: zariadenie, ktoré počas obdobia učenia neposielalo IPv6 Router Advertisements,
ich začne posielať — cudzí router môže presmerovať cez seba prevádzku každého zariadenia so schopnosťou IPv6.
Skóre 70, zahrnuté do váhy `rogue_dhcp`. Hlási sa raz na nový router a pamätá sa cez
reštarty (`router_advertisers_v6`). Vyzývateľ adresy routera je vecou `arp_conflict`, pozri vyššie.

### `device_silent` / `agent_offline`: spoľahlivé zariadenie zmizlo
Zariadenie, ktoré bolo za posledný týždeň online v ≥90 % hodín (a pozorované ≥48 h), sa neozvalo
`--silent-minutes` (predvolene 120). Skóre 45, +15 pre routery/NAS/servery/kamery, +10, ak v podstate
nikdy nebolo offline, −10 pre zariadenia so súkromnou MAC. Jedno upozornenie na výpadok; udalosť info, keď sa vráti. Ak prestane hlásiť vzdialený
agent, vyvolá sa **jedno** upozornenie `agent_offline` namiesto jedného na zariadenie; jeho skóre sa váži
`device_silent`, takže váha 0 tam zmení na udalosť info aj upozornenie o agentovi (vlastná správa kanálov
oznámení o agentovi, ktorý je offline, na nej nezávisí). Ktorékoľvek upozornenie sa vyvolá znova pri
ďalšej kontrole, keď sa nedalo uložiť. Kým je vypnuté prehľadávanie ARP (*Nastavenia → Zachytávanie → Aktívne sondovanie*), zariadenia, ktoré
DENIS sleduje sám, sa neposudzujú, lebo tiché zariadenie potom vyzerá rovnako ako to, ktoré zmizlo: ani server, ktorý sa naozaj zastaví,
sa nenahlási. Po opätovnom zapnutí prehľadávania sa posudzujú, keď sa jedno prehľadávanie dokončí a uplynie 15 minút. Zariadenia
hlásené agentom sa posudzujú ako predtým.
*Potrebuje aktívne prehľadávanie:* pri `--passive-only` sa zariadenia, ktoré DENIS sleduje sám, neposudzujú; vzdialení agenti a ich zariadenia áno.

*Po výpadku agenta (4.10.1):* kým bol agent preč, lokalitu nikto nesledoval, preto sa ticho jej zariadení počíta od návratu agenta.

### `rogue_dhcp`: nový DHCP server
Zariadenie, ktoré predtým neodpovedalo na požiadavky DHCP, začne rozdávať adresy (na linke videný OFFER/ACK).
Servery videné počas obdobia učenia sú tie normálne a pamätajú sa cez reštarty. Skóre 70; 40, ak je to
predvolená brána (router nanovo zapínajúci DHCP). Posudzuje sa aj odpoveď, ktorá má ako zdroj vlastnú adresu DENIS,
ibaže ju poslalo iné rozhranie tohto počítača (4.10.1). Hlási sa raz na zariadenie. Cudzí DHCP server môže dať
každému klientovi zlú bránu alebo DNS server, takže toto sa oplatí vedieť hneď prvý deň.
*Preskúmajte:* MAC a port prepínača v upozornení; na spravovaných prepínačoch zapnite DHCP snooping.

### `dhcp_options_changed`: router alebo DNS známeho servera sa zmenili
DHCP server, ktorý DENIS už pozná, začne rozdávať iný router (voľba 3) alebo DNS server (voľba 6) než
predtým — vzor DNSChanger/GhostDNS, neviditeľný pre `rogue_dhcp`, lebo MAC servera sa nemení.
Skóre 60, alebo 75, keď je nový DNS server verejná adresa, ktorú v sieti ešte žiadne zariadenie nepoužíva. Učí sa čerstvo
pre každý server a od 4.10.1 pre každú sieť, pre ktorú odpovedá (jeden server alebo relay ponúka každej VLAN vlastný router),
v období učenia aj mimo neho, a ukladá sa cez reštarty; jedno upozornenie na server každých šesť hodín. Keď sa upozornenie
nedá uložiť, predchádzajúci router a DNS server ostanú ako základný profil, takže ďalšia odpoveď ho vyvolá znova.
*Typický falošný poplach:* vlastne žiadny — správca, ktorý mení poskytovateľa DNS alebo vymieňa router, je presne
to, čo má toto ukázať, a je to jediné upozornenie, ktoré sa dá potvrdiť.

### `dns_resolver_changed`: zariadenie začalo používať resolver, ktorý nikdy nepoužívalo *(potrebuje pasívne DNS — pozri [Pasívne DNS](passive-dns.md))*
Zariadenie dostane odpoveď DNS z adresy resolvera, od ktorej ju predtým nedostalo, po tom, čo sa jeho vlastná množina resolverov
stihla ustáliť (učí sa potichu obvyklé obdobie učenia, keď pasívne DNS zariadenie prvýkrát uvidí, takže
zapnutie funkcie okamžite neposúdi doterajší resolver každého zariadenia). Posudzuje sa len
*zmena*, nikdy to, ktorý resolver zariadenie samo používa — Chromecast, ktorý sa vždy pýta `8.8.8.8`, sa `8.8.8.8`
naučí raz a už naň nikdy neupozorní. Základné skóre 40, +25, ak je nový resolver verejná adresa, ktorú v tejto
sieti nepoužíva žiadne iné zariadenie, +15, ak je to miestne zariadenie, ktoré nie je bránou ani DNS serverom, ktorý rozdáva váš DHCP,
−10 pri známom verejnom resolveri (Google, Cloudflare, Quad9, OpenDNS, …), −30, ak je to DNS server, ktorý váš
vlastný DHCP server práve rozdáva (najskôr obnovenie prenájmu), −20, ak ho už používajú aspoň 3 ďalšie zariadenia
(ustálený resolver). Jedno upozornenie na zariadenie každých šesť hodín; ďalší nový resolver použitý počas nich sa nahlási,
keď sa potom použije znova (od 4.10.1), každý resolver raz. Tri alebo viac zariadení prechádzajúcich na *ten istý*
nový resolver do hodiny sa zaznamená, ale upozornenie vyvolajú len prvé tri, s poznámkou, že to vyzerá na
zámernú zmenu v celej sieti. Spustenie tu na desať minút potlačí zodpovedajúce `new_destination` na porte 53,
takže jedna zmena resolvera je jedno upozornenie, nie dve. *Rotácia prefixu IPv6:* nový globálny resolver IPv6 s rovnakým
identifikátorom rozhrania (posledných 64 bitov, nenulových) ako resolver, ktorý zariadenie už má, pod iným prefixom, je
ten istý resolver po tom, čo poskytovateľ internetu zmenil prefix: jeho história sa presunie na novú adresu, upozornenie
sa nevyvolá a za lokalitu a identifikátor sa za deň uchová jedna informačná poznámka (skóre 0, `prefix_rotation`).
*Typický falošný poplach:* zmenili ste poskytovateľa DNS, zapli VPN klienta alebo vymenili router — upozornenie to
povie jasne a keď sa stalo toto, netreba nič robiť.
*Preskúmajte:* sieťové nastavenia a nainštalovaný softvér zariadenia; ak sa zmenilo veľa zariadení naraz, najprv skontrolujte
router a DHCP server. Samotné vyhľadávané názvy sa do tohto upozornenia nikdy nezahrnujú — len
adresa resolvera — lebo by vynášali údaje o prehliadaní bez hodnoty pre detekciu.

### `port_move`: zariadenie sa presunulo na iný port prepínača *(potrebuje prepínače čítané cez SNMP — pozri [Prepínače](switches.md))*
Registrované zariadenie, ktoré bolo **aspoň 7 dní** zapojené do jedného portu (a videné na ňom aspoň pri 3 dopytoch),
sa objaví na inom porte, toho istého switcha alebo iného switcha tej istej lokality, potvrdené dvoma po sebe idúcimi dopytmi. Základné skóre 30, +25 pre zariadenie, ktoré bežne ostáva na mieste
(priemyselné vybavenie, server, tlačiareň, kamera, prístupový bod, firewall, pokladňa, …), +15, ak ste jeho
dôležitosť ohodnotili ako vysokú alebo kritickú, +15, ak je nový port alebo VLAN medzi sledovanými, +10, ak sa presunulo na iný prepínač, −40
pre mobilné zariadenie (notebook, telefón, tablet alebo randomizovaná adresa), −10, ak je názov nového portu odhad, lebo
prepínač nedal mapu bridge-port. Takže PLC, ktoré sa presunie po mesiacoch, je **vysoké**, kancelársky počítač **nízke** a notebook dokujúci
pri inom stole **info**. Päť alebo viac zariadení, ktoré sa v jednom dopyte presunú spolu medzi tými istými dvoma portami, je jedno upozornenie
(prekáblovaný stolný prepínač alebo uplink, nie päť zariadení). Jedno upozornenie na zariadenie každých 24 hodín. Presun sám osebe
nikdy neotvorí incident.
*Typický falošný poplach:* niekto presunul stôl alebo prepojil kábel. *Preskúmajte:* spýtajte sa, kto tam pracuje; pri
stacionárnom alebo kritickom zariadení skontrolujte, či počítač, ktorý je teraz na porte, je naozaj ten istý (dôveryhodná adresa na
novom porte s iným počítačom za ňou je klasický vzor klonovania MAC — presne to hľadá `fingerprint_changed` nižšie).
DENIS to iba hlási; na prepínači sa nič nemení. Neposudzuje sa, kým sa prepínač nesledoval
po dobu obdobia učenia, a neregistrovaná MAC sa neposudzuje nikdy.

### `new_on_port`: nové zariadenie na porte alebo vo VLAN, ktoré sledujete *(potrebuje prepínače čítané cez SNMP)*
Spustí sa len na portoch a VLAN, ktoré ste sa rozhodli sledovať (políčko *Sledovať* na karte portu v *Sieť* → *Sieťové prvky*;
ak sa nič nesleduje, toto pravidlo sa nikdy nespustí). Objaví sa tam MAC, ktorá na tom porte za posledných 30 dní nebola:
základ 55, +20, ak adresa nie je v registri (vytvorí sa pre ňu minimálny záznam, jediné miesto, kde to pravidlo prepínačov robí,
aby malo upozornenie zariadenie, o ktorom je), +10, ak je typ zariadenia neznámy, −20, ak tam bola videná už skôr, pred viac
než 30 dňami, +5, ak sa sem presunula z iného portu do hodiny. Jeho závažnosť je závažnosť *sledovania*: sledovanie
portu je výslovná požiadavka, takže sa nikdy neznižuje pod vaše minimum. Je vyňaté z obdobia učenia prepínačov,
takže port sledovaný skôr, než existuje akákoľvek história, nahlási každú prvú MAC raz. Viac než 10 nových MAC na jednom sledovanom
porte v jednom dopyte (rozbočovač, prístupový bod alebo slučka) je jedno upozornenie. Pridáva sa ku kroku *príchod*
incidentu `hostile_newcomer`, vedľa `new_device`.
*Preskúmajte:* kto alebo čo to je. Ak to nie je očakávané, zaobchádzajte s ním ako s novým zariadením v citlivej časti siete.

### `vlan_change`: zariadenie zmenilo VLAN *(potrebuje prepínače čítané cez SNMP)*
Registrované zariadenie, ktorého VLAN bola stabilná aspoň 7 dní, sa objaví v inej VLAN (potvrdené dvoma dopytmi).
Základ 40, +20, ak je nová VLAN sledovaná, +15 pri stacionárnom alebo kritickom zariadení, −15, ak sa prístupová VLAN samotného portu
zmenila v tom istom dopyte (port bol prekonfigurovaný), −10, ak číslo VLAN pochádza z číslovania tabuľky preposielania prepínača
a nie z potvrdeného mapovania, −25 pri mobilnom zariadení. Jedno upozornenie na zariadenie každých 24 hodín; žiadny vzor
incidentu. Zmena konfigurácie samotného portu sa zaznamená a ukáže na karte portu, sama však upozornenie nevyvolá.
*Typický falošný poplach:* port ste prekonfigurovali zámerne. *Preskúmajte:* konfiguráciu prepínača; zariadenie presunuté
do dôveryhodnejšej (alebo menej dôveryhodnej) VLAN bez toho, aby to niekto plánoval, je chybná konfigurácia alebo prienik.

### `fingerprint_changed`: zariadenie teraz vyzerá ako iný počítač *(netreba nič navyše)*
DENIS si pre každé zariadenie pamätá, čo sa pasívne dozvie o operačnom systéme na troch samostatných základoch: počiatočné
TTL jeho odpovedí ICMP, počiatočné TTL jeho TCP SYN a jeho DHCP vendor class (Windows, Android, Linux, Apple
alebo prvé slovo čohokoľvek iného). Základy sa nikdy neporovnávajú medzi sebou: ICMP 255 a TCP 64 na jednom zariadení
sa nikdy nepočítajú ako zmena. Keď niektorý základ ukáže inú rodinu na zariadení, ktoré je v registri aspoň 7
dní, a rodina, ktorú nahrádza, bola stabilná aspoň 7 dní, je to prevrat: základ 55, +15, ak sa v tej istej dávke preklopil
druhý základ, +20, ak sa adresa do hodiny presunula aj na iný port prepínača (vzor klonovania MAC), −20 pri
virtuálnych počítačoch, hypervízoroch a jednodoskových počítačoch, ktoré sa často preinštalúvajú. Mladšia pamäť sa len nahradí,
potichu. Keď sa upozornenie nedá uložiť, predchádzajúca pamäť sa vráti, takže ďalšie pozorovanie ho vyvolá znova.
Jedno upozornenie na zariadenie každých 24 hodín a pridáva sa ku kroku *príchod* incidentu `hostile_newcomer`:
naklonovaná identita, ktorá potom skúša, je ten istý príbeh ako cudzinec, ktorý skúša. JA3 a zoznam parametrov DHCP sa
zámerne nepoužívajú (príliš premenlivé).
*Typický falošný poplach:* preinštalovaný počítač, dual-boot, zariadenie za iným NAT alebo VPN. *Preskúmajte:*
čo sa na tom zariadení zmenilo a či sa aj presunulo na iný port.

### `inbound_from_public`: pripojila sa verejná adresa *(potrebuje `--flows`)*
Verejná (nie súkromná ani rezervovaná) adresa otvorí TCP spojenie k miestnemu zariadeniu, napríklad cez presmerovanie
portu alebo mapovanie UPnP k solárnemu meniču, kamere či NAS, a zariadenie ho prijme. Zachytávanie sleduje TCP
handshake (SYN zdroja, SYN+ACK zariadenia, ACK zdroja), takže smer je **potvrdený**, nikdy odhadnutý
z čísel portov, a osamelý SYN, spojenie, ktoré router odmietol resetom, UDP a ICMP sa nikdy nepočítajú. Vlastné
volania zariadenia do cloudu výrobcu nie sú prichádzajúce a nikdy neupozorňujú. Zdroje IPv6 sa počítajú pri zapnutom `--ipv6`.

*Čo je normálne:* počas obdobia učenia sa zariadenie naučí porty, na ktorých prijíma spojenia z
internetu. Po ňom dokončené spojenie na porte, ktorý nikdy neobsluhovalo pre internet, upozorní; na naučenom
nie. Pravidlo má na každú lokalitu vlastné hodiny učenia, spustené pri prvom behu, takže aktualizácia neurobí z každého
existujúceho presmerovania portu upozornenie (prvých 24 hodín sa len učí).

*Skóre:* 50 pre zariadenie, ktoré nikdy neobsluhovalo internet (35, keď obsluhuje iné porty), +20 za port vzdialenej správy,
databázy alebo zdieľania súborov, +25 za priemyselný port, +10 / +20 za zdrojovú sieť, ktorá za desať minút dosiahla 5 / 20
zariadení. Použite `--rule-weight inbound_from_public=<weight>` alebo váhu a minimálne skóre na stránke Pravidlá.

*Upozornenie hovorí kto:* zdrojová adresa, krajina z GeoIP z vyrovnávacej pamäte, sieť (ASN) a názov z reverzného DNS, keď ich
už má existujúce obohacovanie adries (inak „neznáme“; kvôli upozorneniu sa nič nevyhľadáva), či je adresa na
vašom zozname hrozieb, cieľové zariadenie, protokol a port (s názvom služby pri známych portoch), prvé a posledné
videnie, pokusy o spojenie a dokončené handshaky, bajty dnu a von a ostatné zariadenia, ktoré tá istá zdrojová sieť
dosiahla (indikátor skenu). Zhrnutie, ktoré je aj textom notifikácie, menuje zdroj a port. V
dialógu upozornenia majú tie isté fakty vlastnú časť **Spojenie z internetu** (jeden blok na zdroj: adresa,
názov, krajina, sieť, zoznam hrozieb, služba a port, pokusy, dokončené handshaky, prvé a posledné videnie, bajty v každom
smere, zariadenia, ktoré dosiahol, plus dôkaz handshaku), nielen surové podrobnosti.

*Kto ho otvoril:* šípky **Preskúmať** v dialógu upozornenia a **Nedávne spojenia** v okne zariadenia (časť Prevádzka; pred 4.8.0 *Posledné ciele*, ktoré teraz hovoria aj [čo každé spojenie bolo](connection-protocols.md)) nesú
štítok **Otvorila**: *toto zariadenie*, *druhá strana* alebo *neznáme*, každý *potvrdené* (videný TCP handshake alebo dekódovaná
požiadavka) alebo *odhadnuté* (z čísel portov), s nápovedou. Adresa, ktorá dokončila handshake do zariadenia, je
*druhá strana (potvrdené)* pre port, na ktorý sa pripojila; každý iný internetový tok hovorí *neznáme*, lebo účtovanie
prevádzky uchováva bajty v každom smere, ale nie to, kto spojenie začal, a jeho šípka ukazuje oboma smermi namiesto von.

*Potlačenie šumu:* zásahy z jednej zdrojovej siete (IPv4 /24, IPv6 /48) sú jedno upozornenie za hodinu cez všetky zariadenia (skener,
ktorý zasiahne 50 zariadení, dá jedno upozornenie s ich zoznamom; ďalšie zásahy sa započítajú do tichých počítadiel ako
`grouped_source`) a jedno upozornenie na zariadenie každých 6 hodín. Zdroj, s ktorým zariadenie už komunikuje, alebo taký, ktorý ste označili cez
**Povoliť tohto poskytovateľa** v dialógu upozornenia, sa uloží potichu (`known_owner`), pokiaľ port nie je rizikový alebo priemyselný.
Núdzový vypínač tichého prúdu, výnimky pravidiel a minimálne skóre pravidla platia ako pri každom pravidle.

*Označenie vecí ako očakávaných:* zdroj cez **Zdroj <vlastník> je očakávaný pre <zariadenie>** vo vlastnej časti upozornenia
(správcovia; je to tá istá akcia ako **Povoliť tohto poskytovateľa** s vlastným kľúčom vlastníka zdroja, `POST /api/owners/allow`,
takže je obmedzená na lokality, ktoré smiete meniť, auditovaná a ponecháva neskoršie kontakty toho vlastníka potichu namiesto ich
umlčania), zdrojovú sieť cez **Povoliť tohto poskytovateľa** (pre toto zariadenie alebo pre všetky zariadenia
profilu ticha); port cez **tcp/<port> na <zariadenie> je očakávaný** vo vlastnej časti upozornenia (správcovia; zaznamená
port ako taký, ktorý zariadenie bežne obsluhuje pre internet, `POST /api/assets/{id}/public-inbound/allow`, a zapíše sa do
auditného záznamu). **Viac → Stlmiť toto pravidlo pre toto zariadenie…** v dialógu upozornenia (pred 4.6.0 sa volalo *Nikdy na to
znovu neupozorňovať*) stále pridá zariadeniu výnimku; končí po čase, ktorý tam zvolíte (90 dní, pokiaľ to
nezmeníte, alebo bez vypršania). Ak chcete jedno
zariadenie posudzovať prísne, bez učenia (upozorní každé dokončené prichádzajúce spojenie, nech počas učenia robilo čokoľvek),
zapnite **Upozorniť na každé spojenie z internetu** v Prehľade okna zariadenia (pridá štítok
`alert-on-inbound`; editori).

*Stav:* ak nápor skenovania naplní limity zachytávania na jedno okno (`flow::MAX_INBOUND_KEYS` zdrojov na okno,
`flow::MAX_INBOUND_TRACK` súčasne sledovaných handshakov), preskočené pakety sa počítajú na stránke Stav
(**Sledovanie spojení z internetu** a informačné upozornenie počas hodiny po zasiahnutí limitu). Toto počíta vlastné
zachytávanie tejto konzoly a od 4.1.0 aj preskočenia, ktoré vzdialený agent nahlási vo vlastných hláseniach (`inbound_dropped`, vynechané, keď je 0, takže
starší hlavný server alebo agent sa nedotkne): druhá karta, **Sledovanie spojení z internetu, vzdialené lokality**, menuje najvyťaženejšie
lokality. **UDP je mimo rozsahu:** pravidlo sleduje len TCP handshaky, takže neexistuje zdroj UDP, ktorý by sa dal označiť ako očakávaný.

*Záleží na tom, kde je zachytávanie:* pravidlo potrebuje stranu LAN routera (zrkadlový port na prepínači LAN alebo
kolektor v LAN), kde je verejná zdrojová adresa ešte viditeľná. Na strane WAN nie je zariadenie vôbec
viditeľné. Za dvojitým NAT alebo reverzným proxy je zdrojom adresa proxy.
*Typický falošný poplach:* cloud výrobcu sa pripája cez presmerovanie portu, ktoré ste otvorili zámerne: označte jeho
sieť ako očakávanú. *Preskúmajte:* presmerovanie portu alebo pravidlo UPnP na routeri a heslá zariadenia.

*Druhý port (4.10.1):* zariadenie sa pre ten istý port ohlási najviac raz za šesť hodín. Port, ktorý ešte žiadne upozornenie nemenovalo, sa aj v tomto
čase raz ohlási, okrem prípadu, keď bola tá istá zdrojová sieť ohlásená v poslednej hodine.

Kým sa hodiny učenia pravidla nedajú prečítať, pravidlo sa neučí ani neposudzuje.

### `inbound_bruteforce`: hádanie hesiel z internetu *(potrebuje `--flows` na linke do internetu)*
Jedna zdrojová sieť (IPv4 /24 alebo IPv6 /48) do desiatich minút dokončí **30 alebo viac TCP handshakov** k jednému
prihlasovaciemu portu alebo portu vzdialenej správy jedného zariadenia: FTP 21, SSH 22, Telnet 23, SMB 445, OpenVPN cez TCP 1194, MS SQL
1433, PPTP 1723, MySQL 3306, RDP 3389, Synology DSM 5000/5001, PostgreSQL 5432, VNC 5900-5903, MikroTik Winbox 8291
a RouterOS API 8728/8729. Je to hádanie hesiel na presmerovaní portu, klasická cesta do malej siete.

*Dôkazy:* tie isté záznamy prichádzajúcich handshakov ako pri `inbound_from_public`: počítajú sa len dokončené handshaky (osamelý SYN,
reset, UDP nikdy). Webové porty (80, 443, 8080) sa neposudzujú: prehliadač otvára veľa krátkych spojení.
*Učenie:* kým sa lokalita učí (obdobie učenia a jedno obdobie učenia po tom, čo toto pravidlo prvýkrát videlo
prichádzajúce handshaky lokality), port a zdrojová sieť, ktoré dosiahnu prah, sa na zariadení naučia (jedna na
zariadenie): zálohovacia alebo monitorovacia úloha, ktorá sa celý deň znovu pripája. Potom sa posudzujú len nenaučené dvojice.
*Vyňaté:* zdroj, ktorého poskytovateľa ste povolili pre profil zariadenia (**Povoliť tohto poskytovateľa**); výnimky a
„Toto je normálne“ platia ako pri každom pravidle.
*Skóre:* 70 (vysoké). *Odstup:* jedno upozornenie na zdrojovú sieť za hodinu v lokalite, s menami ostatných zariadení a portov, ktoré v tom istom okne
zasiahla. Nie je na zozname tých, čo sa nikdy nestlmujú; pri preťažení sa môže pozastaviť. Použite
`--rule-weight inbound_bruteforce=<weight>`.
*Typický falošný poplach:* vzdialená pobočka alebo skript, ktorý sa pri každej požiadavke znovu pripája: povoľte jeho poskytovateľa alebo pridajte
výnimku. *Preskúmajte:* prihlasovací denník zariadenia, či po neúspechoch nenasledoval úspech; presmerovanie portu zrušte, ak ho nikto
nepotrebuje, alebo ho obmedzte na známe adresy a zapnite blokovanie účtu.

### `inbound_then_fetch`: vystavené zariadenie sťahuje odniekiaľ novo *(potrebuje `--flows` na linke do internetu)*
Zariadenie **prijalo spojenie z internetu** (upozornenie `inbound_from_public` alebo `inbound_bruteforce`, ktoré sa
vyvolalo, nebolo stlmené) a **do 60 minút kontaktovalo poskytovateľa, ktorého nikdy nepoužilo** (`new_destination`,
`new_destination_v6`, pokiaľ to nebola len nová adresa poskytovateľa, ktorého pozná), **adresu zo zoznamu hrozieb**
(`threat_list_match`, `anonymizer_contact`) **alebo uvedený názov** (`dns_threat_domain`). Tak sa zneužíva vystavená
služba: útočník sa dostane dnu a zariadenie potom stiahne škodlivý obsah.

Koreluje dve zriedkavé upozornenia: číta upozornenia, ktoré vytvorili iné pravidlá, nikdy samotnú prevádzku. Počíta sa aj sťahovanie posúdené
chvíľu pred prichádzajúcim upozornením toho istého okna (DNS a toky sa posudzujú skôr než prichádzajúce handshaky).
*Učenie:* vlastné žiadne: obe potrebné upozornenia už riadi učenie ich pravidiel. *Skóre:* 80 (vysoké); môže
otvoriť incident sám. *Odstup:* jedno upozornenie na zariadenie za šesť hodín. **Nikdy sa nestlmuje ani nepozastavuje** pri
preťažení (znak napadnutia a je lacné); ani pravidlá, z ktorých sa skladá, sa nikdy nepozastavujú. Použite `--rule-weight inbound_then_fetch=<weight>`.
*Typický falošný poplach:* pripojí sa vzdialený používateľ a v tej istej hodine beží aktualizácia. *Preskúmajte:* prichádzajúce
spojenie a nový cieľ v upozornení; ak sa nedá vysvetliť ani jedno, izolujte zariadenie a zrušte presmerovanie
portu.

### `dhcp_starvation`: vyčerpanie DHCP rozsahu
Jeden skutočný odosielateľ zaplaví sieť správami DHCP DISCOVER/REQUEST, v ktorých si do piatich minút nárokuje aspoň 20 rôznych, takmer určite vymyslených
hardvérových adries klientov — útok typu Yersinia/dhcpstarv a učebnicová prvá
polovica postupu „vyhladuj pravý server, potom odpovedaj ako cudzí“ (prirodzene sa páruje s `rogue_dhcp`). Každá
lokalita sa počíta samostatne (4.11.0). Nepodlieha
učeniu ani výnimke pre bránu. Skóre 85, +1 za každú identitu nad prah. Nárokované (falošné) adresy
sa nikdy nemenia na zariadenia — vyhľadá sa a posúdi len skutočný odosielateľ. Nápor, ktorý skončí za pár sekúnd,
vidno tiež: zachytávanie odovzdá každú rôznu nárokovanú adresu odosielateľa (najviac 32 na odosielateľa za 5 sekúnd).
*Typický falošný poplach:* MAC-NAT Wi-Fi extender, ktorý preposiela DHCP pre svojich niekoľko klientov, do piatich minút prah
20 identít nikdy nedosiahne.

### `new_device_burst`: veľa zariadení naraz
Päť alebo viac nových zariadení do desiatich minút (po období učenia). Skóre 50, +4 za každé ďalšie zariadenie, najviac 80.
Jedno upozornenie za pol hodiny; každé zariadenie má stále vlastný záznam `new_device`. Sedí na sken, záplavu ARP alebo premostenú
sieť, ale aj na stretnutie či dodávku nového vybavenia.

### `threat_list_match`: kontakt so známou škodlivou adresou *(potrebuje `--flows` a zoznam hrozieb)*
```bash
denis run --flows --threat-list /var/lib/denis/bad-ips.txt
```
Kontroluje každú vonkajšiu adresu, ktorú zariadenie kontaktuje, voči zoznamu známych škodlivých IPv4 a IPv6 adries a sietí
(ciele IPv6 sa kontrolujú pri zapnutých tokoch IPv6, `--ipv6`). Dva zdroje, zjednotené — počíta sa zásah v ktoromkoľvek:

* **Váš vlastný súbor**, zadaný cez `--threat-list`: jedna položka na riadok (`203.0.113.9`, `198.51.100.0/24`,
  `2001:db8::9`, `2001:db8:bad::/48`; komentáre `#` sú povolené) — formát bezplatných zoznamov od abuse.ch (Feodo
  Tracker), Spamhaus DROP a podobných. DENIS ho sám
  nikdy nesťahuje: súbor si obnovujte sami (napríklad cronom, zápisom do dočasného názvu a
  premenovaním, aby DENIS nikdy nečítal rozpísaný súbor); DENIS si všimne zmenu a znovu ho načíta a ak je
  nový súbor pokazený, ponechá starý zoznam.
* **Automaticky sťahované zdroje**, v *Nastavenia* → **Dáta** → **Zdroje zoznamov hrozieb**, každý predvolene vypnutý a
  zapína sa nezávisle, každý s vlastným plánom obnovy (denne / týždenne / mesačne):
  * **abuse.ch Feodo Tracker** — adresy riadenia a velenia botnetov.
  * **abuse.ch ThreatFox** — adresy riadenia a velenia malvéru (indikátory `ip:port` za posledných 48 hodín;
    port sa zahodí). Od 4.3 s nimi prichádzajú jeho **doménové indikátory** za posledných 48 hodín (od 4.4 v tej
    istej odpovedi API ThreatFox, `threatfox-api.abuse.ch/api/v1/`, `get_iocs`, pod tým istým prepínačom) a
    zhoduje ich
    [`dns_threat_domain`](#dns_threat_domain-vyhľadaná-známa-škodlivá-doména-potrebuje-pasívne-dns) s názvami,
    ktoré zariadenia vyhľadávajú, každý názov aj s poddoménami. **ThreatFox potrebuje bezplatný Auth-Key abuse.ch** (z
    overovacieho portálu abuse.ch, <https://auth.abuse.ch/>; API dokumentuje abuse.ch na <https://threatfox.abuse.ch/api/>).
    abuse.ch v roku 2026 vypol svoje staré adresy CSV exportu (odpovedajú „410 gone“); DENIS pred 4.4 to ukazuje
    ako neúspešnú obnovu a riešením je DENIS aktualizovať. Od 4.3.0 ho správca zadáva priamo tam, pod riadkom ThreatFox: **Uložiť kľúč**, **Nahradiť kľúč**
    a **Vymazať kľúč**. Ukladá sa zašifrovaný ako každé iné tajomstvo, už sa nezobrazí (konzola aj API hovoria
    len to, či je kľúč nastavený), nedá sa nastaviť API tokenom ani cez kanál MSP a jeho auditný záznam
    (`threat.abusech_key`) hovorí len, že bol nastavený, nahradený alebo vymazaný. Premenná prostredia
    `DENIS_ABUSECH_AUTH_KEY` služby DENIS stále funguje ako záloha, keď v konzole nie je uložený žiadny kľúč (len
    vlastná konzola inštalácie: na serveri s tenantmi si každý tenant zadá vlastný kľúč). Kľúč sa posiela len na
    `threatfox-api.abuse.ch` a `urlhaus-api.abuse.ch` (presne tieto dva názvy) cez HTTPS, ako hlavička `Auth-Key`,
    nikdy pri presmerovaní, a nikdy sa nezaznamenáva, neaudituje ani nezobrazuje.
    Bez kľúča alebo keď ho server odmietne, sa nič nestiahne, predchádzajúce zoznamy ostávajú, Stav hovorí, ktorý z
    tých dvoch prípadov to je (a keď ponechaný zoznam zostarne), zoznam ThreatFox stiahnutý pred viac než 7 dňami sa
    už vôbec nezhoduje, kým neprebehne úspešná obnova (Stav to hovorí), a `dns_threat_domain`
    pokračuje v posudzovaní s ostatnými zoznamami (hostitelia URLhaus, váš vlastný zoznam). Odmietnutá alebo zmenená adresa sa ukáže ako
    neúspešná obnova, nikdy ako prázdny zoznam. *Experimentálne:* požiadavka a odpoveď vo verzii 4.4 sa riadia zverejneným popisom
    API abuse.ch; pred vydaním sa nedali vyskúšať so skutočným kľúčom.
  * **abuse.ch URLhaus** — adresy, ktoré práve ponúkajú sťahovanie malvéru (URL, ktorých hostiteľom je IP adresa); od
    4.3 názvy hostiteľov ostatných URL napájajú `dns_threat_domain` (len ten presný hostiteľ). Od 4.4 pochádza z
    API URLhaus (`urlhaus-api.abuse.ch/v1/urls/recent/`: najnovších 1000 URL za posledné 3 dni, len tie, ktoré abuse.ch
    označuje `online`) a **potrebuje ten istý bezplatný Auth-Key abuse.ch** ako ThreatFox (jeden kľúč pre oba); staré textové
    zoznamy na stiahnutie sú preč („410 gone“). Zoznam je preto kratší než starý zoznam „všetky online URL“. Bez
    kľúča alebo keď je odmietnutý, platia tie isté varovania v Stave a to isté 7-dňové pravidlo ako pri ThreatFox.
  * **Spamhaus DROP** — unesené siete a siete spamerov.
  * **Spamhaus ASN-DROP** — celé autonómne systémy prevádzkované zločincami alebo pre nich. Zoznam menuje čísla AS, nie
    adresy, takže ho DENIS premieňa na siete databázou GeoIP ASN, ktorú už používa na obohacovanie IP (*Nastavenia*
    → **Obohacovanie IP**), offline — nič sa nevyhľadáva online. Bez nainštalovanej databázy ASN tento zdroj
    nemožno stiahnuť (obnova to povie); siete sú také aktuálne ako starší z oboch stiahnutých súborov.
  * **Zoznam výstupných uzlov Tor Project** — aktuálne výstupné uzly Tor. Nie malvér: zásah znamená, že zariadenie komunikovalo s výstupným uzlom
    Tor, čo väčšina sietí berie ako otázku politiky. **Od 4.3 je zásah len v tomto zozname
    [`anonymizer_contact`](#anonymizer_contact-kontaktovaný-výstupný-uzol-tor-potrebuje---flows-a-zoznam-výstupných-uzlov-tor)
    (50, stredné), už nie `threat_list_match`** (85, vysoké, nikdy potichu); adresa, ktorá je aj na inom zozname,
    ostáva `threat_list_match`.

  Doménový indikátor sa kontroluje pri stiahnutí: musí to byť platný názov DNS aspoň s dvoma štítkami, nie
  adresa, nie verejná prípona (`co.uk`, `duckdns.org`, `github.io`, ...: zhodovali by sa s každým názvom pod nimi) a
  nie zdieľaná platforma, na ktorej môže hostiť súbor ktokoľvek (`raw.githubusercontent.com`, `docs.google.com`,
  `cdn.discordapp.com`, ...: URLhaus ich uvádza, lebo tam kedysi ležal jeden súbor malvéru). Na zdroj sa uchováva najviac
  50 000 doménových indikátorov; uložený zoznam hovorí, koľko sa odmietlo alebo prekročilo limit.

  Každý zásah menuje zoznam, ktorý ho označil, najšpecifickejší prvý (váš vlastný súbor, potom zoznamy abuse.ch, potom
  Spamhaus, potom Tor). **Aktualizovať teraz** stiahne
  jeden ihneď; poskytovateľ, počet položiek a čas posledného stiahnutia sa zobrazujú naživo. Odpoveď, ktorá sa neparsuje ako
  skutočný zoznam (captive portál, pokazené stiahnutie), sa odmietne a predchádzajúce stiahnutie, ak nejaké je, ostáva v platnosti —
  presne ako pri pokazenom miestnom súbore.

Zapnutie sťahovaného zdroja môže pokrytie len pridať: zjednocuje sa s vaším vlastným súborom, nikdy ho nenahrádza,
a zdroj, ktorý znova vypnete, sa prestane používať okamžite, aj keď jeho posledné stiahnutie je stále v pamäti. Zariadenie
kontaktujúce uvedenú adresu dostane skóre 85 (+10, ak odoslalo ≥100 kB), od prvého dňa (bez obdobia učenia), raz na
zariadenie a adresu za šesť hodín. Zásah len v zozname výstupných uzlov Tor je od 4.3 `anonymizer_contact` (nižšie);
váha, minimálne skóre a výnimky, ktoré ste uložili pre `threat_list_match`, platia naďalej pre každý iný zásah. Prevádzka sa vidí len vtedy, keď prechádza rozhraním, na ktorom DENIS počúva (pozri
[Koncepty](concepts.md#viditeľnosť-čo-sa-dá-vidieť-odkiaľ)).

**Ako sa zoznam zhodoval (4.5.0).** Zásah hovorí, ktorú z troch vecí zoznam menoval, vo svojom zhrnutí, prvom dôvode a
`raw_details.match_kind`:

| Druh zhody | Kedy | Čo znamená |
|---|---|---|
| `exact` | zoznam menuje túto adresu (holú adresu, `/32` alebo `/128`; zoznam zložený len z jednotlivých adries sa vždy počíta ako presný, aj tam, kde sa zlúčili susediace adresy) | dnešný význam: zoznam hovorí, že tento server je infraštruktúra malvéru, botnetu alebo skenera |
| `range` | adresa leží v sieti, ktorú zoznam menuje ako celok (Spamhaus DROP, sieť vo vašom vlastnom súbore) | reputácia tej siete; samotná adresa menovaná nie je |
| `asn` | Spamhaus ASN-DROP: adresa patrí do autonómneho systému, ktorý zoznam menuje; upozornenie uvádza číslo AS a jeho sieť, keď ich databáza ASN pozná | reputácia celého sieťového operátora, **nie dôkaz o tejto adrese ani o tomto zariadení** |

Skóre (85, +10 pri 100 kB a viac), šesťhodinový odstup, závažnosť a „nikdy potichu“ sú pri všetkých troch rovnaké.
Mení sa znenie: zásah `exact` ponecháva dnešnú radu (zistite, čo spojenie urobilo; ak to nič nevysvetlí,
izolujte zariadenie a zmeňte jeho prihlasovacie údaje); zásah `range` alebo `asn` hovorí, čo skontrolovať najprv (čo zariadenie robilo,
o aký názov išlo, či cieľ poznáte) a izolovať zariadenie alebo meniť prihlasovacie údaje len vtedy, ak ďalšie
dôkazy ukazujú na malvér. „Ak sa bude ignorovať“ pri zásahu na úrovni ASN už netvrdí, že zariadenie je pravdepodobne napadnuté. Incident
zložený len zo zásahov na úrovni ASN má **strednú** istotu namiesto vysokej (jeho skóre sa nemení). Posúdeniu AI sa povie
druh zhody a pri zásahu range alebo ASN, aby zariadenie len podľa neho neoznačovala za napadnuté. Zmiešaný zoznam (jedna adresa
vnútri siete, ktorú tiež uvádza) hlási sieť: presnosť sa nikdy netvrdí tam, kde ju zostavený zoznam nedokáže ukázať.

**Dôkazy o spojeniach (4.5.0).** Upozornenie nesie snímku okna tokov, ktoré ho vyvolalo (`raw_details.connection`):
zariadenie a jeho adresu, vzdialenú adresu, servisný port a protokol, odoslané a prijaté bajty, celkový počet paketov,
okno a senzor, zoznam, druh zhody a položku a názvy, ktoré k adrese patria, každý so štítkom
zdroja: *Observed TLS SNI* a *Observed HTTP Host* (len so zapnutým zachytávaním názvov na danom kolektore) a
*DNS correlated (inferred)* (len so zapnutým pasívnym DNS; uchováva sa viacero kandidátov a upozornenie hovorí, že je to nejednoznačné; názov
z DNS nikdy neznamená, že zariadenie navštívilo tú stránku). Čo táto verzia nezaznamenáva (zdrojový port, pakety podľa
smeru, prvý a posledný paket v okne, či sa dokončil TCP handshake, rozhranie zachytávania, TTL DNS,
reťazec CNAME), je tak uvedené a konzola hovorí, že ktorý program spojenie vytvoril, sa zo siete zistiť nedá.
Snímka žije tak dlho ako upozornenie. Pozri [Zoznamy hrozieb](threat-lists.md#dôkazy-o-spojeniach-450).

*Spamhaus ASN-DROP, jasnejší text (4.8.0).* Keď zoznam menuje celý autonómny systém, upozornenie to hovorí vlastným
textom: ktoré zariadenie kontaktovalo ktorú adresu (protokol, port, odoslané a prijaté bajty v okne), že táto adresa
nie je uvedená sama, ale leží v autonómnom systéme (číslo a, keď ho pozná obohacovanie IP, názov), ktorý zoznam
menuje ako celok, a čo ďalej robiť. Riadky dôkazov dopĺňajú, koľko okien zachytávania dávky kontakt obsahuje (ďalší
kontakt do 6 hodín nové upozornenie nevyvolá), a ďalší krok; dôkazy o spojení ukazujú čas. Skóre,
závažnosť a okamih vyvolania upozornenia sú rovnaké ako predtým.

### `dns_threat_domain`: vyhľadaná známa škodlivá doména *(potrebuje pasívne DNS)*
Zariadenie vyhľadá názov, ktorý zdroj hrozieb uvádza ako infraštruktúru malvéru (doménové indikátory abuse.ch ThreatFox,
hostitelia URL malvéru z URLhaus, pozri vyššie), alebo názov z **vášho vlastného zoznamu domén**. Malvér nachádza svoj riadiaci server
podľa názvu, takže názov sa zhoduje aj vtedy, keď sa adresa za ním zmení. Kontroluje sa názov v otázke a posledný cieľ CNAME
každej odpovede pasívneho DNS, cez IPv4 aj IPv6.

*Váš vlastný zoznam domén:* na stránke Pravidlá, v podrobnostiach tohto pravidla (správcovia): jeden názov na riadok, každý sa zhoduje
so všetkým pod ním (`evil.example` sa zhoduje aj s `cdn.evil.example`; úvodné `*.` sa prijíma a znamená to
isté). Najviac 5 000 názvov. Zoznam sa pri ukladaní kontroluje ako celok: položka, ktorá nie je platný názov DNS
aspoň s dvoma štítkami, adresa alebo verejná prípona ako `co.uk` sa odmietne s dôvodom a neuloží sa nič.
Váš zoznam môže zámerne menovať zdieľanú platformu (politika, napríklad stránka na vkladanie textov). Je súčasťou exportu pravidiel.

*Zhoda:* presné názvy a nadradené názvy len na hraniciach štítkov (`notevil.example` sa nikdy nezhoduje s `evil.example`), z
množín zostavených pri stiahnutí zdroja alebo uložení vášho zoznamu; žiadne regulárne výrazy.

Kľúč sa zadáva v konzole, v *Nastavenia → Dáta → Zdroje zoznamov hrozieb*; políčko neukazuje žiadny kľúč, kým ho neuložíte:

![Políčko pre kľúč abuse.ch bez kľúča](../../docs/img/settings-abusech.png)

*Učenie:* žiadne. Podobne ako `threat_list_match` posudzuje od prvého vyhľadania, aj počas obdobia učenia: zoznamy
sú spravované a zariadenie nakazené pred inštaláciou DENIS sa nesmie naučiť ako normálne. Obdobie učenia
reštartované ručne ho drží pod prahom upozornenia ako každé pravidlo.

*Skóre:* 80 (vysoké); o 20 menej, keď zariadenie prekladá názvy pre iné zariadenia (miestny DNS server alebo preposielač:
zariadenie, ktoré sa pýtalo, je za ním). *Odstup:* raz na zariadenie a uvedenú položku za šesť hodín. **Nikdy sa nestlmuje ani
nepozastavuje**, ako `threat_list_match`: „Toto je normálne“ ho skryť nemôže. Použite `--rule-weight dns_threat_domain=<weight>`.
*Incident:* upozornenie s vysokou závažnosťou samo otvorí incident (4.10.1), ako meno zo zoznamu, ktorý ste pridali; upozornenie
lokálneho DNS servera má nižšie skóre a neotvorí žiadny.

*Typický falošný poplach:* zdroj uvádza hostiteľa, ktorého používate zámerne (napadnutá, ale legitímna stránka): nahláste to
vydavateľovi (ďalšie stiahnutie ho odstráni), pridajte výnimku pravidla pre zariadenia, ktoré ho používajú, vypnite ten zdroj alebo
znížte váhu pravidla. Zoznam povolení pre domény neexistuje a nedá sa označiť ako normálne. *Preskúmajte:* zariadenie menované v upozornení a čo na ňom beží;
upozornenie uvádza každý zhodný názov, zoznam, či prišiel cez CNAME, a adresy, ktoré odpovedali.

### `threat_list_domain`: vyhľadaný alebo kontaktovaný názov z vášho zoznamu hrozieb *(potrebuje pasívne DNS alebo zachytávanie názvov serverov a zoznam s názvami)*
Zariadenie vyhľadá alebo sa podľa názvu pripojí k názvu, ktorý obsahuje niektorý z vašich [zoznamov hrozieb](threat-lists.md). **Nové vo 4.5, vypnuté, kým ho nezapnete.**
Kontroluje sa názov v otázke a posledný cieľ CNAME každej odpovede pasívneho DNS, cez IPv4 aj IPv6; tá istá zhoda
posudzuje názov servera TLS (SNI) spojenia a hostiteľa obyčajnej požiadavky HTTP, keď správca na kolektore zapol
*Názvy serverov a webové adresy* (`--capture-names` na agente; len IPv4, nič sa neukladá, pozri
[Zoznamy hrozieb](threat-lists.md#čítanie-názvov-serverov-a-webových-adries-voliteľné)), a upozornenie hovorí, ktorý z troch videlo
(*vyhľadanie DNS*, *názov servera TLS*, *hostiteľ a cesta obyčajnej požiadavky HTTP*). Encrypted Client Hello, QUIC, DoH a DoT názvy skrývajú.

*Zhoda:* na hraniciach štítkov (`notevil.example` sa nikdy nezhoduje s `evil.example`), voči indexu vašich zapnutých zoznamov.
Položka zapísaná `evil.example` sa zhoduje len s týmto názvom, pokiaľ jej zoznam nezaškrtne „holá doména pokrýva aj to pod ňou“; `*.evil.example` a
`.evil.example` sa zhodujú s názvom a všetkým pod ním. Na veľkosti písmen nezáleží, medzinárodné názvy sa porovnávajú v Punycode,
jeden štítok a verejná prípona sa nikdy neuvádzajú. **CNAME na uvedený názov sa počíta**: vyhľadanie nevinného názvu, na ktorý sa
odpovedá cez `edge.bad.example`, upozorní a upozornenie hovorí, že prišlo cez CNAME, a menuje cieľ. Vyhráva najšpecifickejšia
položka; pri rovnakom názve zoznam, ktorý bol vytvorený skôr.

*Upozornenie* menuje zoznam („na vašom zozname Acme ISAC“), zhodnú položku (a či sa zhodovala so samotným názvom alebo nadradeným
„a nižšie“), zariadenie, vyhľadávaný názov, čo odpovedalo (adresy), resolver a čas. `raw_details` má rovnaký
tvar ako pri `dns_threat_domain` (`summary`, `reasons`, `mac`, `client_ip`, `listed`, `listed_all`, `source`, `names[]`) plus `list`
(`id`, `name`, `action`), `seen_as` a `response`.

*Nápoveda* (odhad): tok nesie len adresy, takže tok sám zhodu názvu nikdy nevyvolá. DENIS si pre každé
zariadenie krátko pamätá adresy, ktorými mu bolo odpovedané (desať minút: pasívne DNS nezaznamenáva vlastnú životnosť
odpovede, takže sa predpokladá päť minút plus päť rezervy; najviac 128 adries na zariadenie a 50 000 spolu). Keď sa zhoduje
uvedený názov, upozornenie pridá so štítkom ***odhad***, koľko *iných* názvov dostalo to isté zariadenie s tou istou adresou:
zdieľaná adresa (sieť na doručovanie obsahu) je slabý znak a blokovanie podľa adresy by mohlo zasiahnuť aj tieto názvy. Nápoveda nikdy nevyvolá
upozornenie ani sama nepripraví blokovanie. Pri vypnutom pasívnom DNS nápoveda nie je a tok sám nikdy nie je zhoda názvu.
Spojenie na odpovedanú adresu sa poznačí a nahlási ako „a potom sa pripojilo“ v upozornení `threat_list_address` pre
tú adresu a v upozornení o názve, keď to už ukázalo skoršie okno; uložené upozornenie sa dodatočne nemení.

*Učenie:* žiadne, od prvého vyhľadania, aj počas obdobia učenia. *Skóre:* skóre zoznamu (predvolene 80, vysoké); o 20 menej pri
vyhľadaní cez zariadenie, ktoré prekladá názvy pre iných. *Odstup:* raz na zariadenie a uvedenú položku za šesť hodín. **Nikdy potichu a
nikdy nepozastavené.** Použite `--rule-weight threat_list_domain=<weight>`.

*Akcia zoznamu* (`alert`, `prepare_block`, `auto_block`, nastavenie zoznamu) sa ukladá so zoznamom. Toto pravidlo vytvorí
upozornenie; pri ostatných dvoch zaradí aj pripravené blokovanie (obmedzené na 50, jedno na zoznam a položku), ktoré sa stane návrhom v
*Čaká na vaše schválenie* (blokovanie názvu na vybavení, ktoré vie blokovať podľa názvu, inak adresy, na ktoré sa prekladá, so štítkom
„iba adresy, môžu sa zmeniť“; pozri Zoznamy hrozieb, „Čo robí blokovanie zo zoznamu“). Upozornenie v `response` hovorí, či cesta
existuje (`offered`). Automatické blokovanie je experimentálne a predvolene vypnuté.

*Typický falošný poplach:* položka, ktorá je pre vás nesprávna, alebo názov, ktorý používate zámerne (zdieľaná služba). Odstráňte ho zo zoznamu, povedzte
to vydavateľovi, pridajte výnimku pravidla pre dotknuté zariadenia alebo znížte váhu. *Preskúmajte:* zariadenie a čo na ňom beží;
upozornenie uvádza každý zhodný názov, zoznam, či prišiel cez CNAME, a adresy, ktoré odpovedali. Zoznamy sú na
inštaláciu (na zákazníka na serveri s viacerými tenantmi): názov zo zoznamu jedného zákazníka sa nikdy neposudzuje pre iného.

### `threat_list_url`: cez obyčajné HTTP vyžiadaná webová adresa z vášho zoznamu hrozieb
Zariadenie v obyčajnom HTTP požiada o webovú adresu, ktorú obsahuje niektorý z vašich zoznamov: hostiteľ a predpona cesty (`http://bad.example/malware`
sa zhoduje aj s `/malware/x.exe`, nie s `/malwarex`), alebo cesta s dopytom, ktorá sa zhoduje len s presne tým dopytom. **Nové vo 4.5, vypnuté, kým
ho nezapnete.** Požiadavka sa normalizuje tak ako položky (hostiteľ malými písmenami, predvolený port, fragment a meno používateľa sa vypustia, cesta
sa normalizuje) a vyhráva najdlhšia uvedená predpona.

**Cesty HTTPS sú neviditeľné.** Senzor nevidí cestu požiadavky HTTPS, takže toto pravidlo ju nikdy nedokáže zhodovať; položka `https`
v zozname sa nezhoduje s ničím (pokiaľ zoznam nezaškrtne „adresa HTTPS sa počíta ako jej hostiteľ“, čo z nej urobí položku názvu pre
`threat_list_domain`) a zoznam ukazuje, koľko takých položiek obsahuje. Vidí sa len prvá požiadavka obyčajného spojenia HTTP.
Upozornenie ponecháva uvedenú položku, nikdy navštívenú adresu (navštívená adresa môže obsahovať osobné údaje).

Toto pravidlo potrebuje zachytávanie obyčajných požiadaviek HTTP: *Nastavenia -> Zachytávanie -> Sieťové rozhranie -> Rozšírené -> Názvy serverov a webové adresy* (predvolene
vypnuté; `--capture-names` na agente). Číta sa len hostiteľ a cesta prvej požiadavky spojenia na porte 80, 8000,
8008, 8080, 8081 alebo 8888; **reťazec dopytu sa odreže už pri čítaní požiadavky** (token v URL sa nikdy neuchováva), pokiaľ
správca nezaškrtne aj jeho uchovanie v pamäti na zhodu, a okrem hlavičky `Host` sa nečíta žiadna hlavička. Nič sa neukladá. So
zhodou, dôkazmi a odstupom sa delí s `threat_list_domain`. *Skóre:* skóre zoznamu (predvolene 80).
*Odstup:* raz na zariadenie a položku za šesť hodín. **Nikdy potichu a nikdy nepozastavené.**

### `threat_list_address`: kontaktovaná adresa z vášho zoznamu hrozieb *(potrebuje `--flows` a zoznam s adresami)*
Zariadenie kontaktuje adresu alebo sieť, ktorú obsahuje niektorý z vašich zoznamov (adresu, sieť v zápise CIDR, IPv4 alebo IPv6;
IPv6 adresa mapujúca IPv4 a adresa NAT64 sa počítajú ako IPv4 adresa, ktorú nesú). **Nové vo 4.5, vypnuté, kým ho nezapnete.** Je to
dvojča [`threat_list_match`](#threat_list_match-kontakt-so-známou-škodlivou-adresou-potrebuje---flows-a-zoznam-hrozieb) pre zoznamy, ktoré
pridáte: `threat_list_match` naďalej posudzuje zoznamy produktu a súbor `--threat-list` a nemení sa.

Upozornenie menuje zoznam, **uvedenú položku** (uložený rozsah: rozsahy, ktoré sa dotýkajú, sa pri zostavení zoznamu zlúčia, takže sieť
sa môže ukázať ako širšia zlúčená), adresu, port, protokol a bajty; keď pasívne DNS tú adresu pre zariadenie nedávno
vyhľadalo, upozornenie má `names` ako ostatné upozornenia o tokoch, a keď zariadeniu bolo tou adresou odpovedané
na uvedený názov, pridá nápovedu so štítkom ***odhad***: „toto zariadenie sa pýtalo na *názov* (zoznam *L*) a potom sa pripojilo na
*adresu*; tú adresu dostalo pre *n* ďalších názvov“. *Skóre:* skóre zoznamu (predvolene 80), +10, keď zariadenie v jednom okne poslalo 100 kB
alebo viac. Bez učenia. *Odstup:* raz na zariadenie a uvedenú položku za šesť hodín. **Nikdy potichu a nikdy nepozastavené.**

### `remote_access_tool`: nástroj vzdialeného prístupu použitý prvýkrát *(potrebuje pasívne DNS alebo `--flows`)*
Zariadenie prvýkrát použije službu vzdialeného prístupu: AnyDesk, TeamViewer, ConnectWise ScreenConnect, Splashtop,
RustDesk, Atera, LogMeIn, GoTo Assist, BeyondTrust (Bomgar), NinjaOne, Kaseya VSA, Zoho Assist, RemotePC, Supremo,
NetSupport Manager, Ammyy Admin, UltraViewer, Remote Utilities, Action1, MeshCentral (verejný server), Chrome Remote
Desktop, Parsec, DWService, Pulseway, AeroAdmin a (od 4.10) VNC. Podvodníci prehovárajú používateľov, aby si ich nainštalovali, a
skupiny ransomvéru si cez ne nechávajú cestu späť dovnútra.

*Dôkazy:* názvy, ktoré vyhľadáva (pasívne DNS: `anydesk.com` a čokoľvek pod ním), alebo vlastný protokolový
port služby na verejnú adresu (TeamViewer tcp/udp 5938, AnyDesk tcp/6568, relay ScreenConnectu tcp/8041, RustDesk
tcp/21115-21117 a udp/21116, NetSupport tcp/5405, Remote Utilities tcp/5650, VNC tcp/5900), alebo (4.10) obsah
prvých paketov spojenia na verejnú adresu, **na ktoromkoľvek porte**: VNC (RFB banner servera, RFC 6143:
zdokumentované), TeamViewer (len na jeho porte 5938), RustDesk a HTTP transport NetSupportu (tieto tri: najlepší odhad,
zostavené z verejných popisov a ešte neoverené na skutočnej prevádzke). VNC nemá v katalógu názov: servery VNC sa
dosahujú podľa adresy. Služby, ktoré používajú len HTTPS, vidno iba podľa názvu. Zariadenie, ktoré prekladá názvy pre iné, sa podľa názvu neposudzuje (vyhľadávania patria jeho klientom).
Katalóg sa dodáva s DENIS a kontroluje sa s každým vydaním; nič sa preň nesťahuje.

*Na čom upozornenie stojí (4.10.0):* hovorí to každé upozornenie, v zhrnutí, prvom dôvode a každom riadku dôkazov, a v
poli `basis` (s `tool_basis` pre každý nástroj a `recognition`, jedna položka na nástroj): `name` (zariadenie vyhľadalo názov
nástroja: „rozpoznané podľa názvu“), `content` (prvé pakety spojenia sú protokol nástroja:
„rozpoznané podľa obsahu“; VNC), `content_best_guess` (prvé pakety sa zhodujú s podpisom typu najlepší odhad: TeamViewer,
RustDesk alebo NetSupport, formulované ako „rozpoznané podľa obsahu, najlepší odhad“ a bodované a učené ako odhad podľa portu, kým skutočné
zachytenie podpis nepotvrdí), alebo `port` (len číslo portu: **odhad podľa portu**). Odhad podľa portu hovorí „odhad podľa portu, obsah nevidený“ a prečo sa obsah
nevidel (rozpoznávanie vypnuté alebo pozastavené, spojenie začalo skôr, než ho DENIS videl, alebo sa neprečítal žiadny paket s
obsahom); keď sa prvé pakety prečítali a nezodpovedajú žiadnemu protokolu, ktorý DENIS pozná, hovorí to namiesto toho („odhad podľa portu: obsah
nezodpovedá žiadnemu protokolu, ktorý DENIS pozná“). Už netvrdí, že zariadenie nástroj „použilo“, ani kto spojenie otvoril (port
môže byť vlastný port zariadenia, server VNC dosiahnutý z internetu): jeho zhrnutie znie „*zariadenie* malo prevádzku na udp/5938
s internetom, čo je port, ktorý používa TeamViewer (odhad podľa portu, obsah nevidený)“. Keď DENIS prečítal prvé pakety toho
spojenia a sú to **iný protokol** (QUIC, TLS, SSH ...), port nič nepovedal a **žiadne upozornenie sa nevyvolá** a
nič sa nenaučí. Na porte VNC 5900 platí to isté, keď DENIS videl začiatok spojenia, prečítal jeho prvé pakety a
nenašiel RFB banner (server VNC hovorí vždy prvý). Na porte nástroja, ktorého podpis je najlepší odhad
(TeamViewer 5938, RustDesk 21115 až 21117, NetSupport 5405), sa **upozornenie nevyvolá ani vtedy, keď sa prečítali prvé pakety
a nie sú nástrojom**, na TCP aj UDP rovnako: DENIS nevyvolá upozornenie na TeamViewer, kým TeamViewer nerozpozná (rozhodnutie
majiteľa vo 4.10.0). Cena, povedaná priamo: podpis TeamViewera je najlepší odhad (zostavený z verejných popisov,
jedno verejné zachytenie súhlasí), takže skutočný TeamViewer, ktorého prvé pakety vyzerajú inak, sa **nezachytí**, kým zachytenie v
laboratóriu podpis nepotvrdí alebo neopraví; to isté platí pre RustDesk a NetSupport. Odhad podľa portu ostáva, keď sa neprečítal
žiadny obsah. „Žiadna zhoda“ sa počíta len vtedy, keď program, ktorý pakety čítal, podpis obsahuje: agent starší než
4.10.0 podpisy 4.10.0 neobsahuje, takže jeho „žiadna zhoda“ na týchto portoch (a na porte VNC) je odhad podľa portu, nikdy
zahodené upozornenie; **kvôli kontrolám obsahu nových protokolov aktualizujte agentov**. AnyDesk prevádzkuje TLS na vlastných portoch
(dokumentácia výrobcu): TLS tam je stále odhad podľa portu, formulovaný „obsah je TLS, ako používa AnyDesk; TLS nástroj
nemenuje“, a jeho položka `recognition` nesie `protocol` `tls` (s `basis` `port`). *Čo iný protokol môže
a nemôže povedať:* DENIS číta prvé pakety spojení medzi tými istými dvoma adresami na tom istom porte
spolu, takže „iný protokol“ (alebo „nie je to nástroj“) odstraňuje odhad podľa portu len vtedy, keď záznam obsahuje **jedno** spojenie.
Dve spojenia sa rozlišujú podľa portu klienta, alebo keď je rovnaký, podľa TCP handshaku (4.10.1).
Keď malo zariadenie v 10-sekundovom okne viac spojení na tú adresu a port, alebo záznam pochádza od
agenta, ktorý to nehovorí (starší než 4.10.0), upozornenie sa vyvolá ako odhad podľa portu, ako pred 4.10.0, a formuluje sa „odhad podľa
portu: možno sa neprečítalo každé spojenie“ (`partly_read` `true` v položke `recognition`). Brána NetSupportu hovorí HTTP na
5405 (najlepší odhad); požiadavka, ktorej User-Agent leží za prvými 64 bajtmi, ostáva obyčajné HTTP, čo je odhad podľa portu
formulovaný „obsah je HTTP, ako používa NetSupport Manager; HTTP nástroj nemenuje“ (`protocol` `http` v položke).
Rozpoznanie podľa obsahu hovorí, čo boli prvé pakety, nie kto je na druhom konci; a žiadne upozornenie neznamená žiadny vzdialený prístup (nástroj
vnútri TLS na porte 443 vidno len podľa názvu).

*Povolené nástroje:* na stránke Pravidlá, v podrobnostiach tohto pravidla (správcovia), zaškrtnite nástroje, ktoré vaša organizácia
používa: ich použitie sa nikdy nehlási, v žiadnej lokalite. Súčasť exportu pravidiel. Zoznam nástrojov tam hovorí pri každom, ako
ho DENIS vidí (4.10: `recognised_by`, ľubovoľné z `content`, `name` a `port`) a pri nástroji s podpisom obsahu,
ako istý ten podpis je (`content_evidence`: zdokumentované alebo najlepší odhad).

*Učenie:* každé zariadenie sa učí nástroje, ktoré používa. Kým je lokalita v období učenia a ešte prvé
obdobie učenia po tom, čo toto pravidlo prvýkrát videlo pasívne DNS lokality (pre názvy) alebo toky (pre porty), sa každé použitie
naučí bez upozornenia, takže aktualizácia alebo zapnutie pasívneho DNS nenahlási každý existujúci nástroj helpdesku.
Potom sa prvé použitie nástroja zariadením nahlási raz a naučí. Odhad podľa portu sa učí oddelene (4.10.0):
prvé použitie nespotrebuje, takže neskoršie použitie toho istého nástroja videné podľa názvu (alebo obsahu) sa ešte raz nahlási, s
plným skóre a „predtým videné ako odhad podľa portu“ v prvom dôvode. Nástroj naučený podľa názvu sa potom už nikdy nehlási ako
odhad podľa portu. Vaše povolené nástroje platia pre každý základ.

*Skóre:* 45 (nízke) pre pracovnú stanicu, telefón alebo iné zariadenie; 70 (vysoké) pre server, NAS, priemyselné zariadenie alebo zariadenie,
ktoré ste umiestnili na úroveň Purdue 3 alebo nižšiu. Odhad podľa portu má namiesto toho 30 (nízke) a 55 (stredné) a nikdy nie je sám osebe
vysoký: s bodmi za inžiniersku pracovnú stanicu alebo váhou pravidla nad 1 sa drží na 69. *Odstup:* jedno upozornenie na zariadenie za hodinu; nástroj prvýkrát videný počas tej hodiny
sa nenaučí a nahlási sa po uplynutí hodiny. Nie je na zozname tých, čo sa nikdy nestlmujú. Použite
`--rule-weight remote_access_tool=<weight>`.

Upozornenie, ktorého druhá strana je na rizikovom porte (VNC, tcp/5900), sa nikdy nestíši: nedá sa označiť ako normálne a
skoršie označenie „Toto je normálne“ pre tento cieľ sa naň nevzťahuje. Ak vaša organizácia nástroj používa, radšej ho
povoľte.

*Typický falošný poplach:* vlastný nástroj vášho helpdesku na novom notebooku: povoľte nástroj. *Preskúmajte:* spýtajte sa používateľa
zariadenia; ak ho nikto neinštaloval, odstráňte ho a ukončite jeho relácie.

### `dns_nxdomain_burst`: nápor neúspešných náhodných vyhľadávaní *(potrebuje pasívne DNS)*
Zariadenie dostane do desiatich minút neúspešné odpovede pre **50 alebo viac rôznych domén, ktoré vyzerajú náhodne**: malvér s
algoritmom generovania domén (DGA) skúša názov za názvom, kým niektorý neodpovie.

*Čo sa počíta:* len vyhľadávania, ktoré zlyhali a nevrátili adresu. Registrovateľný štítok domény (`kq3hd8fjs` v
`a.kq3hd8fjs.com`, štítok naľavo od `co.uk` a podobných) musí vyzerať strojovo vytvorený: 8 až 63 písmen a číslic, bez
spojovníka, vysoká entropia znakov (aspoň 0,8 x log2 jeho dĺžky, obmedzené na 3,2 bitu) a málo samohlások (najviac
30 % písmen) alebo písmená zmiešané aspoň s dvoma číslicami. Každá registrovateľná doména sa počíta raz, takže jeden antivírus alebo
telemetrická služba, ktorá sa pod vlastnou doménou pýta na názvy podobné hašom, je jedna doména; vyhľadanie s pripojenou príponou
(`wpad.corp.example.com`) sa posudzuje podľa `example`. Jednotlivé štítky (náhodné intranetové sondy Chrome), `.arpa`, `.local`
a ďalšie len miestne prípony sa nikdy neposudzujú, ani zariadenie, ktoré prekladá názvy pre iné.
*Učenie:* kým sa lokalita učí, každé zariadenie sa učí svoj vlastný vrchol; potom je jeho prah dvojnásobok tohto vrcholu, keď
je to viac než 50 (najviac 56; zariadenie, ktorého naučený vrchol je 56 alebo viac, sa neposudzuje). *Skóre:* 55 (stredné). *Odstup:* jedno upozornenie na zariadenie za šesť hodín. Nie je na zozname tých, čo sa nikdy
nestlmujú; pri preťažení sa môže pozastaviť. Použite `--rule-weight dns_nxdomain_burst=<weight>`.
*Typický falošný poplach:* bezpečnostný produkt, ktorý overuje reputáciu cez DNS pod mnohými doménami, alebo DNS server,
ktorý zlyháva: neúspešný dopyt hovorí, že sa nevrátila žiadna adresa, nie že meno neexistuje. *Preskúmajte:*
príklady v upozornení a čo na zariadení beží.

### `mining_pool`: ťažba kryptomien *(potrebuje pasívne DNS alebo `--flows` pre porty)*
Zariadenie **vyhľadá známy ťažobný pool** alebo stránku na stiahnutie ťažiaceho programu (2Miners, Nanopool, F2Pool, Ethermine, SupportXMR,
MoneroOcean, NiceHash, unMineable, MineXMR, HeroMiners a asi tridsať ďalších, každý aj s poddoménami; zoznam
sa dodáva s DENIS a kontroluje sa s každým vydaním, nič sa preň nesťahuje), alebo **hovorí ťažobným protokolom Stratum**
na TCP 3333, 14433 alebo 14444 s poskytovateľom, ktorého nikdy nepoužilo (4444 sa delí s priveľa inými vecami). Cryptojacking
na serveroch, NAS a kancelárskych počítačoch zvyčajne nasleduje po prieniku.

*Názvy:* názov v otázke alebo posledný CNAME, zhodovaný na hraniciach štítkov; posudzuje sa od prvého vyhľadania, aj počas
obdobia učenia (zariadenie, ktoré ťažilo pred inštaláciou DENIS, sa nesmie naučiť ako normálne). Zariadenie, ktoré prekladá
názvy pre iné, sa podľa názvu neposudzuje. Skóre 70 (vysoké).
*Porty:* posudzujú sa, keď tieto pravidlá videli toky lokality počas jedného obdobia učenia; poskytovateľ, ktorého zariadenie
už používa, sa nehlási. Skóre 55 (stredné): port je slabší dôkaz než názov.
*Odstup:* jedno upozornenie na zariadenie za šesť hodín. Nie je na zozname tých, čo sa nikdy nestlmujú; pri preťažení sa môže pozastaviť. Použite
`--rule-weight mining_pool=<weight>`. *Typický falošný poplach:* ťažíte zámerne: označte to pre to zariadenie ako normálne.
*Preskúmajte:* proces, ktorý spojenie vytvoril, a ako sa tam dostal.

### `vpn_tunnel_start`: nový VPN tunel do internetu *(potrebuje `--flows`)*
Zariadenie **prvýkrát** otvorí VPN tunel na verejnú adresu: WireGuard (UDP 51820), OpenVPN (UDP alebo TCP
1194), IPsec (IKE UDP 500, NAT-T UDP 4500, ESP), L2TP (UDP 1701) alebo PPTP (TCP 1723, GRE). Prevádzka vnútri tunela je
pred DENIS aj vaším firewallom skrytá. Tok zaznamenáva nižší z dvoch portov, s jedným pravidlom pre tunelové porty:
tunelový port sa počíta len ako port **vzdialenej strany**. Vlastný zdrojový port zariadenia, ktorý je náhodou 1194 (kamery a iné
drobné zariadenia odosielajú z náhodných nízkych portov), nie je tunel, a ani služba, ktorú zariadenie hostí na tunelovom porte. Takže
WireGuard sa vidí, keď je port vzdialenej strany 51820 alebo ho používajú obe strany, už nie vtedy, keď je 51820 len vlastný port zariadenia.
Keď sú oba porty medzi 1024 a 32767, za servisný port sa berie port vzdialenej strany, pokiaľ TCP
handshake neukáže, že počúvajúcou stranou je zariadenie: SYN od vzdialenej strany alebo SYN+ACK zariadenia. Port, na ktorom zariadenie
odpovedalo na SYN, ostáva jeho servisným portom aj pre neskoršie pakety, takže klient za carrier-grade NAT, ktorý dosiahne RDP
na 3389 zo zdrojového portu 20417, vytvorí jeden tok na 3389, nie jeden na každý zdrojový port (overené testami). UDP nemá
handshake: služba UDP, ktorú zariadenie hostí na 1024..32767, dosiahnutá z klientskeho portu pod 32768, sa stále zaznamená na
porte klienta, a rovnako TCP spojenie, ktorého handshake DENIS nevidel, na porte, na ktorom zariadenie nevidel
odpovedať (vlastný tunelový port zariadenia sa nikdy neberie). GRE a ESP sa rozpoznávajú **podľa čísla IP protokolu**,
ktoré určuje druh. WireGuard, OpenVPN a IKE (IPsec) a od 4.10.0 aj L2TP (požiadavka riadiaceho spojenia) a
PPTP (požiadavka alebo odpoveď riadiaceho spojenia) sa rozpoznávajú **podľa obsahu** prvých paketov, na ktoromkoľvek porte
(4.10.0: záznam toku nesie protokol, ktorý DENIS rozpoznal, pozri [protokoly spojení](connection-protocols.md));
tunel WireGuard na UDP 443 je tunel. Zásah podľa obsahu má skóre 55 / 70 ako tunel podľa čísla IP protokolu. Jedno slabé
miesto, povedané priamo: dátová správa WireGuardu (typ 4) sa rozpoznáva podľa štyroch bajtov a pravidla o dĺžke (zdokumentované, od
4.8.0), takže iný protokol, ktorého pakety začínajú `04 00 00 00` s dĺžkou, ktorá je násobkom 16, by sa považoval za
WireGuard na ktoromkoľvek porte a vyvolal by toto upozornenie s 55 / 70 (nemerané na skutočnej prevádzke; žiadne z verejných zachytení
v korpuse to nerobí). Každý iný zásah je **len
podľa portu**, teda odhad podľa portu. Zhrnutie upozornenia, prvý dôvod a každý riadok dôkazov hovoria pri každom druhu, ktorý z nich to je
(„WireGuard (by content)“, „WireGuard (by port, content not seen)“, „IPsec (by IP protocol number)“; zásah podľa portu, ktorého
prvé pakety sa prečítali a nezodpovedajú žiadnemu protokolu, ktorý DENIS pozná, hovorí „by port, the content matches no protocol DENIS knows“),
a pole
`tunnel_basis` to uvádza pre každý tunel (`content`, `protocol_number` alebo `port`), s `basis` (najsilnejší), `content_seen`
a `recognition` (jedna položka na druh; `protocol_why` hovorí, prečo sa obsah nevidel) vedľa. Druh videný dvoma spôsobmi
v jednom okne sa na všetkých troch miestach menuje tým silnejším (obsah, potom číslo protokolu, potom port), vrátane
riadku dôkazov; dôkazy majú jeden riadok na druh, v pevnom poradí, takže rovnaká prevádzka dá zakaždým rovnaký text. Keď DENIS prečítal prvé pakety na tunelovom porte a tie hovoria, že to nie je ten tunel, **upozornenie sa nevyvolá** a
nič sa nenaučí: iný protokol rozpoznaný na akomkoľvek tunelovom porte, prvé pakety, ktoré nezodpovedajú ničomu na porte
WireGuardu (každý paket štandardného WireGuardu je rozpoznateľný), na UDP 1701 protokolu L2TP (4.10.1: na jeho porte sa rozpozná každá
správa L2TP verzie 2 a verzie 3 cez UDP, aj uprostred tunela), alebo na TCP 1194 OpenVPN či TCP 1723 PPTP po videnom
handshaku. Platí to, keď záznam obsahuje jedno spojenie (jeden port klienta a od 4.10.1 ani druhé spojenie z neho otvorené); pri viacerých v tom istom okne, alebo z agenta, ktorý
to nehovorí, ostáva upozornenie ako odhad podľa portu, formulovaný „by port, perhaps not every connection was read“ (`partly_read`). Len štandardný WireGuard: variant, ktorý zapisuje do troch rezervovaných bajtov za typom (najlepší odhad:
Cloudflare WARP to robí) alebo používa iné dĺžky handshaku, sa nezhoduje, takže na UDP 51820 nevyvolá nič; DENIS takýto
variant nedokáže odlíšiť od inej prevádzky. Správne vytvorená správa DNS sa nikdy nepovažuje za tunel, nech má akékoľvek ID transakcie (4.10.1;
predtým mohol bežný dopyt náhodou vyvolať „OpenVPN (podľa obsahu)“); skutočný handshake OpenVPN alebo WireGuardu na porte 53 ním stále je. Dátový prúd OpenVPN na UDP 1194 a
ESP vnútri UDP 4500 rozpoznať nemožno, takže tam „žiadna zhoda“ ostáva odhadom podľa portu. „Žiadna zhoda“ sa počíta len vtedy, keď
program, ktorý pakety čítal, podpis obsahuje: agent starší než 4.10.0 nemá podpis L2TP ani PPTP (agent 4.10.0 pozná len prvú správu L2TP), takže jeho
„žiadna zhoda“ na 1723 alebo 1701 je odhad podľa portu (aktualizujte agentov). Druh videný len podľa portu
má skóre 40 namiesto 55 (od 4.10.0 každý druh; predtým len OpenVPN).

*Učenie:* každé zariadenie sa učí druhy tunelov, ktoré používa: potichu, kým sa lokalita učí, a ešte jedno obdobie učenia
po tom, čo tieto pravidlá prvýkrát videli toky lokality. Potom sa prvé použitie druhu zariadením nahlási raz a
naučí. Odhad podľa portu sa učí oddelene (4.10.0): neskoršie použitie druhu videné podľa obsahu alebo čísla protokolu sa ešte raz
nahlási, s „earlier seen as a port guess“ v prvom dôvode. *Skóre:* 55 (stredné), 40 (nízke), keď je každý nový
druh upozornenia odhad podľa portu; +15 (70, vysoké; 55, stredné, pri odhade podľa portu) pre server, NAS, IoT prístroj, priemyselné zariadenie alebo zariadenie, ktoré ste umiestnili na
úroveň Purdue 3 alebo nižšiu. Týchto 15 navyše vychádza z toho, čo DENIS o zariadení vie, keď sa posudzuje okno s novým tunelom:
zariadenie videné prvýkrát, ktorého typ ešte nie je známy, má 55 a DENIS sa typ nového zariadenia často dozvie
o chvíľu po jeho prvých rámcoch. Keď sa typ stane známym po vyvolaní upozornenia (do 24 hodín,
bez ohľadu na odstup), **závažnosť toho upozornenia sa zvýši** na takú, aká by bola so známym typom od začiatku:
raz, nikdy sa neznižuje, len kým je upozornenie otvorené (nepotvrdené), s pridaným riadkom dôvodu „+15 it is a server, IoT or
industrial device ...“ a záznamom „raised“ v histórii upozornenia (aktér `system`; zariadenie menuje podľa
interného ID, nie podľa hardvérovej adresy; overené testami v rámci procesu). Každý čitateľ, ktorý berie upozornenia z DENIS, tieto záznamy tiež sleduje (4.9.0; overené testami v rámci procesu):
kanál, ktorého minimálne skóre (alebo *iba dôležité*) upozornenie pri 55 vynechalo, ho dostane raz pri 70, kanálu, ktorý
upozornenie už poslal, sa to znova nehovorí, a kópie pre OpenObserve, SIEM/syslog a MSP dostanú jeden aktualizačný záznam
s novou závažnosťou a skóre (pozri [upozorňovanie](alerting.md) a [export](export.md)). Zvýšená závažnosť je aj v
konzole, API a histórii upozornenia. Čakajúce upozornenia sa držia v pamäti, takže reštart počas tých 24 hodín ich zabudne. Zariadenie s
profilom ticha **osobné** (telefóny otvárajú IPsec pre volania cez Wi-Fi) sa namiesto toho zaznamená do tichého prúdu. Obmedzenie
(zdokumentované, vo 4.9.0 nezmenené): keď je skóre bez tých 15 navyše pod minimálnym skóre, nič sa
nezaznamená, druh sa aj tak naučí a na typ nič nečaká, takže neskôr zistený typ
upozornenie neprinesie. S predvolenými hodnotami sa to nestáva (55, alebo 40 pri odhade podľa portu, voči minimu 30); stáva sa to pri
zníženej váhe alebo zvýšenom minime, napríklad pri váhe 0,5 (28 bez typu voči 35 s typom) alebo minime medzi 55 a
70.
*Odstup:* jedno upozornenie na zariadenie za hodinu; druh prvýkrát videný počas tej hodiny sa nahlási
po nej. Nie je na zozname tých, čo sa nikdy nestlmujú; pri preťažení sa môže pozastaviť. Použite `--rule-weight vpn_tunnel_start=<weight>`.
*Typický falošný poplach:* notebook s novou firemnou VPN. *Preskúmajte:* spýtajte sa, kto sa o zariadenie stará; program
alebo konfiguráciu, ktorá tunel otvorila, odstráňte, ak to nikto neurobil zámerne.

### `anonymizer_contact`: kontaktovaný výstupný uzol Tor *(potrebuje `--flows` a zoznam výstupných uzlov Tor)*
Zariadenie komunikuje s adresou zo **zoznamu výstupných uzlov Tor Project** (*Nastavenia* → **Dáta** → **Zdroje zoznamov
hrozieb**). Tor je otázka politiky, nie dôkaz malvéru: niekto môže obchádzať webový filter alebo softvér
môže skrývať, kam komunikuje. **Do 4.3 boli tieto zásahy upozorneniami `threat_list_match` (85, vysoké, nikdy potichu).**

*Skóre:* 50 (stredné), +10, ak zariadenie v jednom okne poslalo 100 kB alebo viac; posudzuje sa od prvého dňa, ako zoznam
hrozieb. Adresa, ktorá je aj na inom zozname, ostáva `threat_list_match`. *Odstup:* jedno upozornenie na zariadenie za šesť
hodín s menom najviac piatich uzlov (klient Tor aj verejná služba navštevovaná cez Tor sa dotýkajú mnohých). Nie je na
zozname tých, čo sa nikdy nestlmujú; pri preťažení sa môže pozastaviť. Použite `--rule-weight anonymizer_contact=<weight>` (`1.7` vráti
pôvodných 85).
*Aktualizácia:* kým tomuto pravidlu nedáte vlastnú váhu, minimálne skóre alebo výnimku, platia preň tie, ktoré ste uložili
pre `threat_list_match`, takže inštalácia, ktorá zásahy Tor stíšila alebo vyňala zariadenie, si to ponechá.
*Typický falošný poplach:* zariadenie prevádzkujúce verejnú službu, ktorú navštevujú používatelia Tor. *Preskúmajte:* či je Tor
na zariadení povolený; ak nie, odstráňte ho a zablokujte Tor na firewalle.

### `admin_spread`: správcovské relácie sa šíria na veľa zariadení *(potrebuje účtovanie východ-západ alebo zrkadlový port)*
Jedno zariadenie otvorí za jeden deň relácie vzdialenej správy (SSH, Telnet, RDP, VNC, WinRM, ADB a SMB) k mnohým rôznym zariadeniam,
viac než kedykoľvek predtým. `lan_scan` posudzuje dve minúty; prevádzkovatelia ransomvéru a vlny v štýle PsExec sa pohybujú
dosť pomaly, aby pod ním prekĺzli, a počas dňa sú viditeľné. Rovnaký dôkaz handshaku ako pri `iot_initiates_admin` (len
spojenia, ktorých otvárača zachytávanie dokázalo); IPv4 aj IPv6.

*Kedy sa spustí:* denný počet (deň podľa UTC) **rôznych zariadení na iných protokoloch než SMB dosiahne 5**, alebo **10 so započítaním
SMB** (zdieľanie súborov je pre klientov bežné; vlna cez SMB sa rýchlo dotkne mnohých zariadení), **a** je o viac než štvrtinu
nad najväčším počtom za predchádzajúcich 13 dní (zariadenie, ktoré vždy spravuje 20 ďalších, potrebuje viac než 25).
*Učenie:* denné počty sa zaznamenávajú potichu, kým sa lokalita učí, a ešte jedno obdobie učenia po tom, čo tieto pravidlá
prvýkrát videli z lokality dáta východ-západ, a potom vždy; predtým sa nič neposudzuje. Deň, v ktorom sa pravidlo spustilo, sa zaznamená
ako každý iný: zajtra je rovnaké správanie nový normál. Ukladajú sa len dni, ktoré dosiahli 5 (jeden bajt na deň, 14
dní, v základnom profile zariadenia); protistrany dňa sa držia len v pamäti (najviac 160 na zariadenie, 4 000 zariadení).
*Limit:* zariadenie, ktoré spravovalo 128 alebo viac iných v niektorý z predchádzajúcich 13 dní, sa neposudzuje, lebo
množina dňa skončí skôr, než sa dosiahne o štvrtinu viac (pred 4.10.1 to začínalo pri 32).
*Skóre:* 60 (stredné); +10 pri 20 a viac zariadeniach; o 20 menej pre server, hypervízor, NAS, diskové pole alebo virtuálny počítač
alebo zariadenie so štítkom `admin-workstation`, `monitoring` alebo `backup` (nástroje na nasadzovanie, zálohovanie a monitorovanie to robia
zo svojej povahy). *Odstup:* jedno upozornenie na zariadenie za 24 hodín. Nie je na zozname tých, čo sa nikdy nestlmujú; pri preťažení sa môže pozastaviť. Použite
`--rule-weight admin_spread=<weight>`. *Typický falošný poplach:* nasadzovanie softvéru z pracovnej stanice. *Preskúmajte:*
spýtajte sa, kto zariadenie používa; ak to nikto nevie vysvetliť, izolujte ho a skontrolujte zariadenia, ktoré dosiahlo (menované v upozornení).

### `new_admin_listener`: zariadenie začne ponúkať vzdialenú správu *(potrebuje účtovanie východ-západ alebo zrkadlový port)*
Kamera, tlačiareň, televízor, prístroj inteligentnej domácnosti alebo priemyselné terénne zariadenie (PLC, RTU, pohon, snímač, bezpečnostný alebo budovový regulátor, robot a podobné)
začne **obsluhovať** SSH, Telnet, SMB, RDP, VNC, WinRM alebo ADB pre iné zariadenia: zadné vrátka alebo vzdialený prístup, ktorý niekto
zapol. Zariadenie muselo odpovedať dátami na spojení, ktorého otvárača dokázal handshake, takže spojenie na
zatvorený port, ktoré vyvolalo iba reset, sa nikdy nepočíta. Telefóny a tablety (aplikácie správcu súborov zdieľajú súbory) a počítače,
servery a NAS (obsluhovanie je ich práca) sa neposudzujú. IPv4 aj IPv6.

*Učenie:* protokoly, ktoré zariadenie obsluhuje, sa učia (po jednom bite, v jeho základnom profile) potichu, kým sa lokalita učí, a
ešte jedno obdobie učenia po tom, čo boli prvýkrát videné dáta východ-západ; potom sa prvé pozorovanie protokolu nahlási
a naučí (pri stratenom upozornení sa vráti späť). *Skóre:* 55 (stredné); +10 pri priemyselnom terénnom zariadení; +10 za Telnet
(heslá v otvorenom texte). *Odstup:* jedno upozornenie na zariadenie za 24 hodín, zaraďuje sa pod zariadenie, ktoré obsluhuje. Nie je na
zozname tých, čo sa nikdy nestlmujú; pri preťažení sa môže pozastaviť. Použite `--rule-weight new_admin_listener=<weight>`. *Typický falošný
poplach:* tlačiareň, ktorej skenovanie do priečinka alebo webovú správu niekto zámerne zapol. *Preskúmajte:* kto spojenie otvoril
(menovaný v upozornení) a či sa nezmenili nastavenia alebo firmvér zariadenia.

### `daily_upload_new_owner`: veľké denné nahratie k novému poskytovateľovi *(potrebuje `--flows`)*
Zariadenie, ktoré nie je server, pošle za deň **500 MB alebo viac** poskytovateľovi (vlastníkovi adresy: jeho autonómny
systém, inak doména, inak sieť), ktorého predtým nepoužilo. Päťminútový `volume_anomaly` nikdy nevidí údaje, ktoré
odtekajú v malých oknách; súčet všetkých za deň áno. Poskytovateľ je ten, ktorého prechod tokov už
preložil (nevyhľadáva sa dvakrát). IPv4 aj IPv6.

*Ktorí poskytovatelia:* verejný, ktorého si zariadenie ešte neustálilo (prvý kontakt pred menej než šiestimi hodinami, alebo nepoužitý 30
dní, a nepovolený pre profil zariadenia ani cez *Povoliť tohto poskytovateľa*). Denný súčet začína prvým oknom s aspoň
8 kB smerom k takému poskytovateľovi a beží 24 hodín; počíta ďalej, aj keď sa poskytovateľ medzitým ustáli. Zariadenie
ešte vo vlastnom období učenia sa neposudzuje. *Ktoré zariadenia:* všetky okrem serverov, hypervízorov, úložísk, NAS,
sieťovej infraštruktúry (router, firewall, prístupový bod, VPN brána a podobne), hostiteľa DENIS a predvolenej brány.
*Skóre:* 60 (stredné); +10 pri 2 GB a viac; +10 pri IoT alebo priemyselnom zariadení; o 10 menej pri zariadení s osobným
profilom ticha. *Odstup:* jedno upozornenie na zariadenie a poskytovateľa za 24 hodín. Denné súčty sú v pamäti (najviac 20 000
dvojíc (zariadenie, poskytovateľ); reštart zabudne doterajší deň). Nie je na zozname tých, čo sa nikdy nestlmujú; pri preťažení sa môže pozastaviť.
Použite `--rule-weight daily_upload_new_owner=<weight>`. *Typický falošný poplach:* nová cloudová záloha alebo synchronizácia; *Povoliť
tohto poskytovateľa* pri upozornení to vyrieši. *Preskúmajte:* spýtajte sa používateľa zariadenia; nájdite program, ktorý to robí.

### `gateway_changed`: zmenila sa predvolená brána *(netreba nič navyše)*
Hardvérová adresa predvolenej brány sa zmenila, natrvalo a bez sporu. `arp_conflict` a hodinové podržanie
v inventári zabránia spooferovi vziať adresu brány, kým pravý router žije; router, ktorý je **preč
viac než hodinu**, adresu odovzdá potichu, a rovnako útočník, ktorý to vyčkal alebo router najprv vyhodil zo siete.
Do 4.3 to nikomu nič nepovedalo.

*Dôkazy a čo sa vynecháva:* inventár vyvolá signál `gateway_changed`, keď nespochybnený nárok na adresu brány
vezme príznak brány zariadeniu, ktoré ho malo, pričom predchádzajúci držiteľ bol videný za posledných 14 dní
a mlčí viac než hodinu. Nič sa nehlási, keď je niektorá hardvérová adresa adresou virtuálneho routera (VRRP,
HSRP, GLBP), keď niektoré zo zariadení nie je v registri alebo sú na rôznych lokalitách, alebo keď DHCP klientom hovorí používať
úplne inú adresu routera (adresa, cez ktorú kolektor smeruje, potom nemusí byť bránou siete). Príznak
sa presúva tak ako vždy; toto len hovorí, že sa to stalo. *Skóre:* 65 (stredné); +10, keď ponuky DHCP uvádzajú túto adresu ako
router (aspoň 3 ponuky); +10, keď nové zariadenie nie je sieťové zariadenie; o 15 menej pri rovnakej predpone výrobcu
ako starej (výmena za rovnaký model). *Odstup:* jedno upozornenie na nové zariadenie za 7 dní, zaraďuje sa pod nové
zariadenie. **Nikdy sa nestlmuje ani nepozastavuje.** Použite `--rule-weight gateway_changed=<weight>`. *IPv6:* toto je predvolená brána
IPv4; IPv6 router pokrýva `rogue_ra` (nový router) a konflikt adries IPv6 (vyzývateľ jeho
adresy). *Typický falošný poplach:* vymenili ste
router. *Preskúmajte:* nájdite port prepínača alebo prístupový bod nového zariadenia; odpojte ho, ak nie je váš.

### `rogue_dhcpv6`: nový DHCPv6 server *(voliteľné `--ipv6`)*
DHCPv6 dvojča `rogue_dhcp`, pre útok **mitm6**: zariadenie odpovedá na požiadavky DHCPv6 (Advertise alebo Reply z UDP portu 547)
a každému počítaču s Windows dá DNS server útočníka, potom prihlásenia preposiela. Zariadenie, ktoré počas obdobia učenia nebolo
DHCPv6 serverom, to začne robiť. *Učenie:* servery videné, kým sa lokalita učí, sú tie normálne, ukladajú sa
pre lokalitu (`dhcpv6_servers`) a pamätajú sa cez reštarty; nový neskôr sa nahlási raz a naučí (pri stratenom
upozornení sa vráti späť). Najlepšie je to v lokalite, ktorá nemá vôbec žiadny DHCPv6 server: nahlási sa prvý, ktorý sa objaví.
Z paketu sa číta len to, že sa odosielateľ správa ako server; nič, čo hovorí o klientovi, sa nikdy neučí (falošná
odpoveď by podstrčila adresu obeti). *Skóre:* 75 (vysoké); o 30 menej pre predvolenú bránu (router nanovo
zapínajúci DHCPv6). **Nikdy sa nestlmuje ani nepozastavuje.** Použite `--rule-weight rogue_dhcpv6=<weight>`. *Preskúmajte:* MAC
a port prepínača v upozornení; blokujte odpovede DHCPv6 z portov, ktoré server mať nesmú (DHCPv6 guard na spravovaných
prepínačoch), alebo vypnite IPv6 na počítačoch, ktoré ho nepotrebujú.

### `lifecycle_device_seen`: stratené, ukradnuté alebo vyradené zariadenie je v sieti *(netreba nič navyše)*
Zariadenie, ktoré ste v registri označili ako **stratené**, **ukradnuté** alebo **vyradené** (stav v paneli zariadenia), sa v sieti objaví.
Do 4.3 to bolo len *zistenie* (`lost_device_online`, `retired_device_online`, nájdené, keď niekto otvoril
stránku); ukradnutý notebook pripájajúci sa na Wi-Fi je chvíľa, keď treba konať, takže teraz je to upozornenie. Zistenia ostávajú: uvádzajú
stav, kým sa nevyrieši. *Dôkazy:* register a prítomnosť, prevádzka netreba. Detektor drží malú množinu
označených zariadení (znova zostavovanú z registra najviac raz za minútu: úprava sa prejaví do minúty) a pri svojom 5-sekundovom
takte sa pozrie na tie z nich, o ktorých záznam registra hovorí, že boli zapísané (zariadenie, ktoré inventár zapísal, lebo
bolo videné), a ihneď na zariadenie, ktoré bolo práve označené. Zariadenie je **videné**, keď je jeho čas posledného videnia do 15
minút a neskorší než posledný pohľad do registra pred tým, ako ste ho označili, takže zariadenie označené hneď po odchode sa
nahlási, keď sa vráti; úprava označeného zariadenia v konzole nie je videnie. Zlúčené rozhranie sa posudzuje podľa stavu
zariadenia, ku ktorému patrí: upozornenie sa zaradí pod rozhranie, ktoré bolo videné, a hovorí to. *Učenie:* žiadne, posudzuje sa od prvej minúty. *Skóre:* 70 (vysoké) pri stratených a ukradnutých,
45 pri vyradených. *Odstup:* jedno upozornenie na zariadenie za 24 hodín (stratené, ukradnuté) alebo 7 dní (vyradené), s vlastníkom a
umiestnením z registra. Stratené alebo ukradnuté zariadenie **nikdy nie je potichu** a pravidlo sa **nikdy nepozastavuje**; upozornenie na
vyradené zariadenie možno stíšiť alebo nechať potichu ako každé iné. Použite `--rule-weight lifecycle_device_seen=<weight>`.
*Preskúmajte:* pri stratenom alebo ukradnutom zistite, kde je pripojené, zablokujte ho na prepínači alebo prístupovom bode a zmeňte
heslá a kľúče, ktoré obsahovalo; pri vyradenom ho odpojte a vymažte alebo zmeňte jeho stav.

### `mac_flood`: záplava nových hardvérových adries *(netreba nič navyše)*
*Pridané vo 4.4. Odporúčané: na novej inštalácii zapnuté; na aktualizovanej inštalácii prichádza vypnuté, kým ho nezapnete (stránka Pravidlá, značka „Nové vo 4.4.0“).*

**Čo odhaľuje.** Viac než 200 nových hardvérových (MAC) adries, ktoré sa za minútu objavia na jednom zdroji zachytávania. Nástroj
ako macof to robí, aby zaplnil tabuľku adries prepínača: prepínač potom posiela každý rámec zo všetkých portov a
útočník môže čítať prevádzku, ktorá pre neho nikdy nebola určená. **Čo potrebuje.** Nič okrem samotného zachytávania: inventár
už vytvára zariadenie pre každú novú adresu (najviac 2 000 za minútu). **Čo nerobí.** Nevidí port
prepínača (zachytávanie nevie, na ktorom porte rámec prišiel): počet je na zdroj zachytávania, takže na zrkadlovom porte, ktorý
prenáša celý prepínač, počíta celý prepínač. Menej než 200 za minútu nie je záplava: 150 telefónov, ktoré sa za desať
minút pripoja na Wi-Fi podujatia, toto pravidlo nenahlási (ten príbeh rozpráva `new_device_burst`). Kým sa lokalita učí, mlčí,
takže prvá synchronizácia stoviek zariadení nevyvolá nič, a počítajú sa len zariadenia vytvorené za posledné dve minúty.
*Skóre:* 70 (vysoké). *Odstup:* jedno upozornenie na lokalitu a zdroj zachytávania za hodinu, zaraďuje sa pod zariadenie, ktoré prekročilo
limit; upozornenie hovorí, koľko nových adries sa objavilo. **Nikdy sa nestlmuje ani nepozastavuje**: žiadne rozhodnutie „Toto je normálne“ ani profil ticha ho neskryje a ochrana pred preťažením ho nikdy nepozastaví (vypnúť pravidlo alebo znížiť jeho váhu je stále vaša voľba; laboratórium, ktoré spúšťa naraz stovky virtuálnych počítačov, by to malo urobiť).
Použite `--rule-weight mac_flood=<weight>`. *Typický falošný poplach:* veľká skupina zariadení, ktoré sa pripájajú naraz (zapnuté laboratórium alebo
lokalita, hostiteľ virtuálnych počítačov spúšťajúci stovky hostí). *Preskúmajte:* na prepínači nájdite port s najväčším počtom naučených
adries, odpojte zariadenie za ním a zapnite zabezpečenie portov (limit naučených adries na port).

### `hostname_clone`: dve zariadenia sa hlásia pod jedným názvom *(netreba nič navyše)*
*Pridané vo 4.4. Predvolene neodporúčané (môže upozorniť pri počítači s dvoma sieťovými adaptérmi): na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Nové zariadenie ohlási cez DHCP, DHCPv6 alebo mDNS rovnaký názov hostiteľa ako zariadenie, ktoré už v
sieti je, a obe majú hardvérové adresy od výrobcu (globálne spravované). Tak vyzerá niekto, kto si skopíruje názov počítača, aby sa zaň vydával
(a zachytával spojenia určené súborovému serveru či tlačiarni), alebo počítač, ktorý bol naklonovaný a nepremenovaný.
**Čo potrebuje.** Nič okrem zachytávania: inventár si poznačí názvy, ktoré zariadenia ohlasujú, a zaradí ich, keď sa
názov zariadenia zmení. **Čo nerobí.** Neposudzuje súkromné (randomizované) adresy, virtuálne počítače (rozsah adries
hypervízora alebo typy virtuálny počítač a hypervízor, kde sú klony normálne), sieťové vybavenie (prepínač
používa na každom porte jeden názov), predvolený názov, s ktorým sa dodáva veľa zariadení (`localhost`, `raspberrypi`, `android`, ...), ani
dvojicu zariadení, ktorá existuje viac než tri dni alebo z obdobia učenia: dvojica, ktorú sa sieť naučila, ostáva
naučená aj po reštarte. Názov sa porovnáva podľa prvého štítku, takže `PC-01.corp.example` a `pc-01.local` sú jeden názov.
Zavedené zariadenie muselo byť videné za poslednú hodinu a posledné videnia oboch zariadení musia byť od seba najviac 15 minút (oba nároky sú v rovnakom čase: dva adaptéry použité v oknách, ktoré sa neprekrývali, sa nepočítajú). Nevidí
nároky zariadení, ktorých názov sa po reštarte nikdy nezmení, kým ho znova neohlásia (ďalšie obnovenie prenájmu).
*Skóre:* 45; o 15 viac, keď je zavedené zariadenie server, NAS, tlačiareň alebo má vysokú či kritickú dôležitosť. *Odstup:* jedno
upozornenie na novšie zariadenie a názov za 7 dní, zaraďuje sa pod novšie zariadenie. Nepatrí k tým, čo sa nikdy nestlmujú; poistka ho môže pozastaviť. Použite
`--rule-weight hostname_clone=<weight>`. *Známy falošný poplach:* notebook na doku (kábel) a na Wi-Fi naraz ohlasuje jeden názov z dvoch
hardvérových adries od výrobcu a vyzerá presne ako klon, keď sa druhý adaptér pridal do registra za posledné tri dni:
označte ho „Toto je normálne“. *Preskúmajte:* porovnajte obe hardvérové adresy a
porty prepínačov; spýtajte sa, komu patrí pôvodný názov.

### `rogue_network_device`: nový prepínač, router alebo prístupový bod *(netreba nič navyše; prepínače pridané pre SNMP ukážu port)*
*Pridané vo 4.4. Predvolene neodporúčané (stolné prepínače a prístupové body sú bežné): na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Zariadenie, ktoré ohlasuje schopnosť mosta, routera alebo bezdrôtového prístupového bodu (LLDP alebo CDP), sa objaví tam, kde sa čakalo
koncové zariadenie: niekto zapojil stolný prepínač alebo lacný router alebo prístupový bod, ktorý môže premostiť vašu sieť
do nespravovanej alebo vonkajšej. **Čo potrebuje.** Pri prvom druhu dôkazu nič navyše: samotné zachytávanie tam, kde sú
rámce LLDP a CDP viditeľné (zrkadlový port alebo segment počítača s DENIS). Pri druhom druhu prepínače pridané
na dopytovanie SNMP (Sieť, Sieťové prvky): nový sused LLDP na porte dopytovaného prepínača. **Čo nerobí.** Neposudzuje
prepínač, ktorý tam bol vždy (dôkaz zachytávania platí len pre zariadenie, ktoré sa do registra pridalo po
období učenia a za posledné tri dni), uplink na iný váš prepínač, port smerom ku koreňu spanning tree,
člena link aggregation, trunk ani správcovský port, telefón (zvyčajne je doň zapojený počítač; stolný telefón, ktorý ohlasuje most spolu s telefónom, ako to robia telefóny Cisco a Polycom, je telefón s portom pre PC, nie prepínač, pokiaľ neohlasuje aj schopnosť routera alebo prístupového bodu) ani koncový počítač.
Prepínač sledovaný kratšie než obdobie učenia sa neposudzuje (jeho prvý dopyt vypíše každého suseda). **Vyvolané alebo len
zaznamenané.** Upozornenie sa vyvolá na porte, ktorý ste označili ako **sledovaný** (stránka Prepínače), alebo keď zariadenie ohlasuje schopnosť **routera**;
inak sa uloží so závažnosťou *info* a ukáže sa v denníku udalostí, nie v zozname upozornení. Sused na porte,
ktorý nie je sledovaný, nedostane vlastný záznam v registri: keď v registri nie je, upozornenie sa zaradí pod
vlastné zariadenie prepínača s hardvérovou adresou suseda v ňom a s `filed_under_switch` v podrobnostiach a konzola
z neho neponúka žiadnu akciu (keď v registri nie je ani prepínač, denník to povie). *Skóre:* 55; o 15 viac na
sledovanom porte; o 10 viac za schopnosť routera; o 10 viac, keď sa na tom porte predtým naučili koncové zariadenia. *Odstup:* jedno upozornenie
na zariadenie (zachytávanie) alebo šasi (prepínač) za 7 dní; záznam, ktorý sa nevyvolal, má vlastných 7 dní a
neskoršie upozornenie nezdrží. Nepatrí k tým, čo sa nikdy nestlmujú; poistka ho môže pozastaviť. Použite
`--rule-weight rogue_network_device=<weight>`. *Typický falošný poplach:* schválený stolný prepínač alebo prístupový bod.
*Preskúmajte:* port v upozornení; čo je doň zapojené; odpojte to, ak to nie je vaše.

### `dynamic_dns_first_use`: dynamický DNS názov použitý prvýkrát *(potrebuje pasívne DNS)*
*Pridané vo 4.4. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Server, NAS, hypervízor, virtuálny počítač, priemyselné zariadenie alebo pracovná stanica prvýkrát vyhľadá názov pod
službou dynamického DNS (`my-box.duckdns.org`). Dynamické DNS umožňuje komukoľvek dať meniacej sa adrese bezplatný názov; je to
bežné útočisko riadiacich serverov malvéru a zadných vrátok pre vzdialený prístup a firemný server ho potrebuje zriedka.
**Čo potrebuje.** Pasívne DNS (Nastavenia, Zachytávanie, Sieťové rozhranie, Rozšírené). **Zoznam.** Poskytovatelia pochádzajú zo zoznamu dodávaného s
DENIS (`data/ddns_suffixes.json`: malý verziovaný súbor s `version`, `updated` a `suffixes`; asi 120 známych
poskytovateľov, obnovuje sa s každým vydaním a, len ak to zapnete, automaticky medzi nimi: pozri [Aktualizácia dodávaných zoznamov](#aktualizácia-dodávaných-zoznamov); dôkaz: *najlepší odhad*, nie je úplný). Zhoduje sa názov *pod* uvedenou príponou; vlastná
stránka poskytovateľa nie, a ani vlastné **servisné hostitele** poskytovateľa (4.6.0): kontrola „aká je moja adresa“ a
aktualizačné servery, ktorých sa NAS alebo router pýta ako klient poskytovateľa (`checkip.dyndns.org`, `members.dyndns.org`,
`dynupdate.no-ip.com`, `www.duckdns.org`, `api.dynu.com` a 17 ďalších, kľúč `service_hosts` toho istého súboru, najviac
64; každý je menovaný v dokumentácii samotného poskytovateľa alebo, v zdroji označený *najlepší odhad*, v hojne používanom
aktualizačnom klientovi). Vyhľadanie, ktorého názov v otázke alebo cieľ CNAME je takýto hostiteľ, sa nehlási a neučí; váš vlastný názov pod
poskytovateľom (`my-box.dyndns.org`) stále áno. Zoznam stiahnutý medzi vydaniami nemôže tieto hostitele odstrániť: dodané
ostávajú. Upozornenie sa vyvolá raz na zariadenie: použitie dynamického DNS zariadením sa učí so základným profilom, ktorý sa ukladá
cez reštarty, takže to isté zariadenie, ktoré každú noc vyhľadáva ten istý názov, je jedno upozornenie, nie jedno za noc (overené vo 4.8.0
s 15 nocami a reštartom každú noc). Názvy, ktoré výrobca NAS dáva vlastným zariadeniam (`synology.me`, `myqnapcloud.com`), na
zozname nie sú. **Čo nerobí.** Neposudzuje kamery, tlačiarne, televízory a iné IoT zariadenia, telefóny, počítače so súkromnou
adresou ani zariadenie, ktoré prekladá názvy pre iné (miestny DNS server: jeho vyhľadávania patria klientom). Zariadenie, ktoré použilo
dynamické DNS, kým sa sieť učila (prvých `learning_secs` po tom, čo pasívne DNS prvýkrát dorazilo do DENIS), sa ho naučilo:
prvé použitie potom sa nahlási raz a naučí. To, čo sa zariadenie naučilo, sa ukladá so základným profilom a drží sa cez
reštart (pred 4.6.0 zariadenie, ktorého jediný naučený fakt bolo použitie dynamického DNS, ho stratilo pri každom reštarte a ďalšie použitie
sa nahlásilo znova). V jednom 10-sekundovom okne sa posudzuje najviac 16 zariadení (zariadenie, ktoré taký názov
preloží, to urobí znova do pár minút, takže ostatné nasledujú); zariadenie, ktoré sa neposudzuje pre typ, sa pamätá hodinu,
aby nič nestálo. *Skóre:* 45; o 15 viac na serveri, NAS alebo priemyselnom zariadení.
*Odstup:* jedno upozornenie na zariadenie (prvé použitie je jediné). Nepatrí k tým, čo sa nikdy nestlmujú; poistka ho môže pozastaviť. Použite
`--rule-weight dynamic_dns_first_use=<weight>`. *Typický falošný poplach:* názov pre vzdialený prístup, ktorý niekto nastavil zámerne.
*Preskúmajte:* čo na zariadení sa na názov pýtalo; ak nie je žiaduci, zablokujte ho na vašom DNS serveri.

### `new_domain_for_server`: tiché zariadenie vyhľadá novú doménu *(potrebuje pasívne DNS)*
*Pridané vo 4.4. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Tiché zariadenie (server, NAS, hypervízor, virtuálny počítač, úložný alebo databázový server alebo priemyselné
zariadenie) vyhľadá registrovanú doménu (`vendor.co.uk`, nie `update.vendor.co.uk`), ktorú predtým nevyhľadalo žiadne zariadenie
v lokalite. Takéto zariadenia roky komunikujú s tými istými pár službami; názov, ktorý je nový pre celú lokalitu, je to, ako z DNS vyzerá prvé volanie
malvéru alebo prvý krok prenosu údajov. **Čo potrebuje.** Pasívne DNS. **Ako vie, čo je nové.** DENIS
uchováva ohraničenú množinu (40 000) registrovaných domén, ktoré ktorékoľvek zariadenie vyhľadalo; všetko vyhľadané, kým sa sieť učila,
je v nej. Množina žije v pamäti, takže po reštarte sa kandidát najprv overí voči zaznamenaným názvom pasívneho DNS v
databáze (pár kontrol na okno): doména, ktorú lokalita prekladala predtým, sa nikdy nehlási. **Čo nerobí.** Neposudzuje
zariadenie, ktoré vyhľadalo veľa nových domén, kým sa sieť učila (viac než 24: poštový server, crawler: je „ukecané“
a nikdy sa neposudzuje), zariadenie v registri novšie než obdobie učenia, zariadenie, ktoré prekladá názvy pre iné, len miestne
názvy (`.local`, `.lan`, `.arpa`), názvy dynamického DNS (majú vlastné pravidlo) ani neúspešné vyhľadávania. Prípony krajín ako `co.uk`
a `or.jp` pochádzajú z dodaného zoznamu bežných; pod príponou, ktorá na ňom nie je, a na cloudovej platforme, kde má každý
zákazník meno pod jednou doménou (`amazonaws.com`, `azurewebsites.net`), sa celá prípona ráta ako jedna doména. **Zdroje času (4.6.2).** Zariadenie,
ktoré berie čas z NTP Pool (`pool.ntp.org`, aj zóny výrobcov ako `0.synology.pool.ntp.org`), dostáva znova a znova iný
dobrovoľnícky server a niektoré zariadenia potom vyhľadávajú vlastný názov toho servera (často reverzný názov
poskytovateľa internetu alebo hobby hostiteľa), ktorý je pre lokalitu zakaždým nový. Takýto názov sa neposudzuje, keď zariadenie hovorí NTP
(UDP port 123 je medzi portmi, ktoré sa podľa analýzy prevádzky naučilo používať) a jedna z adries názvu je tá, ktorú
to isté zariadenie dostalo pre názov z poolu za posledných 24 hodín od resolvera, ktorý odpovedá aj iným zariadeniam lokality
(vidno v DNS prevádzke lokality). Ani sa nepridá do množiny známych domén. Samotné názvy z poolu
sa posudzujú ako predtým, zariadenie, ktoré nehovorí NTP, sa posudzuje ako predtým, a rovnako nová doména NTP
zariadenia na adrese, ktorú nedala žiadna odpoveď z poolu. Po reštarte DENIS sa odpovede z poolu zabudnú, kým zariadenie znova
nevyhľadá názov z poolu (*najlepší odhad:* klienti NTP to robia, keď si vyberajú nový server). Zistené na Synology NAS (*overené:*
vyhľadaný názov bol členom NTP Pool). *Skóre:* 45; o 10 viac na priemyselnom
zariadení. *Odstup:* jedno upozornenie na zariadenie za 24 hodín; doména je odvtedy známa. Nepatrí k tým, čo sa nikdy nestlmujú; poistka ho môže
pozastaviť. Použite `--rule-weight new_domain_for_server=<weight>`. *Typický falošný poplach:* na server pribudol softvér od výrobcu alebo
cloudová služba. *Preskúmajte:* čo beží na zariadení, čo sa mohlo pýtať; vyhľadajte si o doméne údaje (kto ju zaregistroval a kedy).

### `upload_to_file_share`: veľké nahratie do služby na zdieľanie súborov *(potrebuje `--flows` a pasívne DNS)*
*Pridané vo 4.4. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Zariadenie pošle za jeden deň 50 MB alebo viac verejnej službe na zdieľanie súborov (Dropbox, WeTransfer, Mega a
ďalšie): spôsob, akým sa údaje vynášajú ručne alebo malvérom. **Čo potrebuje.** Analýzu prevádzky (`--flows`) pre objem a
pasívne DNS pre službu. **Ako nájde službu.** Vlastné DNS odpovede zariadenia menujú adresu (posledné tri názvy,
ktoré mu pre každú adresu boli povedané) a názov sa porovná so zoznamom dodávaným s DENIS (`data/file_share_domains.json`: malý
verziovaný súbor s `version`, `updated` a `domains`; asi 45 služieb, obnovuje sa s každým vydaním a, ak to zapnete, automaticky medzi nimi; dôkaz: *najlepší odhad*, nie je úplný; veľké kancelárske balíky na ňom nie sú). Tok na adresu, ktorú zariadenie nikdy nevyhľadalo, nemá názov
a neposudzuje sa; pre toto spojenie sa neukladá nič nové. **Čo nerobí.** Neposudzuje servery, hypervízory, úložiská,
NAS a sieťové vybavenie, hostiteľa DENIS ani predvolenú bránu, ani zariadenie, ktoré poslalo 50 MB alebo viac za deň do takej
služby, kým sa sieť učila (pravidelný používateľ), ani nič, kým sa lokalita učí. Denný súčet (24 hodín od prvého
záznamu) žije v tej istej ohraničenej tabuľke ako `daily_upload_new_owner`. *Skóre:* 45; o 10 viac pri 500 MB; o 15 viac na IoT alebo
priemyselnom zariadení. *Odstup:* jedno upozornenie na zariadenie a službu za 24 hodín. Nepatrí k tým, čo sa nikdy nestlmujú; poistka ho môže pozastaviť. Použite
`--rule-weight upload_to_file_share=<weight>`. *Typický falošný poplach:* veľký súbor zdieľaný so zákazníkom. *Preskúmajte:* spýtajte sa
používateľa zariadenia, čo zdieľal.

### `inbound_new_country`: správcovský port dosiahnutý z novej krajiny *(potrebuje `--flows` na linke do internetu)*
*Pridané vo 4.4. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Počítač z krajiny, ktorá sa k zariadeniu nepripojila 180 dní (30-dňový zoznam ukazuje obvyklé krajiny), dokončí handshake na prihlasovací
port, port vzdialenej správy alebo VPN port, ktorý zariadenie ponúka internetu (porty z `inbound_bruteforce`): tak vyzerajú ukradnuté prístupové údaje k VPN alebo
vzdialenej ploche použité zo zahraničia. **Odkiaľ je krajina.** Z vyrovnávacej pamäte obohacovania adries, ktorú
konzola už plní; pravidlo ju len číta a **samo nič nevyhľadáva**. Adresa, ktorú pamäť nevie zaradiť (alebo
keď pamäť nie je), sa neposudzuje ani neučí. V jednom okne sa číta najviac 64 rôznych dvojíc (zariadenie, adresa). **Učenie.** Každé
zariadenie si drží najviac 6 krajín s dňom posledného videnia (v základnom profile, takže reštart nič nezabudne); každé videnie obnoví
deň a krajina, ktorá sa 30 dní neobjavila, zo zoznamu vypadne. Za ním je dlhšia pamäť najviac 8 kódov krajín s dňom posledného videnia (180 dní): krajina, ktorá vypadla zo šestice (šum skenerov z mnohých krajín) alebo sa vráti po prestávke, nie je nová, kým je v dlhšej pamäti, a so zariadením, ktorému vypršal zoznam šiestich krajín, sa nezaobchádza ako s novou expozíciou, kým dlhšia pamäť niečo obsahuje. Sieť, ktorej krajina je už známa, nestojí ďalšie čítanie vyrovnávacej pamäte adries, takže známe adresy skenerov nemôžu minúť 64 čítaní, ktoré okno dovoľuje. Krajiny sa učia potichu, kým sa lokalita učí, a vždy pre
zariadenie, ktoré zatiaľ žiadnu krajinu nemá (nová expozícia je vecou `inbound_from_public`). Potom sa prvé videnie
krajiny nahlási a naučí (pri stratenom upozornení sa vráti späť). Porty povolené cez „Povoliť tohto poskytovateľa“ sú vyňaté. *Skóre:*
60. *Odstup:* jedno upozornenie na zariadenie a krajinu za 24 hodín. Nepatrí k tým, čo sa nikdy nestlmujú; poistka ho môže pozastaviť. Použite
`--rule-weight inbound_new_country=<weight>`. *Typický falošný poplach:* kolega na cestách. *Preskúmajte:* kto má službu
používať; denník prihlásení účtu.

### `slow_scan`: pomalé skenovanie vnútornej siete *(potrebuje účtovanie východ-západ alebo zrkadlový port)*
*Pridané vo 4.4. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Jedno zariadenie otvorí TCP spojenia na 50 alebo viac rôznych zariadení v priebehu dňa podľa UTC, hoci za posledných 14 dní
nikdy nedosiahlo viac než 10: pomalá verzia skenu, ktorý `lan_scan` (dve minúty) prehliadne. **Čo potrebuje.** Účtovanie
východ-západ alebo zrkadlový port; počítajú sa len spojenia, ktorých otvárača dokázal TCP handshake. **Ako počíta.** Na zdroj a
deň množinu najviac 64 šestnásťbitových odtlačkov protistrán (presne pod 64, „64 alebo viac“ nad tým), v pamäti, najviac 4 000
zdrojov. Prvý deň, keď zariadenie dosiahne 11 protistrán, sa zapíše do jeho základného profilu (dva bajty); zariadenie s takým dňom medzi predchádzajúcimi
14 je zaneprázdnené zo svojej povahy a neposudzuje sa, takže nástroj na vyhľadávanie, ktorý bežal, kým sa sieť učila, je naučený, a zariadenie, ktoré
skenuje každý deň, sa nahlási raz. **Čo nerobí.** Neposudzuje servery, hypervízory, úložiská, NAS, virtuálne
počítače, sieťové vybavenie, hostiteľa DENIS, predvolenú bránu ani zariadenia so štítkom `admin-workstation`, `monitoring` alebo `backup`
(každé preskočenie sa zaznamená v „prečo neupozornilo“ ako vynechaný typ), a nič, kým sa lokalita učí. *Skóre:* 55; o 10 viac pri
64 a viac zariadeniach; o 10 viac na IoT alebo priemyselnom zariadení. *Odstup:* jedno upozornenie na zariadenie za 24 hodín. Nepatrí k tým, čo sa nikdy nestlmujú;
poistka ho môže pozastaviť. Použite `--rule-weight slow_scan=<weight>`. *Typický falošný poplach:* nový inventarizačný alebo zálohovací nástroj.
*Preskúmajte:* čo na zariadení beží.

### `cleartext_admin_use`: použitý nešifrovaný protokol správy *(potrebuje účtovanie východ-západ alebo zrkadlový port)*
*Pridané vo 4.4. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Zariadenie otvorí reláciu Telnet (23), FTP (21), rlogin/rsh/rexec (512 až 514) alebo VNC (5900 až 5903) k
inému zariadeniu a server odpovie dátami, prvýkrát od naučenia siete. Tieto protokoly posielajú
heslá a údaje nešifrované. Porty nedokážu odlíšiť obyčajné VNC od VNC cez šifrovaný kanál, takže pravidlo hovorí „VNC“ a
nikdy netvrdí, že sa videlo heslo. **Učenie.** Ktorý zo štyroch zariadenie použilo ako klient, sa učí pre každé zariadenie
(po jednom bite, v jeho základnom profile), potichu, kým sa lokalita učí; potom sa prvé použitie protokolu nahlási a naučí
(pri stratenom upozornení sa vráti späť). Spojenie, na ktoré server neodpovedal alebo ktorého klienta handshake nedokázal, nie je
použitie. *Skóre:* 40; o 10 menej, keď je klient server alebo IoT či priemyselné zariadenie alebo je server priemyselný (staré vybavenie
sa spravuje takto: nižšie skóre, nepreskočí sa). *Odstup:* jedno upozornenie na zariadenie a protokol za 24 hodín. Nepatrí k tým, čo sa nikdy nestlmujú;
poistka ho môže pozastaviť. Použite `--rule-weight cleartext_admin_use=<weight>`. *Typický falošný poplach:* staré zariadenie, ktoré vie len
Telnet. *Preskúmajte:* program, ktorý spojenie otvoril; kde sa dá, prejdite na SSH, SFTP alebo šifrované VNC.

### `protocol_on_unusual_port`: známa služba na nezvyčajnom porte *(potrebuje `--flows`)*
*Pridané vo 4.8. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté (značka „Nové vo 4.8.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Tok, ktorého protokol DENIS rozpoznal **podľa obsahu** ako SSH, RDP, SMB, Telnet, FTP, MSSQL, Kerberos,
LDAP alebo NFS, na porte, ktorý nie je obvyklým portom tohto protokolu: SSH na 2222, RDP na 4489, Telnet na 2323. Obvyklé porty sú
registrované (zdokumentované): SSH 22 a 830, RDP 3389, SMB 445 a 139, Telnet 23, FTP 21, MSSQL 1433, Kerberos 88 a 464, LDAP
389 a 3268, NFS 2049. Port je servisný port toku, nižší z jeho dvoch portov alebo port vzdialenej strany, alebo port zariadenia, keď TCP
handshake ukáže, že na ňom zariadenie počúva (pozri `vpn_tunnel_start`), takže spojenie medzi dvoma vysokými portami bez videného
handshaku menuje jeden z nich. NFS na porte pod 1024 sa nikdy neposudzuje: linuxový klient NFS si predvolene viaže rezervovaný
zdrojový port (`resvport`, zdokumentované v nfs(5)), takže ten port je najskôr klientov vlastný, a záznam toku
druhý neuchováva (server NFS na inom rezervovanom porte sa preto nehlási). **Učenie.** Každé zariadenie sa pre každý protokol (po jednom bite, v základnom profile) naučí, že
bolo videné na nezvyčajnom porte: potichu, kým sa lokalita učí, a ešte jedno obdobie učenia po tom, čo tieto pravidlá prvýkrát videli jeho toky.
Potom sa prvé videnie protokolu na nezvyčajnom porte na zariadení nahlási raz a naučí (pri stratenom
upozornení sa vráti späť); pre to zariadenie a protokol sa už znova nehlási, nech je port akýkoľvek. *Skóre:* 35 (nízke); +10, keď je druhý
koniec v internete; +10 na serveri, NAS, priemyselnom zariadení alebo zariadení na úrovni Purdue 3 či nižšej; najviac 55 (stredné).
*Odstup:* jedno upozornenie na zariadenie za hodinu; protokol prvýkrát videný počas tej hodiny sa nahlási po nej. Nepatrí k tým, čo sa nikdy nestlmujú;
poistka ho môže pozastaviť. Použite `--rule-weight protocol_on_unusual_port=<weight>`. Upozornenie menuje zariadenie, protokol, port
a ten obvyklý, druhý koniec, smer ako bajty v každom smere a hovorí „rozpoznané podľa obsahu“. *Typický falošný poplach:* služba,
ktorú správca zámerne presunul, a databázový server s pomenovanou inštanciou (MSSQL si vyberá vlastný port); prvýkrát
je jediné upozornenie. *Preskúmajte:* program na zariadení, ktorý na tom porte počúva alebo sa naň pripája.

### `cleartext_protocol_in_use`: používa sa nešifrovaný protokol *(potrebuje `--flows`)*
*Pridané vo 4.8. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté.*

**Čo odhaľuje.** Tok rozpoznaný **podľa obsahu** ako Telnet, FTP, POP3, IMAP alebo SMTP: relácie, ktoré začínajú v otvorenom texte, takže
meno, heslo alebo poštu môže čítať ktokoľvek na ceste. Je to jedno zistenie na zariadenie, nie jedno upozornenie na tok: DENIS drží
pre zariadenie a protokol malý súčet (počet okien tokov, prvý a posledný čas a príklad adresy a portu,
najviac 20 000 súčtov pre celú lokalitu, najstarší sa zahadzuje prvý) a jedno upozornenie na zariadenie za 24 hodín uvádza každý
nešifrovaný protokol, ktorý zariadenie použilo od posledného upozornenia; súčet potom začína znova. Súčet je v pamäti: po reštarte začína
znova. Počíta sa, kým sa lokalita učí, ale nič sa nevyvolá, kým neskončí obdobie učenia. *Skóre:* 35 (nízke);
+10, keď bola relácia s adresou v internete; o 5 menej na priemyselnom alebo IoT zariadení (staré vybavenie je často obmedzené na
tieto protokoly; nižšie skóre, neskrýva sa); najviac 45. **Samotné SMTP** má skóre 15 (25 s adresou v internete), pod
minimálnym skóre 30 (zmenené vo 4.8.0): pošta medzi servermi na porte 25 a odosielanie na 587 začínajú v otvorenom texte a
bežne sa povyšujú cez STARTTLS, ktoré DENIS nevidí, takže poštový server alebo tlačiareň, ktorá posiela skeny, by inak dostávali upozornenie
každý deň. SMTP sa stále počíta do súčtu a menuje sa s počtom v upozornení, keď zariadenie použilo aj iný nešifrovaný
protokol; správca, ktorý zníži minimálne skóre, uvidí samotné SMTP znova. *Odstup:* 24 hodín na zariadenie. Nepatrí k tým, čo sa nikdy nestlmujú; poistka ho môže pozastaviť. Použite
`--rule-weight cleartext_protocol_in_use=<weight>`.
**Čo povedať nedokáže.** „Bez TLS“ znamená, že *začiatok* relácie bol v otvorenom texte: tok, ktorý DENIS rozpoznal ako FTP, POP3,
IMAP alebo SMTP, začal vlastným pozdravom toho protokolu, nie TLS hello. Relácia povýšená neskôr (STARTTLS, AUTH
TLS) vyzerá na začiatku rovnako a DENIS povýšenie nevidí; upozornenie to hovorí. **Zatiaľ vynechané:** SNMP v1 a v2c s
community v otvorenom texte: záznam toku nesie protokol, nie verziu SNMP, takže reláciu v3 zatiaľ nemožno odlíšiť od
community v otvorenom texte. *Typický falošný poplach:* poštový server, ktorý vždy povyšuje cez STARTTLS, a staré zariadenie, ktoré vie
len Telnet. *Preskúmajte:* program, ktorý spojenie otvoril; prejdite na SSH, SFTP alebo šifrovanú podobu poštových protokolov.
Pravidlo `cleartext_admin_use` je staršie pravidlo pre Telnet, FTP, rlogin a VNC **medzi dvoma miestnymi zariadeniami**, podľa portu; tieto dve
nečítajú tú istú prevádzku.

### `risky_protocol_to_internet`: rizikový protokol s internetom *(potrebuje `--flows`)*
*Pridané vo 4.8. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté.*

**Čo odhaľuje.** Tok rozpoznaný **podľa obsahu** ako SMB, NFS, MSSQL, Kerberos, LDAP, RDP, SSH, Telnet alebo SNMP medzi
zariadením a verejnou adresou. Prvých päť je určených pre miestnu sieť a internet by nemali prekračovať; RDP a SSH sú
správcovské protokoly, ktoré ľudia zvonka používajú, takže majú nižšie skóre. **NTP** sa posudzuje len pri priemyselnom zariadení
alebo zariadení na úrovni Purdue 3 či nižšej, ktorého čas by mal prichádzať zvnútra; NTP pracovnej stanice je bežné a neposudzuje sa nikdy.
**Učenie.** Len prvýkrát pre zariadenie a protokol (po jednom bite, v základnom profile), učí sa potichu, kým sa lokalita učí;
potom sa prvé použitie nahlási a naučí (pri stratenom upozornení sa vráti späť); jedno upozornenie na zariadenie za šesť hodín menuje
každý nový protokol. *Skóre:* 50 pre SMB, NFS, MSSQL, Kerberos, LDAP, Telnet a SNMP; 40 pre RDP a SSH; 45 pre NTP
priemyselného zariadenia; +10 na serveri, NAS, priemyselnom zariadení alebo zariadení na úrovni Purdue 3 či nižšej; najviac 60 (stredné). Zariadenie
s **osobným** profilom ticha, ktoré použilo len SSH alebo RDP, sa zaznamená do tichého prúdu, nevyvolá sa. Nepatrí k tým, čo sa nikdy nestlmujú;
poistka ho môže pozastaviť. Použite `--rule-weight risky_protocol_to_internet=<weight>`.
**SNMP medzi DENIS a vybavením, ktoré spravuje, nikdy nie je zistenie.** Zariadenie je hostiteľ DENIS (jeho dopytovač) alebo druhý
koniec je adresa prepínača na vašom zozname SNMP (*Nastavenia* → prepínače, s portom alebo bez). Keď sa ten zoznam nedá prečítať,
tok SNMP sa v tom čase neposudzuje (nevie určiť, nikdy „nespravované“). **Čo záznam povedať nedokáže:** ktorá strana spojenie
otvorila. Internetový klient, ktorý sa dostáva na službu, ktorú ste zámerne vystavili, vyzerá rovnako ako zariadenie, ktoré sa ozýva von, takže toto pravidlo
môže vystavený SSH alebo RDP server raz menovať; pravidlom pre prichádzajúcu stranu je `inbound_from_public`. **Zatiaľ
vynechané:** DNS (od 4.11.0 rozpoznané podľa obsahu, ale neposudzuje sa) a NTP iných než priemyselných zariadení:
žiadny
jasný signál nehovorí, ktoré iné zariadenia by nemali používať internetové časové alebo menné servery, a pravidlo nehádá.
*Typický falošný poplach:* človek pracujúci na diaľku cez RDP alebo SSH, poskytovateľ, ktorý spravuje zariadenie. *Preskúmajte:* či je
spojenie plánované; ak nie, zatvorte port na firewalle a pozrite sa na zariadenie.

### `syslog_login_failures`: neúspešné prihlásenia hlásené cez syslog *(potrebuje vstup syslog; experimentálne)*
*Pridané vo 4.8. Odporúčané: nerobí nič, kým nie je zapnutý vstup syslog a zariadenie nie je uvedené ako odosielateľ.*

**Čo odhaľuje.** Aspoň 10 neúspešných prihlásení (`syslog_login_failures_count`, najviac 64), ktoré rozpoznávače vstupu syslog prečítali
pre jedno zariadenie do 5 minút (`syslog_login_failures_window_min`), podľa času prijatia v DENIS. *Skóre:* 55 (stredné); 75 (vysoké),
keď sa v okne nahlási úspešné prihlásenie z niektorej z neúspešných vzdialených adries (upozornenie to hovorí): predchádzali mu aspoň 3
neúspechy tej istej adresy, alebo, keď žiadna adresa nezlyhala 3-krát, toľko, koľko mala tá najaktívnejšia, alebo (4.10.1)
jeden jej neúspech, keď meno, ktoré sa prihlásilo, skúšali aj iné adresy. Riadok „message repeated N times“
sa ráta ako N neúspechov, najviac za toľko, koľko upozornenie potrebuje.
*Odstup:* 30 minút na zariadenie. Úspešné prihlásenie z niektorej z neúspešných adries nahlásené po strednom upozornení, ešte v okne neúspechov, vyvolá vysoké upozornenie raz (`follows_earlier_alert: true`), aj vnútri odstupu. Dôkazy obsahujú ID správ (najviac 20), počet, prvý a posledný čas prijatia,
vzdialené adresy (najviac 8), koľko používateľských mien (`user_count`; samotné mená sa do upozornenia nikdy nedostanú, jeho riadky
ich ukazujú, skryté pre tokeny, technika MSP a roly pod nastavením, ako pri účtovaní RADIUS), prenos a položku odosielateľa a `reported: true`. **Nahlásené, nie pozorované:** uviedol to odosielateľ a DENIS
to nevidel, takže ho môže vyvolať sfalšovaný alebo nesprávny riadok; **nikdy nie je zdrojom automatickej akcie** (reakcie pravidiel,
automatické vynucovanie a Autopilot ho odmietnu s kódom `reported_evidence`; nikdy neurobí z incidentu incident s vysokou istotou, takže nikdy „konať teraz“, nech je jeho váha akákoľvek), bez ohľadu na prenos, vrátane klientského
certifikátu. Človek môže z upozornenia konať ručne. Nikdy z jedného neúspešného prihlásenia, nerozpoznaného riadku, závažnosti syslogu ani
riadku neviazaného na žiadne zariadenie.

### `syslog_config_change`: zmena konfigurácie hlásená cez syslog *(potrebuje vstup syslog; experimentálne)*
*Pridané vo 4.8. Predvolene neodporúčané: drží sa, kým ju správca neprijme (konfiguračné práce sú často plánované).*

**Čo odhaľuje.** Zmenu konfigurácie, ktorú rozpoznávače vstupu syslog prečítali pre zariadenie (Cisco IOS `CONFIG_I` a
zaznamenaný riadok príkazu, MikroTik, FortiGate). *Skóre:* 35 (nízke). *Odstup:* 30 minút na zariadenie. Upozornenie hovorí „pomenovaný používateľ“
a cez čo, keď to riadok uvádza, nikdy meno (ukazujú ho jeho riadky, podľa toho istého pravidla) a nikdy príkaz (ten sa
neukladá). Nahlásené, nie pozorované, a nikdy nie je zdrojom
automatickej akcie, ako vyššie.

### `ai_service_first_use`: služba AI použitá prvýkrát *(potrebuje pasívne DNS alebo zachytávanie názvov serverov)*
*Pridané vo 4.8. Predvolene neodporúčané: ktoré zariadenie používa ktorú službu AI, je monitorovanie ľudí pri práci, takže pravidlo sa
pri aktualizácii zadržiava a na novej inštalácii je vypnuté, kým ho správca neprijme. Pozri [Viditeľnosť AI](ai-visibility.md).*

**Čo odhaľuje.** Zariadenie vyhľadá názov služby AI zo [zoznamu služieb AI](ai-visibility.md#katalóg)
(ChatGPT, Claude, Gemini, API pre AI a ďalšie) alebo ho pošle ako názov servera TLS, keď je zapnuté zachytávanie názvov
na linke. Počítajú sa len riadky zoznamu, ktoré nesú výlučne AI: názov zdieľaný s iným použitím (`ai_only: false`, napríklad spoločný hostiteľ balíka) sa
nikdy neberie ako použitie AI; ak chcete taký názov posudzovať, pridajte vlastný riadok. Hostiteľ DENIS sa neposudzuje nikdy a ani
vyhľadávania miestneho DNS servera (patria jeho klientom). **Čo sa stane, závisí od vašej politiky služieb AI** (pre jednotlivé služby a
voliteľne pre lokality, `PUT /api/ai-services/policy`):

| Rozhodnutie | Čo pravidlo urobí | Skóre |
|---|---|---|
| **Povolené** | započíta (naučí), nikdy nehlási | žiadne |
| **Nepovolené** | nahlási raz na zariadenie a službu za deň, v každom dni používania, aj kým sa lokalita učí | 55 (stredné) |
| **Neposúdené** (predvolené) | naučí sa potichu, kým sa lokalita učí (a počas času učenia po prvom videní pasívneho DNS alebo názvov na linke); potom sa prvé použitie na zariadenie nahlási raz a naučí | 40 (nízke) |

*Odstup:* 24 hodín na zariadenie a službu. Zariadenie si drží najviac 32 naučených služieb (najstaršia vypadne prvá).
**Dôkazy:** zariadenie, služba s výrobcom a druhom, videné názvy (najviac päť), ako sa každý videl (*názov z vlastnej
odpovede DNS zariadenia*, *názov servera TLS*), prvý a posledný čas a počet, bajty dnes odoslané službe, keď ich započítalo
`upload_to_ai_service`, rozhodnutie a lokalita, a čo DENIS nevidí. Do upozornenia sa nevkladá **žiadne používateľské meno**:
upozornenia sa dostávajú k API tokenom a technikovi MSP, od ktorých nastavenie identity mená drží ďalej; okno zariadenia ukazuje používateľa
podľa toho nastavenia. Nepatrí k tým, čo sa nikdy nestlmujú; poistka ho môže pozastaviť. Použite `--rule-weight ai_service_first_use=<weight>`.
*Typický falošný poplach:* v bežnom zmysle žiadny: použitie je skutočné, otázka je, či je schválené. *Preskúmajte:* spýtajte sa
používateľa zariadenia; v politike označte službu ako Povolené alebo Nepovolené.

### `upload_to_ai_service`: veľké nahratie do služby AI *(potrebuje `--flows` a pasívne DNS)*
*Pridané vo 4.8. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté.*

**Čo odhaľuje.** Zariadenie pošle za jeden deň **20 MB** alebo viac (`ai_upload_mb`) jednej službe AI zo
[zoznamu služieb AI](ai-visibility.md). Služba sa nájde ako pri `upload_to_file_share`: vlastné odpovede pasívneho DNS zariadenia
menujú adresu, na ktorú tok išiel, a ten názov je na zozname (riadky s `ai_only: false` sa nikdy nepočítajú). Tok na adresu,
ktorú zariadenie nikdy nevyhľadalo, sa neposudzuje. Keď tá istá adresa obsluhuje viac názvov, rozhoduje **najnovší názov**, ktorý zariadenie pre
adresu dostalo: ak to nie je služba AI (napríklad `www.googleapis.com` po `generativelanguage.googleapis.com`),
bajty sa pre službu AI nezapočítajú; ak je, bajty môžu stále patriť inej stránke, ktorú zariadenie tiež používalo (najlepší odhad; upozornenie názvy ukazuje). Deň beží 24 hodín od prvého započítaného záznamu, v
tej istej ohraničenej dennej tabuľke ako `daily_upload_new_owner`. **Vaša politika služieb AI:** služba označená ako **Povolené** sa hlási len
od väčšieho prahu, **200 MB** (`ai_upload_big_mb`), lebo ani schválená chatovacia služba nie je dôvod poslať jej
stovky megabajtov; nastavte v politike `quiet_allowed_uploads`, aby sa nahratia povoleným službám nehlásili nikdy.
Prahy sú **najlepší odhad**: zmerajte bežné používanie vo svojej sieti a zmeňte ich. **Ktoré zariadenia:** rovnaké ako pri
`daily_upload_new_owner` (nie servery, hypervízory, úložiská, NAS, sieťové vybavenie, hostiteľ DENIS a predvolená brána;
server volajúci službu AI patrí pravidlu `ai_service_from_unusual_device`). **Učenie:** zariadenie, ktoré poslalo prah alebo viac
službe AI, kým sa lokalita učila, je pravidelný ťažký používateľ a toto pravidlo ho neposudzuje, **okrem** služby, ktorú vaša
politika označuje ako **Nepovolené**: tá sa posudzuje vždy, pre každé zariadenie aj počas učenia lokality (4.10.1). *Skóre:* 45 (nízke); +10 od 200 MB;
+10 pre službu označenú ako Nepovolené; +15 na IoT alebo priemyselnom zariadení. *Odstup:* 24 hodín na zariadenie a službu. Upozornenie
uvádza službu, bajty, kedy deň začal, prah, názvy a čo DENIS nevidí (čo bolo odoslané). Nepatrí
k tým, čo sa nikdy nestlmujú; poistka ho môže pozastaviť. Použite `--rule-weight upload_to_ai_service=<weight>`.
*Typický falošný poplach:* človek, ktorý nahrá dlhý dokument alebo nahrávku na schválený účel. *Preskúmajte:* spýtajte sa,
čo sa nahrávalo.

### `ai_service_from_unusual_device`: službu AI používa server alebo priemyselné zariadenie *(potrebuje pasívne DNS alebo zachytávanie názvov serverov)*
*Pridané vo 4.8. Odporúčané: posudzuje zariadenia, nie ľudí, a je zriedkavé.*

**Čo odhaľuje.** Zariadenie typu, ktorý má len zriedka dôvod volať službu AI, ju použije: server, databázový server,
hypervízor, úložný systém alebo NAS, kamera, tlačiareň, priemyselné zariadenie alebo zariadenie, ktoré ste umiestnili na úroveň Purdue 3
alebo nižšiu. Malvér použil služby AI ako svoj príkazový kanál (model AI požiadaný, aby napísal ďalšie príkazy; služba AI
asistenta použitá na odovzdávanie správ). Rovnaké názvy a výnimky ako pri `ai_service_first_use`. **Učenie:** pre zariadenie a službu,
naučí sa potichu, kým sa lokalita učí (integrácia, ktorá tam bola predtým, sa nehlási); potom sa prvé použitie
nahlási raz a naučí (najviac 32 služieb na zariadenie). **Vaša politika služieb AI ho neutíši:** Povolené je
rozhodnutie o ľuďoch používajúcich službu, nie o serveri alebo riadiacej jednotke, ktorá ju volá. Kým toto pravidlo beží,
`ai_service_first_use` mu neposúdenú službu takého zariadenia prenecháva (jedno upozornenie, nie dve). *Skóre:* 60 (stredné);
+15 (vysoké) pre priemyselné zariadenie alebo zariadenie na úrovni Purdue 3 či nižšej. **Pri priemyselných zariadeniach sa nikdy nestlmuje:** „Toto je
normálne“ a profily ticha ho tam nikdy neskryjú. *Odstup:* 24 hodín na zariadenie a službu. Použite
`--rule-weight ai_service_from_unusual_device=<weight>`.
**Explicitný webový proxy (4.9, najlepší odhad, zmerajte na skutočnej lokalite).** Adresa, ktorá do 10 minút predložila **20 alebo viac rôznych názvov serverov TLS**
(počítané od prvého názvu po posledný vrátane), sa nasledujúcu hodinu berie ako explicitný webový proxy:
posiela ClientHello svojich používateľov, takže názvy sú ich. Pre takúto adresu sa upozornenie vyvolá ako predtým, raz na
názov služby AI (nie raz na používateľa), a hovorí to: `explicit_proxy: true` v podrobnostiach a „vyzerá ako explicitný webový proxy“
v zhrnutí; skóre sa nemení. Počet sa drží len v pamäti (najviac 2 000 adries po 20 názvoch, asi
0,5 MB), takže po reštarte sa počíta nanovo a už nahlásená adresa ostáva naučená. Počítajú sa len názvy serverov TLS (vyhľadávanie DNS
miestneho resolvera vylučuje vlastné pravidlo).
*Typický falošný poplach:* funkcia produktu, ktorú ste schválili (dokumentový server, ktorý robí zhrnutia, kamera s cloudovým asistentom).
*Preskúmajte:* ktorý program na zariadení spojenie vytvoril.

### `bittorrent_use`: v sieti sa používa BitTorrent *(potrebuje `--flows`)*
*Pridané vo 4.11. Vypnuté, aj na novej inštalácii, kým ho nezapnete v časti Pravidlá.*

**Čo vidí.** Tok medzi zariadením a adresou na internete, ktorého prvé pakety sú BitTorrent: handshake medzi peermi,
správa DHT alebo prvá požiadavka na UDP tracker ([ako sa rozpoznáva](connection-protocols.md#bittorrent-4110)). Počíta
sa iba obsah, na ľubovoľnom porte; samotné číslo portu obvyklé pre BitTorrent pravidlo nikdy nevyvolá. BitTorrent musí
poslať samo zariadenie: pozdrav cudzieho sa nepočíta, ani keď naň odpovedalo TCP zariadenia alebo chybová správa
webového servera. Stránka Prevádzka také spojenie napriek tomu ukazuje ako BitTorrent. Aby agent vedel povedať, kto to
poslal, musí byť na 4.11.0.

**Čo vidieť nemôže.** Šifrovaný BitTorrent, ktorý väčšina programov medzi peermi používa, keď môže, vyzerá ako náhodné
bajty a nikdy sa neháda. DHT a trackery šifrované nie sú, takže program, ktorý ich používa, je zvyčajne aj tak vidieť
(najlepší odhad). Žiadne upozornenie neznamená, že BitTorrent nikto nepoužíva. Prevádzka medzi dvoma vašimi vlastnými
zariadeniami sa neposudzuje.

**Upozornenie.** Jedno na zariadenie za 24 hodín, nech je peerov koľkokoľvek, aj cez reštart DENIS. *Skóre:* 40
(nízke). Nič sa neučí. „Toto je normálne“ ho pre zariadenie stíši a istič ho môže pozastaviť. Použite `--rule-weight
bittorrent_use=<weight>`.

**Žiadna automatická akcia.** Či je BitTorrent dovolený, je vec vašich domácich pravidiel. Na toto upozornenie nekoná
žiadna reakcia pravidla ani žiadna úroveň Autopilota (odmietnutie má kód `house_rule`), nech má akúkoľvek váhu, a
nikdy sa nestane súčasťou incidentu. Človek môže na zariadení stále použiť *Reagovať*.

*Typický falošný poplach:* program, ktorý BitTorrent používa na vlastné sťahovania (obrazy Linuxu, niektoré hry a
aktualizátory). *Preskúmajte:* ktorý program to je a či ho vaše pravidlá dovoľujú.

### `quiet_target_touched`: požiadavka na tichý cieľ *(experimentálne)*
*Pridané vo 4.11. Predvolene neodporúčané: je zadržané, kým ho správca neprijme, a nerobí nič, kým niekto nezapne
tiché ciele a nejaký nepomenuje.*

Celú funkciu vysvetľujú [Tiché ciele](quiet-targets.md).

**Čo odhaľuje.** Pomenujete adresu, ktorú nemá žiadne zariadenie, alebo port zariadenia, ktorý by nemalo používať nič.
DENIS na nič neodpovedá a nič kvôli tomu nemení; všimne si požiadavku. Vidieť možno tri veci: na adresu sa niekto
**pýtal** (požiadavka ARP alebo IPv6 neighbour solicitation, 40, nízke), spojenie na port niekto **skúsil** (50,
stredné), spojenie na port bolo **prijaté** (60, stredné). Skóre nikdy nedosiahne vysoké, nech dáte pravidlu akúkoľvek
váhu. *Odstup:* najviac päť upozornení na cieľ a hodinu, jedno na odosielateľa, a najviac dvadsať za hodinu spolu;
ďalšie požiadavky sa počítajú. **Kto ju poslal, nie je isté:** adresu odosielateľa si môže nastaviť ktokoľvek, kto
rámec posiela, takže upozornenie hovorí, ktoré zariadenie požiadavka menovala, nikdy nie, že to urobilo toto
zariadenie. Preto **nikdy nie je zdrojom automatickej akcie** (reakcie pravidiel a Autopilot ho odmietnu s kódom
`unattributed_evidence`) a nikdy nie je členom incidentu: incident toho istého zariadenia ho ukazuje v časti *Tiež
zaznamenané*, hodnotenie nemení a zavretie incidentu upozornenie nezavrie. Aj tak sa oznámi hneď: kanál, ktorý posiela
iba dôležité upozornenia, ho pošle. Použite `--rule-weight quiet_target_touched=<weight>`. *Typický falošný poplach:*
inventarizačný alebo monitorovací nástroj, ktorý hľadá zariadenia, alebo preklep v adrese. *Preskúmajte:* čo menované
zariadenie v tom čase robilo a z ktorého portu switcha požiadavka prišla.

### `llmnr_nbns_responder`: zariadenie odpovedá na dotazy na cudzie názvy *(potrebuje `--flows`; iba IPv4; experimentálne)*
*Pridané vo 4.4. Odporúčané: na aktualizovanej inštalácii prichádza vypnuté so značkou „Nové vo 4.4.0“ a zapnete ho jeho prepínačom; nová inštalácia ho má zapnuté.*

**Čo odhaľuje.** Jedno zariadenie odpovedá na dotazy LLMNR (UDP 5355) alebo službu názvov NetBIOS (UDP 137) na päť alebo viac rôznych
názvov do piatich minút, z ktorých žiadny nie je jeho vlastný. Počítače s Windows, ktoré nevedia preložiť názov cez DNS, sa pýtajú celej linky a
uveria prvej odpovedi; nástroj ako Responder odpovie na každú otázku vlastnou adresou, takže mu pýtajúci sa počítač pošle
svoje používateľské meno a haš hesla. Skutočný počítač odpovedá len za seba. **Čo potrebuje.** Analýzu prevádzky (`--flows`) na
linke, ktorá dotazy prenáša (zrkadlový port alebo samotný segment); obyčajné zachytávanie na zisťovanie tieto porty nevidí. Len IPv4:
IPv6 podoba LLMNR (`ff02::1:3`) sa nečíta. **Ako funguje.** Zachytávacie vlákno číta len *odpoveď* na dotaz o názve a
názov, za ktorý odpovedá (neuchováva sa adresa ani obsah), a drží najviac 32 názvov na zariadenie za 5 sekúnd; inventár
ho zaradí ako nárok, keď sa názov zmení. Detektor drží pre každé odpovedajúce zariadenie najviac 8 odtlačkov názvov zodpovedaných v
5-minútovom okne, najviac 4 000 zariadení. Názvy, pod ktorými je zariadenie zaregistrované, sa nepočítajú. **Čo nerobí.** Neposudzuje
hostiteľa DENIS, zariadenia typu doménový radič, DNS server, DHCP server alebo WINS server (menný server odpovedá z povahy veci),
zariadenie, ktoré už odpovedalo na toľko názvov, kým sa lokalita učila (zaznamenané v jeho základnom profile), a nič, kým sa lokalita
učí (každé preskočenie sa zaznamená v „prečo neupozornilo“). *Skóre:* 75; o 10 viac, keď názvy obsahujú `wpad` alebo `isatap`.
*Odstup:* jedno upozornenie na zariadenie za 24 hodín. **Nikdy sa nestlmuje ani nepozastavuje**: skryje ho len vypnutie pravidla, a zariadenie, ktoré musí odpovedať na veľa názvov (WINS server), sa rieši tým, že mu dáte typ „WINS server“. Použite `--rule-weight llmnr_nbns_responder=<weight>`.
*Typický falošný poplach:* WINS alebo starý súborový server, ktorý odpovedá za veľa názvov a nebol v sieti, keď sa DENIS učil;
dajte mu typ „WINS server“ alebo použite „Toto je normálne“. *Preskúmajte:* zariadenie v upozornení: odpojte ho, nájdite program, potom
zmeňte heslá používateľov aktívnych v posledných hodinách a vypnite na svojich počítačoch preklad názvov LLMNR a NetBIOS (skupinové
politiky). *Dôkazy:* formáty správ sú zdokumentované (zdokumentované; RFC 4795, RFC 1002); pakety nástroja Responder sa reprodukovali z jeho
zverejneného správania, nezachytili sa z bežiaceho nástroja (najlepší odhad).

### `ot_time_source_changed`: priemyselné zariadenie berie čas z nového zdroja *(potrebuje účtovanie východ-západ, `--flows` alebo dekodér IEC 104; experimentálne)*
*Pridané vo 4.4. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Priemyselné zariadenie (tak typované alebo rozpoznané podľa výrobcu a protokolov) berie čas zo zdroja, ktorý
predtým nepoužívalo. Presunuté hodiny rozbijú koreláciu záznamov a význam záznamov o postupnosti udalostí. **Dôkazy.** Tri
druhy: výmena NTP (UDP port 123) medzi zariadením a iným zariadením v záznamoch východ-západ (zdrojom je to druhé
zariadenie; ktorá strana sa pýtala, je odhad z portov, lebo UDP nemá handshake, takže pravidlo posudzuje klientsku stranu záznamu,
keď je tá strana priemyselná: najlepší odhad); tok NTP zo zariadenia na adresu mimo vašej siete (IPv4, jeden zdroj na /24; NTP Pool je jeden zdroj, nech odpovie ktorýkoľvek z jeho serverov, keď DENIS videl vyhľadanie názvu poolu zariadením
za posledných 24 hodín, inak je každá nová /24 nový zdroj; zo záznamov tokov); a príkaz synchronizácie hodín IEC 60870-5-104 (typ 103) smerom k vzdialenej stanici (zdrojom je riadiaca stanica, ktorá
ho poslala). **Učenie.** Na zariadenie najviac štyri odtlačky zdrojov (po 4 bajtoch) v jeho základnom profile, učia sa potichu, kým
sa lokalita učí a počas dobiehacej lehoty dekodéra protokolu; zariadenie bez naučeného zdroja sa aj potom prvý
naučí potichu, lebo nie je s čím porovnávať. Potom sa zdroj, ktorý nie je na zozname, nahlási a naučí (pri stratenom
upozornení sa vráti späť); piaty zdroj vytlačí ten, ktorý sa najdlhšie nepoužil. *Skóre:* 45; o 15 viac za zdroj mimo vašej siete; o 10 viac pri
zariadení s vysokou alebo kritickou dôležitosťou. *Odstup:* jedno upozornenie na zariadenie za 24 hodín. Pod minimálnym skóre (reštartované obdobie učenia)
sa nový zdroj naučí a oznámi raz, takže sa uloží ako udalosť info, bez odstupu. Nepatrí k tým, čo sa nikdy nestlmujú; poistka
ho môže pozastaviť s priemyselným povolením. Použite `--rule-weight ot_time_source_changed=<weight>`. *Typický falošný poplach:* vymenený časový server alebo
nový nadradený systém SCADA. *Preskúmajte:* kto zmenil časový server; zdroj času majte vo vlastnej sieti.

### `ot_register_range`: zápis Modbus mimo obvyklých registrov *(potrebuje priemyselné dekodéry; experimentálne)*
*Pridané vo 4.4. Predvolene neodporúčané: na aktualizovanej inštalácii prichádza vypnuté a na novej je tiež vypnuté (značka „Nové vo 4.4.0“ na stránke Pravidlá).*

**Čo odhaľuje.** Požiadavka zápisu Modbus/TCP adresuje registre, do ktorých cesta (klient, server, port) nezapisovala, kým sa ju DENIS
učil. **Čo sa zmenilo v dekodéri.** Dekodér Modbus teraz číta počiatočnú adresu a počet požiadavky zápisu
(funkcie 5, 6, 15, 16, 22 a 23) a okno konverzácie ich nesie ako najviac štyri zlúčené intervaly (klasifikačné pole
záznamu konverzácie; nič iné z požiadavky sa neuchováva a čítanie nenesie nič). **Učenie.** Na cestu najviac štyri
intervaly (16 bajtov) v pamäti a v úložisku nastavení (najviac 10 000 ciest; keď je mapa plná, po dni sa odstráni najdlhšie
nečinná cesta, inak sa nová cesta nesleduje a odmietnutie sa započíta), zlučujú sa potichu, kým cesta nie je zrelá. Cesta, ktorá
nikdy nezapisovala, kým sa lokalita učila, sa prvý interval naučí potichu (cesta, ktorá len číta a začne zapisovať, patrí pravidlu `ot_write_escalation`). Zápis,
ktorý sa prekrýva s naučeným intervalom, je vnútri, aj keď ho presahuje; interval, ktorý sa nezmestil, sa zlúčil s
najbližším susedom, čo môže zápis len skryť. Interval sa naučí, keď sa upozornenie vyvolá (pri strate
upozornenia sa vráti späť). *Skóre:* 55; o 10 viac, keď je zápis 100 a viac registrov za najbližším naučeným; o 10 viac, keď zapisovateľ nie je
inžinierska ani operátorská stanica. *Odstup:* jedno upozornenie na cestu za 24 hodín. Nepatrí k tým, čo sa nikdy nestlmujú; poistka ho môže pozastaviť s
priemyselným povolením. Použite `--rule-weight ot_register_range=<weight>`. Len Modbus: cievky a registre tu zdieľajú jeden číselný priestor a
ostatné protokoly adresujú pamäť spôsobmi, ktoré potrebujú vlastné čítačky. *Typický falošný poplach:* nová žiadaná hodnota po zmene programu.
*Preskúmajte:* spýtajte sa integrátora; pozrite sa na hodnoty riadiacej jednotky.

### Vaše vlastné pravidlá: IT pravidlá a OT pravidlá

Okrem vstavaných pravidiel si správcovia píšu **vlastné pravidlá** na stránke Pravidlá, v jedinej karte **Vaše pravidlá** (prvá na
stránke, s jednou ponukou **+ Nové pravidlo**; kým žiadne nie je, ponúka bežné šablóny; každé pravidlo nesie značku *IT pravidlo*, *OT pravidlo*
alebo *Viac podmienok* a ukladá sa **zapnuté**, pokiaľ ho v editore nevypnete prepínačom **Pravidlo je zapnuté**). Sú
dva druhy. **IT pravidlo** (ID `it_watch`) sleduje, keď zariadenie komunikuje s adresou mimo vašich sietí.
**OT pravidlo** (ID `ot_command_watch`) sleduje priemyselné príkazy ako stop, štart alebo zápis. (Pred 4.1 sa
volali sieťové sledovania a sledovania OT príkazov. Zmenili sa len slová: ID, nastavenia, polia API a
to, čo sa posiela do iných nástrojov, sú rovnaké a upozornenie vyvolané pred aktualizáciou si ponecháva staré znenie.)

**+ Nové IT pravidlo**, **+ Nové OT pravidlo** a ponuka **+ Nové pravidlo** otvárajú jeden dialóg, ktorým sa upravuje aj uložené pravidlo. Číta sa ako veta:

* **Najprv šablóny.** Nové pravidlo začína na obrazovke s piatimi najbežnejšími šablónami (odkaz ukáže ostatné),
  s voľbou *Začať od začiatku* a pri IT pravidlách so zapnutým asistentom pravidiel AI aj *Opíšte to, AI pripraví návrh*. Šablóna
  len vyplní vetu; pred uložením sa dá zmeniť každá jej časť.
* **Veta, ktorá sa sama prepisuje.** „Upozorni, keď každé zariadenie komunikuje s internetom na porte 3389, 22 cez ľubovoľný
  protokol, so skóre 60, najviac raz na zariadenie a adresu za 30 min.“ Počas posúvania ostáva na očiach a to, čo
  ešte chýba, je označené červenou.
* **Tri očíslované časti:** ktoré zariadenia (alebo ktorý cieľ), čo sa stane (alebo ktorý príkaz), potom skóre, ako
  často sa smie opakovať a názov. Názov sa navrhne z vety. Polia, ktoré väčšina pravidiel nepotrebuje (zariadenia, na ktoré sa pravidlo
  nikdy nevzťahuje, objem dát, začiatok v pozastavení), sú pod *viac*. Na telefóne je naraz otvorená jedna časť.
* **Čo by toto pravidlo urobilo.** Zariadenia, na ktoré sa pravidlo práve vzťahuje, a to, čo by vyvolalo za
  posledných 7 dní. Pri IT pravidle je to číslo **odhad**: DENIS neuchováva históriu každého toku, len ciele
  a porty, ktoré sa každé zariadenie naučilo, takže cieľ, s ktorým zariadenie komunikovalo, sa počíta raz. Pri OT pravidle sa počíta
  z priemyselných ciest, ktoré DENIS dekódoval, s príkazmi tak, ako boli zaznamenané. Pravidlo uložené dnes počíta len odteraz.
* **Chyby vedľa poľa.** Port, ktorý nie je číslo od 1 do 65535, adresa, ktorá nie je adresa ani
  sieť, prázdny názov, pravidlo, ktoré by sa zhodovalo s každým tokom: každá je označená tam, kde je, a *Uložiť pravidlo* ostáva vypnuté
  (jeho nápoveda hovorí prečo), kým sa neopravia.
* **Späť.** Po uložení ostáva 20 sekúnd správa s voľbou **Späť**: nové pravidlo sa odstráni, upravené sa vráti
  do pôvodnej podoby. Reakcia pravidla je samostatné nastavenie: keď sa zmenila v tom istom uložení, ostane nastavená a
  správa to povie (4.10.1).

Oba druhy sú opísané nižšie, aj s ich ID.

<a id="it_watch-your-own-network-watches-needs---flows"></a>
### `it_watch`: vaše IT pravidlá *(potrebuje `--flows`)*

*Pravidlá* → **Vaše pravidlá** (správcovia): nechajte si oznámiť, keď zariadenia, ktoré vyberiete, komunikujú s adresami alebo portami,
ktoré ste nepovolili. IT pravidlo je množina podmienok; prevádzka sa zhoduje, keď prejde **všetkými** nastavenými podmienkami:

* **Zariadenia**: pre tieto zariadenia (zariadenie, typ zariadenia, štítok, sieť, úroveň Purdue, hodnota „Zóna / bunka“
  z registra alebo lokalita; prázdne znamená akékoľvek zariadenie) a **nikdy pre** tie, ktoré vymenujete (rekordér, ktorý oprávnene komunikuje
  so všetkým). Rovnaké voľby, aké ponúkajú členovia zóny, s rovnakým významom. *Sieť* je tu adresa, ktorú
  zariadenie má **teraz** (len IPv4): ak sa zariadeniu zmení adresa, pravidlo ide za zariadením, nie za starou adresou.
  Výnimky („stlmenie“) ponúkajú len zariadenie, typ, štítok alebo sieť.
  Zoznam zariadení môže menovať aj **zónu** (vytvorenú na karte Zóny). To je iný druh subjektu než
  ostatné: pravidlo **ide za zónou**, takže zariadenie, ktoré sa do zóny pridá (zmení sa jeho štítok, pole registra, úroveň Purdue,
  adresa alebo zistený typ), je odvtedy pokryté, a to, ktoré ju opustí, už nie, bez úpravy
  pravidla. Počítajú sa aj zariadenia, ktoré sú v zóne len podľa adresy alebo podľa zisteného typu zariadenia; ukážka označuje,
  koľko ich je. Keďže IT pravidlo vidí len prevádzku zariadenia na adresy **mimo** vašich sietí, zóna tu
  znamená „prevádzka týchto zariadení von“, nikdy prevádzka vnútri zóny (na to použite politiku zón). Ak sa
  zóna vymaže (konzola odmietne vymazať tú, za ktorou pravidlo ide, ale obnovená záloha alebo upravená databáza to
  stále môže urobiť), pravidlo je **pozastavené**: nezhoduje sa s ničím, ani so zariadeniami, ktoré menuje iným spôsobom, a jeho karta
  to hovorí, kým zónu z neho neodstránite alebo zónu neobnovíte. IT pravidlo sa chýbajúcou zónou nikdy nerozšíri. Pozri
  [Zóny a politiky](segmentation.md#zóna-ako-subjekt-pravidla).
* **Protokol**: akýkoľvek, TCP, UDP alebo ICMP.
* **Porty**: akékoľvek, *len tieto* alebo *akékoľvek okrem týchto*.
* **Adresy**: akékoľvek, *len tieto* alebo *akékoľvek okrem týchto*. Položka je sieť ako `10.0.5.0/24`, jedna adresa
  alebo jedno z dvoch slov: `public` (internet) a `private` (miestna sieť: 10/8, 172.16/12, 192.168/16, link-local
  a 100.64/10). Multicast a broadcast nie sú ani jedno.
* **Objem dát**: len keď sa v jednom 10-sekundovom okne prenieslo aspoň toľkoto kB.

*Len* robí zoznam zakázaných („upozorni na RDP alebo SSH do internetu“), *okrem* robí zoznam povolení pre prevádzku na
adresy **mimo** sietí, ktoré DENIS monitoruje („zariadenie smie do internetu len na porte 443, všetko ostatné
upozorní“). IT pravidlo vidí vždy len tok — zariadenie komunikujúce s adresou mimo monitorovaných podsietí — takže „kamery
smú komunikovať s rekordérom a s ničím iným“ toto **nie je**; keď je rekordér tiež jedným z vlastných zariadení DENIS, tá
prevádzka je miestna k miestnej a IT pravidlo ju vôbec nevidí. Na ten prípad použite namiesto toho **zónu alebo politiku**
(karta Zóny → *politika zoznamu povolení*), ktorá sa posudzuje nad všetkou pozorovanou prevádzkou, aj medzi vašimi zariadeniami.
Zobrazenie **Politiky** na karte Zóny uvádza vaše IT a OT pravidlá vedľa týchto politík (len na čítanie, s odkazom späť na túto stránku).
Vo formulári sú pripravené východiská (zariadenia komunikujúce s internetom,
vzdialený prístup prekračujúci hranicu, čokoľvek okrem DNS/webu/času do internetu, pošta posielaná priamo zo zariadenia,
veľké prenosy, zariadenia siahajúce do miestnej siete). Upozornenie menuje pravidlo, zariadenie, cieľ, port
a objem a nesie skóre, ktoré ste vybrali (1–100). Jedno upozornenie na zariadenie, adresu a port za odstup (1–1440
minút). Podobne ako OT pravidlá, IT pravidlá **upozorňujú aj počas obdobia učenia** (vy ste si ich vyžiadali) a
**váha** pravidla ich všetky škáluje alebo ich pri 0 vypne. Vidí sa len to, čo odchádza alebo prichádza cez
monitorované rozhranie, takže kolektor umiestnite tam, kde je prevádzka. Najviac 500 IT pravidiel.

**Koho toto pravidlo pokrýva?** Tlačidlo **Zobraziť, koho to pokrýva** vo formulári pravidla a **Koho to pokrýva?** pri každom
uloženom pravidle (správcovia) uvádzajú zariadenia, o ktoré pravidlu *práve teraz* ide, rozdelené na tie pokryté zónou a
tie pokryté ostatnými subjektmi, so zónami, ktoré menuje, a počtom zariadení v každej; nič sa nezapisuje. Používa
rovnakú zhodu ako cesta upozornenia, takže sa nemôže rozchádzať s tým, čo upozorní. Je to snímka: po zmene zóny sa
pozrite znova. Upozornenie pravidla, ktoré sa zhodovalo cez zónu, zaznamená, ako sa zóna v tej chvíli vyhodnotila
(zóna, revízia, ako bolo zariadenie zaradené, snímka segmentácie), v upozornení zobrazené ako **Zóna v čase upozornenia**.

#### Päť rozpracovaných príkladov

Každý z nich je jedno IT pravidlo, pridané cez *Pravidlá* → **Vaše pravidlá** → **+ Nové pravidlo** → **IT pravidlo**. Všetky potrebujú, aby
`--flows` (analýza prevádzky) naozaj bežalo — stránka vám jasne povie, keď nebeží.

1. **„Komunikuje toto zariadenie s inými zariadeniami v sieti, hoci by nemalo?“** — IoT prístroj, inteligentný televízor, čítačka
   preukazov: dajte mu zariadenie alebo štítok, nastavte **Adresy** na *akékoľvek okrem týchto* a uveďte `private` (miestnu sieť).
   Čokoľvek, čo povie internetu, sa ignoruje; každé miestne zariadenie, ktoré dosiahne — notebook, server, iný prístroj, s ktorým nemá
   čo robiť — upozorní. Ak chcete označiť aj siahanie do internetu, pridajte druhé IT pravidlo s **Adresami** nastavenými na
   *len tieto* → `public`.
2. **Tlačiareň alebo NAS, ktoré by mali komunikovať vždy len s jednou vecou** — nastavte **Zariadenia** na tlačiareň, **Adresy** na
   *akékoľvek okrem týchto* a uveďte jediný server, s ktorým oprávnene komunikuje (napríklad `10.0.5.10`), plus `private`, ak potrebuje
   na vyhľadávanie aj miestnu sieť. Všetko ostatné, čo dosiahne, upozorní: presne vzor „zoznam povolení“, sprísnený
   na jednu adresu namiesto celej LAN.
3. **Kamery nikdy nesmú do internetu** — **Zariadenia**: typ `camera` (alebo štítok, ak používate štítok).
   **Adresy**: *len tieto* → `public`. Toto je jedna z pripravených predvolieb, nezmenená.
4. **Hosťovská sieť sa nesmie dostať na vnútorné servery** — **Zariadenia**: hosťovská podsieť ako sieť
   (`10.30.0.0/24`). **Adresy**: *len tieto* → `private`. Spojte to s **Portmi** *len tieto* `139, 445, 3389`
   (SMB/RDP), ak je „dosiahnutie vnútornej siete vôbec“ príliš široké a záleží vám len na konkrétnych službách.
5. **Správcovská pracovná stanica by sama nemala robiť vzdialenú správu smerom von** — **Zariadenia**: tá jedna
   pracovná stanica (alebo štítok ako `no-outbound-admin`). **Porty**: *len tieto* → `22, 3389, 5900`. **Adresy**: ponechajte
   *akékoľvek* (alebo obmedzte na `public`, ak sa z nej očakáva vnútorné RDP/SSH a záleží len na odchádzajúcom). Zachytí, keď sa samotná
   stanica použije na siahnutie niekam, kam by normálne nesiahla, nielen keď sa na ňu niekto dostane.

Pravidlá v štýle **okrem** (1, 2) sa oplatí naučiť ako prvé: namiesto vymenovania každého zlého cieľa (ktorý
vopred poznať nemôžete) vymenujete *tých pár dobrých* a pravidlo nech zachytí všetko ostatné.

<a id="custom_rule-your-rules-with-several-conditions"></a>
### `custom_rule`: vaše pravidlá s viacerými podmienkami

IT pravidlo sa pozerá na prevádzku do internetu a OT pravidlo na priemyselné príkazy a každé je plochý zoznam
podmienok, ktoré musia platiť všetky. **Pravidlo** v druhom modeli (formát `denis.rule/1`) vie povedať viac, nad piatimi druhmi
dôkazov, a posudzuje sa rovnako ako každé vstavané pravidlo: jeho vplyv na minulé upozornenia sa dá vypočítať skôr, než sa zmení
(*Čo by sa tým zmenilo*), a *Prečo upozornilo a prečo nie* ho vysvetľuje.
Pravidlá tohto druhu sa píšu na stránke Pravidlá (**+ Nové pravidlo**, potom **Pravidlo s viacerými podmienkami**, správcovia) alebo
cez API a súbor pravidiel (nižšie); ich upozornenia sa objavujú ako každé iné upozornenie.
Editor je veta, ktorá je zároveň formulárom: vyberiete, čo sledovať, pridáte podmienky (každá platí len pre ten druh
dôkazu) v skupinách *všetky z*, *ktorékoľvek z*, *žiadne z* alebo *nie všetky z* (jedna úroveň skupín vnútri pravidla, najviac 12
podmienok) a poviete, aká závažná je zhoda, ako často sa smie opakovať a či sa počíta len prvýkrát. Kým
píšete, DENIS pravidlo kontroluje, ukazuje jeho náklady (lacné, stredné alebo drahé, slovom) a to, čo by urobilo za
posledných 7 dní (počítané pre priemyselné pravidlá, pravidlá východ-západ a pravidlá o názvoch, odhadované pre toky a pre každé pravidlo s podmienkou na množstvo alebo na priemyselné príkazy; pre prichádzajúce spojenia a
pre pravidlá s počtom alebo postupnosťou ukážka nie je dostupná). Uložiť ostáva vypnuté, kým pravidlo nie je platné, a odmietnutie sa povie vetou.
Nové pravidlo sa **ukladá zapnuté**; prepínač **Pravidlo je zapnuté** v časti *Potom* editora ho namiesto toho uloží vypnuté (je v zozname, nič neposudzuje, kým
ho nezapnete). Staršie IT a OT pravidlá sa dajú vidieť v novej podobe, len na čítanie: *Zobraziť v novej podobe* v podrobnostiach ich riadka.
Upozornenia všetkých takých pravidiel sú jediný druh `custom_rule`; každé upozornenie menuje svoje pravidlo a počty a posúdenia sa
vedú pre každé pravidlo ako `custom_rule:<id>`. IT a OT pravidlá vyššie sa nezmenili a bežia ďalej tak, ako bežali; dajú sa
čítať v tom istom modeli (`GET /api/rules/v2` ich ukazuje, len na čítanie) a ich prevod je presný.

![Editor pravidiel: pravidlo v jednej vete, podmienky a to, čo by pravidlo urobilo za posledných sedem dní](../../docs/img/rule-editor.png)

**Čo pravidlo číta (`source`):**

| Zdroj | Dôkaz | Zariadenie, o ktorom je upozornenie (`subject`) | Druhá strana (`peer`) |
| --- | --- | --- | --- |
| `flow` | prevádzka monitorovaného zariadenia na adresu mimo vašich sietí (`--flows`) | zariadenie | vzdialená adresa |
| `edge` | spojenie medzi dvoma monitorovanými zariadeniami, ktorého klienta dokázal handshake (účtovanie východ-západ alebo zrkadlový port) | zariadenie, ktoré ho otvorilo | zariadenie, ktoré odpovedalo |
| `ot` | dekódované priemyselné konverzácie | zariadenie, ktoré dostáva príkazy | odosielateľ |
| `dns` | názvy, ktoré zariadenie vyhľadalo (pasívne DNS) | zariadenie, ktoré sa pýtalo | (žiadna) |
| `inbound` | dokončené spojenia z verejnej adresy na monitorované zariadenie (`--flows` na linke do internetu) | zariadenie, ktoré odpovedalo | vzdialená adresa |

**Podmienky** sa zoskupujú ako *všetky z* / *ktorékoľvek z* s *nie*, s jednou úrovňou vnorenia, najviac 12 podmienok a 200 položiek
v zozname. Podmienka je pole a jeho hodnoty:

* zariadenie: `subject` (zariadenia, typy, štítky, siete, zóny, úrovne Purdue), `subject_type`, `subject_vendor`, `criticality`; a pri `edge` a `ot`
  druhé zariadenie: `peer`, `peer_type`, `peer_vendor`, `peer_criticality`. Zariadenie, ktorého výrobcu DENIS nepozná, nemá
  žiadne zo slov podmienky na výrobcu, takže *výrobca nie je Siemens* platí aj preň: ak majú také zariadenia ostať mimo, pridajte
  podmienku na typ;
* prevádzka: `proto` (tcp, udp, icmp), `port`, `bytes_kb` (aspoň) a pri `flow` a `inbound` adresa: `remote`
  (`private`, `public`, adresa alebo sieť), `peer_country`, `peer_asn`;
* názov: `name_suffix` (doména a jej poddomény);
* vaše zoznamy hrozieb (nové vo 4.5): `list`, pre pravidlá `flow` a `dns`: **cieľ je na niektorom z týchto zoznamov**. Pozri nižšie;
* čas, podľa hodín lokality: `days` (0 je pondelok) a `hours` (rozsahy ako `08:00-17:00`, ktoré môžu prekročiť polnoc);
* priemyselné: `ot_proto`, `ot_writes`, `ot_controls`, `ot_any_traffic`, `ot_command` (slová v názve funkcie).

**Podmienka `list`** (4.5). Menuje zoznamy, ktoré ste pridali v Nastavenia, Dáta, Zdroje zoznamov hrozieb, podľa ich
**ID** (editor ukazuje názvy; premenovanie
zoznamu na pravidle nič nemení). V pravidle `flow` sa pýta, či je adresa mimo vašich sietí na niektorom zo zoznamov
(ich adresy a siete); v pravidle `dns`, či je na niektorom z nich vyhľadávaný názov (samotný názov alebo pod názvom uvedeným
s *a nižšie*). Kombinuje sa s každou inou podmienkou: *zariadenie je kamera a port je 443 a adresa je na
zozname „Acme ISAC“*, alebo *názov je na zozname v pracovnom čase*. *Nie je na žiadnom z* je opak. Vyhľadávanie je to isté, aké
používajú pravidlá zoznamov: žiadna alokácia na záznam a okno vyvolá najviac 25 upozornení na pravidlo ako pri každom vlastnom pravidle. Upozornenie
hovorí, na ktorom zozname cieľ je.
Zoznam, ktorý bol **vymazaný alebo vypnutý** (alebo vypnuté zoznamy ako celok), už nemôže nič obsahovať, takže podmienka
**nikdy neplatí a neplatí ani jej negácia**: vymazanie zoznamu nikdy nepremení „na zozname“ na „nie na zozname“ a pravidlo nerozšíri.
Editor a stránka Pravidlá to hovoria slovom (*zoznam už neexistuje*, *je vypnutý*), aj keď zoznam nie je nastavený na to,
aby obsahoval to, na čo sa pravidlo pozerá (zoznam názvov, na ktorý sa pýta o adrese). Zoznamy sú zoznamy **vašej inštalácie**: na serveri s
tenantmi pravidlo číta zoznamy vlastného tenanta a žiadne iné a rovnaké ID zoznamu u dvoch tenantov sú dva rôzne zoznamy.
Pravidlo, ktoré podmienku používa, sa zapisuje vo formáte `denis.rule/2`; každé iné pravidlo ostáva `denis.rule/1`, takže súbor bez podmienky
stále dokáže čítať 4.4 (API: `GET /api/rules/v2` odpovedá aj `lists`, zoznamy, ktoré pravidlo môže menovať, s ich stavom, a `list_notes` pri pravidle, ktorého zoznamy nemôžu fungovať; `POST /api/rules/v2/validate` odpovedá `list_notes` a tie isté vety vo `warnings`; kódy sú `list_missing`, `list_off` a `list_wrong_kind`)
a konzola 4.4, ktorá narazí na pravidlo s podmienkou, ho odmietne vetou „vytvorené novším DENIS“
namiesto toho, aby podmienku vypustila. ID sa medzi inštaláciami líšia: MSP nemôže poslať pravidlo s touto podmienkou (pošlite zoznam ako
[spravovaný zoznam](msp-management.md#posielanie-zoznamov-hrozieb-zákazníkom) a nechajte zákazníka vybrať ho) a importované pravidlo sa importuje s poznámkou, že jeho
zoznamy treba skontrolovať.

`first_seen` spôsobí, že pravidlo vyvolá len prvýkrát pre každé zariadenie (`device`), zariadenie a protistranu (`peer`), zariadenie a port
(`port`) alebo zariadenie a názov (`name`). Pamäť je v bežiacom programe: po reštarte môže každé vyvolať ešte raz.
Krajina alebo sieť sa čítajú z vyrovnávacej pamäte adries, ktorú konzola už plní; adresa, ktorú pamäť nepozná, sa
neposudzuje (chýbajúci záznam nikdy nevyvolá, ani pod *nie*) a kvôli pravidlu sa nikdy neposiela žiadne vyhľadávanie. Pravidlo, ktoré menuje zónu, ktorá
už neexistuje, je pozastavené, nie rozšírené. Z jedného okna dôkazov sa vyvolá najviac 25 upozornení na pravidlo a 200 spolu;
ostatné sa poznačia ako zadržané.

Pravidlo má skóre (1 až 100, škálované váhou `custom_rule` na stránke Pravidlá) a odstup (1 až 1440 minút: za ten
čas najviac jedno upozornenie na zariadenie, protistranu, port a názov). Jeho náklady sa hlásia ako lacné, stredné alebo drahé podľa toho,
o čo žiada; všetky takéto pravidlá spolu sú jeden riadok merača detekcie s rozpočtom ako IT a OT pravidlá (50 ms na
okno) a pozastavuje ich nastavenie *Vaše vlastné IT pravidlá*, keď preťažujú detekciu. Podobne ako pri tamtých sa upozornenie vlastného pravidla
nedá skryť cez *Toto je normálne* a otvára sa naň incident.

**Čo si pravidlo pamätá.** Pravidlo s *iba prvýkrát* si pamätá, na čo vyvolalo (90 dní); pamätá sa aj odstup.
Zásah, ktorý sa po vyvolaní zadržal (výnimka, minimálne skóre), prvýkrát **nespotrebuje**, takže pravidlo vyvolá aj tak,
keď je Zapnuté.
To, čo si pravidlo pamätá, je viazané na pravidlo a jeho revíziu: úprava, vymazanie a opätovné vytvorenie pravidla
ho začne s čistou pamäťou. Pravidlo typu *follows* sa kŕmi len upozorneniami, ktoré sa naozaj vyvolali.

**Výnimky vašich vlastných pravidiel.** Všetky pravidlá tohto druhu zdieľajú druh upozornenia `custom_rule`, takže výnimka sa robí pre **jedno**
pravidlo ako `custom_rule:<id>` (robí to *Pridať výnimku* pri upozornení a stránka Pravidlá): utíši toto pravidlo a žiadne iné.
Výnimka spravená predtým na samotný druh `custom_rule` funguje ďalej a pokrýva **všetky vaše vlastné pravidlá** (zoznam Výnimky
ju menuje podľa druhu).

**Počty a postupnosti (experimentálne, predvolene vypnuté, spotrebúvajú viac pamäte).** Pravidlo môže čakať na viac než jednu zhodu:

* **počet** (`count: {what, min, window_minutes}`): vyvolať len vtedy, keď sa zariadenie zhodovalo s pravidlom s aspoň `min`
  rôznymi protistranami, portami alebo názvami (`what` je `peers`, `ports`, `names` pri pravidlách o názvoch, alebo `events` na počítanie samotných
  zhôd; 2 až 50 rôznych, najviac 1 000 udalostí) v priebehu `window_minutes` (1 až 1440). Okno začína
  prvou zhodou; počítanie sa po vyvolaní pravidla a po skončení okna začína odznova. Rôzne položky sa rozlišujú
  16-bitovým odtlačkom, takže dve položky sa môžu považovať za jednu (počet môže byť o jeden menší, nikdy o jeden väčší);
* **postupnosť** (`follows: {alert, within_minutes}`): vyvolať len vtedy, keď to isté zariadenie už malo upozornenie menované
  v `alert` (vstavaný druh ako `lan_scan`, alebo vaše pravidlo ako `custom_rule:<id>`, `it_watch:<id>` či
  `ot_command_watch:<id>`) najviac `within_minutes` (1 až 1440) predtým. Pamätajú sa len upozornenia vyvolané detektorom
  a len tie, ktoré niektorá postupnosť menuje; upozornenie sa pamätá od konca kroku spracovania, ktorý ho
  vyvolal, takže zhodný dôkaz musí prísť v neskoršom kroku.

Obe sú **experimentálne** a potrebujú nastavenie **Postupnosti a počty (experimentálne)** (`rule_sequences` v
`PUT /api/rules`, správcovia; predvolene vypnuté a nie je súčasťou exportovaného súboru pravidiel). Prečo nastavenie: držia malý
záznam v pamäti pre každé sledované zariadenie. S nastavením **vypnutým** sa nič nealokuje a pravidlá, ktoré ich používajú, nerobia
nič (*Prečo neupozornilo* hovorí „Vyžaduje Postupnosti a počty (experimentálne), čo nie je zapnuté“); pravidlá sa
aj tak ukladajú a exportujú. So **zapnutým** DENIS drží najviac asi 4,4 MB navyše: 896 zariadení na počítajúce pravidlo, najviac 25 takých pravidiel
a 1 792 zapamätaných upozornení; keď je tabuľka plná, zahodia sa záznamy, ktoré končia najskôr, takže záplava
rôznych zariadení ju ani nezväčší, ani nezaplní tabuľku iného pravidla. Vypnutie nastavenia pamäť hneď uvoľní.
Pravidlo s počtom alebo postupnosťou sa nedá zobraziť v ukážke a v ukazovateli nákladov stojí viac bodov.

**Úložisko a API.** Každé pravidlo je jedna uložená položka s revíziou a históriou. `GET /api/rules/v2` (každý prihlásený)
uvádza pravidlá s ich stavom, nákladmi a upozorneniami za posledných 7 dní a opisuje polia a limity;
`POST /api/rules/v2/validate` pravidlo skontroluje a vráti jeho kanonickú podobu, náklady a varovania; `POST /api/rules/v2/preview`
povie, čo by pravidlo urobilo za posledných 7 dní uložených dát (počítané pre `ot`, `edge` a `dns`, ak pravidlo nemá podmienku na množstvo alebo na príkazy, odhadované pre
`flow`, nedostupné pre `inbound`, ktorých spojenia sa neukladajú); `PUT` a `DELETE`
`/api/rules/v2/{id}` (správcovia) vytvoria, nahradia a vymažú. Pravidlá sú aj v súbore pravidiel (`rules_v2`) a
import súboru každé pravidlo skontroluje a novší formát odmietne. ID je jeden názov naprieč IT pravidlami, OT pravidlami a týmito.

**Export, import a šablóny.** Jednotkou je jedno pravidlo. *Exportovať pravidlá* (alebo *Exportovať* pri riadku) zapíše súbor `denis.rules/1`, ktorý obsahuje
pravidlá a nič iné: žiadne nastavenia, žiadne výnimky, žiadny token ani heslo; zóna, ktorú pravidlo menuje, cestuje so svojím
názvom. *Importovať pravidlá* číta takýto súbor (alebo celý súbor pravidiel staršej verzie, z ktorého sa čítajú len pravidlá) a najprv
ukáže **plán** s jedným riadkom na pravidlo: *Nové*, *Už existuje, rovnaké*, *Už existuje, odlišné* (s revíziou, ktorú by
nahradilo), *Konflikt* (ID patrí niektorému z vašich IT alebo OT pravidiel) alebo *Nemožno importovať*, každé odmietnutie s dôvodom: viac než 12
podmienok, zoznam s viac než 200 položkami, zóna alebo zariadenie, ktoré tu neexistuje (alebo číslo zóny, ktoré je tu inou
zónou), viac než 25 pravidiel s počtom alebo postupnosťou, viac než 500 pravidiel. Nič sa nemení, kým nezvolíte Import. Všetky tieto pravidlá
spolu smú uvádzať 20 000 hodnôt (adresy, porty, mená; 4.10.1): uloženie, ktoré by pridalo ďalšie, sa odmietne, väčšia sada
uložená predtým ostane, ako je, a môže sa len zmenšovať. Pravidlo, ktoré tu
už je, sa **nikdy nenahradí, pokiaľ to nezvolíte** (nahradiť, importovať ako kópiu alebo vynechať); import nikdy nezapne ani nevypne
existujúce pravidlo a nikdy nezapne *Postupnosti a počty (experimentálne)* (pravidlo, ktoré to potrebuje, sa importuje a hovorí to).
**Každé importované pravidlo príde vypnuté** a nič sa nezapne samo: zapnete ho, keď budete pripravení. Pravidlo, ktoré nahrádza niektoré z
vašich, **si ponecháva stav pravidla, ktoré nahrádza** (zapnuté ostáva zapnuté, takže import nikdy nestratí detekciu);
plán to hovorí pri každom riadku (*Príde vypnuté*, *Zostane zapnuté*) a jednou vetou pod riadkami. Pravidlo zo súboru, ktorého podmienku tento DENIS
nepozná (novší DENIS alebo ručne upravený súbor), sa ukáže ako *Tento záznam nie je pravidlo* **s dôvodom zrozumiteľnými slovami**, napríklad s
názvom podmienky, ktorú nepozná. Podmienky na zariadenie menujú zariadenie jeho číslom, ktoré je v inej inštalácii iné, takže plán pred nimi varuje
a odmieta číslo, ktoré tu neexistuje. *Šablóny* je knižnica hotových pravidiel (verziované `name@n`, napríklad *Vzdialená
plocha na internet*, *Riadiaci systém komunikuje s internetom*, *Priemyselný zápis v noci* a, experimentálne, *Správcovské relácie sa šíria,
potom veľké nahratie*): každá otvorí vyplnený editor s návrhom, ktorý má podmienky a zatiaľ žiadny vlastný názov. Importy a
exporty sa auditujú (`rules.import`, `rules.export`, len ID; ten istý výber najviac raz za účet a hodinu) a cez spravovacie prepojenie patria do rovnakej triedy ako ostatné
zmeny pravidiel (Configure; aj skúšobný beh).

**Súbor, ktorý obsahuje aj nastavenia (4.10.1).** *Importovať zo súboru…* na konci stránky Pravidlá číta aj súbor s váhami, prahmi a
výnimkami. Keď súbor nesie aj vaše vlastné druhy pravidiel, tie nastavenia sa použijú len vtedy, keď zaškrtnete *Použiť aj ostatné
nastavenia tohto súboru*; políčko je vypnuté a plán povie, koľko pravidiel dostane váhu 0, koľko výnimiek príde
a koľko nástrojov vzdialeného prístupu by bolo povolených. Do 4.10.0 sa použili spolu s pravidlami.

![Šablóny: hotové pravidlá, každé otvorí vyplnený editor](../../docs/img/rule-templates.png)

![Plán importu: tri pravidlá, ktoré sa dajú importovať, a jedno, ktoré nie, a veta, že každé importované pravidlo príde vypnuté](../../docs/img/rule-import.png)

**Pravidlá, ktoré posiela váš MSP.** MSP, ktorý spravuje túto inštaláciu, môže poslať súbor `denis.rules/1` (4.4; pozri [Správa MSP](msp-management.md#posielanie-pravidiel-zákazníkom)).
Predvolene je to **vypnuté**: v Nastaveniach, MSP si zvolíte *Nepovolené*, *Spýtať sa ma* (každá sada tu čaká na správcu,
s plánom importu) alebo *Nové pravidlá prevziať hneď; prídu vypnuté* (len nové pravidlá; čokoľvek, čo by nahradilo pravidlo alebo
je v konflikte, stále čaká). Pravidlá prichádzajú v **skupine „Poslané od <MSP>“ v karte Vaše pravidlá**, oddelene od vašich,
každé označené tým, kto ho poslal. Prichádzajú **vypnuté** a nikdy sa nezapnú samy. Každé môžete
zapnúť alebo vypnúť, pozrieť si ho a vymazať a **Vziať späť všetky** vymaže všetko z jednej dodávky; história každého pravidla sa ponecháva.
Nedajú sa upraviť na mieste (exportujte jedno a importujte ho ako kópiu, aby ste mali vlastné). Doručené pravidlo nikdy nenesie reakciu ani
akciu vynucovania, nikdy nemenuje zariadenie ani lokalitu číslom a svoje zóny menuje názvom (použije sa zóna s tým názvom tu;
žiadna alebo dve s tým názvom je odmietnutie). Auditný záznam menuje technika (`rules.import` od `msp:<MSP>:<technician>`, alebo
správcu, ktorý ponuku prijal).

### `segmentation_violation`: prevádzka, ktorú vaše zóny a politiky nedovoľujú

Všetky podrobnosti vrátane toho, ako sa zariadenie zaraďuje do zóny, sú v [Zónach a politikách](segmentation.md); v skratke:

* Potrebuje **zóny a politiky** nastavené na karte *Zóny* a (pre prevádzku medzi vašimi zariadeniami)
  zapnuté **účtovanie východ-západ**, lebo odtiaľ pochádza väčšina prevádzky tohto pravidla. Posudzuje každú
  pozorovanú hranu: záznamy východ-západ, toky (miestne ↔ vonkajšie) aj dekódované priemyselné konverzácie —
  na rozdiel od `it_watch`, ktoré vidí len to posledné.
* Tri príčiny, každá s vlastným skóre: zhodovala sa výslovná politika zón **odmietnuť** (+70); politika **zoznamu povolení** prevádzku
  nepovolila (+ vlastné skóre politiky, predvolene 60); predvolené **odmietnuť** na hranici zóny sa
  prekročilo bez toho, aby to niečo schválilo (+55). Ďalších +15, keď bola prevádzka dekódovaný zapisovací alebo riadiaci príkaz;
  +10, keď je zóna vzdialenej strany hodnotená ako *obmedzená*; +10, keď je zóna blízkej strany hodnotená ako *nedôveryhodná*.
* Politika alebo hranica zóny v **záznamovom režime** vytvorí tú istú udalosť so závažnosťou `info`: uložená, viditeľná v
  Udalostiach a vo vlastných počtoch porušení politiky, nikdy neoznámená — takto sa nanovo zmrazená politika vyskúša
  skôr, než môže niekoho privolať.
* Učenie ho nepotláča (posudzuje sa zaradenie dvojice do zón, nie jej história, rovnaká úvaha ako pri
  `ot_purdue_skip`). Odstup šesť hodín na (klient, protistrana, protokol, port, príčina); nápor voči tomu istému
  klientovi a príčine v jednej dávke sa stane jedným upozornením („a N ďalších“); po šiestich za hodinu pre jedného klienta sa ďalšie
  v tú hodinu uložia so závažnosťou `info`.
* Pridáva sa ku vzoru incidentu `ot_intrusion` a spolu so sieťovým skenom
  (`lan_scan`/`lan_sweep`) na tom istom zariadení začína vlastný vzor `lateral_movement` — pozri [Incidenty](incidents.md).
* `ot_purdue_skip` ostáva presne, ako je: keď existujú zóny podľa úrovne Purdue, OT konverzácia mimo úrovne môže
  vyvolať obe pravidlá. To je očakávané, nie chyba duplicity.

## Priemyselné (OT) pravidlá
Podrobnosti a príklady sú v [príručke OT](ot-guide.md). V skratke:

* `ot_new_conversation`: komunikačná cesta, ktorá počas učenia neexistovala.
* `ot_control_command`: stop/štart, nahratie programu do PLC, reštart. Učenie ho nikdy nepotláča.
* `ot_internet_exposure`: **port bežne používaný priemyselným protokolom**, ktorý prekračuje hranicu siete. Je to
  kontrola podľa čísla portu (pri niektorých z týchto portov sa zvonka obsah nijako potvrdiť nedá), takže znenie hovorí
  „port X (bežne Y)“ a netvrdí, že prevádzka je ten protokol. „Prekračovanie hranice“ znamená opustenie
  monitorovaných podsietí, nie nutne verejný internet: verejná vzdialená adresa dostane 90 („nikdy nesmie prekročiť hranicu
  siete“), iná súkromná sieť (napríklad smerovaná VLAN, ktorú nepokrýva `--mirror-subnet`) dostane 50 („prechádza do
  inej vnútornej siete“). MQTT a CoAP sú z povahy veci cloudové IoT protokoly a dostanú 45 s vlastným znením
  („cloudový IoT protokol, často nešifrovaný“), neberú sa ako priemyselné riadenie. Tok UDP na porte priemyselného protokolu
  výlučne nad TCP (Modbus, S7, OPC UA, IEC 104, MQTT) sa ignoruje, lebo je oveľa pravdepodobnejšie, že ide o prevádzku BitTorrent DHT/peer,
  ktorá na to číslo portu náhodou dopadla, než o samotný protokol. CoAP (UDP 5683) na neverejnú adresu IPv6
  sa ignoruje, lebo zariadenia Matter a Thread ním hovoria lokálne; verejná protistrana sa posudzuje ako predtým. Toky IPv6 (`--ipv6`) sa posudzujú
  rovnako — verejná vzdialená IPv6 dostane 90, unikátna lokálna 50 — a zdieľajú ten istý šesťhodinový odstup na
  zariadenie.
  *Stupne potvrdenia:* tok UDP na čísle priemyselného portu je len **zhoda náhody** (náhodný
  peer-to-peer port kamery dopadol na 3671 alebo 5007), pokiaľ zariadenie nie je priemyselné (PLC, HMI, RTU, výrobca ICS,
  alebo ste ho tak typovali) alebo dekodér ten protokol pre neho nevidel. Takýto tok má skóre 35 (nízke) a zaznamená sa ako
  tichá udalosť (`port_coincidence`) pri náhodnom vysokom porte alebo poskytovateľovi, ktorého zariadenie používa; veľký prvý prenos,
  zásah zo zoznamu hrozieb alebo rizikový port ho nechá vyvolaný. Toky TCP a priemyselné zariadenia si držia 90 / 50. Rezervované
  adresy používané softvérom VPN a proxy (`240.0.0.0/4`, `198.18.0.0/15`, `192.0.0.0/24`) sa nikdy neberú ako „internet“:
  posudzujú sa ako iná vnútorná sieť (50). GE-SRTP (18245), PC Worx (1962) a Niagara Fox (1911) sú
  len nad TCP, ako Modbus a S7.
  *Porty pridané vo 4.3:* Unitronics PCOM (TCP 20256: PLC znetvorené vo vodárňach v roku 2023), Red Lion Crimson
  (TCP 789), Niagara Fox cez TLS (TCP 4911), MELSEC (TCP 5006) a I/O správy EtherNet/IP (len **UDP** 2222:
  TCP 2222 je bežný alternatívny port SSH a neposudzuje sa). Každý sa posudzuje len na vlastnom prenose a len
  pre toto zistenie a priemyselný faktor `inbound_from_public` (+25): DENIS tieto protokoly nedekóduje
  a miestnu konverzáciu po nich nikdy nepomenuje. UDP 34962-34964 protokolu PROFINET uvedené nie sú: ležia v
  linuxovom rozsahu náhodných klientskych portov, takže zistenie len podľa portu by bolo väčšinou nesprávne.
  *Obsah (4.10.1):* keď DENIS prečítal prvé pakety a tie sú jasne iný protokol (SSH, HTTP a každý ďalší, ktorý rozpoznáva
  podľa zdokumentovaného podpisu), zistenie má skóre 35 (nízke) bez ohľadu na stupeň vyššie, jeho text hovorí, čo je obsahom, a
  `tier` je `content_other` s protokolom v `content`. Priemyselné protokoly ho neznižujú a neznižuje ho ani TLS a DTLS (čo beží
  vnútri, nevidno), záznam viacerých spojení ani obsah, ktorý nezodpovedá žiadnemu protokolu, ktorý DENIS pozná.
* `ot_purdue_skip`: dve priemyselné zariadenia komunikujú cez **viac než jednu úroveň Purdue** (riadiaca jednotka priamo s
  kancelárskym počítačom; L1 ↔ L4, L2 ↔ L4, L3.5 ↔ L1…). Potrebuje úroveň Purdue pri oboch zariadeniach v registri. Skóre 50, +15 pri
  zapisovacích či riadiacich príkazoch. Susedné úrovne a DMZ (3.5) vedľa 3 alebo 4 sú v poriadku. Raz na dvojicu za šesť hodín.
* `ot_unexpected_writer`: **telefón, tlačiareň, kamera, IoT prístroj alebo podobné** (podľa typu zariadenia, vrátane vašej
  opravy) posiela zapisovacie alebo riadiace príkazy priemyselnému zariadeniu. Skóre 65, +15 pri riadiacich príkazoch.
  Inžinierske notebooky typované ako *počítač* toto pravidlo zámerne neposudzuje.
* `ot_write_escalation`: cesta, ktorá z priemyselného zariadenia **vždy len čítala**, začne doň **zapisovať**: tak sa
  monitorovacie spojenie mení na riadiace. Skóre 60, +10 pre priemyselný cieľ, +15 pri riadiacich
  príkazoch. Nikdy počas obdobia učenia; raz na dvojicu za šesť hodín (nastaviteľné). Keď sa upozornenie nedá uložiť,
  jeho zápisy sa vrátia späť, takže ďalší zápis ho vyvolá znova. Pod minimálnym skóre (reštartované obdobie učenia)
  sa prvý zápis oznámi raz, takže sa uloží ako udalosť info.
* `ot_goose_conflict`: ten istý **riadiaci blok GOOSE** podľa IEC 61850 (jeho názov `gocbRef`) sa zverejňuje z **dvoch
  rôznych zdrojových MAC adries** naraz: falošný alebo podstrčený zverejňovateľ (GOOSE nemá overovanie
  bez IEC 62351) alebo zdvojené zariadenie. Skóre 60, +15, keď je jedna adresa lokálne spravovaná (vymyslená),
  +10, keď obe patria rôznym výrobcom, +10, keď sa novší zverejňovateľ objavil za poslednú hodinu.
  Upozornenie sa zaraďuje pod **novšieho** zverejňovateľa a ukazuje obe adresy, ich výrobcov, obe APPID a
  riadiaci blok. Identitou je *názov* riadiaceho bloku, nie APPID: APPID ako 0x0000 či 0x0001 sú
  predvolené hodnoty výrobcov, ktoré zdieľa veľa IED. **Duplikát PRP** (ten istý rámec cez dve LAN) nesie jednu zdrojovú adresu
  a je jedným zverejňovateľom; rámce HSR sa nedekódujú. Obaja zverejňovatelia museli byť počutí v posledných ~50 minútach, takže
  IED vymenené za nový hardvér nekoliduje, keď je staré vypnuté. Blok, ktorý obe adresy už
  zverejňovali počas obdobia učenia (a lehoty dobiehania dekodéra po aktualizácii), je základným profilom lokality a nikdy
  neupozorní; reštart DENIS tento profil zabudne, takže trvalý duplikát môže upozorniť ešte raz (výnimka na
  upozornenie alebo nižšia váha ho utíši). Revízia konfigurácie a príznak simulácie sa ukazujú ako dôkaz
  a neboduju sa. Raz na novšieho zverejňovateľa za šesť hodín (nastaviteľné, spoločné s `ot_write_escalation`). Potrebuje
  rámce GOOSE na zrkadle (pozri [príručku OT](ot-guide.md#prevádzka-vrstvy-2-goose-sampled-values-profinet)).
* `ot_new_function` *(4.3)*: cesta, ktorú sa DENIS **naučil** (klient, riadiaca jednotka, protokol), použije priemyselnú
  **funkciu, ktorú nikdy predtým nepoužila**: Modbus „write multiple registers“ na ceste, ktorá čítala a zapisovala len jednotlivé
  registre, novú službu S7 alebo CIP. Skóre 30 (nízke), +25, keď okno, ktoré ju prinieslo, obsahovalo aj zápisy alebo
  riadiace príkazy (55, stredné). *Učenie:* cesta sa posudzuje, až keď lokalita prekročila obdobie učenia,
  dekodér protokolu lehotu dobiehania po aktualizácii **a samotná cesta je stará aspoň jedno obdobie učenia**
  (predvolene 24 h): cesta, ktorá sa objaví neskôr, sa prvý deň potichu učí vlastné funkcie. Cesta, ktorá
  zatiaľ nezaznamenala žiadnu funkciu, zašifrovaná cesta a cesta, ktorej zoznam funkcií je plný (32 názvov), sa neposudzujú.
  Riadiaci príkaz a nahranie programu z PLC na ceste sa nechávajú pravidlám `ot_control_command` a `ot_program_upload`. Najviac
  jedno upozornenie na cestu za hodinu; funkcia prvýkrát použitá v tej hodine sa naučí. *Falošné poplachy:* zriedkavé údržbové
  funkcie (ročné stiahnutie receptu ako zápisy do registrov). Každá funkcia upozorní raz, potom sa naučí.
* `ot_program_upload` *(4.3, nikdy potichu)*: klient **kopíruje program z riadiacej jednotky**: nahranie z PLC cez S7comm
  (funkcie 0x1d-0x1f) alebo nahranie domény IEC 61850 MMS (29-31). Krádež logiky alebo prvý krok postupu „nahrať, zmeniť,
  stiahnuť späť“. Skóre 70 (vysoké), keď tento klient nahráva z tejto riadiacej jednotky prvýkrát, 45, keď to už robil alebo
  počas obdobia učenia. Raz na klienta, riadiacu jednotku a protokol za hodinu. *Falošné poplachy:* inžiniersky
  softvér porovnávajúci online a offline program („porovnať“, „nahrať do projektu“) alebo zálohovací nástroj; po
  prvom upozornení má takáto stanica skóre 45. Nahratia S7comm-plus (S7-1200/1500 s TIA Portal) sa nevidia: v tomto
  protokole sa nahratie nedá odlíšiť od čítania.
* `ot_concurrent_masters` *(4.3, nikdy potichu)*: **dvaja rôzni klienti do desiatich minút zapisujú (alebo riadia) to isté
  priemyselné zariadenie** a aspoň jeden z nich nie je jeho **zavedeným zapisovateľom** (klient, ktorého cesta k
  zariadeniu už predtým zapisovala a je stará aspoň jedno obdobie učenia). Cudzí nadradený systém zapisujúci vedľa pravého SCADA
  vyzerá presne takto. Skóre 65, +15 pri riadiacich príkazoch. Dvaja zavedení zapisovatelia (redundantná dvojica SCADA, dve
  operátorské stanice) nikdy neupozornia; kým sa lokalita učí, nič sa nevyvolá. Raz na zariadenie a dvojicu zapisovateľov
  za šesť hodín. Pamätá sa najviac 20 000 zariadení a 4 nedávni zapisovatelia na zariadenie. *Falošné poplachy:* zámerne
  pridaná druhá operátorská stanica alebo inžiniersky notebook: upozorní prvý deň, potom je zavedená.
* `ot_identity_changed` *(4.3, nikdy potichu)*: priemyselné zariadenie vo vlastnej identifikačnej odpovedi **ohlási inú revíziu firmvéru,
  sériové číslo, produkt alebo výrobcu** než predtým: EtherNet/IP ListIdentity,
  IEC 61850 MMS Identify, PROFINET I&M0, identifikácia zariadenia Modbus (funkcia 43/14, vedená podľa unit id, takže brána
  odpovedajúca za niekoľko sériových zariadení nikdy nie je „jedno zariadenie, ktoré sa mení“). Skóre 65 za novú revíziu, 75 za iné
  sériové číslo, produkt, objednávacie číslo alebo výrobcu (odpovedá iné fyzické zariadenie), +10, keď sa zmenilo viac polí.
  Počíta sa len odpoveď v rámci, ktorý neprešiel cez router (smerovaný rámec nesie MAC routera).
  Prvá odpoveď zariadenia sa naučí, neposudzuje; nič sa nevyvolá, kým sa lokalita učí alebo je
  dekodér v lehote dobiehania. Raz na zariadenie a pole za deň; zariadenie, ktoré odpovedá striedavo dvoma hodnotami,
  kolektor hlási najviac raz za päť minút. *Falošné poplachy:* plánované aktualizácie firmvéru a výmeny
  zariadení. Identity S7comm (SZL) a BACnet sa neposudzujú.
* `ot_recon` *(4.3)*: zariadenie **sa pýta priemyselných zariadení, kto sú**: čítanie identifikácie zariadenia Modbus (43) alebo
  report server id (17), požiadavka EtherNet/IP ListIdentity, BACnet Who-Is či Who-Has, požiadavka MMS Identify,
  vyhľadávanie OPC UA alebo čítanie zoznamu stavu systému Siemens S7 (SZL). Skóre 65, keď sa pýta **piatich alebo viac priemyselných
  zariadení do desiatich minút**, +10, keď začalo identifikovať zariadenia za poslednú hodinu; 45 za **prvú
  identifikačnú požiadavku** zariadenia, ktoré žiadnu nikdy neposlalo. *Učenie:* zariadenia, ktoré identifikovali iné počas
  obdobia učenia (a zariadenie, ktoré s tým začalo, kým bol dekodér jeho protokolu v lehote dobiehania), sú
  počas prvého obdobia učenia naučenými objaviteľmi, s najväčším počtom zariadení, ktorých sa pýtali do desiatich
  minút; potom naučený objaviteľ upozorní len vtedy, keď sa pýta viac zariadení než to (server SCADA alebo
  nástroj na inventúru majetku si ponechá rutinné prehľadávania potichu). Zariadenie, ktoré začne identifikovať po období učenia,
  sa posudzuje hneď. Zaraďuje sa pod pýtajúce sa zariadenie. Raz na zariadenie za hodinu. *Obmedzenia:* vysielaná požiadavka (BACnet
  Who-Is do celého segmentu, vysielanie ListIdentity) nie je konverzácia a nevidí sa; pamätá sa najviac 16 zariadení na
  klienta a desať minút, 10 000 klientov a 10 000 objaviteľov. *Falošné poplachy:* inventarizačný nástroj
  alebo nový server SCADA: pridajte preň výnimku pravidla.
* `ot_cross_cell` *(4.3)*: **zapisovací alebo riadiaci príkaz medzi dvoma zariadeniami, ktorých hodnoty „Zóna / bunka“ v registri sa
  líšia** (porovnané orezané a bez ohľadu na veľkosť písmen), keď o dvojici nerozhoduje žiadna politika zón: dvojicu, ktorú pravidlo zón povoľuje
  alebo odmieta, preberá `segmentation_violation`. Skóre 55, +15 pri riadiacich príkazoch. *Učenie:* kým sa lokalita učí,
  nič sa nevyvolá, a cesta, ktorá zapisovala predtým a je stará aspoň jedno obdobie učenia, je naučená (centrálne HMI,
  ktoré obsluhuje dve linky), takže upozorní len nový zapisovateľ naprieč bunkami. Potrebuje bunku vyplnenú pri oboch
  zariadeniach. Raz na dvojicu za šesť hodín.
* `ot_new_protocol` *(4.3)*: priemyselné zariadenie **obsluhuje alebo používa protokol, ktorý nikdy nepoužilo**: nový priemyselný
  protokol vo svojich dekódovaných konverzáciách (PLC, ktoré začne popri S7 odpovedať na Modbus), alebo IT službu v
  prevádzke východ-západ (FTP, SSH, Telnet, HTTP(S), SMB, RDP, VNC, SNMP, TFTP, WinRM, MS-RPC, TeamViewer, AnyDesk,
  RustDesk; potrebuje účtovanie východ-západ alebo zrkadlo). Skóre 50, +15, keď nová obsluhovaná služba je
  služba vzdialenej správy. *Učenie:* pre každé zariadenie sa priemyselné protokoly učia jedno obdobie učenia
  od prvej konverzácie, ktorú toto pravidlo vidí (konverzácie uložené pred aktualizáciou sa počítajú ako naučené), IT
  služby jedno obdobie učenia od prvého záznamu východ-západ; lokalita a dekodér protokolu musia mať za sebou
  obdobie učenia a lehotu dobiehania. Každá trojica (zariadenie, obsluhovaný alebo používaný, protokol) upozorní raz a potom sa naučí. Zaraďuje sa
  pod zariadenie. *Falošné poplachy:* aktualizácia firmvéru, ktorá pridá webové rozhranie. Najviac 20 000 zariadení.
* `ot_remote_access_path` *(4.3)*: **RDP, VNC, TeamViewer, AnyDesk alebo RustDesk dosiahne zariadenie v riadiacej bunke**:
  východ-západ zo zariadenia na úrovni Purdue 4 alebo vyššej na zariadenie na úrovni 2 alebo nižšej (skóre 70; obe úrovne musia byť v
  registri), alebo spojenie z internetu, ktorého handshake sa dokončil, na zariadenie na úrovni 2 alebo nižšej či na
  priemyselné zariadenie bez úrovne (skóre 80). Ktorákoľvek rodina adries. Bez učenia (ide o dvojicu a
  úrovne, ako pri `ot_purdue_skip`); raz na cieľ, zdroj (IPv4 /24, IPv6 /48 alebo klient) a port za šesť
  hodín. *Na čom stojí (4.10.0):* hovorí to pole `basis` a zhrnutie. Spojenie z internetu sa
  posudzuje so záznamom toku toho istého spojenia: RDP alebo VNC, ktorého prvé pakety sú RDP alebo VNC, je „rozpoznané podľa
  obsahu“ (`basis` `content`, `protocol` `rdp` alebo `vnc`; TeamViewer a RustDesk podľa ich podpisov typu najlepší odhad:
  `content_best_guess`). Spojenie, ktorého obsah je RDP alebo VNC, sa počíta **na ktoromkoľvek porte**, nielen na vlastnom porte nástroja,
  a obsah nástroj pomenuje skôr než port (VNC na porte 3389 sa hlási ako VNC); `port` je potom port,
  ktorý spojenie použilo. Podpis typu najlepší odhad (TeamViewer, RustDesk) sa počíta len na vlastnom porte toho nástroja: samotný najlepší odhad
  nikdy nevyvolá toto vysoké upozornenie. Keď sa prečítali prvé pakety toho jedného spojenia a sú iný protokol, **žiadne upozornenie** sa nevyvolá
  (`inbound_from_public` spojenie stále hlási); to isté, keď sa prvé pakety na porte TeamViewera alebo RustDesku
  prečítali a nie sú ten nástroj (DENIS nevyvolá upozornenie na TeamViewer, kým TeamViewer nerozpozná; skutočný
  TeamViewer, ktorého prvé pakety vyzerajú inak než podpis typu najlepší odhad, sa nezachytí, kým ho zachytenie v laboratóriu
  nepotvrdí). TLS na RDP porte 3389 (RDP so zabezpečením TLS alebo neskoršie okno takého spojenia) a na portoch AnyDesk a HTTP
  na WebSocket porte RustDesku 21118 sú odhady podľa portu, ktoré hovoria, že obsah je TLS alebo HTTP (`protocol` `tls` alebo `http`).
  Inak, aj keď záznam môže obsahovať viac spojení (`partly_read`), keď sa prvé pakety na 3389 alebo 5900 prečítali a nezodpovedajú ničomu (prázdna požiadavka o spojenie od skenera sa
  nerozhodne ako RDP a stále vyzerá ako pokus o RDP), keď program, ktorý ich čítal, podpis neobsahuje
  (agent starší než 4.10.0: aktualizujte agentov) a vždy pri prevádzke východ-západ (DENIS jej obsah
  nečíta), je upozornenie odhad podľa portu: skóre ostáva 70 / 80 a zhrnutie končí „(port guess)“. *Falošné poplachy:* relácia podpory výrobcu cez schválenú cestu: pridajte
  výnimku pravidla.
* `ot_write_rate` *(4.3)*: cesta **zapisuje viac než päťnásobne oproti svojej najväčšej hodine za posledných 14 dní** a aspoň
  100-krát za hodinu podľa hodín. Skóre 55, +10 pri viac než 20-násobku (a aspoň 500). *Učenie:* pre každú cestu
  najväčší počet zápisov v jednej hodine podľa hodín pre každý z posledných 14 dní; cesta sa posudzuje, keď ju toto pravidlo pozná
  jedno obdobie učenia a lokalita a dekodér sú zrelé. Známa cesta, ktorá za posledných 14 dní nič nezapísala (mesačná
  dávka), nemá hodinu na porovnanie a upozorní od 500 zápisov za hodinu. Hodina, ktorá upozornila, sa tiež
  naučí: nová stála rýchlosť (zmena receptu, ktorá ostáva) upozorní raz. Naučené rýchlosti sa ukladajú každých desať
  minút a po reštarte sa načítajú. Raz na cestu za šesť hodín. Najviac 20 000 ciest.
* `ot_offhours_command` *(4.3)*: **zapisovací alebo riadiaci príkaz priemyselnému zariadeniu mimo prevádzkového rozvrhu
  deklarovaného pre jeho lokalitu** (stránka Pravidlá, podrobnosti pravidla: dni, začiatok a koniec v čase lokality; koniec pred začiatkom
  prechádza cez polnoc, rovnaký začiatok a koniec znamenajú celý deň). Čas lokality je časové pásmo lokality (stránka Lokality), inak
  tohto servera. Skóre 60, +15 pri riadiacich príkazoch. **Pre lokalitu bez rozvrhu nerobí nič.** Nič sa neučí,
  takže upozorňuje aj počas obdobia učenia. Raz na dvojicu za hodinu. *Falošné poplachy:* plánované nočné práce alebo
  automatická nočná úloha: pridajte pre odosielateľa výnimku pravidla. Sviatky sa nepoznajú.
* `ot_exception_burst` *(4.3)*: zariadenie **do desiatich minút odmietne 20 alebo viac požiadaviek na jednej ceste** (odpovede
  s výnimkou Modbus), viac než trojnásobok najväčšieho počtu, ktorý tá cesta za posledných 14 dní vyprodukovala v desaťminútovom úseku.
  Skóre 45, +10 pri 200 a viac. Tak vyzerá skúšanie registrov a fuzzing; rovnako aj nesprávne nastavené HMI, ktoré sa
  po prvom upozornení naučí. Posudzuje sa, keď toto pravidlo pozná cestu jedno obdobie učenia. Raz na cestu za
  hodinu. Potrebuje kolektor verzie 4.3 alebo novší (starší agenti nehlásia odmietnuté požiadavky).
* **Zápis alebo vymazanie programovej oblasti Omron FINS** *(4.3)* je riadiaci príkaz: dostáva sa do `ot_control_command` ako
  nahratie programu do PLC cez S7.
* `ot_command_watch`: **vaše vlastné OT pravidlá** pre konkrétne príkazy alebo pre **akúkoľvek komunikáciu** zo zariadenia, ktoré nesmie komunikovať s riadiacou jednotkou (aj keď je šifrovaná): pozri [príručku OT](ot-guide.md#ot-pravidlá) a [Šifrovanú prevádzku](ot-guide.md#šifrovaná-prevádzka-kto-s-kým-komunikuje-je-stále-vidno).

## Zistenia: pretrvávajúce problémy s opravou

Upozornenia sú udalosti; **zistenia** (karta *Zistenia*, `GET /api/findings`) sú stavy, ktoré platia, kým
ich neopravíte, takže po oprave samy zmiznú. Zariadenia s tým istým problémom sa zoskupujú do jedného
zistenia, každé s tým, prečo na ňom záleží a čo robiť.

| Zistenie | Závažnosť | Význam |
|---|---|---|
| `lost_device_online` | vysoká | zariadenie, ktoré ste označili ako *stratené* alebo *ukradnuté*, bolo videné za posledných 7 dní (okamih, keď sa objaví, je tiež upozornenie `lifecycle_device_seen`) |
| `kev_software` | vysoká | služba ohlasuje verziu softvéru, ktorá je v rozsahu zraniteľnosti zo zoznamu zneužívaných od CISA ([nižšie](#verzie-softvéru-koniec-podpory-a-známe-zneužitia)) |
| `telnet_open` | vysoká | otvorený Telnet |
| `ai_server_open` | stredná | server AI na zariadení povedal, čo je, a na požiadavku na svoju úvodnú stránku odpovedal bez toho, aby žiadal prihlásenie ([nižšie](#servery-ai-ako-zistenia)) |
| `rdp_open`, `vnc_open`, `ftp_open`, `mysql_open`, `winbox_open` | stredná | dosiahnuteľné rizikové služby vzdialeného prístupu a údajov |
| `eol_software` | stredná | služba ohlasuje verziu, ktorej podpora skončila |
| `retired_device_online` | stredná | *vyradené* zariadenie je stále v sieti |
| `critical_no_owner` | stredná | dôležitosť vysoká či kritická, ale nie je zadaný vlastník |
| `smb_open`, `mqtt_open` | nízka | zdieľanie súborov na zariadení, ktoré nie je počítač; otvorený MQTT broker |
| `eol_soon` | nízka | služba ohlasuje verziu, ktorej podpora sa skončí do 90 dní |
| `ai_server_present` | nízka | server AI na zariadení povedal, čo je |
| `ot_no_purdue_level` | nízka | priemyselné zariadenie bez úrovne Purdue |
| `unidentified` | nízka | neznámy typ a nezadaný názov |
| `warranty_expired` / `warranty_expiring` | nízka / info | podľa dátumu záruky, ktorý ste zadali |
| `cert_expired` / `cert_expiring` | stredná / nízka | certifikát TLS vypršal alebo vyprší do 30 dní ([sonda služieb](#certifikáty-a-webové-stránky-voliteľné), predvolene vypnutá) |
| `weak_tls` | stredná | port TLS stále prijíma TLS 1.0/1.1 alebo šifry RC4, 3DES, NULL, exportné či anonymné (sonda služieb) |
| `cert_self_signed` | info | port TLS predkladá certifikát podpísaný sám sebou (sonda služieb) |
| `critical_unmanaged` | stredná | zariadenie s vysokou alebo kritickou dôležitosťou je vo vašom nástroji MDM alebo ochrany koncových bodov *nespravované* alebo *zlyháva* (pokrytie kontrol; nikdy z *no match*, *ambiguous*, *unknown* ani *off*) |
| `not_vulnerability_scanned` | nízka | skener zraniteľností nemá sken zariadenia alebo je jeho posledný sken starší než limit (pokrytie kontrol) |
| `coverage_unmatched` | info | DENIS nevie zariadenie vyhľadať vo vašich nástrojoch: žiadny použiteľný názov alebo názov zdieľaný s iným zariadením či záznamom. Upratovanie, nie medzera |

Zvažujú sa len zariadenia videné za posledných 7 dní a zariadenia so stavom *náhradné*, *vyradené*, *stratené*
alebo *ukradnuté* sa kvôli vystaveným službám neupomínajú. Zistenia o expozícii pochádzajú zo skenu portov, takže sa objavia
len pri zariadeniach, ktoré boli skenované (nikdy pri priemyselných zariadeniach).

### Servery AI ako zistenia

Od 4.11.0 je server AI, ktorý **sám povedal, čo je**, trvalým zistením, takže „ktoré servery AI bežia v mojej sieti“
je jeden zoznam. Dnes je to **Ollama**, ktorá na jednoduchú požiadavku na porte 11434 odpovie svojím menom a
prihlasovanie nemá: `ai_server_present`, a `ai_server_open`, lebo port odpovedá bez neho. DENIS si pýta iba úvodnú
stránku: či sa modely za ňou dajú používať bez prihlásenia, nie je známe (proxy môže úvodnú stránku prepustiť a zvyšok
chrániť). Číslo portu obvyklé pre server AI ani názov stránky zistenie nevytvoria; ostáva to riadkom v okne
zariadenia. Priemyselné zariadenia žiadne nedostanú.

Sken, ktorý nedostane odpoveď, kým je port otvorený, nedokazuje nič: zistenie ostáva, hovorí „v poslednom skene
nevidené“ a pracovná položka k nemu ostáva otvorená. Zmizne, keď sken nájde port zatvorený alebo tam dostane inú
odpoveď, napríklad od proxy, ktoré žiada prihlásenie. Agent starší než 4.11.0 nevie odlíšiť inú odpoveď od žiadnej,
takže za ním zistenie zmizne iba vtedy, keď je port zatvorený. Server AI, ktorý tam patrí, sa pre dané zariadenie
akceptuje ako každé iné zistenie.

## Certifikáty a webové stránky (voliteľné)

V *Nastavenia* → **Zachytávanie** → **Certifikáty a webové stránky** môže správca zapnúť **sondu služieb**
(predvolene vypnutá; denne alebo týždenne). Pripája sa len na porty, ktoré sken portov **už našiel otvorené** — nikdy nehľadá
nové — na miestnych zariadeniach, ktorých sa sken smie dotknúť: nikdy priemyselné zariadenie, vylúčený rozsah, zariadenie videné
len cez vzdialeného agenta ani vôbec nič, keď DENIS beží s `--passive-only` alebo je jeho ARP sweep
vypnutý (*iba počúvať*).

* **Porty TLS** (443, 465, 636, 993, 995, 2376, 5001, 5986, 6443, 8006, 8443, 9443, 10250): jeden bežný handshake TLS 1.2/1.3
  prečíta certifikát (subjekt, vydavateľ, platnosť, či sa podpísal sám) a protokol a šifru; dva
  krátke handshaky navyše sa pýtajú, či by služba stále súhlasila s TLS 1.0/1.1 alebo s RC4, 3DES, NULL, exportnými
  či anonymnými šiframi, a zatvárajú sa hneď, ako odpovie. Zariadeniu, ktoré hovorí len TLS 1.0, sa certifikát
  stále prečíta (pred TLS 1.3 sa posiela nešifrovaný); keď certifikát nedal žiadny z nich, ešte jeden handshake sa spýta
  so staršími šiframi TLS 1.2 (4.10.1).
* **Webové porty** (80, 3000, 8000, 8080, 8888 a 443, 5001, 8006, 8443, 9443 cez TLS): jedno `GET /`, číta sa najviac 64 kB
  a ponechá sa `<title>` stránky. Presmerovania sa nikdy nesledujú.

Každé spojenie má krátky časový limit, naraz sa sonduje najviac osem zariadení s prestávkou medzi spojeniami
jedného zariadenia a najviac 1 024 zariadení na beh; pri väčšom počte začne ďalší beh po poslednom zariadení, ktoré predchádzajúci
sondoval, takže sa postupne dostane na každé, a zariadenie, ktoré sa do behu nezmestilo, si ponecháva skorší výsledok. To, čo sa
vráti, sa uchováva ako obyčajný text v paneli zariadenia (*Certifikáty a webové stránky*) a napája štyri zistenia vyššie.
Vypnutie sondy odstráni to, čo našla, a port, ktorý sa zavrie, stratí výsledok pri ďalšom behu. Zariadenie, na ktorom
neodpovedal vôbec žiadny port (zaneprázdnené, reštartuje sa), si ponecháva skorší výsledok, kým znova neodpovie. Certifikát sa len číta, nikdy sa mu nedôveruje: cez
tieto spojenia sa neposiela nič okrem `GET /`.

## Verzie softvéru: koniec podpory a známe zneužitia

Keď DENIS skenuje porty zariadenia, číta aj to, čo služby hovoria o sebe: **banner**, ktorý server SSH (22), FTP (21)
alebo SMTP (25) pošle pri pripojení, a hlavičky **`Server` / `X-Powered-By`** webového servera na portoch 80, 8000,
8080 alebo 8888. Je to jedno obyčajné spojenie navyše na každý otvorený port týchto druhov (pri webových serveroch požiadavka `HEAD /`);
nikdy sa to nerobí pri priemyselných zariadeniach ani vylúčených rozsahoch, ktoré sa vôbec neskenujú. Bannery sa uchovávajú ako obyčajný text
(riadiace znaky odstránené, najviac 200 znakov) a zobrazujú sa v paneli zariadenia.

**Rozšírené bannery** (Telnet 23, MySQL/MariaDB 3306, SMB 445, MSSQL 1433) sa čítajú rovnako, po jednom alebo dvoch spojeniach
navyše, len pre port, ktorý sken už našiel otvorený — predvolene zapnuté, `--no-extended-banners` ich vypne
správcovi, ktorý by sa na tieto konkrétne porty radšej vôbec nepripájal. Banner Telnetu a zostavenie Windows z SMB (čítané
z výzvy NTLMSSP v SMB2 Session Setup, rovnaká technika ako `smbclient`/`smb-os-discovery` v nmap) a zostavenie SQL
Servera z MSSQL (z výmeny TDS PRELOGIN) sa uchovávajú ako dôkaz v paneli zariadenia; pozdrav MySQL/MariaDB dáva skutočný
produkt a verziu ako tie nižšie. Čísla zostavení Windows/SQL Server sa (zatiaľ) neporovnávajú s dátami o dátumoch podpory ani s
CVE — to potrebuje iný druh mapovania než produkty so sémantickou verziou nižšie.

Z banneru DENIS vezme **produkt a verziu** (OpenSSH, Dropbear, nginx, Apache HTTP Server, PHP, OpenSSL, lighttpd,
IIS, Exim, ProFTPD, vsftpd, MySQL, MariaDB) a spýta sa na ne dve otázky. **Žiadna verzia v banneri znamená žiadne tvrdenie.**

* **Je táto verzia ešte podporovaná?** (`eol_software`, `eol_soon`.) Z [endoflife.date](https://endoflife.date): dátumy
  podpory pre nginx, Apache HTTP Server, PHP, OpenSSL, Exim a ProFTPD, predvolene obnovované týždenne (Nastavenia → Dáta →
  Verzie softvéru).
  Vydanie, ktorého dátum uplynul, je zistenie; to, ktoré skončí do 90 dní, je nízke. OpenSSH, lighttpd, vsftpd, Dropbear,
  MySQL a MariaDB nemajú zabudované zverejnené dátumy podpory, takže sa takto nikdy neposudzujú.
* **Je v rozsahu zraniteľnosti, ktorú niekto zneužíva?** (`kev_software`.) Z katalógu CISA *Known Exploited
  Vulnerabilities*, s dotknutými rozsahmi verzií z NVD a skóre pravdepodobnosti zneužitia od FIRST.org EPSS, keď už
  bol jeho súbor stiahnutý; zahrnuté sú len CVE, ktorých rozsahy v NVD sú čisté a o jednom produkte. Dodáva sa ako
  **krátky zoznam
  s vysokou istotou**, nie tisíc CVE skenera, a dá sa rozšíriť dvoma spôsobmi v Nastavenia → Dáta → Verzie
  softvéru:
  * **Aktualizovať teraz** stiahne aktuálny katalóg CISA naživo, vyhľadá rozsahy v NVD a stiahne skóre EPSS pre tie isté
    rozpoznávané produkty vyššie; vedľa je automatická obnova, predvolene zapnutá ako obnova dátumov podpory
    (môže trvať minútu-dve, lebo NVD obmedzuje rýchlosť na CVE; ak nechcete tieto tri stránky kontaktovať, vypnite ju
    tam). Od 4.11.0 beží **denne** tam, kde tieto nastavenia neboli nikdy uložené; inštalácia, ktorá ich niekedy
    uložila, si interval ponechá, aj týždenný, kým tam nezvolíte *Denne*. NVD sa pýta iba na CVE, ktoré je v zozname
    nové, ktorého riadok CISA zmenila alebo ktorého posledná odpoveď je mesiac stará.
    Obnova sa zlúči s predchádzajúcim zoznamom: CVE, ktorého vyhľadanie v NVD tentoraz zlyhalo
    (časový limit alebo odmietnutá požiadavka), si ponechá predchádzajúcu položku, a obnova, ktorá by zoznam vyprázdnila alebo ho zmenšila
    pod polovicu, kým vyhľadávania zlyhávali, sa odmietne a predchádzajúci zoznam ostáva v používaní. Naraz beží jedna obnova;
    stlačenie **Aktualizovať teraz** počas behu to povie. Živá položka, ktorú dodaný zoznam už má (to isté CVE
    a produkt), sa počíta raz.
  * **Vlastné CVE**: pridajte ručne (ID CVE, produkt, názov, dátum, presná verzia alebo rozsah) pre softvér, pre ktorý DENIS
    ešte dáta nedodáva, alebo ktorý chcete mať označený skôr než v ďalšom vydaní. Porovnáva sa presne ako zoznam
    vyššie. Zhoda s vašou vlastnou položkou hovorí „na vašom vlastnom zozname“ a nie „na zozname CISA“ (4.11.0).

Riadok importovaného výsledku skenera s CVE sa porovnáva s **celým** katalógom CISA, aj s položkami, pre ktoré DENIS
nemá rozsah verzií (4.11.0; predtým iba s krátkym zoznamom). Katalóg sa dodáva s DENIS, takže to funguje aj na
inštalácii, ktorá sa nikdy nepripája von; platí novší z dodaného a obnoveného. Na CVE sú tri odpovede: *v zozname*
(CISA, s dňom pridania, dňom, dokedy treba podľa CISA konať, a s tým, čo žiada; alebo na vašom vlastnom zozname), *nie
je v zozname*, k dátumu údajov, ktorý sa ukazuje, a *nedá sa určiť*, keď sa uložený zoznam nepodarilo prečítať.
Položka z vášho vlastného zoznamu sa nikdy nepripisuje CISA. Na konzole zákazníka, ktorú hostíte, stojí „zoznam vášho
poskytovateľa“, bez názvu, ktorý ste položke dali; zákazník nevidí zoznam ani poznámky k nemu a nemôže ho meniť.

Keď obnova prinesie CVE, ktoré už menujú skôr uložené zistenia, DENIS vydá **jedno oznámenie** so zraniteľnosťami a
zariadeniami (správcom, raz pre každú verziu katalógu).

**EPSS** (FIRST.org) hovorí, aká je pravdepodobnosť, že sa zraniteľnosť v najbližších 30 dňoch zneužije. DENIS sťahuje
**jeden súbor so skóre všetkých CVE** (asi 3 MB, z `epss.empiricalsecurity.com`, ktoré FIRST uvádza ako jeho miesto),
v rovnakom intervale ako zoznam vyššie a nikdy nie častejšie; nikdy sa nepýta na jednotlivé CVE, takže sa nikto
nedozvie, ktoré máte. Skóre sa s DENIS nedodávajú: do prvého stiahnutia žiadne nie sú. Majú vlastný prepínač (4.11.0),
ktorý ide s prepínačom zoznamu, kým ho nenastavíte. Sťahovanie, ktoré je prerušené, priveľké alebo má iný tvar, nič
nezmení a na stránke Stav sa počíta ako neúspešný beh. Skóre sa ukazuje s dňom súboru. Je to kontext: zistenie
nevytvára a nízke skóre nikdy neznižuje zistenie, ktoré je na zozname CISA.

Každé zistenie uvádza pre každé zariadenie, čo sa prečítalo a čo to znamená (produkt, verzia, rad vydania a jeho koncový dátum, alebo
CVE a jeho názov; „používa sa v kampaniach ransomvéru“, kde to CISA hovorí).

**Zhodu čítajte ako „skontrolujte to“, nie ako verdikt.** Distribúcia (Ubuntu, Debian, Red Hat…) často opraví chybu bez zmeny
čísla pôvodnej verzie, takže banner, ktorý menuje distribúciu, je podľa toho formulovaný („možno je opravená“). Služba môže
tiež ohlasovať verziu, ktorá v skutočnosti nie je nainštalovaná. *Skontrolovať znova* zariadenie znova oskenuje, znova
prečíta banner a
povie, či stále ohlasuje tú verziu; *Akceptovať toto riziko…* funguje ako pri každom zistení.

**Odkiaľ dáta pochádzajú a ako sa uchovávajú.** `data/vulndata.json` sa dodáva vnútri DENIS (jeho dátum je v *Nastaveniach* →
*Dáta* → **Verzie softvéru**). Zostavuje ho `tools/build-vulndata.py` (potrebuje `curl`), ktorý si môžete spustiť sami: stiahne tri
zdroje, CVE ponechá len vtedy, keď sú jeho rozsahy verzií jednoznačné, a zapíše súbor, ktorý si môžete prečítať a zaradiť do repozitára. Kanál CISA s upozorneniami
výrobcov obsahuje len tie najnovšie, preto prebudovanie ponechá staršie z predchádzajúceho súboru (najviac 2000, najstaršie
idú prvé). Dátumy
podpory môže **obnovovať aj konzola** z endoflife.date, týždenne (predvolene zapnuté; správca to môže
vypnúť) alebo na požiadanie; zoznam známych zneužívaných sa obnovuje z CISA, NVD a FIRST.org, denne alebo ako ste to
nastavili (vyššie). Kontaktuje to štyri
verejné stránky a o vašej sieti sa neposiela nič.
DENIS nikdy nikam neposiela verziu ani názov zariadenia, aby ich vyhľadal.

## Prispôsobenie pravidiel vašej sieti

Na stránke **Pravidlá** (správcovia):

* **Váha, minimálne skóre a prahové hodnoty**, ako predtým. Každé pravidlo má tiež **Upozorniť až od skóre**: pod ním sa to
  pravidlo iba zaznamená, nech je globálne minimum akékoľvek. Medzi novými nastaveniami sú veľkosť náporu a okno
  `new_device_burst`, odstupy opakovania OT pravidiel a koľko úrovní Purdue od seba sa počíta ako preskočenie. Pravidlá služieb AI
  majú dve (4.8.0, obe **najlepší odhad**): `ai_upload_mb` (predvolene 20 MB poslaných jednej službe AI jedným zariadením za
  deň) a `ai_upload_big_mb` (predvolene 200 MB: vyšší prah, ktorý platí aj pre službu označenú ako Povolené); pozri
  [`upload_to_ai_service`](#upload_to_ai_service-veľké-nahratie-do-služby-ai-potrebuje---flows-a-pasívne-dns). Rozhodnutia pre jednotlivé služby AI
  nie sú nastavením pravidla: sú to [vaše politiky](ai-visibility.md#vaša-politika-pre-jednotlivé-služby-ai).
* **Výnimky**, pre jednotlivé pravidlá: pozri [Výnimky](#výnimky) nižšie.
* **Stlmiť toto pravidlo pre toto zariadenie…**, priamo na upozornení (jeho dialóg podrobností, pod **Viac**; správcovia; pred 4.6.0 sa volalo
  *Nikdy na to znovu neupozorňovať* a v starších poznámkach *Pridať výnimku*): pridá správnu výnimku presne pre toto
  upozornenie bez návštevy stránky Pravidlá a v tom istom kroku upozornenie potvrdí. Najprv sa spýta: formulár hovorí, že
  neskoršie upozornenia pravidla pre toto zariadenie sa **neukladajú ani nepočítajú** (na rozdiel od *Toto je normálne*, ktoré ich
  uchováva potichu), pýta sa na dôvod (predvyplnený samotným upozornením) a na zaškrtnutie. Čo pridá, závisí od pravidla: výnimku na
  úrovni zariadenia pre bežné pravidlo, ktorá končí po čase zvolenom vo formulári (**30 dní**, **90 dní**, predvolene vybrané,
  **1 rok** alebo **bez vypršania**); upozorňujúce zariadenie pridané do vlastných výnimiek daného IT pravidla (`it_watch`); alebo **odosielateľ**
  (kto príkaz poslal, nie nutne zariadenie, pod ktoré sa upozornenie zaraďuje; formulár ho menuje) pridaný medzi povolených
  odosielateľov daného OT pravidla (`ot_command_watch`). Keď sa odosielateľ nedá s istotou určiť, napríklad keď bola
  jeho hardvérová adresa rozdelená na dve zariadenia, nič sa nepridá a formulár to povie. Vlastné výnimky IT alebo OT
  pravidla **nemajú vypršanie** (overené v kóde: tieto
  zoznamy sa neposudzujú podľa dátumu ukončenia) a formulár to hovorí namiesto ponuky voľby. Pred 4.6.0 potvrdenie
  nazývalo výnimku trvalou, hoci výnimka bežného pravidla končila po 90 dňoch.
* **OT pravidlá** ([príručka OT](ot-guide.md#ot-pravidlá)): povedzte DENIS, na ktoré príkazy upozorňovať, pre
  ktoré ciele a od ktorých odosielateľov nikdy.

*Obnoviť všetko na predvolené* vráti váhy, prahové hodnoty a minimálne skóre na predvolené a **ponechá** vaše
výnimky a pravidlá (sú to vaše údaje, nie ladenie). Od 4.5.0 tiež ponechá vypnuté pravidlo, ktoré ste medzi
novými pravidlami označili ako skontrolované, a pravidlo, ktoré vypla aktualizácia 4.4.1, keď sa skončila jeho skúška („N pravidiel, ktoré ste nechali vypnuté, ostáva vypnutých“):
predtým ich obnovenie zapínalo. API `DELETE /api/rules` robí to isté (pred 4.5.0 odstraňovalo aj výnimky,
rozvrhy a ostatné nastavenia).

Vymazanie jedného z vašich pravidiel odstráni aj jeho výnimky, takže neskoršie pravidlo s tým istým ID začína čisté a export pravidiel
tejto inštalácie sa vždy znova importuje (starší súbor, ktorý také pravidlo ešte menuje, sa importuje s kľúčom
uvedeným ako ignorovaný). Keď dvaja ľudia upravujú to isté pravidlo, druhé uloženie sa odmietne s vetou „this rule was changed since you
opened it“ namiesto prepísania prvého; pravidlo medzitým vymazané sa otvoreným editorom nevráti.

**Pravidlo vytvorené novším DENIS** (po návrate na staršiu verziu, napríklad pravidlo `denis.rule/2` na 4.4) je
uvedené navrchu stránky Pravidlá a **ponechané nedotknuté**: žiadne uloženie ho nevymaže ani nezmení a jeho ID nemôže
obsadiť nové pravidlo. Keď samotné uložené nastavenia pravidiel zapísal novší DENIS a nedajú sa prečítať, detekcia beží na
predvolených hodnotách, stránka to hovorí a DENIS odmieta cez ne uložiť, kým sa znova neaktualizuje.

## Výnimky

Výnimka hovorí jednému pravidlu, aby o niečom mlčalo. Od 4.4 má každá výnimka vypršanie, dôvod, rozsah a
údaj o poslednej zhode a všetky sú v jednom zozname (**Pravidlá → Výnimky**, s filtrami).

![Zoznam výnimiek: jedna, ktorá čoskoro končí, jedna vypršaná zobrazená sivo a jedna bez dátumu ukončenia](../../docs/img/rule-exceptions.png)

* **Rozsah.** **Zariadenie** (podľa mena), **typ zariadenia**, **štítok**, **sieť** (`10.0.5.0/24`) alebo **lokalita** (každé zariadenie
  jednej lokality; miestna sieť sa počíta ako lokalita). Ktorýkoľvek z prvých štyroch sa dá aj **obmedziť na lokalitu**, takže „kamery“ môžu
  znamenať kamery jednej pobočky. Pri priemyselných upozorneniach sa počíta aj **odosielajúce** zariadenie, takže výnimka inžinierskej
  stanice utíši jej riadiace príkazy. Vyňaté upozornenie sa vôbec neuloží.
* **Dôvod.** Povinný pri každej novej výnimke, najviac 200 znakov (čo z toho robí normálne?). Rýchla cesta z upozornenia
  ho vyplní samotným upozornením.
* **Vypršanie.** Formulár ponúka **30 dní**, **90 dní** (predvolené), **1 rok** alebo **bez vypršania**. Výnimka prestáva
  platiť **v** sekunde svojho vypršania. Potom sa **zobrazuje sivo ako „vypršala ...“** a **DENIS ju nikdy nevymaže**:
  obnovíte ju (nové vypršanie počítané od teraz, jeden auditný záznam) alebo vymažete (jediný spôsob, ako zmizne, jeden auditný záznam).
  Kým je vypršaná, upozornenie, ktoré by pokryla, sa vyvolá ako zvyčajne a posúdenia hovoria **výnimka vypršala**
  s jej menom, namiesto toho, aby mlčali. Stránka Pravidlá ukáže malý riadok, keď výnimky končia do 14 dní alebo skončili.
* **Kto a kedy.** Výnimka zaznamenáva, kto ju vytvoril a kedy. DENIS to vypĺňa sám podľa účtu, ktorý
  ju ukladá, pri každom spôsobe vytvorenia (formulár, `PUT /api/rules`, import s dôvodom, návrh Ask DENIS); požiadavka
  nemôže menovať iného tvorcu ani zvýšiť údaje o poslednej zhode a zoznam poslaný späť ponecháva to, čo je uložené. Vytvorenie si vyžaduje oprávnenie ako vždy (správca;
  vzdialené prepojenie potrebuje triedu Configure); voľby vypršania nepridávajú žiadny ďalší krok. Správca obmedzený
  na niektoré lokality môže pridávať, obnovovať a mazať len výnimky lokalít, ktoré smie meniť (výnimku lokality alebo zariadenia na
  takej lokalite), a vidí len tie z lokalít, ktoré smie čítať; výnimka, ktorá lokalitu nemenuje, je pre čitateľa všetkých lokalít.
* **Posledná zhoda.** Každá výnimka ukazuje, kedy naposledy utíšila upozornenie a koľko ich utíšila. DENIS počíta v pamäti
  a údaje zapisuje do databázy **najviac raz za minútu**, v jednom riadku pre všetky výnimky (nikdy jeden zápis na
  upozornenie a nikdy samotné pravidlá), takže reštart môže stratiť najviac poslednú minútu počítania.
* **Čo výnimka nemení.** Výnimka správcu stále zahadzuje upozornenia svojho pravidla, ako vždy.
  „Toto je normálne“ ([nižšie](#toto-je-normálne-a-ako-je-každé-pravidlo-užitočné)) stále nikdy nemôže utíšiť pravidlá, ktoré nesmú byť potichu, bez ohľadu na rozsah
  či vypršanie. Tieto rozhodnutia sú uvedené vedľa výnimiek, len na čítanie.
* **Staré súbory.** Súbor pravidiel, export alebo uložené nastavenie spred 4.4 sa importuje nezmenené: jeho výnimky nemajú
  vypršanie ani dôvod, zobrazujú sa ako **bez vypršania** a platia presne ako predtým. Import nepýta dôvod pre
  výnimku v starom tvare (súbor nesúci `format_version`, ktorý tento DENIS číta, je import a výnimka v ňom
  len s druhom, hodnotou a poznámkou sa ponechá tak; tá s vlastným dôvodom si ponechá dôvod a vypršanie, ale
  jej tvorcom je účet, ktorý ju importuje, a údaje o poslednej zhode začínajú od nuly); každá iná *nová* výnimka poslaná cez
  `PUT /api/rules` bez dôvodu sa odmietne a bez `expires_at` dostane 90 dní. Export nesie každé
  nové pole vrátane údajov o poslednej zhode; od 4.6.2 import cez `PUT /api/rules` neberie tvorcu
  ani údaje zo súboru.
* **API.** `GET /api/rules/exceptions?rule=&kind=&site=&state=&text=` (`state` je `active`, `expiring` na najbližších 14 dní,
  `expired` alebo `no_expiry`; `site=local` je miestna sieť; výnimka, ktorá lokalitu nemenuje, platí pre každú lokalitu a je uvedená pri každej) uvádza každú výnimku, ktorú volajúci smie čítať, s `id`, `rule`,
  `kind`, `value`, `site`, `reason`, `expires_at`, `state`, `created_by`, `created_at`, `last_matched_at` a `match_count`,
  a `summary`, koľko ich končí alebo vypršalo. `POST /api/rules/exceptions` jednu vytvorí (`rule`, `kind`, `value`, voliteľné
  `site` a `note`, povinný `reason` a `expires_in_days`, `expires_at` alebo `no_expiry: true`);
  `POST /api/rules/exceptions/{id}/renew` obnoví; `DELETE /api/rules/exceptions/{id}` vymaže. Každé zapíše auditný záznam
  `rules.exception_add`, `rules.exception_renew` alebo `rules.exception_delete`.

## Overenie opravy a akceptovanie rizika

Každé zistenie na stránke **Zistenia** má dve tlačidlá.

**Skontrolovať znova** (editori a správcovia) sa pozrie znova a odpovie pre každé zariadenie:

| Odpoveď | Význam |
|---|---|
| **Opravené** | pri otvorenom porte: DENIS zariadenie práve oskenoval a port je zatvorený. Pri zistení z registra (bez vlastníka, neposúdené, záruka…): register to už neukazuje. |
| **Stále prítomné** | práve oskenované a port je stále otvorený, alebo to register stále ukazuje |
| **Neodpovedalo** | zariadenie na sken neodpovedalo (môže byť vypnuté), takže *nič nie je potvrdené*: tiché zariadenie sa neberie ako „opravené“ |
| **Vylúčené zo skenov** | adresa je v rozsahu `--exclude`: DENIS ju nikdy neskúša |
| **Neskenované** | priemyselné zariadenia sa **nikdy** neskenujú (skontrolujte zariadenie a upravte jeho porty ručne); alebo tento DENIS nemôže skúšať (režim prehliadača `denis serve` alebo `--passive-only`), v takom prípade to povie |

Čerstvý zoznam portov sa zapíše aj do registra. Môžete overiť jedno zariadenie (tlačidlo *Overiť* v zozname akceptovaných)
alebo každé zariadenie zistenia.

Zistenie tiež ukazuje **Videné v incidente č. 12** pre každý [incident](incidents.md#súvisiace-zistenia), v ktorom sa niektoré z jeho zariadení
objavilo (stále otvorený alebo aktívny za posledných 30 dní). Je to odkaz, nie stav: vyriešenie incidentu nezatvorí
zistenie a oprava zistenia nezatvorí incident.

**Akceptovať toto riziko…** (len správcovia, lebo je to rozhodnutie o riziku) odstráni vybrané zariadenia zo zistenia a
zaznamená, kto ho akceptoval, kedy, **prečo** (povinné: to číta audítor) a na ako dlho (30, 90, 180 dní, rok,
alebo do odvolania). Akceptované riziká sú uvedené pod zisteniami s dátumom ukončenia (zvýraznený, keď je
do dvoch týždňov) a kedykoľvek sa dajú **odvolať**. Po uplynutí času sa zistenie samo znova počíta. Rozhodnutie
existuje len, kým existuje problém: ak je zariadenie opravené, položka hovorí *problém zmizol*.

**Akceptované riziká sa sledujú** (raz za hodinu, na pozadí):

* **Varovania pred koncom**: udalosť `risk_expiring` (nízka závažnosť, takže môže ísť do vašich kanálov notifikácií) 14 dní
  a znova 3 dni pred koncom rozhodnutia a `risk_expired`, keď skončilo a znova sa počíta.
* **Niečo nové pod starým rozhodnutím**: rozhodnutie platí pre celé zistenie na danom zariadení, aj pre zraniteľnosť alebo
  produkt, ktorý sa tam objaví neskôr. Keď sa to stane, udalosť `risk_changed` (stredná závažnosť) a záznam v audite
  (`risk.changed`, vykonal *system*) raz pomenujú, čo je nové; samotné rozhodnutie zostáva, kým ho nezmení človek.
* **Opätovné kontroly**: raz denne DENIS znova oskenuje akceptované zistenia *otvorených portov* (len tieto zariadenia, nikdy priemyselné
  a len keď konzola vie skenovať), takže oprava sa všimne bez toho, aby niekto stlačil *Overiť*.
* **Problém zmizol**: udalosť `info` `risk_gone` a auditný záznam (`risk.gone`, od *system*), keď problém už
  neexistuje. Rozhodnutie sa nikdy neodvoláva automaticky: to ostáva na človeku. Ak sa problém vráti
  a znova zmizne, znova sa to poznačí.
Akceptovanie sa zapisuje do [auditného záznamu](tour.md#auditný-záznam-správcovia) (`risk.accept` / `risk.revoke`, s
dôvodom) a akceptované riziká sa objavujú v **uložených hláseniach** a ako `denis_accepted_risks` v `/metrics`. API:
`GET/POST /api/risk-acceptances`, `DELETE /api/risk-acceptances/{id}`, `POST /api/findings/{id}/verify` (pozri
[referenciu API](api.md)). Vymazanie zariadenia alebo *vymazať všetky dáta* odstráni jeho akceptované riziká.

## Keď je detekcia preťažená

Každé pravidlo sa meria. Keď je jedno pravidlo oveľa pomalšie než jeho rozpočet (viac než štvornásobne, v troch z posledných šiestich
behov), spomaľuje celú detekciu a potom môže zachytávanie strácať pakety. Čo vtedy DENIS urobí, je **vaša voľba**
(stránka Pravidlá, **Nastavenia pre všetky pravidlá**, **Ochrana výkonu**; menia ju správcovia a zapisuje sa do auditu):

* **Pozastaviť pravidlo, ktoré preťažuje detekciu** (predvolené pre novšie vstavané IT pravidlá a pre vaše vlastné IT pravidlá):
  to jedno pomalé pravidlo sa preskočí, všetky ostatné bežia a nič sa nedeje potichu: Stav hovorí, ktoré pravidlo bolo pozastavené a
  prečo, stránka Pravidlá ho označí **Pozastavené: príliš pomalé**, správcovia dostanú notifikáciu (najviac jedna na pravidlo za šesť hodín) a
  auditný záznam to zaznamená. Po 30 minútach DENIS skúsi pravidlo znova na malej práci a keď sú tri behy za sebou dosť rýchle,
  **samo sa obnoví** (tiež zaznamenané v audite); pravidlo, ktoré je znova pomalé, čaká dlhšie, aj po reštarte. Správca ho môže kedykoľvek znova zapnúť
  cez **Spustiť znova** v podrobnostiach pravidla alebo v Stave, Pravidlá detekcie.
* **Nechať bežať všetky pravidlá a akceptovať, že sa môžu stratiť pakety:** nič sa nepozastaví, na pravidlo sa len upozorní
  a strata paketov sa hlási v Stave a notifikáciou.

**Priemyselné pravidlá** majú vlastné nastavenie a predvolene *len upozorniť*: pozastavené priemyselné pravidlo prestane sledovať vašu
priemyselnú sieť, takže DENIS ho pozastaví, len ak to po silnom upozornení zvolíte.

**Niektoré pravidlá sa nikdy nepozastavujú**, nech zvolíte čokoľvek, len sa na ne upozorní: každé pravidlo, ktoré sa nikdy nestlmuje (zoznam hrozieb,
cudzí DHCP a router advertisements, zmeny DHCP, prehľadávania, segmentácia, zmeny odtlačku, zmenená brána
a priemyselné pravidlá príkazov a zápisov), bezpečnostne kritické priemyselné pravidlá (`ot_program_upload`,
`ot_concurrent_masters`, `ot_identity_changed`), `dns_threat_domain`, `threat_list_domain`, `threat_list_url`, `threat_list_address`, `inbound_then_fetch`, `mac_flood`, `llmnr_nbns_responder` a pravidlá, z ktorých sa skladajú,
a každé vstavané pravidlo verzie 4.2 a staršie. Úplný zoznam, čísla a metriky sú v
[Prevádzke](operations.md#keď-sa-pravidlo-pozastaví-alebo-je-detekcia-preťažená). Strata paketov z preťaženia sa hlási:
Stav ju ukazuje a keď sa prevádzka stratila, kým detekcia výrazne zaostávala, pošle sa vysoká notifikácia.

## Potvrdzovanie a falošné poplachy

**Potvrďte** upozornenie po vybavení, voliteľne s dôvodom (*vyriešený*, *falošný poplach*, *očakávané
správanie*). Prestane sa počítať do rizika zariadenia (a môžete dať *Späť*). Voľba *falošný poplach* alebo
*očakávané správanie* ponúkne pridať zodpovedajúcu výnimku v tom istom kroku. Viacero upozornení sa dá zaškrtnúť a
potvrdiť naraz a rovnaký druh upozornenia opakovaný pre to isté zariadenie sa zbalí do jedného riadka, ktorý môžete rozbaliť.
Pri opakujúcom sa neškodnom vzore radšej znížte váhu pravidla alebo zvýšte `--min-score`, než aby ste upozornenia
ignorovali. Opakovania potláčajú odstupy, takže upozornenie nie je záplava.

## Toto je normálne a ako je každé pravidlo užitočné

V dialógu upozornenia **Toto je normálne…** (editori a správcovia) zatvorí upozornenie ako očakávané správanie a
neskoršie podobné upozornenia drží mimo zoznamu. Vyberiete, ako široko (*toto pravidlo na tomto zariadení*; *toto zariadenie a tento cieľ*;
*všetko bežné na tomto zariadení*) a na ako dlho (predvolene 90 dní, 1 až 365), s voliteľnou poznámkou. Správca
celej inštalácie (nie správca lokality, nie API token) môže zvoliť aj **Bez vypršania
(len administrátori)** (4.6.2): konzola potom varuje, že taká výnimka skryje neskoršie upozornenia toho istého druhu natrvalo,
kým ju niekto neodstráni v *Pravidlá → Potlačené cez „Toto je normálne“*, kde je uvedená ako *Bez vypršania*. Nič sa
nemaže: pokryté upozornenia sa ukladajú ako tiché položky s dôvodom a tým, kto výnimku vytvoril, **Zobraziť tiché** ich
uvádza a denný prehľad aj počítadlá ich počítajú. Nikdy nepokrýva to, čo musí byť vždy videné: upozornenia o nárokoch na adresu a
nových zariadeniach, rizikový port, adresu zo zoznamu hrozieb, veľký prenos, vaše vlastné pravidlá (tie majú vlastné výnimky)
a priemyselné upozornenia s vysokou závažnosťou; voľba pre celé zariadenie nikdy nepokrýva žiadne priemyselné ani vysokozávažné upozornenie. Správca
odstráni výnimku v *Pravidlá → Potlačené cez „Toto je normálne“* a vypršaná sa zastaví sama.

![Toto je normálne: ako široko a ako dlho](../../docs/img/this-is-normal.png)

DENIS tiež počíta pre každé pravidlo a deň, čo sa stalo s každým upozornením: koľko ich bolo vyvolaných, ponechaných potichu, vybavených
(*vyriešený*, *falošný poplach*, *očakávané*), automaticky zatvorených alebo zaradených do incidentu a koľko po týždni
nikto neskontroloval. **Pravidlá → Aké užitočné je každé pravidlo** ukazuje posledných 30 alebo 90 dní s odkazom na CSV. Uchovávajú sa len počty (žiadne
adresy), 400 dní, v tomto systéme; nikam sa nič neposiela. Pravidlo, z ktorého sa vyvolalo aspoň 20 upozornení a konalo sa na menej
než desatine z nich, dostane návrh: zvýšiť prah, obmedziť ho na profil alebo presunúť do prehľadu. „Konalo sa“ znamená zatvorené
ako vyriešené; upozornenie, na ktoré sa nikto nepozrel, sa nepočíta ako falošný poplach.

![Aké užitočné je každé pravidlo](../../docs/img/rule-outcomes.png)

API: `POST /api/alerts/{id}/normal`, `GET /api/rules/normal/suppressed`, `GET /api/rules/outcomes` (a `.csv`); pozri
[referenciu API](api.md). Nastavenia, ktoré samy držia rutinné upozornenia potichu, sú v
[Upozorňovaní](alerting.md#čo-denis-necháva-potichu).

## Skúšobné behy (odstránené vo 4.4.1)

DENIS 4.4.0 vedel dať pravidlo do *skúšky*: posudzovalo sa ako zvyčajne a jeho upozornenia sa len počítali. Od 4.4.1 **skúška nie je**: pravidlo je zapnuté
alebo vypnuté, s jedným prepínačom na každom riadku, a to, čo je zapnuté, posudzuje a vyvoláva upozornenia. Prepínač má tak jeden význam.

* **Pravidlo, ktoré bolo v skúške pri štarte 4.4.1, sa vypne** (vstavané pravidlo dostane váhu 0, vlastné sa uloží vypnuté), raz,
  s jedným záznamom v auditnom zázname (`rules.trial_ended_by_update`) a **jednou notifikáciou v centre notifikácií, ktorá pravidlá menuje**.
  Je vypnuté, nie zapnuté, lebo pravidlo v skúške nikdy neposlalo upozornenie: potichu ho zapnúť by spustilo notifikácie, incidenty a
  reakcie, s ktorými nikto nesúhlasil. Zapnite ho prepínačom, keď ho chcete. Nič sa nestratí: záznamy o tom, čo by sa vyvolalo, ostávajú
  uložené ako bežné záznamy a denné počty ostávajú v počtoch *Aké užitočné je každé pravidlo* (stĺpec `trial` v jeho CSV
  ostáva s hodnotami dní pred 4.4.1).
* **API.** `PUT /api/rules/trial/{rule}` a `PUT /api/rules/trial-default` odpovedajú `410 Gone` (*Trials were removed in 4.4.1; turn
  the rule on or off instead.*); `GET /api/rules/trial` odpovedá prázdny zoznam. Kľúče `trial` a `trial_default` v `PUT
  /api/rules` sa prijímajú a **ignorujú** (odpoveď ich uvádza ako `ignored`), takže súbor pravidiel exportovaný 4.4.0 sa stále importuje.
  Posúdený dôvod `trial` ostáva ako slovo pre históriu starých údajov (*skúška (pred 4.4.1)*).

## Nové pravidlá vo vydaní

Vydanie môže priniesť nové pravidlá. Na inštalácii, ktorá už existovala, **pravidlo, ktoré je v tomto vydaní nové, prichádza
vypnuté**: nič neposudzuje a nepočíta sa ako zapnutá detekcia, kým ho nezapnete. Je to zámer:
nové pravidlo nikdy nezačne nečakane vyvolávať upozornenia. Nové pravidlo nemá vlastnú sekciu ani stav čakania: je
vo svojej skupine medzi ostatnými pravidlami, **vypnuté**, a nesie malú značku.

![Filter Nové vo 4.4.0 so svojím pruhom: Zapnúť všetky, Zapnúť odporúčané, Označiť všetko ako skontrolované a značka pri každom novom pravidle medzi ostatnými v jeho skupine](../../docs/img/rules-new.png)

* **Značka.** **Nové vo 4.4.0** (vydanie, ktoré ste nainštalovali, ako ho uvádza zoznam zmien) za názvom pravidla, s
  **Odporúčané** vedľa, keď má pravidlo málo falošných poplachov. Značka zmizne, keď **pravidlo zapnete** (jeho prepínačom alebo
  *Zapnúť všetky*) alebo ho **označíte ako skontrolované** (*Označiť ako skontrolované* v jeho podrobnostiach alebo *Označiť všetko ako skontrolované*), a už sa
  nikdy nevráti; pravidlo, ktoré znova vypnete, ju znova nedostane. Pravidlo, ktoré príde v neskoršom vydaní, nesie značku toho vydania.
* **Filter a pruh.** Filter **Nové vo 4.4.0 (n)** ukazuje len pravidlá, ktoré značku stále nesú, a jeden riadok
  nad zoznamom hovorí **s verziou 4.4.0 prišlo n nových pravidiel a sú vypnuté**, s tromi tlačidlami: **Zapnúť všetkých n**, **Zapnúť m
  odporúčaných** a **Označiť všetko ako skontrolované** (to len odstráni značky; nič sa nezapne). Každé odpovie notifikáciou,
  ktorá má **Späť**. Štítok aj pruh zmiznú s poslednou značkou. Divák vidí vetu bez tlačidiel. Na novej
  inštalácii pruh znie *The 2 recommended rules of 4.4.0 are on. 10 more are off.*
* **Rozhoduje prepínač.** Zapnutie nového pravidla jeho prepínačom ho zároveň zapne a zaznamená rozhodnutie (v audite ako
  `rules.new_accept` s `mode: "switch"`); vo 4.4.0 prepínač pravidla, ktoré ešte čakalo, odpovedal *zapnuté* a nič nezmenil,
  čo 4.4.1 opravuje.
* **Notifikácia.** Prehľad ukazuje *4.4.0 brought n new rules. They are off.* s odkazom *Skontrolovať ich* (na filter, aj
  `#rules/new`) a denný prehľad hovorí *n new rules of 4.4.0 are off until you turn them on.* Obe zmiznú s poslednou značkou.
* **Nová inštalácia** má *odporúčané* nové pravidlá zapnuté; ostatné sú vypnuté ako pri aktualizácii. Databáza sa počíta
  ako nová, keď ju vytvorilo zostavenie, ktoré pozná túto sadu pravidiel (jej inštalačný záznam nesie `rule_set` 4.4 alebo novší, aj v
  predbežnom zostavení, ktoré má ešte verziu 4.3.0); každá iná databáza je aktualizácia. Prvý štart toto rozhodnutie zapíše
  raz (nastavenie `rules.intake`), takže sa neskôr nemôže zmeniť.
* **Odporúčané pravidlá novej verzie zapnúť samo** (*Nastavenia pre všetky pravidlá*, **predvolene vypnuté**). Keď je to zapnuté,
  odporúčané pravidlá, ktoré verzia prinesie, sa zapnú samy, raz, s auditným záznamom (`rules.new_auto`); ostatné
  ostávajú vypnuté. Bez tohto nastavenia **sa za vás nezapne nič**.

Pod kapotou má nové pravidlo, o ktorom nikto nerozhodol, váhu 0 (rovnako ako vypnutie) a pravidlo sa vôbec
nespúšťa, keď má vlastný riadok záťaže spracovania (nemeria sa a v Stave sa nezobrazuje ako bežiace). Rozhodnutie len zaznamená
rozhodnutie (nastavenie `rules.intake` a `rules.accepted_version`, keď už nič nenesie značku); pravidlo sa spustí pri ďalšom
obnovení pravidiel, do niekoľkých sekúnd. Pravidlo, ktoré ste sami nastavili na váhu 0, ostáva vypnuté. Pravidiel, ktoré nie sú nové, sa
to nijako nedotýka.

API: `GET /api/rules` nesie `since`, `recommended`, `new`, `never_quiet`, `paused` a `impact` pri každom pravidle a
`new_rules` (`{version, release, total, off, recommended_off, origin}`) navrchu; `GET /api/rules/new` (každý prihlásený čitateľ) uvádza
nové pravidlá s ich stavom (`waiting`, `on`, `off`); `POST /api/rules/new/accept` s `{mode: all|recommended|ids|reviewed|undo, ids?}`
(`all` zapne každé nové pravidlo, `recommended` odporúčané, `ids` menované, `reviewed` odstráni značky a nič nezapne, `undo` vezme
späť rozhodnutie: pravidlá sú znova nové a vypnuté; `trial` sa odmietne s 400 *trials are no longer offered*, `off` je starý názov pre
`reviewed`) a `PUT /api/rules/new/auto` s `{enabled}` (správca; trieda Configure na vzdialenom hlavnom serveri). Audituje sa ako
`rules.new_accept`, `rules.new_reviewed` a `rules.new_auto_setting`. Pozri [referenciu API](api.md).

## Záťaž spracovania

![Riadky stránky Pravidlá: pravidlo pozastavené ochranou pred preťažením so Spustiť znova, pravidlo, ktoré upozorní vždy, a nové pravidlo so značkou a podrobnosťami](../../docs/img/rules-row.png)

**Záťaž spracovania** je, koľko zo svojho časového rozpočtu pravidlo použilo pri posledných kontrolách na tomto počítači. Každé pravidlo má rozpočet na kontrolu
(jedno okno prevádzky alebo jeden zápis inventára): *Nízke* znamená menej než desatinu, *Stredné* menej než polovicu, *Vysoké* polovicu alebo viac. *Zatiaľ
nezmerané* znamená, že pravidlo od štartu DENIS nebežalo (vypnuté pravidlo sa nespúšťa); *Nemeria sa* je pravidlo, ktoré beží na časovači každých pár
sekúnd, nie na prevádzke, a nestojí takmer nič. Slovo je na **každom** riadku pravidla, s nápovedou, ktorá dáva čísla
(*0,4 ms z 1 ms na kontrolu*) a hovorí, keď sa pravidlo meria spolu s inými toho istého prechodu (pravidlo verzie 4.2 alebo staršie zdieľa
prechod so susedmi a vaše vlastné pravidlá jedného druhu zdieľajú jeden údaj). Nahrádza stĺpec *Cost* zo 4.4.0, ktorý bol
*triedou* nákladov, na ktorú sa pravidlo postavilo, zobrazovanou len pri nových pravidlách; údaj sa teraz meria a je pre všetky rovnaký.

Pravidlo, ktoré je ďaleko nad rozpočtom, spomaľuje celú detekciu; čo vtedy DENIS urobí, sa nastavuje v *Ochrana výkonu* v
*Nastavenia pre všetky pravidlá* (pozri [Keď je detekcia preťažená](#keď-je-detekcia-preťažená)). Pravidlo, ktoré ochrana pozastavila, ostáva
**zapnuté** vo vašich nastaveniach, ukazuje značku **Pozastavené: príliš pomalé** a v podrobnostiach tlačidlo **Spustiť znova**. Tie isté údaje, v
milisekundách, sú v Stave pod *Pravidlá detekcie*; slovo počíta server (`impact` v `GET /api/rules`:
`{word: low|medium|high|not_measured|not_timed, budget_micros, measured_micros, shared_with}`).

## Čo by sa tým zmenilo

Skôr než uložíte **váhu**, **minimálne skóre**, **výnimku** alebo **stav** pravidla (zapnuté, vypnuté), DENIS vie povedať,
čo by rovnaká zmena urobila s upozorneniami za posledných 30 dní, napríklad: *Za posledných 30 dní by to bolo
vyvolalo 12 upozornení namiesto 40 (o 28 menej, z toho 2, na ktoré ste reagovali).* Je to čítanie: nič nemení a nikdy
neblokuje uloženie.

* **Kde sa objavuje.** Malé políčko *Čo by sa tým zmenilo?* pod váhou a *Upozorniť až od skóre* pravidla (aj
  keď použijete tlačidlá *Tichšie / Normálne / Hlasnejšie*), pod všeobecným minimálnym skóre, pod formulárom, ktorý pridáva
  výnimku (hneď ako vyberiete, čo vyňať, pred stlačením *Pridať*), a v dialógu uloženého vlastného pravidla,
  keď ho vypínate. Chvíľu počká po poslednom stlačení klávesu, pýta sa po jednej otázke,
  ukazuje *Kontrolujem posledných 30 dní…*, kým pracuje, a hovorí *Could not check what this would change*, ak zlyhá.
* **Čo počíta.** Upozornenia vyvolané v okne a upozornenia, ktoré by boli, rozdiel, koľko z
  odstránených ste **spracovali** (potvrdil ich človek, sú súčasťou incidentu alebo incidentu, na ktorý sa reagovalo;
  upozornenie zatvorené časom sa nepočíta ako spracované), tri zariadenia, ktorých sa zmena dotkne najviac, a údaj na deň.
* **Prečo je presný.** Upozornenie sa ukladá so svojím pravidlom, zariadením, časom a skóre po váhe pravidla a
  minimálne skóre a výnimky sa uplatňujú na jedinom mieste, kde sa upozornenie ukladá. Takže uložené skóre, škálované
  novou váhou voči platnej váhe a posúdené voči novému minimu alebo výnimke presne tak ako cesta upozornenia,
  dá to, čo by sa vyvolalo. Dve výhrady, povedané v konzole: platná váha v čase starého upozornenia sa
  považuje za dnes uloženú váhu (nastavenia nemajú históriu), takže skóre sa na hranici môže líšiť o jeden bod; a
  uložená udalosť, ktorú dnešné nastavenia nevysvetlia (napríklad sa medzitým zmenilo všeobecné minimum), sa **počíta tak, ako
  bola**, a hlási sa ako *nezodpovedá dnešným nastaveniam*, takže zmena, ktorá nič nemení, vždy dá uložené počty.
* **Čo netvrdí.** Nevidí to, čo sa nikdy neuložilo. Zmena, ktorá **zvyšuje** počet upozornení (vyššia váha, nižšie
  minimum, odobratie výnimky, zapnutie pravidla), môže počítať len udalosti, ktoré sa uložili, takže hovorí *aspoň* a
  že je to dolná hranica. **Odstránenie výnimky** sa nedá simulovať vôbec (to, čo skryla, sa nikdy neuložilo), a
  rovnako ani **parameter** detektora (prah, okno): ten závisí od toho, čo sa DENIS o každom
  zariadení naučil, a to sa s každým upozornením neuchováva. Pri nich odpoveď povie priamo a neuvedie **žiadne číslo**. Pravidlo, ktoré je vypnuté
  a v histórii nemá nič, to povie namiesto toho, aby ukázalo 0.
* **Hranice.** Číta sa najviac 30 dní a 50 000 uložených udalostí, od najnovších, po stránkach; ak limit zastaví prechod, políčko
  povie, ako ďaleko späť čísla siahajú. Počítajú sa len upozornenia lokalít, ktoré smiete čítať (divák obmedzený na niektoré lokality
  vidí len tie), a volanie nič nezapisuje (test ho spúšťa na databáze otvorenej len na čítanie).

API: `POST /api/rules/what-if` s `{change, days?, site?}`, kde `change` je jedno z
`{kind: "weight", rule, value}`, `{kind: "min_score", rule?, value}` (bez `rule`: všeobecné minimum; `value: null` odstráni
vlastné minimum pravidla), `{kind: "exception", rule, scope: {kind, value}}`, `{kind: "exception_remove", rule}`,
`{kind: "mode", rule, state: "on"|"off"}` (`"trial"` sa už neponúka) alebo `{kind: "param"}`. Môže ho volať každý prihlásený čitateľ (rola viewer;
API tokeny v oblasti *alerts*; trieda Configure na vzdialenom hlavnom serveri, ako skúšobný beh). Pozri
[referenciu API](api.md).

## Prečo upozornilo a prečo nie

O pravidle sa ľudia pýtajú dve otázky: *prečo som toto dostal?* a *prečo toto neupozornilo?* DENIS odpovedá na obe z toho, čo
rozhodol, bez pridania práce na každý paket. Práca sa robí tam, kde sa rozhoduje, nikdy na paket ani na záznam.

![Dialóg upozornenia s otvorenou časťou Prečo ste to dostali a blok Oznámenia s jedným riadkom na kanál (obrázok spred 4.6.0, keď sa časť volala Why you got this)](../../docs/img/alert-why.png)

* **Prečo ste to dostali.** Upozornenie vyvolané vo 4.4 alebo neskôr nesie vo svojich podrobnostiach nastavenia, ktoré sa naň vzťahovali: váhu
  pravidla, minimálne skóre a odkiaľ pochádza (vlastné pravidla, to pre všetky pravidlá alebo štandardné), či boli
  zapnuté tiché upozornenia a profil ticha zariadenia, skontrolované výnimky (menované, najviac osem, s
  počtom zvyšných) a koľko rozhodnutí *Toto je normálne* sa skontrolovalo. Od 4.6.0 ich okno upozornenia ukazuje v
  zatvorenej časti **Skóre a podrobnosti pravidla** (do 4.6.0 **Prečo ste to dostali**, vedľa **Prečo toto skóre**), pod
  *Ako ho pravidlo posúdilo*, za bodovanými dôvodmi a s odkazom na pravidlo; zariadenie v zozname skontrolovaných výnimiek
  je pomenované, nie ukázané ako `device:20`. Hlavička časti hovorí skóre, počet dôvodov, minimum a že
  neplatila žiadna výnimka. Upozornenie uložené pred 4.4 taký blok nemá a ukazuje tam len bodované dôvody. Zapisuje sa tam, kde sa
  upozornenie ukladá, a len pre vyvolané upozornenie; samotné pravidlá sa nemenia.
* **Prečo neupozornilo.** Keď sa pravidlo rozhodne niečo, čo sa chystalo vyvolať, nevyvolať, DENIS to poznačí: pravidlo, zariadenie,
  čas a dôvod. Uchováva sa posledných 64 takýchto rozhodnutí každého pravidla a počet na dôvod. Rovnaké rozhodnutie o tom istom
  zariadení sa zlúči do jedného riadka s počtom, takže zariadenie zadržané odstupom nevytlačí ostatné. Zoznam sa **drží len
  v pamäti**: po reštarte začína prázdny a konzola hovorí *od posledného reštartu*. Nikdy neobsahuje viac než 64
  riadkov na pravidlo ani riadky pre viac než 96 pravidiel naraz (najdávnejšie použité pravidlo sa zahodí prvé); jeho pamäť je deklarovaná
  v tom istom rozpočte ako nové pravidlá (najviac asi 0,7 MB).
* **Dôvody.** `learning` (zariadenie alebo celá sieť po *Reštartovať učiaci režim* sa ešte učí; s počtom
  zostávajúcich dní), `below_min_score` (skóre bolo pod minimom), `exception` (vaša výnimka pokrýva zariadenie; ktorá a kedy končí), `expired` (vaša výnimka by zariadenie pokrývala, ale vypršala, takže sa upozornenie vyvolalo),
  `cooldown` (to isté upozornenie sa vyvolalo pred chvíľou), `quiet` (zaznamenané ako tichý záznam; aký tichý dôvod),
  `normal` (označili ste to ako normálne), `trial` (len v záznamoch 4.4.0: pravidlo bolo v skúške), `held` (*nové pravidlo, vypnuté*: nové pravidlo vypnuté, kým ho nezapnete),
  `paused_by_meter` (*pozastavené: príliš pomalé*: pravidlu to trvalo pridlho a ochrana pred preťažením ho pozastavila), `needs_traffic_analysis` (pravidlo potrebuje zdroj, ktorý nie je
  zapnutý), `excluded_type` (pravidlo tento druh zariadenia vynecháva), `off` (pravidlo je vypnuté), `waiting` (pravidlo
  s počtom alebo postupnosťou, ktoré k nej ešte nedospelo) a od 4.5 `needs_sequences` (*potrebuje Postupnosti a počty*: vlastné pravidlo s počtom alebo postupnosťou pri vypnutom *Sequences and counts*; pred 4.5 sa to hlásilo ako
  `needs_traffic_analysis`) a od 4.10.0 `usual` (*bežné pre toto zariadenie*: zariadenie to robí vo viacerých dňoch a teraz to
  nebolo väčšie než zvyčajne; `lan_sweep`). `off`, `held`, `paused_by_meter`, `trial`, `needs_traffic_analysis`, `needs_sequences`
  a `learning` pre zariadenie sú stavy, nie udalosti: zisťujú sa, keď sa pýtate, nezaznamenávajú sa počas
  behu detekcie. `excluded_type` zapisuje `lan_sweep` pre prístupový bod (od 4.10.0).
* **Kde sa objavuje.** Na riadku pravidla malá značka *N nevyvolaných* (s počtami na dôvod po prejdení myšou) a v jeho podrobnostiach
  časť **Prečo nevyvolalo upozornenie** so stavmi, ktoré mu teraz bránia vyvolať, a jeho poslednými rozhodnutiami. Na zariadení zoznam
  **Pravidlá, ktoré toto zariadenie posudzovali** (posledné rozhodnutie každého pravidla, napríklad *Cooldown, 10:42, not raised*), či sa
  zariadenie ešte učí, a pravidlá, ktoré vôbec neposudzujú (vypnuté, pozdržané, pozastavené, chýba im zdroj).
* **Čo netvrdí.** Neuvádza každého kandidáta, na ktorého sa pravidlo pozrelo: pravidlo, ktoré nenájde nič nezvyčajné, nič nerozhoduje
  a nenechá riadok. Niektoré vstavané pravidlá zapisujú odstup tam, kde niečo zadržia; ostatné ukazujú dôvody, ktoré sa
  rozhodujú na jedinom mieste, kde sa upozornenia ukladajú (minimálne skóre, výnimky, ticho, *Toto je normálne*, ručne
  reštartované učenie). Počítadlá a zoznamy sú pre celú inštaláciu; človek obmedzený na niektoré lokality vidí len zariadenia svojich
  lokalít a ich podiel na počtoch.

API: `GET /api/rules/{rule}/judgements?asset=` (posledné rozhodnutia pravidla, počty, stavy a s `asset` učenie toho zariadenia)
a `GET /api/assets/{id}/judgements` (panel zariadenia). Môže ich volať každý prihlásený čitateľ (rola viewer; API tokeny
v oblastiach *alerts* a *inventory*; trieda na čítanie na vzdialenom hlavnom serveri). Pozri [referenciu API](api.md).

## Učiaci režim a zabudnutie základného profilu

Okrem počiatočného obdobia učenia môže správca **pokračovať v učiacom režime** pre celú sieť na 1
až 7 dní (*Pravidlá* → *Pokračovať v učiacom režime*), po zmene dosť veľkej na to, aby doterajšie základné profily už
neposkytovali férové porovnanie (nový prepínač, preadresovaná podsieť, dávka nových zariadení). Iba pozastaví
upozorňovanie; každé zariadenie sa pod tým učí ďalej. **Zabudnúť všetky naučené dáta o základnom profile** (na tom istom mieste, s písaným
potvrdením) je skutočný reset: ciele, porty, objemy a aktívne hodiny každého zariadenia začínajú od nuly.
Jednotlivé ciele sa zo základného profilu zariadenia dajú odstraňovať po jednom na jeho paneli alebo v *Pravidlá* → *Výnimky,
akceptované riziká a základný profil*.

**Stratené upozornenie DENIS nenaučí správanie.** Keď sa upozornenie nedalo uložiť (databáza bola krátko
nedostupná), to, čo sa pravidlo preň naučilo (ciele a porty `new_destination` a `new_port`, server
DHCP, DHCPv6 alebo router advertisement, resolver DNS, priemyselná konverzácia, protokol správy, ktorý
zariadenie obsluhuje), sa vezme späť, takže ďalšie pozorovanie
upozorní znova. Naučený stav, ktorý k upozorneniu patrí, sa zapíše na disk až po uložení samotného upozornenia, takže
to platí aj cez reštart. Oneskorenie je niekoľko milisekúnd; ak potvrdenie nikdy nepríde, ukladanie sa obnoví po
dvoch minútach. To isté platí pre limity opakovania, ktoré stratené upozornenie nastavilo: šesťhodinový limit na spojenie pre
`segmentation_violation`, deň pre `new_on_port`, hodina na zdrojovú sieť pre `inbound_from_public` (pre každé zariadenie,
ktoré upozornenie menovalo) a polhodina pre `new_device_burst` sa zrušia, takže ďalší výskyt upozorní. Pravidlo, ktoré na
nejakých dátach zlyhá (chyba v DENIS, počítaná pod *chyby* v Stave), pri ďalšom ukladaní vráti to, čo sa z tých dát naučilo,
takže tie dáta upozornia, keď sa uvidia znova. Zariadenie, ktorého základný profil sa nedal uložiť, sa skúša znova pri ďalších
ukladaniach (spolu trikrát).

**Zariadenie, ktoré sa na chvíľu nedá prečítať, o svoje upozornenie nepríde.** Pravidlo vo svojom upozornení menuje zariadenie, takže číta
riadok zariadenia; to čítanie môže na chvíľu zlyhať (zaneprázdnená databáza, stratené spojenie s PostgreSQL, fail-over). Od 4.6.2
pravidlá, ktoré si niečo pamätajú, čítajú zariadenie najprv: `rogue_dhcp`, `rogue_ra`, `threat_list_match`, `arp_conflict`,
`arp_mismatch`, `ndp_mismatch`, konflikt adries IPv6, `segmentation_violation`, `dns_resolver_changed` a
`inbound_from_public` potom nič nevyvolajú, nič sa nenaučia a nenastavia limit opakovania, takže ďalšie pozorovanie upozorní (dve
výnimky: počet promptov `segmentation_violation` sa počíta pred čítaním a poznámka o resolveri, ktorý sa presunul
so zmenou prefixu, sa nastaví pred ním, takže ju povie ďalšie zariadenie toho resolvera) (rizikový port
`inbound_from_public`, ktorý sa nevyvolá pre minimálne skóre, si zachová cestu cez zadržania tiež). `new_destination`, `new_destination_v6`, `new_port` a
`ot_internet_exposure` vrátia to, čo ich okno tokov naučilo, ako pri upozornení, ktoré sa nedalo uložiť. Zistenie
`volume_anomaly` alebo `unusual_hours` čaká na zariadenie a vyvolá sa pri neskoršej kontrole, keď sa zariadenie dá
prečítať; po 15 minútach bez čítania (alebo keď čaká viac než 1 024 zistení) sa vzdá bez upozornenia a jeho
limit opakovania sa zruší, takže ďalšia hodina ho môže vyvolať znova. Neúspešné čítanie sa zaznamenáva, najviac jeden riadok každých päť minút,
ktorý hovorí, koľko ich zlyhalo od posledného riadka a čo sa so zistením deje; zistenie, ktorého sa vzdalo, má vlastný riadok v
denníku (najviac jeden každých päť minút, s pravidlom, zariadením a koľko sa ich vzdalo od posledného riadka).

**Čo prežije reštart.** Základné profily, obdobia učenia a hodiny učenia pravidiel, známe servery DHCP, DHCPv6
a router advertisement, známi prehľadávači a dvojice adries, priemyselné konverzácie, zariadenia čakajúce
na upozornenie `new_device` (uložené do 5 sekúnd) a pozastavené pravidlá sa po reštarte alebo na druhom serveri
dvojice s vysokou dostupnosťou vrátia. Limity opakovania (odstupy), značky „prvýkrát“ vašich vlastných pravidiel a počítadlá
pravidiel, ktoré počítajú opakovania, žijú len v pamäti: po štarte sa pretrvávajúci stav (skener, kontakt s uvedenou
adresou, porušenie segmentácie) nahlási ešte raz a vlastné pravidlo s *iba prvýkrát* nahlási svoje prvé
prípady znova. Učenie uložené v posledných 30 sekundách pred neúhľadným koncom (pád, výpadok prúdu) sa stratí a naučí sa znova.

**Keď hodiny preskočia.** DENIS porovnáva systémové hodiny s hodinami, ktoré sa nedajú nastaviť, každých 5 sekúnd. Keď sa
systémové hodiny posunú o viac než päť minút nad čas, ktorý uplynul (počítač, ktorý sa spustil so zastaranými hodinami a
potom ho NTP nastaví správne, alebo niekto nastaví hodiny), obdobie učenia, ktoré ešte bežalo, si ponechá zostávajúci čas
namiesto toho, aby skončilo hneď (dopredu) alebo trvalo dlhšie (dozadu), a posunutý začiatok sa uloží, takže reštart ho
zachová. Hodiny nastavené dozadu posunú s nimi aj limity opakovania, takže trvajú, ako majú; hodiny nastavené dopredu zahodia
otvorené okná objemov neposúdené (zavreli by sa hneď s čiastočným počtom).

Nastavenia pravidiel sa dajú **exportovať ako súbor a importovať** na inej inštalácii (*Pravidlá* → *Exportovať ako súbor* /
*Importovať zo súboru…*); súbor má rovnaký tvar, aký prijíma `PUT /api/rules`.

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa kedysi vypisovali na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popisom, ktorý vysvetľuje; „Viac v dokumentácii“ v ňom vedie sem.

* Predvolene vypnuté. Keď je zapnuté, prevádzka medzi dvoma vašimi zariadeniami (notebook a súborový server, HMI a PLC) sa zaznamenáva ako vzťahy: kto s kým komunikuje, cez ktorú službu a od kedy. Je to vnútorné správanie, ktoré DENIS inak nevidí, takže ho zapnite len tam, kde je to prijateľné. Prejaví sa hneď, bez reštartu. Potrebuje účtovanie prevádzky (--flows) alebo zrkadlové rozhranie; vzdialení agenti sa prepínajú cez --east-west. Limity a čo odrezali, sú na stránke Stav.

## Aktualizácia dodávaných zoznamov

Dve pravidlá, `dynamic_dns_first_use` a `upload_to_file_share`, čítajú zoznamy dodávané s DENIS (`data/ddns_suffixes.json`,
`data/file_share_domains.json`). Obnovujú sa s každým vydaním. **Nastavenia, Dáta, „Automaticky aktualizovať dodávané zoznamy“**
(4.4) dovolí DENIS stiahnuť aj novšiu kópiu medzi vydaniami. **Predvolene je to vypnuté a kým je to vypnuté, DENIS kvôli tomu nerobí žiadne
volanie**: používajú sa zoznamy, ktoré prišli s verziou, bez ohľadu na to, čo sa stiahlo predtým.

* **Odkiaľ.** Z miesta, odkiaľ DENIS berie vlastné aktualizácie: z posledného vydania repozitára (`lists.json`) a `usedenis.com`
  len vtedy, keď sa GitHub nedá dosiahnuť a povolíte záložný hostiteľ v časti Aktualizácie softvéru. Zostavenie spustené s
  `--no-update-check` nikdy nesťahuje. O vašej sieti sa nič neposiela a požiadavka prechádza cez politiku odchádzajúcich spojení ako
  vlastná aktualizácia programu.
* **Kedy.** Hneď po zapnutí, raz po aktualizácii samotného DENIS a potom raz týždenne; po neúspešnom pokuse sa čaká šesť hodín.
  *Aktualizovať teraz* je dostupné len, kým je to zapnuté.
* **Podpísané.** Súbor je podpísaný vydávacím kľúčom ako program; kópia, ktorej podpis sa neoverí, sa nečíta.
* **Predchádzajúci zoznam ostáva.** Kópia, ktorá je staršia než používaný zoznam, oveľa menšia (menej než polovica), má priveľa neplatných názvov alebo
  sa nedá prečítať, sa odmietne celá a dôvod sa ukáže. Používa sa len novší, platný zoznam.
* **Jedinou výnimkou je zoznam služieb AI (4.8.0).** Keď podpis a formát súboru sedia a kontrolou neprejde len jeho katalóg
  služieb AI (formát katalógu, ktorý táto verzia nečíta, riadok bez zdroja alebo dátumu prečítania, oveľa menší, príliš
  veľa názvov), zoznamy dynamického DNS a zdieľania súborov v ňom sa aj tak prevezmú. Zoznam služieb AI, ktorý sa používal predtým, ostáva
  v používaní (ten, ktorý prišiel s vašou verziou, ak sa predtým žiadny neprevzal), stránka menuje odmietnutú časť a Stav varuje s
  kódom `ai_catalogue_refused` a dôvodom. Ďalšia aktualizácia, ktorá nesie platný zoznam AI, to vyčistí. Zlý podpis, formát súboru,
  ktorý táto verzia nečíta, alebo neúspešný zoznam dynamického DNS či zdieľania súborov stále odmietne celý súbor.
* **Ešte nezverejnený neznamená zlyhanie (4.6.2).** Vydanie, ktoré nenesie `lists.json` (4.6.0 a 4.6.1 ho nenesú; od 4.6.2 ho nesie každé
  vydanie), spôsobí, že hostitelia odpovedia „nenájdené“ (HTTP 404). Keď tak odpovie každý hostiteľ, ktorého sa DENIS pýta, stránka hovorí *Novší zoznam
  ešte nebol zverejnený* s časom poslednej kontroly, obyčajným textom a nie ako varovanie; predchádzajúce zoznamy sa naďalej používajú a
  ďalšia kontrola je týždenná (alebo po aktualizácii DENIS). „Nenájdené“ od jedného hostiteľa, kým druhý zlyhá iným spôsobom (žiadne spojenie, chyba servera), je stále zlyhanie, rovnako ako kópia, ktorá
  sa neoverí, a staršia kópia.
* **Stav** ukazuje poslednú úspešnú aktualizáciu a posledné zlyhanie a varuje, keď to dva týždne nefungovalo. Zoznam, ktorý nikdy nebol
  zverejnený, sa nepočíta ako „nefungovalo“.
* Nemení **zdroje zoznamov hrozieb** (abuse.ch, Spamhaus, zoznam výstupných uzlov Tor), ktoré ostávajú vypnuté, kým ich po jednom
  nezapnete, a nedotýka sa Auth-Key abuse.ch (drží sa len pre ThreatFox a URLhaus, zobrazuje sa v Nastaveniach, Dáta, Zdroje zoznamov
  hrozieb).

<!-- source-sha256: 92a19574fee531d01390f0d1379d3abc9ff14ae582dce351a285a5ccc89f58b9 -->
