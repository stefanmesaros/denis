# Application des mesures : contrôleur sans fil Cisco Catalyst 9800 (WLC)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/ciscowlc.md) fait foi.*

Lit les clients et les points d’accès d’un contrôleur sans fil Cisco Catalyst 9800 (IOS XE) pour la carte, et peut mettre fin à la session d’un client sans fil. Il ne bloque **pas** un client durablement : pour cela, refusez le client dans la politique du serveur qui l’authentifie (RADIUS), ou bloquez-le sur un pare-feu. Le [connecteur RADIUS CoA](radius_coa.md) met lui aussi fin à une session ; il ne tient pas un client à l’écart.

État : **Expérimental.** Rien ici n’est listé comme validé sur du matériel (voir [Validation de l’application des mesures](validation.md)).

Usage en laboratoire : mettre fin à une session n’est autorisé que tant qu’un administrateur a activé à la fois *Autoriser les connecteurs expérimentaux (usage en laboratoire)* et *Autoriser les actions expérimentales (usage en laboratoire)* sous *Réglages → Politique de réponse*. Ce connecteur est nouveau en 4.4 et n’a pas d’ancien bouton de blocage. Tout passe par la fenêtre Réagir : un plan que vous lisez, une confirmation et un enregistrement dans le registre. Mettre fin à une session ne laisse rien à rendre, la lever n’écrit donc rien.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour tout ce qui figure sur la liste « Ne pas toucher » et dans *N’agir jamais sur ces adresses MAC*, et pour une adresse figurant dans une alerte `arp_conflict` ouverte (sauf si l’administrateur coche une case pour l’accepter), avant que quoi que ce soit soit envoyé. Le connecteur ajoute : un point d’accès du contrôleur est refusé, de même qu’un client qui n’est pas montré comme un client sans fil (clients filaires et guest-LAN), un client que le contrôleur ne liste pas, et un client qui a l’adresse propre du contrôleur ou l’une des adresses propres de DENIS.

## Étiquettes de preuve

Chaque affirmation sur l’interface ou le matériel de Cisco sur cette page porte l’une de trois étiquettes :

* **documenté** : vérifié dans une page ou un fichier publié par Cisco (lu le 2 novembre 2026) : les fichiers YANG publics `vendor/cisco/xe/17151` du dépôt YangModels, et le chapitre RESTCONF du *Programmability Configuration Guide, Cisco IOS XE 17.18.x*.
* **meilleure estimation** : de mémoire, de retours de terrain ou du code d’autrui ; non vérifié dans ce que Cisco publie.
* **vérifié** : vérifié sur du matériel réel, avec la date. **Rien dans ce connecteur n’est encore vérifié.**

## Ce que DENIS peut faire sur un Catalyst 9800

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Terminer les sessions** (`client_delete`) | Un seul appel RESTCONF, `POST /restconf/operations/Cisco-IOS-XE-wireless-client-rpc:apf-ms-delete-all` avec le MAC du client (l’appel est documenté, la forme de son URL et son corps sont meilleure estimation). Puis il regarde la table des clients une fois. | Ce n’est pas un blocage. Le client peut se reconnecter aussitôt, et beaucoup le font. Il ne touche pas à la configuration du contrôleur. |
| Bloquer l’appareil, bloquer un flux, quarantaine, désactiver un port | **Non proposé.** | Voir *Ce qui n’est pas proposé et pourquoi*. |

DENIS nomme un client par son **adresse MAC** ; une adresse IP est refusée. Le texte que vous avez tapé (le motif) n’est jamais envoyé au contrôleur.

Après l’appel, DENIS lit une fois l’entrée du client dans la table des clients (après environ 3 secondes) et enregistre l’une de trois notes : le contrôleur ne liste plus le client, le client est de nouveau connecté (dit clairement comme normal pour beaucoup d’appareils), ou la table n’a pas pu être lue. Aucune des trois ne change le résultat : l’appel a été accepté.

## Ce qui n’est pas proposé et pourquoi

* **Un blocage durable.** Sur un Catalyst 9800, un blocage durable par MAC est une modification de la configuration du contrôleur (une entrée d’exclusion ou de refus enregistrée avec la configuration en cours) ; le seul appel par client que Cisco publie dans les modèles que DENIS a vérifiés est la suppression ci-dessus. DENIS n’écrit pas de configuration de contrôleur. **Pour tenir un client à l’écart, définissez sur le serveur RADIUS une politique qui le rejette, ou bloquez-le sur un pare-feu.** Le [connecteur RADIUS CoA](radius_coa.md) met seulement fin à la session en cours (le 9800 accepte le Disconnect de la RFC 5176 d’un client dynamic-author configuré : meilleure estimation) ; sans cette politique, le client peut se reconnecter aussitôt.
* **La CLI.** `clear wireless client mac-address <mac>` existe comme commande, mais DENIS ne construit jamais de ligne de commande ni n’envoie de texte à un shell : sans appel dans les modèles, une fonction n’est pas construite. Sur IOS XE antérieur à 17.14, la RPC n’est pas dans les modèles publics (documenté : la révision 2024-03-01 du module, version 1.3.0, « Added RPC for client deauthentication », apparaît d’abord dans les fichiers 17.14.1), ces contrôleurs sont donc lus mais non déconnectés, et *Tester la connexion* le dit.
* **Quarantaine, flux, ports.** DENIS ne modifie pas le VLAN ni la politique d’un client sur le contrôleur, n’y écrit aucune règle, et un contrôleur sans fil n’a pas de port de commutateur à couper par son intermédiaire.

## Configuration sur le contrôleur

Activez RESTCONF en HTTPS avec authentification locale et créez un utilisateur dédié :

```
aaa new-model
aaa authentication login default local
aaa authorization exec default local
username denis-wlc privilege 15 secret <a long password>
restconf
ip http secure-server
ip http authentication local
```

* `restconf` et `ip http secure-server` sont **documenté**. AAA est **documenté** comme requis pour RESTCONF (le guide montre `aaa new-model`, `aaa authentication login default ... local` et `aaa authorization exec default ... local`). `ip http authentication local` est **meilleure estimation** (il apparaît dans des configurations de terrain, pas sur la page du guide).
* **Niveau de privilège.** Le guide mentionne des utilisateurs « defined with privilege level 15 access » (documenté) et ne montre aucune façon de lire les données sans fil avec moins. Savoir si un **utilisateur en lecture seule** (par exemple `privilege 1`, ou le privilège 15 limité par l’autorisation de commandes ou un rôle) peut lire les données opérationnelles sans fil par RESTCONF est **meilleure estimation** : essayez d’abord `privilege 1`, et si *Tester la connexion* répond HTTP 401 ou 403, l’utilisateur a besoin de plus. DENIS lui-même ne fait que lire (`GET`) et envoie le seul `POST` décrit ci-dessus, mais le compte que vous créez peut faire tout ce que son privilège autorise, donnez-lui donc un long mot de passe, ne l’utilisez pour rien d’autre et limitez qui peut atteindre le serveur HTTPS, par exemple avec une liste d’accès sur le serveur HTTP (`ip http access-class`, meilleure estimation pour la syntaxe exacte de votre version).
* L’adresse est `https://<controller>` (port 443). RESTCONF est servi sous `/restconf` (documenté).
* Un nouveau connecteur lit les clients par défaut ; voir *Lecture des clients* ci-dessous.

Dans DENIS (*Réseau → Équipements → Ajouter un connecteur → Contrôleur sans fil Cisco Catalyst 9800 (WLC)*) : **Adresse du contrôleur**, **Nom d’utilisateur**, **Mot de passe** (stocké scellé sous `nac.cisco_wlc.password`), les MAC qui ne doivent jamais être touchés, et les réglages TLS ci-dessous.

## TLS

* **Certificat épinglé (recommandé).** Le certificat du contrôleur est souvent auto-signé. Laissez *Vérifier le certificat TLS* coché et collez le certificat du contrôleur (PEM) dans *Certificat épinglé du contrôleur* ; il n’est alors approuvé que si c’est celui-là.
* **Vérification désactivée.** Décochez *Vérifier le certificat TLS* pour un laboratoire. La connexion est chiffrée mais non authentifiée.

Les redirections ne sont jamais suivies : le mot de passe ne voyage que vers l’adresse des réglages. Changer l’adresse, les réglages TLS ou le certificat épinglé alors que le mot de passe enregistré est conservé demande votre mot de passe DENIS (la même règle que pour tous les connecteurs).

## Comment DENIS se connecte

HTTP Basic sur chaque requête (`Authorization: Basic base64(user:password)`), rien n’est conservé entre les appels, JSON dans les deux sens (`Accept` et `Content-Type: application/yang-data+json`, documenté). Le mot de passe n’est jamais écrit dans le magasin, le registre ou l’audit.

## Ce que DENIS demande au contrôleur

Toutes les lectures sont des `GET /restconf/data/<module>:<container>/<list>` (racine et type de média documenté). Les noms des modules et des feuilles sont **documenté** (les fichiers YANG publics) ; le fait que le contrôleur les serve à l’utilisateur configuré sous la forme JSON RESTCONF habituelle est **meilleure estimation**.

| Données | Pourquoi | Étiquette |
|---|---|---|
| `Cisco-IOS-XE-wireless-access-point-oper` : `ap-name-mac-map` (`wtp-name`, `wtp-mac`, `eth-mac`) | Les points d’accès, leurs MAC radio et Ethernet ; DENIS n’agit jamais sur eux. | documenté |
| même module : `capwap-data` (`wtp-mac`, `name`, `wtp-ip`, `ap-state`, `device-detail/static-info/ap-models/model`) | Nom, adresse, modèle de chaque point d’accès. | documenté |
| même module : `lldp-neigh` (`wtp-mac`, `neigh-mac`, `port-id`) | Le commutateur et le port auxquels un point d’accès est branché. | documenté (sens de `neigh-mac` : meilleure estimation) |
| `Cisco-IOS-XE-wireless-client-oper` : `common-oper-data` (`client-mac`, `ap-name`, `client-type`, `co-state`, `username`) | Les clients, leur point d’accès et leur état. | documenté |
| même module : `dot11-oper-data` (`vap-ssid`, `ap-mac-address`), `traffic-stats` (`most-recent-rssi`), `policy-data` (`res-vlan-id`), `sisf-db-mac` (`ipv4-binding/ip-key/ip-addr`) | SSID, signal, VLAN et adresse d’un client. | documenté |
| `Cisco-IOS-XE-native:native/version`, `/hostname` | La version et le nom d’hôte pour *Tester la connexion* et la version affichée. Facultatif : un utilisateur qui ne peut pas les lire fonctionne quand même. | meilleure estimation |
| `POST /restconf/operations/Cisco-IOS-XE-wireless-client-rpc:apf-ms-delete-all` | La seule modification (voir ci-dessus). | RPC et entrées documenté, forme de l’URL et réponse 204 meilleure estimation |

Une liste est lue avec le sélecteur `fields` documenté là où la réponse serait grande ; un contrôleur qui répond HTTP 400 est interrogé de nouveau sans lui. Les paramètres de requête `offset` et `limit` **ne sont pas documentés** pour IOS XE et ne sont pas utilisés : une liste est lue en une seule requête, limitée à 16 Mo et à 6000 lignes, et une liste coupée par une limite est une lecture partielle, jamais une supposition.

## Tester la connexion

*Tester la connexion* lit la liste des points d’accès, la liste des clients et, si l’utilisateur le peut, la version et le nom d’hôte. Il **n’écrit rien** (il n’envoie que des `GET`). Il dit si la version est antérieure à 17.14.

## Lecture des clients (facultatif)

Avec *Lire les clients et les appareils que ce contrôleur voit (lecture seule, expérimental)* coché, DENIS liste les clients du contrôleur (MAC, adresse, Wi-Fi ou filaire, SSID, signal, VLAN, point d’accès) et les points d’accès (nom, modèle, adresse) sur la carte et les pages d’appareils, toutes les deux minutes, avec des attentes croissantes après un échec. Il ne modifie jamais rien sur le contrôleur. Les listes sont bornées (5000 clients, 1000 points d’accès) et une liste coupée par une borne ou refusée est marquée partielle. Une liste de détails que l’utilisateur ne peut pas lire (signal, VLAN, adresse) laisse ce détail de côté.

* **Liaison montante d’un point d’accès.** DENIS ne dessine un point d’accès sous le commutateur que lorsque le point d’accès le signale dans sa table de voisins **LLDP** (`lldp-neigh`) : le MAC du voisin et son port. La table CDP (`cdp-cache-data`) nomme un voisin par son identifiant d’appareil et son adresse, pas par son MAC, elle n’est donc pas utilisée. Un point d’accès a besoin du LLDP activé (meilleure estimation : dans son profil AP join) et d’un commutateur qui l’envoie. Un point d’accès qui ne signale aucun voisin n’a pas de liaison montante ; DENIS n’en devine pas. Le parent de chaque point d’accès est le contrôleur lui-même.
* Le MAC du point d’accès est son MAC **Ethernet** tiré de `ap-name-mac-map` là où le contrôleur le donne (l’adresse que le point d’accès montre sur le câble), sinon son MAC radio.

## Ce que DENIS enregistre

La ligne du registre est écrite avant tout changement (`unconfirmed`), l’entrée d’audit avant que le connecteur soit touché, et l’appel est une étape avec la note ultérieure sur la table des clients. La ligne contient le MAC et l’adresse du contrôleur. DENIS ne crée aucun objet sur le contrôleur, il n’y a donc rien à trouver ou à nettoyer comme orphelin.

## Tout retirer à la main

DENIS ne crée rien sur le contrôleur. Retirez l’utilisateur que vous avez créé et, si vous n’avez plus besoin de RESTCONF, `no restconf`.

## Vérifié et non vérifié

* **documenté** : la racine RESTCONF et le type de média JSON ; `restconf` et `ip http secure-server` ; AAA comme exigence ; les paramètres `fields` et `depth` ; les modèles, listes et feuilles du tableau ci-dessus ; la RPC `apf-ms-delete-all` avec ses entrées (`mac-addr`, `ip-addr` ou `user-name`, et `zone-id`), et le fait qu’elle est dans les modèles à partir des fichiers 17.14.1.
* **meilleure estimation** : `ip http authentication local` ; le fait qu’un utilisateur de privilège 1 (lecture seule) peut lire les données sans fil ; l’URL, le corps et la réponse exacts de l’appel RPC ; que `native/version` et `native/hostname` sont lisibles ; que le sélecteur `fields` avec ces chemins est respecté ; le sens de `neigh-mac` ; que les voisins CDP et LLDP sont présents quand les points d’accès les ont activés ; le comportement de `ip http access-class`.
* **vérifié** : rien. Aucun vrai Catalyst 9800 n’a été utilisé.
* **Vérifié contre un faux contrôleur local en TLS, dans la suite de tests** : la connexion Basic sur chaque requête, un mauvais mot de passe, une redirection qui n’est pas suivie, un sélecteur `fields` refusé, une liste manquante, vide, interdite, hostile ou trop longue, la lecture des clients, des points d’accès et de la liaison montante LLDP, les refus qui ne doivent rien envoyer (un point d’accès, un client filaire, un client inconnu, l’adresse propre du contrôleur, un MAC protégé, une adresse IP), la déconnexion avec sa note sur la table des clients, un contrôleur sans l’appel, un contrôleur qui dit non, une réponse perdue, et le fait que le mot de passe n’est dans aucun chemin, ligne ou étape.

## Quel matériel le vérifierait

Un Catalyst 9800 (une machine virtuelle 9800-CL suffit pour les modèles et la connexion ; **les clients et les voisins des points d’accès nécessitent un vrai point d’accès et un client**, par exemple un point d’accès de la série Catalyst 9100 et un téléphone) sous IOS XE 17.14 ou ultérieur. Ensuite : *Tester la connexion* avec un utilisateur en lecture seule et avec un utilisateur de privilège 15 ; lire les clients et les points d’accès et comparer avec la vue du contrôleur ; vérifier la liaison montante LLDP avec LLDP activé et désactivé ; mettre fin à la session d’un client Wi-Fi et regarder s’il se reconnecte ; l’essayer sur une version IOS XE antérieure à 17.14 ; vérifier le connecteur RADIUS CoA contre le même contrôleur pour le blocage durable.

## Limites

* Mettre fin à une session uniquement ; pas de blocage durable, pas d’adresse IP, pas de flux, pas de quarantaine.
* Un client qui se reconnecte aussitôt est normal ; mettre fin à sa session n’est pas un moyen de le tenir à l’écart.
* Clients sans fil uniquement. Les clients filaires et guest-LAN sont refusés.
* Un contrôleur sous IOS XE antérieur à 17.14 est lu mais non déconnecté.
* Un contrôleur par connecteur. Une paire à haute disponibilité est atteinte par son adresse de gestion ; ce qui se passe lors d’un basculement pendant une lecture n’est pas connu.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom d’utilisateur** : un utilisateur local du contrôleur ; ne lui donnez que les droits nécessaires.
- **N’agir jamais sur ces adresses MAC** : listez DENIS lui-même, votre passerelle, le contrôleur et tout appareil qui ne doit jamais être coupé. Un point d’accès du contrôleur est de toute façon refusé.
- **Lire les clients et les appareils que ce contrôleur voit** : lecture seule. Activé par défaut pour un nouveau connecteur. Un connecteur créé avant la 4.3 ne lit les clients qu’après qu’un administrateur a coché ceci.

## 4.6.2 : réponses qui ne peuvent pas être lues

Documenté à partir du code ; non essayé sur un contrôleur. Une réponse 200 qui n’est pas du JSON, ou pas un objet contenant la liste,
est une erreur : la vérification des points d’accès refuse au lieu de lire « aucun point d’accès », et le regard après la déconnexion dit que
la table n’a pas pu être lue au lieu de « le client est parti ».

<!-- source-sha256: fb2e15e25a387dbe11448c6e3165c76ffa2ee9df2a7f55d7f99c5254f6210895 -->
