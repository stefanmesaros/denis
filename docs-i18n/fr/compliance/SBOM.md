# Nomenclature logicielle (SBOM)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/compliance/SBOM.md) fait foi.*

Un SBOM énumère chaque composant logiciel qui fait partie d’une version de DENIS, avec sa version et sa licence, afin que vous puissiez le vérifier contre les bases de vulnérabilités et les règles de licences sans nous croire sur parole. Cette page dit où trouver le SBOM de DENIS, ce qu’il contient, comment l’analyser et ce qu’il ne couvre pas.

**Disponibilité :** les fichiers SBOM sont produits par le workflow de publication à partir de la première version réalisée après le 2026-10-20. Les versions antérieures n’en ont pas ; pour celles-ci, vous pouvez générer vous-même les mêmes fichiers à partir de l’arbre source (voir [Générez-le vous-même](#générez-le-vous-même)). Les versions à partir de la 4.2.0 les contiennent (vérifié sur les versions publiées 4.2.0, 4.3.0, 4.4.0, 4.5.0 et 4.6.2).

## Où le trouver

Chaque version contient deux fichiers SBOM et un fichier de somme de contrôle à côté des programmes :

| Fichier | Format |
|---|---|
| `denis-<version>.cdx.json` | CycloneDX 1.6, JSON |
| `denis-<version>.spdx.json` | SPDX 2.3, JSON |
| `SBOM.sha256` | SHA-256 des deux fichiers ci-dessus (`sha256sum -c SBOM.sha256`) |

* Sur GitHub : la page de la version sur <https://github.com/stefanmesaros/denis/releases>, sous *Assets*.
* Sur l’hôte de téléchargement de repli : `https://usedenis.com/releases/<version>/` (les mêmes fichiers, copiés quand le miroir est configuré ; le miroir n’est qu’un repli, GitHub est l’emplacement principal).

**Intégrité.** La liste des programmes est signée (`SHA256SUMS`, avec `SHA256SUMS.sig` et, à partir de la 4.11.0,
`SHA256SUMS.sig2` ; voir [Mises à jour](../updates.md)). Les fichiers SBOM **ne font pas** partie de cette liste
signée : le mécanisme de mise à jour traite chaque entrée `denis-*` de la liste signée comme un programme pour une
plateforme, les fichiers SBOM sont donc vérifiés avec le fichier séparé `SBOM.sha256`, qui n’est pas signé avec la clé
de publication. Téléchargez-les depuis la page de la version en HTTPS et comparez avec la somme de contrôle.

## Ce qu’il contient

* **Chaque crate Rust** de `Cargo.lock` : nom, version exacte, expression de licence, URL de paquet (`pkg:cargo/...`),
  URL du projet et du dépôt quand la crate les déclare, et les arêtes de dépendance entre crates. Environ 410 crates,
  pour toutes les plateformes prises en charge et toutes les fonctionnalités facultatives réunies (il peut donc lister
  une crate propre à Windows ou à macOS que le programme Linux ne contient pas : il décrit la version source, pas un
  binaire précis).
* **Les composants qui ne sont pas des crates Rust** et que les deux programmes Linux statiques (`denis-x86_64-unknown-linux-musl`, `denis-aarch64-unknown-linux-musl`) embarquent : la bibliothèque de capture de paquets **libpcap** et la bibliothèque C **musl**, telles que listées dans `tools/sbom-extra.json`. Leurs versions sont celles des paquets Alpine de l’image de compilation `rust:1-alpine` le jour de la compilation ; ce dépôt ne les fige pas, le SBOM le dit donc et ne donne aucune version. Les programmes Linux glibc et macOS n’embarquent pas libpcap : ils chargent la libpcap du système sur lequel ils tournent, qui n’est donc pas dans le SBOM et qu’il vous revient de corriger.
* Le produit lui-même comme composant principal (`denis`, la version de la publication, licence : voir `LICENSE`).

## Ce qu’il ne contient pas

* Le système d’exploitation, les couches de l’image de base Docker, votre serveur de base de données (PostgreSQL dans la configuration à haute disponibilité) et le JavaScript/CSS de la console : la console est faite de simples fichiers écrits pour DENIS et ne charge aucun script tiers depuis Internet.
* Les hachages des crates individuelles : ils sont dans `Cargo.lock`, qui fait partie des sources. L’outil SBOM ne les copie pas.
* Les champs `licenseConcluded` de CycloneDX/SPDX valent `NOASSERTION` pour les crates : la licence affichée est celle que la crate déclare, pas un examen juridique. Le résumé examiné est dans `THIRD-PARTY-LICENSES.md`.

## L’analyser

Tout scanner qui lit CycloneDX ou SPDX convient. Exemples (installez le scanner depuis son propre projet) :

```sh
# Grype
grype sbom:./denis-4.11.0.cdx.json

# Trivy
trivy sbom ./denis-4.11.0.cdx.json

# OSV-Scanner
osv-scanner --sbom=denis-4.11.0.cdx.json
```

(Remplacez la version par celle que vous avez téléchargée.) Une correspondance est une version de crate qui concorde avec un avis. Ce n’est pas en soi la preuve que DENIS est touché : l’avis peut concerner une fonction que DENIS n’appelle pas, ou une plateforme sur laquelle il ne tourne pas. DENIS vérifie ses propres dépendances contre la base d’avis RustSec chaque jour (`cargo audit` et `cargo deny`, le workflow `dependency-audit.yml`) ; un avis que DENIS accepte serait justifié dans `.cargo/audit.toml` ; à partir de la 4.9.0, aucun n’est accepté. Si un scanner signale quelque chose qui vous semble important, signalez-le comme décrit dans [SECURITY.md](../../../SECURITY.md).

## Générez-le vous-même

À partir d’un checkout des sources d’une version (chaîne d’outils Rust et `python3` nécessaires). Le script est dans l’arbre source sous `tools/` ; les fichiers de la version et cette documentation publique ne le contiennent pas :

```sh
sh tools/sbom.sh            # writes target/sbom/denis-<version>.cdx.json and .spdx.json
```

Le script installe `cargo-sbom` dans une version figée s’il manque, lit `Cargo.lock`, fusionne `tools/sbom-extra.json` et vérifie que les deux sorties sont du JSON valide avec le nombre d’entrées attendu. La sortie comporte à chaque fois un nouveau numéro de série aléatoire et un nouvel horodatage, deux exécutions ne diffèrent donc que par ces champs.

<!-- source-sha256: 8c7e523696c800540f8e09ee24968a38c4e742b1038c1c771aaf97e032de9e7a -->
