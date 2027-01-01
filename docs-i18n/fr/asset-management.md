# Gestion des actifs

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/asset-management.md) fait foi.*

DENIS conserve deux sortes d’informations sur un appareil, volontairement séparées :

* **Découvertes** : ce que le réseau montre (MAC, adresses IP, noms d’hôte, ports, empreintes). Elles se mettent à jour toutes seules.
* **Saisies** : ce que vous savez (nom, responsable, numéro de série…). DENIS **ne les écrase jamais**, quel que soit le nombre de fois que
  l’appareil est réanalysé.

Là où elles divergent, *votre valeur l’emporte* : un type d’appareil ou un système d’exploitation corrigé est utilisé dans la liste, le score de risque,
les exports et les rapports (la supposition d’origine reste visible comme « La découverte a supposé… »).

## Ouvrir un appareil

Une seule règle : **un clic sur un appareil ouvre la grande fenêtre de l’appareil**, où que l’appareil soit affiché (les listes Appareils et Appareils OT,
les Principales expositions sur le Tableau de bord, un lien dans une alerte, un incident, un constat ou la carte). La fenêtre montre tout
sur l’appareil en cinq sections à gauche (Vue d'ensemble, Alertes et incidents, Réseau, Trafic, Historique), avec le
nom de l’appareil, les pastilles et la barre d’actions au-dessus. **Éléments** (pourquoi DENIS pense que l’appareil est ce qu’il est, les ports ouverts,
l’empreinte) et **Sources** (quels collecteurs l’ont vu, les enregistrements d’annuaire, de gestion des appareils et de scanner) sont deux cartes à
la fin de Vue d'ensemble, chacune avec un résumé d’une ligne ; elles sont ouvertes, et vous pouvez en fermer une en appuyant sur son titre. Les
adresses `#device/<id>/evidence` et `#device/<id>/sources` ouvrent Vue d'ensemble et amènent cette carte à l’écran. Échap, le **×**
ou le bouton Précédent du navigateur la
ferment.

* **Comment les cartes sont disposées.** Sur Vue d'ensemble, Alertes et incidents et Réseau, les cartes sont sur deux colonnes (une seule
  quand la fenêtre est plus étroite qu’environ 870 pixels). Une carte va dans la colonne la plus courte jusqu’ici ; une carte courte
  ne laisse donc jamais un vide blanc à côté d’une grande. L’ordre des cartes est le même sur chaque appareil : d’abord s’il y a
  un problème (Priorité, puis Informations sur l'appareil, les raisons, les Constats), puis le détail, puis les réglages de l’appareil. Les
  cartes sont placées quand une section est affichée, encore une fois quand elle a fini de lire, et quand la fenêtre est redimensionnée ; elles ne
  bougent pas quand une section est actualisée, quand vous ouvrez ou fermez une carte, ou pendant que vous travaillez dans l’une d’elles. La carte **Alertes** est
  une carte pleine largeur, car chaque alerte est une phrase. **Trafic** est une colonne de cartes pleine largeur.
* **Trafic et Réseau : l’actualisation automatique est désactivée.** Ces deux sections sont lues quand vous les ouvrez, et de nouveau quand vous appuyez sur
  **Actualiser** (la ligne à côté dit quand elle a été lue, « Lu à … »). Sur Réseau, **Actualiser** relit chaque carte de la
  section, y compris *Communique sur ce réseau avec*. Appuyez sur **Actualisation automatique : Désactivé** pour ouvrir le même menu que sur la page Trafic
  (Désactivé, 5 s, 10 s, 30 s, 1 min, 5 min) ; la section est lue aussitôt, puis de nouveau un intervalle après la fin de chaque
  lecture. Choisissez un autre intervalle pour le changer, ou **Désactivé** pour arrêter. Tant qu’elle est désactivée, rien dans la section n’est lu en
  arrière-plan ; une lecture encore en cours est attendue (les lectures ne se chevauchent jamais ; une lecture sans réponse après 45 secondes est abandonnée et la
  carte dit *Serveur injoignable*), et rien n’est lu pendant que l’onglet du navigateur est
  masqué, qu’une autre section est affichée ou après la fermeture de la fenêtre. Le choix appartient à la fenêtre ouverte, un seul choix
  pour les deux sections (une seule minuterie, celle qui lit la section que vous voyez) : il est de nouveau désactivé pour chaque appareil
  (aussi après **Précédent** ou **Suivant**) et quand la fenêtre est fermée. Tant qu’il est activé, une carte sous le pointeur ou avec
  du texte sélectionné est laissée telle quelle jusqu’à ce que vous vous éloigniez. Le tableau des **Connexions récentes** conserve son tri, sa pastille et
  « Afficher plus » quand la section est relue. L’en-tête, les pastilles et le bandeau au-dessus des sections (ce qui est en vigueur sur
  l’appareil) sont toujours mis à jour toutes les 10 secondes, quelle que soit la section affichée.
* **L’icône au début d’une ligne** (Appareils, Appareils OT, et chaque ligne des Principales expositions) active et désactive la **barre latérale
  rapide** : un résumé étroit à côté de la liste (priorité, alertes les plus récentes, constats ouverts, où l’appareil est branché,
  faits essentiels et barre d’actions). L’icône apparaît enfoncée tant que sa barre latérale est ouverte ; appuyez de nouveau dessus, ou appuyez sur Échap,
  pour la fermer. L’icône d’une autre ligne déplace la barre latérale vers cet appareil. Un clic sur une ligne (pas sur l’icône) ouvre la grande
  fenêtre à la place, et la barre latérale se ferme. La barre latérale se ferme aussi quand vous quittez la page ou quand la ligne sort de la liste
  (un filtre). Elle n’a pas d’adresse.
* **Maj** avec un clic sur une ligne (ou Maj+Entrée sur son nom) fait la même chose que l’icône.
* **Sur un téléphone** (640 pixels de large ou moins), l’icône n’est pas affichée et il n’y a pas de barre latérale rapide : un toucher ouvre la grande
  fenêtre en plein écran.
* **L’adresse.** Une fenêtre ouverte a une adresse, `#device/<id>` ou `#device/<id>/<section>`, où la section est
  `overview`, `activity` (Alertes et incidents), `network`, `traffic`, `evidence`, `history` ou `sources`. Sans
  section, ou avec un nom que DENIS ne connaît pas, elle s’ouvre sur Vue d'ensemble. Ouvrir une adresse, ou recharger la page dessus,
  ouvre la fenêtre. La fermer ramène à la page d’où vous veniez.
* **Précédent et suivant.** Quand la fenêtre a été ouverte depuis une liste, **Précédent** et **Suivant** (touches **K** et **J**) montrent
  l’appareil avant et après celui-ci dans cette liste, telle qu’elle était triée et filtrée quand vous avez ouvert la fenêtre, avec sa position
  (« 3 sur 40 »). Ils ne bouclent pas aux extrémités. Une fenêtre ouverte depuis un lien dans une alerte, ou depuis une adresse collée, n’a pas de
  liste ni de tels boutons.
* **Les actions rarement utilisées sont sous Plus.** La barre d’actions affiche **Modifier l'appareil**, **Marquer comme connu** (quand l’appareil doit
  être examiné), **Réagir…** et **Exceptions et référence**. Sous **Plus** : *C'est le même appareil que…*, les marques et
  séparations d’une adresse matérielle utilisée par plusieurs appareils, *Séparer* (annuler une fusion) et **Supprimer**. Ceux que vous voyez dépendent de
  votre rôle ; une personne qui ne peut rien modifier n’en voit aucun. Dans la barre latérale rapide, **Exceptions et référence** est aussi sous
  **Plus**.
* La première fois que la grande fenêtre s’ouvre dans un navigateur, une ligne sous son en-tête explique l’icône ; **Compris** la fait disparaître pour
  de bon dans ce navigateur.

**Ce qu’était une connexion.** Dans la section **Trafic**, la liste *Connexions récentes* (avant la 4.8.0 *Destinations récentes*) et, dans
**Réseau**, *Communique sur ce réseau avec* nomment le protocole de chaque connexion à l’un de trois niveaux qui ne sont jamais mélangés :
**confirmé par le contenu** (DENIS l’a reconnu dans les premiers paquets, sur n’importe quel port), **déduit du port** (le numéro de port appartient généralement
à un protocole ; un indice, jamais un protocole) et **non déterminé**. Les alertes qui nomment un protocole connu par le seul port
portent l’étiquette *(estimation d’après le port)*. Les niveaux, les raisons et les limites figurent dans [Ce qu’était une connexion](connection-protocols.md).

## Un appareil, plusieurs interfaces

Un portable en Wi-Fi et dans sa station d’accueil, ou un serveur à deux cartes réseau, a plusieurs adresses
matérielles. **C'est le même appareil que…** (sous **Plus**), une suggestion confirmée par un administrateur, ou le
propre rapport de l’appareil les relie en un seul appareil : une ligne dans la liste, un risque, un ensemble de
constats. **Dissocier** (ou *Séparer* dans la fenêtre de l’appareil) refait d’une adresse matérielle un appareil à
part entière.

**Ce que rend une dissociation** (à partir de la 4.11.0). Les constats que l’interface avait au moment de la liaison
lui reviennent, avec le travail fait dessus : responsable, notes, échéance, état et ticket, y compris ce qui a été
fait depuis. Quand les deux avaient le même constat, les deux tâches ont été réunies lors de la liaison ; la
dissociation les sépare : l’appareil garde la sienne, et l’interface retrouve la sienne telle qu’elle était lors de la
liaison, avec son ticket. Un constat apparu sur l’appareil après la liaison reste à l’appareil, de même que le travail
dessus ; s’il appartient à l’interface, DENIS l’y retrouve de lui-même. Les alertes ne se déplacent jamais. Pour une
liaison faite avant la 4.11.0, DENIS n’a pas enregistré d’où venaient les constats, ses constats et leur travail
restent donc à l’appareil, comme avant. *Fusionner* deux enregistrements d’un appareil qui a changé d’adresse
matérielle est autre chose et ne peut pas être annulé.

**« Il s’agit peut-être de deux appareils »** (à partir de la 4.11.0). Quand un appareil à plusieurs interfaces est
resté silencieux au moins 30 jours et qu’ensuite une seule de ses interfaces réapparaît, avec une adresse IPv4 qu’elle
n’a reçue qu’à ce moment-là, sa fenêtre affiche un avertissement, avec **Séparer** pour un administrateur : un autre
appareil a peut-être repris l’adresse ou la carte réseau (un portable qui a reçu l’adresse d’un serveur éteint).
*Réseau → Configuration du réseau*, étape *Le même appareil ?*, liste les mêmes appareils. DENIS ne fait qu’avertir ;
il ne sépare jamais de lui-même. L’avertissement prend fin quand une autre interface de l’appareil est revue, quand
l’interface active n’est pas vue pendant un jour, quand vous la séparez, ou quand vous reliez de nouveau les
interfaces.

**Ce que DENIS laisse de côté à cause de ce que montre l’appareil** (à partir de la 4.11.0). Un appareil qui ressemble
à un équipement industriel (par son protocole, son fabricant ou son type) n’est jamais pingé, balayé sur ses ports ni
sondé. Pour un appareil qui ressemble à un routeur, DENIS ne signale pas que son adresse matérielle apparaît dans
plusieurs réseaux ; il est analysé comme tout autre appareil. Un appareil peut se faire passer pour l’un ou l’autre,
la fenêtre dit donc quand l’un des deux s’applique, et pourquoi. Pour un routeur, l’avis n’est pas affiché quand DENIS
a lui-même établi qu’il est la passerelle ou qu’une personne a défini son type. L’avis ne change rien à ce qui est
analysé.

## Modifier un appareil

Ouvrez un appareil (cliquez sur sa ligne) → **Modifier l'appareil** (nécessite le rôle *éditeur*).

| Champ | Rôle |
|---|---|
| Nom | affiché partout à la place du nom d’hôte découvert |
| Icône | plus de 120 icônes en dix groupes (ordinateurs, réseau, bureau, vidéo et audio, maison connectée, électroménager et robots, énergie, industriel…). Le bouton **Modifier…** se trouve juste à côté de l’icône et ouvre une fenêtre où vous pouvez chercher (« robot » trouve l’aspirateur, la tondeuse et le robot industriel) ; *Automatique* choisit l’icône qui convient au type d’appareil. Choisir une icône définit aussi le type d’appareil correspondant |
| Type d'appareil | une liste de plus de 120 types, triée par nom. La première entrée, **Automatique (détecté : …)**, continue de suivre ce que la découverte trouve ; choisissez-en un autre pour corriger une mauvaise supposition (l’icône suit, sauf si vous en avez choisi une à la main). Choisir une icône renseigne le type qui l’accompagne |
| Système d'exploitation, Fabricant | corriger une mauvaise supposition (texte libre) |
| Statut | `active`, `spare`, `retired`, `lost`, `stolen` |
| Criticité | `low`, `normal`, `high`, `critical` : le poids des alertes de cet appareil dans son risque |
| Responsable, Service, Emplacement | qui en est responsable et où il se trouve |
| Zone / cellule, Niveau Purdue | zone réseau ; niveau Purdue (0–5, 3.5 = DMZ) pour les actifs industriels |
| Numéro d'inventaire, Numéro de série, Modèle, Fournisseur | identifiants d’inventaire |
| Date d'achat, Prix, Garantie jusqu'au | cycle de vie |
| Suspendre les notifications jusqu'au | aucune alerte par messagerie/e-mail/PagerDuty sur cet appareil jusqu’à la fin de cette date (les alertes s’affichent toujours dans la console) |
| Étiquettes | libellés libres (stockés en minuscules) |
| Notes | texte libre |
| Champs personnalisés | toutes les paires nom/valeur dont vous avez besoin (« Centre de coût », « VLAN »…) |

Effacez un champ en le vidant. Chaque modification est enregistrée avec **qui, quand, ancienne valeur → nouvelle valeur** et affichée dans
l’onglet **Historique** de la page de l’appareil (les administrateurs voient aussi la page globale **Journal d'audit**).

## La file d’examen

La découverte trouve des appareils ; seule une personne peut dire *« oui, celui-ci a sa place ici »*. Chaque appareil commence comme **non examiné**.
Dans l’onglet Appareils, cochez **à examiner** pour les voir (le nombre entre parenthèses indique combien). Les nouveaux arrivants portent aussi une
petite étiquette **nouveau** pendant leurs deux premières semaines.

* Ouvrez un appareil et appuyez sur **Marquer comme connu**, ou **Modifier l'appareil** et enregistrez (enregistrer le marque comme examiné).
* Vous acceptez toute une liste ? Filtrez, puis **Marquer tous les appareils affichés comme connus**.
* Les appareils que vous ajoutez à la main comptent comme examinés.

L’onglet **Constats** liste les appareils encore en attente, et l’onglet **Conformité** mesure quelle part du registre une
personne a regardée, ce que demande un auditeur (« comment traitez-vous les actifs non autorisés ? »).

## Appareils qui ne sont pas (encore) sur le réseau

**+ Ajouter un appareil** enregistre un appareil à la main, pour un portable de rechange dans un placard, un commutateur de baie éteint, ou
un appareil dont vous savez qu’il arrive. L’adresse MAC est facultative :

* Avec une MAC, DENIS *adoptera* l’enregistrement quand l’appareil apparaîtra, et il n’est **pas** signalé comme un « nouvel appareil ».
* Sans MAC, DENIS lui donne une adresse privée de substitution (`02:54:42:…`) ; vous pourrez créer plus tard un nouvel enregistrement avec
  la vraie MAC.

Les actifs créés à la main sont marqués **manuel**. Un *administrateur* peut supprimer un appareil, créé à la main ou
découvert, auquel rien ne fait référence (aucune règle, exception, surveillance, zone ou politique de segmentation ne
le nomme, il n’est pas confirmé comme passerelle, n’est pas sur la liste des appareils auxquels ne jamais toucher ni
ne fait partie d’un appareil à plusieurs interfaces, et aucune action d’application, alerte ou événement ne le
concerne) ; un appareil découvert qui est revu revient comme un nouvel appareil. Un appareil auquel quelque chose fait
référence est refusé (`409`, la réponse dit quoi) : passez plutôt son statut à `retired`. La fenêtre de l’appareil
propose **Supprimer** (sous **Plus**) à un administrateur pour chaque appareil sauf celui de DENIS lui-même, et
affiche cette raison dans la boîte de dialogue quand la suppression est refusée. La suppression retire aussi
l’appareil de la mémoire de la découverte en cours, pour que son prochain enregistrement ne trébuche pas sur la ligne
manquante.

## Appareils prévus

Un appareil commandé mais pas encore sur le réseau est un **appareil prévu** : un enregistrement à part, distinct du registre.
Ce n’est pas un actif. Il n’a pas d’adresse matérielle de substitution, n’est pas compté dans la licence, ne valide aucune étape de la
page Démarrage, ne lève aucune alerte ni incident, n’est jamais la cible d’une action et ne fixe jamais la « première apparition » d’un appareil. Pourquoi : le
plan est ce que vous comptez faire, pas ce que le réseau montre ; un enregistrement séparé garde les deux à part, et une base de données contenant des appareils
prévus reste lisible par la version précédente. Tout ce qui suit est aussi disponible par l’API : [API](api.md).

**Dans la console.** Les appareils prévus sont une seconde vue de la page **Appareils** : un commutateur de deux boutons compacts, **Sur le réseau**
et **Prévu** (avec le nombre d’appareils prévus), est le premier contrôle de la barre d’outils des deux vues, à côté de la recherche.
La vue **Prévu** a un contrôle **Regrouper**, **Par état** (le tableau) ou **Par date prévue** (des cartes pour une personne qui se tient devant
l’appareil, voir ci-dessous), et un seul choix de site partagé avec le tableau des appareils. Les adresses sont `#assets`, `#assets/planned` (regroupés par
état), `#assets/planned/arrivals` (regroupés par date prévue ; c’était l’adresse de l’ancien onglet Arrivals et elle fonctionne toujours),
`#assets/planned/<id>` pour un enregistrement et `#assets/planned/import`. Le tableau des appareils
ne liste jamais un appareil prévu et son compte (`Appareils (n)`) n’en comprend jamais. Un administrateur qui a des appareils prévus en attente d’une
décision voit une ligne discrète au-dessus du tableau des appareils, « n appareils prévus attendent votre confirmation », avec un bouton **Afficher** ; il n’y a
pas de badge, car une suggestion n’est pas une alerte.

![La vue Prévu de la page Appareils](../../docs/img/planned-devices.png)

![Un appareil prévu avec un candidat](../../docs/img/planned-device-record.png)

* **Prévu** liste les enregistrements avec une ligne de résumé (« 12 appareils prévus : 10 observés, 1 en attente de confirmation, 1 pas encore vu »),
  une recherche (nom, numéro de série, numéro d’inventaire, adresse, référence), un filtre par état et des colonnes triables ; 100 lignes par page. Un état est
  une forme et un mot : *Prévu*, *En attente de confirmation* (DENIS a trouvé un candidat), *Observé* (lié), *Retiré*. Un appareil
  prévu dont la date est passée indique « Attendu le {date}, pas encore vu », avec le même aspect neutre que chaque ligne : une livraison en retard n’est pas un
  défaut du réseau. Sur un téléphone, le tableau est une liste de cartes.
* **Ajouter et modifier.** **+ Ajouter un appareil prévu** (éditeurs) ouvre un seul formulaire : site, nom, type, modèle, responsable, service, emplacement, la façon dont DENIS
  le reconnaîtra (adresse matérielle attendue, numéro de série, numéro d’inventaire, nom d’hôte attendu, adresse IP attendue), la date prévue
  avec l’interrupteur de l’avis (il faut une date), votre référence, des notes. Donnez au moins l’un de : nom, référence, numéro de série, numéro d’inventaire
  ou une adresse attendue. Chaque message apparaît sous son champ. **Ajouter un appareil** sur le tableau des appareils, validé **sans adresse
  matérielle**, ne crée pas un appareil de substitution : il ouvre ce formulaire avec les champs communs aux deux formulaires et nomme ceux qu’un plan ne
  conserve pas (criticité, statut, étiquettes, champs personnalisés et autres), à définir sur l’appareil une fois qu’il est lié. Avec une adresse,
  **Ajouter un appareil** est inchangé.
* **L’enregistrement** s’ouvre dans une boîte de dialogue : le plan, d’où il vient (saisi, importé, créé par l’API) et, pour un enregistrement
  lié, l’appareil auquel il est lié avec un tableau de ce que dit le plan, ce que montre l’appareil (*identique* ou *différent*, en toutes lettres) et
  d’où vient la valeur de l’appareil ; ce que le lien a écrit dans l’appareil ; et les différences qui existent maintenant (affichées, jamais résolues).
  **Retirer** (un enregistrement prévu ou en attente) demande d’abord et peut être annulé avec **Rétablir** ; **Supprimer** (un administrateur, pour un
  enregistrement prévu ou retiré) dit que c’est irréversible et que tout l’enregistrement reste dans le journal d’audit. Sur un enregistrement lié, les deux
  sont affichés mais inactifs, avec la raison « Annulez d'abord le lien. ». La fenêtre d’un appareil lié affiche « Prévu comme : {name} » et un
  bouton vers le plan.
* **Une suggestion** (administrateurs de site) montre le candidat avec le même tableau et, avant les boutons, quels champs un « oui »
  écrirait dans l’appareil (« là où l’appareil n’en a pas ; rien de ce que le réseau a montré n’est modifié »). **Oui, c'est cet appareil** lie la paire
  et clôt les autres suggestions de l’enregistrement ; **Pas cet appareil** est retenu et n’est plus proposé. Les éditeurs et les lecteurs voient qui
  décide à la place des boutons. **Lier à un appareil...** lie un enregistrement à la main : il liste les appareils libres du site de l’enregistrement (50 au
  plus, avec recherche), montre la comparaison avec d’abord ce qui diffère, et dit ce qui sera écrit avant que vous ne confirmiez.
* **Annuler le lien** (administrateurs) dit d’abord ce qui arrive : le plan repasse à *Prévu*, quels champs copiés sont remis en place
  parce qu’ils sont encore tels que le lien les a écrits, lesquels restent parce qu’une personne les a modifiés depuis, et que DENIS ne liera plus la paire
  de lui-même. Ensuite, l’avis indique ce qu’a fait le serveur.
* **Par date prévue** est pour une personne qui se tient devant l’appareil avec un téléphone : les mêmes enregistrements en cartes, regroupés par jour prévu :
  aujourd’hui, cette semaine, attendus plus tôt et pas encore vus, plus tard, sans date, observés récemment (les 7 derniers jours), observés plus tôt et
  retirés (les deux derniers groupes commencent fermés). La recherche et le filtre **Afficher** s’appliquent comme dans le tableau. **Il est là : saisir son
  adresse matérielle** reprend l’adresse sur l’étiquette de l’appareil et n’enregistre que cela ; DENIS lie l’appareil quand il voit exactement cette
  adresse, et la carte dit « En attente que DENIS voie {address} sur le réseau... » jusque-là. Aucun bouton ne marque un
  appareil comme arrivé : le plan n’est jamais un élément de preuve. Un enregistrement avec un candidat affiche **Examiner et confirmer** (un administrateur) ou dit
  qu’un administrateur confirme. **Ne viendra pas : retirer** est l’issue pour un enregistrement qui n’arrivera pas.
* **CSV.** **Modèle CSV** et **Exporter en CSV** téléchargent les fichiers ; **Importer un CSV...** (éditeurs) ouvre une boîte de dialogue en trois étapes : choisir
  le fichier (plus de 5 Mo est refusé avant tout envoi), *Aperçu* (des comptages, puis d’abord les lignes qui demandent attention : ce qui serait
  créé, modifié ou laissé tel quel, avec l’ancienne et la nouvelle valeur de chaque modification, rien n’est encore écrit), *Appliquer*. Une ligne sans clé
  est omise sauf si vous choisissez **Créer quand même** pour elle (ou pour toutes les lignes de ce type) ; chaque choix produit un nouvel aperçu, car
  l’empreinte de l’aperçu l’inclut. Les lignes avec un conflit ou une erreur sont nommées et ne sont pas importées ; le reste est appliqué. Si un appareil prévu ou
  le fichier a changé depuis l’aperçu, rien n’est importé et la boîte de dialogue le dit, avec **Refaire l'aperçu**.

Ce que chaque personne peut faire : les lecteurs voient tout et téléchargent le modèle et l’export ; les éditeurs ajoutent, modifient, retirent, rétablissent et
importent ; les administrateurs de site et les administrateurs confirment ou rejettent aussi une suggestion, lient à la main, annulent un lien et suppriment. Un contrôle
que le rôle ne peut jamais utiliser n’est pas affiché ; un contrôle que l’état interdit est affiché inactif avec la raison ; pour un site que vous pouvez lire mais pas modifier,
la réponse du serveur (« Vous pouvez lire ce site mais pas le modifier. ») est affichée sur place. Un jeton d’API ne lie, ne délie, ne décide ni ne
supprime jamais.

**Ce que contient un enregistrement.** Un nom, un type, un responsable, un service, un emplacement, un modèle, un numéro de série, un numéro d’inventaire, une
adresse matérielle attendue, une adresse IP attendue, un nom d’hôte attendu, une date prévue (`YYYY-MM-DD`), un interrupteur pour
l’avis « prévu mais pas vu », des notes et une référence facultative à vous (par exemple la ligne de commande ; unique au sein d’un
site). Chaque enregistrement appartient à un site et le conserve. Au plus 25 000 par locataire (par installation quand elle n’a pas de locataires).

**États.** `planned` (en attente), `suggested` (DENIS a trouvé un candidat dont il ne peut pas être sûr et demande à une personne),
`matched` (lié à un appareil), `withdrawn` (il ne viendra pas). Un enregistrement lié n’est retiré ou supprimé qu’après annulation du
lien ; seul un enregistrement `planned` ou `withdrawn` est supprimé (par un administrateur). « En retard » n’est pas un état mais un filtre
calculé à la lecture : l’enregistrement est encore `planned` ou `suggested`, son avis est activé et 7 jours se sont écoulés depuis sa
date prévue. Avant la date, il est « prévu pour ... », jamais un défaut.

**Correspondance.** Une tâche (toutes les 5 minutes sur le nœud qui mène, et une fois après chaque modification) compare les enregistrements d’un site avec
les appareils du même site, jamais entre sites :

* Une **correspondance nette** est liée d’elle-même (`linked_by` vaut `auto:mac`) : exactement un enregistrement du site a l’adresse matérielle
  attendue, exactement un appareil du site l’a, cet appareil n’est pas lié à un autre enregistrement et n’est pas la
  correspondance d’un second (deux interfaces d’un même appareil), la paire n’a jamais été rejetée, et l’appareil ne montre pas une valeur différente là où le plan en a une (adresse IP, nom d’hôte, numéro de série,
  numéro d’inventaire).
* Tout le reste est une **suggestion** qu’un administrateur accepte ou rejette : deux enregistrements pour deux
  interfaces d’un même appareil (`mac`, 4.11.0), la même adresse matérielle avec une
  valeur différente (`mac_conflict`), une adresse IP attendue détenue par exactement un appareil maintenant (`ip`), un
  nom d’hôte attendu (le nom complet, sinon la première partie quand elle est unique des deux côtés, `hostname`), un
  numéro de série qui n’est pas un substitut et égale celui de l’appareil (`serial`), un numéro d’inventaire égal à
  celui de l’appareil (`asset_tag`). La suggestion conserve la valeur du plan, la valeur de l’appareil, d’où vient la
  valeur de l’appareil (observée, annoncée par l’appareil ou saisie), quand, et chaque valeur du plan que l’appareil
  contredit (4.10.1, pour chacune de ces raisons). Un enregistrement a au plus 10 suggestions ouvertes.
* Une adresse matérielle administrée localement (cela comprend le substitut `02:54:42:...` d’un appareil ajouté sans
  adresse), ou qu’un administrateur a marquée comme utilisée par plusieurs appareils, n’est jamais un élément de preuve. Un numéro de série qui est un
  substitut (`N/A`, `0000`, ...) non plus.
* Un appareil qui correspond nettement à un plan lève tout de même l’alerte normale de nouvel appareil : le plan n’étouffe pas la détection.

**Le lien.** Il ne change aucune donnée réseau : les adresses, noms, historique, références et alertes de l’appareil restent tels que le réseau
les a faits. Les champs saisis du plan (nom, type, responsable, service, emplacement, modèle, numéro de série, numéro d’inventaire) sont
copiés dans l’appareil **uniquement là où le champ de l’appareil est vide** : ce qu’une personne a saisi sur l’appareil n’est jamais écrasé.
Chaque champ copié est listé avec sa valeur antérieure. Une différence reste visible et n’est pas résolue. L’historique de l’appareil
montre le lien comme toute modification (qui : la personne, ou `planned-match`).

**Le chemin du retour.** Un administrateur annule un lien : l’enregistrement repasse à `planned`, la paire est retenue (la tâche ne
la liera plus d’elle-même ; une personne le peut encore), et chaque champ copié qui est encore tel que le lien l’a écrit est remis en place. Un champ
que quelqu’un a modifié depuis est laissé tel quel et nommé dans la réponse. Si l’appareil lié est supprimé, l’enregistrement repasse de lui-même à
`planned` (rien à remettre en place).

**L’avis « prévu mais pas vu ».** Avec l’avis activé, un enregistrement encore `planned` ou `suggested` une fois que sa
date prévue et 7 jours sont passés lève un avis dans la cloche (éditeurs et administrateurs, à son site ; jamais une alerte) ; un clic dessus ouvre l’enregistrement (`#assets/planned/<uid>`).
Il est clos (dans la cloche uniquement) quand l’enregistrement est lié, retiré ou supprimé, ou quand sa date change. Les dates sont comptées en jours
UTC ; autour de minuit, l’avis peut donc arriver jusqu’à un jour trop tôt ou trop tard pour un site éloigné d’UTC.

**Quels appareils et numéros de série comptent.** Un appareil jamais vu sur le réseau (un appareil ajouté à la main, `last seen`
vide) n’est jamais lié par une correspondance nette ; il peut tout de même être suggéré par son adresse, son nom, son numéro de série ou son numéro d’inventaire. Les
numéros de série d’un appareil sont celui qu’une personne a saisi dans ses champs et ceux qu’un commutateur ou un connecteur a rapportés pour
l’appareil auquel il est rattaché (par un canal authentifié, ou par la déclaration d’un administrateur) ; la suggestion dit lequel.
Un numéro de série rapporté par l’appareil qui diffère de celui du plan transforme une correspondance nette en suggestion. Une ligne liée qui
devient une interface d’un autre appareil (règles d’identité, ou fusion) emporte le lien vers le nouvel appareil.

**CSV : modèle, export, aperçu, application, réimport.** `GET /api/planned-devices/template.csv` est la ligne d’en-tête
(`uid, external_ref, site, name, type, owner, department, location, model, serial, asset_tag, expected_mac, expected_ip,
expected_hostname, expected_date, notice, notes`, séparés par des virgules, UTF-8) ; remplissez-le à raison d’une ligne par appareil. L’export
(`export.csv`) a les mêmes colonnes, contient vos enregistrements et se réimporte sans changement. Un import se fait en deux étapes. L’
**aperçu** dit ligne par ligne ce qui arriverait : *créer*, *mettre à jour* (avec les champs et leurs anciennes et nouvelles valeurs),
*inchangé*, *nécessite une décision* ou *erreur*, et donne une empreinte ; il ne change rien et DENIS n’en conserve rien.
L’**application** envoie le même fichier avec cette empreinte et écrit tout en une seule transaction ; si un appareil prévu ou le fichier
a changé depuis l’aperçu, elle répond `planned_import_preview_stale` et n’écrit rien, et vous refaites un aperçu. Les lignes qui
demandent une décision ou ont une erreur sont omises ; le reste est appliqué.

*Réimporter ne change rien deux fois.* Une ligne désigne son enregistrement par `uid`, sinon par votre référence
(`external_ref`), sinon par le numéro de série (un substitut tel que `N/A` ne compte pas), sinon par le numéro
d’inventaire, chacun au sein du site de la ligne. Le même fichier importé deux fois ne crée donc pas de doublons, et
une cellule modifiée ne met à jour que ce champ. Une cellule vide n’efface jamais un champ (effacez-le sur
l’enregistrement lui-même), et une colonne que le fichier n’a pas ne change rien. Chaque clé portée par une ligne doit
concorder : une nouvelle référence avec un numéro de série ou un numéro d’inventaire qui appartient déjà à un
enregistrement nécessite une décision (ce serait un second enregistrement du même appareil). Une ligne sans aucune de
ces clés serait ajoutée de nouveau à chaque import : elle nécessite une décision, et vous pouvez choisir « créer quand
même » pour toutes les lignes de ce type ou pour des lignes nommées. Deux lignes pour un même enregistrement, ou un
numéro de série ou d’inventaire que deux enregistrements du site partagent, nécessitent aussi une décision (donnez
l’`uid`). Un `uid` que DENIS ne connaît pas, ou qui appartient à un site que vous ne pouvez pas modifier, est une
erreur, avec la même réponse dans les deux cas. La colonne site accepte `local`, un nom de site ou un identifiant de
site ; une cellule de site vide signifie le site local (une ligne avec un `uid` conserve le site de l’enregistrement)
; quelqu’un qui ne peut pas lire le site local doit donc la remplir. Vous n’importez que dans des sites que vous
pouvez modifier ; une ligne qui ne change rien dans un site que vous ne pouvez que lire est simplement *inchangée*. Au
plus 5 000 lignes (et 64 cellules par ligne, 5 MiB) par fichier et 25 000 appareils prévus par locataire ; le numéro
de ligne est la rangée qu’affiche un tableur (les lignes vides comptent). Les cellules qu’un tableur exécuterait comme
une formule (commençant par `=`, `+`, `-` ou `@`) sont exportées avec une apostrophe initiale, que l’import retire. Un
import est consigné dans le journal d’audit en une ligne `planned.import` avec des comptages et des empreintes, jamais
le contenu, et réveille la correspondance. Les enregistrements créés ainsi ont l’origine `csv`. L’ **Importer un CSV**
existant des appareils (il exige une colonne `mac`) est inchangé.

## Adresses de vos réseaux

*Réseau → Adresses* (4.10.0) montre, pour chaque réseau que DENIS surveille, avec quelles adresses un appareil a été vu récemment et lesquelles sont
sans trace. C’est une lecture de ce que DENIS a conservé : rien n’est envoyé sur le réseau, rien n’est attribué ni réservé, et DENIS
ne lit aucun serveur DHCP. Toute personne connectée voit les réseaux des sites qu’elle peut lire.

**Ce que signifie « sans trace ».** Une adresse est *sans trace* quand DENIS ne détient aucune observation d’un appareil avec elle au cours des N derniers
jours (30, sauf si vous choisissez 7, 90 ou 365). Cela ne signifie **pas** que personne ne l’utilise. DENIS écoute ; une adresse reste donc sans
trace quand son appareil est éteint ou ne dit rien là où DENIS peut l’entendre, quand elle se trouve derrière un routeur, ou quand quelqu’un
a retiré l’appareil du registre. Vérifiez une adresse avant de la donner à un appareil. La liste distingue trois cas :

| État | Signification |
|---|---|
| Vu avant cela | un appareil a été vu avec elle, mais il y a plus longtemps ; l’heure et l’appareil sont affichés |
| Prévu, pas vu | aucune observation n’est conservée, et un [appareil prévu](#appareils-prévus) pas encore lié l’attend |
| Aucune trace | rien du tout n’est conservé à son sujet ; les adresses voisines de ce type forment une seule ligne |

**Quand DENIS dit « Impossible à dire ».** Il ne peut alors même pas dire « pas vue depuis N jours », et la raison est indiquée à côté du réseau :

* aucun appareil n’a été vu dans le réseau pendant cette période ; DENIS ne l’entend donc probablement pas ;
* la trace est plus récente que le nombre de jours choisi : DENIS, ou la surveillance de ce réseau, a commencé plus tard, ou ses plus anciens appareils ont été
  supprimés. Le début est la plus ancienne observation encore conservée dans ce réseau ; il ne peut donc être que trop tardif, jamais trop précoce ;
* DENIS a été éteint, ou n’a entendu aucun paquet, pendant plus de 24 heures de cette période (les propres réseaux de cette
  installation ; des 90 derniers jours au plus) ;
* une interface de capture ne fonctionne pas, l’agent ne rapporte pas, ou aucun appareil de tout le site n’a été vu depuis 24 heures ;
* un appareil du réseau a utilisé plus d’environ 20 adresses pendant cette période : DENIS conserve les 20 dernières de chaque appareil ;
* le site détient presque autant d’appareils que DENIS en conserve (45 000 sur 50 000) ;
* IPv6 : un réseau a trop d’adresses pour les compter ; seules celles qui ont été vues sont donc listées.

Un réseau que DENIS ne voit qu’à travers du trafic mis en miroir est marqué comme tel : derrière un routeur, DENIS voit l’adresse matérielle du routeur
et peut manquer les appareils. Ce que DENIS ne peut pas remarquer ici : les jours au milieu de la
période où un agent n’a pas fonctionné.

**Les chiffres.** *Adresses* est ce que les appareils peuvent avoir dans le réseau (IPv4 sans l’adresse de réseau ni l’adresse de diffusion). C’est la somme
de *Vu* et de *Sans trace*. Deux appareils vus avec une même adresse comptent pour une adresse ; les deux sont listés, le plus récent d’abord. Les réseaux qui
se chevauchent sont comptés chacun pour soi. Un appareil que votre licence ne liste pas est compté sans son nom, pour que son adresse ne paraisse pas
inutilisée. Les réseaux sont ceux de Réglages, Capture et, pour un site distant, le réseau que rapporte son agent.

La même chose se trouve dans l’[API](api.md) : `GET /api/network/addresses` et `GET /api/network/addresses/list`.

## Cycle de vie et statut

* Les appareils dont la **garantie** a expiré ou expire dans les 60 jours sont listés dans le rapport sous
  *Lifecycle: needs attention*, et la page de l’appareil affiche un compte à rebours.
* Un appareil au statut **lost** ou **stolen** est listé dans la même section.
* Les appareils retirés/de rechange sont censés être hors ligne et ne lèvent jamais d’alerte « devenu silencieux ».

## Regrouper et filtrer la liste

**Regrouper par** (en haut de l’onglet Appareils) divise la liste en sections par **type**, **emplacement** ou **responsable**,
chacune avec un compte ; les appareils sans rien de saisi pour ce champ se retrouvent dans un groupe « non renseigné » à la fin. **Filtres**
combine plusieurs conditions à la fois (type, emplacement, fabricant et responsable, à choisir parmi ce qui est réellement dans votre
registre) plus une sous-chaîne de la supposition de système d’exploitation ; « type : ordinateur, emplacement : Bureau 11, système contenant Unix » restreint donc
exactement à cela. Les deux sont propres à chaque navigateur et ne changent que ce qui est *affiché* ; **Exporter en CSV** exporte toujours tout.

**Vu pour la première fois {from} – {to}** : une barre de **Nouveaux appareils** sur le Tableau de bord ouvre la liste réduite aux appareils vus pour la première fois
pendant ce temps, avec une pastille qui le dit ; **×** sur la pastille affiche de nouveau toute la liste. La même liste a sa propre adresse,
`#assets/first/<from>-<to>` (secondes Unix, la fin non incluse), ce qui permet de la mettre en favori ou de l’envoyer à un collègue. Un
appareil supprimé ou fusionné depuis n’est ni dans la barre ni dans la liste.

Sur un grand réseau, la liste est rendue à la demande : au-delà de quelques centaines d’appareils, le filtrage, le tri et le regroupement
s’appliquent toujours à tous les appareils, mais seules les lignes proches de l’endroit où vous avez fait défiler sont réellement dessinées ; le tableau reste donc fluide
avec des milliers d’appareils. Les réseaux plus petits se présentent et se comportent exactement comme avant.

## Export et import CSV

**Exporter en CSV** (un bouton de l’onglet Appareils, à côté de **Importer un CSV**) exporte chaque appareil, colonnes découvertes et saisies
ensemble, quels que soient le regroupement ou le filtre appliqués à ce moment.
La colonne `ipv6` liste les adresses IPv6 de l’appareil (les plus récentes d’abord, séparées par des points-virgules) ; elle est vide sauf si DENIS tourne avec `--ipv6`, et l’import l’ignore.

Pour **modifier dans un tableur et réimporter** :

1. Exportez, ouvrez dans Excel/LibreOffice/Google Sheets, modifiez les colonnes modifiables (`display_name`, `asset_tag`,
   `serial_number`, `owner`, `location`, `warranty_expires`, `tags`, `custom.<name>`…).
2. Enregistrez au format CSV et cliquez sur **Importer un CSV** (rôle *éditeur*).

Règles :

* La colonne **`mac`** identifie l’appareil ; elle est obligatoire. Les MAC inconnues créent des actifs manuels.
* **Les cellules vides ne changent rien.** Pour effacer une valeur, utilisez le formulaire de modification.
* Les colonnes qui décrivent la découverte (`ip`, `vendor`, `risk_score`, …) peuvent rester dans le fichier ; elles sont ignorées.
* **`site`** est facultatif : `local`, un nom de site ou un identifiant de site (un export écrit le nom). Il choisit l’appareil quand
  la même MAC est connue sur plusieurs sites (sans lui, une telle ligne est refusée), et fixe le site d’un nouvel
  enregistrement manuel (sans lui, le site local). Un site inconnu, ou un nom partagé par deux sites, est une erreur de ligne. Chaque ligne est
  vérifiée selon votre accès à son site : une ligne pour un site que vous ne pouvez que lire est refusée avec sa propre erreur et
  les autres lignes sont tout de même appliquées.
* Les `tags` sont séparés par `;`. Les champs personnalisés utilisent un préfixe `custom.` et gardent leur casse.
* Les dates sont au format `YYYY-MM-DD`. `status`, `criticality`, `icon`, `purdue_level` doivent être des valeurs valides.
* Le fichier doit faire au plus 5 Mo et au plus 5000 lignes. Un résumé indique combien de lignes ont été créées, mises à jour, inchangées
  et quelles lignes avaient des problèmes (avec la raison). Les bonnes lignes sont tout de même appliquées.
* Depuis la 4.11.0, une ligne avec plus de valeurs que de colonnes est une erreur (mettez entre guillemets une valeur qui contient une
  virgule ; les cellules vides en fin de ligne ne comptent pas), et un fichier où la même colonne figure deux fois est refusé.
* Importer deux fois le même fichier ne change rien.

**Sécurité :** les noms viennent du réseau et peuvent contenir des formules. Dans les exports, les cellules commençant par `=`, `+`,
`-` ou `@` sont précédées d’une apostrophe pour qu’un tableur ne les exécute pas ; l’import la retire.

## Recherche

La zone de filtre de l’onglet Appareils cherche dans l’IP, la MAC, le nom, le fabricant, le type, le système, les ports, le site **ainsi que** le responsable, le numéro
de série, le numéro d’inventaire, l’emplacement, le service, la zone, le statut et les étiquettes.

Pour savoir **quel appareil avait une adresse à un moment donné**, saisissez dans la même zone l’adresse, un `@` et l’heure :
`10.0.20.15 @ 2026-10-21 14:02` (votre heure locale). DENIS liste chaque appareil qui a utilisé l’adresse à cinq minutes près
de cette heure, avec la période pendant laquelle chacun l’avait, le port de commutateur sur lequel il a alors été vu et les appareils qui l’ont utilisée
ensuite. Quand plusieurs appareils sont listés (un bail DHCP qui a changé de main), comparez les périodes : DENIS n’en choisit jamais un
à votre place. Un appareil qui relaie du trafic pour d’autres (un routeur, un pare-feu) est marqué, car l’adresse peut appartenir à
une machine derrière lui.

## L’onglet Historique

Depuis la 4.8.0, l’historique d’un appareil est une section de la grande fenêtre de l’appareil, pas un onglet d’un panneau latéral. Ce titre reste
pour que les anciens liens continuent de fonctionner ; le texte se trouve sous [La section Historique](#la-section-historique).

## La section Historique

La section **Historique** d’un appareil (la sixième de la liste de la fenêtre, adresse `#device/<id>/history`) rassemble tout ce que DENIS sait de l’appareil dans une seule liste, les plus récentes d’abord, 200 entrées par
page (« Afficher les entrées plus anciennes » lit la page suivante). Elle lit les tables que DENIS conserve déjà et ne stocke rien de nouveau :

![La section Historique d’un appareil](../../docs/img/device-timeline.png)

| Groupe | Ce qu’il montre | D’où cela vient |
|---|---|---|
| Adresses | une adresse a commencé à être utilisée, a été vue pour la dernière fois | l’historique IPv4 et IPv6 de l’appareil |
| Port et VLAN | le port de commutateur où il a été vu, les déplacements, les changements de VLAN | les tables de ports des commutateurs et le journal des changements |
| Contacts | premier contact avec un pair (une fois par jour et par appareil pair), premier contact reçu de | les relations de trafic |
| Alertes et événements | alertes, alertes discrètes, autres événements, changements d’empreinte | les événements |
| Incidents | un incident ouvert pour l’appareil | les incidents |
| Réponses | ce que DENIS ou une personne a fait à l’appareil et chaque étape | le registre d’application |
| Identité | interfaces liées, copies fusionnées, suggestions et ce qui a été décidé | les liens d’appareils, fusions, suggestions |
| Modifications | modifications, acquittements et autres changements d’état | le journal d’audit et le journal des décisions |

Chaque entrée dit d’où elle vient (un capteur, un commutateur, un connecteur, une personne, DENIS) et comment DENIS la connaît
(observée, rapportée par un autre système, déduite, saisie ou décidée). Un appareil composé de plusieurs interfaces montre l’historique
de toutes. Un appareil d’un site que vous ne pouvez pas lire n’est pas trouvé, et un pair ou un partenaire suggéré sur un tel
site est omis des entrées, comme partout ailleurs. Les boutons de filtre et le choix de la période réduisent la liste.

Les événements, alertes et mouvements de port plus anciens que la durée de conservation (Réglages → Données → Conservation des données, 90 jours sauf si vous
l’avez modifiée) sont supprimés, et la section le dit à la fin de la liste. Les adresses, la « première apparition » et la « dernière apparition » ne sont jamais supprimées.
Pour un appareil avec plus de 2 000 relations de trafic ou 500 modifications, la section lit les plus récentes et dit que
certaines plus anciennes peuvent ne pas être listées.
Absents de la liste : les changements de nom d’hôte et les changements de la réponse « est-ce que quelque chose gère cet appareil ? », que DENIS ne
stocke pas.

## Détails provenant de la console

Explications qui étaient auparavant imprimées sur les écrans de la console. La console affiche une version courte derrière le petit bouton (i) placé après le libellé qu’il explique ; « Plus dans la documentation » y mène ici.

* Qui a le plus envoyé et reçu depuis le début de sa référence de trafic : un classement vivant, pas un graphique dans le temps. La passerelle et cet hôte de surveillance sont automatiquement exclus ; cliquez sur × sur un appareil pour le masquer aussi de ces trois listes.
* Recoupe la découverte propre de DENIS avec l’inventaire tiré de ces sources : mis en correspondance par nom d’hôte, affiché comme contexte supplémentaire, jamais réécrit et jamais utilisé pour remplacer l’identité établie par l’empreinte propre d’un appareil.

<!-- source-sha256: 1252202325cf8551e4308c97e419f8740b8a8fa9066fceb668a54dd79098c4de -->
