# Ce qu’était une connexion : trois niveaux de certitude

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/connection-protocols.md) fait foi.*

*Ajouté dans la 4.8.0.* Chaque liste des connexions d’un appareil (la section **Trafic** de la grande fenêtre de l’appareil, **Réseau**, la barre latérale rapide, le *Contexte réseau* d’une alerte) dit ce qu’était chaque connexion. Elle le dit à l’un de trois niveaux, et les niveaux ne sont jamais mélangés. Cette page les explique, ainsi que les raisons que donne DENIS et ce qu’aucun d’eux ne peut vous dire.

## Les trois niveaux

| Niveau | Ce que vous voyez | Ce que cela signifie |
|---|---|---|
| **Confirmé par le contenu** | le nom du protocole en gras, avec le badge `✓ confirmé par le contenu` | DENIS a reconnu le protocole dans les premiers paquets de la connexion, quel que soit le port utilisé. Seul cela est « le protocole » dans les filtres, les comptes et les règles. |
| **Estimation d’après le port** | une phrase en italique dans un cadre en tirets : `≈ Estimation d'après le port : en général Syslog` | DENIS n’a pas reconnu le contenu, mais le numéro de port appartient en général à un protocole. C’est une indication pour vous, pas un constat. N’importe quoi peut tourner sur n’importe quel port. |
| **Non déterminé** | `? Non déterminé`, avec la raison en dessous | Ni l’un ni l’autre : le contenu n’a pas été reconnu et le port ne dit rien d’habituel. La colonne **Port** affiche le port seul. |

Une ligne enregistrée avant la 4.8.0 (ou pendant que la reconnaissance des protocoles était désactivée) n’affiche rien dans la cellule Protocole : DENIS ne l’a pas jugée, et il ne devine pas après coup.

Le niveau est toujours écrit en toutes lettres. Les marques (`✓ ≈ ? ⚠`), la graisse du nom et le style du cadre (plein, tirets, pointillés) le répètent ; la couleur seule ne le porte jamais.

## Pourquoi une connexion n’a pas été confirmée

Une estimation d’après le port et une ligne « non déterminé » disent pourquoi il n’y a pas de reconnaissance par le contenu :

* **Les premiers paquets n’ont pas été vus.** La connexion a commencé avant que DENIS la voie, il n’y avait donc pas de début à lire.
* **Le contenu est chiffré** (dans du TLS ou un VPN) et ne montre aucun protocole propre.
* **Les premiers paquets ne correspondent à aucun protocole de la liste que DENIS reconnaît.**
* **Les premiers paquets ont été vus et ne sont pas le protocole habituel du port.** Exemple : un UDP 53 qui n’est pas
  du DNS. Le contenu a déjà dit non, DENIS ne propose donc pas d’estimation pour ce port. Il le dit pour les ports des
  protocoles ajoutés dans la 4.11.0 (ci-dessous), et seulement quand ce qu’il a lu vaut pour toute la ligne : une
  seule connexion, sur TCP depuis son début, deux paquets au contenu lu, et aucun des deux ne ressemble à une partie
  ou à une forme rare du protocole propre au port (la seconde moitié d’un message, la réponse d’un serveur, une
  réponse sans sa question). Quand on ne peut pas le dire, la ligne reste une estimation d’après le port.

DENIS juge chaque fenêtre à nouveau. Une fenêtre ultérieure qui a lu des paquets et ne peut pas exclure le protocole
refait de la ligne une estimation d’après le port ; une fenêtre qui n’a rien lu (la connexion a simplement continué)
ne change rien. Un agent antérieur à la 4.11.0 n’a jamais cherché les protocoles ajoutés là, ses lignes disent donc
seulement que les premiers paquets ne correspondent à rien dans la liste. Mettez d’abord à jour le maître, puis ses
agents : un maître plus ancien que son agent ne connaît pas cette raison et n’en affiche aucune.

## Quelle fenêtre décide

DENIS lit une connexion par **fenêtres de 10 secondes**, et chaque fenêtre est jugée à part. Le protocole affiché pour
une connexion est donc le plus précis qu’**une fenêtre quelconque de la connexion** a indiqué, pas seulement la
dernière fenêtre : une session qui commence en SMTP et passe en TLS est affichée comme SMTP ; un protocole vu dans une
fenêtre et non reconnu dans la suivante reste reconnu. Il en va de même pour une alerte : « reconnu par le contenu »
signifie qu’au moins une fenêtre l’a dit. Une fenêtre suffit, car un tunnel ne montre ce qu’il est que dans ses
premiers paquets ; les suivants sont chiffrés. Les vérifications sont donc strictes, et depuis la 4.11.0 un message
DNS bien formé n’est jamais pris pour un autre protocole, ni un paquet QUIC pour du FINS. Le premier démarrage de la
4.11.0 retire, une seule fois, le protocole que des versions antérieures avaient enregistré pour les connexions sur
les ports DNS (53, 5353) et FINS sur d’autres ports que 9600.

**Quels paquets sont lus.** Dans chaque fenêtre, DENIS lit au plus les **deux premiers paquets avec contenu** d’une ligne de connexion (même appareil, adresse distante, transport et port), au plus 64 octets de chacun, et décide sur eux. Un protocole qui n’apparaît qu’à partir du troisième paquet n’est pas reconnu dans cette fenêtre. Quand une interface est lue par plusieurs processus de capture (`--capture-workers`), les deux paquets sont les deux premiers de la ligne **en temps de capture, tous processus confondus**, la réponse est donc la même qu’avec un seul processus, quelle que soit la répartition des paquets de la ligne (confirmé par un test sur des répartitions aléatoires des mêmes paquets sur 1, 2 et 4 processus). Cela vaut tant que les horodatages des processus sont comparables : l’horloge d’un processus ne recule jamais, et une trame qui parvient à un processus plus d’une seconde en retard après une période d’inactivité peut être horodatée plus tard qu’elle n’a été capturée, de sorte que dans ce cas rare l’ordre entre processus peut différer de l’ordre sur le réseau (meilleure estimation : il faut un arriéré de plus d’une seconde juste après une ligne inactive). Une exception : deux paquets de la ligne horodatés à la même microseconde sur des processus différents sont pris dans un ordre fixe (un protocole reconnu en premier), qui peut différer de l’ordre dans lequel un seul processus les aurait lus.

## Le nom du serveur, les ports enveloppés et les désaccords

* Pour TLS et QUIC, le **nom du serveur** (SNI) est affiché sur une deuxième ligne quand le hello en portait un : `Nom du serveur : mail.example.com`. Une ligne TLS sans nom affiche « Nom du serveur non relevé. »
* Sur un port qui porte en général un protocole **dans du TLS** (993 IMAP, 995 POP3, 465 SMTP, 636 LDAP, 853 DNS, 8883 MQTT, 990 FTP), une ligne TLS confirmée ajoute : *Le port 993 porte en général du IMAP dans du TLS ; DENIS ne voit que le TLS.*
* Quand un protocole confirmé est sur un port qui ne lui est pas habituel, une ligne le dit en mots simples : *SSH sur le port 2222. SSH utilise en général le port 22.* ou, quand le port porte en général un autre protocole, *OpenVPN sur le port 443. Le port 443 porte en général du HTTPS ; le contenu était du OpenVPN.* Cette ligne n’est pas une alerte ; la règle [`protocol_on_unusual_port`](detection-rules.md#protocol_on_unusual_port--un-service-connu-sur-un-port-inhabituel-nécessite---flows) en lève une.

## L’étiquette « (estimation d’après le port) » dans les alertes et les notifications

Un titre d’alerte, une phrase ou une notification qui nomme un protocole connu **d’après le port seul** porte la courte étiquette **(estimation d’après le port)** juste après le nom, par exemple *on tcp/3389, rdp (port guess)*. Un protocole reconnu par le contenu n’a pas d’étiquette. L’étiquette est affichée dans la langue de la console.

Quelles règles peuvent nommer un protocole d’après le port :

* Les règles où le **port lui-même est le risque** le font, et toujours avec l’étiquette : `inbound_from_public`, `inbound_bruteforce` et `inbound_new_country` nomment le service du port qu’une connexion a atteint.
* Les règles qui ont besoin du **contenu** ne le font jamais : `protocol_on_unusual_port`, `cleartext_protocol_in_use` et `risky_protocol_to_internet` ne se déclenchent que sur un protocole reconnu par le contenu, et un flux sans décision n’est jamais jugé par elles.
* `vpn_tunnel_start`, `remote_access_tool` et `ot_remote_access_path` (4.10.0) lisent les deux : un tunnel ou un outil reconnu par le contenu compte sur n’importe quel port et dit « d’après le contenu » ; une correspondance d’après le seul port est une estimation d’après le port qui dit « estimation d’après le port, contenu non vu » (ou « (estimation d’après le port) », ou que le contenu a été lu et ne correspond à rien) et obtient un score plus bas quand la règle le dit ; et une correspondance par port dont les premiers paquets ont été lus et sont un autre protocole ne lève aucune alerte, pas plus que le port d’un outil à signature « meilleure estimation » dont les premiers paquets ont été lus et ne sont pas l’outil. « Aucune correspondance » ne compte que venant d’un programme qui porte la signature : mettez à jour les agents pour les contrôles de contenu des nouveaux protocoles. Voir [règles de détection](detection-rules.md).

### Les étiquettes qui disent sur quoi repose une alerte (4.10.0)

Les alertes de `vpn_tunnel_start`, `remote_access_tool` et `ot_remote_access_path` terminent leur phrase par une étiquette qui dit comment DENIS le sait. La console affiche chaque étiquette dans sa propre langue, également dans les listes, les notifications et la vue des incidents :

| Étiquette | Signification |
|---|---|
| (reconnu par le nom) | l’appareil a recherché un nom de l’outil, ou le nom de serveur de l’outil a été lu dans la connexion |
| (reconnu par le contenu), (d’après le contenu) | les premiers paquets de la connexion sont le protocole de l’outil ou du tunnel |
| (reconnu par le contenu, meilleure estimation), (d’après le contenu, meilleure estimation) | les premiers paquets correspondent à une signature qui est une meilleure estimation |
| (d’après le numéro de protocole IP) | GRE ou ESP : le numéro de protocole fixe le type |
| (estimation d’après le port, contenu non vu), (d’après le port, contenu non vu) | seul le numéro de port ; le contenu n’a pas été lu |
| (estimation d’après le port : le contenu est du TLS), (estimation d’après le port : le contenu est du HTTP) | le contenu a été lu et est du TLS ou du HTTP, comme l’outil l’utilise sur son port ; il ne nomme pas l’outil |
| (estimation d’après le port : toutes les connexions n’ont peut-être pas été lues), (d’après le port, toutes les connexions n’ont peut-être pas été lues) | le contenu lu n’est pas l’outil, mais l’appareil avait à ce moment plus d’une connexion vers cette adresse et ce port (ou l’agent, antérieur à la 4.10.0, ne le dit pas), une autre peut donc être l’outil |
| (estimation d’après le port : le contenu ne correspond à aucun protocole connu de DENIS), (d’après le port, le contenu ne correspond à aucun protocole connu de DENIS) | les premiers paquets ont été lus et ne correspondent à rien ; seul le port nomme l’outil (un outil sans signature, un flux UDP dont le début a pu être manqué, ou un agent antérieur à la 4.10.0 qui ne porte pas la signature) |

Dans la boîte de dialogue de l’alerte, la ligne **Reconnu par** donne la phrase derrière l’étiquette : le nom recherché, ou le nom de serveur présenté ; le contenu du trafic (les premiers paquets sont *X*) ; le numéro de protocole IP ; ou « seul le numéro de port » avec la raison pour laquelle le contenu n’a pas été vu. Une affirmation par nom, contenu ou numéro de protocole est dessinée avec un cadre plein et une coche. Une estimation d’après le port, et une correspondance avec une signature « meilleure estimation », sont dessinées avec un cadre en tirets et le signe ≈, en italique, et la ligne ajoute ce qui le confirmerait (une recherche du nom de l’outil par l’appareil, ou les premiers paquets d’une nouvelle connexion). Les mots le disent aussi, cela ne dépend donc pas de la couleur. Une alerte écrite avant la 4.10.0 n’a pas cette ligne, sauf une alerte de `remote_access_tool`, qui dit « un nom que l’appareil a recherché » ou « seul le numéro de port » d’après le champ qu’elle a toujours eu.

## Accès à distance, tunnels et média pair à pair (4.10.0)

DENIS 4.10.0 reconnaît aussi ceux-ci par le contenu des premiers paquets. Ils ne sont vérifiés que lorsqu’aucun des protocoles ci-dessus ne correspond au paquet, de sorte qu’une connexion reconnue auparavant garde sa réponse. *Éléments :* **documenté** = la disposition est fixée par la spécification du protocole ou par le code source du programme lui-même ; **meilleure estimation** = construit à partir de descriptions publiques (règles de détection d’intrusion, classificateurs de trafic libres) et pas encore vérifié sur du trafic réel. Une meilleure estimation n’a pas d’étiquette et n’est pas désactivée, mais `remote_access_tool` note un outil reconnu par elle comme une supposition (« reconnu par le contenu, meilleure estimation »). Une correspondance « meilleure estimation » ne fait jamais abandonner à DENIS l’alerte d’un **autre** outil, mais le port d’un outil dont la propre signature est une meilleure estimation (TeamViewer, RustDesk, NetSupport) ne lève aucune alerte quand ses premiers paquets ont été lus et ne sont pas l’outil : un vrai TeamViewer dont les premiers paquets diffèrent de la signature est alors manqué jusqu’à ce qu’une capture de laboratoire la confirme ou la corrige. Les premiers paquets de 39 captures publiques (le corpus de test du projet) ont été vérifiés contre ces signatures : les documentées correspondaient là où attendu. Une capture de laboratoire de TeamViewer 15.85.3 a montré un en-tête qu’aucune description publique ne liste (`11 30 ...`) ; la signature le lit désormais, et la forme publique `17 24` reste pour les versions plus anciennes. Seul cet en-tête sur TCP est confirmé ; les autres versions et UDP ne le sont pas. Il n’existait aucune capture publique de RustDesk ni de NetSupport.

| Protocole (identifiant `protocol`) | Ce qui est vérifié | Où | Éléments |
|---|---|---|---|
| VNC (`vnc`) | la bannière de version de 12 octets `RFB xxx.yyy` que le serveur envoie d’abord et que le client répète | TCP, tout port | documenté (RFC 6143) |
| RDP sur UDP (`rdp`, le même identifiant que RDP sur TCP) | le datagramme SYN du client : quatre octets `FF`, le drapeau SYN sans ACK, deux valeurs de MTU de 1132 à 1232 et le datagramme complété jusqu’à la plus petite | UDP, tout port | documenté (Microsoft MS-RDPEUDP) |
| L2TP (`l2tp`) | la demande de connexion de contrôle : version 2, tunnel et session 0, le type de message en premier ; sur UDP 1701 chaque message (4.10.1), de contrôle et de données, de la version 2 et de la version 3 | UDP, tout port | documenté (RFC 2661, RFC 3931) |
| PPTP (`pptp`) | la demande ou la réponse de connexion de contrôle : 156 octets, le cookie magique, version 1.0 | TCP, tout port | documenté (RFC 2637) |
| STUN (`stun`) | le cookie magique et une longueur qui tient dans le paquet ; sur TCP aussi derrière la longueur de deux octets que les connexions pair à pair (ICE) placent devant, qui doit correspondre au message | UDP et TCP, tout port | documenté (RFC 8489 ; RFC 4571 et RFC 6544 pour la longueur placée devant) |
| DTLS (`dtls`) | un enregistrement ClientHello de DTLS 1.0, 1.2 ou 1.3 à l’époque 0 ; aussi de la version `01 00` d’avant la norme (OpenSSL 0.9.8, Cisco AnyConnect), d’un seul tenant qui remplit son enregistrement | UDP, tout port | documenté (RFC 6347, RFC 9147 ; `01 00` : le code source d’OpenSSL et d’openconnect) |
| OpenVPN avec tls-crypt-v2 (`openvpn`, le même identifiant qu’avant la 4.10.0) | le premier message du client quand il annonce une négociation anticipée : type de message 10, clé 0 et le numéro de paquet `0F 00 00 01` (OpenVPN 2.6 et ultérieur, OpenVPN 3) ou `0A 01 00 01` (versions de développement antérieures à 2.6) avec une heure après l’identifiant de session. Le premier message du client avec tls-crypt, et avec tls-crypt-v2 avant 2.6, porte le numéro 1 et était reconnu auparavant | UDP et TCP, tout port | documenté (code source d’OpenVPN). La capture publique ne montre que la forme de développement ; une version 2.6 ou ultérieure n’est pas encore vérifiée sur une capture |
| RustDesk (`rustdesk`) | un client s’enregistrant auprès de son serveur de rendez-vous (UDP), ou l’échange de clés du serveur de rendez-vous et le test NAT (TCP) | UDP et TCP, tout port | documenté dans le code source du programme, pas encore vérifié sur une capture : traité comme une meilleure estimation |
| TeamViewer (`teamviewer`) | sur TCP : l’en-tête de 24 octets vu dans les captures de laboratoire du projet (`11 30`, un octet nul et la longueur d’en-tête `18 00 00 00` à l’offset 20), ou les deux octets `17 24` des descriptions publiques ; sur UDP : deux octets fixes à l’offset 11 | TCP et UDP **5938 uniquement** (des données aléatoires y correspondent à l’en-tête environ 1 fois sur 2^56, aux deux anciens octets environ 1 fois sur 65 000) | **En-tête TCP : confirmé** sur TeamViewer 15.85.3 (deux captures du 2026-12-22, un Mac et un téléphone ; cette version seulement) ; `17 24` et UDP : meilleure estimation |
| NetSupport Manager (`netsupport`) | une requête HTTP POST dont la deuxième ligne est l’en-tête `User-Agent: NetSupport Manager/`, ou une réponse de passerelle dont la deuxième ligne est `Server: NetSupport Gateway/` | TCP, tout port ; sinon la connexion est de l’HTTP | meilleure estimation |

STUN et DTLS ne sont ni des outils ni des tunnels : ils désignent du média pair à pair (caméras, appels, WebRTC) et la forme UDP de certains VPN sur la page Trafic, et aucune règle ne lève d’alerte pour eux. Sur le port d’un outil ou d’un tunnel, ils comptent comme « un autre protocole » : un UDP 5938 qui se révèle être du STUN n’est pas TeamViewer.

**Ce qui n’est pas reconnu, dit clairement :**

* **AnyDesk** : il passe par TLS. Le nom de l’outil est dans son hello TLS (la valeur ALPN), mais au-delà des 64 octets que DENIS lit (à l’octet 270 dans la capture publique, et seulement dans une de ses quatre connexions). Le certificat du client porte aussi le nom, mais dans un paquet ultérieur, quand la connexion est déjà reconnue comme TLS et n’est plus lue ; TLS 1.3 le chiffre. AnyDesk est donc du TLS ici et est connu par le nom que l’appareil a recherché, ou comme une supposition par son port.
* **Splashtop et ScreenConnect** : TLS ou leur propre protocole chiffré sans description publique. Par le nom et le port seulement.
* **TeamViewer hors du port 5938** (sur 443 c’est du TLS, son repli HTTP n’a pas de description publique) et **le transport propre à NetSupport** sur le port 5405 : par le nom et le port seulement.
* **Les tunnels SSH** (`-R`, `-L`, `-D`) : la demande est à l’intérieur du chiffrement ; la connexion est du SSH.
* **Tout ce qui est dans du TLS** : les VPN SSL (SSTP, AnyConnect, FortiClient SSL), et tout outil atteint sur le port 443 quand son propre port est fermé. Le STUN classique sans le cookie magique (RFC 3489) et L2TP version 3 sur un autre port que 1701 ne sont pas reconnus non plus ; L2TP est presque toujours transporté dans IPsec, où seuls IKE et ESP sont vus.
* **Un message réparti sur deux paquets** : chaque paquet est lu à part, un premier message qui arrive en deux
  segments TCP reste donc non déterminé (à partir de la 4.11.0, MySQL et PostgreSQL sont reconnus quand le premier
  segment en contient assez).
* **NetSupport derrière une longue ligne de requête** : quand la requête nomme une adresse complète (`POST http://.../`), l’en-tête User-Agent se trouve au-delà des 64 octets lus et la connexion reste de l’HTTP ; sur le port 5405 de NetSupport, c’est une estimation d’après le port qui dit que le contenu est du HTTP.
* **Variantes des formes documentées** (documentation seulement dans la 4.10.0) : les variantes de WireGuard qui utilisent les octets réservés (meilleure estimation : Cloudflare WARP) ne sont pas reconnues.

## Noms, bases de données, SOCKS et RADIUS (4.11.0)

Jusqu’à la 4.11.0, c’étaient des estimations d’après le port. DENIS les reconnaît maintenant par le contenu des
premiers paquets, aussi entre deux de vos propres appareils quand la comptabilisation est-ouest est activée (à partir
de la 4.11.0, le trafic entre vos appareils est lu pour tous les protocoles que DENIS reconnaît, pas seulement
ceux-ci). Tout cela est **documenté** (les dispositions sont fixées par les spécifications citées) et testé avec des
paquets construits d’après elles, pas encore avec des captures de trafic réel.

| Protocole (identifiant `protocol`) | Ce qui est vérifié | Où |
|---|---|---|
| DNS (`dns`) | tout l’en-tête (opération, bit réservé, ce qu’une requête doit laisser à zéro, des compteurs compatibles avec la longueur), une question dont le nom est une chaîne de labels, un type et une classe attribués ; sur TCP, derrière la longueur sur deux octets | UDP et TCP, tout port (RFC 1035) |
| mDNS (`mdns`) | le même en-tête tel que le DNS multicast le remplit | UDP 5353 seulement ; le même message ailleurs est du DNS (RFC 6762) |
| LLMNR (`llmnr`) | la même chose, avec les indicateurs propres à LLMNR | port 5355 seulement ; ailleurs c’est du DNS (RFC 4795) |
| Noms NetBIOS (`netbios-ns`) | un nom de 32 lettres de A à P, avec le type et la classe du service de noms | UDP, tout port (RFC 1002) |
| MySQL et MariaDB (`mysql`) | le message d’accueil ou de refus du serveur, ou la réponse du client, avec une longueur qui convient ; un message qui se poursuit dans le segment suivant compte quand le premier le montre (la version et les octets fixes) | TCP, tout port |
| PostgreSQL (`postgresql`) | le premier message du client : démarrage (une liste de noms et de valeurs ; son premier nom suffit quand le message se poursuit dans le segment suivant), demande de TLS ou de GSSAPI, annulation. D’autres bases qui parlent le protocole de PostgreSQL sont appelées PostgreSQL aussi | TCP, tout port |
| SOCKS (`socks`) | une demande qui nomme un hôte (versions 4a et 5), de longueur exacte | TCP, tout port (RFC 1928) |
| SOCKS, ses messages courts | le message d’accueil, le choix du serveur, une demande d’adresse | TCP **1080 seulement** |
| RADIUS (`radius`) | le code, une longueur égale au paquet (sur ses propres ports, du remplissage peut suivre), et des attributs qui mènent à sa fin ; hors de ses ports, au moins deux attributs connus de la bonne taille | UDP, tout port (RFC 2865, 2866, 5176) |

**Ce qu’on ne peut pas dire :**

* **DNS chiffré.** Le DNS sur TLS est du TLS ; sur le port 853, DENIS ajoute que le port est d’habitude du DNS dans
  TLS. Le DNS sur HTTPS ne se distingue d’aucun autre trafic web, et le DNS sur QUIC est du QUIC.
* **SOCKS sur un autre port que 1080 quand la demande nomme une adresse.** Les trois premiers octets de presque toute
  connexion SOCKS 5 (`05 01 00`) sont trop peu pour la distinguer d’un autre trafic. Un proxy sur un autre port n’est
  donc reconnu que si l’un des deux premiers paquets lus demande un nom d’hôte ; d’habitude, le message d’accueil et
  le choix sont les deux premiers, un tel proxy reste donc le plus souvent non déterminé.
* **Multicast et diffusion.** La page Trafic liste des connexions entre deux extrémités. Une question mDNS ou LLMNR à
  son adresse multicast, ou une question NetBIOS à tous, n’a pas d’autre extrémité et ne fait pas de ligne ; les noms
  de ces paquets servent toujours à [identifier l’appareil](concepts.md). mDNS, LLMNR et les noms NetBIOS
  n’apparaissent sur la page Trafic que lorsqu’ils sont envoyés à une seule adresse, le plus souvent une réponse.
* **Une connexion à une base de données commencée avant que DENIS la voie**, et MySQL ou PostgreSQL dans TLS dès le
  premier octet.

**Ce qui n’a pas changé.** Aucune règle d’alerte n’a été ajoutée pour ces protocoles, et aucune ne les lit
(BitTorrent, ci-dessous, en a une). Les noms du [DNS passif](passive-dns.md) sont toujours lus depuis le seul port UDP
53 : le DNS sur un autre port est affiché comme DNS sur la page Trafic, mais ses noms ne sont pas enregistrés et les
règles sur les noms ne les voient pas. Comme pour tout autre protocole reconnu par une signature documentée, le port
d’un outil ou d’un tunnel dont le contenu est l’un de ceux-ci ne lève pas d’alerte pour l’outil, et un port industriel
atteint depuis Internet dont le contenu est l’un de ceux-ci reçoit un score faible (35) et dit quel est le contenu.
Mettez aussi les agents à jour : un agent plus ancien ne reconnaît pas ces protocoles, et ses lignes restent des
estimations d’après le port.

## BitTorrent (4.11.0)

| Ce qui est reconnu (identifiant `protocol` `bittorrent`) | Ce qui est vérifié | Où | Éléments |
|---|---|---|---|
| le début d’une connexion entre deux pairs | la longueur 19 et les mots `BitTorrent protocol` | TCP, tout port ; UDP quand le premier paquet de données uTP les porte, aussi derrière les extensions d’uTP | documenté (BEP 3, BEP 29) |
| un message de la DHT | un dictionnaire bencodé qui commence par l’identifiant de 20 octets du nœud, avec la place pour les champs que tout message a, qui doivent être là quand tout le paquet a été lu | UDP, tout port | documenté (BEP 5) |
| la première demande à un tracker UDP | le numéro de connexion fixe et l’action 0 | UDP, tout port | documenté (BEP 15) |

* **Le BitTorrent chiffré ne peut pas être reconnu.** Avec le chiffrement du protocole, chaque octet paraît aléatoire
  dès le premier. DENIS laisse une telle connexion non déterminée et ne devine jamais. La plupart des programmes
  chiffrent quand l’autre côté le peut.
* **Les autres paquets uTP** (l’ouverture, les accusés de réception) contiennent une version, un type et des
  compteurs, trop peu pour les distinguer d’un autre trafic. Ils restent non déterminés.
* Les **trackers HTTP** sont du HTTP, ou du TLS.

La règle [`bittorrent_use`](detection-rules.md#bittorrent_use--bittorrent-est-utilisé-sur-le-réseau-nécessite---flows)
peut vous dire quels appareils l’utilisent. Elle est désactivée jusqu’à ce que vous l’activiez. L’étiquette de la page
Trafic dit ce que la connexion transportait, quel que soit celui qui l’a envoyé ; la règle ne compte que ce que
l’appareil lui-même a envoyé.

## Le tableau Trafic

**Connexions récentes** (la liste qui s’appelait *Destinations récentes*) a une ligne par autre côté, transport et port de service, les plus récentes d’abord. Au-dessus se trouvent des puces de filtre : **Toutes**, une puce pour chaque protocole confirmé par le contenu (avec son compte), et deux puces en tirets, **≈ Estimation d’après le port** et **? Non déterminé**. Une estimation d’après le port ne crée jamais de puce de protocole sauf si vous cochez *les filtres de protocole incluent les estimations d’après le port*, et même alors la ligne garde sa forme de supposition. *le protocole et le port ne concordent pas* conserve les lignes avec la ligne décrite ci-dessus. Les colonnes peuvent être triées. **Que signifient les libellés ?** ouvre les trois formes avec une phrase chacune. La ligne sous le tableau compte ce qui est affiché : *8 connexions affichées sur 8 : 5 confirmées par le contenu, 3 estimations d’après le port, 0 non déterminées.* Sur un téléphone, chaque ligne est un bloc, avec un libellé écrit pour chaque chiffre.

## Ce qu’aucun d’eux ne peut vous dire

* Ce qui est **à l’intérieur** de TLS, de SSH ou d’un VPN. SFTP est affiché comme SSH ; FTPS, IMAPS et similaires sont affichés comme TLS.
* Un tunnel dans du TLS sur le port 443 ressemble à de l’HTTPS.
* Une **estimation d’après le port est une supposition**. DENIS ne la compte jamais comme un protocole et aucune règle qui a besoin du contenu ne la lit.
* **Qui a ouvert la connexion** est un libellé distinct (*Ouverte par cet appareil / l’autre extrémité*), avec sa propre base.
* Un protocole que DENIS ne sait pas reconnaître (par exemple Syslog, SSDP) ne peut jamais être qu’une estimation d’après le port. Les outils d’accès à distance et les tunnels que DENIS ne peut pas voir par le contenu sont listés dans la section ci-dessus.

Les ports d’une estimation viennent d’un tableau livré avec DENIS (`src/port_table/ports.tsv`, généré à partir du registre IANA des noms de services et des documents propres aux protocoles industriels) ; DENIS ne le télécharge jamais, et chaque ligne dit si elle a été vérifiée contre le registre (*documenté*) ou non (*meilleure estimation*).

## Dans l’API

Tous les champs sont facultatifs et absents d’une réponse antérieure à la 4.8.0 :

| Champ | Signification |
|---|---|
| `protocol` | l’identifiant du catalogue (`ssh`, `tls`, `modbus` …), **seulement** quand reconnu par le contenu |
| `protocol_basis` | `content`, exactement quand `protocol` est présent |
| `port_guess` | le service que le port porte en général, seulement quand aucun protocole n’a été reconnu ; jamais copié dans `protocol` |
| `transport`, `port` | le port de service de la ligne |
| `protocol_why` | pourquoi il n’y a pas de protocole, seulement sur une ligne qui n’en a pas : `started` (la connexion a commencé avant que DENIS la voie : des segments TCP de la ligne sont passés dans la fenêtre et aucun n’était un SYN, aucune connexion de la ligne n’a donc été vue s’ouvrir), `notlisted` (les premiers paquets ont été lus et ne correspondent à aucun protocole de la liste), `notusual` (4.11.0 : la même chose, et ils ne sont pas non plus le protocole habituel du port ; `port_guess` est alors absent), `off` (la reconnaissance était désactivée ou en pause pendant le passage du trafic), `encrypted` (le contenu est chiffré et ne montre aucun protocole propre ; la console le connaît, DENIS ne l’écrit pas encore). Un lecteur ignore un code qu’il ne connaît pas. Absent quand rien ne l’explique (une connexion faite seulement d’accusés de réception) |
| `services` | sur une destination de référence : jusqu’à 4 services de cette adresse, les plus récents d’abord, chacun avec les champs ci-dessus, `last_seen` et `bytes` |

**Nom du serveur (`sni`).** La console affiche le nom du serveur TLS quand une ligne en porte un, mais DENIS ne l’écrit pas. Le nom se trouve au-delà des 64 premiers octets d’un paquet que lit la reconnaissance (la seule charge utile conservée par flux), et la capture des noms des listes de menaces ne le lit que pour une correspondance et ne stocke rien, volontairement. Une ligne TLS dit donc « Nom du serveur non relevé » pour l’instant.

Une ligne de destination de `GET /api/assets/{id}/baseline`, une ligne de relation d’une réponse Investiguer et une conversation industrielle les portent. Une alerte écrite par les trois règles de protocole a `basis`, `protocol`, `port` et `transport` dans ses `raw_details` ; une alerte des règles entrantes a `service` et `service_basis: "port"`. Les octets de charge utile n’apparaissent jamais dans l’API ni dans les journaux.

**Taille d’une ligne de référence (mesurée).** Les services grossissent la ligne de référence d’un appareil. La pire ligne que les limites autorisent (2 000 destinations par famille d’adresses, le `max_destinations` par défaut, chacune avec 4 services portant tous un protocole) fait environ 2,3 Mo de JSON (3,8 Mo avec 8 services), contre environ 0,74 Mo sans services ; un test la fixe sous 2,4 Mo (`model::tests::the_worst_baseline_row_with_services_is_bounded`). La ligne est réécrite chaque fois que la référence a changé, un serveur très sollicité qui atteint réellement ces limites écrit donc quelques Mo par vidage. Les appareils ordinaires ont beaucoup moins de destinations et de services.

<!-- source-sha256: 3667438f39f54c2d96ce4d89417625d00b98cdae806b020c5414338ec1c45268 -->
