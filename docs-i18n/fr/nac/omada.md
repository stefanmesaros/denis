# Application des mesures : TP-Link Omada

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/omada.md) fait foi.*

Pilote les clients d’un site d’un contrôleur SDN TP-Link Omada (les points d’accès, commutateurs et passerelles qu’il gère), et les lit pour la carte.

État : **n’est plus Expérimental (4.4.2).** Le 5 novembre 2026, la connexion, l’authentification, le site, les appareils, les clients et l’indicateur `blocked` propre à un client ont été essayés sur un vrai Omada Controller 5.15.24.19 avec un ER605 et un EAP110, et l’appel de blocage du contrôleur lui-même a déconnecté un client Wi-Fi en environ deux secondes. Ce que le relevé ne contient pas encore, c’est un blocage par DENIS sur un client filaire et l’effet mesuré sur son trafic (voir *Vérifié et non vérifié* ci-dessous) ; ces parties sont signalées dans cette page comme pas encore essayées. Le reste de cette page a été construit à partir de ce que TP-Link publie sur l’Open API, du fichier OpenAPI propre du contrôleur et du code d’intégrations d’autres personnes, et est vérifié contre un faux contrôleur Omada dans les propres tests de DENIS.

Usage en laboratoire : aucun. Le blocage de client est une action comme toute action validée : il lui faut l’interrupteur d’urgence (*Autoriser les administrateurs à bloquer des appareils depuis DENIS*), l’autorisation du compte et le mot de passe au moment d’Appliquer. Ce connecteur est nouveau en 4.4 et n’a pas d’ancien bouton de blocage. Tout passe par la fenêtre Réagir : un plan que vous lisez, une confirmation, une limite de temps (une heure par défaut) et une levée que DENIS effectue aussi de lui-même quand le temps est écoulé. La levée d’une action fonctionne toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour tout ce qui figure sur la liste « Ne pas toucher » et dans *Ne jamais bloquer ces adresses MAC*, et pour une adresse figurant dans une alerte `arp_conflict` ouverte (sauf si l’administrateur coche une case pour l’accepter), avant que quoi que ce soit soit envoyé. Le connecteur ajoute : un appareil que le contrôleur lui-même gère dans le site (un point d’accès, un commutateur ou la passerelle) est refusé, de même qu’un client qui a l’adresse propre du contrôleur ou l’une des adresses propres de DENIS.

## Étiquettes de preuve

Chaque affirmation sur l’interface ou le matériel de TP-Link sur cette page porte l’une de trois étiquettes :

* **documenté** : vérifié dans une page publiée par TP-Link (lue le 2 novembre 2026).
* **meilleure estimation** : de mémoire, d’une réponse de la communauté ou du code d’autrui ; non vérifié dans ce que TP-Link publie.
* **vérifié** : vérifié sur du matériel réel, avec la date. Ce qui est vérifié est listé à la fin, sous [Vérifié et non vérifié](#vérifié-et-non-vérifié) ; aucune autre ligne ne l’est.

## Ce que DENIS peut faire sur un contrôleur Omada

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (`client_block`) | `POST .../clients/{mac}/block` pour un client du site configuré (meilleure estimation), relu dans la liste des clients bloqués du contrôleur. | Il ne bloque pas une adresse, seulement un MAC. Il ne met pas fin à la session ouverte d’un client que le contrôleur ne gère pas. |
| Lever | `POST .../clients/{mac}/unblock`, seulement tant que le contrôleur liste encore le client comme bloqué. | Il ne débloque jamais un client qu’il n’a pas bloqué. |
| Quarantaine, bloquer un flux, désactiver un port, terminer une session | **Non proposé.** | Voir *Ce qui n’est pas proposé et pourquoi*. |

DENIS nomme un client par son **adresse MAC** ; une adresse IP ne peut pas désigner un client Omada, une requête qui ne nomme qu’une adresse est donc refusée. Le texte que vous avez tapé (le motif) n’est jamais envoyé au contrôleur.

## Ce qui n’est pas proposé et pourquoi

* **Terminer une session / reconnecter (Wi-Fi).** Des intégrations tierces utilisent `POST .../clients/{mac}/reconnect` (meilleure estimation). Les pages de TP-Link que DENIS a pu consulter ne le documentent pas, il n’est donc pas proposé.
* **Bloquer un flux.** Le contrôleur bloque des clients et a des règles de pare-feu de passerelle propres ; DENIS n’y écrit pas de règles.
* **Quarantaine vers un autre réseau et désactivation d’un port de commutateur.** L’Open API a des appels de commutateur et de port (meilleure estimation), mais rien ici n’a été vérifié, ils sont donc listés comme non construits.

## Bloquer un domaine : non proposé (4.5)

Omada a du **URL Filtering** (Gateway Rules et EAP Rules) dans les réglages du contrôleur (documenté dans la FAQ de TP-Link), avec des entrées de domaines génériques. DENIS n’a trouvé aucun appel Open API documenté qui crée une telle règle (meilleure estimation : aucun n’est publié), *Bloquer un domaine* n’est donc **pas proposé** sur Omada. Rien n’a été essayé. Bloquez plutôt sur un pare-feu les adresses vers lesquelles le nom se résout (*adresses seulement, peuvent changer*), ou créez vous-même la règle de filtrage d’URL dans le contrôleur.

## Configuration sur le contrôleur

1. **Une application Open API.** Dans la vue *Global* du contrôleur : *Settings → Platform Integration → Open API → Add New App* (documenté). Choisissez le mode **Client**, destiné à l’usage de système à système sans connexion d’un utilisateur (documenté). Donnez à l’application un rôle (voir *Autorisations*). Le contrôleur affiche alors le **Client ID** et le **Client Secret** (le secret derrière une icône d’œil), l’**Omada ID** et l’**Interface Access Address** (documenté).
2. **L’adresse.** Un contrôleur logiciel répond par défaut sur le port 8043 (meilleure estimation), par exemple `https://192.0.2.10:8043`. L’Open API n’est pas proposée pour un contrôleur atteint par le cloud TP-Link (documenté : l’option n’est pas affichée pour un contrôleur sur site accédé par le cloud). Saisissez l’*Interface Access Address* que le contrôleur affiche.
3. **Dans DENIS** (*Réseau → Équipements → Ajouter un connecteur → TP-Link Omada*) : **Adresse du contrôleur**, **Omada ID**, **ID client**, **secret client** (stocké scellé sous `nac.omada.client_secret`), le **Site** (nom ou identifiant), les MAC qui ne doivent jamais être bloqués, et les réglages TLS ci-dessous.

![Réseau, Équipements avec des connecteurs pour TP-Link Omada, Cisco Catalyst 9800 et MikroTik](../../../docs/img/network-equipment-connectors.png)

![La boîte de dialogue du connecteur TP-Link Omada : adresse, Omada ID, ID client, secret, site et l’option de lecture seule](../../../docs/img/equipment-omada.png)

## Autorisations

L’application doit pouvoir lire les sites, les appareils et les clients, et bloquer et débloquer les clients. Savoir si un rôle de niveau lecteur peut faire les lectures, et quel rôle peut bloquer, est **meilleure estimation** : une intégration tierce rapporte qu’une application en lecture seule ne peut pas piloter les appareils. Si *Tester la connexion* réussit mais qu’un blocage est refusé avec HTTP 403, donnez à l’application un rôle qui peut gérer les clients.

## TLS

* **Certificat épinglé (recommandé).** Un contrôleur logiciel a généralement un certificat auto-signé. Laissez *Vérifier le certificat TLS* coché et collez le certificat du contrôleur (PEM) dans *Certificat épinglé du contrôleur* ; il n’est alors approuvé que si c’est celui-là.
* **Vérification désactivée.** Décochez *Vérifier le certificat TLS* pour un laboratoire. La connexion est chiffrée mais non authentifiée.

Les redirections ne sont jamais suivies : le secret ne voyage que vers l’adresse des réglages. Changer l’adresse, les réglages TLS ou le certificat épinglé alors que le secret enregistré est conservé demande votre mot de passe DENIS (la même règle que pour tous les connecteurs).

## Comment DENIS se connecte

DENIS se connecte comme l’application avec le flux OAuth2 des identifiants client : `POST /openapi/authorize/token?grant_type=client_credentials` avec le corps JSON `{omadacId, client_id, client_secret}` (meilleure estimation : une réponse de la communauté TP-Link), et envoie le jeton d’accès dans l’en-tête `Authorization: AccessToken=<token>` (documenté : l’article d’assistance de TP-Link dit que le préfixe doit être `AccessToken=`). La réponse est une enveloppe `{errorCode, msg, result}` ; `errorCode` 0 est une réussite et `-44106` signifie « identifiant ou secret client non valide » (meilleure estimation). Le jeton ne vit qu’en mémoire, est partagé par tous les appels de ce connecteur, est renouvelé quand le contrôleur dit qu’il a expiré (erreur `-44112`/`-44113` ou HTTP 401, meilleure estimation), et n’est jamais écrit dans le magasin, le registre ou l’audit.

## Ce que DENIS demande au contrôleur

| Appel | Pourquoi | Étiquette |
|---|---|---|
| `GET /api/info` (sans authentification) | Comparer l’`omadacId` du contrôleur avec l’Omada ID des réglages ; lire sa version. Un contrôleur qui ne répond pas est testé sans la comparaison. | meilleure estimation |
| `GET /openapi/v1/{omadacId}/sites` | Trouver le site par nom ou identifiant. Deux sites de même nom sont refusés. | meilleure estimation |
| `GET .../sites/{siteId}/devices` | Les appareils gérés, pour que DENIS n’en bloque jamais un. | meilleure estimation |
| `POST /openapi/v2/{omadacId}/sites/{siteId}/clients` avec `{page, pageSize, scope, filters}` | La liste de clients v2 (une interrogation, pas une modification) : `scope` 0 tous les clients, 3 clients bloqués. DENIS lit jusqu’à 10 pages de 1000. | meilleure estimation |
| `POST .../clients/{mac}/block`, `.../unblock` | Les seules modifications. Le MAC est écrit comme le contrôleur le liste (`AA-BB-CC-DD-EE-FF`). | meilleure estimation |

**Le blocage est vérifié en le relisant.** Avec la liste de clients v2, DENIS lit la liste des clients bloqués (`scope` 3). Un contrôleur sans cette liste (le contrôleur 5.15.24.19 y répond par HTTP 404, **vérifié** le 5 novembre 2026) est vérifié par l’enregistrement propre du client, `GET .../clients/{mac}`, dont le fichier OpenAPI du contrôleur liste l’indicateur `blocked` (**documenté** ; DENIS le lit de la même façon avant et après la modification). Si ni l’un ni l’autre n’est disponible, ou si l’enregistrement ne porte pas l’indicateur, DENIS refuse de bloquer. Un client que le contrôleur bloque déjà est refusé (DENIS ne reprend pas un blocage qu’il n’a pas fait), de même qu’un client que le contrôleur ne connaît pas.

## Tester la connexion

*Tester la connexion* se connecte, compare l’Omada ID, trouve le site, compte les appareils gérés et les clients bloqués, et **n’écrit rien**. Les seuls `POST` qu’il envoie sont l’authentification et l’interrogation de la liste des clients.

**Un contrôleur qui compte plus qu’il ne liste (4.11.0).** Certaines listes arrivent avec un total supérieur au nombre de lignes que donne le
contrôleur (meilleure estimation : des lignes que l’application ne peut pas voir). DENIS vérifie un blocage par
rapport aux appareils que le contrôleur liste et ne peut pas reconnaître ceux qui manquent comme propres au
contrôleur. Depuis la 4.11, l’aperçu le dit par un avertissement qu’une personne doit confirmer, et rien d’automatique
ne bloque un client sur un tel contrôleur. *Tester la connexion* donne les deux nombres. Mettez vos points d’accès,
commutateurs et passerelles dans *Ne jamais bloquer ces adresses MAC*. Une levée n’est pas concernée. Une liste
d’appareils plus longue que ce que DENIS lit (10 pages) fait toujours refuser le blocage, tout comme une liste de
clients bloqués
plus courte que son total (comme avant), parce que le blocage ne pourrait pas être relu.

## Lecture des clients (facultatif)

Avec *Lire les clients et appareils que ce contrôleur voit (lecture seule)* coché, DENIS liste les clients du site (MAC, adresse, nom, Wi-Fi ou filaire, SSID, signal, VLAN, point d’accès ou commutateur et port) et les appareils gérés sur la carte et les pages d’appareils, toutes les trois minutes, avec des attentes croissantes après un échec. Il ne modifie jamais rien sur le contrôleur ; les requêtes sont l’authentification, les `GET` ci-dessus et les deux interrogations de liste. Les listes sont bornées (5000 clients, 1000 appareils, 10 pages) et une liste coupée par une borne est marquée partielle. Le parent de chaque appareil géré (sa liaison montante) vient du `uplinkDeviceMac` et du `uplinkDevicePort` de la liste des appareils ou, quand ils sont absents, de `POST .../devices/uplink-info` avec `{deviceMacs}` (meilleure estimation) ; un parent que le contrôleur ne nomme pas reste inconnu. Le `lastSeen` d’un client est lu comme des millisecondes quand il est très grand et comme des secondes sinon (meilleure estimation). Un contrôleur sans la liste v2 est lu avec `GET .../clients` (les clients en ligne ; meilleure estimation).

## Quand le contrôleur ne renvoie plus un client bloqué (4.5)

Un contrôleur sans la liste de clients v2 (5.15.24.19) est interrogé sur l’enregistrement propre d’un client. Un client bloqué que le
contrôleur ne renvoie pas (errorCode -41011, un client hors ligne qu’il a fait sortir par ancienneté) n’est pas une lecture du blocage : la vérification horaire
garde l’action en vigueur, et la levée demande quand même au contrôleur de le débloquer (une réponse disant que le client
n’existe pas compte comme plus rien à débloquer). Une ligne dont l’enregistrement n’a pas le site ou le client dit de débloquer le client dans
le contrôleur et de marquer l’action comme résolue. Un blocage d’une adresse MAC privée (aléatoire) dit dans le plan que
l’appareil peut revenir avec une autre.

## Ce que DENIS enregistre

La ligne du registre est écrite avant tout changement (`unconfirmed`), l’entrée d’audit avant que le connecteur soit touché, et chaque requête qui change quelque chose est une étape. La ligne contient le MAC, l’adresse du contrôleur et le site, les données d’annulation contiennent l’identifiant du site et l’écriture du MAC par le contrôleur. Une levée ou une fin automatique ne débloque que tant que le contrôleur liste encore le client comme bloqué ; si un administrateur l’a débloqué à la main, DENIS n’écrit rien et enregistre une étape sautée. DENIS ne crée aucun objet sur le contrôleur, il n’y a donc rien à trouver ou à nettoyer comme orphelin.

## Tout retirer à la main

Dans le contrôleur, *Clients* : trouvez le client et choisissez *Unblock* (ou retirez-le de la liste des bloqués).

## Vérifié et non vérifié

* **documenté** : l’Open API existe avec un mode Client pour l’usage de système à système ; l’application est créée sous *Settings → Platform Integration → Open API* ; le contrôleur affiche Client ID, Client Secret, Omada ID et Interface Access Address ; l’en-tête `Authorization` a besoin du préfixe `AccessToken=` (article d’assistance TP-Link 109315). La référence avec chaque chemin et corps est servie par le contrôleur lui-même (*Online API Document* dans le même menu) et n’est pas sur une page publique, **aucun des chemins n’a donc pu y être vérifié**.
* **meilleure estimation** : tout le reste ci-dessus : l’appel de jeton et son corps, les champs de réponse, les codes d’erreur, chaque chemin, la liste de clients v2 avec `scope`, l’écriture du MAC, la page d’identité du contrôleur, les noms de champs des appareils et des clients, le port 8043, les rôles. Sources : un fil de la communauté TP-Link sur l’appel de jeton, et le code de deux intégrations tierces (une intégration Home Assistant et un serveur MCP pour Omada), lus le 2 novembre 2026.
* **vérifié**, le 5 novembre 2026, TP-Link Omada Controller 5.15.24.19 (logiciel, Docker) avec un ER605 v2.30 (micrologiciel 2.4.5) et un EAP110(EU) v4.0 (micrologiciel 5.1.2) : la page d’identité du contrôleur (`/api/info`, `omadacId`, `controllerVer`), l’authentification (identifiants client) et l’en-tête `AccessToken=`, la liste des sites, le test de connexion, la lecture des appareils et des clients (la liste de clients v1, parce que ce contrôleur répond à la liste v2 par 404), un client Wi-Fi avec son adresse, son SSID et son point d’accès. **Pas encore vérifié sur ce contrôleur :** le blocage et la levée eux-mêmes, l’effet sur le trafic, un client filaire.
* **Vérifié contre un faux contrôleur local en TLS, dans la suite de tests** : l’authentification et son en-tête, une seule authentification partagée par tous les appels, un jeton renouvelé après expiration (erreur et HTTP 401), un mauvais secret, une redirection de l’authentification qui n’est pas suivie, le site par nom ou identifiant, la pagination, les refus qui ne doivent rien envoyer (un appareil géré, l’adresse propre du contrôleur, un MAC protégé, un client déjà bloqué, un client inconnu, un contrôleur sans la liste v2), le blocage avec sa relecture, la levée (aussi quand le client a été débloqué à la main), un contrôleur qui dit non, une réponse perdue après la modification, et le fait que le secret n’est dans aucun chemin, ligne ou étape.

## Quel matériel le vérifierait

Un contrôleur Omada de n’importe quel type (un contrôleur logiciel sur un PC, ou un contrôleur matériel OC200/OC300) avec un point d’accès (un EAP) et un client dessus. Ensuite : *Tester la connexion* ; bloquer et lever un client Wi-Fi par MAC avec du trafic en cours (le client perd-il sa connexion, et à quelle vitesse) ; bloquer un client filaire derrière un commutateur Omada ; vérifier que la liste des clients bloqués correspond ; vérifier ce qu’un rôle avec moins d’autorisations peut faire.

## Limites

* Un site par connecteur. Un contrôleur avec plusieurs sites a besoin d’un connecteur par site.
* Un MAC uniquement ; pas d’adresse IP, pas de flux, pas de quarantaine.
* La vitesse à laquelle le contrôleur coupe un client bloqué, et le fait qu’un client filaire derrière un commutateur non administrable soit coupé ou non, ne sont pas connus.
* Les clients qui n’apparaissent pas dans la liste de clients du contrôleur ne peuvent pas être bloqués. Un client qui vient de se connecter peut mettre un moment à apparaître : attendez un peu, puis choisissez *Vérifier à nouveau* dans le plan.

## Modifications de configuration (4.6.0, Expérimental)

Désactivé tant que vous ne cochez pas *Me prévenir quand une modification est enregistrée dans le journal d’audit de ce site (Expérimental)* pour ce connecteur. Toutes les
15 minutes, DENIS lit l’entrée la plus récente du journal d’audit du site (`GET /openapi/v1/{omadacId}/sites/{siteId}/audit-logs?page=1&pageSize=1`)
avec l’application Open API du connecteur (GET uniquement, rien n’est écrit) et n’en retient que l’heure. Il dit **qu’une modification a été
enregistrée dans le journal d’audit du contrôleur pour ce site**, jamais ce qui a changé ni qui l’a fait : le texte de l’entrée, ses anciennes et
nouvelles valeurs et le nom de la personne sont abandonnés sans être lus. Le journal d’audit global du contrôleur n’est pas utilisé (il bouge à chaque
connexion web). Les propres blocages et déblocages de DENIS sont écrits dans le même journal du site et sont marqués comme ceux de DENIS. La durée pendant laquelle
le contrôleur conserve son journal d’audit n’a pas été mesurée ; un journal élagué ou effacé est un nouveau point de départ, jamais une
modification. Mesuré sur un contrôleur logiciel Omada avec un ER605 et un EAP110 (vérifié ; la version du contrôleur n’a pas été
relevée) ; détails, limites et ce qui reste ouvert : [Modifications de configuration](../config-changes.md#omada--le-journal-daudit-du-site).

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Omada ID** : affiché à côté de l’application Open API sur le contrôleur (Settings, Platform Integration, Open API).
- **Site (nom ou identifiant)** : le seul site du contrôleur sur lequel agit ce connecteur.
- **Ne jamais bloquer ces adresses MAC** : listez DENIS lui-même, votre passerelle, le contrôleur et tout appareil qui ne doit jamais être coupé. Un point d’accès, un commutateur ou une passerelle gérés du site sont de toute façon refusés.
- **Lire les clients et les appareils que ce contrôleur voit** : lecture seule. Activé par défaut pour un nouveau connecteur. Un connecteur créé avant la 4.3 ne lit les clients qu’après qu’un administrateur a coché ceci.
- **Me prévenir quand une modification est enregistrée dans le journal d’audit de ce site (Expérimental)** (4.6.0) : désactivé par défaut. Lecture seule : toutes les 15 minutes, DENIS ne lit que l’heure de l’entrée la plus récente du journal d’audit du site, avec la même application Open API, et dit quand une nouvelle entrée est apparue. Il ne conserve jamais ce que dit l’entrée, ses anciennes ou nouvelles valeurs ni qui l’a faite. Les propres blocages et déblocages de DENIS sont écrits dans le même journal et sont marqués comme ceux de DENIS. Voir [Modifications de configuration](../config-changes.md#omada--le-journal-daudit-du-site).

## 4.6.2 : un client que le contrôleur ne connaît plus

Documenté à partir du code ; non essayé sur un contrôleur. Une levée d’un client dont le contrôleur ne répond plus l’enregistrement
(un client hors ligne peut encore être bloqué) est « impossible à dire », jamais « levée » : DENIS demande quand même au contrôleur de le débloquer,
et quand le contrôleur répond qu’il ne connaît pas le client, l’action reste ouverte avec la phrase *Le contrôleur Omada
n’a plus aucun enregistrement de ce client*. Vérifiez les clients bloqués dans le contrôleur et marquez l’action comme résolue
à la main. Une réponse d’enregistrement de client qui n’est pas un enregistrement est une erreur, jamais « client inconnu ».

<!-- source-sha256: 0d4a08c2e23f5d512599d300be8b6cb0918c09c21097056a7e52eb63fcb17440 -->
