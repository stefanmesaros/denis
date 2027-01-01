# Vynucovanie: Palo Alto Networks PAN-OS

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/paloalto.md).*

Stav: **Overené na Palo Alto PA-220, PAN-OS 10.1.14-h9: zablokovanie zariadenia cez dynamickú skupinu, uvoľnenie, automatické vypršanie, predĺženie, ukončenie relácií, karanténa cez dynamickú skupinu (dnu aj von asi za 10 s), značka, ktorá prežila reštart firewallu pri aktívnom blokovaní, zablokovanie toku cez statické pravidlo a commit (pomalé: minúty); netestované: opätovná registrácia stratenej značky na hardvéri, HA, IPv6, blokovanie statickou skupinou adries a statická karanténna skupina.** Blokovanie cez dynamickú skupinu sa počíta za platné len vtedy, keď skupina na firewalle uvádza adresu (`show object dynamic-address-group`); DENIS na to čaká celkovo až 20 sekúnd, potom ukončí otvorené relácie a akciu ukáže ako nepotvrdenú, ak skupina adresu nikdy neuvedie (značka zostáva). Firewallu, ktorý toto čítanie odmietne, sa znova nepýta: akcia nie je potvrdená, s textom „DENIS could not read the group membership from this firewall“, a hodinová kontrola nechá ako sú len riadky tej skupiny. Odpoveď XML API z tohto čítania bola zachytená na PA-220 (prázdna bez blokovania, s uvedenou blokovanou adresou počas neho) a testy DENIS tieto odpovede používajú; blokovanie s čakaním zo 4.2.1 sa na hardvéri zatiaľ od začiatku do konca nespustilo. Ukončenie relácií sa testovalo: otvorená SSH relácia bola zahodená a DENIS nahlásil Hotovo za 3 sekundy. Namerané na skúšobnom stole (2026-10-20): *Testovať pripojenie* našlo zhodu dynamickej skupiny, zakazujúce pravidlo ako prvé a povolené User-ID API; *Zablokovať zariadenie* cez dynamickú skupinu začalo platiť do 10 sekúnd (značka cez API, bez commitu) a uvoľnenie trvalo 8 sekúnd; *Zablokovať spojenie* cez statické zakazujúce pravidlo s commitom fungovalo a jeho skoré uvoľnenie trvalo asi 2,5 minúty (commit). Overené akcie nenesú označenie *Experimentálny* a nepotrebujú ani jedno laboratórne nastavenie (4.2). Všetko ostatné nižšie bolo postavené podľa zverejnenej dokumentácie XML API PAN-OS a skontrolované proti simulovanému firewallu vo vlastných testoch DENIS a zostáva *Experimentálne*. Odpovede User-ID API, ktoré simulovaný firewall dáva, boli prevzaté z toho istého PA-220. Názvy ponúk nižšie sa medzi verziami PAN-OS môžu mierne líšiť; ukáže to váš prvý test, ako je opísaný.

Laboratórne použitie: *Zablokovať zariadenie* cez dynamickú skupinu adries a *Zablokovať spojenie* sú validované na skutočnom vybavení a nepotrebujú laboratórne nastavenie. Blokovanie hostiteľa cez statickú skupinu adries je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Ostatné akcie (karanténa cez statickú skupinu) navyše potrebujú *Povoliť experimentálne akcie (laboratórne použitie)*. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

## Rýchle nastavenie bez commitov (odporúčané, 4.2)

DENIS blokuje zariadenie tak, že pre adresu zariadenia zaregistruje **vlastnú značku** cez PAN-OS **User-ID XML API**
(`type=user-id`). **Dynamická skupina adries**, ktorú vytvoríte raz a ktorej jedinou zhodou je tá značka, adresu prevezme
hneď a blokovanie robí **vaše zakazujúce pravidlo**, ktoré skupinu používa. Do kandidátskej konfigurácie nič nejde, takže
pre blokovanie ani uvoľnenie **nie je commit**: čas do zablokovania sú sekundy, nie minúty, ktoré commit trvá na PA-220. Toto je
predvolená metóda pre *Zablokovať zariadenie* a *Karanténu* všade, kde je nastavená; statická skupina adries (nižšie) zostáva ako
záloha, ktorú si zvolíte výslovne.

**Značky DENIS sú jeho vlastné.** Každá inštalácia DENIS používa `denis-blocked-<id>` a `denis-quarantine-<id>`, kde `<id>` je
šesťznakový tag vlastníka inštalácie; formulár konektora mená doplní pri uložení a *Testovať pripojenie*
ich ukáže. DENIS uchováva v zázname každej akcie presne tú adresu a značku, ktorú zaregistroval, pred každou registráciou a každým odstránením číta zoznam
registrovaných adries firewallu a **nikdy nezaregistruje ani neodstráni značku, o ktorej nemá záznam**:
ak adresa už nesie značku DENIS bez akcie DENIS, blokovanie je odmietnuté s príkazom, ako sa na ňu pozrieť na
firewalle, a DENIS ju nikdy neprevezme.

1. *Objects → Tags → Add*: `denis-blocked-<id>` (a `denis-quarantine-<id>`, ak používate karanténu). Použite presné mená, ktoré
   formulár konektora DENIS ukáže po prvom uložení (krok 7). Či dynamická skupina potrebuje objekt značky alebo prijme
   napísané meno, sa zatiaľ neskontrolovalo; objekt značky nič nestojí a umožňuje ho vybrať.
2. *Objects → Address Groups → Add*: meno `DENIS-DYN-BLOCK`, *Type* **Dynamic**, *Add Match Criteria* `denis-blocked-<id>`:
   zhoda znie `'denis-blocked-<id>'` a nič iné v nej nie je. DENIS odmietne skupinu, ktorej zhoda je čokoľvek viac
   (napríklad `'denis-blocked-<id>' or 'x'`), pretože jej zakazujúce pravidlo by potom blokovalo aj iné adresy.
3. *Policies → Security → Add*, potom ho presuňte **navrch**: `DENIS-DYN-BLOCK-deny`, zdrojová zóna vaša vnútorná zóna (alebo any),
   zdrojová adresa `DENIS-DYN-BLOCK`, cieľ any, aplikácia any, služba any, akcia **Drop**, záznam na konci relácie.
   Voliteľne druhé pravidlo s `DENIS-DYN-BLOCK` ako cieľom. DENIS pred každým blokovaním a každú minútu,
   kým je blokovanie aktívne, kontroluje, že zapnuté zakazujúce pravidlo zahadzuje **všetko** zo skupiny a že **nad ním nestojí
   žiadne zapnuté povoľujúce pravidlo**. Počíta sa len pravidlo so skupinou ako zdrojom, s cieľom, aplikáciou a službou `any`,
   zdrojovou a cieľovou zónou `any`, bez negovaného zdroja alebo cieľa, bez plánu a bez zdrojového používateľa, kategórie URL alebo
   profilu HIP iného než `any`: pravidlo, ktoré zahadzuje len časť prevádzky (jedna zóna, `application-default`, jedna aplikácia,
   len v noci) alebo len prevádzku *do* skupiny, blokovanie nedokazuje a DENIS odmietne s „No enabled deny rule
   uses ...“.
4. Karanténa (voliteľná): dynamická skupina `DENIS-DYN-QUARANTINE` so zhodou `'denis-quarantine-<id>'` a **vaše vlastné**
   pravidlá pre ňu: povoľujúce pravidlá pre to, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a **pod nimi
   zakazujúce pravidlo pre zvyšok**: zdroj `DENIS-DYN-QUARANTINE`, cieľ any, zóny any, aplikácia any, **služba any
   (nie `application-default`)**, akcia Drop. DENIS nikdy nevytvára povoľujúce pravidlo. Od 4.3 kontroluje (v *Testovať pripojenie*,
   pred každou karanténou a každú minútu, kým je niektorá aktívna), že také zakazujúce pravidlo zahadzuje **všetko ostatné** zo
   skupiny, rovnakým testom ako zakazujúce pravidlo blokovania. Zakazujúce pravidlo so službou `application-default` zahadzuje len
   predvolené porty aplikácií a zariadenie v karanténe pustí von na každom inom porte (videné v laboratóriu vlastníka,
   2026-10-21): DENIS ho odmietne a povie, že služba a aplikácia musia byť `any`. Vaše povoľujúce pravidlá pre skupinu
   nad zakazujúcim pravidlom sú v *Testovať pripojenie* uvedené ako „allowed out of quarantine: rule ... (applications ...;
   services ...)“, informatívne. Zapnuté povoľujúce pravidlo nad zakazujúcim, ktoré skupinu **nepomenúva** (napríklad
   pravidlo LAN do internetu so zdrojom any), môže pustiť zariadenie v karanténe von a je odmietnuté ako pri blokovaní.
   Aktívna karanténa, ktorej zakazujúce pravidlo už neprejde, sa pri ďalšej kontrole ukáže ako *nepotvrdená*.
5. *Device → Admin Roles → Add* `denis-api-dag`: XML API **User-ID Agent** (registrácia a odstraňovanie značiek), **Operational
   Requests** (zoznam registrovaných adries, ukončovanie relácií, model a doba behu firewallu) a **Configuration**
   (DENIS číta skupinu a bezpečnostné pravidlá; pre tieto metódy nezapisuje žiadnu konfiguráciu). **Commit** pridajte len vtedy, ak
   používate aj statickú skupinu alebo blokovanie tokov. Web UI a REST API vypnuté, Command Line None. *Device → Administrators*: účet
   DENIS s touto rolou. Či na zápisy značiek stačí samotný *User-ID Agent*, sa zatiaľ neskontrolovalo.
6. **Urobte commit raz.** Je to jediný commit, ktorý metóda potrebuje.
7. V DENIS (*Sieť → Sieťové prvky → + Pridať konektor… → Palo Alto Networks PAN-OS*): **Názov dynamickej blokovacej skupiny adries (bez commitu, odporúčané)**
   `DENIS-DYN-BLOCK`; **Značka blokovania (vlastná značka DENIS)** nechajte prázdnu a uložte: DENIS doplní `denis-blocked-<id>`. To meno použite v krokoch 1 a 2.
   Voliteľne dvojica karantény. Statický **Názov blokovacej skupiny adries** je teraz voliteľný. Stlačte **Testovať pripojenie**: musí
   povedať, že dynamická skupina sa našla so správnou zhodou, že zakazujúce pravidlo je prvé a že User-ID API je
   povolené. Aby to posledné preukázal, zaregistruje vlastnú skúšobnú značku DENIS `denis-probe-<id>` pre `192.0.2.255` (dokumentačná
   adresa, ktorá sa nikdy nesmeruje a ktorej nezodpovedá žiadna skupina) a znova ju odstráni; nič iné sa nezapisuje. Funguje to aj s
   vypnutým vynucovaním, takže môžete testovať skôr, než ho zapnete; nerobí sa to, kým DENIS inštaluje aktualizáciu
   alebo na uzle klastra, ktorý nie je líder, a test potom povie, že oprávnenie User-ID sa teraz netestovalo.
8. Kontrola v CLI potom: `show object registered-ip all` neuvádza nič od DENIS. Po blokovaní uvádza adresu s
   `denis-blocked-<id>` a `debug object registered-ip show tag-source ip <address> tag all` ukazuje ako zdroj XML API.

Ekvivalent krokov 2 a 3 v CLI (konfiguračný režim; overte syntax vo svojej verzii):
```
set tag denis-blocked-<id>
set address-group DENIS-DYN-BLOCK dynamic filter "'denis-blocked-<id>'"
set rulebase security rules DENIS-DYN-BLOCK-deny from any to any source DENIS-DYN-BLOCK destination any application any service any action drop log-end yes
move rulebase security rules DENIS-DYN-BLOCK-deny top
commit
```

**Čo robí blokovanie cez dynamickú skupinu.** DENIS prečíta nastavenie a značky adresy, zaregistruje pre adresu svoju značku
(jedno volanie, žiadny commit), počká, kým dynamická skupina adresu uvedie (`show object dynamic-address-group`,
každú sekundu až 20 sekúnd), a až potom ukončí otvorené relácie zariadenia (`clear session`), pretože zmena
dynamickej skupiny nemusí ukončiť už otvorené relácie a relácia otvorená skôr, než skupina adresu má, by
zostala povolená. Akcia sa počíta ako *v platnosti* len vtedy, keď DENIS prečítal značku späť z firewallu, skupina uvádza
adresu a nastavenie stále platí. Ak skupina adresu neuvedie včas, akcia je *nepotvrdená* (značka
zostáva, relácie sa raz ukončia a ďalšia kontrola ju potvrdí, keď skupina dobehne; tá kontrola ešte raz najprv ukončí otvorené relácie, a od 4.6.0 to robí len vtedy, keď je vynucovanie zapnuté, DENIS sa neaktualizuje a tento uzol je líder: inak akcia zostáva *nepotvrdená* do neskoršej kontroly). Uvoľnenie odstráni presne tie značky zo záznamu akcie, ktoré firewall
stále uvádza, a potom prečíta späť. Stratená odpoveď necháva akciu *nepotvrdenú*; vyrieši ju **Skontrolovať teraz** alebo uvoľnenie (obe
volania sa dajú bezpečne opakovať). Uvoľnenie, kontrola aj opätovná registrácia čítajú a zapisujú vo vsys, v ktorom blokovanie vzniklo
(hovorí to jeho záznam), a každé čítanie registrovaných adries tento vsys pomenúva.

**Reštarty.** Značky zaregistrované cez User-ID API sú prevádzkové údaje, nie konfigurácia. Na jednom PA-220 s PAN-OS
10.1.14-h9 bola zaregistrovaná značka po commite aj po úplnom reštarte stále tam; iné modely a verzie, prepnutie
HA a reštart dátovej roviny sa netestovali. DENIS preto kontroluje firewall pravidelne a po každom reštarte, ktorý
vidí. Ak značka blokovania chýba, DENIS ukáže akciu ako nepotvrdenú a po reštarte zaregistruje značku znova, keď to vaše nastavenia
dovoľujú.

**Obmedzenia.** Registrované adresy firewallu zdieľajú všetky zdroje (monitorovanie VM, Panorama, iné
integrácie). PA-220 a PA-820 ich udržia 1 000, PA-850 2 500, PA-3200 200 000 (údaje Palo Alto). DENIS odmietne
nové blokovanie, keď je firewall na 95 percentách limitu svojho modelu a keď samotný DENIS už drží *Najviac toľko
registrovaných adries* (predvolene 200). Oboje sa kontroluje pri pláne a znova tesne pred registráciou, kým DENIS drží
zámok značiek firewallu, a podiel DENIS sa počíta aj v tej istej databázovej transakcii, ktorá zaznamenáva akciu, takže
dve blokovania uplatnené v tom istom okamihu limity spolu neprekročia. Každý konektor DENIS tej istej adresy firewallu
a vsys sa počíta ako jeden: ich blokovania sú si navzájom blokovaniami DENIS, nikdy cudzími ani osirelými. Len IPv4. Blokovanie toku (jeden zdroj, jeden cieľ, jeden port) stále potrebuje pravidlo a
commit: dynamická skupina je množina adries a nedokáže vyjadriť jeden tok. **Zablokovať spojenie a každá metóda, ktorá
robí commit (statické skupiny blokovania a karantény), na svojej karte v dialógu Reagovať a v dialógu plánu hovorí, že potrebuje
commit a na PA-220 trvá minúty, a odkazuje na *Zablokovať zariadenie* cez dynamickú skupinu (bez commitu, sekundy) pre rýchle
zadržanie (4.2).** Od 4.11.0 má *Zablokovať spojenie* v názve „(commit, môže trvať minúty)“ ako ostatné. Aj uvoľnenie takejto akcie
potrebuje commit a trvá rovnako dlho; dialóg uvoľnenia a zoznam aktívnych reakcií to hovoria, kým sa akcia uplatňuje alebo odstraňuje.

**Zostatkové riziko.** Značka je meno: ktokoľvek s API môže zaregistrovať alebo odstrániť `denis-blocked-<id>`. DENIS si to všimne pri
ďalšej kontrole a nikdy neodstráni značku, ktorú nezaregistroval. Keď DENIS nájde svoju stratenú značku znova od niekoho iného,
akcia to hovorí: zostáva *nepotvrdená*, tá značka ju nikdy nepotvrdí a jej uvoľnenie nič neodstráni. Registrácia sa
ponúka ako pozostatok DENIS (osirelý) len vtedy, keď register ukončenej akcie prešiel a žiadne uvoľnenie tej akcie
značku potom neodstránilo; značka, ktorá sa objaví po vlastnom uvoľnení DENIS alebo pre akciu, ktorá zlyhala, nie je DENIS.
Dva konektory jedného HA páru pod rôznymi adresami sa nerozpoznajú ako jeden firewall.

**Predvolená metóda.** Keď je dynamická skupina nastavená, *Zablokovať zariadenie* a *Karanténa* ju v dialógu Reagovať predvyberajú,
Autopilot a Protect Me ju používajú a `denis nac selftest` ju testuje. Statická skupina sa ponúka ako druhá, označená „(commit,
môže trvať minúty)“, a automaticky sa použije len na inštancii, ktorá nemá dynamickú skupinu. Nikdy nie je tichou zálohou:
neúspešné blokovanie cez dynamickú skupinu sa nahlási a statickú cestu si zvolíte sami. Uvoľnenie vždy používa
metódu, ktorou akcia vznikla.

**DENIS kontroluje každú minútu (a po reštarte).** Aktívna akcia v databáze DENIS nie je dôkazom blokovania. Každú
minútu a hneď, keď doba behu firewallu ukáže reštart, DENIS číta registrované adresy firewallu pre svoje
značky a znova kontroluje nastavenie skupiny. Všetko je tam: akcia ukazuje, kedy bola naposledy overená. Chýba značka alebo
sa zmenila skupina či jej zakazujúce pravidlo: akcia sa hneď ukáže ako *nepotvrdená*, zapíše sa do auditného záznamu a oznámi. So
zapnutým *Znova zaregistrovať značku, ktorú firewall stratil* (predvolene zapnuté) DENIS potom značku stratenú pri reštarte firewallu zaregistruje znova, najviac trikrát
na akciu za hodinu, len kým každá bezpečnostná kontrola nového blokovania zariadenie stále povoľuje (núdzový vypínač, laboratórne
prepínače, chránené adresy, Nezasahovať), a až spätné čítanie, ktoré značku ukáže, robí akciu znova platnou. Do hodinového limitu
sa nezapočítava (je to tá istá akcia). Od 4.6.0 tiež čaká, kým DENIS inštaluje aktualizáciu
a kým sa nová verzia nepotvrdí (niekoľko minút): akcia zostáva *nepotvrdená* s týmto dôvodom a ďalšia
kontrola po potvrdení značku zaregistruje. Na vypínač vynucovania a vedenie tohto uzla sa pýta znova tesne pred
registráciou. Zmenené
nastavenie DENIS nikdy „neopravuje“: opravte skupinu alebo pravidlo a ďalšia kontrola akciu potvrdí. Keď sa
firewall nedá prečítať (ani jeho bezpečnostné pravidlá, napríklad bez oprávnenia Configuration) alebo DENIS nemôže použiť
konektor (zmazaný konektor, adresa, ktorú politika odchádzajúcich spojení odmieta, žiadny API kľúč), nič sa nezmení a akcia
ukazuje, že ju DENIS nedokázal overiť, s časom posledného dôkazu. Tesne pred opätovnou registráciou DENIS akciu číta
znova: uvoľnená, vypršaná alebo medzitým zmenená sa znova neregistruje. Nezmenený výsledok sa do akcie zapisuje
najviac každých desať minút a preskočená opätovná registrácia sa zapisuje do auditného záznamu, keď je jej dôvod nový, inak najviac raz
za hodinu.

**Blokovanie ukončíte uvoľnením v DENIS.** DENIS zaregistruje chýbajúcu značku znova len vtedy, keď sa firewall reštartoval po tom, čo tam DENIS
značku naposledy videl. Bez reštartu, alebo keď DENIS nevie prečítať, ako dlho firewall beží, ju mohol niekto odregistrovať úmyselne:
DENIS to tak nechá, akciu ukáže s týmto dôvodom ako *nepotvrdenú* a upozorní vás (4.10.1; predtým ju v oboch prípadoch registroval
znova). Akciu uvoľnite, alebo blokovanie naplánujte znova.

**Vlastný časový limit firewallu (4.3, voliteľný, Experimentálny).** Značka zaregistrovaná bez časového limitu zostáva, kým sa
neodstráni („never expire“ v `show object registered-ip`): ak DENIS nebeží, keď blokovanie skončí, blokovanie trvá, kým
DENIS nie je späť (úloha vypršania potom uvoľní každú oneskorenú akciu asi do pol minúty od svojho štartu a
oznámenie hovorí „released N min late“, keď skončilo viac než 90 sekúnd po svojom konci). So zapnutým *Nechať firewall odstrániť
časovo obmedzenú značku sám (experimentálne)* v konektore blokovanie alebo karanténa cez dynamickú skupinu, **ktorá
má koniec**, zaregistruje značku DENIS s vlastným časovým limitom PAN-OS (`<member timeout="...">`): trvanie plus 15 minút. DENIS
stále akciu na konci uvoľňuje sám a rozhodujúci zostáva jeho záznam; firewall značku odstráni sám len vtedy, keď
DENIS nemohol. Podrobnosti:

* Predvolene vypnuté, a vypnuté pre konektory uložené pred 4.3. Dialóg plánu hovorí, kedy bude blokovanie niesť časový limit, a
  hovorí to aj záznam akcie a jej kroky („timeout N s“).
* Trvalá akcia časový limit nikdy nedostane. Ani akcia dlhšia než 30 dní mínus 15 minút: PAN-OS prijíma najviac 30
  dní a kratší limit by blokovanie ukončil pred koncom DENIS.
* **Predĺžiť** ho obnoví: skôr než DENIS posunie koniec vo svojom zázname, prečíta registrované adresy firewallu (značka
  tam musí byť a byť registráciou DENIS), zaregistruje značku znova s novým limitom (druhá registrácia nahradí
  limit: pozorované na PA-220, pozri nižšie) a značku prečíta späť. Ak je to odmietnuté alebo sa odpoveď stratí,
  predĺženie je odmietnuté a akcia si ponecháva starý koniec („The end was not moved“). Akcia, ktorej značka nesie časový limit,
  sa nedá zmeniť na trvalú ani predĺžiť za 30 dní od teraz (limit sa znova nedá zrušiť): uvoľnite ju a
  zablokujte znova.
* **Predĺženie sa znova pýta na vlastnú operáciu (4.5.3).** Predĺženie nesie položku denníka, pre ktorú bolo spustené, a
  generáciu nároku akcie. Po čakaní na ostatné zápisy firewallu a po prečítaní registrovaných adries a tesne
  pred požiadavkou o registráciu DENIS skontroluje, že položka je stále otvorené predĺženie tejto akcie a nárok sa nezmenil; ak
  bola položka vyrovnaná alebo nahradená (druhý uzol, nové predĺženie) alebo si akciu nárokovalo uvoľnenie, nič sa nepošle. Požiadavku,
  ktorá už odišla, nemožno stiahnuť: odpoveď potom hovorí, že firewall prijal nový limit, zatiaľ čo sa akcia
  posunula ďalej, DENIS si ponechá skorší koniec a adresu potom uvoľní. Simulovaný firewall v testoch drží pre to požiadavku medzi „uplatnená“
  a „zodpovedaná“; na hardvéri sa to nespustilo.
* Opätovná registrácia stratenej značky (minútová kontrola) nesie limit pre zostávajúci čas, podľa rovnakých pravidiel.
* Vypršanie, ktoré zistí, že značka už je preč (limit uplynul, reštart), je normálne uvoľnenie: nie je čo odstrániť,
  a spätné čítanie to potvrdí.
* Čo je testované: na PA-220 s PAN-OS 10.1.14-h9 (fixtúry D4 F6/F7, 2026-10-19) bola značka zaregistrovaná s limitom 120
  sekúnd po 130 sekundách preč a opätovná registrácia tej istej značky s limitom 600 ju udržala za prvý
  limit. Zoznam registrovaných adries neukazuje zostávajúci čas, takže DENIS limit nedokáže prečítať späť, len to, že značka
  tam je. Vlastná cesta DENIS (registrácia s limitom, predĺženie, zastavený DENIS počas krátkeho blokovania) je skontrolovaná len
  proti simulovanému firewallu a je **Experimentálna**, kým sa nespustí na firewalle; tabuľka validovaných sa tým
  nemení. Laboratórny beh na vykonanie: zastaviť DENIS počas 5-minútového blokovania a vidieť, že značka zmizne asi 15 minút po konci;
  predĺžiť časovo obmedzené blokovanie a vidieť, že značka zostáva za starým koncom.

**Meranie skutočného času do zablokovania.** Rozhodujúci čas je od kliknutia na *Použiť*, kým sa prevádzka zariadenia nezastaví,
nie odpoveď API. DENIS zaznamenáva okamih príchodu požiadavky na použitie ako prvý krok akcie („apply received“, v
milisekundách servera). Na serveri DENIS spustite `denis nac probe-listen --listen 0.0.0.0:8099 --log probe.tsv`, kým testovací
klient volá `http://<denis>:8099/probe?seq=<n>` niekoľkokrát za sekundu (malá slučka `curl` s prestávkou 0,2 sekundy alebo
slučka `curl.exe` na Windows): každý riadok `probe.tsv` je `server_ms`, zdrojová adresa a poradové číslo na
rovnakých hodinách. Čas do zablokovania je posledná skúšobná požiadavka mínus „apply received“; čas do obnovenia toku po uvoľnení je
prvá skúšobná požiadavka po začiatku uvoľnenia. `denis nac selftest` meria to isté od začiatku vlastného použitia
(`--method address_group` spúšťa statickú cestu na tej istej inštancii na porovnanie).

## Rýchle nastavenie so statickou skupinou adries (záloha, približne 20 minút plus commity)

**Čo musí byť v ceste prevádzky.** Firewall musí **smerovať alebo prepínať prevádzku, ktorú chcete zastaviť** (zariadenie sedí
za jedným z jeho rozhraní a komunikuje cez neho). XML API nedokáže zastaviť prevádzku, ktorá neprechádza firewallom, a
dve zariadenia v tej istej podsieti na jednej jeho strane sa s ním nikdy nestretnú. DENIS sa dostáva k adrese na správu firewallu cez HTTPS
zo servera DENIS.

**Dve veci, ktoré treba vedieť ako prvé.** Každá zmena ide do *kandidátskej* konfigurácie a počíta sa až po **commite**, ktorý
na PA-220 trvá sekundy až niekoľko minút; blokovanie preto trvá citeľne dlhšie než na iných zariadeniach. A obyčajný
commit zverejní čakajúce zmeny *všetkých*, preto DENIS robí commit len zmien vlastného administrátorského účtu
(*rozsah commitu*, krok 3).

1. **Ručne vytvorené objekty a zakazujúce pravidlo** (raz; DENIS ich nikdy nevytvára). Vo webovom rozhraní:
   * *Objects → Addresses*: `denis-placeholder`, typ IP Netmask, `192.0.2.255/32` (dokumentačná adresa, ktorá sa nikdy
     nesmeruje). Statická skupina potrebuje aspoň jedného člena.
   * *Objects → Address Groups*: `DENIS-BLOCK`, typ **Static**, člen `denis-placeholder`. DENIS odmietne dynamickú skupinu
     alebo skupinu bez statického člena.
   * *Policies → Security*, **navrchu**: `DENIS-BLOCK-deny`, zdrojová zóna vaša vnútorná zóna, zdrojová adresa `DENIS-BLOCK`,
     cieľová zóna any, cieľová adresa any, aplikácia any, služba any, akcia **Drop** (alebo Deny), záznam na konci
     relácie. Pod vašimi vlastnými pravidlami, ktoré povoľujú prevádzku, by toto pravidlo nič nerobilo, takže musí byť prvé.
   * Commit.
2. **API účet.** *Device → Admin Roles → Add* `denis-api-role`: v *XML API* zapnite **Configuration**, **Operational
   Requests** a **Commit**; **Commit for other admins**, Report, Log, Import a Export nechajte vypnuté; *Web UI* všetko vypnuté; *Command
   Line* None; *REST API* všetko vypnuté. *Device → Administrators → Add* `denis-api`: *Role Based*, profil `denis-api-role`, dlhé
   náhodné heslo. V *Device → Setup → Interfaces → Management* (alebo rozhraní, ktoré používate) pridajte server DENIS do
   *Permitted IP Addresses*; zoznam platí pre každého administrátora, takže v ňom nechajte aj vlastné adresy. Commit.
3. **API kľúč.** Vytvorte ho cez POST, ktorý číta heslo zo štandardného vstupu, aby nebolo v URL, v histórii shellu ani v zozname bežiacich
   procesov. `fw.pem` je certifikát rozhrania správy firewallu alebo CA, ktorá ho podpísala (exportujte ho v
   *Device → Certificate Management → Certificates*):
   ```
   read -rs PW
   printf '%s' "$PW" | curl -s --cacert fw.pem -X POST 'https://<firewall address>/api/?type=keygen' \
        --data-urlencode 'user=denis-api' --data-urlencode 'password@-'
   unset PW
   ```
   Odpoveď nesie `<key>...</key>`. Vložte ho rovno do DENIS (krok 4); nikde inde ho neuchovávajte. DENIS ho posiela v
   hlavičke `X-PAN-KEY` a používa len XML API. (Kontrolu certifikátu nevynechávajte
   cez `-k`: heslo by dostal ktokoľvek, kto odpovie.)
4. **V DENIS:** *Sieť → Sieťové prvky → + Pridať konektor…* → *Palo Alto Networks PAN-OS*: **Základná URL**
   `https://<firewall address>`, **vsys** (`vsys1`, pokiaľ nepoužívate iný), **Názov blokovacej skupiny adries**
   `DENIS-BLOCK`, **API kľúč**, **Tieto IP adresy nikdy neblokovať** (vlastné adresy firewallu, brána a DENIS),
   **Obmedziť commity iba na tohto správcu (voliteľné)** `denis-api` (vždy ho nastavte; blokovanie toku bez neho
   odmietne bežať), **Názov skupiny adries karantény (voliteľné)** (prázdne, pokiaľ ste tú skupinu nevytvorili) a
   **Overovať TLS certifikát** (urobte certifikát dôveryhodným alebo vložte samopodpísaný ako PEM do poľa **Pripnutý
   certifikát**; odškrtnite len v laboratóriu). Stlačte **Testovať pripojenie**: iba číta, nič nezapisuje, a *Commit
   → Preview Changes* musí zostať prázdne.
5. **Nastavenia → Politika reakcie:** zaškrtnite *Správcom povoliť blokovanie zariadení z DENIS*. Blokovanie cez statickú
   skupinu adries (prvý test tohto kroku) potrebuje aj *Povoliť experimentálne konektory (laboratórne použitie)*;
   karanténa cez statickú skupinu navyše potrebuje *Povoliť experimentálne akcie (laboratórne použitie)*. Blokovanie toku, ukončovanie
   relácií, karanténa cez dynamickú skupinu a blokovanie cez dynamickú skupinu sú validované a nepotrebujú
   ani jedno.
6. **Prvý test na neškodnom zariadení:** *Reagovať → Zablokovať zariadenie* na **5 minút** na testovacom klientovi za firewallom.
   Počítajte s čakaním až niekoľko minút, kým beží úloha commitu (DENIS v krokoch akcie ukazuje, ako dlho trvala; *Monitor →
   Tasks* ukazuje úlohu). Potom klient stratí spojenie, `DENIS-BLOCK` obsahuje objekt `denis-<tag>-<id>`, ktorého
   popis začína `DENIS managed; owner`, a na konci času (alebo pri **Uvoľniť**) sa objekt odstráni,
   urobí sa commit a prečíta sa späť. Potom musí byť *Commit → Preview Changes* prázdne.

**Čo každá akcia robí a ako sa overuje.** *Zablokovať zariadenie* a *Karanténa* pridávajú a odstraňujú jeden objekt adresy v
skupine, každá s commitom; akcia sa počíta za platnú len vtedy, keď DENIS prečítal **bežiacu** konfiguráciu späť a našiel
zmenu. *Zablokovať tok* zapíše jedno zakazujúce bezpečnostné pravidlo navrch rulebase (a jeho objekty adries a služieb) s
čiastočným commitom `denis-api`. *Ukončiť relácie* spustí `clear session` pre adresu a nemení žiadnu konfiguráciu. **Predĺžiť**
pridá čas k zostávajúcemu alebo nastaví nový koniec od teraz
([ako](../enforcement.md#aktívne-reakcie)) a potrebuje vaše heslo. Commit, ktorý ešte beží, keď DENIS prestane
čakať, necháva akciu *nepotvrdenú*; vyrieši ju **Skontrolovať teraz** alebo uvoľnenie. Keď firewall odpovie na commit
„nothing to commit“, DENIS prečíta bežiacu konfiguráciu znova, skôr než zmenu nazve zverejnenou (4.6.1): ak bežiaca
konfigurácia zmenu DENIS neukazuje (napríklad čiastočný commit pre administrátora, pod ktorým zmena nie je
uvedená), nič sa nezverejnilo, DENIS vráti vlastné úpravy v kandidátskej konfigurácii a blokovanie zlyhá alebo uvoľnenie
zostane otvorené; ak bežiacu konfiguráciu nedokáže prečítať, akcia je *nepotvrdená*.

**Ak niečo zlyhá**

* *Odmietnutie, že iný administrátor má čakajúce zmeny:* bez rozsahu commitu DENIS odmietne úplný commit, ktorý by
  zverejnil prácu niekoho iného. Nastavte rozsah alebo najprv čakajúce zmeny commitnite či zahoďte.
* *Chyby overenia alebo oprávnení:* API kľúč patrí účtu v *Obmedziť commity iba na tohto správcu (voliteľné)*;
  rola potrebuje XML API Configuration, Operational Requests a Commit; server DENIS musí byť v povolených IP adresách.
* *„The group has no static member“:* chýba zástupný objekt alebo je skupina dynamická.
* *Blokovanie je v DENIS v platnosti, ale prevádzka stále prechádza:* `DENIS-BLOCK-deny` nie je v rulebase prvé, alebo
  prevádzku povoľuje pre-rule z Panoramy (DENIS pravidlá Panoramy nevidí), alebo je „rematch all sessions on config policy change“ vypnuté,
  takže otvorené relácie pokračujú, kým neskončia (použite **Ukončiť relácie**).
* *Zaseknutý alebo neúspešný commit:* *Monitor → Tasks* ukazuje úlohu. DENIS po neúspešnom commite stiahne vlastné kandidátske úpravy.

## Čo DENIS dokáže na PAN-OS

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (dynamická skupina, predvolené, keď je nastavená) | Značku DENIS `denis-blocked-<id>` pre adresu zariadenia cez User-ID API. Žiadny commit. Ukončí otvorené relácie zariadenia. | Nikdy nevytvára ani neupravuje dynamickú skupinu ani zakazujúce pravidlo, nikdy neregistruje ani neodstraňuje inú značku a nikdy neprevezme značku, ktorá tam už bola. |
| **Karanténa** (karanténna dynamická skupina, predvolené, keď je nastavená) | Značku DENIS `denis-quarantine-<id>` pre adresu zariadenia. Žiadny commit. | Nikdy nevytvára povoľujúce pravidlo. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné pravidlá pre tú skupinu. |
| **Zablokovať zariadenie** (skupina adries) | Jeden objekt adresy pre zariadenie, pridaný do statickej skupiny adries, ktorú ste vytvorili na blokovanie, potom commit. Ukončí otvorené relácie zariadenia. | Nikdy nevytvára ani neupravuje zakazujúce pravidlo, ktoré skupinu používa. |
| **Karanténa** (karanténna skupina) | To isté, do druhej statickej skupiny adries, ktorú ste vytvorili pre karanténu. | Nikdy nevytvára povoľujúce pravidlo a nikdy neupravuje vaše pravidlá. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné bezpečnostné pravidlá pre tú skupinu (DHCP, DNS, NTP, nápravný server). DENIS ich nekontroluje. |
| **Zablokovať tok** (zakazujúce pravidlo) | Jedno zakazujúce bezpečnostné pravidlo `denis-<tag>-<id>` pre presne jedného zdrojového a cieľového hostiteľa, protokol a port, umiestnené navrchu bezpečnostného rulebase a tam skontrolované, plus objekty adries jednotlivých hostiteľov (a jeden objekt služby, keď je zadaný protokol alebo port) pomenované podľa neho, potom commit. | Len s prepínačom inštancie *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* a len s commitom obmedzeným na jedného administrátora. Len zakazujúce: žiadna cesta v kóde nevytvára povoľujúce pravidlo. Nikdy sieť, meno ani iná adresa než tí dvaja hostitelia. |
| **Ukončiť relácie** (vyčistenie relácií) | `clear session all filter source <ip>` a `... filter destination <ip>`: najviac dve volania, nikdy volanie bez filtra. | Nedá sa vrátiť. Zariadenie môže hneď otvoriť nové relácie. Nemení žiadnu konfiguráciu a nepotrebuje commit. **Dokončené**, keď PAN-OS prijal obe volania (nie je to nezávislá kontrola, že skončila každá relácia). Keď prijal iba jedno, akcia je *nepotvrdená* a hovorí, že niektoré relácie môžu byť ešte otvorené (4.10.1). **Zlyhalo**, keď odmietol obe: nič sa neuzavrelo a DENIS odmietnutie nečíta ako „žiadna otvorená relácia“. **Nepotvrdené**, keď neprišla použiteľná odpoveď. |
| Vypnúť port | Nedostupné: firewall nemá prístupový port, ktorý by DENIS mohol vypnúť. | |

Každý objekt, ktorý DENIS vytvorí, nesie v popise `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`. Text, ktorý ste napísali ako dôvod, sa do firewallu nikdy neposiela. DENIS maže len objekty, ktoré nesú jeho vlastný tag vlastníka. Objektu s menom v štýle DENIS, ktorý tag nenesie, sa nikdy nedotkne a akcia je odmietnutá.

## Blokovanie domény (4.5, Experimentálne)

Označenia dôkazov pre túto časť: **zdokumentované** (na zverejnených stránkach výrobcu), **najlepší odhad** (z produktu alebo kódu iných ľudí, neskontrolované na zverejnenej stránke), **overené** (vyskúšané na skutočnom vybavení, s dátumom). **Nič v tejto časti nie je overené**; bolo to postavené a vyskúšané len proti simulovanému zariadeniu DENIS, preto je akcia Experimentálna a potrebuje oba laboratórne prepínače.

**Čo DENIS zapisuje** (metóda `url_category`): **vlastnú kategóriu URL** `denis-<tag>-<id>` typu URL List s položkou `name/` (a pri *a všetko pod ním* aj `*.name/`) alebo pre obyčajnú adresu HTTP s cestou `name/path` a `name/path/*` (najlepší odhad, z pravidiel vzorov kategórií URL PAN-OS, neskontrolované na firewalle: položka bez záverečného `/` zodpovedá aj dlhším menám ako `name.au` a `*.name` je spôsob, akým PAN-OS zapisuje mená pod ním; webová adresa s dopytom alebo s `*` či `^` v ceste je odmietnutá, pretože PAN-OS tie znaky číta ako vzory), s popisom nesúcim `DENIS managed; owner <tag>; ...`, a **zakazujúce bezpečnostné pravidlo** `denis-<tag>-<id>` (zóna any do zóny any, ľubovoľný zdroj a cieľ, tá kategória, akcia deny, záznam na konci relácie) presunuté **navrch** rulebase a tam skontrolované, potom commit. Uvoľnenie pravidlo a kategóriu zmaže a urobí commit. Potrebuje *Povoliť DENIS vytvárať zakazujúce pravidlá* a **commit obmedzený na jedného administrátora**, presne ako blokovanie toku, a riadi sa rovnakými pravidlami commitu a vrátenia (DENIS vráti vlastné kandidátske úpravy, keď nejaký krok zlyhá).

**Čo robí:** všetkým zariadeniam za týmto firewallom zabráni dostať sa na meno. Obyčajná adresa HTTP s cestou (`http://example.com/a/b`) sa stáva položkami `example.com/a/b` a `example.com/a/b/*` (najlepší odhad); cesta HTTPS sa nikdy neblokuje.

**Čo nerobí:** PAN-OS vidí meno v hlavičke HTTP Host alebo v mene servera TLS; zašifrované meno servera (ECH) alebo pripojenie po adrese sa nezhoduje. Pre-rules Panoramy sa vyhodnocujú ako prvé. **Neznáme:** či vlastná kategória URL v bezpečnostnom pravidle potrebuje na firewalle licenciu URL Filtering (najlepší odhad: nie, treba potvrdiť na zariadení). Potrebuje commit, takže na malom firewalle minúty.

**Čo sme vyskúšali:** simulovaný firewall v testoch DENIS (vytvorenie, spätné čítanie z bežiacej konfigurácie, uvoľnenie, odstránenie osirelých, cudzia kategória alebo pravidlo pod menom odmietnuté). Na skutočnom PAN-OS nič.

## Model commitu a prečo tu záleží

Zmena urobená cez XML API pristane v *kandidátskej* konfigurácii a nič nerobí, kým ju commit nezverejní. Obyčajný commit zverejní **všetko, čo čaká, vrátane nedokončených úprav iných administrátorov.** DENIS preto zaobchádza s commitom ako s najdôležitejšou časťou každej akcie:

* **Obmedzte commit.** Do *Obmedziť commity iba na tohto správcu (voliteľné)* zadajte účet PAN-OS, ktorému patrí API kľúč DENIS. Každý commit DENIS je potom čiastočný commit vlastných zmien tohto účtu. Blokovanie toku (zapisuje pravidlo) **bez neho odmietne bežať**.
* **Bez rozsahu** blokovanie zariadenia a karanténa stále fungujú, plán hovorí, že úplný commit zverejní všetko čakajúce, a DENIS **odmietne**, keď vidí, že iný administrátor má čakajúce zmeny (`show config list changes`, **[verify]**). Úpravy vlastného účtu DENIS, ktoré skorší commit nezverejnil, sa ukážu rovnako a zdržia nové blokovania. Nezdržia uvoľnenie akcie, ktorá ich zanechala (4.10.1): DENIS si zaznamená účet, pod ktorým boli jeho úpravy uvedené, a pokračuje, keď je uvedený iba ten účet a uvedené zmeny sa týkajú objektov tejto akcie (nakoľko ich firewall pomenúva; najlepší odhad, neoverené na firewalle). Keď ich firewall nepomenúva, uvoľnenie pokračuje iba po commite, ktorého odpoveď sa stratila. Ak účet uvediete v nastaveniach, otázka nevznikne.
* **DENIS čaká na úlohu commitu** (až tri minúty, dopytuje každé dve sekundy a nikdy nie dlhšie než desať minút od začiatku behu akcie, nech sú časy odpovedí firewallu akékoľvek) a v krokoch akcie zaznamenáva, ako dlho trvala. Commit trvá na skutočnom firewalle od sekúnd po niekoľko minút.
* **Commit sa nikdy nepredpokladá.** Akcia je *v platnosti* len vtedy, keď DENIS prečítal **bežiacu** konfiguráciu späť a našiel v nej zmenu. Commit, ktorý po skončení čakania stále beží alebo ktorého odpoveď sa stratila, necháva akciu *nepotvrdenú* (riadok zostáva aktívny a vyrieši ho neskoršia kontrola alebo uvoľnenie).
* **Commit, ktorý firewall odmietne alebo ktorého úloha skončí čímkoľvek iným než OK, nezverejní nič.** DENIS potom stiahne vlastné kandidátske objekty, takže nič z neho nezostane, aby to zverejnil commit niekoho iného. Akcia skončí ako *zlyhalo*; ak je odmietnuté aj stiahnutie, skončí ako *čiastočná* a zostáva uvoľniteľná.
* **Na jednom firewalle naraz jedna zmena (4.1.2).** Blokovanie, uvoľnenie alebo odstránenie osirelého drží firewall počas celého behu vrátane commitu; ďalší počká najviac dve minúty a potom je odmietnutý bez zmeny. Commit tak nikdy nezverejní polovičné úpravy inej akcie DENIS. Ukončovanie relácií a čítanie ho nedržia.
* **Polovica akcie sa v kandidátskej konfigurácii nikdy nenechá (4.1.2).** DENIS si počas behu akcie alebo uvoľnenia vedie zoznam vlastných kandidátskych úprav. Keď je krok odmietnutý (zápis, zmazanie jedného z jeho objektov, commit) alebo sa stratí odpoveď skôr, než sa poslal akýkoľvek commit, vráti presne tieto úpravy od najnovšej: zmaže, čo vytvoril, a vráti, čo zmazal (zmazané alebo presunuté pravidlo sa vráti na svoje miesto medzi tých istých susedov, 4.10.1; keď už nie je ani jeden sused, akcia to povie). Nikdy sa nedotkne ničoho, čo sám v tom behu nezmenil. Commit s neznámym výsledkom úpravy ponecháva, pretože tá úloha commitu ich ešte môže zverejniť; akcia je potom *nepotvrdená* a rozhodne spätné čítanie bežiacej konfigurácie.
* **Uvoľnenie** robí commit len vtedy, keď bežiaca konfigurácia stále obsahuje niečo od DENIS (alebo keď skorší commit akcie skončil bez použiteľnej odpovede, pretože tá úloha ešte môže pristáť). Kandidátska úprava, ktorá sa nikdy nedostala do bežiacej konfigurácie, sa jednoducho zmaže. Objekt, ktorý v kandidátskej konfigurácii už nie je, ale v bežiacej ešte je, sa tiež uvedie ako zvyšok a jeho odstránenie urobí commit (4.10.1).

## Nastavenie

1. **Blokovacia skupina.** V PAN-OS vytvorte **statickú skupinu adries** pre blokovania DENIS (*Objects → Address Groups*) a **zakazujúce pravidlo**, ktoré ju používa ako zdroj (alebo cieľ), navrchu Security Policy. Statická skupina potrebuje aspoň jedného člena, preto do nej dajte jednu zástupnú adresu (napríklad objekt adresy pre `192.0.2.255/32`, dokumentačnú adresu, ktorá sa nikdy nesmeruje). DENIS odmietne použiť skupinu bez statického člena alebo dynamickú skupinu a povie to. DENIS toto pravidlo nikdy nevytvára ani neupravuje.
2. **Karanténna skupina (voliteľná).** Vytvorte druhú statickú skupinu adries, opäť so zástupným členom, a **vlastné bezpečnostné pravidlá** pre ňu: povoľte, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zakážte. DENIS ich nikdy nevytvára. Meno skupiny zadajte do *Názov skupiny adries karantény (voliteľné)*. Ak ho necháte prázdny, karanténa je vypnutá.
3. **API účet.** Vytvorte pre DENIS administrátora (rolovú alebo vlastnú admin rolu) a vygenerujte jeho **API kľúč**. Rola potrebuje XML API pre *Configuration* (čítať a zapisovať objekty a pri blokovaní tokov bezpečnostný rulebase), *Commit* (a *Commit for other admins* **netreba**) a *Operational Requests* (stav úloh, vyčistenie relácií, `show config list changes`). Prístup účtu na správu obmedzte na stroj DENIS.
4. **vsys.** Uveďte vsys, ktorý obsahuje skupiny (PAN-OS má vždy aspoň `vsys1`).
5. *Sieť → Sieťové prvky* → **Palo Alto Networks PAN-OS** → **Pridať…**: základná URL, vsys, názov blokovacej skupiny, API kľúč, *Tieto IP adresy nikdy neblokovať* (samotný DENIS, brána, firewall), *Obmedziť commity iba na tohto správcu (voliteľné)* (účet API kľúča) a voliteľne karanténna skupina.
6. **Blokovanie tokov:** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS na tomto firewalle zapisuje bezpečnostné pravidlá. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne pravidlo nevytvorí; pravidlo vytvorené skôr sa pri uvoľnení jeho akcie napriek tomu odstráni. Jeho zapnutie vyžaduje znova vaše heslo a zapisuje sa do auditného záznamu. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## Ako vyzerá blokovanie toku

Pravidlo je `from any to any`, zdroj `denis-<tag>-<id>-src` (jediný objekt adresy `/32`), cieľ `denis-<tag>-<id>-dst`, aplikácia `any`, služba `any` alebo objekt služby `denis-<tag>-<id>-svc` (TCP alebo UDP s daným portom alebo rozsahom, alebo celý rozsah portov, keď je zadaný len protokol), akcia **deny**, záznam na konci relácie. Samotné dve adresy hostiteľov robia pravidlo presným, takže DENIS nevyhľadáva zóny ani rozhrania. Pri oboch smeroch druhé pravidlo `denis-<tag>-<id>-r` obe prehodí. ICMP sa nevytvára (PAN-OS ho porovnáva cez aplikáciu); DENIS tok s ICMP odmietne a povie prečo.

Po vytvorení pravidla ho DENIS presunie navrch rulebase a prečíta rulebase späť: pred ním smú stáť len vlastné pravidlá DENIS (ten istý tag vlastníka). Ak nepristálo navrchu, DENIS ho odstráni a akcia skončí ako *zlyhalo*. Po commite skontroluje to isté v bežiacej konfigurácii a aj to, že objekty adries a služby pravidla stále obsahujú tie dve adresy a port (4.10.1).

## Čo je overené

**Na skutočnom PA-220 (PAN-OS 10.1.14-h9), 2026-10-20:** *Testovať pripojenie* (zhoda dynamickej skupiny, zakazujúce pravidlo prvé,
povolené User-ID API); *Zablokovať zariadenie* cez dynamickú skupinu v platnosti do 10 sekúnd, bez commitu, uvoľnené
za 8 sekúnd; *Zablokovať spojenie* cez statické zakazujúce pravidlo s commitom, predčasne uvoľnené po asi 2,5 minúte
(commit). **Netestované na firewalle:** blokovanie cez statickú skupinu adries, karanténa cez statickú skupinu,
opätovná registrácia stratenej značky na hardvéri, HA, IPv6. Vo vlastných testoch DENIS proti simulovanému firewallu: vytvorenie, nájdenie podľa mena, presunutie a zmazanie pravidla, objektov adries a služby; presun do karantény a obnovenie; ukončenie relácií; čiastočný a úplný commit a čo každý zverejní; pomalý commit, commit, ktorý zlyhá, commit, ktorý firewall odmietne, commit, ktorý ešte beží alebo ktorého odpoveď sa stratila (akcia je *nepotvrdená* a stále sa dá uvoľniť); odmietnutý krok po skorších krokoch (kompenzovaný, nič nezostane, alebo *čiastočný* a stále uvoľniteľný); odmietnutia pri voliteľnom povolení, rozsahu commitu a laboratórnom prepínači; osirelé nájdené podľa tagu vlastníka a odstránené len vtedy, keď ho nesú.

**Blokovania cez dynamickú skupinu (4.2).** Pozorované na jednom PA-220 s PAN-OS 10.1.14-h9, so skúšobnou značkou, ktorej nezodpovedala
žiadna skupina (simulovaný firewall odpovedá v týchto tvaroch): register odpovie úspechom; druhý register tej istej značky
odpovie `status="error"` so správou položky `... already exists, ignore` (DENIS to číta ako „značka tam už
bola“, nikdy ako vlastnú); unregister odpovie úspechom, či tam značka bola alebo nie (preto DENIS číta späť pred aj
po); zoznam registrovaných adries má adresu, `from_agent`, `persistent` a značky a žiadny zostávajúci čas;
hlavička `X-PAN-KEY` funguje pre `type=user-id`; časový limit člena funguje a druhý register ho nahradí (DENIS ho nastavuje
len s voliteľným nastavením zo 4.3, pozri „Vlastný časový limit firewallu“); značka tam po commite aj po
úplnom reštarte stále bola. Vo vlastných testoch DENIS proti
simulovanému firewallu: registrácia a uvoľnenie presne značky DENIS, značka, ktorá tam už je, odmietnutá a nikdy neodstránená, značka,
ktorá sa objaví medzi plánom a zápisom, neprevzatá, iná značka DENIS a cudzie adresy ako upozornenia, stratené
odpovede pri registrácii a odregistrovaní, kontrola nastavenia (chýbajúca skupina, statická skupina, zhoda s viac než značkou, žiadne alebo
vypnuté zakazujúce pravidlo, povoľujúce pravidlo nad ním), limit firewallu a podiel DENIS, firewall, ktorý zoznam nestránkuje,
test pripojenia so skúšobnou značkou (značka, ktorú nechal skorší test, sa najprv odstráni a statické skupiny sa kontrolujú tak, ako ich kontroluje blokovanie, 4.10.1), osirelé z ukončených akcií.

Stále **[verify]** pre dynamickú skupinu: čas od kliknutia po zablokovanú prevádzku od začiatku do konca, či sa otvorené relácie
prerušia bez `clear session`, stránkovanie `show object registered-ip` (`limit`, `start-point`; DENIS sa vráti k jednému
nestránkovanému čítaniu), XML tvar `show object registered-ip all option count` (DENIS sa vráti k počítaniu zoznamu),
rola s najmenšími oprávneniami (samotný *User-ID Agent* na zápisy značiek), či zhoda skupiny potrebuje objekt značky, adresy
IPv6, reštart dátovej roviny, prepnutie HA, iné modely a verzie.

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `type=config&action=move&where=top` umiestni bezpečnostné pravidlo ako prvé a `type=config&action=get` na rulebase vypisuje pravidlá v poradí vyhodnocovania. DENIS skontroluje polohu po presune a pravidlo odstráni, ak nepristálo navrchu.
* Bezpečnostné pravidlo so zdrojovou a cieľovou zónou `any` sa prijíma a zodpovedá toku, nech sú dvaja hostitelia v akýchkoľvek zónach.
* `get` a `show` na objekte, ktorý neexistuje, odpovedajú úspechom a prázdnym výsledkom alebo chybou, že objekt neexistuje. DENIS oboje číta ako „nie je tam“ a každú inú chybu ako „nevie určiť“ (nikdy ako „chýba“).
* Statická skupina adries potrebuje aspoň jedného člena a `set` na uzle `static` skupiny zlúči jedného člena bez nahradenia ostatných. DENIS neodstráni vlastnú položku, ak je jediným členom, a povie vám, aby ste pridali zástupný objekt.
* `show config list changes` vypisuje čakajúce zmeny s administrátorom, ktorý každú urobil. Ak sa jej odpoveď nedá prečítať, DENIS nevie určiť, čie zmeny by commit zverejnil: akciu odmietne skôr, než niečo zapíše.
* Úloha commitu skončí výsledkom `OK`; akýkoľvek iný výsledok znamená, že sa nič nezverejnilo.
* Čiastočný commit jedného administrátora zverejní len zmeny toho administrátora, aj keď ide o objekty, na ktoré pravidlo odkazuje.
* `clear session all filter source <ip>` a `... filter destination <ip>` ukončia relácie tej adresy. PAN-OS môže odpovedať chybou, keď žiadna relácia nezodpovedá. DENIS potom akciu nahlási ako zlyhanú (nič sa nezmenilo), nie dokončenú.
* Či nové zakazujúce pravidlo preruší už otvorené relácie, závisí od nastavenia opätovného porovnania relácií firewallu („rematch all sessions on config policy change“). DENIS ho nemení.
* Bezpečnostné pravidlá porovnávajú adresy pred NAT a zóny po NAT. Cieľ za cieľovým NAT sa porovnáva podľa svojej verejnej (pôvodnej) adresy.
* **Panorama.** Pre-rules, ktoré Panorama posiela na tento firewall, sa vyhodnocujú pred vlastným rulebase firewallu, takže môžu stále povoliť tok, ktorý pravidlo DENIS zakazuje. DENIS komunikuje s firewallom, nie s Panoramou, a nevidí ich. Plán to hovorí pri každom blokovaní toku. Umiestnenie pravidla DENIS do skupiny zariadení Panoramy nie je postavené.
* Polia `description` pravidla, adresy a služby prijmú značku (ďaleko pod limitom 1023 znakov).

## Obmedzenia

* Len IPv4.
* Prevádzka medzi dvoma zariadeniami v tej istej podsieti neprechádza firewallom a žiadne pravidlo na ňom ju nezastaví.
* Umiestnenie pravidla je len vrch miestneho bezpečnostného rulebase. Iné ukotvenie sa neponúka a zdieľané ani Panorama rulebase sa nezapisujú.
* Zakazujúce pravidlo pre tok v oboch smeroch sú dve pravidlá (`denis-<tag>-<id>` a `denis-<tag>-<id>-r`).
* Pri statickej skupine, blokovaní toku a ich objektoch je značka v popise tým, čo identifikuje objekty DENIS. Registrovaná
  adresa nemá popis: tam registrácie DENIS identifikujú vlastné mená značiek DENIS a záznam akcie.

## Prihlasovacie údaje

API kľúč sa ukladá len do šifrovaného úložiska tajomstiev (`nac.panos.api_key`) a posiela sa ako hlavička `X-PAN-KEY`. Nikdy sa nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia. DENIS používa len XML API, nie REST API: len XML API má commit a prevádzkové príkazy, ktoré DENIS potrebuje.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej a nič sa im nemení: tá istá blokovacia skupina, tie isté objekty adries (`denis-block-<ip>`), tie isté riadky účtovnej knihy, ten istý jeden commit na blokovanie. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Záznamy nových akcií sa uvoľňujú cez zoznam akcií.

## Zmeny konfigurácie (4.6.0, Experimentálne)

Vypnuté, kým pre tento firewall nezaškrtnete *Upozorniť ma, keď prebehne commit alebo zmeny naň čakajú (Experimentálne)*. Každých 15
minút DENIS API kľúčom konektora číta dva prevádzkové príkazy `show` (len GET, nič sa nezapisuje):
`show system last-commit-info` a `show config list change-summary`. Hovorí, **že prebehol commit** (medzi dvoma
čítaniami) a **či zmeny čakajú na commit** („not committed since …“, s upozornením po hodinách, ktoré ste zvolili).
Nikdy nehovorí, čo sa zmenilo ani kto commit urobil: uchováva len krátky odtlačok prvej odpovede a „prázdna alebo nie“
druhej. Namerané na PA-220 s PAN-OS 10.1.14-h9 (overené); podrobnosti, obmedzenia a čo je stále otvorené:
[Zmeny konfigurácie](../config-changes.md#palo-alto-commity-a-zmeny-ktoré-naň-čakajú).

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Obmedziť commity iba na tohto správcu (voliteľné)**: Administrátorský účet PAN-OS, ktorému patrí API kľúč DENIS. Keď je nastavený, každý commit DENIS je čiastočný commit vlastných zmien toho administrátora, takže čakajúce zmeny iných administrátorov sa nezverejnia. Bez neho DENIS robí úplný commit, ktorý zverejní všetko čakajúce. Blokovanie toku (zakazujúce pravidlo) ho potrebuje.
- **Názov skupiny adries karantény (voliteľné)**: Statická skupina adries, ktorú ste vytvorili pre karanténu. DENIS do nej presunie zariadenie a späť, a nič iné: o tom, kam skupina dosiahne, rozhodujú vaše vlastné bezpečnostné pravidlá. DENIS nikdy nevytvára povoľujúce pravidlo. Ak ho necháte prázdne, karanténa je pre tento firewall vypnutá.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže pre každé blokovanie toku vytvoriť na tomto firewalle jedno zakazujúce bezpečnostné pravidlo navrchu bezpečnostného rulebase, s menom denis-... a označené DENIS managed, a po skončení akcie ho znova zmazať. Povoľujúce pravidlo nikdy nevytvára a nikdy nepoužíva inú adresu než dvoch hostiteľov toku. Potrebuje commit obmedzený na jedného administrátora. Nesprávne zakazujúce pravidlo môže odrezať prevádzku: zapnite to len vtedy, ak to prijímate.
- **Názov dynamickej blokovacej skupiny adries (bez commitu, odporúčané)**: Dynamická skupina adries, ktorú ste vytvorili na blokovanie, s presne jednou zhodou: blokovacou značkou DENIS nižšie. DENIS tú značku zaregistruje pre blokované zariadenie cez User-ID API, takže skupina zariadenie prevezme za sekundy bez commitu; blokovanie robí vaše zakazujúce pravidlo, ktoré skupinu používa, navrchu bezpečnostných pravidiel. DENIS nikdy nevytvára ani neupravuje skupinu ani pravidlo a obe kontroluje pred každým blokovaním.
- **Značka blokovania (vlastná značka DENIS)**: Nechajte prázdne: DENIS pri uložení doplní denis-blocked- a šesťznakový tag tejto inštalácie. Uložené meno napíšte v apostrofoch ako zhodu dynamickej skupiny v PAN-OS. Vlastné meno musí začínať denis- (malé písmená, číslice a pomlčky). DENIS nikdy neregistruje ani neodstraňuje žiadnu inú značku.
- **Názov blokovacej skupiny adries (statická, s commitom)**: Voliteľný, keď je nastavená dynamická skupina. Statická skupina adries, do ktorej DENIS pridá zariadenie, po čom nasleduje commit, ktorý môže trvať minúty. Je to záloha, ktorú si zvolíte výslovne.
- **Názov dynamickej karanténnej skupiny adries (voliteľné, bez commitu)**: Dynamická skupina adries, ktorú ste vytvorili pre karanténu, s presne jednou zhodou: karanténnou značkou DENIS nižšie. DENIS značku zaregistruje pre zariadenie v karanténe a po skončení akcie ju bez commitu odstráni. O tom, kam skupina dosiahne, rozhodujú vaše vlastné bezpečnostné pravidlá. DENIS nikdy nevytvára povoľujúce pravidlo. Ak to necháte prázdne, je to vypnuté.
- **Značka karantény (vlastná značka DENIS)**: Nechajte prázdne: DENIS pri uložení doplní denis-quarantine- a šesťznakový tag tejto inštalácie. Uložené meno napíšte v apostrofoch ako zhodu karanténnej dynamickej skupiny v PAN-OS.
- **Znova zaregistrovať značku, ktorú firewall stratil**: Predvolene zapnuté. DENIS číta registrované adresy firewallu každú minútu a hneď po tom, čo uvidí reštart. Keď chýba značka aktívneho blokovania alebo karantény, akcia sa hneď ukáže ako nepotvrdená a so zapnutým DENIS značku po reštarte firewallu zaregistruje znova, najviac trikrát na akciu za hodinu, len kým každá bezpečnostná kontrola zariadenie stále povoľuje, a zapíše to do auditného záznamu. Vypnuté: DENIS akciu len ukáže ako nepotvrdenú a upozorní vás, ako vždy, keď značka zmizla bez reštartu.
- **Najviac toľko registrovaných adries**: DENIS odmietne nové blokovanie alebo karanténu cez dynamickú skupinu, keď už na tomto firewalle drží toľko registrovaných adries (predvolene 200, od 1 do 1000). Vlastný limit firewallu sa zdieľa so všetkými ostatnými zdrojmi (PA-220 udrží 1000); DENIS odmietne aj vtedy, keď je firewall na 95 percentách.
- **Nechať firewall odstrániť časovo obmedzenú značku sám (experimentálne)** (4.3): Predvolene vypnuté. Keď je zapnuté, blokovanie alebo karanténa cez dynamickú skupinu, ktorá má koniec, zaregistruje značku DENIS s vlastným časovým limitom firewallu, koniec plus 15 minút, takže firewall značku odstráni sám, ak DENIS na konci nebeží. DENIS akciu stále uvoľňuje na konci. Predĺženie limit najprv obnoví a je odmietnuté (koniec zostane), keď to nejde. Trvalá akcia alebo dlhšia než 30 dní limit nedostane. Experimentálne: samotný limit bol videný fungovať na PA-220 s PAN-OS 10.1.14-h9, jeho použitie v DENIS sa na firewalle zatiaľ nespustilo (pozri „Vlastný časový limit firewallu“).

- **Upozorniť ma, keď prebehne commit alebo zmeny naň čakajú (Experimentálne)** (4.6.0): Predvolene vypnuté. Len čítanie: každých 15 minút DENIS pošle tým istým API kľúčom dva príkazy `show`, jeden na posledný commit a jeden na zmeny, ktoré čakajú na commit, a povie, kedy prebehol commit a či zmeny naň čakajú. Nikdy nečíta ani neukladá konfiguráciu a nikdy kto commit urobil. Pozri [Zmeny konfigurácie](../config-changes.md#palo-alto-commity-a-zmeny-ktoré-naň-čakajú).

## 4.5.0: kontroly, dynamická skupina a commity

* **Vsys sa zaznamenáva** pre každú metódu (predtým: len pre dynamické skupiny); uvoľnenia a spätné čítania idú do
  vsys, v ktorom akcia vznikla. Akcia vytvorená pred 4.5.0 používa dnešné nastavenie. Od 4.10.1 hľadanie zvyšných
  objektov skončených akcií pozerá do vsys a skupín dnešných nastavení a do tých, ktoré menujú záznamy DENIS pre tento
  konektor (testované proti simulovanému firewallu); vo vsys, ktorý žiadny záznam nemenuje, hľadajte objekty s menom
  `denis-...` sami.
* **Viac vsys nie je overených na zariadení.** Príkaz, ktorý ukončí otvorené relácie zablokovanej adresy, nemenuje vsys. Na firewalle
  s viacerými vsys, ktoré používajú rovnaké súkromné adresy, môže ukončiť aj relácie tejto adresy v inom vsys (najlepší odhad:
  na takom firewalle neskúšané). Tam sa dajú otvoriť znova; samotné blokovanie zostáva vo svojom vsys.
* **Značka, ktorá sa vráti.** Keď úloha zosúladenia nájde značku DENIS znova tesne pred tým, než by ju registrovala
  (reštart znova naplní tabuľku, synchronizuje sa HA partner), berie sa ako vlastná registrácia DENIS: neregistruje sa dvakrát,
  potvrdí ju ďalší prechod a odstráni uvoľnenie. Ako cudzia (`lost_to_other`) sa označí len vtedy, keď
  za ňou stojí iná aktívna akcia tejto inštalácie. Výpis plnej stránky alebo viac sa kontroluje adresu po
  adrese, skôr než sa adresa počíta ako chýbajúca. Akcia označená skoršou verziou, ktorej vlastné kroky ukazujú registráciu
  DENIS, sa uvoľní napriek tomu.
* **Vlastný časový limit firewallu** sa nikdy nenahradí trvalou značkou: časovaná registrácia, ktorej záznam nemá koniec, sa
  znova neregistruje a riadok po svojom konci sa nechá na vypršanie.
* **Metódy s pravidlami** (tok, kategória URL): pravidlo, ktoré je stále v bežiacej konfigurácii, ale už nie prvé, vypnuté alebo
  upravené, necháva akciu aktívnu s upozornením; pravidlo len v kandidátskej konfigurácii je „zatiaľ necommitnuté“; len pravidlo, ktoré
  je preč v oboch, zavrie akciu. Nad pravidlom DENIS sa počítajú len vlastné zakazujúce pravidlá tejto inštalácie.
* **Commit niekoho iného.** Keď je commit DENIS odmietnutý po inom commite (administrátora, push z Panoramy),
  ktorý už zverejnil polovičnú zmenu DENIS, akcia zostáva otvorená (nepotvrdená) a jej uvoľnenie commitne odstránenie,
  namiesto zavretia ako „nič sa nezmenilo“ (najlepší odhad pre načasovanie; kontrola číta bežiacu konfiguráciu).
* Keď sa firewall nedá dosiahnuť na zistenie, kto má čakajúce zmeny, odmietnutie teraz pomenúva chybu prenosu.

## 4.10.1: čo sa počíta ako preč

* **Skupina adries (statická):** objekt DENIS v bežiacej skupine s inou adresou je odchýlka; taký, ktorý je iba v
  kandidátskej konfigurácii, je „ešte nie je commitnutý“; akciu zavrie iba objekt, ktorý nie je ani v jednej.
* **Dynamická skupina:** tag, ktorý je stále zaregistrovaný, kým skupina adresu neuvádza alebo zakazujúce pravidlo už
  neblokuje, je odchýlka. Ako stratený sa počíta iba tag, ktorý už zaregistrovaný nie je.
* **Blokovania toku a webovej adresy:** jedno z viacerých pravidiel, ktoré v bežiacej konfigurácii chýba, je odchýlka.

<!-- source-sha256: 5daa62028f08185d838a96db7994d97796ca0d6a7f3d2672887c0c3f9b1d418a -->
