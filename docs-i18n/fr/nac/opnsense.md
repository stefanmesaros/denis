# Application des mesures : OPNsense

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/opnsense.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la documentation de l’API REST publiée par OPNsense et des sources des contrôleurs, et vérifié contre un faux OPNsense dans les propres tests de DENIS. Cela n’a jamais été exécuté contre un vrai OPNsense. Rien ici n’est listé comme validé sur du matériel.

Usage en laboratoire : le blocage d’hôte (alias) n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. Les actions nouvelles en 4.1 (blocage de flux, quarantaine, fin des sessions) exigent en plus *Autoriser les actions expérimentales (usage en laboratoire)*. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les adresses de la liste des protégés de ce connecteur, pour une adresse figurant dans une alerte `arp_conflict` ouverte (sauf si l’administrateur coche une case pour l’accepter) et pour toute adresse appartenant à l’OPNsense lui-même, avant que quoi que ce soit soit envoyé. La levée n’est jamais refusée pour ces raisons.

## Ce que DENIS peut faire sur un OPNsense

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (alias) | Une adresse, ajoutée à l’alias que vous avez créé pour les blocages, puis **apply** du filtre du pare-feu, puis fin des états ouverts de l’appareil (au mieux). | Il ne crée ni ne modifie jamais la règle qui utilise l’alias. Une adresse déjà dans l’alias est refusée : une entrée d’alias n’a pas de nom, DENIS ne pourrait donc pas distinguer la sienne de la vôtre, et il ne reprend jamais la vôtre. |
| **Quarantaine** (alias de quarantaine) | La même chose, dans un second alias que vous avez créé pour la quarantaine. | Il ne crée jamais de règle d’autorisation et ne modifie jamais vos règles. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles pour cet alias (DHCP, DNS, NTP, un serveur de remédiation). DENIS ne les vérifie pas. |
| **Bloquer un flux** (règle de refus) | Une règle de refus **flottante** par sens, `denis-<tag>-<id>` (et `-r`), pour exactement une source, une destination, un protocole et un port : action `block`, `quick`, entrante, journalisée, séquence 1, créée par l’API de filtre, vérifiée comme étant devant toute autre règle flottante que DENIS peut lire, puis **appliquée**. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur ce pare-feu*. Refus uniquement : aucun chemin du code ne construit de règle pass. Jamais `any` comme source ou destination, jamais un réseau ou un nom. Une nouvelle règle ne coupe pas les connexions déjà ouvertes (pf garde ses états) : elle en arrête de nouvelles. |
| **Terminer les sessions** (suppression d’états) | Les états ouverts d’une adresse : lus d’abord, terminés seulement quand chaque état lu contient exactement cette adresse, au plus 2000. | Cela ne peut pas être annulé. L’appareil peut aussitôt ouvrir de nouvelles sessions. Si la liste des états contient aussi des états d’autres adresses (une correspondance en texte libre telle que `10.1.1.5` correspond aussi à `10.1.1.50`), DENIS n’en termine aucun et le dit. |
| Désactiver le port | Pas disponible : un pare-feu n’a pas de port d’accès que DENIS puisse couper. | |

Chaque règle que DENIS crée porte `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` dans sa description (les règles OPNsense n’ont pas de champ de nom, la description commence donc par le nom). Le texte que vous avez tapé comme motif n’est jamais envoyé à l’OPNsense. DENIS ne supprime que les règles qui portent sa propre marque de propriétaire. Une règle au nom de style DENIS qui ne porte pas la marque n’est jamais touchée, et l’action est refusée. Les entrées d’un alias n’ont pas de nom et ne peuvent pas porter de marque : elles ne sont jamais listées comme orphelines. Si l’enregistrement d’une entrée est perdu, retirez l’adresse de l’alias à la main.

## L’étape d’application fait partie de l’action

`addRule`, `delRule` et les appels d’alias ne modifient que ce qu’OPNsense a enregistré. DENIS enregistre donc **apply filter** comme une étape à part :

* un apply refusé est une action refusée : la règle que DENIS a enregistrée est retirée (et le filtre appliqué de nouveau), l’action se termine en *échec*, et rien de DENIS ne reste ; si ce nettoyage ne peut pas non plus être appliqué, l’action est *partiellement appliquée* et reste active jusqu’à sa levée ;
* un apply dont la réponse est perdue laisse l’action *non confirmée* ;
* la relecture relit la table des règles et ne compte la règle comme en vigueur que quand l’apply propre à l’action n’a pas échoué ;
* chaque retrait applique aussi, même quand la règle a déjà disparu de la configuration enregistrée, un retrait dont l’apply a échoué auparavant est donc publié par la tentative suivante.

OPNsense applique **toutes** les modifications enregistrées de ses règles à la fois. Une modification que quelqu’un d’autre a enregistrée dans l’interface web sans l’avoir encore appliquée est appliquée aussi. Le plan le dit.

## Configuration

1. **Alias de blocage.** Dans OPNsense, créez un alias de pare-feu de type *Host(s)* (*Firewall → Aliases*) dédié aux blocages de DENIS, et une **règle de blocage** qui l’utilise (comme source ou destination, selon vos besoins), placée haut dans les règles. DENIS ne crée ni ne modifie jamais cette règle. L’alias peut être vide ; il doit exister.
2. **Alias de quarantaine (facultatif).** Créez un second alias de type *Host(s)* et **vos propres règles** pour lui : autorisez ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et refusez le reste. DENIS ne les crée jamais. Saisissez le nom de l’alias dans *Nom de l’alias de quarantaine*. Laissez vide pour désactiver la quarantaine.
3. **Utilisateur d’API.** Créez un utilisateur pour DENIS (*System → Access → Users*), ne lui donnez que les privilèges nécessaires, puis créez sa clé et son secret d’API. Lecture et écriture : *Firewall: Alias: Edit* (entrées d’alias) et, pour les blocages de flux, *Firewall: Rules: Edit* et *Firewall: Automation: Filter*. Lecture : *Diagnostics: Interfaces* (pour lire les adresses propres du pare-feu) et *Diagnostics: Firewall* (états). Appliquer le filtre demande le privilège *Firewall: Rules*. N’autorisez l’utilisateur d’API que depuis l’adresse de DENIS si votre OPNsense peut le restreindre.
4. *Réseau → Équipements* → **OPNsense** → **Ajouter** : URL de base, Clé d’API, secret d’API, Nom de l’alias de blocage, *Ne jamais bloquer ces adresses IP* (DENIS lui-même, la passerelle, l’OPNsense) et, en option, l’alias de quarantaine. OPNsense a en général un certificat auto-signé : laissez *Vérifier le certificat TLS* coché et collez-le en PEM dans *Certificat épinglé*.
5. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des règles sur cet OPNsense. C’est désactivé par défaut, et DENIS ne créera aucune règle tant que c’est désactivé ; une règle créée auparavant est quand même retirée à la levée de son action. Le modifier demande votre mot de passe. Une mauvaise règle de refus peut couper du trafic.

## Comment un blocage de flux est placé

OPNsense évalue les règles flottantes avant les règles des interfaces, et une règle `quick` met fin à l’évaluation à la première correspondance. DENIS crée sa règle flottante (sans interface), `quick`, entrante, avec la séquence 1, la valeur la plus basse, puis relit les règles : si une autre règle flottante activée qu’il peut lire a une séquence de 1 ou moins (ou une séquence que DENIS ne peut pas lire), DENIS refuse au plan et, si la vérification échoue après la création de la règle, la retire. Donnez à vos propres règles flottantes une séquence supérieure à 1. Une règle des pages classiques *Firewall → Rules*, ou une règle que l’API de filtre ne liste pas, ne peut pas être vue par DENIS.

## Ce qui est vérifié

Uniquement contre le faux serveur OPNsense de `src/nac_opnsense/tests.rs` : l’ajout et la suppression dans l’alias avec l’apply, l’alias de quarantaine, la création, la recherche par nom, la vérification de la position et la suppression de la règle (les deux sens, TCP, UDP et ICMP pour IPv4 et IPv6, plages de ports), l’apply comme étape avec son refus, sa réponse perdue et sa compensation, les réponses perdues sur chaque écriture (l’action est *non confirmée* et peut toujours être levée), une étape refusée (compensée, rien de laissé derrière, ou *partiellement appliquée* et toujours levable), les refus liés à l’activation volontaire et aux interrupteurs de laboratoire, un alias manquant ou vide, les adresses propres du pare-feu, les orphelins trouvés par la marque de propriétaire et retirés uniquement quand ils la portent, et la fin bornée des sessions (correspondance non bornée, table illisible, plus de 2000 états, rien d’ouvert). **Non vérifié sur un vrai OPNsense.**

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* `POST /api/firewall/filter/addRule` avec `{"rule": {...}}`, `GET searchRule`, `POST delRule/<uuid>` et `POST apply` existent et se comportent comme documenté. Ils appartiennent à OPNsense 24.1 et ultérieur ; les versions antérieures n’ont pas d’API REST de filtre, et DENIS refuse alors un blocage de flux et le dit.
* Une règle **sans interface** est une règle flottante, et une règle flottante `quick` est évaluée avant les règles d’interface.
* `searchRule` renvoie `sequence`, `interface`, `enabled`, `description` et les champs de correspondance de chaque règle, et une `sequence` plus petite est évaluée en premier, 1 étant la valeur la plus basse.
* `filter/apply` répond `{"status": "OK"}` en cas de réussite.
* `alias/getAliasUUID/<name>` répond un `uuid` pour un alias existant (DENIS ne s’en sert que pour distinguer un alias manquant d’un alias vide ; quand il ne peut pas répondre, un alias vide est refusé).
* `alias_util/add` et `delete` modifient la table active, et le fait que l’entrée soit aussi enregistrée dans la configuration de l’alias et survive à un redémarrage n’est pas vérifié. La relecture après l’apply montre si l’apply l’a abandonnée.
* `diagnostics/interface/getInterfaceConfig` liste les adresses propres du pare-feu dans `ipv4[].ipaddr` et `ipv6[].ipaddr`. Quand il ne peut pas être lu, un blocage de flux est refusé ; une action sur un hôte continue (seule la liste des protégés garde alors l’adresse propre du pare-feu).
* `diagnostics/firewall/query_states` prend `{"filter": ...}` et répond des lignes avec `src_addr` et `dst_addr`, et `kill_states` avec le même filtre termine exactement les états que le premier appel a montrés.
* `description` accepte la marque de 255 caractères.
* pf garde les états établis : une nouvelle règle de blocage ne met pas fin aux connexions ouvertes. **Terminer les sessions** est le moyen de les couper, pour toutes les sessions de l’adresse.
* OPNsense ne propose aucun « appliquer et revenir en arrière sauf confirmation » sûr sur lequel DENIS s’appuie. (Les versions plus récentes ont un appel de point de sauvegarde pour le filtre ; DENIS ne l’utilise pas.)

## Limites

* IPv4 et IPv6 pour les flux et les actions sur les hôtes (un alias contient l’un ou l’autre).
* Le trafic entre deux appareils du même sous-réseau ne passe pas par le pare-feu, et aucune règle sur celui-ci ne l’arrête.
* Une règle de flux est flottante et entrante : elle est placée en premier parmi les règles flottantes uniquement. Aucune autre position n’est proposée.
* Une règle de refus pour un flux dans les deux sens représente deux règles (`denis-<tag>-<id>` et `denis-<tag>-<id>-r`).
* NAT : OPNsense filtre sur la source d’origine, avant le NAT sortant, et après qu’une redirection de port a traduit la destination.

## Identifiants

Le secret d’API n’est stocké que dans le magasin de secrets chiffré (`nac.opnsense.api_secret`) et envoyé en authentification HTTP Basic avec la clé d’API. Il n’est jamais écrit dans le registre, le journal d’audit ou une notification.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner et rien ne change pour elles : le même alias de blocage, la même entrée d’adresse brute, le même apply et le même appel `kill_states` lâche, les mêmes lignes de registre. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Les enregistrements des nouvelles actions sont levés par la liste des actions. Tant que des enregistrements de l’ancienne route sont ouverts, le réglage *Alias de blocage* ne peut pas être modifié (4.6.2).

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom de l’alias de quarantaine (facultatif)** : l’alias que vous avez créé pour la quarantaine. DENIS y déplace une adresse et l’en retire, et rien d’autre : ce que l’alias peut atteindre est décidé par vos propres règles sur l’OPNsense. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver la quarantaine.
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer une règle de refus flottante par blocage de flux sur cet OPNsense, en premier dans l’ordre des règles, nommée denis-... et marquée DENIS managed, appliquer les règles, et supprimer la règle quand l’action se termine. Il ne crée jamais de règle d’autorisation. Une mauvaise règle de refus peut couper du trafic.

## 4.5.0 : vérifications et prise de l’appareil

* **Une règle de refus que quelqu’un a déplacée** sous une autre règle flottante, désactivée ou modifiée garde l’action active avec un avis ;
  la levée la retire. Seules des règles qui ont disparu closent l’action.
* Seules les règles de **blocage** de DENIS comptent comme des « règles de DENIS devant celle-ci ».
* Chaque chemin d’écriture prend la prise de l’appareil (une modification à la fois par OPNsense), comme sur FortiGate et PAN-OS. L’alias
  de blocage est à DENIS seul : une adresse que quelqu’un d’autre y a ajoutée est retirée par la levée par DENIS de la même adresse.

## 4.10.1 : une règle dont la description a été modifiée

Documenté d’après le code ; pas essayé sur un vrai OPNsense.

* La règle de refus de DENIS renommée sur le pare-feu, avec le texte *DENIS managed* toujours dans sa description, est
  un écart ; la levée la retire.
* Quand ce texte a disparu aussi, la règle garde l’action ouverte : DENIS la connaît par l’identifiant qu’OPNsense lui
  a donné, mais sans le texte il ne la supprime pas. Une règle de blocage que vous avez ajoutée vous-même pour le même
  trafic a un autre identifiant et ne retient pas la levée. Ce n’est que si DENIS n’a jamais appris l’identifiant (la
  réponse s’est perdue) que toute règle de blocage pour le même trafic absente au moment du plan garde l’action
  ouverte. Supprimez-la dans OPNsense, appliquez, et levez de nouveau l’action ; pour garder la règle, fermez l’action
  avec *Résolu à la main*. Les actions faites avant la 4.10.1 n’ont pas de liste des règles d’alors et sont jugées
  comme avant.

<!-- source-sha256: 8af6f5722b58249ff70ab77c7756d855dd913b335760fc4e81ec80f824467ee5 -->
