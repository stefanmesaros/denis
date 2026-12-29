# Príjem syslogu

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/syslog-input.md).*

**Experimentálne** (4.8.0, predvolene vypnuté). DENIS môže prijímať riadky protokolov (syslog), ktoré vaše switche, firewally a linuxoví
hostitelia už posielajú, istý čas ich uchovávať, zobrazovať v zozname a vyvolať upozornenie, keď vybavenie **hlási** sériu
neúspešných prihlásení alebo zmenu konfigurácie. Na skutočnom vybavení sa zatiaľ nič neoverilo: vlastné testy DENIS posielajú riadky iba
z 127.0.0.1.

Ako isté je každé tvrdenie na tejto stránke:

* **zdokumentované**: hovorí to RFC alebo dokument výrobcu (s menom);
* **overené**: prečítané v zdrojovom kóde DENIS alebo skontrolované vlastnými testami DENIS na 127.0.0.1; na skutočnom vybavení iba vtedy, keď sú uvedené
  dátum, zariadenie a verzia (zatiaľ žiadne);
* **najlepší odhad**: ani jedno; ešte to treba skontrolovať na skúšobnom stole.

Táto stránka je o syslogu, ktorý **prichádza dnu**. Posielanie vlastných udalostí DENIS do SIEM je opačný smer a je opísané v
[Export a SIEM](export.md).

## Čo to je a čo nie

* **Riadok je hlásenie, nie pozorovanie.** Riadok syslogu je to, čo odosielateľ *hovorí*. DENIS to v sieti nevidel. Preto riadok
  nikdy nepridá, nezmení ani neoznačí zariadenie v inventári, nikdy nespraví zariadenie „videným“, nikdy nedokončí krok sprievodcu
  nastavením, nikdy sa nepočíta do licencie a nikdy nie je spúšťačom ani cieľom akcie (overené).
* **Upozorniť môže iba rozpoznaný riadok.** DENIS číta malú pevnú množinu tvarov riadkov (pozri *Rozpoznané vybavenie* nižšie). Iba
  riadok, ktorý niektorý z nich prečítal, dostane druh (prihlásenie zlyhalo, prihlásenie bolo úspešné, konfigurácia sa zmenila, linka aktívna, linka prerušená,
  použité práva správcu) a typované polia. Všetko ostatné sa uloží ako neprečítaný riadok: môžete ho zobraziť, vyhľadať a exportovať
  a nikdy sa neposudzuje (overené).
* **Používajú ho dve pravidlá**, obe experimentálne: [`syslog_login_failures`](detection-rules.md#syslog_login_failures-neúspešné-prihlásenia-hlásené-cez-syslog-potrebuje-vstup-syslog-experimentálne)
  (aspoň 10 neúspešných prihlásení nahlásených pre jedno zariadenie do 5 minút) a
  [`syslog_config_change`](detection-rules.md#syslog_config_change-zmena-konfigurácie-hlásená-cez-syslog-potrebuje-vstup-syslog-experimentálne)
  (drží sa, kým ho administrátor neprijme). Žiadne z nich nikdy nie je zdrojom automatickej akcie: reakcie pravidiel, automatické
  vynucovanie a Autopilot ho odmietnu s kódom `reported_evidence`. Človek môže z upozornenia stále konať ručne
  (overené).
* **Nikdy samo o sebe neupozorňuje:** neprečítaný riadok, pole závažnosti syslogu (odosielateľ môže napísať `emerg`), jedno neúspešné prihlásenie,
  linka aktívna a linka prerušená (ukladajú sa a zobrazujú; kolísanie patrí zdraviu portov cez SNMP), riadok nepriviazaný k žiadnemu zariadeniu ani
  odosielateľ, ktorý prestal posielať (to je varovanie na stránke Stav) (overené).
* **Hodiny odosielateľa sa nepoužívajú.** Čas v hlavičke riadku sa ukladá a nikdy sa nepoužíva: časy podľa RFC 3164 nemajú rok ani
  časové pásmo (zdokumentované) a hodiny vybavenia sa rozchádzajú. Každé okno a každé „kedy“ je čas, keď DENIS riadok prijal (overené).
* **Iba hlavná inštalácia.** Hosťovaní tenanti prijímač nemajú a ich konzola to uvádza; agent v 4.8.0 syslog neprijíma ani
  nepreposiela: vybavenie na lokalite agenta posiela hlavnému uzlu (cez WAN je rozumná voľba TLS) alebo na relay,
  ktorý preposiela (overené).
* **V 4.8.0 nie je:** riadky DHCP, VPN, asociácie Wi-Fi a prevádzky firewallu, riadky, ktoré by DENIS naučil čítať administrátor,
  zoznamy zrušených klientskych certifikátov, RELP ani spájanie riadkov o linke zo syslogu so zdravím portov.

## Nastavenie

*Sieť → Správy denníka → Nastavenie* (administrátor celej inštalácie; pred 4.9.0 to bolo *Nastavenia → Integrácie → Príjem syslogu* a `#settings/syslog-input` tam stále vedie). Karta *Správy* tej istej stránky zobrazuje riadky každému prihlásenému človeku: vidí lokality, ktoré smie čítať, a mená používateľov iba vtedy, ak mená vidieť smie (pravidlo *Sieť → Prihlásenia*). Všetko je aj v
[API](api.md#príjem-syslogu-cez-tls-480-experimentálne).

1. **Zvoľte adresu, na ktorej sa počúva.** Zostáva prázdna, kým si ju nezvolíte; formulár navrhne vlastnú adresu tohto počítača. Počúvanie na
   všetkých adresách (`0.0.0.0` alebo `::`) sa prijme, iba keď zaškrtnete *Počúvať na všetkých adresách* (overené).
2. **Zvoľte prenosy a ich porty.** Pri prvom zapnutí prijímača je zapnuté UDP; TCP a TLS sú vypnuté. Predvolené
   porty sú **5514** (UDP), **5514** (TCP) a **6514** (TLS; 6514 je port registrovaný pre syslog cez TLS, zdokumentované: RFC
   5425). Každý si môžete zmeniť (1 až 65535). Port TCP a port TLS sa musia líšiť (oba sú TCP). Port, ktorý má
   poslucháč samotného DENIS (konzola, pripojenie agentov, prijímač účtovania RADIUS na UDP), sa odmietne s menovaným
   poslucháčom. Port pod 1024 sa prijme s varovaním: služba nemá právo ho otvoriť, takže otvorenie sa
   odmietne, ak ho neudelíte (overené v jednotke služby; DENIS toto právo nepridáva).
3. **Uveďte odosielateľov.** Čítajú sa iba uvedení odosielatelia (pozri nižšie).
4. **Zapnite.** Zapnutie znova žiada vaše heslo; účet, ktorý sa prihlasuje cez jednotné prihlásenie alebo iba passkey, o heslo nežiada a namiesto toho potrebuje prihlásenie z posledných desiatich minút. Vypnutie je jeden krok bez neho.

Stav potom pre každý prenos ukazuje, či počúva. **Prenos, ktorý nevie otvoriť svoj port, sa zastaví sám; ostatné ďalej
prijímajú** a DENIS to skúša znova každých 5 sekúnd (overené).

### Odosielatelia

Položka odosielateľa je adresa alebo sieť (aspoň /8 pri IPv4, /32 pri IPv6, nikdy /0; najviac 64 položiek), lokalita, do
ktorej patrí, názov a druh:

* **Samotné zariadenie** (`device`): riadok sa priviaže k zariadeniu podľa **adresy odosielateľa** (práve jedno zariadenie lokality
  tú adresu teraz má). Názov hostiteľa v riadku sa uloží a zobrazí, ale na priviazanie sa nikdy nepoužije, pretože si ho zvolil odosielateľ.
* **Server záznamov, ktorý preposiela** (`relay`): adresa odosielateľa je relay; riadok sa priviaže podľa **názvu hostiteľa v
  jeho hlavičke**, porovnaného tak, ako DENIS porovnáva názvy inde (presne celý názov alebo krátky názov jedinečný na oboch stranách).

Vyhráva najšpecifickejšia položka, ktorá obsahuje adresu, takže položky sa môžu vnárať; tá istá sieť dvakrát sa odmietne. Riadok z
adresy, ktorá nie je uvedená, sa zahodí **skôr, než sa z neho prečíta jediný oktet**, a skôr, než sa začne TLS handshake; DENIS ho započíta a
posledných osem takých adries ukazuje na stránke Stav (overené). Položku možno označiť **Iba TLS**: jej riadky cez UDP a obyčajné TCP sa
zahodia a započítajú.

Riadok, ktorý nezodpovedá žiadnemu zariadeniu alebo zodpovedá viacerým, sa uloží bez zariadenia a započíta; Stav hlási, keď viac než polovica
riadkov odosielateľa nezodpovedá žiadnemu. Zariadenie, ktoré je členom iného, sa nahradí jeho primárnym. Priviazanie hovorí, ktoré zariadenie malo
adresu, **keď riadok prišiel**; neskôr sa nikdy neprehodnocuje (overené). Falšovaný datagram zvnútra uvedenej siete možno
priviazať k ľubovoľnému zariadeniu tej siete: preto tu na základe riadku nič nekoná.

## Tri porty a presmerovanie z 514

Mnohé zariadenia vedia posielať iba na port 514. Port 514 je pod 1024, takže ho DENIS neotvára. Na počítači s DENIS ho presmerujte na
port, na ktorom DENIS počúva. **Presmerovanie mení iba cieľový port; adresa odosielateľa zostáva**, takže zoznam odosielateľov
a priviazanie fungujú ďalej (zdokumentované: `redirect` v nftables a iptables je cieľový NAT; najlepší odhad, že to platí na
vašej distribúcii, overte cez `logger` nižšie).

```
# nftables (UDP 514 to 5514; repeat with tcp for TCP)
nft add table ip denis_syslog
nft 'add chain ip denis_syslog pre { type nat hook prerouting priority dstnat; }'
nft add rule ip denis_syslog pre udp dport 514 redirect to :5514

# iptables
iptables -t nat -A PREROUTING -p udp --dport 514 -j REDIRECT --to-ports 5514
```

Pravidlo urobte trvalým spôsobom, akým to robí vaša distribúcia. Alternatívou je relay: linuxový hostiteľ s rsyslog, ktorý
prijíma na 514 a preposiela do DENIS.

Na test z ľubovoľného linuxového hostiteľa (zdokumentované: `logger` z util-linux; `-T` je TCP):

```
logger -n <address of DENIS> -P 5514 -d "denis test"
logger -n <address of DENIS> -P 5514 -T "denis test"
```

Riadok sa ukáže v *Riadky syslogu* hneď, ak je odosielateľ uvedený. *Skúšobné riadky a nastavenia odosielateľa na skopírovanie* v konzole ukazujú
to isté s vyplnenou vašou adresou a portami.

## Ako sa riadky čítajú

* **Rámcovanie** (zdokumentované: RFC 5426, RFC 6587, RFC 5425): cez UDP je jeden datagram jedna správa. Cez TCP je rámec s *počtom
  oktetov* (`LEN SP MESSAGE`), keď je prvý oktet číslica, inak ukončený novým riadkom (ukončí ho aj NUL). **Cez TLS sa prijíma iba
  počítanie oktetov** (RFC 5425): TLS rámec, ktorý začína inak, zavrie spojenie. Na odosielateľovi nastavte počítanie oktetov
  (rsyslog: `TCP_Framing="octet-counted"`).
* **Formáty:** RFC 5424 a RFC 3164 tak, ako ich odosielatelia zapisujú. DENIS ukladá polia hlavičky (facility, severity, názov hostiteľa, názov
  aplikácie, id procesu, id správy) skrátené na dĺžky podľa RFC 5424 a pri rozpoznanom riadku typované polia.
* **Medze** (overené, `src/syslog_in/limits.rs`): zo správy sa číta najviac 8 192 oktetov a ukladá sa najviac 1 024
  znakov (dlhší riadok sa označí ako orezaný); TCP rámec, ktorý ohlási viac ako 65 536 oktetov, zavrie spojenie;
  najviac 64 TCP spojení a 64 TLS spojení, 8 na adresu a jedna položka odosielateľa najviac polovica z nich, keď je
  ich uvedených viac; 10 minút nečinnosti zavrie TCP alebo TLS spojenie (30 sekúnd pri takom, ktoré ešte nič
  neposlalo, kým je otvorená aspoň polovica spojení jeho položky); jedna položka odosielateľa smie posielať 1 000
  riadkov za sekundu (nárazovo 4 000) a celý prijímač 5 000 (20 000). **Nad rozpočtom sa riadky UDP zahadzujú a
  počítajú; TCP a TLS sa spomalia** (riadky drží vlastná vyrovnávacia pamäť odosielateľa), preto pri vyťaženom
  firewalle zvoľte TCP alebo TLS.

## Rozpoznané vybavenie

Tieto tvary riadkov číta sedemnásť deklarácií. Každá hovorí, ako si je jej autor istý, zvlášť pre **názov správy** (identifikátor
`%FACILITY-SEVERITY-MNEMONIC` alebo názov poľa) a zvlášť pre **text** okolo. **Nič nie je overené**: zo skutočného vybavenia sa zatiaľ
neprečítal žiadny riadok.

| Vybavenie | Tvar riadku | Druh | Názov | Text |
|---|---|---|---|---|
| Cisco IOS, IOS XE | `%LINK-3-UPDOWN: Interface X, changed state to up/down` | linka aktívna, linka prerušená | zdokumentované (sprievodcovia systémovými správami Cisco) | najlepší odhad |
| Cisco IOS, IOS XE | `%LINEPROTO-5-UPDOWN: Line protocol on Interface X, changed state to ...` | linka aktívna, linka prerušená | zdokumentované | najlepší odhad |
| Cisco IOS, IOS XE | `%SYS-5-CONFIG_I: Configured from ... by ...` | konfigurácia sa zmenila | zdokumentované | najlepší odhad |
| Cisco IOS, IOS XE | `%PARSER-5-CFGLOG_LOGGEDCMD: User:... logged command:...` (príkaz sa nikdy neukladá) | konfigurácia sa zmenila | zdokumentované | najlepší odhad |
| Cisco IOS, IOS XE | `%SEC_LOGIN-4-LOGIN_FAILED: ... [user: ...] [Source: ...]` | prihlásenie zlyhalo | zdokumentované | najlepší odhad |
| Cisco IOS, IOS XE | `%SEC_LOGIN-5-LOGIN_SUCCESS: ... [user: ...] [Source: ...]` | prihlásenie bolo úspešné | zdokumentované | najlepší odhad |
| MikroTik RouterOS | `login failure for user X from A via V` | prihlásenie zlyhalo | najlepší odhad | najlepší odhad |
| MikroTik RouterOS | `user X logged in from A via V` | prihlásenie bolo úspešné | najlepší odhad | najlepší odhad |
| MikroTik RouterOS | `<interface> link up` a `link down` | linka aktívna, linka prerušená | najlepší odhad | najlepší odhad |
| MikroTik RouterOS | `... changed by X`, `added by X`, `removed by X` | konfigurácia sa zmenila | najlepší odhad | najlepší odhad |
| FortiGate | key=value, `type="event" subtype="system" action="login" status="failed"` alebo `"success"` | prihlásenie zlyhalo, prihlásenie bolo úspešné | zdokumentované (referencia protokolov Fortinet) | najlepší odhad |
| FortiGate | key=value, `type="event" subtype="system" action="add"/"edit"/"delete"` s `cfgpath` (`cfgattr`, čo sa nastavilo, sa nikdy neukladá) | konfigurácia sa zmenila | zdokumentované | najlepší odhad |
| Linux (OpenSSH) | `Failed password for [invalid user] X from A port P` | prihlásenie zlyhalo | zdokumentované (zdrojový kód OpenSSH) | najlepší odhad |
| Linux (OpenSSH) | `Invalid user X from A` | prihlásenie zlyhalo | zdokumentované | najlepší odhad |
| Linux (OpenSSH) | `Accepted <method> for X from A` | prihlásenie bolo úspešné | zdokumentované | najlepší odhad |
| Linux (sudo) | `pam_unix(sudo:auth): authentication failure; ... ruser=...` | prihlásenie zlyhalo | zdokumentované (výstup PAM a sudo) | najlepší odhad |
| Linux (sudo) | `X : TTY=... ; PWD=... ; USER=... ; COMMAND=...` (príkaz sa nikdy neukladá) | použité práva správcu | zdokumentované | najlepší odhad |

Čo treba vedieť:

* Riadky Cisco `SEC_LOGIN` sa objavia, iba keď je zariadeniu povedané, aby ich zapisovalo (`login on-failure log`, `login on-success log`;
  zdokumentované). Člen stacku alebo niektoré vydania IOS zapisujú inú závažnosť alebo číslo switcha dovnútra názvu
  (`%LINK-SW1-3-UPDOWN`): takýto riadok sa **neprečíta** a uloží sa ako neprečítaný (overené).
* Meno používateľa v neúspešnom prihlásení Cisco sa ponechá, iba keď vyzerá ako meno používateľa (písmená, číslice a `._@-$`, najviac 64);
  Cisco zapisuje, čo bolo napísané do políčka mena, takže to môže byť heslo. Čokoľvek iné sa uloží ako `[unknown user]`. To isté
  platí pre používateľa v riadku `invalid user` v `sshd` (overené).
* Znenie u FortiGate a MikroTik sa medzi vydaniami líši. Kým sa neprečíta riadok z vášho vybavenia, považujte
  tiché pravidlo za „nič sa nezhodovalo“, nie „nič sa nestalo“.
* Názov aplikácie `sshd-session` (OpenSSH 9.8 a novšie) sa číta ako `sshd` (overené v testoch).
* Veta `sshd` sa počíta iba na začiatku správy: meno používateľa, ktoré napísal niekto cudzí, nemôže tvrdiť, že sa
  niekto prihlásil (4.10.1, overené v testoch).

## TLS a certifikáty

TLS sa zapína samostatne (predvolene vypnuté). Je to syslog cez TLS podľa **RFC 5425**: iba TLS 1.3 a 1.2, iba rámcovanie s počítaním
oktetov, bez obnovovania relácií (zdokumentované). Odosielateľ sa aj tak najprv posudzuje podľa adresy, skôr než sa začne akýkoľvek handshake.

* **Aký certifikát DENIS predkladá.** *Certifikát konzoly* (predvolený): ten, ktorý podáva konzola (vlastná miestna CA DENIS
  a certifikát pre názvy a adresy tohto počítača, alebo certifikát, ktorý ste nahrali pre konzolu, alebo
  súbory zadané cez `--tls-cert` a `--tls-key`). Sám sa obnovuje a DENIS ho každú hodinu číta znova. Keď je konzola
  spustená s `--no-tls`, žiadny nie je a TLS potom potrebuje *Môj vlastný certifikát*. *Môj vlastný certifikát*: nahráte reťazec
  (najprv certifikát servera) a jeho kľúč, oboje PEM, kľúč bez prístupovej frázy. DENIS skontroluje, že kľúč zodpovedá, že
  certifikát je práve platný, že to nie je certifikát CA a že kľúč je RSA aspoň 2048 bitov alebo EC P-256,
  P-384 alebo Ed25519. **Kľúč sa ukladá zapečatený a nie je v zálohe**: po obnovení zostane TLS vypnuté, Stav to oznámi a
  certifikát a kľúč nahráte znova (overené). Pole certifikátu prijíma iba certifikáty: súbor s reťazcom a
  kľúčom spolu sa odmietne (`key_in_certificate`); kľúč vložte do poľa kľúča. Z textu certifikátu sa ukladajú iba jeho
  bloky `CERTIFICATE` (overené testami).
* **Ako mu odosielateľ dôveruje.** Dajte odosielateľovi CA DENIS (stránka *Certificates* v konzole ju ponúka na stiahnutie) alebo pri
  vlastnom certifikáte CA svojej firmy. Odosielateľ, ktorý si pripína odtlačok, si môže z karty skopírovať
  SHA-256 odtlačok certifikátu.
* **Klientske certifikáty (voliteľné).** Predvolene sa *nežiadajú*: TLS potom poskytuje dôvernosť a dokazuje DENIS
  odosielateľovi, a odosielateľ sa stále posudzuje podľa adresy. *Vyžadované*: odosielateľ musí predložiť certifikát,
  ktorý sa reťazí k jednému z certifikátov CA, ktoré vložíte (najviac 8), **alebo** ktorého SHA-256 odtlačok uvediete
  (najviac 64). Vyžadované s oboma zoznamami prázdnymi sa odmietne. Certifikát po platnosti sa odmietne; uvedená CA,
  ktorej platnosť medzitým skončila, zostane v zozname a inú zmenu nezdrží (od 4.10.1). Riadok, ktorý prišiel cez TLS
  od odosielateľa, ktorý preukázal certifikát, sa zobrazí ako „odosielateľ preukázal svoj certifikát“. **Stále je to
  nahlásený riadok**: pravý odosielateľ sa môže mýliť alebo byť ovládnutý.
* **Žiadny zoznam zrušených certifikátov.** Ak chcete prestať dôverovať certifikátu, odstráňte jeho CA alebo odtlačok. Uloženie zoznamu CA ho *nahradí* a
  DENIS texty CA späť neukazuje, takže znova vložte každú CA, ktorú stále chcete.
* **Medze.** Najviac 16 handshakov naraz, jedna položka odosielateľa najviac polovica z nich, keď je ich uvedených
  viac, 10 sekúnd na handshake. Neúspešné handshaky sa počítajú podľa dôvodu (žiadny klientsky certifikát, neznáma CA,
  odtlačok neuvedený, vypršaný, protokol, vypršanie času, limit) a Stav varuje od 10 za hodinu.
* **Blok rsyslog pre odosielateľa** je v konzole (*Skúšobné riadky a nastavenia odosielateľa na skopírovanie*). Je zdokumentovaný pre `omfwd` v rsyslog
  so stream driverom `gtls` a so skutočným rsyslog sa voči tomuto prijímaču **neskúšal**.

## Súkromie a začierňovanie

* **Pred uložením sa tajomstvá zamaskujú.** Riadok prečítaný rozpoznávačom si ponechá svoje pevné časti a skontrolované polia; všetko
  ostatné a každý neprečítaný riadok prejde cez začierňovač: hodnoty za slovami ako `password`, `secret`, `key`, `community`,
  `psk`, `pre-shared-key`, `passphrase`, `key-string` a `enable`, hodnoty `Authorization`, tvary `key=`, známe predpony
  kľúčov a dlhé reťazce podobné tokenom sa zmenia na `[redacted]`. Riadiaci znak medzi slovom a jeho hodnotou (nový riadok uložený
  ako `\x0a` alebo `#011` od rsyslog pre tabulátor) ich oddeľuje tak ako medzera. Začierňovanie prebieha na o niečo viac než uložených
  1 024 znakoch a skrátenie nasleduje po ňom, takže token cez koniec sa začierni celý. Nadmerné začierňovanie sa akceptuje
  (overené testami; presné slová sú v zdrojovom kóde).
* **Nikdy sa neukladá:** príkaz z akéhokoľvek riadku, prečítaného aj neprečítaného: všetko za `COMMAND=` (sudo) alebo
  `logged command:` (Cisco) sa zmení na `[not stored]`; hodnota `cfgattr` u FortiGate; používateľ neplatného
  používateľa (z sshd a od 4.10.1 aj prihlásenie FortiGate s `reason="name_invalid"`) (overené testami).
* **Riadiace a smerové znaky** sa ukladajú ako viditeľné escape sekvencie (`\x1b`, `\u202e`) a konzola vykresľuje
  každý riadok ako text, nikdy ako HTML. Spätná lomka, ktorú odosielateľ napísal pred niečím, čo by sa čítalo ako
  takáto sekvencia, sa zdvojí (4.10.1), aby sa dali rozlíšiť; každá iná spätná lomka zostane, ako prišla. Text riadku
  sa **nikdy nezapisuje do vlastného protokolu DENIS**, do riadku auditu, chybovej odpovede ani diagnostického balíka
  (overené). Surový text riadku nikdy nejde do promptu pre AI.
* **Mená používateľov.** Kto smie vidieť meno používateľa, určuje nastavenie účtovania RADIUS (*kto vidí mená používateľov*, predvolene editor).
  API token a vzdialený technik MSP nikdy. Pre nich konzola a API zobrazujú používateľa ako **skryté**
  (`identity_hidden: true`), meno sa v texte nahradí `[hidden]` a textové vyhľadávanie meno nezhoduje (overené).
  Ich vyhľadávanie číta kópiu textu každého riadku, ktorú DENIS ukladá s už nahradeným menom (4.8.0, schéma V81), nikdy
  text s menom, takže uhádnuté meno nič nenájde a stránka výsledkov sa kvôli menu nikdy neskráti. Čo to
  skrýva a čo nie:
  * **Skryté:** meno používateľa, ktoré rozpoznávač prečítal z riadku (pole `user`), všade, kde sa v texte riadku
    vyskytne ako celé slovo, bez ohľadu na veľkosť písmen (od 4.10.1; riadok uložený predtým sa prehľadáva tak, ako
    bol uložený). Vyhľadanie `[hidden]` nájde takéto riadky.
  * **Neskryté:** meno v riadku, ktorý žiadny rozpoznávač neprečítal, meno v rozpoznanom riadku, ktoré nie je v jeho poli `user` (napríklad
    druhý účet menovaný v správe alebo názov hostiteľa, ktorý obsahuje meno osoby), a polia odosielateľ, hostiteľ
    a program. Sú to texty ako každé iné a vyhľadávajú sa a zobrazujú tak, ako sú.
  * **Riadky uložené pred V81** kópiu ešte nemajú. Hodinový prechod retencie ju dopĺňa po dávkach (do 200 000 riadkov
    za hodinu), najnovšie prvé. Kým ju riadok nemá, vyhľadávanie niekoho, kto mená vidieť nesmie, ho nájde, iba keď z neho DENIS
    neprečítal žiadne typované polia; riadok s typovanými poľami sa z jeho vyhľadávania vynechá, nezobrazí sa s menom.
  Neúspešné prihlásenie si ponechá meno, ktoré bolo napísané, a to je niekedy heslo napísané do výzvy na meno.
* **Text upozornenia** nesie iba skontrolované polia (rozhranie, ako, vzdialená adresa), nikdy surový text syslogu a **nikdy meno
  používateľa**: upozornenie sa dostáva k API tokenom, technikovi MSP, do oznámení, exportu do SIEM, promptov AI a MCP. Upozornenie hovorí
  „menovaný používateľ“ a počíta mená (`user_count`); riadky za ním (`message_ids`) otvorte, aby ste videli kto, podľa pravidla
  vyššie (overené testami).

## Uchovávanie riadkov a orezávanie

* **Ako dlho, koľko.** Riadky sa predvolene uchovávajú **7 dní** a najviac **500 000** riadkov. Oboje si môžete
  nastaviť: 1 až 90 dní, 10 000 až 5 000 000 riadkov. Keď sa prekročí doba, najstaršie riadky idú prvé. Nad stropom
  riadkov idú prvé najstaršie riadky tej položky odosielateľa, ktorá drží viac než svoj podiel (4.10.1; jej podiel:
  strop delený počtom položiek, ktoré majú riadky, najmenej 10 000), potom najstaršie zo všetkých: odosielateľ, ktorý
  zaplavuje alebo ktorého UDP adresu niekto falšuje, vytlačí vlastné riadky, nie riadky ostatných. Strop riadkov sa
  drží pri príchode: keď je tabuľka o viac než 10 000 riadkov nad stropom, prijímač hneď po uložení maže riadky v
  tomto poradí po dávkach 10 000 (každá v jednej transakcii), takže aj to najviac, čo prijímač prijme (5 000 riadkov
  za sekundu), udrží tabuľku v rámci stropu plus asi 10 000 riadkov. Hodinový prechod retencie odstráni zvyšok nad
  stropom a po uplynutí obdobia až do konca, najviac 10 minút na prechod (overené testami).
* **Nikdy plný disk.** Kým má disk databázy menej ako 1 GiB voľných (absolútny limit; varovanie o disku v Stave prichádza skôr, aj pri
  menej ako 10 % voľných, takže veľký disk s 10 % voľného miesta ďalej ukladá), prijímač neukladá nové riadky: zahodia sa a započítajú ako *nepodarilo sa uložiť*
  (`syslog_in_store_failing` v Stave, vedľa varovania o disku), a ukladá ich znova, keď je miesto (kontroluje sa každých 10
  sekúnd). Na PostgreSQL sa disk servera z DENIS nedá zistiť, takže tam tabuľku drží iba strop riadkov.
* **Aká veľká.** Asi 700 bajtov na riadok je **najlepší odhad**, ktorý DENIS používa, kým je tabuľka prázdna. Potom zmeria
  uložený text 1 000 najnovších riadkov a pridá pevných 250 bajtov na ostatné stĺpce a štyri indexy (najlepší odhad; na veľkej
  tabuľke zatiaľ nemerané). Karta ukazuje odhad pri strope oproti voľnému miestu na disku databázy a
  varuje, keď je to viac ako **20 %** z neho (varovanie, nie odmietnutie). Na PostgreSQL sa disk servera z
  DENIS nedá zistiť a karta to uvádza.
* **Zníženie ktorejkoľvek hodnoty maže riadky.** Pred uložením vám konzola povie koľko (*„123,456 syslog lines will be
  deleted. This cannot be undone.“*, zmaže sa 123 456 riadkov syslogu, nedá sa to vrátiť späť) a vy to potvrdíte a
  znova zadáte heslo. DENIS potom maže po dávkach 10 000, každá v jednej transakcii, takže veľké orezanie nikdy
  nezablokuje databázu na dlho; jeden riadok auditu zaznamená dôvod, počet (od 4.10.1 aj po reštarte uprostred mazania) a kto. Zvýšenie hodnoty nepotrebuje
  potvrdenie, a kým DENIS ešte maže, zastaví sa na zvýšenej hodnote (od 4.10.1): čo sa ešte nezmazalo, zostane.
* **Zálohy a obnovenie.** Riadky sú v databáze, a teda aj v zálohe; zapečatený kľúč vášho vlastného certifikátu nie (pozri
  vyššie). Tabuľku vytvára schéma V80; návrat je opísaný v [Prevádzka › Návrat z V80](operations.md#návrat-z-v80).

## Stav

Stránka Stav má riadok *Príjem syslogu* (Monitorovanie) so stavom každého prenosu, údajmi za poslednú hodinu a každým varovaním;
varovania sú aj v Problémoch. Každé hovorí, čo sa stratilo a kde to zmeniť.

| Kód | Kedy | Čo to znamená |
|---|---|---|
| `syslog_in_port_busy` | prenos nevie otvoriť svoj port, používa ho iný program | cez ten protokol sa nič neprijíma; ostatné ďalej prijímajú. Zvoľte iný port alebo zastavte druhý program |
| `syslog_in_port_denied` | systém port odmietne (pod 1024 bez oprávnenia) | zvoľte 1024 alebo vyšší, alebo presmerujte 514 (vyššie) |
| `syslog_in_listen_failed` | akýkoľvek iný dôvod | dôvod je v texte |
| `syslog_in_unknown_sender` | aspoň 10 riadkov alebo spojení z neuvedených adries za poslednú hodinu | zahodené bez prečítania; uveďte vybavenie alebo mu zastavte posielanie (rada) |
| `syslog_in_rate_limited` | riadky UDP nad rozpočtom odosielateľa | stratené; posielajte cez TCP alebo posielajte menej |
| `syslog_in_queue_full` | front do databázy bol plný | stratené; databáza môže byť príliš pomalá |
| `syslog_in_store_failing` | riadky sa nepodarilo uložiť alebo na ne zastavenie nepočkalo | stratené; pozrite varovania databázy |
| `syslog_in_sender_silent` | položka, ktorá posielala za posledných 7 dní, neposlala 24 hodín nič | skontrolujte vybavenie (rada) |
| `syslog_in_unbound` | viac než polovica riadkov odosielateľa nezodpovedá žiadnemu zariadeniu | uložené bez zariadenia, nemôžu upozorniť; skontrolujte lokalitu a druh položky (rada) |
| `syslog_in_near_cap` | 90 % stropu riadkov | zvýšte strop alebo skráťte históriu (rada) |
| `syslog_in_disk` | odhad pri strope je nad 20 % voľného miesta na disku | znížte strop alebo uvoľnite miesto (rada) |
| `syslog_in_conn_limit` | spojenia sa odmietli, pretože ich bolo otvorených priveľa | hľadajte odosielateľa, ktorý spojenia otvára a nezatvára |
| `syslog_in_tls_handshakes` | aspoň 10 neúspešných handshakov za poslednú hodinu | podľa dôvodu; pozri TLS vyššie |
| `syslog_in_tls_cert_expiring` | váš vlastný certifikát končí do 30 dní | nahrajte nový (certifikát konzoly sa obnovuje sám); vypršaný zastaví prenos TLS, aj počas behu (jeho stav je *nemôže prijímať*, `certificate_expired`, kým ho uloženie nenahradí) |
| `syslog_in_tls_no_key` | chýba zapečatený kľúč (po obnovení) | TLS sa nespustí; nahrajte certifikát a kľúč znova |
| `syslog_in_tls_client_ca_expiring` | klientska CA končí do 30 dní | nahraďte ju |

`/metrics` pridáva počítadlá `denis_syslog_in_received_total`, `denis_syslog_in_dropped_total{reason}`,
`denis_syslog_in_stored_total`, `denis_syslog_in_recognised_total`, `denis_syslog_in_queue_depth`,
`denis_syslog_in_connections{transport}`, `denis_syslog_in_tls_handshakes_total{result}`, `denis_syslog_in_listening{transport}`
a `denis_syslog_in_rows`, kým sa vstup používa. Kým je vypnutý a nie je uvedený žiadny odosielateľ, neposiela sa nič.

## Riešenie problémov

* **Nič neprichádza.** Stav: hlási každý prenos *prijíma*? Je odosielateľ uvedený s adresou, z ktorej riadok naozaj
  prichádza (za NAT je to adresa NAT)? Nie je medzi nimi firewall? Skúste `logger` zo siete odosielateľa. Karta
  *Addresses that sent but are not listed* (adresy, ktoré posielali, ale nie sú uvedené) menuje adresu, ktorá to skúšala.
* **Riadky prichádzajú, ale nič neupozorňuje.** Neprečítaný riadok nikdy neupozorní. Pozrite zoznam s *Iba riadky, ktoré prečítal rozpoznávač*; ak
  tam riadok je ako neprečítaný, znenie vášho vydania nie je to, ktoré DENIS číta (pozri *Rozpoznané vybavenie*). Riadok nepriviazaný k
  žiadnemu zariadeniu tiež nemôže upozorniť: skontrolujte lokalitu a druh položky.
* **Všetko je „nepriviazané k žiadnemu zariadeniu“.** Pri vybavení, ktoré posiela samo, musí byť adresa tá, ktorú DENIS pre zariadenie pozná;
  pri relay musí názov hostiteľa v riadku zodpovedať názvu zariadenia.
* **Pravidlo sa spustilo, ale používateľ sa zobrazuje ako skryté.** Upozornenie používateľa nikdy nemenuje; otvorte jeho riadky. Ak ukazujú používateľa ako
  skrytého, vaša rola je pod nastavením pre mená používateľov, alebo ste použili API token.
* **Uloženie sa odmieta.** Každé odmietnutie nesie stabilný `code` (zoznam je v [API](api.md#príjem-syslogu-cez-tls-480-experimentálne)): napríklad
  `syslog_in_port_used_by_denis` (s poslucháčom), `syslog_in_loop` (adresa a port počúvania sú cieľom
  vášho vlastného exportu do SIEM), `syslog_in_trim_not_confirmed` (s počtom), `syslog_in_tls_no_certificate`,
  `syslog_in_tls_no_key`, `syslog_in_tls_bad_certificate` (s dôvodom, napríklad `key_mismatch` alebo `expired`).
* **Odosielatelia cez TLS sa nevedia pripojiť.** Skontrolujte počty neúspešných handshakov podľa dôvodu na karte a v Stave: *žiadny klientsky certifikát* a
  *neznáma CA* znamenajú, že certifikát alebo dôvera odosielateľa sú nesprávne; *protokol* často znamená, že odosielateľ hovorí na port TLS
  obyčajným TCP alebo posiela rámcovanie s novým riadkom.
* **Po obnovení je TLS vypnuté.** Zapečatený kľúč nebol v zálohe; nahrajte certifikát a kľúč znova.

## Limity

* Experimentálne: predvolene vypnuté a riadok je tvrdenie, nie pozorovanie.
* UDP nemá prihlásenie (zdokumentované: RFC 5426, RFC 3164). Ktokoľvek, kto vie posielať z uvedenej siete, môže napísať akýkoľvek riadok; uvádzajte iba
  adresy, ktoré posielajú, kde to vybavenie vie, používajte TCP alebo TLS a prečítajte si [Bezpečnosť](security.md#vstup-syslog-experimentálny).
* Jeden prijímač pre inštaláciu, na vedúcom uzle dvojice (najlepší odhad, že to stačí; na dvojici neskúšané).
* Najviac 64 odosielateľov, 8 certifikátov klientskych CA a 64 klientskych odtlačkov.
* Riadky sa uchovávajú najviac 90 dní a 5 000 000 riadkov.
* Zoznam ukazuje najviac 500 riadkov na stránku a export CSV najviac 50 000 riadkov (10 000 s API tokenom), zapisovaných po 500; textové vyhľadávanie siaha najviac 7 dní dozadu.

<!-- source-sha256: d9c1e8e105885eb8971eaafac6f0b03bd458f639af633dc77f0cdb8352fef218 -->
