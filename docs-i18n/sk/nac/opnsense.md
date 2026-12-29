# Vynucovanie: OPNsense

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/opnsense.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa zverejnenej dokumentácie REST API a zdrojového kódu kontrolérov OPNsense a skontrolované proti simulovanému OPNsense vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému OPNsense. Nič z toho nie je uvedené ako validované na hardvéri.

Laboratórne použitie: blokovanie hostiteľa (alias) je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Akcie nové vo verzii 4.1 (blokovanie toku, karanténa, ukončenie relácií) navyše potrebujú *Povoliť experimentálne akcie (laboratórne použitie)*. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre adresy na chránenom zozname tohto konektora, pre adresu v otvorenom upozornení `arp_conflict` (ak administrátor nezaškrtne políčko, že to prijíma) a pre každú adresu, ktorá patrí samotnému OPNsense, a to skôr, než sa čokoľvek odošle. Uvoľnenie sa z týchto dôvodov nikdy neodmietne.

## Čo DENIS dokáže na OPNsense

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (alias) | Jednu adresu pridanú do aliasu, ktorý ste na blokovanie vytvorili, potom **apply** firewallového filtra a potom ukončí otvorené stavy zariadenia (ako sa podarí). | Nikdy nevytvára ani neupravuje pravidlo, ktoré alias používa. Adresa, ktorá už v aliase je, je odmietnutá: položka aliasu nemá meno, takže DENIS by nedokázal rozlíšiť svoju od vašej, a vašu nikdy nepreberá. |
| **Karanténa** (karanténny alias) | To isté, do druhého aliasu, ktorý ste vytvorili na karanténu. | Nikdy nevytvára povoľujúce pravidlo a nikdy neupravuje vaše pravidlá. O tom, kam zariadenie v karanténe dosiahne, rozhodujú vaše vlastné pravidlá pre tento alias (DHCP, DNS, NTP, nápravný server). DENIS ich nekontroluje. |
| **Zablokovať tok** (zakazujúce pravidlo) | Jedno **floating** zakazujúce pravidlo na smer, `denis-<tag>-<id>` (a `-r`), pre presne jeden zdroj, cieľ, protokol a port: akcia `block`, `quick`, prichádzajúce, zaznamenávané, poradie 1, vytvorené cez filter API, skontrolované, že je pred každým iným floating pravidlom, ktoré DENIS dokáže prečítať, potom **applied**. | Len s prepínačom *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* pre danú inštanciu. Len zakazujúce: žiadna cesta v kóde nevytvára povoľujúce pravidlo. Ako zdroj ani cieľ nikdy `any`, nikdy sieť ani meno. Nové pravidlo neprerušuje už otvorené spojenia (pf si drží ich stavy): zastaví nové. |
| **Ukončiť relácie** (zrušenie stavov) | Otvorené stavy jednej adresy: najprv prečítané, ukončené len vtedy, keď každý prečítaný stav drží presne túto adresu, najviac 2000. | Nedá sa vrátiť. Zariadenie môže hneď otvoriť nové relácie. Ak zoznam stavov obsahuje aj stavy iných adries (textová zhoda ako `10.1.1.5` sa zhoduje aj s `10.1.1.50`), DENIS neukončí žiadny a povie to. |
| Vypnúť port | Nedostupné: firewall nemá prístupový port, ktorý by DENIS mohol vypnúť. | |

Každé pravidlo, ktoré DENIS vytvorí, nesie vo svojom popise `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` (pravidlá OPNsense nemajú pole s názvom, preto sa popis začína názvom). Text, ktorý ste napísali ako dôvod, sa do OPNsense nikdy neposiela. DENIS maže len pravidlá, ktoré nesú jeho vlastnú značku vlastníka. Pravidla s menom v štýle DENIS, ktoré značku nenesie, sa DENIS nikdy nedotkne a akcia je odmietnutá. Položky aliasu nemajú meno a nemôžu niesť značku: nikdy sa neuvádzajú ako osirelé. Ak sa záznam o niektorej stratí, odstráňte adresu z aliasu ručne.

## Krok apply je súčasťou akcie

`addRule`, `delRule` a volania aliasov menia len to, čo má OPNsense uložené. DENIS preto zaznamenáva **apply filter** ako samostatný krok:

* odmietnutý apply je odmietnutá akcia: pravidlo, ktoré DENIS uložil, sa znova odstráni (a filter sa znova uplatní), akcia skončí ako *zlyhalo* a z DENIS nezostane nič; ak sa ani toto upratanie nedá uplatniť, akcia je *čiastočne použitá* a zostáva aktívna, kým sa neuvoľní;
* apply, ktorého odpoveď sa stratí, necháva akciu *nepotvrdenú*;
* spätné čítanie znova prečíta tabuľku pravidiel a pravidlo počíta za platné len vtedy, keď vlastný apply akcie nezlyhal;
* apply sa robí aj pri každom odstránení, aj keď pravidlo už z uloženej konfigurácie zmizlo, takže odstránenie, ktorého apply predtým zlyhal, sa zverejní ďalším pokusom.

OPNsense uplatní naraz **každú** uloženú zmenu svojich pravidiel. Uplatní sa aj zmena, ktorú niekto iný uložil vo webovom rozhraní a ešte neuplatnil. Plán to povie.

## Nastavenie

1. **Blokovací alias.** V OPNsense vytvorte firewallový alias typu *Host(s)* (*Firewall → Aliases*) určený pre blokovania DENIS a **blokovacie pravidlo**, ktoré ho používa (ako zdroj alebo cieľ, podľa potreby), vysoko v pravidlách. DENIS toto pravidlo nikdy nevytvára ani neupravuje. Alias môže byť prázdny, musí však existovať.
2. **Karanténny alias (voliteľný).** Vytvorte druhý alias typu *Host(s)* a **vlastné pravidlá** pre neho: povoľte, čo zariadenie v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zakážte. DENIS ich nikdy nevytvára. Meno aliasu zadajte do *Quarantine alias name*. Ak ho necháte prázdne, karanténa je vypnutá.
3. **Používateľ API.** Vytvorte pre DENIS používateľa (*System → Access → Users*), dajte mu len potrebné oprávnenia a vytvorte jeho API kľúč a tajomstvo. Čítanie a zápis: *Firewall: Alias: Edit* (položky aliasov) a pri blokovaní tokov *Firewall: Rules: Edit* a *Firewall: Automation: Filter*. Čítanie: *Diagnostics: Interfaces* (na prečítanie vlastných adries firewallu) a *Diagnostics: Firewall* (stavy). Uplatnenie filtra potrebuje oprávnenie *Firewall: Rules*. Ak to váš OPNsense vie obmedziť, povoľte používateľa API len z adresy DENIS.
4. *Sieť → Sieťové prvky* → **OPNsense** → **Pridať…**: základná URL, API kľúč, tajomstvo API, meno blokovacieho aliasu, *Tieto IP adresy nikdy neblokovať* (samotný DENIS, brána, OPNsense) a voliteľne karanténny alias. OPNsense má zvyčajne samopodpísaný certifikát: nechajte *Overovať TLS certifikát* zaškrtnuté a vložte ho ako PEM do poľa *Pripnutý certifikát*.
5. **Blokovanie tokov:** *Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle* zaškrtnite len vtedy, keď prijímate, že DENIS na tomto OPNsense zapisuje pravidlá. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne pravidlo nevytvorí; pravidlo vytvorené skôr sa pri uvoľnení jeho akcie napriek tomu odstráni. Jeho zmena vyžaduje vaše heslo. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## Ako sa umiestňuje blokovanie toku

OPNsense vyhodnocuje floating pravidlá pred pravidlami rozhraní a pravidlo `quick` ukončí vyhodnocovanie pri prvej zhode. DENIS svoje pravidlo vytvára ako floating (bez rozhrania), `quick`, prichádzajúce, s poradím 1, najnižšou hodnotou, a potom pravidlá prečíta späť: ak má iné zapnuté floating pravidlo, ktoré vie prečítať, poradie 1 alebo nižšie (alebo poradie, ktoré DENIS nevie prečítať), DENIS odmietne už v pláne a, ak kontrola zlyhá po vytvorení pravidla, znova ho odstráni. Svojim floating pravidlám dajte poradie vyššie než 1. Pravidlo v klasických stránkach *Firewall → Rules*, alebo také, ktoré filter API neuvádza, DENIS vidieť nemôže.

## Čo je overené

Len proti simulovanému serveru OPNsense v `src/nac_opnsense/tests.rs`: pridanie a zmazanie v aliase s apply, karanténny alias, vytvorenie, nájdenie podľa mena, kontrola polohy a zmazanie pravidla (oba smery, TCP, UDP a ICMP pre IPv4 a IPv6, rozsahy portov), apply ako krok s jeho odmietnutím, stratenou odpoveďou a kompenzáciou, stratené odpovede pri každom zápise (akcia je *nepotvrdená* a stále sa dá uvoľniť), odmietnutý krok (kompenzovaný, nič nezostane, alebo *čiastočne použité* a stále uvoľniteľné), odmietnutia pri voliteľnom povolení a laboratórnom prepínači, chýbajúci alebo prázdny alias, vlastné adresy firewallu, osirelé objekty nájdené podľa značky vlastníka a odstránené len vtedy, keď ju nesú, a ohraničené ukončenie relácií (neohraničená zhoda, nečitateľná tabuľka, viac ako 2000 stavov, nič otvorené). **Na žiadnom skutočnom OPNsense neoverené.**

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `POST /api/firewall/filter/addRule` s `{"rule": {...}}`, `GET searchRule`, `POST delRule/<uuid>` a `POST apply` existujú a správajú sa, ako je zdokumentované. Patria do OPNsense 24.1 a novších; staršie vydania nemajú filter REST API a DENIS potom blokovanie toku odmietne a povie to.
* Pravidlo **bez rozhrania** je floating pravidlo a floating pravidlo `quick` sa vyhodnocuje pred pravidlami rozhraní.
* `searchRule` vracia `sequence`, `interface`, `enabled`, `description` a porovnávané polia každého pravidla a nižšie `sequence` sa vyhodnocuje skôr, pričom 1 je najnižšia hodnota.
* `filter/apply` pri úspechu odpovedá `{"status": "OK"}`.
* `alias/getAliasUUID/<name>` odpovie `uuid` pre alias, ktorý existuje (DENIS ho používa len na rozlíšenie chýbajúceho a prázdneho aliasu; keď nevie odpovedať, prázdny alias je odmietnutý).
* `alias_util/add` a `delete` menia živú tabuľku a nie je overené, či sa položka ukladá aj do konfigurácie aliasu a prežije reštart. Spätné čítanie po apply ukáže, či ju apply zahodil.
* `diagnostics/interface/getInterfaceConfig` vypisuje vlastné adresy firewallu v `ipv4[].ipaddr` a `ipv6[].ipaddr`. Keď sa nedá prečítať, blokovanie toku je odmietnuté; akcia na hostiteľa pokračuje (vlastnú adresu firewallu potom stráži len chránený zoznam).
* `diagnostics/firewall/query_states` prijíma `{"filter": ...}` a odpovedá riadkami so `src_addr` a `dst_addr`, a `kill_states` s tým istým filtrom ukončí presne tie stavy, ktoré ukázalo prvé volanie.
* `description` prijme 255-znakovú značku.
* pf si drží nadviazané stavy: nové blokovacie pravidlo neukončí otvorené spojenia. Spôsob, ako ich prerušiť, je **Ukončiť relácie**, pre všetky relácie danej adresy.
* OPNsense neponúka bezpečné „uplatni a vráť, ak nepotvrdíte“, o ktoré by sa DENIS opieral. (Novšie vydania majú pre filter volanie savepoint; DENIS ho nepoužíva.)

## Obmedzenia

* IPv4 aj IPv6 pre toky aj akcie na hostiteľov (alias drží ktorúkoľvek).
* Prevádzka medzi dvoma zariadeniami v tej istej podsieti neprechádza firewallom a žiadne pravidlo na ňom ju nezastaví.
* Pravidlo toku je floating a prichádzajúce: na prvé miesto sa dáva len medzi floating pravidlami. Iná poloha sa neponúka.
* Zakazujúce pravidlo pre tok v oboch smeroch sú dve pravidlá (`denis-<tag>-<id>` a `denis-<tag>-<id>-r`).
* NAT: OPNsense filtruje podľa pôvodného zdroja, pred odchádzajúcim NAT, a po tom, čo presmerovanie portu preložilo cieľ.

## Prihlasovacie údaje

Tajomstvo API sa ukladá len do šifrovaného úložiska tajomstiev (`nac.opnsense.api_secret`) a posiela sa ako HTTP Basic overenie spolu s API kľúčom. Nikdy sa nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej a nič sa im nemení: ten istý blokovací alias, ten istý zápis surovej adresy, ten istý apply a to isté voľné volanie `kill_states`, tie isté riadky účtovnej knihy. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Záznamy nových akcií sa uvoľňujú cez zoznam akcií. Kým sú otvorené záznamy starej cesty, nastavenie *Block alias* sa nedá zmeniť (4.6.2).

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Názov karanténneho aliasu (voliteľné)**: Alias, ktorý ste vytvorili pre karanténu. DENIS do neho presunie jednu adresu a späť, a nič iné: o tom, kam alias dosiahne, rozhodujú vaše vlastné pravidlá na OPNsense. DENIS nikdy nevytvára povoľujúce pravidlo. Ak ho necháte prázdny, karanténa je vypnutá.
- **Povoliť DENIS vytvárať zakazujúce pravidlá na tomto firewalle**: Predvolene vypnuté. Keď je zapnuté, DENIS môže na tomto OPNsense pre každé blokovanie toku vytvoriť jedno floating zakazujúce pravidlo, prvé v poradí pravidiel, s menom denis-... a označené DENIS managed, pravidlá uplatniť a po skončení akcie pravidlo zmazať. Povoľujúce pravidlo nikdy nevytvára. Nesprávne zakazujúce pravidlo môže odrezať prevádzku.

## 4.5.0: kontroly a zámok zariadenia

* **Zakazujúce pravidlo, ktoré niekto presunul** pod iné floating pravidlo, vypol alebo upravil, ponecháva akciu aktívnu s oznámením;
  uvoľnenie ho odstráni. Akciu zavrú len pravidlá, ktoré zmizli.
* Za „pravidlá DENIS pred týmto“ sa počítajú len **blokovacie** pravidlá DENIS.
* Každá zapisovacia cesta si berie zámok zariadenia (naraz jedna zmena na OPNsense), ako pri FortiGate a PAN-OS. Blokovací
  alias patrí len DENIS: adresu, ktorú do neho pridal niekto iný, odstráni uvoľnenie DENIS tej istej adresy.

## 4.10.1: pravidlo, ktorého popis niekto upravil

Zdokumentované podľa kódu; neskúšané na skutočnom OPNsense.

* Zakazujúce pravidlo DENIS, ktoré sa na firewalle premenovalo a v popise má stále text *DENIS managed*, je odchýlka;
  uvoľnenie ho odstráni.
* Keď zmizne aj ten text, pravidlo drží akciu otvorenú: DENIS ho pozná podľa id, ktoré mu dal OPNsense, ale bez textu
  ho nezmaže. Blokovacie pravidlo, ktoré ste pre tú istú prevádzku pridali sami, má iné id a uvoľnenie nezdrží. Iba
  keď sa DENIS id nikdy nedozvedel (odpoveď sa stratila), drží akciu otvorenú každé blokovacie pravidlo pre tú istú
  prevádzku, ktoré pri pláne neexistovalo. Zmažte ho v OPNsense, použite zmeny a akciu uvoľnite znova; ak si chcete
  pravidlo ponechať, zavrite akciu cez *Vyriešené ručne*. Akcie vytvorené pred 4.10.1 nemajú zoznam vtedajších
  pravidiel a posudzujú sa ako predtým.

<!-- source-sha256: 8af6f5722b58249ff70ab77c7756d855dd913b335760fc4e81ec80f824467ee5 -->
