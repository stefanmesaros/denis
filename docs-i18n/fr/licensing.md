# Licence

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/licensing.md) fait foi.*

L’édition Community est distribuée sous forme de binaires précompilés et signés, sous la DENIS Community License.
Les conditions complètes figurent dans `LICENSE`, à la racine du dépôt ; cette page est un résumé et ne remplace pas
sa lecture.

## Édition Community

Utilisation gratuite à des **fins personnelles ou autres fins non commerciales**, sur une seule installation
surveillant **jusqu’à 100 appareils**. Cela couvre un réseau domestique, ou un essai de DENIS.

## Évaluation par une organisation

Une entreprise, une association à but non lucratif, un organisme public ou une autre organisation peut utiliser l’édition Community **gratuitement pendant
30 jours, comptés à partir de la première installation**, pour évaluer et démontrer DENIS, sur 100 appareils au maximum. La période
ne recommence pas si DENIS est réinstallé sur une autre machine. Elle sert à l’évaluation, pas à faire tourner vos activités
sur DENIS : après les 30 jours, cessez de l’utiliser ou obtenez une licence commerciale. DENIS ne se désactive pas de lui-même après 30
jours et le contrôle de licence ne les compte pas : la condition figure dans la licence (`LICENSE`, clause 2A).

## Usage commercial

Au-delà de l’évaluation ci-dessus, toute utilisation par ou pour une entreprise, une association à but non lucratif, un organisme public ou une autre organisation, quel que soit
le nombre d’appareils, et toute installation dépassant le plafond de 100 appareils, exige une **licence commerciale**. Voir
`LICENSE-COMMERCIAL.md`, à la racine du dépôt, pour savoir comment en obtenir une.

## Paliers

| Édition | Appareils comptés |
| --- | --- |
| Community | 100 |
| DENIS 500 | 500 |
| DENIS 5000 | 5 000 |
| DENIS 20000 | 20 000 |
| Au-delà | sur demande |

Toute licence peut aussi servir de licence MSP : il n’y a pas d’édition ni d’option MSP distincte (voir
[Clients MSP](#clients-msp-couverts-par-la-licence-msp)).

DENIS n’est pas encore vendu. Les licences commerciales sont délivrées individuellement et gratuitement sur demande ; il n’y a
pas d’achat en libre-service. Aucune assistance n’est proposée en tant que service. Si vous êtes intéressé, contactez-nous via le formulaire de contact à
<https://usedenis.com/evaluation/>.

## Comment les appareils sont comptés

Un **appareil** est un appareil physique, pas une adresse matérielle : les lignes que DENIS a fusionnées en une seule identité comptent une fois
(voir les groupes d’identité sous Réseau). Un appareil **compte tant qu’il est actif** : vu au cours des **30 derniers jours**. Une
licence peut porter une fenêtre différente (`count_window_days`, de 7 à 365) ; la console affiche la fenêtre en vigueur.

![Réglages, Système, Licence : le palier DENIS 500, les appareils actifs au cours des 30 derniers jours et combien sont connus](../../docs/img/settings-license.png)

* Tant que les appareils actifs tiennent sous le plafond, la liste Appareils reste **complète** : les appareils qui n’ont pas été vus depuis un moment
  sont listés aussi, ils ne comptent simplement pas.
* Au-dessus du plafond, la liste (ainsi que son CSV, le rapport imprimable, l’inventaire logiciel et les autres listes construites sur elle)
  est coupée au plafond. Les appareils conservés sont choisis de la même façon à chaque fois : **les actifs d’abord**, puis par classe,
  **serveurs, puis appareils OT/ICS, puis portables et ordinateurs de bureau, puis téléphones et tablettes, puis tout le reste** (imprimantes,
  IoT, caméras, appareils de type inconnu), et **l’infrastructure réseau en dernier** (commutateurs, points d’accès, routeurs,
  pare-feu : ils comptent, mais sont les premiers à être omis de la liste) ; puis l’identifiant le plus bas. L’ensemble ne change pas
  d’une heure à l’autre ; un appareil ne le quitte que lorsqu’il cesse d’être actif ou qu’un plus important apparaît. Définissez le type d’un appareil
  dans ses détails si DENIS s’est trompé.
* **La détection, les alertes et la protection ne s’arrêtent jamais.** Chaque appareil est surveillé, qu’il soit listé ou non.

Une bannière affiche les chiffres (« 100 appareils sur 140 sont affichés. 120 ont été actifs au cours des 30 derniers jours … »), et une alerte de faible gravité
est levée une fois quand le plafond commence à être dépassé.

## Ce qui change sans licence

Rien n’est bridé. La détection, les alertes et tout ce qui vous protège continuent de fonctionner exactement
de la même façon, sur chaque appareil que DENIS trouve. Ce qui est limité, c’est la **liste consultable** : au-delà du plafond de 100 appareils,
la page Appareils (ainsi que son CSV et le rapport imprimable) affiche 100 appareils, choisis comme décrit ci-dessus, de sorte que ce sont toujours
les mêmes, et non 100 différents à chaque fois. Une bannière explique pourquoi, avec les chiffres, chaque fois que
vous dépassez le plafond ou qu’un fichier de licence ne peut pas être vérifié (expiré, modifié, ou délivré pour une
autre version compilée).

## Installer une licence

Une licence est un petit fichier texte signé : la licence, sa signature et, à partir de la 4.11.0, une seconde
signature, post-quantique (SLH-DSA-SHA2-128s), sur la troisième ligne. Un fichier de deux lignes reste valide. La
première signature décide : quand la troisième ligne est là et n’est pas vérifiée, DENIS le dit et la licence compte
quand même. DENIS antérieur à la 4.11.0 ne lit que les deux premières lignes, et sa console refuse un texte plus
long : n’y collez que ces deux-là. La façon la plus simple : **Réglages → Système → Licence** (un
administrateur), collez tout le contenu du fichier et enregistrez ; elle est vérifiée immédiatement, sans redémarrage, et
si elle n’est pas vérifiée, la page dit pourquoi. C’est ce que la plupart des installations devraient utiliser.

Sinon, un fichier sur disque fonctionne de la même façon et prend effet au démarrage :

```bash
denis serve --db denis.db --license-file /path/to/license.key
# or, for the full discovery/detection mode:
denis run --license-file /path/to/license.key
```

`DENIS_LICENSE_FILE` fonctionne de la même façon en tant que variable d’environnement. Une licence collée dans
Réglages → Système → Licence a toujours la priorité sur `--license-file` si les deux sont présentes. Depuis la 4.5, une licence
collée qui est vérifiée mais n’est pas en vigueur (expirée au-delà de son délai de grâce, ou établie pour une autre installation) est
refusée avec la raison et rien n’est modifié ; coller un ancien fichier ne peut donc plus remplacer un fichier valide.

La durée d’une licence se compte à partir de la première fois où cette installation l’a vérifiée (son heure d’activation, conservée dans la
base de données). Depuis la 4.5, cette heure n’est écrite qu’une fois : un moment où la base de données ne peut pas être lue (stockage occupé, une
bascule) ou une valeur stockée illisible ne fait plus recommencer la durée.

La licence appartient à l’installation de premier niveau qui a une console : votre propre instance si vous êtes
une entreprise unique, ou le maître du MSP si vous êtes un MSP. Les agents qui rapportent à un maître n’ont jamais besoin
de leur propre licence ; le plafond et les conditions s’appliquent à l’installation dans son ensemble, pas par agent. Un client qui
fait tourner son propre maître et est lié à un MSP est couvert par la licence du MSP (ci-dessous).

La validité d’une licence se compte **à partir de la première fois où elle est vérifiée sur cette installation**, et non à partir du
jour où elle a été délivrée.

**Une licence est délivrée pour une seule installation.** Réglages → Système → Licence affiche l’identifiant de cette installation (un
identifiant aléatoire qu’elle a créé une fois ; il ne change jamais et n’est pas un secret). Envoyez-le avec votre commande,
et la licence que vous recevez ne fonctionne que sur cette installation : copiée sur un autre serveur, elle y est
refusée, et ce serveur reste sur l’édition Community. Rien n’est envoyé en ligne pour cela :
vous transmettez vous-même l’identifiant ; cela fonctionne donc en environnement totalement isolé (air-gapped). L’identifiant est conservé dans la base de données de DENIS ; la
restauration d’une sauvegarde sur un serveur de remplacement le conserve donc (et la licence avec lui). Les licences délivrées
avant l’existence des identifiants d’installation ne sont liées à aucun et continuent de fonctionner exactement comme avant.

L’expiration est jugée d’après une horloge de licence qui ne recule jamais : reculer l’horloge du système
ne prolonge pas une licence. Les petites corrections (NTP et similaires, jusqu’à 10 minutes) sont tolérées.

**Quand l’horloge du serveur saute en avant** de plus de 31 jours (4.10.1), la date peut simplement être fausse, par
exemple après une pile d’horloge vide. DENIS ne reprend alors pas la nouvelle heure de lui-même : la licence continue
d’être jugée d’après le temps que DENIS a compté, un démarrage en 2030 ne fait donc pas expirer une licence valable.
La nouvelle heure est reprise quand l’un des suivants la confirme :

* **Un serveur de temps** qui donne la même heure que le serveur (au plus 10 minutes d’écart). Il est interrogé par
  NTP (port UDP 123) et seulement tant que l’heure est douteuse, au plus une fois par heure ; `time.cloudflare.com`,
  sauf si vous en saisissez un autre dans le champ, par exemple le vôtre. Un champ vide n’en interroge aucun. Il n’est
  jamais interrogé avec `--passive-only` (ni avec `--no-capture`, ni dans le profil OT sans `--active`), et seulement
  là où la politique sortante le permet. Les réponses NTP ne sont pas signées ; la réponse ne sert qu’à la licence et
  ne change pas l’horloge du serveur.
* **Un administrateur.** Réglages, Système, Licence montre les deux heures et demande si l’heure du serveur est juste.
  La réponse demande le mot de passe de l’administrateur et est inscrite au journal d’audit.

Si l’on corrige plutôt l’horloge, il ne reste rien du saut.

Une heure confirmée est enregistrée, et le temps de la licence ne revient jamais avant elle. Si une heure fausse a été
confirmée, il faut une nouvelle licence : ses jours comptent à partir de son installation. Une installation dont une
date fausse avait déjà avancé le temps de licence avant la 4.10.1 est rectifiée une fois quand un serveur de temps
confirme l’heure actuelle ; sans serveur de temps, il lui faut une nouvelle licence. La question est aussi posée pour
un serveur réellement éteint plus de 31 jours ; tant que personne ne répond, ces jours ne sont pas décomptés de la
licence.

**Les appareils sont comptés sur toute l’installation** : tout ce que détient cette console (ses propres appareils, ceux de
chaque agent, et les sites qui lui sont relayés depuis un autre DENIS avec `denis run --report-to`) et chaque locataire de
l’installation (ci-dessous).

## Clients MSP couverts par la licence MSP

Le maître propre d’un client qui est **lié à un MSP** (appairé sous Réglages, MSP) n’a **besoin d’aucune licence
propre** tant que la licence du MSP est valide. Il est affiché comme **Sous licence via <MSP>** sous Réglages, Licence.

* **Comment cela fonctionne.** Toutes les 15 minutes, le maître du client indique à son MSP, par la liaison déjà authentifiée et
  épinglée, combien d’appareils sont actifs (un nombre : aucune donnée d’appareil n’est jointe) et reçoit en retour une courte **attestation signée**
  qu’il est couvert. L’attestation est signée avec la clé de liaison du MSP, que le client a épinglée à l’appairage, et porte
  la valeur aléatoire fraîche propre au client, de sorte qu’une ancienne réponse ne peut pas être rejouée. Elle vaut **14 jours** après le dernier
  échange réussi, mesurés sur l’horloge de licence du client : si la liaison est coupée, la console reste couverte pendant
  deux semaines et affiche une bannière après un jour de silence. La couverture continue de fonctionner quand le client appuie sur Déconnecter
  (cela coupe la gestion, pas la licence). Rien n’exige une connexion réseau vers l’éditeur ; les installations isolées fonctionnent donc.
* **L’éditeur confirme le MSP (4.10.1).** La signature du MSP lui-même dit seulement que le MSP couvre le client. Un
  client **installé avec la 4.10.1 ou plus récente** a aussi besoin d’un certificat que l’éditeur a signé pour la clé
  de liaison du MSP, avec la même clé qui signe chaque licence. Il arrive avec la réponse du MSP, rien ne va donc en
  ligne ici non plus. Sans lui (ou après sa date), le client a l’essai de 30 jours ci-dessous, et Réglages, Licence
  dit de s’adresser au MSP. Une installation antérieure à la 4.10.1 garde sa couverture sans le certificat et montre
  seulement que le MSP n’est pas confirmé. **Le MSP** exécute `denis msp coverage` sur son maître, envoie à l’éditeur
  la clé de liaison affichée, et enregistre le fichier reçu en retour avec `denis msp coverage --set <file>`. Après
  `denis msp key rotate`, les clients déjà confirmés le restent ; les clients appairés ensuite ont besoin d’un
  certificat pour la nouvelle clé. Renouvelez-le avec la licence.
* **Ce que compte le MSP.** Le maître du MSP additionne ses propres appareils actifs, les appareils actifs rapportés par ses clients
  couverts et ceux de ses locataires, en regard de son plafond. Un client qui détient une **licence valide propre** l’utilise et
  n’est pas compté dans le total commun. Si le client met aussi en miroir ses appareils avec `--report-to`, on retient le plus grand entre le nombre
  rapporté et le compte propre du miroir, et les lignes mises en miroir ne font pas partie de la liste propre du MSP.
* **Au-delà du plafond commun**, seule la liste propre du maître du MSP est raccourcie (jamais sous 100 appareils) ; **les clients ne sont pas
  affectés**, et personne ne paie pour un autre. Le MSP voit une bannière avec les chiffres. Sous Opérateur, Clients, chaque
  client affiche ses appareils actifs rapportés et s’il est couvert, sous licence propre ou non couvert (chiffres seulement).
* **Le client** ne voit que son propre compte, jamais le total commun ni les autres clients.
* Un MSP sur l’édition Community ne peut pas couvrir de clients : une licence commerciale est nécessaire.
* Si la licence du MSP prend fin (au-delà de son délai de grâce), l’échange suivant le signale au client, qui suit alors le chemin ci-dessous.

### Quitter un MSP, ou perdre la couverture

Quand le client se délie, que le MSP le retire, que la licence du MSP prend fin, ou que 14 jours passent sans contact, la console
devient immédiatement une édition Community, avec un **essai de 30 jours** : la liste des appareils n’est pas raccourcie pendant l’essai et une
bannière décompte les jours. Après l’essai, la liste est plafonnée à 100 (les actifs d’abord, comme ci-dessus) ; la détection continue,
vos données sont conservées, et vous pouvez coller votre propre licence à tout moment. L’essai est accordé **une fois par installation tous les
365 jours** (aussi quand la seconde perte de couverture est datée d’avant la première ; l’essai et son enregistrement sont sauvegardés
ensemble, 4.5). Il est distinct de l’évaluation de 30 jours qui commence à la première installation.

## Les locataires à l’intérieur d’une installation

Les appareils de chaque locataire d’une installation (`denis tenant add`) sont **additionnés à ceux de la console par défaut**, en regard de
la seule licence de l’installation, qui est la licence collée ou fournie avec `--license-file` dans la console par défaut.
Les consoles des locataires sont affichées comme « Inclus dans la licence de cette installation » et ne sont jamais raccourcies ; seule la liste propre
de la console par défaut est raccourcie si le total dépasse le plafond (jamais sous 100 appareils). Sans licence
commerciale, une console de locataire conserve le comportement Community.

## Expiration, et un délai de grâce de 7 jours

Rien ne change soudainement. Réglages → Système → Licence indique toujours quand la licence actuelle expire et,
à l’approche de l’échéance, combien de jours il reste :

* **30 jours avant l’expiration** : tout reste exactement comme sous licence. Une bannière apparaît en haut de la
  console, et une alerte de faible gravité est levée une fois (pas répétée chaque jour), pour qu’elle ne
  passe pas inaperçue même si personne n’ouvre Réglages.
* **Après l’expiration** : rien n’est encore masqué. Un **délai de grâce de 7 jours** commence, pendant lequel
  la licence continue de fonctionner pleinement ; c’est volontairement généreux, pour qu’un renouvellement en cours (une
  facture en traitement, un fichier pas encore réinstallé) ne provoque jamais de mauvaise surprise
  pendant les heures de bureau. Une alerte de gravité plus élevée marque le début du délai de grâce.
* **Une fois le délai de grâce passé lui aussi**, l’installation retombe à l’édition Community (le plafond
  de 100 appareils et tout ce qui est décrit ci-dessus) jusqu’à ce qu’une licence valide soit de nouveau installée.

<!-- source-sha256: d67a42e593cca8379b9d124077919120092f73979f66cc28b33584b55290aee4 -->
