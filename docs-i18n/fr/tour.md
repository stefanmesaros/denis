# La console, onglet par onglet

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/tour.md) fait foi.*

Tout ce que DENIS montre ou fait, dans l’ordre où vous le rencontrerez. Les onglets que seul un administrateur voit sont signalés.
Les adresses comme `#rules` ou `#device/12` peuvent être mises en favori ou collées dans un message.
Un petit **i** rond après un titre, un libellé ou une case à cocher ouvre une courte explication juste en dessous (clic, Entrée ou
Espace) ; Échap ou un second clic la referme, et en ouvrir une autre ferme la première. Quand il y a davantage à dire,
l’explication se termine par *Plus dans la documentation*.

## Assistant de configuration (premier démarrage)

Pour un administrateur, l’**Assistant de configuration** est la première entrée du menu jusqu’à ce que quelqu’un le marque comme terminé (depuis la 4.6.0, c’est une seule page :
le démarrage rapide et la liste de contrôle de l’assistant de configuration des versions antérieures réunis). Sur une nouvelle installation, il demande d’où DENIS
doit obtenir votre réseau (un contrôleur ou un pare-feu qu’il lit, le réseau propre de cette machine, un port miroir, des données d’exemple),
peut lire un contrôleur avec une clé en lecture seule, met en place une adresse e-mail avec un **résumé hebdomadaire** facultatif (en anglais uniquement,
des comptages sans adresses), et montre une liste de contrôle des premières étapes (la capture tourne, une liste d’appareils, quelqu’un est prévenu des
alertes, un commutateur en lecture seule avec ses compteurs de trafic et d’erreurs, la première investigation), chacune terminée, à faire ou ignorée,
puis un premier coup d’œil : appareils, appareils inconnus, ce que DENIS ne voit pas et ce qui est activé et désactivé. **Marquer l’assistant de configuration comme
terminé** le retire du menu ; *Réglages → Système → Assistant de configuration → Ouvrir l'assistant de configuration* le ramène. Détails :
[Démarrage rapide](quickstart.md#2a-lassistant-de-configuration--un-premier-regard-sur-votre-réseau).

Deux ajouts de la 4.6.0 que vous pouvez rencontrer : la liste **À vérifier** du Tableau de bord (avec les marques d’[état des ports](switches.md#sur-le-tableau-de-bord-et-la-page-santé),
Expérimental) et, quand la [comptabilité RADIUS](radius-accounting.md) est configurée (Expérimental), les
**Connexions réseau** de la fenêtre de l’appareil (section Réseau) et la page *Réseau → Connexions*.

## Vue MSP (facultative)

Désactivée par défaut. Un administrateur l’active sous **Réglages → Personnalisation → Vue MSP** pour les installations qui
gèrent plus de quelques sites : un MSP avec plusieurs clients, ou une entreprise avec plusieurs
agences. Une ligne par site (le réseau local et chaque agent distant que vous pouvez voir, dans le respect de votre
propre accès aux sites) : état en ligne, nombre d’appareils, alertes ouvertes par gravité, heure du dernier rapport. Cliquez sur une
ligne pour ouvrir les appareils de ce site.

## En-tête

Le nom et le logo du produit (les vôtres, voir [Image de marque](branding.md)), une pastille d’état (un point plus « dernier balayage il y a 3 min » ou
« balayage en cours… », avec une étiquette « export OK » / « export EN ÉCHEC » quand un export est configuré ; survolez-la pour la phrase
complète, c’est-à-dire le mode, le réseau, les appareils, le dernier balayage et la santé des exports, également affichée sur la page [Santé](#santé)),
le sélecteur de **langue**, le bouton du **thème de couleur** (auto / jour / nuit), votre nom (cliquez dessus pour [Mon compte](#mon-compte)),
**Aide** (cette documentation, avec un champ de recherche sur chaque page : appuyez sur `/` pour l’atteindre, voir [Vue d’ensemble](index.md)), **Se déconnecter** et **Scanner maintenant** (un balayage et un balayage de ports immédiats ; désactivé en mode passif uniquement).
**Trouver un appareil** est un champ dans l’en-tête de chaque page (un bouton loupe sur un écran étroit ; appuyez sur `/` pour l’atteindre
quand vous ne tapez pas dans un autre champ). Il ne trouve que des appareils, par nom, nom d’hôte, n’importe quelle adresse ou adresse matérielle
(une adresse matérielle peut être saisie avec ou sans deux-points, en toute casse ; à partir de quatre chiffres), et liste les huit meilleures
correspondances avec le type, l’adresse, l’adresse matérielle et un point de présence en ligne : d’abord une adresse exacte, puis les noms commençant par
ce que vous avez saisi, puis le reste. Les flèches déplacent, **Entrée** ou un clic ouvre l’appareil dans sa grande fenêtre, et la dernière
ligne, *Afficher les N dans Appareils*, ouvre la page Appareils avec la recherche renseignée. **Échap** ferme la liste, puis
vide le champ. Vous ne voyez que les appareils des sites que vous pouvez voir. Il cherche dans la liste que la console a déjà
chargée ; il ne demande donc rien au serveur pendant que vous tapez.
**Interroger DENIS** apparaît à côté de *Scanner maintenant* quand cette fonction d’IA est activée ([Réglages → Fonctions d'IA](#réglages-administrateurs)) : un
champ de question flottant qui reste ouvert pendant que vous passez d’une page à l’autre. Il fait cinq choses, chacune répondue à partir des
données réelles propres à DENIS ou de la documentation réelle, jamais à partir de ce que le modèle « sait » déjà des réseaux en général :

* **Chercher les alertes récentes.** *« Des alertes de gravité élevée aujourd’hui ? »*, *« de nouvelles destinations depuis le VLAN finance cette
  semaine »* : un équivalent en langage courant des filtres propres à la page Alertes.
* **Rechercher une destination dans l’historique de tous les appareils.** *« Quelque chose a-t-il déjà parlé à 203.0.113.9 ? »*, *« quels
  appareils ont contacté 10.0.5.0/24 ? »* : cherche dans la référence apprise propre à chaque appareil et dans ses
  [relations](concepts.md#relations-et-la-section-investiguer) enregistrées, pas seulement dans les alertes récentes. Une adresse IP,
  une plage CIDR ou, là où le DNS passif est activé, un nom de domaine ([la chasse aux domaines](passive-dns.md#la-chasse-aux-domaines)).
* **Naviguer.** *« Emmène-moi à la carte du réseau »*, *« ouvre les paramètres SSO »*, *« montre-moi les appareils OT »* : saute directement
  là, comme en saisissant l’adresse, sans rien à lire ensuite.
* **Répondre aux questions de procédure et de configuration** à partir de cette documentation même. *« Comment ajouter un commutateur ? »*, *« comment
  configurer l’authentification unique ? »* : répondu à partir de la seule vraie page qui le traite, jamais deviné.
* **Dire ce qu’il sait faire**, sincèrement et d’après les bascules de fonctions propres à cette installation : *« que peux-tu faire ? »* liste
  exactement les cinq choses ci-dessus, plus les fonctions d’IA à la demande (évaluation, explications de comportement, conséquences d’incident…)
  réellement activées pour vous, jamais davantage.

Il ne change jamais un réglage, n’acquitte pas d’alerte et n’effectue aucune action de lui-même : il ne fait que chercher, naviguer
ou décrire ce qui est réellement là. Une bannière jaune apparaît pendant que le **mode maintenance** fait taire les notifications ; une bleue
quand des données de démonstration sont chargées ou qu’une mise à jour est disponible.

Le menu de gauche liste *Tableau de bord* (avec *Assistant de configuration* au-dessus tant qu’il n’est pas marqué terminé, et *Vue MSP* sur la console d’un MSP),
*Appareils* (les vues *Sur le réseau* et *Prévu*), *Alertes*, *Incidents*, *Constats* (Constats, Ordre de travail,
Couverture, Posture) et *Réseau* (Carte, Équipements, Adresses, Contrôles de service,
Connexions, Messages de journal, Modifications de configuration, Réponse, Configuration du réseau ; le nombre à côté de *Réseau* est le nombre de réponses que DENIS a en vigueur), puis les groupes
*Enregistrements* (Trafic, Événements, Journal d'audit), *Segmentation* (Zones, OT), *Gouvernance* (Conformité, Rapports, Logiciels, Services d'IA) et *Gérer* (Règles, Sites, Utilisateurs, Santé,
Réglages ; les canaux d’alerte sont sous *Réglages → Notifications*). Le bouton en haut du menu (et le bouton ☰ de l’en-tête) le réduit à un
**rail d’icônes** pour donner plus de largeur à la page : seules les icônes restent, survoler une icône ou y arriver avec la tabulation montre le nom de la page à côté du rail, les nombres qui
demandent de l’attention (alertes ouvertes, incidents, constats, santé) deviennent de petits badges sur l’icône, et les titres de groupe deviennent de fines lignes. La page ouverte
liste ses propres sous-pages (par exemple les douze catégories de *Réglages*) dans la même infobulle. Le choix est gardé par personne, dans ce navigateur et sur le serveur ; il
vous suit donc dans un autre navigateur ; le menu démarre déployé. Sur un téléphone, le menu garde son propre comportement. *Réglages* a douze catégories, listées
[ci-dessous](#réglages-administrateurs).

**Le modèle de page (4.10.0).** Chaque page de la console partage une même mise en page (Alertes, Appareils, Constats, Réglages et le Tableau de bord d’abord, le reste avec la 4.10.0 aussi : Incidents, Réseau, Règles, OT, Conformité, Rapports, Logiciels, Services d’IA, Événements, Journal d’audit, Sites, Utilisateurs, Zones, Santé, Appareils prévus, le Centre de notifications et Mon compte) : un en-tête avec le titre et le compte, une ligne
qui dit ce qu’est la page, une ligne d’état et le bouton principal de la page à droite ; puis une rangée de contrôles ; puis la liste ou les cartes, espacées de 12 px.
Les listes ne défilent jamais horizontalement à partir de 1024 px de large (la matrice de Couverture, avec sa première colonne fixe, et la page Trafic sont les deux exceptions) : une colonne
qui ne tient pas cède la place et le dit sous le tableau ; quand plus aucune colonne ne peut céder, les cellules passent à la ligne, et un titre ne se coupe jamais à l’intérieur d’un mot. Les avis (licence, mise à jour, démonstration, suggestion de règle…) occupent au plus **une ligne** : le plus urgent,
avec *N autres avis* qui ouvre le reste. La ligne qui explique alerte, incident et constat peut être fermée pour de bon (choix gardé par personne). **Interroger DENIS** peut sauter à n’importe laquelle de ces pages par son nom.

## Tableau de bord

![Le Tableau de bord sur les données de démonstration : le menu de gauche avec le groupe Enregistrements (Trafic,
Événements, Journal d’audit), les comptages d’incidents ouverts, d’alertes ouvertes et d’appareils, ce qui demande de
l’attention, les principales expositions et les tendances](../../docs/img/dashboard.png)

L’écran d’accueil, et la première chose que vous voyez après la connexion. Il répond, de haut en bas : quelque chose a-t-il besoin de moi
maintenant, quoi, et qu’a fait ce réseau. Tout est sur la page ; seules les Tendances sont repliées sur un
écran de moins de 1 000 px de haut (un clic sur *Tendances* les ouvre ; sur un écran plus haut, elles sont ouvertes).

* **Avis**, une ligne chacun : la période d’apprentissage, les nouvelles règles en attente, Autopilot (Expérimental).
* **Six chiffres**, toujours les six mêmes : incidents ouverts (et l’ancienneté du plus récent), alertes ouvertes (combien d’élevées et de
  moyennes), appareils à risque élevé (sur le total), constats à traiter (par gravité), à examiner (et les nouveaux appareils des
  dernières 24 heures), appareils (en ligne maintenant et hors ligne). Chacun est un lien vers sa liste filtrée. Le rouge est réservé aux incidents
  ouverts et aux alertes ouvertes élevées, l’ambre au travail en cours, et une couleur s’accompagne toujours d’une marque et d’un mot. Un chiffre
  pas encore connu est une barre grise ; un chiffre qui n’a pas pu être lu dit « inconnu », jamais 0.
* **À vérifier**, juste sous les six chiffres (4.10.0) : ce qui demande une personne, par groupes (incidents de sécurité, pannes, surveillance, lacunes de données, notes), une
  ligne par élément : la gravité en mot et en marque, ce que c’est (un incident par son numéro, son titre, son appareil et son nombre
  d’alertes), son état, depuis quand, et **Ouvrir**. Un clic sur la ligne montre ses détails : où, depuis quand, comment DENIS
  le sait, et l’étape suivante. Au plus trois lignes par groupe et sept au total sont affichées ; **Tout afficher** ouvre un groupe. La
  ligne sur DENIS lui-même (« DENIS lui-même : 1 problème. Ouvrir Santé ») se trouve à droite du titre.
* **Résumé** : la veille en une phrase et les faits qui ne sont pas des chiffres (ce qui reste à examiner aujourd’hui, les
  objectifs de posture non atteints, les sites qui rapportent, les appareils OT). Avec un fournisseur d’IA configuré et **Réglages → Fonctions d'IA →
  Résumé IA du tableau de bord** activé, un commutateur **IA | Faits** se trouve à sa droite, IA étant choisie au départ ; votre choix est retenu dans
  ce navigateur. Le texte de l’IA n’est écrit que lorsque les alertes changent, jamais au chargement d’une page, et ne pilote jamais les alertes.
  Avec l’IA désactivée, il n’y a pas de commutateur et rien ne mentionne l’IA.
* **Un panneau avec trois listes** : **Principales expositions du jour** (les appareils avec un fait permanent grave, chacun avec sa
  raison la plus forte ; [comment c’est classé](concepts.md#principales-expositions-du-jour) ; la fenêtre de l’appareil montre toutes les raisons),
  **Alertes récentes** et **Constats à traiter**. Les trois colonnes ont le même nombre de lignes (de deux à cinq),
  de sorte qu’une liste courte ne laisse jamais un trou ; **Tout afficher** ouvre la page complète.
* **Tendances** (repliées sous un écran de 1 000 px ; le titre les ouvre), avec la période à droite de la première ligne à l’intérieur (les dernières 24 heures par défaut, 7 jours, 30 jours) : **Appareils
  en ligne** (avec les appareils du registre en pointillés ; l’espace entre les deux correspond aux appareils hors ligne), **Nouveaux appareils**,
  **Appareils par type** (une bande ; une portion ou sa légende ouvre Appareils avec ce type, et **appareils OT** ouvre la page
  OT), **Trafic** (reçu et envoyé hors du réseau ; nécessite `--flows`) et **Alertes déclenchées**, puis **Appareils les
  plus actifs** et **Posture**. Les appareils les plus actifs sont des totaux depuis le début de la référence de trafic propre à chaque appareil, pas sur une période (survolez une
  barre pour le début propre à cet appareil) ; la passerelle et cet hôte de surveillance sont automatiquement exclus, et **×** masque
  un appareil pour tout le monde. La posture porte toujours sur 30 jours.

Un graphique temporel est un seul contrôle : pointez dessus, touchez-le, ou atteignez-le avec **Tab** et choisissez une heure avec **←**, **→**, **Début**
et **Fin**. La ligne sous le graphique indique cette heure, sa valeur et ce qu’un clic ouvre. Une barre de **Nouveaux appareils** ouvre
Appareils réduit aux appareils vus pour la première fois à ce moment, et une barre d’**Alertes déclenchées** ouvre la page Alertes réduite aux alertes levées
alors (chacune avec une pastille qui le dit ; un clic de souris l’ouvre aussitôt, un toucher affiche d’abord la ligne avec son lien, **Entrée**
l’ouvre depuis le clavier). Les barres de ces deux graphiques sont comptées à partir des heures de première apparition des appareils et des heures
propres des alertes, de la même façon que les listes sont découpées ; une barre et sa liste indiquent donc le même nombre. **Afficher sous forme de liste** sous eux liste
chaque heure qui n’est pas vide. Un point passé d’**Appareils en ligne** et une barre de **Trafic** n’ouvrent rien et disent pourquoi :
seuls les comptages sont conservés pour une heure passée, pas quels appareils étaient en ligne ni quel appareil a envoyé les octets (les appareils les plus actifs
montrent les appareils).

Les parties des Tendances sont lues quand elles arrivent près de l’écran, et de nouveau au plus une fois par minute tant qu’elles y sont et que
l’onglet du navigateur n’est pas masqué (une autre période ou un autre site est lu aussitôt) ; le résumé de l’IA est lu au plus une fois par
minute aussi. Les chiffres et À vérifier suivent l’actualisation habituelle de la console. Une partie qui n’a pas pu être lue le dit,
avec **Réessayer**, et garde ce qu’elle montrait auparavant : elle n’est jamais montrée comme vide ni comme désactivée.

![Appareils les plus actifs](../../docs/img/top-talkers.png)

Les chiffres et les listes sont tirés de l’état que la console possède déjà ; les Tendances ne coûtent leurs propres requêtes que lorsque vous
faites défiler jusqu’à elles. Tous les autres onglets restent à un clic dans la barre latérale.

## Tableaux : les colonnes

Chaque tableau de quatre colonnes ou plus a un bouton **Colonnes** au-dessus. **Cochez** les colonnes que vous voulez voir,
**déplacez**-les avec les flèches (ou en faisant glisser un titre sur un autre), et **redimensionnez**-en une en faisant glisser le bord droit
de son titre (une fine ligne apparaît à cet endroit quand le pointeur est sur le titre ; double-cliquez sur le bord pour ajuster la colonne à son contenu, ou utilisez les flèches gauche et droite dessus). **Réinitialiser les colonnes** remet tout en place.
Votre choix est gardé **dans ce navigateur uniquement**, par tableau : il ne change pas ce que les autres voient, et l’effacement des
données du site dans le navigateur le réinitialise. Le tri par un titre fonctionne comme avant, et la mise en page reste pendant les mises à jour des listes.

Une liste ne défile jamais horizontalement (la page [Trafic](traffic.md) est la seule exception, voulue) : quand les colonnes choisies ne tiennent pas dans la largeur de l’écran, les moins importantes
sont omises en premier (sur Appareils : supposition de système, type, MAC, ports ouverts, emplacement, dernière apparition, fabricant et risque, puis IP) et une
ligne sous la liste les nomme ; sur un écran plus large, elles reviennent. Les colonnes que vous avez redimensionnées à la main sont gardées comme vous les avez réglées.

## Appareils

![Appareils](../../docs/img/devices.png)

Tous les appareils trouvés. Colonnes : point de présence en ligne, score de risque, IP, MAC, fabricant, nom (avec son icône), type, emplacement,
système d’exploitation supposé, ports ouverts, dernière apparition. Cliquez sur un en-tête pour trier ; tapez dans la zone de filtre pour chercher des IP, des MAC,
des noms, des responsables, des numéros de série, des étiquettes et plus encore. Un appareil avec plusieurs adresses affiche les autres sur une deuxième ligne
sous son IP (coupées pour tenir ; pointez dessus pour toutes les lire).

* **Regrouper par** (type, emplacement ou responsable) découpe la liste en sections, chacune avec son compte ; un appareil sans rien de
  saisi pour le champ se retrouve dans un groupe « non renseigné » à la fin. Le tri fonctionne toujours à l’intérieur de chaque groupe.
* **Filtres** combine plusieurs conditions à la fois (type **et** emplacement **et** fabricant **et** responsable **et** une
  sous-chaîne de la supposition de système d’exploitation) : un badge sur le bouton indique combien sont définies ; **Effacer les filtres** les réinitialise.
* **en ligne uniquement** masque les appareils silencieux ; **à examiner** montre la [file d’examen](asset-management.md#la-file-dexamen). Les deux, ainsi que **Géré
  par aucun outil** ci-dessous, se trouvent dans le volet **Filtres**, de sorte que la rangée de contrôles tient sur une ligne à partir de 1280 px de large ; le badge sur **Filtres** les compte avec les autres conditions.
* **Géré par aucun outil** répond à la question *qu’y a-t-il sur mon réseau que rien ne gère ?* à partir de ce que DENIS sait déjà : les
  appareils qu’aucun outil de gestion, d’annuaire, d’analyse ou de protection des postes ne rapporte, et qu’aucun commutateur ni connecteur que DENIS lit ne rapporte. Il dit
  *Impossible à dire* là où un outil n’a pas pu être interrogé, et ne qualifie jamais un tel appareil de géré ou non géré
  ([détails](coverage.md#géré-par-aucun-outil)).

![Géré par aucun outil](../../docs/img/not-managed.png)

* **Exporter en CSV** et **Importer un CSV** sont des boutons côte à côte ; **+ Ajouter un appareil** en ajoute un à la main.

Le regroupement et les filtres sont propres à chaque navigateur, comme les colonnes du tableau ; ils réduisent ce qui est affiché, pas ce qui est exporté (**Exporter en
CSV** exporte toujours tous les appareils).

**Appareils prévus** (4.8.0). Un appareil commandé mais pas encore sur le réseau est un *appareil prévu*, un enregistrement à part,
distinct du registre. La vue Prévu a son propre en-tête (le compte, et **+ Ajouter un appareil prévu**, **Importer un CSV…**, **Modèle CSV** et **Exporter en CSV** à droite) ; le premier contrôle de
la rangée en dessous est un commutateur de deux boutons, **Sur le réseau** et **Prévu** ; la vue Prévu les liste par état ou par date prévue, et le tableau des appareils n’en liste jamais. Les adresses sont `#assets`,
`#assets/planned`, `#assets/planned/arrivals` et `#assets/planned/import`. Détails : [Gestion des actifs](asset-management.md#appareils-prévus).

Le **score de risque** (0–100) est expliqué facteur par facteur sur la page de l’appareil : services exposés (Telnet, RDP…),
à quel point l’appareil est identifié, et ses alertes ouvertes. Les appareils que vous notez *critique* pèsent davantage.

### Un appareil

![La grande fenêtre d’un appareil sur les données de démonstration : la section Vue d’ensemble avec la priorité, pourquoi c’est une exposition prioritaire, les constats et les informations sur l’appareil ; les autres sections sont Alertes et incidents, Réseau, Trafic et Historique](../../docs/img/device-detail.png)

Tout ce que DENIS sait : vos données (responsable, numéro de série, garantie…), ce qu’il a *découvert* et les **éléments
derrière chaque supposition** (« Pourquoi cette supposition »), l’historique des IP, les ports ouverts, la **référence de trafic** apprise (destinations,
ports, volume et heures d’activité habituels), ses alertes et l’**historique des modifications** de vos éditions. Un appareil de la
liste des Principales expositions du Tableau de bord reçoit aussi une section **Pourquoi c'est une exposition prioritaire** dans sa Vue d'ensemble, ligne par ligne.

Un clic sur un appareil l’ouvre dans une **grande fenêtre** avec cinq sections à gauche (Vue d'ensemble, Alertes et incidents, Réseau, Trafic, Historique ; Éléments et Sources sont deux cartes à la fin de Vue d'ensemble, ouvertes tant que vous ne les fermez pas ; les cartes sont sur deux colonnes sans trous, Trafic est une colonne ; Trafic et Réseau sont lus à la main jusqu’à ce que vous choisissiez un intervalle d’actualisation automatique, le même menu que sur la page Trafic) ; Échap ou **×** la ferme, et **Précédent** et **Suivant** (touches **K** et **J**) parcourent la liste d’où elle a été ouverte. L’icône au début d’une ligne (ou Maj avec un clic) affiche à la place une **barre latérale rapide** plus étroite à côté de la liste ; appuyez de nouveau pour la fermer. Les actions rarement utilisées (le même appareil que…, séparation, annulation de fusion, Supprimer) sont sous **Plus**. Sur un téléphone, un toucher ouvre la fenêtre en plein écran. Détails : [Ouvrir un appareil](asset-management.md#ouvrir-un-appareil).

La section **Historique** est une liste unique de tout ce que DENIS sait de l’appareil, le plus récent d’abord : ses adresses, les ports de commutateur
et les VLAN sur lesquels il a été vu, les premiers contacts, les alertes, les incidents et ce qui lui a été fait. Choisissez un groupe ou une période pour la réduire ;
rien n’est stocké pour elle, elle est lue dans ce que DENIS conserve déjà ([détails](asset-management.md#la-section-historique)). La
zone de recherche répond aussi à *qui avait cette adresse à ce moment-là* : tapez `10.0.20.15 @ 2026-10-21 14:02`.

![La section Historique de la grande fenêtre d’un appareil : les adresses, contacts, alertes, incidents et réponses de l’appareil par ordre chronologique, avec des filtres au-dessus de la liste](../../docs/img/device-timeline.png)

### Modifier un appareil

![Modifier un appareil](../../docs/img/edit-asset.png)

Nom, icône, type d’appareil, statut, criticité, responsable, service, emplacement, zone, niveau Purdue, numéro d’inventaire, numéro
de série, modèle, fournisseur, dates d’achat et de garantie, étiquettes et vos propres champs personnalisés. **Suspendre les notifications
jusqu'au** arrête les alertes par messagerie/e-mail concernant ce seul appareil jusqu’à une date (pour un banc d’essai ou des travaux planifiés) ; les alertes
s’affichent toujours dans la console. L’enregistrement marque l’appareil comme examiné. La découverte n’écrase jamais ce que vous avez saisi.

La ligne de l’icône montre l’icône actuelle avec **Modifier…** juste à côté ; cela ouvre une fenêtre avec plus de 120 icônes regroupées par sorte et un champ de recherche, et **Automatique** laisse DENIS choisir d’après le type d’appareil. Choisir une icône définit le type d’appareil correspondant ; le type d’appareil est une liste (première entrée : *Automatique (détecté : …)*).

![Choisir une icône](../../docs/img/icon-picker.png)

## Alertes

![La page Alertes sur les données de démonstration : sa propre page dans l’entrée de menu Alertes, avec les alertes ouvertes, leur score, leur type, l’appareil et ce qui s’est passé, et un lien vers l’incident auquel appartient une alerte](../../docs/img/alerts.png)

**Alertes** est la liste de chaque signal ; le nombre à côté dans le menu est celui des alertes ouvertes (non
acquittées, non discrètes ; les anciennes aussi, jusqu’à 1 000, puis la page dit qu’il y en a davantage), en couleur
neutre, car une alerte seule n’appelle pas une personne. L’en-tête de la page dit combien sont ouvertes et combien
d’entre elles appartiennent à un incident, avec un lien vers [Incidents](#incidents). Chaque alerte est **une ligne
sur deux lignes de texte** (54 px) : gravité et score, la phrase unique (avec la pastille *Incident n°N*), puis
l’appareil, le type et l’heure, et **Acquitter** ; les raisons du score sont dans la boîte de dialogue de l’alerte,
pas dans la ligne. *Lignes compactes* (un commutateur de la rangée de contrôles, choix gardé par personne) en fait une
seule ligne de 36 px. Le tri est un menu de la rangée de contrôles (ordre de priorité, plus récente, score le plus
élevé, type, appareil, ce qui s’est passé). Une ligne qui appartient à un incident porte une pastille *Incident n°N*
qui l’ouvre ; **Uniquement les alertes hors incident** masque ces lignes. Les réponses en attente et les questions
d’Autopilot apparaissent dans des cartes en haut de cette page.

Des choses qui ont changé, notées de 0 à 100 (élevé ≥ 70, moyen ≥ 50, faible ≥ 30 ; sous le score minimum, un événement est seulement
journalisé). Cliquez sur une alerte pour toute l’histoire :

![Une alerte](../../docs/img/alert-dialog.png)

le nom de la règle comme titre, la phrase unique, les faits (appareil, cible, ce qui a été vu, à quelle fréquence auparavant), trois lignes
de conseils (*Si c'est réel*, *Normal si*, *Étape suivante*), et des sections fermées pour *Investiguer*, *Score et détails de la règle*
et *Notifications* ([la mise en page](alerting.md#la-boîte-de-dialogue-dalerte)). **Acquitter** une alerte quand elle est traitée,
avec un motif facultatif (résolu / faux positif / comportement attendu) ; les alertes acquittées ne comptent plus
dans le score de risque d’un appareil. Cochez plusieurs lignes pour les acquitter ensemble, ou **Tout acquitter**. Le même
type d’alerte répété pour le même appareil est replié en une ligne (« ×12, récurrent depuis… ») qui se déploie au clic.
**Plus → Rendre cette règle muette pour cet appareil…** (administrateurs ; *Ne plus jamais alerter pour ceci* avant la 4.6.0) arrête cette règle
pour cet appareil sans passer par la page Règles ; les alertes ultérieures ne sont pas enregistrées, pendant la durée que vous choisissez.
**C'est normal…** (éditeurs et administrateurs) ferme l’alerte comme comportement attendu et tient les alertes ultérieures semblables
hors de la liste des alertes pendant la durée que vous choisissez (90 jours par défaut), pour cette règle sur cet appareil, pour cet appareil et
cette destination, ou pour tout ce qui est ordinaire sur l’appareil. Rien n’est supprimé : les alertes discrètes sont toujours stockées et comptées,
et un administrateur retire l’exception sous *Règles → Masquées par « C'est normal »*
([détails](detection-rules.md#cest-normal-et-lutilité-de-chaque-règle)).

![C’est normal](../../docs/img/this-is-normal.png)

Avec un fournisseur d’IA configuré, **Demander l'avis de l'IA** apparaît dans la boîte de dialogue (*Évaluer et expliquer avec l’IA* avant la
4.6.0) : un clic donne l’estimation du risque et la classification propres à l’IA, son raisonnement et ce qu’elle suggère de vérifier, plus,
pour les alertes sur un écart par rapport à la référence propre d’un appareil, une explication du changement de comportement. La réponse est un panneau fermé
dont l’en-tête dit le risque en toutes lettres ; elle ne déplace jamais les faits. Les conseils propres à DENIS disent ce que signifie l’alerte et ce qui
arrive si on l’ignore ; les versions de l’IA de ces deux points ne sont donc pas affichées. On dit à l’IA de quel genre est chaque adresse de
l’alerte (cet appareil, privée et dans un réseau surveillé ou non, ou publique), pour qu’elle ne qualifie pas une adresse privée d’externe.
Les éditeurs peuvent continuer à parler de l’alerte sous cette réponse (*Poser une question sur cette alerte…*, jusqu’à six questions par fil) : choisissez une
question suggérée ou saisissez-en une, et ajoutez **Ce que je sais**, un fait que vous seul possédez, comme « le téléphone s’est éteint juste après
cela », qui est envoyé avec la question comme affirmation non vérifiée et ne change jamais la gravité ni le score propres de DENIS.
**Ce qui sera envoyé** montre le texte exact avant qu’il ne parte. La conversation n’est pas conservée quand vous fermez l’alerte ;
cochez *Conserver aussi ceci comme note sur l'alerte* (ou utilisez *Enregistrer la note seulement*) pour placer votre note sous *Historique*, où
toute personne qui peut voir l’alerte la lit. **Poursuivre dans « Interroger DENIS »** emporte l’alerte vers le panneau Interroger DENIS.
**CSV des alertes** (un bouton, à côté d’*afficher les acquittées*) exporte la liste. Une barre d’**Alertes déclenchées** sur le Tableau de bord ouvre
la page Alertes réduite aux alertes levées pendant ce temps, les acquittées affichées aussi, avec une pastille **Déclenchées {from} – {to}**
(**×** l’efface) ; l’adresse est `#alerts/time/<since>-<until>` (secondes Unix, la fin non incluse), et une heure
plus ancienne que les alertes détenues par la console est lue sur le serveur.

La boîte de dialogue d’une alerte appartenant à un incident commence par **Fait partie de l'incident n°N : titre
(état).** et un lien **Ouvrir l'incident**. **Afficher ces N alertes dans la liste des alertes** dans un incident
(adresse `#alerts/incident/<id>`) réduit la liste aux alertes de cet incident, les acquittées affichées aussi, avec
une pastille **Incident n°N** (**×** l’efface). Les adresses `#alerts/<id>` et `#incidents/<id>` sont des formes
courtes de `#alert/<id>` et `#incident/<id>` ; toute adresse qui fonctionnait auparavant fonctionne toujours. Une
alerte qui n’est pas dans la liste chargée est cherchée parmi les 10 000 plus récentes ; quand elle n’y est pas
trouvée, un message le dit (4.10.1).

**Investiguer**, une section repliable de la même boîte de dialogue, montre l’alerte dans son contexte : les autres événements de l’appareil une
heure de part et d’autre, ce que DENIS a enregistré entre l’appareil et l’autre partie de l’alerte, quels autres appareils ont contacté
cette même partie, et l’incident auquel elle appartient. Le trafic entre deux de vos propres appareils n’y apparaît qu’avec le
trafic est-ouest activé (Réglages → Capture → Interface réseau ; désactivé par défaut). Chaque ligne de relation dit qui a ouvert
la connexion (**Ouverte par** : cet appareil, l’autre côté ou inconnu, confirmé ou supposé, avec une infobulle), et sa
flèche suit cela, ou pointe dans les deux sens quand c’est inconnu. Voir
[Relations](concepts.md#relations-et-la-section-investiguer).

Une alerte pour une **connexion depuis Internet** (`inbound_from_public`) a sa propre section dans la boîte de dialogue avec les
éléments par source : adresse, nom, pays, réseau, marque de liste de menaces, service et port, tentatives et négociations
abouties, première et dernière observation, octets dans chaque sens et les autres appareils atteints. Les administrateurs peuvent marquer le port comme
attendu depuis là en un clic ; le réseau source est couvert par **Autoriser ce fournisseur**. Voir
[Règles de détection](detection-rules.md#inbound_from_public--une-adresse-publique-sest-connectée-vers-lintérieur-nécessite---flows).

Toute adresse IP publique que mentionne l’alerte a sa propre section **Contexte réseau** : l’adresse, son pays/ASN/FAI
(ou « privée »/« boucle locale »/etc. pour une adresse qui n’est pas publique), le nom d’hôte DNS inversé et, en cliquant dessus, un panneau de
détail complet avec les coordonnées, le type de connexion et la base GeoIP qui a répondu. Voir
[Enrichissement IP](#enrichissement-ip) ci-dessous pour l’origine de ces données et leur configuration. La même section
apparaît sur la page Événements (boîte de dialogue identique) et, pour l’historique d’une adresse, sur le panneau d’un appareil.

## Incidents

![La page Incidents, avec un incident ouvert : son état, la chronologie de ses alertes, les appareils concernés et les boutons pour l’acquitter ou le résoudre](../../docs/img/incidents.png)

**Incidents** a sa propre page dans le menu, juste après Alertes (le nombre rouge dessus compte les incidents ouverts qui demandent une
personne : *Agir maintenant* ou *Examiner aujourd'hui*). Les alertes liées sont regroupées en un incident avec sa propre priorité (*Agir maintenant* /
*Examiner aujourd'hui* / *Examiner* / *Peut attendre*) ; un appareil passant par plusieurs stades de difficulté est ainsi une seule ligne à traiter
au lieu de plusieurs éparpillées sur la page [Alertes](#alertes). La ligne du haut dit combien sont ouverts et comment ils se
classent ; les boutons en dessous (*Ouvrir*, *Acquitté*, *Résolu*, *Toutes*, chacun avec son compte, une liste sur un téléphone) choisissent lesquels
lister. Une alerte qui reste seule reste simplement sur Alertes : les incidents n’y cachent ni ne remplacent jamais rien. Une
réponse en attente de votre approbation reste sur la page Alertes ; tant qu’il y en a une, une ligne sur Incidents le dit et renvoie
vers elle. Cliquez sur un incident pour sa chronologie, les appareils concernés, les constats sur ces appareils et, avec un fournisseur d’IA
configuré, **Évaluer les conséquences avec l'IA** ; sous la chronologie, **Afficher ces N alertes dans la liste des alertes** ouvre Alertes
réduite à cet incident (`#alerts/incident/<id>`). Un incident se traite en trois étapes (*Ouvrir*, *Acquitté*,
*Résolu*), chacune enregistrée avec qui et quand ; **Résoudre…** demande un motif, et rien de ce que vous faites à un incident ne ferme jamais
un constat. Détails complets, dont ce qui déclenche le regroupement et comment les incidents parviennent à vos canaux de notification, dans
[Incidents](incidents.md).

## Constats

![Constats](../../docs/img/findings.png)

La page commence par les constats (les 30 premiers, puis **Afficher 30 de plus**), puis les **Éléments de travail**, puis les risques acceptés. Le délai après lequel DENIS confirme une
correction comportementale est un lien dans l’en-tête des *Éléments de travail* (administrateurs), pas un réglage de la page.

Chaque constat est une ligne : sa gravité, son titre avec le nombre d’appareils et la date de sa première observation, une ligne d’éléments, et les boutons **Vérifier à nouveau** et
**Accepter ce risque…**. **Détails** ouvre pourquoi il compte, quoi faire, les éléments pour chaque appareil, les pastilles d’appareils et les incidents qui les ont concernés.

Des faiblesses permanentes et des problèmes d’entretien qui restent tant que vous n’avez pas corrigé la cause : Telnet ou RDP ouvert, un appareil
marqué *perdu* encore sur le réseau, des appareils critiques sans responsable, des appareils que personne n’a examinés, des
garanties qui expirent. Les appareils ayant le même problème sont regroupés, chacun avec pourquoi il compte et quoi faire
([liste](detection-rules.md#constats--des-problèmes-persistants-avec-une-solution)).

Les constats sur les versions logicielles (fin de support, plage activement exploitée) listent, par appareil, le produit, la version
lue dans sa bannière et ce que cela signifie ([détails](detection-rules.md#versions-de-logiciels--fin-de-support-et-exploits-connus)).

Chaque constat a deux boutons. **Vérifier à nouveau** (éditeurs et administrateurs) regarde de nouveau : DENIS analyse
les appareils tout de suite et vous dit, appareil par
appareil, si le problème a disparu. **Accepter ce risque…** (administrateurs) enregistre la décision de vivre avec, avec un
motif et, généralement, une date de fin ; l’appareil quitte le constat et apparaît sous **Risques acceptés** ci-dessous, avec qui
l’a accepté et pourquoi ([détails](detection-rules.md#vérifier-une-correction-et-accepter-un-risque)).

![Risques acceptés](../../docs/img/accepted-risks.png)

**Ordre de travail** (4.11.0), la deuxième vue de la page, trie ce qui est ouvert en quatre files : *À corriger
d’abord*, *Vérifier*, *À planifier* et *Correction à confirmer*. Chaque ligne dit pourquoi elle est là où elle est, et
les appareils qu’une seule modification corrigerait sont sur une même ligne ([comment les files sont
décidées](concepts.md#ordre-de-travail)). **Couverture** et **Posture** sont décrites dans [Couverture des contrôles
et historique de la posture](coverage.md).

## Règles

![Règles](../../docs/img/rules.png)

Chaque détection avec ce qu’elle fait, ce qu’il lui faut, si elle est activée, son poids (`0` = désactivée, `2` = deux fois plus forte),
ses seuils et un score minimum propre, plus des **exceptions** (appareils, types d’appareils, étiquettes ou réseaux sur lesquels une règle
reste silencieuse), vos propres **règles IT** (quels appareils peuvent parler à quelles adresses et quels ports) et vos propres
**règles OT**. La page montre IT puis OT ; dans chacune, vos propres règles viennent en premier et les règles intégrées suivent en
groupes thématiques, fermés sauf s’ils ont alerté au cours des 7 derniers jours. Une barre en haut recherche (`/`), filtre et a un seul
menu **+ Nouvelle règle** ; l’interrupteur d’une règle enregistre aussitôt, Plus discret / Normal / Plus fort et les seuils passent par une barre d’enregistrement.
**+ Nouvelle règle IT** et **+ Nouvelle règle OT** ouvrent une boîte de dialogue qui se lit comme une phrase, avec des modèles, un aperçu de ce que la règle aurait fait et une annulation
après l’enregistrement ([détails](detection-rules.md#vos-propres-règles--règles-it-et-règles-ot)). Tout le monde peut lire la page ;
les administrateurs la modifient. Les modifications s’appliquent
en quelques secondes, survivent aux redémarrages et sont écrites dans le journal d’audit ([détails](detection-rules.md)). Les administrateurs
y trouvent aussi **Continuer le mode apprentissage** et **Oublier toutes les données de référence apprises**, et peuvent exporter les réglages
des règles dans un fichier et les importer ailleurs.

Deux autres sections se trouvent au-dessus de la liste. **Masquées par « C'est normal »** liste ce que le bouton ci-dessus a gardé discret, avec un moyen de
reprendre chaque exception. **Utilité de chaque règle** compte, par règle, combien d’alertes elle a levées et ce qu’elles sont devenues
(traitées, marquées normales, fermées automatiquement, ayant donné lieu à une action, encore ouvertes après une semaine), sur 30 ou 90 jours, avec un CSV ; elle ne fait que
compter, rien ne quitte le système, et une règle dont les alertes donnent rarement lieu à une action reçoit une suggestion pour la rendre plus discrète
([détails](detection-rules.md#cest-normal-et-lutilité-de-chaque-règle)). L’encadré **Protection des performances** en haut dit
ce que DENIS fait quand une règle met la détection en retard : mettre cette règle en pause et le dire (par défaut pour vos propres règles IT et les
règles intégrées les plus récentes), ou la laisser tourner ; les règles industrielles ne font l’objet que d’un avertissement sauf si vous choisissez autrement
([détails](detection-rules.md#quand-la-détection-est-surchargée)).

![Utilité de chaque règle](../../docs/img/rule-outcomes.png)

La page a une seconde vue, **Exceptions, risques acceptés et référence** (une sous-entrée du menu) : chaque endroit où l’on a
demandé à une règle ou à un constat de se taire, et chaque destination de référence apprise, regroupés par appareil dans
une seule liste consultable. Retirer quelque chose ici a exactement le même effet que le retirer à l’endroit où il a été ajouté.

## Conformité

![Conformité](../../docs/img/compliance.png)

Le degré de complétude de votre registre (examiné, typé, attribué, noté, niveaux Purdue) et la correspondance des capacités de DENIS
avec les contrôles de **CIS Controls v8**, **NIST CSF 2.0**, **IEC 62443-3-3**, **NIST SP 800-82** (à travers ses contrôles NIST
SP 800-53), **ISO/IEC 27001:2022 Annexe A**, **NIS2 article 21**, **DORA**, **PCI DSS v4.0**, la
**HIPAA Security Rule**, **SOC 2** (Trust Services Criteria) et **CMMC 2.0** (à travers NIST SP 800-171) : lesquels sont
en place, partiellement ou pas encore, et pourquoi. C’est un élément de preuve pour votre propre évaluation, pas une certification. Imprimez la page
pour la conserver. Depuis la 4.5, les contrôles de surveillance ne comptent comme en place que lorsque le détecteur tourne réellement (quand il
n’a pas effectué sa vérification régulière récemment, ils disent *partiellement*, avec la raison). Un contrôle sans éléments permettant de le juger
dit **non évalué** avec la raison, jamais *en place* : sur une console qui n’a encore vu aucun appareil (aucune capture en cours
et aucun site n’ayant livré de données), tout contrôle qui repose sur ce qui est vu, ainsi que la segmentation quand il n’y a aucun appareil
industriel et aucune zone ou politique à juger (elle disait *en place* avant la 4.5). Les contrôles qui reposent sur des réglages (le journal
d’audit, la deuxième étape de connexion, la livraison des alertes) gardent leur statut. Une mesure sans rien à compter affiche *n/a* au lieu de
100 %. Les titres de groupe comptent les contrôles *en place* parmi les contrôles évalués et nomment à part ceux non évalués. Le même
statut se trouve dans l’API (`not_applicable`, et `not_applicable: true` sur une mesure) et dans les rapports enregistrés.

## Réseau

*Réseau* est un groupe du menu de gauche avec neuf pages : **Carte**, **Équipements**, **Adresses**, **Contrôles de
service**, **Connexions**, **Messages de journal**, **Modifications de configuration**, **Réponse** et **Configuration
du réseau** ([Contrôles de service](service-checks.md), [comptabilité RADIUS](radius-accounting.md) et [Modifications
de configuration](config-changes.md) en décrivent trois).

**Carte** dessine vos équipements (commutateurs, pare-feu, routeurs, points d’accès, contrôleurs) avec les câbles entre eux, le côté
Internet en haut, et les appareils sous chaque port de commutateur ou point d’accès ; à partir de 40 appareils sur un site, ils sont regroupés en une boîte que vous pouvez ouvrir.
Déplacez et zoomez avec la souris, un pincement sur le pavé tactile ou les boutons +/- ; **Ajuster** montre tout ; faites glisser une boîte pour la placer ; **Masquer de la carte**
retire le bruit (rien n’est supprimé) ; la recherche, les filtres et une mini-carte gardent un grand site utilisable ; **Plein écran** donne à la carte toute la
fenêtre. Cliquez sur une boîte pour ses détails, ses ports et les actions que vous pouvez effectuer dessus. Chaque câble dit comment DENIS le connaît : confirmé (l’équipement
l’annonce par LLDP ou CDP), une meilleure estimation d’après les tables d’acheminement, ou défini à la main ([détails](switches.md)).
Les administrateurs enregistrent la disposition pour tout le monde (elle s’enregistre toute seule) ; tous les autres peuvent réorganiser la carte pour leur propre vue.
Une recherche montre un appareil d’un groupe fermé ou d’une boîte masquée seulement pour l’instant : la disposition enregistrée ne change pas.
L’image montre un réseau d’exemple généré avec ses groupes : la boîte *18 clients Wi-Fi* est sélectionnée, sous le point
d’accès sur lequel ils sont, et le panneau latéral les liste.

![La carte du réseau, avec un groupe de clients Wi-Fi sous leur point d’accès](../../docs/img/network-map.png)

Au clavier, atteignez une boîte avec Tab et appuyez sur Entrée pour la sélectionner, puis les flèches la déplacent de 10 px (avec Maj : 50). Sur un écran tactile, un doigt fait défiler (ou fait glisser une boîte) et deux doigts pincent pour zoomer. Avec plus de 1 500 appareils ouverts en même temps, les appareils sont dessinés sur un canevas sous la carte pour rester rapide ; on peut toujours cliquer dessus, les faire glisser et les déplacer avec les flèches, mais un appareil dessiné ainsi n’a pas d’infobulle et n’est pas dans l’ordre de tabulation du clavier (utilisez la zone de recherche).

**Équipements** est un tableau : chaque commutateur que DENIS lit et chaque pare-feu, contrôleur ou plateforme cloud par lequel il agit, avec son état
en toutes lettres, quand il a été lu pour la dernière fois et ce que DENIS peut en faire. Ouvrez une ligne pour les ports sous forme de grille ; une ligne de contrôleur (UniFi, Meraki)
s’ouvre sur les points d’accès et commutateurs qu’il gère, en lecture seule, avec le nombre de clients que chacun porte. L’étiquette *Expérimental* marque un
produit à travers lequel DENIS ne peut pas encore agir sans les réglages de labo ([ce qui a été
vérifié](nac/validation.md)). Un administrateur de toute l’installation peut y conserver, chiffrés, les fichiers de
configuration d’un équipement (**Fichiers de configuration…**, 4.11.0 ; [détails](config-files.md)).

![Équipements](../../docs/img/equipment.png)

**Adresses** liste vos réseaux surveillés avec combien de leurs adresses un appareil a été vu au cours des 7, 30, 90 ou 365 derniers jours, combien
sont sans trace, et où DENIS ne peut pas le dire ; *Afficher les adresses* ouvre la liste d’un réseau
([ce que signifie « sans trace »](asset-management.md#adresses-de-vos-réseaux)).

![Une ligne de contrôleur ouverte : le point d’accès qu’il gère et combien de clients il porte](../../docs/img/network-equipment.png)

**Ajouter un équipement…** commence par le produit : DENIS ne demande alors que ce dont ce produit a besoin, teste la connexion, et dit
ce qu’il peut faire avec (lire les câbles, placer des appareils sur des ports, bloquer, mettre en quarantaine, mettre fin à des sessions). Saisissez un fabricant ou un produit dans
la zone de recherche ou choisissez une carte ; une passerelle que DENIS a déjà vue est suggérée en haut. *N'importe quel commutateur avec SNMP* lit tout commutateur
administrable avec les tables standard ; ses actions sur les ports sont Expérimentales. *Je ne sais pas* demande à une adresse ce que c’est (SNMP, sa page
web, LLDP) ; sur une console démarrée en mode passif uniquement, il dit d’avance que la sonde contacte tout de même cette adresse (une action explicite,
consignée dans le journal d’audit, non refusée).

![Ajouter un équipement : choisir le produit](../../docs/img/network-add-equipment.png)

**Configuration du réseau** est la configuration guidée en sept étapes : *Découvrir* (ce que DENIS a déjà trouvé, passivement), *Confirmer la passerelle*, *Ajouter un équipement*,
*Le même appareil ?* (les interfaces d’une même machine), *Câbles dont DENIS n'est pas sûr*, *Identifiants d'écriture* et *Essai à blanc*. Chaque étape peut être
reprise plus tard. Un connecteur dont le test n’a pas pu l’essayer réellement (*Non testable avant une vraie action*) laisse *Identifiants
d'écriture* en attente de vous : DENIS ne peut pas encore agir à travers lui. Rien n’est écrit sur l’équipement avant que vous n’appuyiez sur un bouton qui lui est propre, et l’essai à blanc ne fait que demander ce qui est possible.

![La configuration en sept étapes](../../docs/img/network-setup.png)

**Réponse** commence par une bande : si l’application des mesures est activée, la limite horaire, ce que votre compte peut faire et si les actions expérimentales
sont autorisées. En dessous se trouvent toutes les réponses en vigueur (*Actuellement bloqué par DENIS*, avec **Lever**, **Prolonger** et **Détails**), les
réponses en attente de votre approbation et les appareils auxquels ne jamais toucher ([Application](enforcement.md)). L’image utilise des données
de substitution, car une console de démonstration n’active jamais l’application.

![Réseau → Réponse : la bande, les réponses en vigueur et les appareils auxquels ne jamais toucher](../../docs/img/network-response.png)

## Zones

Comment votre réseau est censé être découpé, et si le trafic s’y tient ([Zones et stratégies](segmentation.md)). Toute personne
ayant accès à la console peut regarder ; les administrateurs créent et modifient. Trois vues :

* **Matrice** (par défaut) : chaque paire de zones avec ce qui est passé entre elles dans la fenêtre choisie (dernier jour, 7 jours ou
  30 jours) : une violation, du trafic non examiné, autorisé, ou rien vu. Cliquez sur une case pour ce qu’il y a derrière et, en tant
  qu’administrateur, pour autoriser ou interdire cette paire.
* **Zones** : les groupes d’appareils nommés, avec leur niveau de confiance, leurs valeurs par défaut en entrée et en sortie et combien d’appareils
  chacun contient ; *Ajouter une zone…* (administrateurs).
* **Politiques** : les politiques de zone et les listes d’autorisation, et vos règles IT et OT qui utilisent une zone, chacune avec son historique.

Rien ici ne bloque quoi que ce soit de lui-même. Une politique ne peut alimenter le blocage que lorsqu’un administrateur la marque aussi pour
l’application automatique, qui est expérimentale et désactivée par défaut ([Application, automatisation](enforcement.md#automatisation)).

## OT

![OT](../../docs/img/ot.png)

Pour les réseaux industriels ([guide OT](ot-guide.md)) : les appareils industriels avec leur niveau Purdue, leur zone et les
protocoles qu’ils parlent (S = répond aux requêtes, C = les envoie), la **matrice de communications** (qui parle à qui par
Modbus, S7, EtherNet/IP, DNP3, BACnet, OPC UA, IEC 104, avec les comptages de lectures, d’écritures et de commandes de contrôle), et
les fonctions que chaque chemin utilise (**Commandes vues** : cliquez sur l’une d’elles pour être prévenu chaque fois qu’elle est envoyée) et les alertes OT ouvertes.
Filtrez sur *écritures / commandes de contrôle uniquement* pour voir qui peut modifier un processus.
Sous la matrice, *Fichier d'ingénierie (IEC 61850 SCL)* importe le fichier SCL d’un poste (administrateurs) et montre quels éditeurs et serveurs
observés y figurent et quels IED prévus par l’ingénierie n’ont pas été vus ([guide OT](ot-guide.md#import-scl-fichier-dingénierie-iec-61850)).

## Logiciels

Chaque produit et version que DENIS a lu dans une bannière de service (SSH, HTTP, FTP, SMTP, MySQL/MariaDB), regroupés par
logiciel et non par appareil, avec un état par ligne : activement exploité, fin du support, fin du support proche, ou
aucun problème connu : les mêmes données que vérifie la page Constats, vues à l’échelle de tout le parc. Cliquez sur un nombre d’appareils pour voir quels
appareils exécutent cette version.

## Services d’IA

Une page du groupe *Gouvernance*, juste après *Logiciels* (4.8.0 ; les adresses sont `#ai-services` et
`#ai-services/<service id>`, qui ouvre un service déplié). Tout lecteur peut l’ouvrir. Elle répond à la question *quels services d’IA les
appareils de mon réseau utilisent-ils, et qu’ai-je décidé pour chacun ?* Ce n’est pas une fonction d’étiquette : c’est un enregistrement sur activation, comme le
DNS passif, et elle ne porte pas de marque *Expérimental*.

* **Une ligne par service d’IA** utilisé pendant la période choisie (7 ou 30 jours) : le service avec son fournisseur et son genre et
  si la ligne de la liste est *documentée* ou une *meilleure estimation*, **Votre décision**, le nombre d’appareils, d’utilisateurs, de sites, les première
  et dernière observations, les jours d’utilisation (une bande de jours avec sa phrase) et les octets envoyés et reçus. Les octets sont marqués
  d’un **≈** : ils sont comptés d’après l’adresse qu’un appareil a recherchée ; c’est donc une meilleure estimation, et la page dit *non compté*
  tant que le suivi des connexions est désactivé. Cliquez sur le nom d’un service pour déplier les appareils qui l’ont utilisé, avec leur site, service,
  type, jours, octets et la façon dont DENIS les a vus (réponse DNS ou nom de serveur TLS), et un lien qui ouvre la fenêtre de l’appareil.
* **Votre décision** est *Autorisé*, *Non autorisé* ou *Non examiné*, chacune avec une marque, le mot et une forme de bordure, jamais la couleur
  seule. Un administrateur de toute l’installation la change dans la ligne (elle est enregistrée aussitôt, un avis propose **Annuler** ; avec un
  site choisi, il change la décision propre à ce site, et *Comme partout* la retire) ; les autres la voient. Une décision
  change les alertes, pas le trafic : rien n’est bloqué. La page fonctionne pour les décisions même quand l’aperçu est désactivé.
* **Filtres** : recherche (service ou fournisseur), la période, le site, le service, le type d’appareil et la décision.
  **Exporter en CSV** donne une ligne par appareil, service et jour ([API](api.md)).
* **Noms partagés (peuvent inclure de l'IA)** et **Dans la liste, non vus pendant cette période** sont des listes repliées sous le tableau. Les premiers
  sont des noms que Microsoft 365 ou Google partagent avec d’autres services : listés, jamais comptés.
* **Les noms d’utilisateur** ne sont montrés qu’à une personne autorisée par le réglage d’identité (*Réseau → Connexions → Configuration*) ; un jeton d’API et un
  technicien MSP ne les voient jamais, et aucun rapport n’en contient.
* **Ce qu’elle ne peut pas voir**, dans chaque état de la page : DENIS voit qu’un appareil a parlé à un service d’IA, jamais ce qui a été dit ;
  un appareil qui cache les noms qu’il recherche (DNS sur HTTPS, Encrypted Client Hello, un VPN) est manquant, pas à zéro ; la partie IA
  d’une suite, et un assistant à l’intérieur d’une application, ne produisent pas de trafic distinct ; la liste est courte et sourcée, pas complète.

Dans la **fenêtre de l’appareil**, tant que l’aperçu est activé, Vue d'ensemble porte la ligne **Services d'IA** (jusqu’à trois, par exemple « ChatGPT
(quotidien), API Anthropic (3 jours) », chacun un lien vers sa ligne ici, puis « et 2 de plus ») et Trafic porte la carte **Services d'IA** : par
service, votre décision, les jours, les heures de la journée en mots (avec une bande à côté, jamais la couleur seule), les octets avec **≈**
(une meilleure estimation), comment DENIS l’a vu et un lien vers l’alerte ouverte quand 20 Mo ou plus ont été envoyés en un jour. Quand il est désactivé, Vue d'ensemble dit
« non enregistré (l’aperçu de l’usage de l’IA est désactivé) » avec un lien vers *Réglages → Données*, et Trafic ne montre rien. Un appareil qui a répondu comme un
serveur d’IA (Ollama, par exemple) a aussi la carte **Serveur d'IA sur cet appareil** dans Vue d'ensemble : le service, **✓ confirmé par sa
réponse** ou **≈ (supposition d’après le port)** et, quand Internet l’a atteint, le constat issu de l’alerte ouverte avec un lien vers l’alerte (DENIS
ne modifie pas le serveur). Un serveur confirmé est aussi un [constat](detection-rules.md#serveurs-dia-comme-constats)
(4.11.0). Le **Tableau de bord** a une carte **L'IA sur votre réseau** (troisième carte de la dernière rangée)
seulement quand l’aperçu
est activé : combien d’appareils ont utilisé combien de services d’IA cette semaine et, par service, **C'est bon** (administrateurs ; Autorisé pour tout le
réseau, avec **Annuler**), *Vous avez dit que c'est bon*, *Vous avez dit non* ou *Pas encore décidé*, et **Afficher pour** les appareils d’une personne.

L’interrupteur et la durée de conservation des lignes sont dans *Réglages → Données → Aperçu de l'usage de l'IA* (`#settings/data/ai-use`), désactivés par
défaut, avec une boîte de dialogue qui dit clairement qu’il s’agit d’un enregistrement de qui a utilisé quoi et, dans une entreprise, d’une surveillance du personnel.
Rien concernant le trafic d’IA n’a encore été vérifié sur un réseau réel. Pour en savoir plus : [Visibilité de l’IA](ai-visibility.md#laperçu-de-lusage-de-lia).

## Trafic

Une liste de ce à quoi tous les appareils ont parlé, le plus récent d’abord (groupe *Enregistrements*, avant *Événements*) : une relation de connexion par
appareil, adresse distante, transport et port de service, et les noms que les appareils ont recherchés. Filtrez par adresse, plage, port,
transport, direction ou nom ; **Actualiser** ou **Actualisation automatique** ; choisissez et ordonnez les colonnes, et faites glisser le bord d’un titre pour changer la
largeur d’une colonne (un double-clic l’ajuste à son contenu ; c’est la seule liste qui défile horizontalement quand ses colonnes sont plus larges que la fenêtre). Cliquez sur une ligne
(ou appuyez sur Entrée) pour une boîte de dialogue avec chaque champ de l’enregistrement, y compris ceux des colonnes masquées, chacun avec un bouton Copier. Une ligne est une relation, pas
une connexion. Détails et limites : [Trafic](traffic.md).

## Événements

Chaque événement, y compris ceux à faible score qui ne sont jamais devenus des alertes. Utile quand vous vous demandez *« a-t-il remarqué
cela ? »*. Cliquez sur une ligne pour toute l’histoire.

## Santé

![Santé](../../docs/img/health.png)

La page **Santé** (dans le groupe *Gérer*) répond à « DENIS lui-même est-il en bonne forme ? ». Les problèmes viennent d’abord, en mots simples : la
capture ne tourne pas, des paquets sont abandonnés (DENIS trop lent pour le trafic, ou un port miroir transportant plus qu’une
machine ne peut traiter), un balayage du réseau est en retard, le disque qui contient la base de données est presque plein, ou il n’y a pas de
sauvegarde récente, et aussi les problèmes plus discrets où DENIS fonctionne mais où des données manquent : l’analyseur de paquets a planté sur un paquet,
l’horloge d’un agent distant est si fausse que ses enregistrements sont abandonnés, un commutateur n’a pu être lu qu’en partie, des notifications d’alerte
ont été abandonnées ([Exploitation](operations.md#avertissements-de-santé-qui-signalent-des-données-que-vous-ne-voyez-pas)). Le menu indique combien il y a de problèmes. En dessous : version et durée de fonctionnement, taille de la base de données (et quelle part
est de l’espace libre), disque libre, paquets abandonnés, dernier balayage et nombre de lignes que contient chaque table (ce qu’il faut regarder
quand la base de données est plus grosse que prévu). La **Surveillance des connexions Internet** compte les paquets que la capture a ignorés quand une
rafale de balayage depuis Internet a atteint ses limites par fenêtre (zéro en temps normal).

**Ce que DENIS ne peut pas voir** est une section de cette page (ouverte par défaut) : par interface de capture, ce qui est arrivé et ce qui a été perdu ou n’a pas pu
être lu en route, les réseaux et VLAN que DENIS a été chargé de surveiller face à ceux qu’il a réellement vus, et une phrase simple de
conseil pour chaque problème. Chaque ligne dit si c’est *mesuré*, *estimé* ou *non mesurable* ; la page ne prétend jamais tout
voir ([détails](visibility.md)). Les chiffres de l’image sont inventés pour l’exemple. **Règles de détection**, plus bas, montre
ce que coûte chaque détection et quelles règles ont été mises en pause pour lenteur ([détails](operations.md#ce-que-coûte-chaque-règle-de-détection)).

![Ce que DENIS ne peut pas voir](../../docs/img/visibility.png)

La section **Vue d'ensemble** d’un appareil a un interrupteur, **Alerter à chaque connexion depuis Internet**, pour un appareil qui ne doit jamais
être accessible de l’extérieur ; et les **Connexions récentes** (Trafic) montrent, par adresse et service, qui a initié le trafic
(**Ouverte par**) et ce qu’était la connexion, à l’un de trois niveaux de certitude : confirmé par le contenu, déduit du port ou
non déterminé ([détails](connection-protocols.md)).

**Cet ordinateur** (4.8.0, une section de cette page) : les chiffres de la machine sur laquelle DENIS tourne (utilisation du processeur, mémoire, espace d’échange, disques,
interfaces réseau et horloge), lus auprès du système d’exploitation, avec un lien vers *Réglages → Système* où se trouvent l’ordinateur et
son entretien. **Enregistrement facultatif** liste les enregistrements désactivés par défaut, une ligne chacun avec son état et un chiffre
(trafic est-ouest, DNS passif, surveillance des connexions Internet, listes livrées et aperçu de l’usage de l’IA, avec un lien vers le
réglage).

Les sauvegardes elles-mêmes (celle de chaque jour, *Sauvegarder maintenant*, la liste à télécharger ou à supprimer)
sont sous *Réglages → Données → Sauvegardes* ([Exploitation](operations.md#sauvegarde-et-restauration)) ; cette page
montre combien il y en a et l’âge de la plus récente.

## Sites

![Sites](../../docs/img/sites.png)

Le collecteur local et chaque **agent** distant qui rapporte à ce maître (connexions sortantes uniquement). Un
administrateur émet et révoque ici un **jeton par agent**, et peut **supprimer un site** avec chaque
appareil qu’il a rapporté (l’identifiant du site doit être saisi en retour pour confirmer ; depuis la 4.5, le jeton d’agent du site est révoqué avec lui, de sorte que
l’agent en marche ne ramène pas le site à son prochain rapport, sauf si *Conserver le jeton d'agent* est coché). Chaque agent affiche
sa version, **obsolète** quand elle est plus ancienne que le maître, le résultat de sa dernière mise à jour, comment
son dernier rapport a été chiffré (4.11.0) et, pour un administrateur,
un bouton **Mise à jour** (et **Mettre à jour tous les obsolètes** au-dessus du tableau) ; la façon dont les agents sont mis à jour se règle sous *Réglages →
Système → Mises à jour des agents distants* ([Mises à jour](updates.md#mettre-à-jour-les-agents-distants)). Voir
[Déploiement](deployment.md#plusieurs-sites-agents).

## Alertes sortantes (administrateurs)

*Réglages → Notifications.*

![Alertes sortantes](../../docs/img/alerting.png)

Où partent les alertes hors de la console : Slack, Microsoft Teams, Discord, PagerDuty, Pushover, ntfy, e-mail, Jira, ServiceNow et un webhook signé, chacun
avec son propre score minimum, son propre choix de **Livraison** (chaque alerte individuellement, ou regroupées en
[incidents](incidents.md#le-désactiver-et-envoyer-les-incidents-à-lextérieur)), un bouton **Test** et l’état de livraison en direct.
Le **Mode maintenance** fait tout taire de 30 minutes à 7 jours, et **Regrouper les alertes liées en incidents** (activé par
défaut) active ou désactive la corrélation elle-même sur tout le réseau ([détails](alerting.md)).

## Utilisateurs (administrateurs)

![Utilisateurs](../../docs/img/users.png)

Les comptes et les rôles (un *lecteur* lit, un *éditeur* modifie aussi les appareils et acquitte les alertes, un *administrateur* gère aussi
les utilisateurs, les réglages et les règles) et les **jetons d’API** pour les scripts et Grafana.

Les **jetons d’API (4.3)** n’atteignent que les domaines que vous cochez (appareils, alertes, réseau, rapports, métriques, etc.), chacun en *Lecture* ou
*Lire et modifier*, et n’administrent jamais rien. Un jeton expire (90 jours par défaut ; *N'expire jamais* est permis, avec un
avertissement), peut être **restreint** plus tard mais jamais élargi, **renouvelé** (l’ancienne valeur continue de fonctionner pendant un délai de grâce que vous choisissez)
et **révoqué**. *Agit en tant que* permet à un jeton de fonctionner comme un compte de service (un compte lecteur ou éditeur que vous avez créé pour lui), avec l’accès aux sites de ce
compte, de sorte qu’un jeton peut être limité à certains sites. Le jeton lui-même n’est affiché qu’une fois, à sa création ([API](api.md#jetons-dapi-pour-les-scripts-et-les-intégrations)).

![Jetons d’API : le formulaire, et les deux jetons créés à titre d’exemple](../../docs/img/tokens.png)

**Sites** (par utilisateur) ouvre quels sites (le réseau local, ou un agent distant) cette personne peut voir ou modifier :
**accès complet**, **lecture seule** ou **aucun accès**. Rien n’est défini par défaut, ce qui signifie accès complet partout,
comme avant que cela existe ; un administrateur ne restreint un utilisateur qu’en ouvrant ceci et en choisissant autrement.
Utile pour un MSP dont les techniciens ne doivent voir que leurs propres clients, ou pour garder un site sensible complètement hors de la vue
d’un lecteur.

![La console d’un administrateur de site : ni Utilisateurs ni Journal d’audit dans le menu](../../docs/img/site-admin.png)

**Administrateurs de site (4.3).** Un administrateur avec *lecture seule* ou *aucun accès* sur un site quelconque est administrateur de
ses autres sites seulement, marqué *ses sites seulement* dans la liste. Il ne voit et ne modifie que les sites qu’il peut modifier, n’agit
(planifier, appliquer, annuler, prolonger) qu’à travers des commutateurs et connecteurs liés à ces sites et seulement sur un appareil que DENIS connaît
là, peut désactiver l’application des mesures mais pas l’activer, et ne confirme les questions d’identité (liens, suggestions, adresse matérielle
partagée) que pour ses propres lignes. Les utilisateurs, l’audit, les réglages de toute l’installation, les règles, Autopilot, les jonctions et l’ajout ou le
rattachement d’équipements restent aux administrateurs de toute l’installation ; le serveur les refuse (`403`), la console
masque Utilisateurs et Audit. Un site sans entrée pour le compte compte comme accès complet, y compris un site ajouté plus tard (un
nouvel agent) : donnez à un administrateur de site *aucun accès* sur chaque site qu’il ne doit pas gérer, et vérifiez ses entrées chaque fois
qu’un site est ajouté. Au moins un administrateur activé de toute l’installation reste toujours : limiter,
rétrograder ou désactiver le dernier est refusé. Si cet état est atteint malgré tout (une restauration), la page Santé le dit et
`denis user sites-clear <name>` sur le serveur lève les limites de sites d’un compte.

*Mise à jour depuis la 4.2 ou antérieure :* avant la 4.3, l’accès aux sites d’un administrateur ne changeait rien ; à partir du premier démarrage de la 4.3,
un administrateur avec *lecture seule* ou *aucun accès* sur un site est un administrateur de site. La page Santé nomme ces comptes pendant
30 jours (aux administrateurs de toute l’installation ; les autres lecteurs voient combien). Si tous les administrateurs activés
devenaient des administrateurs de site, le plus ancien administrateur garde toute l’installation : ses entrées *lecture seule* et *aucun accès* sont
retirées, et le journal d’audit le montre. Vérifiez la page Utilisateurs après la mise à jour.

## Réglages (administrateurs)

![Réglages → Système sur les données de démonstration : la licence, les mises à jour et la façon dont les agents distants sont mis à jour ; les autres catégories sont dans le sous-menu sous Réglages](../../docs/img/settings.png)

Tout ce qui concerne l’installation et pas les personnes, en douze catégories affichées en sous-menu sous
*Réglages* : Système, Cet ordinateur, Notifications, Connexion et sécurité, Capture, Politique de réponse, Données, Intégrations, Fonctions d'IA, Autopilot,
MSP et Personnalisation. (Avant la 4.9.0, *Cet ordinateur* faisait partie de *Système*, et *MSP* et *Personnalisation* étaient trois catégories nommées *Gestion par un MSP*, *Clients du MSP* et *Image de marque et MSP* ; chaque ancienne adresse ouvre toujours le bon endroit.) Sous *MSP*, *Techniciens* (4.10.0) liste les techniciens du MSP : ajoutez-en un
(son mot de passe n’est affiché qu’une fois), choisissez les clients qu’il peut ouvrir, désactivez-le, donnez-lui un nouveau mot de passe ou retirez ses deuxièmes
étapes ; les modifications qui donnent un accès demandent *Confirmez que c'est bien vous* (votre mot de passe et un code de votre application d’authentification). Au-dessus, *Configurer
ce DENIS comme MSP* (4.10.0, tranche 2) liste ce dont un MSP a besoin, chaque ligne terminée, à faire, demandant votre attention ou ce que DENIS
ne peut pas dire, avec *Tester maintenant* ; en dessous, la liste des clients fonctionne avec votre propre session de console (sans connexion d’opérateur) :
ajoutez un client avec une invitation et regardez-la attendre le client (*En attente du client (encore 23 h)*, les mots erronés
essayés, *Appairé*), donnez l’accès aux techniciens, suspendez, retirez, définissez le domaine du portail et renouvelez la clé de signature.

* **Système** : licence, mises à jour (vérifier, installer maintenant ou plus tard, inclure les préversions, et « Si
  GitHub est injoignable, essayer usedenis.com » ; le résultat de la seconde signature de la version, 4.11.0), la
  façon dont les agents distants sont mis à jour (manuellement par défaut, automatiquement, depuis Internet ou depuis
  ce
  maître), redémarrer / arrêter, et l’assistant de configuration (la page du premier démarrage, que vous pouvez rouvrir ici).
* **Cet ordinateur** : la machine sur laquelle DENIS tourne, **Prendre soin de l'ordinateur** (l’assistant de l’hôte : son interrupteur,
  les mises à jour du système d’exploitation, les redémarrages, les processeurs que DENIS peut utiliser et les tâches de l’hôte ; Expérimental, désactivé par défaut,
  [détails](host-care.md)) et le **paquet de diagnostic** (un fichier créé sur cet ordinateur, après que vous avez vu exactement ce qu’il contient, les adresses étant omises sauf si vous les cochez).
* **Notifications** : les canaux où sont envoyées les alertes ([Alertes sortantes](alerting.md)).
* **Connexion et sécurité** : qui doit utiliser une deuxième étape, la connexion par clé d’accès uniquement, l’authentification unique (OIDC), le certificat
  HTTPS (téléchargez l’autorité de certification locale, ou utilisez le vôtre).
* **Capture** : ce que DENIS voit : les interfaces de découverte et de miroir et l’écouteur des agents (sous *Avancé* : trafic est-ouest,
  DNS passif et Sampled Values IEC 61850, chacun désactivé par défaut), les paquets en double (comptés par défaut), les **Réseaux séparés**
  (ci-dessous), les VLAN surveillés, les réseaux surveillés et le sondage actif, les certificats et pages web, le test
  de stabilité de la connexion, les **Cibles silencieuses** (4.11.0, expérimental, désactivé par défaut ;
  [détails](quiet-targets.md)), l’Intelligence réseau (GeoIP / DNS inversé) et, sous Linux, la carte **Méthode de
  capture et processus** (anneau AF_PACKET ou libpcap, combien de processus de capture par interface et, depuis la
  4.9.0, les cœurs de processeur que les fils de capture peuvent utiliser ; voir
  [Déploiement](deployment.md#moteur-de-capture--lanneau-af_packet-sous-linux) et [Cœurs de processeur pour la
  capture](deployment.md#cœurs-de-processeur-pour-la-capture)). Les commutateurs et connecteurs sont sous *Réseau →
  Équipements*.
* **Politique de réponse** : ce que DENIS peut faire : l’interrupteur qui permet aux administrateurs de bloquer un appareil (désactivé par défaut), sa limite horaire,
  les réglages de labo pour les actions expérimentales et l’automatisation. Ce qui est en vigueur se trouve sous *Réseau → Réponse*
  ([détails](enforcement.md)).
* **Données** : les sauvegardes, leur planification et leur chiffrement avec une phrase secrète (4.11.0 ;
  [détails](operations.md#sauvegarde-et-restauration)), conservation des données, l’**espace pour les enregistrements
  de connexions** et la carte des **lignes de connexion** (l’interrupteur *Enregistrer chaque connexion*, la
  limite de nouveaux enregistrements par seconde, ce qui est enregistré et perdu, *Supprimer toutes les lignes de connexion* ; [détails](operations.md#lignes-de-connexion)), l’**Aperçu de l'usage de l'IA** (4.8.0 : l’interrupteur, désactivé par défaut, avec sa boîte de dialogue sur la surveillance
  du personnel, la durée de conservation des lignes et *Supprimer tous les enregistrements d'usage de l'IA* ; la page
  est *Services d'IA*), les données de versions logicielles (rafraîchissements de fin de support, d’exploitation
  connue et d’EPSS, CVE
  personnalisés), les sources de listes de menaces (les listes de blocage abuse.ch, Spamhaus et nœuds de sortie Tor récupérées automatiquement, chacune planifiable indépendamment, et
  la **clé Auth-Key abuse.ch** gratuite dont ThreatFox a besoin), et les données de démonstration : chargez une entreprise fictive pour explorer, supprimez-la, ou **effacez toutes les données** quand vous êtes prêt
  pour le vrai réseau ([détails](operations.md#données-de-démonstration-et-repartir-de-zéro-effacer-toutes-les-données)).

  ![Réglages → Données → Lignes de connexion : l’interrupteur Enregistrer chaque connexion, la limite de nouveaux enregistrements par seconde et Supprimer toutes les lignes de connexion](../../docs/img/settings-connection-lines.png)
* **Intégrations** : export SIEM / journaux, import CMDB (Entra ID, Intune, Active Directory, Jamf Pro, Azure, AWS,
  GCP) et le scanner de vulnérabilités (Nessus). La **Réception syslog** (4.8.0, Expérimental, désactivée par défaut : DENIS reçoit
  les lignes de journal qu’envoie votre équipement, les liste et les recherche, et alerte sur une rafale signalée d’échecs de connexion ou une
  modification de configuration ; [détails](syslog-input.md)) est sous *Réseau → Messages de journal* depuis la 4.9.0 ; Intégrations garde une ligne qui y renvoie.
* **Fonctions d'IA** (le texte du menu était « IA » avant la 4.8.0 ; l’adresse `#settings/ai` est inchangée) : les fonctions d’IA facultatives avec votre propre
  clé, chacune avec son propre interrupteur, regroupées selon le moment où elles appellent le fournisseur (seulement quand vous cliquez, ou en arrière-plan), et leurs compteurs d’utilisation. Il s’agit de l’IA que DENIS lui-même utilise, et cela dit où trouver
  *Services d'IA*. En dessous se trouve la **carte MCP** (4.8.0, Expérimental) : les assistants qui lisent DENIS par le Model
  Context Protocol, avec son propre interrupteur, la phrase à saisir et le mot de passe ([détails](mcp.md)).
* **Autopilot** (marqué *Expérimental*) : le mode (désactivé par défaut, fantôme, actif), le rapport d’observation, ce qu’il peut faire de
  lui-même, les réponses depuis un téléphone, et le modèle d’IA facultatif ([Autopilot](autopilot.md)).
* **MSP** : appairer cette installation avec un MSP à l’aide d’une invitation, le niveau qu’obtient le
  MSP, la co-approbation, *Ce que le MSP a fait*, *Déconnecter* et *Dissocier* ([Gestion MSP](msp-management.md)) ; sur la console propre d’un MSP, aussi ses clients et comment ils sont configurés.
* **Personnalisation** : nom, logo, couleur, thème et langue par défaut ; la vue MSP.

Les liens directs comme `#settings/tls` ouvrent toujours la bonne catégorie.

**Se repérer dans les Réglages (4.10.0).** Chaque cadre des Réglages est une carte avec un bord visible et un titre ; les colonnes de texte s’arrêtent à
environ 70 caractères et une carte à 880 pixels, de sorte qu’une longue page se lit comme une pile de cartes. Au-dessus des cartes :

* le titre nomme la catégorie dans laquelle vous êtes (*Réglages · Données*) ;
* **Rechercher un paramètre…** cherche dans toutes les catégories à la fois, par les mots des noms de catégorie, des titres de carte et des libellés de champ, dans la langue de
  la console (les accents et les majuscules n’ont pas d’importance ; chaque mot saisi doit être dans le texte). Les flèches et Entrée choisissent un résultat, Échap vide le
  champ ; le résultat ouvre sa catégorie et amène la carte ou le champ à l’écran, mis en évidence pendant deux secondes. Il trouve ce que la page affiche déjà :
  les cartes que DENIS dessine à partir du serveur à l’ouverture de leur catégorie (l’espace des enregistrements de connexions, les listes d’IA, MSP, MCP) sont trouvées par leurs
  titres tant que cette catégorie n’a pas été ouverte une fois, et leurs champs ensuite ;
* **Sur cette page** est une rangée de liens vers les cartes de la catégorie affichée (sur une page d’une seule carte, comme Notifications, vers les parties à l’intérieur).
  Elle n’est pas affichée sur Autopilot, qui a des onglets.

**Autopilot a quatre onglets** : *Mode* (le mode, ce qui vous attend, les classes d’actions et les limites, la liste de contrôle de protection et la configuration guidée),
*Rapport d'observation* (le rapport et le journal des décisions), *Approbation par téléphone* (canaux, téléphone, heures de silence et point quotidien) et *Modèle* (le modèle d’IA
facultatif et ce qui peut quitter cette machine). La ligne d’état, l’avis Expérimental, la pause et le bouton **Désactiver Autopilot** restent au-dessus des onglets
quel que soit l’onglet ouvert. Les adresses sont `#settings/autopilot` (Mode), `#settings/autopilot/report`, `#settings/autopilot/phone` et
`#settings/autopilot/model` ; l’ancienne adresse `#settings/autopilot` ouvre toujours Autopilot.

**Réseaux séparés.** Les interfaces qui voient le même réseau partagent une numérotation de VLAN et une plage d’adresses. Quand un même DENIS surveille
des miroirs de deux usines qui utilisent toutes deux le VLAN 10 et 10.0.0.0/24, donnez ici aux interfaces de la seconde usine un nom de réseau : le
même VLAN et la même adresse sont alors un réseau différent, et non un conflit ([détails](concepts.md#sites-agents-et-le-maître)). Laisser
le nom vide signifie *le même réseau que les autres interfaces du site* ; cela ne relâche jamais un contrôle d’application.

![Réglages → Capture → Réseaux séparés](../../docs/img/settings-capture-networks.png)

**La clé abuse.ch.** La liste ThreatFox (adresses de serveurs de logiciels malveillants et, depuis la 4.3, noms de domaine) et, depuis la 4.4, la liste URLhaus ont besoin d’une Auth-Key gratuite de votre
compte abuse.ch (une seule clé pour les deux). Collez-la sous *Réglages → Données → Sources de listes de menaces* : elle est stockée chiffrée, envoyée uniquement à threatfox-api.abuse.ch et urlhaus-api.abuse.ch,
et plus jamais affichée (le cadre indique seulement si une clé est enregistrée). Sans clé, aucune des deux n’est récupérée, et le cadre le dit.
L’image montre le cadre sans clé.

![Réglages → Données → Sources de listes de menaces : le cadre de la clé abuse.ch sans clé](../../docs/img/settings-abusech.png)

**Vos propres listes.** Sous les sources intégrées, *Réglages → Données → Sources de listes de menaces → Vos propres listes* est l’endroit où un administrateur ajoute
ses propres listes d’adresses, de réseaux, de noms de domaine et d’adresses web : un fichier sur un serveur web, un serveur TAXII 2.1 (chaque collection
que vous cochez devient une liste), un flux MISP, du texte collé ou un fichier téléversé, autant que vous voulez. Chaque liste montre son état, sa dernière récupération,
ses entrées par genre, son action, sa prochaine récupération et sa mémoire, et a **Test** (ne change rien), **Actualiser maintenant**, **Modifier** et **Supprimer** ;
les identifiants sont en écriture seule. La page, les boîtes de dialogue et le coût de chaque interrupteur sont décrits dans [Listes de menaces](threat-lists.md#utiliser-lécran).

## Enrichissement IP

![Intelligence réseau](../../docs/img/network-intelligence.png)

Chaque adresse IP publique que montre la console (Alertes, Événements, les Connexions récentes et l’historique des IP d’un appareil) reçoit un
drapeau, l’organisation de l’AS, l’ASN et le nom d’hôte DNS inversé juste à côté, sans clic supplémentaire. Le drapeau vient d’abord,
avec le nom du pays en infobulle plutôt qu’écrit en toutes lettres ; le nom d’hôte DNS inversé, généralement la partie la
plus longue de loin, est sur sa propre ligne en dessous. Une adresse privée/de boucle locale/de lien local/multicast/réservée n’est
jamais géolocalisée, seulement classée comme telle. Cliquer sur l’adresse elle-même ouvre toujours un panneau de détail complet avec
les coordonnées, le type de connexion et la base GeoIP qui a répondu.

Sous *Réglages* → **Capture** → **Intelligence réseau** :

* **DNS inversé** : activé par défaut (résolveur `1.1.1.1`, secondaire `1.0.0.1`, délai de 2000 ms) : changez le
  ou les résolveurs et le délai, ou désactivez-le complètement.
* **Base de données GeoIP** : **DB-IP Lite** par défaut (gratuite, [CC BY 4.0](https://db-ip.com)), ou pointez vers vos propres
  fichiers `.mmdb` au format MaxMind si vous avez une base sous licence : DENIS n’en distribue jamais pour vous.
  **Mettre à jour automatiquement** est activé par défaut (mensuellement) : DB-IP Lite télécharge et installe de lui-même sa propre version
  actuelle ; une installation neuve n’a donc jamais à attendre que quelqu’un remarque un bouton manuel. Choisissez Quotidien/Hebdomadaire/
  Mensuel, ou désactivez-le pour une mise à jour à la demande uniquement (« Mettre à jour maintenant »). Le fournisseur, la version et la date de dernière mise à jour sont affichés en direct,
  et l’enregistrement des Réglages prend effet immédiatement, sans redémarrage.
* **Cache** : les réponses GeoIP sont conservées 30 jours, les réponses DNS inversées 24 heures, par défaut ; les deux sont réglables.
  La même adresse n’est jamais recherchée deux fois tant que sa réponse en cache est encore fraîche, quel que soit le nombre d’alertes qui la mentionnent.
* Rien de tout cela ne ralentit ni ne bloque jamais la découverte des appareils, les alertes ou le traitement des événements : l’enrichissement se fait
  en arrière-plan, et une page d’alertes montre ce qui est déjà connu au lieu d’attendre une recherche.
* **Recherches anticipées (4.9.0)** : toutes les 5 minutes, DENIS prend les adresses extérieures que vos appareils ont le plus utilisées au cours de la
  dernière heure (au plus 500, celles utilisées par le plus grand nombre d’appareils d’abord) et demande celles qui ne sont pas fraîches dans le cache, de sorte que la
  page Trafic et l’API trouvent le plus souvent le nom, le pays et le propriétaire du réseau déjà là. Seules des adresses publiques sont
  demandées, par la même file, le même résolveur, la même règle de sortie et les mêmes durées de cache que ci-dessus ; avec le DNS inversé désactivé et sans
  base GeoIP, il ne fait rien. Il tourne comme sa propre tâche de fond, jamais sur le chemin de capture (processus de capture,
  voie des flux, détecteur). `GET /api/ip-enrichment` montre quand il a tourné pour la dernière fois (`last_warm_at`) et combien d’adresses il a
  demandées (`warmed`).

## Utilisateurs : deuxième étape et Connexion et sécurité

La page *Utilisateurs* montre comment chaque personne se connecte (application d’authentification, clés d’accès), et **Réinitialiser** retire
l’application d’authentification de quelqu’un après la perte d’un téléphone. Sous *Réglages* → **Connexion et sécurité**, un administrateur peut exiger une deuxième
étape pour les administrateurs ou pour tout le monde et, séparément, exiger une **clé d’accès uniquement** (une fois qu’une personne concernée en a
ajouté une, son mot de passe n’ouvre plus de session).

## Journal d’audit (administrateurs)

![Journal d’audit](../../docs/img/audit.png)

Chaque connexion, modification, changement d’utilisateur, de jeton, de canal et de règle, avec qui l’a fait, filtrable
par texte et par période. Les 2 000 entrées les plus récentes de la période sont lues d’un coup ; **Charger les
entrées plus anciennes** sous le tableau lit les 2 000 suivantes (4.10.1).

## Mon compte

![Mon compte](../../docs/img/account.png)

Cliquez sur votre nom dans l’en-tête. Chaque cadre de la page est une carte. Ici vous changez votre **mot de passe** et gérez vos **clés d’accès** : connectez-vous avec une
empreinte digitale, un visage, le code PIN de l’appareil ou une clé de sécurité au lieu d’un mot de passe, une par appareil ([détails](security.md#clés-daccès)),
et une **application d’authentification** comme deuxième étape après le mot de passe, avec des codes de récupération ([détails](security.md#application-dauthentification-totp)).

## Rapports

![Rapports](../../docs/img/reports.png)

La page **Rapports** (*Gouvernance*) conserve des instantanés de votre réseau sur le serveur DENIS. Un rapport est une page
autonome : résumé, vue d’ensemble de la conformité, constats, risques acceptés, tendances, appareils par risque, alertes et cycle de vie. Il
porte votre image de marque. **Ouvrir**-le, **Télécharger**-le en un seul fichier HTML, ou imprimez-le (ou enregistrez-le en PDF) pour le remettre à un
client ou à un auditeur.

* **Créer un rapport maintenant** (éditeurs et administrateurs) pour les 7 derniers jours jusqu’à un an. Le rapport
  est conservé ; celui du mois dernier est donc toujours là le mois prochain, exactement tel qu’il était. Quand il est
  prêt, la page le dit avec un bouton **Ouvrir** ; aucune fenêtre ne s’ouvre d’elle-même.
* **Planifier** (administrateurs) : chaque semaine ou chaque mois, couvrant une période que vous choisissez, avec en option l’envoi par e-mail d’un
  lien quand il est prêt. La liste dit sous chaque rapport planifié s’il a été envoyé par e-mail (« Envoyé par e-mail à 3 ») ou pourquoi non
  (pas d’URL publique, pas de canal e-mail, ou l’erreur du serveur de messagerie) ; une tentative est faite par rapport. DENIS garde les N rapports planifiés les plus récents et supprime les plus anciens ; des rapports que vous avez faits à la
  main, il garde les 500 plus récents (*Conserver les rapports manuels les plus récents*, de 1 à 1 000 ; 50 avant la 4.7.0), chaque sorte séparément. Les plus anciens au-delà de ces nombres sont supprimés quand un nouveau rapport est enregistré (aussi la première fois après une mise à jour, quand plus de 500 rapports faits à la main sont conservés), et chaque suppression de ce genre est une entrée du journal d’audit (`report.prune` : combien, et la limite). Supprimer un rapport est une action d’administrateur et figure dans le journal d’audit.
* **Partager…** (administrateurs) active un lien qui ouvre le rapport **sans se connecter** : la boîte de dialogue le dit
  clairement ; **Arrêter le partage** l’invalide immédiatement.
* Avec *Réglages → Fonctions d'IA → Rapports de sécurité* activé, un rapport enregistré porte aussi un court résumé écrit par l’IA ; le
  `/report` en direct ne le fait jamais.
* Un rapport enregistré porte aussi la section **Usage de l’IA** (4.8.0 ; après Alertes) : les services d’IA utilisés, votre décision pour chacun telle
  qu’elle était ce jour-là, les envois au-dessus du seuil et les serveurs d’IA trouvés. Elle est figée comme le reste, ne contient aucun nom
  d’utilisateur, et est omise quand il n’y a rien à dire ([Visibilité de l’IA](ai-visibility.md#dans-un-rapport-enregistré)).
* Les rapports sont conservés dans la base de données de DENIS ; ils sont donc inclus dans les sauvegardes, et **Effacer toutes les données** les supprime aussi.

`/report?days=7` donne toujours un rapport en direct qui n’est pas enregistré (voir l’[API](api.md)).

<!-- source-sha256: 85415dbe1cdda7bbf9f060c5e7198d7f0dbc3bb9eb29228f45b8bd39c91c1a49 -->
