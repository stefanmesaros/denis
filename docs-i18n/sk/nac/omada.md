# Vynucovanie: TP-Link Omada

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/omada.md).*

Ovláda klientov jednej lokality SDN kontroléra TP-Link Omada (prístupových bodov, switchov a brán, ktoré spravuje) a číta ich pre mapu.

Stav: **už nie je experimentálny (4.4.2).** 5. novembra 2026 boli na skutočnom Omada Controller 5.15.24.19 s ER605 a EAP110 vyskúšané spojenie, prihlásenie, lokalita, zariadenia, klienti a vlastný príznak `blocked` jedného klienta a vlastné volanie blokovania kontroléra odpojilo klienta Wi-Fi asi za dve sekundy. Záznam zatiaľ neobsahuje blokovanie drôtového klienta cez DENIS a meraný účinok na jeho prevádzku (pozri nižšie *Overené a neoverené*); tieto časti sú na tejto stránke označené ako ešte nevyskúšané. Zvyšok tejto stránky bol postavený podľa toho, čo TP-Link zverejňuje o Open API, vlastného súboru OpenAPI kontroléra a kódu integrácií iných ľudí a je skontrolovaný proti simulovanému kontroléru Omada vo vlastných testoch DENIS.

Laboratórne použitie: žiadne. Blokovanie klienta je akcia ako každá validovaná: potrebuje núdzový vypínač (*Správcom povoliť blokovanie zariadení z DENIS*), oprávnenie účtu a heslo pri použití. Tento konektor je nový vo verzii 4.4 a nemá staršie tlačidlo blokovania. Všetko prechádza dialógom Reagovať: plán, ktorý si prečítate, potvrdenie, časový limit (predvolene jedna hodina) a uvoľnenie, ktoré DENIS urobí aj sám, keď čas uplynie. Uvoľnenie akcie funguje vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre všetko na zozname Nezasahovať a v *Tieto MAC adresy nikdy neblokovať* a pre adresu v otvorenom upozornení `arp_conflict` (ak administrátor nezaškrtne políčko, že to prijíma), a to skôr, než sa čokoľvek odošle. Konektor k tomu pridáva: zariadenie, ktoré v lokalite spravuje samotný kontrolér (prístupový bod, switch alebo brána), je odmietnuté, rovnako klient, ktorý má vlastnú adresu kontroléra alebo niektorú z vlastných adries DENIS.

## Označenia dôkazov

Každé tvrdenie o rozhraní alebo zariadení TP-Link na tejto stránke nesie jedno z troch označení:

* **zdokumentované** (zdokumentované): skontrolované na stránke, ktorú TP-Link zverejňuje (prečítané 2. novembra 2026).
* **najlepší odhad** (najlepší odhad): z pamäti, z odpovede komunity alebo z kódu iných ľudí; neoverené v ničom, čo TP-Link zverejňuje.
* **overené**: skontrolované na skutočnom zariadení, s dátumom. Čo je overené, je uvedené na konci, v časti [Overené a neoverené](#overené-a-neoverené); žiadny iný riadok overený nie je.

## Čo DENIS dokáže na kontroléri Omada

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (`client_block`) | `POST .../clients/{mac}/block` pre jedného klienta nakonfigurovanej lokality (najlepší odhad), prečítané späť v zozname blokovaných klientov kontroléra. | Neblokuje adresu, len MAC. Neukončuje otvorenú reláciu klienta, ktorého kontrolér nespravuje. |
| Uvoľnenie | `POST .../clients/{mac}/unblock`, len kým kontrolér klienta stále uvádza ako blokovaného. | Nikdy neodblokuje klienta, ktorého neblokoval. |
| Karanténa, zablokovať tok, vypnúť port, ukončiť reláciu | **Neponúka sa.** | Pozri *Čo sa neponúka a prečo*. |

DENIS pomenúva klienta jeho **MAC adresou**; IP adresa nemôže pomenovať klienta Omada, takže požiadavka, ktorá uvádza len adresu, je odmietnutá. Text, ktorý ste napísali (dôvod), sa kontroléru nikdy neposiela.

## Čo sa neponúka a prečo

* **Ukončenie relácie / opätovné pripojenie (Wi-Fi).** Integrácie tretích strán používajú `POST .../clients/{mac}/reconnect` (najlepší odhad). Stránky TP-Link, ktoré DENIS mohol skontrolovať, to nedokumentujú, preto sa neponúka.
* **Zablokovať tok.** Kontrolér blokuje klientov a má vlastné firewallové pravidlá brány; DENIS na ňom pravidlá nezapisuje.
* **Karanténa do inej siete a vypnutie portu switcha.** Open API má volania pre switch a porty (najlepší odhad), ale nič z toho tu nebolo skontrolované, preto sú uvedené ako nepostavené.

## Zablokovať doménu: neponúka sa (4.5)

Omada má v nastaveniach kontroléra **URL Filtering** (Gateway Rules a EAP Rules) (zdokumentované vo FAQ od TP-Link) s položkami domén so zástupnými znakmi. DENIS nenašiel žiadne zdokumentované volanie Open API, ktoré by takéto pravidlo vytvorilo (najlepší odhad: žiadne zverejnené nie je), preto sa *Zablokovať doménu* na Omada **neponúka**. Nič sa nevyskúšalo. Namiesto toho zablokujte na firewalle adresy, na ktoré sa meno prekladá (*iba adresy, môžu sa zmeniť*), alebo pravidlo URL filtering vytvorte v kontroléri sami.

## Nastavenie na kontroléri

1. **Aplikácia Open API.** V zobrazení *Global* kontroléra: *Settings → Platform Integration → Open API → Add New App* (zdokumentované). Zvoľte režim **Client**, ktorý je určený na použitie medzi systémami bez prihlásenia používateľa (zdokumentované). Aplikácii dajte rolu (pozri *Oprávnenia*). Kontrolér potom ukáže **Client ID** a **Client Secret** (tajomstvo za ikonou oka), **Omada ID** a **Interface Access Address** (zdokumentované).
2. **Adresa.** Softvérový kontrolér predvolene odpovedá na porte 8043 (najlepší odhad), napríklad `https://192.0.2.10:8043`. Open API sa neponúka pre kontrolér dosiahnutý cez cloud TP-Link (zdokumentované: táto voľba sa pre lokálny kontrolér sprístupnený cez cloud nezobrazuje). Zadajte *Interface Access Address*, ktorú kontrolér ukazuje.
3. **V DENIS** (*Sieť → Sieťové prvky → Pridať konektor → TP-Link Omada*): **Adresa kontroléra**, **Omada ID**, **ID klienta**, **Tajný kľúč klienta** (ukladá sa zapečatený ako `nac.omada.client_secret`), **lokalita** (meno alebo id), MAC adresy, ktoré sa nikdy neblokujú, a nastavenia TLS nižšie.

![Sieť, Sieťové prvky s konektormi pre TP-Link Omada, Cisco Catalyst 9800 a MikroTik](../../../docs/img/network-equipment-connectors.png)

![Dialóg konektora pre TP-Link Omada: adresa, Omada ID, ID klienta, tajomstvo, lokalita a voľba len na čítanie](../../../docs/img/equipment-omada.png)

## Oprávnenia

Aplikácia potrebuje čítať lokality, zariadenia a klientov a blokovať a odblokovať klientov. Či na čítanie stačí rola na úrovni prezerača a ktorá rola smie blokovať, je **najlepší odhad**: integrácia tretej strany uvádza, že aplikácia len na čítanie zariadenia ovládať nevie. Ak *Testovať pripojenie* prejde, ale blokovanie je odmietnuté s HTTP 403, dajte aplikácii rolu, ktorá smie spravovať klientov.

## TLS

* **Pripnutý certifikát (odporúčaný).** Softvérový kontrolér má zvyčajne certifikát podpísaný sám sebou. *Overovať TLS certifikát* nechajte zaškrtnuté a certifikát kontroléra (PEM) vložte do *Pripnutý certifikát kontroléra*; potom sa mu dôveruje len vtedy, keď je to presne ten.
* **Overovanie vypnuté.** *Overovať TLS certifikát* odškrtnite v laboratóriu. Spojenie je šifrované, ale neoverené.

Presmerovania sa nikdy nesledujú: tajomstvo ide len na adresu v nastaveniach. Zmena adresy, nastavení TLS alebo pripnutého certifikátu pri ponechaní uloženého tajomstva vyžaduje vaše heslo do DENIS (rovnaké pravidlo ako pre každý konektor).

## Ako sa DENIS prihlasuje

DENIS sa prihlasuje ako aplikácia postupom OAuth2 client-credentials: `POST /openapi/authorize/token?grant_type=client_credentials` s telom JSON `{omadacId, client_id, client_secret}` (najlepší odhad: odpoveď komunity TP-Link) a prístupový token posiela v hlavičke `Authorization: AccessToken=<token>` (zdokumentované: článok podpory TP-Link hovorí, že predpona musí byť `AccessToken=`). Odpoveď je obálka `{errorCode, msg, result}`; `errorCode` 0 je úspech a `-44106` je „client id alebo secret je neplatné“ (najlepší odhad). Token žije len v pamäti, zdieľa ho každé volanie tohto konektora, obnovuje sa, keď kontrolér povie, že vypršal (chyba `-44112`/`-44113` alebo HTTP 401, najlepší odhad), a nikdy sa nezapisuje do úložiska, účtovnej knihy ani auditu.

## Na čo sa DENIS kontroléra pýta

| Volanie | Na čo | Označenie |
|---|---|---|
| `GET /api/info` (bez prihlásenia) | Porovnať `omadacId` kontroléra s Omada ID v nastaveniach; prečítať jeho verziu. Kontrolér, ktorý naň neodpovie, sa testuje bez porovnania. | najlepší odhad |
| `GET /openapi/v1/{omadacId}/sites` | Nájsť lokalitu podľa mena alebo id. Dve lokality s jedným menom sú odmietnuté. | najlepší odhad |
| `GET .../sites/{siteId}/devices` | Spravované zariadenia, aby DENIS žiadne neblokoval. | najlepší odhad |
| `POST /openapi/v2/{omadacId}/sites/{siteId}/clients` s `{page, pageSize, scope, filters}` | Zoznam klientov v2 (dotaz, nie zmena): `scope` 0 všetci klienti, 3 blokovaní klienti. DENIS číta najviac 10 stránok po 1000. | najlepší odhad |
| `POST .../clients/{mac}/block`, `.../unblock` | Jediné zmeny. MAC sa zapisuje tak, ako ju kontrolér uvádza (`AA-BB-CC-DD-EE-FF`). | najlepší odhad |

**Blokovanie sa kontroluje spätným čítaním.** So zoznamom klientov v2 DENIS číta zoznam blokovaných klientov (`scope` 3). Kontrolér bez tohto zoznamu (kontrolér 5.15.24.19 naň odpovie HTTP 404, **overené** 5. novembra 2026) sa kontroluje cez vlastný záznam klienta, `GET .../clients/{mac}`, ktorého príznak `blocked` uvádza vlastný súbor OpenAPI kontroléra (**zdokumentované**; DENIS ho číta rovnako pred zmenou aj po nej). Ak nie je dostupné ani jedno, alebo záznam nenesie žiadny príznak, DENIS blokovanie odmietne. Klient, ktorého kontrolér už blokuje, je odmietnutý (DENIS nepreberá blokovanie, ktoré nevytvoril), rovnako klient, ktorého kontrolér nepozná.

## Testovať pripojenie

*Testovať pripojenie* sa prihlási, porovná Omada ID, nájde lokalitu, spočíta spravované zariadenia a blokovaných klientov a **nič nezapisuje**. Jediné `POST`, ktoré pošle, sú prihlásenie a dotaz na zoznam klientov.

**Kontrolér, ktorý počíta viac, než vypíše (4.11.0).** Niektoré zoznamy prídu s celkovým počtom, ktorý je vyšší než počet riadkov, ktoré
kontrolér dá (najlepší odhad: riadky, ktoré aplikácia nesmie vidieť). DENIS kontroluje blokovanie proti zariadeniam,
ktoré kontrolér vypíše, a chýbajúce nedokáže rozpoznať ako vlastné zariadenia kontroléra. Od 4.11 to náhľad povie
varovaním, ktoré musí potvrdiť človek, a nič automatické na takom kontroléri klienta nezablokuje. *Testovať
pripojenie* uvedie obe čísla. Svoje prístupové body, switche a brány dajte do *Tieto MAC adresy nikdy neblokovať*.
Uvoľnenia sa to netýka.
Zoznam zariadení dlhší, než DENIS číta (10 strán), blokovanie stále odmietne, a rovnako zoznam blokovaných klientov, ktorý je kratší než
jeho celkový počet (ako doteraz), lebo blokovanie by sa nedalo spätne prečítať.

## Čítanie klientov (voliteľné)

Keď je zaškrtnuté *Čítať klientov a zariadenia, ktoré tento kontrolér vidí (len čítanie)*, DENIS uvádza klientov lokality (MAC, adresa, meno, Wi-Fi alebo kábel, SSID, signál, VLAN, prístupový bod alebo switch a port) a spravované zariadenia na mape a na stránkach zariadení, každé tri minúty, po zlyhaní s rastúcimi prestávkami. Na kontroléri nikdy nič nemení; požiadavky sú prihlásenie, `GET` vyššie a dva dotazy na zoznamy. Zoznamy sú ohraničené (5000 klientov, 1000 zariadení, 10 stránok) a zoznam orezaný hranicou je označený ako čiastočný. Rodič každého spravovaného zariadenia (jeho uplink) pochádza z `uplinkDeviceMac` a `uplinkDevicePort` v zozname zariadení, alebo, keď chýbajú, z `POST .../devices/uplink-info` s `{deviceMacs}` (najlepší odhad); rodič, ktorého kontrolér nepomenuje, zostane neznámy. `lastSeen` klienta sa číta ako milisekundy, keď je veľmi veľké, inak ako sekundy (najlepší odhad). Kontrolér bez zoznamu v2 sa číta cez `GET .../clients` (online klienti; najlepší odhad).

## Keď kontrolér už nevráti blokovaného klienta (4.5)

Kontroléra bez zoznamu klientov v2 (5.15.24.19) sa pýta na vlastný záznam jedného klienta. Blokovaný klient, ktorého
kontrolér nevráti (errorCode -41011, offline klient, ktorého vyradil), nie je čítaním blokovania: hodinová kontrola
necháva akciu v platnosti a uvoľnenie aj tak požiada kontrolér o odblokovanie (odpoveď, že klient
neexistuje, sa počíta ako nič na odblokovanie). Riadok, ktorého záznamu chýba lokalita alebo klient, hovorí, aby ste klienta odblokovali v
kontroléri a akciu označili ako vyriešenú. Blokovanie súkromnej (náhodnej) MAC adresy v pláne hovorí, že
zariadenie sa môže vrátiť s inou.

## Čo DENIS zaznamenáva

Riadok účtovnej knihy sa zapíše skôr, než sa čokoľvek zmení (`unconfirmed`), auditný záznam skôr, než sa konektora dotkne, a každá požiadavka, ktorá niečo mení, je krok. Riadok drží MAC, adresu kontroléra a lokalitu, údaje na vrátenie držia id lokality a zápis MAC, ako ho uvádza kontrolér. Uvoľnenie alebo automatický koniec odblokuje len vtedy, kým kontrolér klienta stále uvádza ako blokovaného; ak ho administrátor odblokoval ručne, DENIS nič nezapisuje a zaznamená preskočený krok. DENIS na kontroléri nevytvára žiadny objekt, takže nie je čo hľadať ani upratovať ako osirelé.

## Odstránenie všetkého ručne

V kontroléri v *Clients*: nájdite klienta a zvoľte *Unblock* (alebo ho odstráňte zo zoznamu blokovaných).

## Overené a neoverené

* **zdokumentované**: Open API existuje s režimom Client na použitie medzi systémami; aplikácia sa vytvára v *Settings → Platform Integration → Open API*; kontrolér ukazuje Client ID, Client Secret, Omada ID a Interface Access Address; hlavička `Authorization` potrebuje predponu `AccessToken=` (článok podpory TP-Link 109315). Referenciu so všetkými cestami a telami poskytuje samotný kontrolér (*Online API Document* v tej istej ponuke) a nie je na verejnej stránke, takže **žiadna z ciest sa tam nedala skontrolovať**.
* **najlepší odhad**: všetko ostatné vyššie: volanie tokenu a jeho telo, polia odpovede, kódy chýb, každá cesta, zoznam klientov v2 so `scope`, zápis MAC, stránka identity kontroléra, mená polí zariadení a klientov, port 8043, roly. Zdroje: vlákno komunity TP-Link o volaní tokenu a kód dvoch integrácií tretích strán (integrácia pre Home Assistant a MCP server pre Omada), prečítané 2. novembra 2026.
* **overené**, 5. novembra 2026, TP-Link Omada Controller 5.15.24.19 (softvér, Docker) s ER605 v2.30 (firmvér 2.4.5) a EAP110(EU) v4.0 (firmvér 5.1.2): stránka identity kontroléra (`/api/info`, `omadacId`, `controllerVer`), prihlásenie (client credentials) a hlavička `AccessToken=`, zoznam lokalít, test pripojenia, čítanie zariadení a klientov (zoznam klientov v1, lebo tento kontrolér na zoznam v2 odpovie 404), klient Wi-Fi so svojou adresou, SSID a prístupovým bodom. **Na tomto kontroléri ešte neoverené:** samotné blokovanie a uvoľnenie, účinok na prevádzku, drôtový klient.
* **Overené proti lokálnemu simulovanému kontroléru cez TLS, v sade testov**: prihlásenie a jeho hlavička, jedno prihlásenie zdieľané všetkými volaniami, obnovený token po vypršaní (chyba a HTTP 401), nesprávne tajomstvo, presmerovanie z prihlásenia, ktoré sa nesleduje, lokalita podľa mena alebo id, stránkovanie, odmietnutia, ktoré nesmú nič odoslať (spravované zariadenie, vlastná adresa kontroléra, chránená MAC, už blokovaný klient, neznámy klient, kontrolér bez zoznamu v2), blokovanie so spätným čítaním, uvoľnenie (aj keď bol klient odblokovaný ručne), kontrolér, ktorý povie nie, stratená odpoveď po zmene a to, že tajomstvo nie je v žiadnej ceste, riadku ani kroku.

## Aký hardvér by to overil

Kontrolér Omada ľubovoľného druhu (softvérový kontrolér na PC alebo hardvérový kontrolér OC200/OC300) s jedným prístupovým bodom (EAP) a klientom na ňom. Potom: *Testovať pripojenie*; zablokovať a uvoľniť klienta Wi-Fi podľa MAC so spustenou prevádzkou (stratí klient spojenie a ako rýchlo); zablokovať drôtového klienta za switchom Omada; skontrolovať, že zoznam blokovaných klientov sedí; skontrolovať, čo dokáže rola s menšími oprávneniami.

## Obmedzenia

* Jedna lokalita na konektor. Kontrolér s viacerými lokalitami potrebuje jeden konektor na lokalitu.
* Len MAC; žiadna IP adresa, žiadny tok, žiadna karanténa.
* Ako rýchlo kontrolér zhodí blokovaného klienta a či sa drôtový klient za nespravovaným switchom odreže, nie je známe.
* Klientov, ktorí sa neobjavia v zozname klientov kontroléra, nemožno blokovať. Klientovi, ktorý sa práve pripojil, môže chvíľu trvať, kým sa objaví: trochu počkajte a potom v pláne zvoľte *Skontrolovať znova*.

## Zmeny konfigurácie (4.6.0, experimentálne)

Vypnuté, kým pre tento konektor nezaškrtnete *Upozorniť ma, keď sa v auditnom zázname tejto lokality zaznamená zmena (Experimentálne)*. Každých
15 minút DENIS prečíta najnovší záznam auditného záznamu lokality (`GET /openapi/v1/{omadacId}/sites/{siteId}/audit-logs?page=1&pageSize=1`)
s aplikáciou Open API konektora (len GET, nič sa nezapisuje) a berie len jeho čas. Hovorí, **že v auditnom zázname kontroléra
pre túto lokalitu bola zaznamenaná zmena**, nikdy čo sa zmenilo ani kto to urobil: text záznamu, jeho staré a
nové hodnoty a meno osoby sa zahodia neprečítané. Globálny auditný záznam kontroléra sa nepoužíva (hýbe sa pri webových
prihláseniach). Vlastné blokovania a odblokovania DENIS sa zapisujú do toho istého záznamu lokality a sú označené ako vlastné DENIS. Ako dlho
kontrolér uchováva auditný záznam, sa nemeralo; záznam, ktorý bol orezaný alebo vymazaný, je nový východiskový bod, nikdy
zmena. Merané na softvérovom kontroléri Omada s ER605 a EAP110 (overené; verzia kontroléra nebola
zaznamenaná); podrobnosti, obmedzenia a čo je ešte otvorené: [Zmeny konfigurácie](../config-changes.md#omada-auditný-záznam-lokality).

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Omada ID**: Zobrazuje sa vedľa aplikácie Open API v kontroléri (Settings, Platform Integration, Open API).
- **Lokalita (názov alebo identifikátor)**: Tá jedna lokalita kontroléra, na ktorej tento konektor koná.
- **Tieto MAC adresy nikdy neblokovať**: Uveďte samotný DENIS, svoju bránu, kontrolér a každé zariadenie, ktoré sa nikdy nesmie odrezať. Spravovaný prístupový bod, switch alebo brána lokality sú odmietnuté tak či tak.
- **Čítať klientov a zariadenia, ktoré tento kontrolér vidí**: Len na čítanie. Pre nový konektor predvolene zapnuté. Konektor vytvorený pred verziou 4.3 číta klientov až po tom, čo to administrátor zaškrtne.
- **Upozorniť ma, keď sa v auditnom zázname tejto lokality zaznamená zmena (Experimentálne)** (4.6.0): Predvolene vypnuté. Len na čítanie: každých 15 minút DENIS číta len čas najnovšieho záznamu auditného záznamu lokality, s tou istou aplikáciou Open API, a povie, keď sa objaví nový záznam. Nikdy neuchováva, čo záznam hovorí, jeho staré ani nové hodnoty ani kto ho urobil. Vlastné blokovania a odblokovania DENIS sa zapisujú do toho istého záznamu a sú označené ako vlastné DENIS. Pozri [Zmeny konfigurácie](../config-changes.md#omada-auditný-záznam-lokality).

## 4.6.2: klient, ktorého kontrolér už nepozná

Zdokumentované z kódu; na kontroléri nevyskúšané. Uvoľnenie klienta, ktorého záznam kontrolér už neposkytuje
(offline klient môže byť stále blokovaný), znamená „nevie určiť“, nikdy „uvoľnené“: DENIS stále požiada kontrolér o odblokovanie,
a keď kontrolér odpovie, že klienta nepozná, akcia zostáva otvorená s vetou *The Omada
controller has no record of this client any more*. Skontrolujte blokovaných klientov v kontroléri a akciu označte ako vyriešenú
ručne. Odpoveď so záznamom klienta, ktorá nie je záznam, je chyba, nikdy „neznámy klient“.

<!-- source-sha256: 0d4a08c2e23f5d512599d300be8b6cb0918c09c21097056a7e52eb63fcb17440 -->
