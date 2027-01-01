# Správa kľúčov (4.4)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/key-management.md).*

DENIS šifruje každé uložené tajomstvo: prihlasovacie údaje integrácií, heslá notifikačných kanálov, kľúče AI, SNMP
community, autentifikačné aplikácie vašich používateľov, kľúče Autopilota a push odbery. Táto stránka je pre toho,
kto sa o tieto kľúče stará: čo sú to za kľúče, ako ich zmeniť, ako mať kópiu, ktorá prežije stratený disk, a ako
presunúť tenanta na inú inštaláciu aj s jeho tajomstvami.

**Aktualizácia zo 4.3 je pre tajomstvá jednosmerná.** Prvé spustenie 4.4 zmení formát uložených tajomstiev
(`enc1:` na `enc2:`); staršia verzia ho nevie čítať. Najprv si urobte vlastnú zálohu. Cesty späť sú
`denis secrets downgrade-envelope` alebo obnovenie kópie urobenej pred aktualizáciou
([Bezpečnosť](security.md#povýšenie-formátu-tajomstiev-44)); pre dvojicu PostgreSQL je celý kontrolný zoznam v
[Povýšení dvojice na 4.4](high-availability.md#povýšenie-dvojice-na-44).

Aby DENIS fungoval, nič z tejto stránky robiť netreba. Je tu pre deň, keď mohol kľúč uniknúť, odíde správca, ktorý
kľúč poznal, alebo sa stratí disk.

## Dva kľúče

| Kľúč | Kde je | Čo chráni | Ak sa stratí |
|---|---|---|---|
| **Hlavný kľúč** | Súbor `secrets.key` v dátovom adresári, režim `0600`, mimo každej databázy | Otvára dátový kľúč každého tenanta a niekoľko hodnôt, ktoré zapečaťuje sám (autentifikačné aplikácie operátorov a kľúče prepojení MSP v riadiacom úložisku, relay token prepojenia MSP) | Všetky prihlasovacie údaje integrácií a autentifikačné aplikácie všetkých tenantov treba zadať znova. Inventár a história ovplyvnené nie sú. |
| **Dátový kľúč** (jeden na tenanta) | Vo vlastnej databáze tenanta, zašifrovaný hlavným kľúčom | Každé tajomstvo toho tenanta | Bez hlavného kľúča sa nedá obnoviť; s hlavným kľúčom je v databáze |

Kľúč uložených [konfiguračných súborov](config-files.md) (4.11.0) je jedným z týchto tajomstiev: zmena dátového alebo
hlavného kľúča znova zašifruje len tento jeden kľúč a súbory nechá tak. Keď sa s prítomným `secrets.key` neotvorí,
DENIS si ho aj súbory ponechá, povie to tam, kde sa súbory zobrazujú, a zmenu kľúčov odmietne, kým sa nevráti správny
`secrets.key` alebo sa súbory nezmažú.

`secrets.key` uchovávajte oddelene od záloh databázy (nie na rovnakom mieste ani v rovnakom archíve). Jeho strata je
jediná strata, ktorú DENIS nedokáže napraviť. Formáty pozri v
[Bezpečnosti](security.md#povýšenie-formátu-tajomstiev-44).

**Od 4.7.0 tenant, ktorý prešiel na svoj dátový kľúč, už neprijíma žiadne tajomstvo v starom formáte.** Spustenie,
ktoré presunie tajomstvá na dátový kľúč (alebo prvé spustenie 4.7.0 na databáze, ktorú presunula staršia verzia),
v tej istej transakcii zaznamená, že databáza už neobsahuje žiadne tajomstvo `enc1:`. Odvtedy sa tajomstvo v starom
formáte, ktoré sa v nej objaví (mohlo sa tam dostať iba ručne alebo skopírovaním z inej databázy), odmietne namiesto
otvorenia: spustenie povie ktoré a prečo (kód `secret_old_format`), spustenie tenanta ho zahodí a uvedie pod
*zadajte znova* a ani migrácia pri spustení, ani zmena dátového kľúča ho neprevezmú. Zadajte tajomstvo znova v
konzole. `denis secrets downgrade-envelope` odstráni záznam spolu s dátovým kľúčom, takže cesta späť na starý formát
funguje ako predtým.

`denis secrets status` (s rovnakými `--db`, `--data-dir` a na PostgreSQL `--database-url` ako `denis run`) ukáže id
hlavného kľúča, dátový kľúč každého tenanta, nedokončenú rotáciu, ponechaný predchádzajúci kľúč a úschovnú kópiu.
Id kľúča je krátke neškodné označenie (nedá sa z neho získať kľúč); používa ho auditná stopa.

## Zmena dátového kľúča tenanta

```
denis secrets rotate --tenant acme            # one tenant
denis secrets rotate --tenant default         # the installation's own database
denis secrets rotate --all                    # the installation's own database and every registered tenant
denis secrets rotate --tenant acme --dry-run  # only count
```

Vytvorí sa nový dátový kľúč a každé tajomstvo toho tenanta sa pod ním zašifruje, v **jednej transakcii** (všetky
alebo žiadne; hodnota, ktorá sa medzitým zmenila, spôsobí, že zlyhá a nič nezmení, potom to spustite znova). Starý
kľúč sa na niekoľko sekúnd ponechá (`--grace-seconds`, predvolene 5), aby sa uloženie, ktoré práve prebiehalo, ešte
dalo prečítať, potom sa hodnoty zapísané počas tých sekúnd zašifrujú novým kľúčom a starý kľúč sa odstráni. Nič
mimo toho tenanta sa nedotkne.

* **Je to bezpečné, kým DENIS beží.** Žiadny reštart, žiadny výpadok. Ak sa dá, spustite to v pokojnej chvíli;
  druhý beh neškodí.
* **Ak sa preruší** (príkaz je zabitý, stroj sa zastaví), spustite ho znova: najprv dokončí predchádzajúcu rotáciu
  (vidí ponechaný starý kľúč) a potom rotuje ešte raz. `denis secrets status` povie, keď je niektorá nedokončená.
* **Odmietne** databázu, ktorá ešte dátový kľúč nemá (spustite `denis secrets migrate` alebo raz spustite DENIS
  4.4), a databázu označenú pre iného tenanta, ako ste uviedli.
* Do auditnej stopy pribudne záznam `secrets.rotate_dek` s tenantom, počtami a novým id kľúča, nikdy s hodnotou.

Kedy to urobiť: keď odíde človek, ktorý mohol čítať databázu, keď sa odhalila záloha databázy s neznámou
bezpečnosťou. Rotácia dátového kľúča nepomôže proti niekomu, kto má aj `secrets.key` a kópiu databázy **spred**
rotácie.

## Zmena hlavného kľúča

```
denis secrets rotate-master --dry-run
# stop DENIS (on a pair: stop both nodes)
denis secrets rotate-master --confirm-stopped
```

Znova sa zašifrujú iba malé riadky dátových kľúčov (jeden zápis na tenanta, samotných tajomstiev sa to nedotkne) a
navyše niekoľko hodnôt, ktoré hlavný kľúč zapečaťuje sám. V tomto poradí:

1. Najprv sa všetko skontroluje oboma kľúčmi. Úložisko, ktoré neotvorí ani jeden kľúč, zostatkový
   `secrets.key.new` bez záznamu alebo nevyradený predchádzajúci kľúč príkaz zastaví **skôr, než sa čokoľvek
   zapíše**.
2. Nový kľúč sa zapíše do `secrets.key.new` (režim `0600`) a zapíše sa malý žurnál `secrets.rotation`. Žurnál
   obsahuje iba kontrolné hodnoty, nikdy kľúč.
3. Každá databáza sa znova zašifruje vo vlastnej transakcii; riadiace úložisko tiež. Každá hodnota sa skúsi starým
   kľúčom a, ak ju neotvorí, novým, takže opätovné spustenie príkazu po akomkoľvek prerušení jednoducho pokračuje.
4. Všetko sa spätne prečíta novým kľúčom.
5. Až potom sa `secrets.key` nahradí (atomicky). Predchádzajúci kľúč ostane ako **`secrets.key.old`**: zálohy
   urobené pred rotáciou sa otvoria iba ním. Kontrolná hodnota dvojice v zdieľanej databáze sa aktualizuje.

Ak niečo zlyhá, `secrets.key` je stále starý kľúč a databázy sú buď ešte na ňom, alebo čiastočne na novom; **spustite
príkaz znova** (neodstraňujte `secrets.key.new` ani žurnál). Dovtedy sa tenant, ktorého dátový kľúč je už pod novým
hlavným kľúčom, starým kľúčom neotvorí a v jeho databáze sa nič nezmení. `denis secrets status` povie, keď je rotácia
nedokončená.

Keď už nepotrebujete zálohy spred rotácie a po spustení, ktoré ukázalo, že všetko funguje:

```
denis secrets retire-old-key --confirm
```

Skontroluje, že nič v inštalácii starý kľúč ešte nepotrebuje, súbor prepíše a odstráni.

**Tenant bez svojej databázy** (4.10.1). Keď databáza zaregistrovaného tenanta chýba (nepripojený disk, odložený
súbor), `rotate-master` a `retire-old-key` ho pomenujú a zastavia sa: jeho tajomstvá by zostali pod starým kľúčom a
stratili by sa s ním. Vráťte databázu späť alebo pridajte `--without-missing`, keď ten tenant žiadnu nemá. Tenant,
ktorého dátový kľúč sa súčasným `secrets.key` nedá otvoriť, sa neotvorí a v jeho databáze sa nič nezmení.

Na SQLite sa `rotate-master`, `migrate` a `downgrade-envelope` odmietnu, kým na databáze beží DENIS, a DENIS sa
nespustí, kým neskončia (4.10.1). Od 4.11.0 sa odmietnu aj na súborovom systéme bez zámkov súborov (niektoré sieťové
zdieľania), kde DENIS nevie povedať, či beží: pozri
[Prevádzka](operations.md#demo-údaje-a-čistý-štart-vymazanie-všetkých-údajov).

**Na dvojici PostgreSQL** (dvojica je experimentálna, ako v [Vysokej dostupnosti](high-availability.md)):

1. Zastavte DENIS na záložnom uzle, potom na vedúcom
   ([príkazy](high-availability.md#zastavenie-oboch-uzlov-pre-nástroj-príkazového-riadka)).
2. Na vedúcom: `denis secrets rotate-master --confirm-stopped` s jeho `--database-url` a `--data-dir`.
3. Skopírujte nový `secrets.key` do dátového adresára záložného uzla (režim `0600`, vlastník servisný používateľ).
   `secrets.key.old` na záložný uzol nekopírujte, pokiaľ nechcete, aby sa tam otvárali rovnaké zálohy.
4. Spustite vedúci, potom záložný. Záložný uzol, ktorý má ešte starý súbor, sa odmietne spustiť s obvyklou správou o
   kľúči, čo je ochrana, ktorá funguje.

Prečo musí byť DENIS zastavený: bežiaci proces drží starý kľúč v pamäti a prestal by vedieť čítať svoje tajomstvá
hneď, ako sa zmenia riadky dátových kľúčov. Rotácia dátového kľúča (vyššie) toto obmedzenie nemá.

## Kópia hlavného kľúča, ktorá prežije stratený disk

```
denis secrets key-export --to /safe/place/denis-master-key.json
```

Dvakrát sa vás opýta na heslovú frázu (najmenej 12 znakov). Píše sa v termináli, nikdy sa neberie z argumentu,
súboru ani prostredia a DENIS ju neukladá. Súbor obsahuje hlavný kľúč zašifrovaný AES-256-GCM kľúčom odvodeným z
heslovej frázy cez Argon2id (64 MiB, 3 prechody). Bez heslovej frázy je bezcenný a **zabudnutú frázu nikto
neobnoví**, ani my.

* `denis secrets key-check --file ...` sa opýta na heslovú frázu a povie, či súbor otvára a či je kľúč vnútri ten,
  ktorý táto inštalácia teraz používa. Nič nemení. Urobte to raz po vytvorení súboru.
* `denis secrets key-import --from ...` vráti `secrets.key` na nový stroj (odmietne nahradiť existujúci
  `secrets.key`). Potom obnovte databázu a spustite.
* Po `rotate-master` súbor obsahuje **starý** kľúč. Urobte nový.

### Voliteľná úschova

Úschovná kópia je ten istý súbor, ktorý zámerne drží niekto iný alebo je inde (sejf, druhý správca), aby stratený
`secrets.key` neznamenal koniec všetkých prihlasovacích údajov. **Predvolene je vypnutá.** Ak chcete uviesť, že
taká existuje, pridajte `--escrow`:

```
denis secrets key-export --to /safe/place/denis-master-key.json --escrow
```

DENIS potom zaznamená poznámku (čas a id kľúča, nikdy heslovú frázu) a `denis secrets status` povie, či je kópia
aktuálna, alebo po rotácii zastaraná. DENIS súbor nikam neposiela a bez heslovej frázy ho nevie otvoriť. Heslovú
frázu musí uchovávať osoba alebo miesto, ktoré si zvolíte; neukladajte ju spolu so súborom.

## Presun tenanta aj s tajomstvami

Export tenanta bežne nesie tajomstvá, ktoré vie otvoriť iba táto inštalácia (inštalácia, ktorá ho importuje, ich
žiada znova). Ak ich chcete preniesť:

```
denis tenant export acme --to acme.db --with-secrets     # on the source: you type a passphrase twice
denis tenant import acme --from acme.db --name "Acme" --with-secrets   # on the target: you type it once
```

Export obsahuje dátový kľúč tenanta zašifrovaný heslovou frázou (rovnaké Argon2id a AES-256-GCM ako vyššie) a každé
tajomstvo tenanta pod tým dátovým kľúčom. Import otvorí dátový kľúč heslovou frázou, zašifruje ho hlavným kľúčom
cieľa a pokračuje ako pri ktoromkoľvek importe. Nesprávna heslová fráza import **nezastaví**: tajomstvá sa
vyžiadajú znova v konzole tenanta, presne ako bez tohto prepínača, a príkaz to povie. Heslová fráza je potrebná iba,
kým sa import nedokončí; na žiadnej strane po nej nič neostane.

Živý tenant na zdroji sa nemení. Exportný súbor je stále citlivý (kto ho má spolu s heslovou frázou, môže
tajomstvá otvoriť): prenášajte ho tak, ako by ste prenášali tajomstvá.

## Čo toto nerobí

* Nechráni pred niekým, kto má root na hostiteľovi DENIS, pred výpisom pamäte bežiaceho procesu ani pred niekým,
  kto drží hlavný kľúč aj databázu spolu.
* Nešifruje nanovo skôr urobené zálohy. `secrets.key.old` si ponechajte, kým ešte nejakú môžete obnovovať.
* V konzole zatiaľ nie je pre tieto príkazy tlačidlo. Spúšťajú sa na hostiteľovi DENIS.
* Písanie heslovej frázy funguje na Linuxe a macOS.

## Dôkazy

Testované na SQLite a na PostgreSQL 16: rotácia spätne prečíta každú hodnotu (prihlasovacie údaje konektorov, kľúče
AI, notifikačné kanály, SNMP community, kľúče Autopilota, push odbery, autentifikačné aplikácie), zlyhanie uprostred
nič nezmení, rotáciu hlavného kľúča možno prerušiť a dokončiť a nebezpečné stavy sa odmietnu skôr, než sa
čokoľvek zapíše. Netestované: rotácia veľmi veľkej inštalácie (najlepší odhad: sekundy) a postup pre dvojicu na dvoch
skutočných uzloch.

<!-- source-sha256: b976f462f0d68697c5a7fd893c948d8d5f5eefaa8aafe68b413929bf8f8aaee8 -->
