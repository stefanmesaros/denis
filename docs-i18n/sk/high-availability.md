# Vysoká dostupnosť: dva uzly na PostgreSQL

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/high-availability.md).*

Táto stránka je pre správcu, ktorý prevádzkuje dva servery DENIS nad jednou zdieľanou databázou PostgreSQL, z
ktorých jeden vedie a druhý je záložný. Pokrýva, čo musí byť na oboch strojoch rovnaké, čo nesmie, ako pred ne
postaviť load balancer, ako dvojicu sami otestovať a čo je a nie je zaručené po prepnutí. Krátka verzia je v
[Nasadenie › PostgreSQL a druhý uzol](deployment.md#postgresql-a-druhý-uzol-voliteľné).

**Skôr než začnete:**

* Vysoká dostupnosť potrebuje PostgreSQL. Inštalácia na SQLite nikdy nie je dvojica.
* **Vysoká dostupnosť je experimentálna** (od 4.4 a stále v 4.7). Je otestovaná s databázovým kontajnerom, s dvoma
  procesmi na jednom stroji a v lokálnom laboratóriu porúch (klaster Patroni v Dockeri), nie na spravovanom ani
  klastrovanom PostgreSQL. Tabuľka [Kde veci stoja](#kde-veci-stoja) hovorí, čo je pokryté a čo nie.
* Potrebuje zostavenie DENIS pre PostgreSQL. Zostavenie bez neho odmietne `--database-url`. Vlastné zostavenie
  netreba: hotové zostavenie pre PostgreSQL je priložené ku každému vydaniu od 4.2.1
  (`denis-pg-x86_64-unknown-linux-musl`, `denis-pg-aarch64-unknown-linux-musl`): statické, podpísané ako ostatné,
  takže netreba nič zostavovať. `sudo bash install.sh --postgres` ho nainštaluje a aktualizuje sa na zostavenie pre
  PostgreSQL každého nového vydania. `denis --version` končí na `(postgresql)`, keď je to toto zostavenie. Vlastné
  zostavenie (`cargo build --release --features postgres`) stále funguje; zostavenie zo zdrojov 4.2.1 sa nedokáže
  aktualizovať na platforme, ktorá nemá súbor vydania pre PostgreSQL. **Ak ste program pre PostgreSQL zostavili ručne
  zo 4.2.0 alebo staršej verzie, nepoužívajte tlačidlo Aktualizovať v konzole** (starý program nepozná túto variantu a
  vzal by štandardné zostavenie, ktoré odmietne `--database-url`): raz namiesto toho spustite `sudo bash install.sh
  --postgres`. Opätovné spustenie inštalátora bez `--postgres` sa zastaví so správou, keď nájde inštaláciu PostgreSQL:
  takú, ktorú nainštaloval s `--postgres`, program, ktorý hovorí `(postgresql)`, alebo adresu databázy v
  `/etc/denis/env` alebo v službe (unit, drop-in, OpenRC skript alebo `/etc/conf.d/denis`). `--standard` je výslovná
  cesta späť na štandardné zostavenie. Adresu databázy držte v `/etc/denis/env` (`DENIS_DATABASE_URL`, heslo v
  `DENIS_DATABASE_PASSWORD`): inštalátor prepíše súbor služby a zastaví sa, kým ten súbor sám pomenúva databázu.
  Zostavenie pre PostgreSQL pred každou aktualizáciou zálohuje databázu pomocou `pg_dump`: nainštalujte klienta
  PostgreSQL verzie vášho servera (Alpine: `apk add postgresql-client`; Debian/Ubuntu: `apt install
  postgresql-client`). `DENIS_PG_BIN_DIR` (4.10.1, premenná prostredia) pomenúva priečinok s `pg_dump` a `pg_restore`,
  keď je nainštalovaných viac verzií alebo keď sa má dôverovať iba tomu priečinku; bez nej sa hľadajú v `PATH`.
* `--database-url` oboch uzlov ukazuje na tú istú databázu. Heslo patrí iba do `DENIS_DATABASE_PASSWORD`, nikdy do
  URL ani na príkazový riadok.
* **Šifrovanie k databáze.** Pridajte k adrese `?sslmode=require`: DENIS sa potom pripája iba šifrovane a iba k
  serveru, ktorého certifikát vie overiť. Dôveruje sa verejným certifikačným autoritám; pre server s certifikátom
  vašej vlastnej autority nastavte `DENIS_DATABASE_CA_FILE` (4.10.1) na súbor PEM tejto autority, na tom istom mieste
  ako heslo. Potom sa dôveruje iba tejto autorite, každé spojenie cez sieť musí byť šifrované (aj pri
  `sslmode=disable` v adrese) a `pg_dump` dostane ten istý súbor. Súbor, ktorý sa nedá prečítať alebo neobsahuje
  certifikát, zabráni DENIS v pripojení. Bez oboch Stav varuje, keď je databáza na inom počítači. Zatiaľ nespustené
  proti skutočnému serveru: skompilované a otestované sú časti, ktoré databázu nepotrebujú.
* **Tenanti spolu s dvojicou sú experimentálni (4.4).** S `--database-url` žijú v databáze aj tenanti a operátori
  MSP (jedna schéma a jedna databázová rola na tenanta), takže oba uzly bežia s tými istými tenantmi. Inštalácia,
  ktorej tenanti sú ešte v súboroch SQLite, odmietne spustiť sa s `--database-url`, kým ich
  `denis tenant move-to-postgres` neskopíruje
  ([riadiaca schéma a schémy tenantov](#riadiaca-schéma-a-schémy-tenantov-na-postgresql-44),
  [Multi-tenancy](multi-tenancy.md)).
* Dostupnosť samotného PostgreSQL (spravovaná alebo klastrovaná služba) je na vašej databázovej platforme. Keď je
  databáza nedostupná, oba uzly ostávajú záložné, pretože ani jeden sa nemôže stať vedúcim.
* Vyskúšané to bolo s PostgreSQL 16 v testovacom kontajneri, s dvoma procesmi na jednom stroji a v lokálnom
  laboratóriu porúch. Na spravovanom ani klastrovanom PostgreSQL ani v produkcii vyskúšané nebolo. Než sa na to
  spoľahnete, spustite [test prepnutia](#testovanie-prepnutia) na vlastnej dvojici.
* **Najprv aktualizujte testovaciu dvojicu.** Novší kód pre PostgreSQL (tabuľky pre rozsahy API tokenov, výsledky
  pravidiel, vzorky zachytávania a doručovaciu frontu, ohradenie zápisov, riadiacu schému) bežal na PostgreSQL 16 v
  kontajneroch a v laboratóriu, ale nie proti produkčnej databáze. Aktualizujte testovaciu dvojicu, znova spustite
  test prepnutia a až potom produkčnú dvojicu, podľa [Povýšenia dvojice na 4.4](#povýšenie-dvojice-na-44). Známe
  obmedzenia 4.3.0: [Známe obmedzenia vo 4.3.0](updates.md#známe-obmedzenia-vo-430).

## Kde veci stoja

| Časť | Stav | Dôkazy a čo chýba |
|---|---|---|
| Jeden uzol na PostgreSQL | Voliteľné; štandardnou databázou ostáva SQLite | Úplné úložisko, testované na PostgreSQL 16. Pre jednu lokalitu je SQLite rýchlejší; PostgreSQL sa volí pre dvojicu |
| Dvojica s vedúcim a záložným uzlom | **Experimentálne** | `kill -9`, zastavená relácia zámku, prepnutie databázy a povýšenie testované na jednom stroji a v laboratóriu. Nespustené na spravovanej službe; žiadne dlhodobé zaťaženie počas mnohých hodín |
| Ohradenie zápisov (schéma V58) | **Experimentálne** | Testované v kontajneroch a v laboratóriu (scenáre `s5_fence`, `s5b_paused_leader`). Nespustené na spravovanej službe ani po skutočnom výpadku napájania |
| Starý vedúci uzol sa vzdá na polootvorenom spojení | Opravené, **treba potvrdiť v laboratóriu** | Opravené po behu v laboratóriu a skontrolované testom s dvoma procesmi; laboratórne scenáre `s3b_half_open` a `s3c_cut_after_takeover` neboli spustené znova |
| Doručovacia fronta (schéma V59) | Aspoň raz, nikdy presne raz | Testované na PostgreSQL 16 vrátane testov prepnutia a zahltenia; pozri [Doručenie](#doručenie-je-aspoň-raz-nie-presne-raz) |
| Dátový kľúč na tenanta, zmeny kľúčov | Testované na SQLite a PostgreSQL 16 | [Správa kľúčov](key-management.md); postup pre dvojicu nebol vyskúšaný na dvoch skutočných strojoch |
| Riadiaca schéma a tenanti na PostgreSQL | **Experimentálne**, kým sa neodmeria | Testované v kontajneroch a s dvoma procesmi. Nič sa nemeralo s 10, 50 ani 100 tenantmi a žiadne číslo sa nesľubuje |
| Spravovaná služba PostgreSQL (napríklad cloudová inštancia Multi-AZ) | **Zatiaľ nepokryté** | Beh na spravovanej službe treba ešte urobiť. Jej prepnutie DNS, proxy, reťazec TLS, udalosti údržby a latencia medzi zónami nie sú otestované |
| Connection poolery v režime transakcií | **Nepodporované** | Zámky relácie a nastavenia relácie potrebujú pooling relácií alebo priame spojenie |

Návrat po povýšení (záloha, jednosmerná zmena formátu tajomstiev, príkazy, ktoré ju vrátia) je v jednej časti
stránky: [Povýšenie dvojice na 4.4](#povýšenie-dvojice-na-44).

## Ako dvojica funguje

Oba uzly sa spustia a pokúsia sa získať jeden zámok v databáze pre celú inštaláciu. Ten, ktorý ho získa, sa stane
**vedúcim**: zachytáva, deteguje, posiela notifikácie a obsluhuje konzolu aj port agentov. Druhý je **záložný**:
obsluhuje iba `/api/health`, ktorý odpovedá HTTP `503` s `{"ok":false,"role":"standby","can_take_over":true}`, a port
agentov (`--ingest-listen`) vôbec neotvorí. Záložný uzol, ktorého program je starší ako schéma databázy (jeden uzol
aktualizovaný, druhý nie), odpovedá `"can_take_over":false`, nepokúša sa o zámok (po jeho získaní by databázu
nedokázal otvoriť) a zanechá pre vedúci uzol poznámku `ha.standby_incompatible` (hostiteľ, verzia, najnovšia schéma,
ktorú otvorí, schéma databázy); aktualizujte ten uzol na verziu vedúceho (4.5). Hovorí `"can_take_over":false` aj
vtedy, keď niekoľkokrát po sebe nevie prečítať schému databázy (4.10.1). `/api/health` vedúceho odpovedá
`{"ok":true,"role":"leader","ha":{"mode":"leader","may_act":true}}`.

Čo `/api/health` hovorí o tomto uzle a čo to znamená:

| `role` | `ha.mode` | `ha.may_act` | Uzol |
|---|---|---|---|
| `standalone` | `standalone` | `true` | nemá `--database-url`: jeden uzol, dvojica neexistuje |
| `leader` | `leader` | `true` | drží zámok a stále to dokazuje: koná |
| `leader` | `holding_off` | `false` | práve prevzal a čaká niekoľko sekúnd (4 s), kým predchádzajúci vedúci prestane konať, než niečo pošle, exportuje alebo zmení |
| `lost` | `lost` | `false` | bol vedúcim a jeho lease vypršal alebo bol odvolaný: za vedúceho sa už nepočíta a o chvíľu skončí |

Pred 4.5 posledný riadok odpovedal `"role":"standalone"`, čo sa číta ako „zdravý samostatný uzol“. Balancera,
ktorý hľadá iba `"role":"leader"`, sa to netýka: uzol v tom stave nikdy nebol `leader` a stále nie je. Blok `ha` je
nový a doplnkový; `role` si ponecháva názov aj prvé dve hodnoty.

Keď sa vedúci zastaví, záložný uzol získa zámok a stane sa vedúcim, v testoch do asi 2 sekúnd od okamihu, keď si
databáza všimne, že stará relácia je preč. Keď sa starý vedúci vráti, spustí sa ako záložný; vedenie sa samo späť
nepresunie a niet čo ručne vracať.

## Čo musia oba uzly zdieľať

**Databázu.** Obe hodnoty `--database-url` ukazujú na tú istú databázu PostgreSQL.

**Vždy ten istý `secrets.key`.** Každé prihlasovacie údaje integrácie (tajomstvá klientov CMDB, heslá konektorov,
kľúče skenerov a podobne) a od 4.2 aj každé tajomstvo autentifikačnej aplikácie sú uložené v zdieľanej databáze,
šifrované kľúčom, ktorý je v súbore `secrets.key` v dátovom adresári každého uzla, nikdy v databáze. Každý uzol si
pri prvom spustení vytvorí vlastný kľúč, takže sa líšia, kým jeden neskopírujete.

Skopírujte `secrets.key` z prvého uzla na druhý **pred prvým spustením druhého uzla** (zastavte ho, skopírujte
súbor s režimom `0600` a servisným používateľom ako vlastníkom, spustite ho) a odvtedy ho držte rovnaký. Treba to
bez ohľadu na to, či sú nejaké prihlasovacie údaje uložené. Nič kľúč neobnovuje automaticky, takže stačí jedna
kópia, pokiaľ preinštalovanie alebo vymazaný disk nevytvorí na jednom uzle nový.

DENIS to kontroluje. Prvý uzol, ktorý sa spustí ako vedúci, zaznamená v zdieľanej databáze kontrolnú hodnotu svojho
kľúča (HMAC pevného textu pod kľúčom; nedá sa z nej získať kľúč). Uzol s iným kľúčom sa pri nadobudnutí vedenia
odmietne spustiť skôr, ako niečo zapečatí alebo otvorí, s chybou, ktorá to povie; druhý uzol si vedenie ponechá
alebo ho prevezme a jeho stránka Stav menuje uzol, ktorý sa odmietol, kým sa ten uzol nespustí so správnym kľúčom.
Bez tejto kontroly by uzol s iným kľúčom zapečatil nové tajomstvá autentifikátorov vlastným kľúčom a po ďalšom
prepnutí by ich druhý uzol nedokázal prečítať: kódy tých ľudí by sa odmietali.

Uzol, ktorý ešte čaká na vedenie, urobí rovnaké porovnanie raz pri spustení (iba číta zaznamenanú hodnotu;
nespúšťa žiadnu migráciu): s iným kľúčom sa hneď zastaví s rovnakou chybou a zanechá poznámku pre stránku Stav
bežiaceho uzla, namiesto toho, aby to zistil až pri prevzatí.

Pred povýšením dvojice na 4.2 porovnajte `secrets.key` na oboch uzloch (`sha256sum secrets.key`) a skopírujte ho,
ak sa líši. Ak je kľúč dvojice nenávratne stratený (napríklad po obnove na nové uzly), spustenie sa tiež odmietne:
`denis user reset-mfa --unreadable` s `--database-url` a `--data-dir` toho uzla (so zastaveným DENIS na oboch
uzloch: od 4.4 príkaz berie zámok vedúceho, pozri [ohradenie zápisov](#ohradenie-zápisov-44)) odstráni
autentifikačné aplikácie, ktoré nový kľúč nedokáže otvoriť (tí ľudia si ich nastavia znova), a zaznamená nový kľúč
pre dvojicu; prihlasovacie údaje integrácií sa zadajú znova ako po každej obnove bez kľúča.

**Zmena formátu tajomstiev (4.4) beží na vedúcom uzle.** Prvé spustenie 4.4 presunie uložené tajomstvá zdieľanej
databázy na dátový kľúč tenanta (jedna transakcia, všetko alebo nič; pozri
[Povýšenie formátu tajomstiev](security.md#povýšenie-formátu-tajomstiev-44)). Robí to iba uzol, ktorý drží vedenie,
po kontrole kľúča vyššie; záložný uzol do databázy nikdy nezapisuje, kým nie je vedúcim. Ak sa presun nedá urobiť,
vedúci sa aj tak spustí v starom formáte a stránka Stav povie prečo. Pri postupnom povýšení nespúšťajte na druhom
uzle 4.3, keď prvý uzol na 4.4 presunul databázu: 4.3 nevie nový formát čítať. Povýšte oba uzly alebo sa vráťte
obnovením kópie spred aktualizácie. `denis secrets migrate --dry-run --database-url ...` najprv ukáže počty.

**Zmena `secrets.key` v dvojici.** Zastavte záložný aj vedúci uzol, na vedúcom spustite
`denis secrets rotate-master --confirm-stopped`, skopírujte nový `secrets.key` na záložný, spustite vedúci a potom
záložný. Rotácia aktualizuje kontrolnú hodnotu v zdieľanej databáze, takže uzol, ktorý má ešte starý súbor, sa
odmietne spustiť. Kroky, čo sa najprv kontroluje a ako sa dokončí prerušený beh, sú v
[Správe kľúčov](key-management.md#zmena-hlavného-kľúča). Zmena dátového kľúča tenanta (`denis secrets rotate`)
nepotrebuje zastavenie ani kopírovanie; beží proti zdieľanej databáze.

Kópiu `secrets.key` uchovávajte bezpečne a oddelene od záloh databázy (nie na rovnakom mieste ani v rovnakom
archíve): `denis secrets key-export` ho zapíše pod heslovou frázou, ktorú napíšete, obnova ho potrebuje a databáza
obnovená bez zodpovedajúceho kľúča vás požiada zadať všetky prihlasovacie údaje integrácií znova a odmieta kódy
autentifikátora, kým sa tie aplikácie neresetujú.

**Ten istý certifikát.** Klienti sa k dvojici dostávajú cez jednu adresu, preto musia oba uzly predkladať
certifikát, ktorému klienti pre tú adresu dôverujú.

* **Odporúčané:** váš vlastný certifikát od skutočnej autority (verejnej alebo internej) pre zdieľanú adresu,
  odovzdaný obom uzlom cez `--tls-cert` a `--tls-key` (alebo nahratý v konzole) a udržiavaný rovnaký na oboch
  vlastnými nástrojmi. DENIS ho každých 6 hodín znovu načíta bez reštartu.
* Bez úpravy si každý uzol pri prvom spustení vytvorí **vlastnú** certifikačnú autoritu v `tls/` vedľa svojich
  dát. Prehliadače a agenti (`--master-ca`), ktoré dôverujú autorite prvého uzla, nebudú po prepnutí dôverovať
  druhému. Ak aj tak chcete vlastný certifikát DENIS, spustite prvý uzol, skopírujte celý jeho adresár `tls/`
  (`ca.pem`, `ca.key`, `server.pem`, `server.key`) do `--tls-dir` druhého uzla pred jeho prvým spustením a obom
  dajte rovnaké `--tls-name <shared host name>`.
* Vlastný certifikát DENIS sa obnovuje sám 30 dní pred vypršaním (asi každé dva roky), na uzle, ktorý je v tom
  čase vedúci, a iba v `tls/` toho uzla. Jednorazová kópia sa preto rozíde. Buď dajte `--tls-dir` na súborový
  systém, ktorý oba uzly zdieľajú, alebo podľa plánu kopírujte `tls/` z aktuálneho vedúceho (pozri `role` v
  `/api/health`) na druhý uzol. Váš vlastný certifikát sa tomu vyhne.

## Čo zdieľať netreba

* **Databázu GeoIP** (`geoip/` v dátovom adresári). Každý uzol si sťahuje a obnovuje vlastnú kópiu.
* **Súbory záloh.** Naplánovanú zálohu spúšťa iba vedúci a zapisuje ju na svoj disk. Záloha urobená, kým bol jeden
  uzol vedúcim, existuje iba na tom uzle; ak sa ten stroj nenávratne stratí, záloha sa stratí s ním. Zálohujte samotný
  server PostgreSQL na iné miesto a priečinok záloh nezdieľajte; zálohovacia úloha ho potrebuje pre seba.
  `--backup-upstream` zálohy inštalácie s PostgreSQL neposiela (MSP prijíma iba zálohy SQLite; Stav to hovorí od
  4.10.1). Po prepnutí konzola nového vedúceho vypisuje iba zálohy na jeho disku; staršie sú na druhom uzle. Miesto na
  inom disku (`denis storage backups`, 4.10.0) sa nastavuje na každom uzle.
* Vlastné súbory logov každého uzla a čokoľvek iné, čo sa týka iba toho procesu.
* **Záznam volaní MCP** (4.8.0, experimentálny): asistentom AI odpovedá a súbory volaní zapisuje iba vedúci, do
  vlastného dátového adresára; kotvy sú v zdieľanom auditnom zázname a uvádzajú uzol. Po prepnutí ostávajú súbory
  starého vedúceho na tom stroji (kontrola jedného z nového vedúceho hovorí `cannot_tell`) a kurzor každého
  asistenta vyprší ([Asistenti AI (MCP)](mcp.md#záznam-o-každom-volaní)).

## Load balancer alebo virtuálna adresa

Agentov, prehliadače a všetko ostatné namierte na **jednu virtuálnu adresu alebo názov hostiteľa**, ktorá
kontroluje oba uzly a posiela prevádzku iba tomu, ktorého `/api/health` hovorí `"role":"leader"` (uzol, ktorý
hovorí `"role":"lost"`, stratil zámok a o chvíľu skončí). Nikdy nič nemierte na vlastnú adresu jedného uzla:

* záložný uzol z definície nie je ten, ktorý vás má obsluhovať, a ktorý uzol vedie, sa mení bez akejkoľvek zmeny
  konfigurácie;
* záložný uzol port agentov vôbec neotvorí, takže agent poslaný naň dostane „connection refused“, nie pomalú
  odpoveď.

Príklad s HAProxy (jeho open-source verzia vie kontrolovať telo odpovede kontroly stavu; open-source nginx nemá
aktívnu kontrolu stavu):

```
global
    maxconn 4096

defaults
    log     global
    retries 3
    timeout connect 5s
    timeout client  60s
    timeout server  60s

# TCP passthrough: DENIS keeps serving its own TLS end to end, so the
# certificate is managed in one place (see "The same certificate").
frontend denis_console
    mode tcp
    bind *:8443
    default_backend denis_console_nodes

backend denis_console_nodes
    mode tcp
    option httpchk GET /api/health
    http-check expect string "\"role\":\"leader\""
    server node-a 192.0.2.11:8443 check check-ssl verify none
    server node-b 192.0.2.12:8443 check check-ssl verify none

# The same for --ingest-listen if agents report to a separate port. The health
# check still goes to the console port: /api/health is only served there.
frontend denis_ingest
    mode tcp
    bind *:8444
    default_backend denis_ingest_nodes

backend denis_ingest_nodes
    mode tcp
    option httpchk GET /api/health
    http-check expect string "\"role\":\"leader\""
    server node-a 192.0.2.11:8444 check port 8443 check-ssl verify none
    server node-b 192.0.2.12:8444 check port 8443 check-ssl verify none
```

* `verify none` pri kontrole stavu je kvôli vlastnej certifikačnej autorite DENIS, ktorej HAProxy nedôveruje. S
  vlastným certifikátom dajte HAProxy jeho autoritu (`ca-file`) a `verify none` vypustite.
* HAProxy kontroluje predvolene každé 2 sekundy, približne tak často, ako záložný uzol hľadá zámok; oveľa
  častejšia kontrola veľa neprinesie.

## Testovanie prepnutia

Spustite to raz po nastavení dvojice a znova po každej zmene konfigurácie ktoréhokoľvek uzla.

1. **Skontrolujte, že vedúci je presne jeden uzol:**
   ```
   curl -sk https://node-a:8443/api/health || curl -s http://node-a:8443/api/health
   curl -sk https://node-b:8443/api/health || curl -s http://node-b:8443/api/health
   ```
   Vedúci odpovedá cez HTTPS; čakajúci záložný uzol odpovedá cez obyčajné HTTP na tom istom porte (ešte nemá
   certifikát), preto každý riadok skúša najprv HTTPS a potom HTTP. Jeden uzol musí odpovedať
   `{"ok":true,"role":"leader",…}` (telo nesie aj sekciu `ha`), druhý
   `{"ok":false,"role":"standby","can_take_over":true}` s HTTP 503. Ak `leader` hovoria oba alebo žiadny, zastavte:
   niečo už je zlé (dva uzly na rôznych databázach, problém s databázou alebo uzol, ktorý sa ešte spúšťa).
2. **Poznačte si čas a vedúci zastavte natvrdo**, nie korektne, pretože prepnutie je určené pre vedúceho, ktorý po
   sebe nedokáže upratať:
   ```
   # on the leader's own machine
   sudo kill -9 $(pgrep -f 'denis run')
   ```
   Aspoň raz vyskúšajte aj vytiahnutie sieťového kábla alebo vypnutie stroja: to otestuje, ako rýchlo si databáza
   všimne spojenie, ktoré zomrelo bez slova.
3. **Pýtajte sa záložného uzla, kým nepovie leader**, a poznačte, ako dlho to trvalo:
   ```
   while true; do
     curl -sfk https://node-b:8443/api/health && break
     sleep 0.5
   done
   ```
   Očakávajte niekoľko sekúnd plus obojsmernú latenciu siete a databázy. Ak to trvá desiatky sekúnd, najprv
   skontrolujte spojenie s PostgreSQL (dlhý TCP keepalive alebo firewall či NAT, ktorý nečinné spojenia potichu
   zahadzuje); pozri [nastavenia pripojenia](#nastavenia-pripojenia-postgresql).
4. **Skontrolujte to cez zdieľanú adresu**, nie priamo uzol: otvorte konzolu cez virtuálnu adresu. Tým otestujete
   aj load balancer, nielen voľbu.
5. **Skontrolujte, že zastavený uzol sa vráti ako záložný.** DENIS sa sám nereštartuje: uzol, ktorý stratí vedenie,
   skončí a váš správca služieb ho musí znova spustiť. Adresu databázy dajte do `/etc/denis/env`, súboru
   nastavení, ktorý služba číta (to je podporované miesto: inštalátor pri každom spustení prepíše súbor služby a
   odmietne bežať, kým ten súbor sám pomenúva databázu):
   ```
   DENIS_DATABASE_URL=postgres://denis@db.example/denis
   DENIS_DATABASE_PASSWORD=...
   ```
   a nechajte systemd uzol reštartovať (`sudo systemctl edit denis`):
   ```ini
   [Service]
   Restart=always
   RestartSec=2
   ```
   Reštartovaný uzol zaloguje `standby: waiting for the install-wide HA leader lock` a ostane záložný.
6. Keď bežia oba uzly s jedným vedúcim a jedným záložným, máte hotovo.

## Lokálne laboratórium porúch (4.4)

**Stav: experimentálne.** Laboratórium porúch je testovacie zostavenie ľudí, ktorí DENIS vyvíjajú a kontrolujú;
nie je súčasťou balíka vydania a nie je na prevádzku v produkcii. V Dockeri na jednom stroji spustí trojuzlový
klaster PostgreSQL 16 Patroni (s etcd), HAProxy, ktorý vždy ukazuje na primárny uzol, Toxiproxy (jeden listener na
uzol DENIS, na prerušenie, zastavenie a spomalenie spojenia s databázou) a dva uzly DENIS a potom vnáša poruchy a
kontroluje, čo dvojica robí. Ukazuje, ako sa **náš kód** správa pri strate vedúceho, sieťových poruchách a prepnutí
databázy. Nehovorí nič o spravovanej databázovej službe (jej prepnutie DNS, proxy a poolery, reťazec TLS, udalosti
údržby, latencia medzi zónami); na to treba beh na samotnej službe.

Laboratórium potrebuje Docker s asi 6 GB pamäte pre stroj Dockeru a zostavenie DENIS pre PostgreSQL pre Linux,
ktoré si laboratórium zostaví samo. Beh trvá asi 16 minút pre všetky scenáre a scenár sa dá spustiť samostatne.
Heslá sa vytvoria pri spustení laboratória a odstránia sa pri jeho zrušení. Beh zapíše log a výsledok v JSON.
Vzorkovač sa počas celého behu pýta oboch uzlov na `/api/health` asi päťkrát za sekundu a počíta každú vzorku, v
ktorej obidva odpovedali `leader`. Ak chcete kontrolu zopakovať na vlastnej dvojici, použite
[test prepnutia](#testovanie-prepnutia) vyššie.

| Scenár | Porucha | Čo musí platiť |
|---|---|---|
| `s0_steady` | žiadna, 60 s (`SOAK_SECONDS`) | jeden vedúci, jeden záložný, číslo voľby nezmenené |
| `s1_kill` | proces vedúceho zabitý cez `kill -9` | vedie druhý uzol, číslo sa posunulo raz, zabitý uzol sa vráti ako záložný |
| `s1b_cable` | stroj vedúceho zmizne: zamrznutý, sieť preč, žiadny reset | vedie druhý uzol, číslo sa posunulo raz, starý po návrate odíde |
| `s2_lock_session` | `pg_terminate_backend` na relácii zámku vedúceho | starý vedúci skončí, opäť jeden vedúci, číslo sa posunulo raz |
| `s3_partition` | spojenie vedúceho s databázou prerušené resetom | druhý uzol prevezme, starý nevedie ďalej |
| `s3b_half_open` | pakety sa zahadzujú, nič sa neresetuje | starý vedúci sa sám vzdá do asi 9 s, druhý uzol prevezme |
| `s3c_cut_after_takeover` | to isté, v prvej sekunde po vyhratej voľbe | nový vedúci odíde do 100 s |
| `s4a_switchover_async`, `s4b_switchover_sync` | plánované prepnutie databázy, asynchrónne a so synchrónnou zálohou | oba uzly sa samy zotavia do 120 s, jeden vedúci |
| `s4c_primary_dies` | primárna databáza zabitá, replika povýšená, starý primárny uzol sa pripojí späť | to isté |
| `s5_fence` | relácia bez značky vedúceho a relácia so značkou zosadeného vedúceho sa pokúsia zapísať | obe odmietnuté s `DN001`; aktuálna značka sa prijme |
| `s5b_paused_leader` | vedúci zamrzne, jeho relácia zámku sa preruší, vedie druhý uzol, starý pokračuje | nový vedúci odpovedá `leader` na každú vzorku, starý odíde |
| `s6_split_brain` | tretí uzol s kópiou dátového adresára vedúceho; uzol s iným `secrets.key`; zápis bez značky | tretí uzol ostáva záložný; cudzí nikdy nevedie; zápis je odmietnutý |
| `s7_slow_link` | 200 ms pridané oneskorenie a 5 % strata na ceste k databáze počas 120 s | nič nekolíše: rovnaký vedúci, číslo nezmenené, žiadny uzol neskončí |
| `s8_backup_restore` | `pg_dump`, dve prevzatia, obnova starého dumpu, spustenie dvojice | dvojica sa spustí, prvé prevzatie po obnove funguje, číslo voľby sa posunie dopredu |

**Výsledok behu z 2026-11-04** (Apple silicon, Docker cez colima, PostgreSQL 16.15, Patroni 3.3.2; 3 486 vzoriek
stavu za 16 minút, žiadna s dvoma vedúcimi): prešlo 13 z 15 scenárov. Namerané: `kill -9` vedúceho po odpoveď
druhého uzla ako vedúceho 0,8 s; zrušená relácia zámku 0,3 s, kým starý vedúci odišiel; prepnutie databázy
(asynchrónne a synchrónne) a povýšenie po zabití primárnej: oba uzly boli opäť funkčnou dvojicou do 1 s, 1 s a 8 s
(primárna sa presunula asi 22 s po zabití); pomalé spojenie (200 ms, 5 % strata) počas 120 s nezmenilo nič.
Dvojica obnovená zo starého dumpu sa spustila a znova prevzala. Dva scenáre zlyhali, pozri nasledujúci zoznam.

**Zistenia z tohto behu (jedno opravené a treba potvrdiť v laboratóriu, dve otvorené).**

* *Spojenie, ktoré ostane polootvorené, oneskorilo ukončenie starého vedúceho ďaleko za zdokumentovaných 8 sekúnd*
  (`s3b_half_open`, `s3c_cut_after_takeover`; **opravené po behu, treba potvrdiť v laboratóriu**: zatiaľ tam
  nespustené znova). V uzle, ktorý chvíľu viedol a bol odrezaný, log hovoril „did not answer within 8 s“, ale až
  asi 60 sekúnd po prerušení vo všetkých štyroch behoch scenárov a uzol odrezaný v prvej sekunde vedenia neodišiel
  ani po 100 s. Ohradenie v databáze stále odmietalo každý zápis toho uzla a lease vypršal po 3 s, takže ním sa nič
  neuložilo; odpoveď stavu však hovorila `leader`, kým proces neskončil. Príčina: 8 s lehota kontroly bola
  asynchrónny časovač a konzola a úlohy uzla volajú databázu z asynchrónneho kódu, takže kým bolo spojenie tiché,
  tieto volania držali každé pracovné vlákno runtime a časovač nemohol vypršať, kým sa jedno neuvoľnilo.
  Reprodukoval to test s dvoma procesmi (proxy, ktorá prevádzku pohlcuje, s požiadavkami konzoly bežiacimi
  medzitým): starý program neodišiel ani po 40 s. Oprava: kontrola (obnova lease, lehota, ukončenie) teraz beží na
  vlastnom vlákne operačného systému s obyčajným čakaním vlákien a databázy sa pýta cez vlastné malé vlákno;
  nepoužíva pracovné vlákna runtime ani pool spojení. `/api/health` tiež prestane hovoriť `leader` v okamihu, keď
  lease vyprší (uzol, ktorý po prevzatí iba čaká, stále hovorí `leader`). S opravou ten istý test vidí uzol odísť
  po asi 9 s. Laboratórne scenáre neboli spustené znova (program pre laboratórium sa v stroji Dockeru so 6 GB
  nezostaví); spustite tie dva scenáre znova na potvrdenie, s väčším strojom Dockeru pre zostavenie laboratória.
  Kým je spojenie tiché, ani konzola uzla nemusí odpovedať (jej pracovné vlákna čakajú na mŕtve spojenie); pre load
  balancer sa to tiež počíta ako nevedúci.
* *Tichá strata stroja vedúceho sa v tomto laboratóriu zistí asi po 2,5 minúte* (`s1b_cable`: 153 s), pretože
  protistranou databázového servera sú HAProxy a Toxiproxy, ktoré reláciu držia, kým sa ich vlastný keepalive
  nevzdá. Serverové nastavenia keepalive zo 4.4 (asi 25 s) sa tu otestovať nedajú; spravovaný beh to dokáže.
* *Zatiaľ neurobené:* beh na prenajatej spravovanej službe PostgreSQL (krok P13 plánu), ktorý bol plánovaný po
  vydaní 4.4.0 a zatiaľ mu nebolo pridelené vydanie, so zaťažovacím testom a meraním s 10, 50 a 100 tenantmi.
  Dovtedy sú laboratórne výsledky vyššie hranicou toho, čo je overené.
* Zostavenie kontroluje značku voľby, ktorú dvojica zapisuje; neposiela dáta agentov, takže pravidlo „žiadne
  stratené dáta agentov“ nie je pokryté, a mnohohodinový zaťažovací test je samostatný beh (`SOAK_SECONDS`
  predlžuje základ).

Čo laboratórium zámerne vynecháva: `pg_dump -n` po tenantoch a obnovu do samostatnej cesty SQLite (kroky tenantov
majú vlastné testy), obnovu k bodu v čase od poskytovateľa a všetko, čo patrí spravovanej službe.

## Nastavenia pripojenia PostgreSQL

Spojenie PostgreSQL, ktoré utíchne pre rozdelenie siete, firewall alebo mŕtveho partnera, samo žiadnu chybu
nehlási. Bez limitov by vedúci odrezaný od databázy čakal na čas, po ktorom sa TCP operačného systému vzdá, často
mnoho minút, a záložný uzol by medzitým nemohol prevziať. Každé spojenie DENIS preto nesie tieto limity. Niektorý
zmeníte premennou prostredia (sekundy; `0` limit vypne) alebo uvedením rovnakého parametra libpq v
`--database-url`, ktorý vždy vyhráva (`keepalives_idle`, `keepalives_interval`, `keepalives_retries`,
`connect_timeout`, `tcp_user_timeout` a `options=-c statement_timeout=...`).

| Nastavenie | Premenná | Predvolené | Čo obmedzuje |
|---|---|---|---|
| Limit pripojenia | `DENIS_PG_CONNECT_TIMEOUT_SECS` | 10 | Otvorenie spojenia so serverom, ktorý neodpovedá |
| TCP keepalive nečinnosť / interval / opakovania | `DENIS_PG_KEEPALIVE_IDLE_SECS`, `DENIS_PG_KEEPALIVE_INTERVAL_SECS`, `DENIS_PG_KEEPALIVE_RETRIES` | 10 / 5 / 3 | Tichý partner na nečinnom spojení sa zistí po asi 25 s |
| TCP user timeout (Linux) | `DENIS_PG_TCP_USER_TIMEOUT_SECS` | 20 | Zapísané, ale nikdy nepotvrdené dáta |
| Limit príkazu | `DENIS_PG_STATEMENT_TIMEOUT_SECS` | 120 | Dopyt, ktorý beží alebo uviazne na serveri; DENIS tiež prestane čakať o 30 s neskôr |
| Limit čakania na zámok | `DENIS_PG_LOCK_TIMEOUT_SECS` | 30 | Čakanie na zámok, ktorý drží iná relácia |
| Limit nečinnosti v transakcii | `DENIS_PG_IDLE_IN_TRANSACTION_TIMEOUT_SECS` | 60 | Ponechaná otvorená transakcia |
| Limit príkazu relácie zámku vedúceho | `DENIS_PG_LOCK_SESSION_STATEMENT_TIMEOUT_SECS` | 5 | Vlastné príkazy zámku vedúceho (nečinnosť v transakcii tam je dvojnásobok; DENIS prestane čakať o 3 s neskôr) |

Keď DENIS prestane čakať na volanie, ktoré ešte stálo vo fronte za inými na svojom spojení (zaseknutý server),
volanie sa stiahne a neskôr sa nikdy nespustí (od 4.6.2): chyba odpovedaná pre neho znamená, že sa nevykonalo.
Volanie, ktoré sa už začalo, ukončí limit príkazu na serveri; DENIS ho ohlási ako chybu, ktorá mohla byť napriek
tomu zapísaná.

Migrácie databázy pri spustení pre vlastnú transakciu limity príkazu a zámku zrušia, pretože migrácia môže byť
dlhá a môže čakať na druhý uzol.

### Mŕtvi partneri (4.4)

Vyššie uvedené nastavenia umožnia DENIS všimnúť si mŕtvy databázový server. Opačný smer potrebuje pomoc servera:
keď stroju DENIS vypadne napájanie alebo sa vytiahne sieťový kábel, do databázy sa žiadny TCP reset nedostane a
server drží relácie toho stroja, a zámok vedúceho s nimi, kým sa jeho vlastné TCP nevzdá (s predvolenými
hodnotami Linuxu asi dve hodiny; zdokumentované správanie PostgreSQL: `tcp_keepalives_idle = 0` znamená hodnotu
operačného systému). Záložný uzol medzitým nemôže prevziať. Preto každá relácia DENIS hneď po pripojení nastaví aj
serverové dvojičky rovnakých hodnôt: `tcp_keepalives_idle`, `tcp_keepalives_interval` a `tcp_keepalives_count`
(z troch premenných keepalive vyššie), `tcp_user_timeout` (z `DENIS_PG_TCP_USER_TIMEOUT_SECS`, v milisekundách) a
`client_connection_check_interval` (5 s; PostgreSQL 14 a novší). S predvolenými hodnotami server reláciu
zmiznutého stroja zruší po asi 25 s.

Server alebo pooler, ktorý niektoré z týchto nastavení odmietne, DENIS nezastaví: to nastavenie sa preskočí a jedno
varovanie ho v logu pomenuje („did not accept these session settings“), pretože mŕtvy partner sa potom zistí
neskôr. Hodnota `0` pre user timeout ho aj kontrolu spojenia vypne.

Ešte dve pravidlá spojení (4.4). Relácia sa prijíma iba na serveri, ktorý prijíma zápisy
(`target_session_attrs=read-write`): po spravovanom prepnutí sa názov DNS, ktorý stále vedie na starý server, teraz
iba na čítanie, odmietne namiesto použitia; ak to chcete zmeniť, uveďte v URL `target_session_attrs`. A spojenie
poolu, ktoré server zavrel (reštart, `pg_terminate_backend`, proxy, ktorá zbiera nečinné relácie), jeho worker
otvorí znova: volanie, ktoré narazilo na mŕtve spojenie, zlyhá, spojenie sa hneď nahradí a nečinné spojenie sa
kontroluje každých 15 sekúnd. Relácia zámku vedúceho je výnimka: nikdy sa neotvára znova, pretože jej smrť je
strata zámku.

Nakoľko isté: **overené** proti PostgreSQL 16.15 v kontajneri (`SHOW` každého nastavenia na relácii zámku aj na
relácii poolu, zabitý backend poolu, ktorý sa vrátil, zabitá relácia zámku, ktorá ostala mŕtva). Údaj 25 s je
vypočítaný z nastavení; nebol odmeraný skutočným výpadkom napájania na dvoch strojoch.

## Čo sa stane so starým vedúcim

Vedúci raz za sekundu kontroluje, že stále drží vedenie. Každá dobrá odpoveď obnoví miestny lease na tri sekundy.
Ak odpoveď hovorí, že vedie iný uzol, je chybou alebo nepríde do asi 10 sekúnd (30 sekúnd, keď je
`DENIS_PG_LOCK_SESSION_STATEMENT_TIMEOUT_SECS` nastavené na `0`; zápisy takého uzla medzitým odmieta databáza),
uzol sa lease vzdá a skončí; váš správca služieb ho znova spustí ako záložný. Táto kontrola beží na vlastnom
vlákne, oddelene od práce konzoly a úloh, takže ju utíchnuté databázové spojenie nemôže oneskoriť. Keď lease
vypršal, `/api/health` už neodpovedá `leader`, ešte pred ukončením procesu.

**Hodiny lease (4.6.2).** Lease sa meria na dvoch hodinách uzla a končí, keď to povedia ktorékoľvek z nich:

* hodiny, ktoré nikdy nejdú dozadu a počítajú ďalej, kým je stroj uspatý (`CLOCK_BOOTTIME` na Linuxe,
  `CLOCK_MONOTONIC` na macOS). Pred 4.6.2 to boli hodiny, ktoré sa zastavia, kým stroj spí, takže vedúci, ktorý
  bol uspatý a prebudený, videl svoj starý lease ako platný po zvyšok jeho troch sekúnd;
* nástenné hodiny. Virtuálny stroj pozastavený hostiteľom nevidí, že by sa počas pozastavenia posunuli ani jedny z
  hodín (najlepší odhad: takto KVM a VMware predkladajú čas pozastavenému hosťovi). Keď sa nástenné hodiny pri
  obnovení nastavia správne (synchronizácia času hypervízora, chrony alebo NTP), lease okamžite vypršal a uzol
  neposiela nič až do ďalšej dobrej kontroly. Nástenné hodiny vrátené dozadu lease nikdy nepredĺžia; posunuté
  dopredu pozastavia vonkajšie účinky uzla najviac na sekundu, do ďalšej kontroly.

Každá kontrola číta aj vlastné hodiny databázy (`clock_timestamp()`). Keď sa hodiny databázy posunuli o viac ako
lease (tri sekundy) nad to, čo medzi dvoma kontrolami videli vlastné hodiny uzla, uzol medzitým stál: log hovorí
„this node stood still for about N s while the database's clock went on“. Uzol v tom prípade ostáva vedúcim,
pretože nikto neprevzal (kontrola našla tú istú značku vedúceho). Ostáva toto: pozastavený uzol, ktorého nástenné
hodiny sa pri obnovení nenastavia správne, môže ešte konať po zvyšok svojho lease (najviac tri sekundy) do prvej
kontroly po obnovení; jeho zápisy do databázy sa medzitým odmietajú, ak prevzal iný uzol. Testované s hodinami
posúvanými testami; skutočný pozastavený virtuálny stroj s touto verziou odmeraný nebol (scenár `s5b_paused_leader`
v laboratóriu).

Všetko, čo má účinok mimo databázy, tesne pred konaním skontroluje lease: odoslanie notifikácie (každý kanál aj
webhook), zoskupenie upozornenia do incidentu a oznámenie o ňom, export do OpenObserve, preposlanie MSP a posun
pozície, ktorú každé z toho drží. Uzol, ktorého lease vypršal, nerobí nič z toho. Uzol, ktorý stratil vedenie, teda
môže ešte niečo poslať najviac asi tri sekundy po poslednej dobrej kontrole, aj keď jeho spojenie s databázou
zomrelo potichu. Uzol, ktorý práve prevzal, čaká štyri sekundy, než sám niečo pošle alebo posunie (konzola a príjem
od agentov fungujú hneď), takže starý vedúci sa dovtedy zastavil. Od 4.4 databáza zápisy toho uzla navyše odmieta,
keď iný uzol prevzal ([ohradenie zápisov](#ohradenie-zápisov-44)).

## Doručenie je aspoň raz, nie presne raz

Notifikácie a exporty sa doručujú **aspoň raz**:

* **Správy kanálov idú cez frontu v databáze (4.4).** Správa sa tam zapíše v tom istom kroku, ktorý posunie pozíciu
  kanála, a posiela iba vedúci. Každé odoslanie sa zaznamená po prijatí príjemcom. Ak sa vedúci zastaví medzitým
  (pád, stratený lease), ďalší vedúci nájde správu stále označenú ako odosielanú, počká, kým nárok zastará (dve
  minúty), a pošle ju znova **s rovnakým kľúčom** (hlavička `Idempotency-Key` webhooku, pevné `Message-ID`
  e-mailu, štítok Jira alebo riadok ServiceNow, ktorý opakovaniu umožní nájsť ticket). Neskorý záznam starého
  vedúceho, že doručil, odmietne ohradenie v databáze. Exporty (syslog, Elasticsearch, OpenObserve) si držia vlastnú
  pozíciu v databáze a posúvajú ju, až keď cieľ prijal dávku.
* Uzol môže prejsť kontrolou lease, o chvíľu stratiť vedenie a aj tak dokončiť jedno odoslanie, ktoré začal, kým
  nový vedúci posiela to isté upozornenie.
* **Zápisy do databázy sú od 4.4 ohradené** (pozri [Ohradenie zápisov](#ohradenie-zápisov-44) nižšie): zápis od
  uzla, ktorý už nie je vedúcim, odmietne samotná databáza a neuloží nič. Aspoň raz ostáva všetko, čo databázu
  opustí (správa už na ceste, export už odoslaný), pretože databáza správu nemôže vziať späť.

Tam, kde na duplicite záleží, nech ju príjemca znáša: generický webhook nesie id upozornenia a každý exportovaný
dokument má stabilné id. Upozornenia staršie ako 24 hodín sa nikdy neposielajú, čo obmedzuje, aká stará môže byť
opakovaná správa. Automatické vynucovanie v dvojici beží iba na vedúcom. Ohradenie uzatvára databázovú stranu
vedúceho, ktorý stratil lease uprostred zápisu, ale akcia už odoslaná na switch, firewall alebo iné zariadenie sa
nedá odvolať, preto s [automatizáciou](enforcement.md#automatizácia) v dvojici zaobchádzajte opatrne, kým je vysoká
dostupnosť experimentálna.
Od 4.5.2 konektory ASA, FMC, FDM, Check Point, UniFi a FortiGate, od 4.5.3 Palo Alto, od 4.6.0 MikroTik a RADIUS
CoA a od 4.6.2 každý ďalší konektor žiadajú lease znova tesne pred odchodom každej požiadavky, ktorá niečo mení,
aj po čakaní alebo opakovaní (pauza pre limit rýchlosti, nové prihlásenie, čakanie medzi dvoma úlohami výrobcu),
takže uzol, ktorý stratil lease, už nepošle nič, ani uvoľnenie; požiadavku, ktorá už bola odoslaná, spätne prečíta
nový vedúci. Od 4.6.2 tá istá otázka sa pýta aj na núdzový vypínač a pozdržanie aktualizáciou pri požiadavke, ktorá
niečo použije alebo predlžuje (nikdy pri uvoľnení). Čo každý konektor počíta ako jednu požiadavku, je v
[Vynucovanie › Aktívne reakcie](enforcement.md#aktívne-reakcie). Testy zápisu switcha sa pýtajú tiež pred každým SET (od 4.7.0).

## Ohradenie zápisov (4.4)

**Stav: experimentálne.** Bežalo proti PostgreSQL 16 v testovacom kontajneri, s dvoma procesmi na jednom stroji. Na
spravovanom ani klastrovanom PostgreSQL vyskúšané nebolo.

Pred 4.4 sa iba kód, ktorý niečo posiela, pýtal „som ešte vedúci“ (lease vyššie); databáza prijala zápis z
ktoréhokoľvek spojenia. Vedúci, ktorému sa zrušila iba relácia zámku alebo ktorý bol chvíľu pozastavený, mohol
ešte dokončiť zápis po tom, ako prevzal druhý uzol, a mohol nasledovať posunutý kurzor alebo prepísaný riadok.
Teraz:

* Každá tabuľka DENIS (pevný zoznam asi osemdesiatich, rovnaký v hlavnej schéme, v schéme tenanta a v riadiacej
  schéme) má trigger, ktorý beží raz na príkaz zápisu a porovnáva **značku vedúceho**, ktorú nesie spojenie, s
  tou v databáze. Značka je číslo voľby plus náhodný token vybraný pri každom prevzatí. Token je dôležitý, keď sa
  samotná databáza vrátila v čase (bola povýšená replika, ktorá stratila posledný commit): číslo sa potom môže
  zopakovať, token nie.
* Uzol dáva svoju značku na každé databázové spojenie, keď ho otvára, a znova, keď ho otvorí nanovo. Spojenie bez
  značky nemôže zapisovať. Čítanie sa nikdy neodmieta.
* Uzol, ktorý preberá, počká, kým dobehnú otvorené zapisovacie transakcie predchádzajúceho vedúceho (najviac asi
  dve a pol minúty; vlastný limit príkazu predchádzajúceho vedúceho je dve minúty), a potom zapíše svoju značku. Od
  toho okamihu sa každý zápis so starou značkou odmietne: nič, čo starý vedúci zapíše po prevzatí, sa neuloží, a
  zápis, ktorý už bežal, dobehol skôr, než nový vedúci čokoľvek prečíta.
* Odmietnutý zápis sa vráti ako `this node is not the HA leader`. Lease starého vedúceho sa okamžite odvolá a
  proces skončí bez čakania na ďalšiu kontrolu. Webová požiadavka alebo správa agenta, ktorá narazí na odmietnutie,
  dostane HTTP `503` s `Retry-After`, nie internú chybu: agent si dávku ponechá a pošle ju znova uzlu, ktorý teraz
  vedie, a opakovaná dávka sa neuplatní dvakrát.

Čo môžete vidieť a čo robiť:

* `denis user ...`, `denis secrets ...` a ostatné nástroje príkazového riadka, ktoré menia inštaláciu PostgreSQL,
  teraz najprv berú zámok vedúceho. Kým vedie niektorý uzol DENIS, zastavia sa so správou „a DENIS node is running
  as the HA leader“: najprv zastavte DENIS na oboch uzloch. Ich zápisy zámerne obchádzajú ohradenie a ďalšie
  spustenie vedúceho zaloguje, že sa databáza menila s vypnutým ohradením.
* Operátor, ktorý musí meniť dáta ručne v `psql`, najprv napíše `SET denis.fence_exempt = 'maintenance';`
  (akákoľvek iná hodnota nie je výnimkou) a mal by to robiť iba so zastaveným DENIS. Bez toho sa zápis odmietne s
  SQLSTATE `DN001` a správou, ktorá toto nastavenie pomenuje. Záloha zo stránky *Zálohy* inštalácie PostgreSQL
  (obyčajný súbor SQL) ho nastaví sama pred riadkami nastavení, takže sa dá obnoviť cez
  `psql -v ON_ERROR_STOP=1 --dbname=<empty database> < <file>`; súbor vytvorí schému `public`, takže najprv zrušte
  tú, s ktorou prichádza nová databáza (`DROP SCHEMA public;`). Overené na PostgreSQL 16 (testovací beh 4.5.0).
  Od 4.6.2 táto záloha beží na vlastnom databázovom spojení a transakcia, ktorá drží jej snímku, je vyňatá z limitu
  nečinnosti v transakcii (`DENIS_PG_IDLE_IN_TRANSACTION_TIMEOUT_SECS`, 60 s): predtým záloha, ktorej `pg_dump`
  trval dlhšie ako ten limit (alebo dlhšie ako 150 s limit volania), zlyhala v poslednom kroku a jej súbor sa
  odstránil. Záloha teraz môže trvať až šesť hodín. Overené na PostgreSQL 16 v kontajneri s dumpom zdržaným zámkom
  viac ako minútu a potom obnoveným.
  Od 4.7.0 má každá časť tejto zálohy vlastný čas: 5 minút na spojenie (jeho snímka a riadky nastavení), šesť hodín
  na `pg_dump`, 10 minút na upratanie po ňom (kontrola, že dump je úplný, riadky nastavení, zápis na disk).
  `pg_dump` sa zastaví, keď ostáva ešte čas na upratanie, a zlyhaná záloha v odpovedi konzoly a v oznámení
  naplánovanej zálohy uvádza, ktorá časť zlyhala alebo jej došiel čas (`backup stage: connection`,
  `backup stage: external command (pg_dump)` alebo `backup stage: cleanup`). Samotný súbor sa nezmenil. Proti
  skutočnému serveru ešte nespustené: skompilované a otestované sú časti, ktoré nepotrebujú databázu.
* **Dajte DENIS vlastnú schému alebo databázu.** Ohradenie je pripojené iba k tabuľkám DENIS, nikdy k tabuľke inej
  aplikácie, ale DENIS aj tak predpokladá, že svoju schému vlastní (pri každom povýšení v nej mení tabuľky).
  Nezdieľajte schému s inou aplikáciou. Databázová rola tenanta nemá na tabuľku volieb ani na poznámky uzlov vôbec
  žiadne právo: funkcia triggera beží ako rola, ktorá migruje hlavnú schému.
* Poznámka záložného uzla o odmietnutom spustení (iný `secrets.key`) sa uchováva v tabuľke `ha_node_notes`, ktorú
  ohradenie nepokrýva, pretože záložný uzol nesmie zapisovať ostatné tabuľky.
* Cena je jedno volanie triggera na príkaz zápisu. Namerané na PostgreSQL 16.15 v kontajneri na zaťaženom notebooku:
  vloženie jedného riadka trvalo 663 µs bez triggera a 670 µs s ním (+1,0 %); uložené volanie, ktoré vloží a
  aktualizuje a potvrdí, trvalo 2 988 µs a 2 969 µs (rozdiel je pod šumom zápisu na disk); vloženie 50 riadkov
  trvalo 1 236 µs a 1 233 µs. Na skutočnom serveri sa čísla líšia; samotný trigger pridá niekoľko mikrosekúnd na
  príkaz.

## Povýšenie dvojice na 4.7

4.7.0 pridáva schému V77 a zapečatí tajomstvo klienta jednotného prihlásenia. Vedúci uplatní V77 a potom zapečatí
tajomstvo; tá jedna transakcia zároveň zvýši minimum kompatibility, takže databázu s jednotným prihlásením potom
4.6.x nemôže otvoriť (na PostgreSQL starší program aj tak odmietne každé novšie číslo schémy). Záložný uzol nič
nezapisuje a tajomstvo číta, až keď vedie. Aktualizujte najprv vedúci, potom záložný uzol; po spustení uzla 4.7 už
na žiadnom uzle nespúšťajte 4.6.x. Najprv si vezmite `pg_dump` a uchovajte `secrets.key`, ako pri 4.4 nižšie.
Zoznam hrozieb daný do skúšky zvyšuje minimum rovnako
([Prevádzka](operations.md#návrat-z-v76)). 4.7.0 nasleduje priamo po 4.6.2 a 4.6.2 na PostgreSQL odmietne každú
schému nad vlastnou (72), takže cesta späť k nej je: zastavte oba uzly a potom obnovte dump urobený pred
aktualizáciou. `denis secrets undo-v77 --database-url ...` ([Prevádzka](operations.md#návrat-z-v77)) iba vráti
databázu na V76, ktorú 4.6.2 stále odmieta; ísť ďalej bez dumpu znamená ručné kroky od „Návrat z V76“ po „Návrat
z V73“ na každej schéme.

## Povýšenie dvojice na 4.4

4.4 mení tri veci, ktoré starší program nevie čítať. Prečítajte si toto pred aktualizáciou a najprv aktualizujte
testovaciu dvojicu.

* **Schéma databázy** prejde na verziu 60 (58: ohradenie zápisov; 59: doručovacia fronta; 60: rozdelenie
  hardvérovej adresy). Starší program ju odmietne („newer than this build“).
* **Formát uložených tajomstiev** sa pri prvom spustení vedúceho zmení z `enc1:` na `enc2:`. Je to jednosmerné:
  starší program nevie `enc2:` čítať (podrobnosti a dve cesty späť:
  [Bezpečnosť](security.md#povýšenie-formátu-tajomstiev-44)).
* **Tenanti** ostávajú vo svojich súboroch SQLite, kým ich nepresuniete. Samo sa nič nepresunie.

**1. Najprv zálohujte. To je na vás; DENIS to nenahradí.** Aktualizácia si tiež ponechá vlastnú kópiu, ale vlastnú
si vezmite pred začiatkom:

```
PGPASSWORD="$DENIS_DATABASE_PASSWORD" pg_dump --format=custom --file=denis-before-4.4.dump "$DENIS_DATABASE_URL"
sha256sum <data directory>/secrets.key     # the same value must come out on both nodes
denis secrets key-export --to /safe/place/denis-master-key.json   # a copy of the key under a passphrase, kept apart from the dump
```

Dump bez zodpovedajúceho `secrets.key` nemôže vrátiť uložené prihlasovacie údaje a kľúč patrí oddelene od dumpu. Ak sú
tenanti v databáze, tento dump pokrýva všetky schémy iba vtedy, keď je prihlasovacia rola superuser. Pri obyčajnej
prihlasovacej role pridajte `--schema=public --schema=denis_control` a každého tenanta vypíšte samostatne: `pg_dump
--role=denis_t_<id> --schema=t_<id>` (`-` v id je v role `_`; bez `--role` sa obyčajná prihlasovacia rola odmietne).

**2. Aktualizujte oba uzly** (alebo v poradí svojho postupného nasadenia, ale po presune tajomstiev prvým uzlom na
4.4 nikdy nespúšťajte na druhom uzle 4.3). Prvé spustenie 4.4 na vedúcom uplatní schému a ako vedúci presunie
tajomstvá v jednej transakcii (všetko alebo nič; ak to nejde, spustí sa v starom formáte a stránka Stav povie
prečo). `denis secrets migrate --dry-run --database-url ...` ukáže počty vopred.

**3. Návrat.** Najprv zastavte DENIS na **oboch** uzloch (nižšie). Potom buď:

* **Obnovte dump** spolu so `secrets.key`, ku ktorému patrí, a spustite staršiu verziu. Toto je jednoduchá cesta a
  pokrýva schému aj tajomstvá naraz. Alebo
* **Vráťte zmeny na mieste**, v tomto poradí, a potom spustite staršiu verziu:

  ```
  denis secrets downgrade-envelope --database-url postgres://denis@db.example/denis   # enc2: back to enc1:, deletes the data key
  # schema 59 -> 58: the two statements of "Rolling back V59" in Operations
  denis db undo-v58 --database-url postgres://denis@db.example/denis                  # schema 58 -> 57
  ```

  (heslo v `DENIS_DATABASE_PASSWORD`; k `downgrade-envelope` pridajte `--dry-run`, ak chcete najprv vidieť počty).
  Ručný návrat z V59 je opísaný v [Prevádzke](operations.md#návrat-z-v59): odstráni čakajúce doručovacie správy a
  nič iné. `denis db undo-v58` sa odmietne, kým niektorý uzol vedie a kým je databáza na verzii 59.

`denis db undo-v58` zruší trigger zo všetkých tabuliek, funkcie `denis_fence()` a `denis_fence_attach()`, tabuľku
`ha_node_notes` a stĺpec `ha_leader_epoch.token` a nastaví verziu schémy späť na 57, v jednej transakcii; žiadnych
dát sa nedotkne. Rovnaké kroky ručne:

```sql
DO $$ DECLARE t record; BEGIN
  FOR t IN SELECT tgrelid::regclass AS r FROM pg_trigger WHERE tgname = 'denis_fence' AND NOT tgisinternal
  LOOP EXECUTE format('DROP TRIGGER denis_fence ON %s', t.r); END LOOP; END $$;
DROP FUNCTION IF EXISTS public.denis_fence_attach();
DROP FUNCTION IF EXISTS public.denis_fence();
DROP TABLE IF EXISTS public.ha_node_notes;
ALTER TABLE public.ha_leader_epoch DROP COLUMN IF EXISTS token;
UPDATE schema_version SET version = 57 WHERE version = 58;
```

Ďalšie spustenie 4.4 verzie uplatní znova. Tenanti presunutí do PostgreSQL: súbory SQLite sa nikdy nezmenili,
takže návrat na SQLite je „spustiť bez `--database-url`“ (čo sa odvtedy urobilo na PostgreSQL, v nich nie je; pozri
nižšie).

### Zastavenie oboch uzlov pre nástroj príkazového riadka

Nástroje, ktoré menia inštaláciu PostgreSQL (`denis user ...`, `denis secrets ...`, `denis db undo-v58`,
`denis tenant ...`, `denis operator ...`), berú zámok vedúceho a odmietajú sa, kým niektorý uzol vedie. Zastavte
najprv záložný, potom vedúci, skontrolujte, že ani jeden neodpovedá, spustite nástroj, potom znova spustite prvý
uzol a potom druhý:

```
# on each node (systemd; OpenRC: rc-service denis stop; Docker: docker stop <container>)
sudo systemctl stop denis
# check from anywhere: both must refuse the connection or time out
curl -sk --max-time 3 https://node-a:8443/api/health; curl -sk --max-time 3 https://node-b:8443/api/health
# run the tool on one node with its own --database-url and --data-dir, then:
sudo systemctl start denis     # on the node that was leader first, then on the other
```

Za load balancerom je zdieľaná adresa medzi dvoma zastaveniami a prvým spustením nedostupná; naplánujte to na
pokojný čas. Agenti si ponechajú dávky a pošlú ich znova.

Nespúšťajte vlastný `pg_dump` databázy, kým sa DENIS aktualizuje: aktualizácia čaká na zámky, ktoré dump drží, a dump
môže obsahovať stav uprostred aktualizácie. Urobte ho predtým alebo potom.

## Riadiaca schéma a schémy tenantov na PostgreSQL (4.4)

**Stav: experimentálne.** Tenanti na PostgreSQL ostávajú experimentálni, kým sa neodmerajú s 10, 50 a 100 tenantmi
na spravovanom klastri; žiadne z tých čísel zatiaľ neexistujú. Všetko tu je testované proti PostgreSQL 16 v
kontajneri, s dvoma procesmi DENIS na jednom stroji.

**Čo sa mení pre inštaláciu.** Nič, pokiaľ nebeží s `--database-url`. S ním `denis run` uchováva riadiace úložisko
(tenanti, názvy hostiteľov konzoly, operátori MSP a vzdialení zákazníci, kľúče prepojení) v schéme `denis_control`
a každého tenanta v jeho vlastnej schéme, všetko na jednom poole spojení (`--pg-pool-size`, predvolene 8, 1 až 64;
s počtom tenantov nerastie), a `control.db` a `tenants/<id>.db` sa nečítajú. Oba uzly dvojice potom bežia s tými
istými tenantmi: vedúci načíta každého tenanta, uzol, ktorý preberá, ich načíta z tých istých schém. Tenant,
ktorému schéma chýba alebo ktorého tabuľky sa nedajú aktualizovať, sa nenačíta a odpovedá 503; každý ďalší tenant
sa spustí a log uvádza dôvod.

**Ako sa tam dostať z tenantov na SQLite.** Zastavte DENIS a spustite `denis tenant move-to-postgres --database-url
...` (najprv pridajte `--dry-run`: číta, hlási tabuľky, riadky a problémy a nič nemení). Skopíruje `control.db` do
riadiacej schémy a každé `tenants/<id>.db` do schémy tenanta (najprv vytvorenej a zmigrovanej, potom naplnenej), jedna
transakcia na tabuľku, a potom každú tabuľku znova skontroluje: počet riadkov a kontrolný súčet nad všetkými hodnotami
na oboch stranách. Tajomstvá ostávajú zapečatené presne tak, ako sú uložené, a žiadna hodnota sa nevypíše. Súbory
SQLite sa iba čítajú. Príkaz sa po prerušení dá spustiť znova a pokračuje tabuľkami, ktoré nie sú hotové; kým
neskončí, `denis run` toho tenanta nenačíta (`tenant_move_unfinished`, 4.10.1); tenant, ktorý už má na PostgreSQL
vlastné dáta, sa neprepíše, pokiaľ nepridáte `--replace-target` (ktoré tie dáta zničí). `default` sa nepresúva: je to
vlastná databáza inštalácie (`public`) a tento príkaz sa jej nedotkne.

* **`control.db` ostáva zdrojom, kým sa kópia neoverí.** `denis run --database-url` sa odmietne spustiť, kým
  `control.db` v dátovom adresári obsahuje tenantov, účty operátorov, vzdialených zákazníkov alebo kľúče MSP, ktoré
  ešte nie sú v databáze, s príkazom, ktorý treba spustiť. Po presune si súbory nejaký čas ponechajte; keď sa na
  PostgreSQL spoliehate, premenujte `control.db` (napríklad na `control.db.moved`), aby sa nemohol zameniť za živý.
* **Návrat.** Súbory SQLite sa nikdy nezmenili: zastavte DENIS, spustite ho bez `--database-url` a beží z nich ako
  predtým (čo sa odvtedy urobilo na PostgreSQL, v nich nie je). Ak chcete odstrániť skopírované: `denis tenant delete
  <id> --yes --leave-actions-in-force --database-url ...` zruší schému a rolu jedného tenanta (skopírované akcie
  patria strane SQLite, ktorá ich uvoľní); `DROP SCHEMA denis_control CASCADE` zruší riadiacu schému. `denis tenant
  move-to-postgres --replace-target` kopíruje znova od začiatku.
* **Nástroje príkazového riadka potrebujú DENIS zastavený na oboch uzloch**, keď je zadané `--database-url` (`denis
  tenant add | delete | list | suspend | resume | limit | set-hosts`, `denis operator ...`, `denis secrets ...`): berú
  zámok vedúceho a zapisujú s vypnutým ohradením, ako `denis user`, a odmietajú sa, kým niektorý uzol vedie. Na
  inštalácii SQLite sa `denis tenant suspend` dostane k bežiacemu DENIS v priebehu sekúnd; na inštalácii PostgreSQL v
  tejto verzii potrebuje zastavenie. `denis msp` a `denis msp-link` na inštalácii PostgreSQL zatiaľ nefungujú a
  povedia to. `denis tenant export` a `import` fungujú na tenantoch SQLite; pre tenanta PostgreSQL použite `pg_dump
  --role=denis_t_<id> -n t_<id>`.
* **Čo ostáva na disku každého uzla.** Súbory tenantov na pozadí (nahrané zálohy ich agentov pod `<data
  dir>/tenants/<id>/`) sú súbory, nie riadky: po prepnutí nový vedúci tie od starého vedúceho nemá. Skopírujte ten
  priečinok na iné miesto sami.
* **Vytvorenie tenanta** (`denis tenant add <id> --name ... --database-url ...`) vytvorí jeho schému a rolu a hneď
  aj jeho tabuľky. Prihlasovacia rola bez `CREATEROLE` sa odmietne skôr, než sa čokoľvek zaregistruje, s presným
  `ALTER ROLE ... CREATEROLE`, ktoré treba raz spustiť ako superuser. Prihlasovacia rola superuser funguje a príkaz
  varuje, že tenantov potom od seba delí iba prepínanie schémy programom.

**Riadiaca schéma `denis_control`.** Rovnaké dáta ako `control.db` (tenanti a ich názvy hostiteľov konzoly,
operátori MSP s členstvami, reláciami, druhými faktormi, odovzdávacími kódmi, vzdialenými zákazníkmi, kľúčmi na
podpisovanie prepojení a nastaveniami MSP), uchovávané v schéme `denis_control` databázy inštalácie, aby oba uzly
dvojice videli tých istých tenantov a operátorov. Má vlastný malý rad verzií (`C1`, `C2`, ...), oddelený od verzie
schémy dátových tabuliek. Každá tabuľka má ohradenie zápisov z predchádzajúcej časti: uzol, ktorý už nie je
vedúcim, ju nemôže zapisovať.

* Ako ju zasa odstrániť: `DROP SCHEMA denis_control CASCADE;` schému odstráni úplne a ničoho iného sa nedotkne.
  Miestny `control.db` ostáva zdrojom pravdy, kým sa nevytvorí a neskontroluje kópia v PostgreSQL; ponechajte si ho.
* Zapečatené hodnoty v nej (tajomstvá autentifikátorov operátorov, kľúče prepojení MSP) ostávajú zapečatené
  tajným kľúčom inštalácie, nikdy v čitateľnom texte. Po zmene kľúča sa tie dve tabuľky prepíšu, aby nahradené
  hodnoty neostali v súboroch tabuliek.
* Pred povýšením urobte zálohu, o ktorú žiada predchádzajúca časť; nová schéma sa vytvorí pri ďalšom spustení.

**Schéma a rola na tenanta.** Tenant `acme` žije v schéme `t_acme`, ktorá patrí databázovej role `denis_t_acme`.
`default` ostáva v `public` (nič sa nepresúva). Program sa ku každému tenantovi dostáva cez rovnakú malú sadu
databázových spojení (predvolene 8, zdieľaných všetkými tenantmi, takže počet spojení s počtom tenantov nerastie).
Pred každou časťou práce spojenie prepne na schému a rolu tenanta; vyhľadávacia cesta spojenia tenanta uvádza iba
vlastnú schému, takže chýbajúca tabuľka je chyba a nikdy sa nespadne na tabuľku iného tenanta, a pri každom
prepnutí sa zahodia uložené príkazy spojenia.

* Databázový používateľ v `--database-url` musí byť **bežná rola s `CREATEROLE`** (nie superuser). V schémach
  tenantov nevlastní nič a je členom rolí tenantov bez použitia ich práv, kým neprepne (PostgreSQL 16:
  `WITH INHERIT FALSE`). Reláciu, ktorá zabudne prepnúť alebo prepne na iného tenanta, potom databáza odmietne
  („permission denied“). Na PostgreSQL pred verziou 16 musí byť používateľ `NOINHERIT`
  (`ALTER ROLE denis NOINHERIT`); ak nie je, vytvorenie tenanta sa odmietne s týmto presným príkazom. Superuser
  toto všetko ignoruje: funguje to, ale tenantov od seba delí iba prepínanie programom a program to povie.
* Rola patrí celému **serveru** PostgreSQL, nie jednej databáze. Dve databázy DENIS na jednom serveri (napríklad
  testovacia a produkčná), ktoré majú tenanta s rovnakým id, zdieľajú jeho rolu: pri vytváraní druhého sa to povie a
  zmazanie tenanta zruší jeho schému a rolu ponechá, kým ju druhá databáza ešte používa (4.10.1). Pre testovaciu
  inštaláciu použite vlastný server alebo iné id tenantov.
* Ak databázový používateľ nesmie vytvárať roly (niektoré spravované služby), vytvorenie tenanta sa odmietne s
  jasnou správou. Slabší režim, ktorý by to aj tak urobil, neexistuje.
* Každá schéma tenanta má vlastnú kópiu dátových tabuliek, vlastnú `schema_version` a ohradenie zápisov na každej
  tabuľke. Hlavná schéma (`public`) musí byť najprv na verzii 58 alebo novšej: funkcia ohradenia, tabuľka volieb a
  poznámky záložného uzla existujú raz, tam.
* Zálohy: záloha tenanta je `pg_dump --role=denis_t_acme --schema=t_acme`. Kópia, ktorú si DENIS berie pred
  aktualizáciou, obsahuje `public` a riadiacu schému `denis_control`; každá schéma tenanta `t_<id>`, ktorú vlastní
  jeho rola `denis_t_<id>`, je samostatný archív v priečinku `<copy>.tenants` vedľa nej (4.10.1; predtým boli v
  samotnej kópii, čo vyžaduje superusera). Archívy sa robia jeden po druhom, takže dvaja tenanti môžu byť od seba
  niekoľko minút; každý je sám osebe konzistentný. Ako ich obnoviť: [Aktualizácie](updates.md). Schémy iných aplikácií
  v tej istej databáze v nej nie sú. Odstránenie tenanta zruší jeho schému a rolu nadobro (skoršie zálohy jeho dáta
  stále obsahujú).
* PgBouncer v režime transakcií s DENIS nefunguje (zámky relácie a nastavenia relácie); použite pooling relácií
  alebo priame spojenie.
* Čísla pre veľa tenantov (10, 50, 100) neboli odmerané a žiadne sa nesľubujú.

<!-- source-sha256: c60a996d0fd441af05706df7640dde7f079059b7ba3cfe196ca52f6ae205faa3 -->
