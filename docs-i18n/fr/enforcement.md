# Application des mesures

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/enforcement.md) fait foi.*

<!-- enforcement-experimental -->
**La plus grande partie de l’application des mesures est expérimentale.** Le contrôle des ports de commutateur sur un Cisco Catalyst 2960-X (désactiver un port, le déplacer dans un
VLAN de quarantaine ; les deux mêmes actions ont aussi été vérifiées sur un Catalyst C9300 et un C9200CX dans le bac à sable Cisco DevNet) et certaines actions de quatre connecteurs sont validées sur du matériel réel : UniFi sur un Cloud Gateway Ultra
(bloquer un appareil par une politique de pare-feu, bloquer un flux), FortiGate sur un 40F (bloquer un appareil, bloquer un flux, quarantaine, terminer les sessions), Palo Alto sur un
PA-220 (bloquer un appareil et quarantaine par le groupe d’adresses dynamique, bloquer un flux, terminer les sessions) et MikroTik sur un E50UG (bloquer un flux, quarantaine
par adresse), chacune avec sa levée (voir le tableau ci-dessous). Toutes les autres actions n’ont été testées que contre une simulation
locale de l’interface documentée du fournisseur. Une action peut couper un appareil de votre réseau, et une erreur dans votre propre configuration de quarantaine peut en couper
plus que vous ne le vouliez. Essayez chaque connecteur d’abord sur un appareil que vous pouvez vous permettre de perdre, et levez l’action pour vérifier le chemin du retour.
<!-- /enforcement-experimental -->

L’application des mesures est la partie de DENIS qui change quelque chose sur votre réseau : elle bloque un appareil, le met en quarantaine, coupe un
port de commutateur ou met fin à ses sessions. Tout le reste de DENIS ne fait que regarder. L’application des mesures est **désactivée par défaut**, elle ne fonctionne
que par l’intermédiaire d’équipements que vous avez connectés volontairement, et chaque action est la décision d’un administrateur connecté, qui la voit
en entier avant qu’elle ait lieu et qui est enregistrée ensuite.

Cette page explique comment fonctionne l’application des mesures, ce que chaque action fait et ne fait pas, ce que vous devez préparer de votre côté, et
ce qui est disponible aujourd’hui. La configuration de chaque type d’appareil a sa propre page, listée à la fin.

*Vérifié par rapport au code le 2026-10-13, après la fusion du dernier paquet de fournisseur.*

## Ce qui est disponible aujourd’hui

* **Les ports de commutateur par SNMP.** La désactivation d’un port et le déplacement d’un port dans un VLAN de quarantaine sont validés sur un Cisco Catalyst
  2960-X (IOS 15.2(7)E4, SNMPv2c et SNMPv3). Sur un D-Link DGS-1100, seule la coupure et la remise en service d’un port fonctionne ; ce modèle ne peut pas
  dire quel appareil se trouve sur quel port. Voir [Contrôle des ports par SNMP](nac/snmp.md) et [Commutateurs](switches.md#désactiver-un-port).
  Depuis la 4.3, tout autre commutateur administrable avec SNMP standard peut être lu, et ses actions de coupure de port et de VLAN de quarantaine
  existent à titre **Expérimental** : désactivées par défaut, elles exigent d’abord un test d’écriture et n’ont été testées que contre des commutateurs simulés
  ([détails](switches.md#tout-commutateur-administrable-avec-snmp-standard-expérimental-43)).
* **Le blocage, la quarantaine et la fin des sessions par les connecteurs** (pare-feu, UniFi, Meraki, AWS, Azure, NSX-T,
  Hyper-V, Proxmox, RADIUS Disconnect), par le chemin général ci-dessous.
  Certaines actions d’UniFi, FortiGate, Palo Alto et MikroTik sont validées sur des appareils réels (le tableau ci-dessous dit lesquelles) ;
  les autres connecteurs sont Expérimentaux.
* **Le chemin général** avec plans, durées, expiration, autorisations par action, registre et API
  (`/api/nac/actions/...`) est construit sur le serveur, et **les 22 sortes de connecteurs y passent désormais tous** (blocages de flux, quarantaine,
  fin des sessions et, là où l’appareil en a, actions de port ; validé sur le commutateur Cisco pour SNMP, validé action par
  action sur un UniFi, un FortiGate, un Palo Alto et un MikroTik, Expérimental pour le reste). Dans la
  console, on y accède par le bouton **Réagir…** d’un appareil, d’un incident, d’un port de commutateur ou d’une connexion, qui ouvre la fenêtre Réagir
  (voir [Réagir](#réagir) et [La fenêtre du plan](#la-fenêtre-du-plan)), et par l’API.

## Testé sur du matériel réel

| Appareil | Testé | État |
|---|---|---|
| Cisco Catalyst 2960-X (WS-C2960X-48TS-L, IOS 15.2(7)E4), SNMPv2c et SNMPv3 | lecture, désactivation d’un port, VLAN de quarantaine, levée, prolongation, refus sur une liaison montante (depuis la 4.2, un avertissement à cocher à la main, pas encore essayé sur le commutateur), placement par LLDP | **Validé** ([configuration](nac/snmp.md#configuration-rapide--cisco-catalyst-2960-x)) |
| D-Link DGS-1100-08V2 (micrologiciel 1.00.015), SNMPv2c | lecture, coupure et remise en service d’un port ; pas de table de transfert, pas de LLDP, pas de VLAN par SNMP (une limite du modèle, les appareils sont placés à la main) | **Testé en partie** : la coupure et la remise en service d’un port fonctionnent ; le placement à la main est expérimental ([configuration](nac/snmp.md#configuration-rapide--d-link-dgs-1100)) |
| Fortinet FortiGate 40F (FortiOS 7.2.3) | blocage d’un appareil (groupe d’adresses, levé à la main en 3 s), blocage d’un flux (effet et levée immédiats), expiration, prolongation, Terminer les sessions (une session SSH ouverte coupée en 1 à 2 s), quarantaine par le groupe d’adresses (en place immédiatement, accès web bloqué, levée après 5 minutes avec retour du trafic en moins de 1 s), nettoyage | **Validé** pour ces actions ; non testé : IPv6, haute disponibilité, mode VDOM ([configuration](nac/fortigate.md#configuration-rapide-environ-10-minutes)) |
| MikroTik E50UG (RouterOS 7.21.4) | blocage d’un appareil, blocage d’un flux, quarantaine par adresse, suppression de connexions (avec ses prérequis), levée, expiration, prolongation ; avec un hAP ax lite derrière lui : blocage et déconnexion d’un client Wi-Fi par CAPsMAN | **Validé** pour ces actions ; non testé : désactivation d’un port, IPv6 ([configuration](nac/mikrotik.md#configuration-rapide-environ-10-minutes)) |
| Palo Alto PA-220 (PAN-OS 10.1.14-h9) | test de connexion, blocage d’un appareil par le groupe d’adresses dynamique (sans commit, effectif en moins de 10 s, levé en 8 s), blocage d’un flux avec la règle de refus statique et un commit (levée avant l’échéance en 2,5 minutes environ), expiration automatique, prolongation, Terminer les sessions (une session SSH ouverte interrompue, Terminé en 3 s), quarantaine par le groupe dynamique (entrée et sortie en environ 10 s), l’étiquette survivant à un redémarrage du pare-feu avec un blocage actif | **Validé** pour ces actions ; non testé : blocage par le groupe d’adresses statique, quarantaine par le groupe statique, réenregistrement d’une étiquette perdue, haute disponibilité, IPv6 ([configuration](nac/paloalto.md)) |
| Ubiquiti UniFi Cloud Gateway Ultra (UniFi OS 5.1.33, Network 10.6.106), clé API | blocage d’un appareil (politique de pare-feu), blocage d’un flux, levée à la main, anticipée et à l’expiration ; avec un point d’accès nanoHD dans le laboratoire du propriétaire, le 29 octobre 2026, pour les **clients sans fil uniquement** : blocage par MAC du client (le téléphone ne pouvait pas se reconnecter ; levé à la main ; expiration automatique après 5 minutes) et déconnexion du client sans fil | **Validé** pour ces actions ; non validé : le blocage par MAC d’un client filaire, les actions de port ([configuration](nac/unifi.md)) |
| Cisco Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) et C9200CX-12P-2X2G (IOS XE 26.02.1, SNMPv3), bac à sable Cisco DevNet, 29 octobre 2026 | lecture, test d’écriture, désactivation d’un port et levée, VLAN de quarantaine et levée, chacun confirmé en relisant le commutateur ; aucun client n’était branché sur le port de test | **Vérifié dans le bac à sable** (les mêmes méthodes sont Validées sur le 2960-X) ; non testé : trafic client, piles, refus de LAG et de trunk, LLDP |
| Cisco FTD 7.0.1-84 via FDM, bac à sable Cisco DevNet, 29 octobre 2026 (virtuel) | test de connexion, blocage d’un appareil par le groupe réseau avec son déploiement, levée, nettoyage | **Vérifié dans le bac à sable**, appareil virtuel, pas du matériel réel ; toutes les autres actions FDM sont Expérimentales ([configuration](nac/ftd_fdm.md)) |
| Cisco Secure Firewall Management Center 7.7.12 via FMC, bac à sable Cisco DevNet, 29 octobre 2026 (virtuel) | connexion, listes, objets dynamiques, blocage d’un appareil par l’objet dynamique et levée (voir la page du connecteur) | **Vérifié dans le bac à sable**, appareil virtuel, pas du matériel réel ; toutes les autres actions FMC sont Expérimentales ([configuration](nac/ftd_fmc.md)) |
| Amazon Web Services, compte de laboratoire (eu-central-1), 3 novembre 2026 | blocage d’un serveur par le groupe d’isolement, quarantaine par échange de ses groupes de sécurité, levée à l’expiration, refus d’une adresse sans serveur et des serveurs et réseaux protégés | **Validé** pour ces actions, dans un laboratoire cloud ([configuration](nac/aws.md)) |
| Contrôleur TP-Link Omada 5.15.24.19 avec un ER605 et un EAP110 | lecture, et le blocage de client propre au contrôleur ; **le blocage et la levée par DENIS n’ont pas encore été essayés** | Le blocage de client n’exige aucun réglage de laboratoire ; ce qui a été essayé est sur [sa page](nac/omada.md) |

La matrice ci-dessous dit, action par action, ce qui est *Construit* et ce qui est *Expérimental*.

**La validation se fait action par action** (4.2). Une action validée sur du matériel réel ne porte aucune marque *Expérimental* et n’exige ni
*Autoriser les connecteurs expérimentaux (usage en laboratoire)* ni *Autoriser les actions expérimentales (usage en laboratoire)*, par
décision du propriétaire. Les autres actions du même connecteur gardent la marque et les réglages de laboratoire : sur UniFi, le blocage par MAC d’un client
qui n’est pas sans fil et les actions de port ; FortiGate n’en a plus aucune ; sur Palo Alto, le
blocage par le groupe d’adresses statique, le groupe de quarantaine statique et le blocage de domaine ; sur MikroTik, la désactivation d’un
port et le blocage de domaine. La marque *Expérimental* apparaît dans la fenêtre Réagir sous forme de pastille dans le titre, dans la valeur *Via* et sur la méthode qui est
Expérimentale dans la liste *Via*, et seulement là où elle s’applique.

## Matrice des capacités

*Rédigée à partir des tables de capacités du code (`CAPS` dans chaque `src/nac_*.rs`) par `tools/gen-enforcement-matrix.py` ; un test échoue quand le tableau ci-dessous diffère de ce que le générateur écrit.* Les états :

* **Construit** : le code existe et a été validé sur du matériel réel. Une méthode marquée *(sandbox only)* a été vérifiée dans le bac à sable du fournisseur sur un appareil virtuel, pas sur un appareil physique : elle n’est plus Expérimentale et n’exige aucun interrupteur de laboratoire, mais elle n’est pas revendiquée pour le matériel.
* **Expérimental** : le code existe et n’a pas été validé sur du matériel réel. Il faut les interrupteurs de laboratoire.
* **Non construit** : le connecteur ne le fait pas encore dans cette version.
* **Non pris en charge** : l’appareil ou son interface ne peut pas le faire honnêtement, DENIS ne le propose donc pas. C’est affiché comme
  indisponible et jamais simulé.

Chaque cellule nomme aussi la méthode, le nom que DENIS donne à la façon dont l’action est faite. Là où un connecteur a deux méthodes pour une même action
(par exemple la quarantaine MikroTik, Meraki et Palo Alto), les deux sont listées avec leur propre état. « Construit » et « Expérimental » signifient que le code existe ; chaque
connecteur propose ses actions par le chemin plan et application (voir *Ce qui est disponible aujourd’hui*).

<!-- matrix:begin -->

| Connecteur | Bloquer l’appareil | Bloquer un flux | Bloquer un domaine | Quarantaine | Désactiver le port | Terminer les sessions |
|---|---|---|---|---|---|---|
| [SNMP v2c & v3 (coupure de port et VLAN de quarantaine)](nac/snmp.md) | Non pris en charge | Non pris en charge | Non pris en charge | Construit : `access_vlan` | Construit : `if_admin_status` | Non pris en charge |
| [Fortinet FortiGate](nac/fortigate.md) | Construit : `address_group` | Construit : `deny_rule` | Expérimental : `fqdn_group` | Construit : `quarantine_group` | Non pris en charge | Construit : `session_clear` |
| [Palo Alto PAN-OS](nac/paloalto.md) | Construit : `dynamic_group` ; Expérimental : `address_group` | Construit : `deny_rule` | Expérimental : `url_category` | Construit : `quarantine_dynamic_group` ; Expérimental : `quarantine_group` | Non pris en charge | Construit : `session_clear` |
| [OPNsense](nac/opnsense.md) | Expérimental : `alias` | Expérimental : `deny_rule` | Non construit : `name_block` | Expérimental : `quarantine_alias` | Non pris en charge | Expérimental : `state_kill` |
| [SonicWall](nac/sonicwall.md) | Expérimental : `address_group` | Non pris en charge | Non construit : `name_block` | Expérimental : `quarantine_group` | Non pris en charge | Non pris en charge |
| [Check Point](nac/checkpoint.md) | Expérimental : `group` | Expérimental : `deny_rule` | Non construit : `name_block` | Expérimental : `quarantine_group` | Non pris en charge | Non pris en charge |
| [Juniper SRX](nac/juniper.md) | Expérimental : `address_set` | Expérimental : `deny_rule` | Non construit : `name_block` | Expérimental : `quarantine_set` | Non pris en charge | Expérimental : `session_clear` |
| [WatchGuard Firebox](nac/watchguard.md) | Expérimental : `blocked_sites` | Non pris en charge | Non construit : `name_block` | Non pris en charge | Non pris en charge | Non pris en charge |
| [MikroTik RouterOS](nac/mikrotik.md) | Construit : `address_list`, `block_client_mac` | Construit : `deny_rule` | Expérimental : `dns_static` | Construit : `quarantine_list` ; Non construit : `access_vlan` | Expérimental : `ethernet_disable` | Construit : `disconnect_client`, `conntrack_remove` |
| [Ubiquiti UniFi](nac/unifi.md) | Construit : `fw_policy`, `block_sta` | Construit : `fw_flow` | Non pris en charge | Expérimental : `port_profile` | Expérimental : `port_disable` | Construit : `kick_sta` |
| [Cisco Meraki](nac/meraki.md) | Expérimental : `client_policy_blocked` | Non pris en charge | Non pris en charge | Expérimental : `group_policy` ; Non construit : `access_vlan` | Expérimental : `port_disable` | Non pris en charge |
| [TP-Link Omada](nac/omada.md) | Construit : `client_block` | Non pris en charge | Non pris en charge | Non construit : `client_vlan` | Non construit : `port_disable` | Non pris en charge |
| [Contrôleur sans fil Cisco Catalyst 9800 (WLC)](nac/ciscowlc.md) | Non pris en charge | Non pris en charge | Non pris en charge | Non pris en charge | Non pris en charge | Expérimental : `client_delete` |
| [Cisco Adaptive Security Appliance (ASA)](nac/asa.md) | Expérimental : `object_group` | Expérimental : `deny_rule` | Non construit : `name_block` | Expérimental : `quarantine_group` | Non pris en charge | Expérimental : `clear_conn` |
| [Cisco Secure Firewall Device Manager (FDM)](nac/ftd_fdm.md) | Construit : `network_group (sandbox only)` | Expérimental : `deny_rule` | Non construit : `name_block` | Expérimental : `quarantine_group` | Non pris en charge | Non pris en charge |
| [Cisco Secure Firewall Management Center (FMC)](nac/ftd_fmc.md) | Construit : `dynamic_object (sandbox only)` ; Expérimental : `network_group` | Expérimental : `deny_rule` | Non construit : `name_block` | Expérimental : `quarantine_dynamic_object`, `quarantine_network_group` | Non pris en charge | Non pris en charge |
| [VMware NSX-T Data Center (NSX-T)](nac/nsx.md) | Expérimental : `dfw_group` | Expérimental : `deny_rule` | Non pris en charge | Expérimental : `quarantine_group` | Non pris en charge | Non pris en charge |
| [Groupes de sécurité Amazon Web Services (AWS)](nac/aws.md) | Construit : `isolation_sg` | Non pris en charge | Non pris en charge | Construit : `security_group_swap` | Non pris en charge | Non pris en charge |
| [Groupes de sécurité réseau Microsoft Azure (NSG)](nac/azure.md) | Expérimental : `isolation_nsg` | Expérimental : `deny_rule` | Non pris en charge | Expérimental : `nsg_swap` | Non pris en charge | Non pris en charge |
| [Microsoft Hyper-V](nac/hyperv.md) | Expérimental : `port_acl_deny_all` | Expérimental : `deny_rule` | Non pris en charge | Expérimental : `access_vlan` | Expérimental : `vnic_disconnect` | Non pris en charge |
| [Proxmox Virtual Environment (VE)](nac/proxmox.md) | Expérimental : `vm_firewall_drop` | Expérimental : `deny_rule` | Non pris en charge | Expérimental : `quarantine_ipset` | Expérimental : `link_down` | Non pris en charge |
| [Changement d’autorisation RADIUS (CoA)](nac/radius_coa.md) | Non pris en charge | Non pris en charge | Non pris en charge | Non pris en charge | Non pris en charge | Expérimental : `radius_disconnect`, `radius_disconnect_session` |

Sur les 132 cellules (22 connecteurs, 6 actions ; une cellule à deux méthodes compte par la meilleure) : 22 sont Construites, 47 Expérimentales, 10 Non construites et 53 Non prises en charge.
22 des 22 connecteurs ont du code pour au moins une action.

<!-- matrix:end -->

Les méthodes MikroTik `block_client_mac` et `disconnect_client` sont vérifiées sur la nouvelle pile `wifi` (un point d’accès sous un
gestionnaire CAPsMAN, 4.5). Un client sur l’ancien paquet `wireless` ou l’ancien CAPsMAN n’est pas pris en charge et est refusé
à moins que les deux interrupteurs de laboratoire soient activés ([MikroTik](nac/mikrotik.md)).

Pourquoi une cellule dit Non pris en charge, en bref :

* **Un pare-feu, un SRX, NSX-T ou un service cloud n’a pas de port d’accès**, *Désactiver le port* n’est donc pas proposé. Une instance cloud n’a pas
  non plus de port de commutateur.
* **Un commutateur** ne peut pas bloquer un seul appareil sur un port et n’expose aucun filtrage de trafic par les tables standard que DENIS utilise ;
  couper et rallumer un port ne met pas fin aux sessions d’un seul appareil.
* Les groupes de sécurité **AWS** ne font qu’autoriser du trafic, ils ne peuvent donc pas contenir de règle de refus.
* **Meraki** remplace toute la liste de règles du pare-feu MX en un seul appel, et DENIS ne réécrit pas des règles qui ne sont pas à lui. Meraki
  ne documente aucun moyen de mettre fin à une session.
* **Bloquer un domaine** : un commutateur, un groupe de sécurité cloud, un hyperviseur et RADIUS ne connaissent pas de noms d’hôtes ; UniFi et Omada ne sont pas proposés parce que DENIS n’a trouvé aucune interface documentée pour créer une règle de nom (voir *Blocage par nom de domaine*) ; les autres pare-feu ne sont pas encore construits.
* Les Blocked Sites de **WatchGuard** ne fonctionnent que par adresse, et n’offrent aucun groupe qu’un administrateur puisse référencer par
  l’interface que DENIS utilise.
* Le Disconnect **RADIUS** met fin à une session et n’est pas un blocage, RADIUS ne peut pas filtrer le trafic, et une quarantaine CoA est appliquée
  de nouveau par le serveur RADIUS à la prochaine connexion : la vraie quarantaine a donc sa place dans votre serveur de politiques.
* Là où l’interface ne propose aucune fin de session (SonicWall, Check Point, FDM, FMC, NSX-T, Hyper-V, Proxmox, AWS, Azure), *Terminer
  les sessions* n’est pas proposé.

## Blocage par nom de domaine (4.5, Expérimental)

*Bloquer un domaine* (`block_domain`) empêche tous les appareils derrière un pare-feu ou un routeur d’atteindre un **nom** (`example.com`, avec en option « et
en dessous » : `www.example.com`, `cdn.example.com` ...). Il sert pour les noms d’une de vos propres listes de menaces (*Alerter et préparer un blocage*, voir
[Listes de menaces](threat-lists.md)) et pour un nom que vous tapez ou choisissez dans Réagir. **Tout ce qui figure ici est Expérimental : le blocage par nom
d’aucun connecteur n’a été essayé sur du matériel réel** (seulement sur les appareils simulés de DENIS) ; chacun exige donc les deux interrupteurs de laboratoire, et aucune ligne du
tableau validé ne le nomme.

**C’est une politique à l’échelle du réseau, pas le blocage d’un seul appareil.** Le plan le dit en clair (« Tous les appareils derrière ce pare-feu ») :
le blocage ne dépend pas de l’appareil qui a visité le nom. L’appliquer exige l’autorisation de **bloquer des connexions** (un blocage de nom est une
règle de la même sorte qu’un blocage de connexion ; il n’y a pas d’autorisation distincte), à nouveau le mot de passe, le motif, la limite de temps,
l’interrupteur d’urgence, la limite horaire et les interrupteurs de laboratoire, exactement comme toute autre action. La levée, l’expiration et le nettoyage des restes fonctionnent comme
pour les autres : les objets portent le nom `denis-<tag>-<id>` et une marque dans leur commentaire ou leur description, et sont retrouvés comme
orphelins.

| Connecteur | Comment (méthode) | Preuve |
|---|---|---|
| FortiGate | `fqdn_group` : un objet d’adresse de type `fqdn` (et, avec « et en dessous », un objet `wildcard-fqdn` `*.name`) dans un groupe d’adresses que **vous** avez créé et que vous utilisez comme destination de votre propre politique de refus. Exige le réglage *groupe d’adresses de blocage de domaines*. | documenté (types d’adresse FortiOS) ; non vérifié |
| Palo Alto PAN-OS | `url_category` : une catégorie d’URL personnalisée `denis-<tag>-<id>` et, en tête, une règle de sécurité de refus qui l’utilise, puis un commit (les mêmes règles de commit limité que pour le blocage de flux ; exige *Autoriser DENIS à créer des règles de refus*). | meilleure estimation (entrées d’une catégorie d’URL personnalisée et `*.` pour les sous-domaines) ; non vérifié |
| MikroTik RouterOS | `dns_static` : une entrée DNS statique (`type=FWD`, `match-subdomain`, `address-list` = la liste de noms propre à DENIS `<block list>-names`) pour que les adresses que le routeur apprend pour le nom aillent dans cette liste ; la chaîne de DENIS du même nom rejette le trafic **vers** elles, sauf vers les adresses privées, internes et protégées et les résolveurs DNS. Exige *Autoriser DENIS à créer des règles de refus*. | meilleure estimation (`address-list` sur une entrée DNS statique) ; non vérifié |
| UniFi | **Non proposé.** La console a une correspondance par domaine dans les politiques de pare-feu, mais DENIS n’a trouvé aucune documentation de ce champ dans l’interface qu’il utilise ; les noms des champs seraient une meilleure estimation. | documenté que la console le peut ; l’interface n’est pas documentée |
| TP-Link Omada | **Non proposé.** Le filtrage d’URL est un réglage du contrôleur ; DENIS n’a trouvé aucun appel d’interface documenté qui crée une telle règle. | meilleure estimation qu’aucun n’est documenté |
| Tous les autres connecteurs | Non proposé (OPNsense, Check Point, Juniper, SonicWall, WatchGuard, ASA, FTD : *non construit* ; commutateurs, clouds, hyperviseurs, RADIUS : pas de notion de nom à cette couche). | |

**FortiGate et MikroTik bloquent un nom par ses adresses.** Tous deux transforment le nom en adresses vers lesquelles il se résout : le plan résout
donc le nom maintenant et refuse le blocage quand une réponse est une adresse que DENIS ne bloque jamais (privée, interne ou spéciale, une adresse
protégée, celle de DENIS, de l’administrateur ou de l’équipement lui-même, un résolveur DNS), en nommant les adresses. Le plan dit que les adresses
peuvent changer après l’application du blocage. Sur MikroTik, la chaîne de DENIS ne rejette jamais non plus ces adresses par la suite ; sur FortiGate, une réponse ultérieure
est l’affaire de FortiOS (voir [FortiGate](nac/fortigate.md)). PAN-OS compare le nom dans une catégorie d’URL et n’est pas concerné.
Tant qu’un tel blocage est en vigueur, la vérification horaire des actions résout de nouveau le nom (un résolveur qui ne répond pas en
quelques secondes est « impossible à dire » pour cette heure ; une vérification qui dure longtemps reprend avec les noms suivants à l’heure suivante). Quand le
nom se résout désormais vers une adresse que DENIS ne bloque jamais, DENIS le dit dans un avis, une fois par ensemble d’adresses. Le blocage reste
en vigueur jusqu’à ce qu’une personne le lève (l’avis le dit), quel qu’en soit l’auteur : une personne, une règle ou Autopilot. DENIS ne le retire jamais
de lui-même pour cela ; une levée à la main est toujours possible, et un blocage temporaire se termine quand même à son échéance.

Ce qu’un blocage de nom ne fait **pas** : il agit sur le nom que l’appareil demande. Un appareil qui résout les noms ailleurs (DoH, DoT), utilise une
réponse en cache, se connecte par adresse ou masque le nom du serveur (ECH) peut quand même passer. Il bloque le **site, jamais un chemin** : une adresse
web avec un chemin en **HTTPS** ne peut pas être bloquée (DENIS et le pare-feu ne voient que le nom), elle est donc refusée avec cette phrase ; une
adresse web avec un chemin en **HTTP** simple ne peut devenir un blocage que sur un connecteur doté d’un objet URL (PAN-OS ci-dessus).

**Les noms que DENIS ne bloque jamais** (chaque refus dit lequel) : les points de terminaison de mise à jour, de licence et d’IA de DENIS, les noms de résolveurs DNS publics
bien connus, le nom de gestion du connecteur lui-même, les noms locaux (`localhost`, `home.arpa` ...) et vos **noms protégés**
(`protected_names` dans `GET /api/nac` et `PUT /api/nac/settings`). Un blocage de « example.com et en dessous » est aussi refusé quand il couvrirait un nom protégé. Un suffixe
public (`com`, `co.uk`) ou un libellé unique est refusé.

**Le repli qui existe toujours : bloquer les adresses.** DENIS résout le nom maintenant et propose le blocage au niveau des adresses existant pour
les adresses obtenues. Il est étiqueté **adresses seulement, peuvent changer** et indique combien d’autres noms le DNS passif a vus sur les mêmes
adresses (un réseau de diffusion de contenu partage une adresse entre de nombreux sites). Le plan porte deux avertissements que vous cochez : que les adresses peuvent
changer et (s’il y a d’autres noms) que ces sites peuvent être bloqués aussi. Depuis une liste, quand aucun connecteur ne peut bloquer le nom, le
blocage préparé est un blocage de connexion de l’appareil qui a demandé vers la première adresse résolue.

**Depuis une liste.** Une liste réglée sur *Alerter et préparer un blocage* crée un blocage préparé par couple (liste, entrée) dans *En attente de votre approbation*,
au plus 50 à la fois (une liste empoisonnée ne peut pas inonder la file). Il ne s’exécute jamais : vous l’ouvrez dans Réagir, lisez le plan et donnez votre
mot de passe. Une liste réglée sur *Blocage automatique* (**Expérimental, désactivé par défaut**) applique un blocage de nom d’elle-même uniquement tant que *l’application
automatique* est activée avec les deux interrupteurs de laboratoire, uniquement sur un connecteur qui propose le blocage de nom, pour au plus la durée automatique, dans
la limite horaire des actions automatiques, une fois par nom et par jour, et jamais quand le plan a un avertissement ou un refus (donc jamais le repli par
adresses). Depuis la 4.10.1, un plan avertit quand **5 appareils ou plus ont utilisé le nom ces 7 derniers jours**, l’automatisation laisse donc un tel nom à une personne : il peut s’agir d’un nom avec lequel votre réseau travaille, ou la liste peut avoir été altérée. DENIS compte les appareils d’après le [DNS passif](passive-dns.md) ; tant qu’il est désactivé, ou n’a encore rien collecté, DENIS ne peut pas le dire, et l’automatisation laisse chaque nom à une personne (une personne le lit comme une remarque du plan). Chaque blocage automatique est audité (`nac.automation.lists.run`) et annoncé avec un lien d’annulation.

## Réglages des blocages de flux sur un connecteur

Un connecteur capable de bloquer un flux avec une règle de refus a deux réglages de plus dans son formulaire (sous Sécurité) :

* **Au maximum ce nombre de règles de refus de DENIS** (`max_managed_rules`, 50 par défaut, de 1 à 1000). DENIS refuse un nouveau blocage de flux (code `max_rules`) quand il gère déjà autant de règles sur ce connecteur. La levée d’un blocage libère une place.
* **Réseaux entre lesquels ce pare-feu route** (`routed_networks`, une liste de réseaux comme `10.0.0.0/24` ; seulement sur les pare-feu placés sur le chemin du trafic : MikroTik, FortiGate, PAN-OS, OPNsense, Check Point, Juniper SRX, ASA, FDM et FMC, et depuis la 4.2 UniFi, SonicWall et WatchGuard). Quand il est renseigné et qu’un appareil du flux n’est dans aucun des réseaux listés, le plan affiche un avertissement : la règle pourrait ne jamais voir ce trafic. Vide signifie que DENIS ne peut pas dire si le pare-feu est sur le chemin : ses actions sont listées sous *Autres équipements* dans la fenêtre Réagir, jamais recommandées et jamais utilisées par l’automatisation. Hyper-V, Proxmox, Azure, AWS, NSX-T, Meraki, TP-Link Omada, le Cisco Catalyst 9800 et RADIUS n’ont pas ce réglage : ils agissent sur l’appareil ou le groupe lui-même, et seulement sur leurs propres invités ou clients, que DENIS ne connaît pas en 4.2 ; eux aussi sont donc listés sous *Autres équipements* (« ne connaît pas cet appareil »).

L’emplacement de la règle n’est pas un réglage : chaque connecteur met sa règle en premier (en tête de la politique, de la couche ou de la liste d’accès que vous nommez dans son formulaire, ou avec la plus haute priorité que l’appareil permet), parce qu’une règle de refus placée sous une règle d’autorisation ne fait rien.

## Dépannage

Quand DENIS refuse, le plan liste chaque refus avec un code, et la fenêtre n’affiche que le refus : rien ne peut être appliqué tant qu’il subsiste.

![La fenêtre Réagir quand DENIS refuse : l’adresse est la passerelle du réseau, et un refus ne peut pas être contourné](../../docs/img/respond-refused.png)

Les plus courants :

| Code | Ce que cela signifie et quoi faire |
|---|---|
| `enforcement_unreadable` | DENIS n’a pas pu lire si l’application des mesures est activée, il ne bloque donc rien. Réessayez ; si cela se répète, vérifiez la base de données. |
| `connectors_unreadable` | DENIS n’a pas pu lire les réglages de ses connecteurs, il n’a donc rien modifié. Réessayez ; si cela se répète, vérifiez la base de données. |
| `enforcement_off` | L’interrupteur d’urgence est désactivé. Un administrateur l’active sous *Réglages → Politique de réponse*. |
| `needs_lab` | Il manque un interrupteur de laboratoire. Le texte nomme lequel. |
| `needs_config` | Le connecteur a d’abord besoin d’un réglage, par exemple le groupe ou le VLAN de quarantaine. Définissez-le dans les réglages du connecteur. |
| `needs_rule_opt_in` | Les blocages de flux exigent *Autoriser DENIS à créer des règles de refus* sur ce connecteur. |
| `paused`, `not_wired` | Le connecteur est en pause (reprenez-le sous *Réglages → Politique de réponse*) ou ne peut pas encore agir dans cette version. Un connecteur en pause ne fait aucune nouvelle modification, mais une levée et une expiration passent encore par lui (4.5). |
| `not_built`, `unsupported` | Voir la matrice. Le texte de `unsupported` dit pourquoi. |
| `not_orchestrated` | Le connecteur n’est pas sur le chemin plan et application. Aucun connecteur de cette version ne le répond plus ; le code reste pour un connecteur ajouté plus tard. |
| `nac_permission` (HTTP 403) | Votre compte n’a pas l’autorisation pour cette action. Un administrateur l’accorde sous *Utilisateurs*. |
| `unknown_capability` | Le connecteur n’a pas de telle méthode pour cette action. |
| `reason`, `duration` | Le motif doit faire de 3 à 200 caractères. La durée doit être de 5 minutes à 365 jours, en minutes entières, ou permanente. |
| `target_kind`, `target` | L’action ne convient pas à la cible (un appareil, un flux ou un port), ou la requête ne nomme aucune adresse utilisable. |
| `target_pair` | L’adresse et l’adresse matérielle de la cible ne vont pas ensemble. Depuis la 4.2.1, le texte dit de quel cas il s’agit : l’adresse n’est pas une que l’appareil a maintenant (le texte nomme son adresse actuelle ; choisissez l’appareil dans l’inventaire), une autre adresse matérielle a été vue avec l’adresse après celle-ci (le texte la nomme), DENIS ne peut pas dire quelle adresse l’appareil a maintenant, parce que celle avec laquelle il a été vu en dernier appartient aussi à un autre appareil (4.11.0), l’appareil choisi n’a plus cette adresse matérielle, ou DENIS n’a pas pu lire l’inventaire. Une ancienne ligne d’un autre appareil, ou une adresse que l’appareil détenait avant de se déplacer, ne fait plus refuser. |
| `own_session`, `protected_self`, `protected_gateway`, `protected_infra` | La cible est votre propre adresse (pour un port de commutateur : l’appareil que vous utilisez se trouve derrière), ou DENIS lui-même, la passerelle (aussi celle qu’une personne a confirmée), ou un serveur DNS ou d’annuaire : un appareil dont une personne a défini ainsi le type. Cela ne change jamais. Pour AWS et Azure, `protected_infra` refuse aussi un serveur qui n’en a que l’air (voir `protected_infra_unconfirmed`), car ces actions ne posent pas cette question. |
| `protected_infra_unconfirmed` (un avertissement à cocher) | L’appareil n’a l’air d’un serveur DNS ou d’annuaire que par un port ouvert (53, 88 avec 389, 636, 3268, 3269) ou par le type que DENIS a deviné (4.10.1 ; avant, c’était refusé). N’importe quel appareil peut ouvrir un tel port, un administrateur peut donc continuer après avoir vérifié que le réseau n’en dépend pas : bloquer un vrai serveur met hors service la résolution de noms ou la connexion. L’automatisation n’agit jamais dans ce cas. Donnez à vos vrais serveurs le type *DNS server* ou *Domain controller* et DENIS les refuse toujours. |
| `server_behind_port` (un avertissement à cocher) | Un serveur DNS ou d’annuaire est derrière le port de commutateur que vous voulez couper ou déplacer avec SNMP : un serveur dont une personne a défini le type, ou un appareil qui en a l’air par un port ouvert ou un type deviné (4.10.1 ; avant, le plan ne le mentionnait pas). Chaque enregistrement de l’appareil compte. L’automatisation n’agit jamais dans ce cas. Quand le serveur n’est devenu connu qu’après le plan, l’application est refusée et un nouveau plan montre l’avertissement. Les actions de port d’un contrôleur gardent leur propre réponse pour un serveur dont une personne a défini le type : elles le refusent (`protected_infra`). |
| `protected_net` | L’adresse est dans un réseau que ce connecteur est réglé pour ne jamais bloquer (son réglage *réseaux protégés*). Vous pouvez changer ce réglage. Quand l’appareil est nommé par son adresse matérielle (une quarantaine depuis la page de l’appareil), le texte nomme l’adresse qui a correspondu et quand elle a été vue pour la dernière fois : son adresse la plus récente, ou une vue dans la journée de sa dernière observation (sept jours pour IPv6). |
| `protected_net_earlier` (un avertissement à cocher) | L’appareil, nommé par son adresse matérielle, a été dans un réseau protégé plus tôt et a été vu depuis à une autre adresse, aujourd’hui, dans un réseau que le connecteur route (quand ses *réseaux routés* sont définis). L’avertissement nomme les deux adresses et leurs heures ; ne le cochez que si l’appareil n’utilise plus l’ancienne. Sans cette observation récente, l’action est refusée. |
| `protected_earlier` (un avertissement à cocher) | DENIS lui-même, une passerelle ou un serveur DNS ou d’annuaire a été vu avec l’adresse seulement plus d’un jour avant sa propre observation la plus récente, et un autre appareil du même site a été vu avec elle depuis (4.2.1). Cochez-le après avoir vérifié que l’appareil protégé n’utilise plus l’adresse. L’automatisation n’agit jamais dessus. |
| `address_in_two_spaces` | L’adresse est utilisée par des appareils de deux espaces d’adressage différents du site (Réglages → Capture → *Espaces d’adressage*, 4.4), un blocage pourrait donc atteindre le mauvais. Nommez l’appareil par son adresse matérielle, ou agissez sur un port de commutateur. Seul un site qui a déclaré des espaces d’adressage est jugé. |
| `protected_connector` | La cible figure sur la propre liste « ne jamais bloquer » de ce connecteur, ou est une adresse de routeur virtuel. |
| `protected_list` | La cible figure sur votre liste « Ne pas toucher » (*Réseau → Disponibilité → Appareils « Ne pas toucher »*). Retirez-la de la liste à cet endroit, avec votre mot de passe, si l’action est voulue. |
| `site`, `egress` | La cible appartient à un autre site que le connecteur, ou le locataire n’est pas autorisé à atteindre cette adresse. |
| `port_class` | Un connecteur qui indique ses propres sortes de ports (Meraki, UniFi, MikroTik, Proxmox, Hyper-V) n’agit que sur un port d’accès. Il refuse un trunk, une liaison montante, un membre de port-channel, un port de gestion, ou un port dont il ne peut pas dire la sorte. |
| `port_list_missing` | Le contrôleur UniFi n’a pas renvoyé la liste des réglages de chaque port (4.11.0 ; avant, un avertissement à cocher). DENIS réécrit cette liste en entier, les réglages des autres ports pourraient donc être perdus. Réessayez, ou modifiez le port dans le contrôleur. Voir [UniFi](nac/unifi.md). |
| `self`, `gateway`, `own_switch`, `management_port`, `mirror_port` | Une action sur un port de commutateur qui couperait DENIS : le port derrière lequel se trouve DENIS, la passerelle ou le chemin vers le commutateur, le port de gestion du commutateur, ou un port miroir (SPAN), qui transporte la copie du trafic que DENIS lit (le couper rendrait DENIS aveugle). Cela ne change jamais. |
| `denis_path` | Un port de commutateur vers un autre commutateur que DENIS lit, ou vers la racine de l’arbre couvrant (spanning tree), où DENIS ne peut pas montrer que son propre chemin vers le commutateur passe par un autre port (sa propre adresse matérielle, ou celle de la passerelle quand DENIS est dans un autre réseau, apprise sur un autre port de ce commutateur). Refusé, et non un avertissement (4.2). Voir [Commutateurs](switches.md#ce-que-denis-refuse-quoi-que-vous-confirmiez). |
| `snapshot_truncated`, `unreadable` | La table de transfert du commutateur n’a été lue qu’en partie, ou une liste avec laquelle DENIS juge le port n’a pas pu être lue. Relisez le commutateur ; consultez *Santé* si cela persiste. |
| `multiple_ports`, `arp_conflict`, `already_down`, `already_disabled`, `no_fdb`, `fdb_unmapped` et les autres codes de commutateur | Depuis la 4.2, chaque refus de commutateur a son propre code (avant, ils arrivaient sous un seul `observe`). Le texte dit quoi faire. |
| `uplink`, `switch_behind`, `trunk`, `trunk_port`, `lag_member`, `cdp_neighbour`, `class_unknown`, `behind_port` (avertissements à cocher) | Un port de commutateur qui n’est pas un simple port d’accès : une liaison montante vers un autre commutateur que DENIS lit, un trunk, un membre d’agrégation, un voisin CDP, un port Cisco de sorte inconnue, ou un équipement appris derrière lui. Depuis la 4.2, ils ne sont plus refusés : un administrateur peut couper un tel port **à la main uniquement**, après avoir coché chaque avertissement dans le plan et de nouveau à l’application, avec le motif, le mot de passe et le nom du port tapé. Chaque avertissement dit ce qu’il y a derrière le port et ce qu’il coupe. DENIS ne propose jamais un tel port, et l’automatisation et Autopilot n’agissent jamais dessus. Voir [Commutateurs](switches.md#les-ports-qui-ne-sont-pas-de-simples-ports-daccès--à-la-main-seulement-avec-des-avertissements-à-cocher). |
| `conflict` | Une autre action de DENIS est déjà active sur cette cible. Levez-la ou prolongez-la. Depuis la 4.5, un commutateur nommé par son adresse matérielle est une seule cible, quelle que soit la façon dont l’adresse est écrite, et un client bloqué par son adresse matérielle (UniFi, Meraki, Omada, Wi-Fi MikroTik) est une seule cible, que l’action ait été planifiée à partir de son adresse ou de son adresse matérielle. |
| `max_rules` | Le connecteur détient déjà le nombre maximal de règles DENIS permis (50 par défaut). |
| `cap_reached` | La limite horaire est épuisée. Attendez, ou augmentez-la sous *Réglages → Politique de réponse*. |
| `same_subnet`, `no_endpoint_here` | Refus de flux, expliqués sous *Bloquer une connexion*. |
| `no_effect`, `effect`, `observe` | Le connecteur n’a pas pu dire ce qu’il modifierait ou avec quoi il annulerait, DENIS n’agira donc pas. |

Chaque endroit qui demande « est-ce un appareil protégé » le demande pour l’appareil entier (4.10.1) : pour toutes les
lignes que DENIS a pour son adresse matérielle, sur chaque site, et pour les autres interfaces qui lui sont liées. Une
seule ligne qui dit passerelle, DENIS lui-même, ne pas toucher ou industriel les protège toutes, pour un appareil,
pour le port où il se trouve et pour chaque connecteur.

Autres situations :

* **`unconfirmed`.** DENIS n’a pas obtenu de réponse claire. Utilisez la *vérification* de l’action (ou *Vérifier maintenant* sur un port de commutateur) pour relire
  l’appareil. Une modification confirmée reste active ; une modification disparue devient `restored_elsewhere` (depuis la 4.6.1, seulement après une deuxième
  lecture concordante, voir *Dérive*).
* **L’appareil ne pouvait pas le dire (4.6.1).** Une réponse que DENIS ne peut pas lire (une réponse vide ou illisible à une lecture), ou un groupe qui
  n’est plus trouvé sous le nom que l’action a enregistré (renommé ou supprimé sur PAN-OS ou FortiGate, ou un groupe NSX en dehors
  du domaine dans lequel l’action a été faite), est « impossible à dire », jamais « levé » : la levée ne retire rien et l’action reste
  ouverte (*Le pare-feu n’a plus de groupe …*). Vérifiez l’appareil ; si l’adresse n’est plus bloquée, marquez l’action
  comme résolue à la main. DENIS n’écrit jamais non plus un groupe à partir d’une telle réponse.
* **D’autres sortes qui distinguent « impossible à dire » de « levé » (4.6.2).** La même règle vaut maintenant pour le Cisco ASA (un groupe de blocage ou
  une liste d’accès introuvable sous son nom, ou lu comme vide, alors que les objets de DENIS sont toujours là), FDM, Check Point,
  Juniper SRX et SonicWall (un groupe ou un ensemble d’adresses introuvable sous son nom alors que l’objet de DENIS est là), FMC (un groupe ou
  un objet dynamique est cherché par son nom puis par l’identifiant que l’action a enregistré, un renommage dans FMC est donc suivi ; un introuvable
  sous les deux est « impossible à dire ») et MikroTik (une lecture de table à laquelle on répond par autre chose qu’une liste). Une réponse de FMC
  illisible, ou une correspondance dont DENIS ne peut pas lire l’adresse, n’est jamais « aucune correspondance » (documenté à partir du code).
* **Présent mais modifié est un écart (4.6.2).** Un objet encore en vigueur mais modifié sur l’appareil garde l’action
  ouverte comme un écart ; il n’est jamais lu comme disparu, et la deuxième lecture ne clôt pas l’action : l’objet de DENIS toujours dans le
  groupe de blocage avec une autre adresse ou une description ou un commentaire modifié (Check Point, Juniper SRX, SonicWall, FDM, FMC), une
  entrée de liste ou une règle de flux MikroTik dont le commentaire ne porte plus la marque de DENIS, une entrée de liste MikroTik désactivée, et une
  règle drop MikroTik restreinte par un autre critère (une interface, un port). Une entrée ou une règle MikroTik qui a perdu la marque n’est pas
  retirée par la levée, qui le dit et reste ouverte : vérifiez-la sur le routeur. Sur le Juniper SRX, la levée retire de l’ensemble d’adresses un objet
  dont la description a été modifiée et laisse l’objet (listé comme laissé derrière) ; avant la 4.6.2, cette levée
  était définitivement refusée.
* **Une règle rétrécie est un écart (4.10.1).** Une règle de DENIS que quelqu’un a inversée, mise sur un horaire ou
  limitée à des utilisateurs, des services ou des lieux ne bloque plus ce que dit l’action, elle est donc montrée
  comme un écart (OPNsense, FortiGate, Palo Alto, Check Point, FDM ; FMC, UniFi et WatchGuard le faisaient déjà). Non
  comparé : le contenu des objets d’adresse dans un groupe à vous. Testé avec des réponses simulées, pas sur les
  appareils.
* **Les contrôleurs et les clouds lisent de la même façon (4.6.2).** Une levée qui ne trouve pas ce qu’elle doit annuler est « impossible à dire » sur
  ces sortes aussi : un contrôleur TP-Link Omada ou le Meraki Dashboard qui ne connaît plus le client (Meraki est aussi interrogé dans
  le réseau où le blocage a été fait, et non dans le réglage actuel), une réponse AWS qui ne liste pas une interface enregistrée (seul
  le « not found » d’EC2 prouve qu’elle a disparu), une interface ou un NSG Azure introuvable alors que le connecteur utilise maintenant une autre adresse Resource
  Manager ou un autre annuaire que ceux avec lesquels l’action a été faite, et un ensemble d’IP de quarantaine Proxmox qui n’est pas listé sous son
  nom. L’action reste ouverte ; vérifiez l’appareil et marquez-la comme résolue à la main. Une réponse que DENIS ne peut pas lire n’est jamais une liste
  vide : la liste d’ACL de port Hyper-V (lue avec ses deux champs en texte), les ensembles d’IP Proxmox, les listes du contrôleur Cisco 9800
  et les agrégations de liens Meraki (le port est alors refusé). Un blocage Meraki d’un client dont DENIS ne peut pas réécrire
  la politique telle quelle (une politique par SSID) est refusé au plan. Une option d’invité Proxmox qui n’était pas définie avant l’isolement est
  remise comme non définie, jamais comme ACCEPT. Documenté à partir du code ; les points Hyper-V et Proxmox attendent un passage en laboratoire.
* **WatchGuard lit toute sa liste (4.7.0, Expérimental).** Le connecteur WatchGuard lit la liste Blocked Sites page par
  page jusqu’à la fin, et ne dit qu’une adresse n’y figure pas que lorsque toutes les pages ont été lues et que toutes les autres entrées concernent manifestement
  autre chose ; un indicateur de pagination absent ou erroné, une entrée sans son identifiant, son appareil, son adresse ou sa description, ou plus de pages que
  DENIS n’en lit, est « impossible à dire ». Une levée ne retire l’entrée de DENIS qu’après avoir lu qu’elle est toujours là et porte toujours
  la marque de l’action, où qu’elle soit dans la liste (par la liste, ou l’entrée lue par son identifiant enregistré) ; quand elle ne peut pas
  le dire, elle ne retire rien, l’action reste ouverte et la levée dit quoi faire. Une levée est confirmée par un déploiement
  terminé qui a commencé après l’heure propre à WatchGuard Cloud de sa réponse à la suppression, quand il en a donné une, et dit à partir
  de quand un déploiement compte. Voir [WatchGuard Firebox](nac/watchguard.md). Documenté à partir du code et de la documentation
  du fournisseur ; non exécuté contre un compte réel.
* **Seule une modification vraiment disparue ferme une action (4.10.1).** Chaque capacité dit exactement ce qu’il y a
  sur l’appareil : en vigueur, modifiée sur place, configurée mais pas déployée, ou disparue. Une réponse qui dit
  seulement « pas telle que DENIS l’a définie » est « impossible à dire » et garde l’action ouverte. « Pas là » seul
  ne veut dire « disparu » que lorsque la modification est une seule valeur sur l’appareil (un client est bloqué ou
  non, un port est en marche ou coupé).
* **La moitié d’un blocage est un écart (4.6.2).** Un blocage fait de plusieurs parties dont certaines sont encore là est un écart,
  jamais « disparu » : un blocage de flux Azure avec une règle manquante, modifiée ou devancée par une règle d’autorisation, la moitié d’un isolement
  ou d’un blocage de flux Hyper-V, un blocage de flux Proxmox avec une règle manquante ou repoussée plus bas, et un isolement Proxmox avec une politique DROP restante
  alors que le pare-feu est actif. Une entrée de liste d’accès Wi-Fi ou une entrée DNS statique MikroTik dont le commentaire a perdu la marque de DENIS, et une
  règle de refus FDM ou FMC renommée sur l’appareil (nommant toujours les propres objets de l’action), se lisent de la même façon ; la règle renommée est
  retirée par la levée, les entrées MikroTik sont laissées à une personne pour vérification.
* **Déploiements FDM et FMC (4.6.2).** La levée d’un blocage FDM est confirmée par le déploiement propre à la levée, ou par une
  liste en attente qui ne contient rien de DENIS ; le déploiement du blocage lui-même ne compte plus comme preuve. Quand les étapes propres à
  DENIS n’enregistrent aucun déploiement mais que le déploiement de quelqu’un d’autre a publié le blocage (sur FDM, la liste en attente contient alors le retrait
  de l’objet de DENIS), la levée ou l’annulation d’un blocage échoué déploie le retrait, après la vérification habituelle des modifications des autres,
  et la levée n’est confirmée que lorsque plus rien de l’action n’est en attente.
* **Un commutateur qui reste occupé (4.6.1).** DENIS ne fait qu’une modification à la fois sur chaque commutateur. Un blocage ou une levée qui trouve encore
  une autre modification de DENIS en cours après une attente de 30 secondes est refusé avant tout envoi (*Une autre modification de DENIS est encore
  en cours sur ce commutateur*) ; réessayez. Avant la 4.6.1, DENIS continuait après l’attente.
* **L’enregistrement n’a pas pu être écrit (4.6.1).** Une modification arrivée sur l’appareil mais dont la base de données n’a pas pris le résultat reçoit
  la réponse *non confirmé*, jamais terminé. Une action automatique (une règle, Autopilot, une liste) redemande juste avant d’écrire si sa source peut
  encore agir (automatisation activée, règle inchangée et toujours automatique, son administrateur ou son lien MSP toujours autorisé) et n’envoie
  rien sinon. Si l’étiquette qui marque les objets de DENIS sur les appareils ne peut pas être lue, l’action est refusée (`owner_tag`) ; aucune
  nouvelle étiquette n’est jamais créée à sa place.
* **Un port de commutateur coupé par le premier contrôle de port (avant la 4.2).** Un tel enregistrement n’a pas d’échéance : la tâche d’expiration et la
  tâche de réconciliation le laissent, et *Santé* le compte dans la note des actions sans échéance (voir *Actions sans échéance*). *Activer* (ou *Lever*) remet le port en service
  et le relit. DENIS le refuse quand le commutateur a été retiré, n’a pas d’identifiant d’écriture ou a une autre adresse, ou quand le port
  à cet index porte maintenant un autre nom ; l’enregistrement reste alors. Remettez vous-même le port en service sur le commutateur et fermez l’enregistrement
  avec *Résolu à la main* (le mot de passe est nécessaire ; 4.7.0). DENIS lit d’abord le port : toujours coupé, rien n’est fermé
  (`still_present`) ; en service, l’enregistrement est fermé comme vérifié ; DENIS ne peut pas le lire, seule votre case cochée le ferme, « sur votre parole ». Il
  n’écrit rien sur le commutateur. Le journal des états donne la raison `resolved_by_hand` ; une levée par DENIS lui-même est
  `legacy_port_release` (avant la 4.7.0, elle affichait aussi `resolved_by_hand`).
* **`rollback_failed`.** DENIS n’a pas pu l’annuler, et c’est toujours en vigueur. DENIS réessaie de lui-même ; vous
  pouvez réessayer maintenant ou, si vous l’avez retiré vous-même sur l’appareil, le marquer comme résolu à la main
  (le mot de passe est nécessaire). Regardez l’appareil et les étapes de l’action avant de faire l’un ou l’autre.
  *Résolu à la main* lit d’abord l’appareil et est refusé (`still_present`) tant que quelque chose de la modification
  de DENIS est encore là : en vigueur, modifié par quelqu’un (un écart), configuré et pas encore déployé, ou une
  étiquette PAN-OS encore enregistrée alors que le groupe ne liste pas l’adresse (4.7.0 ; avant, une modification
  changée ou non déployée recevait la réponse *impossible à dire* et la case cochée fermait l’enregistrement).
  Levez-le plutôt : la levée le retire et le relit. Depuis la 4.10.1, un cas a une issue : quand quelqu’un a modifié
  ce que DENIS a créé et que la levée le laisse donc en place (une règle Check Point, certaines options du pare-feu
  d’un invité Proxmox), la requête répond `edited_on_device`, et vous pouvez confirmer que vous le reprenez.
  L’enregistrement se ferme alors comme *Modifié en dehors de DENIS* (raison `taken_over` dans le journal des états,
  une entrée d’audit propre) ; rien n’est envoyé à l’appareil, et DENIS ne surveille plus ce qui y reste et n’y met
  plus fin. Un retrait qui attend parce que quelqu’un d’autre a des modifications en attente sur l’appareil (PAN-OS
  sans commits limités, Check Point, FDM, groupes réseau FMC, Juniper, SonicWall : le commit ou le déploiement dont
  DENIS a besoin publierait leur travail) le dit (*Le retrait attend : …*, code `held_by_pending` dans la vérification
  de la ligne) et est retenté toutes les 5 minutes au lieu du recul croissant ; le plan d’une telle action le dit à
  l’avance.
* **`restored_elsewhere` après un redémarrage.** Un commutateur redémarré depuis l’action a perdu la modification de DENIS (elle n’est que dans la
  configuration en cours). Quand la durée de fonctionnement du commutateur est plus courte qu’à l’application, la ligne le dit et le journal des états
  porte la raison `device_restarted` au lieu de `drift`.
* **Un orphelin est listé.** Un objet nommé `denis-...` sur un appareil n’est pas comptabilisé. Vérifiez qu’il est vraiment à DENIS,
  puis retirez-le par l’API.
* **Dérive (`restored_elsewhere`).** Quelqu’un a modifié l’appareil à la main, ou il a redémarré. DENIS ne réapplique pas. Lancez une nouvelle
  action si vous la voulez encore. Depuis la 4.6.1, une seule lecture sans la modification ne clôt pas l’action : la ligne reste telle quelle
  et le dit (*L’appareil n’a pas montré la modification de DENIS cette fois*, `absent_once` dans sa vérification), et la vérification suivante (au
  moins une minute plus tard, en général au passage horaire suivant) ne la clôt que si la modification est toujours absente. Une lecture qui montre
  la modification entre-temps recommence le décompte. La levée reste possible pendant tout ce temps.
* **Une requête répétée.** Une requête envoyée deux fois renvoie la première réponse avec `"replayed": true` et ne touche pas
  l’appareil une seconde fois. Une application refusée avant toute écriture (une case manquante, un motif trop court, la limite
  horaire) ne consomme pas son plan : la renvoyer répond le même refus, ou passe une fois la cause disparue (4.5).
* **DENIS arrêté au milieu (une mise à jour, un redémarrage, un bail HA perdu)** (4.5). Une action conserve l’échéance
  qu’elle devait avoir dès le moment où elle est écrite, une action interrompue se termine donc quand même à temps (au
  pire en retard, et c’est dit). Une action *Démarrage* ou *En cours de retrait* qui ne bouge pas pendant deux minutes
  dit que cela prend plus de temps que d’habitude et quand DENIS la regardera de nouveau (`stalled_until` dans l’API)
  : dix minutes après son arrêt quand un autre démarrage de DENIS l’a laissée, 45 minutes quand celui-ci peut encore y
  travailler (un commit ou un déploiement de pare-feu peut prendre autant). Quand l’heure écrite sur l’action est dans le futur (une horloge qui avançait), les dix minutes comptent à partir du moment où ce DENIS a examiné pour la première fois une telle action, et sur une paire HA pas avant que ce nœud soit devenu le leader (4.10.1). Une application interrompue qui avait fait
  certaines de ses étapes devient *Partiellement fait*, est levée à son échéance et peut l’être maintenant ; une sans
  étape enregistrée devient *Non confirmé*, garde son échéance et ne devient *Échec* que lorsqu’une deuxième lecture,
  lors d’une vérification ultérieure, ne trouve pas non plus la modification (4.10.1 : un appareil lent peut encore
  l’avoir faite ; une étiquette Palo Alto est fermée dès la première). *Résolu à la main* sur une action
  *Partiellement fait* n’est accepté que sur votre parole (la case), parce que la lecture de l’appareil ne peut pas
  montrer la partie faite. Une action *Terminer les sessions* interrompue, ou non confirmée, quitte d’elle-même la
  liste active (elle n’a rien à annuler).
* **Pendant une mise à jour** (4.6.0). Chaque modification que DENIS fait sur un appareil passe par un même portillon. Pendant que DENIS remplace son
  programme (quelques secondes), toute application, levée, prolongation, suppression d’un objet resté, test d’écriture et remise en service de port est refusée
  avec `updating` et rien n’est envoyé : réessayez une minute plus tard ; la tâche d’expiration et les vérifications horaires réessaient
  d’elles-mêmes. Tant qu’une version fraîchement installée n’est pas encore confirmée (quelques minutes), seul ce que DENIS lancerait de
  lui-même attend : aucun blocage automatique par une règle, une liste ou Autopilot n’est fait (`update_unconfirmed`, la suggestion reste
  pour une personne, rien n’est mis en file), et le réenregistrement d’une étiquette Palo Alto perdue ainsi que la réparation d’une chaîne de noms
  MikroTik attendent la vérification suivant la confirmation. Les levées, les expirations et ce qu’une personne demande s’exécutent, avec une
  exception depuis la 4.6.1 : tant que revenir de cette mise à jour restaurerait la base de données depuis sa copie, le nouveau
  blocage, la nouvelle quarantaine ou le nouveau port coupé d’une personne sont refusés aussi (`update_unconfirmed_restore`, rien n’est envoyé ni enregistré ; la
  copie restaurée ne le connaîtrait pas alors que l’appareil le conserve ; voir docs/updates.md). Un test d’écriture
  d’un commutateur et la suppression d’un objet resté sont refusés sur un nœud de cluster qui n’est pas le leader (`not_leader`),
  et une prolongation est refusée quand l’application des mesures a été désactivée après l’ouverture de la fenêtre.
* **Une suppression qui répond par une erreur.** Avant de déclarer une suppression échouée, DENIS relit l’appareil : quand la modification
  a disparu (elle avait déjà été retirée, ou l’appareil a répondu « not found »), l’action est *Levée* et la réponse de l’appareil
  est citée (4.5).
* **Changer l’objet dans lequel un connecteur écrit alors qu’il a des actions actives** (4.6.2). Une modification d’un réglage d’objet (l’
  alias, le groupe d’adresses, la liste d’adresses, l’étiquette ou le groupe de sécurité dans lequel le connecteur met les blocages) est refusée de la même façon
  (`409 live_actions`, les clés modifiées dans `settings`) tant que le connecteur a des actions actives. Tant que des blocages faits par l’ancienne
  route *Bloquer…* sont en vigueur, elle est refusée avec `409 legacy_object_in_use`, qu’on ne peut pas confirmer pour passer outre : ces enregistrements ne
  nomment pas leur objet, leur levée chercherait donc dans le nouveau. Levez-les d’abord, puis changez le réglage.
* **Retirer un connecteur, ou changer son adresse, alors qu’il a des actions actives** (4.5). Refusé avec `409`
  (`code: live_actions`, les identifiants d’action dans `actions`) : levez-les d’abord, pour que DENIS retire ce qu’il a mis sur l’appareil.
  Pour passer outre quand même et laisser ces modifications sur l’appareil, confirmez-le : `DELETE /api/nac/connectors/{id}?acknowledge=live_actions`,
  ou `"acknowledged": ["live_actions_elsewhere"]` dans la mise à jour. Envoyez avec elle les identifiants d’action qui
  vous ont été montrés (`&actions=4,5`, ou `"acknowledged_actions": [4, 5]`) : quand une autre action a commencé
  entre-temps, DENIS refuse de nouveau et les nomme toutes (4.11.0). Une action faite par un connecteur qui pointe
  désormais vers un autre
  appareil n’y est jamais levée, relue ni prolongée : sa levée finit en *Retrait échoué* avec la raison, et vous retirez la
  modification sur l’ancien appareil et la marquez comme résolue à la main. L’endroit sur lequel un connecteur agit compte autant que son adresse : un changement
  de locataire, d’abonnement ou de groupe de ressources (Azure) est aussi « un autre appareil », de même qu’un changement de site d’un contrôleur
  UniFi (4.9.0 ; une action enregistrée avant cela est jugée par le site que son enregistrement nomme ; Omada enregistre le site
  du blocage et lève à cet endroit). Un connecteur qui enregistre son propre emplacement avec
  l’action (une région AWS, un VDOM FortiGate, un système virtuel PAN-OS) lève à cet endroit même après un changement du réglage. Une
  action enregistrée avant que ces informations soient stockées est jugée par l’adresse seule.
* **Restes après un changement de réglages** (4.10.1) : sur FortiGate, Palo Alto, Check Point, NSX, Proxmox, UniFi
  (politiques de pare-feu) et WatchGuard Cloud, la recherche d’objets restants regarde aussi aux endroits (VDOM, vsys,
  couche, politique, ensemble d’IP, site, Firebox) que des actions antérieures du connecteur ont enregistrés, pas
  seulement à ceux que ses réglages nomment maintenant.
* **La suppression d’un orphelin** (un objet portant la marque de DENIS et un identifiant d’action) est refusée quand la ligne du registre de cette action
  ne peut pas être lue : DENIS ne peut alors pas dire que l’objet n’appartient à aucune action active.
* **Une suggestion fermée entre-temps.** Une suggestion de blocage que quelqu’un a approuvée, écartée, ou qui a expiré, ne peut plus être
  planifiée ni appliquée (`prompt_closed`, `409`). Planifiez plutôt l’action depuis l’appareil (4.5).
* **Une modification configurée mais pas déployée** (4.5). Un connecteur capable de le dire (aucun pour l’instant ; les paquets de fournisseur l’ajoutent) indique quand la
  modification de DENIS est configurée sur l’appareil mais pas encore en vigueur, ou toujours là mais affaiblie (plus en premier, désactivée,
  modifiée). L’action reste alors active (*Non confirmé*, ou en vigueur avec la différence énoncée) et n’est jamais clôturée comme
  *Modifié en dehors de DENIS*.
* **Un chemin vers un compte qui peut plus** (4.10.1). Personne ne donne des autorisations qu’il n’a pas, et personne
  ne prend non plus le contrôle d’un compte qui les a : en refaire un administrateur activé, réinitialiser son mot de
  passe ou y lier une identité d’authentification unique demande un appelant qui a chaque autorisation enregistrée
  pour ce compte (`nac_holder_protected`, `403`). Sinon, retirez d’abord les autorisations (inscrit à l’audit), ou
  utilisez `denis user reset` et `denis user enable` sur le serveur.
* **La dernière personne qui peut lever.** Désactiver, rétrograder ou supprimer le dernier administrateur qui peut
  lever des actions d’un type encore actif est refusé, comme le retrait de l’autorisation (`nac_last_holder`, `409`)
  (4.5). Un administrateur limité à certains sites ne compte que pour les actions qu’il peut lever (équipement lié à
  un site qu’il peut modifier), et limiter un compte à certains sites est refusé de la même façon (4.10.1). Supprimer
  une telle limite est toujours possible.

Une aide plus générale se trouve sur la page [Dépannage](troubleshooting.md).

## Automatisation

**Hautement expérimentale. Désactivée par défaut.** L’automatisation signifie que DENIS bloque ou met en quarantaine un appareil sans demander à personne.
Il y a trois niveaux :

* **Niveau (a), rien.** C’est ainsi que DENIS fonctionne tant que vous ne le changez pas. Une personne planifie, confirme et applique chaque action.
* **Niveau (b), application automatique par des règles.** Une politique que vous marquez pour cela peut bloquer ou mettre en quarantaine un appareil d’elle-même
  quand l’appareil enfreint cette politique de façon répétée. Aucune IA n’intervient : la règle est celle que vous avez écrite.
* **Niveau (c), Autopilot peut bloquer.** Encore plus expérimental, et un interrupteur distinct sous le niveau (b) : il exige que le niveau (b) soit activé,
  son propre avertissement, la phrase tapée **LET AUTOPILOT BLOCK**, votre mot de passe, Autopilot actif après sa période d’observation, au
  moins 7 jours de relevés « aurait bloqué » dont au moins 10 ont été jugés par une personne et 95 % concordent. Autopilot peut alors
  mettre en quarantaine (ou bloquer) un appareil ordinaire pendant au plus 24 heures quand une règle ou un détecteur signale un constat de
  gravité élevée. Il n’agit jamais sur la seule opinion du modèle, jamais sur des appareils OT ou d’infrastructure, et tout passe par
  le même chemin, les mêmes limites, le même interrupteur d’urgence et le même audit que toute action. Voir [Autopilot peut bloquer](autopilot.md#autopilot-peut-bloquer-expérimental).

### Activer le niveau (b)

*Réglages → Politique de réponse → Automatisation (expérimentale)* a un seul interrupteur. L’activer exige, tout à la fois :

* un administrateur connecté qui peut agir sur le réseau (pas un jeton API, pas `--insecure-no-auth`, pas un compte limité à
  certains sites) et qui détient les autorisations de bloquer un appareil **et** de le mettre en quarantaine ;
* à nouveau le mot de passe de l’administrateur ;
* la phrase tapée **AUTOMATIC ENFORCEMENT** (les majuscules ne comptent pas, les espaces autour ne comptent pas, tout le reste est refusé) ;
* les deux interrupteurs de laboratoire (connecteurs expérimentaux et actions expérimentales) et l’interrupteur d’application des mesures activés.

Le **désactiver** tient en un clic pour n’importe quel administrateur, sans mot de passe. Cela désactive aussi le niveau (c). Les actions qui
sont déjà en cours gardent leur échéance et peuvent être levées à tout moment.

### Quelles règles participent

Activer l’automatisation ne fait rien en soi. Une règle participe seulement quand vous choisissez **Réagir automatiquement** sous
la règle (« Quand cette règle correspond », voir [Réagir automatiquement](#réagir-automatiquement)) : l’action, le
connecteur et sa méthode, la durée, et une période d’essai d’au moins 7 jours avant qu’elle agisse. Le bouton *Marquer une politique...* de la 4.1 a
disparu en 4.2, et l’API des politiques ne pose plus de marque (il faisait agir une politique immédiatement, sans la période d’essai).
**Chaque modification de la politique efface la marque**, et la règle revient à « préparer », parce que ce que vous aviez approuvé était la
politique telle qu’elle était. Une marque n’agit qu’à côté du réglage automatique propre à la règle, activé pour de bon, nommant la même
action, le même connecteur et la même méthode.

### Ce que DENIS fait de lui-même, et ce qu’il ne fait jamais

Quand une politique marquée produit une suggestion de blocage, DENIS construit le même plan qu’une personne verrait et l’applique par
le même chemin, avec la règle comme auteur :

* **Toujours limité dans le temps.** L’action dure la plus courte de ces durées : celle de la politique, la durée automatique maximale que vous avez fixée et
  7 jours. La valeur par défaut est de 1 heure. Une action automatique n’est jamais permanente.
* **Aucun avertissement.** Si le plan a un refus ou un avertissement, rien n’est fait et la suggestion reste ouverte pour une personne.
  DENIS vous dit « Application automatique ignorée » et pourquoi.
* **Limites.** Les actions automatiques comptent dans la limite horaire de toute l’application des mesures, et dans leur propre limite (de 1 à 10 par
  heure, 3 par défaut). Une politique peut en provoquer au plus 2 par heure. Un appareil reçoit au plus une action automatique en 24 heures, même si
  vous avez annulé la première. Un flot d’alertes ne peut pas dépasser ces limites.
* **Récent et postérieur à la marque.** Seule une violation vue dans les 15 dernières minutes, et après le marquage de la politique, peut la déclencher.
* **Seulement sur des éléments de preuve que DENIS a vus en entier** (4.8.0). L’automatisation attend, et laisse la suggestion à une personne,
  tant que l’analyse de la capture propre à cette installation a plus de 60 secondes de retard sur le réseau (code
  `analysis_behind` ; elle agit une fois que l’analyse a rattrapé) ; quand une lacune de couverture de l’interface principale (trames
  perdues, capture bloquée ou à l’arrêt), ou une fenêtre de trafic qui n’a pas été jugée, chevauche la fenêtre de dix secondes de
  la dernière violation (pour une règle de surveillance IT ou OT, à partir de la plus ancienne de ses deux correspondances), ou qu’une telle lacune est ouverte maintenant (code
  `analysis_behind` ; toute trame perdue à cet endroit compte, parce qu’elle pourrait être celle qui aurait montré le contraire ; voir
  [Visibilité](visibility.md)) ; et quand l’adresse actuelle de l’appareil a été vue pour la première fois après la violation (IPv4 ; pour un
  appareil qui n’a que des adresses IPv6, quand toutes sont plus récentes que la violation ; lu dans l’appareil enregistré, qui
  suit l’inventaire en direct à environ deux secondes près ; code `target_changed_since_evidence`). Une violation de plus de
  15 minutes porte le code `evidence_stale`. Le code figure dans l’entrée d’audit `nac.automation.rules.skipped` et,
  à côté de la phrase, dans la réponse en attente (`auto_skipped_code`). L’action d’une personne n’est pas retenue par ces
  vérifications. Un miroir débranché, retiré ou éteint n’arrête pas l’automatisation. Le blocage par Autopilot (niveau (c),
  Expérimental) passe les mêmes vérifications, sur la fenêtre du constat sur lequel il agit. La vérification des 60 secondes mesure le retard du collecteur, pas celui d’une
  voie de détection en retard : une violation trouvée dans une fenêtre jugée tard n’est retenue que par la règle de fraîcheur de 15 minutes.
* **Pas pendant une mise à jour.** Pendant que DENIS installe une mise à jour, et jusqu’à la confirmation de la nouvelle version (quelques minutes), il
  ne lance aucune action automatique ; la suggestion reste ouverte pour une personne, et rien n’est mis en file (4.6.0).
* **Jamais sur** DENIS lui-même, la passerelle, les appareils industriels (OT), ni l’infrastructure réseau et serveur (routeurs, commutateurs,
  pare-feu, points d’accès, serveurs). Les garde-fous qui s’appliquent à tous s’appliquent aussi ici : les ports de gestion, le port derrière lequel se trouvent DENIS ou
  la passerelle, et les adresses de vos listes « ne jamais bloquer ». Une liaison montante, un trunk ou un autre port qui n’est pas un
  simple port d’accès porte toujours un avertissement, l’automatisation n’agit donc jamais dessus (une personne le peut, à la main).
* **Pas sur un appareil que quelqu’un d’autre vient de déplacer sous la règle** (4.10.1). Les étiquettes, le type, la
  zone, le niveau Purdue et le profil de discrétion d’un appareil décident des règles qui s’y appliquent, et un éditeur ou
  un jeton d’API peut les modifier. DENIS enregistre qui a modifié en dernier l’un de ces champs. Quand c’était
  quelqu’un d’autre qu’un administrateur complet (un éditeur, un administrateur limité à certains sites, un jeton
  d’API, un lien d’appareil prévu, une approbation par téléphone, un client relayé), l’automatisation laisse
  l’appareil à une personne pendant 24 heures et jusqu’à ce que la règle soit marquée de nouveau après la modification
  (code `placement_changed`, aux mêmes endroits que les codes ci-dessus). Pour marquer de nouveau une règle,
  ouvrez-la, tapez votre mot de passe sous *Réagir automatiquement* et enregistrez sans modification : l’essai et
  l’état en service restent. Pour le blocage par Autopilot, désactivez-le puis réactivez-le. Le marquage confirme
  chaque appareil modifié jusque-là, regardez-les donc d’abord (l’historique d’un appareil dit qui a modifié quoi).
  L’action propre d’une personne n’est pas retenue, et un appareil modifié pour la dernière fois avant la 4.10.1 ne
  l’est pas non plus.
* **Vérifié à chaque fois.** L’administrateur qui a activé l’automatisation doit toujours exister, être toujours un administrateur
  actif sans limite de site et détenir toujours l’autorisation. Sinon, l’automatisation s’arrête d’elle-même, le dit sur tous les
  canaux de notification et écrit `nac.automation.suspended` dans le journal d’audit. Une lecture de base de données qui échoue pendant cette
  vérification n’arrête rien : ce passage ne fait rien, et le passage suivant vérifie de nouveau. Un interrupteur de laboratoire désactivé a le même effet. L’interrupteur
  d’application des mesures désactivé l’arrête sans la suspendre. L’administrateur qui a activé pour de bon la réponse automatique d’une règle
  est vérifié aussi : un administrateur qui a perdu l’autorisation ou a été désactivé renvoie cette règle à « préparer », avec un
  avis. Une règle encore en période d’essai se contente de noter ce qu’elle aurait fait, elle ne suspend donc jamais l’automatisation.
* **Seulement le leader.** Sur un cluster, seul le leader agit. La base de données refuse les écritures d’un leader qui a perdu son bail
  (la barrière d’écriture, Expérimentale comme la paire entière), mais une modification déjà en route vers un appareil ne peut pas être rappelée.
  Depuis la 4.6.2, chaque requête de l’application automatique qui modifie quelque chose redemande le bail juste avant de
  partir (voir [Réponses actives](#réponses-actives)). Traitez l’automatisation sur un cluster avec une prudence particulière.

### Annuler

Chaque action automatique est annoncée sur tous les canaux de notification (gravité élevée, jamais filtrée) avec l’appareil, la
politique, l’échéance et un lien **Annuler** : `<public address>/#/enforcement/action/<id>?undo=1`. Le lien ne fait qu’ouvrir la
console. Rien ne change tant que vous n’appuyez pas sur **Annuler** dans la console, connecté : un aperçu de lien par courriel ou par messagerie ne peut donc rien annuler. Annuler
est une levée ordinaire par le même chemin (elle fonctionne avec l’application des mesures désactivée, et exige l’autorisation de l’action).
Un lien nomme une seule action et ne fonctionne qu’une fois.

### Niveau (c) : laisser Autopilot bloquer

Sous « Laisser Autopilot bloquer » dans la même boîte. L’interrupteur est grisé tant que toutes les lignes au-dessus ne disent pas *Oui*. Il est audité sous
`nac.automation.autopilot` (activation, désactivation, qui, la phrase tapée, les chiffres de concordance), `nac.automation.autopilot.run` pour chaque
blocage, `nac.automation.autopilot.refused` pour chaque refus (y compris une suggestion refusée du modèle), et
`nac.automation.suspended` quand il s’arrête de lui-même. Les blocages d’Autopilot figurent dans le registre avec l’auteur `autopilot`, avec la décision comme
origine. Ils comptent dans la limite horaire de toute l’application des mesures et dans la limite automatique du niveau (b) ; en plus,
Autopilot peut en faire 2 par heure, 6 par jour et un par appareil tous les 3 jours, et jamais pour plus de 24 heures. Désactiver le niveau (b)
désactive le niveau (c) dans la même écriture. Le niveau (c) n’agit que sur un constat vu dans les 15 dernières minutes, et après qu’Autopilot
a été désactivé ou mis en mode observation puis remis, il attend que le niveau (c) soit réactivé ; la boîte affiche « Activé, mais ne bloque pas
pour l’instant » avec la raison. Chaque changement d’interrupteur et de limite est écrit en une seule étape sur le réglage enregistré, un
« Désactiver maintenant » n’est donc jamais annulé par un changement que quelqu’un d’autre a enregistré au même moment. Une limite atteinte est écrite
dans le journal d’audit une fois par réponse en attente et par heure.

### Audit

L’activation ou la désactivation, chaque changement de limite, chaque suggestion ignorée et chaque action automatique figurent dans le journal d’audit :
`nac.automation.rules`, `nac.automation.rules.run` (avec l’identifiant et la révision de la politique), `nac.automation.rules.skipped`,
`nac.automation.suspended`, `policies.auto_enforce`, et l’action elle-même sous `nac.<connector>.<action>` par `rule:<policy id>`.

Chaque changement des options de sécurité d’un connecteur figure aussi dans le journal d’audit, sous `nac.connector.safety_options`, avec qui
l’a fait et, pour chaque option, son ancienne et sa nouvelle valeur : *Autoriser DENIS à créer des règles de refus*, les adresses et réseaux
protégés, les réseaux routés, le maximum de règles que DENIS peut détenir, les listes, groupes et VLAN dans lesquels il travaille, la vérification TLS et de clé
d’hôte, un certificat épinglé (nommé par une courte empreinte) et si le connecteur est en service. Les mots de passe et les
jetons n’y sont jamais écrits. L’interrupteur d’urgence et la limite horaire (`nac.settings`) et les interrupteurs de laboratoire (`nac.lab`)
sont aussi enregistrés avec leur valeur précédente. Avec l’option des règles de refus désactivée, ou enregistrée comme autre chose qu’un vrai
« activé », DENIS refuse un blocage de flux au plan et de nouveau à l’application.

## Appareils « Ne pas toucher »

DENIS n’agit jamais sur certains appareils, quoi que vous demandiez : sa propre adresse, la passerelle, un serveur DNS ou d’annuaire (d’après le type que vous lui avez donné), et les commutateurs qu’il lit. Chaque connecteur a aussi ses propres listes « ne jamais bloquer » (adresses, réseaux, adresses matérielles, noms de machines virtuelles). Elles restent exactement telles quelles.

En plus de celles-ci, il existe une liste unique pour toute l’installation, la **liste « Ne pas toucher »**, dans la section *Appareils « Ne pas toucher »* de **Réseau → Disponibilité** : les appareils sur lesquels DENIS n’agit jamais. Un appareil qui y figure est refusé par chaque connecteur et par chaque action sur un port de commutateur (« ne touchez jamais à mon automate de sécurité », dit une seule fois). Une entrée est un appareil du registre, une adresse IP, une adresse MAC ou un réseau. Le même écran affiche aussi, en lecture seule, les règles intégrées de DENIS et les listes des connecteurs, la réponse à « cet appareil est-il protégé, et pourquoi ? » est donc au même endroit.

Une action sur un port de commutateur demande aussi quels appareils sont **derrière le port**. Là où l’équipement les nomme (ports UniFi, Meraki et MikroTik, carte réseau d’un invité Proxmox ou d’une machine Hyper-V), DENIS refuse le port quand l’un d’eux est sur la liste « Ne pas toucher », est DENIS, la passerelle ou de l’infrastructure, est sur la liste « ne jamais bloquer » propre au connecteur, ou est l’appareil depuis lequel vous êtes connecté. Le plan nomme les appareils qui seront coupés. Ils sont relus juste avant l’écriture, un appareil mis sur la liste ou branché après le plan est donc vu aussi ; une liste illisible refuse le port. Quand l’équipement ne nomme aucun appareil, ou plus de 100, le plan a un avertissement que vous cochez, et l’automatisation laisse le port à une personne. Une levée n’est jamais retenue par cela.

Une entrée d’appareil suit l’appareil : quand deux copies d’un même appareil sont fusionnées (la copie d’un site joint dans la copie locale) ou qu’une adresse matérielle scindée est reconstituée, l’entrée nomme alors l’appareil qui reste, comme le font les exceptions de règles et les surveillances. Depuis la 4.6.2, il en va de même pour un membre de zone et pour les sujets, les sujets exceptés et les pairs d’une liste d’autorisation qui désignent l’appareil (chaque changement avec sa propre ligne d’historique), ainsi que pour les relevés de période d’essai d’une règle et un plan préparé. Cela se fait à partir de l’enregistrement de fusion, cela a donc aussi lieu après un redémarrage entre-temps.

La liste ne peut qu’ajouter des refus. Ajouter une entrée n’exige aucun mot de passe, parce que cela rend DENIS plus prudent. En retirer une exige votre mot de passe, parce que cela rend le blocage de nouveau possible ; la personne qui a ajouté une entrée peut la reprendre sans mot de passe pendant les dix premières minutes. Les deux sont audités (`nac.hands_off.add`, `nac.hands_off.remove`). L’API est sous `/api/network/hands-off` (voir la référence de l’API).

## Réagir

Sur le panneau d’un appareil, dans un incident, sur la carte et sur un port de commutateur, **Réagir…** ouvre une seule fenêtre. Elle ne vous demande pas de
choisir dans une liste : elle s’ouvre avec la réponse déjà en place, dessinée sous forme de trois lignes étiquetées qui ressemblent à des listes déroulantes.
Sous le titre, une ligne en lecture seule dit de quel appareil il s’agit, son adresse et où il se trouve.

* **Ce que fait DENIS** : la réponse, par exemple *Bloquer l’appareil*. La note en dessous dit *Recommandé.* ou *Choisi par vous.*
* **Via** : l’équipement et la façon dont il le fait, par exemple *Passerelle UniFi · bloque le client Wi-Fi par son adresse MAC*. La
  méthode est toujours affichée, même quand l’équipement n’en a qu’une. La note en dessous dit pourquoi : *Recommandé : le contrôleur
  l’affiche connecté en Wi-Fi sur Office AP, et UniFi Gateway route son réseau (vérifié).* Les méthodes expérimentales portent la
  marque *Expérimental* dans la valeur et dans le titre.
* **Combien de temps** : cinq préréglages et **Plus** (Personnalisée…, Permanent), avec l’heure de fin. Pour *Mettre fin à ses sessions*, la ligne dit
  qu’aucune durée n’est nécessaire.

Sous les lignes, **Ce qui change** dit en un court bloc ce que le plan modifie, ce qu’il couvre et sa première limite ; la
ligne **Détails** ouvre tout (les lignes exactes, ce qu’il coupe, les limites, les effets secondaires). Les avertissements à cocher se trouvent
juste en dessous, avant le motif. Le cas courant demande quatre gestes : lire les lignes, changer la durée si vous le souhaitez,
écrire votre motif, taper votre mot de passe et appuyer sur **Appliquer**. Rien ne change avant cela.

![La fenêtre Réagir pour un portable en Wi-Fi : les trois lignes, ce qui change, le motif et le mot de passe](../../docs/img/respond-plan.png)

Changer une ligne redéduit ce qui en dépend et le dit. Quand vous changez la réponse, l’équipement reste s’il peut
faire la nouvelle réponse (avec sa méthode préférée), sinon la recommandation pour la nouvelle réponse est prise, et la note
sous *Via* commence par *Adapté à cette réponse.* Quand rien ne peut le faire et que rien n’est recommandé, *Via*
devient **Choisir l’équipement** et sa liste s’ouvre.

**Ce que DENIS recommande, et ce qu’il ne fait jamais à votre place.** L’équipement recommandé n’est choisi que parmi les équipements connus
pour être sur le chemin de l’appareil : un pare-feu ou une passerelle dont les *réseaux routés* contiennent l’adresse de l’appareil (vérifié ou d’après vos
réglages), ou le port de commutateur que DENIS connaît avec certitude. Un contrôleur qui montre l’appareil en ligne n’est pas la preuve d’un chemin.
Pour un appareil que le contrôleur montre connecté en Wi-Fi, le blocage client de ce contrôleur est choisi quand sa méthode est
validée (UniFi : validé sur un nanoHD derrière un Cloud Gateway Ultra) ; pour un client filaire ou inconnu, la politique
de la passerelle elle-même est choisie et le blocage client exige l’interrupteur de laboratoire, comme avant. Quand deux équipements ont la même preuve
(« Deux passerelles peuvent arrêter cet appareil »), quand rien n’est connu pour être sur le chemin, ou quand l’appareil n’est vu que derrière un
port partagé, **rien n’est choisi** : la ligne *Via* dit **Choisir l’équipement** et sa liste s’ouvre aussitôt. Un pare-feu dont on ne sait
pas qu’il est sur le chemin, un port partagé ou qui n’est pas un port d’accès, une durée permanente et une méthode expérimentale peuvent toujours être choisis
à la main, jamais à votre place : chacun demande sa propre case, avec les mots qu’il a toujours eus. L’automatisation n’agit jamais sur un plan avec un
avertissement.

**Les listes.** Cliquer sur la valeur d’une ligne ouvre une liste juste sous cette ligne ; une seule liste est ouverte à la fois et le reste
de la fenêtre reste où il est. L’en-tête de la liste est court (*Flèches : déplacer, Entrée : choisir*), le bouton de fermeture reste donc sur sa ligne.

* *Ce que fait DENIS* : les réponses que le serveur propose pour cette cible (bloquer l’appareil, désactiver son port, mettre fin à ses
  sessions, mettre l’appareil en quarantaine, **Bloquer une connexion…**), chacune avec l’équipement par lequel elle passe et une marque *Recommandé*
  quand elle s’applique.
* *Via* : une entrée par équipement. Un équipement à une seule méthode est un choix avec la méthode sous son nom ;
  un équipement à deux méthodes ou plus est un titre avec un choix par méthode, choisir une méthode choisit donc l’équipement
  avec elle. Chaque entrée dit comment DENIS sait qu’il est sur le chemin de l’appareil (ou pourquoi il ne l’est pas). *Sur le chemin de cet appareil* est ouvert ;
  **Autres équipements (n)** (les noms apparaissent quand on l’ouvre), **À la main seulement (n)** (le port partagé ou non d’accès derrière lequel
  l’appareil est vu, avec le nombre) et **Non disponible ici (n)** sont des lignes fermées avec leur nombre. Au-delà de dix équipements,
  un champ de filtre apparaît.

Les touches fléchées parcourent les choix de la liste ouverte (aussi ceux d’un groupe), Entrée choisit, Échap ferme d’abord la liste
puis la fenêtre. Sur un écran étroit, les étiquettes sont au-dessus de leurs valeurs, la liste prend toute la largeur et le pied de fenêtre est
empilé dans l’ordre Mot de passe, Appliquer, Annuler.

Quand DENIS refuse, le refus se trouve dans **Ce qui change** avec sa raison, et les champs **Motif** et **Mot de passe**
sont désactivés : un refus ne peut pas être contourné, la sortie est donc au-dessus, dans les lignes (changer ce que fait DENIS ou
l’équipement), ou de fermer la fenêtre.

![La fenêtre Réagir quand DENIS ne sait pas quel équipement transporte le trafic](../../docs/img/enforcement-respond-hand.png)

Quand rien n’est possible, la fenêtre n’affiche aucune ligne, seulement la première étape qui changerait cela (« Activer l’application des actions »,
« Ajouter un connecteur de pare-feu », « Dire à DENIS quels réseaux … route », « Ouvrir l’identifiant d’écriture », « Le placer à la main sur un port
de commutateur… ») et toutes les causes sous **Non disponible ici**. Un appareil « **Ne pas toucher** » le dit, avec la façon de le retirer
de la liste.

Ce qui n’est pas disponible est replié dans **Non disponible ici (n)**, avec **une ligne par cause**, et non par réponse : une pastille qui dit en mots de quelle sorte de cause il s’agit, une phrase simple et un lien **Solution :** vers le contrôle exact qui le change. Les pastilles :

| Pastille | Signification |
|---|---|
| Matériel | L’équipement ne peut pas le faire (un commutateur ne peut pas bloquer un seul appareil). Ne change jamais. |
| Version | Non intégré à cette version de DENIS. |
| Configuration | Vous pouvez le changer : un connecteur en pause, un réglage manquant, un commutateur sans identifiant d’écriture, l’application des mesures désactivée. |
| Laboratoire seulement | Un interrupteur de laboratoire sous *Réglages → Politique de réponse* est désactivé. |
| Autorisation | Votre compte n’a pas l’autorisation ; un autre administrateur l’accorde sous *Utilisateurs*. |
| Sécurité | DENIS refuse exprès, par exemple parce que l’appareil est « Ne pas toucher ». |
| Données | DENIS manque d’information, par exemple il n’a pas vu l’appareil sur un port de commutateur. |

**Les adresses qu’un appareil a maintenant (4.2.1).** Une seule règle est utilisée partout où DENIS demande où se trouve un appareil maintenant : quel
pare-feu est sur son chemin, sur quelle adresse la fenêtre Réagir et l’automatisation agissent, et la vérification que l’adresse et
l’adresse matérielle d’une cible vont ensemble. L’observation la plus récente décide. L’adresse IPv4 actuelle d’un appareil est sa plus
récente ; une autre adresse IPv4 ne compte comme actuelle que si elle a été vue à moins de deux minutes d’elle (une interface qui
détient vraiment deux adresses est vue aux deux tout le temps). Toute adresse plus ancienne est de l’historique : un portable déplacé de port en
port ou de réseau en réseau est jugé par l’endroit où il est maintenant. Pour IPv6, son adresse la plus récente compte quand elle a été vue
à moins d’un jour de l’observation la plus récente de l’appareil, et toute autre vue à moins de 15 minutes de l’observation la plus récente.
L’équipement réseau (une passerelle, un routeur, un pare-feu, un commutateur, un point d’accès ou un contrôleur) garde toute adresse du dernier
jour, parce que ses adresses d’interface sont vues rarement et à des moments différents. Quand DENIS connaît l’appareil par
plusieurs capteurs d’un même site, toutes leurs observations comptent comme un seul appareil ; un capteur d’un autre site n’ajoute jamais d’adresse
(deux sites peuvent utiliser les mêmes adresses privées). Une adresse vue avec deux adresses matérielles appartient à celle qui a été vue
avec elle en dernier ; deux appareils vus avec elle en même temps sont une contradiction, et le plan refuse. Le garde-fou de conflit d’adresses
(4.7.0 : deux appareils qui détiennent maintenant l’adresse de la cible, d’après l’inventaire seul) utilise la même règle : une ligne vue
avec l’adresse avant qu’un autre appareil ne la prenne est de l’historique et jamais un second détenteur ; deux appareils ne sont détenteurs maintenant
que s’ils ont tous deux été vus avec l’adresse à moins de deux minutes l’un de l’autre pour IPv4, quinze minutes pour
IPv6. Une alerte ouverte de conflit d’adresses refuse un blocage de l’adresse dont elle parle, et un blocage par
adresse matérielle d’un appareil qu’elle nomme ; une alerte sur une autre adresse de l’appareil ne le fait pas, pas
plus qu’un conflit seulement enregistré (4.11.0). Un appareil avec une
interface filaire et une interface Wi-Fi a deux adresses matérielles, donc deux adresses actuelles : le plan liste l’autre interface
sous ce que l’action ne couvre pas. Quand vous réagissez à un appareil, l’action prend son adresse actuelle la plus
récente dans un réseau que le pare-feu route, sinon son adresse IPv4 actuelle la plus récente ; le plan montre l’adresse sur laquelle elle
agit. Quand un autre appareil a été vu avec l’adresse la plus récente jusqu’à 15 minutes avant celui-ci, ou depuis, DENIS ne peut pas dire si
cet appareil est passé à cette adresse ou n’a répondu qu’une fois avec elle : il n’a alors aucune adresse IPv4 pour l’appareil, et ne prend ni
cette adresse ni une plus ancienne (4.11.0). Réessayez quand l’appareil aura été vu à une adresse à lui. Une adresse que partagent deux
interfaces liées d’un même appareil est propre à l’appareil et n’est pas un conflit entre deux appareils, et l’action porte sur l’interface
vue avec elle en dernier ; une méthode qui agit par l’adresse matérielle ne couvre que cette interface. Quand les liens entre interfaces ne
peuvent pas être lus, le plan refuse ou demande comme pour deux appareils. Le plan juge le chemin sur toutes les adresses actuelles de l’appareil, pas seulement sur celle-là : un pare-feu qui ne route qu’une
plus ancienne n’est pas sur le chemin, et le plan vous demande de cocher son avertissement. Tant qu’un appareil utilise deux adresses IPv4 à la fois (vues à moins de deux minutes l’une de l’autre), tout pare-feu qui n’en route qu’une porte cet avertissement, quelle que soit l’adresse vue en dernier (4.10.1), si bien que l’automatisation n’agit pas alors. Quand la liste des appareils ne peut pas être lue, DENIS
ne se rabat pas sur une ligne : le chemin n’est pas connu.

Les refus pour DENIS lui-même, la passerelle et les serveurs DNS ou d’annuaire (depuis la 4.10.1 un avertissement
quand seul un port ouvert ou un type deviné le dit) regardent toujours toute adresse qu’un tel appareil a jamais eue.
Une adresse avec laquelle il a été vu seulement plus d’un jour avant sa propre observation la plus récente, et avec
laquelle un autre appareil du même site a été vu depuis, ne fait plus refuser : le plan porte à la place
l’avertissement `protected_earlier`, qu’une personne coche après avoir vérifié que l’appareil protégé ne l’utilise
plus ; l’automatisation n’agit jamais dessus. Une adresse IPv6 lien-local (`fe80::`) ne perd jamais sa protection de
cette façon. Une adresse de passerelle que DENIS a trouvée (manuelle, sûre ou probable) fait toujours refuser, quel
que soit le dernier appareil vu avec elle, quand quelque chose d’autre que les réponses DHCP la montre (une personne
l’a confirmée, l’hôte de capture route par elle, elle transporte du trafic internet, ou un commutateur interrogé y
route). Une adresse que seules les réponses DHCP nomment comme routeur (dans les deux dernières semaines) porte à la
place l’avertissement `protected_dhcp_router` : une personne le coche après avoir vérifié que ce n’est pas la
passerelle ; l’automatisation n’agit jamais dessus. Quand les données de passerelle ne peuvent pas être lues, l’action
est refusée (4.2.2).

**L’appareil du connecteur lui-même (4.2.1).** Un connecteur n’agit jamais sur l’appareil qu’il gère : l’adresse qu’il est réglé pour
atteindre, toute adresse que son appareil liste de lui-même par une connexion authentifiée, toute adresse matérielle de l’appareil,
et toute adresse qu’une ligne de l’une de ces adresses matérielles (de chaque capteur) a détenue à moins d’un jour de l’observation la plus récente de cette ligne,
liens-locaux compris. Une telle adresse ne cesse d’être propre à l’appareil que lorsqu’un autre appareil du
site du connecteur la détient maintenant et a été vu avec elle plus d’une heure (le plus grand écart d’horloge que DENIS accepte
entre capteurs) après l’appareil du connecteur ; toute valeur inférieure fait refuser. Une adresse que l’appareil n’a détenue que brièvement il y a
longtemps n’est pas la sienne.

**Quel connecteur est sur le chemin de l’appareil (4.2).** Les groupes principaux ne contiennent que ce dont DENIS sait qu’il agit sur l’appareil : un
pare-feu dont les *réseaux routés* contiennent l’une des adresses actuelles de l’appareil, et le port de commutateur que DENIS connaît avec
certitude. L’endroit où l’appareil est **maintenant** décide : quand un
appareil est passé du réseau d’un pare-feu à celui d’un autre, le pare-feu qui ne route que son ancienne adresse est listé sous
*Autres équipements* (une adresse de l’autre famille ne perd que quand elle a été vue pour la dernière fois une heure ou plus auparavant). Les vérifications qui
ne doivent manquer aucune adresse détenue récemment par l’appareil (un conflit ARP ouvert, un réseau protégé dans lequel l’appareil était plus tôt)
gardent leur retour en arrière plus long. Tout le reste est toujours listé, jamais caché, chacun sur sa propre ligne avec sa raison, et n’est
jamais recommandé ni utilisé par l’automatisation ; le plan vous demande de cocher son avertissement :

* **Une autre passerelle route l’appareil** (« 192.168.12.10 est routé par Palo Alto PA-220, pas par FortiGate 40F »).
* **Ne liste pas le réseau de cet appareil / n’a aucun réseau défini** : DENIS ne peut pas le dire, parce que le pare-feu n’a aucun réseau
  routé qui contienne l’adresse, ou aucun du tout.
* **Ne connaît pas cet appareil** : le connecteur agit sur l’appareil lui-même (un hyperviseur, un groupe cloud, NSX, Meraki,
  RADIUS) et DENIS n’a rien qui dise que l’appareil est l’un des siens.

Chacun est une entrée sous **Autres équipements**, avec cette raison ; en choisir un est un choix à la main.

UniFi (la politique de pare-feu par zones de la passerelle et le blocage client), SonicWall et WatchGuard comptent comme des pare-feu
sur le chemin, avec leurs propres réseaux routés, comme FortiGate ou Palo Alto : définissez-les sur le connecteur, sinon ils restent
sous *Autres équipements*. **Désactiver le port** et **Déplacer le port dans le VLAN de quarantaine** pour un appareil passent seulement
par le commutateur sur lequel DENIS sait que l’appareil est branché : l’action de port propre à un routeur, un contrôleur ou un hyperviseur
n’agit jamais sur le commutateur d’un autre fournisseur, et la liste des capacités le marque *Pas le commutateur de cet appareil*.

**Emplacement.** La fenêtre dit où l’appareil est branché (dans la ligne sous le titre et dans la liste des équipements), comment DENIS le sait (*annoncé par l’appareil lui-même*
par LLDP, ou *appris par le commutateur* dans la table de transfert) et de quand date la lecture (« commutateur lu il y a 3 minutes »). Une
annonce LLDP sur un port où la table de transfert du même commutateur n’apprend plus l’appareil, alors qu’elle l’apprend sur un
autre port, indique où l’appareil était, pas où il est : la table de transfert l’emporte. Un placement sur un autre port au cours des
deux dernières lectures rend l’emplacement incertain jusqu’à ce que les lectures concordent, aucune action de port n’est donc proposée entre-temps. Depuis la 4.6.2, une action de port exige aussi que l’appareil soit le seul que le commutateur a placé sur ce port au cours des 7 derniers
jours (son historique de placement) : un point d’accès silencieux ou un petit commutateur non administrable ne montre qu’un client qui parle pendant quelques
lectures la nuit, et couper le port couperait aussi tout ce qui est derrière. Un tel port est *partagé*, avec la
phrase « Le commutateur a aussi placé n autres appareils sur … au cours des 7 derniers jours », et aucune action de port n’est proposée ; un téléphone
qui s’annonce sur le port ne compte pas, et un appareil que le commutateur a placé *derrière* le port (le jour où le
port ressemblait à un commutateur de bureau ou à un port chargé) compte. L’historique propre de l’appareil sur ce port doit remonter à 7 jours : sur un
commutateur ajouté récemment ou un port lu pour la première fois, l’historique du port fait moins de 7 jours, la fenêtre le dit, et
aucune action de port n’est proposée tant que ce n’est pas le cas. Quand l’historique ne peut pas être lu, aucune action de port n’est proposée non plus.
Testé contre les données de commutateur de substitution des tests ; non vérifié sur du matériel réel.

**Méthodes lentes.** Une méthode qui nécessite un commit sur le pare-feu (PAN-OS : la règle de refus de *Bloquer une connexion*, les groupes statiques
de blocage et de quarantaine) le dit sur sa ligne et dans la fenêtre du plan : le commit prend des minutes sur un PA-220. Pour un confinement
rapide, utilisez *Bloquer l’appareil* avec le groupe d’adresses dynamique, qui ne nécessite aucun commit et agit en
quelques secondes. Quand moins de 10 minutes sont choisies pour une telle méthode, le plan dit que le temps est court
(4.11.0) : un commit peut prendre 3 minutes, et la levée encore autant.

Un appareil « **Ne pas toucher** » n’obtient rien d’autre que cette mention. Chaque refus et avertissement que le plan affiche porte la même pastille et le même lien **Solution :** que les lignes *Non disponible ici*.

## Les commutateurs qui ne peuvent pas dire où est un appareil

Un commutateur qui ne fournit aucune table de transfert (le D-Link DGS-1100-08V2 en est un) ne peut pas dire à DENIS sur quel port se trouve un appareil, les actions de port sur lui sont donc refusées. Un administrateur peut placer un appareil sur un port à la main (**Expérimental**, voir la [configuration rapide D-Link](nac/snmp.md#configuration-rapide--d-link-dgs-1100) et le guide des commutateurs) : le refus devient alors un avertissement à cocher, seule la coupure du port est possible, et le placement prend fin après 30 jours ou quand le lien du port change.

## La fenêtre du plan

Chaque action commence comme un plan. La fenêtre montre ce que DENIS ferait sur trois lignes, vous laisse choisir le connecteur et la
durée, liste ce qu’il couperait, affiche chaque refus et avertissement, et demande votre motif et votre mot de passe.
Rien ne change sur un appareil tant que vous n’appuyez pas sur Appliquer.

**Ce que cela couvre.** Le plan dit exactement ce que l’action atteint. Une action sur une adresse (bloquer un appareil sur un
pare-feu, une liste d’adresses de quarantaine, mettre fin aux sessions par adresse) couvre **cette seule adresse**, IPv4 ou IPv6 telle que nommée :
les autres adresses de l’appareil (une deuxième interface, son adresse IPv6 à côté de l’IPv4, une adresse dans un autre
réseau) ne sont pas couvertes, et le plan liste celles que DENIS a vues au cours des sept derniers jours avec leur ancienneté, pour que vous puissiez
agir sur elles séparément ; une adresse qu’un autre appareil, DENIS lui-même ou la passerelle a maintenant est omise. Pour un appareil à
plusieurs interfaces (4.11.0), une action qui nomme l’appareil agit sur l’interface qui est active : quand sa propre ligne a été vue pour la
dernière fois plus de 15 minutes avant une autre de ses interfaces, le plan nomme l’adresse matérielle, l’adresse et le port de commutateur de
cette interface. Une action automatique ne change pas d’interface : elle attend une personne. Un connecteur qui agit sur l’adresse matérielle dit qu’il couvre l’appareil par cette adresse.
Un blocage de flux nomme son protocole et son port, ou dit qu’il couvre tout protocole et tout port quand le flux n’en nomme aucun,
et si le sens inverse est couvert. Les mêmes phrases sont conservées avec l’action (*Réponses actives* et les
détails de l’action), dans le journal d’audit et dans la notification.

Dans la fenêtre, le plan est un court bloc, **Ce qui change** (ce qu’il fait, ce qu’il couvre, sa première limite), avec **Détails** en dessous : les lignes exactes, ce qu’il couvre et ne couvre pas, ce qu’il coupe, chaque limite, s’il survit à un redémarrage, comment il est annulé, des notes, et si la méthode a été testée sur du matériel réel ou dans le bac à sable du fournisseur. Les avertissements suivent, seulement quand il y en a, avec les cases qu’une personne seule peut cocher en premier. Avec **un** avertissement, sa case est la confirmation ; avec deux ou plus, une ligne de plus, *J’ai lu ces n avertissements*, les suit. Le **motif** est obligatoire (de 5 à 200 caractères, dans vos propres mots, parce qu’il va dans le journal d’audit ; le champ grandit jusqu’à quatre lignes et n’est jamais tronqué) et commence vide. Le pied de fenêtre tient sur une ligne : *Rien ne change tant que vous n’appliquez pas*, combien de la limite horaire sont utilisées, *Vérifier à nouveau*, votre mot de passe, **Annuler** et **Appliquer** (sur un téléphone, le pied s’empile avec **Appliquer** en premier). **Bloquer une connexion…** garde ses champs (la connexion enregistrée, le protocole, le port, les deux sens) dans une ligne compacte, chacun avec une pastille qui dit d’où vient la valeur.

## Réponses actives

*Réseau → Réponse* liste ce qui est en vigueur, les retraits échoués en premier. Chaque ligne a **Lever** (sans mot de passe), **Prolonger**
(mot de passe ; pas pour *Terminer les sessions*, qui ne laisse rien de durable, ni pour un enregistrement d’avant la 4.1) et, quand DENIS
n’a pas pu confirmer une modification, **Vérifier maintenant**. La fenêtre d’un appareil montre la même chose pour cet appareil
(depuis la 4.11.0, aussi une connexion bloquée de l’appareil), et *Afficher sur la page Réponse* mène à la ligne ici.
Depuis la 4.11.0, la liste des appareils marque chacun d’eux avec *Réponse active*, pour ceux qui peuvent voir les
actions ; la marque mène ici aussi. Un *Terminer les
sessions* que DENIS n’a pas pu confirmer reste dix minutes dans la liste, sans heure de fin et sans Lever : cela n’arrive qu’une fois et ne
laisse rien en vigueur.

La limite de temps d’une action compte à partir du moment où la modification est en vigueur, pas à partir du clic : tant qu’une action
démarre (un commit ou un déploiement peut prendre des minutes), la liste ne montre pas de compte à rebours. Si DENIS cesse d’attendre avant
que l’équipement ait répondu, l’action est *non confirmée* et son temps compte à partir de là.

**Prolonger** propose deux façons, et montre la nouvelle fin sous forme d’heure avant que vous donniez votre mot de passe :

* **Ajouter au temps restant** (par défaut) : avec 4 minutes restantes, ajouter 15 minutes fait finir dans 19 minutes.
* **Terminer dans ce délai à partir de maintenant** : l’action se termine 15 minutes à partir de maintenant. Cela ne peut jamais la faire finir plus tôt que prévu ;
  DENIS le dit et refuse.

Choisissez *Permanent* pour la garder jusqu’à ce que quelqu’un la lève (cochez la case). Le journal d’audit enregistre la façon utilisée et
l’ancienne et la nouvelle échéance. Le temps restant est conservé en minutes entières (arrondi au supérieur), une action perdue sur l’appareil peut donc
y être remise avec lui, et quand deux personnes prolongent la même action au même moment, seule la première est écrite : la seconde
apprend que l’action a avancé et peut réessayer sur la nouvelle fin.

**Vérifier maintenant ne fait que lire** (4.6.0). Une vérification d’une action, la relecture de la vérification horaire et le plan ne modifient jamais l’appareil.
Là où DENIS remet de lui-même une partie manquante de sa propre modification (la chaîne de noms MikroTik, une étiquette Palo Alto perdue), c’est
une étape distincte de la vérification horaire, enregistrée avec l’action et auditée, et elle attend que l’application des mesures soit activée et qu’une
mise à jour soit confirmée. C’est une nouvelle écriture de l’action, elle suit donc aussi ce que suit un nouveau blocage (4.6.2) : tant que le
connecteur est en pause, ou que les interrupteurs de laboratoire dont l’action a besoin sont désactivés, rien n’est remis ; l’action en enregistre la raison
(`repair_held` dans sa vérification) et l’avis de dérive dit que DENIS ne l’a pas modifié. Une levée fonctionne toujours.

**Prolonger interroge de nouveau les protections (4.10.1).** Une prolongation est refusée (`409 not_extendable`) tant
que le connecteur est en pause, et quand l’appareil est devenu entre-temps un de ceux que DENIS ne bloque jamais (« Ne
pas toucher », la passerelle, DENIS lui-même). Une levée fonctionne toujours.

**Prolonger lit d’abord l’appareil.** Avant de déplacer la fin, DENIS relit le blocage sur l’équipement (sauf là où le
connecteur renouvelle la fin sur l’appareil lui-même, comme le fait Palo Alto pour une étiquette temporaire). En vigueur, ou modifié mais toujours là : la
prolongation continue. Plus sur l’appareil (retiré à la main, par exemple), ou configuré mais pas encore en vigueur : la prolongation est refusée, la
fin reste, et la réponse le dit (`409`, code `block_not_on_device` pour un blocage disparu, avec la cible, l’action et
l’équipement sous `respond`). Aucune réponse de l’appareil : refusée comme non confirmée (`extend_unconfirmed`), la fin reste.

**Une prolongation est d’abord écrite (4.5.2).** Avant d’interroger l’appareil, DENIS enregistre l’intention (la nouvelle fin, qui l’a demandée, quel
processus) comme une étape `extend_intent` ouverte de l’action, dans la même transaction qui vérifie l’état et la fin de l’action ; une seule prolongation d’une
action peut être ouverte, les écritures sur l’appareil d’une même action ne s’entrelacent donc jamais (`409 extend_in_progress`). Une fois le côté appareil terminé, une transaction ferme
l’intention et déplace la fin, seulement si l’intention est toujours ouverte et que l’action a toujours la fin à partir de laquelle la requête a été calculée. La fin du registre
ne dépasse donc jamais celle de l’appareil : si l’appareil a pris la nouvelle fin mais que le registre n’a pas pu être écrit, ou que le processus s’est arrêté entre les deux, la réponse est
« incertaine », la fin reste, et l’intention est fermée sans renvoyer la prolongation. Depuis la 4.6.2, une prolongation dont l’appel à l’appareil est
revenu ferme toujours son intention avant de répondre : réglée en lisant l’appareil, ou, quand l’appareil ne répond pas ou que la fin ne peut pas être
enregistrée, fermée en gardant la fin précédente. Ainsi une levée ou la fin du blocage n’est jamais retenue par une prolongation terminée. Seule une intention
laissée par un processus arrêté (ou un appel à l’appareil qui ne revient jamais) reste ouverte, et est fermée en *lisant* l’appareil (la prolongation suivante après une attente,
ou la tâche de réconciliation). Un pare-feu qui n’indique aucun temps restant ne peut être interrogé que pour savoir si le blocage est là ; DENIS garde la fin précédente et
lève alors.

**Une prolongation et une levée n’écrivent jamais toutes deux (4.5.2, troisième revue).** La prise de la levée sur l’action est un comparer-et-écrire dans la base de données qui
est refusé tant qu’une prolongation de l’action est ouverte (`extend_open` : « Une autre prolongation de cette action est encore en cours ... »), une levée ne peut donc pas commencer
entre l’enregistrement d’une prolongation et sa fermeture. La dernière vérification de la prolongation avant la requête (état et fin de l’action, et que sa propre entrée est
toujours ouverte) est faite immédiatement avant d’interroger l’appareil ; une levée commencée en premier, ou une entrée qu’un règlement a fermée parce que son processus a été
jugé disparu, arrête la prolongation avant tout envoi. Une entrée ouverte dont le processus a disparu est fermée en lisant l’appareil (un blocage disparu ou toujours
là ; la fin précédente reste) et la levée continue. Le résultat d’une levée n’est enregistré que par la prise qui l’a envoyée (la prise porte une
génération dans la vérification de l’action) : une reprise qui a remplacé la prise pendant que l’appareil était interrogé n’est pas écrasée. Ce que la base de données
ne peut pas décider, c’est le temps entre la dernière vérification et la requête du connecteur lui-même, et l’effet d’une requête déjà envoyée qu’un appareil applique
en retard : pour ceux-là, le registre garde la fin précédente et le dit (« DENIS conserve la fin précédente »), sans jamais revendiquer une fin ultérieure qu’il n’a pas confirmée.

**La prolongation native redemande sa propre opération après chaque attente (4.5.3, quatrième revue).** Le permis d’une prolongation qui renouvelle la fin sur
l’appareil lui-même (l’enregistrement temporaire de Palo Alto) porte l’entrée de journal de la prolongation et la génération de la prise de l’action telles qu’elles étaient lorsque la
vérification en base de données a été faite. Après le verrou du processus et la lecture des étiquettes enregistrées (l’un comme l’autre peut prendre autant que le pare-feu le demande) et juste
avant l’unique requête, le connecteur redemande à la base de données : l’entrée doit toujours être la prolongation ouverte de l’action et la génération de la prise
la même. Une entrée réglée ou remplacée, ou une levée qui a pris l’action, n’envoie rien. Une requête déjà partie ne peut pas être retirée :
le résultat dit alors que le pare-feu a pris le nouveau délai pendant que l’action avançait, le registre garde la fin précédente et DENIS lève
l’adresse à cette date (le pare-feu peut la détenir plus longtemps jusque-là).

**« Rien n’a été envoyé » est prouvé, pas supposé (4.5.3, quatrième revue).** Le transport d’un connecteur qui demande le bail au dernier moment
(ASA, FMC, FDM, Check Point, UniFi, FortiGate, depuis la 4.5.3 Palo Alto, et depuis la 4.6.0 MikroTik et RADIUS CoA) distingue : le portillon a refusé avant la première
requête du chemin d’écriture (`NotSent` typé : « DENIS n’a rien envoyé à l’équipement, rien n’a donc été modifié »), une requête à laquelle l’appareil a répondu par un
refus (rien n’a changé, un bail perdu à sa nouvelle tentative reste donc « non envoyé »), une connexion qui a échoué avant que la requête soit transmise (DNS,
connexion, négociation TLS ou politique : aussi « non envoyé », vu par une sonde autour du transport de l’agent HTTP, `nac_kit::wire`), et tout le reste, qui
reste « inconnu » et est relu (une requête dont le premier octet est parti, une requête antérieure qui est peut-être en place, un transport sans sonde). L’effet
possible antérieur a son propre indicateur, une nouvelle tentative refusée ne masque donc jamais une requête antérieure qui a peut-être été appliquée. Une sauvegarde que l’ASA n’a pas prise
(`write memory`) laisse la modification dans la configuration en cours ; le résultat le dit maintenant en mots, pas seulement comme une étape sautée.

**Le portillon entre les étapes d’une modification (4.6.2).** Chaque connecteur prend un ticket par requête depuis la 4.6.2 (les neuf ci-dessus depuis la 4.6.0, les
treize autres en 4.6.2). Le ticket d’une requête qui applique ou prolonge demande trois choses juste avant que la requête parte : le bail,
l’interrupteur d’urgence et la suspension pour mise à jour. Ainsi l’interrupteur d’urgence désactivé, une mise à jour qui commence à suspendre les modifications, ou un bail perdu au
milieu d’une modification à plusieurs étapes l’arrête avant son étape suivante. Rien de plus n’est envoyé ; ce que les étapes précédentes ont fait reste sur l’appareil,
DENIS relit l’appareil, et l’action est « non confirmée » (ou « partielle » quand une étape qui aurait dû être annulée est encore en vigueur),
jamais « en vigueur » et jamais « levée », même quand l’appareil relit toute la modification (une étape omise qui n’était qu’au
mieux, comme mettre fin aux connexions ouvertes, comprise). La réponse dit pourquoi (« L’application a été désactivée pendant que cette action était en cours, DENIS
s’est donc arrêté avant l’étape suivante »). Une levée, une expiration, la suppression d’un orphelin et l’annulation d’une étape échouée ne sont jamais arrêtées par
l’interrupteur d’urgence, la limite horaire ou les interrupteurs de laboratoire (une levée est toujours possible) ; elles ne s’arrêtent que quand le bail est perdu, parce qu’un nœud
qui n’est pas le leader ne doit pas écrire. Sur un commutateur SNMP, le rebond d’une quarantaine (le port coupé puis rallumé) demande son
« coupé » comme une application, et son « rallumé » comme une levée : l’interrupteur d’urgence actionné entre les deux ne laisse jamais le port coupé. Documenté et
vérifié par des tests contre des appareils simulés (le scénario 4 du dispositif d’application et l’appareil de substitution de chaque connecteur) ; pas encore exécuté sur
du matériel réel.

Ce que chaque connecteur compte comme une requête, par connecteur (documenté à partir du code, 4.6.2) :

| Connecteur | Une requête qui prend un ticket | Ce qui arrive quand le portillon l’arrête entre des étapes |
|---|---|---|
| ASA, Check Point, FMC, FDM, FortiGate, MikroTik, Palo Alto, RADIUS CoA, UniFi | toute requête qui modifie quelque chose, et chaque répétition | relu ; non confirmé |
| Commutateurs SNMP | chaque SET (le port, le VLAN, les deux moitiés d’un rebond) | le « rallumé » d’un rebond n’est jamais arrêté par l’interrupteur d’urgence |
| OPNsense, NSX-T | toute requête qui modifie quelque chose, et chaque répétition après une limite de débit | relu ; non confirmé |
| Cisco Catalyst 9800 (WLC), Meraki, TP-Link Omada, WatchGuard | l’unique écriture d’une action, et chaque répétition (une limite de débit, une nouvelle connexion) | rien n’a été envoyé |
| SonicWall | l’objet d’adresse, le groupe, le commit | les modifications pas encore validées sont abandonnées (l’abandon n’est jamais arrêté par l’interrupteur d’urgence) |
| AWS | tout appel qui n’est ni une lecture ni un essai à blanc (l’échange de groupe, les marques) | relu ; une interface échangée sans ses marques est quand même libérée à partir de l’enregistrement |
| Azure, Proxmox | chaque `PUT`, `POST` et `DELETE` | relu ; non confirmé |
| Hyper-V | le démarrage de chaque script qui modifie quelque chose | relu ; non confirmé |
| Juniper SRX | la modification, le commit, le commit de confirmation, chaque effacement de sessions | avant le commit : la modification est abandonnée ; avant la confirmation : le SRX reprend la modification de lui-même à l’expiration de son délai de confirmation, et elle n’est jamais comptée comme en vigueur |

La prise d’appareil de SonicWall, OPNsense et NSX-T demande le bail et, pour une application, de nouveau l’interrupteur d’urgence une fois qu’elle tient l’appareil.

**Les anciennes routes SNMP prennent aussi un ticket par SET (4.7.0).** La remise en service d’un port à partir d’une ligne écrite avant la 4.2 (la restauration du port), le
test d’écriture du commutateur, « Tester l’écriture du VLAN de quarantaine » et le test d’écriture générique expérimental interrogeaient le portillon une fois, à leur début. Depuis la 4.7.0,
chacun de leurs SET prend son propre ticket juste avant de partir, comme le font les SET du connecteur de commutateur. Le ticket d’un test d’écriture demande le
bail, l’interrupteur d’urgence et la suspension pour mise à jour : l’interrupteur d’urgence actionné, une mise à jour qui commence à suspendre les modifications, ou un bail perdu après le début
du test l’arrête avant son SET suivant, rien de plus n’est écrit, et la réponse le dit (l’écriture du VLAN de « Tester l’écriture du VLAN de quarantaine » est alors
« sautée » ; le test d’écriture générique dit « sautée » pour l’étape qu’il n’a pas écrite et ferme l’enregistrement de cette étape). Le SET qui remet
ce qu’un test d’écriture a modifié un instant auparavant (le « rallumé » du rebond du test générique, le VLAN remis) et la restauration du port ne demandent que le
bail : l’interrupteur d’urgence ne les arrête jamais (une levée est toujours possible). Un nœud qui a perdu le bail n’envoie rien et laisse l’enregistrement tel
qu’il était. Documenté et vérifié par des tests contre un commutateur simulé sur la boucle locale ; pas encore exécuté sur du matériel réel.

Depuis la 4.6.0, les neuf connecteurs qui demandent le bail au dernier moment ne peuvent pas envoyer de modification d’une autre façon (depuis la 4.6.2, tous les connecteurs) : une requête qui modifie quelque chose a besoin d’un ticket que seul le
permis du portillon pour cette action délivre, et une requête qui arrive sans en avoir un est refusée avant tout envoi (documenté ; vérifié par des
analyses du code source et par des tests contre des appareils simulés, pas sur du matériel réel). Deux écritures ont été trouvées de cette façon et passent maintenant par le portillon :
la vérification horaire de Palo Alto mettait fin aux sessions ouvertes d’un blocage par étiquette non confirmé sans demander les suspensions pour mise à jour, le bail ni l’interrupteur
d’urgence (elle demande maintenant les trois ; tant que l’un refuse, les sessions ne sont pas terminées et la ligne est confirmée comme avant la 4.6.0, parce que le
pare-feu applique le blocage), et MikroTik demande maintenant le bail avant chaque requête au lieu de seulement entre les étapes.

**Quand une action se termine (4.7.0).** Une action est échue 30 secondes après la fin qu’elle affiche (en retard, jamais en avance : la marge
couvre un basculement vers un nœud dont l’horloge avance). La tâche d’expiration ne regarde plus toutes les 10 secondes. Elle lit dans la
base de données la prochaine échéance au démarrage de DENIS, après chacun de ses passages, et chaque fois que ce DENIS écrit une
action qui reçoit une fin, une fin plus proche, un nouvel état ou une nouvelle heure de nouvelle tentative ; elle dort ensuite jusqu’à ce moment, mais un passage ne commence jamais
moins de 10 secondes après le précédent (20 secondes après un démarrage), une action se termine donc dans les 10 secondes suivant son
échéance, au plus 30. En secours,
elle fait un passage complet au moins toutes les 30 secondes, une fin écrite par un autre nœud ou un réveil perdu est donc aussi traité
au plus 30 secondes après l’échéance de l’action. Un retrait échoué ou refusé est retenté selon son propre calendrier (une
minute, cinq minutes, un quart d’heure, puis toutes les heures) ; une action qu’un passage n’a pas pu prendre (une prolongation encore ouverte)
est proposée de nouveau 10 secondes plus tard. Le premier passage après un démarrage attend 20 secondes, comme avant. Documenté et vérifié par
des tests avec une horloge de test (`nac_jobs_tests`) ; non mesuré sur du matériel réel.

**Un appareil lent ne retient pas les autres (4.10.1).** La tâche d’expiration lève sur jusqu’à quatre appareils en
même temps ; les levées sur un même appareil restent l’une après l’autre. Pendant qu’elle attend un appareil lent (un
déploiement sur un pare-feu Cisco prend des minutes), elle relit le registre toutes les 10 secondes et lève ce qui est
arrivé à échéance sur les autres appareils. La vérification horaire laisse un appareil qui n’a rien dit pendant une
minute jusqu’à son passage suivant et continue avec les autres. Après le redémarrage d’un pare-feu Palo Alto qui a
perdu ses étiquettes, DENIS marque d’abord chaque blocage touché comme non confirmé, puis enregistre de nouveau les
étiquettes, pendant au plus deux minutes par passage ; le passage suivant continue. Limites : plus de quatre appareils
qui ne répondent pas en même temps font encore attendre les autres, et plusieurs levées sur un même Cisco FTD sont
déployées l’une après l’autre.

**Les tâches parcourent tout l’ensemble d’un tic à l’autre (4.5.3, quatrième revue).** Un passage de la tâche d’expiration lit au plus 40 pages de 50 lignes. Un passage qui s’arrête
là conserve sa place (`nac.expiry_cursor`, un réglage du magasin, il survit donc à un redémarrage et à un basculement) ; le passage suivant continue derrière elle, et quand il
atteint la fin de l’ensemble, il reprend depuis le début jusqu’à l’endroit où il avait commencé et efface la place. Les lignes qui restent échues après leur tentative (une
prolongation ouverte, un enregistrement que cette version ne comprend pas) ne peuvent donc pas empêcher les lignes derrière elles d’être jamais proposées : chaque ligne échue est proposée
en (lignes / 2 000) + 1 passages au plus. `more` dans le résumé du passage signifie exactement « l’ensemble n’a pas été couvert ». Le remplissage des fins manquantes
(`nac.backfill_cursor`), le règlement des prolongations ouvertes (`nac.settle_cursor`) et le balayage de démarrage de la tâche de réconciliation (`nac.sweep_cursor`, sous l’identifiant
de démarrage du processus) conservent leur place de la même façon. Qu’une action en cours de retrait soit échue dépend de qui l’a prise ; cela est lu dans le JSON de la ligne
par l’unique fonction que toute autre partie de DENIS utilise (une chaîne de premier niveau `claimed_by`), en Rust, après un préfiltre SQL borné, SQLite et
PostgreSQL ne peuvent donc pas différer sur une orthographe ancienne, et les seuils d’horloge sont calculés en Rust (une horloge extrême ne fait plus déborder le `bigint`
de PostgreSQL). Le parcours horaire de la tâche de réconciliation s’appuie toujours sur le `last_checked_at` de chaque ligne pour avancer (une ligne dont la vérification ne peut pas être enregistrée
revient en tête du parcours de l’heure suivante), et lit au plus 100 000 lignes par passage.

**Détails de reprise (4.5.2).** Un résultat que la base de données refuse n’est jamais rapporté comme le succès qu’il n’a pas confirmé : une application répond `unconfirmed`
(code `not_recorded`) et la ligne reste `pending` avec sa fin jusqu’à ce que la tâche de réconciliation lise l’appareil ; un retrait répond `rollback_failed` (code
`not_recorded`) et reste `rolling_back` jusqu’à la tentative suivante. Une action temporaire qu’une version antérieure a laissée active avec une durée mais sans fin reçoit
la fin qu’elle devait avoir (heure d’effet plus durée ; quand celle-ci est largement dépassée, une heure à partir de maintenant pour qu’elle puisse encore être prolongée), une fois, auditée
`nac.end_backfilled`. La requête de la tâche d’expiration applique la même attente que sa règle de reprise (10 minutes pour un retrait qu’un autre démarrage de processus a laissé, 45 pour
celui-ci) avant sa limite, des retraits non échus ne peuvent donc pas masquer ceux qui le sont. La tâche de réconciliation lit au plus 200 appareils par passage, les lignes
douteuses en premier, puis celles lues il y a le plus longtemps ; le premier passage après un démarrage se poursuit sur les tics de cinq minutes suivants jusqu’à avoir lu chaque ligne. Quand le
blocage a disparu, la console demande *Bloquer à nouveau…* : si oui, la fenêtre **Réagir** normale s’ouvre pour la même cible, la même action et le même
équipement avec la durée que vous avez choisie pour la prolongation (sinon celle d’origine), le plan, les avertissements, les confirmations, le mot de passe,
l’interrupteur d’urgence, les plafonds et les interrupteurs de laboratoire s’appliquent donc comme pour tout nouveau blocage ; sur *Annuler*, rien ne change. DENIS ne fait jamais le nouveau blocage de
lui-même. L’ancienne action reste telle quelle jusqu’à ce que la relecture suivante la clôture comme modifiée en dehors de DENIS, ou que vous la leviez.

Quand un plan de la fenêtre expire et est refait, un avertissement que vous aviez coché ne reste coché que s’il dit les mêmes mots
à nouveau ; *J’ai lu les avertissements* est redemandé chaque fois que les avertissements ont changé.

![La liste des réponses actives](../../docs/img/enforcement-active.png)

### Actions sans échéance (4.7.0)

Deux sortes d’actions ont été faites par une route que DENIS n’utilise plus, et les deux n’ont pas d’échéance, et l’une n’a pas non plus de type d’action (une ligne de port du premier contrôle de port avec un type d’action mais sans clé de cible est fermée de la même façon) : elles restent
en vigueur jusqu’à ce qu’une personne les lève, et DENIS n’en lève jamais une de lui-même (un temps d’attente ne s’applique pas à elles). Santé
affiche **une** note pour les deux (code `nac_no_end`), « N actions faites par DENIS par une route qu’il n’utilise plus n’ont pas d’échéance »,
avec le total et le nombre par sorte de connecteur ; `GET /api/nac` porte les nombres sous `without_end`, sur les sites que le lecteur peut voir (la note compte tous les sites)
(`snmp_port`, `old_block`). La note disparaît quand la dernière action de ce type est levée ou fermée. Les actions de port se lèvent depuis la
liste sous *Réseau, Réponse, Actuellement bloqué par DENIS* ; les blocages de l’ancienne requête Block se lèvent sur l’appareil à la main
(depuis la 4.9.0, voir ci-dessous). Les deux peuvent être fermés avec *Résolu à la main…* quand DENIS ne peut pas les lever (le mot de passe, une raison et la case quand DENIS ne peut pas lire l’appareil ; la même requête,
`POST /api/nac/actions/{id}/resolved-by-hand`).

**Les blocages de l’ancienne requête Block à la mise à jour vers la 4.9.0.** À chaque démarrage, DENIS 4.9.0 regarde dans chaque base de données (SQLite et
PostgreSQL, chaque locataire) les blocages de la requête Block propre d’un connecteur (jusqu’à la 4.6) encore en vigueur. Il ne
touche jamais un appareil pour cela, ne ferme jamais un enregistrement et n’en supprime jamais aucun :

* **Les blocages de clients UniFi** sont transformés en actions ordinaires du menu Réagir (*Bloquer l’appareil*, méthode `block_sta`, sans
  échéance), quand l’enregistrement nomme le contrôleur et le site vers lesquels le connecteur pointe maintenant. Leur *Lever* passe alors par
  le même chemin que toute autre action : le même `unblock-sta` sur le contrôleur qu’avant, et le contrôleur relu
  avant que l’enregistrement dise *levé*. L’enregistrement garde son numéro et ses anciens détails et reçoit le contrôleur et le site
  (comme chaque nouvelle action les enregistre), une levée après que le connecteur a été pointé vers un autre contrôleur ou site est donc
  refusée (*Retrait échoué*) et n’y est jamais envoyée ; le journal d’audit a une entrée `nac.unifi.legacy_converted` par enregistrement. Un
  enregistrement qui nomme un autre contrôleur ou site, ou ne dit pas lequel, n’est pas transformé en action : il est marqué *à
  vérifier* (`nac_old_row_other_destination`, ci-dessous). Un enregistrement transformé en action par une version de la 4.9.0 antérieure à cette vérification
  reçoit le contrôleur et le site que ses propres détails nomment (`nac.unifi.legacy_destination` dans le journal d’audit).
* **Tous les autres enregistrements** sont marqués *à vérifier*, et Santé nomme chacun avec son numéro d’enregistrement, ce qu’il bloque, le
  connecteur et l’étape manuelle : levez vous-même le blocage sur l’appareil (le nom ou le commentaire de l’entrée commence par `DENIS` ;
  voir la page du connecteur), puis fermez l’enregistrement avec *Résolu à la main*. Le code dit pourquoi : `nac_old_row_manual_release`
  pour un enregistrement de toute autre sorte (FortiGate, PAN-OS, SonicWall, OPNsense, Check Point, Juniper, NSX, MikroTik, WatchGuard,
  Meraki, AWS, Azure, Hyper-V, Proxmox, RADIUS CoA), et pour un enregistrement UniFi dont le client est déjà détenu par une autre action en vigueur
  ou dont l’adresse n’est pas une adresse matérielle ; `nac_old_row_other_destination` pour un enregistrement UniFi qui nomme un autre
  contrôleur ou site que le connecteur maintenant, ou ne dit pas lequel (retirez le blocage sur le contrôleur et le site où
  il a été fait) ; `nac_old_row_connector_gone` quand son connecteur a été retiré ou est d’une sorte que cette version ne connaît pas ;
  `nac_old_row_no_target` quand l’enregistrement ne dit pas ce qui a été bloqué. Depuis la 4.9.0,
  DENIS ne lève plus lui-même un tel blocage : la levée de l’ancienne requête Block a été retirée (décision du 2026-12-15,
  ADR 0023), parce qu’aucune installation n’en avait d’ouverte et que le chemin des actions lèverait mal plusieurs sortes.

Quand une base de données n’a plus aucun enregistrement de ce type, DENIS le note une fois (clé de réglage `nac.legacy_rows.none_left`). Revenir à la
4.8 après la mise à jour est sans danger : la 4.8 lit un enregistrement UniFi converti comme une action et le lève avec le même appel au contrôleur (lu dans le code, non essayé sur un contrôleur).

**Actions de port faites avant la 4.2.** Le premier contrôle de port (4.0 et 4.1) coupait des ports de commutateur. *Activer* (ou *Lever*)
remet le port en service et le relit. Là où DENIS ne peut pas le faire (voir *Un port de commutateur coupé par le premier contrôle de
port* ci-dessus), *Résolu à la main* lit d’abord le port : toujours coupé, rien n’est fermé (`still_present`) ; en service, l’enregistrement est
fermé comme vérifié ; illisible, seule votre case cochée le ferme. Rien n’est écrit sur le commutateur. Tant qu’une autre action tient le
commutateur (par exemple l’*Activer* du même enregistrement est en cours), rien n’est fermé, case cochée ou non : la réponse est `switch_busy` ;
réessayez dans un instant. L’enregistrement de la fermeture (son entrée dans le journal des états, et l’entrée d’audit) dit si DENIS a lu le
port (`device_checked: true`) ou si la fermeture s’est faite sur votre parole (`device_checked: false`).

*Limite connue (meilleure estimation d’après le code, non essayée sur un commutateur).* Un enregistrement écrit par la 4.0.x ne contient pas l’adresse du commutateur, seulement
son identifiant, DENIS ne peut donc pas dire que l’identifiant désigne maintenant un autre appareil. Si une entrée de commutateur a gardé son identifiant mais a reçu un autre
appareil, et qu’un port de même nom au même index y est en service, *Résolu à la main* ferme l’ancien enregistrement comme
vérifié (`device_checked: true`), et *Activer* mettrait ce port en service. Les enregistrements à partir de la 4.1.0 contiennent l’adresse et sont
refusés dans ce cas (`switch_changed`, `cannot_tell`). Le code de la 4.0.x est gelé et inchangé ; si vous avez remplacé un commutateur sous
le même identifiant, regardez le commutateur et le port de l’enregistrement avant de le fermer.

**Blocages faits par l’ancienne requête Block.** Jusqu’à la 4.6, un blocage pouvait aussi être fait par la requête *Bloquer…* propre
au connecteur (retirée en 4.7.0). La liste marque chacun d’eux « Ancienne requête Block » (`legacy: true` dans
`GET /api/nac/connectors/blocked` et dans `GET /api/nac/actions`). Depuis la 4.9.0, DENIS ne les lève pas (sauf les blocages de clients
UniFi, que la vérification de démarrage transforme en actions ordinaires) : *Lever* sur un tel enregistrement répond `409` avec
`code: legacy_row` et la phrase selon laquelle l’enregistrement nécessite une levée manuelle, et rien n’est envoyé à aucun appareil.
`POST /api/nac/connectors/{id}/plan` et `/apply` avec `action: unblock` répondent `410` avec `code: retired`, comme le fait un blocage depuis la
4.7.0. Levez vous-même le blocage sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* : une raison, votre mot de passe et
la case qui dit que vous l’avez retiré. DENIS n’envoie rien et ne vérifie rien ; il ferme l’enregistrement comme *Modifié en dehors de DENIS*, pas
comme levé, et l’audite (`nac.<kind>.closed_by_hand`).

### Les états d’une action

Chaque action a un état. Les scripts le lisent comme `state` dans `GET /api/nac/actions` (les mots ci-dessous sont dans `state_info`
à côté). `disabled` est le nom historique de « en vigueur et confirmée ». Les états *actifs* peuvent encore avoir effet sur un
appareil, et une cible n’a qu’une seule action active à la fois ; les autres sont de l’historique. La colonne *Peut faire* est ce que
les boutons et l’API acceptent dans cet état, et *Passe à* est tout changement que le code fait depuis lui. Le tableau est écrit
à partir du code (`src/nac_state.rs`) et un test échoue quand il diffère. Depuis la 4.6.0, DENIS vérifie chaque changement
d’état par rapport à ce tableau : un changement qui n’y figure pas est quand même enregistré dans cette version, et est marqué dans
l’historique des états de l’action (`unlisted_move`, raison `unlisted`) et dans le journal, pour qu’on puisse le trouver ; Santé compte ceux des
30 derniers jours ; les propres tests de DENIS échouent sur lui.

<!-- states:begin -->

| État (`state`) | Mots | Actif | Couleur | Mot de résultat | Peut faire | Passe à |
|---|---|---|---|---|---|---|
| `pending` | Démarrage | oui | warn | `pending` | rien | `disabled`, `unconfirmed`, `partial`, `failed`, `completed` |
| `disabled` | En vigueur | oui | neutral | `enforced` | `check`, `release`, `extend`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `unconfirmed` | Non confirmé | oui | warn | `unconfirmed` | `check`, `release`, `extend`, `resolve_by_hand` | `disabled`, `partial`, `rolling_back`, `restored`, `restored_elsewhere`, `failed`, `completed` |
| `partial` | Partiellement fait | oui | warn | `partial` | `check`, `release`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `rolling_back` | En cours de retrait | oui | warn | `rolling_back` | rien | `disabled`, `unconfirmed`, `partial`, `rolling_back`, `rollback_failed`, `restored`, `completed` |
| `rollback_failed` | Retrait échoué | oui | bad | `rollback_failed` | `release`, `retry`, `resolve_by_hand` | `rolling_back`, `restored`, `restored_elsewhere` |
| `restored` | Levée | non (historique) | ok | `restored` | rien | rien |
| `restored_elsewhere` | Modifié en dehors de DENIS | non (historique) | neutral | `restored` | rien | rien |
| `failed` | Échec | non (historique) | bad | `failed` | rien | `unconfirmed` |
| `completed` | Terminé | non (historique) | ok | `completed` | rien | rien |

<!-- states:end -->

La fenêtre de détail de l’action se lit en mots simples : la chronologie dit « Démarrage → En vigueur » et chaque étape sur l’appareil dit
*Terminé*, *Refusé par l’appareil*, *Inutile* ou *Pas de réponse claire*. Survolez un mot pour voir la valeur brute que le support peut vous
demander. Un retrait qui constate que la chose a déjà disparu (un client Wi-Fi parti avant la suppression de sa ligne) compte comme *Inutile*,
pas comme un refus.

Sur SQLite, chaque écriture de l’enregistrement d’action (l’intention écrite avant que l’appareil soit modifié, chaque étape, chaque changement
d’état, un plan pris) est synchronisée sur le disque avant que DENIS réponde ou continue (4.6.0) : une coupure de courant ne reprend pas une action
sur laquelle DENIS a déjà agi. Le reste de la base de données (appareils, trafic, métriques) est synchronisé moins souvent, comme avant, une coupure
de courant peut donc en perdre les derniers instants. PostgreSQL synchronise chaque commit selon ses propres réglages.

## Actions des règles

**Nouveau en 4.2.** « Préparer une réponse que j’approuve » ne fait rien en soi. « Réagir automatiquement » est
**Expérimental** : il n’a été testé que contre des connecteurs simulés, pas sur du matériel réel. L’API est dans
[API : actions des règles](api.md#actions-des-règles).

Chacune de vos propres règles (une règle IT ou une règle OT de la page Règles) ainsi que chaque politique de zone et liste d’autorisation ont un
réglage, **Quand cette règle correspond**, avec trois choix. Il apparaît une fois la règle enregistrée.

* **Seulement me prévenir** (par défaut). Vous recevez une alerte. DENIS ne change rien sur votre réseau.
* **Préparer une réponse que j’approuve.** DENIS tient un blocage prêt ; rien ne se passe tant que vous ne l’approuvez pas avec votre
  mot de passe.
* **Réagir automatiquement** (*Expérimental*). DENIS bloque de lui-même, pour une durée limitée, et vous le dit ; vous pouvez
  l’annuler.

Sous le choix, **Ce que cela ferait** montre à quelle fréquence la règle aurait correspondu au cours des 7 derniers jours, sur quels
appareils, ce qui serait arrivé à chacun et par quel connecteur, et environ combien de réponses par jour
attendraient votre décision. Pour une règle enregistrée, il compte les alertes propres à la règle ; pour une règle IT ou OT en cours de modification, c’est une estimation
d’après ce que DENIS a appris (les mêmes chiffres que la simulation propre de la règle). Un appareil pour lequel DENIS ne prépare jamais de réponse
est listé comme *Jamais*, avec la raison : les appareils industriels (sauf l’expéditeur que nomme une règle OT), DENIS lui-même, la
passerelle, l’équipement réseau et les serveurs, et la liste « Ne pas toucher ». Une règle qui préparerait plus de 20 réponses par jour
vous demande d’abord de cocher une case.

**Quelle règle peut faire quoi.**

| Règle | Agit sur | Préparer pour approbation | Automatique |
|---|---|---|---|
| Politique de zone (refus) | l’appareil qui l’a enfreinte | bloquer l’appareil, quarantaine | bloquer l’appareil, quarantaine |
| Liste d’autorisation | l’appareil qui l’a enfreinte | bloquer l’appareil, quarantaine | bloquer l’appareil, quarantaine |
| Règle IT | l’appareil, ou seulement sa connexion vers cette adresse et ce port | bloquer la connexion (par défaut), bloquer l’appareil, quarantaine | bloquer la connexion, bloquer l’appareil |
| Règle OT | l’**expéditeur** de la commande, jamais la cible (l’automate) | bloquer la connexion de l’expéditeur vers la cible (par défaut), mettre l’expéditeur en quarantaine | jamais |

Les règles intégrées restent sur « seulement prévenir » en 4.2.

**Après une mise à niveau.** Une politique qui proposait de bloquer des appareils (le réglage de la 4.1) est mise sur « préparer », par le meilleur
connecteur du chemin de l’appareil. Une politique marquée pour l’application automatique en 4.1 reste automatique et active : une mise à niveau
n’annule pas une marque délibérée.

### En attente de votre approbation

Une règle réglée sur « préparer » transforme une correspondance en une réponse qui vous attend : dans **Réseau → Réponse** (première section),
sur la page Alertes, dans le panneau de l’appareil et derrière la cloche (« Laptop-17 a enfreint « Cameras: no internet ». Une réponse est
prête pour votre approbation. »). Une politique de zone ou une liste d’autorisation en prépare une après 3 minutes distinctes en 10 minutes ; une
règle IT ou OT à sa première correspondance. Chaque ligne dit quelle règle a correspondu, combien de fois et quand en dernier, et ce qui est prêt : la
réponse, pour combien de temps (1 heure sauf si la règle dit autrement) et par quel connecteur, avec la raison pour laquelle DENIS l’a choisi :

1. un pare-feu sur le chemin de l’appareil (*vérifié* : il route le réseau de l’appareil et en est la passerelle), le
   réseau le plus spécifique en premier. L’adresse qu’un contrôleur indique pour l’appareil (UniFi, Meraki, Omada et les autres qui lisent des clients) compte
   comme l’endroit où l’appareil est maintenant, un appareil passé derrière un routeur que DENIS ne voit pas est donc toujours placé ; la carte dit comment
   et où le contrôleur le voit ;
2. un connecteur qui *contrôle cet appareil directement* (un contrôleur ou un hyperviseur), seulement quand il liste l’appareil comme l’un
   de ses propres clients à l’instant : DENIS lit les clients des connecteurs qui le proposent (activez *Lire les clients*), les fait correspondre
   par adresse matérielle et fait confiance à une lecture qui n’est pas périmée et à un client en ligne qui a été vu par le contrôleur
   dans les trois intervalles de lecture. Un connecteur non rattaché à un site ne compte que lorsque l’adresse matérielle appartient à des appareils
   d’un seul site : un appareil connu sur deux sites n’est listé que par un connecteur rattaché au bon site. La carte dit comment le contrôleur le voit (en Wi-Fi sur un point d’accès, ou en filaire derrière un commutateur). C’est un élément de preuve, pas la preuve que le trafic s’arrête : le résultat de l’action est la relecture propre au contrôleur. Un connecteur qui ne
   liste pas l’appareil n’est jamais choisi pour vous ; vous pouvez quand même le choisir en examinant la réponse, avec son avertissement ;
3. un pare-feu *configuré pour router ce réseau (non vérifié)* ;
4. pour une quarantaine, *le port du switch où se trouve l’appareil*, seulement quand DENIS connaît ce port avec certitude et que rien d’autre
   ne se trouve derrière lui.

Quand DENIS ne peut pas dire quel pare-feu est sur le chemin de l’appareil, la réponse est quand même préparée et vous choisissez le
pare-feu en l’examinant ; la fenêtre du plan vous demande alors de cocher l’avertissement de chemin. Un connecteur choisi dans la règle est
utilisé quand il peut agir, et la ligne le dit quand il ne le peut pas.

* **Examiner...** ouvre la fenêtre de plan normale, remplie. Votre propre motif, chaque case d’avertissement et votre mot de passe restent
  obligatoires : un clic ouvre une fenêtre prête, il ne bloque jamais de lui-même.
* **Pas maintenant** la masque pendant 4 heures, 1 jour ou 3 jours. Elle ne revient que si la règle correspond de nouveau après cela. Une règle
  réglée pour réagir automatiquement n’agit pas non plus dessus entre-temps.
* **Refuser** : *C’est normal pour cet appareil* ou *La règle se trompe ici*. Aucune nouvelle réponse pour cet appareil et cette règle
  tant que la règle ne change pas ; le second choix propose d’ajouter une exception.

Un appareil et une règle ont au plus une réponse en attente. Une règle en a au plus 20 en attente à la fois et 10 nouvelles par heure ;
au-delà, la liste dit que la règle est peut-être trop large et propose **Passer la règle en « seulement prévenir »**. Aucune réponse n’est
préparée pour un appareil de la liste « Ne pas toucher », pour l’appareil d’un connecteur ou d’un commutateur, ni tant que DENIS a une action sur
l’appareil ni pendant une heure après sa fin. DENIS revérifie une réponse en attente toutes les 5 minutes : elle se ferme quand la
règle est désactivée, supprimée ou réglée sur seulement prévenir, quand l’appareil devient « Ne pas toucher », ou quand l’appareil est déjà
bloqué. Une réponse non approuvée expire 3 jours après sa préparation, même si l’appareil continue de correspondre ; la
correspondance suivante en prépare une neuve. Chaque réponse préparée déclenche son propre avis, nommant son appareil et ouvrant cette
réponse, et au plus 6 d’entre eux par heure atteignent vos canaux de notification. Rien n’est approuvé depuis une notification, un lien
ou un téléphone : les liens ne font qu’ouvrir la console.

### Réagir automatiquement

**Expérimental.** Le choix automatique reste grisé, avec une ligne par raison et un lien **Solution :**, tant que tout
ce qui suit n’est pas vrai : l’application des mesures est activée, les deux interrupteurs de laboratoire sont activés, l’automatisation par des règles est activée (voir [Automatisation](#automatisation)),
votre compte peut utiliser la réponse, un connecteur et une méthode fixes sont choisis (jamais « le meilleur du chemin »), et la sorte
de règle le permet.

* **D’abord une période d’essai.** Le choisir exige votre mot de passe et lance une période d’essai d’au moins 7 jours. Pendant l’essai, DENIS
  continue de préparer des réponses pour votre approbation et exécute toute la décision automatique sans l’appliquer : il note
  ce qu’il aurait fait (ou pourquoi il n’aurait pas agi). **Relevés de la période d’essai...** sous le choix les liste ;
  jugez chacun *Juste*, *N’aurait pas dû agir* ou *Mauvais appareil*. Approuver la réponse correspondante compte comme juste,
  la refuser comme faux (une approbation ou un refus juge un seul relevé, et une approbation compte comme juste seulement quand vous
  avez appliqué ce que la règle aurait fait : la même réponse, le même connecteur et le même appareil). Une réponse qui continue de correspondre forme
  un relevé par jour. Elle ne peut agir d’elle-même qu’après l’essai, quand elle aurait agi au moins 3 fois (les relevés
  d’un appareil d’une même journée comptent une fois), qu’au moins 90 % de ce que vous avez jugé concorde, et que vous n’avez marqué aucun « mauvais appareil » au cours des
  7 derniers jours. L’activer pour de bon
  (dans la même liste) exige votre mot de passe et la phrase tapée **AUTOMATIC ENFORCEMENT**. La liste reste lisible pendant
  90 jours ensuite, pour comparer.
* **Deux correspondances.** Une règle IT n’agit d’elle-même qu’après 2 correspondances espacées d’au moins 10 minutes. Un blocage de connexion exige aussi
  que l’administrateur qui a activé l’automatisation détienne l’autorisation de bloquer des connexions.
* **Seulement ce que l’appareil a ouvert lui-même.** Une connexion avec une adresse extérieure est enregistrée sous
  l’appareil local, peu importe qui l’a ouverte. Une politique de zone, une règle IT et Autopilot sur une suggestion
  de blocage n’agissent donc d’eux-mêmes que lorsque DENIS a vu les poignées de main TCP et que l’appareil a ouvert
  assez des connexions à l’origine de la réponse : autant qu’il en faut pour une suggestion de blocage (3 par défaut)
  pour une politique de zone, 2 correspondances à au moins 10 minutes d’intervalle pour une règle IT. Quand l’autre
  côté les a ouvertes, quand DENIS n’a pas vu le début (une connexion ouverte depuis longtemps, un agent plus ancien),
  ou pour UDP et les autres protocoles sans poignée de main, la réponse reste préparée et vous attend (code
  `opener_not_confirmed`).
* **Connexions d’une règle IT.** Les enregistrements de flux de DENIS ne gardent aucun sens (le port est le plus petit des deux), un
  blocage de connexion préparé par une règle IT dit donc que le sens est la supposition de DENIS. Le plan en avertit, un tel blocage
  vous attend donc toujours ; bloquez plutôt l’appareil si cela doit se faire tout seul. Une connexion vers une adresse IPv6 est
  bloquée depuis l’adresse IPv6 de l’appareil.
* **Limites.** Au plus 1 ou 2 réponses automatiques par règle et par heure (1 par défaut), dans les limites de
  [Ce que DENIS fait de lui-même](#ce-que-denis-fait-de-lui-même-et-ce-quil-ne-fait-jamais). Jamais plus de 7 jours. Jamais quand
  le plan a un avertissement : la réponse vous attend alors, et la ligne dit pourquoi DENIS n’a pas agi.
* **Chaque modification de la règle** ou d’une zone quelconque (toute sorte de règle peut nommer des zones) ramène « automatique » à « préparer »,
  avec un avis qui dit pourquoi. La disparition de son connecteur aussi. Une règle modifiée dans les 24 dernières heures n’agit pas
  d’elle-même.
* **Lever ce qu’elle a fait** peut aussi mettre la règle en pause : *Mettre aussi en pause...* dans la fenêtre de levée la renvoie à « préparer »
  (la même réponse), sans mot de passe.
* **Désactiver l’automatisation** met en pause toutes les règles automatiques : elles préparent à la place des réponses à approuver.
* **Depuis une console MSP**, « préparer » est une modification de Configuration ; « automatique » et son activation pour de bon sont des modifications
  d’Application. Une réponse automatique qu’un technicien a choisie, ou activée pour de bon, revient à « préparer » quand le lien
  MSP prend fin.

Chaque changement du réglage figure dans le journal d’audit avec l’ancienne et la nouvelle valeur (`policies.response`, par `denis` pour
les changements automatiques), de même que `policies.response.live`, `nac.prompt.dismissed`, `nac.prompt.reviewed`,
`nac.rule_trial.would` et `nac.rule_trial.judged`. L’action elle-même est `nac.<connector>.<action>`, par vous (approuvée)
ou par `rule:<policy id>` (automatique), comme pour toute autre action.

**Une liste de menaces réglée pour bloquer d’elle-même** passe par la même période d’essai depuis la 4.7.0 (au moins 7 jours, au moins 3 relevés « aurait
bloqué », 90 % des jugés justes, aucun « mauvais appareil » au cours des 7 derniers jours, puis le mot de passe et
**AUTOMATIC ENFORCEMENT**), avec deux différences : vous jugez ses relevés dans la fenêtre d’essai propre à la liste (approuver ou
refuser un blocage préparé n’en juge aucun), et une fois active elle ne bloque que ce qu’elle a détecté après son activation. Une liste
qui bloquait d’elle-même avant la 4.7.0 continue de le faire depuis le début, sans période d’essai (activée ou désactivée à la mise à niveau). Voir
[Listes de menaces](threat-lists.md#lessai-dune-liste-qui-bloque-delle-même).

![Une réponse en attente d’approbation sur la page Alertes](../../docs/img/enforcement-prompts.png)

## Pas encore disponible

* **Les actions de règle** pour les règles intégrées, l’approbation depuis un téléphone, et une ligne sur l’alerte elle-même disant qu’une réponse est
  préparée.

* **L’application des mesures depuis une console MSP** sur le serveur principal local d’un client n’est pas construite pour les actions sur les appareils au-delà de ce que permettent le niveau
  et les cases de la [Gestion MSP](msp-management.md).

## Tester un connecteur, et ce que signifie le résultat (4.5)

* **Tester la connexion lit l’appareil**, aussi quand l’application des mesures est désactivée et quand la limite horaire est atteinte :
  ces deux choses protègent les modifications, et un test ne change rien. Un jeton erroné, un mot de passe erroné ou un appareil injoignable font échouer
  le test (avant la 4.5, le test de FortiGate et des sortes testées par un blocage à blanc réussissait sans contacter
  l’appareil tant que l’application des mesures était désactivée, et une connexion FortiGate ou UniFi échouée pouvait quand même afficher ✓).
* **Le résultat est conservé par DENIS, pas par la console.** Un enregistrement qui ne change ni les réglages ni un identifiant (un
  renommage, une mise en pause, une reprise) conserve le résultat ; tout autre enregistrement l’efface à *Non testé*, parce qu’il ne décrit plus
  ce qui est stocké. Un test dont le connecteur a été modifié pendant qu’il s’exécutait n’est pas enregistré. Quand vous ajoutez un connecteur, le résultat
  d’un test d’exactement ces réglages dans la dernière demi-heure est conservé.
* **Ajouter un équipement enregistre en pause une connexion non testée ou échouée** (la case *L’enregistrer en pause* reste cochée jusqu’à ce que le test
  d’exactement ces valeurs réussisse ; décochez-la pour l’enregistrer active quand même). Changez une valeur après un test et le résultat est
  effacé.
* RADIUS CoA n’a pas de sonde inoffensive : son test ne vérifie que les réglages et le dit ; DENIS contacte l’équipement d’accès à la
  première vraie action.
* Une connexion SSH qui échoue dit pourquoi quand ssh le dit : nom d’utilisateur ou mot de passe refusé, clé d’hôte changée ou pas
  encore connue, appareil injoignable.

## Où le trouver dans la console

**Réseau** est un groupe du menu de gauche, comme Réglages, avec sept pages : Carte, Équipements, Contrôles de service, Connexions, Modifications de configuration, Réponse et Configuration du réseau (les trois pages de la 4.6.0 sont décrites dans [Contrôles de service](service-checks.md), [Comptabilité RADIUS](radius-accounting.md) et [Modifications de configuration](config-changes.md)). Celles qui concernent l’équipement et les réponses :

* *Réseau → Carte* (auparavant *Topologie*) : la passerelle que DENIS connaît, vos commutateurs et les câbles entre eux ; cliquez sur un commutateur pour voir ses ports avec un rôle et sa raison (liaison montante, trunk, agrégation de liens, gestion, infrastructure, accès). **Lire maintenant** est sur chaque commutateur (dans *Équipements*).
* *Réseau → Équipements* : chaque commutateur que DENIS lit et chaque pare-feu, contrôleur ou plateforme cloud par lequel il agit, dans un seul tableau (c’étaient *Réglages → Commutateurs* et *Réglages → Connecteurs*). Ajoutez un commutateur ou un connecteur, lisez-en ou testez-en un, et faites le **test d’écriture** d’un commutateur. Quand DENIS reconnaît votre passerelle comme un pare-feu, il propose de configurer ce connecteur.
  Une ligne par appareil physique : un commutateur que DENIS lit et un connecteur par lequel il agit forment une ligne à deux rôles (*Ports · SNMP*, *Enforcement · kind*) quand la couche d’identité dit qu’ils sont un même appareil, ou quand les deux sont configurés sur la même adresse (la ligne dit lequel : *même adresse*, *indiqué par l’appareil*, *joint par l’administrateur*) ; la ligne prend le nom du connecteur, les réglages, les identifiants, Modifier et Supprimer restent propres à chaque rôle. La ligne montre l’état en quelques mots (*lu il y a 2 min*, *testé il y a 1 j*, *pas de table de transfert*, *simulateur seulement*) ; le chevron ouvre le détail avec les phrases complètes, ce qu’il peut faire, la dernière action, le site et son raccordement. *Lire maintenant*, *Tester* et *Modifier* restent visibles, le reste (*Tester l’écriture*, *Bloquer…*, *Placés à la main…*, *Supprimer…*) est dans le menu **⋯**.
* *Réseau → Réponse* : un bandeau indiquant si l’application des mesures est activée, la limite horaire et ce que votre compte peut ou ne peut pas faire, *Actuellement bloqué par DENIS* (chaque réponse en vigueur avec son origine : une personne, une politique d’automatisation par son nom, Autopilot ; lever une réponse automatique peut aussi mettre sa politique en pause), les réponses en attente de votre approbation, et *Appareils « Ne pas toucher »* (groupés : intégrés, votre liste, listes des connecteurs). Ce que chaque équipement peut faire se trouve sous *Réseau → Équipements*.
* *Réseau → Configuration du réseau* : une configuration guidée en sept étapes (découvrir, confirmer la passerelle, ajouter l’équipement, même appareil ?, câbles dont DENIS n’est pas sûr, identifiants d’écriture, essai à blanc).

![Réseau → Réponse : le bandeau, les réponses en vigueur et les appareils « Ne pas toucher »](../../docs/img/network-response.png)

![Réseau → Équipements avec deux connecteurs de pare-feu configurés](../../docs/img/enforcement.png)

Les deux images viennent des données de démonstration ; les réponses et les deux connecteurs qu’on y voit sont des substituts, parce qu’une console de démonstration n’active jamais l’application des mesures.

*Réglages → Politique de réponse* conserve ce que DENIS est **autorisé** à faire : l’interrupteur d’urgence et la limite horaire, les interrupteurs de laboratoire et *Automatisation*, sous un bandeau d’état. Le panneau d’un appareil a le bloc **Emplacement et réponse** et le menu **Réagir…**. *Utilisateurs* montre les autorisations d’application de chaque administrateur.

Les anciennes adresses continuent de fonctionner : `#topology` ouvre *Réseau → Carte*, `#settings/switches` et `#settings/connectors` (et leurs formes `/<id>/<field>`) ouvrent *Réseau → Équipements*, et `#settings/enforcement`, `#settings/nac` et `#settings/automation` ouvrent *Réglages → Politique de réponse*.

## Détails depuis la console

Les champs que partagent tous les connecteurs de pare-feu. La console affiche une courte ligne sous chaque champ et une courte note derrière son (i) ; l’explication complète est ici. Les champs propres à un seul connecteur sont expliqués sur la page de ce connecteur.

- **Au maximum ce nombre de règles de refus de DENIS** : DENIS refuse un nouveau blocage de flux quand il gère déjà ce nombre de règles de refus sur ce connecteur (50 par défaut, de 1 à 1000). La levée d’un blocage libère une place.
- **Réseaux entre lesquels ce pare-feu route (CIDR, p. ex. 10.0.0.0/24)** : facultatif. Quand il est renseigné, DENIS avertit avant de bloquer un flux dont un appareil n’est dans aucun de ces réseaux, parce que le trafic pourrait ne jamais passer par ce pare-feu. Vide signifie que DENIS ne peut pas dire si le pare-feu est sur le chemin : ses actions sont alors listées sous *Autres équipements*, jamais recommandées et jamais utilisées par l’automatisation.

## Les pages des connecteurs

[SNMP v2c & v3 (coupure de port et VLAN de quarantaine)](nac/snmp.md), [Fortinet FortiGate](nac/fortigate.md), [Palo Alto PAN-OS](nac/paloalto.md),
[OPNsense](nac/opnsense.md), [SonicWall](nac/sonicwall.md), [Check Point](nac/checkpoint.md),
[Juniper SRX](nac/juniper.md), [WatchGuard Firebox](nac/watchguard.md), [MikroTik RouterOS](nac/mikrotik.md),
[Ubiquiti UniFi](nac/unifi.md), [Cisco Meraki](nac/meraki.md), [TP-Link Omada](nac/omada.md), [Contrôleur sans fil Cisco Catalyst 9800](nac/ciscowlc.md), [VMware NSX-T Data Center (NSX-T)](nac/nsx.md),
[Groupes de sécurité Amazon Web Services (AWS)](nac/aws.md), [Groupes de sécurité réseau Microsoft Azure (NSG)](nac/azure.md), [Microsoft Hyper-V](nac/hyperv.md),
[Proxmox Virtual Environment (VE)](nac/proxmox.md) et [Changement d’autorisation RADIUS (CoA)](nac/radius_coa.md). Ce qui est testé à quel niveau, et la liste de contrôle
du laboratoire du propriétaire, se trouve dans [Validation de l’application des mesures](nac/validation.md). La vue d’ensemble des connecteurs est dans
[Zones et politiques](segmentation.md#connecteurs-dapplication) ; l’API des actions est dans [API](api.md).

<!-- source-sha256: b661a68af809d5481c86a2348b3ef9c91853bac746609a2dffb3a6526e41da1d -->
