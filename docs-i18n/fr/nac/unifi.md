# Application des mesures : Ubiquiti UniFi

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/unifi.md) fait foi.*

État : **Vérifié sur UniFi Network 10.6.106 / UniFi OS 5.1.33, UCG Ultra : blocage d’un appareil par la politique de pare-feu, blocage d’un flux et leur levée (aussi l’expiration automatique). Vérifié pour les clients sans fil uniquement (UCG Ultra avec un point d’accès nanoHD, dans le laboratoire du propriétaire, le 29 octobre 2026) : blocage d’un appareil par l’adresse MAC du client et déconnexion du client sans fil. Non vérifié : le blocage par MAC d’un client filaire (il n’a pas tenu pour un client derrière un autre commutateur) et les actions sur les ports.** Les actions vérifiées ne portent aucune mention *Expérimental* et n’exigent aucun des deux réglages de laboratoire. Les essais sans fil : *Déconnecter le client sans fil* (les événements du contrôleur ont montré le client déconnecté à 15:56:46 et reconnecté à 15:56:47 : un téléphone se reconnecte généralement aussitôt, ce qui est normal) ; *Bloquer l’appareil* par MAC (le téléphone n’a pas pu se reconnecter avec le bon mot de passe, même après avoir coupé puis rallumé son Wi-Fi) ; levée à la main (il s’est reconnecté aussitôt) ; et la fin automatique après 5 minutes (il s’est reconnecté sans aucune action). Tout le reste ci-dessous a été construit à partir du comportement du contrôleur tel qu’il est publiquement connu et vérifié contre une fausse console dans les propres tests de DENIS.

DENIS se connecte à UniFi de l’une de deux façons, choisie par connecteur sous *Comment DENIS se connecte* : un **compte local** (nom d’utilisateur et mot de passe, comme dans toutes les versions avant la 4.2) ou une **clé d’API** de l’application Network (nouveau en 4.2), ou **les deux**. Ce que chacune peut faire est dans le tableau ci-dessous. La voie par clé d’API a été construite à partir des documents officiels de l’Integration API et de réponses en lecture seule d’un Cloud Gateway Ultra (Network 10.6.106), et vérifiée contre une fausse console dans les propres tests de DENIS ; ce qui a été vérifié depuis sur une vraie console figure dans l’état ci-dessus.

Usage en laboratoire : les deux actions de politique de pare-feu (clé d’API), le blocage par MAC d’un client **sans fil** et la déconnexion d’un client sans fil sont vérifiés et n’exigent aucun réglage de laboratoire. Le blocage par MAC d’un client que le contrôleur ne montre pas comme sans fil (un client filaire) n’a pas tenu derrière un autre commutateur, il reste donc *Expérimental* : DENIS le refuse tant qu’un administrateur n’a pas activé à la fois *Autoriser les connecteurs expérimentaux (usage en laboratoire)* et *Autoriser les actions expérimentales (usage en laboratoire)* sous *Réglages → Politique de réponse*, et il demande l’avertissement coché. La désactivation et la mise en quarantaine d’un port de commutateur restent en plus derrière les deux interrupteurs. La levée d’une action fonctionne toujours.

En plus des refus propres à ce connecteur, toute action passant par lui passe par les gardes communs de DENIS avant que quoi que ce soit soit envoyé : les adresses de boucle locale, non spécifiées, de diffusion et de multidiffusion, DENIS lui-même, la passerelle, et une adresse ou un MAC figurant dans une alerte `arp_conflict` ouverte sont refusés, et une liste que DENIS ne peut pas lire fait refuser l’action.

## Configuration rapide (environ 10 minutes)

**Ce qui doit être sur le chemin.** *Bloquer l’appareil* agit au niveau du contrôleur, sur l’**adresse MAC** d’un client : le contrôleur doit déjà
connaître le client (il s’est connecté une fois). Un client **filaire** reste la question ouverte (voir ci-dessous). Les deux actions sur les ports exigent un **commutateur UniFi** (type d’appareil
`usw`) ; une passerelle telle que le Cloud Gateway Ultra n’a pas de ports de commutateur de ce genre, et la déconnexion d’un client sans fil exige
un point d’accès adopté. DENIS doit atteindre l’adresse du contrôleur directement en HTTPS (pas par `unifi.ui.com`).
Depuis la 4.2, un connecteur UniFi est un pare-feu sur le chemin comme les autres : remplissez **Réseaux entre lesquels ce pare-feu
route** avec les réseaux de la passerelle (par exemple `192.168.14.0/24`). Seul un appareil ayant une adresse actuelle dans
l’un d’eux obtient les réponses UniFi dans la réponse de la fenêtre Réagir ; pour tout autre appareil elles sont listées sous
*Autres équipements*, et l’automatisation ne les utilise jamais. Les actions sur les ports n’agissent que sur un port d’un
commutateur UniFi : la fenêtre Réagir ne les propose jamais pour un port d’un commutateur que DENIS lit en SNMP (un Cisco, par exemple).

1. **Un compte local pour DENIS.** Dans UniFi OS : *Admins & Users → Create New Admin*, cochez *Restrict to Local Access Only*, donnez-lui un
   nom d’utilisateur (par exemple `denis`) et un long mot de passe aléatoire, et le rôle d’application Network *Site Admin* pour le seul site
   (ou le rôle minimal qui peut bloquer des clients ; les noms exacts des rôles diffèrent d’une version à l’autre). Ce ne doit pas être le compte
   propriétaire, et ce ne doit pas être un compte cloud (`ui.com`) avec connexion en deux étapes : un tel compte ne peut pas se connecter par
   l’API locale.
2. **Établissez deux faits :** si le contrôleur est une **console UniFi OS** (Dream Machine, Cloud Gateway, Cloud Key Gen2+) ou un
   contrôleur logiciel classique, et le **nom court du site** (`default` sauf s’il a été renommé ; il figure dans
   l’adresse de l’application Network, `/network/<site>/`).
3. **Dans DENIS :** *Réseau → Équipements → + Ajouter un connecteur…* → *Ubiquiti UniFi (contrôleur local)* :
   **Adresse du contrôleur** (`https://192.0.2.10`, sans chemin ; ajoutez `:port` si ce n’est pas 443), **Nom court du
   site**, **Nom d’utilisateur**, **Mot de passe**, cochez **Il s’agit d’une console UniFi OS (Dream Machine, Cloud
   Key Gen2+, …)** pour une console (laissez décoché pour un contrôleur classique ; un mauvais choix échoue à la
   connexion et ne change rien), **Profil de port de quarantaine (nom ou identifiant, facultatif)** seulement si vous
   en avez construit un (voir *Configuration*), et **Ne jamais bloquer ces adresses MAC** : la carte réseau propre de
   DENIS, la passerelle, le contrôleur et tout point d’accès ou commutateur sur lequel vous comptez. **Vérifier le
   certificat TLS** reste coché si le certificat de la console est approuvé ; le certificat propre de la console est
   auto-signé, collez-le donc en PEM dans **Certificat épinglé** (dans un laboratoire, vous pouvez décocher la
   vérification). Appuyez sur **Tester la connexion**.
4. **Réglages → Politique de réponse :** cochez *Autoriser les administrateurs à bloquer des appareils depuis DENIS*. Les actions vérifiées n’ont besoin de rien de plus. Les deux interrupteurs de laboratoire (*Autoriser les connecteurs expérimentaux* et *Autoriser les actions expérimentales*) ouvrent les actions expérimentales de **tous** les connecteurs : ne les cochez que pour en essayer une.
5. **Premier essai, sur un appareil sans risque :** *Réagir → Bloquer l’appareil* sur un client de test pendant **5 minutes**. Une cible avec seulement une adresse
   IP est refusée ; le plan a besoin du MAC du client. Résultat attendu : un client sans fil est déconnecté aussitôt ;
   le contrôleur montre le client comme *Blocked* ; à la fin du temps (ou à la **levée**) DENIS le débloque. **Sur une vraie
   console, le blocage n’a pas tenu pour un client filaire derrière un autre commutateur** (le contrôleur le montrait comme *Blocked*, mais
   son trafic est revenu avant la fin du temps) : utilisez la méthode par politique de pare-feu pour les appareils filaires. Le plan avertit quand
   le contrôleur ne dit pas que le client est sans fil, et la méthode par politique de pare-feu est celle que DENIS présélectionne quand
   les deux sont configurées.

**Si quelque chose échoue :** un échec de connexion signifie que le compte est un compte cloud, a une connexion en deux étapes, n’est pas un
compte local, ou que la case de la console ne correspond pas au type de contrôleur ; « le contrôleur n’a aucun site de ce nom » signifie que le nom
court du site est faux ; un client « dont le contrôleur n’a aucun enregistrement » ne s’est jamais connecté à ce site ; un port est refusé comme
liaison montante, membre d’une agrégation de liens, trunk, ou parce qu’un autre appareil UniFi ou un MAC listé est derrière lui.

**Ce que fait chaque action et comment elle est vérifiée :** *Bloquer l’appareil* envoie `block-sta` pour le MAC et relit le client
(`blocked`) ; *Déconnecter le client sans fil* envoie `kick-sta`, puis regarde une fois la liste des clients du contrôleur et note si le client a disparu ou s’est reconnecté (un client qui se reconnecte aussitôt est un résultat normal, pas un échec) ; **Lever** envoie `unblock-sta` seulement tant que le client est toujours bloqué. **Prolonger** ajoute du temps à ce qui reste ou
fixe une nouvelle fin à partir de maintenant ([comment](../enforcement.md#réponses-actives)), et demande votre mot de passe. Les actions sur les ports modifient **un champ d’une entrée de port** et sont relues.
Rien n’est créé sur le contrôleur qui ait un nom, il n’y a donc rien à nettoyer à la main.

## Ce que fait chaque action, et ce qu’elle ne fait pas

| Action | Ce que DENIS envoie | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (`block_sta`) | `POST cmd/stamgr` `block-sta` pour l’adresse MAC du client, puis relit le client (`stat/user/{mac}`, `blocked`). Levé avec `unblock-sta`, seulement tant que le client est toujours bloqué. | Il bloque par **adresse MAC** : une cible avec seulement une adresse IP est refusée. Un client sans fil est déconnecté aussitôt. **Pas fiable pour un client filaire derrière un autre commutateur** (voir ci-dessous) : le plan avertit, et la relecture dit seulement que le contrôleur montre le client comme bloqué. Un client dont le contrôleur n’a aucun enregistrement est refusé. |
| **Déconnecter un client sans fil** (`kick_sta`, « terminer les sessions ») | `POST cmd/stamgr` `kick-sta`, après avoir vérifié que `stat/sta` montre le client connecté et sans fil. | **Clients sans fil uniquement.** Un client filaire, un client non connecté et un client dont la ligne ne dit pas s’il est filaire sont refusés. Le client peut se reconnecter aussitôt : cela met fin à une session, cela ne tient pas le client à l’écart. La levée ne fait que fermer l’enregistrement : une session terminée ne peut pas être annulée, rien n’est envoyé. |
| **Désactiver le port** (`port_disable`) | `PUT rest/device/{id}` avec la liste des substitutions de ports de l’appareil, dans laquelle l’entrée du seul port utilise le profil de port intégré **Disabled** du contrôleur. Le port est relu sur le contrôleur. | Il ne modifie jamais aucun autre port, aucun autre champ, ni aucun profil ou réseau. Un contrôleur sans profil nommé Disabled refuse. |
| **Quarantaine** (`port_profile`) | La même écriture, avec l’entrée du seul port sur le **profil de port que vous avez créé** pour la quarantaine. | DENIS ne crée ni ne modifie jamais un profil de port ou un réseau, et n’écrit jamais de règle de pare-feu : ce que le réseau de quarantaine autorise est votre propre définition. Le profil ne doit porter que son réseau natif (aucun réseau étiqueté), sinon DENIS refuse. |
| **Bloquer l’appareil : politique de pare-feu sur la passerelle** (`fw_policy`, clé d’API) | Une **politique de pare-feu** par zones pour chaque paire de zones : de la zone du réseau de l’appareil vers chaque zone du site, la propre zone de l’appareil comprise, sauf la zone **Gateway** (sauf si vous cochez cela). Chaque politique a l’action **BLOCK** (abandonné silencieusement, jamais REJECT), un filtre source d’exactement un élément, l’adresse de l’appareil en `a.b.c.d/32` (IPv4 uniquement : DENIS ne peut pas encore dire le réseau d’une adresse IPv6 et la refuse), et est placée **en premier** dans l’ordre de sa paire de zones ; l’ordre est relu. Un blocage ultérieur place sa propre politique en premier, une politique antérieure de DENIS se retrouve donc derrière des politiques de DENIS uniquement, ce qui compte toujours comme en vigueur ; une politique de quelqu’un d’autre devant elle, non. La relecture compare toute la politique avec ce que DENIS a écrit (action, zones, la seule adresse, la famille d’adresses, `matchOpposite`, et pour un flux le protocole et le port) : une politique modifiée dans la console est *non confirmée*. Levée par suppression des politiques. | Elle reconnaît l’**adresse IP** de l’appareil, et non son adresse MAC : une autre adresse de l’appareil (IPv6, un autre réseau) n’est pas bloquée, et le plan le dit. **Le trafic à l’intérieur du réseau propre de l’appareil est commuté et n’atteint jamais la passerelle : il n’est pas bloqué.** L’appareil peut toujours atteindre la passerelle elle-même (DHCP, DNS), il garde donc son adresse et reste visible. **On n’a pas testé si les connexions déjà ouvertes sont coupées.** Un appareil de la liste des protégés, l’adresse propre de la passerelle et une adresse n’appartenant à aucun réseau du site sont refusés. |
| **Bloquer une connexion** (`fw_flow`, clé d’API) | Une politique de pare-feu de la zone de la source vers la zone de la destination (`External` pour une adresse sur internet), avec l’adresse de destination comme unique élément `/32`, et le port et le protocole du flux quand il en a **[verify la forme du filtre de port et de protocole sur la console]**. Placée en premier dans sa paire, relue, supprimée à la levée. | Uniquement le trafic qui passe par la passerelle. Avec le seul compte local, elle n’est pas proposée. Une politique couvre un sens : un blocage dans les deux sens est refusé (4.10.1) ; bloquez l’autre sens par une action à part. |

### Ce que les deux actions sur les ports refusent (et ne peuvent pas être persuadées du contraire)

Seul un port que le contrôleur montre comme un simple port d’un **commutateur** UniFi (type d’appareil `usw`) est modifié. Le port est relu juste avant l’écriture, et un port qui a changé depuis le plan est refusé. Sont refusés :

* une **liaison montante** (`is_uplink`), un membre ou maître d’une **agrégation de liens**, un port **miroir** ;
* un port avec un **voisin LLDP**, un port avec **un autre appareil UniFi** du site derrière lui (son MAC dans la table MAC du port ou comme châssis LLDP : points d’accès, autres commutateurs, la passerelle), et un port avec une **adresse MAC de votre liste des protégés** derrière lui. Le contrôleur ne sait rien des appareils qu’il ne gère pas, **listez donc DENIS lui-même, votre passerelle et le contrôleur dans *Ne jamais bloquer ces adresses MAC*** (ce sont aussi les appareils par lesquels DENIS est atteint). Un port derrière lequel se trouve l’un d’eux est alors refusé ;
* un **trunk** : un port dont le profil porte une liste personnalisée de réseaux étiquetés (`forward: customize`) ;
* un port avec des **réseaux définis sur le port lui-même**, à côté de son profil (4.10.1) : DENIS ne modifie que le profil et ne peut pas dire lequel des deux le commutateur suit ;
* un port que DENIS ne peut pas lire, un port déjà coupé, un commutateur inconnu, un appareil qui n’est pas un commutateur, un numéro de port qui n’est pas un nombre de 1 à 256.

Une quarantaine est aussi refusée pour un port avec **plus d’un appareil** derrière lui, avec un **réseau voix** (un téléphone est probablement derrière), ou sous **contrôle de port 802.1X**. Un port qui laisse passer des réseaux étiquetés qui lui sont propres (profil « All », la valeur d’usine) demande une case cochée : DENIS remplace tout le profil du port, ensuite il ne porte donc plus que le profil de quarantaine.

DENIS garde une action active par port : une désactivation et une quarantaine du même port ne peuvent pas être actives toutes deux.

### Comment la liste des substitutions est écrite

Les `port_overrides` d’un appareil sont remplacés en entier par un seul `PUT`. DENIS lit donc l’appareil immédiatement avant l’écriture, ne modifie **que la seule entrée du seul port** (uniquement son `portconf_id`), conserve toutes les autres entrées exactement comme le contrôleur les a rapportées, et écrit sous un verrou par instance de contrôleur. La levée ne remet que **ce seul champ**, et seulement tant que l’entrée montre toujours le profil de DENIS : si quelqu’un a entre-temps mis le port sur un autre profil, DENIS le laisse tranquille et le dit dans les étapes. Si l’entrée n’existait pas auparavant, elle est retirée ; si elle existait, tout le reste (un nom, le mode PoE) reste tel qu’il est à ce moment.

## Bloquer un domaine : non proposé (4.5)

Les politiques de pare-feu de la console peuvent reconnaître un **domaine** comme destination (documenté dans les pages d’aide d’Ubiquiti), et un client tiers de l’Integration API modélise un filtre de domaine dans une politique (meilleure estimation pour les noms de champs). DENIS n’a trouvé **aucune documentation Ubiquiti de ce champ dans l’interface qu’il utilise**, et n’écrit pas un langage de règles qu’il ne peut pas vérifier, *Bloquer un domaine* n’est donc **pas proposé** sur UniFi. Rien n’a été essayé. Le repli est le même que partout : bloquez les adresses vers lesquelles le nom se résout (*adresses seulement, peuvent changer*) avec la méthode par politique de pare-feu.

## Les types de contrôleurs

* **Console UniFi OS** (Dream Machine, Cloud Gateway, Cloud Key Gen2+) : connexion sur `/api/auth/login`, API sous `/proxy/network`, et chaque appel porte le `X-Csrf-Token` de la connexion. Quand une réponse porte un jeton plus récent (`X-Updated-Csrf-Token`), DENIS utilise celui-là à partir de là.
* **Contrôleur classique** (logiciel ou auto-hébergé) : connexion sur `/api/login`, sans préfixe, sans en-tête CSRF.
* La configuration dit de quel type il s’agit (**aucune valeur par défaut**). Un mauvais choix échoue à la connexion et ne change rien.
* **Site :** le nom court du site (`default` sauf s’il a été renommé). Les actions nouvelles en 4.1 vérifient que le contrôleur a un site de ce nom (`GET /api/self/sites`) avant toute autre chose.
* **Compte local et session :** un compte **local** du contrôleur avec un nom d’utilisateur et un mot de passe, connecté pour chaque action et abandonné quand elle se termine. Un compte cloud (`unifi.ui.com`) avec connexion en deux étapes ne peut pas se connecter par l’API locale. Le blocage de client, la déconnexion sans fil et les deux actions sur les ports l’utilisent (`cmd/stamgr`, `rest/device`), inchangés.
* **Clé d’API :** envoyée dans l’en-tête `X-API-KEY` à l’Integration API sous `/proxy/network/integration/v1` (certificat propre auto-signé de la console : collez-le dans *Certificat épinglé*, ou donnez à la console un certificat que DENIS approuve ; ne désactivez *Vérifier le certificat TLS* que sur un réseau de confiance). La liste des clients, les réseaux, les zones de pare-feu et les politiques de pare-feu sont lus par elle, et les politiques de pare-feu propres à DENIS sont ajoutées, ordonnées et supprimées par elle. Les listes sont lues page par page, au plus 4000 éléments ; une liste plus longue est refusée plutôt que lue en partie, de même qu’une réponse qui n’est pas une liste (une page de proxy, un corps vide) ou une liste qui se termine avant le nombre que la console a donné : une levée ne conclut jamais « il n’en reste aucune » à partir d’une liste qu’elle n’a pas pu lire. Un site avec plus de 64 réseaux est refusé de la même façon. Quand plusieurs réseaux contiennent une adresse, celui au plus long préfixe décide de sa zone. *Tester la connexion* lit la version de Network (9.4 ou plus récente est nécessaire pour les politiques de pare-feu avec une clé), le site, les zones (aucune signifie que le site n’utilise pas le pare-feu par zones), une politique et un client, et n’écrit rien. Une version trop ancienne ou un site sans zones fait échouer le test, avec la seule clé d’API et avec les deux connexions (les méthodes par politique de pare-feu ne fonctionneraient pas). Avec la seule clé d’API, les méthodes du compte local (blocage d’un client, déconnexion, actions sur les ports) sont refusées dès le plan, et les politiques de pare-feu avec le seul compte local, avant que quoi que ce soit soit envoyé.
* L’UniFi hébergé dans le cloud (`unifi.ui.com`) est hors du périmètre : DENIS doit atteindre le contrôleur directement.

## Configuration

1. Créez (ou réutilisez) un **compte local** du contrôleur pour DENIS. Un *Site Admin* pour le seul site suffit pour bloquer des clients ; modifier les réglages de port d’un commutateur exige le droit de modifier les appareils du site **[verify]**. N’utilisez pas le compte propriétaire.
2. Notez si le contrôleur est une **console UniFi OS** ou un contrôleur **classique**, et le **nom court du site**.
3. **Profil de port de quarantaine (facultatif).** Dans le contrôleur, créez un profil *Switch Ports* (Settings → Profiles) : son **réseau natif** est votre VLAN de quarantaine, avec DHCP et les règles que vous y voulez, et il ne porte **aucun réseau étiqueté**. Saisissez son **nom ou identifiant** dans *Profil de port de quarantaine*. Laissez vide pour désactiver la quarantaine de port.
4. *Réseau → Équipements* → **Ubiquiti UniFi** → **Ajouter** : l’adresse du contrôleur (`https://host[:port]`, sans chemin), le site, le nom d’utilisateur, le mot de passe, la case de la console, le profil de port de quarantaine, et **les adresses MAC à ne jamais bloquer** : la carte réseau propre de DENIS, la passerelle, le contrôleur et tout point d’accès ou commutateur sur lequel vous comptez.
5. **Pour une action sur un port**, la cible est l’**adresse MAC** du commutateur et le **numéro de port** tel que le contrôleur le numérote (de 1 à 256).

### Avec une clé d’API (4.2)

1. Dans UniFi OS, créez un administrateur local pour DENIS (par exemple `denis`) avec accès à l’application **Network** uniquement, accès distant désactivé. Une clé porte **tous les droits de l’administrateur qui l’a créée**, et il n’y a pas de portée plus étroite par clé : la clé peut modifier tout réglage Network que cet administrateur peut modifier. Un rôle qui permet à l’administrateur d’ajouter des politiques de pare-feu est nécessaire (*Site Admin* suffit **[verify le rôle minimal ; la clé d’un administrateur View Only doit être refusée quand elle écrit]**).
2. Connecté avec cet administrateur, ouvrez l’application Network, *Settings → Control Plane → Integrations*, et créez une **Clé d’API**. Elle n’est montrée qu’une fois.
3. Dans le connecteur, choisissez *Comment DENIS se connecte* : **Clé d’API** (ou **Les deux**, pour garder aussi le blocage de client et les actions sur les ports du compte local), collez la clé, et cochez **Autoriser DENIS à créer des politiques de pare-feu sur cette console**. Avec la clé seule, le nom d’utilisateur peut rester vide.
4. Facultatif : *Les politiques de pare-feu bloquent aussi l’accès de l’appareil à la passerelle* (désactivé par défaut), et *Nombre maximal de politiques de pare-feu de DENIS sur ce site* (50 par défaut : DENIS refuse un blocage qui le dépasserait).
5. Le site doit utiliser le **pare-feu par zones** (Network 9 et ultérieurs y migrent). *Tester la connexion* le dit quand ce n’est pas le cas.

## Déblocage, levée et expiration

* **Blocage de client :** levé avec `unblock-sta` seulement tant que le client est toujours bloqué. Un client que quelqu’un d’autre a déjà débloqué est laissé tranquille.
* **Ce qui compte comme réponse au sujet du client (4.9.0).** DENIS lit `stat/user/{mac}` sur le site du connecteur et ne prend
  que les enregistrements de `data` qui nomment ce client (`mac`). `"blocked": true` est bloqué, `"blocked": false` ne l’est pas. Un enregistrement
  du client sans aucune clé `blocked` est lu comme non bloqué (meilleure estimation : un client que le contrôleur n’a jamais bloqué
  ne porte pas cette clé ; cela n’a pas été vu sur du matériel réel). Tout le reste est *impossible à dire* : un `blocked` qui n’est ni true ni
  false, des enregistrements qui se contredisent, une liste qui ne contient que d’autres clients, et aussi aucun enregistrement du client sur ce site (`404`
  ou une liste vide). Le blocage d’un client dont le contrôleur n’a aucun enregistrement est refusé, comme auparavant. Une levée qui ne peut pas le dire
  n’écrit rien, ne dit jamais *restauré*, et laisse l’action active (*Retrait échoué*) pour être levée de nouveau une fois que le
  contrôleur répond clairement ; ou retirez le blocage dans le contrôleur et fermez l’enregistrement avec *Résolu à la main*.
* **Un autre contrôleur ou site.** Un blocage n’est levé que sur le contrôleur et le site sur lesquels il a été fait : une fois que le
  connecteur pointe vers une autre adresse ou un autre site, la levée est refusée (*Retrait échoué*) et rien n’est envoyé.
  Changer le site d’un connecteur ayant des actions actives demande la même confirmation que changer son adresse (4.9.0).
* **Actions sur les ports :** voir ci-dessus. Une levée que le contrôleur refuse laisse l’action active, signalée, et retentée ; elle n’est jamais close.
* **L’expiration** annule une action après sa durée, quoi que disent l’interrupteur d’urgence, le plafond horaire et les deux interrupteurs de laboratoire.
* L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`). Un blocage de client que l’ancien *Bloquer…* a fait est transformé en action ordinaire par la vérification de démarrage de la 4.9.0 et est levé comme telle, quand son enregistrement nomme le contrôleur et le site vers lesquels le connecteur pointe maintenant (sinon il est marqué pour une levée à la main, Santé `nac_old_row_other_destination`) ; tout autre enregistrement de l’ancienne route est levé sur le contrôleur et fermé avec *Résolu à la main…* ([Application des mesures](../enforcement.md)).

## Quand un blocage sur le contrôleur change (4.5)

* **Politiques de pare-feu.** La vérification horaire et **Vérifier** ne closent une action comme retirée en dehors de DENIS que quand aucune de ses
  politiques ne reste. Une politique de quelqu’un d’autre (ou d’une autre installation DENIS) placée devant celle de DENIS dans sa paire de zones, une
  politique modifiée ou désactivée sur la console, ou l’une de plusieurs politiques retirée garde l’action en vigueur avec un
  avis ; la levée supprime quand même ce qui reste.
* **Une politique renommée ou décrite autrement dans la console (4.10.1).** Tant que sa description dit encore *DENIS
  managed* pour cette action, une politique renommée est un écart et la levée la supprime. Une politique qui a gardé
  son nom mais perdu cette description n’est pas supprimée, car DENIS ne peut pas prouver qu’il l’a créée : la levée
  est refusée et le dit. Supprimez la politique dans la console, ou renommez-la si elle doit rester, et levez de
  nouveau l’action.
* **Quarantaine.** Une quarantaine dont le profil de port laisse désormais passer des réseaux étiquetés garde l’action en vigueur avec un
  avis.
* **Réseaux définis sur le port lui-même (4.10.1).** UniFi peut stocker des réseaux dans les réglages propres du port,
  à côté de son profil, et ils peuvent l’emporter sur le profil de quarantaine (meilleure estimation d’après les
  données du contrôleur). La quarantaine d’un tel port est refusée : effacez-les d’abord sur le port. Des réseaux
  définis sur le port après la quarantaine laissent l’action en vigueur avec un avis.
* **Deux actions sur un port.** Un port sur le profil de port de quarantaine n’est pas désactivé par-dessus (levez d’abord
  la quarantaine) : la levée de la désactivation rendrait sinon la quarantaine sans qu’aucune action ne reste pour y mettre fin.
* **Levée après la suppression du profil antérieur.** Le port reçoit le profil de la table des ports du commutateur, et une étape
  le dit, au lieu d’un refus à chaque nouvelle tentative. Une ligne de port sans données d’annulation dit de modifier le port dans le contrôleur
  et de marquer l’action comme résolue.
* **Un port derrière lequel DENIS ne voit pas.** S’il manque dans la réponse du contrôleur la table d’adresses du
  port, la liste des appareils du site ou le commutateur lui-même dans cette liste, le port est refusé : DENIS ne peut
  pas dire ce qu’il y a derrière.
* **Une réponse sans la liste des surcharges de port (port override).** DENIS réécrit cette liste en entier. Si le
  contrôleur n’en envoie pas, une action de port est toujours refusée (`port_list_missing`, 4.11.0 ; avant, c’était un
  avertissement à cocher), dans le plan et de nouveau juste avant l’écriture : les réglages des autres ports seraient
  perdus. Une liste vide est une réponse, et on y écrit. Une levée sans la liste dit que DENIS ne peut pas dire si le
  port est toujours tel que DENIS l’a réglé ; l’action reste en vigueur et peut être levée à nouveau, à la main ou par
  DENIS, dès que le contrôleur envoie la liste. C’est seulement quand le port lui-même montre déjà un autre profil que
  la levée se termine, comme pour un port que quelqu’un a modifié.
* **Un verrou par console et par site** pour la liste des substitutions de ports, comme pour l’ordre du pare-feu : deux instances de connecteur
  d’un même site n’entremêlent jamais leur lecture et leur écriture.
* **Le propre chemin de DENIS vers le contrôleur.** Un port avec l’une des adresses matérielles de cette machine derrière lui est refusé,
  comme un port avec une adresse protégée.
* Une levée n’est pas arrêtée par un MAC mis sur la liste des protégés après le blocage.
* Un blocage d’une adresse MAC privée (aléatoire) dit dans le plan que l’appareil peut revenir avec une autre.

## Orphelins

Les actions du compte local ne créent **aucun objet nommé** sur le contrôleur : l’enregistrement est le registre (les données d’annulation d’une action sur un port contiennent le commutateur, le port, l’existence d’une substitution et le profil à rendre).

Les politiques de pare-feu de la voie par clé d’API sont nommées `denis-<install tag>-<action>-<n>` et portent une description `DENIS managed; owner <tag>; action <id>; by <login>; expires <time>` (jamais votre motif). Une politique n’est à DENIS que quand son nom, sa description et l’origine `USER_DEFINED` propre à la console le disent tous : une politique à vous avec un nom semblable n’est jamais listée, modifiée ni retirée. La réconciliation liste comme orphelines les politiques de ce genre qu’aucune action active n’explique, que vous pouvez retirer depuis *Réseau → Réponse*. Une politique que vous supprimez ou désactivez dans la console est signalée comme *modifiée en dehors de DENIS* ; DENIS ne la remet pas. Si quelqu’un réordonne une paire de zones pendant que DENIS place sa politique, l’action est marquée non confirmée et la politique reste en vigueur. Le placement d’une politique lit et écrit l’ordre de sa paire de zones sous un verrou par adresse de console et par site, deux connecteurs du même site ne s’entremêlent donc jamais. Tant que le registre a des actions de politique de pare-feu d’un connecteur, une liste d’orphelins qui ne peut pas être lue (plus de clé d’API) est une erreur, et la dernière liste reste montrée.

## Ce qui est vérifié

**Sur une vraie console UniFi** (UniFi Cloud Gateway Ultra, UniFi Network 10.6.106, UniFi OS 5.1.33, clé d’API, pare-feu par zones, 2026-10) : *Bloquer l’appareil* avec la politique de pare-feu, *Bloquer une connexion*, et leur levée à la main, de manière anticipée et à l’expiration. Avec un point d’accès nanoHD (29 octobre 2026) : le blocage par MAC et la déconnexion d’un client sans fil. Non testées sur du matériel réel : les actions sur les ports (exigent un commutateur UniFi) ; elles restent *Expérimentales*. Le blocage de client par MAC (connexion *Les deux*) a été essayé sur un client filaire derrière un autre commutateur et **n’a pas tenu** : le contrôleur montrait le client comme bloqué et DENIS a relu cela, mais le trafic est revenu avant la fin du temps ; pour un client qui n’est pas sans fil, il reste *Expérimental*. Dans les propres tests de DENIS, contre un contrôleur simulé : les anciennes routes font les mêmes appels et la même ligne de registre que le code d’avant la 4.1 sur une console et sur un contrôleur classique ; blocage et levée ; refus d’un client inconnu, déjà bloqué ou protégé et d’une adresse IP ; la rotation du jeton CSRF ; un site que le contrôleur n’a pas ; réponses perdues, écritures refusées et erreurs de serveur ; désactivation et mise en quarantaine d’un port avec chaque substitution laissée comme elle était, chaque refus strict du tableau ci-dessus, un port qui change entre le plan et l’application, une levée qui laisse tranquille un port modifié, une levée que le contrôleur refuse ; la déconnexion sans fil et ses refus ; l’expiration qui ignore l’interrupteur d’urgence, le plafond et les deux interrupteurs de laboratoire ; les refus de laboratoire qui n’envoient aucune requête ; le blocage de flux refusé avec zéro requête. Un Cloud Gateway Ultra n’a pas de ports de commutateur UniFi : un essai réel des actions sur les ports exige un commutateur UniFi.

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* `GET stat/device/{mac}` renvoie l’`_id` de l’appareil, le `type` (`usw` pour un commutateur), la `port_table` (par port `port_idx`, `is_uplink`, `aggregated_by`, `op_mode`, `portconf_id`, `enable`, `lldp_table`, `mac_table`) et les `port_overrides`. Un port sans `is_uplink` est inconnu et refusé.
* `PUT rest/device/{id}` avec `{"port_overrides": [...]}` remplace la liste, prend effet sur le commutateur sans autre étape, et un port dont l’entrée utilise le profil Disabled s’éteint.
* `GET rest/portconf` liste les profils avec `_id`, `name`, `forward` (`all`, `native`, `customize`, `disabled`), `native_networkconf_id`, `voice_networkconf_id` et `dot1x_ctrl` ; le profil intégré nommé `Disabled` a `forward: disabled`.
* `GET stat/sta` liste les clients connectés avec `is_wired` ; `kick-sta` met fin à une session sans fil.
* **Ce que `block-sta` fait à un client filaire.** UniFi documente le blocage comme une déconnexion pour les clients sans fil. Sur un UCG Ultra (Network 10.6.106), il n’a pas arrêté un client filaire derrière un autre commutateur bien que le contrôleur l’ait montré comme bloqué (2026-10-21). Utilisez la méthode par politique de pare-feu pour les appareils filaires.
* Le fait que l’application Network conserve un blocage de client au travers d’un redémarrage de la console.
* Le rôle dont un compte limité a besoin pour les écritures sur les ports.

## Limites

* Un site par instance de connecteur.
* Politiques de pare-feu (clé d’API) : uniquement le trafic qui passe par la passerelle ; aucune règle ACL sur un commutateur UniFi n’est écrite dans cette version (la console utilisée pour les essais n’offre pas d’ACL de commutateur) ; la quarantaine et les actions sur les ports restent sur le compte local.
* Le trafic à l’intérieur d’un VLAN commuté, non routé, ne passe jamais par la passerelle : le blocage d’un client au niveau du contrôleur est le seul contrôle qui le couvre, et son comportement pour le filaire est l’inconnu ci-dessus.
* Une action sur un port de commutateur n’est pas une règle de pare-feu : elle coupe ou déplace un port, avec tout ce qui est derrière. Les appareils que le commutateur liste sur le port (`mac_table`) sont comparés à la [liste « Ne pas toucher »](../enforcement.md#appareils--ne-pas-toucher-), et le plan les nomme.
* La session de connexion locale est gardée en mémoire (voir *Limites de connexion* ci-dessous) ; il n’y a pas de maintien actif.

## Limites de connexion

Un contrôleur UniFi limite la fréquence à laquelle un compte peut se connecter (HTTP 429). Avec *Comment DENIS se connecte = Les deux*, DENIS se connecte avec le compte local pour le blocage de client, la fin de session sans fil et les actions sur les ports. Depuis la 4.2.1, il se connecte **une fois** et réutilise cette session pour les vérifications de plan, *Vérifier à nouveau*, *Tester la connexion* et les actions, jusqu’à 10 minutes sans usage et 30 minutes en tout. La session ne vit qu’en mémoire (jamais sur disque, dans un journal ni dans le registre) et est abandonnée dès que l’adresse, le nom d’utilisateur ou le mot de passe change, ou quand le contrôleur répond qu’elle a expiré (DENIS se connecte alors une fois de plus). La voie par clé d’API n’exige aucune connexion.

Quand le contrôleur répond bien 429, DENIS attend aussi longtemps que le contrôleur le demande (`Retry-After`, au plus 2 minutes ; 1 minute s’il ne le dit pas) avant de réessayer de se connecter, et montre « UniFi limite la fréquence de connexion de DENIS. Attendez quelques minutes et vérifiez à nouveau. » C’est une réponse temporaire, pas un refus de DENIS : rien n’a été modifié, et vérifier de nouveau plus tard fonctionne.

Utilisez un **compte local dédié** pour DENIS (un rôle limité à ce dont DENIS a besoin, pas votre propre compte administrateur), pour que les connexions de DENIS et les vôtres ne comptent jamais les unes contre les autres.

## Identifiants

Nom d’utilisateur (configuration en clair), mot de passe (`nac.unifi.password`) et clé d’API (`nac.unifi.api_key`), tous deux dans le magasin de secrets chiffré, en écriture seule dans le formulaire. Ni l’un ni l’autre n’est jamais écrit dans le registre, le plan, les étapes, le journal d’audit, une notification, une ligne de journal ou un paquet d’assistance ; une erreur de la console est réduite à son statut et à son code avant que DENIS la conserve.

## Visibilité des clients (lecture seule, 4.3)

Avec **Lire les clients que ce contrôleur voit** coché, DENIS liste les clients que la console voit et les montre sur la carte
*Réseau → Carte* (un client Wi-Fi sous son point d’accès, avec son SSID et son VLAN), dans le panneau de l’appareil sur la carte (« Vu sur le SSID
Corporate, VLAN 120, via AP-07 of UniFi A, il y a 2 min ») et comme *N clients vus* sur la ligne du connecteur de *Réseau →
Équipements*. **Il n’écrit jamais** : chaque requête est un `GET` (plus la connexion du compte local), rien n’est bloqué,
déconnecté ni modifié sur la console, et rien de ce qu’il lit ne décide ni n’assouplit une réponse : un port de commutateur que DENIS lit en
SNMP garde sa place sur la carte, et les actions sur les ports, les plans et les gardes n’utilisent jamais ce qu’un contrôleur rapporte.

* **Activé par défaut pour un nouveau connecteur UniFi.** Un connecteur créé avant la 4.3 ne lit rien tant qu’un administrateur n’a pas coché la
  case (Modifier le connecteur). La décocher oublie ce qui a été lu.
* **Ce qui est lu**, toutes les 2 minutes, par le seul nœud leader :
  * avec le compte local : `GET {prefix}/api/s/{site}/stat/sta` (les clients connectés maintenant : MAC, IP, nom d’hôte, filaire ou
    sans fil, point d’accès, SSID, VLAN, signal, commutateur et port, première et dernière observation, l’indicateur de blocage propre à la console) et
    `GET .../stat/device` (les noms des points d’accès, des commutateurs et de la passerelle). `{prefix}` est `/proxy/network` sur une
    console UniFi OS, rien sur un contrôleur classique ;
  * avec la clé d’API seule : les `GET /sites/{id}/clients` et `/sites/{id}/devices` de l’Integration API (paginés). Cela donne
    le client, son adresse, filaire ou sans fil, et l’appareil auquel il est connecté, mais **ni SSID, ni VLAN, ni signal, ni port** ;
    la ligne Équipements le dit.
* **Autorisations :** un compte local avec le rôle *View Only* pour l’application Network, ou une clé créée par un tel
  administrateur, suffit pour la lecture. Utilisez un compte séparé si le connecteur agit aussi.
* **Bornes :** au plus 4 000 clients par lecture (20 pages de 200) et 1 000 appareils gérés ; chaque texte coupé à 96
  caractères ; 15 s par requête ; la réponse de la console est limitée en taille. Une liste plus longue est une lecture *partielle* : les clients qu’elle
  ne nomme pas sont gardés tels quels, jamais considérés comme partis. Après une lecture échouée, la dernière liste est gardée, la lecture suivante attend
  plus longtemps (jusqu’à 30 minutes), et après trois lectures manquées, Santé dit que la console n’a pas pu être lue.
* **Correspondance :** par adresse MAC à l’intérieur du site du connecteur, puis par une adresse IP qu’exactement un appareil de ce site détient
  (un client que la console connaît sous un autre MAC). Un client que DENIS ne connaît pas ne crée aucun appareil. Un appareil dont le MAC est
  aléatoire n’est jamais mis en correspondance par adresse. L’itinérance, une nouvelle adresse ou un nouveau VLAN sont gardés comme *Avant : ...* dans le panneau.
* **Vérifié avec :** vérifié sur un Cloud Gateway Ultra (Network 10.6.106) : le MAC du client et l’indicateur filaire/sans fil. Non vérifié sur du
  matériel : le MAC et le port de commutateur, le VLAN, la dernière observation, et chaque champ sans fil : les champs de
  `stat/sta` `essid`, `vlan`, `ap_mac`, `sw_mac`, `sw_port`, `signal`, `first_seen`, `last_seen` et la caractéristique d’appareil `accessPoint` de l’Integration API
  sont marqués *unverified* dans le code, l’endroit où un client filaire est placé sur son commutateur et son port repose donc sur
  des champs qu’aucun matériel n’a encore confirmés. Dans les propres tests de DENIS (une console simulée) : des clients filaires et sans fil, 800 clients sur quatre
  pages, une liste plus longue que la borne, l’itinérance entre deux points d’accès, une console arrêtée, des réponses malformées, et
  le fait que rien d’autre qu’une lecture n’est jamais envoyé.

### Où il est branché (4.4)

Avec la lecture des clients activée, DENIS lit aussi à quoi chaque point d’accès et commutateur est suspendu, la carte ne laisse donc plus un point
d’accès flottant : il est dessiné sous sa passerelle ou son commutateur, avec le port sur ce commutateur quand la console le dit, ou marqué
*Maillage Wi-Fi* quand il est suspendu à un autre point d’accès par les ondes. La page d’appareil d’un client Wi-Fi le dit en mots : *Wi-Fi
'Unifi' on Nano HD, signal -54 dBm*, et dessous *Nano HD is connected to Ubiquiti Cloud Gateway Ultra*. Un appareil que la console
place ainsi n’a pas de bouton « Le placer à la main… » : personne n’a de raison de le placer à la main.

* **Compte local :** `stat/device` donne à chaque point d’accès ou commutateur un `uplink` (le MAC `uplink_mac` du parent, le
  support `type`, le port `uplink_remote_port` du parent), ou un `last_uplink` quand il est hors ligne. La forme n’est
  **pas vérifiée** sur du matériel au-delà des champs vus en laboratoire ; le `uplink` propre à la passerelle est son côté internet et est
  ignoré.
* **Clé d’API seule :** le `uplinkDeviceId` (ou `uplink.deviceId`) de l’Integration API est utilisé quand la liste d’appareils le porte ;
  sinon, rien n’est dessiné.
* **Jamais deviné :** quand la console ne nomme pas de parent, ou en nomme un que DENIS ne connaît pas, l’appareil reste où il
  était (sous le boîtier du connecteur ou la passerelle). Une boucle de parents est coupée. Un commutateur que DENIS lit en SNMP garde sa propre place.
* **Port manquant :** quand la console nomme le parent mais pas le port (`uplink_remote_port` absent), et que le parent est un
  commutateur que DENIS lit en SNMP, la [jonction des ports](../switches.md#jonction-des-ports--le-port-dun-point-daccès-ou-dun-commutateur-quun-contrôleur-na-pas-nommé)
  le complète à partir de ce commutateur, uniquement quand exactement un port convient.
* La ligne sur la carte dit *signalé par le contrôleur* : c’est la parole de la console, pas un câble que DENIS a vu, et rien ne
  décide ni n’assouplit une réponse à cause d’elle. `GET /api/topology/controller-clients` le porte sous `infra[].uplink`.

## Modifications de configuration (4.6.0, Expérimental)

Désactivé tant que vous ne cochez pas *Me prévenir quand la configuration envoyée à un appareil change (Expérimental)* pour ce connecteur. Toutes les
15 minutes, DENIS lit la liste des appareils du site (`GET {prefix}/api/s/<site>/stat/device`) avec le compte local du
connecteur (GET uniquement, rien n’est écrit) et n’en retient que l’identifiant et la version de configuration (`cfgversion`) de chaque appareil. Il dit
**que la configuration que le contrôleur a poussée vers un appareil a changé**, et pour combien d’appareils, jamais lequel. C’est
une surveillance **partielle**, et un changement **peut aussi suivre une mise à jour du contrôleur ou d’un appareil**. Un appareil ajouté ou
retiré n’est pas signalé comme une modification de configuration. DENIS ne lit jamais les réglages du site ni les réseaux Wi-Fi (ils contiennent
des secrets). Il a besoin du compte local : avec la clé d’API seule, il montre « not offered ». Mesuré sur un Cloud Gateway Ultra
avec un nanoHD (vérifié ; la version de l’application Network n’a pas été relevée) ; détails, limites et ce qui reste ouvert :
[Modifications de configuration](../config-changes.md#unifi--la-configuration-poussée-vers-un-appareil).

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Profil de port de quarantaine (nom ou identifiant, facultatif)** : le profil de port de commutateur que vous avez créé dans le contrôleur pour la quarantaine : son réseau natif est votre VLAN de quarantaine et il ne porte aucun réseau étiqueté. DENIS y met un port puis remet l’ancien profil, et rien d’autre : ce que le VLAN autorise est décidé par vos propres règles. DENIS ne crée ni ne modifie jamais un profil de port ou un réseau. Laissez vide pour désactiver la quarantaine de port pour ce contrôleur.
- **Ne jamais bloquer ces adresses MAC** : des adresses que DENIS ne bloque jamais et dont il n’éloigne jamais un port de commutateur. Listez ici DENIS lui-même, votre passerelle et le contrôleur, ainsi que tout autre appareil que DENIS ne doit jamais couper : un port de commutateur avec l’un d’eux derrière lui est refusé.
- **Autoriser DENIS à créer des politiques de pare-feu sur cette console** : désactivé par défaut. Une fois activé, et quand DENIS se connecte avec une clé d’API, DENIS peut ajouter ses propres politiques de pare-feu (blocage uniquement, nommées denis-... et marquées DENIS managed), les placer en premier dans l’ordre de leur paire de zones, et les supprimer quand l’action se termine. Il ne crée jamais de politique d’autorisation et ne modifie jamais une politique, une zone ou un réseau qu’il n’a pas créés. Un mauvais blocage peut couper du trafic.
- **Me prévenir quand la configuration envoyée à un appareil change (Expérimental)** (4.6.0) : désactivé par défaut. Lecture seule : toutes les 15 minutes, DENIS lit la version de configuration que le contrôleur donne à chaque appareil du site, avec le compte local (pas la clé d’API), et dit quand la configuration poussée vers un appareil a changé. Il ne garde que de courtes empreintes et le nombre d’appareils, jamais de noms, d’adresses ni de réglages. La version bouge aussi après une mise à jour du contrôleur ou d’un appareil. Voir [Modifications de configuration](../config-changes.md#unifi--la-configuration-poussée-vers-un-appareil).

<!-- source-sha256: 59471a769470ff2859dee9384a5ed5c8c005ffea62a50886c01308405c010309 -->
