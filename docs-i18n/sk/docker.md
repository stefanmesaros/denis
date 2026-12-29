# Docker

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/docker.md).*

Dva nezávislé spôsoby použitia obrazu: vyberte jeden, nespúšťajte oba nad tým istým dátovým zväzkom.
Všetko nižšie bolo naozaj zostavené a spustené (skutočný `colima`/Docker Engine miestne, nie
predpoklad, že to funguje), vrátane nájdenia a opravy troch skutočných chýb, ktoré sa ukázali len takto. Čo ešte
naozaj nie je overené, je výslovne uvedené, rovnako ako vo zvyšku dokumentácie tohto
projektu.

## Vyskúšajte: vstavané demo, bez skutočného zachytávania

```bash
docker compose up demo
```

Pri prvom spustení nahrá do pomenovaného zväzku vstavané demo údaje (vymyslená firma, 42 zariadení, 17 upozornení),
potom sprístupní konzolu na <http://localhost:8080>. Jednorazové heslo správcu
sa zapíše do `/data/first-admin-password` vnútri kontajnera, čitateľného len pre používateľa kontajnera (protokoly
povedia len, kde je): `docker compose exec demo cat /data/first-admin-password`. Pri prvom prihlásení ho treba zmeniť
a súbor sa potom odstráni. To isté platí pre službu `denis` nižšie
(`docker compose exec denis cat /data/first-admin-password`). Na rozdiel od
`./denis demo && ./denis serve --insecure-no-auth` priamo na počítači z README projektu sa tu vyžaduje skutočné
prihlásenie: `--insecure-no-auth` funguje len vtedy, keď konzola počúva na loopback
adrese, a kontajner dostupný cez zverejnený port taký nie je. Reštart kontajnera
údaje znova nenahrá ani nezmaže (entrypoint nahrá demo len prvýkrát, keď je zväzok prázdny);
ak chcete začať odznova, odstráňte zväzok `denis-demo-data`.

Demo je zverejnené iba na tomto počítači (`127.0.0.1:8080`), lebo hovorí nešifrovaným HTTP. Ak ho chcete otvoriť z
iného počítača, použite SSH tunel alebo zmeňte riadok s portom v `docker-compose.yml` v sieti, ktorej dôverujete. Prvé
spustenie, ktoré sa prerušilo počas načítavania demo údajov, začne načítavanie znova (4.10.1).

Táto cesta nepotrebuje žiadny osobitný režim siete ani capabilities Linuxu: obyčajná bridge sieť, skutočnej
siete sa nič nedotýka.

## Sledovanie skutočnej siete

```bash
DENIS_LISTEN=0.0.0.0:8443 docker compose up -d denis
```

Služba odovzdáva do kontajnera `DENIS_LISTEN` (predvolene `0.0.0.0:8443`) a `DENIS_NO_TLS` (predvolene prázdne, takže
HTTPS so vstavaným certifikátom). `DENIS_LISTEN=127.0.0.1:8443` udrží konzolu miestnu, `DENIS_NO_TLS=true` použite za
reverzným proxy. Pri obyčajnom `docker run` platia vlastné predvolené hodnoty obrazu: nešifrované HTTP na každej
adrese. Vždy, keď kontajner používa sieť hostiteľa, nastavte aj `DENIS_NO_TLS=` (prázdne), inak heslá prechádzajú
sieťou nešifrovane: `docker run --network host -e DENIS_NO_TLS= -e DENIS_LISTEN=0.0.0.0:8443 …`.

**Iba x86-64.** Zverejnený obraz (`ghcr.io/stefanmesaros/denis`) je zostavený pre x86-64 (amd64). Na počítači s ARM64
(Raspberry Pi, Mac s čipom Apple) použite
[inštalátor](deployment.md#inštalácia-na-server-s-linuxom-trvalá-služba), ktorý má programy pre ARM64, alebo si
[obraz zostavte sami](#vlastné-zostavenie) na tom počítači.

**Overenie obrazu (4.10.1).** Od 4.10.1 každý zverejnený obraz podpisuje workflow, ktorý zostavuje vydanie, nástrojom
[cosign](https://docs.sigstore.dev/) a bez uloženého kľúča. S cosign 3:

```bash
cosign verify \
  --certificate-identity https://github.com/stefanmesaros/denis-src/.github/workflows/release.yml@refs/tags/v4.10.1 \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  ghcr.io/stefanmesaros/denis:4.10.1
```

Skončí sa chybou, keď obraz nie je podpísaný alebo ho podpísalo čokoľvek iné. Na obe miesta dajte svoju verziu. Pri
`latest` uveďte v identite verziu, ktorú očakávate: kontrola zlyhá, keď je `latest` iná. `denis-src` je (súkromný)
zdrojový repozitár, ktorého workflow vydania podpisuje; podpis je zaznamenaný vo verejnom logu Sigstore. Tag sa dá
neskôr presunúť; ak chcete mať istotu, čo spúšťate, overte a spustite digest, ktorý vypíše `docker pull`
(`ghcr.io/stefanmesaros/denis@sha256:…`), namiesto tagu. Je to iný základ dôvery než pri stiahnutých programoch: za
workflow ručia Sigstore a GitHub, nie kľúč vydaní DENIS. Obrazy pred 4.10.1 nie sú podpísané.

Služba sa po páde aj po reštarte hostiteľa spustí sama (`restart: unless-stopped`); `docker compose stop denis` ju
nechá zastavenú.

Toto je možnosť, ktorá vyžaduje skutočné kompromisy, vypísané namiesto skrytia v prepínači:

* **`network_mode: host`**: vlastná bridge sieť kontajnera je iný sieťový menný priestor než hostiteľov:
  zachytávanie by videlo len vlastné virtuálne rozhranie kontajnera, nikdy LAN, ktorú musí
  skutočný kolektor sledovať. Host networking zdieľa sieťový zásobník hostiteľa, takže
  kontajner vidí skutočné rozhrania hostiteľa priamo (a je na nich dostupný): žiadne mapovanie portov
  a ani žiadna sieťová izolácia od hostiteľa. Takto sa nástroje na monitorovanie siete v Dockeri
  bežne spúšťajú; stále je to skutočné zníženie izolácie, nie predvolené nastavenie, ktoré by sa malo brať na ľahkú váhu.
* **`cap_add: [NET_RAW, NET_ADMIN]`, `user: root`**: tie isté dve
  capabilities, ktoré `packaging/denis.service` udeľuje vyhradenému neprivilegovanému používateľovi `denis` pri
  inštalácii priamo na Linux cez `AmbientCapabilities`. Najprv sa skúsila **súborová** capability Linuxu (`setcap`),
  aby kontajner rovnakým spôsobom nebežal ako root: nefunguje to, súborová capability
  môže udeliť len to, čo už má *bounding set* capabilities kontajnera, a predvolený bounding set
  Dockeru obe vylučuje. Potvrdené skutočným spustením: `denis --version` zlyhal
  s „Operation not permitted“ v kontajneri, ktorý mal nastavenú súborovú capability, ale žiadna z oboch
  nebola pridaná na úrovni Dockeru. Preto kontajner beží ako root s predvolenou sadou capabilities Dockeru a
  `NET_ADMIN`. Skúsilo sa odobratie všetkých ostatných capabilities (`cap_drop: [ALL]`) a pokazilo zápis do dátového
  zväzku (root stratí `CAP_DAC_OVERRIDE`), preto sa nepoužíva; je to menej úzko ohraničené než inštalácia priamo na počítač.
* S host networking funguje automatická detekcia (rozhranie s predvolenou trasou) rovnako
  ako pri inštalácii priamo na počítač, `--iface` predvolene netreba. Ak chcete sledovať konkrétne
  rozhranie alebo pridať `--mirror-iface` pre port SPAN/zrkadlo, prepíšte príkaz v
  `docker-compose.yml`, napríklad `command: ["run", "--iface", "eth0"]`.

**Čo je tu overené a čo nie.** Obraz sa zostaví, spustí, obsadí svoj port a sprístupní
konzolu so skutočnými demo údajmi cez skutočné prihlásenie, všetko potvrdené tým, že sa to naozaj urobilo. **Skutočné
zachytávanie paketov zvnútra tohto kontajnera v skutočnej sieti overené nebolo**: vlastná
topológia siete tohto vývojového počítača to nenahradí, rovnaká otvorene priznaná medzera ako
pri zostavení pre Windows ([Rýchly štart](quickstart.md)).

## Údaje alebo zálohy na inom disku

Od 4.10.0 vie DENIS uchovávať zálohy, alebo (experimentálne) údaje, na druhom disku
([Prevádzka](operations.md#uchovávanie-údajov-na-inom-disku-denis-storage-4100-experimentálny)). Kontajner potrebuje ten disk ako druhý
zväzok; `/data` zostáva, s kľúčom a súborom, ktorý hovorí, kde sú údaje. Inštalátor sa tu nepoužíva. Na hostiteľovi, s diskom
pripojeným v `/mnt/disk2`:

```bash
sudo install -d -o root -g root -m 700 /mnt/disk2/denis   # the user of the container: root for the "denis" service
```

V `docker-compose.yml` odstráňte `#` pred druhým zväzkom služby `denis` (pri `docker run`:
`--mount type=bind,source=/mnt/disk2/denis,target=/data2`) a potom:

```bash
docker compose up -d denis
docker compose exec denis denis storage backups --to /data2 --db /data/denis.db    # new backups go to the disk

docker compose stop denis                                                       # the data: DENIS must be stopped
docker compose run --rm denis storage move --to /data2 --db /data/denis.db
docker compose up -d denis
```

* Priečinok musí patriť používateľovi, pod ktorým kontajner beží, s režimom 700. Pri službe `denis` je to root; pri kontajneri
  bez `user: root` je to používateľ obrazu `denis` (`docker compose exec demo id` ukáže jeho číslo).
* Použite bind mount priečinka na druhom disku, nie pomenovaný zväzok: pomenovaný zväzok je na disku Dockeru, rovnako ako
  `/data`, a odmietne sa (`storage_same_disk`).
* `--mount` a `create_host_path: false` v Compose spôsobia, že Docker odmietne priečinok, ktorý tam nie je. Krátka forma `-v` by
  vytvorila prázdny na systémovom disku, keď druhý disk nie je pripojený. Takýto priečinok odmietne aj DENIS (`storage_not_mounted`).
* Disk pripojený na hostiteľovi po spustení kontajnera kontajner nevidí: reštartujte ho.

**Neoverené:** v kontajneri to zatiaľ nebežalo; príkazy vyplývajú z entrypointu a kontrol `denis storage`.

## Spustenie vzdialeného agenta

Agent sleduje sieť počítača, na ktorom beží, a hlási hlavnému serveru (pozri
[Viacero lokalít](deployment.md#viac-lokalít-agenti)). Na hlavnom serveri *Lokality → Pridať agenta* vytvorí
token a vypíše tento príkaz so všetkým vyplneným vrátane CA certifikátu hlavného servera. Ručne:

```bash
docker run -d --name denis-agent --restart unless-stopped --no-healthcheck \
  --network host --user root --cap-add NET_RAW --cap-add NET_ADMIN \
  -v denis-agent-data:/data \
  -e DENIS_MASTER=https://MASTER:8081 \
  -e DENIS_AGENT_TOKEN=dat_... \
  -e DENIS_AGENT_ID=branch-1 -e DENIS_AGENT_NAME="Branch office" -e DENIS_AGENT_SITE=Branch \
  -e DENIS_FLOWS=true \
  -e DENIS_MASTER_CA_PEM="$(cat ca.pem)" \
  ghcr.io/stefanmesaros/denis:latest agent
```

Alebo cez Compose, z checkoutu tohto repozitára (obraz zostaví miestne):

```bash
DENIS_MASTER=https://MASTER:8081 DENIS_AGENT_TOKEN=dat_... DENIS_AGENT_ID=branch-1 \
DENIS_MASTER_CA_PEM="$(cat ca.pem)" docker compose up -d agent
```

Čo potrebuje a prečo:

* **`--network host`**: rovnaký dôvod ako pri kolektore vyššie. V bridge sieti by agent videl len
  vlastné virtuálne rozhranie kontajnera, nie LAN. Tým sa odstraňuje sieťová izolácia medzi kontajnerom
  a hostiteľom.
* **`--user root` s `NET_RAW` a `NET_ADMIN`**: zachytávanie paketov a promiskuitný režim, ako pri kolektore
  (obraz beží predvolene pod neprivilegovaným používateľom, ktorý ich v kontajneri nemôže použiť).
* **`--no-healthcheck`**: kontrola stavu obrazu skúša port konzoly a agent žiadny neposkytuje.
* **Odchádzajúce HTTPS na hlavný server** na jeho port pre agentov je jediné potrebné spojenie; agent neotvára žiadny port.
* **`-v denis-agent-data:/data`** uchová malú databázu agenta (`/data/agent.db`) pri výmene kontajnera.
  Bez neho aktualizovaný kontajner začne s prázdnou.
* **`DENIS_MASTER_CA_PEM`** je CA certifikát ako text (*Nastavenia → Prihlasovanie a zabezpečenie → Certifikát HTTPS → Kopírovať pre
  --master-ca-pem*). Vynechajte ho, keď hlavný server používa verejne dôveryhodný certifikát.
* Token je v prostredí kontajnera, takže ho v `docker inspect` uvidí každý, kto smie na tom počítači používať Docker.
  Keď agenta vyradíte, zrušte token na hlavnom serveri (Lokality).
* Agenta v kontajneri aktualizujte výmenou kontajnera za novší obraz (`docker pull`, potom znova
  príkaz); nespoliehajte sa na tlačidlo *Aktualizácia* hlavného servera.

**Neoverené:** tento režim agenta obrazu (entrypoint `agent`, nastavenia z premenných `DENIS_*`, služba
Compose) ešte nebol zostavený a spustený proti skutočnému hlavnému serveru a rovnako ani zachytávanie paketov či
dosiahnutie hlavného servera zvnútra kontajnera v skutočnej sieti. Považujte to za neotestované, kým neuvidíte, že sa agent
objavil v *Lokalitách* vo vašom nastavení, rovnaká otvorene priznaná medzera ako pri kolektore vyššie.

## Skutočné chyby nájdené zostavením a spustením (nie prezeraním)

* Riadok v `.dockerignore` určený na vylúčenie artefaktov z behu (`data/`) vylúčil aj
  `data/vulndata.json`, povinný *zdrojový* súbor (`include_str!` do binárky): zostavenie
  zlyhalo, kým sa to nezúžilo.
* `Serve.listen` (používa služba `demo`) nemal väzbu `env = "DENIS_LISTEN"`, na rozdiel od
  `Run.listen`: nastavenie premennej prostredia potichu nič neurobilo a konzola sa ďalej
  viazala na `127.0.0.1` vnútri kontajnera, nedostupná cez zverejnený port. Opravené v
  `src/main.rs` podľa existujúcej konvencie `Run`.
* `DENIS_NO_TLS=1` nebola platná hodnota: `denis run` sa odmietal spustiť, kým Dockerfile nepoužil `true`. Od 4.10.1 každé
  nastavenie zapnuté/vypnuté prijíma `true`, `1`, `yes` alebo `on` a `false`, `0`, `no`, `off` alebo nič.

Žiadnu z nich by čítanie Dockerfile neodhalilo; všetky tri sa ukázali len
skutočným zostavením obrazu a spustením kontajnera z neho.

## Premenné prostredia

Funguje tu každý prepínač `denis run`/`denis serve` s väzbou `env = "DENIS_..."` (pozri
poznámku v `docs/deployment.md` o súbore prostredia `install.sh`, ktorý má rovnakú konvenciu). Dve
nastavuje samotný obraz a dajú sa prepísať:

| Premenná | Predvolená hodnota obrazu | Význam |
|---|---|---|
| `DENIS_NO_TLS` | `true` | Obyčajné HTTP namiesto vstavaného HTTPS (certifikát podpísaný sám sebou, vygenerovaný kontajnerom, za reverzným proxy zvyčajne prekáža viac, než stojí za to). Zrušte nastavenie (`environment: {DENIS_NO_TLS: ""}`), ak chcete rovnaké HTTPS ako pri inštalácii priamo na počítač. Ovplyvňuje len službu `denis` (zachytávanie); `serve` (služba `demo`) TLS vôbec nepoužíva. |
| `DENIS_LISTEN` | `0.0.0.0:8080` | Adresa, na ktorej DENIS počúva vnútri kontajnera. Pri službe `demo` namiesto toho zmeňte *zverejnený* port v `docker-compose.yml`; pri `denis` (host networking, bez mapovania portov) je to skutočný port, na ktorom ho dosiahnete. |
| `DENIS_DB` | `/data/denis.db` | Kam entrypoint skript povie DENIS ukladať databázu; zodpovedá pripojeniu zväzku, netreba meniť. |

## Vlastné zostavenie

```bash
docker build -t denis:local .
```

Viacstupňové, s [`cargo-chef`](https://github.com/LukeMathWalker/cargo-chef), takže zmena vlastného
zdrojového kódu DENIS nevynúti zakaždým prekompilovanie celého stromu závislostí od nuly:
túto cenu platí len prvé zostavenie (alebo zmena `Cargo.lock`).

<!-- source-sha256: 5bc392d36ef889ab056520dba92cc648cd1e0cd2e66a2c00524307c01a53e919 -->
