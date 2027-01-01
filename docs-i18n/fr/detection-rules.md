# Règles de détection

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/detection-rules.md) fait foi.*

**Les consulter et les modifier dans la console :** l’onglet **Règles** est une seule liste avec un seul modèle. En haut : la barre d’outils (un résumé,
une recherche qui trouve une règle par son nom, son identifiant ou des mots avec la touche `/`, les filtres *Toutes*,
*Activé*, *Désactivé*, *Nouveau dans 4.11.0* (la version que vous avez installée ; seulement tant
qu’une règle porte encore cette marque), *Alerte en 7 jours*, *Modifiées*, *Sans données*, et un seul menu **+ Nouvelle règle**), puis **Réglages
pour toutes les règles** repliés sur une ligne (score minimal, mode apprentissage, Protection des performances, profils de discrétion ; on y trouve aussi le
réglage des règles recommandées d’une nouvelle version et *Séquences et comptages (expérimentale)*). Vient ensuite **une seule carte, Vos
règles** : tout ce que vous avez écrit (règles IT, règles OT, règles à plusieurs conditions) et, dans un groupe *Envoyée par <MSP>*, les règles
que votre MSP a livrées, chacune avec une marque qui indique de quel type il s’agit. En dessous, les règles intégrées, classées par ce qu’elles détectent : **IT ·
réseau** (*Appareils et présence*, *Trafic vers l’extérieur*, *À l’intérieur du réseau*, *DHCP et DNS*, *Commutateurs*) et **OT ·
industriel** (*Commandes vers les automates*, *Chemins et frontières*). Un groupe est fermé sauf si l’une de ses règles a émis une alerte
ces 7 derniers jours ; son en-tête compte les règles, combien sont activées, les alertes, les règles modifiées, les nouvelles et celles qui ont besoin
de données. En bas de la page se trouvent les volets *Acceptées comme normales par Autopilot*, *Masquées par « C’est normal »* et *Utilité
de chaque règle*.

**Chaque règle est une ligne, et chaque ligne a le même interrupteur avec la même signification : activé = la règle juge et émet des alertes ;
désactivé = elle ne fait rien** (elle n’est ni exécutée ni comptée). La ligne montre l’interrupteur, le nom, l’identifiant, de petites marques
(*Nouveau dans 4.11.0*, *Recommandé*, *Expérimental*, *En pause : trop lente*, *modifié*, *bruyante*, *nécessite
l’analyse du trafic*, exceptions,
*n non émises*), la [charge de traitement](#charge-de-traitement) de la règle, **Plus discret / Normal / Plus fort** (la moitié, une fois et deux fois
son poids par défaut ; tout autre poids apparaît sous la forme `×1.5` ; sur un téléphone, un seul choix) et **n alertes / 7 j**, qui ouvre ces alertes
sur la page Alertes. La flèche ouvre les détails : ce dont la règle a besoin, une ligne *Alerte toujours.* quand la règle ne peut jamais être
rendue silencieuse, *En pause : trop lente* avec le bouton **Relancer** quand la protection contre la surcharge l’a mise en pause, le poids (`0` = désactivé,
`0.5` = deux fois moins fort, `2` = deux fois, les scores sont plafonnés à 100), *Alerter seulement à partir du score*, les seuils (par exemple combien
d’écarts types comptent comme un transfert inhabituel, ou combien de temps un appareil doit être silencieux), *Pourquoi elle n’a pas émis* et les
exceptions. **L’interrupteur enregistre immédiatement** (une entrée dans le journal d’audit à chaque fois, avec Annuler dans la notification, pour tout type de règle ; la réactiver
revient au poids par défaut). Les poids et les seuils sont rassemblés dans une barre en bas, « n modifications non enregistrées · Abandonner · Enregistrer les
modifications ». Quand l’analyse du trafic (`--flows`) est désactivée, une bande en haut indique combien de règles ne peuvent pas se déclencher. Les modifications s’appliquent en
quelques secondes, survivent aux redémarrages, sont limitées à des plages raisonnables sur le serveur et sont inscrites dans le journal d’audit ; *Tout rétablir
par défaut* revient aux valeurs par défaut. Les options de ligne de commande (`--min-score`, `--rule-weight`, `--silent-minutes`, …) fixent les valeurs de départ ;
une valeur enregistrée dans la console l’emporte sur elles. La console règle les règles examinées ci-dessous et ajoute trois choses qui vous sont propres,
décrites dans [Adapter les règles à votre réseau](#adapter-les-règles-à-votre-réseau). API : `GET/PUT/DELETE /api/rules`.

Toutes les règles sont **fondées sur des règles et explicables** : chaque alerte montre les facteurs qui ont produit son score. Les scores vont
de 0 à 100 ; en dessous de `--min-score` (30 par défaut), un événement est seulement journalisé. Chaque règle peut être pondérée ou désactivée :
`--rule-weight <rule>=<weight>` (`0` désactive, `0.5` réduit de moitié, jusqu’à `5`).
Une règle au poids `0` n’émet rien. Depuis la 4.6.2, une règle qui n’apprend rien pendant qu’elle observe (`mining_pool`,
`anonymizer_contact`, `dns_threat_domain`, `inbound_then_fetch`, `gateway_changed`, `lifecycle_device_seen`, `mac_flood`,
`ot_cross_cell`, `ot_offhours_command`, `ot_remote_access_path`) n’est pas exécutée du tout au poids `0` ; elle ne coûte donc rien et ne
garde aucun intervalle entre les alertes : réactivée, elle alerte à la correspondance suivante. Toute autre règle continue d’apprendre en silence au
poids `0` (ce qu’un appareil contacte habituellement, quels outils et protocoles il utilise), de sorte que la réactiver ne commence pas
par une salve d’alertes « première fois ». `anonymizer_contact` suit le poids de `threat_list_match` tant qu’elle n’en a pas un à elle.

Noms de règles pour `--rule-weight` : `new_device`, `new_destination`, `volume_anomaly`, `new_port`,
`unusual_hours`, `arp_conflict`, `device_silent`, `rogue_dhcp`, `new_device_burst`, `threat_list_match`,
`lan_scan`, `lan_sweep`, `outbound_fanout`, `dhcp_options_changed`, `dhcp_starvation`, `new_destination_v6`, `ot_new_conversation`, `ot_control_command`, `ot_internet_exposure`,
`ot_purdue_skip`, `ot_unexpected_writer`, `ot_command_watch`, `ot_write_escalation`, `ot_goose_conflict`, `it_watch`, `segmentation_violation`, `inbound_from_public`,
`dns_resolver_changed`, `port_move`, `new_on_port`, `vlan_change`, `fingerprint_changed`, `ot_new_function`, `ot_program_upload`,
`ot_concurrent_masters`, `ot_identity_changed`, `iot_initiates_admin`, `admin_into_critical`, `dns_threat_domain`,
`remote_access_tool`, `ot_recon`, `ot_cross_cell`, `ot_new_protocol`, `ot_remote_access_path`,
`ot_write_rate`, `ot_offhours_command`, `ot_exception_burst`, `inbound_bruteforce`, `inbound_then_fetch`,
`dns_nxdomain_burst`, `mining_pool`, `vpn_tunnel_start`, `anonymizer_contact`, `admin_spread`, `new_admin_listener`,
`daily_upload_new_owner`, `gateway_changed`, `rogue_dhcpv6`, `lifecycle_device_seen`, `mac_flood`, `hostname_clone`,
`rogue_network_device`, `dynamic_dns_first_use`, `new_domain_for_server`, `upload_to_file_share`,
`inbound_new_country`, `slow_scan`, `cleartext_admin_use`, `llmnr_nbns_responder`, `ot_time_source_changed`,
`ot_register_range`, `threat_list_domain`, `threat_list_url`, `threat_list_address`, `custom_rule`,
`protocol_on_unusual_port`, `cleartext_protocol_in_use`, `risky_protocol_to_internet`, `syslog_login_failures`,
`syslog_config_change`, `ai_service_first_use`, `upload_to_ai_service`, `ai_service_from_unusual_device`,
`quiet_target_touched`, `bittorrent_use`.

Chaque alerte est accompagnée de **conseils** : cliquez sur une alerte (onglet Alertes ou Événements) pour voir son résumé, *pourquoi* elle a obtenu ce
score, et *que faire ensuite*. Les mêmes conseils figurent dans `GET /api/meta/options` (`advice`).

## Les règles ajoutées dans la 4.3, en un coup d’œil

DENIS 4.3 ajoute plus de 40 détections. Chacune a sa propre section plus bas, avec ce dont elle a besoin, comment elle note et ce qui en fait
une fausse alerte ; voici la version simple, une phrase chacune. Elles ne sont désactivées que si vous mettez leur poids à `0`.

**Réseaux industriels** (voir le [guide OT](ot-guide.md)) :

* `ot_new_function` : un appareil utilise sur un automate une fonction qu’il n’avait jamais utilisée.
* `ot_program_upload` : quelqu’un copie le programme hors d’un automate. Jamais silencieuse.
* `ot_concurrent_masters` : deux machines différentes écrivent sur le même automate en moins de dix minutes. Jamais silencieuse.
* `ot_identity_changed` : un automate annonce un autre micrologiciel, numéro de série, produit ou fabricant. Jamais silencieuse. Sous le score minimal (une période d’apprentissage relancée), elle est signalée une fois et enregistrée comme événement d’information.
* `ot_recon` : un appareil demande à de nombreux appareils industriels qui ils sont, comme le fait un scanner. Sous le score minimal (une
  période d’apprentissage relancée), une première demande et un balayage plus large sont signalés une fois et enregistrés comme événements d’information.
* `ot_cross_cell` : une écriture ou une commande passe entre deux appareils dont la « Zone / cellule » du registre diffère, et aucune politique de zone n’en décide.
* `ot_new_protocol` : un appareil industriel commence à utiliser un protocole ou un service qu’il n’avait jamais utilisé. Sous le score minimal (une période d’apprentissage relancée), elle est signalée une fois et enregistrée comme événement d’information.
* `ot_remote_access_path` : un outil de bureau à distance ou d’assistance à distance atteint un appareil d’une cellule de commande.
* `ot_write_rate` : un chemin écrit beaucoup plus souvent qu’il ne l’a jamais fait au cours des 14 derniers jours.
* `ot_offhours_command` : une écriture ou une commande arrive en dehors des heures de travail que vous avez déclarées pour le site. Elle ne fait rien
  tant qu’aucun horaire n’est défini.
* `ot_exception_burst` : un appareil refuse de nombreuses demandes en quelques minutes, comme lors d’un sondage de registres.

**Réseaux de bureau et IT :**

* `inbound_bruteforce` : un réseau extérieur essaie encore et encore un port de connexion d’un appareil.
* `inbound_then_fetch` : un appareil atteint depuis Internet va ensuite chercher quelque chose à un endroit qu’il n’utilisait jamais. Jamais
  silencieuse.
* `dns_threat_domain` : un appareil recherche un domaine qu’une liste de menaces désigne comme infrastructure de logiciel malveillant. Jamais silencieuse.
  La liste nécessite une clé abuse.ch gratuite (voir [`threat_list_match`](#threat_list_match--contact-avec-une-adresse-connue-comme-malveillante-nécessite---flows-et-une-liste-de-menaces)).
* `dns_nxdomain_burst` : un appareil obtient des réponses en échec pour de nombreux domaines d’apparence aléatoire, comme le fait un logiciel malveillant qui cherche son serveur. Sous le score minimal (une période d’apprentissage relancée), la salve est enregistrée comme événement d’information, au plus un par appareil toutes les 6 heures (4.7.0 : l’événement d’information a son propre intervalle, distinct de celui de l’alerte).
* `mining_pool` : un appareil contacte un pool de minage de cryptomonnaie.
* `vpn_tunnel_start` : un appareil ouvre pour la première fois un tunnel VPN vers Internet.
* `anonymizer_contact` : un appareil contacte un relais de sortie Tor.
* `remote_access_tool` : un appareil utilise pour la première fois un outil d’accès à distance (AnyDesk, TeamViewer et d’autres).
* `iot_initiates_admin` : une caméra, une imprimante ou un autre appareil IoT ouvre une session d’administration vers un autre appareil.
* `admin_into_critical` : un appareil qui ne l’avait jamais fait ouvre une session d’administration vers un appareil que vous avez classé à criticité élevée ou critique.
* `admin_spread` : un appareil ouvre en une journée des sessions d’administration vers de nombreux appareils.
* `new_admin_listener` : un appareil IoT ou de terrain commence à proposer une administration à distance.
* `daily_upload_new_owner` : un appareil qui n’est pas un serveur envoie 500 Mo ou plus en une journée à un fournisseur qu’il n’avait pas utilisé auparavant.
* `gateway_changed` : l’adresse matérielle de la passerelle par défaut a changé pour de bon. Jamais silencieuse. Sous le score minimal (une période d’apprentissage relancée), le changement est enregistré comme événement d’information, au plus un par nouvel appareil passerelle tous les 7 jours (4.7.0 : l’événement d’information a son propre intervalle, distinct de celui de l’alerte).
* `rogue_dhcpv6` : un nouvel appareil répond comme serveur DHCPv6 (nécessite `--ipv6`). Jamais silencieuse.
* `lifecycle_device_seen` : un appareil que vous avez marqué comme perdu, volé ou retiré est sur le réseau. Jamais silencieuse pour un appareil perdu ou volé.

Quelques-unes ont besoin de quelque chose en plus de la règle elle-même : la comptabilisation du trafic (`--flows`), le DNS passif, un port miroir ou
la comptabilisation est-ouest. La section de chaque règle précise lesquels, et la page Règles indique combien de règles ne peuvent pas se déclencher faute
d’analyse du trafic. La liste des outils d’accès à distance et des pools de minage est livrée avec DENIS et revue à chaque version ;
la liste des ports des outils d’accès à distance n’a pas été vérifiée dans la documentation des éditeurs.

## Les règles ajoutées dans la 4.4, en un coup d’œil

DENIS 4.4 ajoute douze détections. Chacune a sa propre section plus bas. **Sur une installation qui existait déjà, elles arrivent toutes
désactivées** : rien ne juge et rien n’est exécuté tant que vous ne les activez pas. Sur la page Règles, chacune porte la marque **Nouveau dans
4.4.0** parmi les autres règles de son groupe, et le filtre *Nouveau dans 4.4.0* avec sa bande les rassemble
([comment cela fonctionne](#nouvelles-règles-dune-version)). Une nouvelle installation reçoit activées celles qui sont **recommandées**. Le *bruit* indique
la fréquence à laquelle on s’attend à ce qu’une règle alerte sur un réseau calme et ordinaire. La part de son budget de temps qu’une règle utilise sur votre machine
est sa [charge de traitement](#charge-de-traitement).

| Règle | Ce qu’elle détecte | Recommandée ? | Besoins | Bruit | Jamais silencieuse |
|---|---|---|---|---|---|
| [`mac_flood`](#mac_flood--une-saturation-de-nouvelles-adresses-matérielles-rien-de-plus-nest-nécessaire) | plus de 200 nouvelles adresses matérielles sur une source de capture en une minute (une table d’adresses de commutateur est saturée) | oui | rien de plus | faible | **oui** |
| [`hostname_clone`](#hostname_clone--deux-appareils-revendiquent-le-même-nom-rien-de-plus-nest-nécessaire) | deux appareils avec des adresses matérielles de fabricant revendiquent le même nom en même temps | non | rien de plus | moyen | non |
| [`rogue_network_device`](#rogue_network_device--un-nouveau-commutateur-routeur-ou-point-daccès-rien-de-plus-nest-nécessaire--les-commutateurs-ajoutés-pour-snmp-montrent-le-port) | un commutateur, un routeur ou un point d’accès apparaît là où l’on attendait un appareil terminal | non | rien de plus ; les commutateurs interrogés montrent le port | moyen | non |
| [`dynamic_dns_first_use`](#dynamic_dns_first_use--un-nom-de-dns-dynamique-utilisé-pour-la-première-fois-nécessite-le-dns-passif) | un serveur, un NAS, un appareil industriel ou un poste de travail recherche pour la première fois un nom de DNS dynamique | non | DNS passif | moyen | non |
| [`new_domain_for_server`](#new_domain_for_server--un-appareil-peu-actif-recherche-un-nouveau-domaine-nécessite-le-dns-passif) | un appareil peu actif recherche un domaine que personne sur le site n’a recherché | non | DNS passif | moyen | non |
| [`upload_to_file_share`](#upload_to_file_share--un-gros-envoi-vers-un-service-de-partage-de-fichiers-nécessite---flows-et-le-dns-passif) | 50 Mo ou plus en une journée vers un service public de partage de fichiers | non | `--flows`, DNS passif | moyen | non |
| [`inbound_new_country`](#inbound_new_country--un-port-dadministration-atteint-depuis-un-nouveau-pays-nécessite---flows-sur-la-liaison-vers-internet) | un port d’administration ou de VPN atteint depuis un pays qui ne s’était jamais connecté | non | `--flows` sur la liaison Internet | moyen | non |
| [`slow_scan`](#slow_scan--un-balayage-lent-du-réseau-interne-nécessite-la-comptabilisation-est-ouest-ou-un-port-miroir) | un appareil atteint 50 autres ou plus en une journée, alors qu’il n’en atteignait jamais plus de 10 | non | comptabilisation est-ouest ou un port miroir | plus élevé sur les serveurs (ils sont exclus) | non |
| [`cleartext_admin_use`](#cleartext_admin_use--un-protocole-dadministration-non-chiffré-utilisé-nécessite-la-comptabilisation-est-ouest-ou-un-port-miroir) | Telnet, FTP, rlogin ou VNC non chiffré utilisé pour la première fois | non | comptabilisation est-ouest ou un port miroir | moyen (anciens équipements) | non |
| [`llmnr_nbns_responder`](#llmnr_nbns_responder--un-appareil-répond-à-des-requêtes-de-noms-pour-dautres-noms-nécessite---flows--ipv4-seulement--expérimental) | un appareil répond à des requêtes de noms pour cinq noms ou plus qui ne sont pas les siens (un outil de vol de mots de passe) | oui | `--flows` sur une liaison qui transporte les requêtes | faible | **oui** |
| [`ot_time_source_changed`](#ot_time_source_changed--un-appareil-industriel-prend-lheure-dune-nouvelle-source-nécessite-la-comptabilisation-est-ouest---flows-ou-le-décodeur-iec-104--expérimental) | un appareil industriel prend l’heure d’une nouvelle source | non | comptabilisation est-ouest, `--flows` ou le décodeur IEC 104 | faible à moyen | non |
| [`ot_register_range`](#ot_register_range--une-écriture-modbus-hors-des-registres-habituels-nécessite-les-décodeurs-industriels--expérimental) | une écriture Modbus vers des registres que le chemin n’a jamais écrits | non | les décodeurs industriels | moyen | non |

**Jamais silencieuse** signifie qu’aucune décision « C’est normal » ni aucun profil de discrétion ne masque les alertes de la règle et que la
protection contre la surcharge ne la met jamais en pause. Seules les deux règles dont la preuve n’a pas de cause courante figurent sur la liste : une table d’adresses
de commutateur saturée et un répondeur empoisonneur. Les dix autres sont celles qu’un site a des raisons ordinaires de voir (un petit commutateur de
bureau, une machine virtuelle clonée, un voyageur, un vieil appareil Telnet) ; vous pouvez donc dire à DENIS qu’elles sont normales pour un
appareil. `llmnr_nbns_responder`, `ot_time_source_changed` et `ot_register_range` sont **Expérimental**. Les données dont les trois
industrielles ont besoin sont indiquées dans le [guide OT](ot-guide.md#les-règles-44-et-les-données-dont-chacune-a-besoin).

## Les règles ajoutées dans la 4.5, en un coup d’œil

DENIS 4.5 ajoute trois détections pour les [listes de menaces](threat-lists.md) que vous ajoutez vous-même. Ce sont des règles distinctes, avec leur
propre interrupteur, poids et exceptions : `threat_list_match` et `dns_threat_domain` continuent de juger les listes livrées avec le
produit et le fichier indiqué avec `--threat-list`, exactement comme avant. **Sur une installation qui existait déjà, elles arrivent
désactivées** et portent la marque **Nouveau dans 4.5.0**, comme toute nouvelle règle ([comment cela fonctionne](#nouvelles-règles-dune-version)) ; aucune n’est
recommandée, parce que chacune a des causes ordinaires (un nom partagé avec un réseau de diffusion de contenu, une entrée qui est fausse pour vous), et
aucune ne fait quoi que ce soit tant que vous n’avez pas ajouté de liste.

| Règle | Ce qu’elle détecte | Besoins | Jamais silencieuse |
|---|---|---|---|
| [`threat_list_domain`](#threat_list_domain--un-nom-de-votre-liste-de-menaces-recherché-ou-contacté-nécessite-le-dns-passif-ou-la-capture-des-noms-de-serveur-et-une-liste-avec-des-noms) | un appareil recherche ou contacte un nom que contient l’une de vos listes (et ses sous-noms, quand l’entrée le précise) | DNS passif ou capture des noms | **oui** |
| [`threat_list_url`](#threat_list_url--une-adresse-web-de-votre-liste-de-menaces-demandée-en-http-non-chiffré) | un appareil demande, en HTTP non chiffré, une adresse web (hôte et chemin) que contient l’une de vos listes | capture des requêtes HTTP non chiffrées | **oui** |
| [`threat_list_address`](#threat_list_address--une-adresse-de-votre-liste-de-menaces-contactée-nécessite---flows-et-une-liste-avec-des-adresses) | un appareil contacte une adresse ou un réseau que contient l’une de vos listes | `--flows` | **oui** |

**Ce qu’un capteur peut et ne peut pas voir** décide de ce que chacune peut trouver. DENIS voit le nom dans une réponse DNS *non chiffrée* ; DNS over HTTPS
et DNS over TLS le cachent, de même qu’un résolveur que l’appareil utilise sur une liaison que DENIS ne capture pas. Il voit le nom de serveur TLS
ainsi que l’hôte et le chemin d’une requête HTTP non chiffrée là où la capture de ces noms est activée (elle est désactivée
par défaut). **Il ne peut pas voir le chemin d’une requête HTTPS** : une entrée de liste avec un chemin ne correspond qu’au HTTP non chiffré, une entrée
`https` ne correspond à rien (la liste indique combien elle en contient), et pour HTTPS seul l’hôte peut correspondre, ce qui relève d’une règle sur les noms.
Encrypted Client Hello et QUIC cachent aussi le nom de serveur. Une correspondance indique qu’un appareil a demandé le nom ou l’adresse, jamais que
ce qu’il a reçu était malveillant.

## Les règles ajoutées dans la 4.8, en un coup d’œil

DENIS 4.8 ajoute huit détections : trois lisent le **protocole reconnu par le contenu** (voir
[Reconnaissance des protocoles par le contenu](deployment.md#reconnaissance-des-protocoles-par-le-contenu)), deux lisent ce qu’un émetteur syslog rapporte et trois
regardent l’usage des services d’IA. Chacune des trois premières ne juge qu’un flux dont le protocole a été
déterminé à partir des premiers paquets ; un flux sans décision (une connexion que DENIS n’a pas vue commencer, un tunnel dans du TLS,
la reconnaissance désactivée ou en pause) n’est jamais jugé, et aucune d’elles ne lit un port pour deviner un protocole. **Sur une installation
qui existait déjà, elles arrivent désactivées** et portent la marque **Nouveau dans 4.8.0** ([comment cela fonctionne](#nouvelles-règles-dune-version)) ;
aucune n’est recommandée, parce que chacune a des causes ordinaires. Les trois premières nécessitent `--flows` sur la liaison vers Internet : la reconnaissance
travaille sur le trafic entre un appareil et Internet, et **les flux entre deux appareils locaux ne sont pas jugés dans cette version**.

| Règle | Ce qu’elle détecte | Besoins | Jamais silencieuse |
|---|---|---|---|
| [`protocol_on_unusual_port`](#protocol_on_unusual_port--un-service-connu-sur-un-port-inhabituel-nécessite---flows) | SSH, RDP, SMB, Telnet, FTP, MSSQL, Kerberos, LDAP ou NFS reconnu sur un port qui n’est pas son port habituel, la première fois par appareil et par protocole | `--flows` | non |
| [`cleartext_protocol_in_use`](#cleartext_protocol_in_use--un-protocole-non-chiffré-utilisé-nécessite---flows) | Telnet, FTP, POP3, IMAP ou SMTP reconnu, en un seul constat par appareil avec un compte et les heures de la première et de la dernière fois | `--flows` | non |
| [`risky_protocol_to_internet`](#risky_protocol_to_internet--un-protocole-à-risque-avec-internet-nécessite---flows) | SMB, NFS, MSSQL, Kerberos, LDAP, RDP, SSH, Telnet ou SNMP avec une adresse sur Internet (NTP aussi pour un appareil industriel), la première fois par appareil et par protocole | `--flows` | non |
| [`syslog_login_failures`](#syslog_login_failures--échecs-de-connexion-signalés-par-syslog-nécessite-lentrée-syslog--expérimental) | 10 échecs de connexion ou plus qu’un émetteur syslog de la liste a signalés pour un appareil en 5 minutes | l’entrée syslog | non |
| [`syslog_config_change`](#syslog_config_change--un-changement-de-configuration-signalé-par-syslog-nécessite-lentrée-syslog--expérimental) | un changement de configuration qu’un émetteur syslog de la liste a signalé pour un appareil | l’entrée syslog | non |
| [`ai_service_first_use`](#ai_service_first_use--un-service-dia-utilisé-pour-la-première-fois-nécessite-le-dns-passif-ou-la-capture-des-noms-de-serveur) | un appareil utilise un service d’IA de la [liste des services d’IA](ai-visibility.md), jugé par votre politique pour chaque service | DNS passif ou la capture des noms de serveur | non |
| [`upload_to_ai_service`](#upload_to_ai_service--un-gros-envoi-vers-un-service-dia-nécessite---flows-et-le-dns-passif) | 20 Mo ou plus en une journée d’un appareil vers un service d’IA (200 Mo pour un service marqué Autorisé) | `--flows`, DNS passif | non |
| [`ai_service_from_unusual_device`](#ai_service_from_unusual_device--un-service-dia-utilisé-par-un-serveur-ou-un-appareil-industriel-nécessite-le-dns-passif-ou-la-capture-des-noms-de-serveur) | un serveur, un NAS, un hyperviseur, un système de stockage, une caméra, une imprimante, un appareil industriel ou un appareil de niveau Purdue 3 ou inférieur utilise un service d’IA | DNS passif ou la capture des noms de serveur | pour les appareils industriels |
| [`quiet_target_touched`](#quiet_target_touched--une-demande-vers-une-cible-silencieuse-expérimental) | une demande pour une adresse, ou une connexion à un port, que vous avez nommés parce que rien ne devrait les utiliser | cibles silencieuses activées ; pour les ports, la comptabilisation est-ouest | non |
| [`bittorrent_use`](#bittorrent_use--bittorrent-est-utilisé-sur-le-réseau-nécessite---flows) | un appareil échange du trafic BitTorrent avec Internet, reconnu par le contenu ; désactivée jusqu’à ce que vous l’activiez | `--flows` | non |

**Ce que l’enregistrement de flux ne peut pas dire.** Il contient les deux extrémités, le port du service, les octets dans chaque sens et le protocole, pas lequel des côtés
a ouvert la connexion. Les alertes disent donc « entre l’appareil et » et donnent les octets dans chaque sens ; elles ne disent jamais « ouverte
par ». **Les scores et les retenues sont volontairement bas** (rien au-dessus de moyen, rien de critique) : chaque règle est une question à poser, pas la preuve
d’une attaque.

## Règles réseau

### `new_device` : un appareil s’est connecté
Se déclenche quand un actif apparaît pour la première fois **après** la période d’apprentissage (environ 60 secondes plus tard, une fois que la prise d’empreinte a eu
le temps de faire son travail). Score 50, +15 si le type n’est pas identifié, +10 si le fabricant est inconnu, −15 pour une adresse MAC privée
(aléatoire), **+20 quand il rejoint une cellule industrielle** : un sous-réseau (IPv4 /24 ou IPv6 /64, adresses lien-local
exclues) où, sans compter le nouveau venu, au moins deux appareils sont industriels et représentent au moins la moitié des
appareils du sous-réseau, ou bien où vous avez placé un appareil au niveau Purdue 2 ou inférieur. Un ordinateur portable branché dans une cellule de commande est la
première étape de la plupart des incidents en usine ; un réseau de bureau ou domestique à plat avec un seul automate ou onduleur solaire n’est pas une cellule
et n’obtient pas de points en plus. Les sous-réseaux sont lus dans le registre au plus une fois par minute. Les appareils que vous avez enregistrés à
la main ne la déclenchent jamais.
*Faux positif typique :* le téléphone d’un visiteur. Réglage : baissez le poids, ou utilisez un VLAN invité.

### `new_destination` : premier contact avec une adresse *(nécessite `--flows`)*
Un appareil observé depuis assez longtemps contacte une IP qu’il n’a jamais utilisée. Score 35, +15 si aucun autre appareil
n’utilise cette adresse, −10 si elle est dans le même /24 qu’une adresse que l’appareil utilise déjà (voisins de CDN), +15 pour un port
inhabituel, +10/+20 pour ≥1 Mo/≥50 Mo envoyés dans la première fenêtre, −10/−20 pour les appareils qui parlent déjà à
≥100/≥500 hôtes (les ordinateurs portables et les téléphones le font naturellement), **+20 pour un poste d’ingénierie** (4.3) : un appareil qui
a envoyé une commande de contrôle industrielle (arrêt/démarrage, téléchargement de programme) au cours des 30 derniers jours, car les contacts d’un poste
d’ingénierie avec l’extérieur comptent le plus. Le même +20 s’applique à `new_destination_v6` et à `new_port`. La
liste de ces postes est reconstruite après un redémarrage à partir des conversations industrielles enregistrées. Une alerte par appareil et par
fenêtre.
*Idéal pour :* NAS, caméras, imprimantes, serveurs. *Bruyante pour :* ordinateurs portables et téléphones ; donnez-leur un poids plus faible.

*Suppression des rotations :* trois nouvelles destinations sur le même port en moins d’une heure font passer ce port en
« rotation » pour cet appareil (une extrémité de CDN qui distribue une nouvelle adresse par session, et non plusieurs services réellement
distincts), et les contacts suivants sur ce port deviennent silencieux. La suppression n’absorbe toutefois que les contacts à faible signal :
une nouvelle destination sur un port en rotation alerte quand même lorsque personne d’autre sur le réseau ne l’a contactée
*et* qu’au moins 1 Mo a été envoyé, ou que le port est l’un des ports d’administration à distance, de partage de fichiers ou de base de données
que `new_port` signale aussi (22, 23, 25, 445, 3389, …) ; ceux-là ne passent jamais automatiquement en rotation, car une
salve de nouvelles destinations y est le signal lui-même (propagation de vers SSH/SMB/RDP, diffusion de spam), pas du bruit.
Un port passé en rotation n’expire pas. DENIS en garde au plus 128 par appareil et
par famille d’adresses ; au-delà, ceux que l’appareil utilise le moins sont oubliés et alertent à nouveau.

### `new_port` : un port de service jamais utilisé auparavant *(nécessite `--flows`)*
Affichée comme **Nouveau port de service utilisé**. Un appareil avec un ensemble de ports établi utilise un **nouveau port de service TCP ou UDP**
(inférieur à 32768, autre que 53/80/123/443) vers une destination connue (« Première fois que cet appareil utilise le port UDP 137
vers … »). Il s’agit d’une communication observée, pas de la preuve qu’un service est ouvert. Score 40, +15 pour
les ports d’administration à distance, de partage de fichiers ou de base de données (22, 23, 445, 3389, 3306, … ; en UDP seulement quand les premiers paquets sont
le protocole propre au port, comme SNMP sur 161, depuis la 4.10.0 : le flux média d’une caméra peut utiliser n’importe quel numéro), +10 pour ≥1 Mo ; un port UDP qui a reçu une
réponse le dit dans les raisons. DENIS mémorise jusqu’à 1 024 ports par appareil ; au-delà (un appareil qui scanne des ports, par exemple), les
moins utilisés sont oubliés ; en réutiliser un compte donc comme nouveau et peut alerter à nouveau ; les ports d’usage régulier restent connus.
Les protocoles sans ports (ICMP, ICMPv6, GRE, ESP, …) ne sont jamais jugés ici : un premier ping
vers une nouvelle adresse relève de `new_destination`.

*Propriétaires, pas adresses (ce que DENIS garde discret) :* l’unité de nouveauté pour `new_destination` et `new_port` est le
**propriétaire** de l’adresse distante : son opérateur réseau (ASN) quand la base ASN est installée, sinon le
nom de domaine depuis lequel l’appareil l’a résolue, sinon le /24. Les grands opérateurs cloud et d’hébergement sont restreints au
/16, parce que « cet appareil parle déjà à un cloud » ne doit pas excuser toutes les adresses qui s’y trouvent. Une nouvelle adresse d’un
propriétaire que l’appareil a utilisé pendant au moins six heures (ou pendant sa période d’apprentissage) au cours des 30 derniers jours **n’est pas
une nouveauté** ; il en va de même d’un port UDP élevé et aléatoire (1024 et plus, qui n’est pas un port de service connu : le trafic pair-à-pair et de relais
en choisit un nouveau par session) vers une destination que l’appareil connaît déjà. DENIS ne les supprime pas : ils sont
enregistrés comme événements `info` avec un code de raison (`known_owner`, `p2p_udp`, `learning_digest`, `off_scope_private`),
comptés et montrés sous « Afficher les discrètes ». Un propriétaire que l’appareil n’a jamais utilisé émet toujours une alerte par appareil et par
jour ; les adresses suivantes de ce propriétaire ce jour-là sont silencieuses. Le budget de renouvellement de `new_port` (3) est désormais par propriétaire, et non par
adresse. Rien dans ces catégories jamais silencieuses n’est jamais tu : correspondances avec une liste de menaces, DHCP/RA pirates, changements
d’options DHCP et épuisement, changements de résolveur, dispersion sortante, balayages ARP, commandes industrielles de contrôle et d’écriture,
violations de segmentation, arrivées sur un port surveillé, changements d’empreinte, conflits ARP/NDP de passerelle, saturation de nouvelles
adresses matérielles (`mac_flood`), appareil répondant à des requêtes de noms pour d’autres noms (`llmnr_nbns_responder`) et nouvel appareil
(sauf le retour reconnu d’une adresse MAC privée). Un flux qui utilise un port d’administration à distance ou de base de données, atteint la
liste de menaces, ou envoie ≥10 Mo dans sa première fenêtre vers un propriétaire que l’appareil n’a jamais utilisé reste émis quel que soit le
propriétaire. Un seul interrupteur désactive tout cela : « Alertes courantes discrètes » (réglage `noise`, `enabled`, activé par défaut).

*Profils de discrétion :* chaque appareil a un profil qui indique quel bruit courant son rôle produit, suggéré à partir de son
type et modifiable pour chaque appareil : **Appareil IoT connecté au cloud** (caméras, téléviseurs, enceintes, gadgets : un nouveau contact peu noté,
MQTT/CoAP et les volumes sous 25 Mo sont enregistrés discrètement), **appareil personnel** (téléphones, tablettes, objets connectés portés, et un
ordinateur portable ou de bureau avec une MAC privée : les contacts notés sous 50, les heures inhabituelles, l’absence et les volumes sous
50 Mo sont enregistrés discrètement), **infrastructure** (routeurs, NAS, serveurs, imprimantes : rien de plus n’est tu, un NAS
qui atteint un nouveau fournisseur est une nouveauté), **industriel** (ne met jamais une règle industrielle en sourdine) et **standard**. Un profil ne fait
que déplacer des événements vers le flux silencieux, enregistré et compté : les catégories jamais silencieuses et les portes de sortie n’en dépendent
pas. Un nouveau venu à MAC privée dont le nom d’hôte correspond à un appareil à MAC privée vu au cours des 30 derniers jours obtient un score de 25
comme « probablement <name> avec une nouvelle adresse privée », et est silencieux pour un appareil personnel ; un nouveau venu à MAC de fabricant
n’est jamais traité ainsi.

*Depuis la 4.10.1*, cela ne vaut que si l’ancien appareil était parti avant l’arrivée du nouveau. Tant qu’il est encore sur le réseau, le
nouveau est un nouvel appareil ordinaire : un nom d’hôte se copie facilement.

### `volume_anomaly` : volume sortant inhabituel *(nécessite `--flows`)*
Les octets envoyés vers l’extérieur dans une fenêtre de 5 minutes dépassent la moyenne de l’appareil d’au moins 3 écarts types (l’écart
a un plancher afin que les appareils très réguliers n’alertent pas pour des changements insignifiants ; les tranches de moins de 5 Mo sont ignorées).
Score 40 + 10 par écart supplémentaire. Un incident n’est pas appris comme la nouvelle normalité. Une alerte par appareil et par heure.
Une alerte qui n’a pas pu être enregistrée est émise à nouveau au passage suivant (jusqu’à trois fois).

*Mémoire et planchers :* la moyenne ne se souvient que d’un jour environ ; après un jour calme, un envoi ordinaire paraissait donc
énorme. DENIS conserve donc aussi le **pic par jour propre à l’appareil pendant 14 jours** : une fois qu’il connaît trois jours, un transfert
allant jusqu’à 1,5 fois ce pic est enregistré discrètement (`within_peak`, « dans le pic sur 14 jours propre à cet appareil (119 Mo) »)
au lieu d’être émis. Un appareil qui ne déplace presque rien (moins de 24 tranches de 100 ko le dernier jour, et une moyenne
sous 1 Mo) n’a aucune référence à laquelle comparer : seule la taille compte, 40 au plancher et +10 à chaque doublement. Le
plancher est de 5 Mo, 25 Mo pour un appareil IoT connecté au cloud vers un fournisseur qu’il utilise (5 Mo vers un qu’il n’a jamais utilisé) et 50 Mo
pour un appareil personnel ; les transferts plus petits qui auraient alerté sont enregistrés discrètement (`profile_floor`). Jamais
silencieux : la plupart des octets partant vers un fournisseur que l’appareil n’a jamais utilisé (+15), et 200 Mo ou plus dans une tranche depuis un
appareil qui n’est pas un serveur ni un NAS.

*Un transfert signalé n’est pas encore habituel (4.10.1) :* le pic d’un jour compte à partir de midi le lendemain. D’ici là, le même volume
est signalé à nouveau, au plus une fois par heure.

### `unusual_hours` : actif quand il ne l’est jamais *(nécessite `--flows`)*
Après une semaine d’historique, une activité (≥ 50 ko) à une heure de la journée où l’appareil était actif **moins de 3** de ses
derniers jours actifs. Heure locale. Score 40 (deux jours), 50 (un) ou 60 (aucun). Délai de répétition de six heures. Une alerte qui n’a pas pu être
enregistrée est émise à nouveau au passage suivant (jusqu’à trois fois).

*Des jours, pas des quantités (4.10.0) :* jusque-là, l’heure devait contenir 2 % de l’activité de l’appareil, de sorte qu’un boîtier TV ou un babyphone
avec un usage faible mais régulier à une heure donnée alertait sans cesse. DENIS compte maintenant les jours où l’appareil était actif à
cette heure, parmi ses derniers jours actifs (au plus 31 ; un jour sans activité ne compte pas, si bien que des vacances n’effacent rien). À partir
du troisième jour, l’heure est habituelle, et elle redevient inhabituelle quand ces jours remontent à plus de 31 jours actifs. Le réglage
relève ce seuil de trois jours pour un appareil ayant un long historique : à 20 %, l’heure est habituelle à partir de 7 jours sur 31. *Limite :* quelque chose qui
s’exécute à la même heure étrange pendant trois jours n’est pas signalé le quatrième.

*Après la mise à niveau vers la 4.10.0 :* l’historique enregistré contient des quantités, pas des jours. Une heure qui était habituelle avant le reste, et toute autre
heure compte le plus petit nombre de jours d’où peut provenir son activité. La mise à niveau n’émet donc aucune alerte que l’ancienne règle n’aurait pas
émise, et ce qui a été repris est remplacé par des jours réels en 31 jours actifs.

### `arp_conflict` / `arp_mismatch` : usurpation d’adresse
Deux appareils revendiquent la même adresse IP à moins de 5 minutes l’un de l’autre, ou un message ARP a une adresse d’expéditeur
incohérente. Score 70 (incohérence 45), +25 si l’adresse contestée est la **passerelle par défaut**, +15 si le prétendant
prend ≥3 adresses en 10 minutes. Non soumise à l’apprentissage. Au plus 5 alertes par prétendant toutes les 10 minutes.
*À investiguer :* l’adresse MAC du prétendant, le port de commutateur où il se trouve, si un serveur DHCP distribue des doublons.

*L’adresse propre de l’hôte de capture (4.8.0) :* quand les deux adresses matérielles répondent pour une IP et que l’une d’elles est celle de l’hôte
de capture, les éléments ajoutent la question « deux adresses matérielles d’une même machine ? » (une deuxième interface réseau de cet hôte qui
répond pour la même adresse). C’est seulement un indice : l’alerte n’est pas supprimée et le score est le même.

*La propre adresse de DENIS (4.10.1) :* une revendication de l’adresse que DENIS utilise lui-même est lue comme toute autre, de même qu’une
revendication ou une annonce de routeur IPv6 qui porte la propre adresse matérielle de cette machine comme source Ethernet mais en nomme une autre.
L’adresse de DENIS reste à cette machine quel que soit le temps depuis lequel elle n’a pas été entendue, un autre appareil qui la revendique est donc toujours un conflit.
Une autre interface réseau de la même machine qui répond pour elle ne déclenche rien. DENIS lit l’adresse de la machine à son démarrage : après un changement de son adresse DHCP,
un appareil qui a reçu l’ancienne n’est pas un conflit.

*Interfaces sœurs :* un routeur ou un point d’accès répond souvent pour la même IP depuis plusieurs radios ou
interfaces dont les adresses matérielles ne diffèrent que par le dernier octet (constaté sur du matériel maillé ASUS). Une telle paire obtient 50 points de
moins, elle est donc seulement journalisée. Un conflit sur l’adresse de la passerelle ne bénéficie pas de cette remise, pour IPv4 (depuis la 4.10.1) comme pour IPv6, pas plus qu’un conflit sur l’adresse d’un serveur, d’un NAS, d’un appareil industriel ou d’un appareil que vous avez classé élevé ou critique (depuis la 4.10.1). (Un faussaire qui choisit une adresse
sœur de tout autre appareil est donc seulement journalisé.)

*Même appareil et paires connues :* quand les deux prétendants partagent un nom d’hôte ou le nom de votre registre, les deux adresses
appartiennent à un seul appareil (une deuxième interface réseau, ou une nouvelle adresse privée) : −40, et l’événement est gardé silencieux
(`same_device`). Un nom que vous avez donné dans le registre compte toujours. Un nom d’hôte, que l’appareil annonce lui-même, ne
compte que si le prétendant est connu depuis plus longtemps que la durée d’apprentissage, et jamais pour l’adresse d’un serveur, d’un NAS,
d’un appareil industriel ou d’un appareil que vous avez classé élevé ou critique (depuis la 4.10.1) : un serveur à deux interfaces sur un
même réseau émet donc des alertes jusqu’à ce que la paire soit connue ; donnez aux deux le même nom dans le registre pour la rendre
silencieuse aussitôt. Une paire (prétendant, détenteur, adresse) que vous avez acquittée comme comportement attendu ou faux positif,
ou qui s’est reproduite au moins trois fois sur un jour alors que les deux appareils restaient en service (typique d’un hôte à deux
interfaces sur un même réseau), est désormais silencieuse (`known_pair`) ; la première occurrence est toujours émise.
Un administrateur voit ces paires dans les détails de la règle sous *Paires d'appareils silencieuses* et peut en
**Oublier** une (4.10.1) : le conflit suivant est jugé à neuf, quoi qu’il ait été acquitté auparavant. Une paire
appartient au site où elle a été vue (4.11.0) ; une paire gardée par une version antérieure ne compte que pour le
réseau propre à ce serveur, elle est donc signalée une fois de plus sur un site distant. Un appareil
utilisant une MAC privée (administrée localement) qui reprend une adresse une fois est un passage de relais, pas un conflit ; il
n’en devient un que si le détenteur précédent revendique aussitôt l’adresse de nouveau. La passerelle, et un prétendant qui
prend trois adresses ou plus, ne sont jamais tus.

*Trafic routé et passages de relais falsifiés (4.0.3) :* un routeur, un pare-feu ou un commutateur de couche 3 transporte les paquets d’autres hôtes, de sorte que
son adresse Ethernet est vue à côté de nombreuses adresses IP qui ne sont pas les siennes. Un appareil qui est la passerelle, a envoyé une
annonce de routeur (Router Advertisement), est de type routeur ou pare-feu, ou a été vu sur trois réseaux /24 ou plus, n’est pas tenu pour responsable
des adresses des hôtes situés derrière lui (ses propres adresses connues comptent toujours) ; deux routeurs transportant le même hôte
distant ne créent donc plus de conflit. Seules les observations déduites sont excusées ainsi : une revendication ARP, DHCP, mDNS ou LLDP, que
doit faire un empoisonneur, est jugée comme avant. La passerelle établie conserve aussi son adresse pendant une heure après avoir
été vue pour la dernière fois, de sorte qu’un usurpateur ARP qui attend la fin de la fenêtre de cinq minutes ne peut plus prendre l’adresse et faire du vrai
routeur le prétendant mis en cause. Un bail DHCP pour une adresse dont le détenteur y a été vu dans la dernière minute émet
`arp_conflict` et laisse l’adresse au détenteur ; un accusé DHCP falsifié ne peut donc pas déplacer en silence l’adresse d’un appareil
occupé. Les adresses de gestion des commutateurs annoncées par LLDP ne sont pas revendiquées par l’adresse source propre à chaque port.

*IPv6 (à activer, `--ipv6`) :* deux appareils revendiquant la même adresse IPv6 émettent exactement la même alerte `arp_conflict` (mêmes
poids, délai de répétition, exceptions et traitement de la passerelle ; les détails de l’alerte disent `family: ipv6`). IPv6 est par conception plus
discret, parce que la détection d’adresses en double de SLAAC empêche déjà la plupart des collisions ; seule une contestation
claire est donc signalée : une annonce de voisin (Neighbor Advertisement) exclusive (drapeau Override positionné ; les annonces anycast et de proxy ne sont
jamais une revendication) pour une adresse qu’un autre appareil venait d’utiliser, et seulement quand les deux appareils se l’échangent dans les
5 minutes. Un seul passage de relais n’est pas un conflit ; un appareil à adresse de confidentialité qui a changé d’adresse matérielle
et ne revient jamais reste donc silencieux. Un concurrent pour l’adresse du **routeur IPv6** (un appareil qui envoie des annonces
de routeur avec une durée de vie non nulle ; retenue pendant une heure, comme la passerelle IPv4) est signalé aussitôt, avec le bonus
de passerelle de +25, et ne reprend jamais l’adresse. Un routeur répondant pour un hôte (proxy ND) et la même adresse
`fe80::1` réutilisée sur plusieurs VLAN d’un trunk miroité ne sont pas des conflits. Une adresse construite à partir d’une adresse
matérielle (EUI-64) obtient 20 points de moins pour l’appareil dont elle est issue et 10 de plus contre tout autre prétendant.

*Éléments (4.4.2) :* l’alerte nomme ce qu’elle a vu. La boîte de dialogue de l’alerte montre une ligne sous « Éléments » (avant la 4.6.0 sous « Pourquoi ce score »), par exemple
« Seen as: an ARP reply on enx020000000001, VLAN 150 », et le `raw_details.evidence` de l’alerte contient les mêmes faits :

```json
"evidence": {
  "via": "arp_reply",
  "interface": "enx020000000001",
  "vlan": 150,
  "ethernet_source": "aa:bb:cc:00:00:01",
  "agent": "site-b",
  "holder": { "via": "arp_request", "interface": "eth0", "vlan": 150, "ethernet_source": "aa:bb:cc:00:00:02" }
}
```

`via` est le type d’observation qui a fait la revendication : `arp_reply`, `arp_request` (les champs d’expéditeur d’une requête revendiquent
tout comme ceux d’une réponse), `arp_announce` (ARP gratuit), `dhcp_ack` (l’accusé d’un serveur), `dhcp_renew` (un client
portant l’adresse qu’il détient), `mdns`, `ssdp`, `neighbor_advert`, `neighbor_echo`, et les revendications déduites
`tcp_source`, `icmp_source` et `flow` (l’IP source d’un paquet ou d’un flux ; preuve faible). `interface` est l’interface de
capture (la principale ou une interface miroir) sur laquelle la trame a été vue ; `vlan` n’est présent que si la capture a vu une étiquette ;
`ethernet_source` est la source Ethernet de la trame (pour un accusé DHCP, c’est celle du serveur, pas celle du client) ;
`agent` est l’agent qui l’a signalé (renseigné par le maître). `holder` contient les mêmes faits pour la dernière revendication par le détenteur de
cette adresse telle que le collecteur la mémorise (`arp_conflict` IPv4 seulement ; un détenteur dont la revendication n’a pas été mémorisée, par
exemple après un redémarrage, n’a simplement pas de `holder` ; pour `ndp_conflict` en IPv6, seul le côté du prétendant est enregistré). Chaque
clé est facultative et une alerte enregistrée avant la 4.4.2 n’a pas d’objet `evidence` ; il ne contient jamais de charge utile, et le
nom d’interface et l’identifiant d’agent sont coupés à 64 caractères. `arp_mismatch` et `ndp_mismatch` portent le même objet. Les scores
et les autres textes sont inchangés.

*Un nom n’est pas toujours une preuve (4.10.1) :* un appareil annonce lui-même son nom d’hôte. Un nom d’hôte commun ne compte donc que si le
prétendant est connu depuis plus longtemps que la période d’apprentissage, et jamais pour l’adresse d’un serveur ou d’un NAS, d’un appareil
industriel ou d’un appareil que vous avez classé élevé ou critique. Le même nom de registre sur les deux, donné par une personne, compte
toujours. Le score réduit des interfaces sœurs ne s’applique pas non plus à ces adresses.

### `lan_scan` : balayage interne du réseau *(nécessite l’analyse du trafic sur un port miroir)*
Un appareil **déjà connu** touche soudain de nombreux hôtes locaux différents, ou de nombreux ports différents sur un même hôte
local, dans une courte fenêtre glissante : la signature d’un appareil compromis qui balaie le LAN, que `new_device_burst`
(beaucoup de *nouveaux* appareils à la fois) ne couvre pas. Elle repose sur l’étendue, et non sur l’état des connexions, comme le reste du moteur
de règles : par défaut 8 adresses locales distinctes, ou 8 ports distincts sur une même adresse locale, en 2 minutes. Score 55,
+3 par adresse ou port au-delà du seuil. Une alerte par appareil et par heure (réglable), puis la fenêtre repart
à zéro. Comme elle juge le trafic d’appareil à appareil, elle ne voit que ce qui traverse un port miroir/SPAN ; sur un port
ordinaire, elle ne voit que le trafic vers et depuis le collecteur lui-même. Avec les flux IPv6 activés (`--ipv6`), les adresses IPv6
locales uniques (`fc00::/7`) comptent aussi comme des hôtes locaux, jugées avec les mêmes seuils dans la même fenêtre : un balayage réparti
sur les deux familles d’adresses reste un seul balayage. Dès que le nombre d’adresses ressemble à un balayage, les adresses sont
d’abord regroupées en appareils (les adresses IPv4, lien-local, locales uniques et globales d’un appareil forment un seul hôte), de sorte
qu’un appareil à double pile parlant à ses voisins n’est pas compté plusieurs fois ; les détails de l’alerte listent les `addresses`.
Seules les adresses réellement locales comptent pour ces seuils : les réseaux que le site surveille (le
/24 de l’appareil lui-même quand aucun n’est connu) et chaque adresse que le registre connaît comme un appareil du site. Les autres adresses
privées, y compris le NAT de niveau opérateur (`100.64.0.0/10`, par exemple le `100.100.100.100` d’un VPN maillé) et les adresses LAN
qu’expose un partenaire pair-à-pair, sont jugées dans une fenêtre séparée avec des seuils **doublés** ; un
véritable balayage d’un réseau routé se déclenche donc toujours, et pas le réseau d’un inconnu (l’alerte le précise). Sur un même hôte, l’ensemble
de partage de fichiers Windows (ports 135, 137, 138, 139, 445) compte comme un seul port, et les ports UDP à partir de 1024 ne comptent
que s’il y en a au moins 20. Les ports TCP de la plage dynamique (49152-65535) comptent comme **un seul** port quand ils constituent
la majorité des ports comptés sur cet hôte (4.6.0) : les enregistrements de trafic de DENIS gardent le plus bas des deux ports d’une connexion et
pas quel côté l’a ouverte, de sorte qu’une salve de connexions courtes vers un appareil qui sert sur un port dynamique montre les ports
source du client, presque consécutifs. Un balayage de ports de service compte toujours chaque port, même avec des ports
dynamiques mêlés ; un balayage qui ne touche que la plage dynamique n’est pas signalé comme un scan de ports (meilleure estimation : rare, un
scanner essaie d’abord les ports de service). Le balayage d’hôtes (beaucoup d’adresses) est inchangé. Les deux seuils ne peuvent pas être réglés sous 5 ; une valeur
enregistrée plus basse est relevée à 5 une fois, avec une entrée d’audit et une note dans Santé.
Une connexion dont les premiers paquets montrent que c’est l’autre côté qui l’a ouverte ne compte pas (4.10.1) : un serveur que de nombreux
clients atteignent n’est pas un scanner. Quand l’enregistrement ne dit pas qui l’a ouverte, elle compte comme avant. Une connexion dont seule
la réponse de l’appareil (SYN+ACK) a été vue compte aussi : une capture qui ne voit qu’un sens (un port miroir de ce que le
commutateur envoie à l’appareil, ou de lui) peut donc compter les réponses d’un serveur très sollicité à ses clients. Mettez les deux sens en miroir.
*Faux positif typique :* un scanner de vulnérabilités ou un serveur de supervision qui balaie légitimement le LAN ; ajoutez-le
comme exception.

### `lan_sweep` : balayage ARP interne
Un émetteur demande au moins 20 adresses locales distinctes par ARP en deux minutes : la signature de `nmap -sn`,
`arp-scan`, Metasploit ou d’un ver qui cartographie le sous-réseau avant de se propager. Contrairement à `lan_scan`, elle n’a besoin d’aucun port
miroir : les requêtes ARP sont diffusées, elles sont donc visibles depuis n’importe quel port de commutateur. Score 70, +1 par adresse au-delà du
seuil (plafonné à +20). La passerelle est purement exemptée (elle refait régulièrement des ARP sur toute sa table de clients) ; un
outil de découverte (Fing, la fonction « carte réseau » d’un routeur, Home Assistant, un contrôleur UniFi) vu en train de balayer
pendant la période d’apprentissage est mémorisé et n’est plus jamais jugé. Un balayage terminé en quelques secondes est vu lui aussi :
la capture transmet chaque adresse distincte qu’un émetteur demande (jusqu’à 128 par émetteur toutes les 5 secondes depuis la 4.10.0 ; un
capteur distant plus ancien en transmet 32, un balayage terminé en 5 secondes y compte donc pour 32 adresses au plus).
L’alerte est émise à la première adresse dépassant la limite ; le nombre qu’elle contient est donc la limite, pas la taille du balayage.

*Points d’accès (4.10.0) :* un point d’accès demande ses clients comme le fait un routeur. Un appareil dont une **personne a réglé le type** sur
*point d’accès* ou *nœud maillé* dans le registre n’est signalé qu’à partir de **100** adresses différentes en deux minutes. Seul le
type que vous réglez compte : le type que DENIS devine repose sur ce qu’un appareil dit de lui-même (un nom, mDNS, LLDP), que n’importe qui peut
imiter ; un point d’accès deviné est donc jugé comme tout autre appareil. Un balayage d’un /24 entier est toujours signalé pour un point
d’accès. *Limite :* quelqu’un qui reprend l’adresse matérielle d’un point d’accès nommé obtient sa limite plus élevée.

*Balayages habituels (4.10.0) :* un appareil dont le balayage a été signalé pendant **quatre jours** (espacés d’au moins 20 heures, sans trou de plus de 14
jours) n’est ensuite signalé qu’à partir d’une fois et demie sa taille habituelle. La taille habituelle est la plus petite des quatre dernières
signalées, mesurée jusqu’à la fin du balayage. La limite n’est jamais au-dessus de **64** adresses ; un balayage d’un /24 entier, ou de
64 adresses ou plus, est donc signalé à chaque fois, quelle que soit sa fréquence antérieure. Un scanner ne peut pas entraîner la règle discrètement : seules les alertes qui
ont réellement été émises comptent (pas celles qu’une exception a écartées, qui sont restées sous le score minimal ou n’ont pas pu être enregistrées),
plusieurs le même jour comptent pour une, et un balayage resté silencieux ne relève jamais la limite. Après 14 jours sans balayage,
l’appareil recommence à zéro. Ce qui est mémorisé (au plus 1 000 appareils, celui qui a balayé il y a le plus longtemps part en premier) est enregistré et
survit à un redémarrage ; *Oublier toutes les données de référence apprises* l’efface. Un balayage qui n’a pas été signalé figure dans *Pourquoi elle n’a pas
émis* comme *habituel pour cet appareil* ou *type d’appareil exclu*. *Limite :* un scanner qui reste petit et accepte d’être signalé
pendant quatre jours est ensuite silencieux, sous sa limite. Les nombres 100, 4 et 64 sont une meilleure estimation, non mesurée sur de nombreux réseaux.

*Après un redémarrage (4.8.0) :* un point d’accès, un téléphone ou tout appareil qui redémarre interroge ses voisins juste après son
démarrage. Quand l’appareil avait été entendu par ce DENIS, est resté silencieux au moins 90 secondes et est de nouveau entendu, ses requêtes
ARP des 5 minutes suivantes sont marquées comme « après son propre retour », et pendant ce temps seule une salve d’au moins 40
adresses différentes (deux fois les 20 habituelles) émet l’alerte, avec le même score. Un appareil vu maintenant pour la première fois, un appareil vu pour la dernière fois
avant le démarrage de DENIS (rien ne prouve qu’il était absent), et un appareil en marche depuis longtemps alertent à partir de 20 adresses.
*Limite (meilleure estimation, non mesurée) :* un appareil qui reste silencieux 90 secondes puis balaie moins de 40 adresses
en 5 minutes ressemble à un redémarrage pour cette règle ; un balayage d’un /24 entier ou plus grand est toujours signalé.

### `iot_initiates_admin` : un appareil IoT ouvre une session d’administration *(nécessite la comptabilisation est-ouest ou un port miroir)*
Une caméra, une imprimante, un téléviseur, un gadget domotique, un téléphone, une tablette ou un appareil industriel de terrain (automate, RTU, variateur, capteur, contrôleur
de sécurité ou de bâtiment, robot et semblables ; pas une IHM, un serveur SCADA, un serveur d’historisation ou un poste d’ingénierie) **ouvre** SSH (22), Telnet (23), SMB
(445, 139), RDP (3389), VNC (5900-5903), WinRM (5985, 5986) ou ADB (5555) vers un autre appareil de votre réseau. De tels
appareils n’en administrent presque jamais d’autres ; une caméra compromise qui se propage vers l’intérieur (à la Mirai) le fait. Seules comptent les connexions
dont la capture a prouvé l’initiateur par l’établissement TCP (enregistrements est-ouest avec initiateur confirmé), jamais une connexion
devinée d’après les numéros de port ; UDP ne compte jamais. Le type est celui du registre, avec votre correction appliquée : un PC classé comme
caméra se corrige en corrigeant son type. IPv4 et IPv6.

*Tentatives (4.6.0) :* un SYN auquel le pair n’a pas répondu par un SYN-ACK (refusé, abandonné ou filtré) est une tentative, pas une
session : l’alerte dit alors que l’appareil **a tenté d’ouvrir** le service, les éléments indiquent qu’aucune connexion n’a été acceptée
(`accepted: false` dans l’alerte, par pair aussi), et une tentative n’est jamais apprise comme paire habituelle. Le score reste le
même : un appareil de terrain qui essaie des ports d’administration sur ses voisins est ce que fait une infection qui se propage, qu’ils
répondent ou non. Une connexion reportée d’une fenêtre de capture antérieure, et un enregistrement d’un agent antérieur à la
4.6.0, comptent comme ouverts, comme avant.

*Apprentissage :* les paires vers lesquelles un appareil ouvre des sessions d’administration sont apprises pendant que le site est en période d’apprentissage **et**
pendant la première période d’apprentissage après que cette règle a vu pour la première fois des données est-ouest du site (activer plus tard la comptabilisation
est-ouest commence donc par un jour d’apprentissage, pas par une salve d’alertes) ; l’horloge d’apprentissage est enregistrée et survit à un redémarrage.
Ensuite, une nouvelle paire est signalée et apprise ; au plus 8 pairs sont gardés par appareil et par direction (le moins récemment vu part ; une référence enregistrée avec davantage est réduite aux huit plus récents à la lecture).

*Score :* 70 (élevé) ; +10 pour un appareil industriel de terrain ; +10 quand il a atteint trois appareils ou plus dans une fenêtre ; 20
de moins pour un téléphone ou une tablette qui n’a ouvert que des partages de fichiers (SMB), ce que font les applications de gestion de fichiers, et 20 de moins pour une imprimante ou
un scanner qui n’a ouvert que des partages de fichiers (SMB), ce que fait la numérisation vers un dossier. *Délai de répétition :* une alerte par
appareil et par heure, nommant chaque nouveau pair de la fenêtre ; un nouveau pair vu pendant cette heure n’est pas appris et est signalé
une fois l’heure écoulée. Pas sur la liste des règles jamais silencieuses. Utilisez `--rule-weight iot_initiates_admin=<weight>`.

### `admin_into_critical` : nouvel accès d’administration à un appareil critique *(nécessite la comptabilisation est-ouest ou un port miroir)*
Un appareil qui ne l’avait jamais fait ouvre une session d’administration à distance (RDP, SSH, WinRM, VNC ou Telnet) vers un appareil
que vous avez classé à criticité **élevée** ou **critique** dans le registre (la criticité dans le panneau de l’appareil) : mouvement latéral vers un
contrôleur de domaine, un serveur de fichiers ou un serveur SCADA. Le partage de fichiers (SMB) n’est pas évalué : la plupart des clients montent des partages, et un
partage d’administration ne peut pas être distingué d’un partage de fichiers sans lire la charge utile. Mêmes preuves d’établissement TCP que
`iot_initiates_admin` ; IPv4 et IPv6.

*Tentatives (4.6.0) :* quand la cible n’a répondu à aucun des SYN de la source par un SYN-ACK (elle les a refusés, abandonnés ou
filtrés), l’alerte dit que la source **a tenté d’ouvrir** le service, pas qu’elle l’a ouvert, les éléments indiquent que la
connexion n’a pas été acceptée (`accepted: false`), et le score est inférieur de 20 : une tentative sur un appareil à criticité élevée ou critique mérite
tout de même un coup d’œil, mais rien n’a été atteint. Une tentative n’est jamais apprise comme administrateur habituel ; une session ultérieure
de la même source est donc encore jugée ; le délai de répétition d’une tentative ne retient que d’autres tentatives (4.10.1). Limite connue : un SYN au tout dernier moment d’une fenêtre
de capture dont le SYN-ACK tombe dans la fenêtre suivante est lu comme une tentative (meilleure estimation : rare, les deux sont séparés de quelques millisecondes).

*Apprentissage :* les sources des sessions d’administration sont apprises pour **chaque** appareil, classé ou non, de sorte que classer plus tard un
serveur comme critique ne signale pas ses administrateurs habituels. L’apprentissage est celui de `iot_initiates_admin` (période d’apprentissage du site plus la première
période d’apprentissage des données est-ouest) ; ensuite, une nouvelle source vers un appareil à criticité élevée ou critique est signalée et apprise,
et vers tout autre appareil seulement apprise. Une source portant l’étiquette **admin-workstation** (panneau de l’appareil, étiquettes) est apprise sans
alerte. Au plus 8 sources sont gardées par appareil (voir la note d’apprentissage de `iot_initiates_admin`). Pour un appareil qui en avait davantage, l’alerte dit que la source n’est pas l’une des dernières habituelles, et non qu’elle ne s’est jamais connectée auparavant, et le score est plus bas de 20 (4.10.1) ; attribuez aux administrateurs connus l’étiquette **admin-workstation**.

*Score :* 60 (moyen) ; +10 quand la cible est classée critique ; +10 quand la source n’est pas un ordinateur, un portable, un serveur,
une machine virtuelle, un client léger, un hyperviseur ou un poste d’ingénierie ; 20 de moins pour une tentative que la cible n’a pas acceptée. *Délai de répétition :* une fois par source et par cible toutes les 24
heures. Pas sur la liste des règles jamais silencieuses. L’alerte est classée sous l’appareil critique ; les incidents nomment la source comme
acteur. Utilisez `--rule-weight admin_into_critical=<weight>`.

### `outbound_fanout` : dispersion de ver/spam *(nécessite `--flows`)*
Un appareil déjà connu contacte au moins 10 adresses **publiques** distinctes sur un port d’administration à distance,
de partage de fichiers, de base de données ou de signature de ver/spam (les mêmes ports que signale `new_port`, plus 2323/5555/7547 :
le port Telnet alternatif de Mirai, ADB, TR-069) en cinq minutes : la signature de propagation des botnets de la famille Mirai et des
robots à spam. Les connexions que l’adresse extérieure a ouvertes, vers un service que cet appareil propose, ne comptent pas (4.10.1) ; un enregistrement qui ne dit pas qui l’a ouverte compte. Contrairement à `lan_scan` (qui ignore les adresses publiques par conception) et à `new_destination` (dont la
suppression des salves en rotation masque activement une dispersion après les premières), elle est jugée à neuf à chaque fois : le
port n’est jamais appris comme normal et jamais passé en « rotation ». Score 75, +1 par adresse au-delà du
seuil. Les appareils de type `server`, ou dont le type contient « mail », sont exemptés (un serveur de messagerie se disperse légitimement
sur le port 25). Les adresses IPv6 publiques comptent aussi quand les flux IPv6 sont activés, dans la même fenêtre par port que les IPv4.

### `new_destination_v6` / `ndp_mismatch` : les équivalents IPv6
*À activer (`--ipv6`) ; voir [IPv6](concepts.md#ipv6-facultatif).*
`new_destination_v6` est le jumeau IPv6 de `new_destination` *(nécessite `--flows`, `--ipv6-subnet`)* : un appareil contacte une
adresse IPv6 extérieure qu’il n’a jamais utilisée. Elle est notée exactement comme `new_destination` (35 pour un premier contact,
+15 quand aucun autre appareil ici n’a contacté l’adresse, +15 pour un port que l’appareil n’a jamais utilisé, +10/+20 pour
1 Mo/50 Mo envoyés, −10/−20 pour un appareil qui parle déjà à 100/500 hôtes IPv6), avec une adaptation : une adresse
dans le même /64 qu’une adresse que l’appareil utilise déjà est la « voisine » (−10), là où IPv4 utilise le même /24. Elle a
son propre poids, et la même suppression des rotations : NTP/STUN, et tout port
sur lequel une salve de nouvelles adresses IPv6 montre un service tournant, cessent de se répéter après quelques alertes, sauf si le
contact est un signal fort (un port à risque, ou 1 Mo ou plus envoyé à une adresse que personne d’autre n’utilise). Cet état est
tenu à part de celui d’IPv4 ; une salve IPv6 ne fait donc jamais taire les alertes IPv4 sur le même port, et les destinations IPv6 sont
apprises dans leur propre liste, de sorte qu’elles ne comptent jamais dans la remise « parle déjà à beaucoup d’hôtes » d’IPv4. Avec
les flux IPv6 activés, la liste de menaces, `lan_scan`, `outbound_fanout`, `ot_internet_exposure` et
`segmentation_violation` jugent le trafic IPv6 exactement comme le trafic IPv4, et chaque conversation IPv6 est enregistrée
comme une relation. Les règles IT (`it_watch`, qui accepte des réseaux IPv6), `new_port` (un seul ensemble de ports appris
pour les deux familles) et `dns_resolver_changed` (un résolveur IPv6 jugé par rapport aux résolveurs IPv6 propres à l’appareil,
appris sur leur propre horloge) couvrent aussi IPv6. Les conversations industrielles entre deux appareils IPv6 sont
décodées comme les IPv4 (toutes les règles OT ci-dessous s’appliquent), la liste de menaces fait aussi correspondre une entrée IPv4 atteinte via une
adresse NAT64 (`64:ff9b::/96`, `64:ff9b:1::/48`), et, quand la comptabilisation est-ouest est activée, le trafic IPv6 entre deux
appareils locaux devient des relations et est jugé par `segmentation_violation` comme IPv4. `ndp_mismatch` est
le jumeau IPv6 d’`arp_mismatch` : une annonce de voisin (la réponse ARP d’IPv6) porte une adresse matérielle en désaccord
avec sa propre source Ethernet. Score 45, intégré au poids d’`arp_conflict` : son jumeau IPv4, pas
`new_destination_v6` (pas d’entrée `--rule-weight` à elle, le même raccourci qu’`arp_mismatch` prend avec le
poids d’`arp_conflict`, pour que baisser le bruit de rotation IPv6 ne désactive jamais en silence ce signal d’usurpation de couche 2).
Au plus une alerte par paire prétendant/adresse et par fenêtre de répétition. Un hyperviseur, un portable qui héberge une machine virtuelle
ou un répéteur Wi-Fi qui traduit les adresses de ses invités envoie de telles annonces pour de nombreuses adresses sous sa
propre adresse matérielle : à partir de la **troisième** adresse différente pour laquelle une même adresse matérielle est incohérente en une heure, il est
traité comme un pont, le score passe de 45 à 15 (l’alerte explique pourquoi, avec le nombre d’adresses et d’adresses
matérielles différentes qu’elles contiennent) et il y a une alerte par adresse
matérielle et par délai de répétition au lieu d’une par invité. Les deux premières restent à pleine force, et une incohérence sur l’adresse du
routeur IPv6 n’est jamais abaissée.

### `rogue_ra` : un routeur IPv6 non reconnu
*À activer (`--ipv6`) ; voir [IPv6](concepts.md#ipv6-facultatif).*
Le jumeau IPv6 de `rogue_dhcp`, de même forme : un appareil qui n’envoyait pas d’annonces de routeur IPv6 pendant la
période d’apprentissage se met à en envoyer ; un routeur pirate peut détourner à travers lui le trafic de tous les appareils capables
d’IPv6. Score 70, intégré au poids de `rogue_dhcp`. Signalé une fois par nouveau routeur, mémorisé à travers les
redémarrages (`router_advertisers_v6`). Un concurrent pour l’adresse du routeur relève d’`arp_conflict`, voir ci-dessus.

### `device_silent` / `agent_offline` : un appareil fiable a disparu
Un appareil qui était en ligne pendant ≥90 % des heures de la semaine écoulée (et observé ≥48 h) n’a pas été vu depuis
`--silent-minutes` (120 par défaut). Score 45, +15 pour les routeurs, NAS, serveurs et caméras, +10 s’il n’était pratiquement
jamais hors ligne, −10 pour les appareils à MAC privée. Une alerte par interruption ; un événement d’information quand il revient. Si un agent
distant cesse de rapporter, **une seule** alerte `agent_offline` est émise au lieu d’une par appareil ; son score est pondéré avec
`device_silent`, un poids de 0 à cet endroit transforme donc aussi l’alerte sur un agent en événement d’information (le propre message des
canaux de notification sur un agent hors ligne n’en dépend pas). L’une ou l’autre alerte est émise à nouveau
à la vérification suivante quand elle n’a pas pu être enregistrée. Tant que le balayage ARP est désactivé (*Réglages → Capture → Sondage actif*), les appareils que DENIS
surveille lui-même ne sont pas jugés, parce qu’un appareil silencieux ressemble alors à un appareil parti : un serveur qui s’arrête vraiment n’est pas
signalé non plus. Une fois le balayage réactivé, ils sont jugés à nouveau après qu’un balayage est terminé et que 15 minutes sont passées. Les appareils
rapportés par un agent sont jugés comme avant.
*Nécessite des balayages actifs :* sous `--passive-only`, les appareils que DENIS surveille lui-même ne sont pas jugés ; les agents distants et leurs appareils le sont.

*Après la panne d’un agent (4.10.1) :* personne n’observait le site pendant l’absence de son agent ; le silence de ses appareils compte donc
à partir du retour de l’agent.

### `rogue_dhcp` : un nouveau serveur DHCP
Un appareil qui n’avait jamais répondu aux requêtes DHCP se met à distribuer des adresses (OFFER/ACK vus sur le réseau).
Les serveurs vus pendant la période d’apprentissage sont les serveurs normaux et sont mémorisés à travers les redémarrages. Score 70 ; 40 s’il s’agit de
la passerelle par défaut (un routeur sur lequel DHCP vient d’être activé). Une réponse qui porte l’adresse de DENIS lui-même comme source est jugée aussi, sauf si une autre interface de cette machine l’a envoyée (4.10.1). Signalé une fois par appareil. Un serveur DHCP pirate peut donner à
tous les clients une mauvaise passerelle ou un mauvais serveur DNS ; cela vaut donc la peine de le savoir dès le premier jour.
*À investiguer :* l’adresse MAC et le port de commutateur dans l’alerte ; activez le DHCP snooping sur les commutateurs administrables.

### `dhcp_options_changed` : le routeur ou le DNS d’un serveur connu a dérivé
Un serveur DHCP que DENIS connaît déjà se met à distribuer un routeur (option 3) ou un serveur DNS (option 6) différent
d’avant : le schéma DNSChanger/GhostDNS, invisible pour `rogue_dhcp` puisque l’adresse MAC du serveur ne change jamais.
Score 60, ou 75 quand le nouveau serveur DNS est une adresse publique qu’aucun appareil du réseau n’utilise déjà. Appris à neuf
pour chaque serveur et, depuis la 4.10.1, pour chaque réseau pour lequel il répond (un serveur ou un relais propose à chaque VLAN son propre routeur), période d’apprentissage ou non, et conservé à travers les redémarrages ; une alerte par serveur toutes les six heures. Quand l’alerte
ne peut pas être enregistrée, le routeur et le serveur DNS précédents sont gardés comme référence, de sorte que la réponse suivante l’émet à nouveau.
*Faux positif typique :* en réalité aucun ; un administrateur qui change de fournisseur DNS ou remplace un routeur est exactement
ce que cela vise à faire apparaître, et c’est une seule alerte que l’on peut acquitter.

### `dns_resolver_changed` : un appareil s’est mis à utiliser un résolveur qu’il n’avait jamais utilisé *(nécessite le DNS passif ; voir [DNS passif](passive-dns.md))*
Un appareil reçoit une réponse DNS d’une adresse de résolveur dont il n’en avait jamais reçu, après que son propre ensemble de résolveurs
a eu le temps de se stabiliser (appris en silence pendant la période d’apprentissage habituelle à partir du moment où le DNS passif voit l’appareil, de sorte
qu’activer la fonction ne juge pas instantanément le résolveur préexistant de chaque appareil). Cela ne juge que le
*changement*, jamais quel résolveur un appareil utilise de lui-même : un Chromecast qui demande toujours `8.8.8.8` apprend `8.8.8.8`
une fois et n’alerte plus jamais pour cela. Score de base 40, +25 si le nouveau résolveur est une adresse publique qu’aucun autre appareil
de ce réseau n’utilise, +15 s’il s’agit d’un appareil local qui n’est ni la passerelle ni un serveur DNS que votre DHCP distribue,
−10 pour un résolveur public bien connu (Google, Cloudflare, Quad9, OpenDNS, …), −30 s’il s’agit du serveur DNS que votre propre
serveur DHCP distribue actuellement (un renouvellement de bail, très probablement), −20 si au moins 3 autres appareils ici l’utilisent déjà
(un résolveur établi). Une alerte par appareil toutes les six heures ; un autre nouveau résolveur utilisé pendant ce délai est signalé quand il est utilisé à nouveau ensuite (depuis la 4.10.1), chaque résolveur une fois. Trois appareils ou plus passant au *même*
nouveau résolveur en une heure sont enregistrés, mais seuls les trois premiers émettent une alerte, avec une note indiquant que cela ressemble à
un changement délibéré à l’échelle du réseau. Un déclenchement ici supprime le `new_destination` correspondant sur le port 53 pendant dix minutes,
de sorte qu’un changement de résolveur donne une alerte, pas deux. *Rotation de préfixe IPv6 :* un nouveau résolveur IPv6 global avec le même
identifiant d’interface (les 64 derniers bits, non nuls) qu’un résolveur que l’appareil a déjà, sous un préfixe différent, est le
même résolveur après qu’un fournisseur d’accès a changé le préfixe : son historique passe à la nouvelle adresse, aucune alerte n’est
émise, et une note d’information (score 0, `prefix_rotation`) est gardée par site, identifiant et jour.
*Faux positif typique :* vous avez changé de fournisseur DNS, activé un client VPN ou remplacé le routeur ; l’alerte
le dit clairement, et aucune action n’est nécessaire si c’est ce qui s’est passé.
*À investiguer :* les paramètres réseau de l’appareil et les logiciels installés ; si beaucoup d’appareils ont changé à la fois, vérifiez d’abord le
routeur et le serveur DHCP. Les noms recherchés eux-mêmes ne figurent jamais dans cette alerte, seulement
l’adresse du résolveur, car ils exporteraient des données de navigation sans aucun intérêt pour la détection.

### `port_move` : un appareil est passé sur un autre port de commutateur *(nécessite des commutateurs lus en SNMP ; voir [Commutateurs](switches.md))*
Un appareil enregistré qui était branché sur un port depuis **au moins 7 jours** (et vu là à au moins 3 interrogations)
apparaît sur un autre port, du même commutateur ou d’un autre commutateur du même site, confirmé par deux interrogations consécutives. Score de base 30, +25 pour un appareil qui reste normalement en place
(équipement industriel, serveur, imprimante, caméra, point d’accès, pare-feu, point de vente, …), +15 si vous avez classé sa
criticité élevée ou critique, +15 si le nouveau port ou VLAN est un que vous surveillez, +10 s’il est passé sur un autre commutateur, −40
pour un appareil mobile (portable, téléphone, tablette ou adresse aléatoire), −10 si le nom du nouveau port est une supposition parce que le
commutateur n’a pas fourni de correspondance pont-port. Ainsi, un automate qui bouge après des mois est **élevé**, un PC de bureau **faible**, et un portable qui s’installe
sur la station d’accueil d’un autre bureau **info**. Cinq appareils ou plus se déplaçant ensemble entre les deux mêmes ports en une interrogation donnent une seule alerte
(un petit commutateur ou une liaison montante a été recâblé, pas cinq appareils). Une alerte par appareil toutes les 24 heures. Un déplacement à lui seul
n’ouvre jamais d’incident.
*Faux positif typique :* quelqu’un a déplacé un bureau ou recâblé un cordon. *À investiguer :* demandez à la personne qui travaille là ; pour un
appareil fixe ou critique, vérifiez que la machine désormais sur le port est vraiment la même (une adresse de confiance sur un
nouveau port avec une autre machine derrière est le schéma classique du clonage de MAC ; `fingerprint_changed` ci-dessous cherche
exactement cela). DENIS se contente de le signaler ; rien n’est modifié sur le commutateur. Pas jugé tant qu’un commutateur n’a pas été suivi
pendant la période d’apprentissage, et une MAC non enregistrée n’est jamais jugée.

### `new_on_port` : un nouvel appareil sur un port ou un VLAN que vous surveillez *(nécessite des commutateurs lus en SNMP)*
Ne se déclenche que sur les ports et VLAN que vous avez choisi de surveiller (la case *Surveiller* de la fiche d’un port dans *Réseau* → *Équipements* ;
si rien n’est surveillé, cette règle ne se déclenche jamais). Une MAC qui n’a pas été sur ce port au cours des 30 derniers jours y apparaît :
base 55, +20 si l’adresse n’est pas dans le registre (une entrée minimale est créée pour elle, seul endroit où une règle de commutateur le
fait, pour que l’alerte ait un appareil à concerner), +10 si le type d’appareil est inconnu, −20 s’il y a été vu il y a plus
de 30 jours, +5 s’il est arrivé ici depuis un autre port dans l’heure. Sa gravité est la gravité de *surveillance* : surveiller
un port est une demande explicite, elle n’est donc jamais abaissée sous votre minimum. Elle est exemptée de la période d’apprentissage des
commutateurs, de sorte qu’un port surveillé avant qu’il existe un historique signale chaque première MAC une fois. Plus de 10 nouvelles MAC sur un port
surveillé en une seule interrogation (un concentrateur, un point d’accès ou une boucle) donnent une seule alerte. Elle rejoint l’étape *arrivée* de
l’incident `hostile_newcomer`, à côté de `new_device`.
*À investiguer :* qui ou quoi c’est. Si ce n’est pas attendu, traitez-le comme un nouvel appareil sur une partie sensible du réseau.

### `vlan_change` : un appareil a changé de VLAN *(nécessite des commutateurs lus en SNMP)*
Un appareil enregistré dont le VLAN était stable depuis au moins 7 jours apparaît dans un autre VLAN (confirmé par deux interrogations).
Base 40, +20 si le nouveau VLAN est surveillé, +15 pour un appareil fixe ou critique, −15 si le VLAN d’accès propre au port
a changé à la même interrogation (le port a été reconfiguré), −10 si le numéro de VLAN provient de la numérotation de la table
d’acheminement du commutateur et non d’une correspondance confirmée, −25 pour un appareil mobile. Une alerte par appareil toutes les 24 heures ; aucun schéma
d’incident. Le changement de configuration propre à un port est journalisé et montré sur la fiche du port, mais n’émet pas d’alerte à lui seul.
*Faux positif typique :* vous avez reconfiguré un port exprès. *À investiguer :* la configuration du commutateur ; un appareil passé
dans un VLAN plus (ou moins) fiable sans que personne ne l’ait prévu est une mauvaise configuration ou une intrusion.

### `fingerprint_changed` : un appareil ressemble maintenant à une autre machine *(rien de plus n’est nécessaire)*
DENIS mémorise, par appareil, ce qu’il apprend passivement du système d’exploitation sur trois bases distinctes : le TTL
initial de ses réponses ICMP, le TTL initial de ses SYN TCP, et sa classe de fournisseur DHCP (Windows, Android, Linux, Apple,
ou le premier mot de toute autre chose). Les bases ne sont jamais comparées entre elles : ICMP 255 et TCP 64 sur un même appareil
ne comptent jamais comme un changement. Quand une base montre une famille différente sur un appareil inscrit au registre depuis au moins 7
jours, et que la famille qu’elle remplace était stable depuis au moins 7 jours, c’est une bascule : base 55, +15 si une deuxième base
a basculé dans le même lot, +20 si l’adresse a aussi changé de port de commutateur dans l’heure (le schéma du clonage de MAC), −20 pour
les machines virtuelles, les hyperviseurs et les ordinateurs monocartes, souvent réinstallés. Une mémoire plus récente est simplement remplacée,
en silence. Quand l’alerte ne peut pas être enregistrée, la mémoire précédente est rétablie, de sorte que l’observation suivante l’émet à nouveau.
Une alerte par appareil toutes les 24 heures, et elle rejoint l’étape *arrivée* de l’incident `hostile_newcomer` : une
identité clonée qui sonde ensuite est la même histoire qu’un inconnu qui sonde. JA3 et la liste de paramètres DHCP ne sont
délibérément pas utilisés (trop changeants).
*Faux positif typique :* une machine réinstallée, un double amorçage, un appareil derrière un autre NAT ou VPN. *À investiguer :*
ce qui a changé sur cet appareil, et s’il a aussi changé de port.

### `inbound_from_public` : une adresse publique s’est connectée vers l’intérieur *(nécessite `--flows`)*
Une adresse publique (ni privée ni réservée) ouvre une connexion TCP vers un appareil local, par exemple à travers une redirection
de port ou une correspondance UPnP vers un onduleur solaire, une caméra ou un NAS, et l’appareil l’accepte. La capture suit
l’établissement TCP (le SYN de la source, le SYN+ACK de l’appareil, l’ACK de la source), de sorte que le sens est **confirmé**, jamais deviné
d’après les numéros de port ; un SYN isolé, une connexion refusée par le routeur avec un reset, UDP et ICMP ne comptent jamais. Les propres
appels de l’appareil vers le cloud de son fabricant ne sont pas entrants et n’alertent jamais. Les sources IPv6 comptent quand `--ipv6` est activé.

*Ce qui est normal :* pendant sa période d’apprentissage, un appareil apprend les ports sur lesquels il accepte des connexions depuis
Internet. Ensuite, une connexion établie sur un port qu’il n’a jamais servi vers Internet alerte ; une connexion sur un port appris
n’alerte pas. La règle a sa propre horloge d’apprentissage par site, démarrée la première fois qu’elle s’exécute, de sorte qu’une mise à jour ne transforme pas chaque
redirection de port existante en alerte (les 24 premières heures ne font qu’apprendre).

*Score :* 50 pour un appareil qui n’a jamais servi Internet (35 quand il sert d’autres ports), +20 pour un port d’administration à distance,
de base de données ou de partage de fichiers, +25 pour un port industriel, +10 / +20 pour un réseau source qui a atteint 5 / 20 appareils en
dix minutes. Utilisez `--rule-weight inbound_from_public=<weight>`, ou le poids et le score minimal sur la page Règles.

*L’alerte dit qui :* l’adresse source, le pays GeoIP mis en cache, le réseau (ASN) et le nom DNS inverse quand l’enrichissement
d’adresses existant les a déjà (sinon « inconnu » ; rien n’est recherché pour l’alerte), si l’adresse figure sur
votre liste de menaces, l’appareil de destination, le protocole et le port (avec le nom du service pour les ports bien connus), la première et la dernière
fois vus, les tentatives de connexion et les établissements terminés, les octets entrants et sortants, et les autres appareils que le même réseau source
a atteints (un indicateur de balayage). Le résumé, qui est aussi le texte de la notification, nomme la source et le port. Dans la
boîte de dialogue de l’alerte, les mêmes faits ont leur propre section **Connexion depuis Internet** (un bloc par source : adresse,
nom, pays, réseau, liste de menaces, service et port, tentatives, établissements terminés, première et dernière fois vus, octets dans chaque
sens, les appareils atteints, plus les preuves d’établissement), et pas seulement les détails bruts.

*Qui l’a ouverte :* les flèches **Investiguer** de la boîte de dialogue de l’alerte et les **Connexions récentes** de la fenêtre de l’appareil (section Trafic ; *Destinations récentes* avant la 4.8.0, qui dit maintenant aussi [ce qu’était chaque connexion](connection-protocols.md)) portent une
étiquette **Ouverte par** : *cet appareil*, *l’autre côté* ou *inconnu*, chacune *confirmé* (un établissement TCP vu ou une requête
décodée) ou *supposé* (d’après les numéros de port), avec une info-bulle. Une adresse qui a terminé un établissement dans l’appareil est
*l’autre côté (confirmé)* pour le port auquel elle s’est connectée ; tout autre flux Internet dit *inconnu*, parce que la comptabilisation
du trafic garde les octets dans chaque sens mais pas qui a commencé la connexion, et sa flèche pointe dans les deux sens au lieu de vers l’extérieur.

*Maîtrise du bruit :* les coups d’un même réseau source (IPv4 /24, IPv6 /48) donnent une alerte par heure sur tous les appareils (un
scanner qui atteint 50 appareils donne une alerte qui les liste ; les coups suivants sont comptés dans les compteurs silencieux comme
`grouped_source`), et une alerte par appareil toutes les 6 heures. Une source à laquelle l’appareil parle déjà, ou que vous avez marquée avec
**Autoriser ce fournisseur pour cet appareil** dans la boîte de dialogue de l’alerte, est enregistrée discrètement (`known_owner`), sauf si le port est à risque ou
industriel. L’arrêt d’urgence du flux silencieux, les exceptions de règle et le score minimal par règle s’appliquent comme pour toutes les règles.

*Marquer des choses comme attendues :* une source avec **La source <propriétaire> est attendue pour <device>** dans la section propre de l’alerte
(administrateurs ; c’est la même action que **Autoriser ce fournisseur pour cet appareil** avec la clé de propriétaire de la source, `POST /api/owners/allow` ;
elle est donc limitée aux sites que vous pouvez modifier, auditée, et garde discrets les contacts ultérieurs de ce propriétaire au lieu de les
faire taire), le réseau source avec **Autoriser ce fournisseur** (pour cet appareil ou pour tous les appareils d’un
profil de discrétion) ; un port avec **tcp/<port> sur <device> est attendu** dans la section propre de l’alerte (administrateurs ; cela
enregistre le port comme un port que l’appareil sert normalement vers Internet, `POST /api/assets/{id}/public-inbound/allow`, et est
écrit dans le journal d’audit). **Plus → Rendre cette règle muette pour cet appareil…** dans la boîte de dialogue de l’alerte (appelé *Ne plus jamais alerter pour
ceci* avant la 4.6.0) ajoute toujours une exception pour l’appareil ; elle se termine après la durée que vous y choisissez (90 jours sauf si vous
la changez, ou sans expiration). Pour juger un
appareil strictement, sans aucun apprentissage (chaque connexion entrante établie alerte, quoi qu’il ait fait pendant l’apprentissage),
activez **Alerter à chaque connexion depuis Internet** dans la Vue d’ensemble de la fenêtre de l’appareil (cela ajoute l’étiquette
`alert-on-inbound` ; éditeurs).

*Santé :* si une salve de balayage remplit les limites par fenêtre de la capture (`flow::MAX_INBOUND_KEYS` sources par fenêtre,
`flow::MAX_INBOUND_TRACK` établissements suivis à la fois), les paquets ignorés sont comptés sur la page Santé
(**Surveillance des connexions Internet**, et un avertissement indicatif pendant une heure après qu’une limite a été atteinte). Cela compte la capture de cette
console et, depuis la 4.1.0, les abandons qu’un agent distant signale dans ses propres rapports (`inbound_dropped`, omis quand il vaut 0, de sorte
qu’un maître ou un agent plus ancien n’est pas affecté) : une deuxième carte, **Surveillance des connexions Internet, sites distants**, nomme les sites les plus
chargés. **UDP est hors périmètre :** la règle suit uniquement les établissements TCP ; il n’y a donc pas de source UDP à marquer comme attendue.

*La position de la capture compte :* la règle a besoin du côté LAN du routeur (un port miroir sur le commutateur du LAN, ou un
collecteur dans le LAN), où l’adresse source publique est encore visible. Côté WAN, l’appareil n’est pas visible du
tout. Derrière un double NAT ou un proxy inverse, la source est l’adresse du proxy.
*Faux positif typique :* le cloud du fabricant qui se connecte par une redirection de port que vous avez ouverte exprès : marquez son
réseau comme attendu. *À investiguer :* la redirection de port ou la règle UPnP sur le routeur, et les mots de passe de l’appareil.

*Un second port (4.10.1) :* un appareil est signalé au plus une fois en six heures pour le même port. Un port qu’aucune alerte n’a encore nommé
est aussi signalé une fois pendant ce temps, sauf si le même réseau source a été signalé dans la dernière heure.

Tant que l’horloge d’apprentissage de la règle ne peut pas être lue, la règle n’apprend pas et ne juge pas.

### `inbound_bruteforce` : devinage de mots de passe depuis Internet *(nécessite `--flows` sur la liaison vers Internet)*
Un réseau source (un IPv4 /24 ou un IPv6 /48) termine **30 établissements TCP ou plus en dix minutes** vers un même port
de connexion ou d’administration à distance d’un appareil : FTP 21, SSH 22, Telnet 23, SMB 445, OpenVPN en TCP 1194, MS SQL
1433, PPTP 1723, MySQL 3306, RDP 3389, Synology DSM 5000/5001, PostgreSQL 5432, VNC 5900-5903, MikroTik Winbox 8291
et l’API RouterOS 8728/8729. C’est du devinage de mots de passe sur une redirection de port, la façon classique d’entrer dans un petit réseau.

*Preuves :* les mêmes enregistrements d’établissements entrants que `inbound_from_public` : seuls les établissements terminés comptent (un SYN isolé,
un reset, UDP jamais). Les ports web (80, 443, 8080) ne sont pas jugés : un navigateur ouvre beaucoup de connexions courtes.
*Apprentissage :* pendant que le site apprend (sa période d’apprentissage, et une période d’apprentissage après que cette règle a vu pour la première fois les
établissements entrants du site), un port et un réseau source qui atteignent le seuil sont appris sur l’appareil (un par
appareil) : une tâche de sauvegarde ou de supervision qui se reconnecte toute la journée. Ensuite, seules les paires non apprises sont jugées.
*Exemptés :* une source dont vous avez autorisé le fournisseur pour le profil de l’appareil (**Autoriser ce fournisseur**) ; les exceptions et
« C’est normal » s’appliquent comme pour toutes les règles.
*Score :* 70 (élevé). *Délai de répétition :* une alerte par réseau source et par heure sur un site, nommant les autres appareils et ports
qu’il a atteints dans la même fenêtre. Pas sur la liste des règles jamais silencieuses ; peut être mise en pause en cas de surcharge. Utilisez
`--rule-weight inbound_bruteforce=<weight>`.
*Faux positif typique :* un bureau distant ou un script qui se reconnecte à chaque requête : autorisez son fournisseur ou ajoutez une
exception. *À investiguer :* le journal de connexion de l’appareil pour une réussite après les échecs ; fermez la redirection de port si personne
n’en a besoin, ou limitez-la à des adresses connues et activez le verrouillage.

### `inbound_then_fetch` : un appareil exposé va chercher quelque chose à un nouvel endroit *(nécessite `--flows` sur la liaison vers Internet)*
Un appareil **a accepté une connexion depuis Internet** (une alerte `inbound_from_public` ou `inbound_bruteforce` qui a été
émise, pas tue) et **dans les 60 minutes a contacté un fournisseur qu’il n’avait jamais utilisé** (`new_destination`,
`new_destination_v6`, sauf s’il s’agissait seulement d’une nouvelle adresse d’un fournisseur qu’il connaît), **une adresse d’une liste de menaces**
(`threat_list_match`, `anonymizer_contact`) **ou un nom listé** (`dns_threat_domain`). C’est ainsi qu’un service exposé est
exploité : l’attaquant entre, puis l’appareil télécharge la charge utile.

Elle corrèle deux alertes rares : elle lit les alertes construites par les autres règles, jamais le trafic lui-même. Une récupération jugée un
instant avant l’alerte entrante de la même fenêtre (le DNS et les flux sont jugés avant les établissements entrants) compte aussi.
*Apprentissage :* aucun à elle : les deux alertes dont elle a besoin suivent déjà l’apprentissage de leurs règles. *Score :* 80 (élevé) ; elle peut
ouvrir un incident à elle seule. *Délai de répétition :* une alerte par appareil toutes les six heures. **Jamais silencieuse et jamais mise en pause** en
cas de surcharge (un signe de compromission, et peu coûteuse) ; les règles dont elle est construite ne sont jamais mises en pause non plus. Utilisez `--rule-weight inbound_then_fetch=<weight>`.
*Faux positif typique :* un utilisateur distant se connecte et une mise à jour s’exécute dans la même heure. *À investiguer :* la connexion
entrante et la nouvelle destination dans l’alerte ; si aucune des deux n’est expliquée, isolez l’appareil et fermez la redirection de
port.

### `dhcp_starvation` : épuisement de la réserve DHCP
Un seul émetteur réel inonde le réseau de messages DHCP DISCOVER/REQUEST revendiquant au moins 20 adresses matérielles de client distinctes,
presque certainement inventées, en cinq minutes : la classe d’attaques de Yersinia/dhcpstarv, et la première moitié classique de
« épuiser le vrai serveur, puis répondre comme un serveur pirate » (elle s’associe naturellement à `rogue_dhcp`).
Chaque site est compté à part (4.11.0). Non soumise à
l’apprentissage ni à l’exemption de la passerelle. Score 85, +1 par identité au-delà du seuil. Les (fausses) adresses revendiquées
ne sont jamais transformées en actifs ; seul l’émetteur réel est recherché et jugé. Une salve terminée en quelques secondes est
vue aussi : la capture transmet chaque adresse revendiquée distincte d’un émetteur (jusqu’à 32 par émetteur toutes les 5 secondes).
*Faux positif typique :* un répéteur Wi-Fi à NAT de MAC qui relaie le DHCP de sa poignée de clients n’atteint jamais le
seuil de 20 identités en cinq minutes.

### `new_device_burst` : beaucoup d’appareils à la fois
Cinq nouveaux appareils ou plus en dix minutes (après la période d’apprentissage). Score 50, +4 par appareil supplémentaire, jusqu’à 80.
Une alerte par demi-heure ; chaque appareil garde sa propre entrée `new_device`. Correspond à un balayage, à une inondation ARP ou à un réseau
ponté, mais aussi à une réunion ou à une livraison de nouveau matériel.

### `threat_list_match` : contact avec une adresse connue comme malveillante *(nécessite `--flows` et une liste de menaces)*
```bash
denis run --flows --threat-list /var/lib/denis/bad-ips.txt
```
Vérifie chaque adresse extérieure qu’un appareil contacte contre une liste d’adresses et de réseaux IPv4 et IPv6 connus comme malveillants
(les destinations IPv6 sont vérifiées quand les flux IPv6 sont activés, `--ipv6`). Deux sources, réunies : un résultat sur l’une ou l’autre
compte :

* **Votre propre fichier**, indiqué avec `--threat-list` : une entrée par ligne (`203.0.113.9`, `198.51.100.0/24`,
  `2001:db8::9`, `2001:db8:bad::/48` ; les commentaires `#` sont permis) : le format des listes gratuites d’abuse.ch (Feodo
  Tracker), Spamhaus DROP et semblables. DENIS ne
  télécharge jamais lui-même celui-ci : actualisez le fichier vous-même (par exemple avec cron, en écrivant dans un nom temporaire puis en
  le renommant pour que DENIS ne lise jamais un fichier à moitié écrit) ; DENIS remarque quand il change et le recharge, et garde
  l’ancienne liste si le nouveau fichier est défectueux.
* **Des sources récupérées automatiquement**, sous *Réglages* → **Données** → **Sources de listes de menaces**, chacune désactivée par défaut et
  activée séparément, chacune avec son propre calendrier d’actualisation (Quotidien / Hebdomadaire / Mensuel) :
  * **abuse.ch Feodo Tracker** : adresses de commande et contrôle de botnets.
  * **abuse.ch ThreatFox** : adresses de commande et contrôle de logiciels malveillants (indicateurs `ip:port` des 48 dernières heures ;
    le port est abandonné). Depuis la 4.3, ses **indicateurs de domaine** des 48 dernières heures viennent avec (depuis la 4.4 dans la
    même réponse de l’API ThreatFox, `threatfox-api.abuse.ch/api/v1/`, `get_iocs`, sous le même interrupteur) et sont
    comparés par
    [`dns_threat_domain`](#dns_threat_domain--un-domaine-connu-comme-malveillant-recherché-nécessite-le-dns-passif) aux noms que les
    appareils recherchent, chaque nom avec ses sous-domaines. **ThreatFox nécessite une Auth-Key abuse.ch gratuite** (obtenue sur le portail
    d’authentification abuse.ch, <https://auth.abuse.ch/> ; abuse.ch documente l’API à <https://threatfox.abuse.ch/api/>).
    abuse.ch a désactivé ses anciennes adresses d’export CSV en 2026 (elles répondent « 410 gone ») ; un DENIS antérieur à la 4.4 l’affiche
    comme une actualisation en échec, et la solution est de mettre DENIS à jour. Depuis la 4.3.0, un administrateur la saisit directement là, sous la ligne ThreatFox : **Enregistrer la clé**, **Remplacer la clé**
    et **Effacer la clé**. Elle est stockée chiffrée comme tout autre secret, n’est plus jamais affichée (la console et l’API disent
    seulement si une clé est définie), ne peut pas être réglée avec un jeton d’API ni par le canal MSP, et son entrée d’audit
    (`threat.abusech_key`) indique seulement qu’elle a été définie, remplacée ou effacée. La variable d’environnement
    `DENIS_ABUSECH_AUTH_KEY` du service DENIS fonctionne toujours comme solution de repli quand aucune clé n’est enregistrée dans la console (la
    console de l’installation uniquement : sur un serveur à plusieurs locataires, chaque locataire saisit sa propre clé). La clé n’est envoyée qu’à
    `threatfox-api.abuse.ch` et `urlhaus-api.abuse.ch` (exactement ces deux noms) en HTTPS, comme en-tête `Auth-Key`,
    jamais lors d’une redirection, et n’est jamais journalisée, auditée ni affichée.
    Sans clé, ou quand le serveur la refuse, rien n’est récupéré, les listes précédentes restent, Santé indique lequel des deux
    cas il s’agit (et quand la liste conservée devient ancienne), une liste ThreatFox récupérée il y a plus de 7 jours n’est plus du tout
    comparée jusqu’à la prochaine actualisation réussie (Santé le signale), et `dns_threat_domain`
    continue de juger avec les autres listes (hôtes URLhaus, votre propre liste). Une adresse refusée ou modifiée apparaît comme une
    actualisation en échec, jamais comme une liste vide. *Expérimental :* la requête et la réponse de la 4.4 suivent la description
    d’API publiée par abuse.ch ; elles n’ont pas pu être essayées avec une vraie clé avant la version.
  * **abuse.ch URLhaus** : adresses qui distribuent actuellement des téléchargements malveillants (URL dont l’hôte est une adresse IP) ; depuis la
    4.3, les noms d’hôte des autres URL alimentent `dns_threat_domain` (cet hôte exact seulement). Depuis la 4.4, elle vient de l’API
    URLhaus (`urlhaus-api.abuse.ch/v1/urls/recent/` : les 1000 URL les plus récentes des 3 derniers jours, seulement celles qu’abuse.ch
    marque `online`) et **nécessite la même Auth-Key abuse.ch gratuite** que ThreatFox (une clé pour les deux) ; les anciennes listes de
    téléchargement en texte brut ont disparu (« 410 gone »). La liste est donc plus courte que l’ancienne liste « toutes les URL en ligne ». Sans
    clé, ou quand elle est refusée, les mêmes avertissements dans Santé et la même règle des 7 jours s’appliquent que pour ThreatFox.
  * **Spamhaus DROP** : réseaux détournés et de spammeurs.
  * **Spamhaus ASN-DROP** : systèmes autonomes entiers exploités par ou pour des criminels. La liste nomme des numéros d’AS, pas des
    adresses ; DENIS la convertit donc en réseaux avec la base GeoIP ASN déjà utilisée pour l’enrichissement des IP (*Réglages*
    → **IP enrichment**), hors ligne : rien n’est recherché en ligne. Sans base ASN installée, cette source
    ne peut pas être récupérée (l’actualisation le dit) ; les réseaux sont aussi à jour que le plus ancien des deux téléchargements.
  * **La liste des nœuds de sortie du Tor Project** : relais de sortie Tor actuels. Ce n’est pas un logiciel malveillant : un résultat signifie qu’un appareil a parlé à une
    sortie Tor, ce que la plupart des réseaux traitent comme une question de politique. **Depuis la 4.3, un résultat sur cette seule liste est
    [`anonymizer_contact`](#anonymizer_contact--un-relais-de-sortie-tor-contacté-nécessite---flows-et-la-liste-des-sorties-tor)
    (50, moyen), et non plus un `threat_list_match`** (85, élevé, jamais silencieux) ; une adresse qui figure aussi sur une autre liste
    reste un `threat_list_match`.

  Un indicateur de domaine est vérifié quand il est récupéré : ce doit être un nom DNS valide d’au moins deux étiquettes, ni une
  adresse, ni un suffixe public (`co.uk`, `duckdns.org`, `github.io`, ... : ils correspondraient à tous les noms en dessous) ni
  une plateforme partagée où n’importe qui peut héberger un fichier (`raw.githubusercontent.com`, `docs.google.com`,
  `cdn.discordapp.com`, ... : URLhaus les liste parce qu’un fichier malveillant s’y est trouvé un jour). Au plus 50 000 indicateurs
  de domaine sont gardés par source ; la liste enregistrée indique combien ont été refusés ou dépassaient le plafond.

  Chaque résultat nomme la liste qui l’a signalé, la plus précise d’abord (votre propre fichier, puis les listes abuse.ch, puis
  Spamhaus, puis Tor). **Actualiser maintenant** en récupère
  une immédiatement ; le fournisseur, le nombre d’entrées et l’heure de dernière récupération sont affichés en direct. Une réponse qui ne s’analyse pas comme
  une vraie liste (un portail captif, un téléchargement défectueux) est refusée et la récupération précédente, s’il y en a une, reste en vigueur,
  exactement comme pour un fichier local défectueux.

Activer une source récupérée ne peut qu’ajouter de la couverture : elle est réunie à votre propre fichier, elle ne le remplace jamais,
et une source que vous redésactivez cesse aussitôt d’être utilisée, même si sa dernière récupération est encore en cache. Un appareil
qui contacte une adresse listée obtient un score de 85 (+10 s’il a envoyé ≥100 ko), dès le premier jour (pas de période d’apprentissage), une fois par
appareil et par adresse toutes les six heures. Un résultat sur la seule liste des sorties Tor est `anonymizer_contact` depuis la 4.3 (ci-dessous) ; le
poids, le score minimal et les exceptions que vous avez enregistrés pour `threat_list_match` continuent de s’appliquer à tous les autres résultats. Le trafic n’est vu que s’il traverse l’interface sur laquelle DENIS écoute (voir
[Concepts](concepts.md#visibilité--ce-quon-voit-depuis-où)).

**Comment la liste a correspondu (4.5.0).** Un résultat dit laquelle de trois choses la liste nommait, dans son résumé, sa première raison et
`raw_details.match_kind` :

| Type de correspondance | Quand | Ce que cela signifie |
|---|---|---|
| `exact` | la liste nomme cette adresse (une adresse nue, `/32` ou `/128` ; une liste faite uniquement d’adresses isolées compte toujours comme exacte, y compris là où des adresses contiguës ont été fusionnées) | le sens actuel : la liste dit que ce serveur est une infrastructure de logiciel malveillant, de botnet ou de balayage |
| `range` | l’adresse se trouve dans un réseau que la liste nomme dans son ensemble (Spamhaus DROP, un réseau dans votre propre fichier) | une réputation de ce réseau ; l’adresse elle-même n’est pas nommée |
| `asn` | Spamhaus ASN-DROP : l’adresse appartient à un système autonome que la liste nomme ; l’alerte donne le numéro d’AS et son réseau quand la base ASN les connaît | une réputation de tout l’opérateur réseau, **pas une preuve concernant cette adresse ou cet appareil** |

Le score (85, +10 à partir de 100 ko), le délai de répétition de six heures, la gravité et le « jamais silencieux » sont les mêmes pour les trois.
Ce qui change, c’est la formulation : un résultat `exact` garde le conseil actuel (trouvez ce qui a établi la connexion ; si rien ne l’explique,
isolez l’appareil et changez ses identifiants) ; un résultat `range` ou `asn` dit quoi vérifier d’abord (ce que faisait l’appareil,
quel nom était impliqué, si vous connaissez la destination) et de n’isoler l’appareil ou changer les identifiants que si d’autres
éléments indiquent un logiciel malveillant. « Si ignoré » pour un résultat au niveau ASN ne dit plus que l’appareil est probablement compromis. Un incident
composé uniquement de résultats au niveau ASN a une confiance **moyenne** au lieu d’élevée (son score est inchangé). L’évaluation par l’IA reçoit le
type de correspondance et, pour un résultat range ou ASN, la consigne de ne pas déclarer l’appareil compromis sur cette seule base. Une liste mixte (une adresse isolée
à l’intérieur d’un réseau qu’elle liste aussi) rapporte le réseau : la précision n’est jamais revendiquée là où la liste compilée ne peut pas la montrer.

**Preuves de connexion (4.5.0).** L’alerte contient un instantané de la fenêtre de flux qui l’a émise (`raw_details.connection`) :
l’appareil et son adresse, l’adresse distante, le port et le protocole du service, les octets envoyés et reçus, le total de paquets,
la fenêtre et le capteur, la liste, le type de correspondance et l’entrée, ainsi que les noms associés à l’adresse, chacun étiqueté par
sa source : *Observed TLS SNI* et *Observed HTTP Host* (seulement avec la capture des noms activée pour ce collecteur) et
*DNS correlated (inferred)* (seulement avec le DNS passif activé ; plusieurs candidats sont gardés et l’alerte dit que c’est ambigu ; un nom
issu du DNS ne signifie jamais que l’appareil a visité ce site). Ce que cette version n’enregistre pas (le port source, les paquets par
sens, le premier et le dernier paquet dans la fenêtre, si un établissement TCP s’est terminé, l’interface de capture, le TTL DNS,
la chaîne CNAME) est indiqué comme tel, et la console dit que l’on ne peut pas savoir depuis le réseau quel programme a établi la connexion.
L’instantané vit aussi longtemps que l’alerte. Voir [Listes de menaces](threat-lists.md#preuves-de-connexion-450).

*Spamhaus ASN-DROP, texte plus clair (4.8.0).* Quand la liste nomme un système autonome entier, l’alerte le dit dans son propre
texte : quel appareil a contacté quelle adresse (protocole, port, octets envoyés et reçus dans la fenêtre), que cette adresse n’est
pas listée en elle-même mais se trouve dans un système autonome (numéro et, quand l’enrichissement des IP le connaît, le nom) que la liste
nomme en entier, et quoi faire ensuite. Les lignes d’éléments ajoutent combien de fenêtres de capture du lot contiennent le contact (un
autre contact dans les 6 heures n’émet pas de nouvelle alerte) et l’étape suivante ; les preuves de connexion montrent l’heure. Le score,
la gravité et le moment où l’alerte se déclenche sont les mêmes qu’avant.

### `dns_threat_domain` : un domaine connu comme malveillant recherché *(nécessite le DNS passif)*
Un appareil recherche un nom qu’une source de menaces désigne comme infrastructure de logiciel malveillant (indicateurs de domaine abuse.ch ThreatFox,
les hôtes des URL de logiciels malveillants URLhaus, voir ci-dessus) ou un nom de **votre propre liste de domaines**. Un logiciel malveillant trouve son serveur de contrôle
par son nom ; un nom continue donc de correspondre quand l’adresse derrière lui change. Le nom de la question et la dernière cible CNAME de
chaque réponse DNS passive sont vérifiés, en IPv4 et IPv6.

*Votre propre liste de domaines :* sur la page Règles, dans les détails de cette règle (administrateurs) : un nom par ligne, chacun comparé
avec tout ce qu’il contient (`evil.example` correspond aussi à `cdn.evil.example` ; un `*.` initial est accepté et signifie la
même chose). Au plus 5 000 noms. La liste est vérifiée dans son ensemble à l’enregistrement : une entrée qui n’est pas un nom DNS valide d’au
moins deux étiquettes, une adresse, ou un suffixe public comme `co.uk` est refusée avec sa raison et rien n’est enregistré.
Votre liste peut nommer exprès une plateforme partagée (une politique, par exemple un site de copier-coller). Elle fait partie de l’export des règles.

*Correspondance :* noms exacts et parents aux limites d’étiquettes uniquement (`notevil.example` ne correspond jamais à `evil.example`), à partir
d’ensembles compilés quand une source est récupérée ou que votre liste est enregistrée ; pas d’expressions régulières.

La clé se saisit dans la console, sous *Réglages → Données → Sources de listes de menaces* ; la case ne montre aucune clé tant que vous n’en enregistrez pas :

![La case de la clé abuse.ch sans clé](../../docs/img/settings-abusech.png)

*Apprentissage :* aucun. Comme `threat_list_match`, elle juge dès la première recherche, pendant la période d’apprentissage aussi : les
listes sont sélectionnées, et un appareil infecté avant l’installation de DENIS ne doit pas être appris comme normal. Une période d’apprentissage
relancée à la main la maintient sous le seuil d’alerte comme toutes les règles.

*Score :* 80 (élevé) ; 20 de moins quand l’appareil résout des noms pour d’autres appareils (un serveur ou un relais DNS local : l’appareil qui
a demandé est derrière lui). *Délai de répétition :* une fois par appareil et par entrée listée toutes les six heures. **Jamais silencieuse et jamais
mise en pause**, comme `threat_list_match` : « C’est normal » ne peut pas la masquer. Utilisez `--rule-weight dns_threat_domain=<weight>`.
*Incident :* une alerte de gravité élevée ouvre un incident à elle seule (4.10.1), comme le fait un nom d’une liste que vous avez ajoutée ; celle
d’un serveur DNS local obtient un score plus bas et n’en ouvre aucun.

*Faux positif typique :* une source qui liste un hôte que vous utilisez exprès (un site légitime compromis) : signalez-le à
l’éditeur (la récupération suivante le retire), ajoutez une exception de règle pour les appareils qui l’utilisent, désactivez cette source, ou
baissez le poids de la règle. Il n’existe pas de liste d’autorisation par domaine, et il ne peut pas être marqué comme normal. *À investiguer :* l’appareil nommé dans l’alerte et ce qu’il exécute ; l’alerte
liste chaque nom listé, la liste, s’il est arrivé par un CNAME et les adresses qui ont répondu.

### `threat_list_domain` : un nom de votre liste de menaces recherché ou contacté *(nécessite le DNS passif ou la capture des noms de serveur, et une liste avec des noms)*
Un appareil recherche, ou se connecte par nom à, un nom que contient l’une de vos [listes de menaces](threat-lists.md). **Nouveau dans la 4.5, désactivée tant que vous ne l’activez pas.** Le
nom de la question et la dernière cible CNAME de chaque réponse DNS passive sont vérifiés, en IPv4 et IPv6 ; le même comparateur
juge le nom de serveur TLS (SNI) d’une connexion et l’hôte d’une requête HTTP non chiffrée quand un administrateur a activé
*Noms de serveur et adresses web* sur le collecteur (`--capture-names` sur un agent ; IPv4 seulement, rien n’est stocké, voir
[Listes de menaces](threat-lists.md#lire-les-noms-de-serveur-et-les-adresses-web-à-activer)), et l’alerte dit lequel des trois elle a vu
(*une recherche DNS*, *le nom de serveur TLS*, *l’hôte et le chemin d’une requête HTTP non chiffrée*). Encrypted Client Hello, QUIC, DoH et DoT cachent les noms.

*Correspondance :* aux limites d’étiquettes (`notevil.example` ne correspond jamais à `evil.example`), contre l’index de vos listes activées. Une
entrée écrite `evil.example` correspond à ce nom seulement, sauf si sa liste coche « Un domaine seul couvre aussi tout ce qui est en dessous » ; `*.evil.example` et
`.evil.example` correspondent au nom et à tout ce qu’il contient. La casse ne compte pas, les noms internationaux sont comparés en Punycode,
une étiquette seule et un suffixe public ne sont jamais listés. **Un CNAME vers un nom listé compte** : la recherche d’un nom innocent à laquelle on
répond par `edge.bad.example` alerte, et l’alerte dit qu’elle est arrivée par un CNAME et nomme la cible. L’entrée la plus
précise l’emporte ; pour le même nom, la liste créée en premier.

*L’alerte* nomme la liste (« sur votre liste Acme ISAC »), l’entrée correspondante (et si elle correspondait au nom lui-même ou à un parent
« et ce qu’il contient »), l’appareil, le nom demandé, ce qui a répondu (les adresses), le résolveur et l’heure. `raw_details` a la même
forme que pour `dns_threat_domain` (`summary`, `reasons`, `mac`, `client_ip`, `listed`, `listed_all`, `source`, `names[]`) plus `list`
(`id`, `name`, `action`), `seen_as` et `response`.

*L’indice* (une estimation) : un flux ne porte que des adresses ; un flux n’émet donc jamais à lui seul une correspondance de nom. DENIS garde, par
appareil, les adresses reçues en réponse pendant un court moment (dix minutes : le DNS passif n’enregistre pas la durée de vie propre à la
réponse, on suppose donc cinq minutes plus cinq de marge ; au plus 128 adresses par appareil et 50 000 en tout). Quand un
nom listé correspond, l’alerte ajoute, **étiqueté *estimation***, pour combien d’*autres* noms le même appareil a obtenu la même adresse :
une adresse partagée (un réseau de diffusion de contenu) est un signe faible, et un blocage par adresse pourrait toucher aussi ces noms. L’indice n’émet jamais d’alerte
et ne prépare jamais un blocage à lui seul. Avec le DNS passif désactivé, il n’y a pas d’indice, et un flux seul n’est jamais une correspondance de nom.
Une connexion vers l’adresse obtenue en réponse est notée, et signalée comme « puis s’est connecté » sur l’alerte de `threat_list_address` pour
cette adresse, et sur une alerte de nom quand une fenêtre antérieure l’avait déjà montré ; une alerte enregistrée n’est pas modifiée ensuite.

*Apprentissage :* aucun, dès la première recherche, pendant la période d’apprentissage aussi. *Score :* le score de la liste (80 par défaut, élevé) ; 20 de moins pour une
recherche passant par un appareil qui résout des noms pour d’autres. *Délai de répétition :* une fois par appareil et par entrée listée toutes les six heures. **Jamais silencieuse et
jamais mise en pause.** Utilisez `--rule-weight threat_list_domain=<weight>`.

*L’action de la liste* (`alert`, `prepare_block`, `auto_block`, un réglage de la liste) est enregistrée avec la liste. Cette règle crée
l’alerte ; pour les deux autres, elle met aussi en file un blocage préparé (limité à 50, un par liste et par entrée), qui devient une proposition dans
*En attente de votre approbation* (un blocage par nom sur l’équipement capable de bloquer par nom, sinon les adresses vers lesquelles il se résout, étiquetées
« adresses uniquement, peuvent changer » ; voir Listes de menaces, « Ce que fait un blocage issu d’une liste »). L’alerte dit dans `response` si un chemin
existe (`offered`). Le blocage automatique est Expérimental et désactivé par défaut.

*Faux positif typique :* une entrée qui est fausse pour vous, ou un nom que vous utilisez exprès (un service partagé). Retirez-le de la liste, prévenez
l’éditeur, ajoutez une exception de règle pour les appareils concernés, ou baissez le poids. *À investiguer :* l’appareil et ce qui s’y exécute ;
l’alerte liste chaque nom listé, la liste, s’il est arrivé par un CNAME et les adresses qui ont répondu. Les listes sont propres à
une installation (à un client sur un serveur à plusieurs locataires) : un nom sur la liste d’un client n’est jamais jugé pour un autre.

### `threat_list_url` : une adresse web de votre liste de menaces demandée en HTTP non chiffré
Un appareil demande, en HTTP non chiffré, une adresse web que contient l’une de vos listes : l’hôte et un préfixe de chemin (`http://bad.example/malware`
correspond aussi à `/malware/x.exe`, pas à `/malwarex`), ou un chemin avec une requête, qui ne correspond qu’à cette requête exacte. **Nouveau dans la 4.5, désactivée tant que
vous ne l’activez pas.** La requête est normalisée de la même façon que les entrées (hôte en minuscules, port par défaut, fragment et nom d’utilisateur retirés, chemin
normalisé) et le préfixe listé le plus long l’emporte.

**Les chemins HTTPS sont invisibles.** Un capteur ne peut pas voir le chemin d’une requête HTTPS ; cette règle ne peut donc jamais en faire correspondre un ; une entrée
`https` d’une liste ne correspond à rien (sauf si la liste coche « Une adresse https compte comme son hôte », ce qui la transforme en entrée de nom pour
`threat_list_domain`), et la liste montre combien de telles entrées elle contient. Seule la première requête d’une connexion HTTP non chiffrée est vue.
L’alerte conserve l’entrée listée, jamais l’adresse visitée (une adresse visitée peut contenir des données personnelles).

Cette règle nécessite la capture des requêtes HTTP non chiffrées : *Réglages -> Capture -> Interface réseau -> Avancé -> Noms de serveur et adresses web* (désactivée par
défaut ; `--capture-names` sur un agent). Seuls l’hôte et le chemin de la première requête d’une connexion sur le port 80, 8000,
8008, 8080, 8081 ou 8888 sont lus ; **la chaîne de requête est coupée à la lecture de la requête** (un jeton dans une URL n’est jamais gardé), sauf si
un administrateur coche aussi sa conservation en mémoire pour la comparaison, et aucun en-tête à part `Host` n’est lu. Rien n’est stocké. Elle partage
le comparateur, les preuves et le délai de répétition avec `threat_list_domain`. *Score :* le score de la liste (80 par défaut).
*Délai de répétition :* une fois par appareil et par entrée toutes les six heures. **Jamais silencieuse et jamais mise en pause.**

### `threat_list_address` : une adresse de votre liste de menaces contactée *(nécessite `--flows` et une liste avec des adresses)*
Un appareil contacte une adresse ou un réseau que contient l’une de vos listes (une adresse, un réseau en notation CIDR, IPv4 ou IPv6 ; une
adresse IPv6 mappée depuis IPv4 et une adresse NAT64 comptent comme l’adresse IPv4 qu’elles portent). **Nouveau dans la 4.5, désactivée tant que vous ne l’activez pas.** C’est le
jumeau de [`threat_list_match`](#threat_list_match--contact-avec-une-adresse-connue-comme-malveillante-nécessite---flows-et-une-liste-de-menaces) pour les listes que vous
ajoutez : `threat_list_match` continue de juger les listes du produit et le fichier `--threat-list`, et n’est pas modifiée.

L’alerte nomme la liste, l’**entrée listée** (la plage enregistrée : les plages qui se touchent sont fusionnées à la compilation d’une liste, un
réseau peut donc apparaître comme la plage fusionnée plus large), l’adresse, le port, le protocole et les octets ; quand le DNS passif a récemment recherché l’adresse
pour cet appareil, l’alerte a des `names` comme les autres alertes de flux, et quand l’appareil a reçu cette adresse en réponse
pour un nom listé, elle ajoute l’indice, **étiqueté *estimation*** : « cet appareil a demandé *nom* (liste *L*) puis s’est connecté à
*adresse* ; il a obtenu cette adresse pour *n* autres noms ». *Score :* le score de la liste (80 par défaut), +10 quand l’appareil a envoyé 100 ko ou plus
dans une fenêtre. Pas d’apprentissage. *Délai de répétition :* une fois par appareil et par entrée listée toutes les six heures. **Jamais silencieuse et jamais mise en pause.**

### `remote_access_tool` : un outil d’accès à distance utilisé pour la première fois *(nécessite le DNS passif ou `--flows`)*
Un appareil utilise pour la première fois un service d’accès à distance : AnyDesk, TeamViewer, ConnectWise ScreenConnect, Splashtop,
RustDesk, Atera, LogMeIn, GoTo Assist, BeyondTrust (Bomgar), NinjaOne, Kaseya VSA, Zoho Assist, RemotePC, Supremo,
NetSupport Manager, Ammyy Admin, UltraViewer, Remote Utilities, Action1, MeshCentral (serveur public), Chrome Remote
Desktop, Parsec, DWService, Pulseway, AeroAdmin et (depuis la 4.10) VNC. Des escrocs persuadent les utilisateurs de les installer, et
les équipes de rançongiciel gardent grâce à eux un chemin de retour.

*Preuves :* les noms qu’il recherche (DNS passif : `anydesk.com` et tout ce qu’il contient), ou le port propre au protocole
du service vers une adresse publique (TeamViewer tcp/udp 5938, AnyDesk tcp/6568, le relais de ScreenConnect tcp/8041, RustDesk
tcp/21115-21117 et udp/21116, NetSupport tcp/5405, Remote Utilities tcp/5650, VNC tcp/5900), ou (4.10) le contenu des
premiers paquets d’une connexion vers une adresse publique, **sur n’importe quel port** : VNC (la bannière RFB du serveur, RFC 6143 :
documenté), TeamViewer (seulement sur son port 5938), RustDesk et le transport HTTP de NetSupport (ces trois : meilleure estimation,
construits à partir de descriptions publiques et pas encore vérifiés sur du trafic réel). VNC n’a pas de nom dans le catalogue : les serveurs VNC sont
atteints par adresse. Les services qui n’utilisent que HTTPS ne sont vus que par leur nom. Un appareil qui résout des noms pour d’autres n’est pas jugé par le nom (les recherches sont celles de ses clients). Le
catalogue est livré avec DENIS et revu à chaque version ; rien n’est récupéré pour lui.

*Sur quoi repose l’alerte (4.10.0) :* chaque alerte le dit, dans le résumé, la première raison et chaque ligne d’élément, et dans
le champ `basis` (avec `tool_basis` par outil et `recognition`, une entrée par outil) : `name` (l’appareil a recherché un nom
de l’outil : « reconnu par le nom »), `content` (les premiers paquets de la connexion sont le protocole de l’outil :
« reconnu par le contenu » ; VNC), `content_best_guess` (les premiers paquets correspondent à une signature de meilleure estimation : TeamViewer,
RustDesk ou NetSupport, formulé « reconnu par le contenu, meilleure estimation » et noté et appris comme une supposition sur le port tant qu’une
vraie capture n’a pas confirmé la signature), ou `port` (seulement le numéro de port : **déduit du port**). Une supposition sur le port dit « supposition sur le port, contenu non vu » et pourquoi le contenu
n’a pas été vu (reconnaissance désactivée ou en pause, connexion commencée avant que DENIS la voie, ou aucun paquet avec du contenu
lu) ; quand les premiers paquets ont été lus et ne correspondent à aucun protocole que DENIS connaît, elle le dit (« supposition sur le port : le contenu
ne correspond à aucun protocole que DENIS connaît »). Elle ne dit plus que l’appareil « a utilisé » l’outil, ni qui a ouvert la connexion (le port
peut être celui de l’appareil, un serveur VNC atteint depuis Internet) : son résumé se lit « *appareil* a eu du trafic sur udp/5938
avec Internet, le port que TeamViewer utilise (supposition sur le port, contenu non vu) ». Quand DENIS a lu les premiers paquets de cette
connexion et qu’ils sont **d’un autre protocole** (QUIC, TLS, SSH ...), le port ne disait rien et **aucune alerte n’est émise** et
rien n’est appris. Sur le port 5900 de VNC, il en va de même quand DENIS a vu la connexion commencer, a lu ses premiers paquets et
n’a trouvé aucune bannière RFB (le serveur VNC parle toujours en premier). Sur le port d’un outil dont la signature est une meilleure estimation
(TeamViewer 5938, RustDesk 21115 à 21117, NetSupport 5405), **aucune alerte n’est non plus émise quand les premiers paquets ont été lus
et ne sont pas ceux de l’outil**, en TCP comme en UDP : DENIS n’émet aucune alerte TeamViewer tant qu’il n’a pas reconnu TeamViewer (décision du
propriétaire de la 4.10.0). Le prix, dit clairement : la signature TeamViewer est une meilleure estimation (construite à partir de descriptions publiques,
une capture publique concorde), de sorte qu’un vrai TeamViewer dont les premiers paquets ont une autre allure est **manqué** jusqu’à ce qu’une capture en
laboratoire confirme ou corrige la signature ; il en va de même pour RustDesk et NetSupport. Une supposition sur le port reste quand aucun contenu
n’a été lu. « Aucune correspondance » ne compte que quand le programme qui a lu les paquets porte la signature : un agent antérieur à la
4.10.0 ne porte pas les signatures de la 4.10.0, son « aucune correspondance » sur ces ports (et sur celui de VNC) est donc une supposition sur le port, jamais une
alerte abandonnée ; **mettez à jour les agents** pour les contrôles de contenu des nouveaux protocoles. AnyDesk exécute TLS sur ses propres ports
(documentation de l’éditeur) : du TLS là reste une supposition sur le port, formulée « le contenu est du TLS, comme l’utilise AnyDesk ; TLS ne nomme pas
l’outil », et son entrée `recognition` porte `protocol` `tls` (avec `basis` `port`). *Ce qu’un autre protocole peut
et ne peut pas dire :* DENIS lit ensemble les premiers paquets des connexions entre les deux mêmes adresses sur le même port ; « un autre protocole » (ou « pas l’outil ») ne supprime donc la supposition sur le port que quand l’enregistrement contient **une seule** connexion.
Deux connexions sont distinguées par le port du client ou, quand c’est le même, par l’établissement TCP (4.10.1). Quand l’appareil avait plusieurs connexions vers cette adresse et ce port dans la fenêtre de 10 secondes, ou que l’enregistrement vient d’un
agent qui ne le dit pas (antérieur à la 4.10.0), l’alerte est émise comme une supposition sur le port, comme avant la 4.10.0, et formulée « supposition sur le port :
peut-être que toutes les connexions n’ont pas été lues » (`partly_read` `true` sur l’entrée `recognition`). La passerelle de NetSupport parle HTTP sur
5405 (meilleure estimation) ; une requête dont le User-Agent se trouve au-delà des 64 premiers octets reste du HTTP non chiffré, ce qui est une supposition sur le port
formulée « le contenu est du HTTP, comme l’utilise NetSupport Manager ; HTTP ne nomme pas l’outil » (`protocol` `http` sur l’entrée).
La reconnaissance par le contenu dit ce qu’étaient les premiers paquets, pas qui est à l’autre bout ; et l’absence d’alerte ne signifie pas l’absence d’accès à distance (un outil
à l’intérieur de TLS sur le port 443 n’est vu que par son nom).

*Outils autorisés :* sur la page Règles, dans les détails de cette règle (administrateurs), cochez les outils que votre organisation
utilise : leur usage n’est jamais signalé, sur aucun site. Fait partie de l’export des règles. La liste des outils y dit, pour chaque outil, comment
DENIS peut le voir (4.10 : `recognised_by`, n’importe lequel parmi `content`, `name` et `port`) et, pour un outil avec une signature de contenu,
à quel point cette signature est sûre (`content_evidence` : documenté ou meilleure estimation).

*Apprentissage :* chaque appareil apprend les outils qu’il utilise. Pendant la période d’apprentissage du site, et pendant la première
période d’apprentissage après que cette règle a vu pour la première fois le DNS passif du site (pour les noms) ou ses flux (pour les ports), chaque usage est
appris sans alerte ; une mise à jour ou l’activation du DNS passif ne signale donc pas chaque outil de support existant.
Ensuite, le premier usage d’un outil par un appareil est signalé une fois et appris. Une supposition sur le port est apprise à part (4.10.0) :
elle n’épuise pas le premier usage ; un usage ultérieur du même outil vu par le nom (ou le contenu) est donc encore signalé une fois, avec son
score complet, avec « vu auparavant comme une supposition sur le port » dans sa première raison. Un outil appris par le nom n’est jamais signalé ensuite
comme supposition sur le port. Vos outils autorisés s’appliquent à toutes les bases.

*Score :* 45 (faible) pour un poste de travail, un téléphone ou un autre appareil ; 70 (élevé) pour un serveur, un NAS, un appareil industriel ou un appareil
que vous avez placé au niveau Purdue 3 ou inférieur. Une supposition sur le port note 30 (faible) et 55 (moyen) à la place, et n’est jamais élevée à elle
seule : avec les points de poste d’ingénierie ou un poids de règle supérieur à 1, elle est plafonnée à 69. *Délai de répétition :* une alerte par appareil et par heure ; un outil vu pour la première fois pendant cette heure
n’est pas appris et est signalé une fois l’heure écoulée. Pas sur la liste des règles jamais silencieuses. Utilisez
`--rule-weight remote_access_tool=<weight>`.

Une alerte dont l’autre extrémité est sur un port à risque (VNC, tcp/5900) n’est jamais mise en sourdine : elle ne peut pas
être marquée comme normale, et une marque « C’est normal » antérieure pour cette destination ne la couvre pas. Autorisez
plutôt l’outil si votre organisation l’utilise.

*Faux positif typique :* l’outil de votre propre support sur un nouveau portable : autorisez l’outil. *À investiguer :* demandez à l’utilisateur
de l’appareil ; si personne ne l’a installé, supprimez-le et mettez fin à ses sessions.

### `dns_nxdomain_burst` : une salve de recherches aléatoires en échec *(nécessite le DNS passif)*
Un appareil obtient des réponses en échec pour **50 domaines distincts d’apparence aléatoire ou plus en dix minutes** : un logiciel malveillant à
algorithme de génération de domaines (DGA) essaie nom après nom jusqu’à ce que l’un réponde.

*Ce qui compte :* seulement les recherches qui ont échoué et n’ont renvoyé aucune adresse. L’étiquette enregistrable du domaine (`kq3hd8fjs` dans
`a.kq3hd8fjs.com`, l’étiquette à gauche de `co.uk` et semblables) doit avoir l’air fabriquée par une machine : de 8 à 63 lettres et chiffres, sans
trait d’union, une entropie de caractères élevée (au moins 0,8 x log2 de sa longueur, plafonnée à 3,2 bits), et peu de voyelles (au plus
30 % des lettres) ou des lettres mêlées à au moins deux chiffres. Chaque domaine enregistrable compte une fois ; un service d’antivirus ou de
télémétrie qui demande des noms ressemblant à des empreintes sous son propre domaine est donc un seul domaine ; une recherche avec suffixe de recherche
(`wpad.corp.example.com`) est jugée sur `example`. Les étiquettes seules (les sondes intranet aléatoires de Chrome), `.arpa`, `.local`
et les autres suffixes uniquement locaux ne sont jamais jugés, ni un appareil qui résout des noms pour d’autres.
*Apprentissage :* pendant que le site apprend, chaque appareil apprend son propre pic ; ensuite, son seuil est deux fois ce pic quand celui-ci
dépasse 50 (au plus 56 ; un appareil dont le pic appris est de 56 ou plus n’est pas jugé). *Score :* 55 (moyen). *Délai de répétition :* une alerte par appareil toutes les six heures. Pas sur la
liste des règles jamais silencieuses ; peut être mise en pause en cas de surcharge. Utilisez `--rule-weight dns_nxdomain_burst=<weight>`.
*Faux positif typique :* un produit de sécurité qui vérifie des réputations par DNS sous de nombreux domaines, ou un
serveur DNS en panne : une recherche échouée dit qu’aucune adresse n’est revenue, pas que le nom n’existe pas. *À investiguer :* les
exemples de l’alerte, et ce qui s’exécute sur l’appareil.

### `mining_pool` : minage de cryptomonnaie *(nécessite le DNS passif, ou `--flows` pour les ports)*
Un appareil **recherche un pool de minage connu** ou un site de téléchargement de mineur (2Miners, Nanopool, F2Pool, Ethermine, SupportXMR,
MoneroOcean, NiceHash, unMineable, MineXMR, HeroMiners et une trentaine d’autres, chacun avec ses sous-domaines ; la liste
est livrée avec DENIS et revue à chaque version, rien n’est récupéré pour elle), ou **parle le protocole de minage
Stratum** sur TCP 3333, 14433 ou 14444 vers un fournisseur qu’il n’avait jamais utilisé (4444 est partagé avec trop d’autres choses). Le cryptojacking
sur les serveurs, les NAS et les ordinateurs de bureau suit généralement une effraction.

*Noms :* le nom de la question ou le dernier CNAME, comparés aux limites d’étiquettes ; jugés dès la première recherche, pendant la
période d’apprentissage aussi (un appareil qui minait avant l’installation de DENIS ne doit pas être appris comme normal). Un appareil qui résout
des noms pour d’autres n’est pas jugé par le nom. Score 70 (élevé).
*Ports :* jugés une fois que ces règles ont vu les flux du site pendant une période d’apprentissage ; un fournisseur que l’appareil
utilise déjà n’est pas signalé. Score 55 (moyen) : un port est une preuve plus faible qu’un nom.
*Délai de répétition :* une alerte par appareil toutes les six heures. Pas sur la liste des règles jamais silencieuses ; peut être mise en pause en cas de surcharge. Utilisez
`--rule-weight mining_pool=<weight>`. *Faux positif typique :* vous minez exprès : marquez-le comme normal pour cet appareil.
*À investiguer :* le processus qui a établi la connexion, et comment il est arrivé là.

### `vpn_tunnel_start` : un nouveau tunnel VPN vers Internet *(nécessite `--flows`)*
Un appareil ouvre **pour la première fois** un tunnel VPN vers une adresse publique : WireGuard (UDP 51820), OpenVPN (UDP ou TCP
1194), IPsec (IKE UDP 500, NAT-T UDP 4500, ESP), L2TP (UDP 1701) ou PPTP (TCP 1723, GRE). Le trafic à l’intérieur du tunnel est
caché à DENIS et à votre pare-feu. Un flux enregistre le plus bas de ses deux ports, avec une règle pour les ports de tunnel : un
port de tunnel ne compte que comme port **du distant**. Un port source propre à un appareil qui se trouve être 1194 (les caméras et autres
gadgets émettent depuis des ports bas aléatoires) n’est pas un tunnel, pas plus qu’un service que l’appareil héberge sur un port de tunnel. Ainsi,
WireGuard est vu quand le port du distant est 51820 ou que les deux côtés l’utilisent, et plus quand seul le port propre à l’appareil est
51820. Quand les deux ports sont entre 1024 et 32767, le port du distant est pris comme port de service, sauf si l’établissement
TCP montre que l’appareil est le côté qui écoute : un SYN du distant, ou le SYN+ACK de l’appareil. Un port sur lequel l’appareil
a répondu à un SYN reste aussi son port de service pour les paquets suivants ; un client derrière un NAT de niveau opérateur qui atteint RDP
sur 3389 depuis le port source 20417 donne donc un seul flux sur 3389, pas un par port source (confirmé par des tests). UDP n’a pas
d’établissement : un service UDP qu’un appareil héberge sur 1024..32767, atteint depuis un port client inférieur à 32768, est encore enregistré sur
le port du client, et il en va de même d’une connexion TCP dont DENIS n’a pas vu l’établissement sur un port où il n’a pas vu l’appareil
répondre (le port de tunnel propre à un appareil n’est jamais pris). GRE et ESP sont reconnus **par leur numéro de protocole IP**,
ce qui fixe le type. WireGuard, OpenVPN et IKE (IPsec), et depuis la 4.10.0 L2TP (sa demande de connexion de contrôle) et
PPTP (sa demande ou sa réponse de connexion de contrôle), sont reconnus **par le contenu** de leurs premiers paquets, sur n’importe quel port
(4.10.0 : l’enregistrement de flux porte le protocole que DENIS a reconnu, voir [protocoles des connexions](connection-protocols.md)) ; un
tunnel WireGuard sur UDP 443 est un tunnel. Une correspondance de contenu note 55 / 70, comme un tunnel par numéro de protocole IP. Un point faible,
dit clairement : le message de données de WireGuard (type 4) est reconnu par quatre octets et une règle de longueur (documenté, depuis
la 4.8.0) ; un autre protocole dont les paquets commencent par `04 00 00 00` avec une longueur multiple de 16 serait donc pris pour
WireGuard sur n’importe quel port et émettrait cette alerte à 55 / 70 (non mesuré sur du trafic réel ; aucune des captures publiques du
corpus ne le fait). Toute autre correspondance repose **sur son
port seulement**, une supposition sur le port. Le résumé de l’alerte, sa première raison et chaque ligne d’élément disent laquelle, pour chaque type
(« WireGuard (par le contenu) », « WireGuard (par le port, contenu non vu) », « IPsec (par le numéro de protocole IP) » ; une correspondance de port dont les
premiers paquets ont été lus et ne correspondent à aucun protocole que DENIS connaît dit « par le port, le contenu ne correspond à aucun protocole que DENIS connaît »),
et le champ
`tunnel_basis` la donne par tunnel (`content`, `protocol_number` ou `port`), avec `basis` (la plus forte), `content_seen`
et `recognition` (une entrée par type ; `protocol_why` dit pourquoi le contenu n’a pas été vu) à côté. Un type vu de deux façons
dans une fenêtre est nommé par la plus forte (contenu, puis numéro de protocole, puis port) aux trois endroits, sa ligne d’élément
comprise ; les éléments ont une ligne par type, dans un ordre fixe, de sorte que le même trafic donne le même texte à chaque
fois. Quand DENIS a lu les premiers paquets sur un port de tunnel et qu’ils disent que ce n’est pas ce tunnel, **aucune alerte n’est émise** et
rien n’est appris : un autre protocole reconnu sur n’importe quel port de tunnel, des premiers paquets qui ne correspondent à rien sur le port de
WireGuard (chaque paquet du WireGuard standard est reconnaissable), sur l’UDP 1701 de L2TP (4.10.1 : sur son port, chaque message de L2TP
version 2, et de la version 3 sur UDP, est reconnu, même au milieu d’un tunnel), ou sur le TCP 1194 d’OpenVPN ou le TCP 1723 de PPTP après un établissement
vu. Cela vaut quand l’enregistrement porte sur une seule connexion (un port client et, depuis la 4.10.1, aucune seconde connexion ouverte depuis lui) ; avec plusieurs dans la même fenêtre, ou depuis un agent qui ne
le dit pas, l’alerte reste une supposition sur le port, formulée « par le port, peut-être que toutes les connexions n’ont pas été lues » (`partly_read`). Seul le WireGuard standard : une variante qui écrit dans les trois octets réservés après le type (meilleure estimation :
Cloudflare WARP le fait) ou utilise d’autres longueurs d’établissement ne correspond pas, elle n’émet donc rien sur UDP 51820 ; DENIS ne peut pas
distinguer une telle variante d’un autre trafic. Un message DNS bien formé n’est jamais pris pour un tunnel, quel que soit son identifiant de transaction (4.10.1 ; auparavant, une requête ordinaire pouvait émettre par hasard « OpenVPN (par le contenu) ») ; une vraie négociation OpenVPN ou WireGuard sur le port 53 en reste une. Un flux de données OpenVPN sur UDP 1194 et
ESP dans UDP 4500 ne sont pas reconnaissables, « aucune correspondance » y reste donc une supposition sur le port. « Aucune correspondance » ne compte que quand le
programme qui a lu les paquets porte la signature : un agent antérieur à la 4.10.0 n’a aucune signature L2TP ou PPTP (un agent en 4.10.0 ne connaît que le premier message L2TP), son
« aucune correspondance » sur 1723 ou 1701 est donc une supposition sur le port (mettez à jour les agents). Un type vu par le seul port
note 40 au lieu de 55 (tous les types depuis la 4.10.0 ; OpenVPN seulement avant).

*Apprentissage :* chaque appareil apprend les types de tunnel qu’il utilise : en silence pendant que le site apprend et pendant une période d’apprentissage
après que ces règles ont vu pour la première fois les flux du site. Ensuite, le premier usage d’un type par un appareil est signalé une fois et
appris. Une supposition sur le port est apprise à part (4.10.0) : un usage ultérieur du type vu par le contenu ou le numéro de protocole est encore
signalé une fois, avec « vu auparavant comme une supposition sur le port » dans sa première raison. *Score :* 55 (moyen), 40 (faible) quand chaque nouveau
type de l’alerte est une supposition sur le port ; +15 (70, élevé ; 55, moyen, pour une supposition sur le port) pour un serveur, un NAS, un gadget IoT, un appareil industriel ou un appareil que vous avez placé au
niveau Purdue 3 ou inférieur. Les 15 points en plus utilisent ce que DENIS sait de l’appareil quand la fenêtre avec le nouveau tunnel est
jugée : un appareil vu pour la première fois dont le type n’est pas encore connu note 55, et DENIS apprend souvent le type d’un nouvel appareil
un peu après ses premières trames. Quand le type devient connu après l’émission de l’alerte (dans les 24 heures,
quel que soit le délai de répétition), la **gravité de cette alerte est relevée** à ce qu’elle aurait été avec le type connu d’abord :
une seule fois, jamais abaissée, seulement tant que l’alerte est ouverte (non acquittée), avec la ligne de raison « +15 it is a server, IoT or
industrial device ... » ajoutée et une entrée « raised » dans l’historique de l’alerte (acteur `system` ; elle nomme l’appareil par son
identifiant interne, pas par son adresse matérielle ; confirmé par des tests en processus). Chaque lecteur qui retire des alertes de DENIS suit aussi ces entrées (4.9.0 ; confirmé par des tests en processus) : un
canal dont le score minimal (ou *importantes seulement*) avait laissé l’alerte de côté à 55 la reçoit une fois à 70, un canal qui avait
déjà envoyé l’alerte n’est pas prévenu à nouveau, et les copies OpenObserve, SIEM/syslog et MSP reçoivent un enregistrement de mise à jour
avec la nouvelle gravité et le nouveau score (voir [alerting](alerting.md) et [export](export.md)). La gravité relevée figure aussi dans
la console, l’API et l’historique de l’alerte. Les alertes en attente sont gardées en mémoire, de sorte qu’un redémarrage dans ces 24 heures les oublie. Un appareil au
profil de discrétion **personnel** (les téléphones ouvrent IPsec pour les appels Wi-Fi) est enregistré dans le flux silencieux à la place. Une limite
(documenté, inchangée en 4.9.0) : quand le score sans les 15 points en plus est sous le score minimal, rien n’est
enregistré, le type est tout de même appris et rien n’attend le type d’appareil, de sorte qu’un type appris plus tard n’apporte pas
d’alerte. Avec les valeurs par défaut, cela n’arrive pas (55, ou 40 pour une supposition sur le port, contre le minimum de 30) ; cela arrive avec
un poids abaissé ou un minimum relevé, par exemple un poids de 0,5 (28 sans type contre 35 avec type) ou un minimum entre 55 et
70.
*Délai de répétition :* une alerte par appareil et par heure ; un type vu pour la première fois pendant cette heure est signalé
après. Pas sur la liste des règles jamais silencieuses ; peut être mise en pause en cas de surcharge. Utilisez `--rule-weight vpn_tunnel_start=<weight>`.
*Faux positif typique :* un portable avec un nouveau VPN d’entreprise. *À investiguer :* demandez qui s’occupe de l’appareil ; supprimez le
programme ou la configuration qui a ouvert le tunnel si personne ne l’a fait exprès.

### `anonymizer_contact` : un relais de sortie Tor contacté *(nécessite `--flows` et la liste des sorties Tor)*
Un appareil parle à une adresse de **la liste des nœuds de sortie du Tor Project** (*Réglages* → **Données** → **Sources de listes de
menaces**). Tor est une question de politique, pas la preuve d’un logiciel malveillant : quelqu’un contourne peut-être un filtrage web, ou un logiciel
cache peut-être à qui il parle. **Jusqu’à la 4.3, ces résultats étaient des alertes `threat_list_match` (85, élevé, jamais silencieux).**

*Score :* 50 (moyen), +10 si l’appareil a envoyé 100 ko ou plus dans une fenêtre ; jugé dès le premier jour, comme la liste
de menaces. Une adresse qui figure aussi sur une autre liste reste un `threat_list_match`. *Délai de répétition :* une alerte par appareil toutes les six
heures, nommant jusqu’à cinq relais (un client Tor, et un service public visité via Tor, en touchent beaucoup). Pas sur la
liste des règles jamais silencieuses ; peut être mise en pause en cas de surcharge. Utilisez `--rule-weight anonymizer_contact=<weight>` (`1.7` redonne les
anciens 85).
*Mise à niveau :* tant que vous ne donnez pas à cette règle un poids, un score minimal ou une exception à elle, ceux que vous avez enregistrés pour
`threat_list_match` s’appliquent à elle, de sorte qu’une installation qui avait baissé les résultats Tor ou excepté un appareil le conserve.
*Faux positif typique :* un appareil qui héberge un service public que des utilisateurs de Tor visitent. *À investiguer :* si Tor est
autorisé sur l’appareil ; sinon, supprimez-le et bloquez Tor au pare-feu.

### `admin_spread` : des sessions d’administration se propageant à de nombreux appareils *(nécessite la comptabilisation est-ouest ou un port miroir)*
Un appareil ouvre des sessions d’administration à distance (SSH, Telnet, RDP, VNC, WinRM, ADB et SMB) vers de nombreux appareils différents en
une journée, plus qu’il ne l’a jamais fait auparavant. `lan_scan` juge deux minutes ; les opérateurs de rançongiciels et les vagues de type PsExec avancent
assez lentement pour passer dessous et sont visibles sur une journée. Mêmes preuves d’établissement TCP que `iot_initiates_admin` (seulement
les connexions dont la capture a prouvé l’initiateur) ; IPv4 et IPv6.

*Quand elle se déclenche :* le compte du jour (jour UTC) d’**appareils différents sur des protocoles autres que SMB atteint 5**, ou **10 en comptant
SMB** (le partage de fichiers est ordinaire pour les clients ; une vague SMB touche vite de nombreux appareils), **et** il dépasse de plus d’un quart
le plus grand compte des 13 jours précédents (un appareil qui en administre toujours 20 autres en demande plus de 25).
*Apprentissage :* les comptes quotidiens sont enregistrés en silence pendant que le site apprend et pendant une période d’apprentissage après que ces règles
ont vu pour la première fois des données est-ouest du site, et toujours ensuite ; rien n’est jugé avant. Un jour qui a déclenché est enregistré
comme tout autre : le lendemain, le même comportement est la nouvelle normalité. Seuls les jours ayant atteint 5 sont stockés (un octet par jour, 14
jours, dans la référence de l’appareil) ; les pairs du jour sont gardés en mémoire seulement (au plus 160 par appareil, 4 000 appareils).
*Limite :* un appareil qui en a administré 128 ou plus l’un des 13 jours précédents n’est pas jugé, parce que l’ensemble du jour
s’arrête avant qu’un quart de plus soit atteint (avant la 4.10.1, cela commençait à 32).
*Score :* 60 (moyen) ; +10 à partir de 20 appareils ; 20 de moins pour un serveur, un hyperviseur, un NAS, une baie de stockage ou une machine virtuelle,
ou un appareil étiqueté `admin-workstation`, `monitoring` ou `backup` (les outils de déploiement, de sauvegarde et de supervision le font
par conception). *Délai de répétition :* une alerte par appareil toutes les 24 heures. Pas sur la liste des règles jamais silencieuses ; peut être mise en pause en cas de surcharge. Utilisez
`--rule-weight admin_spread=<weight>`. *Faux positif typique :* un déploiement de logiciel depuis un poste de travail. *À investiguer :*
demandez à la personne qui utilise l’appareil ; si personne ne peut l’expliquer, isolez-le et vérifiez les appareils qu’il a atteints (nommés dans l’alerte).

### `new_admin_listener` : un appareil commence à proposer une administration à distance *(nécessite la comptabilisation est-ouest ou un port miroir)*
Une caméra, une imprimante, un téléviseur, un gadget domotique ou un appareil industriel de terrain (automate, RTU, variateur, capteur, contrôleur de sécurité ou de bâtiment, robot et semblables)
se met à **servir** SSH, Telnet, SMB, RDP, VNC, WinRM ou ADB à d’autres appareils : une porte dérobée, ou un accès à distance que quelqu’un
a activé. L’appareil doit avoir répondu avec des données sur une connexion dont l’établissement TCP a prouvé l’initiateur ; une connexion vers
un port fermé qui n’a attiré qu’un reset ne compte donc jamais. Les téléphones et tablettes (les applications de gestion de fichiers partagent des fichiers) et les ordinateurs,
serveurs et NAS (servir est leur travail) ne sont pas jugés. IPv4 et IPv6.

*Apprentissage :* les protocoles qu’un appareil sert sont appris (un bit chacun, dans sa référence) en silence pendant que le site apprend et
pendant une période d’apprentissage après la première vue de données est-ouest ; ensuite, la première observation d’un protocole est signalée
et apprise (reprise quand l’alerte est perdue). *Score :* 55 (moyen) ; +10 pour un appareil industriel de terrain ; +10 pour Telnet
(mots de passe en clair). *Délai de répétition :* une alerte par appareil toutes les 24 heures, classée sous l’appareil qui sert. Pas sur la
liste des règles jamais silencieuses ; peut être mise en pause en cas de surcharge. Utilisez `--rule-weight new_admin_listener=<weight>`. *Faux positif
typique :* une imprimante dont la numérisation vers un dossier ou l’administration web a été activée exprès. *À investiguer :* qui a ouvert la connexion
(nommé dans l’alerte) et si les réglages ou le micrologiciel de l’appareil ont été modifiés.

### `daily_upload_new_owner` : un gros envoi quotidien vers un nouveau fournisseur *(nécessite `--flows`)*
Un appareil qui n’est pas un serveur envoie **500 Mo ou plus en une journée** à un fournisseur (le propriétaire de l’adresse : son système
autonome, sinon son domaine, sinon son réseau) qu’il n’avait pas utilisé auparavant. Le `volume_anomaly` sur 5 minutes ne voit jamais des données qui
s’écoulent goutte à goutte dans de petites fenêtres ; leur somme sur une journée, si. Le fournisseur est celui que le passage des flux a déjà
résolu (il n’est pas recherché deux fois). IPv4 et IPv6.

*Quels fournisseurs :* un fournisseur public que l’appareil n’a pas établi (premier contact il y a moins de six heures, ou inutilisé depuis 30
jours, et non autorisé pour le profil de l’appareil ou par *Autoriser ce fournisseur*). Un total journalier commence à la première fenêtre d’au
moins 8 ko vers un tel fournisseur et dure 24 heures ; il continue de compter quand le fournisseur devient établi entre-temps. Un
appareil encore dans sa propre période d’apprentissage n’est pas jugé. *Quels appareils :* tous sauf les serveurs, hyperviseurs, stockages, NAS,
l’infrastructure réseau (routeur, pare-feu, point d’accès, passerelle VPN et semblables), l’hôte DENIS et la passerelle par défaut.
*Score :* 60 (moyen) ; +10 à partir de 2 Go ; +10 pour un appareil IoT ou industriel ; 10 de moins pour un appareil au profil
de discrétion personnel. *Délai de répétition :* une alerte par appareil et par fournisseur toutes les 24 heures. Les totaux journaliers sont en mémoire (au plus 20 000
paires (appareil, fournisseur) ; un redémarrage oublie la journée en cours). Pas sur la liste des règles jamais silencieuses ; peut être mise en pause en cas de surcharge.
Utilisez `--rule-weight daily_upload_new_owner=<weight>`. *Faux positif typique :* une nouvelle sauvegarde ou synchronisation cloud ; *Autoriser ce
fournisseur* sur l’alerte règle la question. *À investiguer :* demandez à l’utilisateur de l’appareil ; trouvez le programme qui le fait.

### `gateway_changed` : la passerelle par défaut a changé *(rien de plus n’est nécessaire)*
L’adresse matérielle de la passerelle par défaut a changé, pour de bon et sans contestation. `arp_conflict` et le maintien d’une heure
de l’inventaire empêchent un usurpateur de prendre l’adresse de la passerelle tant que le vrai routeur est vivant ; un routeur **absent depuis
plus d’une heure** cède l’adresse en silence, de même qu’un attaquant qui a attendu ou a d’abord fait tomber le routeur du
réseau. Jusqu’à la 4.3, rien n’en avertissait personne.

*Preuves et ce qui est exclu :* l’inventaire émet un signal `gateway_changed` quand une revendication non contestée de l’adresse de la
passerelle prend le drapeau de passerelle à un appareil qui l’avait, le détenteur précédent ayant été vu au cours des 14 derniers jours
et étant silencieux depuis plus d’une heure. Rien n’est signalé quand l’une des deux adresses matérielles est une adresse de routeur virtuel (VRRP,
HSRP, GLBP), quand l’un des deux appareils n’est pas au registre ou qu’ils sont sur des sites différents, ou quand DHCP dit aux clients d’utiliser
une tout autre adresse de routeur (l’adresse par laquelle le collecteur route n’est alors peut-être pas la passerelle du réseau). Le
drapeau se déplace comme il l’a toujours fait ; ceci dit seulement que c’est arrivé. *Score :* 65 (moyen) ; +10 quand les offres DHCP nomment cette adresse comme
routeur (au moins 3 offres) ; +10 quand le nouvel appareil n’est pas un équipement réseau ; 15 de moins pour le même préfixe de fabricant
que l’ancien (un remplacement à l’identique). *Délai de répétition :* une alerte par nouvel appareil tous les 7 jours, classée sous le nouvel
appareil. **Jamais silencieuse et jamais mise en pause.** Utilisez `--rule-weight gateway_changed=<weight>`. *IPv6 :* il s’agit de la passerelle par défaut
IPv4 ; le routeur IPv6 est couvert par `rogue_ra` (un nouveau routeur) et le conflit d’adresse IPv6 (un concurrent pour son
adresse). *Faux positif typique :* vous
avez remplacé le routeur. *À investiguer :* trouvez le port de commutateur ou le point d’accès du nouvel appareil ; déconnectez-le s’il n’est pas à vous.

### `rogue_dhcpv6` : un nouveau serveur DHCPv6 *(à activer avec `--ipv6`)*
Le jumeau DHCPv6 de `rogue_dhcp`, pour l’attaque **mitm6** : un appareil répond aux requêtes DHCPv6 (Advertise ou Reply depuis le port UDP 547)
et donne à chaque ordinateur Windows le serveur DNS d’un attaquant, puis relaie les connexions. Un appareil qui n’était pas serveur DHCPv6
pendant la période d’apprentissage se met à le faire. *Apprentissage :* les serveurs vus pendant que le site apprend sont les normaux, enregistrés
par site (`dhcpv6_servers`) et mémorisés à travers les redémarrages ; un nouveau serveur ensuite est signalé une fois et appris (repris
quand l’alerte est perdue). Un site sans aucun serveur DHCPv6 est là où elle est la meilleure : le premier qui apparaît est signalé.
Seul le fait que l’émetteur agit comme serveur est lu dans le paquet ; rien de ce qu’il dit d’un client n’est jamais appris (un
Reply falsifié planterait une adresse sur une victime). *Score :* 75 (élevé) ; 30 de moins pour la passerelle par défaut (un routeur sur lequel
DHCPv6 vient d’être activé). **Jamais silencieuse et jamais mise en pause.** Utilisez `--rule-weight rogue_dhcpv6=<weight>`. *À investiguer :* l’adresse MAC
et le port de commutateur dans l’alerte ; bloquez les réponses DHCPv6 venant des ports qui ne doivent pas avoir de serveur (DHCPv6 guard sur les commutateurs
administrables), ou désactivez IPv6 sur les ordinateurs qui n’en ont pas besoin.

### `lifecycle_device_seen` : un appareil perdu, volé ou retiré est sur le réseau *(rien de plus n’est nécessaire)*
Un appareil que vous avez marqué comme **perdu**, **volé** ou **retiré** au registre (le statut dans le panneau de l’appareil) est vu sur le
réseau. Jusqu’à la 4.3, ce n’était qu’un *constat* (`lost_device_online`, `retired_device_online`, trouvé quand quelqu’un ouvrait
la page) ; un portable volé qui rejoint le Wi-Fi est le moment d’agir, c’est donc désormais une alerte. Les constats restent : ils listent
l’état jusqu’à sa résolution. *Preuves :* le registre et la présence, aucun trafic n’est nécessaire. Le détecteur garde le petit ensemble
des appareils signalés (reconstruit à partir du registre au plus une fois par minute : une modification est vue en moins d’une minute) et, à son tic de 5 secondes,
regarde les appareils signalés parmi ceux que le journal du registre dit avoir écrits (un appareil que l’inventaire a enregistré parce
qu’il a été vu), et aussitôt un appareil qui vient d’être signalé. Un appareil est **vu** quand sa dernière observation date de moins de 15
minutes et est postérieure au dernier examen du registre avant que vous l’ayez marqué, de sorte qu’un appareil marqué juste après son départ est
signalé quand il revient ; une modification dans la console d’un appareil signalé n’est pas une observation. Une interface fusionnée est jugée d’après le statut de l’appareil auquel elle appartient : l’alerte est classée sous l’interface qui a été vue et le dit. *Apprentissage :* aucun, jugé dès la première minute. *Score :* 70 (élevé) pour perdu et volé,
45 pour retiré. *Délai de répétition :* une alerte par appareil toutes les 24 heures (perdu, volé) ou tous les 7 jours (retiré), portant le propriétaire et
l’emplacement du registre. Un appareil perdu ou volé n’est **jamais silencieux** et la règle n’est **jamais mise en pause** ; une alerte pour un
appareil retiré peut être baissée ou tue comme toute autre. Utilisez `--rule-weight lifecycle_device_seen=<weight>`.
*À investiguer :* pour perdu ou volé, trouvez où il est connecté, bloquez-le au commutateur ou au point d’accès et changez les
mots de passe et les clés qu’il détenait ; pour retiré, déconnectez-le et effacez-le ou changez son statut.

### `mac_flood` : une saturation de nouvelles adresses matérielles *(rien de plus n’est nécessaire)*
*Ajoutée dans la 4.4. Recommandée : activée pour une nouvelle installation ; sur une installation mise à niveau, elle arrive désactivée jusqu’à ce que vous l’activiez (page Règles, la marque « Nouveau dans 4.4.0 »).*

**Ce qu’elle détecte.** Plus de 200 nouvelles adresses matérielles (MAC) apparaissant sur une source de capture en une minute. Un outil
comme macof le fait pour remplir la table d’adresses d’un commutateur : le commutateur envoie alors chaque trame sur tous les ports, et
l’attaquant peut lire un trafic qui ne lui était pas destiné. **Ce dont elle a besoin.** Rien au-delà de la capture elle-même : l’inventaire
crée déjà un appareil pour chaque nouvelle adresse (au plus 2 000 par minute). **Ce qu’elle ne fait pas.** Elle ne voit pas le port de
commutateur (la capture ne sait pas par quel port une trame est entrée) : le compte est par source de capture ; sur un port miroir qui
transporte tout un commutateur, il compte tout le commutateur. Moins de 200 en une minute n’est pas une saturation : 150 téléphones rejoignant le
Wi-Fi d’un lieu en dix minutes ne sont pas signalés par cette règle (`new_device_burst` raconte cette histoire). Elle est silencieuse pendant que le site apprend ;
une première synchronisation de centaines d’appareils n’émet donc rien, et seuls les appareils créés dans les deux dernières minutes comptent.
*Score :* 70 (élevé). *Délai de répétition :* une alerte par site et par source de capture et par heure, classée sous l’appareil qui a franchi la
limite ; l’alerte dit combien de nouvelles adresses étaient apparues. **Jamais silencieuse et jamais mise en pause** : aucune décision « C’est normal » ni aucun profil de discrétion ne la masque, et la protection contre la surcharge ne la met jamais en pause (désactiver la règle, ou baisser son poids, reste votre choix ; un laboratoire qui démarre des centaines de machines virtuelles à la fois devrait le faire).
Utilisez `--rule-weight mac_flood=<weight>`. *Faux positif typique :* un grand groupe d’appareils qui arrivent à la fois (un laboratoire ou un
site qu’on allume, un hôte de machines virtuelles démarrant des centaines d’invités). *À investiguer :* trouvez le port ayant le plus d’adresses
apprises sur votre commutateur, débranchez l’appareil derrière lui, et activez la sécurité de port (une limite d’adresses apprises par port).

### `hostname_clone` : deux appareils revendiquent le même nom *(rien de plus n’est nécessaire)*
*Ajoutée dans la 4.4. Non recommandée par défaut (elle peut se déclencher sur un ordinateur à deux cartes réseau) : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un nouvel appareil annonce, par DHCP, DHCPv6 ou mDNS, le même nom d’hôte qu’un appareil déjà présent sur le
réseau, et les deux ont des adresses matérielles de fabricant (administrées globalement). Quelqu’un qui copie le nom d’une machine pour se faire passer pour elle
(pour capter les connexions destinées à un serveur de fichiers ou à une imprimante), ou une machine clonée et non renommée, ressemble à cela.
**Ce dont elle a besoin.** Rien au-delà de la capture : l’inventaire note les noms que les appareils annoncent et en met un en file chaque fois qu’un
nom d’appareil change. **Ce qu’elle ne fait pas.** Elle ne juge pas les adresses privées (aléatoires), les machines virtuelles (la plage d’adresses
d’un hyperviseur, ou les types machine virtuelle et hyperviseur, où les clones sont normaux), les équipements réseau (un
commutateur utilise un nom sur chaque port), un nom par défaut avec lequel de nombreux appareils sont livrés (`localhost`, `raspberrypi`, `android`, ...) ni une
paire d’appareils qui existe depuis plus de trois jours ou depuis la période d’apprentissage : une paire que le réseau a apprise reste
apprise, aussi après un redémarrage. Le nom est comparé par sa première étiquette ; `PC-01.corp.example` et `pc-01.local` sont donc un seul nom.
L’appareil établi doit avoir été vu dans la dernière heure, et les dernières observations des deux appareils doivent se situer à moins de 15 minutes l’une de l’autre (les deux revendications sont simultanées : deux cartes utilisées dans des fenêtres qui ne se chevauchaient pas ne comptent pas). Elle ne voit pas les
revendications d’appareils dont le nom ne change jamais après un redémarrage tant qu’ils ne l’annoncent pas à nouveau (le prochain renouvellement de bail).
*Score :* 45 ; 15 de plus quand l’appareil établi est un serveur, un NAS, une imprimante ou classé à criticité élevée ou critique. *Délai de répétition :* une
alerte par appareil le plus récent et par nom tous les 7 jours, classée sous l’appareil le plus récent. Elle n’est pas « jamais silencieuse » ; le disjoncteur peut la mettre en pause. Utilisez
`--rule-weight hostname_clone=<weight>`. *Fausse alerte connue :* un portable sur une station d’accueil (câble) et en Wi-Fi en même temps annonce un même nom depuis deux
adresses matérielles de fabricant et ressemble exactement à un clone quand la deuxième carte a rejoint le registre ces trois derniers jours :
marquez-le « C’est normal ». *À investiguer :* comparez les deux adresses matérielles et
les ports de commutateur ; demandez à qui possède le nom d’origine.

### `rogue_network_device` : un nouveau commutateur, routeur ou point d’accès *(rien de plus n’est nécessaire ; les commutateurs ajoutés pour SNMP montrent le port)*
*Ajoutée dans la 4.4. Non recommandée par défaut (les petits commutateurs de bureau et les points d’accès sont courants) : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un appareil qui annonce une capacité de pont, de routeur ou de point d’accès sans fil (LLDP ou CDP) apparaît là où l’on
attendait un appareil terminal : quelqu’un a branché un petit commutateur de bureau, un routeur bon marché ou un point d’accès, qui peut relier votre réseau
à un réseau non géré ou extérieur. **Ce dont elle a besoin.** Rien de plus pour le premier type de preuve : la capture elle-même, là où les
trames LLDP et CDP sont visibles (un port miroir ou le segment de l’ordinateur DENIS). Pour le second type, des commutateurs ajoutés
pour l’interrogation SNMP (Réseau, Équipements) : un nouveau voisin LLDP sur un port d’un commutateur interrogé. **Ce
qu’elle ne fait pas.** Elle ne
juge pas un commutateur qui a toujours été là (la preuve par capture ne s’applique qu’à un appareil entré au registre après
la période d’apprentissage et au cours des trois derniers jours), une liaison montante vers un autre de vos commutateurs, un port vers la racine
spanning-tree, un membre d’agrégation de liens, un trunk ou un port de gestion, un téléphone (un PC y est généralement branché ; un téléphone de bureau qui annonce pont en même temps que téléphone, comme le font les téléphones Cisco et Polycom, est un téléphone avec un port PC, pas un commutateur, sauf s’il annonce aussi une capacité de routeur ou de point d’accès) ni un hôte terminal.
Un commutateur suivi depuis moins que la période d’apprentissage n’est pas jugé (sa première interrogation liste chaque voisin). **Émise ou seulement
enregistrée.** Elle est émise sur un port que vous avez marqué **surveillé** (page Commutateurs) ou quand l’appareil annonce une capacité de **routeur** ;
sinon, l’alerte est enregistrée avec la gravité *info* et apparaît dans le journal des événements, pas dans la liste des alertes. Un voisin sur un port
non surveillé n’obtient pas d’entrée au registre à lui : quand il n’est pas au registre, l’alerte est classée sous
l’appareil du commutateur avec l’adresse matérielle du voisin à l’intérieur (quand le commutateur n’est pas non plus au registre, le journal le
dit) et `filed_under_switch` figure dans ses détails ; la console n’en propose aucune action. *Score :* 55 ; 15 de plus sur un
port surveillé ; 10 de plus pour une capacité de routeur ; 10 de plus quand des appareils terminaux avaient été appris sur ce port auparavant. *Délai de répétition :* une alerte
par appareil (capture) ou châssis (commutateur) tous les 7 jours ; un enregistrement qui n’a pas été émis a ses propres 7 jours et ne retient pas une alerte ultérieure. Elle n’est pas « jamais silencieuse » ; le disjoncteur peut la mettre en pause. Utilisez
`--rule-weight rogue_network_device=<weight>`. *Faux positif typique :* un commutateur de bureau ou un point d’accès approuvé.
*À investiguer :* le port dans l’alerte ; ce qui y est branché ; débranchez-le s’il n’est pas à vous.

### `dynamic_dns_first_use` : un nom de DNS dynamique utilisé pour la première fois *(nécessite le DNS passif)*
*Ajoutée dans la 4.4. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un serveur, un NAS, un hyperviseur, une machine virtuelle, un appareil industriel ou un poste de travail recherche pour la première fois un nom sous un
service de DNS dynamique (`my-box.duckdns.org`). Le DNS dynamique permet à n’importe qui de donner un nom gratuit à une adresse changeante ; c’est
une demeure courante des serveurs de contrôle de logiciels malveillants et des portes dérobées d’accès à distance, et un serveur d’entreprise en a rarement besoin.
**Ce dont elle a besoin.** Le DNS passif (Réglages, Capture, Interface réseau, Avancé). **La liste.** Les fournisseurs viennent d’une liste livrée avec
DENIS (`data/ddns_suffixes.json` : un petit fichier versionné avec `version`, `updated` et `suffixes` ; environ 120 fournisseurs
bien connus, actualisés à chaque version et, seulement si vous l’activez, automatiquement entre-temps : voir [Mettre à jour les listes livrées](#mettre-à-jour-les-listes-livrées) ; preuve : *meilleure estimation*, elle n’est pas complète). Un nom *sous* un suffixe listé correspond ; le
site propre du fournisseur, non, pas plus que les **hôtes de service** propres au fournisseur (4.6.0) : la vérification « quelle est mon adresse » et
les serveurs de mise à jour qu’un NAS ou un routeur interroge en tant que client du fournisseur (`checkip.dyndns.org`, `members.dyndns.org`,
`dynupdate.no-ip.com`, `www.duckdns.org`, `api.dynu.com` et 17 autres, la clé `service_hosts` du même fichier, au
plus 64 ; chacun est nommé dans la documentation propre au fournisseur ou, marqué *meilleure estimation* dans la source, dans un client de mise à jour
largement utilisé). Une recherche dont le nom de question ou la cible CNAME est un tel hôte n’est ni signalée ni apprise ; un nom à vous sous
le fournisseur (`my-box.dyndns.org`) l’est toujours. Une liste récupérée entre deux versions ne peut pas retirer ces hôtes : ceux qui sont
livrés restent. L’alerte est émise une fois par appareil : l’usage du DNS dynamique par l’appareil est appris avec sa référence, qui est enregistrée
à travers les redémarrages ; un même appareil recherchant le même nom chaque nuit donne donc une alerte, pas une par nuit (vérifié en 4.8.0
avec 15 nuits et un redémarrage chaque nuit). Les noms qu’un fabricant de NAS donne à ses propres appareils (`synology.me`, `myqnapcloud.com`) ne sont pas sur la
liste. **Ce qu’elle ne fait pas.** Elle ne juge pas les caméras, imprimantes, téléviseurs et autres appareils IoT, les téléphones, les ordinateurs à adresse
privée, ni un appareil qui résout des noms pour d’autres (un serveur DNS local : ses recherches sont celles de ses clients). Un appareil qui utilisait
le DNS dynamique pendant que le réseau apprenait (les premiers `learning_secs` après que le DNS passif a atteint DENIS pour la première fois) l’a appris : le
premier usage ensuite est signalé une fois et appris. Ce qu’un appareil a appris est enregistré avec sa référence et conservé à travers un
redémarrage (avant la 4.6.0, un appareil dont le seul fait appris était son usage du DNS dynamique le perdait à chaque redémarrage, et son usage suivant
était de nouveau signalé). Au plus 16 appareils sont jugés par fenêtre de 10 secondes (un appareil qui résout
un tel nom le refait en quelques minutes, les autres suivent donc) ; un appareil qui n’est pas jugé à cause de son type est mémorisé pendant une heure
pour ne rien coûter. *Score :* 45 ; 15 de plus sur un serveur, un NAS ou un appareil industriel.
*Délai de répétition :* une alerte par appareil (le premier usage est le seul). Elle n’est pas « jamais silencieuse » ; le disjoncteur peut la mettre en pause. Utilisez
`--rule-weight dynamic_dns_first_use=<weight>`. *Faux positif typique :* un nom d’accès à distance que quelqu’un a mis en place exprès.
*À investiguer :* ce qui sur l’appareil a demandé le nom ; bloquez-le à votre serveur DNS s’il n’est pas voulu.

### `new_domain_for_server` : un appareil peu actif recherche un nouveau domaine *(nécessite le DNS passif)*
*Ajoutée dans la 4.4. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un appareil peu actif (un serveur, un NAS, un hyperviseur, une machine virtuelle, un serveur de stockage ou de base de données, ou un appareil
industriel) recherche un domaine enregistré (`vendor.co.uk`, pas `update.vendor.co.uk`) qu’aucun appareil du site n’a recherché
auparavant. De tels appareils parlent aux mêmes quelques services pendant des années ; un nom nouveau pour tout le site est ce à quoi ressemble, vu du DNS,
le premier appel d’un logiciel malveillant ou la première étape d’un transfert de données. **Ce dont elle a besoin.** Le DNS passif. **Comment elle sait ce qui est nouveau.** DENIS
garde un ensemble borné (40 000) des domaines enregistrés qu’un appareil a recherchés ; tout ce qui a été recherché pendant que le réseau apprenait
y est. L’ensemble vit en mémoire ; après un redémarrage, un candidat est donc d’abord comparé aux noms de DNS passif enregistrés dans la
base de données (quelques vérifications par fenêtre) : un domaine que le site a déjà résolu n’est jamais signalé. **Ce qu’elle ne fait pas.** Elle ne
juge pas un appareil qui a recherché de nombreux domaines nouveaux pendant que le réseau apprenait (plus de 24 : un serveur de messagerie, un robot d’exploration : il est « bavard »
et n’est jamais jugé), un appareil plus récent au registre que la période d’apprentissage, un appareil qui résout des noms pour d’autres, les noms
uniquement locaux (`.local`, `.lan`, `.arpa`), les noms de DNS dynamique (leur propre règle) ni les recherches en échec. Les suffixes nationaux tels que `co.uk` et `or.jp` viennent d’une liste livrée des plus courants ; sous un suffixe qui n’y figure pas, et sur une plateforme cloud où chaque client a un nom sous un même domaine (`amazonaws.com`, `azurewebsites.net`), le suffixe entier compte pour un seul domaine. **Sources de temps (4.6.2).** Un appareil
qui prend son heure au NTP Pool (`pool.ntp.org`, aussi les zones de fabricant comme `0.synology.pool.ntp.org`) reçoit encore et encore un
serveur bénévole différent, et certains appareils recherchent ensuite le nom propre de ce serveur (souvent un nom inverse d’un
fournisseur d’accès ou d’un hébergeur amateur), qui est à chaque fois nouveau pour le site. Un tel nom n’est pas jugé quand l’appareil parle NTP
(le port UDP 123 est parmi les ports qu’il a appris à utiliser, d’après l’analyse du trafic) et que l’une des adresses du nom est une que le
même appareil a reçue pour un nom de pool au cours des 24 dernières heures, d’un résolveur qui répond aussi pour d’autres appareils du site
(vu dans le trafic DNS du site). Il n’est pas non plus ajouté à l’ensemble des domaines connus. Les noms de pool
eux-mêmes sont jugés comme avant, un appareil qui ne parle pas NTP est jugé comme avant, et de même un nouveau domaine d’un appareil NTP
sur une adresse qu’aucune réponse de pool n’a donnée. Après un redémarrage de DENIS, les réponses de pool sont oubliées jusqu’à ce que l’appareil recherche
à nouveau un nom de pool (*meilleure estimation :* les clients NTP le font quand ils choisissent un nouveau serveur). Constaté sur un NAS Synology (*confirmé :*
le nom recherché était membre du NTP Pool). *Score :* 45 ; 10 de plus sur un appareil
industriel. *Délai de répétition :* une alerte par appareil toutes les 24 heures ; le domaine est connu à partir de là. Elle n’est pas « jamais silencieuse » ; le disjoncteur peut la mettre en pause.
Utilisez `--rule-weight new_domain_for_server=<weight>`. *Faux positif typique :* un éditeur de logiciel ou un service cloud ajouté à un
serveur. *À investiguer :* ce qui s’exécute sur l’appareil et a pu le demander ; recherchez le domaine (qui l’a enregistré, quand).

### `upload_to_file_share` : un gros envoi vers un service de partage de fichiers *(nécessite `--flows` et le DNS passif)*
*Ajoutée dans la 4.4. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un appareil envoie 50 Mo ou plus en une journée vers un service public de partage de fichiers (Dropbox, WeTransfer, Mega et
d’autres) : la façon dont des données sont copiées à la main ou par un logiciel malveillant. **Ce dont elle a besoin.** L’analyse du trafic (`--flows`) pour le volume et
le DNS passif pour le service. **Comment elle trouve le service.** Les propres réponses DNS de l’appareil nomment l’adresse (les trois derniers noms
qu’on lui a donnés pour chaque adresse), et le nom est comparé à une liste livrée avec DENIS (`data/file_share_domains.json` : un
petit fichier versionné avec `version`, `updated` et `domains` ; environ 45 services, actualisés à chaque version et, si vous l’activez, automatiquement entre-temps ; preuve : *meilleure
estimation*, elle n’est pas complète ; les grandes suites bureautiques n’y sont pas). Un flux vers une adresse que l’appareil n’a jamais recherchée n’a pas de nom
et n’est pas jugé ; rien de nouveau n’est enregistré pour faire la jonction. **Ce qu’elle ne fait pas.** Elle ne juge pas les serveurs, hyperviseurs, stockages,
NAS et équipements réseau, l’hôte DENIS ou la passerelle par défaut, ni un appareil qui envoyait 50 Mo ou plus par jour à un tel
service pendant que le réseau apprenait (un utilisateur régulier), ni quoi que ce soit pendant que le site apprend. Le total journalier (24 heures à partir du premier
enregistrement) vit dans la même table bornée que `daily_upload_new_owner`. *Score :* 45 ; 10 de plus à 500 Mo ; 15 de plus sur un appareil IoT ou
industriel. *Délai de répétition :* une alerte par appareil et par service toutes les 24 heures. Elle n’est pas « jamais silencieuse » ; le disjoncteur peut la mettre en pause. Utilisez
`--rule-weight upload_to_file_share=<weight>`. *Faux positif typique :* un gros fichier partagé avec un client. *À investiguer :* demandez
à l’utilisateur de l’appareil ce qui a été partagé.

### `inbound_new_country` : un port d’administration atteint depuis un nouveau pays *(nécessite `--flows` sur la liaison vers Internet)*
*Ajoutée dans la 4.4. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un ordinateur d’un pays qui ne s’est pas connecté à l’appareil depuis 180 jours (la liste de 30 jours montre les pays habituels) termine un établissement vers un port de connexion,
d’administration à distance ou de VPN qu’un appareil offre à Internet (les ports d’`inbound_bruteforce`) : ce à quoi ressemblent des identifiants VPN ou de
bureau à distance volés quand ils sont utilisés depuis l’étranger. **D’où vient le pays.** Du cache d’enrichissement d’adresses que la
console remplit déjà ; la règle ne fait que lire ce cache et n’effectue **aucune recherche à elle**. Une adresse que le cache ne peut pas situer (ou
en l’absence de cache) n’est ni jugée ni apprise. Au plus 64 paires (appareil, adresse) distinctes sont lues par fenêtre. **Apprentissage.** Chaque
appareil garde jusqu’à 6 pays avec le jour de la dernière vue (dans sa référence, de sorte qu’un redémarrage n’oublie rien) ; chaque observation rafraîchit
le jour et un pays non vu pendant 30 jours quitte cette liste. Une mémoire plus longue de jusqu’à 8 codes de pays avec le jour de la dernière vue (180 jours) se trouve derrière elle : un pays sorti des six (bruit de scanners de nombreux pays) ou qui revient après une pause n’est pas nouveau tant qu’il est dans la mémoire plus longue, et un appareil dont la liste de six pays a expiré n’est pas traité comme une nouvelle exposition tant que la mémoire plus longue contient quelque chose. Un réseau dont le pays est déjà connu ne coûte plus de lecture du cache d’adresses ; les adresses de scanners connues ne peuvent donc pas épuiser les 64 lectures qu’une fenêtre permet. Ils sont appris en silence pendant que le site apprend, et toujours pour un
appareil qui ne contient encore aucun pays (une nouvelle exposition relève d’`inbound_from_public`). Ensuite, la première observation d’un
pays est signalée et apprise (reprise quand l’alerte est perdue). Les ports autorisés avec « Autoriser ce fournisseur pour cet appareil » sont exemptés. *Score :*
60. *Délai de répétition :* une alerte par appareil et par pays toutes les 24 heures. Elle n’est pas « jamais silencieuse » ; le disjoncteur peut la mettre en pause. Utilisez
`--rule-weight inbound_new_country=<weight>`. *Faux positif typique :* un collègue en voyage. *À investiguer :* qui est censé utiliser
le service ; le journal de connexion du compte.

### `slow_scan` : un balayage lent du réseau interne *(nécessite la comptabilisation est-ouest ou un port miroir)*
*Ajoutée dans la 4.4. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un appareil ouvre des connexions TCP vers 50 appareils différents ou plus en un jour UTC, alors qu’il n’en atteignait jamais
plus de 10 au cours des 14 derniers jours : la version lente d’un balayage que `lan_scan` (deux minutes) manque. **Ce dont elle a besoin.** La comptabilisation
est-ouest ou un port miroir ; seules les connexions dont l’établissement TCP a prouvé l’initiateur comptent. **Comment elle compte.** Par source et par
jour, un ensemble d’au plus 64 empreintes de seize bits des pairs (exact sous 64, « 64 ou plus » au-delà), en mémoire, au plus 4 000
sources. Le premier jour où un appareil atteint 11 pairs est écrit dans sa référence (deux octets) ; un appareil avec un tel jour parmi les 14
précédents est actif par nature et n’est pas jugé ; un outil de découverte qui s’exécutait pendant que le réseau apprenait est donc appris, et un appareil qui
balaie chaque jour est signalé une fois. **Ce qu’elle ne fait pas.** Elle ne juge pas les serveurs, hyperviseurs, stockages, NAS, machines
virtuelles, équipements réseau, l’hôte DENIS, la passerelle par défaut ni les appareils étiquetés `admin-workstation`, `monitoring` ou `backup`
(chaque exclusion est enregistrée dans « Pourquoi elle n’a pas émis » comme un type exclu), et rien pendant que le site apprend. *Score :* 55 ; 10 de plus à
64 appareils ou plus ; 10 de plus sur un appareil IoT ou industriel. *Délai de répétition :* une alerte par appareil toutes les 24 heures. Elle n’est pas « jamais silencieuse » ; le
disjoncteur peut la mettre en pause. Utilisez `--rule-weight slow_scan=<weight>`. *Faux positif typique :* un nouvel outil d’inventaire ou de sauvegarde.
*À investiguer :* ce qui s’exécute sur l’appareil.

### `cleartext_admin_use` : un protocole d’administration non chiffré utilisé *(nécessite la comptabilisation est-ouest ou un port miroir)*
*Ajoutée dans la 4.4. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un appareil ouvre une session Telnet (23), FTP (21), rlogin/rsh/rexec (512 à 514) ou VNC (5900 à 5903) vers
un autre appareil, et le serveur répond avec des données, pour la première fois depuis que le réseau a été appris. Ces protocoles envoient
les mots de passe et les données non chiffrés. Les ports ne permettent pas de distinguer un VNC non chiffré d’un VNC sur un canal chiffré ; la règle dit donc « VNC » et
n’affirme jamais qu’un mot de passe a été vu. **Apprentissage.** Lesquels des quatre un appareil a utilisés en tant que client est appris par appareil
(un bit chacun, dans sa référence), en silence pendant que le site apprend ; ensuite, le premier usage d’un protocole est signalé et appris
(repris quand l’alerte est perdue). Une connexion à laquelle le serveur n’a pas répondu, ou dont l’établissement n’a pas prouvé le client, n’est pas un
usage. *Score :* 40 ; 10 de moins quand le client est un serveur ou un appareil IoT ou industriel, ou que le serveur est industriel (les anciens équipements
sont gérés ainsi : notés plus bas, pas ignorés). *Délai de répétition :* une alerte par appareil et par protocole toutes les 24 heures. Elle n’est pas « jamais silencieuse » ; le
disjoncteur peut la mettre en pause. Utilisez `--rule-weight cleartext_admin_use=<weight>`. *Faux positif typique :* un vieil appareil qui ne parle que
Telnet. *À investiguer :* le programme qui a ouvert la connexion ; passez à SSH, SFTP ou un VNC chiffré quand c’est possible.

### `protocol_on_unusual_port` : un service connu sur un port inhabituel *(nécessite `--flows`)*
*Ajoutée dans la 4.8. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée (la marque « Nouveau dans 4.8.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un flux dont DENIS a reconnu le protocole **par le contenu** comme SSH, RDP, SMB, Telnet, FTP, MSSQL, Kerberos,
LDAP ou NFS, sur un port qui n’est pas le port habituel de ce protocole : SSH sur 2222, RDP sur 4489, Telnet sur 2323. Les ports habituels sont les
ports enregistrés (documenté) : SSH 22 et 830, RDP 3389, SMB 445 et 139, Telnet 23, FTP 21, MSSQL 1433, Kerberos 88 et 464, LDAP
389 et 3268, NFS 2049. Le port est le port de service du flux, le plus bas de ses deux ports ou le port du distant, ou le port de l’appareil quand l’établissement
TCP montre que l’appareil y écoute (voir `vpn_tunnel_start`), de sorte qu’une connexion entre deux ports élevés sans établissement
vu en nomme l’un des deux. NFS sur un port inférieur à 1024 n’est jamais jugé : un client NFS Linux se lie par défaut à un port source
réservé (`resvport`, documenté dans nfs(5)), ce port est donc très probablement celui du client, et l’enregistrement de flux
ne garde pas l’autre (un serveur NFS sur un autre port réservé n’est donc pas signalé). **Apprentissage.** Chaque appareil apprend, par protocole (un bit chacun, dans sa référence), qu’il
a été vu sur un port inhabituel : en silence pendant que le site apprend et pendant une période d’apprentissage après que ces règles ont vu ses flux pour la première fois.
Ensuite, la première fois qu’un protocole est vu sur un port inhabituel sur un appareil, il est signalé une fois et appris (repris quand
l’alerte est perdue) ; il n’est plus signalé pour cet appareil et ce protocole, quel que soit le port. *Score :* 35 (faible) ; +10 quand l’autre
extrémité est sur Internet ; +10 sur un serveur, un NAS, un appareil industriel ou un appareil au niveau Purdue 3 ou inférieur ; au plus 55 (moyen).
*Délai de répétition :* une alerte par appareil et par heure ; un protocole vu pour la première fois pendant cette heure est signalé après. Elle n’est pas « jamais silencieuse » ; le
disjoncteur peut la mettre en pause. Utilisez `--rule-weight protocol_on_unusual_port=<weight>`. L’alerte nomme l’appareil, le protocole, le port
et le port habituel, l’autre extrémité, le sens en octets dans chaque direction, et dit « reconnu par le contenu ». *Faux positif typique :* un
service qu’un administrateur a déplacé exprès, et un serveur de base de données avec une instance nommée (MSSQL choisit son propre port) ; la première
fois est la seule alerte. *À investiguer :* le programme de l’appareil qui écoute ou se connecte sur ce port.

### `cleartext_protocol_in_use` : un protocole non chiffré utilisé *(nécessite `--flows`)*
*Ajoutée dans la 4.8. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée.*

**Ce qu’elle détecte.** Un flux reconnu **par le contenu** comme Telnet, FTP, POP3, IMAP ou SMTP : des sessions qui commencent en clair, de sorte
qu’un nom, un mot de passe ou un message peuvent être lus par toute personne sur le chemin. C’est un seul constat par appareil, pas une alerte par flux : DENIS garde,
par appareil et par protocole, un petit décompte (le nombre de fenêtres de flux, la première et la dernière fois, et un exemple d’adresse et de port,
au plus 20 000 décomptes pour tout le site, les plus anciens supprimés d’abord) et une alerte par appareil toutes les 24 heures donne chaque
protocole en clair que l’appareil a utilisé depuis sa dernière alerte ; le décompte recommence alors. Le décompte est en mémoire : après un redémarrage, il
recommence. Il est compté pendant que le site apprend, mais rien n’est émis avant la fin de la période d’apprentissage. *Score :* 35 (faible) ;
+10 quand une session était avec une adresse sur Internet ; 5 de moins sur un appareil industriel ou IoT (les anciens équipements sont souvent limités à
ces protocoles ; notés plus bas, pas cachés) ; au plus 45. **SMTP seul** note 15 (25 avec une adresse sur Internet), sous
le score minimal de 30 (changé en 4.8.0) : le courrier entre serveurs sur le port 25 et la soumission sur 587 commencent en clair et sont
normalement mis à niveau avec STARTTLS, que DENIS ne peut pas voir ; un serveur de messagerie ou une imprimante qui envoie des numérisations par courrier recevrait sinon une alerte
chaque jour. SMTP est tout de même compté dans le décompte et nommé, avec son compte, dans l’alerte quand l’appareil a aussi utilisé un autre protocole
en clair ; un administrateur qui abaisse le score minimal revoit SMTP seul. *Délai de répétition :* 24 heures par appareil. Elle n’est pas « jamais silencieuse » ; le disjoncteur peut la mettre en pause. Utilisez
`--rule-weight cleartext_protocol_in_use=<weight>`.
**Ce qu’elle ne peut pas dire.** « Sans TLS » signifie que le *début* de la session était en clair : un flux que DENIS a reconnu comme FTP, POP3,
IMAP ou SMTP a commencé par la salutation propre à ce protocole, pas par un hello TLS. Une session mise à niveau ensuite (STARTTLS, AUTH
TLS) a la même allure au début, et DENIS ne peut pas voir la mise à niveau ; l’alerte le dit. **Laissé de côté pour l’instant :** SNMP v1 et v2c avec
une communauté en clair : l’enregistrement de flux porte le protocole, pas la version SNMP ; une session v3 ne peut donc pas encore être distinguée d’une
communauté en clair. *Faux positif typique :* un serveur de messagerie qui met toujours à niveau avec STARTTLS, et un vieil appareil qui ne
parle que Telnet. *À investiguer :* le programme qui a ouvert la connexion ; passez à SSH, SFTP ou à la forme chiffrée des protocoles de messagerie.
La règle `cleartext_admin_use` est la règle plus ancienne pour Telnet, FTP, rlogin et VNC **entre deux appareils locaux**, par port ; les deux ne
lisent pas le même trafic.

### `risky_protocol_to_internet` : un protocole à risque avec Internet *(nécessite `--flows`)*
*Ajoutée dans la 4.8. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée.*

**Ce qu’elle détecte.** Un flux reconnu **par le contenu** comme SMB, NFS, MSSQL, Kerberos, LDAP, RDP, SSH, Telnet ou SNMP entre un
appareil et une adresse publique. Les cinq premiers sont faits pour le réseau local et ne devraient pas traverser Internet ; RDP et SSH sont
des protocoles d’administration que des gens utilisent bel et bien depuis l’extérieur, ils notent donc plus bas. **NTP** n’est jugé que pour un appareil industriel
ou un appareil au niveau Purdue 3 ou inférieur, dont l’heure devrait venir de l’intérieur ; le NTP d’un poste de travail est normal et jamais jugé.
**Apprentissage.** La première fois seulement, par appareil et par protocole (un bit chacun, dans la référence), appris en silence pendant que le site apprend ;
ensuite, le premier usage est signalé et appris (repris quand l’alerte est perdue) ; une alerte par appareil toutes les six heures nomme
chaque nouveau protocole. *Score :* 50 pour SMB, NFS, MSSQL, Kerberos, LDAP, Telnet et SNMP ; 40 pour RDP et SSH ; 45 pour le NTP d’un
appareil industriel ; +10 sur un serveur, un NAS, un appareil industriel ou un appareil au niveau Purdue 3 ou inférieur ; au plus 60 (moyen). Un appareil
au profil de discrétion **personnel** qui n’a utilisé que SSH ou RDP est enregistré dans le flux silencieux, pas émis. Elle n’est pas « jamais silencieuse » ; le
disjoncteur peut la mettre en pause. Utilisez `--rule-weight risky_protocol_to_internet=<weight>`.
**Le SNMP entre DENIS et les équipements qu’il gère n’est jamais un constat.** L’appareil est l’hôte DENIS (son interrogateur), ou l’autre
extrémité est l’adresse d’un commutateur de votre liste SNMP (*Réglages* → commutateurs, avec ou sans port). Quand cette liste ne peut pas être lue,
un flux SNMP n’est pas jugé à ce moment-là (impossible à dire, jamais « non géré »). **Ce que l’enregistrement ne peut pas dire :** quel côté a ouvert la
connexion. Un client Internet atteignant un service que vous avez exposé exprès a la même allure que l’appareil qui sort, cette règle
peut donc nommer une fois un serveur SSH ou RDP exposé ; `inbound_from_public` est la règle du côté entrant. **Laissé
de côté pour l’instant :** DNS (reconnu par le contenu depuis la 4.11.0, mais pas jugé) et le NTP des appareils autres
que les industriels : aucun
signal clair ne dit quels autres appareils ne devraient pas utiliser les serveurs de temps ou de noms d’Internet, et la règle ne devine pas.
*Faux positif typique :* une personne travaillant à distance par RDP ou SSH, un prestataire qui gère un appareil. *À investiguer :* si la
connexion est prévue ; sinon, fermez le port au pare-feu et examinez l’appareil.

### `syslog_login_failures` : échecs de connexion signalés par syslog *(nécessite l’entrée syslog ; Expérimental)*
*Ajoutée dans la 4.8. Recommandée : elle ne fait rien tant que l’entrée syslog n’est pas activée et que l’appareil n’est pas listé comme émetteur.*

**Ce qu’elle détecte.** Au moins 10 échecs de connexion (`syslog_login_failures_count`) que les reconnaisseurs de l’entrée syslog ont lus, au plus 64,
pour un appareil en 5 minutes (`syslog_login_failures_window_min`), selon l’heure de réception de DENIS. *Score :* 55 (moyen) ; 75 (élevé)
quand une connexion réussie depuis l’une des adresses distantes en échec est signalée dans la fenêtre (l’alerte le dit) : au moins 3 échecs de cette adresse même l’ont précédée, ou, quand aucune adresse n’a échoué 3 fois, autant que la plus active en avait, ou (4.10.1) un échec d’elle quand le nom qui s’est connecté en était un que d’autres adresses avaient aussi essayé. Une ligne « message repeated N times » compte pour N échecs, au plus pour autant que l’alerte en a besoin.
*Délai de répétition :* 30 minutes par appareil. Une connexion réussie depuis l’une des adresses en échec qui est signalée après l’alerte moyenne, toujours dans la fenêtre des échecs, émet l’alerte élevée une fois (`follows_earlier_alert: true`), même pendant le délai de répétition. Les éléments contiennent les identifiants des messages (au plus 20), le compte, la première et la dernière heure de réception,
les adresses distantes (au plus 8), combien de noms d’utilisateur (`user_count` ; les noms eux-mêmes n’entrent jamais dans une alerte, ses lignes
les montrent, masqués aux jetons, au technicien MSP et aux rôles sous le réglage, comme pour la comptabilité RADIUS), le transport et l’entrée de l’émetteur, et `reported: true`. **Signalé, pas observé :** l’émetteur l’a déclaré et DENIS
ne l’a pas vu ; une ligne falsifiée ou fausse peut donc l’émettre ; elle n’est **jamais la source d’une action automatique** (les réponses des règles,
l’application automatique et Autopilot la refusent avec le code `reported_evidence` ; elle ne rend jamais la confiance d’un incident élevée, donc jamais « agir maintenant », quel que soit son poids), quel que soit le transport, certificat
client compris. Une personne peut agir à la main depuis l’alerte. Jamais à partir d’un seul échec de connexion, d’une ligne non reconnue, de la gravité syslog ou d’une
ligne liée à aucun appareil.

### `syslog_config_change` : un changement de configuration signalé par syslog *(nécessite l’entrée syslog ; Expérimental)*
*Ajoutée dans la 4.8. Non recommandée par défaut : elle est retenue jusqu’à ce qu’un administrateur l’accepte (les travaux de configuration sont souvent planifiés).*

**Ce qu’elle détecte.** Un changement de configuration que les reconnaisseurs de l’entrée syslog lisent pour un appareil (Cisco IOS `CONFIG_I` et la
ligne de commande journalisée, MikroTik, FortiGate). *Score :* 35 (faible). *Délai de répétition :* 30 minutes par appareil. L’alerte dit « un utilisateur
nommé » et par quel moyen quand la ligne le précise, jamais le nom (ses lignes le montrent, selon la même règle) et jamais la commande (elle n’est
pas enregistrée). Signalé, pas observé, et jamais la source d’une
action automatique, comme ci-dessus.

### `ai_service_first_use` : un service d’IA utilisé pour la première fois *(nécessite le DNS passif ou la capture des noms de serveur)*
*Ajoutée dans la 4.8. Non recommandée par défaut : quel appareil utilise quel service d’IA est une surveillance de personnes au travail ; la règle est donc
retenue lors d’une mise à niveau et désactivée sur une nouvelle installation jusqu’à ce qu’un administrateur l’accepte. Voir [Visibilité de l’IA](ai-visibility.md).*

**Ce qu’elle détecte.** Un appareil recherche un nom d’un service d’IA de la [liste des services d’IA](ai-visibility.md#le-catalogue)
(ChatGPT, Claude, Gemini, les API d’IA et d’autres), ou l’envoie comme nom de serveur TLS quand la capture des noms sur le réseau est
activée. Seules les lignes de la liste qui portent de l’IA uniquement comptent : un nom partagé avec d’autres usages (`ai_only: false`, comme l’hôte commun d’une suite) n’est
jamais pris pour un usage d’IA ; ajoutez une ligne à vous si vous voulez qu’un tel nom soit jugé. L’hôte DENIS n’est jamais jugé, ni les
recherches d’un serveur DNS local (ce sont celles de ses clients). **Ce qui se passe dépend de votre politique pour les services d’IA** (par service, et
facultativement par site, `PUT /api/ai-services/policy`) :

| Décision | Ce que fait la règle | Score |
|---|---|---|
| **Autorisé** | compté (appris), jamais signalé | aucun |
| **Non autorisé** | signalé une fois par appareil et par service par jour, chaque jour d’usage, aussi pendant que le site apprend | 55 (moyen) |
| **Non examiné** (par défaut) | appris en silence pendant que le site apprend (et pendant la durée d’apprentissage après la première vue du DNS passif ou des noms sur le réseau) ; ensuite, le premier usage par appareil est signalé une fois et appris | 40 (faible) |

*Délai de répétition :* 24 heures par appareil et par service. L’appareil garde au plus 32 services appris (le plus ancien part en premier).
**Éléments :** l’appareil, le service avec son éditeur et son type, les noms vus (au plus cinq), comment chacun a été vu (*nom tiré de la
propre réponse DNS de l’appareil*, *nom de serveur TLS*), la première et la dernière heure et le compte, les octets envoyés au service aujourd’hui quand
`upload_to_ai_service` les a comptés, la décision et le site, et ce que DENIS ne peut pas voir. **Aucun nom d’utilisateur** n’est mis dans l’alerte :
les alertes parviennent aux jetons d’API et au technicien MSP, à qui le réglage d’identité cache les noms ; la fenêtre de l’appareil montre l’utilisateur
selon ce réglage. Elle n’est pas « jamais silencieuse » ; le disjoncteur peut la mettre en pause. Utilisez `--rule-weight ai_service_first_use=<weight>`.
*Faux positif typique :* aucun au sens habituel : l’usage est réel, la question est de savoir s’il est approuvé. *À investiguer :* demandez à
l’utilisateur de l’appareil ; marquez le service Autorisé ou Non autorisé dans la politique.

### `upload_to_ai_service` : un gros envoi vers un service d’IA *(nécessite `--flows` et le DNS passif)*
*Ajoutée dans la 4.8. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée.*

**Ce qu’elle détecte.** Un appareil envoie **20 Mo** ou plus (`ai_upload_mb`) en une journée vers un service d’IA de la
[liste des services d’IA](ai-visibility.md). Le service est trouvé comme dans `upload_to_file_share` : les propres réponses de DNS passif de l’appareil
nomment l’adresse où le flux est allé, et ce nom est sur la liste (les lignes avec `ai_only: false` ne comptent jamais). Un flux vers une adresse
que l’appareil n’a jamais recherchée n’est pas jugé. Quand la même adresse sert plusieurs noms, **le nom le plus récent** qu’on a donné à l’appareil pour
l’adresse décide : s’il n’est pas un service d’IA (par exemple `www.googleapis.com` après `generativelanguage.googleapis.com`), les
octets ne sont pas comptés pour le service d’IA ; s’il l’est, les octets peuvent tout de même appartenir à un autre site que l’appareil a aussi utilisé (meilleure
estimation ; l’alerte montre les noms). La journée dure 24 heures à partir du premier enregistrement compté, dans
la même table journalière bornée que `daily_upload_new_owner`. **Votre politique pour les services d’IA :** un service marqué **Autorisé** n’est signalé
qu’à partir du seuil plus grand, **200 Mo** (`ai_upload_big_mb`), parce qu’un service de discussion approuvé n’est toujours pas une raison de lui envoyer
des centaines de mégaoctets ; réglez `quiet_allowed_uploads` dans la politique pour ne jamais signaler les envois vers les services autorisés. Les
seuils sont une **meilleure estimation** : mesurez l’usage normal sur votre réseau et changez-les. **Quels appareils :** les mêmes que
pour `daily_upload_new_owner` (pas les serveurs, hyperviseurs, stockages, NAS, équipements réseau, l’hôte DENIS ni la passerelle par défaut ;
un serveur qui appelle un service d’IA relève de `ai_service_from_unusual_device`). **Apprentissage :** un appareil qui a envoyé le seuil ou plus vers
un service d’IA pendant que le site apprenait est un gros utilisateur régulier et n’est pas jugé par cette règle, **sauf** pour un service que votre politique marque **Non autorisé** : celui-là est toujours jugé, pour chaque appareil et aussi pendant que le site apprend (4.10.1). *Score :* 45 (faible) ; +10 à partir de 200 Mo ;
+10 pour un service marqué Non autorisé ; +15 sur un appareil IoT ou industriel. *Délai de répétition :* 24 heures par appareil et par service. L’alerte
donne le service, les octets, quand la journée a commencé, le seuil, les noms et ce que DENIS ne peut pas voir (ce qui a été envoyé). Elle n’est pas
« jamais silencieuse » ; le disjoncteur peut la mettre en pause. Utilisez `--rule-weight upload_to_ai_service=<weight>`.
*Faux positif typique :* une personne qui envoie un long document ou un enregistrement à des fins approuvées. *À investiguer :* demandez ce
qui a été envoyé.

### `ai_service_from_unusual_device` : un service d’IA utilisé par un serveur ou un appareil industriel *(nécessite le DNS passif ou la capture des noms de serveur)*
*Ajoutée dans la 4.8. Recommandée : elle juge des appareils, pas des personnes, et se déclenche rarement.*

**Ce qu’elle détecte.** Un appareil d’un type qui a rarement une raison d’appeler un service d’IA en utilise un : un serveur, un serveur de base de données,
un hyperviseur, un système de stockage ou NAS, une caméra, une imprimante, un appareil industriel, ou un appareil que vous avez placé au niveau Purdue 3 ou
inférieur. Des logiciels malveillants ont utilisé des services d’IA comme canal de commande (un modèle d’IA à qui on demande d’écrire les commandes suivantes ; un service
d’assistant IA utilisé pour transmettre des messages). Mêmes noms et mêmes exclusions que `ai_service_first_use`. **Apprentissage :** par appareil et par service,
appris en silence pendant que le site apprend (une intégration qui existait auparavant n’est pas signalée) ; ensuite, le premier usage est
signalé une fois et appris (au plus 32 services par appareil). **Votre politique pour les services d’IA ne la fait pas taire :** Autorisé est une
décision sur des personnes utilisant un service, pas sur un serveur ou un automate qui l’appelle. Tant que cette règle s’exécute,
`ai_service_first_use` lui laisse un service non examiné d’un tel appareil (une alerte, pas deux). *Score :* 60 (moyen) ;
+15 (élevé) pour un appareil industriel ou un appareil au niveau Purdue 3 ou inférieur. **Jamais silencieuse pour les appareils industriels :** « C’est
normal » et les profils de discrétion ne la masquent jamais là. *Délai de répétition :* 24 heures par appareil et par service. Utilisez
`--rule-weight ai_service_from_unusual_device=<weight>`.
**Un proxy web explicite (4.9, meilleure estimation, à mesurer sur un site réel).** Une adresse qui a présenté **20 noms de serveur TLS différents ou plus
en 10 minutes** (comptés du premier nom au dernier, inclus) est prise pour un proxy web explicite pendant l’heure
suivante : elle envoie les ClientHello de ses utilisateurs, les noms sont donc les leurs. Pour une telle adresse, l’alerte est émise comme avant, une fois par
nom de service d’IA (pas une fois par utilisateur), et le dit : `explicit_proxy: true` dans les détails et « looks like an explicit web proxy »
dans le résumé ; le score ne change pas. Le compte est gardé en mémoire seulement (au plus 2 000 adresses de 20 noms chacune, environ
0,5 Mo) ; un redémarrage recompte donc à zéro et une adresse déjà signalée reste apprise. Seuls les noms de serveur TLS comptent (une recherche DNS
d’un résolveur local est exclue par sa propre règle).
*Faux positif typique :* une fonction d’un produit que vous avez approuvée (un serveur de documents qui résume, une caméra avec un assistant cloud).
*À investiguer :* quel programme de l’appareil a établi la connexion.

### `bittorrent_use` : BitTorrent est utilisé sur le réseau *(nécessite `--flows`)*
*Ajoutée dans la 4.11. Désactivée, même sur une nouvelle installation, jusqu’à ce que vous l’activiez sous Règles.*

**Ce qu’elle voit.** Un flux entre un appareil et une adresse sur Internet dont les premiers paquets sont du
BitTorrent : la poignée de main entre pairs, un message de la DHT, ou la première demande à un tracker UDP ([comment
il est reconnu](connection-protocols.md#bittorrent-4110)). Seul le contenu compte, sur tout port ; un numéro de port
habituel pour BitTorrent ne la déclenche jamais à lui seul. L’appareil lui-même doit avoir envoyé du BitTorrent : le
message d’accueil d’un inconnu n’est pas compté, même quand le TCP de l’appareil ou le message d’erreur d’un serveur
web y a répondu. La page Trafic montre quand même une telle connexion comme BitTorrent. Un agent doit être en 4.11.0
pour dire qui l’a envoyé.

**Ce qu’elle ne peut pas voir.** Le BitTorrent chiffré, que la plupart des programmes utilisent entre pairs quand ils
le peuvent, ressemble à des octets aléatoires et n’est jamais deviné. La DHT et les trackers ne sont pas chiffrés, un
programme qui les utilise est donc d’habitude vu quand même (meilleure estimation). L’absence d’alerte ne signifie pas
que personne n’utilise BitTorrent. Le trafic entre deux de vos propres appareils n’est pas jugé.

**Alerte.** Une par appareil en 24 heures, quel que soit le nombre de pairs, même après un redémarrage de DENIS.
*Score :* 40 (faible). Elle n’apprend rien. « C’est normal » la fait taire pour un appareil, et le disjoncteur peut la
mettre en pause. Utilisez `--rule-weight bittorrent_use=<weight>`.

**Aucune action automatique.** Savoir si BitTorrent est autorisé relève de vos règles internes. Aucune réponse de
règle et aucun niveau d’Autopilot n’agit sur cette alerte (le refus porte le code `house_rule`), quel que soit son
poids, et elle ne devient jamais partie d’un incident. Une personne peut toujours utiliser *Réagir* sur l’appareil.

*Faux positif typique :* un programme qui utilise BitTorrent pour ses propres téléchargements (images Linux, certains
jeux et outils de mise à jour). *Enquêter :* de quel programme il s’agit, et si vos règles l’autorisent.

### `quiet_target_touched` : une demande vers une cible silencieuse *(expérimental)*
*Ajoutée dans la 4.11. Non recommandée par défaut : elle est retenue jusqu’à ce qu’un administrateur l’accepte, et
elle ne fait rien avant que quelqu’un active les cibles silencieuses et en nomme une.*

[Cibles silencieuses](quiet-targets.md) explique toute la fonction.

**Ce qu’elle détecte.** Vous nommez une adresse qu’aucun appareil n’a, ou un port d’un appareil que rien ne devrait
utiliser. DENIS ne répond rien et ne change rien pour cela ; il remarque une demande. Trois choses peuvent être vues :
l’adresse a été **demandée** (une requête ARP ou une sollicitation de voisin IPv6, 40, faible), une connexion au port
a été **tentée** (50, moyen), une connexion au port a été **acceptée** (60, moyen). Le score n’atteint jamais élevé,
quel que soit le poids donné à la règle. *Délai de répétition :* au plus cinq alertes par cible et par heure, une par
expéditeur, et au plus vingt par heure en tout ; les demandes suivantes sont comptées. **Qui l’a envoyée n’est pas
connu avec certitude :** une adresse d’expéditeur peut être fixée par quiconque envoie la trame, l’alerte dit donc
quel appareil la demande a nommé, jamais que cet appareil l’a faite. C’est pourquoi elle n’est **jamais la source
d’une action automatique** (les réponses de règle et Autopilot la refusent avec le code `unattributed_evidence`), et
elle n’est jamais membre d’un incident : un incident du même appareil la montre sous *Vu aussi*, elle ne change pas
l’évaluation, et fermer l’incident ne ferme pas l’alerte. Elle est tout de même annoncée aussitôt : un canal qui
n’envoie que les alertes importantes l’envoie. Utilisez `--rule-weight quiet_target_touched=<weight>`. *Faux positif
typique :* un outil d’inventaire ou de surveillance qui cherche des appareils, ou une adresse mal tapée. *Enquêter :*
ce que faisait l’appareil nommé à ce moment, et de quel port de commutateur venait la demande.

### `llmnr_nbns_responder` : un appareil répond à des requêtes de noms pour d’autres noms *(nécessite `--flows` ; IPv4 seulement ; Expérimental)*
*Ajoutée dans la 4.4. Recommandée : sur une installation mise à niveau elle arrive désactivée avec la marque « Nouveau dans 4.4.0 » et vous l’activez avec son interrupteur ; une nouvelle installation l’a activée.*

**Ce qu’elle détecte.** Un appareil répond à des requêtes de noms LLMNR (UDP 5355) ou NetBIOS Name Service (UDP 137) pour cinq noms différents
ou plus en cinq minutes, dont aucun n’est le sien. Les ordinateurs Windows qui ne peuvent pas résoudre un nom par le DNS demandent à tout le lien et
croient la première réponse ; un outil comme Responder répond à chaque question avec sa propre adresse, de sorte que l’ordinateur qui demande lui envoie son
nom d’utilisateur et l’empreinte de son mot de passe. Un ordinateur réel ne répond que pour lui-même. **Ce dont elle a besoin.** L’analyse du trafic (`--flows`) sur un
lien qui transporte les requêtes (un port miroir, ou le segment lui-même) ; une simple capture de découverte ne voit pas ces ports. IPv4 seulement :
la forme IPv6 de LLMNR (`ff02::1:3`) n’est pas lue. **Comment elle fonctionne.** Le fil de capture ne lit que la *réponse* d’une requête de nom et
le nom pour lequel elle répond (aucune adresse, aucune charge utile n’est gardée) et garde au plus 32 noms par appareil toutes les 5 secondes ; l’inventaire
le met en file comme revendication quand le nom change. Le détecteur garde, par appareil répondeur, jusqu’à 8 empreintes des noms auxquels il a répondu dans
la fenêtre de 5 minutes, au plus 4 000 appareils. Les noms sous lesquels l’appareil est enregistré ne comptent pas. **Ce qu’elle ne fait pas.** Elle ne
juge pas l’hôte DENIS, les appareils de type contrôleur de domaine, serveur DNS, serveur DHCP ou serveur WINS (un serveur de noms répond par conception),
un appareil qui répondait déjà pour autant de noms pendant que le site apprenait (enregistré dans sa référence), ni quoi que ce soit pendant que le site
apprend (chaque exclusion est enregistrée dans « Pourquoi elle n’a pas émis »). *Score :* 75 ; 10 de plus quand les noms comprennent `wpad` ou `isatap`.
*Délai de répétition :* une alerte par appareil toutes les 24 heures. **Jamais silencieuse et jamais mise en pause** : rien d’autre que la désactivation de la règle ne la masque, et un appareil qui doit répondre pour de nombreux noms (un serveur WINS) se gère en lui donnant le type « serveur WINS ». Utilisez `--rule-weight llmnr_nbns_responder=<weight>`.
*Faux positif typique :* un serveur WINS ou un vieux serveur de fichiers qui répond pour de nombreux noms et n’était pas sur le réseau pendant que DENIS apprenait ;
donnez-lui le type « serveur WINS » ou utilisez « C’est normal ». *À investiguer :* l’appareil de l’alerte : déconnectez-le, trouvez le programme, puis
changez les mots de passe des utilisateurs actifs ces dernières heures et désactivez la résolution de noms LLMNR et NetBIOS sur vos ordinateurs (stratégie de
groupe). *Éléments :* les formats de messages sont documentés (RFC 4795, RFC 1002) ; les paquets de l’outil Responder ont été reproduits à partir de son
comportement publié, non capturés depuis un outil en fonctionnement (meilleure estimation).

### `ot_time_source_changed` : un appareil industriel prend l’heure d’une nouvelle source *(nécessite la comptabilisation est-ouest, `--flows` ou le décodeur IEC 104 ; Expérimental)*
*Ajoutée dans la 4.4. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Un appareil industriel (typé comme tel, ou reconnu par son fabricant et ses protocoles) prend l’heure d’une source qu’il
n’utilisait pas auparavant. Une horloge déplacée casse la corrélation des journaux et le sens des enregistrements de séquence d’événements. **Preuves.** Trois
types : un échange NTP (port UDP 123) entre l’appareil et un autre appareil dans les enregistrements est-ouest (la source est l’autre
appareil ; quel côté a demandé est une supposition d’après les ports, parce qu’UDP n’a pas d’établissement ; la règle juge donc le côté client de l’enregistrement
quand ce côté est industriel : meilleure estimation) ; un flux NTP de l’appareil vers une adresse hors de votre réseau (IPv4, une source par /24 ; le NTP Pool est une seule source, quel que soit le serveur qui répond, quand DENIS a vu la recherche du nom du pool par l’appareil au cours des 24 dernières heures, sinon chaque nouveau /24 est une nouvelle source ; d’après les enregistrements
de flux) ; et une commande de synchronisation d’horloge IEC 60870-5-104 (type 103) vers un poste éloigné (la station de commande qui l’a
envoyée est la source). **Apprentissage.** Par appareil, jusqu’à quatre empreintes de source (4 octets chacune) dans sa référence, apprises en silence pendant que
le site apprend et pendant la période de grâce du décodeur du protocole ; un appareil sans source apprise apprend aussi sa première en silence après
cela, parce qu’il n’y a rien à quoi comparer. Ensuite, une source absente de la liste est signalée et apprise (reprise quand
l’alerte est perdue) ; une cinquième source évince celle utilisée il y a le plus longtemps. *Score :* 45 ; 15 de plus pour une source hors de votre réseau ; 10 de plus pour un
appareil classé à criticité élevée ou critique. *Délai de répétition :* une alerte par appareil toutes les 24 heures. Sous le score minimal (une période d’apprentissage relancée),
la nouvelle source est apprise et signalée une fois, elle est donc enregistrée comme événement d’information, sans délai de répétition. Elle n’est pas « jamais silencieuse » ; le disjoncteur
peut la mettre en pause avec l’option industrielle. Utilisez `--rule-weight ot_time_source_changed=<weight>`. *Faux positif typique :* un serveur de temps remplacé ou un
nouveau maître SCADA. *À investiguer :* qui a changé le serveur de temps ; gardez la source de temps sur votre propre réseau.

### `ot_register_range` : une écriture Modbus hors des registres habituels *(nécessite les décodeurs industriels ; Expérimental)*
*Ajoutée dans la 4.4. Non recommandée par défaut : sur une installation mise à niveau elle arrive désactivée, et elle l’est aussi sur une nouvelle (la marque « Nouveau dans 4.4.0 » sur la page Règles).*

**Ce qu’elle détecte.** Une requête d’écriture Modbus/TCP vise des registres que le chemin (client, serveur, port) n’a jamais écrits pendant que DENIS
l’apprenait. **Ce qui a changé dans le décodeur.** Le décodeur Modbus lit maintenant l’adresse de début et le nombre d’une requête d’écriture
(fonctions 5, 6, 15, 16, 22 et 23) et la fenêtre de conversation les porte sous forme d’au plus quatre intervalles fusionnés (un champ de classification
de l’enregistrement de conversation ; rien d’autre de la requête n’est gardé, et une lecture n’en porte aucun). **Apprentissage.** Par chemin, jusqu’à quatre
intervalles (16 octets) en mémoire et dans le magasin de réglages (jusqu’à 10 000 chemins ; le chemin inactif le plus longtemps part après un jour quand la table est
pleine, sinon un nouveau chemin n’est pas suivi et le refus est compté), fusionnés en silence tant que le chemin n’est pas mûr. Un chemin qui n’a jamais
écrit pendant que le site apprenait apprend son premier intervalle en silence (un chemin en lecture seule qui se met à écrire relève de `ot_write_escalation`). Une
écriture qui chevauche un intervalle appris est à l’intérieur, même quand elle dépasse ; un intervalle qui ne tenait pas a été fusionné avec son
plus proche voisin, ce qui ne peut que masquer une écriture. L’intervalle est appris quand l’alerte est émise (repris quand l’alerte est
perdue). *Score :* 55 ; 10 de plus quand l’écriture est à 100 registres ou plus au-delà du plus proche appris ; 10 de plus quand l’auteur n’est pas
un poste d’ingénierie ou d’opérateur. *Délai de répétition :* une alerte par chemin toutes les 24 heures. Elle n’est pas « jamais silencieuse » ; le disjoncteur peut la mettre en pause avec
l’option industrielle. Utilisez `--rule-weight ot_register_range=<weight>`. Modbus seulement : bobines et registres partagent ici un même espace de numéros, et
les autres protocoles adressent la mémoire d’une manière qui demanderait leurs propres lecteurs. *Faux positif typique :* une nouvelle consigne après un changement de programme.
*À investiguer :* demandez à l’intégrateur ; regardez les valeurs de l’automate.

### Vos propres règles : règles IT et règles OT

Outre les règles intégrées, les administrateurs écrivent **leurs propres règles** sur la page Règles, dans la seule carte **Vos règles** (en premier sur
la page, avec un seul menu **+ Nouvelle règle** ; tant qu’il n’y en a aucune, elle propose les modèles courants ; chaque règle porte une marque *règle IT*, *règle OT*
ou *Plusieurs conditions*, et est enregistrée **activée** sauf si vous la désactivez avec **La règle est activée** dans l’éditeur). Il en
existe deux sortes. Une **règle IT** (identifiant `it_watch`) surveille quand un appareil parle à une adresse hors de vos réseaux. Une
**règle OT** (identifiant `ot_command_watch`) surveille les commandes industrielles comme l’arrêt, le démarrage ou l’écriture. (Avant la 4.1, on les appelait
des surveillances réseau et des surveillances de commandes OT. Seuls les mots ont changé : les identifiants, les réglages, les champs de l’API et
ce qui est envoyé à d’autres outils sont les mêmes, et une alerte émise avant la mise à jour garde son ancienne formulation.)

**+ Nouvelle règle IT**, **+ Nouvelle règle OT** et le menu **+ Nouvelle règle** ouvrent une même boîte de dialogue, qui modifie aussi une règle enregistrée. Elle se lit comme une phrase :

* **D’abord les modèles.** Une nouvelle règle commence sur un écran avec les cinq modèles les plus courants (un lien montre le reste),
  *Partir de zéro* et, pour les règles IT quand l’assistant de règles par IA est activé, *Décrivez-la, l’IA rédige un brouillon*. Un modèle
  ne fait que remplir la phrase ; chaque partie peut être modifiée avant l’enregistrement.
* **Une phrase qui se réécrit.** « Alerter quand chaque appareil parle à Internet sur le port 3389, 22 avec n’importe quel
  protocole, avec le score 60, au plus une fois par appareil et par adresse toutes les 30 min. » Elle reste visible pendant que vous faites défiler, et ce qui
  manque encore est marqué en rouge.
* **Trois sections numérotées :** quels appareils (ou quelle cible), ce qui se passe (ou quelle commande), puis le score, la
  fréquence de répétition et le nom. Le nom est suggéré à partir de la phrase. Les champs dont la plupart des règles n’ont pas besoin (les appareils auxquels la règle ne
  s’applique jamais, une quantité de données, un démarrage en pause) sont derrière *plus*. Sur un téléphone, une seule section est ouverte à la fois.
* **Ce que cette règle aurait fait.** Les appareils que la règle couvre en ce moment, et ce qu’elle aurait émis au cours des
  7 derniers jours. Pour une règle IT, ce nombre est une **estimation** : DENIS ne garde pas l’historique de chaque flux, seulement les destinations
  et les ports que chaque appareil a appris ; une destination à laquelle l’appareil a parlé compte donc une fois. Pour une règle OT, il est compté
  à partir des chemins industriels que DENIS a décodés, les commandes telles qu’enregistrées. Une règle enregistrée aujourd’hui ne compte qu’à partir de maintenant.
* **Les erreurs à côté du champ.** Un port qui n’est pas un nombre de 1 à 65535, une adresse qui n’est ni une adresse ni un
  réseau, un nom vide, une règle qui correspondrait à chaque flux : chacune est marquée là où elle est, et *Enregistrer la règle* reste désactivé
  (son info-bulle dit pourquoi) jusqu’à correction.
* **Annuler.** Après l’enregistrement, un message avec **Annuler** reste 20 secondes : une nouvelle règle est supprimée, une règle modifiée revient
  à ce qu’elle était. La réponse de la règle est un réglage à part : quand elle a été changée dans le même enregistrement, elle reste telle que définie, et
  le message le dit (4.10.1).

Les deux sortes sont décrites ci-dessous, avec leurs identifiants.

<a id="it_watch-your-own-network-watches-needs---flows"></a>
### `it_watch` : vos règles IT *(nécessite `--flows`)*

*Règles* → **Vos règles** (administrateurs) : soyez prévenu quand des appareils que vous choisissez parlent à des adresses ou des ports
que vous n’avez pas autorisés. Une règle IT est un ensemble de conditions ; le trafic correspond quand il remplit **toutes** les conditions définies :

* **Appareils** : pour ces appareils (un appareil, un type d’appareil, une étiquette, un réseau, un niveau Purdue, une valeur « Zone / cellule »
  du registre ou un site ; vide signifie n’importe quel appareil), et **jamais pour** ceux que vous listez (un enregistreur qui parle légitimement à
  tout). Les mêmes choix que ceux qu’offrent les membres d’une zone, avec le même sens. Un *réseau* ici est l’adresse que
  l’appareil a **maintenant** (IPv4 seulement) : si l’appareil change d’adresse, la règle suit l’appareil, pas l’ancienne adresse.
  Les exceptions (« mise en sourdine ») ne proposent qu’un appareil, un type, une étiquette ou un réseau.
  Une liste d’appareils peut aussi nommer une **zone** (une que vous avez créée dans l’onglet Zones). C’est un genre de sujet différent des
  autres : la règle **suit la zone**, de sorte qu’un appareil qui rejoint la zone (son étiquette, son champ de registre, son niveau Purdue,
  son adresse ou son type détecté change) est couvert dès lors, et un appareil qui la quitte ne l’est plus, sans aucune modification de la
  règle. Les appareils qui ne sont dans la zone que par leur adresse ou par un type d’appareil détecté comptent aussi ; l’aperçu indique
  combien. Comme une règle IT ne voit que le trafic d’un appareil vers des adresses **hors** de vos réseaux, une zone ici
  signifie « le trafic de ces appareils vers l’extérieur », jamais le trafic à l’intérieur de la zone (utilisez pour cela une politique de zone). Si la
  zone est supprimée (la console refuse d’en supprimer une qu’une règle suit, mais une sauvegarde restaurée ou une base modifiée à la main peut
  quand même le faire), la règle est **suspendue** : elle ne correspond à rien, pas même aux appareils qu’elle nomme autrement, et sa carte
  le dit, jusqu’à ce que vous en retiriez la zone ou que vous la restauriez. Une règle IT n’est jamais élargie par une zone manquante. Voir
  [Zones et politiques](segmentation.md#une-zone-comme-sujet-dune-règle).
* **Protocole** : n’importe lequel, TCP, UDP ou ICMP.
* **Ports** : n’importe lesquels, *seulement ceux-ci*, ou *tous sauf ceux-ci*.
* **Adresses** : n’importe lesquelles, *seulement celles-ci*, ou *toutes sauf celles-ci*. Une entrée est un réseau comme `10.0.5.0/24`, une adresse seule,
  ou l’un de deux mots : `public` (Internet) et `private` (le réseau local : 10/8, 172.16/12, 192.168/16, lien-local
  et 100.64/10). La multidiffusion et la diffusion ne sont ni l’un ni l’autre.
* **Quantité de données** : seulement quand au moins ce nombre de ko a transité dans une fenêtre de 10 secondes.

*Seulement* fait une liste de blocage (« alerter sur RDP ou SSH vers Internet »), *sauf* fait une liste d’autorisation pour le trafic vers des
adresses **hors** des réseaux que DENIS surveille (« un appareil ne peut atteindre Internet que sur le port 443, tout le reste
alerte »). Une règle IT ne voit jamais qu’un flux (un appareil parlant à une adresse hors des sous-réseaux surveillés) ; « les caméras
peuvent parler à l’enregistreur, rien d’autre » n’est donc **pas** cela ; quand l’enregistreur est aussi l’un des propres appareils de DENIS, ce
trafic est local à local et une règle IT ne le voit jamais du tout. Pour ce cas, utilisez plutôt une **zone ou une politique**
(onglet Zones → *politique à liste d’autorisation*), jugée sur tout le trafic observé, y compris entre vos propres appareils. La
vue **Politiques** de l’onglet Zones liste vos règles IT et OT à côté de ces politiques (en lecture seule, avec un lien vers cette page).
Des points de départ tout prêts figurent dans le formulaire (appareils parlant à Internet,
accès à distance qui franchit la frontière, tout sauf DNS/web/heure vers Internet, courrier envoyé directement depuis un appareil,
gros transferts, appareils atteignant le réseau local). L’alerte nomme la règle, l’appareil, la destination, le port
et la quantité, et porte le score que vous avez choisi (1–100). Une alerte par appareil, adresse et port par délai de répétition (1–1440
minutes). Comme les règles OT, les règles IT **se déclenchent aussi pendant la période d’apprentissage** (vous les avez demandées), et le
**poids** de la règle les pondère toutes ou, à 0, les désactive toutes. Seul ce qui sort ou entre par l’interface surveillée
est vu ; placez donc le collecteur là où se trouve le trafic. Jusqu’à 500 règles IT.

**Qui cette règle couvre-t-elle ?** Le bouton **Afficher qui est couvert** du formulaire de règle, et **Qui est couvert ?** sur chaque
règle enregistrée (administrateurs), listent les appareils concernés par la règle *en ce moment*, répartis entre ceux couverts par une zone et
ceux couverts par les autres sujets, avec les zones qu’elle nomme et combien d’appareils chacune contient ; rien n’est écrit. Il
utilise la même correspondance que le chemin des alertes ; il ne peut donc pas être en désaccord avec ce qui alertera. C’est un instantané : regardez de nouveau
après avoir changé une zone. L’alerte d’une règle qui a correspondu par une zone enregistre comment la zone s’est résolue à ce moment
(zone, révision, comment l’appareil a été placé, l’instantané de segmentation), montré dans l’alerte comme **Zone au moment de l’alerte**.

#### Cinq exemples détaillés

Chacun est une règle IT, ajoutée depuis *Règles* → **Vos règles** → **+ Nouvelle règle** → **Règle IT**. Tous nécessitent `--flows`
(l’analyse du trafic) réellement en cours ; la page vous dit clairement quand elle ne l’est pas.

1. **« Cet appareil parle-t-il à d’autres appareils du réseau alors qu’il ne devrait pas ? »** : un gadget IoT, un téléviseur connecté, un lecteur de
   badges : donnez-lui un appareil ou une étiquette, réglez **Adresses** sur *toutes sauf celles-ci* et listez `private` (le réseau local).
   Tout ce qu’il dit à Internet est ignoré ; tout appareil local qu’il atteint (un portable, un serveur, un autre gadget avec lequel il n’a
   rien à faire) alerte. Pour signaler aussi qu’il atteint Internet, ajoutez une deuxième règle IT avec **Adresses** réglé sur
   *seulement celles-ci* → `public`.
2. **Une imprimante ou un NAS qui ne devrait jamais parler qu’à une seule chose** : réglez **Appareils** sur l’imprimante, **Adresses** sur
   *toutes sauf celles-ci* et listez le seul serveur auquel il parle légitimement (`10.0.5.10`, par exemple) plus `private` s’il a aussi
   besoin du réseau local pour la découverte. Tout autre chose qu’il atteint alerte : exactement le schéma « liste d’autorisation », resserré
   sur une seule adresse au lieu de tout le LAN.
3. **Les caméras ne doivent jamais atteindre Internet** : **Appareils** : le type `camera` (ou une étiquette si vous en utilisez une à la place).
   **Adresses** : *seulement celles-ci* → `public`. C’est l’un des préréglages tout prêts, inchangé.
4. **Le réseau invité ne doit pas atteindre les serveurs internes** : **Appareils** : le sous-réseau invité comme réseau
   (`10.30.0.0/24`). **Adresses** : *seulement celles-ci* → `private`. Associez-la à des **Ports** *seulement ceux-ci* `139, 445, 3389`
   (SMB/RDP) si « atteindre le réseau interne tout court » est trop large et que seuls des services précis vous intéressent.
5. **Un poste d’administration ne devrait pas lui-même faire de l’administration à distance vers l’extérieur** : **Appareils** : ce seul
   poste de travail (ou une étiquette comme `no-outbound-admin`). **Ports** : *seulement ceux-ci* → `22, 3389, 5900`. **Adresses** : laissez
   *n’importe lesquelles* (ou restreignez à `public` si le RDP/SSH interne depuis ce poste est attendu et que seul le sortant compte). Cela attrape le
   poste lui-même utilisé pour joindre un endroit où il ne va normalement pas, et pas seulement le fait qu’on l’atteigne.

Les règles de style **sauf** (1, 2) sont celles qui valent la peine d’être apprises d’abord : au lieu de lister chaque mauvaise destination (que
vous ne pouvez pas connaître à l’avance), vous listez les *quelques bonnes* et laissez la règle attraper tout le reste.

<a id="custom_rule-your-rules-with-several-conditions"></a>
### `custom_rule` : vos règles à plusieurs conditions

Une règle IT regarde le trafic vers Internet et une règle OT les commandes industrielles, et chacune est une liste plate de
conditions qui doivent toutes être remplies. Une **règle** du second modèle (format `denis.rule/1`) peut en dire davantage, sur cinq sortes
de preuves, et est jugée de la même façon que toute règle intégrée : son effet sur les alertes passées peut être calculé avant de la changer
(*Qu’est-ce que cela changerait*), et *Pourquoi elle a alerté, et pourquoi elle ne l’a pas fait* l’explique.
Les règles de cette sorte s’écrivent sur la page Règles (**+ Nouvelle règle**, puis **Règle à plusieurs conditions**, administrateurs) ou
via l’API et le fichier de règles (ci-dessous) ; leurs alertes apparaissent comme toute autre alerte.
L’éditeur est une phrase qui est aussi le formulaire : vous choisissez quoi surveiller, ajoutez des conditions (chacune n’étant valable que pour cette sorte de
preuve) dans des groupes *tous parmi*, *l’un quelconque parmi*, *aucun parmi* ou *pas tous parmi* (un niveau de groupe dans la règle, au plus 12
conditions), et dites à quel point une correspondance est grave, à quelle fréquence elle peut se répéter et si elle ne compte que la première fois. Pendant que vous
écrivez, DENIS vérifie la règle, montre son coût (bon marché, modéré ou coûteux, en mots) et ce qu’elle aurait fait au cours des
7 derniers jours (compté pour les règles industrielles, est-ouest et de noms, estimé pour les flux et pour toute règle avec une condition sur une quantité ou sur des commandes industrielles ; pour les connexions entrantes et pour les
règles avec un comptage ou une séquence, l’aperçu n’est pas disponible). Enregistrer reste désactivé tant que la règle n’est pas valide, et un refus est dit dans une phrase.
Une nouvelle règle est **enregistrée activée** ; l’interrupteur **La règle est activée** dans la section *Ensuite* de l’éditeur l’enregistre désactivée à la place (listée, ne jugeant rien tant
que vous ne l’activez pas). Les anciennes règles IT et OT peuvent être vues dans la nouvelle forme, en lecture seule : *Afficher dans la nouvelle forme* dans les détails de leur ligne.
Les alertes de toutes ces règles sont de la seule sorte `custom_rule` ; chaque alerte nomme sa règle, et les comptes et les jugements sont
tenus par règle sous `custom_rule:<id>`. Les règles IT et OT ci-dessus sont inchangées et continuent de fonctionner comme avant ; elles peuvent être
lues dans le même modèle (`GET /api/rules/v2` les montre, en lecture seule), et leur conversion est exacte.

![L’éditeur de règle : la règle en une phrase, les conditions, et ce que la règle aurait fait sur les sept derniers jours](../../docs/img/rule-editor.png)

**Ce que lit une règle (`source`) :**

| Source | Preuve | L’appareil que concerne l’alerte (`subject`) | L’autre côté (`peer`) |
| --- | --- | --- | --- |
| `flow` | trafic d’un appareil surveillé vers une adresse hors de vos réseaux (`--flows`) | l’appareil | l’adresse distante |
| `edge` | une connexion entre deux appareils surveillés dont l’établissement TCP a prouvé le client (comptabilisation est-ouest ou un port miroir) | l’appareil qui l’a ouverte | l’appareil qui a répondu |
| `ot` | conversations industrielles décodées | l’appareil qui reçoit les commandes | l’émetteur |
| `dns` | noms qu’un appareil a recherchés (DNS passif) | l’appareil qui a demandé | (aucun) |
| `inbound` | connexions établies depuis une adresse publique vers un appareil surveillé (`--flows` sur la liaison vers Internet) | l’appareil qui a répondu | l’adresse distante |

Les **conditions** sont groupées en *tous parmi* / *l’un quelconque parmi* avec *not*, un seul niveau d’imbrication, au plus 12 conditions et 200 entrées
dans une liste. Une condition est un champ et ses valeurs :

* l’appareil : `subject` (appareils, types, étiquettes, réseaux, zones, niveaux Purdue), `subject_type`, `subject_vendor`, `criticality` ; et pour `edge` et `ot`
  l’autre appareil : `peer`, `peer_type`, `peer_vendor`, `peer_criticality`. Un appareil dont DENIS ne connaît pas le fabricant n’a
  aucun des mots d’une condition de fabricant, de sorte que *le fabricant n’est pas Siemens* est vrai pour lui aussi : ajoutez une condition sur le type
  quand de tels appareils doivent rester en dehors ;
* le trafic : `proto` (tcp, udp, icmp), `port`, `bytes_kb` (au moins), et pour `flow` et `inbound` l’adresse : `remote`
  (`private`, `public`, une adresse ou un réseau), `peer_country`, `peer_asn` ;
* le nom : `name_suffix` (un domaine et ses sous-domaines) ;
* vos listes de menaces (nouveau dans la 4.5) : `list`, pour les règles `flow` et `dns` : **la destination est sur l’une de ces listes**. Voir ci-dessous ;
* l’heure, à l’horloge du site : `days` (0 est lundi) et `hours` (des plages comme `08:00-17:00`, qui peuvent passer minuit) ;
* industriel : `ot_proto`, `ot_writes`, `ot_controls`, `ot_any_traffic`, `ot_command` (des mots d’un nom de fonction).

**La condition `list`** (4.5). Elle nomme des listes que vous avez ajoutées sous Réglages, Données, Sources de listes
de menaces, par leur **identifiant** (l’éditeur montre les noms ; renommer une
liste ne change rien à une règle). Dans une règle `flow`, elle demande si l’adresse hors de vos réseaux est sur l’une des listes
(leurs adresses et réseaux) ; dans une règle `dns`, si le nom recherché est sur l’une d’elles (le nom lui-même, ou sous un nom listé
avec *et ce qu’il contient*). Elle se combine avec toute autre condition : *l’appareil est une caméra et le port est 443 et l’adresse est sur
la liste « Acme ISAC »*, ou *le nom est sur la liste pendant les heures de bureau*. *N’est sur aucune de* est le contraire. La recherche est la même
que celle des règles de listes : aucune allocation par enregistrement, et une fenêtre émet au plus 25 alertes par règle comme pour toute règle à vous. L’alerte
dit sur quelle liste est la destination.
Une liste **supprimée ou désactivée** (ou les listes désactivées dans leur ensemble) ne peut plus rien contenir ; la condition
**n’est donc jamais remplie, et sa négation non plus** : supprimer une liste ne transforme jamais « sur la liste » en « pas sur la liste » et n’élargit jamais une règle.
L’éditeur et la page Règles le disent en mots (*la liste n’existe plus*, *est désactivée*), de même quand la liste n’est pas réglée pour
contenir ce que la règle regarde (une liste de noms interrogée sur une adresse). Une liste est l’une des listes de **votre installation** : sur un serveur à plusieurs
locataires, une règle lit les listes de son propre locataire et aucune autre, et le même identifiant de liste chez deux locataires désigne deux listes différentes.
Une règle qui utilise la condition est écrite au format `denis.rule/2` ; toute autre règle reste en `denis.rule/1` ; un fichier sans la condition
peut donc toujours être lu par la 4.4 (API : `GET /api/rules/v2` répond aussi `lists`, les listes qu’une règle peut nommer avec leur état, et `list_notes` sur une règle dont les listes ne peuvent pas fonctionner ; `POST /api/rules/v2/validate` répond `list_notes` et les mêmes phrases dans `warnings` ; les codes sont `list_missing`, `list_off` et `list_wrong_kind`)
et une console 4.4 qui rencontre une règle avec la condition la refuse avec sa phrase « faite par un DENIS plus récent »
au lieu d’abandonner la condition. Les identifiants diffèrent d’une installation à l’autre : un MSP ne peut pas envoyer une règle avec cette condition (envoyez la liste comme une
[liste gérée](msp-management.md#envoyer-des-listes-de-menaces-aux-clients) et laissez le client la choisir), et une règle importée est importée avec une note indiquant que ses
listes doivent être vérifiées.

`first_seen` fait qu’une règle n’émet que la première fois pour chaque appareil (`device`), appareil et pair (`peer`), appareil et port
(`port`) ou appareil et nom (`name`). La mémoire est dans le programme en cours d’exécution : après un redémarrage, chacune peut émettre une fois de plus.
Un pays ou un réseau est lu dans le cache d’adresses que la console remplit déjà ; une adresse que le cache ne connaît pas n’est pas
jugée (une absence n’émet jamais, même sous *not*), et aucune recherche n’est jamais envoyée pour une règle. Une règle qui nomme une zone qui
n’existe plus est suspendue, pas élargie. Au plus 25 alertes par règle et 200 en tout sont émises à partir d’une fenêtre de
preuves ; les autres sont notées comme retenues.

Une règle a un score (1 à 100, pondéré par le poids de `custom_rule` sur la page Règles) et un intervalle (1 à 1440 minutes : au
plus une alerte par appareil, pair, port et nom pendant ce temps). Son coût est indiqué comme bon marché, modéré ou coûteux selon ce
qu’elle demande ; toutes ces règles ensemble sont une seule ligne du compteur de détection, budgétées comme les règles IT et OT (50 ms par
fenêtre), et mises en pause par le réglage *Vos propres règles IT* quand elles surchargent la détection. Comme elles, une alerte d’une règle à vous
ne peut pas être masquée avec *C’est normal*, et un incident s’ouvre sur elle.

**Ce qu’une règle mémorise.** Une règle avec *seulement la première fois* mémorise ce pour quoi elle a émis (90 jours) ; l’intervalle est mémorisé
aussi. Une correspondance retenue après avoir été émise (une exception, un score minimal) n’**épuise pas**
la première fois ; la règle émet donc encore quand elle est activée.
Ce qu’une règle mémorise est lié à la règle et à sa révision : la modifier, la supprimer et la recréer
la fait démarrer avec une mémoire vierge. Une règle *follows* n’est alimentée que par des alertes réellement émises.

**Exceptions de vos propres règles.** Toutes les règles de cette sorte partagent la sorte d’alerte `custom_rule` ; une exception est donc faite pour **une**
règle sous la forme `custom_rule:<id>` (le *Ajouter une exception* de l’alerte et la page Règles le font) : elle fait taire cette règle et aucune autre. Une
exception faite auparavant sur la sorte `custom_rule` elle-même continue de fonctionner et couvre **toutes vos règles** (la liste des Exceptions
la nomme par la sorte).

**Comptages et séquences (expérimentaux, désactivés par défaut, consomment plus de mémoire).** Une règle peut attendre plus d’une correspondance :

* un **comptage** (`count: {what, min, window_minutes}`) : n’émettre que quand l’appareil a correspondu à la règle avec au moins `min`
  pairs, ports ou noms différents (`what` vaut `peers`, `ports`, `names` pour les règles de noms, ou `events` pour compter les correspondances
  elles-mêmes ; de 2 à 50 différents, jusqu’à 1 000 événements) en `window_minutes` (1 à 1440). La fenêtre commence à la
  première correspondance ; le comptage recommence après que la règle a émis et quand une fenêtre se termine. Les éléments différents sont distingués par une
  empreinte de 16 bits ; deux éléments peuvent donc être pris pour un seul (un comptage peut avoir un de moins, jamais un de trop) ;
* une **séquence** (`follows: {alert, within_minutes}`) : n’émettre que quand le même appareil avait déjà eu l’alerte nommée par
  `alert` (une sorte intégrée comme `lan_scan`, ou l’une de vos règles sous la forme `custom_rule:<id>`, `it_watch:<id>` ou
  `ot_command_watch:<id>`) au plus `within_minutes` (1 à 1440) auparavant. Seules les alertes émises par le détecteur sont
  mémorisées, et seulement celles qu’une séquence nomme ; une alerte est mémorisée à partir de la fin de l’étape de traitement qui
  l’a émise ; les preuves correspondantes doivent donc arriver dans une étape ultérieure.

Les deux sont **expérimentaux** et nécessitent le réglage **Séquences et comptages (expérimentale)** (`rule_sequences` dans
`PUT /api/rules`, administrateurs ; désactivé par défaut et ne faisant pas partie d’un fichier de règles exporté). Pourquoi un réglage : ils gardent en
mémoire un petit enregistrement pour chaque appareil qu’ils suivent. Avec le réglage **désactivé**, rien n’est alloué et les règles qui les utilisent ne font
rien (*Pourquoi elle n’a pas émis* dit « Nécessite Séquences et comptages (expérimentale), qui n’est pas activé ») ; les règles sont
tout de même enregistrées et exportées. Avec le réglage **activé**, DENIS détient au plus environ 4,4 Mo de plus : 896 appareils par règle de comptage, 25 telles règles
au plus, et 1 792 alertes mémorisées ; quand une table est pleine, les entrées qui se terminent le plus tôt sont supprimées ; une inondation
d’appareils différents ne peut donc ni l’agrandir ni remplir la table d’une autre règle. Désactiver le réglage libère la mémoire aussitôt.
Une règle avec un comptage ou une séquence ne peut pas être prévisualisée et coûte plus de points au voyant de coût.

**Stockage et API.** Chaque règle est un élément enregistré avec une révision et un historique. `GET /api/rules/v2` (toute personne
connectée) liste les règles avec leur état, leur coût et leurs alertes des 7 derniers jours, et décrit les champs et les limites ;
`POST /api/rules/v2/validate` vérifie une règle et renvoie sa forme canonique, son coût et ses avertissements ; `POST /api/rules/v2/preview`
dit ce qu’une règle aurait fait sur les 7 derniers jours de données enregistrées (compté pour `ot`, `edge` et `dns`, sauf si la règle a une condition sur une quantité ou sur des commandes, estimé pour
`flow`, indisponible pour `inbound`, dont les connexions ne sont pas enregistrées) ; `PUT` et `DELETE`
`/api/rules/v2/{id}` (administrateurs) créent, remplacent et suppriment. Les règles sont aussi dans le fichier de règles (`rules_v2`), et
l’import d’un fichier vérifie chaque règle et refuse un format plus récent. Un identifiant est un nom unique parmi les règles IT, les règles OT et celles-ci.

**Export, import et modèles.** L’unité est une règle. *Exporter les règles* (ou *Exporter* sur une ligne) écrit un fichier `denis.rules/1` qui contient
les règles et rien d’autre : ni réglages, ni exceptions, ni jeton ni mot de passe ; une zone qu’une règle nomme voyage avec son
nom. *Importer les règles* lit un tel fichier (ou un fichier de règles entier d’une version antérieure, dont seules les règles sont lues) et montre d’abord
un **plan** avec une ligne par règle : *Nouveau*, *Déjà présente, identique*, *Déjà présente, différente* (avec la révision qu’elle
remplacerait), *Conflit* (l’identifiant appartient à l’une de vos règles IT ou OT) ou *Ne peut pas être importée*, chaque refus avec sa raison : plus de 12
conditions, une liste de plus de 200 entrées, une zone ou un appareil qui n’existe pas ici (ou un numéro de zone qui désigne ici
une autre zone), plus de 25 règles avec un comptage ou une séquence, plus de 500 règles. Rien n’est changé tant que vous ne choisissez pas Importer. L’ensemble de ces règles peut lister 20 000 valeurs (adresses, ports, noms ; 4.10.1) : un enregistrement qui en ajouterait au-delà est refusé, un ensemble plus grand enregistré auparavant reste tel quel et ne peut que diminuer. Une règle qui est
déjà présente n’est **jamais remplacée sauf si vous le choisissez** (la remplacer, l’importer comme copie, ou la laisser) ; un import n’active ni ne désactive
jamais une règle existante et n’active jamais *Séquences et comptages (expérimentale)* (une règle qui en a besoin est importée et le dit).
**Chaque règle importée arrive désactivée** et rien ne s’active tout seul : vous l’activez quand vous êtes prêt. Une règle qui remplace l’une des
vôtres **garde l’état de la règle qu’elle remplace** (une règle activée reste activée ; une détection n’est donc jamais perdue à cause d’un import) ; le
plan le dit pour chaque ligne (*Arrive désactivée*, *Reste activée*) et dans une phrase sous les lignes. Une règle d’un fichier dont ce DENIS ne connaît pas la
condition (un DENIS plus récent, ou un fichier modifié à la main) est montrée comme *Cette entrée n’est pas une règle* **avec la raison en mots simples**, par exemple le
nom de la condition qu’il ne connaît pas. Les conditions sur des appareils nomment un appareil par son numéro, qui diffère dans une autre installation ; le plan avertit donc à leur sujet
et refuse un numéro qui n’existe pas ici. *Modèles* est une bibliothèque de règles toutes prêtes (versionnées `name@n`, par exemple *Bureau à
distance vers Internet*, *Un automate communique avec Internet*, *Écriture industrielle la nuit*, et, expérimental, *Des sessions d’administration se propagent,
puis un gros envoi*) : chacun ouvre l’éditeur rempli, avec un brouillon qui a des conditions et pas encore de nom à lui. Les imports et
les exports sont audités (`rules.import`, `rules.export`, identifiants seulement ; la même sélection au plus une fois par compte et par heure), et via un lien de gestion ils sont de la même classe que les autres
modifications de règles (Configure ; un essai à blanc aussi).

**Un fichier qui contient aussi des réglages (4.10.1).** *Importer depuis un fichier…* à la fin de la page Règles lit aussi un fichier avec des poids, des seuils et des
exceptions. Quand le fichier contient aussi vos propres sortes de règles, ces réglages ne sont appliqués que si vous cochez *Appliquer aussi les autres
paramètres de ce fichier* ; la case est décochée, et le plan dit combien de règles reçoivent le poids 0, combien d’exceptions arrivent
et combien d’outils d’accès à distance seraient autorisés. Jusqu’à la 4.10.0, ils étaient appliqués avec les règles.

![Les modèles : des règles toutes prêtes, chacune ouvrant l’éditeur rempli](../../docs/img/rule-templates.png)

![Le plan d’import : trois règles importables et une qui ne l’est pas, et la phrase indiquant que chaque règle importée arrive désactivée](../../docs/img/rule-import.png)

**Les règles que votre MSP envoie.** Un MSP qui gère cette installation peut envoyer un fichier `denis.rules/1` (4.4 ; voir [Gestion MSP](msp-management.md#envoyer-des-règles-aux-clients)).
C’est **désactivé par défaut** : sous Réglages, MSP, vous choisissez *Non autorisé*, *Me demander* (chaque ensemble attend un administrateur
ici, avec le plan d’import) ou *Prendre les nouvelles règles tout de suite ; elles arrivent désactivées* (nouvelles règles seulement ; tout ce qui remplacerait une règle ou
est en conflit attend toujours). Les règles arrivent dans un **groupe « Envoyée par <MSP> » à l’intérieur de la carte Vos règles**, à part des vôtres,
chacune marquée de qui l’a envoyée. Elles arrivent **désactivées** et ne s’activent jamais toutes seules. Vous pouvez activer ou désactiver
chacune, la consulter et la supprimer, et **Tout retirer** supprime tout ce qui vient d’une livraison ; l’historique de chaque règle est conservé.
Elles ne peuvent pas être modifiées sur place (exportez-en une et importez-la comme copie pour en faire la vôtre). Une règle livrée ne porte jamais de réponse ni
d’action d’application, ne nomme jamais un appareil ou un site par son numéro, et nomme ses zones par leur nom (la zone de ce nom ici est utilisée ;
aucune ou deux de ce nom entraînent un refus). La piste d’audit nomme le technicien (`rules.import` par `msp:<MSP>:<technician>`, ou
l’administrateur qui a accepté une offre).

### `segmentation_violation` : du trafic que vos zones et politiques n’autorisent pas

Les détails complets, y compris comment un appareil est placé dans une zone, sont dans [Zones et politiques](segmentation.md) ; en bref :

* Nécessite des **zones et des politiques** configurées dans l’onglet *Zones*, et (pour le trafic entre vos propres appareils)
  la **comptabilisation est-ouest** activée, puisque c’est de là que vient la plupart du trafic de cette règle. Juge chaque
  relation observée : enregistrements est-ouest, flux (local ↔ extérieur) et conversations industrielles décodées,
  contrairement à `it_watch`, qui ne voit jamais que les derniers.
* Trois causes, chacune avec son score : une politique de zone **refuser** explicite a correspondu (+70) ; une politique à **liste d’autorisation** n’a
  pas autorisé le trafic (+ le score propre à la politique, 60 par défaut) ; la valeur par défaut **refuser** à la frontière d’une zone a été
  franchie sans rien qui l’approuve (+55). +15 de plus quand le trafic était une commande d’écriture ou de contrôle décodée ;
  +10 quand la zone de l’autre côté est classée *restreinte* ; +10 quand la zone de ce côté est classée *non fiable*.
* Une politique ou une frontière de zone en **mode enregistrement** produit le même événement avec la gravité `info` : enregistré, visible dans
  Événements et dans les comptes de violations propres à la politique, jamais notifié : c’est ainsi qu’une politique fraîchement figée est essayée
  avant qu’elle ne puisse alerter qui que ce soit.
* Non supprimée par l’apprentissage (le jugement porte sur les zones de la paire, pas sur son historique, le même raisonnement que
  `ot_purdue_skip`). Délai de répétition de six heures par (client, pair, protocole, port, cause) ; une salve contre le même
  client et la même cause dans un même lot devient une seule alerte (« et N de plus ») ; après six en une heure pour un client, les
  suivantes de cette heure sont enregistrées en `info`.
* Rejoint le schéma d’incident `ot_intrusion`, et démarre son propre schéma `lateral_movement` avec un
  balayage réseau (`lan_scan`/`lan_sweep`) sur le même appareil ; voir [Incidents](incidents.md).
* `ot_purdue_skip` reste exactement telle quelle : une fois que des zones de niveaux Purdue existent, une conversation OT hors niveau peut
  déclencher les deux règles. C’est attendu, pas un doublon dû à un bogue.

## Règles industrielles (OT)
Les détails et les exemples sont dans le [guide OT](ot-guide.md). En bref :

* `ot_new_conversation` : un chemin de communication qui n’existait pas pendant l’apprentissage.
* `ot_control_command` : arrêt/démarrage, téléchargement de programme, redémarrage. Jamais supprimée par l’apprentissage.
* `ot_internet_exposure` : un **port normalement utilisé par un protocole industriel** franchissant la frontière du réseau. C’est une
  vérification du numéro de port (certains de ces ports n’offrent aucun moyen de confirmer la charge utile depuis l’extérieur) ; la formulation dit donc
  « port X (normalement Y) » au lieu d’affirmer que le trafic est ce protocole. « Franchir la frontière » signifie sortir des
  sous-réseaux surveillés, pas forcément l’Internet public : un distant public note 90 (« ne doit jamais franchir la frontière du
  réseau »), un autre réseau privé (un VLAN routé non couvert par `--mirror-subnet`, par exemple) note 50 (« passe dans
  un autre réseau interne »). MQTT et CoAP sont par conception des protocoles IoT cloud et notent 45 avec leur propre formulation
  (« un protocole IoT cloud, souvent non chiffré »), sans être traités comme du contrôle industriel. Un flux UDP sur un port industriel
  uniquement TCP (Modbus, S7, OPC UA, IEC 104, MQTT) est ignoré, car il est bien plus probablement du trafic BitTorrent DHT/pair-à-pair
  tombant par hasard sur ce numéro de port que le protocole lui-même. CoAP (UDP 5683) vers une adresse IPv6 non publique
  est ignoré, puisque les appareils Matter et Thread le parlent localement ; un pair public est jugé comme avant. Les flux IPv6 (`--ipv6`) sont jugés de la
  même façon (un distant IPv6 public note 90, un local unique 50) et partagent le même délai de répétition de six heures par
  appareil.
  *Paliers de confirmation :* un flux UDP sur un numéro de port industriel n’est qu’une **coïncidence** (le port pair-à-pair aléatoire d’une
  caméra tombant sur 3671 ou 5007), sauf si l’appareil est industriel (automate, IHM, RTU, un fabricant ICS,
  ou typé ainsi par vous) ou si le décodeur a vu ce protocole pour lui. Un tel flux note 35 (faible) et est enregistré comme
  événement discret (`port_coincidence`) pour un port élevé aléatoire ou un fournisseur que l’appareil utilise ; un premier transfert volumineux, une
  correspondance avec une liste de menaces ou un port à risque le garde émis. Les flux TCP et les appareils industriels gardent 90 / 50. Les adresses
  réservées utilisées par les logiciels de VPN et de proxy (`240.0.0.0/4`, `198.18.0.0/15`, `192.0.0.0/24`) ne sont jamais « Internet » :
  elles sont jugées comme un autre réseau interne (50). GE-SRTP (18245), PC Worx (1962) et Niagara Fox (1911) sont en
  TCP seulement, comme Modbus et S7.
  *Ports ajoutés en 4.3 :* Unitronics PCOM (TCP 20256 : les automates défigurés dans des services des eaux en 2023), Red Lion Crimson
  (TCP 789), Niagara Fox sur TLS (TCP 4911), MELSEC (TCP 5006) et la messagerie d’E/S EtherNet/IP (**UDP** 2222 seulement :
  TCP 2222 est un port SSH alternatif courant et n’est pas jugé). Chacun n’est jugé que sur son propre transport, et seulement
  pour ce constat et le facteur industriel d’`inbound_from_public` (+25) : DENIS ne décode pas ces protocoles
  et ne nomme jamais une conversation locale d’après eux. Les UDP 34962-34964 de PROFINET ne sont pas listés : ils se trouvent dans la plage
  Linux des ports clients aléatoires ; un constat reposant sur le seul port serait donc le plus souvent faux.
  *Contenu (4.10.1) :* quand DENIS a lu les premiers paquets et qu’ils sont clairement un autre protocole (SSH, HTTP et tout autre
  qu’il reconnaît par une signature documentée), le constat note 35 (faible) quel que soit le niveau ci-dessus, son texte dit
  quel est le contenu, et `tier` vaut `content_other` avec le protocole dans `content`. Les protocoles industriels ne l’abaissent
  pas, ni TLS et DTLS (ce qui circule à l’intérieur n’est pas visible), ni un enregistrement de plusieurs connexions, ni un
  contenu qui ne correspond à aucun protocole que DENIS connaît.
* `ot_purdue_skip` : deux appareils industriels parlent à travers **plus d’un niveau Purdue** (un automate directement vers un
  PC de bureau ; L1 ↔ L4, L2 ↔ L4, L3.5 ↔ L1…). Nécessite le niveau Purdue des deux appareils au registre. Score 50, +15 avec des
  commandes d’écriture ou de contrôle. Les niveaux adjacents et la DMZ (3.5) à côté du 3 ou du 4 sont acceptés. Une fois par paire toutes les six heures.
* `ot_unexpected_writer` : un **téléphone, une imprimante, une caméra, un gadget IoT ou un appareil similaire** (par type d’appareil, avec votre
  correction) envoie des commandes d’écriture ou de contrôle à un appareil industriel. Score 65, +15 pour les commandes de contrôle.
  Les portables d’ingénierie typés *ordinateur* ne sont délibérément pas jugés par cette règle.
* `ot_write_escalation` : un chemin qui **n’avait jamais fait que lire** sur un appareil industriel se met à **écrire** dessus : la façon dont une
  connexion de supervision devient une connexion de commande. Score 60, +10 pour une cible industrielle, +15 avec des commandes de
  contrôle. Jamais pendant la période d’apprentissage ; une fois par paire toutes les six heures (réglable). Quand l’alerte ne peut pas être enregistrée,
  ses écritures sont retirées, de sorte que l’écriture suivante l’émet à nouveau. Sous le score minimal (une période d’apprentissage relancée),
  la première écriture est signalée une fois et enregistrée comme événement d’information.
* `ot_goose_conflict` : le même **bloc de contrôle GOOSE** IEC 61850 (son nom `gocbRef`) est publié depuis **deux
  adresses MAC source différentes** au même moment : un éditeur usurpé ou injecté (GOOSE n’a aucune authentification
  sans IEC 62351) ou un appareil dupliqué. Score 60, +15 quand une adresse est administrée localement (inventée),
  +10 quand les deux appartiennent à des fabricants différents, +10 quand l’éditeur le plus récent est apparu dans la dernière heure. L’alerte
  est classée sous l’éditeur le **plus récent** et montre les deux adresses, leurs fabricants, les deux APPID et le
  bloc de contrôle. L’identité est le *nom* du bloc de contrôle, pas l’APPID : des APPID comme 0x0000 ou 0x0001 sont
  des valeurs par défaut de fabricant que de nombreux IED partagent. Un **doublon PRP** (la même trame sur deux LAN) porte une seule adresse source
  et constitue un seul éditeur ; les trames HSR ne sont pas décodées. Les deux éditeurs doivent avoir été entendus dans les quelque 50 dernières minutes, de sorte
  qu’un IED remplacé par un nouveau matériel n’entre pas en conflit une fois l’ancien éteint. Un bloc que les deux adresses publiaient déjà
  pendant la période d’apprentissage (et la période de grâce de mise à niveau du décodeur) est la référence du site et n’alerte
  jamais ; un redémarrage de DENIS oublie cette référence, de sorte qu’un doublon existant peut alerter une fois de plus (une exception sur
  l’alerte, ou un poids plus faible, la fait taire). La révision de configuration et le drapeau de simulation sont montrés comme preuves
  et ne sont pas notés. Une fois par éditeur plus récent toutes les six heures (réglable, partagé avec `ot_write_escalation`). Nécessite
  les trames GOOSE sur le miroir (voir le [guide OT](ot-guide.md#trafic-de-couche-2--goose-sampled-values-profinet)).
* `ot_new_function` *(4.3)* : un chemin que DENIS a **appris** (client, automate, protocole) utilise une
  **fonction industrielle qu’il n’avait jamais utilisée** auparavant : un « write multiple registers » Modbus sur un chemin qui ne faisait que lire et écrire des registres
  uniques, un nouveau service S7 ou CIP. Score 30 (faible), +25 quand la fenêtre qui l’a apportée portait aussi des écritures ou des
  commandes de contrôle (55, moyen). *Apprentissage :* un chemin n’est jugé qu’une fois que le site a dépassé sa période d’apprentissage, que le décodeur
  du protocole a dépassé sa période de grâce de mise à niveau, **et que le chemin lui-même a au moins une période d’apprentissage d’âge**
  (24 h par défaut) : un chemin apparu plus tard apprend ses propres fonctions pendant son premier jour, en silence. Un chemin qui n’a
  encore enregistré aucune fonction, un chemin chiffré et un chemin dont la liste de fonctions est pleine (32 noms) ne sont pas jugés.
  Une commande de contrôle et un téléversement de programme sur un chemin relèvent d’`ot_control_command` et d’`ot_program_upload`. Au plus
  une alerte par chemin et par heure ; une fonction utilisée pour la première fois pendant cette heure est apprise. *Faux positifs :* des fonctions de maintenance
  rares (un téléchargement annuel de recette par écritures de registres). Chaque fonction alerte une fois, puis elle est apprise.
* `ot_program_upload` *(4.3, jamais silencieuse)* : un client **copie le programme hors d’un automate** : téléversement S7comm
  (fonctions 0x1d-0x1f) ou téléversement de domaine MMS IEC 61850 (29-31). Vol de logique, ou première étape de « téléverser, modifier,
  télécharger de nouveau ». Score 70 (élevé) la première fois que ce client téléverse depuis cet automate, 45 quand il l’a déjà fait ou
  pendant la période d’apprentissage. Une fois par client, automate et protocole et par heure. *Faux positifs :* un logiciel
  d’ingénierie comparant le programme en ligne et hors ligne (« compare », « upload to project ») ou un outil de sauvegarde ; après la
  première alerte, un tel poste note 45. Les téléversements S7comm-plus (S7-1200/1500 avec TIA Portal) ne sont pas vus : le téléversement de ce
  protocole ne se distingue pas des lectures.
* `ot_concurrent_masters` *(4.3, jamais silencieuse)* : **deux clients différents écrivent sur (ou commandent) le même appareil
  industriel en moins de dix minutes**, et au moins l’un d’eux n’en est pas un **rédacteur établi** (un client dont le chemin vers
  l’appareil écrivait auparavant et a au moins une période d’apprentissage). Un maître pirate écrivant à côté du vrai SCADA
  ressemble exactement à cela. Score 65, +15 avec des commandes de contrôle. Deux rédacteurs établis (une paire SCADA redondante, deux
  postes d’opérateur) n’alertent jamais ; rien n’est émis pendant que le site apprend. Une fois par appareil et par paire de rédacteurs
  toutes les six heures. Au plus 20 000 appareils et 4 rédacteurs récents par appareil sont mémorisés. *Faux positifs :* un second
  poste d’opérateur ou portable d’ingénierie ajouté exprès : il alerte pendant son premier jour, puis il est établi.
* `ot_identity_changed` *(4.3, jamais silencieuse)* : un appareil industriel **annonce une autre révision de micrologiciel,
  un autre numéro de série, produit ou fabricant** qu’avant, dans sa propre réponse d’identification : ListIdentity EtherNet/IP,
  Identify MMS IEC 61850, I&M0 PROFINET, identification d’appareil Modbus (fonction 43/14, gardée par identifiant d’unité, de sorte qu’une passerelle
  répondant pour plusieurs appareils série n’est jamais « un appareil qui change »). Score 65 pour une nouvelle révision, 75 pour un autre
  numéro de série, produit, numéro de commande ou fabricant (un autre appareil physique répond), +10 quand plus d’un champ
  a changé. Seule compte une réponse dans une trame qui n’a pas traversé de routeur (une trame routée porte la MAC du routeur).
  La première réponse qu’un appareil donne est apprise, pas jugée ; rien n’est émis pendant que le site apprend ou que le
  décodeur est dans sa période de grâce. Une fois par appareil et par champ et par jour ; un appareil qui répond avec deux valeurs à tour de rôle est
  signalé au plus une fois toutes les cinq minutes par le collecteur. *Faux positifs :* mises à jour de micrologiciel planifiées et remplacements
  d’appareils. Les identités S7comm (SZL) et BACnet ne sont pas jugées.
* `ot_recon` *(4.3)* : un appareil **demande aux appareils industriels qui ils sont** : la lecture d’identification d’appareil Modbus (43) ou
  le rapport d’identifiant de serveur (17), la requête ListIdentity EtherNet/IP, Who-Is ou Who-Has BACnet, la requête Identify MMS,
  la découverte OPC UA, ou une lecture de liste d’état système (SZL) Siemens S7. Score 65 quand il interroge **cinq appareils industriels
  ou plus en dix minutes**, +10 quand il a commencé à identifier des appareils dans la dernière heure ; 45 pour la **première
  demande d’identification** d’un appareil qui n’en avait jamais envoyé. *Apprentissage :* les appareils qui en ont identifié d’autres pendant
  la période d’apprentissage (et un appareil qui a commencé à le faire pendant que le décodeur de son protocole était dans sa période de grâce) sont
  des découvreurs appris pendant leur première période d’apprentissage, avec le plus grand nombre d’appareils qu’ils ont interrogés en dix
  minutes ; ensuite, un découvreur appris n’alerte que quand il interroge plus d’appareils que cela (un serveur SCADA ou un
  outil d’inventaire des actifs garde ses balayages habituels silencieux). Un appareil qui se met à identifier après la période d’apprentissage
  est jugé aussitôt. Classé sous l’appareil qui interroge. Une fois par appareil et par heure. *Limites :* une requête diffusée (Who-Is
  BACnet à tout le segment, une diffusion ListIdentity) n’est pas une conversation et n’est pas vue ; au plus 16 appareils par
  client et dix minutes, 10 000 clients et 10 000 découvreurs sont mémorisés. *Faux positifs :* un outil d’inventaire
  ou un nouveau serveur SCADA : ajoutez une exception de règle pour lui.
* `ot_cross_cell` *(4.3)* : une **commande d’écriture ou de contrôle entre deux appareils dont les valeurs « Zone / cellule » au registre
  diffèrent** (comparées après suppression des espaces et sans tenir compte de la casse), quand aucune politique de zone ne décide de la paire : une paire qu’une règle de zone autorise
  ou refuse relève de `segmentation_violation`. Score 55, +15 avec des commandes de contrôle. *Apprentissage :* rien n’est émis
  pendant que le site apprend, et un chemin qui écrivait auparavant et a au moins une période d’apprentissage est appris (une
  IHM centrale qui sert deux lignes) ; seul un nouveau rédacteur inter-cellules alerte. Nécessite que la cellule soit renseignée pour les deux
  appareils. Une fois par paire toutes les six heures.
* `ot_new_protocol` *(4.3)* : un appareil industriel **sert ou parle un protocole qu’il n’avait jamais utilisé** : un nouveau protocole
  industriel dans ses conversations décodées (un automate qui se met à répondre en Modbus à côté de S7), ou un service informatique dans le
  trafic est-ouest (FTP, SSH, Telnet, HTTP(S), SMB, RDP, VNC, SNMP, TFTP, WinRM, MS-RPC, TeamViewer, AnyDesk,
  RustDesk ; nécessite la comptabilisation est-ouest ou un miroir). Score 50, +15 quand le nouveau service qu’il sert est un service
  d’administration à distance. *Apprentissage :* par appareil, les protocoles industriels sont appris pendant une période d’apprentissage
  à partir de la première conversation que cette règle voit (les conversations enregistrées avant une mise à niveau comptent comme apprises), les services
  informatiques pendant une période d’apprentissage à partir du premier enregistrement est-ouest ; le site et le décodeur du protocole doivent avoir dépassé
  leurs périodes d’apprentissage et de grâce. Chaque (appareil, servi ou parlé, protocole) alerte une fois puis est appris. Classé
  sous l’appareil. *Faux positifs :* une mise à jour de micrologiciel qui ajoute une interface web. Au plus 20 000 appareils.
* `ot_remote_access_path` *(4.3)* : **RDP, VNC, TeamViewer, AnyDesk ou RustDesk atteint un appareil d’une cellule de commande** :
  en est-ouest, d’un appareil au niveau Purdue 4 ou supérieur vers un appareil au niveau 2 ou inférieur (score 70 ; les deux niveaux doivent être au
  registre), ou une connexion depuis Internet dont l’établissement s’est terminé vers un appareil au niveau 2 ou inférieur, ou vers un
  appareil industriel sans niveau (score 80). L’une ou l’autre famille d’adresses. Pas d’apprentissage (elle porte sur la paire et les
  niveaux, comme `ot_purdue_skip`) ; une fois par cible, source (un IPv4 /24, un IPv6 /48 ou le client) et port toutes les six
  heures. *Sur quoi elle repose (4.10.0) :* le champ `basis` et le résumé le disent. Une connexion depuis Internet est
  jugée avec l’enregistrement de flux de la même connexion : RDP ou VNC dont les premiers paquets sont du RDP ou du VNC est « reconnu par le
  contenu » (`basis` `content`, `protocol` `rdp` ou `vnc` ; TeamViewer et RustDesk par leurs signatures de meilleure estimation :
  `content_best_guess`). Une connexion dont le contenu est RDP ou VNC compte **sur n’importe quel port**, pas seulement sur celui de l’outil,
  et le contenu nomme l’outil avant que le port ne le fasse (VNC sur le port 3389 est signalé comme VNC) ; `port` est alors le port
  que la connexion a utilisé. Une signature de meilleure estimation (TeamViewer, RustDesk) ne compte que sur le port propre à cet outil : une meilleure estimation
  à elle seule n’émet jamais cette alerte élevée. Quand les premiers paquets de cette seule connexion ont été lus et sont d’un autre protocole, **aucune alerte** n’est émise
  (`inbound_from_public` signale toujours la connexion) ; de même quand les premiers paquets sur le port de TeamViewer ou de RustDesk
  ont été lus et ne sont pas ceux de l’outil (DENIS n’émet aucune alerte TeamViewer tant qu’il n’a pas reconnu TeamViewer ; un vrai
  TeamViewer dont les premiers paquets diffèrent de la signature de meilleure estimation est manqué jusqu’à ce qu’une capture en laboratoire le
  confirme). Du TLS sur le 3389 de RDP (RDP avec sécurité TLS, ou une fenêtre ultérieure d’une telle connexion) et sur les ports d’AnyDesk, et du HTTP
  sur le port WebSocket 21118 de RustDesk, sont des suppositions sur le port qui disent que le contenu est du TLS ou du HTTP (`protocol` `tls` ou `http`).
  Sinon, aussi quand l’enregistrement peut contenir plus d’une connexion (`partly_read`), quand les premiers paquets sur 3389 ou 5900 ont été lus et ne correspondent à rien (une demande de connexion
  vide d’un scanner n’est pas décidée comme RDP et ressemble tout de même à une tentative RDP), quand le programme qui les a lus ne porte pas
  la signature (un agent antérieur à la 4.10.0 : mettez à jour les agents), et toujours pour le trafic est-ouest (DENIS ne lit pas
  son contenu), l’alerte est une supposition sur le port : le score reste 70 / 80 et le résumé se termine par « (supposition sur le port) ». *Faux positifs :* une session d’assistance d’un fournisseur par un chemin approuvé : ajoutez une
  exception de règle.
* `ot_write_rate` *(4.3)* : un chemin **écrit plus de cinq fois sa plus grande heure des 14 derniers jours**, et au moins
  100 fois dans l’heure d’horloge. Score 55, +10 à plus de 20 fois (et au moins 500). *Apprentissage :* par chemin, le
  plus grand nombre d’écritures en une heure d’horloge de chacun des 14 derniers jours ; un chemin est jugé une fois que cette règle le connaît
  depuis une période d’apprentissage, que le site et le décodeur sont mûrs. Un chemin connu qui n’a rien écrit au cours des 14 derniers jours (un traitement mensuel) n’a aucune heure à laquelle se comparer et alerte à partir de 500 écritures dans l’heure. L’heure qui a alerté est
  apprise aussi : un nouveau rythme régulier (un changement de recette qui dure) alerte une fois. Les rythmes appris sont enregistrés toutes les dix
  minutes et relus après un redémarrage. Une fois par chemin toutes les six heures. Au plus 20 000 chemins.
* `ot_offhours_command` *(4.3)* : une **commande d’écriture ou de contrôle vers un appareil industriel en dehors de l’horaire de fonctionnement
  déclaré pour son site** (page Règles, les détails de la règle : jours, début et fin en heure du site ; une fin avant le début
  dépasse minuit, un même début et une même fin signifient la journée entière). L’heure du site est le fuseau horaire du site (page Sites), sinon
  celui de ce serveur. Score 60, +15 avec des commandes de contrôle. **Ne fait rien pour un site sans horaire.** Rien à
  apprendre ; elle se déclenche donc aussi pendant la période d’apprentissage. Une fois par paire et par heure. *Faux positifs :* un travail de nuit planifié ou
  une tâche de nuit automatique : ajoutez une exception de règle pour l’émetteur. Les jours fériés ne sont pas connus.
* `ot_exception_burst` *(4.3)* : un appareil **refuse 20 demandes ou plus sur un chemin en dix minutes** (réponses
  d’exception Modbus), plus de trois fois le maximum que ce chemin a produit dans une tranche de dix minutes des 14 derniers jours.
  Score 45, +10 à 200 ou plus. Le sondage de registres et le fuzzing ressemblent à cela ; une IHM mal configurée aussi, qui est
  apprise après sa première alerte. Jugée une fois que cette règle connaît le chemin depuis une période d’apprentissage. Une fois par chemin et par
  heure. Nécessite un collecteur 4.3 ou ultérieur (les agents plus anciens ne signalent pas les demandes refusées).
* **Écriture ou effacement de la zone programme Omron FINS** *(4.3)* est une commande de contrôle : elle atteint `ot_control_command` comme un téléchargement
  de programme S7.
* `ot_command_watch` : **vos propres règles OT** pour des commandes précises, ou pour **toute communication** d’un appareil qui n’est pas autorisé à parler à un automate (aussi quand elle est chiffrée) : voir le [guide OT](ot-guide.md#règles-ot) et [Trafic chiffré](ot-guide.md#trafic-chiffré--qui-parle-à-qui-reste-visible).

## Constats : des problèmes persistants, avec une solution

Les alertes sont des événements ; les **constats** (l’onglet *Constats*, `GET /api/findings`) sont des conditions qui restent vraies jusqu’à ce que
vous les corrigiez ; elles disparaissent donc d’elles-mêmes une fois corrigées. Les appareils ayant le même problème sont regroupés dans un seul
constat, chacun avec pourquoi il importe et quoi faire.

| Constat | Gravité | Signification |
|---|---|---|
| `lost_device_online` | élevée | un appareil que vous avez marqué *perdu* ou *volé* a été vu au cours des 7 derniers jours (le moment où il apparaît est aussi l’alerte `lifecycle_device_seen`) |
| `kev_software` | élevée | un service annonce une version de logiciel comprise dans la plage d’une vulnérabilité de la liste des vulnérabilités exploitées connues de la CISA ([ci-dessous](#versions-de-logiciels--fin-de-support-et-exploits-connus)) |
| `telnet_open` | élevée | Telnet ouvert |
| `ai_server_open` | moyen | un serveur d’IA sur l’appareil a dit ce qu’il est et a répondu à une demande de sa page d’accueil sans demander de connexion ([ci-dessous](#serveurs-dia-comme-constats)) |
| `rdp_open`, `vnc_open`, `ftp_open`, `mysql_open`, `winbox_open` | moyenne | services à risque d’accès à distance ou de données accessibles |
| `eol_software` | moyenne | un service annonce une version dont le support est terminé |
| `retired_device_online` | moyenne | un appareil *retiré* est toujours sur le réseau |
| `critical_no_owner` | moyenne | criticité élevée ou critique mais aucun propriétaire saisi |
| `smb_open`, `mqtt_open` | faible | partage de fichiers sur un non-ordinateur ; courtier MQTT ouvert |
| `eol_soon` | faible | un service annonce une version dont le support se termine dans les 90 jours |
| `ai_server_present` | faible | un serveur d’IA sur l’appareil a dit ce qu’il est |
| `ot_no_purdue_level` | faible | appareil industriel sans niveau Purdue |
| `unidentified` | faible | type inconnu et aucun nom saisi |
| `warranty_expired` / `warranty_expiring` | faible / info | d’après la date de garantie que vous avez saisie |
| `cert_expired` / `cert_expiring` | moyenne / faible | un certificat TLS a expiré, ou expire dans les 30 jours ([sondage des services](#certificats-et-pages-web-à-activer), désactivé par défaut) |
| `weak_tls` | moyenne | un port TLS accepte encore TLS 1.0/1.1, ou des suites RC4, 3DES, NULL, d’exportation ou anonymes (sondage des services) |
| `cert_self_signed` | info | un port TLS présente un certificat autosigné (sondage des services) |
| `critical_unmanaged` | moyenne | un appareil à criticité élevée ou critique est *non géré* ou *en échec* dans votre outil de gestion des appareils mobiles (MDM) ou de protection des postes (couverture des contrôles ; jamais à partir de *no match*, *ambiguous*, *unknown* ou *off*) |
| `not_vulnerability_scanned` | faible | le scanner de vulnérabilités n’a aucune analyse de l’appareil, ou sa dernière analyse dépasse la limite (couverture des contrôles) |
| `coverage_unmatched` | info | DENIS ne peut pas rechercher l’appareil dans vos outils : pas de nom utilisable, ou un nom partagé avec un autre appareil ou enregistrement. Du ménage à faire, pas une lacune |

Seuls les appareils vus au cours des 7 derniers jours sont pris en compte, et les appareils au statut *de rechange*, *retiré*, *perdu*
ou *volé* ne sont pas relancés au sujet des services exposés. Les constats d’exposition viennent du scan de ports ; ils n’apparaissent donc
que pour les appareils qui ont été scannés (jamais les appareils industriels).

### Serveurs d’IA comme constats

Depuis la 4.11.0, un serveur d’IA qui **a dit lui-même ce qu’il est** est un constat permanent, pour que « quels
serveurs d’IA tournent dans mon réseau » soit une seule liste. Aujourd’hui, c’est **Ollama**, qui répond à une simple
requête sur le port 11434 par son nom et n’a pas de connexion : `ai_server_present`, et `ai_server_open` parce que le
port répond sans elle. DENIS ne demande que la page d’accueil : on ne sait pas si les modèles derrière peuvent être
utilisés sans connexion (un proxy peut laisser passer la page d’accueil et protéger le reste). Un numéro de port
habituel pour un serveur d’IA, ou un titre de page, ne fait pas de constat ; cela reste une ligne dans la fenêtre de
l’appareil. Les appareils industriels n’en reçoivent aucun.

Un scan qui n’obtient pas de réponse alors que le port est ouvert ne prouve rien : le constat reste, dit « non vu lors
du dernier scan », et un élément de travail dessus reste ouvert. Il disparaît quand un scan trouve le port fermé ou y
obtient une autre réponse, par exemple d’un proxy qui demande une connexion. Un agent antérieur à la 4.11.0 ne sait
pas distinguer une autre réponse d’une absence de réponse, derrière lui le constat ne disparaît donc que lorsque le
port est fermé. Un serveur d’IA qui a sa place là est accepté pour cet appareil comme tout autre constat.

## Certificats et pages web (à activer)

Sous *Réglages* → **Capture** → **Certificats et pages web**, un administrateur peut activer le **sondage des services**
(désactivé par défaut ; quotidien ou hebdomadaire). Il ne se connecte qu’aux ports que le scan de ports a **déjà trouvés ouverts** (il n’en cherche jamais de
nouveaux) sur des appareils locaux que le scan a le droit de toucher : jamais un appareil industriel, une plage exclue, un appareil vu seulement
par un agent distant, ni quoi que ce soit quand DENIS s’exécute avec `--passive-only` ou que son balayage
ARP est désactivé (*seulement écouter*).

* **Ports TLS** (443, 465, 636, 993, 995, 2376, 5001, 5986, 6443, 8006, 8443, 9443, 10250) : un établissement TLS 1.2/1.3
  ordinaire lit le certificat (sujet, émetteur, expiration, s’il est autosigné) ainsi que le protocole et la suite de chiffrement ; deux
  courts établissements supplémentaires demandent si le service accepterait encore TLS 1.0/1.1, ou des suites RC4, 3DES, NULL, d’exportation
  ou anonymes, et sont fermés dès qu’il répond. Le certificat d’un appareil qui ne parle que TLS 1.0 est quand même lu
  (il est envoyé non chiffré avant TLS 1.3) ; quand aucun de ces établissements n’a donné de certificat, un établissement supplémentaire le demande avec les anciens chiffrements TLS 1.2 (4.10.1).
* **Ports web** (80, 3000, 8000, 8080, 8888, et 443, 5001, 8006, 8443, 9443 en TLS) : une requête `GET /`, au plus 64 ko
  lus, et le `<title>` de la page conservé. Les redirections ne sont jamais suivies.

Chaque connexion a un délai court, au plus huit appareils sont sondés à la fois avec une pause entre les connexions d’un même
appareil, et au plus 1 024 appareils par passage ; s’il y en a davantage, le passage suivant commence après le dernier appareil que le précédent
a sondé, de sorte que chaque appareil est atteint à son tour, et un appareil qui n’entrait pas dans un passage garde son résultat précédent. Ce qui
revient est conservé en texte brut dans le panneau de l’appareil (*Certificats et pages web*) et alimente les quatre constats ci-dessus.
Désactiver le sondage supprime ce qu’il a trouvé, et un port qui se ferme perd son résultat au passage suivant. Un appareil où
aucun port n’a répondu du tout (occupé, en redémarrage) garde son résultat précédent jusqu’à ce qu’il réponde de nouveau. Le certificat est seulement lu, jamais approuvé : rien n’est envoyé sur
ces connexions à part le `GET /`.

## Versions de logiciels : fin de support et exploits connus

Quand DENIS scanne les ports d’un appareil, il lit aussi ce que les services disent d’eux-mêmes : la **bannière** qu’un serveur SSH (22), FTP (21)
ou SMTP (25) envoie à la connexion, et les **en-têtes `Server` / `X-Powered-By`** d’un serveur web sur 80, 8000,
8080 ou 8888. Cela représente une connexion ordinaire de plus par port ouvert de ces types (une requête `HEAD /` pour les serveurs web) ; cela
n’arrive jamais pour les appareils industriels ni les plages exclues, qui ne sont pas scannés du tout. Les bannières sont conservées en texte brut
(caractères de contrôle retirés, 200 caractères au plus) et montrées dans le panneau de l’appareil.

Les **bannières étendues** (Telnet 23, MySQL/MariaDB 3306, SMB 445, MSSQL 1433) sont lues de la même façon, une ou deux connexions de plus
chacune, seulement pour un port que le scan a déjà trouvé ouvert ; activées par défaut, `--no-extended-banners` les désactive pour un
administrateur qui préfère ne pas du tout se connecter à ces ports précis. La bannière Telnet, la build Windows de SMB (lue
dans le défi NTLMSSP d’un Session Setup SMB2, la même technique que `smbclient` ou le `smb-os-discovery` de nmap) et la build SQL
Server de MSSQL (d’après un échange TDS PRELOGIN) sont gardées comme éléments dans le panneau de l’appareil ; la salutation MySQL/MariaDB donne un vrai
produit et une version comme les autres ci-dessous. Les numéros de build Windows et SQL Server ne sont pas (encore) comparés à des dates de support ou à des données
CVE : cela demande un autre type de correspondance que celui des produits à versions sémantiques ci-dessous.

D’une bannière, DENIS tire un **produit et une version** (OpenSSH, Dropbear, nginx, Apache HTTP Server, PHP, OpenSSL, lighttpd,
IIS, Exim, ProFTPD, vsftpd, MySQL, MariaDB) et lui pose deux questions. **Pas de version dans la bannière signifie aucune affirmation.**

* **Cette version est-elle encore prise en charge ?** (`eol_software`, `eol_soon`.) D’après [endoflife.date](https://endoflife.date) : les
  dates de support de nginx, Apache HTTP Server, PHP, OpenSSL, Exim et ProFTPD, actualisées chaque semaine par défaut (Réglages → Données →
  Versions de logiciels).
  Une version dont la date est passée est un constat ; une qui se termine dans les 90 jours est un constat faible. OpenSSH, lighttpd, vsftpd, Dropbear,
  MySQL et MariaDB n’ont pas de dates de support publiées intégrées ; ils ne sont donc jamais jugés ainsi.
* **Est-elle dans la plage d’une vulnérabilité en cours d’exploitation ?** (`kev_software`.) D’après le catalogue *Known Exploited
  Vulnerabilities* de la CISA, avec les plages de versions concernées issues de NVD et un score de probabilité
  d’exploitation EPSS de FIRST.org une fois son fichier récupéré ; seules les CVE dont les plages NVD sont nettes et
  ne concernent qu’un produit sont incluses. Elle est livrée comme une liste **courte,
  à haute confiance**, pas les milliers de CVE d’un scanner, et peut être étendue de deux façons depuis Réglages → Données → Versions de logiciels :
  * **Mettre à jour maintenant** récupère en direct le catalogue actuel de la CISA, cherche les plages sur NVD et
    récupère les scores EPSS, pour les mêmes
    produits reconnus ci-dessus ; une actualisation automatique est à côté, activée par défaut comme celle des dates
    de support
    (elle peut prendre une minute ou deux, NVD étant limité en débit par CVE ; désactivez-la là si vous préférez ne pas
    contacter ces trois sites). Elle s’exécute **chaque jour** depuis la 4.11.0 là où ces réglages n’ont jamais été
    enregistrés ; une installation qui les a un jour enregistrés garde son intervalle, même hebdomadaire, jusqu’à ce
    que vous y choisissiez *Quotidienne*. La NVD n’est interrogée que sur une CVE nouvelle dans la liste, dont la CISA
    a modifié la ligne, ou dont la dernière réponse date d’un mois. Une actualisation est fusionnée avec la liste
    précédente : une CVE dont la recherche NVD a échoué cette fois-ci
    (un délai dépassé ou une requête refusée) garde son entrée précédente, et une actualisation qui viderait la liste, ou la réduirait
    à moins de la moitié alors que des recherches échouaient, est refusée et la liste précédente reste utilisée. Une seule actualisation s’exécute à la
    fois ; appuyer sur **Mettre à jour maintenant** pendant qu’une s’exécute le dit. Une entrée en direct que la liste livrée contient déjà (la même CVE
    et le même produit) n’est comptée qu’une fois.
  * **CVE personnalisées** : ajoutez-en une à la main (identifiant CVE, produit, nom, date, une version exacte ou une plage) pour un logiciel dont DENIS
    ne livre pas encore les données, ou une que vous voulez signaler avant la version suivante. Comparée exactement
    comme la liste ci-dessus. Une correspondance avec votre propre entrée dit « dans votre propre liste » et non
    « dans la liste de la CISA » (4.11.0).

Une ligne d’un résultat de scanner importé comportant une CVE est comparée à **tout** le catalogue de la CISA, y
compris aux entrées pour lesquelles DENIS n’a pas de plage de versions (4.11.0 ; avant, seulement à la liste courte).
Le catalogue est livré avec DENIS, cela fonctionne donc aussi sur une installation qui ne se connecte jamais à
l’extérieur ; c’est le plus récent des deux, livré ou actualisé, qui compte. Il y a trois réponses pour une CVE :
*listée* (par la CISA, avec le jour de son ajout, le jour fixé par la CISA pour agir et ce qu’elle demande ; ou dans
votre propre liste), *non listée*, à la date des données, qui est affichée, et *impossible à dire* quand une liste
enregistrée n’a pas pu être lue. Une entrée de votre propre liste n’est jamais attribuée à la CISA. Sur la console
d’un client que vous hébergez, il est écrit « la liste de votre fournisseur », sans le nom que vous avez donné à
l’entrée ; le client ne voit ni la liste ni ses notes et ne peut pas la modifier.

Quand une actualisation apporte des CVE que des constats enregistrés plus tôt nomment déjà, DENIS émet **un seul
avis** avec les vulnérabilités et les appareils (administrateurs, une fois par version du catalogue).

**EPSS** (FIRST.org) dit quelle est la probabilité qu’une vulnérabilité soit exploitée dans les 30 prochains jours.
DENIS récupère **un seul fichier avec les scores de toutes les CVE** (environ 3 Mo, depuis
`epss.empiricalsecurity.com`, que FIRST désigne comme son emplacement), au même intervalle que la liste ci-dessus et
jamais plus souvent ; il ne demande jamais une CVE en particulier, personne n’apprend donc lesquelles vous avez. Les
scores ne sont pas livrés avec DENIS : jusqu’à la première récupération, il n’y en a aucun. Ils ont leur propre
interrupteur (4.11.0), qui suit celui de la liste tant que vous ne le réglez pas. Un téléchargement interrompu, trop
gros ou d’une autre forme ne change rien et compte comme une exécution échouée sur la page Santé. Le score est affiché
avec le jour du fichier. C’est du contexte : il ne fait pas de constat, et un score bas n’abaisse jamais un constat
qui est dans la liste de la CISA.

Chaque constat liste, par appareil, ce qui a été lu et ce que cela signifie (produit, version, la série de versions et sa date de fin, ou la
CVE et son nom ; « used in ransomware campaigns » quand la CISA le dit).

**Lisez une correspondance comme « vérifiez ceci », pas comme un verdict.** Une distribution (Ubuntu, Debian, Red Hat…) corrige souvent une faille sans changer
le numéro de version amont ; une bannière qui nomme une distribution est donc formulée en conséquence (« may have been fixed »). Un service peut
aussi annoncer une version qui n’est pas celle réellement installée. *Vérifier à nouveau* scanne de nouveau
l’appareil, relit la bannière et
dit s’il annonce toujours cette version ; *Accepter ce risque…* fonctionne comme pour tout constat.

**D’où viennent les données et comment elles sont conservées.** `data/vulndata.json` est livré dans DENIS (sa date est affichée sous *Réglages* →
*Données* → **Versions de logiciels**). Il est construit par `tools/build-vulndata.py` (nécessite `curl`), que vous pouvez exécuter vous-même : il récupère les trois
sources, ne garde une CVE que quand ses plages de versions sont sans ambiguïté, et écrit le fichier pour que vous le lisiez et le commitiez. Le flux d’avis des fabricants de la CISA ne contient que les plus récents, une reconstruction garde donc les plus anciens du fichier précédent (jusqu’à 2000, les plus anciens partent en premier). Les dates de
support peuvent aussi être **actualisées par la console** depuis endoflife.date, chaque semaine (activé par défaut ; un administrateur peut le
désactiver) ou à la demande ; la liste des vulnérabilités exploitées connues est actualisée depuis la CISA, la NVD et
FIRST.org, chaque jour ou comme vous l’avez réglé (plus haut). Cela contacte
quatre sites publics et n’envoie rien sur votre réseau.
DENIS n’envoie jamais une version ni un nom d’appareil où que ce soit pour les rechercher.

## Adapter les règles à votre réseau

Sur la page **Règles** (administrateurs) :

* **Poids, score minimal et seuils**, comme avant. Chaque règle a aussi **Alerter seulement à partir du score** : en dessous, cette
  règle est seulement journalisée, quel que soit le minimum général. Les nouveaux réglages comprennent la taille de la salve et la fenêtre de
  `new_device_burst`, les intervalles de répétition des règles OT et le nombre de niveaux Purdue d’écart qui compte comme un saut. Les règles
  des services d’IA en ont deux (4.8.0, toutes deux **meilleure estimation**) : `ai_upload_mb` (par défaut 20 Mo envoyés à un service d’IA par un appareil en une
  journée) et `ai_upload_big_mb` (par défaut 200 Mo : le seuil plus élevé, qui s’applique aussi à un service marqué Autorisé) ; voir
  [`upload_to_ai_service`](#upload_to_ai_service--un-gros-envoi-vers-un-service-dia-nécessite---flows-et-le-dns-passif). Les
  décisions par service d’IA ne sont pas un réglage de règle : c’est [votre politique](ai-visibility.md#votre-politique-par-service-dia).
* **Exceptions**, par règle : voir [Exceptions](#exceptions) ci-dessous.
* **Rendre cette règle muette pour cet appareil…**, sur une alerte elle-même (sa boîte de détail, sous **Plus** ; administrateurs ; appelée
  *Ne plus jamais alerter pour ceci* avant la 4.6.0, et *Ajouter une exception* dans les anciennes notes) : ajoute la bonne exception pour cette alerte
  précise, sans passer par la page Règles, et acquitte l’alerte à la même étape. Elle demande d’abord : le formulaire dit que
  les alertes ultérieures de la règle pour cet appareil **ne sont ni enregistrées ni comptées** (contrairement à *C’est normal*, qui les garde,
  discrètes), demande une raison (remplie avec l’alerte elle-même) et une case à cocher. Ce qu’elle ajoute dépend de la règle : une exception
  de portée appareil pour une règle ordinaire, qui se termine après la durée choisie dans le formulaire (**30 jours**, **90 jours**, présélectionnée,
  **1 an** ou **sans expiration**) ; l’appareil qui alerte, ajouté aux propres exceptions de cette règle IT (`it_watch`) ; ou l’**émetteur**
  (qui a envoyé la commande, pas forcément l’appareil sous lequel l’alerte est classée ; le formulaire le nomme) ajouté aux
  émetteurs autorisés de cette règle OT (`ot_command_watch`). Quand on ne peut pas dire avec certitude qui est
  l’émetteur, par exemple après que son adresse matérielle a été répartie sur deux appareils, rien n’est ajouté et le
  formulaire le dit. Les propres exceptions d’une règle IT ou OT n’ont **pas d’expiration** (confirmé dans le code :
  ces
  listes ne sont pas jugées sur une date de fin), et le formulaire le dit au lieu de proposer un choix. Avant la 4.6.0, la confirmation
  qualifiait l’exception de permanente alors que l’exception d’une règle ordinaire se terminait après 90 jours.
* **Règles OT** ([guide OT](ot-guide.md#règles-ot)) : dites à DENIS sur quelles commandes alerter, pour
  quelles cibles, et de quels émetteurs jamais.

*Tout rétablir par défaut* remet les poids, les seuils et les scores minimaux à leurs valeurs par défaut et **garde** vos
exceptions et vos règles (c’est votre contenu, pas du réglage). Depuis la 4.5.0, il garde aussi désactivée une règle que vous avez marquée comme examinée
parmi les nouvelles règles, et une règle que la mise à jour 4.4.1 a désactivée quand son essai s’est terminé (« N règles que vous avez laissées désactivées le restent ») :
auparavant, une réinitialisation les activait. Le `DELETE /api/rules` de l’API fait de même (avant la 4.5.0, il supprimait aussi les exceptions,
les horaires et les autres réglages).

Supprimer l’une de vos règles supprime aussi ses exceptions, de sorte qu’une règle ultérieure avec le même identifiant commence à zéro et que l’export
des règles de cette installation s’importe toujours (un ancien fichier qui nomme encore une telle règle s’importe, avec la clé
listée comme ignorée). Quand deux personnes modifient la même règle, le second enregistrement est refusé avec « cette règle a été modifiée depuis que vous
l’avez ouverte » au lieu d’écraser le premier ; une règle supprimée entre-temps n’est pas ressuscitée par un éditeur resté ouvert.

**Une règle faite par un DENIS plus récent** (après un retour à une version antérieure, par exemple une règle `denis.rule/2` sur la 4.4) est
listée en haut de la page Règles et **conservée telle quelle** : aucun enregistrement ne la supprime ni ne la modifie, et son identifiant ne peut pas être pris par une
nouvelle règle. Quand les réglages de règles enregistrés eux-mêmes ont été écrits par un DENIS plus récent et ne peuvent pas être lus, la détection tourne avec
les valeurs par défaut, la page le dit, et DENIS refuse de les écraser tant qu’il n’est pas de nouveau mis à jour.

## Exceptions

Une exception dit à une règle de rester silencieuse au sujet de quelque chose. Depuis la 4.4, chaque exception a une expiration, une raison, une portée et un
chiffre « dernière correspondance », et toutes sont dans une seule liste (**Règles → Exceptions**, avec des filtres).

![La liste des exceptions : une qui se termine bientôt, une qui a expiré et s’affiche en grisé, et une sans date de fin](../../docs/img/rule-exceptions.png)

* **Portée.** Un **appareil** (par son nom), un **type d’appareil**, une **étiquette**, un **réseau** (`10.0.5.0/24`) ou un **site** (tous les appareils
  d’un site ; le réseau local compte comme un site). N’importe lequel des quatre premiers peut aussi être **limité à un site**, de sorte que « caméras » peut
  désigner les caméras d’une agence. Pour les alertes industrielles, l’appareil **émetteur** compte aussi ; excepter le poste
  d’ingénierie fait donc taire ses commandes de contrôle. Une alerte exceptée n’est pas enregistrée du tout.
* **Raison.** Obligatoire pour chaque nouvelle exception, jusqu’à 200 caractères (qu’est-ce qui rend cela normal ?). La voie rapide depuis une alerte
  la remplit avec l’alerte elle-même.
* **Expiration.** Le formulaire propose **30 jours**, **90 jours** (par défaut), **1 an** ou **sans expiration**. Une exception cesse
  de s’appliquer **à** la seconde de son expiration. Elle est alors **montrée, en grisé, comme « expired on ... »**, et **jamais supprimée par DENIS** :
  vous la renouvelez (une nouvelle expiration comptée à partir de maintenant, une entrée d’audit) ou la supprimez (la seule façon qu’elle disparaisse, une entrée d’audit).
  Tant qu’elle est expirée, une alerte qu’elle aurait couverte est émise comme d’habitude et les jugements disent **exception expirée**,
  en la nommant, au lieu de ne rien dire. La page Règles montre une petite ligne quand des exceptions se terminent dans les 14 jours ou sont terminées.
* **Qui et quand.** L’exception enregistre qui l’a faite et quand. DENIS remplit cela lui-même, à partir du compte qui
  l’enregistre, de toutes les façons dont une exception est faite (le formulaire, `PUT /api/rules`, un import avec une raison, un brouillon Ask DENIS) ; une requête
  ne peut pas nommer un autre auteur ni relever les chiffres de dernière correspondance, et une liste renvoyée garde ce qui est enregistré. En créer une garde l’autorisation qu’elle a toujours eue (l’
  administrateur ; un lien distant nécessite la classe Configure) ; les choix d’expiration n’ajoutent aucune étape. Un administrateur limité
  à certains sites ne peut ajouter, renouveler et supprimer que les exceptions des sites qu’il peut modifier (une exception de site, ou un appareil sur
  un tel site) et ne voit que celles des sites qu’il peut lire ; une qui ne nomme aucun site concerne un lecteur de tous les sites.
* **Dernière correspondance.** Chaque exception indique quand elle a fait taire une alerte pour la dernière fois et combien elle en a fait taire. DENIS compte en mémoire
  et écrit les chiffres dans la base de données **au plus une fois par minute**, dans une seule ligne pour toutes les exceptions (jamais une écriture par
  alerte et jamais les règles elles-mêmes) ; un redémarrage peut donc perdre au plus la dernière minute de comptage.
* **Ce qu’une exception ne change pas.** L’exception d’un administrateur abandonne toujours les alertes de sa règle comme elle l’a toujours fait.
  « C’est normal » ([ci-dessous](#cest-normal-et-lutilité-de-chaque-règle)) ne peut toujours jamais faire taire les règles qui ne doivent jamais être tues, quelles que soient la portée
  ou l’expiration. Ces décisions sont listées à côté des exceptions, en lecture seule.
* **Anciens fichiers.** Un fichier de règles, un export ou un réglage enregistré d’avant la 4.4 s’importe sans changement : ses exceptions n’ont pas
  d’expiration ni de raison, sont montrées comme **sans expiration**, et s’appliquent exactement comme avant. L’import ne demande pas de raison pour une
  exception à l’ancienne forme (un fichier qui porte un `format_version` que ce DENIS lit est un import, et une exception qu’il contient
  avec seulement un type, une valeur et une note est conservée telle quelle ; une qui a sa propre raison garde sa raison et son expiration, mais
  son auteur est le compte qui l’importe et ses chiffres de dernière correspondance partent de zéro) ; toute autre *nouvelle* exception envoyée à
  `PUT /api/rules` sans raison est refusée, et sans `expires_at` elle reçoit les 90 jours. Un export porte chaque
  nouveau champ, chiffres de dernière correspondance compris ; depuis la 4.6.2, un import via `PUT /api/rules` ne prend pas du fichier l’auteur
  ni les chiffres.
* **API.** `GET /api/rules/exceptions?rule=&kind=&site=&state=&text=` (`state` vaut `active`, `expiring` pour les 14 prochains jours,
  `expired` ou `no_expiry` ; `site=local` désigne le réseau local ; une exception qui ne nomme aucun site s’applique à tous les sites et est listée pour chacun) liste chaque exception que l’appelant peut lire, avec `id`, `rule`,
  `kind`, `value`, `site`, `reason`, `expires_at`, `state`, `created_by`, `created_at`, `last_matched_at` et `match_count`,
  et un `summary` du nombre qui se terminent ou ont expiré. `POST /api/rules/exceptions` en crée une (`rule`, `kind`, `value`, facultativement
  `site` et `note`, `reason` obligatoire, et `expires_in_days`, `expires_at` ou `no_expiry: true`) ;
  `POST /api/rules/exceptions/{id}/renew` renouvelle ; `DELETE /api/rules/exceptions/{id}` supprime. Chacune écrit l’entrée d’audit
  `rules.exception_add`, `rules.exception_renew` ou `rules.exception_delete`.

## Vérifier une correction et accepter un risque

Chaque constat de la page **Constats** a deux boutons.

**Vérifier à nouveau** (éditeurs et administrateurs) regarde à nouveau et répond appareil par appareil :

| Réponse | Signification |
|---|---|
| **Corrigé** | pour un port ouvert : DENIS vient de scanner l’appareil et le port est fermé. Pour un constat du registre (pas de propriétaire, non examiné, garantie…) : le registre ne le montre plus. |
| **Toujours présent** | scanné à l’instant et le port est toujours ouvert, ou le registre le montre toujours |
| **Sans réponse** | l’appareil n’a pas répondu au scan (il est peut-être éteint), donc *rien n’est confirmé* : un appareil muet n’est pas traité comme « corrigé » |
| **Exclu des scans** | l’adresse est dans une plage `--exclude` : DENIS ne la sonde jamais |
| **Non scanné** | les appareils industriels ne sont **jamais** scannés (vérifiez l’appareil et mettez à jour ses ports à la main) ; ou ce DENIS ne peut pas sonder (mode lecteur `denis serve`, ou `--passive-only`), auquel cas il le dit |

La liste de ports fraîche est aussi écrite dans le registre. Vous pouvez vérifier un appareil (le bouton *Vérifier* dans la liste
acceptée) ou tous les appareils d’un constat.

Un constat montre aussi **Vu dans l’incident n°12** pour chaque [incident](incidents.md#constats-associés) dans lequel l’un de ses appareils
est apparu (toujours ouvert, ou actif au cours des 30 derniers jours). C’est un lien, pas un état : résoudre l’incident ne ferme pas
le constat, et corriger le constat ne ferme pas l’incident.

**Accepter ce risque…** (administrateurs seulement, parce que c’est une décision sur un risque) retire des appareils
choisis d’un constat et
enregistre qui l’a accepté, quand, **pourquoi** (obligatoire : c’est ce que lit un auditeur) et pour combien de temps (30, 90, 180 jours, un
an, ou jusqu’à retrait). Les risques acceptés sont listés sous les constats avec leur date de fin (mise en évidence quand elle est
à moins de deux semaines) et peuvent être **retirés** à tout moment. Quand le temps est écoulé, le constat compte de nouveau tout seul. Une
décision n’existe que tant que le problème existe : si l’appareil est corrigé, l’entrée dit *the problem is gone*.

**Les risques acceptés sont surveillés** (une fois par heure, en arrière-plan) :

* **Avertissements avant la fin** : un événement `risk_expiring` (gravité faible, il peut donc aller vers vos canaux de notification) 14 jours
  et de nouveau 3 jours avant qu’une décision se termine, et `risk_expired` quand elle est terminée et compte à nouveau.
* **Du nouveau sous une ancienne décision** : une décision couvre tout le constat sur cet appareil, y compris une vulnérabilité ou un
  produit qui y apparaît plus tard. Quand cela arrive, un événement `risk_changed` (gravité moyenne) et une entrée d’audit
  (`risk.changed`, par *system*) nomment une fois ce qui est nouveau ; la décision elle-même reste jusqu’à ce qu’une personne la modifie.
* **Revérifications** : une fois par jour, DENIS scanne à nouveau les constats acceptés de *port ouvert* (seulement ces appareils, jamais les
  industriels, et seulement quand la console peut scanner), de sorte qu’une correction est remarquée sans que personne n’appuie sur *Vérifier*.
* **Problème disparu** : un événement `info` `risk_gone` et une entrée d’audit (`risk.gone`, par *system*) quand le problème n’est plus
  là. La décision n’est jamais retirée automatiquement : cela reste le choix d’une personne. Si le problème revient
  puis disparaît de nouveau, c’est à nouveau noté.
L’acceptation est écrite dans le [journal d’audit](tour.md#journal-daudit-administrateurs) (`risk.accept` / `risk.revoke`, avec la
raison), et les risques acceptés apparaissent dans les **rapports enregistrés** et comme `denis_accepted_risks` dans `/metrics`. API :
`GET/POST /api/risk-acceptances`, `DELETE /api/risk-acceptances/{id}`, `POST /api/findings/{id}/verify` (voir la
[référence de l’API](api.md)). Supprimer un appareil, ou *Effacer toutes les données*, supprime ses risques acceptés.

## Quand la détection est surchargée

Chaque règle est chronométrée. Quand une règle est beaucoup plus lente que son budget (plus de quatre fois, à trois de ses six derniers
passages), elle retarde toute la détection, et ensuite la capture peut perdre des paquets. Ce que DENIS fait alors est **votre choix**
(page Règles, **Réglages pour toutes les règles**, **Protection des performances** ; les administrateurs le changent et c’est audité) :

* **Mettre en pause la règle qui surcharge la détection** (la valeur par défaut pour les règles IT intégrées récentes et pour vos propres règles IT) : la
  seule règle lente est ignorée, toutes les autres continuent de fonctionner, et rien n’est silencieux : Santé indique quelle règle a été mise en pause et
  pourquoi, la page Règles la marque **En pause : trop lente**, les administrateurs reçoivent un avis (au plus un par règle toutes les six heures), et le
  journal d’audit l’enregistre. Après 30 minutes, DENIS réessaie la règle sur un peu de travail, et quand trois passages de suite sont assez
  rapides, elle **reprend d’elle-même** (audité aussi) ; une règle de nouveau lente attend plus longtemps, aussi après un redémarrage. Un administrateur peut la réactiver
  à tout moment avec **Relancer** dans les détails de la règle, ou sous Santé, Règles de détection.
* **Laisser toutes les règles fonctionner et accepter que des paquets puissent être perdus :** rien n’est mis en pause, la règle est seulement signalée,
  et la perte de paquets est rapportée dans Santé et par un avis.

Les **règles industrielles** ont leur propre réglage et ne font par défaut qu’*avertir* : une règle industrielle en pause cesse de surveiller votre
réseau industriel ; DENIS n’en met donc une en pause que si vous choisissez cela, après un avertissement appuyé.

**Certaines règles ne sont jamais mises en pause**, quoi que vous choisissiez, seulement signalées : toute règle qui n’est jamais tue (liste de menaces,
DHCP et annonces de routeur pirates, changements DHCP, balayages, segmentation, changements d’empreinte, une passerelle changée,
et les règles industrielles de commande et d’écriture), les règles industrielles critiques pour la sécurité (`ot_program_upload`,
`ot_concurrent_masters`, `ot_identity_changed`), `dns_threat_domain`, `threat_list_domain`, `threat_list_url`, `threat_list_address`, `inbound_then_fetch`, `mac_flood`, `llmnr_nbns_responder` et les règles dont elles sont
construites, et toute règle intégrée de la 4.2 et antérieures. La liste complète, les nombres et les métriques sont dans
[Exploitation](operations.md#quand-une-règle-est-mise-en-pause-ou-la-détection-surchargée). La perte de paquets due à la surcharge est rapportée :
Santé la montre, et un avis de gravité élevée est envoyé quand du trafic a été perdu pendant que la détection était très en retard.

## Acquitter et faux positifs

**Acquitter** une alerte une fois traitée, avec une raison facultative (*résolue*, *faux positif*, *comportement
attendu*). Elle cesse de compter dans le risque de l’appareil (et vous pouvez *Annuler*). Choisir *faux positif* ou
*comportement attendu* propose d’ajouter l’exception correspondante à la même étape. Plusieurs alertes peuvent être cochées et
acquittées ensemble, et la même sorte d’alerte qui se répète pour le même appareil est repliée en une ligne que vous pouvez développer.
Pour un schéma récurrent sans danger, préférez baisser le poids de cette règle ou relever `--min-score` plutôt que d’ignorer
les alertes. Les répétitions sont supprimées par des délais de répétition ; une alerte n’est donc pas une inondation.

## C’est normal, et l’utilité de chaque règle

Dans la boîte de dialogue d’une alerte, **C’est normal…** (éditeurs et administrateurs) ferme l’alerte comme comportement attendu et garde
les alertes ultérieures semblables hors de la liste. Vous choisissez la largeur (*cette règle sur cet appareil* ; *cet appareil et cette destination* ;
*tout l’ordinaire sur cet appareil*) et la durée (90 jours par défaut, de 1 à 365), avec une note facultative. Un
administrateur de toute l’installation (ni un administrateur de site, ni un jeton d’API) peut aussi choisir **Sans expiration
(administrateurs uniquement)** (4.6.2) : la console avertit alors qu’une telle exception masque définitivement les alertes ultérieures du même type,
jusqu’à ce que quelqu’un la supprime sous *Règles → Masquées par « C’est normal »*, où elle est listée comme *Sans expiration*. Rien n’est
supprimé : les alertes couvertes sont enregistrées comme des entrées silencieuses avec la raison et qui a fait l’exception, **Afficher les discrètes** les
liste, et le résumé quotidien et les compteurs les comptent. Elle ne couvre jamais ce qui doit toujours être vu : les alertes de revendication d’adresse et
de nouvel appareil, un port à risque, une adresse d’une liste de menaces, un gros transfert, vos propres règles (elles ont leurs propres exceptions)
et les alertes industrielles de gravité élevée ; le choix « tout l’appareil » ne couvre jamais aucune alerte industrielle ou de gravité élevée. Un
administrateur supprime une exception sous *Règles → Masquées par « C’est normal »*, et une exception expirée s’arrête d’elle-même.

![C’est normal : quelle largeur, combien de temps](../../docs/img/this-is-normal.png)

DENIS compte aussi, par règle et par jour, ce qu’est devenue chaque alerte : combien ont été émises, gardées silencieuses, traitées
(*résolue*, *faux positif*, *attendue*), fermées automatiquement ou placées dans un incident, et combien personne n’a examinées après une
semaine. **Règles → Utilité de chaque règle** montre les 30 ou 90 derniers jours avec un lien CSV. Seuls des comptes sont gardés (pas
d’adresses), pendant 400 jours, sur ce système ; rien n’est envoyé nulle part. Une règle dont au moins 20 alertes ont été émises et moins
d’un dixième ont été suivies d’une action reçoit une suggestion : relever son seuil, la limiter à un profil ou la déplacer dans le résumé. « Suivie d’une action » signifie fermée
comme résolue ; une alerte que personne n’a regardée n’est pas comptée comme une fausse alerte.

![Utilité de chaque règle](../../docs/img/rule-outcomes.png)

API : `POST /api/alerts/{id}/normal`, `GET /api/rules/normal/suppressed`, `GET /api/rules/outcomes` (et `.csv`) ; voir la
[référence de l’API](api.md). Les réglages qui gardent d’eux-mêmes les alertes courantes discrètes sont dans
[Alerting](alerting.md#ce-que-denis-garde-discret).

## Essais (supprimés en 4.4.1)

DENIS 4.4.0 pouvait mettre une règle à l’*essai* : jugée comme d’habitude, ses alertes seulement comptées. Depuis la 4.4.1, il n’y a **plus d’essai** : une règle est activée
ou désactivée, avec un interrupteur sur chaque ligne, et ce qui est activé juge et émet des alertes. Cela garde un seul sens à l’interrupteur.

* **Une règle qui était à l’essai au démarrage de la 4.4.1 est désactivée** (une règle intégrée reçoit le poids 0, une règle à vous est enregistrée désactivée), une fois,
  avec une entrée dans le journal d’audit (`rules.trial_ended_by_update`) et **un avis dans le centre de notifications qui nomme les règles**.
  Elle est désactivée, pas activée, parce qu’une règle à l’essai n’a jamais envoyé d’alerte : l’activer en silence lancerait des notifications, des incidents et des
  réponses que personne n’a acceptés. Activez-la avec son interrupteur quand vous la voulez. Rien n’est perdu : les enregistrements « aurait émis » restent
  conservés comme des enregistrements ordinaires et les comptes par jour restent dans les comptes d’*Utilité de chaque règle* (la colonne `trial` de son CSV
  reste, avec les valeurs des jours d’avant la 4.4.1).
* **L’API.** `PUT /api/rules/trial/{rule}` et `PUT /api/rules/trial-default` répondent `410 Gone` (*Trials were removed in 4.4.1; turn
  the rule on or off instead.*) ; `GET /api/rules/trial` répond une liste vide. Les clés `trial` et `trial_default` de `PUT
  /api/rules` sont acceptées et **ignorées** (la réponse les liste comme `ignored`), de sorte qu’un fichier de règles exporté par la 4.4.0 s’importe toujours.
  La raison jugée `trial` reste comme mot pour l’historique des anciennes données (*essai (avant la 4.4.1)*).

## Nouvelles règles d’une version

Une version peut apporter de nouvelles règles. Sur une installation qui existait déjà, **une règle nouvelle dans une version arrive
désactivée** : elle ne juge rien et n’est pas comptée comme une détection activée tant que vous ne l’activez pas. C’est voulu :
une nouvelle règle ne commence jamais à émettre des alertes par surprise. Une nouvelle règle n’a ni section à elle ni état d’attente : elle se trouve
dans son groupe parmi les autres règles, **désactivée**, et porte une petite marque.

![Le filtre Nouveau dans 4.4.0 avec sa bande : Tout activer, Activer les recommandées, Tout marquer comme examiné, et la marque sur chaque nouvelle règle parmi les autres de son groupe](../../docs/img/rules-new.png)

* **La marque.** **Nouveau dans 4.4.0** (la version que vous avez installée, comme le dit le journal des modifications) après le nom de la règle, avec
  **Recommandé** à côté quand la règle a peu de fausses alertes. La marque disparaît quand vous **activez la règle** (son interrupteur, ou
  *Tout activer*) ou la **marquez comme examinée** (*Marquer comme examinée* dans ses détails, ou *Tout marquer comme examiné*), et elle ne revient
  jamais ; une règle que vous désactivez de nouveau ne la reçoit pas à nouveau. Une règle qui arrive dans une version ultérieure porte la marque de cette version.
* **Le filtre et la bande.** Le filtre **Nouveau dans 4.4.0 (n)** ne montre que les règles qui portent encore la marque, et une ligne
  au-dessus de la liste dit **n nouvelles règles sont arrivées avec 4.4.0 et sont désactivées** avec trois boutons : **Tout activer (n)**, **Activer les m
  recommandées** et **Tout marquer comme examiné** (cela ne fait que retirer les marques ; rien n’est activé). Chacun répond par une notification
  qui a **Annuler**. La pastille et la bande disparaissent avec la dernière marque. Un lecteur voit la phrase sans les boutons. Sur une nouvelle
  installation, la bande dit *Les 2 règles recommandées de 4.4.0 sont activées. 10 autres sont désactivées.*
* **C’est l’interrupteur qui décide.** Activer une nouvelle règle avec son interrupteur l’active et enregistre la décision (auditée comme
  `rules.new_accept` avec `mode: "switch"`) ; en 4.4.0, l’interrupteur d’une règle encore en attente répondait *activé* et ne changeait
  rien, ce que la 4.4.1 corrige.
* **L’avis.** La vue d’ensemble montre *4.4.0 a apporté n nouvelles règles. Elles sont désactivées.* avec le lien *Les examiner* (vers le filtre, aussi
  `#rules/new`), et le résumé quotidien dit *n nouvelles règles de 4.4.0 sont désactivées tant que vous ne les activez pas.* Les deux disparaissent avec la dernière marque.
* **Une nouvelle installation** reçoit activées les nouvelles règles *recommandées* ; les autres sont désactivées comme lors d’une mise à niveau. Une base de données compte
  comme nouvelle quand elle a été créée par une version qui connaît ce jeu de règles (son enregistrement d’installation porte `rule_set` 4.4 ou plus récent, aussi dans une
  version préliminaire encore numérotée 4.3.0) ; toute autre base est une mise à niveau. Le premier démarrage écrit cette décision
  une fois (réglage `rules.intake`), elle ne peut donc pas changer plus tard.
* **Activer d’elles-mêmes les règles recommandées d’une nouvelle version** (*Réglages pour toutes les règles*, **désactivé par défaut**). Quand il est activé, les
  règles recommandées qu’apporte une version sont activées d’elles-mêmes, une fois, avec une entrée d’audit (`rules.new_auto`) ; les autres
  restent désactivées. Sans ce réglage, **rien n’est activé pour vous**.

Sous le capot, une nouvelle règle sur laquelle personne n’a décidé a le poids 0 (la même chose que la désactiver), et la règle n’est pas exécutée du
tout quand elle a sa propre ligne de charge de traitement (elle n’est pas mesurée et n’apparaît pas comme en cours d’exécution dans Santé). Décider ne fait qu’enregistrer
la décision (réglage `rules.intake`, et `rules.accepted_version` une fois que plus rien ne porte la marque) ; la règle démarre à la prochaine
actualisation des règles, en quelques secondes. Une règle que vous aviez déjà mise au poids 0 vous-même reste désactivée. Les règles qui ne sont pas nouvelles ne sont
touchées en aucune façon.

API : `GET /api/rules` porte `since`, `recommended`, `new`, `never_quiet`, `paused` et `impact` pour chaque règle et
`new_rules` (`{version, release, total, off, recommended_off, origin}`) en tête ; `GET /api/rules/new` (tout lecteur connecté) liste
les nouvelles règles avec leur état (`waiting`, `on`, `off`) ; `POST /api/rules/new/accept` avec `{mode: all|recommended|ids|reviewed|undo, ids?}`
(`all` active chaque nouvelle règle, `recommended` les recommandées, `ids` celles nommées, `reviewed` retire les marques et n’active rien, `undo` annule
une décision : les règles redeviennent nouvelles et désactivées ; `trial` est refusé avec 400 *trials are no longer offered*, `off` est l’ancien nom de
`reviewed`) et `PUT /api/rules/new/auto` avec `{enabled}` (administrateur ; classe Configure sur un maître distant). Audités comme
`rules.new_accept`, `rules.new_reviewed` et `rules.new_auto_setting`. Voir la [référence de l’API](api.md).

## Charge de traitement

![Lignes de la page Règles : une règle mise en pause par la protection contre la surcharge avec Relancer, une règle qui alerte toujours, et une nouvelle règle avec sa marque et ses détails](../../docs/img/rules-row.png)

La **charge de traitement** est la part de son budget de temps qu’une règle a utilisée lors de ses dernières vérifications sur cette machine. Chaque règle a un budget par vérification
(une fenêtre de trafic ou une écriture de l’inventaire) : *Faible* signifie moins d’un dixième, *Moyen* moins de la moitié, *Élevé* la moitié ou plus. *Pas encore
mesuré* signifie que la règle ne s’est pas exécutée depuis le démarrage de DENIS (une règle désactivée n’est pas exécutée) ; *Non chronométré* est une règle qui s’exécute sur une minuterie toutes les quelques
secondes, pas sur du trafic, et ne coûte presque rien. Le mot figure sur **chaque** ligne de règle, avec une info-bulle qui donne les chiffres
(*0,4 ms sur 1 ms par vérification*) et dit quand la règle est chronométrée avec d’autres du même passage (une règle de la 4.2 ou antérieure partage un
passage avec ses voisines, et vos règles d’une même sorte partagent un seul chiffre). Il remplace la colonne *Cost* de la 4.4.0, qui était la
*classe* de coût pour laquelle une règle avait été construite, montrée seulement pour les nouvelles règles ; le chiffre est désormais mesuré et le même pour toutes.

Une règle qui dépasse largement son budget retarde toute la détection ; ce que DENIS fait alors se règle sous *Protection des performances* dans les
*Réglages pour toutes les règles* (voir [Quand la détection est surchargée](#quand-la-détection-est-surchargée)). Une règle que la protection a mise en pause reste
**activée** dans vos réglages, montre la marque **En pause : trop lente** et, dans ses détails, le bouton **Relancer**. Les mêmes chiffres, en
millisecondes, sont dans Santé sous *Règles de détection* ; le serveur calcule le mot (`impact` de `GET /api/rules` :
`{word: low|medium|high|not_measured|not_timed, budget_micros, measured_micros, shared_with}`).

## Qu’est-ce que cela changerait

Avant que vous enregistriez un **poids**, un **score minimal**, une **exception** ou l’**état** d’une règle (activée, désactivée), DENIS peut dire
ce que le même changement aurait fait aux alertes des 30 derniers jours, par exemple : *Au cours des 30 derniers jours, cela aurait
émis 12 alertes au lieu de 40 (28 de moins, dont 2 sur lesquelles vous avez agi).* C’est une lecture : elle ne change rien et ne bloque
jamais l’enregistrement.

* **Où il apparaît.** Une petite case *Qu’est-ce que cela changerait ?* sous le poids et *Alerter seulement à partir du score* d’une règle (aussi
  quand vous utilisez les boutons *Plus discret / Normal / Plus fort*), sous le score minimal général, sous le formulaire qui ajoute une
  exception (dès que vous avez choisi quoi excepter, avant d’appuyer sur *Ajouter*), et dans la boîte de dialogue d’une règle enregistrée à
  vous quand vous la désactivez. Elle attend un instant après la dernière frappe, pose une seule question à la fois,
  montre *Vérification des 30 derniers jours…* pendant qu’elle travaille, et dit *Impossible de vérifier ce que cela changerait* si elle échoue.
* **Ce qu’elle compte.** Les alertes émises dans la fenêtre et les alertes qu’il y aurait eu, la différence, combien parmi les
  retirées **vous avez agi** dessus (acquittées par une personne, faisant partie d’un incident, ou d’un incident qui a reçu une réponse ;
  une alerte fermée par l’horloge n’est pas comptée comme suivie d’une action), les trois appareils qui changent le plus, et un chiffre par jour.
* **Pourquoi c’est exact.** Une alerte est enregistrée avec sa règle, son appareil, son heure et son score après le poids de la règle, et les
  scores minimaux et les exceptions sont appliqués au seul endroit où une alerte est enregistrée. Donc le score enregistré, mis à l’échelle du
  nouveau poids par rapport au poids en vigueur, et jugé contre le nouveau minimum ou la nouvelle exception exactement comme le fait le chemin des alertes,
  donne ce qui aurait été émis. Deux réserves, dites dans la console : le poids en vigueur au moment d’une ancienne alerte est
  supposé être le poids enregistré aujourd’hui (les réglages ne gardent pas d’historique), un score peut donc être faux d’un point à une limite ; et un
  événement enregistré que les réglages d’aujourd’hui n’expliquent pas (par exemple le minimum général a changé depuis) est **compté tel
  qu’il était** et signalé comme *ne correspondent pas aux réglages actuels*, de sorte qu’un changement qui ne change rien donne toujours les comptes enregistrés.
* **Ce qu’elle ne prétend pas.** Elle ne peut pas voir ce qui n’a jamais été enregistré. Un changement qui **augmente** les alertes (un poids plus élevé, un
  minimum plus bas, une exception retirée, une règle activée) ne peut compter que les événements enregistrés ; elle dit donc *au moins* et
  que c’est une borne inférieure. **Retirer une exception** ne peut pas du tout être simulé (ce qu’elle masquait n’a jamais été enregistré), pas plus
  qu’un **paramètre** d’un détecteur (un seuil, une fenêtre) : cela dépend de ce que DENIS a appris sur chaque
  appareil, qui n’est pas conservé avec chaque alerte. Pour ceux-là, la réponse le dit clairement et **ne donne aucun chiffre**. Une règle désactivée
  qui n’a rien dans l’historique le dit au lieu d’afficher 0.
* **Limites.** Au plus 30 jours et 50 000 événements enregistrés sont lus, les plus récents d’abord, par pages ; si le plafond arrête la lecture, la case
  dit jusqu’où remontent les nombres. Seules les alertes des sites que vous pouvez lire sont comptées (un lecteur limité à certains sites
  ne voit que celles-là), et l’appel n’écrit rien (un test l’exécute sur une base ouverte en lecture seule).

API : `POST /api/rules/what-if` avec `{change, days?, site?}` où `change` vaut l’un de
`{kind: "weight", rule, value}`, `{kind: "min_score", rule?, value}` (sans `rule` : le minimum général ; `value: null` supprime
le minimum propre d’une règle), `{kind: "exception", rule, scope: {kind, value}}`, `{kind: "exception_remove", rule}`,
`{kind: "mode", rule, state: "on"|"off"}` (`"trial"` n’est plus proposé) ou `{kind: "param"}`. Tout lecteur connecté peut l’appeler (rôle lecteur ;
jetons d’API dans le domaine *alerts* ; la classe Configure sur un maître distant, comme l’essai à blanc). Voir la
[référence de l’API](api.md).

## Pourquoi elle a alerté, et pourquoi elle ne l’a pas fait

Deux questions que l’on se pose sur une règle : *pourquoi ai-je reçu ceci ?* et *pourquoi ceci n’a-t-il pas alerté ?* DENIS répond aux deux à partir de ce qu’il
a décidé, sans ajouter de travail pour chaque paquet. Le travail se fait là où une décision est prise, jamais par paquet ni par enregistrement.

![Une boîte de dialogue d’alerte avec Pourquoi vous recevez ceci ouvert, et le bloc Notifications avec une ligne par canal (une image d’avant la 4.6.0, quand la section s’appelait Pourquoi vous recevez ceci)](../../docs/img/alert-why.png)

* **Pourquoi vous recevez ceci.** Une alerte émise en 4.4 ou plus tard porte, dans ses détails, les réglages qui s’appliquaient à elle : le poids
  de la règle, le score minimal et d’où il venait (celui de la règle, celui pour toutes les règles, ou le standard), si les
  alertes discrètes étaient activées et le profil de discrétion de l’appareil, les exceptions qui ont été vérifiées (nommées, au plus huit, avec le
  compte des autres) et combien de décisions *C’est normal* ont été vérifiées. Depuis la 4.6.0, la fenêtre d’alerte les montre dans la
  section repliée **Score et détails de la règle** (jusqu’à la 4.6.0 **Pourquoi vous recevez ceci**, à côté de **Pourquoi ce score**), sous
  *Comment la règle l’a jugée*, après les raisons notées et avec un lien vers la règle ; un appareil dans la liste des exceptions vérifiées
  est nommé, pas montré comme `device:20`. L’en-tête de la section dit le score, le nombre de raisons, le minimum et qu’aucune
  exception ne s’appliquait. Une alerte enregistrée avant la 4.4 n’a pas ce bloc et n’y montre que ses raisons notées. Il est écrit là où une
  alerte est enregistrée, et seulement pour une alerte qui est émise ; les règles elles-mêmes ne sont pas changées.
* **Pourquoi elle n’a pas alerté.** Quand une règle décide de ne pas émettre quelque chose qu’elle allait émettre, DENIS le note : la règle, l’appareil, l’
  heure et la raison. Les 64 dernières décisions de ce genre de chaque règle sont gardées, avec un compte par raison. La même décision à propos du même
  appareil est fusionnée en une ligne avec un compte ; un appareil retenu par un délai de répétition ne pousse donc pas les autres dehors. La liste est **gardée
  en mémoire seulement** : elle commence vide après un redémarrage, et la console dit *depuis le dernier redémarrage*. Elle ne contient jamais plus de 64
  lignes pour une règle ni des lignes pour plus de 96 règles à la fois (la règle utilisée le moins récemment est supprimée en premier) ; sa mémoire est déclarée
  dans le même budget que les nouvelles règles (environ 0,7 Mo au plus).
* **Les raisons.** `learning` (l’appareil, ou tout le réseau après *Relancer le mode apprentissage*, apprend encore ; avec les jours
  restants), `below_min_score` (le score était sous le minimum), `exception` (une exception que vous avez posée couvre l’appareil ; laquelle et quand elle se termine), `expired` (une exception que vous avez posée couvrirait l’appareil mais a expiré, l’alerte a donc été émise),
  `cooldown` (la même alerte a été émise peu avant), `quiet` (enregistrée comme entrée silencieuse ; avec la raison silencieuse),
  `normal` (vous l’avez marquée comme normale), `trial` (seulement dans les enregistrements de la 4.4.0 : la règle était à l’essai), `held` (*nouvelle règle, désactivée* : une nouvelle règle désactivée tant que vous ne l’activez pas),
  `paused_by_meter` (*en pause : trop lente* : la règle a pris trop de temps et la protection contre la surcharge l’a mise en pause), `needs_traffic_analysis` (la règle a besoin d’une source qui n’est
  pas activée), `excluded_type` (la règle exclut ce type d’appareil), `off` (la règle est désactivée), `waiting` (une règle
  avec un comptage ou une séquence qui ne l’a pas encore atteint) et, depuis la 4.5, `needs_sequences` (*nécessite Séquences et
  comptages* : une règle à vous avec un comptage ou une séquence pendant que *Séquences et comptages* est désactivé ; avant la 4.5, cela était signalé comme
  `needs_traffic_analysis`), et depuis la 4.10.0 `usual` (*habituel pour cet appareil* : l’appareil le fait sur plusieurs jours et cette
  fois n’était pas plus grande que d’habitude ; `lan_sweep`). `off`, `held`, `paused_by_meter`, `trial`, `needs_traffic_analysis`, `needs_sequences`,
  et `learning` pour un appareil, sont des états plutôt que des événements : ils sont calculés quand vous demandez, pas enregistrés pendant que la
  détection s’exécute. `excluded_type` est noté par `lan_sweep` pour un point d’accès (depuis la 4.10.0).
* **Où cela apparaît.** Sur la ligne d’une règle, une petite étiquette *N non émises* (avec les comptes par raison au survol), et dans ses détails une
  section **Pourquoi elle n’a pas émis** avec les états qui l’empêchent d’émettre maintenant et ses dernières décisions. Sur un appareil, la liste
  **Règles qui ont examiné cet appareil** (la dernière décision de chaque règle, par exemple *Cooldown, 10:42, not raised*), si
  l’appareil apprend encore, et les règles qui ne jugent pas du tout (désactivées, retenues, en pause, sans source).
* **Ce qu’elle ne prétend pas.** Elle ne liste pas chaque candidat qu’une règle a regardé : une règle qui ne trouve rien d’inhabituel ne décide
  rien, et ne laisse aucune ligne. Quelques règles intégrées notent un délai de répétition là où elles en retiennent une ; les autres montrent les raisons
  décidées au seul endroit où les alertes sont enregistrées (score minimal, exceptions, discrétion, *C’est normal*, apprentissage
  relancé à la main). Les compteurs et les listes valent pour toute l’installation ; une personne limitée à certains sites ne voit que les appareils de
  ses sites et sa part des comptes.

API : `GET /api/rules/{rule}/judgements?asset=` (les dernières décisions de la règle, les comptes, les états, et avec `asset` l’apprentissage
de cet appareil) et `GET /api/assets/{id}/judgements` (le panneau de l’appareil). Tout lecteur connecté peut les appeler (rôle lecteur ; jetons d’API
dans les domaines *alerts* et *inventory* ; classe lecture sur un maître distant). Voir la [référence de l’API](api.md).

## Mode apprentissage, et oublier une référence

En plus de la période d’apprentissage initiale, un administrateur peut **continuer le mode apprentissage** pour tout le réseau pendant 1
à 7 jours (*Règles* → *Continuer le mode apprentissage*), après un changement assez grand pour que les références existantes ne
permettent plus une comparaison juste (un nouveau commutateur, un sous-réseau réadressé, un lot de nouveaux appareils). Cela ne fait que suspendre
les alertes ; chaque appareil continue d’apprendre en dessous. **Oublier toutes les données de référence apprises** (même endroit, confirmation
à saisir) est la vraie réinitialisation : les destinations, les ports, le volume et les heures actives de chaque appareil repartent de zéro.
Une destination à la fois peut être retirée de la référence d’un appareil sur son panneau, ou sous *Règles* → *Exceptions,
risques acceptés et référence*.

**Une alerte perdue n’enseigne pas le comportement à DENIS.** Quand une alerte n’a pas pu être enregistrée (la base était brièvement
indisponible), ce que la règle avait appris pour elle (les destinations et les ports de `new_destination` et `new_port`, un
serveur DHCP, DHCPv6 ou d’annonce de routeur, un résolveur DNS, une conversation industrielle, un protocole d’administration qu’un
appareil sert) est repris, de sorte que l’observation suivante
alerte à nouveau. L’état appris qui appartient à une alerte n’est écrit sur disque qu’après l’enregistrement de l’alerte elle-même ; cela
vaut donc aussi à travers un redémarrage. Le délai est de quelques millisecondes ; si la confirmation n’arrive jamais, l’enregistrement reprend après
deux minutes. Il en va de même des limites de répétition qu’une alerte perdue avait armées : la limite de six heures par connexion de
`segmentation_violation`, le jour de `new_on_port`, l’heure par réseau source d’`inbound_from_public` (pour chaque appareil que
l’alerte nommait) et la demi-heure de `new_device_burst` sont levées, de sorte que la prochaine occurrence alerte. Une règle qui échoue sur
certaines données (un défaut de DENIS, compté sous *erreurs* dans Santé) rend ce qu’elle avait appris de ces données à l’enregistrement
suivant, de sorte que ces données alertent quand elles sont revues. Un appareil dont la référence n’a pas pu être enregistrée est réessayé aux
enregistrements suivants (trois en tout).

**Un appareil impossible à lire un instant ne coûte pas son alerte.** Une règle nomme l’appareil dans son alerte ; elle lit donc
la ligne de l’appareil ; cette lecture peut échouer un instant (une base occupée, une connexion PostgreSQL perdue, un basculement). Depuis la 4.6.2,
les règles qui mémorisent quelque chose lisent d’abord l’appareil : `rogue_dhcp`, `rogue_ra`, `threat_list_match`, `arp_conflict`,
`arp_mismatch`, `ndp_mismatch`, le conflit d’adresse IPv6, `segmentation_violation`, `dns_resolver_changed` et
`inbound_from_public` n’émettent alors rien, n’apprennent rien et n’arment aucune limite de répétition ; l’observation suivante alerte donc (deux
exceptions : le compte d’alertes immédiates de `segmentation_violation` est compté avant la lecture, et la note d’un résolveur qui a bougé
avec un changement de préfixe est posée avant elle, de sorte que l’appareil suivant de ce résolveur le dit) (un port à risque
d’`inbound_from_public` qui n’est pas émis à cause du score minimal garde aussi son passage à travers les retenues). `new_destination`, `new_destination_v6`, `new_port` et
`ot_internet_exposure` rendent ce que la fenêtre de flux leur a appris, comme pour une alerte qui n’a pas pu être enregistrée. Un
constat `volume_anomaly` ou `unusual_hours` attend l’appareil et est émis lors d’une vérification ultérieure une fois que l’appareil peut être
lu ; après 15 minutes sans lecture (ou quand plus de 1 024 constats attendent), il est abandonné sans alerte et sa
limite de répétition est levée, de sorte que l’heure suivante peut l’émettre à nouveau. Une lecture échouée est journalisée, au plus une ligne toutes les cinq minutes,
qui dit combien ont échoué depuis la dernière ligne et ce qui arrive au constat ; un constat abandonné a sa propre ligne de
journal (au plus une toutes les cinq minutes, avec la règle, l’appareil et combien ont été abandonnés depuis la dernière ligne).

**Ce qu’un redémarrage conserve.** Les références, les périodes d’apprentissage et les horloges d’apprentissage des règles, les serveurs DHCP, DHCPv6
et d’annonce de routeur connus, les balayeurs et paires d’adresses connus, les conversations industrielles, les appareils en attente
de leur alerte `new_device` (enregistrés en moins de 5 secondes) et les règles en pause reviennent après un redémarrage ou sur l’autre serveur d’une
paire à haute disponibilité. Les limites de répétition (cooldowns), les marques « première fois » de vos règles et les compteurs des
règles qui comptent les répétitions vivent en mémoire seulement : après un démarrage, une condition qui dure (un scanner, un contact avec une adresse
listée, une violation de segmentation) est signalée une fois de plus, et une règle à vous avec *seulement la première fois* signale de nouveau ses premières
fois. L’apprentissage enregistré dans les 30 dernières secondes avant une fin brutale (un plantage, une coupure de courant) est perdu et appris de nouveau.

**Quand l’horloge saute.** DENIS compare l’horloge du système avec une horloge qu’on ne peut pas régler, toutes les 5 secondes. Quand
l’horloge du système se déplace de plus de cinq minutes au-delà du temps écoulé (une machine démarrée avec une horloge périmée puis
remise à l’heure par NTP, ou quelqu’un qui règle l’horloge), une période d’apprentissage encore en cours garde son temps restant
au lieu de se terminer d’un coup (vers l’avant) ou de durer plus longtemps (vers l’arrière), et le début avancé est enregistré, de sorte qu’un redémarrage le
garde. Une horloge reculée recule les limites de répétition avec elle, elles durent donc ce qu’elles doivent ; une horloge avancée abandonne les
fenêtres de volume ouvertes sans les juger (elles se fermeraient aussitôt avec un compte partiel).

Les réglages des règles peuvent être **exportés sous forme de fichier et importés** sur une autre installation (*Règles* → *Exporter sous forme de fichier* /
*Importer depuis un fichier…*) ; le fichier a la même forme que celle qu’accepte `PUT /api/rules`.

## Détails depuis la console

Des explications qui s’affichaient auparavant sur les écrans de la console. La console montre une version courte derrière le petit bouton (i) après le libellé qu’il explique ; « Plus dans la documentation » y mène ici.

* Désactivé par défaut. Quand il est activé, le trafic entre deux de vos propres appareils (un portable et le serveur de fichiers, une IHM et un automate) est enregistré comme des relations : qui parle à qui, sur quel service, et depuis quand. C’est un comportement interne que DENIS ne voit pas autrement ; ne l’activez donc que là où c’est acceptable. Prend effet immédiatement, sans redémarrage. Nécessite la comptabilisation du trafic (--flows) ou une interface miroir ; les agents distants sont activés avec --east-west. Les limites et ce qu’elles ont coupé sont sur la page Santé.

## Mettre à jour les listes livrées

Deux règles, `dynamic_dns_first_use` et `upload_to_file_share`, lisent des listes livrées avec DENIS (`data/ddns_suffixes.json`,
`data/file_share_domains.json`). Elles sont actualisées à chaque version. **Réglages, Données, « Mettre à jour automatiquement les listes fournies »**
(4.4) permet à DENIS de récupérer aussi une copie plus récente entre deux versions. C’est **désactivé par défaut, et tant que c’est désactivé, DENIS n’effectue aucun appel pour
cela** : les listes utilisées sont celles arrivées avec la version, quoi qu’on ait récupéré auparavant.

* **D’où.** L’endroit d’où DENIS obtient ses propres mises à jour : la dernière version du dépôt (`lists.json`), et `usedenis.com`
  seulement quand GitHub est injoignable et que vous autorisez l’hôte de repli sous Mises à jour logicielles. Une version démarrée avec
  `--no-update-check` ne récupère jamais. Rien sur votre réseau n’est envoyé, et la requête passe par la politique de sortie comme la
  mise à jour du programme lui-même.
* **Quand.** Aussitôt quand vous l’activez, une fois après la mise à jour de DENIS lui-même, puis une fois par semaine ; un essai échoué attend six heures.
  *Mettre à jour maintenant* n’est disponible que tant que c’est activé.
* **Signé.** Le fichier est signé avec la clé de version, comme le programme ; une copie dont la signature ne se vérifie pas n’est pas lue.
* **La liste précédente reste.** Une copie plus ancienne que la liste utilisée, beaucoup plus petite (moins de la moitié), contenant trop de noms invalides ou
  qui ne se lit pas est refusée en entier, et la raison est affichée. Seule une liste plus récente et valide est utilisée.
* **La liste des services d’IA est la seule exception (4.8.0).** Quand la signature et le format du fichier sont bons et que seul son catalogue de services d’IA
  échoue à son contrôle (un format de catalogue que cette version ne lit pas, une ligne sans source ou sans date de lecture, beaucoup plus petit, beaucoup
  trop de noms), les listes de DNS dynamique et de partage de fichiers qu’il contient sont tout de même prises. La liste des services d’IA utilisée auparavant reste
  utilisée (celle livrée avec votre version si aucune n’avait été prise avant), la page nomme la partie refusée, et Santé avertit avec le
  code `ai_catalogue_refused` et la raison. La mise à jour suivante qui porte une liste d’IA valide l’efface. Une mauvaise signature, un format de fichier
  que cette version ne lit pas, ou une liste de DNS dynamique ou de partage de fichiers en échec refuse toujours le fichier entier.
* **Pas encore publiée n’est pas un échec (4.6.2).** Une version qui ne porte pas de `lists.json` (la 4.6.0 et la 4.6.1 n’en portaient pas ; depuis la 4.6.2,
  chaque version en porte un) fait répondre aux hôtes « introuvable » (HTTP 404). Quand chaque hôte que DENIS interroge répond cela, la page dit *Aucune liste plus récente
  n’a encore été publiée* avec l’heure de la dernière vérification, en texte simple et non comme un avertissement ; les listes précédentes restent en usage et
  la prochaine vérification est l’hebdomadaire (ou celle après une mise à jour de DENIS). Un « introuvable » d’un hôte tandis que l’autre échoue
  d’une autre façon (pas de connexion, erreur du serveur) reste un échec, comme une copie qui ne se vérifie pas et une copie plus ancienne.
* **Santé** montre la dernière bonne mise à jour et le dernier échec, et avertit quand elle n’a pas fonctionné depuis deux semaines. Une liste qui n’a jamais été
  publiée n’est pas comptée comme « n’a pas fonctionné ».
* Elle ne change pas les **sources de listes de menaces** (abuse.ch, Spamhaus, la liste des sorties Tor), qui restent désactivées tant qu’on ne les active pas une par
  une, et elle ne touche pas à l’Auth-Key abuse.ch (gardée seulement pour ThreatFox et URLhaus, montrée sous Réglages, Données, Sources de listes
  de menaces).

<!-- source-sha256: 92a19574fee531d01390f0d1379d3abc9ff14ae582dce351a285a5ccc89f58b9 -->
