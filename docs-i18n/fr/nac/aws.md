# Application des mesures : groupes de sécurité Amazon Web Services (AWS)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/aws.md) fait foi.*

État : **Vérifié dans un compte AWS de laboratoire (eu-central-1), le 3 novembre 2026 : le blocage d’hôte par le groupe de sécurité d’isolement et la quarantaine, avec recherche par adresse IP privée, les étiquettes `denis-owner`, `denis-action`, `denis-prior-groups` et `denis-sg`, la levée à l’expiration, le refus pour une adresse qu’aucune instance n’a, et les refus pour les identifiants d’instance protégés et les réseaux protégés.** Le reste a été construit à partir de la référence de l’API EC2 et vérifié contre un faux EC2 dans les propres tests de DENIS.

Usage en laboratoire : les deux actions sont vérifiées et ne nécessitent aucun réglage de laboratoire. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour une instance figurant sur la liste des protégés de ce connecteur, pour une adresse figurant dans une alerte `arp_conflict` ouverte (sauf si l’administrateur coche une case pour l’accepter), avant que quoi que ce soit soit envoyé. La levée n’est jamais refusée pour ces raisons.

## Ce qu’est vraiment l’ancien « blocage »

Avant la 4.1, le blocage de ce connecteur déplaçait chaque interface réseau d’une instance EC2 dans un seul groupe de sécurité que vous aviez créé pour la quarantaine. C’était toujours une **quarantaine de l’instance**, et non le blocage d’une adresse, et DENIS l’appelle désormais ainsi (*Quarantaine*, méthode `security_group_swap`). Les anciennes routes ont disparu (*Bloquer…* depuis la 4.7.0, *Débloquer…* depuis la 4.9.0). Une action refuse un identifiant d’instance que la liste des appareils de DENIS ne connaît pas (l’importation cloud AWS ne l’a pas listé) : sans elle, DENIS ne peut pas vérifier que l’instance n’est pas DENIS lui-même, la passerelle ou un appareil protégé. Lancez d’abord l’importation cloud du compte.

## Ce que DENIS peut faire sur AWS

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Quarantaine** (`security_group_swap`) | Chaque interface réseau de l’instance reçoit exactement un groupe de sécurité : celui que vous avez créé pour la quarantaine. DENIS mémorise les groupes qu’avait chaque interface et étiquette chaque interface (voir ci-dessous). | Il ne crée ni ne modifie jamais un groupe de sécurité ou une règle. Ce qu’une instance en quarantaine peut atteindre est décidé par les règles de votre groupe (DHCP, DNS, un serveur de remédiation). DENIS ne les vérifie pas. |
| **Bloquer l’appareil** (`isolation_sg`) | Le même échange, vers un second groupe que vous avez créé **sans aucune règle**, entrante ou sortante, l’instance ne peut donc ni envoyer ni recevoir de nouvelles connexions. | Idem : DENIS n’y crée ni ne vérifie jamais de règle. Une règle qui s’y trouve laisse passer ce trafic. |
| Bloquer un flux | **Pas disponible, et il ne le sera pas.** | Un groupe de sécurité ne fait qu’autoriser du trafic : il n’a pas de règle de refus, il ne peut donc pas bloquer un flux. Une liste de contrôle d’accès réseau (network ACL) peut refuser, mais elle s’applique à tout un sous-réseau et elle est à vous : DENIS n’y touche pas. |
| Terminer les sessions | Pas disponible : AWS n’a aucun appel que DENIS utilise pour mettre fin aux sessions. | |
| Désactiver le port | Pas disponible : une instance cloud n’a pas de port de commutateur. | |

## Configuration

1. **Utilisateur ou rôle IAM.** Créez un utilisateur IAM dédié à DENIS avec une clé d’accès et la stratégie minimale ci-dessous.
2. **Groupe de sécurité de quarantaine** et, si vous voulez le blocage d’hôte, un **groupe de sécurité d’isolement** : créez-les dans le VPC des instances et donnez leurs identifiants à DENIS. Pour le groupe d’isolement, **retirez aussi la règle sortante par défaut qui autorise tout**, sinon l’instance peut encore ouvrir des connexions. DENIS ne crée ni ne modifie jamais leurs règles.
3. Remplissez le connecteur : *ID de la clé d’accès IAM*, *clé d’accès secrète* (secret), *Région*, *ID du groupe de sécurité de quarantaine*, éventuellement *ID du groupe de sécurité d’isolement*, et les identifiants d’instance à ne jamais bloquer.

## Autorisations IAM minimales

```json
{
  "Version": "2012-10-17",
  "Statement": [
    { "Effect": "Allow",
      "Action": ["ec2:DescribeNetworkInterfaces"],
      "Resource": "*" },
    { "Effect": "Allow",
      "Action": ["ec2:ModifyNetworkInterfaceAttribute", "ec2:CreateTags", "ec2:DeleteTags"],
      "Resource": "arn:aws:ec2:<region>:<account>:network-interface/*" },
    { "Effect": "Allow",
      "Action": ["ec2:ModifyNetworkInterfaceAttribute"],
      "Resource": "arn:aws:ec2:<region>:<account>:security-group/*" }
  ]
}
```

**Pourquoi tous les groupes de sécurité du compte et de la région, et pas seulement les deux que vous avez créés.** AWS vérifie `ModifyNetworkInterfaceAttribute` contre
chaque groupe de sécurité qu’une interface *reçoit*. Mettre l’interface dans le groupe de quarantaine ou d’isolement nécessite ces deux-là, mais **la
remettre nécessite le groupe qu’elle avait auparavant**, et c’est n’importe quel groupe qu’une de vos instances utilise. Une stratégie qui ne nomme que les deux groupes de DENIS déplace
l’instance ailleurs et ne peut ensuite plus la ramener (AWS répond `UnauthorizedOperation` sur l’ancien groupe ; constaté lors de la première exécution contre un vrai compte
AWS, le 3 novembre 2026, région eu-central-1). Si vous ne voulez pas de `security-group/*`, listez chaque groupe que vos instances peuvent porter. Ne limitez jamais cette
instruction aux deux groupes de DENIS.

**Annuler une action faite à moitié (4.10.1).** Quand AWS refuse la modification d’une interface suivante, DENIS ne remet que les interfaces qu’il a modifiées dans cette action, et seulement tant qu’elles ont le groupe que DENIS leur a donné ou leurs groupes antérieurs : une modification faite entre-temps par quelqu’un d’autre reste. Quand les interfaces de l’instance ne peuvent pas être listées, la vérification régulière dit « impossible à dire », jamais « en vigueur ».

**DENIS le vérifie avant d’isoler quoi que ce soit.** Pour chaque interface réseau de l’instance, il envoie un *essai à blanc* de la modification (`ModifyNetworkInterfaceAttribute` avec `DryRun` : AWS répond `DryRunOperation` quand l’appel serait autorisé et ne change rien), une fois pour remettre l’interface dans les groupes qu’elle a maintenant et une fois pour lui donner le groupe de quarantaine ou d’isolement. Si AWS refusait l’un ou l’autre, DENIS le dit en clair et ne touche pas à l’instance : il n’isole jamais une instance qu’il ne pourrait pas libérer. Les essais à blanc sont deux requêtes supplémentaires par interface, uniquement quand une action est appliquée, et ils comptent dans le débit de requêtes du compte comme n’importe quel autre appel (une requête limitée est attendue comme décrit ci-dessous).

`DescribeNetworkInterfaces` ne peut pas être limité à des ressources dans EC2. **[verify]** les ARN de ressources exacts contre lesquels `ModifyNetworkInterfaceAttribute` est vérifié (l’interface, et chaque groupe de sécurité qu’elle reçoit) dans votre compte. `ec2:CreateTags` et `ec2:DeleteTags` ne sont nécessaires qu’aux nouvelles actions (les anciennes routes n’écrivent aucune étiquette) : sans `CreateTags`, une nouvelle action est refusée et reprend son échange, il n’y a donc jamais d’échange sans marque. DENIS n’a jamais besoin de `AuthorizeSecurityGroup*`, `RevokeSecurityGroup*`, `CreateSecurityGroup`, `DeleteSecurityGroup` ni d’aucune autorisation de liste de contrôle d’accès réseau, et un test garantit que le code ne les appelle jamais. Une condition sur l’étiquette `denis-owner` peut restreindre davantage `DeleteTags`.

## Comment une instance est trouvée

Les anciennes routes prennent un identifiant d’instance. Les nouvelles actions prennent l’**adresse IP privée** de l’instance : DENIS demande à EC2 les interfaces réseau qui ont cette adresse dans la région du connecteur, trouve l’instance à laquelle elles sont attachées, et refuse quand aucune instance, ou plus d’une (deux réseaux qui utilisent une même plage), l’a. Il exécute ensuite le garde-fou d’adresse générique sur **chaque** adresse de chaque interface de cette instance (une deuxième interface peut porter DENIS lui-même ou la passerelle), et applique la liste des protégés à l’identifiant d’instance.

## Les marques sur les interfaces réseau

Chaque interface que DENIS modifie par les nouvelles actions reçoit quatre étiquettes : `denis-owner` (l’étiquette de propriétaire de cette installation), `denis-action` (l’identifiant d’action), `denis-prior-groups` (les groupes qu’elle avait, séparés par des virgules, ou `unknown` quand ils ne tiennent pas dans les 256 caractères qu’une valeur d’étiquette peut avoir) et `denis-sg` (le groupe que DENIS y a mis). Vos propres étiquettes sont conservées. DENIS retire les siennes quand l’action se termine. Les étiquettes rendent un échange visible dans la console et permettent à DENIS de trouver un échange dont l’action est terminée ou dont l’enregistrement a été perdu (un orphelin, listé sous *Santé*). DENIS ne remet un orphelin qu’à partir de son propre enregistrement de l’action, et seulement tant qu’il porte encore le groupe que DENIS y avait mis. Si l’enregistrement est perdu, DENIS refuse et montre ce que dit l’étiquette `denis-prior-groups` : vérifiez-la et remettez les groupes vous-même, car quiconque peut écrire des étiquettes peut la modifier.

**Une restauration n’écrase jamais la modification de quelqu’un d’autre.** Quand une action se termine, DENIS ne remet une interface que tant qu’elle porte encore uniquement le groupe que DENIS y avait mis. Si un administrateur lui a donné d’autres groupes entre-temps, DENIS la laisse telle quelle, retire seulement ses propres étiquettes, et le dit dans le résultat de la levée : quelle interface, quels groupes elle portait à la place du groupe que DENIS avait défini (l’étiquette `denis-sg`), et que DENIS ne les a pas remis. Une telle levée n’est jamais signalée comme un simple « retiré » : la personne est invitée à regarder cette interface dans AWS.

## Pendant qu’une action est active

* **L’isolement ne tient que tant qu’aucun autre administrateur ne modifie les groupes.** Une modification de groupe de sécurité à la main (par exemple l’ajout d’un groupe ouvert à l’interface isolée) supprime l’isolement, et AWS n’a aucun moyen de l’interdire. DENIS ne s’y oppose pas.
* **Le balayage.** La tâche de réconciliation relit chaque action active auprès d’AWS au moins une fois par heure et une fois après chaque démarrage. Si une interface d’une instance isolée porte le groupe DENIS **et** un autre, DENIS garde l’action active (elle se termine donc quand même à son heure), écrit le constat dans la vérification de l’action, enregistre `nac.drift_partial` dans le journal d’audit et émet un avis de gravité élevée qui nomme l’interface et les groupes. Le même constat n’est pas annoncé de nouveau au balayage suivant. Si le groupe DENIS a complètement disparu, l’action est enregistrée comme retirée par quelqu’un d’autre, comme pour tous les connecteurs. **DENIS ne le corrige pas de lui-même :** remettre les groupes écraserait une modification qu’une personne a faite, peut-être exprès, et c’est à elle de dire lequel des deux est le bon. Le bouton *Vérifier maintenant* de l’action exécute aussitôt la même lecture.
* **La levée peut avoir du retard.** La tâche d’expiration démarre une levée 30 secondes après l’heure de fin (en retard, jamais en avance), puis relit AWS jusqu’à voir les anciens groupes, les groupes reviennent donc environ 30 à 45 secondes après l’heure affichée (45 secondes ont été observées dans le compte de laboratoire, avant la 4.7.0 ; depuis la 4.7.0, la tâche se réveille à la seconde prévue au lieu de regarder toutes les 10 secondes, pas encore mesuré sur AWS). Un appui sur *Lever* n’attend pas les 30 secondes.

## Les connexions déjà ouvertes

Un groupe de sécurité décide des **nouvelles** connexions. AWS garde vivantes les connexions qu’il suit déjà après que les groupes d’une interface ont changé, un `ping` ou une session SSH qui s’exécutait avant l’action peut donc continuer de fonctionner un moment, alors qu’une nouvelle connexion est refusée aussitôt. Cela a été constaté lors de la première exécution contre un vrai compte AWS (3 novembre 2026, eu-central-1) : un `ping` en cours a continué après l’échange ; l’arrêter et en démarrer un nouveau a montré le blocage. Si une connexion en cours doit se terminer immédiatement, terminez-la aussi sur l’instance, ou utilisez le groupe d’isolement, qui n’a pas non plus de règle sortante, et lancez l’action avant la session qui vous préoccupe.

## Comportement du cloud

* **Cohérence à terme.** EC2 est à cohérence à terme : une lecture juste après une écriture peut encore montrer les anciens groupes. DENIS relit, au plus quatre fois avec une pause, jusqu’à voir ce qu’il a écrit et les marques de DENIS. Une lecture qui diverge encore laisse l’action *non confirmée*, jamais « en vigueur ».
* **Limitation de débit.** EC2 répond `RequestLimitExceeded` (HTTP 503) ou `Throttling` quand un compte demande trop vite. DENIS attend avec un recul de 0,5, 1 et 2 secondes et répète la requête, au plus trois fois. Une requête encore refusée n’a rien changé.
* **Pas de comparaison-échange.** `ModifyNetworkInterfaceAttribute` remplace la liste des groupes sans révision. Une modification qu’un administrateur fait entre la lecture et l’écriture de DENIS est écrasée ; DENIS vérifie juste avant la première écriture que les interfaces ont toujours ce qu’il a lu, et refuse sinon.
* **Région.** Un connecteur fonctionne dans une seule région. Une instance d’une autre région n’est pas trouvée.

## Ce qui est vérifié

**Dans un compte AWS de laboratoire (eu-central-1), le 3 novembre 2026 :** le blocage d’hôte par le groupe d’isolement et la quarantaine par adresse IP privée, les quatre étiquettes, la levée à l’expiration, le refus pour une adresse qu’aucune instance n’a, le refus pour les identifiants d’instance protégés et les réseaux protégés, et (voir *Les connexions déjà ouvertes* ci-dessus) le fait qu’une connexion en cours survit à l’échange alors qu’une nouvelle est refusée. Non essayé à cet endroit : IPv6, une instance avec plusieurs interfaces réseau, une instance derrière un équilibreur de charge, une seconde région, la limitation de débit.

**Contre le faux EC2 de `src/nac_aws/tests.rs` :** l’échange de chaque interface avec ses marques, la restauration exacte de ce qui était là (vos propres étiquettes conservées), le blocage d’hôte avec son groupe d’isolement, la recherche de l’instance par adresse (aucune, deux, une liste en pages), la liste des protégés sur l’identifiant et sur chaque adresse de l’instance, un échange déjà en place, une écriture refusée, une étiquette refusée (l’échange est repris), une réponse perdue, la seconde interface refusée (l’action reste partiellement appliquée jusqu’à la levée), la limitation de débit (bornée), une lecture en retard (bornée), une restauration qui laisse tranquille une interface modifiée, des groupes précédents trop longs pour une étiquette, les anciennes routes (mêmes appels, même effet, lignes des versions antérieures), les orphelins trouvés par la marque et remis seulement quand ils la portent, les refus de l’essai à blanc (un ancien groupe que DENIS ne peut pas rendre, un groupe d’échange qu’il ne peut pas donner), un groupe ajouté à la main pendant le blocage (la levée le dit et ne change rien, le balayage le remarque une fois et garde l’action), et l’expiration.

Comportements qui n’ont pas été essayés dans le compte de laboratoire et restent des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* Le filtre IPv6 `ipv6-addresses.ipv6-address` de `DescribeNetworkInterfaces` et le filtre `tag:<key>` que DENIS utilise pour trouver un orphelin par sa marque.
* Le fait qu’un appel limité reçoive le code d’erreur `RequestLimitExceeded` ou `Throttling`.
* Les ARN de ressources IAM de la stratégie ci-dessus, hors `security-group/*`.

## Limites

* Les groupes de sécurité sont **à état** (stateful) : une connexion déjà suivie peut continuer jusqu’à devenir inactive, et DENIS ne peut pas y mettre fin.
* Une instance qui a plus d’interfaces que ce que la région renvoie en une seule liste est lue en pages, jusqu’à 20.
* Une instance avec un groupe de sécurité par interface garde un groupe par interface après l’échange (le groupe échangé, sur chaque interface).
* Les instances derrière un équilibreur de charge ou une passerelle NAT sont trouvées par leur propre adresse privée, et non par l’adresse que voit un client.

## Identifiants

Un identifiant de clé d’accès IAM à longue durée de vie (configuration en clair) et la clé d’accès secrète (`nac.aws.secret_access_key`), signés avec AWS Signature Version 4. Un rôle assumé a été envisagé puis rejeté : il ne fait que déplacer le secret à longue durée de vie d’un cran. Le secret n’est jamais écrit dans le registre, le journal d’audit ou une notification.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner et rien ne change pour elles : le même échange de chaque interface par identifiant d’instance, les mêmes appels (pas d’étiquettes, pas de recherche par adresse), la même restauration des groupes d’origine de chaque interface. Une différence dans l’enregistrement : les groupes d’origine d’une interface sont désormais écrits dans les données d’annulation de l’enregistrement, avant la première modification, et non plus dans sa cible ; un enregistrement fait par une version antérieure les garde dans sa cible et est toujours levé. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Les enregistrements des nouvelles actions sont levés par la liste des actions.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Identifiant du groupe de sécurité d’isolement (facultatif)** : le groupe de sécurité que vous avez créé pour le blocage d’hôte : aucune règle, entrante ou sortante (retirez aussi la règle sortante par défaut qui autorise tout), une instance dont les interfaces ne portent que ce groupe ne peut donc ni envoyer ni recevoir de nouvelles connexions. DENIS ne fait qu’échanger les groupes des interfaces et remettre les anciens, et n’y crée ni ne modifie jamais de règle. Laissez vide pour désactiver le blocage d’hôte.

## 4.5.0 : vérifications et levées

* **La région et la clé d’accès sont enregistrées** dans l’enregistrement de l’action (`region`, `access_key_id`). Sa levée et sa
  relecture signent pour la région dans laquelle l’action a été faite, même après un changement de la région du connecteur. Les interfaces sont
  demandées par identifiant : EC2 dit alors si l’une d’elles n’existe pas. Tant que le connecteur utilise la clé d’accès avec laquelle l’action a
  été faite, une interface qui n’existe pas a disparu (une instance supprimée), comme avant ; avec une autre clé (peut-être
  un autre compte), DENIS ne peut pas le dire, la vérification reste donc *Inconnu* et la levée est refusée avec une phrase qui
  dit pourquoi (« remettez l’ancienne clé d’accès, ou vérifiez l’interface et résolvez l’action à la main »). Une action faite
  avant la 4.5.0 utilise la région et la clé d’aujourd’hui, comme avant.
* **L’état en vigueur concerne les groupes.** Une interface qui ne porte toujours que le groupe de DENIS est isolée, que les étiquettes de DENIS
  y soient encore ou non : des étiquettes retirées par un script de nettoyage gardent l’action active avec un avis (« les étiquettes de DENIS ont été
  retirées ... le blocage est toujours en vigueur »), et la levée remet les anciens groupes tels qu’enregistrés. Certaines interfaces
  ayant retrouvé leurs groupes alors que d’autres portent encore le groupe de DENIS, et une interface attachée à l’instance après le
  blocage sans le groupe de DENIS, gardent aussi l’action active avec un avis. C’est seulement quand plus aucune interface enregistrée ne porte le
  groupe que l’action est enregistrée comme retirée ailleurs.
* **Une annulation juste après une étape refusée** (une étiquette refusée, une seconde interface refusée) lit jusqu’à voir le propre
  échange de DENIS et remet les anciens groupes même quand la réponse d’EC2 est encore en retard.
* **L’ancienne route refuse** une instance dont l’une des interfaces porte le groupe de quarantaine ou d’isolement, ou une étiquette DENIS
  d’une autre action : sa levée remettrait sinon le groupe de cette action.

## 4.6.2 : seul le « not found » d’EC2 prouve qu’une interface a disparu

Documenté à partir du code. Une réponse réussie qui ne liste pas une interface enregistrée (une réponse vide ou tronquée, une autre
forme) est « impossible à dire » ; seul `InvalidNetworkInterfaceID.NotFound` d’EC2, demandé là où l’action a été faite, prouve qu’elle a disparu. Une
réponse sans l’ensemble d’interfaces est une erreur, jamais une liste vide. L’action enregistre aussi le point de terminaison par lequel elle a été faite ;
quand le connecteur en utilise un autre, « not found » est aussi « impossible à dire ».

## 4.10.1 : erreurs de passerelle et levées

Documenté d’après le code.

* Une erreur sans code d’erreur EC2 (un `502` ou `504` d’une passerelle) laisse ouverte l’issue d’une modification :
  l’action n’est pas confirmée et peut être levée. Avant, elle était enregistrée comme refusée.
* Une levée essaie chaque interface de l’instance. Une interface qui ne peut pas être remise (son groupe de sécurité
  antérieur a été supprimé, la clé ne peut pas retirer d’étiquettes) garde l’action ouverte et est nommée ; les autres
  sont remises.

<!-- source-sha256: 2be8184a0450821c892b0a3eace237a37cbd423371ab55a564a77f85692d0f4d -->
