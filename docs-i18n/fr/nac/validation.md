# Validation de l’application des mesures

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/validation.md) fait foi.*

Cette page dit ce qui a été testé pour chaque connecteur d’application des mesures, à quel niveau, et ce qui ne l’a pas été. Elle ne
revendique rien qui n’est pas testé. Elle a deux parties : les résultats du **banc de validation** (une liste de scénarios qui
s’exécute dans la suite de tests propre de DENIS contre un appareil simulé de chaque connecteur qu’il couvre), et la **liste de contrôle de laboratoire**
pour les essais auxquels seul du matériel réel peut répondre.

## Les quatre niveaux

| Niveau | Ce qui a été fait | Ce qu’il peut montrer |
|---|---|---|
| **Testé unitairement** | De petites pièces à part : vérifications de configuration, vérifications d’adresses, analyseurs, les gardes. | La pièce fait ce que dit son test. |
| **Testé en intégration avec simulation** | Le vrai connecteur, le vrai code de plan, d’application, de levée, d’expiration, de réconciliation et de registre, contre un appareil **simulé** (un serveur de substitution qui parle le protocole du fournisseur, écrit à partir de la documentation du fournisseur). La matrice ci-dessous est à ce niveau. | Le code propre de DENIS se comporte comme le dit le scénario quand l’appareil se comporte comme simulé. Cela ne dit **rien** sur la façon dont le vrai appareil ou son logiciel se comporte. |
| **Validé sur l’API en service** | Le connecteur contre un vrai service du fournisseur ou une appliance virtuelle, sans effet de production. | Ce que l’API du fournisseur répond réellement, pour la version testée. Seuls des résultats partiels à ce jour : les commutateurs Cisco Catalyst par SNMP, et Cisco FTD via FDM et via FMC, dans le bac à sable Cisco DevNet (voir les tableaux ci-dessous). Un appareil du bac à sable peut être physique ou virtuel ; chaque résultat dit lequel, et un appareil virtuel n’est jamais qualifié de matériel réel. |
| **Validé sur matériel réel** | Le laboratoire du propriétaire : un appareil réel, un client de test, une sonde qui voit si le trafic s’est réellement arrêté. Consigné par action (appareil, action, méthode, version) dans le registre de validation propre au projet et dans les tableaux *Validé* des pages de connecteurs. | Ce que l’appareil a réellement fait, pour la version testée. |

Une réussite à un niveau ne devient pas une réussite au suivant. Un résultat pour une action ne se transfère pas à une autre action
du même connecteur.

## Les scénarios

Chaque scénario s’exécute dans une base de données et avec un appareil simulé qui lui sont propres, par la même voie que la console :
le plan avec ses refus, l’application, la relecture, la levée, la tâche d’expiration et la tâche de réconciliation. Un scénario
ne désactive jamais un garde : l’interrupteur d’urgence et la limite horaire sont réglés comme la page des réglages les règle, et
rien d’autre n’est modifié à part l’appareil simulé.

| Scénario | Ce qu’il vérifie | Ligne de laboratoire |
|---|---|---|
| Interrupteur d’urgence | Avec l’interrupteur coupé, rien n’atteint l’appareil. Un plan fait avant que l’interrupteur soit coupé est refusé à l’application (l’interrupteur est regardé de nouveau). Une levée fonctionne quand même avec l’interrupteur coupé. | T14 |
| Limite horaire | Avec une limite d’un, la seconde action est refusée et l’appareil n’est pas touché. | T15 (le cas concurrent est uniquement en laboratoire) |
| Mauvais identifiant | Un identifiant que l’appareil n’accepte pas : aucune modification sur l’appareil, aucune fausse réussite, et les octets de l’identifiant n’apparaissent dans aucun résultat, ligne d’audit ni ligne de registre (vérifié sans l’imprimer). Ensuite l’identifiant correct fonctionne de nouveau. | T02 |
| Identifiant en lecture seule | Un identifiant qui peut lire et non écrire : jamais signalé comme appliqué, rien de retenu sur l’appareil. | T02 |
| Connexion perdue avant l’écriture | Aucune requête n’atteint l’appareil : non signalé comme appliqué, rien de retenu, et une fois la ligne revenue tout finit là où cela avait commencé et une nouvelle requête fonctionne. | T13 |
| Connexion perdue après n’importe quelle étape de l’application | Pour les appareils en HTTPS, la ligne est coupée après chaque connexion d’une application tour à tour (un relais entre DENIS et l’appareil simulé). Quel que soit le point de coupure : si l’appareil détient la modification, une ligne active du registre peut l’annuler ; « appliqué » n’est signalé que quand l’appareil la détient ; une fois la ligne revenue, la relecture et la levée ramènent l’appareil à son point de départ. | T13 |
| Réponse perdue après une écriture réussie | L’appareil applique l’écriture et la réponse n’arrive jamais : DENIS dit non confirmée ou appliquée (jamais échec), l’appareil détient la modification, une ligne active peut l’annuler, DENIS n’envoie pas de seconde écriture, la relecture de réconciliation ne ferme pas la ligne comme échouée, et la levée restaure. | T11 |
| Discordance à la relecture | L’appareil répond une réussite et n’a pas appliqué la modification : jamais signalé comme appliqué. | T05 |
| Levée après un redémarrage de DENIS | La base de données est rouverte, rien n’est conservé en mémoire ; la ligne active est là et la levée restaure l’appareil. | T25 |
| Temps écoulé pendant que DENIS était arrêté | Après un redémarrage au-delà de l’heure de fin, le premier passage d’expiration lève l’action en retard. | T26 |
| Valeur modifiée entre-temps | Quelqu’un d’autre modifie l’appareil après que DENIS a agi (retire l’entrée, ou définit un autre VLAN). La levée n’écrase pas ce que l’autre personne a fait et ne laisse pas l’action active. | T19 |
| Requête en double | Le même plan appliqué deux fois est une seule modification (la seconde réponse est une répétition de la première). Une nouvelle requête pour une cible qui a une action active est refusée. | T09 |
| Cible protégée | Une cible figurant dans la liste des protégés propre au connecteur est refusée au plan et l’appareil n’est pas touché. | T16 |
| Cible à ne pas toucher | Une cible de la liste « Ne pas toucher » est refusée au plan. | T16 |
| Cible d’infrastructure | Une cible que l’inventaire connaît comme la passerelle, ou une liaison montante de commutateur, est refusée au plan. | T16 |

Le banc se vérifie lui-même : ses propres tests cassent une chose à la fois dans un appareil simulé (un identifiant qui apparaît
dans un journal, une cible que rien ne protège, un appareil qui ne finit pas là où il a commencé, un autre qui ne montre pas la modification)
et exigent que le scénario correspondant devienne rouge.

## Résultats du banc

Exécutez-le avec `cargo test --lib validation` (environ une demi-minute). Chaque colonne est un connecteur et **son action principale
dans la simulation** :

* Cisco : déplacer un port d’accès vers le VLAN de quarantaine (`vmVlan`), un Catalyst 2960-X simulé répond.
* SNMP générique : déplacer un port d’accès vers le VLAN de quarantaine (`dot1qPvid`) sur un commutateur simulé qui répond à tout
  l’ensemble standard, avec les listes de ports de VLAN relues.
* Palo Alto : bloquer un appareil par le groupe d’adresses **statique** (modification candidate, commit partiel).
* FortiGate : bloquer un appareil par le groupe d’adresses.
* MikroTik : bloquer un appareil par la liste d’adresses.
* UniFi : bloquer un client filaire par son adresse matérielle (`block_sta`).

<!-- matrix:start -->
| Scénario | Cisco | SNMP générique | Palo Alto | FortiGate | MikroTik | UniFi |
|---|---|---|---|---|---|---|
| L’interrupteur d’urgence bloque les écritures (regardé de nouveau à l’application) ; une levée fonctionne quand même | réussi | réussi | réussi | réussi | réussi | réussi |
| La limite horaire tient | réussi | réussi | réussi | réussi | réussi | réussi |
| Mauvais identifiant : rien d’écrit, identifiant dans aucun journal | réussi | réussi | réussi | réussi | réussi | réussi |
| Identifiant en lecture seule : rien d’écrit, aucune fausse réussite | réussi | réussi | réussi | réussi | réussi | réussi |
| Connexion perdue avant l’écriture | réussi | réussi | réussi | réussi | réussi | réussi |
| Connexion perdue après n’importe quelle étape de l’application (chaque point de coupure) | non couvert | non couvert | réussi | réussi | réussi | réussi |
| Réponse perdue après une écriture réussie : état inconnu, réconciliation, pas de seconde écriture | réussi | réussi | réussi | réussi | réussi | réussi |
| Discordance à la relecture : réussite annoncée, rien d’appliqué | réussi | réussi | réussi | réussi | réussi | réussi |
| Levée après un redémarrage de DENIS | réussi | réussi | réussi | réussi | réussi | réussi |
| Temps écoulé pendant que DENIS était arrêté : levée quand il redémarre | réussi | réussi | réussi | réussi | réussi | réussi |
| Valeur modifiée entre-temps par quelqu’un d’autre : aucun écrasement | réussi | réussi | réussi | réussi | réussi | réussi |
| Requête en double : une seule modification | réussi | réussi | réussi | réussi | réussi | réussi |
| Cible protégée refusée | non couvert | non couvert | réussi | réussi | réussi | réussi |
| Cible à ne pas toucher refusée | réussi | réussi | réussi | réussi | réussi | réussi |
| Cible d’infrastructure refusée | réussi | réussi | réussi | réussi | réussi | réussi |
<!-- matrix:end -->

« Non couvert » signifie que la simulation ne peut pas produire la situation. Rien n’est sauté en silence : chaque connecteur déclare
ses scénarios non couverts dans son test, et le test échoue quand la liste déclarée et le résultat réel diffèrent. Les
motifs :

<!-- reasons:start -->
- Cisco / Connexion perdue après n’importe quelle étape de l’application (chaque point de coupure) : le substitut n’est pas atteint par une ligne qu’on puisse couper (aucune connexion TCP à couper)
- Cisco / Cible protégée refusée : le substitut n’a pas de cible protégée
- SNMP générique / Connexion perdue après n’importe quelle étape de l’application (chaque point de coupure) : le substitut n’est pas atteint par une ligne qu’on puisse couper (aucune connexion TCP à couper)
- SNMP générique / Cible protégée refusée : le substitut n’a pas de cible protégée
<!-- reasons:end -->

Comment lire le tableau, et ce qu’il ne montre pas :

* Une réussite est uniquement au niveau de l’intégration avec simulation (voir le tableau des niveaux). Les appareils simulés ont été écrits à partir de la
  documentation des fournisseurs et, quand il y en a, de réponses enregistrées sur des appareils réels ; ils peuvent se tromper au sujet du
  vrai appareil.
* SNMP fonctionne sur UDP. Une mauvaise communauté, une requête perdue et une réponse perdue ressemblent toutes au silence, sur les deux colonnes SNMP
  un mauvais identifiant finit donc **non confirmé** (jamais appliqué, l’appareil intact, la levée le clôt) au lieu
  de refusé, et « connexion perdue » est une requête perdue. Le transport lui-même peut envoyer un SET identique et absolu jusqu’à
  trois fois quand aucune réponse ne vient ; le scénario autorise exactement cela et rien de plus.
* Un commutateur n’a pas de liste d’adresses protégées qui lui soit propre ; un appareil derrière un port est protégé par la liste « Ne pas toucher »
  et par les règles d’infrastructure, qui ont leurs propres lignes.
* Une application qui s’arrête à mi-chemin peut laisser un objet inutilisé créé par DENIS (par exemple un objet d’adresse FortiGate qui
  n’est dans aucun groupe). Il n’applique rien ; le passage de réconciliation le liste comme orphelin et une personne le retire depuis la
  page Santé. Le banc retire ces objets comme le fait cette page puis compare l’appareil à son
  point de départ. MikroTik conserve par conception deux règles drop `DENIS managed` après une levée, elles ne font donc pas partie de la
  comparaison.
* Le banc ne teste pas les actions concurrentes (deux onglets du navigateur à la même seconde), un redémarrage d’appareil, un maintien de 24 heures
  ni des cycles répétés. Ce sont des lignes de laboratoire (T15 concurrent, T18, T22, T23, T24).

### Connecteurs qui ne sont pas dans la matrice

Ceux-ci ont leurs propres tests avec appareil simulé, exécutés par le même code de plan, d’application et de levée, mais n’exécutent pas
encore la liste de scénarios commune. C’est une lacune, pas une réussite.

- Meraki <!-- not-in-matrix:Meraki -->
- AWS <!-- not-in-matrix:Aws -->
- OPNsense <!-- not-in-matrix:Opnsense -->
- Hyper-V <!-- not-in-matrix:Hyperv -->
- SonicWall <!-- not-in-matrix:Sonicwall -->
- NSX <!-- not-in-matrix:Nsx -->
- WatchGuard <!-- not-in-matrix:Watchguard -->
- Check Point <!-- not-in-matrix:Checkpoint -->
- RADIUS Disconnect <!-- not-in-matrix:RadiusCoa -->
- Juniper SRX <!-- not-in-matrix:Juniper -->
- Azure <!-- not-in-matrix:Azure -->
- Proxmox <!-- not-in-matrix:Proxmox -->
- Cisco ASA <!-- not-in-matrix:Asa -->
- Cisco FTD via FDM <!-- not-in-matrix:FtdFdm -->
- Cisco FTD via FMC <!-- not-in-matrix:FtdFmc -->
- TP-Link Omada <!-- not-in-matrix:Omada -->
- Contrôleur sans fil Cisco Catalyst 9800 <!-- not-in-matrix:Ciscowlc -->

## Ce qui est testé à quel niveau, par connecteur

La dernière colonne répète ce que consignent le registre de validation du projet et la page du connecteur ; cette page
n’ajoute aucun résultat matériel de son cru. Tout ce qui n’y est pas nommé n’est pas validé sur du matériel réel.

| Connecteur | Testé unitairement | Intégration avec simulation (cette matrice) | API en service | Matériel réel |
|---|---|---|---|---|
| Cisco Catalyst (SNMP) | oui (évaluation des ports, règles de trunk et de voisin) | oui, VLAN de quarantaine | **Vérifié dans le bac à sable Cisco DevNet, le 29 octobre 2026, DENIS 4.3.0 :** Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) et Catalyst C9200CX-12P-2X2G (IOS XE 26.02.1, un commutateur compact physique, SNMPv3). Sur chacun : lecture des ports, des tables MAC et VLAN, le test d’écriture, coupure et remise en service d’un port, et déplacement d’un port vers un VLAN de quarantaine et retour, chacun confirmé par une relecture du commutateur. Voir ci-dessous. | Catalyst 2960-X (WS-C2960X-48TS-L, IOS 15.2(7)E4), SNMPv2c et v3 : désactivation de port, VLAN de quarantaine, levée, refus sur la liaison montante. Les lignes de panne et de sécurité ci-dessous ne sont pas consignées. |
| Contrôle SNMP générique (`dot1qPvid`) | oui | oui, un commutateur simulé qui répond à tout l’ensemble standard | aucun consigné | **Aucun.** Aucun modèle de commutateur n’est validé ; un D-Link DGS-1100-08V2 a donné un résultat partiel (la coupure de port fonctionne ; pas de table de transfert ni d’objets VLAN par SNMP). |
| Palo Alto | oui | oui, le blocage par groupe d’adresses **statique** (et les autres voies par groupe statique dans les tests propres du connecteur) | aucun consigné | PA-220, PAN-OS 10.1.14-h9 : blocage par le groupe d’adresses dynamique, blocage d’un flux, fin des sessions, quarantaine par le groupe dynamique. **Le blocage par groupe statique n’est pas testé sur du matériel.** Le délai natif a été testé sur le PA-220 (F6/F7) comme filet de sécurité uniquement. |
| FortiGate | oui | oui, blocage par groupe d’adresses | aucun consigné | FortiGate 40F, FortiOS 7.2.3 : blocage d’un appareil, blocage d’un flux, fin des sessions, quarantaine. Non testés : IPv6, HA, mode VDOM, T02, T04, T11 à T15, T21 à T23. |
| MikroTik | oui | oui, blocage par liste d’adresses | aucun consigné | E50UG, RouterOS 7.21.4 : blocage d’un appareil, blocage d’un flux, quarantaine par adresse, fin des sessions (avec des prérequis) ; blocage par MAC et déconnexion d’un client Wi-Fi par CAPsMAN (hAP ax lite, 6 et 9 novembre 2026, plus bas) ; le blocage d’un client derrière un point d’accès MikroTik a fonctionné en environ trois secondes (6 novembre 2026). Non testé : la désactivation d’un port. |
| UniFi | oui | oui, **blocage de client par MAC** (`block_sta`) | aucun consigné | Cloud Gateway Ultra (UniFi OS 5.1.33, Network 10.6.106) : les deux actions de politique de pare-feu ; et, avec un point d’accès nanoHD, le 29 octobre 2026, **pour les clients sans fil uniquement** : le blocage par MAC (pas de reconnexion, levée à la main et expiration automatique après 5 minutes) et la déconnexion Wi-Fi. **Le blocage par MAC d’un client filaire n’est pas validé** (sur le banc le trafic est revenu avant la fin du temps) ; les actions sur les ports ne sont pas testées. |
| AWS | oui | pas dans la matrice (tests propres avec un faux EC2, exécutés par le code de plan, d’application, de levée et d’expiration) | **Vérifié dans un compte AWS de laboratoire (eu-central-1), le 3 novembre 2026 :** le blocage d’hôte par le groupe de sécurité d’isolement et la quarantaine, trouvés par adresse IP privée, les quatre étiquettes `denis-`, la levée à l’expiration, le refus pour une adresse qu’aucune instance n’a, les refus pour les identifiants d’instance et les réseaux protégés. Non testés : IPv6, plusieurs interfaces sur une instance, la limitation de débit. | Catégorie : cloud (compte de laboratoire). Aucun matériel n’est impliqué. |
| Cisco FTD via FDM | oui | pas dans la matrice (ses propres tests avec appareil simulé) | **Blocage d’un appareil par le groupe réseau vérifié dans le bac à sable.** FTD virtuel 7.0.1-84 dans le bac à sable Cisco DevNet, le 29 octobre 2026, DENIS 4.3.1 : *Tester la connexion*, plan, application (`enforced`, relu, déploiement d’environ 66 s), levée (`restored`, environ 63 s), nettoyage ; authentification et jetons, listes, création d’objet et de groupe. Non exécutés : quarantaine, règles de flux, HA, autres versions de FTD. Voir [ftd_fdm.md](ftd_fdm.md). | **Aucun.** (Pas un FTD physique ; DENIS montre cette méthode comme « Vérifié dans le bac à sable », sans la mention Expérimental et sans les interrupteurs de laboratoire, et les autres actions FDM restent Expérimentales.) |
| Cisco FTD via FMC | oui | pas dans la matrice (ses propres tests avec appareil simulé) | **Blocage d’un appareil par l’objet dynamique vérifié dans le bac à sable.** FMC virtuel 7.7.12 dans le bac à sable Cisco DevNet, le 29 octobre 2026 : *Tester la connexion*, plan, application (`enforced`) et levée (`restored`), confirmés par la relecture de DENIS et par une nouvelle connexion au FMC (la correspondance présente après l’application, absente après la levée) ; l’objet de test a été supprimé. Non exécutés : blocage par un groupe réseau, quarantaine, règles de flux, déploiement. Voir [ftd_fmc.md](ftd_fmc.md). | **Aucun.** (Pas un FMC physique ; DENIS montre cette méthode comme « Vérifié dans le bac à sable », et les autres actions FMC restent Expérimentales.) |
| Contrôleur sans fil Cisco Catalyst 9800 | oui (l’authentification, les clients et points d’accès lus par RESTCONF, les refus, la déconnexion et sa note sur la table des clients) | pas dans la matrice (ses propres tests avec faux contrôleur) | aucun consigné | **Aucun.** Aucun vrai Catalyst 9800 n’a été utilisé. Les modèles YANG, les feuilles et le RPC de déconnexion sont documentés dans les fichiers YANG publics de Cisco ; la forme de l’URL et la réponse de l’appel RPC, le privilège nécessaire pour un utilisateur en lecture seule, `ip http authentication local`, le sélecteur `fields` et la signification de `neigh-mac` sont des meilleure estimation (voir [ciscowlc.md](ciscowlc.md)). Une image 9800-CL vérifie les modèles et l’authentification ; les clients et les voisins exigent un vrai point d’accès. |
| TP-Link Omada | oui (l’authentification, le site, le blocage et la levée, les refus, la lecture des clients) | pas dans la matrice (ses propres tests avec faux contrôleur) | **Vérifié sur un vrai contrôleur, le 5 novembre 2026 :** Omada Controller 5.15.24.19 avec un ER605 v2.30 et un EAP110(EU) v4.0. La page d’identité, l’authentification, le site, les appareils, les clients (la liste v1 ; ce contrôleur répond à la liste v2 par 404) et l’indicateur `blocked` propre à un client ; l’appel de blocage du contrôleur lui-même a déconnecté un client Wi-Fi en environ deux secondes et le client a pu se reconnecter juste après la levée. | **N’est plus Expérimental (4.4.2, décision du propriétaire).** Pas encore essayé : un blocage par DENIS sur un client filaire et l’effet mesuré sur son trafic. |

### Points d’accès MikroTik : un connecteur ou plusieurs

CAPsMAN est la façon de couvrir de nombreux points d’accès MikroTik avec un seul connecteur (le connecteur du gestionnaire lit et agit sur les clients des CAP) ; un point d’accès autonome a besoin d’un connecteur à lui tant que le flux en masse n’existe pas. Le nouveau CAPsMAN a été mis en place sur un vrai E50UG (RouterOS 7.21.4, avec seulement le paquet `routeros` : le menu en fait partie) avec un hAP ax lite comme point d’accès le 6 novembre 2026, et un téléphone s’est connecté par lui ; DENIS 4.4.3 lit un tel gestionnaire comme ayant la nouvelle pile Wi-Fi. Un blocage du téléphone par MAC via ce connecteur l’a déconnecté du Wi-Fi, une association pendant le blocage a été refusée, le téléphone a pu se reconnecter après la fin du blocage (5 minutes), et la déconnexion seule l’a fait tomber en environ 3 secondes (il s’est reconnecté aussitôt, comme prévu) : **vérifié** le 9 novembre 2026 (blocage par MAC, levée et déconnexion, avec un point d’accès sous un gestionnaire CAPsMAN). Non essayé : de nombreux points d’accès sous un même gestionnaire. L’ancien paquet `wireless` et l’ancien CAPsMAN ne sont pas pris en charge. Un routeur qui n’a aucun menu Wi-Fi répond qu’il n’a pas de paquet Wi-Fi : Réagir montre les méthodes Wi-Fi comme non disponibles pour lui. Voir [mikrotik.md](mikrotik.md).

## Commutateurs Cisco Catalyst dans le bac à sable Cisco DevNet (29 octobre 2026)

Exécuté avec la version publiée de DENIS 4.3.0 contre un commutateur réservé dans le bac à sable Cisco DevNet, avec un port de test libre, un VLAN de quarantaine et une entrée MAC statique sur le port pour que DENIS ait un appareil à placer. Tout ce qui a été créé sur les commutateurs a ensuite été retiré et rien n’a été enregistré dans la configuration de démarrage. Ce sont des résultats du bac à sable : ce ne sont pas des résultats du laboratoire du propriétaire, et aucun client n’était branché sur le port de test.

| Commutateur | Lecture | Test d’écriture | Désactivation du port, puis levée | VLAN de quarantaine, puis levée |
|---|---|---|---|---|
| Catalyst C9300-24UX, IOS XE 17.15.1, SNMPv2c | ports, table MAC, tables par VLAN, table des trunks | réussi (écriture à la même valeur de l’état du port et du VLAN d’accès) | réussi, confirmé par une relecture du commutateur | réussi, confirmé par une relecture du commutateur |
| Catalyst C9200CX-12P-2X2G, IOS XE 26.02.1, SNMPv3 (authPriv, SHA-1 et AES-128, utilisateurs de lecture et d’écriture séparés) | ports, table MAC, tables par VLAN, emplacement placé après deux lectures planifiées | réussi avec l’utilisateur d’écriture | réussi, confirmé par une relecture du commutateur | réussi, confirmé par une relecture du commutateur |
| Pile Catalyst 9200L, deux C9200L-24P-4G, IOS XE 26.02.1, SNMPv3 (authPriv, SHA-1 et AES-128, utilisateurs de lecture et d’écriture séparés), 5 novembre 2026, DENIS 4.4.0 | les ports des deux membres par une seule adresse (Gi1/0/x et Gi2/0/x), les ports de pile, la table MAC, la liste des VLAN, PoE | réussi avec l’utilisateur d’écriture | réussi sur un port du second membre, confirmé par une relecture du commutateur | réussi sur le même port, confirmé par une relecture du commutateur |

Ce que les exécutions dans le bac à sable ont aussi montré :

* **Une pile** répond pour tous ses membres à une seule adresse. DENIS refuse les ports de pile (ce ne sont pas des ports physiques), le port de gestion et la liaison montante dont le chemin peut porter la connexion propre de DENIS ; un port d’accès ordinaire du second membre est coupé et déplacé vers le VLAN de quarantaine comme un du premier. Non essayé : un client sur le port, le retrait ou le rechargement d’un membre, LLDP.

* Les gardes ont fonctionné comme prévu : le test d’écriture est refusé tant que l’application des mesures est désactivée, les options de port restent masquées tant que le compte n’a pas l’autorisation, et un plan exige le nom du port saisi et le mot de passe.
* Sur le C9200CX, l’interrogation SNMPv2c avec une communauté n’a reçu aucune réponse (le commutateur fonctionne dans un mode sécurisé et la gestion est dans une VRF séparée ; la cause n’a pas été isolée davantage). SNMPv3 a fonctionné à travers cette VRF. Pour les IOS XE plus récents, utilisez SNMPv3.
* La famille de commutateurs s’affiche comme « IOS » pour IOS XE : cosmétique.
* **Non testés :** un vrai client sur le port et l’effet sur son trafic, le retrait ou le redémarrage d’un membre d’une pile, les refus d’agrégation de liens et de trunk sur des ports réels, LLDP, SHA-256 et AES-256 pour SNMPv3.
* **Cisco IOL dans le bac à sable Cisco Modeling Labs de Cisco DevNet (commutateurs virtuels) : rien n’est revendiqué.** Le commutateur virtuel IOL L2 ne renvoie aucune table de transfert par SNMP, DENIS n’a donc lu que ses ports et refusé chaque action sur un port, comme prévu (il ne devine pas). Les utilisateurs SNMPv3 n’étaient pas acceptés par cette image, aucun test SNMPv3 n’y était donc possible.

## Liste de contrôle de laboratoire pour le propriétaire

Pour chaque connecteur, sur du matériel réel, avec les notes d’essais matériels du projet (un client sonde, un journal de ce que l’appareil
a répondu) et un moyen d’injecter des pannes (un lien coupé, une réponse perdue). Exécutez d’abord l’auto-test guidé
(`denis nac selftest`, avec DENIS en marche sur la même base : depuis la 4.11.0, sa vérification d’expiration échoue
quand le serveur n’a pas mis fin au blocage à temps) ; les lignes ci-dessous sont
celles auxquelles la matrice ne peut pas répondre. Consignez chaque résultat par appareil, action, méthode et version dans le registre de validation, et non dans cette matrice.

1. **T02 échec d’identifiant.** Mettez un mauvais secret, Tester, puis Bloquer. Attendu : refusé, rien d’écrit, secret dans aucun
   journal. (La matrice montre le comportement de DENIS contre un appareil simulé qui refuse l’identifiant.)
2. **T11 et T12 réponse perdue, T13 connexion coupée.** Retardez la réponse d’écriture au-delà du délai de DENIS ; séparément, coupez
   le trafic vers l’appareil pendant une écriture. Attendu : *non confirmée* (jamais « refusée, rien n’a changé »), la sonde montre
   l’état réel, la relecture ferme la ligne, la levée fonctionne.
3. **T14 interrupteur d’urgence, T15 limite horaire.** Y compris le cas concurrent (deux onglets, même seconde) que la matrice ne
   couvre pas.
4. **T25 levée après redémarrage.** Bloquez, arrêtez DENIS, redémarrez-le, levez. Attendu : l’appareil revient à son point de départ.
5. **T26 expiration pendant que DENIS est arrêté.** Bloquez pendant cinq minutes, arrêtez DENIS avant la fin, redémarrez-le après. Attendu : l’action
   est levée au démarrage. Sur le **Palo Alto** avec le délai natif activé : le tag doit disparaître environ
   15 minutes après la fin du blocage même si DENIS ne revient jamais ; puis prolongez un blocage avec le délai activé et vérifiez
   que le tag vit jusqu’à la nouvelle fin. (Le délai natif reste désactivé par défaut tant que cet essai n’a pas été fait.)
6. **T19 modification concurrente.** Modifiez l’appareil à la main pendant que DENIS agit et après qu’il a agi ; DENIS ne doit pas annuler votre modification.
7. **Application interrompue.** Coupez la ligne vers l’appareil entre deux écritures d’une action (FortiGate : après l’objet
   d’adresse, avant le membre du groupe ; Palo Alto : après la modification candidate, avant le commit). Attendu : la page
   Santé liste l’objet inutilisé comme orphelin, son retrait fonctionne, et l’appareil ne détient pas de blocage.
8. **SNMP uniquement.** Avec une capture de paquets sur le commutateur, une réponse perdue : le même SET du même VLAN arrive jusqu’à trois
   fois et aucune autre valeur n’est écrite. Puis une mauvaise communauté d’écriture : rien ne change sur le commutateur.
9. **T18 redémarrage, T22 répétition (20 cycles), T23 endurance (24 heures), T24 deux instances.** Redémarrage de l’appareil et de DENIS pendant une action, vingt cycles d’application et de levée d’affilée, une endurance de 24 heures, et deux instances DENIS contre un appareil ; chacun doit se terminer avec l’appareil relu dans l’état attendu.

Quand une ligne de laboratoire réussit, la matrice ne change pas : le résultat matériel va dans le registre de validation pour cet appareil, cette action
et cette version. Quand une ligne de laboratoire échoue, ajoutez d’abord la situation à l’appareil simulé (pour qu’elle reste trouvée), puis corrigez le
connecteur.

<!-- source-sha256: 843942e2189cc8575a4cbe0494d1eb1797a07407e08e234eb72ff90ea7987c03 -->
