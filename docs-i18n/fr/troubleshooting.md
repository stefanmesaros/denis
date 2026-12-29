# Dépannage

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/troubleshooting.md) fait foi.*

**« cannot open en0 for capture … Permission denied »**
La capture de paquets exige des privilèges. Linux : `sudo setcap cap_net_raw,cap_net_admin=eip ./denis` (ou exécution en root /
via l’unité systemd). macOS : installez le ChmodBPF de Wireshark ou exécutez avec `sudo`.

**« binding web UI on 127.0.0.1:8080 … Address already in use »**
Un autre DENIS (ou un autre programme) occupe le port ; le port 8080 en particulier est très demandé. Rien n’est repris et
rien n’est envoyé sur le réseau quand cela se produit. Démarrez DENIS sur un port libre : `--listen 127.0.0.1:9000` (ou `0.0.0.0:9443`
pour y accéder depuis le réseau). `ss -ltnp` (Linux) ou `lsof -nP -iTCP -sTCP:LISTEN` (macOS) montre qui occupe un port.
Pour le service systemd, réglez `DENIS_LISTEN` dans `/etc/denis/env` et redémarrez-le ([Déploiement](deployment.md#installer-sur-un-serveur-linux-un-service-permanent)).

**Aucun appareil n’apparaît**
Vérifiez `denis interfaces` et passez `--iface`. En Wi-Fi, certains points d’accès isolent les clients (pas de diffusion entre
eux). La découverte passive ne trouve que les appareils qui s’annoncent ; sans `--passive-only`, un balayage ARP
trouve les autres en quelques secondes. Les interfaces virtuelles/VPN (`utun`, `docker0`) ne sont pas surveillées par défaut.

**J’ai oublié le mot de passe administrateur**
Sur le serveur : `denis user reset admin`. La commande affiche un nouveau mot de passe à usage unique.

**L’interface continue d’afficher la page de connexion**
La session a expiré (12 h d’inactivité / 7 jours), un changement de mot de passe ailleurs vous a déconnecté, ou le cookie est
marqué `Secure` alors que vous êtes en HTTP simple (`--secure-cookies` exige du HTTPS devant). Après la mise à niveau vers la 4.10.0,
toute session de console se termine une fois : derrière TLS, le cookie de session a un nouveau nom (`__Host-denis_session`) ; reconnectez-vous.
Il en va de même de la connexion d’opérateur d’un technicien MSP (`__Host-denis_operator`).

**403 « unexpected Host header »** (`code: unexpected_host`)
DENIS ne répond qu’aux requêtes dont le `Host` est `localhost`, `127.0.0.1` ou `[::1]` quand il est lié à la boucle locale (défense
contre le DNS rebinding). Derrière un proxy inverse, transmettez le `Host` d’origine (`proxy_set_header Host $host;`).

**« Pas encore de référence de trafic » / les graphiques de trafic du Tableau de bord et l’onglet OT sont vides**
L’analyse du trafic a besoin de `--flows` (ou `--profile ot`) et d’un trafic qui atteint le collecteur. Voir
[Concepts › Visibilité](concepts.md#visibilité--ce-quon-voit-depuis-où).

**Trop d’alertes**
Normal pendant les premiers jours sur un réseau chargé. Utilisez `--rule-weight new_destination=0.5`, augmentez `--min-score`,
privilégiez les règles sur les appareils calmes, et acquittez ce que vous avez traité. Pendant les premières 24 heures, les nouveautés
sont apprises et ne déclenchent pas d’alerte.

**Un appareil a le mauvais type ou le mauvais système d’exploitation**
Modifier l'appareil → Type d'appareil / Système d'exploitation. Votre valeur est utilisée partout. Le *Pourquoi cette supposition* de la page de l’appareil
montre ce que DENIS a vu.

**Deux exemplaires de chaque appareil dans Sites (ou dans la liste d’appareils « Tous les sites »)**
Deux collecteurs sur le même segment réseau, chacun rapportant les mêmes appareils sous son propre site. Sites →
*Même réseau que…* sur la ligne de l’agent (un administrateur ; la page Sites le suggère aussi quand un agent voit
la plupart des mêmes appareils que la capture locale) montre d’avance ce que fait une jonction, puis envoie les futurs rapports
de cet agent dans le site local. Les copies qu’il a déjà listées restent sous son propre site et cessent de se mettre à jour tant que vous ne les fusionnez pas : cochez *Fusionner aussi…* dans la
boîte de dialogue de jonction ou, pour une jonction faite plus tôt, utilisez *Fusionner les copies laissées…* sur la page Sites (elle montre d’abord un aperçu,
s’exécute en arrière-plan, et les modifications propres aux copies ne sont pas reportées). Un site qui a
reçu une synchronisation de relais MSP ne peut pas être joint.

**Un agent ne se connecte pas**
Vérifiez `denis agent-token list` (révoqué ?), l’adresse `--ingest-listen` du maître et le pare-feu, que l’identifiant de l’agent
correspond au jeton, et que l’agent peut atteindre `https://MASTER:8081/api/v1/ping` avec le jeton (et possède l’autorité de certification du maître : `--master-ca`).
Depuis la 4.5.4, l’agent distingue les deux cas à son démarrage. `the master ... rejected the token (401)` (ou `refused
this agent (HTTP 403)`) arrête le démarrage : émettez un nouveau jeton sur le maître (Sites, Ajouter un agent). La même réponse pendant que
l’agent tourne (un jeton révoqué entre-temps) lui fait dire `collecting, the master refuses this agent since ...` : il continue
à collecter et garde ses rapports sur disque jusqu’à ce qu’il soit démarré avec un jeton que le maître accepte. Tout le reste
(`collecting, master unreachable since ...` avec la raison : un nom qui ne se résout pas, une connexion refusée, un
délai dépassé, une erreur TLS) ne l’arrête pas : l’agent collecte et garde ses rapports sur disque. Une **erreur TLS qui ne
disparaît pas** (`certificate`, `UnknownIssuer`) signifie un `--master-ca` erroné ou manquant, pas une panne : l’agent collectera
pendant 72 heures et ne livrera rien tant que l’autorité de certification n’est pas corrigée ; lisez donc la raison dans la ligne du journal.

**Un site a été coupé du maître : ce qui est conservé, ce qui est perdu**
Regardez `agent-status.json` dans le dossier de données de l’agent (`/var/lib/denis-agent/` pour le service installé) ou le
journal de l’agent (`journalctl -u denis-agent`) : `collecting, master unreachable since ...; N report(s) (X MiB) wait on disk`
est répété toutes les dix minutes. Rien n’est perdu tant que la file est sous ses limites (512 MiB par défaut,
`DENIS_AGENT_OUTBOX_MAX_MB`, et 72 heures). Quand une limite est atteinte, le journal dit `report(s) waiting for the master
were dropped, oldest first` ; après le retour de la liaison, la page **Santé** du maître nomme le site avec le nombre de
rapports et la période, et le journal d’audit contient `agent.batches_dropped`. Les enregistrements de trafic de cette période ne peuvent pas
être récupérés. Après le retour de la liaison, la file se vide à environ un rapport par seconde : une panne d’un jour demande à peu près
vingt-cinq minutes de rattrapage (meilleure estimation d’après le rythme, non mesuré). Si le disque de l’agent est plein, le journal dit
`a report could not be written to the queue on disk` ; l’agent garde alors un rapport en mémoire, comme avant la
4.5.4, jusqu’à ce que le disque ait de nouveau de la place. Voir
[Un site continue de collecter pendant que le maître est absent](deployment.md#un-site-continue-de-collecter-pendant-labsence-du-maître).

**Problèmes de base de données**
Restaurez la dernière sauvegarde avec `denis restore`, ou en copiant le fichier, exactement comme le décrit [Exploitation](operations.md#sauvegarde-et-restauration) :
deux fichiers à côté de la base doivent partir aussi, sinon ils endommagent la copie restaurée. Ne modifiez jamais la base de données.

**La connexion dit « trop de tentatives », ou le compte est verrouillé**
Cinq mots de passe ou codes erronés depuis une adresse verrouillent ce compte pour cette adresse : 30 secondes, en doublant tous les
cinq essais erronés supplémentaires, jusqu’à 15 minutes. Une adresse qui s’est connectée avec succès au cours des 30 derniers jours n’est pas
bloquée par les essais erronés d’autres personnes, mais une adresse qui ne l’a jamais fait l’est, après 25 essais erronés d’où qu’ils viennent (elle attend
la fin du verrouillage). 20 échecs depuis une même adresse
en 10 minutes répondent HTTP 429 jusqu’à la fin de la fenêtre. Une rafale de connexions au même instant peut répondre HTTP 503 avec
`Retry-After` : attendez et réessayez. Détails : [Sécurité](security.md#limites-de-connexion-et-verrouillage). Un redémarrage efface tout cela.

**« clé d’accès obligatoire » après la connexion**
Un administrateur a rendu une clé d’accès obligatoire (*Réglages → Connexion et sécurité*) et votre compte n’en a pas. DENIS l’impose désormais
lui-même à chaque requête : ajoutez une clé d’accès sous *Mon compte*, puis continuez. Si les clés d’accès sont désactivées sur cette
console, l’exigence n’est pas appliquée, puisqu’elle ne pourrait pas être remplie. Un compte uniquement par clé d’accès dont un administrateur a réinitialisé
le mot de passe peut toujours se connecter avec la clé d’accès.

**Un jeton d’API voit soudain moins de sites, ou a cessé de fonctionner**
Un jeton suit le compte qui l’a créé : il cesse de fonctionner tant que ce compte est désactivé ou supprimé, ne dépasse jamais son
rôle, et reprend les réglages d’accès par site de ce compte ([API](api.md#jetons-dapi-pour-les-scripts-et-les-intégrations)).

**La page Santé dit que l’analyseur de paquets a planté, ou qu’un tampon de signaux a débordé**
Les deux signifient que certains paquets ont été ignorés et non analysés. Conservez le journal du service (l’analyseur journalise une ligne à débit limité par
plantage) et signalez-le avec l’heure. Un tampon de signaux plein signifie généralement que quelque chose sur le réseau le balaie ou
l’inonde de requêtes DHCP. Voir [Exploitation](operations.md#avertissements-de-santé-qui-signalent-des-données-que-vous-ne-voyez-pas).

**Les événements ou le trafic d’un site distant manquent, et la page Santé nomme son agent**
L’horloge de l’agent est fausse : les enregistrements en avance de plus d’une heure sur le maître ou vieux de plus de 7 jours sont abandonnés. Activez NTP
là-bas. Les données antérieures à la correction restent manquantes.

**Un appareil a été supprimé, et il est revenu comme un nouvel appareil**
Un appareil que quelqu’un a enregistré à la main et supprimé après que la découverte l’avait déjà trouvé est retiré de l’inventaire
actif à la prochaine écriture (le journal dit « deleted from the database while discovery still had them »). S’il est toujours
sur le réseau, il est de nouveau enregistré comme un nouvel appareil. Les versions antérieures cessaient à ce moment d’écrire l’inventaire local
jusqu’à un redémarrage.

**Le journal dit « two collectors report as agent ... »**
Deux machines tournent avec la configuration et le jeton d’un même agent (une machine virtuelle ou une image copiée). Leurs appareils s’écrasent
mutuellement sur ce site. Enrôlez la copie comme un agent à part entière.

**Un commutateur paraît incomplet, ou un appareil paraît débranché**
La page Santé dit que le commutateur n’a rendu qu’une partie de ses tables SNMP. Une table était trop grande pour être lue dans les limites de sécurité
(lignes, temps ou octets), et la carte du commutateur la nomme. La topologie de ce commutateur n’est pas complète.

**« DENIS n’a pas pu lire le commutateur … depuis ce serveur », ou « Perte de surveillance » sur le Tableau de bord**
Ce serveur n’a pas obtenu de réponse du commutateur, ou a obtenu une erreur ; cela ne dit **pas** que le commutateur ou les appareils derrière lui sont
en panne, et leur état n’est pas connu entre-temps. La ligne du commutateur et le tableau *Lectures des commutateurs* de la page Santé donnent la raison
de la dernière tentative et le nombre d’échecs consécutifs. Vérifiez, depuis le serveur DENIS lui-même (pas depuis votre bureau) : l’adresse de
gestion du commutateur, la communauté en lecture ou l’utilisateur SNMPv3 en lecture et ses mots de passe (après une restauration, ils doivent être saisis
de nouveau), que le commutateur autorise SNMP depuis l’adresse de ce serveur et, pour un commutateur sur un site distant, que ce serveur
a une route ou un VPN vers cette adresse et que le port UDP 161 est laissé passer. Après trois lectures échouées de suite, DENIS
ne lit le commutateur qu’un intervalle sur deux ; **Lire maintenant** essaie immédiatement, et une bonne lecture le remet au calendrier
normal et clôt l’avis. Un **Lire maintenant** échoué n’ouvre jamais l’avis (voir
[Commutateurs](switches.md#état-des-ports--comment-un-commutateur-est-lu-et-ce-qui-est-annoncé-460)).

**« Le commutateur … n’est pas lu : … » (non autorisé)**
La politique de sortie du locataire n’autorise pas ce serveur à atteindre l’adresse du commutateur. Modifiez la politique ou
l’adresse ; `--passive-only` et le profil OT n’arrêtent pas la lecture d’un commutateur que vous avez ajouté.

**« Les lectures des commutateurs sont en retard »**
DENIS lit les commutateurs l’un après l’autre ; un commutateur lent, ou un commutateur qui ne répond pas et attend son délai maximal,
retarde donc les autres. La page Santé nomme le commutateur ayant le plus long retard. Réparez ou mettez en pause le commutateur qui ne répond pas, ou choisissez
un intervalle plus long.

**Les compteurs de trafic sont « Ignoré »**
La lecture des compteurs a pris plus que les 5 secondes qui leur sont accordées ; ils ont donc été écartés de cette lecture ; la liste des ports
et la topologie ont tout de même été lues, et la lecture suivante mesure toute la période. La page Santé avertit quand cela arrive dans 3 des
12 dernières lectures d’un commutateur. Un commutateur avec beaucoup de ports ou un agent SNMP lent en est la cause habituelle (meilleure estimation) ; un
intervalle plus long ne change rien aux 5 secondes.

**Un port dit « Non proposé par ce commutateur »**
Le commutateur ne donne aucun compteur d’octets pour ce port, ou seulement des compteurs 32 bits, auxquels DENIS ne se fie pas sur un port plus rapide que
10 Mbit/s avec un intervalle de 5 minutes (ils peuvent repartir de zéro plus d’une fois entre deux lectures sans qu’on le voie). Vérifiez
si le micrologiciel ou les réglages SNMP du commutateur proposent les compteurs 64 bits (`ifHCInOctets`) ; en SNMPv2c et SNMPv3, ils font
partie de l’IF-MIB standard. DENIS n’affiche pas un chiffre deviné à la place.

**Un port dit « Inconnu », ou un graphique a une lacune**
Les mots à côté en donnent la raison : le commutateur a redémarré ou ses compteurs sont repartis, le commutateur a donné le numéro de
port à un autre port, la lecture n’était pas plausible, trop de temps depuis la lecture précédente, lue en partie, ou ignorée. La
liste *Lacunes dans ce graphique* sous le graphique du port donne chaque lacune avec sa raison et l’heure de la dernière mesure
valide. Une lecture après la cause, la valeur est normalement revenue (« Mesure en cours : il faut deux lectures » entre-temps). Une
longue lacune marquée « Perte de surveillance » signifie que le commutateur n’a pas été lu du tout à ce moment-là : voir la première entrée ci-dessus. Un port qui
n’avait pas de liaison est dessiné comme un zéro mesuré, pas comme une lacune.

**Les appareils IPv6 n’apparaissent pas**
IPv6 est désactivé sauf si `--ipv6` est donné. La découverte active de nouvelles adresses IPv6 ne tourne pas avec `--passive-only` ni dans le
profil OT (sauf avec `--active`), et ne trouve que les appareils qui répondent depuis une adresse construite à partir de leur adresse matérielle.
Les flux IPv6 et le trafic industriel décodé ont aussi besoin de `--ipv6-subnet` pour vos préfixes. Voir
[Concepts](concepts.md#ipv6-facultatif).

**Un protocole industriel n’affiche aucun appareil GOOSE, Sampled Values ou PROFINET**
Le trafic de couche 2 reste à l’intérieur de son commutateur ou VLAN : mettez en miroir le bus de station (GOOSE), le bus de processus (Sampled Values) ou le
commutateur de cellule (PROFINET). Les Sampled Values sont désactivées tant qu’elles ne sont pas activées sous *Réglages → Capture → Interface réseau* (un redémarrage est
nécessaire). Voir [guide OT](ot-guide.md#trafic-de-couche-2--goose-sampled-values-profinet).

**Un arrêt ou un téléchargement de programme d’un Siemens S7-1200/1500 n’a levé aucune alerte de commande de contrôle**
Non signalé pour S7comm-plus, volontairement (voir [guide OT](ot-guide.md#limites-à-connaître)). Le S7comm classique l’est toujours.

**Un blocage est refusé**
L’essai à blanc dit pourquoi. Raisons courantes : la cible est DENIS lui-même ou la passerelle, elle figure sur la liste *Ne jamais
bloquer ces …* de ce connecteur, l’application des mesures est désactivée ou la limite horaire est atteinte, ou l’adresse est nommée dans une alerte
`arp_conflict` ouverte ou deux appareils la détiennent actuellement dans l’inventaire (cochez la reconnaissance si vous acceptez que le mauvais appareil puisse être touché). Une levée n’est jamais
refusée pour ces raisons. Voir [Zones et stratégies](segmentation.md#connecteurs-dapplication).

**`--report-to` ne fait rien**
Cherchez « --report-to ignored » dans le journal : une adresse `http://` (sans `--report-to-allow-plain-http`) ou une autre
adresse inacceptable désactive le relais, et DENIS continue sans lui.

## Le navigateur dit que la connexion n’est pas privée / avertissement de certificat

DENIS utilise HTTPS avec un certificat qu’il a créé lui-même, que les navigateurs ne connaissent pas. Faites confiance une fois à l’autorité de certification DENIS (*Réglages → Connexion et sécurité → Certificat HTTPS → Télécharger le certificat de l'AC*, ou `tls/ca.pem` à côté de la base de données) ou installez-y votre propre certificat. Ouvrez la console par un nom ou une adresse couvert par le certificat (`localhost`, le nom de cette machine, ses adresses IP, ou un `--tls-name`) ; sinon le navigateur signale une non-concordance de nom. Un `curl` a besoin de `--cacert tls/ca.pem`.

## Le paquet de diagnostic (4.8.0)

Quand quelqu’un vous aide, donnez-lui le paquet de diagnostic au lieu de décrire le problème : **Réglages, Cet ordinateur, Paquet de
diagnostic** (administrateurs de toute l’installation). C’est un seul fichier, `denis-diagnostics-<date>.json.gz`, créé sur cet
ordinateur et envoyé nulle part ; c’est vous qui décidez qui le reçoit. **Afficher le contenu du fichier** montre exactement le JSON que
**Télécharger le fichier** enregistre.

Ce qu’il contient (une liste fixe, rien d’autre n’est jamais lu) :

* `version` : la version du programme, comment il a été construit, le numéro de schéma de la base de données et son plancher de compatibilité ;
* `environment` et `host` : les chiffres propres de l’ordinateur (voir [exploitation](operations.md#les-chiffres-propres-de-lordinateur-480)), un
  échantillon et les 10 dernières minutes des graphiques du processeur ;
* `health` : la réponse de la page Santé, telle qu’un administrateur la lit (les tâches de fond ont leur propre section) ;
* `capture` : chaque interface de capture, son état et ses compteurs, et ses derniers changements d’état ;
* `jobs` : l’état des tâches de fond et leur dernière erreur ;
* `settings` : une courte liste fixe de réglages (capture, les interrupteurs de détection, le canal de mise à jour), aucun autre ;
* `log` : les 1 000 dernières lignes d’avertissement et d’erreur du programme, chacune coupée à 256 caractères. Elles sont gardées en mémoire uniquement
  (vide après un redémarrage), et une valeur suivant un mot comme password ou token est remplacée avant que la ligne ne soit gardée.

Ce qui n’y figure jamais : utilisateurs, empreintes de mots de passe, sessions, jetons d’API, secrets d’authentification, réglages d’une intégration ou d’un
connecteur, canal de notification, communauté SNMP d’un commutateur, clé des données, aucune ligne d’appareil ou d’alerte.

**Adresses.** Par défaut, chaque adresse IPv4 et IPv6, adresse matérielle (MAC) et nom d’hôte (y compris ceux à l’intérieur des phrases de
la page Santé et des lignes de journal) est remplacé par un substitut, `ip-1`, `mac-3`, `host-2`, la même adresse recevant toujours le même
substitut à l’intérieur d’un fichier ; un lecteur peut ainsi voir que deux lignes concernent un même appareil, mais pas lequel. Un nom d’hôte est le
nom d’un commutateur ou d’un agent que la page Santé liste, ou tout nom à points qui ne se termine pas comme un fichier (`core.example.net`) ;
la règle prend trop plutôt que trop peu. Cochez **Inclure les adresses (IP, matérielles et noms d'hôte)** pour les conserver. Une section qui n’a pas pu être lue
dit `{"available": false, "why": "cannot_tell"}` et la raison est une ligne d’avertissement dans le même fichier.

Chaque téléchargement est écrit dans le journal d’audit sous `diagnostics.bundle` (quelles sections, avec ou sans adresses, combien
d’octets). Un jeton d’API ne peut pas le créer, et le MSP non plus ; la console d’un client ne répond qu’à son propre administrateur.
Interface : `GET /api/diagnostics/preview`, `POST /api/diagnostics/bundle` ([API](api.md)). Regardez le fichier avant de le
transmettre. Notre degré de certitude : *vérifié* pour les secrets (un test construit un paquet à partir d’un stockage contenant toutes sortes de secrets que DENIS
conserve), *meilleure estimation* pour les noms privés qui ne sont pas des noms d’hôte (une valeur en texte libre que vous avez saisie vous-même n’est pas reconnue).

<!-- source-sha256: eb735c7fd3666b1915132dbdd5365c7dbdf719be8312e50463f172eb0ccf2596 -->
