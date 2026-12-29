# Rýchly štart

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/quickstart.md).*

Od nuly k funkčnému a užitočnému DENIS asi za hodinu. Pri každom kroku je uvedené *prečo*, takže môžete preskočiť, čo nepotrebujete.

## 1. Čo potrebujete

* **macOS alebo Linux** (pre server odporúčame Ubuntu 22.04+). Vydanie pre Windows zatiaľ neexistuje: `denis.exe`
  sa dá zostaviť zo zdrojového kódu s Npcap SDK a bol spustený na skutočnom počítači s Windows 11, ale nemá
  inštalátor ani obal na spustenie ako služba.
* **Oprávnenie zachytávať pakety:**
  * Linux: spustite ako root, alebo ho udeľte raz: `sudo setcap cap_net_raw,cap_net_admin=eip ./denis`
  * macOS: prístup na čítanie k `/dev/bpf*` (zabezpečí ho *ChmodBPF* z Wiresharku) alebo spustite cez `sudo`.
* **Kam ho umiestniť.** V bežnej prepínanej sieti vidí počítač broadcastovú prevádzku a svoju vlastnú. To stačí
  na objavenie zariadení. Ak chcete vidieť aj to, kto s kým komunikuje, spustite DENIS na routeri/firewalle alebo na **zrkadlovom porte
  (SPAN)** ([Základné pojmy › Viditeľnosť](concepts.md#viditeľnosť-čo-sa-dá-vidieť-odkiaľ)).
* Hotový program na Linuxe potrebuje len knižnicu libpcap (`libpcap0.8`; na Ubuntu 24.04 `libpcap0.8t64`),
  ktorú má väčšina systémov. Pozor: program aktualizovaný z konzoly si zachová oprávnenie na zachytávanie len vtedy, ak
  aktualizátor dokáže nahradiť súbor na mieste; po ručnom nahradení spustite `setcap` znova.
* Na zostavenie zo zdrojového kódu: Rust (stable) a hlavičkové súbory libpcap (`sudo apt install build-essential libpcap-dev`).

## 2. Získajte ho a spustite

**Na linuxovom serveri, na ktorom má DENIS bežať natrvalo**, použite inštalátor: nepotrebuje kompilátor a urobí všetko
(kontrolu podpisu, službu, voľný port, prvé heslo): pozri [Nasadenie](deployment.md#inštalácia-na-server-s-linuxom-trvalá-služba).

**Na vyskúšanie na počítači Mac alebo s Linuxom** si stiahnite program pre svoju platformu zo stránky
[Releases](https://github.com/stefanmesaros/denis/releases) (`denis-aarch64-apple-darwin` pre Mac s čipom Apple silicon,
`denis-x86_64-apple-darwin` pre Intel, `denis-x86_64-unknown-linux-gnu` alebo `denis-aarch64-unknown-linux-gnu` pre Linux),
overte ho podľa `SHA256SUMS` na tej stránke (`shasum -a 256 denis-…`) a spustite:

```bash
chmod +x denis-aarch64-apple-darwin          # your file name
xattr -d com.apple.quarantine denis-aarch64-apple-darwin 2>/dev/null   # macOS: allow a file downloaded in a browser
./denis-aarch64-apple-darwin run
```

(alebo si ho zostavte sami: `cargo build --release`, potom `./target/release/denis run`; jeden súbor vrátane konzoly a dokumentácie.)
Port môže používať len jeden program: ak je **8080 obsadený**, DENIS vypíše `Address already in use` a skončí; spustite ho
na inom, `./denis run --listen 127.0.0.1:9000`, a nižšie namiesto 8080 otvorte tento port.

Pri prvom spustení sa vytvorí správca s **jednorazovým heslom** a program povie, kde ho nájdete. Heslo sa zapíše
do súboru `first-admin-password` v priečinku s údajmi (v priečinku databázy: vyššie je to aktuálny priečinok), čitateľného
len pre váš účet; samotný DENIS ho nikdy nevypíše na obrazovku ani do protokolu (inštalátory `install.sh` a
`install.ps1` súbor prečítajú a raz ho zobrazia v termináli tomu, kto inštaluje):

```
  FIRST START: created the administrator account   admin
  Its one-time password is in ./first-admin-password (DENIS never writes it to its output or its log).
```

```bash
cat first-admin-password
```

Otvorte **https://localhost:8080** (DENIS predvolene používa HTTPS; prehliadač vás raz upozorní na certifikát, ktorý si DENIS vytvoril: ako mu dôverovať alebo použiť vlastný, pozri [Nasadenie](deployment.md#bezpečný-prístup-k-rozhraniu-https-je-predvolene-zapnuté)). Prihláste sa ako `admin` a zvoľte si vlastné heslo (aspoň 12 znakov); DENIS si ho vyžiada skôr než čokoľvek iné a
súbor potom odstráni. Stratili ste ho neskôr? `denis user reset admin` na tom istom počítači vypíše nové jednorazové heslo.

Na novej inštalácii je prvou obrazovkou **Sprievodca nastavením**. Je to jedna krátka cesta a opisuje ju nasledujúca časť.
**Prehľad** a stránka **Zariadenia** sa tak či tak naplnia v priebehu sekúnd.

![Karta Zariadenia](../../docs/img/devices.png)

## 2a. Sprievodca nastavením: váš prvý pohľad na sieť

Od verzie 4.6.0 sú rýchly štart (stránka *Štart* z 4.4) a sprievodca nastavením (kontrolný zoznam, ktorý sa predtým otváral v okne)
**jedna stránka, sprievodca nastavením**, s jedným kontrolným zoznamom. Pre správcu je to prvá položka ponuky, kým ju niekto neoznačí
ako hotovú, a to na novej inštalácii aj na aktualizovanej (kde nahrádza okno, ktoré sa otváralo samo).
Správcu, ktorý sa prihlási a ešte neskončil, naň konzola presmeruje, pokiaľ adresa neurčuje inú stránku alebo v tomto prehliadači
nebolo stlačené *Pripomenúť neskôr*. Kedykoľvek ho môžete znova otvoriť v *Nastavenia → Systém → Sprievodca nastavením → Otvoriť sprievodcu nastavením*.
Staré odkazy (`#start`, `#setup`, `#setup-guide`, `#quickstart`) ho všetky otvoria.

Na novej inštalácii začína piatimi fázami: *Inštalácia*, *Otvoriť konzolu*, *Pripojenie siete*, *Prvý výsledok* a
*Prvé rozhodnutie*, pri každej je počet minút, ktoré zabrala.

![Prvá otázka sprievodcu nastavením: odkiaľ DENIS získa vašu sieť, s možnosťami kontrolér, vlastná sieť, zrkadlový port a vzorové údaje](../../docs/img/start-question.png)

1. **Odkiaľ získam svoju sieť?** (len na nových inštaláciách; na aktualizovanej je to za voľbou *Zmeniť, ako DENIS
   získava vašu sieť*.) Zaškrtnite všetko, čo máte: **kontrolér alebo firewall**, ktorý DENIS dokáže čítať (UniFi,
   Meraki, Omada, FortiGate, MikroTik, Proxmox, Hyper-V, bezdrôtový kontrolér Cisco 9800), **vlastnú sieť počítača**
   (vždy zapnutá), **zrkadlový port (SPAN)** alebo **vzorové údaje** (vymyslená firma, zreteľne označená). Potom
   odpovedzte, či sa DENIS smie zariadení v tejto sieti pýtať, kto sú (ARP a ping každých päť minút; priemyselné
   zariadenia sa nikdy nepingujú). Vaše odpovede sa uchovajú, ak stránku zavriete. Keď ich neskôr zmeníte, stránka
   vychádza z toho, čo DENIS robí teraz (aj keď sa to zmenilo v Nastaveniach), a dopytovanie sa zmení, iba ak zmeníte
   odpoveď naň (4.10.1).
2. **Prečítať váš kontrolér** (ak ste ho zaškrtli). Vyberte produkt, vytvorte kľúč alebo účet len na čítanie podľa stránky, stlačte
   *Testovať pripojenie* a potom *Uložiť a načítať*. DENIS len číta zoznam klientov a zariadení; na kontroléri nič
   nemení a odtiaľto sa nedá nič zablokovať. Produkty, ktorých čítanie nebolo skontrolované na skutočnom zariadení,
   sú označené ako *Experimentálny*. Prvé čítanie trvá minútu či dve; stránka potom ukáže, čo sa načítalo.
3. **Kto má dostávať správy od DENIS?** Jedna e-mailová adresa a váš poštový server. DENIS pošle testovací e-mail len po stlačení
   tlačidla a heslo sa ukladá zašifrované. Namiesto toho môžete v *Upozorňovaní* použiť Slack, Teams alebo webhook.
4. **Kontrolný zoznam.** DENIS každý krok posudzuje sám podľa toho, čo je naozaj nastavené; kliknutie nikdy neberie ako dôkaz. Každý
   krok má jednu vetu, jedno tlačidlo a po splnení aj dôkaz (napríklad „Capture is running on eth0“). Slovom uvádza
   *Hotovo*, *Treba urobiť* alebo *Preskočené*. Správca môže krok preskočiť (a preskočenie vziať späť); preskočenia sa uchovávajú pre
   celú inštaláciu. **Prvé kroky** v tomto poradí a len tie, ktoré sa na vás vzťahujú:
   * *Odstrániť vzorové údaje* (len kým sú načítané).
   * *DENIS sleduje vašu sieť*: beží rozhranie na zachytávanie (nezobrazuje sa na konzole, ktorá len prezerá kópiu).
   * *Váš zoznam zariadení*: DENIS videl aspoň jedno skutočné zariadenie (vzorové zariadenia sa nikdy nepočítajú).
   * *Dostávať upozornenia*: zapnutý kanál upozornení (samotný export do syslogu alebo SIEM nikoho neinformuje).
   * *Čítať jeden switch (len na čítanie)*, voliteľné: switch pridaný a raz prečítaný cez komunitu SNMP len na čítanie alebo používateľa
     SNMPv3. Krok ponúka **počítadlá prevádzky a chýb** (*Experimentálny*, ako v *Sieť → Sieťové prvky*): tento server DENIS ich číta,
     nikdy nezapisuje, z adresy na správu switcha, takže switch na vzdialenej lokalite potrebuje trasu
     alebo VPN. Zobrazuje sa len správcovi celej inštalácie.
   * *Zapnúť počítadlá prevádzky a chýb*: len kým switche z verzií pred 4.6.0 ešte nemajú rozhodnuté o počítadlách.
   * *Vaše prvé vyšetrovanie*: prvé rozhodnutie (potvrdené upozornenie, zariadenie označené ako známe alebo s priradeným vlastníkom).

   Žiadny krok nežiada prístupové údaje s právom na zápis: inštalácia len na čítanie môže dokončiť celého sprievodcu.
   Pod **Keď budete mať čas** (zatvorené, kým nie sú prvé kroky hotové alebo preskočené): čo nič nespravuje, zabezpečenie
   prihlasovania, vaši kolegovia, zálohy a reporty, pomenovanie troch najdôležitejších zariadení, čítanie kontroléra a
   zrkadlový port (oboje voliteľné) a vlastný branding (voliteľný).
5. **Vaša sieť na prvý pohľad.** Tri čísla (zariadenia, neznáme zariadenia, zariadenia, o ktorých nevie žiadny nástroj
   na správu), čo DENIS **nevidí** (napríklad: bez zrkadlového portu vidí, aké zariadenia existujú, nie s kým
   komunikujú) a čo je zapnuté a vypnuté (či DENIS blokuje sám, podľa nastavenia; je to vypnuté, pokiaľ to
   administrátor nezapol; nič sa nám neposiela).

![Prvý pohľad v sprievodcovi nastavením: päť fáz, kontrolný zoznam, tri čísla, čo DENIS nevidí a čo je zapnuté a vypnuté](../../docs/img/start-first-look.png)

Na telefóne má tá istá stránka jeden stĺpec s kartami pod sebou:

![Prvý pohľad v sprievodcovi nastavením na telefóne so šírkou 375 pixelov](../../docs/img/start-phone.png)

Keď skončíte, stlačte **Označiť sprievodcu nastavením ako hotového**; potom zmizne z ponuky a už sa sám neotvára (nikomu).
Sprievodca označený ako hotový v staršej verzii sa počíta ako hotový. Kroky aj po opätovnom otvorení ďalej hovoria, čo DENIS
vidí. Osoba, ktorá nie je správcom a stránku otvorí (napríklad z Prehľadu inštalácie
bez zariadení), vidí krátku verziu len na čítanie: prvé kroky a či je každý hotový, bez čísel a tlačidiel.

**Po sprievodcovi: zoznam „Vyžaduje pozornosť“ na Prehľade.** Blízko vrchu **Prehľadu** je jeden krátky zoznam v
skupinách, najdôležitejšie prvé: otvorené bezpečnostné incidenty, poruchy (sledované pripojenie switcha je nefunkčné), monitorovanie (switch
alebo lokalita, ktoré sa nedajú prečítať, nefunkčné rozhranie na zachytávanie), medzery v údajoch (neúplné správy
z lokality) a poznámky. Zobrazujú sa najviac tri riadky na skupinu a sedem spolu; **Zobraziť všetko** rozbalí skupinu. Každý riadok hovorí,
čo sa stalo, kde, odkedy, odkiaľ to DENIS vie, a má tlačidlo na stránku, kde konáte. Keď je zoznam prázdny,
uvádza, čo sa sleduje a čo nie (prečítané switche, koľko z nich s počítadlami prevádzky, sledované pripojenia, lokality,
ktoré posielajú správy), nie „všetko je v poriadku“. Každý vidí len lokality, ktoré smie čítať. Switch, ktorý tento server nedokáže prečítať, sa zobrazí ako
*Strata monitorovania*: stav samotného switcha vtedy nie je známy. Riadky o switchoch pochádzajú zo
[stavu portov](switches.md#zdravie-portov-prevádzka-chyby-a-reštarty-experimentálne-460) (experimentálne).

**Týždenný súhrn.** Ak ho zapnete (na stránke Štart alebo v *Upozorňovaní*), DENIS pošle raz za týždeň jeden e-mail s
počtami: nové a neznáme zariadenia, upozornenia podľa závažnosti, otvorené incidenty (ako na stránke Incidenty), čo
nevidel a čo urobiť ako ďalšie. Neobsahuje adresy zariadení. Odkaz v ňom otvorí vašu konzolu a vyžaduje prihlásenie.
Súhrn je **len v angličtine**; samotná konzola je preložená. *Poslať jeden teraz* ho odošle hneď; deň a čas si
nastavíte sami. Cesty (routes), ktoré to zabezpečujú, sú uvedené v [API](api.md#všetky-cesty).

## 3. Preskúmajte s demo údajmi (voliteľné)

Ešte nie ste v skutočnej sieti alebo sa chcete najprv porozhliadnuť? Prihláste sa ako správca, otvorte **Nastavenia** → **Dáta**
→ **Demo údaje a obnovenie** a stlačte **Načítať demo údaje** (alebo spustite s `denis demo --db demo.db load`, pozri
README). Konzola sa naplní vymyslenou firmou (kancelária, výrobná hala s PLC a HMI, pobočka):
42 zariadení, upozornenia, priemyselná komunikácia, trendy. Na každej obrazovke je niečo na prezeranie.

Demo údaje sú zreteľne označené a nikdy sa nemiešajú s vašimi skutočnými zariadeniami: pruh hovorí, že sú načítané, kolektor a
detektory ich ignorujú a **Odstrániť demo údaje** vymaže presne ich a nič iné. Keď budete chcieť DENIS používať
naostro, odstráňte ich (a ak ste pri skúšaní niečo upravovali, použite na tom istom mieste **Vymazať všetky údaje** a začnite s
čistým stolom; pozri [Prevádzka](operations.md#demo-údaje-a-čistý-štart-vymazanie-všetkých-údajov)).

## 4. Prvá hodina: čo nastaviť a v akom poradí

[Sprievodca nastavením](#2a-sprievodca-nastavením-váš-prvý-pohľad-na-sieť) je krátka verzia tohto zoznamu. Zoznam nižšie je
tá istá práca podrobnejšie.

1. **Pozrite sa, čo sa našlo.** Otvorte **Zariadenia**. Každý riadok má ikonu, skóre rizika, adresu,
   výrobcu a odhadnutý typ a operačný systém. Kliknutím na zariadenie uvidíte, *prečo* si to DENIS myslí.
2. **Spracujte front kontroly.** Zaškrtnite **treba skontrolovať** (vpravo hore). Zobrazí sa každé zariadenie, na ktoré sa ešte
   nikto nepozrel. Neznáme otvorte; pri ostatných stlačte **Označiť všetky zobrazené ako známe**. Odteraz nové zariadenie
   vyčnieva ([podrobnosti](asset-management.md#front-kontroly)).

   ![Front kontroly](../../docs/img/review-queue.png)
3. **Opíšte dôležité zariadenia.** Otvorte server, NAS alebo kameru → **Upraviť zariadenie**: názov, vlastník,
   umiestnenie, kritickosť (*vysoká* pre veci, o ktoré nesmiete prísť). Opravte nesprávny typ zariadenia; vaša hodnota platí
   všade. Alebo importujte tabuľku: **Zariadenia CSV** → upraviť → **Importovať CSV**.
4. **Posielajte upozornenia tam, kde ich uvidíte.** *Nastavenia → Oznámenia* → pridajte **Slack**, **Teams**, **e-mail**,
   **PagerDuty** alebo **webhook**, stlačte **Test** ([podrobnosti](alerting.md)).
5. **Nechajte ho učiť sa.** Prvých 24 hodín sa DENIS *učí*: nové zariadenia a ciele sa zaznamenávajú, ale
   neupozorňuje sa na ne (pruh ukazuje zostávajúci čas). Upozornenia neposudzujte, kým toto obdobie neskončí.
6. **Stlmte šum.** Karta *Pravidlá*: každá detekcia s jej váhou a prahmi. Pravidlo, ktoré je pre vás príliš hlučné
   (povedzme nové ciele na notebookoch), možno stlmiť bez toho, aby ste ho vypli
   ([podrobnosti](detection-rules.md)).
7. **Zabezpečte konzolu.** Pridajte **prístupový kľúč (passkey)** alebo overovaciu aplikáciu (kliknite na svoje meno → *Môj účet*), vytvorte jeden
   menný účet pre každú osobu a v *Nastavenia → Prihlasovanie a zabezpečenie* vyžadujte druhý krok. HTTPS je už zapnuté
   (certifikát podpísaný sám sebou; dôverujte CA od DENIS alebo nainštalujte vlastný, pozri
   [Nasadenie](deployment.md#bezpečný-prístup-k-rozhraniu-https-je-predvolene-zapnuté)).
8. **Pozrite si *Zistenia* a *Súlad*.** Menia to, čo DENIS vie, na zoznam úloh a na dôkazy pre
   audit ([prehliadka](tour.md#zistenia)).

## 5. Voľby, ktoré budete používať

```bash
denis run --passive-only            # listen only; never send a single packet (if an IDS or endpoint product flags DENIS as a port scan: security-tools.md)
denis run --flows                   # also analyse traffic (who talks to what)
denis run --profile ot              # industrial network: passive and gentle (see OT guide)
denis run --listen 127.0.0.1:9000   # another port
denis run --db /var/lib/denis/denis.db
denis run --public-url https://denis.example.com   # the address people type; enables passkeys over HTTPS
denis run --threat-list bad-ips.txt --flows        # alert on contact with known-bad addresses
denis serve --db copy.db            # look at a database (a backup, a copy) without capturing anything
sudo -u denis denis backup /safe/place/denis-backup.db --db /var/lib/denis/denis.db   # verified copy, while running (installed server)
denis --help                        # everything
```

Čítanie údajov bez konzoly: `denis list`, `denis alerts`, `denis report`. Dokumentácia, ktorú čítate, je aj
v konzole (odkaz *Pomocník*), s vyhľadávacím poľom.

**Druhá lokalita.** V konzole otvorte **Lokality** a stlačte **Pridať agenta**: DENIS vytvorí token a ukáže príkazy na
skopírovanie pre Linux (`install.sh --agent`) a pre Docker ([Nasadenie](deployment.md#viac-lokalít-agenti)). Pri viacerých agentoch alebo
ak sa chcete vyhnúť kopírovaniu tokenu, použite vedľa **Registrácia jedným riadkom**: jeden kód, jeden príkaz, aj pre cloud-init, Docker, Ansible a systemd.

**Aktualizácie.** DENIS ponúka len stabilné vydania a nainštaluje ich, keď správca stlačí tlačidlo, po zálohe
([Aktualizácie](updates.md)). Testeri sa tam môžu prihlásiť na predbežné verzie.

## 6. Zastavenie a opätovné spustenie

Stlačte **Ctrl-C**. DENIS všetko uloží a skončí; ďalšie spustenie pokračuje tam, kde prestal.
Ako ho spustiť ako službu, pozri [Nasadenie](deployment.md).

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým vypisovali na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popisom, ktorý vysvetľuje; odkaz „Viac v dokumentácii“ v ňom vedie sem.

* Kontrolný zoznam toho, čo nová inštalácia zvyčajne potrebuje: vaša sieť, zabezpečenie prihlasovania, upozornenia, kolegovia, zálohy a váš branding. Každá položka sa zafarbí na zeleno, keď je naozaj hotová.

<!-- source-sha256: cdb8a7b1779fa81b8b542a3de04debc7ad1ffe12227c4417825f598af2af84a5 -->
