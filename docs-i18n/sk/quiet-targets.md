# Tiché ciele (experimentálne)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/quiet-targets.md).*

Tichý cieľ je adresa, ktorú nemá žiadne zariadenie, alebo TCP port zariadenia, ktorý by nemalo používať nič. Vy ho
pomenujete; odvtedy vám DENIS povie, keď sa naň niekto pýta. Program, ktorý v sieti hľadá zariadenia, nájde takú
adresu tým, že sa opýta na každú z nich, a kto sa pri písaní adresy pomýli, opýta sa na ňu omylom.

**DENIS pre tichý cieľ na nič neodpovedá a v sieti nič nemení.** Iba si požiadavku všimne. Nikdy kvôli nej nezačne
akciu: adresu odosielateľa si môže nastaviť ktokoľvek, kto rámec posiela, takže požiadavka nie je dôkazom, ktoré
zariadenie ju poslalo.

Tiché ciele prišli s 4.11.0. Sú experimentálne a predvolene vypnuté: vyskúšané so zaznamenanou a ručne vytvorenou
prevádzkou, zatiaľ nie v sieťach zákazníkov.

## Zapnutie

1. *Nastavenia → Zachytávanie → Tiché ciele → Zapnúť…*. DENIS si vyžiada vaše heslo. Túto kartu vidí iba správca celej
   inštalácie; nikomu inému sa zoznam neukáže.
2. Pravidlo *Dotknutý tichý cieľ* je nové, takže čaká na stránke *Pravidlá*, kým ho nezapnete. Kým čaká, karta to
   hovorí.
3. *Pridať tichý cieľ*.

## Výber cieľa

* **Adresa.** Musí ležať v sieti, ktorú DENIS na danej lokalite monitoruje, a nesmie ju mať žiadne zariadenie. DENIS
  odmietne vlastné adresy siete, svoju vlastnú adresu, adresu routera a adresu agenta. **Vyberte takú, ktorá je mimo
  každého rozsahu DHCP:** DENIS rozsahy nepozná. Keď adresu neskôr dostane nejaké zariadenie, cieľ sa už nesleduje a
  zoznam to povie. Kým DENIS nevie prečítať svoj zoznam zariadení, nevie, kto adresu má: nehlási nič a požiadavku
  započíta.
* **Port.** Vyberte zariadenie a TCP port, ktorý na ňom nič nepoužíva. DENIS vidí spojenia medzi miestnymi
  zariadeniami iba vtedy, keď ich zaznamenáva (*Nastavenia → Zachytávanie → Sieťové rozhranie*), a iba tam, kde sa k
  nemu prevádzka
  dostane, napríklad cez zrkadlový port. Keď zariadenie zlúčite s iným, cieľ prejde na zariadenie, ktoré zostane.
* **IPv6.** Potrebuje `--ipv6`. Celú sieť IPv6 nikto neprehľadáva, preto vyberte adresu, ktorú by niekto mohol uhádnuť
  (nízku) alebo niekde prečítať. Switch môže požiadavku IPv6 poslať iba na porty, ktoré o ňu požiadali; senzor na
  bežnom porte ju potom nevidí, zrkadlový port áno (najlepší odhad, neskúšané na skutočných switchoch).

Pomenovať môžete 32 cieľov. Zariadenia, ktoré iné hľadajú zámerne, napríklad inventarizačný nástroj, uveďte v
*Zariadenia, ktoré sa môžu pýtať bez upozornenia*, alebo pri upozornení použite *Povoliť toto zariadenie pre tento
cieľ*.

## Čo upozornenie hovorí

| Čo bolo vidieť | Skóre |
|---|---|
| Niekto sa na adresu pýtal (ARP alebo IPv6 neighbour discovery) | 40 |
| Niekto skúsil spojenie na port | 50 |
| Zariadenie spojenie na port prijalo | 60 |

Skóre nikdy nedosiahne úroveň „vysoká“, nech má pravidlo akúkoľvek váhu. Kanál, ktorý posiela iba dôležité
upozornenia, ho pošle aj tak. Za hodinu je na jeden cieľ najviac päť upozornení, jedno na každého odosielateľa, a
najviac dvadsať spolu; zvyšok sa započíta.

Upozornenie menuje zariadenie, ktoré požiadavka uviedla ako odosielateľa, s rozhraním a VLAN, keď sú známe. Nikdy nie
je súčasťou incidentu. Incident toho istého zariadenia ho ukazuje v časti *Tiež zaznamenané*; zavretie incidentu
upozornenie nezavrie.

## Kto upozornenie nikdy nevyvolá

Sám DENIS a jeho agenti, brána, routery a prístupové body a zariadenia, ktoré ste povolili. Počítajú sa na karte.
Požiadavka od routera znamená, že ten, kto sa pýtal, je za ním, a DENIS nevie povedať kto. Zariadenie je tu
prístupovým bodom, routerom alebo firewallom iba vtedy, keď tento typ zadal človek; vlastný odhad DENIS sa nepočíta,
lebo sa opiera o to, čo zariadenie hovorí samo o sebe. V inštalácii s [vysokou dostupnosťou](high-availability.md)
DENIS nepozná hardvérovú adresu druhého uzla: ak sa pýta na cieľ, povoľte ho.

Hardvérová adresa, ku ktorej DENIS ešte nemá zariadenie, sa započíta a nehlási.

## Čo DENIS dokáže vidieť

Pri každom cieli karta hovorí **Požiadavky**, **Pripojenia** alebo **Nedá sa určiť**. *Nedá sa určiť* znamená, že
DENIS tam za posledný deň nevidel vôbec žiadnu požiadavku alebo žiadne spojenie. Vtedy „nič nebolo vidieť“ nič
nehovorí.

* Na adresu sa pýta iba v jej vlastnom segmente siete. Požiadavka z iného segmentu príde ako požiadavka routera.
* Požiadavka, ktorej rozhranie nie je známe alebo ktorá prišla od agenta staršieho než 4.11.0, sa započíta a
  upozornenie nevyvolá.
* Adresa patrí jednej sieti jednej lokality. Tá istá adresa v inej [oddelenej sieti](multi-tenancy.md) je iná adresa.
* Kto posiela veľmi veľa požiadaviek, môže jednu ukryť: DENIS sleduje najviac 128 adries (32 pri IPv6) jedného
  odosielateľa za päť sekúnd, 50 000 odosielateľov naraz a 1 000 pozorovaní medzi dvoma vyhodnoteniami.
* Časť inštalácie, ktorá patrí zákazníkovi, nemá vlastné zachytávanie; jej ciele sa sledujú cez jej agentov.
* S váhou pravidla 0 sa na nič nepozerá a nič sa nepočíta.
* Počty sú v pamäti a po spustení DENIS začínajú odznova.

## Kto čo vidí

Zoznam je pre správcov inštalácie. Nie je v žiadnom exporte, nedá sa prečítať API tokenom, nie je nástrojom pre
asistentov AI a MSP ho cez svoje prepojenie prečítať nemôže. Upozornenie menuje ten jeden cieľ, ktorého sa týka, a ide
tam, kam idú vaše upozornenia: do vašich kanálov, do vášho SIEM a, ak ich používate, k MSP a do funkcií AI. Každá
zmena je v auditnom zázname s číslom cieľa, bez jeho adresy.

<!-- source-sha256: 602d4fd4545ffa90b2973c7a00c15cecf67db078fe71f723fed5975a4254171b -->
