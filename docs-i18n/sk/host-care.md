# Starostlivosť o počítač (experimentálne)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/host-care.md).*

DENIS sa vie postarať o linuxový počítač, na ktorom beží, cez malú samostatnú službu, **pomocníka hostiteľa**. Sám
DENIS nikdy nebeží ako root a nikdy nedostane právo počítač meniť: môže iba pomocníka hostiteľa cez jeden miestny
socket požiadať o jednu z pevného zoznamu operácií. Pomocník hostiteľa nespúšťa žiadny text príkazu, žiadny shell a
žiadne meno unit, cestu ani názov balíka, ktorý by si vybral volajúci.

Táto stránka opisuje, čo verzia 4.8.0 ukladá na disk, čo o pomocníkovi hostiteľa hovorí sám DENIS, a prvé
operácie: **aktualizácie operačného systému** (pozrieť zoznam, obnoviť zoznam balíkov, nainštalovať zaškrtnuté
bezpečnostné aktualizácie; Ubuntu a Debian), **reštarty** služby DENIS a počítača a **CPU, ktoré DENIS smie
používať**, **strážený automatický reštart**, **kto smie žiadať cez MSP**, **zmenu adresy správy** s cestou späť a
**vypnutie počítača**. Každá operácia, ktorá mení počítač, je experimentálna: predvolene vypnutá a možná iba, kým je
zapnutý prepínač „Starostlivosť o počítač“. Konzola ich ukazuje v **Nastavenia, Tento počítač** (nižšie); odpovede
sú v [API](api.md).

## Čo inštalátor uloží na disk

Na stroji so systemd (Ubuntu, Debian a ďalšie distribúcie so systemd) `install.sh` od vydania 4.8.0 zapisuje aj:

| Cesta | Čo to je |
|---|---|
| `/usr/local/libexec/denis/denis-host-helper` | kópia práve overeného programu vo vlastníctve roota (režim 755). Je oddelená od `/usr/local/lib/denis/denis`, ktorý patrí servisnému používateľovi DENIS, aby sa DENIS mohol sám aktualizovať; aktualizácia DENIS sa kópie pomocníka hostiteľa nikdy nedotkne. Opätovné spustenie `install.sh` ju nahradí. |
| `/etc/systemd/system/denis-host-helper.socket` | socket `/run/denis-host-helper/helper.sock`, vlastník root, skupina `denis`, režim 0660 |
| `/etc/systemd/system/denis-host-helper.service` | samotný pomocník hostiteľa, spúšťaný iba jeho socketom, ako root, s vlastným stavovým priečinkom `/var/lib/denis-host-helper` (režim 0700) |
| `/etc/systemd/system/denis-host-helper-revert.service` | (4.8.0 E8) tretia cesta späť pri zmene adresy správy: pri ďalšom štarte počítača, pred spustením siete, vráti staré sieťové nastavenia, kým zmena ešte čaká. Nerobí nič, ak neexistuje `/var/lib/denis-host-helper/address/pending.json`; pomocník hostiteľa ju zapína iba, kým zmena čaká |

Unit sú **vypnuté**: inštalátor ich nezapína ani nespúšťa a nerobí to nič v DENIS. Na OpenRC (Alpine) a s
`--no-service` sa nič z toho nezapíše.

## Zapnutie a vypnutie

Na zapnutie treba na počítači root, jeden príkaz a žiadny reštart DENIS:

```
sudo systemctl enable --now denis-host-helper.socket
```

Vypnutie:

```
sudo systemctl disable --now denis-host-helper.socket denis-host-helper.service
```

Zapnutý pomocník hostiteľa odpovie svojou verziou, zoznamom operácií a zoznamom úloh; nič nezmení, kým v DENIS nie
je zapnutá „Starostlivosť o počítač“ a človek nepožiada s heslom o jednu operáciu.

## Kto ho smie používať

* Socket môže otvoriť iba root a členovia skupiny `denis` (režim 0660).
* Pri každom spojení sa pomocník hostiteľa opýta jadra, kto volá, a obslúži iba servisného používateľa DENIS (alebo
  roota) z procesu služby DENIS (`denis.service`). Každý iný je odmietnutý skôr, než sa prečíta požiadavka.
* Požiadavka má najviac 64 KiB, musí prísť do 10 sekúnd a dekóduje sa prísne: neznáma operácia alebo neznáme pole
  sa odmietne, nikdy neignoruje. Naraz sú otvorené najviac štyri spojenia.
* Pomocník hostiteľa nikdy neverí svojmu prostrediu: berie iba socket, ktorý mu odovzdá systemd, a kontroluje, že
  je to socket vyššie.

## Úlohy

Každá operácia, ktorá zmení počítač, je **úloha** s trvalým id. Pomocník hostiteľa si vedie vlastný záznam 200
najnovších úloh v `/var/lib/denis-host-helper/jobs/` (jeden súbor na úlohu, zapísaný celý alebo vôbec), takže DENIS
nájde výsledok úlohy po stratenom spojení alebo po vlastnom reštarte. Opätovná požiadavka s rovnakým id odpovie už
vytvorenou úlohou; druhú nikdy nespustí.

## Čo o ňom DENIS hovorí

DENIS sa na pomocníka hostiteľa pozerá bez akéhokoľvek vlastného práva: súbory, ktoré smie čítať každý používateľ,
a jedno `hello` cez socket. Robí to každých 30 sekúnd, kým sa pýta stránka, a inak každých 5 minút, a pri zmene
stavu zapíše jeden auditný záznam (`host.helper.state`, z a na). Po spustení príkazu sa od človeka nič nechce: stav
sa zmení sám.

| Stav | Ako to DENIS pozná | Ďalší krok |
|---|---|---|
| `not_available` (dôvod `not_linux`, `container` alebo `no_systemd`) | nie je to Linux; kontajner (`/.dockerenv`, `/run/.containerenv`, názov kontajnera v `/proc/1/cgroup`); bez systemd (OpenRC) | žiadny: v DENIS nič nechýba |
| `not_installed` | žiadny unit súbor v `/etc/systemd/system` ani `/usr/lib/systemd/system` | spustite inštalátor znova ako root; zachová dáta a nastavenia a uloží pomocníka hostiteľa na disk, vypnutého |
| `installed_off` | unit súbor je; socket chýba alebo na ňom nič nepočúva | `sudo systemctl enable --now denis-host-helper.socket` (takto začína každá inštalácia, nie je to chyba) |
| `not_answering` (dôvod `no_answer` alebo `bad_answer`) | socket prijme, ale do 5 sekúnd nepríde platná odpoveď na `hello`, skúšané 3-krát | `systemctl status denis-host-helper.socket denis-host-helper.service` |
| `not_answering` (dôvod `not_allowed` alebo `refused`) | socket nevpustí servisného používateľa DENIS alebo pomocník hostiteľa neprijme volajúceho | `id denis; ls -l /run/denis-host-helper/helper.sock`; opätovné spustenie inštalátora zapíše unit nanovo |
| `running` | `hello` odpovedalo verziou protokolu, ktorou hovorí DENIS | žiadny; starší pomocník hostiteľa sa ukáže s tým, čo mu chýba, a inštalátor ho aktualizuje. Od 4.10.1 sa pomocník hostiteľa starší ako tento DENIS označí za starší aj vtedy, keď ponúka všetko: aktualizácia DENIS ho nevymení, takže čo sa v ňom odvtedy opravilo, chýba, kým root nespustí inštalátor znova |
| `cannot_tell` | zlyhala samotná kontrola (priečinok unit sa nedá čítať, neočakávaná chyba) | príkaz na zistenie stavu; nič sa nepredpokladá a od pomocníka hostiteľa, o ktorom DENIS nevie povedať, sa nič nežiada |

Príkaz sa ukazuje iba miestnemu správcovi celej inštalácie; operátorovi MSP sa povie, že to musí urobiť niekto s
rootom na počítači zákazníka.

DENIS odpovedi pomocníka hostiteľa nikdy neverí tak, ako príde: odpoveď má najviac 64 KiB, musí prísť včas, musí
pomenovať požiadavku, na ktorú odpovedá, a každé pole, ktoré DENIS číta, sa kontroluje na typ, tvar a dĺžku. Pole,
ktoré pridá novší pomocník hostiteľa, sa ignoruje; čokoľvek iné, čo nesedí, sa počíta ako „neodpovedá“.

## Prepínač „Starostlivosť o počítač“

Jeden prepínač pre celú inštaláciu (`host.care.lab`), vypnutý, kým ho správca celej inštalácie nezapne na vlastnej
konzole zákazníka: pomocník hostiteľa musí odpovedať a žiada sa napísaná fráza `look after <host name>` a heslo.
Vypnutie potrebuje heslo, zruší každú naplánovanú úlohu na hostiteľovi a vypne automatický reštart (nižšie) v
pomocníkovi hostiteľa. Obe sa zapisujú do auditného záznamu (`host.gate`; automatický reštart aj
`host.auto_restart.set` s dôvodom `gate_off`). Keď pomocník hostiteľa v tej chvíli neodpovie, odpoveď to povie
(`auto_restart: still_on`), konzola varuje a DENIS sa pomocníka hostiteľa pýta znova pri každom prechode, kým je
prepínač vypnutý. Čítanie (stav, úlohy na hostiteľovi) prepínač nepotrebuje; každá operácia, ktorá počítač mení,
áno, a pri vypnutom prepínači je vypnutý aj automatický reštart. Vypnutie automatického reštartu je cesta späť a
potrebuje iba heslo, nie prepínač. MSP prepínač nikdy nemôže zmeniť.

## Úlohy na hostiteľovi v DENIS

Okrem vlastného záznamu pomocníka hostiteľa DENIS uchováva jeden riadok na úlohu na hostiteľovi (`host_jobs`) s
vlastným číslom (`hj_` a 16 znakov), podľa ktorého človek nájde úlohu z ľubovoľnej relácie, po akomkoľvek stratenom
spojení alebo reštarte. DENIS najprv zapíše svoj riadok, potom sa pýta. Úloha je `scheduled`, `sent`, `running`,
`succeeded`, `failed`, `refused`, `cancelled`, `waiting_confirmation` alebo `reverted` a každá zmena sa kontroluje
proti jednej pevnej tabuľke povolených zmien, zapísanej v tej istej transakcii ako jej auditný záznam
(`host.job.requested`, `host.job.refused`, `host.job.started`, `host.job.ended`).

**Nedá sa určiť.** Keď DENIS poslal požiadavku a odpoveď stratil (stratené spojenie, reštart samotného DENIS), úloha
je `unknown`: nie je hotová a nezlyhala. Pri spustení DENIS a každú minútu, kým je úloha otvorená, sa DENIS opýta
záznamu pomocníka hostiteľa podľa id požiadavky a posunie riadok podľa toho, čo nájde. Stratenú požiadavku nikdy sám
neposiela znova, takže požiadavka, ktorej kontroly zastarali, nemôže bežať neskôr. Úloha, ktorú pomocník hostiteľa
preukázateľne nikdy nedostal (nie je v jeho zázname a bola by tam, keby vznikla), skončí ako `refused` s dôvodom
`helper_never_received`; úloha, o ktorej DENIS nevie povedať, ostane `unknown` s dôvodom: pomocník hostiteľa
neodpovedá, alebo odpovedá a o úlohe nemá záznam (`helper_record_lost`). Po 30 dňoch sa DENIS na takú úlohu prestane
pýtať. Zmena adresy správy, ktorá čaká na potvrdenie, sa zmení na `unknown` aj vtedy, keď o nej pomocník hostiteľa
nemá záznam 15 minút po čase na potvrdenie; od tej chvíle už nebráni tomu, aby sa požiadalo o inú zmenu. Keď počítač
dostal iné meno hostiteľa, jeho naplánované úlohy so starým menom sa odmietnu a odoslané sa zmenia na `unknown`
(`computer_renamed`); robí sa to pri štarte DENIS, a nie v dvojici dvoch počítačov, kde druhé meno patrí druhému
počítaču. Jediné opakovanie požiadavky je v rámci samotnej požiadavky, hneď po stratenej odpovedi, s rovnakým id
požiadavky a iba, kým by pomocník hostiteľa to id ešte rozpoznal (odvtedy menej ako 200 úloh).

Naplánovanú úlohu možno zrušiť, kým sa neodošle (`POST /api/host/jobs/{job_uid}/cancel`); nepotrebuje to heslo ani
prepínač, pretože zrušenie je cesta späť z plánu. DENIS uchováva 1 000 najnovších riadkov; starší riadok, ktorý sa
skončil alebo na ktorý sa DENIS už nepýta, sa odstráni, keď sa zapisuje nový.

## V konzole: Nastavenia, Tento počítač

Karta **Starostlivosť o počítač** (označená ako experimentálna) vždy ukazuje **jeden stav pomocníka hostiteľa a
jeden ďalší krok**. Stav je štítok a veta:

| Štítok | Stav | Čo karta hovorí a jeden ďalší krok |
|---|---|---|
| Tu nie je k dispozícii | `not_available` | prečo (kontajner, bez systemd, nie je to Linux) a že v DENIS nič nechýba; žiadny krok |
| Nenainštalované | `not_installed` | DENIS bol nainštalovaný pred 4.8.0 alebo s `--no-service`; príkaz inštalátora s **Kopírovať** |
| Nainštalované, vypnuté | `installed_off` | takto začína každá inštalácia, nie je to chyba; čo zapnutie umožní; jeden príkaz `sudo systemctl enable --now denis-host-helper.socket` s **Kopírovať**. Stránka sa sama zmení do pol minúty |
| Zapnutý | `running` | verzia pomocníka hostiteľa oproti verzii DENIS, čo ponúka slovami a (starší pomocník hostiteľa) čo mu chýba s príkazom inštalátora; potom prepínač |
| Zapnuté, neodpovedá | `not_answering` (`no_answer`, `bad_answer`) | medzitým sa nič nedá žiadať a bežiaca úloha zobrazuje „Nedá sa určiť“; príkaz na zistenie stavu |
| Zapnuté, odmieta DENIS | `not_answering` (`not_allowed`, `refused`) | socket alebo pomocník hostiteľa nevpustí servisného používateľa DENIS; nič sa nezmenilo; príkaz na kontrolu prístupu |
| Nedá sa určiť | `cannot_tell` | zlyhala samotná kontrola; s pomocníkom hostiteľa sa zaobchádza ako s nepoužiteľným a nič sa nepredpokladá; príkaz na zistenie stavu |

Stránka sa pýta znova každých 30 sekúnd, kým je otvorená, a **Skontrolovať teraz** sa opýta hneď. Príkaz je pevný
text zo servera a ukazuje sa iba miestnemu správcovi celej inštalácie; operátorovi MSP sa povie, že to musí urobiť
niekto s rootom na počítači zákazníka. Kde človek niečo teraz nesmie, **nie je zosivené tlačidlo**: jedna veta
povie prečo (rozhoduje server, konzola si právo nikdy nevypočíta sama).

Keď pomocník hostiteľa beží, karta ukáže prepínač **Starostlivosť o počítač** (najprv vypnutý). Jeho zapnutím sa
otvorí dialóg s tromi blokmi (čo sa stane, čo sa môže pokaziť, ako sa to vráti), zaškrtávacím políčkom, napísanou
frázou `look after <host name>` a heslom; dialóg priamo hovorí, že niekto, kto by prevzal program DENIS, by mohol
pomocníka hostiteľa o tie isté veci požiadať bez hesla, v jeho vlastných limitoch. Vypnutie sa pýta na heslo a
zruší každú naplánovanú úlohu na hostiteľovi. Tlačidlá vidí iba miestny správca.

Pod kartou sú vypísané **úlohy na hostiteľovi**, od najnovšej, po 25 na stranu: operácia slovami, stav, kto
požiadal („anna“, „j.novak, cez MSP“, „samotný pomocník hostiteľa“), kedy („naplánované na …“ pri naplánovanej
úlohe) a číslo (`hj_...`). Riadok otvorí stránku úlohy na `#settings/system/job/<number>`: kto a kedy, jedna veta o
stave, kontroly vopred, koniec toho, čo počítač povedal, a priebeh s časmi. Tam, kde má úloha potom výsledky, sú
**„Beží počítač?“** a **„Prijíma senzor rámce?“** dve odpovede, po jednom riadku na zachytávacie rozhranie, a
nikdy sa nezlievajú do jednej. Úloha v stave *Nedá sa určiť* hovorí, že DENIS požiadavku poslal, pred odpoveďou
stratil spojenie a každú minútu sa pomocníka hostiteľa pýta znova; stránka sa pýta znova každých 5 sekúnd, kým
úloha nie je na konci. **Zrušiť túto úlohu** sa kreslí iba, kým je úloha naplánovaná, a iba pre toho, o kom server
hovorí, že smie (`may.cancel` z `GET /api/host/environment`: rovnaké pravidlo ako samotná požiadavka na zrušenie,
takže miestny správca smie a operátor MSP iba, keď ho zákazník uviedol pre aktuálne prepojenie). Karty pre
aktualizácie, reštarty, CPU, ktoré DENIS smie používať, adresu správy a vypnutie sú pod kartou.

**Znova heslo.** Každý dialóg, ktorý mení počítač, sa znova pýta na heslo, okrem osoby, ktorá žiadne nemá: správca,
ktorý sa prihlasuje jednotným prihlásením alebo ktorého politika passkey obmedzuje na passkey, sa preukáže prihlásením
z posledných 10 minút (od 4.10.1 jednotné prihlásenie vyžaduje [nové prihlásenie u poskytovateľa
identity](security.md#potvrdenie-jednotným-prihlásením-4101)) (dialóg to povie a nemá pole na heslo; pri staršom
prihlásení server odpovie `reauth_sso` a dialóg povie, aby sa prihlásil znova). Druhý faktor operátora MSP z
posledných 10 minút sa počíta. `GET /api/host/environment` hovorí konzole, ktorá z troch možností platí (`reauth`:
`password`, `fresh_sign_in`, `second_factor`); server rozhodne rovnako, keď požiadavka príde.

Strážený automatický reštart (nižšie) posudzuje „zachytávanie zaseklo“ rovnakým pravidlom ako problém Stavu
`host_capture_not_reading` (pozri [prevádzku](operations.md#problémy-počítača-v-stave-480)): 3 minúty po sebe je
linka hore, karta počíta rámce, jadro posiela rámce, ktoré prešli zachytávacím filtrom DENIS, do DENIS, DENIS žiadny
nečíta a nečaká na plnej fronte. Je to jedna funkcia v DENIS, takže stráž a Stav sa nikdy nerozchádzajú.

## Aktualizácie operačného systému

Zobrazujú sa v Nastavenia, Tento počítač, kým pomocník hostiteľa odpovedá.

* **Pozrieť znova** prečíta, čo počítač už vie: pomocník hostiteľa spustí `apt-get --simulate upgrade` (simulácia: nič
  sa neinštaluje, nič sa nezamyká, sieť sa nepoužíva) a DENIS zobrazí každú aktualizáciu s nainštalovanou verziou,
  novou verziou a zdrojom. Bezpečnostná aktualizácia je taká, ktorej zdroje zahŕňajú bezpečnostný archív Ubuntu alebo
  Debian (`…-security`, zo zdroja, ktorý sa sám nazýva `Ubuntu`, `Debian` alebo `Debian-Security`; repozitár tretej
  strany, ktorého suite iba končí na `-security`, ňou nie je). Meno je to, čo hovorí vlastný release súbor repozitára,
  takže repozitár tretej strany, ktorý sa nazve Ubuntu, by sa stále počítal (najlepší odhad z výstupu simulácie apt; treba
  overiť na testovacom stroji): pridávajte iba zdroje balíkov, ktorým dôverujete rovnako ako distribúcii. Aktualizácie
  z Ubuntu Pro (ESM) sa počítajú ako „ostatné“ (ich zdroje sa nazývajú inak, najlepší odhad: `UbuntuESM`,
  `UbuntuESMApps`), takže sú vypísané bez zaškrtávacieho políčka a operátor MSP ich nemôže nainštalovať; nainštalujte
  ich na samotnom počítači. Pozretie nepotrebuje prepínač ani heslo a v DENIS nevytvorí úlohu na hostiteľovi; zoznam,
  na ktorý sa pozeralo pred menej než 30 sekundami, sa namiesto toho ukáže znova (4.10.1). Zoznam sa drží v pamäti,
  kým sa DENIS nereštartuje alebo sa počítač nepožiada o zmenu. Aktualizácie, ktoré počítač sám pozdržiava (kept back,
  held alebo fázované Ubuntu), sa počítajú a nikdy neponúkajú.
* **Obnoviť zoznam balíkov…** spustí na počítači `apt-get update`. Používa sieť počítača (jeho zdroje balíkov alebo
  proxy) a nič neinštaluje. Zapnutý prepínač, heslo znova.
* **Nainštalovať zaškrtnuté bezpečnostné aktualizácie…** Políčko majú iba bezpečnostné riadky. DENIS posiela presný
  zoznam `package=version` zaškrtnutých riadkov; hneď odmietne, keď riadok nie je bezpečnostným riadkom zoznamu,
  ktorý zobrazil (`host_update_items_changed`: pozrite znova a zaškrtnite nanovo). Pomocník hostiteľa sa potom sám
  pozrie znova a celú úlohu odmietne, skôr než sa čokoľvek zmení, keď sa položka už nedá povýšiť presne na tú verziu
  z bezpečnostného zdroja (`host_update_items_changed`), keď by inštalácia odstránila balík (`would_remove`), alebo
  keď by nainštalovala či povýšila balík, ktorý nebol zaškrtnutý (`would_install_other`). Znova skontroluje, či sa
  medzitým nespustil iný správca balíkov (`package_manager_busy`), a až potom spustí
  `apt-get install --only-upgrade -y --no-remove`, pričom dpkg ponecháva súbory nastavení zmenené na počítači: ak by
  sa zoznamy balíkov od simulácie zmenili, apt sa zastaví namiesto odstránenia balíka (zdokumentované v apt-get(8)).
  Nikdy `dist-upgrade`, nikdy `full-upgrade`, nikdy odstránenie. Inštalácia beží vo vlastnej krátkodobej službe
  `denis-host-helper-apt-<job>.service` (spustenej cez `systemd-run`), nie vo vlastnej službe pomocníka hostiteľa:
  dpkg a vlastné skripty balíkov potom bežia bez spevnenia pomocníka hostiteľa (aktualizácia initramfs alebo
  zavádzača potrebuje moduly jadra a disky) a mimo jeho limitu pamäte a reštart pomocníka hostiteľa dpkg
  nezastaví v polovici. Prostredie je pevné prostredie pomocníka hostiteľa s `NEEDRESTART_SUSPEND=1`, takže
  needrestart počas inštalácie nereštartuje žiadnu službu (zdokumentované v README needrestart): služba, ktorá ešte
  používa starú knižnicu, beží ďalej, kým sa ona alebo počítač nereštartuje. Inštalácia, ktorá prekročí svojich 30
  minút, sa zastaví (jej služba sa zabije so všetkými programami, ktoré spustila) a skončí ako *Zlyhalo*; jej výstup
  potom hovorí, aby ste pred ďalšou inštaláciou na počítači spustili `sudo dpkg --configure -a`. Nainštalovanú
  aktualizáciu DENIS späť neberie. Inštalácia aktualizácií cez pomocníka hostiteľa zatiaľ nebola vyskúšaná na
  skutočnom počítači (pozri „Nakoľko je to isté“).
* Reštart, ktorý počítač potom chce (`/run/reboot-required`), a ponúkané nové vydanie operačného systému sa
  zobrazujú ako fakty, nikdy ako chyby. DENIS nikdy nepresunie počítač na nové vydanie.

**Kontroly vopred** (DENIS; vypísané na stránke úlohy, všetky naraz): neprebieha aktualizácia DENIS a neplatí
pozdržanie aktualizáciou (`update_running`), nezapisuje sa záloha (`backup_running`), žiadna akcia v sieti nekončí do
20 minút a žiadna sa teraz nenastavuje ani neuvoľňuje (`action_expiring`); akcia, ktorej uvoľnenie zlyhalo, sa zobrazí
ako varovanie a neodmietne. Na inštalácii s viacerými tenantmi sa počítajú akcie všetkých, lebo reštart zastaví
všetkých; keď sa akcie niektorého tenanta nedajú prečítať a žiadna z ostatných nekončí, kontrola nepovie „prešla“, ale
**„Nedalo sa overiť“** (`unknown`, dôvod `tenant_actions_unknown`; 4.11.0), čo neodmieta. Zlyhaná kontrola úlohu
odmietne so všetkými dôvodmi (`host_precheck_failed`) a od počítača sa nič nežiada. Pomocník hostiteľa pridá vlastné:
jedna úloha naraz (`helper_busy`) a nepracuje iný správca balíkov (`package_manager_busy`: držaný zámok dpkg alebo
apt, dpkg či unattended-upgrades bežiace ako root; proces iného používateľa s takým menom sa nepočíta).

**Kedy**: teraz alebo v čase, ktorý zvolíte (do 30 dní). Naplánovaná úloha spustí kontroly znova, keď príde jej čas, a
ak niektorá zlyhá, odmietne sa; možno ju zrušiť, kým sa nezačne. Od 4.10.1 počká, kým je pomocník hostiteľa
zaneprázdnený inou úlohou, nespustí sa viac než hodinu po svojom čase (`host_plan_missed`: DENIS alebo počítač bol
vypnutý) a tu naplánovaná úloha sa odmietne, keď účet, ktorý ju naplánoval, už neexistuje, je vypnutý alebo už nie je
správcom celej inštalácie (`host_asker_not_authorised`). Vypnutie „Starostlivosti o počítač“ zruší každú naplánovanú
úlohu.

**Potom: dva samostatné výsledky** na stránke úlohy, zapísané raz, približne do 20 minút od konca: „1. Beží počítač?“
(pomocník hostiteľa odpovedá; `not_back` po 15 minútach bez odpovede) a „2. Prijíma senzor rámce?“ po jednotlivých
zachytávacích rozhraniach: `receiving` (DENIS po úlohe prečítal rámec), `quiet_line` (žiadny rámec a ani karta žiadny
nepočíta: na tichej linke normálne, nikdy chyba), `stuck` (karta počíta rámce, DENIS 3 minúty žiadny neprečítal),
`link_down` alebo `cannot_tell`. Hneď po štarte DENIS ešte nie je žiadne čítanie rozhraní a rozhranie môže v jednom
čítaní chýbať: odpoveď vtedy počká a je `cannot_tell` až na konci 20 minút.

**Výstup**: s úlohou sa uchováva posledných 16 KiB toho, čo povedal apt; v každej webovej adrese sa meno používateľa,
heslo a od 4.10.1 aj cesta nahradia `***` (súkromný zdroj balíkov tam často má svoj token); ponechajú sa iba cesty
archívov Ubuntu a Debian. Nie je v ňom nič, čo DENIS poslal (žiadne heslo).

**Idempotentné**: každá požiadavka nesie id požiadavky. Druhé kliknutie s rovnakým id odpovie tou istou úlohou na
hostiteľovi; stratená odpoveď sa vyhľadá podľa id u pomocníka hostiteľa a nikdy neurobí druhú inštaláciu. Úloha,
ktorej odpoveď ostane stratená, je „Nedá sa určiť“, kým záznam pomocníka hostiteľa nepovie, ako skončila. Úloha,
ktorá bola rozbehnutá, keď sa pomocník hostiteľa zastavil, skončí ako `failed` s dôvodom `interrupted`: pozrite sa
na počítač, než požiadate znova. Pri inštalácii jej výstup pomenúva jej vlastnú službu, ktorá môže ešte bežať
alebo sa mohla zastaviť v polovici: pozrite `systemctl status denis-host-helper-apt-<job>.service` a keď skončí,
spustite `sudo dpkg --configure -a`. Povýšenie DENIS cez `install.sh` pomocníka hostiteľa nereštartuje, kým je
rozbehnutá niektorá z jeho úloh (inštalácia alebo zmena adresy správy, ktorá čaká); povie to a reštart nechá na
vás.

**Cez MSP**: pozretie zoznamu je čítanie (stačí úroveň Read). Obnovenie a inštalácia potrebujú všetko naraz:
prepojenie na úrovni Full, operátora v zozname zákazníka pre toto prepojenie, druhý faktor z posledných 10 minút
(nahrádza heslo) a práve otvorené servisné okno zákazníka (inak `host_outside_window`; nenastavené okno nie je
otvorené nikdy). Okno a zoznam sa nastavujú iba na vlastnej konzole zákazníka.

Úloha, ktorú plánuje operátor MSP, musí byť naplánovaná na čas vo vnútri servisného okna (inak
`host_outside_window`). Keď príde jej čas, posúdi sa znova podľa vtedajšieho súhlasu zákazníka, ako keby sa o ňu
žiadalo v tej chvíli: prepojenie je to, cez ktoré sa o ňu žiadalo, a stále na Full, operátor je stále v zozname pre
to prepojenie a nie je odmietnutý a okno je otvorené v naplánovanom čase (DENIS sa pozerá približne raz za minútu:
do 5 minút po naplánovanom čase sa okno posudzuje k tomu času, neskôr k okamihu, keď sa pozrie). Inak sa úloha
odmietne (`host_msp_not_authorised` alebo `host_outside_window`) a od počítača sa nič nežiada. Zmena súhlasu,
kým DENIS úlohu posudzuje, ju nechá naplánovanú a posúdi sa znova o minútu. Vyradením operátora zo zoznamu sa
jeho naplánované úlohy hneď zrušia (dôvod `host_msp_not_authorised`), rovnako ako odpojením MSP, jeho vypnutím
alebo znížením pod Full.

Audit: `host.job.requested`, `host.job.refused` (s dôvodmi), `host.job.started`, `host.job.ended` a
`host.job.after` s dvoma výsledkami potom. Žiadne heslo, žiadny výstup príkazov.

## Reštarty a CPU, ktoré DENIS smie používať

Zobrazujú sa v Nastavenia, Tento počítač, kým pomocník hostiteľa odpovedá, pod **Reštartovať a vypnúť** a **CPU,
ktoré DENIS smie používať**. Každý dialóg najprv prečíta kontroly vopred (`GET /api/host/prechecks`) a všetky
vypíše; kontrola, ktorá odmietne, nahradí tlačidlo odoslania svojimi dôvodmi. Kde človek teraz žiadať nesmie, jedna
veta povie prečo namiesto tlačidla.

* **Reštartovať službu DENIS…** Pomocník hostiteľa spustí `systemctl restart denis.service` (názov unit je v
  pomocníkovi hostiteľa pevný; nič z požiadavky unit nepomenúva). Počas tej chvíle sa nič nesleduje; platné akcie
  ostávajú na zariadeniach platné; konzola sa sama znova pripojí. DENIS sa už vie reštartovať sám (Nastavenia,
  Systém, Reštartovať); toto funguje aj vtedy, keď DENIS neodpovedá, a je to úloha na hostiteľovi s výsledkami
  potom.
* **Reštartovať počítač…** Červené tlačidlo. Pomocník hostiteľa najprv zapíše reštart do vlastného záznamu,
  odpovie, počká 5 sekúnd a spustí `systemctl reboot`. Jeho bloky hovoria, že medzitým sa nič nesleduje, že DENIS
  nevie ohlásiť počítač, ktorý sa nevrátil (on je to, čo je preč), a že pomocník hostiteľa reštartuje počítač
  **najviac raz za 24 hodín**. Tento limit sa drží vo vlastnom stave pomocníka hostiteľa, ktorý DENIS nemôže
  zapisovať ani vynulovať; keď je vyčerpaný, tlačidlo nahradí „Teraz to nie je možné … urobil to {when}“. Žiada sa
  zaškrtnutie „K tomuto počítaču sa dostanem iným spôsobom, ak sa nevráti“. Úloha ostáva *Beží*, kým sa počítač
  nevráti: pomocník hostiteľa spustený po reštarte ju ukončí ako *Hotovo*, keď sa zmenilo boot id, a ako *Zlyhalo*
  (`not_restarted`), keď sa nezmenilo, alebo keď počítač 10 minút po požiadavke stále beží.
* **CPU, ktoré DENIS smie používať** ukazuje CPU, ktoré pre DENIS teraz platia (`Cpus_allowed_list` jeho procesu),
  zapísanú množinu (žiadna: všetky CPU) a výkonné a úsporné CPU tam, kde to jadro hovorí (hybridné procesory
  Intel; nikdy sa nehádajú). **Vybrať CPU…** má zaškrtávacie políčko pre každý online CPU; **Znova používať všetky
  CPU…** množinu odstráni. Pomocník hostiteľa kontroluje každý CPU proti zoznamu online CPU počítača (inak
  `host_cpu_set_invalid`; DENIS tiež hneď odmietne), zapíše jeden pevný súbor
  `/etc/systemd/system/denis.service.d/50-denis-host-cpus.conf` (`[Service]` `CPUAffinity=`, čitateľný pre
  každého, aby ho DENIS mohol zobraziť) a spustí `systemctl daemon-reload`. **Platí od ďalšieho reštartu služby
  DENIS**, ktorý riadok ponúka ako samostatnú úlohu; nastavením množiny sa nič nereštartuje. Táto množina
  obmedzuje celú službu. Ak chcete v jej rámci ďalej obmedziť iba zachytávacie vlákna, použite Nastavenia →
  Zachytávanie → Jadrá procesora, ktoré môže DENIS použiť alebo `--capture-cpus`
  ([Jadrá procesora pre zachytávanie](deployment.md#jadrá-procesora-pre-zachytávanie)); DENIS vezme jadrá, ktoré sú
  v oboch, a povie to.

**Kontroly vopred** pred reštartom (DENIS; všetky vypísané, ADR 0019 časť 5): neprebieha aktualizácia DENIS
(`update_running`), nezapisuje sa záloha (`backup_running`), žiadna akcia v sieti nekončí do 20 minút a žiadna sa
teraz nenastavuje ani neuvoľňuje (`action_expiring`; akcia, ktorej uvoľnenie zlyhalo, je varovanie, pretože reštart
môže byť liekom; „Nedalo sa overiť“, keď sa akcie niektorého tenanta nedajú prečítať), a na vedúcom uzle dvojice
PostgreSQL zaškrtnutie **„druhý uzol prevezme prácu“** (`ha_leader`). Toto
zaškrtnutie sa ponúka iba, keď bol záložný uzol videný v posledných 3 minútach; inak sa reštart odmietne
(`ha_no_standby`), pretože by nemal kto prevziať. Záložný uzol, ktorý môže prevziať, raz za minútu o tom zanechá
poznámku. Reštart počítača uvádza aj 24-hodinový limit (`computer_restart_limit`). Pomocník hostiteľa pridá vlastné:
jedna úloha naraz (`helper_busy`), nepracuje správca balíkov (`package_manager_busy`), znova 24-hodinový limit a
naplánovaný reštart, ktorý príde priskoro (`too_early`). Záznam o reštartoch, ktorý pomocník hostiteľa nevie prečítať,
odmietne každý reštart počítača (`restart_record_unreadable`), kým sa naň nepozrie niekto s rootom: limit zlyhá
zatvorene.

**Potom: dva samostatné výsledky** na stránke úlohy. „1. Beží počítač?“: pri službe *DENIS opäť beží* s časom,
koľko to trvalo (zmenilo sa vlastné číslo spustenia DENIS), alebo *DENIS beží; nebol reštartovaný*; pri počítači
*Počítač beží* s časom, keď sa boot id líši od toho, ktoré DENIS zaznamenal tesne pred odoslaním požiadavky,
*Počítač beží; nebol reštartovaný* po zlyhanej úlohe a *Nedá sa určiť*, keď úloha hovorí hotovo a boot id sa
nezmenilo. „2. Prijíma senzor rámce?“ po zachytávacích rozhraniach, ako pri aktualizáciách (`receiving`,
`quiet_line` nikdy nie je chyba, `stuck`, `link_down`, `cannot_tell`). Tie dva sa nikdy nezlievajú do jedného.

**Cez MSP**: ako pri aktualizáciách (prepojenie na Full, operátor v zozname zákazníka pre toto prepojenie, druhý
faktor z posledných 10 minút namiesto hesla, práve otvorené servisné okno zákazníka). Kontroly a CPU sú čítania.
Audit: riadky `host.job.*` s operáciou a `host.job.after` s dvoma výsledkami. Žiadne heslo.

## Automatický reštart

Predvolene vypnutý, experimentálny. **Nastavenia, Tento počítač → Automatický reštart → Zapnúť…** (správca celej
inštalácie, iba na vlastnej konzole zákazníka, s heslom; prepínač „Starostlivosť o počítač“ musí byť zapnutý).
**Vypnúť…** potrebuje iba heslo: ponúka sa aj pri vypnutom prepínači. Vypnutie „Starostlivosti o počítač“ vypne aj
automatický reštart. Zaškrtnite zachytávacie rozhrania, ktoré sleduje (aspoň jedno). Prepínač uchováva sám
pomocník hostiteľa vo vlastnom stavovom priečinku, rovnako ako jeho limity: DENIS ich nemôže meniť.

Stráž beží **v pomocníkovi hostiteľa**, pretože DENIS, ktorý neodpovedá, sa nemôže reštartovať sám. DENIS mu každých
30 sekúnd posiela správu (pre každé zachytávacie rozhranie rámce, ktoré prijal jeho zachytávací socket, a rámce,
ktoré DENIS prečítal, či čakal na plnej fronte, a či sa zapisuje záloha, beží aktualizácia alebo akcia vyprší do 20
minút alebo sa vracia); pomocník hostiteľa sám prečíta kartu a opýta sa systemd, či beží služba DENIS.

* **Zachytávanie zaseklo** iba podľa pravidla vyššie (`host_capture_not_reading` zo Stavu, tá istá funkcia), na
  rozhraní, ktoré ste zaškrtli, 3 minúty po sebe.
* **DENIS neodpovedá** iba, keď služba beží (`active`), 5 minút neprišla žiadna správa a vlastný port DENIS na tomto
  počítači 3-krát, s odstupom minúty, neodpovedal. Služba, ktorú niekto zastavil, sa nikdy nereštartuje, tichá linka
  sa nikdy nepočíta a samotné ticho nikdy nie je dôvod. Keď DENIS počúva iba na inej adrese ako loopback alebo „všetky
  adresy“, taká kontrola nie je (a žiadny reštart pre „neodpovedá“). Štart sa nikdy neposudzuje, nech presun dát alebo
  konverzia databázy trvá akokoľvek dlho: DENIS povie, že štartuje, skôr než s nimi začne (4.10.1). Stráž preto
  nevylieči štart, ktorý zamrzol. Samotného pomocníka hostiteľa spúšťa prvé volanie DENIS, aj po reštarte počítača:
  kým DENIS nepošle prvú správu, stráž nebeží a nevidí DENIS, ktorý zamrzol ešte predtým.
* **Kroky**: reštartuje službu DENIS; počká 10 minút; keď sa chyba vráti do 30 minút od toho reštartu, reštartuje
  počítač. Reštart počítača potrebuje správu od DENIS mladšiu ako 10 minút; DENIS, ktorý neodpovedá, žiadnu neposiela,
  takže pri „DENIS neodpovedá“ stráž v praxi iba reštartuje službu a potom sa zdrží (`held_cannot_tell`) namiesto
  reštartu počítača. K reštartu počítača môže viesť iba zaseknuté zachytávanie s DENIS, ktorý stále hlási. Najviac 3
  reštarty služby za 24 hodín a najviac 1 reštart počítača za 24 hodín (rovnaký limit ako pri reštarte, o ktorý
  požiada človek). Po reštarte počítača, ktorý chybu nevyliečil, sa zastaví, kým ho človek znova nezapne. Reštart
  služby, ktorý sa nepodarilo vykonať, sa nepočíta ako „chyba je späť“, takže nikdy nevedie k reštartu počítača; o
  reštart počítača, ktorý sa nepodarilo vykonať, sa v priebehu 24 hodín znova nežiada (`computer_restart_failed`).
* **Zdrží sa**, keď je posledná správa DENIS staršia ako 10 minút (`held_cannot_tell`), keď tá správa hovorí, že sa
  zapisuje záloha, beží aktualizácia alebo čoskoro vyprší akcia (`held_flags`), keď je dosiahnutý limit
  (`held_limit`), a keď vlastná kontrola reštartu povie nie (správca balíkov je zaneprázdnený, beží iná úloha).
  Od 4.10.1 sa reštart DENIS, ktorý neodpovedá, odložený iba preto, žiada znova až do hodiny od poslednej správy DENIS.

Každý reštart je úloha pomocníka hostiteľa a záznam v jeho zázname a DENIS ho uvádza aj medzi svojimi úlohami na
hostiteľovi (požiadal „samotný pomocník hostiteľa“, s dvoma výsledkami potom: beží počítač, prijíma senzor rámce). Keď
DENIS opäť odpovedá, zapíše každý reštart, zdržanie a zastavenie do auditného záznamu (`host.auto_restart.fired`,
`host-helper`) a ku každému vydá jedno oznámenie. Zapnutie alebo vypnutie sa audituje `host.auto_restart.asked`, skôr
než sa pomocník požiada (a znova s `result: unknown`, keď sa jeho odpoveď stratila, od 4.10.1), a
`host.auto_restart.set` s hodnotou pred a po. Operátor MSP vidí riadok a nikdy tlačidlo.

`GET /api/host/auto-restart` odpovie `{on, interfaces, stopped, last_fired, limits, entries, capture_interfaces, may}`;
`PUT /api/host/auto-restart` berie `{on, interfaces, password}` (pozri [API](api.md)).

## Adresa správy

Experimentálne. **Nastavenia, Tento počítač → Adresa správy** ukazuje rozhranie, ktoré nesie adresu tohto počítača,
jeho adresu (pevnú alebo z DHCP), bránu a menné servery a jedno červené tlačidlo **Zmeniť adresu…** pre správcu
celej inštalácie na vlastnej konzole zákazníka (nikdy cez kanál MSP), kým je prepínač „Starostlivosť o počítač“
zapnutý.

**Čo sa ponúka.** Iba jednoduchý prípad: jeden súbor netplan v `/etc/netplan`, ktorý opisuje presne jedno
ethernetové rozhranie podľa mena, s pevnou IPv4 adresou alebo DHCP, predvolenou trasou a mennými servermi. Druhý
súbor, súbory v `/run/netplan` alebo `/lib/netplan`, bond, bridge, VLAN, druhé rozhranie, IPv6 adresu, nastavenie,
ktoré DENIS nepozná, alebo súbor, ktorý zapísal cloud-init, kým cloud-init ešte spravuje sieť (môže ho pri ďalšom
štarte zapísať znova; vypnite to cez `network: {config: disabled}` v `/etc/cloud/cloud.cfg.d/`, zdokumentované v
cloud-init), DENIS nemení; karta povie prečo a adresa sa mení na samotnom počítači.

**Vlastné kontroly dialógu**, každá so svojím dôvodom pri zlyhaní: rozhranie nie je zachytávacie
(`host_capture_interface`; v prvých sekundách po štarte to DENIS ešte nevie určiť, `host_capture_unknown`); sieťové
nastavenia sú jednoduchý prípad vyššie (`host_netplan_unknown`); konzola počúva na každej adrese počítača
(`DENIS_LISTEN` je `0.0.0.0` alebo `::`), takže odpovie aj na novej (`host_ip_would_cut_console`: počúvanie iba na
starej adrese by odrezalo jedinú cestu ku konzole a počúvanie na loopbacku za reverzným proxy alebo na inej adrese
znamená, že potvrdenie sa na novú adresu nikdy nedostane); dajú sa nastaviť všetky tri cesty späť
(`host_ways_back_not_ready`: spustite inštalátor znova); nečaká iná zmena (`host_address_pending`). Vlastné kontroly
DENIS, ako pred reštartom: neprebieha aktualizácia DENIS (`update_running`), nezapisuje sa záloha (`backup_running`) a
žiadna akcia v sieti nekončí do 20 minút ani sa teraz nenastavuje či neuvoľňuje (`action_expiring`). Zariadenia často
vpúšťajú iba adresu správy, ktorú poznajú; uvoľnenie, ktoré ich musí dosiahnuť, kým zmena čaká, by mohlo zlyhať, preto
zmena počká, kým tie akcie skončia (`host_precheck_failed` s dôvodmi). Tieto kontroly sa robia pri začatí zmeny; počas
čakania zmeny nič nezdrží novú časovanú akciu ani uvoľnenie, preto nespúšťajte ani neuvoľňujte akcie, kým zmenu
neponecháte alebo sa nevrátite (dialóg to hovorí). Potom formulár (pevná alebo DHCP, adresa, dĺžka prefixu 8 až 30,
brána v tej istej sieti, najviac tri menné servery, 2, 5 alebo 10 minút na potvrdenie), zaškrtnutie „Konzolu na novej
adrese viem otvoriť z miesta, kde sedím“ a heslo.

**Čo sa stane.** Certifikát konzoly sa pre pevnú novú adresu vytvorí znova od autority, ktorá tam je, skôr než sa
čokoľvek zmení. Nová autorita sa tu nikdy nevytvára (agenti a prehliadače dôverujú tej, ktorá tam je): keď tá
autorita nesmie podpísať adresu alebo chýba jej kľúč (`certificate: authority_cannot_sign`), alebo končí do roka
(`authority_expiring`; DENIS vytvorí novú pri ďalšom štarte a vtedy jej agenti začnú dôverovať nanovo), nič sa
nevytvorí a nahratý certifikát sa nechá tak (`custom`): prehliadač potom na novej adrese raz varuje. Pomocník
hostiteľa si potom ponechá kópiu súboru netplan, **nabije tri cesty späť**, zapíše nový súbor a použije ho
(`netplan generate`, `netplan apply`):

1. vlastný časovač: úloha čaká na čas potvrdenia;
2. časovač operačného systému (`systemd-run`), ktorý spustí cestu späť pomocníka hostiteľa, aj keď sa samotný
   pomocník hostiteľa zastavil. Nabíja sa pred použitím nových nastavení, takže čaká čas na potvrdenie plus 30
   sekúnd plus 4 minúty, ktoré môžu `netplan generate` a `netplan apply` trvať: nikdy nepríde pred vlastným časom
   pomocníka hostiteľa;
3. unit pri štarte vyššie, zapnutý iba, kým zmena čaká, ktorý pri ďalšom štarte počítača vráti kópiu.

Prvá z nich, ktorá sa spustí, alebo odpoveď človeka, rozhodne; každá neskoršia nenájde čo robiť. Nové nastavenia,
ktoré sa nedajú použiť, sa hneď vrátia (úloha skončí ako *Vrátené späť*, `apply_failed`).

**Ponechanie.** Konzola na starej adrese prestane odpovedať. Otvorte konzolu na novej adrese, prihláste sa a stlačte
**Ponechať**: počíta sa iba to, pretože to dokazuje, že na novú adresu sa dá dostať. Dokazuje to presne toto a nič
viac: prehliadač tam, kde sedíte, sa dostal na túto konzolu na novej adrese. Nedokazuje, že zariadenia, na ktoré DENIS
siaha (switche, firewally a kontroléry, ktorých prístupové zoznamy vpúšťajú iba starú adresu), mu ešte odpovedajú, že
sa agenti alebo prepojenie MSP dostanú k DENIS, ani že počítač dosiahnete z každej siete, na ktorej záleží (najlepší odhad: Linux odpovedá na ktorejkoľvek svojej adrese z ktorejkoľvek siete, v ktorej je, takže dosiahnutie novej adresy
zo starého segmentu hovorí o iných segmentoch málo). Dialóg Ponechať to hovorí. DENIS porovná miestnu adresu spojenia,
po ktorom požiadavka prišla, s novou adresou (pri DHCP: adresa, ktorú rozhranie má teraz a nie je žiadnou zo starých:
keď server DHCP dá počítaču adresu, ktorú mal, zmena sa nedá ponechať a staré nastavenia sa vrátia, preto mu tam dajte
inú adresu alebo nastavenia nechajte tak; dialóg to hovorí); Ponechať, ktoré prišlo inam, sa odmietne
(`host_keep_wrong_address`) a stránka na starej adrese ukazuje namiesto Ponechať odkaz na novú. Kým zmena čaká, na
každej stránke konzoly je banner so zostávajúcim časom. Zostávajúci čas sa počíta od vlastného času pomocníka
hostiteľa (`confirm_until`), nie od otvorenia stránky. **Vrátiť sa teraz na starú adresu** sa dá z ktorejkoľvek
adresy, kým čaká, a nepotrebuje heslo ani prepínač (cesta späť musí byť vždy možná). Po Ponechať už automatická cesta
späť nie je; agenti, prepojenie MSP a záložky, ktoré používajú starú adresu, sa menia ručne.

Keď ju nikto neponechá, stará adresa sa sama vráti: úloha skončí ako *Vrátené späť* so spôsobom, ktorý ju vrátil
(`time_ran_out`, `way_back_timer`, `way_back_boot`, `helper_restarted` alebo `person_chose`; `way_back_command`, keď
root ručne spustil `denis-host-helper host-helper revert-network` alebo ho spustil `install.sh --uninstall`). *Vrátené
späť* sa povie, iba keď má rozhranie znova svoju starú adresu (pri DHCP: nejakú adresu); má na to 20 sekúnd. Súbor
nastavení, ktorý niekto ručne zmenil, kým zmena čakala, cestu späť nezdrží: uchová sa ako
`/var/lib/denis-host-helper/address/changed-by-hand.yaml` a výstup úlohy to povie. Keď zlyhá aj vrátenie starých
nastavení (`revert_failed`) alebo sa stará adresa nevráti (`revert_unverified`), úloha skončí ako *Zlyhalo* a ostatné
cesty späť ostávajú nabité. Karta to potom povie a znova ponúkne **Vrátiť sa teraz na starú adresu**, toľkokrát, koľko
treba; zmena sa už nedá ponechať a nová zmena sa odmietne, kým nie sú staré nastavenia späť. Úloha si ponechá svoj
koniec *Zlyhalo*; karta povie, kedy sa staré nastavenia vrátili a ktorou cestou. Keď je konzola nedosiahnuteľná alebo
je pomocník hostiteľa starší než 4.10.1 (karta vtedy namiesto tlačidla ukáže príkaz), root použije tú istú cestu späť
na počítači:

```
sudo /usr/local/libexec/denis/denis-host-helper host-helper revert-network
```

Audit: `host.address.applied`, `host.address.confirmed`, `host.address.reverted`, `host.address.revert_asked`
(požiadané znova a staré nastavenia ešte neboli späť, keď pomocník hostiteľa odpovedal), popri riadkoch `host.job.*`.

## Vypnutie počítača

Experimentálne. DENIS vie počítač vypnúť a nikdy ho nevie zapnúť. Preto sa **Vypnúť počítač** neponúka, kým to
**root na počítači nepovolí**, raz, jedným príkazom (predvolene vypnuté; inštalátor ho nikdy nespúšťa a DENIS
nemôže):

```
sudo install -D -m 0644 /dev/null /etc/denis-host-helper/allow-shutdown
```

Pomocník hostiteľa odmietne každé vypnutie, kým tento súbor chýba, nie je obyčajný súbor, nepatrí rootovi alebo ho
smie zapisovať niekto iný (`shutdown_not_allowed`); `sudo rm /etc/denis-host-helper/allow-shutdown` súhlas berie
späť. Jeho `hello` hovorí, či súbor existuje, a karta ukazuje príkaz miestnemu správcovi, kým neexistuje
(`host_shutdown_not_allowed`). Drží to limit vo vnútri pomocníka hostiteľa: program, ktorý prevzal DENIS, nemôže
vypnúť počítač, ktorého root nikdy nepovedal áno. Neponúka sa ani, kým správca celej inštalácie na vlastnej
konzole zákazníka neuvedie, ako sa počítač znova zapína (**Uviesť, ako sa zapína…**: Wake-on-LAN, spínaná
elektrická zásuvka, radič správy (BMC, vPro) alebo človek na mieste, s podrobnosťami pre kolegu, ktorý ich
potrebuje). DENIS toto vyhlásenie nekontroluje; uchováva sa s menom a časom (`host.power_on`, auditované
`host.power_on_stated`) a zobrazuje sa v dialógu vypnutia.

Červený dialóg hovorí, že DENIS nič nesleduje, kým sa počítač znova nezapne, že akcie s časom konca skončia až po
opätovnom spustení DENIS, že DENIS uvedený spôsob nikdy nevyskúšal a že keď beží jeho 10 sekúnd, nedá sa to vrátiť
ani zastaviť. Žiada zaškrtnutie, napísanú frázu `shut down <host name>` a heslo. Kontroly vopred sú tie pri
reštarte (rozbehnutá aktualizácia alebo záloha, akcia, ktorá končí do 20 minút, vedúci dvojice). Pomocník hostiteľa
vypne počítač 10 sekúnd po svojej odpovedi (`systemctl poweroff`); úloha skončí ako *Hotovo*, keď sa pomocník
hostiteľa znova spustí po zapnutí počítača, a *Zlyhalo* (`not_shut_down`), keď počítač ostal zapnutý. Nikdy cez
kanál MSP a nikdy automaticky. Odmietnutia: `host_shutdown_not_allowed`, `host_power_on_not_stated`,
`host_confirm_phrase`.

## Kto smie žiadať cez MSP

**Nastavenia, Tento počítač → Kto môže žiadať cez MSP** ukazuje každému, kto stránku vidí, servisné okno a
operátorov aktuálneho prepojenia, ktorých zákazník povolil; **Zmeniť…** sa ponúka iba miestnemu správcovi. Pozri
[Správa MSP](msp-management.md#úlohy-na-hostiteľovi-od-msp).

## Odstránenie

`install.sh --uninstall` vypne pomocníka hostiteľa a odstráni jeho unit a jeho kópiu programu. Kým zmena adresy
správy ešte čaká na potvrdenie, najprv vráti starú adresu (cesta späť pomocníka hostiteľa); keď to nefunguje,
zastaví sa so správou a nič neodstráni, pretože nová adresa by inak ostala natrvalo.
`install.sh --uninstall --purge` odstráni aj jeho stavový priečinok `/var/lib/denis-host-helper` a súhlasový súbor
roota `/etc/denis-host-helper/allow-shutdown`.

## Nakoľko je to isté

Programové časti (formát požiadavky, kontrola volajúceho, súbory úloh, klient DENIS a jeho prísne čítanie
odpovedí, stavy, záznam úloh na hostiteľovi a pozretie do záznamu pomocníka hostiteľa) sú otestované proti
vlastnému serveru pomocníka hostiteľa na testovacom sockete. Operácie aktualizácie sú otestované proti falošnému
spúšťaču programov a textom napísaným vo formáte, ktorý apt vypisuje (najlepší odhad: zatiaľ nie sú zachytené z
bežiaceho počítača s Ubuntu alebo Debian a výstup simulácie apt je text určený pre ľudí; riadok, ktorý pomocník
hostiteľa nevie prečítať, odmietne celú operáciu). Na skutočnom počítači sa zatiaľ nenainštalovala žiadna
aktualizácia: inštalácia aktualizácií cez pomocníka hostiteľa nebola vyskúšaná. To, že vlastná služba inštalácie
(`systemd-run --wait --pipe`) vráti výstup a návratový kód apt, spustí skripty balíkov (initramfs, zavádzač) bez
spevnenia pomocníka hostiteľa, prežije reštart pomocníka hostiteľa a že `NEEDRESTART_SUSPEND=1` zabráni needrestart
reštartovať služby, sú zdokumentované alebo najlepší odhad, kým sa nevyskúšajú na testovacom stroji. Reštarty a množina
CPU sú otestované rovnako, proti falošnému spúšťaču programov a priečinkom, ktoré zastupujú počítač: žiadny test
nespustil `systemctl`, nič nereštartoval ani nezmenil množinu CPU. Že `systemctl reboot` nechá súbor úlohy
dostať sa na disk do 5 sekúnd, že `CPUAffinity=` v drop-in sa uplatní pri ďalšom reštarte a poznámka záložného
uzla na skutočnej dvojici PostgreSQL sú najlepší odhad, kým sa nevyskúšajú na testovacom stroji. Zmena adresy správy
je otestovaná na súboroch netplan napísaných pre testy (súbor inštalátora Ubuntu, DHCP, cloud-init, dve
rozhrania, bond) s falošným spúšťačom programov: žiadny test nespustil netplan ani systemctl a nezmenil adresu. Že
`netplan generate` pred štartom siete pre boot unit stačí, že dočasný časovač prežije pád pomocníka hostiteľa a
spevnenie, ktoré unit pomocníka hostiteľa dovoľuje pre `netplan apply`, sú najlepší odhad, kým sa každá cesta späť
nevyskúša na testovacom stroji. Vypnutie je otestované rovnako; Wake-on-LAN a ostatné spôsoby zapnutia počítača
DENIS nikdy neskúša. Časti systemd (aktivácia socketom, režimy priečinkov, ktoré systemd vytvorí, spojenie zo
služby DENIS pod jej sandboxom) sú najlepší odhad, kým sa nevyskúšajú na testovacom stroji; táto stránka to povie, keď
sa tak stane.

<!-- source-sha256: 7638eb59e9d6f81280a5c5fa5086a017567a19c48d837f92a78969b75b0cc506 -->
