# Application des mesures : VMware NSX-T Data Center (NSX-T)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/nsx.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la référence de la Policy API NSX-T publiée par VMware et vérifié contre un faux NSX Manager dans les propres tests de DENIS. Cela n’a jamais été exécuté contre un vrai NSX Manager. Rien ici n’est listé comme validé sur du matériel.

Usage en laboratoire : le blocage d’hôte (groupe) n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. Les actions nouvelles en 4.1 (quarantaine, blocage de flux) exigent en plus *Autoriser les actions expérimentales (usage en laboratoire)*. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les adresses de la liste des protégés de ce connecteur, pour une adresse figurant dans une alerte `arp_conflict` ouverte (sauf si l’administrateur coche une case pour l’accepter) et pour l’adresse de NSX Manager lui-même, avant que quoi que ce soit soit envoyé. La levée n’est jamais refusée pour ces raisons.

Vise **NSX-T 3.x et 4.x** par la Policy API d’un seul NSX Manager sans fédération (un « Local Manager »), et non d’un Global Manager placé devant plusieurs sites.

## Ce que DENIS peut faire sur NSX-T

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (groupe) | Une adresse IPv4, ajoutée à l’`IPAddressExpression` statique du groupe que vous avez créé pour les blocages. L’écriture porte la `_revision` du groupe puis attend que NSX signale la modification comme réalisée. | Il ne crée ni ne modifie jamais la règle qui utilise le groupe, la politique ou le domaine. Les connexions ouvertes ne sont pas coupées : le pare-feu distribué garde sa table d’états, le blocage arrête donc les nouvelles connexions. |
| **Quarantaine** (groupe de quarantaine) | La même chose, dans un second groupe que vous avez créé pour la quarantaine. **Appartenance uniquement.** | Il ne crée jamais de règle d’autorisation et ne modifie jamais vos règles. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles de pare-feu distribué pour ce groupe (DHCP, DNS, NTP, un serveur de remédiation). DENIS ne les vérifie pas. |
| **Bloquer un flux** (règle de refus) | Une règle de pare-feu distribué par sens dans la politique de sécurité que vous nommez, `denis-<tag>-<id>` (et `-r`) : action `DROP`, dans les deux sens, journalisée, pour exactement une source, une destination, un protocole et un port, avec les plus petits numéros de séquence libres de cette politique. Puis DENIS relit les règles et vérifie que la règle est en place et devant chaque règle qui n’est pas de DENIS. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur ce pare-feu*. Refus uniquement : aucun chemin du code ne construit de règle d’autorisation. Jamais `ANY` comme source ou destination, jamais un groupe ou un réseau. Une nouvelle règle ne coupe pas les connexions déjà ouvertes. |
| Terminer les sessions | Pas disponible. | NSX Manager n’a aucun appel qui mette fin aux connexions ouvertes d’une adresse. Cela ne peut se faire que sur la ligne de commande de l’hôte ESXi lui-même, que DENIS n’atteint pas. |
| Désactiver le port | Pas disponible : NSX n’a pas de port de commutateur que DENIS puisse couper. | |

Chaque règle que DENIS crée a l’identifiant et le nom d’affichage `denis-<tag>-<id>`, deux étiquettes NSX (`denis-owner` avec l’étiquette de propriétaire de cette installation, et `denis-action` avec l’identifiant d’action) et la description `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`. Le texte que vous avez tapé comme motif n’est jamais envoyé à NSX. DENIS ne supprime que les règles qui portent sa propre étiquette `denis-owner`. Une règle au nom de style DENIS qui ne porte pas l’étiquette n’est jamais touchée, et l’action est refusée. Une entrée dans un groupe ne peut pas porter d’étiquette, une entrée de groupe n’est donc jamais listée comme orpheline : si l’enregistrement d’une entrée est perdu, retirez l’adresse du groupe à la main.

## Configuration

1. **Groupe de blocage.** Dans NSX Manager, créez un **groupe** (*Inventory, Groups*) dédié à DENIS, avec une expression d’adresses IP statique (il peut commencer vide ; quand DENIS en sort la dernière adresse, il retire toute l’expression, car NSX y demande au moins une adresse : meilleure estimation, pas vérifiée sur un manager), et une **règle de refus** de pare-feu distribué qui utilise le groupe, près du haut d’une politique de sécurité. Réservez le groupe à DENIS. Une adresse que vous y ajoutez à la main y reste : DENIS n’ajoute et ne retire que sa propre adresse et réécrit tout le reste du groupe tel qu’il l’a lu. Un groupe dont la liste d’adresses est liée à une autre condition par **AND** est refusé pour un blocage, car une adresse n’y serait pas bloquée à elle seule.
2. **Groupe de quarantaine (facultatif).** Créez un second groupe du même genre et vos propres règles pour lui (autorisez DHCP, DNS, NTP et le serveur de remédiation, refusez le reste). Donnez son identifiant à DENIS. Laissez le réglage vide pour désactiver la quarantaine.
3. **Politique de sécurité pour les règles de refus (uniquement pour les blocages de flux).** Créez une politique de sécurité (*Security, Distributed Firewall*) destinée aux règles de DENIS, dans le même domaine, et donnez son identifiant à DENIS :
   * son **applied to** doit être tout le pare-feu distribué (`DFW`). DENIS refuse une politique à portée restreinte, parce qu’une règle qui s’y trouve ne couvrirait pas toutes les charges de travail. Quand la portée est restreinte après la pose d’un blocage, la vérification régulière dit que le blocage est affaibli (4.10.1) ;
   * elle doit être la **première politique de sa catégorie**. DENIS refuse une politique qui a devant elle une autre politique de la même catégorie. La catégorie **Emergency** est évaluée avant toutes les autres et est le bon endroit. Une politique d’une catégorie antérieure (Ethernet, Emergency, Infrastructure, Environment viennent avant Application) est évaluée en premier et peut encore décider la première : DENIS ne peut qu’en avertir ;
   * DENIS met ses règles aux plus petits numéros de séquence libres sous chaque règle qui n’est pas de DENIS. Si vos propres règles de cette politique commencent au numéro 0, ou ne laissent aucun numéro libre devant elles, DENIS refuse. La politique la plus simple est celle qui ne contient que les règles de DENIS.
4. **Compte NSX Manager.** Créez un compte pour DENIS et donnez-lui un rôle qui peut lire et écrire les groupes et les politiques de sécurité du domaine. **[verify]** Le rôle intégré *Security Engineer* le permet ; il est plus large que ce dont DENIS a besoin, et NSX-T n’a aucun moyen de construire à la main un rôle plus étroit. Pour un connecteur qui ne fait que bloquer et mettre en quarantaine par des groupes (sans règles), le même rôle est nécessaire pour l’écriture de groupe. La lecture, le test et la levée nécessitent le même compte.
5. **ID du domaine.** La valeur par défaut de NSX-T sur un seul site est `default`. Chaque action enregistre le domaine dans lequel elle a été faite, et sa levée
   et sa relecture y vont. Tant que le connecteur a des actions actives, un changement d’identifiant de domaine demande la même confirmation
   qu’un changement des groupes ou de la politique.
6. Remplissez le connecteur : *URL de base*, *nom d’utilisateur*, *Mot de passe* (secret), *ID du domaine*, *ID du groupe de blocage*, éventuellement *Identifiant du groupe de quarantaine* et *Politique de sécurité pour les règles de refus de DENIS*, et les adresses IP à ne jamais bloquer. Si NSX Manager a un certificat auto-signé, laissez *Vérifier le certificat TLS* coché et collez-le en PEM dans *Certificat épinglé*.
7. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des règles sur ce NSX Manager. C’est désactivé par défaut, et DENIS ne créera aucune règle tant que c’est désactivé ; une règle créée auparavant est quand même retirée à la levée de son action. Il faut l’identifiant de politique de sécurité ci-dessus. Le modifier demande votre mot de passe. Une mauvaise règle de refus peut couper du trafic.

## La réalisation, et ce que « fait » veut dire

NSX stocke ce que DENIS écrit comme une *intention*, puis le réalise sur les hôtes, un moment plus tard. DENIS enregistre donc **wait for realization** comme une étape à part après chaque écriture, demande l’état réalisé du groupe ou de la politique, à une seconde d’intervalle, au plus 30 fois :

* `success` est terminé ;
* `partial_success` laisse l’action *non confirmée* : NSX signale certains hôtes sans la modification ;
* `failed` est une action refusée : la modification que DENIS avait enregistrée est reprise, l’action se termine en *échec*, et si ce nettoyage ne peut pas non plus être réalisé, l’action est *partiellement appliquée* et reste active jusqu’à sa levée ;
* une interrogation qui s’épuise sans réponse laisse l’action *non confirmée* : la modification est enregistrée dans NSX et peut fort bien être en vigueur, mais DENIS ne le dit pas. Elle peut quand même être levée, et la tâche de réconciliation regarde de nouveau.

La relecture après une écriture lit de nouveau le groupe ou la liste de règles, quelques fois avec une courte pause (un gestionnaire qui répond depuis une réplique peut avoir un peu de retard), et ne compte la modification comme en vigueur que quand il la voit et que l’étape de réalisation propre à l’action est terminée.

## Modifications concurrentes et limites de débit

* **Une écriture de groupe porte la `_revision` qui a été lue.** Si quelqu’un d’autre a modifié le groupe entre-temps, NSX refuse l’écriture (`409` ou `412`), et DENIS relit le groupe et répète la modification, au plus trois fois, au lieu d’écraser l’autre modification. Après la troisième tentative, il refuse et le dit ; le groupe est inchangé.
* **Limites de débit.** NSX Manager répond `429` avec un `Retry-After` quand un client demande trop vite. DENIS attend (au plus 10 secondes à chaque fois) et répète la requête, au plus trois fois. Un `429` qui ne disparaît pas est un refus qui n’a rien changé.

## Autorisations minimales

| Nécessaire pour | Ce que le compte NSX Manager doit être autorisé à faire |
|---|---|
| Bloquer l’appareil, Quarantaine | Lecture et écriture sur les deux groupes (`GET` et `PATCH /policy/api/v1/infra/domains/{domain}/groups/{group}`) et lecture de l’état réalisé (`GET /policy/api/v1/infra/realized-state/status`) |
| Bloquer un flux | En plus : lire la politique de sécurité et lister les politiques du domaine ; lister, créer et supprimer les règles de la seule politique (`GET`, `PUT`, `DELETE .../security-policies/{policy}/rules/{rule}`) |

**[verify]** les noms de rôles et la possibilité d’une portée limitée à un domaine dans votre version de NSX-T. DENIS ne crée jamais de groupe ni de politique, et ne modifie jamais les réglages de la politique elle-même.

## Ce qui est vérifié

Uniquement contre le faux NSX Manager de `src/nac_nsx/tests.rs` : l’écriture de groupe avec la révision, une course perdue (réessayée, puis refusée), les attentes sur `429` (bornées), une relecture en retard (bornée), l’étape d’état réalisé avec son échec, son interrogation qui s’épuise et sa compensation, le groupe de quarantaine (seul un `PATCH` du groupe, rien d’autre n’est jamais envoyé), la création, la recherche par nom, la vérification de la position et la suppression de la règle (les deux sens, TCP, UDP et ICMP pour IPv4 et IPv6, plages de ports, une liste en plusieurs pages), une règle refusée (rien de laissé derrière), une réponse perdue sur la règle (l’action est *non confirmée* et peut toujours être levée), la seconde règle d’un flux refusée (la première est reprise), un gestionnaire qui renumérote la règle derrière la vôtre, les vérifications de politique (manquante, portée restreinte, pas la première de sa catégorie, aucun numéro de séquence libre), les refus liés à l’activation volontaire et aux interrupteurs de laboratoire, les orphelins trouvés par étiquette et retirés uniquement quand ils la portent, les règles d’une autre installation DENIS laissées tranquilles, et l’expiration. **Non vérifié sur un vrai NSX Manager.**

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* `PUT /infra/domains/{d}/security-policies/{p}/rules/{id}` crée une règle avec cet identifiant, et `GET .../rules` liste les règles d’une politique (avec un `cursor` pour la page suivante).
* `source_groups` et `destination_groups` acceptent une seule adresse IP (IPv4 et IPv6), `service_entries` accepte un `L4PortSetServiceEntry` (`l4_protocol`, `destination_ports`) et un `ICMPTypeServiceEntry` (`protocol` `ICMPv4` ou `ICMPv6`), et `services: ["ANY"]` signifie tous les services.
* Un `sequence_number` plus petit est évalué en premier à l’intérieur d’une politique, et `category` et `sequence_number` de la politique ordonnent les politiques comme DENIS les lit.
* Le `PATCH` d’un groupe avec la `_revision` lue auparavant répond `409` ou `412` quand le groupe a changé entre-temps.
* La requête d’état réalisé répond pour un chemin de politique de sécurité et pour un chemin de groupe, avec `state` `success`, `partial_success`, `failed` ou une autre valeur tant qu’elle est en cours.
* Une nouvelle règle ne met pas fin aux connexions déjà ouvertes (le pare-feu distribué garde sa table d’états).
* Le `PATCH` de l’`expression` d’un groupe remplace la liste (JSON merge patch) et laisse les autres champs tranquilles.

## Limites

* Le groupe de blocage et le groupe de quarantaine ne contiennent que des adresses **IPv4** (une action de groupe refuse une adresse IPv6). Un flux peut être IPv4 ou IPv6.
* Le pare-feu distribué filtre aussi le trafic entre deux machines d’un même sous-réseau (il est appliqué sur la carte réseau virtuelle de l’hôte), une règle de flux peut donc arrêter ici un trafic est-ouest qu’un pare-feu de passerelle ne voit jamais.
* Une règle de flux est la première à l’intérieur de sa politique, pas la première de toutes les politiques. Voir la configuration ci-dessus.
* Une règle de refus pour un flux dans les deux sens représente deux règles (`denis-<tag>-<id>` et `denis-<tag>-<id>-r`).
* NAT : le pare-feu distribué voit les adresses de l’interface propre de la machine virtuelle, avant tout NAT d’une passerelle de bordure.
* Les hôtes IPv4 sont bloqués et mis en quarantaine par leur adresse, et non par la machine virtuelle : une machine dont l’adresse change y échappe jusqu’à l’action suivante.

## Identifiants

Le nom d’utilisateur est une configuration en clair. Le mot de passe n’est stocké que dans le magasin de secrets chiffré (`nac.nsx.password`) et envoyé en authentification HTTP Basic sur chaque requête. Il n’est jamais écrit dans le registre, le journal d’audit ou une notification.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner et rien ne change pour elles : le même groupe de blocage, la même lecture et le même `PATCH` de son `expression`, la même interrogation de réalisation qui n’est qu’une note, les mêmes lignes de registre. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Les enregistrements des nouvelles actions sont levés par la liste des actions.

## Où il est branché (4.4)

Avec **Lire les machines virtuelles de cet hôte (lecture seule)** coché (coché pour un nouveau connecteur ; un connecteur créé avant la 4.4 reste désactivé tant que vous ne le cochez pas), DENIS lit les machines virtuelles, leurs interfaces virtuelles, les ports logiques et les segments depuis NSX Manager et dessine chaque machine virtuelle sous l’hôte (nœud de transport) sur lequel elle s’exécute, avec son segment comme port. Seules des requêtes `GET` sont envoyées, avec les mêmes adresse, utilisateur, mot de passe et réglage de certificat que le reste de ce connecteur. Un compte en lecture seule (Auditor) suffit. Étiquettes de preuve :

* **documenté** (vérifié le 2026-11-02, guide de l’API NSX de Broadcom) : une réponse de liste est paginée avec un `cursor` qui est renvoyé pour la page suivante, avec `result_count`. HTTP Basic est ce que ce connecteur utilise déjà.
* **meilleure estimation** (les chemins des points de terminaison sont nommés par des outils tiers, par exemple la matrice NSX-T d’IP Fabric ; les listes de champs n’ont pas pu être récupérées, elles se trouvent dans le fichier OpenAPI d’un gestionnaire en fonctionnement sous `/api/v1/spec/openapi/nsx_api.json`) : `GET /api/v1/fabric/virtual-machines` (`external_id`, `display_name`, `host_id`, `power_state` = `VM_RUNNING`), `GET /api/v1/fabric/vifs` (`owner_vm_id`, `mac_address`, `lport_attachment_id`), `GET /api/v1/logical-ports` (`attachment.id`, `logical_switch_id`, `address_bindings[]` avec `ip_address` et `vlan`), `GET /policy/api/v1/infra/segments` (`unique_id`, `display_name`, `vlan_ids`), et les liens entre eux (`external_id` de la VM = `owner_vm_id` de l’interface ; `lport_attachment_id` de l’interface = `attachment.id` du port ; `logical_switch_id` du port = `unique_id` du segment).
* **vérifié** : rien pour l’instant. Aucun NSX Manager n’a répondu à ces appels pour DENIS.

Limites et ce qui est laissé de côté :

* Au plus 5 000 lignes de chaque liste de machines, d’interfaces et de ports (et 4 000 segments), lues en pages de 1000, une requête à la fois, dans une limite de temps ; lues toutes les 5 minutes. Une liste plus longue que cela s’arrête à la borne (depuis la 4.6.2 : auparavant, jusqu’à 20 pages étaient lues et toutes les lignes au-delà de 5 000 abandonnées sans un mot) ; une liste plus longue, une page manquante ou la limite de temps rend la lecture partielle, une machine qui a été coupée n’est donc jamais marquée disparue. Chaque liste est réduite à ce que DENIS garde avant que la suivante soit lue.
* Les listes des machines virtuelles et des interfaces sont nécessaires ; si la liste des ports ou des segments manque, la lecture est partielle et ne montre ni adresse ni segment.
* L’hôte est montré par son `host_id` NSX (son nom d’affichage n’est pas lu). Seule la première liaison d’adresse IPv4 d’un port est montrée ; un VLAN est montré d’après cette liaison, sinon d’après un segment ayant exactement un identifiant de VLAN.
* Uniquement l’inventaire du Local Manager ; la fédération, les conteneurs (Kubernetes), les serveurs physiques et les nœuds Edge ne sont pas lus.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Identifiant du groupe de quarantaine (facultatif)** : le groupe que vous avez créé pour la quarantaine. DENIS y déplace une adresse et l’en retire, et rien d’autre (une adresse que vous avez ajoutée à la main reste) : ce que le groupe peut atteindre est décidé par vos propres règles de pare-feu distribué. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver la quarantaine.
- **Politique de sécurité pour les règles de refus de DENIS (facultatif)** : la politique de sécurité que vous avez créée pour les règles de refus de DENIS, dans le même domaine, appliquée à tout le pare-feu distribué et première de sa catégorie. DENIS n’y ajoute et n’y supprime que ses propres règles et ne modifie jamais la politique. Nécessaire uniquement pour « Autoriser DENIS à créer des règles de refus ».
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer une règle drop par blocage de flux dans la politique de sécurité nommée ci-dessus, avec les plus petits numéros de séquence de cette politique, nommée denis-... et étiquetée denis-owner, et la supprimer quand l’action se termine. Il ne crée jamais de règle d’autorisation. Une mauvaise règle de refus peut couper du trafic.

## 4.5.0 : vérifications et levées

* **Un groupe supprimé à la main** permet à la levée d’un blocage d’hôte ou d’une quarantaine de se clore : rien de DENIS n’y reste
  (auparavant, elle était refusée indéfiniment). Depuis la 4.6.1, cela vaut dans le domaine où l’action a été faite (le plan l’enregistre) ; la
  levée et la relecture vont dans ce domaine même si le domaine du connecteur a été modifié depuis. Une action de l’ancienne route de
  blocage n’enregistre aucun domaine : un groupe non trouvé à cet endroit est « impossible à dire », et l’action reste ouverte pour que vous la vérifiiez et la résolviez
  à la main.
* **4.6.1 : une lecture de groupe que DENIS ne peut pas lire n’est jamais écrasée.** Une réponse qui n’est pas un groupe avec sa révision est une
  erreur, et non un groupe vide ; chaque modification de groupe porte la révision à partir de laquelle elle a été construite (NSX la refuse quand le groupe a changé
  entre-temps : meilleure estimation d’après la documentation, non vérifié sur un vrai NSX Manager), et DENIS modifie un groupe une seule fois à la fois.
* **`partial_success` n’est pas « réalisé ».** NSX Manager signale certains hôtes sans la modification ; l’étape est *Inconnu* avec
  « réalisé sur certains hôtes seulement », et l’action reste *non confirmée* jusqu’à ce que NSX signale une réussite complète.

### 4.10.1

* **Un blocage de flux dont les règles ont été déplacées, désactivées ou modifiées dans NSX Manager, ou qui a perdu
  une de ses deux règles, est un écart :** l’action reste ouverte avec un avis. Elle n’est fermée comme disparue que
  lorsque aucune des deux règles n’est plus dans la politique, ou que la politique elle-même a disparu du domaine de
  l’action.
* **La politique pour les règles de DENIS a besoin d’un numéro de séquence inférieur à celui de toute autre politique
  de sa catégorie.** Un numéro égal est refusé aussi, car NSX ne dit pas laquelle des deux il applique en premier
  (meilleure estimation, pas vérifiée sur un vrai NSX Manager). Quand une autre politique est placée devant elle plus
  tard, la vérification régulière montre un écart.

<!-- source-sha256: 4baf93bde3fe9072caa86eaef7f2b5ef3f59da3a0a63eb5667cde8f6ba50c649 -->
