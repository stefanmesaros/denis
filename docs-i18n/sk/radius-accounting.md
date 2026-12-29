# Účtovanie RADIUS (sieťové prihlásenia)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/radius-accounting.md).*

**Experimentálne** (4.6.0, predvolene vypnuté). DENIS môže prijímať záznamy účtovania RADIUS (RFC 2866), ktoré vaše
switche, radiče bezdrôtovej siete alebo server RADIUS už vytvárajú, a ukazovať, kto je prihlásený na ktorom zariadení, cez
ktoré prístupové zariadenie a port a odkedy. Testovalo sa iba na záznamoch zapísaných vlastnými testami DENIS na
127.0.0.1 a raz na skutočnom vybavení (pozri *Výsledok z laboratória 2026-11-18* nižšie). **Overený je iba ten jeden beh na Cisco Catalyst
2960-X; všetko ostatné sa na skutočnom vybavení ešte nespustilo.**

Ako isté je každé tvrdenie na tejto stránke:

* **zdokumentované**: hovorí to RFC alebo dokument výrobcu (s menom);
* **overené**: prečítané v zdrojovom kóde DENIS, skontrolované vlastnými testami DENIS na 127.0.0.1 alebo videné na skutočnom vybavení (vtedy
  je uvedený dátum, zariadenie a verzia);
* **najlepší odhad**: ani jedno; ešte to treba skontrolovať na skúšobnom stole.

## Čo robí a čo nie

* **DENIS nie je server RADIUS.** Otvára jeden port UDP, ktorý iba prijíma pakety Accounting-Request. Nikdy neodpovedá
  na požiadavku o prihlásenie (Access-Request): voči DENIS sa nemôže nikto overiť a zariadenie, ktorého prihlásenie závisí od
  DENIS, by sa nikdy nedostalo dnu. Access-Request, ktorý napriek tomu príde, sa započíta a stránka Stav hlási, že niektorému vybaveniu
  bolo povedané, aby používalo DENIS ako prihlasovací server (overené).
* **O jeden účtovací server navyše.** DENIS pridáte do svojho vybavenia *popri* účtovacom serveri, ktorý už máte. Váš
  server RADIUS stále rozhoduje, kto sa smie prihlásiť. DENIS zostáva mimo cesty prihlásenia (najlepší odhad, že prihlásenia na switchi
  neovplyvní, keď DENIS nebeží; treba skontrolovať na skúšobnom stole).
* **Odpovedá až po uložení** (zdokumentované: RFC 2866 oddiel 2). Ak databáza záznam nevie prijať, DENIS
  neodpovie a vybavenie ho pošle znova (overené).
* **Prijímač je iba na čítanie.** Ukazuje relácie a nič nemení. Od 4.10.0 môže človek ukončiť jedno aktuálne prihlásenie
  z okna zariadenia (**Ukončiť toto prihlásenie do siete…**, experimentálne, na skutočnom vybavení sa nikdy nespustilo). Je to
  akcia samostatného [konektora RADIUS CoA](nac/radius_coa.md#ukončiť-toto-prihlásenie-do-siete-jedna-zaznamenaná-relácia) s vlastnými
  nastaveniami a oboma laboratórnymi prepínačmi, predvolene vypnutými. Tu prijaté záznamy rozhodujú, či sa relácia smie pomenovať,
  a dokazujú, že skončila.
* **Žiadne blokovanie, žiadna zmena VLAN, žiadna automatizácia.** Žiadne pravidlo ani Autopilot na základe prihlásení nekonajú.
* **Iba hlavná inštalácia.** Hosťovaní nájomníci (tenanti) v 4.6.0 prijímač nemajú; ich konzola to uvádza (overené).
* **Žiadny prijímač na vzdialenom agentovi.** Vybavenie musí dosiahnuť port UDP hlavného uzla (master), cez trasu alebo VPN
  (overené).
* **Žiadny RadSec** (RADIUS cez TLS) ani RADIUS cez TCP (overené).
* **Beží aj s `--passive-only`.** `--passive-only` zastaví posielanie sond z DENIS do siete; prijímač
  sám od seba nič neposiela, iba počúva a odpovedá na záznamy, ktoré mu poslali, takže nakonfigurovaný prijímač
  beží ďalej (overené, z kódu). Pri skúšobnom nácviku na kópii databázy v nej prijímač najprv vypnite
  alebo ho spustite na adrese loopback, na ktorú sa vybavenie nedostane.

## Dva spôsoby, ako posielať záznamy do DENIS

| | Prístupové zariadenie posiela do DENIS samo (druh zdroja *Prístupové zariadenie*) | Server RADIUS preposiela (druh zdroja *RADIUS server*) |
|---|---|---|
| Ako | Každý switch alebo radič dostane DENIS ako ďalší účtovací server. | Váš server RADIUS kopíruje každý účtovací záznam do DENIS. |
| Čo DENIS vidí | Vlastnú adresu prístupového zariadenia, jedno tajomstvo na zariadenie. | Jednu adresu (server RADIUS) a jedno tajomstvo; prístupové zariadenie je známe iba z NAS-IP-Address alebo NAS-Identifier v zázname. |
| Keď DENIS nebeží | Zariadenie záznam niekoľkokrát zopakuje a potom to vzdá: tieto záznamy sa stratia, relácie zastarajú a vrátia sa s ďalším priebežným záznamom (zdokumentované: retransmisia podľa RFC 2866; ako často to skúša Catalyst: najlepší odhad). | Nič sa nestratí, keď si server RADIUS ponechá kópie a opakuje pokusy (zdokumentované pre FreeRADIUS `copy-acct-to-home-server`, v3.2.x). |
| Funguje s | Akýmkoľvek vybavením, ktoré posiela účtovanie podľa RFC 2866. | FreeRADIUS (zdokumentované); Microsoft NPS a Cisco ISE majú vlastné preposielanie, neskúmalo sa. |

Pri serveri RADIUS, ktorý preposiela, môžete uviesť prístupové zariadenia, za ktoré smie hovoriť (*Prístupové zariadenia, za ktoré môže
hovoriť*); záznam, ktorý menuje iné prístupové zariadenie, sa zodpovie, ale neuloží (overené). Prázdne znamená akékoľvek prístupové zariadenie,
ktoré server preposiela.

## Nastavenie v DENIS

*Sieť → Prihlásenia → Nastavenie* (administrátor celej inštalácie; administrátor lokality,
editor, čitateľ ani API token ho otvoriť nemôžu, overené):

1. **Zdroje.** Pre každú odosielajúcu adresu pridajte jeden zdroj: názov, druh (*Prístupové zariadenie* alebo *RADIUS server*), jednu IP
   adresu, z ktorej posiela (žiadny názov hostiteľa, žiadna predpona; IPv4 alebo IPv6), lokalitu, do ktorej jeho relácie patria, priebežný interval,
   na aký je nastavený (0, keď žiadny neposiela, inak 60 až 86 400 sekúnd; predvolene 900), a jeho **zdieľané tajomstvo**. Najviac 64
   zdrojov; dva zdroje s rovnakou adresou sa odmietnu (overené).
2. **Zdieľané tajomstvo na zdroj.** Aspoň 16 znakov (zdokumentované: RFC 2865 oddiel 3 žiada aspoň 16
   oktetov), najviac 128. Ukladá sa zapečatené, nikdy sa znova nezobrazí, ani administrátorom, nikdy sa nezapíše do riadku
   protokolu ani do záznamu auditu a vynecháva sa zo záloh: po obnovení ho zadajte znova (overené). Použite dlhú náhodnú hodnotu,
   pre každý zdroj inú.
3. **Adresa, na ktorej sa počúva.** Adresa tohto servera a port, napríklad `192.0.2.20:1813` (1813 je účtovací
   port, zdokumentované: RFC 2866 oddiel 3). Neexistuje predvolená hodnota, ktorá by počúvala všade; `0.0.0.0` alebo `::` sa prijme,
   iba keď zaškrtnete *Počúvať na každej adrese tohto servera* (overené). Uprednostnite adresu v sieti správy.
   Váš firewall musí prepustiť UDP z uvedených zdrojov k nej. Pri voľbe *každá adresa* operačný systém
   vyberá odosielaciu adresu každej odpovede podľa jej trasy: na serveri s druhou adresou v tej istej sieti alebo
   pri asymetrickom smerovaní môže odpoveď odísť z inej adresy, než na akú vybavenie posielalo, a vybavenie
   ju potom ignoruje a pošle záznam znova (zdokumentované: správanie Linuxu a BSD pri sockete naviazanom na
   každú adresu; v teste nevidené). Vlastná adresa na počúvanie tomu predíde.
   Port nesmie byť port UDP vstupu syslogu (experimentálny, 4.8.0), keď je ten zapnutý s UDP na tej istej adrese (predvolene 5514); uloženie sa odmietne s `port_used_by_syslog_input` (overené testom) a uloženie vstupu syslogu rovnako odmietne port RADIUS.
4. **Kto môže vidieť mená používateľov** a **ako dlho sa uchovávajú ukončené relácie** (pozri *Súkromie* a *Retencia* nižšie).
5. Zaškrtnite *Prijímať účtovanie RADIUS* a stlačte **Uložiť**. Uloženie znova žiada vaše heslo, rovnako ako každá zmena
   adresy, zdrojov, tajomstva alebo toho, kto smie vidieť mená používateľov; každá zmena sa zapíše do auditu ako `radius.accounting.updated`
   s názvami a adresami zdrojov, nikdy s tajomstvom (overené). Uloženie hneď prebudí prijímač: port
   je otvorený výrazne skôr než sekundu po uložení (overené testom na loopback; pred opravou v 4.6.0 to trvalo až päť
   sekúnd) a medzitým *Stav* hlási *spúšťa sa*. Protokol služby potom uvádza
   `RADIUS accounting: receiving on udp <address> from <n> source(s)` (overené). Záznam poslaný skôr, než je port otvorený,
   nedorazí k žiadnemu prijímaču a nezodpovie sa; vybavenie ho po vypršaní času (5 sekúnd na Catalyste)
   pošle znova a táto kópia sa uloží (zdokumentované: retransmisia podľa RFC 2866). Vybavenie nakonfigurujte až po zobrazení toho riadku.
   Catalyst takýto záznam v `show aaa servers` počíta ako vypršanie času a retransmisiu; nič sa nestratí. Zmena uložená počas prichádzania záznamov reštartuje prijímač: už prijaté záznamy sa stále
   najprv uložia a zodpovedia (overené testom, najviac dve sekundy), záznamy poslané počas reštartu vybavenie pošle znova.

*Vypnúť prijímač teraz* nevyžaduje heslo; port sa zavrie hneď, výrazne skôr než za sekundu (overené testom
na loopback). Už zaznamenané relácie zostanú, zastarajú a po siedmich dňoch ticha sa samy ukončia.

**Vypnuté znamená žiadna práca.** Kým je prijímač vypnutý a nie je uvedený žiadny zdroj (nová inštalácia), nič z neho
nebeží: žiadny port, žiadny vlastný časovač, neotvára sa žiadne tajomstvo, nič sa nečíta z databázy okrem riadku nastavení raz za desať minút
ako poistka, a *Stav* a `/metrics` nič neukazujú a nič nečítajú (overené testom, ktorý počíta každý
prístup do databázy). Kým je vypnutý, ale relácie sú ešte otvorené, úloha času relácií beží raz za minútu, kým
sa neskončí posledná, potom sa zastaví (overené testom).

**Message-Authenticator** záznamu, keď je prítomný, sa kontroluje tak, ako ho opisuje RFC 5176 oddiel 3.4 pre pakety Disconnect
(zdokumentované pre Disconnect a CoA; najlepší odhad, že odosielatelia účtovania ho počítajú rovnako). Ak sa všetky záznamy zdroja
zahadzujú ako *bad Message-Authenticator*, hoci tajomstvo je správne, zaškrtnite pre ten zdroj *Ignorovať Message-Authenticator
tohto zdroja*, a to iba preňho.

## Nastavenie na switchi Cisco (IOS 15.2, Catalyst 2960-X)

Napísané pre Catalyst 2960-X s IOS 15.2(7)E4 (laboratórny switch majiteľa). Adresy sú príklady: switch
`192.0.2.5` (jeho VLAN správy 10), váš server RADIUS `192.0.2.10`, DENIS `192.0.2.20`. Tajomstvá sú
zástupné: zvoľte si vlastné.

**Prečítajte si to, skôr než čokoľvek napíšete.** Tieto riadky menia konfiguráciu AAA switcha, ktorá rozhoduje, kto sa smie prihlásiť
na samotný switch a na jeho porty. Dve chyby ľudí zamknú vonku:

* Na switchi bez `aaa new-model` (prihlásenia heslami na linkách) prepne `aaa new-model` vzdialené prihlásenie na metódy
  AAA: bez lokálneho používateľa a bez `aaa authentication login default local` ako prvého sa už nikto vzdialene
  neprihlási (zdokumentované: sprievodca konfiguráciou AAA pre Cisco IOS; že switch bez lokálneho používateľa potom odmietne prihlásenia cez vty, je
  najlepší odhad zo správania IOS).
* Na switchi, ktorý už robí 802.1X, jeho riadky `aaa ... default` už menujú vašu skupinu RADIUS (napríklad
  `group ISE`). Riadok účtovania nižšie **nahradí** váš súčasný riadok `aaa accounting dot1x default`: uveďte skupinu (skupiny),
  ktorú menuje dnes, a potom `G-DENIS`. Na takom switchi nepíšte riadky `aaa authentication dot1x` ani `aaa authorization network`
  z laboratórneho bloku: nahradili by vaše zoznamy prihlasovacích metód.

Pracujte teda so záchrannou sieťou (`reload in 15`: ak ho nezrušíte, switch sa po 15 minútach vráti k uloženej konfigurácii),
najprv si zaistite fungovanie vlastného prihlásenia a ukladajte, až keď funguje druhé prihlásenie.

```
! --- 0. Look first; change nothing yet
show version
show running-config | include aaa|radius|dot1x|username|login
!     Note the group your "aaa accounting dot1x default" line names today (below: G-RADIUS).
!
! --- 1. Safety net: unless cancelled, the switch reloads its SAVED configuration in 15 minutes.
!     Answer "no" if it asks to save. Never "write memory" until step 5.
reload in 15
configure terminal
!
! --- 2. ONLY on a switch that does not have "aaa new-model" yet: keep your own login working first.
!     Skip the username line if a local administrator already exists.
username <local admin> privilege 15 secret <a password of your own>
aaa new-model
aaa authentication login default local
aaa authorization exec default local
!
! --- 3. DENIS as one more ACCOUNTING server. Nothing here changes who may sign in.
radius server DENIS
 address ipv4 192.0.2.20 auth-port 1812 acct-port 1813
 key <secret of the DENIS source, 16 characters or more>
 exit
ip radius source-interface Vlan10
aaa group server radius G-DENIS
 server name DENIS
 exit
!     This line REPLACES your current "aaa accounting dot1x default" line: name the group(s) it names today, then G-DENIS.
aaa accounting dot1x default start-stop broadcast group G-RADIUS group G-DENIS
aaa accounting update newinfo periodic 15
end
!
! --- 4. Check, from a SECOND session (a new SSH login) before closing this one:
!     you can still log in; "show aaa servers" lists DENIS; DENIS Health shows accepted records.
!
! --- 5. Only when all of step 4 is fine:
reload cancel
write memory
```

**Iba pre laboratórny switch, ktorý ešte nerobí 802.1X** (toto použil laboratórny beh majiteľa; nikdy na switchi, ktorého
porty už prihlasujú ľudí): v tom istom okne `reload in 15`, po kroku 2 a pred krokom 3, pridajte svoj server
RADIUS a zapnite 802.1X, pričom skúšobný port nastavte do otvoreného režimu, aby prevádzka tiekla, aj keď prihlásenie zlyhá:

```
radius server MY-RADIUS
 address ipv4 192.0.2.10 auth-port 1812 acct-port 1813
 key <secret of your RADIUS server>
 exit
aaa group server radius G-RADIUS
 server name MY-RADIUS
 exit
aaa authentication dot1x default group G-RADIUS
aaa authorization network default group G-RADIUS
radius-server vsa send accounting
dot1x system-auth-control
interface GigabitEthernet1/0/10
 authentication open
 authentication port-control auto
 mab
 exit
```

| Riadok | Čo robí | Ako isté |
|---|---|---|
| `reload in 15` / `reload cancel` | Záchranná sieť: ak ju nezrušíte, switch po 15 minútach znovu načíta uloženú konfiguráciu, čím zruší každý neuložený riadok. | zdokumentované (referencia príkazov Cisco IOS); použité v laboratóriu majiteľa 2026-11-18 (overené) |
| `aaa authentication login default local` (s lokálnym `username`) | Udrží vzdialené prihlásenie funkčné cez lokálneho používateľa, keď je zapnuté `aaa new-model`. | zdokumentované (sprievodca konfiguráciou AAA pre Cisco IOS); použité v laboratóriu majiteľa 2026-11-18; že switch zachoval vzdialené prihlásenie, je najlepší odhad (nezaznamenané) |
| `aaa authorization exec default local` | Lokálny používateľ s oprávnením 15 sa po prihlásení dostane do privilegovaného režimu. | najlepší odhad (zdokumentované príkaz, v laboratórnom behu nepoužitý) |
| `aaa accounting dot1x default start-stop broadcast group G-RADIUS group G-DENIS` | Posiela každý Start, Interim a Stop prvému serveru **každej** skupiny, takže ho dostane aj váš server RADIUS, aj DENIS. | zdokumentované (referencia príkazov Catalyst 2960-X 15.2(2)E: `broadcast`); prijaté a zachované na 15.2(7)E4 a Start a Stop dorazili do DENIS, 2026-11-18 (overené); že ich v tom behu dostal aj server RADIUS: najlepší odhad |
| DENIS iba v `G-DENIS`, nikdy v riadkoch `aaa authentication` ani `aaa authorization` | DENIS sa nikdy nepýta na prihlásenie. | najlepší odhad, že switch s nebežiacim DENIS prihlasuje klientov ako predtým; položka na skúšobný stôl |
| `aaa accounting update newinfo periodic 15` | Priebežný záznam každých 15 minút: podľa neho DENIS vie, že relácia stále trvá. Priebežný interval zdroja v DENIS nastavte na 900 sekúnd, aby sa zhodoval. | zdokumentované (referencia príkazov IOS, minúty, predvolene vypnuté); overené na 2960-X, IOS 15.2(7)E4 (2026-11-18): pri 1 minúte dorazil do DENIS záznam približne každú minútu; že nový interval platí iba pre reláciu otvorenú po zmene: najlepší odhad z toho behu |
| `radius-server vsa send accounting` | Umožňuje switchu vkladať do účtovacích záznamov atribúty Cisco (id audítorskej relácie). | zdokumentované (sprievodca nasadením 802.1X od Cisco); na 2960-X, IOS 15.2(7)E4 sa nezachovalo (po zadaní chýbalo v bežiacej konfigurácii; najlepší odhad: predvolene zapnuté) |
| `ip radius source-interface Vlan10` | Prinúti switch posielať z adresy toho rozhrania. Musí to byť adresa, ktorú ste v DENIS uviedli ako zdroj, inak sa každý záznam zahodí ako *not listed* (neuvedený). Napíšte ho **pred** blokmi `aaa group server radius` (alebo skupinu najprv opustite cez `exit`): keď je napísaný hneď za riadkami skupiny, switch ho vezme ako príkaz tej skupiny. | overené na 2960-X, IOS 15.2(7)E4, 2026-11-18 (prijaté; poradie záleží tak, ako je opísané) |
| `radius server …` / `address ipv4 … acct-port 1813` / `key`, `aaa group server radius`, `aaa new-model`, `dot1x system-auth-control` | Bežná konfigurácia RADIUS a 802.1X. | overené na 2960-X, IOS 15.2(7)E4, 2026-11-18 (prijaté a zachované v bežiacej konfigurácii) |
| Riadky portu (`authentication port-control auto`, `dot1x pae authenticator`, `mab`) | 802.1X na porte. Na switchi, ktorý 802.1X používa, už sú. | `authentication port-control auto` a `mab` (s `authentication open`) overené na 2960-X, IOS 15.2(7)E4, 2026-11-18; `dot1x pae authenticator` najlepší odhad (v tom behu nepoužité) |

Najprv cez `show version` skontrolujte, že obraz je LAN Base alebo vyšší (802.1X nie je v LAN Lite: najlepší odhad). Overený
switch je WS-C2960X-48TS-L (že prípona L znamená LAN Base, je najlepší odhad).

## Výsledok z laboratória 2026-11-18

Prvý beh na skutočnom vybavení v laboratóriu majiteľa: Cisco Catalyst WS-C2960X-48TS-L, IOS 15.2(7)E4; FreeRADIUS 3.2.6
(Docker) prijímajúci MAC authentication bypass zo switcha; DENIS 4.6.0 prijímajúci na UDP 1813 z jedného zdroja druhu
*Prístupové zariadenie*. Overené: switch poslal Accounting Start a Stop pre prihlásenie MAB (2 Start, 1 Stop po
opätovnom zapojení kábla) a DENIS ich uložil; *Sieť, Prihlásenia* ukázali aktívne prihlásenie MAB s menovaným prístupovým
zariadením; *Stav* ukázal 5 prijatých, 0 zahodených, 1 aktívnu a 1 ukončenú reláciu; `show aaa servers` ukázalo 4 úspešné
účtovacie transakcie a 0 zlyhaných. Switch napočítal jedno vypršanie času a jednu retransmisiu smerom k DENIS (najdlhšia odpoveď
okolo 6,2 sekundy); žiadny záznam sa nestratil. Pomalá prvá odpoveď bola s najväčšou pravdepodobnosťou záznam poslaný v medzere až piatich
sekúnd medzi *Uložiť* a otvoreným portom, zodpovedaný z retransmisie (najlepší odhad; samotná medzera sa merala na
loopback, 4,8 sekundy); 4.6.0 otvorí port hneď po uložení.
Priebežné záznamy, overené v ten istý deň: s `aaa accounting update newinfo periodic 1` (jedna minúta, nastavené na test) a novou
reláciou (kábel znova zapojený) switch posielal záznam približne každú minútu; *Stav* ich počítal (8, potom 10 prijatých),
počet relácií sa nezmenil (1 aktívna, 2 ukončené) a relácia zostala aktívna. Zmenený interval platí pre
novú reláciu, nie pre tú, ktorá je už otvorená (najlepší odhad z tohto behu: prvé minúty po zmene neukázali nič).
Nevyskúšané: 802.1X so supplicantom (EAP), topológia s preposielaním cez FreeRADIUS, priviazanie
relácie k známemu zariadeniu (laboratórny DENIS nemal žiadne zariadenia). Disconnect/CoA sa nevyskúšalo.

**Port Disconnect nie je pre účtovanie potrebný.** `aaa server radius dynamic-author` (predvolene UDP 1700 na Cisco
IOS, 3799 na väčšine iného vybavenia a v RFC 5176) je to, čo samostatný konektor [RADIUS CoA](nac/radius_coa.md) používa
na ukončenie relácie. Účtovanie do DENIS vyžaduje iba to, aby switch vedel posielať UDP na adresu, na ktorej sa počúva (zdokumentované pre
porty: RFC 5176 oddiel 3, sprievodca AAA pre Cisco IOS XE; najlepší odhad, že 2960-X používa rovnakú predvolenú hodnotu).

## Nastavenie na FreeRADIUS (preposielanie)

FreeRADIUS 3.2 vie kopírovať účtovanie do DENIS svojím dodávaným virtuálnym serverom `copy-acct-to-home-server`, ktorý číta
súbor `detail` a opakuje záznam, kým sa nezodpovie (zdokumentované: `raddb/sites-available/copy-acct-to-home-server`,
v3.2.x). Konfigurácia je rovnaká ako pri akomkoľvek inom domovskom serveri (home server): v `proxy.conf` domovský server, ktorý ukazuje na adresu,
na ktorej DENIS počúva, a povolený virtuálny server `copy-acct-to-home-server`. V DENIS pridajte adresu servera FreeRADIUS ako zdroj druhu *RADIUS server* a svoje
switche uveďte pod *Prístupové zariadenia, za ktoré môže hovoriť*. Že modul `detail` musí zapisovať presne do súboru, ktorý virtuálny
server číta, je najlepší odhad, ktorý treba overiť pri nácviku.

## Čo vidíte v konzole

* **Sieť → Prihlásenia → Nastavenie**: prepínač, adresa na počúvanie, zdroje s *Tajomstvo nastavené* alebo
  *Tajomstvo zatiaľ nie je nastavené*, stav prijímača (*Počúva na …*, *could not open …* (nepodarilo sa otvoriť)) a koľko prihlásení sa
  uchováva (overené).
* **Okno zariadenia, sekcia Sieť, blok „Sieťové prihlásenia“**: aktuálne prihlásenie a predchádzajúce: meno používateľa alebo certifikátu tak,
  ako ho prístupové zariadenie nahlásilo (alebo *Skryté*), ako sa prihlásil (802.1X alebo obídenie cez MAC adresu, s *derived* (odvodené), keď si to DENIS
  odvodil z mena používateľa), prístupové zariadenie, port alebo sieť Wi-Fi, VLAN, keď je nahlásená, odkedy,
  kedy naposledy sa o ňom niečo vedelo, prečo skončilo a *Ako isté* (*Isté*, *Pravdepodobné*, *Nejasné* s dôvodom). Hodnota, ktorú
  záznam neniesol, sa uvádza ako *Nenahlásené*, nikdy ako odhad (overené). Blok sa nezobrazuje na inštalácii, kde
  prijímač nikdy nebol nastavený.
* **Dialóg upozornenia**: jeden riadok *Prihlásené v čase upozornenia: …*, keď relácia zariadenia z upozornenia pokrýva
  čas upozornenia; otvorí blok zariadenia (overené).
* **Sieť → Prihlásenia**: každé zaznamenané prihlásenie, najnovšie zaznamenané prvé, s filtrami pre stav, lokalitu, zdroj, hardvérovú
  adresu, prístupové zariadenie a text a *Nepriradené k zariadeniu* (overené).
* **Stav**, *Monitorovanie*, riadok *Sieťové prihlásenia* (`#health/sign-ins`): prijímač, každý zdroj, posledný zaznamenaný
  záznam a počty prijatých a zahodených záznamov za poslednú hodinu (overené).

**Ako sa relácia priraďuje k zariadeniu**: iba presnou hardvérovou adresou v Calling-Station-Id voči
zariadeniam vlastnej lokality zdroja; nikdy podľa mena používateľa, názvu hostiteľa ani IP adresy. Adresa rozdelená medzi viac
než jedno zariadenie sa zobrazí ako *Môže patriť tomuto zariadeniu*; záznam bez hardvérovej adresy je *Nepriradené*.
Účtovanie nikdy nevytvorí zariadenie a nič nezapisuje do inventára (overené).

**Čerstvé alebo zastarané.** Relácia je *Aktívna*, kým záznamy prichádzajú v rámci dvojnásobku jej priebežného intervalu plus dve
minúty (24 hodín pri zdroji, ktorý priebežné záznamy neposiela). Potom je *Zastarané*, zobrazuje sa ako *naposledy zaznamenané
o …*, nikdy ako potvrdene aktívna; zastaraná relácia, o ktorej sedem dní nič neprišlo, sa ukončí ako *7 dní neprišlo nič*
(overené). Accounting-On od prístupového zariadenia (reštartovalo sa) ukončí otvorené relácie tohto zariadenia (overené).

**Dvoje hodiny (4.6.0).** „Prichádzanie“ sa meria hodinami tohto servera: kedy prišiel najnovší záznam, nie
čas, ktorý doň zapísalo vybavenie. Vlastný čas vybavenia (Event-Timestamp) iba zoraďuje záznamy jednej relácie.
Záznam, ktorého čas je o viac než 5 minút iný než hodiny tohto servera a nevysvetľuje to žiadny Acct-Delay-Time
(switch bez NTP alebo taký, ktorý sa reštartoval skôr, než mal nastavené hodiny), sa použije s časom príchodu na tomto serveri
a relácia uvádza *Pravdepodobné: časy pochádzajú z hodín DENIS, nie z prístupového zariadenia*. Prečo: s hodinami vybavenia switch
oneskorený o dve hodiny spravil každú reláciu zastaranou a po týždni ju ukončil, kým sa ešte používala, switch o rok vpredu
držal relácie *Aktívne* rok a reštartovací záznam switcha, ktorého hodiny ešte neboli nastavené, neukončil nič. Vďaka
tomuto pravidlu reštart, časy začiatku a konca, *kto bol prihlásený v čase upozornenia*, poradie zoznamu
a retencia používajú jedny hodiny (overené testami s hodinami o dve hodiny pozadu, o rok vpredu a nastavenými správne
uprostred relácie).

**Priebežný záznam z iného zariadenia (4.6.0).** Keď pre otvorenú reláciu príde priebežný záznam, ale menuje
inú hardvérovú adresu, než má relácia, relácia si ponechá svojho používateľa, adresu a port, zobrazí sa ako *Nejasné:
prišli záznamy inej hardvérovej adresy s týmto číslom relácie* a záznam sa započíta
(`interim_mismatch`); nová relácia sa nevytvorí. Prečo: switch po reštarte čísluje relácie znova od 1; ak sa stratil jeho
reštartovací záznam aj začiatok novej relácie, priebežné záznamy ďalšieho zariadenia nesú staré číslo a
prevzatím mena používateľa by sa pri zariadení ukázal nesprávny človek ako *Isté*. To isté sa robí pri záverečnom zázname, ktorý
nesedí (overené testami).

**Číslo relácie, ktoré to isté zariadenie použije znova.** Keď sa reštart nenahlásil a to isté zariadenie sa pod
starým číslom prihlási s tým istým menom používateľa, DENIS to nevie odlíšiť od zopakovaného záznamu o začiatku, kým
je stará relácia *Aktívna*: relácia zostane, ako je, a záznam o jej konci sa môže ukázať ako taký, ktorý nesedí. Keď
je stará relácia už *Zastaraná*, záznam o začiatku s novším časom prístupového zariadenia otvorí novú reláciu (overené
testami).

## Varovania stavu

Každé varovanie odkazuje na stránku nastavení. Kód je stabilný názov v `GET /api/system` (overené: `src/health.rs`).
Zdroj, ktorý je iba uvedený, kým je prijímač vypnutý, dostane riadok a žiadne varovanie.

| Kód | Kedy |
|---|---|
| `radius_listen_failed` | Prijímač nevie otvoriť svoju adresu (obsadená, nie je adresou tohto servera, `0.0.0.0` bez zaškrtnutia). Skúša to znova každých pár sekúnd. |
| `radius_bad_secret` | Zdroj za poslednú hodinu poslal 5 alebo viac záznamov, ktoré neprešli kontrolou zdieľaného tajomstva, a žiadny, ktorý by prešiel: tajomstvá sa s najväčšou pravdepodobnosťou líšia. |
| `radius_bad_authenticator` | Ako vyššie, ale iné záznamy z tej istej adresy prešli: druhé zariadenie s iným tajomstvom alebo falšované záznamy. |
| `radius_queue_full` | Za poslednú hodinu sa zahodili záznamy, pretože front do databázy bol plný. |
| `radius_rate_limited` | Za poslednú hodinu sa zahodili záznamy, pretože zdroj posielal viac než 2 000 za sekundu. |
| `radius_store_failing` | Záznamy za posledných 10 minút sa nepodarilo uložiť, takže sa nezodpovedali. |
| `radius_no_secret` | Uvedený zdroj nemá uložené tajomstvo (napríklad po obnovení): nič, čo posiela, sa nečíta. |
| `radius_unknown_source` | Za poslednú hodinu prišli 3 alebo viac paketov z adries, ktoré nie sú uvedené (adresy sa zobrazia), vrátane požiadaviek o prihlásenie z takých adries. |
| `radius_access_request` | Za poslednú hodinu prišli 3 alebo viac požiadaviek o prihlásenie z uvedeného zdroja: odstráňte DENIS z autentifikačných serverov toho vybavenia. |
| `radius_source_silent` | Zdroj s otvorenými reláciami neposlal nič dlhšie, než je jeho okno: jeho relácie zastarávajú. |
| `radius_clock` | 10 alebo viac záznamov zdroja za poslednú hodinu nieslo čas o viac než 5 minút iný než hodiny tohto servera: skontrolujte NTP. Tieto záznamy sa použijú s hodinami tohto servera (pozri *Dvoje hodiny*). |
| `radius_near_cap` | Uchovávané relácie dosahujú 90 % limitu 200 000. |
| `radius_open_limit` | Záznamy za poslednú hodinu by otvorili reláciu nad limit otvorených relácií (pozri *Retencia*): neuložili sa a neodpovedalo sa na ne. |
| `radius_disk_low` | Záznamy za poslednú hodinu, ktoré by pridali reláciu, sa neuložili a neodpovedalo sa na ne, lebo disk s databázou je takmer plný. |
| `radius_tick_stalled` | Úloha času relácií nedokončila prechod 5 minút, takže relácie sa neoznačujú ako zastarané ani neukončujú včas. |

`/metrics` pridáva `denis_radius_listening`, `denis_radius_listen_failed`, `denis_radius_packets_total`,
`denis_radius_unlisted_packets_total`, `denis_radius_queue_depth`, `denis_radius_queue_high` a
`denis_radius_source_heard_age_seconds` (overené: `src/web/system.rs`).

Prečo `radius_source_silent` potrebuje otvorené relácie (4.6.0): zdroj, ktorý nemá čo hlásiť, neposiela nič (tichý
switch v noci po poslednom záverečnom zázname). To nie je porucha a varovanie každú noc od pol hodiny po
poslednom odhlásení by ľudí naučilo ho ignorovať; riadok *Ticho* v tabuľke ho stále ukazuje. Zdroj s otvorenými
reláciami, ktorý stíchne, porucha je: jeho relácie zastarávajú. Jeden paket, ktorý môže poslať ktokoľvek bez tajomstva, nevyvolá
`radius_unknown_source` ani `radius_access_request`; nesprávne nastavené vybavenie hneď opakuje pokus, takže skutočná
chyba dosiahne 3 v priebehu sekúnd (overené testami).

## Súkromie

Záznamy menujú ľudí (mená používateľov alebo certifikátov) a ich zariadenia: to sú osobné údaje.

* **Kto vidí mená používateľov**: predvolene editori a administrátori. Administrátor môže zvoliť *Len administrátori*
  alebo *Každý, kto sa môže prihlásiť (aj čitatelia)*. Všetci ostatní vidia *Skryté* a textový filter nezhoduje mená,
  ktoré nesmú vidieť (overené).
* **API tokeny a technik MSP nikdy nevidia mená používateľov**, nech je zvolené čokoľvek (overené).
* **Kam idú**: tabuľku relácií čítajú iba stránky a API účtovania RADIUS; upozornenia, správy do kanálov,
  exporty do syslogu a SIEM, správy ani vstupy Autopilota a AI ju nečítajú (overené prehľadaním zdrojového kódu
  na každého čitateľa tabuľky; žiadny automatický test to nestráži).
* Relácie zariadenia sa vymažú spolu so zariadením a jeho lokalitou a zmažú sa spolu s inventárom (overené). V zálohe
  databázy sú rovnako ako zvyšok databázy (najlepší odhad).
* Pred zapnutím to povedzte používateľom alebo zodpovednej osobe pre ochranu údajov.

## Retencia

Ukončené relácie sa predvolene uchovávajú 30 dní (1 až 365, pod *Uchovávať ukončené prihlásenia toľko dní*) a nad 200
000 riadkov idú prvé najstaršie ukončené bez ohľadu na vek. Otvorené relácie sa nikdy neorezávajú; po siedmich dňoch
ticha sa samy ukončia. Ich počet je obmedzený (4.10.1): najviac 50 000 otvorených relácií jedného zdroja a 150 000
spolu, aby žiadny zdroj nemohol zaplniť tabuľku na úkor ostatných. Záznam, ktorý by otvoril ďalšiu, sa neuloží a
neodpovie sa naň, takže ho zariadenie pošle znova; záznamy relácií, ktoré DENIS už pozná, prejdú vždy. To isté platí
pre každý záznam, ktorý by pridal reláciu, kým je disk s databázou takmer plný (overené testami). Hodinový prechod
retencie zmaže naraz najviac 10 000 riadkov podľa veku; riadky nad limitom 200 000 majú vlastný rozpočet, takže
tabuľka je po každom prechode späť na svojom limite, koľkokoľvek relácií sa za hodinu skončí (4.6.0); riadok
nastavení, ktorý sa nedá prečítať, v tú hodinu nezmaže nič (overené). Veľkosť: pri strope asi 90 MB (najlepší odhad: asi
450 bajtov na riadok s indexmi).

## Limity

* **UDP a MD5.** RFC 2866 nemá ochranu pred opätovným poslaním skopírovaného záznamu a jeho autentifikátor je MD5 hash
  so zdieľaným tajomstvom (zdokumentované). DENIS si počas behu programu pamätá posledných 8 192 záznamov každého zdroja
  (4.10.1), takže kópia niektorého z nich nič nezmení. Niekto na ceste môže prehrať starší záznam: môže spraviť
  ukončenú reláciu zdanlivo otvorenou, kým nezastará, alebo kópiou záznamu, ktorý prístupové zariadenie posiela pri
  reštarte, zavrieť v zozname jeho otvorené relácie až do ich ďalšieho záznamu; nemôže prinútiť DENIS nič zmeniť v
  sieti a skopírované prihlásenie sa neberie ako dôkaz, že požiadavka na ukončenie relácie zabrala, lebo jeho vlastný
  čas sa nepoužije. Prístupové zariadenie bez NTP preto taký dôkaz tiež nikdy nedá. Niekto, kto sfalšuje uvedenú
  adresu, môže vyčerpať rozpočet toho zdroja, takže pravé záznamy sa zahodia a pošlú znova. Slabé tajomstvo sa dá
  uhádnuť offline z jedného zachyteného záznamu. Účtovanie držte v sieti správy a použite dlhé náhodné tajomstvo.
* **Medze.** 2 000 záznamov za sekundu na zdroj (nárazovo 4 000), front 4 096 záznamov, pakety najviac 4 096
  bajtov (zdokumentované: RFC 2865 oddiel 3). Nad tým sa záznamy zahadzujú a počítajú a vybavenie ich pošle
  znova (overené).
* **Čo posiela skutočný switch, sa ešte nevie.** Ktoré atribúty Catalyst vkladá do svojich záznamov Start, Interim a Stop,
  ako zapisuje hardvérovú adresu, či posiela Event-Timestamp, Framed-IP-Address, VLAN alebo
  spôsob prihlásenia: všetko najlepší odhad, kým sa neoverí na skúšobnom stole. Každý atribút je v DENIS voliteľný a konzola hovorí, čo
  nebolo nahlásené.
* **Vysoká dostupnosť**: prijímač beží iba na vedúcom uzle; vybavenie musí posielať na adresu, ktorá ide
  za vedúcim (najlepší odhad, že nič viac netreba; na dvojici netestované).
* Neznáme atribúty a výrobcovia sa preskočia a započítajú, nikdy sa neodmietnu (overené).

Viac o bezpečnosti prijímača v [Bezpečnosť](security.md#prijímač-účtovania-radius-460-experimentálny) a o jeho
prevádzke (protokoly, obnovenie, retencia) v [Prevádzke](operations.md#prijímač-účtovania-radius-460-experimentálny).
Cesty sú v [referencii API](api.md#účtovanie-radius).

<!-- source-sha256: ab246294e300c298237e1cdd94a9ea3690199ea8998b33259e31e7a0301bcdcd -->
