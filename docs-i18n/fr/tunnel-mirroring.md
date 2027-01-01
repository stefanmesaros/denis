# Miroirs par VLAN et par tunnels (RSPAN, ERSPAN, VXLAN)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/tunnel-mirroring.md) fait foi.*

DENIS apprend ce qui est sur un réseau à partir des trames qu’il voit. La façon la plus simple de lui montrer le trafic d’un commutateur est un port miroir (SPAN) local câblé sur une carte réseau libre (`--mirror-iface`, ou Réglages > Capture > Interface réseau). Cette page couvre les autres façons dont un miroir atteint DENIS :

| Livraison | Ce que reçoit le collecteur | Option de DENIS |
| --- | --- | --- |
| Port SPAN local | les trames mises en miroir, telles qu’elles étaient | `--mirror-iface` |
| RSPAN | les trames mises en miroir, transportées dans un VLAN dédié (balise 802.1Q) à travers les commutateurs | `--mirror-iface` (rien d’autre à activer) |
| ERSPAN | les trames mises en miroir dans du GRE/IP, routées vers l’adresse IP du collecteur | `--tunnel-mirror erspan` |
| Mise en miroir du trafic AWS VPC, Azure vTAP, autres miroirs VXLAN | les trames mises en miroir dans du VXLAN (UDP 4789) | `--tunnel-mirror vxlan` |

État de cette fonction : nouvelle en 4.1.0, **vérifiée sur des trames construites à la main et des captures publiques d’exemple seulement, pas encore sur de vrais commutateurs ni miroirs cloud**. Voir « Vérifié et non vérifié » à la fin.

## RSPAN et trames balisées VLAN

RSPAN (SPAN distant) copie le trafic mis en miroir dans un VLAN spécial transporté sur les trunks jusqu’à un commutateur qui a le collecteur sur l’un de ses ports. Le collecteur voit alors des trames Ethernet ordinaires, chacune avec une balise 802.1Q dont l’identifiant de VLAN est le VLAN RSPAN (certaines conceptions utilisent des balises externes 802.1ad « QinQ », ou deux balises 802.1Q). DENIS n’a rien à activer pour cela : la balise est traversée.

Ce que DENIS fait des balises :

- Le filtre de capture du noyau admet une trame ARP, IPv4, IPv6, DHCP, mDNS/SSDP, LLDP, CDP, PROFINET ou GOOSE avec **aucune balise, une balise (802.1Q ou 802.1ad) ou deux balises** partout où il admet la trame non balisée. Une troisième balise n’est ni admise ni décodée.
- Chaque décodeur (ARP, DHCP, mDNS, SSDP, signatures TCP, flux, DNS passif, IPv6, LLDP/CDP, les protocoles industriels) lit la même trame de la même façon qu’elle porte 0, 1 ou 2 balises.
- Depuis la 4.1, DENIS **enregistre** l’identifiant de VLAN d’une trame mise en miroir (sa balise la plus externe ou,
  pour une trame ERSPAN sans balise propre, le VLAN de l’en-tête ERSPAN) comme **élément de preuve** sur l’appareil
  (« Vu sur le VLAN 10, 20 via eth1 » dans le panneau de l’appareil). Il ne change pas ce qu’un appareil *est* : un
  appareil reste son adresse MAC sur un site, et une MAC vue sur deux VLAN est **un seul appareil**, marqué
  « plusieurs VLAN : vérifier qu’il s’agit d’un seul appareil » (une passerelle, un routeur ou un commutateur de
  couche 3 n’est jamais marqué : il a une interface dans chaque VLAN). Seule la balise externe d’une trame doublement
  balisée est lue. Voir [ce qui est annoté et ce qui n’est pas
  fusionné](#les-vlan-en-41--ce-qui-est-annoté-et-ce-qui-nest-pas-fusionné). (Les données SNMP du commutateur donnent
  toujours le VLAN de chaque appareil, voir *Réseau → Équipements*.)

Linux contre macOS et Windows : beaucoup de cartes réseau Linux retirent la balise 802.1Q la plus externe avant que la trame atteigne la bibliothèque de capture, le filtre du noyau voit donc une trame non balisée. Sous macOS, avec Npcap sous Windows et sur les cartes Linux sans délestage VLAN, la balise reste dans les octets et l’EtherType externe est 0x8100 (ou 0x88a8). Le filtre et l’analyseur de DENIS gèrent les deux. Si vous voulez voir les balises sous Linux, `ethtool -K <iface> rxvlan off` les garde dans la trame. Le décodage n’en a pas besoin, mais **l’enregistrement du VLAN si** : si votre carte réseau retire la balise avant que la bibliothèque de capture voie la trame, DENIS ne voit aucun VLAN, n’en enregistre aucun et juge chaque revendication d’adresse exactement comme avant la 4.1 (le sens sûr). Qu’une carte et une version de libpcap données livrent ou non la balise dépend du pilote ; vérifiez sur votre propre équipement, et désactivez le délestage sur l’interface de capture si le panneau de l’appareil ne montre aucun VLAN alors que le miroir en transporte.

### Les VLAN en 4.1 : ce qui est annoté et ce qui n’est pas fusionné

- **Même adresse dans deux VLAN.** L’ARP ne franchit pas une frontière de VLAN, deux appareils revendiquant la même adresse depuis deux VLAN *différents* sont donc généralement deux réseaux qui utilisent la même plage privée, pas un empoisonnement. DENIS lève tout de même le conflit (par défaut, `alert`, gravité inchangée) mais le dit dans l’alerte : « seen in different VLANs (10 and 20); usually address reuse, not spoofing ». L’administrateur peut choisir `quiet` (réglage `cross_vlan_conflicts` des réglages du bruit, API `PUT /api/noise {"cross_vlan_conflicts": "quiet"}`) : un tel conflit est alors rangé dans le flux silencieux avec la raison `other_vlan`. Il n’est **jamais** silencieux quand l’adresse revendiquée est celle de la passerelle ou quand le revendiquant revendique trois adresses ou plus, dans l’un ou l’autre mode. Une trame sans VLAN visible compte comme « le même VLAN que n’importe quoi », une capture non balisée se comporte donc exactement comme avant.
- **Miroirs de réseaux séparés (4.3).** Deux interfaces miroir d’un même DENIS qui portent deux réseaux différents peuvent toutes deux utiliser le VLAN 10. Par défaut, toutes les interfaces forment un seul réseau (un miroir et l’interface principale voient généralement le même), la même adresse dans le VLAN 10 sur les deux est donc un simple conflit, comme avant. Placez les interfaces dans des réseaux séparés (`PUT /api/interfaces/capture/l2-domains`, par exemple `{"networks": {"eth1": "Plant A", "eth2": "Plant B"}}`) et DENIS les traite comme deux réseaux : l’alerte dit « seen in two separate networks (VLAN 10 of Plant A and VLAN 10 of Plant B) », le même choix `quiet` s’applique, et à l’intérieur d’un réseau une trame non balisée compte toujours comme « le même VLAN que n’importe quoi ».
- **Pas fusionné, pas deviné.** Tant que deux VLAN revendiquent une adresse, un résultat qui ne nomme un appareil que par son adresse (un scan de ports, une bannière, une sonde de service) est ignoré et compté (`denis_identity_ambiguous_ip_skips_total`) au lieu d’être placé sur l’un des deux appareils. L’index des adresses garde le premier détenteur ; l’ambiguïté se termine une heure après la dernière revendication inter-VLAN.
- **Un point de capture routé.** Un miroir d’une liaison routeur-pare-feu porte les paquets sortants de chaque hôte avec la MAC du *routeur*. Avant la 4.1, cela faisait « revendiquer » par le routeur chaque adresse d’hôte et levait `arp_conflict` nommant le routeur. L’adresse source d’un paquet sortant ne lie désormais qu’une adresse que personne ne détient, ne lève jamais de conflit, et un appareil dont les paquets portent huit adresses source différentes ou plus en dix minutes est traité comme un relais : rien ne lui est lié. **Limite :** un hôte qui usurpe des adresses source uniquement dans le trafic sortant n’est donc plus signalé par ce chemin (sa propre revendication ARP l’est toujours).
- **Pas en 4.1 :** les espaces d’adresses (VRF), un domaine de couche 2 comme partie de l’identité d’un appareil, la scission d’une MAC en deux appareils, la balise interne d’une trame doublement balisée, les sources par session de tunnel. Une adresse MAC que partagent deux machines clonées reste un seul appareil (marqué, non scindé).

### Ne faites pas se chevaucher vos miroirs

Chaque source de capture (l’interface principale, chaque `--mirror-iface`) compte son propre trafic et les comptes
sont **additionnés**. Deux sources qui voient les mêmes paquets (une session de commutateur mise en miroir vers deux
cartes réseau, un TAP et un SPAN de la même liaison, un ERSPAN livré sur deux interfaces) comptent donc chaque octet
deux fois. Par défaut, DENIS ne supprime pas les doublons ([Paquets en double d’un
miroir](deployment.md#paquets-en-double-dun-miroir) le peut, par interface et entre interfaces). Il estime le
chevauchement : quand les plus grandes conversations de deux sources concordent en octets (à 10 % près) pendant trois
fenêtres de dix secondes de suite, Santé dit « Les sources de capture eth0 et eth1 semblent voir le même trafic ; les
volumes de trafic sont comptés deux fois », et `denis_capture_source_overlap_ratio{a,b}` montre le ratio. Un TAP qui
donne chaque sens sur sa propre interface ne le déclenche pas (chaque sens n’existe que sur une source). La meilleure
correction se fait sur le commutateur : mettez chaque liaison en miroir une seule fois. L’estimation est approximative
(les 2 000
plus grandes conversations par fenêtre, fenêtres non alignées) : une indication, jamais une correction.

Le filtre est la même expression trois fois : pour une trame non balisée, puis derrière `vlan and` pour une balise, puis derrière un second `vlan and` pour deux balises. Le mot-clé `vlan` de libpcap déplace le décalage de chaque terme qui le suit, et les décalages s’additionnent, les clauses balisées sont donc toujours les derniers termes. Avec la comptabilité des flux activée (chaque interface miroir), le filtre admet aussi une trame encore balisée par son EtherType interne à des décalages fixes, sans le mot-clé `vlan`, pour qu’une capture dont le pilote garde la balise dans la trame ne dépende pas de la façon dont libpcap traite `vlan` sous Linux.

### Configurer RSPAN (Cisco Catalyst, IOS / IOS-XE)

Vérifiez par rapport à la documentation de votre micrologiciel ; les commandes diffèrent selon le modèle et la version (certains commutateurs d’accès nécessitent un port réflecteur).

Sur chaque commutateur du chemin (et le commutateur source), définissez le VLAN RSPAN :

    vlan 999
     name RSPAN
     remote-span

Sur le commutateur source :

    monitor session 1 source interface Gi1/0/1 both
    monitor session 1 destination remote vlan 999

Sur le commutateur de destination (celui qui a la carte réseau de DENIS sur le port Gi1/0/24) :

    monitor session 1 source remote vlan 999
    monitor session 1 destination interface Gi1/0/24

Câblez Gi1/0/24 à la carte réseau nommée dans `--mirror-iface`. La carte n’a besoin d’aucune adresse IP.

## Miroirs livrés sous forme de paquets IP (ERSPAN, VXLAN, Geneve, GRE)

Un commutateur peut mettre un port en miroir vers un collecteur qui n’est pas sur le même câble : ERSPAN enveloppe chaque trame mise en miroir dans un paquet GRE adressé à l’adresse IP du collecteur. Les clouds font de même avec VXLAN (mise en miroir du trafic AWS VPC, TAP de réseau virtuel Azure). Pour DENIS, cela arrive comme un trafic IP ordinaire sur une carte réseau normale. Avec un tunnel activé, DENIS regarde à l’intérieur de ces paquets et analyse la trame **mise en miroir** exactement comme si elle venait d’un port miroir local.

Ce que cela fait et ne fait pas :

- Le paquet externe (de la boucle du commutateur au collecteur, ou de l’interface réseau cloud au collecteur) n’est **jamais** montré à l’analyse. Le commutateur et le collecteur ne deviennent pas des appareils et leurs adresses n’apparaissent pas dans les enregistrements de flux. Les paquets sont seulement comptés (voir « Compteurs »).
- Seules les trames que vous activez sont décodées. Rien ne change pour une capture qui ne demande pas de tunnels, et le filtre de capture du noyau n’est élargi que pour les types que vous activez.
- Un seul niveau de tunnel. Une trame mise en miroir qui est elle-même l’un de ces tunnels (un réseau de recouvrement transporté dans un miroir) est abandonnée et comptée comme `nested`.
- L’identifiant de VLAN de la trame mise en miroir (ERSPAN le porte dans son en-tête) est enregistré comme élément de preuve sur l’appareil quand la trame interne n’a pas de balise propre (voir ci-dessus) ; l’identifiant de session ERSPAN n’est qu’une étiquette de compteur.

### L’activer

En ligne de commande, sur `run` et sur `agent` :

    denis run --iface eth0 --tunnel-mirror erspan
    denis run --iface eth0 --tunnel-mirror erspan,vxlan --flows

`--tunnel-mirror` accepte une liste séparée par des virgules. `--erspan` est un raccourci caché pour `--tunnel-mirror erspan` ; utilisez la liste dans la documentation et les scripts.

| Valeur | Décode | Terme ajouté au filtre du noyau |
| --- | --- | --- |
| `erspan` | protocole GRE 0x88BE (ERSPAN Type II) et 0x22EB (ERSPAN Type III) | `ip proto 47` (et `ip6 proto 47` avec `--ipv6`) |
| `gre` | protocole GRE 0x6558 (pontage Ethernet transparent, comme l’envoient `gretap` de Linux et Open vSwitch) | `ip proto 47` |
| `vxlan` | port UDP 4789 (RFC 7348) | `ip and udp dst port 4789` (et la forme `ip6`) |
| `geneve` | port UDP 6081 (RFC 8926) | `ip and udp dst port 6081` (et la forme `ip6`) |

Listes d’autorisation facultatives :

- `--erspan-session <ID>` (répétable, 0-1023) : seules les sessions de miroir avec ces identifiants de session ERSPAN sont analysées. Tout le reste est abandonné et compté comme `filtered`.
- `--tunnel-vni <VNI>` (répétable, 0-16777215) : la même chose pour les identifiants de réseau VXLAN et Geneve.
- `--tunnel-source <IP or CIDR>` (répétable) : seuls les paquets de tunnel dont l’adresse source externe est dans la liste (l’adresse d’origine ERSPAN du commutateur, l’interface cloud) sont déballés. Un paquet d’une autre source est compté comme `source` et analysé comme le paquet ordinaire qu’il est, il apparaît donc comme une connexion de l’appareil qui l’a envoyé (depuis la 4.10.1 ; avant, il était ignoré).
- `--tunnel-dest <IP or CIDR>` (répétable, depuis la 4.10.1) : seuls les paquets de tunnel envoyés à une adresse de la
  liste, normalement celle du collecteur, sont déballés ; les paquets vers d’autres adresses sont du trafic ordinaire.
  Réglez-le quand DENIS voit aussi les tunnels des autres, par exemple sur un port miroir.

**Un tunnel n’est pas authentifié.** Sans ces listes, DENIS déballe chaque paquet GRE ou VXLAN des types activés que voit sa capture, quelle que soit l’adresse à laquelle il est envoyé, pas seulement les paquets vers l’adresse du collecteur. Quiconque peut faire passer un tel paquet devant la capture peut injecter des trames que DENIS analyse comme du trafic mis en miroir : un appareil inventé, une réponse ARP ou DHCP forgée. Santé vous le rappelle tant qu’un tunnel est activé et qu’aucun `--tunnel-source` n’est réglé. Un port miroir local n’accorde la même confiance qu’à ceux qui peuvent se brancher sur le réseau surveillé. Réglez `--tunnel-source` sur l’adresse de l’émetteur (une adresse peut être falsifiée par un appareil du même réseau, réglez donc aussi `--tunnel-dest`), et restreignez aussi qui peut joindre le collecteur avec un pare-feu (et, dans un cloud, un groupe de sécurité ou groupe de sécurité réseau qui n’autorise UDP 4789 que depuis la source du miroir).

Sur `run`, **Réglages > Capture > Interface réseau > Avancé > Tunnels de miroir** active et désactive les quatre mêmes types. Un choix enregistré l’emporte sur la ligne de commande (un « none » enregistré aussi) ; il s’applique après le redémarrage de DENIS, comme le choix d’interface, parce que le filtre du noyau est construit à l’ouverture de la capture. Les listes d’autorisation de session, de VNI, de source et de destination n’existent qu’en ligne de commande.

Les paquets externes IPv6 ne sont examinés qu’avec `--ipv6`. Un tunnel décode sur chaque interface de capture (la principale et chaque `--mirror-iface`) ; pour que le trafic mis en miroir soit comptabilisé comme flux ou décodé comme protocoles industriels, la capture a besoin du filtre large, comme pour tout miroir (`--flows`, une interface miroir ou `--profile ot`).

### Ce qui est accepté exactement

Tout le reste sur ces protocoles est compté comme abandonné, jamais deviné.

- **Externe** : Ethernet (jusqu’à deux balises VLAN sont traversées), puis IPv4, ou IPv6 avec `--ipv6` et aucun en-tête d’extension sauf un en-tête de fragment. Protocole 47 (GRE) ou UDP.
- **GRE** (RFC 2784 avec les champs clé et séquence de la RFC 2890) : les champs somme de contrôle, clé et séquence sont sautés selon leurs bits de drapeau, et une somme de contrôle présente est vérifiée (une mauvaise est abandonnée comme `checksum` ; elle ne peut pas être vérifiée sur une capture raccourcie par la longueur d’instantané). Le bit de routage, le bit de route source stricte, les bits de contrôle de récursion et une version GRE non nulle sont refusés (`unsupported`).
- **ERSPAN Type II** (protocole GRE 0x88BE) : un en-tête de 8 octets dont le champ version doit valoir 1 (sinon `version`) ; l’identifiant de session de 10 bits et le bit de troncature sont lus. La trame Ethernet mise en miroir suit.
- **ERSPAN Type III** (protocole GRE 0x22EB) : un en-tête de 12 octets dont le champ version doit valoir 2, le type de trame doit valoir 0 (Ethernet ; le type 2, un paquet IP sans en-tête Ethernet, est `unsupported`), un sous-en-tête de plateforme de 8 octets quand le bit O est positionné, puis la trame Ethernet. Le sens (entrant ou sortant) est lu mais non utilisé.
- **ERSPAN « Type I »** (un paquet GRE avec le protocole 0x88BE et aucun en-tête ERSPAN) n’est **pas** accepté : on ne peut pas le distinguer d’un en-tête Type II malformé, et aucune spécification n’est disponible pour le vérifier.
- **GRE simple** (`gre`, protocole 0x6558) : la trame Ethernet suit directement l’en-tête GRE.
- **VXLAN** : octet de drapeaux 0x08 (VNI valide), ou 0x88 (avec le bit de politique de groupe) ; les octets réservés sont ignorés comme l’exige la RFC 7348 ; tout le reste (VXLAN-GPE, bits de drapeau réservés) est `unsupported`. La somme de contrôle UDP n’est pas vérifiée (les émetteurs VXLAN envoient couramment 0).
- **Geneve** : version 0, type de protocole 0x6558, options sautées d’après leur longueur ; une trame OAM ou une avec le bit des options critiques est `unsupported` (leur signification n’est pas comprise, la trame n’est donc pas devinée).
- **Paquets marqueurs ERSPAN** (UDP 8880, premiers octets 00 40 22 eb) qu’un commutateur Cisco Nexus envoie à côté de ses sessions portent un horodatage, pas une trame mise en miroir : comptés comme `marker`. (Reconnus d’après les deux captures Nexus du wiki de Wireshark ; l’agencement des champs n’est documenté nulle part où DENIS pourrait le vérifier, seul ce préfixe est donc apparié.)
- **Bornes** : la trame mise en miroir doit faire au moins 14 et au plus 9 216 octets (`inner_size`) ; chaque champ de longueur est vérifié par rapport au paquet et à la longueur sur le câble que rapporte la capture (une longueur « mensongère » est `malformed`) ; un paquet externe qui est un **fragment** IP n’est pas réassemblé (`fragment` ; les fragments suivants d’un datagramme ne disent pas ce qu’ils portent : avec une liste de sources ou de destinations ci-dessus, chaque fragment GRE ou UDP suivant depuis et vers des adresses des listes est ignoré ; sans liste, seulement ceux d’un datagramme dont le premier fragment était un paquet de tunnel, et les autres sont lus comme du trafic ordinaire (4.10.1)) ; rien n’est alloué par paquet.

### Compteurs, Santé et métriques

`/metrics` (exposition Prometheus, comme les autres métriques `denis_`) :

| Métrique | Signification |
| --- | --- |
| `denis_tunnel_frames_total{kind}` | trames mises en miroir décapsulées et analysées ; `kind` vaut `erspan2`, `erspan3`, `gre`, `vxlan`, `geneve` |
| `denis_tunnel_dropped_total{reason}` | paquets de tunnel ignorés : `fragment`, `malformed`, `unsupported`, `version`, `checksum`, `filtered`, `inner_size`, `nested`, `marker` ; et `source`, compté ici mais analysé comme un paquet ordinaire |
| `denis_tunnel_session_frames{kind,session}` | trames par identifiant de session ERSPAN ou VNI VXLAN/Geneve depuis le démarrage (au plus 1 024 sessions sont suivies ; les autres ne sont pas listées) |
| `denis_tunnel_seen_while_off_total{kind}` | paquets ERSPAN ou VXLAN arrivés pendant que ce décodeur était désactivé |

La page Santé le dit quand du trafic de tunnel atteint le collecteur alors que c’est désactivé (« du trafic GRE/ERSPAN atteint ce collecteur, mais son décodage est désactivé ... --tunnel-mirror erspan »), quand une part régulière des paquets de tunnel arrivent fragmentés (voir MTU ci-dessous), et quand des tunnels de n’importe quel émetteur sont déballés.

`denis replay capture.pcap` décode chaque type de tunnel trouvé dans un fichier de capture et affiche une ligne « mirror tunnels: N mirrored frames decoded, M tunnel packets skipped (...) ». Une capture faite avec `tcpdump -i eth0 -w erspan.pcap 'ip proto 47 or udp port 4789'` sur le collecteur se rejoue comme le réseau mis en miroir.

### Quelle interface, et ce dont le collecteur a besoin

- Le tunnel est adressé à une **adresse IP du collecteur**. La source du miroir doit pouvoir router vers elle. Capturez sur l’interface qui possède cette adresse : normalement la même carte réseau que `--iface`, une interface ordinaire, pas un port miroir. Elle n’a pas besoin du mode promiscuité (les paquets lui sont adressés) ; DENIS le demande quand même là où le pilote le permet.
- Le noyau du collecteur n’écoute pas le GRE ni le VXLAN, il répond donc à chaque paquet par un ICMP « protocole/port injoignable » vers le commutateur. La capture a lieu avant le pare-feu, les abandonner ne perd donc rien et arrête les réponses :

      iptables -I INPUT -p gre -j DROP
      iptables -I INPUT -p udp --dport 4789 -j DROP

- Une interface miroir sans adresse IP (`--mirror-iface`, pour un SPAN local) ne peut pas recevoir de tunnel : utilisez l’interface qui a l’adresse.
- ERSPAN nécessite le trafic mis en miroir de chaque session que le commutateur envoie (plusieurs sessions peuvent aller vers un collecteur, distinguées par l’identifiant de session et l’adresse source).

### MTU et fragmentation

Le tunnel ajoute un en-tête à chaque trame mise en miroir : ERSPAN Type II fait 20 (IPv4) + 8 (GRE avec numéro de séquence) + 8 (ERSPAN) = **36 octets** en plus de la trame Ethernet mise en miroir, Type III 40 ou 48, VXLAN 20 + 8 + 8 = 36 (50 avec l’en-tête Ethernet externe, le chiffre que citent les fabricants). Une trame mise en miroir de 1 514 octets devient donc un paquet d’environ 1 550 octets, qui ne tient pas sur un chemin ordinaire de 1 500 octets. Ce qui se passe alors dépend de l’émetteur : il fragmente le paquet externe (DENIS **ne réassemble pas** les fragments, ces trames sont donc perdues et comptées comme `fragment`), ou tronque la trame mise en miroir (bit `T` d’ERSPAN), ou l’abandonne.

Corrigez sur le chemin : augmentez le MTU entre la source du miroir et le collecteur d’au moins 60 octets au-delà de la plus grande trame mise en miroir (des trames jumbo de 9 000 octets de bout en bout sont la réponse propre), ou dites au commutateur de tronquer les trames mises en miroir là où il le peut (beaucoup de sources ERSPAN ont un réglage `mtu` ou de troncature ; ce sont les en-têtes qui identifient un appareil). La capture elle-même conserve les 1 600 premiers octets de chaque paquet ; une trame mise en miroir plus grande est analysée à partir de sa première partie et sa longueur complète est toujours comptée d’après les en-têtes externes.

### Débit

Chaque octet mis en miroir arrive de nouveau sous forme d’octets de tunnel plus environ 50 octets par trame, sur une carte réseau normale. Un port de 10 Gbit/s mis en miroir vers une carte de collecteur de 1 Gbit/s perd des paquets, et la perte est silencieuse sur le commutateur ; DENIS montre les pertes du noyau sur la page Santé. Mesurez avec `examples/tunnel_decap_bench.rs` (`cargo run --release --example tunnel_decap_bench`) : décapsuler une trame coûte un petit multiple du coût d’examen d’une trame ordinaire. Préférez mettre en miroir les ports dont vous avez besoin (liaisons montantes, ports de serveurs), pas tout, et utilisez la liste d’autorisation de sessions quand un commutateur envoie plusieurs sessions vers un seul collecteur.

### Configurer l’émetteur

Vérifiez chaque exemple par rapport à la documentation de votre micrologiciel : la syntaxe diffère selon les versions et les modèles, et ces exemples n’ont pas été exécutés sur du matériel réel (voir « Vérifié et non vérifié »). `192.0.2.10` est le collecteur, `192.0.2.1` le commutateur.

**Cisco IOS-XE (Catalyst 9000 et autres qui prennent en charge les sessions source ERSPAN)**

    monitor session 1 type erspan-source
     source interface GigabitEthernet1/0/1
     destination
      erspan-id 100
      ip address 192.0.2.10
      origin ip address 192.0.2.1
     no shutdown

**Cisco NX-OS (Nexus)**

    monitor session 1 type erspan-source
      erspan-id 100
      vrf default
      destination ip 192.0.2.10
      source interface ethernet 1/1 both
      no shut

NX-OS choisit aussi le type d’en-tête par session (`header-type 2` ou `3`) sur les versions qui prennent en charge le Type III ; les deux sont décodés. Un commutateur Nexus envoie en plus des paquets marqueurs (voir ci-dessus).

**Arista EOS** peut mettre en miroir vers une destination de tunnel GRE sur certaines plateformes (`monitor session ... destination tunnel mode gre ...`). Les options exactes et le type de protocole GRE envoyé diffèrent selon la plateforme ; **vérifiez qu’il envoie de l’ERSPAN (protocole GRE 0x88BE) ou du simple Ethernet-dans-GRE (0x6558)** et activez `erspan` ou `gre` en conséquence.

**Juniper, MikroTik, Ubiquiti, FS et autres** : non couverts. La diffusion par le renifleur de paquets de MikroTik utilise TZSP (UDP 37008) et n’est **pas** prise en charge. Utilisez un miroir ERSPAN ou Ethernet-dans-GRE d’un fabricant s’il en a un, et dites lequel dans un rapport d’anomalie avec une capture faite sur le collecteur : `tcpdump -i <iface> -w erspan.pcap -c 200 'ip proto 47 or udp port 4789'`.

**Un hôte Linux comme émetteur** (utile pour un premier test sans commutateur ; iproute2 et le noyau documentent ceci) :

    # ERSPAN Type II toward the collector, session id 100
    ip link add dev erspan1 type erspan local 192.0.2.1 remote 192.0.2.10 seq key 100 erspan_ver 1 erspan 123
    ip link set erspan1 up
    # mirror everything arriving on eth1 into it
    tc qdisc add dev eth1 ingress
    tc filter add dev eth1 parent ffff: matchall action mirred egress mirror dev erspan1

    # the same as plain Ethernet-in-GRE or VXLAN (VNI 42)
    ip link add dev gretap1 type gretap local 192.0.2.1 remote 192.0.2.10
    ip link add dev vxlan1 type vxlan id 42 dstport 4789 local 192.0.2.1 remote 192.0.2.10

### Mise en miroir du trafic AWS VPC

AWS copie le trafic d’une interface réseau source vers une cible en VXLAN (UDP 4789). La cible peut être une interface réseau de l’instance qui exécute DENIS. Les sources et les cibles doivent être des types d’instances pris en charge (AWS documente lesquels ; les instances basées sur Nitro au moment de la rédaction).

    aws ec2 create-traffic-mirror-target --network-interface-id eni-0target...
    aws ec2 create-traffic-mirror-filter --description "all"
    aws ec2 create-traffic-mirror-filter-rule --traffic-mirror-filter-id tmf-... \
        --traffic-direction ingress --rule-number 100 --rule-action accept \
        --source-cidr-block 0.0.0.0/0 --destination-cidr-block 0.0.0.0/0
    aws ec2 create-traffic-mirror-filter-rule --traffic-mirror-filter-id tmf-... \
        --traffic-direction egress --rule-number 100 --rule-action accept \
        --source-cidr-block 0.0.0.0/0 --destination-cidr-block 0.0.0.0/0
    aws ec2 create-traffic-mirror-session --network-interface-id eni-0source... \
        --traffic-mirror-target-id tmt-... --traffic-mirror-filter-id tmf-... \
        --session-number 1 --virtual-network-id 42

Sur l’instance DENIS : autorisez l’UDP 4789 entrant dans son groupe de sécurité depuis l’adresse de la source, exécutez `denis run --iface <the target's interface> --tunnel-mirror vxlan --tunnel-vni 42 --tunnel-source <the source interface's private address>` et abandonnez les paquets dans le pare-feu de l’hôte comme ci-dessus. Ce que montre un miroir cloud est du trafic IP : **il n’y a pas de diffusions ARP ni DHCP dans un VPC**, ce que DENIS apprend sur l’instance mise en miroir est donc ses flux et protocoles et (d’après la trame interne) son adresse d’interface, pas la découverte de voisins. AWS ajoute environ 50 octets par paquet ; voir la section MTU (l’option `--packet-length` d’une session tronque les paquets mis en miroir).

### TAP de réseau virtuel Azure (vTAP)

Le TAP de réseau virtuel d’Azure copie le trafic d’une interface réseau vers une destination (une interface réseau ou le frontal d’un équilibreur de charge interne) encapsulé en VXLAN. Microsoft documente un identifiant VXLAN fixe pour cela et la disponibilité de la fonction a varié (préversion ou disponibilité générale selon la région et l’époque) : lisez la documentation actuelle de Microsoft, puis exécutez `denis run --iface <the destination's interface> --tunnel-mirror vxlan`, avec le groupe de sécurité réseau autorisant l’UDP 4789 vers le collecteur. Comme avec AWS, attendez-vous à du trafic IP, pas à de l’ARP ni du DHCP.

## Vérifié et non vérifié

Honnêtement, dans l’ordre de confiance :

**Vérifié (tests automatisés et ce qu’ils couvrent)**

- libpcap compile chaque chaîne de filtre que DENIS construit, et le filtre compilé admet de la même façon les trames balisées (802.1Q, 802.1ad, double) et non balisées de chaque protocole, et les paquets externes de chaque type de tunnel activé seulement. Il s’agit de libpcap sur un descripteur Ethernet mort : **le chemin de délestage VLAN propre à Linux de libpcap n’est pas exercé**.
- Chaque analyseur de protocole lit la même trame identiquement avec 0, 1 ou 2 balises VLAN, et l’identifiant de VLAN de chacune (externe, interne et le champ de l’en-tête ERSPAN II/III) est lu comme le disent les tests unitaires.
- ERSPAN II et III construits à la main (avec et sans sous-en-tête de plateforme), GRE (chaque combinaison de somme de contrôle, clé, séquence), VXLAN, Geneve (avec options), paquets externes IPv6, trames externes balisées VLAN, fragments, longueurs mensongères, tunnels imbriqués, troncature à chaque position d’octet, des milliers de paquets endommagés au hasard, et une cible de fuzzing (`fuzz/fuzz_targets/tunnel.rs`).
- Deux vraies captures publiques : les paquets marqueurs ERSPAN de Cisco Nexus sur le wiki de Wireshark (le décodeur les reconnaît et ne les transforme pas en trafic). **Aucune capture publique de vraies trames encapsulées ERSPAN n’a été trouvée** sur ce wiki : les formats de paquets de données ci-dessus ont été construits à partir de la spécification ERSPAN et de l’implémentation du noyau Linux, pas vérifiés contre une capture de fabricant.
- `denis replay` d’un fichier de capture avec chaque type de tunnel.

**Non vérifié**

- Aucun vrai commutateur, routeur ni service cloud comme émetteur : les octets exacts qu’envoient Cisco, Arista, AWS et Azure (valeurs des champs, usage des drapeaux GRE, champs facultatifs, format de marqueur au-delà de ses quatre premiers octets) ne sont vérifiés que par rapport aux spécifications et à la documentation.
- Le comportement des clauses `vlan` de libpcap sur une interface Linux en direct, avec et sans délestage VLAN.
- Le débit à la vitesse de ligne sur du matériel réel (le banc d’essai ne mesure que le coût de décapsulation par trame).
- Les types de trames ERSPAN Type III autres qu’Ethernet, le routage GRE, VXLAN-GPE, les options Geneve : non décodés par conception.
- Le comportement de chaque émetteur face au MTU du chemin (fragmenter, tronquer ou abandonner).

Des tests sur du matériel réel sont prévus ; tant qu’ils ne sont pas faits, considérez comme non vérifié un miroir d’un fabricant que vous n’avez pas vu fonctionner, et envoyez une capture (voir ci-dessus) s’il ne se décode pas.

## Détails provenant de la console

Explications qui étaient auparavant imprimées sur les écrans de la console. La console en affiche une version courte derrière le petit bouton (i) après le libellé qu’il explique ; « Plus dans la documentation » y mène ici.

* Les interfaces miroir sont facultatives et en capture seule : jamais sondées, jamais utilisées pour la découverte. Utilisez-en une sur un miroir de commutateur ou un port SPAN pour voir le trafic entre d’autres appareils. Enregistrées avec le bouton Enregistrer ci-dessus.

<!-- source-sha256: 077f2821d72869de1445097bc7f3f898bb98f5a20155c5c8f7205066a4302873 -->
