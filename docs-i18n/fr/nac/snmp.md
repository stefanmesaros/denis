# Contrôle des ports : SNMP v2c et v3 (coupure de port et VLAN de quarantaine) sur les commutateurs (Cisco Catalyst, D-Link et autres)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/snmp.md) fait foi.*

État, par commutateur :

| Commutateur | État |
|---|---|
| **Cisco Catalyst 2960-X** (testé : WS-C2960X-48TS-L, IOS 15.2(7)E4) | **Validé sur du matériel réel**, avec SNMPv2c et avec SNMPv3 (SHA-1, AES-128, `authPriv`) : lecture, désactivation d’un port, déplacement d’un port vers un VLAN de quarantaine, levée, prolongation de la durée, le bouton Lever, le refus sur la liaison montante, et le placement d’un appareil qui s’annonce par LLDP. |
| **D-Link DGS-1100** (testé : DGS-1100-08V2, micrologiciel 1.00.015) | **Partiellement testé.** La lecture des ports et la coupure puis la remise en service d’un port par `ifAdminStatus` fonctionnent. Ce modèle ne répond en SNMP que pour le groupe système et la table des interfaces : pas de table de transfert ni de LLDP, DENIS ne peut donc pas placer lui-même les appareils derrière lui (vous les placez à la main), et il n’a pas d’objets VLAN, il n’y a donc pas de VLAN de quarantaine. C’est une limite du modèle. |
| Tout autre commutateur administrable | La lecture en SNMPv2c et SNMPv3 et `ifAdminStatus` suivent les mêmes tables standard et devraient fonctionner. **Non testés** sur d’autres marques. Le déplacement de VLAN sur un commutateur qui n’est pas sous Cisco IOS (`dot1qPvid`) ne passe que par le **[contrôle SNMP générique expérimental](#expérimental--contrôle-snmp-générique-tout-commutateur-qui-nest-pas-sous-cisco-ios)** (4.3) : désactivé par défaut, après un test d’écriture réussi. Testé contre des commutateurs simulés uniquement ; **aucun modèle n’est encore validé**. |

Configuré par commutateur, et non par la liste générique *Ajouter un connecteur* (il la précède) : *Réseau → Équipements → + Ajouter un
commutateur…*. Les deux actions qui modifient un commutateur sont **Désactiver le port** et **Déplacer le port dans le VLAN de quarantaine**. La
page contient une configuration rapide pour chaque commutateur testé, puis les détails qui s’appliquent à tous les commutateurs.

* [Configuration rapide : Cisco Catalyst 2960-X](#configuration-rapide--cisco-catalyst-2960-x)
* [Configuration rapide : D-Link DGS-1100](#configuration-rapide--d-link-dgs-1100)
* [Ce que fait chaque action sur un commutateur](#ce-que-fait-chaque-action-sur-un-commutateur)
* [Expérimental : contrôle SNMP générique (tout commutateur qui n’est pas sous Cisco IOS)](#expérimental--contrôle-snmp-générique-tout-commutateur-qui-nest-pas-sous-cisco-ios)

## Ce qu’il bloque

Un seul port d’accès physique d’un commutateur, en coupant `ifAdminStatus` (MIB-II, OID `1.3.6.1.2.1.2.2.1.7`) pour le
`ifIndex` sur lequel le MAC de l’appareil a été appris lors de la dernière interrogation. Tout ce qui est branché d’autre sur le même port est coupé
aussi : la boîte de dialogue liste ce que DENIS en sait avant que vous confirmiez.

## Configuration rapide : Cisco Catalyst 2960-X

**Vérifié avec :** Cisco Catalyst 2960-X, IOS 15.2, SNMPv3 `authPriv` (SHA-1, AES-128) et SNMPv2c avec une communauté
d’écriture ; la coupure d’un port et son déplacement vers le VLAN de quarantaine ont été vérifiés dans le laboratoire du propriétaire.

Testé sur un Catalyst WS-C2960X-48TS-L avec IOS 15.2(7)E4, SNMPv2c et SNMPv3 (SHA-1, AES-128, `authPriv`). Les autres
modèles Catalyst et versions IOS 15.x utilisent les mêmes MIB et devraient fonctionner ; ils n’ont pas été essayés.

**Ce qui doit être sur le chemin.** Une action sur un port de commutateur agit sur le port où l’appareil est branché, l’appareil doit donc être
connecté à un **port d’accès de ce commutateur** (directement, ou via un mini-commutateur non administrable, ce dont DENIS avertit).
DENIS atteint l’adresse de gestion du commutateur en UDP 161 depuis le serveur DENIS. Un appareil qui n’atteint le réseau qu’à travers
un autre commutateur exige que ce commutateur soit aussi ajouté. Le trafic n’a pas à passer par un pare-feu.

1. **Sur le commutateur** (exemple de serveur DENIS `192.0.2.10` ; remplacez les noms, les mots de passe et l’adresse). Utilisez SNMPv3 quand vous
   le pouvez ; les lignes v2c sont pour un commutateur que vous ne pouvez pas passer en v3.

   SNMPv3 (IOS 15.x n’offre que SHA-1 et AES-128) :
   ```
   lldp run
   ip access-list standard DENIS-SNMP
    permit 192.0.2.10
    deny any log
   snmp-server view DENIS-READ iso included
   snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
   snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
   snmp-server group DENIS-RO v3 priv read DENIS-READ access DENIS-SNMP
   snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ access DENIS-SNMP
   snmp-server group DENIS-RW v3 priv read DENIS-READ write DENIS-WRITE access DENIS-SNMP
   snmp-server user denis-ro DENIS-RO v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
   snmp-server user denis-rw DENIS-RW v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
   ```
   SNMPv2c :
   ```
   lldp run
   ip access-list standard DENIS-SNMP
    permit 192.0.2.10
    deny any log
   snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
   snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
   snmp-server community <long random read community> RO DENIS-SNMP
   snmp-server community <long random write community> view DENIS-WRITE RW DENIS-SNMP
   ```
   Ce que cela fait : l’utilisateur ou la communauté de lecture lit tout ce que DENIS interroge (ports, table MAC par VLAN, LLDP, CDP, mode
   trunk, liste des VLAN) ; l’utilisateur ou la communauté d’écriture ne peut écrire **que** `ifAdminStatus` (couper un port) et `vmVlan`
   (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`, déplacer un port d’accès vers un autre VLAN). **La ligne `vmVlan` est nécessaire pour le VLAN de
   quarantaine** : sans elle le déplacement est refusé. Les deux sont limités à l’adresse du serveur DENIS par la liste d’accès. Omettez
   la ligne `vmVlan` si vous n’utiliserez jamais le VLAN de quarantaine. `lldp run` permet à DENIS de placer par son nom un appareil qui s’annonce
   par LLDP (un téléphone, un point d’accès, un portable avec LLDP) ; laissez CDP activé (la valeur par défaut), car DENIS ne s’en sert que pour
   refuser un port qui a de l’équipement réseau derrière lui. `snmp-server ifindex persist` garde les numéros de ports identiques après un
   redémarrage et constitue un complément raisonnable.

   Les lignes `snmp-server user` n’apparaissent pas dans `show running-config` ; `show snmp user` les liste. Changer
   `snmp-server engineID` les invalide : recréez les utilisateurs.
2. **VLAN de quarantaine (seulement si vous en voulez un).** Créez le VLAN, donnez-lui une étendue DHCP et les services dont un appareil en quarantaine
   a besoin (DNS, NTP, votre serveur de remédiation), plus les règles que vous y voulez. DENIS n’en crée jamais rien.
   ```
   vlan 99
    name denis-quarantine
   ```
   Placez à la main un appareil de test sur un port de ce VLAN et vérifiez qu’il obtient une adresse et atteint ces services.
3. **Dans DENIS :** *Réseau → Équipements → + Ajouter un commutateur…* : **Nom**, **Adresse** (`192.0.2.2`, ou `192.0.2.2:1161` pour un autre
   port), **Version SNMP**.
   * *SNMPv3 :* sous **Utilisateur de lecture** : **Nom d’utilisateur** `denis-ro`, **Niveau de sécurité** `authPriv`, **Protocole d’authentification**
     *SHA-1* (un simple `sha` sur le commutateur signifie SHA-1, pas SHA-256), **Mot de passe d’authentification**, **Protocole de confidentialité**
     *AES-128*, **Mot de passe de confidentialité**. Ouvrez **Autoriser DENIS à désactiver des ports sur ce commutateur** et saisissez l’**utilisateur d’écriture**
     `denis-rw` avec le même niveau et les mêmes protocoles et ses mots de passe.
   * *SNMPv2c :* **Communauté SNMP (lecture seule)** ; ouvrez **Autoriser DENIS à désactiver des ports sur ce commutateur** et saisissez la
     **communauté SNMP d’écriture**.
   * Laissez **Cisco : table de transfert par VLAN** sur *Automatique*. Gardez **Lire ce commutateur régulièrement** coché (le contrôle des ports
     exige que le commutateur soit lu ; sinon DENIS ne pourrait pas remarquer qu’un port revient).
   * Pour la quarantaine : ouvrez **Quarantaine par VLAN**, saisissez le **VLAN de quarantaine** (`99`) et cochez **J’ai testé
     ce VLAN** seulement après que l’étape 2 a fonctionné. Sans la case cochée, le commutateur ne propose aucune quarantaine.
   * Enregistrez, puis appuyez sur **Lire maintenant**. Il doit signaler des ports, des voisins et des adresses MAC. S’il manque un VLAN autre que 1,
     voir *Si quelque chose échoue* ci-dessous.
4. **Réglages → Politique de réponse :** cochez *Autoriser les administrateurs à bloquer des appareils depuis DENIS* (et regardez la limite de
   blocages par heure). La désactivation d’un port et le déplacement de VLAN sont validés sur ce commutateur, avec SNMPv2c et avec SNMPv3 (SHA-1,
   AES-128), et n’exigent aucun réglage de laboratoire.
5. **Essayez sur un appareil sans risque.** Ouvrez le panneau d’un client de test, *Réagir…* → *Désactiver le port*, durée **5 minutes**, tapez
   le nom du port (par exemple `Gi1/0/5`), votre motif et votre mot de passe. Résultat attendu : le client perd son lien ;
   `show interfaces Gi1/0/5 status` indique *disabled* ; `show running-config interface Gi1/0/5` montre `shutdown`. Après les cinq
   minutes (plus environ 30 secondes), le port revient de lui-même. Essayez ensuite **Lever** avant la fin, et **Prolonger…** (ajoutez
   du temps à ce qui reste, ou fixez une nouvelle fin à partir de maintenant). Pour la quarantaine : *Réagir…* → déplacez le port dans le VLAN de quarantaine ;
   `show vlan id 99` liste le port ; la levée le remet dans son VLAN exactement comme il était.

**Si quelque chose échoue**

* *Le déplacement en quarantaine est refusé par le commutateur, ou une erreur de Lire maintenant dit que l’écriture a été refusée :* la vue d’écriture doit
  inclure `1.3.6.1.4.1.9.9.68.1.2.2.1.2` (`vmVlan`, `vmMembershipEntry.2`) en plus de `ifAdminStatus`
  (`1.3.6.1.2.1.2.2.1.7`). Une vue d’écriture avec seulement `ifAdminStatus` coupe les ports mais fait échouer chaque déplacement en quarantaine.
  Vérifiez `show snmp group` (quelle vue utilise le groupe d’écriture) et `show snmp view | include DENIS`.
* *Désactiver le port et le déplacement en quarantaine manquent dans la fenêtre Réagir :* le commutateur n’a pas d’identifiant d’écriture dans DENIS.
  En SNMPv2c, les actions sur les ports exigent la **communauté SNMP d’écriture** ; sans elle elles n’apparaissent tout simplement pas, sans erreur.
* *« Le commutateur a rejeté l’authentification » :* le protocole d’authentification sur le commutateur et dans DENIS doit être le même. IOS
  15.x : SHA-1 et AES-128 uniquement. Un mauvais mot de passe de **confidentialité** donne généralement aucune réponse plutôt qu’une erreur.
* *« Aucune réponse de l’équipement » :* UDP 161 depuis le serveur DENIS, la liste d’accès, le nom d’utilisateur ou la communauté.
* *Les appareils du VLAN 20 ne sont pas placés :* en SNMPv3, le groupe de lecture a besoin de la ligne
  `snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ ...` ci-dessus ; en v2c, la lecture
  par VLAN utilise `<community>@<vlan>`. Appuyez sur **Lire maintenant** et regardez la carte du commutateur.
* *La carte du commutateur nomme des VLAN qui n’ont pas répondu :* un VLAN sans port actif n’a pas de table de transfert sur IOS et reste
  silencieux (`show spanning-tree vlan 20` dit que l’instance n’existe pas) ; c’est normal. DENIS lit les autres VLAN, et
  depuis la 4.2.4 ne refuse une action sur un port que sur un port qui porte un VLAN qu’il n’a pas pu lire.
* Le tableau complet (texte sur la carte du commutateur, cause, vérification, correction) avec les commandes `show` et un test `snmpwalk` se trouve dans
  [Commutateurs : dépannage d’un commutateur Cisco](../switches.md#dépannage-dun-commutateur-cisco).
* *Un port est refusé :* le port derrière lequel se trouve DENIS ou la passerelle, le chemin vers le commutateur lui-même, `Fa0`, un port miroir ; pour le
  déplacement de VLAN aussi un trunk, un membre d’EtherChannel, plus d’un appareil, un VLAN voix, l’authentification 802.1X ou MAC. Le
  plan nomme le motif. Une liaison montante, un trunk, un membre d’EtherChannel ou un port avec un voisin CDP peut être coupé
  **à la main uniquement**, avec un avertissement à cocher pour chacun (voir [Commutateurs](../switches.md#les-ports-qui-ne-sont-pas-de-simples-ports-daccès--à-la-main-seulement-avec-des-avertissements-à-cocher)).
* *Un port est revenu après un redémarrage du commutateur :* DENIS ne modifie que la configuration en cours et ne l’enregistre jamais ; un rechargement remet
  le port dans son état enregistré. DENIS note la durée de fonctionnement du commutateur (`sysUpTime`) au moment de l’application ; quand la relecture constate que la
  modification a disparu et que la durée de fonctionnement est plus petite, l’action est fermée comme retirée avec le motif *l’appareil a redémarré* (le journal des états
  dit `device_restarted`).
* *« Confirmer le nouvel identifiant de moteur » sur la ligne du commutateur :* l’identifiant de moteur SNMP du commutateur a changé (remplacé, réinitialisé, ou quelqu’un
  répond à sa place). Vérifiez, puis confirmez-le sur *Réseau → Équipements*.

## Configuration rapide : D-Link DGS-1100

Testé sur un DGS-1100-08V2, micrologiciel 1.00.015, SNMPv2c. Les autres modèles DGS-1100 et micrologiciels devraient se comporter de même
mais n’ont pas été essayés. Cette série n’a pas de SNMPv3.

**Ce que ce commutateur peut et ne peut pas faire pour DENIS.** En SNMP, il ne sert que le groupe système et la table des interfaces. Donc :

* DENIS lit ses **ports** (noms `port1` à `port8`, lien, actif ou coupé) et peut couper et **remettre** un port par
  `ifAdminStatus`. Cela a été essayé avec la communauté d’écriture : le SET a été accepté et relu, et le port est revenu avec
  un SET le remettant actif. Un SET avec la communauté de **lecture** ne reçoit aucune réponse (le silence, pas une erreur) et ne change rien.
* Il ne donne **ni table de transfert, ni LLDP, ni objets VLAN**, DENIS **ne peut donc pas voir quel appareil est sur quel port**. Un
  plan depuis le panneau d’un appareil est refusé avec « aucune table de transfert » tant que vous ne placez pas l’appareil sur un port à la main
  (ci-dessous). Il n’y a **pas de VLAN de quarantaine** sur ce commutateur.

**Ce qui doit être sur le chemin.** L’appareil doit être branché sur ce commutateur, et DENIS doit atteindre l’adresse du commutateur en
UDP 161.

1. **Sur le commutateur :** dans l’interface web, activez SNMP et créez deux communautés : une en **lecture seule** et une **communauté
   séparée en lecture-écriture**, longues et aléatoires ; si le commutateur peut les limiter à l’adresse du serveur DENIS, faites-le. (Les noms de menus
   diffèrent entre les versions de micrologiciel ; utilisez la section SNMP de l’interface web, ou le manuel de votre micrologiciel.) Utilisez un
   VLAN de gestion si possible : SNMPv2c envoie les communautés en clair.
2. **Dans DENIS :** *Réseau → Équipements → + Ajouter un commutateur…* : **Nom**, **Adresse**, **Version SNMP** *SNMPv2c*, **Communauté SNMP
   (lecture seule)**. Laissez **Cisco : table de transfert par VLAN** telle quelle (elle ne s’applique pas). Ouvrez **Autoriser DENIS à désactiver
   des ports sur ce commutateur** et saisissez la **communauté SNMP d’écriture**. Enregistrez et appuyez sur **Lire maintenant** : il signale les ports et aucune
   adresse MAC.
3. **Réglages → Politique de réponse :** cochez *Autoriser les administrateurs à bloquer des appareils depuis DENIS*. Le contrôle des ports (Réseau → Équipements, la
   carte des ports du commutateur) est validé sur ce commutateur. Le placement d’un appareil à la main est **expérimental** et exige *Autoriser les actions expérimentales (usage en laboratoire)*.
4. **Placez l’appareil à la main.** Ouvrez le panneau de l’appareil, *Emplacement et réponse* → **Le placer à la main…** : choisissez le commutateur et
   le port (la liste montre les ports d’accès simples qui ont un lien), ajoutez une note, enregistrez. Le panneau dit alors *placé à la main*.
   Le placement tient **30 jours**, ou jusqu’à ce que le lien du port change (DENIS lit `ifLastChange`), et peut être modifié,
   confirmé de nouveau ou effacé.
5. **Premier essai.** *Réagir…* → *Désactiver le port* pendant **5 minutes** sur un client de test. Le plan montre un avertissement qui doit être
   coché (« DENIS ne peut pas vérifier ce qui se trouve sur ce port ») ; tapez le nom du port (`port3`), votre motif et votre mot de passe. Le
   client perd son lien et le retrouve à la fin, ou avec **Lever**.

**Si quelque chose échoue :** « aucune table de transfert » signifie que l’appareil n’est pas placé ; « appris sur plus d’un port » et les messages semblables
ne s’appliquent pas ici. Un placement est refusé quand le port n’a pas de lien, quand c’est une liaison montante ou qu’il a un voisin, ou quand
un autre commutateur que DENIS lit dit que l’appareil est ailleurs. Si un commutateur répond à une requête plus grande par `tooBig`, DENIS demande
moins de lignes (ce commutateur le fait).

## Ce que fait chaque action sur un commutateur

| Action | Ce que DENIS écrit | Annulation | Comment c’est vérifié |
|---|---|---|---|
| **Désactiver le port** | `ifAdminStatus` d’**un seul** port à *down*, après le nom du port saisi, le mot de passe et une lecture fraîche du commutateur. | Le port est remis à *up* à la fin du temps, à la **levée**, ou par **Activer**. DENIS ne rallume que les ports qu’il a lui-même coupés. | DENIS relit le port après l’écriture ; la tâche horaire le relit. |
| **Déplacer le port dans le VLAN de quarantaine** (Cisco) | `vmVlan` d’**un seul** port d’accès vers votre VLAN de quarantaine. Sur un commutateur qui n’est pas Cisco : `dot1qPvid`, uniquement par le [contrôle SNMP générique expérimental](#expérimental--contrôle-snmp-générique-tout-commutateur-qui-nest-pas-sous-cisco-ios) (non essayé sur du matériel réel). | L’ancien VLAN du port est enregistré et réécrit **seulement si le port est toujours dans le VLAN de quarantaine**. | Même relecture et même vérification horaire. |
| Bloquer un appareil, bloquer un flux, terminer les sessions | Non proposé : un commutateur ne peut pas le faire. | | |

* **Une durée** (minutes, heures, jours ou permanente ; la valeur par défaut est une heure). Une action permanente exige une case cochée. Quand
  le temps est écoulé, DENIS remet le port, même si le contrôle des ports est désactivé ; la tâche d’expiration attend 30 secondes de plus
  que le temps fixé et ne s’exécute que sur le nœud HA actif.
* **Prolonger** ajoute du temps à ce qui reste ou fixe une nouvelle fin à partir de maintenant ([comment](../enforcement.md#réponses-actives)) et exige votre mot de passe. **Lever** n’exige aucun mot de passe.
* **Dérive :** un port que quelqu’un a modifié entre-temps (`no shutdown`, un autre VLAN) est enregistré comme *retiré ailleurs* et
  n’est jamais remis par DENIS. Une réponse qui n’est pas arrivée laisse l’action *non confirmée* : utilisez **Vérifier maintenant**.
* **Persistance :** la modification n’est que dans la configuration en cours ; DENIS ne l’enregistre jamais. Un redémarrage du commutateur remet le port dans
  son état enregistré.

## Configuration, en général

1. Sur le commutateur, créez un **identifiant d’écriture séparé** : de préférence un **utilisateur d’écriture SNMPv3** (voir
   [switches.md](../switches.md#snmpv3) et les étapes Cisco IOS ci-dessus), sinon une **communauté d’écriture** séparée (ne
   réutilisez pas celle en lecture seule pour l’interrogation). Limitez-le à une liste d’accès qui n’autorise que l’adresse du serveur DENIS, et, si
   le commutateur prend en charge les vues SNMP, à n’écrire que `ifAdminStatus` (sur un commutateur Cisco aussi `vmVlan`,
   `1.3.6.1.4.1.9.9.68.1.2.2.1.2`, pour le déplacement vers le VLAN de quarantaine).
2. *Réseau → Équipements* → modifiez le commutateur → ouvrez « Autoriser DENIS à désactiver des ports sur ce commutateur » →
   saisissez l’utilisateur d’écriture et ses mots de passe (SNMPv3) ou la communauté d’écriture (SNMPv2c).
3. *Réglages → Politique de réponse* : activez « Autoriser les administrateurs à bloquer des appareils depuis DENIS ».

## Identifiants

Par commutateur, l’un des deux types, stockés à côté de l’identifiant de lecture de ce commutateur :

* **SNMPv3 (recommandé) :** un **utilisateur d’écriture** avec son propre niveau de sécurité, ses protocoles et ses mots de passe, distinct de
  l’utilisateur de lecture. Le message est signé (et en `authPriv` chiffré), rien d’utile ne circule donc en clair quand un port est
  désactivé ou activé. Les mots de passe sont stockés chiffrés, jamais renvoyés ni journalisés. Un commutateur réglé sur SNMPv3 n’est
  jamais écrit avec une communauté.
* **SNMPv2c :** une chaîne de communauté d’écriture. Elle circule **en clair** chaque fois qu’un port est désactivé ou activé, exactement
  comme la communauté de lecture pour l’interrogation ; le formulaire du commutateur le dit.

Le contrôle des ports en SNMPv3 est validé sur le Catalyst 2960-X (SHA-1, AES-128, `authPriv`) et n’est plus expérimental :
depuis la 4.2, il n’a pas besoin de *Autoriser les actions expérimentales (usage en laboratoire)*, comme SNMPv2c. Les autres modèles de commutateurs restent tels que décrit ci-dessus
(devraient fonctionner, non testés).

Si le commutateur refuse l’identifiant avant de regarder la requête (mauvais utilisateur, mot de passe ou niveau), DENIS signale un
refus et rien n’a été modifié ; si aucune réponse ne revient, l’issue est « non confirmé » et le port est relu.

### SNMPv3 sur un autre commutateur

Créez un second utilisateur SNMPv3 en `authPriv` (SHA-256 ou SHA-512 et AES-128 quand c’est proposé), mettez-le dans un groupe dont la vue
d’écriture ne contient que `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) et, pour le déplacement vers le VLAN de quarantaine sur un commutateur Cisco, `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`), n’autorisez que l’adresse du serveur DENIS à l’utiliser, et saisissez-le
dans le formulaire du commutateur. DES et MD5 ne sont pas pris en charge.

## Cisco IOS (Catalyst 2960-X et famille)

* **Localisation dans chaque VLAN.** La table de transfert est lue une fois par VLAN via `<community>@<vlan>` (SNMPv3 : le
  contexte `vlan-<n>` avec le même utilisateur ; réglage *Cisco : table de transfert par VLAN*, automatique par défaut), un appareil du VLAN 20 est donc trouvé, et pas seulement un du VLAN 1.
* **Refusés, quoi qu’on confirme :** le Port-channel lui-même (ce n’est pas un port physique) ; le port de gestion `Fa0`.
* **À la main seulement, avec un avertissement à cocher au plan et de nouveau à l’application** (4.2 ; jamais proposé, jamais automatisé) : un
  trunk 802.1Q (CISCO-VTP-MIB `vlanTrunkPortDynamicStatus`), même avec un seul MAC ; un port dont le commutateur n’a pas
  signalé le mode trunk sauf si exactement un appareil et aucun voisin est derrière lui (un hôte terminal qui s’annonce, comme un portable, est
  l’appareil, pas un voisin) ; un membre d’EtherChannel ; un port avec un voisin CDP (le port d’un téléphone IP Cisco aussi) ; plus
  de 24 MAC (peut être abaissé, `trunk_mac_threshold`).
* **Relu à la confirmation.** Juste avant le SET, la table de transfert du commutateur est relue ; un appareil qui a été
  débranché, remplacé ou déplacé, ou un second appareil qui s’est ajouté, arrête le blocage sans rien modifier.
* **Vue d’écriture.** `snmp-server community <rw> view <view> RW <acl>` (SNMPv2c) ou le groupe d’écriture ci-dessus (SNMPv3), avec une
  vue qui inclut seulement `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) et, pour le déplacement vers le VLAN de quarantaine, `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`) ; le SET ne modifie que la configuration en cours et DENIS ne l’enregistre jamais.
* Les objets MIB pour la liste des VLAN, le mode trunk, l’agrégation de liens et CDP ont répondu comme attendu sur le 2960-X ; sur un autre
  modèle ou une autre version d’IOS, une table qui ne répond pas fait que DENIS avertit à propos du port (`class_unknown`) plutôt que de deviner.

## La fenêtre Réagir (4.1) : désactiver un port, ou le déplacer dans le VLAN de quarantaine

Chaque commutateur apparaît aussi dans la fenêtre Réagir (Réagir, depuis un appareil, un port ou un incident) comme le
connecteur `snmp:<switch id>`. Deux actions sont construites ; les boutons de port sur la carte des ports du commutateur (Réseau → Équipements) fonctionnent exactement comme
auparavant et partagent les mêmes refus. La fenêtre ajoute ce que chaque réponse a (voir [Application des mesures](../enforcement.md)) :

* **Une durée** : minutes, heures, jours ou permanente. La valeur par défaut est **une heure**. Une action permanente porte un
  avertissement supplémentaire et une case à cocher. Quand le temps est écoulé, DENIS remet le port **exactement comme il était**, même si le contrôle des ports
  est désactivé ; la tâche d’expiration attend 30 secondes de plus que le temps fixé et ne s’exécute que sur le nœud HA actif. Quelqu’un
  peut aussi la lever à la main à tout moment (Réponses actives).
* **Un plan enregistré** qui peut être utilisé une fois, dans les deux minutes, uniquement par la personne pour qui il a été fait.
* **Une action par port physique.** Un second plan sur un port qui a une action active est refusé, quelle qu’elle
  soit, de même qu’un port que les anciennes routes ont désactivé.
* **Le nom du port saisi** pour confirmer (c’est une action à haut risque).
* **Étapes et données d’annulation** : ce que DENIS a lu avant d’écrire (l’ancien état administratif ou VLAN du port) est conservé avec
  l’action et c’est ce qu’une levée restaure. DENIS relit le port juste avant l’écriture.
* **Relecture et dérive** : après l’écriture, DENIS lit le port ; la tâche horaire de réconciliation le relit. Un port que
  quelqu’un a modifié entre-temps est enregistré comme *retiré ailleurs* et **jamais remis par DENIS**.

Les deux actions exigent l’identifiant d’écriture du commutateur (utilisateur d’écriture SNMPv3 ou communauté d’écriture v2c, comme ci-dessus) et le commutateur doit être
lu régulièrement.

### Désactiver le port (`if_admin_status`)

Les mêmes refus, la même relecture de la table de transfert et les mêmes avertissements à cocher (plusieurs appareils,
un voisin qui n’est pas un commutateur, rien de vu) que l’ancien bouton, et depuis la 4.10.1 un pour un serveur DNS ou
d’annuaire derrière le port. Il est validé sur le Catalyst 2960-X et avait été validé auparavant pour le SET et la
relecture sur le commutateur D-Link (2026-10-01). Données d’annulation : le port était **actif** (DENIS ne désactive
jamais un port déjà coupé).

### Quarantaine par VLAN (`access_vlan`)

DENIS déplace **un seul port d’accès** dans un VLAN de quarantaine **que vous** avez construit, puis le remet. Il ne crée jamais le VLAN, son
étendue DHCP, sa passerelle ou aucune règle, et il ne modifie jamais une liste de VLAN.

Configuration, par commutateur (*Réseau → Équipements* → modifiez le commutateur → *Quarantaine par VLAN*) :

1. Sur le commutateur, créez le VLAN (par exemple 99) et donnez-lui DHCP et les services dont un appareil en quarantaine a besoin (DNS,
   NTP, votre serveur de remédiation), plus les règles que vous y voulez. Rien ici ne regarde DENIS.
2. Placez un appareil de test sur un port de ce VLAN et vérifiez qu’il obtient une adresse et atteint ces services.
3. Saisissez le numéro du VLAN (de 2 à 4094, pas de 1002 à 1005) et cochez *J’ai testé ce VLAN*. **Sans la case cochée, le commutateur
   ne propose aucune quarantaine.** Changer le numéro décoche la case.

Ce que DENIS écrit : sur un commutateur **Cisco IOS**, `vmVlan` (CISCO-VLAN-MEMBERSHIP-MIB, `1.3.6.1.4.1.9.9.68.1.2.2.1.2.<ifIndex>`,
INTEGER) ; sur **tout autre commutateur**, `dot1qPvid` (Q-BRIDGE-MIB, `1.3.6.1.2.1.17.7.1.4.5.1.1.<bridge port>`, Gauge32), le
port de pont étant trouvé par `dot1dBasePortIfIndex`. Sur un commutateur qui n’est pas Cisco, seul le VLAN du port change. Certains commutateurs
exigent aussi que le port soit un membre non étiqueté du nouveau VLAN, ce que DENIS ne fait pas (voir la liste ci-dessous). Le déplacement sur un
commutateur Cisco est validé sur le 2960-X ; l’écriture `dot1qPvid` n’est **pas** essayée sur un commutateur réel, et depuis la 4.3 elle ne passe
que par le [contrôle SNMP générique expérimental](#expérimental--contrôle-snmp-générique-tout-commutateur-qui-nest-pas-sous-cisco-ios),
avec sa propre activation, son test d’écriture, ses preuves et la relecture des listes de ports de VLAN.

**Refusé, quoi qu’on coche** (la même liste stricte que pour la désactivation d’un port, plus ceci) :

* un port trunk ou un membre d’un EtherChannel ou d’une agrégation de liens (pas de VLAN d’accès unique à changer : coupez-le plutôt à la main),
  le port de gestion, un port miroir, le port où se trouve DENIS lui-même ou la passerelle ;
* une liaison montante, un port avec un voisin CDP ou un port dont le commutateur n’a pas dit le type porte les mêmes avertissements à cocher que
  pour la coupure d’un port, et est refusé de toute façon quand plus d’un appareil est derrière (ci-dessous) ;
* un port avec **plus d’un appareil** derrière lui (un concentrateur, un téléphone avec un PC), ou un voisin LLDP (un téléphone ou un
  point d’accès), ou du trafic de plus d’un VLAN appris dessus, ou des tables lues seulement en partie ;
* un **VLAN voix** sur le port (Cisco `vmVoiceVlanId`) ; un commutateur Cisco qui ne répond pas est refusé aussi ;
* un port dont le VLAN n’est pas un VLAN d’accès fixe unique (Cisco `vmVlanType` autre que statique, donc VMPS ou plusieurs VLAN), ou
  dont le commutateur n’a pas dit le VLAN ;
* **authentification 802.1X ou MAC** active sur le port (IEEE8021-PAE-MIB `dot1xAuthAuthControlledPortControl` indique *auto*
  tant que `dot1xPaeSystemAuthControl` est activé). Un commutateur Cisco qui ne répond pas est refusé ; sur le commutateur d’un autre fournisseur DENIS
  ne peut pas le dire, et c’est à la place un avertissement que vous devez cocher ;
* un VLAN de quarantaine qui **n’existe pas sur le commutateur** (lu dans la liste des VLAN du commutateur, Cisco `vtpVlanState`), ou
  que DENIS n’a pas pu rechercher ;
* un port **déjà dans le VLAN de quarantaine** ;
* aucun VLAN de quarantaine défini pour le commutateur, ou la case *testé* manquante.

Un avertissement que vous devez cocher : un appareil **OT** derrière le port (profil de discrétion OT), et les cas
ci-dessus marqués comme avertissements. Un **serveur DNS ou d’annuaire** derrière le port est aussi un tel
avertissement, pour la quarantaine et pour *Désactiver le port* (4.10.1, code `server_behind_port`) : il quitte le
réseau avec le port.

**Rebond** (désactivé par défaut). La boîte de dialogue peut couper et rallumer le port une fois après le déplacement (`ifAdminStatus` down, puis up)
pour que l’appareil redemande une adresse, et fait de même après le retour. Laissez-le désactivé pour un appareil avec une
adresse statique ou un appareil OT : il est simplement coupé jusqu’à la restauration du port. Si l’authentification 802.1X ou MAC est
active sur le port, le commutateur peut annuler la modification de lui-même ; DENIS enregistre alors la modification comme retirée ailleurs et ne la
répète pas. Si le port ne peut pas être rallumé après le rebond, DENIS annule le déplacement et essaie de le rallumer.
Le rebond n’a pas été essayé sur un appareil réel.

**Annulation.** L’ancien VLAN du port est enregistré. À la levée ou à la fin du temps, DENIS remet le port **seulement s’il
est toujours dans le VLAN de quarantaine** ; un port que quelqu’un d’autre a déplacé est laissé où il est. La modification n’est que dans la
configuration en cours (DENIS ne l’enregistre jamais), un redémarrage du commutateur remet donc le port dans son VLAN enregistré.

### Levée et relecture : ce que DENIS vérifie (4.5)

Ces règles ont été ajoutées en 4.5 (audit des états). Elles ont été testées contre le commutateur de substitution des propres tests de DENIS, et non sur un
commutateur réel.

* **Un rebond interrompu est terminé.** Si DENIS s’arrête entre « port coupé » et « port rallumé » d’un rebond (un redémarrage, une mise à jour,
  un plantage), les étapes de l’action le disent. La levée remet le VLAN et rallume le port, avec l’étape
  « le rebond que DENIS avait commencé n’a pas été terminé ». Un port que quelqu’un a coupé après un rebond qui s’est terminé reste coupé.
  Tant qu’elle n’est pas levée, une telle action est montrée comme **Partiellement fait**, jamais comme en vigueur : le port est dans le VLAN de quarantaine
  mais toujours coupé (4.6.1). Vérifier maintenant et la vérification horaire le disent ; DENIS ne rallume pas le port de lui-même.
* **Un rebond dont la coupure n’a pas eu lieu le dit** avec le résultat : l’appareil peut garder son ancienne adresse jusqu’à ce qu’il la renouvelle.
* **Même commutateur, même adresse.** Chaque action enregistre l’adresse du commutateur. Quand l’entrée du commutateur dans les Réglages pointe
  depuis vers une autre adresse, la levée et la relecture refusent (« les réglages du commutateur ont changé ») et n’envoient rien à la
  nouvelle adresse. Enregistrer un tel changement d’adresse avertit que DENIS ne modifiera pas ces ports à la nouvelle adresse.
* **Une réponse avec une erreur est relue.** Quand le commutateur répond à un SET avec un état d’erreur, DENIS lit le port avec
  l’identifiant de lecture. S’il montre la valeur que DENIS demandait, la modification compte comme faite (note d’étape « le commutateur a répondu avec
  une erreur mais montre la modification »). S’il montre la valeur d’avant, c’est le refus que le commutateur a exprimé. `undoFailed`, ou
  rien de lisible, est « non confirmé », jamais « rien n’a été modifié ».
* **Un port renuméroté est trouvé par son nom.** Quand l’index de l’action ne porte plus le nom du port (pas de persistance
  des ifIndex, un membre de pile renuméroté ou remplacé), la levée et la relecture cherchent le seul port avec ce nom
  et agissent là (étape « port ... moved from index A to index B »). Aucun port, ou plus d’un, avec ce nom : DENIS ne change
  rien et dit de vérifier le port et d’utiliser *Résolu à la main*. Pour un port que le premier contrôle des ports a coupé (avant la 4.2), le même *Résolu à la main* (4.7.0) est la façon de fermer un enregistrement que DENIS ne peut plus lever : il lit d’abord le port et n’écrit jamais sur le commutateur. Une nouvelle action sur le même port à son nouvel index est refusée.
* **Le port de pont doit être le même** (commutateurs qui ne sont pas Cisco). Quand le commutateur associe le port à un autre port de pont
  qu’au moment où DENIS l’a déplacé, la levée refuse et ne change rien.
* **La levée générique est aussi relue avec les listes de ports de VLAN** : un port revenu dans son VLAN mais encore membre non étiqueté
  du VLAN de quarantaine n’est pas signalé comme levé.
* **Davantage de ports de gestion.** Outre `Fa0`, `Gi0/0`, `mgmt0` et `Management*`, les noms `me0`, `me1`, `em0`, `fxp0`,
  `eth0`, `oobm` et `mgmt-intf` sont le port de gestion du commutateur et sont refusés. De même le port qui porte l’adresse à laquelle DENIS
  atteint le commutateur (`ipAdEntIfIndex`, IPv4 uniquement), un port routé.
* **Une séquence d’écritures par commutateur à la fois.** Un blocage, une levée et le test d’écriture standard d’un commutateur s’attendent les uns les
  autres (un blocage ou une levée attend jusqu’à 30 secondes, puis est refusé avant tout envoi ; avant la 4.6.1, il continuait). Le test d’écriture ne choisit jamais un port qui fait l’objet d’une action active de
  DENIS.
* **Une seconde action sur un port** est refusée avec ce que DENIS y fait : désactivé, déplacé vers le VLAN de quarantaine, ou un test
  d’écriture en cours.
* **Utilisateur d’écriture SNMPv3.** L’empreinte qui lie un plan et le test d’écriture du contrôle générique à l’identifiant d’écriture couvre désormais
  aussi le protocole d’authentification, le protocole de confidentialité et le mot de passe de confidentialité. Après la mise à jour vers la 4.5, relancez le
  test d’écriture générique sur un commutateur SNMPv3 qui utilise le contrôle générique.

DENIS remarque un redémarrage du commutateur à la relecture suivante (voir plus haut, *Un port est revenu après un redémarrage du commutateur*) ; il ne regarde pas si quelqu’un a enregistré la configuration en cours.

### Ce qui est vérifié, et ce qui ne l’est pas

Testé sur un vrai Catalyst WS-C2960X-48TS-L (IOS 15.2(7)E4), SNMPv2c et SNMPv3 (SHA-1, AES-128) : le port a été déplacé vers
le VLAN de quarantaine (`show vlan id` l’a confirmé), est revenu à la levée, la durée a pu être prolongée, le bouton Lever
a fonctionné, une liaison montante a été refusée, et un appareil s’annonçant par LLDP a été placé par son nom. Le reste a été testé contre un
commutateur de substitution dans les propres tests de DENIS (plan, application, expiration, dérive, chaque refus, une réponse ou requête perdue, la relecture
avant l’écriture, la règle d’une action par port). Sur le 2960-X :

* `vmVlan` est modifiable avec une communauté en lecture-écriture ou un utilisateur d’écriture SNMPv3, l’écriture exige que la vue inclue
  `1.3.6.1.4.1.9.9.68.1.2.2.1.2`, et le nouveau VLAN prend effet dans la configuration en cours.
* `vmVlanType` indique static(1) sur un port d’accès ; `vmVoiceVlanId` répond et indique « aucun » (DENIS traite 4095 et 4096
  et tout ce qui est hors de 1 à 4094 comme aucun) sans VLAN voix.
* `dot1xPaeSystemAuthControl` et `dot1xAuthAuthControlledPortControl` répondent, et un port MAB ou 802.1X indique *auto*. (Sur IOS,
  MAB exige `dot1x system-auth-control`.) S’ils ne répondent pas, une quarantaine sur un commutateur Cisco est refusée : c’est
  l’issue sûre, pas un défaut.
* `vtpVlanState` pour le domaine de gestion 1 dit operational(1) pour un VLAN existant (un commutateur VTP transparent aussi).

**Non essayé :** `dot1qPvid` sur un commutateur qui n’est pas Cisco (certains commutateurs exigent aussi l’appartenance en sortie) ; le rebond sur un
appareil réel ; si un blocage survit à un redémarrage du commutateur sur un commutateur quelconque.

## Expérimental : contrôle SNMP générique (tout commutateur qui n’est pas sous Cisco IOS)

**Expérimental (4.3). Testé contre des commutateurs simulés uniquement. Aucun modèle de commutateur n’est encore validé.** DENIS n’a un adaptateur
de fournisseur que pour Cisco IOS. Sur tout autre commutateur administrable, l’action *Déplacer le port dans le VLAN de quarantaine* passe par
le **contrôle SNMP générique** : une écriture standard, Q-BRIDGE-MIB `dot1qPvid` (RFC 4363), et rien d’autre. Un commutateur peut
accepter cette écriture et faire autre chose (ne modifier le port qu’en partie, le garder aussi dans son ancien VLAN, la refuser à moins que
le port soit déjà membre du nouveau VLAN), cette voie est donc gardée plus strictement que toute autre.

*Désactiver le port* (`ifAdminStatus`) n’est **pas** modifié par ceci : c’est la même écriture standard sur toutes les marques, validée sur un
D-Link DGS-1100-08V2, avec toutes ses gardes habituelles.

### Ce qui doit être vrai avant que DENIS déplace un port

Tout ceci, vérifié quand le plan est fait et de nouveau juste avant l’écriture :

1. **Le contrôle générique est activé pour ce commutateur.** Il est **désactivé par défaut**. *Réseau → Équipements* → le menu
   ⋯ du commutateur → **Contrôle générique expérimental…** → **Activer…**. La boîte de dialogue nomme les risques ; vous tapez le nom du commutateur et
   votre mot de passe. Il est lié à l’adresse du commutateur. Le désactiver se fait en un clic et ne demande rien d’autre. Audité sous
   `nac.generic.control`.
2. **Le test d’écriture générique a réussi** sur ce commutateur tel qu’il est maintenant (ci-dessous). Une nouvelle adresse, un nouvel identifiant d’écriture, ou une
   marque ou un modèle différent dans les réponses du commutateur rendent le test périmé, et DENIS refuse jusqu’à ce qu’il réussisse de nouveau. Un nouveau
   test qui ne se termine pas, ou dont le résultat ne peut pas être enregistré, suspend aussi l’ancienne réussite (4.10.1).
3. **Les actions expérimentales sont autorisées** (*Réglages → Politique de réponse*, *Autoriser les actions
   expérimentales (usage en laboratoire)*), sauf si le modèle figure dans la table des validations (vide aujourd’hui).
4. **Une personne le demande.** Une règle ou Autopilot n’utilise jamais le contrôle générique.
5. **DENIS peut prouver que le port est un port d’accès**, d’après ce que le commutateur lui-même répond (voir
   [switches.md](../switches.md#tout-commutateur-administrable-avec-snmp-standard-expérimental-43)) :
   * le commutateur est lu au niveau *les ports, qui est branché sur chacun et le VLAN de chaque appareil* ;
   * ses listes de ports de VLAN (`dot1qVlanStaticEgressPorts`/`UntaggedPorts`, ou la paire `Current`) ont été lues jusqu’au bout et
     sa table des ports de pont (`dot1dBasePortIfIndex`) les relie aux interfaces ;
   * le port est un membre non étiqueté d’**exactement un** VLAN, étiqueté dans aucun, et ce VLAN est son VLAN de port
     (`dot1qPvid`) ; le VLAN de port actuel juste avant l’écriture est celui qui a été lu ;
   * la place de l’appareil a été lue sur le commutateur, ni placée à la main ni devinée ;
   * rien ne le marque comme autre chose qu’un simple port d’accès : pas de liaison montante, de trunk, d’agrégation, de voisin (LLDP ou CDP) ni
     d’autre équipement derrière lui.
6. Tout ce que la [quarantaine par VLAN](#quarantaine-par-vlan-access_vlan) refuse déjà refuse toujours (DENIS lui-même, la
   passerelle, le chemin vers le commutateur, le port de gestion ou miroir, la liste « Ne pas toucher », plus d’un appareil, un VLAN de quarantaine inconnu ou
   manquant), et l’interrupteur d’urgence, la limite horaire et une action par port s’appliquent comme pour toute action.

Tout ce qui ne peut pas être montré est un refus avec son motif dans le plan ; rien n’est deviné.

### Ce que DENIS fait, et comment il le vérifie

1. Le plan enregistre le VLAN du port (la valeur à restaurer) dans l’enregistrement de l’action **avant** que quoi que ce soit soit écrit.
2. DENIS écrit `dot1qPvid.<bridge port> = <quarantine VLAN>` avec l’identifiant d’écriture.
3. Il relit le VLAN de port **et** les listes de ports de VLAN : le port doit être un membre non étiqueté (et en sortie) du
   VLAN de quarantaine et ne plus être un membre non étiqueté de son ancien VLAN. Si le commutateur a pris le VLAN de port mais que ses listes n’ont
   pas suivi, DENIS remet aussitôt le port et l’action **échoue**. Aucune réponse, ou une relecture qui ne montre pas la
   modification, laisse l’action **non confirmée** ; elle n’est jamais signalée comme appliquée.
4. **La levée** (à la main, à la fin du temps, après un redémarrage de DENIS) réécrit **le VLAN enregistré**, jamais une
   valeur par défaut, et seulement tant que le port est toujours dans le VLAN de quarantaine : un port que quelqu’un a déplacé entre-temps est laissé où il est.

Le plan, l’enregistrement de l’action, la liste *Réponses actives* et les entrées d’audit disent **Expérimental** pour chaque déplacement
fait ainsi sur un modèle non validé.

### Le test d’écriture (exécutez-le sur un port libre avant de faire confiance à un commutateur)

*Réseau → Équipements* → le menu ⋯ du commutateur → **Contrôle générique expérimental…** → **Lancer le test d’écriture…**. Il faut que
l’application des mesures soit activée, le contrôle générique activé, un identifiant d’écriture, et un VLAN de quarantaine défini (et existant) sur
le commutateur.

* DENIS choisit un **port libre** : un port physique **allumé** mais **sans lien**, sans rien d’appris dessus, sans
  voisin, qui n’est pas un lien vers un autre commutateur, pas un port miroir et qui n’est pas utilisé par une action. (L’API accepte aussi le port
  que vous choisissez, `{"ifindex": 7}`, et le refuse s’il n’est pas libre.) Débranchez un port inutilisé avant de commencer s’il n’y en a
  aucun.
* Contrairement à *Tester l’écriture*, ce test **modifie réellement** le port libre, un instant : il le coupe et le rallume, puis le déplace
  vers le VLAN de quarantaine et le remet, en relisant chaque étape sur le commutateur, listes de ports de VLAN comprises. Les valeurs
  d’origine sont écrites dans le journal d’audit (`nac.generic.write_test.start`) avant la première écriture ; si un lien monte sur le
  port pendant le test, DENIS s’arrête.
* Depuis la 4.3.0, chaque sorte d’écriture (coupure, déplacement du VLAN) passe aussi par **le registre des actions comme une
  vraie action** : une ligne avec la valeur d’origine est écrite avant l’écriture, et n’est fermée que quand le port est relu tel qu’il
  était. Une ligne qui reste ouverte (DENIS arrêté au milieu, ou le commutateur n’a pas confirmé que le port est revenu) est terminée par
  la même tâche d’expiration que toute action, au plus tard environ dix minutes après et de nouveau après un redémarrage : elle rallume le
  port et le remet dans le VLAN enregistré, et laisse tel quel un port que quelqu’un d’autre a modifié entre-temps. Ces
  lignes sont marquées **Test d’écriture** dans *Réponses actives* et `test: true` dans le journal d’audit, ne portent aucun appareil, et ne sont pas
  comptées une seconde fois dans la limite horaire (le test compte lui-même une fois).
* Le résultat dit, en mots simples : si le commutateur a refusé (une communauté en lecture seule ou mauvaise, une vue sans
  `ifAdminStatus` ou `dot1qPvid`), si le déplacement de VLAN a été propre, si les listes de ports de VLAN du commutateur ont suivi le nouveau
  VLAN de port, et si le port est revenu tel qu’il était. S’il ne l’est pas, vérifiez aussitôt ce port sur le commutateur.

Seul un test réussi permet au contrôle générique d’agir. Le résultat est conservé par commutateur avec la marque, le modèle et le `sysObjectID` contre
lesquels il a été exécuté, et audité sous `nac.generic.write_test`.

### Signaler ce que votre commutateur a fait

Chaque résultat aide, un échec autant qu’une réussite : la table des validations ne grandit qu’à partir de vrais essais. Veuillez le
signaler avec le modèle **Integration testing feedback**, comme décrit dans le [guide du testeur](../community-testing.md#5-comment-signaler-ce-que-vous-trouvez) :

* la marque, le modèle et la version de micrologiciel du commutateur, et ce que dit sa carte (*Identifié comme …*, le niveau, *Réponses : …*) ;
* le résultat du test d’écriture : les phrases qu’il a montrées et les valeurs `admin` et `vlan` (`done`, `refused`, `unconfirmed`,
  `inconsistent`, `skipped`) ;
* si vous le pouvez, la sortie des vérifications `snmpwalk` de [switches.md](../switches.md#tout-commutateur-administrable-avec-snmp-standard-expérimental-43)
  pour `dot1qPvid` et `dot1qVlanStatic` avant et après le test ;
* si un appareil mis en quarantaine a réellement perdu son ancien VLAN et obtenu une adresse dans le VLAN de quarantaine.

Retirez les communautés SNMP et les mots de passe SNMPv3 avant de publier quoi que ce soit (voir *Ce qu’il faut retirer avant de partager* dans le
guide du testeur).

## Mises en garde

Voir [Commutateurs](../switches.md#désactiver-un-port) pour le modèle de sécurité (nouvelle interrogation avant le plan, rayon d’impact, les refus contre
l’auto-exclusion, les avertissements à cocher pour les liaisons montantes et les LAG, la détection de dérive).

## 4.6.2 : le test d’écriture standard exige une réponse à son SET

Le test d’écriture standard écrit la valeur qu’un port libre a déjà, relire le port ne permet donc pas de distinguer une écriture appliquée d’une
écriture à laquelle le commutateur n’a jamais répondu (un agent SNMPv2c reste silencieux sur une mauvaise communauté). Depuis la 4.6.2, le test ne réussit que quand le
commutateur a répondu au SET sans erreur ; aucune réponse, ou une réponse qui ne confirme pas la valeur, est « non confirmé » avec la
phrase propre du SET (documenté à partir du code ; qu’une mauvaise communauté reçoive le silence est un comportement SNMP documenté, meilleure estimation
pour un commutateur donné).

## 4.10.1 : une coupure et remise en marche du port qui n’est pas allée au bout

Documenté d’après le code ; pas essayé en arrêtant DENIS avec un vrai commutateur.

Une quarantaine ou sa levée peut couper puis remettre le port. Quand DENIS s’arrête, ou perd son bail, entre les deux
moitiés, le port reste coupé à cause de DENIS. C’est désormais reconnu pour une levée comme pour la quarantaine :
l’action n’est pas « levée » tant que le port est coupé, la vérification régulière le montre comme un écart, et la
levée suivante remet le port en marche. Un port qu’une personne a coupé après une coupure et remise terminées reste
coupé, comme avant. Quand le commutateur ne dit pas si le port est en marche, une étape le dit ; ce n’est pas
enregistré comme « coupé ».

## 4.10.1 : un serveur DNS ou d’annuaire derrière le port

Couper un port et le déplacer vers le VLAN de quarantaine avertissent quand un serveur DNS ou d’annuaire (Active
Directory) est derrière le port : un serveur dont une personne a défini le type, ou un appareil qui n’en a l’air que
par un port ouvert ou un type deviné. Vous cochez l’avertissement pour continuer ; l’automatisation ne le fait jamais.
Quand les détails d’un appareil derrière le port ne peuvent pas être lus, le plan refuse. Un serveur devenu connu
entre le plan et l’application arrête l’application, et rien n’est envoyé au commutateur.

<!-- source-sha256: 07a813d13f10a13efee0019fec5bd332cedabeb8cfc08de8b0a11e045608fbde -->
