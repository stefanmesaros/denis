# Application des mesures : API de gestion Check Point

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/checkpoint.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la référence de l’API de gestion publiée par Check Point et vérifié contre un faux serveur de gestion dans les propres tests de DENIS. Cela n’a jamais été exécuté contre un vrai Security Management Server. Les comportements du fournisseur qui ne sont pas encore prouvés sont listés ci-dessous sous *Vérifié et non vérifié*.

Usage en laboratoire : l’ancien blocage (*Bloquer l’appareil*, le groupe d’adresses) n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. La quarantaine et les blocages de flux sont nouveaux en 4.1 et exigent cet interrupteur ainsi que *Autoriser les actions expérimentales (usage en laboratoire)*. Un blocage de flux exige aussi que *Autoriser DENIS à créer des règles de refus sur ce pare-feu* soit coché sur ce connecteur. Tester, lire et lever fonctionnent toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les serveurs DNS et d’annuaire, pour tout ce qui figure dans *Ne jamais bloquer ces adresses IP*, et pour l’adresse que vous utilisez pour accéder à la console. La levée n’est jamais refusée pour ces raisons.

## Ce que DENIS peut faire sur un Check Point

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (groupe) | Un objet hôte (`denis-<tag>-<id>` sur le nouveau chemin, `denis-block-<ip>` sur les anciennes routes), ajouté au groupe que vous avez créé pour les blocages, puis une publication et une installation du paquetage de politique. | Il ne crée pas la règle qui fait que le groupe bloque quoi que ce soit : c’est **votre propre règle de refus** qui se réfère au groupe qui le fait. Il ne met pas fin aux connexions ouvertes. |
| **Quarantaine** (groupe) | Le même objet hôte, ajouté à un second groupe que vous avez créé pour la quarantaine, puis publication et installation. | Il ne crée **aucune règle** et jamais de règle d’autorisation. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles. |
| **Bloquer un flux** (règle de refus) | Deux objets hôtes (`denis-<tag>-<id>-src` et `-dst`), un objet de service TCP ou UDP `denis-<tag>-<id>-svc` pour un protocole et un port, et une règle d’accès `denis-<tag>-<id>` avec l’action **Drop**, placée en tête de la couche d’accès, puis publication et installation. Avec les deux sens : une seconde règle `denis-<tag>-<id>-r`. | Il n’écrit jamais de règle Accept ni d’autre règle d’autorisation, jamais de réseau, de source ou de destination `Any`, ni de règle pour les adresses propres de la passerelle. L’ICMP est refusé (DENIS ne construit pas d’objets de service ICMP). Uniquement quand *Autoriser DENIS à créer des règles de refus sur ce pare-feu* est coché. |
| Terminer les sessions | **Impossible par l’API de gestion.** | L’API de gestion ne documente aucun appel qui mette fin à une connexion ouverte. Les commandes SAM propres à la passerelle sont une autre surface de produit que DENIS n’utilise pas. |
| Désactiver le port | Impossible sur un pare-feu. | |

Chaque objet que DENIS crée porte la marque dans son commentaire (`DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`), le retrait est donc exact : DENIS ne retire que ce qui porte sa propre marque, par son nom, et un objet avec l’étiquette d’une autre installation n’est jamais touché. Le texte que vous avez tapé (le motif) n’est jamais écrit sur le Check Point.

## La publication et l’installation font partie de l’action

Les modifications d’une session de gestion sont privées à cette session jusqu’à leur **publication**, et une passerelle n’applique que ce qu’une **installation** de politique lui a poussé. DENIS fait donc ce qui suit, et enregistre chaque point comme une étape que vous pouvez lire dans le détail de l’action :

1. **Connexion** (une session par action).
2. **Lecture d’abord.** Le groupe (il doit exister et avoir déjà un membre, mettez-y donc un élément de remplacement), et pour une règle la couche d’accès. **DENIS refuse quand un autre administrateur a des modifications non publiées** : il lit les sessions ouvertes, et si l’une de celles de quelqu’un d’autre contient des modifications, le plan dit qui et rien n’est écrit. Si votre version ne peut pas donner cette liste à DENIS, DENIS refuse aussi, sauf si vous cochez *Ne pas vérifier les modifications non publiées des autres administrateurs* (désactivé par défaut ; lisez son avertissement).
3. **Modifications** dans la session.
4. **Pour une règle : relecture de la base de règles à l’intérieur de la session et vérification que la règle est en tête, avant toute publication.** Si ce n’est pas le cas, la session est abandonnée et rien n’est jamais publié.
5. **Publication** et attente de sa tâche.
6. **Installation du paquetage de politique sur les passerelles** que vous avez nommées et attente de sa tâche. Le numéro de tâche est conservé dans l’étape, une vérification ultérieure peut donc interroger Check Point de nouveau.
7. **Déconnexion.**

* **Si quelque chose échoue avant la publication, DENIS abandonne la session** (`discard`), rien d’à moitié fait n’est donc publié et aucun autre administrateur ne le voit.
* **Si la réponse à la publication est perdue,** rien n’est abandonné (cela a peut-être été publié) : l’action est *non confirmée* et DENIS redemande.
* **Une modification publiée mais non installée n’est pas appliquée.** DENIS dit *non confirmé* jusqu’à ce qu’une relecture montre la modification et que la tâche d’installation ait réussi. Un *Vérifier maintenant* ultérieur demande à Check Point si la tâche d’installation est terminée.
* **Une installation pousse tout ce qui est déjà publié dans le paquetage**, y compris les modifications publiées d’autres administrateurs qui n’ont pas encore été installées. DENIS le montre dans chaque plan (et l’avertissement existant, selon lequel l’installation publie aussi toute autre modification de politique en attente dans le paquetage, reste).
* Une publication et une installation peuvent chacune prendre des minutes. La limite de temps d’une action commence quand l’installation est terminée.

Une levée retire le membre (et l’objet hôte), publie et installe. Une levée dont une tentative antérieure a publié mais pas installé ne fait qu’installer. DENIS n’installe que sur les passerelles que nomment les réglages du connecteur ; quand le blocage a aussi été installé sur une passerelle qui n’est plus nommée, l’action reste ouverte et nomme cette passerelle, jusqu’à ce qu’une politique sans le blocage y soit installée (4.10.1). Si Check Point refuse, ou si les modifications non publiées d’un autre administrateur gênent, l’action reste active et DENIS réessaie, avec des attentes croissantes, et vous en informe.

## Configuration sur le Check Point

Vérifiez ces points dans la documentation de Check Point pour votre version avant de vous y fier.

1. **Le groupe de blocage et votre propre règle.** Créez un **groupe** dédié aux blocages de DENIS (avec un membre de remplacement, par exemple un objet hôte pour `192.0.2.255`) et une **règle Drop** qui s’y réfère en tête de la base de règles. DENIS ne crée ni ne modifie jamais cette règle.
2. **Quarantaine (facultatif).** Un second groupe (avec un membre de remplacement) et **vos propres règles** qui l’utilisent : autorisez ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et rejetez le reste. DENIS ne crée, ne vérifie ni ne modifie jamais ces règles. Le trafic à l’intérieur du propre sous-réseau de l’appareil ne passe pas par la passerelle et n’est pas concerné.
3. **Blocages de flux (facultatif).** Cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des règles d’accès ici. C’est désactivé par défaut ; l’activer demande à nouveau votre mot de passe, comme l’activation de l’application des mesures. Nommez la **couche d’accès** (par défaut `Network`) en tête de laquelle DENIS met ses règles. Une règle dans une couche située au-dessus, ou une règle héritée d’une politique supérieure, peut encore laisser passer le trafic avant que la règle de DENIS soit examinée, et DENIS ne peut pas la voir.
4. **Un administrateur pour DENIS** (ou une **clé d’API**, R81.20 et ultérieur), avec un profil d’autorisations qui peut lire et modifier les objets et la couche d’accès, publier, installer la politique sur les passerelles, et **lire les sessions des autres administrateurs** (pour la vérification ci-dessus ; savoir si un profil peut lire les sessions est **[verify]**). Utilisez un compte à part, et activez l’API de gestion (*Manage & Settings → Blades → Management API*).
5. **Le paquetage de politique et les passerelles.** Nommez le paquetage de politique et les objets passerelle ou cluster visés par l’installation (au moins un).
6. **Dans DENIS** (*Réseau → Équipements → Ajouter un connecteur → Check Point*) : **URL de base**, **mode d’authentification**, **nom d’utilisateur** (mode mot de passe), le **secret** (stocké scellé sous `nac.checkpoint.password` ou `nac.checkpoint.api_key`), le **domaine** (Multi-Domain uniquement), le **Paquetage de politique**, les **passerelles**, le **groupe de blocage**, le **groupe de quarantaine** et la **couche d’accès** facultatifs, et les adresses à ne jamais bloquer. Tant que le connecteur a des actions actives, un changement de domaine est refusé comme un changement d’URL de base : leur levée chercherait dans l’autre domaine.

## Ce que DENIS enregistre

La ligne du registre est écrite avant tout changement (`unconfirmed`), l’entrée d’audit avant que le connecteur soit touché, et chaque requête qui change quelque chose est une étape (hôte créé, membre ajouté, règle créée et sa position vérifiée, publication et installation avec leurs numéros de tâche et leurs heures, abandon). Une levée ou une fin automatique retire par nom et par marque.

Les objets et les règles qui portent la marque de votre installation DENIS mais n’appartiennent à aucune action active (par exemple après une restauration de la base de données) sont listés comme orphelins, avec un bouton pour les retirer. En retirer un le sort des groupes, le supprime, publie et installe, il est donc retenu par la même vérification des modifications non publiées d’autres administrateurs. Les objets avec l’étiquette d’une autre installation, et tout ce qui n’a pas la marque, ne sont jamais listés comme appartenant à DENIS ni retirés.

## Les anciennes routes

L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)).

## Tout retirer à la main

Dans SmartConsole, retirez d’abord le membre de votre groupe, supprimez les objets hôtes et de service nommés `denis-...` et les règles nommées `denis-...`, puis publiez et installez la politique.

## Vérifié et non vérifié

* **Vérifié (contre un faux serveur de gestion local en TLS, dans la suite de tests) :** la séquence de requêtes et le fait qu’elle est la même pour les anciennes routes, le refus tant qu’un autre administrateur a des modifications non publiées (et quand les sessions ne peuvent pas être lues, et avec la vérification désactivée), l’abandon après tout refus avant la publication, pas d’abandon après une réponse de publication perdue, le fait qu’une règle est vérifiée en tête à l’intérieur de la session et qu’une règle qui n’y a pas atterri est abandonnée et jamais publiée, que seules des règles Drop sont construites, que la quarantaine n’envoie que des appels d’appartenance, une installation qui ne se termine jamais (non confirmé, puis réglé en redemandant sa tâche), une installation échouée, une levée qui ne fait qu’installer, la liste et le retrait des orphelins par la marque uniquement, un objet étranger sous un nom DENIS laissé tranquille, et le fait que les refus n’envoient rien.
* **Non vérifié : tout ce qui concerne un vrai Security Management Server.** En particulier, les comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :
  * `login` répond `sid` et l’`uid` de session ; `X-chkp-sid` est accepté sur tous les autres appels ; la forme de connexion par clé API fonctionne sur R81.20 et ultérieur.
  * **`show-sessions` (avec `view-published-sessions` à faux) liste les sessions ouvertes avec `user-name`, `uid` et un nombre `changes`**, et une session d’un autre administrateur avec des modifications est un travail non publié. Documenté : la référence d’API de Check Point (2.0) indique `changes` (« Number of pending changes ») pour une session. Meilleure estimation : qu’un serveur l’envoie toujours ; DENIS demande les détails complets pour être sûr de l’obtenir là où il existe, et une session sans lui compte comme « illisible ». Si votre version répond autrement, DENIS refuse jusqu’à ce que vous cochiez l’option ci-dessus.
  * `add-host`, `add-service-tcp` et `add-service-udp` prennent un texte `comments` et `set-group` prend `members.add` et `members.remove` ; `delete-host` est refusé tant qu’un groupe se réfère encore à l’objet ; un **groupe vide est accepté** (DENIS n’en crée jamais : il refuse d’ajouter à un groupe vide).
  * `add-access-rule` avec `position` `top` et `action` `Drop` met la règle en premier dans la couche ; **`show-access-rulebase` montre les propres modifications non publiées de la session** et imbrique les règles dans des entrées `access-section` (DENIS les parcourt). DENIS vérifie la position en lisant lui-même la base de règles, une version qui place la règle ailleurs fait donc échouer l’action au lieu de la publier.
  * `publish` et `install-policy` répondent un `task-id`, et `show-task` indique `succeeded`, `failed`, `partially succeeded` ou `in progress`. L’API de Check Point n’a aucun appel qui lise ce qu’une passerelle applique actuellement, *appliqué* signifie donc que la tâche d’installation a réussi et que la base de données montre la modification, et non que DENIS a vu une passerelle rejeter du trafic.
  * Si `discard` ne laisse rien derrière dans tous les cas ; si une session jamais déconnectée continue de détenir des verrous (DENIS se déconnecte toujours).

## Limites

* IPv4 uniquement.
* Une modification n’est en vigueur qu’après l’installation, des minutes plus tard, et une levée aussi. La fenêtre Réagir, le plan et la levée le disent (4.11.0). Choisissez une limite de temps d’au moins plusieurs minutes.
* Le blocage d’un appareil et la quarantaine ne font rien tant que **votre propre** règle ne se réfère pas au groupe.
* Un blocage arrête les nouvelles connexions ; les connexions ouvertes le restent. Il n’arrête pas le trafic à l’intérieur d’un sous-réseau.
* Les couches situées au-dessus de la couche de DENIS, les règles héritées et les règles d’autres paquetages de politique ne sont pas visibles pour DENIS.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom du groupe de quarantaine (facultatif)** : le groupe que vous avez créé pour la quarantaine. DENIS y déplace un appareil et l’en retire, et rien d’autre : ce que le groupe peut atteindre est décidé par vos propres règles sur le Check Point. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver la quarantaine sur ce Check Point.
- **Couche d’accès pour les règles de refus (par défaut Network)** : la couche d’accès de votre paquetage de politique en tête de laquelle DENIS met une règle de refus quand vous bloquez un flux. Laissez vide pour utiliser Network.
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer une règle Drop par blocage de flux en tête de la couche d’accès, nommée denis-... et marquée DENIS managed, et la supprimer quand l’action se termine. Il ne crée jamais de règle d’autorisation et n’utilise jamais d’autre adresse que les deux hôtes du flux. Une mauvaise règle de refus peut couper du trafic : n’activez ceci que si vous l’acceptez.
- **Ne pas vérifier les modifications non publiées des autres administrateurs** : désactivé par défaut. L’installation d’une politique pousse tout ce qui est déjà publié dans le paquetage, et DENIS refuse de publier et d’installer tant qu’un autre administrateur a des modifications non publiées dans une session ouverte, ou quand il ne peut pas lire les sessions ouvertes. Ne cochez ceci que si votre version ne peut pas donner cette liste à DENIS et si vous acceptez que DENIS puisse agir pendant que quelqu’un d’autre modifie.

## 4.5.0 : vérifications, installations et sessions

* **Publié mais non installé.** Une action dont l’hôte ou la règle est sur le serveur de gestion comme prévu mais dont
  l’installation a échoué reste active et non confirmée (« ... pas encore installé sur les passerelles ») au lieu de se clore ; une installation
  encore en cours est « impossible à dire ». Une règle qui n’est plus en premier ou plus telle que prévue garde l’action active avec un
  avis.
* **« install started »** est enregistré avec l’identifiant de tâche avant que DENIS attende, une vérification ultérieure interroge donc la tâche après un arrêt.
* **Le retrait d’un blocage qui n’a jamais été installé** ne nécessite pas d’installation propre : pas de nouvelles tentatives
  d’installation seule de tout le paquetage.
* **Une levée de flux** dont l’objet de service ou l’objet hôte ne peut pas être supprimé (une règle d’un administrateur l’utilise) retire et
  publie quand même les règles ; les objets sont listés comme laissés derrière.
* **La propre session antérieure de DENIS.** DENIS nomme ses sessions de gestion « DENIS ». Une session antérieure du propre
  compte de DENIS sous ce nom qui détient encore des modifications (une réponse de publication perdue, un arrêt) est abandonnée par son identifiant avant
  l’écriture suivante ; une qui ne peut pas être abandonnée est nommée comme appartenant à DENIS (« Une session de gestion antérieure de DENIS ... »).
  Depuis la 4.6.0, cela n’arrive que quand DENIS écrit (une application, une levée, un retrait), comme première étape enregistrée de cette
  action ; faire un plan ne fait que lire les sessions et ne modifie rien sur le serveur de gestion.
  **[verify]** sur un vrai serveur que `show-sessions` renvoie le nom de la session.

## 4.6.2 : un groupe renommé et un hôte modifié

Documenté à partir du code. Un groupe de blocage non trouvé sous son nom alors que l’objet hôte de DENIS est toujours là est « impossible à dire » :
la levée ne retire rien et reste ouverte, la vérification montre qu’elle ne peut pas le dire. L’hôte de DENIS dans le groupe avec un
commentaire ou une adresse modifié est un écart, et non une disparition ; la levée le retire du groupe.

Un groupe renvoyé sans sa liste de membres est une réponse que DENIS ne peut pas lire, jamais un groupe vide (pour une ligne de l’ancienne
route aussi : sa levée ne retire alors rien et n’est pas « levée »). Une règle drop d’un blocage de flux renommée dans SmartConsole (elle porte toujours le commentaire de DENIS et nomme les propres
hôtes de l’action) est un écart, jamais « disparu » ; la levée la retire.

## 4.10.1 : une règle modifiée, et un retrait qui n’est pas installé

Documenté d’après le code ; pas essayé sur un vrai Management Server.

* **Une règle que DENIS a créée et qu’une personne a modifiée n’est pas supprimée.** Quand le commentaire, l’action,
  les adresses ou le service de la règle de DENIS ont été modifiés dans SmartConsole, la levée est refusée, dit de
  quelle règle il s’agit, et l’action reste ouverte comme écart. Vérifiez la règle, supprimez-la dans SmartConsole si
  elle n’est pas nécessaire, publiez, et levez de nouveau l’action. Une règle seulement déplacée, désactivée ou
  renommée est toujours retirée par la levée. Il en va de même pour une règle modifiée qui a aussi été renommée :
  DENIS la trouve par ses propres objets hôte.
* **Reprendre une règle modifiée.** Quand vous voulez garder la règle, choisissez *Résolu à la main…* après la levée
  refusée et confirmez que vous la reprenez. Il faut une raison et votre mot de passe, et c’est inscrit au journal
  d’audit. L’enregistrement se ferme comme *Modifié en dehors de DENIS* ; la règle et les objets de DENIS qu’elle
  utilise restent, et DENIS ne les surveille plus et n’y met plus fin. Une règle encore telle que DENIS l’a posée est
  refusée : levez-la plutôt.
* **Un retrait qui n’est pas installé n’est pas « disparu ».** Quand DENIS a publié le retrait d’un blocage et que
  l’installation a échoué, les passerelles appliquent encore le blocage : la vérification régulière répond «
  impossible à dire » jusqu’à ce qu’une politique de passerelle plus récente que la dernière publication soit là.
  Levez de nouveau l’action.
* **Un retrait que quelqu’un d’autre a publié sans l’installer n’est pas « disparu » non plus.** DENIS compare l’heure
  de la dernière publication (`show-last-published-session`) avec la date d’installation de la politique de chaque
  passerelle des réglages (`show-gateways-and-servers`). Tant qu’elles ne sont pas toutes plus récentes, l’action est
  *non confirmée* ; des dates illisibles sont « impossible à dire ». Installez la politique dans SmartConsole, ou
  levez l’action : DENIS l’installe alors. Toute publication ultérieure compte aussi ; sur un serveur avec beaucoup de
  publications, l’action peut donc rester ouverte jusqu’à l’installation suivante. Une publication faite pendant une
  installation peut paraître installée (meilleure estimation : Check Point date l’installation, pas la révision qui a
  été compilée).
* **Une passerelle qui avait le blocage et que le Management Server ne répertorie pas** (renommée, masquée au compte de
  DENIS ou mise hors service) est « impossible à dire » : DENIS ne sait pas si elle bloque encore. L’action reste ouverte
  et nomme la passerelle. Vérifiez-la ; si elle ne bloque pas, marquez l’action *Résolu à la main*.

<!-- source-sha256: cb66f9256bd056f2ace79dcec338da233adf856969ce1d9d16228a8b236f605f -->
