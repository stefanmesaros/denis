# Vynucovanie: Ubiquiti UniFi

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/unifi.md).*

Stav: **Overené na UniFi Network 10.6.106 / UniFi OS 5.1.33, UCG Ultra: zablokovanie zariadenia cez firewallovú politiku, zablokovanie toku a ich uvoľnenie (aj automatické vypršanie). Overené len pre bezdrôtových klientov (UCG Ultra s prístupovým bodom nanoHD, v laboratóriu vlastníka, 29. októbra 2026): zablokovanie zariadenia podľa MAC adresy klienta a odpojenie bezdrôtového klienta. Neoverené: blokovanie podľa MAC drôtového klienta (pri klientovi za iným switchom nevydržalo) a akcie s portami.** Overené akcie nenesú označenie *Experimentálny* a nepotrebujú ani jedno laboratórne nastavenie. Bezdrôtové testy: *Odpojiť bezdrôtového klienta* (udalosti kontroléra ukázali klienta odpojeného o 15:56:46 a znova pripojeného o 15:56:47: telefón sa zvyčajne pripojí hneď znova, čo je normálne); *Zablokovať zariadenie* podľa MAC (telefón sa nedokázal znova pripojiť so správnym heslom, ani po vypnutí a zapnutí Wi-Fi); uvoľnenie ručne (pripojil sa hneď); a automatický koniec po 5 minútach (pripojil sa bez akéhokoľvek zásahu). Všetko ostatné nižšie bolo postavené podľa verejne známeho správania kontroléra a skontrolované proti simulovanej konzole vo vlastných testoch DENIS.

DENIS sa do UniFi prihlasuje jedným z dvoch spôsobov, zvolených pre každý konektor v *Ako sa DENIS prihlasuje*: **lokálny účet** (používateľské meno a heslo, ako fungovala každá verzia pred 4.2) alebo **API kľúč** aplikácie Network (nové vo verzii 4.2), alebo **oboje**. Čo dokáže každý z nich, je v tabuľke nižšie. Cesta s API kľúčom bola postavená podľa oficiálnych dokumentov Integration API a odpovedí Cloud Gateway Ultra len na čítanie (Network 10.6.106) a skontrolovaná proti simulovanej konzole vo vlastných testoch DENIS; čo sa odvtedy overilo na skutočnej konzole, je v stave vyššie.

Laboratórne použitie: dve akcie firewallovou politikou (API kľúč), blokovanie podľa MAC **bezdrôtového** klienta a odpojenie bezdrôtového klienta sú overené a nepotrebujú laboratórne nastavenie. Blokovanie podľa MAC klienta, ktorého kontrolér neukazuje ako bezdrôtového (drôtový klient), za iným switchom nevydržalo, takže zostáva *Experimentálne*: DENIS ho odmietne, kým administrátor nezapol *Povoliť experimentálne konektory (laboratórne použitie)* aj *Povoliť experimentálne akcie (laboratórne použitie)* v *Nastavenia → Politika reakcie*, a žiada o zaškrtnutie upozornenia. Vypnutie portu switcha a karanténa portu navyše zostávajú za oboma prepínačmi. Uvoľnenie akcie funguje vždy.

Okrem vlastných odmietnutí tohto konektora prechádza každá akcia cez neho spoločnými ochranami DENIS, a to skôr, než sa čokoľvek odošle: lokálna slučka, nešpecifikované, všesmerové a multicastové adresy, samotný DENIS, brána a adresa alebo MAC v otvorenom upozornení `arp_conflict` sú odmietnuté a zoznam, ktorý DENIS nedokáže prečítať, akciu odmietne.

## Rýchle nastavenie (približne 10 minút)

**Čo musí byť v ceste.** *Zablokovať zariadenie* koná na kontroléri, na **MAC adrese** klienta: kontrolér už musí
klienta poznať (aspoň raz sa pripojil). **Drôtový** klient je otvorená otázka (pozri nižšie). Dve akcie s portami potrebujú **switch UniFi** (typ zariadenia
`usw`); brána ako Cloud Gateway Ultra nemá porty switcha toho druhu a odpojenie bezdrôtového klienta potrebuje
adoptovaný prístupový bod. DENIS sa musí dostať priamo na adresu kontroléra cez HTTPS (nie cez `unifi.ui.com`).
Od 4.2 je konektor UniFi firewallom v ceste ako ostatné: vyplňte **Siete, medzi ktorými tento firewall smeruje**
sieťami brány (napríklad `192.168.14.0/24`). Odpovede UniFi v dialógu Reagovať dostane len zariadenie s aktuálnou adresou v
niektorej z nich; pre akékoľvek iné zariadenie sú uvedené v
*Ďalšie zariadenia* a automatizácia ich nikdy nepoužíva. Akcie s portami konajú len na porte
switcha UniFi: dialóg Reagovať ich nikdy neponúka pre port switcha, ktorý DENIS číta cez SNMP (napríklad Cisco).

1. **Lokálny účet pre DENIS.** V UniFi OS: *Admins & Users → Create New Admin*, zaškrtnite *Restrict to Local Access Only*, dajte mu
   používateľské meno (napríklad `denis`) a dlhé náhodné heslo a rolu aplikácie Network *Site Admin* pre tú jednu lokalitu
   (alebo najmenšiu rolu, ktorá smie blokovať klientov; presné názvy rolí sa medzi vydaniami líšia). Nesmie to byť účet
   vlastníka a nesmie to byť cloudový (`ui.com`) účet s dvojfaktorovým prihlásením: taký účet sa cez lokálne API
   prihlásiť nedokáže.
2. **Zistite dve veci:** či je kontrolér **konzola UniFi OS** (Dream Machine, Cloud Gateway, Cloud Key Gen2+) alebo
   klasický softvérový kontrolér, a **krátky názov lokality** (`default`, pokiaľ nebola premenovaná; je v adrese aplikácie Network,
   `/network/<site>/`).
3. **V DENIS:** *Sieť → Sieťové prvky → + Pridať konektor…* → *Ubiquiti UniFi (lokálny kontrolér)*: **Adresa kontroléra**
   (`https://192.0.2.10`, bez cesty; pridajte `:port`, ak to nie je 443), **Krátky názov lokality**, **Používateľské
   meno**, **Heslo**, zaškrtnite **Toto je konzola UniFi OS (Dream Machine, Cloud Key Gen2+, …)** pri konzole (pri
   klasickom kontroléri nechajte prázdne; nesprávna voľba zlyhá pri prihlásení a nič nezmení), **Karanténny profil
   portu (názov alebo ID, voliteľné)** len ak ste ho vytvorili (pozri *Nastavenie*), a **Tieto MAC adresy nikdy
   neblokovať**: vlastný adaptér DENIS, brána, kontrolér a každý prístupový bod alebo switch, na ktorý sa spoliehate.
   **Overovať TLS certifikát** zostáva zaškrtnuté, ak je certifikát konzoly dôveryhodný; vlastný certifikát konzoly je
   samopodpísaný, takže ho vložte ako PEM do poľa **Pripnutý certifikát** (v laboratóriu môžete overovanie odškrtnúť).
   Stlačte **Testovať pripojenie**.
4. **Nastavenia → Politika reakcie:** zaškrtnite *Správcom povoliť blokovanie zariadení z DENIS*. Overené akcie nič ďalšie nepotrebujú. Dva laboratórne prepínače (*Povoliť experimentálne konektory* a *Povoliť experimentálne akcie*) otvárajú experimentálne akcie **každého** konektora: zaškrtnite ich len na vyskúšanie niektorej z nich.
5. **Prvý test na neškodnom zariadení:** *Reagovať → Zablokovať zariadenie* na testovacom klientovi na **5 minút**. Cieľ len s IP
   adresou je odmietnutý; plán potrebuje MAC klienta. Očakávajte: bezdrôtový klient je hneď odpojený;
   kontrolér ukazuje klienta ako *Blokované*; na konci času (alebo pri **Uvoľniť**) ho DENIS odblokuje. **Na skutočnej
   konzole blokovanie nevydržalo pre drôtového klienta za iným switchom** (kontrolér ho ukazoval ako *Blokované*, ale
   jeho prevádzka sa vrátila ešte pred uplynutím času): pre drôtové zariadenia použite metódu firewallovej politiky. Plán upozorní, keď
   kontrolér nehovorí, že klient je bezdrôtový, a metóda firewallovej politiky je tá, ktorú DENIS predvyberá, keď sú
   nastavené obe.

**Ak niečo zlyhá:** zlyhanie prihlásenia znamená, že účet je cloudový, má dvojfaktorové prihlásenie, nie je lokálny,
alebo zaškrtávacie políčko konzoly nezodpovedá druhu kontroléra; „the controller has no site of that name“ znamená, že krátky názov
lokality je nesprávny; klient, o ktorom „the controller has no record of“, sa na túto lokalitu nikdy nepripojil; port je odmietnutý ako
uplink, člen agregácie liniek, trunk alebo preto, že za ním je iné zariadenie UniFi alebo uvedená MAC.

**Čo každá akcia robí a ako sa overuje:** *Zablokovať zariadenie* pošle `block-sta` pre MAC a prečíta klienta späť
(`blocked`); *Odpojiť bezdrôtového klienta* pošle `kick-sta`, potom sa raz pozrie na zoznam klientov kontroléra a zaznamená, či je klient preč alebo sa znova pripojil (klient, ktorý sa hneď pripojí znova, je normálny výsledok, nie zlyhanie); **Uvoľniť** pošle `unblock-sta` len vtedy, keď je klient stále zablokovaný. **Predĺžiť** pridá čas k zostávajúcemu alebo nastaví nový koniec od teraz
([ako](../enforcement.md#aktívne-reakcie)) a potrebuje vaše heslo. Akcie s portami menia **jedno pole jednej položky portu** a prečítajú sa späť.
Na kontroléri sa nevytvára nič, čo by malo meno, takže nie je čo ručne upratovať.

## Čo každá akcia robí a čo nerobí

| Akcia | Čo DENIS posiela | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (`block_sta`) | `POST cmd/stamgr` `block-sta` pre MAC adresu klienta, potom prečíta klienta späť (`stat/user/{mac}`, `blocked`). Uvoľňuje sa cez `unblock-sta`, len kým je klient stále zablokovaný. | Blokuje podľa **MAC adresy**: cieľ len s IP adresou je odmietnutý. Bezdrôtový klient je hneď odpojený. **Nespoľahlivé pre drôtového klienta za iným switchom** (pozri nižšie): plán upozorní a spätné čítanie hovorí len to, že kontrolér ukazuje klienta ako zablokovaného. Klient, o ktorom kontrolér nemá záznam, je odmietnutý. |
| **Odpojiť bezdrôtového klienta** (`kick_sta`, „end sessions“) | `POST cmd/stamgr` `kick-sta`, po kontrole, že `stat/sta` ukazuje klienta pripojeného a bezdrôtového. | **Len bezdrôtoví klienti.** Drôtový klient, klient, ktorý nie je pripojený, a klient, ktorého riadok nehovorí, či je drôtový, sú odmietnuté. Klient sa môže hneď znova pripojiť: toto ukončí reláciu, klienta to nedrží vonku. Uvoľnenie len zavrie záznam: ukončenú reláciu nemožno vrátiť, nič sa neposiela. |
| **Vypnúť port** (`port_disable`) | `PUT rest/device/{id}` so zoznamom prepísaní portov zariadenia, v ktorom položka jedného portu používa vstavaný portový profil **Disabled** kontroléra. Port sa prečíta späť z kontroléra. | Nikdy nemení žiadny iný port, žiadne iné pole ani žiadny profil či sieť. Kontrolér bez profilu s menom Disabled odmietne. |
| **Karanténa** (`port_profile`) | Ten istý zápis, s položkou jedného portu na **portovom profile, ktorý ste vytvorili** pre karanténu. | DENIS nikdy nevytvára ani neupravuje portový profil ani sieť a nikdy nezapisuje firewallové pravidlo: čo karanténna sieť povoľuje, je vaša vlastná definícia. Profil musí niesť len svoju natívnu sieť (žiadne tagované siete), inak DENIS odmietne. |
| **Zablokovať zariadenie: firewallová politika na bráne** (`fw_policy`, API kľúč) | Jedna zónová **firewallová politika** na každú dvojicu zón: zo zóny siete zariadenia do každej zóny lokality, vrátane vlastnej zóny zariadenia, okrem zóny **Gateway** (pokiaľ to nezaškrtnete). Každá politika má akciu **BLOCK** (ticho zahodené, nikdy REJECT), zdrojový filter presne jednej položky, adresy zariadenia ako `a.b.c.d/32` (len IPv4: DENIS ešte nedokáže určiť sieť adresy IPv6 a odmietne ju), a je v poradí svojej dvojice zón **prvá**; poradie sa prečíta späť. Neskoršie blokovanie dá svoju politiku ako prvú, takže skoršia politika DENIS stojí len za vlastnými politikami DENIS, čo sa stále počíta ako v platnosti; politika niekoho iného pred ňou nie. Spätné čítanie porovná celú politiku s tým, čo DENIS zapísal (akcia, zóny, jedna adresa, rodina adries, `matchOpposite` a pri toku protokol a port): politika zmenená v konzole je *nepotvrdená*. Uvoľňuje sa zmazaním politík. | Porovnáva **IP adresu** zariadenia, nie jeho MAC adresu: iná adresa zariadenia (IPv6, iná sieť) sa neblokuje a plán to hovorí. **Prevádzka vnútri vlastnej siete zariadenia sa prepína a nikdy sa nedostane na bránu: neblokuje sa.** Zariadenie sa stále dostane k samotnej bráne (DHCP, DNS), takže si ponechá adresu a zostáva viditeľné. **Či sa preruší už otvorené spojenie, sa netestovalo.** Zariadenie na chránenom zozname, vlastná adresa brány a adresa v žiadnej sieti lokality sú odmietnuté. |
| **Zablokovať spojenie** (`fw_flow`, API kľúč) | Jedna firewallová politika zo zóny zdroja do zóny cieľa (`External` pre adresu na internete), s cieľovou adresou ako jednou položkou `/32` a s portom a protokolom toku, keď ich má **[verify the port and protocol filter shape on the console]**. Umiestnená ako prvá vo svojej dvojici, prečítaná späť, zmazaná pri uvoľnení. | Len prevádzka, ktorá prechádza bránou. Len s lokálnym účtom sa neponúka. Jedna politika pokrýva jeden smer: blokovanie v oboch smeroch sa odmietne (4.10.1); druhý smer zablokujte ako samostatnú akciu. |

### Čo dve akcie s portami odmietajú (a nedá sa im povedať inak)

Mení sa len port, o ktorom kontrolér ukazuje, že je obyčajným portom **switcha** UniFi (typ zariadenia `usw`). Port sa číta znova tesne pred zápisom a port, ktorý sa od plánu zmenil, je odmietnutý. Odmietnuté:

* **uplink** (`is_uplink`), člen alebo hlavný port **agregácie liniek**, **zrkadlový** port;
* port so **susedom LLDP**, port, za ktorým je **iné zariadenie UniFi** lokality (jeho MAC v tabuľke MAC portu alebo ako LLDP chassis: prístupové body, iné switche, brána), a port, za ktorým je **MAC adresa z vášho chráneného zoznamu**. Kontrolér o zariadeniach, ktoré nespravuje, nič nevie, preto **uveďte samotný DENIS, svoju bránu a kontrolér v *Tieto MAC adresy nikdy neblokovať*** (sú to aj zariadenia, cez ktoré sa k DENIS dostávate). Port, za ktorým je niektoré z nich, je potom odmietnutý;
* **trunk**: port, ktorého profil nesie vlastný zoznam tagovaných sietí (`forward: customize`);
* port so **sieťami nastavenými priamo na porte**, popri jeho profile (4.10.1): DENIS mení iba profil a nevie určiť, ktorým z dvoch sa switch riadi;
* port, ktorý DENIS nedokáže prečítať, port, ktorý je už vypnutý, neznámy switch, zariadenie, ktoré nie je switch, číslo portu, ktoré nie je číslo od 1 do 256.

Karanténa je odmietnutá aj pre port s **viac než jedným zariadením** za ním, s **hlasovou sieťou** (za ním je pravdepodobne telefón) alebo pod **riadením portu 802.1X**. Port, ktorý prenáša vlastné tagované siete (profil „All“, továrenské predvolené nastavenie), žiada o zaškrtnutie: DENIS nahradí celý profil portu, takže potom nesie len karanténny profil.

DENIS drží jednu aktívnu akciu na port: vypnutie a karanténa toho istého portu nemôžu byť aktívne naraz.

### Ako sa zapisuje zoznam prepísaní

`port_overrides` zariadenia sa nahrádzajú ako celok jedným `PUT`. DENIS preto prečíta zariadenie tesne pred zápisom, zmení **len jednu položku jedného portu** (len jej `portconf_id`), každú ďalšiu položku ponechá presne tak, ako ju nahlásil kontrolér, a zapisuje pod zámkom na inštanciu kontroléra. Uvoľnenie zmení späť **len to jedno pole**, a len kým položka stále ukazuje profil DENIS: ak niekto medzitým dal port na iný profil, DENIS ho nechá tak a povie to v krokoch. Ak položka predtým neexistovala, znova sa odstráni; ak existovala, všetko ostatné v nej (meno, režim PoE) zostane tak, ako je v tej chvíli.

## Blokovanie domény: neponúka sa (4.5)

Firewallové politiky konzoly dokážu porovnať **doménu** ako cieľ (zdokumentované na stránkach pomoci Ubiquiti) a klient tretej strany pre Integration API modeluje filter domény v politike (najlepší odhad pre názvy polí). DENIS nenašiel **žiadnu dokumentáciu Ubiquiti k tomu poľu v rozhraní, ktoré používa**, a nebude zapisovať jazyk pravidiel, ktorý nedokáže skontrolovať, preto sa *Zablokovať doménu* na UniFi **neponúka**. Nič sa neskúšalo. Náhradná cesta je rovnaká ako všade: zablokujte adresy, na ktoré sa meno prekladá (*iba adresy, môžu sa zmeniť*) metódou firewallovej politiky.

## Druhy kontrolérov

* **Konzola UniFi OS** (Dream Machine, Cloud Gateway, Cloud Key Gen2+): prihlásenie na `/api/auth/login`, API pod `/proxy/network` a každé volanie nesie `X-Csrf-Token` z prihlásenia. Keď odpoveď nesie novší token (`X-Updated-Csrf-Token`), DENIS odvtedy používa ten.
* **Klasický kontrolér** (softvérový alebo vlastný): prihlásenie na `/api/login`, bez prefixu, bez hlavičky CSRF.
* Konfigurácia hovorí, o ktorý ide (**bez predvolenej hodnoty**). Nesprávna voľba zlyhá pri prihlásení a nič nezmení.
* **Lokalita:** krátky názov lokality (`default`, pokiaľ nebola premenovaná). Akcie nové vo verzii 4.1 pred čímkoľvek iným skontrolujú, že kontrolér má lokalitu s tým menom (`GET /api/self/sites`).
* **Lokálny účet a relácia:** **lokálny** účet kontroléra s používateľským menom a heslom, prihlásený pre každú akciu a zahodený po jej skončení. Cloudový (`unifi.ui.com`) účet s dvojfaktorovým prihlásením sa cez lokálne API prihlásiť nedokáže. Blokovanie klienta, odpojenie bezdrôtového klienta a dve akcie s portami ho používajú (`cmd/stamgr`, `rest/device`), bez zmeny.
* **API kľúč:** posiela sa ako hlavička `X-API-KEY` na Integration API pod `/proxy/network/integration/v1` (vlastný samopodpísaný certifikát konzoly: vložte ho do poľa *Pripnutý certifikát* alebo dajte konzole certifikát, ktorému DENIS dôveruje; *Overovať TLS certifikát* vypnite len v dôveryhodnej sieti). Cez neho sa čítajú zoznam klientov, siete, zóny firewallu a firewallové politiky a cez neho sa pridávajú, zoraďujú a mažú vlastné firewallové politiky DENIS. Zoznamy sa čítajú po stránkach, najviac 4000 položiek; dlhší zoznam je odmietnutý, nečíta sa čiastočne, a rovnako odpoveď, ktorá nie je zoznam (stránka proxy, prázdne telo), alebo zoznam, ktorý skončí pred počtom, ktorý konzola udala: uvoľnenie nikdy nevyvodí „nič nezostalo“ zo zoznamu, ktorý nedokázalo prečítať. Lokalita s viac než 64 sieťami je odmietnutá rovnako. Keď adresu obsahuje viac sietí, o jej zóne rozhoduje tá s najdlhším prefixom. *Testovať pripojenie* prečíta verziu Network (pre firewallové politiky s kľúčom treba 9.4 alebo novšiu), lokalitu, zóny (žiadne znamenajú, že lokalita nepoužíva zónový firewall), jednu politiku a jedného klienta a nič nezapisuje. Príliš stará verzia alebo lokalita bez zón test zlyhá, so samotným API kľúčom aj s oboma prihláseniami (metódy firewallových politík by nefungovali). Len s API kľúčom sú metódy lokálneho účtu (zablokovanie klienta, odpojenie, akcie s portami) odmietnuté už v pláne a firewallové politiky len s lokálnym účtom, skôr než sa čokoľvek odošle.
* UniFi hosťované v cloude (`unifi.ui.com`) je mimo rozsahu: DENIS sa musí na kontrolér dostať priamo.

## Nastavenie

1. Vytvorte (alebo znova použite) **lokálny účet** kontroléra pre DENIS. Na blokovanie klientov stačí *Site Admin* pre tú jednu lokalitu; zmena nastavení portu switcha potrebuje právo upravovať zariadenia lokality **[verify]**. Nepoužívajte účet vlastníka.
2. Poznamenajte si, či je kontrolér **konzola UniFi OS** alebo **klasický** kontrolér, a **krátky názov lokality**.
3. **Karanténny profil portu (voliteľný).** V kontroléri vytvorte profil *Switch Ports* (Settings → Profiles): jeho **natívna sieť** je vaša karanténna VLAN s DHCP a pravidlami, ktoré tam chcete, a nenesie **žiadne tagované siete**. Jeho **meno alebo id** zadajte do *Karanténny profil portu (názov alebo ID, voliteľné)*. Ak ho necháte prázdne, karanténa portu je vypnutá.
4. *Sieť → Sieťové prvky* → **Ubiquiti UniFi** → **Pridať…**: adresa kontroléra (`https://host[:port]`, bez cesty), lokalita, používateľské meno, heslo, zaškrtávacie políčko konzoly, karanténny profil portu a **MAC adresy, ktoré sa nikdy neblokujú**: vlastný adaptér DENIS, brána, kontrolér a každý prístupový bod alebo switch, na ktorý sa spoliehate.
5. **Pri akcii s portom** je cieľom **MAC adresa** switcha a **číslo portu**, ako ho čísluje kontrolér (1 až 256).

### S API kľúčom (4.2)

1. V UniFi OS vytvorte lokálneho administrátora pre DENIS (napríklad `denis`) s prístupom len k aplikácii **Network**, so vzdialeným prístupom vypnutým. Kľúč nesie **všetky práva administrátora, ktorý ho vytvoril**, a pre kľúč neexistuje užší rozsah: kľúč môže zmeniť každé nastavenie Network, ktoré môže tento administrátor. Potrebná je rola, ktorá administrátorovi dovoľuje pridávať firewallové politiky (*Site Admin* stačí **[verify the smallest role; a View Only admin's key must be refused when it writes]**).
2. Prihlásený ako tento administrátor otvorte aplikáciu Network, *Settings → Control Plane → Integrations*, a vytvorte **API kľúč**. Ukáže sa raz.
3. V konektore zvoľte *Ako sa DENIS prihlasuje*: **API kľúč** (alebo **Oboje**, aby zostalo aj blokovanie klienta a akcie s portami lokálneho účtu), vložte kľúč a zaškrtnite **Povoliť DENIS vytvárať firewallové politiky na tejto konzole**. Len s kľúčom môže používateľské meno zostať prázdne.
4. Voliteľné: *Firewallové politiky blokujú aj prístup zariadenia k bráne (DHCP, DNS)* (predvolene vypnuté) a *Najviac firewallových politík DENIS na tejto lokalite* (predvolene 50: DENIS odmietne blokovanie, ktoré by to prekročilo).
5. Lokalita musí používať **zónový firewall** (Network 9 a novšie naň migrujú). *Testovať pripojenie* povie, keď ho nepoužíva.

## Odblokovanie, uvoľnenie a vypršanie

* **Blokovanie klienta:** uvoľňuje sa cez `unblock-sta` len vtedy, keď je klient stále zablokovaný. Klient, ktorého už odblokoval niekto iný, sa nechá na pokoji.
* **Čo sa počíta ako odpoveď o klientovi (4.9.0).** DENIS číta `stat/user/{mac}` na lokalite konektora a berie
  len záznamy v `data`, ktoré pomenúvajú tohto klienta (`mac`). `"blocked": true` je zablokovaný, `"blocked": false` nie je. Záznam
  klienta bez kľúča `blocked` sa číta ako nezablokovaný (najlepší odhad: klient, ktorého kontrolér nikdy neblokoval,
  taký kľúč nemá; na skutočnom vybavení sa to nevidelo). Čokoľvek iné je *nevie určiť*: `blocked`, ktoré nie je true ani
  false, záznamy, ktoré si odporujú, zoznam, ktorý obsahuje len iných klientov, a tiež žiadny záznam klienta na tej lokalite (`404`
  alebo prázdny zoznam). Blokovanie klienta, o ktorom kontrolér nemá záznam, je odmietnuté ako predtým. Uvoľnenie, ktoré to nevie určiť,
  nič nezapisuje, nikdy nehovorí *obnovené* a necháva akciu aktívnu (*Odstránenie zlyhalo*), aby sa znova uvoľnila, keď
  kontrolér odpovie jasne; alebo odstráňte blokovanie v kontroléri a záznam zavrite cez *Vyriešené ručne*.
* **Iný kontrolér alebo lokalita.** Blokovanie sa uvoľňuje len na kontroléri a lokalite, na ktorých vzniklo: keď
  konektor ukazuje na inú adresu alebo inú lokalitu, uvoľnenie je odmietnuté (*Odstránenie zlyhalo*) a nič sa neposiela.
  Zmena lokality konektora s aktívnymi akciami žiada rovnaké potvrdenie ako zmena jeho adresy (4.9.0).
* **Akcie na portoch:** pozri vyššie. Uvoľnenie, ktoré kontrolér odmietne, necháva akciu aktívnu, označenú a opakovanú; nikdy sa nezavrie.
* **Vypršanie** vráti akciu po jej trvaní, nech hovorí núdzový vypínač, hodinový limit aj oba laboratórne prepínače čokoľvek.
* Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`). Blokovanie klienta, ktoré vytvorilo staré *Blokovať…*, kontrola pri štarte vo verzii 4.9.0 premení na obyčajnú akciu a uvoľňuje sa ako taká, keď jeho záznam pomenúva kontrolér a lokalitu, na ktoré konektor teraz ukazuje (inak je označené na uvoľnenie ručne, Stav `nac_old_row_other_destination`); akýkoľvek iný záznam starej cesty sa uvoľní na kontroléri a zavrie cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)).

## Keď sa blokovanie na kontroléri zmení (4.5)

* **Firewallové politiky.** Hodinová kontrola a **Skontrolovať** zavrú akciu ako odstránenú mimo DENIS len vtedy, keď nezostala žiadna z jej
  politík. Politika niekoho iného (alebo inej inštalácie DENIS), ktorá stojí pred politikou DENIS v jej dvojici zón,
  politika zmenená alebo vypnutá na konzole alebo odstránená jedna z viacerých politík necháva akciu v platnosti s
  upozornením; uvoľnenie stále zmaže, čo zostalo.
* **Politika premenovaná alebo s novým popisom v konzole (4.10.1).** Kým jej popis pre túto akciu stále hovorí *DENIS
  managed*, premenovaná politika je odchýlka a uvoľnenie ju zmaže. Politika, ktorá si nechala meno, ale prišla o ten
  popis, sa nezmaže, lebo DENIS nevie dokázať, že ju vytvoril: uvoľnenie sa odmietne a povie to. Zmažte politiku v
  konzole, alebo ju premenujte, ak má zostať, a akciu uvoľnite znova.
* **Karanténa.** Karanténa, ktorej portový profil teraz prepúšťa tagované siete, necháva akciu v platnosti s
  upozornením.
* **Siete nastavené priamo na porte (4.10.1).** UniFi môže ukladať siete do vlastných nastavení portu, popri jeho
  profile, a tie môžu mať prednosť pred karanténnym profilom (najlepší odhad podľa údajov kontroléra). Karanténa
  takého portu sa odmietne: najprv ich na porte zrušte. Siete nastavené na porte po karanténe nechajú akciu v
  platnosti s oznámením.
* **Dve akcie na jednom porte.** Port na karanténnom portovom profile sa navrch nevypína (najprv uvoľnite
  karanténu): uvoľnenie vypnutia by inak karanténu vrátilo bez akcie, ktorá by ju ukončila.
* **Uvoľnenie po zmazaní predchádzajúceho profilu.** Port dostane profil z tabuľky portov switcha a krok
  to povie, namiesto odmietnutia pri každom opakovaní. Riadok portu bez údajov na vrátenie hovorí, aby ste port zmenili v kontroléri
  a akciu označili ako vyriešenú.
* **Port, za ktorý DENIS nevidí.** Ak v odpovedi kontroléra chýba tabuľka adries portu, zoznam zariadení lokality
  alebo samotný switch v tom zozname, port sa odmietne: DENIS nevie určiť, čo je za ním.
* **Odpoveď bez zoznamu vlastných nastavení portov (port override).** DENIS tento zoznam zapisuje späť celý. Ak ho
  kontrolér nepošle, akcia s portom sa vždy odmietne (`port_list_missing`, 4.11.0; predtým to bolo upozornenie na
  zaškrtnutie), v pláne a znova tesne pred zápisom: nastavenia ostatných portov by sa stratili. Prázdny zoznam je
  odpoveď a zapisuje sa doň. Uvoľnenie bez zoznamu povie, že DENIS nevie určiť, či je port stále taký, ako ho DENIS
  nastavil; akcia zostáva v platnosti a dá sa uvoľniť znova, ručne alebo cez DENIS, keď kontrolér zoznam pošle.
  Uvoľnenie sa skončí iba vtedy, keď samotný port už ukazuje iný profil, ako pri porte, ktorý niekto zmenil.
* **Jeden zámok na konzolu a lokalitu** pre zoznam prepísaní portov, ako pre poradie firewallu: dve inštancie konektorov
  jednej lokality si nikdy neprekladajú čítanie a zápis.
* **Vlastná cesta DENIS ku kontroléru.** Port, za ktorým je niektorá z vlastných hardvérových adries tohto stroja, je odmietnutý,
  ako port s chránenou adresou.
* Uvoľnenie nezastaví MAC pridaná na chránený zoznam po blokovaní.
* Blokovanie súkromnej (náhodnej) MAC adresy v pláne hovorí, že zariadenie sa môže vrátiť s inou.

## Osirelé objekty

Akcie lokálneho účtu **na kontroléri nevytvárajú žiadny pomenovaný objekt**: záznamom je účtovná kniha (údaje na vrátenie akcie s portom držia switch, port, či prepísanie existovalo, a profil na vrátenie).

Firewallové politiky cesty s API kľúčom sa volajú `denis-<install tag>-<action>-<n>` a nesú popis `DENIS managed; owner <tag>; action <id>; by <login>; expires <time>` (nikdy váš dôvod). Politika je od DENIS len vtedy, keď to hovoria jej meno, popis aj vlastný pôvod konzoly `USER_DEFINED`: vaša politika s podobným menom sa nikdy nevypisuje, nemení ani neodstraňuje. Zosúladenie vypisuje také politiky, za ktorými nestojí žiadna aktívna akcia, ako osirelé, a môžete ich odstrániť zo *Sieť → Reakcia*. Politika, ktorú v konzole zmažete alebo vypnete, sa hlási ako *Zmenené mimo DENIS*; DENIS ju nevracia. Ak niekto zmení poradie dvojice zón, kým DENIS umiestňuje svoju politiku, akcia sa označí ako nepotvrdená a politika zostáva v platnosti. Umiestnenie politiky číta a zapisuje poradie jej dvojice zón pod jedným zámkom na adresu konzoly a lokalitu, takže dva konektory tej istej lokality si nikdy neprekladajú prácu. Kým účtovná kniha obsahuje akcie firewallových politík konektora, zoznam osirelých, ktorý sa nedá prečítať (už žiadny API kľúč), je chyba a zostáva zobrazený posledný zoznam.

## Čo je overené

**Na skutočnej konzole UniFi** (UniFi Cloud Gateway Ultra, UniFi Network 10.6.106, UniFi OS 5.1.33, API kľúč, zónový firewall, 2026-10): *Zablokovať zariadenie* firewallovou politikou, *Zablokovať spojenie* a ich uvoľnenie ručne, skôr aj pri vypršaní. S prístupovým bodom nanoHD (29. októbra 2026): blokovanie podľa MAC a odpojenie bezdrôtového klienta. Netestované na skutočnom vybavení: akcie s portami (potrebujú switch UniFi); zostávajú *Experimentálne*. Blokovanie klienta podľa MAC (prihlásenie *Oboje*) sa vyskúšalo na drôtovom klientovi za iným switchom a **nevydržalo**: kontrolér ukazoval klienta ako zablokovaného a DENIS to prečítal späť, ale prevádzka sa vrátila pred uplynutím času; pre klienta, ktorý nie je bezdrôtový, zostáva *Experimentálne*. Vo vlastných testoch DENIS proti simulovanému kontroléru: staré cesty robia tie isté volania a riadok účtovnej knihy ako kód spred 4.1 na konzole aj na klasickom kontroléri; blokovanie a uvoľnenie; odmietnutie neznámeho, už zablokovaného alebo chráneného klienta a IP adresy; rotácia CSRF tokenu; lokalita, ktorú kontrolér nemá; stratené odpovede, odmietnuté zápisy a chyby servera; vypnutie a karanténa portu s každým prepísaním ponechaným, ako bolo, každé tvrdé odmietnutie z tabuľky vyššie, port, ktorý sa zmení medzi plánom a použitím, uvoľnenie, ktoré nechá zmenený port na pokoji, uvoľnenie, ktoré kontrolér odmietne; bezdrôtové odpojenie a jeho odmietnutia; vypršanie, ktoré ignoruje núdzový vypínač, limit a oba laboratórne prepínače; laboratórne odmietnutia, ktoré neposielajú žiadne požiadavky; blokovanie toku odmietnuté bez požiadaviek. Cloud Gateway Ultra nemá porty switcha UniFi: skutočný test akcií s portami potrebuje switch UniFi.

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `GET stat/device/{mac}` vracia `_id` zariadenia, `type` (`usw` pre switch), `port_table` (pre každý port `port_idx`, `is_uplink`, `aggregated_by`, `op_mode`, `portconf_id`, `enable`, `lldp_table`, `mac_table`) a `port_overrides`. Port bez `is_uplink` je neznámy a odmietnutý.
* `PUT rest/device/{id}` s `{"port_overrides": [...]}` nahradí zoznam, na switchi začne platiť bez ďalších krokov a port, ktorého položka používa profil Disabled, spadne.
* `GET rest/portconf` vypisuje profily s `_id`, `name`, `forward` (`all`, `native`, `customize`, `disabled`), `native_networkconf_id`, `voice_networkconf_id` a `dot1x_ctrl`; vstavaný profil s menom `Disabled` má `forward: disabled`.
* `GET stat/sta` vypisuje pripojených klientov s `is_wired`; `kick-sta` ukončí bezdrôtovú reláciu.
* **Čo `block-sta` robí drôtovému klientovi.** UniFi dokumentuje blokovanie ako odpojenie bezdrôtových klientov. Na UCG Ultra (Network 10.6.106) nezastavilo drôtového klienta za iným switchom, hoci ho kontrolér ukazoval ako zablokovaného (2026-10-21). Pre drôtové zariadenia použite metódu firewallovej politiky.
* Že aplikácia Network zachová blokovanie klienta po reštarte konzoly.
* Rola, ktorú potrebuje obmedzený účet na zápisy portov.

## Obmedzenia

* Jedna lokalita na inštanciu konektora.
* Firewallové politiky (API kľúč): len prevádzka cez bránu; v tejto verzii sa nezapisuje žiadne ACL pravidlo na switchi UniFi (konzola použitá na testovanie neponúka switch ACL); karanténa a akcie s portami zostávajú na lokálnom účte.
* Prevádzka vnútri VLAN, ktorá sa prepína, nesmeruje, nikdy neprechádza bránou: blokovanie klienta na kontroléri je jediná kontrola, ktorá ju pokrýva, a jeho správanie pre drôtového klienta je neznáma vyššie.
* Akcia s portom switcha nie je firewallové pravidlo: odreže alebo presunie port so všetkým, čo je za ním. Zariadenia, ktoré switch na porte uvádza (`mac_table`), sa porovnajú so [zoznamom Nezasahovať](../enforcement.md#zariadenia-nezasahovať) a plán ich pomenuje.
* Lokálna prihlasovacia relácia sa drží v pamäti (pozri *Limity prihlásenia* nižšie); keep-alive neexistuje.

## Limity prihlásenia

Kontrolér UniFi obmedzuje, ako často sa jeden účet môže prihlásiť (HTTP 429). Pri *Ako sa DENIS prihlasuje = Oboje* sa DENIS prihlasuje lokálnym účtom pre blokovanie klienta, ukončenie bezdrôtovej relácie a akcie s portami. Od 4.2.1 sa prihlási **raz** a tú reláciu znova používa na kontroly plánu, *Skontrolovať znova*, *Testovať pripojenie* a akcie, až 10 minút bez použitia a celkovo 30 minút. Relácia žije len v pamäti (nikdy na disku, v protokole ani v účtovnej knihe) a zahodí sa hneď, ako sa zmení adresa, používateľské meno alebo heslo, alebo keď kontrolér odpovie, že vypršala (DENIS sa potom prihlási ešte raz). Cesta s API kľúčom prihlásenie nepotrebuje.

Keď kontrolér odpovie 429, DENIS počká, ako dlho kontrolér žiada (`Retry-After`, najviac 2 minúty; 1 minútu, ak to nepovie), skôr než sa pokúsi znova prihlásiť, a ukáže „UniFi obmedzuje, ako často sa môže DENIS prihlásiť. Počkajte niekoľko minút a skontrolujte znova.“ To je dočasná odpoveď, nie odmietnutie od DENIS: nič sa nezmenilo a neskoršia kontrola funguje.

Použite pre DENIS **vyhradený lokálny účet** (rola obmedzená na to, čo DENIS potrebuje, nie váš vlastný administrátorský účet), aby sa prihlásenia DENIS a vaše nikdy nepočítali proti sebe.

## Prihlasovacie údaje

Používateľské meno (obyčajná konfigurácia), heslo (`nac.unifi.password`) a API kľúč (`nac.unifi.api_key`), oba v šifrovanom úložisku tajomstiev, vo formulári len na zápis. Ani jeden sa nikdy nezapisuje do účtovnej knihy, plánu, krokov, auditného záznamu, oznámenia, riadka protokolu ani balíka podpory; chyba z konzoly sa skráti na stav a kód skôr, než ju DENIS uloží.

## Viditeľnosť klientov (len čítanie, 4.3)

So zaškrtnutým **Čítať klientov, ktorých vidí tento controller (len čítanie)** DENIS vypisuje klientov, ktorých vidí konzola, a ukazuje ich na
*Sieť → Mapa* (Wi-Fi klienta pod jeho prístupovým bodom s jeho SSID a VLAN), v paneli zariadenia na mape („Seen on SSID
Corporate, VLAN 120, via AP-07 of UniFi A, 2m ago“) a ako *N videných klientov* v riadku konektora v *Sieť →
Sieťové prvky*. **Nikdy nezapisuje**: každá požiadavka je `GET` (plus prihlásenie lokálneho účtu), na konzole sa nič neblokuje,
neodpája ani nemení a nič z toho, čo prečíta, nerozhoduje o reakcii ani nezmierňuje jej podmienky: port switcha, ktorý DENIS číta cez
SNMP, si na mape ponecháva svoje miesto a akcie s portami, plány a ochrany nikdy nepoužívajú to, čo hlási kontrolér.

* **Pre nový konektor UniFi predvolene zapnuté.** Konektor vytvorený pred 4.3 nečíta nič, kým administrátor nezaškrtne
  políčko (Upraviť konektor). Odškrtnutie zabudne, čo sa prečítalo.
* **Čo sa číta**, každé 2 minúty, len vedúcim uzlom:
  * s lokálnym účtom: `GET {prefix}/api/s/{site}/stat/sta` (práve pripojení klienti: MAC, IP, meno hostiteľa, drôtový alebo
    bezdrôtový, prístupový bod, SSID, VLAN, signál, switch a port, prvé a posledné videnie, vlastný príznak blokovania konzoly) a
    `GET .../stat/device` (mená prístupových bodov, switchov a brány). `{prefix}` je `/proxy/network` na
    konzole UniFi OS, nič na klasickom kontroléri;
  * len s API kľúčom: `GET /sites/{id}/clients` a `/sites/{id}/devices` z Integration API (stránkované). To dáva
    klienta, jeho adresu, drôtový alebo bezdrôtový a zariadenie, ku ktorému je pripojený, ale **žiadne SSID, VLAN, signál ani port**;
    riadok Zariadenia to hovorí.
* **Oprávnenia:** na čítanie stačí lokálny účet s rolou *View Only* pre aplikáciu Network alebo kľúč vytvorený takýmto
  administrátorom. Ak konektor aj koná, použite osobitný účet.
* **Hranice:** najviac 4 000 klientov na čítanie (20 stránok po 200) a 1 000 spravovaných zariadení; každý text orezaný na 96
  znakov; 15 s na požiadavku; odpoveď konzoly obmedzená veľkosťou. Dlhší zoznam je *čiastočné* čítanie: klienti, ktorých
  nepomenúva, sa ponechajú, ako boli, nikdy sa neberú ako preč. Po neúspešnom čítaní sa ponechá posledný zoznam, ďalšie čítanie čaká
  dlhšie (až 30 minút) a po troch vynechaných čítaniach Stav povie, že konzola sa nedala prečítať.
* **Priraďovanie:** podľa MAC adresy v rámci lokality konektora, potom podľa IP adresy, ktorú drží presne jedno zariadenie tej lokality
  (klient, ktorého konzola pozná pod inou MAC). Klient, ktorého DENIS nepozná, nevytvorí zariadenie. Zariadenie s
  náhodnou MAC sa nikdy nepriraďuje podľa adresy. Roaming, nová adresa alebo nová VLAN sa v paneli ukazuje ako *Predtým: ...*.
* **Overené pomocou:** overené na Cloud Gateway Ultra (Network 10.6.106): MAC klienta a príznak drôtový/bezdrôtový. Neoverené na
  hardvéri: MAC switcha a port, VLAN, posledné videnie a každé bezdrôtové pole: polia `stat/sta`
  `essid`, `vlan`, `ap_mac`, `sw_mac`, `sw_port`, `signal`, `first_seen`, `last_seen` a funkcia zariadenia
  `accessPoint` v Integration API sú v kóde označené *unverified*, takže to, kde je drôtový klient umiestnený na svojom switchi a porte, stojí na
  poliach, ktoré ešte žiadny hardvér nepotvrdil. Vo vlastných testoch DENIS (simulovaná konzola): drôtoví a bezdrôtoví klienti, 800 klientov na štyroch
  stránkach, zoznam dlhší než hranica, roaming medzi dvoma prístupovými bodmi, nedostupná konzola, chybné odpovede a
  to, že sa nikdy neposiela nič iné než čítanie.

### Kde je zapojený (4.4)

So zapnutým čítaním klientov DENIS číta aj to, na čom visí každý prístupový bod a switch, takže mapa už nenechá prístupový
bod voľne: nakreslí sa pod svojou bránou alebo switchom, s portom na tom switchi, keď ho konzola uvádza, alebo sa označí ako
*Wi-Fi mesh*, keď visí na inom prístupovom bode cez vzduch. Stránka zariadenia Wi-Fi klienta to hovorí slovami: *Wi-Fi
„Unifi“ na Nano HD, signal -54 dBm*, a pod tým *Nano HD je pripojený k Ubiquiti Cloud Gateway Ultra*. Zariadenie, ktoré konzola
takto umiestni, nemá tlačidlo „Umiestniť ručne…“: človek nemá dôvod umiestňovať ho ručne.

* **Lokálny účet:** `stat/device` dáva každému prístupovému bodu alebo switchu `uplink` (MAC nadradeného `uplink_mac`,
  médium `type`, port nadradeného `uplink_remote_port`) alebo `last_uplink`, keď je teraz offline. Tvar je
  **neoverený** na hardvéri nad rámec polí videných v laboratóriu; vlastný `uplink` brány je jej internetová strana a
  ignoruje sa.
* **Len API kľúč:** použije sa `uplinkDeviceId` (alebo `uplink.deviceId`) z Integration API, keď ho zoznam zariadení nesie;
  ak nie, nič sa nenakreslí.
* **Nikdy sa neháda:** keď konzola nepomenuje nadradeného alebo pomenuje takého, ktorého DENIS nepozná, zariadenie zostane, kde
  bolo (pod uzlom konektora alebo bránou). Cyklus nadradených sa prereže. Switch, ktorý DENIS číta cez SNMP, si ponecháva svoje miesto.
* **Chýbajúci port:** keď konzola pomenuje nadradeného, ale nie port (chýba `uplink_remote_port`), a nadradený je
  switch, ktorý DENIS číta cez SNMP, [spojenie portu](../switches.md#spojenie-portu-port-prístupového-bodu-alebo-switcha-ktorý-kontrolér-neuviedol)
  ho doplní z toho switcha, len keď zodpovedá presne jeden port.
* Riadok na mape hovorí *hlásené controllerom*: je to slovo konzoly, nie kábel, ktorý DENIS videl, a nič
  o reakcii nerozhoduje ani kvôli tomu nezmierňuje jej podmienky. `GET /api/topology/controller-clients` ho prenáša ako `infra[].uplink`.

## Zmeny konfigurácie (4.6.0, Experimentálne)

Vypnuté, kým pre tento konektor nezaškrtnete *Upozorniť ma, keď sa zmení konfigurácia poslaná do zariadenia (Experimentálne)*. Každých
15 minút DENIS lokálnym účtom konektora číta zoznam zariadení lokality (`GET {prefix}/api/s/<site>/stat/device`)
(len GET, nič sa nezapisuje) a berie len id a verziu konfigurácie (`cfgversion`) každého zariadenia. Hovorí,
**že sa zmenila konfigurácia, ktorú kontrolér poslal do zariadenia**, a pre koľko zariadení, nikdy pre ktoré. Ide o
**čiastočné** sledovanie a zmena **môže nasledovať aj po aktualizácii kontroléra alebo zariadenia**. Pridané alebo
odstránené zariadenie sa nehlási ako zmena konfigurácie. DENIS nikdy nečíta nastavenia lokality ani Wi-Fi siete (obsahujú
tajomstvá). Potrebuje lokálny účet: len s API kľúčom ukazuje „neponúkané“. Namerané na Cloud Gateway Ultra
s nanoHD (overené; verzia aplikácie Network nebola zaznamenaná); podrobnosti, obmedzenia a čo je stále otvorené:
[Zmeny konfigurácie](../config-changes.md#unifi-konfigurácia-poslaná-do-zariadenia).

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Karanténny profil portu (názov alebo ID, voliteľné)**: Portový profil switcha, ktorý ste v kontroléri vytvorili pre karanténu: jeho natívna sieť je vaša karanténna VLAN a nenesie žiadne tagované siete. DENIS naň dá jeden port a vráti starý profil, a nič iné: čo VLAN povoľuje, rozhodujú vaše vlastné pravidlá. DENIS nikdy nevytvára ani neupravuje portový profil ani sieť. Ak ho necháte prázdne, karanténa portu je pre tento kontrolér vypnutá.
- **Tieto MAC adresy nikdy neblokovať**: Adresy, ktoré DENIS nikdy neblokuje a od ktorých nikdy nepresunie port switcha. Uveďte tu samotný DENIS, svoju bránu a kontrolér, ako aj akékoľvek iné zariadenie, ktoré DENIS nikdy nesmie odrezať: port switcha, za ktorým je niektoré z nich, je odmietnutý.
- **Povoliť DENIS vytvárať firewallové politiky na tejto konzole**: Predvolene vypnuté. Keď je zapnuté a DENIS sa prihlasuje API kľúčom, DENIS môže pridávať vlastné firewallové politiky (len blokovanie, s menom denis-... a označené DENIS managed), dať ich ako prvé v poradí ich dvojice zón a po skončení akcie ich znova zmazať. Povoľujúcu politiku nikdy nevytvára a nikdy nemení politiku, zónu ani sieť, ktorú nevytvoril. Nesprávne blokovanie môže odrezať prevádzku.
- **Upozorniť ma, keď sa zmení konfigurácia poslaná do zariadenia (Experimentálne)** (4.6.0): Predvolene vypnuté. Len čítanie: každých 15 minút DENIS lokálnym účtom (nie API kľúčom) prečíta verziu konfigurácie, ktorú kontrolér dáva každému zariadeniu lokality, a povie, kedy sa zmenila konfigurácia poslaná do zariadenia. Uchováva len krátke odtlačky a počet zariadení, nikdy mená, adresy ani nastavenia. Verzia sa posúva aj po aktualizácii kontroléra alebo zariadenia. Pozri [Zmeny konfigurácie](../config-changes.md#unifi-konfigurácia-poslaná-do-zariadenia).

<!-- source-sha256: 59471a769470ff2859dee9384a5ed5c8c005ffea62a50886c01308405c010309 -->
