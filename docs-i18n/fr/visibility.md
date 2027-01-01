# Ce que DENIS ne peut pas voir

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/visibility.md) fait foi.*

DENIS apprend à connaître votre réseau à partir des paquets qui atteignent ses ports de capture. Il ne voit que ceux-là. Cette
page explique la section **Ce que DENIS ne peut pas voir** de la page Santé (Santé > Ce que DENIS ne peut pas voir) et comment
mettre en place la capture pour que DENIS voie davantage de ce qui compte pour vous. Elle est écrite comme un guide de déploiement : chaque
constat de la page renvoie au paragraphe ci-dessous qui l’explique.

La section montre ce que DENIS peut voir et ce qu’il sait ne pas pouvoir voir. Elle ne dit jamais que DENIS voit
tout, et ne donne jamais un chiffre de couverture unique. Certaines pertes ne peuvent pas du tout être mesurées par DENIS : un
paquet que le commutateur ou la session de miroir a abandonné avant qu’il n’atteigne le port de capture ne laisse aucune trace.

Chaque ligne dit avec quelle certitude elle parle :

| Mot | Signification |
| --- | --- |
| Mesuré | DENIS l’a compté sur un port de capture. |
| Estimé | Déduit des appareils que DENIS a vus (par exemple, « aucun appareil n’a été vu dans ce réseau depuis trois jours »). Cela peut être faux : un réseau calme ressemble à un miroir manquant. |
| Non mesurable | DENIS n’a aucun moyen de le savoir (par exemple, la perte dans le commutateur avant qu’un paquet n’atteigne le port de capture). |

L’image montre la section pour un réseau d’exemple (les chiffres sont inventés) : un miroir qui perd des paquets et
en livre beaucoup deux fois, un VLAN qui n’arrive pas, et un réseau surveillé sans appareil.

![Ce que DENIS ne peut pas voir](../../docs/img/visibility.png)

## Ce que montre la section

* **Flux d’entrée.** Une ligne par interface de capture (l’interface principale et chaque miroir) : son état, quand le dernier
  paquet est arrivé, les paquets qu’elle a livrés, et ce qui a été perdu ou n’a pas pu être lu en route. Les chiffres
  sont comptés depuis le démarrage de DENIS, et sur les 24 dernières heures une fois que les échantillons horaires existent. Les heures sans
  échantillon signifient que DENIS ne tournait pas, pas que rien n’est arrivé.
* **Constats.** Des phrases simples avec ce qu’il faut faire. Les problèmes que DENIS a mesurés viennent d’abord ; les notes
  d’information suivent.
* **Réseaux.** Les réseaux que vous avez demandé à DENIS de surveiller, avec les appareils vus dans chacun et quand le plus récent
  a été vu. Les réseaux dont le trafic atteint un port de capture, mais qui ne sont pas surveillés, sont listés avec un
  bouton **Ajouter comme surveillé…**. DENIS n’ajoute jamais un réseau de lui-même.
* **VLAN.** Les VLAN que chaque interface est censée transporter (vous pouvez les lister), comparés aux VLAN vus sur elle
  au cours des 24 dernières heures. La liste des VLAN vus est une estimation : DENIS sait dans quels VLAN chaque appareil a été vu et
  par quelle interface, pas quel VLAN est arrivé sur quelle interface.
* **Historique.** Les compteurs sont échantillonnés toutes les quelques minutes et conservés par heure pendant 90 jours ; une question telle
  que « recevait-il du trafic mardi dernier » a donc une réponse.

Les sites distants (agents) montrent leur dernier rapport. Leurs compteurs de capture ne sont pas envoyés au maître dans cette
version ; la page indique donc « non mesuré » pour eux.

## Liaison

DENIS signale une interface de capture sans liaison, qui n’existe pas, ou qu’il n’a pas pu ouvrir.

* Le câble est peut-être débranché, ou le port du commutateur est peut-être coupé ou en état d’erreur.
* Pour un miroir, la session de surveillance sur le commutateur a peut-être été supprimée ou modifiée ; vérifiez que sa
  destination est bien le port sur lequel le câble est branché.
* Un adaptateur débranché, ou une interface renommée, est « manquant ». Branchez-le ou corrigez le
  nom sous Réglages > Capture.
* « Impossible à ouvrir » est généralement une autorisation de capture manquante. La page Santé montre l’erreur exacte.

Une interface qui n’a reçu aucun paquet depuis 15 minutes est affichée comme silencieuse. Un réseau calme fait cela, et une
session de miroir qui n’envoie rien aussi.

## Paquets abandonnés

* **Perdus par l’ordinateur** (pertes noyau) : DENIS n’a pas lu les paquets assez vite. Mettez moins de
  trafic en miroir, par exemple moins de ports ou un seul sens, ou utilisez un ordinateur plus rapide.
* **Perdus par la carte réseau** : l’anneau de réception de la carte était plein. Regardez la taille de l’anneau avec
  `ethtool -g <interface>` et augmentez-la avec `ethtool -G <interface> rx <size>`.

Un flux d’entrée est signalé quand les pertes atteignent au moins 0,1 % des paquets et au moins 100 paquets. Tout ce que DENIS
montre pour un flux d’entrée est fondé sur les paquets qu’il a réellement lus.

## Heure de capture et retard de l’analyse

DENIS juge chaque paquet selon l’heure à laquelle il a été capturé, et non le moment où il le traite. Les fenêtres de trafic de dix secondes,
les heures de « première observation » et de « dernière observation » d’un appareil, les périodes de silence entre alertes répétées et les heures
d’une règle suivent toutes l’heure de capture. Après une rafale de trafic, DENIS peut analyser avec un peu de retard sur le réseau ; il
rattrape ensuite et est censé arriver aux mêmes fenêtres et alertes que celles qu’il aurait obtenues en temps réel, seulement plus tard. Quand
la détection a 256 fenêtres de trafic de retard, la fenêtre suivante attend de la place au lieu d’être abandonnée (depuis la 4.8.0) ; tant
qu’elle attend, la capture attend aussi, et si la carte réseau ou le noyau abandonne alors des paquets, ce temps est enregistré comme une
lacune (ci-dessous). Une fenêtre qui ne trouve toujours pas de place au bout d’une minute (la détection est bloquée, pas lente) est comptée
(`denis_flow_windows_dropped_total`) et enregistrée comme une lacune. Une limite demeure : les rapports des agents distants, et les
vérifications périodiques quand aucun paquet n’a été capturé depuis 30 secondes, sont jugés selon l’horloge propre du serveur.

Avec plusieurs interfaces de capture (la principale et des miroirs), DENIS a analysé jusqu’à l’heure de capture de l’interface
la plus en retard. Une interface dont la capture ne livre rien pendant 5 secondes alors que les autres livrent est marquée
**bloquée** et ne retient plus l’analyse ; ce qu’elle livre plus tard est tout de même analysé (compté comme tardif, jamais
abandonné).

### Lacunes de couverture

Une période que DENIS n’a pas analysée entièrement est enregistrée comme une **lacune**, jamais lue comme un silence : des trames que la carte réseau ou
le noyau a abandonnées avant que la capture ne les lise (avec leur nombre ; la lacune s’étend jusqu’à la première trame lue après
la perte), une capture bloquée, une interface dont la capture ne tournait pas ou qui était désactivée, et une fenêtre de trafic
qui n’a pas été jugée. La page Santé montre le nombre et la lacune la plus récente sous **Lacunes de couverture** ; `GET /api/health`
liste les 20 plus récentes (`capture.analysis.gaps` : interface, kind, from, to, count ; les heures de capture sont des secondes unix).
La liste est gardée en mémoire (les 1 000 plus récentes) et repart vide après un redémarrage ; le temps pendant lequel DENIS ne tournait pas n’est
pas enregistré comme une lacune. Une lacune de l’interface principale (autre que désactivée), et une fenêtre de trafic qui n’a pas été
jugée sur une interface quelconque, empêchent que les appareils de cette installation soient signalés comme devenus silencieux pendant une fenêtre de présence
après la lacune ; il en va de même d’une analyse en retard de plus d’une fenêtre de présence. Un miroir débranché, supprimé,
désactivé, qui perd des trames ou qui se bloque est affiché, mais ne suspend ni la présence ni l’automatisation pour tout le site.
L’application automatique refuse les éléments de preuve qu’une telle lacune couvre (voir [Application](enforcement.md)).

**Ce que coûte l’attente.** Quand la détection reste plus lente que le trafic (plus de dix secondes pour juger chaque fenêtre),
l’attendre ralentit le collecteur puis la capture elle-même : l’anneau de la capture se remplit et le noyau abandonne des trames de
toutes sortes (trafic d’adresses, DHCP et de nouveaux appareils aussi, pas seulement les flux), chaque perte étant enregistrée comme une lacune. Avant la 4.8.0,
seules les fenêtres de trafic étaient perdues. La page Santé le montre comme des fenêtres qui ont attendu (`flow_windows_waited`) et comme des attentes sur la
file d’observations pleine.

La page Santé montre cela sous **Retard de l'analyse** : l’heure actuelle moins l’heure de capture jusqu’à laquelle DENIS a analysé, et cette
heure de capture (`analysis_delay_seconds` et `analysed_until` dans `GET /api/health`, `denis_analysis_delay_seconds` dans
`/metrics`). Il est proche de zéro en temps normal. Une alerte conserve dans son `timestamp` l’heure à laquelle elle a été levée ; quand celle-ci diffère
de l’heure à laquelle elle a été jugée, ses détails portent `observed_at` (secondes unix) : pour une fenêtre de trafic, la fin
de la fenêtre ; pour les autres alertes, l’heure de capture jusqu’à laquelle DENIS avait analysé quand il les a jugées. La console l’affiche comme
« observé … » à côté de l’heure de l’alerte quand les deux sont séparées de plus de dix secondes.

## Trames illisibles et tronquées

* Les trames **illisibles** ont un en-tête réseau que DENIS ne sait pas lire. La cause habituelle est un miroir qui ajoute un
  en-tête que DENIS ne retire pas : un tunnel ERSPAN, GRE, VXLAN ou Geneve (voir [Mise en miroir par
  tunnel](tunnel-mirroring.md)) ou une étiquette propriétaire. Les trames endommagées font de même.
* Les trames **tronquées** ont été capturées avec moins d’octets qu’elles n’en avaient sur le fil. Leur contenu manque ;
  les noms, les empreintes d’appareils et les messages industriels ne peuvent donc pas être lus. Augmentez la limite de taille des paquets de la
  session de miroir, ou désactivez le découpage des paquets (packet slicing) sur le commutateur.

Un flux d’entrée est signalé quand au moins 1 % de ses paquets sont touchés, et au moins 100 trames.

## Mode promiscuous refusé

Quand le pilote d’une interface de miroir refuse le mode promiscuous, DENIS n’y voit que les diffusions et le trafic de son propre
ordinateur, et Santé le dit (4.11.0). Utilisez une autre carte réseau ou, pour une machine virtuelle, autorisez le mode promiscuous sur
son commutateur virtuel.

## Délestage en réception

Une carte réseau avec délestage en réception (GRO ou LRO) fusionne plusieurs paquets en une seule grande trame avant que DENIS
ne la voie. La trame est plus grande que ce que le réseau peut transporter. Le comptage des octets fonctionne encore, mais les décodeurs
industriels perdent les limites des paquets d’origine et peuvent manquer des messages. DENIS le signale quand un flux d’entrée
a reçu au moins 20 trames de ce genre et que la dernière date de moins d’un jour. Désactivez le délestage sur l’interface de
capture :

```
ethtool -K <interface> gro off lro off
```

Rendez ce réglage permanent dans votre configuration réseau, car il ne survit pas à un redémarrage. Le même conseil figure dans
le [guide OT](ot-guide.md).

## Paquets en double

Une session de miroir qui copie les deux sens de deux ports qui se parlent remet à DENIS chaque paquet
deux fois. Les volumes de trafic de ce flux d’entrée sont alors comptés trop haut. Par défaut, DENIS compte les copies (Réglages >
Capture, paquets en double : compter) et n’en retire aucune. Il avertit quand plus de 5 % des paquets examinés sont
des copies. Une retransmission n’est pas une copie : elle arrive généralement des centaines de millisecondes plus tard (et la suppression ne touche jamais
les paquets IPv6, les paquets IPv4 d’ID 0, les segments TCP sans charge utile ni les fragments, où un second paquet peut ressembler
exactement à une copie).

La meilleure correction se fait sur le commutateur : mettez en miroir un seul sens par port, ou mettez en miroir le VLAN plutôt que ses ports. Quand le
commutateur ne peut pas être modifié, un administrateur peut activer **Supprimer les copies** pour cette interface (Réglages >
Capture, suppression des doublons par interface). DENIS abandonne alors la seconde copie avant toute analyse, et la ligne du flux d’entrée
indique combien il en a retiré. Il ne retire jamais :

* un message industriel (GOOSE, Sampled Values, PROFINET, ou TCP et UDP sur un port industriel), de sorte qu’aucune
  commande industrielle n’est perdue ;
* une copie arrivée par une autre liaison (autres adresses Ethernet ou autre VLAN, comme de part et d’autre d’un routeur) :
  elle porte les éléments de couche 2 de l’appareil de ce côté ; elle est donc comptée et conservée ;
* la première copie, ni quoi que ce soit sur une interface qui ne fait que compter ou est désactivée.

La suppression n’est jamais activée par défaut et s’active par interface, avec une confirmation. Si plus de 60 % des
paquets d’une interface s’avèrent être des copies (un flux doublé donne 50 %), ou si sa table de taille fixe doit abandonner plus
de 10 % de ses paquets trop tôt, DENIS repasse cette interface en comptage seul, l’enregistre dans le
journal d’audit et avertit sur la page Santé jusqu’à ce qu’un administrateur réactive la suppression.

Deux interfaces de capture du même DENIS qui voient le même trafic sont signalées à titre d’estimation (« semblent voir
le même trafic »). Avec **Fusionner les copies entre interfaces de capture** activé, DENIS cherche aussi un paquet dans
la table de l’interface classée au-dessus (celle marquée pour conserver sa copie, puis l’interface principale, puis par nom) :
une interface réglée pour supprimer les copies abandonne un paquet que la mieux classée a déjà livré ; une interface qui ne fait que compter
le compte. Cela ne fonctionne qu’à l’intérieur d’un même DENIS. Les copies entre l’agent d’un site distant et le maître ne sont pas
fusionnées.

## Où placer le capteur

* DENIS voit le trafic qui atteint son port de capture. Sur un commutateur, le trafic entre deux autres appareils ne
  l’atteint pas sauf si le commutateur le met en miroir. Avec un seul port réseau, DENIS voit ce que ce port reçoit
  (les diffusions, et le trafic vers et depuis l’ordinateur lui-même).
* Utilisez un **port miroir (SPAN)** du commutateur, ou un **TAP** réseau, câblé sur une carte réseau libre de
  l’ordinateur DENIS, et ajoutez-le comme miroir sous Réglages > Capture. Un TAP livre chaque paquet d’une liaison,
  n’en abandonne jamais sous la charge et coûte un appareil. Un port SPAN est gratuit mais peut abandonner des paquets quand les
  ports mis en miroir en transportent plus que le port de destination.
* Un miroir livré à travers le réseau (RSPAN, ERSPAN, VXLAN) est traité dans [Mise en miroir par
  tunnel](tunnel-mirroring.md). ERSPAN et les autres tunnels sont désactivés par défaut.
* Réseaux derrière un routeur : si vous ne mettez en miroir que les ports d’un commutateur, le trafic d’un réseau routé n’est
  vu que là où il traverse ces ports. Un réseau routé qui compte a besoin de son propre miroir (le port du
  routeur, ou le commutateur qui le transporte) ou de son propre ordinateur de capture ou agent.
* Placez un capteur là où passe le trafic qui vous importe : la liaison montante vers le routeur voit le trafic entre les
  réseaux et vers Internet, mais pas le trafic à l’intérieur d’un réseau.

## Les deux sens

Un miroir peut transporter les paquets reçus d’un port, les paquets émis, ou les deux. DENIS ne peut pas mesurer lequel. Un miroir
d’un seul sens montre les requêtes mais pas les réponses, ou l’inverse, et les flux paraissent alors
unilatéraux. Sur le commutateur, mettez en miroir les deux sens de chaque port (reçu et émis), mais chaque paquet une seule fois (voir
les doublons ci-dessus). Sur un commutateur Cisco, le mot-clé est `both` ; d’autres constructeurs l’appellent « rx and tx » ou « ingress and
egress ».

DENIS l’**estime** à partir des conversations TCP qu’il voit. Une conversation TCP a toujours deux sens (même un
transfert à sens unique reçoit des accusés de réception en retour) ; une conversation d’au moins 10 paquets avec des octets dans un sens et aucun dans
l’autre est donc le signe d’une vue unilatérale. Par interface de capture et réseau distant (/24), sur les 30 dernières
minutes : quand au moins 50 conversations de ce type ont été vues et que plus de 80 % d’entre elles montrent le même sens unique,
la section liste la paire sous **Trafic vu dans un seul sens** et ajoute un constat, par exemple « sur eth1,
DENIS voit du trafic de 10.0.20.0/24 vers 10.0.30.0/24 mais presque rien en retour ». Le côté local est formé des
réseaux des appareils concernés.

C’est une estimation, étiquetée comme telle, et jamais une alerte : certains réseaux acheminent volontairement les réponses par une autre
liaison (routage asymétrique), et le conseil ne s’applique alors pas. Là où il s’applique, mettez en miroir les deux sens du port
ou du VLAN. Rien n’est mesuré paquet par paquet pour cela : DENIS compte les fenêtres de flux qu’il conserve déjà. Les
conversations d’un site distant ne sont pas jugées sur le maître.

## Réseaux

* **Aucun appareil vu dans un réseau surveillé.** DENIS l’estime d’après les appareils qu’il connaît. Un réseau peut être
  calme, récent, ou son trafic peut ne pas atteindre un port de capture. Vérifiez qu’un miroir des ports ou du VLAN
  qui le transporte existe. Si le réseau n’est plus utilisé, supprimez-le sous Réglages > Capture, réseaux
  surveillés.
* **Trafic d’un réseau qui n’est pas surveillé.** DENIS a vu des trames provenant d’adresses extérieures à tous les réseaux
  surveillés et n’en enregistre aucun appareil. Si c’est votre réseau, ajoutez-le (le bouton **Ajouter comme surveillé…**
  ouvre le réglage) ; si c’est du trafic extérieur, par exemple le côté Internet d’un routeur, laissez-le.

## VLAN

Si vous listez les VLAN qu’une interface devrait transporter (sur la page, **VLAN attendus…**), DENIS compare la liste avec
les VLAN vus au cours des 24 dernières heures :

* un VLAN de la liste qui n’a pas été vu : le commutateur ne le met peut-être pas en miroir. Ajoutez-le à la session de surveillance, ou
  vérifiez que le trunk le transporte. Un VLAN silencieux a la même apparence ;
* un VLAN vu qui n’est pas dans la liste : information seulement.

DENIS ne connaît les VLAN que lorsque les trames lui parviennent avec une étiquette VLAN (voir [Mise en miroir par
tunnel](tunnel-mirroring.md#rspan-et-trames-balisées-vlan)) ; une carte réseau sous Linux peut retirer l’étiquette.

## IPv6

Le trafic IPv6 qui atteint un port de capture alors que DENIS tourne avec IPv6 désactivé n’est pas analysé. DENIS le compte
dans un court échantillon et vous le signale. Pour l’inclure, démarrez DENIS avec `--ipv6`.

## Sites distants

L’agent d’un site distant envoie ses appareils et ses flux au maître, mais pas ses compteurs de capture dans cette
version. Ouvrez la console propre au site pour voir ses sources de capture. La page indique quand l’agent a rapporté pour la dernière fois, et
avertit quand il est silencieux depuis plus de 15 minutes.

## Pour les intégrations

`GET /api/visibility?site=` renvoie le même rapport en JSON (voir la [référence de l’API](api.md)) : les flux d’entrée, les
réseaux, les VLAN, les constats avec leur texte, leurs valeurs et le lien vers ce guide, ainsi que l’historique. Un jeton
a besoin du domaine Réseau pour le lire.

<!-- source-sha256: 9eb00ec57570d3c1d1a9f9fb982b0928ddd62268198ce402a0ff58aed945897d -->
