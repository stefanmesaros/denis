# Dokumentácia DENIS

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/index.md).*

**DENIS** (*Device Enumeration & Network Inventory Security*) nájde každé zariadenie vo vašej sieti, vedie
zoznam zariadení, ktorý môžete upravovať a exportovať, naučí sa, čo je pre každé zariadenie bežné, a povie vám, keď niečo bežné nie je.
Funguje v kancelárskych a domácich sieťach (IT) aj v priemyselných sieťach (OT).

**Hľadanie:** vyhľadávacie pole v hornej časti každej stránky dokumentácie prehľadáva všetky stránky vrátane
stránok s nastavením jednotlivých konektorov na ovládanie portov (v ponuke sú uvedené pod *Zóny a politiky*). Napíšte jedno alebo viac slov
a stlačte Enter; každé slovo sa musí nachádzať v tej istej časti. Na veľkých písmenách ani diakritike nezáleží a slovo nájde
aj dlhšie slová, ktoré ho obsahujú („switch“ nájde „switches“). Každý výsledok ukazuje stránku, časť a
nájdené slová a odkazuje priamo na danú časť. Stlačením `/` kdekoľvek na stránke dokumentácie skočíte do
vyhľadávacieho poľa (funguje aj bez JavaScriptu ako obyčajný formulár: `/docs/search?q=your+words`).

| Chcem… | Čítajte |
|---|---|
| Nainštalovať ho a uvidieť svoju sieť | [Rýchly štart](quickstart.md) |
| Zorientovať sa v konzole, karta po karte | [Prehliadka konzoly](tour.md) |
| Pochopiť, čo znamenajú čísla a upozornenia | [Základné pojmy](concepts.md) |
| Viesť register zariadení (vlastníci, sériové čísla, záruky, ikony) | [Správa zariadení](asset-management.md) |
| Vidieť, aké spojenia zariadenie malo a ako si je DENIS istý (potvrdené obsahom, odhad podľa portu, nerozhodnuté) | [Čím spojenie bolo](connection-protocols.md) |
| Vidieť, aké názvy každé zariadenie vyhľadávalo (pasívne DNS) | [Pasívne DNS](passive-dns.md) |
| Hľadať v jednom zozname, s čím komunikovali všetky zariadenia: podľa adresy, portu, transportu, smeru alebo vyhľadaného názvu | [Prevádzka](traffic.md) |
| Vidieť, s ktorými službami AI vaša sieť komunikuje, rozhodnúť, ktoré sú povolené, vidieť to v uložených reportoch a vidieť, ktoré zariadenia prevádzkujú server AI (len názvy a počty bajtov, nikdy nie obsah) | [Viditeľnosť AI](ai-visibility.md) |
| Vidieť, čo opraviť ako prvé (vystavené služby, vyradené zariadenia online, chýbajúci vlastníci…) | [Poradie práce](concepts.md#poradie-práce), [Pravidlá detekcie › Zistenia](detection-rules.md#zistenia-pretrvávajúce-problémy-s-opravou) |
| Presne vedieť, aké detekcie existujú a ako ich ladiť | [Pravidlá detekcie](detection-rules.md) |
| Pracovať s jedným zoskupeným incidentom namiesto desiatok samostatných upozornení, s prioritou, ktorá povie, čo urobiť najprv | [Incidenty](incidents.md) |
| Opísať, ako má byť vaša sieť rozdelená, a dozvedieť sa, keď prevádzka prekročí hranicu, ktorú by nemala | [Zóny a politiky](segmentation.md) |
| Zablokovať alebo dať do karantény zariadenie, zablokovať tok alebo vypnúť port switcha cez konektor firewallu, kontroléra, cloudu alebo switcha; experimentálne úrovne automatizácie | [Vynucovanie](enforcement.md) |
| Vidieť, na ktoré zariadenia nedosiahnu vaše nástroje na správu, adresárové, skenovacie a nástroje na ochranu koncových bodov, a či sa čísla zlepšujú | [Pokrytie kontrol a história stavu](coverage.md) |
| Použiť ho v priemyselnej (OT/ICS) sieti | [Sprievodca OT](ot-guide.md) |
| Prevádzkovať ho pre klienta: používatelia, agenti, TLS, zálohy | [Nasadenie a správa](deployment.md) |
| Prevádzkovať dva uzly na PostgreSQL s automatickým prepnutím pri výpadku | [Vysoká dostupnosť](high-availability.md) |
| Prevádzkovať ho pre viacerých zákazníkov na jednej inštalácii, s účtami technikov MSP | [Viacnájomný režim](multi-tenancy.md) |
| Spravovať vlastné inštalácie DENIS zákazníkov vzdialene z konzoly MSP a poslať sadu pravidiel, ktorú prijmú | [Správa cez MSP](msp-management.md) |
| Posielať upozornenia do Slacku, Teams, e-mailu, PagerDuty, Pushoveru, ntfy, Jiry, ServiceNow alebo na webhook; režim údržby | [Upozorňovanie](alerting.md) |
| Nechať DENIS triediť a vysvetľovať upozornenia a pýtať sa vás po jednej otázke (experimentálne); tieňový režim, schvaľovanie z telefónu, možnosti AI | [Autopilot](autopilot.md) |
| Posielať udalosti, auditný záznam a zoznam zariadení do OpenObserve, udalosti/zistenia/audit do SIEM (syslog: CEF/LEEF/JSON) alebo dokumenty ECS do Elasticsearch/OpenSearch | [Export](export.md) |
| Vidieť, do ktorého portu switcha je každé zariadenie zapojené (SNMP) | [Switche](switches.md) |
| Zo servera DENIS skontrolovať, že služba odpovedá: ping, port TCP, otázka DNS alebo webová stránka, a kedy končí jej certifikát (experimentálne) | [Kontroly služieb](service-checks.md) |
| Dozvedieť sa, keď sa zmenila konfigurácia switcha Cisco a či bola uložená, alebo čiastočne pri FortiGate, Palo Alto, MikroTik, UniFi či Omada (nie čo sa zmenilo ani kto to urobil; experimentálne) | [Zmeny konfigurácie](config-changes.md) |
| Dozvedieť sa, keď sa niekto pýta na adresu, ktorú by nemalo používať nič (experimentálne) | [Tiché ciele](quiet-targets.md) |
| Uchovávať konfiguračné súbory switchov, firewallov a kontrolérov pri sieťovom prvku, šifrované | [Konfiguračné súbory](config-files.md) |
| Vidieť, kto je prihlásený na ktorom zariadení, z účtovacích záznamov (accounting) vašich switchov alebo servera RADIUS (802.1X, experimentálne) | [RADIUS accounting](radius-accounting.md) |
| Prijímať riadky protokolu (syslog) zo switchov, firewallov a hostiteľov s Linuxom, vidieť ich ako to, čo hlásil odosielateľ, a dozvedieť sa o opakovaných neúspešných prihláseniach alebo zmene konfigurácie (experimentálne, predvolene vypnuté) | [Syslog vstup](syslog-input.md) |
| Vidieť, ako sú vyťažené porty mojich switchov, ich chyby a reštarty, a dozvedieť sa, keď vypadne vybrané pripojenie (experimentálne) | [Switche › Stav portov](switches.md#zdravie-portov-prevádzka-chyby-a-reštarty-experimentálne-460) |
| Prečítať si na Prehľade zoznam „Vyžaduje pozornosť“ | [Rýchly štart › Vyžaduje pozornosť](quickstart.md#2a-sprievodca-nastavením-váš-prvý-pohľad-na-sieť), [Switche](switches.md#na-prehľade-a-na-stránke-stav) |
| Dodávať DENIS zrkadlenú prevádzku cez RSPAN, ERSPAN, VXLAN alebo iný tunel | [Zrkadlenie cez tunel](tunnel-mirroring.md) |
| Vidieť, čo DENIS nevidí a kam umiestniť senzor | [Čo DENIS nevidí](visibility.md) |
| Pochopiť, prečo produkt IDS, IPS alebo ochrana koncových bodov označuje DENIS ako skenovanie portov, a čo s tým | [Bezpečnostné nástroje, ktoré môžu DENIS označiť](security-tools.md) |
| Umožniť asistentovi AI čítať DENIS cez MCP (ktoré incidenty sú otvorené, čo je známe o zariadení) a vidieť záznam o každom volaní (experimentálne, predvolene vypnuté) | [Asistenti AI (MCP)](mcp.md) |
| Spustiť ho v Dockeri | [Docker](docker.md) |
| Zálohovať a obnoviť, načítať demo údaje, monitorovať samotný DENIS, nadimenzovať inštaláciu | [Prevádzka](operations.md) |
| Dať na portál logo a farby zákazníka a denný/nočný režim | [Branding](branding.md) |
| Udržiavať DENIS aktuálny (zoznam zmien, inštalácia teraz alebo neskôr, automatická záloha, vzdialení agenti, nedostupný GitHub) | [Aktualizácie](updates.md) |
| Aktualizovať na 4.11 (databáza, poradie aktualizácií pri MSP a pozvánky, druhý podpis) | [Povýšenie na 4.11](updates.md#povýšenie-na-411) |
| Aktualizovať na 4.6 (kópia pred zmenou databázy, automatické reakcie pozastavené, kým sa aktualizácia nepotvrdí, návrat bez obnovy) | [Návrat bez obnovy](updates.md#návrat-bez-obnovy-od-460), [Nikdy uprostred akcie vynucovania](updates.md#nikdy-uprostred-vynucovacej-akcie) |
| Aktualizovať na 4.4 (jednosmerná zmena uložených tajomstiev, cesta späť, nové pravidlá, ktoré prídu vypnuté) a vidieť, čo 4.4.0 nerobí | [Aktualizácia na 4.4](updates.md#povýšenie-na-44), [Známe obmedzenia vo verzii 4.4.0](updates.md#známe-obmedzenia-vo-440) |
| Aktualizovať na 4.3 (čo sa mení pre správcov, kľúč abuse.ch) a vidieť, čo 4.3.0 nerobí | [Aktualizácia na 4.3](updates.md#povýšenie-na-43), [Známe obmedzenia vo verzii 4.3.0](updates.md#známe-obmedzenia-vo-430) |
| Vidieť, čo bolo otestované na skutočnom zariadení a čo len na simulátore | [Overenie vynucovania](nac/validation.md) |
| Posúdiť alebo posilniť jeho bezpečnosť | [Bezpečnosť](security.md) |
| Zmeniť kľúče, ktoré chránia uložené tajomstvá, uchovávať kópiu hlavného kľúča chránenú prístupovou frázou, presunúť tenanta s jeho tajomstvami | [Správa kľúčov](key-management.md) |
| Získať zoznam softvérových komponentov (SBOM) alebo vidieť, ako sa DENIS pripravuje na nariadenie EÚ Cyber Resilience Act (necertifikovaný) | [SBOM](https://github.com/stefanmesaros/denis/blob/main/docs/compliance/SBOM.md), [Pripravenosť na CRA](https://github.com/stefanmesaros/denis/blob/main/docs/compliance/CRA.md) |
| Pomôcť testovať DENIS a nahlásiť, čo zistím | [Testovanie DENIS](community-testing.md) |
| Vedieť, čo pokrýva edícia Community a ako funguje komerčná licencia | [Licencovanie](licensing.md) |
| Automatizovať alebo integrovať | [Referencia API](api.md) |
| Niečo nefunguje | [Riešenie problémov](troubleshooting.md) |

## Čo DENIS robí

1. **Objavuje** zariadenia pasívne (počúva: ARP, DHCP, mDNS, SSDP, LLDP/CDP, priemyselné protokoly) a
   voliteľne aj aktívne (zdvorilý ARP sweep, ping a ľahký sken portov bežných zariadení).
2. **Rozpoznáva** každé z nich: výrobcu, typ zariadenia, operačný systém, otvorené služby, s vysvetlením,
   *prečo* si to myslí.
3. **Sleduje** ho: názov, vlastníka, umiestnenie, sériové číslo, inventárne číslo, dátum záruky, kritickosť a ikonu, ktoré
   udržiavate *vy*, s úplnou históriou zmien.
4. **Učí sa** bežné správanie každého zariadenia a keď sa zmení, vytvorí **upozornenie so skóre** (0–100).
5. **Vytvára reporty**: zoznam zariadení zoradený podľa rizika, upozornenia, trvalé zistenia, dôkazy o súlade, trendy, exporty CSV a
   uložené alebo tlačiteľné reporty.

## Čo DENIS nie je

* Nie je to systém na *prevenciu* prienikov: nestojí v ceste prevádzke a predvolene len pozoruje a upozorňuje a sám od seba
  nič neblokuje. Keď správca zapne vynucovanie, DENIS môže cez 22 druhov konektorov zablokovať alebo dať do karantény zariadenie,
  zablokovať tok, ukončiť jeho relácie alebo vypnúť port switcha, pričom každú akciu potvrdí
  správca ([Vynucovanie](enforcement.md), [Vypnutie portu](switches.md#vypnutie-portu)). Automatické
  vynucovanie pravidlami (úroveň (b)) a blokovanie ponechané na Autopilota (úroveň (c)) sú experimentálne a predvolene vypnuté.
* Nie je to skener zraniteľností: netestuje heslá a nič nezneužíva. Označuje vystavené rizikové
  služby (Telnet, RDP, …) a neobvyklé správanie.
* Vidí len to, čo sa k nemu dostane. V bežnej prepínanej sieti kolektor vidí broadcastovú prevádzku a svoju vlastnú
  prevádzku. Na analýzu prevádzky celej siete ho umiestnite na **zrkadlový port (SPAN)** alebo na bránu
  (pozri [Základné pojmy › Viditeľnosť](concepts.md#viditeľnosť-čo-sa-dá-vidieť-odkiaľ)).

<!-- source-sha256: 9cf29d3a258c0402bb09c926af7bad9278588c577b74f820a56f203945fb317b -->
