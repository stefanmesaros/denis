# Outils de sécurité qui peuvent signaler DENIS

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/security-tools.md) fait foi.*

DENIS trouve les appareils en écoutant et, sauf si vous lui dites de ne pas le faire, en demandant. Cette demande ressemble, pour un système de détection ou de prévention d’intrusion (IDS/IPS), un produit de protection des postes (EDR/antivirus avec un module réseau) ou un pare-feu avec prévention des menaces, à la première étape d’une attaque : une machine qui contacte beaucoup d’adresses et beaucoup de ports. Si un tel outil tourne sur le serveur DENIS, ou se trouve entre lui et les appareils, il peut lever une alerte « balayage de ports » ou « ARP » à propos de DENIS. Cette page dit ce que la découverte envoie aux appareils de votre réseau, et nomme ce que DENIS envoie d’autre, pour que vous puissiez reconnaître l’alerte, l’autoriser délibérément ou la réduire.

## Ce que DENIS envoie

Tout ce qui est dans le tableau est envoyé depuis le serveur DENIS seulement. Les balayages vont vers les hôtes du **sous-réseau propre de l’interface principale** (les appareils vus sur un port miroir ou sur un autre réseau surveillé ne sont jamais balayés). La seule exception est un appareil connu unique qui est analysé à nouveau sur demande (**Analyser à nouveau**, une confirmation de correction, une nouvelle vérification de risque, la vérification d’un élément de travail) : ses ports sont analysés, et il est pingé quand il ne répond pas, où qu’il soit, dans la mesure où les interrupteurs de scan de ports et de ping de son réseau l’autorisent, et jamais quand il est industriel. Rien de cela n’est envoyé avec `--passive-only`, ni dans le profil OT sauf si `--active` est donné.

| Quoi | Quand | Détail |
|---|---|---|
| Balayage ARP | toutes les 300 s (`--sweep-interval`, au moins 30 s) | un ARP « who-has » pour chaque adresse du sous-réseau (jusqu’à 1 022 hôtes, un /22 ; d’un réseau plus grand, seulement le /24 propre à DENIS), deux passes, espacés de 2 ms (50 ms dans le profil OT) |
| Ping (écho ICMP) | à chaque balayage, sauf si le ping est désactivé | une requête d’écho à chaque hôte qui a répondu au balayage ARP, délai de 800 ms |
| Scan de ports TCP | par hôte, au plus une fois par 1 800 s (`--rescan-interval`), et pour chaque hôte quand quelqu’un appuie sur **Scanner maintenant** (`POST /api/scan`) ; jamais tant que le scan de ports est désactivé | une connexion TCP ordinaire (poignée de main complète, pas de scan SYN à moitié ouvert) vers chacun de 81 ports courants (la liste dans `SCAN_PORTS`, `src/fingerprint.rs`), jusqu’à 64 connexions à la fois, délai de 800 ms chacune |
| Lectures de bannières | après le scan de ports, sur les ports trouvés ouverts (jamais, donc, tant que le scan de ports est désactivé) | une connexion à chacun des ports 21, 22, 25, 80, 8000, 8080 et 8888 trouvés ouverts (lecture du message d’accueil ou de l’en-tête HTTP) ; les ports 23, 445, 1433 et 3306 (Telnet, SMB, MSSQL, MySQL/MariaDB) aussi, sauf avec `--no-extended-banners`. SMB et MSSQL envoient une courte négociation fixe (rien n’est authentifié) |
| Sonde de certificat et de page web | **désactivée par défaut** ; une fois activée, toutes les 24 h ou tous les 7 jours | des poignées de main TLS (plus deux courtes vérifications pour savoir si le serveur accepte encore d’anciennes versions de TLS ou des chiffrements faibles, et une de plus quand aucun certificat n’a été lu) et un `GET /` sur des ports que le scan de ports a déjà trouvés ouverts ; au plus 8 appareils à la fois |
| Découverte IPv6 | seulement avec `--ipv6` | une requête d’écho vers tous les nœuds et au plus 1 024 sollicitations de voisin (Neighbor Solicitations) espacées par balayage, en lien-local seulement |

**Seul ce que vous configurez envoie davantage**, même avec `--passive-only` : la lecture des commutateurs que vous avez ajoutés (SNMP, UDP 161), les [contrôles de services](service-checks.md) et le test de stabilité de la connexion, et les requêtes vers les pare-feu, contrôleurs et services cloud que vous avez connectés. Chacune ne va qu’à l’adresse que vous avez saisie.

Il n’y a aucun exploit, aucune devinette de mot de passe ni aucune recherche de vulnérabilités par sondage. Les « vulnérabilités » dans DENIS viennent de la comparaison des bannières et des ports qu’il a déjà lus avec ses propres données, ou de l’import des résultats d’un scanner ; aucune des deux n’envoie quoi que ce soit de plus aux appareils.

Les appareils industriels (OT) ne sont jamais pingés, analysés sur leurs ports ni lus par bannière, dans aucun profil. Un appareil compte comme industriel quand DENIS l’a identifié ainsi ou quand un administrateur a mis un type industriel dans sa fiche de registre (à partir de la 4.6.2 ; un appareil vu seulement par un agent distant est protégé par ce que l’agent identifie).

## Pourquoi un outil de sécurité peut réagir

* **Balayage de ports.** Une fonction de détection de balayage compte combien de ports (ou d’hôtes) distincts une source touche en peu de temps. Le serveur DENIS qui se connecte à 81 ports sur chacun de nombreux hôtes en un balayage franchit ces seuils par conception. Comme DENIS termine la poignée de main puis lit ou ferme la connexion, cela ressemble à un scan par connexion.
* **ARP.** Une requête ARP pour chaque adresse du sous-réseau depuis un seul hôte ressemble à une reconnaissance ARP pour les outils qui la surveillent.
* **Balayage par ping.** Des requêtes d’écho vers de nombreux hôtes à la suite, c’est le motif classique du balayage.
* **Sondes de bannières et TLS.** Une courte connexion qui envoie un message fixe et se ferme peut correspondre à des signatures de scanner pour les vérifications de version SMB, MSSQL ou TLS.

Les exemples typiques sont des produits de protection des postes sur le serveur DENIS lui-même (un message « menace réseau bloquée : attaque par balayage de ports »), un IPS sur un pare-feu entre le serveur DENIS et un VLAN, des systèmes de détection réseau qui surveillent un port miroir, et une détection sur les postes gérée dans le cloud. Les noms des produits diffèrent ; la cause est la même.

## Que faire

1. **Confirmez la source.** L’alerte nomme l’adresse du serveur DENIS comme attaquant. Si c’est le cas, l’alerte est DENIS faisant ce qu’il est configuré pour faire. Si la source est une autre adresse, traitez-la comme un vrai constat et ne l’écartez pas sur la base de cette page.
2. **Autorisez le serveur DENIS pour cette détection seulement.** Dans l’outil de sécurité, ajoutez l’adresse du serveur DENIS à la liste d’exclusion ou d’autorisation des détections de balayage de ports, de balayage ARP et de balayage par ping (les noms varient selon le produit : adresses de confiance, exceptions IDS, exclusions de détection de balayage). Préférez une règle qui nomme la seule adresse et la seule détection. **Ne désactivez pas** l’outil de sécurité, et n’excluez pas tout le sous-réseau.
3. **Informez l’équipe de sécurité** que le serveur DENIS est un scanner autorisé, pour qu’une alerte ultérieure d’une autre source ne passe pas avec lui.
4. **Réduisez ce qui est envoyé** si l’autorisation n’est pas possible, voir ci-dessous.

## Comment réduire le sondage

Les drapeaux sont des options de `denis run` et `denis agent` ([Déploiement](deployment.md#options-de-denis-run-et-denis-agent)) ; les deux premiers sont les seuls qui arrêtent complètement le trafic. Le scan de ports et le ping peuvent aussi être désactivés dans la console, pour tous les réseaux ou pour un seul (voir [Interrupteurs de scan de ports et de ping](#interrupteurs-de-scan-de-ports-et-de-ping) ci-dessous).

| Objectif | Comment |
|---|---|
| Ne rien envoyer du tout | `--passive-only`. DENIS n’écoute alors que : ARP, DHCP, mDNS, SSDP, LLDP/CDP et autres. Les appareils qui ne s’annoncent jamais, les listes de ports, les bannières et la sonde de certificat manquent alors à l’inventaire |
| Écouter seulement sur un réseau industriel ou sensible | `--profile ot` (pas de balayage, pas de ping, pas de scan de ports, pas de lecture de bannières). `--active` remet un balayage ARP lent et cadencé |
| Ne rien envoyer, depuis la console | Réglages → Capture → Sondage actif, **Balayage ARP** désactivé (4.4 ; le *Non, seulement écouter* du démarrage rapide fait de même). Le ping, le scan de ports et la sonde de certificat et de page web suivent le balayage, ils s’arrêtent donc aussi. Les appareils apparaissent alors quand ils parlent. Prend effet au prochain balayage, sans redémarrage |
| Arrêter le scan de ports, garder le balayage ARP et le ping | Réglages → Capture → Sondage actif, **Scan de ports** désactivé, ou `--no-port-scan`. Les lectures de bannières s’arrêtent avec lui. Les listes de ports et les bannières ne sont alors plus rafraîchies |
| Arrêter le ping, garder le balayage ARP | **Ping** désactivé au même endroit, ou `--no-ping` |
| Arrêter l’un ou l’autre pour un seul réseau | Réglages → Capture → Réseaux surveillés, **Sondage…** sur ce réseau : scan de ports et ping chacun *comme le réglage global*, *activé* ou *désactivé* |
| Ne jamais sonder certaines plages | `--exclude 10.20.0.0/24` (répétable). Les hôtes y restent observés passivement |
| Sonder moins souvent | `--sweep-interval` (secondes entre les balayages, minimum 30) et `--rescan-interval` (secondes minimales entre les scans de ports d’un même hôte). Les porter à, disons, 3600 et 86400 réduit le nombre d’alertes, pas leur nature |
| Sauter les lectures de bannières Telnet, MySQL/MariaDB, SMB et MSSQL | `--no-extended-banners` |
| Garder la sonde de certificat et de page web désactivée | elle est désactivée tant qu’un administrateur ne l’active pas (Réglages → Capture → Certificats et pages web) |
| Éviter le trafic de découverte IPv6 | laissez `--ipv6` désactivé (par défaut) |
| Éviter les scans complets manuels | n’appuyez pas sur **Scanner maintenant** ; il force un scan de ports de chaque hôte quel que soit l’intervalle de rescan |

Pour le service systemd, mettez les drapeaux dans les arguments du service ou dans `/etc/denis/env` comme décrit dans [Déploiement](deployment.md). Les drapeaux fixent les valeurs de départ ; ils sont appliqués au démarrage de DENIS.

### Interrupteurs de scan de ports et de ping

Une installation toute neuve de la 4.4 ou ultérieure démarre avec le **scan de ports désactivé** : le démarrage rapide demande d’abord, et la vérification des ports n’est activée que si l’administrateur la coche. ARP et ping sont activés dès le départ. Une installation qui existait auparavant n’est pas modifiée.

Deux interrupteurs, chacun activé par défaut (une installation qui ne les change jamais envoie exactement ce qu’elle envoyait avant la 4.2) :

* **Scan de ports** : le scan par connexion TCP des 81 ports, selon le calendrier, sur **Scanner maintenant**, et quand un appareil unique est analysé à nouveau (**Analyser à nouveau**, une confirmation de correction, une nouvelle vérification de risque, la vérification d’un élément de travail ; un appareil dont le scan de ports est désactivé est alors signalé comme exclu du sondage). Les lectures de bannières en font partie : elles ne se connectent qu’aux ports que le scan vient de trouver ouverts.
* **Ping** : la requête d’écho ICMP à chaque hôte qui a répondu au balayage ARP, et le ping que reçoit un appareil unique quand il ne répond pas à sa nouvelle analyse. Avec `--ipv6`, les requêtes d’écho IPv6 suivent aussi l’interrupteur : elles ne partent que tant que l’interrupteur de ping global est activé, jamais vers un appareil dont l’adresse IPv4 a le ping désactivé pour son réseau, et l’écho IPv6 vers tous les nœuds n’est pas envoyé tant qu’un réseau surveillé a le ping désactivé.

Un appareil unique n’est jamais analysé à nouveau tant que l’inventaire en direct contient un appareil industriel à son adresse, ou tant que deux VLAN revendiquent cette adresse, quoi que dise la demande (la même règle que le balayage).

D’où vient la valeur pour un hôte, par interrupteur :

1. **Le réglage propre du réseau.** Dans Réglages → Capture → Réseaux surveillés, chaque réseau IPv4 a **Sondage…** : scan de ports et ping chacun *comme le réglage global* (par défaut), *activé* ou *désactivé*. Quand des réseaux se chevauchent, le plus spécifique qui a sa propre valeur décide. Les balayages ne couvrent que le sous-réseau propre de l’interface principale (seulement son propre /24 quand il a plus de 1022 adresses) ; le tableau indique « not swept » ou « partly swept » pour le reste. Le réglage d’un réseau s’y applique quand même à un appareil unique analysé à nouveau. Le réglage d’un réseau disparaît quand le réseau n’est plus surveillé (retiré dans les Réglages, ou disparu des interfaces et de la ligne de commande), il ne revient donc jamais de lui-même quand le réseau est de nouveau surveillé plus tard.
2. **Le réglage de la console** (Réglages → Capture → Sondage actif), une fois qu’un administrateur en a enregistré un.
3. **Le drapeau de démarrage**, `--no-port-scan` ou `--no-ping`, sinon activé.

Sur `denis run`, le drapeau n’est que la valeur de départ : une fois que la console enregistre un choix, la console l’emporte (un redémarrage ultérieur avec un autre drapeau ne le change pas). **Utiliser les valeurs de la commande de démarrage** sous Sondage actif efface le choix enregistré, le drapeau s’applique donc de nouveau (`PUT /api/interfaces/probing` avec `"default"`). Sur `denis agent`, qui n’a pas de console propre, le drapeau est le seul interrupteur : un choix ou un réglage de réseau qu’un `denis run` antérieur a enregistré dans le même répertoire de données est ignoré. `--passive-only` (et le profil OT sans `--active`) arrête tout, quoi que disent les interrupteurs. Les changements s’appliquent à partir du balayage suivant (un balayage déjà en cours se termine comme il a commencé), sans redémarrage, et sont enregistrés dans le journal d’audit avec l’ancienne et la nouvelle valeur. Seuls les administrateurs peuvent les changer ; comme l’interrupteur est-ouest, ils ne demandent pas de mot de passe (ajouter ou retirer un réseau surveillé le demande).

Un réglage enregistré qui ne peut pas être lu (une valeur endommagée, une erreur de base de données) ne réactive jamais le sondage : le scan de ports et le ping sont alors désactivés partout où ce réglage déciderait (un réglage de réseau dont le réseau est encore connu compte comme désactivé pour ce réseau ; un choix global ou une liste qui ne peut pas du tout être lue désactive les deux partout, ou, pendant que DENIS tourne, conserve les valeurs déjà en vigueur). Le journal et la page Santé le disent jusqu’à ce que le réglage soit enregistré à nouveau.

### Autres sondes qui suivent les interrupteurs

La **sonde de certificat et de page web** (son propre interrupteur à activer, Réglages → Capture → Certificats et pages web) obéit à l’interrupteur du scan de ports : elle ne se connecte pas à un hôte d’un réseau dont le scan de ports est désactivé. Avec le balayage ARP désactivé, elle ne se connecte à rien (4.10.1). Le **test de stabilité de la connexion** n’envoie aucun ping quand le ping est désactivé pour le réseau de sa cible (la passerelle ou le résolveur public), avec `--passive-only`, ou sur une console qui ne capture pas elle-même (une visionneuse, ou la console d’un locataire alimentée par des agents) ; le test signale alors une jambe WAN vide et n’évalue que la jambe navigateur.

### Ce que les interrupteurs ne couvrent pas

* Les **sollicitations de voisin IPv6** (Neighbor Solicitations) de la découverte IPv6 (`--ipv6`) font partie du balayage, comme le balayage ARP, et sont toujours envoyées tant que le ping est désactivé ; seul l’écho IPv6 vers tous les nœuds s’arrête. Voir la découverte IPv6.

### Ce qui ne peut pas être désactivé séparément

* Le balayage ARP se désactive en bloc (**Balayage ARP** dans Réglages → Capture, ou `--passive-only`, ou le profil OT) : aucun réglage ne garde le ping et le scan de ports en supprimant le balayage, parce qu’ils travaillent sur les hôtes que le balayage a trouvés. Une nouvelle analyse que vous demandez (**Analyser à nouveau**, une confirmation de correction) est toujours envoyée.
* La liste des ports analysés, la limite de connexions (64 à la fois) et le délai (800 ms) sont fixés dans le programme.
* La cadence du balayage ARP est fixe (2 ms, ou 50 ms dans le profil OT) et ne peut pas être changée.
* Les lectures de bannières des types toujours actifs (SSH, FTP, SMTP et HTTP) ne peuvent pas être désactivées seules tant que le scan de ports est activé ; seuls les quatre types étendus le peuvent. La désactivation du scan de ports les arrête toutes.
* `--passive-only`, `--exclude`, les intervalles et `--no-extended-banners` sont des options de démarrage, pas des réglages de la console.

## Appareils avec plusieurs adresses MAC

Un second type d’alerte n’a rien à voir avec le trafic propre de DENIS. Un point d’accès, un nœud maillé, un routeur ou un commutateur a souvent plusieurs adresses matérielles : une pour le port filaire et une par radio, différant d’un chiffre ou deux à la fin. Quand l’appareil répond pour la même adresse IP depuis l’une d’elles puis depuis une autre, un outil qui surveille l’ARP voit une adresse IP changer de propriétaire, ce à quoi ressemble aussi un empoisonnement du cache ARP ou une usurpation de MAC. Une telle alerte à propos d’un point d’accès est généralement un faux positif causé par le point d’accès, pas par DENIS ni par quoi que ce soit sur le réseau.

DENIS surveille la même chose (la règle `arp_conflict`), et il peut montrer un tel appareil comme **un seul appareil** avec plusieurs interfaces : quand l’appareil signale ses propres adresses (par exemple par SNMP ou un connecteur), ou quand un administrateur relie les lignes à la main. Voir « one device per physical box » dans l’[API](api.md) et les [Concepts](concepts.md). Un conflit ARP ouvert suspend la liaison automatique jusqu’à sa résolution. Pour faire taire un autre outil, utilisez sa propre exception pour les adresses de ce point d’accès ; vérifiez d’abord que les deux adresses matérielles appartiennent réellement au même point d’accès, par exemple sur son étiquette ou sa page d’administration.

## Voir aussi

[Démarrage rapide](quickstart.md) · [Déploiement](deployment.md) · [Guide OT](ot-guide.md) · [Concepts](concepts.md) · [Dépannage](troubleshooting.md)

<!-- source-sha256: 13b7ba15997408e650df7d8d152b27158b23cb850e5c9f9e8f89959d206d5ff9 -->
