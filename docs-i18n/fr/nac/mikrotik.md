# Application des mesures : MikroTik RouterOS

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/mikrotik.md) fait foi.*

État : **Vérifié sur MikroTik E50UG, RouterOS 7.21.4 : blocage d’un appareil (liste d’adresses), blocage d’un flux, quarantaine par adresse, Terminer les sessions (exige le suivi TCP « loose » désactivé et des règles drop-invalid, voir les notes de configuration) et leur levée ; sur la nouvelle pile `wifi` avec un point d’accès sous un gestionnaire CAPsMAN (4.5) : blocage d’un client Wi-Fi par MAC, sa levée, et déconnexion d’un client Wi-Fi ; non testé : la désactivation d’un port.** Testé sur un vrai MikroTik E50UG (famille hEX, RouterOS 7.21.4) avec un portable derrière lui : blocage d’un flux (règle créée, trafic arrêté, les compteurs du routeur confirment les paquets abandonnés, l’expiration a retiré la règle) ; blocage d’un appareil (les pings se sont arrêtés en moins de 3 s, DENIS a relu l’entrée et l’a confirmée, levée manuelle en moins de 3 s, et l’expiration automatique l’a levé aussi ; la correction de la relecture de la 4.2 fonctionne) ; quarantaine par adresse (en vigueur en moins de 3 s, levée en moins de 3 s, prolongation de la durée, une quarantaine répétée refusée comme un conflit, expiration) ; Terminer les sessions (une session SSH établie a été coupée, mais seulement avec le suivi TCP « loose » désactivé et une règle drop-invalid dans les chaînes input et forward ; le plan avertit quand elles manquent) ; et le refus des blocages de flux tant que *Autoriser DENIS à créer des règles de refus* est désactivé. Non testés : la désactivation d’un port, le retrait des connexions d’une adresse IPv6, des réponses perdues, un redémarrage, une modification concurrente par un autre administrateur, un maintien de 24 heures, des cycles répétés, d’autres versions ou modèles de RouterOS. Les actions vérifiées ne portent aucune mention *Expérimental* et n’exigent aucun des deux réglages de laboratoire ; la désactivation d’un port reste *Expérimentale* et exige les interrupteurs de laboratoire ci-dessous.

Usage en laboratoire : *Bloquer l’appareil*, *Bloquer une connexion*, la quarantaine par adresse et *Terminer les sessions* sont validés sur du matériel réel et n’exigent aucun réglage de laboratoire. La désactivation d’un port n’est autorisée que tant qu’un administrateur a activé à la fois *Autoriser les connecteurs expérimentaux (usage en laboratoire)* et *Autoriser les actions expérimentales (usage en laboratoire)* sous *Réglages → Politique de réponse*. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours. La lecture des clients et points d’accès Wi-Fi est *Expérimentale*. *Bloquer un client Wi-Fi par MAC* et *Déconnecter un client Wi-Fi* sont vérifiés sur la nouvelle pile `wifi` (un point d’accès sous un gestionnaire CAPsMAN) et n’exigent aucun réglage de laboratoire ; un client sur l’ancienne pile (non prise en charge) est refusé sauf si les deux réglages de laboratoire sont activés (voir *Wi-Fi* ci-dessous).

En plus des refus propres au connecteur, tout blocage passant par lui est refusé pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les serveurs DNS et d’annuaire, pour tout ce qui figure dans les *réseaux protégés* du connecteur, et pour une adresse figurant dans une alerte `arp_conflict` ouverte sauf si l’administrateur coche une case pour l’accepter, avant que quoi que ce soit soit envoyé. Le déblocage n’est jamais refusé pour aucune de ces raisons.

## Configuration rapide (environ 10 minutes)

Testé sur un MikroTik E50UG avec RouterOS 7.21.4 (blocage d’un appareil, blocage d’un flux, quarantaine par adresse, Terminer les sessions, levée, expiration et
prolongation). Les autres versions de RouterOS 7 partagent la même API REST et devraient fonctionner ; elles n’ont pas été essayées.
RouterOS 6 n’a pas d’API REST et n’est pas pris en charge.

**Ce qui doit être sur le chemin du trafic.** Les appareils que vous voulez arrêter doivent **être routés par ce MikroTik** : le blocage agit dans la
chaîne `forward` du pare-feu, le trafic qui reste à l’intérieur d’un même pont ou commutateur (deux appareils du même sous-réseau sur des ports
du pont) ne l’atteint donc jamais, pas plus que le trafic que la puce de commutation achemine matériellement. DENIS atteint l’adresse HTTPS
du routeur (`www-ssl`) depuis le serveur DENIS.

**Avant de commencer :** soyez connecté au routeur par WinBox (aussi via l’adresse MAC) ou SSH, de préférence en *Safe Mode* (Ctrl-X) pour
qu’une erreur s’annule d’elle-même ; connaissez l’adresse IP du serveur DENIS ; faites d’abord une sauvegarde
(`/system backup save name=pre-denis` et `/export file=pre-denis`).

1. **HTTPS et l’utilisateur d’API.** Dans le terminal RouterOS (remplacez `<router address>` et `<DENIS address>`). **Le certificat
   n’est pas facultatif** : RouterOS n’a par défaut aucun certificat sur `www-ssl`, et sans lui le routeur accepte la connexion TCP
   mais la négociation TLS échoue, DENIS ne peut donc pas se connecter. La restriction `address=` garde le service et l’utilisateur
   accessibles depuis DENIS uniquement. (Si DENIS atteint le routeur par une autre interface, la chaîne `input` du pare-feu du routeur
   doit aussi autoriser TCP 443 depuis le serveur DENIS.)
   ```
   /certificate add name=denis-rest common-name=<router address> subject-alt-name=IP:<router address> days-valid=3650 key-usage=key-cert-sign,crl-sign,digital-signature,key-encipherment,tls-server
   /certificate sign denis-rest
   /ip service set www-ssl certificate=denis-rest disabled=no address=<DENIS address>/32
   /user group add name=denis-api policy=read,write,rest-api
   /user add name=denis group=denis-api password=<a long random password> address=<DENIS address>/32
   ```
2. **Règle de quarantaine (seulement si vous voulez *Quarantaine* ; à faire une fois, à la main).** La règle doit se trouver dans `forward` **avant la
   règle fasttrack**, sinon les connexions déjà ouvertes ne sont pas coupées :
   ```
   /ip firewall filter add chain=forward action=drop src-address-list=denis-quarantine place-before=[find where action=fasttrack-connection] comment="DENIS quarantine"
   ```
   *Bloquer l’appareil* n’a besoin d’aucune règle de votre part (DENIS crée ses deux règles drop en haut de la table de filtrage).
3. **Dans DENIS :** *Réseau → Équipements → + Ajouter un connecteur…* → *MikroTik RouterOS (liste d’adresses)* : **URL de base (service www-ssl)**
   `https://<router address>`, **Utilisateur de l’API REST** `denis` et son **Mot de passe**, **Nom de la liste d’adresses de blocage** `denis-blocked`,
   **Nom de la liste d’adresses de quarantaine (facultatif)** `denis-quarantine` (seulement si vous avez créé la règle à l’étape 2), et sous **Ne jamais bloquer
   ces adresses IP** les adresses propres du routeur, la passerelle et DENIS. Pour le certificat, collez-le dans **Certificat
   épinglé du routeur** (export : `/certificate export-certificate denis-rest type=pem`, puis ouvrez le fichier
   `cert_export_denis-rest.crt` sous *Files* en tant que texte) ou, dans un laboratoire, décochez **Vérifier le certificat TLS**. Appuyez sur **Tester la
   connexion** : elle lit l’identité, la version et les adresses propres du routeur, et n’écrit rien.
   Ensuite, sous *Réglages → Politique de réponse*, cochez *Autoriser les administrateurs à bloquer des appareils depuis DENIS*. Le blocage d’un appareil,
   le blocage d’un flux, la quarantaine par adresse et Terminer les sessions sont validés et n’exigent aucun réglage de laboratoire ; la désactivation d’un port exige
   les deux interrupteurs de laboratoire (*Autoriser les connecteurs expérimentaux (usage en laboratoire)* et *Autoriser les actions
   expérimentales (usage en laboratoire)*). Pour que Terminer les sessions coupe des sessions TCP en cours, configurez le routeur comme dans *Terminer les sessions : ce que le
   routeur doit avoir* ci-dessous (suivi TCP « loose » désactivé, règles drop-invalid dans input et forward).
4. **Essayez sur un appareil sans risque :** *Réagir → Bloquer l’appareil* pendant 5 minutes sur un client de test derrière le MikroTik. Le client doit
   perdre sa connexion et la retrouver à la fin (ou à la **levée**). **Bloquer un flux** (un seul flux) exige que *Autoriser DENIS à créer des règles de
   refus sur ce pare-feu* soit coché (votre mot de passe est redemandé) ; le plan montre le protocole et le port, et « any » quand aucun
   n’a été donné. Dans WinBox, *IP → Firewall → Filter Rules* montre les règles de DENIS avec leurs compteurs de paquets, et *Address Lists*
   montre l’entrée.

Si quelque chose échoue : HTTP 403 signifie que le groupe n’a pas `rest-api` ou que l’*address* de l’utilisateur n’inclut pas le serveur DENIS ;
la connexion échoue à l’étape TLS quand `www-ssl` n’a aucun certificat attribué ou que le certificat
ne nomme pas l’adresse de l’URL de base ; « accepté mais toujours joignable » signifie que le trafic ne passe pas par la chaîne forward,
ou que la règle de quarantaine n’est pas avant `fasttrack`.

### Ce qui se passe sur le routeur, dans l’ordre

* **Blocage d’un appareil :** DENIS s’assure que ses deux règles drop existent (`chain=forward`, une pour `src-address-list`, une pour
  `dst-address-list`, placées avant la première règle, donc avant fasttrack), ajoute l’appareil à `denis-blocked`, retire les
  connexions ouvertes de l’appareil, et relit la liste et les règles. **La levée** (ou la fin du temps) retire l’entrée de la
  liste. Les deux règles drop restent (elles ne correspondent à rien tant que la liste est vide).
* **Quarantaine par adresse :** le même genre d’entrée dans `denis-quarantine` ; l’abandon est **votre** règle (étape 2), qui doit
  se trouver avant la règle fasttrack, sinon les connexions déjà ouvertes ne sont pas coupées. DENIS ne crée aucune règle pour cela.
* **Blocage d’un flux :** une règle drop pour exactement une source, une destination, un protocole et un port en haut de la table de filtrage, relue
  pour vérifier sa position, retirée à la fin.
* **Prolonger** ajoute par défaut le temps que vous choisissez à ce qui reste (une action à 4 minutes de la fin, prolongée de 15, se termine
  dans 19) ; l’autre choix, *à partir de maintenant*, place la nouvelle fin à cette durée après le moment où vous confirmez. La boîte de dialogue montre la nouvelle fin
  comme une heure avant que vous donniez votre mot de passe. La tâche d’expiration lève environ 30 secondes après la fin. (Sur la version
  testée, antérieure à la 4.2, Prolonger comptait toujours à partir de maintenant.)
* **Une action répétée** sur la même adresse est refusée comme un conflit (pas d’entrée en double).
* **Persistance :** RouterOS applique aussitôt à sa configuration les modifications faites par REST. DENIS retire à la fin ce qu’il a créé ; les
  commandes sous *Tout retirer à la main* ci-dessous le font manuellement.

### Problèmes connus dans la version testée, et ce que la 4.2 change

Ceci a été observé sur le E50UG avec une version antérieure à la 4.2. La 4.2 modifie le code pour chacun d’eux ; la correction de la relecture du blocage d’un appareil a été confirmée sur le routeur lui-même (2026-10-21), les autres sont testées contre des réponses construites à partir de la documentation de RouterOS.

* **Relecture du blocage d’un appareil.** Sur le E50UG, le blocage d’un appareil était appliqué (trafic arrêté, paquets comptés, l’expiration a rétabli
  le client) mais DENIS signalait la relecture de l’entrée comme échouée : la relecture comptait les règles par défaut de la chaîne input
  placées au-dessus des règles drop de DENIS. La 4.2 ne compte que les règles de la chaîne forward qui peuvent laisser passer le trafic. La correction a été confirmée sur le E50UG (RouterOS 7.21.4) : DENIS a relu l’entrée et a signalé le blocage comme confirmé. Si vous voyez encore une relecture
  échouée, vérifiez le routeur (*Address Lists* et les compteurs de paquets des règles) et les étapes de l’action avant de la
  répéter.
* **Quarantaine par adresse matérielle** depuis la fenêtre Réagir : elle était refusée quand une ancienne adresse de l’appareil se trouve dans un réseau
  listé sous *Ne jamais bloquer les adresses de ces réseaux*. En 4.2, une adresse que l’appareil a quittée il y a plus d’un jour, avec une
  adresse récente en dehors de ces réseaux depuis, est un avertissement que vous cochez (le plan nomme l’ancienne adresse) ; une adresse récente fait encore
  refuser.
* Un flux saisi sans protocole ni port est bloqué pour **tous** les protocoles et ports entre les deux adresses. En 4.2,
  le plan le dit (« Couvre le trafic de tout protocole et vers tout port ... »).

## Ce que DENIS peut faire sur un MikroTik

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (liste d’adresses) | Une entrée dans la liste d’adresses que vous nommez (par défaut `denis-blocked`), son commentaire commençant par `denis-<tag>-<id>` ; les deux règles drop de DENIS (`chain=forward`, `src-address-list` et `dst-address-list`) si elles n’existent pas encore, en haut de la chaîne forward ; retire les connexions ouvertes de l’appareil. | Il ne modifie, ne déplace, n’active ni ne supprime jamais aucune autre règle. Les deux règles drop restent après une levée (elles ne correspondent à rien tant que la liste est vide). |
| **Quarantaine** (liste de quarantaine) | Le même genre d’entrée dans une seconde liste d’adresses que vous avez créée pour la quarantaine. Retire les connexions ouvertes de l’appareil. | Il ne crée **aucune règle** et jamais de règle d’autorisation. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles de pare-feu qui utilisent cette liste (DHCP, DNS, NTP, un serveur de remédiation). DENIS ne les vérifie pas. |
| **Bloquer un flux** (règle drop) | Une règle de filtrage `chain=forward action=drop` pour exactement un hôte source, un hôte destination, un protocole et un port, placée en haut de la table de filtrage (au-dessus de toute règle fast-track), son commentaire `denis-<tag>-<id> DENIS managed; owner <tag>; ...` ; les connexions ouvertes du flux sont retirées. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur ce pare-feu*. Abandon uniquement : aucun chemin du code ne construit de règle accept, fast-track ou autre. Jamais un réseau, une liste ni un nom. Jamais la chaîne `input` ou `output`, la gestion propre du routeur ne peut donc pas être coupée. |
| **Désactiver le port** (Ethernet) | `PATCH interface/ethernet/<id>` avec `disabled=true` pour un port Ethernet, après la confirmation tapée de son nom ; levé avec `disabled=false`. | Jamais une liaison montante, un trunk, un membre d’agrégation de liens, un port routé, le port par lequel DENIS est atteint, le port de la passerelle, ni un lien vers un autre équipement réseau (voir ci-dessous). Quand DENIS ne peut pas le dire, il refuse. Jamais un port avec un [appareil « Ne pas toucher »](../enforcement.md#appareils--ne-pas-toucher-) derrière lui : DENIS lit les appareils dans la table des hôtes du bridge (`interface/bridge/host`). |
| **Terminer les sessions** (retrait de connexions) | Retire les entrées de la table de connexions d’une adresse, pendant au plus une minute. Quand il en reste, l’action est « Non confirmée » et dit combien. | Cela ne peut pas être annulé. L’appareil peut aussitôt ouvrir de nouvelles connexions. Jamais les adresses propres du routeur. |
| **Bloquer un client Wi-Fi par MAC** (`block_client_mac`) | Une entrée dans la liste d’accès Wi-Fi du routeur qui refuse l’adresse MAC du client, en premier dans la liste, son commentaire commençant par `denis-<tag>-<id>` ; puis la ligne du client est retirée de la table d’enregistrement pour qu’il soit déconnecté. | Il ne modifie jamais une autre entrée. Clients Wi-Fi uniquement ; un appareil filaire, un point d’accès CAPsMAN, un voisin et le routeur lui-même sont refusés. Voir *Wi-Fi* ci-dessous. |
| **Déconnecter un client Wi-Fi** (`disconnect_client`) | Retire la ligne du client de la table d’enregistrement Wi-Fi. | Ne bloque rien : le client peut se reconnecter aussitôt. |
| Déplacer vers le VLAN de quarantaine | Pas construit dans cette version. | |

Chaque objet que DENIS crée sur la nouvelle voie porte `denis-<tag>-<id> DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` dans son commentaire (RouterOS n’a pas de champ de nom sur une règle ou une entrée de liste, le commentaire est donc le nom). Le texte que vous avez tapé comme motif n’est jamais envoyé au routeur. DENIS ne supprime que les objets dont le commentaire commence par son propre nom et son étiquette de propriétaire. Un objet au nom de style DENIS qui ne porte pas la marque n’est jamais touché, et l’action est refusée.

### Les cinq actions de la fenêtre Réagir, en mots simples

La fenêtre nomme une action par ce qu’elle fait à l’appareil, puis par la façon dont le connecteur la fait. Sous *Bloquer l’appareil*, un MikroTik propose *Ajouter à la liste d’adresses de blocage* (filaire ou tout appareil derrière le routeur) ou *Bloquer le client Wi-Fi par adresse MAC* (un client Wi-Fi) ; sous *Mettre fin à ses sessions*, il propose *Supprimer les connexions ouvertes de l’appareil* ou *Déconnecter le client Wi-Fi*. La quarantaine n’a qu’une façon. Les commandes ci-dessous sont des commandes du terminal RouterOS pour regarder le résultat sur le routeur ; elles ne font que lire.

| Dans la fenêtre | Ce que cela signifie | Ce que DENIS fait sur le routeur | Comment le voir | Ce qu’il ne fait pas |
|---|---|---|---|---|
| **Bloquer l’appareil : Ajouter à la liste d’adresses de blocage** | L’appareil ne peut plus rien envoyer ni recevoir **à travers ce routeur**, jusqu’à la levée ou la fin du temps. | Ajoute l’adresse de l’appareil à la liste d’adresses `denis-blocked` (commentaire `denis-<tag>-<id> DENIS managed; ...`), s’assure que ses deux règles drop existent (source dans la liste, destination dans la liste, en haut de la chaîne `forward`, avant fast-track), et retire les connexions ouvertes de l’appareil. Vérifié sur du matériel réel. | `/ip firewall address-list print where list=denis-blocked` et `/ip firewall filter print where comment~"DENIS managed"` | Une seule adresse (le plan liste ce qui n’est pas couvert : une autre adresse, IPv6, un autre réseau). Le trafic qui ne passe pas par la chaîne forward du routeur (deux appareils sur un même commutateur ou pont, trafic déchargé sur le matériel) n’est pas arrêté. Les deux règles drop restent après la levée. |
| **Bloquer l’appareil : Bloquer le client Wi-Fi par adresse MAC** | Le client Wi-Fi ne peut plus rejoindre le réseau Wi-Fi, quelle que soit l’adresse qu’il utilise, et est déconnecté maintenant. | Ajoute une entrée à la liste d’accès Wi-Fi du routeur (`reject`, en premier dans la liste, marquée `denis-<tag>-<id>`), puis retire le client de la table d’enregistrement. Vérifié sur la nouvelle pile `wifi` avec un point d’accès sous un gestionnaire CAPsMAN. | `/interface/wifi/access-list print where comment~"denis-"` et `/interface/wifi/registration-table print` | Les appareils filaires et les interfaces propres du routeur sont refusés. Un téléphone avec un MAC privé (aléatoire) peut se reconnecter sous une autre adresse (le plan avertit). L’ancien `wireless` et l’ancien CAPsMAN ne sont pas pris en charge. |
| **Mettre fin à ses sessions : Supprimer les connexions ouvertes de l’appareil** | Chaque connexion que le routeur suit pour l’adresse est coupée maintenant. L’appareil n’est pas bloqué et peut aussitôt en ouvrir de nouvelles. | Retire les entrées de l’adresse de la table de connexions (source, destination et le côté réponse). Vérifié sur du matériel réel, avec le suivi TCP « loose » désactivé et une règle drop-invalid (le plan avertit quand elles manquent). | `/ip firewall connection print where src-address=<address>` avant et après | Cela ne peut pas être annulé et ne bloque rien. Un flux TCP en cours n’est réellement coupé que quand le routeur abandonne les paquets invalides (voir *Terminer les sessions : ce que le routeur doit avoir*). |
| **Mettre fin à ses sessions : Déconnecter le client Wi-Fi** | Le client Wi-Fi est expulsé du point d’accès maintenant. | Retire la ligne du client de la table d’enregistrement Wi-Fi. Vérifié sur la nouvelle pile `wifi` avec CAPsMAN. | `/interface/wifi/registration-table print` | Ne bloque rien : beaucoup d’appareils se reconnectent aussitôt, ce qui est normal et n’est pas un échec. |
| **Mettre l’appareil en quarantaine** | L’appareil est mis dans la liste d’adresses de quarantaine. Ce que cela signifie est **votre** règle de pare-feu : d’ordinaire tout sauf DHCP, DNS, NTP et un serveur de remédiation est abandonné. | Ajoute l’adresse à la liste d’adresses que vous avez nommée pour la quarantaine (par défaut `denis-quarantine`) et retire ses connexions ouvertes. Il ne crée **aucune règle**. Vérifié sur du matériel réel avec une règle drop faite à la main avant fast-track. | `/ip firewall address-list print where list=denis-quarantine` et `/ip firewall filter print where src-address-list=denis-quarantine` | Sans votre règle, l’entrée de liste ne fait rien. La règle doit se trouver avant la règle fast-track, sinon les connexions déjà ouvertes ne sont pas coupées. DENIS ne vérifie pas vos règles. |

Chaque action se termine par une relecture du routeur. *Lever*, la fin du temps et la tâche d’expiration retirent uniquement les objets dont le commentaire porte la marque propre de DENIS pour cette action, et ne touchent jamais une autre entrée, même au nom semblable à DENIS. Un blocage que vous avez retiré sur le routeur à la main est signalé par la relecture complète suivante comme *Modifié en dehors de DENIS* (après un redémarrage cette lecture a lieu deux minutes plus tard, puis toutes les heures).

## Bloquer un domaine (4.5, Expérimental)

Étiquettes de preuve pour cette section : **documenté** (dans les pages publiées du fournisseur), **meilleure estimation** (d’après le produit ou le code d’autrui, non vérifié dans une page publiée), **vérifié** (essayé sur du matériel réel, avec la date). **Rien dans cette section n’est vérifié** ; elle a été construite et essayée contre l’appareil simulé de DENIS uniquement, l’action est donc Expérimentale et exige les deux interrupteurs de laboratoire.

**Ce que DENIS écrit** (méthode `dns_static`) : une entrée DNS statique (`ip/dns/static`) pour le nom avec `type=FWD`, `forward-to` = le premier serveur DNS que le routeur utilise, `match-subdomain=yes` pour *et en dessous*, `address-list` = **la liste de noms propre à DENIS** `<block list>-names` (jamais la liste de blocage d’hôtes, dont les deux règles abandonnent les deux sens), son commentaire `denis-<tag>-<id> DENIS managed; owner <tag>; ...`. Le premier blocage de nom crée aussi la chaîne de DENIS du même nom : un saut en haut de la chaîne forward pour le trafic **vers** une adresse de la liste de noms (`dst-address-list`), puis dans la chaîne une règle `return` par adresse qui n’est jamais abandonnée (plages IPv4 privées, partagées, de boucle locale, de liaison locale, de multidiffusion et réservées, les *adresses protégées* et les *réseaux protégés* du connecteur, les serveurs DNS propres du routeur et les résolveurs publics bien connus), puis une règle `drop`. Un `return` revient à la chaîne forward sous le saut, vos propres règles et les autres règles de DENIS s’appliquent donc encore à ce trafic. La levée supprime l’entrée, et la levée du dernier blocage de nom retire le saut et la chaîne. Il faut *Autoriser DENIS à créer des règles de refus*. Une entrée statique pour le même nom que DENIS n’a pas faite, ou une règle dans la chaîne de DENIS que DENIS n’a pas faite, n’est jamais touchée et l’action est refusée.

**Les adresses vers lesquelles le nom se résout.** Parce que le routeur transforme le nom en adresses, le plan résout le nom maintenant et refuse le blocage quand une réponse est une adresse que DENIS ne bloque jamais (privée, interne ou spéciale, une adresse protégée, l’adresse de DENIS, de la session de l’administrateur ou du routeur, ou un résolveur DNS), en listant les adresses. Le plan dit aussi que les adresses peuvent changer après l’application du blocage : les règles return ci-dessus sont ce qui empêche qu’une réponse ultérieure de ce genre soit abandonnée. Depuis la 4.6.2, un nom que DENIS ne peut pas résoudre au moment du plan ou de l’application est refusé, et la vérification horaire résout de nouveau les noms des blocages de nom actifs et annonce celui dont le nom se résout désormais vers une telle adresse (une fois pour chaque ensemble d’adresses) ; le blocage reste en vigueur jusqu’à ce qu’une personne le lève, quel qu’en soit l’auteur, et les règles `return` empêchent entre-temps qu’une telle adresse soit abandonnée. La relecture horaire juge un blocage de nom d’après ce que DENIS possède : l’entrée DNS statique marquée disparue signifie que le blocage a disparu ; l’entrée désactivée, alimentant une autre liste ou avec un réglage de sous-domaine modifié est signalée comme un écart (le blocage reste en vigueur, un avis dit ce qui diffère, et la levée retire quand même l’entrée). Quand l’ensemble à conserver d’aujourd’hui a grandi (une adresse ou un réseau protégé ajouté, les serveurs DNS du routeur modifiés, par exemple un nouveau résolveur du fournisseur, ou un résolveur ajouté à la liste de DENIS), une relecture signale le blocage comme modifié et n’écrit pas (4.6.0 : une vérification ne fait que lire). Avec *Autoriser DENIS à créer des règles de refus* activé, la vérification horaire de DENIS ajoute alors les règles `return` manquantes à la chaîne de DENIS en une étape à part (enregistrée comme `reapply`, auditée sous `nac.reapplied` ; une règle `return` ne fait que laisser passer davantage, aucune personne n’est donc nécessaire), seulement tant que l’application des mesures est activée, que ce nœud est le leader et qu’aucune mise à jour de DENIS n’attend confirmation, puis relit le blocage. *Vérifier maintenant* et *Résolu à la main* ne font que lire. Une chaîne que quelqu’un a modifiée (une règle que DENIS n’a pas faite, une règle désactivée, un saut ou une règle drop manquants) est signalée comme un écart : l’action reste en vigueur, un avis dit ce qui diffère, DENIS ne la modifie pas, et la levée retire quand même l’entrée.

**Ce que cela fait :** tout appareil derrière ce routeur qui utilise le routeur comme serveur DNS.

**Ce que cela ne fait pas :** cela ne fonctionne que pour les noms que le routeur résout lui-même (*IP, DNS, allow remote requests* activé, et des appareils pointés vers le routeur). Un appareil avec un autre résolveur, un DNS chiffré ou une connexion directe par adresse n’est pas arrêté (le routeur ne peut pas connaître le nom). Les adresses déjà apprises restent dans la liste jusqu’à la fin de leur durée de vie DNS, **aussi après la levée**. IPv4 uniquement. **Meilleure estimation, non vérifié dans une page publiée ni sur un routeur :** que `address-list` fonctionne sur une entrée statique `FWD` sur la version de RouterOS utilisée, et que `match-subdomain` s’y applique.

**Ce que nous avons essayé :** le faux routeur des tests de DENIS (entrée et chaîne créées et relues, un second nom partageant la chaîne, levée et retrait de la chaîne avec le dernier nom, retrait des orphelins, une entrée ou règle de chaîne étrangère refusée, l’absence de serveur DNS refusée, un nom se résolvant vers une adresse privée, protégée ou de résolveur refusé). Rien sur un vrai RouterOS. **Documenté, non vérifié :** qu’une règle `return` dans une chaîne atteinte par saut reprend la chaîne forward sous le saut (les actions `jump` et `return` du filtrage de pare-feu de RouterOS) ; non essayé sur un routeur.

## Comment fonctionne un blocage d’hôte (l’ancienne méthode, toujours la même)

Un blocage d’une adresse IPv4 ou IPv6, par l’**API REST 7.1+** de RouterOS du routeur (`https://<router>/rest/...`) :

1. **S’assure que les deux règles drop de DENIS existent**, par famille d’adresses, et les crée quand ce n’est pas le cas : `chain=forward action=drop src-address-list=<list>` et `chain=forward action=drop dst-address-list=<list>`, chacune avec le commentaire `DENIS managed (...)`, placées **avant la première règle existante** (le haut de la chaîne forward).
2. **Ajoute l’adresse** à la liste. Pour les anciens boutons le commentaire est `DENIS <ledger id> <timestamp>`, pour les nouvelles actions `denis-<tag>-<id> DENIS managed; ...`.
3. **Retire les connexions de la cible** de la table de suivi des connexions (`/ip/firewall/connection`, ou `/ipv6/firewall/connection`) : une connexion suivie ou fast-trackée n’est pas regardée de nouveau par une nouvelle règle. Il retire d’abord celles qui sont fast-trackées, relit la table et continue jusqu’à ce qu’il n’en reste aucune, pendant au plus une minute. Quand il en reste, que la table ne peut pas être lue ou que le routeur refuse le retrait, le blocage reste en vigueur et peut être levé, mais il est « Non confirmé » et dit pourquoi. La quarantaine et le blocage de flux font de même avec leurs connexions.
4. **Relit** l’entrée de liste et les deux règles. Ce n’est qu’alors que le blocage est « Bloqué » ; sinon il est «
   Non confirmé ». La relecture vérifie aussi que rien au-dessus des deux règles de DENIS ne peut laisser passer le
   trafic de l’adresse : une règle `accept`, `fasttrack-connection`, `jump` ou `return` de la chaîne **forward**. Les
   règles des chaînes `input` et `output` ne comptent pas (elles ne voient jamais le trafic qui traverse le routeur),
   ni les règles désactivées, la règle de compteur dynamique propre à RouterOS, ni les règles qui abandonnent ou ne
   font que journaliser. Les règles par défaut `accept in ipsec policy` et `accept out ipsec policy` ne comptent que
   quand le routeur a une politique IPsec en vigueur. Quand une telle règle est au-dessus des règles de DENIS, le
   blocage reste « Non confirmé » et les étapes de l’action nomment la règle. La vérification horaire d’un blocage et
   d’un blocage de flux demande aussi au routeur ses connexions fast-trackées. Tant qu’une connexion que le blocage
   devrait arrêter est encore ouverte, l’action le dit et reste active. (Meilleure estimation, pas vérifiée sur un
   routeur : que l’API REST filtre les connexions par `fasttrack`.) Une quarantaine n’est pas vérifiée ainsi, car vos
   propres règles peuvent autoriser une telle connexion.

Un déblocage retire de la liste les entrées de DENIS pour cette adresse et relit la liste. Si la règle drop de DENIS a été désactivée sur le routeur, le blocage est refusé avec une phrase qui le dit, plutôt que de modifier la règle en silence.

### Ce que couvre un blocage d’hôte, et ce qu’il ne couvre pas

Les deux règles drop se trouvent dans la chaîne `forward`, le blocage arrête donc tout ce qui **passe par le routeur** depuis ou vers l’adresse : internet et les autres réseaux que le routeur route (documenté : le but de la chaîne ; internet a été vérifié, d’autres réseaux n’ont pas été essayés). Il n’arrête pas :

* **Le trafic qui ne passe pas par le routeur.** Un appareil sur le même commutateur ou point d’accès, dans le même réseau, parle directement à ses voisins, un blocage par le routeur ne l’isole donc pas d’eux. Pour couper un appareil de ses voisins, mettez son port de commutateur en quarantaine (un appareil filaire) ou utilisez un VLAN de quarantaine, ou bloquez-le sur son point d’accès (un client Wi-Fi : un point d’accès qui a son propre connecteur, ou le gestionnaire CAPsMAN).
* **Le trafic vers le routeur lui-même** (DHCP, DNS demandé au routeur, ping de son adresse). Ces paquets appartiennent à la chaîne `input`, que les règles de DENIS ne touchent jamais : l’appareil garde son adresse et peut encore demander des noms au routeur, mais ne peut pas atteindre ce que les réponses désignent.
* **L’association Wi-Fi.** Un point d’accès derrière le routeur ne sait rien du blocage ; l’appareil reste connecté au Wi-Fi.

Essayé le 6 novembre 2026 sur le E50UG du propriétaire (RouterOS 7.21.4) avec un client connecté par un point d’accès MikroTik autonome (un cAP lite) : son trafic s’est arrêté en environ deux à trois secondes, les compteurs de la règle `drop from list` ont augmenté, et la levée a rétabli le trafic en environ deux à trois secondes et a laissé la liste vide.

## La règle de flux et son emplacement

Un blocage de flux écrit une règle (deux quand les deux sens sont bloqués : la seconde est `denis-<tag>-<id>-r`) avec `chain=forward action=drop src-address=<src> dst-address=<dst>`, plus `protocol` et `dst-port` quand le flux les a. DENIS demande à RouterOS de la placer avant la première règle de la table de filtrage (`place-before`), relit la table et vérifie qu’aucune règle avant elle ne peut laisser passer le flux (la même vérification que pour les règles du blocage d’hôte ci-dessus). Un routeur qui ignore `place-before` se voit demander une fois de déplacer la règle ; si la règle n’est toujours pas en haut, DENIS la retire et l’action se termine en *échec*. Les règles en haut sont au-dessus de la règle `fasttrack-connection` par défaut, ce qui permet à la règle drop de voir les paquets des connexions qui avaient été fast-trackées auparavant. DENIS retire aussi les connexions ouvertes du flux de la table de connexions (uniquement les entrées entre les deux adresses, et de ce protocole et ce port ; une connexion entrée par une redirection de port est reconnue à l’adresse et au port internes qui lui répondent), parce qu’une connexion établie ou fast-trackée n’est pas réévaluée par une nouvelle règle.

RouterOS vérifie la chaîne forward **après le NAT de destination et avant le NAT de source** : une destination derrière une redirection de port est reconnue par son adresse interne, et une source derrière un masquerade par son adresse avant traduction.

## Désactiver un port : ce que DENIS refuse

DENIS n’agit que sur un port listé sous *Interfaces, Ethernet*, et seulement après avoir lu le routeur. Il refuse, et n’envoie rien, quand le port :

* est membre d’une interface de bonding (agrégation de liens) ;
* porte une adresse IP, ou est l’interface d’un client DHCP ou d’un client PPPoE (un port routé ou de liaison montante) ;
* a un voisin vu dessus (LLDP, MNDP ou CDP : un lien vers un autre équipement réseau) ;
* est étiqueté sur un VLAN de pont, porte une interface VLAN, ou est un port de pont qui admet les trames étiquetées (un trunk) ;
* est le port par lequel DENIS est atteint : DENIS trouve l’interface du réseau connecté où se trouve son adresse, ou la route vers elle, et quand c’est un pont il recherche l’hôte DENIS dans la table ARP et la table des hôtes du pont pour trouver le port exact ; s’il ne peut pas le trouver, chaque port de ce pont est refusé ;
* est le port de la passerelle par défaut, trouvé de la même façon (IPv4 et, quand le routeur a le paquet IPv6, IPv6) ;
* est déjà désactivé, ou n’existe pas, ou dont le nom contient autre chose que des lettres, des chiffres, des points, des tirets et des traits de soulignement.

Quand l’une de ces lectures échoue, DENIS refuse (« impossible à dire ») ; il ne suppose jamais qu’un port est un simple port d’accès. La vérification est faite quand vous demandez le plan et de nouveau juste avant l’écriture. Le nom du port doit être tapé dans la confirmation. Le port reste désactivé dans la configuration du routeur, aussi après un redémarrage, jusqu’à ce qu’il soit réactivé.

## Terminer les sessions : ce que le routeur doit avoir

*Terminer les sessions* retire les enregistrements de l’adresse de la table de connexions du routeur. Un flux TCP en cours n’est pas terminé par cela seul : tant que le **suivi TCP « loose »** est activé, RouterOS crée un nouvel enregistrement quand le paquet suivant du flux arrive, et un flux que le routeur ne suit plus ne s’arrête que si une règle **drop invalid** abandonne ses paquets. Sur un routeur configuré ainsi, il a été confirmé que le retrait des enregistrements met fin à une session SSH établie (RouterOS 7.21.4, E50UG) :

`/ip firewall connection tracking set loose-tcp-tracking=no`
`/ip firewall filter add chain=input action=drop connection-state=invalid place-before=0`
`/ip firewall filter add chain=forward action=drop connection-state=invalid place-before=0`

La configuration par défaut de RouterOS a déjà les deux règles drop-invalid (*defconf: drop invalid*) ; un routeur qui a été réinitialisé ou construit sans elle ne les a pas. Depuis la 4.2.1, le plan de *Terminer les sessions* lit les deux réglages et montre un avertissement que vous cochez quand le suivi « loose » est activé ou qu’une règle drop-invalid activée manque dans la chaîne input ou forward (l’avertissement nomme laquelle) ; quand le routeur ne peut pas être lu, l’avertissement le dit et le plan fonctionne quand même. *Tester la connexion* montre le même avertissement. Les actions automatiques n’acceptent jamais un avertissement.

DENIS rapporte ce qu’il a fait : « N de M enregistrements de connexion retirés » dans les étapes, et « aucun enregistrement de connexion pour cette adresse » seulement quand il n’y en avait aucun. Même avec les réglages ci-dessus, **Bloquer l’appareil est le moyen fiable de couper les sessions** : il empêche aussi l’adresse d’en ouvrir de nouvelles.

## Ce qu’il ne fait pas

* **Pas de blocage par MAC d’appareils filaires.** Les actions sur listes d’adresses refusent une cible qui n’a qu’un MAC. Le blocage par MAC en couche 2 (`/interface/bridge/filter`, hôtes du pont) ne fait pas partie de ce connecteur. Les actions Wi-Fi ci-dessous utilisent l’adresse MAC, pour les clients Wi-Fi uniquement.
* **Seul le trafic qui passe par la chaîne `forward` du routeur est arrêté.** Deux appareils qui parlent à l’intérieur d’un même pont ou commutateur sans pare-feu de pont (`use-ip-firewall`) ne l’atteignent jamais, et le trafic que la puce de commutation du routeur achemine matériellement (déchargement matériel) n’atteint jamais le pare-feu du processeur. Le blocage suit l’adresse : un bail DHCP peut plus tard déplacer l’adresse vers un autre appareil, confirmez donc que l’adresse est toujours la bonne juste avant de bloquer.
* **Il ne gère pas les autres règles de pare-feu, le NAT, le DHCP ou les utilisateurs du routeur.**
* **Il ne crée pas l’utilisateur, le groupe ou le certificat** (ci-dessous), et n’active pas le service `www-ssl`.

## Configuration sur le routeur

Les commandes sont en ligne de commande RouterOS (Terminal dans WinBox ou SSH) ; la même chose peut être faite dans WinBox. Vérifiez-les avec la documentation de MikroTik pour votre version de RouterOS avant de vous y fier.

1. **Un certificat pour `www-ssl`.** RouterOS n’a par défaut aucun certificat sur `www-ssl`. Créez-en un auto-signé qui nomme l’adresse à laquelle DENIS se connecte :
   `/certificate add name=denis-rest common-name=192.168.88.1 subject-alt-name=IP:192.168.88.1 days-valid=3650 key-usage=key-cert-sign,crl-sign,digital-signature,key-encipherment,tls-server`, puis `/certificate sign denis-rest`.
2. **Activez le service**, avec ce certificat, accessible uniquement depuis DENIS :
   `/ip service set www-ssl certificate=denis-rest disabled=no address=<DENIS address>/32`
   (l’API REST est servie sur le port `www-ssl`, 443 par défaut ; le `www` simple la sert aussi, mais DENIS ne parle que HTTPS).
3. **Un groupe et un utilisateur à privilèges minimaux.** Les politiques dont DENIS a besoin sont **`read`, `write` et `rest-api`** : `read` pour les lectures, `write` pour la liste d’adresses, les règles de filtrage, la table de connexions et les ports Ethernet, `rest-api` pour utiliser l’API REST. `policy` (gestion des utilisateurs et groupes) et `test`, `ssh`, `winbox` et les autres ne sont pas nécessaires. C’est l’ensemble utilisé lors de l’essai sur le E50UG. Si le routeur répond HTTP 403, vérifiez d’abord l’`address=` de l’utilisateur ; ensuite seulement, ajoutez `api` puis `web` un à la fois et dites-nous lequel était nécessaire.
   `/user group add name=denis-api policy=read,write,rest-api`
   `/user add name=denis group=denis-api password=<a long random password> address=<DENIS address>/32`
4. **Quarantaine (facultatif).** Créez une seconde liste d’adresses pour la quarantaine (elle peut être vide) et **vos propres règles de pare-feu** qui l’utilisent : autorisez ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et abandonnez le reste, au-dessus des règles qui le laisseraient sinon passer. DENIS ne les crée jamais. Saisissez le nom de la liste dans *Nom de la liste d’adresses de quarantaine*. Laissez vide pour désactiver la quarantaine.
5. **Dans DENIS** (*Réseau → Équipements → + Ajouter un connecteur… → MikroTik RouterOS (liste d’adresses)*) : **URL de base** `https://<router address>` (ajoutez `:port` si vous l’avez modifié), **Utilisateur de l’API REST** et **Mot de passe** (stocké scellé sous `nac.mikrotik.password`), le **nom de la liste d’adresses** (par défaut `denis-blocked`), les adresses à ne jamais bloquer, et les réglages TLS ci-dessous. Utilisez **Tester la connexion** : elle lit l’identité, la version et les adresses propres du routeur et les règles de DENIS, et n’écrit rien.
6. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des règles de filtrage sur ce routeur. C’est désactivé par défaut, et DENIS ne créera aucune règle de flux tant que c’est désactivé. L’activer demande de nouveau votre mot de passe et est écrit dans le journal d’audit. Une mauvaise règle drop peut couper du trafic.
7. **Désactiver un port :** pour le nom d’appareil d’un port, utilisez le nom de ce connecteur (ou l’identité du routeur) et le nom du port, par exemple `ether3`.

## TLS

RouterOS livre des certificats auto-signés, DENIS propose donc deux façons :

* **Certificat épinglé (recommandé).** Laissez *Vérifier le certificat TLS* coché et collez le certificat du routeur (PEM) dans *Certificat épinglé du routeur*. Exportez-le sur le routeur avec `/certificate export-certificate denis-rest type=pem` (cela crée `cert_export_denis-rest.crt` sous *Files*) et ouvrez ce fichier en tant que texte. Avec un épinglage, DENIS ne fait confiance **qu’à** ce certificat. Le certificat doit nommer l’adresse de l’URL de base (`subject-alt-name=IP:...` ci-dessus), sinon la connexion est refusée.
* **Vérification désactivée.** Décochez *Vérifier le certificat TLS* pour un laboratoire. La connexion est chiffrée mais non authentifiée.

Changer l’URL de base, les réglages TLS ou le certificat épinglé alors que le mot de passe enregistré est conservé demande votre mot de passe DENIS (la même règle que pour tous les connecteurs).

## Identifiants

Un nom d’utilisateur (configuration en clair) et un mot de passe (`nac.mikrotik.password`), envoyés en authentification HTTP Basic sur chaque requête. Le mot de passe n’est jamais journalisé, audité ni renvoyé.

## Ce que DENIS enregistre

La ligne du registre est écrite avant tout changement (`unconfirmed`), l’entrée d’audit avant que le connecteur soit touché, et l’entrée d’audit du résultat porte l’identité du routeur et la version de RouterOS. Chaque étape d’une action (règle créée, règle déplacée, vérification en haut, connexions retirées, port désactivé) est enregistrée avec son issue. Une écriture dont la réponse a été perdue (un délai dépassé, une réinitialisation, un 5xx) est relue et enregistrée comme `unconfirmed` si la relecture diverge ; un refus net (un 4xx) après une étape antérieure est compensé (les étapes antérieures sont annulées) et l’action se termine en *échec*, ou *partielle* et toujours levable si l’annulation est refusée aussi.

## Refus propres à ce connecteur

Les **adresses propres** du routeur (IPv4 de `/ip/address`, IPv6 de `/ipv6/address` ; si elles ne peuvent pas être lues, le blocage est refusé), pour un blocage de flux, une extrémité du flux et aussi pour la fin des sessions ; l’adresse de l’URL de base quand c’est une IP littérale, l’adresse depuis laquelle DENIS lui-même envoie vers le routeur, la liste *Ne jamais bloquer ces adresses IP*, un RouterOS antérieur à la 7.1 (pas d’API REST), une règle drop de DENIS désactivée ou non valide, et une entrée de liste pour l’adresse que DENIS n’a pas faite.

## Quand un blocage sur le routeur change (4.5)

La vérification horaire et **Vérifier** distinguent un blocage qui a disparu d’un blocage seulement affaibli. *Disparu* (clos comme retiré
en dehors de DENIS) uniquement quand l’objet propre de DENIS n’est plus là : l’entrée marquée de la liste d’adresses, la ou les règles drop d’un
blocage de flux, l’entrée marquée de la liste d’accès Wi-Fi. Quand l’objet est toujours là mais n’est plus en vigueur, l’action reste
en vigueur avec un avis, et sa levée retire quand même l’objet :

* un blocage d’hôte dont l’entrée est dans la liste alors qu’une des deux règles drop de DENIS manque ou est désactivée ;
* un blocage de flux dont la règle n’est plus la première de la chaîne forward, a été modifiée ou désactivée, ou dont il ne reste qu’un de ses deux
  sens ;
* un blocage Wi-Fi dont le client est de nouveau connecté (une entrée au-dessus de celle de DENIS, ou une autre pile Wi-Fi, le laisse entrer) ou dont
  l’entrée a été désactivée.
* un blocage de nom dont l’entrée DNS statique a été désactivée, déplacée vers une autre liste d’adresses ou a vu son réglage de sous-domaine
  modifié (l’entrée est toujours là, la levée la retire donc quand même).

Avant que DENIS recrée ses deux règles drop (parce que quelqu’un les a supprimées), il retire les entrées de la liste qui
portent sa marque et dont la ligne du registre est lue et terminée (une entrée dont la ligne manque, ne peut pas être lue ou dont le nom
ne porte aucun identifiant d’action est laissée en place) : une règle recréée les bloquerait de nouveau sans aucune action pour y mettre
fin. Chaque écriture sur un routeur tient ce routeur, deux actions n’entremêlent donc jamais la chaîne, les règles ou l’ordre de la liste d’accès
communs ; une seconde copie de la règle drop de DENIS dans la chaîne de noms est la sienne, et le blocage de nom suivant la retire. Un
port levé est retrouvé par l’identifiant d’interface enregistré au blocage, un routeur, connecteur ou port renommé est donc toujours
réactivé. La levée
d’un blocage Wi-Fi lit aussi la liste d’accès enregistrée au blocage, et une liste d’accès qu’elle ne peut pas lire arrête la levée
sans rien modifier (seul un menu que le routeur n’a plus compte comme disparu). Une règle de flux sous le nom de DENIS dont le commentaire
a perdu la marque de DENIS n’est pas retirée : la levée le dit ; retirez-la à la main et marquez l’action comme résolue.

## Tout retirer à la main

* Entrées : `/ip firewall address-list remove [find comment~"^DENIS"]` et `... [find comment~"^denis-"]` (et `/ipv6 firewall address-list ...`).
* Règles : `/ip firewall filter remove [find comment~"^DENIS managed"]` et `... [find comment~"^denis-"]` (et `/ipv6 firewall filter ...`).
* Un port : `/interface ethernet enable ether3`.
* Entrées Wi-Fi : `/interface wifi access-list remove [find comment~"^denis-"]`, `/interface wireless access-list remove [find comment~"^denis-"]` et `/caps-man access-list remove [find comment~"^denis-"]`.

## Vérifié et non vérifié

* **Sur un vrai E50UG (RouterOS 7.21.4), le 6 novembre 2026, pour un client derrière un point d’accès :** le blocage d’un appareil par la liste d’adresses a arrêté le trafic d’un iPhone connecté à un point d’accès MikroTik autonome (cAP lite) câblé dans le LAN du routeur en environ deux à trois secondes, les compteurs de la règle drop ont augmenté, et la levée a rétabli le trafic en environ deux à trois secondes et a laissé la liste vide (voir *Ce que couvre un blocage d’hôte*).
* **Sur un vrai E50UG (RouterOS 7.21.4) :** blocage d’un flux (règle drop en haut, trafic bloqué, les compteurs confirment les paquets abandonnés,
  l’expiration a retiré la règle et rétabli le trafic) ; blocage d’un appareil (appliqué, règles avant fasttrack, des milliers de paquets
  abandonnés, l’expiration a rétabli le client et laissé la liste vide ; la relecture a été signalée comme échouée, voir ci-dessus) ;
  quarantaine par adresse avec une règle faite à la main avant fasttrack (appliquée avec relecture, la levée manuelle a rétabli aussitôt,
  la prolongation a fonctionné, une quarantaine répétée refusée comme un conflit, expiration) ; l’interrupteur *Autoriser DENIS à créer des
  règles de refus* appliqué par le serveur. Le 21 octobre 2026, avec la relecture
  corrigée : blocage d’un appareil confirmé et levé, et fin des sessions (une session SSH ouverte a été coupée, avec les prérequis que nomme
  le plan). **Pas encore fait :** la désactivation d’un port, les réponses
  perdues, un redémarrage, une modification concurrente, un maintien de 24 heures, des cycles répétés. Résultat : le blocage d’un appareil, le blocage d’un flux, la
  quarantaine par adresse et la fin des sessions sont validés ; la désactivation d’un port et le blocage de domaine ne le sont pas.
* **Dans les propres tests de DENIS, contre un serveur REST RouterOS simulé en TLS :** la suite des requêtes, la forme des règles (forward uniquement, drop uniquement, en haut de la chaîne, créées une fois), les commentaires des entrées et des règles, un second blocage idempotent, le retrait des connexions pour les quatre champs d’adresse et pour les seules connexions propres d’un flux, le déblocage qui laisse les règles du blocage d’hôte, la quarantaine qui n’écrit aucune règle, la vérification de position et le repli sur le déplacement, une règle qui ne peut pas être mise en haut étant retirée, un objet étranger sous un nom DENIS refusé et jamais touché, une écriture refusée après des étapes antérieures (compensée, ou partielle), une réponse perdue (relue, levable), les refus de port un par un, le nom de port tapé, la désactivation et l’activation d’un port, le refus des adresses propres du routeur, le certificat épinglé, les échecs d’authentification et d’autorisation, les 4xx, les 5xx et les délais dépassés, les chemins IPv6, les orphelins trouvés par la marque et retirés uniquement quand ils la portent.

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* **`place-before` dans un `PUT` REST** vers `ip/firewall/filter` place la règle avant la règle donnée. Sinon, DENIS essaie `POST ip/firewall/filter/move` avec `numbers` et `destination` et vérifie de nouveau.
* **Déchargement matériel et fast-track.** Le trafic qu’une puce de commutation achemine matériellement, et les connexions fast-trackées, peuvent contourner le pare-feu du processeur ; DENIS retire les connexions suivies mais ne peut pas arrêter un flux acheminé matériellement entre deux ports d’un même pont.
* `PATCH interface/ethernet/<id>` avec `disabled=true` (et `false`) désactive et active le port, et `disabled` se relit comme `true` ou `false`.
* Un `GET` avec `name=`, `interface=`, `address=` ou `mac-address=` filtre les lignes.
* `ip/neighbor` liste les voisins LLDP, MNDP et CDP avec l’interface sur laquelle ils ont été vus, et un voisin d’un hôte ordinaire (pas un équipement réseau) peut faire paraître un port comme de l’infrastructure ; DENIS refuse alors, jamais l’inverse.
* Les lignes `ip/route` portent `immediate-gw` (`<address>%<interface>` ou un nom d’interface) et `dst-address`, et `active=true` sélectionne les actives.
* `interface/bridge/host` liste dans `on-interface` le port sur lequel une adresse MAC a été apprise, et la table des voisins IPv6 est `ipv6/neighbor`.
* RouterOS accepte la requête `.proplist` et le JSON à valeurs en chaînes que le code lit, et un 404 sur une suppression signifie que l’objet a déjà disparu.
* Le champ commentaire accepte la marque de 255 caractères.

## Limites

* La classification des ports lit toujours les routes et adresses IPv4, IPv6 seulement quand le routeur a le paquet IPv6. Un routeur dont la seule sortie est quelque chose que DENIS ne peut pas résoudre est refusé pour chaque port qui pourrait être sur le chemin.
* Le déplacement de VLAN d’accès n’est pas construit.
* IPv4 et IPv6 sont pris en charge pour les blocages d’hôtes, la quarantaine, les blocages de flux et la fin des sessions.

## Wi-Fi : clients, points d’accès, blocage et déconnexion

Depuis la 4.4, le connecteur peut lire les clients et points d’accès Wi-Fi d’un routeur RouterOS, et bloquer ou déconnecter un client Wi-Fi. Le blocage par MAC, sa levée et la déconnexion sont **vérifiés** sur la nouvelle pile `wifi` avec un point d’accès sous un gestionnaire CAPsMAN (4.5) et n’exigent aucun interrupteur de laboratoire. Sur l’ancienne pile, ils sont refusés sauf si les deux interrupteurs de laboratoire (*Autoriser les connecteurs expérimentaux (usage en laboratoire)* et *Autoriser les actions expérimentales (usage en laboratoire)* sous *Réglages → Politique de réponse*) sont activés. La lecture est *Expérimentale* et derrière sa propre case. Là où cette page dit « documenté », la source est les pages d’aide de MikroTik (pages RouterOS WiFi, API REST et CAPsMAN) ; là où elle dit « supposé », le point vient des commandes de la console ou de réponses de forum et doit être vérifié sur un routeur.

### Les deux piles Wi-Fi

RouterOS 7 a deux piles Wi-Fi. DENIS prend en charge le nouveau paquet `wifi` (celui qui est livré sur les points d’accès MikroTik actuels et le seul essayé sur du matériel réel). L’ancien paquet `wireless` et l’ancien CAPsMAN **ne sont pas pris en charge** : le code pour eux existe et a été testé contre un routeur simulé uniquement, il peut fonctionner ou non, et il n’est pas proposé comme une façon prise en charge d’exécuter DENIS. Depuis la 4.5, le plan refuse le blocage ou la déconnexion d’un client que DENIS trouve sur l’ancienne pile, sauf si les deux interrupteurs de laboratoire sont activés. Le tableau liste ce que chaque pile utilise :

| | Nouveau paquet `wifi` | Ancien paquet `wireless` |
|---|---|---|
| Interfaces | `/interface/wifi` | `/interface/wireless` |
| Clients enregistrés | `/interface/wifi/registration-table` (documenté : `mac-address`, `interface`, `ssid`, `signal`, `uptime`, `tx-rate`, `rx-rate`) | `/interface/wireless/registration-table` (supposé porter les mêmes champs ; le signal peut être écrit `-62dBm@5GHz`) |
| Liste d’accès | `/interface/wifi/access-list`, `action=reject` (documenté : `accept`, `reject`, `query-radius` ; la première règle qui correspond l’emporte ; il n’y a pas de rejet implicite) | `/interface/wireless/access-list`, `authentication=no` et `forwarding=no` (d’après des réponses de forum, valable tant que l’interface a `default-authentication=yes`) |
| CAPsMAN | Dans le même paquet : `/interface/wifi/capsman/remote-cap` (documenté : `identity`, `base-mac`, `address`, `board-name`) | Ancien CAPsMAN : `/caps-man/remote-cap`, `/caps-man/registration-table`, `/caps-man/access-list` (documenté : `accept`, `reject`, `query-radius`) |
| Noms de paquets que DENIS cherche | `wifi-qcom`, `wifi-qcom-ac`, `wifiwave2` (supposé) | `wireless` |

DENIS découvre quelle pile a le routeur à partir de `/system/package` (un paquet désactivé ne compte pas). Un routeur peut avoir les deux. Quand la liste des paquets ne peut pas être lue, la lecture essaie les deux et ignore celle qui est absente ; les actions refusent, parce qu’elles doivent savoir où est le client.

### Beaucoup de points d’accès : utilisez CAPsMAN, un seul connecteur

Si vous exploitez beaucoup de points d’accès MikroTik, la façon de les couvrir avec **un** connecteur est CAPsMAN : les points d’accès (CAP) sont gérés par un routeur (le gestionnaire), et DENIS lit et agit à travers le connecteur de ce gestionnaire. Un CAP n’a pas besoin de connecteur à lui.

* **L’ancien CAPsMAN** (`/caps-man`) gère des points d’accès qui exécutent le paquet `wireless`. **Le nouveau CAPsMAN** (`/interface/wifi/capsman`) gère des points d’accès qui exécutent le paquet `wifi` (`wifi-qcom`, `wifi-qcom-ac` ; `wifiwave2` avant RouterOS 7.13). Documenté : le manuel de MikroTik pour le nouveau CAPsMAN couvre les paquets `wifi-qcom` et `wifi-qcom-ac`, et le paquet `wireless` ne peut pas fonctionner avec `wifi-qcom` sur un même routeur (help.mikrotik.com, pages WiFi et Packages).
* **Quel paquet le routeur gestionnaire lui-même requiert** : essayé en laboratoire sur un hEX (E50UG, RouterOS 7.21.4) dont le seul paquet est `routeros` : le menu `/interface/wifi/capsman` y est et un hAP ax lite (RouterOS 7.20.8) s’y est joint comme CAP, a été provisionné, et un téléphone s’est connecté par lui et a obtenu une adresse du réseau du gestionnaire. Depuis la 4.4.3, DENIS cherche aussi le menu `/interface/wifi` quand aucun paquet Wi-Fi n’est nommé, un tel gestionnaire n’est donc pas signalé comme « aucun paquet Wi-Fi ». Le blocage par MAC, sa levée et la déconnexion d’un client qui est sur un CAP du nouveau paquet fonctionnent par la liste d’accès et la table d’enregistrement du gestionnaire : vérifié avec un point d’accès sous le gestionnaire (4.5) ; une configuration avec plusieurs points d’accès n’a pas été essayée.
* **Mise en place du nouveau CAPsMAN** (étapes qui ont fonctionné en laboratoire, gestionnaire RouterOS 7.21.4, CAP hAP ax lite) : sur le gestionnaire `/interface/wifi/capsman set enabled=yes interfaces=bridge`, un profil `security`, une `configuration` avec le SSID, `security` et `datapath.bridge=bridge`, et une règle `provisioning` avec `action=create-dynamic-enabled` ; sur le CAP `/interface/wifi/cap set enabled=yes discovery-interfaces=bridge` et `/interface/wifi set wifi1 configuration.manager=capsman` (un CAP qui a encore la configuration locale de *Quick Set > Home AP* garde son SSID et n’est pas pris en charge) ; si la radio apparaît sur le gestionnaire (`/interface/wifi/radio print`) mais qu’aucun SSID n’est envoyé, `/interface/wifi/radio provision 0`. En laboratoire, l’interface Wi-Fi du CAP n’a pas été mise dans son pont par `datapath.bridge`, et les clients n’ont obtenu aucune adresse tant que `/interface/bridge/port add bridge=bridge interface=wifi1` n’a pas été ajouté sur le CAP ; vérifiez `/interface/bridge/port print` là.
* Un point d’accès **autonome** (RouterOS avec sa propre radio, hors CAPsMAN) a besoin pour l’instant de son propre connecteur. Chacun est un connecteur normal avec le même utilisateur REST. Il n’y a pas encore de façon de les ajouter en masse.
* Un routeur **sans paquet Wi-Fi** (un hEX, par exemple) n’a pas de client Wi-Fi à lui. Une fois que DENIS l’a lu et l’a constaté, *Réagir* liste *Bloquer un client Wi-Fi par MAC* et *Déconnecter un client Wi-Fi* de ce connecteur sous « non disponible » avec le motif « aucun paquet Wi-Fi », et ne les présélectionne jamais. Avant la première lecture, rien n’est connu et les options apparaissent comme d’habitude ; le plan refuse quand même avec la même phrase.

### Lecture des clients et points d’accès

Cochez *Lire les clients Wi-Fi et les points d’accès de ce routeur (lecture seule, Expérimental)* dans le formulaire du connecteur (désactivé pour un connecteur créé avant la 4.4 et activé pour un nouveau). DENIS lit alors toutes les 120 secondes, avec des requêtes `GET` uniquement, avec le même utilisateur et le même mot de passe que les autres actions. Il liste :

* **Les clients :** adresse MAC, adresse IP (depuis la table ARP et les baux DHCP du routeur quand il les a), nom d’hôte (le bail), SSID, signal, l’interface Wi-Fi et le point d’accès (le routeur lui-même, ou le CAP). Les clients filaires ne sont pas listés, et rien n’est inventé : un champ que le routeur n’a pas donné reste vide.
* **Les points d’accès :** les CAP du CAPsMAN (identité, MAC de base, adresse, carte) suspendus sous le routeur qui les gère ; et, quand le routeur a des radios et aucun CAP, le routeur lui-même comme point d’accès. Un point d’accès autonome est suspendu au voisin de `/ip/neighbor` (un commutateur ou un routeur avec une adresse MAC) quand exactement un tel voisin est vu sur un port qui n’est pas une interface Wi-Fi ; avec aucun ou plusieurs, aucun parent n’est dessiné.
* Sur quel CAP se trouve un client du nouveau CAPsMAN est supposé d’après le `radio-name` de la ligne ou d’après le MAC radio de son interface comparé au MAC de base du CAP (les cinq premiers octets) ; un client que DENIS ne peut pas placer est montré sur le routeur.

La lecture a besoin de la politique `read` pour l’utilisateur. Les données utilisent les mêmes réglages de connexion (épinglage du certificat ou *Vérifier le certificat TLS*) que les actions. La lecture est bornée : au plus 5000 clients et 1000 points d’accès, une limite de temps par lecture, une limite de taille par réponse, et une lecture partielle ne conclut jamais qu’un client est parti.

### Bloquer un client Wi-Fi par MAC

1. DENIS trouve le client dans les tables d’enregistrement (les radios propres du routeur et, par CAPsMAN, ses CAP). Une requête par IP seulement est résolue en MAC par la table ARP et les baux DHCP seulement quand exactement un MAC est trouvé ; sinon elle est refusée.
2. Il ajoute une entrée à la liste d’accès qui gouverne le client, comme première entrée (`place-before` la première entrée ; documenté pour les règles de pare-feu et supposé pour les listes d’accès) : nouvelle pile et ancien CAPsMAN `action=reject`, anciennes radios locales `authentication=no forwarding=no`. Le commentaire commence par `denis-<tag>-<id> DENIS managed; owner <tag>; ...`, comme pour les entrées de liste d’adresses. DENIS vérifie que l’entrée est la première ; si le routeur a ignoré `place-before`, un déplacement est essayé (`POST .../move`, supposé) ; si l’entrée n’est toujours pas la première, elle est retirée et l’action échoue.
3. Il retire la ligne du client de la table d’enregistrement, le client est donc déconnecté (documenté). Une nouvelle entrée seule ne fait pas tomber une station déjà associée, c’est pourquoi cette étape fait partie du blocage.
4. **Relecture :** l’entrée est dans la liste et le MAC n’est plus dans les tables d’enregistrement. **La levée** (ou la fin du temps) retire uniquement les entrées qui portent la marque de DENIS pour cette action ; toute autre entrée, même au nom semblable à DENIS, est laissée tranquille.

L’entrée de rejet prend toujours effet : la nouvelle pile n’a pas de règle de rejet implicite et la première règle qui correspond l’emporte, et DENIS met son entrée en premier. Si l’action de l’entrée est modifiée plus tard, ou si une entrée qui peut laisser entrer le client est placée au-dessus, la vérification dit que le blocage est affaibli (4.10.1) ; la levée retire quand même l’entrée. Si la liste d’accès a déjà pour ce MAC une entrée que DENIS n’a pas faite, le plan est refusé. Un téléphone avec une adresse MAC privée (aléatoire) reçoit un avertissement que vous cochez : il peut se reconnecter avec une autre adresse.

**Refusés** (le plan dit pourquoi, et rien n’est écrit) : un MAC de la liste *Ne jamais bloquer ces adresses MAC (clients Wi-Fi)* du connecteur, l’une des interfaces propres du routeur, un point d’accès CAPsMAN ou un voisin que le routeur voit, un client avec une adresse de DENIS ou du routeur, un MAC qui n’est pas un client Wi-Fi connecté (un client filaire, ou qui n’est pas là), une adresse IP sans MAC unique, et tout ce que DENIS n’a pas pu lire.

### Déconnecter un client Wi-Fi

Retire la ligne du client de la table d’enregistrement (`DELETE /rest/interface/wifi/registration-table/<id>`, la forme REST du `remove` documenté). Cela ne bloque rien. Un regard ensuite est écrit dans les étapes : le client est parti, ou il s’est reconnecté aussitôt (normal pour beaucoup d’appareils ; pas un échec). Si le routeur n’a trouvé aucune des lignes du client à retirer et liste toujours le client, rien n’a été déconnecté et l’action échoue.

### Configurer l’utilisateur du routeur

La lecture et les actions Wi-Fi utilisent le même utilisateur REST que le reste de cette page : politiques de groupe `read,write,rest-api`. `read` lit les tables, `write` ajoute et retire les entrées de liste d’accès et les lignes d’enregistrement, `rest-api` est nécessaire pour tout appel REST. Rien d’autre n’est nécessaire (supposé ; si le routeur répond HTTP 403, vérifiez d’abord l’*address* de l’utilisateur, comme ci-dessus, puis dites-nous quelle politique supplémentaire était nécessaire). Pour un compte en lecture seule, la lecture fonctionne et chaque action est refusée par le routeur.

### Limites

* Uniquement le trafic que portent les radios propres du routeur ou ses points d’accès CAPsMAN. Un point d’accès non géré par CAPsMAN n’est pas vu depuis le routeur (ajoutez-le comme son propre connecteur s’il exécute RouterOS).
* Un client sur un CAP du *nouveau* paquet apparaît dans la `/interface/wifi/registration-table` du gestionnaire, et la liste d’accès du gestionnaire s’y applique : vérifié avec un point d’accès sous le gestionnaire (4.5), pas avec plusieurs.
* Un blocage par MAC n’arrête pas un appareil qui se reconnecte avec une autre adresse MAC, et une connexion filaire du même appareil n’est pas affectée.
* L’entrée de DENIS est la première, aucune règle antérieure (une règle `query-radius` ou `ssid-regexp`, par exemple) ne peut donc laisser entrer le client ; les règles en dessous ne sont ni lues ni modifiées.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner et rien ne change pour elles : la même liste de blocage, les mêmes deux règles drop, les mêmes entrées (commentaire `DENIS <ledger id> <timestamp>`), les mêmes lignes de registre. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Les enregistrements des nouvelles actions sont levés par la liste des actions.

## Modifications de configuration (4.6.0, Expérimental)

Désactivé tant que vous ne cochez pas *Me prévenir quand sa configuration change (Expérimental)* pour ce routeur. Toutes les 15 minutes, DENIS lit
l’historique propre du routeur des modifications de configuration (`GET /rest/system/history?.proplist=.id,time`) et son temps de fonctionnement
(`GET /rest/system/resource?.proplist=uptime`) avec l’utilisateur du connecteur (GET uniquement, rien n’est écrit), et dit **que
la configuration a changé, au moins une fois, entre deux lectures**. Il ne lit jamais les commandes de l’historique ni qui les a
faites. RouterOS applique une modification aussitôt, il n’y a donc pas de « non enregistré ». RouterOS 6 n’est pas pris en charge (pas d’API REST).
Mesuré sur un hEX E50UG avec RouterOS 7.21.4 (vérifié) ; détails, limites et ce qui reste ouvert :
[Modifications de configuration](../config-changes.md#mikrotik--lhistorique-des-modifications-du-routeur).

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom de la liste d’adresses de quarantaine (facultatif)** : la liste d’adresses que vous avez créée pour la quarantaine. DENIS y ajoute un appareil et l’en retire, et rien d’autre : ce que la liste peut atteindre est décidé par vos propres règles de pare-feu sur le routeur. DENIS n’y crée jamais de règle. Laissez vide pour désactiver la quarantaine pour ce routeur.
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer une règle drop par blocage de flux dans la chaîne forward de ce routeur, en haut de la table de filtrage, marquée denis-... et DENIS managed, et la supprimer quand l’action se termine. Il ne crée jamais de règle d’autorisation et n’utilise jamais d’autre adresse que les deux hôtes du flux. Une mauvaise règle drop peut couper du trafic : ne l’activez que si vous l’acceptez.
- **Me prévenir quand sa configuration change (Expérimental)** (4.6.0) : désactivé par défaut. Lecture seule : toutes les 15 minutes, DENIS lit l’identifiant et l’heure de chaque entrée de l’historique propre du routeur des modifications de configuration (`/system/history`) et son temps de fonctionnement, avec le même utilisateur, et dit quand l’historique a bougé. Il ne lit jamais les commandes de l’historique ni qui les a faites. RouterOS 7 uniquement : RouterOS 6 n’a pas d’API REST et n’est pas pris en charge. Voir [Modifications de configuration](../config-changes.md#mikrotik--lhistorique-des-modifications-du-routeur).

## 4.6.2 : une entrée modifiée, une entrée désactivée et une règle restreinte

Documenté à partir du code ; non essayé sur un routeur.

* Une entrée pour l’adresse bloquée dans la liste de DENIS dont le commentaire ne porte plus la marque de DENIS
  (modifiée dans WinBox, ou ajoutée par quelqu’un), et une règle drop de la forme du flux dont le commentaire ne
  commence plus par le nom de l’action, bloquent encore : la vérification montre un écart et garde l’action ouverte,
  et la levée ne retire pas l’objet et ne dit pas « levé » (*... ne porte plus la marque de DENIS, DENIS ne le retire
  donc pas*). Vérifiez-le sur le routeur, retirez-le s’il s’agit du blocage de DENIS, puis marquez l’action comme
  résolue. Une règle drop de même forme qui était sur le routeur avant que le blocage de flux soit planifié est celle
  de quelqu’un d’autre et n’est pas comptée. Une règle ajoutée pendant que le blocage est en vigueur : voir 4.10.1
  ci-dessous.
* L’entrée de liste de DENIS désactivée sur le routeur (le drapeau X) ne bloque rien : un écart, pas en vigueur ; la levée la retire
  quand même. Un blocage qui trouve sa propre entrée désactivée est refusé au lieu de « déjà là ».
* Une des deux règles drop de DENIS restreinte par un autre critère (une interface, une adresse, un port) compte comme une règle désactivée,
  et une règle de flux avec un critère que DENIS ne pose jamais (une interface, un port source) n’est pas en vigueur comme planifié.
* Une lecture de table à laquelle on répond 200 avec quelque chose qui n’est pas une liste est « l’appareil a répondu, mais avec rien que DENIS puisse
  lire », jamais une table vide. La même chose vaut pour les adresses propres du routeur (une action sur une adresse du routeur est
  alors refusée, jamais laissée passer) et pour ses politiques IPsec (alors « impossible à dire », jamais « aucune politique IPsec »).

### 4.6.2 : Wi-Fi et entrées DNS statiques

Une entrée de liste d’accès pour le MAC bloqué, ou une entrée DNS statique du nom bloqué qui alimente la liste de DENIS, dont le commentaire
ne porte plus la marque de DENIS est un écart, jamais « disparu » ; la levée ne la retire pas, le dit et reste ouverte (la
chaîne de noms reste aussi). Vérifiez-la sur le routeur, puis marquez l’action comme résolue à la main. Documenté à partir du code.

### 4.10.1

* **Une entrée de quarantaine désactivée, modifiée ou sans le marqueur de DENIS est un écart**, comme pour *Bloquer
  l’appareil* : l’action reste ouverte, et seule une adresse qui n’est plus dans la liste de quarantaine la ferme.
* **Tout critère que quelqu’un ajoute à l’une des règles de DENIS** (un état de connexion, une heure, une limite de
  débit, une taille de paquet, des drapeaux TCP, etc., pas seulement une interface, une adresse ou un port) rend la
  règle plus étroite que le blocage : c’est un écart, et un nouveau blocage ne compte pas la règle comme
  fonctionnelle.
* **Une règle drop à vous pour le même flux, ajoutée pendant que le blocage de DENIS est en vigueur**, ne retient pas
  la levée : une fois que le routeur a confirmé que la règle de DENIS est supprimée, une règle qui reste est à vous et
  n’est pas touchée. Sans cette confirmation (la règle de DENIS a été modifiée ou retirée par quelqu’un, ou la réponse
  à sa création ou à son retrait s’est perdue), DENIS ne peut pas dire à qui est la règle, et l’action reste ouverte.
  DENIS se fonde sur son propre retrait et non sur un identifiant de règle mémorisé, car RouterOS ne documente pas
  qu’un identifiant reste le même après un redémarrage ou la restauration d’une sauvegarde (meilleure estimation : il
  le reste). Documenté d’après le code ; pas essayé sur un routeur.

<!-- source-sha256: 7a104a43fdc19400e0fabeac0a7352d6db83529a750a29b5a6bc4cb84568a034 -->
