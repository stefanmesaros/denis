# Zoznam softvérových komponentov (SBOM)

*Toto je strojový preklad, ktorý neskontroloval rodený hovoriaci slovenčiny. Záväzná je [anglická stránka](../../../docs/compliance/SBOM.md).*

SBOM uvádza každý softvérový komponent, ktorý je súčasťou vydania DENIS, s jeho verziou a licenciou, aby ste ho
mohli porovnať s databázami zraniteľností a licenčnými pravidlami bez toho, aby ste nám museli veriť na slovo. Táto
stránka hovorí, kde nájsť SBOM pre DENIS, čo obsahuje, ako ho skenovať a čo nepokrýva.

**Dostupnosť:** súbory SBOM vytvára release workflow od prvého vydania po 2026-10-20. Vydania pred týmto dátumom
ich nemajú; pre ne si rovnaké súbory môžete vytvoriť sami zo zdrojového stromu (pozri
[Vytvorte si ho sami](#vytvorte-si-ho-sami)). Vydania od 4.2.0 ich obsahujú (overené na zverejnených vydaniach
4.2.0, 4.3.0, 4.4.0, 4.5.0 a 4.6.2).

## Kde ho nájdete

Pri každom vydaní sú vedľa programov dva súbory SBOM a jeden súbor s kontrolnými súčtami:

| Súbor | Formát |
|---|---|
| `denis-<version>.cdx.json` | CycloneDX 1.6, JSON |
| `denis-<version>.spdx.json` | SPDX 2.3, JSON |
| `SBOM.sha256` | SHA-256 dvoch súborov vyššie (`sha256sum -c SBOM.sha256`) |

* Na GitHube: stránka vydania danej verzie na <https://github.com/stefanmesaros/denis/releases>, v časti *Assets*.
* Na záložnom serveri na sťahovanie: `https://usedenis.com/releases/<version>/` (tie isté súbory, skopírované, keď
  je zrkadlo nakonfigurované; zrkadlo je iba záloha, hlavným miestom je GitHub).

**Integrita.** Zoznam programov je podpísaný (`SHA256SUMS`, s `SHA256SUMS.sig` a od 4.11.0 aj `SHA256SUMS.sig2`; pozri
[Aktualizácie](../updates.md)).
Súbory SBOM **nie sú** súčasťou tohto podpísaného zoznamu: aktualizačný mechanizmus považuje každú položku `denis-*`
podpísaného zoznamu za program pre platformu, preto sa súbory SBOM kontrolujú samostatným `SBOM.sha256`, ktorý
nie je podpísaný kľúčom vydania. Stiahnite ich zo stránky vydania cez HTTPS a porovnajte s kontrolným súčtom.

## Čo obsahuje

* **Každý Rust crate** v `Cargo.lock`: názov, presná verzia, licenčný výraz, package URL (`pkg:cargo/...`),
  URL projektu a repozitára tam, kde ich crate uvádza, a väzby závislostí medzi crate. Asi 410 crate, pre všetky
  podporované platformy a všetky voliteľné funkcie spolu (takže môže obsahovať crate iba pre Windows alebo iba pre
  macOS, ktorý program pre Linux neobsahuje: opisuje zdrojové vydanie, nie jeden program).
* **Komponenty, ktoré nie sú Rust crate** a ktoré vkladajú dva statické programy pre Linux
  (`denis-x86_64-unknown-linux-musl`, `denis-aarch64-unknown-linux-musl`): knižnica na zachytávanie paketov
  **libpcap** a knižnica C **musl**, ako sú uvedené v `tools/sbom-extra.json`. Ich verzie sú verzie balíkov Alpine
  v zostavovacom obraze `rust:1-alpine` v deň zostavenia; tento repozitár ich nepripína, preto to SBOM uvádza
  a neuvádza verziu. Programy pre Linux s glibc a pre macOS libpcap nevkladajú: načítavajú libpcap systému, na ktorom
  bežia, ktorý preto v SBOM nie je a záplatovať ho musíte vy.
* Samotný produkt ako hlavný komponent (`denis`, verzia vydania, licencia: pozri `LICENSE`).

## Čo neobsahuje

* Operačný systém, vrstvy základného obrazu Docker, váš databázový server (PostgreSQL v nastavení s vysokou
  dostupnosťou) a JavaScript/CSS v konzole: konzola sú obyčajné súbory napísané pre DENIS a nenačítava z internetu
  žiadny skript tretej strany.
* Haše jednotlivých crate: sú v `Cargo.lock`, ktorý je súčasťou zdroja. Nástroj na SBOM ich nekopíruje.
* Polia `licenseConcluded` v CycloneDX/SPDX sú pre crate `NOASSERTION`: zobrazená licencia je tá, ktorú uvádza
  crate, nie právne posúdenie. Posúdený súhrn je v `THIRD-PARTY-LICENSES.md`.

## Skenovanie

Funguje ktorýkoľvek skener, ktorý číta CycloneDX alebo SPDX. Príklady (skener nainštalujte z jeho vlastného projektu):

```sh
# Grype
grype sbom:./denis-4.11.0.cdx.json

# Trivy
trivy sbom ./denis-4.11.0.cdx.json

# OSV-Scanner
osv-scanner --sbom=denis-4.11.0.cdx.json
```

(Verziu nahraďte tou, ktorú ste stiahli.) Zhoda znamená, že verzia crate zodpovedá bezpečnostnému upozorneniu. Sama
o sebe nedokazuje, že je DENIS zasiahnutý: upozornenie sa môže týkať funkcie, ktorú DENIS nevolá, alebo platformy,
na ktorej nebeží. DENIS kontroluje vlastné závislosti proti databáze upozornení RustSec každý deň
(`cargo audit` a `cargo deny`, workflow `dependency-audit.yml`); upozornenie, ktoré DENIS akceptuje, by bolo
zdôvodnené v `.cargo/audit.toml`; od 4.9.0 nie je akceptované žiadne. Ak skener nahlási niečo, čo podľa vás má
váhu, nahláste to podľa postupu v [SECURITY.md](../../../SECURITY.md).

## Vytvorte si ho sami

Zo zdrojového kódu vydania (potrebujete nástroje Rust a `python3`). Skript je v zdrojovom strome v `tools/`;
súbory vydania ani táto verejná dokumentácia ho neobsahujú:

```sh
sh tools/sbom.sh            # writes target/sbom/denis-<version>.cdx.json and .spdx.json
```

Skript nainštaluje `cargo-sbom` v pripnutej verzii, ak chýba, prečíta `Cargo.lock`, zlúči
`tools/sbom-extra.json` a skontroluje, že oba výstupy sú platný JSON s očakávaným počtom položiek. Výstup má
zakaždým nové náhodné sériové číslo a časovú pečiatku, takže dva behy sa líšia iba v týchto poliach.

<!-- source-sha256: 8c7e523696c800540f8e09ee24968a38c4e742b1038c1c771aaf97e032de9e7a -->
