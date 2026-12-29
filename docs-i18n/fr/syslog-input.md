# Réception syslog

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/syslog-input.md) fait foi.*

**Expérimental** (4.8.0, désactivé par défaut). DENIS peut recevoir les lignes de journal (syslog) que vos commutateurs, pare-feu et hôtes
Linux envoient déjà, les conserver un certain temps, les montrer dans une liste et lever une alerte quand un équipement **signale** une rafale
d’échecs de connexion ou une modification de configuration. Rien n’a encore été vérifié sur du matériel réel : les propres tests de DENIS n’envoient des lignes que depuis
127.0.0.1.

À quel point chaque affirmation de cette page est sûre :

* **documenté** (documenté) : une RFC ou un document du fabricant le dit (nommé) ;
* **vérifié** : lu dans le code source de DENIS, ou contrôlé par les propres tests de DENIS sur 127.0.0.1 ; sur du matériel réel seulement quand la
  date, l’appareil et la version sont nommés (aucun pour l’instant) ;
* **meilleure estimation** (meilleure estimation) : ni l’un ni l’autre ; cela reste à vérifier sur le banc.

Cette page porte sur le syslog qui **arrive**. Envoyer les événements propres de DENIS vers un SIEM est l’autre sens et est décrit dans
[Exportation et SIEM](export.md).

## Ce que c’est et ce que ce n’est pas

* **Une ligne est signalée, pas observée.** Une ligne syslog est ce qu’un émetteur *dit*. DENIS ne l’a pas vu sur le réseau. Une ligne
  n’ajoute, ne modifie ni ne marque donc jamais un appareil dans l’inventaire, ne fait jamais d’un appareil un appareil « vu », ne valide jamais une étape de l’assistant de
  configuration, ne compte jamais pour une licence et n’est jamais le déclencheur ni la cible d’une action (vérifié).
* **Seule une ligne reconnue peut alerter.** DENIS lit un petit ensemble fixe de formes de lignes (voir *Équipements reconnus* ci-dessous). Seule une
  ligne lue par l’une d’elles reçoit un type (connexion échouée, connexion réussie, configuration modifiée, liaison établie, liaison coupée,
  droits d’administrateur utilisés) et des champs typés. Tout le reste est enregistré comme ligne non lue : vous pouvez la lister, la chercher et
  l’exporter, et elle n’est jamais jugée (vérifié).
* **Deux règles l’utilisent**, toutes deux Expérimentales : [`syslog_login_failures`](detection-rules.md#syslog_login_failures--échecs-de-connexion-signalés-par-syslog-nécessite-lentrée-syslog--expérimental)
  (au moins 10 échecs de connexion signalés pour un appareil en 5 minutes) et
  [`syslog_config_change`](detection-rules.md#syslog_config_change--un-changement-de-configuration-signalé-par-syslog-nécessite-lentrée-syslog--expérimental)
  (retenue jusqu’à ce qu’un administrateur l’accepte). Aucune n’est jamais la source d’une action automatique : les réponses des règles, l’application automatique
  des mesures et Autopilot la refusent avec le code `reported_evidence`. Une personne peut tout de même agir à la main depuis l’alerte
  (vérifié).
* **Jamais une alerte à elle seule :** une ligne non lue, le champ de gravité syslog (un émetteur peut écrire `emerg`), un seul échec de connexion,
  liaison établie et liaison coupée (elles sont enregistrées et montrées ; la santé des ports par SNMP se charge du battement), une ligne rattachée à aucun appareil et un
  émetteur qui a cessé d’envoyer (c’est un avertissement de Santé) (vérifié).
* **L’horloge de l’émetteur n’est pas utilisée.** L’heure dans l’en-tête de la ligne est enregistrée et jamais utilisée : les heures RFC 3164 n’ont ni année ni
  fuseau (documenté) et les horloges des équipements dérivent. Chaque fenêtre et chaque « quand » est l’heure à laquelle DENIS a reçu la ligne (vérifié).
* **L’installation principale seulement.** Les locataires hébergés n’ont pas de récepteur et leur console le dit ; un agent ne reçoit ni
  ne transmet de syslog en 4.8.0 : l’équipement sur le site d’un agent envoie au master (TLS est le choix raisonnable sur un WAN) ou à un relais
  qui transmet (vérifié).
* **Pas en 4.8.0 :** les lignes DHCP, VPN, d’association Wi-Fi et de trafic de pare-feu, les lignes qu’un administrateur apprend à DENIS à lire,
  les listes de révocation pour les certificats clients, RELP et le rapprochement des lignes de liaison syslog avec la santé des ports.

## Mise en place

*Réseau → Messages de journal → Configuration* (un administrateur de toute l’installation ; avant la 4.9.0, c’était *Réglages → Intégrations → Réception syslog*, et `#settings/syslog-input` y arrive toujours). L’onglet *Messages* de la même page liste les lignes pour toute personne connectée : elle voit les sites qu’elle peut lire, et les noms d’utilisateur seulement si elle peut voir les noms (la règle de *Réseau → Connexions*). Tout se trouve aussi dans
l’[API](api.md#réception-syslog-sur-tls-480-expérimental).

1. **Choisissez l’adresse d’écoute.** Elle reste vide tant que vous n’avez pas choisi ; le formulaire suggère l’adresse propre de cet ordinateur. Écouter sur
   toutes les adresses (`0.0.0.0` ou `::`) n’est accepté que si vous cochez *Écouter sur toutes les adresses* (vérifié).
2. **Choisissez les transports et leurs ports.** UDP est activé quand vous activez le récepteur pour la première fois ; TCP et TLS sont désactivés. Les ports par défaut
   sont **5514** (UDP), **5514** (TCP) et **6514** (TLS ; 6514 est le port enregistré pour le syslog sur TLS, documenté : RFC
   5425). Chacun est à vous de modifier (de 1 à 65535). Le port TCP et le port TLS doivent différer (les deux sont du TCP). Un port qu’un
   écouteur de DENIS lui-même détient (la console, la connexion des agents, le récepteur de comptabilité RADIUS en UDP) est refusé avec
   l’écouteur nommé. Un port inférieur à 1024 est accepté avec un avertissement : le service n’a pas reçu le droit de l’ouvrir, l’ouverture est donc
   refusée sauf si vous l’accordez (vérifié dans l’unité de service ; DENIS n’ajoute pas ce droit).
3. **Listez les émetteurs.** Seuls les émetteurs listés sont lus (voir ci-dessous).
4. **Activez.** L’activation redemande votre mot de passe ; un compte qui se connecte par authentification unique ou uniquement avec sa clé d’accès ne reçoit pas de demande de mot de passe et doit plutôt s’être connecté au cours des dix dernières minutes. La désactivation se fait en une étape sans cela.

Santé montre ensuite, pour chaque transport, s’il écoute. **Un transport qui ne peut pas ouvrir son port s’arrête seul ; les autres continuent de
recevoir**, et DENIS réessaie toutes les 5 secondes (vérifié).

### Expéditeurs

Une entrée d’émetteur est une adresse ou un réseau (au moins /8 pour IPv4, /32 pour IPv6, jamais /0 ; au plus 64 entrées), le site auquel
il appartient, un nom et un type :

* **L’équipement lui-même** (`device`) : une ligne est rattachée à l’appareil par l’**adresse de l’émetteur** (exactement un appareil du site
  détient cette adresse maintenant). Le nom d’hôte dans la ligne est enregistré et montré mais jamais utilisé pour le rattachement, parce que l’émetteur l’a choisi.
* **Un serveur de journaux qui relaie** (`relay`) : l’adresse de l’émetteur est celle du relais ; une ligne est rattachée par le **nom d’hôte de son
  en-tête**, rapproché comme DENIS rapproche les noms ailleurs (un nom complet exactement, ou un nom court unique des deux côtés).

L’entrée la plus spécifique qui contient une adresse l’emporte, les entrées peuvent donc s’imbriquer ; le même réseau deux fois est refusé. Une ligne d’une
adresse non listée est abandonnée **avant qu’un seul octet en soit analysé** et avant le début d’une poignée de main TLS ; DENIS la compte et
montre les huit dernières adresses de ce genre dans Santé (vérifié). Une entrée peut être marquée **TLS uniquement** : ses lignes UDP et TCP en clair sont
abandonnées et comptées.

Une ligne qui ne correspond à aucun appareil, ou à plus d’un, est enregistrée sans appareil et comptée ; Santé le dit quand plus de la moitié des
lignes d’un émetteur ne correspondent à aucun. Un appareil qui est membre d’un autre est remplacé par son appareil principal. Le rattachement dit quel appareil détenait
l’adresse **à l’arrivée de la ligne** ; il n’est jamais révisé ensuite (vérifié). Un datagramme usurpé depuis l’intérieur d’un réseau listé peut être
rattaché à n’importe quel appareil de ce réseau : c’est pourquoi rien ici n’agit sur une ligne.

## Les trois ports, et la redirection depuis 514

Beaucoup d’appareils ne peuvent envoyer que vers le port 514. Le port 514 est inférieur à 1024, DENIS ne l’ouvre donc pas. Redirigez-le sur l’ordinateur DENIS vers
le port sur lequel DENIS écoute. **La redirection ne change que le port de destination ; l’adresse de l’émetteur reste**, la liste des émetteurs
et le rattachement continuent donc de fonctionner (documenté : les `redirect` de nftables et d’iptables sont du NAT de destination ; meilleure estimation qu’elle est correcte sur
votre distribution, vérifiez avec `logger` ci-dessous).

```
# nftables (UDP 514 to 5514; repeat with tcp for TCP)
nft add table ip denis_syslog
nft 'add chain ip denis_syslog pre { type nat hook prerouting priority dstnat; }'
nft add rule ip denis_syslog pre udp dport 514 redirect to :5514

# iptables
iptables -t nat -A PREROUTING -p udp --dport 514 -j REDIRECT --to-ports 5514
```

Rendez la règle permanente de la manière prévue par votre distribution. L’autre solution est un relais : un hôte Linux avec rsyslog qui
reçoit sur 514 et transmet à DENIS.

Pour tester, depuis n’importe quel hôte Linux (documenté : `logger` d’util-linux ; `-T` est TCP) :

```
logger -n <address of DENIS> -P 5514 -d "denis test"
logger -n <address of DENIS> -P 5514 -T "denis test"
```

La ligne apparaît aussitôt dans *Lignes syslog* si l’émetteur est listé. La section *Lignes de test et réglages d’expéditeur à copier* de la console montre
la même chose avec votre adresse et vos ports remplis.

## Comment les lignes sont lues

* **Découpage en trames** (documenté : RFC 5426, RFC 6587, RFC 5425) : en UDP, un datagramme est un message. En TCP, une trame est à *octets
  comptés* (`LEN SP MESSAGE`) quand le premier octet est un chiffre et terminée par un saut de ligne sinon (un NUL en termine une aussi). **En TLS, seul
  le comptage d’octets est accepté** (RFC 5425) : une trame TLS qui commence autrement ferme la connexion. Activez le comptage d’octets sur
  l’émetteur (rsyslog : `TCP_Framing="octet-counted"`).
* **Formats :** RFC 5424 et RFC 3164 tels que les émetteurs les écrivent. DENIS enregistre les champs d’en-tête (facility, gravité, nom d’hôte, nom
  d’application, identifiant de processus, identifiant de message) coupés aux longueurs de la RFC 5424 et, pour une ligne reconnue, les champs typés.
* **Bornes** (vérifié, `src/syslog_in/limits.rs`) : au plus 8 192 octets d’un message sont lus et au plus 1 024
  caractères sont enregistrés (une ligne plus longue est marquée coupée) ; une trame TCP qui annonce plus de 65 536
  octets ferme la connexion ; au plus 64 connexions TCP et 64 connexions TLS, 8 par adresse, et une entrée d’émetteur
  au plus la moitié d’entre elles quand plusieurs sont listées ; 10 minutes d’inactivité ferment une connexion TCP ou
  TLS (30 secondes pour une qui n’a encore rien envoyé, tant qu’au moins la moitié des connexions de son entrée sont
  ouvertes) ; une entrée d’émetteur peut envoyer 1 000 lignes par seconde (une rafale de 4 000) et le récepteur entier
  5 000 (20 000). **Au-delà du budget, les lignes UDP sont abandonnées et comptées ; TCP et TLS sont ralentis** (le
  tampon propre de l’émetteur retient les lignes), choisissez donc TCP ou TLS pour un pare-feu chargé.

## Équipements reconnus

Dix-sept déclarations lisent ces formes de lignes. Chacune dit à quel point son auteur est sûr, séparément pour le **nom du message** (l’identifiant
`%FACILITY-SEVERITY-MNEMONIC` ou le nom du champ) et pour le **texte** autour. **Rien n’est vérifié** : aucune ligne n’a
encore été lue sur du matériel réel.

| Équipement | Forme de la ligne | Type | Nom | Texte |
|---|---|---|---|---|
| Cisco IOS, IOS XE | `%LINK-3-UPDOWN: Interface X, changed state to up/down` | liaison établie, liaison coupée | documenté (guides des messages système Cisco) | meilleure estimation |
| Cisco IOS, IOS XE | `%LINEPROTO-5-UPDOWN: Line protocol on Interface X, changed state to ...` | liaison établie, liaison coupée | documenté | meilleure estimation |
| Cisco IOS, IOS XE | `%SYS-5-CONFIG_I: Configured from ... by ...` | configuration modifiée | documenté | meilleure estimation |
| Cisco IOS, IOS XE | `%PARSER-5-CFGLOG_LOGGEDCMD: User:... logged command:...` (la commande n’est jamais enregistrée) | configuration modifiée | documenté | meilleure estimation |
| Cisco IOS, IOS XE | `%SEC_LOGIN-4-LOGIN_FAILED: ... [user: ...] [Source: ...]` | connexion échouée | documenté | meilleure estimation |
| Cisco IOS, IOS XE | `%SEC_LOGIN-5-LOGIN_SUCCESS: ... [user: ...] [Source: ...]` | connexion réussie | documenté | meilleure estimation |
| MikroTik RouterOS | `login failure for user X from A via V` | connexion échouée | meilleure estimation | meilleure estimation |
| MikroTik RouterOS | `user X logged in from A via V` | connexion réussie | meilleure estimation | meilleure estimation |
| MikroTik RouterOS | `<interface> link up` et `link down` | liaison établie, liaison coupée | meilleure estimation | meilleure estimation |
| MikroTik RouterOS | `... changed by X`, `added by X`, `removed by X` | configuration modifiée | meilleure estimation | meilleure estimation |
| FortiGate | key=value, `type="event" subtype="system" action="login" status="failed"` ou `"success"` | connexion échouée, connexion réussie | documenté (référence des journaux Fortinet) | meilleure estimation |
| FortiGate | key=value, `type="event" subtype="system" action="add"/"edit"/"delete"` avec `cfgpath` (`cfgattr`, ce qui a été réglé, n’est jamais enregistré) | configuration modifiée | documenté | meilleure estimation |
| Linux (OpenSSH) | `Failed password for [invalid user] X from A port P` | connexion échouée | documenté (source d’OpenSSH) | meilleure estimation |
| Linux (OpenSSH) | `Invalid user X from A` | connexion échouée | documenté | meilleure estimation |
| Linux (OpenSSH) | `Accepted <method> for X from A` | connexion réussie | documenté | meilleure estimation |
| Linux (sudo) | `pam_unix(sudo:auth): authentication failure; ... ruser=...` | connexion échouée | documenté (sortie de PAM et de sudo) | meilleure estimation |
| Linux (sudo) | `X : TTY=... ; PWD=... ; USER=... ; COMMAND=...` (la commande n’est jamais enregistrée) | droits d’administrateur utilisés | documenté | meilleure estimation |

À savoir :

* Les lignes Cisco `SEC_LOGIN` n’apparaissent que quand on a demandé à l’appareil de les journaliser (`login on-failure log`, `login on-success log` ;
  documenté). Un membre de pile ou certaines versions d’IOS écrivent une gravité différente ou un numéro de commutateur à l’intérieur du nom
  (`%LINK-SW1-3-UPDOWN`) : une telle ligne n’est **pas lue** et est enregistrée comme ligne non lue (vérifié).
* Un nom d’utilisateur d’une connexion Cisco échouée n’est conservé que quand il ressemble à un nom d’utilisateur (lettres, chiffres et `._@-$`, au plus 64) ;
  Cisco écrit ce qui a été tapé dans la zone du nom, ce peut donc être un mot de passe. Tout le reste est enregistré comme `[unknown user]`. Il en va de même
  pour l’utilisateur d’une ligne `invalid user` dans `sshd` (vérifié).
* La formulation de FortiGate et de MikroTik diffère d’une version à l’autre. Tant qu’une ligne de votre équipement n’a pas été lue, considérez une
  règle silencieuse comme « rien n’a correspondu », pas comme « rien ne s’est passé ».
* Un nom d’application `sshd-session` (OpenSSH 9.8 et ultérieur) est lu comme `sshd` (vérifié dans les tests).
* Une phrase `sshd` ne compte qu’au début du message : un nom d’utilisateur tapé par un inconnu ne peut pas dire que
  quelqu’un s’est connecté (4.10.1, vérifié dans les tests).

## TLS et certificats

TLS s’active séparément (désactivé par défaut). C’est le syslog sur TLS de la **RFC 5425** : TLS 1.3 et 1.2 seulement, découpage à octets comptés
seulement, pas de reprise de session (documenté). L’émetteur est toujours jugé d’abord sur son adresse, avant le début de toute poignée de main.

* **Quel certificat DENIS présente.** *Le certificat de la console* (par défaut) : celui que sert la console (l’autorité de certification
  locale propre de DENIS et un certificat pour les noms et adresses de cet ordinateur, ou le certificat que vous avez téléversé pour la console, ou les
  fichiers donnés avec `--tls-cert` et `--tls-key`). Il se renouvelle de lui-même et DENIS le relit toutes les heures. Avec la console
  démarrée avec `--no-tls`, il n’y en a pas, et TLS exige alors *Mon propre certificat*. *Mon propre certificat* : vous téléversez la chaîne
  (certificat du serveur en premier) et sa clé, toutes deux au format PEM, la clé sans phrase secrète. DENIS vérifie que la clé correspond, que
  le certificat est valable maintenant, qu’il n’est pas un certificat d’autorité et que la clé est RSA d’au moins 2048 bits ou EC P-256,
  P-384 ou Ed25519. **La clé est stockée scellée et n’est pas dans une sauvegarde** : après une restauration, TLS reste désactivé, Santé le dit, et vous
  téléversez de nouveau le certificat et la clé (vérifié). Le champ du certificat n’accepte que des certificats : un fichier avec la chaîne et
  la clé ensemble est refusé (`key_in_certificate`) ; collez la clé dans le champ de la clé. Du texte du certificat, seuls ses
  blocs `CERTIFICATE` sont enregistrés (vérifié par des tests).
* **Comment un émetteur lui fait confiance.** Donnez à l’émetteur l’autorité de certification de DENIS (la page *Certificats* de la console la propose au téléchargement) ou, avec
  votre propre certificat, l’autorité de certification de votre entreprise. Un émetteur qui épingle une empreinte peut copier l’empreinte SHA-256 du certificat depuis la
  carte.
* **Certificats clients (facultatif).** *Non demandés* est la valeur par défaut : TLS donne alors la confidentialité
  et prouve DENIS à l’émetteur, et l’émetteur est toujours jugé sur son adresse. *Obligatoires* : l’émetteur doit
  présenter un certificat qui s’enchaîne à l’un des certificats d’autorité que vous collez (au plus 8) **ou** dont
  vous listez l’empreinte SHA-256 (au plus 64). Obligatoire avec les deux listes vides est refusé. Un certificat
  expiré est refusé ; une autorité listée qui a expiré depuis reste dans la liste sans retenir une autre modification
  (depuis la 4.10.1). Une ligne arrivée par TLS d’un émetteur qui a prouvé un certificat est affichée comme «
  l’expéditeur a prouvé son certificat ». **C’est toujours une ligne signalée** : un émetteur authentique peut se
  tromper ou être compromis.
* **Pas de liste de révocation.** Pour ne plus faire confiance à un certificat, supprimez son autorité ou son empreinte. L’enregistrement de la liste des autorités la *remplace*, et
  DENIS n’affiche pas les textes des autorités, collez donc de nouveau chaque autorité que vous voulez encore.
* **Bornes.** Au plus 16 poignées de main à la fois, une entrée d’émetteur au plus la moitié d’entre elles quand
  plusieurs sont listées, 10 secondes pour une poignée de main. Les poignées de main échouées sont comptées par raison
  (pas de certificat client, autorité inconnue, empreinte non listée, expiré, protocole, délai dépassé, limite) et
  Santé avertit à partir de 10 en une heure.
* **Le bloc rsyslog d’un émetteur** est dans la console (*Lignes de test et réglages d’expéditeur à copier*). Il est documenté pour le
  `omfwd` de rsyslog avec le pilote de flux `gtls` et n’a **pas** été essayé contre ce récepteur avec un vrai rsyslog.

## Confidentialité et masquage

* **Avant l’enregistrement, les secrets sont masqués.** Une ligne lue par un reconnaisseur garde ses parties littérales et ses champs vérifiés ; tout
  le reste, et toute ligne non lue, passe par le masqueur : les valeurs après des mots comme `password`, `secret`, `key`, `community`,
  `psk`, `pre-shared-key`, `passphrase`, `key-string` et `enable`, les valeurs `Authorization`, les formes `key=`, les préfixes de clés
  bien connus et les longues suites ressemblant à des jetons deviennent `[redacted]`. Un caractère de contrôle entre un mot et sa valeur (un saut de ligne enregistré
  comme `\x0a`, ou le `#011` de rsyslog pour une tabulation) les sépare comme le fait un espace. Le masquage porte sur un peu plus que les
  1 024 caractères enregistrés et la coupe vient après, un jeton à cheval sur la fin est donc masqué en entier. Un excès de masquage est accepté
  (vérifié par des tests ; les mots exacts sont dans le code source).
* **Jamais enregistré :** la commande d’aucune ligne, lue ou non : tout ce qui suit `COMMAND=` (sudo) ou `logged
  command:` (Cisco) devient `[not stored]` ; une valeur `cfgattr` de FortiGate ; l’utilisateur d’un utilisateur
  invalide (celui de sshd et, depuis la 4.10.1, une connexion FortiGate avec `reason="name_invalid"`) (vérifié par
  des tests).
* **Les caractères de contrôle et de direction** sont enregistrés sous forme d’échappements visibles (`\x1b`,
  `\u202e`) et la console dessine chaque ligne comme du texte, jamais comme du HTML. Une barre oblique inverse que
  l’émetteur a écrite devant quelque chose qui se lirait comme un tel échappement est doublée (4.10.1), pour qu’on
  puisse distinguer les deux ; toute autre barre oblique inverse reste telle qu’envoyée. Le texte d’une ligne n’est
  **jamais écrit dans le journal propre de DENIS**, dans une entrée d’audit, dans une réponse d’erreur ni dans un lot
  de diagnostic (vérifié). Le texte brut d’une ligne n’entre jamais dans une requête d’IA.
* **Noms d’utilisateur.** Qui peut voir un nom d’utilisateur est le réglage de la comptabilité RADIUS (*qui voit les noms d’utilisateur*, un éditeur par défaut). Un
  jeton d’API et le technicien à distance du MSP ne les voient jamais. Pour eux, la console et l’API montrent l’utilisateur comme **masqué**
  (`identity_hidden: true`), le nom est remplacé par `[hidden]` dans le texte, et une recherche de texte ne correspond à aucun nom (vérifié).
  Leur recherche lit une copie du texte de chaque ligne que DENIS enregistre avec le nom déjà remplacé (4.8.0, schéma V81), jamais
  le texte avec le nom, un nom deviné ne trouve donc rien et une page de résultats n’est jamais raccourcie par un nom. Ce que cela
  masque et ne masque pas :
  * **Masqué :** le nom d’utilisateur qu’un reconnaisseur a lu dans la ligne (le champ `user`), partout où il apparaît
    dans le texte de cette ligne comme mot entier, quelle que soit la casse (depuis la 4.10.1 ; une ligne enregistrée
    avant est cherchée telle qu’elle a été enregistrée). Chercher `[hidden]` trouve de telles lignes.
  * **Non masqué :** un nom à l’intérieur d’une ligne qu’aucun reconnaisseur n’a lue, un nom d’une ligne reconnue qui n’est pas son champ `user` (par
    exemple un second compte nommé dans le message, ou un nom d’hôte qui contient le nom d’une personne), et les champs émetteur, hôte
    et programme. Ce sont des textes comme les autres, cherchés et montrés tels quels.
  * **Les lignes enregistrées avant V81** n’ont pas encore la copie. Le passage de conservation horaire l’ajoute par lots (jusqu’à 200 000 lignes
    par heure), les plus récentes d’abord. Tant qu’une ligne ne l’a pas, une recherche par quelqu’un qui ne peut pas voir les noms ne trouve cette ligne que quand DENIS
    n’en a lu aucun champ typé ; une ligne avec des champs typés est laissée hors de sa recherche, et non montrée avec son nom.
  Une connexion échouée conserve le nom qui a été tapé, et c’est parfois un mot de passe tapé à l’invite du nom.
* **Le texte d’une alerte** ne porte que des champs vérifiés (interface, comment, adresse distante), jamais le texte brut du syslog et **jamais un nom
  d’utilisateur** : une alerte atteint les jetons d’API, le technicien MSP, les notifications, l’exportation SIEM, les requêtes d’IA et MCP. L’alerte dit
  « un utilisateur nommé » et compte les noms (`user_count`) ; ouvrez les lignes derrière elle (`message_ids`) pour voir qui, selon la règle
  ci-dessus (vérifié par des tests).

## Conserver les lignes, et les élaguer

* **Combien de temps, combien.** Les lignes sont conservées **7 jours** et au plus **500 000** lignes par défaut. Les
  deux sont à vous de régler : de 1 à 90 jours, de 10 000 à 5 000 000 lignes. Les lignes les plus anciennes partent en
  premier quand la durée est dépassée. Au-delà du plafond de lignes, les lignes les plus anciennes de l’entrée
  d’émetteur qui détient plus que sa part partent en premier (4.10.1 ; sa part : le plafond divisé par le nombre
  d’entrées qui ont des lignes, au moins 10 000), puis les plus anciennes de toutes : un émetteur qui inonde, ou dont
  l’adresse UDP est falsifiée, chasse ses propres lignes et non celles des autres. Le plafond de lignes est tenu au
  fur et à mesure de l’arrivée des lignes : quand la table dépasse le plafond de plus de 10 000 lignes, le récepteur
  supprime des lignes dans cet ordre par lots de 10 000 (une transaction chacun) juste après l’enregistrement, de
  sorte que même le maximum que le récepteur accepte (5 000 lignes par seconde) garde la table dans le plafond plus
  environ 10 000 lignes. Le passage de conservation horaire retire le reste au-delà du plafond et de la période
  jusqu’à la fin, pendant au plus 10 minutes par passage (vérifié par des tests).
* **Jamais un disque plein.** Tant que le disque de la base de données a moins de 1 Gio libre (une limite absolue ; l’avertissement de disque de Santé vient plus tôt, aussi à
  moins de 10 % libres, un grand disque avec 10 % restants continue donc d’enregistrer), le récepteur n’enregistre aucune nouvelle ligne : elles sont abandonnées et comptées comme *impossibles à enregistrer*
  (`syslog_in_store_failing` sur Santé, à côté de l’avertissement de disque), et il enregistre de nouveau dès qu’il y a de la place (vérifié toutes les 10
  secondes). Sur PostgreSQL, le disque du serveur ne peut pas être connu de DENIS, seul le plafond de lignes tient donc la table.
* **Quelle taille.** Environ 700 octets par ligne est la **meilleure estimation** que DENIS utilise tant que la table est vide. Ensuite, il mesure le
  texte enregistré des 1 000 lignes les plus récentes et ajoute 250 octets fixes pour les autres colonnes et les quatre index (meilleure estimation ; pas
  encore mesuré sur une grande table). La carte montre l’estimation au plafond par rapport à l’espace libre du disque de la base de données, et
  avertit quand elle dépasse **20 %** de celui-ci (un avertissement, pas un refus). Sur PostgreSQL, le disque du serveur ne peut pas être connu de
  DENIS, la carte le dit donc.
* **Abaisser l’une des valeurs supprime des lignes.** Avant l’enregistrement, la console vous dit combien (*« 123 456
  lignes syslog seront supprimées. Cette action est irréversible. »*) et vous confirmez et saisissez de nouveau votre
  mot de passe. DENIS supprime ensuite par lots de 10 000, une transaction chacun, un grand élagage ne retient donc
  jamais la base longtemps ; une entrée d’audit enregistre la raison, le nombre (à partir de la 4.10.1 aussi après un redémarrage au milieu) et l’auteur. Augmenter une valeur ne
  demande aucune confirmation, et tant que DENIS supprime encore, il s’arrête à la valeur augmentée (depuis la 4.10.1)
  : ce qui n’est pas encore supprimé reste.
* **Sauvegardes et restauration.** Les lignes sont dans la base de données et donc dans une sauvegarde ; la clé scellée de votre propre certificat ne l’est pas (voir
  ci-dessus). La table est créée par le schéma V80 ; le retour en arrière est décrit dans [Exploitation › Revenir en arrière depuis la V80](operations.md#revenir-en-arrière-depuis-la-v80).

## Santé

La page Santé a une ligne *Réception syslog* (Surveillance) avec l’état de chaque transport, les chiffres de la dernière heure et chaque avertissement ;
les avertissements sont aussi dans Problèmes. Chacun dit ce qui a été perdu et où le modifier.

| Code | Quand | Ce que cela signifie |
|---|---|---|
| `syslog_in_port_busy` | un transport ne peut pas ouvrir son port, un autre programme l’utilise | rien n’est reçu par ce protocole ; les autres continuent de recevoir. Choisissez un autre port ou arrêtez l’autre programme |
| `syslog_in_port_denied` | le système refuse le port (inférieur à 1024 sans le droit) | choisissez 1024 ou plus, ou redirigez 514 (ci-dessus) |
| `syslog_in_listen_failed` | toute autre raison | la raison est dans le texte |
| `syslog_in_unknown_sender` | au moins 10 lignes ou connexions d’adresses non listées dans la dernière heure | abandonnées sans être lues ; listez l’équipement ou faites-le cesser d’envoyer (un conseil) |
| `syslog_in_rate_limited` | des lignes UDP au-delà du budget d’un émetteur | perdues ; envoyez par TCP ou envoyez moins |
| `syslog_in_queue_full` | la file vers la base de données était pleine | perdues ; la base est peut-être trop lente |
| `syslog_in_store_failing` | des lignes n’ont pas pu être enregistrées, ou un arrêt ne les a pas attendues | perdues ; regardez les avertissements de la base de données |
| `syslog_in_sender_silent` | une entrée qui a envoyé au cours des 7 derniers jours n’a rien envoyé depuis 24 heures | vérifiez l’équipement (un conseil) |
| `syslog_in_unbound` | plus de la moitié des lignes d’un émetteur ne correspondent à aucun appareil | enregistrées sans appareil, ne peuvent pas alerter ; vérifiez le site et le type de l’entrée (un conseil) |
| `syslog_in_near_cap` | 90 % du plafond de lignes | relevez le plafond ou raccourcissez l’historique (un conseil) |
| `syslog_in_disk` | l’estimation au plafond dépasse 20 % de l’espace disque libre | abaissez le plafond ou faites de la place (un conseil) |
| `syslog_in_conn_limit` | des connexions ont été refusées parce que trop étaient ouvertes | cherchez un émetteur qui ouvre des connexions sans les fermer |
| `syslog_in_tls_handshakes` | au moins 10 poignées de main échouées dans la dernière heure | par raison ; voir TLS ci-dessus |
| `syslog_in_tls_cert_expiring` | votre propre certificat expire dans les 30 jours | téléversez-en un nouveau (celui de la console se renouvelle lui-même) ; un certificat expiré arrête le transport TLS, même en cours d’exécution (son état devient *ne peut pas écouter*, `certificate_expired`, jusqu’à ce qu’un enregistrement le remplace) |
| `syslog_in_tls_no_key` | la clé scellée manque (après une restauration) | TLS ne démarre pas ; téléversez de nouveau le certificat et la clé |
| `syslog_in_tls_client_ca_expiring` | une autorité cliente expire dans les 30 jours | remplacez-la |

`/metrics` ajoute les compteurs `denis_syslog_in_received_total`, `denis_syslog_in_dropped_total{reason}`,
`denis_syslog_in_stored_total`, `denis_syslog_in_recognised_total`, `denis_syslog_in_queue_depth`,
`denis_syslog_in_connections{transport}`, `denis_syslog_in_tls_handshakes_total{result}`, `denis_syslog_in_listening{transport}`
et `denis_syslog_in_rows`, tant que la réception est utilisée. Rien n’est envoyé tant qu’elle est désactivée et qu’aucun émetteur n’est listé.

## Dépannage

* **Rien n’arrive.** Santé : chaque transport dit-il *à l’écoute* (à l’écoute) ? L’émetteur est-il listé avec l’adresse d’où vient réellement la ligne
  (derrière un NAT, c’est l’adresse du NAT) ? Y a-t-il un pare-feu entre les deux ? Essayez `logger` depuis le réseau de l’émetteur. La mention *Adresses qui ont envoyé sans être listées*
  de la carte nomme une adresse qui a essayé.
* **Des lignes arrivent mais rien n’alerte.** Une ligne non lue n’alerte jamais. Regardez la liste avec *Seulement les lignes lues par un reconnaisseur* ; si la
  ligne y figure comme non lue, la formulation de votre version n’est pas l’une de celles que DENIS lit (voir *Équipements reconnus*). Une ligne rattachée à aucun
  appareil ne peut pas alerter non plus : vérifiez le site et le type de l’entrée.
* **Tout est « associé à aucun appareil ».** Pour un équipement qui envoie lui-même, l’adresse doit être celle que DENIS connaît pour l’appareil ;
  pour un relais, le nom d’hôte de la ligne doit correspondre au nom de l’appareil.
* **Une règle s’est déclenchée mais l’utilisateur apparaît masqué.** L’alerte ne nomme jamais l’utilisateur ; ouvrez ses lignes. Si elles montrent l’utilisateur comme
  masqué, votre rôle est inférieur au réglage des noms d’utilisateur, ou vous avez utilisé un jeton d’API.
* **Un enregistrement est refusé.** Chaque refus porte un `code` stable (la liste est dans l’[API](api.md#réception-syslog-sur-tls-480-expérimental)) : par
  exemple `syslog_in_port_used_by_denis` (avec l’écouteur), `syslog_in_loop` (l’adresse d’écoute et le port sont la cible de
  votre propre exportation SIEM), `syslog_in_trim_not_confirmed` (avec le nombre), `syslog_in_tls_no_certificate`,
  `syslog_in_tls_no_key`, `syslog_in_tls_bad_certificate` (avec une raison comme `key_mismatch` ou `expired`).
* **Les émetteurs TLS ne peuvent pas se connecter.** Regardez les nombres de poignées de main échouées par raison dans la carte et dans Santé : *no client certificate* et
  *unknown CA* signifient que le certificat ou la confiance de l’émetteur est incorrect ; *protocol* signifie souvent que l’émetteur parle en TCP clair au port
  TLS, ou envoie un découpage par sauts de ligne.
* **Après une restauration, TLS est désactivé.** La clé scellée n’était pas dans la sauvegarde ; téléversez de nouveau le certificat et la clé.

## Limites

* Expérimental : désactivé par défaut, et une ligne est une déclaration, pas une observation.
* UDP n’a pas d’authentification (documenté : RFC 5426, RFC 3164). Quiconque peut envoyer depuis un réseau listé peut écrire n’importe quelle ligne ; ne listez que
  les adresses qui envoient, utilisez TCP ou TLS quand l’équipement le peut, et lisez [Sécurité](security.md#la-réception-syslog-expérimental).
* Un seul récepteur pour l’installation, sur le nœud principal d’une paire (meilleure estimation que cela suffise ; pas essayé sur une paire).
* Au plus 64 émetteurs, 8 certificats d’autorité clients et 64 empreintes de clients.
* Les lignes sont conservées au plus 90 jours et 5 000 000 lignes.
* La liste montre au plus 500 lignes par page et une exportation CSV au plus 50 000 lignes (10 000 avec un jeton d’API), écrites 500 à la fois ; la recherche de texte remonte au plus 7 jours.

<!-- source-sha256: d9c1e8e105885eb8971eaafac6f0b03bd458f639af633dc77f0cdb8352fef218 -->
