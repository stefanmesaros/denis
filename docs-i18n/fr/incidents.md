# Incidents

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/incidents.md) fait foi.*

Un réseau chargé peut lever une douzaine d’alertes pour un seul événement réel : un appareil compromis peut déclencher une alerte de nouvelle
destination, puis une alerte de nouveau port, puis une anomalie de volume, chacune sur une ligne distincte de la page Alertes si personne ne les regroupe.
Les **Incidents** (leur propre page dans le menu, juste après Alertes) font ce regroupement pour vous : les alertes liées deviennent un seul incident avec sa
propre priorité ; vous traitez donc l’incident au lieu de deviner quelles alertes vont ensemble. Les alertes elles-mêmes restent
inchangées : elles apparaissent toujours sur la page Alertes, déclenchent toujours les notifications de la même façon et comptent toujours dans le
score de risque d’un appareil ; un incident est une seconde vue, de niveau supérieur, sur les mêmes données, pas un remplacement. Une
alerte qui reste seule reste simplement sur la page Alertes ; voir **Aucun incident. DENIS regroupe les alertes liées en un seul
incident dès qu'un schéma reconnu apparaît (ou plusieurs signaux sans rapport concernant le même appareil)** sur une page
Incidents vide pour la version courte.

Tout cela fonctionne uniquement avec les règles propres de DENIS : aucune IA n’intervient pour ouvrir, faire grossir ou prioriser un incident. Un fournisseur
d’IA peut, en option, ajouter un second avis sur un incident que vous consultez déjà (voir
[Évaluer les conséquences avec l’IA](#évaluer-les-conséquences-avec-lia) ci-dessous), mais le verdict de DENIS est ce que vous voyez en premier et
ce qui déclenche toute notification.

## Ce qui ouvre un incident

Trois choses différentes peuvent en démarrer un, et DENIS vous dit laquelle par ce que contient l’incident :

* **Un schéma reconnu en plusieurs étapes.** Certaines suites d’alertes, provenant du même appareil (ou du même site, pour
  un problème à l’échelle du réseau) dans une fenêtre de temps correspondante, sont assez précises pour être nommées :
  * *Quelqu'un essaie de devenir la passerelle ou le serveur DNS du réseau* : une activité DHCP/RA pirate qui monte en puissance,
    désormais rejointe aussi par des appareils qui basculent réellement vers un nouveau résolveur (`dns_resolver_changed`, voir
    [DNS passif](passive-dns.md)), ce qui transforme une annonce pirate en redirection réelle.
  * *Une station non autorisée communique avec un contrôleur industriel, puis le modifie.*
  * *Un appareil cartographie le réseau et diffuse un port signature de ver vers l'extérieur.*
  * *Un appareil a balayé le réseau, puis a utilisé quelque chose de nouveau pour la première fois.*
  * *Un appareil a balayé le réseau, puis a franchi une zone qui ne lui est pas autorisée* (`lateral_movement` :
    un balayage ou un balayage ARP suivi d’une `segmentation_violation` sur le même appareil, voir
    [Zones et stratégies](segmentation.md)).
  * *Un appareil a contacté une infrastructure connue comme malveillante et présente d'autres signes de compromission.*
  * *Un appareil qui vient de se connecter a immédiatement sondé ou usurpé le réseau.*
  * *Plusieurs appareils habituellement en ligne se sont tus en même temps.*

  Une alerte peut être une étape de plusieurs d’entre eux (un scan appartient à quatre) : depuis la 4.10.1, chaque
  schéma est jugé séparément, avec sa propre limite de temps, et une alerte ne compte que pour une étape.

  Chacun a sa propre logique de priorité (ci-dessous) ; le titre sur la page Incidents est exactement la description en
  langage clair ci-dessus : rien à décoder.
* **Une alerte isolée de gravité élevée**, pour un type d’alerte assez grave pour n’avoir jamais besoin d’une seconde
  alerte justifiant son propre incident (contact avec une adresse connue comme malveillante, un serveur DHCP pirate,
  un conflit ARP sur la passerelle…). Il en va de même quand le même appareil avait déjà un signe antérieur, sans
  rapport, qui en attendait encore un second (4.10.1) : l’incident contient alors les deux.
* **Plusieurs types d’alertes sans rapport sur le même appareil, rapprochés dans le temps** : même quand aucun d’eux ne
  correspond individuellement à un schéma nommé ci-dessus, deux types d’alerte réellement différents ou plus sur un même appareil dans une courte fenêtre méritent
  un coup d’œil ; DENIS ouvre donc un simple incident « alertes liées » pour eux.

Deux types d’alerte n’ouvrent jamais un incident et n’en rejoignent jamais un (4.11.0) : celles d’une [cible
silencieuse](quiet-targets.md), dont l’adresse d’expéditeur peut être falsifiée, et
[`bittorrent_use`](detection-rules.md), une règle de la maison. Une cible silencieuse touchée est montrée à côté de
l’incident.

Un incident continue d’absorber les alertes correspondantes (et peut passer d’un schéma de priorité moindre à un schéma supérieur) aussi
longtemps qu’elles arrivent ; il cesse de grossir quand rien de nouveau ne l’a rejoint depuis un moment. Si une nouvelle alerte rejoint un incident
que quelqu’un avait déjà acquitté ou résolu, l’incident repasse de lui-même à l’état ouvert (affiché **Ouvrir**) et dit pourquoi ; la nouvelle alerte
est ouverte aussi, et les alertes qui avaient été fermées le restent.

## Traiter un incident : acquitter, résoudre, rouvrir

Un incident a trois états, affichés dans une barre en haut de sa page de détail avec qui a fait chaque étape et quand :

| État | Signification | Comment on y entre |
|---|---|---|
| **Ouvrir** (ouvert) | personne ne l’a pris en charge | DENIS l’a ouvert, ou une nouvelle alerte l’a rejoint, ou quelqu’un l’a rouvert |
| **Acquitté** | quelqu’un s’en occupe | **Acquitter l'incident** (aucune raison nécessaire) |
| **Résolu** | une décision a été prise | **Résoudre…** : vous choisissez *Résolu*, *Faux positif* ou *Comportement attendu* (obligatoire) et pouvez ajouter une note |

Les boutons disent exactement ce qu’ils vont faire, car c’est la même phrase que l’historique enregistre : *Résoudre…* s’ouvre
avec « 12 alerte(s) ouverte(s) seront fermées avec cette décision ; 3 déjà fermée(s) gardent la leur ». Les règles :

* **Une décision descend vers les alertes de l’incident et nulle part ailleurs.** Acquitter ferme les alertes encore ouvertes comme
  vues (sans raison) ; résoudre leur donne votre disposition, y compris celles que cet incident a fermées quand il n’était
  qu’acquitté. Cela ne modifie jamais un constat, une tâche de travail ni un autre incident.
* **La décision antérieure d’une personne n’est pas écrasée.** Une alerte que quelqu’un a déjà fermée avec sa propre raison la
  conserve ; la boîte de dialogue les compte (« 3 déjà fermée(s) gardent la leur »).
* **Tout est consigné.** Chaque étape est une ligne d’un historique en ajout seul : qui, quand, de quoi vers quoi, la
  raison, votre note et, pour une alerte, qu’elle a été fermée *via l’incident n°12*. Elle est affichée sous **Décisions** dans
  l’incident et sous **Historique** dans chacune de ses alertes (**Décisions** là aussi avant la 4.6.0), conservée dans le journal d’audit (`incident.ack`, `incident.resolve`, `incident.reopen`)
  et, si vous avez activé le flux des incidents, chaque décision sur un incident est aussi envoyée à votre SIEM. Une note est un texte libre et
  est toujours affichée comme du texte.
* **Se tromper ne coûte pas cher à annuler.** **Rouvrir** remet l’incident à l’état ouvert en un clic (une note est facultative) et laisse
  une ligne ; les alertes qu’il avait fermées le restent, car c’était leur décision. Annuler l’acquittement d’une seule alerte fonctionne
  de la même façon : la décision antérieure reste dans l’historique.
* **Un statut que cette version ne connaît pas est laissé tel quel.** Un incident écrit par une version plus récente de DENIS (après un
  retour à une version antérieure, par exemple) avec un statut différent des trois ci-dessus ne permet aucune action : acquitter, résoudre et rouvrir
  répondent que le statut est inconnu et que DENIS doit être mis à jour vers la version qui l’a écrit, et une nouvelle alerte
  qui le rejoint ne le rouvre pas.

La liste des incidents propose les filtres *Ouvrir*, *Acquitté*, *Résolu* ou *Toutes* ; le badge de la barre latérale ne compte que les incidents ouverts au niveau
*Agir maintenant* ou *Examiner aujourd'hui*. Acquitter ou résoudre un incident ne retire pas ses alertes de l’historique de la page
Alertes : elles sont simplement acquittées, avec le nom de l’incident.

## Constats associés

Un incident est un dossier que quelqu’un traite ; un [constat](detection-rules.md#constats--des-problèmes-persistants-avec-une-solution) est un
état permanent qui reste vrai tant que sa cause n’a pas disparu. Ils sont liés, jamais fusionnés : **fermer un incident ne
ferme jamais un constat, et corriger un constat ne ferme jamais un incident.**

Les liens sont calculés quand vous regardez, à partir des appareils que concerne l’incident (l’appareil derrière chaque alerte, pas
l’appareil auquel une alerte a été appliquée) :

* La section **Constats associés** de l’incident liste les constats ouverts sur ces appareils (avec leur statut de risque accepté et leur
  tâche de travail, le cas échéant), et ceux qui ont été corrigés depuis le début de l’incident (« plus présent depuis le 2 oct. ») : une invitation
  à revoir l’incident, rien de plus. Un constat apparu seulement après la dernière alerte de l’incident est listé
  et le dit.
* **Suivre la correction…** à côté d’un constat crée une [tâche de travail](operations.md#suivre-une-correction--éléments-de-travail) qui retient qu’elle a été
  suivie depuis cet incident (« Depuis l’incident n°12 »), ce qui répond à la question « qu’avez-vous fait à ce sujet ».
* Quand vous résolvez un incident alors que certains constats associés sont ouverts sans tâche de travail, la boîte de dialogue le dit et propose
  **Suivre la correction…** ; elle ne vous arrête jamais.
* Dans l’autre sens, un constat sur la page **Constats** ou dans le panneau d’un appareil affiche **Vu dans l'incident n°12** pour
  chaque incident dans lequel cet appareil est apparu et qui est encore ouvert ou a été actif au cours des 30 derniers jours.

Vous ne voyez que des liens entre des éléments que vous avez le droit de lire : un incident d’un site que vous ne pouvez pas lire n’est jamais listé à côté d’un
constat, et un appareil d’un tel site n’apparaît jamais dans les constats d’un incident.

## Priorité : quoi faire en premier

Chaque incident reçoit l’une de quatre priorités, affichée en pastille colorée, à partir de deux choses que DENIS sait déjà à son sujet :
la **confiance** (à quel point la correspondance au schéma est sûre : élevée/moyenne/faible) et l’**impact** (ce qui est en jeu : le réseau
entier ou un processus physique/industriel tout en haut, puis un appareil critique, élevé, normal ou de faible
importance). La combinaison donne :

| | Priorité | Signification |
|---|---|---|
| 🔴 | **Agir maintenant** | confiance élevée et enjeux sérieux (ou l’un des deux poussé à l’extrême) : à regarder avant tout le reste |
| 🟠 | **Examiner aujourd'hui** | mérite toujours une attention le jour même, mais pas une urgence |
| 🟡 | **Examiner** | à regarder quand vous y arrivez |
| ⚪ | **Peut attendre** | confiance faible et enjeux faibles : probablement du bruit, mais enregistré au cas où ce n’en serait pas |

Depuis la 4.10.1, l’impact est le plus élevé de celui de l’appareil qui a agi **et de l’appareil qui a subi** : un
portable qui écrit sur un automate de niveau Purdue 1 est *Agir maintenant*, bien que le portable lui-même compte peu.
Un incident antérieur à la 4.10.1 est réévalué quand l’alerte suivante le rejoint.

La liste des incidents est triée d’abord par priorité ; *Agir maintenant* et *Examiner aujourd'hui* remontent donc toujours en tête, quel que soit
le moment de leur arrivée ; le badge de la barre latérale sur **Incidents** ne compte que ces deux-là. Cliquez sur un incident pour le tableau complet : une
chronologie de chaque alerte membre dans l’ordre, les appareils concernés, et les mêmes facteurs de score/confiance/impact
expliqués en une phrase.

## Évaluer les conséquences avec l’IA

Avec un fournisseur d’IA configuré et **Réglages → Fonctions d'IA → Conséquences d'incident** activé, la page de détail d’un incident
reçoit un bouton **Évaluer les conséquences avec l'IA** : au clic, il envoie les alertes propres à l’incident (types, scores, raisons,
anciennetés) et les appareils concernés (type, criticité, niveau Purdue et zone, jamais le responsable, le numéro de série, les étiquettes ni aucun
autre détail d’inventaire que vous avez saisi) au fournisseur que vous avez choisi, et vous montre ce qui pourrait raisonnablement arriver si on l’ignore,
les explications innocentes qui en feraient un sujet sans inquiétude, et le seul fait qui permettrait de trancher
dans un sens ou dans l’autre. C’est un second avis, clairement étiqueté, à côté de la priorité propre de DENIS fondée sur ses règles : jamais un remplacement,
et jamais ce qui déclenche une notification. Si la lecture de l’IA et la priorité propre de DENIS vont dans des sens différents, la
réponse le dit explicitement au lieu de laisser les deux côte à côte. Une alerte plus récente qui rejoint l’incident après
la rédaction d’une évaluation la marque comme périmée, avec la proposition de redemander. L’acquittement, la résolution ou la réouverture par une personne
ne le fait pas (depuis la 4.5.0 : auparavant, toute étape de ce genre faisait apparaître l’évaluation comme périmée).

**Réglages → Fonctions d'IA → Conséquences d'incident, automatiquement** (sans effet si le bouton ci-dessus n’est pas aussi activé) rédige cette
même évaluation en arrière-plan pour les incidents ouverts déjà au niveau *Agir maintenant* ou *Examiner aujourd'hui* : une fois qu’un incident
a cessé d’absorber de nouvelles alertes pendant cinq minutes, au plus une fois par incident à chaque changement, plafonné à 50 appels par jour
tous incidents confondus, de sorte que vous voyez la lecture de l’IA dès que vous ouvrez un incident grave au lieu d’attendre un clic.

## Le désactiver, et envoyer les incidents à l’extérieur

**Réglages → Notifications → Regrouper les alertes liées en incidents** (activé par défaut) est l’unique interrupteur pour
tout ce qui précède : le désactiver arrête immédiatement toute nouvelle corrélation ; les alertes elles-mêmes, et leur propre envoi à
vos canaux de notification, ne sont absolument pas touchées dans un cas comme dans l’autre ; les incidents existants restent tels quels.

Chaque canal de notification (Slack, Teams, e-mail, PagerDuty, …) choisit, dans son propre réglage de **Livraison**, entre
*Chaque alerte, individuellement* (par défaut) et *Regrouper les alertes liées en incidents* : ce dernier envoie un message au
moment où un incident s’ouvre ou s’aggrave, plus toute alerte qui n’en a jamais rejoint un ; jamais une répétition pour chaque alerte déjà
absorbée dans un incident déjà signalé. Depuis la 4.5.0, il envoie aussi un message quand une nouvelle alerte rouvre un
incident qu’une personne avait résolu (sous le score minimal propre au canal), pour que cette alerte ne soit pas silencieuse. Un incident dont
l’alerte la plus récente date de plus d’un jour quand DENIS la corrèle (corrélation réactivée après un moment, ou long
arrêt) est enregistré mais pas envoyé, comme la limite propre du flux alerte par alerte. PagerDuty et ServiceNow mettent à jour le même incident/ticket en cas d’aggravation
au lieu d’en ouvrir un nouveau. Voir [Alertes sortantes](alerting.md) pour les canaux eux-mêmes.

L’export SIEM/journaux suit la même idée : activez le flux **Incidents** (Réglages → Intégrations) pour envoyer un enregistrement par
incident ouvert, aggravé, acquitté, résolu ou rouvert (avec son statut et, pour un incident résolu, comment il s’est terminé),
à côté ou à la place du flux des alertes individuelles ; voir [Export](export.md).

## API

`GET /api/incidents` les liste (filtrés par site comme tout le reste ; par pages avec `?limit=`) ; `GET
/api/incidents/{id}` en renvoie un avec sa chronologie complète et ses constats associés ; `POST
/api/incidents/{id}/ack`, `/resolve` (avec une `reason` obligatoire) et `/reopen` prennent les décisions ci-dessus ;
`GET /api/incidents/{id}/log` et `GET /api/events/{id}/log` lisent l’historique. L’historique a sa propre durée de
conservation (3 ans par défaut, les administrateurs peuvent la modifier ou le garder pour toujours sous *Réglages →
Données → Conservation des données*) et survit aux alertes et aux incidents : chaque ligne d’alerte enregistre le
type, la gravité, le score, l’appareil et le site de l’alerte, de sorte que « qui a fermé l’alerte 123, quand et
pourquoi » reste une question à laquelle on peut répondre après son expiration. `PUT /api/incidents/settings` bascule
l’interrupteur de regroupement ci-dessus. Voir la [référence de l’API](api.md).

## Détails provenant de la console

Explications qui étaient auparavant imprimées sur les écrans de la console. La console affiche une version courte derrière le petit bouton (i) placé après le libellé qu’il explique ; « Plus dans la documentation » y mène ici.

* DENIS corrèle en arrière-plan les alertes liées en incidents à schéma nommé (la page Incidents). Désactiver cela arrête immédiatement la corrélation ; les alertes et leur propre envoi ne sont touchés dans aucun cas.

<!-- source-sha256: e497632b508c65a80282db3a404fd34bcd0a0408807d8e9c6ee03da769435532 -->
