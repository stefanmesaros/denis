# Application des mesures : Palo Alto Networks PAN-OS

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/paloalto.md) fait foi.*

État : **Vérifié sur un Palo Alto PA-220, PAN-OS 10.1.14-h9 : blocage d’un appareil par le groupe dynamique, levée, expiration automatique, prolongation, Terminer les sessions, quarantaine par le groupe dynamique (entrée et sortie en environ 10 s), le tag survivant à un redémarrage du pare-feu avec un blocage actif, blocage d’un flux par la règle statique et un commit (lent : des minutes) ; non testé : le réenregistrement d’un tag perdu sur le matériel, la HA, IPv6, le blocage par groupe d’adresses statique et le groupe de quarantaine statique.** Un blocage par le groupe dynamique ne compte comme en vigueur que quand le groupe du pare-feu liste l’adresse (`show object dynamic-address-group`) ; DENIS attend cela jusqu’à 20 secondes au total, met ensuite fin aux sessions ouvertes, et montre l’action comme non confirmée si le groupe ne liste jamais l’adresse (le tag reste). Un pare-feu qui refuse cette lecture n’est plus interrogé : l’action n’est pas confirmée, avec le texte « DENIS n’a pas pu lire l’appartenance au groupe sur ce pare-feu », et la vérification horaire laisse telles quelles uniquement les lignes de ce groupe. La réponse de l’API XML à cette lecture a été capturée sur le PA-220 (vide sans blocage, l’adresse bloquée listée pendant un blocage) et les tests de DENIS utilisent ces réponses ; le blocage avec l’attente de la 4.2.1 n’a pas encore été exécuté de bout en bout sur le matériel. Terminer les sessions a été testé : une session SSH ouverte a été coupée et DENIS a signalé Terminé en 3 secondes. Mesuré sur le banc (2026-10-20) : *Tester la connexion* a trouvé la correspondance du groupe dynamique, la règle de refus en premier et l’API User-ID autorisée ; *Bloquer l’appareil* par le groupe dynamique a pris effet en moins de 10 secondes (un tag d’API, aucun commit) et sa levée a pris 8 secondes ; *Bloquer une connexion* par la règle de refus statique avec un commit a fonctionné, et sa levée anticipée a pris environ 2 minutes et demie (le commit). Les actions vérifiées ne portent aucune mention *Expérimental* et n’exigent aucun des deux réglages de laboratoire (4.2). Tout le reste ci-dessous a été construit à partir de la documentation de l’API XML publiée pour PAN-OS et vérifié contre un pare-feu simulé dans les propres tests de DENIS, et reste *Expérimental*. Les réponses de l’API User-ID que donne le pare-feu simulé ont été prises du même PA-220. Les noms de menus ci-dessous peuvent différer légèrement entre les versions de PAN-OS ; votre premier test, tel que décrit, le montrera.

Usage en laboratoire : *Bloquer l’appareil* par le groupe d’adresses dynamique et *Bloquer une connexion* sont validés sur du matériel réel et n’ont besoin d’aucun réglage de laboratoire. Le blocage d’hôte par le groupe d’adresses statique n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. Les autres actions (quarantaine par le groupe statique) exigent en plus *Autoriser les actions expérimentales (usage en laboratoire)*. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

## Configuration rapide sans commits (recommandée, 4.2)

DENIS bloque un appareil en enregistrant **son propre tag** pour l’adresse de l’appareil par l’**API XML User-ID** de PAN-OS
(`type=user-id`). Un **groupe d’adresses dynamique** que vous créez une fois, dont la seule correspondance est ce tag, prend l’adresse
aussitôt, et **votre règle de refus** qui utilise le groupe fait le blocage. Rien n’entre dans la configuration candidate, il n’y a donc
**aucun commit** pour un blocage ou une levée : le temps pour bloquer est de l’ordre de quelques secondes, et non des minutes qu’un commit prend sur un PA-220. C’est
la méthode par défaut pour *Bloquer l’appareil* et *Quarantaine* partout où elle est configurée ; le groupe d’adresses statique (ci-dessous) reste le
repli que vous choisissez explicitement.

**Les tags de DENIS sont les siens.** Chaque installation DENIS utilise `denis-blocked-<id>` et `denis-quarantine-<id>`, où `<id>` est
l’étiquette de propriétaire à six caractères de l’installation ; le formulaire du connecteur remplit les noms quand vous enregistrez, et *Tester la connexion*
les montre. DENIS conserve dans l’enregistrement de chaque action exactement quelle adresse et quel tag il a enregistrés, lit la liste des
adresses enregistrées du pare-feu avant chaque enregistrement et chaque retrait, et **n’enregistre ni ne retire jamais un tag dont il n’a aucun enregistrement** :
si une adresse porte déjà le tag de DENIS sans action DENIS, le blocage est refusé avec la commande pour le consulter sur le
pare-feu, et DENIS ne le reprend jamais.

1. *Objects → Tags → Add* : `denis-blocked-<id>` (et `denis-quarantine-<id>` si vous utilisez la quarantaine). Utilisez les noms exacts que le
   formulaire du connecteur DENIS montre après un premier enregistrement (étape 7). On n’a pas encore vérifié si le groupe dynamique a besoin de l’objet tag ou accepte un
   nom saisi ; l’objet tag ne coûte rien et le rend sélectionnable.
2. *Objects → Address Groups → Add* : nom `DENIS-DYN-BLOCK`, *Type* **Dynamic**, *Add Match Criteria* `denis-blocked-<id>` :
   la correspondance se lit `'denis-blocked-<id>'`, et rien d’autre n’y figure. DENIS refuse un groupe dont la correspondance contient autre chose
   (par exemple `'denis-blocked-<id>' or 'x'`), parce qu’alors sa règle de refus bloquerait aussi d’autres adresses.
3. *Policies → Security → Add*, puis placez-la **tout en haut** : `DENIS-DYN-BLOCK-deny`, zone source votre zone interne (ou any),
   adresse source `DENIS-DYN-BLOCK`, destination any, application any, service any, action **Drop**, journalisation à la fin de la session.
   En option, une seconde règle avec `DENIS-DYN-BLOCK` comme destination. DENIS vérifie avant chaque blocage, et chaque minute
   tant qu’un blocage est actif, qu’une règle de refus activée abandonne **tout** ce qui vient du groupe et qu’**aucune règle d’autorisation activée
   ne se trouve au-dessus d’elle**. Seule compte une règle avec le groupe comme source, avec destination, application et service `any`,
   zones source et destination `any`, sans source ni destination niée, sans planification, et sans utilisateur source, catégorie d’URL ni
   profil HIP autre que `any` : une règle qui n’abandonne qu’une partie du trafic (une zone, `application-default`, une application,
   la nuit seulement) ou seulement le trafic *vers* le groupe ne prouve pas le blocage, et DENIS refuse avec « Aucune règle de refus
   activée n’utilise ... ».
4. Quarantaine (facultatif) : un groupe dynamique `DENIS-DYN-QUARANTINE` avec la correspondance `'denis-quarantine-<id>'`, et **vos propres**
   règles pour lui : des règles d’autorisation pour ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation), et **en dessous
   une règle de refus pour le reste** : source `DENIS-DYN-QUARANTINE`, destination any, zones any, application any, **service any
   (pas `application-default`)**, action Drop. DENIS ne crée jamais de règle d’autorisation. À partir de la 4.3, il vérifie (dans *Tester la connexion*,
   avant chaque quarantaine et chaque minute tant qu’une est active) qu’une telle règle de refus abandonne **tout le reste** venant du
   groupe, par le même test que la règle de refus du blocage. Une règle de refus avec le service `application-default` n’abandonne que les
   ports par défaut des applications et laisse un appareil en quarantaine sortir par tous les autres ports (observé dans le laboratoire du propriétaire,
   2026-10-21) : DENIS la refuse et dit que le service et l’application doivent être `any`. Vos règles d’autorisation pour le groupe
   au-dessus de la règle de refus sont listées dans *Tester la connexion* comme « autorisé à sortir de la quarantaine : règle ... (applications ... ;
   services ...) », à titre d’information. Une règle d’autorisation activée au-dessus de la règle de refus qui **ne** nomme **pas** le groupe (par
   exemple une règle LAN vers Internet avec source any) peut laisser sortir un appareil en quarantaine, et est refusée comme pour le blocage.
   Une quarantaine active dont la règle de refus ne passe plus est montrée comme *non confirmée* à la vérification suivante.
5. *Device → Admin Roles → Add* `denis-api-dag` : API XML **User-ID Agent** (enregistrer et retirer des tags), **Operational
   Requests** (la liste des adresses enregistrées, fin des sessions, modèle et durée de fonctionnement du pare-feu) et **Configuration**
   (DENIS lit le groupe et les règles de sécurité ; il n’écrit aucune configuration pour ces méthodes). Ajoutez **Commit** seulement si vous
   utilisez aussi le groupe statique ou les blocages de flux. Web UI et REST API désactivées, Command Line None. *Device → Administrators* : le compte
   DENIS avec ce rôle. On n’a pas encore vérifié si *User-ID Agent* seul suffit pour les écritures de tags.
6. **Faites un commit une fois.** C’est le seul commit dont la méthode a besoin.
7. Dans DENIS (*Réseau → Équipements → + Ajouter un connecteur… → Palo Alto Networks PAN-OS*) : **Nom du groupe d’adresses dynamique de blocage**
   `DENIS-DYN-BLOCK` ; laissez **Étiquette de blocage** vide et enregistrez : DENIS remplit `denis-blocked-<id>`. Utilisez ce nom aux étapes 1 et 2.
   En option, la paire pour la quarantaine. Le **Nom du groupe d’adresses de blocage** statique est désormais facultatif. Appuyez sur **Tester la connexion** : elle
   doit dire que le groupe dynamique a été trouvé avec la bonne correspondance, que la règle de refus est en premier, et que l’API User-ID est
   autorisée. Pour prouver le dernier point, elle enregistre le tag de sonde propre à DENIS `denis-probe-<id>` pour `192.0.2.255` (une adresse de
   documentation jamais routée, à laquelle aucun groupe ne correspond) puis le retire ; rien d’autre n’est écrit. Cela fonctionne aussi avec
   l’application des mesures désactivée, pour que vous puissiez tester avant de l’activer ; ce n’est pas fait pendant que DENIS installe une mise à jour
   ou sur un nœud de grappe qui n’est pas le leader, et le test dit alors que l’autorisation User-ID n’a pas été testée.
8. Vérification en ligne de commande ensuite : `show object registered-ip all` ne liste rien de DENIS. Après un blocage, il liste l’adresse avec
   `denis-blocked-<id>`, et `debug object registered-ip show tag-source ip <address> tag all` montre l’API XML comme source.

Équivalent en ligne de commande des étapes 2 et 3 (mode configuration ; vérifiez la syntaxe sur votre version) :
```
set tag denis-blocked-<id>
set address-group DENIS-DYN-BLOCK dynamic filter "'denis-blocked-<id>'"
set rulebase security rules DENIS-DYN-BLOCK-deny from any to any source DENIS-DYN-BLOCK destination any application any service any action drop log-end yes
move rulebase security rules DENIS-DYN-BLOCK-deny top
commit
```

**Ce que fait un blocage par le groupe dynamique.** DENIS lit la configuration et les tags de l’adresse, enregistre son tag pour
l’adresse (un appel, sans commit), attend que le groupe dynamique liste l’adresse (`show object dynamic-address-group`,
chaque seconde jusqu’à 20 secondes) et seulement alors met fin aux sessions ouvertes de l’appareil (`clear session`), parce qu’un changement
d’un groupe dynamique ne met pas forcément fin aux sessions déjà ouvertes, et une session ouverte avant que le groupe ait l’adresse
resterait autorisée. L’action ne compte comme *appliquée* que quand DENIS a relu le tag depuis le pare-feu, que le groupe liste
l’adresse et que la configuration tient toujours. Si le groupe ne liste pas l’adresse à temps, l’action est *non confirmée* (le
tag reste, les sessions sont terminées une fois, et la vérification suivante la confirme quand le groupe a rattrapé son retard ; cette vérification met d’abord fin une fois de plus aux sessions ouvertes, et depuis la 4.6.0 elle ne le fait que tant que l’application des mesures est activée, que DENIS n’est pas en cours de mise à jour et que ce nœud est le leader : sinon l’action reste *non confirmée* jusqu’à une vérification ultérieure). Une levée retire exactement les tags de l’enregistrement de l’action que le pare-feu
liste encore, puis relit. Une réponse perdue laisse l’action *non confirmée* ; **Vérifier maintenant** ou une levée la règle (les deux
appels peuvent être répétés sans risque). Une levée, une vérification et un réenregistrement lisent et écrivent dans le vsys où le blocage a été fait
(son enregistrement dit lequel), et chaque lecture des adresses enregistrées nomme ce vsys.

**Redémarrages.** Les tags enregistrés par l’API User-ID sont des données d’exécution, pas de la configuration. Sur un PA-220 avec PAN-OS
10.1.14-h9, un tag enregistré était toujours là après un commit et après un redémarrage complet ; les autres modèles et versions, un basculement
HA et un redémarrage du plan de données ne sont pas testés. DENIS vérifie donc le pare-feu régulièrement et après chaque redémarrage qu’il
constate. Si le tag d’un blocage manque, DENIS montre l’action comme non confirmée et, après un redémarrage, réenregistre le tag quand vos réglages
le permettent.

**Limites.** Les adresses enregistrées d’un pare-feu sont partagées par toutes les sources (surveillance des VM, Panorama, autres
intégrations). Un PA-220 et un PA-820 en contiennent 1 000, un PA-850 2 500, un PA-3200 200 000 (chiffres de Palo Alto). DENIS refuse un
nouveau blocage quand le pare-feu est à 95 pour cent de la limite de son modèle, et quand DENIS lui-même détient déjà *Au plus ce nombre
d’adresses enregistrées* (200 par défaut). Les deux sont vérifiés au plan et de nouveau juste avant l’enregistrement, pendant que DENIS détient
le verrou de tags du pare-feu, et la part de DENIS est aussi comptée dans la même transaction de base de données qui enregistre l’action, de sorte que
deux blocages appliqués au même moment ne peuvent pas passer les limites ensemble. Tous les connecteurs DENIS de la même adresse de pare-feu
et du même vsys comptent comme un seul : leurs blocages sont ceux de DENIS les uns pour les autres, jamais étrangers, jamais orphelins. IPv4 uniquement. Un blocage de flux (une source, une destination, un port) exige toujours une règle et
un commit : un groupe dynamique est un ensemble d’adresses et ne peut pas exprimer un flux isolé. **Bloquer une connexion, et toute méthode qui
fait un commit (les groupes statiques de blocage et de quarantaine), dit sur sa carte dans la fenêtre Réagir et dans la boîte de dialogue du plan qu’elle exige un
commit et prend des minutes sur un PA-220, et renvoie vers *Bloquer l’appareil* avec le groupe dynamique (sans commit, en quelques secondes) pour un
confinement rapide (4.2).** Depuis la 4.11.0, *Bloquer la connexion* porte « (commit, peut prendre des minutes) » dans son nom comme les autres. La
levée d’une telle action exige aussi un commit et prend autant de temps ; la fenêtre de levée et la liste des réponses actives le disent pendant
que l’action est appliquée ou retirée.

**Risque résiduel.** Un tag est un nom : toute personne ayant l’API peut enregistrer ou retirer `denis-blocked-<id>`. DENIS le remarque à sa
vérification suivante et ne retire jamais un tag qu’il n’a pas enregistré. Quand DENIS retrouve son tag perdu, remis là par quelqu’un d’autre,
l’action le dit : elle reste *non confirmée*, n’est jamais confirmée par ce tag, et sa levée ne retire rien. Un enregistrement n’est
proposé comme un reste de DENIS (un orphelin) que quand l’enregistrement d’une action terminée avait réussi et qu’aucune levée de cette action
n’a retiré le tag ensuite ; un tag qui apparaît après la levée faite par DENIS, ou pour une action qui a échoué, n’est pas à DENIS.
Deux connecteurs d’une même paire HA sous des adresses différentes ne sont pas reconnus comme un seul pare-feu.

**La méthode par défaut.** Quand le groupe dynamique est défini, *Bloquer l’appareil* et *Quarantaine* le présélectionnent dans la fenêtre Réagir,
Autopilot et Protect Me l’utilisent, et `denis nac selftest` le teste. Le groupe statique est proposé en second, avec la mention « (commit,
peut prendre des minutes) », et n’est utilisé automatiquement que sur une instance sans groupe dynamique. Il n’est jamais un repli silencieux :
un blocage échoué par le groupe dynamique est signalé, et vous choisissez vous-même la voie statique. Une levée utilise toujours la
méthode avec laquelle l’action a été faite.

**DENIS vérifie chaque minute (et après un redémarrage).** Une action active dans la base de données de DENIS n’est pas la preuve d’un blocage. Chaque
minute, et aussitôt quand la durée de fonctionnement du pare-feu montre un redémarrage, DENIS lit les adresses enregistrées du pare-feu pour ses
tags et vérifie de nouveau la configuration du groupe. Tout est là : l’action montre quand elle a été vérifiée pour la dernière fois. Un tag manquant, ou le
groupe ou sa règle de refus modifié : l’action est aussitôt montrée comme *non confirmée*, écrite dans le journal d’audit et notifiée. Avec
*Enregistrer à nouveau une étiquette que le pare-feu a perdue* (activé par défaut), DENIS réenregistre alors un tag disparu avec un redémarrage du pare-feu, au plus trois
fois par action et par heure, seulement tant que chaque contrôle de sécurité d’un nouveau blocage autorise encore l’appareil (interrupteur d’urgence, interrupteurs
de laboratoire, adresses protégées, Ne pas toucher), et seule une relecture qui montre le tag rend de nouveau l’action appliquée. Cela
ne compte pas dans la limite horaire (c’est la même action). Depuis la 4.6.0, il attend aussi pendant que DENIS installe une mise à jour
et jusqu’à ce que la nouvelle version soit confirmée (quelques minutes) : l’action reste *non confirmée* avec ce motif, et la
vérification suivante après la confirmation enregistre le tag. L’interrupteur d’application des mesures et le rôle de leader de ce nœud sont redemandés juste
avant l’enregistrement. Une
configuration modifiée n’est jamais « réparée » par DENIS : corrigez le groupe ou la règle, et la vérification suivante confirme l’action. Quand le
pare-feu ne peut pas être lu (ses règles de sécurité non plus, par exemple sans l’autorisation Configuration), ou que DENIS ne peut pas utiliser
le connecteur (un connecteur supprimé, une adresse que la politique de sortie refuse, pas de clé d’API), rien ne change et l’action
montre que DENIS n’a pas pu vérifier, avec l’heure de sa dernière preuve. Juste avant un réenregistrement, DENIS relit
l’action : une action levée, expirée ou modifiée entre-temps n’est pas enregistrée de nouveau. Un résultat inchangé est écrit dans l’action au
plus toutes les dix minutes, et un réenregistrement sauté est écrit dans le journal d’audit quand son motif est nouveau, sinon au plus une fois
par heure.

**Pour mettre fin à un blocage, levez-le dans DENIS.** DENIS ne réenregistre un tag manquant que si le pare-feu a redémarré après que DENIS y a vu
le tag pour la dernière fois. Sans redémarrage, ou quand DENIS ne peut pas lire depuis combien de temps le pare-feu fonctionne, quelqu’un a pu
désenregistrer le tag volontairement : DENIS n’y touche pas, montre l’action comme *non confirmée* avec cette raison et vous prévient (4.10.1 ;
avant, il réenregistrait le tag dans les deux cas). Levez l’action, ou planifiez à nouveau le blocage.

**Le délai propre au pare-feu (4.3, à activer, Expérimental).** Un tag enregistré sans délai reste jusqu’à ce qu’il soit
retiré (« never expire » dans `show object registered-ip`) : si DENIS ne fonctionne pas quand un blocage se termine, le blocage reste jusqu’au
retour de DENIS (la tâche d’expiration lève alors toute action en retard dans la demi-minute environ suivant son démarrage, et la
notification dit « levée N min en retard » quand elle s’est terminée plus de 90 secondes après sa fin). Avec *Laisser le pare-feu retirer lui-même
un tag limité dans le temps (expérimental)* activé dans le connecteur, un blocage ou une quarantaine par un groupe dynamique **qui
a une fin** enregistre le tag de DENIS avec le délai propre à PAN-OS (`<member timeout="...">`) : la durée plus 15 minutes. DENIS
lève toujours lui-même l’action à sa fin et son enregistrement reste ce qui compte ; le pare-feu ne retire le tag de lui-même que
quand DENIS ne le pouvait pas. Détails :

* Désactivé par défaut, et désactivé pour les connecteurs enregistrés avant la 4.3. La boîte de dialogue du plan dit quand un blocage portera le délai, et
  l’enregistrement de l’action et ses étapes le disent (« timeout N s »).
* Une action permanente n’a jamais de délai. Ni une action plus longue que 30 jours moins 15 minutes : PAN-OS accepte au plus 30
  jours, et un délai plus court mettrait fin au blocage avant la fin fixée par DENIS.
* **Prolonger** le renouvelle : avant que DENIS déplace la fin dans son enregistrement, il lit les adresses enregistrées du pare-feu (le tag
  doit être là et être l’enregistrement de DENIS), réenregistre le tag avec le nouveau délai (un second enregistrement remplace
  le délai : observé sur un PA-220, voir ci-dessous), et relit le tag. Si cela est refusé, ou que la réponse est perdue, la
  prolongation est refusée et l’action garde son ancienne fin (« La fin n’a pas été déplacée »). Une action dont le tag porte un délai
  ne peut pas être rendue permanente ni prolongée au-delà de 30 jours à partir de maintenant (le délai ne peut plus être enlevé) : levez-la et
  bloquez de nouveau.
* **La prolongation revérifie sa propre opération (4.5.3).** La prolongation porte l’entrée de journal pour laquelle elle a été lancée et la
  génération de prise en charge de l’action. Après l’attente des autres écritures sur le pare-feu et après la lecture des adresses enregistrées, et juste
  avant la requête d’enregistrement, DENIS vérifie que l’entrée est toujours la prolongation ouverte de cette action et que la prise en charge n’a pas changé ; si
  une entrée a été réglée ou remplacée (un second nœud, une nouvelle prolongation) ou qu’une levée a pris l’action, rien n’est envoyé. Une requête
  déjà partie ne peut pas être retirée : la réponse dit alors que le pare-feu a pris le nouveau délai pendant que l’action avançait,
  DENIS garde la fin la plus proche et lève l’adresse à ce moment-là. Le pare-feu simulé retient une requête entre « appliquée »
  et « répondue » dans les tests pour cela ; cela n’a pas été exécuté sur le matériel.
* Un réenregistrement d’un tag perdu (la vérification à la minute) porte un délai pour le temps restant, selon les mêmes règles.
* Une expiration qui trouve le tag déjà disparu (le délai s’est écoulé, un redémarrage) est une levée normale : il n’y a plus rien à retirer,
  et la relecture le confirme.
* Ce qui est testé : sur un PA-220 avec PAN-OS 10.1.14-h9 (fixtures D4 F6/F7, 2026-10-19), un tag enregistré avec un délai de 120
  secondes avait disparu après 130 secondes, et réenregistrer le même tag avec un délai de 600 l’a gardé au-delà du premier
  délai. La liste des adresses enregistrées ne montre aucun temps restant, DENIS ne peut donc pas relire un délai, seulement que le tag
  est là. Le chemin propre de DENIS (enregistrement avec le délai, prolongation, DENIS arrêté pendant un court blocage) est vérifié contre
  le pare-feu simulé uniquement, et reste **Expérimental** tant qu’il n’a pas été exécuté sur le pare-feu ; la table des validations n’est pas
  modifiée par cela. Essai de laboratoire à faire : arrêter DENIS pendant un blocage de 5 minutes et voir le tag disparaître environ 15 minutes après la fin ;
  prolonger un blocage à durée limitée et voir le tag rester au-delà de l’ancienne fin.

**Mesurer le temps réel pour bloquer.** Le temps qui compte va du clic sur *Appliquer* jusqu’à l’arrêt du trafic de l’appareil,
et non jusqu’à la réponse de l’API. DENIS enregistre le moment où la requête d’application est arrivée comme première étape de l’action (« apply received », en
millisecondes du serveur). Exécutez `denis nac probe-listen --listen 0.0.0.0:8099 --log probe.tsv` sur le serveur DENIS pendant que le client
de test appelle `http://<denis>:8099/probe?seq=<n>` quelques fois par seconde (une petite boucle `curl` avec une pause de 0,2 seconde, ou une
boucle `curl.exe` sous Windows) : chaque ligne de `probe.tsv` est `server_ms`, l’adresse source et le numéro de séquence, sur la
même horloge. Le temps pour bloquer est la dernière requête de sonde moins « apply received » ; le temps avant le retour du trafic après une levée est la
première requête de sonde après le début de la levée. `denis nac selftest` mesure la même chose depuis le début de sa propre application
(`--method address_group` exécute la voie statique sur la même instance pour comparaison).

## Configuration rapide avec le groupe d’adresses statique (repli, environ 20 minutes, plus les commits)

**Ce qui doit être sur le chemin du trafic.** Le pare-feu doit **router ou commuter le trafic que vous voulez arrêter** (l’appareil est
derrière l’une de ses interfaces et communique à travers lui). L’API XML ne peut pas arrêter un trafic qui ne passe pas par le pare-feu, et
deux appareils du même sous-réseau d’un même côté de celui-ci ne le rencontrent jamais. DENIS atteint l’adresse de gestion du pare-feu en HTTPS
depuis le serveur DENIS.

**Deux choses à savoir d’abord.** Chaque modification entre dans la configuration *candidate* et ne compte qu’après un **commit**, qui
prend de quelques secondes à plusieurs minutes sur un PA-220 ; un blocage prend donc nettement plus de temps que sur d’autres appareils. Et un
commit normal publie les modifications en attente de *tout le monde*, DENIS ne valide donc que les modifications de son propre compte administrateur (la
*portée du commit*, étape 3).

1. **Objets faits à la main et règle de refus** (une fois ; DENIS ne les crée jamais). Dans l’interface web :
   * *Objects → Addresses* : `denis-placeholder`, type IP Netmask, `192.0.2.255/32` (une adresse de documentation jamais
     routée). Un groupe statique a besoin d’au moins un membre.
   * *Objects → Address Groups* : `DENIS-BLOCK`, type **Static**, membre `denis-placeholder`. DENIS refuse un groupe dynamique
     ou un groupe sans membre statique.
   * *Policies → Security*, **tout en haut** : `DENIS-BLOCK-deny`, zone source votre zone interne, adresse source `DENIS-BLOCK`,
     zone de destination any, adresse de destination any, application any, service any, action **Drop** (ou Deny), journalisation à la fin
     de la session. Sous vos propres règles qui autorisent du trafic, cette règle ne ferait rien, elle doit donc être la première.
   * Commit.
2. **Le compte d’API.** *Device → Admin Roles → Add* `denis-api-role` : dans *XML API*, activez **Configuration**, **Operational
   Requests** et **Commit** ; laissez **Commit for other admins**, Report, Log, Import et Export désactivés ; *Web UI* tout désactivé ; *Command
   Line* None ; *REST API* tout désactivé. *Device → Administrators → Add* `denis-api` : *Role Based*, profil `denis-api-role`, un long
   mot de passe aléatoire. Dans *Device → Setup → Interfaces → Management* (ou l’interface que vous utilisez), ajoutez le serveur DENIS aux
   *Permitted IP Addresses* ; la liste s’applique à tous les administrateurs, gardez-y donc vos propres adresses. Commit.
3. **La clé d’API.** Créez-la avec un POST qui lit le mot de passe sur l’entrée standard, pour qu’il ne soit ni dans une URL, ni dans l’historique de votre
   shell, ni dans la liste des processus en cours. `fw.pem` est le certificat de l’interface de gestion du pare-feu, ou de la CA qui l’a signé
   (exportez-le sous *Device → Certificate Management → Certificates*) :
   ```
   read -rs PW
   printf '%s' "$PW" | curl -s --cacert fw.pem -X POST 'https://<firewall address>/api/?type=keygen' \
        --data-urlencode 'user=denis-api' --data-urlencode 'password@-'
   unset PW
   ```
   La réponse porte `<key>...</key>`. Collez-la directement dans DENIS (étape 4) ; ne la conservez nulle part ailleurs. DENIS l’envoie dans
   l’en-tête `X-PAN-KEY` et n’utilise que l’API XML. (Ne sautez pas la vérification du certificat
   avec `-k` : le mot de passe irait à quiconque répond.)
4. **Dans DENIS :** *Réseau → Équipements → + Ajouter un connecteur…* → *Palo Alto Networks PAN-OS* : **URL de base**
   `https://<firewall address>`, **vsys** (`vsys1` sauf si vous en utilisez un autre), **Nom du groupe d’adresses de
   blocage** `DENIS-BLOCK`, **Clé d’API**, **Ne jamais bloquer ces adresses IP** (les adresses propres du pare-feu, la
   passerelle et DENIS), **Limiter les commits à cet administrateur uniquement (facultatif)** `denis-api`
   (renseignez-le toujours ; un blocage de flux refuse de s’exécuter sans lui), **Nom du groupe d’adresses de
   quarantaine (facultatif)** (vide sauf si vous avez construit ce groupe), et **Vérifier le certificat TLS** (faites
   approuver le certificat, ou collez un certificat auto-signé en PEM dans **Certificat épinglé** ; ne le décochez que
   dans un laboratoire). Appuyez sur **Tester la connexion** : elle lit et n’écrit rien, et *Commit → Preview Changes*
   doit rester vide.
5. **Réglages → Politique de réponse :** cochez *Autoriser les administrateurs à bloquer des appareils depuis DENIS*. Le blocage par le groupe
   d’adresses statique (le premier essai de cette étape) a aussi besoin de *Autoriser les connecteurs expérimentaux (usage en laboratoire)* ;
   la quarantaine par le groupe statique a en plus besoin de *Autoriser les actions expérimentales (usage en laboratoire)*. Le blocage de flux, la fin
   des sessions, la quarantaine par le groupe dynamique et le blocage par le groupe dynamique sont validés et n’ont besoin
   ni de l’un ni de l’autre.
6. **Premier essai, sur un appareil sans risque :** *Réagir → Bloquer l’appareil* pendant **5 minutes** sur un client de test derrière le pare-feu.
   Attendez-vous à une attente pouvant aller jusqu’à quelques minutes pendant que le job de commit s’exécute (DENIS montre sa durée dans les étapes de l’action ; *Monitor →
   Tasks* montre le job). Ensuite le client perd sa connexion, `DENIS-BLOCK` contient un objet `denis-<tag>-<id>` dont
   la description commence par `DENIS managed; owner`, et à la fin du temps (ou à la **levée**) l’objet est retiré,
   validé par commit et relu. Ensuite *Commit → Preview Changes* doit être vide.

**Ce que fait chaque action et comment elle est vérifiée.** *Bloquer l’appareil* et *Quarantaine* ajoutent et retirent un objet d’adresse dans le
groupe, chacun avec un commit ; l’action ne compte comme appliquée que quand DENIS a relu la configuration **en cours** et trouvé
la modification. *Bloquer un flux* écrit une règle de sécurité de refus en haut de la base de règles (et ses objets d’adresse et de service) avec
un commit partiel de `denis-api`. *Terminer les sessions* exécute `clear session` pour l’adresse et ne modifie aucune configuration. **Prolonger**
ajoute du temps à ce qui reste ou fixe une nouvelle fin à partir de maintenant ([comment](../enforcement.md#réponses-actives)), et demande votre mot de passe. Un commit encore en cours quand DENIS cesse
d’attendre laisse l’action *non confirmée* ; **Vérifier maintenant** ou une levée la règle. Quand le pare-feu répond à un commit
« nothing to commit », DENIS relit la configuration en cours avant de qualifier la modification de publiée (4.6.1) : si la configuration
en cours ne montre pas la modification de DENIS (par exemple un commit partiel pour un administrateur sous lequel la modification n’est pas
listée), rien n’a été publié, DENIS annule ses propres modifications dans la configuration candidate, et le blocage échoue ou la levée
reste ouverte ; s’il ne peut pas lire la configuration en cours, l’action est *non confirmée*.

**Si quelque chose échoue**

* *Un refus parce qu’un autre administrateur a des modifications en attente :* sans la portée du commit, DENIS refuse un commit complet qui
  publierait le travail de quelqu’un d’autre. Définissez la portée, ou validez ou annulez d’abord les modifications en attente.
* *Erreurs d’authentification ou d’autorisation :* la clé d’API appartient au compte indiqué dans *Limiter les commits à cet administrateur uniquement* ; le
  rôle a besoin des autorisations XML API Configuration, Operational Requests et Commit ; le serveur DENIS doit être dans les adresses IP autorisées.
* *« Le groupe n’a aucun membre statique » :* le membre de remplacement manque, ou le groupe est dynamique.
* *Le blocage est appliqué dans DENIS mais le trafic passe encore :* `DENIS-BLOCK-deny` n’est pas la première de la base de règles, ou une
  pré-règle Panorama autorise le trafic (DENIS ne peut pas voir les règles de Panorama), ou « rematch all sessions on config policy change » est désactivé,
  de sorte que les sessions ouvertes continuent jusqu’à leur fin (utilisez **Terminer les sessions**).
* *Un commit bloqué ou échoué :* *Monitor → Tasks* montre le job. DENIS retire ses propres modifications candidates quand un commit échoue.

## Ce que DENIS peut faire sur PAN-OS

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (groupe dynamique, choix par défaut quand il est défini) | Le tag de DENIS `denis-blocked-<id>` pour l’adresse de l’appareil, par l’API User-ID. Sans commit. Met fin aux sessions ouvertes de l’appareil. | Il ne crée ni ne modifie jamais le groupe dynamique ni la règle de refus, n’enregistre ni ne retire jamais un autre tag, et ne reprend jamais un tag qui était là auparavant. |
| **Quarantaine** (groupe dynamique de quarantaine, choix par défaut quand il est défini) | Le tag de DENIS `denis-quarantine-<id>` pour l’adresse de l’appareil. Sans commit. | Il ne crée jamais de règle d’autorisation. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles pour ce groupe. |
| **Bloquer l’appareil** (groupe d’adresses) | Un objet d’adresse pour l’appareil, ajouté au groupe d’adresses statique que vous avez créé pour les blocages, puis un commit. Met fin aux sessions ouvertes de l’appareil. | Il ne crée ni ne modifie jamais la règle de refus qui utilise le groupe. |
| **Quarantaine** (groupe de quarantaine) | La même chose, dans un second groupe d’adresses statique que vous avez créé pour la quarantaine. | Il ne crée jamais de règle d’autorisation et ne modifie jamais vos règles. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles de sécurité pour ce groupe (DHCP, DNS, NTP, un serveur de remédiation). DENIS ne les vérifie pas. |
| **Bloquer un flux** (règle de refus) | Une règle de sécurité de refus `denis-<tag>-<id>` pour exactement un hôte source, un hôte destination, un protocole et un port, placée en haut de la base de règles de sécurité et vérifiée à cet endroit, plus des objets d’adresse à hôte unique (et un objet de service quand un protocole ou un port est donné) nommés d’après elle, puis un commit. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur ce pare-feu*, et uniquement avec le commit limité à un administrateur. Refus uniquement : aucun chemin du code ne construit de règle d’autorisation. Jamais un réseau, un nom ou une adresse autre que les deux hôtes. |
| **Terminer les sessions** (effacement de sessions) | `clear session all filter source <ip>` et `... filter destination <ip>` : au plus deux appels, jamais un appel sans filtre. | Cela ne peut pas être annulé. L’appareil peut aussitôt ouvrir de nouvelles sessions. Cela ne modifie aucune configuration et ne demande aucun commit. **Terminé** quand PAN-OS a accepté les deux appels (ce n’est pas une vérification indépendante que toutes les sessions ont pris fin). Quand il n’en a accepté qu’un, l’action est *non confirmée* et dit que certaines sessions peuvent être encore ouvertes (4.10.1). **Échec** quand il a refusé les deux : rien n’a été fermé, et DENIS ne lit pas un refus comme « aucune session ouverte ». **Non confirmé** quand aucune réponse exploitable n’est revenue. |
| Désactiver le port | Pas disponible : un pare-feu n’a pas de port d’accès que DENIS puisse couper. | |

Chaque objet que DENIS crée porte `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` dans sa description. Le texte que vous avez tapé comme motif n’est jamais envoyé au pare-feu. DENIS ne supprime que les objets qui portent sa propre étiquette de propriétaire. Un objet au nom de style DENIS qui ne porte pas l’étiquette n’est jamais touché, et l’action est refusée.

## Bloquer un domaine (4.5, Expérimental)

Étiquettes de preuve pour cette section : **documenté** (dans les pages publiées du fournisseur), **meilleure estimation** (d’après le produit ou le code d’autrui, non vérifié dans une page publiée), **vérifié** (essayé sur du matériel réel, avec la date). **Rien dans cette section n’est vérifié** ; elle a été construite et essayée contre l’appareil simulé de DENIS uniquement, l’action est donc Expérimentale et exige les deux interrupteurs de laboratoire.

**Ce que DENIS écrit** (méthode `url_category`) : une **catégorie d’URL personnalisée** `denis-<tag>-<id>` de type URL List avec l’entrée `name/` (et avec *et en dessous* aussi `*.name/`), ou pour une adresse en HTTP simple avec un chemin `name/path` et `name/path/*` (meilleure estimation, d’après les règles de motifs des catégories d’URL de PAN-OS, non vérifié sur un pare-feu : une entrée sans le `/` final correspond aussi à des noms plus longs tels que `name.au`, et `*.name` est la façon dont PAN-OS écrit les noms en dessous ; une adresse web avec une requête, ou avec `*` ou `^` dans son chemin, est refusée parce que PAN-OS lit ces caractères comme des motifs), sa description portant `DENIS managed; owner <tag>; ...`, et une **règle de sécurité de refus** `denis-<tag>-<id>` (zone any vers zone any, source et destination quelconques, cette catégorie, action deny, journalisation à la fin de la session) placée **en haut** de la base de règles et vérifiée à cet endroit, puis un commit. La levée supprime la règle et la catégorie et fait un commit. Il faut *Autoriser DENIS à créer des règles de refus* et le **commit limité à un administrateur**, exactement comme pour le blocage de flux, et les mêmes règles de commit et de retour en arrière s’appliquent (DENIS annule ses propres modifications candidates quand une étape échoue).

**Ce que cela fait :** tous les appareils derrière ce pare-feu sont empêchés d’atteindre le nom. Une adresse en HTTP simple avec un chemin (`http://example.com/a/b`) devient les entrées `example.com/a/b` et `example.com/a/b/*` (meilleure estimation) ; un chemin en HTTPS n’est jamais bloqué.

**Ce que cela ne fait pas :** PAN-OS voit le nom dans l’en-tête HTTP Host ou dans le nom de serveur TLS ; un nom de serveur chiffré (ECH) ou une connexion par adresse ne correspond pas. Les pré-règles de Panorama sont évaluées d’abord. **Inconnu :** si une catégorie d’URL personnalisée dans une règle de sécurité nécessite une licence URL Filtering sur le pare-feu (meilleure estimation : non, à confirmer sur un appareil). Demande un commit, donc des minutes sur un petit pare-feu.

**Ce que nous avons essayé :** le faux pare-feu dans les tests de DENIS (création, relecture depuis la configuration en cours, levée, retrait des orphelins, refus d’une catégorie ou règle étrangère sous ce nom). Rien sur un vrai PAN-OS.

## Le modèle de commit, et pourquoi il compte ici

Une modification faite par l’API XML arrive dans la configuration *candidate* et ne fait rien tant qu’un commit ne la publie pas. Un commit simple publie **tout ce qui est en attente, y compris les modifications inachevées d’autres administrateurs.** DENIS traite donc le commit comme la partie la plus importante de chaque action :

* **Limitez la portée du commit.** Sous *Limiter les commits à cet administrateur uniquement*, saisissez le compte PAN-OS auquel appartient la clé d’API de DENIS. Chaque commit que DENIS fait est alors un commit partiel des seules modifications de ce compte. Un blocage de flux (il écrit une règle) **refuse de s’exécuter sans cela**.
* **Sans la portée**, le blocage d’un appareil et la quarantaine fonctionnent quand même, le plan dit qu’un commit complet publie tout ce qui est en attente, et DENIS **refuse** quand il voit qu’un autre administrateur a des modifications en attente (`show config list changes`, **[verify]**). Les modifications du compte propre de DENIS qu’un commit antérieur n’a pas publiées apparaissent de la même façon et retiennent les nouveaux blocages. Elles ne retiennent pas la levée de l’action qui les a laissées (4.10.1) : DENIS enregistre le compte sous lequel ses modifications étaient listées, et continue quand seul ce compte est listé et que les modifications listées concernent les objets de cette action (pour autant que le pare-feu les nomme ; meilleure estimation, pas vérifié sur un pare-feu). Quand le pare-feu ne les nomme pas, la levée ne continue qu’après un commit dont la réponse a été perdue. Nommer le compte dans les réglages évite la question.
* **DENIS attend le job de commit** (jusqu’à trois minutes, en interrogeant toutes les deux secondes, et jamais au-delà de dix minutes depuis le début de l’exécution de l’action, quels que soient les temps de réponse du pare-feu) et enregistre dans les étapes de l’action sa durée. Un commit prend de quelques secondes à plusieurs minutes sur un vrai pare-feu.
* **Un commit n’est jamais supposé.** L’action n’est *appliquée* que quand DENIS a relu la configuration **en cours** et y a trouvé la modification. Un commit encore en cours à la fin de l’attente, ou dont la réponse a été perdue, laisse l’action *non confirmée* (la ligne reste active, et une vérification ou une levée ultérieure la règle).
* **Un commit que le pare-feu refuse, ou dont le job se termine autrement que par OK, ne publie rien.** DENIS retire alors ses propres objets candidats, pour que rien de lui ne reste à publier par le commit de quelqu’un d’autre. L’action se termine en *échec* ; si même le retrait est refusé, elle se termine en *partielle* et reste levable.
* **Une modification à la fois sur un pare-feu (4.1.2).** Un blocage, une levée ou un retrait d’orphelin tient le pare-feu pendant toute son exécution, commit inclus ; un autre attend jusqu’à deux minutes puis est refusé sans rien changer. Un commit ne publie donc jamais les modifications à moitié faites d’une autre action DENIS. La fin des sessions et la lecture ne le tiennent pas.
* **Une demi-action n’est jamais laissée dans la candidate (4.1.2).** DENIS tient une liste de ses propres modifications candidates pendant qu’une action ou une levée s’exécute. Quand une étape est refusée (une écriture, la suppression d’un de ses objets, le commit) ou qu’une réponse est perdue avant qu’un commit ait été envoyé, il annule exactement ces modifications, les plus récentes d’abord : il supprime ce qu’il a créé et remet ce qu’il a supprimé (une règle supprimée ou déplacée retourne à sa place entre les mêmes voisines, 4.10.1 ; quand les deux voisines ont disparu, l’action le dit). Il ne touche jamais à rien qu’il n’a pas modifié lui-même dans cette exécution. Un commit dont l’issue est inconnue conserve les modifications, parce que ce job de commit peut encore les publier ; l’action est alors *non confirmée* et la relecture de la configuration en cours décide.
* **La levée** ne fait un commit que quand la configuration en cours contient encore quelque chose de DENIS (ou quand un commit antérieur de l’action s’est terminé sans réponse exploitable, parce que ce job peut encore aboutir). Une modification candidate qui n’a jamais atteint la configuration en cours est simplement supprimée. Un objet qui a disparu de la candidate mais se trouve encore dans la configuration en cours est listé comme reste lui aussi, et son retrait fait un commit (4.10.1).

## Configuration

1. **Groupe de blocage.** Dans PAN-OS, créez un **groupe d’adresses statique** pour les blocages de DENIS (*Objects → Address Groups*) et une **règle de refus** qui l’utilise comme source (ou destination), en haut de la Security Policy. Un groupe statique a besoin d’au moins un membre, mettez donc une adresse de remplacement dans le groupe (par exemple un objet d’adresse pour `192.0.2.255/32`, une adresse de documentation jamais routée). DENIS refuse d’utiliser un groupe sans membre statique ou un groupe dynamique, et le dit. DENIS ne crée ni ne modifie jamais cette règle.
2. **Groupe de quarantaine (facultatif).** Créez un second groupe d’adresses statique, là aussi avec un membre de remplacement, et **vos propres règles de sécurité** pour lui : autorisez ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et refusez le reste. DENIS ne les crée jamais. Saisissez le nom du groupe dans *Nom du groupe d’adresses de quarantaine*. Laissez vide pour désactiver la quarantaine.
3. **Compte d’API.** Créez un administrateur pour DENIS (un rôle prédéfini ou personnalisé) et générez sa **clé d’API**. Le rôle a besoin de l’API XML pour *Configuration* (lire et écrire les objets et, pour les blocages de flux, la base de règles de sécurité), *Commit* (et *Commit for other admins* n’est **pas** nécessaire), et *Operational Requests* (état des jobs, effacement de sessions, `show config list changes`). Limitez l’accès de gestion du compte à la machine DENIS.
4. **vsys.** Nommez le vsys qui contient les groupes (PAN-OS a toujours au moins `vsys1`).
5. *Réseau → Équipements* → **Palo Alto Networks PAN-OS** → **Ajouter** : URL de base, vsys, nom du groupe de blocage, clé d’API, *Ne jamais bloquer ces adresses IP* (DENIS lui-même, la passerelle, le pare-feu), *Limiter les commits à cet administrateur uniquement* (le compte de la clé d’API) et, en option, le groupe de quarantaine.
6. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des règles de sécurité sur ce pare-feu. C’est désactivé par défaut, et DENIS ne créera aucune règle tant que c’est désactivé ; une règle créée auparavant est quand même retirée à la levée de son action. L’activer demande de nouveau votre mot de passe et est écrit dans le journal d’audit. Une mauvaise règle de refus peut couper du trafic.

## La forme d’un blocage de flux

La règle est `from any to any`, source `denis-<tag>-<id>-src` (un unique objet d’adresse `/32`), destination `denis-<tag>-<id>-dst`, application `any`, service `any` ou l’objet de service `denis-<tag>-<id>-svc` (TCP ou UDP avec le port ou la plage donnés, ou toute la plage des ports quand seul un protocole est donné), action **deny**, journalisation à la fin de la session. Les deux adresses d’hôtes suffisent à elles seules à rendre la règle exacte, DENIS ne recherche donc pas les zones ni les interfaces. Dans les deux sens, une seconde règle `denis-<tag>-<id>-r` intervertit les deux. ICMP n’est pas construit (PAN-OS le reconnaît par une application) ; DENIS refuse un flux en ICMP et dit pourquoi.

Après avoir créé la règle, DENIS la place en haut de la base de règles et relit la base : seules les règles propres de DENIS (même étiquette de propriétaire) peuvent la précéder. Si elle n’est pas arrivée en haut, DENIS la retire et l’action se termine en *échec*. Après le commit, il vérifie la même chose dans la configuration en cours, et que les objets d’adresse et de service de la règle contiennent toujours les deux adresses et le port (4.10.1).

## Ce qui est vérifié

**Sur un vrai PA-220 (PAN-OS 10.1.14-h9), le 2026-10-20 :** *Tester la connexion* (la correspondance du groupe dynamique, la règle de refus en premier,
l’API User-ID autorisée) ; *Bloquer l’appareil* par le groupe dynamique en vigueur en moins de 10 secondes, sans commit, levé
en 8 secondes ; *Bloquer une connexion* par la règle de refus statique avec un commit, levé de manière anticipée après environ 2 minutes et demie (le
commit). **Non testé sur le pare-feu :** le blocage par le groupe d’adresses statique, la quarantaine par le groupe statique,
le réenregistrement d’un tag perdu sur le matériel, la HA, IPv6. Dans les propres tests de DENIS, contre un pare-feu simulé : la création, la recherche par nom, le déplacement et la suppression de la règle, des objets d’adresse et du service ; le déplacement en quarantaine et la restauration ; la fin des sessions ; le commit partiel et complet et ce que chacun publie ; un commit lent, un commit qui échoue, un commit que le pare-feu refuse, un commit encore en cours ou dont la réponse est perdue (l’action est *non confirmée* et peut toujours être levée) ; une étape refusée après des étapes antérieures (compensée, rien de laissé derrière, ou *partielle* et toujours levable) ; les refus liés à l’activation volontaire, à la portée du commit et aux interrupteurs de laboratoire ; les orphelins trouvés par l’étiquette de propriétaire et retirés uniquement quand ils la portent.

**Les blocages par un groupe dynamique (4.2).** Observé sur un PA-220 avec PAN-OS 10.1.14-h9, avec un tag de test auquel aucun groupe
ne correspondait (le pare-feu simulé répond sous ces formes) : un enregistrement répond une réussite ; un second enregistrement du même tag
répond `status="error"` avec le message d’entrée `... already exists, ignore` (DENIS le lit comme « le tag était déjà
là », jamais comme le sien) ; un désenregistrement répond une réussite que le tag ait été là ou non (DENIS relit donc avant et
après) ; la liste des adresses enregistrées a l’adresse, `from_agent`, `persistent` et les tags, et aucun temps restant ;
l’en-tête `X-PAN-KEY` fonctionne pour `type=user-id` ; un délai par membre fonctionne et un second enregistrement le remplace (DENIS n’en définit un
qu’avec le réglage à activer de la 4.3, voir « Le délai propre au pare-feu ») ; le tag était toujours là après un commit et après un
redémarrage complet. Dans les propres tests de DENIS, contre
le pare-feu simulé : l’enregistrement et la levée d’exactement le tag de DENIS, un tag déjà là refusé et jamais retiré, un tag
qui apparaît entre le plan et l’écriture non repris, un autre tag DENIS et des adresses étrangères en avertissements, les réponses
perdues à l’enregistrement et au désenregistrement, la vérification de la configuration (groupe manquant, groupe statique, correspondance avec plus que le tag, règle de refus absente ou
désactivée, règle d’autorisation au-dessus), la limite du pare-feu et la part de DENIS, un pare-feu qui ne pagine pas la liste,
le test de connexion avec son tag de sonde (un tag laissé par un test antérieur est d’abord retiré, et les groupes statiques sont vérifiés comme un blocage les vérifie, 4.10.1), les orphelins d’actions terminées.

Toujours **[verify]** pour le groupe dynamique : le temps de bout en bout entre le clic et le trafic bloqué, si les sessions ouvertes
sont coupées sans `clear session`, la pagination de `show object registered-ip` (`limit`, `start-point` ; DENIS se replie sur une
lecture sans pagination), la forme XML de `show object registered-ip all option count` (DENIS se replie sur le comptage de la liste), le
rôle à privilèges minimaux (*User-ID Agent* seul pour les écritures de tags), si la correspondance du groupe a besoin de l’objet tag, les adresses
IPv6, un redémarrage du plan de données, un basculement HA, les autres modèles et versions.

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* `type=config&action=move&where=top` place une règle de sécurité en premier, et `type=config&action=get` sur la base de règles liste les règles dans l’ordre d’évaluation. DENIS vérifie la position après le déplacement et retire la règle si elle n’est pas arrivée en haut.
* Une règle de sécurité avec `any` comme zone source et destination est acceptée et correspond au flux quelles que soient les zones des deux hôtes.
* `get` et `show` sur un objet qui n’existe pas répondent une réussite avec un résultat vide, ou une erreur qui dit que l’objet n’existe pas. DENIS lit les deux comme « pas là » et toute autre erreur comme « impossible à dire » (jamais comme « absent »).
* Un groupe d’adresses statique a besoin d’au moins un membre, et un `set` sur le nœud `static` du groupe fusionne un membre sans remplacer les autres. DENIS ne retire pas sa propre entrée si elle est le seul membre et vous dit d’ajouter un membre de remplacement.
* `show config list changes` liste les modifications en attente avec l’administrateur qui a fait chacune. Si sa réponse ne peut pas être lue, DENIS ne peut pas dire de qui un commit publierait les modifications : il refuse l’action avant d’écrire quoi que ce soit.
* Un job de commit se termine avec le résultat `OK` ; tout autre résultat signifie que rien n’a été publié.
* Un commit partiel d’un administrateur ne publie que les modifications de cet administrateur, y compris quand ce sont des objets auxquels la règle fait référence.
* `clear session all filter source <ip>` et `... filter destination <ip>` terminent les sessions de cette adresse. PAN-OS peut répondre par une erreur quand aucune session ne correspond. DENIS signale alors l’action comme échouée (rien n’a changé) plutôt que terminée.
* Le fait que les sessions déjà ouvertes soient coupées par une nouvelle règle de refus dépend du réglage de réévaluation des sessions du pare-feu (« rematch all sessions on config policy change »). DENIS ne le modifie pas.
* Les règles de sécurité correspondent aux adresses avant le NAT et aux zones après le NAT. Une destination derrière un NAT de destination est reconnue par son adresse publique (d’origine).
* **Panorama.** Les pré-règles que Panorama pousse vers ce pare-feu sont évaluées avant la base de règles propre du pare-feu, elles peuvent donc encore autoriser un flux que la règle de DENIS refuse. DENIS parle au pare-feu, pas à Panorama, et ne peut pas les voir. Le plan le dit pour chaque blocage de flux. Placer la règle de DENIS dans un groupe d’appareils Panorama n’est pas construit.
* Les champs `description` de la règle, de l’adresse et du service acceptent la marque (bien en dessous de leur limite de 1023 caractères).

## Limites

* IPv4 uniquement.
* Le trafic entre deux appareils du même sous-réseau ne passe pas par le pare-feu, et aucune règle sur celui-ci ne l’arrête.
* La règle est placée en haut de la base de règles de sécurité locale uniquement. Aucun autre point d’ancrage n’est proposé, et les bases de règles partagées ou Panorama ne sont pas écrites.
* Une règle de refus pour un flux dans les deux sens représente deux règles (`denis-<tag>-<id>` et `denis-<tag>-<id>-r`).
* Pour le groupe statique, le blocage de flux et ses objets, la marque dans la description est ce qui identifie les objets de DENIS. Une
  adresse enregistrée n’a pas de description : là, ce sont les noms de tags propres à DENIS et l’enregistrement de l’action qui identifient les
  enregistrements de DENIS.

## Identifiants

La clé d’API n’est stockée que dans le magasin de secrets chiffré (`nac.panos.api_key`) et envoyée comme en-tête `X-PAN-KEY`. Elle n’est jamais écrite dans le registre, le journal d’audit ou une notification. DENIS n’utilise que l’API XML, pas l’API REST : seule l’API XML a un commit et les commandes opérationnelles dont DENIS a besoin.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner et rien ne change pour elles : le même groupe de blocage, les mêmes objets d’adresse (`denis-block-<ip>`), les mêmes lignes de registre, le même commit unique par blocage. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Les enregistrements des nouvelles actions sont levés par la liste des actions.

## Modifications de configuration (4.6.0, Expérimental)

Désactivé tant que vous ne cochez pas *Me prévenir quand un commit a lieu ou que des modifications en attendent un (Expérimental)* pour ce pare-feu. Toutes les 15
minutes, DENIS lit deux commandes opérationnelles `show` avec la clé d’API du connecteur (GET uniquement, rien n’est écrit) :
`show system last-commit-info` et `show config list change-summary`. Il dit **qu’un commit a eu lieu** (entre deux
lectures) et **si des modifications attendent un commit** (« non validé depuis … », avec un avis après le nombre d’heures que vous avez choisi).
Il ne dit jamais ce qui a changé ni qui a fait le commit : il ne garde qu’une courte empreinte de la première réponse et « vide ou non »
de la seconde. Mesuré sur un PA-220 avec PAN-OS 10.1.14-h9 (vérifié) ; détails, limites et ce qui reste ouvert :
[Modifications de configuration](../config-changes.md#palo-alto--les-commits-et-les-modifications-qui-en-attendent-un).

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Limiter les commits à cet administrateur uniquement (facultatif)** : le compte administrateur PAN-OS auquel appartient la clé d’API de DENIS. Quand il est défini, chaque commit que DENIS fait est un commit partiel des seules modifications de cet administrateur, les modifications en attente d’autres administrateurs ne sont donc pas publiées. Sans lui, DENIS fait un commit complet, qui publie tout ce qui est en attente. Un blocage de flux (règle de refus) en a besoin.
- **Nom du groupe d’adresses de quarantaine (facultatif)** : le groupe d’adresses statique que vous avez créé pour la quarantaine. DENIS y déplace un appareil et l’en retire, et rien d’autre : ce que le groupe peut atteindre est décidé par vos propres règles de sécurité. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver la quarantaine sur ce pare-feu.
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer une règle de sécurité de refus par blocage de flux sur ce pare-feu, en haut de la base de règles de sécurité, nommée denis-... et marquée DENIS managed, et la supprimer quand l’action se termine. Il ne crée jamais de règle d’autorisation et n’utilise jamais d’autre adresse que les deux hôtes du flux. Il faut que le commit soit limité à un administrateur. Une mauvaise règle de refus peut couper du trafic : ne l’activez que si vous l’acceptez.
- **Nom du groupe d’adresses dynamique de blocage (sans commit, recommandé)** : le groupe d’adresses dynamique que vous avez créé pour les blocages, avec exactement une correspondance : l’étiquette de blocage de DENIS ci-dessous. DENIS enregistre ce tag pour un appareil bloqué par l’API User-ID, le groupe prend donc l’appareil en quelques secondes sans commit ; votre règle de refus qui utilise le groupe, en haut des règles de sécurité, fait le blocage. DENIS ne crée ni ne modifie jamais le groupe ou la règle, et vérifie les deux avant chaque blocage.
- **Étiquette de blocage (propre à DENIS)** : laissez vide : DENIS remplit denis-blocked- et l’étiquette à six caractères de cette installation quand vous enregistrez. Saisissez le nom enregistré, entre apostrophes droites, comme correspondance du groupe dynamique dans PAN-OS. Un nom de votre choix doit commencer par denis- (lettres minuscules, chiffres et traits d’union). DENIS n’enregistre ni ne retire jamais un autre tag.
- **Nom du groupe d’adresses de blocage (statique, avec commit)** : facultatif quand le groupe dynamique est défini. Le groupe d’adresses statique auquel DENIS ajoute un appareil, suivi d’un commit, qui peut prendre des minutes. C’est le repli que vous choisissez explicitement.
- **Nom du groupe d’adresses dynamique de quarantaine (facultatif, sans commit)** : le groupe d’adresses dynamique que vous avez créé pour la quarantaine, avec exactement une correspondance : l’étiquette de quarantaine de DENIS ci-dessous. DENIS enregistre le tag pour un appareil en quarantaine et le retire quand l’action se termine, sans commit. Ce que le groupe peut atteindre est décidé par vos propres règles de sécurité. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver ceci.
- **Étiquette de quarantaine (propre à DENIS)** : laissez vide : DENIS remplit denis-quarantine- et l’étiquette à six caractères de cette installation quand vous enregistrez. Saisissez le nom enregistré, entre apostrophes droites, comme correspondance du groupe dynamique de quarantaine dans PAN-OS.
- **Enregistrer à nouveau une étiquette que le pare-feu a perdue** : activé par défaut. DENIS lit les adresses enregistrées du pare-feu chaque minute et juste après avoir constaté un redémarrage. Quand le tag d’un blocage ou d’une quarantaine actifs manque, l’action est aussitôt montrée comme non confirmée, et avec ceci activé DENIS réenregistre le tag après un redémarrage du pare-feu, au plus trois fois par action et par heure, seulement tant que chaque contrôle de sécurité autorise encore l’appareil, et l’écrit dans le journal d’audit. Désactivé : DENIS montre seulement l’action comme non confirmée et vous notifie, comme toujours quand le tag a disparu sans redémarrage.
- **Au plus ce nombre d’adresses enregistrées** : DENIS refuse un nouveau blocage ou une nouvelle quarantaine par un groupe dynamique quand il détient déjà ce nombre d’adresses enregistrées sur ce pare-feu (200 par défaut, de 1 à 1000). La limite propre du pare-feu est partagée avec toutes les autres sources (un PA-220 en contient 1000) ; DENIS refuse aussi quand le pare-feu en est à 95 pour cent.
- **Laisser le pare-feu retirer lui-même un tag limité dans le temps (expérimental)** (4.3) : désactivé par défaut. Une fois activé, un blocage ou une quarantaine par un groupe dynamique qui a une fin enregistre le tag de DENIS avec le délai propre au pare-feu, la fin plus 15 minutes, le pare-feu retire donc le tag de lui-même si DENIS ne fonctionne pas à la fin. DENIS lève toujours l’action à sa fin. Prolonger renouvelle d’abord le délai et est refusé (la fin reste) quand ce n’est pas possible. Une action permanente, ou de plus de 30 jours, n’a pas de délai. Expérimental : le délai lui-même a été vu fonctionner sur un PA-220 avec PAN-OS 10.1.14-h9, son utilisation par DENIS n’a pas encore été exécutée sur un pare-feu (voir « Le délai propre au pare-feu »).

- **Me prévenir quand un commit a lieu ou que des modifications en attendent un (Expérimental)** (4.6.0) : désactivé par défaut. Lecture seule : toutes les 15 minutes, DENIS envoie deux commandes `show` avec la même clé d’API, une pour le dernier commit et une pour les modifications qui attendent un commit, et dit quand un commit a eu lieu et si des modifications en attendent un. Il ne lit ni ne stocke jamais la configuration, et jamais qui a fait le commit. Voir [Modifications de configuration](../config-changes.md#palo-alto--les-commits-et-les-modifications-qui-en-attendent-un).

## 4.5.0 : vérifications, groupe dynamique et commits

* **Le vsys est enregistré** pour chaque méthode (auparavant : seulement pour les groupes dynamiques) ; les levées et
  les relectures vont dans le vsys dans lequel l’action a été faite. Une action faite avant la 4.5.0 utilise le
  réglage d’aujourd’hui. Depuis la 4.10.1, la recherche d’objets restants d’actions terminées regarde dans le vsys et les
  groupes des réglages actuels et dans ceux que nomment les enregistrements de DENIS pour ce connecteur (testé contre un
  pare-feu simulé) ; pour un vsys qu’aucun enregistrement ne nomme, cherchez vous-même les objets nommés `denis-...`.
* **Plusieurs vsys : non vérifié sur du matériel.** La commande qui met fin aux sessions ouvertes d’une adresse bloquée ne nomme aucun vsys. Sur
  un pare-feu avec plusieurs vsys qui utilisent les mêmes adresses privées, elle peut aussi mettre fin à des sessions de cette adresse dans un
  autre vsys (meilleure hypothèse : pas essayé sur un tel pare-feu). Elles peuvent y être rouvertes ; le blocage lui-même reste dans son vsys.
* **Un tag qui revient.** Quand la tâche de réconciliation retrouve le tag de DENIS juste avant de le réenregistrer
  (un redémarrage qui remplit de nouveau la table, un pair HA qui se synchronise), il est pris comme l’enregistrement propre de DENIS : non enregistré deux fois,
  confirmé par le passage suivant et retiré par la levée. Il n’est marqué comme celui de quelqu’un d’autre (`lost_to_other`) que quand
  une autre action active de cette installation en rend compte. Un listage d’une page pleine ou plus est vérifié adresse par
  adresse avant qu’une adresse compte comme manquante. Une action marquée par une version antérieure dont les propres étapes montrent
  l’enregistrement de DENIS est tout de même levée.
* **Le délai propre au pare-feu** n’est jamais remplacé par un tag permanent : un enregistrement limité dans le temps dont l’enregistrement n’a pas de fin n’est
  pas refait, et une ligne au-delà de sa fin est laissée à l’expiration.
* **Méthodes à règles** (flux, catégorie d’URL) : une règle encore dans la configuration en cours mais qui n’est plus la première, désactivée ou
  modifiée, garde l’action active avec un avis ; une règle seulement dans la candidate est « pas encore validée » ; seule une règle qui
  a disparu des deux clôt l’action. Seules les règles de refus propres à cette installation comptent au-dessus de la règle de DENIS.
* **Le commit de quelqu’un d’autre.** Quand le commit de DENIS est refusé après qu’un autre commit (d’un administrateur, un envoi Panorama)
  a déjà publié la modification à moitié faite de DENIS, l’action reste ouverte (non confirmée) et sa levée valide le retrait,
  au lieu de se clore comme « rien n’a été modifié » (meilleure estimation sur la temporisation ; la vérification lit la configuration en cours).
* Quand le pare-feu ne peut pas être joint pour demander qui a des modifications en attente, le refus nomme désormais l’erreur de transport.

## 4.10.1 : ce qui compte comme disparu

* **Groupe d’adresses (statique) :** l’objet de DENIS dans le groupe actif avec une autre adresse est un écart ; un
  objet qui n’est que dans la configuration candidate est « pas encore validé par commit » ; seul un objet absent des
  deux ferme l’action.
* **Groupe dynamique :** une étiquette encore enregistrée alors que le groupe ne liste pas l’adresse, ou que la règle
  de refus ne bloque plus, est un écart. Seule une étiquette qui n’est plus enregistrée compte comme perdue.
* **Blocages de flux et d’adresse web :** une règle parmi plusieurs qui manque dans la configuration active est un
  écart.

<!-- source-sha256: 5daa62028f08185d838a96db7994d97796ca0d6a7f3d2672887c0c3f9b1d418a -->
