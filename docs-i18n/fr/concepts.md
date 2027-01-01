# Concepts

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/concepts.md) fait foi.*

## Comment les appareils sont trouvés

| Technique | Type | Ce qu’elle apporte |
|---|---|---|
| ARP (requêtes, réponses, balayage) | passive + active | l’association MAC ↔ IP, l’ossature de l’inventaire |
| DHCP | passive | le nom d’hôte de l’appareil lui-même, la classe fournisseur (« MSFT 5.0 », « android-dhcp ») et la liste des options que demande son client DHCP, qui identifie le logiciel client (Windows, macOS, iOS, Android, Linux) même quand l’appareil a une MAC privée et pas de nom |
| mDNS / SSDP | passive | noms, services (imprimante, AirPlay, Chromecast), chaînes de modèle ; aussi lus sur IPv6 quand IPv6 est activé |
| DHCPv6 (IPv6 uniquement, sur activation) | passive | le nom de l’appareil (FQDN client), la classe fournisseur, les options qu’il demande et son identifiant client ; DENIS ne fait qu’écouter |
| LLDP / CDP / PROFINET DCP | passive | les commutateurs, points d’accès et appareils industriels qui s’annoncent |
| Négociations TCP, réponses au ping | passive + active | la famille de système d’exploitation (TTL, taille de fenêtre, ordre des options) |
| Protocoles industriels | passive | quels appareils sont des automates (PLC) ou des IHM et qui parle à qui ([guide OT](ot-guide.md)) |
| Balayage de ports (81 ports courants) | active | les services ouverts |

Le fabricant vient du registre IEEE intégré au programme (fonctionne hors ligne). Les téléphones et les portables
qui utilisent une **adresse MAC privée/aléatoire** n’ont pas de fabricant ; DENIS les étiquette *(MAC privée)*.

Chaque supposition sur le type d’appareil et le système d’exploitation est un ensemble de règles pondérées, et la page de l’appareil liste les règles qui se sont déclenchées
sous **Pourquoi cette supposition**. Si DENIS se trompe, corrigez-le (Modifier l'appareil → Type d'appareil) ; votre valeur l’emporte partout.

## Visibilité : ce qu’on voit depuis où

Un commutateur réseau n’envoie à chaque machine que le trafic qui lui est adressé, plus les diffusions. Par conséquent :

* La **découverte** fonctionne depuis n’importe quelle machine du segment réseau (la diffusion et la multidiffusion sont visibles de tous).
* L’**analyse du trafic** (`--flows` : qui parle à Internet, combien, sur quels ports ; conversations
  industrielles) ne voit que le trafic qui *traverse l’interface sur laquelle DENIS écoute*. Pour voir un réseau entier,
  placez le collecteur là où passe le trafic :
  * sur le **routeur/pare-feu** lui-même, ou
  * sur un **port miroir (SPAN)** ou un TAP réseau d’un commutateur, ou
  * un collecteur par segment.
* Sur un serveur ordinaire branché à un port ordinaire, `--flows` ne voit que le trafic de ce serveur.
* **`--mirror-iface`** (répétable) permet à une seule instance de faire les deux à la fois : `--iface` continue de faire
  la découverte exactement comme ci-dessus, et un nombre quelconque d’interfaces supplémentaires, dédiées à la capture (chacune branchée sur
  un port miroir (SPAN), une par VLAN par exemple), sont décodées dans la même comptabilisation des flux ; aucun processus
  `denis` séparé n’est nécessaire par VLAN. Un miroir sur un sous-réseau/VLAN *différent* de `--iface` a aussi besoin de
  **`--mirror-subnet`** pour nommer cette plage (un port SPAN n’a généralement pas d’adresse propre permettant de
  la détecter) ; sans cela, le trafic de ce VLAN est invisible : il n’est pas reconnu comme local, donc rien n’est
  décodé pour lui, sans aucune erreur. Voir
  [Déploiement](deployment.md#une-ou-plusieurs-interfaces-en-port-miroir-pour-une-visibilité-des-flux-sur-tout-le-réseau).
* Le **trafic est-ouest** (trafic entre deux de vos propres appareils : un portable et le serveur de fichiers, une IHM
  et un automate) n’est **pas enregistré par défaut**, même avec `--flows` : il montre un comportement interne que
  DENIS ne voit autrement jamais. Activez-le par collecteur sous Réglages → Capture → Interface réseau (prend effet
  immédiatement), ou avec `--east-west` sur un agent distant. Il est alors conservé sous forme d’*arêtes de relation*
  : qui a parlé à qui, sur quel protocole et quel port, première et dernière observation, et si l’on a vu le client
  ouvrir la connexion TCP (`initiator: syn`) ou si on l’a seulement supposé d’après les numéros de port (`ports`).
  Borné à chaque étape (20 000 paires d’appareils par fenêtre de capture de 10 secondes, 256 arêtes par appareil pour
  les pairs appareils et 256 pour les adresses extérieures, la durée de conservation générale) ; ce que chaque limite
  a coupé figure sur la page Santé. Au-delà de la limite d’une fenêtre, chaque autre appareil garde un peu de place
  (environ 60 paires), un appareil qui la remplit ne cache donc pas les autres (4.10.1 ; de même pour les connexions
  vers Internet, les résolutions de noms et les connexions venant d’Internet). Règles qui l’utilisent : `lan_scan`, `admin_into_critical` et
  `segmentation_violation` ([Règles de détection](detection-rules.md)). Quand il est désactivé, rien entre deux de vos propres appareils n’est enregistré au-delà des
  conversations industrielles que DENIS décode déjà ; voir [Relations](#relations-et-la-section-investiguer)
  ci-dessous.
* Le **DNS passif** (aussi sur activation, désactivé par défaut) lit les réponses DNS qui traversent la même interface et
  retient quel nom chaque appareil a recherché, mais seulement pour les recherches qui la traversent réellement : un miroir du
  côté LAN (ou DENIS tournant sur le résolveur lui-même) voit les recherches de chaque appareil, un miroir de la liaison
  montante WAN attribue seulement tous les noms au routeur, un port de commutateur ordinaire ne voit rien, et le DNS chiffré
  (DoH, DoT) n’est jamais vu du tout. Voir [DNS passif](passive-dns.md).

Placez **un collecteur par segment réseau**. Deux collecteurs sur le même segment (par exemple la capture propre du maître
plus un agent sur le même LAN) rapportent chaque appareil deux fois, une fois par site : l’identité d’un appareil est
`(site, MAC)` par conception. Si cela arrive, un administrateur peut indiquer qu’un agent observe le même réseau que la capture
locale (*Sites* → *Même réseau que…*), puis fusionner les copies qu’il a déjà rapportées dans les appareils locaux ; voir
[Dépannage](troubleshooting.md).

## IPv6 (facultatif)

IPv6 est **désactivé par défaut** ; une installation IPv4 seule n’en est pas modifiée. Activez-le avec `--ipv6` sur `denis run` ou
`denis agent` (uniquement une option de ligne de commande : il n’y a pas d’interrupteur dans la console), et ajoutez `--ipv6-subnet <prefix>`
(répétable) pour dire quels préfixes IPv6 sont les vôtres. Contrairement à IPv4, une interface peut porter à la fois plusieurs préfixes globaux et une
adresse de lien local ; DENIS ne devine donc pas « le sous-réseau ». Voir [Déploiement](deployment.md#options-de-denis-run-et-denis-agent).

| Vous fournissez | DENIS fait |
|---|---|
| `--ipv6` seul | lit la découverte des voisins IPv6 (Neighbor Discovery) et les annonces de routeur (les adresses IPv6 d’un appareil apparaissent sur son panneau, en lecture seule, et dans la colonne `ipv6` du CSV des appareils), lit les annonces mDNS, SSDP et DHCPv6 pour les noms et l’identité, et détecte les conflits d’adresses, un voisin falsifié et un nouveau routeur IPv6. Sauf avec `--passive-only`, il recherche aussi des appareils IPv6 sur son propre lien (ci-dessous) |
| plus `--ipv6-subnet` | comptabilise aussi le trafic IPv6 (nécessite `--flows` ou une interface miroir) : le trafic quittant le réseau, le trafic entre vos propres appareils (avec `--east-west`), le DNS passif et les protocoles industriels décodés sur IPv6 |

Ce qui est couvert :

* **Détection.** Le trafic IPv6 est jugé par les mêmes règles qu’IPv4 : [`new_destination_v6`](detection-rules.md#new_destination_v6--ndp_mismatch--les-équivalents-ipv6)
  (la forme IPv6 de `new_destination`), `new_port`, `lan_scan`, `outbound_fanout`, `threat_list_match`,
  `segmentation_violation`, `dns_resolver_changed`, les règles IT et les règles industrielles. IPv6 a sa propre
  période d’apprentissage : avec des flux IPv6 nouvellement activés, rien ne déclenche d’alerte pendant la première période d’apprentissage, et une installation
  qui avait déjà des flux IPv6 depuis la 4.0.2 les réapprend une fois après la mise à jour.
* **Conflits d’adresses.** Deux appareils revendiquant une même adresse IPv6 lèvent `arp_conflict` (l’alerte indique `family: ipv6`).
  Cette détection est volontairement discrète : seule une contestation nette compte (un prétendant à l’adresse du routeur IPv6 immédiatement ; toute autre
  adresse seulement quand deux appareils se la disputent en aller-retour en moins de cinq minutes). Les annonces anycast et proxy,
  une reprise après un silence et une adresse qui change une fois de propriétaire ne sont pas des conflits, car les adresses IPv6 de confidentialité
  changent sans cesse.
* **Trouver les appareils.** La découverte passive n’apprend une adresse qu’à partir de Neighbor Discovery, jamais d’une charge utile.
  En outre, une fois par balayage (pas avec `--passive-only`, et pas dans le profil OT sauf avec `--active`), DENIS envoie une
  requête d’écho à tous les nœuds (omise tant qu’un appareil industriel est connu : ceux-là ne sont jamais interrogés par ping), et au plus 1 024
  sollicitations de voisin (Neighbor Solicitations) espacées vers les adresses qu’un appareil *connu* aurait s’il utilisait son adresse matérielle
  (lien local, et chaque /64 que le réseau est connu pour utiliser, au plus quatre). Il ne balaie jamais une plage d’adresses, et les appareils à adresse matérielle aléatoire
  ne sont pas sondés. Les appareils qui n’utilisent que des adresses de confidentialité répondent avec leur adresse de lien local (ils sont donc
  trouvés) ; leurs adresses globales sont apprises quand ils parlent.
* **Identité.** Les messages *client* mDNS, SSDP et DHCPv6 sur IPv6 alimentent les mêmes champs de nom d’hôte, de modèle et de fournisseur que leurs
  versions IPv4. DHCPv6 donne le nom du client (FQDN), sa classe fournisseur et les options qu’il demande ; les messages relayés ne sont
  lus que lorsque le relais désigne l’adresse matérielle du client, et (depuis la 4.6.2) ils ne font qu’ajouter un nom à un appareil que DENIS
  connaît déjà par un nom : un message relayé n’ajoute jamais un appareil, ne lui donne jamais son premier nom et ne fixe aucune classe fournisseur, puisque
  l’adresse matérielle qu’il contient n’est que la parole du relais. Les réponses des serveurs ne sont jamais lues.
  L’adresse IPv6 de l’expéditeur n’est pas enregistrée à partir de ces messages.
* **NAT64.** Un appareil d’un réseau uniquement IPv6 qui contacte une adresse IPv4 répertoriée à travers une passerelle NAT64
  (`64:ff9b::/96` ou `64:ff9b:1::/48`) lève `threat_list_match`. Un préfixe NAT64 propre à un site n’est pas reconnu.
* Les **agents distants** rapportent leurs données IPv6 au maître comme les données IPv4 ; un maître plus ancien ignore les enregistrements IPv6 qu’il
  ne sait pas lire au lieu de rejeter tout le rapport.

Ce qui reste limité à IPv4 : le balayage ARP, les balayages de ports et la lecture de bannières (les services et versions logicielles ne sont donc trouvés
que sur les adresses IPv4). LLMNR sur IPv6 et le trafic de détection d’adresses en double ne sont pas lus.

**Vérifié et non vérifié.** Tout cela est testé avec des trames construites à la main et des tests d’intégration. Cela n’a pas été exécuté
sur un vrai réseau double pile, et l’envoi par socket brute de la découverte active n’a été vérifié que pour la structure de son message et
sa gestion des erreurs, pas sur du matériel. Les scores d’alerte IPv6 reprennent ceux d’IPv4 et pourraient nécessiter un réglage sur du trafic IPv6 réel.

Un miroir peut aussi atteindre DENIS dans un VLAN (RSPAN) ou sous forme de paquets ERSPAN, VXLAN ou Geneve : voir [Mise en miroir par tunnel](tunnel-mirroring.md).

## Période d’apprentissage

Un déploiement tout neuf ne sait rien ; tout paraîtrait donc « nouveau ». Pendant les premières **24 heures** (réglables
avec `--learning-minutes`), DENIS ne fait qu’apprendre. Chaque site distant a sa propre période d’apprentissage, tout comme la
référence de trafic de chaque appareil. Exceptions : les conflits ARP, les commandes de contrôle industrielles et les protocoles industriels
franchissant la limite du réseau déclenchent une alerte immédiatement. Une horloge remise à l’heure pendant que la période court (une machine démarrée
avec une horloge périmée) ne la raccourcit pas : DENIS remarque le saut et conserve le temps restant.

## Références

Pour chaque appareil qui a du trafic, DENIS apprend : les adresses auxquelles il parle, les ports qu’il utilise, la quantité qu’il envoie dans une
fenêtre de 5 minutes (moyenne et dispersion) et à quelles heures de la journée il est actif. Les alertes sont des écarts par rapport au
comportement normal *propre à cet appareil*, et non à un seuil global.

## Scores, gravité et réglage

Chaque alerte a un **score de 0 à 100** et une liste des facteurs qui le composent (visibles dans l’interface et dans les
notifications). La gravité suit le score : en dessous de `--min-score` (30), l’alerte est seulement journalisée (*info*), 30–49 *faible*,
50–69 *moyen*, 70+ *élevé*.

Trop bruyant ? **Atténuez une règle au lieu de la désactiver :** `--rule-weight new_destination=0.5` divise ses scores par deux ; un poids de
`0` la désactive. Augmentez `--min-score` pour voir des alertes moins nombreuses et plus importantes. Voir [Règles de détection](detection-rules.md).

Les alertes liées à un même appareil (ou au même schéma d’attaque reconnaissable) sont aussi regroupées en un
**[incident](incidents.md)** avec sa propre priorité : un événement en plusieurs étapes est ainsi une seule chose à traiter plutôt que plusieurs
lignes séparées.

## Score de risque

Chaque appareil a aussi un **score de risque** (0–100) construit à partir de ce qu’il expose et de ce qu’il a fait :
Telnet/RDP/ FTP ouverts…, un type non identifié, les catégories « non corrigées par nature » (IoT, caméras) et ses
alertes *non acquittées* (les récentes et les graves comptent davantage). Les facteurs sont listés sur la page de
l’appareil. **Acquitter** une alerte retire sa contribution : le processus est *investiguer → acquitter → le risque
baisse*. Depuis la 4.10.1, chaque règle dit combien pèsent ses alertes : les signes d’une attaque (un scan, une
passerelle par défaut modifiée, du minage, un serveur DHCP illégitime) et ce qui sort de l’ordinaire pour un réseau
bien tenu peuvent rendre un appareil à haut risque ; les nouvelles destinations, les protocoles en clair et autres
choses courantes, ainsi que ce qu’un émetteur syslog ne fait que signaler, ajoutent ensemble au plus 30 points. La
criticité (Modifier l'appareil) donne plus de poids aux alertes d’un appareil important. Elle ne lit pas les
[Constats](detection-rules.md#constats--des-problèmes-persistants-avec-une-solution) propres à l’appareil ni les
résultats de scanner : une correspondance avec une vulnérabilité exploitée connue ou une fin de vie ne relève pas ce
score à elle seule. Ces faits permanents sont ce que classent les [Principales expositions du
jour](#principales-expositions-du-jour).

## Principales expositions du jour

Une réponse courte à « quels appareils dois-je regarder en premier ? ». Un appareil ne figure sur la liste que s’il a au moins une
**ancre**, un fait permanent assez grave à lui seul ; chaque fait derrière son rang est listé sur sa propre ligne
`+N raison`, avec son origine (une bannière, un import de scanner, un constat, un incident, le registre des actifs).
Les points sont fixes :

| Ancre (une seule suffit pour placer un appareil sur la liste) | Points |
|---|---|
| Vulnérabilité exploitée connue (CISA KEV, ou votre propre liste de CVE ; la ligne dit laquelle), issue d’une bannière logicielle ou d’un CVE de scanner correspondant | 40 |
| Incident ouvert au niveau *Agir maintenant* ou *Examiner aujourd'hui* | 35 |
| Résultat de scanner critique (pas déjà compté comme vulnérabilité exploitée connue) | 30 |
| Incident ouvert au niveau *Examiner* ou *Peut attendre* | 20 |
| Résultat de scanner élevé (seulement en l’absence d’un résultat critique) | 20 |
| Logiciel non pris en charge (fin de support) | 20 |
| Tout autre constat de gravité élevée (Telnet ouvert, un appareil marqué perdu vu en ligne…) | 20 |

| Contexte (ajouté seulement à un appareil qui a déjà une ancre) | Points |
|---|---|
| Un appareil industriel au niveau Purdue 0–2 | +25 |
| Noté *critique* | +20 |
| Noté *élevé*, ou un appareil de classe serveur / niveau Purdue 3 | +10 |
| Noté *faible* | −10 |
| Aucun responsable enregistré, sur un appareil noté au-dessus de la normale | +5 |

Le contexte est la même évaluation de « ce qui est en jeu » que celle qui sert à prioriser les [incidents](incidents.md), si bien que les deux
ne sont jamais en désaccord sur l’importance d’un appareil. Chaque type de fait compte une fois par appareil : douze lignes de scanner élevées
font une seule ligne avec « +11 de plus », et non douze. Un constat dont le risque a été accepté n’est pas une ancre, et un
incident acquitté n’est pas ouvert. Le total n’est qu’une clé de tri, pas un score de 0–100. Rien concernant
l’accessibilité (« un attaquant peut-il l’atteindre ? ») n’est encore pris en compte.

Cela apparaît sur le Tableau de bord sous **Principales expositions du jour** (jusqu’à cinq appareils, une ligne chacun avec sa raison la plus forte et
« +N de plus » ; **Ouvrir les appareils à risque** sous la liste) et, sur un appareil qui a une ancre, sous **Pourquoi c'est une exposition
prioritaire** dans la section Vue d'ensemble de la fenêtre de l’appareil, avec chaque raison. Vous ne voyez que les appareils des sites que vous pouvez lire. API :
`GET /api/exposures` ([API](api.md)).

## Ordre de travail

*Constats → Ordre de travail* trie les mêmes faits selon ce qu’il faut en faire, une ligne pour chaque chose à
corriger, avec les appareils qui en ont besoin. Un constat se trouve dans la première file qui convient :

| File | Ce qu’elle contient |
|---|---|
| **Correction à confirmer** | Quelqu’un a marqué sa tâche comme corrigée, ou DENIS a confirmé la correction il y a moins de 30 jours et la surveille encore |
| **À corriger d'abord** | L’une de ses CVE est sur une liste de vulnérabilités exploitées (la ligne dit de qui est la liste), **et** au moins un de ces points est vrai : une connexion depuis Internet vers l’appareil a abouti au cours des 30 derniers jours ; l’appareil est l’acteur d’un incident ouvert ; un appareil industriel au niveau Purdue 0-2, un appareil classé *critique* ou *élevé*, un appareil de classe serveur ou de niveau Purdue 3 ; la CISA dit qu’elle est utilisée dans des campagnes de rançongiciel |
| **Vérifier** | Il n’est pas certain que l’appareil soit concerné : un avis ICS-CERT rapproché par le nom du fabricant. Une ligne par avis |
| **À planifier** | Tout le reste de ce qui mettrait un appareil dans *Principales expositions* |

Pour un logiciel lu dans une bannière, seule compte une connexion au port de ce service. Un résultat de scanner ne dit
pas de quel service il s’agit ; là, n’importe quel port compte, et la ligne le dit. Quand une liste enregistrée de
vulnérabilités exploitées ne peut pas être lue, DENIS dit « impossible à dire » et ne met jamais la ligne dans *À
corriger d'abord*. Un risque que vous avez accepté n’est dans aucune file. Les lignes sont réunies quand une seule
modification les corrige : la même vérification du scanner, ou la même CVE dans le même produit.

DENIS n’a pas de modèle de ce qui est joignable depuis où. Une connexion aboutie depuis Internet est un fait qu’il a
vu ; ce n’est pas une preuve que le service peut être exploité.

## Relations et la section Investiguer

DENIS conserve une **relation** par appareil, pair (un autre appareil ou une adresse extérieure), protocole et port, avec
la première et la dernière observation, le volume de trafic et le nombre de fenêtres de capture. Les relations proviennent du trafic vers des
adresses extérieures (`--flows`), des conversations industrielles que DENIS décode, du trafic est-ouest quand il est activé
(ci-dessus) et, une fois lors de la mise à niveau vers la 3.2.0, des destinations de la référence apprise de chaque appareil (celles-ci n’ont pas de port).
Chacune dit comment DENIS la connaît : **observée** (DENIS a vu le trafic) ou **déduite** (d’une référence seulement), et
si le côté client est **confirmé** (une négociation TCP a été vue, ou le protocole le dit), **supposé** (d’après les
numéros de port) ou **inconnu** (un appareil et une adresse extérieure).

La boîte de dialogue d’une alerte a une section repliable **Investiguer**, chargée à la première ouverture : les autres
événements de l’appareil dans l’heure de part et d’autre de l’alerte, ce que DENIS a enregistré entre l’appareil et l’autre partie de l’alerte
(avec le contexte réseau de cette adresse), quels autres appareils ont contacté la même partie, et l’incident auquel l’alerte
appartient. Elle ne fait que lire ; elle ne change rien. Si le trafic est-ouest est désactivé, un contact entre deux de vos propres
appareils n’y figurera pas, et la section le dit.

La question « quelque chose a-t-il déjà parlé à… ? » d’Interroger DENIS cherche aussi dans les relations ; elle trouve donc des destinations locales qu’une référence
ne liste jamais. Elle prend une adresse IP, une plage CIDR ou, là où le DNS passif est activé, un nom de domaine ([la
chasse aux domaines](passive-dns.md#la-chasse-aux-domaines)).

## Sites, agents et le maître

Un petit réseau a besoin d’un seul processus : `denis run`. Pour davantage de sites, exécutez `denis agent` sur chaque site distant ; il
collecte localement et envoie des résumés au maître (connexion sortante uniquement ; il fonctionne donc derrière un NAT).
Voir [Déploiement](deployment.md#plusieurs-sites-agents).

### Ce qu’est un appareil : site, VLAN, MAC

Un appareil est son **adresse MAC sur un site** (le collecteur local, ou l’agent qui le rapporte). Cette clé
n’a pas changé en 4.1, et rien d’un VLAN n’en fait partie :

- **Site.** Deux sites peuvent utiliser la même plage privée (tous deux 10.0.0.0/24). Leurs appareils sont des appareils
  distincts, même avec la même adresse ou la même MAC. Un commutateur ou un connecteur d’application peut être
  **lié à un site** (Réseau → Équipements, Réglages → Politique de réponse ; le choix apparaît dès que le locataire a
  au moins deux sites) : DENIS ne cherche alors un appareil que sur les commutateurs de son propre site et n’agit jamais sur un
  appareil d’un site à travers le pare-feu d’un autre ([Commutateurs](switches.md), [Application](enforcement.md)).
  Un commutateur ou un connecteur qui n’est **pas lié** continue de fonctionner comme avant et est marqué « Non lié à un site »
  tant que le locataire a plusieurs sites.
- **VLAN.** Le VLAN sur lequel une trame a voyagé est enregistré comme élément de preuve sur l’appareil (« Vu sur » dans le panneau
  de l’appareil), quand la capture peut voir l’étiquette. La même MAC sur deux VLAN est **un seul appareil**, signalé (ni fusionné
  ni séparé) : un routeur ou un commutateur de couche 3 est légitimement présent dans de nombreux VLAN, et un hôte qui change de VLAN (802.1X, un
  VLAN de quarantaine) doit conserver sa référence. La même adresse revendiquée depuis deux VLAN est annotée dans
  l’alerte de conflit (« vue dans des VLAN différents… généralement une réutilisation d’adresse, pas une usurpation »), voir
  [VLAN en 4.1](tunnel-mirroring.md#les-vlan-en-41--ce-qui-est-annoté-et-ce-qui-nest-pas-fusionné).
- Les **adresses de routeur virtuel** (VRRP, HSRP, GLBP) sont reconnues à leurs plages d’adresses réservées : elles ne sont
  jamais signalées comme « plusieurs VLAN », comptent comme des relais, un changement de port de l’une d’elles est annoté comme un basculement probable,
  et DENIS n’en bloque jamais une.
- **Source de capture.** L’interface principale et chaque interface miroir sont des sources de capture numérotées. Deux sources
  qui voient le même trafic le comptent deux fois ; la page Santé le dit
  ([Ne faites pas se chevaucher vos miroirs](tunnel-mirroring.md#ne-faites-pas-se-chevaucher-vos-miroirs)).
- **Réseau de couche 2 (4.3).** Un numéro de VLAN n’a de sens qu’à l’intérieur d’un réseau de couche 2. Par défaut, chaque
  interface de capture d’un site voit **un seul** réseau ; un miroir et l’interface principale qui voient le même
  réseau se comportent donc exactement comme avant. Quand un même DENIS a des miroirs de deux réseaux distincts (usine A et usine B,
  utilisant toutes deux le VLAN 10 et 10.0.0.0/24), un administrateur place les interfaces dans des réseaux séparés
  (`PUT /api/interfaces/capture/l2-domains`, voir [API](api.md)). DENIS juge alors une revendication d’adresse par réseau
  et VLAN ensemble : la même adresse dans deux réseaux est signalée comme une réutilisation d’adresse (l’alerte nomme les deux
  réseaux), jamais comme un appareil qui prendrait l’adresse d’un autre, et un résultat qui ne désigne un appareil que par son
  adresse n’est pas deviné. Les réseaux séparés ne relâchent jamais un garde-fou d’application : le blocage vérifie toujours chaque
  appareil du site qui détient l’adresse. Une interface non listée reste dans le réseau par défaut.
  Réglages → Capture → *Réseaux séparés* liste toutes les interfaces de capture par site (celles de cette installation et
  celles de chaque agent) et fixe le réseau de chacune ; un agent reçoit son propre réglage avec la réponse à son prochain
  rapport.

  ![Réglages → Capture → Réseaux séparés : l’interface eth2 voit une autre usine](../../docs/img/settings-capture-networks.png)

  Quand deux réseaux séparés utilisent la **même adresse de passerelle** (chaque réseau a sa propre passerelle), DENIS la
  signale toujours, une fois par délai de temporisation comme tout conflit d’adresses, mais avec un score plus faible : le poids supplémentaire d’une
  revendication de passerelle (la position d’homme du milieu) n’est pas ajouté, et l’alerte nomme les deux réseaux. Un
  administrateur peut les faire taire avec le réglage qui fait taire les conflits entre VLAN et réseaux
  (`cross_vlan_conflicts: quiet`) ; ils vont alors dans le flux silencieux avec la raison `gateway_other_network`
  (« L’adresse de la passerelle est utilisée dans deux réseaux séparés, chacun avec sa propre passerelle. »). Un appareil qui revendique trois adresses ou plus n’est jamais mis en sourdine. À l’intérieur d’un réseau, et
  avec le réglage par défaut d’un réseau par site, une revendication de passerelle est pondérée et jamais mise en sourdine, comme auparavant. Rien de cela
  ne transfère l’adresse de la passerelle à l’autre appareil ni n’abaisse sa protection : l’application refuse toujours
  d’agir sur la passerelle et vérifie chaque appareil du site qui détient l’adresse.
- **Espace d’adressage (4.4).** Un administrateur peut déclarer que certains VLAN (d’un ou de plusieurs réseaux) partagent
  **une même table de routage**, une VRF : Réglages → Capture → *Espaces d'adressage*, par site (`GET` et `PUT
  /api/network/address-spaces`, voir [API](api.md)). Par défaut, rien n’est déclaré et DENIS juge chaque VLAN
  comme son propre réseau, exactement comme en 4.3 : la même adresse revendiquée dans deux VLAN est annotée comme deux réseaux utilisant
  une même plage. Une fois des VLAN déclarés comme un seul espace, la même adresse revendiquée dans deux d’entre eux est un conflit
  d’adresses ordinaire (un réseau), comme à l’intérieur d’un VLAN. Entre deux espaces, rien n’est abandonné : la revendication reste annotée, les
  deux appareils restent deux appareils (un espace ne fusionne ni ne sépare jamais un appareil), et DENIS retient qui détient
  l’adresse dans chaque espace ; une recherche qui dit de quel VLAN elle vient trouve donc le bon appareil, tandis qu’une recherche qui
  ne peut pas le dire refuse toujours de deviner. Un VLAN qui n’est dans aucun espace reste son propre réseau. Les espaces d’un appareil sont
  déterminés à l’affichage, à partir des VLAN et interfaces par lesquels il a été vu (`spaces` dans la liste des appareils, `spaces` et
  `space` dans `GET /api/assets/{id}/l2`). Les espaces d’adressage ne relâchent jamais un garde-fou d’application ; ils en ajoutent un : une
  action qui désigne une **adresse** détenue par des appareils de deux espaces différents d’un même site est refusée, et la phrase
  indique quels espaces. Désignez l’appareil par son adresse matérielle, ou agissez sur un port de commutateur. Un site qui n’a déclaré aucun
  espace est jugé exactement comme avant. Un agent reçoit les espaces de son site avec la réponse à son prochain rapport.
  La déclaration est vérifiée (un VLAN appartient à un seul espace, au plus 32 espaces et 4 096 VLAN par site), modifiée avec
  la version qui a été lue (la modification de quelqu’un d’autre est un conflit, pas un écrasement) et écrite dans le journal d’audit.
- **Adresse matérielle partagée (4.3).** Une même adresse matérielle vue au même moment (à 24 heures près) dans deux
  réseaux séparés d’un site, ou sur deux sites, est marquée « adresse matérielle partagée » dans la liste et la fenêtre
  de l’appareil, avec la raison. C’est une marque à vérifier (une machine virtuelle copiée, une adresse d’usine par défaut) :
  DENIS ne sépare pas l’appareil, ne fusionne pas des appareils de sites ou de réseaux différents, et ne change
  aucune décision d’application à cause d’elle. Une passerelle, un routeur ou un autre relais est attendu dans plusieurs réseaux
  et n’est pas marqué pour cela ; une adresse de routeur virtuel (VRRP, HSRP, GLBP) n’est jamais marquée. Un autre site n’est
  mentionné qu’à quelqu’un qui a le droit de le voir.
- **Utilisée par plusieurs appareils (4.3, confirmé).** Un administrateur du site de l’appareil peut confirmer, avec une
  raison, qu’une adresse matérielle est réellement utilisée par plusieurs appareils (fenêtre de l’appareil, **Plus**, « Utilisée par plusieurs
  appareils »). Dès lors, DENIS se ferme par sécurité sur cette adresse : chaque action qui désigne l’appareil par cette adresse matérielle est
  refusée, au plan comme à l’exécution (agissez plutôt sur un port de commutateur ou sur une adresse) ; une action sur le port de
  l’appareil ne fait plus confiance au port où l’adresse a été vue ; la tâche d’identité ne lie ni ne suggère jamais la ligne. Les
  appareils restent une seule ligne (alertes et historique compris) jusqu’à ce qu’une vraie séparation existe ; retirer la marque est inscrit au journal d’audit
  comme sa pose. Une marque posée sur un site compte pour les équipements de tous les sites (plus strict, jamais plus lâche) ; un administrateur
  limité à certains sites ne peut donc la poser que si aucun appareil d’un site qu’il ne peut pas modifier n’a la même adresse matérielle. Au plus 1 000
  marques par site.
  ![Réglages, Capture, Espaces d'adressage : deux espaces d’adressage, Production avec les VLAN 10 à 20 dans deux réseaux et Guest avec le VLAN 30](../../docs/img/settings-address-spaces.png)

- **Séparer en appareils distincts (4.4, confirmé).** La marque ci-dessus laisse les appareils sur une ligne. Quand un
  administrateur sait qu’un second appareil vit réellement dans l’un des **réseaux séparés** du site (Réglages →
  Capture → *Réseaux séparés*), la fenêtre de l’appareil propose *Séparer en appareils distincts…* (sous **Plus**, dans la barre d’actions) : les réseaux où se trouve le second
  appareil sont choisis dans la liste propre au site (avec ce que cette ligne a vu dans chacun), une raison est obligatoire, et une
  empreinte de ce qui a été montré doit revenir, de sorte qu’un changement entre-temps est un conflit, pas un écrasement. DENIS
  garde alors **une ligne par réseau listé** en plus de la ligne d’origine. Seule une adresse confirmée par l’administrateur obtient
  une seconde ligne, jamais automatiquement : toute autre adresse matérielle reste un seul appareil quel que soit le nombre de VLAN où elle est
  vue. Ce qui est entendu dans un réseau listé va à la ligne de ce réseau : une revendication d’adresse (ARP, DHCP, adresse
  source d’un flux) porte son réseau, et un nom, un service ou une empreinte qui ne porte aucun réseau suit le
  réseau de la dernière revendication de l’adresse (dans les 15 minutes), sinon il va à la ligne d’origine, qui conserve aussi
  tout ce qui a été vu avant la séparation (événements, historique, référence) et tous les réseaux non listés. C’est une meilleure
  supposition pour les noms et les empreintes, et la fenêtre le dit. Les deux appareils peuvent détenir la même adresse IP dans leurs
  deux réseaux sans conflit entre eux.
  Ce qui reste strict : l’adresse est aussi marquée comme utilisée par plusieurs appareils, et la marque reste quand la séparation
  est annulée. Toute action qui désigne un appareil par cette adresse matérielle est refusée, et une table de commutateur n’a pas
  de réseau ; une adresse matérielle vue sur un port n’est donc rattachée à aucune des deux lignes (les informations de port d’une adresse séparée sont
  ambiguës et une action sur le port la concernant est refusée). La détection reste tenue par adresse matérielle : les alertes
  (y compris celles levées à partir d’une revendication d’adresse, comme un conflit d’adresses), le comportement normal appris (ce à quoi
  l’appareil parle), les flux et les conversations industrielles restent sur la ligne d’origine. Le second appareil reçoit
  sa propre ligne avec ses propres adresses, noms, services, ports ouverts, empreinte et éléments de couche 2. *Annuler la séparation* (ou *Refusionner cet appareil* sur
  une ligne supplémentaire) replie les lignes supplémentaires dans la ligne d’origine : l’historique, les noms, les adresses et les alertes de la ligne
  supplémentaire sont conservés sur elle ; l’entrée disparaît, la marque reste. Une annulation qui s’arrête en cours de route dit combien de lignes restent séparées, ouvre
l’appareil d’origine et laisse le formulaire ouvert pour annuler de nouveau. Le collecteur d’un site distant reçoit la séparation avec la réponse à son
  prochain rapport ; les lignes supplémentaires d’un collecteur joint passent au site local avec l’appareil et apportent avec elles la séparation et la
  marque. Au plus 200 adresses séparées par site et 8 réseaux supplémentaires par adresse ; chaque changement est inscrit au journal d’audit
  (`identity.mac_split`, `identity.mac_unsplit`).

  ![Le panneau de l’appareil d’un administrateur, avec le bouton Séparer en appareils distincts](../../docs/img/device-split.png)

  (Cette image date d’avant la 4.8.0 : le bouton se trouve maintenant sous **Plus** dans la barre d’actions de la fenêtre de l’appareil.)

  ![La boîte de dialogue Séparer en appareils distincts : les réseaux où se trouve le second appareil, et une raison](../../docs/img/device-split-dialog.png)

## Fuseaux horaires

Les règles liées à l’heure de la journée utilisent le *fuseau horaire local du serveur* ou, pour les appareils d’un site distant, le fuseau
propre à ce site quand un administrateur en a fixé un (page Sites, « Fuseau horaire » ; un nom IANA tel que Europe/Bratislava,
heure d’été comprise : un changement d’heure est pris en compte en moins d’une minute ; un décalage fixe tel que UTC-05:00 est
toujours accepté mais ne suit pas l’heure d’été ; le fuseau propre du serveur est la valeur par défaut ; la base des fuseaux
vient du système d’exploitation quand il en a une, et d’une copie intégrée à DENIS sinon). Les horodatages de l’interface utilisent ceux du navigateur ; les exports et le
rapport utilisent UTC et le disent.

## Détails provenant de la console

Explications qui étaient auparavant imprimées sur les écrans de la console. La console affiche une version courte derrière le petit bouton (i) placé après le libellé qu’il explique ; « Plus dans la documentation » y mène ici.

* Les appareils ayant au moins un fait permanent grave (une vulnérabilité exploitée connue ou critique, un logiciel non pris en charge, un incident ouvert, un constat de gravité élevée), classés selon ces faits et selon ce qui est en jeu sur l’appareil. Chaque point est listé avec son origine.
* Chaque produit et version que DENIS a lu dans la bannière de service d’un appareil (SSH, HTTP, FTP, SMTP, MySQL/MariaDB), regroupés par logiciel et non par appareil : les mêmes données que la page Constats confronte déjà aux vulnérabilités exploitées connues et aux dates de fin de support, vues à l’échelle de tout le parc.
* Les faiblesses permanentes et les problèmes d’entretien de votre inventaire : contrairement aux alertes, ils restent tant que vous n’avez pas corrigé la cause, et disparaissent d’eux-mêmes une fois que c’est fait.
* Les constats avec lesquels quelqu’un a décidé de vivre, et pourquoi. Ils comptent de nouveau quand le délai est écoulé ou quand un administrateur retire la décision.
* DENIS continue de les surveiller : il avertit 14 jours et 3 jours avant la fin d’une décision, réanalyse une fois par jour ceux concernant des ports ouverts, et note dans le journal des événements quand un problème a disparu.

<!-- source-sha256: d6566e4ce0dbdefc86d886c22db19d163740b84a33b476ae07950cca1403b896 -->
