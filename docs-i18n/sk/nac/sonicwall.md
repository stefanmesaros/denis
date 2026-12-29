# Vynucovanie: SonicWall SonicOS

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/sonicwall.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa zverejnenej dokumentácie API SonicOS 7 a článkov v databáze znalostí spoločnosti SonicWall a skontrolované proti simulovanému SonicWall vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému SonicWall. Správanie výrobcu, ktoré je stále neoverené, je uvedené nižšie v časti *Overené a neoverené*.

**Len SonicOS Gen7 / SonicOSX 7.x.** Každý funkčný príklad objektu adresy a skupiny adries, ktorý SonicWall zverejňuje, je označený pre firmvér 7.X. Gen6 nie je implementovaná a nepredpokladá sa, že funguje.

Laboratórne použitie: staré blokovanie (*Zablokovať zariadenie*, skupina adries) je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Karanténa je nová vo verzii 4.1 a potrebuje tento prepínač a tiež *Povoliť experimentálne akcie (laboratórne použitie)*. Testovanie, čítanie a uvoľnenie fungujú vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre DNS a adresárové servery, pre všetko v *Tieto IP adresy nikdy neblokovať* a pre adresu, cez ktorú sa dostávate ku konzole. Uvoľnenie sa z týchto dôvodov nikdy neodmietne.

## Čo DENIS dokáže na SonicWall

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (skupina adries) | Jeden objekt adresy hostiteľa (na novej ceste `denis-<tag>-<id>`, na starých cestách `denis-block-<ip>`) v zóne, ktorú nastavíte, pridaný do skupiny adries, ktorú ste na blokovanie vytvorili, potom jeden commit. | Nevytvára prístupové pravidlo, vďaka ktorému by skupina niečo blokovala: to robí **vaše vlastné zakazujúce pravidlo**, ktoré na skupinu odkazuje. Neukončuje otvorené spojenia. |
| **Karanténa** (skupina adries) | Ten istý objekt adresy, pridaný do druhej skupiny adries, ktorú ste vytvorili na karanténu, potom jeden commit. | Nevytvára **vôbec žiadne prístupové pravidlo** a nikdy povoľujúce. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné prístupové pravidlá. |
| Zablokovať jeden tok zakazujúcim pravidlom | **Nie je možné a zobrazuje sa ako nedostupné.** | Prístupové pravidlá SonicOS patria dvojici zón a REST API nedokumentuje spôsob, ako dať nové pravidlo na prvé miesto v zozname tejto dvojice. DENIS by si nemohol byť istý, že sa zakazujúce pravidlo skontroluje pred povoľujúcim, preto na SonicWall pravidlá nezapisuje. |
| Ukončiť relácie | **Nie je možné.** | Dokumentácia SonicWall neukazuje žiadne REST volanie, ktoré ukončí otvorené spojenia jednej adresy, a DENIS ho neháda. |
| Vypnúť port | Na firewalle nie je možné. | |

Na novej ceste je objekt adresy pomenovaný podľa čísla akcie, takže odstránenie je presné: DENIS odstraňuje len objekt adresy, ktorého meno nesie tag jeho vlastnej inštalácie (`denis-<tag>-`), a to podľa mena. Objektu s tagom inej inštalácie a starých objektov `denis-block-<ip>` sa nová cesta nikdy nedotkne. DENIS objektom adresy SonicOS nedáva popis (neoverené pole `comment` sa neposiela), takže značkou je meno. Text, ktorý ste napísali (dôvod), sa na SonicWall nikdy nezapisuje.

## Konfiguračná relácia a commit sú súčasťou akcie

SonicOS drží naraz **jednu** konfiguračnú reláciu a zmena urobená cez API je len *čakajúca*, kým nie je potvrdená commitom. Nová cesta preto robí toto a každý krok zaznamenáva, takže si ho môžete prečítať v podrobnostiach akcie:

1. **Najprv číta, nič sa zatiaľ nepreberá.** DENIS prečíta skupinu (musí existovať a už musí mať člena: DENIS do prázdnej skupiny nepridáva, preto do nej vložte zástupný objekt adresy) a čakajúce zmeny firewallu.
2. **Odmietne, kým sú zmeny čakajúce.** Commit uplatní **každú** čakajúcu zmenu a prevzatie relácie odhlási administrátora, ktorý upravuje. Ak firewall ukazuje čakajúce zmeny, alebo ich DENIS nevie prečítať, plán to povie a nič sa nezapíše. Požiadajte najprv administrátora, aby ich potvrdil commitom alebo zahodil. Ak vaša verzia SonicOS nevie DENIS takýto zoznam poskytnúť, zaškrtnite *Nekontrolovať čakajúce zmeny pred zmenou konfigurácie* (predvolene vypnuté; prečítajte si jeho upozornenie).
3. **Prevezme reláciu** (`POST auth` s `override`). **Tým odhlási administrátora, ktorý je v tej chvíli prihlásený do konfigurácie.** Toto upozornenie sa ukazuje v každom pláne a oproti starým cestám sa nezmenilo.
4. **Urobí všetky úpravy a potom jeden commit.** Celý zoznam členov skupiny sa zapíše späť (pozri nižšie) a po poslednej úprave nasleduje jeden commit.
5. **Ak je úprava alebo commit odmietnutý, DENIS zahodí čakajúce zmeny** (`DELETE config/pending`) skôr, než reláciu ukončí, takže pre commit ďalšieho administrátora nezostane nič rozrobené. Ak sa stratila odpoveď na commit (mohol byť uplatnený), nič sa nezahadzuje: akcia je *nepotvrdená* a DENIS firewall prečíta späť.
6. **Ukončí reláciu.**
7. **Potvrdenie.** Akcia je *v platnosti* len vtedy, keď spätné čítanie skupiny ukáže objekt **a nič už nečaká**. Zmena, ktorá je urobená, ale nie je potvrdená commitom, neplatí a DENIS povie *nepotvrdené*.

Prijatý zápis, ktorý odpovie prázdnym telom, sa berie ako *neznámy*, nie ako úspech.

Uvoľnenie odstráni objekt zo skupiny, zmaže objekt a urobí jeden commit. Ak je zmazanie odmietnuté (SonicOS odmietne, kým na objekt ešte odkazuje niečo iné), uvoľnenie aj tak uspeje, lebo blokovanie končí tým, že objekt opustí skupinu; zvyšný objekt je uvedený ako osirelý. Skupina, ktorej jediným členom je objekt DENIS, sa nikdy nevyprázdni: uvoľnenie sa pozdrží, akcia zostane aktívna a DENIS vám to povie (pridajte zástupného člena a uvoľnite znova).

## Nastavenie na SonicWall

Skôr než sa na to spoľahnete, overte si toto v dokumentácii SonicWall pre svoju verziu firmvéru.

1. **Blokovacia skupina a vaše vlastné pravidlo.** Vytvorte **skupinu adries** určenú pre blokovania DENIS (so zástupným členom, napríklad objektom adresy pre `192.0.2.255`) a **zakazujúce prístupové pravidlo**, ktoré na ňu odkazuje, navrchu politiky. DENIS toto pravidlo nikdy nevytvára ani neupravuje. Skupinu vyhraďte pre blokovania IPv4 od DENIS: DENIS prepisuje celý zoznam členov ako objekty adries IPv4, preto odmietne skupinu, ktorá drží aj objekty IPv6, MAC alebo FQDN alebo ďalšiu skupinu (plán to povie a nič sa nezapíše), namiesto toho, aby tých členov stratil.
2. **Karanténa (voliteľná).** Druhá skupina adries (so zástupným členom) a **vaše vlastné prístupové pravidlá**, ktoré ju používajú: povoľte, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zakážte. DENIS tieto pravidlá nikdy nevytvára, nekontroluje ani neupravuje. Prevádzka vnútri vlastnej podsiete zariadenia neprechádza firewallom a nie je dotknutá.
3. **Administrátorský účet pre DENIS** v skupine *SonicWall Administrators* so zapnutým API SonicOS a overovaním HTTP Basic podľa RFC 2617 (*Device | Settings | Administration*). Potrebuje čítať a meniť objekty a skupiny adries a robiť commit. Použite samostatný účet.
4. **Zóna.** SonicOS vyžaduje, aby každý objekt adresy hostiteľa mal zónu. Použite meno existujúcej zóny; na to, ktorú prevádzku vaše zakazujúce pravidlo zachytí, to nemá vplyv.
5. **V DENIS** (*Sieť → Sieťové prvky → Pridať konektor → SonicWall*): **Základná URL**, **používateľské meno**, **heslo** (ukladá sa zapečatené ako `nac.sonicwall.password`), **meno skupiny adries na blokovanie**, **zóna**, voliteľné **Názov skupiny adries karantény** a adresy, ktoré sa nikdy neblokujú.

## Čo DENIS zaznamenáva

Riadok účtovnej knihy sa zapíše skôr, než sa čokoľvek zmení (`unconfirmed`), auditný záznam skôr, než sa konektora dotkne, a každá požiadavka, ktorá niečo mení, je krok (prevzatá relácia, vytvorený objekt, zapísaná skupina, commit, zahodenie, ukončená relácia). Uvoľnenie alebo automatický koniec odstraňuje podľa mena a robí commit; ak SonicOS odmietne, alebo prekážajú čakajúce zmeny, akcia zostáva aktívna a DENIS to skúša znova s rastúcimi prestávkami a povie vám to. Uvoľnenie akcie, ktorej odpoveď na commit sa stratila, neodmieta pre čakajúce zmeny, lebo môžu byť jej vlastné; keď DENIS zmenu prečíta späť a nič nečaká, toto sa končí a čakajúce zmeny iného administrátora uvoľnenie zdržia ako zvyčajne (4.10.1).

Keď commit uvoľnenia nedostane odpoveď, ďalšie uvoľnenie pošle commit znova, ak zoznam čakajúcich zmien menuje objekt DENIS alebo skupinu. Kým čokoľvek čaká, blokovanie, ktoré už v skupine nie je, znamená „nevie určiť“, nie „preč“, a blokovanie, ktoré v skupine stále je, sa nikdy nečíta ako odstránené. Keď DENIS čakajúce zmeny nečíta alebo nemôže, odstránenie sa počíta iba vtedy, keď bol commit, ktorý po ňom nasledoval, prijatý (4.10.1; zdokumentované podľa kódu, neskúšané na skutočnom SonicWalle).

Objekty adries, ktoré nesú tag vašej inštalácie DENIS, ale nepatria žiadnej aktívnej akcii (napríklad po obnovení databázy), sú uvedené ako osirelé s tlačidlom na ich odstránenie. Odstránenie takého objektu ho vyberie z blokovacej aj karanténnej skupiny, zmaže ho a urobí commit. Objekty s tagom inej inštalácie, objekty bez tagu a staré objekty `denis-block-<ip>` sa nikdy neuvádzajú ako objekty DENIS a týmto sa nikdy neodstraňujú.

## Staré cesty

Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)).

## Odstránenie všetkého ručne

V SonicOS v *Object | Match Objects | Addresses* najprv odstráňte člena zo svojej skupiny, potom zmažte objekty adries s menom `denis-...` a potom urobte commit.

## Overené a neoverené

* **Overené (proti lokálnemu simulovanému SonicWall cez TLS, v sade testov):** poradie požiadaviek a to, že je rovnaké pri starých cestách, jeden commit po každej úprave, odmietnutie, kým čakajú zmeny iného administrátora (aj keď sa zoznam nedá prečítať a keď je kontrola vypnutá), zahodenie po odmietnutej úprave alebo commite, takže nič nezostane čakať, žiadne zahodenie po stratenej odpovedi na commit, prázdna odpoveď čítaná ako neznáma, spätné čítanie, ktoré vyžaduje, aby bola zmena potvrdená commitom, uvoľnenie po stratenej odpovedi, zvyšný objekt po odmietnutom zmazaní, to, že posledný člen sa nikdy neodstráni, že vlastní členovia a objekty administrátora zostávajú nedotknuté, uvádzanie a odstraňovanie osirelých objektov len podľa tagu, že karanténa posiela len volania na členstvo, že sa nikdy neposiela žiadne prístupové pravidlo a že odmietnutia neposielajú nič.
* **Neoverené: všetko na skutočnom SonicWall.** Konkrétne správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):
  * `POST auth` s `{"override": true}` spustí jedinú konfiguračnú reláciu a niekde v tele odpovie `success: true` (DENIS prehľadá celé telo); `DELETE auth` ju ukončí.
  * **`GET config/pending` odpovie čakajúce zmeny v rovnakom tvare ako konfigurácia a nič okrem `status`, keď nič nečaká.** DENIS každý iný obsah považuje za čakajúce zmeny a odmietne (bezpečný smer). Ak vaša verzia odpovedá inak, DENIS odmietne každú akciu, kým nezaškrtnete voľbu vyššie.
  * **`DELETE config/pending` zahodí čakajúce zmeny** relácie.
  * `PUT address-groups/ipv4/name/<group>` nahradí zoznam členov (DENIS vždy posiela celý zoznam) a skupina, ktorá drží aj členov typu MAC alebo FQDN, si ich ponechá.
  * `POST address-objects/ipv4` potrebuje zónu; `DELETE address-objects/ipv4/name/<name>` v tej istej relácii uspeje, keď už skupina na objekt neodkazuje; `GET address-objects/ipv4` vypíše každý objekt s jeho `name` a `host.ip`.
  * Prázdnu skupinu adries SonicOS prijme (DENIS ju nikdy nevytvorí: odmietne pridávať do prázdnej skupiny a nikdy neodstráni posledného člena).
  * Commit uloží konfiguráciu, takže zmena prežije reštart.
  * **Pravidlá a relácie:** či má SonicOS spôsob, ako dať prístupové pravidlo na prvé miesto v zozname dvojice zón, a či nejaké REST volanie ukončí otvorené spojenia jednej adresy. DENIS nenašiel ani jedno a obe zobrazuje ako nedostupné.

## Obmedzenia

* Len IPv4. SonicOS drží objekty a skupiny adries IPv6 na samostatných koncových bodoch, ktoré nie sú implementované.
* Zablokovanie zariadenia a karanténa nerobia nič, kým na skupinu neodkazuje **vaše vlastné** prístupové pravidlo.
* Blokovanie zastaví nové spojenia; otvorené spojenia zostanú otvorené.
* Commit uplatní každú čakajúcu zmenu na firewalle, preto DENIS odmietne začať, kým nejakú vidí.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Názov skupiny adries karantény (voliteľné)**: Skupina adries, ktorú ste vytvorili pre karanténu. DENIS do nej presunie zariadenie a späť, a nič iné: o tom, kam skupina dosiahne, rozhodujú vaše vlastné prístupové pravidlá na SonicWall. DENIS nikdy nevytvára povoľujúce pravidlo. Ak ho necháte prázdny, karanténa je pre tento SonicWall vypnutá.
- **Nekontrolovať čakajúce zmeny pred zmenou konfigurácie**: Predvolene vypnuté. DENIS preberá konfiguračnú reláciu firewallu a robí commit, čo uplatní každú čakajúcu zmenu a odhlási administrátora, ktorý upravuje, preto odmietne začať, kým vidí čakajúce zmeny alebo ich nevie prečítať. Zaškrtnite to len vtedy, ak vaša verzia SonicOS nevie DENIS takýto zoznam poskytnúť a prijímate, že commit môže uplatniť čakajúce zmeny iných ľudí.

## 4.5.0: čakajúce zmeny, skupina a zámok zariadenia

* **Čakajúce zmeny niekoho iného** už nespôsobujú, že sa platné blokovanie číta ako odstránené: hodinová kontrola povie, že to
  nevie určiť, a akciu ponechá. Len vlastný stratený commit DENIS robí čakajúce blokovanie „neplatným“.
* **Kontrola čakajúcich zmien pri uvoľnení** sa preskočí len po vlastnom stratenom commite DENIS, nie po hocakom kroku bez
  odpovede.
* **Skupina sa prečíta znova vnútri konfiguračnej relácie** tesne pred zápisom celého zoznamu, takže commit administrátora
  od prvého čítania DENIS sa neprepíše; na tom čítaní sa kontroluje aj pravidlo o poslednom členovi.
* Každá zapisovacia cesta si berie ten istý zámok zariadenia ako FortiGate a PAN-OS (podľa adresy firewallu, nie podľa
  inštancie konektora).

## 4.6.2: premenovaná skupina a zmenený objekt adresy

Zdokumentované z kódu. Blokovacia skupina, ktorá sa nenájde pod svojím menom, kým objekt adresy DENIS tam stále je, znamená „nevie
určiť“: uvoľnenie nič neodstráni a zostane otvorené. Pravidelná kontrola rozlišuje zmeneného člena od odstráneného: meno DENIS
v skupine s inou adresou je odchýlka, preč je len vtedy, keď meno v skupine nie je. Od 4.10.1 to isté platí pre premenovaný objekt adresy: keď skupina
obsahuje iný objekt s tou istou adresou, uvoľnenie nič neodstráni, tento objekt pomenuje a zostane otvorené, kým ho zo skupiny nevyberiete alebo mu
nevrátite meno od DENIS. Dva druhy členov sa zaň nepovažujú a zostanú v skupine nedotknuté: člen, ktorý mal adresu už pred blokovaním (zapíše sa pri
blokovaní), a každý, ktorý tam je po tom, čo DENIS svoj vlastný objekt sám odstránil. Kým je taký objekt v skupine, adresa ním zostáva blokovaná.

## 4.10.1: commity pri uvoľnení

Po commite, ktorého odpoveď sa stratila, urobí uvoľnenie commit iba vtedy, keď každá zmena čakajúca na SonicWall pomenúva vlastný
objekt DENIS alebo skupinu. Zmena niekoho iného uvoľnenie zadrží a ani sa nepotvrdí, ani nezahodí. Odpoveď o čakajúcich zmenách,
ktorú DENIS nevie prečítať, je „nevie určiť“, nikdy „nič nečaká“. Keď je kontrola čakajúcich zmien v nastaveniach vypnutá,
DENIS sa nepýta.

<!-- source-sha256: e02238abe939a97e506ed90c4548f3610d1dd274063d3af7e02de10e9c98e803 -->
