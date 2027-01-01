# Application des mesures : Cisco Secure Firewall Device Manager (FDM)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/ftd_fdm.md) fait foi.*

Pilote un pare-feu Cisco Secure Firewall Threat Defense (FTD) géré localement avec son Device Manager.

État : **Le blocage d’un appareil par le groupe réseau est vérifié dans le bac à sable Cisco DevNet, sur un FTD virtuel 7.0.1-84, le 29 octobre 2026. Tout le reste de ce connecteur est Expérimental.** « Vérifié » signifie ici exactement ce qui a été exécuté (ci-dessous) ; c’était un appareil virtuel, pas un FTD physique, et DENIS ne l’appelle pas du matériel réel. Vérifié : le blocage d’un appareil par le groupe réseau (`network_group`), y compris le déploiement, la levée et *Tester la connexion*. Toujours Expérimental, vérifié uniquement contre un faux FDM dans les propres tests de DENIS : le groupe de quarantaine (`quarantine_group`) et le blocage de flux avec une règle de refus (`deny_rule`). Terminer les sessions n’est pas possible par l’API REST de FDM. Ce qui a été vérifié ou non est listé ci-dessous sous *Vérifié et non vérifié*.

Cette page concerne un FTD que vous gérez **localement avec FDM** (le gestionnaire embarqué). Un FTD géré par un Firewall Management Center (FMC) correspond à un autre connecteur.

Usage en laboratoire : le blocage d’un appareil par le groupe réseau n’a besoin d’aucun interrupteur de laboratoire. Le groupe de quarantaine et le blocage de flux (règle de refus) ne sont autorisés que tant qu’un administrateur a activé à la fois *Autoriser les connecteurs expérimentaux (usage en laboratoire)* et *Autoriser les actions expérimentales (usage en laboratoire)* sous *Réglages → Politique de réponse*, et ils portent la marque Expérimental. Ce connecteur est nouveau en 4.1 et n’a pas d’ancien bouton de blocage. Tout passe par la fenêtre Réagir : un plan que vous lisez, une confirmation, une limite de temps (une heure par défaut) et une levée que DENIS effectue aussi de lui-même quand le temps est écoulé.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les serveurs DNS et d’annuaire, pour tout ce qui figure dans les *réseaux protégés* du connecteur et dans *Ne jamais bloquer ces adresses IP*, pour l’adresse que vous utilisez pour accéder à la console, pour l’adresse figurant dans l’URL de base du connecteur, et pour chaque adresse du FTD lui-même (ses interfaces et l’adresse de secours d’une paire à haute disponibilité, que DENIS lit dans FDM à chaque fois).

## Ce que DENIS peut faire sur un FTD

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (groupe réseau) | Un objet réseau `denis-<tag>-<id>` (`HOST`, sa description commençant par la marque `DENIS managed; owner <tag>; action <id>; ...`), ajouté au groupe réseau que vous avez créé pour les blocages, puis un déploiement. | Il ne crée pas la règle d’accès qui fait que le groupe bloque quoi que ce soit : c’est **votre propre règle d’accès** qui se réfère au groupe qui le fait. Il ne met pas fin aux connexions ouvertes. |
| **Quarantaine** (groupe réseau) | Le même objet réseau, ajouté à un second groupe réseau que vous avez créé pour la quarantaine, puis un déploiement. | Il ne crée **aucune règle d’accès** et jamais de règle d’autorisation. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles d’accès. |
| **Bloquer un flux** (règle de refus) | Deux objets réseau (`denis-<tag>-<id>-src` et `-dst`), un objet de port `denis-<tag>-<id>-svc` pour un protocole et un port, et une règle d’accès `denis-<tag>-<id>` avec l’action DENY, placée en tête de la politique d’accès, puis un déploiement. Avec les deux sens : une seconde règle `denis-<tag>-<id>-r`. | Il n’écrit jamais de règle allow ou trust, de réseau ni `any`, ni de règle pour les adresses propres du FTD. L’ICMP est refusé (FDM le fait correspondre par des objets de protocole que DENIS ne construit pas). Uniquement quand *Autoriser DENIS à créer des règles de refus sur ce pare-feu* est coché. |
| Terminer les sessions | **Impossible par l’API REST de FDM.** | DENIS n’exécute pas la ligne de commande pour le faire. |
| Désactiver le port | Impossible sur un pare-feu. | |

Chaque objet que DENIS crée porte la marque dans sa description, le retrait est donc exact : DENIS ne retire que ce qui porte sa propre marque, par son nom, et un objet avec l’étiquette d’une autre installation n’est jamais touché. Une règle d’accès n’a pas de description dans FDM, une règle de flux est donc reconnue par son nom `denis-<tag>-...` et par le fait qu’elle ne se réfère qu’aux propres objets de DENIS. Une règle que quelqu’un a renommée reste celle de DENIS quand elle se réfère exactement aux deux objets d’adresse propres à l’action (4.10.1) ; une levée la retire sous son nouveau nom. Le texte que vous avez tapé (le motif) n’est jamais écrit sur le FTD : la marque ne contient que l’étiquette propre à DENIS, le numéro de l’action, votre nom de connexion et l’heure de fin prévue.

## Le déploiement fait partie de l’action

FDM garde chaque modification comme une **modification en attente** tant qu’un déploiement n’a pas été exécuté, et un déploiement publie **toutes** les modifications en attente de tous les administrateurs. Il dure d’environ une minute à plusieurs minutes. Donc :

* **Une modification n’est en vigueur qu’une fois le déploiement terminé.** DENIS lance la tâche de déploiement, l’attend (jusqu’à environ dix minutes) et enregistre le numéro de tâche et l’heure comme une étape. Tant qu’il n’a pas relu le résultat, l’action est **non confirmée**. Seule une relecture qui montre la modification déployée la rend *appliquée*.
* **DENIS refuse de faire une modification tant qu’un autre administrateur a des modifications en attente.** Il lit la liste des modifications en attente avant d’écrire quoi que ce soit ; si elle montre une modification faite par quelqu’un d’autre, ou dont on ne peut pas prouver qu’elle est de DENIS, le plan le dit et rien n’est écrit, parce qu’un déploiement lancé par DENIS la publierait. Il relit la liste juste avant le déploiement. FTD 7.0.1 n’indique aucun auteur sur une modification en attente, DENIS y accepte donc exactement les entités que sa propre action a écrites (son objet `denis-<tag>-<id>`, par identifiant, et le groupe de blocage ou de quarantaine tant que la version du groupe est toujours celle que sa dernière modification à lui lui a donnée) et refuse tout le reste. Après que DENIS a retiré une modification jamais déployée, FDM conserve une mise à jour en attente du groupe dont le contenu est égal à celui qui est déployé : DENIS la reconnaît comme la sienne par cette version, et son prochain déploiement la publie. Quand votre version de FDM nomme l’auteur d’une modification en attente, DENIS utilise l’auteur. Demandez d’abord à cette personne de la déployer ou de l’abandonner. Une levée qui doit déployer est retenue de la même façon : l’action reste active, DENIS vous en informe et réessaie plus tard. Si votre version de FDM ne peut pas donner la liste à DENIS, DENIS refuse aussi, sauf si vous cochez *Déployer sans vérifier les modifications en attente d’autres administrateurs* (désactivé par défaut ; lisez son avertissement).
* **Un déploiement échoué ne publie rien.** DENIS retire ses propres objets et règles en attente, ne redéploie pas, et l’action échoue.
* **Un déploiement encore en cours quand DENIS cesse d’attendre, ou dont la réponse est perdue,** laisse l’action *non confirmée*. Une levée (ou la prochaine tentative automatique) déploie alors le retrait.
* **Jetons.** DENIS se connecte avec le mot de passe de l’utilisateur (`POST /fdm/token`) et garde le jeton porteur en mémoire pour tous les appels à ce FTD (le plan, la modification, les relectures et la levée), en le renouvelant avec le jeton de renouvellement avant qu’il n’expire et chaque fois que FDM répond 401, un long déploiement n’échoue donc pas sur un jeton expiré. FDM révoque le jeton antérieur d’un utilisateur quand le même utilisateur se reconnecte : quand FDM dit que le jeton a été révoqué, DENIS se reconnecte une fois et répète la requête une fois. Une personne (ou un second connecteur) qui se connecte avec l’utilisateur de DENIS met fin à la session de DENIS et inversement, donnez donc à DENIS son propre utilisateur. *Tester la connexion* pour un connecteur enregistré utilise la session de ce connecteur (4.6.0) et ne se connecte avec le mot de passe que quand cette session n’a plus de jeton valide, un test ne met donc pas fin à la session d’une action en cours.
* Un déploiement peut interrompre brièvement l’inspection du trafic sur le FTD, selon ce qui a changé par ailleurs (le plan le dit).
* Une modification **jamais déployée** (le déploiement a échoué ou n’a jamais été lancé) est retirée des modifications en attente sans déploiement. Une modification qui a été déployée, ou qui a pu l’être, est supprimée et déployée.

## Configuration sur le FTD

Vérifiez ces points dans la documentation de Cisco pour votre version logicielle avant de vous y fier.

1. **Un utilisateur pour DENIS.** Dans FDM, *System Settings → Management Access → AAA* (ou *Device → System Settings → Local users*), créez un utilisateur local avec un rôle qui peut modifier les objets et les politiques et déployer (un **Administrator** ; savoir si un rôle en lecture-écriture peut déployer est **[verify]**). **Donnez à DENIS un utilisateur à lui seul**, que personne d’autre n’utilise : une nouvelle connexion avec le même utilisateur révoque le jeton de la session antérieure dans FDM, une personne et DENIS sur un même compte ne cessent donc de se déconnecter mutuellement, et sur les versions qui nomment l’auteur d’une modification en attente, une personne sur le compte de DENIS ressemblerait à DENIS. Trois mots de passe erronés de suite font refuser les connexions par FDM pendant plusieurs minutes, vérifiez donc le mot de passe avant de l’enregistrer.
2. **L’API REST.** L’API REST de FDM est servie par l’interface web de FDM sur son port HTTPS (443 par défaut). Autorisez l’adresse de DENIS dans *System Settings → Management Access → Management Interface* / les listes d’accès de l’interface de données pour HTTPS.
3. **Le groupe de blocage et votre propre règle.** Créez un groupe réseau (par exemple `DENIS-BLOCK`) avec au moins un membre (FDM ne conserve pas un groupe vide ; DENIS refuse d’ajouter à un groupe vide, mettez-y donc un objet de remplacement, par exemple `192.0.2.255`), et **votre propre** règle d’accès qui refuse le groupe, placée haut dans la politique d’accès.
4. **Quarantaine (facultatif).** Un second groupe réseau (avec un membre de remplacement) et **vos propres règles d’accès** qui l’utilisent : autorisez ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et refusez le reste. DENIS ne crée, ne vérifie ni ne modifie jamais ces règles.
5. **Blocages de flux (facultatif).** Cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des règles d’accès sur ce FTD. C’est désactivé par défaut, et DENIS ne créera aucune règle de flux tant que c’est désactivé. L’activer demande à nouveau votre mot de passe, comme l’activation de l’application des mesures. Une règle fastpath du préfiltre ou une règle trust placée au-dessus peut encore laisser passer le trafic avant que la politique d’accès soit examinée, et DENIS ne peut pas voir la politique de préfiltre.
6. **Dans DENIS** (*Réseau → Équipements → Ajouter un connecteur → Cisco FTD (FDM)*) : **URL de base** (`https://<FTD address>`, ajoutez `:port` si vous l’avez modifié), **Nom d’utilisateur** et **Mot de passe** (stocké scellé sous `nac.ftd_fdm.password`), le **Nom du groupe réseau de blocage**, le groupe de quarantaine et le Nom de la politique d’accès facultatifs (vide = l’unique politique d’accès de l’appareil), et les réglages TLS ci-dessous.

## TLS

* **Certificat épinglé (recommandé).** Laissez *Vérifier le certificat TLS* coché et collez le certificat du FTD (PEM) dans *Certificat épinglé de l’appareil*. Un certificat auto-signé n’est approuvé que si c’est celui qui est épinglé.
* **Vérification désactivée.** Décochez *Vérifier le certificat TLS* pour un laboratoire. La connexion est chiffrée mais non authentifiée.

Changer l’URL de base, les réglages TLS ou le certificat épinglé alors que le mot de passe enregistré est conservé demande votre mot de passe DENIS (la même règle que pour tous les connecteurs).

## Ce que DENIS enregistre

La ligne du registre est écrite avant tout changement (`unconfirmed`), l’entrée d’audit avant que le connecteur soit touché, et chaque requête qui change quelque chose est une étape (objet créé, ajouté au groupe, règle créée, déploiement avec son numéro de tâche et son heure). Une levée ou une fin automatique retire par nom et par marque et déploie ; si FDM refuse, ou si une modification en attente de quelqu’un d’autre gêne, l’action reste active et DENIS réessaie, avec des attentes croissantes, et vous en informe.

Les objets, objets de port et règles qui portent la marque de votre installation DENIS (ou le nom et les objets) mais n’appartiennent à aucune action active (par exemple après une restauration de la base de données) sont listés comme orphelins, avec un bouton pour les retirer. En retirer un déploie, il est donc retenu par la même vérification des modifications en attente d’autres administrateurs. Les objets avec l’étiquette d’une autre installation, et tout ce qui n’a pas la marque, ne sont jamais listés comme appartenant à DENIS ni retirés.

## Tout retirer à la main

Dans FDM, *Objects → Networks* (filtrez sur `denis-`), retirez d’abord le membre de votre groupe, puis supprimez les objets ; supprimez les règles nommées `denis-...` sous *Policies → Access Control* ; supprimez les objets de port nommés `denis-...` sous *Objects → Ports* ; puis déployez.

## Vérifié et non vérifié

* **Vérifié dans le bac à sable Cisco DevNet sur un FTD virtuel 7.0.1-84, le 29 octobre 2026 : le blocage d’un appareil par le groupe réseau, le cycle complet.** Avec les correctifs de la 4.3.1 : *Tester la connexion* (connexion, politique d’accès, le groupe avec son membre, aucune modification en attente d’autres administrateurs) ; le plan d’un blocage (aucun refus) ; l’application, qui s’est terminée `enforced` (« confirmé en relisant l’appareil », 66 s : objet créé, ajouté au groupe, déploiement `DEPLOYED` ; FDM a ensuite montré l’objet dans le groupe et aucune modification en attente) ; la levée, qui s’est terminée `restored` (63 s : le groupe revenu à son élément de remplacement, l’objet supprimé, aucune modification en attente) ; et le nettoyage. C’est la seule chose vérifiée, sur un appareil virtuel, pas sur du matériel, et sur cette version uniquement.
* **Vérifié contre un FTD (virtuel) en fonctionnement, le 29 octobre 2026, première passe avec la version publiée DENIS 4.3.0.** Le même FTD virtuel, un test de l’API REST :
  * `POST /fdm/token` avec `grant_type` `password` répond `access_token`, `refresh_token`, `expires_in` (1800) et `refresh_expires_in` (2400) ; le jeton porteur est accepté sur les autres appels.
  * Les listes répondent `{"items": [...], "paging": {...}}` et respectent `limit`.
  * `POST /object/networks` avec `subType` `HOST`, et un groupe réseau avec des `objects` donnés sous la forme `{id, type, version, name}`.
  * `POST /operational/deploy` lance une tâche et `GET /operational/deploy/{id}` répond `QUEUED`, puis `DEPLOYING`, puis `DEPLOYED`, environ 80 secondes pour une petite modification.
  * Le *Tester la connexion* de la console (connexion, politique d’accès, groupe de blocage, modifications en attente) et un plan de blocage.
  * `GET /operational/pendingchanges` existe, et ses entrées **ne portent aucun auteur** sur 7.0.1 (`entityId`, `entityName`, `entityType`, `type`, `links`, `referencesAdded`, `valuesAdded`). DENIS 4.3.0 a donc refusé de déployer sa propre modification et l’a annulée ; DENIS reconnaît maintenant ses propres entités comme décrit ci-dessus. Après cette annulation, FDM détenait encore une mise à jour en attente du groupe de blocage.
  * Une nouvelle connexion du même utilisateur révoque le jeton antérieur (« Password-granted access-token has been either revoked or obsolete ») ; trois mots de passe erronés verrouillent les connexions pendant plusieurs minutes.
* **Vérifié contre un faux FDM local en TLS, dans la suite de tests** (le faux répond aux modifications en attente sans auteur et révoque les jetons comme le vrai) : la séquence de requêtes, la marque, le fait qu’aucune règle d’autorisation n’est jamais écrite et qu’une règle de flux va en premier, la vérification de position et le retrait d’une règle qui n’a pas atterri en tête, le déploiement (de nombreuses interrogations, une tâche échouée, une tâche qui ne se termine jamais, « rien à déployer »), le refus tant qu’un autre administrateur a des modifications en attente (avec et sans champ d’auteur, avant l’écriture et entre l’écriture et le déploiement, et quand la liste ne peut pas être lue), la mise à jour de groupe restée après un retrait, le retrait d’une modification non déployée sans déploiement, une levée retenue par la modification en attente d’un autre administrateur et terminée quand elle a disparu, une seule connexion partagée par FTD, un jeton révoqué remplacé par une seule nouvelle connexion, le renouvellement du jeton avant expiration et après un 401, la pagination au-delà de 100 objets avec un appareil qui ignore le filtre, les réponses perdues, la liste et le retrait des orphelins, et le fait que les refus n’envoient rien.
* **Pas encore vérifié sur un vrai FTD (virtuel ou physique).** La quarantaine par le groupe réseau, les règles de flux (règles d’accès), le retrait d’orphelins, d’autres versions de FDM, la haute disponibilité, et ces faits du fournisseur (marqués **[verify]** dans le code) :
  * La connexion par `refresh_token` sur un vrai appareil, ainsi que `offset` et `filter=name:<name>` sur les listes (DENIS compare aussi les noms lui-même et suit `paging.next`).
  * `PUT /object/networkgroups/{id}` avec l’objet entier et la `version` du groupe répond le groupe avec sa nouvelle `version`, `DELETE`, et `POST /object/tcpports` et `/object/udpports` avec `port` sous forme de nombre ou de `from-to`.
  * `POST /policy/accesspolicies/{id}/accessrules?at=0` met la règle en premier, et la liste des règles revient dans l’ordre d’évaluation.
  * Un déploiement qui échoue répond `FAILED` ; un déploiement sans rien en attente répond une erreur qui le dit.
  * Les modifications en attente sur des versions de FDM autres que 7.0.1 (si elles nomment l’auteur ; les noms de champs que DENIS lit sont `userName`, `username`, `user`, `modifiedBy`, `lastModifiedBy` et `createdBy`).
  * `GET /devices/default/interfaces` montre l’adresse de chaque interface et l’adresse de secours d’une paire à haute disponibilité (DENIS lit chaque adresse IPv4 de la réponse sauf les masques réseau ; une adresse qu’une interface apprend par DHCP n’est pas dans la configuration et n’est pas vue), et `GET /devices/default/subinterfaces` peut ne pas exister.
  * Les règles d’accès correspondent aux adresses réelles (non traduites).
  * Un FTD dans une paire à haute disponibilité peut nécessiter un déploiement sur les deux unités ; DENIS ne parle qu’à l’unité vers laquelle il est dirigé.
  * Si FDM a un appel REST qui met fin aux connexions ouvertes : DENIS n’en a trouvé aucun, la capacité est donc non prise en charge, jamais simulée.

## Limites

* IPv4 uniquement.
* Une modification n’est en vigueur qu’après le déploiement, des minutes plus tard, et une levée aussi. La fenêtre Réagir, le plan et la levée le disent (4.11.0). La limite de temps d’une action commence quand le déploiement est terminé, une courte limite est donc quand même réelle, mais choisissez au moins plusieurs minutes.
* Le blocage d’un appareil et la quarantaine ne font rien tant que **votre propre** règle d’accès ne se réfère pas au groupe.
* Une règle de flux arrête les nouvelles connexions ; les connexions ouvertes le restent. Elle n’arrête pas le trafic à l’intérieur d’un sous-réseau.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom du groupe réseau de blocage** : le groupe réseau que vous avez créé pour les blocages. DENIS y ajoute un objet réseau pour l’appareil et le retire ensuite, et rien d’autre : c’est votre propre règle d’accès qui se réfère au groupe qui décide s’il bloque quoi que ce soit. Une modification n’est en vigueur qu’après le déploiement, qui prend des minutes.
- **Nom du groupe réseau de quarantaine (facultatif)** : le groupe réseau que vous avez créé pour la quarantaine. DENIS y déplace un appareil et l’en retire, et rien d’autre : ce que le groupe peut atteindre est décidé par vos propres règles d’accès sur le FTD. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver la quarantaine sur ce FTD.
- **Nom de la politique d’accès (facultatif)** : la politique d’accès en tête de laquelle DENIS met des règles de refus quand vous bloquez un flux. Laissez vide pour utiliser l’unique politique d’accès de l’appareil.
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer une règle de refus par blocage de flux en tête de la politique d’accès, nommée denis-... , et la supprimer quand l’action se termine. Il ne crée jamais de règle d’autorisation et n’utilise jamais d’autre adresse que les deux hôtes du flux. Une mauvaise règle de refus peut couper du trafic : n’activez ceci que si vous l’acceptez.
- **Déployer sans vérifier les modifications en attente d’autres administrateurs** : désactivé par défaut. Un déploiement publie toute modification en attente sur le FTD, y compris des modifications qu’un autre administrateur n’a pas terminées, DENIS refuse donc de déployer tant qu’il voit des modifications qui ne sont pas les siennes, ou quand il ne peut pas lire la liste. Ne cochez ceci que si votre version de FDM ne peut pas donner cette liste à DENIS et si vous acceptez qu’un déploiement puisse publier des modifications en attente d’autres personnes.

## 4.5.0 : vérifications et levées

* **Configuré mais pas encore déployé.** La vérification horaire et *Vérifier* ne clôturent plus une action comme « n’est plus sur l’appareil »
  quand l’objet ou la règle de DENIS est sur FDM comme prévu mais non déployé : l’action reste active et non confirmée
  (« La modification de DENIS est sur FDM comme prévu mais pas encore déployée sur le FTD »), et est confirmée une fois le déploiement
  exécuté. Une mise à jour de groupe que DENIS a laissée en attente après le retrait d’une autre action n’est pas prise pour celle de ce blocage.
  Une suppression qui attend son déploiement, qui qu’en soit l’auteur, n’est pas non plus « disparue » (4.10.1).
* **Une règle que quelqu’un a déplacée.** Une règle de flux qui est toujours là mais plus en premier, ou plus telle que DENIS l’a définie, garde
  l’action active avec un avis ; la levée la retire. Seule une règle qui a disparu clôt l’action.
* **Un arrêt pendant l’attente du déploiement.** DENIS enregistre « deploy started » avec l’identifiant de tâche avant d’attendre. Après une
  mise à jour ou un redémarrage dans cet intervalle, la levée déploie son retrait (avant la 4.5.0, elle pouvait sauter le déploiement).
  Une tâche qui s’est terminée en FAILED est toujours retirée sans déploiement, comme avant.
* Seules les propres règles de **refus** de DENIS comptent comme des « règles de DENIS au-dessus de sa règle » (une règle nommée comme celles de DENIS qui autorise
  ne compte pas).

## 4.6.2 : groupes renommés, objets modifiés et preuve de déploiement

Documenté à partir du code ; non essayé sur un FTD.

* Un groupe de blocage non trouvé sous son nom alors que l’objet de DENIS est toujours là est « impossible à dire » pour la vérification et la levée
  (rien n’est retiré). L’objet de DENIS dans le groupe avec une autre adresse ou une description modifiée est un écart, et non une disparition ;
  la levée le retire du groupe, laisse l’objet et est confirmée sans attendre que l’objet disparaisse.
* Une levée est confirmée par son propre déploiement (ou par une liste en attente qui ne contient rien de DENIS), jamais par le déploiement
  du blocage.
* Quand les étapes propres à DENIS n’enregistrent aucun déploiement du blocage mais que la liste en attente contient le retrait de l’objet de DENIS (le
  déploiement de quelqu’un d’autre l’a publié), la levée ou l’annulation d’un blocage échoué déploie le retrait, après la vérification des modifications
  d’autres personnes. Une telle levée n’est confirmée que lorsque plus rien de l’action n’est en attente ; une liste qui ne peut pas être lue est
  « impossible à dire ».

* Une règle de refus d’un blocage de flux renommée sur l’appareil (elle nomme toujours les propres objets de l’action) est un écart, jamais « disparu » ;
  la levée la retire. Un objet du flux dont la description a été modifiée est laissé par la levée et ne retient plus sa
  relecture.
* **Un objet que quelque chose à vous utilise encore est laissé (4.10.1).** Quand une règle d’accès à vous (par exemple une copie de la
  règle de refus de DENIS) utilise un objet de l’action, ou que FDM refuse de le supprimer, la levée retire la règle ou le membre de
  groupe propre à DENIS, déploie cela et se termine. L’objet reste et est listé comme orphelin. Votre copie d’une règle de refus
  continue de bloquer le flux jusqu’à ce que vous la retiriez. Essayé seulement contre le faux FDM de la suite de tests ; qu’un vrai
  FDM refuse de supprimer un objet utilisé est une meilleure estimation.
* **Un objet réseau renommé est trouvé par le marqueur de DENIS.** Quand l’objet créé par DENIS a été renommé sur
  l’appareil, la vérification montre un écart et la levée le retire du groupe sous le nom qu’il a maintenant.
* **Un retrait qui n’est pas déployé n’est pas « disparu ».** Tant que le retrait d’un blocage attend son déploiement,
  ou que DENIS ne peut pas lire les modifications en attente, la vérification répond « impossible à dire » : le
  pare-feu peut encore appliquer le blocage.

<!-- source-sha256: 4e641c46de1c435c2a52f8ed8c6eb420235c8b9f6b0f1033dd381d345a64e041 -->
