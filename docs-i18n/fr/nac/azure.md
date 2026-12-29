# Application des mesures : groupes de sécurité réseau Microsoft Azure (NSG)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/azure.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la référence REST Azure Resource Manager (ARM) publiée par Microsoft et vérifié contre un faux ARM dans les propres tests de DENIS. Cela n’a jamais été exécuté contre un vrai abonnement. Rien ici n’est listé comme validé sur du matériel.

Usage en laboratoire : la quarantaine (l’échange qui s’appelait « blocage » avant la 4.1) n’est autorisée que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. Les actions nouvelles en 4.1 (blocage d’hôte par le groupe d’isolement, blocage de flux) exigent en plus *Autoriser les actions expérimentales (usage en laboratoire)*. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour une machine figurant sur la liste des protégés de ce connecteur, pour une adresse figurant dans une alerte `arp_conflict` ouverte (sauf si l’administrateur coche une case pour l’accepter), avant que quoi que ce soit soit envoyé. La levée n’est jamais refusée pour ces raisons.

## Ce qu’est vraiment l’ancien « blocage »

Avant la 4.1, le blocage de ce connecteur déplaçait chaque interface réseau d’une VM dans un seul groupe de sécurité réseau (NSG) que vous aviez créé pour la quarantaine. C’était toujours une **quarantaine de la machine**, et non le blocage d’une adresse, et DENIS l’appelle désormais ainsi (*Quarantaine*, méthode `nsg_swap`). Les anciennes routes ont disparu (*Bloquer…* depuis la 4.7.0, *Débloquer…* depuis la 4.9.0). Une action refuse un nom de VM que la liste des appareils de DENIS ne connaît pas (par l’importation cloud Azure ou un nom d’hôte) : sans elle, DENIS ne peut pas vérifier que la VM n’est pas DENIS lui-même, la passerelle ou un appareil protégé. Lancez d’abord l’importation cloud de l’abonnement.

## Ce que DENIS peut faire sur Azure

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Quarantaine** (`nsg_swap`) | Chaque interface réseau de la machine est pointée vers le NSG que vous avez créé pour la quarantaine. DENIS mémorise le NSG qu’avait chaque interface (ou aucun) et étiquette chaque interface (voir ci-dessous). | Il ne crée ni ne modifie jamais de règle. Ce qu’une machine en quarantaine peut atteindre est décidé par les règles de votre NSG (DHCP, DNS, un serveur de remédiation). DENIS ne les vérifie pas. |
| **Bloquer l’appareil** (`isolation_nsg`) | Le même échange, vers un second NSG que vous avez créé **sans aucune règle d’autorisation**, la machine ne peut donc ni envoyer ni recevoir. | Idem : DENIS n’y crée ni ne vérifie jamais de règle. Une règle qui y autorise du trafic laisse passer ce trafic. |
| **Bloquer un flux** (`deny_rule`) | Une règle de refus **entrante** et une **sortante** pour une source, une destination, un protocole et un port, dans le NSG que vous avez nommé pour les règles de DENIS : `denis-<tag>-<id>` (entrante) et `denis-<tag>-<id>-o` (sortante), et `-r` et `-ro` pour le retour quand les deux sens sont demandés. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur ce pare-feu*. `access: Deny` seulement : aucun chemin du code ne construit de règle d’autorisation. Jamais `*` ni un réseau comme source ou destination. Il n’attache le NSG nulle part. Les connexions ouvertes peuvent continuer un court instant. |
| Terminer les sessions | Pas disponible : Azure n’a aucun appel que DENIS utilise pour mettre fin aux sessions. | |
| Désactiver le port | Pas disponible : une instance cloud n’a pas de port de commutateur. | |

Pourquoi une règle entrante et une sortante : DENIS ne peut pas savoir si votre NSG est attaché à l’interface ou au sous-réseau de la source ou de la destination. Une règle sortante couvre le premier cas, une règle entrante le second. Un flux dans les deux sens représente quatre règles.

## Configuration

1. **Inscription d’application.** Dans Entra ID (Azure AD), inscrivez une application (principal de service) pour DENIS et créez un secret client.
2. **Rôle.** Donnez au principal de service un rôle dans le **seul groupe de ressources** dans lequel DENIS travaille. Les autorisations minimales sont listées ci-dessous. Le rôle intégré *Network Contributor* les couvre (et bien davantage) ; un rôle personnalisé est préférable.
3. **NSG de quarantaine** et, si vous voulez le blocage d’hôte, un **NSG d’isolement** : créez-les et donnez à DENIS leurs identifiants de ressource complets. DENIS ne crée ni ne modifie jamais leurs règles.
4. **NSG pour les règles de refus de DENIS (uniquement pour les blocages de flux).** Créez un NSG destiné aux règles de DENIS, **attachez-le** aux interfaces réseau ou aux sous-réseaux des machines qu’il doit protéger, et donnez à DENIS son identifiant de ressource complet. DENIS y utilise une bande de 100 numéros de priorité (par défaut à partir de 100, configurable de 100 à 3997 comme *Premier numéro de priorité des règles de DENIS* dans les réglages du connecteur) : les plus petits numéros libres de la bande. **DENIS refuse quand une de vos règles qui autorise du trafic a un numéro plus petit** que celui qu’il utiliserait, parce que cette règle pourrait encore laisser passer le trafic. Mettez vos propres règles d’autorisation à des numéros plus élevés (une valeur par défaut de 300 et plus convient).
5. Remplissez le connecteur : *ID du locataire*, *ID client*, *secret client* (secret), *ID de l’abonnement*, *Groupe de ressources*, *NSG de quarantaine*, éventuellement *NSG d’isolement* et *NSG pour les règles de refus de DENIS*, et les noms de VM à ne jamais bloquer.
6. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des règles dans ce NSG. C’est désactivé par défaut, et DENIS ne créera aucune règle tant que c’est désactivé ; une règle créée auparavant est quand même retirée à la levée de son action. Il faut l’identifiant de NSG ci-dessus. Le modifier demande votre mot de passe. Une mauvaise règle de refus peut couper du trafic.

## Autorisations minimales

| Nécessaire pour | Le principal de service doit être autorisé à (dans le groupe de ressources) |
|---|---|
| Tous les échanges et la recherche d’une machine par son adresse | `Microsoft.Compute/virtualMachines/read`, `Microsoft.Network/networkInterfaces/read`, `Microsoft.Network/networkInterfaces/write` (l’écriture couvre aussi les étiquettes) |
| Bloquer un flux | `Microsoft.Network/networkSecurityGroups/read`, `Microsoft.Network/networkSecurityGroups/securityRules/read`, `.../write`, `.../delete` sur le seul NSG destiné aux règles de DENIS |
| Écritures asynchrones | `Microsoft.Network/locations/operations/read` (pour suivre une réponse `202`) |

**[verify]** les noms d’actions exacts par rapport à votre version d’Azure RBAC. DENIS ne crée ni ne modifie jamais un NSG lui-même, et n’écrit jamais dans une ressource qu’il ne liste pas ici.

## Comment une machine est trouvée

Les anciennes routes prennent un nom de VM. Les nouvelles actions prennent l’**adresse IP privée** de la machine : DENIS liste les interfaces réseau du groupe de ressources, trouve celles qui ont cette adresse et prend la VM à laquelle elles sont attachées. Si aucune machine, ou plus d’une machine, a l’adresse, DENIS refuse et le dit. Il exécute ensuite le garde-fou d’adresse générique sur **chaque** adresse privée de cette VM (une deuxième interface peut porter DENIS lui-même ou la passerelle), et applique la liste des protégés au nom de la VM.

## Les marques sur les interfaces réseau

Chaque interface que DENIS modifie par les nouvelles actions reçoit quatre étiquettes : `denis-owner` (l’étiquette de propriétaire de cette installation), `denis-action` (l’identifiant d’action), `denis-prior-nsg` (le NSG qu’elle avait, ou `none`) et `denis-nsg` (le NSG que DENIS y a mis). Vos propres étiquettes sont conservées. Elles se retirent d’elles-mêmes quand l’action se termine. Les étiquettes rendent un échange visible dans le portail et permettent à DENIS de trouver un échange dont l’action est terminée ou dont l’enregistrement a été perdu (un orphelin, listé sous *Santé*). DENIS ne remet un orphelin qu’à partir de son propre enregistrement de l’action, et seulement tant qu’il porte encore le groupe que DENIS y avait mis. Si l’enregistrement est perdu, DENIS refuse et montre ce que dit l’étiquette `denis-prior-nsg` : vérifiez-la et remettez le groupe vous-même, car quiconque peut écrire des étiquettes peut la modifier. Les règles de NSG ne peuvent pas porter d’étiquettes, une règle porte donc `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` dans sa description (au plus 140 caractères) et le nom `denis-<tag>-<id>`. Le texte que vous avez tapé comme motif n’est jamais envoyé à Azure. DENIS ne supprime que les règles qui portent sa propre marque de propriétaire. Une règle au nom de style DENIS qui ne la porte pas n’est jamais touchée, et l’action est refusée.

**Une restauration n’écrase jamais la modification de quelqu’un d’autre.** Quand une action se termine, DENIS ne remet une interface que tant qu’elle porte encore le NSG que DENIS y avait mis. Si un administrateur l’a pointée ailleurs entre-temps, DENIS la laisse telle quelle, retire seulement ses propres étiquettes et le note dans les étapes de l’action.

## Comportement du cloud

* **Cohérence à terme.** Azure répond à une écriture alors que la ressource est encore `Updating`. DENIS relit l’interface ou les règles, au plus quatre fois avec une pause, jusqu’à ce que `provisioningState` soit `Succeeded` et que le contenu soit ce qu’il a écrit. Un `Updating` qui ne se termine pas laisse l’action *non confirmée*, jamais « en vigueur ». Une écriture acceptée (`202`) est interrogée pendant 30 secondes au plus.
* **Modifications concurrentes.** Chaque écriture d’interface porte l’`etag` lu avant elle (`If-Match`). Si quelqu’un d’autre a modifié l’interface entre-temps, Azure répond `412`, la modification n’est pas faite, et une restauration est répétée à partir d’une lecture fraîche (au plus trois fois).
* **Limitation de débit.** Azure répond `429` (et `503` avec `Retry-After`) quand un abonnement demande trop vite. DENIS attend, au plus 10 secondes à chaque fois, et répète la requête jusqu’à trois fois. Une requête encore refusée n’a rien changé.
* **Collisions de priorité.** Un autre auteur d’écriture qui prend le numéro choisi par DENIS reçoit d’Azure un refus qui nomme la priorité. DENIS relit les règles et choisit de nouveau, au plus trois fois, puis refuse.
* **Limite de règles.** Un NSG contient au plus 1000 règles. DENIS refuse d’en créer dans un NSG presque plein.
* **Région et abonnement.** Un connecteur fonctionne dans un seul abonnement et un seul groupe de ressources. Une VM qui n’y figure pas n’est pas trouvée.

## Les refus qu’on ne peut pas désactiver

* Un flux dont une extrémité est une adresse de la plateforme Azure (168.63.129.16, le serveur wire, et 169.254.169.254, le service de métadonnées) : une règle de refus pour elles casserait la VM.
* Un flux ICMP entre adresses IPv6 : DENIS ne peut pas vérifier qu’une règle Azure lui correspond.
* Une machine dont une interface porte déjà le groupe de quarantaine ou d’isolement, ou une étiquette qui commence par `denis-owner` : DENIS ne prend jamais la main.

## Ce qui est vérifié

Uniquement contre le faux ARM de `src/nac_azure/tests.rs` : l’échange de chaque interface avec ses marques et l’`etag`, la restauration exacte de ce qui était là (un groupe, ou aucun ; vos propres étiquettes conservées), la recherche de la machine par adresse (aucune, deux, une liste en pages), la liste des protégés sur le nom et sur chaque adresse de la VM, un échange déjà en place, une écriture refusée, une course perdue (`412`), la limitation de débit (bornée), les lectures `Updating` (bornées), les écritures asynchrones (interrogées, en échec, laissées *partiellement appliquées*), les règles de flux (les deux sens, TCP, UDP, ICMP, IPv6, dans la bande, collisions, règles d’autorisation devant, bande pleine, NSG presque plein, règle stockée avec un autre numéro, règle refusée, réponse perdue, la seconde de deux refusée) et leur retrait, les orphelins trouvés par la marque et retirés uniquement quand ils la portent, les règles d’une autre installation DENIS laissées tranquilles, les anciennes routes (mêmes appels, même effet, lignes des versions antérieures), les refus liés à l’activation volontaire et aux interrupteurs de laboratoire, et l’expiration. **Non vérifié sur un vrai abonnement.**

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* Le `PUT` d’une interface réseau accepte `If-Match` avec l’`etag` du `GET` et répond `412` en cas de divergence, et il accepte l’objet `tags` renvoyé tel quel avec les quatre étiquettes de DENIS ajoutées.
* `GET .../networkInterfaces` dans un groupe de ressources liste `properties.ipConfigurations[].properties.privateIPAddress` et `properties.virtualMachine.id`.
* `PUT .../networkSecurityGroups/{nsg}/securityRules/{name}` crée une règle et répond `201`, ou `202` avec `Azure-AsyncOperation`, et le `GET` du NSG liste ses règles avec leur `provisioningState`.
* Les priorités des règles sont uniques par sens (DENIS les garde uniques sur les deux sens par prudence).
* Une collision de priorité reçoit une réponse `4xx` dont le texte nomme la priorité.
* Le protocole de règle `Icmp` ne couvre que l’ICMPv4.
* Une règle de refus dans un NSG attaché à une interface réseau arrête aussi le trafic à l’intérieur d’un sous-réseau.
* Les noms d’actions Azure RBAC du tableau ci-dessus.

## Limites

* IPv4 et IPv6 pour les flux ; la quarantaine et le blocage d’hôte trouvent une machine par une adresse privée de l’un ou l’autre type.
* Les NSG sont **à état** (stateful) : les nouvelles connexions sont arrêtées aussitôt, mais une connexion déjà ouverte peut continuer un court instant. DENIS ne peut pas y mettre fin.
* Une règle de flux ne fonctionne que là où le NSG est attaché. DENIS ne vérifie pas où.
* Un NSG sur un sous-réseau et un NSG sur une interface réseau sont tous deux évalués, en série : un refus dans l’un ou l’autre refuse. L’échange ne modifie que le groupe de l’interface.
* NAT : un NSG voit les adresses privées de l’interface.

## Identifiants

OAuth2 d’application seule d’Azure AD, octroi par identifiants client : `tenant_id` et `client_id` sont une configuration en clair, le secret client n’est stocké que dans le magasin de secrets chiffré (`nac.azure.client_secret`). Un jeton est demandé à neuf à chaque appel et n’est jamais mis en cache. Le secret n’est jamais écrit dans le registre, le journal d’audit ou une notification.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner et rien ne change pour elles : le même échange de chaque interface par nom de VM, les mêmes appels (pas d’étiquettes, pas de `If-Match`), la même restauration du groupe d’origine de chaque interface. Une différence dans l’enregistrement : les groupes d’origine d’une interface sont désormais écrits dans les données d’annulation de l’enregistrement, avant la première modification, et non plus dans sa cible ; un enregistrement fait par une version antérieure les garde dans sa cible et est toujours levé. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Les enregistrements des nouvelles actions sont levés par la liste des actions.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Identifiant de ressource du NSG d’isolement (facultatif)** : le groupe de sécurité réseau que vous avez créé pour le blocage d’hôte : aucune règle d’autorisation, une machine dont les interfaces réseau le portent ne peut donc ni envoyer ni recevoir. DENIS ne fait qu’échanger le groupe de l’interface et remettre l’ancien, et n’y crée ni ne modifie jamais de règle. Laissez vide pour désactiver le blocage d’hôte.
- **NSG pour les règles de refus de DENIS (facultatif)** : le groupe de sécurité réseau que vous avez nommé pour les règles de refus de DENIS, sous la forme de son identifiant de ressource complet. Attachez-le à l’interface réseau ou au sous-réseau des machines qu’il doit protéger. DENIS n’y ajoute et n’y supprime que ses propres règles et ne modifie jamais le groupe. Nécessaire uniquement pour « Autoriser DENIS à créer des règles de refus ».
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer des règles de refus pour un blocage de flux dans le groupe nommé ci-dessus (une règle entrante et une sortante pour chaque sens), nommées denis-... et marquées DENIS managed dans la description, et les supprimer quand l’action se termine. Il ne crée jamais de règle d’autorisation. Une mauvaise règle de refus peut couper du trafic.
- **Premier numéro de priorité des règles de DENIS (facultatif)** : DENIS utilise les 100 numéros de priorité à partir de celui-ci (de 100 à 3997, 100 par défaut) pour ses règles de refus dans le groupe ci-dessus, en prenant les plus petits libres. Il refuse quand une de vos règles qui autorise du trafic a un numéro plus petit, gardez donc vos propres règles d’autorisation à des numéros plus élevés.

## 4.5.0 : vérifications et levées

* **Avant un échange, DENIS demande à Azure** si le principal de service peut attacher chaque NSG qu’il retire (et celui qu’il
  pose) : `Microsoft.Network/networkSecurityGroups/join/action`, lu sur
  `{nsg}/providers/Microsoft.Authorization/permissions`. Quand Azure dit non, le plan est refusé et rien n’est modifié
  (« DENIS pourrait isoler cette VM mais pas la remettre ») ; une liste d’autorisations que DENIS ne peut pas lire ne change rien (meilleure estimation :
  la forme de cette réponse est documentée, pas essayée sur un vrai locataire).
* **L’état en vigueur concerne le NSG.** Une interface réseau qui porte le NSG de DENIS mais qui est `Failed` ou encore `Updating` dans
  Azure garde l’action active avec un avis qui nomme son état ; elle n’est plus enregistrée comme retirée. Certaines
  interfaces ayant retrouvé leur NSG alors que d’autres portent encore celui de DENIS, et une interface attachée à la VM après le
  blocage, gardent aussi l’action active avec un avis.
* **Un NSG de règles supprimé à la main** permet à la levée d’un blocage de flux de se clore : rien de DENIS n’y reste.
* **Deux écritures sur un même NSG à la fois** (`409 AnotherOperationInProgress`) sont attendues et répétées jusqu’à trois fois ; une
  écriture qui la rencontre encore est refusée avec une phrase sur le NSG, et non sur une interface réseau.
* **L’ancienne route refuse** une VM dont l’une des interfaces porte le NSG de quarantaine ou d’isolement, ou une marque DENIS
  d’une autre action.

## 4.6.2 : blocages de flux, autres annuaires et réponses d’état

Documenté à partir du code ; non essayé sur Azure.

* Un blocage de flux dont une règle est manquante, modifiée, inachevée ou devancée par une règle d’autorisation, alors qu’une autre de ses règles est
  toujours là, est un écart, jamais « disparu ». La levée retire quand même ce qui reste.
* Une action enregistre l’adresse Resource Manager et l’annuaire dans lesquels elle a été faite. Quand le connecteur en utilise d’autres, une
  interface ou un NSG qui n’est pas trouvé est « impossible à dire » : la levée ne retire rien et l’action reste ouverte.
* Une réponse d’état `Azure-AsyncOperation` sans état n’est pas « réussie » : DENIS continue d’interroger, et une interrogation qui s’épuise est
  inconnue.
* Les anciennes routes écrivent une interface avec son `etag`, une modification faite depuis que DENIS l’a lue est donc refusée, et non écrasée.

## 4.10.1 : écritures acceptées et levées

Documenté d’après le code ; pas essayé sur Azure.

* Une écriture qu’Azure a acceptée (`202`) et qui finit en *Échec* ou *Canceled*, ou dont l’état ne peut pas être
  demandé, est « non connue », jamais « refusée, rien n’a été modifié » : Azure peut laisser l’interface sur le
  nouveau NSG. L’action reste ouverte et peut être levée.
* Une levée essaie chaque interface de la machine. Une interface qui ne peut pas être remise garde l’action ouverte et
  est nommée ; les autres sont remises.
* Quand le NSG qu’avait une interface avant la quarantaine a été supprimé entre-temps, la levée le dit et ne modifie
  rien sur cette interface : mettez-y un autre NSG dans Azure, puis levez de nouveau.
* **Levée sans NSG.** Après un tel refus, l’action propose *Lever sans NSG…*. Cela demande une case cochée et votre
  mot de passe, est inscrit au journal d’audit, et retire le groupe de DENIS de cette interface sans en mettre un
  autre. Seul le NSG du sous-réseau, s’il y en a un, filtre alors la machine, et elle peut être ouverte à Internet.
  DENIS ne le fait que pour une interface dont Azure dit que le NSG antérieur est supprimé, seulement pour l’unique
  levée que la personne a demandée, et jamais quand le délai expire, sur *Réessayer maintenant* ou en automatisation.

<!-- source-sha256: 966d560176861ea3785605992c49bbfa66818fe33e376f239b8c22844ee0f305 -->
