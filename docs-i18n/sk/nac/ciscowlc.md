# Vynucovanie: bezdrôtový kontrolér Cisco Catalyst 9800 (WLC)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/ciscowlc.md).*

Číta klientov a prístupové body bezdrôtového kontroléra Cisco Catalyst 9800 (IOS XE) pre mapu a vie ukončiť reláciu jedného bezdrôtového klienta. Klienta **neblokuje** natrvalo: na to klienta odmietnite v politike servera, ktorý ho prihlasuje (RADIUS), alebo ho zablokujte na firewalle. [Konektor RADIUS CoA](radius_coa.md) tiež ukončí reláciu; klienta vonku neudrží.

Stav: **Experimentálny.** Nič z toho nie je uvedené ako validované na hardvéri (pozri [Validácia vynucovania](validation.md)).

Laboratórne použitie: ukončenie relácie je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* aj *Povoliť experimentálne akcie (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Tento konektor je nový vo verzii 4.4 a nemá staršie tlačidlo blokovania. Všetko prechádza dialógom Reagovať: plán, ktorý si prečítate, potvrdenie a záznam v účtovnej knihe. Po ukončení relácie nie je čo vracať, takže jej uvoľnenie nič nezapíše.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre všetko na zozname Nezasahovať a v *Nikdy nezasahovať na tieto MAC adresy* a pre adresu v otvorenom upozornení `arp_conflict` (ak administrátor nezaškrtne políčko, že to prijíma), a to skôr, než sa čokoľvek odošle. Konektor k tomu pridáva: prístupový bod kontroléra je odmietnutý, rovnako klient, ktorý sa neukazuje ako bezdrôtový (drôtoví klienti a klienti hosťovskej LAN), klient, ktorého kontrolér neuvádza, a klient, ktorý má vlastnú adresu kontroléra alebo niektorú z vlastných adries DENIS.

## Označenia dôkazov

Každé tvrdenie o rozhraní alebo zariadení Cisco na tejto stránke nesie jedno z troch označení:

* **zdokumentované** (zdokumentované): skontrolované na stránke alebo v súbore, ktorý Cisco zverejňuje (prečítané 2. novembra 2026): verejné súbory YANG `vendor/cisco/xe/17151` z repozitára YangModels a kapitola o RESTCONF z príručky *Programmability Configuration Guide, Cisco IOS XE 17.18.x*.
* **najlepší odhad** (najlepší odhad): z pamäti, z hlásení z praxe alebo z kódu iných ľudí; neoverené v ničom, čo Cisco zverejňuje.
* **overené**: skontrolované na skutočnom zariadení, s dátumom. **Na tomto konektore ešte nič nie je overené.**

## Čo DENIS dokáže na Catalyst 9800

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Ukončiť relácie** (`client_delete`) | Jedno volanie RESTCONF, `POST /restconf/operations/Cisco-IOS-XE-wireless-client-rpc:apf-ms-delete-all` s MAC adresou klienta (volanie je zdokumentované, tvar jeho URL a telo sú najlepší odhad). Potom sa raz pozrie do tabuľky klientov. | Nie je to blokovanie. Klient sa môže hneď znova pripojiť a mnohí to robia. Konfigurácie kontroléra sa nedotýka. |
| Zablokovať zariadenie, zablokovať tok, karanténa, vypnúť port | **Neponúka sa.** | Pozri *Čo sa neponúka a prečo*. |

DENIS pomenúva klienta jeho **MAC adresou**; IP adresa je odmietnutá. Text, ktorý ste napísali (dôvod), sa kontroléru nikdy neposiela.

Po volaní DENIS raz (asi po 3 sekundách) prečíta záznam klienta v tabuľke klientov a zaznamená jednu z troch poznámok: kontrolér už klienta neuvádza, klient je znova pripojený (povedané priamo, že pri mnohých zariadeniach je to normálne), alebo sa tabuľku nepodarilo prečítať. Žiadna z troch nemení výsledok: volanie bolo prijaté.

## Čo sa neponúka a prečo

* **Trvalé blokovanie.** Na Catalyst 9800 je trvalé blokovanie podľa MAC zmenou konfigurácie kontroléra (záznam o vylúčení alebo zakázaní uložený s bežiacou konfiguráciou); jediné volanie pre jedného klienta, ktoré Cisco zverejňuje v modeloch, ktoré DENIS skontroloval, je zmazanie vyššie. DENIS do konfigurácie kontroléra nezapisuje. **Na to, aby klient ostal vonku, nastavte na serveri RADIUS politiku, ktorá ho odmietne, alebo ho zablokujte na firewalle.** [Konektor RADIUS CoA](radius_coa.md) iba ukončí bežiacu reláciu (9800 prijíma Disconnect podľa RFC 5176 od nakonfigurovaného klienta dynamického autora: najlepší odhad); bez takej politiky sa klient môže hneď znova prihlásiť.
* **CLI.** `clear wireless client mac-address <mac>` ako príkaz existuje, ale DENIS nikdy nezostavuje príkazový riadok ani neposiela text do shellu: bez volania v modeloch sa funkcia nestavia. Na IOS XE starších než 17.14 toto RPC vo verejných modeloch nie je (zdokumentované: revízia modulu 2024-03-01, verzia 1.3.0, „Added RPC for client deauthentication“, sa prvýkrát objavuje v súboroch 17.14.1), takže tieto kontroléry sa čítajú, ale klienti sa z nich neodpájajú, a *Testovať pripojenie* to povie.
* **Karanténa, toky, porty.** DENIS na kontroléri nemení VLAN ani politiku klienta, nezapisuje na ňom pravidlá a bezdrôtový kontrolér nemá port switcha, ktorý by sa cez neho dal vypnúť.

## Nastavenie na kontroléri

Zapnite RESTCONF cez HTTPS s lokálnym overovaním a vytvorte vyhradeného používateľa:

```
aaa new-model
aaa authentication login default local
aaa authorization exec default local
username denis-wlc privilege 15 secret <a long password>
restconf
ip http secure-server
ip http authentication local
```

* `restconf` a `ip http secure-server` sú **zdokumentované**. AAA je **zdokumentované** ako požiadavka pre RESTCONF (príručka ukazuje `aaa new-model`, `aaa authentication login default ... local` a `aaa authorization exec default ... local`). `ip http authentication local` je **najlepší odhad** (vyskytuje sa v konfiguráciách z praxe, nie na stránke príručky).
* **Úroveň oprávnení.** Príručka spomína používateľov „defined with privilege level 15 access“ (zdokumentované) a neukazuje spôsob, ako čítať bezdrôtové údaje s menšími právami. Či môže **používateľ len na čítanie** (napríklad `privilege 1`, alebo privilege 15 obmedzený autorizáciou príkazov alebo rolou) čítať prevádzkové údaje bezdrôtovej časti cez RESTCONF, je **najlepší odhad**: skúste najprv `privilege 1`, a ak *Testovať pripojenie* odpovie HTTP 401 alebo 403, používateľ potrebuje viac. Samotný DENIS len číta (`GET`) a posiela jeden `POST` opísaný vyššie, ale účet, ktorý vytvoríte, môže robiť všetko, čo mu oprávnenia dovolia, preto mu dajte dlhé heslo, nepoužívajte ho na nič iné a obmedzte, kto sa dostane k serveru HTTPS, napríklad zoznamom prístupu na serveri HTTP (`ip http access-class`, presná syntax pre vaše vydanie je najlepší odhad).
* Adresa je `https://<controller>` (port 443). RESTCONF sa poskytuje na `/restconf` (zdokumentované).
* Nový konektor klientov predvolene číta; pozri nižšie *Čítanie klientov*.

V DENIS (*Sieť → Sieťové prvky → Pridať konektor → Bezdrôtový kontrolér Cisco Catalyst 9800 (WLC)*): **Adresa kontroléra**, **Používateľské meno**, **Heslo** (ukladá sa zapečatené ako `nac.cisco_wlc.password`), MAC adresy, ktorých sa nikdy netreba dotknúť, a nastavenia TLS nižšie.

## TLS

* **Pripnutý certifikát (odporúčaný).** Certifikát kontroléra je často podpísaný sám sebou. *Overovať TLS certifikát* nechajte zaškrtnuté a certifikát kontroléra (PEM) vložte do *Pripnutý certifikát kontroléra*; potom sa mu dôveruje len vtedy, keď je to presne ten.
* **Overovanie vypnuté.** *Overovať TLS certifikát* odškrtnite v laboratóriu. Spojenie je šifrované, ale neoverené.

Presmerovania sa nikdy nesledujú: heslo ide len na adresu v nastaveniach. Zmena adresy, nastavení TLS alebo pripnutého certifikátu pri ponechaní uloženého hesla vyžaduje vaše heslo do DENIS (rovnaké pravidlo ako pre každý konektor).

## Ako sa DENIS prihlasuje

HTTP Basic pri každej požiadavke (`Authorization: Basic base64(user:password)`), medzi volaniami sa nič neuchováva, JSON v oboch smeroch (`Accept` a `Content-Type: application/yang-data+json`, zdokumentované). Heslo sa nikdy nezapisuje do úložiska, účtovnej knihy ani auditu.

## Na čo sa DENIS kontroléra pýta

Všetky čítania sú `GET /restconf/data/<module>:<container>/<list>` (koreň a typ média zdokumentované). Mená modulov a listov sú **zdokumentované** (verejné súbory YANG); to, že ich kontrolér poskytne nakonfigurovanému používateľovi v obvyklom tvare JSON RESTCONF, je **najlepší odhad**.

| Údaje | Na čo | Označenie |
|---|---|---|
| `Cisco-IOS-XE-wireless-access-point-oper`: `ap-name-mac-map` (`wtp-name`, `wtp-mac`, `eth-mac`) | Prístupové body, ich rádiové a ethernetové MAC adresy; DENIS na žiadnom nikdy nekoná. | zdokumentované |
| ten istý modul: `capwap-data` (`wtp-mac`, `name`, `wtp-ip`, `ap-state`, `device-detail/static-info/ap-models/model`) | Meno, adresa, model každého prístupového bodu. | zdokumentované |
| ten istý modul: `lldp-neigh` (`wtp-mac`, `neigh-mac`, `port-id`) | Switch a port, na ktorom prístupový bod visí. | zdokumentované (význam `neigh-mac`: najlepší odhad) |
| `Cisco-IOS-XE-wireless-client-oper`: `common-oper-data` (`client-mac`, `ap-name`, `client-type`, `co-state`, `username`) | Klienti, ich prístupový bod a stav. | zdokumentované |
| ten istý modul: `dot11-oper-data` (`vap-ssid`, `ap-mac-address`), `traffic-stats` (`most-recent-rssi`), `policy-data` (`res-vlan-id`), `sisf-db-mac` (`ipv4-binding/ip-key/ip-addr`) | SSID, signál, VLAN a adresa klienta. | zdokumentované |
| `Cisco-IOS-XE-native:native/version`, `/hostname` | Vydanie a meno hostiteľa pre *Testovať pripojenie* a zobrazenú verziu. Voliteľné: používateľ, ktorý ich nesmie čítať, stále funguje. | najlepší odhad |
| `POST /restconf/operations/Cisco-IOS-XE-wireless-client-rpc:apf-ms-delete-all` | Jediná zmena (pozri vyššie). | RPC a vstupy zdokumentované, tvar URL a odpoveď 204 najlepší odhad |

Zoznam sa číta so zdokumentovaným výberom `fields` tam, kde by bola odpoveď veľká; kontroléra, ktorý odpovie HTTP 400, sa pýta znova bez neho. Parametre dotazu `offset` a `limit` **nie sú zdokumentované** pre IOS XE a nepoužívajú sa: zoznam sa číta jednou požiadavkou, obmedzenou na 16 MB a 6000 riadkov, a zoznam orezaný limitom je čiastočné čítanie, nikdy odhad.

## Testovať pripojenie

*Testovať pripojenie* prečíta zoznam prístupových bodov, zoznam klientov a, ak to používateľ smie, vydanie a meno hostiteľa. **Nič nezapisuje** (posiela len `GET`). Povie, ak je vydanie staršie než 17.14.

## Čítanie klientov (voliteľné)

Keď je zaškrtnuté *Čítať klientov a zariadenia, ktoré tento kontrolér vidí (iba na čítanie, experimentálne)*, DENIS uvádza klientov kontroléra (MAC, adresa, Wi-Fi alebo kábel, SSID, signál, VLAN, prístupový bod) a prístupové body (meno, model, adresa) na mape a na stránkach zariadení, každé dve minúty, po zlyhaní s rastúcimi prestávkami. Na kontroléri nikdy nič nemení. Zoznamy sú ohraničené (5000 klientov, 1000 prístupových bodov) a zoznam orezaný hranicou alebo odmietnutý je označený ako čiastočný. Zoznam podrobností, ktorý používateľ nesmie čítať (signál, VLAN, adresa), túto podrobnosť vynechá.

* **Uplink prístupového bodu.** DENIS kreslí prístupový bod pod switch len vtedy, keď ho prístupový bod hlási vo svojej tabuľke susedov **LLDP** (`lldp-neigh`): MAC suseda a jeho port. Tabuľka CDP (`cdp-cache-data`) pomenúva suseda podľa id zariadenia a adresy, nie podľa MAC, preto sa nepoužíva. Prístupový bod potrebuje zapnuté LLDP (najlepší odhad: vo svojom profile pripojenia AP) a switch, ktorý ho posiela. Prístupový bod, ktorý nehlási žiadneho suseda, nemá uplink; DENIS ho neháda. Rodičom každého prístupového bodu je samotný kontrolér.
* MAC adresa prístupového bodu je jeho **ethernetová** MAC z `ap-name-mac-map`, ak ju kontrolér poskytne (adresa, ktorú prístupový bod ukazuje na drôte), inak jeho rádiová MAC.

## Čo DENIS zaznamenáva

Riadok účtovnej knihy sa zapíše skôr, než sa čokoľvek zmení (`unconfirmed`), auditný záznam skôr, než sa konektora dotkne, a volanie je krok s neskoršou poznámkou o tabuľke klientov. Riadok drží MAC adresu a adresu kontroléra. DENIS na kontroléri nevytvára žiadny objekt, takže nie je čo hľadať ani upratovať ako osirelé.

## Odstránenie všetkého ručne

DENIS na kontroléri nič nevytvára. Odstráňte používateľa, ktorého ste vytvorili, a ak RESTCONF už nepotrebujete, `no restconf`.

## Overené a neoverené

* **zdokumentované**: koreň RESTCONF a typ média JSON; `restconf` a `ip http secure-server`; AAA ako požiadavka; parametre `fields` a `depth`; modely, zoznamy a listy v tabuľke vyššie; RPC `apf-ms-delete-all` so svojimi vstupmi (`mac-addr`, `ip-addr` alebo `user-name`, a `zone-id`) a to, že je v modeloch od súborov 17.14.1.
* **najlepší odhad**: `ip http authentication local`; že používateľ s privilege 1 (len na čítanie) smie čítať bezdrôtové údaje; presná URL, telo a odpoveď volania RPC; že `native/version` a `native/hostname` sa dajú čítať; že sa výber `fields` s týmito cestami rešpektuje; význam `neigh-mac`; že susedia CDP a LLDP sú prítomní, keď ich majú prístupové body zapnuté; správanie `ip http access-class`.
* **overené**: nič. Žiadny skutočný Catalyst 9800 nebol použitý.
* **Skontrolované proti lokálnemu simulovanému kontroléru cez TLS, v sade testov**: prihlásenie Basic pri každej požiadavke, nesprávne heslo, presmerovanie, ktoré sa nesleduje, odmietnutý výber `fields`, chýbajúci, prázdny, zakázaný, nepriateľský alebo príliš dlhý zoznam, čítanie klientov, prístupových bodov a uplinku LLDP, odmietnutia, ktoré nesmú nič odoslať (prístupový bod, drôtový klient, neznámy klient, vlastná adresa kontroléra, chránená MAC, IP adresa), odpojenie s poznámkou o tabuľke klientov, kontrolér bez volania, kontrolér, ktorý povie nie, stratená odpoveď a to, že heslo nie je v žiadnej ceste, riadku ani kroku.

## Aký hardvér by to overil

Catalyst 9800 (na modely a prihlásenie stačí virtuálny stroj 9800-CL; **klienti a susedia prístupového bodu potrebujú skutočný prístupový bod a klienta**, napríklad prístupový bod radu Catalyst 9100 a telefón) na IOS XE 17.14 alebo novšom. Potom: *Testovať pripojenie* s používateľom len na čítanie a s používateľom s privilege 15; prečítať klientov a prístupové body a porovnať s pohľadom samotného kontroléra; skontrolovať uplink LLDP so zapnutým a vypnutým LLDP; ukončiť reláciu klienta Wi-Fi a sledovať, či sa znova pripojí; vyskúšať to na vydaní IOS XE pred 17.14; skontrolovať konektor RADIUS CoA proti tomu istému kontroléru kvôli trvalému blokovaniu.

## Obmedzenia

* Len ukončenie relácie; žiadne trvalé blokovanie, žiadna IP adresa, žiadny tok, žiadna karanténa.
* Klient, ktorý sa hneď znova pripojí, je normálny; ukončenie jeho relácie nie je spôsob, ako ho udržať vonku.
* Len bezdrôtoví klienti. Drôtoví klienti a klienti hosťovskej LAN sú odmietnutí.
* Kontrolér na IOS XE starších než 17.14 sa číta, ale neodpája.
* Jeden kontrolér na konektor. Dvojica s vysokou dostupnosťou sa dosahuje cez adresu na správu; čo sa stane pri prepnutí počas čítania, nie je známe.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Používateľské meno**: Lokálny používateľ kontroléra; dajte mu len práva, ktoré toto potrebuje.
- **Nikdy nezasahovať na tieto MAC adresy**: Uveďte samotný DENIS, svoju bránu, kontrolér a každé zariadenie, ktoré sa nikdy nesmie odrezať. Prístupový bod kontroléra je odmietnutý tak či tak.
- **Čítať klientov a zariadenia, ktoré tento kontrolér vidí**: Len na čítanie. Pre nový konektor predvolene zapnuté. Konektor vytvorený pred verziou 4.3 číta klientov až po tom, čo to administrátor zaškrtne.

## 4.6.2: odpovede, ktoré sa nedajú prečítať

Zdokumentované z kódu; na kontroléri nevyskúšané. Odpoveď 200, ktorá nie je JSON, alebo nie je objektom so zoznamom,
je chyba: kontrola prístupového bodu odmietne namiesto toho, aby prečítala „žiadne prístupové body“, a pohľad po odpojení povie,
že tabuľku sa nepodarilo prečítať, namiesto „klient je preč“.

<!-- source-sha256: fb2e15e25a387dbe11448c6e3165c76ffa2ee9df2a7f55d7f99c5254f6210895 -->
