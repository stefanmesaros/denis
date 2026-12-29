# Vynucovanie: Microsoft Hyper-V

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/nac/hyperv.md).*

Stav: **Experimentálny.** Všetko nižšie bolo postavené podľa referencie PowerShell pre Hyper-V a formátu komunikácie WS-Management a skontrolované proti simulovanému serveru WinRM vo vlastných testoch DENIS, ktorý interpretuje skripty, ktoré DENIS posiela. Nikdy to nebežalo proti skutočnému hostiteľovi Hyper-V. Nič z toho nie je uvedené ako validované na hardvéri.

Laboratórne použitie: izolácia VM (blokovanie, ktoré existovalo pred 4.1) je povolená len vtedy, keď administrátor zapol *Povoliť experimentálne konektory (laboratórne použitie)* v *Nastavenia → Politika reakcie*. Akcie nové vo verzii 4.1 (blokovanie toku, karanténna VLAN, odpojenie) navyše potrebujú *Povoliť experimentálne akcie (laboratórne použitie)*. Uvoľnenie akcie a odstránenie toho, čo DENIS vytvoril, funguje vždy.

Okrem vlastných odmietnutí konektora je každá akcia cez neho odmietnutá pre lokálnu slučku, nešpecifikovanú, všesmerovú alebo multicastovú adresu, pre samotný DENIS a pre bránu, pre adresy na chránenom zozname tohto konektora, pre VM, ktorá takú adresu má, pre vlastnú adresu hostiteľa Hyper-V, pre VM na zozname **Nikdy nedávať do karantény tieto názvy VM** (podľa názvu alebo id) a pre adresu v otvorenom upozornení `arp_conflict` (ak administrátor nezaškrtne políčko, že to prijíma), a to skôr, než sa čokoľvek odošle. Uvoľnenie sa z týchto dôvodov nikdy neodmietne.

## Čo DENIS dokáže na hostiteľovi Hyper-V

Stará cesta pomenúva VM jej **názvom**. Nové akcie pomenúvajú zariadenie jeho **adresou** (nájde sa VM, ktorá ju vlastní) alebo, pri akciách na jednom virtuálnom sieťovom adaptéri, **id** VM a názvom adaptéra ako `<VM id>/<adapter name>`. Každý zápis na novej ceste adresuje VM jej id (`Get-VM -Id`), nikdy jej názvom.

| Akcia | Čo DENIS zapíše | Čo nerobí |
|---|---|---|
| **Zablokovať zariadenie** (izolovať VM) | Dva port ACL cez `Add-VMNetworkAdapterAcl`: zakázať všetko IPv4 (`0.0.0.0/0`) a zakázať všetko IPv6 (`::/0`), oboma smermi. Znova sa odstraňujú cez `Remove-VMNetworkAdapterAcl` presne s tými istými parametrami. | Nemení ani nepreusporadúva žiadne iné ACL: ACL, ktoré VM mala predtým, zostávajú nedotknuté a sú tým, čo zostane po skončení akcie. |
| **Karanténa** (prístupová VLAN) | Jeden virtuálny sieťový adaptér sa dá do **karanténnej VLAN, ktorú ste vytvorili**: `Set-VMNetworkAdapterVlan -Access -VlanId <n>`. Predchádzajúci režim adaptéra (netagovaný alebo prístupový a jeho id VLAN) sa zaznamená a presne vráti. | Nikdy nevytvára VLAN, rozsah DHCP, bránu ani ACL a **nikdy nezapisuje povoľujúce ACL**. O tom, kam VLAN dosiahne, rozhoduje vaša vlastná sieť. Zariadenie so statickou adresou stratí spojenie, kým sa VLAN neobnoví. |
| **Zablokovať tok** (zakazujúce ACL) | Jedno rozšírené ACL na smer cez `Add-VMNetworkAdapterExtendedAcl`, akcia `Deny`, na VM, ktorá vlastní koniec toku: lokálna a vzdialená adresa, protokol a port, váha z pásma rezervovaného pre DENIS, nestavové. Prečítané späť. | Len s prepínačom inštancie *Povoliť DENIS vytvárať pravidlá zamietnutia na tomto hostiteľovi Hyper-V*. Len zakazujúce: žiadna cesta v kóde nevytvára povoľujúce ACL. Nikdy `any`, nikdy sieť, nikdy meno. ACL nemá meno ani komentár, takže značkou vlastníka je váha a presné polia (pozri nižšie). |
| **Vypnúť port** (odpojiť) | `Disconnect-VMNetworkAdapter` pre jeden virtuálny sieťový adaptér. Zaznamená sa predchádzajúci názov switcha; `Connect-VMNetworkAdapter -SwitchName` ho vráti. | Len virtuálny sieťový adaptér VM: nikdy sieťové rozhranie hostiteľa a nikdy adaptér operačného systému na správu. Nedotýka sa nastavení VLAN ani ACL adaptéra. |
| Ukončiť relácie | Nedostupné: Hyper-V nemá volanie, ktoré by DENIS mohol použiť na ukončenie relácií VM. | |

## Váha ACL toku je jeho značkou vlastníka

Rozšírené ACL nemá meno ani komentár, takže do neho DENIS nemôže zapísať svoju značku vlastníka. DENIS preto **rezervuje váhy 60000 až 64999**: ACL, ktoré vytvorí pre riadok `n` účtovnej knihy, má váhu `60000 + (n mod 5000)`. ACL identifikuje podľa jeho **presných polí** (smer, akcia, lokálna a vzdialená adresa, protokol, lokálny a vzdialený port, váha), prečíta ho späť a odstraňuje ho len podľa týchto presných polí. Vášho ACL sa nikdy nedotkne.

* VM, ktorá už má ACL s váhou od 60000 do 64999, za ktorým nestojí žiadna aktívna akcia DENIS, je odmietnutá (*"Those weights are reserved for DENIS"*). Dajte svojim vlastným ACL inú váhu.
* VM, ktorá má vlastné ACL s váhou 65000 alebo vyššou, je tiež odmietnutá: Hyper-V ho môže vyhodnotiť pred zakazujúcim ACL DENIS **[verify]**. Svoje vlastné ACL držte pod 60000.
* Zakazujúce ACL v pásme, za ktorým nestojí žiadna aktívna akcia, je **osirelé**, keď vlastné záznamy DENIS vrátane ukončených ukazujú, že ho na tej VM medzi týmito dvoma koncami vytvorilo blokovanie toku (4.10.1): úloha zosúladenia ho vypíše a administrátor ho môže odstrániť, podľa presných polí. ACL v pásme, za ktorým nestojí žiadny záznam (po stratenom zázname, alebo také, ktorému takú váhu dal administrátor), sa nevypisuje ani neodstraňuje: odstráňte ho v Hyper-V.
* Zariadenie, ktoré nové ACL uloží s inou váhou, než DENIS poslal, sa odhalí spätným čítaním: akcia zlyhá a DENIS ACL odstráni podľa polí, ktoré zariadenie ukázalo.
* **Jedného hostiteľa Hyper-V nech spravuje iba jedna inštalácia DENIS.** Pásmo a čísla sú v každej inštalácii rovnaké, takže druhý DENIS odmietne VM, ktorá má ACL prvého.

## Ako sa hľadá VM

Cesta akcií pomenúva zariadenie jeho IP adresou (a hardvérovou adresou, keď ju požiadavka má). DENIS číta `Get-VM | Get-VMNetworkAdapter` a koná len vtedy, keď adresu vlastní **presne jedna** VM:

* žiadna VM ju nemá: odmietnuté. Adresy pochádzajú z integračných služieb bežiacej VM, takže VM, ktorá je vypnutá alebo nemá integračné služby, žiadne nemá **[verify]**; hardvérová adresa je známa vždy;
* má ju viac než jedna VM: odmietnuté, DENIS nekoná na žiadnej;
* adresa a hardvérová adresa patria rôznym VM: odmietnuté;
* viac než 2000 sieťových adaptérov: odmietnuté (príliš veľa na hľadanie podľa adresy).

Na VM, ktorá má adresu samotného DENIS, brány, DNS alebo adresárového servera či chránenej siete, alebo vlastnú adresu hostiteľa Hyper-V, sa nikdy nekoná, nech bola pomenovaná ktorákoľvek z jej adries.

**Identita.** Každý zápis pomenúva VM jej id. Pred uvoľnením DENIS skontroluje, že VM za týmto id má stále hardvérové adresy, ktoré mala pri plánovaní akcie: ak id teraz patrí inému stroju, DENIS sa ho nedotkne a uvoľnenie zostáva otvorené a hlasné. VM, ktorá už neexistuje, nemá čo obnoviť a uvoľnenie to povie. Premenovanie nevadí.

**Živá migrácia a klastre.** Jeden konektor dosiahne jedného hostiteľa. VM, ktorá sa presunula na iného hostiteľa alebo na uzol klastra, sa na tomto hostiteľovi podľa id nenájde: akcia je odmietnutá a uvoľnenie akcie, ktorej VM z tohto hostiteľa zmizla, nemá čo obnoviť a zavrie sa. Pre failover klaster pridajte jeden konektor na hostiteľa a VM, ktoré sa presúvajú, dajte na chránený zoznam alebo odmietnutia prijmite.

## Nastavenie

1. **WinRM.** Zapnite WinRM na hostiteľovi Hyper-V cez **HTTPS** (port 5986). **DENIS hovorí len WinRM Basic overením**, nie NTLM ani Kerberos: zapnite ho na hostiteľovi (`Set-Item WSMan:\localhost\Service\Auth\Basic $true`). HTTP (5985) funguje, len ak hostiteľ osobitne povolil `AllowUnencrypted`, čo by pri každej akcii posielalo heslo v čitateľnej podobe: nerobte to. Správnou dlhodobou odpoveďou sú Kerberos a NTLM a sú známym obmedzením tohto konektora.
2. **Účet Windows pre DENIS**, ktorý smie spravovať sieťové adaptéry VM: člen skupiny Hyper-V Administrators alebo užšie delegovaný účet, ktorý smie čítať VM a ich sieťové adaptéry a zapisovať ich port ACL, rozšírené ACL, nastavenia VLAN a pripojenia (`Get-VM`, `Get-VMNetworkAdapter*`, `Add/Remove-VMNetworkAdapterAcl`, `Add/Remove-VMNetworkAdapterExtendedAcl`, `Set-VMNetworkAdapterVlan`, `Disconnect/Connect-VMNetworkAdapter`). Pri Basic overení to musí byť **lokálny** účet na hostiteľovi alebo doménový účet, ktorý hostiteľ pre Basic prijíma **[verify]**.
3. **Nastavenia konektora** v *Sieť → Sieťové prvky* → **Microsoft Hyper-V** → **Pridať…**: **WinRM hostiteľ**, **port**, **používateľské meno** (napríklad `Administrator`), **heslo**, či **použiť HTTPS**, či **overovať TLS certifikát** (samopodpísaný certifikát listenera WinRM je bežný prípad: vložte ho ako PEM do poľa *Pripnutý certifikát* a overovanie nechajte zaškrtnuté), a *Nikdy nedávať do karantény tieto názvy VM*: názvy, ako ich ukazuje Hyper-V, alebo id VM. **Na tento zoznam dajte VM, v ktorej beží samotný DENIS, a každú VM so smerovačom alebo firewallom.**
4. **Karanténna VLAN (voliteľná).** VLAN vytvorte sami, s jej rozsahom DHCP, bránou a ACL: povoľte, čo VM v karanténe potrebuje (DHCP, DNS, NTP, nápravný server), a zvyšok zakážte. DENIS nič z toho nikdy nevytvára. Jej id (1 až 4094) zadajte do *Id karanténnej VLAN*. Ak ho necháte prázdne, karanténa je vypnutá. Virtuálny switch musí túto VLAN niesť na svojom externom porte.
5. **Blokovanie tokov:** *Povoliť DENIS vytvárať pravidlá zamietnutia na tomto hostiteľovi Hyper-V* zaškrtnite len vtedy, keď prijímate, že DENIS zapisuje ACL na vašich VM. Predvolene je vypnuté a kým je vypnuté, DENIS žiadne ACL nevytvorí; ACL vytvorené skôr sa pri uvoľnení jeho akcie napriek tomu odstráni. Jeho zmena vyžaduje vaše heslo. Nesprávne zakazujúce ACL môže odrezať prevádzku.

## Odmietnutia, ktoré chránia VM a hostiteľa

* Karanténa a odpojenie odmietnu adaptér, ktorý **nie je pripojený** k switchu (nie je čo robiť), a karanténa odmietne adaptér, ktorý je **trunk** alebo používa **privátnu VLAN** (patrí VM, ktorá nesie viac sietí), a adaptér, ktorý už v karanténnej VLAN je.
* Uvoľnenie nikdy nepresunie VLAN ani switch, ktoré zmenil niekto iný: ak adaptér nie je v stave, v ktorom ho DENIS nechal (tretia VLAN, iný switch), zmena DENIS tam už nie je. DENIS nechá adaptér, ako je, povie to a akciu zavrie. Ak ho už niekto vrátil, uvoľnenie len zavrie záznam. Adaptér, ktorý má stále VLAN od DENIS, ale je teraz na inom virtuálnom switchi, sa tiež nechá, ako je, a uvoľnenie sa odmietne a povie to (4.10.1): skoršia VLAN patrí skoršiemu switchu. Switch, ktorý bol iba premenovaný, sa rozpozná podľa id a VLAN sa vráti; pri karanténe nastavenej pred 4.10.1, alebo keď hostiteľ id nehlási, sa porovnáva iba názov.
* Virtuálny sieťový adaptér drží naraz len jedna akcia DENIS.

## Čo je overené

Len proti simulovanému serveru WinRM v `src/nac_hyperv/connector/tests.rs` (obálky SOAP sú skutočné, PowerShell sa interpretuje): hľadanie VM (adresa, hardvérová adresa, nejednoznačnosť, nezhoda, zoznam, ktorý sa nedá prečítať), stará izolácia s tými istými cmdletmi ako predtým, izolácia adresovaná id, VLAN a odpojenie s presným obnovením (netagovaný, prístupový), rozšírené ACL (vytváranie, identifikácia podľa presných polí, odstraňovanie, oba smery, dve VM), pásmo váh a zoznam osirelých, odmietnutia pri voliteľnom povolení a laboratórnom prepínači, stratené a zahodené odpovede (príkaz, ktorý nikdy nedosiahne dokončený stav, je *nepotvrdený* a stále sa dá uvoľniť), odmietnutý cmdlet (kompenzovaný, nič nezostane, alebo *čiastočne použitý* a stále uvoľniteľný), VM, ktorá bola nahradená alebo je preč, VLAN alebo switch, ktoré zmenil niekto iný, osirelé objekty, vypršanie a to, že heslo sa nikdy neobjaví v účtovnej knihe ani v auditnom zázname.

Správanie, ktoré je neovereným faktom o výrobcovi (v kóde označené **[verify]**):

* `Get-VM -Id '<guid>' | Add-VMNetworkAdapterAcl ...` (VM z rúry) sa správa ako `-VMName` a bez uvedeného adaptéra sa ACL vzťahujú na každý sieťový adaptér VM. (Starý modul predpokladal jeden adaptér na VM.)
* `Get-VMNetworkAdapter` hlási `VMId`, `VMName`, `Name`, `Id`, `MacAddress`, `SwitchName`, `SwitchId` (najlepší odhad: po premenovaní switcha to isté id), `Connected` a `IPAddresses`; `IPAddresses` je vyplnené len pre bežiacu VM s integračnými službami.
* `Add-VMNetworkAdapterExtendedAcl` prijíma `-Action Deny -Direction Inbound|Outbound -LocalIPAddress -RemoteIPAddress -Protocol -LocalPort -RemotePort -Weight -Stateful` a `Remove-VMNetworkAdapterExtendedAcl` s tými istými parametrami odstráni presne to ACL. ACL s **vyššou váhou sa vyhodnocuje prvé**. `Get-VMNetworkAdapterExtendedAcl` hlási polia späť a „any“ píše ako `*` alebo ho necháva prázdne.
* `Set-VMNetworkAdapterVlan -Access -VlanId` a `-Untagged` vrátia adaptér, ako bol; `Get-VMNetworkAdapterVlan` hlási `OperationMode`, `AccessVlanId`, `NativeVlanId` a zoznam povolených.
* `Disconnect-VMNetworkAdapter` zachováva nastavenia VLAN a ACL adaptéra a `Connect-VMNetworkAdapter -SwitchName` ho znova pripojí.
* Nové ACL alebo VLAN zastaví novú prevádzku adaptéra. **Či ACL preruší už otvorené spojenie, nie je overené.** Očakáva sa, že ACL zahodí ďalší paket, ktorý ktorákoľvek strana pošle, pretože switch vidí každý paket portu a obyčajné ACL nemá výnimku „povoliť nadviazané“, ale toto sa nevyskúšalo a môže sa to líšiť podľa verzie Windows Server a podľa ďalších rozšírení switcha na hostiteľovi. Spätné čítanie potvrdzuje, čo hlásia cmdlety; nič nepotvrdzuje, že skompilovaný stav filtrov switcha to už dobehol.
* Príkaz, ktorý po piatich krátkych dopytoch stále beží, je neznámy výsledok, nikdy zlyhanie: na hostiteľovi sa ešte môže dokončiť.

## Obmedzenia

* Jeden hostiteľ na konektor; presunutá VM je odmietnutá.
* Pre akcie s hostiteľom aj pre toky sa prijíma IPv4 aj IPv6.
* Prevádzku medzi dvoma VM na tom istom switchi hostiteľa filtruje ACL na VM, ktorá vlastní koniec; DENIS dá ACL na každý koniec, ktorý je VM tohto hostiteľa.
* Stará izolácia platí pre VM ako celok; karanténa a odpojenie pre jeden adaptér.
* Ukončenie relácií nie je dostupné.

## Prihlasovacie údaje

Heslo WinRM sa ukladá len do šifrovaného úložiska tajomstiev (`nac.hyperv.password`) a posiela sa ako prihlasovací údaj HTTP Basic požiadavky WinRM. Nikdy sa nezapisuje do účtovnej knihy, auditného záznamu ani oznámenia.

## Existujúce inštancie

Inštancie zo starších verzií fungujú ďalej: ten istý názov VM ako cieľ a tie isté cmdlety (prečítať zoznam ACL, pridať obe položky v jednom skripte, prečítať späť). Od 4.6.2 stará cesta preloží názov na tú jednu VM, ktorá ho má (dve VM s jedným názvom sú odmietnuté), zaznamená id tejto VM s blokovaním a zápisy, spätné čítanie a uvoľnenie adresuje týmto id (`Get-VM -Id`): neskôr premenovaná VM alebo iná VM, ktorej sa dá jej starý názov, nespôsobí, že uvoľnenie zasiahne iný stroj. Blokovanie zaznamenané pred 4.6.2 nemá id; jeho uvoľnenie ide podľa názvu a je odmietnuté, kým ten názov majú dve VM. Stará požiadavka *Blokovať…* bola vyradená vo verzii 4.7.0 a stará *Odblokovať…* vo verzii 4.9.0 (obe odpovedajú `410 retired`): DENIS už blokovanie, ktoré vytvorili, neuvoľňuje; uvoľnite ho na zariadení a potom záznam zavrite cez *Vyriešené ručne…* ([Vynucovanie](../enforcement.md)). Test pripojenia len skontroluje, že konfigurácia je úplná: neexistuje neškodná požiadavka WinRM, ktorá by nepomenovala VM, takže sa hostiteľ prvýkrát kontaktuje, keď plánujete blokovanie. Záznamy nových akcií sa uvoľňujú cez zoznam akcií. Zmenilo sa len to, kto záznam píše: riadok účtovnej knihy teraz píše orchestrátor vynucovania, ktorý uplatňuje aj hodinový limit a núdzový vypínač a opečiatkuje riadok inštanciou konektora.

## Kde je zapojený (4.4)

So zaškrtnutým **Čítať virtuálne stroje tohto hostiteľa (len čítanie)** (pre nový konektor zaškrtnuté; konektor vytvorený pred 4.4 zostáva vypnutý, kým to nezaškrtnete) DENIS cez vlastný kanál WinRM tohto konektora (ten istý hostiteľ, používateľ, heslo, pravidlo HTTPS a politika odchádzajúcich spojení) spustí jeden pevný príkaz PowerShell len na čítanie a nakreslí každý virtuálny stroj pod hostiteľom, s virtuálnym switchom každého sieťového adaptéra ako portom a jeho VLAN, keď ide o jednu prístupovú VLAN. Príkaz neobsahuje žiadny cmdlet, ktorý zapisuje, a žiadny text od používateľa ani zo zariadenia. Stačí účet, ktorý smie spustiť `Get-VM` a `Get-VMNetworkAdapter` (skupina Hyper-V Administrators alebo delegované právo na čítanie). Označenia dôkazov:

* **zdokumentované** (skontrolované 2026-11-02, Microsoft Learn, Get-VMNetworkAdapter): rúra `Get-VM | Get-VMNetworkAdapter` (VM sa prijíma z rúry) a `ConvertTo-Json`.
* **najlepší odhad** (stránka Learn neuvádza výstupné vlastnosti; skoršie skripty konektora sa spoliehajú na tie isté mená): `VMId`, `VMName`, `Name`, `MacAddress` ako 12 hexadecimálnych číslic bez oddeľovačov, `SwitchName`, `Connected`, `IPAddresses`, `VlanSetting.OperationMode` a `VlanSetting.AccessVlanId` a `State` VM. Že `ConvertTo-Json` pre jeden prvok zapíše jeden objekt, nie pole: príkaz zoznam zabalí do jedného objektu a parser prijíma oboje.
* **overené**: zatiaľ nič. Na tento príkaz pre DENIS ešte žiadny hostiteľ Hyper-V neodpovedal.

Obmedzenia a čo sa vynecháva:

* Najviac 2000 adaptérov, odpoveď najviac 8 MB, každý text orezaný. Číta sa každých 5 minút. Dlhší zoznam robí čítanie čiastočným (čo sa neprečítalo, si ponecháva, čo sa prečítalo predtým).
* Len hostiteľ, s ktorým tento konektor komunikuje: VM na inom uzle klastra sa nevidí a klaster sa nečíta.
* Adresa sa ukazuje len pre bežiacu VM s integračnými službami, len adresa IPv4, ktorá nie je link-local; VM bez integračných služieb neukazuje žiadnu. Adaptér, ktorý ešte nemá hardvérovú adresu (dynamická, VM nikdy nebola spustená), sa vynecháva.
* Adaptér typu trunk, private-VLAN alebo netagovaný neukazuje žiadnu VLAN. Vlastné adaptéry operačného systému na správu sa nečítajú.
* Hostiteľ nemá známu hardvérovú adresu; zobrazuje sa ako uzol pomenovaný po hostiteľovi (`COMPUTERNAME`).

## Podrobnosti z konzoly

Konzola pod každým poľom ukazuje krátky riadok a za jeho (i) krátku poznámku. Úplné vysvetlenie každého poľa je tu.

- **Nikdy nedávať do karantény tieto názvy VM**: Názvy VM, ako ich ukazuje Hyper-V, alebo id VM. Na tento zoznam dajte VM, v ktorej beží samotný DENIS, a každú VM so smerovačom alebo firewallom.
- **Id karanténnej VLAN (voliteľné)**: VLAN, ktorú ste vytvorili pre karanténu (1 až 4094), s vlastným DHCP, bránou a ACL. DENIS do nej presunie jeden virtuálny sieťový adaptér a späť, a nič iné: o tom, kam VLAN dosiahne, rozhoduje vaša vlastná sieť. DENIS nikdy nevytvára povoľujúce ACL. Ak ho necháte prázdne, karanténa je vypnutá.
- **Povoliť DENIS vytvárať pravidlá zamietnutia na tomto hostiteľovi Hyper-V**: Predvolene vypnuté. Keď je zapnuté, DENIS môže pre každé blokovanie toku vytvoriť jedno zakazujúce ACL na VM, ktorá vlastní koniec toku, s váhou od 60000 do 64999, ktorú si DENIS rezervuje, a po skončení akcie ho znova zmazať. Povoľujúce ACL nikdy nevytvára. Nesprávne zakazujúce ACL môže odrezať prevádzku.

## 4.5.0: kontroly a uvoľnenia

* **Hostiteľ sa zaznamenáva** v zázname akcie (`host`). VM, ktorá už na hostiteľovi nie je, je preč len vtedy, keď
  konektor stále ukazuje na toho hostiteľa a hostiteľ nie je bežiacim uzlom failover klastra (`ClusSvc`). Na uzle
  klastra sa VM mohla presunúť na iný uzol s ACL alebo VLAN od DENIS, takže kontrola zostáva *neznáma* a
  uvoľnenie je odmietnuté s vysvetlením: uvoľnite ho na uzle, na ktorom teraz beží, a potom akciu vyriešte ručne.
* **Uvoľnenie nájde VM podľa jej id a jednej zaznamenanej hardvérovej adresy.** Adaptér pridaný k VM v karanténe alebo
  dynamická adresa, ktorá sa zmenila, už nespôsobí, že uvoľnenie zlyhá navždy; výsledok povie, že adaptéry sa zmenili.
  VM, ktorej id teraz patrí stroju, ktorý nemá spoločnú žiadnu zo zaznamenaných adries, sa stále nikdy nedotkne. Plán
  a použitie si ponechávajú presnú kontrolu.
* **Adaptér pridaný po izolácii** (zakazujúce položky sa pridávali pre adaptéry, ktoré vtedy existovali) necháva akciu
  aktívnu s upozornením.
* **VLAN, ktorú niekto iný zmenil** po tom, ako ju DENIS nastavil: uvoľnenie ju nechá, povie to a akciu zavrie (predtým
  sa odmietalo navždy). VLAN od DENIS už tam nie je.
* **WinRM na zaneprázdnenom hostiteľovi.** DENIS žiada hostiteľa, aby na každý dopyt odpovedal do 15 sekúnd (`OperationTimeout`); hostiteľ, ktorý
  príkaz ešte vykonáva, odpovie chybou časového limitu a DENIS sa pýta znova, celkovo najviac minútu. Zaneprázdnený
  hostiteľ už nevyzerá ako nedostupný. Zápis, ktorý túto minútu vyčerpá, sa nechá na hostiteľovi dokončiť (jeho shell sa
  neukončí); čítanie, ktoré ju vyčerpá, sa ukončí.

## 4.6.2: zoznam port ACL, polovičné blokovanie a záznam akcií

Zdokumentované z kódu; laboratórny beh na hostiteľovi rozhodne, čo pre tie dve polia vypisuje `ConvertTo-Json`.

* Zoznam port ACL sa číta s jeho dvoma enum poľami pretypovanými na text a odpoveď, ktorú DENIS nedokáže prečítať, je chyba, nikdy „žiadne
  položky“: uvoľnenie potom nič neodstráni a povie to, a pravidelná kontrola hlási „nevie určiť“.
* Polovica izolácie (jedna z dvoch zakazujúcich položiek) alebo blokovania toku je odchýlka, nikdy „preč“.
* Keď DENIS nedokáže prečítať vlastný záznam akcií, kontroly „už držané“ odmietnu a zoznam osirelých zlyhá namiesto toho, aby
  každé ACL od DENIS pomenoval ako osirelé.

## 4.10.1: stratené odpovede, viac adaptérov

Zdokumentované podľa kódu; neskúšané na hostiteľovi Hyper-V.

* Odpoveď, ktorá príde vo viacerých častiach, sa dekóduje časť po časti. Odpoveď, ktorá sa nedá dekódovať, príkaz,
  ktorý sa skončí bez návratového kódu, a hostiteľ, ktorý neuvedie vôbec žiadnu VM, znamenajú „nevie určiť“, nikdy
  „preč“ ani „odmietnuté“.
* Blokovanie, ktoré zlyhalo po tom, ako položku prijal prvý z viacerých adaptérov, je *Nepotvrdené* a dá sa uvoľniť;
  predtým sa zaznamenalo ako odmietnuté.
* Uvoľnenie odstráni každú položku, ktorú vie, a pomenuje tú, ktorú nedokázalo.
* Karanténa alebo odpojenie, ktorých adaptér bol z VM odstránený, sa dajú uvoľniť: niet čo vrátiť. Kým je iný adaptér
  VM odpojený alebo v karanténnej VLAN, DENIS nevie určiť, či je to ten istý, a akcia zostáva otvorená pre človeka.
* Izolácia sa posudzuje adaptér po adaptéri: adaptér, na ktorom blokovanie vzniklo a ktorý prišiel o svoje položky, je
  odchýlka, lebo VM cezeň môže komunikovať. Uvoľnenie odstráni položky z adaptérov, ktoré ich majú. Vyžaduje to id
  adaptéra v odpovedi na čítanie ACL portov (najlepší odhad pre skutočného hostiteľa); bez neho a pri akciách
  vytvorených pred 4.10.1 sa VM posudzuje ako celok.

### Zakazujúce položky, ktoré nevytvoril DENIS (4.10.1)

ACL portu nemá meno ani komentár, takže vaša položka, ktorá zakazuje všetku prevádzku, vyzerá presne ako položka
DENIS. DENIS sa riadi vlastným záznamom a adaptérom a odstráni iba to, o čom vie ukázať, že je jeho. Zdokumentované
podľa kódu; neskúšané na hostiteľovi Hyper-V.

* **Pred blokovaním** DENIS položky prečíta znova. Ak VM od plánu dostala takú položku alebo ďalší sieťový adaptér,
  blokovanie sa odmietne a nič sa nezmení. Blokovanie toku sa odmietne rovnako, keď tam už je ACL s jeho váhou a
  poľami.
* **Krok každej položky je v zázname**, aj to, že po odstránení sa videla preč. Ak sa druhá položka nedala odstrániť a
  vy medzitým vytvoríte vlastnú, ďalší pokus vašu nechá.
* **Položka na adaptéri, ktorý pribudol po blokovaní**, je vaša: uvoľnenie ju nechá, nečaká na ňu a povie, že VM môže
  byť stále odrezaná.
* **Keď DENIS nevie určiť**, nič z tej položky neodstráni a akcia zostane otvorená: záznam neukazuje, že ju poslal
  DENIS, adaptér ju uvádza dvakrát, alebo adaptér, na ktorom blokovanie vzniklo, je preč a má ju neznámy. Skontrolujte
  ACL portov VM a potom akciu zavrite cez *Vyriešené ručne*.
* Jeden prípad sa nedá rozlíšiť: položku DENIS ručne odstránite a na tom istom adaptéri vytvoríte rovnakú, kým
  blokovanie platí. Uvoľnenie ju odstráni. Najprv akciu uvoľnite, potom si vytvorte vlastnú položku.

### Dva virtuálne počítače s jedným menom (4.10.1)

* DENIS dovoľuje na jeden virtuálny počítač naraz jedno blokovanie s prístupovými položkami, lebo druhé by pomiešalo
  jeho údaje na vrátenie. Počítače teraz rozlišuje podľa id. Predtým stačilo samotné meno, takže blokovanie `WEB01` na
  jednom hostiteľovi odmietlo blokovanie iného `WEB01` na inom hostiteľovi.
* Id sa porovnáva aj medzi hostiteľmi: virtuálny počítač, ktorý sa živou migráciou presunul na iného hostiteľa, je
  stále ten istý. Kópia importovaná s id originálu sa počíta ako originál a odmietne sa, kým je originál zablokovaný.
* **Skôr vytvorené akcie.** Nič sa nekonvertuje. Každá akcia vytvorená v dialógu reakcie od 4.1 a staršie tlačidlo
  blokovania od 4.6.2 už id má. Akcia staršieho tlačidla spred 4.6.2 má iba meno: počíta sa pre hostiteľa, na ktorom
  vznikla, a pre iný konektor iba vtedy, keď jej vlastný konektor už nie je známy (DENIS vtedy nevie určiť a druhé
  blokovanie odmietne). Aby ste mohli pokračovať, tú akciu uvoľnite.

<!-- source-sha256: 28b345e52ec33ec19d452bb2220b73379cafbd9d6800ea26ecefa0f55e5f59b7 -->
