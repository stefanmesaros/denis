# Application des mesures : RADIUS Change of Authorization / Disconnect, RFC 5176 (CoA)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/radius_coa.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir des RFC 2865, 2866, 2869 et 5176 et vérifié contre un faux équipement d’accès sur UDP dans les propres tests de DENIS. Cela n’a jamais été exécuté contre un vrai contrôleur sans fil, commutateur, Cisco ISE, Aruba ClearPass ni FreeRADIUS. Rien ici n’est listé comme validé sur du matériel.

Usage en laboratoire : mettre fin à une session (l’action de ce connecteur d’avant la 4.1) n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. C’est le « blocage » d’avant la 4.1 sous un nouveau nom, le second interrupteur pour les nouvelles actions n’est donc pas nécessaire. La levée fonctionne toujours. *Terminer cette connexion au réseau* est une action nouvelle, elle exige donc **les deux** interrupteurs : celui-là et *Autoriser les actions expérimentales (usage en laboratoire)*.

En plus des refus propres à ce connecteur, toute action passant par lui passe par les gardes communs de DENIS avant que quoi que ce soit soit envoyé : les adresses de boucle locale, non spécifiées, de diffusion et de multidiffusion, DENIS lui-même, la passerelle, et une adresse ou un MAC figurant dans une alerte `arp_conflict` ouverte sont refusés, et une liste que DENIS ne peut pas lire fait refuser l’action.

**Un protocole, pas un fournisseur.** DENIS parle à ce qui a déjà authentifié la session : un contrôleur sans fil, un commutateur derrière RADIUS, Cisco ISE, Aruba ClearPass, FreeRADIUS, ou tout autre élément qui met en œuvre la RFC 5176.

## Ce que fait chaque action, et ce qu’elle ne fait pas

| Action | Ce que DENIS fait | Ce qu’il ne fait pas |
|---|---|---|
| **Terminer les sessions** (`radius_disconnect`) | Envoie une **Disconnect-Request** par UDP à l’équipement d’accès qui a authentifié la session, et lit sa réponse. | Il met fin à **une seule session** et ne laisse rien sur l’équipement. L’appareil peut aussitôt se reconnecter, et ce que la politique propre de l’équipement d’accès lui accorde alors n’est pas décidé par DENIS. **Ce n’est pas un blocage.** |
| **Terminer cette connexion au réseau** (`radius_disconnect_session`, depuis la 4.10.0) | Envoie une **Disconnect-Request** pour **une connexion enregistrée** de l’appareil ([Comptabilité RADIUS](../radius-accounting.md)) puis attend l’enregistrement de fin propre à l’équipement d’accès. Voir [ci-dessous](#terminer-cette-connexion-au-réseau--une-session-enregistrée). | Comme ci-dessus : une session, rien ne reste sur l’équipement, pas un blocage. Jamais automatique : aucune règle ni Autopilot ne l’utilise. |
| Bloquer l’appareil | **Non pris en charge.** Un Disconnect RADIUS met fin à une session. Ce n’est pas un blocage. | |
| Bloquer une connexion | **Non pris en charge.** RADIUS ne peut pas filtrer du trafic. | |
| Quarantaine | **Non pris en charge.** Une quarantaine par CoA est appliquée de nouveau par le serveur RADIUS à la prochaine connexion. La vraie quarantaine relève de votre serveur de politiques (ISE, ClearPass, FreeRADIUS). | |
| Désactiver le port | **Non pris en charge.** RADIUS ne commande aucun port de commutateur. | |

**La CoA-Request de la RFC 5176 n’est pas construite.** Elle modifie les attributs d’une session sans y mettre fin, par exemple pour la déplacer dans un VLAN de quarantaine. Les attributs qui le font sont propres à chaque fournisseur (`Filter-Id` et paires AV de Cisco, VSA d’Aruba et de HPE), ils exigent une ACL ou un VLAN qui existe déjà sur l’équipement d’accès, et le serveur RADIUS applique de nouveau sa propre politique à l’authentification suivante. La construire ici mettrait le connecteur d’un fournisseur sous une étiquette « un protocole, pas un fournisseur ». Si vous en avez besoin, elle a sa place dans son propre connecteur fournisseur, ou dans votre serveur de politiques.

### Il n’y a rien à annuler

Un Disconnect n’a pas d’annulation et ne laisse aucun état sur l’équipement. Donc :

* sa **durabilité est nulle** : rien ne reste sur l’équipement ;
* l’enregistrement est fermé comme **terminé** dès que l’équipement d’accès accuse réception (Disconnect-ACK) ; il n’y a pas d’heure de fin et rien à faire pour la tâche d’expiration ;
* une **levée n’envoie rien** et n’a rien à restaurer. Sur la voie d’action, une action terminée ne peut pas être levée (« non active »). L’ancienne requête *Débloquer* a été retirée en 4.9.0 (`410 retired`) ; un enregistrement de l’ancienne route est fermé avec *Résolu à la main…*, qui n’envoie pas non plus de paquet.

## Terminer cette connexion au réseau : une session enregistrée

**Expérimental, jamais exécuté contre du matériel réel.** Avec la [comptabilité RADIUS](../radius-accounting.md), DENIS sait quelle session un appareil a sur un équipement d’accès. Le bouton **Terminer cette connexion au réseau…** à côté d’une connexion en cours dans la fenêtre de l’appareil (*Connexions réseau*) ouvre le plan habituel pour exactement cette session. Le bouton n’est montré que quand tout ce qui suit est vrai et que vous pouvez le faire.

**Quand DENIS refuse (et n’envoie rien).** La vérification s’exécute dans le plan, de nouveau à l’application, et une fois encore dans la même étape qui marque la session juste avant le paquet :

| Code | Signification |
|---|---|
| `session_not_current` | La connexion est terminée, ou l’équipement d’accès ne l’a pas signalée dans sa fenêtre de temps ; ou le récepteur est désactivé ou la source a été retirée. |
| `session_unclear` | Ses enregistrements se contredisent (par exemple un enregistrement Interim d’un autre appareil sous le même numéro). |
| `session_not_this_device` | Elle n’est pas liée par son adresse matérielle à exactement ce seul appareil. |
| `session_incomplete` | L’équipement d’accès n’a pas envoyé de numéro de session ni de Calling-Station-Id que DENIS détient exactement tels qu’envoyés. |
| `nas_mismatch` | L’adresse NAS du connecteur n’est pas l’équipement d’accès qui a signalé la connexion. Derrière un relais (par exemple FreeRADIUS), c’est le NAS-IP-Address de l’enregistrement qui compte, pas le relais. |
| `session_changed` | Depuis le plan, elle est devenue une autre session : un autre numéro, utilisateur, appareil ou équipement d’accès. |
| `disconnect_pending` | DENIS a déjà demandé la fin de cette connexion et cette action est encore ouverte. |
| `protected_connector` | Son adresse matérielle, son nom d’utilisateur, son adresse ou son numéro de session figure dans la liste du connecteur des cibles à ne jamais déconnecter. |
| `session_needed`, `session_value`, `session_unreadable` | La requête ne nomme aucune session, ou apporte une valeur tapée ; ou DENIS n’a pas pu lire ses propres enregistrements. |

Les gardes communs de DENIS (la passerelle, DENIS lui-même, la liste « Ne pas toucher », etc.) s’appliquent comme pour toute action.

**Ce qui est envoyé.** Acct-Session-Id et Calling-Station-Id exactement tels que l’équipement d’accès les a écrits, NAS-IP-Address quand l’enregistrement en a une en IPv4, Event-Timestamp, et un Message-Authenticator signé. Deux cases dans les réglages du connecteur, toutes deux désactivées par défaut, ajoutent l’*audit-session-id* de Cisco et le User-Name. L’équipement d’accès doit trouver une session qui correspond à tous (documenté : RFC 5176 section 3). Le plan liste les attributs ; il dit qu’un User-Name est envoyé, jamais lequel.

**Un accusé de réception n’est pas une preuve.** Après un Disconnect-ACK, DENIS attend jusqu’à 10 secondes l’un de ces éléments, et eux seuls rendent l’action **terminée** :

* l’enregistrement Stop propre à l’équipement d’accès pour cette session, à la requête ou après elle (5 secondes de différence d’horloge sont tolérées ; jusqu’à 5 minutes quand DENIS a reçu l’enregistrement après la requête) ;
* un enregistrement Start d’une nouvelle session de la même adresse matérielle sur le même équipement d’accès après la requête.

Sinon l’action est **non confirmée** : « L’équipement d’accès a accusé réception de la demande, mais n’a pas encore signalé la fin de la session. » Quand l’enregistrement arrive plus tard, l’action devient terminée d’elle-même. Si l’équipement d’accès continue à signaler la session, l’action le dit. Après 10 minutes sans preuve, l’enregistrement se ferme comme jamais confirmé. Un Disconnect-NAK est un **échec**, un silence ou une réponse non authentique est **non confirmé** ; les nouvelles tentatives et les réponses sont les mêmes que ci-dessous. Une session qui est seulement devenue silencieuse, un équipement d’accès qui a redémarré, ou une session que DENIS lui-même a fermée comme expirée ne prouvent rien. Si l’horloge de l’équipement d’accès retarde de plus de 5 secondes, une nouvelle connexion seule ne compte pas comme preuve, et l’action peut rester non confirmée : gardez NTP activé.

**Une levée n’envoie rien** et ferme l’enregistrement ; la connexion peut alors être retentée.

**Confidentialité.** Le nom d’utilisateur de la session est écrit dans l’entrée du journal d’audit de la requête (`nac.radius_coa.session_disconnect`) et nulle part ailleurs : ni dans le plan, ni dans l’enregistrement de l’action, ni dans ses étapes, ni dans une notification.

## L’autre méthode n’a pas de données de session, le plan dit donc ce qu’elle envoie

*Terminer les sessions* (`radius_disconnect`) **n’utilise aucune donnée de session RADIUS**, même quand DENIS reçoit la comptabilité. Une Disconnect-Request doit nommer la session par un attribut que l’équipement d’accès a enregistré, DENIS la nomme donc par **un seul attribut**, celui défini dans le connecteur comme *attribut de session* :

| Attribut de session | Envoyé comme | D’où DENIS tire la valeur |
|---|---|---|
| `calling_station_id` | Calling-Station-Id (31) | l’**adresse MAC** de l’appareil, écrite au format défini dans *Format de l’adresse MAC dans Calling-Station-Id* (`dash_upper` `AA-BB-CC-DD-EE-FF` par défaut, `dash_lower`, `colon_upper`, `colon_lower`, `dot_lower` `aabb.ccdd.eeff`, `plain_lower`). Utilisez le format que votre équipement d’accès enregistre ; il compare l’attribut tel qu’il l’a stocké. |
| `framed_ip_address` | Framed-IP-Address (8) | l’**adresse IPv4** de l’appareil |
| `user_name` | User-Name (1) | **vous la tapez** (DENIS ne connaît aucun nom d’utilisateur pour un appareil) |
| `acct_session_id` | Acct-Session-Id (44) | **vous la tapez** (DENIS ne connaît aucune session de comptabilité) |

* Une valeur tapée est le `params.value` de l’action (API) et est envoyée exactement telle que tapée. Sans elle, `user_name` et `acct_session_id` sont **refusés avec le motif**, et rien n’est envoyé. Pour `calling_station_id` et `framed_ip_address`, une action depuis un appareil n’a besoin d’aucune valeur tapée.
* Chaque paquet porte aussi **NAS-IP-Address** (uniquement quand le connecteur en définit une) et un **Message-Authenticator** signé avec le secret partagé. Rien d’autre.
* Le **plan** liste exactement ceci : la Disconnect-Request, l’adresse et le port de l’équipement d’accès, l’attribut et sa valeur, le NAS-IP-Address, le nombre de tentatives et l’attente, et le fait qu’il ne reste rien à annuler. Le secret partagé n’est jamais montré.
* Un équipement d’accès qui ne détient aucune session avec cette valeur répond par un Disconnect-NAK (`Session Context Not Found`, 503) : l’action **échoue** alors avec cette cause et rien n’a changé.

## Nouvelles tentatives et réponses

Un envoi UDP, puis au plus **5** nouvelles tentatives du **même** paquet (le même Identifier : une retransmission, pas une nouvelle requête), chacune attendant au plus **30 secondes** (les réglages : *Tentatives* de 0 à 5, *Délai* de 100 à 30000 ms). L’attente est bornée et jamais illimitée.

* **Disconnect-ACK** : la session a été terminée. Terminé.
* **Disconnect-NAK** : l’équipement d’accès a refusé. Échec, avec son Error-Cause dans le message. Pas de nouvelle tentative. Depuis la 4.5, un
  NAK avec Error-Cause 503 (Session Context Not Found) qui répond à une copie **renvoyée** est **non confirmé**, et non un échec : la
  première copie a peut-être mis fin à la session et sa réponse a été perdue.
* **Réponses signées** (depuis la 4.1.3) : quand une réponse porte un Message-Authenticator, il doit correspondre au secret partagé, sinon la réponse compte comme non authentique (**non confirmé**). Une réponse **sans** lui est acceptée sur son seul Response Authenticator, parce que de nombreux équipements d’accès ne signent pas leurs réponses ; la vérification de signature ne protège donc que contre une réponse signée falsifiée. Si votre équipement d’accès signe chaque réponse, cochez **Exiger une réponse signée (Message-Authenticator)** : une réponse non signée est alors aussi traitée comme non authentique. Depuis la 4.1.4, DENIS se souvient en outre, par connecteur, que l’équipement a signé une réponse : à partir de là une réponse non signée compte comme non authentique sans aucune case à cocher, de sorte que personne sur le chemin ne peut en glisser une non signée. Un équipement qui ne signe jamais continue de fonctionner comme avant. Si un équipement a réellement cessé de signer (nouveau micrologiciel, autre appareil à la même adresse), cochez **Mon équipement d’accès ne signe plus ses réponses** : les réponses non signées sont de nouveau acceptées.
* **Aucune réponse exploitable après toutes les tentatives**, ou une réponse dont l’authentificateur ne correspond pas au secret : **non confirmé**. DENIS ne sait pas si l’équipement d’accès a agi. Une réponse qui échoue à la vérification de l’authentificateur n’est pas lue et n’est pas retentée (cela signifie un mauvais secret, ou une réponse qui ne vient pas de l’équipement configuré).
* Rien n’est envoyé quand le plan est refusé, quand un interrupteur de laboratoire est désactivé, ou quand la valeur de session manque.

**Chaque copie demande d’abord à la barrière (4.6.0).** Le premier paquet et chaque retransmission ne partent qu’avec
un ticket du permis de la barrière pour cette action, et le ticket redemande, juste avant la copie, si ce DENIS est
toujours celui autorisé à agir (le bail de haute disponibilité). S’il ne l’est pas, rien n’est envoyé : avant la
première copie, l’action échoue avec « DENIS n’a rien envoyé à l’équipement » ; entre deux copies, elle s’arrête et
est **non confirmée**, parce que la première copie a peut-être mis fin à la session. Cela ne change rien d’autre : le
même paquet, les mêmes tentatives, les mêmes réponses (documenté ; vérifié par des tests contre l’équipement d’accès
simulé et par des analyses du code source, pas sur du matériel réel).

## Configuration

1. Sur l’équipement d’accès, activez l’**autorisation dynamique RFC 5176** (CoA / Disconnect) pour l’adresse de DENIS, et notez son port d’écoute (UDP 3799, ou 1700 sur certains) et le **secret partagé** que DENIS doit utiliser. L’équipement d’accès doit accepter les Disconnect-Requests de DENIS **[verify selon le fournisseur]**.
2. Décidez quel attribut identifie une session sur votre équipement d’accès : **User-Name**, **Calling-Station-Id** (une adresse MAC sur la plupart), **Acct-Session-Id** (le plus précis, mais DENIS ne le connaît pas) ou **Framed-IP-Address**. Préférez `calling_station_id` ou `framed_ip_address` : DENIS peut les tirer d’un appareil.
3. *Réseau → Équipements* → **RADIUS CoA** → **Ajouter** : l’**adresse du NAS** (une adresse IP simple, pas de nom d’hôte), le **port**, un **NAS-IP-Address** facultatif, le **secret partagé** (un secret scellé), l’**attribut de session**, le **format de l’adresse MAC**, les cibles à ne jamais déconnecter (DENIS lui-même, vos appareils de gestion ; les MAC sont comparés quel que soit leur séparateur), un **délai** et un **nombre de tentatives**, et si chaque réponse doit être signée.

## Orphelins et secret

Un Disconnect ne crée aucun objet sur l’équipement d’accès, il n’y a donc rien à lister ni à retirer. Le **secret partagé** est lu dans le magasin de secrets chiffré pour cette seule action et n’est jamais écrit dans le registre, le journal d’audit, une étape ou une notification.

## Ce qui est vérifié

Uniquement contre le faux équipement d’accès de `src/nac_radius_coa/orch_tests.rs` (et les tests d’authentificateur de `src/nac_radius_coa.rs`, qui vérifient le HMAC-MD5 de la RFC 2202 et un Request et un Response Authenticator dérivés à la main) : le Calling-Station-Id dans tous les formats, le Framed-IP-Address, les User-Name et Acct-Session-Id tapés ; le refus quand DENIS n’a aucune valeur pour l’attribut, pour un appareil sans MAC ou sans adresse IPv4, et pour une valeur protégée ; l’énoncé par le plan de ce qui est envoyé ; un NAK avec sa cause, le silence après les tentatives identiques bornées, un premier paquet perdu répété, une réponse avec le mauvais secret ; une levée qui n’envoie rien ; le secret dans aucune ligne, étape ou entrée d’audit ; les refus de laboratoire qui n’envoient aucun paquet ; chaque action non prise en charge refusée avec zéro paquet ; seules des Disconnect-Requests sont jamais construites. **Non vérifié sur un vrai équipement d’accès.**

*Terminer cette connexion au réseau* (`src/nac_radius_coa/session_tests.rs`, `src/radius/target_tests.rs`, `src/radius/confirm_tests.rs`) : le paquet octet pour octet contre une référence calculée en dehors de DENIS, chaque refus avec zéro paquet, une session qui change entre le plan et l’application, chaque réponse avec et sans l’enregistrement de comptabilité, l’enregistrement tardif, le bail de haute disponibilité perdu, la levée, et le fait que le nom d’utilisateur n’est que dans le journal d’audit. **Non vérifié sur un vrai équipement d’accès** : s’il accepte ces attributs ensemble, s’il envoie l’enregistrement Stop après un Disconnect, et avec quelle cause.

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]**) :

* Si un équipement d’accès donné exige le Message-Authenticator (DENIS l’envoie toujours) et s’il accepte les Disconnect-Requests pour l’attribut que vous avez choisi.
* Comment un fournisseur écrit le Calling-Station-Id (d’où le réglage de format) et s’il le compare sans tenir compte de la casse.
* Si un équipement d’accès abandonne réellement la session sur un Disconnect-ACK, et combien de temps avant que le demandeur s’authentifie de nouveau.
* IPv6 : NAS-IPv6-Address (RFC 3162) n’est pas mis en œuvre, le NAS-IP-Address est donc en IPv4 uniquement. Framed-IP-Address est en IPv4 uniquement.

## Limites

* Transitoire : il met fin à une session ; l’appareil peut se reconnecter aussitôt.
* Un équipement d’accès par instance de connecteur.
* Une adresse MAC dans un format que l’équipement d’accès ne reconnaît pas ne désigne aucune session ; le NAK le dit.
* Pour écarter un client pour de bon, refusez-le dans la politique de votre serveur RADIUS ; cela vaut aussi pour un contrôleur sans fil Cisco Catalyst 9800 (le [connecteur Catalyst 9800](ciscowlc.md) ne fait lui aussi que mettre fin à une session et n’écrit aucun blocage).

## Identifiants

Un seul secret partagé RADIUS (`nac.radius_coa.shared_secret`), dans le magasin de secrets chiffré.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Format de l’adresse MAC dans Calling-Station-Id (dash_upper, dash_lower, colon_upper, colon_lower, dot_lower ou plain_lower)** : comment DENIS écrit l’adresse MAC d’un appareil dans Calling-Station-Id quand vous terminez une session depuis un appareil. Votre équipement d’accès compare l’attribut tel qu’il l’a enregistré, utilisez donc son format : AA-BB-CC-DD-EE-FF est dash_upper (la valeur par défaut), aabb.ccdd.eeff est dot_lower. Une valeur que vous tapez vous-même est envoyée exactement telle que tapée.
- **Exiger une réponse signée (Message-Authenticator)** : cochez ceci quand votre commutateur ou point d’accès signe chaque réponse avec un Message-Authenticator. DENIS traite alors une réponse non signée comme falsifiée, personne sur le chemin ne peut donc signaler une session comme terminée. Non coché, une réponse non signée est acceptée.
- **Mon équipement d’accès ne signe plus ses réponses** : une fois que votre commutateur ou point d’accès a signé une réponse, DENIS attend que chaque réponse ultérieure soit signée et traite une réponse non signée comme falsifiée. Cochez ceci uniquement si l’appareil a réellement cessé de signer (nouveau micrologiciel, autre appareil à la même adresse) : les réponses non signées sont de nouveau acceptées jusqu’à ce qu’il en signe une : la première réponse signée après cela décoche de nouveau la case (auditée sous `nac.radius.signing_resumed`). Pointer le connecteur vers un autre équipement d’accès, ou le retirer, fait oublier que l’ancien signait.
- **Envoyer aussi l’identifiant de session d’audit Cisco** : uniquement pour *Terminer cette connexion au réseau*. Cochez-le quand un équipement d’accès Cisco répond qu’il ne trouve pas la session (Error-Cause 503). DENIS ajoute alors l’`audit-session-id` avec lequel la connexion a été signalée, quand il y en avait un.
- **Envoyer aussi le nom d’utilisateur** : uniquement pour *Terminer cette connexion au réseau*. Cochez-le quand votre équipement d’accès veut le User-Name dans une Disconnect-Request. DENIS ajoute le nom avec lequel la connexion a été signalée ; un nom plus long que ce que DENIS conserve en entier fait plutôt refuser l’action.
- **Envoyer aussi l’heure (Event-Timestamp)** (4.10.1) : désactivé par défaut. DENIS met alors aussi l’heure dans le Disconnect-Request ordinaire, pour que quelqu’un qui en a enregistré un ne puisse pas le renvoyer plus tard ; cela n’aide que lorsque l’équipement d’accès vérifie l’heure (RFC 5176 section 6.3). Un équipement dont l’horloge est fausse ignore alors toute requête, sans réponse (l’action reste *non confirmée*) : configurez donc NTP sur lui et essayez d’abord sur un seul équipement. *Terminer cette connexion au réseau* envoie toujours l’heure.

<!-- source-sha256: 9def2964211e316d072d426de6c992707cf4b50c1208b6fc8c196f6b41ef1cf9 -->
