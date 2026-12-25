# White-label vzhľad

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../docs/branding.md).*

Správca môže zariadiť, aby portál vyzeral ako vlastný produkt zákazníka: **Nastavenia → Vzhľad**.

| Nastavenie | Účinok |
|---|---|
| Názov produktu | Názov karty prehliadača, hlavička, prihlasovacia stránka, tlačený report. Najviac 40 znakov. |
| Akcentová farba | Tlačidlá, vybrané karty, grafy, nadpisy reportov. Text na nej sa automaticky zmení na čierny alebo biely, aby bol čitateľný. „Použiť predvolenú modrú“ ju obnoví. |
| Predvolená téma | **Automaticky** sa riadi svetlým alebo tmavým nastavením zariadenia, **Deň** a **Noc** vynútia jedno z nich. Platí pre ľudí, ktorí si tému sami nevybrali; tlačidlo ◐/☀/☾ v hlavičke ju pre daný prehliadač vždy prebije. |
| Predvolený jazyk | Jazyk konzoly pre ľudí, ktorí si žiadny nevybrali (pozri nižšie). |
| Prihlasovacia správa | Nahradí slogan pod názvom na prihlasovacej stránke (najviac 300 znakov). |
| Logo | PNG, JPEG, GIF alebo WebP, najviac 256 KB. Zobrazuje sa v hlavičke, na prihlasovacej stránke a v tlačenom reporte. |

## Jazyky

Konzola hovorí **anglicky, nemecky (Deutsch), francúzsky (Français), španielsky (Español) a slovensky (Slovenčina)**.
Predvolená je angličtina. Jazyk si môže každý zmeniť výberom v hlavičke (alebo na prihlasovacej stránke);
voľba sa zapamätá v danom prehliadači. Správca nastavuje **predvolený jazyk** v *Nastavenia → Vzhľad*:
platí pre ľudí, ktorí si žiadny nevybrali. Vstavaná dokumentácia sa v menu a hlavičke riadi jazykom
konzoly; samotné stránky sú v angličtine.

Čo je preložené: každé menu, tlačidlo, popisok, dialóg, hlásenie, detekčné pravidlá a ich nastavenia, zistenia
a to, čo s nimi robiť, rady zobrazované pri upozorneniach, zobrazenie súladu a typy zariadení a názvy ikon.
Čo preložené nie je: samotný text upozornenia (napríklad „Entrance camera contacted known-bad address …“) a
jeho riadky „prečo takéto skóre“, pretože sa pri vzniku upozornenia zaznamenávajú v angličtine a v tejto podobe
ostávajú v databáze, v auditnom zázname a v tom, čo sa posiela do Slacku, e-mailom alebo do SIEM; názvy, ktoré
píšete vy; a chybové hlásenia API, z ktorých sú tie bežné v konzole preložené. Dátumy a čísla sa riadia jazykom.

## Čo je dobré vedieť

* **Logá SVG sa odmietajú.** SVG môže obsahovať skript a logo sa poskytuje z vlastnej adresy portálu,
  preto sa prijímajú len skutočné rastrové obrázky. Typ súboru sa určuje z jeho obsahu, nie z názvu.
* Vzhľad je **čitateľný bez prihlásenia** (potrebuje ho prihlasovacia stránka) a neobsahuje nič okrem položiek
  vyššie. Meniť ho môžu iba správcovia a každá zmena sa zapisuje do auditného záznamu.
* Všetky hodnoty sa zobrazujú ako obyčajný text, nikdy ako HTML.
* Veľmi svetlá akcentová farba na nočnej téme (alebo veľmi tmavá na dennej) sa môže ťažko čítať;
  ak povoľujete obe, vyberte strednú farbu.
* API: `GET /api/branding` (verejné), `PUT /api/branding` (správca, JSON), `PUT|DELETE /api/branding/logo`
  (správca, surové telo s obrázkom). Pozri [referenciu API](api.md).

<!-- source-sha256: eea1dc7b8bc19ffe0e2efb4ef492a5039f8a4d9a18bd06e19dc1d85f463bbb2c -->
