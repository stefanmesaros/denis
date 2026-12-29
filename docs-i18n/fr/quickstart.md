# Démarrage rapide

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/quickstart.md) fait foi.*

De rien à un DENIS qui fonctionne et qui est utile, en une heure environ. Chaque étape dit *pourquoi*, pour que vous puissiez sauter ce dont vous n’avez pas besoin.

## 1. Ce qu’il vous faut

* **macOS ou Linux** (Ubuntu 22.04+ recommandé pour un serveur). Il n’y a pas encore de version pour Windows : un `denis.exe`
  peut être compilé à partir des sources avec le SDK Npcap et a été exécuté sur une vraie machine Windows 11, mais il n’y a ni
  programme d’installation ni enveloppe de service.
* **L’autorisation de capturer des paquets :**
  * Linux : exécutez en root, ou accordez-la une fois : `sudo setcap cap_net_raw,cap_net_admin=eip ./denis`
  * macOS : accès en lecture à `/dev/bpf*` (le *ChmodBPF* de Wireshark s’en charge) ou exécution avec `sudo`.
* **Où le placer.** Sur un réseau commuté normal, une machine voit le trafic de diffusion et le sien. Cela suffit
  pour découvrir les appareils. Pour voir aussi qui parle à qui, faites tourner DENIS sur le routeur/pare-feu ou sur un **port
  miroir (SPAN)** ([Concepts › Visibilité](concepts.md#visibilité--ce-quon-voit-depuis-où)).
* Sous Linux, le programme précompilé n’a besoin que de la bibliothèque d’exécution libpcap (`libpcap0.8` ; `libpcap0.8t64` sur Ubuntu 24.04),
  que la plupart des systèmes possèdent. Notez qu’un programme mis à jour depuis la console ne conserve son autorisation de capture que si le
  programme de mise à jour peut remplacer le fichier sur place ; relancez `setcap` après un remplacement manuel.
* Pour compiler à partir des sources : Rust (stable) et les en-têtes libpcap (`sudo apt install build-essential libpcap-dev`).

## 2. Le récupérer et le démarrer

**Sur un serveur Linux qui doit faire tourner DENIS en permanence**, utilisez le programme d’installation : il n’a besoin d’aucun compilateur et fait tout
(vérification de la signature, service, port libre, premier mot de passe) : voir [Déploiement](deployment.md#installer-sur-un-serveur-linux-un-service-permanent).

**Pour l’essayer sur une machine Mac ou Linux**, téléchargez le programme correspondant à votre plateforme depuis la page
[Releases](https://github.com/stefanmesaros/denis/releases) (`denis-aarch64-apple-darwin` pour un Mac Apple silicon,
`denis-x86_64-apple-darwin` pour Intel, `denis-x86_64-unknown-linux-gnu` ou `denis-aarch64-unknown-linux-gnu` pour Linux),
vérifiez-le avec le fichier `SHA256SUMS` de cette page (`shasum -a 256 denis-…`), puis démarrez-le :

```bash
chmod +x denis-aarch64-apple-darwin          # your file name
xattr -d com.apple.quarantine denis-aarch64-apple-darwin 2>/dev/null   # macOS: allow a file downloaded in a browser
./denis-aarch64-apple-darwin run
```

(ou compilez-le vous-même : `cargo build --release`, puis `./target/release/denis run` ; un seul fichier, console et documentation
comprises.) Un seul programme peut utiliser un port : si le **8080 est occupé**, DENIS dit `Address already in use` et s’arrête ; démarrez-le
avec un autre, `./denis run --listen 127.0.0.1:9000`, et ouvrez ce port à la place du 8080 ci-dessous.

Le premier démarrage crée un administrateur avec un **mot de passe à usage unique** et dit où il se trouve. Le mot de passe est écrit
dans le fichier `first-admin-password` du dossier de données (le dossier de la base de données : le dossier courant ci-dessus), lisible
par votre seul compte ; DENIS lui-même ne l’écrit jamais à l’écran ni dans le journal (les programmes d’installation `install.sh` et
`install.ps1` lisent le fichier et l’affichent une seule fois sur le terminal de la personne qui installe) :

```
  FIRST START: created the administrator account   admin
  Its one-time password is in ./first-admin-password (DENIS never writes it to its output or its log).
```

```bash
cat first-admin-password
```

Ouvrez **https://localhost:8080** (DENIS utilise HTTPS par défaut ; votre navigateur vous avertira une fois à propos du certificat créé par DENIS : voir [Déploiement](deployment.md#accéder-à-linterface-en-sécurité-https-est-activé-par-défaut) pour lui faire confiance ou utiliser le vôtre). Connectez-vous en tant que `admin` et choisissez votre propre mot de passe (au moins 12 caractères) ; DENIS le demande avant toute autre chose et
supprime alors le fichier. Vous l’avez perdu plus tard ? `denis user reset admin` sur la même machine affiche un nouveau mot de passe à usage unique.

Sur une nouvelle installation, le premier écran est l’**Assistant de configuration**. C’est un seul parcours court, décrit dans la section suivante. Le
**Tableau de bord** et la page **Appareils** se remplissent en quelques secondes dans tous les cas.

![L’onglet Appareils](../../docs/img/devices.png)

## 2a. L’assistant de configuration : un premier regard sur votre réseau

Depuis la 4.6.0, le démarrage rapide (la page *Démarrage* de la 4.4) et l’assistant de configuration (la liste de contrôle qui s’ouvrait auparavant dans une fenêtre) forment
**une seule page, l’assistant de configuration**, avec une seule liste de contrôle. C’est la première entrée de menu pour un administrateur jusqu’à ce que quelqu’un le marque
comme terminé, sur une nouvelle installation comme sur une installation mise à jour (où il remplace la fenêtre qui s’ouvrait toute seule). Un
administrateur qui se connecte et n’a pas terminé y est conduit, sauf si l’adresse désigne une autre page ou si *Me le rappeler
plus tard* a été pressé dans ce navigateur. Vous pouvez toujours le rouvrir sous *Réglages → Système → Assistant de configuration → Ouvrir l'assistant de configuration*.
Les anciens liens (`#start`, `#setup`, `#setup-guide`, `#quickstart`) l’ouvrent tous.

Sur une nouvelle installation, il commence par cinq étapes : *Installation*, *Ouvrir la console*, *Connecter votre réseau*, *Premier résultat* et
*Première décision*, chacune avec les minutes qu’elle a prises.

![La première question de l’assistant de configuration : d’où DENIS obtient votre réseau, avec contrôleur, réseau propre, port miroir et données d’exemple à cocher](../../docs/img/start-question.png)

1. **D’où vient mon réseau ?** (nouvelles installations uniquement ; sur une installation mise à jour,
   la question se trouve derrière *Changer la façon dont DENIS obtient votre réseau*.) Cochez tout ce que vous avez :
   un **contrôleur ou un pare-feu** que DENIS peut lire (UniFi, Meraki, Omada, FortiGate, MikroTik, Proxmox, Hyper-V,
   un contrôleur sans fil Cisco 9800), le **réseau de la machine elle-même** (toujours actif), un **port miroir
   (SPAN)**, ou des **données d’exemple** (une entreprise inventée, clairement signalée). Répondez ensuite si DENIS
   peut demander aux appareils de ce réseau qui ils sont (ARP et ping toutes les cinq minutes ; les appareils
   industriels ne sont jamais interrogés par ping). Vos réponses sont conservées si vous fermez la page. Quand vous
   les modifiez plus tard, la page part de ce que DENIS fait maintenant (aussi quand cela a été changé dans les
   Réglages), et le sondage ne change que si vous modifiez la réponse qui le concerne (4.10.1).
2. **Lire votre contrôleur** (si vous l’avez coché). Choisissez le produit, créez une clé ou un compte en lecture seule comme l’indique la page, appuyez sur
   *Tester la connexion*, puis sur *Enregistrer et lire*. DENIS ne lit que la liste des clients et des appareils ; il ne change rien sur le
   contrôleur, et rien ne peut bloquer quoi que ce soit depuis cet endroit. Les produits dont la lecture n’a pas été vérifiée sur du matériel réel
   sont marqués *Expérimental*. La première lecture prend une à deux minutes ; la page affiche ensuite ce qui a été lu.
3. **Qui doit recevoir des nouvelles de DENIS ?** Une adresse e-mail et votre serveur de messagerie. DENIS n’envoie un e-mail de test que lorsque vous appuyez
   sur le bouton, et le mot de passe est stocké chiffré. Vous pouvez à la place utiliser Slack, Teams ou un webhook sous *Alertes sortantes*.
4. **La liste de contrôle.** DENIS juge lui-même chaque étape d’après ce qui est réellement configuré ; il ne considère jamais un clic comme une preuve. Chaque
   étape a une phrase, un bouton et, une fois accomplie, la preuve (par exemple « La capture tourne sur eth0 »). Elle indique
   *Terminé*, *À faire* ou *Ignoré* en toutes lettres. Un administrateur peut ignorer une étape (et annuler cet abandon) ; les étapes ignorées sont conservées pour
   toute l’installation. Les **premières étapes**, dans cet ordre, et seulement celles qui s’appliquent :
   * *Supprimer les données d'exemple* (uniquement tant qu’elles sont chargées).
   * *DENIS surveille votre réseau* : une interface de capture tourne (non affiché sur une console qui ne fait que consulter une copie).
   * *Votre liste d’appareils* : DENIS a vu au moins un appareil réel (les appareils d’exemple ne comptent jamais).
   * *Être prévenu des alertes* : un canal de notification activé (un export syslog ou SIEM seul ne prévient personne).
   * *Lire un commutateur (lecture seule)*, facultatif : un commutateur ajouté et lu une fois, avec une communauté SNMP en lecture seule ou un utilisateur
     SNMPv3. L’étape propose les **compteurs de trafic et d’erreurs** (*Expérimental*, comme dans *Réseau → Équipements*) : ils sont lus,
     jamais écrits, par ce serveur DENIS depuis l’adresse de gestion du commutateur ; un commutateur sur un site distant nécessite donc une route
     ou un VPN vers lui. Affiché uniquement à un administrateur de toute l’installation.
   * *Activer les compteurs de trafic et d’erreurs* : uniquement tant que des commutateurs antérieurs à la 4.6.0 n’ont pas encore de décision sur les compteurs.
   * *Votre première investigation* : la première décision (une alerte acquittée, un appareil marqué comme connu ou doté d’un responsable).

   Aucune étape ne demande un identifiant avec des droits d’écriture : une installation en lecture seule peut terminer tout l’assistant.
   Sous **Quand vous aurez le temps** (fermé jusqu’à ce que les premières étapes soient terminées ou ignorées) : ce que rien ne gère, la sécurité
   de la connexion, vos collègues, les sauvegardes et les rapports, donner un nom à vos trois appareils les plus importants, lire un contrôleur et un
   port miroir (tous deux facultatifs), et votre image de marque (facultatif).
5. **Votre réseau, premier coup d'œil.** Trois chiffres (appareils, appareils inconnus, appareils qu’aucun outil de
   gestion ne connaît), ce que DENIS **ne** voit **pas** (par exemple : sans port miroir, il voit quels appareils
   existent, pas à qui ils parlent), et ce qui est activé et désactivé (si DENIS bloque de lui-même, selon le réglage
   ; c’est désactivé sauf si un administrateur l’a activé ; rien ne nous est envoyé).

![Le premier coup d’œil de l’assistant de configuration : les cinq étapes, la liste de contrôle, trois chiffres, ce que DENIS ne voit pas et ce qui est activé et désactivé](../../docs/img/start-first-look.png)

Sur un téléphone, la même page tient sur une colonne, les cartes les unes sous les autres :

![Le premier coup d’œil de l’assistant de configuration sur un téléphone, large de 375 pixels](../../docs/img/start-phone.png)

Appuyez sur **Marquer l’assistant de configuration comme terminé** quand vous avez fini ; il quitte alors le menu et ne s’ouvre plus tout seul (pour
tout le monde). Un assistant marqué terminé sous une version antérieure compte comme terminé. Les étapes continuent d’indiquer ce que DENIS voit quand vous le
rouvrez. Une personne qui n’est pas administrateur et ouvre la page (par exemple depuis le Tableau de bord d’une installation
sans appareils) voit une version courte en lecture seule : les premières étapes et si chacune est accomplie, sans chiffres ni boutons.

**Après l’assistant : la liste « À vérifier » du Tableau de bord.** En haut du **Tableau de bord** se trouve une courte liste par
groupes, le plus important d’abord : incidents de sécurité ouverts, pannes (une liaison de commutateur surveillée qui est tombée), surveillance (un
commutateur ou un site qui ne peut pas être lu, une interface de capture arrêtée), lacunes de données (les rapports d’un site qui sont
incomplets) et notes. Au plus trois lignes par groupe et sept au total sont affichées ; **Tout afficher** ouvre un groupe. Chaque ligne dit
ce qui s’est passé, où, depuis quand, comment DENIS le sait, et porte le bouton vers la page où vous agissez. Quand la liste est vide,
elle dit ce qui est surveillé et ce qui ne l’est pas (commutateurs lus, combien avec compteurs de trafic, liaisons surveillées, sites qui
rapportent), et non « tout va bien ». Chaque personne ne voit que les sites qu’elle a le droit de lire. Un commutateur que ce serveur ne peut pas lire apparaît comme
*Perte de surveillance* : l’état du commutateur lui-même n’est alors pas connu. Les lignes sur les commutateurs viennent de
l’[état des ports](switches.md#état-des-ports--trafic-erreurs-et-redémarrages-expérimental-460) (Expérimental).

**Le résumé hebdomadaire.** Si vous l’activez (dans Démarrage, ou sous *Alertes sortantes*), DENIS envoie un e-mail
par semaine avec des comptages : appareils nouveaux et inconnus, alertes par gravité, les incidents ouverts (comme sur
la page Incidents), ce qu’il n’a pas pu voir et la prochaine chose à faire. Il ne contient aucune adresse d’appareil.
Le lien qu’il contient ouvre votre console et exige de se connecter. Le résumé est **uniquement en anglais** ; la
console, elle, est traduite. *En envoyer un maintenant* l’envoie aussitôt ; le jour et l’heure sont à votre choix. Les
routes correspondantes sont listées dans l’[API](api.md#toutes-les-routes).

## 3. Explorer avec des données de démonstration (facultatif)

Pas encore sur un vrai réseau, ou envie de faire d’abord un tour ? Connectez-vous en tant qu’administrateur, ouvrez **Réglages** → **Données**
→ **Données de démonstration et réinitialisation** et appuyez sur **Charger les données de démonstration** (ou démarrez avec `denis demo --db demo.db load`, voir le
README). Cela remplit la console avec une entreprise fictive (un bureau, un atelier de production avec des automates et des IHM, un
site de succursale) : 42 appareils, des alertes, des communications industrielles, des tendances. Chaque écran a quelque chose à montrer.

Les données de démonstration sont clairement signalées et jamais mélangées à vos appareils réels : une bannière indique qu’elles sont chargées, le collecteur et les
détecteurs les ignorent, et **Supprimer les données de démonstration** efface exactement cela et rien d’autre. Quand vous êtes prêt à utiliser DENIS
pour de vrai, supprimez-les (et, si vous avez modifié des choses en explorant, utilisez **Effacer toutes les données** au même endroit pour repartir d’une
page blanche ; voir [Exploitation](operations.md#données-de-démonstration-et-repartir-de-zéro-effacer-toutes-les-données)).

## 4. La première heure : quoi régler, dans cet ordre

L’[assistant de configuration](#2a-lassistant-de-configuration--un-premier-regard-sur-votre-réseau) est la version courte de cette liste. La liste ci-dessous est
le même travail en plus détaillé.

1. **Regardez ce qui a été trouvé.** Ouvrez **Appareils**. Chaque ligne a une icône, un score de risque, l’adresse, le
   fabricant et un type et un système d’exploitation supposés. Cliquez sur un appareil pour voir *pourquoi* DENIS le pense.
2. **Traitez la file d’examen.** Cochez **à examiner** (en haut à droite). Tous les appareils que personne n’a regardés
   sont listés. Ouvrez ceux que vous ne connaissez pas ; pour les autres, appuyez sur **Marquer tous les appareils affichés comme connus**. Désormais, un nouvel appareil
   se remarque ([détails](asset-management.md#la-file-dexamen)).

   ![La file d’examen](../../docs/img/review-queue.png)
3. **Décrivez vos appareils importants.** Ouvrez un serveur, un NAS ou une caméra → **Modifier l'appareil** : un nom, un responsable, un
   emplacement, une criticité (*élevée* pour les choses que vous ne pouvez pas perdre). Corrigez un type d’appareil erroné ; votre valeur l’emporte
   partout. Ou importez un tableur : **Exporter en CSV** → modifiez → **Importer un CSV**.
4. **Recevez les alertes là où vous les verrez.** *Réglages → Notifications* → ajoutez **Slack**, **Teams**, **e-mail**,
   **PagerDuty** ou un **webhook**, appuyez sur **Test** ([détails](alerting.md)).
5. **Laissez-le apprendre.** Pendant les premières 24 heures, DENIS *apprend* : les nouveaux appareils et destinations sont enregistrés mais ne donnent pas
   lieu à des alertes (une bannière indique le temps restant). Ne jugez pas les alertes avant la fin de cette période.
6. **Réglez le bruit.** Onglet *Règles* : chaque détection, avec son poids et ses seuils. Une règle trop bruyante pour
   vous (par exemple les nouvelles destinations sur les portables) peut être atténuée, sans être désactivée
   ([détails](detection-rules.md)).
7. **Sécurisez la console.** Ajoutez une **clé d’accès** ou une application d’authentification (cliquez sur votre nom → *Mon compte*), créez un
   compte nominatif par personne, et exigez une deuxième étape sous *Réglages → Connexion et sécurité*. HTTPS est déjà activé
   (un certificat auto-signé ; faites confiance à l’autorité de certification DENIS ou installez le vôtre, voir
   [Déploiement](deployment.md#accéder-à-linterface-en-sécurité-https-est-activé-par-défaut)).
8. **Regardez *Constats* et *Conformité*.** Ils transforment ce que DENIS sait en une liste de choses à faire et en éléments de preuve pour
   un audit ([visite](tour.md#constats)).

## 5. Les options que vous utiliserez

```bash
denis run --passive-only            # listen only; never send a single packet (if an IDS or endpoint product flags DENIS as a port scan: security-tools.md)
denis run --flows                   # also analyse traffic (who talks to what)
denis run --profile ot              # industrial network: passive and gentle (see OT guide)
denis run --listen 127.0.0.1:9000   # another port
denis run --db /var/lib/denis/denis.db
denis run --public-url https://denis.example.com   # the address people type; enables passkeys over HTTPS
denis run --threat-list bad-ips.txt --flows        # alert on contact with known-bad addresses
denis serve --db copy.db            # look at a database (a backup, a copy) without capturing anything
sudo -u denis denis backup /safe/place/denis-backup.db --db /var/lib/denis/denis.db   # verified copy, while running (installed server)
denis --help                        # everything
```

Lire les données sans la console : `denis list`, `denis alerts`, `denis report`. La documentation que vous lisez se trouve aussi
dans la console (le lien *Aide*), avec un champ de recherche.

**Un deuxième site.** Dans la console, ouvrez **Sites** et appuyez sur **Ajouter un agent** : DENIS crée le jeton et affiche les commandes à
copier, pour Linux (`install.sh --agent`) et pour Docker ([Déploiement](deployment.md#plusieurs-sites-agents)). Pour plusieurs agents, ou
pour éviter de copier un jeton, utilisez **Enrôlement en une ligne** à côté : un code, une commande, également pour cloud-init, Docker, Ansible et systemd.

**Mises à jour.** DENIS ne propose que des versions stables et les installe quand un administrateur appuie sur le bouton, après une sauvegarde
([Mises à jour](updates.md)). Les testeurs peuvent y choisir de recevoir les préversions.

## 6. Arrêter et redémarrer

Appuyez sur **Ctrl-C**. DENIS enregistre tout et quitte ; le démarrage suivant reprend là où il s’est arrêté.
Pour l’exécuter comme service, voir [Déploiement](deployment.md).

## Détails provenant de la console

Explications qui étaient auparavant imprimées sur les écrans de la console. La console affiche une version courte derrière le petit bouton (i) placé après le libellé qu’il explique ; « Plus dans la documentation » y mène ici.

* Une liste de contrôle de ce dont une nouvelle installation a généralement besoin : votre réseau, la sécurité de la connexion, les notifications, les collègues, les sauvegardes et votre image de marque. Chaque élément devient vert quand il est réellement accompli.

<!-- source-sha256: cdb8a7b1779fa81b8b542a3de04debc7ad1ffe12227c4417825f598af2af84a5 -->
