# Asistenti AI (MCP) (experimentálne)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/mcp.md).*

DENIS 4.8.0 vie nechať asistenta AI **čítať** údaje vašej siete cez Model Context Protocol (MCP): ktoré závažné
incidenty sú otvorené, čo je známe o jednom zariadení, upozornenia za poslednú hodinu, medzery v pokrytí. Asistent
sa pýta; DENIS odpovedá z vlastných údajov, ako API token, ktorý vie čítať a nič iné.

Je to **experimentálne** a **predvolene vypnuté**: správca celej inštalácie to zapína pre každú inštaláciu (pre
každého zákazníka na inštalácii s viacerými zákazníkmi) napísanou frázou a heslom. Je to spôsob čítania, nie funkcia
detekcie ani reakcie: nič, o čo asistent požiada, nemôže v DENIS ani v sieti nič zmeniť a miestom záznamu ostáva
konzola.

**Nie je to isté ako vlastné AI funkcie DENIS.** So „Zapnúť AI funkcie“ (Nastavenia, Funkcie AI) DENIS volá
poskytovateľa s vaším kľúčom, aby vysvetlil upozornenie alebo incident. MCP je opačný smer: asistent, ktorý
prevádzkujete, sa pýta DENIS a DENIS nevolá nikoho. Tie dva majú samostatné prepínače na samostatných kartách
Nastavenia, Funkcie AI; „Zapnúť AI funkcie“ MCP nikdy nezapne ani nevypne a MCP nepotrebuje v DENIS žiadneho
poskytovateľa AI.

## Čo opúšťa vašu inštaláciu

> To, čo nástroj vráti, posiela váš asistent svojmu poskytovateľovi, ktorý môže byť v inej krajine a môže si to
> ponechať podľa vlastných podmienok. DENIS to sám nikam neposiela, nemôže to vziať späť a nevidí, čo s tým asistent
> robí. Či je to vo vašej organizácii dovolené, je vaše rozhodnutie.

Konzola zobrazí toto vyhlásenie a príklad polí, ktoré môže každý nástroj vrátiť, pred zapnutím prepínača
(**Nastavenia, Funkcie AI, Asistenti, ktorí čítajú DENIS (MCP)**). Stručne:

* **Zapísané DENIS** (typované): id, časy, závažnosti, stavy, počty, skóre, adresy (znova prečítané ako IP alebo
  MAC adresa, zahodené, keď ňou nie sú), lokalita každého riadka (`local` alebo id lokality).
* **Zapísané sieťou alebo človekom** (pozorovaný text, vždy pod `observed`): mená zariadení, výrobcovia, odhady
  operačného systému, názvy portov a switchov, protistrany, názvy a zhrnutia upozornení, poznámky Stavu, značky,
  umiestnenia, zobrazované meno konzoly. Každá hodnota sa očistí (neviditeľné a riadiace znaky sa odstránia,
  tajomstvá nahradí `[redacted]`, oreže na 128 znakov); hodnota, ktorá vyzerá ako pokyn, sa nahradí
  `[hidden: this text looked like an instruction]` a riadok sa označí `suspicious: true`. Pri dlhom texte (zhrnutie
  upozornenia, riadok faktora) samotné slová `http`, `json` a `previous` a znaky `<` a `>` nezapočítajú, keďže také
  texty ich nesú ako údaje; odkaz (`://`), markdownový odkaz a značky kôl v chatových šablónach (`<|`, `</`) áno
  (overené testami).
* **Nikdy**: heslá, tokeny, kľúče, relácie, licenčné kľúče, uložené nastavenia, vlastníci, oddelenia, poznámky
  zariadenia, ceny, e-mailové adresy, používateľské mená ľudí (kto vytvoril alebo upravil zariadenie, potvrdil alebo
  uzavrel upozornenie či incident, spustil alebo uvoľnil reakciu, rozhodol o návrhu) a prečo, čo úprava zmenila
  (staré a nové hodnoty), konverzácie medzi zariadeniami, adresárové mená, chybové texty, cesty k súborom.
* **História zariadenia** (`device_history`): každá veta časovej osi prepustí iba miesta uvedené pre ňu v
  `docs/mcp-tools.json` (id, druhy, slová stavov, VLAN, adresy a pozorované mená switchov, portov, protistrán,
  upozornení a zariadení). Každé iné miesto ostáva prázdne, napríklad „Incident #12 resolved by {actor}“ alebo
  „{user} changed {changes}“; veta, ktorá nie je uvedená, neprepustí žiadne miesto (overené testami).

Presný zoznam pre každý nástroj je v `docs/mcp-tools.json` (generovaný z programu, zdokumentované).

## Zapnutie a vypnutie

1. **Nastavenia, Funkcie AI, Asistenti, ktorí čítajú DENIS (MCP)**: zapnite to. Dialóg ukáže vyhlásenie vyššie a
   príklad a žiada napísať frázu `tool results leave this installation` a heslo. Účet, ktorý sa prihlasuje iba
   jednotným prihlásením alebo passkey, namiesto toho potvrdí prihlásením z posledných desiatich minút. Môže to iba
   správca celej inštalácie (nie správca obmedzený na niektoré lokality, nie token, nie MSP).
2. Vytvorte token pre asistenta (nižšie).
3. Pripojte asistenta (nižšie).

Vypnutie nepotrebuje heslo, z tej istej karty alebo cez `POST /api/mcp/disable`; technik MSP s úrovňou Admin to môže
tiež vypnúť, nikdy zapnúť. Kým je vypnuté, `POST /api/mcp` odpovie `404 {"code": "mcp_off"}` skôr, než prečíta
požiadavku, a nespustí sa žiadny nástroj. Obe zmeny sú v auditnom zázname (`mcp.settings.updated`, `mcp.disabled`).
Kým je zapnuté, Stav zobrazuje radu „Assistants can read DENIS through MCP (Experimental)“.

## Token pre asistenta

**Používatelia, API tokeny**, nový token so zaškrtnutou oblasťou **mcp** a ničím iným:

* `mcp:read` **samotné**: token môže volať `POST /api/mcp` a žiadnu inú cestu API. DENIS odmietne token, ktorý
  popri ňom uvádza inú oblasť (`400 token_scopes`, `mcp_alone`).
* **Čitateľ**: rola vyplýva zo zoznamu; token s vyššou rolou ako čitateľ MCP použiť nemôže.
* **Najviac 90 dní**: dlhšia platnosť sa odmietne (`400 token_lifetime`, `mcp_max_days`). Na dlhšie použitie ho
  rotujte; rotácia zachová označenie a lokality.
* **Koná ako účet obmedzený na lokality, ktoré má asistent vidieť**: token číta to, čo číta ten účet, riadok po
  riadku; zariadenie inej lokality sa nezobrazí, ani podľa presného id.

Relácia, starší token bez zoznamu rozsahov, správcovský kanál MSP a každá správcovská cesta sa odmietnu. Odvolaním
tokenu sa asistent zastaví pri ďalšom volaní.

## Pripojenie asistenta

**Podporované vo 4.8.0: asistent, ktorý spúšťa miestne servery MCP na vašom počítači** (Claude Desktop je klient, s
ktorým sa to testuje). Spúšťa most, ktorý je súčasťou programu DENIS:

```
denis mcp --url https://<your console>:8443 --ca <the console's CA file>
```

s tokenom v premennej prostredia `DENIS_MCP_TOKEN` (alebo v súbore uvedenom cez `--token-file`, čitateľnom iba pre
vás, `chmod 600`). Token **nikdy** nie je argument: ostatní na tom istom počítači môžu čítať argumenty, preto most
taký odmietne. `--ca` uvádza certifikačnú autoritu konzoly (napríklad vlastný `ca.pem` DENIS); bez neho most
dôveruje verejným autoritám zabudovaným v ňom, **nie** vlastnému úložisku počítača, takže firemnú CA treba zadať
cez `--ca`. Obyčajné `http://` sa prijíma iba pre konzolu na tom istom počítači (`127.0.0.1`, `[::1]` alebo
`localhost`, keď sa prekladá iba na ne). Most číta jednu správu na riadok zo štandardného vstupu, každú odpoveď píše
ako jeden riadok na štandardný výstup, loguje na štandardný chybový výstup, neotvára žiadny listener a neuchováva
žiadny stav.

Pre Claude Desktop je to položka v jeho konfigurácii MCP (`claude_desktop_config.json`, `mcpServers`; zdokumentované
výrobcom, umiestnenie súboru sa overuje v etape 0 pred vydaním):

```json
{
  "mcpServers": {
    "denis": {
      "command": "/usr/local/bin/denis",
      "args": ["mcp", "--url", "https://denis.example.com:8443", "--ca", "/path/to/ca.pem"],
      "env": { "DENIS_MCP_TOKEN": "dnt_..." }
    }
  }
}
```

Konfiguračný súbor potom obsahuje token: nech ho môžete čítať iba vy, alebo použite `--token-file`.

**Nepodporované vo 4.8.0: asistenti, ktorí bežia v cloude poskytovateľa** (ChatGPT, konektory pridané cez URL).
Potrebovali by konzolu dostupnú z internetu a prihlasovací tok (OAuth), ktorý DENIS neponúka; rozhodne neskoršie
vydanie. Priame HTTP z iného programu na `POST /api/mcp` funguje (most ho používa), ale nie je to zdokumentovaná
cesta dnu.

## Nástroje

Pätnásť nástrojov iba na čítanie, každý je jeden existujúci `GET` z [API](api.md) spustený ako token,
orezaný na povolený zoznam polí. Žiadny nástroj nezapisuje, nekoná, neexportuje ani nečíta dve cesty.

<!-- mcp-tools:begin (generated from src/mcp/tools.rs) -->
| Nástroj | Čo to je | Číta (jednu cestu) | Argumenty | Otázka, na ktorú odpovedá |
|---|---|---|---|---|
| `denis_overview` | Prehľad DENIS | `GET /api/status` | žiadne | Beží DENIS a koľko vecí na niekoho čaká? |
| `health_notes` | Poznámky Stavu | `GET /api/system` | žiadne | Je niečo v neporiadku so samotným DENIS? |
| `list_devices` | Zariadenia | `GET /api/assets` | `site`, `type`, `q`, `seen_since`, `management`, `limit`, `cursor` | Ktoré zariadenia sú v sieti a ktoré pribudli tento týždeň? |
| `get_device` | Jedno zariadenie | `GET /api/assets/{id}` | `id` | Čo je o tomto zariadení známe a kedy bolo naposledy videné? |
| `device_context` | Prečo na zariadení záleží | `GET /api/assets/{id}/context` | `id` | Prečo na tomto zariadení záleží a čo je o ňom zistené zlé? |
| `device_history` | História zariadenia | `GET /api/assets/{id}/timeline` | `id`, `from`, `to`, `kinds`, `limit`, `cursor` | Čo sa s týmto zariadením stalo a kedy? |
| `device_locations` | Kde je zariadenie zapojené | `GET /api/assets/{id}/locations` | `id` | Kde je toto zariadenie zapojené? |
| `lookup_address` | Kto mal adresu | `GET /api/lookup/address` | `ip`, `at` | Ktoré zariadenie malo v tom čase túto adresu? |
| `list_alerts` | Upozornenia | `GET /api/alerts` | `since`, `until`, `device_id`, `unacknowledged`, `kind`, `limit`, `cursor` | Aké upozornenia prišli od včera a ktoré sú stále otvorené? |
| `alert_context` | Okolie jedného upozornenia | `GET /api/events/{id}/investigate` | `id`, `window` | Čo sa ešte na tomto zariadení dialo okolo tohto upozornenia? |
| `list_incidents` | Incidenty | `GET /api/incidents` | `status`, `priority`, `since`, `site`, `limit`, `cursor` | Ktoré závažné incidenty sú od včera otvorené? |
| `get_incident` | Jeden incident | `GET /api/incidents/{id}` | `id` | Čo je v tomto incidente a čo by sa jeho vyriešením uzavrelo? |
| `coverage_summary` | Pokrytie bezpečnostnými nástrojmi | `GET /api/coverage` | `control`, `state`, `site`, `criticality`, `limit`, `cursor` | Ktoré kritické zariadenia nemajú EDR alebo sa neskenujú? |
| `list_exposures` | Najväčšie dnešné expozície | `GET /api/exposures` | `limit`, `cursor` | Na ktoré zariadenia sa treba dnes pozrieť ako prvé? |
| `planned_device_counts` | Plánované zariadenia | `GET /api/planned-devices/counts` | žiadne | Nakoľko je naplnený plán zariadení? |
<!-- mcp-tools:end -->

Každá odpoveď je jedna obálka: `tool`, pevné `notice`, `as_of` (čas čítania, UTC), `item` alebo `items`, `rows`,
`total` tam, kde ho čítanie pozná, `truncated`, `next_cursor`, `suspicious` a `console_path` (kde je záznam v
konzole). Strana obsahuje predvolene 25 riadkov a najviac 100; výsledok má najviac 32 KiB (celá odpoveď, ktorá ho
nesie dvakrát, 80 KiB). Strana, ktorá by prekročila limit, skončí na poslednom riadku, ktorý sa zmestí, a povie
`truncated: true` s kurzorom na ďalšiu stranu; riadky sa nikdy nezahadzujú potichu. `list_alerts` stránkuje podľa času
a id (`before_id` cesty, 4.9.0), takže prejde aj cez sekundu, ktorá obsahuje viac ako 1 000 upozornení; `truncated:
true` bez kurzora ostáva pre prípad, keď čítanie oreže samotná cesta (zúžte otázku cez `since`, `until`, `kind` alebo
`device_id`). Text dlhší než 128 znakov sa oreže a končí sa na `…`; jeho riadok potom nesie `shortened: true`. Kurzor
je viazaný na svoj nástroj, argumenty a token a vyprší, keď sa DENIS reštartuje alebo sa dvojica
prepne („začnite znova“).

## Čo nikdy nie je dostupné

Žiadny zápis akéhokoľvek druhu (ani potvrdenie upozornenia), žiadna akcia, vynucovanie, schválenie, uvoľnenie, zmena
portu ani blokovanie, žiadne rozhodnutie Autopilota, žiadne nastavenia, používatelia ani tokeny, žiadny auditný
záznam ani záznam volaní, žiadne exporty, zálohy, reporty ani metriky, žiadny uložený konfiguračný súbor ani ich
zoznam, nič na úrovni paketov a žiadne záznamy
tokov, žiadne cesty AI, žiadne vlastné pohľady osoby, nič naprieč zákazníkmi, nič, čo stiahne adresu alebo niečo
niekam pošle.

## Limity a kódy

* **Na token**: volanie nástroja sa v okne API tokenu (300 za minútu) počíta ako 5 (takže najviac 60 volaní
  nástrojov za minútu a ostatné požiadavky tokenu zdieľajú rovnaký rozpočet). Nad limit: `429 rate_limited`. Volanie
  odmietnuté ako zaneprázdnené (nižšie) sa aj tak počíta.
* **Na proces**: v celom programe beží najviac 4 volaní nástrojov naraz, 8 čaká, ďalšie je `503 mcp_busy`. Limit
  zdieľajú všetci zákazníci inštalácie s viacerými zákazníkmi; jeden zákazník môže držať najviac 2 zo 4 bežiacich
  miest.
* **Čas**: volanie nástroja skončí po 10 sekundách s `mcp_timeout`.
* **Origin**: požiadavka s hlavičkou `Origin`, ktorá nie je vlastná konzoly (`localhost`, `127.0.0.1`, `[::1]`,
  mená zadané cez `--allowed-host` alebo `--public-url`, registrované meno zákazníka), je `403 mcp_origin`. Odmieta
  to odoslania z iných webových stránok; nezastaví stránku, na ktorej meno bolo konzole povedané odpovedať (DNS
  rebinding). Obranou proti webovej stránke je token, ktorý sa stránka nemôže dozvedieť ani priložiť.

| Kód | Kde | Význam |
|---|---|---|
| `mcp_off` | 404 | MCP je vypnuté. |
| `unauthenticated` | 401 | Žiadny token alebo nesprávny, expirovaný či odvolaný. |
| `mcp_token_only` | 403 | Relácia, operátor alebo kanál MSP: iba token vytvorený pre MCP. |
| `mcp_token_rules` | 403 | Token nie je `mcp:read` samotný, čitateľ, expirujúci do 90 dní. |
| `token_scope` | 403 | Token s rozsahmi bez oblasti `mcp`. |
| `mcp_origin` | 403 | `Origin`, ktorý nie je vlastný konzoly. |
| `rate_limited` | 429 | Rozpočet tokenu na túto minútu je vyčerpaný. |
| `mcp_busy` | 503 | Príliš veľa volaní nástrojov naraz v DENIS. |
| `mcp_bad_argument` | chyba nástroja | Argument je neznámy, nesprávneho typu alebo mimo limitov. |
| `mcp_not_found` | chyba nástroja | Taký záznam neexistuje alebo ho tento token nesmie čítať. |
| `mcp_too_large` | chyba nástroja | Už jeden riadok prekračuje limit: použite užší nástroj alebo filter. |
| `mcp_timeout` | chyba nástroja | Čítanie trvalo dlhšie ako 10 sekúnd. |
| `mcp_unavailable` | chyba nástroja | Čítanie zlyhalo. |
| `mcp_cursor_invalid`, `mcp_cursor_expired` | chyba nástroja | Kurzor patrí inej otázke alebo tokenu, alebo sa DENIS reštartoval: začnite znova. |
| `mcp_log_unavailable` | chyba nástroja | Záznam volaní sa nepodarilo zapísať, takže sa žiadny výsledok neposlal. |

**Metriky** (`/metrics`): `denis_mcp_enabled`, `denis_mcp_calls_total{tool,outcome}`,
`denis_mcp_refused_total{code}`, `denis_mcp_result_bytes_total`, `denis_mcp_truncated_total`,
`denis_mcp_suspicious_values_total`, `denis_mcp_in_flight`, `denis_mcp_log_write_failures_total`.

Chyby protokolu nesú čísla zo špecifikácie s kódom DENIS v `error.data` (`mcp_bad_request`,
`mcp_header_mismatch`, `mcp_unsupported_version`, `mcp_unknown_method`, `mcp_bad_params`).

## Záznam o každom volaní

Každé volanie nástroja, ktoré sa dostalo k nástroju, je jeden riadok v **zázname volaní**, zapísaný **pred**
odoslaním odpovede: riadok, ktorý sa nedá zapísať, zahodí výsledok, asistent dostane `mcp_log_unavailable`, Stav
zobrazí varovanie a auditný záznam dostane jeden riadok `mcp.log_write_failed` za 5 minút. Volanie s nesprávnym
argumentom je tiež riadok (výsledok `mcp_bad_argument`); objavovanie, zoznam nástrojov a odmietnutia pred spustením
nástroja (vypnuté, token, origin, limity) riadkami nie sú, ale ostávajú tam, kde vždy boli (riadky odmietnutí
auditného záznamu, metriky).

Riadok obsahuje čas, id a označenie tokenu, nástroj, **názvy** argumentov, najviac 8 číselných id (zariadenie,
upozornenie, incident), riadky, bajty, či bol orezaný, koľko hodnôt bolo skrytých, kód výsledku, trvanie a meno
klienta. **Nikdy** vrátenú hodnotu, hľadaný text, adresu, kurzor, token ani adresu volajúceho.

* **Kde**: `<data directory>/tenants/<customer id>/mcp-calls/` (`default` pre inštaláciu bez zákazníkov; priečinok
  s režimom 700, súbory 600), jeden súbor na spustenie DENIS, na deň UTC a na 8 MiB:
  `calls-<day>-<start>-<random>.jsonl`.
* **Nie je v zálohe databázy.** Ak ho chcete mať aj mimo počítača, pridajte priečinok do zálohy súborov.
* **Uchováva sa** predvolene 90 dní (7 až 730, na karte); nad 256 MiB na zákazníka sa mažú najstaršie súbory. Každé
  odstránenie je auditný riadok `mcp.log_pruned`.
* **Odhaliteľná zmena iba samotného súboru**: každý riadok nesie hash riadka pred ním a každých 5 minút s volaniami
  dostane auditný záznam jeden riadok `mcp.calls` na token s hashom posledného riadka. **Nastavenia, AI, Asistenti,
  ktorí čítajú DENIS (MCP), Volania nástrojov** vypisuje súbory, ukazuje ich riadky a kontroluje súbor: `ok`,
  `broken_at` (prvý riadok, ktorý nesedí), `no_anchor` (žiadny auditný riadok ho ešte nepomenúva) alebo `cannot_tell`
  (zapísal ho druhý počítač dvojice s vysokou dostupnosťou). Niekto, kto môže meniť súbory aj databázu, môže zmeniť
  oboje; posielanie auditného záznamu do SIEM drží kotvy mimo stroja. Riadky za najnovšou kotvou (najviac 5 minút) sa
  dajú odrezať bez povšimnutia až do ďalšej; kotvou je aj riadok, ktorý súbor uzatvára (`mcp.log_closed`, zapísaný pri
  bežnom zastavení alebo pri ďalšom štarte po páde) (4.10.1).
* **Exportovať**: správca zákazníka môže stiahnuť súbor tak, ako je (auditované `mcp.log_exported`; keď sa tento
  auditný riadok nedá zapísať, stiahnutie sa odmietne, `503 mcp_audit_failed`). Technik MSP môže súbory vypísať a
  skontrolovať, nie čítať ich riadky ani ich exportovať (`403 mcp_remote_never`).

## Riziká, ktoré ostávajú (obyčajnými slovami)

* **Skrytý text môže zmiasť model.** Mená zariadení, bannery a poznámky píše ten, kto zariadenie ovláda. DENIS ich
  dáva pod `observed`, čistí ich a skrýva to, čo vyzerá ako pokyn; to znižuje šancu, že model skrytý text
  poslúchne, neodstraňuje ju (najlepší odhad: pre tieto nástroje neodmerané).
* **Iné nástroje v tom istom asistentovi** môžu poslať, čo DENIS odpovedal, inde alebo podľa toho konať. DENIS ich
  nevidí ani neobmedzí; rozhodnite, ktoré nástroje budú pri DENIS v tom istom asistentovi.
* **Zhrnutie asistenta nie je dôkaz.** Môže byť nesprávne, staré alebo neúplné; odpovede hovoria, kedy boli
  prečítané (`as_of`) a kedy orezané (`truncated`). Na čom záleží, skontrolujte v konzole.
* **Uniknutý token číta, kým sa neodvolá alebo nevyprší** (najviac 90 dní), v rámci svojich lokalít. Držte ho v
  súkromnom súbore alebo v konfigurácii klienta, čitateľnej iba pre vás.

## Riešenie problémov

| Čo vidíte | Čo robiť |
|---|---|
| `mcp_off` | Zapnite to v Nastavenia, Funkcie AI, Asistenti, ktorí čítajú DENIS (MCP). |
| `unauthenticated` | Token je nesprávny, expirovaný alebo odvolaný: vytvorte nový. |
| `mcp_token_rules` / `mcp_token_only` | Použite token iba s `mcp:read`, čitateľ, najviac 90 dní. |
| `mcp_log_unavailable` | Priečinok volaní sa nedá zapisovať: voľné miesto, vlastník a režim `mcp-calls/` (povie to Stav). |
| `mcp_busy`, `rate_limited` | Chvíľu počkajte; asistent, ktorý sa pýta v slučke, minie minútu tokenu. |
| Most hovorí `--url must be ...` | Použite `https://`, alebo `http://127.0.0.1:<port>` pre konzolu na tom istom počítači. |
| Most hovorí `localhost does not resolve ...` | Váš počítač mapuje `localhost` inam: zadajte `127.0.0.1`. |
| Chyba certifikátu | Zadajte CA konzoly cez `--ca`. |

## Čo odstráni označenie Experimental

Všetko z tohto, napísané tu s dôkazmi: človek to použil s dvoma skutočnými klientmi AI na obyčajných počítačoch
(jeden je Claude Desktop); ako most zaobchádza s revíziou protokolu klienta, je overené, nie odhadnuté; korpus
injekcií prešiel cez skutočného klienta a zapísalo sa, čo model urobil; bezpečnostná kontrola nenašla nič otvorené;
jedno vydanie sa s ním zapnutým používalo.

<!-- source-sha256: bfefe20bd1ad34d6fa5a7012d725b660d5f3e7043049ec167365bb3acc2db68c -->
