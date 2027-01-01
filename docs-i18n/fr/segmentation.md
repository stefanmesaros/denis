# Zones et politiques

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/segmentation.md) fait foi.*

DENIS observe et alerte ; il ne modifie pas votre réseau. **Les zones et les politiques décrivent la façon dont votre
réseau est censé être divisé. DENIS compare à elles le trafic qu’il voit et vous prévient quand
quelque chose franchit une limite. Il ne bloque pas ce trafic** — voir [Sécurité](security.md) pour ce que
DENIS peut et ne peut pas faire au réseau lui-même. « Politique » signifie ici *ce à quoi DENIS compare
le trafic*, jamais une règle que DENIS impose au réseau.

C’est la moitié visibilité et vérification de la segmentation : quelles sont les zones, quels chemins
existent entre elles, quels chemins sont approuvés, et quel trafic observé rompt l’approbation. L’onglet
**Zones** de la console (les administrateurs créent et modifient ; toute personne ayant accès à la console peut consulter) est
l’endroit où cela vit, entre *Réseau* et *OT*.

## Zones : chaque appareil et chaque adresse appartient à exactement une

Une **zone** est un groupe nommé d’extrémités qui doivent être traitées de la même façon à une frontière réseau — une
zone IEC 62443, les caméras d’un VLAN, « Bureau », « Serveurs », « Wi-Fi invités », « Cellule ligne 1 ».
L’appartenance est définie par des **sélecteurs**, et non par une liste de membres enregistrée : une nouvelle caméra avec l’étiquette
`cctv`, ou une nouvelle adresse dans `10.0.20.0/24`, rejoint donc sa zone sans que personne modifie la zone :

| sélecteur | correspond à |
|---|---|
| `device` | un appareil précis |
| `tag` | un appareil dont les étiquettes du registre la contiennent |
| `meta_zone` | un appareil dont le champ « Zone / cellule » du registre est égal à la valeur |
| `purdue` | un appareil dont le niveau Purdue du registre est égal à la valeur |
| `site` | tous les appareils de ce site |
| `type` | le type effectif de l’appareil |
| `cidr` | un appareil dont l’adresse IPv4 actuelle tombe dans le réseau, ou un pair par adresse nue dans celui-ci ; un réseau IPv6 (`2001:db8:5::/48`) ne place que des pairs par adresse IPv6 |

Une zone a aussi une liste d’**exceptions**, avec les mêmes formes de sélecteurs : « 10.0.20.0/24 sauf l’imprimante ».

Chaque appareil et chaque pair par adresse appartient à **exactement une** zone, l’image reste donc une
partition plutôt qu’un enchevêtrement : un appareil épinglé explicitement par `device` l’emporte d’emblée ;
sinon la première zone (dans l’ordre d’affichage) avec un sélecteur correspondant et aucune exception correspondante
l’emporte ; un appareil qui ne correspond à rien atterrit dans la pseudo-zone **Sans zone**. Une adresse qui n’est pas un
appareil connu correspond à la première zone dont un sélecteur `cidr` la contient, sinon à la pseudo-zone
**Internet** (publique) ou **Autres réseaux privés** (privée) — pairs IPv6 compris, quand les flux IPv6
sont activés : les adresses uniques locales (`fc00::/7`) sont privées, les adresses globales publiques. L’hôte propre de DENIS est résolu comme
tout appareil mais n’est jamais jugé (ci-dessous). L’éditeur de zones montre les chevauchements au lieu de les interdire
(« 14 appareils correspondent à cette zone et à une zone antérieure ; ils sont placés dans *Serveurs* »), parce que les
interdire rendrait impossible l’usage côte à côte d’une zone fondée sur un CIDR et d’une zone fondée sur une étiquette.

Chaque zone porte aussi :

* un niveau de **confiance** (`untrusted` / `internal` / `restricted`) — contexte d’affichage et de score uniquement ;
* un **défaut entrant/sortant** (`observe`, la valeur par défaut, ou `deny`) — voir « Juger le trafic » ci-dessous ;
* un **niveau** (facultatif, pour l’ordre, p. ex. à la Purdue) — affichage seulement, jamais jugé ;
* des **notes**, en texte libre.

Aucune zone n’est créée automatiquement à la mise à niveau — ni à partir des valeurs libres `zone` existantes du registre,
ni à partir des niveaux Purdue ; un administrateur ajoute chaque zone. Des modèles de départ qui construiraient un
brouillon à examiner à partir de ces valeurs ne sont pas encore construits. Le champ « Zone / cellule » du registre n’est pas concerné
et garde son libellé actuel ; le panneau de l’appareil montre séparément la zone de segmentation *résolue*
(« Zone de segmentation : *CCTV*, par l’étiquette `cctv` »), les deux ne sont donc jamais confondues.

## Politiques : politiques de zone, listes d’autorisation, et vos règles IT et OT

Une **politique** est de l’une des quatre sortes, toutes enregistrées dans la même table avec des révisions à concurrence optimiste
et un historique en ajout seul (« la politique 17 à la révision 3 » est donc une référence durable, et toute
modification ou restauration peut être reprise depuis son historique ; une suppression avec *Annuler* dans le message
qui la suit, 4.11.0, ou plus tard avec `POST /api/zones/{id}/restore` ou `/api/policies/{id}/restore`. Une politique
restaurée ne fait que notifier jusqu’à ce que vous définissiez à nouveau sa réponse). Depuis la 4.5, une zone ne peut
pas être supprimée tant qu’une politique la nomme, activée
ou non (409) :

* **`zone_rule`** — « le trafic de la zone A vers la zone B est autorisé / refusé », facultativement seulement pour des
  services listés (protocole et ports ; `tcp` ou `udp` sans ports couvre aussi les protocoles industriels sur ce
  transport). `any` est permis d’un côté. `bidirectional: true` couvre les deux
  sens avec une seule règle.
* **`allow_list`** — « ces appareils ne parlent **qu’**à ces pairs et services » : le cas des caméras vers
  l’enregistreur, et ce que produit le [figeage du comportement d’un
  appareil](#figer-le-comportement-observé-dun-appareil). Les pairs peuvent être un appareil, un type, une étiquette,
  un CIDR, une zone (y compris une
  pseudo-zone), `public`, `private` ou `any` ; chaque entrée peut aussi exiger un **rôle** (le sujet
  a ouvert la connexion, le pair l’a fait, ou l’un ou l’autre), vérifié seulement quand le sens de l’arête est
  confirmé.
* **`it_watch` / `ot_watch`** — vos règles IT et OT existantes, **reprises telles quelles**
  avec une correspondance identique octet pour octet, les limites portées de 30 à 500 chacune. Elles ne jugent toujours que
  ce qu’elles ont toujours jugé : un flux (appareil local vers une adresse **hors** des réseaux que DENIS
  surveille) pour `it_watch`, une conversation industrielle décodée pour `ot_watch`. Elles se modifient sur la
  page *Règles* exactement comme avant. La vue **Politiques** de l’onglet Zones les liste aussi, en lecture seule, chacune
  avec une pastille « Règle IT » ou « Règle OT », ce qu’elle cherche et qui elle concerne, et un bouton
  **Modifier dans Règles** qui ouvre la page Règles sur cette règle ; la page Règles renvoie en retour
  (**Politiques de zone**), tout ce qui peut alerter sur le trafic est donc dans une seule liste. Voir [Règles de détection › vos propres règles IT](detection-rules.md#it_watch--vos-règles-it-nécessite---flows)
  pour savoir pourquoi une règle IT n’est pas la solution pour « ces deux appareils ne doivent parler qu’entre eux » une fois que les deux
  sont sur des réseaux que DENIS surveille — c’est une `zone_rule` ou une `allow_list`.

Une règle IT ou OT et une politique de zone ne se recoupent que dans un cas étroit : « cette sorte d’appareil ne doit pas parler à
cette sorte d’endroit ». Une règle IT (caméras vers internet) et une `zone_rule` (CCTV vers Internet : refuser) peuvent
toutes deux exister et toutes deux se déclencher ; elles lèvent des alertes différentes (`it_watch`, `segmentation_violation`) avec leurs
propres temps de refroidissement. Une règle à vous est « prévenez-moi quand cela arrive » sur un flux ou une commande ; une politique de zone est
« ce chemin est (ou n’est pas) approuvé » sur les chemins que DENIS a vus, peut être essayée en mode `record`, et est citée
par sa révision. Faire taire une alerte pour certains appareils est une troisième chose, une **exception**, sur la page Règles.
Le sélecteur « quels appareils » est le même sur les deux pages : un appareil, un type, une étiquette, un réseau, et
(pour les zones et vos règles) un niveau Purdue, le champ « Zone / cellule » du registre ou un site.

<a id="a-zone-as-a-watchs-subject"></a>
### Une zone comme sujet d’une règle

Une règle IT ou OT peut nommer une **zone** dans ses listes d’appareils (le *pour ces appareils* et le *jamais pour* d’une règle IT,
les *cibles* et les *expéditeurs autorisés* d’une règle OT ; jamais une exception). Elle est enregistrée comme `{"kind": "zone", "value": "z:<id>"}`
et signifie exactement ce que la zone signifie : les appareils qui y sont résolus (la première zone correspondante par position, un
épinglage d’appareil d’abord). À savoir avant de l’utiliser :

* **La règle suit la zone.** Modifier la zone, modifier une autre zone qui lui prend des appareils (la première zone
  correspondante l’emporte), ou déplacer un appareil (étiquette, champ du registre, niveau Purdue, adresse) change les
  appareils que la règle couvre, sans aucune modification de la règle. Les attributs propres à l’appareil sont lus au
  moment de la correspondance, comme pour tout autre sujet de règle ; les définitions de zones sont celles que le
  moteur de segmentation a compilées à son dernier rechargement (quelques secondes après la modification d’une zone).
  Le détecteur en direct reconstruit aussi ses zones une fois par minute, un appareil dont l’étiquette, le type ou
  l’adresse a changé, ou un nouvel appareil dans le réseau d’une zone, est donc jugé dans sa nouvelle zone en moins
  d’une minute (jusque-là, ce que fait un nouvel appareil n’est jugé par aucune politique) ; un rechargement qui
  échoue (la base de données a été brièvement indisponible) est retenté 5 secondes plus tard.
* **Les placements observés comptent.** Un appareil qui n’est dans une zone que par son adresse (`cidr`) ou par un type détecté est
  couvert comme les autres ; l’aperçu indique combien ne sont dans la zone que de cette façon, puisqu’un appareil peut changer ces éléments
  lui-même.
* **Les règles IT ne voient que le trafic extérieur.** Une zone dans une règle IT signifie le trafic de ces appareils vers des adresses
  hors des réseaux que DENIS surveille. La carte, le formulaire et la liste des Politiques sont étiquetés *trafic extérieur uniquement*.
  Les règles OT voient les conversations industrielles décodées entre appareils, est-ouest compris.
* **Une zone manquante suspend la règle.** Une règle qui nomme une zone qui n’existe pas (supprimée, aucune zone compilée
  encore, ou introuvable après une importation) ne correspond à rien et est affichée comme suspendue sur la page Règles ; elle n’est jamais
  élargie. La console refuse de supprimer une zone qu’une règle suit (`409`, en nommant les règles) et un *nouveau* sujet de zone
  doit nommer une zone existante à l’enregistrement. Les zones ne peuvent pas être désactivées ; seuls les emplacements intégrés (Sans zone, Internet, Autres
  réseaux privés) ne peuvent pas être nommés.
* **Du côté de la zone, on voit qui la suit.** La liste des zones, l’éditeur de zones et son historique nomment les règles qui suivent
  la zone, et après la modification, la suppression ou la restauration d’une zone, la console indique combien d’appareils chaque zone suivie
  a gagnés ou perdus (aussi noté dans le journal d’audit, `watches_following`), parce que sortir un appareil d’une zone peut le
  faire entrer dans une autre.
* **Pourquoi elle a correspondu, après coup.** Une alerte de règle n’a pas de révision de politique ; une règle qui a correspondu par une zone enregistre donc l’identifiant,
  le nom et la révision de la zone, la façon dont l’appareil a été placé et l’instantané de segmentation dans ses détails (`zone_subject`) ; le
  contenu de la révision est dans l’historique de la zone.
* **Exportation et importation.** `GET /api/rules/export` écrit chaque sujet de zone avec le nom de la zone dans `note`. L’importation d’un
  fichier dont l’identifiant de zone existe ici sous un autre nom est refusée (les identifiants de zone diffèrent d’une installation à l’autre), de même qu’un fichier qui
  nomme une zone inexistante. Un DENIS plus ancien refuse la nouvelle sorte à l’importation avec « unknown subject kind ». Si DENIS est rétrogradé
  alors qu’une telle règle est enregistrée, l’ancienne version considère qu’un sujet de zone ne correspond à aucun appareil : une règle dont la liste *pour ces appareils*
  ou *cibles* ne nomme que des zones ne correspond alors à rien, mais une zone dans une liste *jamais pour* ou *expéditeurs autorisés* n’exclut
  personne, cette règle alerterait donc sur davantage. Retirez les sujets de zone avant de rétrograder.

Une `zone_rule` ou une `allow_list` a un **mode** : `alert` (la valeur par défaut une fois enregistrée à la main) ou
`record`. En mode `record`, les mêmes violations sont enregistrées avec la gravité `info` — visibles dans Événements
et dans le compte de violations propre à la politique — et ne sont jamais levées en alerte ni envoyées ailleurs. C’est
ainsi qu’on essaie une politique avant qu’elle puisse déranger quelqu’un. Une politique en mode `record` ne passe
jamais devant une autre (4.10.1) : quand la même connexion enfreint aussi une politique en mode `alert` ou une valeur
par défaut de frontière, celle-ci lève son alerte, et ce qui est seulement enregistré n’épuise pas les alertes du
client pour l’heure.

Limites (relevant celles que vos règles avaient avant, sans les retirer) : 500 `it_watch`, 500 `ot_watch`,
1000 `zone_rule`, 500 `allow_list` (chacune jusqu’à 200 entrées), 64 zones.

## Juger le trafic : `segmentation_violation`

DENIS juge chaque **arête** qu’il observe — les enregistrements est-ouest (local ↔ local, désactivé par défaut, nécessite
la capture des flux), les flux (local ↔ extérieur) et les conversations industrielles décodées — par rapport aux
zones et politiques actuelles, en direct, dans le détecteur, là où chacune est déjà observée. C’est une généralisation
de la forme de la règle `ot_purdue_skip` existante (fondée sur des paires, sans apprentissage, un refroidissement fixe), mais elle
lit les *zones*, et pas seulement les niveaux Purdue, et elle lit toutes les sources d’arêtes, et pas seulement le trafic industriel
décodé.

Pour une arête de côté client C et de côté serveur S :

1. **Vérification des listes d’autorisation.** Pour chaque `allow_list` activée qui nomme C ou S comme sujet : si rien dans
   sa liste `allowed` ne correspond au trafic du point de vue de ce sujet, c’est une violation.
2. **Vérification des zones** (seulement quand C et S appartiennent à des zones différentes) :
   * une `zone_rule` **deny** activée couvrant la paire et le service l’emporte d’emblée (vérifiée avant toute
     autorisation, un refus explicite ne peut donc jamais être outrepassé par une autorisation plus large) ;
   * sinon une `zone_rule` **allow** activée qui la couvre autorise le trafic ;
   * sinon, si le **défaut entrant** de la zone de destination ou le **défaut sortant** de la zone
     source est `deny`, le franchissement est une violation (« une frontière de zone sans rien qui l’autorise ») ;
   * sinon le franchissement est simplement *non examiné* — décrit, sans alerte.
   * Quand le sens de l’arête n’est pas confirmé (un flux, ou une correspondance de port devinée), les deux orientations
     sont vérifiées et **une violation n’est levée que lorsque les deux le disent** — le bénéfice du doute va
     au trafic, un sens deviné ne transforme donc jamais un chemin autorisé dans l’autre sens en
     « la zone X a atteint la zone Y ».
3. Le trafic interne à une zone n’est jamais jugé au niveau des zones (une `allow_list` peut quand même le couvrir). Le
   trafic propre de DENIS, et les arêtes issues de la référence sans observation réelle derrière elles, ne sont jamais jugés.

Chaque violation porte un score fixe et documenté : **+70** pour un refus explicite, **+(le score propre à la politique,
60 par défaut)** pour un écart à la liste d’autorisation, **+55** pour un défaut de frontière sans rien qui
autorise ; **+15** de plus pour une commande d’écriture ou de contrôle décodée, **+10** quand la zone du côté distant est classée
*restricted*, **+10** quand la zone du côté proche est classée *untrusted*. L’alerte nomme les appareils,
les zones (avec le placement de chaque côté — affirmé par étiquette/type/etc., ou seulement observé à partir d’une
adresse), la politique et sa révision, et le degré de confiance du sens, dans la même section *Segmentation*
de la fenêtre d’alerte.

Maîtrise du bruit : un refroidissement de `segmentation_cooldown_hours` (6 par défaut) par (client, pair, protocole,
port, cause) ; toutes les nouvelles violations du même client et de la même cause dans un lot d’ingestion deviennent **une**
alerte (« et N de plus ») ; après six alertes pour un client en une heure, les suivantes de cette heure sont enregistrées
avec la seule gravité `info`. `segmentation_violation` rejoint le modèle d’incident `ot_intrusion` existant, et
forme son propre incident **`lateral_movement`** avec un balayage réseau (`lan_scan`/`lan_sweep`)
sur le même appareil — voir [Incidents](incidents.md).

`ot_purdue_skip` est laissée exactement telle quelle. Une fois que des zones au niveau Purdue existent (le modèle de départ Purdue), une
conversation OT hors niveau peut déclencher les deux règles — c’est attendu, ce n’est pas un bogue, et `ot_purdue_skip`
peut être désactivée sur la page Règles si elle devient redondante pour un site.

## Modèle de sécurité

* **Juger le trafic, lever des alertes et résoudre l’appartenance aux zones sont automatiques** — ce sont des
  observations, le même niveau d’exigence que DENIS applique partout ailleurs.
* **Créer, modifier, supprimer ou restaurer une zone ou une politique revient toujours à un administrateur**, par la
  console, avec un aperçu du changement avant enregistrement et une version ensuite (`revision`, 409 sur une
  modification périmée, historique et restauration). Aucune nouvelle confirmation par mot de passe — cela change ce
  que DENIS *dit*, pas le réseau, le même niveau d’exigence que `PUT /api/rules`.
* **DENIS n’apprend jamais une politique de lui-même.** Rien ne fait passer de lui-même un trafic observé à « autorisé » ;
  seul l’enregistrement d’une personne crée ou élargit une politique.
* **Par défaut, rien ici ne bloque ni ne change quoi que ce soit sur le réseau.** Aucune zone, politique ou violation
  ne provoque de blocage d’elle-même : les blocages sont faits par un administrateur, un à la fois, par les connecteurs d’application
  décrits sous [Connecteurs d’application](#connecteurs-dapplication) ci-dessous. Ce que les
  zones et les politiques y apportent n’est qu’une *suggestion* (le point suivant). La seule exception est
  l’application automatique par des règles (niveau (b), expérimentale, désactivée par défaut) : une fois qu’un administrateur
  l’a activée et a marqué une politique pour cela, cette politique peut bloquer ou mettre en quarantaine un appareil qui l’enfreint
  de façon répétée (voir [Application des mesures, automatisation](enforcement.md#automatisation)).
* **Quand cette politique correspond** (4.2, [Actions des règles](enforcement.md#actions-des-règles)). Une politique de zone ou une liste d’autorisation enregistrée
  propose ce choix dans son formulaire : *Seulement me prévenir* (par défaut), *Préparer une réponse que j’approuve*, ou *Réagir
  automatiquement* (Expérimental). Avec « préparer », DENIS compte à quelle fréquence un appareil enfreint la politique et, une fois
  qu’il l’a fait de façon répétée (par défaut au cours de 3 minutes distinctes espacées d’au moins 10 minutes, dans la journée), prépare une
  réponse : l’appareil, la réponse (bloquer l’appareil ou le mettre en quarantaine), la durée et le connecteur sur le chemin de
  l’appareil. Elle vous attend sous « En attente de votre approbation » (Réseau → Réponse, la page Alertes, le panneau de l’appareil et
  la cloche). **Examiner...** ne fait qu’ouvrir la fenêtre du plan, remplie ; rien n’est bloqué tant que vous n’avez pas écrit votre motif et
  confirmé avec votre mot de passe, exactement comme pour toute autre action. Un blocage fait à partir d’elle la ferme. Les réponses ne sont
  préparées que tant que l’application des mesures est activée et qu’un connecteur ou un commutateur peut agir sur l’appareil ; jamais pour DENIS
  lui-même, la passerelle, l’équipement réseau et les serveurs, les appareils industriels, un appareil avec un conflit d’adresses ouvert ou
  sur la liste « Ne pas toucher », pas tant que DENIS agit sur l’appareil, et pas pour un appareil qu’une exception de la règle de segmentation
  couvre (l’appareil ou l’appareil qu’il a atteint), ni tant que cette règle s’exécute en période d’essai (4.5 : son alerte n’est pas levée non plus), et une violation notée sous le réglage propre à la règle
*Alerter seulement à partir du score* ne compte pas pour en préparer une. Elles se ferment d’elles-mêmes après 3 jours sans nouvelle
  violation. Seule une politique activée et en mode `alert` (pas `record`) en prépare une. Les seuils sont enregistrés
  sous le réglage `nac_prompts`, et `GET /api/nac/prompts` montre les valeurs en vigueur. Le réglage de la 4.1 « Proposer de bloquer
  les appareils qui enfreignent ceci » (`offer_block`) est lu comme « préparer ».

  *Vérifié par rapport à non vérifié :* le comptage, les garde-fous, le choix du connecteur et le stockage sont couverts par des tests avec
  des violations construites à la main et des connecteurs simulés et s’exécutent sur SQLite et PostgreSQL ; rien n’a encore été vu sur un réseau
  réel.

## La matrice des zones

La vue par défaut de l’onglet Zones : une tâche de fond de 5 minutes parcourt `edges`, juge chaque ligne avec le
même `segmentation::judge` que le détecteur en direct, et groupe le résultat par paire de zones. Une cellule affiche
*violation* (rouge), *non examiné* (ambre), *autorisé* ou *refusé, rien observé* (vert — la seconde est
la cellule qui sert de preuve de conformité : une règle de refus ou un défaut de frontière couvre la paire et rien n’est passé dans
la fenêtre choisie), *rien observé* (vide — ni règle ni trafic), ou **non couvert** (gris hachuré).

**Non couvert est le seul état à lire attentivement.** Le trafic local ↔ local autre que les protocoles
industriels décodés n’est visible que là où la comptabilisation est-ouest est activée (Réglages → Capture → Interface
réseau ; désactivée par défaut). Une paire de zones d’un même site dont la seule preuve possible est le trafic
est-ouest,
et dont le site ne l’a pas activée, affiche *non couvert* — jamais *rien observé* et jamais *refusé, rien
observé* — parce que DENIS n’a réellement aucune preuve dans un sens ou dans l’autre. L’en-tête de la matrice le dit en
mots simples dès qu’un site n’est pas couvert. Une fenêtre ne compte comme couverte que si ce trafic a été enregistré
pendant toute sa durée : une comptabilisation désactivée, ou DENIS ou un agent qui n’a pas fonctionné pendant plus d’un jour, la fait
repartir de zéro, et une fenêtre plus longue affiche *non couvert* jusqu’à ce qu’assez de jours soient passés. Une paire entre zones qui ne pourrait jamais être observée par une
paire d’appareils d’un même site (aucun site n’a de membres dans les deux zones) n’est pas soumise à cette condition : elle
affiche son état ordinaire, puisqu’il n’y avait jamais rien à cacher.

Un clic sur une cellule ouvre un tiroir avec les paires d’appareils et les services derrière elle (les plus récents d’abord,
limités au site de la même façon que les autres requêtes de relations d’un lecteur), et des boutons *Autoriser…*/*Refuser…*
qui ouvrent le formulaire de règle de zone prérempli avec cette paire et cette décision — le même formulaire examiné par lequel passe
toute autre politique de zone, jamais appliqué automatiquement. La section *Segmentation* propre à une alerte
`segmentation_violation` (zones, cause, politique, confiance du sens) a le même bouton *Autoriser ceci…*,
prérempli à partir des preuves enregistrées dans l’alerte.

Le sélecteur de fenêtre (1/7/30 jours) et le raisonnement de couverture et de conformité ci-dessus s’appliquent de la même façon à
la matrice complète et au tiroir d’une cellule.

Depuis la 4.5, chaque cellule garde les arêtes **vues le plus récemment** (jusqu’à 200), et parmi les violations et les arêtes non examinées
chacune ses propres 200 les plus récentes, depuis la 4.11.0 pour chaque paire de sites séparément, l’état d’une
cellule dans toute fenêtre, et pour un lecteur d’un seul site, est donc celui que donne le parcours entier : une arête
ancienne, au numéro bas,
toujours active aujourd’hui n’est jamais évincée par des lignes plus récentes. La réponse porte `truncated: true` quand le parcours s’est arrêté à
sa limite (2 000 000 d’arêtes) et que des arêtes plus anciennes n’ont pas été regardées.

## Figer le comportement observé d’un appareil

Le bloc Segmentation de la fenêtre de l’appareil (section Réseau) a *Figer le comportement de cet appareil…* (administrateurs). Il
lit les `edges` propres à cet appareil sur les 1 à 30 derniers jours (14 par défaut) et les transforme en un
brouillon d’`allow_list` à examiner : une entrée candidate par (pair, protocole, port, rôle), avec ses propres
preuves (vu en premier/en dernier, fenêtres de capture, confiance du sens, sources qui l’ont alimentée). Une candidate
vue dans une seule fenêtre de capture est décochée par défaut (« vu une fois — souvent du bruit ou un cas unique »), et
plus de cinq adresses publiques distinctes partageant un protocole/port se réduisent en une seule entrée « toute adresse
publique » (un service tournant, la liste reste ainsi examinable). **Calculer un brouillon n’écrit rien.**
Il est montré pour examen — chaque entrée peut être cochée ou décochée, le nom, le mode, le score et
le refroidissement modifiés — et ne devient une vraie politique que lorsqu’un administrateur l’envoie, par *Enregistrer*, au
même `POST /api/policies` que toute politique écrite à la main. Il s’enregistre en mode `record` par défaut :
les violations sont enregistrées et montrées, jamais notifiées, jusqu’à ce qu’un administrateur le passe à `alert`.

Un site dont la comptabilisation est-ouest est désactivée reçoit un avertissement dans le brouillon : la liste figée ne contient que
le trafic vers des adresses extérieures et les conversations industrielles décodées, et commencerait à signaler
le trafic entre appareils locaux dès que la comptabilisation est-ouest serait activée.

« Figer tous les {type} de ce site » (le filtre de type propre à la liste des appareils, la même fenêtre) résout chaque
appareil correspondant — à l’exclusion de l’hôte DENIS lui-même et de tout appareil retiré ou perdu — et nomme chacun
explicitement comme sujet `device` (le vocabulaire actuel des sélecteurs n’a pas de sélecteur « type ET site »,
une liste explicite est donc la façon d’exprimer un groupe borné d’appareils précis). Refusé,
et non tronqué en silence, au-delà de 50 appareils correspondants (« figez un groupe plus petit, ou écrivez plutôt une politique de zone »)
ou au-delà de 200 pairs/services distincts pour le groupe.

## Connecteurs d’application

*Réglages → Politique de réponse* est l’endroit où un administrateur permet à DENIS de bloquer un appareil. Il est distinct des zones et des politiques :
aucune politique ne bloque jamais rien d’elle-même. Tout est désactivé jusqu’à ce que quelqu’un l’active, et chaque blocage est la
décision d’un administrateur, prise pour un appareil à la fois.

* **L’interrupteur.** *Autoriser les administrateurs à bloquer des appareils depuis DENIS* est désactivé par défaut. Le désactiver arrête immédiatement les nouveaux blocages
  et n’en annule aucun. La même page règle le maximum de blocages par heure (10 par défaut, au plus 100, tous
  les administrateurs confondus). L’interrupteur et le plafond s’appliquent aux ports de commutateur et à tous les connecteurs ci-dessous.
* **Qui et comment.** Seul un administrateur connecté (jamais un jeton API, jamais `--insecure-no-auth`). Un blocage commence par un
  **essai à blanc** qui montre ce qui se passerait et chaque avertissement ou refus, puis exige un **motif** (de 3 à 200 caractères)
  et à nouveau le **mot de passe** de l’administrateur. La vérification du mot de passe compte dans les [limites de
  connexion](security.md#limites-de-connexion-et-verrouillage) du compte. Chaque blocage est audité (`nac.<connector>.block…`), conservé dans un registre et
  annoncé sur les canaux d’alerte.
* La **levée** est toujours possible : elle n’est **pas** arrêtée par l’interrupteur ni par le plafond horaire et n’est jamais refusée par les
  garde-fous ci-dessous. Les blocages que DENIS a faits et n’a pas annulés sont listés sous *Actuellement bloqué par DENIS* avec un
  bouton **Lever**, et sur le panneau de l’appareil. Un blocage d’un connecteur qui a depuis été retiré ou mis en pause reste
  listé, sans le bouton. Un blocage fait par l’ancienne requête *Bloquer…* d’un connecteur (jusqu’à la 4.6) n’est plus levé par
  DENIS depuis la 4.9.0 (l’ancien *Débloquer…* répond `410 retired`) : levez-le sur l’appareil, puis fermez l’enregistrement avec
  *Résolu à la main…* ([Application des mesures](enforcement.md)).
* **Les connecteurs.** Les vingt-deux sortes présentes dans le code sont toutes raccordées : ports de commutateur par
  SNMP, FortiGate, Palo Alto, Check Point, Juniper SRX, Cisco ASA, Cisco FTD via FDM et via FMC, SonicWall,
  WatchGuard, OPNsense, MikroTik RouterOS (une liste d’adresses et deux règles drop de transfert par l’API REST), NSX-T, UniFi, TP-Link Omada, Meraki, Cisco Catalyst
  9800, AWS, Azure, Hyper-V, Proxmox et RADIUS Disconnect. Chacun a une page de configuration dans `docs/nac/` (nommée
  sous les *Notes de configuration* du connecteur). Les pare-feu bloquent une adresse en modifiant un groupe ou une
  liste qui vous appartient ; UniFi, Omada et Meraki bloquent une MAC ; AWS, Azure, Hyper-V et Proxmox déplacent une
  machine virtuelle dans un groupe ou un pare-feu de quarantaine ; RADIUS et le Catalyst 9800 mettent fin à une
  session. Quelles actions sont étiquetées *Expérimental* et exigent les interrupteurs de laboratoire, et lesquelles s’en
  passent, est indiqué action par action dans la [matrice des capacités](enforcement.md#matrice-des-capacités).
* **Listes de protection.** Chaque connecteur a sa propre liste *Ne jamais bloquer ces ...* (adresses, MAC, noms de machines virtuelles, identifiants d’instance,
  invités ou cibles). Mettez-y DENIS lui-même, la passerelle et vos hôtes de gestion ; pour Hyper-V et Proxmox, elle doit nommer
  la machine virtuelle ou l’invité dans lequel DENIS s’exécute.
* **Garde-fous qui ne demandent aucune configuration.** Pour tout connecteur qui prend une adresse ou une MAC, un blocage est refusé avant tout
  envoi pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, et quand la
  liste d’adresses avec laquelle DENIS vérifie ne peut pas être lue. Pour une adresse ou une MAC nommée dans une **alerte de conflit d’adresses
  (`arp_conflict`) ouverte des dernières 24 heures**, et depuis la 4.7.0 aussi pour une adresse que **deux appareils détiennent maintenant d’après
  l’inventaire des appareils** sur le site du connecteur, quoi que disent les alertes (une alerte acquittée ne compte pas,
  l’inventaire si). « Détenir maintenant » suit la règle des [adresses qu’un appareil a maintenant](enforcement.md) : la revendication la plus récente
  l’emporte, un appareil vu avec l’adresse il y a des jours, avant qu’un autre appareil ne la prenne, n’est donc pas un second détenteur ; deux appareils
  ne comptent que lorsque tous deux ont été vus avec elle à moins de deux minutes l’un de l’autre (quinze minutes pour IPv6). L’essai à blanc
  montre un avertissement et une case, **Je comprends que deux équipements revendiquent cette adresse et que le blocage peut toucher le mauvais**, que l’administrateur doit cocher ; si
  DENIS ne peut pas lire ses alertes ou ses appareils, le blocage est refusé sans case. Le fait de cocher est enregistré dans le journal d’audit. Les cibles de machine virtuelle et
  d’instance ne sont pas des adresses, seule leur liste de protection s’applique donc.

**Actions expérimentales.** La console marque une action *Expérimental* là où elle l’est ; ce qui a été vérifié, où et quand, se trouve dans
[Validation](nac/validation.md). **Interrupteurs de laboratoire :** tant que *Autoriser les connecteurs expérimentaux (usage en laboratoire)* et *Autoriser les actions
expérimentales (usage en laboratoire)* (Réglages → Politique de réponse, administrateurs seulement, audité) sont désactivés, ce qui est la valeur par défaut d’une nouvelle
installation, DENIS refuse une action expérimentale, dans l’aperçu et de nouveau à l’application ; le test, la lecture et la levée fonctionnent toujours. **Une
action qui n’est pas expérimentale ne consulte pas ces interrupteurs :** celui qui arrête tout nouveau blocage est *Autoriser les administrateurs à bloquer des appareils depuis DENIS*. Une installation
qui avait déjà un connecteur lors de sa mise à niveau voit l’interrupteur activé une fois, avec un avis dans la console et une
entrée d’audit (`nac.lab.auto_enabled`), rien ne cesse donc de fonctionner en silence ; un administrateur peut le désactiver. Traitez le premier blocage par chaque connecteur comme un essai sur un appareil que vous pouvez vous permettre de perdre, et levez-le pour vérifier le
chemin du retour.

Pour le modèle de sécurité, les cinq actions, la quarantaine, les durées, les autorisations et le tableau de ce que chaque connecteur peut faire,
voir [Application des mesures](enforcement.md).

## Comment les zones et les politiques alimentent le blocage

Les zones et les politiques ne bloquent rien d’elles-mêmes. Elles alimentent le blocage de deux façons :

* **La raison montrée à une personne.** La section segmentation du panneau de l’appareil (`GET /api/assets/{id}/segmentation`)
  montre le placement en zone d’un appareil, ses violations ouvertes (chacune avec la politique et sa révision) et les politiques qui
  dépendent de lui comme pair approuvé, vous pouvez donc voir *pourquoi* un blocage serait appuyé par une politique et si bloquer
  l’appareil romprait aussi un flux approuvé qui dépend de lui (« Caméras → enregistreur », 15 appareils).
* **L’application automatique par des règles** (niveau (b), expérimentale, désactivée par défaut). Une politique ne participe que lorsqu’elle est
  activée, en mode `alert`, propose de bloquer les appareils qui l’enfreignent, et qu’un administrateur l’a marquée pour
  l’automatisation avec son mot de passe ; toute modification de la politique efface cette marque. Enregistrer une politique ne la rend jamais de lui-même
  applicable. Un appareil ne peut jamais s’attirer un blocage simplement en changeant sa propre adresse : DENIS n’agit jamais sur DENIS
  lui-même, la passerelle, les appareils industriels (OT) ou l’infrastructure réseau, et chaque action automatique est limitée dans le temps
  et auditée. Voir [Application des mesures, automatisation](enforcement.md#automatisation).

<!-- source-sha256: f5497ccf9650d49c9b70fe2d9f50d59279d4cd9e8fa859fde3b53bbaeabb1573 -->
