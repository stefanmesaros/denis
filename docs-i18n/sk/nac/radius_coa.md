# Vynucovanie: RADIUS Change of Authorization / Disconnect, RFC 5176 (CoA)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/radius_coa.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa RFC 2865, 2866, 2869 a 5176 a skontrolované proti simulovanému prístupovému zariadeniu cez UDP vo vlastných testoch DENIS. Nikdy to nebežalo proti skutočnému bezdrôtovému kontroléru, switchu, Cisco ISE, Aruba ClearPass ani FreeRADIUS. Nič z toho nie je uvedené ako validované na hardvéri.

Laboratórne použitie: ukončenie relácie (akcia tohto konektora spred 4.1) je povolené len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Je to „blokovanie“ spred 4.1 pod novým menom, preto druhý prepínač pre nové akcie netreba. Uvoľnenie funguje vždy. *Ukončiť toto prihlásenie do siete* je nová akcia, preto potrebuje **oba** prepínače: tento a *Povoliť experimentálne akcie (laboratórne použitie)*.

Okrem vlastných odmietnutí tohto konektora prechádza každá akcia cez neho spoločnými ochranami DENIS, a to skôr, než sa čokoľvek odošle: lokálna slučka, nešpecifikované, všesmerové a multicastové adresy, samotný DENIS, brána a adresa alebo MAC v otvorenom upozornení `arp_conflict` sú odmietnuté a zoznam, ktorý DENIS nedokáže prečítať, akciu odmietne.

**Protokol, nie jeden výrobca.** DENIS sa rozpráva s čímkoľvek, čo už reláciu overilo: s bezdrôtovým kontrolérom, switchom s RADIUS, Cisco ISE, Aruba ClearPass, FreeRADIUS alebo čímkoľvek iným, čo implementuje RFC 5176.

## Čo ktorá akcia robí a čo nerobí

| Akcia | Čo DENIS robí | Čo nerobí |
|---|---|---|
| **Ukončiť relácie** (`radius_disconnect`) | Pošle jeden **Disconnect-Request** cez UDP prístupovému zariadeniu, ktoré reláciu overilo, a prečíta jeho odpoveď. | Ukončí **jednu reláciu** a na zariadení nič nezanechá. Zariadenie sa môže hneď znova prihlásiť a o tom, čo mu potom dá vlastná politika prístupového zariadenia, DENIS nerozhoduje. **Nie je to blokovanie.** |
| **Ukončiť toto prihlásenie do siete** (`radius_disconnect_session`, od 4.10.0) | Pošle jeden **Disconnect-Request** pre **jedno zaznamenané prihlásenie** zariadenia ([RADIUS accounting](../radius-accounting.md)) a potom čaká na vlastný záznam prístupového zariadenia o konci. Pozri [nižšie](#ukončiť-toto-prihlásenie-do-siete-jedna-zaznamenaná-relácia). | Ako vyššie: jedna relácia, na zariadení nič nezostane, nie je to blokovanie. Nikdy automaticky: žiadne pravidlo ani Autopilot ju nepoužíva. |
| Zablokovať zariadenie | **Nepodporované.** RADIUS Disconnect ukončí reláciu. Nie je to blokovanie. | |
| Zablokovať spojenie | **Nepodporované.** RADIUS nevie filtrovať prevádzku. | |
| Karanténa | **Nepodporovaná.** Karanténu cez CoA server RADIUS pri ďalšom prihlásení uplatní znova. Skutočná karanténa patrí do vášho servera politík (ISE, ClearPass, FreeRADIUS). | |
| Vypnúť port | **Nepodporované.** RADIUS neovláda žiadny port switcha. | |

**CoA-Request podľa RFC 5176 nie je postavený.** Mení atribúty relácie bez jej ukončenia, napríklad aby ju presunul do karanténnej VLAN. Atribúty, ktoré to robia, sú špecifické pre výrobcu (Cisco `Filter-Id` a AV-páry, VSA od Aruba a HPE), potrebujú ACL alebo VLAN, ktorá už na prístupovom zariadení existuje, a server RADIUS pri ďalšom overení znova uplatní vlastnú politiku. Postaviť to tu by znamenalo dať konektor jedného výrobcu pod značku „protokol, nie jeden výrobca“. Ak to potrebujete, patrí to do vlastného konektora výrobcu alebo do vášho servera politík.

### Nie je čo vracať

Disconnect nemá vrátenie a na zariadení nezanecháva žiadny stav. Preto:

* jeho **trvanlivosť je nulová**: na zariadení nič nezostane;
* záznam sa zavrie ako **dokončený**, hneď ako prístupové zariadenie potvrdí (Disconnect-ACK); nemá čas konca a úloha vypršania nemá čo robiť;
* **uvoľnenie nič neposiela** a nemá čo obnovovať. Na ceste akcií sa dokončená akcia uvoľniť nedá („nie je aktívna“). Stará požiadavka *Odblokovať…* bola vyradená vo verzii 4.9.0 (`410 retired`); záznam starej cesty sa zatvára cez *Vyriešené ručne…*, ktoré tiež žiadny paket neposiela.

## Ukončiť toto prihlásenie do siete: jedna zaznamenaná relácia

**Experimentálne, na skutočnom zariadení nikdy nespustené.** Vďaka [RADIUS accounting](../radius-accounting.md) DENIS vie, akú reláciu má zariadenie na prístupovom zariadení. Tlačidlo **Ukončiť toto prihlásenie do siete…** pri aktuálnom prihlásení v okne zariadenia (*Sieťové prihlásenia*) otvorí obvyklý plán pre presne túto reláciu. Tlačidlo sa zobrazí len vtedy, keď platí všetko nižšie a smiete to urobiť.

**Kedy DENIS odmietne (a nič nepošle).** Kontrola prebieha v pláne, znova pri použití a ešte raz v tom istom kroku, ktorý označí reláciu tesne pred paketom:

| Kód | Význam |
|---|---|
| `session_not_current` | Prihlásenie skončilo, alebo ho prístupové zariadenie neohlásilo v jeho časovom okne; alebo je prijímač vypnutý alebo zdroj odstránený. |
| `session_unclear` | Jeho záznamy si odporujú (napríklad záznam Interim iného zariadenia pod tým istým číslom). |
| `session_not_this_device` | Nie je svojou hardvérovou adresou priradené presne k tomuto jednému zariadeniu. |
| `session_incomplete` | Prístupové zariadenie neposlalo číslo relácie a Calling-Station-Id, ktoré by DENIS mal presne tak, ako boli poslané. |
| `nas_mismatch` | Adresa NAS konektora nie je prístupové zariadenie, ktoré prihlásenie ohlásilo. Za prostredníkom (napríklad FreeRADIUS) sa počíta NAS-IP-Address zo záznamu, nie prostredník. |
| `session_changed` | Od plánu sa z nej stala iná relácia: iné číslo, používateľ, zariadenie alebo prístupové zariadenie. |
| `disconnect_pending` | DENIS už o ukončenie tohto prihlásenia požiadal a tá akcia je stále otvorená. |
| `protected_connector` | Jej hardvérová adresa, meno používateľa, adresa alebo číslo relácie sú na zozname konektora s cieľmi, ktoré sa nikdy neodpájajú. |
| `session_needed`, `session_value`, `session_unreadable` | Požiadavka neuvádza reláciu, alebo prináša napísanú hodnotu; alebo DENIS nedokázal prečítať vlastné záznamy. |

Spoločné ochrany DENIS (brána, samotný DENIS, zoznam Nezasahovať a podobne) platia ako pri každej akcii.

**Čo sa posiela.** Acct-Session-Id a Calling-Station-Id presne tak, ako ich zapísalo prístupové zariadenie, NAS-IP-Address, keď ju záznam má ako IPv4, Event-Timestamp a podpísaný Message-Authenticator. Dve políčka v nastaveniach konektora, obe predvolene vypnuté, pridávajú Cisco *audit-session-id* a User-Name. Prístupové zariadenie musí nájsť reláciu, ktorá sa zhoduje so všetkými (zdokumentované: RFC 5176, časť 3). Plán vymenúva atribúty; povie, že sa User-Name posiela, nikdy aký.

**Potvrdenie nie je dôkaz.** Po Disconnect-ACK DENIS až 10 sekúnd hľadá jednu z týchto vecí a len ony robia akciu **dokončenou**:

* vlastný záznam Stop prístupového zariadenia o tejto relácii, v čase požiadavky alebo po nej (povolený je rozdiel hodín 5 sekúnd; až 5 minút, keď DENIS záznam dostal po požiadavke);
* záznam Start novej relácie tej istej hardvérovej adresy na tom istom prístupovom zariadení po požiadavke.

Inak je akcia **nepotvrdená**: „Prístupové zariadenie požiadavku potvrdilo, ale koniec relácie ešte nenahlásilo.“ Keď záznam príde neskôr, akcia sa sama stane dokončenou. Ak prístupové zariadenie reláciu hlási ďalej, akcia to povie. Po 10 minútach bez dôkazu sa záznam zavrie ako nikdy nepotvrdený. Disconnect-NAK znamená **zlyhalo**, ticho alebo odpoveď, ktorá nie je pravá, znamená **nepotvrdené**; opakovania a odpovede sú rovnaké ako nižšie. Relácia, ktorá len stíchla, prístupové zariadenie, ktoré sa reštartovalo, ani relácia, ktorú DENIS sám zavrel ako vypršanú, nedokazujú nič. Ak hodiny prístupového zariadenia meškajú o viac ako 5 sekúnd, samotné nové prihlásenie sa nepočíta ako dôkaz a akcia môže zostať nepotvrdená: nechajte zapnuté NTP.

**Uvoľnenie nič neposiela** a záznam zavrie; prihlásenie sa potom môže skúsiť znova.

**Súkromie.** Meno používateľa relácie sa zapisuje do položky auditného záznamu požiadavky (`nac.radius_coa.session_disconnect`) a nikam inam: nie do plánu, záznamu akcie, jej krokov ani oznámenia.

## Druhá metóda nemá údaje o relácii, preto plán hovorí, čo posiela

*Ukončiť relácie* (`radius_disconnect`) nepoužíva **žiadne údaje o relácii z RADIUS**, ani keď DENIS prijíma accounting. Disconnect-Request musí reláciu pomenovať atribútom, ktorý prístupové zariadenie zaznamenalo, preto ju DENIS pomenúva **jedným atribútom**, tým, ktorý je v konektore nastavený ako *atribút relácie*:

| Atribút relácie | Posiela sa ako | Odkiaľ DENIS hodnotu berie |
|---|---|---|
| `calling_station_id` | Calling-Station-Id (31) | **MAC adresa** zariadenia, zapísaná vo formáte nastavenom v *Formát adresy MAC v Calling-Station-Id* (predvolene `dash_upper` `AA-BB-CC-DD-EE-FF`, `dash_lower`, `colon_upper`, `colon_lower`, `dot_lower` `aabb.ccdd.eeff`, `plain_lower`). Použite formát, ktorý zaznamenáva vaše prístupové zariadenie; porovnáva atribút tak, ako ho uložilo. |
| `framed_ip_address` | Framed-IP-Address (8) | **IPv4 adresa** zariadenia |
| `user_name` | User-Name (1) | **napíšete ju vy** (DENIS nepozná meno používateľa zariadenia) |
| `acct_session_id` | Acct-Session-Id (44) | **napíšete ju vy** (DENIS nepozná accountingovú reláciu) |

* Napísaná hodnota je `params.value` akcie (API) a posiela sa presne tak, ako je napísaná. Bez nej sú `user_name` a `acct_session_id` **odmietnuté s dôvodom** a nič sa nepošle. Pri `calling_station_id` a `framed_ip_address` akcia zo zariadenia žiadnu napísanú hodnotu nepotrebuje.
* Každý paket nesie aj **NAS-IP-Address** (len keď ju konektor nastaví) a **Message-Authenticator** podpísaný zdieľaným tajomstvom. Nič iné.
* **Plán** vymenúva presne toto: Disconnect-Request, adresu a port prístupového zariadenia, atribút a jeho hodnotu, NAS-IP-Address, počet pokusov a čakanie a to, že nie je čo vracať. Zdieľané tajomstvo sa nikdy neukáže.
* Prístupové zariadenie, ktoré reláciu s touto hodnotou nemá, odpovie Disconnect-NAK (`Session Context Not Found`, 503): akcia potom **zlyhá** s touto príčinou a nič sa nezmenilo.

## Opakovania a odpovede

Jedno odoslanie cez UDP, potom najviac **5** ďalších pokusov **toho istého** paketu (rovnaký Identifier: opakovaný prenos, nie nová požiadavka), pričom každý čaká najviac **30 sekúnd** (nastavenia: *Opakovania* 0 až 5, *Timeout* 100 až 30000 ms). Čakanie je ohraničené a nikdy nie je neobmedzené.

* **Disconnect-ACK**: relácia bola ukončená. Dokončené.
* **Disconnect-NAK**: prístupové zariadenie odmietlo. Zlyhalo, s jeho Error-Cause v správe. Neopakuje sa. Od 4.5 NAK
  s Error-Cause 503 (Session Context Not Found), ktorý odpovedá na **znova poslanú** kópiu, znamená **nepotvrdené**, nie zlyhalo:
  prvá kópia mohla reláciu ukončiť a jej odpoveď sa stratila.
* **Podpísané odpovede** (od 4.1.3): keď odpoveď nesie Message-Authenticator, musí sa zhodovať so zdieľaným tajomstvom, inak sa odpoveď berie ako nepravá (**nepotvrdené**). Odpoveď **bez** neho sa prijíma len podľa jej Response Authenticator, lebo mnohé prístupové zariadenia odpovede nepodpisujú; kontrola podpisu teda chráni len pred sfalšovanou podpísanou odpoveďou. Ak vaše prístupové zariadenie podpisuje každú odpoveď, zaškrtnite **Vyžadovať podpísanú odpoveď (Message-Authenticator)**: nepodpísaná odpoveď sa potom tiež berie ako nepravá. Od 4.1.4 si DENIS pre každý konektor aj pamätá, že zariadenie už podpísalo odpoveď: odvtedy sa nepodpísaná odpoveď berie ako nepravá bez akéhokoľvek zaškrtnutia, takže nikto na ceste nemôže podstrčiť nepodpísanú. Zariadenie, ktoré nikdy nepodpisuje, funguje ako predtým. Ak zariadenie naozaj prestalo podpisovať (nový firmvér, iné zariadenie na tej istej adrese), zaškrtnite **Moje prístupové zariadenie prestalo podpisovať odpovede**: nepodpísané odpovede sa znova prijímajú.
* **Žiadna použiteľná odpoveď po všetkých pokusoch**, alebo odpoveď, ktorej autentifikátor nezodpovedá tajomstvu: **nepotvrdené**. DENIS nevie, či prístupové zariadenie konalo. Odpoveď, ktorá neprejde kontrolou autentifikátora, sa nečíta a neopakuje (znamená to nesprávne tajomstvo alebo odpoveď, ktorá nie je z nakonfigurovaného zariadenia).
* Keď je plán odmietnutý, keď je laboratórny prepínač vypnutý alebo keď chýba hodnota relácie, neposiela sa vôbec nič.

**Každá kópia sa najprv opýta kontrolného bodu (4.6.0).** Prvý paket a každý opakovaný prenos odchádzajú len s lístkom povolenia
brány pre túto akciu a lístok sa tesne pred kópiou znova pýta, či je tento DENIS stále ten, ktorý smie konať (prenájom
vysokej dostupnosti). Ak nie je, nič sa nepošle: pred prvou kópiou akcia zlyhá s „DENIS sent nothing to the device“;
medzi dvoma kópiami sa zastaví a je **nepotvrdená**, lebo prvá kópia mohla reláciu ukončiť. Nič iné sa tým nemení:
rovnaký paket, rovnaké pokusy, rovnaké odpovede (zdokumentované; skontrolované testami proti simulovanému prístupovému
zariadeniu a prehľadávaním zdrojového kódu, nie na skutočnom zariadení).

## Nastavenie

1. Na prístupovom zariadení zapnite **RFC 5176 Dynamic Authorization** (CoA / Disconnect) pre adresu DENIS a poznačte si jeho počúvajúci port (UDP 3799, na niektorých 1700) a **zdieľané tajomstvo**, ktoré má DENIS používať. Prístupové zariadenie musí od DENIS prijímať Disconnect-Request **[verify per vendor]**.
2. Rozhodnite, ktorý atribút identifikuje reláciu na vašom prístupovom zariadení: **User-Name**, **Calling-Station-Id** (na väčšine MAC adresa), **Acct-Session-Id** (najpresnejší, ale DENIS ho nepozná) alebo **Framed-IP-Address**. Uprednostnite `calling_station_id` alebo `framed_ip_address`: tie DENIS vie vziať zo zariadenia.
3. *Sieť → Sieťové prvky* → **RADIUS CoA** → **Pridať…**: **adresa NAS** (obyčajná IP adresa, nie meno hostiteľa), **port**, voliteľná **NAS-IP-Address**, **zdieľané tajomstvo** (zapečatené tajomstvo), **atribút relácie**, **formát adresy MAC**, ciele, ktoré sa nikdy neodpájajú (samotný DENIS, vaše riadiace zariadenia; MAC adresy sa porovnávajú bez ohľadu na použitý oddeľovač), **timeout** a **počet opakovaní** a či musí byť každá odpoveď podpísaná.

## Osirelé objekty a tajomstvo

Disconnect nevytvára na prístupovom zariadení žiadny objekt, takže nie je čo vypisovať ani odstraňovať. **Zdieľané tajomstvo** sa číta zo šifrovaného úložiska tajomstiev len pre jednu akciu a nikdy sa nezapisuje do účtovnej knihy, auditného záznamu, kroku ani oznámenia.

## Čo je overené

Len proti simulovanému prístupovému zariadeniu v `src/nac_radius_coa/orch_tests.rs` (a testy autentifikátorov v `src/nac_radius_coa.rs`, ktoré kontrolujú HMAC-MD5 z RFC 2202 a ručne odvodený Request a Response Authenticator): Calling-Station-Id v každom formáte, Framed-IP-Address, napísané User-Name a Acct-Session-Id; odmietnutie, keď DENIS nemá hodnotu atribútu, pri zariadení bez MAC alebo bez IPv4 adresy a pri chránenej hodnote; tvrdenie plánu o tom, čo sa posiela; NAK s príčinou, ticho po ohraničených rovnakých pokusoch, opakovaný stratený prvý paket, odpoveď s nesprávnym tajomstvom; uvoľnenie, ktoré nič neposiela; tajomstvo v žiadnom riadku, kroku ani auditnej položke; laboratórne odmietnutia, ktoré neposielajú žiadne pakety; každá nepodporovaná akcia odmietnutá bez paketov; vytvárajú sa vždy len Disconnect-Requesty. **Na žiadnom skutočnom prístupovom zariadení neoverené.**

*Ukončiť toto prihlásenie do siete* (`src/nac_radius_coa/session_tests.rs`, `src/radius/target_tests.rs`, `src/radius/confirm_tests.rs`): paket bajt po bajte proti referencii vypočítanej mimo DENIS, každé odmietnutie bez paketov, relácia, ktorá sa zmení medzi plánom a použitím, každá odpoveď s accountingovým záznamom aj bez neho, neskorý záznam, stratený prenájom vysokej dostupnosti, uvoľnenie a to, že meno používateľa je len v auditnom zázname. **Na žiadnom skutočnom prístupovom zariadení neoverené**: či prijíma tieto atribúty spolu, či po Disconnect pošle záznam Stop a s akou príčinou.

Správanie, ktoré je neovereným faktom o výrobcovi (označené **[verify]**):

* Či dané prístupové zariadenie vyžaduje Message-Authenticator (DENIS ho posiela vždy) a či prijíma Disconnect-Request pre atribút, ktorý ste zvolili.
* Ako výrobca zapisuje Calling-Station-Id (preto nastavenie formátu) a či ho porovnáva bez rozlišovania veľkosti písmen.
* Či prístupové zariadenie pri Disconnect-ACK reláciu naozaj zhodí a ako dlho trvá, kým sa supplicant znova overí.
* IPv6: NAS-IPv6-Address (RFC 3162) nie je implementovaný, takže NAS-IP-Address je len IPv4. Framed-IP-Address je len IPv4.

## Obmedzenia

* Prechodné: ukončí jednu reláciu; zariadenie sa môže hneď znova prihlásiť.
* Jedno prístupové zariadenie na inštanciu konektora.
* MAC adresa vo formáte, ktorý prístupové zariadenie nerozpozná, nepomenúva žiadnu reláciu; NAK to povie.
* Ak chcete klienta udržať vonku natrvalo, odmietnite ho v politike svojho servera RADIUS; platí to aj pre bezdrôtový kontrolér Cisco Catalyst 9800 ([konektor Catalyst 9800](ciscowlc.md) tiež len ukončí reláciu a žiadne blokovanie nezapisuje).

## Prihlasovacie údaje

Jedno zdieľané tajomstvo RADIUS (`nac.radius_coa.shared_secret`) v šifrovanom úložisku tajomstiev.

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Formát adresy MAC v Calling-Station-Id (dash_upper, dash_lower, colon_upper, colon_lower, dot_lower alebo plain_lower)**: Ako DENIS zapisuje MAC adresu zariadenia do Calling-Station-Id, keď ukončujete reláciu zo zariadenia. Vaše prístupové zariadenie porovnáva atribút tak, ako ho zaznamenalo, preto použite jeho formát: AA-BB-CC-DD-EE-FF je dash_upper (predvolený), aabb.ccdd.eeff je dot_lower. Hodnota, ktorú napíšete sami, sa posiela presne tak, ako je napísaná.
- **Vyžadovať podpísanú odpoveď (Message-Authenticator)**: Zaškrtnite to, keď váš switch alebo prístupový bod podpisuje každú odpoveď Message-Authenticatorom. DENIS potom berie nepodpísanú odpoveď ako sfalšovanú, takže nikto na ceste nemôže ohlásiť reláciu ako ukončenú. Keď je vypnuté, nepodpísaná odpoveď sa prijíma.
- **Moje prístupové zariadenie prestalo podpisovať odpovede**: Keď váš switch alebo prístupový bod raz podpísal odpoveď, DENIS očakáva, že každá neskoršia bude podpísaná, a nepodpísanú berie ako sfalšovanú. Zaškrtnite to len vtedy, keď zariadenie naozaj prestalo podpisovať (nový firmvér, iné zariadenie na tej istej adrese): nepodpísané odpovede sa znova prijímajú, kým jednu nepodpíše: prvá podpísaná odpoveď potom políčko znova odškrtne (auditované ako `nac.radius.signing_resumed`). Nasmerovanie konektora na iné prístupové zariadenie alebo jeho odstránenie zabudne, že to staré podpisovalo.
- **Posielať aj Cisco audit session ID**: Len pre *Ukončiť toto prihlásenie do siete*. Zaškrtnite to, keď prístupové zariadenie Cisco odpovie, že reláciu nenašlo (Error-Cause 503). DENIS potom pridá `audit-session-id`, s ktorým bolo prihlásenie ohlásené, ak nejaké bolo.
- **Posielať aj meno používateľa**: Len pre *Ukončiť toto prihlásenie do siete*. Zaškrtnite to, keď vaše prístupové zariadenie chce v Disconnect-Request User-Name. DENIS pridá meno, s ktorým bolo prihlásenie ohlásené; meno dlhšie, než DENIS uchováva v celosti, akciu namiesto toho odmietne.
- **Posielať aj čas (Event-Timestamp)** (4.10.1): Predvolene vypnuté. DENIS potom vkladá čas aj do bežného Disconnect-Request, aby ho niekto, kto si ho zaznamenal, nemohol neskôr poslať znova; pomáha to iba vtedy, keď prístupové zariadenie čas kontroluje (RFC 5176, časť 6.3). Zariadenie so zlými hodinami potom ignoruje každú požiadavku bez odpovede (akcia zostane *nepotvrdená*), preto na ňom nastavte NTP a najprv to vyskúšajte na jednom zariadení. *Ukončiť toto prihlásenie do siete* posiela čas vždy.

<!-- source-sha256: 9def2964211e316d072d426de6c992707cf4b50c1208b6fc8c196f6b41ef1cf9 -->
