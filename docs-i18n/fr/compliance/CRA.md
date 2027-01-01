# Préparation au Cyber Resilience Act

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/compliance/CRA.md) fait foi.*

Cette page décrit comment DENIS est préparé pour le **règlement sur la cyberrésilience (Cyber Resilience Act)** (règlement (UE) 2024/2847, le « CRA »). Elle est écrite pour les clients, leurs examinateurs de sécurité et les auditeurs. Elle dit ce qui existe aujourd’hui, où se trouvent les preuves et ce qui reste ouvert. Rien sur cette page n’est une déclaration de conformité.

**DENIS n’est pas conforme au CRA, n’est pas certifié et ne porte pas le marquage CE.** Il est conçu pour s’aligner sur les exigences du CRA et est préparé en vue d’une évaluation de la conformité. Lorsque cette page dit « preuve », elle désigne un fichier ou un document qu’un lecteur peut ouvrir et vérifier.

## Objet et périmètre

* **Produit.** DENIS (Device Enumeration & Network Inventory Security) est un logiciel de détection et de réponse réseau avec une fonction facultative de contrôle d’accès au réseau (application des mesures) : il découvre les appareils passivement et activement, lève des alertes et, lorsqu’un administrateur l’autorise, bloque ou met en quarantaine des appareils au moyen de pare-feu, de commutateurs et de contrôleurs. C’est un produit comportant des éléments numériques au sens du CRA : un logiciel avec une connexion de données qui s’exécute sur le matériel du client ou dans un conteneur. Un agent distant est le même programme exécuté dans un autre mode.
* **Développé dans l’Union européenne (Slovaquie).**
* **Fabricant :** Štefan Mesároš, une personne physique pour le moment. DENIS n’est pas encore vendu et aucune entité juridique n’existe ; une entité juridique sera établie avant la première vente et cette page la nommera alors. Contact sécurité : mail@usedenis.com. L’adresse postale pour la déclaration UE de conformité **sera indiquée par le fabricant** lorsque la déclaration sera préparée.
* **Ce que couvre cette page :** l’édition Community et la licence commerciale, qui sont le même programme, dans tous ses modes (autonome, maître, agent), le programme d’installation, le mécanisme de mise à jour et l’image de conteneur.
* **Ce qu’elle ne couvre pas :** les outils de licence réservés au fournisseur (`license_issuer`, `license_portal`, jamais livrés), les services tiers auxquels DENIS parle, et votre propre déploiement (réseau, durcissement de l’hôte, sauvegardes).

## État aujourd’hui

* DENIS **n’est pas vendu actuellement.** Les licences sont délivrées manuellement sur demande. L’édition Community est publiée sur GitHub sous la DENIS Community License.
* Le CRA est entré en vigueur le **10 décembre 2024.** Les obligations de signalement des fabricants (vulnérabilités activement exploitées et incidents graves, article 14) s’appliquent à partir du **11 septembre 2026**, et le règlement s’applique intégralement à partir du **11 décembre 2027.**
* La date de signalement est déjà passée. La question de savoir s’il s’applique à un produit qui n’est pas vendu mais distribué sous forme d’édition gratuite relève d’un conseiller juridique ; **cette page suppose que oui** et le processus ci-dessous est construit pour pouvoir être suivi dès le premier jour (voir [Traitement des vulnérabilités](#traitement-et-signalement-des-vulnérabilités)).
* Les dates et numéros d’articles sur cette page sont tirés du règlement tel que le mainteneur le lit. C’est une aide à la lecture, pas un avis juridique. Vérifiez-les par rapport au texte officiel avant de vous y fier.

## Classification du produit (hypothèse)

Le CRA classe les produits en une catégorie par défaut, la **classe I** et la **classe II** (annexe III). L’annexe III cite entre autres les pare-feu et les systèmes de détection et de prévention des intrusions en classe II, et les systèmes de gestion de réseau et les systèmes de gestion des informations et des événements de sécurité (SIEM) en classe I.

DENIS fait de la détection et de la réponse réseau, et sa fonction d’application agit sur des pare-feu, des commutateurs et des contrôleurs. Il est donc **prudemment supposé relever de la classe II**, qui exige une **évaluation de la conformité par un tiers** (par un organisme notifié) au lieu de l’évaluation propre du fabricant.

La **classification définitive et la voie d’évaluation de la conformité doivent être confirmées avec un organisme notifié ou un conseiller juridique.** D’ici là, DENIS ne revendique ni conformité, ni certification, ni marquage CE.

## Comment DENIS correspond aux exigences essentielles (annexe I)

La partie I de l’annexe I énumère les propriétés de sécurité qu’un produit doit avoir ; la partie II énumère la manière dont les vulnérabilités doivent être traitées. Le tableau les regroupe par thème. « Preuve » indique où le mécanisme est décrit ou peut être vérifié. « État » est l’appréciation honnête du mainteneur ; « partiel » signifie qu’une partie nommée manque.

### Partie I : propriétés du produit

| Exigence (thème) | Mécanisme de DENIS | Preuve | État |
|---|---|---|---|
| Sécurisé dès la conception, fondé sur les risques | Modèle de menace avec un tableau des contrôles bien par bien ; revues de conception et revues de code avant les versions ; le modèle de sécurité de l’application des mesures est écrit | [docs/security.md](../security.md) (Modèle de menace), [NAC.md](../../../NAC.md), comptes rendus de revue, conservés par le mainteneur et remis aux auditeurs sur demande | partiel : pas encore d’évaluation indépendante |
| Sécurisé par défaut | La console n’écoute que sur la boucle locale par défaut ; HTTPS activé par défaut avec un certificat généré ; aucun identifiant par défaut, le premier mot de passe administrateur est aléatoire, écrit une fois dans un fichier que seul le compte de service peut lire (jamais dans le journal) et doit être changé ; l’application des mesures est désactivée tant qu’un administrateur ne l’active pas ; les connecteurs et actions expérimentaux sont derrière des interrupteurs de laboratoire désactivés sur une nouvelle installation et jamais activés par une mise à niveau ; Autopilot et les actions des règles désactivés par défaut | [docs/security.md](../security.md), [docs/deployment.md](../deployment.md), [docs/enforcement.md](../enforcement.md), `src/nac_lab.rs` | fait pour les points cités |
| Aucune vulnérabilité exploitable connue lors de la mise sur le marché | `cargo audit` et `cargo deny` quotidiens contre la base RustSec ; tâche d’audit en CI ; un avis accepté nécessite une justification écrite (aucun à partir de la 4.9.0) | `.github/workflows/dependency-audit.yml`, `.github/workflows/ci.yml`, `.cargo/audit.toml`, `deny.toml` | fait : les deux tournent sur GitHub, l’audit chaque jour ; à partir de la 4.9.0, aucun avis n’est accepté (RUSTSEC-2023-0071 a quitté l’arbre avec les bibliothèques d’authentification unique) |
| Contrôle d’accès et authentification | Rôles (lecteur, éditeur, administrateur), autorisations par site, hachages de mots de passe Argon2id, verrouillage et limites de débit, clés d’accès, codes d’une application d’authentification, authentification unique facultative (OpenID Connect), jetons de session stockés uniquement en SHA-256, jetons d’API liés au compte créateur et révocables ; les actions d’application nécessitent une autorisation distincte et le mot de passe de la personne | [docs/security.md](../security.md) (Limites de connexion, Clés d’accès, TOTP), `src/auth.rs`, `src/access.rs`, `src/nac_perm.rs` | fait ; l’authentification unique n’a pas été éprouvée contre un vrai fournisseur d’identité (indiqué dans docs/security.md) |
| Confidentialité des données | HTTPS pour la console et le canal des agents (TLS 1.2/1.3 ; les agents épinglent l’autorité du maître, aucune option pour sauter la vérification) ; identifiants d’intégration et secrets d’application d’authentification stockés en texte chiffré AES-256-GCM sous une clé hors de la base ; secrets exclus des sauvegardes par défaut | [docs/security.md](../security.md), `src/secrets.rs` | partiel : **aucun chiffrement au repos** pour la base d’inventaire (utilisez le chiffrement de disque) ; le fichier de base de données est protégé par des permissions réservées au propriétaire (mode 0600) |
| Intégrité des données et des programmes | Les versions sont vérifiées avec deux signatures sur `SHA256SUMS` (Ed25519 et, à partir de la 4.11.0, SLH-DSA ; clés intégrées au programme) ; le programme d’installation vérifie la signature avant d’installer ; le mécanisme de mise à jour la vérifie avant de remplacer le programme ; les plans d’application stockés ne servent qu’une fois ; chaque action d’application est écrite dans un registre avant que l’appareil soit touché | [docs/updates.md](../updates.md), [RELEASING.md](../../../RELEASING.md), `packaging/install.sh`, `src/update.rs`, `src/nac_plan.rs` | fait |
| Minimisation des données | Observation passive ; aucune télémétrie ; les requêtes sortantes qu’une installation par défaut fait d’elle-même sont listées et chacune peut être désactivée | [docs/security.md](../security.md) (Connexions sortantes) | fait |
| Disponibilité et résilience | Le superviseur de capture réessaie de lui-même les interfaces de capture manquantes ou en échec ; les tâches de longue durée sont supervisées et redémarrées ; tables bornées et limites par requête ; limites de débit de connexion et de jetons ; haute disponibilité à deux nœuds sur PostgreSQL | `src/capture_supervisor.rs`, `src/supervisor.rs`, [docs/high-availability.md](../high-availability.md) | partiel : la haute disponibilité est mesurée sur une seule machine ; pas encore de verrouillage par époque des écritures en base (prévu) |
| Surface d’attaque limitée | S’exécute en utilisateur non privilégié avec seulement `CAP_NET_RAW` et `CAP_NET_ADMIN`, `NoNewPrivileges`, `ProtectSystem=strict` dans le fichier de service ; chaque analyseur de paquets vérifie les bornes et est testé par fuzzing ; Content-Security-Policy stricte ; chaque route a un rôle et une classe distante, et un test fait échouer la compilation si l’une manque | `packaging/install.sh`, [docs/security.md](../security.md) (Vérifications effectuées), `src/web/policy.rs`, `src/web/remote_policy.rs`, `fuzz/` | fait ; les campagnes de fuzzing ont été courtes (indiqué dans docs/security.md) |
| Réduire l’impact d’un incident | Arrêt d’urgence de l’application et limite horaire ; réseaux protégés et liste des appareils à ne pas toucher ; actions limitées dans le temps annulées ; un connecteur n’agit jamais sur son propre équipement ; actions automatiques seulement par des voies conditionnées et expérimentales avec une période d’essai ; isolation des locataires (une base de données par client) | [docs/enforcement.md](../enforcement.md), [NAC.md](../../../NAC.md), [docs/multi-tenancy.md](../multi-tenancy.md) | fait en simulation ; **la plupart des capacités d’application ne sont pas encore validées sur du matériel réel** (voir ci-dessous) |
| Journalisation et surveillance | Journal d’audit des connexions, de la configuration et de chaque action d’application avec les anciennes et nouvelles valeurs ; centre de notifications ; export des événements, des constats et du journal d’audit vers un SIEM (syslog CEF/LEEF/JSON) | [docs/export.md](../export.md), [docs/alerting.md](../alerting.md), `src/notice.rs` | fait ; le journal d’audit n’est ni signé ni à écriture unique |
| Suppression sûre des données et des réglages | `denis erase`, *Effacer toutes les données* dans la console, programme d’installation `--uninstall --purge` (et `--purge-storage` pour d’autres disques) | [docs/deployment.md](../deployment.md), [docs/operations.md](../operations.md) | fait |
| Mises à jour de sécurité | **Les mises à jour de sécurité automatiques sont activées par défaut, avec désactivation possible** (4.2) : une version stable signée de la ligne mineure en cours s’installe d’elle-même, avec les mêmes étapes de signature, de somme de contrôle, de sauvegarde et de retour arrière qu’une installation manuelle, jamais pendant qu’une action d’application est en cours ; les nouvelles versions mineures ou majeures attendent l’administrateur. Un réglage la désactive (administrateurs, audité avec l’ancienne et la nouvelle valeur) ; tant qu’elle est désactivée, Santé affiche un avis permanent. Une installation qui existait avant la 4.2 conserve son comportement et la question lui est posée une fois. La console vérifie toutes les 6 heures et installe tout le reste sur action d’un administrateur ou à une heure choisie ; les agents distants suivent le choix du maître dans sa ligne de version, sauf si un mode a été enregistré pour eux | [docs/updates.md](../updates.md#mises-à-jour-de-sécurité-automatiques), `src/update/auto.rs`, `src/update.rs`, `src/agent_update.rs` | fait dans le code et les tests (4.2) ; sur les installations existantes, actif seulement après l’accord de l’administrateur |

### Partie II : traitement des vulnérabilités

| Exigence (thème) | Mécanisme de DENIS | Preuve | État |
|---|---|---|---|
| Identifier et documenter les composants (SBOM) | Nomenclatures CycloneDX et SPDX issues de `Cargo.lock` plus libpcap et musl statiques, jointes à chaque version | [SBOM.md](SBOM.md), `tools/sbom.sh`, `tools/sbom-extra.json` | fait : la tâche de publication les joint (vérifié sur les versions publiées à partir de la 4.2.0) |
| Corriger sans délai ; mises à jour de sécurité | Les correctifs sont publiés sous forme de versions de correction de la ligne mineure concernée par le chemin de mise à jour signé, et s’installent automatiquement là où les mises à jour de sécurité automatiques sont activées ; une version qui corrige un problème de sécurité est marquée (`SECURITY-RELEASE`, listée dans sa liste de sommes de contrôle signée ; sur usedenis.com dans le manifeste signé ; une étiquette pour la console uniquement, [RELEASING.md](../../../RELEASING.md)) et annoncée par un avis de haute importance là où elle ne s’installe pas d’elle-même | `CHANGELOG.md`, [docs/updates.md](../updates.md#mises-à-jour-de-sécurité-automatiques), [RELEASING.md](../../../RELEASING.md) | fait ; pas de flux séparé réservé aux versions de sécurité |
| Tests et revues réguliers | Environ 12 700 tests automatisés, des cibles de fuzzing pour les analyseurs d’entrées non fiables, clippy avec les avertissements traités comme des erreurs, un script de prépublication qui s’arrête au premier échec, des revues de code avant les versions | `tools/pre-release.sh`, `.github/workflows/ci.yml`, `fuzz/`, [RELEASING.md](../../../RELEASING.md) | partiel : **pas encore de test d’intrusion indépendant** |
| Divulguer publiquement les vulnérabilités corrigées | Avis de sécurité GitHub pour les problèmes confirmés ; les personnes qui signalent sont créditées sauf si elles préfèrent ne pas l’être | [SECURITY.md](../../../SECURITY.md) | le processus existe ; aucun avis n’a encore été publié selon ce processus |
| Politique de divulgation coordonnée des vulnérabilités | Signalement privé via GitHub ; accusé de réception sous 3 jours ouvrables ; évaluation et plan de correction ou d’atténuation sous 30 jours pour les problèmes graves ; jusqu’à 90 jours avant publication | [SECURITY.md](../../../SECURITY.md) | fait |
| Adresse de contact pour les signalements | Signalement privé de vulnérabilités de GitHub dans l’onglet Security du dépôt, ou mail@usedenis.com | [SECURITY.md](../../../SECURITY.md) | fait : signalement privé de vulnérabilités de GitHub, ou courriel à mail@usedenis.com pour les personnes sans compte GitHub |
| Distribution sécurisée des mises à jour | Liste de sommes de contrôle signée, HTTPS, un second hôte de téléchargement utilisé seulement quand GitHub est inaccessible (mêmes règles de signature, aucune redirection) | [docs/updates.md](../updates.md), `tools/mirror-hosting.md` | fait |
| Correctifs de sécurité accompagnés d’avis | Les correctifs sont livrés dans des versions normales ; la barre de mise à jour et le journal des changements disent à l’administrateur ce qui a changé | [docs/updates.md](../updates.md), `CHANGELOG.md` | fait en tant qu’engagement : les correctifs de sécurité sont toujours gratuits (voir période de support) ; il n’existe pas de flux de versions réservé à la sécurité |

## Traitement et signalement des vulnérabilités

**Réception des signalements (aujourd’hui).** Les signalements arrivent par le signalement privé de vulnérabilités de GitHub ou par courriel à mail@usedenis.com ([SECURITY.md](../../../SECURITY.md)). Le mainteneur accuse réception sous 3 jours ouvrables et donne une évaluation et un plan de correction ou d’atténuation sous 30 jours pour les problèmes graves.

**Les trouver nous-mêmes.** Une vérification des dépendances tourne chaque jour (`cargo audit`, `cargo deny`) ; une exécution en échec est signalée par GitHub au propriétaire du dépôt (selon ses réglages de notification). La nomenclature permet aux clients d’exécuter leurs propres scanners (voir [SBOM.md](SBOM.md)).

**Signalement aux autorités (article 14).** Le CRA demande aux fabricants de notifier les vulnérabilités activement exploitées et les incidents graves via une plateforme unique de signalement exploitée par l’ENISA et le CSIRT national : une alerte précoce dans les 24 heures suivant la prise de connaissance, une notification dans les 72 heures et un rapport final ensuite (14 jours après la disponibilité d’un correctif pour une vulnérabilité, un mois après la notification pour un incident ; confirmez les délais exacts par rapport au texte officiel). **Décidé :** le fabricant (Štefan Mesároš) dépose ces rapports et décide si une vulnérabilité est activement exploitée. Le processus :

1. Un signalement ou un constat (vérification propre, audit des dépendances, signalement extérieur) est évalué le jour de son arrivée.
2. Le fabricant décide s’il existe des éléments montrant que la vulnérabilité est exploitée dans la nature. Si oui, ce moment déclenche le délai de 24 heures ; la décision et son heure sont notées.
3. L’alerte précoce, la notification à 72 heures et le rapport final sont déposés sur la plateforme de signalement de l’ENISA.
4. Les utilisateurs concernés sont informés par la barre de mise à jour et `CHANGELOG.md`, et par un avis de sécurité GitHub.

**Encore ouvert, à décider par le fabricant :**

* un suppléant désigné pour les cas où le fabricant n’est pas disponible ;
* le CSIRT national coordinateur et l’inscription sur la plateforme de signalement de l’ENISA quand elle sera disponible ;
* s’il sera proposé une liste de diffusion pour les avis de sécurité (il n’en existe pas).

**Informer les utilisateurs.** Une vulnérabilité corrigée est décrite dans `CHANGELOG.md` et, lorsqu’elle est confirmée et grave, dans un avis de sécurité GitHub. La barre de mise à jour de la console informe les administrateurs qu’une nouvelle version est disponible.

## Période de support

**Période de support décidée :**

* Chaque version majeure (par exemple 4.x) reçoit des correctifs de sécurité pendant **au moins cinq ans** à partir de sa première publication.
* Les nouvelles fonctions ne vont que dans la version la plus récente.
* La ligne mineure actuelle et la précédente reçoivent toujours les correctifs de sécurité.
* Les correctifs de sécurité sont **toujours gratuits**.

Tant que [SECURITY.md](../../../SECURITY.md) et la page de téléchargement ne sont pas mis à jour pour dire la même chose, ils reprennent encore la formulation antérieure, plus étroite (« seulement la dernière version et la branche `main` » tant que le projet est jeune) ; cette page énonce l’engagement visé. **Reste à faire :** indiquer la date de fin de support de chaque version sur la page de téléchargement et dans la console, et décider ce que « pris en charge » couvre au-delà des correctifs de sécurité.

## Lacunes connues et prochaines étapes

1. **Évaluation de la conformité.** Confirmer la classe et choisir un organisme notifié pour l’évaluation par un tiers ; aucun n’a été contacté. Les normes harmonisées pour le CRA ne sont pas encore disponibles, l’évaluation se fera donc directement par rapport aux exigences essentielles (ou par rapport à une spécification commune, si elle est publiée).
2. **Test d’intrusion indépendant.** Prévu, par des personnes indépendantes, une fois l’ensemble des fonctions figé ; pas encore réalisé. Un résumé sans détails techniques sera publié ensuite ([SECURITY.md](../../../SECURITY.md), [docs/security.md](../security.md)).
3. **Validation matérielle de l’application.** Sur les 22 types de connecteurs, 25 capacités (sur des commutateurs SNMP, Omada, MikroTik, UniFi, FortiGate, Palo Alto, AWS et Cisco FTD) ont été validées sur du matériel réel, dans le bac à sable du fournisseur ou dans un compte de laboratoire, chacune au niveau indiqué dans [validation](../nac/validation.md) ; tout le reste est testé contre des simulations de l’interface documentée du fournisseur et étiqueté expérimental ([NAC_HARDWARE_VALIDATION.md](../../../NAC_HARDWARE_VALIDATION.md)).
4. **Période de support :** décidée (voir ci-dessus) ; publier les dates de fin de support et aligner SECURITY.md.
5. **Mises à jour de sécurité automatiques par défaut** : fournies depuis la 4.2 pour les nouvelles installations (avec désactivation possible) ; la question est posée une fois à une installation qui existait auparavant, qui reste telle quelle jusqu’à ce que l’administrateur choisisse (voir le tableau).
6. **Dossier de documentation technique** (annexe VII) : description de la conception et du développement, évaluation des risques, preuves d’essais, liste des normes appliquées. Les éléments existent dans le dépôt ; ils ne sont pas encore rassemblés en un dossier contrôlé.
7. **Déclaration UE de conformité et marquage CE :** non délivrés ; ils suivent une évaluation réussie.
8. **Plateforme unique de signalement :** inscription et processus interne (voir ci-dessus).
9. **Le chiffrement au repos** de la base d’inventaire n’est pas fourni par DENIS ; le chiffrement de disque est recommandé. (Les identifiants d’intégration et, depuis la 4.2, les secrets d’application d’authentification sont stockés scellés avec une clé conservée hors de la base.)
10. **Journal d’audit signé :** le journal d’audit peut être exporté vers un SIEM mais n’est pas infalsifiable à lui seul.
11. **SBOM et audit quotidien :** la tâche de publication joint les fichiers SBOM à chaque version (vérifié sur les versions publiées à partir de la 4.2.0), et la vérification quotidienne des dépendances s’exécute selon la planification ; une exécution en échec est lue et traitée par le mainteneur.
12. **Coordonnées du fabricant** pour la déclaration : le nom et le contact sont fixés (voir Périmètre) ; l’entité juridique à établir avant la première vente et l’adresse postale restent ouvertes.

## Informations pour les auditeurs

| Quoi | Où |
|---|---|
| Description du produit, fonctions, limites des éditions | [README.md](../../../README.md), [docs/index.md](../index.md), [docs/licensing.md](../licensing.md) |
| Architecture, emplacement de chaque sous-système, ce qui est vérifié | [ARCHITECTURE.md](../../../ARCHITECTURE.md) |
| Modèle de menace, contrôles, limitations connues, vérifications effectuées | [docs/security.md](../security.md) |
| Modèle de sécurité de l’application des mesures | [NAC.md](../../../NAC.md), [docs/enforcement.md](../enforcement.md) |
| État de la validation matérielle | [NAC_HARDWARE_VALIDATION.md](../../../NAC_HARDWARE_VALIDATION.md), la matrice générée dans [docs/enforcement.md](../enforcement.md) |
| Multi-locataires et isolation | [docs/multi-tenancy.md](../multi-tenancy.md) |
| Haute disponibilité | [docs/high-availability.md](../high-availability.md), [HA_DEPLOYMENT.md](../../../HA_DEPLOYMENT.md) |
| Politique de signalement des vulnérabilités | [SECURITY.md](../../../SECURITY.md) |
| Mécanisme de mise à jour et signature | [docs/updates.md](../updates.md), [RELEASING.md](../../../RELEASING.md), `SHA256SUMS`, `SHA256SUMS.sig` et `SHA256SUMS.sig2` sur chaque version |
| Nomenclature logicielle | [SBOM.md](SBOM.md) ; les fichiers sont joints à chaque version à partir de la 4.2.0 |
| Licences tierces | [THIRD-PARTY-LICENSES.md](../../../THIRD-PARTY-LICENSES.md), `deny.toml` |
| Vérifications des dépendances | `.github/workflows/dependency-audit.yml`, `.github/workflows/ci.yml`, `.cargo/audit.toml` |
| Processus de publication et contrôles de prépublication | [RELEASING.md](../../../RELEASING.md), `tools/pre-release.sh`, `.github/workflows/release.yml` |
| Tests | `src/` (tests unitaires à côté du code), `tests/` (tests d’intégration), `fuzz/` (cibles de fuzzing) |
| Historique des changements | `CHANGELOG.md` |
| Travaux ouverts | [ROADMAP.md](../../../ROADMAP.md) |

Les revues de code internes ne sont pas publiées. Les comptes rendus de revue et les fichiers qui ne vivent que dans le dépôt source (conceptions plus anciennes dans `archive/`) sont remis aux auditeurs sur demande, sous accord de confidentialité. Un résumé public de la pratique de revue figure à la section suivante.

## Pratique de revue

* **Tests automatisés :** environ 12 700 fonctions de test dans l’arbre source (tests unitaires dans `src/`, tests
  d’intégration dans `tests/`, comptés le 2027-01-01), environ 130 scripts de test de la console, plus 43 cibles de
  fuzzing pour les analyseurs d’entrées non fiables. Clippy s’exécute avec les avertissements traités comme des
  erreurs et `tools/pre-release.sh` s’arrête au premier échec.
* **Revues de code avant les versions.** La version 4.2 a fait l’objet d’une revue à effort maximal des changements de la 4.2 par plusieurs examinateurs indépendants, et les versions 4.6.0 à 4.6.2 ont chacune eu une revue de l’ensemble du code (la 4.6.2 aussi une revue d’ingénierie indépendante). Chaque constat a été vérifié et corrigé avec un test de non-régression ou consigné pour une version ultérieure.
* **Dépendances :** vérifiées chaque jour contre la base RustSec ; une nomenclature accompagne chaque version.
* **Non publiés :** les rapports de revue complets. Ils sont remis aux auditeurs sur demande, sous accord de confidentialité.
* **Test d’intrusion indépendant :** prévu, par des personnes indépendantes, une fois l’ensemble des fonctions figé ; un résumé sans détails techniques sera publié ensuite.

## Résumé des décisions

Décidé par le fabricant : fabricant et lieu de développement (ci-dessus) ; contact sécurité mail@usedenis.com et signalement privé GitHub ; rapports de l’article 14 déposés par le fabricant ; support de sécurité de cinq ans par version majeure, correctifs de sécurité toujours gratuits ; revues internes non publiées, résumé ici ; test d’intrusion prévu. Les mises à jour de sécurité automatiques sont activées par défaut pour les nouvelles installations et peuvent être désactivées (la section sur le mécanisme de mise à jour décrit la mise en œuvre). Encore ouvert : suppléant pour les signalements, inscription auprès du CSIRT, entité juridique et adresse postale, classification définitive et organisme notifié.

<!-- source-sha256: 7cce8776fdd08790056f9007cc1469e0bcd8873d00fd0ba4266da293181524f9 -->
