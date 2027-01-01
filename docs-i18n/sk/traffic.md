# Prevádzka

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/traffic.md).*

Stránka **Prevádzka** (skupina ponuky *Záznamy*; adresa `#traffic`) je jeden zoznam toho, s čím
zariadenia vo vašej sieti komunikovali, od najnovšieho, za **všetky zariadenia**. Je to ten istý záznam, aký ukazuje
vlastná karta *Prevádzka* každého zariadenia, s filtrami, takže sa môžete spýtať „ktoré zariadenia komunikovali s
touto adresou“, „kto za poslednú hodinu použil port 3389“ alebo „na čo sa preložilo meno“ bez otvárania zariadení po
jednom.

![Stránka Prevádzka na demo údajoch: jeden riadok na zariadenie, vzdialenú adresu a službu, s protokolom, smerom, vzdialeným portom, vyhľadaným menom a poznámkami, napríklad port služby odhadnutý. Zariadenia a adresy sú vymyslené.](../../docs/img/traffic.png)

**Kto ho smie otvoriť.** Každý prihlásený človek, nech má akúkoľvek rolu. Človek obmedzený na niektoré lokality vidí
iba zariadenia tých lokalít a žiadny riadok ani počet inej lokality. **API token ju čítať nemôže** (token je spôsob,
akým záznamy odchádzajú vo veľkom): cesty odpovedajú `403 token_refused`. Technik poskytovateľa spravovaných služieb
smie hľadať v jednom zákazníkovi naraz; vyhľadávanie naprieč zákazníkmi neexistuje a technik **nesmie exportovať**.

**Ako isté.** Všetko na tejto stránke je zdokumentované (zdokumentované) správanie kódu 4.9.0. Rýchlosť
vyhľadávania vo veľkej databáze sa na skutočnej inštalácii zatiaľ nemerala: čísla rozpočtu nižšie sú najlepší odhad.

## Čo riadok je a čo nie je

Stránka zobrazuje tri druhy riadkov (vyberá ich ponuka **Záznam**: všetko, *Pripojenia*, *Vzťahy*,
*Vyhľadávania mien*):

* **Spojenie** (od 4.9.0, [riadok spojenia](operations.md#riadky-spojení)): jedno spojenie alebo jeden beh aktivity
  zariadenia s jednou službou, umiestnený na svojom **začiatku**, s trvaním a tým, ako skončil. Kde sa riadky
  nezapísali, stránka to povie ([Stratené záznamy](#stratené-záznamy)). Riadky spojení nie sú súčasťou záloh: po
  obnovení začínajú prázdne.
* **Vzťah**: zariadenie, druhá strana, transport a port služby s časom prvého a posledného videnia. Päťdesiat spojení
  na tú istú službu je jeden vzťah, ktorého čas sa posúva. Keď je miesto na záznamy plné, vzťahy sa uchovávajú dlhšie
  ako riadky, takže „toto zariadenie komunikovalo s tou adresou“ sa dá zodpovedať ďalej.
* **Vyhľadané meno**: na čo sa zariadenie spýtalo DNS, a adresa, ktorá odpovedala (iba, keď je zapnuté
  [pasívne DNS](passive-dns.md)).

Čo je riadok spojenia vo 4.9.0 (zdokumentované): riadky sa robia z desaťsekundových okien tokov, jeden na beh aktivity
(skončí po 60 sekundách ticha a po hodine sa rozdelí, ďalší riadok hovorí *pokračovanie*). **Zdrojový port** riadka je
port klienta z jeho prvého paketu (vlastný port zariadenia, keď spojenie otvorilo, a druhej strany, keď ho otvorila
ona), s poznámkou *možné ďalšie zdrojové porty*: beh aktivity môže obsahovať veľa spojení a zaznamená sa iba port
prvého paketu. Zachytávanie číta prepínač raz za desaťsekundové okno, takže prvé okno po zapnutí zaznamenávania
(alebo po spustení DENIS) zdrojové porty nenesie: riadok, ktorý sa v ňom otvorí, prevezme port svojho ďalšieho okna,
ak príde skôr, než sa riadok zapíše (30 sekúnd po jeho začiatku); riadok, ktorý skončí v tom prvom okne alebo sa zapíše
skôr, ho nemá. Riadky zaznamenané skôr, než DENIS začal zdrojové porty zapisovať, riadky medzi dvoma zariadeniami a
riadky od agentov ho nemajú. Jeho smer je známy iba pre prevádzku medzi dvoma zariadeniami. Polia pre jedno spojenie
videné otvorené (kto ho zatvoril, reset, „otvorené zvonku“) sú v odpovedi aj na stránke a ostávajú prázdne, kým
DENIS nezačne zaznamenávať jednotlivé spojenia zo zachytávania; stránka pri nich zatiaľ zobrazuje `–`.

* **Bajty** počítajú každý paket jeho dĺžkou v sieti. Paket rozdelený na IP fragmenty sa počíta celý (od 4.10.1,
  predtým iba jeho prvý fragment): ostatné fragmenty sa pripočítajú k spojeniu prvého. Keď DENIS prvý fragment nevidel
  alebo ho videl ako posledný, sú bajty internetového spojenia vo vlastnom riadku s portom 0 a medzi dvoma vašimi
  zariadeniami sa nepočítajú. Zrkadlo, ktoré doručí každý paket dvakrát, počíta fragmenty dvakrát (pozri
  [duplikáty](deployment.md)).
* **Naposledy videné** je pri vzťahu začiatok posledného desaťsekundového zachytávacieho okna, v ktorom bol videný,
  nie čas každého spojenia; pri riadku spojenia je to **začiatok** riadka (riadok sa neposúva, keď pokračuje).
* **IP zariadenia** je adresa, ktorú zariadenie má *teraz*, nie adresa, ktorú malo v čase záznamu.
* **Vzdialený port** je port *služby*. Vyhľadanie mena žiadny port zaznamenaný nemá. Stĺpec **Zdrojový port** (port na
  strane, ktorá otvorila jedno spojenie; v ponuke Stĺpce, predvolene vypnutý) ukazuje port riadka spojenia, ktorý ho má, s filtrom a *Iba toto* / *Nie toto*. Vzťah pokrýva veľa spojení, takže ho nemá: ukazuje `–` a povie to, keď naň
  ukážete; riadok bez neho ukazuje `–` s *nezaznamenané* (starší riadok, riadok medzi dvoma zariadeniami alebo od
  agenta, pozri vyššie).
* **Smer.** Pri spojení vo vnútri siete DENIS často vie, kto ho otvoril: `→ odchádzajúce · potvrdené` (bol videný
  handshake) alebo `→ odchádzajúce · odhadnuté` (pravidlo portu). Pri prevádzke do internetu samotný vzťah nehovorí:
  `↔ nezistené`. Od 4.9.0 server na taký TCP vzťah odpovie `prichádzajúce · odhadnuté`, keď naučená základná línia
  zariadenia obsahuje dokončený handshake, ktorý táto vonkajšia adresa otvorila na tento port (dôkaz za pravidlom
  [`inbound_from_public`](detection-rules.md#inbound_from_public-pripojila-sa-verejná-adresa-potrebuje---flows)).
  Je to odhad, nikdy „potvrdené“: handshake dokazuje jedno spojenie, riadok zastupuje mnohé. Na stranu sa čítajú
  základné línie najviac 32 zariadení (najlepší odhad, treba odmerať); riadky ďalších zariadení ostávajú „nezistené“.
  Filter Smer pracuje s tým, čo riadky ukladajú: jeho **prichádzajúce** nájde iba riadky spojení (riadok ukladá, kto ju
  otvoril; `in` vzťahu je odhad vyššie, urobený po čítaní). Smer riadka je *potvrdené* pri spojení videnom otvorené
  alebo porte služby určenom handshakom, inak *odhadnuté*.
* Uchováva sa **najviac 512 vzťahov na zariadenie** (256 s inými zariadeniami, 256 s vonkajšími adresami; nedávne a
  opakujúce sa) a **1 024 vyhľadaných mien na zariadenie**. Staršie ciele zariadenia ostávajú v jeho vlastnom okne.
  Okrem doby uchovávania údajov ohraničuje, koľko disku tieto riadky smú zabrať, aj
  [miesto pre záznamy o spojeniach](operations.md#miesto-pre-záznamy-o-spojeniach); keď je plné, najstaršie idú
  preč ako prvé.
* **Protokol** je protokol, ktorý DENIS prečítal z obsahu, keď to urobil (od 4.9.0 uložený so vzťahom; pri
  priemyselnom protokole meno, ktoré dal jeho dekodér), inak meno vzaté iba z portu, označené `≈ odhad podľa portu`,
  inak transport. Vzťah si ponechá protokol prečítaný z obsahu: neskoršie okno, ktoré žiadny neprečítalo (iba odhad
  z portu), ho nevymaže a TLS po protokole, ktorý naň povýšil (STARTTLS), ho nenahradí. Vzťahy zapísané pred 4.9.0
  žiadny nemajú, kým sa neuvidia znova (nedopĺňajú sa spätne). Odpoveď hovorí aj, prečo sa protokol neprečítal
  (`protocol_why`: začiatok spojenia sa nezachytil, obsah nezodpovedal ničomu v zozname, rozpoznávanie bolo vypnuté)
  a ako sa určil port služby (`port_basis`: `handshake` potvrdené, `first_packet` alebo `ports` odhadnuté; ponechá sa
  najsilnejšie, čo ktorékoľvek okno dalo). Ukážte na `≈ odhad podľa portu` (alebo otvorte záznam), aby ste videli
  dôvod slovami: *začiatok spojenia nebol zachytený*, *obsah nezodpovedal žiadnemu protokolu v zozname*,
  *rozpoznávanie protokolov je vypnuté* alebo *obsah je šifrovaný*, a nakoľko je port služby istý: potvrdený
  handshakom, alebo odhadnutý z prvého paketu, ktorý DENIS videl, či z čísel portov. Odhadnutý port služby dostane aj
  poznámku *port služby odhadnutý*, pretože meno vzaté z portu je slabšie, keď je samotný port odhad.

## Široké tabuľky, šírky stĺpcov

Tabuľka môže byť širšia než jej rámec: potom sa **posúva do strán** (stránka Prevádzka je jediný zoznam konzoly, ktorý to robí; každý iný zoznam
sa zmestí do svojho rámca). Kvôli tomu sa nič neskrýva ani nezalamuje a riadok nadpisov a riadok filtrov ostávajú viditeľné, kým sa posúvate po
riadkoch dole. Šírku stĺpca zmeníte potiahnutím **pravého okraja jeho nadpisu**: tenká čiara sa tam ukáže, kým je ukazovateľ nad
nadpisom, a zreteľne na samotnom okraji alebo keď má fokus klávesnice (Tab sa naň dostane; šípky vľavo a vpravo ho posúvajú o 10 pixelov,
Shift so šípkou o 40). **Dvojklik** na okraj (alebo Enter na ňom) prispôsobí stĺpec obsahu. Šírku, ktorú nastavíte, stránka nikdy
neprepíše. Šírky sa uchovávajú **pre vás v tomto prehliadači** (nie na serveri, nie v adrese). **Obnoviť poradie, stĺpce a
šírky** v ponuke Stĺpce ich vymaže.

## Otvorenie záznamu

Kliknutie **kdekoľvek na riadok**, alebo Enter či medzera na riadku s fokusom klávesnice (Tab sa dostane na každý riadok), otvorí záznam v dialógu.
Odkaz alebo tlačidlo vo vnútri riadka si ponechá vlastný význam (odkaz na zariadenie otvorí zariadenie, hodnota otvorí ponuku **Iba toto**) a dialóg
neotvorí; neotvorí ho ani kliknutie, kým označujete text. Dialóg ukazuje **každé pole riadka, aj polia skrytých stĺpcov**:
zariadenie (meno, názov hostiteľa, IP, MAC); vzdialenú IP, port, meno, krajinu, ASN a organizáciu; vyhľadané meno; smer; protokol s jeho základom
(*potvrdené obsahom* alebo *odhad podľa portu*); poznámky; druh záznamu; prvé a posledné videnie a počet videní; začiatok; koniec s dôvodom slovami; bajty;
pakety a od 4.10.0 odoslané a prijaté pakety a ako ďaleko sa videl TCP handshake; zdrojový port; a ako bol videný. Pri každej hodnote je tlačidlo **Kopírovať** (nič sa nikam neposiela). Escape alebo **Zavrieť** dialóg zavrie a
fokus sa vráti na riadok. Dialóg je snímka riadka v okamihu, keď ste ho otvorili: obnovenie pod ním ho nezmení.

### Pakety v každom smere a TCP handshake

Od 4.10.0 riadok spojenia zaznamenaná vlastným zachytávaním DENIS alebo agentom 4.10.0 či novším hovorí, koľko paketov
zariadenie **odoslalo** a **prijalo**, a pri TCP, ako ďaleko sa spojenie dostalo:

| Čo hovorí záznam | Čo DENIS videl |
|---|---|
| dáta v oboch smeroch | segmenty s obsahom z oboch strán |
| odpovedané, bez dát v oboch smeroch | odpoveď na pokus o spojenie (SYN+ACK), ale bez obsahu z jednej zo strán |
| odmietnuté resetom | pokus o spojenie (SYN) a reset od strany, na ktorú smeroval |
| bez odpovede | pokus o spojenie a ani jeden paket od strany, na ktorú smeroval |
| ani začiatok, ani dáta v oboch smeroch | záznam začal uprostred spojenia alebo bola videná iba jedna strana |
| nedá sa povedať | pokus o spojenie a pakety druhej strany, ktoré nehovoria, čo z toho bolo |

Pomenuje sa aj reset od jednej zo strán. Záznam je o **behu aktivity**, nie o jednom TCP spojení: pri niekoľkých
spojeniach na tú istú službu naraz „odpovedané“ znamená, že aspoň jedno. „Bez odpovede“ znamená, že DENIS žiadnu
*nevidel*: zrkadlový port, ktorý nesie iba jeden smer, vyzerá rovnako. **Nezaznamenané** (nikdy 0) stojí pri riadkoch
medzi dvoma vašimi zariadeniami, pri riadkoch od staršieho agenta a pri riadkoch uložených pred 4.10.0.

## Stĺpce

Predvolene: Naposledy videné, Názov hostiteľa zariadenia, Názov zariadenia, IP zariadenia, MAC zariadenia, Smer,
Protokol, Vzdialený port, Vzdialená IP, Vzdialená krajina, Vzdialené ASN, Vyhľadané meno, Vzdialené meno, Poznámky.
V ponuke **Stĺpce** môžete stĺpec skryť, posunúť hore alebo dole (aj klávesnicou: ponuka je zoznam ovládačov, Escape
ju zavrie) a obnoviť predvolené poradie. Predvolene vypnuté: Zdrojový port, Záznam (spojenie, vzťah alebo vyhľadanie
mena), Prvý výskyt, Počet výskytov, Bajty, Pakety, Ako videné. Otvorte záznam (pozri
[Otvorenie záznamu](#otvorenie-záznamu)), aby ste videli začiatok riadka, jeho koniec s dôvodom slovami
(*zatvorené zariadením*, *zatvorené druhou stranou*, *resetované ...*, *ukončené po tichu*, *rozdelené po hodine,
pokračuje v ďalšom zázname*, *nesledované do konca*, *otvorené, alebo jeho koniec nebol videný*) a jej bajty.
Čiara, ktorej bajty boli zdieľané s inými spojeniami tej istej služby, ukazuje pri Bajtoch a Paketoch `–` (ukážte na
to: pozri vzťah), nikdy 0. Voľba sa uchováva **pre vás na tomto DENIS** (jedno malé nastavenie na osobu, takže ide
s vami do iného prehliadača) a aj v tomto prehliadači, ktorý stránka používa, keď sa servera nedá opýtať. V adrese
nie je. Technik poskytovateľa spravovaných služieb má voľbu uchovanú iba v prehliadači.

*Vyhľadané meno* je to, na čo sa zariadenie spýtalo DNS, keď otvorilo spojenie (pasívne DNS), čo zvyčajne povie viac
ako *Vzdialené meno* (reverzný DNS názov adresy, vyplnený, keď je v Nastaveniach zapnuté reverzné DNS).

**Poznámky** sú malé štítky so slovami: *protokol odhadnutý z portu* (server ho od 4.9.0 posiela ako `port_guess`),
*port služby odhadnutý* (`port_basis` je `first_packet` alebo `ports`), *smer odhadnutý*, *medzi dvoma
zariadeniami*, *priemyselné*, *zo získanej základnej línie*, *videné raz*, *odpovedal <resolver>*, *CNAME <target>*;
pri riadku spojenia aj *bajty zdieľané*, *pokračovanie*, *možné ďalšie zdrojové porty*, *nevidená odpoveď*, *SYN
opakovaný*, *od agenta*, *začalo skôr, než bolo videné*.

## Filtre

Každý stĺpec s filtrom má pod nadpisom pole. Stlačte Enter alebo pole opustite, aby sa hľadalo. **Iba toto** a
**Nie toto** (kliknite na hodnotu v bunke) vyplnia pole z bunky. Stránka drží vyhľadávanie vo svojej adrese
(`#traffic?t=24h&ip=203.0.113.0%2F24&port=443`), takže ho môžete uložiť do záložiek alebo vložiť; stĺpce v nej nie
sú. Adresa ostáva v histórii vášho prehliadača; serveru sa ako adresa stránky neposiela a do jeho logu sa nezapisuje.

Filtre, ktoré obsluhuje **server** (hľadajú teda vo všetkom v časovom rozsahu):

| Pole | Tvary |
|---|---|
| Časové obdobie | 15 minút, 1 hodina, 24 hodín (predvolené), 7 dní, všetko, čo sa uchováva |
| Záznam | všetko, spojenia (riadky), vzťahy, vyhľadávania mien; API prijíma zoznam (`kind=line,lookup`) |
| Zariadenie | text v ktoromkoľvek zo štyroch stĺpcov zariadenia, porovnávaný so zoznamom zariadení, ktorý drží konzola; najviac 500 zariadení. Id zariadení (`dev=3,42`, z odkazu) sa posielajú tak, ako sú, každé platné id raz, nech zoznam konzoly drží čokoľvek; viac ako 500 id vás požiada zúžiť filter. Id spolu s menom, adresou alebo hardvérovým textom sa posudzujú na zozname konzoly: kým sa ten zoznam ešte načítava, alebo keď niektoré z id neobsahuje, stránka to povie a nič nepošle (nikdy id potichu nevynechá) |
| Vzdialená IP | jedna adresa (`203.0.113.7`, aj IPv6), prefix (`203.0.113.`), rozsah (`203.0.113.0/24`, ľubovoľná maska; `2001:db8::/32`) |
| Vzdialený port | `443`, zoznam `80,443`, rozsah `8000-8100`, `!53` (nie); vzťahy a riadky |
| Zdrojový port (`sport`) | rovnaké tvary; iba riadky spojení (riadok bez zdrojového portu ponechá `!`) |
| Ako riadok skončil (`end`, iba API) | zoznam z `open`, `closed`, `reset`, `idle`, `cut`, `not_followed`; iba riadky spojení |
| Protokol | transport: TCP, UDP, ICMP, iné |
| Protokol podľa obsahu (`proto_name`, 4.9.0) | meno protokolu z katalógu (`tls`, `ssh`, `modbus`, ...: prečítané z obsahu alebo pomenované priemyselným dekodérom), `port_guess` (protokol sa neprečítal, pomenúva ho tabuľka portov: riadky označené `≈ odhad podľa portu`), `none` (ani jedno); vzťahy a riadky; iba API, kým stránka nemá pre to pole |
| Smer | odchádzajúce (otvorilo zariadenie), prichádzajúce (otvorila druhá strana: iba riadky spojení), nezistené |
| Vyhľadané meno | `.example.org` (meno a všetko pod ním), `=example.org` (presne), čokoľvek iné (obsahuje, bez ohľadu na veľkosť písmen) |
| Vzdialená krajina | časť kódu krajiny (alebo názvu krajiny, keď kód nie je známy), bez ohľadu na veľkosť písmen; `!DE` (nie) |
| Vzdialené ASN | časť `AS15169 Google LLC`: číslo (`15169`, `as15169`) alebo organizácia; `!text` (nie) |
| Vzdialené meno | časť reverzného DNS názvu, bez ohľadu na veľkosť písmen; `!text` (nie) |

**Filter na meno ukazuje iba vyhľadávania mien**: riadok spojenia v databáze vyhľadané meno nenesie, iba to
pripojené na zobrazenie.

**Krajina, ASN a Vzdialené meno** pochádzajú z vyrovnávacej pamäte vyhľadávaní adries, nie z tabuľky. Server ich
kontroluje na riadkoch každého rezu z toho, čo vyrovnávacia pamäť už drží: nikdy nečaká na vyhľadanie a nikdy sa
nepýta poskytovateľa a ostáva v rovnakom rozpočte ako každý iný filter. Takže:

* Adresa, ktorá **ešte nie je vyhľadaná**, nezodpovedá žiadnemu filtru „obsahuje“ (a zodpovedá každému filtru „nie“).
  Stavový riadok hovorí, koľko záznamov sa preto vynechalo („3 záznamy boli vynechané: ich adresy ešte neboli
  vyhľadané“); môžu zodpovedať, keď sa adresa vyhľadá. Lokálna adresa sa nikdy nevyhľadáva a nezapočítava sa.
* Zobrazenie stránky požiada na pozadí o vyhľadanie adries zobrazených riadkov, ako doteraz; samotný filter nie.
* Od 4.9.0 sa aj úloha na pozadí každých 5 minút pýta na najpoužívanejšie vonkajšie adresy poslednej hodiny (najviac
  500, iba verejné, iba tie, ktoré nie sú čerstvé vo vyrovnávacej pamäti), takže väčšina riadkov má krajinu, ASN a
  meno už pri otvorení stránky. Používa tú istú frontu vyhľadávania a nastavenia ako všetko ostatné
  (*Nastavenia → Zachytávanie → Sieťová inteligencia*; s vypnutým reverzným DNS a bez databázy GeoIP nerobí nič) a
  nikdy nebeží na zachytávacej ceste.

**Načítava sa…** (4.9.0). Bunka Vzdialenej krajiny, Vzdialeného ASN alebo Vzdialeného mena, ktorej adresa zatiaľ vo
vyrovnávacej pamäti odpoveď nemá, hovorí *Načítava sa…*, nie prázdna: adresa sa pri čítaní stránky odovzdala
vyhľadávaniu na pozadí a odpoveď sa ukáže pri ďalšom čítaní (**Obnoviť**; **Automatická obnova** číta riadky znova,
bez svojej lacnej otázky „niečo novšie?“, kým sa niektorá bunka načítava). Adresa, ktorá sa vyhľadala a odpoveď
nemá (žiadny záznam v databáze, žiadne reverzné meno), ukazuje `–` a po ukázaní poznámku *Vyhľadané: bez odpovede.*;
nikdy neostane „Načítava sa…“. Lokálna adresa ukazuje *lokálna adresa*. Odpoveď pri riadku s verejnou vzdialenou
adresou nesie `ip_lookup: {geo, dns}` (`false`: zatiaľ bez odpovede; `true`: vyhľadané, aj keď sa nič nenašlo); riadok
bez tohto poľa (záznam vo vyrovnávacej pamäti, ktorý sa nedal prečítať) ukazuje `–`, nikdy „Načítava sa…“. Počet v
stavovom riadku („záznamy boli vynechané“) je iná vec: počíta riadky, ktoré filter na krajinu, ASN alebo meno
vynechal, lebo vyrovnávacia pamäť pre adresu *nemá hodnotu*, čo zahŕňa aj adresu, ktorá sa vyhľadala a žiadnu nemá.

Filter zariadenia (meno hostiteľa, názov zariadenia, adresa, hardvérová adresa) je časť textu, na veľkosti písmen
nezáleží; `=text` je presne tento text. Filter zariadenia napísaný ako `!text` alebo `!=text` („nie toto zariadenie“)
je jediný filter uplatnený v prehliadači, na prečítané riadky. **Iba toto** a **Nie toto** v bunke zariadenia
používajú presné tvary (4.10.1).

Nesprávna hodnota (napríklad `203.0.113.0/33`) sa oznámi pod poľom a nič sa nepošle.

## Stratené záznamy

Keď sa záznamy o spojeniach nezapísali (fronta bola plná, dosiahol sa limit nových záznamov za sekundu, zápis
zlyhal; pozri [riadky spojení](operations.md#riadky-spojení)), riadok pod stavovým riadkom to povie v časovom rozsahu
stránky, napríklad *12 400 záznamov spojení nebolo v tomto období zapísaných, za všetky zariadenia (plná fronta,
limit rýchlosti). Najnovšia medzera skončila 12. dec o 22:11.* Čísla sú za celú inštaláciu, nie za jedno zariadenie,
a filter ich neskrýva (stratený záznam mu mohol zodpovedať). Keď sa nič nestratilo, riadok tam nie je. Odpoveď
uvádza najviac 200 medzier; ak narazila na to číslo, riadok povie, že počet je dolná hranica. Medzery sa čítajú po
dávkach 1 000 riadkov s časovým limitom pol sekundy; keď sa limit dosiahne, odpoveď to povie
(`lost_complete: false` a medzera, ktorá sa práve sčítavala, je označená `incomplete`): jej počet aj počet medzier sú
potom dolnou hranicou. Riadok prichádza s úplným čítaním riadkov; novo spočítaný stratený záznam urobí z ďalšej
Automatickej obnovy úplné čítanie. Zachytávanie ani upozornenia stratený záznam neovplyvní.

## Rýchle a bezpečné čítanie

Stránka iba **číta** tri tabuľky indexované podľa času (vzťahy a mená podľa posledného videnia, riadky spojení podľa
začiatku). Zachytávanie nikdy nespomaľuje: nič nebeží na zachytávacom vlákne, na pruhu tokov ani v 30-sekundovom
zápise.

* Vyhľadávanie prechádza najnovšie riadky po **rezoch po 5 000 riadkov** jednej tabuľky a medzi rezmi vracia
  databázové spojenie. Filter na presne jedno zariadenie číta riadky toho zariadenia cez ich vlastný index; ostatné
  filtre riadka (porty, transport, smer, protokol, koniec, adresa) sa kontrolujú vo vnútri rezu, takže vo veľkej
  tabuľke filter, ktorý zodpovedá máločomu, povie „Prehľadané až do“ skôr v čase ako ten, ktorý zodpovedá mnohému.
  Tam, kde má databáza druhé spojenie na čítanie (od 4.10.1 predvolene), rezy ho používajú.
* Vyhľadávanie má **rozpočet** (40 rezov, 200 000 riadkov alebo 1,5 sekundy; najlepší odhad, treba odmerať; filtre na
  krajinu, ASN a reverzné meno sa počítajú do toho istého rozpočtu). Keď sa rozpočet minie, stránka povie
  **„Prehľadané až do 12. dec 09:14.“** s **Hľadať ďalej do minulosti**, a nikdy „nič sa nenašlo“: staršie riadky sa
  ešte neprehľadali. Vyhľadávanie, ktoré dôjde k najstaršiemu uchovanému riadku, povie **„To je všetko, čo sa
  uchováva.“**.
* **Obnoviť** číta znova. **Automatická obnova** (vypnutá, 5 s, 10 s, 30 s, 1 min, 5 min) sa najprv spýta, či sa
  niečo zmenilo, čo stojí niekoľko vyhľadaní v indexe, a číta iba, keď áno: novší záznam, odstránený záznam
  (retencia, odstránené zariadenie, vymazanie histórie spojení), spočítaný stratený záznam, iné filtre alebo časový
  rozsah, ktorého posúvajúci sa začiatok (alebo koniec) prešiel cez záznam, takže riadok, ktorý opustil rozsah, na
  stránke nikdy neostane. Čiara spojenia zapísaná ako otvorená, ktorá neskôr dostane koniec, sa ako zmena nepočíta:
  jej trvanie sa ukáže s ďalším novým záznamom; rovnako sa nepočíta vzťah ani meno videné znova so starším časom, než
  má najnovší (oneskorené nahratie agenta). Pozastaví sa, kým je karta prehliadača skrytá, kým píšete do filtra, kým
  je otvorená ponuka a kým sú zobrazené staršie záznamy. Čítanie, ktoré zlyhá, nechá na stránke posledné riadky
  zosivené pod správou s ich časom; nikdy sa nezobrazí ako prázdny zoznam. Čítanie bez odpovede po 45 sekundách
  (notebook, ktorý spal, spadnutá VPN) sa vzdá rovnako (*Server je nedostupný*), takže ďalší tik číta znova.
  Značka obsahuje aj, kto sa pýta (účet, rola a prístup k lokalitám), takže zmena vášho prístupu vždy vedie k
  úplnému čítaniu.
* Riadky sa pohybujú: vzťah videný znova ide navrch (riadok spojenia nie: ostáva na svojom začiatku). **Hľadať ďalej
  do minulosti** preto môže minúť riadok, ktorý sa po prvom čítaní posunul hore; ďalšie obnovenie ho ukáže navrchu.
  Snímka sa pre vás nedrží.

## Export do CSV

**Exportovať CSV** na lište nástrojov stiahne riadky filtrov na stránke (rovnaký časový rozsah a filtre ako
vyhľadávanie, od najnovších) ako súbor CSV, `denis-traffic.csv`. Ponúka sa každému prihlásenému človeku, nikdy API
tokenu a nikdy cez kanál MSP. Riadky lokalít, ktoré nesmiete čítať, sa nezapisujú ani nepočítajú. Kým je nastavený
filter zariadenia s `!`, tlačidlo je vypnuté (4.10.1): ten filter pracuje iba na stránke, takže súbor by obsahoval
zariadenia, ktoré vynecháva.

* **Najviac 50 000 riadkov.** Export prechádza rovnaké rezy ako vyhľadávanie, s väčším rozpočtom (400 rezov, 2 milióny
  riadkov alebo 30 sekúnd; najlepší odhad, treba odmerať) a dlhšou prestávkou medzi rezmi, takže databázu nikdy nedrží
  dlho. Súbor, ktorý neobsahuje všetko zhodné, končí komentárom, ktorý povie prečo: `# Incomplete: stopped at 50000
  lines ...` alebo `# Incomplete: the search budget was spent; relations and names last seen before
  2026-12-12T09:14:00Z, and connection lines started before it, were not searched ...` (riadok spojenia je umiestnená
  podľa začiatku). Zúžte filtre alebo časový rozsah a exportujte znova. 30 sekúnd počíta iba čítanie databázy, nie
  čas, ktorý váš prehliadač potrebuje na prijatie súboru (4.10.1); prenos dlhší ako pol hodiny sa skončí riadkom `#
  Incomplete: the transfer took too long ...`.
* Vzťah alebo meno sa umiestni podľa toho, kedy boli **naposledy videné**. To, čo sa počas zápisu súboru uvidí znova
  skôr, než prišlo na rad, sa presunie do času, ktorý už export prešiel, a v súbore nie je; to isté platí pre staršie
  stránky vyhľadávania. Nové vyhľadávanie alebo export to ukáže. Riadky spojení svoje miesto nemenia, lebo začiatok sa
  nemení.
* Ak sa databáza v polovici nedá čítať, stiahnutie **zlyhá** (prehliadač ukáže chybu); nikdy neskončí ako kratší
  súbor, ktorý vyzerá úplný. Zlyhanie pred prvým riadkom je chybová odpoveď (`traffic_unavailable`).
* Stĺpce sú pevné a pomenované po anglicky pre skripty (nie vaša voľba stĺpcov): `last_seen`, `record`, `device_id`,
  `device_hostname`, `device_name`, `device_ip`, `device_mac`, `direction`, `direction_basis`, `transport`, `protocol`,
  `port_guess`, `remote_port`, `remote_ip`, `remote_device_id`, `remote_country`, `remote_country_name`, `remote_asn`,
  `remote_as_org`, `looked_up_names`, `remote_name`, `resolver`, `first_seen`, `times_seen`, `bytes`, `packets`, `notes`
  a (4.9.0, pre riadok spojenia; pri ostatných riadkoch prázdne) `client_port`, `started_at`, `ended_at`, `end`. Pri
  riadku `last_seen` a `first_seen` obsahujú jej začiatok a `record` je `line` (`conn` je vzťah).
  Časy sú v UTC (`2026-12-14T09:14:00Z`); zoznamy sú oddelené `;`. Bunka, ktorú by tabuľkový procesor čítal ako
  vzorec, začína `'`.
* Každý export sa zapíše do auditného záznamu dvakrát: `traffic.export.started` s filtrami pred odchodom prvého riadka
  (ak sa ten záznam nedá zapísať, export nie je) a `traffic.export` s filtrami, počtom riadkov a tým, či bol úplný,
  keď skončí. Export, ktorý zastaví prehliadač alebo ktorý preruší zastavenie DENIS, má iba prvý záznam. Riadky v
  zázname nikdy nie sú.

## Záznamy uchované s upozornením

Od 4.10.0 upozornenie, ktoré menuje druhú stranu, si ponecháva vlastnú kópiu riadkov spojení a vyhľadaných mien okolo
svojho času, tak dlho, ako upozornenie existuje, nech sa tu odstráni čokoľvek:
[Spojenia za upozornením](alerting.md#spojenia-za-upozornením). Dialóg upozornenia túto kópiu ukazuje a jeho
**Otvoriť v Prevádzke** otvorí túto stránku so zariadením a adresou vyplnenými a časovým rozsahom **Všetko, čo sa
uchováva**.

## Súkromie

Vyhľadané mená a adresy ukazujú, čo človek robí. Stránka nezobrazuje používateľské mená. Skôr než ju zapnete, prečítajte si
[Pasívne DNS](passive-dns.md) a [Bezpečnosť](security.md), kto smie čo čítať.

Čo zaznamenáva auditný záznam (uchováva sa navždy, preto zaznamenáva málo):

* Vyhľadávanie, ktoré **menuje zariadenie, adresu alebo meno** (filter zariadenia, Vzdialená IP, Vyhľadané meno alebo
  Vzdialené meno), zapíše záznam `traffic.search` s filtrami, **najviac raz na osobu a sadu filtrov za hodinu**:
  Automatická obnova, neskorší časový rozsah, **Hľadať ďalej do minulosti** a rovnaké vyhľadávanie o minútu neskôr ho
  znova nezapíšu. Vyhľadávanie bez takého filtra (iba čas, druh záznamu, port alebo zdrojový port, transport, smer,
  ako riadok skončil, krajina alebo ASN) sa neaudituje.
* Každý export zapíše záznam `traffic.export` (vyššie).
* Ani jeden záznam neobsahuje riadok výsledku.

## Sekcia Prevádzka zariadenia

Veľké okno zariadenia má vlastnú sekciu **Prevádzka** pre jedno zariadenie (pozri
[Otvorenie zariadenia](asset-management.md#otvorenie-zariadenia)). Ukazuje **Nedávne spojenia**, **Vyhľadané
názvy**, služby AI, základnú líniu a jej aktívne hodiny, jedno pod druhým na celú šírku okna. Na rozdiel od tejto
stránky sa číta, keď ju otvoríte a keď stlačíte **Obnoviť**; **Automatická obnova** je vypnutá, kým ju nestlačíte
(potom číta každých 10 sekúnd), a pre každé zariadenie je znova vypnutá. Táto stránka sa nezmenila: jej ponuka
Automatickej obnovy funguje, ako je opísané vyššie.

V **Nedávnych spojeniach** má stĺpec *Druhá strana* tri riadky: prvý obsahuje šípku smeru, adresu, vlajku krajiny,
organizáciu (napríklad *Cloudflare, Inc.*) a číslo AS; pod ním mená adresy, každé **raz**, s malým štítkom: *rDNS*
(meno, ktoré pre adresu zverejňuje jej vlastník) alebo *vyhľadané* (meno, na ktoré sa toto zariadenie spýtalo DNS a
dostalo v odpovedi túto adresu); meno, ktoré je oboje, sa zobrazí raz s oboma štítkami. Tretí riadok obsahuje
**Zablokovať toto spojenie…** a *Otvorila*. **Zablokovať toto spojenie…** otvorí plán s protokolom a portom riadka (4.11.0).
Kde DENIS pozná port, ale nevie, či je to TCP alebo UDP, plán hovorí, že port je vynechaný a že je pokrytý každý port,
kým si jedno z nich nevyberiete. Stĺpce tejto tabuľky majú nastaviteľné šírky, rovnakým ovládačom ako
na tejto stránke (potiahnite pravý okraj nadpisu, dvojklik prispôsobí; uchováva sa pre vás v tomto prehliadači).

## Demo údaje

**Načítať demo údaje** (Nastavenia → Údaje) naplní túto stránku **iba na inštalácii bez skutočných zariadení** (váš
vlastný hostiteľ DENIS sa za zariadenie nepočíta). Hneď ako existuje jedno skutočné zariadenie, čo je bežný stav
inštalácie, ktorá zachytáva, vyhľadávanie a export CSV vynechávajú riadky, vzťahy a mená demo zariadení, rovnako ako
reporty, prehľad súladu a denný súhrn; zariadenia a upozornenia dema ostávajú viditeľné na svojich vlastných
stránkach. Na inštalácii iba s demom stránka ukazuje riadky spojení, vzťahy a vyhľadané mená pre niektoré demo
zariadenia (notebooky, súborový a ERP server, kamera, tlačiareň, firewall), rozložené cez päť dní, s tunelom podľa
portu (WireGuard na 51820, obsah nevidený) a podľa čísla IP protokolu (ESP a GRE). Riadky vyzerajú tak, ako ich píše
4.9.0 (bez zdrojového portu, smer iba medzi dvoma zariadeniami). Verejné adresy sú dokumentačné rozsahy a mená
končia na `.example`: nikdy sa nevyhľadávajú; súkromné adresy sú vymyslené siete dema (10.20.x.x a 10.30.x.x). Z
týchto riadkov sa nevyvolá žiadne upozornenie (vlastné upozornenia dema sú zapísané hotové, medzi nimi tunel podľa
portu a jeden podľa čísla IP protokolu a spojenie otvorené zvonku, a nikdy sa neposielajú do kanála, SIEM, syslogu
ani MSP). **Odstrániť demo údaje** ich vymaže.

## V tejto verzii nie je

Riadky jednotlivých spojení videných otvorené (jeden riadok na TCP spojenie s presným zdrojovým portom, kto ho
zatvoril a potvrdené „otvorené zvonku“): stránka aj odpoveď polia majú a ostávajú prázdne, kým ich zachytávanie
nezaznamená. Čiara behu aktivity má iba zdrojový port svojho prvého paketu (pozri vyššie). Stĺpec Trvanie a Skončilo
(podrobnosť záznamu ukazuje oboje), pole stránky pre to, ako riadok skončil (API má `end`), a pre protokol podľa
obsahu (API má `proto_name`) a riadky spojení vo vlastnej sekcii Prevádzka zariadenia.

<!-- source-sha256: 40e3a2d1a11e5378259ba9c508b868f02e36bdcdbd9ad6390a6583925789c874 -->
