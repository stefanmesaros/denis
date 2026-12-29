# Application des mesures : Fortinet FortiGate

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/fortigate.md) fait foi.*

État : **Vérifié sur un FortiGate 40F, FortiOS 7.2.3 : blocage d’un appareil (groupe d’adresses), levée, expiration, prolongation, blocage d’un flux, Terminer les sessions (une session SSH ouverte a été coupée en 1 à 2 s) et quarantaine par le groupe d’adresses de quarantaine (bloque l’accès web ; ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres politiques) ; non testé : IPv6, haute disponibilité, mode VDOM.** Testé sur ce FortiGate (du 2026-10-15 au 2026-10-21) : le blocage d’un appareil et sa levée (à la main en 3 s), l’expiration après 5 minutes, la prolongation du temps, un blocage de flux avec relecture et trafic réel arrêté (effet et levée immédiats), Terminer les sessions (un canal SSH actif a été coupé en 1 à 2 s), la quarantaine par le groupe d’adresses de quarantaine (l’appareil était aussitôt dans le groupe, relecture correcte, l’accès web était bloqué, et après 5 minutes il a été libéré automatiquement et le trafic est revenu en moins de 1 s), et le nettoyage de tout ce que DENIS avait créé. Pas encore testé sur l’appareil : IPv6, haute disponibilité, mode VDOM, une réponse perdue ou un redémarrage pendant une action, une modification concurrente par un autre administrateur, un maintien de 24 heures, des cycles répétés de blocage et de levée, et d’autres versions ou modèles de FortiOS. Les quatre actions ne portent aucune marque *Expérimental* et n’ont besoin d’aucun réglage de laboratoire.

Usage en laboratoire : aucune des actions FortiGate (*Bloquer l’appareil*, *Bloquer une connexion*, *Quarantaine*, *Terminer les sessions*) n’a besoin d’un réglage de laboratoire : les quatre sont validées sur du matériel réel. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

## Configuration rapide (environ 10 minutes)

Testé sur un FortiGate 40F avec FortiOS 7.2.3 (blocage, levée, expiration, prolongation, blocage de flux, fin des sessions et quarantaine). D’autres
versions de FortiOS 7.x utilisent la même API REST et devraient fonctionner ; elles n’ont pas été essayées.

**Avant de commencer :**

* Le FortiGate doit être **sur le chemin du trafic** (voir ci-dessous), et son adresse de gestion HTTPS doit être joignable depuis
  le serveur DENIS (par exemple le `wan` ou une interface de gestion avec `https` dans *Administrative access*).
* Il vous faut un administrateur FortiOS capable de modifier la configuration du pare-feu, et l’adresse IP du serveur DENIS.
* Prévoyez le premier essai : un client sans importance derrière le FortiGate et 5 minutes libres.

**Ce qu’il vous faut :** le FortiGate doit être **sur le chemin du trafic** que vous voulez arrêter (l’appareil derrière lui, routé à
travers lui). DENIS atteint l’adresse de gestion HTTPS du FortiGate depuis le serveur DENIS ; l’API REST seule ne peut pas arrêter un trafic qui
ne passe pas par le pare-feu.

1. **Objets et politique de refus** (une fois ; DENIS ne les crée jamais). Dans la CLI du FortiGate (*>_* dans la console web), adaptez les
   noms d’interfaces `lan` et `wan` :
   ```
   config firewall address
       edit "denis-placeholder"
           set subnet 192.0.2.255 255.255.255.255
       next
   end
   config firewall addrgrp
       edit "DENIS-BLOCK"
           set member "denis-placeholder"
       next
   end
   config firewall policy
       edit 0
           set name "DENIS-BLOCK-deny"
           set srcintf "lan"
           set dstintf "wan"
           set srcaddr "DENIS-BLOCK"
           set dstaddr "all"
           set action deny
           set schedule "always"
           set service "ALL"
           set logtraffic all
       next
   end
   ```
   Déplacez `DENIS-BLOCK-deny` **en tête** de la table des politiques (*Policy & Objects → Firewall Policy*, faites-la glisser, ou
   `config firewall policy` puis `move <id> before <first id>`).
2. **L’utilisateur d’API** (moindre privilège, restreint au serveur DENIS). Remplacez `<DENIS address>` :
   ```
   config system accprofile
       edit "denis-api"
           set sysgrp read-write
           set netgrp read
           set fwgrp custom
           config fwgrp-permission
               set policy read-write
               set address read-write
               set service read-write
           end
       next
   end
   config system api-user
       edit "denis"
           set accprofile "denis-api"
           config trusthost
               edit 1
                   set ipv4-trusthost <DENIS address> 255.255.255.255
               next
           end
       next
   end
   execute api-user generate-key denis
   ```
   La dernière commande affiche le **jeton une seule fois** : copiez-le directement dans DENIS (étape 3), ne le collez nulle part ailleurs. Si vous le
   perdez, relancez la commande ; l’ancien jeton cesse de fonctionner.
   * **Pourquoi System en lecture-écriture ?** Mettre fin aux sessions (la partie *Terminer les sessions* d’un blocage et l’action du même nom) exige
     `System: Read/Write` sur FortiOS 7.2.3 ; avec *Read* seulement, FortiOS répond 401/403 à cet appel. **System en lecture-écriture est une
     autorisation forte** : restreignez l’administrateur de l’API REST au serveur DENIS avec *Trusted Hosts* (fait ci-dessus) et gardez le
     jeton privé. Toutes les autres autorisations restent sur *None* ; n’utilisez jamais `super_admin`.
   * *Bloquer l’appareil* et *Quarantaine* ont besoin de l’autorisation *Firewall* sur les adresses (lecture-écriture) ; *Bloquer un flux* ajoute les politiques et les services
     (lecture-écriture) ; la lecture *Network* est nécessaire à la recherche de routage d’un blocage de flux.
   * **Les hôtes approuvés (Trusted hosts) ne sont pas facultatifs en pratique.** Comme le profil est large, l’administrateur de l’API REST devrait être
     utilisable uniquement depuis l’adresse du serveur DENIS (`trusthost` ci-dessus). Si DENIS signale 401 ou 403 à chaque appel, l’adresse
     **depuis** laquelle DENIS se connecte n’est probablement pas celle que vous avez saisie.
3. **Dans DENIS :** *Réseau → Équipements → + Ajouter un connecteur…* → *Fortinet FortiGate (groupe d’adresses)* : **URL de base**
   `https://<FortiGate address>`, **VDOM (laisser vide pour le mode global)** (vide si les VDOM sont désactivés), **Nom du groupe d’adresses de blocage**
   `DENIS-BLOCK`, **Jeton d’API**, **Nom du groupe d’adresses de quarantaine (facultatif)** (laissez vide sauf si vous avez créé ce groupe), et sous
   **Ne jamais bloquer ces adresses IP** les adresses du FortiGate lui-même, la passerelle et DENIS. Laissez **Vérifier le certificat TLS**
   coché et faites approuver le certificat du FortiGate si vous le pouvez (le certificat par défaut est auto-signé : ne le décochez que dans un
   laboratoire). Appuyez sur **Tester la connexion** : cela doit réussir et n’écrit rien.
   Ensuite, sous *Réglages → Politique de réponse*, cochez *Autoriser les administrateurs à bloquer des appareils depuis DENIS*. Les quatre actions
   (blocage d’un appareil, blocage de flux, quarantaine, fin des sessions) sont validées et n’ont besoin d’aucun réglage de laboratoire.
4. **Essayez sur un appareil sans importance :** *Réagir → Bloquer l’appareil* pour un client de test derrière le FortiGate pendant 5 minutes. Le client doit
   perdre sa connexion, puis la retrouver à la fin (DENIS retire tout ce qu’il a créé). Cochez *Autoriser DENIS à créer des règles de refus*
   uniquement si vous voulez *Bloquer un flux*.

Si quelque chose échoue : HTTP 401/403 à la fin des sessions signifie que *System* n’est pas en lecture-écriture ou que l’hôte approuvé n’inclut pas le
serveur DENIS ; « sans effet » avec un blocage accepté signifie que la politique de refus n’est pas en premier ou que le trafic ne passe pas par ce
FortiGate (vérifiez les interfaces, le NAT et l’ordre des politiques) ; un blocage refusé avec « le groupe n’a aucun membre » signifie que
l’élément de remplacement manque dans `DENIS-BLOCK` (FortiOS ne conserve pas un groupe d’adresses vide).

### Ce qui se passe sur le FortiGate, dans l’ordre

* **Bloquer l’appareil** pour une durée : DENIS crée un objet d’adresse pour l’appareil (`denis-<tag>-<id>`, avec la marque DENIS
  dans son commentaire), l’ajoute à `DENIS-BLOCK`, met fin aux sessions ouvertes de l’appareil et relit le groupe. La politique de refus
  que vous avez créée rejette alors le trafic. La **levée** (ou la fin du délai) retire l’objet du groupe, le supprime
  et relit le groupe. Rien d’autre sur le FortiGate n’est touché.
* **Prolonger** ajoute du temps à ce qui reste ou fixe une nouvelle fin à partir de maintenant ([comment](../enforcement.md#réponses-actives)) ; cela demande votre mot de passe. La tâche d’expiration attend environ 30
  secondes après la fin, puis lève.
* **Bloquer un flux** (nécessite *Autoriser DENIS à créer des règles de refus sur ce pare-feu*) crée une politique de refus `denis-<tag>-<id>` pour une
  source, une destination, un protocole et un port en tête de la table, relit la table pour vérifier sa position, et la retire
  à la fin. Un flux saisi sans protocole ni port est bloqué pour **tous** les protocoles et ports entre les deux adresses ;
  le plan le dit.
* **Persistance :** les modifications par l’API REST sont écrites immédiatement dans la configuration du FortiGate ; DENIS retire ce qu’il a créé à
  la fin. Un objet que quelqu’un a retiré entre-temps est enregistré comme retiré ailleurs (utilisez **Vérifier maintenant**).

### Comportement connu à prévoir

* **La fin des sessions** est acceptée par le FortiGate avec *System: Read/Write* ; elle n’est pas annulée et l’appareil peut se reconnecter
  aussitôt. Une nouvelle politique de refus ou un nouveau membre de groupe ne coupe pas forcément les sessions déjà ouvertes, selon le réglage global
  `firewall-session-dirty` (par défaut `check-all`, qui les coupe) ; DENIS ne le modifie pas.
* Une seule modification à la fois sur un FortiGate : une seconde action attend jusqu’à deux minutes puis est refusée sans rien modifier.

## Ce que DENIS peut faire sur un FortiGate

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (groupe d’adresses) | Un objet d’adresse pour l’appareil, ajouté au groupe d’adresses que vous avez créé pour les blocages. Met fin aux sessions ouvertes de l’appareil. | Il ne crée ni ne modifie jamais la politique de refus qui utilise le groupe. |
| **Quarantaine** (groupe de quarantaine) | La même chose, dans un second groupe d’adresses que vous avez créé pour la quarantaine. | Il ne crée jamais de règle d’autorisation et ne modifie jamais vos politiques. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres politiques pour ce groupe (DHCP, DNS, NTP, un serveur de remédiation). DENIS ne les vérifie pas. |
| **Bloquer un flux** (règle de refus) | Une politique de refus `denis-<tag>-<id>` pour exactement une source, une destination, un protocole et un port, placée en tête de la table des politiques, plus des objets d’adresse à hôte unique (et un service personnalisé quand un port est donné) nommés d’après elle. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur ce pare-feu*. Refus uniquement : aucun chemin du code ne construit de règle allow, accept ou permit. Jamais `any` pour une interface ou une adresse, jamais un réseau ni un nom. |
| **Terminer les sessions** (effacement de sessions) | `firewall/session/close-multiple` pour l’adresse de l’appareil, une fois comme source et une fois comme destination : au plus deux appels, jamais un appel sans filtre. | Cela ne peut pas être annulé. L’appareil peut aussitôt ouvrir de nouvelles sessions. IPv4 uniquement. |
| Désactiver le port | Pas disponible : un pare-feu n’a pas de port d’accès que DENIS puisse couper. | |

Chaque objet que DENIS crée porte `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` dans son commentaire. Le texte que vous avez tapé comme motif n’est jamais envoyé au FortiGate. DENIS ne supprime que les objets qui portent sa propre étiquette de propriétaire. Un objet au nom de style DENIS qui ne porte pas l’étiquette n’est jamais touché, et l’action est refusée.

## Bloquer un domaine (4.5, Expérimental)

Étiquettes de preuve de cette section : **documenté** (dans les pages publiées du fournisseur), **meilleure estimation** (d’après le produit ou le code d’autrui, non vérifié dans une page publiée), **vérifié** (essayé sur du matériel réel, avec la date). **Rien dans cette section n’est vérifié** ; elle a été construite et essayée uniquement contre l’appareil simulé de DENIS, l’action est donc Expérimentale et exige les deux interrupteurs de laboratoire.

**Ce que DENIS écrit** (méthode `fqdn_group`) : un objet d’adresse `denis-<tag>-<id>` de type `fqdn` avec le nom (documenté : type d’adresse de pare-feu FortiOS « FQDN »), et avec *et en dessous* un second objet `denis-<tag>-<id>-w` de type `wildcard-fqdn` avec `*.name` (documenté : le type FQDN générique ; meilleure estimation qu’un objet générique ne correspond pas au nom nu, les deux sont donc créés). Les deux sont ajoutés au **groupe d’adresses de blocage de domaines** que vous créez vous-même et nommez dans les réglages du connecteur (*groupe d’adresses de blocage de domaines*). La levée les retire du groupe et supprime les objets. Chaque objet porte `DENIS managed; owner <tag>; ...` dans son commentaire ; un objet du même nom qui ne le porte pas n’est jamais touché et l’action est refusée.

**Ce que vous préparez d’abord :** le groupe (avec un membre de remplacement, FortiOS ne conserve aucun groupe vide) et **une politique de refus de votre cru qui utilise le groupe comme destination**, au-dessus de vos politiques d’autorisation. Un blocage « ne fait rien » si cette politique manque ou se trouve sous une autorisation : cela ne dépend pas de DENIS, comme pour les autres groupes. Le groupe doit être différent du groupe de blocage et du groupe de quarantaine (ils sont utilisés comme source).

**Les adresses vers lesquelles le nom se résout.** FortiOS transforme un objet FQDN en les adresses vers lesquelles le nom se résout, et la politique de refus bloque alors ces adresses pour tout ce qui se trouve derrière le pare-feu. Le plan résout le nom maintenant et **refuse** le blocage quand une réponse est une adresse que DENIS ne bloque jamais (privée, interne ou spéciale, une adresse ou un réseau protégé, l’adresse de DENIS, de la session de l’administrateur ou du pare-feu, ou un résolveur DNS), en listant les adresses. **Avertissement :** les adresses peuvent changer après l’application du blocage, et FortiOS suit le nom, pas la vérification de DENIS : un nom qui se résout plus tard vers une adresse interne bloquerait cette adresse. Depuis la 4.6.2, un nom que DENIS ne peut pas résoudre lors de la planification ou de l’application est refusé, et la vérification horaire de DENIS résout de nouveau les noms des blocages de noms actifs : un blocage dont le nom se résout désormais vers une telle adresse est annoncé (une fois par ensemble d’adresses) et reste en vigueur jusqu’à ce qu’une personne le lève, quel qu’en soit l’auteur (voir [Blocage par nom de domaine](../enforcement.md#blocage-par-nom-de-domaine-45-expérimental)). Tant qu’il n’est pas levé, le pare-feu suit le nom, n’utilisez donc le blocage de nom que pour des noms dont vous attendez qu’ils restent sur des adresses publiques.

**Ce que cela fait :** tous les appareils derrière ce FortiGate sont empêchés d’atteindre le nom, pas seulement l’appareil qui l’a visité. Le plan le dit.

**Ce que cela ne fait pas :** FortiOS résout le nom lui-même, un appareil qui le résout ailleurs (DoH/DoT) ou se connecte par adresse peut donc passer (meilleure estimation). Il ne met fin à aucune session ouverte. La résolution IPv4 et IPv6 est celle de FortiOS (non essayée). Une adresse web avec un chemin n’est pas proposée ici (pas d’objet URL).

**Ce que nous avons essayé :** le faux FortiGate des tests de DENIS : création et réutilisation des objets, ajout au groupe, relecture, levée, expiration, un objet étranger sous le nom (refusé), le dernier membre (refusé), retrait d’orphelin, un groupe manquant et un groupe vide (refusés). Rien sur un vrai FortiGate.

## Configuration

1. **Groupe de blocage.** Dans FortiOS, créez un groupe d’adresses pour les blocages de DENIS (*Policy & Objects → Addresses*) et une **politique de refus** qui l’utilise comme source, en tête de la table des politiques. FortiOS ne conserve pas un groupe d’adresses sans membre, mettez donc une adresse de remplacement dans le groupe (par exemple un objet d’adresse pour `192.0.2.255/32`, une adresse de documentation qui n’est jamais routée). DENIS refuse d’utiliser un groupe qui n’a aucun membre et le dit.
2. **Groupe de quarantaine (facultatif).** Créez un second groupe d’adresses, toujours avec un membre de remplacement, et **vos propres politiques** pour lui : autorisez ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et refusez le reste. DENIS ne les crée jamais. Saisissez le nom du groupe dans *Nom du groupe d’adresses de quarantaine*. Laissez-le vide pour désactiver la quarantaine.
3. **Utilisateur d’API.** Créez-le comme dans la configuration rapide ci-dessus (*System → Administrators → REST API Admin*, ou les commandes CLI qui s’y trouvent) : un profil d’administrateur avec *System* en lecture-écriture (nécessaire pour mettre fin aux sessions sur FortiOS 7.2.3), politiques, adresses et services *Firewall* en lecture-écriture, *Network* en lecture, tout le reste sur *None*, et des hôtes approuvés limités à la machine DENIS. Générez son jeton.
4. **VDOM.** Si les VDOM sont activés, nommez celui qui contient les groupes ; sinon, laissez vide.
5. *Réseau → Équipements* → **+ Ajouter un connecteur…** → **Fortinet FortiGate (groupe d’adresses)** : URL de base, VDOM, Nom du groupe d’adresses de blocage, Jeton d’API, *Ne jamais bloquer ces adresses IP* (DENIS lui-même, la passerelle, le FortiGate) et, en option, le Nom du groupe d’adresses de quarantaine.
6. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des politiques sur ce FortiGate. C’est désactivé par défaut, et DENIS ne créera aucune politique tant que c’est désactivé ; une politique créée auparavant est quand même retirée à la levée de son action. Une mauvaise règle de refus peut couper du trafic.

## Exemple de politiques de quarantaine

DENIS ne fait que déplacer un appareil dans le groupe d’adresses de quarantaine ; les politiques de ce groupe sont les vôtres. Voici ce qui a fonctionné sur
le FortiGate 40F (adaptez les noms d’interfaces `lan` et `wan` et l’adresse du membre ; le membre est un élément de remplacement qui garde
le groupe non vide, comme pour le groupe de blocage) :

```
config firewall address
    edit "denis-q-placeholder"
        set subnet 192.0.2.254 255.255.255.255
    next
end
config firewall addrgrp
    edit "DENIS-QUARANTINE"
        set member "denis-q-placeholder"
    next
end
config firewall policy
    edit 0
        set name "DENIS-Q-allow"
        set srcintf "lan"
        set dstintf "wan"
        set srcaddr "DENIS-QUARANTINE"
        set dstaddr "all"
        set action accept
        set schedule "always"
        set service "DNS" "NTP" "PING"
        set nat enable
    next
    edit 0
        set name "DENIS-Q-deny"
        set srcintf "lan"
        set dstintf "any"
        set srcaddr "DENIS-QUARANTINE"
        set dstaddr "all"
        set action deny
        set schedule "always"
        set service "ALL"
    next
end
```

Les deux politiques doivent se trouver **au-dessus** de vos politiques d’autorisation normales (utilisez *move* dans la CLI ou faites-les glisser dans *Policy & Objects →
Firewall Policy*), avec `DENIS-Q-allow` en premier et `DENIS-Q-deny` juste après. Si le serveur DNS est sur un autre réseau
que l’appareil en quarantaine atteint à travers le FortiGate (par exemple un serveur de laboratoire), il peut avoir besoin de sa propre politique d’autorisation
sans NAT. Saisissez `DENIS-QUARANTINE` comme *Nom du groupe d’adresses de quarantaine*.

## Comment un blocage de flux trouve ses interfaces

Une politique FortiOS a besoin d’une interface source et d’une interface destination. DENIS n’utilise jamais `any` : il n’est pas vérifié que votre version de FortiOS accepte `any` à cet endroit, DENIS recherche donc plutôt l’interface de chaque adresse. Il cherche d’abord le réseau directement connecté (le plus précis) parmi les interfaces du FortiGate, puis interroge la table de routage (`monitor/router/lookup`). Si une interface est membre d’une zone, la politique nomme la zone. Si DENIS ne peut pas le dire, ou si les deux adresses sont derrière la même interface, il refuse et dit pourquoi. Un refus est une réponse normale, pas une erreur.

## Ce qui est vérifié

**Sur un vrai FortiGate 40F (FortiOS 7.2.3) :** le blocage d’un appareil avec relecture, la levée (à la main en 3 s), l’expiration après 5 minutes, la prolongation du temps, un blocage de flux avec relecture et trafic réel arrêté (un client vers une adresse publique sur le port 443 ; effet et levée immédiats), la fin des sessions (acceptée avec *System: Read/Write* ; un canal SSH actif a été coupé en 1 à 2 s), la quarantaine par le groupe d’adresses de quarantaine (mise en place aussitôt et relue, accès web bloqué, levée automatique après 5 minutes avec retour du trafic en moins de 1 s), et un nettoyage qui n’a rien laissé sur l’appareil. Le premier passage en laboratoire a aussi passé les refus de cibles protégées. **Non montré :** IPv6, haute disponibilité, mode VDOM, réponses perdues, comportement au redémarrage et en modification concurrente, maintien de 24 heures et cycles répétés. Résultat : les quatre actions sont validées action par action (décision du propriétaire, 4.2 et 2026-10-21).

**Dans les tests de DENIS, contre un FortiGate simulé :** la création, la recherche par nom, le déplacement et la suppression de la politique, des objets d’adresse et du service ; le déplacement en quarantaine et la restauration ; la fin des sessions ; les réponses perdues (l’action est *non confirmée* et peut toujours être levée) ; une étape refusée après des étapes antérieures (compensée, rien de laissé derrière, ou *partielle* et toujours levable) ; les refus liés à l’activation volontaire et aux interrupteurs de laboratoire ; les orphelins trouvés par l’étiquette de propriétaire et retirés uniquement quand ils la portent.

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* `PUT cmdb/firewall/policy/<id>?action=move&before=<id>` place une politique en tête, et une nouvelle politique reçoit le prochain identifiant libre. DENIS vérifie la position après le déplacement et retire la politique si elle n’a pas atterri en tête.
* `GET monitor/router/lookup?destination=<ip>` répond avec l’interface dans `results.interface`.
* Les membres de zone sont listés dans `cmdb/system/zone` sous `interface[].interface-name`, et un membre de zone doit être référencé par sa zone.
* Les services prédéfinis `ALL`, `ALL_TCP`, `ALL_UDP` et `ALL_ICMP` existent.
* FortiOS ne conserve pas un groupe d’adresses sans membre (un élément de remplacement est donc nécessaire). DENIS ne retire pas sa propre entrée si elle est le seul membre et vous demande d’ajouter un élément de remplacement.
* `firewall/session/close-multiple` avec les paramètres de requête `saddr` ou `daddr` ferme les sessions de cette adresse.
* Le fait que les sessions déjà ouvertes soient coupées par une nouvelle politique de refus dépend du réglage global `firewall-session-dirty` (par défaut `check-all`). DENIS ne le modifie pas.
* FortiOS compare l’adresse source d’origine (avant le NAT source). Une destination derrière une IP virtuelle est reconnue par l’IP virtuelle.
* Les champs `comments` de politique et `comment` d’adresse acceptent la marque de 255 caractères.

**Ce que rapporte Terminer les sessions.** DENIS dit ce que FortiOS a répondu, et seulement cela :

* **Terminé** signifie que FortiOS a *accepté* la requête (`status: success`) pour au moins un sens et n’en a refusé
  aucun (l’autre sens n’avait peut-être rien à fermer). Ce n’est pas une vérification indépendante que toutes les
  sessions ouvertes se sont terminées ; DENIS ne lit pas la table des sessions ensuite.
* **Terminé, rien d’ouvert** : FortiOS a répondu pour les deux sens qu’aucune session ne correspondait (seule une réponse qui le dit
  est lue ainsi). Rien n’a été fermé parce que rien n’était ouvert ; le message le dit, et depuis la 4.2 cela ne compte pas
  dans la limite horaire (avant la 4.2, c’était signalé comme échoué et compté).
* **Échec** avec « HTTP 401 or 403 » : le jeton d’API est erroné ou expiré, l’hôte approuvé n’inclut pas le serveur
  DENIS, ou le profil d’administrateur n’a pas *System* en lecture-écriture. « HTTP 424 » : le filtre de session était absent ou non
  accepté. Rien n’a été fermé dans les deux cas.
* **Non confirmé** quand FortiOS a accepté un sens mais pas l’autre (le message nomme les deux), ou n’a donné aucune réponse
  utilisable (pas de connexion, un délai dépassé, une erreur serveur inexpliquée, ou un code de succès sans confirmation) : des sessions
  ont peut-être été fermées, ou peut-être pas. Vérifiez sur le FortiGate (*Dashboard → FortiView Sessions*, ou
  `diagnose sys session filter src <ip>` et `diagnose sys session list`).

La même requête est envoyée quand un *Bloquer l’appareil* est appliqué ; dans ce cas, sa réponse est enregistrée comme une note dans les
étapes de l’action et ne change jamais le résultat du blocage lui-même.

## Limites

* IPv4 uniquement. FortiOS garde les objets IPv6 sur des points de terminaison distincts que DENIS n’utilise pas.
* Le trafic entre deux appareils du même sous-réseau ne passe pas par le pare-feu, et aucune règle sur celui-ci ne l’arrête.
* La politique est placée uniquement en tête de table. Aucun autre point d’ancrage n’est proposé.
* Une politique de refus pour un flux dans les deux sens représente deux politiques (`denis-<tag>-<id>` et `denis-<tag>-<id>-r`).
* Une seule modification à la fois sur un FortiGate (4.1.2) : un blocage, une levée ou le retrait d’un orphelin retient le pare-feu pour toute
  son exécution ; un autre attend jusqu’à deux minutes puis est refusé sans rien modifier. La fin des sessions
  ne le retient pas.

## Où il est branché (4.4)

Avec **Lire ce que ce pare-feu gère (lecture seule)** coché (il l’est pour un nouveau connecteur ; un connecteur créé avant la 4.4 reste désactivé tant que vous ne le cochez pas), DENIS lit les unités FortiAP et FortiSwitch que ce FortiGate gère et les clients Wi-Fi de ses FortiAP. La carte dessine alors une unité gérée sous le FortiGate, avec l’interface que le FortiGate nomme, au lieu de la laisser flotter, et la page d’un client Wi-Fi dit sur quel FortiAP il est, le SSID et le signal. DENIS n’envoie que des requêtes `GET`, avec le même jeton d’API, la même adresse, le même VDOM et le même réglage de certificat que le reste de ce connecteur. Un profil d’administrateur en lecture seule (accès en lecture à Wireless, Switch controller et System) suffit. Chaque affirmation sur FortiOS ci-dessous porte une étiquette :

* **documenté** (vérifié le 2026-11-02) : l’objet de configuration de commutateur `GET /api/v2/cmdb/switch-controller/managed-switch` et ses champs `switch-id`, `name`, `sn` et `fsw-wan1-peer` (l’interface FortiGate par laquelle le commutateur est attaché), ainsi que l’enveloppe de réponse avec `results`. La référence de réponses propre à Fortinet pour les appels de surveillance se trouve derrière une connexion développeur Fortinet qui n’était pas disponible.
* **meilleure estimation** (d’après des retours de terrain, **non vérifié**) : les appels de surveillance `GET /api/v2/monitor/wifi/managed_ap` (`wtp_id`, `name`, `connecting_from`, `connecting_interface`, `mesh_uplink`), `GET /api/v2/monitor/switch-controller/managed-switch/status` (`serial`, `name`, `connecting_from`, `fgt_peer_port_name`, `peer_device_name`, `peer_port_name`) et `GET /api/v2/monitor/wifi/client` (`mac`, `ip`, `ssid`, `wtp_id`, `wtp_name`, `signal`, `vlan`), et le fait que l’interface d’un FortiAP est nommée par `connecting_interface`.
* **vérifié** : rien pour l’instant. Aucun FortiGate n’a répondu à ces appels pour DENIS.

Ce que la carte montre, et ce qu’elle ne montre pas :

* Une unité n’est dessinée sous le FortiGate que lorsque la réponse lui nomme une interface. Un FortiSwitch dont la réponse nomme un autre commutateur géré comme pair est dessiné sous ce commutateur, avec le port du pair. Un FortiAP qui dit être sur une liaison maillée n’est dessiné sous rien (son point d’accès parent n’est pas nommé).
* La réponse nomme l’interface par laquelle une unité se connecte, pas le câble qui est derrière : un FortiAP branché sur un FortiSwitch est encore dessiné sous le FortiGate jusqu’à ce que DENIS apprenne le port depuis le commutateur lui-même : quand ce FortiSwitch est aussi l’un des commutateurs que DENIS lit par SNMP, le port est renseigné par la [jonction des ports](../switches.md#jonction-des-ports--le-port-dun-point-daccès-ou-dun-commutateur-quun-contrôleur-na-pas-nommé) (la ligne dit alors *port appris de ... par LLDP* ou *par la table MAC*) ; sinon la ligne dit *signalé par le contrôleur*.
* Les clients filaires derrière un FortiSwitch ne sont pas lus dans cette version. Si l’une des trois listes n’obtient pas de réponse, ce qui a reçu une réponse est affiché et la lecture compte comme partielle.
* L’adresse matérielle propre du FortiGate n’est pas connue, c’est donc la boîte du connecteur sur la carte sous laquelle pendent les unités.

## Identifiants

Le jeton d’API n’est stocké que dans le magasin de secrets chiffré (`nac.fortigate.api_token`) et envoyé sous la forme `Authorization: Bearer <token>`. Il n’est jamais écrit dans le registre, le journal d’audit ou une notification.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner et rien ne change pour elles : le même groupe de blocage, les mêmes objets d’adresse (`denis-block-<ip>`), les mêmes lignes de registre. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Les enregistrements des nouvelles actions sont levés par la liste des actions.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom du groupe d’adresses de quarantaine (facultatif)** : le groupe d’adresses que vous avez créé pour la quarantaine. DENIS y déplace un appareil et l’en retire, et rien d’autre : ce que le groupe peut atteindre est décidé par vos propres politiques sur le FortiGate. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver la quarantaine sur ce FortiGate.
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer une politique de refus par blocage de flux sur ce FortiGate, en tête de la table des politiques, nommée denis-... et marquée DENIS managed, et la supprimer quand l’action se termine. Il ne crée jamais de règle d’autorisation et n’utilise jamais n’importe quelle interface ni n’importe quelle adresse. Une mauvaise règle de refus peut couper du trafic : n’activez ceci que si vous l’acceptez.
- **Me prévenir quand des parties surveillées de sa configuration changent (Expérimental)** : désactivé par défaut. Lecture seule : toutes les 15 minutes, DENIS lit la marque `revision` de 16 parties de la configuration (politiques, adresses, services, interfaces, routes, VPN IPsec, DHCP, utilisateurs, administrateurs, paramètres système) avec le même jeton d’API et dit quand l’une d’elles a changé, jamais ce qui a changé. Une modification dans toute autre partie n’est pas vue. Voir [Modifications de configuration](../config-changes.md#fortigate--une-surveillance-partielle).

## 4.5.0 : vérifications et levées

* **Le VDOM est enregistré** dans l’enregistrement de l’action (`vdom`) ; sa levée et sa relecture vont vers ce VDOM même après un changement
  du réglage VDOM du connecteur. Une action faite avant la 4.5.0 utilise le réglage d’aujourd’hui, comme avant.
* **Une politique de refus que quelqu’un a déplacée** sous une politique d’autorisation, désactivée ou modifiée garde l’action active avec un avis
  (« La politique de DENIS ... est toujours sur le FortiGate, mais n’est plus en tête ... ») ; la levée la retire. Seule une politique qui
  a disparu clôt l’action.
* Une levée de flux qui ne peut pas supprimer ou lire ses objets de service ou d’adresse les liste aussitôt comme laissés derrière.

## 4.10.1 : objets modifiés

* **L’objet de DENIS encore dans le groupe avec une autre adresse ou un autre type, ou l’un des deux objets d’un
  blocage par nom retiré, est un écart :** l’action reste ouverte avec un avis. Seul un groupe qui ne contient aucun
  des objets de l’action la ferme.
* Un blocage de flux qui a perdu une de ses deux politiques est aussi un écart, pas « impossible à dire ». De même un blocage dont les objets d’adresse ou
  le service ne contiennent plus les deux adresses et le port.
* **Une copie n’est pas touchée.** Une copie de la politique de DENIS sous un autre nom n’est pas supprimée tant que celle de DENIS est là, ni
  après que la levée l’a supprimée. L’autre n’est prise pour la politique renommée que quand le nom de DENIS manque.
* **Un objet renommé est trouvé par le marqueur de DENIS.** Quand la politique ou l’objet d’adresse créé par DENIS a
  été renommé sur le FortiGate, la vérification régulière montre un écart et la levée le retire sous le nom qu’il a
  maintenant. Que FortiOS montre le nouveau nom dans le groupe est documenté, pas vérifié.

<!-- source-sha256: 15ca4a6d9c364820910c7b0d378134603b9193d33df34dbd2bdbac8625bd5a16 -->
