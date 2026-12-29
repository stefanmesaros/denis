# Application des mesures : Cisco Meraki

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/meraki.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la documentation publiée de l’API Dashboard de Meraki et vérifié contre un faux Dashboard dans les propres tests de DENIS. Rien ici n’est listé comme validé, ni sur du matériel ni dans un bac à sable.

Vérifications en lecture seule contre un vrai Dashboard (bac à sable Cisco DevNet Meraki, 2 décembre 2026, DENIS 4.6.2) : *Tester la connexion*, la vérification du réseau et de l’organisation, la liste des stratégies de groupe et les listes d’appareils et de clients ont été vérifiées. Les refus pour un client inconnu, un identifiant de réseau erroné, un identifiant d’organisation erroné, une stratégie de groupe manquante, une adresse IP à la place d’un MAC et un port trunk ont aussi été vérifiés. **Aucune action de blocage, de quarantaine ou de port n’a été exécutée.** Le bac à sable n’avait aucun client, et chaque port de commutateur était un trunk que le compte du bac à sable ne pouvait pas modifier. Bloquer l’appareil, Quarantaine et Désactiver le port restent Expérimentaux. Voir *Ce qui est vérifié* ci-dessous.

Usage en laboratoire : le blocage de client (l’action d’avant la 4.1) n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. Les actions nouvelles en 4.1 (quarantaine par stratégie de groupe, coupure d’un port de commutateur) exigent en plus *Autoriser les actions expérimentales (usage en laboratoire)*. La levée d’une action fonctionne toujours.

En plus des refus propres à ce connecteur, toute action passant par lui passe par les garde-fous communs de DENIS avant que quoi que ce soit soit envoyé : les adresses de boucle locale, non spécifiées, de diffusion et de multidiffusion, DENIS lui-même, la passerelle, et une adresse ou un MAC figurant dans une alerte `arp_conflict` ouverte sont refusés, et une liste que DENIS ne peut pas lire refuse l’action.

## Les trois options de Meraki

Meraki donne à DENIS trois façons différentes d’agir, et elles ne sont pas équivalentes. DENIS utilise les deux premières et n’utilise délibérément pas la troisième.

| Option | Utilisée pour | Ce que DENIS écrit | Ce qu’elle ne fait pas |
|---|---|---|---|
| **1. Politique de client** `Blocked` | **Bloquer l’appareil** | `PUT /networks/{id}/clients/{mac}/policy` avec `devicePolicy = "Blocked"`. La politique qu’avait le client (y compris un identifiant de stratégie de groupe) est enregistrée et remise quand l’action se termine. | Elle bloque par adresse MAC, pas par adresse IP. Elle ne coupe pas une connexion déjà ouverte sur toutes les gammes de produits (voir ci-dessous). |
| **2. Stratégie de groupe** | **Quarantaine** | Le même point de terminaison avec `devicePolicy = "Group policy"` et le `groupPolicyId` de la stratégie de groupe que **vous** avez créée pour la quarantaine. La politique précédente est remise quand l’action se termine. | Elle ne crée ni ne modifie jamais une stratégie de groupe. Ce que la stratégie de groupe autorise relève de votre propre définition, et DENIS ne le vérifie pas. Un client bloqué est refusé (le déplacer en quarantaine relâcherait le blocage). |
| **3. Règles de pare-feu de couche 3 du MX** | rien | rien | **Non construit, ni pour un blocage de flux ni pour un blocage d’hôte.** `PUT .../appliance/firewall/l3FirewallRules` remplace toute la liste de règles en un seul appel sans numéro de révision. Deux auteurs d’écriture perdent mutuellement leurs règles, et une liste qui sort fausse peut enfermer le réseau dehors. DENIS devrait lire la liste entière, ajouter une règle étiquetée et réécrire la liste entière, et rien dans l’API ne lui permet de refuser quand la liste a changé entre-temps. Un blocage d’hôte par une règle de refus `/32` a été envisagé puis écarté pour la même raison. |

Deux choses de plus, toutes deux sur les **commutateurs MS** :

| Action | Ce que DENIS écrit | Ce qu’elle ne fait pas |
|---|---|---|
| **Désactiver le port** | `PUT /devices/{serial}/switch/ports/{portId}` avec `enabled = false` sur un port d’un commutateur MS du réseau configuré, puis relit le port. Levé avec `enabled = true`, seulement quand le port est toujours coupé et que le commutateur est toujours dans le réseau où il a été coupé (4.10.1 ; sinon une personne vérifie le port et marque l’action comme *résolue à la main*). | Jamais une liaison montante (le port par lequel le Dashboard atteint le commutateur), un trunk, un membre d’agrégation de liens, un port avec un voisin LLDP ou CDP, ou un port dont DENIS ne peut pas montrer que c’est un simple port d’accès. Il est aussi refusé quand le port est déjà désactivé. |
| Quarantaine par VLAN (`access_vlan`) | Non construit dans cette version. | |
| Terminer les sessions | Pas disponible : Meraki ne documente aucun moyen de mettre fin à une session sur un MX ou un MS. | |

Un blocage de flux (une règle de refus pour deux hôtes) est **non pris en charge** sur Meraki, pour la raison de l’option 3. Il est affiché grisé avec cette raison.

## Configuration

1. **Clé d’API.** Dans le Dashboard, créez une clé d’API pour un **compte administrateur dédié** (Organization → Settings → Dashboard API access, puis le profil de l’utilisateur → API access). Le rôle est *Network admin* (lecture et écriture) sur le seul réseau que DENIS gère. *Read-only* suffit pour tester et lire, mais ne peut pas bloquer. N’utilisez pas un administrateur d’organisation. Gardez la clé hors de tout ce qui n’est pas DENIS : la clé est envoyée dans l’en-tête `X-Cisco-Meraki-API-Key` à chaque appel et stockée uniquement dans le magasin de secrets chiffré (`nac.meraki.api_key`).
2. **Organisation et réseau.** Notez l’**ID de l’organisation** et l’**ID du réseau** (les deux figurent dans les URL du Dashboard ; un identifiant de réseau ressemble à `L_646829496481099333`). DENIS vérifie que le réseau appartient à l’organisation (`GET /networks/{id}` renvoie `organizationId`) et refuse les nouvelles actions sinon, et une action sur un port nécessite un réseau qui a des commutateurs.
3. **Stratégie de groupe de quarantaine (facultatif).** Dans le Dashboard, créez une stratégie de groupe (Network-wide → Group policies) et définissez ce qu’un client en quarantaine peut faire : DHCP, DNS, un serveur de remédiation, rien d’autre. DENIS ne la crée ni ne la modifie jamais. Saisissez son **nom ou identifiant** dans *Politique de groupe de quarantaine*. Laissez vide pour désactiver la quarantaine pour ce réseau.
4. *Réseau → Équipements* → **Cisco Meraki** → **Ajouter** : l’adresse de l’API Dashboard (`https://api.meraki.com` ; un fragment régional tel que `api.meraki.cn` ou `api.gov-meraki.com` seulement si votre organisation s’y trouve), l’ID de l’organisation, l’ID du réseau, la clé d’API, les MAC à ne jamais bloquer (DENIS lui-même, la passerelle, vos points d’accès et commutateurs) et la stratégie de groupe de quarantaine.
5. **Pour une action sur un port :** la cible est le **numéro de série** du commutateur et l’**identifiant de port** tel que le Dashboard le montre (par exemple `7`). Seul un commutateur MS du réseau configuré est accepté.

## Limites de débit

L’API Dashboard autorise environ dix requêtes par seconde par organisation et répond `429` avec un `Retry-After` (secondes) quand c’est dépassé. Un `429` signifie que la requête **n’a pas été traitée**, DENIS attend donc le temps indiqué (au plus 10 secondes, au plus trois fois) et l’envoie de nouveau. Quand l’attente s’épuise, l’action est refusée sans rien modifier, jamais enregistrée comme « inconnue ». Les anciennes routes utilisent la même attente. Une action sur un port fait quatre à six appels de lecture avant l’écriture ; une action sur un client, deux.

## Déblocage et levée

* **Blocage de client :** la politique précédente est lue **avant** le blocage et écrite dans la ligne du registre **avant** que le Dashboard soit touché, une réponse perdue ne peut donc pas laisser un client bloqué avec son ancienne politique oubliée. La levée remet exactement cette politique (identifiant de stratégie de groupe compris). Si le client n’est plus bloqué (quelqu’un l’a modifié), DENIS le laisse tel quel et le dit dans les étapes. DENIS refuse de retirer un blocage dont il n’a aucun enregistrement.
* **Quarantaine :** la même chose, seulement tant que le client est toujours dans la stratégie de groupe de DENIS.
* **Port :** seulement tant que le port est toujours désactivé.
* L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)).

### Changements depuis la 4.5

* Un client dans la stratégie de groupe de quarantaine n’est pas bloqué par-dessus : levez d’abord la quarantaine. La levée de l’un ou de l’autre
  rendrait sinon au client l’état de l’autre.
* Une levée dont la stratégie de groupe précédente a été supprimée dans le Dashboard donne au client la politique Normal, et une étape le dit.
* Un client que le Dashboard ne connaît plus (404) n’est pas une lecture d’un blocage : la vérification horaire garde l’action en vigueur.
* Une levée n’est pas arrêtée par un MAC mis sur la liste des protégés après le blocage.
* Un blocage d’une adresse MAC privée (aléatoire) dit dans le plan que l’appareil peut revenir avec une autre.

## Orphelins, et pourquoi une politique de client ne peut pas être listée

Une politique de client n’a pas de nom et ne peut pas porter de marque, DENIS ne peut donc pas trouver, à partir du seul Dashboard, un client qu’il a laissé bloqué. L’enregistrement est le registre : la cible et les données d’annulation de la ligne contiennent le MAC, la politique précédente et la stratégie de groupe précédente, et un client que DENIS a bloqué reste visible dans *Réponses actives* jusqu’à ce qu’il soit levé ou expire. Le seul objet Meraki qui ait un nom est une stratégie de groupe, et DENIS n’en crée aucune. La vérification des orphelins liste donc les stratégies de groupe nommées `denis-<tag>-...` (un nom qui prétend avoir été créé par cette installation) et n’en supprime jamais : retirez-la dans le Dashboard si elle n’est pas utilisée.

## Ce qui est vérifié

Uniquement contre le faux Dashboard de `src/nac_meraki/orch_tests.rs` (et les tests antérieurs de `src/nac_meraki.rs`) : les anciennes routes font les mêmes appels et la même ligne de registre que le code d’avant la 4.1 ; le blocage et la levée avec la politique précédente (normale, en liste blanche, stratégie de groupe) ; le refus d’un client inconnu, déjà bloqué ou protégé et d’une adresse IP ; la quarantaine par nom et identifiant de stratégie de groupe, la restauration d’une stratégie de groupe précédente, le refus d’un client bloqué, un client déjà dedans et une stratégie de groupe manquante ; une levée qui laisse tranquille un client que quelqu’un d’autre a modifié ; les réponses perdues, les écritures refusées et les erreurs serveur ; un réseau dans la mauvaise organisation ; la désactivation d’un port (relu, levé, laissé tranquille quand quelqu’un l’a activé), tous les refus absolus (liaison montante, trunk, LLDP, CDP, agrégation de liens, déjà désactivé, pas un commutateur, commutateur d’un autre réseau, port inconnu, identifiant de port erroné, états illisibles) ; un port qui change entre le plan et l’application ; les attentes sur `429` et un `429` sans fin ; les refus de laboratoire qui n’envoient aucune requête. **Aucune écriture n’a été vérifiée sur une vraie organisation Meraki.**

**Vérifié en lecture seule contre un vrai Dashboard** (bac à sable Cisco DevNet Meraki, 2 décembre 2026, DENIS 4.6.2 ; un MX100, un
MS350-48LP, un MR52 et un MV12W, aucun client) :

* La clé d’API dans `X-Cisco-Meraki-API-Key` est acceptée, et *Tester la connexion* répond.
* `GET /networks/{id}/clients/{mac}/policy` répond `404` pour un client que le réseau ne connaît pas. DENIS dit qu’il n’a aucun
  enregistrement du client.
* `GET /networks/{id}` renvoie `organizationId` sous forme de chaîne. Un réseau d’une autre organisation est refusé, et un
  identifiant de réseau inconnu répond `404` et est refusé.
* `GET /networks/{id}/groupPolicies` peut être lu. Un nom de stratégie de groupe qui n’existe pas est refusé.
* La lecture des clients : `GET /organizations/{id}/devices?networkIds[]=...` (la forme tableau fonctionne) a listé les quatre appareils,
  et `GET /networks/{id}/clients` a donné une liste vide.
* Désactiver le port est refusé pour les ports trunk du commutateur.

Non exécuté à cet endroit : chaque écriture (blocage, quarantaine, port, levée, prolongation, expiration), les attentes sur `429` et le délai avant qu’une
modification prenne effet. Ils restent tels que décrits ci-dessus, vérifiés contre le faux Dashboard uniquement.

Ce passage a aussi montré que le Dashboard répond `404` à la fois pour un client inconnu et pour un réseau inconnu. *Tester la
connexion* a donc réussi avec un identifiant de réseau erroné. La version suivante lit aussi le réseau quand la lecture du client
répond `404`, un identifiant de réseau ou d’organisation erroné fait ainsi échouer le test.

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* `GET /networks/{id}` renvoie `productTypes` ; `GET /networks/{id}/groupPolicies` liste `groupPolicyId` et `name` (le fait que `organizationId` est renvoyé, et que la liste peut être lue, est vérifié ci-dessus).
* `GET /devices/{serial}` renvoie `networkId` et `model` (`MS...` pour un commutateur).
* `GET` et `PUT /devices/{serial}/switch/ports/{portId}` lisent et modifient `enabled` et `type` (`access` ou `trunk`), et un `PUT` répond le port tel qu’il est maintenant. DENIS traite un `PUT` qui répond sans le port comme inconnu, et non comme fait.
* `GET /devices/{serial}/clients?timespan=86400` liste les clients qu’un commutateur a vus au cours du dernier jour, chacun avec son `mac` et son `switchport`. DENIS la lit avant une action sur un port pour savoir quels appareils sont derrière le port ([appareils « Ne pas toucher »](../enforcement.md#appareils--ne-pas-toucher-)). Quand le Dashboard n’a pas de telle liste pour le commutateur, ou ne nomme aucun client sur le port, le plan a un avertissement à cocher.
* `GET /devices/{serial}/switch/ports/statuses` indique `isUplink`, `lldp` et `cdp` par port. Un port sans `isUplink` est inconnu et refusé.
* `GET /networks/{id}/switch/linkAggregations` liste les `serial` et `portId` membres de chaque agrégation.
* Le fait qu’une politique de client `Blocked` mette fin à une connexion déjà ouverte dépend de la gamme de produits : un point d’accès retire un client bloqué du SSID, un commutateur ou un appareil applique une politique de trafic qui arrête le nouveau trafic mais n’est pas documentée comme coupant une session ouverte.
* La limite de débit d’environ dix requêtes par seconde et l’en-tête `Retry-After` en secondes.

## Limites

* Un réseau par instance de connecteur.
* Un client est nommé par son **adresse MAC**. Une cible avec seulement une adresse IP est refusée. Le trafic à l’intérieur du propre sous-réseau du client ne passe pas par un MX et n’est pas affecté par une politique qui y est appliquée.
* Les points d’accès MR sont bloqués par la politique de client ; leurs ports ne sont pas des ports.
* Des ports de commutateur uniquement sur les commutateurs MS du réseau configuré. Un identifiant de port empilé ou modulaire est accepté tel que le Dashboard le montre.

## Identifiants

Une seule clé d’API Dashboard (`nac.meraki.api_key`), envoyée dans l’en-tête `X-Cisco-Meraki-API-Key` à chaque appel : il n’y a pas de session et rien n’est conservé entre les appels. Elle n’est jamais écrite dans le registre, le journal d’audit ou une notification.

## Visibilité des clients (lecture seule, 4.3, Expérimental)

Avec **Lire les clients que ce réseau voit** coché (activé par défaut pour un nouveau connecteur Meraki), DENIS liste les clients du
seul réseau du connecteur et les montre sur *Réseau → Carte* (un client Wi-Fi sous son point d’accès avec son SSID
et son VLAN, un client filaire sur son commutateur MS et son port quand aucun commutateur que DENIS lit ne le place), dans le panneau d’appareil de la carte et sous la forme
*N clients vus · Expérimental* sur la ligne Équipements. **Il n’écrit jamais** : chaque requête est un `GET`, rien n’est bloqué
ni modifié dans le Dashboard, et rien de ce qu’il lit ne décide ni n’assouplit une réponse.

* **Ce qui est lu**, toutes les 5 minutes (le Dashboard met à jour sa liste de clients au plus toutes les cinq minutes), par le seul nœud
  leader : `GET /api/v1/organizations/{organizationId}/devices?networkIds[]={networkId}` (noms et types de produit des
  points d’accès, commutateurs et appareils) et `GET /api/v1/networks/{networkId}/clients?perPage=1000&timespan=86400`
  (MAC, IP, description, première et dernière observation, VLAN, SSID, port de commutateur, l’appareil sur lequel il a été vu, filaire ou sans fil,
  en ligne ou hors ligne). Les deux listes sont paginées par l’en-tête `Link` (`rel=next`) ; un lien vers un autre hôte n’est jamais suivi.
  `GET /devices/{serial}/clients` n’est pas nécessaire et n’est pas utilisé ; `GET /networks/{id}/devices` est obsolète chez Cisco et n’est pas
  utilisé.
* **Où un point d’accès est branché (4.4) :** pour chaque point d’accès (au plus 30 par lecture, une requête à la fois)
  `GET /api/v1/devices/{serial}/lldpCdp` donne le voisin LLDP ou CDP sur son port filaire. Quand ce voisin est exactement
  un autre appareil du réseau (par adresse de gestion d’abord, puis par nom), le point d’accès est dessiné sous lui sur la
  carte, avec le port du voisin. Un voisin inconnu ou un nom ambigu ne dessine rien.
  Pour chaque commutateur (au plus 20 par lecture, après les points d’accès) `GET /api/v1/devices/{serial}/switch/ports/statuses` est lu
  et seul le port avec `isUplink` à vrai est utilisé : son voisin LLDP ou CDP est le parent, quand il est exactement un autre appareil
  du réseau. Aucun port signalé, deux ou plus signalés (une agrégation, une double liaison montante) ou un voisin inconnu ne dessine rien ;
  DENIS ne prend jamais une liaison descendante pour la liaison montante. Documenté : la réponse a `isUplink`, `lldp` et `cdp` par port (elle n’a pas
  de champ nommé `uplink`). Meilleure estimation : que le voisin du port signalé est toujours renseigné. Si un commutateur n’a pas pu être
  interrogé (limite d’appels, budget de temps, réponse refusée), l’instantané porte une note disant que la lecture était partielle.
  **Non vérifié** sur une vraie organisation.
* **Autorisations :** une clé d’API d’un administrateur d’organisation avec un accès en **lecture seule** suffit pour la lecture.
* **Limites de débit :** le Dashboard autorise environ dix requêtes par seconde par organisation, partagées avec tout autre outil de
  l’organisation. Une lecture de 2 000 clients prend trois requêtes, plus une par point d’accès (au plus 30). Un `429` est attendu pendant le `Retry-After` qu’il donne (au
  plus 10 s, au plus trois fois par requête) ; puis la lecture échoue et la suivante attend plus longtemps (jusqu’à 30 minutes).
* **Bornes :** au plus 6 pages et 5 000 clients, 1 000 appareils, 8 Mo par réponse, 20 s par requête, chaque texte coupé à 96
  caractères. Une liste coupée par une borne est *partielle* et n’est jamais utilisée pour conclure qu’un client a disparu. Après trois lectures
  manquées, Santé dit que le Dashboard n’a pas pu être lu ; la dernière liste reste affichée, marquée *pas à jour*.
* **Vérifié avec :** un simulateur uniquement (`src/controller_clients/tests.rs`) : 2 000 clients sur deux pages, les appareils d’un
  autre réseau laissés de côté, les attentes sur `429` et un `429` sans fin, un `Link` vers un autre hôte, des réponses mal formées. Vérifié
  contre la référence d’API actuelle de Cisco (2026-10-28). **Non vérifié** sur une vraie organisation : l’unité de `firstSeen` et
  `lastSeen` (lus comme des secondes Unix, d’après les exemples de la référence) et la forme tableau du paramètre `networkIds[]`.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Politique de groupe de quarantaine (nom ou identifiant, facultatif)** : la stratégie de groupe que vous avez créée dans le Dashboard pour la quarantaine. DENIS y place la politique d’un client et remet l’ancienne, et rien d’autre : ce que la stratégie de groupe autorise relève de votre propre définition, et DENIS ne crée ni ne modifie jamais une stratégie de groupe. Laissez vide pour désactiver la quarantaine pour ce réseau.

## 4.6.2 : le réseau du blocage, les clients inconnus et les politiques qui ne peuvent pas être rendues

Documenté à partir du code ; non essayé sur un Dashboard.

* Une levée et sa relecture regardent dans le réseau où le blocage a été fait (enregistré avec l’action), pas dans le réseau que le
  connecteur nomme aujourd’hui.
* Une levée d’un client que le Dashboard n’y connaît pas (404 : oublié, ou la clé d’API ne peut pas le voir) est « impossible à dire »,
  jamais « levée » : l’action reste ouverte. Vérifiez la politique du client et marquez l’action comme résolue à la main.
* Une liste d’agrégations de liens qui n’est pas une liste refuse un port ; une liste de stratégies de groupe qui ne peut pas être lue refuse le blocage d’un
  client qui est dans une stratégie de groupe.
* Un blocage d’un client dont DENIS ne peut pas réécrire la politique telle quelle (tout sauf Normal, Whitelisted ou une stratégie de groupe, comme
  une politique par SSID) est refusé au plan, une levée n’échoue donc jamais définitivement.
* Un port que DENIS a coupé est trouvé par le numéro de série du commutateur (4.10.1), sa levée fonctionne donc après
  que le connecteur a été pointé vers un autre réseau ou que le commutateur y a été déplacé. Une nouvelle action exige
  toujours que le commutateur soit dans le réseau du connecteur.

<!-- source-sha256: 0f4918ed6de44a0a6c99b9f7ba9144196b66764a058b1692c9b7a5049a66b4be -->
