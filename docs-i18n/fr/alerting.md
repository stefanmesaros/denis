# Alertes sortantes : faire parvenir les alertes à votre équipe

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/alerting.md) fait foi.*

Les alertes apparaissent toujours dans la console. Les **Alertes sortantes** (*Réglages → Notifications*, administrateurs) les envoient aussi à l’extérieur, pour que personne ne soit obligé de
surveiller la console. Ajoutez autant de canaux que vous voulez ; chacun a son propre score minimal.

| Canal | Ce qu’il vous faut | Remarques |
|---|---|---|
| **Slack** | une URL d’*Incoming Webhook* | un message par alerte avec l’appareil, pourquoi elle a obtenu ce score et quoi faire |
| **Microsoft Teams** | une URL de webhook créée par **Workflows** (« Send webhook alerts to a channel », ou un flux déclenché par *When a Teams webhook request is received*) | envoyé comme Adaptive Card. Microsoft a retiré les anciens Office 365 Connectors ; utilisez donc Workflows |
| **Discord** | une URL de webhook de salon | les mentions sont désactivées, de sorte qu’un appareil nommé `@everyone` ne peut notifier personne |
| **PagerDuty** | une clé d’intégration *Events API v2* | pour l’astreinte. Le score minimal par défaut est 70 ; les répétitions concernant le même appareil se fondent dans un seul incident ; la gravité correspond à critical / error / warning / info |
| **Pushover** | un jeton d’application (pushover.net/apps) et votre clé d’utilisateur ou de groupe | notifications push sur téléphone. Les alertes *élevées* partent en priorité haute (elles ignorent les heures de silence), les moyennes en normale, les faibles en basse ; rien ne demande d’accusé de réception |
| **ntfy** | l’adresse de votre sujet, comme `https://ntfy.sh/your-topic` (ou un sujet sur votre propre serveur ntfy) ; un jeton d’accès si le sujet est protégé | notifications push sans compte. La priorité suit la gravité (urgente à partir d’un score de 90). Sur le serveur public, le nom du sujet est le seul secret : faites-le long et aléatoire. Un jeton n’est jamais envoyé en `http://` simple |
| **E-mail** | un serveur SMTP (STARTTLS ou TLS), des adresses d’expéditeur et de destinataire | courrier en texte brut avec le même contenu |
| **Jira** | l’adresse de votre site Jira, l’e-mail du compte, un jeton d’API et une clé de projet | crée un véritable ticket par alerte via l’API REST Cloud. DENIS ne le met jamais à jour ni ne le ferme ensuite : cela se fait dans Jira comme pour tout autre ticket |
| **ServiceNow** | l’adresse de votre instance, un nom d’utilisateur et un mot de passe | crée un véritable incident par message via la Table API. La gravité correspond à l’urgence et à l’impact. DENIS ne recherche ni ne met à jour un incident créé auparavant : chaque message est un nouvel incident, et les répétitions concernant le même appareil ou la même action portent le même `correlation_id` (la même clé que celle de PagerDuty), de sorte qu’une règle métier ou un filtre sur ce champ dans ServiceNow peut les regrouper |
| **Webhook générique** | toute URL qui accepte un POST JSON | Mattermost, Zapier, votre propre code. Secret de signature facultatif |

Appuyez sur **Test** sur un canal pour envoyer un message d’essai et voir immédiatement s’il fonctionne.

## Une par une, ou regroupées en incidents

Chaque canal a aussi son propre choix de **Livraison** :

* **Chaque alerte, individuellement** (par défaut) : un message par alerte, comme décrit ci-dessous.
* **Regrouper les alertes liées en incidents** : un message au moment où un [incident](incidents.md) s’ouvre, s’aggrave ou est
  rouvert, plus toute alerte qui n’en a jamais rejoint un. Une alerte déjà absorbée dans un incident déjà signalé
  à ce canal n’envoie jamais de second message. Une alerte qui rejoint un incident dont le canal n’a jamais entendu parler (l’incident
  s’est ouvert sous le score minimal du canal, ou son message a été abandonné ou annulé) est envoyée à part,
  pour qu’une alerte grave ne soit jamais avalée par un incident bénin (4.5). PagerDuty met à jour le même incident en cas d’aggravation au lieu d’en ouvrir un nouveau, la
  même idée que son propre regroupement des répétitions ci-dessous ; un incident ServiceNow créé pour une aggravation porte le même
  `correlation_id` que le premier.

Désactiver complètement les incidents (**Regrouper les alertes liées en incidents** en haut de *Réglages → Notifications*, activé par
défaut) ne touche pas à la livraison : cela signifie seulement qu’il n’y a jamais rien à regrouper pour un canal réglé sur « regroupées » ;
ce canal se comporte donc silencieusement comme « individuellement » jusqu’à ce que les incidents soient réactivés.

## Ce qui est envoyé, et quand

* Seulement de vraies alertes (pas les événements `info` de bas niveau) au niveau du **score minimum** du canal ou au-dessus. Deux messages
  d’entretien sont décidés par le seul réglage *Quelles alertes* du canal, quel que soit son score minimum (4.5) : le résumé quotidien
  (uniquement sur un canal « importantes seulement », quand il nomme un nouveau fournisseur d’un appareil d’infrastructure ou industriel) et
  les avertissements de licence (*la licence expire bientôt*, *délai de grâce*). Leurs scores (10 à 55) ne disent rien d’un danger,
  et un canal par défaut (minimum 50, PagerDuty 70) ne les recevrait autrement jamais. Le webhook de la ligne de commande garde
  son `--webhook-min-score`.
* **Un message par alerte**, sauf si plus de cinq attendent pour un canal ; elles partent alors en **un seul récapitulatif**
  listant les plus graves. Une tempête d’alertes n’inonde jamais un salon de discussion. (Ceci est le comportement alerte par alerte ; un canal réglé
  pour livrer des incidents regroupés suit à la place la règle ci-dessus.)
* Un canal en panne ne perd pas d’alertes : il réessaie avec une pause croissante (jusqu’à 15 minutes) et rattrape son retard
  quand il revient, aussi après un redémarrage de DENIS ou la reprise par un autre nœud. Les alertes de plus de 24 heures ne sont pas envoyées en retard :
  elles sont marquées comme non remises, comptées et listées sous *Envois* (ci-dessous). **La livraison a lieu au moins une fois, jamais
  exactement une fois.**
* Un nouveau canal commence à partir de *maintenant* ; il ne rejoue pas l’historique.
* **Les données de démonstration ne sont jamais envoyées.** Les alertes de *Charger les données de démonstration* (Réglages → Données) sont fictives : aucun canal, aucun export SIEM ou
  syslog et aucune liaison MSP ne les reçoit, y compris sur une installation qui ne contient que la démonstration (4.9.0 ; vérifié par
  des tests en cours de processus). Elles restent affichées dans la console et dans le résumé quotidien comme décrit ci-dessous.
* **Une alerte dont la gravité est relevée atteint un canal qui l’avait écartée (4.9.0).** Quand DENIS relève la gravité d’une alerte parce qu’un fait
  est arrivé après elle (la règle sur les tunnels, [règles de détection](detection-rules.md)), un canal dont le score minimum ou
  le réglage *importantes seulement* avait écarté l’alerte à son premier score la reçoit une fois au score plus élevé, comme un message
  d’alerte ordinaire avec une ligne « Raised from » (par exemple `Raised from: MEDIUM 55`). Elle n’est envoyée qu’une fois : le message est
  identifié par l’alerte et le canal, de sorte qu’une répétition, un redémarrage ou la reprise par un autre nœud ne l’envoie pas de nouveau. Un
  canal qui a déjà envoyé l’alerte (ou qui l’a encore en attente) n’est pas prévenu une seconde fois : un deuxième message sur la même
  alerte ne ferait que la répéter. Les autres filtres s’appliquent toujours (mode maintenance, date de mise en sourdine d’un appareil, ancienneté de 24 heures,
  regroupement en incidents, données de démonstration). Le relèvement d’une alerte que le canal n’a pas encore lue ne demande rien de plus : le canal
  la lit telle qu’elle est maintenant. Un canal ajouté après le relèvement ne la reçoit pas (vérifié par des tests en cours de processus). Sous
  *Envois*, un tel message se lit *Alerte #n, relevée*.
* **Mode maintenance** (*Réglages → Notifications*) : fait taire *tous* les canaux de 30 minutes à 7 jours pendant des travaux planifiés. Une
  bannière s’affiche sur chaque écran tant qu’il est actif, et les alertes et avis levés entre-temps **ne** sont **pas** envoyés ensuite.
  Les messages qui attendaient déjà quand il a commencé (une alerte réessayant vers un destinataire en panne, un résumé
  hebdomadaire) sont retenus, pas abandonnés, et partent quand la maintenance se termine, sauf s’ils ont alors plus de 24 heures (4.5).
  Si DENIS ne peut pas lire ou comprendre le réglage de maintenance (la base de données ne répond pas, ou la valeur enregistrée est endommagée), il ne devine pas « désactivé » : ces messages attendent comme en maintenance, sont envoyés dès que le réglage peut être lu, et la page Santé nomme *Réglage de maintenance pour les notifications* après trois tentatives échouées de suite. Les messages d’application et MSP sont envoyés pendant la maintenance comme avant, de même que le flux SIEM des **incidents** : c’est un
  export, comme le flux des événements SIEM, que le mode maintenance n’arrête pas non plus.
* **Faire taire un appareil** : dans le formulaire de modification d’un appareil, *Suspendre les notifications jusqu'au* une date (jusqu’à la fin de ce jour dans le
  fuseau horaire propre du site, ou celui de la console pour le réseau de la console ; avant la 4.5, la journée se terminait à minuit UTC).
  Les alertes de l’appareil s’affichent toujours dans la console.
* **Désactiver un canal** (puis le réactiver) annule ses alertes en attente (elles reviennent à partir de la place du canal dans le
  flux des alertes, qui n’avance pas tant qu’il est désactivé) mais **retient** ses messages d’application et MSP : ils sont envoyés dès que
  le canal est réactivé, ou abandonnés après 24 heures (4.5 ; auparavant, ils étaient annulés pour de bon). **Supprimer** un
  canal annule tout ce qui l’attend.
* Modifier l’adresse d’un canal envoie ce qui l’attend encore à la nouvelle adresse.
* Chaque modification des canaux et du mode maintenance figure dans le journal d’audit.

## Ce qu’est devenue une notification

Chaque message vers un canal (une alerte, un récapitulatif, un incident, un avis d’application ou un avis système) est écrit dans une file de la
base de données et envoyé depuis celle-ci ; vous pouvez donc voir où il en est.

![Réglages, Notifications : chaque canal avec ce qui attend et ce qui a été remis en 24 heures, et la liste Envois](../../docs/img/settings-notifications.png)

* **Sur une alerte ou un incident**, la boîte de dialogue a un bloc **Notifications** : une ligne par canal avec l’état en toutes lettres
  (*Remise 12:03*, *En attente, prochain essai dans 4 minutes*, *Non remise : trop ancienne au moment de l'envoi*, *Dans un
  récapitulatif de 7 alertes, remise 12:05*), le nombre de tentatives et la clé du ticket quand le destinataire en a donné une. Un canal
  qui n’est pas listé n’a pas pris l’alerte : son score minimum, son réglage *Quelles alertes*, le mode maintenance ou un appareil
  mis en sourdine l’ont écartée. Toute personne qui peut lire l’alerte voit le canal et l’état ; le texte d’erreur du destinataire est
  réservé aux administrateurs.
* **Réglages → Notifications** montre, pour chaque canal, combien de messages attendent et depuis combien de temps, combien ont été
  remis et combien ont été abandonnés au cours des 24 dernières heures, le dernier succès et la dernière erreur. Ces chiffres viennent
  de la base de données ; ils survivent donc à un redémarrage. **Renvoyer celles non remises** retente les messages abandonnés d’un canal
  (alertes de 7 jours au maximum). La liste **Envois** ci-dessous montre la file, les plus récents d’abord, filtrée par canal et
  par état, et chaque ligne en attente ou abandonnée a un bouton **Renvoyer**. **Test** envoie toujours un message immédiatement et n’est pas dans la
  file.
* **Nouvelles tentatives :** un envoi échoué est retenté après 15 secondes, puis avec une pause doublée jusqu’à 15 minutes. Un destinataire
  qui dit *réessayez plus tard* (HTTP 429 ou 503 avec `Retry-After`) est obéi jusqu’à 15 minutes. Un refus que davantage
  de tentatives ne guériront pas (mauvaise clé ou URL : 400, 401, 403, 404, 413) est abandonné après trois essais ; modifier le
  canal donne un nouvel essai à ses messages abandonnés récents. Les réponses de Telegram sont lues de la même façon (4.5) : un
  bot bloqué, un jeton révoqué, une discussion qui n’existe pas et un canal pas encore appairé sont des refus ; le
  *retry after N* propre à Telegram est respecté.
* **Modifier un canal e-mail :** un champ de mot de passe vide conserve le mot de passe enregistré (4.10.1 ; auparavant,
  la console en envoyait un vide, ce qui le supprimait : si le courrier s’est arrêté après que vous avez modifié le
  canal, saisissez de nouveau le mot de passe).
* **Telegram** (*Réglages → Notifications*, 4.10.1) : collez le jeton d’un bot créé avec @BotFather. Le canal n’envoie
  rien tant que son chat n’est pas appairé sous *Autopilot → Approbation par téléphone*.
* **Récapitulatifs vers PagerDuty :** chaque récapitulatif (une tempête d’alertes, un arriéré) est son propre incident PagerDuty, et le récapitulatif
  d’un arriéré porte la gravité et le score de l’alerte la plus grave qu’il contient, pas de la première (4.5).
* Le **Test** d’un canal PagerDuty résout l’incident d’essai juste après l’avoir ouvert ; un test vers le webhook générique
  porte un `delivery_id` et un en-tête `Idempotency-Key` (`test-<time>`) comme un vrai message (4.5). Un test vers Jira ou
  ServiceNow crée un véritable ticket.
* **Une inondation :** quand un canal a déjà 50 messages en attente, les nouvelles alertes qui lui sont destinées sont fondues en un seul récapitulatif qui les
  compte ; à 1 000 messages en attente pour un canal (20 000 pour tous), les nouveaux sont refusés et comptés. Les messages d’application et
  MSP ne sont jamais fondus et partent en premier, dans leur propre voie, devant le flux des alertes.
* La page **Santé** avertit quand quelque chose a été abandonné au cours de la dernière heure, quand le plus ancien message d’un canal attend depuis plus de
  15 minutes, et quand des messages ont été refusés parce que trop attendaient.
* Le flux SIEM des **incidents** (voir [export SIEM](export.md)) utilise la même file, comme un canal appelé *Flux des incidents
  vers le SIEM*, affiché en lecture seule dès qu’il a eu un enregistrement.

## Quelles alertes reçoit un canal : toutes, ou importantes seulement

Chaque canal a un réglage **Quelles alertes** :

* **Importantes seulement** (par défaut pour un nouveau canal) envoie ce qui mérite d’interrompre quelqu’un : un score de 70 ou
  plus, les types qui ne sont jamais gardés discrets (correspondance avec une liste de menaces, annonce DHCP ou de routeur pirate, changement d’option
  DHCP, épuisement DHCP, changement de résolveur, diffusion en éventail, conflit d’adresses sur la passerelle, violations de segmentation et
  semblables) à partir de la gravité moyenne, un conflit d’adresses, les commandes de contrôle et d’écriture industrielles, et un nouvel appareil inconnu
  à partir d’un score de 50. Le résumé quotidien n’est envoyé que lorsqu’il nomme un fournisseur qu’un appareil d’infrastructure ou industriel
  n’avait jamais utilisé. Les événements courants ne sont jamais envoyés : ils sont dans la console et dans le résumé quotidien.
* **Toute alerte à partir du score minimal** est ce qu’un canal a toujours fait. Un canal qui existait avant ce
  réglage le conserve ; la mise à niveau ne change rien à ce que reçoit un récepteur d’astreinte tant que vous ne le modifiez pas sur le canal.

Un canal qui ne prend que le résumé quotidien, ou dont la politique est *Autopilot*, ne reçoit aucun message sur les
incidents (4.10.1) : le résumé et les propres messages d’Autopilot les portent. Un canal qui ne prend que les alertes
importantes et qui est réglé sur les incidents ne reçoit un incident que lorsqu’au moins une de ses alertes est
importante ou que sa priorité est *agir maintenant* (4.10.1 ; auparavant, tout incident à partir du score minimal du
canal). Un incident qui passe à *agir maintenant* plus tard est envoyé à ce moment-là, et une alerte importante qui
rejoint un incident que le canal n’a pas reçu est envoyée seule.

## Autopilot et vos canaux

[Autopilot](autopilot.md) (expérimental, désactivé par défaut) trie les alertes entre « interrompre maintenant », le point
quotidien, le rapport hebdomadaire et « classé », et vous demande avant de changer quoi que ce soit. Il ne change pas
ce que font vos canaux : un canal garde la politique que vous lui avez donnée (toutes les alertes, ou importantes seulement) exactement
comme avant, et en mode fantôme rien n’est envoyé du tout. Ce qu’Autopilot ajoute aux messages est une
explication d’une ligne, une réponse proposée et le point quotidien, et il utilise le même test « importantes seulement »
que la politique propre d’un canal, de sorte que les deux ne sont jamais en désaccord sur ce qui est important.

Une alerte que vous avez demandé à Autopilot d’accepter comme normale pour un appareil n’est **pas** abandonnée : elle est enregistrée comme
une entrée discrète et listée dans le résumé quotidien (voir « Ce que DENIS garde discret » ci-dessous), et la page Règles
liste chacune de ces acceptations avec son expiration et un bouton pour la reprendre.

## Ce que DENIS garde discret

Un événement courant (une nouvelle adresse d’un fournisseur qu’un appareil utilise déjà, des ports pair à pair aléatoires, un téléphone absent,
un volume bien à l’intérieur de ce qu’un appareil envoie habituellement, et similaires) n’est ni supprimé ni caché : il est **gardé discret**. Il est enregistré comme un
événement `info` avec la trace du motif (`raw_details.quiet` : le code de la raison, le profil de discrétion de l’appareil, une phrase simple
et ce qu’il aurait été), il est compté, et il est listé dans le **résumé quotidien**. Rien de discret n’est jamais poussé
vers un canal.

* **Afficher les discrètes** sur la page Alertes liste les événements discrets sur place, grisés, chacun avec sa raison. La ligne au-dessus de la
  liste dit combien d’alertes demandent à être examinées et combien ont été gardées discrètes aujourd’hui.
* **Le résumé quotidien** est un rapport enregistré par site et par jour local (le Tableau de bord montre celui d’hier, sa boîte de dialogue
  montre chaque appareil : ce qu’il a levé, ce qui a été gardé discret et pourquoi, quels fournisseurs il a atteints et lesquels
  étaient nouveaux). Ce sont des données, pas une alerte : il n’est pas compté comme une alerte ouverte et ne prend pas part aux incidents.
* **Raisons**, dont les codes ne changent jamais : `known_owner`, `p2p_udp`, `port_coincidence`, `off_scope_private`,
  `smb_fallback`, `within_peak`, `profile_floor`, `same_device`, `known_pair`, `mac_rotation`, `personal_presence`,
  `personal_hours`, `learning_digest`, `watch_quiet`.
* **Jamais gardés discrets :** quels que soient le profil, le responsable ou le réglage, une correspondance avec une liste de menaces, un serveur DHCP pirate ou
  une annonce de routeur, un changement d’option DHCP, un épuisement DHCP, un changement de résolveur, une diffusion sortante en éventail, un balayage de votre
  réseau, les commandes de contrôle et d’écriture industrielles, les violations de segmentation, un nouvel appareil sur un port surveillé, un
  changement d’empreinte, un conflit sur l’adresse de la passerelle et un nouvel appareil avec une MAC de fabricant sont toujours levés. Il en va de même de
  tout événement avec un port risqué, une adresse d’une liste de menaces, 10 Mo ou plus vers un nouveau fournisseur ou 200 Mo ou plus en cinq minutes
  depuis un appareil qui n’est pas un serveur.
* **Les profils de discrétion** (standard, objet connecté cloud, personnel, infrastructure, industriel) décident quels événements courants sont gardés
  discrets pour un appareil. DENIS en suggère un d’après le type d’appareil ; changez-le sur le panneau de l’appareil. La page Règles
  liste chaque profil, combien d’appareils l’ont et ce qu’il change.
* **Autoriser ce fournisseur pour cet appareil** (dans la boîte de dialogue d’une alerte) : enregistre un fournisseur comme un que cet appareil utilise, de sorte que ce qu’il fera ensuite est
  gardé discret. Cela n’ajoute aucune exception et figure dans le journal d’audit. Un administrateur peut l’autoriser pour tous les appareils d’un
  profil. **Acquitter toutes les alertes similaires** ferme toutes les alertes ouvertes du même type concernant le même fournisseur sur les
  7 derniers jours (jamais pour les types ci-dessus).
* **C'est normal** (boîte de dialogue d’une alerte ; éditeurs et administrateurs) : acquitte l’alerte comme comportement attendu et
  enregistre une exception de 90 jours (de 1 à 365 ; un administrateur de toute l’installation peut aussi choisir *Sans expiration*,
  avec un avertissement : cela masque définitivement les alertes ultérieures du même type tant qu’elle n’est pas retirée, 4.6.2). *Cette règle sur cet
  appareil*, *cette règle, cet appareil et cette
  destination*, ou *tout ce qui est ordinaire sur cet appareil*. Une alerte ultérieure couverte est gardée discrète (raison
  `owner_exception`, avec l’auteur de l’exception), jamais abandonnée : **Afficher les discrètes** la liste, le résumé quotidien et les
  compteurs la comptent, et `GET /api/rules/normal/suppressed` les liste par exception. Retirez une exception sur la page
  Règles (administrateurs) et la règle alerte de nouveau ; à son expiration, il en va de même. Elle ne couvre jamais les types ci-dessus
  qui ne sont jamais gardés discrets, les alertes de revendication d’adresse et de nouvel appareil, une alerte avec un port risqué, une adresse d’une liste de menaces ou
  un transfert volumineux, vos propres règles (elles ont leurs propres exceptions) ni une alerte industrielle de gravité élevée ; le
  choix « tout l’appareil » ne couvre non plus aucune alerte industrielle ou de gravité élevée. Pour une alerte qu’elle ne peut jamais couvrir, la boîte de dialogue le dit et explique pourquoi dès son ouverture, sans formulaire (4.10.1) ; un administrateur y trouve à la place le moyen de *Rendre cette règle muette pour cet appareil…*, dont les alertes ne sont alors plus du tout enregistrées.
* **À quelle fréquence chaque règle a donné lieu à une action** : DENIS conserve, par règle et par jour, combien d’alertes ont été levées, gardées discrètes,
  acquittées comme résolues, fausses ou attendues, fermées automatiquement ou placées dans un incident, et combien personne
  n’a examinées au bout d’une semaine. Ce sont des comptages seulement (aucune adresse), conservés 400 jours quelle que soit la durée de conservation des événements.
  Vos propres règles sont comptées une par une. `GET /api/rules/outcomes` (et `.csv`) les lit.
* **Les règles désactivées** ne jugent rien ; elles ne lèvent donc rien et aucun de vos canaux n’en entend parler : une règle nouvelle dans une
  version arrive désactivée (voir [Nouvelles règles d’une version](detection-rules.md#nouvelles-règles-dune-version)). Les essais, qu’avait la 4.4.0, ont été
  retirés en 4.4.1 ([Essais (retirés en 4.4.1)](detection-rules.md#essais-supprimés-en-441)).
* **Fermer automatiquement les alertes faibles** (*Réglages → Notifications → Alertes courantes discrètes*, désactivé par défaut) : une alerte faible qui
  ne s’est pas reproduite (même appareil, type et fournisseur) depuis 3 à 30 jours (7 par défaut) est acquittée par le système.
  L’historique de l’alerte le dit, et cela peut être annulé. Les alertes moyennes et élevées, les types ci-dessus et les alertes d’un incident
  que personne n’a encore résolu (ouvert ou acquitté, quelle que soit l’ancienneté de son début) ne sont jamais fermés ainsi.
* **L’interrupteur d’arrêt** : *Garder les événements courants discrets* dans le même cadre. Désactivé, chaque événement est levé comme une alerte, comme avant.
  Il s’applique en quelques secondes.
* La liste des alertes est ordonnée par **priorité** par défaut : d’abord les alertes d’un incident, puis les types qui ne sont jamais
  gardés discrets, puis le score le plus élevé, puis la plus récente.
* `GET /api/quiet/counters`, `GET /api/digest` et `GET/PUT /api/noise` lisent et modifient tout cela
  (voir la référence de l’API) ; `/metrics` a `denis_alerts_quieted_total{kind,reason}` et `denis_digest_devices` (le résumé le plus récent de chaque site, additionnés).

Hors ligne, l’outil de rejeu du bruit propre au projet rejoue cette couche de politique sur un export CSV d’alertes, et un second outil
rend un export partageable en toute sécurité. Aucun des deux ne fait partie du paquet de la version.

## Messages sur les actions d’application

Quand DENIS bloque, met en quarantaine, lève ou prolonge quelque chose, ou qu’un blocage se termine à l’échéance, chaque canal activé
reçoit un message, quel que soit son score minimum et même en mode maintenance. Le titre dit ce qui s’est passé
(`Blocked: laptop-anna`, `Released: …`, `Block extended: …`, `Block ended on schedule: …`,
`Block ended later than planned: …`, `Check: …` quand le
changement n’a pas pu être confirmé). Les lignes nomment :

* l’appareil : son nom, le nom d’hôte que DENIS a appris sur votre réseau, son adresse IP et son adresse MAC ;
* pour un flux ou une adresse hors de votre réseau : l’adresse, son nom DNS inversé, son pays (un drapeau et le
  code du pays dans les messages de discussion et push, le nom du pays dans les e-mails et les tickets) et le propriétaire du réseau. Ceux-ci
  viennent de l’enrichissement IP que DENIS conserve déjà (Réglages → Capture → Intelligence réseau) : l’envoi d’un
  message n’attend jamais
  une recherche, et une adresse interne n’est jamais recherchée. Un nom inversé pas encore connu est demandé
  en arrière-plan (au plus 30 adresses par minute, seulement quand le DNS inversé est activé) ; il peut donc manquer dans le
  premier message ;
* le pare-feu ou le commutateur, l’heure de fin, qui l’a fait (une personne, une politique d’automatisation, Autopilot ou la planification) et
  le motif que cette personne a écrit.

Deux options par canal (**Modifier…**) : **Omettre le motif et la personne** (pour un canal que beaucoup de gens lisent) et
**Messages plus courts** (sans adresse MAC ni propriétaire du réseau). Avec Pushover, le message renvoie vers l’action quand DENIS
connaît sa propre adresse (`--public-url`). PagerDuty fond tous les messages sur une action dans un seul incident ;
ServiceNow crée pour chaque message son propre incident avec la clé de l’action comme `correlation_id`. **Omettre le motif
et la personne** les retire aussi des détails qu’un webhook générique reçoit (`by`, `reason` et autres), et
les messages sur les ports de commutateur ne nomment la personne que sur leur propre ligne *By*.

## Le centre de notifications

La cloche de la barre supérieure, entre le commutateur clair/sombre et votre compte, liste ce que vous devriez savoir : les actions que DENIS
a prises ou n’a pas pu confirmer, les blocages levés, prolongés ou terminés, ce qu’ont fait l’automatisation ou Autopilot, la limite
horaire d’actions atteinte, un connecteur que DENIS n’a pas pu joindre, les changements de l’interrupteur d’arrêt, des interrupteurs de labo et de
la liste des appareils auxquels ne jamais toucher, un site dont l’agent a cessé de rapporter, une sauvegarde échouée, une mise à jour disponible ou
installée, la licence, et un MSP qui ouvre une session distante. Une interface de capture qui tombe puis revient y
apparaîtra aussi.

* Le nombre sur la cloche compte ce que vous n’avez pas lu (rouge quand quelque chose demande une action). Un avis est lu quand vous
  l’ouvrez ou choisissez **Tout marquer comme lu** ; ouvrir la cloche ne marque rien.
* **Tout afficher** ouvre la liste complète avec des filtres par catégorie, gravité et non lus. Sous **Afficher dans la cloche**, vous pouvez
  masquer des catégories de votre propre cloche (les canaux les envoient toujours). Une session distante MSP est toujours affichée.
* Chacun voit ce que son rôle permet sur les sites qu’il peut lire. Les messages sur l’application et l’automatisation (ce
  qui a été bloqué, par qui et pourquoi, sur quel pare-feu ou commutateur, la limite horaire) sont réservés aux administrateurs, comme les
  pages d’actions ; les éditeurs voient aussi les interfaces de capture et les sites qui ont cessé de rapporter ; les administrateurs voient tout,
  y compris les avis sur les connecteurs, la licence, les sauvegardes, les mises à jour et le MSP. Un avis appartient au site de l’appareil, du commutateur
  ou du connecteur qu’il concerne. Chaque technicien MSP a son propre état de lecture et ses préférences de cloche, et marquer comme lu est
  permis au niveau *Lecture* du MSP.
* Le même texte part vers les canaux. Les répétitions sont fondues en une entrée avec un compte et ne sont pas renvoyées. Un
  message d’application est envoyé à tous les canaux immédiatement ; les autres avis respectent le score minimum d’un canal et le
  mode maintenance, et les avis purement informatifs (une mise à jour disponible) ne sont affichés que dans la cloche. Un canal
  reçoit au plus 30 avis ordinaires en dix minutes, puis un message disant que d’autres attendent ; les messages d’application et MSP
  (session distante MSP comprise) et, depuis la 4.5, chaque avis `high` (une sauvegarde échouée, un connecteur que DENIS
  ne peut pas joindre) ne sont jamais retenus par cette limite et ne comptent pas dans celle-ci. La limite est comptée en mémoire et
  repart après un redémarrage. Quand DENIS ne peut pas lire la liste des canaux (la base de données ne répond pas, ou le secret scellé
  d’un canal ne peut pas être ouvert, par exemple après une restauration avec une autre clé) ou les modifications d’appareils, un avis n’est pas pris
  comme « pour personne » : il reste *En attente d'envoi*, le journal dit pourquoi, et il est envoyé une fois la liste lisible (4.6.2).
* Chaque avis dit sous lui s’il a atteint les canaux (4.5) : *En attente d'envoi*, *Envoyé aux canaux*, *Pas
  remis à tous les canaux*, *N'a pu être remis à aucun canal* ou *Non envoyé : le mode maintenance était actif*. Un
  avis affiché seulement dans la cloche, ou qu’aucun canal ne prend, ne dit rien.
* PagerDuty : un avis qui ne concerne pas une action ni un appareil (un connecteur que DENIS ne peut pas joindre, un site hors ligne) utilise
  sa propre clé, `denis-notice-<key>`, et l’avis qui met fin à la condition (le site est de retour) résout l’incident.
  Un rétablissement si court que DENIS ne l’affiche que dans la cloche ne le résout pas : résolvez-le dans PagerDuty. Une condition
  qui se termine sans message propre (un connecteur qui répond de nouveau, une interface de capture désactivée, un site
  qui est supprimé) résout son incident PagerDuty avec la même clé depuis la 4.5 ; les autres canaux ne reçoivent rien.
* Une sauvegarde qui échoue donne un avis par jour. Un site qui était hors ligne quand DENIS a redémarré reste connu comme
  hors ligne ; l’avis d’un site supprimé est clos. Les sites des données de démonstration ne rapportent jamais et ne sont jamais annoncés
  comme hors ligne (4.5), et le résumé quotidien omet les appareils de démonstration quand de vrais appareils sont présents (une installation avec la seule
  démonstration les montre), comme le font les rapports.
* Les avis sont conservés 90 jours (un avis encore en vigueur, comme un site hors ligne, jusqu’à sa fin).

### Avis d’infrastructure (4.6.0)

*Infrastructure* est une catégorie du centre de notifications (la cloche et ses filtres), utilisée par l’[état des ports](switches.md#état-des-ports--trafic-erreurs-et-redémarrages-expérimental-460)
(Expérimental) : une liaison surveillée qui est tombée, un commutateur qui a redémarré, un commutateur qui ne peut pas être lu depuis ce serveur, et
les marques *errors* et *très chargé* sur un port. Ce sont des **avis, pas des alertes** : ils n’ont pas de score, n’ouvrent jamais d’incident,
ne démarrent jamais de règle de détection, de réponse, de suggestion de blocage ou de proposition d’Autopilot, et ne changent jamais rien sur un
commutateur. Quel avis parvient à quelle personne et à quel canal est indiqué dans le tableau sous
[ce qui est annoncé](switches.md#état-des-ports--comment-un-commutateur-est-lu-et-ce-qui-est-annoncé-460). Comme toute catégorie, elle peut être
masquée de votre propre cloche sous *Afficher dans la cloche* ; les canaux l’envoient toujours.

### Le disque contenant les données de DENIS a disparu (4.10.0)

Seulement quand les données ont été déplacées sur un autre disque ([Garder les données sur un autre disque](operations.md#conserver-les-données-sur-un-autre-disque--denis-storage-4100-expérimental), Expérimental) :
quand ce disque disparaît pendant que DENIS tourne, chaque canal activé reçoit un message (`kind` `storage_lost`, gravité élevée) et DENIS s’arrête. Il
est envoyé quels que soient le score minimum, la politique et le mode maintenance du canal, une seule fois et sans nouvelle tentative, car la liste des messages à envoyer se trouve elle aussi sur ce disque.

## Le webhook générique

Le corps est en JSON :

```json
{
  "version": 1, "sent_at": 1789940568, "test": false,
  "event":  { "id": 42, "type": "new_port", "severity": "high", "score": 80, "timestamp": 1789940560,
              "summary": "…", "reasons": ["+40 …"], "details": { } },
  "device": { "id": 7, "name": "Reception printer", "ip": "10.0.0.5", "mac": "00:11:22:33:44:55", "site": null },
  "advice": "What to do about this kind of alert…"
}
```

Un message sur une action d’application ou un autre avis (voir ci-dessous) porte aussi `subject` (`asset_id`, `name`,
`hostname`, `ip`, `mac`, `external`, `action_id`), `title`, `lines` (`label` et `value`) et, quand l’adresse
de la console est connue, `link`. Les champs ci-dessus sont inchangés.

Si vous définissez un **secret de signature** (16 caractères ou plus), chaque requête porte `X-Denis-Signature: sha256=<hex>`, le
HMAC-SHA256 du corps exact de la requête. Vérifiez-le par une comparaison à temps constant avant de faire confiance au message,
et utilisez `sent_at` pour rejeter les anciens rejeux.

Un message retenté (le destinataire était en panne, ou DENIS a redémarré avant de savoir que le message était arrivé) est renvoyé
avec le même en-tête **`Idempotency-Key`**, et son corps porte `delivery_id` (la même valeur) et `event_id` (l’identifiant
de l’alerte ou de l’incident concerné), tous deux à l’intérieur du corps signé. `sent_at` change à chaque tentative ; pour ignorer
une répétition, retenez donc `delivery_id` pendant un jour et écartez un message dont vous avez déjà traité le `delivery_id` ; ne
comparez pas les corps.

### Tickets et courrier lors d’une nouvelle tentative

* **Jira :** chaque ticket reçoit une étiquette `denis-` suivie de 16 caractères de la clé de la livraison. Quand un message est retenté, DENIS
  cherche d’abord dans le projet un ticket avec cette étiquette et, s’il en trouve un, n’en crée pas d’autre. La recherche demande
  l’autorisation « Browse projects » ; si elle est refusée ou ne trouve rien, le ticket est créé. La recherche de Jira peut avoir quelques
  secondes de retard sur un nouveau ticket ; une nouvelle tentative très rapide peut donc encore en produire un second. Expérimental tant qu’il n’a pas été essayé
  contre Jira Cloud.
* **ServiceNow :** la description se termine par une ligne `DENIS delivery: <key>`. Lors d’une nouvelle tentative, DENIS cherche d’abord un incident
  avec le même identifiant de corrélation et cette ligne, et ne crée rien s’il en trouve un. Le compte a besoin d’un accès en lecture à
  `incident` ; sans cela, l’incident est créé de nouveau. Expérimental tant qu’il n’a pas été essayé sur une instance réelle.
* **E-mail :** le `Message-ID` est fixe pour le message ; une nouvelle tentative porte donc le même ; un système de messagerie qui écarte les
  identifiants répétés écarte la répétition.
* Slack, Teams, Discord, Pushover, ntfy et Telegram n’ont aucun moyen de reconnaître une répétition : après un plantage entre l’envoi
  et son enregistrement, le même message peut apparaître deux fois.

## Sécurité

* Les URL de webhook, les clés d’intégration, les mots de passe SMTP et les secrets de signature sont des **secrets**. Ils sont stockés dans la
  base de données, scellés avec la clé de l’installation (depuis la 4.5, aussi l’adresse d’un canal Slack, Teams, Discord, webhook générique
  ou ntfy, dont le chemin ou le sujet est ce qui permet à quiconque de publier ; elle est scellée au premier démarrage de la 4.5) et exclus
  des sauvegardes (une sauvegarde restaurée les liste parmi les secrets à saisir de nouveau), ne sont **plus jamais affichés** (la console dit seulement « défini »), n’apparaissent jamais
  dans les journaux ni les messages d’erreur et ne sont pas écrits dans le journal d’audit. Utilisez **Modifier…** sur un canal pour en changer un :
  laisser un champ secret vide à l’enregistrement conserve celui déjà stocké.
* Les URL Slack, Teams et Discord doivent être en `https://`. Le `http://` simple est accepté pour un webhook générique vers votre
  propre système (et pour des essais en local). Un mot de passe sur SMTP sans chiffrement est refusé.
* Le texte venant du réseau (noms d’appareils, noms d’hôtes) est échappé pour chaque cible afin qu’il ne puisse pas injecter de mentions ni de
  balisage.
* Un message va à l’adresse du canal et nulle part ailleurs : depuis la 4.6.1, un destinataire qui répond par une redirection
  (HTTP 3xx) n’est pas suivi. La tentative compte comme refusée (elle n’est pas retentée) et le canal affiche le statut.
  Faites pointer le canal vers l’adresse finale.

### Cibles locales

**Réglages → Notifications → Cibles locales → Refuser les cibles locales** (4.6.1) : tant qu’il est activé, les canaux de notification,
les intégrations (CMDB, cloud, scanners, SIEM, IA) et les connecteurs d’application ne se connectent pas à cet hôte lui-même (boucle locale,
les adresses de ses propres interfaces), aux adresses de lien local (comme le service de métadonnées cloud `169.254.169.254`) ni
à `0.0.0.0/8`. Les réseaux privés (10/8, 172.16/12, 192.168/16, fd00::/8) restent autorisés : vos commutateurs, pare-feu et
destinataires s’y trouvent. Un test refusé répond avec le code `outbound_local_refused` et dit où le modifier.

* Une **nouvelle installation** de la 4.6.1 ou ultérieure démarre avec l’option **activée**. Une installation **mise à niveau** depuis une version antérieure
  continue de se connecter comme avant (l’interrupteur est désactivé) jusqu’à ce qu’un administrateur l’active.
* Un destinataire ou un relais sur l’hôte DENIS lui-même (un relais de messagerie local sur `localhost:25`, ntfy sur la même machine) a besoin que
  l’interrupteur soit désactivé.
* Un DENIS démarré avec un proxy dans son environnement (`HTTPS_PROXY`) continue d’utiliser le proxy ; c’est alors le proxy qui établit
  la connexion, si bien que pour les requêtes web passant par lui la règle ne peut pas être appliquée (limite documentée).
* Seuls les administrateurs de l’installation peuvent le changer, jamais un MSP par la liaison de gestion, et il s’applique immédiatement.
  La console d’un client sur une installation multi-locataire suit à la place les règles du MSP
  ([multi-locataire](multi-tenancy.md)).

## Aussi disponibles

* `--webhook <url>` sur la ligne de commande : un simple webhook texte compatible Slack/Discord (plus ancien ; les canaux
  ci-dessus sont plus capables et peuvent être modifiés sans redémarrage). Depuis la 4.4, il est conservé dans la base de données comme tout
  canal : les alertes survivent à un redémarrage et à une panne allant jusqu’à 24 heures, et chaque requête porte un en-tête `Idempotency-Key` et
  un en-tête `X-Denis-Event-Id` (le corps est inchangé). Comme les canaux, il est silencieux pendant le mode maintenance et
  pour un appareil mis en sourdine. L’option `--webhook-volatile` (la file d’attente en mémoire de la 4.3) ne fait
  plus rien depuis la 4.10.1. La 4.11.0 l’accepte encore ; une version ultérieure la supprimera, retirez-la donc des
  options du service.
* [Export SIEM (CEF/LEEF/JSON) et OpenObserve](export.md) pour les SIEM et les plateformes de journaux : il a son propre flux distinct
  des **Incidents**, à côté du regroupement par canal ci-dessus.
* [Incidents](incidents.md) : comment les alertes liées sont regroupées au départ, et ce que signifie la priorité d’un message
  regroupé.

## Ce qu’a vu une alerte de conflit d’adresses

Une alerte `arp_conflict`, `arp_mismatch` ou `ndp_mismatch` nomme ses éléments de preuve : la boîte de dialogue de l’alerte affiche une ligne telle que « Vu comme : une réponse ARP sur enx020000000001, VLAN 150 » sous « Éléments » (avant la 4.6.0 sous « Pourquoi ce score » ; le type de trame qui a fait la revendication, l’interface de capture, le VLAN quand la trame était étiquetée, la source Ethernet, l’agent qui l’a rapportée, et la dernière revendication du détenteur quand le collecteur s’en souvient). Les mêmes faits sont stockés dans le `raw_details.evidence` de l’alerte ; ils parviennent donc à un webhook et à l’API. Les alertes stockées avant la 4.4.2 n’ont pas de telle ligne. Les types et la forme exacte sont listés sous `arp_conflict` dans [detection-rules.md](detection-rules.md).

## Les connexions derrière une alerte

Depuis la 4.10.0, DENIS conserve, avec chaque alerte qui nomme un autre côté (une adresse ou un autre appareil), un enregistrement des
connexions entre l’appareil et ce côté autour de l’heure de l’alerte. Les [lignes de connexion](operations.md#lignes-de-connexion)
et les noms recherchés dont il est fait sont supprimés plus tôt : par la durée de conservation, ou par la limite d’espace une fois l’alerte
acquittée. L’enregistrement vit aussi longtemps que l’alerte, acquittée ou non, et figure dans les sauvegardes.

La boîte de dialogue de l’alerte l’affiche sous **Éléments** comme **Connexions derrière cette alerte** ; les scripts le lisent avec
`GET /api/events/{id}/evidence` ([API](api.md)).

* **Ce que vous voyez :** un tableau des connexions (heure et façon dont chacune s’est terminée, qui l’a ouverte, service et ports, adresse de
  l’autre côté, octets et paquets, notes), les noms recherchés avec l’origine de chacun, et en toutes lettres ce qui n’a pas été enregistré ou
  ne peut pas être dit. Un champ vide dit « non enregistré ». Tant que l’enregistrement n’est pas écrit, la boîte de dialogue dit quand il est attendu ; une
  alerte sans enregistrement dit pourquoi. Un enregistrement qui ne peut pas être lu est affiché comme tel, avec **Réessayer**, jamais comme une liste vide.
* **Ouvrir dans Trafic** ouvre la page [Trafic](traffic.md) filtrée sur l’appareil de l’alerte et l’adresse de l’autre côté,
  sur tout ce qui est encore conservé. Trafic peut contenir moins que l’enregistrement (les lignes sont supprimées plus tôt) ou davantage. Une
  connexion ouverte par l’autre appareil y est listée sous cet appareil.
* **Télécharger l'enregistrement (JSON)** enregistre la réponse de l’API dans un fichier, créé dans votre navigateur. Il contient des noms et des adresses
  (des données à caractère personnel quand un appareil appartient à une personne) et sort de DENIS avec celui qui le télécharge ; le téléchargement n’est pas
  écrit dans le journal d’audit.

* **Quand il est écrit :** deux minutes après l’heure de l’alerte, une fois. Il n’est pas modifié ensuite : une connexion qui était
  encore ouverte à ce moment le dit (`open_when_written`), et ses compteurs d’octets sont ceux du moment où la ligne ouverte a été stockée.
* **Ce qu’il contient :** les lignes de connexion qui touchent la période allant de 15 minutes avant à 1 minute après l’alerte, au plus
  **20** (celles sur le port propre de l’alerte d’abord, puis les plus proches dans le temps ; `total` dit combien il y en avait), chacune avec
  début, fin, sens, transport, protocole, les deux ports, octets sortants et entrants, les paquets que l’appareil a envoyés et reçus, et
  pour TCP [jusqu’où la négociation a été vue](traffic.md#paquets-dans-chaque-sens-et-poignée-de-main-tcp) ; et au plus **8** noms que l’appareil
  a recherchés pour l’adresse, les plus récents d’abord. Un nom est une déduction : l’appareil a reçu cette adresse pour ce nom, ce qui
  ne prouve pas à quoi servait la connexion. Une connexion ouverte par l’autre appareil est racontée du point de vue de l’appareil de l’alerte.
* **Plusieurs destinations :** quand une alerte en liste plusieurs, l’enregistrement porte sur la première, et `other_destinations` figure parmi
  ce qui n’a pas été enregistré.

**Ce qui manque est dit.** `connections` et `names` ont chacun un `status`, et `why` liste les causes par code :

| `status` | Signification |
|---|---|
| `recorded` | au moins un figure dans l’enregistrement |
| `none_found` | DENIS a enregistré toute la fenêtre et il n’y en a aucun |
| `cannot_tell` | aucun n’a été trouvé, mais il a pu être manqué : l’historique commence plus tard (`history_starts_later`), aucune connexion n’est enregistrée (`no_history`), des enregistrements ont été perdus (`records_lost`, avec les heures et les raisons), l’appareil avait plus de 20 000 lignes et seules les plus récentes ont été cherchées (`search_cut`), l’alerte venait d’un agent dont cette console ne connaît pas les réglages de capture (`agent_capture_not_known`), ou l’alerte est datée dans le futur (`clock_ahead`) |
| `not_recorded` | rien n’était enregistré au moment où l’enregistrement a été fait : les lignes de connexion sont désactivées, non confirmées, pas encore décidées ou en pause (`lines_switched_off`, `lines_not_confirmed`, `lines_not_decided`, `lines_paused`), cette console ne compte pas de flux (`flows_off`), le DNS passif est désactivé (`passive_dns_off`), ou l’alerte n’a pas d’adresse (`no_address`) |

Le fait que l’enregistrement était activé est lu au moment où l’enregistrement est fait, deux minutes après l’alerte ; un interrupteur basculé entre-temps n’est pas vu.
Un champ qu’une ligne de connexion n’a pas est vide et nommé dans le `missing` de cette ligne. Ce que DENIS n’enregistre d’aucune
connexion est listé dans `not_recorded` : l’interface de capture.
Un nom recherché dit combien de temps sa réponse peut être conservée (la durée de vie DNS) et quels noms CNAME ont mené à l’adresse, ou que
cela n’est pas enregistré ; voir [DNS passif](passive-dns.md#durée-de-vie-et-chaîne-cname).

**Une alerte sans enregistrement** dit pourquoi (`reason`) : elle ne nomme aucun autre côté (`no_other_side`) ; c’est une entrée du journal, un
événement discret ou un essai (`not_an_alert`) ; elle a été levée avant cette version (`before_records`) ; elle a été copiée depuis le DENIS d’un client,
où ses connexions ont été enregistrées (`copied_alert` : l’enregistrement n’est pas envoyé par la liaison MSP) ; ou la table était pleine
(`records_full`). Une alerte qui n’a pas encore deux minutes est `waiting`.

**La limite.** Au plus 50 000 enregistrements sont conservés, chacun d’au plus 24 Ko (meilleure estimation : de 1 à 5 Ko pour la plupart). Tant qu’il y en a autant,
ceux qui sont stockés restent et une nouvelle alerte n’en reçoit aucun ; la page Santé le dit et les compte. De la place se libère quand des alertes partent du fait de la
durée de conservation. Qui peut lire un enregistrement est indiqué sous [Sécurité](security.md#noms-sur-le-réseau-confidentialité).

## La boîte de dialogue d’alerte

Depuis la 4.6.0, une alerte s’ouvre dans une seule mise en page, dans cet ordre (vérifié par les contrôles propres de la console, `tools/ui-smoke.mjs`) :

* **L’en-tête :** le nom de la règle comme titre, la gravité en toutes lettres, le score, l’heure et l’état (*Ouvrir*,
  *Acquitté* ou *Gardé discret*), et **×** pour fermer. Un lecteur d’écran annonce la boîte de dialogue par ce titre.
* **La phrase unique** de l’alerte, et pour un événement discret pourquoi il a été gardé discret.
* **Les faits :** l’**appareil** (son nom l’ouvre, son adresse matérielle, son profil de discrétion), la **cible** ou l’**autre partie**
  quand l’alerte en a une (pour un balayage : une adresse privée sur votre réseau, ou dans aucun de vos réseaux surveillés), ce qui a été
  **vu** (les ports, les adresses ; pour une règle sans faits propres, ses raisons notées) et **avant** : combien d’alertes
  de cette règle pour cet appareil figurent dans la liste que la console a chargée (pas un compte de tous les temps).
  Une adresse dans une ligne de faits est décrite avec des mots que DENIS peut étayer : *une adresse privée sur votre réseau*, *une adresse
  privée dans aucun de vos réseaux surveillés* (la formulation propre d’une règle de balayage), *une adresse partagée (NAT d’opérateur ou VPN),
  non publique*, *une adresse publique*. La classe est déterminée dans la console à partir de l’adresse elle-même (vérifié dans
  `ui/alert-dialog.js`) ; une longue liste s’arrête après quelques entrées et dit « et N de plus ».
* **Les conseils**, au plus trois lignes : **Si c'est réel**, **Normal si** et **Étape suivante**, une phrase écrite pour la règle.
  Les 15 règles qui lèvent le plus souvent en ont un (une meilleure estimation quant à savoir lesquelles : aucun chiffre de terrain n’est collecté) ; pour
  les autres, la troisième ligne est un lien, *Que faire*, vers le conseil complet de la règle, qui est conservé sous *Investiguer* pour
  chaque règle et part toujours inchangé vers l’e-mail et les autres canaux.
* **Les éléments**, quand la règle en a (éléments de connexion, une connexion depuis Internet, contexte réseau,
  segmentation, la zone à l’heure en question).
* Des sections fermées, chacune avec un résumé d’une ligne dans son en-tête : **Investiguer** (les autres alertes de l’appareil autour de celle-ci,
  l’autre partie, qui d’autre l’a contactée, l’incident ; elle s’ouvre d’elle-même quand l’alerte appartient à un incident),
  **Avis de l'IA** (voir ci-dessous), **Score et détails de la règle** (chaque raison notée et comment la règle a jugé l’alerte) et
  **Notifications** (ce qu’est devenu chaque message ; elle s’ouvre d’elle-même quand l’un a été abandonné). **Historique** liste qui a décidé
  quoi, quand quelqu’un l’a fait.
  Quand la [comptabilité RADIUS](radius-accounting.md) est activée (Expérimental) et qu’une connexion réseau enregistrée de l’appareil couvre
  l’heure de l’alerte, *Investiguer* a une ligne, *Connecté au moment de l’alerte : utilisateur, comment, sur quel appareil d’accès et
  port* ; si l’enregistrement peut appartenir à l’appareil sans que ce soit certain, la ligne le dit à la place. Elle ouvre le bloc
  *Connexions réseau* de l’appareil. Avec la comptabilité désactivée, ou sans connexion à ce moment-là, il n’y a pas de ligne.
* **Les boutons**, qui restent visibles : **Acquitter** (un menu avec le motif : résolu, attendu, faux positif ou aucun ;
  ensuite le bouton indique *Annuler la prise en compte*), **C'est normal…**, **Réagir…** seulement quand DENIS peut faire quelque chose à cet
  appareil maintenant (sinon *Investiguer* dit pourquoi), **Plus** (Rendre cette règle muette pour cet appareil…, Ouvrir la règle, Ouvrir l'appareil, et les
  actions d’un fournisseur nommé) et **Fermer**. Un lecteur n’a que Fermer. Sur un téléphone, la boîte de dialogue remplit l’écran et Acquitter
  prend toute la largeur.

Ce qui a bougé, et où sont maintenant les anciens chemins :

* *Ne plus jamais alerter pour ceci…* est devenu **Plus → Rendre cette règle muette pour cet appareil…**, pour les administrateurs. Le formulaire indique maintenant
  l’expiration qu’il applique réellement (90 jours présélectionnés, ou 30 jours, 1 an, sans expiration) ; auparavant, il disait « permanent » alors que l’exception d’une
  règle ordinaire se terminait après 90 jours. Détails sous [Exceptions](detection-rules.md#exceptions).
* Acquitter comme *Comportement attendu* ou *Faux positif* n’ouvre plus de lui-même le formulaire d’exception (dans la boîte de dialogue et dans la
  liste) ; l’avis propose *Garder ce genre d'alertes en silence…*, qui ouvre *C'est normal*.
* *Pourquoi ce score* et *Pourquoi vous recevez ceci* forment une seule section, *Score et détails de la règle*. La ligne « Cette alerte a obtenu N » est le
  score de l’en-tête. La ligne propre de l’alerte n’est plus répétée dans sa propre chronologie *Investiguer*.
* Les actions sur le fournisseur (*Autoriser ce fournisseur pour cet appareil*, *Autoriser pour tous les appareils de ce profil*, *Acquitter toutes les alertes
  similaires*) sont des entrées de **Plus**, avec leur explication en seconde ligne.
* *Évaluer et expliquer avec l’IA* est **Demander l'avis de l'IA**, dans le corps après *Investiguer*. Sa réponse est un panneau fermé
  dont l’en-tête dit le risque en toutes lettres, la classification de l’IA et le fournisseur (« pas la gravité propre de DENIS »). À l’intérieur : son
  court raisonnement, ce qu’elle suggère de vérifier, et *Poser une question sur cette alerte…* pour la suite. Le « Ce que cela signifie » et le
  « Si on l’ignore » propres à l’IA ne sont plus affichés, car les conseils ci-dessus disent les deux avec les mots relus de DENIS ;
  l’API (`POST /api/ai/assess`) renvoie toujours `meaning` et `consequences`. La réponse n’est pas stockée avec l’alerte.
* La ligne de la liste des alertes conserve son bouton Acquitter et son sélecteur de motif.

## Détails provenant de la console

Explications qui étaient auparavant imprimées sur les écrans de la console. La console affiche une version courte derrière le petit bouton (i) placé après le libellé qu’il explique ; « Plus dans la documentation » y mène ici.

* Activé (recommandé) : les choses courantes, comme une nouvelle adresse d’un fournisseur qu’un appareil utilise déjà, sont enregistrées comme des événements discrets, comptées dans le résumé quotidien et jamais poussées, au lieu de devenir des alertes. Rien n’est supprimé, et les événements risqués (correspondances avec des listes de menaces, DHCP pirate, balayages de ports, écritures industrielles et autres) ne sont jamais gardés discrets. Désactivé : chaque événement est levé comme une alerte, comme avant.
* Désactivé par défaut. Quand il est activé, une alerte faible non acquittée qui ne s’est pas reproduite (même appareil, même type, même fournisseur) pendant le nombre de jours choisi est acquittée par le système, notée comme fermée automatiquement dans son historique, et peut être annulée. Les alertes moyennes et élevées, les types risqués et les alertes d’un incident ouvert ne sont jamais fermés ainsi.

<!-- source-sha256: f6859243ad444a968c09384459d6ab71ac66becf8ac7772d1aaa06535f820140 -->
