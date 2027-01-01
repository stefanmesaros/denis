# Autopilot (expérimental)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/autopilot.md) fait foi.*

<!-- autopilot-experimental -->
**Autopilot est expérimental.** Il peut manquer de vraies menaces et il peut vous interrompre pour des choses qui
s’avèrent inoffensives. Il ne remplace pas un professionnel de la sécurité. Quand un modèle d’IA est utilisé, ses
explications et suggestions peuvent être fausses. Par défaut, Autopilot ne bloque aucun appareil et ne modifie pas votre réseau de
lui-même : tout ce qui changerait quelque chose attend votre approbation, et un blocage exige votre
mot de passe ou votre clé d’accès dans la console. La seule exception est une option distincte, désactivée par défaut, que
vous devez activer vous-même et qui est hautement expérimentale : [Autopilot peut bloquer](#autopilot-peut-bloquer-expérimental). Autopilot ne peut classer lui-même des alertes de faible importance que si
vous l’y autorisez, et vous pouvez voir et annuler chacune d’elles. Avant de laisser Autopilot agir, examinez son rapport
d’observation sur ce qu’il aurait fait.
<!-- /autopilot-experimental -->

Autopilot lit les alertes que DENIS lève, les trie entre les quelques-unes qui ont besoin de vous maintenant et les nombreuses qui
peuvent attendre, explique chacune en langage simple et vous pose une question précise à la fois avant
de changer quoi que ce soit. Vous pouvez répondre depuis la console ou, une fois un téléphone appairé, depuis le téléphone.

C’est une couche au-dessus du flux d’alertes discret ([Règles de détection](detection-rules.md) et
[Alertes](alerting.md) décrivent ce que DENIS garde déjà discret, et pourquoi). Le flux discret fait l’essentiel
de la réduction du bruit à lui seul. Ce qu’Autopilot ajoute, c’est que les quelques éléments restants arrivent expliqués, avec
une réponse proposée, et que les questions de routine (« ce nouveau téléphone est-il à vous ? », « ce fournisseur est-il normal
pour cette caméra ? ») n’exigent plus la console.

## Ce qu’il n’est pas

* Ce n’est **pas un pare-feu, un antivirus ni une garantie**. DENIS voit le trafic qui atteint son
  interface et les appareils qui rejoignent le réseau ; il ne voit pas ce qui s’exécute sur un appareil.
* Il **ne bloque rien par défaut**. Les propositions d’Autopilot ne contiennent aucune action de blocage. Quand une politique que vous avez demandé
  à DENIS de surveiller est enfreinte à répétition, DENIS peut suggérer un blocage (voir
  [Zones et politiques](segmentation.md)) ; Autopilot ne fait que transmettre cette suggestion et renvoie à la
  fenêtre d’examen de blocage de la console elle-même, où un blocage exige votre mot de passe ou votre clé d’accès. Aucune IA n’intervient
  d’aucune façon dans une suggestion de blocage. Il existe une exception distincte, désactivée par défaut, que vous devez mériter et
  activer vous-même : [Autopilot peut bloquer (Expérimental)](#autopilot-peut-bloquer-expérimental).
* Il n’est **pas centré sur l’IA**. Tout fonctionne sans modèle d’IA, sur les règles propres à DENIS. Un modèle d’IA, si
  vous en choisissez un, n’aide qu’au classement, à la formulation et au choix parmi les options que DENIS a construites lui-même.
* Il **ne rend pas le réseau « sûr »** et ne vous dit pas que tout va bien. Un téléphone silencieux
  signifie que rien n’avait besoin de vous, pas que rien ne s’est passé.

## Les trois modes

Vous choisissez le mode dans **Réglages → Autopilot** (onglet *Mode* ; les autres onglets sont *Rapport d’observation*, *Approbation par téléphone* et *Modèle*). Chaque commande de cette page s’explique elle-même.

| Mode | Ce qu’il fait | Ce qu’il ne fait pas |
|---|---|---|
| **Désactivé** (la valeur par défaut de toute installation) | Rien. | Ne décide rien, ne propose rien, n’envoie rien. |
| **Observation** | Observe et enregistre ce qu’il *aurait* fait : pour quelles alertes il vous aurait interrompu, lesquelles il aurait mises dans le résumé, ce qu’il aurait proposé. Vous montre un rapport. | Ne change rien, ne classe rien, n’envoie aucun message, et une proposition d’observation ne peut pas être appliquée. |
| **Actif** | Agit dans les classes d’actions autorisées, ci-dessous. | Ne bloque jamais, sauf si vous avez aussi activé [Autopilot peut bloquer](#autopilot-peut-bloquer-expérimental). Chaque action a une entrée d’audit et peut être annulée, sauf si elle n’a fait que confirmer un fait (le tableau ci-dessous). |

Activer Autopilot commence toujours en mode observation. Pour passer de l’observation à l’actif, il faut tout ceci :

* au moins **7 jours** en observation pendant lesquels DENIS a réellement surveillé (une pause et un service arrêté ne comptent pas ; 14 sont suggérés pour une entreprise ; le minimum peut être relevé, pas abaissé),
* avoir **ouvert le rapport d’observation** pendant cette période d’observation (cela compte, comme son chiffre de concordance pour
  le classement automatique, seulement quand il est ouvert par un administrateur qui peut décider pour toute l’installation : pas par un jeton
  API, une connexion MSP ou un compte limité à certains sites),
* une **confirmation de l’avertissement** à jour (elle est redemandée quand son texte change : le texte a changé en 4.1.0, une confirmation donnée auparavant doit donc être redonnée),
* votre mot de passe (ou une clé d’accès).

Si l’avertissement change alors qu’Autopilot est actif (ou qu’une base de données restaurée contient une confirmation plus ancienne), Autopilot
ne fait qu’observer, comme en mode observation, jusqu’à ce qu’il soit de nouveau confirmé : il ne classe rien, n’envoie aucune question et ne bloque jamais.
Le tableau de bord le dit.

Passer à Désactivé est toujours à un clic, depuis n’importe quel mode. Une **pause** (de 1 à 72 heures, depuis la console ou
depuis n’importe quel message d’Autopilot) agit comme Désactivé pendant cette durée puis prend fin ; reprendre plus tôt se fait uniquement depuis la console.

## La semaine d’observation

Laissez-le en observation au moins une semaine. Le rapport d’observation compare ce qu’Autopilot aurait fait avec
ce que vous avez réellement fait :

* les interruptions qu’il aurait faites chaque jour, chacune avec « vous avez regardé ceci N heures plus tard »,
* combien des alertes qu’il aurait classées vous avez acquittées vous-même comme comportement attendu ou faux
  positif (la **concordance**), et les alertes sur lesquelles vous avez agi qu’il aurait classées ou laissées pour le
  rapport hebdomadaire (les **manques** ; chacun est listé),
* les questions qu’il aurait posées et si vous avez ensuite fait la même chose à la main,
* ce que l’IA a coûté, et à quelle fréquence ses réponses ont été rejetées.

Le classement automatique (ci-dessous) ne peut pas être activé tant que la concordance n’est pas de **95 %** ou mieux
sur au moins 10 alertes que vous avez fermées vous-même, dans le rapport de toute la période d’observation (pas d’une
fenêtre plus courte que vous auriez choisie). Quand un rapport ultérieur montre moins, le classement automatique ne
classe rien jusqu’à ce que le seuil soit de nouveau atteint.

## Ce qu’il décide : quatre catégories

Chaque alerte, ou groupe d’alertes liées sur un appareil, va dans l’une de celles-ci :

1. **Prévenir tout de suite** : un message sur votre téléphone, en une minute environ.
2. **Résumé quotidien** : un message par jour à l’heure de votre résumé (08 h 00 par défaut). Il couvre le temps écoulé depuis le résumé précédent (au moins 24 heures, au plus 7 jours), un résumé tardif ou manqué n’omet donc rien. Un résumé qu’aucun canal n’a pris est renvoyé dans les 24 heures suivantes, après cinq minutes puis moins souvent.
3. **Rapport hebdomadaire** : une section du rapport hebdomadaire.
4. **Classée** : acquittée avec un motif, visible et annulable (seulement avec le classement automatique activé, voir ci-dessous).

DENIS calcule, sans aucune IA, un **plancher** (la catégorie la plus discrète permise) et un **plafond** pour chaque
groupe, et une valeur par défaut. Ceux-ci interrompent toujours, quoi que disent l’heure ou l’IA :

* les alertes d’une sorte qui n’est jamais traitée comme de routine (correspondances avec des listes de menaces, annonces DHCP ou de routeur
  pirates, un résolveur modifié, une dispersion vers de nombreux hôtes, des balayages, des commandes et écritures industrielles,
  des violations de segmentation, un conflit sur l’adresse de la passerelle, etc. ; la liste est celle du flux discret lui-même),
* un score très élevé (90 ou plus), un incident qui demande une attention maintenant, une suggestion de blocage ouverte,
* un nouvel appareil avec une adresse de fabricant une fois que le site a dépassé son premier jour,
* tout nouveau fournisseur pour un appareil que vous avez marqué comme sensible.

Un modèle d’IA peut déplacer les autres alertes entre le plancher et le plafond, jamais sous le plancher et jamais
au-dessus du plafond, et ses relèvements sont limités par jour. Les **heures calmes** (de 22 h 00 à 07 h 00 par défaut)
retiennent tout sauf ce qui doit interrompre.

## Ce qu’il peut faire : les classes d’actions

Autopilot ne propose jamais que des actions d’une liste fermée, construite par DENIS à partir des faits qu’il détient.
Chacune a une classe qui fixe le niveau de preuve qu’elle attend de vous. Dans cette version, Autopilot propose :
confirmer un appareil, autoriser un fournisseur pour un appareil, classer les alertes faibles, acquitter un groupe
comme attendu, et un lien vers une suggestion de blocage.

| Classe | Quoi | Qui décide | Depuis un téléphone | Annulation |
|---|---|---|---|---|
| 1 Classer | acquitter les alertes `low` que vous avez déjà qualifiées d’attendues, sur des sortes d’appareils routinières | Autopilot, **seulement si** le classement automatique est activé et le seuil de concordance atteint | sans objet | 30 jours, listé dans le résumé |
| 2 Confirmer des faits | « Cet appareil est-il à vous ? » | vous | un geste | modifier l’appareil |
| 3b Accepter comme normal | autoriser un fournisseur pour un appareil ;
acquitter un groupe comme attendu | vous | un geste **et** votre mot de passe ou votre clé d’accès sur le téléphone | 30 jours ; l’exception elle-même dure 180 jours, puis la question vous est reposée |
| 4 Appliquer | **rien** : Autopilot ne fait que renvoyer à la fenêtre d’examen de blocage de la console (sauf si l’option distincte et désactivée par défaut [Autopilot peut bloquer](#autopilot-peut-bloquer-expérimental) est activée) | un administrateur dans la console | lien seulement, pas de bouton d’approbation | le déblocage propre à la fenêtre d’examen de blocage |

Une **liste de refus** est vérifiée quand une option est construite et de nouveau quand elle est appliquée. Entre autres,
Autopilot ne rend jamais discret, ne classe ni n’autorise : une sorte qui n’est jamais de routine, une alerte qui a atteint une échappatoire
(un port risqué, un premier gros transfert vers un nouveau fournisseur, une correspondance avec une liste de menaces), une alerte qui
appartient à un incident qui demande une attention, la passerelle, l’hôte DENIS ou un appareil industriel ; ne
classe jamais rien au-dessus de `low` ; ne travaille jamais sur plus d’un appareil à la fois ; ne crée jamais d’exception
qui supprime des alertes ; ne désactive jamais une règle, ne met jamais un poids à zéro, n’abaisse jamais le score d’une règle et ne relève jamais un score minimum ; et n’entreprend aucune
action sur un appareil dont le nom ressemble à une instruction à un système d’IA (sauf le confirmer).

Avant qu’une action approuvée soit appliquée, Autopilot vérifie de nouveau que les alertes existent toujours et sont encore
ouvertes, que rien de plus grave ne les a rejointes, que l’appareil existe toujours et que l’action est
celle sur laquelle on vous a interrogé. Si quelque chose a changé, rien n’est appliqué et on vous demande de regarder à nouveau.

### Exceptions discrètes (« accepté comme normal »)

Quand vous acceptez quelque chose comme normal pour un appareil, DENIS ne **supprime pas** les alertes. Il les enregistre
comme entrées discrètes (`info`, avec le motif « you accepted this as normal » (vous l’avez accepté comme normal)) et les liste dans le
résumé quotidien, rien ne disparaît donc et une annulation a un sens. Cela ne s’applique jamais à une sorte qui n’est jamais
de routine. La règle dure 180 jours, puis la question vous est reposée. La page **Règles** liste chacune avec
sa date d’expiration et l’approbation d’où elle vient, et permet à un administrateur d’en retirer une à tout moment ; le
retrait est audité.

## Utiliser un modèle d’IA (facultatif)

Autopilot utilise le fournisseur d’IA que vous avez déjà configuré sous **Réglages → Fonctions d’IA** (un fournisseur cloud avec votre
propre clé, ou un modèle local comme Ollama). Il a son **propre interrupteur**, distinct des boutons
sur les alertes, et il ne fait rien tant que l’interrupteur d’IA et celui d’Autopilot ne sont pas tous deux activés. Sans fournisseur,
Autopilot travaille sur les seules règles, et c’est un mode pris en charge, pas un état d’erreur.

Ce que fait le modèle : il classe et formule les alertes qui ne doivent pas obligatoirement interrompre, fusionne les groupes sur un
appareil ou un incident, explique, choisit **au plus une** des options que DENIS a proposées (par son numéro) et peut
écrire une courte phrase pour le résumé. Ce qu’il ne peut pas faire : nommer une action, sortir des limites
que DENIS a fixées, toucher à une suggestion de blocage ou changer quoi que ce soit. Sa réponse doit respecter un format fixe ; une seule
valeur inventée (une alerte inconnue, une catégorie hors de la plage permise, une option que personne n’a proposée, un
lien, une adresse que DENIS ne lui a pas donnée, une affirmation que quelque chose a été bloqué) fait rejeter la réponse
entière, et DENIS décide selon ses propres règles. Après cinq réponses rejetées en une journée, le fournisseur est laissé
tranquille jusqu’au lendemain, et un fournisseur en échec est réessayé après 1, 5, 15 puis 60 minutes.

### Ce qui quitte votre réseau

Un **modèle local** voit ce dont il a besoin, sur votre propre machine. Un **modèle cloud** est **désactivé par défaut** ; quand
vous l’activez, vous choisissez, par sorte de données, ce qui peut partir :

| Données | Défaut cloud | Envoyé sous la forme |
|---|---|---|
| rôle de l’appareil, profil de discrétion, indicateur sensible | activé | `camera`, `iot_cloud` ... |
| faits sur les alertes (sorte, gravité, score, nombres, anciennetés, codes de motif, octets) | activé | nombres et codes |
| identité du fournisseur (numéro d’AS et organisation) | activé | le numéro d’AS et son nom |
| **noms d’appareils** | **désactivé** | quand il est désactivé, un numéro : « device D3 » |
| **noms réseau** (noms d’hôtes, noms DNS) | **désactivé** | non envoyé |
| **domaines des fournisseurs** | **désactivé** | non envoyé |
| **adresses publiques** | **désactivé** | non envoyé (un AS et un pays à la place) |
| adresses MAC, adresses privées, paquets, identifiants de connexion, notes, noms d’utilisateur | **jamais** | jamais |

Les noms envoyés sont remplacés par de courtes références (`D3`, `S1`) et DENIS ne remet les vrais noms
que sur votre propre écran, après avoir vérifié la réponse. **Réglages → Autopilot** montre exactement ce qu’un appel
contiendrait et l’entrée réelle du dernier appel (conservée 7 jours).

Un appareil de votre réseau peut choisir son propre nom, les noms sont donc traités comme du texte hostile : ils sont
nettoyés (caractères de contrôle, bidirectionnels et de largeur nulle retirés, seuls les caractères ordinaires conservés,
raccourcis), gardés dans un champ séparé et jamais intégrés à une instruction, et un nom qui ressemble à une
instruction à une IA (« ignore previous instructions... ») n’est pas envoyé du tout, ses alertes sont décidées sur les
seules règles, et le résumé indique que cet appareil annonce un tel nom. Le modèle ne peut rien faire de ce qu’un
nom pourrait demander, parce que tout ce qu’il renvoie est vérifié par rapport à des limites qu’il ne contrôle pas.

Budgets par jour (réglables) : 30 appels et 150 000 jetons. Au-delà du budget, Autopilot continue sur les règles
et le dit dans le résumé.

## Répondre depuis un téléphone

Une proposition est envoyée avec un **jeton d’approbation à usage unique** : un par question et par réponse (approuver,
refuser, reporter, en savoir plus, pause), valable 12 heures (pas plus longtemps que la question elle-même), lié à
exactement cette action, un jeton d’approbation ne peut donc pas refuser et un jeton ne peut pas être réutilisé pour une autre
action. Ouvrir le lien ne fait que montrer la question : **un lien n’agit jamais** (un analyseur de liens ou un aperçu
ne peut rien approuver) ; la réponse est une requête distincte. Si la question a changé après la création du jeton,
le jeton ne fonctionne plus. Révoquer un téléphone invalide tous les jetons en circulation et révoque aussi
l’abonnement push de chaque application web installée (réappairez l’application web en vous réabonnant).

Une question et ses jetons vont aux canaux appairés et seulement à l’application web installée de
l’administrateur auquel les téléphones sont liés (celui qui a appairé en dernier). Un geste sur un téléphone est traité comme une réponse de cet
administrateur, il ne fonctionne donc que tant que ce compte est un administrateur activé sans limite de site ;
sinon chaque geste est refusé et rien n’est consommé. Les messages sans jetons (le résumé, une
interruption) continuent d’aller à toutes les applications web installées.

* Classe 2 : le jeton seul (un geste).
* Classe 3b : le jeton **et** votre mot de passe ou votre clé d’accès sur le téléphone.
* Classe 4 : jamais depuis un téléphone.

Les téléphones sont appairés avec un code à usage unique depuis la console. Révoquer les téléphones d’un compte lui
retire aussi le droit d’approuver depuis un téléphone ; en appairer un de nouveau le lui rend (4.10.1). Voies
possibles : ntfy (fonctionne derrière un NAT, sans port ouvert nécessaire), l’application web installée avec Web Push,
et un bot Telegram. Les messages ntfy avec actions n’ont des boutons que sur un sujet à accès contrôlé et avec un **jeton de réponse** à eux (4.10.1) : un second jeton d’accès, créé sur votre serveur ntfy, qui ne peut qu’écrire dans le sujet de réponse (*Appairer un téléphone*, *Saisir un jeton de réponse*). Quiconque peut lire un message peut lire le jeton dans ses boutons, DENIS n’y met donc jamais le jeton propre du canal. Sans jeton de réponse, un message ne porte que le lien Détails ; un appairage fait avant la 4.10.1 n’en a pas tant que vous ne l’avez pas saisi.

Quand un compte est désactivé ou supprimé, ou perd le rôle d’administrateur, les appairages ntfy et Telegram qu’il a
faits sont supprimés avec ses abonnements d’application web (4.10.1). Un appairage fait avant la 4.10.1 ne dit pas qui
l’a fait et est alors supprimé lui aussi : appairez à nouveau.

Les messages sont envoyés aux sujets ntfy, abonnements Web Push et discussions Telegram appairés, et à chaque canal
dont la politique est *autopilot*. Quand l’un de ces canaux n’a rien livré depuis une heure, une interruption va aussi
aux autres canaux qui prennent les alertes importantes ou Autopilot, un canal en panne ne signifie donc jamais le
silence. Le bot Telegram n’écrit qu’en anglais. La livraison est testée avec des simulations locales de ntfy, Web Push
et de l’API de bot Telegram ; les allers-retours avec de vrais téléphones ne sont pas encore vérifiés (voir
ci-dessous).

## Les questions dans le temps

* Une proposition appartient au mode dans lequel elle a été faite. Quand le mode change (observation vers actif ou retour), les
  propositions en attente de l’autre sorte sont marquées *superseded* (remplacées) et la question est reposée dans le
  mode en vigueur ; en mode observation, rien ne peut être approuvé.
* Quand un groupe reçoit de nouvelles alertes, une nouvelle question sur les mêmes alertes remplace l’ancienne (l’ancienne
  est *superseded*), une seule attend donc.
* Quand des alertes ne font que quitter un groupe (vous en acquittez une, une devient plus ancienne que la période
  qu’Autopilot regarde, la fenêtre d’un incident se termine), ce qui reste a déjà été dit : il n’y a pas de second
  message, et une question encore en attente reste telle qu’elle a été posée (4.10.1). Une nouvelle alerte, une
  priorité plus élevée ou un changement de l’incident est un nouveau message.
* Une suggestion de blocage qui continue de correspondre est une seule décision et un seul message, pas un par observation.
* Une proposition approuvée dont l’application a été arrêtée à mi-chemin (un redémarrage, un bail perdu) est marquée *failed*
  (échouée) avec la note « stopped while being applied: check » (arrêtée pendant l’application : vérifiez) après 10 minutes ; quand ce qu’elle a fait peut être
  repris (alertes acquittées, exception discrète, profil, modification de règle), elle garde son **Annuler** pendant les
  30 jours habituels.
* L’annulation d’une modification de règle qui a défini une valeur non définie auparavant n’est pas proposée (modifiez plutôt la règle) :
  elle n’est jamais à moitié annulée. L’annulation d’un fournisseur autorisé le laisse autorisé quand une personne l’a autorisé
  depuis, ou quand DENIS l’a appris depuis par le trafic propre de l’appareil.
* Une interruption qui n’a pas pu être remise aux canaux (par exemple parce que DENIS a redémarré à ce
  moment-là) est envoyée une fois par la tâche d’entretien en quelques minutes.
* La limite de classement automatique compte les alertes qu’Autopilot a réellement classées aujourd’hui.

## Interrupteur d’urgence, pause et limites

* **Désactivé** arrête la boucle. Les jetons en attente sont refusés (sauf refuser et pause), et la console
  indique qu’Autopilot est désactivé.
* **Mettre en pause** et **Reprendre** comme ci-dessus. Chaque pause est annoncée dans le journal d’audit.
* Limites par jour (réglables dans des bornes) : 10 interruptions (les suivantes sont regroupées en un message « plusieurs choses
  ont besoin de vous » par heure ; les alertes qui doivent interrompre ne sont jamais retenues), 3 interruptions ajoutées par
  l’IA, 5 questions envoyées (les autres attendent dans la console), 200 alertes classées automatiquement ; 10 réponses de classe 3b depuis le
  téléphone par semaine. Une question que vous avez refusée ou laissée expirer n’est pas reposée pendant 7 jours sauf si elle change.

## Confidentialité et protection des données

Autopilot enregistre ses décisions (quelles alertes, quelle catégorie, pourquoi et qui a répondu) dans la base de données propre de
DENIS, avec la même durée de conservation que les alertes. Les noms d’appareils, les adresses et les habitudes de comportement sont
des données personnelles. Pour un foyer, l’exemption domestique s’applique normalement. Une entreprise ou un fournisseur de
services gérés est le responsable du traitement des données des appareils de son personnel et de ses invités : envoyer des noms ou des adresses
à un modèle cloud fait de ce fournisseur un sous-traitant, ce qui exige un accord de traitement des données, une base de
transfert pour les fournisseurs hors de l’UE et un registre du traitement. La part de DENIS est de faire des données minimales la
valeur par défaut, de montrer exactement ce qui est envoyé et de faire d’un modèle local un choix de premier plan. Surveiller
les appareils des employés peut exiger l’accord du comité d’entreprise dans certains pays. Vérifiez votre propre situation ;
cette page n’est pas un avis juridique, et DENIS ne contrôle pas la conservation propre à un fournisseur.

## Autopilot peut bloquer (Expérimental)

**Hautement expérimental. Désactivé par défaut. Il peut se tromper, et un blocage erroné peut couper un appareil dont votre entreprise a besoin.**
C’est une option distincte de tout ce qui précède, elle ne fait partie d’aucun mode, et elle ne peut être activée que dans
*Réglages → Politique de réponse → Automatisation*, sous « Laisser Autopilot bloquer ». Lisez aussi la [page sur l’application des mesures](enforcement.md#automatisation) :
il s’agit du niveau (c) de l’automatisation.

**Ce qu’elle fait.** Quand une *règle ou un détecteur* signale un constat de gravité `high` portant sur exactement un appareil ordinaire, et que
les règles propres d’Autopilot le placent dans « Prévenir tout de suite », Autopilot peut demander à DENIS de **mettre en quarantaine** cet appareil (par défaut) ou
de le bloquer, pour une durée limitée. L’action passe par le même chemin qu’un blocage que vous lancez vous-même : le même plan, les
mêmes vérifications, l’interrupteur d’urgence, la limite horaire, le registre et le journal d’audit.

**Ce qu’elle ne fait jamais.**

* Elle n’agit jamais sur l’opinion du modèle : le déclencheur est la gravité d’une règle ou d’un détecteur, et le
  modèle d’IA n’est pas interrogé sur une alerte qui doit prévenir tout de suite ; sa réponse ne peut donc ni lancer
  ni arrêter un blocage automatique.
* Elle n’agit jamais sur des appareils OT, l’infrastructure réseau ou les serveurs, la passerelle, DENIS lui-même, un appareil que vous avez marqué comme
  sensible, ni sur quoi que ce soit que les garde-fous refusent (liaisons montantes, adresses protégées, l’adresse depuis laquelle vous êtes connecté).
* La suggestion de blocage d’une règle n’est pas suivie au-delà de ce que la règle ferait d’elle-même (4.6.1) : sa réponse est réglée sur
  réagir automatiquement et est en vigueur, ce n’est pas une règle industrielle (OT), elle n’a pas été modifiée au cours des dernières 24 heures, une règle IT
  a correspondu deux fois à au moins 10 minutes d’intervalle, et la suggestion est toujours ouverte et n’a pas été reportée par « Pas maintenant ». Une règle réglée pour
  attendre une personne garde une personne dans la boucle.
* Un appareil par action. Elle ne bloque jamais un flux, ne désactive jamais un port et ne met jamais fin à des sessions.
* Elle ne peut pas nommer un appareil, un connecteur, une adresse, une heure ou un réglage. La réponse du modèle est un formulaire fermé : un
  identifiant de suggestion et, au plus, une action que vous avez déjà autorisée. Tout ce qu’elle contient d’autre est refusé et écrit dans le journal d’audit.
  DENIS calcule lui-même quoi faire, sur quel appareil, par lequel des connecteurs que vous avez choisis et pour combien de temps.
* Elle ne bloque jamais tant qu’Autopilot est en mode observation, en pause ou désactivé. Après qu’Autopilot a été désactivé ou mis en mode observation
  puis remis en actif, elle ne bloque plus tant que quelqu’un n’a pas réactivé « Laisser Autopilot bloquer » (phrase et
  mot de passe) ; une pause ne l’exige pas. La boîte d’automatisation dit pourquoi elle ne bloque pas.
* Elle n’agit que sur un constat vu au cours des **15 dernières minutes** : une alerte plus ancienne décidée tardivement (après une pause, un
  redémarrage ou un changement de mode) est laissée à une personne.
* Chaque blocage se termine de lui-même après au plus **24 heures** (1 heure par défaut). Il n’est jamais permanent.
* Au plus **2 blocages par heure**, 6 par jour, et un par appareil tous les 3 jours. Ils comptent aussi dans la limite horaire de
  toute l’application des mesures et dans la limite de l’application automatique par des règles. Un plan avec un avertissement quelconque n’est pas exécuté.

**Ce qu’il vous faut avant de pouvoir l’activer.** Tout ceci, à chaque fois, et le serveur revérifie chaque point au moment de
chaque blocage :

1. L’application automatique par des règles est activée (niveau (b)). La désactiver désactive ceci au même instant.
2. Autopilot est activé et **actif** (pas seulement en observation) et a effectué sa période d’observation.
3. **Au moins 7 jours** d’enregistrements « aurait bloqué ». Chaque fois qu’Autopilot aurait bloqué quelque chose, en mode observation
   ou quand cette option est désactivée, il écrit un enregistrement et rien d’autre (un par appareil et par jour). Pour les recueillir, il vous faut
   un connecteur configuré et les deux interrupteurs de laboratoire activés pendant qu’Autopilot est en mode observation.
4. **Au moins 10** de ces enregistrements **jugés par une personne**. Depuis la 4.1.2, seule une réponse explicite compte comme un accord : sous
   le rapport d’observation, *L’auriez-vous bloqué ?* liste les enregistrements, et **Oui, bloquer** vaut accord (`POST
   /api/autopilot/would-enforce/{id}/judgement`, un administrateur dans la console, audité ; une réponse ultérieure remplace la
   précédente). **Non, ne pas bloquer**, acquitter l’une de ses alertes comme *faux positif* ou *comportement attendu*, ou
   annuler un blocage d’Autopilot comptent comme un désaccord, et un désaccord l’emporte sur un « oui ». Fermer des alertes comme *résolues*
   (une par une, en masse ou avec leur incident) et bloquer l’appareil à la main relèvent de l’entretien et ne comptent ni dans un sens ni dans l’autre.
   Une alerte qu’Autopilot a fermée lui-même ne dit rien.
5. **Au moins 95 %** des enregistrements jugés concordent. Les chiffres sont sur la ligne d’état de l’écran Autopilot et dans
   la boîte d’automatisation.
6. Votre compte détient l’autorisation de bloquer et de mettre en quarantaine, les deux interrupteurs de laboratoire et l’interrupteur d’urgence sont activés, et vous
   saisissez la phrase **LET AUTOPILOT BLOCK** et votre mot de passe. Les jetons API, `--insecure-no-auth` et les comptes limités à certains
   sites ne peuvent pas l’activer.

**Elle se désactive d’elle-même** (elle reste désactivée jusqu’à ce qu’une personne la réactive) quand l’administrateur qui l’a autorisée est
parti, désactivé, limité ou perd une autorisation. Une lecture de base de données qui échoue pendant cette vérification n’est pas une autorisation
perdue : rien n’est fait à ce moment-là, rien n’est désactivé, et la vérification suivante décide. Elle cesse d’agir, sans se désactiver, quand la concordance retombe sous 95 %,
quand Autopilot quitte le mode actif, ou quand un interrupteur de laboratoire ou l’interrupteur d’urgence est désactivé.

**Chaque blocage est annoncé** sur tous les canaux de notification avec un lien **Annuler**. Le lien ne fait qu’ouvrir la console ; le bouton Annuler
qui s’y trouve lève le blocage en votre nom. Le journal d’audit contient `nac.automation.autopilot.run` pour chaque blocage (la décision, la
règle ou l’alerte derrière, l’identifiant de la suggestion et les chiffres de concordance) et `nac.automation.autopilot.refused` pour chaque
refus, y compris chaque suggestion refusée.

## Ce qu’Autopilot ne peut pas faire

* Voir le trafic qui ne traverse pas l’interface de DENIS, le DNS chiffré, le contenu du trafic chiffré, ni
  quoi que ce soit sur un appareil lui-même.
* Arrêter une attaque avec certitude. Il vous prévient, peut suggérer un blocage, et seulement si vous activez l’option expérimentale ci-dessus peut-il mettre un appareil en quarantaine pour une durée limitée.
* Connaître votre intention : un nouveau fournisseur peut être une mise à jour de micrologiciel ou une prise de contrôle.
* Remarquer un abus lent et de faible volume d’un fournisseur qu’un appareil utilise déjà.
* Fonctionner tant que DENIS, son hôte ou le chemin vers votre téléphone est hors service.
* Avoir toujours raison. Les explications de l’IA peuvent être fausses, et les règles ont leurs propres risques résiduels.
* Remplacer les correctifs, les sauvegardes, les mots de passe robustes ou une évaluation professionnelle.

## Vérifié et non vérifié

Vérifié par des tests automatisés dans cette version : les règles des modes (observation d’abord, jours minimum, rapport
consulté, confirmation) ; chaque ligne de la liste de refus ; la liste fermée d’actions (il n’existe aucune
variante d’application des mesures, et l’exécuteur n’importe aucun code d’application) ; les jetons d’approbation (falsification, rejeu,
mauvais verbe, action modifiée, expiration, révocation) ; le format fermé de réponse de l’IA avec des erreurs strictes pour
tout ce qui est inventé ; les noms d’injection d’instructions dans chaque position, avec un modèle qui leur obéit ; les interrupteurs par
classe de données (ce qui est envoyé est figé dans des fichiers relus) ; budgets, temporisation et solutions de repli ; le mode observation
qui ne change rien ; l’annulation de chaque action ; un réseau domestique synthétique de 14 jours avec 14 attaques injectées, dans
lequel Autopilot n’en a manqué aucune, a interrompu pour chaque attaque qui devait interrompre en un seul cycle, et a fait en moyenne au
plus une interruption par jour les jours calmes ; la migration de base de données sur SQLite et PostgreSQL 16.

**Pas encore vérifié** : une semaine d’observation sur un réseau réel (les chiffres ci-dessus viennent d’un réseau synthétique) ;
les allers-retours avec de vrais téléphones sur Android et iOS ; le corpus d’injection d’instructions contre chaque vrai fournisseur d’IA
et modèle local ; un examen externe du protocole d’approbation et des défenses contre l’injection ; la livraison
par les vrais services ntfy, Web Push et Telegram (testée seulement avec des simulations locales) ;
[Autopilot peut bloquer](#autopilot-peut-bloquer-expérimental) sur du matériel réel. C’est pourquoi l’étiquette reste
« expérimental ».

## Le mesurer vous-même : l’outil de rejeu

`denis autopilot-replay export.jsonl` exécute la vraie boucle de décision sur une exportation anonymisée d’alertes
avec une horloge simulée et un propriétaire simulé, et affiche les interruptions par jour, les attaques semées
qui ont été manquées, les questions posées et la part que vous auriez annulée. Il est en lecture seule : il utilise une
base de données en mémoire jetable et affiche à l’écran. Options : `--provider none|fake|obedient|local`
(règles seules ; un faux modèle qui se comporte bien ; un faux qui obéit à des noms hostiles ; un vrai serveur local avec
`--local-url` et `--local-model`), `--owner never|approve|deny|approve-undo`, `--mode shadow|active`,
`--auto-file`, `--quiet-hours`, `--json`.

Chaque ligne de l’exportation est une alerte : `{"ts": 1800000000, "type": "new_destination", "severity": "medium",
"score": 55, "asset": {"id": 3, "type": "camera", "name": "cam-3"}, "site": null, "details": {},
"seed": {"name": "camera exfiltrates", "must": false}}`. Une ligne avec un `seed` est une attaque injectée que le
rejeu ne doit pas manquer. Ne partagez jamais une vraie exportation telle quelle : retirez d’abord les noms et les adresses.

## Voir aussi

[Alertes](alerting.md) pour les canaux et la politique « importantes seulement », [Sécurité](security.md) pour le
protocole d’approbation, [API](api.md) pour les routes `/api/autopilot`, [Règles de détection](detection-rules.md)
pour les exceptions et les règles qui lèvent les alertes.

<!-- source-sha256: 8469d80c4a6d2d5ef0e87f4c0feb91fe427003cf6a6b369a7e5e3adc08e59086 -->
