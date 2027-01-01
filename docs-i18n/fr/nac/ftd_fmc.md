# Application des mesures : Cisco Secure Firewall Management Center (FMC)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/ftd_fmc.md) fait foi.*

Pilote des pare-feu Cisco Secure Firewall Threat Defense (FTD) gérés de façon centralisée (anciennement Firepower Management Center).

État : **Le blocage d’un appareil par l’objet dynamique est vérifié dans le bac à sable Cisco DevNet, sur un FMC virtuel 7.7.12, le 29 octobre 2026. Tout le reste de ce connecteur est Expérimental.** « Vérifié » signifie exactement ce qui a été exécuté : *Tester la connexion* ; le plan ; l’application, qui s’est terminée `enforced` (la correspondance d’adresse a été ajoutée à l’objet dynamique, confirmée par la relecture de DENIS et par une connexion indépendante et neuve au FMC) ; la levée, qui s’est terminée `restored` (la correspondance avait de nouveau disparu, confirmée de la même façon) ; et l’objet de test a été supprimé ensuite. C’était un FMC virtuel, pas un appareil physique, et DENIS ne l’appelle pas du matériel réel. Toujours Expérimental, vérifié uniquement contre un faux FMC dans les propres tests de DENIS : le blocage par un groupe réseau (avec déploiement), la quarantaine (objet dynamique et groupe réseau) et le blocage de flux avec une règle de refus. Terminer les sessions n’est pas possible par l’API REST de FMC.

Usage en laboratoire : le blocage d’un appareil par l’objet dynamique n’a besoin d’aucun interrupteur de laboratoire. Toute autre action de ce connecteur a besoin des deux interrupteurs sous *Réglages → Politique de réponse* : *Autoriser les connecteurs expérimentaux (usage en laboratoire)* et *Autoriser les actions expérimentales (usage en laboratoire)*, et porte la marque Expérimental. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

Cette page concerne un appareil FTD géré par un FMC. Un appareil FTD géré sur le boîtier lui-même (FDM) correspond à un autre connecteur.

## Deux façons d’agir, et laquelle choisir

| | Objets dynamiques | Groupes réseau et déploiements |
|---|---|---|
| Utilisés pour | Bloquer l’appareil, Quarantaine | Bloquer l’appareil, Quarantaine, **Bloquer un flux** |
| Ce que DENIS écrit | Une adresse ajoutée aux *correspondances* (mappings) d’un objet dynamique que vous avez créé (puis retirée) | Un objet hôte, ajouté à un groupe réseau que vous avez créé (ou, pour un flux, une règle d’accès de refus en tête de la politique d’accès), puis un **déploiement** |
| Déploiement | **Aucun.** FMC pousse la modification vers les appareils (exige FMC 7.0 ou ultérieur, **[verify]**) | **Oui.** Une tâche qui dure de quelques secondes à environ dix minutes |
| Modifications en attente d’autres personnes | Non touchées | Un déploiement emporte chaque modification en attente sur les appareils listés, DENIS **refuse** donc tant qu’un autre administrateur en a |
| Vitesse | Secondes | Minutes |

Utilisez les objets dynamiques quand vous le pouvez. Utilisez les groupes réseau quand votre version de FMC n’a pas d’API d’objet dynamique, ou quand vous voulez bloquer un seul flux. Sur un FMC sur lequel d’autres personnes travaillent aussi, préférez les objets dynamiques : un déploiement publie les modifications en attente de tout le monde sur les appareils listés, et DENIS refuse de déployer tant qu’il y en a.

## Ce que DENIS peut faire

| Action | Méthode | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|---|
| **Bloquer l’appareil** | `dynamic_object` | L’adresse de l’appareil, comme correspondance de l’objet dynamique que vous avez nommé pour les blocages. | Il ne crée ni ne modifie jamais la règle d’accès qui utilise l’objet. Il ne retire qu’une adresse qu’il y a mise lui-même, et refuse une adresse déjà présente dans l’objet. |
| **Bloquer l’appareil** | `network_group` | Un objet hôte `denis-<tag>-<id>`, ajouté au groupe réseau que vous avez nommé pour les blocages, puis un déploiement vers les appareils que vous avez listés. | Il ne crée ni ne modifie jamais la règle qui utilise le groupe. Il refuse un groupe vide et ne retire jamais le dernier membre d’un groupe. |
| **Quarantaine** | `quarantine_dynamic_object`, `quarantine_network_group` | La même chose, dans un second objet dynamique ou groupe réseau que vous avez créé pour la quarantaine. | Il ne crée jamais de règle d’autorisation et ne modifie jamais vos règles. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles d’accès pour cet objet ou ce groupe (DHCP, DNS, un serveur de remédiation). DENIS ne les vérifie pas. |
| **Bloquer un flux** | `deny_rule` | Une règle d’accès de **blocage** `denis-<tag>-<id>` pour exactement un hôte source, un hôte destination et, en option, un protocole et un port ou une plage de ports, placée en tête de la politique d’accès que vous avez nommée et vérifiée à cet endroit, plus un objet hôte pour chaque adresse, puis un déploiement. Dans les deux sens : une seconde règle `denis-<tag>-<id>-r`. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur ce pare-feu*. Refus uniquement : aucun chemin du code ne construit de règle allow, trust ou monitor. Jamais un réseau, un nom ou une adresse autre que les deux hôtes. L’ICMP n’est pas construit. |
| Désactiver le port | Pas disponible | | Un pare-feu n’a pas de port d’accès que DENIS puisse couper. |
| Terminer les sessions | Pas disponible | | FMC n’a aucun appel REST qui mette fin aux connexions d’une adresse. |

Chaque objet que DENIS crée porte `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` dans sa description (un objet hôte) ou son commentaire (une règle d’accès). Le texte que vous avez tapé comme motif n’est jamais envoyé au FMC. DENIS ne supprime que les objets qui portent sa propre étiquette de propriétaire. Un objet au nom de style DENIS qui ne porte pas l’étiquette n’est jamais touché, et l’action est refusée.

Une correspondance d’objet dynamique n’est qu’une adresse : elle n’a ni nom ni description, elle ne porte donc aucune marque. DENIS enregistre dans les données d’annulation de l’action que l’adresse n’était pas dans l’objet auparavant, et ne l’en retire qu’à cause de cet enregistrement. Les correspondances ne sont donc pas listées comme orphelins.

## Le déploiement

Une modification de la configuration du FMC ne fait rien sur un appareil tant qu’une tâche de déploiement ne la pousse pas, et **un déploiement emporte chaque modification en attente sur les appareils qu’il nomme, qui que ce soit qui l’ait faite, et affecte chaque appareil qui y figure.** C’est le fait le plus important concernant les groupes réseau et les règles sur un FMC, et DENIS traite le déploiement comme une partie de l’action, et non comme une note de bas de page :

* **DENIS refuse de déployer tant que quelqu’un d’autre a des modifications en attente.** Avant la première écriture, il lit les modifications en attente des appareils que vous avez listés (`deployabledevices` et `pendingchanges`, qui a fait chacune) et refuse quand l’une appartient à un autre compte. S’il ne peut pas lire qui les a faites, il refuse aussi. Il les relit juste avant de déployer. Votre propre travail DENIS antérieur inachevé, fait avec le même compte FMC, ne compte pas.
* **Le déploiement est attendu.** DENIS lance la tâche et interroge son état pendant dix minutes au plus, pour une levée aussi. La fenêtre Réagir, le plan et la levée le disent (4.11.0). L’action reste *en attente* pendant qu’il attend, et les étapes enregistrent la durée.
* **Un déploiement n’est jamais présumé.** L’action n’est *appliquée* que quand la tâche a signalé une réussite, que les appareils listés ne montrent rien en attente, et que la configuration se relit telle que DENIS l’a écrite. Une tâche encore en cours quand l’attente se termine, ou dont la réponse est perdue, laisse l’action *non confirmée* : elle reste active, expire comme les autres, et une vérification ou une levée ultérieure la règle.
* **Un déploiement qui échoue ne publie rien.** DENIS supprime ses propres objets en attente (aucun déploiement n’est nécessaire pour cela, puisque rien n’a été déployé). L’action se termine en *échec*. Si même ce retrait est refusé, elle se termine *partielle* et reste levable.
* **La levée** déploie de nouveau le retrait quand quelque chose de l’action a pu atteindre les appareils (un déploiement qui s’est terminé sans réponse utilisable compte). Une levée qui a besoin d’un déploiement alors qu’un autre administrateur a des modifications en attente **ne change rien et reste active**, bruyamment, et est retentée plus tard.
* **Quels appareils.** Le déploiement va aux appareils listés dans les réglages du connecteur, par nom ou identifiant, et à eux seulement. Une politique d’accès attribuée aussi à d’autres appareils laisse ces appareils avec une modification en attente que personne ne déploie ; attribuez-la uniquement aux appareils listés.
* **Interruption.** Selon ce qui est en attente par ailleurs, un déploiement peut interrompre brièvement l’inspection du trafic sur un appareil (FMC redémarre le processus d’inspection pour certaines modifications, **[verify]**). Le plan le dit pour chaque action qui déploie.

Les modifications d’objets dynamiques n’ont besoin de rien de tout cela et ne sont pas retenues par les modifications en attente d’autres personnes.

## Configuration

1. **Un compte FMC dédié** à DENIS, avec accès à l’API REST. Son rôle doit pouvoir lire et écrire des objets (objets réseau, groupes réseau et, pour les objets dynamiques, objets dynamiques), lire et écrire la politique d’accès (uniquement pour les blocages de flux), lire les appareils et déployer la configuration (uniquement pour les groupes réseau et les blocages de flux). Un rôle personnalisé avec exactement ces droits vaut mieux qu’Administrator (**[verify]** les noms exacts des autorisations de votre version de FMC). Restreignez la connexion du compte à la machine DENIS si votre FMC le permet. Utilisez un compte différent de ceux que les gens utilisent dans l’interface web : les modifications en attente sont distinguées par nom de compte, et celles de DENIS sont les seules qui ne le gênent pas. Une nouvelle connexion avec le même compte peut aussi mettre fin au jeton de la session antérieure (constaté sur FMC 7.7.12 : « Access token invalid » alors qu’une personne était connectée avec le compte de DENIS).
2. **Objet de blocage (mode objet dynamique).** Dans FMC, créez un objet dynamique de type IP (*Objects → Object Management → Dynamic Objects*) et **votre propre règle d’accès** qui bloque le trafic depuis ou vers lui, placée haut dans la politique. Saisissez son nom dans *Nom de l’objet dynamique de blocage*.
3. **Groupe de blocage (mode groupe réseau, facultatif).** Créez un groupe réseau avec **au moins un membre** (un hôte de remplacement tel que 192.0.2.255, une adresse de documentation jamais routée), et votre propre règle qui le bloque. FMC ne conserve pas un groupe vide, et DENIS refuse d’en utiliser un. Saisissez son nom dans *Nom du groupe réseau de blocage*.
4. **Objet ou groupe de quarantaine (facultatif).** La même chose, pour la quarantaine, et **vos propres règles d’accès** qui autorisent ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et bloquent le reste. Laissez vide pour désactiver la quarantaine.
5. **Appareils de déploiement** (modes groupe réseau et flux) : les appareils FTD par nom ou identifiant, tels que FMC les montre.
6. **Politique d’accès** (blocages de flux uniquement) : le nom de la politique d’accès dans laquelle DENIS écrit ses règles de refus.
7. *Réseau → Équipements* → **Cisco Secure Firewall Management Center (FMC)** → **Ajouter** : URL de base, nom d’utilisateur, mot de passe, en option le domaine, les objets et groupes ci-dessus, les appareils, la politique, *Ne jamais bloquer ces adresses IP* (DENIS lui-même, la passerelle, le FMC, les adresses de gestion des FTD). Avec un certificat FMC auto-signé, collez le certificat dans *Certificat FMC épinglé* au lieu de désactiver la vérification.
8. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des règles d’accès sur ce pare-feu. C’est désactivé par défaut, et DENIS ne créera aucune règle tant que c’est désactivé ; une règle créée auparavant est quand même retirée à la levée de son action. L’activer demande à nouveau votre mot de passe et est écrit dans le journal d’audit. Une mauvaise règle de refus peut couper du trafic.

## Comment un blocage de flux est construit

La règle est `denis-<tag>-<id>`, action **BLOCK** (pas block-with-reset), source un objet hôte `denis-<tag>-<id>-src`, destination `denis-<tag>-<id>-dst`, et pour un protocole le littéral de port de destination (TCP est le protocole 6, UDP le 17, un port unique ou une plage, ou tout le protocole quand aucun port n’est donné), journalisée au début de la connexion. Elle est créée dans la section obligatoire avec *insert before rule 1*, elle est donc en premier. DENIS relit ensuite les règles : seules les propres règles de DENIS (même étiquette de propriétaire) peuvent se trouver avant elle. Si elle n’a pas atterri en tête, DENIS la retire et l’action se termine en *échec*. Après le déploiement, il vérifie de nouveau la même chose. Une politique vide ne prend aucune position. La vérification régulière des actions actives lit les règles dans la politique d’accès dans laquelle l’action les a écrites (son identifiant est enregistré), pas dans celle que les réglages nomment aujourd’hui ; un FMC injoignable, qui refuse la connexion ou répond une erreur est *impossible à dire*, jamais *retiré* (4.6.1).

Les règles que la politique hérite d’une politique d’accès parente, et les règles de préfiltre, sont évaluées avant les règles de cette politique et peuvent quand même autoriser le flux. DENIS ne peut pas les voir ; le plan le dit. Les règles d’accès FTD correspondent aux adresses réelles (non traduites), une destination derrière un NAT statique est donc reconnue par son adresse réelle, pas par son adresse publique : indiquez l’adresse réelle dans le blocage (documenté par Cisco pour l’ASA et montré dans ses exemples pour le FTD ; pas vérifié par nous sur un appareil). Les connexions déjà ouvertes peuvent continuer jusqu’à ce que l’appareil les réévalue.

## Jetons, domaines et limites de l’API

* **Connexion.** DENIS se connecte avec le nom et le mot de passe du compte (authentification Basic, une seule demande de jeton) au début de chaque action et ne garde aucun jeton ensuite. Utilisez un compte pour DENIS seul : une autre connexion avec le même compte peut mettre fin au jeton de DENIS au milieu d’une action. Un jeton dure 30 minutes ; quand il expire au milieu d’une action, DENIS le renouvelle (jusqu’à trois renouvellements), puis se reconnecte. Le mot de passe ne va que dans l’en-tête `Authorization` de la demande de jeton, est lu dans le magasin de secrets chiffré et n’est jamais journalisé ni écrit dans le registre.
* **Domaines.** Sans nom de domaine, le domaine par défaut du compte est utilisé. Un domaine donné par nom ou UUID est recherché dans la liste que FMC renvoie à la connexion, et DENIS refuse de s’exécuter quand le compte n’y a pas accès. Tant que le connecteur a des actions actives, un changement de domaine est refusé comme un changement d’adresse (*actions d’application actives*) : leur levée chercherait dans l’autre domaine. Il en va de même pour le domaine d’un serveur Check Point Multi-Domain.
* **Limite de débit.** L’API du FMC accepte environ 120 requêtes par minute depuis une adresse (**[verify]**). DENIS se cadence en dessous. Quand le FMC répond 429, il attend le `Retry-After` qu’on lui donne (au plus 30 secondes, au plus trois fois) et répète la requête, qui n’a pas été traitée. Quand l’attente s’épuise, l’action est refusée sans rien modifier, jamais marquée « inconnue ».
* **Les listes** sont lues page par page, au plus 40 pages de 200.
* **Réponses perdues.** Une écriture que le FMC a acceptée mais dont la réponse a été perdue est *inconnue* : DENIS relit le résultat, et les noms d’objets sont déterministes, une nouvelle tentative trouve donc ce qui est déjà là au lieu d’en créer un second.
* **Un à la fois.** Pour un groupe réseau (remplacé en entier) et pour les règles, DENIS détient un verrou par connecteur pendant qu’il travaille, relit le groupe juste avant d’écrire et vérifie ensuite que rien de ce qui était dans le groupe ne manque. Si quelqu’un d’autre a modifié le groupe à ce moment et qu’une entrée a été perdue, DENIS la remet et s’arrête.

## Orphelins

DENIS liste les objets hôtes et les règles d’accès qui portent son étiquette de propriétaire mais n’appartiennent à aucune action active, et n’en retire un que quand vous le demandez, et seulement quand il porte l’étiquette. Un objet hôte retiré est d’abord sorti de vos groupes de blocage et de quarantaine (sans jamais laisser un groupe vide). Le retrait d’un orphelin déploie quand des appareils sont listés, avec le même refus tant qu’un autre administrateur a des modifications en attente. Les objets avec une autre étiquette de propriétaire appartiennent à une autre installation de DENIS et sont ignorés.

## Ce qui est vérifié

**Contre un FMC en fonctionnement, le 29 octobre 2026.** Secure Firewall Management Center 7.7.12 dans le bac à sable Cisco DevNet (un FMC partagé avec un FTD virtuel géré en 7.2.9), avec la version publiée DENIS 4.3.0. C’était un test de l’API REST : rien n’y a été déployé, et ce n’est pas un test sur du matériel.

* `POST /api/fmc_platform/v1/auth/generatetoken` avec authentification Basic répond 204 avec le jeton d’accès, le jeton de renouvellement et `DOMAIN_UUID` dans des en-têtes dont les noms ont une casse différente de celle documentée (DENIS lit les noms d’en-têtes sans tenir compte de la casse).
* Les listes de la version du serveur, des appareils, des groupes réseau, des hôtes, des réseaux, des objets dynamiques et des politiques d’accès ; la création et la suppression d’un objet dynamique.
* Les appels de correspondance. DENIS 4.3.0 envoyait `POST .../object/dynamicobjects/{id}/mappings?action=add` (et `?action=remove`), que FMC 7.7.12 refuse avec HTTP 400 (« Invalid query parameter for the POST operation ») : FMC n’a pas de paramètre `action`, et tout `DELETE` sur les correspondances est refusé aussi. Les formes qui fonctionnent, et que DENIS utilise maintenant :
  * ajout : `POST .../object/dynamicobjects/{id}/mappings` avec `{"mappings": ["192.0.2.77"]}` (201) ;
  * retrait : `POST .../object/dynamicobjectmappings` avec `{"remove": [{"mappings": ["192.0.2.77"], "dynamicObject": {"id": "...", "name": "...", "type": "DynamicObject"}}]}` (201) ; le même point de terminaison prend `{"add": [...]}` ;
  * relecture : `GET .../object/dynamicobjects/{id}/mappings` (DENIS lit `items[]` comme des adresses en clair ou des objets avec `mapping`, et `mappings[]`).
* Un plan de blocage par un objet dynamique.

**Contre le faux FMC** de `src/nac_ftd_fmc/tests.rs` et `src/nac_ftd_fmc/tests/orch_tests.rs` (le faux refuse le paramètre `action` comme le vrai) : la connexion, la recherche du domaine, le renouvellement des jetons, la pagination, la cadence, le traitement des 429 et le certificat épinglé ; le *Tester la connexion* de la console (lecture seule) ; les correspondances d’objets dynamiques (ajout, retrait par le point de terminaison groupé, relecture de la présence et de l’absence, une adresse déjà présente, un objet manquant ou du mauvais type, réponses perdues) ; les blocages et la quarantaine par groupe réseau avec un déploiement (objet hôte, écriture du groupe, déploiement, levée avec un second déploiement) ; les modifications en attente d’un autre administrateur (au moment du plan, entre le plan et l’application, illisibles, et à la levée) ; un déploiement lent, échoué, refusé ou sans fin ; un groupe vide et le dernier membre ; un groupe qui perd un membre pendant l’écriture ; des objets étrangers aux noms de style DENIS ; les règles de flux (position, deux sens, port, politique vide, une règle qui n’atterrit pas en tête, création refusée, réponse perdue) ; les orphelins par la marque.

**Non vérifié :** si les appareils gérés appliquent ensuite la correspondance de l’objet dynamique ; la quarantaine ; le mode groupe réseau et les règles de flux (ils nécessitent un déploiement, qui n’a pas été fait sur le FMC partagé du bac à sable) ; les orphelins ; la haute disponibilité.

Comportements qui sont encore des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* Les appareils reçoivent une modification de correspondance d’objet dynamique **sans déploiement** (FMC 7.0 ou ultérieur).
* Un `PUT` de groupe réseau remplace la liste `objects` et accepte le corps tel qu’il a été lu, sans `links` ni `metadata`. FMC ne conserve pas un groupe vide.
* `POST .../policy/accesspolicies/{id}/accessrules?section=mandatory&insertBefore=1` met la règle en premier ; la liste des règles les renvoie dans l’ordre d’évaluation ; `newComments` revient sous la forme `commentHistoryList`. Un nom de règle peut faire 50 caractères (ceux de DENIS en font au plus 40).
* `GET .../deployment/deployabledevices` liste les appareils qui ont des modifications en attente ; `GET .../deployabledevices/{id}/pendingchanges` nomme qui les a faites (`lastUser`) ; `POST .../deployment/deploymentrequests` répond avec une tâche dont `GET .../job/taskstatuses/{id}` rapporte l’état (réussie, en cours, échouée).
* Créer ou supprimer un objet hôte qu’aucune politique n’utilise ne fait pas apparaître de modifications en attente sur un appareil.
* Le nombre de requêtes que l’API autorise (120 par minute), la durée de vie du jeton (30 minutes) et les trois renouvellements.
* Le fait qu’un déploiement redémarre le processus d’inspection, et ce qui arrive au trafic pendant ce temps, dépend des modifications qu’il emporte et de vos réglages FTD.

## Limites

* Uniquement les objets et groupes réseau, les règles d’accès et les objets dynamiques. Aucune politique NAT, de préfiltre, d’intrusion ou de fichiers n’est lue ou écrite.
* La règle est placée en tête de la section obligatoire d’une seule politique d’accès. Aucun autre point d’ancrage n’est proposé.
* Des hôtes IPv4 et IPv6, jamais un réseau, une plage ou un nom.
* Le trafic entre deux appareils du même sous-réseau ne passe pas par le pare-feu, et aucune règle sur celui-ci ne l’arrête.
* Une correspondance d’objet dynamique n’a pas de marque, DENIS ne peut donc ni lister ni nettoyer les correspondances dont il a perdu la trace.
* Aucune logique d’héritage de domaines enfants Multi-Domain : les objets sont lus et écrits dans le seul domaine que vous nommez.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom de domaine Multi-Domain (facultatif)** : le domaine FMC dans lequel DENIS travaille, par nom ou UUID. Laissez vide pour utiliser le domaine par défaut de ce compte. Le compte doit être autorisé à lire et écrire des objets dans ce domaine.
- **Nom de l’objet dynamique de blocage** : l’objet dynamique que vous avez créé pour les blocages. DENIS ajoute une adresse bloquée à ses correspondances et la retire ensuite. FMC pousse la modification vers les appareils sans déploiement (exige FMC 7.0 ou ultérieur). Vous écrivez la règle d’accès qui bloque le trafic depuis ou vers cet objet ; DENIS ne la crée ni ne la modifie jamais. Laissez vide pour désactiver cette façon de bloquer.
- **Nom de l’objet dynamique de quarantaine (facultatif)** : l’objet dynamique que vous avez créé pour la quarantaine. DENIS y déplace un appareil et l’en retire, et rien d’autre : ce qu’il peut atteindre est décidé par vos propres règles d’accès. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver cette façon de mettre en quarantaine.
- **Nom du groupe réseau de blocage (facultatif)** : un groupe réseau que vous avez créé pour les blocages, utilisé avec un déploiement au lieu d’un objet dynamique. DENIS y ajoute un objet hôte, puis déploie vers les appareils listés ci-dessous. Le groupe doit avoir déjà au moins un membre. Un déploiement emporte chaque modification en attente sur ces appareils, DENIS refuse donc d’écrire tant qu’un autre administrateur y a des modifications en attente.
- **Nom du groupe réseau de quarantaine (facultatif)** : un groupe réseau que vous avez créé pour la quarantaine, utilisé avec un déploiement. DENIS y ajoute un objet hôte et le retire ensuite, et déploie à chaque fois. Ce que le groupe peut atteindre est décidé par vos propres règles d’accès. Le groupe doit avoir déjà au moins un membre.
- **Appareils de déploiement (noms ou identifiants)** : les appareils FTD qui reçoivent un déploiement après une modification en mode groupe réseau ou règle d’accès. Un déploiement modifie chaque élément en attente sur ces appareils, et pas seulement ceux de DENIS, et peut durer environ dix minutes. Non utilisé avec les objets dynamiques.
- **Politique de contrôle d’accès pour les règles de blocage (facultatif)** : la politique d’accès dans laquelle DENIS écrit ses règles de refus de flux, en tête. Nécessaire uniquement pour les blocages de flux. Elle doit être attribuée aux appareils listés ci-dessus, sinon ces appareils gardent une modification en attente que personne ne déploie.
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer une règle d’accès de refus par blocage de flux (deux pour les deux sens) en tête de la politique d’accès nommée ci-dessus, marquée denis-... et DENIS managed, la déployer, et la supprimer quand l’action se termine. Il ne crée jamais de règle d’autorisation et n’utilise jamais d’autre adresse que les deux hôtes du flux. Un déploiement affecte chaque appareil qui y figure et peut durer environ dix minutes. Une mauvaise règle de refus peut couper du trafic : n’activez ceci que si vous l’acceptez.

## 4.5.0 : vérifications, déploiements et le jeton

* **Configuré mais pas encore déployé.** Pour le groupe réseau et le blocage de flux, la vérification horaire garde une action qui
  est sur le FMC comme prévu mais non déployée active et non confirmée au lieu de la clore ; les modifications en attente concernant le
  groupe ou la politique d’accès ne comptent comme celles de cette action que quand aucun déploiement de celle-ci n’est terminé. Une règle de flux qui n’est
  plus en premier ou plus telle que prévue garde l’action active avec un avis.
* **Un arrêt pendant l’attente du déploiement** : « deploy started » est enregistré avant l’attente, la levée déploie donc son
  retrait.
* **Un déploiement échoué vers plusieurs appareils** a pu passer sur certains d’entre eux : l’action reste ouverte
  (non confirmée) et sa levée déploie le retrait (« Le FMC a signalé que le déploiement a échoué, sur au moins l’un
  des appareils ... »). Avec un seul appareil, un déploiement échoué reste « rien n’a été déployé ».
* **Un jeton par FMC et utilisateur.** Les clients de DENIS partagent un jeton dans le processus (meilleure estimation d’après le
  comportement documenté selon lequel une nouvelle connexion du même utilisateur peut mettre fin au jeton antérieur), une relecture ne met donc plus fin
  au jeton d’une action qui attend son déploiement. La fenêtre de cadence reste propre à chaque client.

## 4.6.2 : objets renommés et réponses illisibles

Documenté à partir du code ; non essayé sur un FMC.

* L’objet dynamique et le groupe réseau d’une action sont trouvés par leur nom, puis par l’identifiant que l’action a enregistré, un
  renommage dans FMC est donc suivi par la levée. Un introuvable sous les deux, alors que l’hôte de DENIS est toujours là, est « impossible à dire » :
  rien n’est retiré et l’action reste ouverte.
* L’hôte de DENIS dans le groupe avec une autre adresse ou une description modifiée est un écart, et non une disparition ; un hôte laissé en place
  parce que sa description a été modifiée ne retient pas la levée.
* Une réponse 200 dont le corps ne peut pas être lu, une liste de correspondances absente d’une réponse qui ne dit pas qu’elle est vide
  (`paging.count` 0), et une correspondance dont DENIS ne peut pas lire l’adresse sont des erreurs, jamais « aucune correspondance ».

* Une règle de refus d’un blocage de flux renommée dans FMC (elle porte toujours la marque de DENIS et nomme les propres hôtes de l’action) est un
  écart, jamais « disparu » ; la levée la retire. Un hôte du flux dont la description a été modifiée est laissé par la levée et
  ne retient plus sa relecture.
* « Jamais déployé » n’est plus décidé à partir des seules étapes de DENIS. Quand elles n’enregistrent aucun déploiement mais que le blocage a modifié
  le groupe ou la politique d’accès, la levée (ou l’annulation d’un blocage échoué) lit d’abord les modifications en attente : si la
  modification du blocage n’est plus en attente sur chaque appareil, un déploiement que DENIS n’a pas fait l’a publiée. DENIS l’enregistre
  (*publié par un autre déploiement*), déploie le retrait après la vérification habituelle des modifications d’autres personnes, et la
  levée n’est confirmée que lorsque plus rien n’est en attente. Depuis la 4.6.2, la vérification des modifications d’autres personnes n’arrête
  une telle levée avant toute modification que lorsque la modification du blocage n’est positivement en attente nulle part (la liste en attente
  de chaque appareil lue). Quand DENIS ne peut pas le dire (une liste qu’il ne peut pas lire, un appareil qui ne montre rien sur le blocage), il sort
  quand même sa propre modification de la configuration en attente, pour que le prochain déploiement de quiconque ne mette pas le blocage en
  vigueur ; son déploiement attend alors comme pour les modifications d’autres personnes et la levée reste ouverte jusqu’à son déploiement. Meilleure estimation : ce qu’un FMC liste comme en attente après un ajout et un retrait jamais déployés n’a pas été essayé.
* Un blocage de flux dont la politique d’accès (celle enregistrée avec l’action) a été supprimée sur le FMC : ses règles sont parties avec elle. La
  vérification lit le blocage disparu (clos après la deuxième lecture, comme toujours), et une levée retire les hôtes et est
  confirmée. Tout autre échec de lecture de la politique reste « impossible à dire » et un refus. Depuis la 4.6.2, l’action enregistre aussi
  le domaine FMC dans lequel elle a été faite : une politique introuvable alors que DENIS se connecte à un autre domaine (le réglage
  *Domaine* du connecteur a changé, ou le domaine par défaut du compte) est « impossible à dire », parce que les règles peuvent encore refuser dans
  le premier domaine. Un blocage fait avant la 4.6.2 n’enregistre aucun domaine et ne lit « disparu » que tant que DENIS se connecte au
  domaine par défaut du compte ; dans un autre domaine, il est « impossible à dire » avec sa propre phrase (rien n’a forcément changé :
  DENIS ne peut pas dire dans quel domaine le blocage a été fait), et une personne vérifie sur le FMC et marque l’action comme résolue.

## 4.10.1 : ce qui attend un déploiement, appareils et politiques renommés

Documenté d’après le code ; pas essayé sur un vrai FMC sauf mention contraire ci-dessus.

* **Un retrait qui n’est pas déployé n’est pas une levée.** Quand DENIS s’est arrêté pendant un déploiement et que le
  déploiement du retrait échoue ensuite ou ne se termine pas, l’action reste ouverte, quel que soit le nombre d’essais
  de levée. Tant qu’une modification du groupe ou de la politique d’accès attend encore son déploiement, la
  vérification régulière répond « impossible à dire », jamais « disparu ».
* **Rien à déployer juste après une modification.** Quand le FMC ne liste aucune modification à déployer alors que
  DENIS vient de modifier le groupe ou la politique, DENIS relit la liste quelques fois. Si elle reste vide, l’issue
  est ouverte (non confirmée), pas terminée : soit la liste est en retard, soit aucun des appareils des réglages
  n’utilise ce groupe ou cette politique.
* **Les appareils** sont mémorisés par leur identifiant, un appareil renommé sur le FMC n’empêche donc pas une levée.
  Quand le FMC ne liste plus l’un des appareils de l’action, la levée retire le blocage et déploie sur les autres,
  mais l’action reste ouverte et nomme l’appareil manquant : DENIS ne peut pas dire si celui-là bloque encore.
  Vérifiez-le, puis fermez l’action avec *Résolu à la main* et cochez que vous l’avez retiré ; le journal d’audit note
  que DENIS n’a pas pu vérifier l’appareil. Les actions faites avant la 4.10.1 n’ont que les noms.
* **Un groupe ou une politique d’accès renommés** sont trouvés par leur identifiant, et la propre modification en
  attente de DENIS est reconnue sous le nouveau nom.
* **L’hôte de DENIS renommé dans le FMC** reste dans le groupe et bloque toujours. DENIS l’y trouve par le marqueur dans sa
  description, montre un écart qui le nomme, et la levée le retire du groupe, le supprime et déploie. Meilleure estimation
  (non essayé sur un FMC) : le groupe liste l’hôte sous son nouveau nom.
* **Objets orphelins :** quand le déploiement d’un objet retiré échoue, l’objet reste dans la liste comme « retrait non
  déployé », et le retirer de nouveau répète le déploiement. Sans liste d’appareils, une règle, ou un hôte qui est
  dans le groupe, n’est pas retirée. Depuis la 4.11.0, le retrait est refusé tant qu’une modification faite par DENIS (de
  cet objet ou d’une autre action : le FMC montre les deux sous le même groupe ou la même politique) attend son déploiement
  sur un appareil qui n’est pas dans la liste du connecteur. Déployez vers cet appareil ou ajoutez-le, puis réessayez.

<!-- source-sha256: c88260b9582815b22544408461691c6c1edcc3bc3486190ce6aa342de27ba93e -->
