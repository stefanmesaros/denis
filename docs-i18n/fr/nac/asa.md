# Application des mesures : Cisco Adaptive Security Appliance (ASA)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/asa.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la référence des commandes ASA publiée par Cisco et vérifié contre un faux ASA scripté dans les propres tests de DENIS. Cela n’a jamais été exécuté contre un vrai ASA. Les comportements du fournisseur qui ne sont pas encore prouvés sont listés ci-dessous sous *Vérifié et non vérifié*.

Usage en laboratoire : chaque action de ce connecteur n’est autorisée que tant qu’un administrateur a activé à la fois *Autoriser les connecteurs expérimentaux (usage en laboratoire)* et *Autoriser les actions expérimentales (usage en laboratoire)* sous *Réglages → Politique de réponse*. Ce connecteur est nouveau en 4.1 et n’a pas d’ancien bouton de blocage. Tout passe par la fenêtre Réagir : un plan que vous lisez, une confirmation, une limite de temps (une heure par défaut) et une levée que DENIS effectue aussi de lui-même quand le temps est écoulé.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les serveurs DNS et d’annuaire, pour tout ce qui figure dans les *réseaux protégés* du connecteur et dans *Ne jamais bloquer ces adresses IP*, pour l’adresse que vous utilisez pour accéder à la console, et pour chaque adresse de l’ASA lui-même (ses interfaces, l’interface de gestion et l’adresse de secours d’une paire de basculement, que DENIS lit sur l’ASA à chaque fois).

## Ce que DENIS peut faire sur un ASA

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (groupe d’objets) | Un objet réseau `denis-<tag>-<id>` (`host <address>`, sa description commençant par la marque `DENIS managed; owner <tag>; action <id>; ...`), ajouté à l’`object-group network` que vous avez créé pour les blocages, avec `network-object object`. | Il ne crée pas la règle d’accès qui fait que le groupe bloque quoi que ce soit : c’est **votre propre règle d’accès** qui se réfère au groupe qui le fait. Il ne met pas fin aux connexions ouvertes (utilisez *Terminer les sessions*). |
| **Quarantaine** (groupe d’objets) | Le même objet réseau, ajouté à un second `object-group network` que vous avez créé pour la quarantaine. | Il ne crée **aucune ligne d’accès** et jamais de ligne permit. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles d’accès. |
| **Bloquer un flux** (ligne deny) | Deux objets réseau (`denis-<tag>-<id>-src` et `-dst`) et, en tête de la liste d’accès que vous nommez, un remark `DENIS managed denis-<tag>-<id>` et une ligne `extended deny` qui se réfère aux deux objets, pour un hôte source, un hôte destination, un protocole et un port. Avec les deux sens : un second remark et une ligne `denis-<tag>-<id>-r`. | Il n’écrit jamais de ligne permit, de réseau ni `any`, ni de ligne pour les adresses propres de l’ASA. Uniquement quand *Autoriser DENIS à créer des règles de refus sur ce pare-feu* est coché. |
| **Terminer les sessions** (clear conn) | `clear conn address <address>` pour une adresse IPv4, après avoir compté qu’il n’y a pas plus de 2000 connexions ouvertes pour elle. | Cela ne peut pas être annulé et l’appareil peut aussitôt ouvrir de nouvelles connexions. Jamais `clear conn all`, jamais une adresse de l’ASA lui-même. |
| Désactiver le port | Impossible sur un pare-feu. | |

Chaque objet que DENIS crée porte la marque dans sa description (et dans le remark d’une ligne), le retrait est donc exact : DENIS ne retire que ce qui porte sa propre marque, par son nom, et un objet avec l’étiquette d’une autre installation n’est jamais touché. Le texte que vous avez tapé (le motif) n’est jamais écrit sur l’ASA : la marque ne contient que l’étiquette propre à DENIS, le numéro de l’action, votre nom de connexion et l’heure de fin prévue.

## Pas de commit, pas de minuteur de retour arrière : ce que cela signifie

Un ASA n’a pas de configuration candidate. **Chaque commande prend effet dans la configuration en cours dès que l’ASA l’accepte**, et il n’existe ni verrou ni minuteur qui l’annule. DENIS :

* enregistre donc **chaque commande** comme une étape de l’action (vous pouvez les lire dans le détail de l’action) ;
* écrit la **marque en premier** (la description d’un objet avant son adresse), un objet créé à moitié reste ainsi reconnaissable comme appartenant à DENIS et il est retiré ;
* annule les étapes qui ont été acceptées quand une étape ultérieure est refusée, et si cela est impossible, laisse l’action active et marquée comme partielle, pour qu’une levée (ou la prochaine tentative automatique) la termine ;
* relit ensuite la configuration : le membre du groupe et l’objet pour une action d’appartenance, et pour un blocage de flux la **position des lignes dans la liste d’accès** (les premières lignes de la liste doivent être le remark et la ligne de DENIS, avec seulement d’autres lignes de DENIS au-dessus). Une ligne qui n’a pas atterri en tête est retirée et l’action échoue. **Les compteurs de correspondances ne sont jamais utilisés comme preuve.**

### `write memory`

DENIS n’exécute **pas** `write memory` par défaut. Ses modifications ne vivent que dans la configuration en cours, un
redémarrage de l’ASA les retire donc, ce qui convient à une action qui se termine d’elle-même. `write memory`
enregistre toute modification non enregistrée sur l’ASA, y compris des modifications que d’autres administrateurs
n’ont pas terminées, DENIS ne le fait donc pas à votre place sauf si vous le demandez. Après une levée, DENIS regarde
la configuration enregistrée et avertit quand un redémarrage ramènerait le blocage : seulement quand un groupe
enregistré ou une ligne de refus active enregistrée utilise encore l’objet (4.11.0 ; un objet seul ne bloque rien).

Si vous cochez *Enregistrer la configuration après chaque modification (write memory)*, DENIS exécute `write memory` après une modification et après son retrait, et le plan dit que cela enregistre aussi tout ce qui n’est pas enregistré. Un enregistrement qui échoue n’annule pas la modification : l’action reste en vigueur, et l’enregistrement échoué figure comme une étape dans son détail. En mode multi-contexte, l’enregistrement est celui du contexte.

## Contextes, basculement et privilège

* **Mode multi-contexte.** Nommez le contexte sous *Contexte de sécurité*. DENIS lit `show mode`, bascule avec `changeto context <name>` et vérifie que l’invite affiche `hostname/<name>`, qui est l’invite par défaut en mode multiple. Il n’écrit jamais dans le contexte système et refuse si l’invite n’affiche pas le contexte. Sur un ASA en mode simple, le contexte doit être vide.
* **Basculement (failover).** DENIS modifie uniquement l’unité **active** ; quand il atteint l’unité de secours, il refuse. Dirigez le connecteur vers l’adresse de l’unité active. L’unité active réplique les modifications de configuration vers son homologue.
* **Privilège.** Le compte doit avoir le niveau de privilège 15 pour arriver à `hostname#` après la connexion (avec `aaa authorization exec ... auto-enable`, ou un utilisateur local de privilège 15 là où votre version d’ASA le fait), ou vous enregistrez le mot de passe enable du compte (*Enable password*, scellé sous `nac.asa.enable_password`). Sans l’un ou l’autre, DENIS refuse.

## Configuration sur l’ASA

Les commandes sont celles de la CLI de l’ASA ; vérifiez-les dans la documentation de Cisco pour votre version logicielle avant de vous y fier.

1. **SSH depuis l’hôte DENIS.** `ssh <DENIS address> 255.255.255.255 <interface name>` (par exemple `ssh 192.0.2.5 255.255.255.255 inside`), et `aaa authentication ssh console LOCAL`. L’hôte DENIS a besoin d’un client OpenSSH (`ssh`) et de `sshpass` dans son chemin, comme pour le connecteur Juniper. Un ASA qui ne propose que d’anciens algorithmes SSH (par exemple `diffie-hellman-group1-sha1`) est refusé par les clients OpenSSH actuels : autorisez un échange de clés actuel sur l’ASA (`ssh key-exchange group dh-group14-sha256`).
2. **Un utilisateur.** `username denis password <a long random password> privilege 15`. Cisco n’a pas de rôle en lecture-écriture inférieur à 15 qui couvre les commandes que DENIS envoie sans autorisation de commandes ; si vous utilisez l’autorisation de commandes (TACACS+ ou locale), autorisez au moins : `terminal`, `show mode`, `show failover`, `show version`, `show running-config` (object, object-group, access-list, access-group, interface), `show interface ip brief`, `show conn`, `changeto context`, `configure terminal` et, à l’intérieur, `object network`, `object-group network`, `network-object`, `host`, `description`, `access-list`, `no`, `exit`, `end`, `clear conn`, et `write memory` si vous cochez l’option d’enregistrement.
3. **Le groupe de blocage et votre propre règle.** `object-group network DENIS-BLOCK` (il doit avoir au moins un membre avant que DENIS ne l’utilise : DENIS refuse d’ajouter à un groupe vide ; ajoutez un élément de remplacement, par exemple un objet réseau pour `192.0.2.255`), et **votre propre** règle d’accès qui refuse le groupe, placée haut dans la liste que votre interface utilise : `access-list OUTSIDE_IN extended deny ip object-group DENIS-BLOCK any` (et la même avec le groupe comme destination, si vous voulez arrêter le trafic vers lui).
4. **Quarantaine (facultatif).** Un second `object-group network` (avec un membre de remplacement) et **vos propres règles d’accès** qui l’utilisent : autorisez ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et refusez le reste. DENIS ne crée, ne vérifie ni ne modifie jamais ces règles.
5. **Blocages de flux (facultatif).** Nommez la liste d’accès étendue en tête de laquelle DENIS peut mettre des lignes de refus. Elle doit être liée à une interface avec `access-group <list> in interface <name>` (ou `global`). DENIS refuse une liste qui n’est pas liée de cette façon, ainsi qu’une liste qui est aussi liée avec `control-plane`. Une ligne n’arrête que le trafic qui entre par l’interface à laquelle la liste est liée, et seulement les **nouvelles** connexions : celles qui sont ouvertes le restent (utilisez aussi *Terminer les sessions*). Cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des lignes de liste d’accès sur cet ASA. C’est désactivé par défaut, et DENIS ne créera aucune règle de flux tant que c’est désactivé. L’activer demande à nouveau votre mot de passe, comme l’activation de l’application des mesures.
6. **Dans DENIS** (*Réseau → Équipements → Ajouter un connecteur → Cisco ASA*) : **Adresse de l’appareil**, **Port SSH**, **Nom d’utilisateur SSH** et **Mot de passe SSH** (scellé sous `nac.asa.password`), le **groupe d’objets de blocage**, le groupe de quarantaine, la liste d’accès et le contexte facultatifs, et les réglages de clé d’hôte ci-dessous.

## Clés d’hôte

La vérification est **activée** par défaut : DENIS exécute `ssh` avec `StrictHostKeyChecking=yes` contre le fichier `known_hosts` que vous nommez, une connexion à un appareil dont la clé n’est pas dans ce fichier est donc refusée. DENIS n’accepte jamais une clé à la première utilisation. Mettez-y vous-même la clé de l’ASA, par exemple avec `ssh-keyscan -t ecdsa <address>`, en la vérifiant avec l’empreinte que l’ASA affiche (`show ssh fingerprint` là où votre version la possède). Décocher *Vérifier la clé d’hôte SSH* n’est destiné qu’à un laboratoire : chaque connexion accepte alors la clé qui répond, quelle qu’elle soit.

## Comment DENIS communique avec l’ASA

DENIS ne démarre `ssh` et `sshpass` que depuis un dossier système, et seulement quand le programme et son dossier appartiennent à root et que personne d’autre ne peut y écrire (4.10.1). Un programme installé dans le dossier personnel d’un utilisateur, par exemple `sshpass` de Homebrew sur macOS, est refusé avec ce motif.

Chaque appel ouvre une session SSH avec le `ssh` de l’hôte lui-même (`-tt`, une seule tentative de mot de passe, pas d’agent, pas de fichier de configuration utilisateur, `TERM=dumb` ; `ssh` comme `sshpass` doivent être dans un dossier système et appartenir à root, `sshpass` de Homebrew sur macOS est donc refusé, 4.10.1), se connecte, définit `terminal pager 0` et `terminal width 511`, fait son travail et ferme. Le mot de passe n’est transmis au processus fils que par son environnement (`sshpass -e`), jamais sur une ligne de commande. Chaque attente a une échéance (25 secondes par commande, 60 secondes pour `write memory`, 4 minutes pour une session entière), la réponse d’une commande est coupée à 2 Mo, et une session qui s’arrête sur une question (`[confirm]`, un mot de passe, `--More--`) est terminée, jamais répondue. Une ligne que DENIS envoie ne contient que des lettres, des chiffres et la ponctuation d’un nom ou d’une adresse, jamais un point d’interrogation (qui demande de l’aide à un ASA). Les noms qui parviennent à une ligne de commande (les groupes, la liste, le contexte) sont limités aux lettres, chiffres, points, tirets et tirets bas au moment où vous enregistrez les réglages.

DENIS exécute une seule session à la fois par connecteur ASA, deux de ses propres actions n’entrelacent donc pas leurs lectures et leurs écritures.

## Identifiants

Un nom d’utilisateur (configuration en clair), un mot de passe (`nac.asa.password`) et, en option, un mot de passe enable (`nac.asa.enable_password`). Les deux sont stockés scellés, jamais journalisés, audités ni renvoyés.

## Ce que DENIS enregistre

La ligne du registre est écrite avant tout changement (`unconfirmed`), l’entrée d’audit avant que le connecteur soit touché, et chaque commande est une étape. Une levée ou une fin automatique retire par nom et par marque et relit la configuration ; si l’ASA refuse, l’action reste active et DENIS réessaie, avec des attentes croissantes, et vous en informe.

La vérification régulière des actions actives (4.6.1) lit l’ASA de la même façon. Une ligne de refus qui est encore
dans la liste mais plus en tête, ou plus telle que DENIS l’a écrite (par exemple avec `log` ou `inactive` ajouté), et
un objet DENIS qui est encore dans le groupe de blocage mais dont l’adresse ou la marque a été modifiée, gardent
l’action active et sont affichés comme modifiés en dehors de DENIS ; depuis la 4.11.0, il en va de même pour une ligne
de refus dont les objets d’adresse ont été modifiés, et un tel blocage n’est pas signalé comme en place ; la levée les
retire quand même. C’est seulement quand il ne reste aucun remark ni aucune ligne de refus de l’action (un flux), ou
que le groupe ne contient plus l’objet de DENIS (une appartenance), que l’action est clôturée comme retirée en dehors
de DENIS. Une liste d’accès ou un groupe qui ne peut pas être lu, ou qui n’est pas trouvé sous son nom, est
*impossible à dire*, jamais *retiré*.

Les objets et les lignes qui portent la marque de votre installation DENIS mais n’appartiennent à aucune action active (par exemple après une restauration de la base de données) sont listés comme orphelins, avec un bouton pour les retirer. Les objets avec l’étiquette d’une autre installation, et tout ce qui n’a pas la marque, ne sont jamais listés comme appartenant à DENIS ni retirés.

## Tout retirer à la main

* Objets : `show running-config object network | include denis-` et `no object network denis-<tag>-<id>` (retirez-le d’abord de votre groupe : `object-group network DENIS-BLOCK`, `no network-object object denis-<tag>-<id>`).
* Lignes : `show running-config access-list <list>`, puis `no access-list <list> ...` avec le texte de chaque ligne qui porte `DENIS managed` ou se réfère à un objet `denis-`.
* Les sessions ne peuvent pas être rétablies.

## Vérifié et non vérifié

* **Vérifié (contre un faux ASA scripté, et la couche SSH contre un script `ssh` de substitution, dans la suite de tests) :** la séquence de commandes de chaque action, la marque, l’ordre (la marque avant l’adresse), l’appartenance au groupe, le fait qu’aucune ligne permit n’est jamais écrite, la vérification de position et le retrait d’une ligne qui n’a pas atterri en tête, la compensation d’une étape échouée et l’état partiel quand elle ne peut pas être annulée, une réponse perdue réglée en relisant, les refus (adresses propres, groupe vide ou manquant, liste d’accès non liée, control plane, objet ou ligne étrangers sous le nom de DENIS, objets d’une autre installation), les contextes, l’unité de secours, le mot de passe enable, la politique d’enregistrement, la liste et le retrait des orphelins, et le fait que les refus n’envoient rien.
* **Non vérifié : tout ce qui concerne un vrai ASA.** En particulier, les comportements qui sont des faits non prouvés du fournisseur (marqués **[verify]** dans le code) :
  * Les invites après la connexion (`hostname#`, `hostname(config)#`, `hostname(config-network-object)#`, `hostname(config-network-object-group)#`, `hostname/context#`), et le fait que `terminal pager 0`, `terminal width 511` et `show mode` sont acceptés.
  * `show running-config object-group id <name>` et `show running-config object network <name>` n’affichent rien (ou une erreur qui le dit) pour un objet qui n’existe pas.
  * `show running-config access-list <name>` liste les remarks et les lignes étendues dans l’ordre d’évaluation, affiche un port TCP ou UDP par son mot-clé (`eq https` pour 443 ; DENIS connaît environ 80 mots-clés et lit tout autre comme « impossible à dire »), et affiche une référence d’objet sous la forme `object <name>`.
  * `access-list <name> line 1 extended deny ... object A object B` et `access-list <name> line 1 remark ...` insèrent en tête, un remark compte comme une ligne à part entière, et `no access-list <name> <the line as shown>` la supprime.
  * `no object network <name>` est refusé tant qu’une liste d’accès ou un groupe s’y réfère encore (DENIS retire d’abord les références).
  * `clear conn address <address>` met fin aux connexions dont la source ou la destination est cette adresse et répond `N connection(s) deleted.`.
  * Les listes d’accès correspondent aux adresses réelles (non traduites) sur ASA 8.3 et ultérieur : un flux dont la destination se trouve derrière un NAT statique est reconnu par son adresse réelle.
  * `show failover | include This host` contient le mot Standby sur l’unité de secours.
  * Si un groupe d’objets qui vient d’être vidé est traité comme vous l’attendez par les règles d’accès qui l’utilisent (la raison pour laquelle DENIS ne laisse jamais un groupe vide).
  * Si le texte d’un remark est accepté avec les caractères que DENIS utilise, et les longueurs maximales des noms d’objets (64), des descriptions (200) et des remarks (100) ; la marque et les noms de DENIS restent en dessous.

## Limites

* IPv4 uniquement.
* Un blocage de flux dont les lignes sont toujours en tête d’une liste qui n’est plus liée à une interface ni globale (remplacée par un autre `access-group`) n’arrête rien : depuis la 4.6.2, la vérification le montre comme un écart, non en vigueur, et la levée retire quand même les lignes. Une liaison qui ne peut pas être lue est « impossible à dire ».
* Un blocage de flux qui a perdu sa remarque (remark) ou une de ses lignes est un écart (4.10.1). Une liste lue vide alors que les objets de DENIS sont toujours là est « impossible à dire ».
* Une règle de flux arrête les nouvelles connexions qui entrent par l’interface à laquelle la liste est liée. Elle n’arrête pas le trafic à l’intérieur d’un sous-réseau et ne coupe pas les connexions ouvertes.
* Le blocage d’un appareil et la quarantaine ne font rien tant que **votre propre** règle d’accès ne se réfère pas au groupe.
* Un seul ASA à la fois par connecteur ; une paire de basculement est un connecteur dirigé vers l’unité active.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Contexte de sécurité (mode multi-contexte uniquement)** : laissez vide sur un ASA en mode simple. Sur un ASA en mode multi-contexte, nommez le contexte dans lequel DENIS travaille. DENIS vérifie qu’il l’a atteint et n’écrit jamais dans le contexte système.
- **Nom du groupe d’objets de blocage** : le groupe d’objets (réseau) que vous avez créé pour les blocages. DENIS y ajoute un objet réseau pour l’appareil et le retire ensuite, et rien d’autre : c’est votre propre règle d’accès qui se réfère au groupe qui décide s’il bloque quoi que ce soit. Les connexions ouvertes le restent jusqu’à leur fin, sauf si vous terminez aussi les sessions.
- **Nom du groupe d’objets de quarantaine (facultatif)** : le groupe d’objets (réseau) que vous avez créé pour la quarantaine. DENIS y déplace un appareil et l’en retire, et rien d’autre : ce que le groupe peut atteindre est décidé par vos propres règles d’accès sur l’ASA. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver la quarantaine sur cet ASA.
- **Liste d’accès pour le blocage de flux (facultatif)** : la liste d’accès en tête de laquelle DENIS met des lignes de refus quand vous bloquez un flux. Elle doit être liée à une interface (in) ou globale. La règle n’arrête que le trafic qui entre par l’interface à laquelle la liste est liée. Laissez vide pour désactiver les blocages de flux sur cet ASA.
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut mettre une ligne de refus par blocage de flux en tête de la liste d’accès nommée ci-dessus, précédée d’un remark indiquant que DENIS la gère, et la supprimer quand l’action se termine. Il ne crée jamais de ligne permit et n’utilise jamais d’autre adresse que les deux hôtes du flux. Une mauvaise ligne de refus peut couper du trafic : n’activez ceci que si vous l’acceptez.
- **Enregistrer la configuration après chaque modification (write memory)** : désactivé par défaut : DENIS ne modifie que la configuration en cours, un redémarrage retire donc ses modifications. Une fois activé, DENIS exécute write memory après une modification et après son retrait. Write memory enregistre toute modification non enregistrée sur l’ASA, y compris des modifications que d’autres administrateurs n’ont pas terminées.

## 4.5.0 : levées

* **Configuration enregistrée.** Quand l’enregistrement est désactivé, une levée regarde la configuration enregistrée : quand le `write memory`
  d’un administrateur a enregistré l’objet de DENIS, le résultat dit que le blocage reviendra après un redémarrage (« La configuration enregistrée
  de l’ASA contient encore l’objet de DENIS ... »).
* **Un objet utilisé ailleurs** (`no object network` refusé) ne fait plus échouer la levée : l’appartenance ou les lignes
  d’ACL constituent le blocage ; l’objet est listé comme laissé derrière. La relecture d’une levée ne demande que ceux-là.
* Seules les propres lignes `extended deny` de DENIS comptent comme des lignes de DENIS au-dessus de sa règle.

## 4.6.2 : un groupe ou une liste d’accès qui n’est pas trouvé sous son nom

Documenté à partir du code. Une levée dont le groupe de blocage n’est pas trouvé sous le nom que l’action a enregistré alors que l’objet de DENIS
est toujours sur l’ASA, ou dont la liste d’accès se lit comme vide alors que les objets du flux de DENIS sont toujours là (le groupe ou la liste
renommé ou reconstruit), ne retire rien et n’est pas « levée » : l’action reste ouverte (*Le pare-feu n’a plus de groupe …*,
*Le pare-feu n’a plus de liste d’accès …*). La relecture d’une telle levée est « impossible à dire ».

<!-- source-sha256: ed09014ebf9aed0e495d221a4f4c7ed5bfe8b836eeec034be497591baf2e4d23 -->
