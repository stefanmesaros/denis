# Vynucovanie: Proxmox Virtual Environment (VE)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/proxmox.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa zverejnenej referencie API Proxmox VE a skontrolované proti simulovanému klastru Proxmox vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému klastru. Nič z toho nie je uvedené ako validované na hardvéri.

Laboratórne použitie: izolácia hosťa (blokovanie, ktoré existovalo pred 4.1) je povolená len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Akcie nové vo verzii 4.1 (blokovanie toku, karanténa, vypnutie linky) navyše potrebujú *Povoliť experimentálne akcie (laboratórne použitie)*. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre adresy na chránenom zozname tohto konektora, pre hosťa, ktorý takú adresu má, pre hosťa na zozname **Nikdy nedávať do karantény týchto hostí** a pre adresu v otvorenom upozornení `arp_conflict` (ak administrátor nezaškrtne políčko, že to prijíma), a to skôr, než sa čokoľvek odošle. Uvoľnenie sa z týchto dôvodov nikdy neodmietne.

## Čo DENIS dokáže na klastri Proxmox

Hosť je virtuálny stroj (`qemu`) alebo kontajner (`lxc`). Stará cesta ho pomenúva ako `node/qemu/ID` alebo `node/lxc/ID`. Nové akcie pomenúvajú zariadenie jeho **adresou** a DENIS nájde hosťa, ktorý ju vlastní (pozri *Ako sa hľadá hosť*).

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (izolovať hosťa) | Vlastné možnosti firewallu hosťa: `enable=1`, `policy_in=DROP`, `policy_out=DROP`. Pôvodné možnosti sa najprv zaznamenajú a po skončení akcie sa presne vrátia. | Neprerušuje už otvorené spojenie (pozri obmedzenia nižšie). Nikdy nezapisuje pravidlo. |
| **Karanténa** (klastrová množina IP) | Jedna adresa hosťa pridaná do **klastrovej množiny IP, ktorú ste vytvorili** (Datacenter, Firewall, IPSet), s komentárom, ktorý ju označuje ako položku DENIS. Po skončení akcie sa znova odstráni. | Množinu nikdy nevytvára ani neupravuje a **nikdy nezapisuje povoľujúce pravidlo**. O tom, kam hosť v karanténe dosiahne, rozhodujú vaše vlastné pravidlá firewallu, ktoré množinu používajú (bezpečnostná skupina alebo pravidlá na úrovni datacentra). DENIS ich nekontroluje. |
| **Zablokovať tok** (zakazujúce pravidlo) | Jedno pravidlo `DROP` na smer vo firewalle hosťa, ktorý vlastní koniec toku, vložené na pozíciu 0, pre presne jeden zdroj, cieľ, protokol a port, s menom `denis-<tag>-<id>` v komentári. Prečítané späť. | Len s prepínačom inštancie *Povoliť DENIS vytvárať pravidlá zamietnutia na tomto Proxmoxe*. Len zakazujúce: žiadna cesta v kóde nevytvára pravidlo accept. Nikdy `any`, nikdy sieť, nikdy meno. Nikdy nezapína firewall. Pravidlo neprerušuje už otvorené spojenia. |
| **Vypnúť port** (vypnutie linky) | Sieťové zariadenie `netN` hosťa dostane `link_down=1`, ako vytiahnutie zástrčky. Po skončení akcie sa vráti z aktuálnej hodnoty zariadenia, takže zmena, ktorú niekto iný urobil na inej vlastnosti, sa zachová. | Len sieťové zariadenie hosťa: nikdy uzol ani jeho rozhranie na správu. Ostatných vlastností zariadenia sa nedotýka. |
| Ukončiť relácie | Nedostupné: Proxmox nemá volanie, ktoré by DENIS mohol použiť na ukončenie relácií hosťa. | |

Každé pravidlo a každá položka množiny IP, ktoré DENIS vytvorí, nesie v komentári `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`. Text, ktorý ste napísali ako dôvod, sa do Proxmoxu nikdy neposiela. DENIS maže len objekty, ktoré nesú jeho vlastnú značku vlastníka. Pravidla alebo položky s menom v štýle DENIS, ktoré značku nenesie, sa nikdy nedotkne a akcia je odmietnutá.

## Ako sa hľadá hosť

Cesta akcií pomenúva zariadenie jeho IP adresou (a hardvérovou adresou, keď ju požiadavka má). DENIS číta `GET /cluster/resources?type=vm`, potom konfiguráciu každého hosťa, ktorý nie je šablónou (hardvérovú adresu a pevnú adresu každého `netN`, cloud-init `ipconfigN`), a pre bežiaceho hosťa so zapnutým agentom to, čo hlási hosťovský agent (a pre kontajner jeho zoznam rozhraní). Koná len vtedy, keď adresu vlastní **presne jeden** hosť:

* žiadny hosť ju nemá: odmietnuté;
* má ju viac než jeden hosť: odmietnuté, DENIS nekoná na žiadnom;
* adresa a hardvérová adresa patria rôznym hosťom: odmietnuté;
* hosť, ktorého konfiguráciu DENIS nedokáže prečítať: odmietnuté (mohol by byť vlastníkom);
* viac než 400 hostí: odmietnuté (príliš veľa na hľadanie podľa adresy).

Na šablóne sa nikdy nekoná. Na hosťovi na chránenom zozname sa nikdy nekoná. Na hosťovi, ktorý má adresu samotného DENIS, brány, DNS alebo adresárového servera či chránenej siete, sa nikdy nekoná, nech bola pomenovaná ktorákoľvek z jeho adries.

**Živá migrácia.** Hosť sa presúva medzi uzlami a cesta API obsahuje uzol. DENIS preto hosťa zakaždým vyhľadá podľa id a pri zmene aj pri uvoľnení používa uzol, na ktorom je **teraz**. Pred uvoľnením skontroluje, že stroj za týmto id má stále hardvérové adresy, ktoré mal pri plánovaní akcie: ak id znova použil iný stroj, DENIS sa ho nedotkne a uvoľnenie zostáva otvorené a hlasné. Hosť, ktorý už neexistuje, nemá čo obnoviť a uvoľnenie to povie.

## Nastavenie

1. **API token.** V Proxmox VE vytvorte používateľa pre DENIS a preň **API token** (Datacenter, Permissions). Tokenu dajte rolu len s tým, čo DENIS potrebuje, na ceste `/vms` (alebo na jednotlivých hosťoch):
   * `VM.Audit` na čítanie hostí, ich konfigurácie a ich firewallu,
   * `VM.Config.Network` na zmenu možností a pravidiel firewallu hosťa a linky sieťového zariadenia (potrebuje ho aj stará izolácia),
   * `VM.Monitor` (Proxmox 7) alebo `VM.GuestAgent.Audit` (Proxmox 8), aby sa DENIS mohol hosťovského agenta pýtať na adresy (voliteľné; bez toho sa hosť nájde len podľa adries v jeho konfigurácii) **[verify]**.
   Pre karanténnu množinu IP a pre kontroly, že firewall je zapnutý, token navyše potrebuje `Sys.Audit` na `/` (čítanie možností klastrového firewallu a množín IP) a `Sys.Modify` na `/` (zmena množiny IP). Proxmox nemá pre klastrový firewall užšie oprávnenie **[verify]**. Ak karanténu nepoužívate, stačí samotné `Sys.Audit`. Odškrtnite *Privilege Separation* alebo dajte rolu samotnému tokenu.
2. **Nastavenia konektora** v *Sieť → Sieťové prvky* → **Proxmox VE** → **Pridať…**: **základná URL** (`https://<host>:8006`), **používateľ tokenu** (`user@realm`, napríklad `denis@pve`), **id tokenu**, **tajomstvo tokenu**, či **overovať TLS certifikát** (nechajte zaškrtnuté; Proxmox dodáva na každom uzle samopodpísaný certifikát, takže do poľa *Pripnutý certifikát* vložte CA klastra, `/etc/pve/pve-root-ca.pem`, alebo overovanie odškrtnite v laboratóriu), a *Nikdy nedávať do karantény týchto hostí*: `100`, `qemu/100`, `pve1/100` alebo `pve1/lxc/100`. Uzol v položke je iba poznámka pre vás: číslo je v klastri jedinečné a hosť, ktorý sa presunul na iný uzol, zostáva chránený. **Na tento zoznam dajte hosťa, v ktorom beží samotný DENIS.**
3. **Karanténna množina IP (voliteľná).** Vytvorte klastrovú množinu IP (Datacenter, Firewall, IPSet) a **vlastné pravidlá**, ktoré ju používajú: napríklad bezpečnostnú skupinu, ktorá povoľuje, čo hosť v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zahadzuje, zahrnutú vo firewalle hostí, alebo pravidlá datacentra. DENIS ich nikdy nevytvára. Názov množiny zadajte do *Názov karanténnej množiny IP*. Ak ho necháte prázdny, karanténa je vypnutá.
4. **Firewall musí byť zapnutý.** Proxmox uplatňuje nastavenia firewallu hosťa len vtedy, keď je firewall zapnutý pre datacenter (Datacenter, Firewall, Options), pre uzol a pre hosťa, a sieťové zariadenie sa filtruje len vtedy, keď je na ňom zaškrtnuté *Firewall*. Pri nových akciách to DENIS kontroluje a odmietne, ak to tak nie je (blokovanie toku navyše potrebuje zapnutý vlastný firewall hosťa; DENIS kvôli tomu firewall nikdy nezapína). Stará izolácia to nekontroluje, ako predtým: nastaví vlastné možnosti hosťa a nič iné.
5. **Blokovanie tokov:** *Povoliť DENIS vytvárať pravidlá zamietnutia na tomto Proxmoxe* zaškrtnite len vtedy, keď prijímate, že DENIS zapisuje pravidlá do firewallov vašich hostí. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne pravidlo nevytvorí; pravidlo vytvorené skôr sa pri uvoľnení jeho akcie napriek tomu odstráni. Jeho zmena vyžaduje vaše heslo. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## Ako sa umiestňuje blokovanie toku

Pravidlo sa vytvára s `pos=0`, takže je prvým pravidlom hosťa. DENIS potom prečíta pravidlá hosťa späť: ak tam pravidlo nie je, nie je to, čo sa plánovalo, alebo pred ním stojí zapnuté pravidlo, ktoré nie je od DENIS, DENIS odmietne a pravidlo znova odstráni. Pravidlo ide na hosťa, ktorý vlastní koniec toku: pravidlo `out` na hosťa zdroja a pravidlo `in` na hosťa cieľa (obe, keď sú oba konce hosťami, v prípade potreby na rôznych uzloch). Pri oboch smeroch sa to isté urobí pre spätný tok. Tok, ktorého ani jeden koniec nie je hosťom tohto Proxmoxu, je odmietnutý. Pravidlá jednej akcie majú mená `denis-<tag>-<id>`, `-2`, `-3`, `-4`.

## Čo je overené

Len proti simulovanému serveru Proxmox v `src/nac_proxmox/connector/tests.rs`: hľadanie hosťa (pevná adresa, agent, kontajner, hardvérová adresa, nejednoznačnosť, nezhoda, hosť, ktorý sa nedá prečítať, zmiznutý hosť, príliš veľa hostí), stará izolácia s tými istými volaniami ako predtým, vytváranie, hľadanie, umiestňovanie a mazanie pravidla s digestom (TCP, UDP a ICMP, rozsahy, oba smery, dvaja hostia na dvoch uzloch), množina IP (pridanie, cudzia položka, chýbajúca množina, položka prevzatá administrátorom), linka (zariadenie qemu a zariadenie kontajnera, zmena zachovaná pri uvoľnení, čakajúca zmena, ktorá sa nepočíta), odmietnutia pri voliteľnom povolení a laboratórnom prepínači, kontroly firewallu, stratené a zahodené odpovede pri každom zápise (akcia je *nepotvrdená* a stále sa dá uvoľniť), odmietnutý krok (kompenzovaný, nič nezostane, alebo *čiastočne použitý* a stále uvoľniteľný), hosť, ktorý migruje, id, ktoré teraz patrí inému stroju, zmazaný hosť, osirelé objekty, vypršanie a to, že tajomstvá sa nikdy neobjavia v účtovnej knihe ani v auditnom zázname.

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `GET /cluster/resources?type=vm` vypisuje každého hosťa, ktorého token smie vidieť, s `node`, `vmid`, `type`, `status` a `template`.
* Konfigurácia uvádza `netN` ako `model=MAC,bridge=...,firewall=1,link_down=1` (qemu) alebo `name=eth0,hwaddr=MAC,ip=A.B.C.D/N,...` (lxc), adresy cloud-init ako `ipconfigN` a nesie `digest`, ktorý `PUT .../config` prijíma ako poistku.
* `GET .../agent/network-get-interfaces` (qemu) a `GET .../lxc/{id}/interfaces` vypisujú adresy bežiaceho hosťa.
* `POST .../firewall/rules` prijíma `pos=0`; `GET .../firewall/rules` vypisuje `pos`, `type`, `action`, `source`, `dest`, `proto`, `dport`, `enable` a `comment`; `DELETE .../firewall/rules/{pos}` prijíma `digest`. Komentár do 255 znakov sa prijíma.
* `proto` pravidla firewallu prijíma `tcp`, `udp`, `icmp` a pre IPv6 `ipv6-icmp`; `dport` prijíma `80` a `5000:5010`.
* `GET /cluster/firewall/options` a `/nodes/{node}/firewall/options` hovoria, či je firewall zapnutý; nastavenie uzla je predvolene zapnuté.
* `POST /cluster/firewall/ipset/{name}` s `cidr` a `comment` a `DELETE .../ipset/{name}/{cidr}`; položka si komentár ponecháva.
* `link_down` je vlastnosť `netN` pri oboch druhoch hostí, bežiaci hosť qemu ju uplatní hneď a `GET .../config?current=1` ukazuje, čo je uplatnené (DENIS počíta zmenu za hotovú len vtedy, keď ju ukazujú oba pohľady; keď Proxmox otázku odmietne, dôveruje konfigurácii).
* Klastrová množina IP filtruje prevádzku hostí len cez pravidlá, ktoré ju používajú, a to, ktoré pravidlá zasiahnu prevádzku hosťa, závisí od verzie Proxmoxu a firewallu (iptables alebo nftables).
* Nové pravidlo alebo politika zastaví nové spojenia. Paketový filter prijíma pakety v stavoch sledovania spojení `ESTABLISHED` a `RELATED` pred politikou, takže už otvorené spojenie môže zostať. API nemá volanie, ktoré by vyprázdnilo tabuľku sledovania hosťa. Spätné čítanie potvrdzuje uloženú konfiguráciu; `pve-firewall` prekompiluje sadu pravidiel podľa vlastného plánu a žiadne volanie nepotvrdí, že to už dobehol.
* Zmena možností firewallu alebo pravidla potrebuje len `VM.Config.Network` na hosťovi.

* `GET /nodes` vypisuje uzly s ich `status` (`online`, `offline` alebo `unknown`; zdokumentované v prehliadači API, neoverené na klastri).

## Obmedzenia

* Kým je uzol klastra mimo prevádzky, hostí na ňom sa nedá prečítať. DENIS ich vynechá iba vtedy, keď sám klaster hlási uzol ako offline a adresu má práve jeden hosť, ktorého sa dá prečítať (4.10.1); plán uzol pomenuje. Keď adresu nemá žiadny hosť, ktorého sa dá prečítať, alebo sa hosťa nedá prečítať z iného dôvodu, odmietne.
* Jedna adresa na požiadavku: pre akcie s hostiteľom aj pre toky sa prijíma IPv4 aj IPv6.
* Prevádzka medzi dvoma hosťami na tom istom mostíku sa filtruje len vtedy, keď je firewall zapnutý pre oboch, a pravidlo na jednom nepokrýva druhého.
* Stará izolácia nastavuje možnosti hosťa pre všetky jeho sieťové zariadenia; či sa zariadenie bez zaškrtnutého *Firewall* filtruje, rozhoduje Proxmox a DENIS to na starej ceste nekontroluje.
* Blokovanie toku je pravidlo firewallu hosťa: nemení, čo robí firewall uzla alebo datacentra.
* Ukončenie relácií nie je dostupné.

## Prihlasovacie údaje

API token Proxmoxu: *používateľ tokenu* a *id tokenu* (otvorene) a *tajomstvo tokenu*, uložené len v šifrovanom úložisku tajomstiev (`nac.proxmox.token_secret`) a posielané ako `Authorization: PVEAPIToken=user@realm!tokenid=secret`. Nikdy sa nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej a nič sa im nemení: tá istá adresa hosťa (`node/qemu/ID`), tie isté volania API v tom istom poradí (prečítať možnosti, zapísať ich, prečítať späť), ten istý riadok účtovnej knihy s možnosťami, aké boli. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Test pripojenia len skontroluje, že konfigurácia je úplná: neexistuje neškodná požiadavka, ktorá by nepomenovala hosťa, takže sa klaster prvýkrát kontaktuje, keď plánujete blokovanie. Záznamy nových akcií sa uvoľňujú cez zoznam akcií. Zmenilo sa len to, kto záznam píše: riadok účtovnej knihy teraz píše orchestrátor vynucovania, ktorý uplatňuje aj hodinový limit a núdzový vypínač a opečiatkuje riadok inštanciou konektora.

## Kde je zapojený (4.4)

So zaškrtnutým **Čítať virtuálne stroje tohto hostiteľa (len čítanie)** (pre nový konektor zaškrtnuté; konektor vytvorený pred 4.4 zostáva vypnutý, kým to nezaškrtnete) DENIS číta virtuálne stroje a kontajnery klastra a kreslí každý pod hostiteľom (uzlom), na ktorom beží, s mostíkom jeho sieťového zariadenia ako portom. Posielajú sa len požiadavky `GET`, s tým istým tokenom, adresou a nastavením certifikátu ako zvyšok tohto konektora. Stačí token s rolou PVEAuditor na `/` (len čítanie). Označenia dôkazov:

* **zdokumentované** (skontrolované 2026-11-02): `GET /api2/json/cluster/resources?type=vm` a jeho polia `node`, `vmid`, `name`, `status`, `type` (`qemu` alebo `lxc`) a `template`, prečítané z klienta vygenerovaného zo schémy API (oficiálna stránka prehliadača API bola príliš veľká na prečítanie vcelku); obálka odpovede `{"data": ...}` a hlavička `PVEAPIToken=user@realm!tokenid=secret` (Proxmox wiki); riadok sieťového zariadenia `netN: virtio=AA:BB:CC:DD:EE:FF,bridge=vmbr0,tag=10` a cloud-init `ipconfigN: ip=10.1.2.3/24` (manuál `qm.conf` Proxmoxu).
* **najlepší odhad** (neskontrolované na klastri): tvar kontajnera `netN: name=eth0,bridge=vmbr0,hwaddr=...,ip=...` a že `GET /api2/json/nodes/{node}/{qemu|lxc}/{vmid}/config` na ten token odpovedá.
* **overené**: zatiaľ nič. Na tieto volania pre DENIS ešte žiadny klaster Proxmox neodpovedal.

Obmedzenia a čo sa vynecháva:

* V jednom prechode sa číta najviac 200 konfigurácií hostí, po jednej požiadavke, v časovom limite; bežiaci hostia idú prví. Ak je zoznam dlhší alebo sa dosiahne limit, čítanie sa počíta ako čiastočné: neprečítaní hostia si ponechávajú, čo sa prečítalo predtým, a poznámky konektora to hovoria.
* Šablóny sa preskakujú. Zastavený hosť sa vypíše zo svojej konfigurácie a ukazuje sa ako offline.
* Adresa sa ukazuje len vtedy, keď konfigurácia drží pevnú (`ip=` kontajnera, cloud-init `ipconfigN`). Hosťovský agent sa nepýta (jedno volanie navyše na hosťa a jeho odpoveď nebola skontrolovaná). Nečíta sa ani názov klastra.
* Hostiteľ nemá známu hardvérovú adresu, takže sa zobrazuje ako uzol pomenovaný po uzle klastra, pod uzlom konektora.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Názov karanténnej množiny IP (voliteľné)**: Klastrová množina IP, ktorú ste vytvorili pre karanténu (Datacenter, Firewall, IPSet). DENIS do nej pridá jednu adresu hosťa a znova ju vyberie, a nič iné: o tom, kam množina dosiahne, rozhodujú vaše vlastné pravidlá firewallu, ktoré ju používajú. DENIS množinu nikdy nevytvára a nikdy nezapisuje povoľujúce pravidlo. Ak ho necháte prázdne, karanténa je vypnutá.
- **Povoliť DENIS vytvárať pravidlá zamietnutia na tomto Proxmoxe**: Predvolene vypnuté. Keď je zapnuté, DENIS môže pre každé blokovanie toku vytvoriť jedno pravidlo DROP vo firewalle hosťa, ktorý vlastní koniec toku, ako prvé v pravidlách tohto hosťa, s menom denis-... a otagované DENIS managed, a po skončení akcie ho znova zmazať. Povoľujúce pravidlo nikdy nevytvára. Potrebuje zapnutý firewall Proxmoxu pre datacenter, uzol, hosťa a jeho sieťové zariadenia. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## 4.5.0: kontroly a uvoľnenia

* **Adresa klastra sa zaznamenáva** v zázname akcie (`base_url`). Hosť, ktorého `/cluster/resources`
  nevypisuje, je preč len vtedy, keď jeho vlastný stav na uzle, na ktorom bol, odpovie „does not exist“ (404, alebo HTTP 500, ktorý Proxmox
  preň používa, kým vlastný zoznam hostí toho uzla odpovedá a id už neobsahuje; 500 s tým zoznamom nečitateľným alebo
  stále obsahujúcim id je porucha, nie zmazanie); hosť, ktorého token už nesmie
  vidieť (403), alebo hosť za konektorom nasmerovaným na inú adresu, necháva kontrolu *neznámu* a uvoľnenie je
  odmietnuté s vysvetlením prečo.
* **Uvoľnenie nájde hosťa podľa jeho id a jednej zaznamenanej hardvérovej adresy**: sieťové zariadenie pridané alebo znova vygenerované
  medzitým už nespôsobí, že uvoľnenie zlyhá navždy; výsledok to povie. Plán a použitie si ponechávajú presnú kontrolu.
* **Uvoľnenie izolácie sa najprv pozrie.** Staré možnosti firewallu vracia len vtedy, keď hosť stále má izoláciu DENIS
  (`enable=1`, `DROP`, `DROP`). Možnosti, ktoré niekto medzitým nastavil, sa nechajú tak a výsledok to povie; DENIS
  nikdy nevypne firewall hosťa, ktorý niekto medzitým zapol. Od 4.10.1 akcia zostáva otvorená, kým sú niektoré z nich
  stále také, ako ich DENIS nastavil (nižšie).
* **Sieťové zariadenie, ktorého firewall nie je zaškrtnutý** (pridané alebo zmenené po izolácii), necháva akciu aktívnu s
  upozornením: prevádzka cez neho sa nefiltruje.
* **Karanténa hosťa, ktorá nič nefiltruje** (firewall hosťa alebo uzla je vypnutý, alebo sieťové zariadenie nie je
  zaškrtnuté), sa ako varovanie zobrazí v pláne. Položka sa vytvorí a akcia je *nepotvrdená*, kým sa firewall nezapne.
* **Karanténa množinou IP sleduje adresu.** Položkou je adresa hosťa v čase blokovania. Keď
  konfigurácia alebo agent hosťa ukazujú, že tú adresu už nemá, akcia zostáva aktívna s upozornením;
  položka môže teraz zasahovať iný stroj. Uvoľnite ju a dajte hosťa do karantény znova.

## 4.6.2: nenastavené možnosti, premenované množiny a polovičné blokovanie

Zdokumentované z kódu; laboratórny beh rozhodne, čo na hosťovi znamená nenastavená vstupná politika.

* Plán zaznamenáva, ktoré možnosti firewallu hosť nemal nastavené; uvoľnenie ich vráti ako nenastavené (cez
  `delete` v API), nikdy ako ACCEPT. Riadok vytvorený pred 4.6.2 sa obnovuje ako predtým.
* Karanténna množina IP, ktorá nie je uvedená pod svojím menom (premenovaná alebo zmazaná), znamená „nevie určiť“: uvoľnenie nič neodstráni
  a akcia zostáva otvorená. Zoznam množín IP alebo zoznam položiek, ktorý nie je zoznam, je chyba, nikdy „žiadna taká množina“.
* Blokovanie toku s pravidlom, ktoré chýba, je vypnuté, upravené alebo zatlačené nižšie, kým tam iné pravidlo DENIS stále je, a
  izolácia s jednou zostávajúcou politikou DROP, kým je firewall zapnutý, alebo s ponechanými politikami DROP, kým bol firewall hosťa
  vypnutý (začnú znova platiť, keď sa zapne), sú odchýlky, nikdy „preč“.
* Keď DENIS nedokáže prečítať vlastný záznam akcií, kontroly „už držané“ odmietnu.

## 4.10.1: vlastné pravidlá hosťa a neskôr zmenené možnosti

Zdokumentované podľa kódu; neskúšané na skutočnom klastri.

* **Hosť s vlastnými zapnutými pravidlami firewallu, ktoré prepúšťajú prevádzku, sa nedá izolovať.** Proxmox uplatní
  pravidlo pred politikou, takže pravidlo `ACCEPT` alebo bezpečnostná skupina by prevádzku cez izoláciu prepúšťali
  ďalej. Plán sa odmietne, vypíše pravidlá a na hosťovi nič nezmení. Vypnite pravidlá v Proxmoxe a naplánujte znova.
* **Kontrola sa pýta, či blokovanie funguje, nielen či sú tam nastavenia DENIS.** Izolácia alebo blokovanie toku je
  odchýlka, keď bol firewall vypnutý pre datacentrum, uzol (oboje aj pri karanténe), hosťa (blokovanie toku) alebo sieťové zariadenie, a
  izolácia aj vtedy, keď odvtedy pribudlo pravidlo, ktoré prepúšťa prevádzku.
* **Niekto zmenil iba niektoré z možností, ktoré nastavil DENIS** (*Firewall*, *Input Policy*, *Output Policy*),
  napríklad vypol firewall hosťa a dve politiky `DROP` nechal. Uvoľnenie nechá všetky, pomenuje tie, ktoré sú stále
  také, ako ich DENIS nastavil, a akcia zostane otvorená; pravidelná kontrola to hlási ako odchýlku. Nastavte možnosti
  v Proxmox VE tak, ako ich chcete, a akciu uvoľnite znova: zavrie sa, keď nezostane nič, čo nastavil DENIS. Keď je
  to, čo zostalo, to, čo chcete, zvoľte *Vyriešené ručne…* a potvrďte, že to preberáte
  ([Vynucovanie](../enforcement.md)).
* **Niekto zmenil všetky**: možnosti sú jeho, uvoľnenie ich nechá, povie to a akciu zavrie, ako predtým.

<!-- source-sha256: e14c9d7e0da4f018a6fdb9d4f0937bea1d986e4b1fa63021ea1a125ff2168de7 -->
