# Visibilité de l’IA

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/ai-visibility.md) fait foi.*

DENIS peut vous dire quels appareils de votre réseau parlent à quels services d’IA, et quels appareils font tourner leur propre serveur d’IA. Il le fait à partir des **seules métadonnées** : les noms qu’un appareil recherche, le nom de serveur d’une connexion sécurisée, et le nombre d’octets envoyés et reçus. Il ne lit, ne conserve ni n’affiche jamais ce qui a été dit.

Cette page couvre le **catalogue des services d’IA** (la liste des noms que DENIS connaît comme services d’IA), votre **politique par service d’IA** (la décision par service, « Votre décision » dans la console) et les **alertes** qui utilisent les deux, l’**aperçu de l’usage de l’IA**, à activer soi-même (quel appareil a utilisé quel service d’IA quel jour ; désactivé par défaut), avec sa page, ses réglages et sa section dans les rapports enregistrés, ainsi que les **serveurs d’IA locaux**. La phrase que porte chacun de ses écrans : **DENIS voit qu’un appareil a parlé à un service d’IA, jamais ce qui a été dit.**

Où cela se trouve dans la console : **Gouvernance, Services d’IA** (`#ai-services`), l’interrupteur et la durée de conservation dans **Réglages, Données, Aperçu de l’usage de l’IA** (`#settings/data/ai-use`), une ligne dans la fenêtre de l’appareil, une carte sur le Tableau de bord, une ligne dans Santé, et la section « Usage de l’IA » de chaque rapport que vous enregistrez. L’IA que DENIS utilise lui-même (Réglages, fonctions d’IA) est autre chose : voir « Les appels de DENIS lui-même » ci-dessous.

## Ce qui est vu, et ce qui ne l’est pas

| Vu | Non vu |
|---|---|
| Quel appareil a recherché un nom figurant au catalogue (nécessite le [DNS passif](passive-dns.md)) | Ce qui a été envoyé : la question, la réponse, un fichier, une image, une voix |
| Le nom de serveur d’une connexion sécurisée, lorsque le réglage de capture des noms sur le réseau est activé | Quel modèle a répondu |
| Combien un appareil a envoyé à une adresse qu’il a recherchée et combien il en a reçu (nécessite `--flows`) | Quel compte : un compte d’entreprise et un compte personnel utilisent les mêmes noms |
| Quels appareils de votre réseau font tourner un serveur d’IA (balayage des ports), et si Internet l’a atteint | Si un nom partagé avec d’autres usages (une suite, le site d’une entreprise) était la partie IA : DENIS dit « peut inclure de l’IA » et ne peut pas le dire |
| | Les noms masqués par le DNS sur HTTPS, Encrypted Client Hello ou un VPN |
| | Un assistant qui tourne dans une application sur l’appareil (aucun trafic réseau) |
| | Ce qu’un agent a fait ensuite : des connexions distinctes sont des lignes distinctes |

Tout ce qui va vers un service d’IA dans le cloud est chiffré, et DENIS ne casse pas le chiffrement. Il ne promet pas de voir « ce qui est envoyé » à un service quelconque. Il voit que quelque chose est parti, en quelle quantité et depuis quel appareil.

## Le catalogue

Le catalogue est une liste courte et sourcée : `data/ai_services.json`, produite par `tools/ai-services/gen.py` à partir de `tools/ai-services/services.tsv`. Chaque service comporte :

* `names` : des noms de domaine. Un nom couvre tout ce qui se trouve en dessous (`chatgpt.com` couvre `files.chatgpt.com`) ; le nom listé le plus précis l’emporte, de sorte qu’un hôte d’API sous un nom d’entreprise partagé est distingué. La comparaison porte sur des labels entiers, jamais sur une partie de mot.
* `kind` : `chat`, `api`, `coding`, `media`, `agent`, `suite`, `device` ou `router`.
* `ai_only` : `true` lorsque les noms ne portent que de l’usage d’IA. `false` marque un nom partagé avec d’autres usages. Il est affiché comme « peut inclure de l’IA » et n’est jamais compté comme usage d’IA.
* `basis`, `source`, `read` : le degré de certitude de la ligne, l’adresse d’où elle vient et la date de lecture. **documenté** signifie qu’un document du fournisseur ou d’une norme le dit ; **meilleure estimation** signifie une pratique, une source tierce ou une déduction ; **vérifié** signifie vu sur du trafic ou du matériel réel. Rien dans le catalogue n’est encore confirmé. Une ligne est aussi sûre que son nom le plus faible. Le générateur refuse une ligne sans adresse de source ou sans date de lecture.

La liste **n’est pas complète, et ne peut pas l’être** : les noms changent, de nouveaux services apparaissent, et certains utilisent des noms partagés. Le catalogue contient les grands services et ceux qui publient leurs noms réseau ; les services d’image, de voix et de vidéo, la plupart des outils de programmation, les assistants d’écriture, les assistants de navigateur, les assistants d’enceintes connectées et les plateformes d’agents hébergés **n’y sont pas encore**, parce que leurs noms n’ont pas été lus auprès de chaque fournisseur. Ajoutez-les comme vos propres lignes (ci-dessous).

Le catalogue est livré avec le programme. DENIS ne télécharge jamais de liste tierce. Tant que vous avez activé **Réglages, Données, « Mettre à jour automatiquement les listes fournies »**, un catalogue plus récent arrive par le même fichier signé que les autres listes fournies (`lists.json`, vérifié avec la clé de publication ; un fichier plus ancien ou bien plus petit est refusé et la liste précédente reste). Lorsque seule la partie IA de ce fichier échoue à sa vérification, les autres listes qu’il contient sont tout de même reprises, la liste des services d’IA en usage auparavant reste (celle livrée si aucune n’avait été reprise), et Santé nomme la partie refusée (code `ai_catalogue_refused`) avec la raison. Avec cet interrupteur désactivé, le catalogue est celui livré avec votre version.

### Vos propres lignes, et la désactivation d’une ligne fournie

`GET /api/ai-services` affiche le catalogue en usage. `PUT /api/ai-services` (un administrateur connecté à la console, jamais un jeton d’API) remplace vos propres lignes et la liste des services fournis désactivés :

```json
{"own": [{"name": "Our model server", "names": ["models.example.org"], "kind": "api", "ai_only": true}],
 "off": ["poe"]}
```

Toute la modification est refusée si une partie est erronée. La réponse est `400` avec `{error, code, detail}` :

| Code | Signification |
|---|---|
| `ai_catalogue_name_invalid` | Un nom n’est pas un domaine que DENIS peut comparer : une adresse, un mot unique ou un suffixe public comme `co.uk`. `detail` le nomme. |
| `ai_catalogue_row_invalid` | Une ligne n’a pas de nom, pas de domaine, ou un type qui n’est pas l’un des huit. |
| `ai_catalogue_too_many` | Plus de 40 lignes propres ou 400 noms propres. |
| `ai_catalogue_duplicate` | Un nom ou une ligne figure deux fois. |
| `ai_catalogue_unknown_service` | Un identifiant désactivé n’est pas dans la liste fournie. |

Une modification est écrite dans le journal d’audit sous `ai_catalogue.change`, avec des comptes seulement, sans noms. Le catalogue est unique par installation : la console d’un locataire ne peut pas le modifier.

Dans la console, c’est la carte **Liste des services d’IA** dans Réglages → Données (`#settings/data/ai-list` ; la page Services d’IA y renvoie avec « Modifier la liste »). Elle affiche la date de la liste et l’origine des lignes fournies, vos propres lignes (nom, fournisseur, type, noms de domaine) et les lignes fournies que vous avez désactivées. Un administrateur de l’installation entière ajoute, modifie et retire des lignes propres, et désactive puis réactive une ligne fournie ; chaque modification reste dans la carte jusqu’à ce que **Enregistrer la liste** l’envoie comme une seule modification, de sorte qu’un refus laisse tout tel que vous l’avez saisi et nomme l’erreur dans sa propre phrase. Les bornes (40 lignes propres, 400 noms) sont celles qu’indique le serveur. Tous les autres, administrateur de site et technicien MSP compris, lisent la carte sans pouvoir la modifier. Rien n’est conservé dans le navigateur.

### Les appels de DENIS lui-même

Lorsque vous définissez une clé pour « Expliquer avec l’IA », l’ordinateur sur lequel tourne DENIS appelle un fournisseur d’IA. C’est DENIS qui travaille pour vous, et non un service d’IA en usage sur votre réseau. L’hôte DENIS est exclu par ses propres adresses : un nom qu’il recherche n’est jamais jugé comme usage d’IA, quel que soit le nom.

### Quand la liste est ancienne

Si le catalogue en usage a plus de 180 jours, Santé affiche un avertissement. Il indique l’âge et quoi faire : mettez à jour DENIS ou activez la mise à jour automatique des listes fournies. Il ne dit pas que quelque chose ne va pas sur votre réseau.

## Votre politique par service d’IA

Pour chaque service du catalogue, vous décidez de l’une de trois choses, pour le locataire entier et, au besoin, par site :

| Décision | Ce que fait DENIS |
|---|---|
| **Autorisé** | Compte l’usage. Jamais d’alerte pour son utilisation. |
| **Non autorisé** | Une alerte (moyenne) une fois par appareil et par jour, chaque jour où un appareil l’utilise, même pendant que DENIS apprend encore. |
| **Non examiné** (la valeur par défaut pour chaque service) | Apprend en silence tant que DENIS apprend votre réseau ; ensuite, une alerte (faible) la première fois que chaque appareil l’utilise, puis plus jamais pour cet appareil. |

`GET /api/ai-services/policy` (tout utilisateur connecté, jetons d’API compris) affiche chaque service du catalogue avec la décision pour le locataire entier, les décisions par site que vous pouvez voir, et qui a enregistré la politique et quand. `PUT /api/ai-services/policy` (un administrateur de tous les sites, connecté à la console, jamais un jeton d’API) la remplace :

```json
{"services": {"openai-chatgpt": "allowed", "deepseek": "not_allowed"},
 "sites": {"branch-office-agent-id": {"openai-chatgpt": "not_allowed"}},
 "quiet_allowed_uploads": false}
```

Un site est désigné par l’identifiant de son agent ; `""` est le site local. La décision d’un site l’emporte sur celle du locataire pour ce service. Toute la modification est refusée si une partie est erronée, avec `400` et `{error, code, detail}` :

| Code | Signification |
|---|---|
| `ai_policy_decision_invalid` | Une décision n’est pas `allowed`, `not_allowed` ou `not_reviewed`. |
| `ai_policy_unknown_service` | Un identifiant de service n’est pas dans le catalogue en usage (lignes fournies et vos propres lignes). |
| `ai_policy_unknown_site` | Un site n’est ni `""` ni l’identifiant d’un de vos agents. |
| `ai_policy_too_many` | Plus de 64 sites, ou plus de décisions dans une portée que le catalogue n’a de services. |
| `ai_policy_changed` (`409`) | Le corps nommait `if_at` (le `at` que l’appelant a lu) et la politique stockée est plus récente : quelqu’un d’autre l’a modifiée. Relisez-la. Sans `if_at`, la politique est remplacée comme auparavant. |

Une modification est écrite dans le journal d’audit sous `ai_policy.change`, avec des comptes seulement, sans noms de services ni de sites, et s’applique à la détection en quelques secondes. La politique appartient à chaque locataire : sur une installation MSP, chaque client décide de la sienne, et le technicien du MSP peut la lire mais jamais la modifier.

## Alertes

| Règle | Quand | Nécessite |
|---|---|---|
| [`ai_service_first_use`](detection-rules.md#ai_service_first_use--un-service-dia-utilisé-pour-la-première-fois-nécessite-le-dns-passif-ou-la-capture-des-noms-de-serveur) | Un appareil utilise un service d’IA, jugé selon votre politique (ci-dessus). | le DNS passif, ou la capture des noms de serveur |
| [`upload_to_ai_service`](detection-rules.md#upload_to_ai_service--un-gros-envoi-vers-un-service-dia-nécessite---flows-et-le-dns-passif) | Un appareil envoie 20 Mo ou plus en une journée à un service d’IA ; pour un service marqué Autorisé, seulement à partir de 200 Mo, ou jamais lorsque `quiet_allowed_uploads` est défini. Les deux seuils sont une meilleure estimation et peuvent être modifiés sur la page Règles. | `--flows` et le DNS passif |
| [`ai_service_from_unusual_device`](detection-rules.md#ai_service_from_unusual_device--un-service-dia-utilisé-par-un-serveur-ou-un-appareil-industriel-nécessite-le-dns-passif-ou-la-capture-des-noms-de-serveur) | Un serveur, un NAS, un hyperviseur, un système de stockage, une caméra, une imprimante, un appareil industriel ou un appareil au niveau Purdue 3 ou inférieur utilise un service d’IA. Votre politique ne la fait pas taire. Jamais mise en sourdine pour les appareils industriels. | le DNS passif, ou la capture des noms de serveur |

Le degré de certitude d’une alerte : la mise en correspondance d’un nom avec un service est **documentée** pour les lignes dont la base le dit, et une **meilleure estimation** pour les autres (chaque alerte indique la base de la ligne). Qu’un nom ait été vu est ce que DENIS a observé. Aucune de ces règles n’a encore été **confirmée** sur du trafic réel.

Ce que toute règle d’IA respecte :

* **Les noms seulement.** Un nom est comparé au catalogue en mémoire puis oublié ; un nom qui n’y figure pas n’est jamais conservé. Les règles n’utilisent que des noms que DENIS lit déjà (DNS passif, et nom de serveur TLS lorsque la capture des noms sur le réseau est activée) ; elles n’élargissent jamais la capture.
* **Un nom partagé n’est jamais une preuve.** Une ligne avec `ai_only: false` (« peut inclure de l’IA ») ne lève jamais d’alerte. Si vous voulez que ce nom soit jugé, ajoutez une ligne propre avec `ai_only: true`.
* **Pas de noms d’utilisateurs dans les alertes.** Une alerte circule vers les jetons d’API, le technicien du MSP, les notifications et les exports. Quel utilisateur se trouvait derrière un appareil est affiché dans la fenêtre de l’appareil, selon le réglage d’identité (`identity_visible_to`), pas dans l’alerte.
* **Aucune notation des personnes.** Les règles jugent un appareil et un service, jamais le caractère ou la productivité d’une personne.
* **L’hôte DENIS n’est jamais jugé**, pas plus que les recherches d’un serveur DNS local (ce sont celles de ses clients).
* **Les nouvelles règles sont retenues.** Sur une installation existante, elles arrivent désactivées avec la mention *Nouveau dans la 4.8.0* ; sur une nouvelle installation, `ai_service_first_use` et `upload_to_ai_service` sont désactivées jusqu’à ce que vous les acceptiez, parce qu’elles constituent une surveillance de personnes au travail. `ai_service_from_unusual_device` est activée sur une nouvelle installation : elle juge des serveurs et des appareils industriels, pas des personnes.

## L’aperçu de l’usage de l’IA

Désactivé par défaut. Lorsqu’un administrateur l’active, DENIS conserve **une ligne par appareil, service d’IA et jour** : les connexions, les octets sortants et entrants, la manière dont les noms ont été vus, les heures de la journée où il a été utilisé, et la première et la dernière fois. Il ne conserve aucun nom absent de la liste des services d’IA, aucune adresse, aucun nom d’utilisateur et aucun contenu. Les alertes sur les services d’IA fonctionnent sans lui.

* **Le jour** est le jour du site de l’appareil (son fuseau horaire), ou celui de ce serveur lorsque le site n’en a pas.
* **Vu et attribué** sont tenus séparés. Un service est *vu* lorsqu’un nom de la liste a été recherché par l’appareil (réponse DNS) ou envoyé comme nom de serveur TLS. Les octets sont *attribués* : comptés par l’adresse que l’appareil a recherchée, de sorte que lorsqu’une adresse sert plusieurs noms, des octets peuvent appartenir à un autre site (meilleure estimation, `bytes_basis: "dns_answer_of_address"`). Tant que le suivi des connexions est désactivé, les octets ne sont pas comptés (`null`, jamais 0).
* **Jamais enregistrés** : les noms partagés avec d’autres usages (les lignes « peut inclure de l’IA »), l’hôte DENIS, les recherches d’un serveur DNS local. Les serveurs et les appareils industriels sont enregistrés.
* **Bornes** : au plus 32 services par appareil et par jour et 500 000 lignes par locataire. À la borne, une ligne existante est encore mise à jour et une nouvelle n’est pas enregistrée ; ce qui est ignoré est compté (`limits.dropped_24h`). Un appareil qui masque les noms qu’il recherche (DNS sur HTTPS, Encrypted Client Hello, un VPN) manque ici, il n’est pas à zéro.
* **Combien de temps** : 30 jours par défaut, de 1 à 90, jamais plus longtemps que la conservation générale. **La désactivation ne supprime rien** : rien de nouveau n’est enregistré et les lignes expirent. Seul « Tout supprimer » (`DELETE /api/ai-use`) les retire immédiatement ; il redemande votre mot de passe (ou, pour un compte sans mot de passe, une connexion des dix dernières minutes) et abandonne aussi les lignes encore en attente d’écriture, de sorte qu’aucune ne revient ensuite. Supprimer un appareil, ou retirer un site, retire les lignes de ces appareils, y compris celles encore en attente ; fusionner deux appareils additionne les lignes, sur SQLite comme sur PostgreSQL ; « Effacer toutes les données » le vide.
* **Les noms d’utilisateurs** ne sont jamais stockés. Ils sont joints au moment de la lecture, à partir des connexions (comptabilité RADIUS) de l’appareil qui chevauchent le jour, et affichés uniquement à une personne dont le rôle est au moins celui défini pour les connexions (`identity_visible_to` ; les éditeurs par défaut). Un jeton d’API et le technicien du MSP ne les voient jamais (`identity: "hidden"`) ; sans source de connexions, la réponse indique `identity: "none"`. Le résumé pour le Tableau de bord ne contient jamais de nom d’utilisateur.

**Dans la fenêtre de l’appareil et sur le Tableau de bord.** Tant que l’aperçu est activé, la fenêtre d’un appareil montre ce que cet appareil a utilisé. Dans **Vue d’ensemble**, une ligne sous les informations de l’actif nomme jusqu’à trois services d’IA, chacun étant un lien vers sa ligne sur la page Services d’IA : **tous les jours** signifie qu’il a été utilisé 5 des 7 derniers jours ou plus, sinon le nombre de jours d’utilisation sur la période (**3 jours**, **1 jour**) ; au-delà de trois, la ligne se termine par « et 2 de plus ». Dans **Trafic**, au-dessus des connexions, la carte **Services d’IA** liste par service votre décision (un repère, le mot et une forme de bordure, jamais la couleur seule), les jours d’utilisation, les heures de la journée où il a été utilisé (toujours en toutes lettres, par exemple « entre 08:00 et 19:00 », avec une bande de 24 cases à côté ; aucune heure n’est qualifiée de tardive ou d’inhabituelle), la première et la dernière fois, les octets envoyés et reçus (marqués **≈** : une meilleure estimation, comptée par l’adresse que l’appareil a recherchée ; « non compté » tant que le suivi des connexions est désactivé), la manière dont DENIS a vu le nom, et un lien vers l’alerte ouverte lorsque l’appareil a envoyé 20 Mo ou plus au service en une journée. Sous le tableau : qui était connecté à l’appareil à ce moment-là (seulement pour une personne autorisée par le réglage d’identité ; sinon une ligne dit que c’est masqué ; rien lorsqu’il n’y a pas de source de connexions), la phrase selon laquelle DENIS voit qu’un appareil a parlé à un service d’IA et jamais ce qui a été dit, et un lien vers tous les services d’IA. Tant que l’aperçu est désactivé, la ligne de Vue d’ensemble dit « non enregistré (l’aperçu de l’utilisation de l’IA est désactivé) » avec un lien vers *Réglages, Données*, et Trafic ne dessine rien. La carte **L’IA sur votre réseau** du **Tableau de bord** (la troisième carte de la dernière rangée) n’existe que tant que l’aperçu est activé : « 4 appareils ont utilisé 6 services d’IA cette semaine », au plus six services avec leurs premiers appareils, et pour chacun *C’est bon* (un administrateur de l’installation entière ; cela définit Autorisé pour tout le réseau, avec **Annuler**), *Vous avez dit que c’est bon*, *Vous avez dit non* ou, pour toute autre personne, *Pas encore décidé*. Lorsqu’un appareil a un propriétaire défini, **Afficher pour** ajoute *Appareils de <propriétaire>*, et chaque service porte alors une ligne factuelle (« Utilisé 5 des 7 derniers jours, dernier ... ») ; rien n’est comparé, jugé ni bloqué. Ces écrans sont des vues en lecture seule de l’enregistrement décrit ci-dessus. Le degré de certitude de DENIS sur les chiffres : documenté pour la liste, meilleure estimation pour les octets ; rien n’est encore confirmé sur du trafic réel.

| Route | Qui | Quoi |
|---|---|---|
| `GET /api/ai-use?days=&site=&department=&device_type=` | tout lecteur (jetons d’API : zone inventaire) | une ligne par service utilisé sur la période, avec votre décision, les appareils, les utilisateurs, les sites, les jours d’activité, les octets |
| `GET /api/ai-use/services/{id}` | tout lecteur | les appareils d’un service |
| `GET /api/ai-use/summary?days=&owner=` | tout lecteur | la carte du Tableau de bord (sans noms d’utilisateurs) |
| `GET /api/ai-use/export.csv` | tout lecteur | une ligne par appareil, service et jour ; au plus 50 000 lignes (10 000 pour un jeton) |
| `GET /api/assets/{id}/ai-use` | tout lecteur du site de l’appareil | la fenêtre de l’appareil |
| `GET /api/ai-use/settings` | tout lecteur (zone réglages) | l’interrupteur, la conservation, ce qui est enregistré maintenant |
| `PUT /api/ai-use/settings` | un administrateur de tous les sites, connecté (jamais un jeton, jamais le technicien du MSP) | `{enabled?, retention_days?}` |
| `DELETE /api/ai-use` | un administrateur de tous les sites, avec le mot de passe de nouveau (le technicien du MSP au niveau Admin, avec un second facteur des dix dernières minutes) | retire toutes les lignes |

L’activation, la conservation et la suppression totale sont écrites dans le journal d’audit (`ai_use.settings`, `ai_use.purge`, l’export sous `ai_use.export`), avec des comptes seulement. **Informez vos utilisateurs** avant de l’activer : voir Vie privée ci-dessous. Rien sur le trafic d’IA n’est encore confirmé sur un réseau réel : les chiffres sont ce que contient l’enregistrement, pas une mesure que DENIS a vérifiée.

### La page, les réglages et Santé

* **La page** (Gouvernance, Services d’IA ; voir la [visite de la console](tour.md#services-dia)) a une ligne par service utilisé sur la période : votre décision, les appareils, les utilisateurs (uniquement là où vous pouvez les voir), les sites, les jours d’utilisation, et les octets marqués comme meilleure estimation. Cliquez sur un service pour déplier ses appareils. Un administrateur de l’installation entière fixe la décision dans la ligne ; la page permet de prendre les décisions même tant que l’aperçu est désactivé. Les noms partagés (« peut inclure de l’IA ») sont listés et jamais comptés. **Exporter en CSV** donne une ligne par appareil, service et jour (colonnes dans l’[API](api.md)).
* **Réglages, Données, Aperçu de l’usage de l’IA** contient l’interrupteur (désactivé par défaut ; l’**activer** demande une confirmation une fois, avec la phrase sur la surveillance du personnel), la durée de conservation des lignes (1 à 90 jours, 30 par défaut, jamais plus longtemps que la conservation générale), ce qui est enregistré maintenant, quels noms DENIS lit (DNS passif, noms de serveur sur le réseau, suivi des connexions) et **Supprimer tous les enregistrements d’usage de l’IA**. Seul l’administrateur du client peut le modifier ; un technicien MSP ne le peut pas.
* **Santé** a la ligne « Aperçu de l’usage de l’IA » (activé ou désactivé, lignes et appareils enregistrés) et deux avertissements, dont aucun ne dit que quelque chose ne va pas sur le réseau : `ai_use_no_source` (l’aperçu est activé mais DENIS ne lit aucun nom, il n’enregistre donc rien : activez le DNS passif ou la capture des noms de serveur) et `ai_use_at_limit` (des lignes ont été ignorées à la limite de 500 000 : raccourcissez la durée de conservation ou supprimez-les).

### Dans un rapport enregistré

Chaque rapport que vous enregistrez (à la main ou selon la planification) reçoit la section **Usage de l’IA**, après Alertes. Elle est établie au moment où le rapport est enregistré puis **figée** comme toutes les autres parties de la page : une décision que vous modifiez ensuite, ou des lignes que vous supprimez ensuite, ne changent pas un rapport déjà enregistré. Le rapport en direct (« Ouvrir un rapport en direct sans l’enregistrer ») ne la contient pas.

* La période et « Décisions telles qu’elles étaient lorsque ce rapport a été enregistré (dernier enregistrement par ... le ...) », et la date de la liste des services d’IA.
* « 10 appareils ont utilisé 6 services d’IA. Décisions : 2 autorisés, 1 non autorisé, 3 non examinés. » et une ligne par service : type, décision, appareils, jours d’utilisation, octets envoyés et reçus (meilleure estimation, ou « non compté » tant que le suivi des connexions est désactivé) et le degré de certitude de la ligne de la liste (documenté, meilleure estimation ou confirmé).
* **Appareils par service** : au plus dix noms d’appareils pour chacun, les plus grands nombres de jours en premier, avec le site, puis « et N de plus ».
* **Envois au-dessus du seuil** : les alertes `upload_to_ai_service` de la période (jour, appareil, service, octets ce jour-là, seuil, numéro de l’alerte et si elle est acquittée).
* **Serveurs d’IA sur le réseau** : les appareils sur lesquels le balayage des ports en a trouvé un, le degré de certitude (confirmé par sa réponse, ou supposition d’après le port), et si Internet l’a atteint sur la période.
* **Ce que cette section ne peut pas montrer** : les cinq limites ci-dessous et la phrase « Ceci est un inventaire, pas une déclaration de conformité à une loi ou à une norme ».

**Jamais un nom d’utilisateur**, parce qu’un rapport enregistré est envoyé par courriel et partagé par lien. Avec l’aperçu désactivé à ce moment-là, la partie sur les services tient en une phrase qui le dit ; les envois et les serveurs d’IA restent (ils proviennent des alertes et du balayage des ports, qui fonctionnent sans l’aperçu). Sans rien du tout à dire, la section est omise. Un rapport est aussi vieux que sa date : les décisions et les chiffres sont ceux de ce jour-là.

### Le degré de certitude, en un seul endroit

Les trois mêmes mots sont utilisés sur cette page et dans la console. **documenté** : un document du fournisseur ou d’une norme le dit. **meilleure estimation** : une pratique, une source tierce ou une déduction (chaque chiffre d’octets en est une, parce que les octets sont comptés par l’adresse qu’un appareil a recherchée). **confirmé** : vu sur du trafic ou du matériel réel. Rien sur le trafic d’IA, les règles d’IA, l’aperçu ou les serveurs d’IA locaux n’est encore confirmé sur un réseau réel. L’aperçu ne porte pas d’étiquette « Expérimental » : il est à activer soi-même et désactivé par défaut.

### Les limites, dites simplement

* DENIS ne voit pas ce qui a été dit, quel modèle a répondu, ni si un compte d’entreprise ou personnel a été utilisé.
* Un appareil qui masque les noms qu’il recherche (DNS sur HTTPS, Encrypted Client Hello, un VPN) manque, il n’est pas à zéro.
* La partie IA d’une suite n’est pas comptée ; un assistant dans une application ne produit aucun trafic propre.
* La liste des services d’IA est courte et sourcée, pas complète, et les octets sont comptés par l’adresse qu’un appareil a recherchée.
* L’aperçu est un inventaire, pas une déclaration de conformité à une loi ou à une norme.

## Vie privée

L’usage de l’IA est une donnée personnelle. Dans une entreprise, savoir quel service d’IA une personne utilise et quand relève de la surveillance du personnel. De nombreux pays exigent une base légale, un test de proportionnalité avant de commencer et l’information de votre personnel ; dans certains pays, un comité d’entreprise a son mot à dire. **Ceci n’est pas un avis juridique** : demandez le vôtre. Ce que fait DENIS pour limiter cela :

* Il est **désactivé par défaut**, et l’activer demande une confirmation une fois et le dit.
* Il ne conserve que des **métadonnées** : une ligne par appareil, service et jour, avec des comptes et des heures. Pas de contenu, pas d’adresse, pas de nom absent de la liste des services d’IA, et **aucun nom d’utilisateur** (un utilisateur n’est joint à partir des connexions qu’au moment de la lecture, et seulement pour une personne dont le rôle permet de le voir).
* Il conserve les lignes **30 jours**, sauf si vous choisissez de 1 à 90, et vous pouvez toutes les supprimer en une fois.
* Il ne classe ni ne note jamais une personne : il n’y a pas de liste des « plus gros utilisateurs ».
* Le catalogue ne contient aucune donnée de client, et DENIS n’envoie ni noms ni comptes à un service extérieur pour les classer.

## Serveurs d’IA sur votre propre réseau

Beaucoup de gens font tourner un serveur d’IA eux-mêmes (Ollama, LM Studio, ComfyUI, une base de données vectorielle, un outil d’automatisation). Un tel serveur est souvent joignable par tous les appareils du réseau, et parfois depuis Internet, sans mot de passe. DENIS les trouve de deux façons et vous dit à quel point il en est sûr :

| Formulation | Ce que cela signifie | Degré de certitude |
|---|---|---|
| `Ollama (port guess)` | Un appareil a ouvert le port qu’Ollama utilise habituellement (11434). Les ports peuvent être changés, et un numéro de port ne prouve jamais un service. | meilleure estimation (l’IANA enregistre 11434 pour Ollama, le port est donc documenté ; que cet appareil le fasse tourner est une supposition) |
| `Ollama, confirmed by its answer` | Le service a répondu à un unique `GET /` simple par `Ollama is running` lors du dernier balayage des ports de l’appareil. DENIS conserve l’heure du balayage avec la réponse ; après un balayage ultérieur où la réponse n’a pas été relue (le port n’a pas répondu à temps, ou un autre service y répond désormais), c’est de nouveau une supposition d’après le port jusqu’à ce qu’Ollama réponde une fois de plus. | documenté (c’est la réponse que décrit la documentation d’Ollama) ; pas encore vu sur du matériel réel par DENIS |

Les ports sont : 11434 (Ollama), 1234 (LM Studio), 7860 (Gradio, aussi text-generation-webui et Langflow), 8188 (ComfyUI), 6333 (Qdrant), 19530 (Milvus), 5678 (n8n), 9931 (serveur llama.cpp). Hormis Ollama, ces ports sont une **meilleure estimation**. Les ports 3000, 8000, 8080 et 8888 ne sont pas des ports d’IA (beaucoup d’autres choses les utilisent) : là, seul le titre de la page tranche, et seulement tant que la sonde de service (Réglages, Capture, Certificats et pages web) est activée : « Open WebUI », « ComfyUI », « vLLM » et « Jupyter » sont reconnus ainsi. Un titre compte tant que le sondage l’a lu au plus 14 jours avant la dernière analyse des ports de l’appareil ; un titre plus ancien, ou lu avant la 4.10.1 et pas depuis, ne compte pour rien jusqu’à ce que le sondage le relise. Jupyter est un serveur de notebooks, pas un serveur d’IA : il est nommé de la même façon, mais son rôle est « Serveur de notebooks » et l’alerte dit **Serveur de notebooks joignable depuis Internet, mot de passe : impossible à dire**.

Comment cela fonctionne, et ce que cela ne fait pas :

* Le balayage des ports vérifie ces ports comme n’importe quel autre. Il ne s’exécute jamais sous `--passive-only`, jamais sur des appareils industriels et jamais sur des plages que vous avez exclues, exactement comme auparavant.
* Pour Ollama, DENIS fait une requête simple `GET /` sur le port 11434 d’un appareil dont le balayage a trouvé ce port ouvert. Il ne demande rien d’autre : pas de liste de modèles, pas de prompt.
* Un appareil avec un serveur d’IA confirmé porte le rôle « Serveur d’IA » dans les raisons de la supposition de son type (« Serveur de notebooks » pour Jupyter). Son type n’est pas modifié. Une simple supposition d’après le port ne crée jamais de rôle. Dans les détails de l’alerte, `ai_server.kind` vaut `ai` ou `notebook`.
* L’alerte « Connexion depuis Internet » (une connexion ouverte depuis Internet vers un appareil) nomme le serveur dans ses éléments de preuve. Lorsque la réponse prouve qu’aucun mot de passe n’a été demandé (Ollama n’a pas de connexion et a répondu à une requête anonyme), l’alerte dit : **Serveur d’IA sans mot de passe, joignable depuis Internet**. Lorsque DENIS a nommé le serveur d’après un titre de page, elle dit « mot de passe : impossible à dire » ; pour une supposition d’après le port, elle n’ajoute rien sur un mot de passe.
* Depuis la 4.11.0, un serveur d’IA confirmé est aussi un [constat](detection-rules.md#serveurs-dia-comme-constats)
  permanent sur son appareil : `ai_server_present` (faible) et `ai_server_open` (moyen), parce que sa page d’accueil
  répond sans connexion. Une supposition d’après le port ou un titre de page seul ne crée aucun constat.
* La correction est du côté de celui qui fait tourner le serveur : faites-le écouter sur la seule adresse locale, ou placez-le derrière un proxy qui demande un mot de passe. DENIS ne modifie pas le serveur.

<!-- source-sha256: 266a3be233c1d6874b80b1a2c7432280fae301472d073b480e05fa8c3da86f25 -->
