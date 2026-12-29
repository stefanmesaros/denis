# Comptabilité RADIUS (connexions au réseau)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/radius-accounting.md) fait foi.*

**Expérimental** (4.6.0, désactivé par défaut). DENIS peut recevoir les enregistrements de comptabilité RADIUS (RFC 2866) que vos
commutateurs, contrôleurs Wi-Fi ou serveur RADIUS produisent déjà, et montrer qui est connecté sur quel appareil, par
quel équipement d’accès et quel port, et depuis quand. Il n’a été testé qu’avec des enregistrements écrits par les propres tests de DENIS sur
127.0.0.1, et une fois sur du matériel réel (voir *Résultat au laboratoire du 2026-11-18* ci-dessous). **Seul cet unique essai sur un Cisco Catalyst
2960-X est vérifié (vérifié) ; tout le reste n’a pas encore été essayé contre du matériel réel.**

À quel point chaque affirmation de cette page est sûre :

* **documenté** (documenté) : une RFC ou un document du fabricant le dit (nommé) ;
* **vérifié** : lu dans le code source de DENIS, contrôlé par les propres tests de DENIS sur 127.0.0.1, ou vu sur du matériel réel (alors
  la date, l’appareil et la version sont nommés) ;
* **meilleure estimation** (meilleure estimation) : ni l’un ni l’autre ; cela reste à vérifier sur le banc.

## Ce qu’il fait et ce qu’il ne fait pas

* **DENIS n’est pas un serveur RADIUS.** Il ouvre un port UDP qui ne reçoit que des paquets Accounting-Request. Il ne
  répond jamais à une demande de connexion (Access-Request) : personne ne peut s’authentifier auprès de DENIS, et un appareil dont la connexion dépendrait
  de DENIS n’entrerait jamais. Une Access-Request qui arrive quand même est comptée, et Santé indique que certains équipements
  ont reçu la consigne d’utiliser DENIS comme serveur de connexion (vérifié).
* **Un serveur de comptabilité de plus.** Vous ajoutez DENIS à vos équipements *à côté* du serveur de comptabilité que vous avez déjà. Votre
  serveur RADIUS continue de décider qui peut se connecter. DENIS reste hors du chemin de connexion (meilleure estimation que les connexions d’un commutateur
  ne sont pas affectées quand DENIS est arrêté ; à vérifier sur le banc).
* **Réponse seulement après enregistrement** (documenté : RFC 2866 section 2). Si la base de données ne peut pas prendre un enregistrement, DENIS
  ne répond pas et l’équipement l’envoie de nouveau (vérifié).
* **Le récepteur est en lecture seule.** Il montre des sessions et ne change rien. Depuis la 4.10.0, une personne peut mettre fin à une connexion en cours
  depuis la fenêtre de l’appareil (**Terminer cette connexion au réseau…**, Expérimental, jamais essayé contre du matériel réel). C’est une
  action du [connecteur RADIUS CoA](nac/radius_coa.md#terminer-cette-connexion-au-réseau--une-session-enregistrée), distinct, avec ses
  propres réglages et les deux interrupteurs de laboratoire, désactivé par défaut. Les enregistrements reçus ici décident si la session peut être nommée,
  et prouvent qu’elle a pris fin.
* **Aucun blocage, aucun changement de VLAN, aucune automatisation.** Aucune règle ni aucun Autopilot n’utilise les connexions pour agir.
* **L’installation principale seulement.** Les locataires hébergés n’ont pas de récepteur en 4.6.0 ; leur console le dit (vérifié).
* **Pas de récepteur sur un agent distant.** L’équipement doit atteindre le port UDP du master, par une route ou un VPN
  (vérifié).
* **Pas de RadSec** (RADIUS sur TLS) ni de RADIUS sur TCP (vérifié).
* **Il fonctionne aussi avec `--passive-only`.** `--passive-only` empêche DENIS d’envoyer des sondes sur le réseau ; le
  récepteur n’envoie rien de lui-même, il ne fait qu’écouter et répondre aux enregistrements qu’on lui a envoyés, un récepteur configuré
  continue donc de fonctionner (vérifié, d’après le code). Pour une répétition sur une copie d’une base de données, désactivez d’abord le récepteur dans cette
  copie, ou démarrez-le sur une adresse de boucle locale que l’équipement ne peut pas atteindre.

## Deux façons d’envoyer des enregistrements à DENIS

| | L’équipement d’accès envoie lui-même à DENIS (sorte de source *Équipement d’accès*) | Le serveur RADIUS transmet (sorte de source *Serveur RADIUS*) |
|---|---|---|
| Comment | Chaque commutateur ou contrôleur reçoit DENIS comme serveur de comptabilité supplémentaire. | Votre serveur RADIUS copie chaque enregistrement de comptabilité vers DENIS. |
| Ce que DENIS voit | L’adresse propre de l’équipement d’accès, un secret par appareil. | Une adresse (le serveur RADIUS) et un secret ; l’équipement d’accès n’est connu que par NAS-IP-Address ou NAS-Identifier dans l’enregistrement. |
| Quand DENIS est arrêté | L’appareil répète un enregistrement quelques fois puis abandonne : ces enregistrements sont perdus, les sessions deviennent périmées et reviennent avec le prochain enregistrement intermédiaire (documenté : retransmission de la RFC 2866 ; la fréquence à laquelle un Catalyst réessaie : meilleure estimation). | Rien n’est perdu quand le serveur RADIUS garde ses copies et réessaie (documenté pour `copy-acct-to-home-server` de FreeRADIUS, v3.2.x). |
| Fonctionne avec | Tout équipement qui envoie une comptabilité RFC 2866. | FreeRADIUS (documenté) ; Microsoft NPS et Cisco ISE ont leur propre transmission, non examinée. |

Pour un serveur RADIUS qui transmet, vous pouvez lister les équipements d’accès au nom desquels il peut parler (*Équipements d’accès au nom desquels elle peut
parler*) ; un enregistrement qui nomme un autre équipement d’accès reçoit une réponse mais n’est pas enregistré (vérifié). Vide signifie tout équipement d’accès
que le serveur transmet.

## Le configurer dans DENIS

*Réseau → Connexions → Configuration* (un administrateur de toute l’installation ; un administrateur de site, un
éditeur, un lecteur et un jeton API ne peuvent pas l’ouvrir, vérifié) :

1. **Sources.** Ajoutez une source par adresse émettrice : un nom, la sorte (*Équipement d’accès* ou *Serveur RADIUS*), la seule adresse IP
   depuis laquelle elle envoie (pas de nom d’hôte, pas de préfixe ; IPv4 ou IPv6), le site auquel appartiennent ses sessions, l’intervalle intermédiaire
   auquel elle est réglée (0 quand elle n’en envoie pas, sinon de 60 à 86 400 secondes ; 900 par défaut) et son **secret partagé**. Au plus 64
   sources ; deux sources avec la même adresse sont refusées (vérifié).
2. **Le secret partagé, par source.** Au moins 16 caractères (documenté : la RFC 2865 section 3 demande au moins 16
   octets), au plus 128. Il est stocké scellé, jamais affiché à nouveau, pas même aux administrateurs, jamais écrit dans une ligne de journal
   ou une entrée d’audit, et laissé hors des sauvegardes : saisissez-le de nouveau après une restauration (vérifié). Utilisez une longue valeur aléatoire
   et une différente pour chaque source.
3. **L’adresse d’écoute.** Une adresse de ce serveur et un port, par exemple `192.0.2.20:1813` (1813 est le port de comptabilité,
   documenté : RFC 2866 section 3). Il n’y a pas de valeur par défaut qui écoute partout ; `0.0.0.0` ou `::` n’est accepté
   que si vous cochez *Écouter sur toutes les adresses de ce serveur* (vérifié). Préférez l’adresse de votre réseau de gestion.
   Votre pare-feu doit laisser l’UDP des sources listées l’atteindre. Avec *toutes les adresses*, le système d’exploitation
   choisit l’adresse émettrice de chaque réponse d’après sa route : sur un serveur ayant une seconde adresse sur le même réseau, ou
   avec un routage asymétrique, une réponse peut partir d’une autre adresse que celle à laquelle l’équipement a envoyé, et
   l’équipement l’ignore alors et renvoie l’enregistrement (documenté : comportement de Linux et BSD pour un socket lié à
   toutes les adresses ; pas vu dans un test). Une adresse d’écoute propre évite cela.
   Le port ne doit pas être le port UDP de la réception syslog (Expérimental, 4.8.0) quand celle-ci est activée avec l’UDP sur la même adresse (5514 par défaut) ; l’enregistrement est refusé avec `port_used_by_syslog_input` (vérifié par un test), et l’enregistrement de la réception syslog refuse le port RADIUS de la même façon.
4. **Qui peut voir les noms d’utilisateur**, et **combien de temps les sessions terminées sont conservées** (voir *Confidentialité* et *Conservation* ci-dessous).
5. Cochez *Recevoir la comptabilité RADIUS* et **Enregistrez**. L’enregistrement redemande votre mot de passe, comme tout changement de
   l’adresse, des sources, d’un secret ou de qui peut voir les noms d’utilisateur ; chaque changement est audité comme `radius.accounting.updated`
   avec les noms et adresses des sources, jamais un secret (vérifié). L’enregistrement réveille le récepteur aussitôt : le port
   est ouvert bien moins d’une seconde après l’enregistrement (vérifié par un test sur la boucle locale ; avant le correctif de la 4.6.0, cela prenait jusqu’à cinq
   secondes), et entre-temps *Santé* dit *starting* (démarrage). Le journal du service dit alors
   `RADIUS accounting: receiving on udp <address> from <n> source(s)` (vérifié). Un enregistrement envoyé avant que le port soit ouvert
   n’atteint aucun écouteur et ne reçoit pas de réponse ; l’équipement le renvoie après son délai d’attente (5 secondes sur un Catalyst)
   et cette copie est enregistrée (documenté : retransmission de la RFC 2866). Configurez l’équipement après l’apparition de la ligne. Un
   Catalyst compte un tel enregistrement comme un dépassement de délai et une retransmission dans `show aaa servers` ; rien n’est perdu. Un changement enregistré pendant que des enregistrements arrivent redémarre le récepteur : les enregistrements déjà reçus sont tout de même
   enregistrés et reçoivent une réponse d’abord (vérifié par un test, au plus deux secondes), les enregistrements envoyés pendant le redémarrage sont renvoyés
   par l’équipement.

*Désactiver le récepteur maintenant* ne demande aucun mot de passe ; le port est fermé aussitôt, bien en moins d’une seconde (vérifié par un test
sur la boucle locale). Les sessions déjà enregistrées restent, deviennent périmées et se terminent d’elles-mêmes après sept jours de silence.

**Désactivé, c’est aucun travail.** Tant que le récepteur est désactivé et qu’aucune source n’est listée (une nouvelle installation), rien de lui
ne s’exécute : pas de port, pas de minuterie propre, aucun secret ouvert, aucune lecture de base de données sauf la ligne de réglages une fois toutes les dix minutes
par sécurité, et *Santé* et `/metrics` ne montrent rien et ne lisent rien (vérifié par un test qui compte chaque
accès à la base de données). Tant qu’il est désactivé mais que des sessions sont encore ouvertes, la tâche de temps des sessions s’exécute une fois par minute jusqu’à ce que la
dernière soit terminée, puis s’arrête (vérifié par un test).

Le **Message-Authenticator** d’un enregistrement, quand il est présent, est vérifié comme la RFC 5176 section 3.4 le décrit pour les paquets
Disconnect (documenté pour Disconnect et CoA ; meilleure estimation que les émetteurs de comptabilité le calculent de la même façon). Si tous les enregistrements d’une source
sont rejetés comme *bad Message-Authenticator* alors que le secret est correct, cochez *Ignorer le Message-Authenticator
de cette source* pour cette source seulement.

## Le configurer sur un commutateur Cisco (IOS 15.2, Catalyst 2960-X)

Écrit pour un Catalyst 2960-X avec IOS 15.2(7)E4 (le commutateur de laboratoire du propriétaire). Les adresses sont des exemples : le commutateur
`192.0.2.5` (son VLAN de gestion 10), votre serveur RADIUS `192.0.2.10`, DENIS `192.0.2.20`. Les secrets sont des
espaces réservés : choisissez les vôtres.

**Lisez ceci avant de taper quoi que ce soit.** Ces lignes modifient la configuration AAA du commutateur, qui décide qui peut se connecter
sur le commutateur lui-même et sur ses ports. Deux erreurs enferment les gens dehors :

* Sur un commutateur sans `aaa new-model` (connexions par mots de passe de ligne), `aaa new-model` fait passer la connexion distante aux méthodes
  AAA : sans un utilisateur local et `aaa authentication login default local` d’abord, plus personne ne peut se connecter à distance
  (documenté : guide de configuration AAA de Cisco IOS ; qu’un commutateur sans utilisateur local refuse alors les connexions vty est une
  meilleure estimation d’après le comportement d’IOS).
* Sur un commutateur qui fait déjà du 802.1X, ses lignes `aaa ... default` nomment déjà votre groupe RADIUS (par exemple
  `group ISE`). La ligne de comptabilité ci-dessous **remplace** votre ligne `aaa accounting dot1x default` actuelle : nommez le ou les
  groupes qu’elle nomme aujourd’hui, puis `G-DENIS`. Ne tapez pas les lignes `aaa authentication dot1x` ou `aaa authorization network`
  du bloc de laboratoire sur un tel commutateur : elles remplaceraient vos listes de méthodes de connexion.

Travaillez donc dans un filet de sécurité (`reload in 15` : sauf annulation, le commutateur revient à sa configuration enregistrée dans 15
minutes), gardez d’abord votre propre connexion fonctionnelle, et enregistrez seulement quand une seconde connexion fonctionne.

```
! --- 0. Look first; change nothing yet
show version
show running-config | include aaa|radius|dot1x|username|login
!     Note the group your "aaa accounting dot1x default" line names today (below: G-RADIUS).
!
! --- 1. Safety net: unless cancelled, the switch reloads its SAVED configuration in 15 minutes.
!     Answer "no" if it asks to save. Never "write memory" until step 5.
reload in 15
configure terminal
!
! --- 2. ONLY on a switch that does not have "aaa new-model" yet: keep your own login working first.
!     Skip the username line if a local administrator already exists.
username <local admin> privilege 15 secret <a password of your own>
aaa new-model
aaa authentication login default local
aaa authorization exec default local
!
! --- 3. DENIS as one more ACCOUNTING server. Nothing here changes who may sign in.
radius server DENIS
 address ipv4 192.0.2.20 auth-port 1812 acct-port 1813
 key <secret of the DENIS source, 16 characters or more>
 exit
ip radius source-interface Vlan10
aaa group server radius G-DENIS
 server name DENIS
 exit
!     This line REPLACES your current "aaa accounting dot1x default" line: name the group(s) it names today, then G-DENIS.
aaa accounting dot1x default start-stop broadcast group G-RADIUS group G-DENIS
aaa accounting update newinfo periodic 15
end
!
! --- 4. Check, from a SECOND session (a new SSH login) before closing this one:
!     you can still log in; "show aaa servers" lists DENIS; DENIS Health shows accepted records.
!
! --- 5. Only when all of step 4 is fine:
reload cancel
write memory
```

**Seulement pour un commutateur de laboratoire qui ne fait pas encore de 802.1X** (c’est ce qu’a utilisé l’essai au laboratoire du propriétaire ; jamais sur un commutateur dont
les ports connectent déjà des personnes) : dans la même fenêtre `reload in 15`, après l’étape 2 et avant l’étape 3, ajoutez votre serveur
RADIUS et activez le 802.1X, avec le port de test en mode ouvert pour que le trafic passe même si une connexion échoue :

```
radius server MY-RADIUS
 address ipv4 192.0.2.10 auth-port 1812 acct-port 1813
 key <secret of your RADIUS server>
 exit
aaa group server radius G-RADIUS
 server name MY-RADIUS
 exit
aaa authentication dot1x default group G-RADIUS
aaa authorization network default group G-RADIUS
radius-server vsa send accounting
dot1x system-auth-control
interface GigabitEthernet1/0/10
 authentication open
 authentication port-control auto
 mab
 exit
```

| Ligne | Ce qu’elle fait | Degré de certitude |
|---|---|---|
| `reload in 15` / `reload cancel` | Le filet de sécurité : sauf annulation, le commutateur recharge sa configuration enregistrée après 15 minutes, ce qui annule toute ligne non enregistrée. | documenté (référence des commandes Cisco IOS) ; utilisé au laboratoire du propriétaire le 2026-11-18 (vérifié) |
| `aaa authentication login default local` (avec un `username` local) | Garde la connexion distante fonctionnelle avec un utilisateur local une fois `aaa new-model` activé. | documenté (guide de configuration AAA de Cisco IOS) ; utilisé au laboratoire du propriétaire le 2026-11-18 ; que le commutateur ait conservé la connexion distante est une meilleure estimation (non enregistré) |
| `aaa authorization exec default local` | Un utilisateur local de privilège 15 arrive en mode privilégié après la connexion. | meilleure estimation (commande documentée, non utilisée lors de l’essai au laboratoire) |
| `aaa accounting dot1x default start-stop broadcast group G-RADIUS group G-DENIS` | Envoie chaque Start, Interim et Stop au premier serveur de **chaque** groupe, votre serveur RADIUS et DENIS le reçoivent donc tous deux. | documenté (référence des commandes du Catalyst 2960-X 15.2(2)E : `broadcast`) ; acceptée et conservée sur 15.2(7)E4, et les Start et Stop sont arrivés à DENIS, le 2026-11-18 (vérifié) ; que le serveur RADIUS les ait aussi reçus lors de cet essai : meilleure estimation |
| DENIS seulement dans `G-DENIS`, jamais dans les lignes `aaa authentication` ou `aaa authorization` | On ne demande jamais rien à DENIS au sujet d’une connexion. | meilleure estimation qu’un commutateur avec DENIS arrêté connecte les clients comme avant ; point à vérifier sur le banc |
| `aaa accounting update newinfo periodic 15` | Un enregistrement intermédiaire toutes les 15 minutes : c’est ce qui dit à DENIS qu’une session est toujours en cours. Réglez l’intervalle intermédiaire de la source dans DENIS sur 900 secondes pour correspondre. | documenté (référence des commandes IOS, en minutes, désactivé par défaut) ; vérifié sur 2960-X, IOS 15.2(7)E4 (2026-11-18) : avec 1 minute, un enregistrement environ par minute est arrivé à DENIS ; qu’un nouvel intervalle ne s’applique qu’à une session ouverte après le changement : meilleure estimation d’après cet essai |
| `radius-server vsa send accounting` | Permet au commutateur de mettre des attributs Cisco (l’identifiant de session d’audit) dans les enregistrements de comptabilité. | documenté (guide de déploiement 802.1X de Cisco) ; non conservée sur 2960-X, IOS 15.2(7)E4 (absente de la configuration en cours ensuite ; meilleure estimation : activée par défaut) |
| `ip radius source-interface Vlan10` | Fait envoyer le commutateur depuis l’adresse de cette interface. Ce doit être l’adresse que vous avez listée comme source dans DENIS, sinon chaque enregistrement est rejeté comme *not listed* (non listé). Écrivez-la **avant** les blocs `aaa group server radius` (ou quittez d’abord le groupe avec `exit`) : écrite directement après les lignes d’un groupe, le commutateur la prend pour une commande de ce groupe. | vérifié sur 2960-X, IOS 15.2(7)E4, 2026-11-18 (acceptée ; l’ordre compte comme décrit) |
| `radius server …` / `address ipv4 … acct-port 1813` / `key`, `aaa group server radius`, `aaa new-model`, `dot1x system-auth-control` | La configuration RADIUS et 802.1X habituelle. | vérifié sur 2960-X, IOS 15.2(7)E4, 2026-11-18 (acceptée et conservée dans la configuration en cours) |
| Les lignes de port (`authentication port-control auto`, `dot1x pae authenticator`, `mab`) | Le 802.1X sur un port. Déjà en place sur un commutateur qui utilise le 802.1X. | `authentication port-control auto` et `mab` (avec `authentication open`) vérifié sur 2960-X, IOS 15.2(7)E4, 2026-11-18 ; `dot1x pae authenticator` meilleure estimation (non utilisée lors de cet essai) |

Vérifiez d’abord avec `show version` que l’image est LAN Base ou supérieure (le 802.1X n’est pas dans LAN Lite : meilleure estimation). Le commutateur
vérifié est un WS-C2960X-48TS-L (que le suffixe L signifie LAN Base est une meilleure estimation).

## Résultat au laboratoire du 2026-11-18

Premier essai sur du matériel réel, au laboratoire du propriétaire : Cisco Catalyst WS-C2960X-48TS-L, IOS 15.2(7)E4 ; FreeRADIUS 3.2.6
(Docker) acceptant le contournement d’authentification par adresse MAC depuis le commutateur ; DENIS 4.6.0 recevant sur UDP 1813 d’une source de sorte
*Équipement d’accès*. Vérifié : le commutateur a envoyé Accounting Start et Stop pour une connexion MAB (2 Starts, 1 Stop après que le
câble a été rebranché) et DENIS les a enregistrés ; *Réseau, Connexions* a montré la connexion MAB active avec l’équipement d’accès
nommé ; *Santé* a montré 5 enregistrements acceptés, 0 rejeté, 1 session active et 1 terminée ; `show aaa servers` a montré 4 transactions de comptabilité
réussies, 0 échouée. Le commutateur a compté un dépassement de délai et une retransmission vers DENIS (réponse la plus longue
d’environ 6,2 secondes) ; aucun enregistrement n’a été perdu. La première réponse lente était très probablement un enregistrement envoyé dans l’intervalle de jusqu’à cinq
secondes entre *Enregistrer* et le port ouvert, répondu à partir de sa retransmission (meilleure estimation ; l’intervalle lui-même a été mesuré sur
la boucle locale, 4,8 secondes) ; la 4.6.0 ouvre le port aussitôt après l’enregistrement.
Enregistrements intermédiaires, vérifiés le même jour : avec `aaa accounting update newinfo periodic 1` (une minute, réglée pour l’essai) et une nouvelle
session (le câble rebranché), le commutateur a envoyé un enregistrement environ toutes les minutes ; *Santé* les a comptés (8, puis 10 acceptés),
le nombre de sessions n’a pas changé (1 active, 2 terminées) et la session est restée active. Un intervalle modifié s’applique à une
nouvelle session, pas à une session déjà ouverte (meilleure estimation d’après cet essai : les premières minutes après le changement n’ont rien montré).
Non essayés : le 802.1X avec un supplicant (EAP), la topologie de transmission FreeRADIUS, le rattachement d’une
session à un appareil connu (le DENIS de laboratoire n’avait aucun appareil). Disconnect/CoA n’a pas été essayé.

**Le port Disconnect n’est pas nécessaire pour la comptabilité.** `aaa server radius dynamic-author` (UDP 1700 par défaut sur Cisco
IOS, 3799 sur la plupart des autres équipements et dans la RFC 5176) est ce que le connecteur distinct [RADIUS CoA](nac/radius_coa.md) utilise
pour mettre fin à une session. La comptabilité vers DENIS n’exige que la possibilité pour le commutateur d’envoyer de l’UDP à l’adresse d’écoute (documenté pour
les ports : RFC 5176 section 3, guide AAA de Cisco IOS XE ; meilleure estimation que le 2960-X utilise la même valeur par défaut).

## Le configurer sur FreeRADIUS (transmission)

FreeRADIUS 3.2 peut copier la comptabilité vers DENIS avec son serveur virtuel fourni `copy-acct-to-home-server`, qui lit
le fichier `detail` et réessaie un enregistrement jusqu’à ce qu’il reçoive une réponse (documenté : `raddb/sites-available/copy-acct-to-home-server`,
v3.2.x). La configuration est la même que pour tout autre serveur de destination : dans `proxy.conf`, un serveur de destination qui pointe vers l’adresse
d’écoute de DENIS, et le serveur virtuel `copy-acct-to-home-server` activé. Dans DENIS, ajoutez l’adresse du serveur FreeRADIUS comme source de sorte *Serveur RADIUS*, et listez vos
commutateurs sous *Équipements d’accès au nom desquels elle peut parler*. Que le module `detail` doive écrire exactement dans le fichier que le serveur
virtuel lit est une meilleure estimation, à vérifier lors de la répétition.

## Ce que vous voyez dans la console

* **Réseau → Connexions → Configuration** : l’interrupteur, l’adresse d’écoute, les sources avec *Secret défini* ou
  *Aucun secret défini pour l’instant*, l’état du récepteur (*à l’écoute sur … depuis …*, *impossible d’ouvrir …*) et combien de connexions sont
  conservées (vérifié).
* **La fenêtre de l’appareil, section Réseau, bloc « Connexions réseau »** : la connexion actuelle et les précédentes : le nom d’utilisateur ou de certificat tel que
  l’équipement d’accès l’a signalé (ou *Masqué*), la façon dont il s’est connecté (802.1X ou contournement par adresse MAC, avec *déduit* quand DENIS
  l’a calculé à partir du nom d’utilisateur), l’équipement d’accès, le port ou le réseau Wi-Fi, le VLAN quand il est signalé, depuis quand,
  quand il a été entendu pour la dernière fois, pourquoi il s’est terminé, et le degré de certitude (*Sûr*, *Probable*, *Incertain* avec la raison). Une valeur que
  l’enregistrement ne portait pas affiche *Non signalé*, jamais une supposition (vérifié). Le bloc n’est pas affiché sur une installation où
  le récepteur n’a jamais été configuré.
* **La fenêtre d’alerte** : une ligne *Connecté au moment de l’alerte : …* quand une session de l’appareil de l’alerte couvre
  l’heure de l’alerte ; elle ouvre le bloc de l’appareil (vérifié).
* **Réseau → Connexions** : chaque connexion enregistrée, la plus récemment entendue d’abord, avec des filtres pour l’état, le site, la source, l’adresse
  matérielle, l’équipement d’accès et le texte, et *Associé à aucun appareil* (vérifié).
* **Santé**, *Surveillance*, ligne *Connexions réseau* (`#health/sign-ins`) : le récepteur, chaque source, le dernier enregistrement
  entendu et les nombres d’enregistrements acceptés et rejetés au cours de la dernière heure (vérifié).

**Comment une session est associée à un appareil** : uniquement par l’adresse matérielle exacte dans Calling-Station-Id, parmi les
appareils du site propre de la source ; jamais par le nom d’utilisateur, le nom d’hôte ou l’adresse IP. Une adresse répartie sur plus
d’un appareil est affichée comme *Peut appartenir à cet appareil* ; un enregistrement sans adresse matérielle est *Non associé*.
La comptabilité ne crée jamais d’appareil et n’écrit rien dans l’inventaire (vérifié).

**À jour ou périmée.** Une session est *Active* tant que des enregistrements continuent d’arriver à moins de deux fois son intervalle intermédiaire plus deux
minutes (24 heures pour une source qui n’envoie pas d’enregistrements intermédiaires). Ensuite elle est *Périmée*, affichée comme *dernière observation
à …*, jamais comme confirmée active ; une session périmée dont rien n’a été reçu pendant sept jours est terminée comme *rien reçu pendant 7 jours*
(vérifié). Un Accounting-On d’un équipement d’accès (il a redémarré) met fin aux sessions ouvertes de cet équipement (vérifié).

**Deux horloges (4.6.0).** « Arriver » se mesure à l’horloge de ce serveur : quand le plus récent enregistrement est arrivé, et non l’heure
que l’équipement y a écrite. L’heure propre de l’équipement (Event-Timestamp) sert uniquement à ordonner les enregistrements d’une session.
Un enregistrement dont l’heure diffère de plus de 5 minutes de l’horloge de ce serveur, sans Acct-Delay-Time qui l’explique
(un commutateur sans NTP, ou qui a redémarré avant que son horloge soit réglée), est appliqué avec l’heure d’arrivée de ce serveur
à la place, et la session dit *Probable : les heures viennent de l’horloge de DENIS, pas de l’équipement d’accès*. Pourquoi : avec l’horloge de l’équipement, un commutateur
en retard de deux heures rendait chaque session périmée et la terminait après une semaine alors qu’elle était encore utilisée, un commutateur en avance d’un an
gardait les sessions *Active* pendant un an, et l’enregistrement de redémarrage d’un commutateur dont l’horloge n’était pas encore réglée ne terminait rien. Avec
cette règle, le redémarrage, les heures de début et de fin, *qui était connecté au moment d’une alerte*, l’ordre de la liste
et la conservation utilisent tous une seule horloge (vérifié par des tests avec une horloge en retard de deux heures, en avance d’un an, et une réglée correctement
au milieu d’une session).

**Un enregistrement intermédiaire d’un autre appareil (4.6.0).** Quand un enregistrement intermédiaire arrive pour une session ouverte mais nomme une
autre adresse matérielle que celle de la session, la session garde son utilisateur, son adresse et son port, est affichée comme *Incertain :
des enregistrements d’une autre adresse matérielle sont arrivés avec ce numéro de session*, et l’enregistrement est compté
(`interim_mismatch`) ; aucune nouvelle session n’est créée. Pourquoi : un commutateur qui redémarre numérote de nouveau ses sessions à partir de 1 ; si son
enregistrement de redémarrage et le début de la nouvelle session ont été perdus, les enregistrements intermédiaires de l’appareil suivant portent l’ancien numéro, et
prendre leur nom d’utilisateur afficherait la mauvaise personne sur un appareil comme *Sûr*. La même chose est faite pour un enregistrement de fin
qui ne correspond pas (vérifié par des tests).

**Un numéro de session réutilisé par le même appareil.** Quand un redémarrage n’a pas été signalé et que le même
appareil se connecte avec le même nom d’utilisateur sous son ancien numéro, DENIS ne peut pas distinguer cela d’un
enregistrement de début répété tant que l’ancienne session est *Active* : la session reste telle quelle, et son
enregistrement de fin peut être montré comme ne correspondant pas. Une fois l’ancienne session *Périmée*, un
enregistrement de début avec une heure plus récente de l’équipement d’accès ouvre une nouvelle session (vérifié par
des tests).

## Avertissements de santé

Chaque avertissement renvoie à la page des réglages. Le code est le nom stable dans `GET /api/system` (vérifié : `src/health.rs`).
Une source seulement listée alors que le récepteur est désactivé obtient une ligne et aucun avertissement.

| Code | Quand |
|---|---|
| `radius_listen_failed` | Le récepteur ne peut pas ouvrir son adresse (utilisée, pas une adresse de ce serveur, `0.0.0.0` sans la coche). Il réessaie toutes les quelques secondes. |
| `radius_bad_secret` | Une source a envoyé 5 enregistrements ou plus au cours de la dernière heure qui ont échoué à la vérification du secret partagé, et aucun qui l’a réussie : les secrets diffèrent très probablement. |
| `radius_bad_authenticator` | Comme ci-dessus, alors que d’autres enregistrements de la même adresse ont réussi : un second appareil avec un autre secret, ou des enregistrements falsifiés. |
| `radius_queue_full` | Des enregistrements ont été abandonnés au cours de la dernière heure parce que la file vers la base de données était pleine. |
| `radius_rate_limited` | Des enregistrements ont été abandonnés au cours de la dernière heure parce qu’une source en a envoyé plus de 2 000 par seconde. |
| `radius_store_failing` | Des enregistrements des 10 dernières minutes n’ont pas pu être enregistrés, ils n’ont donc pas reçu de réponse. |
| `radius_no_secret` | Une source listée n’a pas de secret enregistré (par exemple après une restauration) : rien de ce qu’elle envoie n’est lu. |
| `radius_unknown_source` | 3 paquets ou plus sont arrivés au cours de la dernière heure d’adresses non listées (les adresses sont affichées), demandes de connexion de ces adresses comprises. |
| `radius_access_request` | 3 demandes de connexion ou plus sont arrivées au cours de la dernière heure d’une source listée : retirez DENIS des serveurs d’authentification de cet équipement. |
| `radius_source_silent` | Une source avec des sessions ouvertes n’a rien envoyé depuis plus longtemps que sa fenêtre : ses sessions deviennent périmées. |
| `radius_clock` | 10 enregistrements ou plus d’une source au cours de la dernière heure portaient une heure différant de plus de 5 minutes de l’horloge de ce serveur : vérifiez NTP. Ces enregistrements sont appliqués avec l’horloge de ce serveur (voir *Deux horloges*). |
| `radius_near_cap` | Les sessions conservées atteignent 90 % de la limite de 200 000. |
| `radius_open_limit` | Des enregistrements de la dernière heure auraient ouvert une session au-delà de la limite de sessions ouvertes (voir *Conservation*) : ni stockés ni acquittés. |
| `radius_disk_low` | Des enregistrements de la dernière heure qui auraient ajouté une session n’ont été ni stockés ni acquittés, car le disque de la base de données est presque plein. |
| `radius_tick_stalled` | La tâche de temps des sessions n’a pas terminé de passage depuis 5 minutes, les sessions ne sont donc pas marquées périmées ni terminées à temps. |

`/metrics` ajoute `denis_radius_listening`, `denis_radius_listen_failed`, `denis_radius_packets_total`,
`denis_radius_unlisted_packets_total`, `denis_radius_queue_depth`, `denis_radius_queue_high` et
`denis_radius_source_heard_age_seconds` (vérifié : `src/web/system.rs`).

Pourquoi `radius_source_silent` exige des sessions ouvertes (4.6.0) : une source qui n’a rien à signaler n’envoie rien (un commutateur
silencieux la nuit après son dernier enregistrement de fin). Ce n’est pas une panne, et un avertissement chaque nuit à partir d’une demi-heure après
la dernière déconnexion apprendrait aux gens à l’ignorer ; la ligne *Silent* (silencieuse) du tableau le montre tout de même. Une source avec des sessions
ouvertes qui se tait est une panne : ses sessions deviennent périmées. Un seul paquet que n’importe qui peut envoyer sans secret ne
lève pas `radius_unknown_source` ni `radius_access_request` ; un équipement mal configuré réessaie aussitôt, une vraie
erreur atteint donc 3 en quelques secondes (vérifié par des tests).

## Confidentialité

Les enregistrements nomment des personnes (noms d’utilisateur ou de certificat) et leurs appareils : ce sont des données personnelles.

* **Qui voit les noms d’utilisateur** : les éditeurs et les administrateurs par défaut. Un administrateur peut choisir *Administrateurs uniquement*
  ou *Toute personne qui peut se connecter (lecteurs aussi)*. Tous les autres voient *Masqué*, et le filtre de texte ne correspond pas à des noms
  qu’ils ne peuvent pas voir (vérifié).
* **Les jetons API et un technicien MSP ne voient jamais les noms d’utilisateur**, quel que soit le choix (vérifié).
* **Où ils vont** : seules les pages et l’API de comptabilité RADIUS lisent la table des sessions ; les notifications, les messages de
  canaux, les exportations syslog et SIEM, les rapports et les entrées d’Autopilot et de l’IA ne le font pas (vérifié par une recherche dans le code source
  de chaque lecteur de la table ; aucun test automatique ne le maintient).
* Les sessions d’un appareil sont supprimées avec l’appareil et avec son site, et effacées avec l’inventaire (vérifié). Elles
  sont dans une sauvegarde de la base de données comme le reste de la base (meilleure estimation).
* Prévenez vos utilisateurs ou votre délégué à la protection des données avant de l’activer.

## Conservation

Les sessions terminées sont conservées 30 jours par défaut (de 1 à 365, sous *Conserver les connexions terminées
pendant ce nombre de jours*), et au-delà de 200 000 lignes les plus anciennes terminées partent en premier quel que
soit leur âge. Les sessions ouvertes ne sont jamais élaguées ; elles se terminent d’elles-mêmes après sept jours de
silence. Leur nombre est limité (4.10.1) : au plus 50 000 sessions ouvertes d’une source et 150 000 en tout, pour
qu’aucune source ne puisse remplir la table au détriment des autres. Un enregistrement qui en ouvrirait une de plus
n’est ni stocké ni acquitté, l’équipement le renvoie donc ; les enregistrements de sessions que DENIS connaît déjà
passent toujours. Il en va de même pour tout enregistrement qui ajouterait une session tant que le disque de la base
de données est presque plein (vérifié par des tests). Le passage de conservation horaire supprime au plus 10 000
lignes par âge à la fois ; les lignes au-delà de la limite de 200 000 ont leur propre budget, la table est donc
revenue à sa limite après chaque passage quel que soit le nombre de sessions qui se terminent en une heure (4.6.0) ;
une ligne de réglages illisible ne supprime rien cette heure-là (vérifié). Taille : environ 90 Mo au plafond (meilleure estimation : environ 450 octets par ligne avec ses index).

## Limites

* **UDP et MD5.** La RFC 2866 n’a aucune protection contre le renvoi d’un enregistrement copié, et son
  authentificateur est un hachage MD5 avec le secret partagé (documenté). DENIS mémorise les 8 192 derniers
  enregistrements de chaque source tant que le programme tourne (4.10.1), une copie de l’un d’eux ne change donc rien.
  Quelqu’un sur le chemin peut rejouer un enregistrement plus ancien : il peut faire paraître une session terminée
  comme ouverte jusqu’à ce qu’elle devienne périmée ou, avec une copie de l’enregistrement qu’un équipement d’accès
  envoie à son redémarrage, fermer dans la liste ses sessions ouvertes jusqu’à leur enregistrement suivant ; il ne
  peut pas faire changer à DENIS quoi que ce soit sur le réseau, et une connexion copiée n’est pas prise comme preuve
  qu’une demande de fin de session a fonctionné, car sa propre heure n’est pas utilisée. Un équipement d’accès sans
  NTP ne donne donc jamais cette preuve non plus. Quelqu’un qui usurpe une adresse listée peut épuiser le budget de
  cette source, de sorte que les vrais enregistrements sont abandonnés et renvoyés. Un secret faible peut être deviné
  hors ligne à partir d’un enregistrement capturé. Gardez la comptabilité sur le réseau de gestion et utilisez un long
  secret aléatoire.
* **Bornes.** 2 000 enregistrements par seconde par source (rafales de 4 000), une file de 4 096 enregistrements, des paquets d’au plus 4 096
  octets (documenté : RFC 2865 section 3). Au-delà, les enregistrements sont abandonnés et comptés, et l’équipement les renvoie
  (vérifié).
* **Ce qu’envoie un vrai commutateur n’est pas encore connu.** Quels attributs un Catalyst met dans ses enregistrements Start, Interim et Stop,
  comment il écrit l’adresse matérielle, s’il envoie Event-Timestamp, Framed-IP-Address, le VLAN ou la
  méthode de connexion : tout cela est meilleure estimation jusqu’au banc. Chaque attribut est facultatif dans DENIS, et la console dit ce qui n’a
  pas été signalé.
* **Haute disponibilité** : seul le nœud principal exécute le récepteur ; l’équipement doit envoyer à l’adresse qui suit
  le principal (meilleure estimation que rien de plus n’est nécessaire ; pas essayé sur une paire).
* Les attributs et fabricants inconnus sont ignorés et comptés, jamais refusés (vérifié).

Plus sur la sûreté du récepteur dans [Sécurité](security.md#le-récepteur-de-comptabilité-radius-460-expérimental), et sur son
exploitation (journaux, restauration, conservation) dans [Exploitation](operations.md#le-récepteur-de-comptabilité-radius-460-expérimental).
Les routes sont dans la [référence de l’API](api.md#comptabilité-radius).

<!-- source-sha256: ab246294e300c298237e1cdd94a9ea3690199ea8998b33259e31e7a0301bcdcd -->
