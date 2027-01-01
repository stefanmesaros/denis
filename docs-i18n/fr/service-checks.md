# Contrôles de service (disponibilité depuis ce serveur)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/service-checks.md) fait foi.*

**Expérimental** (4.6.0). Un administrateur liste des services, et DENIS interroge chacun d’eux encore et encore depuis le
serveur DENIS : un ping, un port TCP, une question DNS ou une page web. Chaque réponse devient l’un de quatre états simples, et un
service qui cesse de répondre lève un avis. Il n’a été testé qu’avec des services simulés sur 127.0.0.1 et avec
les propres tests de DENIS. **Il n’a pas encore été exécuté sur un réseau client.**

À quel point chaque affirmation de cette page est sûre :

* **documenté** (documenté) : une RFC ou un document du fabricant le dit (nommé) ;
* **vérifié** : lu dans le code source de DENIS ou contrôlé par les propres tests de DENIS sur 127.0.0.1, jamais sur du matériel réel ;
* **meilleure estimation** (meilleure estimation) : ni l’un ni l’autre ; cela reste à vérifier sur un réseau réel.

## Ce qu’il fait et ce qu’il ne fait pas

* **Seulement ce que tape un administrateur.** DENIS interroge l’hôte, le port ou le serveur DNS écrit dans un contrôle, et rien d’autre.
  Il ne balaie jamais un réseau, ne prend jamais de cible dans l’inventaire, sur une page web, dans une redirection ou dans une réponse DNS
  autre que la résolution du nom saisi (vérifié).
* **Depuis ce serveur seulement.** Chaque état est « vu depuis le serveur DENIS ». Un contrôle ne dit pas ce que voit un utilisateur situé ailleurs
  (vérifié). Une mesure par un agent distant ne fait pas partie de la 4.6.0.
* **Lecture seule, sans identifiants.** Un contrôle web envoie un seul `GET`, sans corps, sans en-têtes supplémentaires et sans connexion ; une URL avec un
  nom d’utilisateur ou un mot de passe est refusée. Un contrôle qui exige une connexion n’est pas possible en 4.6.0 (vérifié).
* **Pas d’alerte, pas d’incident, pas d’action.** Un contrôle en échec est un avis (la cloche et vos canaux de notification), jamais une
  alerte de sécurité, et aucune règle, réponse ni aucun Autopilot ne part de lui (vérifié).
* **L’installation principale seulement.** Un locataire hébergé reçoit `404 not_available_here` (vérifié).
* **Non exécuté avec `--passive-only`.** Un serveur démarré en mode passif uniquement n’exécute pas de contrôles, et Santé le dit (vérifié).
  Seul le nœud actif d’une paire à haute disponibilité les exécute ; celui de secours ne demande rien (vérifié).

## Les quatre états, et « ce serveur ne peut pas vérifier »

Un contrôle est toujours dans l’un des quatre états décrits dans [Ce que signifient les quatre états](operations.md#ce-que-signifient-les-quatre-états) :
*En bon état*, *Dégradé*, *Injoignable depuis ce serveur* et *Inconnu*. Deux cas demandent de l’attention.

| Ce qui s’est passé | État | Pourquoi |
|---|---|---|
| Le service a répondu comme prévu | En bon état | |
| Il a répondu, mais plus lentement que « lent au-delà de », avec un statut que vous n’attendiez pas, sans le texte demandé, avec un certificat expiré, sur le point d’expirer ou non reconnu, ou avec une réponse DNS dépourvue de la valeur attendue | Dégradé | il a répondu à ce serveur, et quelque chose dans la réponse ne va pas |
| Rien n’a répondu : pas de réponse d’écho, la connexion a expiré ou a été refusée, pas de ligne de statut HTTP, pas de réponse DNS, ou le nom n’existe pas | Injoignable depuis ce serveur | une question est partie de ce serveur et rien n’est revenu. Il ne dit jamais « en panne » ni « hors ligne » |
| Ce serveur n’a pas pu demander : pas de permission d’envoyer un ping, son propre résolveur a échoué, l’interface réseau principale n’a pas de lien ou est absente, la pile réseau locale a refusé d’envoyer, ou l’adresse cible n’est pas autorisée | Inconnu | aucune question n’est partie, ou DENIS sait que la faute est de son côté, il ne dit donc rien du service |

**« Injoignable depuis ce serveur » et « Ce serveur ne peut pas vérifier pour le moment » sont deux choses
différentes** (vérifié). La première signifie qu’une question a été envoyée et que rien n’est revenu. La seconde
signifie qu’aucune question n’a été envoyée, ou que ce serveur sait que la faute est de son côté ; l’état est alors
*Inconnu* et DENIS lève **un** seul avis, « Ce serveur ne peut pas exécuter ses vérifications pour le moment », au
lieu d’un par contrôle. DENIS n’en décide que sur une preuve positive d’une faute locale (une erreur de la pile réseau
de ce serveur, l’état de son interface principale, son propre résolveur). Il ne devine pas « tout a échoué en même
temps, ce doit donc être ce serveur » : c’est exactement à quoi ressemble une vraie panne du réseau cible. Seule une
faute de ce serveur dans son ensemble (son interface principale sans lien ou absente, son propre résolveur en échec)
lève ce seul avis. Le résolveur compte comme en échec quand il a échoué pour deux noms différents sans réponse pour
aucun nom entre les deux ; un seul nom peut tenir aux serveurs propres de ce domaine et ne rend que sa vérification
*Inconnu* (4.10.1). Une capture en échec est une affaire de Santé, pas des vérifications : elles demandent toujours.
Une faute du chemin vers une cible (pas de route vers cette adresse, par exemple une cible IPv6 sur un serveur sans
IPv6, ou un envoi que la pile réseau a refusé) ne rend que ce contrôle *Inconnu*, avec sa raison, de sorte qu’un tel
contrôle n’ouvre ni ne ferme l’avis pour tous les autres.

Un contrôle désactivé, ou qui ne s’est pas encore exécuté, est *Inconnu*, affiché comme « Non surveillé » ou « Inconnu » en gris, jamais comme
une panne et jamais comme hors ligne (vérifié). Un contrôle dont le dernier jugement est plus ancien que trois intervalles plus son délai d’attente
se lit aussi *Inconnu*, une tâche arrêtée ne montre donc jamais un vieux « En bon état » (vérifié).

Un état exige **deux mauvaises exécutions de suite** pour s’ouvrir et **deux bonnes exécutions de suite** pour se fermer, la même règle que la santé des ports
(vérifié). Un certificat sur le point d’expirer s’ouvre après une seule exécution, parce qu’une date ne fluctue pas.

## Les quatre types de contrôle

| Type | Ce que fait une exécution | Réglages |
|---|---|---|
| Ping (ICMP) | jusqu’à 3 requêtes d’écho, à 1 seconde d’intervalle, 16 octets de données | « lent au-delà de » (millisecondes) |
| Port TCP | ouvre une connexion au port et la referme | le port ; « lent au-delà de » |
| Question DNS | pose à un serveur DNS (saisi comme adresse IP, port 53 par défaut) une question de type A, AAAA, CNAME, MX, TXT ou NS ; attend facultativement une valeur dans la réponse | le serveur, le nom, le type, « réponse attendue » |
| Page web (HTTP ou HTTPS) | un `GET` d’un chemin sur l’hôte et le port saisis, avec le `User-Agent` `DENIS-check` ; aucune redirection n’est suivie (une redirection est un statut comme un autre) ; pas de proxy | le chemin (au plus 1 024 octets, peut porter une requête : n’y mettez pas de jeton, toute personne qui peut lire le site du contrôle voit le chemin), le statut attendu (par exemple `200-399`, `200` ou `200,204`), un texte à trouver, « vérifier le certificat », « avertir ce nombre de jours avant la fin du certificat », « lent au-delà de » |

Pour une page web en HTTPS, DENIS lit le certificat du serveur sur la même connexion qui porte la requête, et
montre sa date de fin, son sujet et son émetteur (nettoyés et coupés à 200 caractères). Sans « vérifier le certificat », n’importe quel
certificat est accepté et seule sa date de fin est jugée ; avec ce réglage, les certificats racine publics que DENIS embarque décident
s’il est reconnu et si le nom correspond. Une autorité de certification privée est donc « non reconnue » en 4.6.0
(vérifié dans le code ; le comportement avec une vraie autorité interne est meilleure estimation).

DENIS ne conserve rien de ce qu’une cible a écrit sauf ce texte de certificat. Une exécution enregistre des nombres et un code de raison.

## Limites

Toutes sont des constantes du programme, montrées à la console par `GET /api/checks` (`limits`) (vérifié) :

| Limite | Valeur |
|---|---|
| Contrôles dans une installation | 100 (meilleure estimation pour un serveur, non mesuré) |
| Intervalle | de 30 secondes à 24 heures ; 5 minutes par défaut |
| Délai d’attente (timeout) | de 1 à 10 secondes, jamais plus d’un tiers de l’intervalle ; 5 secondes par défaut. Il compte à partir du début de l’exécution, la résolution d’un nom comprise, et borne chaque étape (aussi une poignée de main TLS et une réponse qui arrivent un octet à la fois) ; un ping attend aussi longtemps pour chaque écho |
| Exécutions en cours | 8 en tout, 1 par contrôle, 2 par cible telle que saisie (un nom et son adresse comptent comme deux cibles) |
| Réponse web lue | ligne de statut et en-têtes au plus 16 Kio ; corps au plus 64 Kio, et seulement quand un texte doit être trouvé |
| Texte à trouver ou valeur à attendre | au plus 200 octets ; un texte à trouver est comparé comme des octets, une valeur DNS comme le DNS l’écrit (une adresse sous n’importe laquelle de ses formes, un nom en toute casse et avec ou sans son point final, une valeur TXT comme des octets) |
| Réponse DNS | au plus 4 Kio |
| Nom d’un contrôle | de 1 à 80 caractères |
| « Exécuter maintenant » | refusé pendant 30 secondes après la dernière exécution (`409 too_soon`), et pour un contrôle désactivé (`409 check_disabled`) |
| Une chaîne de dépendances | au plus 4 niveaux |

À l’intervalle le plus court, 100 contrôles font environ 3 exécutions par seconde (arithmétique, vérifié). Les contrôles enregistrés ensemble ne s’exécutent pas
tous ensemble : la planification de chaque contrôle reçoit un petit décalage allant jusqu’à 10 % de son intervalle, et un nouveau contrôle s’exécute pour la première fois dans les
10 secondes (vérifié).

## Les adresses qu’un contrôle peut interroger

Les adresses privées sont la raison d’être de la fonction, elles sont donc autorisées. Les règles sont appliquées quand un contrôle est enregistré et
de nouveau **à chaque exécution, sur chaque adresse vers laquelle le nom se résout** (un nom peut changer) (vérifié) :

* Jamais, quoi qui soit coché : les adresses propres de cet ordinateur, la boucle locale, le link-local (avec l’adresse de métadonnées cloud),
  les autres adresses de métadonnées cloud, non spécifiée, multidiffusion, diffusion, `0.0.0.0/8` et `240.0.0.0/4`. Il en va de même
  pour une telle adresse IPv4 écrite dans une adresse IPv6 (NAT64 `64:ff9b::/96` et `64:ff9b:1::/48`, 6to4 `2002::/16`,
  l’ancienne `::a.b.c.d` compatible IPv4). Le refus est `target_denied`.
* Une **adresse publique** exige la case *en dehors de mes réseaux* sur ce contrôle, et la demander exige de nouveau votre mot de passe
  (`target_outside`, `reauth_required`, `bad_password`).
* Un nom est résolu une fois par exécution, chaque réponse doit passer, et la connexion va à l’adresse vérifiée, jamais de
  nouveau au nom, un nom qui change entre la vérification et la connexion ne peut donc pas atteindre une adresse refusée. Le nom
  est tout de même envoyé dans l’en-tête `Host` et pour TLS.
* Un contrôle DNS est protégé sur son **serveur** (qui doit être une adresse IP) ; le nom qu’il demande est une donnée, pas une cible.
* La politique sortante du locataire est consultée aussi.

Une exécution que la protection refuse est *Inconnu* (raison `target_denied` ou `target_outside`) : DENIS n’a pas demandé, il ne dit donc
rien de la cible.

## Réseaux industriels : désactivé jusqu’à ce que vous l’activiez

Un contrôle est une sonde active, et DENIS tient le trafic actif à l’écart des équipements industriels. Un contrôle est traité comme
industriel, et **retenu**, quand (vérifié) :

* son adresse cible appartient à un appareil que DENIS a identifié comme industriel (quand plusieurs appareils ont
  maintenant l’adresse, l’un d’eux suffit), ou
* le niveau Purdue propre de l’appareil, ou celui de sa zone, est de 3 ou moins (le niveau 3.5 n’est pas industriel selon cette règle), ou
* l’installation a été démarrée avec `--profile ot --active` (chaque contrôle est alors industriel ; avec
  `--profile ot` sans `--active`, aucun contrôle ne s’exécute).

Un contrôle retenu n’envoie rien. Il affiche « Non exécutée : la cible est un équipement industriel, et les vérifications ne sont pas activées pour
son site ou sa zone », avec l’état *Inconnu*. Le réglage qui permet aux contrôles d’atteindre les équipements industriels est vide sur toute
installation et n’est jamais rempli par une mise à jour. Un administrateur de toute l’installation liste les sites et les zones dans
*Contrôles vers des équipements industriels* dans la console (`PUT /api/checks/ot-policy`), avec de nouveau le mot de passe ; le changement est
audité. Un contrôle ping vers une adresse d’un réseau où le ping est désactivé est retenu aussi. Si DENIS ne peut pas lire
l’inventaire, les zones ou le réglage, l’exécution est retenue (`ot_unknown`) : il ne se rabat jamais sur « autorisé ».

L’inventaire de **chaque** site est consulté, pas seulement l’inventaire du site propre du contrôle : quand un appareil qui a actuellement l’adresse cible
est industriel, le contrôle est retenu, de sorte qu’un automate vu par un agent d’un autre site n’est jamais
sondé. Le site du contrôle décide seulement quelle entrée de *Contrôles vers des équipements industriels* le laisse passer. Quand deux sites
utilisent les mêmes adresses privées, un contrôle peut donc être retenu pour un appareil de l’autre site ; listez le site ou la zone
pour le laisser s’exécuter.

Une cible qui n’est pas dans l’inventaire n’est pas industrielle selon cette règle, parce que DENIS ne peut pas le savoir. Ne listez pas l’adresse
d’un automate que DENIS n’a pas encore vu.

## Dépendances et « affecté »

Sans aide, un serveur DNS qui cesse de répondre lèverait un avis pour lui-même et un pour chacun de trente contrôles
qui en ont besoin. Un contrôle peut donc nommer **un** parent : un autre contrôle du même site, ou un commutateur que DENIS lit
(vérifié : pas de boucle, au plus quatre niveaux ; un parent supprimé vide le champ de ses dépendants).

* Un dépendant qui échoue **pendant que son parent échoue** ne lève aucun avis propre. Il passe tout de même par ses propres
  états, son historique est donc exact, et la console affiche « Affecté par *parent* » à côté.
* Une vérification parente qui a **répondu**, seulement lentement ou avec un certificat qui expire, a expiré ou n’est
  pas approuvé, n’est pas une cause : ses dépendantes lèvent leurs propres avis (4.10.1). Une vérification parente
  avec un mauvais état HTTP ou un mauvais texte, une mauvaise réponse DNS ou une négociation TLS échouée peut être la
  cause, et retient ses dépendantes comme une qui ne répond pas.
* Une dépendante qui échoue alors que sa parente n’échoue **pas** attend la prochaine réponse de la parente. DENIS
  lance pour cela la vérification parente aussitôt, quel que soit son intervalle (4.10.1).
* L’avis du parent et son élément dans la console disent combien de contrôles sont affectés.
* Un dépendant qui continue d’échouer **après** le rétablissement de son parent lève alors son propre avis.
* DENIS ne découvre jamais les dépendances : seules celles que vous avez déclarées sont utilisées. Deux contrôles qui échouent pour une cause commune que personne
  n’a déclarée lèvent deux avis. Pour l’éviter, déclarez la dépendance envers le contrôle qui teste la cause commune.

## Mise en place

*Réseau → Contrôles de service* dans la console, comme dans la console (les administrateurs de toute l’installation ajoutent, modifient,
suppriment et exécutent les contrôles ; chaque personne connectée qui peut lire le site les voit, et un jeton API du domaine Réseau
les lit). La page s’ouvre sur une ligne d’état : si la tâche des contrôles s’exécute sur ce serveur, combien de contrôles demandent un
examen, quand le dernier a eu lieu, *Relire* et *Détails dans Santé*. Son onglet **Contrôles** contient *Ajouter un contrôle* et la liste,
le pire d’abord ; son onglet **Configuration** (`#network/checks/setup`) contient *Contrôles vers des équipements industriels* et l’endroit où un
contrôle en échec est signalé. La liste vide explique ce qu’est un contrôle et que DENIS n’interroge que là où vous le pointez ; un
administrateur peut partir d’un exemple (*Pinger un appareil*, *Une question DNS à mon serveur DNS*, *Une page web*), qui ouvre
le formulaire avec ce type. Le formulaire refuse les valeurs hors des limites avant de les envoyer.

1. Ajoutez un contrôle : un nom, le type, la cible, l’intervalle et le délai d’attente. Laissez d’abord le reste à sa valeur par défaut.
2. Choisissez le site dont les personnes peuvent voir le contrôle. Un contrôle sans site appartient à toute l’installation et n’est lu
   que par quelqu’un qui peut lire tous les sites.
3. Appuyez sur *Exécuter maintenant* pour voir la première réponse (pas plus souvent que toutes les 30 secondes).
4. Pour un service situé derrière un autre (par exemple derrière le serveur DNS), choisissez le parent.

## Ce que vous voyez

* **Le tableau** : nom, type, cible, site, l’état sous forme de mot (avec « depuis ce serveur » écrit en toutes lettres pour *Injoignable*),
  depuis quand, le dernier temps de réponse et, pour HTTPS, les jours restants du certificat.
* **Un graphique d’historique** par contrôle : 24 heures, 7, 30 et 90 jours, et un an, au plus 300 tranches. La couleur et le mot portent tous deux
  l’état. Les courtes périodes sont tracées à partir des exécutions brutes et les plus longues à partir de valeurs horaires ; la réponse dit laquelle
  (`source`) et depuis quand les données existent (`kept_from`).
* **Un service qui était lent puis cesse de répondre** (4.10.1) : quand une condition moins grave est déjà annoncée
  (*Dégradé*, un certificat) et que deux exécutions d’affilée n’obtiennent pas de réponse, `check_not_reachable` est
  levé et l’avis moins grave se ferme. Derrière une parente qui échoue aussi, il attend comme toute autre dépendante.
* **Avis** (catégorie *services*) : `check_not_reachable` (élevée), `check_degraded` (avertissement), `check_cert_expiring` (avertissement,
  pour les éditeurs et les administrateurs), `check_recovered` (info, aux mêmes lecteurs que l’avis qu’il ferme ; aucun quand aucun
  avis n’était ouvert), `checks_vantage_cannot_check` et `checks_vantage_can_check`.
  Chacun porte le nom du contrôle et dit « depuis ce serveur ». L’avis est dédupliqué par l’identifiant du contrôle et le
  type de problème, jamais par un nom ni une adresse. Un avis est levé au moins une fois, même si DENIS s’arrête entre l’écriture
  et l’avis (vérifié).
* **Santé** (comme dans la console) : une section pour les contrôles de service, avec les avertissements ci-dessous.

### Avertissements de santé des contrôles de service

Chaque avertissement a un code stable. Les quatre premiers sont des défauts ; les deux derniers sont des conseils.

| Code | Ce qu’il dit | Quoi faire |
|---|---|---|
| `checks_job_stalled` | La tâche des contrôles de service n’a terminé aucun passage depuis N minutes (plus de 2 minutes alors qu’elle devrait s’exécuter). | Regardez le journal du service ; redémarrez DENIS s’il ne se rétablit pas. |
| `checks_late` | N contrôles de service sont en retard (dus depuis plus de 2 minutes). | Trop de contrôles pour les exécutions en cours, ou un réseau lent : augmentez les intervalles ou retirez des contrôles. |
| `checks_icmp_not_permitted` | Ce serveur ne peut pas envoyer de requêtes d’écho, les contrôles ping ne peuvent donc pas s’exécuter. Affiché pendant une heure après avoir été constaté. | Sous Linux, donnez au service la capacité `CAP_NET_RAW`, ou autorisez le ping non privilégié (`net.ipv4.ping_group_range`). |
| `checks_store_failing` | Les contrôles de service ne peuvent pas être lus dans la base de données depuis une certaine heure ; aucun contrôle ne s’exécute entre-temps. | Vérifiez la base de données et l’espace disque libre. |
| `checks_passive_only` (conseil) | Les contrôles ne s’exécutent pas : ce serveur a été démarré en mode passif uniquement. | Démarrez sans `--passive-only` si vous voulez des contrôles. |
| `checks_near_limit` (conseil) | N contrôles sur 100 au plus sont listés (affiché à partir de 90). | Retirez les contrôles dont vous n’avez pas besoin. |

### Métriques

`/metrics` porte `denis_checks_runs_total{outcome}`, `denis_checks_state{state}` (nombres de contrôles, sans étiquette par contrôle),
`denis_checks_skipped_total` et `denis_checks_last_pass_seconds` (vérifié dans le code ; voir
[Exploitation](operations.md#superviser-denis-lui-même-prometheus)).

## Historique et conservation

Chaque exécution enregistre une petite ligne : l’heure, le résultat, un code de raison et des nombres comme le temps de réponse. Les exécutions brutes sont
conservées `check_history_days` (de 1 à 30, 8 par défaut) et les valeurs horaires qui en sont construites `check_rollup_days`
(de 30 à 800, 400 par défaut). Les deux se règlent sous *Conservation des données* dans la console ou par `PUT /api/retention`
([Exploitation](operations.md#conservation)). Les lignes d’un contrôle que vous
retirez sont supprimées avec lui. *Effacer toutes les données* les supprime aussi.

## Confidentialité et sécurité

Un contrôle ne contient aucun secret, le contrôle entier est donc audité (`checks.created`, `checks.updated`, `checks.deleted`,
`checks.run_now` et `checks.ot_policy` avec les sites et zones avant et après). Le mot de passe demandé pour une adresse
publique ou le réglage industriel n’est jamais enregistré, journalisé ni audité. Ce que DENIS envoie et où se trouve dans
[Sécurité](security.md#contrôles-de-service-460-expérimental).

## Ce qui est vérifié, et ce qui ne l’est pas

Vérifié (propres tests de DENIS, contre des services simulés sur 127.0.0.1) : la protection sur chaque adresse résolue et le
refus d’un nom qui change entre la vérification et la connexion ; la retenue industrielle ; la règle du deux et deux ; un avis pour un
parent et ses dépendants ; qu’un côté local défaillant ouvre un seul avis et aucun par contrôle ; les bornes ci-dessus.

**Non vérifié :** toute exécution contre un réseau client ; un contrôle ping sur un serveur sans le droit d’envoyer des requêtes d’écho
(l’avertissement est construit, le comportement sur chaque système d’exploitation est meilleure estimation) ; une chaîne de certificats d’une
autorité privée ; un réseau uniquement IPv6 ; la charge de 100 contrôles au plancher de 30 secondes sur un petit serveur (meilleure estimation, non mesuré) ;
la façon dont un pare-feu ou un système de prévention d’intrusion réagit au ping, à la connexion TCP et à la requête `DENIS-check` (voir
[Outils de sécurité qui peuvent signaler DENIS](security-tools.md)).

<!-- source-sha256: 2a91d47e9b1ba0d1537b33d2b8c66d9df8006041f35351e38c60d965159313be -->
