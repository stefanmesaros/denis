# Nasadenie a správa

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/deployment.md).*

## Porty a procesy

| Účel | Predvolené | Poznámky |
|---|---|---|
| Webové rozhranie + API | `127.0.0.1:8080` | HTTPS (certifikát vytvorí DENIS), vyžaduje prihlásenie; len tento počítač. Mení to `--listen` / `DENIS_LISTEN` |
| Príjem agentov | *vypnutý* | zapnete cez `--ingest-listen 0.0.0.0:8081`; bearer tokeny pre každého agenta |
| Prijímač účtovania RADIUS (4.6.0, experimentálny) | *vypnutý* | jeden port UDP, ktorý len prijíma záznamy účtovania (1813 je port, ktorý uvádza štandard); nastavuje sa v *Sieť → Prihlásenia → Nastavenie*, bez predvolenej adresy, váš firewall musí prístupovým zariadeniam dovoliť sa k nemu dostať: [Účtovanie RADIUS](radius-accounting.md) |

DENIS je jeden program. `denis run` je celý systém pre jednu sieť (kolektor, detekcia, rozhranie). Pre ďalšie lokality
pridajte procesy `denis agent`.

## Prvá obrazovka: sprievodca nastavením

Na novej inštalácii je prvou položkou ponuky administrátora **Sprievodca nastavením** (`#start`). Od 4.6.0 je to jedna
stránka: rýchly štart zo 4.4 a kontrolný zoznam sprievodcu nastavením sa zlúčili. Opýta sa, odkiaľ DENIS dostáva vašu sieť,
potom ukáže jeden kontrolný zoznam a prvý pohľad. Staré adresy (`#setup`, `#setup-guide`, `#quickstart`) otvárajú tú istú
stránku. Pozri [Rýchly štart](quickstart.md#2a-sprievodca-nastavením-váš-prvý-pohľad-na-sieť).

## Inštalácia na server s Linuxom (trvalá služba)

Kompilátor nepotrebujete. Inštalátor stiahne program z vydania na GitHube, **skontroluje jeho podpis a kontrolný súčet**,
nastaví ho ako službu (systemd, alebo OpenRC na Alpine) a povie vám, kde ho otvoriť.

**Podporované systémy:** Linux na x86-64 a ARM64 so **systemd** (Ubuntu, Debian, Raspberry Pi OS, rodina RHEL, Fedora,
Arch, ...) alebo **OpenRC** (Alpine). Existujú dva buildy programu a inštalátor vyberie jeden:

* Debian, Ubuntu a Raspberry Pi OS dostanú bežný build (`denis-*-unknown-linux-gnu`). Používa systémový libpcap
  (`libpcap.so.0.8`), ktorý inštalátor pridá cez `apt-get`, keď chýba.
* Alpine a každý iný Linux dostane **statický build** (`denis-*-unknown-linux-musl`, od 4.1.1): libpcap aj knižnica C sú
  zabudované, takže sa nič iné neinštaluje a beží bez ohľadu na to, aký libpcap systém má (alebo žiadny). `--static` ho
  vyberie aj na Debiane či Ubuntu.
* **Vysoká dostupnosť** (druhý uzol nad zdieľanou databázou PostgreSQL) potrebuje build PostgreSQL: hotový build PostgreSQL je
  priložený ku každému vydaniu od 4.2.1 (`denis-pg-x86_64-unknown-linux-musl`, `denis-pg-aarch64-unknown-linux-musl`):
  statický, podpísaný ako ostatné, takže netreba nič stavať. `sudo bash install.sh --postgres` ho nainštaluje a sám sa
  aktualizuje na build PostgreSQL každého nového vydania. `denis --version` sa pri tomto builde končí na `(postgresql)`.
  Pozri [Vysokú dostupnosť](high-availability.md).

Na systéme bez systemd aj OpenRC sa inštalátor zastaví a navrhne `--no-service` (nižšie).

Jeden riadok, ako používateľ, ktorý smie použiť sudo (ako root vynechajte prvé slovo):

```bash
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install
```

Priebežne hovorí, čo robí („downloading the installer“, „verifying the signature of the release“, „OK, the installer of
release 4.10.1 is signed with the DENIS release key“, „installing“), a pri prvom kroku, ktorý zlyhá, sa zastaví s vetou
skôr, než sa čokoľvek spustí alebo zmení.

**Čo kontroluje (4.10.1).** Stiahne `install.sh`, `SHA256SUMS` a `SHA256SUMS.sig` vydania do súkromného priečinka,
ktorý potom odstráni. Podpis Ed25519 zoznamu musí byť urobený kľúčom vydaní DENIS a `install.sh` musí mať
SHA-256, ktorý uvádza zoznam. Kľúče sú zapísané v samotnom príkaze (dve dlhé slová po `for k in`: hlavný kľúč a
[záložný kľúč](updates.md#dva-kľúče-vydaní)), takže nič stiahnuté nemôže priniesť vlastný kľúč: zmenený súbor na GitHube sa odmietne. Dôverujete miestu, odkiaľ príkaz
kopírujete: tejto stránke alebo svojej konzole DENIS, ktorej program nesie tie isté kľúče. Inštalátor potom program skontroluje rovnako.
Príkaz, ktorý vytvorí konzola, navyše menuje svoje vydanie a odmietne podpísaný zoznam iného. Tento vezme
najnovšie vydanie a povie, ktoré dostal: to, že GitHub ponúka najnovšie, podpis nedokazuje.

Potrebuje `bash`, `curl` a **OpenSSL 3** (Ubuntu 22.04, Debian 12, RHEL 9 alebo novší). So starším OpenSSL sa zastaví s „the
signature is wrong, or OpenSSL 3 is missing here to check it“: stiahnite `install.sh`, `SHA256SUMS` a
`SHA256SUMS.sig` na inom počítači, skontrolujte ich tam ako nižšie, skopírujte `install.sh` a spustite
`sudo bash install.sh --no-signature-check` (program sa potom kontroluje len podľa SHA-256). Voľby inštalátora idú na koniec
riadku, za `denis-install`: `... denis-install --postgres`.

**Alpine:** inštalátor je skript bash a sťahuje cez curl, preto ich najprv pridajte a potom spustite riadok vyššie ako root bez
`sudo`:

```sh
apk add bash curl openssl
```

Zapíše `/etc/init.d/denis` (nad ním dohliada `supervise-daemon` z OpenRC, spúšťa sa pri štarte v runlevele `default`),
loguje do `/var/log/denis/denis.log` a procesu používateľa `denis` dá cez OpenRC dve zachytávacie capabilities
(`capabilities=`, OpenRC 0.45 alebo novší, takže konzola stále vie program aktualizovať). Na staršom OpenRC namiesto toho dá
capabilities samotnému súboru programu cez `setcap` (v prípade potreby nainštaluje `libcap-setcap`); aktualizácie potom idú
cez inštalátor, pretože konzola súbor s capabilities nenahrádza, a ten súbor smie spustiť len root a používateľ `denis`
(4.10.1), lebo dáva svoje capabilities tomu, kto ho spustí. Spravujete ho cez
`rc-service denis status|restart|stop`.

Súbory logu sa na Alpine samy neobmedzujú. Inštalátor pre ne zapíše `/etc/logrotate.d/denis` (4.10.1: týždenne alebo
od 50 MB, štyri staré súbory sa ponechajú); platí, keď je logrotate nainštalovaný: `apk add logrotate`.

**Používateľ `denis`.** Služba beží pod systémovým používateľom tohto mena. Keď sa `denis` už volá účet človeka
(číslo používateľa od 1000 a prihlasovací shell), prvá inštalácia sa zastaví a nič nezmení (4.10.1): služba by inak
s tým človekom zdieľala svoju databázu a kľúč. Inštalácia, ktorá tak už beží, sa stále aktualizuje a
`--uninstall --purge` nechá účet tak.

**Skontrolujte inštalátor ručne a pred spustením si ho prečítajte** (vydania od 4.1.1 uvádzajú `install.sh` v podpísanom
`SHA256SUMS`). Riadok vyššie robí tú istú kontrolu. V bashi, s dvoma kľúčmi vydaní zo `src/update_key.rs` (tie isté
kľúče, aké nesie inštalátor; platí podpis ktoréhokoľvek z nich):

```bash
V=vX.Y.Z; B=https://github.com/stefanmesaros/denis/releases/download/$V
curl -fLO $B/install.sh -O $B/SHA256SUMS -O $B/SHA256SUMS.sig
hex2bin() { printf '%b' "$(printf '%s' "$1" | sed 's/../\\x&/g')"; }
hex2bin "$(tr -d ' \n\r' < SHA256SUMS.sig)" > SHA256SUMS.bin
for k in abe75462c8adfb1d4c5aa39d25e44377d00c77442f423c2f01cd51fec40e938e 2778fa3e700058bd21911695e26d09600c827c90075c6c3ede96a77b120ebafc; do
  hex2bin 302a300506032b6570032100$k > denis-release.der
  openssl pkeyutl -verify -pubin -inkey denis-release.der -keyform DER -rawin -in SHA256SUMS -sigfile SHA256SUMS.bin
done                       # one of the two must say: Signature Verified Successfully
sha256sum -c --ignore-missing SHA256SUMS   # must say: install.sh: OK
less install.sh            # it runs as root
sudo bash install.sh
```

Čo vidíte na konci (príklad):

```
==> Signature OK (signed with the DENIS release key)
==> Checksum OK
==> DENIS 2.51.0 is running
    Open   https://192.168.1.20:8443
    Sign in as   admin   with the one-time password below (you must change it at first sign-in):
      xxxxxxxxxxxxxxxxxxxx
    (kept in /var/lib/denis/first-admin-password, readable by denis and root only, until you change it)
```

Otvorte adresu v prehliadači. Raz upozorní na certifikát (DENIS si vytvoril vlastný; o dôvere alebo jeho výmene pozri
[HTTPS](#bezpečný-prístup-k-rozhraniu-https-je-predvolene-zapnuté)), potom sa prihláste ako `admin` jednorazovým heslom a zvoľte si
vlastné. Inštalátor číta heslo z `/var/lib/denis/first-admin-password`, súboru, ktorý vie čítať len používateľ `denis` a root
(mód 0600); DENIS ho nikdy nezapíše do journalu ani do logu. Súbor sa odstráni, keď heslo zmeníte (súbor, ktorého heslo už
nefunguje, sa odstráni aj pri ďalšom štarte). Stratili ste ho?
`sudo -u denis denis user reset admin --db /var/lib/denis/denis.db`.

**Čo inštalátor mení**, a nič iné: program v `/usr/local/lib/denis/denis` (vlastní ho používateľ `denis`, takže sa neskôr
vie aktualizovať sám — pozri *Aktualizácia* nižšie) s príkazom `/usr/local/bin/denis` (od 4.10.1 odkaz
na malý skript `/usr/local/libexec/denis-command`, ktorý patrí používateľovi root a pri volaní rootom spúšťa program ako používateľ `denis`:
ten používateľ môže program nahradiť, takže root ho nikdy nespúšťa, a v termináli dostane vlastný terminál; ako root použite tento príkaz namiesto `sudo -u denis`, ktorý tam, kde sudo nemá `use_pty`, zdieľa terminál roota s programom; súbor, ktorý menujete, musí ten používateľ vedieť čítať alebo zapisovať), systémového
používateľa `denis`, službu `/etc/systemd/system/denis.service`, `/etc/denis/env` (vaše nastavenia) a
`/var/lib/denis` (údaje). Od vydania 4.8.0 so systemd ukladá na disk aj hostiteľského pomocníka, **vypnutého** (kópiu
programu vlastnenú rootom v `/usr/local/libexec/denis/` a unity `denis-host-helper.socket` a `.service`, ani jeden nie je
povolený ani spustený, a boot unit cesty späť pri zmene adresy, `denis-host-helper-revert.service`, tiež vypnutý; pozri
[Starostlivosť o počítač](host-care.md)). Nedotýka sa firewallov ani iných služieb a nikdy nezaberie používaný port.

**Porty.** Konzola počúva na **8443** na každej adrese, alebo na ďalšom voľnom porte, ak je obsadený (8080, „obvyklý“ port,
často používa niečo iné, preto DENIS na serveri nezačína tam). Vlastný zvolíte cez `--port 9000`. `--local-only` počúva len
na `127.0.0.1` (od 8080 nahor), na použitie cez SSH tunel: `ssh -L 8443:localhost:8443 you@server`, potom
`https://localhost:8443`. Ak si vyberiete port, ktorý je už obsadený, inštalátor sa zastaví skôr, než čokoľvek zmení, a povie
to. Ak je zapnutý firewall (`ufw`), inštalátor vám povie jediný príkaz, ktorý port otvorí; sám ho nespustí.

| Voľba | Význam |
|---|---|
| `--version v2.51.0` | nainštaluje to vydanie namiesto najnovšieho |
| `--port N` | port konzoly |
| `--local-only` | počúvať len na tomto počítači |
| `--name NAME` | ďalší názov alebo adresa, ktoré musí certifikát pokrývať (opakovateľné); adresa a názov počítača sa pridajú automaticky |
| `--dry-run` | stiahne a overí, nič nezmení (root netreba): bezpečný spôsob, ako to vyskúšať |
| `--no-service` | nainštaluje program, používateľa `denis`, `/etc/denis/env` a dátový priečinok, ale žiadnu službu (pozri nižšie) |
| `--static` | vezme statický build aj na Debiane alebo Ubuntu |
| `--postgres` | vezme build PostgreSQL (`denis-pg-*`, statický; vydanie 4.2.1 alebo novšie; len master), pre [vysokú dostupnosť](high-availability.md). Vyžaduje sa pri opätovnom spustení inštalátora na inštalácii PostgreSQL (aj na presun takej, ktorá bola postavená ručne z 4.2.0 alebo staršej: na to nepoužívajte tlačidlo Aktualizovať v konzole). Adresu databázy nechajte v `/etc/denis/env` (`DENIS_DATABASE_URL`), nie v súbore služby, ktorý inštalátor prepisuje. Aktualizácie potrebujú `pg_dump` (klient PostgreSQL verzie vášho servera) |
| `--standard` | vezme štandardný build, hoci je nainštalovaný build PostgreSQL (ten odmieta `--database-url`) |
| `--no-signature-check` | skontroluje len SHA-256, pre systém, ktorého `openssl` je na Ed25519 príliš starý |
| `--uninstall` | zastaví a odstráni program a službu (aj unity a kópiu hostiteľského pomocníka), **údaje ponechá** |
| `--uninstall --purge` | zmaže aj údaje (a `/var/lib/denis-host-helper` hostiteľského pomocníka a jeho opt-in súbor `/etc/denis-host-helper/allow-shutdown`), nastavenia a používateľa `denis`. Čo DENIS drží na inom disku, zostáva a je vymenované. Ak je tu nainštalovaný aj vzdialený agent, program, používateľ `denis` a súbory agenta zostanú (4.10.1) |
| `--uninstall --purge --purge-storage` | zmaže aj priečinky DENIS na iných diskoch (4.10.0). Zastaví sa skôr, než sa čokoľvek odstráni, ak niektorý z diskov nie je pripojený |
| `--storage FOLDER` | pripraví priečinok na inom, pripojenom disku pre údaje alebo zálohy (4.10.0): pozri [Príprava disku](operations.md#príprava-disku-installsh---storage-4100). Pri už nainštalovanom DENIS 4.10.0 alebo novšom sa nič nesťahuje ani neaktualizuje |

**Bez služby (`--no-service`).** Pre systém bez systemd aj OpenRC, alebo ak chcete DENIS spúšťať pod vlastným dohľadom
(runit, s6, supervisord, kontajner). Inštalátor program overí a nainštaluje ako obvykle, vytvorí používateľa `denis`,
`/etc/denis/env` (čitateľný pre skupinu `denis`, lebo program si ho číta sám) a `/var/lib/denis`, dá súboru programu
zachytávacie capabilities cez `setcap` a vypíše príkaz na jeho spustenie:

```sh
su -s /bin/sh denis -c 'exec /usr/local/libexec/denis-with-settings /etc/denis/env /usr/local/lib/denis/denis run --db /var/lib/denis/denis.db'
```

Prvý štart zapíše jednorazové heslo `admin` do `/var/lib/denis/first-admin-password` (mód 0600) a povie, kde je. Konzola nevie
aktualizovať súbor programu, ktorý nesie capabilities, preto aktualizujte opätovným spustením
`bash install.sh --no-service` (najprv DENIS zastavte, potom ho spustite). Ten súbor smie spustiť len root
a používateľ `denis` (4.10.1). `--agent --no-service` robí to isté pre
vzdialeného agenta (`denis agent --db /var/lib/denis-agent/agent.db`).

**Neskoršia zmena nastavenia** (port, ďalšie názvy v certifikáte, webhook upozornení…): upravte `/etc/denis/env` a
`sudo systemctl restart denis` (OpenRC: `rc-service denis restart`). Môže tam byť ľubovoľná voľba `denis run`, ktorá má názov
v prostredí, napríklad `DENIS_LISTEN=0.0.0.0:9443`, `DENIS_TLS_NAMES=denis.example.lan`, `DENIS_WEBHOOK=…`,
`DENIS_NO_UPDATE_CHECK=1`. Nastavenie zapnuté/vypnuté prijíma `1`, `true`, `yes` alebo `on` a `0`, `false`, `no`, `off` alebo nič (pred 4.10.1 len `true` a `false`: pri čomkoľvek inom sa DENIS nespustil). Súbor vie čítať len root. Keď `DENIS_LISTEN` uvádza vlastnú adresu počítača (nie `0.0.0.0`) a tá
ešte pri štarte DENIS nie je na rozhraní (neskoro nabehnuté spojenie alebo DHCP), Linux ju naviaže tak či tak
(`IP_FREEBIND`) a log to povie; konzola odpovedá hneď, ako sa adresa objaví. DENIS adresu hľadá každých 30 sekúnd: keď sa
neobjaví do 5 minút (zvyčajne preklep v `DENIS_LISTEN`), log to povie ako chybu a stránka Stav varuje, kým sa neobjaví. Port
pre agentov (`--ingest-listen`) a záložný uzol dvojice sa viažu rovnako; že im chýba adresa, hovorí len log. Na iných systémoch sa DENIS zastaví s „address not available“.

Adresu správy možno z konzoly zmeniť (4.8.0, experimentálne,
[Starostlivosť o počítač](host-care.md#adresa-správy)) len vtedy, keď DENIS počúva na každej adrese
(`DENIS_LISTEN=0.0.0.0:<port>` alebo `[::]:<port>`): zmena sa zachová len stlačením Ponechať v konzole otvorenej na novej
adrese a DENIS tam musí odpovedať. Pri `DENIS_LISTEN` uvádzajúcom starú adresu, alebo loopback za reverzným proxy, sa zmena
odmietne a robí sa na samotnom počítači.

**Aktualizácia.** Konzola povie administrátorom, keď je nová verzia (Nastavenia → Systém → Aktualizácie, alebo banner pod
hlavičkou), a **sama ju nainštaluje** jedným kliknutím — root netreba, pretože `/usr/local/lib/denis` vlastní používateľ
`denis` (`ReadWritePaths` je jediná výnimka, ktorú `ProtectSystem=strict` dovoľuje). Najprv zálohuje databázu do
`/var/lib/denis/backups/` a starý program ponechá ako `/usr/local/lib/denis/denis.previous`. Ak to chcete riadiť sami alebo
máte sieť bez internetu: spustite inštalátor znova (`sudo bash install.sh`, po stiahnutí najnovšieho; na inštalácii
PostgreSQL pridajte `--postgres`; bez neho sa inštalátor, keď inštaláciu rozpozná, zastaví namiesto nahradenia buildu, pozri
[Vysokú dostupnosť](high-availability.md)) —
tá istá záloha, ten istý výsledok (údaje v PostgreSQL inštalátor nezálohuje: najprv urobte `pg_dump`). Sám sa nevracia
na staršiu verziu: keď je vydanie ponúkané ako najnovšie staršie než nainštalované, zastaví sa a
`--version vX.Y.Z` je spôsob, ako sa vrátiť zámerne (4.10.1). Nový program sa zapíše vedľa starého skôr, než sa služba zastaví; ak inštalátor
potom nevie dokončiť prácu (plný disk, stratené spojenie), vráti predchádzajúci program a službu znova spustí
(4.10.1). Inštalácia spred tohto (program priamo v `/usr/local/bin/denis`, vlastnený rootom,
nezapisovateľný pre používateľa služby) potrebuje **raz** spustiť `sudo bash install.sh`, aby sa presunula do nového
usporiadania (aktualizuje aj `ExecStart`/`ReadWritePaths` v systemd unite, čo vie len root); každá ďalšia aktualizácia môže
byť na jedno kliknutie. Ponúkajú sa len stabilné vydania, pokiaľ sa administrátor neprihlási na predbežné
(release candidates, pre testerov; pozri [Aktualizácie](updates.md#predbežné-verzie-pre-testerov)). Ak GitHub nie je
dostupný, tie isté podpísané súbory sa stiahnu z `usedenis.com`, čo sa dá vypnúť. Vzdialení agenti sa aktualizujú zo stránky
**Lokality**, predvolene ručne: pozri [Aktualizácia vzdialených agentov](updates.md#aktualizácia-vzdialených-agentov).

**Ak niečo nie je v poriadku.** `systemctl status denis` a `journalctl -u denis -n 30` povedia, čo sa stalo (OpenRC:
`rc-service denis status` a `tail -n 30 /var/log/denis/denis.log`). Obvyklé prípady:

* *`Address already in use`* znamená, že port v `/etc/denis/env` sa obsadil potom, čo ho inštalátor zvolil (spustil sa iný
  program alebo ste ho presunuli). DENIS skončí, nič iné nezmení a systemd to skúsi päťkrát za dve minúty a potom nechá
  službu *failed*. Nastavte v `/etc/denis/env` voľný `DENIS_LISTEN` a potom
  `sudo systemctl reset-failed denis && sudo systemctl restart denis`. `ss -ltnp` ukáže, kto port drží.
* *Žiadne zariadenia*: pozri [Riešenie problémov](troubleshooting.md).

### Bez inštalátora

To isté ručne (uvedené je x86-64; súbor pre ARM64 je `denis-aarch64-unknown-linux-gnu`; pre statický build vezmite
`denis-x86_64-unknown-linux-musl` a vynechajte balík libpcap):

```bash
sudo apt install libpcap0.8t64            # Ubuntu 22.04 and Debian: libpcap0.8
V=vX.Y.Z                                   # the version you want, see the Releases page
cd /tmp
curl -fLO https://github.com/stefanmesaros/denis/releases/download/$V/denis-x86_64-unknown-linux-gnu
curl -fLO https://github.com/stefanmesaros/denis/releases/download/$V/SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS   # must say: denis-x86_64-unknown-linux-gnu: OK
sudo useradd --system --no-create-home --shell /usr/sbin/nologin denis
sudo install -d -o denis -g denis /usr/local/lib/denis
sudo install -m755 -o denis -g denis denis-x86_64-unknown-linux-gnu /usr/local/lib/denis/denis
sudo ln -sf /usr/local/lib/denis/denis /usr/local/bin/denis   # convenience: sudo -u denis denis backup, ... (not as root: the user denis can replace the program)
sudo curl -fL -o /etc/systemd/system/denis.service https://raw.githubusercontent.com/stefanmesaros/denis/$V/packaging/denis.service
sudo mkdir -p /etc/denis && sudo tee /etc/denis/env >/dev/null <<'EOF'
DENIS_LISTEN=0.0.0.0:8443
DENIS_TLS_NAMES=192.168.1.20
EOF
sudo chmod 600 /etc/denis/env
sudo systemctl daemon-reload && sudo systemctl enable --now denis
sudo cat /var/lib/denis/first-admin-password      # the one-time admin password (removed once changed)
```

(`SHA256SUMS.sig` je podpis Ed25519 súboru `SHA256SUMS`; inštalátor ho overuje kľúčmi vydaní projektu. Ak ho chcete overiť
sami: kľúče sú v `src/update_key.rs` a overí ho `openssl pkeyutl -verify -rawin`. Od 4.6.1 je prvý riadok `SHA256SUMS`
`# denis-release <version>`, podpísaný spolu so zvyškom: skontrolujte, že uvádza vydanie, ktoré ste stiahli. `sha256sum -c`
ho preskočí ako komentár; inštalátor odmietne zoznam vydania 4.6.1 alebo novšieho, ktorý neuvádza požadované vydanie.)

Alebo **zostavte zo zdrojov** (potrebujete [Rust](https://rustup.rs)): `sudo apt install build-essential libpcap-dev`,
`cargo build --release` (statický build: [nižšie](#vlastné-zostavenie-statického-programu)),
`sudo install -m755 -o denis -g denis target/release/denis /usr/local/lib/denis/denis`
(po krokoch `useradd`/`install -d` vyššie), potom kroky služby vyššie.

Služba beží ako neprivilegovaný používateľ `denis` len s capabilities, ktoré zachytávanie paketov potrebuje
(`CAP_NET_RAW`, `CAP_NET_ADMIN`; `setcap` netreba) a údaje drží v `/var/lib/denis`. Syntax unitu sa kontroluje cez
`systemd-analyze verify`; prečítajte si komentáre na začiatku `packaging/denis.service`.

Heslo administrátora pri prvom štarte sa zapíše do `first-admin-password` v dátovom priečinku, čitateľného len pre
používateľa služby (mód 0600): prečítajte ho cez `sudo cat /var/lib/denis/first-admin-password`, alebo pre nové spustite
`sudo -u denis denis user reset admin --db /var/lib/denis/denis.db`. Journal ukazuje len to, kde súbor je, nikdy heslo
(DENIS pred 4.7.0 ho vypisoval do journalu). Heslo treba zmeniť pri prvom prihlásení a súbor sa vtedy odstráni; súbor,
ktorého heslo už nikoho neprihlási (po `denis user reset` alebo zvyšný zo staršej databázy), sa odstráni pri ďalšom štarte.
Inštalácia, ktorá už svojho administrátora má, žiadny súbor nedostane. Prvý administrátor každého tenanta dostane vlastný
súbor v dátovom priečinku toho tenanta (`<data folder>/tenants/<tenant>/first-admin-password`). Na Windows súbor nemá mode
bity: preberá oprávnenia dátového priečinka, ktorý `install.ps1` obmedzuje na Administrators a SYSTEM (podľa najlepšej
snahy: dátový priečinok so širšími oprávneniami ich dá aj súboru).

### Vlastné zostavenie statického programu

Súbory vydania `denis-x86_64-unknown-linux-musl` a `denis-aarch64-unknown-linux-musl` sú zostavené s knižnicou C musl a
libpcap je v nich zalinkovaný. Nepotrebujú nič inštalovať a bežia na Alpine, Debiane, RHEL, Arch, systémoch s
`libpcap.so.1` aj bez libpcap. Stavajú sa v kontajneri Alpine, takže treba len Docker. Skript je v strome zdrojov vydania
(medzi súbormi vydania nie je):

```bash
tools/build-musl.sh                              # -> ./denis-<arch>-unknown-linux-musl (this machine's CPU type)
tools/build-musl.sh --smoke ./denis-aarch64-unknown-linux-musl   # run it in a clean alpine container
FEATURES=postgres tools/build-musl.sh            # the PostgreSQL flavour -> ./denis-pg-<arch>-unknown-linux-musl
```

Čo skript robí v kontajneri `rust:1-alpine` (v skripte pripnutý podľa digestu; vydávací workflow spúšťa ten istý skript):

```sh
apk add gcc musl-dev libpcap-dev pkgconf linux-headers file   # libpcap-dev includes the static libpcap.a
export RUSTFLAGS="-C target-feature=+crt-static"           # link the C library in
export PKG_CONFIG_ALL_STATIC=1                             # make the pcap crate link libpcap.a, not libpcap.so
cargo build --release --locked --target "$(uname -m)-unknown-linux-musl"
file target/.../denis                                      # must say "static-pie linked" (or "statically linked")
```

`--smoke` spustí výsledok v čistom kontajneri `alpine:latest` bez pridaných balíkov: `denis --version`,
`denis interfaces`, potom `denis run --passive-only`, kým `/api/health` neodpovie.

Build je pre CPU počítača (alebo Docker VM), na ktorom beží: Mac s Apple silicon vytvorí súbor ARM64. Súbor x86-64 vytvára
vydávací workflow na x86-64 runneri (alebo lokálne s `docker run --platform linux/amd64`, emulovane a pomaly). Release build
crate `denis` potrebuje asi 3 GB pamäte; dajte Dockeru toľko, alebo swap.

## Bezpečný prístup k rozhraniu: HTTPS je predvolene zapnuté

DENIS podáva konzolu **aj port agentov cez HTTPS hneď po inštalácii**. Pri prvom štarte vytvorí malú certifikačnú autoritu
(„DENIS local CA“) a serverový certifikát pre `localhost`, názov a adresy tohto počítača (a akékoľvek `--tls-name`).
Certifikát platí asi dva roky a **obnoví sa automaticky** pred koncom, alebo keď počítač dostane novú adresu. Od
4.11.0 má nová certifikačná autorita a jej certifikát kľúče ECDSA P-384; existujúca autorita zostáva, s certifikátmi
svojho druhu, takže ničomu netreba dôverovať nanovo. Len TLS 1.2/1.3, s [postkvantovou výmenou kľúčov](security.md)
pre každého, kto ju ponúka, ponúka sa HTTP/2, session cookie je označená `Secure` a volá sa `__Host-denis_session`
([podrobnosti](security.md#session-cookie-4100)).

Autorita vie ručiť len za túto konzolu: vytvorí sa s obmedzeniami mien X.509, ktoré ju obmedzujú na vlastné mená hostiteľa
konzoly (a ich subdomény) a na súkromné, loopback, link-local a carrier-grade-NAT adresy (plus akúkoľvek verejnú adresu,
ktorú počítač má alebo je ňou pomenovaný). Ani niekto, kto by neskôr skopíroval `tls/ca.key`, ju nemôže použiť na vydávanie
sa za iný web voči prehliadaču, ktorý CA dôveruje. Nové `--tls-name`,
nové meno počítača ani nová verejná adresa mimo týchto mien **nevytvorí** novú autoritu (od 4.10.1;
predtým sa do hodiny vytvorila a každý agent, ktorý mal pripnutú starú, prestal hlásiť): certifikát ide
bez nich a log aj stránka Stav (`tls_names_not_covered`) menujú, čo chýba. Ak to chcete pokryť, zmažte
`tls/ca.pem` a `tls/ca.key`, reštartujte, dôverujte novej CA a dajte agentom nový súbor cez `--master-ca`. DENIS sám vytvorí
novú autoritu len vtedy, keď žiadna nie je alebo keď končí do roka, a tú, ktorú nahrádza, ponechá ako
`ca.pem.previous` a `ca.key.previous`. Autorita vytvorená staršou verziou
obmedzenia nemá: funguje ďalej a log aj stránka Stav varujú, kým ju nenahradíte (zmažte `tls/ca.pem` a `tls/ca.key`,
reštartujte, dôverujte novej CA a dajte agentom nový súbor cez `--master-ca`).

Otvorte **https://localhost:8080** (alebo adresu a port, ktoré ste nastavili v `DENIS_LISTEN`). Prehliadače autoritu DENIS
nepoznajú, preto raz varujú. Dva spôsoby, ako varovanie odstrániť:

* **Raz dôverujte CA DENIS**: *Nastavenia → Prihlasovanie a zabezpečenie → Certifikát HTTPS → Stiahnuť certifikát CA* (alebo
  skopírujte `tls/ca.pem` vedľa databázy) a pridajte ju do úložiska dôveryhodnosti prehliadača alebo operačného systému. Od
  tej chvíle je vygenerovaný certifikát dôveryhodný, aj po každom automatickom obnovení.
* **Použiť vlastný certifikát** (Let's Encrypt, firemná CA, kúpený): *Nastavenia → Prihlasovanie a zabezpečenie → Certifikát
  HTTPS → Použiť vlastný certifikát…*, vložte reťaz a súkromný kľúč. DENIS skontroluje, že k sebe patria a sú platné, a začne
  ich používať **hneď, bez reštartu**. *Späť na vygenerovaný certifikát* to zruší.

Radšej súbory? `denis run --tls-cert fullchain.pem --tls-key privkey.pem` použije vaše súbory (znova ich číta každých 6 hodín,
takže obnovený certifikát nepotrebuje reštart) a nahratie v konzole sa potom vypne. Certifikáty a kľúče sú v `tls/` vedľa
databázy (`--tls-dir` ich presunie); kľúče vie čítať len používateľ DENIS.

Agenti na iných počítačoch dôverujú certifikátu mastera cez `--master-ca`: dajte im súbor CA (`tls/ca.pem`, stiahnuteľný z
konzoly). Pri viac než pár agentoch je únavné kopírovanie súboru na každý počítač — nie obnova: CA je dlhodobá a pri obnove
vlastného certifikátu mastera sa nemení, takže raz nastavený agent funguje cez každú neskoršiu obnovu bez ďalšieho zásahu.
Ak chcete kopírovanie súboru vynechať, použite `--master-ca-pem` (alebo `DENIS_MASTER_CA_PEM`) s *textom* certifikátu
namiesto cesty — *Nastavenia → Prihlasovanie a zabezpečenie → Certifikát HTTPS → Kopírovať pre --master-ca-pem* ho dá do
schránky, pripravený prejsť cez to, čím už nasadzujete token každého agenta (správca tajomstiev, Ansible, cloud-init), bez
ďalšieho prenosu na každý počítač. Zadajte buď `--master-ca`, alebo `--master-ca-pem`, nikdy oboje.

Keďže listener, ktorý nie je na loopbacku, prijíma ľubovoľný názov `Host`, dajte pred neho firewall, ak je dosiahnuteľný zo
siete, ktorej úplne nedôverujete.

**Obyčajné HTTP (len keď TLS zabezpečuje niečo iné):** `--no-tls` podáva obyčajné HTTP. Použite ho za reverzným proxy na tom
istom počítači alebo so SSH tunelom (`ssh -L 8080:localhost:8080 you@server`). Obyčajné HTTP **nevystavujte** v sieti:
prihlasovacie údaje a session cookie by cez ňu putovali v čitateľnej podobe.

**TLS reverzný proxy na tom istom počítači** (pre zdieľanú konzolu). Príklad s Caddy (automatické certifikáty):

```
denis.example.com {
    reverse_proxy 127.0.0.1:8080
}
```

Spustite DENIS s `--no-tls --secure-cookies --public-url https://denis.example.com`. Kým rozhranie počúva na loopbacku,
DENIS odmieta každý názov `Host`, ktorý nepozná (ochrana proti DNS rebinding); `--public-url` mu povie, že verejný názov je
v poriadku, a zároveň je to to, na čo sa viažu [passkeys](security.md#passkeys). Caddy predvolene odovzdáva pôvodný `Host`;
pri nginx použite `proxy_set_header Host $host;` (keď verejný port nie je 443, použite `proxy_set_header Host
$http_host;`, aby sa port preniesol) a `proxy_set_header X-Forwarded-For $remote_addr;` (DENIS používa poslednú položku
`X-Forwarded-For` na obmedzenie pokusov o prihlásenie na klienta a v auditnom zázname). Proxy uveďte v
`DENIS_TRUSTED_PROXIES` alebo `--trusted-proxy` (adresy alebo rozsahy CIDR, oddelené čiarkou): `--trusted-proxy 127.0.0.1`
pre proxy na tomto počítači (potrebné na novej inštalácii od 4.6.1; povýšená hlavičku od proxy na tomto počítači berie aj
bez toho a Stav žiada, aby ste ho uviedli), alebo adresu proxy na inom počítači (load balancer). Bez toho všetci klienti za
tým proxy zdieľajú jeho adresu pre limity prihlásenia
([Bezpečnosť](security.md#limity-prihlásenia-a-zablokovanie)).

Zmena v *Nastavenia, MSP* alebo na stránke úložiska sa prijme len zo stránky samotnej konzoly: DENIS porovná
`Origin` prehliadača s `Host`, ktorý proxy posiela ďalej, a od 4.10.1 aj s menami uvedenými v `--public-url` a
`--allowed-host`. Všetko ostatné sa odmietne s `cross_origin_refused`; keď sa vám to za proxy stane, nastavte jedno
z tých dvoch.

## Používatelia a roly

Používateľov spravujte na karte **Používatelia** (administrátori) alebo z CLI na serveri:

```bash
denis user list
denis user add jana --role editor        # prints a one-time password
denis user reset jana                    # new one-time password, signs her out everywhere
denis user disable jana                  # and: denis user enable jana
denis user reset-mfa jana                # removes her authenticator app and signs her out; she sets it up again
denis user reset-mfa --unreadable        # every account whose authenticator app secrets.key cannot open
denis user reset-passkeys jana           # removes all her passkeys and signs her out; she signs in with the password
denis user scrub-backups               # seals authenticator secrets left readable in scheduled and manual backups
denis user sites-clear jana              # removes every site limit of jana (a site administrator becomes a full one)
```

`denis user` pracuje nad súborom SQLite (`--db`, `--data-dir` pre to, kde je `secrets.key`) alebo, na inštalácii PostgreSQL,
nad databázou z `--database-url` (tá istá hodnota ako `denis run`, heslo v `DENIS_DATABASE_PASSWORD`), takže z inštalácie,
do ktorej sa nedá dostať, sa vždy dá zotaviť zo shellu hostiteľa. Čo zmení, je od 4.10.1
v auditnom zázname pod názvami akcií konzoly (`user.create`, `user.reset_password`, `user.update`,
`user.site_access`), od `command line` a s menom účtu na hostiteľovi.

| Rola | Môže |
|---|---|
| **prehliadač** | všetko vidieť, exportovať CSV, otvoriť report |
| **editor** | + upravovať zariadenia, pridávať/importovať zariadenia, potvrdzovať upozornenia, spúšťať skeny |
| **admin** | + spravovať používateľov, tokeny agentov, prezerať auditný záznam, mazať ručné zariadenia |

Pravidlá: nové a obnovené heslá sú jednorazové a **musia sa zmeniť pri prvom prihlásení**; heslá potrebujú ≥ 12 znakov;
päť nesprávnych hesiel z jednej adresy zablokuje účet *pre túto adresu* na 30 sekúnd (pri opakovaných zlyhaniach sa
zdvojnásobuje, najviac na 15 minút; presné limity a to, prečo cudzinec nemôže vymknúť vlastníka, sú v
[Bezpečnosti](security.md#limity-prihlásenia-a-zablokovanie)); relácie sa končia po 12 h nečinnosti alebo 7 dňoch; zmena hesla
odhlási ostatné relácie používateľa; **posledný povolený administrátor sa nedá odstrániť ani degradovať** a od 4.3 ani
posledný, ktorý nie je obmedzený na niektoré lokality ([administrátori lokalít](tour.md#používatelia-správcovia)). Všetko
bezpečnostne podstatné je v auditnom zázname.

## Viac lokalít (agenti)

### Jednoduchá cesta

1. Na masteri sa uistite, že prijíma agentov: *Nastavenia → Zachytávanie → Sieťové rozhranie → Prijímať vzdialených agentov
   na* (napríklad `0.0.0.0:8081`), potom reštartujte. Alebo ho spustite s `denis run --ingest-listen 0.0.0.0:8081`.
2. Otvorte kartu **Lokality** a stlačte **Pridať agenta**. Dajte agentovi id (a ak chcete, meno a lokalitu; id
   `local` a id začínajúce na `demo-` sú vyhradené) a DENIS vytvorí
   jeho token a ukáže presné príkazy s adresou tohto mastera a certifikátom CA už vyplnenými, pripravené na kopírovanie:
   jeden pre Linux, jeden pre Docker a jeden na ručné spustenie `denis agent`. Token sa ukáže raz.
3. Na vzdialenom počítači spustite linuxový príkaz. Vyzerá takto (hodnoty vyplní dialóg; certifikát CA nasleduje ako text po
   `<<'PEM_…'`, náhodnom oddeľovači). Inštalátor potom vyžiada token: vložte ho z dialógu. Od 4.1.1 token nie je na
   príkazovom riadku, kde by ho iní používatelia počítača prečítali v zozname procesov, a nie je ani v histórii shellu
   (fungujú aj `DENIS_AGENT_TOKEN` v prostredí alebo `--token-file FILE`; `--token` stále funguje). `denis run` a `denis agent` vo svojom logu povedia, keď je
   tajomstvo (`--webhook`, `--token`, `--enroll-code`) na príkazovom riadku namiesto v prostredí (4.10.1).

![Lokality, registrácia jedným riadkom: adresa, koľko agentov a voliteľný popis a lokalita](../../docs/img/sites-enroll.png)

![Registračný kód, ukázaný s príkladovým kódom: príkaz na jeden riadok a to isté pre iné spôsoby inštalácie, a agenti, ktorí sa zaregistrovali](../../docs/img/sites-enroll-code.png)

```bash
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/download/v4.10.1; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); [ "$r" = 4.10.1 ] || no "the signed list is of release $r, not 4.10.1"; h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install --version v4.10.1 --agent --master https://MASTER:8081 --id branch-1 --name 'Branch office' --site Branch --flows --master-ca-pem - <<'PEM_7Q2K9XWA'
-----BEGIN CERTIFICATE-----
…
-----END CERTIFICATE-----
PEM_7Q2K9XWA
```

**Registrácia jedným riadkom (4.4).** Namiesto id agenta a tokenu vytvorte kód: **Lokality, Registrácia jedným riadkom**.
Vyberte, ktorá z adries mastera pôjde do kódu (tá vo vašej sieti, alebo verejná), koľko agentov smie zaregistrovať (1, alebo
číslo pre flotilu) a stlačte *Vytvoriť kód*. Kód funguje 24 hodín a len pre toľko agentov; každý agent dostane vlastný token.
Dialóg ukáže príkaz a to isté pre cloud-init, user-data EC2, Docker, Ansible a systemd a živý stav *Čaká sa na registráciu
agenta... Pripojené: <id>*, kým ho spúšťate:

```
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install --agent --enroll dme1.…
```

Kód nesie adresu mastera a pri masteri s vlastnou certifikačnou autoritou SHA-256 toho certifikátu. Riadok skontroluje podpis a kontrolný súčet `install.sh` skôr, než ho spustí, kľúčmi vydaní zapísanými v riadku
([čo kontroluje](#inštalácia-na-server-s-linuxom-trvalá-služba)), a zastaví sa, keď niečo nesedí; príkazy pre
cloud-init, EC2 user-data, Ansible a Pridať agenta robia to isté. `install.sh` (ktorý potom kontroluje podpis a kontrolný súčet vydania) certifikát stiahne z konzoly mastera, použije ho len vtedy, keď je jeho
SHA-256 pripnutý, vymení kód za trvalý token agenta a zapíše ho do `/etc/denis/agent.env` (mód 600). Kód je na príkazovom
riadku jednoriadkového príkazu, preto na zdieľanom počítači ho zadajte v prostredí (`sudo -E`, `DENIS_ENROLL_CODE`) alebo v
súbore (`--enroll-file FILE`). Program agenta to isté urobí sám, keď sa spustí s `DENIS_ENROLL_CODE` a bez tokenu (Docker,
systemd, Ansible): výsledok uchová pod `<data folder>/enrolled/` a kód potom ignoruje. `denis agent-enroll` je ten krok
samostatne. **Odvolajte kód** v dialógu (alebo `DELETE /api/enroll-codes/{id}`), ak ho chcete zastaviť skôr; už
zaregistrovaní agenti si tokeny ponechajú. Agent starší než 4.4 jednoducho naďalej používa Pridať agenta. Pridať agenta sa
nezmenilo.

**Keď sa registrácia preruší (4.5.2).** Na masteri sú spotrebovanie jedného použitia kódu, vytvorenie tokenu agenta a zápis
auditnej položky jednou databázovou transakciou: pád alebo chyba nechá buď všetko, alebo nič, nikdy použitý kód bez tokenu.
Ak sa stratí len *odpoveď* (prerušené spojenie, reštart mastera v tej chvíli), agent tú istú požiadavku zopakuje (tri pokusy
s tým istým náhodným dôkazom, ktorý si pre túto jednu výmenu vygeneroval). Do piatich minút od prvého pokusu a kým sa token
z prvého pokusu nikdy nepoužil, master znova odpovie pre to isté id agenta s **novým** tokenom, prvý odvolá a druhé použitie
kódu neodpočíta. Nahradiť sa dá len token vydaný registráciou: údaj vydaný medzitým ručne (napríklad opätovné vydanie
administrátorom) sa starým dôkazom nikdy nedotkne. Päť minút platí aj vtedy, keď do nich spadne vypršanie samotného kódu
(vypršanie končí len nové registrácie). Prvé použitie tokenu sa zaznamená v tom istom databázovom príkaze, ktorý kontroluje,
že je stále aktívny, takže prvá požiadavka a opakovanie nemôžu oba uspieť. Na agentovi sa dôkaz zapíše do súkromného súboru
vedľa cieľového priečinka (`.enrolled.pending`, mód 600, vyprázdnený na disk) pred prvou požiadavkou a po zverejnení
výsledku sa odstráni, takže ten istý agent spustený po páde alebo reštarte zopakuje požiadavku s tým istým dôkazom (záznam
starší než päť minút, alebo pre iný kód či id, sa znova nepoužije); všetko, čo zapisuje do priečinka, beží pod jedným
zámkovým súborom (`.enrolled.lock`) a druhý zapisovateľ dostane pokyn počkať. Po piatich minútach, s iným dôkazom, alebo keď
sa prvý token už použil, sa opakovanie odmietne ako predtým a cesta von je tiež ako predtým: odvolajte a zmažte to id v
**Lokality** a zaregistrujte znova (spotrebuje sa ďalšie použitie kódu). Na agentovi sa výsledok (`master`, `token`, `id`,
`ca.pem` a `manifest` s ich SHA-256) zostaví v skrytom priečinku vedľa `enrolled/` a presunie na miesto jedným
premenovaním, pričom manifest je znakom dokončenej registrácie; priečinok, ktorý nezodpovedá manifestu, sa ohlási ako
poškodený a nepoužije. Priečinok alebo súbor v ňom, ktorý je odkazom alebo patrí inému používateľovi, sa odmietne a
oprávnenia sa len zužujú (priečinok 700, súbory 600). Priečinok zapísaný staršou verziou (bez manifestu) sa prijme, ako bol.

`install.sh --agent` stiahne to isté podpísané vydanie ako inštalácia mastera a skontroluje jeho podpis a kontrolný súčet skôr,
než čokoľvek zmení. Potom program nainštaluje rovnako, zapíše `/etc/denis/agent.env` (mód 600, lebo je v ňom token), dá CA do
`/etc/denis/ca.pem`, nainštaluje službu `denis-agent` a spustí ju. Asi do minúty sa agent objaví na masteri v **Lokality**.
Podrobnosti:

* `--dry-run` stiahne a overí a povie, čo by zapísal, bez akejkoľvek zmeny a bez roota.
* Odmietne bežať na počítači, ktorý už prevádzkuje master (tá istá sieť by sa sledovala dvakrát); ak to naozaj chcete,
  pridajte `--allow-master-here`.
* `--master-ca-pem FILE` vezme namiesto toho súbor; keď master používa verejne dôveryhodný certifikát, voľbu vynechajte.
  `--master-ca-pem -` číta text zo štandardného vstupu, ktorý príkaz ponecháva inštalátoru.
* Obyčajná adresa mastera `http://` sa odmietne, pokiaľ nepridáte `--allow-plain-http` (VPN alebo tunel, ktorému
  dôverujete). Dialóg ju za vás nikdy nepridá: varuje a voľbu pridáte sami.
* Režim agenta potrebuje vydanie 4.1.0 alebo novšie (počíta sa aj release candidate 4.1.0). Bez `--version` vezme
  inštalátor najnovšie stabilné vydanie; release candidate musíte menovať cez `--version`, pretože „latest“ preskakuje
  predbežné verzie.
* Na Alpine je agent tiež služba OpenRC (`/etc/init.d/denis-agent`, log `/var/log/denis/denis-agent.log`) a statický build
  (režim agenta na Alpine preto potrebuje 4.1.1 alebo novší).
* Na neskoršiu zmenu nastavení upravte `/etc/denis/agent.env` a `sudo systemctl restart denis-agent` (OpenRC:
  `rc-service denis-agent restart`), alebo spustite inštalátor znova s novým tokenom. Spustenie samotného `--agent`
  aktualizuje program a nastavenia ponechá. `--agent --uninstall` odstráni službu (`--purge` zmaže aj jej údaje a
  nastavenia).
* Docker: pozri [Docker, spustenie vzdialeného agenta](docker.md#spustenie-vzdialeného-agenta).

### Ručne

Na masteri:

```bash
denis run --ingest-listen 0.0.0.0:8081
denis agent-token issue --id branch-1 --label "Branch office"     # prints a token once
```

Na vzdialenej lokalite:

```bash
DENIS_AGENT_TOKEN=dat_… denis agent --master https://MASTER:8081 --master-ca /etc/denis/ca.pem --id branch-1 --name "Branch office" --site Branch --flows
```

Nastavenia agenta môžu prísť aj z prostredia (`DENIS_MASTER`, `DENIS_AGENT_TOKEN`, `DENIS_AGENT_ID`, `DENIS_AGENT_NAME`,
`DENIS_AGENT_SITE`, `DENIS_FLOWS`, `DENIS_MASTER_CA` alebo `DENIS_MASTER_CA_PEM`); tak sa konfiguruje nainštalovaná služba
a obraz Dockeru. `packaging/denis-agent.service` je súbor služby, ktorý používa inštalátor; netreba ho upravovať.

### Lokalita zbiera ďalej, aj keď je master preč

Od 4.5.4 agent, ktorý bol raz nastavený, nepotrebuje master na spustenie ani na uchovanie údajov.

* **Štart.** Pred začiatkom zberu sa agent raz opýta mastera (`/api/v1/ping`). Ak sa master **nedá dosiahnuť** (názov sa
  nepreloží, spojenie alebo TLS handshake zlyhá, vyprší čas, alebo proxy odpovie chybou), agent sa spustí aj tak, v logu
  povie `collecting, master unreachable since ...` a skúša ďalej. Štart sa zastaví len vtedy, keď master agenta **odmietne**
  (HTTP 401: token je neznámy alebo odvolaný; 403: token pre tohto agenta neplatí) alebo keď sa nedá prečítať vlastná
  konfigurácia agenta (žiadny token, nečitateľný súbor CA). **Za behu** znamenajú tie isté dve odpovede to isté (od 4.6.1;
  predtým sa 403 počítalo ako „master nedostupný“): agent povie `collecting_master_refuses`, zbiera ďalej, hlásenia si drží
  na disku a pošle ich, keď sa spustí s tokenom, ktorý master prijme. Prvá registrácia jednorazovým kódom master stále
  potrebuje: kód sa vymieňa tam.
* **Front na disku.** Každé hlásenie sa pred odoslaním zapíše do vlastnej databázy agenta (tabuľka `agent_outbox`) a
  zmaže sa, keď ho master potvrdí. Čakajúce hlásenie sa posiela znova nezmenené, aj po reštarte agenta alebo jeho počítača,
  s tým istým id behu a číslom, takže ho master nezapočíta dvakrát. Keď sa master vráti, čakajúce hlásenia odchádzajú od
  najstaršieho, asi jedno za sekundu.
* **Hranice.** Front uchováva najviac 512 MiB hlásení (`--outbox-max-mb`, `DENIS_AGENT_OUTBOX_MAX_MB` v
  `/etc/denis/agent.env`; aspoň 64) a žiadne hlásenie dlhšie než 72 hodín. Za hranicou sa **najstaršie** hlásenia zahadzujú a
  počítajú. 512 MiB je najlepší odhad, nie nameraná hodnota: tichá lokalita zostane celých 72 hodín hlboko pod ňou, rušná s
  `--flows` ju môže dosiahnuť skôr. Súbor databázy rastie o to, čo čaká, a sám sa už nezmenší; disk plánujte na hranicu.
* **Poctivé medzery.** Ďalšie hlásenie agenta masteru povie, koľko hlásení bolo zahodených a aké časové rozpätie pokrývali.
  Master to zaznamená vo svojej evidencii prijatých hlásení (v **Lokality** pod „Neúplné údaje“ a ako oznámenie), zapíše do
  auditného záznamu (`agent.batches_dropped`) a ukazuje sedem dní v **Stave** („Remote sites gave up reports they could not
  deliver to this master ...“). Od 4.6.0 to platí aj pre hlásenie, ktoré master odmietol (ako príliš veľké alebo po 20
  zlyhaniach nad ním): čo nieslo, sa povie raz, samotným masterom alebo ďalším hlásením agenta. Keď zahodené hlásenia
  patrili k behu, o ktorom master už počul, Lokality ukazujú aj dieru v ich číslach („never arrived“); oba riadky potom
  opisujú tie isté hlásenia (najlepší odhad: agent nehovorí, ktoré čísla zahodil). Záznamy prevádzky z toho rozpätia na
  masteri chýbajú; zariadenia nie, pretože agent po odpovedi mastera každé zariadenie pošle znova. Upozornenia na to, čo sa
  stalo počas výpadku, sa vyvolajú, keď hlásenia dorazia, nie keď sa to stalo.
* **Zastavenie a reštart.** Plánované zastavenie (`systemctl stop denis-agent`, aktualizácia) zapíše posledné zberné okno do
  frontu a pár sekúnd ponúka čakajúce masteru; čo dovtedy nie je potvrdené, pošle ďalší štart; na posielanie, ktoré v tej
  chvíli visí, sa nečaká (4.6.0). Pád alebo výpadok napájania stratí nanajvýš to, čo sa zozbieralo od posledného zápisu
  hlásenia (jeden interval hlásenia, alebo až minútu, kým hlásenia čakajú), nikdy hlásenie, ktoré bolo zapísané: od 4.6.0 sa
  každý zápis hlásenia do frontu zosynchronizuje na disk (jedna synchronizácia za interval hlásenia). Hlásenia zaradené pod
  iným id agenta (agent bol znova zaregistrovaný s novým `--id` a ponechal si dátový priečinok) sa pri štarte zahodia a
  započítajú, lebo ich master pre tento token odmieta (4.6.0).
* **Zaneprázdnený master.** Keď master odpovie „too many reports right now“ (HTTP 429) alebo „retry shortly“ (HTTP 503 s
  `Retry-After`: nie je vedúcim dvojice alebo mu na chvíľu zlyhala databáza), agent si hlásenie ponechá, čaká tak dlho, ako
  master žiada, a zostáva `reporting`; takéto hlásenie sa preň nikdy nezahodí (4.6.0). Od 4.6.0 master na chybu vlastnej
  databázy odpovedá takto namiesto HTTP 500, ktoré agent počíta a po 20 po sebe pre jedno hlásenie hlásenie zahodí. 503 bez
  `Retry-After` (proxy pred masterom, ktorý nebeží) sa počíta ako „master nedostupný“.
* **Stav.** `agent-status.json` v dátovom priečinku agenta (pri nainštalovanej službe
  `/var/lib/denis-agent/agent-status.json`) hovorí `reporting`, `collecting_master_unreachable`,
  `collecting_master_refuses` alebo (od 4.6.1) `stopped` po plánovanom zastavení, od kedy, prečo, koľko hlásení čaká,
  koľko bolo od štartu zahodených a `reporter_restarts`. `updated_at` je čas poslednej zmeny stavu; `alive_at` (4.6.1) je
  čas, keď bežiaci agent súbor naposledy zapísal, aspoň každých 5 minút. Súbor, ktorého `alive_at` je starší než 15 minút a
  nehovorí `stopped`, patrí agentovi, ktorý skončil bez plánovaného zastavenia (pád, kill, výpadok napájania). Neobsahuje
  token ani adresu.
* **Slučka hlásení je strážená.** Ak časť agenta, ktorá stavia a posiela hlásenia, zlyhá (chyba v programe), po krátkej
  pauze sa spustí znova a zlyhanie sa započíta: v `agent-status.json` (`reporter_restarts`), v logu agenta a na masteri ako
  oznámenie pre lokalitu a auditný riadok (`agent.reporter_restarted`). Čo tá časť v tej chvíli držala v pamäti (najviac asi
  jeden interval záznamov), sa stratí; hlásenia už na disku nie. Ak zlyhá viac než 5-krát za 10 minút, agent skončí s chybou,
  aby ho systemd alebo OpenRC spustil znova.
* **Hlásenie, ktoré master odmietne.** Keď master hlásenie odmietne ako neprijateľné (HTTP 400 alebo 422), jeho záznamy sa
  zahodia, ale jeho zariadenia sa pošlú znova neskorším hlásením (najviac 3-krát za hodinu, aby zariadenie, ktoré master
  sám odmieta, nerobilo z každého hlásenia odmietnuté).

Čo sa kontroluje a ako (overené automatickými testmi proti skutočnému príjmovému kódu a lokálnemu listeneru, nie na
skutočnom WAN spojení ani s nainštalovanou službou): štart, keď na adrese mastera nič nepočúva, reštart uprostred výpadku,
front na hranici veľkosti aj veku, 401 pri štarte, plánované zastavenie. Predvolených 512 MiB a čas dobehnutia po dlhom
výpadku nie sú zmerané.

### Windows a macOS

Inštalátor agenta pre Windows ani macOS zatiaľ neexistuje. `packaging/install.sh` je len pre Linux (systemd, OpenRC alebo
`--no-service`). Skript pre Windows `packaging/install.ps1` nebol overený a neexistuje podpísané vydanie pre Windows, takže
agent na Windows dnes podporovať nevieme. Na macOS (alebo kdekoľvek inde) si môžete program stiahnuť a spustiť
`denis agent ...` ručne ako vyššie, ale služba sa nenastaví a zachytávanie potrebuje administrátorské práva; tieto cesty pre
agentov neboli otestované. Pre lokalitu bez linuxového stroja spustite agenta na malom linuxovom zariadení alebo v Dockeri v
sieti lokality.

* Každý agent má **vlastný token viazaný na svoje id**; token nemôže hovoriť za iného agenta. Odvoláte ho cez
  `denis agent-token revoke --id branch-1` (alebo na karte **Lokality**): agent je okamžite odrezaný.
* Agenti nadväzujú len *odchádzajúce* spojenia. Posielajú zmeny každých 15 s a neodoslané údaje držia vo fronte na disku (pozri vyššie), kým je master nedostupný.
* **Príjmový port hovorí rovnakým HTTPS ako konzola** (lokálna CA DENIS alebo váš vlastný certifikát; pozri
  [HTTPS](#bezpečný-prístup-k-rozhraniu-https-je-predvolene-zapnuté)) a agent pripína CA mastera cez
  `--master-ca` / `--master-ca-pem`. Cez internet sa stále oplatí pridať pravidlo firewallu obmedzujúce port na adresy
  agentov, alebo VPN (WireGuard/Tailscale/SSH tunel). Opakované zlé tokeny z jednej adresy sa obmedzujú; platný token sa
  pre svoju adresu nikdy neodmietne.
* Listener sa dá zapnúť aj z konzoly (*Nastavenia → Zachytávanie → Sieťové rozhranie*, „Prijímať vzdialených agentov na“);
  ako pri voľbe rozhrania potrebuje na účinnosť reštart.
* Dajte každej lokalite vlastné obdobie učenia; master to rieši automaticky.
* **Nastavte agentovi čas** (NTP). Master zahadzuje záznamy datované viac než 1 hodinu pred vlastnými hodinami alebo staršie
  než 7 dní a stránka Stav menuje agenta, ktorého záznamy sa preto zahadzujú. Čas zariadenia spred roku 2000 (doska bez
  batériových hodín hlási 1970) sa nahradí časom mastera a počíta rovnako; „naposledy videné“ zariadenia sa kvôli hláseniu
  agenta nikdy neposúva dozadu.
* **Nové zariadenia agenta** sa počítajú do tých istých limitov ako vlastné zariadenia mastera: najviac 50 000 zariadení na
  lokalitu a po prvej hodine lokality (jej prvej úplnej synchronizácii) najviac 2 000 nových zariadení za minútu. Lokalita
  blízko 50 000 (90 %) si miesto uvoľní sama: raz za hodinu DENIS odstráni zariadenia tej lokality, ktoré neboli videné 30
  dní a na ktoré nič neodkazuje (žiadne meno, vlastník, stav ani poznámka, žiadne upozornenie ani udalosť, žiadna
  vynucovacia akcia, nie sú súčasťou zariadenia s viacerými rozhraniami, nemenuje ich pravidlo, výnimka, sledovanie ani zoznam Nezasahovať). Zariadenie, ktoré bolo
  videné iba raz (najviac minútu), odíde po 7 dňoch, aj keď má upozornenie o novom zariadení a nič iné (od 4.10.1;
  upozornenie ide s ním): také zariadenia zanechávajú vymyslené hardvérové adresy a predtým držali lokalitu plnú,
  kým ich upozornenia nedosiahli koniec uchovávania. Zariadenie s akýmkoľvek iným upozornením zostane. Takéto zariadenie sa vráti ako nové, ak ho DENIS znova uvidí. Lokality pod touto hranicou sa nikdy
  nedotkne.
* **Zmazanie lokality neodvolá token jej agenta.** Ak agent beží ďalej, jeho ďalšie hlásenie lokalitu znova zaregistruje;
  DENIS potom zapíše `agent.site_recreated` do auditného záznamu a logu a nové zariadenia lokality od prvého hlásenia drží na
  2 000 za minútu. Ak agent hlásiť nemá, odvolajte aj token.
* **Jedna konfigurácia agenta na dvoch počítačoch** (skopírovaný virtuálny stroj alebo obraz SD karty): master si všimne dva
  behy jedného id agenta, ktoré sa striedajú, zapíše „two collectors report as agent ...“ a opätovne poslanú dávku ktorého
  z nich stále rozpozná ako duplikát. Kópiu zaregistrujte ako vlastného agenta. Master tiež zapíše, keď má postupnosť hlásení
  agenta medzeru (dávky, ktoré agent zahodil); po 20 neúspešných pokusoch agent zahodí záznamy prevádzky dávky, ale
  zariadenia pošle znova. Na stránke Lokality dajte lokalite **časové pásmo**, aby pravidlá podľa hodiny dňa
  (`unusual_hours`) používali miestny čas lokality, nie mastera.
* Hlásenie sa pri príchode kontroluje na veľkosť (najviac 32 MB a pevný počet zariadení, okien prevádzky atď.); pozri
  [Bezpečnosť](security.md#čo-master-prijíma-od-agenta).
* **Prekrývajúce sa súkromné rozsahy.** Dve lokality môžu obe používať 10.0.0.0/24: zariadenie je `(lokalita, MAC)`, takže
  sa ich zariadenia nikdy nepomiešajú. Naviažte každý prepínač a každý vynucovací konektor na jeho lokalitu (Sieť →
  Sieťové prvky a Nastavenia → Politika reakcie ukazujú **Lokalitu**, keď sú dve a viac), aby DENIS nikdy nekonal so zariadením
  jednej lokality cez firewall druhej. Nenaviazané fungujú ďalej, ale sú označené „Nepriradené k lokalite“ a na blokovanie
  potrebujú zaškrtnuté varovanie. Pozri [Pojmy](concepts.md#čo-je-zariadenie-lokalita-vlan-mac).
* Nesmerujte druhý kolektor na sieť, ktorú master už sám zachytáva: každé zariadenie by bolo uvedené dvakrát
  ([Pojmy](concepts.md#viditeľnosť-čo-sa-dá-vidieť-odkiaľ)).

## MSP: uchovávanie kópie zákazníkových záloh

Ak prevádzkujete jednu inštaláciu DENIS na zákazníka a spravujete ich, môžete nechať inštaláciu každého zákazníka posielať
vlastné naplánované zálohy aj na váš master — takže máte stále včerajší zoznam zariadení (a všetko ostatné v databáze), ak
zákazníka zasiahne ransomvér, bez potreby akéhokoľvek prichádzajúceho prístupu do jeho siete.

Na vašom (MSP) masteri vydajte zákazníkovi token rovnako ako pre agenta — sám udeľuje len nahrávanie záloh, nič iné, pokiaľ
ich nenastavíte aj ako hlásiaceho agenta:

```bash
denis run --ingest-listen 0.0.0.0:8081   # if not already running for agents
denis agent-token issue --id customer-a --label "Customer A"
```

Na vlastnej inštalácii zákazníka:

```bash
DENIS_BACKUP_TOKEN=dat_… denis run --backup-upstream https://YOUR-MSP:8081
```

* Ich miestne naplánované zálohy (*Nastavenia → Dáta → Zálohy*) zostávajú nedotknuté. **Ako často sa najnovšia posiela aj
  vám**, je samostatný rozvrh, ktorý si zákazník nastavuje sám (*Nastavenia → Dáta → Plán záloh*, „Nahrávanie k vášmu
  MSP“): len ručne, každých 8/12/24 hodín alebo každých 7 dní — nezávisle od vlastného miestneho rozvrhu záloh, a ukazuje sa
  len po nastavení `--backup-upstream`. Sám nikdy nespustí novú zálohu; len pošle to, čo je práve najnovšie, keď príde čas.
* Kópia poslaná vám obsahuje len databázu (4.9.0): nikdy neobsahuje riadiace úložisko zákazníka (operátorov, ich hashe
  hesiel a druhé faktory, spojenia zákazníkov a podpisové kľúče), ktoré ich miestne zálohy nesú. Obnova vašej kópie vráti
  len ich databázu; operátorov si obnovia z vlastnej miestnej zálohy (pozri [Prevádzku](operations.md#zálohovanie-a-obnova)).
* Na vašej strane pristanú pod `backups/from-agents/customer-a/` vedľa záloh vlastnej databázy, pomenované rovnako, ale s
  vlastnou retenciou: **koľko nahraní daného zákazníka uchováte**, je vaše vlastné nastavenie (*Nastavenia → Dáta → Plán
záloh*, „Koľko záloh zákazníkov ponechať“, predvolene 10; samotné nahrania sú uvedené na karte *Zálohy*), nezávislé od `keep`
  zákazníka. Najnovšie nahratie každého dňa (UTC) sa ponechá ako prvé, pre toľko dní, koľko číslo dovolí, a iba zvyšné miesta idú
  na ďalšie nahratia tých dní (4.10.1). Takže veľa nahratí v jeden deň nikdy neodstráni jedinú zálohu staršieho dňa,
  kým je miesto pre obe. Pri predvolenej hodnote 10 a jednom nahratí denne máte desať dní; pri čísle 1 je
  len to najnovšie, preto ich nechajte aspoň niekoľko.
* Zákazník s nastaveným `--backup-upstream`, ale nedostupným MSP, len zapíše varovanie a ponechá si miestnu zálohu; nič v jeho
  vlastnej inštalácii nezávisí od toho, či ste dostupní.
* Je to nezávislé od toho, či ten zákazník zároveň hlási naživo ako agent (`denis agent`) — zálohy k vám môžu tiecť, aj keď
  jeho master inak beží úplne samostatne.
* **Nie pre zákazníka na PostgreSQL.** Prijímate iba zálohy SQLite. Inštalácia na PostgreSQL spustená s
  `--backup-upstream` to povie vo svojom logu pri štarte a na stránke Stav a nič nepošle (4.10.1; skoršie verzie
  to skúšali a MSP každé nahratie odmietol). Jej server PostgreSQL potrebuje vlastnú zálohu na iné miesto.
* Adresa musí začínať `https://` (4.10.1) alebo byť týmto počítačom. Keď váš master podáva certifikát vlastnej
  miestnej autority, dajte zákazníkovi jej `ca.pem` a pridajte `--backup-upstream-ca <file>`; potom sa pri nahrávaní dôveruje
  iba tejto autorite. S obyčajnou adresou `http://` sa DENIS spustí, nepošle žiadnu zálohu a povie to vo svojom logu a na stránke
  Stav; `--backup-upstream-allow-plain-http` ju prijme, keď ju nesie VPN alebo tunel, ktorému dôverujete. Presmerovanie sa
  nenasleduje.

## MSP: živé zariadenia a upozornenia z vlastného mastera zákazníka

Okrem záloh môže vlastný master zákazníka (nielen odľahčený agent) posielať vám na master aj svoje zariadenia a už ohodnotené
upozornenia, naživo — takže sa objaví vo vašom **zobrazení MSP** (Nastavenia → zobrazenie MSP) popri každom inom zákazníkovi,
pričom každý je oddelený [prístupom k lokalitám](tour.md#msp-pohľad-voliteľné).

```bash
denis run --ingest-listen 0.0.0.0:8081   # on your (the MSP's) master, if not already running
denis agent-token issue --id customer-a --label "Customer A"
```

Na vlastnom masteri zákazníka:

```bash
DENIS_REPORT_TOKEN=dat_… denis run --report-to https://YOUR-MSP:8081
```

**Od 4.10.0 zákazník, ktorého spravujete, nič z toho nepotrebuje.** Keď sa zákazník spáruje pozvánkou (pozri
[Správu MSP](msp-management.md#stav-zrkadla)), párovanie zapne zrkadlo: master zákazníka posiela tie isté zariadenia a
upozornenia na adresu spojenia s tokenom, ktorý párovanie uložilo (druh `msp_relay`, pod relay id zákazníka, takže ho
váš počet licencií rozpozná). Žiadny token na ručné vydanie, žiadny súbor prostredia, žiadne `--report-to` a žiadny reštart.
`--report-to` zostáva pre zákazníka, ktorý zrkadlí bez správy, a pre existujúce nastavenia funguje ako predtým; keď sú oboje,
použije sa namiesto spojenia. Všetko nasledujúce platí pre oboje.

**Navrhnuté s ohľadom na šírku pásma** — postavené presne tak, aby veľký zákazník nikdy neznamenal veľký, stály tok
prevádzky:

* **Zariadenia sa posielajú, len keď sa naozaj zmenili** (porovnávajú sa podľa obsahu, bez nestálych polí ako „naposledy
  videné“), nie celý register v každom cykle — zákazník s 1 000 zariadeniami, ktoré sa práve nemenia, väčšinu cyklov
  neposiela takmer nič. Úplná resynchronizácia prebehne aj tak každých 6 hodín, takže sa nič potichu nerozíde.
* **Cyklus, v ktorom sa žiadne zariadenie nezmenilo, register nečíta** (4.7.0). Databáza zákazníka uchováva revíziu svojho
  registra zariadení (schéma V75), ktorá sa zmení vždy, keď sa zariadenie alebo jeho údaje pridajú, zmenia alebo odstránia.
  Kým je tá, ktorú relay videl v poslednom cykle, relay zariadenia vôbec nenačíta ani neporovná; nové upozornenia stále
  posiela. Šetrí to prácu na masteri zákazníka, nie prevádzku: posiela sa to isté. Aj zariadenie, ktoré je znova videné, sa
  počíta ako zmena (časy „naposledy videné“ jeho adries sú súčasťou posielaného), takže v rušnej sieti väčšina cyklov
  register stále číta; úspora je najväčšia v tichých sieťach a v tichých časoch.
* **Váš master si všimne, keď jeho kópia už nesleduje zákazníkovu** (4.7.0). Každá dávka zariadení nesie revíziu, ktorá
  nadväzuje na predchádzajúcu; váš master si pre každého zákazníka pamätá poslednú. Keď dávka nenadväzuje (váš master bol
  obnovený zo zálohy, alebo na tej istej adrese odpovedá iný master), váš master dávku aj tak prevezme a požiada o celý
  register a master zákazníka ho pošle v ďalšom cykle namiesto čakania na šesťhodinovú resynchronizáciu. Upozornenia medzi to
  nepatria: majú vlastný kurzor, takže upozornenia, o ktoré váš master prišiel pri obnove, sa znova neposielajú. Obe strany
  rozumejú staršej podobe: master zákazníka pred 4.7.0 revíziu neposiela a prijíma sa ako predtým, a váš master pred 4.7.0
  nikdy nežiada, takže master zákazníka drží šesťhodinovú resynchronizáciu.
* **Upozornenia sa posielajú len za kurzorom** (tie, ktoré ste ešte nedostali) — už zo svojej povahy malý počet, nech má
  zákazník koľko chce zariadení.
* **Zvýšené upozornenie aktualizuje vašu kópiu (4.9.0).** Keď master zákazníka zvýši závažnosť upozornenia, ktoré už poslal
  (pravidlo tunela, pozri [pravidlá detekcie](detection-rules.md)), pošle jeden aktualizačný záznam v doplnkovom poli
  `raised` v tele (upozornenie, aké je teraz: ten istý druh, zariadenie a čas, nová závažnosť a skóre, dôvody s pridaným
  riadkom a `raw_details.raised`). Váš master zvýši vlastnú kópiu toho upozornenia na mieste, pri tých istých pravidlách
  ako zákazníkov (len kým je na vašej strane otvorené, raz, nikdy nie smerom dole) a so záznamom *zvýšené* v histórii,
  takže vaše kanály a exporty sa to dozvedia, ako opisuje [upozorňovanie](alerting.md). Nikdy preň neuloží druhé
  upozornenie; keď váš master kópiu nemá (zariadenie ešte nebolo uložené), uloží upozornenie, aké je teraz. Zvýšenie
  zapísané, kým bolo spojenie vypnuté, sa neskôr neposiela, ako upozornenia z toho času. Obe strany rozumejú staršej
  podobe: master zákazníka pred 4.9.0 pole `raised` neposiela a váš master pred 4.9.0 ho ignoruje, takže jeho kópia si
  ponechá prvú závažnosť (overené testmi v rámci procesu proti simulovanému MSP na loopbacku).
* **Zistenia a súlad sa vôbec neposielajú.** Keď je register zákazníka zrkadlený, váš master ich vypočíta sám rovnako ako
  pre vaše vlastné lokálne zariadenia — ich posielanie osobitne by bola len nadbytočná prevádzka.
* Predvolený cyklus je **60 sekúnd**, zámerne nie taký častý ako obnovovanie konzoly na obrazovke (to nikdy neopustí spojenie
  prehliadač – miestny master). Ak ho chcete ešte menej častý, zmeňte ho cez `--report-to-interval`.
* **`--report-to` musí byť `https://`.** Obyčajná adresa `http://` sa odmietne, pokiaľ nie je tento počítač alebo nezadáte aj
  `--report-to-allow-plain-http` (pre VPN alebo tunel, ktorému dôverujete); `--report-to-ca` dôveruje certifikačnej autorite
  vášho MSP. Odmietnutá adresa sa zapíše do logu a relay zostane vypnutý; DENIS zákazníka sa aj tak normálne spustí.
* **Keď je master zákazníka spárovaný aj pre správu MSP, `--report-to` musí uvádzať tú istú adresu ako kód spojenia
  (4.7.0).** Relay posiela len MSP, s ktorým je spojenie spárované, a porovnáva schému, hostiteľa a port, ako sú napísané:
  názov hostiteľa a jeho IP adresa, interný a verejný názov, alebo iný presmerovaný port sú rôzne adresy. Master, ktorý
  posielal na `https://10.8.0.1:9000` cez VPN, hoci jeho kód spojenia hovorí `https://msp.example:9000`, po aktualizácii na
  4.7.0 posielať prestane. Jeho log raz povie
  `MSP relay stopped (other_msp): --report-to names https://10.8.0.1:9000, but this master is paired with the MSP at
  https://msp.example:9000 (the address in its link code)`, konzola zákazníka na stránke MSP hovorí *Neposiela* s oboma
  adresami a `GET /api/msp-link` dáva `relay_held: "other_msp"` a `relay_addresses` (len schéma, hostiteľ a port, nikdy meno
  používateľa, cesta ani token). Na vašej strane sa lokalita zákazníka prestane meniť. Oprava: reštartujte master zákazníka
  s `--report-to` nastaveným na adresu, ktorú log uvádza pre spárovaného MSP (ak tá adresa od zákazníka nie je dosiahnuteľná,
  sprístupnite ju, napríklad prekladom mien vo VPN; alebo vytvorte nový kód spojenia s `--url` nastavenou na adresu, ktorú
  zákazník dosiahne, a spárujte znova). Upozornenia vyvolané medzitým sa uchovajú a pošlú, keď sa adresy zhodnú. Pozri
  [Správu MSP](msp-management.md).
* **Každý stroj zákazníka je na vašom masteri vlastná lokalita.** Master zákazníka, ktorý posiela niekoľko vlastných
  agentov, sa objaví ako jedna podlokalita na agenta (najviac 256 na zákazníka). Obmedzenia prístupu, ktoré nastavíte na
  lokalite zákazníka, sa kopírujú na jej podlokality a len sa sprísňujú, nikdy nerozširujú a neskoršia synchronizácia ich
  nezmaže. Zariadenia, ktoré zákazník poslal pred 4.0.2, sa prevezmú do novej podlokality, nepočítajú sa dvakrát. Čo váš
  master prijíma od relay, pozri v [Bezpečnosti](security.md#čo-master-prijíma-od-agenta).
* Toto **nenahrádza** vyššie uvedené `--backup-upstream` — ak chcete živý prehľad *aj* záložnú kópiu, spustite oboje; sú
  nezávislé a jedno nevyžaduje druhé.

## MSP: vzdialená správa vlastného mastera zákazníka

Relay vyššie len zrkadlí. So [správou MSP](msp-management.md) môžu vaši technici aj **otvoriť konzolu zákazníka zo svojej a
pracovať v nej**, na úrovni, ktorú zákazník dovolí. Zhrnutie toho, čo musíte zabezpečiť; na odkazovanej stránke sú kroky a
limity.

* **Na vašom masteri**: `--ingest-listen` dosiahnuteľný zákazníkmi cez HTTPS (vytáčajú sa naň, u zákazníka nič nenačúva),
  `--public-url` pre vlastnú konzolu a jeden operátor na technika s druhým faktorom (autentifikačná aplikácia, alebo passkey s
  `--public-url`).
* **Portálová doména**, oddelená od domény vašej konzoly, pre konzoly zákazníkov: jedna adresa na zákazníka
  (`acme.portal.example`). Potrebné: **wildcard certifikát** pre `*.portal.example`, ktorý listener (alebo reverzný proxy pred
  ním) predkladá, **wildcard DNS záznam** a `denis msp portal --domain portal.example` (alebo stránka operátora). DENIS
  certifikáty nežiada. Pri reverznom proxy preposielajte pôvodnú hlavičku `Host`. S vlastným listenerom DENIS použite
  `--tls-cert`/`--tls-key` (alebo nahratie v konzole) s certifikátom, ktorého mená obsahujú adresu konzoly aj
  `*.portal.example`; vygenerovaná lokálna CA ručí len za vlastné mená konzoly. Podávanie zákazníkov na vlastnej doméne
  konzoly je možné po výslovnom potvrdení a je menej bezpečné: pozri stránku.
* **Na masteri zákazníka**: nič okrem verzie 4.1, odchádzajúceho spojenia HTTPS na vašu príjmovú adresu a administrátora, ktorý
  ho spáruje (Nastavenia, MSP, alebo `denis msp-link connect`). `--no-msp-management` funkciu pre proces vypne. Zákazník so
  súkromnou CA dá masteru CA cez `--report-to-ca`.
* **Vysoká dostupnosť**: pripája sa (strana zákazníka) alebo podáva kanál (strana MSP) len aktívny uzol dvojice.

```bash
denis msp portal --domain portal.example
denis msp customer add acme --name "Acme" --host acme.portal.example --url https://msp.example:8081
denis operator grant alex default editor && denis msp customer grant alex acme editor
```

## Jedno alebo viac zrkadlových rozhraní pre prehľad tokov celej siete

`--flows` vidí len prevádzku, ktorá prechádza rozhraním, na ktorom DENIS počúva (pozri
[Pojmy](concepts.md#viditeľnosť-čo-sa-dá-vidieť-odkiaľ)). Zvyčajne to znamená samostatnú inštanciu `denis` na samotnom
routeri alebo na zrkadlovom porte/SPAN. `--mirror-iface` umožní to isté jednej inštancii, na jednom počítači, popri jej
obvyklom objavovaní:

```bash
denis run --iface eth0 --mirror-iface eth1
```

* `--iface` (hore `eth0`) sa nemení: ARP sweepy, skeny portov, všetko, čo robí objavovanie. Je vždy práve jedno — odtiaľ
  pochádza „podsieť“.
* `--mirror-iface` (hore `eth1`) je len na zachytávanie — nikdy sa nepreveruje, nepoužíva na objavovanie a nepotrebuje vlastnú
  IPv4 adresu (cieľový port zrkadla/SPAN ju zvyčajne nemá; preto ho `denis interfaces` uvádza osobitne). Dekóduje sa do tej
  istej evidencie tokov ako `--iface`, priraďuje sa k už známym zariadeniam podľa MAC; prevádzka zariadenia, ktoré DENIS
  ešte neobjavil, sa zahadzuje, kým ho objavovanie (na `--iface`) nenájde. Zapína `--flows`.
* **Opakovateľné**: `--mirror-iface` zadajte viackrát pre viac zrkadlových rozhraní — povedzme jedno na VLAN, každé na
  vlastnom zrkadlovom porte/SPAN switcha vedenom do vlastnej sieťovej karty toho istého servera. Všetky idú do tej istej
  evidencie tokov a toho istého registra zariadení; netreba samostatný proces agenta len preto, aby jeden stroj videl viac
  VLAN. (Čo to **nerobí**, je nezávislé objavovanie na VLAN — na to stále treba `denis agent`, jeden na sieť, ak každá VLAN
  potrebuje vlastný ARP sweep a podsieť známych zariadení.)
* **`--mirror-subnet <CIDR>`** (opakovateľné) povie DENIS o podsieti, ktorú sám nevidí. Zrkadlo na *tej istej* podsieti/VLAN
  ako `--iface` nepotrebuje nič navyše — ten rozsah už je známy. Ale zrkadlo nesúce **inú** VLAN (obvyklý dôvod ho pridať)
  zvyčajne nemá vlastnú IPv4 adresu, z ktorej by sa rozsah zistil, a bez toho DENIS nevie prevádzku tej VLAN odlíšiť od
  „náhodného internetového šumu“: ani prevádzka medzi zariadeniami na nej, ani jej prevádzka do internetu sa nerozpozná ako
  patriaca miestnemu zariadeniu, takže evidencia tokov ani dekódovanie priemyselných protokolov preň nič nevytvoria —
  potichu, bez chyby. Ak zrkadlové rozhranie *má* vlastnú adresu, jej podsieť sa pridá automaticky; `--mirror-subnet` treba
  len, keď ju nemá. DENIS pri štarte zapíše varovanie, keď zrkadlové rozhranie nemá ani jedno.

```bash
denis run --iface eth0 --mirror-iface eth1 --mirror-subnet 10.20.0.0/24
```

Typické zapojenie: uplink switcha k routeru/firewallu sa zrkadlí na voľný port switcha, vedený do druhej sieťovej karty (alebo
USB-ethernetového adaptéra) toho istého servera, na ktorom už DENIS beží.

**DENIS sa nezastaví kvôli sieťovej karte.** Zrkadlový port bez linky, kým switch bootuje, odpojený USB adaptér, preklep v
`--mirror-iface` alebo chýbajúce oprávnenie na zachytávanie (`CAP_NET_RAW`) nikdy nezabránia štartu DENIS: konzola, databáza,
upozornenia aj každé iné rozhranie fungujú ďalej a DENIS skúša rozhranie sám (každých pár sekúnd, o niečo dlhšie, keď stále
zlyháva; každých päť minút pri chýbajúcom oprávnení). Každé rozhranie má na stránke Stav vlastný stav: *zachytáva*, *bez
prevádzky* (tiché zrkadlo nie je pokazené), *bez linky*, *chýba*, *chyba zachytávania* alebo *vypnuté*, s počítadlami,
posledným paketom a poslednou chybou a tlačidlom **Skontrolovať znova**. Kým hlavné rozhranie nie je pripravené, sieťové
sweepy a skeny portov naň čakajú, rovnako aj kontrola „zariadenie stíchlo“ (odpojené zrkadlo ju nepozastaví). Zachytávacie
vlákno, ktoré čaká, lebo strana databázy zaostáva, sa nehlási ako pokazené. Súčty zachytávania na stránke Stav (aj
`denis_capture_dropped_packets`) počítajú od štartu vrátane medzitým odstránených rozhraní. Keď rozhranie nefunguje dlhšie
než jeho odklad (60 sekúnd pre hlavné, 120 sekúnd pre zrkadlo, nastaviteľné od 30 sekúnd po 60 minút v Nastavenia →
Zachytávanie), pošle sa jedna notifikácia a jedna, keď zase funguje.

**Nastavenia → Zachytávanie → Sieťové rozhranie** vyberá rozhranie na objavovanie (uplatní sa po reštarte). Nemôže to byť
niektoré zo zrkadlových rozhraní a DENIS si zrkadlové rozhranie nikdy nevyberie sám, keď hlavné vyberá automaticky. Jeho
uloženie zrkadlové rozhrania nikdy nemení. V časti **Zachytávacie rozhrania** administrátor zrkadlové rozhrania pridáva, vypína,
zapína a odstraňuje; platí to hneď, bez reštartu, a vlastná podsieť zrkadla s adresou nasleduje hneď. Prvá zmena tam zoznam
uloží a od tej chvíle uložený zoznam nahrádza `--mirror-iface` (rozhranie tam odstránené sa zo štartovacieho príkazu služby
nevráti). Hlavné rozhranie sa tam odstrániť nedá. Rozhranie, ktorého zachytávanie sa pri odstránení nezastavilo, sa nedá
znova pridať, kým to zachytávanie neskončí.

**Nastavenia → Zachytávanie → Sledované siete** uvádza každú podsieť, ktorú DENIS považuje za vašu: vlastné podsiete
rozhraní (nedajú sa odstrániť), hodnoty `--mirror-subnet` („command line“) a tie pridané tam. Pridanie či odstránenie potrebuje
heslo administrátora, platí hneď a audituje sa. Hodnota `--mirror-subnet` odstránená tam zostane vypnutá, hoci ju štartovací
príkaz stále uvádza, a dá sa znova zapnúť (aj hodnota z príkazového riadka, ktorú by po napísaní tam neprijali). Monitorovaná
sieť sa nikdy neprehľadáva sweepom (sweepy, pingy a skeny portov dosiahnu len hostiteľov vo vlastnej podsieti hlavného
rozhrania a pri IPv6 jeho vlastné prefixy; výnimkou je jedno známe zariadenie skenované znova na požiadanie, ak to prepínače
preverovania jeho siete dovoľujú), nikdy nerozširuje, čoho sa smie dotknúť vynucovacia akcia, a nikdy sa neučí z prevádzky:
riadky „videné, ale nemonitorované“ sú len pomôcky. Rozsahy, ktoré len zastupujú iné adresy (IPv4-mapped, NAT64, discard-only,
site-local IPv6), a IPv4 rozsahy pokrývajúce 169.254.0.0/16 sa odmietajú. V časti Pokročilé sa dá IPv4 sieť priradiť
záznamovému rozhraniu, ktoré ju vidí; nároky na jej adresy videné na inom rozhraní sa potom neprijímajú. Sieť, ktorá je
vlastnou podsieťou iného záznamového rozhrania alebo ju pokrýva, sa priradiť nedá (to rozhranie by už neprijímalo nároky z
vlastnej siete).

**Potrebujem druhý kábel na každom segmente za routerom?** Na pasívny prehľad nie: zrkadlo VLAN alebo segmentu (a podsieť
toho segmentu v Monitorovaných sieťach) stačí, aby ste videli jeho zariadenia a prevádzku. Aktívne objavovanie (ARP sweepy,
skeny portov) beží len na vlastnej podsieti hlavného rozhrania, takže smerovaný segment sa vidí len cez zrkadlo; jeho aktívne
skenovanie potrebuje rozhranie (alebo agenta) v tej podsieti.

Zrkadlo doručené po sieti (RSPAN VLAN, ERSPAN, AWS alebo Azure VXLAN) opisuje [Tunelové zrkadlenie](tunnel-mirroring.md).

**Nikdy nezrkadlite tú istú prevádzku na dve rozhrania.** Počty tokov rozhraní sa sčítavajú, takže prekrývajúce sa zrkadlá
počítajú každý bajt dvakrát. Stav varuje, keď dva zdroje vyzerajú zhodne; pozri
[Neprekrývajte zrkadlá](tunnel-mirroring.md#neprekrývajte-zrkadlá). Kde sa tomu nedá vyhnúť, pozri zlučovanie kópií
naprieč rozhraniami v [Duplicitných paketoch zo zrkadla](#duplicitné-pakety-zo-zrkadla). Aby bola vidieť VLAN zrkadleného
rámca (zapisuje sa pri zariadení ako doklad a používa na anotovanie konfliktov adries naprieč VLAN), záznamové rozhranie musí
dostať v rámci značku 802.1Q: na linuxovej sieťovej karte, ktorá ju odstraňuje, `ethtool -K <iface> rxvlan off`.

### Receive offload (GRO/LRO) na záznamovom rozhraní

Väčšina sieťových kariet a ovládačov zlučuje po sebe idúce pakety TCP jedného spojenia do jedného veľkého rámca skôr, než ich
uvidí operačný systém (GRO, generic receive offload, v jadre; LRO, large receive offload, na karte). Serveru to šetrí prácu, ale
senzor potom zachytáva rámce až do 64 KB, ktoré na drôte nikdy neboli: skutočné hranice paketov sú preč a priemyselné
dekodéry, ktoré čítajú správy paket po pakete, môžu príkazy prehliadnuť alebo zle prečítať. Vypnite oboje na každom
záznamovom rozhraní (hlavnom aj každom zrkadle):

```bash
sudo ethtool -K <iface> gro off lro off
ethtool -k <iface> | grep -E 'generic-receive-offload|large-receive-offload'   # both "off"
```

Nastavenie sa stratí pri reboote. Udržte ho sieťovou konfiguráciou vašej distribúcie, napríklad riadkom
`post-up /usr/sbin/ethtool -K <iface> gro off lro off` pod rozhraním v `/etc/network/interfaces`, nastavením `ethtool` v
NetworkManageri (`nmcli connection modify <name> ethtool.feature-gro off ethtool.feature-lro off`), alebo malým systemd
unitom, ktorý príkaz spustí po naštartovaní rozhrania. Aj snap length zachytávania nechajte predvolenú.

DENIS si zlúčené rámce všimne sám: rámec dlhší, než sieť rozhrania vie preniesť (jeho MTU plus hlavička Ethernet, dve značky
VLAN a kontrolný súčet), na rozhraní so štandardným MTU (1 500 alebo menej) sa počíta na rozhranie
(`denis_capture_oversize_frames_total{iface}` na `/metrics`, „larger than the network carries“ na stránke Stav) a stránka Stav
varuje, kým takéto rámce prichádzajú. Vlastné odchádzajúce rámce DENIS sa nepočítajú (segmentation offload ich robí zdanlivo
veľkými skôr, než ich karta rozdelí). Na rozhraní s jumbo rámcami, alebo keď sa MTU nedá prečítať, sa takáto kontrola nerobí.
Tie isté počítadlá ukazujú rámce, ktoré zachytávanie skrátilo, a rámce IPv4, ARP alebo IPv6, ktorých hlavičku nebolo možné
prečítať.

### Duplicitné pakety zo zrkadla

SPAN relácia, ktorá zrkadlí oba smery dvoch portov, ktoré spolu komunikujú, podá DENIS každý paket medzi nimi dvakrát, o
pár mikrosekúnd neskôr. Predvolene DENIS tieto kópie na každom záznamovom rozhraní **počíta** (Nastavenia > Zachytávanie >
Duplicitné pakety) a žiadne neodstraňuje; Stav varuje, keď je viac než 5 % paketov rozhrania kópiami, a sekcia Viditeľnosť
ukazuje podiel na zdroj. Opravte to na switchi, kde sa dá: zrkadlite jeden smer na port, alebo VLAN namiesto jej portov.

Kde switch zmeniť nemožno, administrátor môže pre to rozhranie nastaviť **Odstraňovať kópie** v Nastavenia > Zachytávanie >
Odstraňovanie duplicít pre rozhranie. Nikdy to nie je predvolené, nastavuje sa na rozhranie a uloženie žiada potvrdenie,
pretože odstránenú kópiu nič neanalyzuje. S tým zachytávacie vlákno zahodí druhú kópiu paketu videnú v rámci okna (predvolene
2 ms) ešte pred jej parsovaním:

* Kópia je ten istý IP paket (adresy, porty, sekvenčné čísla, prvých 64 bajtov obsahu); TTL, DSCP a VLAN sa môžu líšiť.
  Skutočná retransmisia zvyčajne príde o stovky milisekúnd neskôr. Pakety, ktorých bajty nedokážu, že sú kópiami, sa počítajú,
  ale nikdy neodstraňujú: každý paket IPv6 (IPv6 nemá ID paketu, takže rýchla retransmisia alebo opakovaný datagram vyzerajú
  rovnako), pakety IPv4 s ID 0, datagramy UDP bez kontrolného súčtu s viac než 64 bajtmi, segmenty TCP bez obsahu (duplicitné potvrdenia) a IP fragmenty. V praxi sa odstraňovanie týka
  paketov IPv4.
* Priemyselné správy (GOOSE, Sampled Values, PROFINET, TCP a UDP na priemyselnom porte) sa nikdy neodstraňujú: odstraňovaním
  duplicít sa nestratí žiadny priemyselný príkaz. Počítajú sa osobitne.
* Kópia, ktorá prišla po inom spojení (iné ethernetové adresy alebo iná VLAN, ako na oboch stranách routera), sa počíta, ale
  ponecháva: nesie doklad o zariadení na tej strane na vrstve 2.
* Nastavte rozhranie na **Vypnuté**, aby bolo úplne vynechané („do not dedup“).

**Poistný ventil.** Ak by sa odstránilo viac než 60 % paketov, na ktoré sa rozhranie v jednej kontrole pozrelo (aspoň 2 000
paketov, kontrola každých 5 sekúnd) ako kópie (zdvojený prúd je 50 %, takže viac ukazuje na slučku zrkadiel alebo na pakety,
ktoré len vyzerajú rovnako), alebo jeho tabuľka musí vzdať viac než 10 % paketov, kým ešte mohli mať kópie, DENIS to rozhranie
hneď prepne späť na samotné počítanie, uloží to, zapíše `capture.dedup.auto_off` do auditného záznamu a varuje v Stave, kým
administrátor režim rozhrania nenastaví znova.

**Dve rozhrania s tou istou prevádzkou.** So zapnutým **Zlúčiť kópie naprieč rozhraniami zachytávania** rozhranie vyhľadáva paket
aj v tabuľkách rozhraní zaradených nad ním: najprv to s označením „uprednostniť kópiu z tohto rozhrania“, potom hlavné, potom
podľa mena (najviac štyri). Rozhranie nastavené na odstraňovanie kópií zahodí paket, ktorý v okne už doručilo vyššie
zaradené rozhranie; rozhranie, ktoré len počíta, ho započíta. Najvyššie zaradené rozhranie paket kvôli inému nikdy nezahodí,
takže sa nikdy nezahodí na oboch. Keď vlákno vyššie zaradeného rozhrania k svojej kópii ešte nedošlo, prejdú obe kópie:
zlučovanie môže kópiu minúť, paket nikdy nestratí. Funguje to len v rámci jedného procesu DENIS; kópie medzi agentom vzdialenej
lokality a masterom sa nezlučujú a odhad prekrytia (`W_SOURCE_OVERLAP`) ich naďalej hlási.

**Cena a pamäť.** Každé počítajúce rozhranie drží pevnú tabuľku 65 536 paketov (1 MiB, pridelená raz), takže 17 rozhraní drží
17 MiB; je to pamäť zachytávania, oddelená od limitu pravidiel detekcie. Merané cez
`cargo run --release --example capture_dedup_bench` na notebooku s Apple radu M: asi 49 ns na rámec pre celú cestu v `observe`
aj v `on`, so zlučovaním aj bez (parser stojí asi 64 ns na rámec IMIX), čo je pod 2 % jedného jadra pri 1 Gbit/s IMIX (350 000
paketov za sekundu).

`/metrics` má `denis_capture_duplicates_total{source}`, `denis_capture_dedup_removed_total{source}`,
`denis_capture_dedup_merged_total{source}` a `denis_capture_dedup_merged_pair_total{source,kept}`.

### Zachytávací buffer na rušnom zrkadle

Operačný systém drží zachytené pakety v buffri, kým ich DENIS neprečíta. Keď sa DENIS na chvíľu zastaví (rušný disk, dávka
nových zariadení) a buffer sa zaplní, jadro pakety zahadzuje: objavia sa ako
`denis_capture_dropped_packets_by_iface{iface}` na `/metrics` a ako zahodené pakety na stránke Stav. Predvolený systémový
buffer (asi 2 MiB na Linuxe, na macOS menej) pojme len pár milisekúnd rušného 1 Gbit/s zrkadla, preto DENIS každé zrkadlové
rozhranie otvára s 32 MiB buffrom. Hlavné rozhranie si nechá predvolený systémový.

Mení to `--capture-buffer-mib` (alebo `DENIS_CAPTURE_BUFFER_MIB`), v MiB od 0 (predvolený systémový) po 1024:

```bash
denis run --iface eth0 --mirror-iface eth1 --capture-buffer-mib eth1=128   # one interface
denis run --iface eth0 --mirror-iface eth1 --capture-buffer-mib 64          # every capture interface
DENIS_CAPTURE_BUFFER_MIB=eth1=128,eth2=64 denis run ...                     # several, in the environment
```

Hodnota pre menované rozhranie má prednosť pred hodnotou bez mena; platí posledná zadaná. Buffer zaberá toľko pamäte na
rozhranie. Ak systém veľkosť odmietne (limit pamäte), rozhranie sa otvorí s predvolenou systémovou a DENIS zapíše varovanie. Na
macOS systém buffer obmedzuje sám (`sysctl debug.bpf_maxbufsize`).

`--capture-batch-ms` je predvolene vypnutý. S ním zrkadlové rozhrania opustia okamžitý režim a systém odovzdáva pakety v
dávkach, najneskôr po toľkých milisekundách (10 až 250). Pri vysokej rýchlosti paketov to znamená menej prebudení; pri plnej
linkovej rýchlosti to zatiaľ nebolo zmerané, preto nechajte predvolené, pokiaľ vaše vlastné meranie neukáže menej zahodených
paketov. S kruhom AF_PACKET (predvolené na Linuxe, ďalšia sekcia) namiesto toho nastavuje čas, po ktorom sa odovzdá čiastočne
zaplnený blok.

### Zachytávací backend: kruh AF_PACKET na Linuxe

Od 4.8.0 DENIS na Linuxe predvolene číta každé záznamové rozhranie cez vlastný **kruh AF_PACKET** (TPACKET_V3): jadro vkladá
pakety do pamäte, ktorú s ním DENIS zdieľa, v blokoch po 256 KiB, a DENIS číta celý blok naraz namiesto pýtania sa na každý
paket. Je rýchlejší než libpcap (merané na virtuálnych rozhraniach, pozri nižšie; na skutočnom adaptéri pri veľmi nízkej
prevádzke sa rozdiel v rýchlosti neukázal) a je základom pre čítanie jedného rušného rozhrania viacerými workermi v neskoršom
vydaní. libpcap zostáva: na macOS a Windows vždy a na Linuxe vždy, keď sa kruh neotvorí (rozhranie, ktoré nie je ethernet,
jadro staršie než 3.19, kontajner, ktorý ho odmietne) alebo za behu trikrát za desať minút zlyhá (rozhranie, ktoré je vypnuté alebo odobraté,
sa nepočíta a všetky workery jedného rozhrania, ktoré zlyhajú spolu, sa počítajú raz); DENIS potom raz na
rozhranie zapíše varovanie a používa preň libpcap do ďalšieho štartu.

**Čo je rovnaké** (zdokumentované: `pcap-linux.c` z libpcap 1.10, prečítané na tento účel; overené tam, kde je uvedený test):

* filter v jadre: ten istý výraz, skompilovaný libpcapom, s každým prijatím obmedzeným na snap length 1 600 bajtov
  (zdokumentované); rámce sa režú na 1 600 bajtov a počítajú ako skrátené ako s libpcap (overené:
  `a_frame_is_cut_at_the_snap_length_as_libpcap_cuts_it`);
* značka VLAN, ktorú jadro vyberie z rámca, sa vráti tak, ako ju vracia libpcap, takže výsledky VLAN sú rovnaké (overené na
  syntetických blokoch: `the_afpacket_ring_reader_gives_the_same_result`, referenčný záznam s rámcami s VLAN značkou a
  priemyselnými rámcami vrstvy 2 dáva rovnaké zariadenia, toky, priemyselné operácie a upozornenia; overené na dvojici veth a
  na loopbacku, kde kruh a libpcap čítajú tie isté bajty: `tests/afpacket_loopback.rs` a laboratórny beh v
  `dev/evidence-4-8-0-A5-afpacket.md`);
* čas zachytenia každého paketu (pečiatka jadra, ten istý zdroj ako pri libpcap) a tri počítadlá: prijaté, zahodené (kruh bol
  plný, ako ho počíta `PACKET_STATISTICS`, plus každý rámec bloku, ktorý DENIS nevedel prečítať) a zahodené rozhraním
  (`rx_missed_errors` a `rx_fifo_errors` z `/sys/class/net/<interface>/statistics`, ako ich počíta libpcap 1.10; zdokumentované).
  Nárast počtu zahodených sa zaznamená ako medzera `capture_loss`, ako pri libpcap (overené na dvojici veth so zadržaným
  konzumentom).

**Čo je iné** (čo libpcap robí a kruh nie, alebo robí inak):

* **Oneskorenie doručenia.** libpcap v okamžitom režime (hlavné rozhranie) odovzdáva každý paket hneď. Kruh odovzdá čiastočne
  zaplnený blok najneskôr po 20 ms na hlavnom rozhraní a 100 ms na zrkadlovom (plný blok hneď). Detekcia pracuje v
  10-sekundových oknách, takže to nič z nájdeného nemení (najlepší odhad); na tichej linke ide o oneskorenie nanajvýš toľko,
  kým sa paket prečíta.
* **`--capture-batch-ms`** nastavuje časový limit čítania libpcap pre zrkadlové rozhrania; s kruhom namiesto toho nastavuje čas
  odovzdania čiastočne zaplneného bloku (10 až 250 ms).
* **Veľkosť kruhu.** `--capture-buffer-mib` nastavuje veľkosť kruhu; bez nej má kruh 4 MiB na hlavnom rozhraní (libpcap:
  predvolená systémová, asi 2 MiB) a 32 MiB na zrkadlovom (rovnako ako libpcap).
* **Kľúčové slovo `vlan` vo filtri jadra.** libpcap kompiluje filter pre živé rozhranie a potom vie testovať značku VLAN, ktorú
  jadro vybralo z rámca; filter kruhu sa kompiluje bez toho (zdokumentované). S jednou značkou oba prijímajú označený rámec podľa
  vnútorného typu. S dvoma značkami (QinQ) sa klauzuly pre označené rámce môžu líšiť; dodatočné klauzuly, ktoré DENIS pridáva
  pre rámce, ktoré ešte nesú značku, to pokrývajú len so zapnutou evidenciou tokov (najlepší odhad: v praxi rovnaké; na
  trunku neoverené).
* **Loopback.** Paketový socket vidí na `lo` každý paket dvakrát (odchádzajúci a prichádzajúci); kruh odchádzajúcu kópiu
  vynecháva cez `PACKET_IGNORE_OUTGOING`, ako libpcap (overené na loopbacku). Jadro staršie než 4.20 to nevie a vtedy sa `lo`
  otvorí cez libpcap.
* **Jadrá staršie než 3.19** dostanú libpcap (ich TPACKET_V3 malo chybu, ktorú libpcap obchádza; najlepší odhad z vlastnej
  kontroly libpcapu).
* **Len Linux.** Na macOS a Windows kruh nie je; voľba sa tam neponúka.

**Ako sme si istí skutočným vybavením.** Stručne: overené na virtuálnych rozhraniach a na jednom USB adaptéri na zrkadlovom
porte pri nízkej rýchlosti (asi 70 až 380 rámcov za sekundu); zatiaľ neoverené pod záťažou, na VLAN trunku ani pri 10 Gbit/s.
Podrobne: overené na dvojici virtuálnych rozhraní (veth) v linuxovom VM (jadro 6.8, aarch64) a na loopbacku: rovnaké rámce ako
libpcap, počítadlá, medzera `capture_loss` a vyššia rýchlosť bez straty než libpcap (zaznamenané v
`dev/evidence-4-8-0-A5-afpacket.md`; údaj pre virtuálne rozhrania, nie pre kartu). **Overené na jednej skutočnej sieťovej
karte:** USB adaptér (ovládač `cdc_ncm`) na zrkadlovom porte x86_64 servera (jadro 6.8), čítaný oboma metódami súčasne 30
sekúnd: kruh a libpcap prečítali tých istých 2 004 rámcov (rovnaký hash rámcov), bez zahodení, a dve minúty
`denis run --passive-only` s každou metódou neukázali zahodenia. Tá prevádzka bola veľmi nízka (asi 70 až 380 rámcov za
sekundu), takže o rýchlosti nehovorí nič. **Zatiaľ neoverené:** rýchlosť nad pár stoviek rámcov za sekundu (zrkadlový port pod
záťažou), VLAN trunk, karta, ktorej offloady delia rámce, alebo 10 Gbit/s linka: tam sa offloady karty, spracovanie VLAN a
časové pečiatky môžu líšiť (najlepší odhad: rovnaké, keďže jadro odovzdáva tie isté pakety obom backendom). Ak uvidíte
rozdiel, prepnite metódu zachytávania na libpcap (nižšie) a povedzte nám.

**Ako zistiť, ktorý backend sa používa.** Log to povie pri otvorení každého rozhrania, napríklad
`eth1: capture through the AF_PACKET ring (TPACKET_V3, 128 blocks of 256 KiB, a block handed over after 100 ms at the
latest)` alebo `eth1: capture through libpcap (capture backend libpcap)`. Stav uvádza každé záznamové rozhranie s jeho
`backend` (`afpacket` alebo `libpcap`; v `GET /api/system` pod `capture.interfaces`) a Nastavenia → Zachytávanie → Spôsob
zachytávania a workery ukazuje backend, ktorý každé rozhranie práve používa.

**Ako si vybrať.** Na Linuxe Nastavenia → Zachytávanie → Spôsob zachytávania a workery (karta pod *Zachytávanie*):
*Automaticky*, *Kruh AF_PACKET (rýchlejší)* alebo *libpcap* (administrátor celej inštalácie; uplatní sa po reštarte DENIS; na
macOS a Windows karta hovorí, že server zachytáva cez libpcap, a voľbu neponúka). *Automaticky* nič neukladá: rozhoduje
`--capture-backend` zo štartovacieho príkazu, inak vstavaná predvolená hodnota (kruh na Linuxe); karta ukazuje, čo to práve je
(„Automaticky (teraz ...)“), a povie, keď uložená zmena čaká na reštart. To isté cez API:
`PUT /api/interfaces/capture-backend` s `{"backend": "libpcap"}` alebo `{"backend": "afpacket"}` (`null`, `{}` alebo prázdne
telo nechá znova rozhodnúť príkazový riadok: „Automaticky“). Na príkazovom riadku `--capture-backend libpcap` alebo
`--capture-backend afpacket` (alebo `DENIS_CAPTURE_BACKEND`); voľba uložená v Nastaveniach má prednosť pred prepínačom.
Vzdialený agent prijíma len prepínač.

### Zachytávacie workery: jedno rozhranie čítané viacerými jadrami procesora (Linux)

Od 4.8.0 rozhranie čítané cez kruh AF_PACKET môžu čítať **viaceré zachytávacie workery**, každý na vlastnom jadre procesora.
Jadro dá kruhy workerov do jednej fanout skupiny (`PACKET_FANOUT`) a každý paket dá jednému workeru malým programom DENIS
(`PACKET_FANOUT_CBPF`):

* pakety IPv4 a IPv6 podľa **dvojice adries** (zdroj a cieľ spolu, takže oba smery konverzácie, každé spojenie medzi tými
  istými dvoma hostiteľmi a každý fragment datagramu idú k tomu istému workeru);
* každý iný rámec (ARP, LLDP, GOOSE, Sampled Values, PROFINET) podľa **dvojice MAC adries**, takže priemyselná prevádzka vrstvy 2
  jednej dvojice zariadení zostáva na jednom workeri bez ohľadu na EtherType;
* značka VLAN sa preskakuje, nikdy nezapočítava, takže označená aj neoznačená kópia konverzácie dopadnú na ten istý worker.

Každý worker drží vlastné tabuľky 10-sekundových okien (toky, konverzácie, prevádzka medzi zariadeniami, DNS, mená, prichádzajúce
handshaky); na konci každého okna DENIS spojí časti workerov do jedného okna pred jeho posúdením. Limity sú **zdieľané**, nikdy
nenásobené: tabuľky okna berú miesto z jedného rozpočtu na rozhranie a okno (spolu najviac `MAX_KEYS` kľúčov rodiny a rovnako
pre ostatné; miesto rezervované pre riadiace príkazy v plnej tabuľke konverzácií sa berie po jednom kľúči), spojenia sledované
naprieč oknami (handshaky) sú jeden počet pre rozhranie a brány, ktoré preriedia opakované pozorovania zariadenia, sú jedna sada
s jednou sadou stropov. Každý worker drží vlastnú pamäť priemyselných prúdov a fragmentov s celými limitmi na vlákno (jednu
dvojicu adries číta jeden worker; N workerov drží najviac N krát 4 MiB prenášaných bajtov a 1 MiB fragmentov). Kruh každého
workera dostane svoj podiel z `--capture-buffer-mib`, ale nikdy menej než 4 MiB: jeden veľký prenos medzi dvoma hostiteľmi
dopadne na jeden kruh, ktorý potom drží len svoj podiel z času, čo by držal jeden kruh celej veľkosti, takže pamäť jadra je
väčšia z hodnoty buffra a N × 4 MiB. Sledujte `denis_capture_worker_dropped_total` pre workera, ktorý zahadzuje, kým ostatní nie.

**Prvé sekundy nového zariadenia (4.9.0).** DENIS zapisuje nové zariadenia do databázy každé dve sekundy a okno tokov sa posudzuje
len pre už zapísané zariadenia. Okno, ktoré sa uzavrelo v prvých sekundách zariadenia, sa predtým dostalo do analýzy pred
týmto zápisom a konverzácie zariadenia z toho okna sa nezaznamenali (počítalo sa v Stave ako toky zariadení, ktoré ešte nie sú
uložené); s jedným workerom sa to stalo vždy, keď hrana 10 s okna padla do prvých dvoch sekúnd zariadenia. Teraz také okno čaká
na ďalší zápis, najviac 5 sekúnd a najviac 16 okien, potom pokračuje ako predtým (overené v testoch; na serverovom teste veth
relácie stratil s jedným workerom 51 konverzácií).

**Ako blízko je to k jednému workeru.** Kým žiadna tabuľka okna nie je plná a žiadny worker sa nezasekne, záznamy, upozornenia a
doklady sú také ako pri jednom workeri: referenčný záznam čítaný 2 a 4 workermi (rovnomerné aj nerovnomerné rozdelenie) dáva v
testoch ten istý text ako jeden worker, bajt po bajte. Od 4.9.0 to platí aj pre pravidlá, ktoré sa učia počas čítania okna
(`new_port`, `new_destination`): detektor číta záznamy každého zariadenia v okne v pevnom poradí (okno, vzdialená adresa,
protokol, port), kým predtým ich čítal v poradí, v akom ich vydala tabuľka okna, a to sa líšilo podľa počtu workerov aj od
štartu k štartu (tie isté rámce dali v teste serverovej relácie 9, 11 a 7 upozornení `new_port` s 1, 2 a 4 workermi; test, ktorý
číta okno v inom poradí, teraz dáva tie isté upozornenia, overené v testoch). Známe rozdiely (najlepší odhad tam, kde to
hovorí):

* pri limite tabuľky zostane v rukách workera až pár blokov kľúčov nevyužitých (najviac osmina limitu) a *ktoré* kľúče sa
  uchovajú, závisí od postupu každého workera, nie od poradia zachytenia;
* kľúč, ktorý vidia dva workery (zariadenie s viacerými adresami za jednou MAC, MAC routera), zaberá miesto dvakrát;
* časť okna, ktorá príde po jeho posúdení (zaseknutý worker), sa posúdi ako samostatné okno, takže pravidlo, ktoré počíta na
  okno, vidí dve polovice;
* brány porovnávajú časy workerov, ktorých hodiny sa mierne líšia, takže ktoré opakované pozorovanie zariadenia prejde, sa môže
  líšiť (najlepší odhad: zriedka a nikdy prvé pozorovanie);
* limity mien na zariadenie sa uplatňujú na workera pred zlúčením (najlepší odhad: hraničný prípad s jedným hostiteľom za
  mnohými adresami serverov);
* keď worker skončí, jeho socket opustí skupinu a jadro rozdelí rámce medzi ostatných, kým sa aj oni nezastavia; skončený
  worker zastaví svoju skupinu hneď, takže to trvá najviac asi pol sekundy;
* rámce, ktorých sieťová hlavička nie je v prvej časti buffra jadra (niektoré karty a ovládače, najlepší odhad), dostane všetky
  prvý worker; nasledujúca kontrola to nájde.

Čo nerobí: jedna dvojica hostiteľov sa nikdy nerozdelí na dvoch workerov (veľký prenos medzi dvoma hostiteľmi obmedzuje
rýchlosť jedného workera); libpcap tu fanout nemá, takže rozhranie čítané cez libpcap má jedného workera; pri dekapsulácii
tunela (`--tunnel-mirror`) zrkadlená prevádzka prichádza na jednej vonkajšej dvojici adries, takže také rozhranie zostáva pri
jednom workeri; na jadre bez klasického BPF fanoutu (`PACKET_FANOUT_CBPF`, Linux 4.3 a novší: najlepší odhad) alebo bez
unikátnych id skupín (`PACKET_FANOUT_FLAG_UNIQUEID`, Linux 4.12 a novší: najlepší odhad) rozhranie zostáva pri jednom workeri a
log povie prečo. Tabuľka duplikátov (`capture_dedup`) je jedna na workera (rámec a jeho kópie idú k tomu istému), každá
zaregistrovaná osobitne, takže kópie zlúčené **naprieč** rozhraniami sa nájdu v tabuľke každého workera.

**Ako si vybrať.** Na Linuxe Nastavenia → Zachytávanie → Spôsob zachytávania a workery → **Procesy**: *Automaticky* (nič
neuložené: rozhoduje `--capture-workers` zo štartovacieho príkazu, inak jeden worker, kým DENIS hostiteľa nezmeria, neskoršia
časť 4.8.0; karta ukazuje počet, „Automaticky (zatiaľ 1)“) alebo 1 až 8. To isté cez API:
`PUT /api/interfaces/capture-workers` s `{"workers": 4}` alebo `{"workers": "auto"}` (`null`, alebo telo bez `workers`, nechá
znova rozhodnúť príkazový riadok: „Automaticky“). Na macOS a Windows sa karta neukazuje. Na príkazovom riadku
`--capture-workers 4` (alebo `DENIS_CAPTURE_WORKERS`). Uplatní sa po reštarte. Viac workerov pomôže, len keď jeden nestíha
(Stav: podiel vyťaženia rozhrania blízko 1,0, alebo zahodenia), a každý potrebuje voľné jadro.

**Ako to vidieť.** Log povie `eth1: capture through 4 AF_PACKET rings in a fanout group (...)`. Stav uvádza pod každým
záznamovým rozhraním `workers` (na workera: rámce, rámce za sekundu, počty prijatých a zahodených jadrom, podiel vyťaženia,
čakania na miesto vo fronte pozorovaní a ich čas; 4.10.0: `fast_path`, keď je zapnutá rýchla cesta pre ustálené toky, pozri
nižšie) a `workers_requested`; `/metrics` má `denis_capture_worker_packets_total`, `denis_capture_worker_dropped_total`,
`denis_capture_worker_busy_ratio` a `denis_capture_worker_queue_wait_seconds_total` s označeniami `iface` a `worker`. Worker,
ktorý sa zastaví, kým ostatní bežia, sa ukáže ako zaseknutý (medzera `worker_stalled`), workery jeho rozhrania sa zastavia a
spustia spolu a časť okna, ktorú pošle neskoro, sa posúdi ako samostatné okno, nikdy sa nezahodí.

**Skontrolujte kartu skôr, než sa na ňu spoľahnete.** `afpacket_bench capture --iface IF --backend afpacket --workers 4 --secs 30
--real-iface` (len číta) vypíše na workera rámce, ktoré prečítal a zahodil, a končí `FANOUT CHECK: OK` alebo
`FANOUT CHECK: FAILED` (návratový kód 4), keď jadro dalo rámce inému workeru, než hovorí pravidlo, kým všetky workery bežali
(rámce prečítané počas zastavovania sa počítajú osobitne). `--dump-mismatches 20` vypíše na stderr prvé takéto rámce s tým,
čo v nich pravidlo prečítalo.

**Ako sme si istí.** Pravidlo delenia a program jadra sa navzájom kontrolujú na každom testovacom rámci a limity sa testujú s
ôsmimi workermi, ktorých hodiny sa líšia. Overené na virtuálnej ethernetovej dvojici v linuxovom VM: jadro dalo každý rámec
workeru, ktorého pravidlo menuje, každý rámec sa prečítal raz a DENIS ukázal oboch workerov v Stave. **Overené na jednej
skutočnej sieťovej karte** (USB adaptér na zrkadlovom porte x86_64 servera, jadro 6.8, 2026-12-09): s 2 aj 4 workermi kontrola
skončila `FANOUT CHECK: OK`, bez nezhôd ciest a bez zahodení (skorší beh na tom istom adaptéri ohlásil zlyhanie; príčinou bol
koniec samotnej kontroly, keď socket opustí skupinu, a kontrola to už nepočíta). **O koľko je rýchlejší, nebolo ukázané**: tá
prevádzka bola priveľmi nízka (asi 60 až 70 rámcov za sekundu), aby sa zisk rýchlosti alebo vyťaženia procesora ukázal, a na VM
zdieľajú odosielateľ aj workery štyri virtuálne jadrá. **Zatiaľ nekontrolované:** zrkadlový port pod záťažou, VLAN trunk,
karta, ktorej offloady delia rámce, 10 Gbit/s linka.

### Rýchla cesta pre ustálené toky (4.10.0)

Väčšina paketov na zrkadle uplinku patrí spojeniam, ktoré už chvíľu bežia: sťahovanie, záloha do cloudu, videohovor. Každý
zachytávací worker drží malú tabuľku smerov spojení, ktoré už celé prečítal a našiel obyčajné: úplné čítanie spravilo len počet v
zázname toku a nanajvýš dve pozorovania (router ako ďalší skok, adresa zariadenia), ktoré sa aj tak na pár sekúnd zadržiavajú.
Neskorší paket takého smeru ide kratšou cestou: hlavičky sa prečítajú raz a započíta sa do toho istého záznamu toku tým istým
kódom. Nič uložené, posielané ani to, na čo sa upozorňuje, sa nemení; referenčné záznamy dávajú s tabuľkou aj bez nej bajtovo
rovnaké výsledky, s jedným, dvoma aj štyrmi workermi.

Paket nikdy nejde rýchlou cestou, keď otvára, zatvára alebo resetuje TCP spojenie; keď je fragment; keď sa jeho TTL (hop limit)
líši od predchádzajúcich; keď jeho obsah začína ako TLS handshake alebo ako HTTP požiadavka na HTTP porte (číta ich zachytávanie
mien a TLS odtlačok); na portoch DNS, DHCP, mDNS, LLMNR, mien NetBIOS a SSDP; keď ide o prevádzku medzi dvoma miestnymi
zariadeniami alebo zo zrkadlového tunela; keď je DENIS vlastná. Smer spojenia prejde úplným čítaním znova aspoň každých 5
sekúnd a hneď, keď sa zmenia monitorované podsiete, zoznam routerov alebo prepínač zachytávania. Jeden paket zo 4 096, ktorý by
mohol ísť rýchlou cestou, sa namiesto toho prečíta celý a porovná s tým, čo tabuľka očakávala: rozdiel sa započíta, tabuľka sa
pre to rozhranie vypne do ďalšieho štartu a Stav to povie („disagreed with the full read“). Worker, ktorého tabuľka sekundu
odpovedá na menej než štyri z desiatich vyhľadaní (mnoho krátkych alebo nových spojení, viac spojení, než tabuľka pojme),
prestane sa jej 10 sekúnd pýtať; kým sa nepýta, paket nestojí nič viac než bez tabuľky.

**Pamäť.** 32 768 položiek po 112 bajtov na zachytávacieho workera, pridelené raz: 3,5 MiB na workera (teda 28 MiB pri ôsmich).
Je to pamäť zachytávania, oddelená od limitu pravidiel detekcie.

**Nastavenie a Stav.** Zapína ju nastavenie `capture.flow_fast_path` (JSON boolean; nič uložené znamená v 4.10.0 vypnuté). Číta
sa raz pri štarte: zmena sa prejaví pri ďalšom štarte DENIS. Ovládanie v konzole nie je. Stav ukazuje na workera
(`capture.interfaces[].workers[].fast_path`): rámce, ktoré ňou šli (`hits`), rámce, ktoré mohli a prečítali sa celé
(`misses`), využité položky, ako často sa tabuľka vyprázdnila (`generation_moves`), porovnané rámce a koľko nesúhlasilo, ako
často sa jej worker prestal pýtať a či bola vypnutá.

**V 4.10.0 predvolene vypnutá.** Projekt povoľuje zmenu zachytávacej cesty len vtedy, keď žiadny meraný mix nie je o viac než
3 % pomalší. V meraní nižšie bol jeden mix bez dlhých spojení (DNS dotazy a odpovede) o 3,6 % pomalší než build pred rýchlou
cestou, preto ju 4.10.0 dodáva vypnutú; zapnite ju nastavením tam, kde je väčšina prevádzky dlhé spojenia (zrkadlo uplinku,
zálohovacia alebo video linka).

**Čo šetrí (merané, Lenovo M80q s i5-10500T, v pamäti: generované rámce, bez sieťovej karty, mediány z piatich 10-sekundových
behov).** Jeden zachytávací worker, rámce len dlhých spojení (dáta a potvrdenia oboma smermi): s 256 spojeniami 2,25 milióna
rámcov za sekundu bez rýchlej cesty a 3,13 milióna s ňou (o 39 % viac); so 4 096 spojeniami 2,19 a 2,88 milióna (o 32 % viac);
so 65 536 spojeniami (viac, než tabuľka pojme) sa tabuľka zastaví sama a rýchlosť zostáva, ako bola (o 2 % viac). Najhorší mix so
všetkým zapnutým a 80 % rámcov na dlhých spojeniach: o 18 % viac s jedným workerom, o 8 % viac s dvoma a so štyrmi. Mixy bez
dlhých spojení nezískavajú nič (medzi o 4 % menej a o 2 % viac). Sú to stropy analytickej cesty, nie sieťové rýchlosti; karta
sa nemerala.

### Jadrá procesora pre zachytávanie

Od 4.9.0 môžete vymenovať jadrá procesora, ktoré smú používať **zachytávacie vlákna**, napríklad aby jadrá zostali voľné pre inú
prácu na tom istom počítači. Obmedzujú sa len zachytávacie workery; analýza, databáza a webová konzola nie.

![Nastavenia → Zachytávanie → Spôsob zachytávania a workery: časť Jadrá procesora, ktoré môže DENIS použiť s voľbou Tieto jadrá nastavenou na 0-3 a riadkom Platí teraz](../../docs/img/settings-capture-cores.png)

Obrázok ukazuje kartu na linuxovom počítači s 12 vláknami, kde sú jadrá 0-3 vyhradené pre zachytávanie; riadok *Platí teraz*
hovorí, čo smú používať bežiace zachytávacie vlákna, a po zmene riadok *Od ďalšieho štartu* hovorí, čo použije ďalší štart.

**Ako to nastaviť.** Na príkazovom riadku `--capture-cpus 0-3,8` (alebo `DENIS_CAPTURE_CPUS`; `auto`, predvolené, je bez
limitu), alebo v Nastavenia → Zachytávanie → Spôsob zachytávania a workery → **Jadrá procesora, ktoré DENIS smie používať**:
*Automaticky* (bez limitu, nič sa neukladá) alebo *Tieto jadrá* so zoznamom ako `0-3,8` (čísla a rozsahy oddelené čiarkami,
medzery povolené, jadro uvedené dvakrát sa počíta raz, najviac jadro 1023). To isté cez API:
`PUT /api/interfaces/capture-cpus` s `{"cpus": "0-3,8"}`; `{"cpus": null}` alebo `""` ho vymaže. **Štartovací príkaz má
prednosť, keď vymenuje jadrá**: keď `--capture-cpus` vymenuje jadrá, zoznam uložený v Nastaveniach sa uchová, ale nepoužije, a
karta to povie (líši sa to od metódy zachytávania a počtu workerov, kde má prednosť nastavenie). `--capture-cpus auto` je to isté
ako voľbu vynechať: zoznam uložený v Nastaveniach zostáva v platnosti; uložený limit odstránite voľbou *Automaticky* v
Nastaveniach (alebo `PUT` s `{"cpus": null}`). Uplatní sa pri ďalšom štarte DENIS; dovtedy karta ukazuje, čo platí teraz a čo
použije ďalší štart.

**Čo DENIS používa.** Jadrá, ktoré vymenujete, **v prieniku** s tromi množinami počítača: online jadrá
(`/sys/devices/system/cpu/online`), jadrá, ktoré smie používať služba DENIS (`Cpus_allowed_list` v `/proc/self/status`:
`CPUAffinity=` systemd unitu, cpuset jeho cgroup, `taskset`) a množina CPU hostiteľského pomocníka (jeho drop-in `denis.service`,
pozri [Starostlivosť o počítač](host-care.md)). Odpoveď povie, ktorá množina jadrá ubrala, napríklad „You asked for 0-7; DENIS
may use 0-3 because the service is limited to 0-3.“ Množina, ktorá sa nedá prečítať, sa ukáže ako neznáma a na zúženie zoznamu
sa nepoužije. Zoznam, z ktorého sa nesmie použiť žiadne jadro, sa pri ukladaní odmietne (`409 capture_cpus_none_allowed`);
nečitateľný zoznam sa odmietne s `400 bad_capture_cpus`. Ak pri štarte už nesmie použiť žiadne z jadier (počítač sa zmenil),
zachytávacie vlákna sa neobmedzia a Stav to povie.

**Ako sa jadrá používajú.** Každý zachytávací worker pripne vlastné vlákno na jedno jadro z tej množiny (`sched_setaffinity`),
pričom workery všetkých rozhraní berú jadrá po rade. Rozhranie, ktorého zachytávanie sa otvorí znova (vrátila sa linka,
opätovná kontrola), dostane tie isté jadrá, ktoré malo, takže opätovné otvorenie nikdy nedá dva workery na jedno jadro, kým iné
stojí. Počet workerov sa nemení: *Automaticky* je jeden worker, takže nikdy nepotrebuje viac jadier, než dovolíte; výslovne
nastavený počet sa zachová a keď je väčší než počet jadier, workery ich zdieľajú a karta to povie. Pripnutie, ktoré systém
odmietne, sa zapíše do logu a započíta (`pin_failed`) a to vlákno beží, kam ho systém umiestni; zachytávanie pokračuje. Na
macOS a Windows sa nastavenie uchová a karta povie, že sa na tomto systéme neuplatňuje.

**Ako to vidieť.** `capture.cpus` v Stave a `GET /api/interfaces/capture-cpus` (`in_force`) dávajú zdroj (`flag`, `saved` alebo
`default`), požadované jadrá, tri množiny, účinné jadrá a vysvetlenie; log pri štarte povie `processor cores for capture: ...`,
keď boli jadrá požadované.

**Návrh (4.10.0).** Na Linuxe karta zároveň navrhuje zoznam jadier pre zachytávacie workery ďalšieho štartu, s *Prečo táto
voľba* pre každé jadro. **Nič samo jadrá nevyberá**: *Automaticky* zostáva jeden nepripnutý worker na rozhranie. *Vyplniť tieto
jadrá* len zapíše zoznam do poľa; ukladá sa cez **Uložiť**, ako zoznam, ktorý napíšete sami, a najprv ho môžete zmeniť, aby ste
workery umiestnili ručne. DENIS navrhuje jedno jadro procesora na zachytávacieho workera, vždy v rámci jadier, ktoré smie
používať (tri množiny vyššie), v tomto poradí: jedno vlákno na fyzické jadro; keď má počítač viac pamäťových (NUMA) uzlov a
záznamové karty sú všetky na jednom, najprv jadrá toho uzla; potom výkonné jadrá pred úspornými. Návrh nie je a karta povie
prečo, keď sa jadrá, ktoré DENIS smie používať, nedali prečítať, keď o nich nič nie je známe, alebo keď sú pre tento počet
workerov všetky rovnaké (virtuálny stroj, alebo jeden worker na procesore s jedným druhom jadier).

**Čo DENIS číta o počítači (4.10.0).** *Tento počítač: jadrá, zachytávacie karty a AF_XDP* na tej istej karte a *Jadrá, zachytávacie karty a
AF_XDP* v Stave uvádzajú: koľko je jadier procesora a na koľkých fyzických jadrách, výkonné a úsporné jadrá, kde ich systém
menuje, pamäťové uzly a pre každé záznamové rozhranie jeho ovládač, počet prijímacích front a pamäťový uzol. Číta sa to zo
`/sys`; nič sa nemení. Čo sa nedá prečítať, sa ukáže ako neznáme. Na macOS a Windows to DENIS nevie zistiť. V kontajneri sú to
údaje hostiteľa.

**Mohol by tu fungovať AF_XDP? (4.10.0, len zisťovanie.)** AF_XDP je rýchlejší spôsob linuxového jadra, ako odovzdávať pakety
programu. **DENIS ho nepoužíva**; riadky len hovoria pre každé záznamové rozhranie *možný*, *nemožný* s dôvodmi, alebo *nedá
sa zistiť* s tým, čo nie je známe. DENIS sa pozerá na verziu jadra (4.18 alebo novšiu), či ho ovládač karty v tom jadre
natívne podporuje (a bez kopírovania každého paketu), capabilities, s ktorými DENIS beží (`CAP_NET_ADMIN`, `CAP_NET_RAW` a
`CAP_BPF`, alebo pred Linuxom 5.8 `CAP_SYS_ADMIN`) a limit uzamknutej pamäte (aspoň 16 MiB, alebo `CAP_IPC_LOCK`). Nenačítava
žiadny program a na karte nič nemení. *Nemožný* pre chýbajúce capabilities je normálna odpoveď pri službe s malými právami: nie
je to chyba a nič netreba meniť.

**Ako sme si istí.** Zoznam, prienik a formulácie sa testujú s falošnými množinami počítača; pripnutie vlákna na jadro a jeho
prečítanie späť sa testuje na Linuxe. Na zákazníckom zariadení ani pod záťažou zatiaľ nekontrolované. Návrh je **najlepší
odhad**: žiadne rozmiestnenie sa nemeralo a hybridné procesory, viac pamäťových uzlov a serverové karty ako Intel X710 boli
testované len s vymyslenými opismi takých počítačov. Aj odpoveď AF_XDP je najlepší odhad: zoznam ovládačov je zdokumentované
(tabuľka ovládačov na docs.ebpf.io, čítaná v decembri 2026), ale nič sa neskúša a distribúcia mohla podporu pridať do staršieho
jadra.

### Rozpoznávanie protokolov podľa obsahu

Pre každý tok medzi zariadením a internetom DENIS prečíta prvé bajty prvých dvoch paketov nesúcich dáta (najviac 64 bajtov z
každého) a z nich rozhodne, ktorý protokol tok nesie, nech beží na akomkoľvek porte: TLS, SSH, HTTP, FTP, SMTP, IMAP, POP3,
Telnet, SIP, RTSP, MQTT, Redis, TFTP, SMB, RDP, Kerberos, MSSQL, NFS, NTP, SNMP, LDAP, OpenVPN, WireGuard, IKE a QUIC,
priemyselné protokoly uvedené nižšie a (4.10.0) VNC, RDP cez UDP, L2TP, PPTP, STUN, DTLS, RustDesk, TeamViewer (len na porte
5938) a HTTP transport NetSupport Managera, s ich dokladmi a limitmi v
[protokoloch pripojenia](connection-protocols.md#vzdialený-prístup-tunely-a-peer-to-peer-médiá-4100). Port nikdy nerozhoduje: tok,
ktorého prvé pakety nezodpovedajú žiadnemu z nich, zostáva **nerozhodnutý** a tak aj DNS, ktoré DENIS rozpozná, ale tu nepomenuje. Odpoveď sa uchováva so záznamom toku
(`protocol`, s `protocol_basis` `content`). Nič z obsahu sa neukladá ani neposiela. Signatúry 4.10.0 stoja málo (merané
2026-12-21 na Lenovo M80q, i5-10500T, s rámcami generovanými v pamäti nástrojom flood, päť striedavých kôl proti programu bez
nich, mediány): medzi o 0,8 percenta menej a o 1,8 percenta viac analyzovaných rámcov za sekundu so všetkými pravidlami
zapnutými pri 1, 2 a 4 zachytávacích workeroch a v scenári s obsahom; skutočná prevádzka a iný hardvér sa budú líšiť.

**Priemyselné protokoly: potvrdené obsahom, alebo len odhad podľa portu.** Tieto sa rozpoznávajú zo štruktúry prvých paketov na
ľubovoľnom porte (Modbus na porte 1502 je Modbus), s prísnejšími kontrolami než na bežnom porte (dĺžka, ktorá musí vyplniť
paket, pevné nulové polia, kontrolný súčet hlavičky DNP3):

| Potvrdené obsahom, na ľubovoľnom porte | Čo sa kontroluje |
|---|---|
| Modbus/TCP | hlavička MBAP (protocol id 0, dĺžka vyplňujúca paket), verejný kód funkcie a jeho veľkosť |
| S7comm a S7comm-plus (Siemens) | ISO-on-TCP s hlavičkou S7, alebo požiadavka na spojenie so selektormi prenosu S7 |
| EtherNet/IP | zapuzdrovacia hlavička (známy príkaz, dĺžka vyplňujúca paket, options 0) |
| DNP3 | úvodné bajty 0x05 0x64 a CRC hlavičky |
| BACnet/IP | hlavička BVLC (typ 0x81, funkcia, dĺžka datagramu) a verzia NPDU |
| OPC UA | typ a veľkosť správy; pri Hello verzia protokolu a veľkosti buffrov |
| IEC 60870-5-104 | rámec APCI a pri dátach typ a príčina ASDU |
| Omron FINS | hlavička FINS a kód príkazu, ktorý DENIS pozná (UDP), alebo hlavička FINS/TCP |
| HART-IP | hlavička s počtom bajtov rovným paketu |
| KNXnet/IP | hlavička (dĺžka 6, verzia 0x10, typ služby, dĺžka paketu) |
| MQTT | paket CONNECT alebo CONNACK |

Pomenované **len podľa portu** (*odhad podľa portu*, nikdy rozpoznaný protokol; konzola a upozornenia to hovoria slovami):
EtherNet/IP I/O na UDP 2222, CoAP, IEC 61850 MMS, PROFINET, CODESYS, Niagara Fox, GE SRTP, MELSEC, PCWorx, Unitronics PCOM, Red
Lion Crimson a každý priemyselný protokol vnútri TLS (Modbus, OPC UA, IEC 104, DNP3, MQTT a MMS na svojich zabezpečených
portoch: obsah je TLS, a to sa potvrdzuje). Porty odhadu pochádzajú z tabuľky dodávanej s DENIS (`src/port_table/ports.tsv`,
vytvorenej `tools/gen-port-table.py` z registra mien služieb IANA a vlastných dokumentov protokolov; DENIS ju nikdy
nesťahuje); každý riadok hovorí, či bol port skontrolovaný voči registru IANA (zdokumentované) alebo nie (najlepší odhad). Ako každý
protokol tu, aj priemyselné sa v tomto vydaní posudzujú len na tokoch medzi zariadením a internetom; priemyselné konverzácie DENIS
medzi miestnymi zariadeniami čítajú vlastné dekodéry na bežných portoch, ako predtým.

Čo je tu „tok“: jedno zariadenie, jedna vzdialená adresa, jeden transport (TCP alebo UDP) a jeden port služby v jednom 10 s
okne. **Ako sa zisťuje port služby** (4.9.0: každý záznam toku to hovorí v `port_basis`): `handshake`, keď bol videný TCP
handshake spojenia (SYN, SYN+ACK alebo SYN+ACK, ktorý zariadenie z toho portu poslalo skôr): potvrdené; `first_packet` pri UDP,
ktorého oba porty sú 1024 alebo vyššie a oba pod 32768 alebo oba nad (čísla nič nehovoria): strana, ktorá poslala prvý paket,
ktorý DENIS videl, sa berie ako klient, odhad, lebo zachytávanie mohlo začať po ňom; inak `ports`: menší port, alebo vzdialený,
keď je vlastný port zariadenia 1024 alebo vyšší a vzdialený je pod 32768, odhad. Používajú sa len samotné pakety, nikdy sken
portov ani inventár. Chýba pri ICMP a v záznamoch spred 4.9.0. Všetky spojenia zariadenia s tou istou vzdialenou službou v okne
zdieľajú jedno rozhodnutie, urobené na prvých dvoch dátových paketoch okna; keď je rozhodnuté, žiadny neskorší paket sa v tom
okne nečíta. V ďalšom okne sa posudzuje znova na prvých dátových paketoch toho okna. Takže relácia, ktorá mení protokol, sa
hlási po oknách podľa toho, čo okno videlo ako prvé: SMTP, IMAP, POP3, FTP alebo LDAP relácia, ktorá prejde cez STARTTLS, alebo
RDP relácia po vyjednaní, sa hlási ako svoj protokol v okne, ktoré videlo začiatok, a ako TLS v neskorších oknách. Keď dva
zachytávacie workery alebo rozhrania hlásia pre ten istý tok v jednom okne rôzne protokoly, uchová sa konkrétnejší: akýkoľvek
iný protokol má prednosť pred TLS.

Čo nevidí: nič vnútri TLS, SSH alebo VPN (tunel vnútri TLS na porte 443 je TLS); SFTP sa hlási ako SSH, FTPS, IMAPS a podobné
ako TLS. Tor sa nerozpozná; peer-to-peer prevádzka len podľa paketov STUN a DTLS. Dlhé spojenie, ktorého začiatok DENIS nevidel,
často zostáva nerozhodnuté (spojenie TLS sa stále rozpozná podľa hlavičiek záznamov). Toky medzi dvoma miestnymi zariadeniami sa
v tomto vydaní neposudzujú.

**Kde sa to ukáže v API.** Každý cieľ, ktorý uchováva základný profil prevádzky zariadenia, od 4.8.0 nesie najviac osem služieb
(transport a port služby, najnovšie prvé) s protokolom rozpoznaným v okne tej služby: naprieč oknami zostáva konkrétnejšia
odpoveď (relácia RDP alebo STARTTLS, ktorá neskôr ukazuje len TLS, zostáva RDP alebo SMTP) a z dvoch rovnako konkrétnych novšia.
Riadky cieľov v `GET /api/assets/{id}/baseline` a `GET /api/baseline/destinations` nesú `services` a pre najnovšiu službu
`transport`, `port` a buď `protocol` s `protocol_basis` `content`, alebo `port_guess` (služba, ktorú port zvyčajne nesie, z
tabuľky portov; odhad, nikdy protokol). Riadky vzťahov v `GET /api/events/{id}/investigate` (`between`) a priemyselné konverzácie
v `GET /api/assets/{id}/context` nesú tie isté polia. Všetky sú voliteľné a vynechané, keď chýbajú: cieľ zaznamenaný pred 4.8.0
ich nemá, kým sa znova nepoužije.

Vypína to nastavenie `capture.classify` (JSON boolean; nič uložené znamená zapnuté). Číta sa raz pri štarte: zmena sa prejaví
pri ďalšom štarte DENIS. Ovládanie v konzole zatiaľ nie je. Kým analýza zaostáva za sieťou o viac než 30 sekúnd,
rozpoznávanie sa samo pozastaví a pokračuje pod 10 sekundami; každý zachytávací worker kontroluje oneskorenie približne raz za
sekundu času zachytávania. Stav uvádza pauzu medzi medzerami ako „rozpoznávanie protokolu pozastavené“. Počas pauzy sa stále počíta každý
paket, len sa nerozhoduje protokol. Kým je nastavením vypnuté, nikdy sa nepozastavuje (nie je čo).

**Ako sme si istí.** Väčšina signatúr sa riadi poľami pevne danými špecifikáciou protokolu (zdokumentované); pár rozsahov hodnôt je
zvolených z praxe tam, kde ich špecifikácia necháva otvorené (najlepší odhad, označené v kóde): slovo SMTP alebo FTP v úvodnom
pozdrave 220, používané kódy volieb Telnet, NTP root delay a dispersion, rozloženia paketov OpenVPN, rozsahy hlavičky S7, počet
brán FINS a hlavička FINS/TCP a rozsahy správ HART-IP. Každá sa testuje zostavenými paketmi, skrátenými paketmi a podobnými s
jedným chybným poľom a kontroluje sa, že DNS dotazy sa neberú ako NTP. Náhodné bajty sa v testoch zhodovali menej než 1 zo
100 000. Na záznamoch skutočnej prevádzky každého protokolu zatiaľ nekontrolované.

## Oznámenia o upozorneniach

**Slack, Teams, Discord, PagerDuty, Pushover, ntfy, e-mail, Jira, ServiceNow a podpísané webhooky** nastavte v konzole
(*Nastavenia → Oznámenia*, pozri [Upozorňovanie](alerting.md)); bez reštartu, s prahmi pre kanál a tlačidlom Test. Jednoduchý
webhook z príkazového riadka nižšie je starší spôsob a stále funguje:

```bash
# in /etc/denis/env (mode 600), then: sudo systemctl restart denis
DENIS_WEBHOOK=https://hooks.slack.com/services/…
```

Adresa webhooku je tajomstvo: kto ju má, môže na ňu posielať. `--webhook <address>` funguje tiež, ale príkazový riadok
programu môže čítať každý používateľ počítača, preto adresu držte v súbore prostredia. Minimálne skóre je
`--webhook-min-score 60`.

Telo je JSON s `text` (Slack) a `content` (Discord) plus celá udalosť, takže štandardné URL prichádzajúcich webhookov fungujú.
Od 4.4 upozornenia čakajú v databáze a opakujú sa až 24 hodín (prežijú reštart); každá požiadavka nesie hlavičku
`Idempotency-Key` a `X-Denis-Event-Id`. Detekciu to nikdy neblokuje. Posielajú sa len upozornenia na úrovni
`--webhook-min-score` a vyššie, a nie počas režimu údržby ani pre stlmené zariadenie. Voľba
`--webhook-volatile` od 4.10.1 nerobí nič: DENIS ju stále prijíma, povie to vo svojom logu pri každom štarte (aj pri premennej
prostredia `DENIS_WEBHOOK_VOLATILE`) a neskoršia verzia ju odstráni, preto ju odstráňte z volieb služby. (URL
majte v premennej prostredia; argumenty príkazového riadka vidia iní miestni používatelia.)

## Dáta, zálohy a retencia

Všetko je v jednom súbore SQLite (`denis.db` predvolene v pracovnom priečinku, alebo `--db`).
**Zálohujte ho** za behu cez `denis backup` (overená kópia len pre vlastníka; pozri [Prevádzku](operations.md#zálohovanie-a-obnova)):

```bash
sudo -u denis denis backup /backups/denis-$(date +%F).db --db /var/lib/denis/denis.db
```

Obnovu urobíte zastavením DENIS a skopírovaním zálohy cez súbor databázy. Udalosti, upozornenia a vzorky trendov sa orezávajú po
dobe retencie: `--retention-days` (predvolene 90), kým administrátor neuloží hodnotu v *Nastavenia → Dáta → Retencia dát* (1 až
1095 dní; konzola navrhuje 180), ktorá potom má prednosť. Register, základné profily, prijaté riziká, uložené
[konfiguračné súbory](config-files.md) a auditný záznam retencia nikdy neorezáva; uložené reporty si ponechávajú
najnovšie (nižšie). **Rozhodovací záznam** (kto, kedy a prečo potvrdil,
vyriešil alebo znova otvoril ktoré upozornenie alebo incident) má pod tým istým nadpisom vlastné obdobie: 1095 dní (3 roky),
ak ho administrátor nezmení (90 až 3650 dní, alebo 0 pre navždy). Prežije upozornenia a incidenty, ktorých sa týka, a orezáva
ho len jeho vlastný vek: zmazanie alebo zlúčenie zariadenia a *Vymazať všetky údaje* ho nechávajú, lebo okrem používateľských
mien a poznámok, ktoré ľudia napísali, neobsahuje osobné údaje.

**Miesto pre záznamy spojení** (4.9.0). Vzťahy a vyhľadané mená stránky Prevádzka obmedzuje aj miesto na disku:
*Nastavenia → Dáta → Miesto pre záznamy spojení*, predvolene menšie z 10 GB a 10 % disku databázy, najviac 85 % toho, čo
zaberajú, plus voľné miesto. Keď je plné, najprv idú najstaršie; inštalácia povýšená zo staršej verzie len varuje, kým
administrátor nastavenie nepotvrdí. Podrobnosti v [Prevádzke](operations.md#miesto-pre-záznamy-o-spojeniach).

**Čo sa uchováva a ako dlho** (4.6.2). Každá tabuľka databázy má jedno deklarované pravidlo, ukázané v *Nastavenia → Dáta →
Retencia dát → Čo sa uchováva a ako dlho* a vrátené cez `GET /api/retention` ako `tables[]` (`{table, kept: {kind, …}, note}`;
`note`, od 4.6.2, hovorí po anglicky, čo výnimka drží dlhšie alebo strop odstraňuje skôr, a chýba, keď žiadne nie je). Test
zlyhá, keď nová tabuľka žiadne nemá. Upratovanie beží raz za hodinu. Stručne:

| Uchováva sa | Tabuľky |
|---|---|
| Všeobecné obdobie vyššie | upozornenia a incidenty (`events`, `incidents`; incident, ktorý nikto nevyriešil, a jeho upozornenia sa uchovajú až o 365 dní dlhšie), vzorky trendov (`metrics`), spojenia (`edges`), uvoľnené vynucovacie akcie a ich kroky, rozhodnuté návrhy blokovania, história polohy na switchi a jej záznam zmien |
| Vlastné obdobie vyššie | pozorované mená (najviac všeobecné obdobie), rozhodovací záznam, história portov a hodiny portov (najviac najnovších 5 000 000 hodín), behy a hodiny kontrol služieb, zmeny konfigurácie (najviac najnovších 100 000), skončené relácie účtovania RADIUS |
| Pevný vek | notifikácie 90 dní (najviac 50 000; ešte platná sa drží), vzorky zachytávania 90 dní, rozhodnuté návrhy a rozhodnutia Autopilota 90 dní (rozhodnutie, ktoré menuje otvorený návrh, zostáva s ním), návrhy identity 90 dní (prijaté a vypršané; otvorený zostáva, kým je otvorený, odmietnutý navždy), počty výsledkov pravidiel 400 dní, história postoja 1 100 dní, vyriešené zistenia 180 dní, doručenia 90 dní (doručené 30; najviac 200 000 dokončených), evidencia dávok agentov 7 dní |
| Tak dlho ako to, k čomu patria | čo DENIS vie o zariadení (pozorovania, základné profily, konverzácie, spojenia, identita), passkeys používateľa, TOTP a prístup k lokalitám, token agenta, položky zoznamu |
| Kým ich administrátor nezmení | register zariadení, nastavenia, používatelia, API tokeny, zóny a politiky, zoznamy hrozieb, ciele postoja |
| Len najnovšie | testy spojení (`connection_tests`, najnovších 200), potvrdenia požiadaviek na zmenu vykonaných cez MSP spojenie (`msp_frame_receipts`, najnovších 10 000 na spojenie a žiadne staršie než hodina; 4.7.0), uložené reporty: plánované podľa *Ponechať najnovších* (predvolene 12), ručné podľa *Ponechať najnovšie ručne vytvorené reporty* (predvolene 500), každý druh osobitne; najstaršie odchádzajú pri uložení nového reportu, zaznamenané v auditnom zázname |
| Len aktuálny stav | údaje switchov a portov teraz, importy z inventárnych a zraniteľnostných nástrojov (nahradené pri každom importe zdroja; riadky vypnutého zdroja zostávajú, kým sa znova nezosynchronizuje), stav kontroly služby (odstránený s kontrolou), prihlasovacie relácie |
| **Navždy** | **auditný záznam** (`audit`), história segmentácie (`segmentation_history`), zlúčenia zariadení (`device_merges`) a telefónne odbery Autopilota (`push_subscriptions`, uchované ako odvolané). Tieto riadky zatiaľ nič nemaže; obdobie pre auditný záznam je otvorené rozhodnutie vlastníka |

Databáza obsahuje inventár vašej siete a hashe hesiel: chráňte ju ako samotnú službu (oprávnenia len pre vlastníka).

## Aktualizácia

Zastavte DENIS, nahraďte program, spustite ho. Databáza sa pri štarte migruje sama (**jednosmerne**: staršie buildy novšiu
databázu odmietajú): najprv ju zálohujte.

Od 4.6.0 na SQLite nový program zapíše overenú kópiu každej databázy do priečinka `backups` skôr, než ju povýši, nech ste
aktualizovali akokoľvek. Ak sa kópia nedá vytvoriť, databáza sa nepovýši. Kým aktualizácia nie je potvrdená, DENIS sám nespúšťa
žiadnu automatickú reakciu (človek konať môže). Keď sa aktualizácia musí vrátiť a formát databázy to dovoľuje, vymení sa len
program; inak sa vráti kópia. Podrobnosti a to, čo je iné na PostgreSQL, sú v [Aktualizáciách](updates.md).

## Spotreba zdrojov

Dimenzované na jednu /24 až do ~1000 hostiteľov na kolektor. Evidencia tokov zachytáva každý IPv4 rámec na rozhraní; na rušnej
gigabitovej linke použite rýchly počítač alebo vyhradené záznamové rozhranie. Koľko zariadení a používateľov konzoly unesie
jedna databáza, je v [Prevádzke](operations.md#aká-veľká-môže-byť-jedna-inštalácia).

## PostgreSQL a druhý uzol (voliteľné)

Predvolene DENIS drží všetko v jednom súbore SQLite. `--database-url postgres://user@host/denis` (heslo len v
`DENIS_DATABASE_PASSWORD`, nikdy v URL ani na príkazovom riadku) použije namiesto toho PostgreSQL a umožní, aby dva uzly DENIS
zdieľali tú databázu, pričom jeden je vedúci a druhý v pohotovosti. Potrebuje DENIS zostavený s feature `postgres`: build bez
neho voľbu odmieta. Hotový build PostgreSQL je priložený ku každému vydaniu (od 4.2.1,
`denis-pg-<arch>-unknown-linux-musl`; `install.sh --postgres` ho nainštaluje). Inštalácia SQLite dvojicu nikdy netvorí.

* Zachytáva, detekuje a podáva konzolu a port agentov len vedúci; pohotovostný odpovedá na `/api/health` `503` a
  `role: standby`, kým nezíska vedenie. Nasmerujte agentov a prehliadače na jednu virtuálnu adresu, ktorá smeruje na uzol,
  ktorého kontrola stavu hovorí leader.
* Oba uzly musia mať **ten istý `secrets.key`**, vždy: skopírujte ho na druhý uzol pred jeho prvým štartom. Uzol, ktorého kľúč
  sa líši, sa pri prevzatí vedenia odmietne spustiť a stránka Stav druhého uzla ho menuje
  ([Vysoká dostupnosť](high-availability.md#čo-musia-oba-uzly-zdieľať)). Dajte obom ten istý certifikát, najlepšie vlastný
  (`--tls-cert`), lebo inak si každý uzol vytvorí vlastnú autoritu.
* Zálohy urobené, kým bol uzol vedúci, existujú len na disku toho uzla a `--backup-upstream` neposiela
  zálohy inštalácie PostgreSQL: samotný server PostgreSQL zálohujte na iné miesto.
* Každé spojenie PostgreSQL nesie keepalive, limity pripojenia, príkazu, čakania na zámok a nečinnosti v transakcii a vedúci
  raz za sekundu dokazuje svoje vedenie, takže databázové spojenie, ktoré potichu zlyhá, ukončí vedľajšie účinky starého
  vedúceho asi do troch sekúnd a proces asi do desiatich. Predvolené hodnoty a premenné `DENIS_PG_*`, ktoré ich menia, sú vo
  [Vysokej dostupnosti](high-availability.md#nastavenia-pripojenia-postgresql). Doručenie notifikácií a exportov cez failover je
  **aspoň raz**: po failoveri môže správa prísť dvakrát; návrh nesľubuje presne raz.
* **Zápisy do databázy sú od 4.4 ohradené (experimentálny).** Zápis z uzla, ktorý už nie je vedúci, odmietne samotná databáza
  ([Ohradenie zápisu](high-availability.md#ohradenie-zápisov-44)). Upozornenia a exporty stále odchádzajú z databázy aspoň raz,
  takže duplikát zostáva možný. Pred 4.4 boli s prenájmom vedúceho viazané len vedľajšie účinky.
* **Tenanti spolu s dvojicou (experimentálny, 4.4).** S `--database-url` sa aj tenanti a údaje MSP držia v databáze (jedna
  schéma a jedna databázová rola na tenanta); inštalácia, ktorej tenanti sú ešte v súboroch SQLite, sa odmietne spustiť, kým ich
  `denis tenant move-to-postgres` neskopíruje. Zostávajú experimentálne, kým sa nezmerajú s 10, 50 a 100 tenantmi na
  spravovanej službe, čo sa neurobilo.
* **Aktualizácia dvojice, zálohy a návrat** (schéma, jednosmerná zmena formátu tajomstiev, `denis secrets
  downgrade-envelope`, `denis db undo-v58`, zastavenie oboch uzlov pre nástroj príkazového riadka) sú na jednom mieste:
  [Povýšenie dvojice na 4.4](high-availability.md#povýšenie-dvojice-na-44). Najprv si urobte vlastný `pg_dump`.
* Rýchlosť nie je dôvodom na jeho voľbu: pre jednu lokalitu je SQLite rýchlejší
  ([Prevádzka](operations.md#aká-veľká-môže-byť-jedna-inštalácia)).

Celý návod s príkladom load balancera, testom failoveru a tabuľkou toho, čo je a nie je pokryté, je
[Vysoká dostupnosť](high-availability.md). Vyskúšaná bola s PostgreSQL 16 v testovacom kontajneri a v lokálnom laboratóriu
porúch, nie na spravovanom ani klastrovanom PostgreSQL a nie v produkcii; vysoká dostupnosť v 4.4 zostáva experimentálna.

## Referencia príkazov

`denis run --help` a `denis agent --help` vypíšu tie isté prepínače s plným vysvetlením. Ďalšie príkazy:

| Príkaz | Účel |
|---|---|
| `denis interfaces` | zoznam použiteľných rozhraní (`*` = predvolené) |
| `denis list` / `denis alerts` | inventár / upozornenia ako tabuľka, priamo z databázy (`alerts --all` ukáže aj udalosti úrovne info) |
| `denis report --days 7 -o report.html` | tlačiteľný report (`--format assets-csv\|alerts-csv`) |
| `denis user …`, `denis agent-token …` | správa prístupu (pozri vyššie) |
| `denis backup FILE` | overená kópia databázy za behu |
| `denis replay FILE.pcap` | prehrá zachytený záznam cez dekodéry a pravidlá a vypíše, čo sa našlo (nič sa neukladá) |
| `denis serve` | konzola nad databázou, bez zachytávania (zálohy, demá) |
| `denis demo load\|remove` | vstavané demo údaje (fiktívna firma) |
| `denis erase --yes` | vyprázdni databázu od zariadení a histórie (DENIS zastavený; najprv urobte zálohu) |
| `denis tenant …`, `denis operator …` | tenanti a účty operátorov MSP, pozri [Viacnájomnosť](multi-tenancy.md) |
| `denis msp …`, `denis msp-link …` | vzdialení zákazníci a kľúč MSP, spojenie zákazníka s jeho MSP; pozri [Správu MSP](msp-management.md) |

### Prepínače `denis run` a `denis agent`

Stĺpec **Oba** hovorí, či prepínač prijíma aj `denis agent`. Kde sa nastavenie dá meniť aj v konzole, prepínač len nastaví
začiatočnú hodnotu. Prepínače označené *env* sa dajú zadať ako premenná prostredia (takže tajomstvo nezostane v zozname
procesov).

| Prepínač | Oba | Predvolené | Čo robí |
|---|---|---|---|
| `-i`, `--iface` | áno | rozhranie predvolenej trasy | rozhranie, ktoré sa monitoruje |
| `--mirror-iface` | áno | žiadne | rozhranie len na zachytávanie (zrkadlový port/SPAN switcha); opakovateľné; zapína `--flows` |
| `--mirror-subnet` | áno | žiadne | ďalšia podsieť považovaná za miestnu pre zrkadlový port; opakovateľné |
| `--capture-buffer-mib` *env* | áno | 32 na zrkadlách; na hlavnom rozhraní 4 s kruhom AF_PACKET, predvolená systémová s libpcap | buffer jadra pre zachytávanie v MiB, `MIB` alebo `IFACE=MIB`, 0-1024; opakovateľné; pozri [Zachytávací buffer](#zachytávací-buffer-na-rušnom-zrkadle) |
| `--capture-batch-ms` | áno | vypnuté | zrkadlové rozhrania prijímajú pakety v dávkach najviac po toľkých milisekundách (10-250) namiesto po jednom (s kruhom AF_PACKET: čas odovzdania čiastočne zaplneného bloku); pozri [Zachytávací buffer](#zachytávací-buffer-na-rušnom-zrkadle) |
| `--capture-workers` *env* | áno | `auto` (jeden worker) | zachytávacie workery na rozhranie čítané cez kruh AF_PACKET, `auto` alebo 1-8; na `run` ho prepíše Nastavenia → Zachytávanie → Spôsob zachytávania a workery (po reštarte); pozri [Zachytávacie workery](#zachytávacie-workery-jedno-rozhranie-čítané-viacerými-jadrami-procesora-linux) |
| `--capture-cpus` *env* | áno | `auto` (bez limitu) | jadrá procesora, ktoré smú používať zachytávacie vlákna na Linuxe, zoznam ako `0-3,8`; v prieniku s online jadrami, povolenými jadrami služby a množinou CPU hostiteľského pomocníka; zoznam zadaný tu **má prednosť** (`auto` nechá platiť) pred Nastavenia → Zachytávanie → Spôsob zachytávania a workery → Jadrá procesora, ktoré môže DENIS použiť; uplatní sa pri ďalšom štarte; pozri [Jadrá procesora pre zachytávanie](#jadrá-procesora-pre-zachytávanie) |
| `--capture-backend` *env* | áno | `afpacket` na Linuxe, `libpcap` inde | `afpacket`: na Linuxe kruh AF_PACKET, libpcap, keď sa neotvorí alebo stále zlyháva; `libpcap`: libpcap všade; na `run` ho prepíše Nastavenia → Zachytávanie → Spôsob zachytávania a workery (po reštarte); pozri [Zachytávací backend](#zachytávací-backend-kruh-af_packet-na-linuxe) |
| `--sweep-interval` | áno | 300 | sekundy medzi ARP sweepmi |
| `--rescan-interval` | áno | 1800 | minimum sekúnd medzi skenmi portov jedného hostiteľa |
| `--passive-only` | áno | vypnuté | nikdy nevysielať ARP, ICMP, TCP sondy (ani nižšie IPv6 objavovanie); nastavený prijímač [účtovania RADIUS](radius-accounting.md) stále počúva a odpovedá na záznamy, ktoré mu posielajú |
| `--no-capture` | áno | vypnuté | neotvárať žiadne zachytávanie (ani rozhranie, ani zrkadlový port) a nič neposielať (zapína `--passive-only`): pre test alebo skúšku na počítači, ktorý nesmie sledovať svoju sieť; konzola a ostatné úlohy bežia ako obvykle |
| `--flows` | áno | vypnuté | evidovať prevádzku do a zo siete mimo podsiete a dekódovať priemyselné protokoly |
| `--profile it\|ot` | áno | `it` | `ot` len počúva a zapína analýzu prevádzky; pozri [OT príručku](ot-guide.md) |
| `--active` | áno | vypnuté | s `--profile ot` povoliť jemný pomalý ARP sweep |
| `--exclude` | áno | žiadne | tento rozsah nikdy nepreverovať (opakovateľné); pasívne sa stále sleduje. S `--ipv6` nedostane zariadenie, ktorého adresa IPv4 je v rozsahu, ani sondu IPv6 a neposiela sa echo na všetky uzly. Zariadenie, ktoré DENIS pozná iba podľa adresy IPv6, sa vylúčiť nedá |
| `--no-extended-banners` | áno | vypnuté | nečítať bannery Telnet, MySQL/MariaDB, SMB a MSSQL |
| `--no-port-scan` | áno | vypnuté | neskenovať porty (a teda nečítať bannery); na `run` prepíše nastavenie konzoly ([Bezpečnostné nástroje](security-tools.md#prepínače-skenu-portov-a-pingu)) |
| `--no-ping` | áno | vypnuté | nepingovať hostiteľov, ktorí odpovedali na ARP sweep; na `run` prepíše nastavenie konzoly |
| `--ipv6` | áno | vypnuté | IPv6 Neighbor Discovery, identita cez mDNS, SSDP a DHCPv6 a aktívne IPv6 objavovanie; pozri [Pojmy](concepts.md#ipv6-voliteľné) |
| `--ipv6-subnet` | áno | žiadne | IPv6 prefix považovaný za miestny (opakovateľné); potrebné pre IPv6 toky a priemyselné dekódovanie |
| `--east-west` | áno | vypnuté | zaznamenávať prevádzku medzi dvoma miestnymi zariadeniami ako hrany vzťahov (na `run` prepíše nastavenie konzoly) |
| `--passive-dns` | áno | vypnuté | pamätať si mená, ktoré každé zariadenie vyhľadalo (na `run` prepíše nastavenie konzoly) |
| `--capture-names` | áno | vypnuté | čítať meno servera TLS (SNI) a hostiteľa a cestu obyčajných HTTP požiadaviek a porovnávať ich so zoznamami hrozieb; nič sa neukladá, query string sa odreže, iné hlavičky sa nikdy nečítajú (na `run` prepíše nastavenie konzoly) |
| `--ot-sv` | áno | vypnuté | dekódovať IEC 61850 Sampled Values, vzorkované na jeden rámec na prúd za sekundu (na `run` prepíše nastavenie konzoly, po reštarte) |
| `-l`, `--listen` | run | `127.0.0.1:8080` | adresa webovej konzoly (*env* `DENIS_LISTEN`) |
| `--db` | áno | `denis.db` / `denis-agent.db` | súbor databázy |
| `--data-dir` | run | priečinok databázy | zálohy, nahrané zálohy agentov, databáza GeoIP (*env* `DENIS_DATA_DIR`) |
| `--database-url` | run | žiadne (SQLite) | URL PostgreSQL; heslo len cez `DENIS_DATABASE_PASSWORD`; potrebuje build s PostgreSQL (*env* `DENIS_DATABASE_URL`). `DENIS_DATABASE_CA_FILE` (4.10.1, iba ako premenná prostredia): súbor PEM autority, ktorá podpísala certifikát databázového servera; `DENIS_PG_BIN_DIR` (4.10.1, to isté): priečinok s `pg_dump` a `pg_restore`; pozri [Vysokú dostupnosť](high-availability.md) |
| `--ingest-listen` | run | vypnuté | prijímať vzdialených agentov na tejto adrese |
| `--insecure-no-auth` | run | vypnuté | bez prihlásenia; len na vývoj, odmietnuté, ak konzola nie je na loopbacku a od 4.10.1 spolu s `--public-url`, `--allowed-host` alebo `--trusted-proxy`; každý takýto štart je v auditnom zázname (`auth.no_sign_in`) |
| `--public-url` | run | žiadne | adresa, ktorú ľudia píšu; viažu sa na ňu passkeys (*env* `DENIS_PUBLIC_URL`) |
| `--allowed-host` | run | žiadne | verejné meno hostiteľa, ktoré preposiela lokálny reverzný proxy (opakovateľné) (*env* `DENIS_ALLOWED_HOSTS`) |
| `--no-tls` | run | vypnuté | obyčajné HTTP, pre proxy ukončujúci TLS alebo SSH tunel (*env* `DENIS_NO_TLS`) |
| `--tls-name`, `--tls-dir`, `--tls-cert`, `--tls-key` | run | | mená vo vygenerovanom certifikáte, jeho priečinok, alebo vlastný certifikát a kľúč (*env* `DENIS_TLS_*`) |
| `--secure-cookies` | run | vypnuté | označiť session cookie `Secure` za TLS proxy (volá sa potom `__Host-denis_session`, operátora MSP `__Host-denis_operator`, 4.10.0) (*env* `DENIS_SECURE_COOKIES`, 4.10.1). DENIS pri štarte varuje, keď je konzola na obyčajnom HTTP dostupná zo siete bez neho |
| `--learning-minutes` | run | 1440 | ako dlho sa zariadenie alebo lokalita pozoruje, kým sa nové veci počítajú ako anomálie |
| `--min-score` | run | 30 | skóre nižšie sa zapisujú ako info, nevyvolávajú upozornenie |
| `--rule-weight RULE=WEIGHT` | run | žiadne | škáluje skóre pravidla (0 ho vypne); opakovateľné |
| `--bucket-secs`, `--min-volume-mb`, `--min-samples` | run | 300, 5, 12 | pravidlo objemu: dĺžka intervalu, najmenší posudzovaný, intervaly potrebné, kým sa základný profil považuje za dôveryhodný |
| `--hours-learning-days` | run | 7 | pravidlo nezvyčajných hodín: dni pozorovania pred posúdením denného vzoru |
| `--silent-minutes` | run | 120 | pravidlo stíchnutého zariadenia; potrebuje aktívne sweepy |
| `--retention-days` | run | 90 | mazať históriu staršiu než toto: vzorky trendov, upozornenia, incidenty, udalosti, spojenia, históriu akcií a portov switchov |
| `--threat-list` | run | žiadne | textový súbor známych zlých IPv4 adries a sietí; potrebuje `--flows` (*env* `DENIS_THREAT_LIST`) |
| `--webhook`, `--webhook-min-score` | run | žiadne, 60 | posielať upozornenia ako JSON (*env* `DENIS_WEBHOOK`) |
| `--syslog` | run | žiadne | posielať upozornenia ako syslog/CEF; len predvyplní nastavenie konzoly (*env* `DENIS_SYSLOG`) |
| `--openobserve-url`, `-org`, `-prefix`, `-interval` | run | žiadne, `default`, `denis`, 15 | export do OpenObserve; prihlasovacie údaje z `DENIS_OPENOBSERVE_USER` a `DENIS_OPENOBSERVE_PASSWORD` |
| `--license-file` | run | žiadne | podpísaná komerčná licencia (*env* `DENIS_LICENSE_FILE`) |
| `--no-update-check` | run | vypnuté | nikdy nekontaktovať GitHub kvôli novej verzii (*env* `DENIS_NO_UPDATE_CHECK`) |
| `--update-channel stable\|prerelease` | run | `stable` | ponúkať testerom aj predbežné verzie (beta / release candidates); voľba uložená v Nastaveniach má prednosť (*env* `DENIS_UPDATE_CHANNEL`); pozri [Aktualizácie](updates.md#predbežné-verzie-pre-testerov) |
| `--auto-security-updates on\|off` | run | žiadne | automaticky inštalovať bezpečnostné aktualizácie (stabilné vydania bežiacej minor línie); použije sa, kým si administrátor v konzole nevybral, tam uložená voľba má prednosť (*env* `DENIS_AUTO_SECURITY_UPDATES`); bez nej nová inštalácia začína so zapnutými a existujúcej sa to opýta; pozri [Aktualizácie](updates.md#automatické-bezpečnostné-aktualizácie) |
| `--auto-rollback on\|off` | run, agent | on | samo sa vrátiť na predchádzajúcu verziu, keď sa nová dvakrát nespustí (*env* `DENIS_AUTO_ROLLBACK`); `off` ponechá značku aktualizácie a poznámku a nič nespustí automaticky, pre operátorov, ktorí obnovujú ručne; pozri [Aktualizácie](updates.md#vypnutie-automatického-návratu) |
| `--update-repo` | run | projektový | `owner/repo`, z ktorého vydaní sa DENIS aktualizuje (*env* `DENIS_UPDATE_REPO`) |
| `--update-mirror` | run | `https://usedenis.com` | náhradný hostiteľ skúšaný len, keď GitHub nie je dostupný; prázdna hodnota náhradu ruší (*env* `DENIS_UPDATE_MIRROR`); pozri [Aktualizácie](updates.md#ak-github-nie-je-dostupný) |
| `--backup-upstream`, `--backup-upstream-token-env`, `--backup-upstream-ca`, `--backup-upstream-allow-plain-http` | run | žiadne, `DENIS_BACKUP_TOKEN`, žiadne, vypnuté | posielať zálohy tejto inštalácie MSP; pozri vyššie. Odmietnutá adresa sa zapíše do logu, ukáže na Stave a nič sa nepošle |
| `--report-to`, `--report-to-token-env`, `--report-to-interval`, `--report-to-ca`, `--report-to-allow-plain-http` | run | žiadne, `DENIS_REPORT_TOKEN`, 60, žiadne, vypnuté | posielať zariadenia a upozornenia MSP; pozri vyššie. Odmietnutá adresa, chýbajúci token a nepoužiteľný súbor CA sa zapíšu do logu a relay sa preskočí |
| `--no-msp-management` | run | vypnuté (`DENIS_NO_MSP_MANAGEMENT`) | žiadna vzdialená správa MSP v tomto procese, nech konzola hovorí čokoľvek; pozri [Správu MSP](msp-management.md) |
| `--no-msp-console-admin` | run | vypnuté (`DENIS_NO_MSP_CONSOLE_ADMIN`) | 4.10.0: administrátor konzoly nemôže vytvárať ani meniť technikov MSP (Nastavenia, MSP, Technici); menia sa len cez `denis operator` na tomto počítači. Pre MSP, ktorý chce, aby hostiteľ zostal jediným koreňom dôvery. Ukazuje sa v Stave; pozri [Správu MSP](msp-management.md#technici-4100) |
| `--master`, `--token`, `--master-ca`, `--master-ca-pem`, `--allow-plain-http`, `--id`, `--name`, `--site`, `--report-interval` | agent | `--report-interval` 15 | kam a ako agent hlási; pozri [Viac lokalít](#viac-lokalít-agenti). `--token` môže prísť z `DENIS_AGENT_TOKEN` |
| `--no-self-update` | agent | vypnuté | nikdy neprijať aktualizáciu z príkazu mastera; agent stále hlási svoju verziu (*env* `DENIS_AGENT_NO_SELF_UPDATE`); pozri [Aktualizáciu vzdialených agentov](updates.md#aktualizácia-vzdialených-agentov) |
| `--outbox-max-mb N` | agent | `512` | najviac disku, ktorý smú zabrať hlásenia čakajúce na master, v MiB (aspoň 64); po prekročení alebo po 72 hodinách sa najstaršie zahodia a masteru sa to oznámi (*env* `DENIS_AGENT_OUTBOX_MAX_MB`); pozri [Lokalita zbiera ďalej, aj keď je master preč](#lokalita-zbiera-ďalej-aj-keď-je-master-preč) |

`--industrial-decoding=false` (4.6.2) zastaví dekódovanie všetkých priemyselných protokolov (Modbus, S7, DNP3, IEC 104,
EtherNet/IP a ďalšie, GOOSE, PROFINET DCP Set, Sampled Values) v sieti, ktorá žiadne nemá; evidencia tokov, LLDP a CDP zostávajú.
Predvolene je zapnuté. Na `run` je to len predvolená hodnota: *Nastavenia → Zachytávanie → Sieťové rozhranie → Rozšírené →
Priemyselné protokoly* ju prepne okamžite; na `agent` je to jediný prepínač. Kým je vypnuté, Stav o tom ukáže jednu poznámku (s
odkazom na nastavenie), stavová odpoveď má `industrial_decoding: false` a `/metrics` má `denis_industrial_decoding 0`. Po 7
dňoch zachytávania bez priemyselného protokolu a priemyselného zariadenia karta *Priemyselné protokoly* a Stav navrhnú
vypnutie (jedno tlačidlo; DENIS ho sám nikdy nevypne; „Nechať zapnuté“ návrh odloží o 30 dní); pozri [OT príručku](ot-guide.md).

Niektoré ďalšie prepínače sú v `--help` vynechané. `--ot-l2=false` zastaví dekódovanie priemyselných protokolov vrstvy 2 (GOOSE,
PROFINET DCP Set); predvolene je zapnutý a existuje len ako únikový východ. `--update-mirror` je v tabuľke vyššie.
`--update-api-base` (*env* `DENIS_UPDATE_API_BASE`) a `--update-download-prefix` (*env*
`DENIS_UPDATE_DOWNLOAD_PREFIX`) menujú adresu API a adresu sťahovania servera GitHub Enterprise, ktorý
drží vydania `--update-repo`; inak ich nechajte tak.

## Podrobnosti z konzoly

Vysvetlenia, ktoré sa predtým vypisovali na obrazovkách konzoly. Konzola ukazuje krátku verziu za malým tlačidlom (i) pri
popisku, ktorý vysvetľuje; „Viac v dokumentácii“ v ňom vedie sem.

* Jeden riadok na lokalitu — miestna sieť a každý vzdialený agent, ktorého vidíte. Kliknutím na riadok otvoríte jeho zariadenia.
* Pri viac než pár agentoch je to zvyčajne jednoduchšie než kopírovať súbor CA na každý počítač: vložte ho ako jednu hodnotu, napr. DENIS_MASTER_CA_PEM, tam, kde už nasadzujete token každého agenta.
* Umožní iným agentom DENIS v iných sieťach hlásiť tejto inštancii cez internet alebo VPN. Pre samostatnú inštaláciu (bežný prípad) nechajte prázdne. Uloží sa tlačidlom Uložiť vyššie.
* S (auto) si DENIS rozhranie vyberie sám: to, ktoré nesie predvolenú trasu. Sami ho vyberte, len keď DENIS sleduje nesprávnu sieť.

<!-- source-sha256: af02933b901d5552e21b15966f3efa0f849a7dfedc140b41b4c06c1e07d4f223 -->
