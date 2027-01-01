# Pokrytie kontrol a história bezpečnostného postoja

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/coverage.md).*

**Zistenia → Pokrytie** ukazuje, o ktorých z vašich zariadení vedia vaše nástroje na správu, adresárové služby, skenovanie
a ochranu koncových zariadení, priradené podľa názvu alebo adresy. **Zistenia → Bezpečnostný postoj** raz denne ukladá
čísla, ktoré DENIS už ukazuje inde, aby ste videli, či sa veci zlepšujú,
a umožňuje administrátorovi nastaviť cieľ pre ktorékoľvek z nich.

DENIS neinštaluje agentov, nekontroluje, či produkt na ochranu koncových zariadení naozaj funguje,
a nerozhoduje o vašej politike. Ukazuje, kam nástroje, za ktoré už platíte, nedosahujú, a výslovne
uvádza prípady, v ktorých to nedokáže určiť. Práve tento rozdiel je zmyslom celej stránky:

* **Nespravované** znamená, že DENIS toto zariadenie v danom nástroji hľadal a nenašiel ho. Bunka
  vždy hovorí, čo sa hľadalo: „No device called reception-pc in Intune (synced 3 hours ago)“ (v Intune nie je zariadenie s názvom reception-pc, synchronizované pred 3 hodinami).
* **Bez priradenia** znamená, že DENIS nemal podľa čoho zariadenie vyhľadať (nemá použiteľný názov ani adresu). Toto *nie je*
  medzera a nikdy nevyvolá zistenie o chýbajúcej kontrole; je to niečo, čo treba opraviť vo vašich
  záznamoch.

Každá integrácia, o ktorú sa táto stránka opiera, je **experimentálna** (pozri značku *Experimentálne* na každej
karte zdroja). Čo bolo skontrolované a voči čomu, je v časti [čo bolo overené](nac/validation.md).

## Kontroly a zdroje

| Kontrola | Kto na ňu odpovedá | Pokryté, keď priradený záznam… | S problémom, keď… | Platí pre |
|---|---|---|---|---|
| **MDM** | Intune, Jamf Pro | existuje a je čerstvý | Intune ho hlási ako nevyhovujúci (zariadenie, ktoré Intune ešte neposúdil alebo ktoré má dobu odkladu, sa nepočíta) | počítače, notebooky, mini PC, tenké klienty, telefóny, tablety |
| **Adresárová služba** | Entra ID, Active Directory | existuje a je čerstvý | záznam v Entra je iba *registrovaný*, nie pripojený (joined) | počítače, notebooky, mini PC, tenké klienty, servery, virtuálne stroje, databázové servery, hypervízory |
| **Skenovanie zraniteľností** | Nessus / Tenable.io | skener má nedávny sken adresy zariadenia, aj taký, ktorý nič nenašiel (4.11.0) | najnovší sken je starší ako limit (predvolene 30 dní) | každé zariadenie s adresou okrem priemyselných zariadení (nižšie) |
| **Ochrana koncových zariadení (EDR)** | Microsoft Defender for Endpoint | existuje, je čerstvý a zariadenie je pripojené do služby (onboarded) | senzor nie je aktívny | počítače, notebooky, mini PC, tenké klienty, servery, virtuálne stroje, databázové servery |

Cloudový inventár (Azure, AWS, GCP) sa zobrazuje ako kontext pri zariadení, ale nie je kontrolou. Vlastník
zariadenia a stav jeho posúdenia zostávajú zisteniami (`critical_no_owner`, `unreviewed`), nie stĺpcami matice.

**Defender a zdieľané prihlásenie (4.10.1).** Keď import z Defendera používa prihlásenie zdroja Entra ID, jeho adresa
API musí byť hostiteľ služby Microsoft Defender (`*.securitycenter.microsoft.com`, `*.security.microsoft.com` alebo
rovnaké mená pod `microsoft.us`); uložené nastavenie s inou adresou prestane synchronizovať a povie to. S vlastnými
prihlasovacími údajmi možno použiť ľubovoľnú adresu `https://`.

**Ako bežia importy (4.5.0).** Každý import (Active Directory, Jamf Pro, Defender for Endpoint, Azure, AWS, GCP a
od 4.6.2 aj import z Entra ID / Intune, tiež pre *Synchronizovať teraz* a iba na vedúcom uzle HA)
si uchováva záznam o poslednom behu: kedy sa naposledy skúšal, kedy naposledy uspel, poslednú chybu a koľko behov po
sebe zlyhalo. API nastavení importu ho vracia (`last_run`, pozri [API](api.md)), takže synchronizáciu, ktorá stále zlyháva, možno
vidieť, a nie iba v protokole servera. Pre jeden zdroj beží naraz iba jedna synchronizácia; *Synchronizovať teraz* počas behu plánovanej odpovie
„A sync of this source is already running“ (synchronizácia tohto zdroja už beží). Plánovaná synchronizácia je na rade jeden interval po poslednom úspešnom behu, aj keď
ten beh nič nenašiel (predtým sa začínala znova každú hodinu), a po zlyhaní sa skúša znova pri ďalšej hodinovej
kontrole. Beží iba na vedúcom uzle HA. Výpis, ktorý sa skončí predčasne, sa nepovažuje za úplný: stránka bez riadkov, ktorá
stále uvádza ďalšiu stránku, sa nasleduje; výpis dlhší ako limit stránok, prázdna stránka Jamf pred ohláseným celkovým počtom
a odkaz na ďalšiu stránku na inú adresu než nastavenú ukončia synchronizáciu s chybou a z tohto zdroja sa nič
neimportuje ani neodstráni. Adresa servera Jamf musí byť `https://` a kľúčový súbor GCP musí uvádzať vlastný
token endpoint Googlu `https://…googleapis.com`. Od 4.6.2 sa vyhľadávanie v Active Directory stránkuje (500 objektov na stránku), takže
sa importuje aj doména s viacerými počítačmi, než radič domény vráti v jednej odpovedi (predvolene 1 000); viac
ako 200 000 objektov počítačov pod základným DN ukončí synchronizáciu s chybou. Od 4.7.0 sa adresa `ldap://` (nie
`ldaps://`) prijíma s varovaním v konzole: heslo pre prihlásenie (bind) prechádza pri každej synchronizácii sieťou nešifrované.
Nastavenie **Akceptujem nešifrovanú adresu ldap://** iba skryje toto varovanie; nič iné nemení. Importy zapisujú do spoločnej tabuľky po
jednom, takže jeden import nikdy neodstráni riadky, ktoré práve ukladá iný.

Zdroj spravuje iba niektoré platformy: Jamf Apple; Active Directory Windows; Defender všetko okrem
Androidu. DENIS číta platformu zo svojho odhadu operačného systému (alebo z toho, ktorý ste zadali).
Keď je platforma známa a žiadny zapnutý nástroj pre danú kontrolu ju nespravuje, bunka má hodnotu
**Vypnuté**, nie Nespravované. Keď je platforma neznáma, počíta sa každý nástroj.

Mimo matice sú vlastný hostiteľ DENIS, zlúčené duplikáty a zariadenia so stavom
*vyradené*, *stratené* alebo *ukradnuté*.

## Deväť stavov bunky

Posudzujú sa v tomto poradí; vyhráva prvý, ktorý platí.

| Stav | Význam |
|---|---|
| **nepoužiteľné** | kontrola sa na tento druh zariadenia nevzťahuje (kamera nemá MDM) |
| **Vypnuté** | pre túto kontrolu nie je zapnutý žiadny nástroj alebo žiadny z nich nespravuje platformu tohto zariadenia |
| **Neznáme** | každý zapnutý nástroj pre kontrolu je zastaraný (nič nesynchronizoval počas dvojnásobku svojho intervalu plus hodiny) alebo nikdy nesynchronizoval. Bunka hovorí, odkedy. Pri skenovaní aj vtedy, keď skener zariadenie má, ale neuvádza dátum skenu (4.11.0): opätovný import toho istého výsledku z neho nedávny sken neurobí |
| **Pokryté** | čerstvý nástroj má záznam, ktorý zodpovedá zariadeniu |
| **S problémom** | pokryté, ale nástroj hovorí, že niečo nie je v poriadku (pozri tabuľku vyššie). Ak zodpovedá viac nástrojov (Intune a Jamf), vyhráva ktorékoľvek Pokryté |
| **Vyňaté** | administrátor akceptoval riziko zistenia, ktoré by táto bunka vyvolala, takže bunka sa zobrazí takto a počíta sa samostatne |
| **Nejednoznačné** | názov, pod ktorým je zariadenie známe, sa hodí na viac ako jedno zariadenie alebo záznam aspoň v jednom čerstvom nástroji, takže sa nepriradil k žiadnemu z nich |
| **Bez priradenia** | zariadenie nemá použiteľný názov (iba automatický, UUID, `localhost`, predvolený od výrobcu) ani adresu, podľa ktorej by sa dalo vyhľadať |
| **Nespravované** | DENIS mohol zariadenie vyhľadať a žiadny záznam mu nezodpovedal |

**Percento pokrytia** kontroly je pokryté ÷ (pokryté + s problémom + nespravované). Bez priradenia,
nejednoznačné, neznáme, vyňaté a nepoužiteľné sa doň nepočítajú a zobrazujú sa vedľa neho, nikdy sa neskrývajú: číslo
hovorí o tom, čo sa dalo skontrolovať.

Priemyselné (OT) zariadenia majú pre skenovanie hodnotu **nepoužiteľné**, pokiaľ administrátor nezaškrtne *Započítať priemyselné
(OT) zariadenia do skenovania zraniteľností* v časti *Nastavenia pokrytia* na stránke Pokrytie: aktívne
skenovanie môže narušiť citlivé riadiace jednotky. To isté okno nastavuje, aký starý smie byť sken (1 až 365 dní).

## Ako sa zariadenie priraďuje k záznamu

Jeden mechanizmus priraďovania slúži prehľadu pokrytia aj každému importu, takže stránka CMDB, panel zariadenia a
matica sa zhodujú. Vyhráva prvé pravidlo, ktoré rozhodne:

1. **Adresa** (pri záznamoch, ktoré ju majú, napríklad hostiteľ zo skenera): presne jedno zariadenie ju práve má.
   Záznamy z Defendera sú od 4.10.1 iné: ich adresa je tam, kde bol počítač naposledy, čo môže byť domáca sieť, preto
   rozhodujú najprv ich mená a adresa sa počíta len vtedy, keď žiadne meno nenájde zariadenie a Defender tam počítač
   videl za posledný deň.
2. **Celý názov**, presne (veľkosť písmen a koncová bodka sa ignorujú): presne jedno zariadenie a presne jeden záznam v tomto nástroji.
3. **Krátky názov**: prvá časť názvu (`reception-pc` z `reception-pc.contoso.local`), keď
   ju má presne jedno zariadenie a jeden záznam. Takéto priradenie je označené „priradené podľa krátkeho názvu“.
   Active Directory ukladá plne kvalifikované názvy, kým DHCP zvyčajne ohlasuje krátky, takže
   bez tohto pravidla by sa zdroj AD takmer nikdy nepriradil.
4. Názov, ktorý má viacero zariadení alebo záznamov, je **nejednoznačný** a záznam sa nepriradí k žiadnemu z nich.
5. Inak bez priradenia.

Nič nie je približné: žiadna editačná vzdialenosť, žiadny podreťazec, žiadna predpona nad rámec prvej časti. Názvy zariadenia
sú to, čo ohlasuje (DHCP, mDNS), a až ako posledné názov zadaný v registri. Názov napísaný
do registra nikdy nie je jediným základom pre „Nespravované“: zariadenie, ktoré neohlasuje žiadny vlastný
názov, má hodnotu Bez priradenia. Záznamy, ktoré nezodpovedajú žiadnemu zariadeniu, sú uvedené v časti **Vo vašich nástrojoch, DENIS ich nevidel**
(pre používateľov, ktorí smú vidieť všetky lokality); často sú legitímne (notebook, ktorý je preč, sieť, ktorú DENIS
nesleduje) a nikdy sa nepočítajú ako medzery.

## Nespravované žiadnym nástrojom

Otázka, ktorú si bezpečnostný pracovník kladie ako prvú: *čo je v mojej sieti a nič to nespravuje?* V časti Zariadenia na ňu odpovedá
tlačidlo **Nespravované žiadnym nástrojom** (aj dlaždica na Prehľade a prvý krok sprievodcu nastavením)
z toho, čo DENIS už vie. Siete ani vašich nástrojov sa nič nové nepýta.

![Nespravované žiadnym nástrojom](../../docs/img/not-managed.png)

Každé zariadenie dostane jednu z piatich odpovedí, odvodenú z jeho buniek a z toho, čo ho ešte spravuje:

| Odpoveď | Čo znamená |
|---|---|
| **Spravované** | Niektorá kontrola zariadenie má (pokryté, alebo nástroj pri ňom hlási problém), alebo ho niekto zadal ručne, alebo ho DENIS sám číta cez switch či konektor, ktorý odpovedal za posledných 7 dní. |
| **Nespravované** | Opýtali sa všetky kontroly, ktorých sa dalo opýtať, a zariadenie tam nie je. Aspoň jedna kontrola ho hľadala a nenašla a žiadna z ostatných nebola v situácii, že by hľadať nemohla. |
| **Nedá sa určiť** | Aspoň jedna kontrola nemohla hľadať (nemá použiteľný názov, názov je spoločný s iným zariadením, zdroj je zastaraný), alebo switch či konektor viazaný na zariadenie sa nedávno nečítal. DENIS toto nikdy nenazve spravovaným ani „nespravovaným“. Zobrazuje sa rovnako veľké ako „nespravované“: ďalším krokom býva zvyčajne oprava názvu. |
| **Žiadny nástroj nie je pripojený** | Pre žiadnu kontrolu, ktorá na zariadenie platí, nie je zapnutý žiadny nástroj. Poctivá odpoveď pre inštaláciu bez integrácií. |
| **Nevzťahuje sa žiadny nástroj** | Na tento druh zariadenia neplatí žiadna zo štyroch kontrol (napríklad PLC). |

Akceptované riziko (bunka *Vyňaté*) sa posudzuje podľa toho, čo skrylo: akceptované „nespravované“ zostáva „nespravované“ a
počíta sa ako *riziko akceptované*; akceptované hlásenie problému stále znamená, že nástroj zariadenie má. Zariadenie, ktoré človek označil ako
**skontrolované** (Zariadenia, „Označiť všetky zobrazené ako známe“), zo zoznamu vypadne a počíta sa osobitne; „include reviewed“ (zahrnúť skontrolované) ho vráti späť.

Každé zariadenie má kartu dôkazov (v zozname a na vrchu panela zariadenia): odkedy a ako ho DENIS videl
(DHCP, mDNS, adresa, port switcha s údajom, ako dávno, VLAN, aktívny sken), ako vyzerá a prečo, s kým komunikuje
(alebo že DENIS nemá žiadny záznam, čo nie je to isté ako „s nikým“; číta sa najnovších 500 spojení,
takže pri zariadení, ktoré ich má viac, je počet „najmenej“ a kontakt s internetom, ktorý medzi nimi nebol, je „nie je známe“,
prázdne `talks_to_internet` v CSV), jeden riadok na kontrolu s tým, čo sa hľadalo
a kedy, čo by ho mohlo spravovať (ktoré nástroje pripojiť a či sa zariadenie dá čítať ako sieťové zariadenie)
a jeho vlastník. Vybraným zariadeniam priraďte vlastníka priamo zo zoznamu; je to bežné pole vlastníka. Zoznam možno
filtrovať podľa odpovede, textu, vlastníka (alebo bez vlastníka), lokality a skontrolovaných a exportovať do CSV pre lístok.

Ako každý zdroj tu, aj toto je experimentálne: niekoľko odpovedí si overte, než sa na ne spoľahnete.

## Zistenia

| Zistenie | Závažnosť | Vyvoláva sa pre |
|---|---|---|
| `critical_unmanaged` | stredná | zariadenie hodnotené ako vysoko alebo kriticky dôležité, ktoré je v MDM alebo EDR *nespravované* alebo *s problémom* |
| `not_vulnerability_scanned` | nízka | zariadenie, ktoré je v skenovaní *nespravované* alebo *s problémom* |
| `coverage_unmatched` | informácia | zariadenie, ktoré je kdekoľvek *bez priradenia* alebo *nejednoznačné*: názvy, ktoré treba opraviť |

Žiadne sa nevyvoláva zo stavov Neznáme, Vypnuté ani nepoužiteľné a chýbajúci názov nikdy nevytvorí medzeru. Ako každé zistenie
majú jednu inštanciu na zariadenie, môžu niesť položku práce a ich riziko možno akceptovať: bunka matice
potom má hodnotu **Vyňaté**. Nevytvárajú žiadne vystavenie riziku.

Otvorené zistenie tohto druhu zostáva otvorené, kým je bunka **Neznáme**: nástroj, ktorý nesynchronizoval, nie je
oprava, takže zistenie sa nevyrieši (a položka práce naň sa neoverí), kým to nepovie čerstvá synchronizácia.
Podobne každé zistenie, na ktoré čaká položka práce, zostáva otvorené, kým jeho zariadenie týždeň nevidno: vypnuté
zariadenie nie je opravené zariadenie. (Bez položky práce sa zistenie zariadenia, ktoré týždeň
nevidno, vyrieši ako predtým.) Od 4.5 tiež: položka práce kontrolovaná voči registru sa overí iba vtedy, keď je jej zariadenie online
(offline zariadenie zostáva *čakajúce*, ako to už robila kontrola správania); od 4.10.1 sa kontrola správania pri kontakte
s iným miestnym zariadením overí iba vtedy, keď DENIS za posledný deň zaznamenal prevádzku zariadenia s miestnymi zariadeniami,
lebo prevádzka do internetu o tom nič nehovorí; od 4.11.0 sa do dní kontroly správania počíta iba čas, keď bolo
zariadenie online a DENIS zaznamenával jeho prevádzku, a opätovný sken adresy, ktorú zariadenie už nemá, nič
nedokazuje (zopakuje sa na novej); čítanie bannera, ktoré nič neprinesie, kým
je port s bannerom stále otvorený (vypršanie času), ponechá predtým prečítané bannery, takže `eol_software`,
`kev_software`, `ai_server_open`
a podobné sa pri neúspešnom čítaní nevyriešia; a zariadenie s viacerými známymi zneužívanými CVE má jednu inštanciu `kev_software`
pre každé CVE (každá sa otvára a opravuje samostatne; inštancie z verzie 4.4 a starších, jedna na zariadenie, sa raz vyriešia a
na ich mieste sa otvoria inštancie podľa CVE). Údaj „od“ na stránke Zistenia je začiatok najstaršej otvorenej inštancie daného
druhu na uvedených zariadeniach.

Import z Entra ID / Intune je na rade podľa vlastnej poslednej synchronizácie: Active Directory, Jamf, Defender a
cloudy ukladajú svoje riadky do tej istej tabuľky, ale synchronizujú vo vlastných intervaloch a neodkladajú ho. Import
zo skenera zraniteľností najprv stiahne všetko a uloží to, až keď sa podarilo celé stiahnutie, takže synchronizácia,
ktorá zlyhá v polovici, ponechá predchádzajúce riadky (a skúsi sa znova pri ďalšej hodinovej kontrole); zistenie sa
uzavrie, až keď **ten istý sken** prebehne znova a už ho neuvádza (4.10.1; predtým najnovší sken akéhokoľvek druhu,
ktorý hostiteľa uvádzal, nahradil všetko). Objavovací sken alebo sken jedného pluginu preto už nespôsobí, že výsledky
úplného skenu vyzerajú ako opravené. Dôsledok: problém, ktorý ste opravili, zostáva otvorený, kým sken, ktorý ho
našiel, neprebehne znova, alebo kým ten sken na skeneri nevymažete. Zistenie, ktoré uvádza viac skenov, sa ukáže raz,
s dátumom najnovšieho. DENIS číta 20 naposledy dokončených skenov; zistenia uvedeného skenu, ktorý práve beží alebo sa
neprečítal, zostávajú, ako boli.

## História bezpečnostného postoja

Raz denne, krátko po polnoci (po 00:15 miestneho času konzoly), DENIS zapíše jeden riadok pre každú lokalitu,
ktorá má zariadenia, plus jeden pre všetky lokality spolu, každý vypočítaný z vlastných zariadení (medián ani
percento sa nesčítajú). Ak konzola o polnoci nebežala, odoberie vzorku pri prvej príležitosti
v daný deň; deň, keď nebežala vôbec, nemá riadok a graf ukáže medzeru. História sa začína vtedy, keď sa
začne používať táto funkcia, a nikdy sa nerekonštruuje. Riadky sa uchovávajú 1 100 dní. Administrátori môžu stlačiť
*Odobrať vzorku teraz* a nahradiť dnešné riadky, napríklad po veľkom upratovaní. Keď úloha zistení
neskončila viac ako hodinu (stránka Stav ju pomenuje), denná vzorka na ňu počká
a neuloží počty z dňa, keď sa pokazila. Demo údaje sa počítajú iba vo vlastných riadkoch demo
lokalít (pozri [demo údaje](operations.md#demo-údaje-a-čistý-štart-vymazanie-všetkých-údajov)).

Číslo, ktoré v daný deň nemá zmysel, **chýba**, nikdy to nie je 0: žiadna overená oprava za 30 dní alebo
kontrola, pre ktorú nie je nič zapnuté. Neexistuje žiadne súhrnné skóre a žiadne číslo sa neváži
voči inému.

| Metrika | Význam | Lepšie |
|---|---|---|
| Zariadenia | zariadenia v registri (nie tento hostiteľ, nie zlúčené, nie vyradené) | – |
| Zariadenia, ktoré sa nepodarilo identifikovať / nikto neskontroloval / kritické bez vlastníka | otvorené zistenia daného druhu s neakceptovaným rizikom | menej |
| Zariadenia so zistením vysokej závažnosti | zariadenia s otvoreným vysokým alebo kritickým zistením | menej |
| Zariadenia so známou zneužívanou zraniteľnosťou | zariadenia v zozname vystavenia pre známu zneužívanú zraniteľnosť | menej |
| Zariadenia s nepodporovaným softvérom | otvorené zistenia `eol_software` | menej |
| Zariadenia v zozname vystavenia | pozri Prehľad | menej |
| Otvorené incidenty | zatiaľ nepotvrdené | menej |
| Porušenia segmentácie za posledných 7 dní | upozornenia nad úrovňou informácie | menej |
| Otvorené položky práce / po termíne | všetko okrem overených / po termíne | menej |
| Medián dní do overenej opravy | z položiek overených za posledných 30 dní | menej |
| Pokrytie podľa kontroly (MDM, adresárová služba, skenovanie, EDR) | percento pokrytia | viac |
| Nespravované / nedalo sa vyhľadať, podľa kontroly | bunky v týchto stavoch (bez priradenia a nejednoznačné spolu) | menej |

Keď sa zmení definícia niektorého čísla (alebo sa nejaké pridá), DENIS zvýši verziu metrík a
grafy označia prvý deň počítaný novým spôsobom, takže zmenu definície si nikdy nezameníte s trendom.

## Ciele

Administrátor môže nastaviť cieľ pre jednu metriku na jednej lokalite (alebo na všetkých), voliteľne s termínom.
Cieľ je **splnený**, keď je hodnota na úrovni cieľa alebo pod ním (pri číslach, kde je menej lepšie), prípadne na ňom alebo
nad ním (kde je viac lepšie). Pri každom cieli DENIS ukazuje dnešnú hodnotu, či je splnený,
zmenu za 7 a 30 dní, a ak má termín, jednoduchú vetu o tempe podľa priamky
preloženej cez posledných 30 vzoriek (treba aspoň 7): „At the current pace (−0.4 a day) this reaches 5
around 12 November, after the due date of 1 November.“ (pri súčasnom tempe −0,4 denne sa hodnota 5 dosiahne okolo 12. novembra, po termíne 1. novembra), alebo „Moving away from the target.“ (vzďaľuje sa od cieľa), alebo „Not
enough history yet“ (zatiaľ nie je dosť histórie). Žiadne pravdepodobnosti sa neuvádzajú. Ciele sa iba zobrazujú: keď
niektorý prestane byť splnený, nič sa neoznamuje. Číslo, ktoré meria veľkosť (počet zariadení), nemôže mať cieľ.

Ciele a riadok pre všetky lokality vidia iba ľudia, ktorí smú vidieť všetky lokality; ostatní vidia
lokality, ktoré smú čítať.

## API

Koncové body sú uvedené v [referencii API](api.md): `GET /api/coverage`,
`GET /api/coverage/unmatched`, `GET /api/assets/{id}/coverage`, `GET /api/unmanaged`, `GET /api/export/unmanaged.csv`, `GET /api/assets?management=`, `GET`/`PUT /api/coverage/settings`,
`GET /api/posture`, `POST /api/posture/sample` a koncové body cieľov pod `/api/posture/goals`.
Detekčné zistenia sú uvedené v [Pravidlách detekcie](detection-rules.md).

<!-- source-sha256: cd5cf80f70ccfbc831f6e41c9da3059fa39adfe35e2f83bff439d93c04e02a9f -->
