# Documentation DENIS

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/index.md) fait foi.*

**DENIS** (*Device Enumeration & Network Inventory Security*) trouve chaque appareil de votre réseau, tient un
inventaire que vous pouvez modifier et exporter, apprend ce qui est normal pour chaque appareil et vous prévient quand quelque chose ne l’est pas.
Il fonctionne sur les réseaux de bureau et domestiques (IT) et sur les réseaux industriels (OT).

**Trouver quelque chose :** le champ de recherche en haut de chaque page de documentation cherche dans toutes les pages, y compris les
pages de mise en place de chaque connecteur de contrôle des ports (listés dans le menu sous *Zones et stratégies*). Saisissez un ou plusieurs mots
et appuyez sur Entrée ; chaque mot doit figurer dans la même section. Les majuscules et les accents n’ont pas d’importance, et un mot
correspond aussi aux mots plus longs qui le contiennent (« switch » trouve « switches »). Chaque résultat indique la page, la section et les
mots trouvés, et mène directement à cette section. Appuyez sur `/` n’importe où sur une page de documentation pour aller au
champ de recherche (il fonctionne aussi sans JavaScript, comme un formulaire ordinaire : `/docs/search?q=your+words`).

| Je veux… | Lire |
|---|---|
| L’installer et voir mon réseau | [Démarrage rapide](quickstart.md) |
| M’orienter dans la console, onglet par onglet | [Visite de la console](tour.md) |
| Comprendre ce que signifient les chiffres et les alertes | [Concepts](concepts.md) |
| Tenir un registre des actifs (responsables, numéros de série, garanties, icônes) | [Gestion des actifs](asset-management.md) |
| Voir quelles ont été les connexions d’un appareil, et avec quelle certitude DENIS le sait (confirmé par le contenu, supposition d’après le port, non décidé) | [Ce qu’était une connexion](connection-protocols.md) |
| Voir quels noms chaque appareil a recherchés (DNS passif) | [DNS passif](passive-dns.md) |
| Chercher ce à quoi tous les appareils ont parlé dans une seule liste : par adresse, port, transport, direction ou nom recherché | [Trafic](traffic.md) |
| Voir à quels services d’IA votre réseau parle, décider lesquels sont autorisés, les voir dans des rapports enregistrés, et voir quels appareils exécutent un serveur d’IA (noms et nombres d’octets uniquement, jamais le contenu) | [Visibilité de l’IA](ai-visibility.md) |
| Voir quoi corriger en premier (services exposés, appareils retirés en ligne, responsables manquants…) | [Ordre de travail](concepts.md#ordre-de-travail), [Règles de détection › Constats](detection-rules.md#constats--des-problèmes-persistants-avec-une-solution) |
| Savoir exactement quelles détections existent et comment les régler | [Règles de détection](detection-rules.md) |
| Traiter un seul incident regroupé au lieu d’une douzaine d’alertes distinctes, avec une priorité pour vous dire quoi faire en premier | [Incidents](incidents.md) |
| Décrire comment votre réseau est censé être découpé, et être prévenu quand du trafic franchit une limite qu’il ne devrait pas franchir | [Zones et stratégies](segmentation.md) |
| Bloquer ou mettre en quarantaine un appareil, bloquer un flux ou couper un port de commutateur via un connecteur de pare-feu, contrôleur, cloud ou commutateur ; les niveaux d’automatisation expérimentaux | [Application](enforcement.md) |
| Voir quels appareils vos outils de gestion, d’annuaire, d’analyse et de protection des postes n’atteignent pas, et si les chiffres s’améliorent | [Couverture des contrôles et historique de la posture](coverage.md) |
| L’utiliser sur un réseau industriel (OT/ICS) | [Guide OT](ot-guide.md) |
| L’exploiter pour un client : utilisateurs, agents, TLS, sauvegardes | [Déploiement et administration](deployment.md) |
| Faire tourner deux nœuds sur PostgreSQL avec bascule automatique | [Haute disponibilité](high-availability.md) |
| L’exploiter pour plusieurs clients sur une seule installation, avec des comptes de techniciens MSP | [Multi-locataire](multi-tenancy.md) |
| Gérer à distance les installations DENIS propres aux clients depuis une console MSP, et envoyer un jeu de règles qu’ils acceptent | [Gestion MSP](msp-management.md) |
| Envoyer les alertes à Slack, Teams, par e-mail, à PagerDuty, Pushover, ntfy, Jira, ServiceNow ou à un webhook ; mode maintenance | [Alertes sortantes](alerting.md) |
| Laisser DENIS trier et expliquer les alertes et vous poser une question à la fois (expérimental) ; mode fantôme, approbation sur téléphone, options d’IA | [Autopilot](autopilot.md) |
| Envoyer les événements, le journal d’audit et l’inventaire à OpenObserve, les événements/constats/audit à un SIEM (syslog : CEF/LEEF/JSON), ou des documents ECS à Elasticsearch/OpenSearch | [Export](export.md) |
| Voir sur quel port de commutateur chaque appareil est branché (SNMP) | [Commutateurs](switches.md) |
| Vérifier depuis le serveur DENIS qu’un service répond : un ping, un port TCP, une question DNS ou une page web, et quand son certificat expire (expérimental) | [Contrôles de service](service-checks.md) |
| Être prévenu quand la configuration d’un commutateur Cisco a changé et si elle a été enregistrée, ou, en partie, d’un FortiGate, Palo Alto, MikroTik, UniFi ou Omada (pas ce qui a changé ni par qui ; expérimental) | [Modifications de configuration](config-changes.md) |
| Être prévenu quand quelqu’un demande une adresse que rien ne devrait utiliser (expérimental) | [Cibles silencieuses](quiet-targets.md) |
| Conserver les fichiers de configuration des commutateurs, pare-feu et contrôleurs avec l’équipement, chiffrés | [Fichiers de configuration](config-files.md) |
| Voir qui est connecté sur quel appareil à partir des enregistrements de comptabilisation de vos commutateurs ou de votre serveur RADIUS (802.1X, expérimental) | [Comptabilité RADIUS](radius-accounting.md) |
| Recevoir les lignes de journal (syslog) des commutateurs, des pare-feu et des hôtes Linux, les voir telles que l’expéditeur les a signalées, et être prévenu d’échecs de connexion répétés ou d’une modification de configuration (expérimental, désactivé par défaut) | [Entrée syslog](syslog-input.md) |
| Voir à quel point les ports de mes commutateurs sont chargés, leurs erreurs et redémarrages, et être prévenu quand une liaison choisie tombe (expérimental) | [Commutateurs › État des ports](switches.md#état-des-ports--trafic-erreurs-et-redémarrages-expérimental-460) |
| Lire la liste « À vérifier » du Tableau de bord | [Démarrage rapide › À vérifier](quickstart.md#2a-lassistant-de-configuration--un-premier-regard-sur-votre-réseau), [Commutateurs](switches.md#sur-le-tableau-de-bord-et-la-page-santé) |
| Alimenter DENIS avec un miroir par RSPAN, ERSPAN, VXLAN ou un autre tunnel | [Mise en miroir par tunnel](tunnel-mirroring.md) |
| Voir ce que DENIS ne peut pas voir, et où placer le capteur | [Ce que DENIS ne peut pas voir](visibility.md) |
| Comprendre pourquoi un produit IDS, IPS ou de protection des postes signale DENIS comme un balayage de ports, et que faire | [Outils de sécurité susceptibles de signaler DENIS](security-tools.md) |
| Laisser un assistant IA lire DENIS (quels incidents sont ouverts, ce qu’on sait d’un appareil) via MCP, et voir la trace de chaque appel (expérimental, désactivé par défaut) | [Assistants IA (MCP)](mcp.md) |
| L’exécuter dans Docker | [Docker](docker.md) |
| Sauvegarder et restaurer, charger des données de démonstration, surveiller DENIS lui-même, dimensionner une installation | [Exploitation](operations.md) |
| Mettre le logo du client, les couleurs et le mode jour/nuit sur le portail | [Image de marque](branding.md) |
| Garder DENIS à jour (journal des versions, installer maintenant ou plus tard, sauvegarde automatique, agents distants, si GitHub est injoignable) | [Mises à jour](updates.md) |
| Passer à la 4.11 (la base de données, l’ordre des mises à jour MSP et les invitations, la seconde signature) | [Mise à niveau vers la 4.11](updates.md#mise-à-niveau-vers-la-411) |
| Passer à la 4.6 (la copie faite avant que la base de données ne soit modifiée, les réponses automatiques retenues jusqu’à la confirmation de la mise à jour, le retour arrière sans restauration) | [Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460), [Jamais au milieu d’une action d’application](updates.md#jamais-au-milieu-dune-action-dapplication) |
| Passer à la 4.4 (le changement à sens unique des secrets stockés, le chemin du retour, les nouvelles règles qui arrivent désactivées) et voir ce que la 4.4.0 ne fait pas | [Mise à niveau vers la 4.4](updates.md#mise-à-niveau-vers-la-44), [Limites connues de la 4.4.0](updates.md#limites-connues-de-la-440) |
| Passer à la 4.3 (ce qui change pour les administrateurs, la clé abuse.ch) et voir ce que la 4.3.0 ne fait pas | [Mise à niveau vers la 4.3](updates.md#mise-à-niveau-vers-la-43), [Limites connues de la 4.3.0](updates.md#limites-connues-de-la-430) |
| Voir ce qui a été testé sur du matériel réel et ce qui ne l’a été que sur un simulateur | [Validation de l’application](nac/validation.md) |
| Évaluer ou durcir sa sécurité | [Sécurité](security.md) |
| Changer les clés qui protègent les secrets stockés, conserver une copie de la clé maîtresse protégée par une phrase secrète, déplacer un locataire avec ses secrets | [Gestion des clés](key-management.md) |
| Obtenir la nomenclature logicielle, ou voir comment DENIS est préparé au Cyber Resilience Act de l’UE (non certifié) | [SBOM](https://github.com/stefanmesaros/denis/blob/main/docs/compliance/SBOM.md), [Préparation au CRA](https://github.com/stefanmesaros/denis/blob/main/docs/compliance/CRA.md) |
| Aider à tester DENIS et signaler ce que je trouve | [Tester DENIS](community-testing.md) |
| Savoir ce que couvre l’édition Community et comment fonctionne une licence commerciale | [Licence](licensing.md) |
| Automatiser ou intégrer | [Référence de l’API](api.md) |
| Quelque chose ne fonctionne pas | [Dépannage](troubleshooting.md) |

## Ce que fait DENIS

1. Il **découvre** les appareils passivement (il écoute : ARP, DHCP, mDNS, SSDP, LLDP/CDP, protocoles industriels) et,
   en option, activement (un balayage ARP poli, un ping et un balayage de ports léger des appareils ordinaires).
2. Il **identifie l’empreinte** de chacun : fabricant, type d’appareil, système d’exploitation, services ouverts, avec une explication
   du *pourquoi* de son avis.
3. Il le **suit** : un nom, un responsable, un emplacement, un numéro de série, une étiquette d’inventaire, une date de garantie, une criticité et une icône que
   *vous* tenez à jour, avec un historique complet des modifications.
4. Il **apprend** le comportement normal de chaque appareil et lève des **alertes notées** (0–100) quand il change.
5. Il **produit des rapports** : liste des appareils classés par risque, alertes, constats permanents, éléments de preuve de conformité, tendances, exports CSV et
   rapports enregistrés ou imprimables.

## Ce que DENIS n’est pas

* Ce n’est pas un système de *prévention* des intrusions : il n’est pas placé en coupure, et par défaut il observe et alerte, et
  ne bloque rien de lui-même. Quand un administrateur active l’application des mesures, DENIS peut bloquer ou mettre en quarantaine un appareil,
  bloquer un flux, mettre fin à ses sessions ou couper un port de commutateur via 22 types de connecteurs, chaque action étant confirmée par un
  administrateur ([Application](enforcement.md), [Désactiver un port](switches.md#désactiver-un-port)). L’application
  automatique par des règles (niveau (b)) et la possibilité de laisser Autopilot bloquer (niveau (c)) sont expérimentales et désactivées par défaut.
* Ce n’est pas un scanner de vulnérabilités : il ne teste pas les mots de passe et n’exploite rien. Il signale les services risqués
  exposés (Telnet, RDP, …) et les comportements inhabituels.
* Il ne voit que ce qui lui parvient. Sur un réseau commuté normal, un collecteur voit le trafic de diffusion et son propre
  trafic. Pour analyser le trafic de tout le réseau, placez-le sur un **port miroir (SPAN)** ou sur la passerelle
  (voir [Concepts › Visibilité](concepts.md#visibilité--ce-quon-voit-depuis-où)).

<!-- source-sha256: 9cf29d3a258c0402bb09c926af7bad9278588c577b74f820a56f203945fb317b -->
