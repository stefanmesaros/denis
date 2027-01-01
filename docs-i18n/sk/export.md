# Export údajov: OpenObserve, SIEM (syslog) a Elasticsearch/OpenSearch

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/export.md).*

DENIS vie posielať svoje údaje do [OpenObserve](https://openobserve.ai), takže zákazník, ktorý ho už prevádzkuje
(na logy, výstup hĺbkovej kontroly paketov a pod.), vidí inventár siete, upozornenia a trendy v tej istej konzole.

## Zapnutie

```bash
export DENIS_OPENOBSERVE_USER='root@example.com'
export DENIS_OPENOBSERVE_PASSWORD='…'          # environment only, never a command-line flag
denis run --openobserve-url https://openobserve.example.com
```

| Voľba | Predvolené | Význam |
|---|---|---|
| `--openobserve-url` / `DENIS_OPENOBSERVE_URL` | vypnuté | iba adresa servera (bez cesty, mena používateľa a dopytu) |
| `--openobserve-org` / `DENIS_OPENOBSERVE_ORG` | `default` | organizácia |
| `--openobserve-prefix` | `denis` | predpona názvu streamu |
| `--openobserve-interval` | `15` | sekundy medzi exportnými cyklami (5–3600) |

Pri systemd dajte obe prihlasovacie údaje do `EnvironmentFile=` čitateľného iba pre servisného používateľa.

## Čo sa posiela

| Stream | Obsah | Kedy |
|---|---|---|
| `denis_events` | každá udalosť a upozornenie: druh, závažnosť, skóre, zhrnutie, podrobnosti a meno/IP/MAC zariadenia | hneď, ako nastanú |
| `denis_audit` | kto čo zmenil (prihlásenia, úpravy, správa používateľov a tokenov) | hneď, ako nastane |
| `denis_metrics` | 5-minútové vzorky trendov: zariadenia, online, bajty dnu/von, upozornenia, po lokalitách | keď je vzorka stará 10 minút |
| `denis_assets` | inventár vrátane polí, ktoré udržiavate vy (vlastník, umiestnenie, sériové číslo, kritickosť, zóna, úroveň Purdue…) | pri zmene zariadenia a úplná snímka každých 6 hodín |

Časové pečiatky sú v `_timestamp` (mikrosekundy), v poli, podľa ktorého OpenObserve indexuje. Históriu, ktorá už
existuje, pošle pri prvom zapnutí exportu.

Demo údaje (*Načítať demo údaje*, Nastavenia → Dáta) sú vymyslené a nikdy sa neexportujú: ani ich upozornenia,
ani zariadenia, ani vzorky trendov ich lokalít (4.9.0; overené testami v rámci procesu).

**Zvýšené upozornenia (4.9.0).** Keď DENIS zvýši závažnosť upozornenia, ktoré už bolo exportované (pravidlo tunela,
pozri [pravidlá detekcie](detection-rules.md)), pošle do `denis_events` ešte jeden dokument: rovnaké `id`, novú
`severity` a `score`, podrobnosti s pridaným dôvodom a dve pridané polia, `"update": "raised"` a `raised_at` (kedy
sa zvýšilo, unixové sekundy). `_timestamp` ostáva vlastný čas upozornenia. Ak chcete svoju kópiu opraviť,
ponechajte si pre každé `id` najnovší dokument (aspoň raz, ako všetko tu: zriedkavo príde tá istá aktualizácia
dvakrát). Upozornenie zvýšené pred exportom sa exportuje raz, už zvýšené, bez týchto polí (overené testami v rámci
procesu proti simulovanému koncovému bodu).

## Správanie, na ktoré sa môžete spoľahnúť

* **DENIS nikdy nečaká na OpenObserve.** Pomalý alebo mŕtvy server neovplyvní detekciu ani rozhranie; exportér
  to jednoducho doženie neskôr od uloženej pozície (drží sa v databáze, takže po reštarte pokračuje).
* **Aspoň raz.** Po páde môže dávka prísť dvakrát. Udalosti a záznamy auditu nesú svoje `id`; ak na tom
  záleží pre vaše dashboardy, odstraňujte duplicity podľa neho.
* **Počíta sa len potvrdená dávka** (4.11.0): keď odpoveď nepovie, koľko dokumentov sa uložilo a koľko sa odmietlo
  (bola orezaná alebo proxy odpovedal vlastnou stránkou), export sa zobrazí ako zlyhávajúci a tá istá dávka sa pošle
  znova.
* **Stav je viditeľný**: hlavička zobrazuje `export ok 12s ago` alebo `FAILING` s dôvodom pod tým.
* Dokumenty, ktoré OpenObserve odmietne (napríklad pole, ktorého typ je v rozpore so skoršou schémou), sa
  zalogujú a preskočia namiesto večného opakovania.
* Vzorky trendov, ktoré sa k masteru dostanú od agenta *neskoro* (staršie ako najnovšia už exportovaná vzorka),
  sa neexportujú.

## Bezpečnosť

* Prihlasovacie údaje sa posielajú ako HTTP Basic auth a nikdy sa nelogujú ani nezobrazujú. Používajte
  **https://**; ak použijete obyčajné `http://` na iný stroj, DENIS zaloguje varovanie.
* Použite vyhradeného používateľa OpenObserve, ktorý smie zapisovať iba do týchto streamov.
* Auditný záznam obsahuje mená používateľov a podrobnosti úprav; cieľ považujte za citlivý.

## Neoverené

Exportér je testovaný proti simulovanému koncovému bodu OpenObserve (cesty, overenie, dávkovanie, opakovanie,
pokračovanie). **Zatiaľ nebol vyskúšaný proti skutočnému serveru OpenObserve**: urobte to skôr, než to niekomu
sľúbite.

---

# Export do SIEM (syslog: CEF, LEEF alebo JSON)

*Toto posiela vlastné udalosti DENIS von. Opačný smer, keď DENIS prijíma riadky logov vášho vybavenia, je [Príjem syslogu](syslog-input.md).*

Celé sa nastavuje z konzoly, **Nastavenia → Integrácie → SIEM / Export logov**, bez reštartu: zapnite ho, vyberte
formát a transport, zvoľte, ktoré streamy posielať, a pred uložením skontrolujte cieľ tlačidlom **Odoslať testovaciu
správu**.

* **Formát**: **CEF** (ArcSight; Splunk, QRadar, Wazuh, Microsoft Sentinel, Graylog a ďalšie ho spracujú natívne),
  **LEEF** (vlastný formát IBM QRadar) alebo obyčajný **JSON** (jeden objekt na správu, pre čokoľvek iné: vlastný
  kolektor, …). Všetky tri majú rovnakú obálku syslog RFC 5424; líši sa iba telo. Pre Elasticsearch/OpenSearch
  použite namiesto smerovania JSON cez syslog kolektor transport **Elasticsearch (Bulk API)** nižšie.
* **Prenos**: **UDP** (jeden datagram na správu, pošli a zabudni), **TCP** (správy oddelené novým riadkom, po
  zlyhaní sa opakujú, takže nahromadené správy prídu v poradí) alebo **TLS** (TCP zabalené v šifrovaní, obvyklá voľba
  pri prechode cez čokoľvek iné ako dôveryhodnú LAN alebo VPN). DENIS overuje
  certifikát kolektora proti svojmu vstavanému zoznamu verejných autorít, nie proti zoznamu operačného systému.
  Pre kolektor s certifikátom od **vlastnej autority** alebo s certifikátom podpísaným sebou samým vložte ten certifikát (PEM) do
  nastavení (4.10.1): potom sa dôveruje iba jemu a meno v certifikáte sa stále overuje. Neoverovať vôbec je
  posledná možnosť, výslovná voľba. Obe platia iba pre syslog cez TLS: certifikát Elasticsearchu sa overuje vždy.
* **Posielať dĺžku pred každou správou** (4.10.1, TCP a TLS): octet counting, rámcovanie, ktoré cez TLS žiada
  RFC 5425. Predvolene vypnuté, takže existujúci kolektor dostáva to, čo predtým. Zapnite ho pre kolektor, ktorý cez TLS
  odmieta správy ukončené novým riadkom, napríklad pre [vstup syslogu](syslog-input.md) iného DENIS.
* **Streamy**, každý samostatne zapnutý alebo vypnutý:
  * **Udalosti a upozornenia** — všetko, čo detektor vyvolal (rovnako, ako posielalo každé vydanie DENIS pred týmto);
    udalosti úrovne `info` sa preskakujú ako šum pre SIEM.
  * **Zistenia** — trvalé slabiny (softvér po ukončení podpory, známe zneužívané zraniteľnosti, rizikové otvorené
    porty, …). Nemajú prirodzené poradie, preto sa každé pošle raz, pri prvom zistení, a znova, ak zmizne a neskôr sa
    vráti. Od 4.10.1 sú to otvorené zistenia stránky Zistenia (pozerá sa na ne každých päť minút): riziko, ktoré
    niekto prijal, sa neposiela a zistenia o pokrytí kontrolami áno. Jednotlivé riadky importovaného skenera
    zraniteľností sa neposielajú.
  * **Auditný záznam** — kto čo v konzole zmenil. Od 4.10.1 má každý záznam aj pole `detail`: podrobnosti zmeny ako
    text JSON, najviac 1 024 znakov. Môžu menovať ľudí, zariadenia a adresy, nikdy nie heslo ani kľúč.
  * **Incidenty** — jeden záznam na [incident](incidents.md), ktorý bol otvorený, eskalovaný, potvrdený, vyriešený
    alebo znova otvorený, každý s jeho `status` po zmene (a pri vyriešení s jeho `disposition`); nikdy sa neopakuje za
    každé upozornenie, ktoré už bolo poslané vyššie cez **Udalosti a upozornenia**. Od 4.4 tento stream ide cez rovnakú
    doručovaciu frontu ako notifikačné kanály ([Upozorňovanie](alerting.md#čo-sa-stalo-so-správou)): SIEM, ktorý je
    chvíľu nedostupný, dostane záznamy po návrate (až 24 hodín), a záznam, ktorý sa nedá poslať, je uvedený v
    *Nastavenia → Oznámenia → Doručenia*. Doručenie je aspoň raz: po páde medzi odoslaním a jeho zaznamenaním môže
    záznam prísť dvakrát, preto duplicity odstraňujte podľa `incidentId` spolu s akciou a časom.

Správa CEF vyzerá takto (LEEF a JSON nesú rovnaké polia vo vlastnom formáte):

```
<163>1 2026-09-20T21:42:48Z denis-host denis - arp_conflict - CEF:0|DENIS|DENIS|1.13.0|arp_conflict|192.0.2.10 claimed by two devices|8|rt=1789940568000 cs1Label=score cs1=85 src=192.0.2.130 smac=02:00:5e:10:00:01 shost=Laptop-42 msg=+60 claims the gateway address; +25 first seen 2 min ago eventId=7
```

* Facility `local4`; závažnosť syslog error / warning / notice pre vysokú / strednú / nízku; závažnosť CEF 1–10.
* Polia: `src` (IP), `smac`, `shost` (meno zariadenia), `cs1` skóre, `eventId`, `site` (pre agentov), `basis` (tri druhy
  upozornení, 4.10.0), `msg` dôvody skóre alebo pri zistení, čo s ním robiť, `rt`/`devTime` čas udalosti.
* Podobne ako export do OpenObserve beží každý stream od vlastnej uloženej pozície v databáze, takže mŕtvy SIEM
  nikdy neovplyvní detekciu, a doručenie je aspoň raz (duplicity udalostí odstraňujte podľa `eventId`).
* **O čo sa upozornenie opiera (4.10.0):** upozornenie `remote_access_tool`, `vpn_tunnel_start` alebo
  `ot_remote_access_path` nesie `basis=<value>` (JSON: `"basis"`; ECS: `labels.basis`) s jednou z hodnôt `content`,
  `content_best_guess`, `name`, `protocol_number` alebo `port`. `port` je odhad: videlo sa iba číslo portu.
  `content_best_guess` je zhoda so signatúrou, ktorá je najlepší odhad a zatiaľ nie je overená na skutočnej prevádzke.
  Rovnaké slová sú v zhrnutí, napríklad „(odhad z portu, obsah nevidený)“. Upozornenie napísané pred 4.10.0 `basis`
  nemá. `basis` nie je pole slovníka CEF; SIEM, ktorý CEF spracúva prísne, ho ponechá ako rozšírenie. Ostatné druhy
  upozornení ho nenesú.
* Upozornenia z demo údajov sa nikdy neposielajú (4.9.0).
* **Zvýšené upozornenia (4.9.0):** upozornenie, ktoré už bolo poslané a odvtedy zvýšené, sa pošle ešte raz ako
  aktualizačný záznam: rovnaké `eventId`, nová závažnosť a skóre (`cs1`), dôvody s pridaným riadkom a pridané pole
  `update=raised` (JSON: `"update": "raised"`; ECS: `labels.update`). Nahraďte svoju kópiu záznamom, ktorý nesie
  toto označenie. Upozornenie zvýšené pred odoslaním odíde raz, už zvýšené, bez označenia (overené testami v rámci
  procesu s UDP prijímačom). Aktualizačné záznamy idú za streamom udalostí: posielajú sa iba, kým je zapnutý.
* LEEF nesie vetu záznamu ako `summary` a formát svojho času pomenúva ako `devTimeFormat` (4.10.1).
* Text zo siete (mená zariadení, názvy hostiteľov) sa escapuje, takže nemôže sfalšovať pole CEF/LEEF ani ďalší
  záznam, v žiadnom z troch formátov.
* Stav sa zobrazuje v hlavičke (`syslog ok …` / `FAILING`). Od 4.5 cieľ, ktorý zlyháva, zobrazuje `FAILING` s chybou
  (odmietnuté spojenie, expirovaný certifikát) a ponechá čas posledného úspechu; predtým riadok stále hovoril `ok` s
  čoraz starším časom. Počet odoslaných záznamov je od spustenia DENIS.
* Pri prvom zapnutí exportu každý stream začína od začiatku uloženého: pošle sa celá história udalostí a auditný
  záznam, až 20 000 záznamov každých 15 sekúnd (zdokumentované; voľba „začať odteraz“ sa neponúka).
* Nastavenia uložené starším vydaním, ktoré novšie už neprijíma (sprísnené pravidlo), ponechajú export bežať ako
  nakonfigurovaný: stránka nastavení menuje, čo je zle (`invalid` v `GET /api/siem`), a riadok v hlavičke zobrazuje
  `FAILING` s textom *Uložené nastavenia exportu SIEM už nie sú platné*, kým sa neopravia a neuložia. Pred 4.5 takéto
  nastavenia export vypli bez slova.
* V dvojici s vysokou dostupnosťou exportuje iba vedúci uzol (4.5): uzol, ktorý stratil svoj lease, neposiela nič a
  neposúva žiadnu pozíciu.
* **Odoslať testovaciu správu** cez UDP môže povedať iba *odoslané*: UDP nemá odpoveď, takže zatvorený port alebo
  kolektor, ktorý správu zahodí, vyzerajú rovnako (`unconfirmed: true` v odpovedi).

## Starší prepínač `--syslog`

```bash
denis run --syslog udp://siem.example.com:514        # or tcp://…:6514, or tls://…:6514
```

Stále funguje pre inštaláciu bez obsluhy alebo skript správy konfigurácie: CEF, iba stream udalostí, presne ako
predtým. Iba **naplní** vlastné nastavenie konzoly, raz, keď tam ešte nič nebolo uložené; potom je rozhodujúce
Nastavenia → Integrácie → SIEM / Export logov a prepínač sa pri každom ďalšom spustení ignoruje.

---

# Export do Elasticsearch / OpenSearch (ECS cez Bulk API)

Tá istá stránka **Nastavenia → Integrácie → SIEM / Export logov**, transport **Elasticsearch (Bulk API)**: dokumenty
idú priamo do indexu alebo dátového streamu cez `POST .../_bulk`, v tvare
[Elastic Common Schema](https://www.elastic.co/guide/en/ecs/current/index.html), bez Logstash alebo Filebeat medzi
tým a bez obálky syslog. Výberom tohto transportu sa formát automaticky prepne na `ecs`; je to jediný formát, ktorý
tento transport prijíma.

* **Elastic URL**: celá základná adresa, napr. `https://es.example.com:9200`. Musí byť `https://` (alebo loopback
  adresa na miestne testovanie). Meno používateľa a heslo v URL (`https://user:pass@…`) sa od 4.5 odmietajú: ukladali
  by sa a zobrazovali v čistom tvare; použite API kľúč. Skôr uložené sa nikdy neukáže späť.
* **Index alebo dátový tok**: kam sa dokumenty zapisujú, napr. `denis-events`.
* **API kľúč** (voliteľný): posiela sa ako `Authorization: ApiKey <key>`. Ako každé iné tajomstvo v DENIS ho konzola
  nikdy neukáže späť; opätovné uloženie formulára bez jeho prepísania ponechá už uložený a výslovne prázdne pole ho
  vymaže. Od 4.5 sa ukladá zapečatený vo vlastnom riadku (`siem.api_key`) ako ostatné tajomstvá integrácií, takže nie
  je v zálohe: po obnove ho zadajte znova (hlásenie o obnove ho menuje). Kľúč, ktorý staršia verzia držala v
  nastaveniach exportu, sa tam presunie pri prvom spustení.
* **Streamy** (udalosti/zistenia/audit/incidenty) fungujú presne ako pri syslogu, zapínajú sa samostatne, rovnaké
  doručenie aspoň raz s kurzorom, rovnaký riadok stavu v hlavičke.

Skupiny polí ECS dokumentu: `event.*` (kind, action, reason, severity 0–3, risk_score), `source.ip`/`mac`,
`host.name`, `observer.*` (samotný DENIS a `observer.name` pre hlásiaceho agenta/lokalitu), `user.name` a `labels.*`
pre všetko ostatné, čo DENIS nesie a pre čo ECS nemá vyhradené pole (`eventId`, `assetId`, …), teda vlastné miesto
ECS pre voľné rozšírené údaje namiesto vymýšľania nových skupín polí najvyššej úrovne.

```json
{"@timestamp":"2026-09-20T21:42:48Z","ecs":{"version":"8.11"},"event":{"kind":"event","category":["network"],"action":"arp_conflict","reason":"192.0.2.10 claimed by two devices","severity":3,"risk_score":85},"message":"192.0.2.10 claimed by two devices","source":{"ip":"192.0.2.130","mac":"02:00:5e:10:00:01"},"host":{"name":"Laptop-42"},"observer":{"product":"DENIS","vendor":"DENIS","type":"network-monitor","version":"2.9.0","hostname":"denis-host"},"labels":{"eventId":"7"}}
```

Odpoveď Bulk API sa číta pre každý dokument (4.10.1; predtým sa požiadavka s odpoveďou 200 počítala ako doručená, nech
sa s jej dokumentmi stalo čokoľvek). Dokument, ktorý Elasticsearch odmietne pre neho samotného (400, napríklad pole,
ktoré nesedí s mapovaním indexu), sa preskočí, zapíše sa s dôvodom do logu DENIS a započíta sa v riadku stavu exportu
(`refused` v API). Keď sa niektoré dokumenty neprijali z iného dôvodu (429 preťaženie, 401, 403, 5xx), keď bol
odmietnutý každý dokument, alebo keď odpoveď nie je odpoveďou Bulk API, export sa ukáže ako zlyhávajúci a nič sa
nepreskočí: dokumenty sa pošlú znova. Každý má id vytvorené z vlastného obsahu (`create` s `_id`), takže ten, ktorý už
dorazil, sa v indexe neuloží dvakrát. Id zistenia sa tvorí zo zistenia a z času, keď sa otvorilo (4.11.0), takže to,
ktoré sa neskôr pošle znova, je ten istý dokument. Zistenia a incidenty idú v požiadavkách s najviac 500 dokumentmi a
to, čo jedna požiadavka doručila, sa neposiela znova, keď ďalšia zlyhá. Počet odpovedí sa musí rovnať počtu poslaných
dokumentov. V data streame to platí v rámci jeho aktuálneho podkladového indexu. API kľúč
potrebuje pre index oprávnenie `create_doc`.

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým vypisovali na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) za popiskom, ktorý vysvetľuje; „Viac v dokumentácii“ v nej vedie sem.

* Report je snímka vašej siete v jednom okamihu: zariadenia, zistenia, prijaté riziká, upozornenia, trendy, prehľad súladu a od 4.8.0 sekcia o používaní AI (pozri [Viditeľnosť AI](ai-visibility.md#v-uloženom-reporte)). Reporty sa uchovávajú tu na serveri DENIS, takže môžete otvoriť, stiahnuť alebo vytlačiť ten z minulého mesiaca znova, pre audítora alebo zákazníka.

<!-- source-sha256: cfb4127cb448c39a55c023fe2823cada75356f0cf5bd72ea4e5c45e590580cef -->
