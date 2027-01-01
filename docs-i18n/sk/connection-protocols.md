# Čo bolo spojením: tri úrovne istoty

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/connection-protocols.md).*

*Pridané vo verzii 4.8.0.* Každý zoznam spojení zariadenia (sekcia **Prevádzka** vo veľkom okne zariadenia, **Sieť**,
rýchly bočný panel, *Sieťový kontext* upozornenia) hovorí, čo bolo každé spojenie. Hovorí to na jednej z troch
úrovní a úrovne sa nikdy nemiešajú. Táto stránka ich vysvetľuje, spolu s dôvodmi, ktoré DENIS uvádza, a tým, čo vám
žiadna z nich povedať nemôže.

## Tri úrovne

| Úroveň | Čo vidíte | Čo znamená |
|---|---|---|
| **Potvrdené obsahom** | názov protokolu tučne, s odznakom `✓ potvrdené obsahom` | DENIS rozpoznal protokol v prvých paketoch spojenia, nech bežal na ktoromkoľvek porte. Iba toto je „protokol“ vo filtroch, počtoch a pravidlách. |
| **Odhad z portu** | jedna veta kurzívou v čiarkovanom rámčeku: `≈ Odhad z portu: zvyčajne Syslog` | DENIS nerozpoznal obsah, ale číslo portu zvyčajne patrí nejakému protokolu. Je to pomôcka pre vás, nie zistenie. Na ktoromkoľvek porte môže bežať čokoľvek. |
| **Neurčené** | `? Neurčené`, pod tým dôvod | Ani jedno: obsah nebol rozpoznaný a port nehovorí nič obvyklé. Stĺpec **Port** ukazuje iba samotný port. |

Riadok zaznamenaný pred 4.8.0 (alebo kým bolo rozpoznávanie protokolov vypnuté) v bunke Protokol nezobrazuje nič:
DENIS ho neposúdil a ani dodatočne neháda.

Úroveň je vždy napísaná slovami. Značky (`✓ ≈ ? ⚠`), hrúbka názvu a štýl rámčeka (plný, čiarkovaný, bodkovaný) ju
opakujú; samotná farba ju nikdy nenesie.

## Prečo spojenie nebolo potvrdené

Riadok s odhadom z portu a riadok „neurčené“ uvádzajú, prečo rozpoznanie podľa obsahu nie je:

* **Prvé pakety neboli videné.** Spojenie sa začalo skôr, ako ho DENIS videl, takže nebol začiatok na prečítanie.
* **Obsah je šifrovaný** (vnútri TLS alebo VPN) a neukazuje žiadny vlastný protokol.
* **Prvé pakety nezodpovedajú žiadnemu protokolu v zozname, ktorý DENIS rozpoznáva.**
* **Prvé pakety boli videné a nie sú protokolom obvyklým pre ten port.** Príklad: UDP 53, ktoré nie je DNS.
  Obsah už povedal nie, takže DENIS pre ten port neponúka odhad. Hovorí to pri portoch protokolov pridaných v 4.11.0
  (nižšie) a iba vtedy, keď prečítané platí pre celý riadok: jedno spojenie, pri TCP od jeho začiatku, dva pakety s
  prečítaným obsahom a ani jeden nevyzerá ako časť alebo zriedkavá podoba protokolu obvyklého pre port (druhá polovica
  správy, odpoveď servera, odpoveď bez svojej otázky). Keď sa to nedá určiť, riadok ostáva odhadom z portu.

DENIS posudzuje každé okno nanovo. Neskoršie okno, ktoré čítalo pakety a nevie protokol vylúčiť, urobí z riadka znova
odhad z portu; okno, ktoré nič nečítalo (spojenie iba pokračovalo), nič nemení. Agent starší než 4.11.0 protokoly
pridané v nej nikdy nehľadal, takže jeho riadky hovoria iba to, že prvé pakety nezodpovedajú ničomu v zozname. Najprv
aktualizujte master, potom jeho agentov: master starší než jeho agent tento dôvod nepozná a nezobrazí žiadny.

## Ktoré okno rozhoduje

DENIS číta spojenie v **10-sekundových oknách** a každé okno sa posudzuje samostatne. Protokol zobrazený pre
spojenie je preto ten najkonkrétnejší, ktorý **uviedlo ktorékoľvek okno spojenia**, nie iba posledné okno: relácia,
ktorá sa začína ako SMTP a povýši sa na TLS, sa zobrazí ako SMTP; protokol videný v jednom okne a nerozpoznaný v
ďalšom ostáva rozpoznaný. To isté platí pre upozornenie: „rozpoznané podľa obsahu“ znamená, že to uviedlo aspoň
jedno okno. Jedno okno stačí, lebo tunel ukáže, čím je, iba vo svojich prvých paketoch; neskoršie sú šifrované.
Kontroly sú preto prísne a od 4.11.0 sa správne utvorená správa DNS nikdy nepovažuje za iný protokol, ani paket QUIC
za FINS. Prvé spustenie 4.11.0 jednorazovo odstráni protokol, ktorý staršie verzie uložili pre spojenia na portoch DNS
(53, 5353), a FINS na iných portoch než 9600.

**Ktoré pakety sa čítajú.** V každom okne DENIS číta najviac **prvé dva pakety s obsahom** riadka spojenia (to isté
zariadenie, vzdialená adresa, transport a port), najviac 64 bajtov z každého, a podľa nich rozhoduje. Protokol,
ktorý sa prejaví až od tretieho paketu, v tom okne rozpoznaný nie je. Keď rozhranie číta viacero zachytávacích
workerov (`--capture-workers`), dva pakety sú prvé dva riadka **v čase zachytenia naprieč všetkými workermi**,
takže odpoveď je rovnaká ako s jedným workerom, nech boli pakety riadka rozdelené akokoľvek (overené testom nad
náhodnými rozdeleniami tých istých paketov na 1, 2 a 4 workery). Platí to, kým sú časové pečiatky workerov
porovnateľné: hodiny workera nikdy nejdú dozadu a rámec, ktorý sa k workerovi dostane viac ako sekundu neskoro po
nečinnom období, môže dostať neskoršiu pečiatku, než keď bol zachytený, takže v tom zriedkavom prípade sa poradie
naprieč workermi môže líšiť od poradia na linke (najlepší odhad: potrebuje to nahromadenie viac ako sekundu hneď po
nečinnej linke). Jedna výnimka: dva pakety riadka s rovnakou mikrosekundou na rôznych workeroch sa berú v pevnom
poradí (rozpoznaný protokol prvý), ktoré sa môže líšiť od poradia, v akom by ich prečítal jeden worker.

## Názov servera, zabalené porty a nezhody

* Pri TLS a QUIC sa **názov servera** (SNI) zobrazuje na druhom riadku, keď ho hello nieslo: `Server name:
  mail.example.com`. Riadok TLS bez neho zobrazuje „Názov servera nie je zaznamenaný.“
* Na porte, ktorý zvyčajne nesie protokol **vnútri TLS** (993 IMAP, 995 POP3, 465 SMTP, 636 LDAP, 853 DNS, 8883
  MQTT, 990 FTP), potvrdený riadok TLS dodá: *Port 993 zvyčajne nesie IMAP v rámci TLS; DENIS vidí iba TLS.*
* Keď je potvrdený protokol na porte, ktorý preň nie je obvyklý, jeden riadok to povie obyčajnými slovami: *SSH na
  porte 2222. SSH zvyčajne beží na porte 22.* alebo, keď port zvyčajne nesie iný protokol, *OpenVPN na porte 443.
  Port 443 zvyčajne nesie HTTPS; obsah bol OpenVPN.* Tento riadok nie je upozornenie; upozornenie vyvoláva pravidlo
  [`protocol_on_unusual_port`](detection-rules.md#protocol_on_unusual_port-známa-služba-na-nezvyčajnom-porte-potrebuje---flows).

## Značka „(odhad z portu)“ v upozorneniach a notifikáciách

Názov, veta alebo notifikácia upozornenia, ktorá pomenúva protokol známy **iba podľa portu**, nesie hneď za názvom
krátku značku **(odhad z portu)**, napríklad *on tcp/3389, rdp (port guess)*. Protokol rozpoznaný podľa obsahu
značku nemá. Značka sa zobrazuje v jazyku konzoly.

Ktoré pravidlá smú vôbec pomenovať protokol podľa portu:

* Pravidlá, pri ktorých je **rizikom samotný port**, to robia, a vždy so značkou: `inbound_from_public`,
  `inbound_bruteforce` a `inbound_new_country` pomenúvajú službu portu, na ktorý sa spojenie dostalo.
* Pravidlá, ktoré potrebujú **obsah**, to nikdy nerobia: `protocol_on_unusual_port`, `cleartext_protocol_in_use` a
  `risky_protocol_to_internet` reagujú iba na protokol rozpoznaný podľa obsahu a tok bez rozhodnutia nikdy
  neposudzujú.
* `vpn_tunnel_start`, `remote_access_tool` a `ot_remote_access_path` (4.10.0) čítajú oboje: tunel alebo nástroj
  rozpoznaný podľa obsahu sa počíta na ktoromkoľvek porte a hovorí „podľa obsahu“; zhoda iba podľa portu je odhad z
  portu, ktorý hovorí „odhad z portu, obsah nevidený“ (alebo „(odhad z portu)“, alebo že obsah bol prečítaný a
  nezodpovedá ničomu) a tam, kde to pravidlo hovorí, má nižšie skóre; a zhoda portu, ktorej prvé pakety boli
  prečítané a sú iným protokolom, nevyvolá upozornenie, ani port nástroja so signatúrou najlepší odhad, ktorého prvé
  pakety boli prečítané a nie sú tým nástrojom. „Nezodpovedá“ sa počíta iba od programu, ktorý tú signatúru nesie:
  kvôli kontrolám obsahu nových protokolov aktualizujte agentov. Pozri [pravidlá detekcie](detection-rules.md).

### Značky, ktoré hovoria, o čo sa upozornenie opiera (4.10.0)

Upozornenia `vpn_tunnel_start`, `remote_access_tool` a `ot_remote_access_path` končia vetu značkou, ktorá hovorí,
odkiaľ to DENIS vie. Konzola zobrazuje každú značku vo vlastnom jazyku, aj v zoznamoch, notifikáciách a zobrazení
incidentu:

| Značka | Význam |
|---|---|
| (rozpoznané podľa názvu) | zariadenie vyhľadalo názov nástroja, alebo sa názov servera nástroja prečítal v spojení |
| (rozpoznané podľa obsahu), (podľa obsahu) | prvé pakety spojenia sú protokolom nástroja alebo tunela |
| (rozpoznané podľa obsahu, najlepší odhad), (podľa obsahu, najlepší odhad) | prvé pakety zodpovedajú signatúre, ktorá je najlepší odhad |
| (podľa čísla IP protokolu) | GRE alebo ESP: číslo protokolu určuje druh |
| (odhad z portu, obsah nevidený), (podľa portu, obsah nevidený) | iba číslo portu; obsah sa nečítal |
| (odhad z portu: obsah je TLS), (odhad z portu: obsah je HTTP) | obsah sa prečítal a je TLS alebo HTTP, ako nástroj na svojom porte používa; nástroj neurčuje |
| (odhad z portu: možno nebolo prečítané každé spojenie), (podľa portu, možno nebolo prečítané každé spojenie) | prečítaný obsah nie je tým nástrojom, ale zariadenie malo v tom čase na tú adresu a port viac ako jedno spojenie (alebo to agent starší ako 4.10.0 neuvádza), takže iné spojenie môže byť ten nástroj |
| (odhad z portu: obsah nezodpovedá žiadnemu protokolu, ktorý DENIS pozná), (podľa portu, obsah nezodpovedá žiadnemu protokolu, ktorý DENIS pozná) | prvé pakety sa prečítali a nezodpovedajú ničomu; nástroj pomenúva iba port (nástroj bez signatúry, UDP prúd, ktorého začiatok mohol ujsť, alebo agent starší ako 4.10.0, ktorý signatúru nenesie) |

V dialógu upozornenia riadok **Rozpoznané podľa** uvádza vetu za značkou: názov, ktorý zariadenie vyhľadalo, alebo
názov servera, ktorý predložilo; obsah prevádzky (prvé pakety sú *X*); číslo IP protokolu; alebo „iba číslo portu“ s
dôvodom, prečo obsah nebol videný. Tvrdenie podľa názvu, obsahu alebo čísla protokolu je nakreslené s plným
rámčekom a fajkou. Odhad z portu a zhoda so signatúrou najlepší odhad sa kreslia s čiarkovaným rámčekom a znakom ≈,
kurzívou, a riadok dodá, čo by to potvrdilo (vyhľadanie názvu nástroja zariadením alebo prvé pakety nového
spojenia). Hovoria to aj slová, takže to nezávisí od farby. Upozornenie zapísané pred 4.10.0 riadok nemá, okrem
upozornenia `remote_access_tool`, ktoré uvádza „názov, ktorý zariadenie vyhľadalo“ alebo „iba číslo portu“ z poľa,
ktoré vždy malo.

## Vzdialený prístup, tunely a peer-to-peer médiá (4.10.0)

DENIS 4.10.0 rozpoznáva aj tieto podľa obsahu prvých paketov. Kontrolujú sa iba vtedy, keď sa s paketom
nezhodoval žiadny z protokolov vyššie, takže spojenie rozpoznané predtým si ponechá svoju odpoveď. *Dôkaz:*
**zdokumentované** = rozloženie je pevne určené špecifikáciou protokolu alebo vlastným zdrojovým kódom programu;
**najlepší odhad** = postavené z verejných opisov (pravidlá detekcie prienikov, open-source klasifikátory prevádzky) a
zatiaľ neoverené na skutočnej prevádzke. Odhad najlepší odhad nemá žiadne označenie a nie je vypnutý, ale
`remote_access_tool` hodnotí nástroj rozpoznaný takto ako odhad („rozpoznané podľa obsahu, najlepší odhad“). Zhoda
najlepší odhad nikdy nespôsobí, že DENIS zahodí upozornenie **iného** nástroja, ale port nástroja, ktorého vlastná
signatúra je najlepší odhad (TeamViewer, RustDesk, NetSupport), nevyvolá upozornenie, keď boli jeho prvé pakety
prečítané a nie sú tým nástrojom: skutočný TeamViewer, ktorého prvé pakety sa líšia od signatúry, sa potom
prehliadne, kým ho laboratórne zachytenie nepotvrdí alebo neopraví. Prvé pakety 39 verejných zachytení (testovací
korpus projektu) boli porovnané s týmito signatúrami: zdokumentované sa zhodovali podľa očakávania. Laboratórne
zachytenie TeamViewer 15.85.3 ukázalo hlavičku, ktorú žiadny verejný opis neuvádza (`11 30 ...`); signatúra ju
teraz číta a verejný tvar `17 24` ostáva pre staršie verzie. Overené je iba táto hlavička cez TCP; iné verzie a UDP
nie. Verejné zachytenie pre RustDesk ani NetSupport nebolo.

| Protokol (id `protocol`) | Čo sa kontroluje | Kde | Dôkaz |
|---|---|---|---|
| VNC (`vnc`) | 12-bajtový banner verzie `RFB xxx.yyy`, ktorý server pošle prvý a klient ho zopakuje | TCP, ktorýkoľvek port | zdokumentované (RFC 6143) |
| RDP cez UDP (`rdp`, rovnaké id ako RDP cez TCP) | datagram SYN klienta: štyri bajty `FF`, príznak SYN bez ACK, dve hodnoty MTU 1132 až 1232 a datagram vyplnený na menšiu z nich | UDP, ktorýkoľvek port | zdokumentované (Microsoft MS-RDPEUDP) |
| L2TP (`l2tp`) | požiadavka na riadiace spojenie: verzia 2, tunel a relácia 0, typ správy prvý; na UDP 1701 každá správa (4.10.1), riadiaca aj dátová, verzie 2 aj verzie 3 | UDP, ktorýkoľvek port | zdokumentované (RFC 2661, RFC 3931) |
| PPTP (`pptp`) | požiadavka alebo odpoveď riadiaceho spojenia: 156 bajtov, magic cookie, verzia 1.0 | TCP, ktorýkoľvek port | zdokumentované (RFC 2637) |
| STUN (`stun`) | magic cookie a dĺžka, ktorá sa zmestí do paketu; cez TCP aj za dvojbajtovou dĺžkou, ktorú pred ne dávajú peer-to-peer spojenia (ICE) a ktorá musí sedieť so správou | UDP a TCP, ktorýkoľvek port | zdokumentované (RFC 8489; RFC 4571 a RFC 6544 pre dĺžku vpredu) |
| DTLS (`dtls`) | záznam ClientHello DTLS 1.0, 1.2 alebo 1.3 v epoche 0; aj verzie `01 00` spred štandardu (OpenSSL 0.9.8, Cisco AnyConnect), v jednom kuse, ktorý vyplní svoj záznam | UDP, ktorýkoľvek port | zdokumentované (RFC 6347, RFC 9147; `01 00`: zdrojový kód OpenSSL a openconnect) |
| OpenVPN s tls-crypt-v2 (`openvpn`, rovnaké id ako pred 4.10.0) | prvá správa klienta, keď ohlasuje skoré vyjednávanie: typ správy 10, kľúč 0 a číslo paketu `0F 00 00 01` (OpenVPN 2.6 a novší, OpenVPN 3) alebo `0A 01 00 01` (vývojové verzie pred 2.6) s časom za id relácie. Prvá správa klienta s tls-crypt, a s tls-crypt-v2 pred 2.6, nesie číslo 1 a rozpoznávala sa predtým | UDP a TCP, ktorýkoľvek port | zdokumentované (zdrojový kód OpenVPN). Verejné zachytenie ukazuje iba vývojový tvar; vydanie 2.6 alebo novšie zatiaľ nie je overené na zachytení |
| RustDesk (`rustdesk`) | klient, ktorý sa registruje u svojho rendezvous servera (UDP), alebo výmena kľúčov rendezvous servera a test NAT (TCP) | UDP a TCP, ktorýkoľvek port | zdokumentované v zdrojovom kóde programu, zatiaľ neoverené na zachytení: zaobchádza sa s tým ako s najlepší odhad |
| TeamViewer (`teamviewer`) | cez TCP: 24-bajtová hlavička videná vo vlastných laboratórnych zachyteniach projektu (`11 30`, nulový bajt a dĺžka hlavičky `18 00 00 00` na pozícii 20), alebo dva bajty `17 24` z verejných opisov; cez UDP: dva pevné bajty na pozícii 11 | TCP a UDP **iba 5938** (náhodné dáta tam zodpovedajú hlavičke asi 1 z 2^56, staré dva bajty asi 1 zo 65 000) | **Hlavička TCP: overené** na TeamViewer 15.85.3 (dve zachytenia z 2026-12-22, Mac a telefón; iba táto verzia); `17 24` a UDP: najlepší odhad |
| NetSupport Manager (`netsupport`) | požiadavka HTTP POST, ktorej druhý riadok je hlavička `User-Agent: NetSupport Manager/`, alebo odpoveď brány, ktorej druhý riadok je `Server: NetSupport Gateway/` | TCP, ktorýkoľvek port; inak je spojenie HTTP | najlepší odhad |

STUN a DTLS nie sú nástroje ani tunely: na stránke Prevádzka pomenúvajú peer-to-peer médiá (kamery, hovory, WebRTC)
a UDP podobu niektorých VPN a žiadne pravidlo pre ne nevyvoláva upozornenie. Na porte nástroja alebo tunela sa
počítajú ako „iný protokol“: UDP 5938, z ktorého sa vykľuje STUN, nie je TeamViewer.

**Čo sa nerozpoznáva, povedané priamo:**

* **AnyDesk**: beží cez TLS. Názov nástroja je v jeho TLS hello (hodnota ALPN), ale za 64 bajtmi, ktoré DENIS číta
  (na bajte 270 vo verejnom zachytení, a iba v jednom z jeho štyroch spojení). Názov nesie aj certifikát klienta, ale
  v neskoršom pakete, keď je spojenie už rozpoznané ako TLS a ďalej sa nečíta; TLS 1.3 ho šifruje. AnyDesk je teda
  tu TLS a pozná sa podľa názvu, ktorý zariadenie vyhľadalo, alebo ako odhad z portu.
* **Splashtop a ScreenConnect**: TLS alebo vlastný šifrovaný protokol bez verejného opisu. Iba podľa názvu a portu.
* **TeamViewer mimo portu 5938** (na 443 je to TLS, jeho HTTP záložný tvar nemá verejný opis) a **vlastný transport
  NetSupport** na porte 5405: iba podľa názvu a portu.
* **SSH tunely** (`-R`, `-L`, `-D`): požiadavka je vnútri šifrovania; spojenie je SSH.
* **Čokoľvek vnútri TLS**: SSL VPN (SSTP, AnyConnect, FortiClient SSL) a každý nástroj dosiahnutý na porte 443, keď
  je jeho vlastný port zatvorený. Klasický STUN bez magic cookie (RFC 3489) ani L2TP verzie 3 na inom porte než 1701 sa tiež
  nerozpoznávajú; L2TP sa takmer vždy prenáša vnútri IPsec, kde vidno iba IKE a ESP.
* **Správa rozdelená na dva pakety**: každý paket sa číta samostatne, takže prvá správa, ktorá príde v dvoch TCP
  segmentoch, ostane neurčená (od 4.11.0 sa MySQL a PostgreSQL rozpoznajú, keď je z nej v prvom segmente dosť).
* **NetSupport za dlhým riadkom požiadavky**: keď požiadavka uvádza celú adresu (`POST http://.../`), hlavička
  User-Agent leží za 64 čítanými bajtmi a spojenie ostane HTTP; na porte 5405 NetSupport je to odhad z portu, ktorý
  hovorí, že obsah je HTTP.
* **Varianty zdokumentovaných tvarov** (v 4.10.0 iba dokumentácia): varianty WireGuard, ktoré používajú vyhradené
  bajty (najlepší odhad: Cloudflare WARP), sa nerozpoznávajú.

## Názvy, databázy, SOCKS a RADIUS (4.11.0)

Do 4.11.0 to boli odhady z portu. DENIS ich teraz rozpoznáva podľa obsahu prvých paketov, aj medzi dvoma vašimi
vlastnými zariadeniami, keď je zapnutá evidencia prevádzky východ–západ (od 4.11.0 sa prevádzka medzi vašimi
zariadeniami číta pre každý protokol, ktorý DENIS rozpoznáva, nielen pre tieto). Všetko je **zdokumentované**
(rozloženie pevne určujú menované špecifikácie) a otestované paketmi vytvorenými podľa nich, zatiaľ nie záznamami
skutočnej prevádzky.

| Protokol (id `protocol`) | Čo sa kontroluje | Kde |
|---|---|---|
| DNS (`dns`) | celá hlavička (operácia, rezervovaný bit, čo musí otázka nechať nulové, počty, ktoré sa zmestia do dĺžky), jedna otázka, ktorej názov je reťaz označení, pridelený typ a trieda; pri TCP za dvojbajtovou dĺžkou | UDP a TCP, ľubovoľný port (RFC 1035) |
| mDNS (`mdns`) | tá istá hlavička, ako ju vypĺňa multicastové DNS | iba UDP 5353; tá istá správa inde je DNS (RFC 6762) |
| LLMNR (`llmnr`) | to isté, s vlastnými príznakmi LLMNR | iba port 5355; inde je to DNS (RFC 4795) |
| Názvy NetBIOS (`netbios-ns`) | názov z 32 písmen A až P, s typom a triedou názvovej služby | UDP, ľubovoľný port (RFC 1002) |
| MySQL a MariaDB (`mysql`) | pozdrav alebo odmietnutie servera, alebo odpoveď klienta naň, s dĺžkou, ktorá sedí; správa, ktorá pokračuje v ďalšom segmente, sa počíta, keď ju prvý ukazuje (verzia a pevné bajty) | TCP, ľubovoľný port |
| PostgreSQL (`postgresql`) | prvá správa klienta: štart (zoznam názvov a hodnôt; keď správa pokračuje v ďalšom segmente, stačí jej prvý názov), žiadosť o TLS alebo GSSAPI, zrušenie. Aj iné databázy, ktoré hovoria protokolom PostgreSQL, sa volajú PostgreSQL | TCP, ľubovoľný port |
| SOCKS (`socks`) | požiadavka, ktorá menuje hostiteľa (verzie 4a a 5), s presnou dĺžkou | TCP, ľubovoľný port (RFC 1928) |
| SOCKS, jeho krátke správy | pozdrav, voľba servera, požiadavka na adresu | **iba** TCP **1080** |
| RADIUS (`radius`) | kód, dĺžka rovná paketu (na jeho vlastných portoch môže nasledovať výplň) a atribúty, ktoré vedú až na jeho koniec; mimo jeho portov aspoň dva známe atribúty správnej veľkosti | UDP, ľubovoľný port (RFC 2865, 2866, 5176) |

**Čo sa nedá určiť:**

* **Šifrované DNS.** DNS cez TLS je TLS; na porte 853 DENIS doplní, že port obvykle nesie DNS vnútri TLS. DNS cez
  HTTPS sa nedá odlíšiť od inej webovej prevádzky a DNS cez QUIC je QUIC.
* **SOCKS na inom porte než 1080, keď požiadavka uvádza adresu.** Prvé tri bajty takmer každého spojenia SOCKS 5 (`05
  01 00`) sú primálo na odlíšenie od inej prevádzky. Proxy na inom porte sa preto rozpozná iba vtedy, keď jeden z
  prvých dvoch prečítaných paketov žiada názov hostiteľa; prvé dva bývajú pozdrav a voľba, takže také proxy väčšinou
  ostane neurčené.
* **Multicast a broadcast.** Stránka Prevádzka uvádza spojenia medzi dvoma koncami. Otázka mDNS alebo LLMNR na jej
  multicastovú adresu alebo otázka NetBIOS všetkým druhý koniec nemá a riadok nevytvorí; názvy v takých paketoch sa
  naďalej používajú na [identifikáciu zariadenia](concepts.md). mDNS, LLMNR a názvy NetBIOS sú na stránke Prevádzka
  iba vtedy, keď sa pošlú na jednu adresu, najčastejšie ako odpoveď.
* **Databázové spojenie, ktoré sa začalo skôr, než ho DENIS videl**, a MySQL alebo PostgreSQL vnútri TLS od prvého
  bajtu.

**Čo sa nezmenilo.** Pre tieto protokoly nepribudlo žiadne pravidlo upozornení a žiadne ich nečíta (BitTorrent nižšie
jedno má). Názvy v [pasívnom DNS](passive-dns.md) sa stále čítajú iba z UDP portu 53: DNS na inom porte sa na stránke
Prevádzka zobrazí ako DNS, ale jeho názvy sa neukladajú a pravidlá o názvoch ich nevidia. Ako pri každom inom
protokole rozpoznanom podľa zdokumentovanej signatúry, port nástroja alebo tunela, ktorého obsahom je jeden z týchto,
nevyvolá upozornenie na nástroj a priemyselný port dosiahnutý z internetu, ktorého obsahom je jeden z týchto, má nízke
skóre (35) a hovorí, čo je obsahom. Aktualizujte aj agentov: starší agent tieto protokoly nerozpoznáva a jeho riadky
ostávajú odhadmi z portu.

## BitTorrent (4.11.0)

| Čo sa rozpoznáva (id `protocol` `bittorrent`) | Čo sa kontroluje | Kde | Dôkaz |
|---|---|---|---|
| začiatok spojenia medzi dvoma peermi | dĺžka 19 a slová `BitTorrent protocol` | TCP, ľubovoľný port; UDP, keď ich nesie prvý dátový paket uTP, aj za rozšíreniami uTP | zdokumentované (BEP 3, BEP 29) |
| správa DHT | slovník v kódovaní bencode, ktorý sa začína 20-bajtovým id uzla, s miestom pre polia, ktoré má každá správa a ktoré tam musia byť, keď bol prečítaný celý paket | UDP, ľubovoľný port | zdokumentované (BEP 5) |
| prvá požiadavka na UDP tracker | pevné číslo spojenia a akcia 0 | UDP, ľubovoľný port | zdokumentované (BEP 15) |

* **Šifrovaný BitTorrent sa rozpoznať nedá.** So šifrovaním protokolu vyzerá každý bajt od prvého ako náhodný. DENIS
  také spojenie nechá neurčené a nikdy neháda. Väčšina programov šifruje, keď to druhá strana vie.
* **Ostatné pakety uTP** (otvorenie, potvrdenia) obsahujú verziu, typ a počítadlá, primálo na odlíšenie od inej
  prevádzky. Ostávajú neurčené.
* **HTTP trackery** sú HTTP alebo TLS.

Pravidlo [`bittorrent_use`](detection-rules.md#bittorrent_use-v-sieti-sa-používa-bittorrent-potrebuje---flows) vám vie
povedať, ktoré zariadenia ho používajú. Je vypnuté, kým ho nezapnete. Označenie na stránke Prevádzka hovorí, čo
spojenie nieslo, nech to poslal ktokoľvek; pravidlo počíta iba to, čo poslalo samo zariadenie.

## Tabuľka Prevádzka

**Nedávne spojenia** (zoznam, ktorý sa volal *Posledné ciele*) má jeden riadok na druhú stranu, transport a port
služby, od najnovšieho. Nad ním sú filtračné štítky: **Všetko**, po jednom štítku na každý protokol potvrdený
obsahom (s počtom) a dva čiarkované štítky, **≈ Odhad z portu** a **? Neurčené**. Odhad z portu nikdy nevytvorí
štítok protokolu, pokiaľ nezaškrtnete *filtre protokolov zahŕňajú odhady z portu*, a aj vtedy si riadok ponechá
tvar odhadu. *protokol a port nesedia* nechá riadky s riadkom opísaným vyššie. Stĺpce sa dajú zoradiť. **Čo
znamenajú označenia?** otvorí tri tvary, každý s jednou vetou. Riadok pod tabuľkou počíta, čo je zobrazené:
*Zobrazených 8 z 8 spojení: 5 potvrdených obsahom, 3 odhadov z portu, 0 neurčených.* Na telefóne je každý riadok
blok s napísaným popisom každého údaja.

## Čo vám nič z toho nepovie

* Čo je **vnútri** TLS, SSH alebo VPN. SFTP sa zobrazuje ako SSH; FTPS, IMAPS a podobné ako TLS.
* Tunel vnútri TLS na porte 443 vyzerá ako HTTPS.
* **Odhad z portu je odhad.** DENIS ho nikdy nepočíta ako protokol a žiadne pravidlo, ktoré potrebuje obsah, ho
  nečíta.
* **Kto spojenie otvoril**, je samostatné označenie (*Otvorilo toto zariadenie / druhá strana*) s vlastným základom.
* Protokol, ktorý DENIS nevie rozpoznať (napríklad Syslog, SSDP), môže byť vždy iba odhad z portu. Nástroje
  vzdialeného prístupu a tunely, ktoré DENIS nevidí podľa obsahu, sú uvedené v časti vyššie.

Porty odhadu pochádzajú z tabuľky dodávanej s DENIS (`src/port_table/ports.tsv`, vygenerovanej z registra názvov
služieb IANA a z vlastných dokumentov priemyselných protokolov); DENIS ju nikdy nesťahuje a každý riadok uvádza,
či bol porovnaný s registrom (*zdokumentované*), alebo nie (*najlepší odhad*).

## V API

Všetky polia sú voliteľné a v odpovedi z verzií pred 4.8.0 chýbajú:

| Pole | Význam |
|---|---|
| `protocol` | id z katalógu (`ssh`, `tls`, `modbus` …), **iba** keď je rozpoznané podľa obsahu |
| `protocol_basis` | `content`, presne vtedy, keď je `protocol` prítomné |
| `port_guess` | služba, ktorú port zvyčajne nesie, iba keď žiadny protokol nebol rozpoznaný; nikdy sa nekopíruje do `protocol` |
| `transport`, `port` | port služby riadka |
| `protocol_why` | prečo protokol nie je, iba na riadku bez neho: `started` (spojenie sa začalo skôr, ako ho DENIS videl: v okne prešli TCP segmenty riadka a žiadny z nich nebol SYN, takže sa nevidelo otvorenie žiadneho spojenia riadka), `notlisted` (prvé pakety boli prečítané a nezodpovedajú žiadnemu protokolu v zozname), `notusual` (4.11.0: to isté a nie sú ani protokolom obvyklým pre port; `port_guess` vtedy chýba), `off` (rozpoznávanie bolo vypnuté alebo pozastavené, keď prevádzka prechádzala), `encrypted` (obsah je šifrovaný a neukazuje žiadny vlastný protokol; konzola to pozná, DENIS to zatiaľ nezapisuje). Čitateľ kód, ktorý nepozná, ignoruje. Chýba, keď to nič nevysvetľuje (spojenie iba z potvrdení) |
| `services` | na cieli základnej línie: až 4 služby tej adresy, od najnovšej, každá s poliami vyššie, `last_seen` a `bytes` |

**Názov servera (`sni`).** Konzola zobrazuje názov servera TLS, keď ho riadok nesie, ale DENIS ho nezapisuje. Názov
leží za prvými 64 bajtmi paketu, ktoré rozpoznávanie číta (jediný obsah uchovávaný pre tok), a zachytávanie názvov
pre zoznamy hrozieb ho číta iba na porovnanie a zámerne nič neukladá. Riadok TLS teda zatiaľ hovorí „Názov servera
nie je zaznamenaný“.

Riadok cieľa `GET /api/assets/{id}/baseline`, riadok vzťahu odpovede Preskúmať a priemyselná konverzácia ich
nesú. Upozornenie napísané tromi pravidlami protokolov má v `raw_details` polia `basis`, `protocol`, `port` a
`transport`; upozornenie pravidiel pre prichádzajúce spojenia má `service` a `service_basis: "port"`. Bajty obsahu
sa nikdy neobjavujú v API ani v logoch.

**Veľkosť riadka základnej línie (odmerané).** Služby zväčšujú riadok základnej línie zariadenia. Najhorší riadok,
aký limity dovolia (2 000 cieľov na rodinu adries, predvolené `max_destinations`, každý so 4 službami, ktoré všetky
nesú protokol), má asi 2,3 MB JSON (s 8 službami mal 3,8 MB), oproti asi 0,74 MB bez služieb; test ho drží pod
2,4 MB (`model::tests::the_worst_baseline_row_with_services_is_bounded`). Riadok sa zapíše znova pri každej zmene
základnej línie, takže rušný server, ktorý tie limity skutočne dosiahne, zapisuje pri každom zápise niekoľko MB.
Bežné zariadenia majú cieľov a služieb oveľa menej.

<!-- source-sha256: 3667438f39f54c2d96ce4d89417625d00b98cdae806b020c5414338ec1c45268 -->
