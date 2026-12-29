# Riešenie problémov

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/troubleshooting.md).*

**„cannot open en0 for capture … Permission denied“**
Zachytávanie paketov potrebuje oprávnenia. Linux: `sudo setcap cap_net_raw,cap_net_admin=eip ./denis` (alebo spustite ako root /
cez jednotku systemd). macOS: nainštalujte ChmodBPF z Wiresharku alebo spustite cez `sudo`.

**„binding web UI on 127.0.0.1:8080 … Address already in use“**
Port drží iný DENIS (alebo iný program); port 8080 je obzvlášť obľúbený. Pri tejto chybe sa nič nepreberie a
do siete sa nič nepošle. Spustite DENIS na voľnom porte: `--listen 127.0.0.1:9000` (alebo `0.0.0.0:9443`,
aby bol dostupný zo siete). `ss -ltnp` (Linux) alebo `lsof -nP -iTCP -sTCP:LISTEN` (macOS) ukáže, kto port drží.
Pri službe systemd nastavte `DENIS_LISTEN` v `/etc/denis/env` a reštartujte ju ([Nasadenie](deployment.md#inštalácia-na-server-s-linuxom-trvalá-služba)).

**Neobjavujú sa žiadne zariadenia**
Skontrolujte `denis interfaces` a zadajte `--iface`. Na Wi-Fi niektoré prístupové body klientov izolujú (medzi nimi neprejde broadcast).
Pasívne objavovanie nájde len zariadenia, ktoré sa samy ohlasujú; bez `--passive-only` ostatné
do niekoľkých sekúnd nájde ARP sweep. Virtuálne a VPN rozhrania (`utun`, `docker0`) sa predvolene nesledujú.

**Zabudol som heslo správcu**
Na serveri: `denis user reset admin`. Vypíše nové jednorazové heslo.

**Konzola stále ukazuje prihlasovaciu stránku**
Relácia vypršala (12 h nečinnosti / 7 dní), odhlásila vás zmena hesla inde alebo je cookie
označené `Secure`, ale ste na obyčajnom HTTP (`--secure-cookies` vyžaduje pred sebou HTTPS). Po aktualizácii na 4.10.0
raz skončí každá relácia konzoly: za TLS má cookie relácie nový názov (`__Host-denis_session`); prihláste sa znova.
To isté platí pre prihlásenie operátora technika MSP (`__Host-denis_operator`).

**403 „unexpected Host header“** (`code: unexpected_host`)
DENIS viazaný na loopback odpovedá len na požiadavky, ktorých `Host` je `localhost`, `127.0.0.1` alebo `[::1]` (obrana
proti DNS rebindingu). Za reverzným proxy odovzdajte pôvodný `Host` (`proxy_set_header Host $host;`).

**„No traffic baseline yet“ / grafy prevádzky na Prehľade a karta OT sú prázdne**
Analýza prevádzky potrebuje `--flows` (alebo `--profile ot`) a prevádzku, ktorá dorazí ku kolektoru. Pozri
[Základné pojmy › Viditeľnosť](concepts.md#viditeľnosť-čo-sa-dá-vidieť-odkiaľ).

**Priveľa upozornení**
V rušnej sieti je to počas prvých dní normálne. Použite `--rule-weight new_destination=0.5`, zvýšte `--min-score`,
uprednostnite pravidlá na tichých zariadeniach a potvrďte, čo ste vybavili. Počas prvých 24 hodín sa nové
veci učia, neupozorňuje sa na ne.

**Zariadenie má nesprávny typ alebo OS**
Upraviť zariadenie → Typ zariadenia / Operačný systém. Vaša hodnota sa použije všade. *Prečo tento odhad* na stránke zariadenia
ukáže, čo DENIS videl.

**Každé zariadenie je dvakrát v Lokalitách (alebo v zozname zariadení „Všetky lokality“)**
Dva kolektory v tom istom segmente siete, z ktorých každý hlási tie isté zariadenia pod vlastnou lokalitou. Lokality →
*Rovnaká sieť ako…* na riadku agenta (správca; stránka Lokality to aj navrhne, keď agent vidí
väčšinu tých istých zariadení ako miestne zachytávanie) zobrazí náhľad toho, čo pripojenie urobí, a potom posiela budúce
správy agenta do miestnej lokality. Kópie, ktoré už vypísal, zostávajú pod jeho lokalitou a neaktualizujú sa, kým ich nezlúčite: v
dialógu pripojenia zaškrtnite *also merge…*, alebo pri skôr vytvorenom pripojení použite na stránke Lokality *Zlúčiť zanechané kópie…* (najprv ukáže náhľad,
beží na pozadí a vlastné úpravy kópií sa neprenášajú). Lokalita, ktorá
dostala synchronizáciu z MSP relay, sa pripojiť nedá.

**Agent sa nepripája**
Skontrolujte `denis agent-token list` (nie je zrušený?), adresu `--ingest-listen` hlavného servera a firewall, či ID
agenta zodpovedá tokenu a či agent s tokenom dosiahne `https://MASTER:8081/api/v1/ping` (a má CA hlavného servera: `--master-ca`).
Od 4.5.4 agent pri štarte tieto dva prípady rozlišuje. `the master ... rejected the token (401)` (alebo `refused
this agent (HTTP 403)`) zastaví štart: vydajte na hlavnom serveri nový token (Lokality, Pridať agenta). Rovnaká odpoveď počas
behu agenta (token medzitým zrušený) spôsobí, že hlási `collecting, the master refuses this agent since ...`: ďalej
zbiera a svoje správy drží na disku, kým ho nespustia s tokenom, ktorý hlavný server prijme. Všetko ostatné
(`collecting, master unreachable since ...` s dôvodom: názov, ktorý sa nepreloží, odmietnuté spojenie, časový
limit, chyba TLS) ho nezastaví: agent zbiera a drží správy na disku. **Chyba TLS, ktorá neodchádza**
(`certificate`, `UnknownIssuer`), znamená nesprávne alebo chýbajúce `--master-ca`, nie výpadok: agent bude zbierať
72 hodín a nič nedoručí, kým sa CA neopraví, takže si prečítajte dôvod v riadku protokolu.

**Lokalita bola odrezaná od hlavného servera: čo sa uchová a čo stratí**
Pozrite do `agent-status.json` v dátovom priečinku agenta (`/var/lib/denis-agent/` pri nainštalovanej službe) alebo do
protokolu agenta (`journalctl -u denis-agent`): `collecting, master unreachable since ...; N report(s) (X MiB) wait on disk`
sa opakuje každých desať minút. Nič sa nestratí, kým je front pod limitmi (predvolene 512 MiB,
`DENIS_AGENT_OUTBOX_MAX_MB`, a 72 hodín). Po dosiahnutí limitu protokol hovorí `report(s) waiting for the master
were dropped, oldest first`; po obnovení linky **Stav** na hlavnom serveri pomenuje lokalitu s počtom
správ a časovým rozpätím a auditný záznam má `agent.batches_dropped`. Záznamy prevádzky za to rozpätie sa
nedajú obnoviť. Po obnovení linky sa front vyprázdňuje rýchlosťou asi jednej správy za sekundu: výpadok jedného dňa sa doženie približne
za dvadsaťpäť minút (najlepší odhad podľa tempa, nemerané). Ak je disk agenta plný, protokol hovorí
`a report could not be written to the queue on disk`; agent potom drží jednu správu v pamäti, ako pred
4.5.4, kým na disku znova nie je miesto. Pozri
[Lokalita ďalej zbiera, kým je hlavný server preč](deployment.md#lokalita-zbiera-ďalej-aj-keď-je-master-preč).

**Problémy s databázou**
Obnovte poslednú zálohu cez `denis restore` alebo skopírovaním súboru presne tak, ako to opisuje [Prevádzka](operations.md#zálohovanie-a-obnova): musia zmiznúť aj dva súbory
vedľa databázy, inak obnovenú kópiu poškodia. Databázu nikdy neupravujte.

**Prihlásenie hlási „too many attempts“ alebo je účet zamknutý**
Päť nesprávnych hesiel alebo kódov z jednej adresy zamkne daný účet pre tú adresu: na 30 sekúnd, s zdvojnásobením po každých
ďalších piatich nesprávnych pokusoch, najviac na 15 minút. Adresa, ktorá sa za posledných 30 dní úspešne prihlásila, sa
cudzími nesprávnymi pokusmi nezamkne, ale tá, ktorá sa nikdy neprihlásila, áno po 25 nesprávnych pokusoch odkiaľkoľvek (čaká
na koniec zámku). 20 neúspechov z jednej adresy
za 10 minút odpovedá HTTP 429, kým okno neuplynie. Nápor prihlásení v tom istom okamihu môže odpovedať HTTP 503 s
`Retry-After`: počkajte a skúste znova. Podrobnosti: [Bezpečnosť](security.md#limity-prihlásenia-a-zablokovanie). Reštart to celé vymaže.

**Po prihlásení „passkey required“**
Správca zaviedol povinný prístupový kľúč (*Nastavenia → Prihlasovanie a zabezpečenie*) a váš účet žiadny nemá. DENIS to teraz sám
vynucuje pri každej požiadavke: pridajte prístupový kľúč v *Môj účet* a potom pokračujte. Ak sú prístupové kľúče na tejto
konzole vypnuté, požiadavka sa neuplatňuje, lebo by sa nedala splniť. Účet len s prístupovým kľúčom, ktorému správca
resetoval heslo, sa naďalej môže prihlásiť prístupovým kľúčom.

**API token zrazu vidí menej lokalít alebo prestal fungovať**
Token sa riadi účtom, ktorý ho vytvoril: prestane fungovať, kým je účet zablokovaný alebo vymazaný, nikdy neprekročí jeho
rolu a preberá nastavenia prístupu tohto účtu k lokalitám ([API](api.md#api-tokeny-pre-skripty-a-integrácie)).

**Stránka Stav hlási, že spadol analyzátor paketov alebo pretiekol buffer signálov**
Oboje znamená, že niektoré pakety sa preskočili a neanalyzovali. Uschovajte protokol služby (analyzátor pri každom páde zapíše
jeden riadok s obmedzenou frekvenciou) a nahláste to aj s časom. Plný buffer signálov zvyčajne znamená, že niečo v sieti
ju skenuje alebo zaplavuje požiadavkami DHCP. Pozri [Prevádzka](operations.md#varovania-stavu-ktoré-ukazujú-na-údaje-ktoré-nevidíte).

**Udalosti alebo prevádzka vzdialenej lokality chýbajú a Stav menuje jej agenta**
Hodiny agenta idú zle: záznamy o viac než 1 hodinu pred hlavným serverom alebo staršie než 7 dní sa zahadzujú. Zapnite tam NTP.
Údaje spred opravy ostanú chýbať.

**Zariadenie bolo vymazané a vrátilo sa ako nové**
Zariadenie, ktoré niekto zaregistroval ručne a vymazal po tom, čo ho už našlo objavovanie, sa pri ďalšom zápise vypustí zo živého
inventára (protokol hovorí „deleted from the database while discovery still had them“). Ak je stále
v sieti, uloží sa znova ako nové zariadenie. Staršie verzie v tom momente prestali zapisovať miestny inventár
až do reštartu.

**Protokol hovorí „two collectors report as agent ...“**
Dva počítače bežia s konfiguráciou a tokenom jedného agenta (skopírovaný virtuálny počítač alebo obraz). Ich zariadenia sa na
danej lokalite navzájom prepisujú. Zaregistrujte kópiu ako samostatného agenta.

**Switch vyzerá neúplne alebo zariadenie vyzerá odpojené**
Stav hovorí, že switch vrátil len časť svojich tabuliek SNMP. Tabuľka bola priveľká na prečítanie v rámci bezpečnostných limitov
(riadky, čas alebo bajty) a karta switcha ju pomenúva. Topológia tohto switcha nie je úplná.

**„DENIS could not read switch … from this server“ alebo „Strata monitorovania“ na Prehľade**
Tento server od switcha nedostal odpoveď alebo dostal chybu; **neznamená** to, že switch alebo zariadenia za ním sú
nefunkčné, a ich stav medzitým nie je známy. Riadok switcha a tabuľka *Čítania prepínačov* v Stave uvádzajú dôvod
posledného pokusu a počet neúspechov za sebou. Skontrolujte zo samotného servera DENIS (nie od svojho stola): adresu
správy switcha, komunitu na čítanie alebo používateľa SNMPv3 na čítanie a jeho heslá (po obnove sa musia zadať
znova), že switch povoľuje SNMP z adresy tohto servera, a pri switchi na vzdialenej lokalite, že tento server
má na tú adresu trasu alebo VPN a že UDP port 161 je prepustený. Po troch neúspešných čítaniach za sebou DENIS
číta switch len v každom druhom intervale; **Načítať teraz** to skúsi hneď a úspešné čítanie ho vráti na bežný
rozvrh a zatvorí oznámenie. Neúspešné **Načítať teraz** oznámenie nikdy neotvorí (pozri
[Switche](switches.md#zdravie-portov-ako-sa-switch-číta-a-čo-sa-oznamuje-460)).

**„Switch … is not read: …“ (nepovolené)**
Politika odchádzajúcich spojení tenanta nedovoľuje tomuto serveru dosiahnuť adresu switcha. Zmeňte politiku alebo
adresu; `--passive-only` ani profil OT nezastavia čítanie switcha, ktorý ste pridali.

**„Switch readings are late“**
DENIS číta switche jeden po druhom, takže pomalý switch alebo ten, ktorý neodpovedá a čaká na časový limit,
zdržiava ostatné. Stav pomenuje switch s najdlhším zdržaním. Opravte alebo pozastavte switch, ktorý neodpovedá, alebo
nastavte dlhší interval.

**Počítadlá prevádzky sú „Preskočené“**
Čítanie počítadiel trvalo dlhšie než 5 sekúnd, ktoré majú vyhradené, takže sa z daného čítania vynechali; zoznam portov
a topológia sa prečítali aj tak a ďalšie čítanie zmeria celé rozpätie. Stav varuje, keď sa to stane v 3 z
posledných 12 čítaní switcha. Zvyčajnou príčinou je switch s veľkým počtom portov alebo pomalý agent SNMP (najlepší odhad);
dlhší interval tých 5 sekúnd nemení.

**Port hovorí „Tento prepínač to neponúka“**
Switch pre port neposkytuje počítadlá bajtov, alebo len 32-bitové, ktorým DENIS pri porte rýchlejšom než
10 Mbit/s a 5-minútovom intervale neverí (medzi dvoma čítaniami sa môžu viac než raz nepozorovane pretočiť od nuly). Skontrolujte,
či firmvér alebo nastavenia SNMP switcha ponúkajú 64-bitové počítadlá (`ifHCInOctets`); pri SNMPv2c a SNMPv3 sú
súčasťou štandardnej IF-MIB. Namiesto nich DENIS neukazuje odhadnuté číslo.

**Port hovorí „Nie je známe“ alebo má graf medzeru**
Slová vedľa uvádzajú dôvod: switch sa reštartoval alebo jeho počítadlá začali znova, switch dal číslo portu
inému portu, čítanie nebolo vierohodné, od predchádzajúceho čítania uplynulo priveľa času, prečítalo sa len čiastočne alebo sa preskočilo.
Zoznam *Medzery v tomto grafe* pod grafom portu uvádza každú medzeru s dôvodom a časom posledného platného
merania. Jedno čítanie po odstránení príčiny sa hodnota zvyčajne vráti (medzitým „Meria sa: sú potrebné dve čítania“).
Dlhá medzera označená „Strata monitorovania“ znamená, že switch sa vtedy vôbec nečítal: pozri prvý záznam vyššie. Port, ktorý
nemal linku, sa kreslí ako nameraná nula, nie ako medzera.

**Zariadenia IPv6 sa neobjavujú**
IPv6 je vypnutý, pokiaľ nie je zadané `--ipv6`. Aktívne objavovanie nových adries IPv6 nebeží s `--passive-only` ani v
profile OT (pokiaľ nie je `--active`) a nájde len zariadenia, ktoré odpovedia z adresy zostavenej z ich hardvérovej adresy.
Toky IPv6 a dekódovaná priemyselná prevádzka potrebujú aj `--ipv6-subnet` pre vaše prefixy. Pozri
[Základné pojmy](concepts.md#ipv6-voliteľné).

**Priemyselný protokol neukazuje žiadne zariadenia GOOSE, Sampled Values ani PROFINET**
Prevádzka vrstvy 2 zostáva vo svojom switchi alebo VLAN: zrkadlite staničnú zbernicu (GOOSE), procesnú zbernicu (Sampled Values) alebo
switch bunky (PROFINET). Sampled Values sú vypnuté, kým ich nezapnete v *Nastavenia → Zachytávanie → Sieťové rozhranie* (je potrebný
reštart). Pozri [Sprievodcu OT](ot-guide.md#prevádzka-vrstvy-2-goose-sampled-values-profinet).

**Zastavenie alebo nahratie programu do Siemens S7-1200/1500 nevyvolalo upozornenie na riadiaci príkaz**
Pri S7comm-plus sa to zámerne nehlási (pozri [Sprievodcu OT](ot-guide.md#obmedzenia-ktoré-treba-poznať)). Klasický S7comm sa stále hlási.

**Blokovanie bolo odmietnuté**
Skúšobný beh povie prečo. Bežné dôvody: cieľom je samotný DENIS alebo brána, je na zozname *Never
block these ...* daného konektora, vynucovanie je vypnuté alebo je dosiahnutý hodinový limit, alebo je adresa uvedená v otvorenom
upozornení `arp_conflict` či ju teraz v inventári zariadení drží viac zariadení (zaškrtnite potvrdenie, ak prijímate, že môže byť zasiahnuté nesprávne zariadenie). Uvoľnenie sa z
týchto dôvodov nikdy neodmieta. Pozri [Zóny a politiky](segmentation.md#konektory-vynucovania).

**`--report-to` nič nerobí**
Hľadajte v protokole „--report-to ignored“: adresa `http://` (bez `--report-to-allow-plain-http`) alebo iná
neprijateľná adresa relay vypne a DENIS pokračuje bez neho.

## Prehliadač hovorí, že pripojenie nie je súkromné / upozornenie na certifikát

DENIS používa HTTPS s certifikátom, ktorý si vytvoril sám a prehliadače ho nepoznajú. Buď raz dôverujte CA od DENIS (*Nastavenia → Prihlasovanie a zabezpečenie → Certifikát HTTPS → Stiahnuť certifikát CA*, alebo `tls/ca.pem` vedľa databázy), alebo tam nainštalujte vlastný certifikát. Konzolu otvárajte názvom alebo adresou, ktorú certifikát pokrýva (`localhost`, názov tohto počítača, jeho IP adresy alebo `--tls-name`); inak prehliadač hlási nezhodu názvu. `curl` potrebuje `--cacert tls/ca.pem`.

## Diagnostický balík (4.8.0)

Keď vám niekto pomáha, dajte mu namiesto opisu problému diagnostický balík: **Nastavenia, Tento počítač, Diagnostický
balík** (správcovia celej inštalácie). Je to jeden súbor, `denis-diagnostics-<date>.json.gz`, vytvorený na tomto
počítači a nikam neodoslaný; kto ho dostane, rozhodujete vy. **Zobraziť, čo súbor obsahuje** ukáže presne ten JSON, ktorý
uloží **Stiahnuť súbor**.

Čo v ňom je (pevný zoznam, nič iné sa nikdy nečíta):

* `version`: verzia programu, ako bol zostavený, číslo schémy databázy a jej spodná hranica kompatibility;
* `environment` a `host`: vlastné údaje počítača (pozri [prevádzku](operations.md#vlastné-údaje-počítača-480)), jedna
  vzorka a posledných 10 minút grafov procesora;
* `health`: odpoveď stránky Stav, ako ju číta správca (úlohy na pozadí majú vlastnú časť);
* `capture`: každé rozhranie zachytávania, jeho stav a počítadlá a posledné zmeny stavu;
* `jobs`: stav úloh na pozadí a ich posledná chyba;
* `settings`: krátky pevný zoznam nastavení (zachytávanie, prepínače detekcie, kanál aktualizácií), žiadne iné;
* `log`: posledných 1 000 riadkov upozornení a chýb programu, každý skrátený na 256 znakov. Uchovávajú sa len v pamäti
  (po reštarte prázdne) a hodnota za slovom ako password alebo token sa nahradí skôr, než sa riadok uloží.

Čo v ňom nikdy nie je: používatelia, hashe hesiel, relácie, API tokeny, tajomstvá overovacích aplikácií, nastavenia integrácie alebo
konektora, kanál upozornení, komunita SNMP switcha, dátový kľúč, žiadny riadok zariadenia ani upozornenia.

**Adresy.** Predvolene sa každá adresa IPv4 a IPv6, hardvérová (MAC) adresa a názov hostiteľa (aj tie vnútri
viet Stavu a v riadkoch protokolu) nahradí zástupcom, `ip-1`, `mac-3`, `host-2`, v rámci jedného súboru vždy ten istý
zástupca pre tú istú adresu; čitateľ tak vie, že dva riadky sú o jednom zariadení, ale nie o ktorom. Názov hostiteľa je
názov switcha alebo agenta, ktorý Stav vypisuje, alebo každý názov s bodkou, ktorý nekončí ako súbor (`core.example.net`);
pravidlo radšej zoberie priveľa než primálo. Zaškrtnutím **Zahrnúť adresy** ich ponecháte. Časť, ktorú sa nepodarilo prečítať,
hovorí `{"available": false, "why": "cannot_tell"}` a dôvod je riadok s upozornením v tom istom súbore.

Každé stiahnutie sa zapisuje do auditného záznamu ako `diagnostics.bundle` (ktoré časti, s adresami či bez, koľko
bajtov). API token ho vytvoriť nemôže a MSP tiež nie; konzola zákazníka odpovedá len jeho vlastnému správcovi.
Rozhranie: `GET /api/diagnostics/preview`, `POST /api/diagnostics/bundle` ([API](api.md)). Pred odovzdaním si súbor
prezrite. Ako sme si istí: *overené* pre tajomstvá (test zostaví balík z úložiska so všetkými druhmi tajomstiev, ktoré DENIS
uchováva), *najlepší odhad* pre súkromné názvy, ktoré nie sú názvami hostiteľov (voľný text, ktorý ste napísali sami, sa nerozpozná).

<!-- source-sha256: eb735c7fd3666b1915132dbdd5365c7dbdf719be8312e50463f172eb0ccf2596 -->
