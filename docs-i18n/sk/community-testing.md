# Príručka testera: pomoc s testovaním DENIS

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/community-testing.md).*

**[Pridajte sa do našej komunity na Discorde →](https://discord.gg/QznSz2tCn)**, kde sa môžete pýtať, porovnávať skúsenosti a deliť sa s ostatnými testermi o to, čo ste zistili.

Ďakujeme, že testujete DENIS. Táto stránka vám povie, ako ho nainštalovať, čo vyskúšať ako prvé a ako
nahlásiť zistenia tak, aby boli pre vývojára užitočné. Programátorské skúsenosti nepotrebujete.

**Do čoho sa púšťate.** DENIS Community je bezplatný pre osobné siete do 100 zariadení.
Je On-prem: beží na vašom počítači a vaša sieťová prevádzka ostáva vo vašej sieti. Neobsahuje
telemetriu. Okrem kontroly aktualizácií (`api.github.com` každých 6 hodín a `usedenis.com` iba vtedy, keď GitHub nie je dostupný;
vypína ju `--no-update-check`) sťahuje niekoľko dátových zoznamov a vyhľadáva názvy vonkajších adries; nič z toho neoznamuje,
ako DENIS používate. Pozri [Bezpečnosť](security.md#model-hrozieb).

**Poctivý stav.** [Tabuľka stavu integrácií v README](https://github.com/stefanmesaros/denis/blob/main/README.md#integration-status-what-is-verified-and-what-is-not) hovorí, čo je overené a čo nie. Integrácie s firewallmi, switchmi, cloudom a adresárovými službami boli postavené
podľa dokumentácie výrobcov a testovacích dát. Niektoré akcie odvtedy overil správca projektu na skutočných zariadeniach ([Overenie](nac/validation.md) menuje každú z nich); nikto nezávislý zatiaľ neoveril žiadnu. Ak nejaké zariadenie máte, presne o tom chceme počuť a hlásenie „nefunguje“
je rovnako užitočné ako „funguje“.

## 1. Inštalácia

Podporované sú: Linux (x86-64 a ARM64, vrátane Raspberry Pi OS) a macOS (Intel aj Apple silicon).
Existuje aj [Docker obraz](docker.md). Zabalený kolektor pre Windows zatiaľ neexistuje.

* **Najrýchlejší pohľad, bez skutočnej siete:** stiahnite program pre svoju platformu z
  [najnovšieho vydania](https://github.com/stefanmesaros/denis/releases/latest) a spustite demo (nižšie).
* **Trvalá služba na Linuxe:** podpísaný inštalátor, pozri [Nasadenie](deployment.md):

  ```bash
  sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install
  ```

* **Docker:** `docker compose up demo` pre demo; skutočné zachytávanie vyžaduje sieť hostiteľa, pozri
  [Docker](docker.md).

Skontrolujte verziu, ktorú spúšťate (budete ju potrebovať pri každom hlásení): `denis --version`, alebo hlavička
konzoly.

## 2. Najprv spustite demo

```bash
./denis demo --db demo.db load && ./denis serve --db demo.db --insecure-no-auth
```

Načíta sa vymyslená firma a konzola beží iba na vašom počítači, bez prihlásenia a bez
zachytávania. Preklikajte si stránky Zariadenia, Upozornenia, Zistenia a Sieť, aby ste videli, čo DENIS
zobrazuje, keď funguje. Nič, čo tam urobíte, sa nedotkne skutočnej siete. Pozri [prehliadku konzoly](tour.md).

## 3. Test vo vašej skutočnej sieti

```bash
./denis run
```

Vedľa databázy zapíše jednorazové heslo správcu do `first-admin-password` a konzolu sprístupní na `https://localhost:8080` (predvolene
s certifikátom podpísaným sebou samým).

**Potrebujem zrkadlový/SPAN port?** Zrkadlový port (SPAN) alebo sieťový odbočovač (TAP) sa **odporúča**, pretože je to
jediný spôsob, ako DENIS uvidí prevádzku medzi *ostatnými* zariadeniami. **Povinný nie je**. Aj bez neho DENIS
nachádza zariadenia cez broadcastovú a multicastovú prevádzku, ktorá sa dostane na jeho vlastnú sieťovú kartu (ARP,
DHCP, mDNS, SSDP, LLDP), spolu s aktívnym prehľadávaním, čo na zisťovanie zariadení stačí. So zrkadlovým portom
získate navyše bežnú prevádzku jednotlivých zariadení, kto s kým komunikuje a priemyselné (OT) konverzácie.
Ak ho chcete použiť, nastavte zrkadlenie na switchi, vyberte rozhranie v *Nastavenia → Zachytávacie
rozhrania* a spustite s `--flows` (alebo `--profile ot` v priemyselnej sieti). Podrobnosti:
[Pojmy › Viditeľnosť](concepts.md#viditeľnosť-čo-sa-dá-vidieť-odkiaľ).

Ak sa nič neobjaví, pozri [Riešenie problémov](troubleshooting.md) (oprávnenia na zachytávanie, nesprávne rozhranie,
izolácia klientov vo Wi-Fi).

## 4. Čo otestovať v prvých 30 minútach

1. **Zisťovanie (5 min).** Otvorte Zariadenia. Je tam každé zariadenie, o ktorom viete? Sú tam zariadenia,
   ktoré nepoznáte? Porovnajte ich so zoznamom klientov vo vašom routeri.
2. **Odtlačky (10 min).** Pri desiatich zariadeniach porovnajte typ, výrobcu a operačný systém, ktorý DENIS
   zobrazuje, so skutočnosťou. Otvorte stránku zariadenia a prečítajte si *Prečo tento odhad*. Nesprávne nahláste (časť 5).
3. **Nezvyčajný hardvér (5 min).** Pozrite sa najmä na IoT, tlačiarne, kamery, televízory, herné konzoly, huby
   inteligentnej domácnosti, NAS, priemyselné riadiace jednotky a čokoľvek zvláštne. Toto sú najcennejšie hlásenia.
4. **Mapa siete (5 min).** Otvorte Sieť → Mapa. Zodpovedá obrázok tomu, ako je vaša sieť skutočne zapojená?
   Ak máte VLAN, sú oddelené tak, ako očakávate? Ak používate IPv6, sú tam vaše IPv6 zariadenia a sú
   pripojené k správnemu zariadeniu?
5. **Upozornenia (5 min).** Pozrite si prvé upozornenia. Každé zobrazuje dôvody svojho skóre. Dávali zmysel,
   alebo to bol šum? (Počas prvých 24 hodín sa DENIS učí, čo je bežná prevádzka, takže upozornenia sú zámerne
   obmedzené.)

Po prvom dni znova skontrolujte nové falošné poplachy a poznamenajte si, ak chýbalo niečo, čo mal DENIS
označiť (napríklad pripojenie nového zariadenia alebo zariadenie, ktoré zrazu komunikuje s niečím novým).

Dlhodobo sú užitočnými signálmi: využitie procesora a pamäte počas viacerých dní, či zachytávanie stíha na
rušnej sieti a či niečo nepadá alebo sa nereštartuje. Varovania zobrazuje stránka *Stav*.

## 5. Ako nahlásiť zistenia

Otvorte issue v [GitHub Issues](https://github.com/stefanmesaros/denis/issues/new/choose) a vyberte
vhodnú šablónu:

| Našli ste… | Šablóna |
|---|---|
| Pád, chybu alebo niečo, čo nefunguje tak, ako je zdokumentované | **Bug report** |
| Zariadenie s nesprávnym typom, výrobcom, OS alebo menom | **Incorrect device fingerprint** |
| Integráciu s firewallom, switchom, cloudom, adresárom alebo inú, funkčnú aj nefunkčnú | **Integration testing feedback** |
| Niečo, čo by DENIS mal robiť a nerobí | **Feature request** |
| Bezpečnostnú zraniteľnosť | **Nezakladajte issue.** Pozri [SECURITY.md](https://github.com/stefanmesaros/denis/blob/main/SECURITY.md) |

**Falošný poplach** (upozornenie, ktoré nemalo vzniknúť) je hlásenie chyby: uveďte, aký druh upozornenia, ktoré
zariadenie (stačí typ), čo uvádzal panel dôkazov a prečo bolo správanie normálne.
**Chýbajúca detekcia** je tiež hlásenie chyby: uveďte, čo sa v sieti stalo a čo ste očakávali, že DENIS
povie.

### Užitočné informácie o hardvéri a výrobcovi

Pri nesprávnom alebo chýbajúcom odtlačku najviac pomôže toto (všetko je voliteľné, podeľte sa o to, čo môžete):

* Skutočná značka a model zariadenia a verzia firmvéru, ak ju poznáte.
* Čo zobrazuje DENIS: typ, výrobca, OS a text *Prečo tento odhad* zo stránky zariadenia.
* **Prvé tri bajty MAC adresy** (napríklad `3C:5A:B4`). Určia výrobcu bez toho, aby identifikovali
  zariadenie. Celú adresu zdieľať nemusíte.
* Ako sa zariadenie pripája: Wi-Fi, Ethernet, za bridge alebo opakovačom, VLAN.
* Otvorené porty alebo bannery zariadenia, ak ich stránka zariadenia zobrazuje.
* Pri nezvyčajnom protokole: názov protokolu a krátky opis, čo zariadenie robí.

### Čo odstrániť pred zdieľaním logov a snímok obrazovky

Pred zverejnením čohokoľvek, prosím, odstráňte alebo rozmažte nasledujúce. **Nikdy nezverejňujte prihlasovacie
údaje a neprikladajte nezredigované zachytenia paketov.** Ak bude zachytenie potrebné, súkromne vás oslovíme a
povieme vám, ako ho orezať.

* Heslá, API tokeny a kľúče, licenčné kľúče, SNMP community, session cookies, obsah súboru
  `secrets.key` a jednorazové heslo správcu (súbor `first-admin-password`; DENIS pred 4.7.0 ho vypisoval do logu)
* Verejné IP adresy (vaša WAN adresa, koncové body VPN, servery, ku ktorým sa pripájate)
* Celé MAC adresy (prvé tri bajty sú v poriadku)
* Názvy a heslá Wi-Fi sietí, názvy hostiteľov a zariadení, ktoré identifikujú vás, vašu domácnosť alebo
  firmu, používateľské mená a e-mailové adresy
* Sériové čísla, doménové názvy interných služieb a identifikátory cloudových účtov alebo tenantov
* Čokoľvek v adresnom riadku prehliadača alebo v hlavičke konzoly, čo ukazuje interný názov

Súkromné IP adresy (`192.168.x.x`, `10.x.x.x`, `172.16–31.x.x`) môžete ponechať.

Tip: nahraďte hodnoty textom `<redacted>` namiesto zmazania riadka, aby štruktúra ostala čitateľná.

## Iné spôsoby, ako pomôcť

* Opravy prekladov: pozri [CONTRIBUTING.md](https://github.com/stefanmesaros/denis/blob/main/CONTRIBUTING.md).
* Povedzte nám, čo vás zmiatlo. Problémy pri prvej inštalácii sú platná chyba.
* Pridajte sa do [komunity na Discorde](https://discord.gg/QznSz2tCn) a povedzte ostatným testerom, čo fungovalo na vašom hardvéri.

<!-- source-sha256: 1cece139c814d5524ed7a1472baa3743ac4f55c930652dc79ab7dfbc11d65d5d -->
