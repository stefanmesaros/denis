# Konfiguračné súbory (uchovať kópiu konfigurácie zariadenia)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/config-files.md).*

Od 4.11.0 môžete konfiguračné súbory uchovávať pri svojich sieťových prvkoch: bežiacu konfiguráciu switcha, export
firewallu, zálohu kontroléra. Súbor si zo zariadenia uložíte sami a vložíte ho do DENIS v *Sieť → Sieťové prvky*; keď
ho potrebujete, znova si ho stiahnete.

* **DENIS súbor zo zariadenia nesťahuje a nikdy žiadny na zariadenie neposiela.** Je to bezpečné miesto pre súbor,
  ktorý ste urobili vy. Ak chcete konfiguráciu obnoviť, súbor stiahnite a nahrajte ho spôsobom, ktorý má na to samo
  zariadenie.
* **DENIS sa do súboru nepozerá.** Ukazuje jeho názov, veľkosť, čas a kto ho uložil, a povie, keď má súbor rovnaký
  obsah ako skorší súbor toho istého prvku. Rozdiel medzi dvoma súbormi neukazuje.
* Dozvedieť sa, *že* sa konfigurácia zmenila, je iná funkcia: [Zmeny konfigurácie](config-changes.md).

## Kto môže súbory čítať

Konfiguračný súbor často obsahuje heslá, SNMP komunity, kľúče VPN a hashe. Právo stiahnuť ho berte ako právo tieto
údaje poznať.

| Kto | Zoznam | Uložiť | Stiahnuť, odstrániť |
|---|---|---|---|
| Správca celej inštalácie | áno | áno | áno, s opätovným zadaním hesla (alebo s dôkazom, ktorý má účet namiesto neho) |
| Správca lokality, editor, viewer | nie | nie | nie |
| API token, asistent AI (MCP) | nie | nie | nie |
| **MSP s plným prístupom** | **áno** | **áno** | **áno**, s druhým faktorom z posledných 10 minút |
| MSP s prístupom iba na čítanie alebo na čítanie a zápis | áno (zoznam, nie obsah) | nie | nie |
| Konzola spustená s `--insecure-no-auth` | áno (zoznam) | nie | nie |

**Ak váš DENIS spravuje firma cez prepojenie MSP a dali ste jej plný prístup, môže uložené konfigurácie čítať, aj s
každým heslom v nich.** Samostatný prepínač na to nie je. Ak to nechcete, znížte [úroveň](msp-management.md#úrovne)
alebo také súbory sem neukladajte. MSP, ktorý vašu konzolu hostí na vlastnom DENIS, ju môže otvoriť ako správca a má
potom rovnaké práva.

**Každé stiahnutie je v auditnom zázname**, s menom osoby (alebo `msp:<MSP>:<technician>`), sieťovým prvkom, názvom
súboru a jeho SHA-256. Záznam sa zapíše skôr, než súbor odíde: ak sa nedá zapísať, súbor nedostanete. Zaznamenáva sa
aj uloženie a odstránenie. Z obsahu súboru nikdy nič nie je v auditnom zázname, v logu, v [diagnostickom
balíku](operations.md), v reporte ani v exporte.

## Uložiť súbor

1. Uložte si konfiguráciu zo zariadenia (napríklad `show running-config`, export alebo funkcia zálohovania na webovej
   stránke). Ak zariadenie vie tajomstvá v nej vynechať alebo zašifrovať, dajte prednosť tomu.
2. *Sieť → Sieťové prvky*, ponuka **⋯** v riadku, **Konfiguračné súbory…**. Keď už nejaké súbory sú, riadok ukazuje
   ich počet; kliknutie naň otvorí to isté okno.
3. Vyberte súbor, ak chcete, napíšte poznámku („pred zmenou VLAN“), **Uložiť súbor**.

Limity:

| Čo | Limit |
|---|---|
| Jeden súbor | 8 MB (8 388 608 bajtov) |
| Súbory jedného sieťového prvku | 20. Najstarší sa nikdy neodstráni sám: DENIS ďalší odmietne, kým jeden neodstránite |
| Súbory jednej inštalácie (alebo jedného tenanta) | 2 000 a 1 GB v uloženej podobe (komprimované) |
| Názov súboru, poznámka | 120 a 200 znakov |

MSP ukladá cez prepojenie súbory rovnakej veľkosti. Potrebuje to 4.11.0 na oboch stranách: keď je DENIS zákazníka
starší, súbor nad 2 MB sa odmietne vetou, ktorá to povie. Zákazníkovi sa naraz posiela iba jeden taký súbor.

## Stiahnutie a odstránenie

**Stiahnuť…** a **Odstrániť…** si vyžiadajú vaše heslo. Účet, ktorý sa prihlasuje cez single sign-on alebo iba
prístupovým kľúčom (passkey), namiesto toho potrebuje prihlásenie z posledných 10 minút; technik MSP potrebuje druhý
faktor z posledných 10 minút.

Keď odstránite switch alebo konektor, jeho súbory zostanú a dialóg to povie. Potom sú uvedené pod tabuľkou ako súbory
prvkov, ktoré už nie sú nastavené, kým ich správca neodstráni. Súbory sa neodstraňujú podľa veku ani zlúčením či
zmazaním zariadenia. *Vymazať všetky údaje* ich ponechá, tak ako ponechá ostatné nastavenia a samotné sieťové prvky.

## Ako sú uložené

Každý súbor je komprimovaný a šifrovaný (AES-256-GCM) vo vlastnej databáze DENIS, pod kľúčom vytvoreným iba pre tieto
súbory. Tento kľúč je šifrovaný ako každé iné tajomstvo, takže ho nakoniec otvára `secrets.key` ([Správa
kľúčov](key-management.md)).

* **Zálohy** DENIS obsahujú súbory aj ich kľúč, oboje šifrované, aj záloha vytvorená bez tajomstiev: taký súbor by
  nikto nevedel zadať znova. Po obnove sa otvoria iba s tým istým `secrets.key`. Súbory každú zálohu zväčšia.
* **Zmena dátového alebo hlavného kľúča** funguje ako predtým; samotné súbory sa neprepisujú.
* **Keď `secrets.key` nie je ten správny**, DENIS sa spustí, zoznam sa zobrazí a uloženie aj stiahnutie sa odmietnu s
  dôvodom. Nič sa neodstráni: vráťte správny `secrets.key`. Odstránenie funguje stále. Dovtedy sa odmietne aj zmena
  kľúčov. Ak je správny kľúč stratený, sú stratené aj súbory: odstráňte ich a s posledným zmizne aj nepoužiteľný kľúč,
  takže sa dajú ukladať nové súbory. To isté platí po `denis tenant import` tenanta z inej inštalácie bez jej kľúča:
  súbory prišli s ním a nič tu ich nevie otvoriť.
* **Návrat na 4.10.** Staršia verzia súbory neukazuje a nechá ich na pokoji. Odmietne zmeniť alebo konvertovať kľúče,
  kým je tam kľúč súborov, lebo tento riadok nepozná; odmietnutím sa nič nepoškodí. Ako súbory najprv odstrániť, pozri
  [Návrat z V91](operations.md#návrat-z-v91).

## API

Cesty sú v [referencii API](api.md#konfiguračné-súbory-4110). Potrebujú prihláseného správcu; API token sa odmietne.

<!-- source-sha256: 1ead06c2026dced4fd4081faee8fc75d440621a41873b971f9e69d7fe8dbc17f -->
