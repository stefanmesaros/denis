# Commutateurs et topologie physique (SNMP)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/switches.md) fait foi.*

*Réseau* → **Carte** est une seule carte : vos équipements (commutateurs, pare-feu, routeurs, points d’accès, contrôleurs) avec les câbles
qui les relient, chacun marqué confirmé, meilleure estimation ou défini à la main (voir ci-dessous) et, quand vous les demandez, les appareils sous
chaque port de commutateur. Cliquez sur un commutateur pour voir ses ports et ce qui est branché sur chacun ; **Équipements** montre les mêmes ports sous forme de grille. Il
faut pour cela que vos commutateurs répondent en SNMP, vous indiquez donc à DENIS lesquels lire.

![Réseau → Équipements : les commutateurs que DENIS lit, et une ligne de contrôleur UniFi ouverte](../../docs/img/network-equipment.png)

## Ce que DENIS lit

Pour chaque commutateur que vous ajoutez (*Réseau* → **Équipements** → **Ajouter un équipement…**), DENIS lit, et ne fait que lire, toutes les quelques minutes :

| MIB | À quoi elle sert |
|---|---|
| system (`sysDescr`, `sysName`) | le nom et la description du commutateur |
| IF-MIB (`ifName`, sinon `ifDescr` ; `ifAlias`, `ifOperStatus`, `ifAdminStatus`, `ifType`, `ifHighSpeed`) | les ports : nom, libellé que quelqu’un a tapé, actif ou inactif (lien), allumé ou éteint (administrativement), physique ou non, vitesse |
| LLDP-MIB (`lldpRemTable`, `lldpLocChassisId`) | ce que chaque port voit à l’autre bout du câble : un autre commutateur, un point d’accès, un téléphone, tel que cet appareil s’annonce lui-même |
| Q-BRIDGE-MIB (`dot1qTpFdbPort`), sinon BRIDGE-MIB (`dot1dTpFdbPort`) | la table de transfert : quelle adresse MAC a été apprise sur quel port |

Là où le commutateur les a, une interrogation lit aussi à quoi sert le port : l’agrégation de liens (IEEE8023-LAG-MIB
`dot3adAggPortAttachedAggID`, IF-MIB `ifStackStatus`) et les voisins CDP (CISCO-CDP-MIB `cdpCacheTable`), et sur **Cisco
IOS** le mode trunk 802.1Q de chaque port (CISCO-VTP-MIB `vlanTrunkPortDynamicStatus`) et la liste des VLAN (CISCO-VTP-MIB
`vtpVlanTable`, sinon les VLAN d’accès des ports). Le contrôle des ports les utilise pour avertir au sujet des trunks, des membres d’agrégation et de
l’infrastructure (à la main seulement, avec des avertissements à cocher) ; rien d’autre ne s’en sert.

Avec l’état des ports activé pour un commutateur (Expérimental, 4.6.0), la même lecture prend aussi les compteurs de trafic et d’erreurs de
ses ports et la durée de fonctionnement du commutateur, en lecture seule : voir [État des ports](#état-des-ports--trafic-erreurs-et-redémarrages-expérimental-460).

Une interrogation ne fait jamais que lire, toujours avec la communauté en lecture (SNMPv2c) ou l’utilisateur en
lecture (SNMPv3). DENIS écrit **trois objets** et rien d’autre : `ifAdminStatus` d’**un seul port** (le couper et le remettre) et, pour le
VLAN de quarantaine, `vmVlan` (Cisco IOS) ou `dot1qPvid` (autres commutateurs, expérimental) d’**un seul port**. Uniquement
pour un commutateur auquel vous avez donné une **communauté d’écriture** ou un **utilisateur d’écriture** distinct, et uniquement
quand un **administrateur le demande et le confirme** avec son mot de passe (voir [Désactiver un port](#désactiver-un-port)), quand
une durée que vous avez fixée se termine, ou quand vous laissez [l’automatisation](enforcement.md#automatisation) le faire. Un commutateur sans communauté d’écriture n’est jamais écrit. SNMPv2c ne chiffre ni ne
signe ses réponses (documenté, RFC 3584 et RFC 3414) : quiconque se trouve sur le chemin entre DENIS et le commutateur
peut les lire et les modifier, y compris les tables qui disent qui est branché où. Pour un commutateur dont DENIS peut
couper des ports, utilisez SNMPv3 avec authentification et chiffrement, ou gardez sa gestion sur un réseau à part. Le
plan d’une action de port sur un commutateur lu par SNMPv2c le dit aussi (4.10.1). Une table qu’un commutateur
n’implémente pas est simplement omise ; seul un commutateur qui ne répond pas du tout est une erreur, affichée sur la
ligne du commutateur avec la raison.

## Tout commutateur administrable avec SNMP standard (Expérimental, 4.3)

Un commutateur qui n’est pas sous Cisco IOS n’a besoin d’aucune prise en charge particulière pour être **lu**. DENIS lit les tables standard listées ci-dessus pour
toute marque, nomme la marque et indique dans le détail du commutateur (*Réseau* → *Équipements*, ouvrez la ligne du commutateur) ce qu’il
a trouvé et ce qu’il ne peut pas faire avec ce commutateur. Rien à cette étape n’écrit sur un commutateur.

**La marque** vient de `sysObjectID` (le nombre après `1.3.6.1.4.1.` est le numéro d’entreprise SNMP du fournisseur) et de
`sysDescr`, par une table d’environ 80 lignes dans le programme (`src/snmp_profile/vendors.tsv`) : Cisco, HPE et Aruba
(ArubaOS-Switch, ArubaOS-CX), Juniper, MikroTik, Ubiquiti, Netgear, TP-Link, D-Link, Zyxel, Dell, Extreme, Huawei, Fortinet
(FortiSwitch) et quelques autres. Le modèle est une meilleure estimation tirée de la description (ou d’ENTITY-MIB `entPhysicalModelName`) et peut être
vide. Un commutateur que personne n’a listé est quand même lu : le détail dit « fabricant non reconnu » et continue avec les tables standard.
La marque ne change aucun comportement ; elle est seulement affichée.

**Ce qui est lu, et ce que chaque table apporte :**

| Table | Ce que DENIS en tire |
|---|---|
| IF-MIB `ifTable` / `ifXTable` | les ports : nom, lien, vitesse, allumé ou éteint |
| BRIDGE-MIB `dot1dBasePortIfIndex`, `dot1dTpFdbPort` | quelle interface est chaque port de pont ; l’ancienne table de transfert |
| Q-BRIDGE-MIB `dot1qTpFdbPort`, `dot1qVlanFdbId`, `dot1qPvid`, `dot1qVlanStaticName` | qui est branché sur quel port, dans quel VLAN ; le VLAN d’accès de chaque port |
| Q-BRIDGE-MIB `dot1qVlanStaticEgressPorts`, `dot1qVlanStaticUntaggedPorts` (sinon `dot1qVlanCurrentEgressPorts` et `dot1qVlanCurrentUntaggedPorts`) | de quels VLAN chaque port est membre **étiqueté** et membre **sans étiquette VLAN** |
| LLDP-MIB | les voisins que chaque port voit |
| ENTITY-MIB `entPhysicalModelName`, POWER-ETHERNET-MIB | demandés une fois chacun, seulement pour noter si le commutateur les a (et un nom de modèle) |

**Ports d’accès et ports trunk.** Un port étiqueté dans **deux VLAN ou plus** est traité comme un trunk (un avertissement sur les actions de port,
pas de déplacement de VLAN). Un port qui n’est que membre non étiqueté, et seulement quand les deux listes de ports ont été lues jusqu’au bout et que chaque port
de pont a pu être associé à une interface, est enregistré comme n’étant pas un trunk. Un seul VLAN étiqueté ne suffit pas pour parler de trunk, parce qu’un port
de téléphone a le même aspect. Tout le reste demeure inconnu, comme avant.

**Limites.** Chaque requête est bornée de la même façon que le reste de l’interrogation (lignes, temps et octets par table ; les listes de ports
des VLAN sont coupées à 1 024 octets chacune, 2 000 ports et 4 094 VLAN). Une table que le commutateur ne propose pas est omise et nommée dans le
détail du commutateur, jamais une erreur ; une table coupée à une limite est affichée comme incomplète, et une table qui n’est que partiellement là (par exemple des listes de
ports qui ne peuvent pas être rattachées à des interfaces parce que le commutateur ne donne aucune correspondance des ports de pont) compte comme partielle : DENIS le dit alors et
n’agit pas sur ces ports. Les commutateurs « intelligents » simples (la famille D-Link DGS-1100 en est l’exemple) n’implémentent souvent qu’une partie de
Q-BRIDGE-MIB, ou rien au-delà de la table des interfaces.

**Contrôle des ports sur ces commutateurs.** La coupure d’un port utilise l’écriture standard d’`ifAdminStatus` sur toute marque (validée
sur un D-Link DGS-1100-08V2). Le déplacement d’un port dans le VLAN de quarantaine sur un commutateur qui n’est pas sous Cisco IOS passe seulement par le
**contrôle SNMP générique expérimental** (4.3) : désactivé par défaut et activé commutateur par commutateur par un administrateur, seulement après un
test d’écriture réussi sur un port libre, seulement sur les ports d’accès que cette lecture prouve (listes de ports de VLAN complètes, un seul VLAN non étiqueté
qui est le `dot1qPvid` du port, aucun étiqueté, l’emplacement de l’appareil lu sur le commutateur), avec les listes de ports relues
après l’écriture. Voir [Contrôle des ports : commutateurs SNMP](nac/snmp.md#expérimental--contrôle-snmp-générique-tout-commutateur-qui-nest-pas-sous-cisco-ios)
pour les étapes, le test d’écriture et la façon de signaler ce que votre commutateur a fait.

**Comment vérifier ce que votre commutateur répond**, depuis n’importe quelle machine qui peut l’interroger (remplacez la communauté et l’adresse ; ajoutez les options `-v3`
pour SNMPv3). Si une ligne n’affiche rien, DENIS n’obtiendra pas non plus cette table :

```
snmpget  -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.1.2.0                  # sysObjectID: the make
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.31.1.1.1.1             # ifName: the ports
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.1.4.1.2             # dot1dBasePortIfIndex: bridge port -> interface
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.2.2.1.2         # dot1qTpFdbPort: who is plugged in where, with the VLAN
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.4.3.1.2             # dot1dTpFdbPort: the older table
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.4.5.1.1         # dot1qPvid
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.4.3.1           # dot1qVlanStatic: names, egress and untagged port lists
snmpwalk -v2c -c COMMUNITY SWITCH 1.0.8802.1.1.2.1.4.1.1.9           # lldpRemSysName: LLDP neighbours
```

Les mêmes réponses peuvent être enregistrées sous forme de vidage brut pour un rapport de bogue (*Lire maintenant* d’un administrateur avec `?raw=1`, voir la page de l’API) ;
il ne contient jamais de communauté.

### Ce que DENIS peut lire sur un commutateur

Après chaque lecture, le détail du commutateur (*Réseau* → *Équipements*, ouvrez la ligne) liste en mots simples ce que ce commutateur a répondu
et ce qu’il n’a pas répondu, pour toute marque, listée ou non. Une marque que personne n’a listée est lue par les tables standard de la même façon, est
marquée **Lecture des ports SNMP : expérimental** et n’a aucun contrôle des ports. La marque n’est pas affichée sur un routeur ou un pare-feu que DENIS n’utilise pas comme commutateur, sur
un équipement qui a son propre connecteur, ni sur le D-Link DGS-1100, dont la coupure et la remise en service d’un port sont vérifiées. Une ligne n’est affichée que pour ce que le commutateur a réellement répondu :

* **Ports** (IF-MIB) : nom, lien, vitesse, allumé ou éteint.
* **Qui est branché sur quel port** (BRIDGE-MIB `dot1dTpFdbPort`, Q-BRIDGE-MIB `dot1qTpFdbPort` ; sur Cisco IOS une table par VLAN, lue avec `community@vlan` ou le contexte SNMPv3 `vlan-<id>`), et **le VLAN de chaque appareil**.
* **VLAN** : la liste et les noms (`dot1qVlanStaticName`), et à quels VLAN appartient chaque port, étiqueté ou non (`dot1qVlanStaticEgressPorts` / `dot1qVlanStaticUntaggedPorts`, `dot1qPvid`).
* **Voisins** : LLDP (LLDP-MIB `lldpRemTable`), et CDP sur Cisco.
* **Power over Ethernet** (POWER-ETHERNET-MIB) : si le commutateur y répond. En lecture seule.

Quand une table manque, une courte raison est affichée à la place (par exemple *pas de table de transfert par SNMP*, *LLDP est désactivé ou non
proposé*, *la table des VLAN n’a répondu qu’en partie*). Preuve : **documenté** (les noms de tables et les OID sont les MIB standard, RFC 4188,
RFC 4363, RFC 3621, IEEE 802.1AB) ; **vérifié** (2026-10 : Cisco Catalyst 2960-X et D-Link DGS-1100-08V2, voir ci-dessous) ; toute autre marque est
**meilleure estimation** tant qu’un commutateur réel de cette marque n’a pas répondu.

### Jonction des ports : le port d’un point d’accès ou d’un commutateur qu’un contrôleur n’a pas nommé

Un contrôleur (FortiGate, Meraki, Omada, UniFi, Catalyst 9800) dit souvent sur quel commutateur est accroché un point d’accès, mais pas sur quel
port. Quand ce commutateur est l’un de ceux que DENIS lit par SNMP, DENIS complète le port à partir de ce que le commutateur lui-même montre. Il utilise ce qui
est déjà lu (aucune interrogation supplémentaire), et seulement quand la réponse est certaine :

* **D’abord par LLDP :** le commutateur liste le point d’accès comme voisin sur un seul port (son identifiant de châssis est l’adresse MAC de l’appareil, ou
  son nom système est le nom de l’appareil). **Sinon par la table MAC :** l’adresse MAC de l’appareil est apprise sur exactement un port
  qui est un simple port d’accès.
* **Jamais deviné :** le port reste vide quand l’adresse MAC est vue sur deux ports, seulement sur des liaisons montantes ou des trunks, ou pas du tout ; quand
  le contrôleur a déjà donné un port ; quand le lien est un maillage Wi-Fi ; ou quand le parent n’est pas un commutateur que DENIS lit (un port d’un autre
  commutateur serait la mauvaise boîte).
* **Sur la carte :** le lien montre le port, et la ligne dit *port appris depuis <switch> via LLDP* (ou *via la table MAC*) au lieu de
  *signalé par le contrôleur*. Ce n’est qu’un affichage ; rien n’est bloqué ni modifié à cause de cela, et il disparaît quand le
  commutateur ne montre plus l’appareil. `GET /api/topology/controller-clients` le porte comme `infra[].uplink.port`, avec
  `uplink.via` réglé sur `learned from <switch> by lldp` ou `learned from <switch> by mac table`.
* **Limites :** **meilleure estimation** : l’adresse MAC que le contrôleur donne pour un point d’accès est celle que son commutateur apprend. Certains points
  d’accès utilisent une autre adresse MAC de base sur leur port Ethernet ; dans ce cas rien n’est trouvé et le port reste vide. **vérifié** : pas
  encore sur du matériel réel (testé avec des fixtures enregistrées seulement).

### Vérifié avec

**Non vérifié sur du matériel réel.** La lecture générique d’un commutateur est testée avec un commutateur simulé et avec des réponses enregistrées
seulement : des commutateurs simulés de type HPE ProCurve, Juniper EX, MikroTik CRS et D-Link DGS-1100 (dont un qui n’implémente qu’une
partie de Q-BRIDGE-MIB), une copie faite à la main des réponses du D-Link DGS-1100-08V2, et des réponses hostiles (déchets, listes démesurées,
types erronés). La ligne du commutateur porte donc la marque **Lecture des ports SNMP : expérimental** pour toute marque qui n’est pas sous Cisco IOS (sauf le D-Link DGS-1100, dont la lecture des ports est vérifiée, et les routeurs et pare-feu que DENIS n’utilise pas comme commutateurs). Les lectures réelles du Cisco
Catalyst 2960-X et du D-Link DGS-1100-08V2 décrites sous [Ce qui est vérifié, et ce qui ne l’est pas](#ce-qui-est-vérifié-et-ce-qui-ne-lest-pas)
sont plus anciennes et concernent la lecture propre à Cisco et les ports de ce D-Link ; les listes de ports des VLAN, la table des marques et la
règle de trunk ci-dessus n’ont encore été vues sur aucun commutateur réel. Le déplacement de VLAN générique expérimental et son test d’écriture sont testés
de la même façon seulement (un commutateur de type D-Link DGS-1100 dont les listes de ports suivent une écriture de `dot1qPvid`, un dont les listes ne suivent pas, un avec une
partie de Q-BRIDGE-MIB, les réponses enregistrées du DGS-1100-08V2, des écritures perdues et refusées, des communautés en lecture seule et erronées) ; aucun modèle
n’est validé. Merci de signaler ce que montre votre commutateur.

### TP-Link sans contrôleur (4.4)

Les petits appareils TP-Link (points d’accès Omada EAP en mode autonome, commutateurs Easy Smart et JetStream, routeurs Archer) n’ont aucune
interface REST que DENIS connaisse, et **DENIS n’en invente pas**. Ce qu’il fait avec eux est ce qu’il fait avec tout appareil :
le SNMP standard là où l’appareil le propose, LLDP, et ce qu’il voit sur le réseau. Chaque affirmation de cette page est étiquetée
**documenté** (dans une page que TP-Link publie, lue le 2 novembre 2026), **meilleure estimation** (mémoire, retours du terrain, noms de produits : non
vérifié) ou **vérifié** (sur du matériel réel, avec une date). **Rien ici n’est vérifié : aucun commutateur ni point d’accès TP-Link n’a été
interrogé par DENIS.**

| Quoi | Étiquette | Source et détail |
|---|---|---|
| Le numéro d’entreprise SNMP de TP-Link est 11863. | documenté | FAQ TP-Link 1330 (objets CPU et mémoire des commutateurs T1600/T2600, `1.3.6.1.4.1.11863.6.4...`). DENIS nomme un appareil `TP-Link` à partir d’un `sysObjectID` sous `1.3.6.1.4.1.11863` (`src/snmp_profile/vendors.tsv`). |
| Les commutateurs JetStream proposent SNMP v1/v2c (Maintenance, SNMP), avec des communautés en lecture seule ou en lecture-écriture. | documenté | FAQ TP-Link 3282 (VLAN par SNMP sur un commutateur JetStream). SNMP v3 n’y est que mentionné, avec un renvoi au guide. |
| La même FAQ lit les VLAN d’un commutateur JetStream avec les fichiers MIB propres à TP-Link, téléchargés par modèle. | documenté | DENIS lit à la place la Q-BRIDGE-MIB standard ; qu’un modèle JetStream la remplisse est une **meilleure estimation**. |
| Un EAP autonome a une page SNMP parmi ses fonctions de gestion (EAP225 3.0 et EAP245 3.0 sont nommés). | documenté | Guide de démarrage rapide des EAP autonomes de TP-Link. Les MIB auxquelles il répond **ne sont pas documentées** dans ce que DENIS a pu vérifier. |
| Les modèles JetStream répondent aux tables de transfert standard IF-MIB, BRIDGE-MIB/Q-BRIDGE-MIB et à LLDP-MIB. | meilleure estimation | Les fixtures des tests de DENIS sont construites à partir des noms de produits TP-Link, non capturées. DENIS lit la table qui répond et dit dans le détail du commutateur lesquelles ont répondu. |
| Les commutateurs Easy Smart (`TL-SG105E`, `TL-SG108E`, `TL-SG1016DE`, ...) répondent peu ou pas en SNMP. | meilleure estimation | Les fiches de vente et un témoignage d’utilisateur se contredisent. DENIS lit ce qui répond ; un commutateur qui ne répond qu’à `ifTable` est lu comme « ports seulement », sans placement. |
| Un EAP autonome n’est pas un commutateur SNMP ; DENIS le voit par capture passive, DHCP et LLDP. | meilleure estimation | Voir ci-dessous. |
| L’écriture d’`ifAdminStatus` (coupure de port) fonctionne sur tout modèle TP-Link. | **non documenté** | Aucune page TP-Link trouvée par DENIS ne le dit. Le contrôle des ports par le chemin générique reste **Expérimental** pour tout modèle TP-Link. |

**Comment un appareil TP-Link est reconnu.** Trois indices indépendants, chacun un vote, aucun un ordre : la **marque** d’après `sysObjectID` et
`sysDescr` (les lignes de l’entreprise 11863 : `t1600`, `t2600` et `t3700` JetStream, `sg3` JetStream administrable, `sg2` JetStream intelligent,
`sg10` Easy Smart, `eap` point d’accès autonome, `archer` routeur : les mots sont une **meilleure estimation** d’après les noms de produits) ; l’**adresse
matérielle** (le fabricant de l’OUI, « TP-LINK TECHNOLOGIES » est un faible indice d’« appareil réseau », « TP-Link Systems » est l’activité de maison connectée
Kasa/Tapo et se lit comme IoT) ; et le **nom d’hôte** que l’appareil annonce quand il prend une adresse (`EAP245`, `TL-SG3428`,
`Archer_C7` : un modèle suivi d’un nombre, **meilleure estimation**). Un simple `eap` ou `tl-` dans un nom ne suffit pas.

**Un EAP en mode autonome.** Sans Omada, DENIS n’a aucune liste de clients pour lui : un EAP autonome ne liste ses clients que sur sa propre page
web (**meilleure estimation** ; TP-Link documente que la page web autonome gère le point d’accès lui-même et n’est pas accessible tant qu’un contrôleur le gère). DENIS voit le point d’accès comme un
appareil (son adresse par DHCP ou capture, son modèle par son nom), voit les clients tels qu’ils apparaissent sur le réseau, et voit sa
position quand le point d’accès ou le commutateur auquel il est accroché annonce LLDP. Il ne peut pas lister les clients Wi-Fi de ce point d’accès,
ne peut pas dire quel SSID un client utilise, et ne peut pas bloquer ni déconnecter un client par lui. Pour cela, adoptez le point d’accès dans un
contrôleur Omada et utilisez le [connecteur Omada](nac/omada.md). Si le point d’accès répond en SNMP, les tables standard qu’il propose sont
lues comme celles de tout commutateur ; qu’il le fasse est une **meilleure estimation**.

**Modèles TP-Link connus pour répondre / non essayés.** *Connus pour répondre :* aucun. Aucun appareil TP-Link n’a été interrogé ; les tests utilisent des fixtures
construites. *Documentés pour proposer SNMP :* les commutateurs JetStream (FAQ 3282 : T1600/T2600 nommés pour les objets CPU et mémoire dans la FAQ 1330) et les EAP autonomes (EAP225 3.0, EAP245 3.0 nommés dans le guide de démarrage rapide). *Pas essayés du tout :* tous les modèles, en particulier les
familles JetStream SG2/SG3/T3700, Easy Smart (TL-SG105E, TL-SG108E, TL-SG1016DE et similaires), les EAP autonomes de toutes
générations et les routeurs Archer. Un rapport de ce que `snmpwalk` montre sur l’un d’eux (les commandes ci-dessus) est le moyen le plus rapide de
sortir un modèle de ce paragraphe.

## Mise en place

Pour les deux commutateurs testés sur du matériel réel, il existe une configuration rapide pas à pas, avec les commandes du commutateur, les champs de DENIS, un premier test et les problèmes courants : [Cisco Catalyst 2960-X](nac/snmp.md#configuration-rapide--cisco-catalyst-2960-x) et [D-Link DGS-1100](nac/snmp.md#configuration-rapide--d-link-dgs-1100). Les étapes générales suivent.

1. Sur le commutateur, créez un **utilisateur SNMPv3 en lecture seule** (recommandé, voir [SNMPv3](#snmpv3)) ou une **communauté SNMP v2c
   en lecture seule**, et n’autorisez **que l’adresse du serveur DENIS** à l’utiliser (une liste d’accès sur le commutateur). En v2c la
   communauté circule sans chiffrement, donnez-lui donc un long nom aléatoire et traitez-la comme un mot de passe que quiconque peut observer
   ce lien pourrait apprendre.
2. *Réseau* → *Équipements* → **+ Ajouter un équipement…**, *Ajouter un commutateur* : un nom, l’adresse du commutateur (`192.168.1.2`, ou
   `192.168.1.2:1161` pour un autre port), la **Version SNMP** (un nouveau commutateur commence à SNMPv3, 4.10.1) et
   la communauté, ou pour SNMPv3 l’utilisateur et ses mots de passe. La communauté et les mots de passe sont stockés
   chiffrés, ne sont plus jamais affichés (laissez-les vides lors d’une modification pour les garder) et
   n’apparaissent jamais dans le journal d’audit.
3. Appuyez sur **Lire maintenant**. Il dit combien de ports, de voisins et d’adresses MAC ont été lus, ou pourquoi pas (« aucune réponse de
   l’appareil » : vérifiez que SNMP est activé, la communauté, et que le port UDP 161 est joignable depuis le serveur DENIS).
4. Ouvrez **Réseau** → *Carte* pour voir les commutateurs et les câbles, et **Réseau** → *Équipements* (ouvrez la ligne du commutateur) pour voir ce qui a été lu. Le panneau propre d’un appareil a un bloc **Emplacement et réponse** qui dit sur quel port il est branché. *Réseau* → *Configuration* passe par ces étapes pour plusieurs commutateurs et un pare-feu.

![Ajouter un équipement : choisissez le produit, et DENIS ne demande que ce dont il a besoin](../../docs/img/network-add-equipment.png)

L’interrogation s’exécute depuis le collecteur DENIS (pas dans une console de lecture `denis serve`). L’intervalle est de 5 minutes par défaut (de 60 à 3600 secondes).

## Désactiver un port

C’est l’une des actions décrites sur la page [Application des mesures](enforcement.md), qui couvre aussi les durées, les autorisations
et les autres connecteurs.

**Par défaut, DENIS ne bloque jamais rien de lui-même** (l’application automatique est un interrupteur distinct, expérimental et désactivé par
défaut, voir [Application des mesures](enforcement.md)). Une personne ayant le rôle d’administrateur demande chaque blocage, un port à la
fois. Elle voit exactement ce qui sera coupé avant de confirmer. Elle confirme avec son mot de passe. Chaque blocage est
journalisé, annoncé sur tous les canaux d’alerte et listé jusqu’à ce que quelqu’un l’annule.

### L’activer (deux fois)

1. *Réglages* → **Politique de réponse** : *Autoriser les administrateurs à bloquer des appareils depuis DENIS* (désactivé par défaut ; ce seul interrupteur couvre aussi
   les connecteurs de pare-feu et de cloud, voir [Zones et politiques](segmentation.md#connecteurs-dapplication)), et le maximum de blocages
   par heure pour l’ensemble des administrateurs (10 par défaut). Le désactiver arrête immédiatement les nouveaux blocages ; il ne remet pas en service
   les ports déjà coupés, et les remettre en service depuis DENIS continue de fonctionner.
2. Par commutateur : *Réseau* → *Équipements* → le commutateur → *Modifier* → **Autoriser DENIS à désactiver des ports sur ce commutateur**, et saisissez une
   **communauté d’écriture**. La ligne de chaque commutateur dit alors *Contrôle des ports* (ou *Contrôle des ports (désactivé)* tant que l’étape 1 est désactivée)
   au lieu de *Lecture seule*. Comme la communauté en lecture, elle n’est plus jamais affichée, jamais journalisée ni auditée (le journal d’audit
   dit seulement `port_control: true`) ; laissez-la vide pour la garder, ou cochez *Supprimer la communauté d’écriture* pour l’effacer. Elle
   peut être la même que la communauté en lecture (certains commutateurs peu coûteux n’en ont qu’une), mais alors chaque interrogation régulière envoie une
   communauté qui peut écrire, et le formulaire le dit.

Recommandé sur le commutateur, **pas encore vérifié par fournisseur** :

* une **communauté d’écriture distincte**, limitée par une liste d’accès à l’adresse du serveur DENIS ;
* là où le commutateur prend en charge les vues SNMP, une vue qui ne permet d’écrire **que `ifAdminStatus`** (`1.3.6.1.2.1.2.2.1.7`) ;
* idéalement, SNMP sur un VLAN de gestion.

SNMP v2c envoie la communauté d’écriture **sans chiffrement** à chaque désactivation ou remise en service d’un port : la même réserve que pour
la lecture, mais pour un identifiant qui peut couper des ports. SNMPv3 (ci-dessous) n’a pas ce problème.

### Qui peut, et comment

Seul un **administrateur** connecté ayant l’autorisation de désactiver des ports : jamais un lecteur ou un éditeur, jamais un jeton API,
jamais sous `--insecure-no-auth`. Un port est coupé depuis le menu **Réagir** (le panneau d’un appareil, ou un port du
tableau des ports d’un commutateur), par la fenêtre de réponse et l’API des actions (`POST /api/nac/actions/plan`, puis
`/api/nac/actions/apply`). Les routes d’avant la 4.2 (`POST /api/nac/plan` et `/api/nac/apply`) sont retirées : elles répondent
HTTP 410 et renvoient à l’API des actions (une seule case y acquittait tous les avertissements, et l’application ne jugeait pas le port à
nouveau). Un port que DENIS a désactivé avant la 4.2 est toujours remis en service, et vérifié, depuis les *Réponses actives*.

DENIS **relit d’abord le commutateur, à l’instant**, et montre un plan construit à partir de cette lecture : le commutateur et le port, chaque
appareil qu’il peut nommer derrière le port, combien d’adresses MAC il ne peut pas nommer, et chaque avertissement et refus. Le plan est
valable **deux minutes** et ne peut être confirmé qu’une fois, seulement par celui qui l’a demandé. La confirmation exige un **motif** (de 3 à 200 caractères) et votre **mot de passe** (les réponses
erronées comptent dans le verrouillage du compte, comme pour redémarrer DENIS). Juste avant d’agir, DENIS lit le port une fois de plus
et refuse si cet index porte maintenant le nom d’un autre port (certains commutateurs renumérotent les ports après un redémarrage ou un changement
de module). Il envoie ensuite le SET et **relit le port** :

* **désactivé** : le commutateur le lit comme coupé ;
* **non confirmé** : le SET ou la relecture n’a pas reçu de réponse claire ; le port est peut-être coupé ou non. Vérifiez le commutateur, ou
  utilisez **Vérifier maintenant** ;
* **refusé** : le commutateur a répondu par une erreur (par exemple « cette communauté ne peut pas écrire ») ; rien n’a changé.

### Ce que DENIS refuse, quoi que vous confirmiez

* se couper soi-même (le verrouillage hors de chez soi) : le port derrière lequel se trouve **DENIS lui-même** (sa propre connexion, et donc la façon dont il
  atteint le commutateur), le port derrière lequel se trouve la **passerelle**, le port derrière lequel le **commutateur modifié** est lui-même
  atteint (sa propre adresse de gestion y est apprise), le **port de gestion** du commutateur (`Fa0`/`FastEthernet0`,
  `Gi0/0`, `mgmt0`) par son nom, et un port marqué comme **destination de miroir (SPAN)** : le couper rend DENIS aveugle, il
  ne verrait plus rien du réseau, pas même ce que fait l’action elle-même ;
* un port qui **mène à un autre commutateur que DENIS lit** (un voisin LLDP, ou le châssis ou l’adresse de gestion de ce commutateur
  appris derrière lui) ou qui est le port **vers la racine de l’arbre couvrant**, à moins que DENIS puisse montrer que son propre chemin vers le commutateur
  passe par un autre port : sa propre adresse matérielle est apprise sur un autre port de ce commutateur, ou, quand DENIS est dans
  un autre réseau et que le commutateur ne l’apprend pas du tout, celle de la passerelle l’est (et pas sur ce port). Code `denis_path`
  (4.2). DENIS ne lit pas la table ARP du commutateur, la passerelle que DENIS connaît tient donc lieu de l’adresse par laquelle le commutateur
  route le trafic de DENIS ; quand DENIS est dans le registre en tant que lui-même et est appris sur un autre port, une liaison montante reste
  possible à la main avec ses avertissements (le D-Link derrière le Catalyst, quand DENIS est branché sur le Catalyst) ;
* le port de l’**appareil que vous utilisez** pour cette requête même (l’adresse de votre session appartient à un appareil derrière le
  port : `own_session`) ;
* une **table de transfert lue seulement en partie** (`snapshot_truncated`) : un parcours Q-BRIDGE ou BRIDGE arrêté à
  une limite, ou les tables par VLAN d’un commutateur Cisco coupées (la limite de lignes, des contextes VLAN qui n’ont
  pas répondu, ou un VLAN non atteint qu’ aucune interrogation n’a encore lu). Une table que le commutateur renvoie
  dans le désordre, cesse de donner, ou ne donne pas alors qu’il l’avait fait à une interrogation antérieure compte
  aussi comme lue en partie ; une table Q-BRIDGE qui ne répond pas n’est jamais remplacée par celle, plus courte, de
  BRIDGE-MIB. Les VLAN non atteints repris de l’interrogation qui les a lus en dernier sont complets. La lecture juste
  avant une action de port parcourt les VLAN d’un commutateur Cisco comme l’interrogation régulière (son propre *VLAN
  lus par interrogation*, en reprenant là où la dernière interrogation s’est arrêtée) ;
* une liste que DENIS ne peut pas lire (le registre, les alertes de conflit d’adresses, les actions actives, les passerelles confirmées, les
  marques de port et les interfaces d’un appareil : `unreadable`) : elle n’est jamais lue comme vide. Les alertes de conflit d’adresses ne sont
  demandées que pour les appareils derrière le port (sa table de transfert, ses voisins LLDP, un appareil placé à la main) :
  une alerte que DENIS ne peut pas lire, ou plus d’alertes sur un appareil qu’une réponse n’en contient sans une qui le nomme,
  refuse le port de cet appareil, pas le reste du commutateur. Quand le menu Réagir ne peut pas juger un port, il le dit
  (`unreadable`) au lieu de l’afficher sans refus ;
* un appareil dont l’identité est douteuse : une alerte de **conflit d’adresses** ouverte, ou sa MAC apprise sur **plus d’un port
  d’accès** à l’instant (clonage de MAC, homme du milieu : le port est peut-être celui de la victime). Trouvez le bon port à la main ;
* un appareil ou une adresse de la liste **« Ne pas toucher »**, ou un appareil protégé derrière le port ;
* tout ce qui n’est pas un **port Ethernet physique** (`ifType` 6) : pas d’interfaces VLAN, de port-channels (`ifType` 161), de boucles locales ni
  le processeur ;
* un appareil qui a **changé entre l’aperçu et la confirmation** : juste avant le SET, DENIS lit la table de transfert du commutateur
  une fois de plus et s’arrête, sans rien changer ni rien écrire, si un appareil prévu n’est plus sur
  le port (débranché, remplacé), est appris ailleurs, ou si un autre appareil est sur le port ;
* un commutateur qui n’a rendu **aucune table de transfert**, ou des entrées de transfert sans correspondance des ports de pont : DENIS ne peut pas dire
  ce qui est sur le port et ne devinera pas. **Beaucoup de commutateurs « intelligents » peu coûteux sont ainsi** (le D-Link DGS-1100-08V2
  en est un) : DENIS lit leurs ports, mais ne peut en désactiver aucun ;
* un appareil que DENIS **ne voit** sur aucun port d’accès à l’instant ;
* un port **déjà coupé** sur le commutateur (pour que l’annulation d’un blocage ne puisse jamais remettre en service un port que quelqu’un
  a coupé exprès), ou dont le commutateur n’indique pas l’état ;
* plus que la limite horaire, une autre action en cours sur le même commutateur, un commutateur sans communauté d’écriture, ou un commutateur
  qui n’est pas lu régulièrement (DENIS ne pourrait pas remarquer le retour du port).

Permis, mais seulement après avoir coché que vous comprenez ce qui est coupé en plus (par exemple *Je comprends que cela coupe tout ce qui se trouve derrière ce port.*) : **plusieurs MAC** derrière le
port (un téléphone de bureau avec un PC derrière, un petit commutateur sous un bureau), un **voisin LLDP qui n’est pas un commutateur** (un
point d’accès : tous les clients sans fil derrière lui), ou **rien observé** sur le port à l’instant.

### Les ports qui ne sont pas de simples ports d’accès : à la main seulement, avec des avertissements à cocher

Jusqu’à la 4.2, ils étaient refusés. Maintenant un administrateur décide, et DENIS avertit fortement (décision du propriétaire du 19 octobre
2026). Chacun est un **avertissement distinct qui doit être coché dans le plan et de nouveau à l’application**, à côté du
motif obligatoire, de votre mot de passe et du nom du port tapé pour confirmer. Chaque avertissement nomme le port, dit combien d’adresses
MAC y sont apprises et quels commutateurs, points d’accès ou autres équipements sont derrière, et ce que sa coupure
coupe :

| Avertissement (code) | Quand |
| --- | --- |
| `uplink` | un voisin LLDP sur le port est un autre commutateur que DENIS lit (seulement quand il est montré que DENIS atteint le commutateur par un autre port ; sinon `denis_path` refuse) |
| `switch_behind` | la MAC de châssis ou l’adresse de gestion d’un autre commutateur que DENIS lit est apprise sur le port (même condition) |
| `trunk` | plus de MAC derrière le port qu’un port d’accès n’en a (24 par défaut ; un administrateur peut l’abaisser, de 1 à 24, avec `trunk_mac_threshold`, jamais le relever) |
| `trunk_port` | le commutateur dit que le port est un **trunk 802.1Q** (Cisco IOS), même avec une seule MAC derrière |
| `lag_member` | le port est membre d’un **EtherChannel/LAG** (sur tout commutateur qui l’indique) |
| `cdp_neighbour` | un appareil Cisco s’annonce sur le port par **CDP** (un commutateur, un point d’accès, un routeur, un téléphone IP Cisco) |
| `class_unknown` | un port Cisco IOS dont le commutateur n’a pas indiqué le mode trunk, sauf si exactement un appareil et aucun voisin sont derrière ; ou n’importe quel port tant que le commutateur n’a donné qu’une partie d’une table qui nomme les voisins, les trunks ou l’agrégation de liens (quand DENIS ne peut pas montrer que son propre chemin vers le commutateur passe par un autre port, une table de voisins lue en partie refuse avec `denis_path`) |
| `behind_port` | tout port que la règle unique des ports n’appelle pas un simple port d’accès (une liaison montante, un trunk, un équipement réseau appris là, l’arbre couvrant, un port marqué comme équipement non géré), avec le nombre et les noms de ce qui est derrière |

Ces ports ne sont **jamais proposés** par DENIS (la fenêtre Réagir les liste sous *À la main seulement*, avec l’avertissement, jamais comme
choix recommandé) et **jamais actionnés par l’automatisation ni Autopilot** : ils n’acceptent jamais un plan qui a un avertissement.
Juste avant l’écriture, DENIS lit le port une fois de plus ; s’il trouve alors une sorte de port dont le plan que vous avez confirmé n’avait pas
averti, il ne change rien et vous demande de refaire le plan. Le déplacement de VLAN reste refusé sur un trunk et sur un membre d’agrégation
(ils n’ont aucun VLAN d’accès unique à changer), et sur tout port avec plus d’un appareil derrière.

L’appartenance à un LAG est lue dans `dot3adAggPortAttachedAggID` et `ifStackStatus` quand le commutateur les a ; un commutateur qui
n’a ni l’un ni l’autre ne peut pas montrer qu’un port est membre d’une agrégation.

### Cisco IOS : une table de transfert par VLAN

Cisco IOS sert la BRIDGE-MIB par VLAN : la communauté `public@20` montre la table du VLAN 20, un simple `public` seulement
celle du VLAN 1 (et IOS ne sert pas les tables Q-BRIDGE). Quand un commutateur se dit Cisco IOS (`sysObjectID` sous
1.3.6.1.4.1.9 et `sysDescr` nommant IOS, pas NX-OS ni un ASA), DENIS liste les VLAN (CISCO-VTP-MIB, sinon les VLAN
d’accès des ports) et lit la correspondance des ports de pont et la table de transfert une fois pour chacun, avec `<community>@<vlan>`.
Il lit au plus 64 VLAN par interrogation (réglé par commutateur sous *VLAN lus par interrogation*, de 2 à 512) et pendant au plus 30 secondes,
s’arrête après deux VLAN de suite sans réponse (l’appareil n’indexe pas par communauté) et note ce qu’il a laissé
de côté dans le détail du commutateur (Réseau → Équipements) comme une lecture incomplète ; la table simple reste utilisée chaque fois que la lecture par VLAN ne donne rien.
**Un commutateur avec plus de VLAN est lu sur plusieurs interrogations :** le VLAN 1 est lu à chaque fois (en dernier, après les autres : sa table simple
est lue de toute façon, il n’épuise donc jamais le temps d’une interrogation avant eux), et les autres à tour de rôle, chaque interrogation reprenant là où
la précédente s’est arrêtée (la limite, ou les 30 secondes), chaque VLAN est donc lu en quelques interrogations. Les VLAN qu’une interrogation n’atteint
pas gardent les entrées de l’interrogation qui les a lus en dernier, sauf pour un appareil que cette interrogation a vu ailleurs (il n’est montré que
là où il est maintenant), et le détail du commutateur dit quels VLAN ce sont. Une fois que chaque VLAN a été lu par une interrogation, la table d’un tel
commutateur compte comme complète (une note dans le détail du commutateur, pas une lecture incomplète) : les actions de port et une quarantaine VLAN ne sont
pas refusées pour cela. D’ici là (les premières interrogations après l’ajout du commutateur ou une mise à niveau), c’est une lecture incomplète. Le réglage
par commutateur dans le formulaire du commutateur (`cisco_per_vlan`) :
*Automatique* (par défaut), *Toujours* ou *Jamais*. Les autres commutateurs ne sont jamais lus ainsi. Testé sur un
Catalyst WS-C2960X-48TS-L (IOS 15.2(7)E4) avec SNMPv2c et SNMPv3.

### Cisco IOS : ce qu’il faut au commutateur pour les actions de port

* **SNMPv3 :** un utilisateur d’écriture dans un groupe dont la vue d’écriture contient **à la fois** `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) et
  `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`), voir [les étapes SNMPv3](#configurer-snmpv3-sur-un-commutateur-cisco-ios-catalyst-2960-x).
  Avec seulement `ifAdminStatus` dans la vue, *Désactiver le port* fonctionne et *Déplacer le port dans le VLAN de quarantaine* échoue sur le commutateur.
* **SNMPv2c :** la **communauté SNMP d’écriture** du formulaire du commutateur (*Autoriser DENIS à désactiver des ports sur ce commutateur*), avec une
  vue d’écriture qui contient les deux mêmes objets. **Sans la communauté d’écriture, le commutateur ne propose aucune action de
  port :** *Désactiver le port* et *Déplacer le port dans le VLAN de quarantaine* manquent simplement dans la fenêtre Réagir, sans erreur.
  Si les actions manquent, vérifiez d’abord la communauté d’écriture.
* Pour le VLAN de quarantaine, aussi le VLAN lui-même et la case *J’ai testé ce VLAN* (voir
  [la fenêtre de réponse](#la-fenêtre-de-réponse-et-la-quarantaine-par-vlan-41)).

### Cisco IOS : les VLAN qui restent muets

Certains VLAN ne donnent aucune table de transfert même quand tout le reste fonctionne. Les raisons habituelles :

* **Le VLAN n’a aucun port actif.** IOS ne garde une table de transfert (et une instance d’arbre couvrant) que pour un VLAN qui a
  au moins un port actif. Un VLAN sans appareil branché, ou qui n’existe que sur des trunks, ne répond rien.
  `show spanning-tree vlan 20` dit alors que l’instance n’existe pas. C’est normal et il n’y a rien à corriger.
* **Le VLAN n’a aucun contexte SNMP pour l’utilisateur de DENIS.** En SNMPv3, chaque VLAN est un contexte `vlan-<n>`, et le groupe en lecture
  a besoin de la ligne `snmp-server group <RO group> v3 priv context vlan- match prefix read <read view>`. Sans elle, tous les VLAN
  sauf le VLAN 1 sont muets. En SNMPv2c, le commutateur doit accepter `<community>@<vlan>`.

  La ligne que DENIS affiche sur la carte du commutateur, avec un bouton de copie, est la même :

  ```
  snmp-server group <group> v3 priv context vlan- match prefix read <view>
  ```

  **Vérifié** sur un Catalyst 2960-X, IOS 15.2(7)E4, SNMPv3, le 3 novembre 2026 : les groupes `DENIS-RO` et `DENIS-RW` n’avaient aucun
  contexte `vlan-`. Après ajout de la ligne, les lectures par VLAN ont fonctionné : la lecture est passée de 20 à 29 adresses MAC
  et le VLAN de chaque appareil est devenu disponible. En SNMPv2c, l’équivalent est que la communauté soit acceptée avec
  `<community>@<vlan>` (documenté, non vérifié).

Ce que DENIS fait alors : il lit le reste. Les VLAN qui ont répondu sont utilisés comme d’habitude, et le détail du commutateur nomme les VLAN
qui n’ont pas répondu. En 4.2.4, une action de port n’est refusée que sur un port qui porte un VLAN que DENIS n’a pas pu lire (DENIS
ne peut pas dire ce qui est derrière là) ; tout autre port du commutateur peut être coupé ou déplacé comme d’habitude.

### Dépannage d’un commutateur Cisco

Exécutez les commandes du commutateur dans son mode privilégié. Dans les exemples, le VLAN 20 représente le VLAN en question et
`192.0.2.2` le commutateur.

| Texte dans le détail du commutateur (Réseau → Équipements) | Cause | Vérification | Correction |
|---|---|---|---|
| « VLANs 20, 30 did not answer their per-VLAN read; the others were read. » | Les VLAN n’ont aucun port actif, ou l’utilisateur en lecture n’a aucun contexte pour eux | `show vlan brief` (le VLAN est-il là, quels ports), `show interfaces status` (l’un de ces ports est-il *connected*), `show spanning-tree vlan 20` (l’instance existe-t-elle) | Aucun port actif : rien à corriger, le VLAN est lu dès qu’un appareil s’y trouve. Ports actifs : ajoutez la ligne `context vlan- match prefix` au groupe en lecture (SNMPv3) |
| « The switch did not answer the per-VLAN reads (VLANs ...) » | Aucun contexte VLAN ne fonctionne pour cet utilisateur ou cette communauté | `show snmp group` (le groupe en lecture a besoin d’une deuxième ligne avec `context vlan-`), `show snmp user` (l’utilisateur est dans ce groupe) | Ajoutez `snmp-server group <RO group> v3 priv context vlan- match prefix read <read view>` ; en SNMPv2c, vérifiez que la communauté est acceptée avec `@<vlan>` (test ci-dessous) |
| Désactiver le port et Déplacer le port dans le VLAN de quarantaine manquent dans la fenêtre Réagir | Pas d’utilisateur d’écriture (SNMPv3) ou pas de communauté d’écriture (SNMPv2c) dans le formulaire du commutateur | Le formulaire du commutateur, *Autoriser DENIS à désactiver des ports sur ce commutateur* | Saisissez l’utilisateur d’écriture ou la communauté d’écriture |
| Le déplacement en quarantaine échoue, Désactiver le port fonctionne | La vue d’écriture ne contient pas `vmVlan` | `show snmp view \| include DENIS` (`1.3.6.1.2.1.2.2.1.7` et `1.3.6.1.4.1.9.9.68.1.2.2.1.2` doivent tous deux être listés pour la vue d’écriture), `show snmp group` (quelle vue utilise le groupe d’écriture) | Ajoutez `snmp-server view <write view> 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included` |
| « The switch rejected the authentication ... » | Le protocole ou le mot de passe diffère entre le commutateur et DENIS | `show snmp user` (protocole d’authentification et de confidentialité de l’utilisateur) | IOS 15.2 : SHA-1 et AES-128 dans DENIS ; saisissez de nouveau les mots de passe |
| « No answer from the device » | UDP 161 bloqué, liste d’accès, mauvais utilisateur ou communauté, mauvais mot de passe de confidentialité | `show snmp user`, `show snmp group`, la liste d’accès qu’ils nomment | Autorisez l’adresse du serveur DENIS dans la liste d’accès ; vérifiez l’utilisateur et les mots de passe |
| *Engine ID changed* | Le commutateur a été remplacé ou sa configuration SNMP réinitialisée | `show snmp engineID` | Confirmez le nouvel identifiant de moteur sur *Réseau → Équipements* (recréez les utilisateurs si l’identifiant de moteur a été changé exprès) |

**Un test depuis une autre machine.** La liste d’accès n’autorise que le serveur DENIS ; exécutez donc le test là, ou ajoutez l’adresse de la
machine de test à la liste d’accès pour le test et retirez-la ensuite. Le parcours lit la table de transfert du VLAN
20 (`dot1dTpFdbPort`) ; quelques lignes de sortie signifient que le VLAN est lisible, aucune sortie qu’il est muet :

```
# SNMPv2c: the read community with @ and the VLAN number
snmpwalk -v2c -c '<read community>@20' 192.0.2.2 1.3.6.1.2.1.17.4.3.1.2
# SNMPv3: the same user, the context vlan-20
snmpwalk -v3 -l authPriv -u denis-ro -a SHA -A '<auth password>' -x AES -X '<privacy password>' -n vlan-20 192.0.2.2 1.3.6.1.2.1.17.4.3.1.2
```

Ne laissez pas les mots de passe dans l’historique du shell : tapez-les à une invite ou effacez l’historique ensuite.

**Vérifié avec :** Cisco Catalyst 2960-X, IOS 15.2, avec SNMPv3 `authPriv` (SHA-1 et AES-128) et avec SNMPv2c et une
communauté d’écriture. La coupure d’un port et le déplacement d’un port dans le VLAN de quarantaine ont été vérifiés dans le laboratoire du propriétaire.
Les deux mêmes actions, le test d’écriture et la lecture des ports et des tables MAC et VLAN ont aussi été vérifiés dans le bac à sable Cisco DevNet le 29 octobre 2026, sur un Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) et sur un Catalyst C9200CX-12P-2X2G (IOS XE 26.02.1, SNMPv3). Les images IOS XE plus récentes peuvent refuser l’ancienne configuration SNMPv2c : utilisez-y SNMPv3 (cela fonctionne à travers une VRF de gestion). Les commutateurs de laboratoire virtuels qui ne servent aucune table de transfert par SNMP (Cisco IOL) ne sont lus que pour les ports ; DENIS ne déplace ni ne coupe leurs ports.

### Annuler, dérive, et ce qui est annoncé

* **Activer** (*Réseau* → *Réponse* → *Actuellement bloqué par DENIS*, ou la carte du port dans *Équipements*) demande une confirmation ordinaire et aucun mot de passe, et
  fonctionne même quand le contrôle des ports est désactivé. DENIS ne remet en service que les ports qu’**il** a désactivés (son propre registre), après avoir vérifié que
  l’index porte toujours le même nom de port.
* Retirer un commutateur, ou sa communauté d’écriture, alors que des ports désactivés par DENIS sont encore coupés demande d’abord confirmation :
  DENIS ne pourra plus les remettre en service ensuite ; il faudrait le faire sur le commutateur.
* **Dérive** : chaque interrogation régulière lit `ifAdminStatus`. Un port désactivé par DENIS et remis en service (`no shutdown` sur
  le commutateur, ou redémarrage du commutateur) est enregistré comme *remis en service en dehors de DENIS*, journalisé par `system` et annoncé.
  DENIS ne le désactive jamais de nouveau de lui-même.
* **Redémarrages** : sur beaucoup de commutateurs, un port désactivé par SNMP n’est coupé que dans la configuration en cours et revient
  quand le commutateur redémarre, sauf si quelqu’un enregistre la configuration. **Il n’est pas garanti qu’un blocage par DENIS survive à un
  redémarrage du commutateur.** À l’inverse : si quelqu’un enregistre la configuration du commutateur pendant que DENIS garde un port
  coupé (ou dans le VLAN de quarantaine), la configuration enregistrée le contient aussi. DENIS ne rétablit que la
  configuration en cours : après un redémarrage ultérieur, le port peut donc être de nouveau coupé (ou dans le VLAN de quarantaine).
  Enregistrez de nouveau la configuration une fois que DENIS a levé la mesure. (Meilleure estimation : d’après la façon dont les commutateurs gardent leur configuration, non essayé sur un commutateur.)
* Chaque blocage, remise en service, résultat *non confirmé* et dérive va à **tous les canaux d’alerte activés**, quel que soit leur
  score minimal et le mode maintenance. Tant qu’une action de DENIS est en vigueur, **Santé** affiche un avertissement qui les compte. Les ports que le premier contrôle de port (4.0 et 4.1, avant la 4.2) a coupés n’ont pas d’échéance propre : **Santé** les nomme dans une deuxième note, « actions faites par DENIS par une route qu’il n’utilise plus sans échéance », avec le nombre de ports de commutateur (et de blocages faits par la requête Block propre d’un connecteur, l’autre sorte de ce genre), et `GET /api/nac` porte les nombres sous `without_end`, sur les sites que le lecteur peut voir (la note compte tous les sites). Toute personne qui
  peut voir *Réseau* voit la liste des ports que DENIS a coupés (qui, quand) ; seuls les administrateurs voient le motif et peuvent les remettre en service.
* Le journal d’audit enregistre `nac.plan.refused`, `nac.disable`, `nac.disable.denied` (mot de passe erroné, plan expiré, port
  renommé), `nac.restore`, `nac.check`, `nac.drift` et `nac.settings`. Aucune des deux communautés n’y apparaît jamais.

### La fenêtre de réponse et la quarantaine par VLAN (4.1)

Chaque commutateur est aussi proposé dans la fenêtre de réponse (le bouton Réagir), avec deux actions. Les boutons ci-dessus continuent de fonctionner
comme avant.

* **Désactiver le port** avec une **durée** (la valeur par défaut est d’une heure ; permanent exige une case de plus). Quand le temps est écoulé,
  DENIS remet le port en service, et une levée fait de même. C’est une action par port physique, vous tapez le nom du
  port pour confirmer, le port est relu juste avant le changement, et un port que quelqu’un a remis en service entre-temps est
  enregistré comme *retiré ailleurs* et n’est pas désactivé de nouveau.
* **Déplacer le port dans le VLAN de quarantaine**. Dans le formulaire du commutateur, sous *Quarantaine par VLAN*, saisissez le
  VLAN que vous avez construit pour la quarantaine (de 2 à 4094, pas de 1002 à 1005) et cochez *J’ai testé ce VLAN*. Sans la case, le commutateur
  ne propose aucune quarantaine. DENIS y déplace **un port d’accès** puis le ramène (Cisco IOS : `vmVlan` ; autres commutateurs :
  `dot1qPvid`, qui est Expérimental) ; il ne crée jamais le VLAN, son DHCP, sa passerelle ni aucune règle. Un appareil à adresse statique, et tout
  appareil OT, est simplement coupé jusqu’à ce que le port soit rétabli. Refusés, quoi que vous confirmiez : un trunk ou un membre
  d’EtherChannel (aucun VLAN d’accès unique à changer : coupez-le plutôt à la main), le port de gestion, un port miroir, le port de
  la passerelle ou de DENIS lui-même, un port avec plus d’un appareil ou un voisin (un téléphone, un point d’accès ; cela couvre
  une liaison montante), un VLAN voix, l’authentification 802.1X ou MAC, un VLAN qui n’existe pas sur le commutateur, et un port qui y est
  déjà. Le *rebond* facultatif coupe et rallume le port une fois pour que l’appareil
  redemande une adresse ; il est désactivé par défaut. Les détails, les OID et ce qui n’a pas été vérifié sont dans
  [Contrôle des ports par SNMP](nac/snmp.md#la-fenêtre-réagir-41--désactiver-un-port-ou-le-déplacer-dans-le-vlan-de-quarantaine).

## Commutateurs sur plusieurs sites

Quand le locataire a deux sites ou plus (la capture locale et un ou plusieurs agents), le formulaire du commutateur propose
**Site**. Un commutateur rattaché à un site ne place que les appareils de ce site : la même adresse MAC sur deux
sites correspond à deux appareils, chacun placé sur le commutateur de son propre site, et un changement de topologie (un appareil déplacé, un changement
de VLAN, un nouvel appareil sur un port surveillé) est signalé sur l’appareil du site propre au commutateur. Un nouvel appareil
trouvé sur un port surveillé est créé dans le site du commutateur.

Un commutateur **non rattaché** continue de fonctionner comme avant (il vaut pour tout le locataire), mais il ne peut pas dire à quel appareil de quel site
appartient une MAC quand des appareils de deux sites la partagent : rien n’est rattaché à une telle MAC (comptée dans
`denis_topology_ambiguous_mac_total`) plutôt que de deviner. Dès qu’un commutateur est rattaché, le contrôle des ports (NAC)
ne demande où est l’appareil qu’aux commutateurs rattachés à son propre site, et n’agit jamais sur un appareil d’un site
par un commutateur d’un autre. Quand seul un commutateur rattaché à aucun site voit l’appareil, la fenêtre
de réponse le dit (« Seul un commutateur non rattaché au site de cet appareil le voit »), tandis que la carte dessine quand même
l’appareil sur ce commutateur (4.5). Quand vous enregistrez la liste, la
console conserve le rattachement de chaque commutateur (le formulaire le renvoie) : un client d’API qui enregistre la liste doit envoyer
`site` aussi, sinon il détache les commutateurs.

**Deux personnes qui enregistrent la liste (4.5).** `GET /api/switches` renvoie une `revision` ; un `PUT` qui la cite est refusé avec
409 (`code: stale`, la `revision` actuelle) quand la liste a changé entre-temps, et la console relit la liste,
un éditeur ouvert plus tôt ne retire donc jamais un commutateur que quelqu’un d’autre a ajouté. Un `PUT` sans `revision` n’est pas vérifié (un ancien
client d’API). L’entrée d’audit nomme les identifiants des commutateurs que l’enregistrement a ajoutés, retirés et modifiés. Une liste stockée illisible
est une erreur, jamais une liste vide : rien n’est oublié, et la boucle d’interrogation attend qu’elle puisse être relue.

## Comment un appareil est placé

* Un appareil est dessiné sur le port où son **adresse MAC a été apprise**. Si elle est apprise à plusieurs endroits, le port avec le
  **moins** d’autres MAC derrière l’emporte : un port d’accès bat une liaison montante.
* Un port qui mène à **un autre commutateur que vous interrogez** (LLDP le dit), ou qui a **plus de 24 MAC** derrière lui, est un
  trunk : ce qu’il apprend n’est que « quelque part plus bas », aucun appareil n’est donc dit branché dessus. L’appareil apparaît
  sur son vrai port dès que le commutateur auquel il est accroché est aussi ajouté.
* Un voisin qui **s’annonce par LLDP** (un point d’accès, un téléphone) est dessiné avec ce qu’il dit et rapproché du
  registre par sa MAC de châssis.
* Les MAC des ports d’accès qui **ne sont pas dans le registre** sont seulement comptées (la carte dit combien).
* **Une table lue à moitié (4.5).** Quand un commutateur cesse de répondre au milieu d’une table (occupé, perte de paquets après les
  nouvelles tentatives), la table est marquée comme lue seulement en partie (la pastille *Données incomplètes*), chaque action de port sur ce commutateur est
  refusée pour elle, et un appareil placé d’après elle n’est pas certain. Une table de transfert Q-BRIDGE qui a échoué à mi-chemin n’est pas
  remplacée par BRIDGE-MIB (que beaucoup de tels commutateurs ne remplissent que pour un VLAN). L’interrogation est quand même enregistrée.
* **Un commutateur pas lu depuis un moment (4.5).** Quand un commutateur lu récemment par DENIS voit un appareil, un commutateur lu pour la dernière fois il y a plus de deux
  lectures (en pause, ou ne répondant pas) ne compte pas pour la fenêtre de réponse ; seule, son ancienne lecture donne la raison « dernier
  placement il y a ... minutes ». La carte dessine toujours ce que disait l’ancienne lecture.
* **Port trouvé par le seul numéro (4.5).** Quand une annonce LLDP ne nomme aucun port que DENIS peut rapprocher par le nom et que le port n’est trouvé
  que par le numéro de port local de LLDP (l’ifIndex seulement sur certains commutateurs), l’appareil y est montré mais jamais comme un placement
  dont DENIS est sûr (`via: lldp_number`, raison `location_by_number`).
* **Appris sur un port que le commutateur n’a pas nommé (4.10.1).** Quand un second commutateur, lu récemment, a
  l’appareil seul sur un port qu’il n’a rattaché à aucune interface, l’appareil peut être branché là : l’emplacement
  sur le premier commutateur est montré, mais DENIS n’en est pas sûr (raison `no_ifindex`). Un port sans nom avec
  d’autres appareils dessus mène ailleurs et ne compte pas.
* **VLAN Cisco repris (4.5).** Les entrées d’un VLAN qu’une interrogation n’a pas atteint ne sont reprises de l’interrogation précédente que
  si celle-ci a lu le même appareil (identifiant de châssis, nom, sysObjectID) et date d’au plus trois heures. Sinon le VLAN compte
  comme non lu, et les actions de port sur ses ports sont refusées.
* **Un appareil silencieux que le commutateur a oublié (4.6.0).** Un commutateur abandonne une adresse MAC qui n’envoie rien pendant sa durée de vieillissement (souvent
  cinq minutes), une télévision ou un récepteur allumé mais silencieux perdrait donc son port sur la carte et serait dessiné sous la
  passerelle comme « non placé ». La carte le dessine alors sur le port où il a réellement été vu en dernier, marqué *vu pour la dernière fois sur ce port*
  (`via: "remembered"` dans `GET /api/topology`), quand tout ceci est vrai :
  * DENIS lui-même a vu l’appareil sur le réseau au cours des 15 dernières minutes (capture, ARP, DHCP ou un agent). La mémoire ne rend jamais
    un appareil présent ; un appareil que DENIS n’a pas vu au cours des 15 dernières minutes n’y est pas dessiné.
  * Rien dans la lecture actuelle ne le place : aucun commutateur ne l’apprend sur un port qui place des appareils, et il ne s’annonce
    pas. Le commutateur sur lequel il a été vu en dernier ne le liste sur aucun port maintenant. La lecture actuelle l’emporte toujours.
  * La dernière observation a au plus 30 minutes, c’est la plus récente enregistrée pour cette MAC, elle était sur un port d’accès connu par
    son numéro (ifIndex), et ce port est toujours actif, son lien n’a pas changé depuis, et c’est un port d’accès maintenant.
  * Le port n’est pas une liaison montante. Un port qui a un jour appris l’adresse d’un autre commutateur ou d’un routeur (un lien LLDP vers un
    commutateur que DENIS lit, le port racine de l’arbre couvrant ou un port bloqué, un voisin CDP ou LLDP qui est un équipement réseau,
    ou l’adresse d’un équipement réseau dans sa table de transfert ou dans l’historique enregistré de ce port) reste une liaison montante pendant
    sept jours, aussi à travers une lecture échouée. Cette mémoire est conservée dans le programme (au plus 4 096 ports) et repart
    après un redémarrage de l’historique enregistré. Les observations sur de tels ports ne sont jamais utilisées.

  Une observation Wi-Fi d’un contrôleur l’emporte sur un port mémorisé. L’emplacement mémorisé sert seulement à la carte et au panneau
  de l’appareil : la fenêtre de réponse, les actions de port, le journal des changements et chaque règle n’utilisent que la lecture actuelle. Testé
  contre des fixtures, pas encore sur du matériel réel.
* **Une seule interrogation d’un commutateur à la fois (4.5).** La boucle d’interrogation, *Lire maintenant* et la lecture avant une action de port se relaient, et une
  lecture n’en remplace jamais une plus récente.

### Tester l’identifiant d’écriture

Une communauté d’écriture ou un utilisateur d’écriture erroné est autrement découvert au milieu d’un incident. `POST /api/switches/{id}/test-write` (administrateurs qui peuvent agir, et seulement tant que l’application des mesures est activée) le teste sans rien changer : DENIS choisit un port physique coupé, ou sans lien, sans appareil appris, sans voisin et sans lien vers un autre commutateur qu’il lit, et qui est un simple port d’accès selon les mêmes règles qu’une action réelle. Il relit le port, met `ifAdminStatus` à **la valeur que le port a déjà** et la relit. Si le commutateur n’a aucun tel port, DENIS le dit et n’écrit rien ; débranchez ou coupez un port inutilisé, relisez le commutateur et testez de nouveau. Le test est audité (`nac.write_test`), prend le verrou un-à-la-fois du commutateur et suit la même règle d’interrupteur de laboratoire qu’une action réelle pour SNMPv3.

### Rôles des ports

Chaque port de `GET /api/topology` (`switches[].ports[]`) porte `role` et `role_reason` : `uplink` (mène à un autre commutateur que DENIS lit), `lag`, `trunk`, `management`, `infrastructure` (CDP ou LLDP dit qu’un équipement réseau est là), `unknown` (un port Cisco dont DENIS ne peut pas dire le mode trunk) ou `access`. Les mots viennent d’une seule fonction (`topology::port_role`), qui lit les mêmes faits que ceux sur lesquels le contrôle des ports refuse, un port n’a donc jamais un mot sur la carte et un autre dans un refus. La même réponse porte `gateway` (`{asset_id, ip, mac, switch, port, confidence: "likely", evidence[]}`, ou `null`) : l’appareil que DENIS traite comme la passerelle aujourd’hui (d’après sa propre route), et là où un commutateur dit qu’il est branché.

### La passerelle, et à quel point DENIS en est sûr

DENIS cherche l’appareil qui relie votre réseau à internet à partir de plusieurs témoins, et dit à quel point il en est sûr. Il ne
fait plus confiance seulement à l’adresse par laquelle son propre hôte route (faux sur un VLAN de gestion, derrière un second routeur, ou sur un collecteur qui n’est pas sur
votre réseau).

* **Ce qu’on dit aux clients.** Le routeur que les serveurs DHCP donnent aux appareils (option 3), compté dans le temps. Trois observations et un appareil
  qui détient cette adresse rendent la passerelle **sûre**.
* **Qui transporte le trafic internet.** L’appareil à l’autre bout des trames vers et depuis des adresses publiques.
* **La route de DENIS.** Le signal de la 4.1, conservé comme **probable**.
* **Un commutateur qui route.** Un commutateur lu par DENIS qui dit qu’il route (`ipForwarding`, `sysServices`) et détient l’adresse de la passerelle est
  montré comme la passerelle elle-même, et comme le cœur.
* **Une adresse virtuelle.** Une adresse VRRP, HSRP ou GLBP est une seule passerelle, quels que soient les routeurs derrière.
* **Ressemblance.** Un appareil que l’empreinte appelle routeur, quand rien d’autre n’est connu, est **possible**.

Quand la route et ce qu’on dit aux clients désignent des appareils différents (un collecteur sur un VLAN de gestion, la box d’un fournisseur devant votre
propre pare-feu), le sûr est montré en premier et l’autre est marqué **non sûr**, avec la raison en mots. Deux passerelles qui desservent chacune
leurs propres réseaux sont toutes deux montrées. Chaque carte a **Pourquoi DENIS le pense**.

Un administrateur peut **Confirmer** la passerelle, la **Modifier…**, dire **Il y en a plusieurs…**, ou **Détecter à nouveau** (oublier ce qui a été
confirmé à la main). Ce qu’une personne a confirmé l’emporte sur toute déduction, est audité, et rend l’appareil « Ne pas toucher » comme la passerelle que la
route nomme ; cela ne fait jamais qu’ajouter un refus. Le commutateur de cœur (le commutateur sur lequel la passerelle est branchée, ou un commutateur de niveau 3 lui-même) est le
sommet de la carte ; un administrateur peut en nommer un autre. Les commutateurs vus par LLDP que DENIS ne lit pas sont montrés comme des boîtes grises avec
**Ajouter…** (le formulaire s’ouvre avec leur adresse de gestion) et **Marquer comme non géré** (un hub, un commutateur simple).

Ce que DENIS ne fait pas : il n’apprend pas le masque ni le VLAN de chaque bail DHCP (les réseaux sont montrés comme des groupes /24), il ne sonde pas
le nombre de sauts, un second routeur devant le vôtre n’apparaît donc que comme un désaccord entre la route et ce qu’on dit aux clients, et
il ne lit pas la route par défaut d’un commutateur de niveau 3.

L’arbre couvrant aide pour les liaisons montantes : le port vers le pont racine et les ports tenus en blocage sont traités comme des liaisons montantes, ils ne sont donc
jamais coupés ni déplacés. L’adresse de gestion d’un voisin (LLDP) est conservée pour l’étape « l’ajouter ».

### Le câblage entre vos équipements (4.2, la carte depuis la 4.3)

*Réseau* → *Carte* dessine vos commutateurs, pare-feu, routeurs et points d’accès avec les câbles qui les relient, le
côté internet en haut (la passerelle, puis ce qui est derrière). C’est là que vous vérifiez le câblage : DENIS montre d’abord sa meilleure estimation, vous la
corrigez une fois à la mise en place, et ensuite elle s’affiche simplement. Chaque câble dit comment DENIS le sait, en mots et par le motif du trait (jamais par la
seule couleur) :

* **confirmé** (trait plein) : l’équipement l’annonce lui-même, par LLDP ou CDP, sur un port avec un seul voisin, et DENIS peut
  dire de quel équipement il s’agit : par une adresse de son châssis que DENIS connaît pour cet équipement, ou, pour un commutateur que DENIS lit,
  parce que ce commutateur annonce celui-ci en retour. Depuis la 4.6.2, un voisin rapproché seulement par le nom ou l’adresse
  de gestion qu’il envoie est une **meilleure estimation** (moyenne : une trame peut porter n’importe quel nom ou adresse), ne marque pas le port comme un
  lien entre commutateurs et n’empêche pas les tables de transfert de placer cet équipement. Les noms et les adresses ne sont
  rapprochés que sur le site propre du commutateur qui annonce, un nom partagé par deux commutateurs d’un site ne correspond à aucun des deux, et chaque
  site a ses propres boîtes de réseau dans la vue de niveau 3 (deux agences qui utilisent toutes deux 192.168.1.0/24 sont deux réseaux).
* **meilleure estimation** (tirets, avec le degré de sûreté : élevé, moyen, faible) : à partir des tables de transfert. Un port qui ne porte que les propres
  adresses d’un appareil est le câble de cet appareil (élevé). Un commutateur que DENIS lit et dont la propre adresse est apprise sur un port partagé est supposé être derrière lui
  (moyen) ; un autre équipement vu seulement là est supposé être derrière ce commutateur, port inconnu (faible). Un commutateur qui ne lit aucune table de
  transfert propre (le D-Link DGS-1100) est placé d’après la vue des autres commutateurs. Deux voisins ou plus annonçant sur un port sont
  relayés par un équipement intermédiaire, ils ne sont donc pas dits câblés là.
* **défini à la main** (pointillés) : un câble qu’un administrateur a dessiné, ou un port marqué comme menant à un équipement non géré. La marque
  tient quand elle écrit le port autrement que le commutateur (`Gi1/0/5` pour `GigabitEthernet1/0/5`) : ce qui est appris sur
  le port est dessiné derrière la boîte de la marque (depuis la 4.6.2 ; avant, il disparaissait de la carte).

Un pare-feu que DENIS lit aussi comme commutateur, ou dont les interfaces sont un seul appareil dans le registre, est une seule boîte. Là où DENIS n’est pas sûr, il
le dit sous **Là où DENIS n’est pas sûr** et propose les choix (*Oui, c’est juste*, *Choisir le câble moi-même…*, *Un commutateur ou
point d’accès que DENIS ne lit pas*, *Un petit commutateur de bureau partagé ou un hub*) ; il ne présente jamais une supposition comme un fait.

**Corriger un câble** (administrateurs) : appuyez sur **Ajouter un câble…** sur la carte (ou faites glisser depuis le point sous une boîte), cliquez sur le premier appareil, cliquez
sur le second ; une fenêtre au milieu de la carte, *Quels ports sont reliés ?*, demande les deux ports (dans la liste du commutateur) et une
note, et vous appuyez sur *Confirmer le câble* (Échap ou *Annuler* retire de nouveau le câble). L’étape 5 de la configuration, *Câbles dont DENIS n’est pas sûr*, vous envoie vers la carte
et vous en ramène. Un câble dessiné à la main l’emporte toujours sur toute supposition entre les mêmes équipements ou sur le même port, est enregistré pour tous les
administrateurs, survit à un redémarrage, est écrit dans le journal d’audit avec l’ancienne et la nouvelle valeur, et s’annule avec **Supprimer le câble**
sur le panneau du câble. Quand l’équipement lui-même annonce
autre chose, le câble que vous avez dessiné est utilisé et la carte montre le conflit. Un port de commutateur avec un câble dessiné à la main n’est jamais traité comme un
simple port d’accès pour les actions de port (plus d’avertissements, jamais moins). Depuis la 4.5, un câble garde aussi l’ifIndex du port : quand le
port est renommé plus tard (un membre de pile renuméroté), le port maintenant à cet index n’est pas non plus un port d’accès.

Depuis la 4.5, chaque changement des câbles, des marques de port (non géré, miroir), des passerelles confirmées, du commutateur de cœur et des
niveaux est une seule étape lecture-modification-écriture : deux administrateurs modifiant des éléments différents gardent tous deux leur changement, et une liste stockée
illisible refuse le changement (500) au lieu d’enregistrer une liste vide par-dessus tout.

La configuration (Réseau → Configuration du réseau, étape 5, *Câbles dont DENIS n’est pas sûr*) pose ses questions à partir d’eux et liste *Réseaux et pare-feu* (quel pare-feu route quel
réseau, et si DENIS voit aussi qu’il est la passerelle de ce réseau). L’API est `GET /api/topology/relations`, `POST /api/topology/links`
et `DELETE /api/topology/links/{id}` (voir la référence de l’API).

### Placement manuel sur un port (Expérimental)

Certains commutateurs ne peuvent pas dire quelle adresse MAC est sur quel port. Le **D-Link DGS-1100-08V2** (micrologiciel 1.00.015) en est un : par SNMP il n’expose que le groupe system et `ifTable`/`ifXTable`. Il ne répond ni à BRIDGE-MIB, ni à Q-BRIDGE-MIB (pas de table de transfert, pas d’objets VLAN), ni à LLDP, bien que l’écriture d’`ifAdminStatus` fonctionne. C’est une limite du modèle, pas de DENIS. DENIS refuse alors toute action de port sur lui (« pas de table de transfert »), ce qui est correct et laissait l’administrateur bloqué.

Un administrateur peut dire « cet appareil est sur le port N » à la place :

* **Où.** Sur le panneau de l’appareil, dans *Emplacement et réponse*, **Le placer à la main…** (un commutateur, un port dans la liste des simples ports d’accès qui ont un lien, montrés avec leur rôle, et une note). Le panneau affiche alors **placé à la main** avec qui l’a fait et quand cela prend fin, et **Modifier**, **Confirmer à nouveau** et **Effacer**. *Réseau → Équipements* affiche **Placés à la main…** (dans le menu **⋯** de la ligne et dans son détail) sur un commutateur sans table de transfert, avec la liste de ses placements (confirmer à nouveau, effacer). L’API est `GET/PUT /api/switches/{id}/manual-ports` et `DELETE …/{entry}` ; en définir un exige un administrateur qui peut agir, et chaque changement est audité (`nac.manual_port.set`, `nac.manual_port.clear`).
* **Seulement là où DENIS n’a pas mieux.** Un placement est refusé quand le commutateur indique une table de transfert (elle n’est jamais écrasée ; s’il en apparaît une plus tard, le placement est ignoré), quand le commutateur n’a pas été lu récemment, quand le port n’est pas un simple port d’accès avec un lien et rien qui s’annonce (ni liaison montante, trunk, agrégation de liens, port de gestion, ni port avec un voisin LLDP ou CDP), quand l’appareil est DENIS lui-même, la passerelle, un serveur DNS ou d’annuaire (d’après le type que vous lui avez donné) ou « Ne pas toucher », ou quand un commutateur qui le sait mieux dit que l’appareil est ailleurs. Deux appareils sur un port exigent que l’administrateur dise que le partage est voulu.
* **Ce que cela permet.** Seulement **couper** le port. Un déplacement de VLAN est refusé pour un tel port (il a besoin de ce que le commutateur dit du VLAN du port). Dans le plan, le refus « pas de table de transfert » devient **un avertissement qui doit être coché** (« {who} a placé un appareil sur ce port à la main le {date}. DENIS ne peut pas vérifier ce qui est sur ce port. »), le nom du port tapé reste, et l’appareil placé compte dans « ce que cela coupe », DENIS lui-même, la passerelle et les appareils « Ne pas toucher » sont donc refusés comme pour tout port.
* **Combien de temps il tient.** 30 jours (la fin est affichée ; un clic le confirme de nouveau), et pas au-delà d’un changement du lien du port : DENIS lit `ifLastChange` et refuse un placement fait avant le dernier changement du lien, ou quand le commutateur ne le dit pas. Il est refusé quand le port n’a pas de lien, et quand DENIS lui-même est derrière le commutateur (un autre commutateur apprend DENIS sur un port qui y mène), parce qu’alors n’importe quel port pourrait être le chemin vers DENIS. C’est **Expérimental** : il faut le second interrupteur de laboratoire comme pour toute nouvelle action, et l’interrupteur d’urgence, la limite horaire et le mot de passe comme toujours.
* **Juste avant l’écriture.** Le commutateur est relu ; le lien, les voisins, l’âge et le changement de lien sont jugés de nouveau, et `ifAdminStatus` est lu et relu comme pour toute action de port. Il n’y a pas de table de transfert à comparer, la comparaison habituelle « les mêmes appareils sont toujours derrière le port » est donc remplacée par ces vérifications.

Ce que DENIS ne peut pas savoir ici : que l’appareil est réellement sur ce port. L’avertissement le dit, et la ligne d’audit aussi. « Le seul chemin connu vers DENIS » n’est jugé que d’après ce que d’autres commutateurs indiquent.

## Surveiller des ports et des VLAN, et ce que DENIS remarque

DENIS garde un historique borné de l’endroit où chaque MAC a été vue (par commutateur, port et VLAN) et un journal des changements, et un
changement n’est cru que lorsque **deux interrogations consécutives concordent**, une lecture hasardeuse ne signale donc jamais rien. Un port ou un VLAN peut
être **surveillé** (*Surveiller* sur la carte du port dans *Réseau* → *Équipements* ; administrateurs seulement, jusqu’à 64 de chaque, les ports par ifIndex, ce n’est donc
proposé que pour les commutateurs qui ont répondu avec une correspondance des ports de pont). Quatre règles de détection lisent cela, voir
[Règles de détection](detection-rules.md) : `port_move`, `new_on_port` (ports et VLAN surveillés seulement), `vlan_change` et
`fingerprint_changed` (qui n’a besoin d’aucun commutateur). Les changements de configuration au niveau des ports (PVID, état administratif changé par
quelqu’un d’autre, voisins qui arrivent et partent) sont journalisés et montrés dans le tiroir mais n’alertent pas.
L’historique peut être parcouru : `GET /api/topology/changes` et `GET /api/assets/{id}/locations` ([API](api.md)).

## État des ports : trafic, erreurs et redémarrages (Expérimental, 4.6.0)

Avec l’état des ports activé pour un commutateur, DENIS lit aussi à quel point chaque port est occupé, s’il compte des erreurs, et si le
commutateur a redémarré ; il garde un court historique par port, et vous prévient quand un lien que vous avez choisi tombe ou quand il ne peut plus
lire le commutateur. C’est **Expérimental** : il n’a été testé que contre un commutateur de substitution, pas encore contre un
réel (voir [Ce qui est vérifié, et ce qui ne l’est pas](#ce-qui-est-vérifié-et-ce-qui-ne-lest-pas)). Dans cette version, cela signifie :

* **Désactivé pour un commutateur présent avant la mise à jour**, jusqu’à ce qu’un administrateur l’active. Sa ligne dans *Réseau* →
  *Équipements* dit « Désactivé. DENIS lit les ports de ce commutateur mais pas leur occupation. » avec **Activer**. Une carte au-dessus
  du tableau (*Trafic et erreurs*, administrateurs de toute l’installation seulement) propose **Activer pour les N**, **Choisir…**
  et **Les laisser désactivés** pour tous les commutateurs sur lesquels personne n’a encore décidé, et l’[assistant de configuration](quickstart.md#2a-lassistant-de-configuration--un-premier-regard-sur-votre-réseau)
  montre l’étape *Activer les compteurs de trafic et d’erreurs* tant qu’il y en a un. *Les laisser désactivés* est aussi une décision : ces
  commutateurs quittent la carte, et chacun peut être activé plus tard dans sa ligne.
* **Activé pour un commutateur ajouté plus tard** : la case *Lire les compteurs de trafic et d’erreurs (lecture seule)* est déjà cochée dans le formulaire
  d’ajout. Décochez-la pour laisser les compteurs désactivés pour ce commutateur.
* **Lecture seule.** DENIS n’envoie que des requêtes de lecture (`GET`, `GETNEXT`, `GETBULK`) avec la communauté en lecture ou l’utilisateur en lecture ;
  rien n’est écrit sur le commutateur pour cela et l’identifiant d’écriture n’est jamais utilisé.
* **Environ 30 requêtes de lecture de plus par lecture** (meilleure estimation : cela dépend du nombre de ports et du nombre de lignes que le
  commutateur met dans une réponse), vers l’adresse de gestion du commutateur seulement, à l’intérieur de la lecture normale et avec sa propre limite
  de temps de 5 secondes.
* **Lu par ce serveur DENIS**, depuis le réseau de gestion, jamais par l’agent d’un site distant. Un commutateur d’un site
  distant n’est lu que si ce serveur a une route ou un VPN vers son adresse de gestion (et qu’un pare-feu entre les deux laisse passer le port UDP
  161 depuis ce serveur). La console dit « Lu depuis ce serveur DENIS » sur chaque commutateur et, pour un commutateur
  rattaché à un site distant, « Ce serveur a besoin d’une route ou d’un VPN vers l’adresse de gestion du commutateur. »
* **Historique de 8 jours** d’échantillons par défaut (de 1 à 30) et, depuis la 4.6.0, chiffres horaires jusqu’à un an, voir
  [L’historique et sa taille](#lhistorique-et-sa-taille).
* **Les seuils sont fixes dans cette version** et ne sont pas des réglages : erreurs dans 3 des 4 dernières bonnes lectures, utilisation égale ou
  supérieure à 90 % de la vitesse du lien dans 3 sur 4 (la marque prend fin quand les 4 sont sous 80 %), un lien surveillé coupé sur 2 lectures
  d’affilée, un commutateur illisible après 3 lectures planifiées échouées d’affilée ; voir aussi les lignes processeur, mémoire, PoE et
  changements de lien ci-dessous.

### Ce qui est lu

IF-MIB standard par SNMP v2c et v3 (RFC 2863), avec la durée de fonctionnement du commutateur (RFC 3418, et RFC 2790 là où le commutateur
l’a). Les identifiants sont ceux des textes MIB (documenté) ; lesquels un modèle donné propose réellement n’est connu que lorsqu’un
commutateur réel est lu.

| Objet | À quoi il sert |
|---|---|
| `ifHCInOctets`, `ifHCOutOctets` (64 bits) | octets entrants et sortants de chaque port : le trafic. Utilisés chaque fois que le commutateur les a |
| `ifInOctets`, `ifOutOctets` (32 bits) | la même chose, seulement quand le commutateur ne donne aucun compteur 64 bits |
| `ifInErrors`, `ifOutErrors`, `ifInDiscards`, `ifOutDiscards` | erreurs et rejets en entrée et en sortie |
| `ifCounterDiscontinuityTime` | la marque propre du commutateur indiquant que les compteurs d’un port sont repartis de zéro |
| `sysUpTime`, `hrSystemUptime` | l’heure de la lecture sur l’horloge du commutateur, et s’il a redémarré |

Depuis la 4.6.0, une lecture demande aussi les chiffres de processeur, de mémoire et de Power over Ethernet du commutateur, et les éléments de
changement de lien de chaque port ([Chiffres de l’appareil](#chiffres-de-lappareil--processeur-mémoire-durée-de-fonctionnement-460), [Power over
Ethernet](#power-over-ethernet-460), [Un lien qui change sans cesse](#un-lien-qui-change-sans-cesse-460)) ; et, pour un commutateur
Cisco avec la surveillance activée, trois horodatages de configuration ([Modifications de configuration](config-changes.md)).

La liste des ports elle-même (nom, libellé, lien, allumé ou éteint, type, vitesse) est celle que chaque lecture prend déjà
([Ce que DENIS lit](#ce-que-denis-lit)) ; rien n’est lu deux fois. Les compteurs ne sont lus que lorsque la dernière mesure d’un port
a environ 4 minutes (voir *Un seul chemin pour chaque lecture*), un **Lire maintenant** juste après une lecture planifiée n’envoie donc aucune requête de compteur.

**Compteurs 32 bits.** Un compteur d’octets 32 bits repart de zéro après 4 Gio, et DENIS ne peut pas voir combien de fois cela
s’est produit entre deux lectures. Il ne fait confiance à un tel compteur que tant que le temps entre deux lectures est inférieur à la moitié de
ce qu’il faut au port à pleine vitesse pour compter jusqu’au sommet. À l’intervalle par défaut de 5 minutes, cela vaut pour un port à 10 Mbit/s
seulement ; un port plus rapide avec uniquement des compteurs 32 bits affiche « Non proposé par ce commutateur » (déduit de la règle dans le
code, documenté). La plupart des commutateurs administrables ont les compteurs 64 bits (meilleure estimation).

### Ce qu’un port affiche

La ligne ouverte d’un commutateur liste ses interfaces en quatre groupes : **Ports** (les physiques), **Agrégations de liens**,
**Interfaces VLAN** et **Autres interfaces** (pont, tunnel, boucle locale et tout type que DENIS ne connaît pas). Les ports et les agrégations
de liens gardent un historique ; les interfaces VLAN et autres ne montrent que leur lecture actuelle. Un port sans libellé sur le
commutateur n’affiche que son nom (pas de parenthèses vides). *Afficher en tableau* donne la même chose sous forme de tableau à colonnes triables.

**La vitesse du lien et le trafic mesuré sont deux choses différentes**, et la console ne les met jamais dans une même colonne sans
libellé : la **vitesse du lien** est ce que le port peut transporter (2,5 Gbit/s se lit « 2.5 Gbit/s » ; « inconnue » quand le commutateur ne le
dit pas, ou ne donne que le maximum 32 bits, qui selon la RFC 2863 signifie « plus rapide que cela ») ; le **trafic entrant** et le **trafic sortant**
sont la moyenne mesurée entre deux lectures, et l’**utilisation** est la plus élevée des deux en proportion de la vitesse du lien (inconnue
quand la vitesse n’est pas connue). Les erreurs et les rejets sont les nombres entre les deux lectures.

Un clic sur un port ouvre sa carte : les valeurs actuelles (sous « Maintenant », ou « Dernières valeurs connues (pas actuelles) »), les graphiques
**24 dernières heures** et **7 derniers jours**, les changements que DENIS a vus sur le port (lien actif et inactif, allumé et éteint, vitesse),
les appareils branchés (un appareil silencieux que la carte ne fait que mémoriser sur ce port est listé à part, sous **Vu ici pour la dernière fois** :
le commutateur ne le liste pas maintenant, et le contrôle de coupure de port au-dessus agit sur ce qui est branché maintenant), et **Me prévenir quand
ce lien tombe**.

### Quand une valeur n’est pas connue

DENIS ne montre jamais un zéro qu’il n’a pas mesuré. La lecture de chaque port est dans l’un de ces états, en mots, jamais par la seule
couleur (le `state` de l’API entre parenthèses) :

| La console dit | Ce que cela signifie |
|---|---|
| un nombre (`current`) | les deux lectures les plus récentes ont donné une bonne mesure |
| Mesure en cours : il faut deux lectures (`measuring`) | la première lecture après l’activation, après une interruption, ou d’un nouveau port : un débit en demande deux |
| Inconnu : le commutateur a redémarré ou ses compteurs sont repartis de zéro (`unknown`, `reset`) | la durée de fonctionnement a reculé, ou la marque de discontinuité propre au port a bougé ; la lecture suivante redevient bonne. Un nombre d’erreurs ou de rejets que la lecture du redémarrage n’avait pas est compté à partir des deux lectures suivantes qui l’ont toutes deux |
| Inconnu : la liste des ports du commutateur a changé (`unknown`, `renumbered`) | le commutateur a donné ce numéro de port à un autre port (autre nom ou type) |
| Inconnu : la lecture n’était pas plausible (`unknown`, `implausible`) | plus de trafic que le port ne peut transporter, les deux horloges ne concordent pas, ou aucun temps ne s’est écoulé : DENIS ne l’affiche pas |
| Inconnu : trop de temps depuis la lecture précédente (`unknown`, `gap`) | plus de trois intervalles (au moins une heure) entre les deux lectures, une moyenne cacherait donc trop |
| Lu en partie (`partial`) | le commutateur n’a répondu qu’à une partie des compteurs d’octets |
| Non proposé par ce commutateur (`unsupported`) | aucun compteur d’octets, ou seulement des compteurs 32 bits trop petits pour ce port |
| Ignoré (`skipped`) | DENIS a laissé les compteurs hors de cette lecture (ils prenaient plus de 5 secondes), ou la lecture n’était pas permise |
| Dernière valeur connue *heure* (`stale`) | aucune mesure plus récente depuis plus de deux écarts d’échantillonnage et une minute (un écart d’échantillonnage est l’intervalle, ou l’intervalle plus 4 minutes quand l’intervalle est inférieur à 4 minutes : les compteurs sont mesurés au plus toutes les 4 minutes) ; le nombre affiché est ancien et étiqueté comme tel. Un port sans lien dont les compteurs n’ont pas bougé compte comme mesuré à chaque lecture. Une mesure datée de plus de deux intervalles (au moins 10 minutes) en avance sur l’horloge du serveur est aussi périmée (voir *Quand l’horloge du serveur est reculée*) |
| N’a pas pu être lu depuis ce serveur (`failed`) | la dernière tentative de lecture du commutateur a échoué ; les derniers nombres connus sont montrés à part, avec leur heure |
| Les compteurs sont désactivés pour ce commutateur (`off`) | l’état des ports est désactivé pour ce commutateur |

Une lecture échouée dit « DENIS could not read switch … from this server » (DENIS n’a pas pu lire le commutateur … depuis ce serveur). Elle ne dit jamais que le commutateur, ou les appareils
derrière lui, sont hors service : ce serveur n’a pas eu de réponse, et c’est tout ce qu’il sait.

**Lacunes dans un graphique.** Une portion de graphique sans bonne mesure est dessinée hachurée comme une lacune, jamais comme zéro, et la
liste *Lacunes dans ce graphique* sous le graphique (et l’infobulle) donne la raison en mots (le commutateur a redémarré ou ses
compteurs sont repartis de zéro, la liste des ports a changé, non plausible, trop de temps depuis la lecture précédente, lu en partie, ignoré,
non proposé, mesure en cours) et l’heure de la dernière mesure valide avant elle. Un port qui n’avait pas de lien est un zéro
mesuré, pas une lacune (« Pas de lien »). Une portion de plus de trois pas de graphique pendant laquelle le commutateur n’a pas été lu du tout est
« Perte de surveillance : le commutateur n’a pas été lu depuis ce serveur ». Le graphique de 24 heures a des pas de 5 minutes, celui de 7 jours
de 35 minutes.

### Surveiller un lien

Sur la carte d’un port, un administrateur de toute l’installation coche **Me prévenir quand ce lien tombe** (au plus 64 liens
par commutateur ; ports physiques et agrégations de liens, liaisons montantes comprises). DENIS dit alors quand le lien est coupé sur deux
lectures d’affilée, et de nouveau quand il est actif sur deux lectures d’affilée (« Recovered after … », rétabli après …). Un port que quelqu’un a coupé
n’est pas une panne : un avis ouvert pour lui est retiré sans « rétabli ». La surveillance est conservée par le numéro du port et son
nom : quand le commutateur donne au port un autre numéro (après un redémarrage ou un changement de module) et qu’exactement un port a
l’ancien nom, la surveillance s’y déplace ; quand aucun ou plusieurs l’ont, le lien n’est pas jugé jusqu’à ce qu’il soit recoché. Tant que
le commutateur ne peut pas être lu, ses liens surveillés sont « inconnus », pas coupés. Les ports et VLAN surveillés pour les *déplacements* (ci-dessus)
forment une liste distincte.

### Les événements, et ce qu’ils ne sont pas

Trois événements passent par la cloche et vos canaux, de la même façon qu’une interface de capture qui tombe : **un lien
surveillé est coupé**, **un commutateur a redémarré** (une fois par redémarrage, seulement quand la durée de fonctionnement a reculé et que la preuve est forte, voir
ci-dessous) et **un commutateur ne peut pas être lu depuis ce serveur** (après trois lectures planifiées échouées d’affilée ; il se ferme avec
la première bonne lecture). Les deux marques, **erreurs** et **très chargé**, sont montrées dans Équipements et sur le tableau de bord et vont
seulement à la cloche, pour les éditeurs et les administrateurs. Les chiffres et le tableau complet sont dans [Conditions d’état des
ports](#conditions-détat-des-ports-460).

Ce sont des **avis**, de la catégorie *Infrastructure* : jamais une alerte, jamais un incident, jamais le début d’une règle de détection,
d’une réponse de règle, d’une suggestion de blocage ou d’une proposition d’Autopilot, et jamais une raison de changer quoi que ce soit sur un commutateur. Qui
voit quel avis et ce qui va aux canaux (le minimum de chaque canal, le mode maintenance, la résolution PagerDuty) est dans
[comment un commutateur est lu, et ce qui est annoncé](#état-des-ports--comment-un-commutateur-est-lu-et-ce-qui-est-annoncé-460).

### Sur le tableau de bord et la page Santé

La liste **À vérifier** du tableau de bord montre ce qui demande une personne : les incidents de sécurité ouverts, un lien surveillé
coupé, un commutateur ou un site qui ne peut pas être lu, une interface de capture coupée, les rapports incomplets d’un site,
et les marques de port. Les éléments sont en groupes, toujours dans cet ordre : incidents de sécurité, pannes, surveillance, lacunes de données
et notes (les rapports incomplets d’un site sont une lacune de données, un commutateur que ce serveur ne peut pas lire relève de la surveillance). Au plus trois
lignes par groupe et sept en tout sont affichées ; **Tout afficher** sous un groupe en ouvre le reste. Chaque ligne dit la
gravité, ce qui s’est passé, son état, depuis quand, et **Ouvrir** ; un clic sur la ligne montre ses détails : où, depuis quand,
comment DENIS le sait (« Lu par SNMP depuis ce serveur DENIS », la dernière tentative et la dernière lecture valide) et l’étape
suivante. Un commutateur que ce serveur ne peut pas lire est une **Perte de surveillance** : l’état du commutateur lui-même n’est pas connu, et les conditions de port de ce
commutateur sont repliées dans cette seule ligne. Une liste vide dit ce qui est surveillé et ce qui ne l’est pas (commutateurs lus, combien
avec compteurs, liens surveillés, sites qui remontent des rapports), et non « tout va bien ». Chaque personne ne voit que les sites qu’elle peut lire. La
réponse derrière elle est [`GET /api/attention`](api.md#à-vérifier).

Un incident de sécurité ouvert vient toujours en premier, quelle que soit sa priorité, et à l’intérieur de chaque groupe les éléments vont par gravité :
un flot d’éléments opérationnels (cinquante liens coupés, soixante contrôles qui échouent) ne pousse jamais un incident hors de la liste. Pourquoi : un
incident est une personne ou un programme qui agit sur votre réseau, et les éléments opérationnels autour de lui en sont souvent la
conséquence ou le bruit ; un incident marqué « à examiner » est quand même un incident qu’une personne doit regarder. Les conditions d’un commutateur
en pause, ou dont l’état des ports est désactivé, ne sont pas listées : un tel commutateur est « Non surveillé ». Quand la liste des contrôles de
service ne peut pas être lue, une ligne le dit au lieu de ne montrer aucun contrôle.

La page **Santé** a un tableau **Lectures des commutateurs** : par commutateur la dernière lecture, la dernière bonne, le retard des
lectures, les échecs d’affilée, ce qu’il est advenu des compteurs et les 24 dernières heures en chiffres, avec des avertissements quand un commutateur ne peut pas
être lu, quand les lectures sont en retard, quand les compteurs sont ignorés ou non proposés, et quand une politique n’autorise pas une lecture
([Exploitation](operations.md#avertissements-de-santé-qui-signalent-des-données-que-vous-ne-voyez-pas)).

### Chiffres de l’appareil : processeur, mémoire, durée de fonctionnement (4.6.0)

Avec l’état des ports activé, une lecture demande aussi les chiffres propres au commutateur (en lecture seule, dans la même lecture, dans une phase à
part avec une limite de 3 secondes située à l’intérieur du temps que les compteurs avaient déjà, une nouvelle tentative par requête, et au plus 256 lignes
d’une même table). Lesquels un commutateur donné propose est une **meilleure estimation** : les identifiants sont ceux des textes MIB
(documenté), et rien n’a été lu sur un commutateur réel.

| Chiffre | Demandé dans cet ordre | Objet |
|---|---|---|
| Charge du processeur | seulement d’un commutateur que DENIS reconnaît comme Cisco : `cpmCPUTotal5minRev` (CISCO-PROCESS-MIB, `1.3.6.1.4.1.9.9.109.1.1.1.1.8`) ; puis `hrProcessorLoad` (HOST-RESOURCES-MIB, moyenne sur les processeurs) ; puis `100 - ssCpuIdle` (UCD-SNMP-MIB) | pourcentage |
| Utilisation de la mémoire | seulement d’un commutateur Cisco : le pool 1, « Processeur », de CISCO-MEMORY-POOL-MIB (`ciscoMemoryPoolUsed` et `Free` ; sur IOS XE il peut ne décrire que le pool d’un seul processus, meilleure estimation) ; puis les lignes `hrStorageRam` de `hrStorageTable` ; puis `memTotalReal` et `memAvailReal` (UCD-SNMP-MIB). Un commutateur sous Linux avec net-snmp compte les tampons et le cache comme utilisés ; DENIS les déduit là où le commutateur les liste (`Memory buffers`, `Cached memory`, `memBuffer`, `memCached` ; depuis la 4.10.1, meilleure estimation) | pourcentage du total |
| Durée de fonctionnement | `sysUpTime` et `hrSystemUptime`, que chaque lecture prenait déjà | affichée comme chiffre depuis la 4.6.0 |

La console affiche le chiffre avec la source qui a répondu (`GET /api/switches/{id}/device-health` la nomme sous
`sources`). Un chiffre que le commutateur ne propose pas est « Non proposé par ce commutateur » et rien n’est jugé. Un chiffre qui
n’a pas pu être lu cette fois (le temps était écoulé, le commutateur est devenu muet) est « inconnu » : une marque ouverte passe au gris et une marque
absente le reste. Aucun n’est jamais montré comme 0 %, et aucun ne dit que le commutateur est hors service. Depuis la 4.11.0, une table de processeurs plus longue
que les 256 lignes que lit DENIS est « inconnu » aussi : un chiffre sur une partie des processeurs ne serait pas celui du commutateur.

**La lecture d’une table augmente la charge du processeur du commutateur** (documenté par Cisco pour les grandes tables SNMP ; meilleure estimation pour les autres
marques), un chiffre pris pendant une lecture inclut donc la propre lecture de DENIS. C’est pourquoi le chiffre sur 5 minutes est préféré et
pourquoi `cpu_high` est une **marque** (cloche seulement, jamais un message vers un canal) : le processeur à 90 % ou plus dans 3 des 4 dernières
lectures qui le connaissaient, prenant fin quand les 4 sont sous 80 %. `mem_high` est pareil avec 90 % et 85 %. Les seuils sont
fixes en 4.6.0.

### Power over Ethernet (4.6.0)

Si le commutateur propose POWER-ETHERNET-MIB (RFC 3621, documenté ; quels modèles l’implémentent est une meilleure estimation), une lecture demande aussi
la puissance, l’état, la consommation et le seuil d’utilisation de chaque groupe PoE et, seulement quand il y a un groupe, l’état de
détection et la classe de chaque port PoE.

* **État et classe, pas les watts.** La MIB standard n’a aucun chiffre pour la puissance d’un port, DENIS montre donc l’état d’un port
  PoE (désactivé, en recherche, alimentation, défaut, test, autre défaut) et sa classe, et le dit (documenté).
* **`poe_fault`** (une marque, cloche seulement) : un port signale un défaut alors que son alimentation est activée,
  sur 2 lectures d’affilée. **`poe_budget`** (une marque, cloche seulement) : l’alimentation signale un défaut, ou
  l’utilisation d’un groupe PoE (souvent un membre d’une pile) est égale ou supérieure au seuil propre de ce groupe
  (90 % de sa puissance quand il n’en donne pas) dans 3 des 4 dernières lectures. Les watts affichés sont la somme des
  groupes ; la marque est jugée par groupe, un membre plein n’est donc pas caché par les autres. Les groupes qui
  partagent leur puissance sont aussi jugés un par un (meilleure estimation).
* **Quel port est-ce ?** La RFC 3621 ne dit pas comment un port PoE (groupe et numéro) se rattache à une interface.
  DENIS n’en rattache un que lorsqu’exactement un nom d’interface physique se termine par `/<port>` dans ce module
  (parmi plusieurs, celui des ports intégrés, `1/0/5` et non `1/1/5`), ou quand le commutateur a un seul groupe et
  autant de ports PoE que de ports physiques ; sinon le port PoE est listé par son propre numéro et n’est pas
  rattaché. Chaque réponse dit comment il a été rattaché (`name` ou `position`), et c’est une **meilleure estimation** (vérifié
  seulement contre un commutateur de substitution).
* Un commutateur sans PoE répond « non proposé », pas une erreur. `GET /api/switches/{id}/poe` répond `200` avec
  `"offered": false`.

### Un lien qui change sans cesse (4.6.0)

Une lecture enregistre un **changement de lien** pour un port quand l’état de son lien diffère de la lecture précédente, ou quand son propre temps
de « dernier changement » a avancé alors que le commutateur n’a pas redémarré (les deux colonnes sont IF-MIB, RFC 2863, documenté). Les nombres bruts
de l’horloge du commutateur sont comparés, un redémarrage ou un compteur de fonctionnement qui a rebouclé est donc « pas de preuve », jamais un changement (vérifié).
Un lien qui a rebondi trois fois entre deux lectures est **un** changement enregistré, c’est tout ce qu’une lecture peut voir.

* La carte du port montre le **nombre de changements de lien au cours des 24 dernières heures**.
* Pour un lien que vous surveillez, la condition **`flapping`** s’ouvre à 3 changements enregistrés en 60 minutes et
  se ferme quand 60 minutes passent sans aucun (cloche et canaux). Un commutateur lu moins souvent que toutes les 10
  minutes est jugé sur ses 6 dernières lectures à la place, car une lecture enregistre un changement. Avant la 4.6.0,
  un lien qui rebondissait entre les lectures n’ouvrait rien ; que le compte corresponde à ce qu’une personne
  appellerait un lien instable sur un commutateur réel est une meilleure estimation.

### L’historique et sa taille

Deux sortes d’historique sont conservées.

* **Échantillons**, les chiffres de trafic et d’erreurs de chaque lecture et l’enregistrement de chaque lecture : **8 jours** par défaut, de 1 à
  30, élagués chaque heure selon leur propre période (indépendante de la période des événements et des alertes). La période est
  `port_history_days`, réglée sous *Conservation des données* dans la console ou par `PUT /api/retention`.
* **Chiffres horaires** (4.6.0), pour un long historique qui ne coûte pas une ligne par port et par lecture : `port_hourly` et
  `switch_hourly` contiennent une ligne par port et par heure (trafic, erreurs, combien de secondes étaient bonnes ou inconnues, changements de lien,
  et l’utilisation la plus élevée) et une par commutateur et par heure (processeur, mémoire, PoE). Ils sont conservés `port_rollup_days` (de 30 à 400,
  90 par défaut ; réglé de la même façon, voir [Exploitation](operations.md#conservation)) et au plus 5 000 000 de
  lignes, l’heure la plus ancienne d’abord.

Une heure est agrégée une fois qu’elle a au moins deux heures (davantage avec un long intervalle de lecture), au plus 48 heures par commutateur
et par passage, une longue interruption est donc rattrapée sur plusieurs passages. Une heure dans laquelle un port n’a aucune lecture n’écrit aucune ligne pour ce
port : un graphique y montre un trou, jamais un « coupé » deviné. **Les échantillons bruts ne sont retirés que pour les heures déjà agrégées**, une
agrégation qui échoue ou prend du retard ne perd donc rien que les réglages conservent (vérifié). L’agrégation répartit une lecture qui
chevauche une heure exactement comme le fait un graphique, un graphique à partir des heures égale donc un graphique à partir des échantillons sur la même plage à
l’arrondi près (vérifié).

Le graphique d’un port et le graphique des chiffres d’un commutateur proposent **24 heures, 7 jours, 30 jours, 90 jours et un an**
(`?range=24h|7d|30d|90d|1y`), au plus 300 intervalles. La réponse dit d’où viennent les données (`source` : `samples`,
`hourly` ou `mixed`) et depuis quand des données existent (`kept_from`) ; une plage plus longue que ce qui est conservé est dessinée à partir de `kept_from`,
sans remplissage.

**Taille** (meilleure estimation, non mesurée) : avec 50 commutateurs de 48 ports lus toutes les 5 minutes, 8 jours d’échantillons représentent environ 200 à
400 Mo de plus dans la base de données. Les chiffres horaires d’un commutateur de 48 ports dont tous les ports sont actifs font 48 x 24 = 1 152 lignes par
jour, environ 104 000 en 90 jours (calcul). Un commutateur retiré de la liste emporte ses lignes ; les lignes d’un port que le
commutateur ne liste plus disparaissent quand son historique a expiré. *Effacer toutes les données* les supprime aussi.

### Conditions d’état des ports (4.6.0)

Avec l’état activé pour un commutateur, DENIS garde pour lui ces sortes de conditions. Chaque lecture du commutateur est jugée mauvaise,
bonne, ni l’une ni l’autre, inconnue, ou rien à juger, et la condition évolue selon le tableau ci-dessous (il est généré à partir du
code). Une lecture échouée est « inconnue » pour chaque port : une panne ouverte reste et devient grise, un port sans panne n’ouvre rien,
et le commutateur lui-même n’est « impossible à lire depuis ce serveur » qu’après trois échecs planifiés d’affilée. DENIS ne dit
jamais qu’un commutateur, ou un appareil derrière lui, est hors service parce qu’une lecture a échoué. Un port que quelqu’un a coupé n’a
« rien à juger » : une panne ouverte sur lui est retirée sans message « rétabli ». De même pour une marque `errors` ou `busy` sur
un port dont le lien n’est plus actif (un câble débranché) : un port sans lien n’a aucun trafic à juger, et laisser la
marque « inconnue » la griserait, ainsi que tout le commutateur, aussi longtemps que le port reste débranché. Testé contre un commutateur de substitution
seulement.

<!-- port-conditions:begin -->

| Condition | Concerne | Mauvaise quand | Bonne quand | Mauvaises lectures d’affilée pour ouvrir (B) | Bonnes lectures d’affilée pour fermer (G) | Canaux |
|---|---|---|---|---|---|---|
| `unreadable` | un commutateur | une lecture planifiée a échoué | une lecture a réussi | 3 | 1 | cloche et canaux |
| `link_down` | un lien surveillé | le lien est coupé, absent ou coupé en couche inférieure alors que le port est activé | le lien est actif | 2 | 2 | cloche et canaux |
| `errors` | un port avec un historique | des erreurs en entrée ou en sortie dans au moins 3 des 4 derniers bons échantillons | aucune erreur dans les 4 derniers bons échantillons | 1 | 1 | cloche seulement |
| `busy` | un port avec un historique et une vitesse connue | utilisation à 90 % ou plus dans au moins 3 des 4 derniers bons échantillons | utilisation sous 80 % dans les 4 derniers bons échantillons | 1 | 1 | cloche seulement |
| `flapping` | un lien surveillé | 3 changements de lien enregistrés ou plus au cours des 60 dernières minutes (6 lectures, quand elles prennent plus longtemps) | aucun changement de lien pendant ce temps | 1 | 1 | cloche et canaux |
| `cpu_high` | un commutateur qui propose sa charge processeur | processeur à 90 % ou plus dans au moins 3 des 4 dernières lectures qui la connaissaient | sous 80 % dans les 4 dernières lectures qui la connaissaient | 1 | 1 | cloche seulement |
| `mem_high` | un commutateur qui propose son utilisation de mémoire | utilisation de la mémoire à 90 % ou plus dans au moins 3 des 4 dernières lectures qui la connaissaient | sous 85 % dans les 4 dernières lectures qui la connaissaient | 1 | 1 | cloche seulement |
| `poe_fault` | un port PoE | le port signale un défaut alors que son alimentation est activée | le port alimente, recherche ou est désactivé | 2 | 2 | cloche seulement |
| `poe_budget` | un commutateur qui propose son alimentation PoE | l’alimentation est en défaut, ou l’utilisation d’un groupe PoE est égale ou supérieure à son propre seuil (sinon 90 % de sa puissance) dans au moins 3 des 4 dernières lectures | en dessous dans les 4 dernières lectures | 1 | 1 | cloche seulement |

| De | Mauvaise | Bonne | Ni l’une ni l’autre | Inconnue | Rien à juger |
|---|---|---|---|---|---|
| clear | `pending` n=1 ; à n = B : `open`, **ouverte** | clear | clear | clear | clear |
| `pending` | `pending` n+1 ; à n = B : `open`, **ouverte** | clear | `pending` | clear | clear |
| `open` | `open` | `recovering` n=1 ; à n = G : clear, **rétablie** | `open` | `unknown` | clear, **retirée** |
| `recovering` | `open` (pas de nouvel événement) | `recovering` n+1 ; à n = G : clear, **rétablie** | `recovering` | `unknown` | clear, **retirée** |
| `unknown` | `open` (pas de nouvel événement) | `recovering` n=1 ; à n = G : clear, **rétablie** | `unknown` | `unknown` | clear, **retirée** |

<!-- port-conditions:end -->

### État des ports : comment un commutateur est lu, et ce qui est annoncé (4.6.0)

Testé contre un commutateur de substitution seulement ; aucun commutateur réel n’a encore été lu avec.

**Un seul chemin pour chaque lecture.** La planification et **Lire maintenant** lisent un commutateur de la même façon, l’un après l’autre (un
verrou par commutateur, que la relecture avant une action de port attend aussi). Avec l’état activé, les compteurs de trafic et d’erreurs
sont lus dans la même lecture, juste après la liste des ports, avec leur propre limite de temps de 5 secondes ; quand elle est
dépassée, les compteurs sont « ignorés » pour cette lecture et le reste du commutateur est lu comme toujours. Les compteurs ne sont lus que
lorsque la dernière mesure d’un port a environ 4 minutes (3 minutes 30 secondes : un tic de boucle de marge, puisque la
mesure est prise un instant après le début de la lecture), un **Lire maintenant** juste après une lecture planifiée (ou un intervalle
d’interrogation de 60 secondes) n’ajoute donc pas de seconde mesure : la lecture suivante mesure toute la durée. Une lecture entière peut durer
au plus l’intervalle et jamais plus de 2 minutes ; un commutateur qui cesse de répondre à mi-chemin est coupé là, les tables qu’il
n’a pas atteintes sont marquées incomplètes (la lecture est « lue avec une table coupée »), et le commutateur suivant est lu à
l’heure. Seule une coupure des noms de ports eux-mêmes laisse un lien surveillé « inconnu » ; une table d’alias, de vitesse ou d’état coupée
ne le fait pas. DENIS ne fait que lire
(`GET`, `GETNEXT`, `GETBULK`) avec la communauté en lecture ou l’utilisateur en lecture ; l’identifiant d’écriture n’est jamais utilisé pour cela.

**Chaque tentative est enregistrée.** Chaque lecture écrit une ligne de son résultat : lue, aucune réponse depuis ce serveur, refusée
ou autre erreur, non permise par la politique sortante du locataire (au plus une telle ligne par intervalle), ou lue avec une
table coupée ; et ce qu’il est advenu des compteurs (lus, en partie, ignorés, non proposés par le commutateur, pas encore dus, désactivés).
Santé et la carte de port du commutateur lisent ces lignes. Elles sont écrites pour chaque commutateur, avec l’état activé ou désactivé.

**Quand les lectures échouent.** Un commutateur qui a échoué trois lectures d’affilée est lu un intervalle sur deux jusqu’à ce qu’une lecture
réussisse (un **Lire maintenant** réussi le remet immédiatement au calendrier normal). « Impossible à lire » s’ouvre après trois
échecs **planifiés** d’affilée ; un **Lire maintenant** échoué ne l’ouvre jamais (quelqu’un essayant un mauvais mot de passe à la main), un
réussi le ferme. L’avis dit ce que ce serveur a vu : « DENIS could not read switch … from this server ». Il
ne dit jamais que le commutateur, ou un appareil derrière lui, est hors service ou hors ligne.

**L’état d’un commutateur** (Santé, Réseau -> Équipements, la carte, la page d’un appareil) est jugé d’après sa
tentative la plus récente. Un commutateur dont la tentative la plus récente n’était pas permise par la politique
sortante du locataire est *Inconnu* (raison `not_allowed` : rien n’a été demandé), jamais *En bon état* ; ses conditions
ouvertes (un lien qui était coupé) sont *inconnues* jusqu’à ce qu’il soit lu de nouveau, et aucun avis ne dit qu’elles
ont pris fin. Après une tentative échouée qui ne l’a pas encore rendu « impossible à lire » (moins de trois
d’affilée), le commutateur garde son dernier état tel qu’à la dernière lecture qui l’a lu, et cet état devient périmé
de lui-même quand aucune lecture ne réussit pendant trois intervalles et deux minutes. Une sorte de condition que
cette version ne connaît pas (écrite par une version plus récente) est *Inconnue*, jamais omise. L’avertissement « non
permis » de Santé reste tant que les lignes refusées continuent d’arriver (aussi quand le commutateur est essayé un
intervalle sur deux après des échecs), et un commutateur non permis n’est pas listé comme « n’a pas pu être lu N fois
».

**Quand l’horloge du serveur est reculée.** DENIS horodate chaque lecture avec l’horloge de ce serveur. Quand cette horloge était
en avance puis est corrigée (NTP corrigeant une horloge matérielle erronée, une machine virtuelle restaurée d’un instantané), les horodatages
stockés se trouvent dans le futur. Un horodatage en avance de plus de deux intervalles, et d’au moins 10 minutes, sur l’horloge est pris pour un tel
recul : les lectures planifiées et **Lire maintenant** continuent comme si la dernière lecture n’existait pas, l’instantané du commutateur est
de nouveau enregistré, les compteurs sont dus, les nouvelles lignes sont horodatées avec l’heure corrigée, et un état jugé d’après un tel horodatage
affiche *Inconnu* (périmé) jusqu’à l’arrivée d’une nouvelle lecture. Pourquoi : sinon rien ne serait lu, et un travail arrêté
afficherait encore *En bon état*, aussi longtemps que l’horloge avait été en avance. Une petite correction (quelques secondes) n’est pas un recul. Les
lignes futures restent dans l’historique jusqu’à ce que le temps réel les dépasse, un graphique peut donc s’y terminer par une courte lacune.

**`--passive-only` et le profil OT.** Un commutateur que vous avez ajouté est lu quoi qu’ils disent, compteurs compris : c’est une
adresse que vous avez saisie, lue avec le seul identifiant de lecture, pas une sonde du réseau. Si une installation ne doit
rien envoyer du tout, n’y ajoutez pas de commutateurs. Les exceptions de sondage par réseau (pas de balayage de ports, pas de ping) ne s’appliquent pas non plus
au SNMP vers un commutateur configuré. La politique sortante d’un locataire, si : une adresse en dehors n’est pas lue.

**Haute disponibilité.** Seul le nœud actif lit les commutateurs ; un nœud qui perd son bail pendant qu’un commutateur répond n’écrit
rien de cette lecture.

**Ce qui est annoncé.** Les conditions ci-dessus deviennent des avis dans la cloche, catégorie **Infrastructure**, et vont aux
canaux par le chemin habituel (le minimum de chaque canal, le mode maintenance, le plafond ; un incident PagerDuty est résolu
quand la condition prend fin) :

| Avis | Qui le voit | Canaux |
|---|---|---|
| Le commutateur {switch} ne peut pas être lu depuis ce serveur, et « peut de nouveau être lu » | toute personne pouvant lire le site du commutateur | oui (`warn`) |
| Le lien {port} de {switch} est coupé, et « est de nouveau actif » | toute personne pouvant lire le site du commutateur | oui (`high`) |
| Le commutateur {switch} a redémarré (la durée de fonctionnement a reculé et la plupart des compteurs sont repartis de zéro) | toute personne pouvant lire le site du commutateur | oui (`warn`) |
| Le port {port} de {switch} a des erreurs / est occupé, et leur fin | éditeurs et administrateurs | cloche seulement |

Une condition qui n’a plus rien à juger (état désactivé, commutateur en pause ou retiré, lien plus
surveillé, port coupé) ferme son avis sans message propre. Chaque condition garde un seul avis tant qu’elle
dure, quel que soit le nom donné au port (la clé est l’identifiant du commutateur et le numéro du port). Si DENIS s’arrête entre
l’enregistrement d’un changement et l’émission de son avis, l’avis est émis au passage suivant de la boucle des commutateurs (dans les 30
secondes) ; un avis émis deux fois est une seule ligne dans la cloche.

**Jamais une action.** Ce sont des avis, ni des alertes ni des incidents : aucune règle de détection, aucune réponse de règle, aucune suggestion de
blocage et aucune proposition d’Autopilot n’en part, et rien n’est jamais changé sur un commutateur à cause d’eux.

**Le journal des changements** (*Modifications* sur le commutateur, `GET /api/topology/changes`) enregistre aussi un lien de port qui monte ou tombe
entre deux lectures planifiées (`port_link`), un redémarrage du commutateur (`switch_restart`), un redémarrage de son seul agent SNMP
(`snmp_restart`, sans avis) et le rebouclage à 497 jours de sa durée de fonctionnement (`uptime_wrap`).

**Historique.** Les échantillons et les lignes de lecture sont conservés 8 jours par défaut (de 1 à 30 jours, `port_history_days` de
`PUT /api/retention` ou la page *Conservation des données* de la console) et élagués chaque heure ; les lignes d’un
port que le commutateur ne liste plus disparaissent quand son historique a disparu ([L’historique et sa taille](#lhistorique-et-sa-taille)).

## Ce qui est vérifié, et ce qui ne l’est pas

Le client SNMP (encodage et décodage BER, parcours GET, GETBULK et GETNEXT) est testé contre des suites d’octets calculées
à partir des spécifications, contre des réponses hostiles et corrompues (il ne panique jamais ; chaque longueur est bornée), et contre
deux commutateurs de substitution indépendants (l’un écrit en Rust pour les tests, l’autre en JavaScript pour le test de navigateur).
Il a été essayé contre **deux commutateurs réels : un Cisco Catalyst WS-C2960X-48TS-L** (IOS 15.2(7)E4, SNMPv2c et SNMPv3 avec SHA-1 et AES-128 ; lecture, contrôle des ports, déplacement en VLAN de quarantaine, placement LLDP ; voir [Contrôle des ports par SNMP](nac/snmp.md#configuration-rapide--cisco-catalyst-2960-x)) **et un D-Link DGS-1100-08V2** (2026-10-01). Le D-Link répond à IF-MIB (les noms uniquement
dans `ifDescr`, « port1 » à « port8 » ; `ifType`, `ifAdminStatus`, `ifOperStatus`), mais **aucune table de transfert, aucune correspondance des
ports de pont et aucun LLDP**, DENIS liste donc ses ports et ne peut y placer aucun appareil. Il répond aux grandes requêtes GETBULK par
`tooBig` (DENIS demande maintenant moins de lignes par réponse), et à un GET de plusieurs variables, dont il lui en manque une, par celle-là
seulement (DENIS fait maintenant correspondre les réponses par OID et redemande le reste). Les fournisseurs diffèrent (communautés par VLAN sur
certains modèles Cisco, numérotation des ports locaux LLDP, correspondances ports de pont vers interfaces), lisez donc la carte d’un œil critique au début et
merci de signaler un commutateur qui montre quelque chose de faux.

Le contrôle des ports sur le D-Link (un port vide, à la main, avec le propre code de connecteur de DENIS) : un SET d’`ifAdminStatus` avec
la communauté d’écriture a été accepté et relu comme coupé ; le port est revenu avec un SET à « allumé » ; un SET avec la
communauté en **lecture** n’a eu **aucune réponse** (silence, pas un état d’erreur) et n’a rien changé ; un port remis en service en dehors de
DENIS (`snmpset`) a été remarqué par l’interrogation suivante comme une dérive. Un plan par la console est refusé sur chaque port de ce
commutateur (« pas de table de transfert »), comme il se doit. Le refus sur liaison montante a été vu sur le Catalyst 2960-X, qui a une table de transfert (depuis la 4.2, une liaison montante est au lieu de cela un avertissement à cocher à la main ; cela n’a pas encore été essayé sur le commutateur). **Pas encore vérifié :** si un blocage
survit à un redémarrage du commutateur (avec et sans enregistrement de la configuration), et le refus de se couper soi-même sur du matériel réel ;
ceux-ci ne sont testés que contre les commutateurs de substitution.

La fenêtre de réponse de la 4.1 pour les commutateurs (expiration, une action par port, dérive relue par la tâche de réconciliation) et la **quarantaine
par VLAN** ont été testées sur le **Catalyst 2960-X** (`vmVlan`, les vérifications de VLAN, prolongation, levée, le refus sur liaison montante) avec SNMPv2c
et SNMPv3, et sinon contre le commutateur de substitution. Non essayé sur aucun commutateur réel : une écriture Q-BRIDGE `dot1qPvid` seule
déplaçant un port sur un commutateur non Cisco, et ce que le rebond fait à un appareil réel. C’est pourquoi la quarantaine par VLAN sur
un commutateur qui n’est pas Cisco est étiquetée expérimentale.

**L’état des ports (4.6.0)** n’a été testé que contre le commutateur de substitution : les compteurs, les échantillons, la règle « pas encore
dû », un lien surveillé qui tombe et remonte, un commutateur qui cesse de répondre, un redémarrage et les vérifications de haute disponibilité. Aucun
commutateur réel n’a encore été lu avec, on ne sait donc pas quels compteurs un modèle donné propose, à quelle fréquence il les met à jour et comment il
signale un redémarrage.

Les ajouts de la 4.6.0 (processeur, mémoire, PoE, changements de lien et agrégation horaire) ont été testés de la même façon, contre le
seul commutateur de substitution : un commutateur qui n’en propose aucun (tout « non proposé », la lecture réussit quand même), un commutateur qui cesse
de répondre à l’intérieur de la phase supplémentaire (la lecture et ses échantillons sont quand même écrits), trois rebonds de lien entre des lectures
ouvrant un seul `flapping`, un chiffre de mémoire de 64 Gio sans débordement, l’agrégation égale aux échantillons, et une agrégation qui échoue
ne perdant rien. **Non vérifié :** quel modèle réel propose quel objet processeur, mémoire ou PoE et avec quels chiffres
(Cisco, Hewlett Packard Enterprise, D-Link, TP-Link et d’autres diffèrent) ; si `cpmCPUTotal5minRev` et le pool de mémoire
décrivent tout le commutateur sur IOS XE et sur une pile ; la correspondance port PoE vers interface sur un commutateur réel ; et quelle
charge supplémentaire les lectures supplémentaires mettent sur un petit commutateur.

La signification des quatre états d’un commutateur, d’un contrôle ou d’une configuration surveillés est dans [Exploitation](operations.md#ce-que-signifient-les-quatre-états).

## SNMPv3

Un commutateur peut être lu, et ses ports contrôlés, avec **SNMPv3** au lieu de SNMPv2c. Choisissez la **Version SNMP** dans le
formulaire du commutateur. Un commutateur réglé sur SNMPv3 n’est **jamais** interrogé avec SNMPv2c : il n’y a pas de repli, et une réponse avec un niveau de sécurité
plus faible que la requête est ignorée.

**Ce qui est pris en charge** (le modèle de sécurité fondé sur l’utilisateur, RFC 3414) :

| | Pris en charge |
|---|---|
| Niveaux de sécurité | `authPriv` (signé et chiffré, **recommandé**), `authNoPriv` (signé seulement), `noAuthNoPriv` (rien, pour un laboratoire isolé seulement) |
| Authentification | HMAC-SHA-1 (RFC 3414) et HMAC-SHA-2 : SHA-224, **SHA-256**, SHA-384, **SHA-512** (RFC 7860) |
| Confidentialité | **AES-128** (RFC 3826) ; AES-192 et AES-256 sont proposés mais **expérimentaux** (les fournisseurs dérivent ces clés de façons différentes, DENIS utilise la méthode de net-snmp) |
| Non pris en charge | la confidentialité **DES** et l’authentification **MD5** (toutes deux retirées), les traps et informs (DENIS ne fait qu’interroger) |
| Requêtes | GET, GETNEXT, GETBULK et le seul SET du contrôle des ports, avec nouvelles tentatives, délais et tailles de message bornés |

**Recommandé :** `authPriv`, SHA-256 ou SHA-512, AES-128, des mots de passe de 8 à 128 caractères (utilisez-en de longs). Utilisez les
protocoles les plus forts que le commutateur propose : le **Catalyst 2960-X sous IOS 15.2 ne propose que SHA-1 et AES-128**, choisissez donc
SHA-1 et AES-128 pour lui ; c’est encore bien mieux que SNMPv2c.

**Deux utilisateurs, comme avec les deux communautés.** L’**utilisateur en lecture** sert à chaque interrogation et n’a besoin que d’un accès en lecture. L’
**utilisateur d’écriture** ne sert qu’à couper et remettre un port et à le déplacer dans le VLAN de quarantaine et retour (voir [Désactiver un port](#désactiver-un-port)) ;
donnez-lui un accès en écriture à `ifAdminStatus` seulement (sur un commutateur Cisco aussi `vmVlan` pour le VLAN de quarantaine, voir ci-dessous), et
gardez-le distinct, pour que l’interrogation ne porte jamais de droits d’écriture.
Laissez le nom de l’utilisateur d’écriture vide et DENIS reste en lecture seule sur ce commutateur. Le contrôle des ports par SNMPv3 est validé sur le
Catalyst 2960-X (SHA-1, AES-128) et, depuis la 4.2, n’exige pas *Autoriser les actions expérimentales (usage en laboratoire)*, comme SNMPv2c ; les autres
modèles de commutateurs restent non testés. Les mêmes règles que pour les communautés s’appliquent
aux mots de passe : ils sont stockés chiffrés avec la clé secrète de l’installation, ne sont jamais renvoyés par l’API ni affichés
de nouveau, jamais journalisés ni audités, exclus des sauvegardes (la restauration les redemande), et un mot de passe vide à l’enregistrement
conserve celui qui est stocké **seulement tant que l’adresse du commutateur et le nom d’utilisateur restent les mêmes**. Après un changement d’adresse ou
d’utilisateur, saisissez de nouveau les mots de passe.

**Comment cela fonctionne.** DENIS demande d’abord au commutateur son **identifiant de moteur** (une requête non authentifiée à laquelle tout agent SNMPv3
répond), transforme chaque mot de passe en une clé pour ce moteur (RFC 3414 annexe A.2 : le mot de passe est haché sur 1 Mio, le
résultat est gardé en mémoire pour qu’une interrogation ne le répète pas), puis signe et chiffre chaque requête. Le commutateur vérifie
le message par rapport à sa propre horloge : un message décalé de plus de 150 secondes, ou d’avant un redémarrage, est refusé avec un
rapport `notInTimeWindows`, qui est signé, DENIS prend donc le nombre de démarrages et l’heure du commutateur dans celui-ci et redemande
(au plus deux fois). Un mot de passe erroné, un utilisateur inconnu ou un niveau que l’utilisateur n’a pas le droit d’utiliser apparaît sous forme de phrase simple dans la
ligne du commutateur (« Le commutateur a rejeté l’authentification. La cause la plus probable est le protocole d’authentification ... » ; un simple
« SHA » sur un commutateur signifie SHA-1, pas SHA-256, vérifiez donc d’abord le protocole et ensuite le mot de passe). Un commutateur
qui ne répond pas du tout dit « aucune réponse de l’appareil ». Un mot de passe de **confidentialité** erroné est souvent le silence, parce que
beaucoup d’agents abandonnent simplement ce qu’ils ne peuvent pas déchiffrer.

**L’identifiant de moteur est épinglé (4.1.2).** Comme la première requête n’est pas authentifiée, quelqu’un sur le chemin pourrait y répondre
à la place d’un autre commutateur. La première interrogation dont la réponse est authentifiée épingle donc l’identifiant de moteur du commutateur, et le contrôle des ports
n’est envoyé qu’à ce moteur (un commutateur ajouté avant la 4.1.2 est épinglé à sa prochaine interrogation). Si le commutateur répond ensuite avec
un autre identifiant de moteur (il a été remplacé ou sa configuration SNMP réinitialisée, ou quelqu’un répond à sa place), les interrogations continuent, la
ligne du commutateur sur *Réseau → Équipements* est marquée *ID de moteur modifié* et son détail montre les deux identifiants, et la désactivation ou la réactivation d’un port est refusée jusqu’à ce qu’un
administrateur appuie sur **Confirmer le nouvel identifiant de moteur**. Changer l’adresse du commutateur supprime l’épingle. Donnez à chaque commutateur son
propre mot de passe d’utilisateur d’écriture : une clé localisée pour un commutateur ne fonctionne alors jamais sur un autre.

**Lecture Cisco par VLAN.** En SNMPv2c, un commutateur Cisco IOS donne la table de transfert de chaque VLAN par
`community@vlan`. En SNMPv3, DENIS lit à la place le **contexte** SNMP `vlan-<n>`, avec le même utilisateur et les mêmes clés. Le
groupe sur le commutateur doit être autorisé à utiliser ces contextes (voir les étapes Cisco ci-dessous).

### Configurer SNMPv3 sur un commutateur Cisco IOS (Catalyst 2960-X)

Exemple pour un serveur DENIS à `192.0.2.10`. Remplacez les noms de groupe, d’utilisateur et de mot de passe. Créez d’abord l’utilisateur en lecture et
appuyez sur **Lire maintenant** avant d’ajouter l’utilisateur d’écriture.

```
ip access-list standard DENIS-SNMP
 permit 192.0.2.10
!
snmp-server view DENIS-READ iso included
! write view: ifAdminStatus (switch a port off and on) and vmVlan (move a port to the quarantine VLAN)
snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
!
! read group: read-only, authentication and encryption required, also for the per-VLAN contexts
snmp-server group DENIS-RO v3 priv read DENIS-READ access DENIS-SNMP
snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ access DENIS-SNMP
! write group: may write only what the write view contains
snmp-server group DENIS-RW v3 priv read DENIS-READ write DENIS-WRITE access DENIS-SNMP
!
snmp-server user denis-ro DENIS-RO v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
snmp-server user denis-rw DENIS-RW v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
```

Puis dans DENIS : *Réseau* → *Équipements* → ajoutez ou modifiez le commutateur → **Version SNMP : SNMPv3** → utilisateur `denis-ro`,
niveau `authPriv`, authentification **SHA-1**, confidentialité **AES-128**, et les deux mots de passe. Pour le contrôle des ports, ouvrez *Autoriser
DENIS à désactiver des ports sur ce commutateur* et saisissez `denis-rw` et ses mots de passe.

**La vue d’écriture a besoin des deux lignes.** `1.3.6.1.2.1.2.2.1.7` (`ifAdminStatus`) est ce qu’écrit *Désactiver le port* ;
`1.3.6.1.4.1.9.9.68.1.2.2.1.2` (`vmVlan`, CISCO-VLAN-MEMBERSHIP-MIB `vmMembershipEntry.2`) est ce qu’écrit *Déplacer le port dans
le VLAN de quarantaine*. Une vue d’écriture avec seulement `ifAdminStatus` laisse DENIS couper des ports, et chaque déplacement en quarantaine
échoue sur le commutateur. Ne laissez de côté la deuxième ligne que si vous n’utiliserez jamais le VLAN de quarantaine. `show snmp view | include
DENIS` montre ce que contient chaque vue. La deuxième ligne de contexte du groupe en lecture (`context vlan- match prefix`) est ce qui
permet à l’utilisateur en lecture de lire la table de transfert de chaque VLAN ; sans elle, seul le VLAN 1 est lu.

Remarques : les lignes d’utilisateur ne sont pas montrées dans `show running-config` (les clés sont conservées sous une forme liée à l’identifiant
de moteur SNMP du commutateur, changer `snmp-server engineID` les invalide donc : recréez les utilisateurs). `show snmp user` les liste.
Les lignes de contexte par VLAN sont la partie à vérifier sur votre version d’IOS ; si la table de transfert des VLAN autres que 1 reste
vide, c’est la première chose à regarder. DENIS n’enregistre jamais la configuration du commutateur. Ceci a été configuré et lu sur un
Catalyst WS-C2960X-48TS-L avec IOS 15.2(7)E4 ; la configuration rapide complète, avec la vue d’écriture pour le VLAN de quarantaine, est dans
[Contrôle des ports par SNMP](nac/snmp.md#configuration-rapide--cisco-catalyst-2960-x).

### Configurer SNMPv3 sur un autre commutateur

Les noms diffèrent, les éléments sont les mêmes :

1. Créez un **utilisateur SNMPv3 en lecture seule** avec le niveau de sécurité **authPriv**, l’authentification SHA-256 ou SHA-512 (SHA-1 si
   c’est tout ce qu’il y a), la confidentialité AES-128, et des mots de passe d’au moins 8 caractères.
2. Donnez-lui une vue de lecture d’au moins les arbres system, interfaces (IF-MIB), LLDP, BRIDGE-MIB et Q-BRIDGE-MIB (ou tout
   l’arbre `iso`).
3. N’autorisez que l’adresse du serveur DENIS à l’utiliser (une liste d’accès ou une ACL de gestion, là où le commutateur en a une).
4. Pour le contrôle des ports, créez un **deuxième utilisateur** associé à un groupe avec un accès en **écriture** à `ifAdminStatus`
   (`1.3.6.1.2.1.2.2.1.7`) seulement. Le déplacement en VLAN de quarantaine sur un commutateur non Cisco écrit `dot1qPvid`
   (`1.3.6.1.2.1.17.7.1.4.5.1.1`), qui doit alors figurer aussi dans la vue d’écriture.
5. Saisissez les deux dans DENIS comme ci-dessus, appuyez sur **Lire maintenant** et vérifiez que les ports et les adresses MAC apparaissent.

Si le commutateur ne propose que DES ou MD5, DENIS ne peut pas utiliser SNMPv3 avec lui : utilisez SNMPv2c sur un réseau de gestion.

**Vérification.** SNMPv3 a été vérifié contre les vecteurs de test des RFC, contre une seconde implémentation SNMP indépendante
(net-snmp, avec SHA-1 et AES-128) et contre des commutateurs de substitution (chaque niveau et protocole, mots de passe erronés, horloge
décalée, message rejoué, tentative de rétrogradation), puis sur un **Catalyst 2960-X** réel (IOS 15.2(7)E4, SHA-1 et
AES-128, `authPriv`). Il n’a pas été essayé sur une autre marque, traitez donc les premières lectures d’un autre commutateur comme un test.

**Pas encore pris en charge (SNMPv2c seulement) :** rien de cela ne change pour les commutateurs SNMPv2c ; ils fonctionnent exactement comme avant.

## Détails depuis la console

Explications qui étaient auparavant imprimées sur les écrans de la console. La console en affiche une version courte derrière le petit bouton (i) après le libellé qu’il explique ; « En savoir plus dans la doc » y mène ici.

* Les lignes courbes montrent derrière quelle passerelle se trouve un appareil, pas qui parle à qui : un seul collecteur ne peut pas voir le trafic ordinaire d’appareil à appareil. Les flèches en tirets sont de vraies conversations que DENIS a décodées pour les protocoles industriels (OT), montrées sur les sites de 60 appareils au plus. Les arcs en pointillés regroupent les appareils d’un même type. La couleur est le niveau de risque ; les nœuds estompés n’ont pas été vus récemment ; un point rouge marque des alertes non acquittées. Faites glisser pour déplacer ; Ctrl ou ⌘ + molette (ou pincez) pour zoomer.

<!-- source-sha256: 8c006c7d64aa7aba823d8c7aa94312b2b7b938ed9bcf0789c9094b3836f5e328 -->
