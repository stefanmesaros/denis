# Docker

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/docker.md) fait foi.*

Deux façons indépendantes d’utiliser l’image : choisissez-en une, ne lancez pas les deux sur le même volume de données.
Tout ce qui suit a réellement été construit et exécuté (un vrai `colima`/Docker Engine en local, sans supposer que cela
fonctionne), ce qui a notamment permis de trouver et corriger trois vrais bogues qui ne sont apparus qu’en le faisant. Ce qui reste
réellement non vérifié est signalé explicitement, comme le fait le reste de la documentation de ce
projet.

## L’essayer : la démonstration intégrée, sans capture réelle

```bash
docker compose up demo
```

Charge les données de démonstration intégrées (une entreprise fictive, 42 appareils, 17 alertes) dans un volume nommé au
premier démarrage, puis sert la console sur <http://localhost:8080>. Le mot de passe administrateur à usage unique
est écrit dans `/data/first-admin-password` à l’intérieur du conteneur, lisible par le seul utilisateur du conteneur (les
journaux disent seulement où il est) : `docker compose exec demo cat /data/first-admin-password`. Il doit être changé à la première
connexion, et le fichier est alors supprimé. Il en va de même pour le service `denis` ci-dessous
(`docker compose exec denis cat /data/first-admin-password`). Contrairement à la commande
`./denis demo && ./denis serve --insecure-no-auth` sur matériel nu du README du projet, une vraie
connexion est exigée ici : `--insecure-no-auth` ne fonctionne que si la console écoute sur une adresse de boucle
locale, et un conteneur accessible par un port publié n’en est pas une. Redémarrer le conteneur
ne recharge ni n’efface les données (le point d’entrée ne charge la démonstration que la première fois que le volume est
vide) ; supprimez le volume `denis-demo-data` pour repartir de zéro.

La démo n’est publiée que sur cet ordinateur (`127.0.0.1:8080`), parce qu’elle parle HTTP en clair. Pour l’ouvrir
depuis un autre ordinateur, utilisez un tunnel SSH, ou modifiez la ligne du port dans `docker-compose.yml` sur un
réseau auquel vous faites confiance. Un premier démarrage interrompu pendant le chargement des données de
démonstration recommence le chargement (4.10.1).

Ce chemin n’a besoin d’aucun mode réseau particulier ni de capacités Linux : réseau bridge ordinaire, rien
concernant un réseau réel n’est touché.

## Surveiller un réseau réel

```bash
DENIS_LISTEN=0.0.0.0:8443 docker compose up -d denis
```

Le service transmet `DENIS_LISTEN` (par défaut `0.0.0.0:8443`) et `DENIS_NO_TLS` (vide par défaut, donc HTTPS avec le
certificat intégré) au conteneur. Utilisez `DENIS_LISTEN=127.0.0.1:8443` pour garder la console en local, ou
`DENIS_NO_TLS=true` derrière un proxy inverse. Avec un simple `docker run`, ce sont les valeurs par défaut de l’image
qui s’appliquent : HTTP en clair sur toutes les adresses. Définissez aussi `DENIS_NO_TLS=` (vide) dès que le conteneur
utilise le réseau de l’hôte, sinon les mots de passe traversent votre réseau sans chiffrement : `docker run --network
host -e DENIS_NO_TLS= -e DENIS_LISTEN=0.0.0.0:8443 …`.

**Uniquement x86-64.** L’image publiée (`ghcr.io/stefanmesaros/denis`) est construite pour x86-64 (amd64). Sur une
machine ARM64 (un Raspberry Pi, un Mac à puce Apple), utilisez
l’[installateur](deployment.md#installer-sur-un-serveur-linux-un-service-permanent), qui a des programmes ARM64, ou
[construisez l’image vous-même](#la-construire-vous-même) sur cette machine.

**Vérifier l’image (4.10.1).** À partir de la 4.10.1, chaque image publiée est signée par le workflow qui construit la
version, avec [cosign](https://docs.sigstore.dev/) et sans clé stockée. Avec cosign 3 :

```bash
cosign verify \
  --certificate-identity https://github.com/stefanmesaros/denis-src/.github/workflows/release.yml@refs/tags/v4.10.1 \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  ghcr.io/stefanmesaros/denis:4.10.1
```

La commande se termine par une erreur quand l’image n’est pas signée ou a été signée par autre chose. Mettez votre
version aux deux endroits. Pour `latest`, indiquez dans l’identité la version que vous attendez : la vérification
échoue quand `latest` en est une autre. `denis-src` est le dépôt source (privé) dont le workflow de publication signe
; la signature est inscrite dans le journal public de Sigstore. Un tag peut être déplacé plus tard ; pour être sûr de
ce que vous démarrez, vérifiez et démarrez le digest qu’affiche `docker pull` (`ghcr.io/stefanmesaros/denis@sha256:…`)
au lieu du tag. C’est une autre ancre de confiance que celle des programmes téléchargés : Sigstore et GitHub se
portent garants du workflow, pas la clé de publication de DENIS. Les images antérieures à la 4.10.1 ne sont pas
signées.

Le service redémarre de lui-même après un plantage et après un redémarrage de l’hôte (`restart: unless-stopped`) ;
`docker compose stop denis` le garde arrêté.

C’est celui qui exige de vrais compromis, énoncés clairement au lieu d’être cachés dans une option :

* **`network_mode: host`** : le réseau bridge propre d’un conteneur est un espace de noms réseau différent de celui
  de l’hôte ; la capture ne verrait alors que l’interface virtuelle du conteneur, jamais le LAN qu’un
  vrai collecteur doit surveiller. Le réseau hôte partage à la place la pile réseau de l’hôte ; le
  conteneur voit donc directement les interfaces réelles de l’hôte (et peut être joint sur elles) : aucune correspondance de ports, et
  aucune isolation réseau vis-à-vis de l’hôte non plus. C’est la manière habituelle dont les outils de surveillance réseau tournent
  dans Docker ; c’est tout de même une réelle réduction de l’isolation, pas un choix par défaut à prendre à la légère.
* **`cap_add: [NET_RAW, NET_ADMIN]`, `user: root`** : les deux mêmes
  capacités que `packaging/denis.service` accorde à un utilisateur `denis` dédié et sans privilèges sur une
  installation Linux sur matériel nu via `AmbientCapabilities`. Une capacité Linux **de fichier** (`setcap`) a été
  essayée d’abord, pour garder le conteneur non root de la même façon ; cela ne fonctionne pas : une capacité de fichier
  ne peut accorder que ce que l’*ensemble limite* (bounding set) propre au conteneur possède déjà, et l’ensemble
  limite par défaut de Docker exclut les deux. Confirmé en l’exécutant réellement : `denis --version` a échoué
  avec « Operation not permitted » dans un conteneur qui avait la capacité de fichier mais aucune des
  deux capacités ajoutées au niveau de Docker. Le conteneur tourne donc en root avec l’ensemble de capacités par défaut de Docker plus
  `NET_ADMIN`. Retirer toutes les autres capacités (`cap_drop: [ALL]`) a été essayé et a cassé l’écriture dans le volume de
  données (root perd `CAP_DAC_OVERRIDE`) ; ce n’est donc pas utilisé ; la portée est moins strictement limitée qu’une installation sur matériel nu.
* Avec le réseau hôte, la détection automatique (l’interface qui détient la route par défaut) fonctionne de la même
  façon que sur une installation sur matériel nu ; aucun `--iface` n’est nécessaire par défaut. Pour surveiller une interface
  précise, ou ajouter un `--mirror-iface` pour un port SPAN/miroir, remplacez la commande dans
  `docker-compose.yml`, par exemple `command: ["run", "--iface", "eth0"]`.

**Ce qui est vérifié ici, et ce qui ne l’est pas.** L’image se construit, démarre, ouvre son port et sert
la console avec de vraies données de démonstration à travers une vraie connexion : tout cela confirmé en le faisant réellement. **La
capture réelle de paquets depuis l’intérieur de ce conteneur, sur un réseau réel, n’a pas été vérifiée** : la topologie réseau propre
à cette machine de développement ne saurait en tenir lieu, la même lacune, reconnue franchement, que
pour la version Windows ([Démarrage rapide](quickstart.md)).

## Données ou sauvegardes sur un autre disque

Depuis la 4.10.0, DENIS peut garder ses sauvegardes ou (expérimental) ses données sur un second disque
([Exploitation](operations.md#conserver-les-données-sur-un-autre-disque--denis-storage-4100-expérimental)). Un conteneur a besoin de ce disque comme second
volume ; `/data` reste, avec la clé et le fichier qui dit où sont les données. Le programme d’installation n’est pas utilisé ici. Sur l’hôte, avec
le disque monté sur `/mnt/disk2` :

```bash
sudo install -d -o root -g root -m 700 /mnt/disk2/denis   # the user of the container: root for the "denis" service
```

Dans `docker-compose.yml`, retirez le `#` devant le second volume du service `denis` (avec `docker run` :
`--mount type=bind,source=/mnt/disk2/denis,target=/data2`), puis :

```bash
docker compose up -d denis
docker compose exec denis denis storage backups --to /data2 --db /data/denis.db    # new backups go to the disk

docker compose stop denis                                                       # the data: DENIS must be stopped
docker compose run --rm denis storage move --to /data2 --db /data/denis.db
docker compose up -d denis
```

* Le dossier doit appartenir à l’utilisateur sous lequel tourne le conteneur, en mode 700. C’est root pour le service `denis` ; pour un conteneur
  sans `user: root`, c’est l’utilisateur `denis` de l’image (`docker compose exec demo id` montre son numéro).
* Utilisez un montage lié (bind mount) d’un dossier sur l’autre disque, pas un volume nommé : un volume nommé se trouve sur le disque de Docker, le même que
  `/data`, et est refusé (`storage_same_disk`).
* `--mount`, et `create_host_path: false` dans Compose, font que Docker refuse un dossier qui n’existe pas. La forme courte `-v` en créerait un
  vide sur le disque système quand l’autre disque n’est pas monté. DENIS refuse aussi un tel dossier (`storage_not_mounted`).
* Un disque monté sur l’hôte après le démarrage du conteneur n’est pas vu par lui : redémarrez le conteneur.

**Non vérifié :** cela n’a pas encore été exécuté dans un conteneur ; les commandes découlent du point d’entrée et des contrôles de `denis storage`.

## Exécuter un agent distant

Un agent surveille le réseau de la machine sur laquelle il tourne et rapporte à un maître (voir
[Plusieurs sites](deployment.md#plusieurs-sites-agents)). Sur le maître, *Sites → Ajouter un agent* crée le
jeton et affiche cette commande avec tout déjà rempli, y compris le certificat de l’autorité de certification du maître. À la main :

```bash
docker run -d --name denis-agent --restart unless-stopped --no-healthcheck \
  --network host --user root --cap-add NET_RAW --cap-add NET_ADMIN \
  -v denis-agent-data:/data \
  -e DENIS_MASTER=https://MASTER:8081 \
  -e DENIS_AGENT_TOKEN=dat_... \
  -e DENIS_AGENT_ID=branch-1 -e DENIS_AGENT_NAME="Branch office" -e DENIS_AGENT_SITE=Branch \
  -e DENIS_FLOWS=true \
  -e DENIS_MASTER_CA_PEM="$(cat ca.pem)" \
  ghcr.io/stefanmesaros/denis:latest agent
```

Ou avec Compose, depuis une copie de travail de ce dépôt (l’image est construite en local) :

```bash
DENIS_MASTER=https://MASTER:8081 DENIS_AGENT_TOKEN=dat_... DENIS_AGENT_ID=branch-1 \
DENIS_MASTER_CA_PEM="$(cat ca.pem)" docker compose up -d agent
```

Ce qu’il lui faut, et pourquoi :

* **`--network host`** : la même raison que pour un collecteur ci-dessus. Dans un réseau bridge, l’agent ne verrait que
  l’interface virtuelle du conteneur, pas le LAN. Cela supprime l’isolation réseau entre le conteneur
  et l’hôte.
* **`--user root` avec `NET_RAW` et `NET_ADMIN`** : la capture de paquets et le mode promiscuité, comme pour le collecteur
  (l’image tourne par défaut sous un utilisateur sans privilèges, qui ne peut pas les utiliser dans un conteneur).
* **`--no-healthcheck`** : la vérification de santé de l’image sonde le port de la console, et un agent n’en sert aucun.
* **Du HTTPS sortant vers le maître**, sur son port d’agent, est la seule connexion nécessaire ; l’agent n’ouvre aucun port.
* **`-v denis-agent-data:/data`** conserve la petite base de données de l’agent (`/data/agent.db`) d’un remplacement
  de conteneur à l’autre. Sans cela, un conteneur mis à niveau démarre avec une base vide.
* **`DENIS_MASTER_CA_PEM`** est le certificat de l’autorité de certification sous forme de texte (*Réglages → Connexion et sécurité → Certificat HTTPS → Copier pour
  --master-ca-pem*). Omettez-le quand le maître utilise un certificat reconnu publiquement.
* Le jeton est dans l’environnement du conteneur ; il apparaît donc dans `docker inspect` pour quiconque peut utiliser Docker
  sur cette machine. Révoquez-le sur le maître (Sites) quand l’agent est retiré.
* Mettez à jour un agent dans un conteneur en remplaçant le conteneur par une image plus récente (`docker pull`, puis de nouveau la
  commande) ; ne comptez pas sur le bouton *Mise à jour* du maître pour cela.

**Non vérifié :** ce mode agent de l’image (point d’entrée `agent`, les réglages issus des variables `DENIS_*`, le
service Compose) n’a pas encore été construit et démarré contre un vrai maître, pas plus que la capture de paquets ou
l’accès à un maître depuis l’intérieur d’un conteneur sur un réseau réel. Considérez-le comme non testé tant que vous n’avez pas vu l’agent
apparaître sous *Sites* sur votre propre installation, la même lacune reconnue franchement que pour le collecteur ci-dessus.

## De vrais bogues trouvés en construisant et en exécutant réellement l’image (pas par relecture)

* Une ligne de `.dockerignore` destinée à exclure les artefacts d’exécution (`data/`) excluait aussi
  `data/vulndata.json`, un fichier *source* requis (intégré au binaire par `include_str!`) : la construction
  échouait purement et simplement jusqu’à ce que la ligne soit resserrée.
* `Serve.listen` (utilisé par le service `demo`) n’avait pas de liaison `env = "DENIS_LISTEN"`, contrairement à
  `Run.listen` : définir la variable d’environnement ne faisait rien, sans le dire, et la console continuait à
  s’attacher à `127.0.0.1` à l’intérieur du conteneur, injoignable par le port publié. Corrigé dans
  `src/main.rs` pour suivre la convention existante de `Run`.
* `DENIS_NO_TLS=1` n’était pas une valeur valide : `denis run` a refusé de démarrer jusqu’à ce que le Dockerfile utilise `true`. À partir de
  la 4.10.1, chaque réglage marche/arrêt accepte `true`, `1`, `yes` ou `on`, et `false`, `0`, `no`, `off` ou rien.

Aucun de ces bogues n’aurait été repéré en lisant le Dockerfile ; tous trois ne sont apparus qu’en
construisant réellement l’image et en démarrant un conteneur à partir d’elle.

## Variables d’environnement

Toute option de `denis run`/`denis serve` ayant une liaison `env = "DENIS_..."` fonctionne ici (voir la note de
`docs/deployment.md` sur le fichier d’environnement de `install.sh` pour la même convention). Deux sont
fixées par l’image elle-même et peuvent être remplacées :

| Variable | Valeur par défaut de l’image | Signification |
|---|---|---|
| `DENIS_NO_TLS` | `true` | HTTP simple au lieu du HTTPS intégré (un certificat auto-signé généré dans un conteneur cause généralement plus de friction qu’il n’en vaut derrière un proxy inverse). Annulez-la (`environment: {DENIS_NO_TLS: ""}`) pour avoir le même HTTPS qu’une installation sur matériel nu. N’affecte que le service `denis` (capture) : `serve` (le service `demo`) n’utilise jamais TLS. |
| `DENIS_LISTEN` | `0.0.0.0:8080` | L’adresse à laquelle DENIS s’attache dans le conteneur. Pour le service `demo`, changez le port *publié* dans `docker-compose.yml` plutôt que ceci ; pour `denis` (réseau hôte, sans correspondance de ports), c’est le port réel sur lequel l’atteindre. |
| `DENIS_DB` | `/data/denis.db` | L’endroit où le script de point d’entrée indique à DENIS de garder sa base de données : correspond au montage du volume, aucune raison de le changer. |

## La construire vous-même

```bash
docker build -t denis:local .
```

Construction en plusieurs étapes, avec [`cargo-chef`](https://github.com/LukeMathWalker/cargo-chef), pour qu’une modification
du code source propre à DENIS n’oblige pas à recompiler à chaque fois tout son arbre de dépendances à partir de zéro :
seule la première construction (ou un changement de `Cargo.lock`) en paie le coût.

<!-- source-sha256: 5bc392d36ef889ab056520dba92cc648cd1e0cd2e66a2c00524307c01a53e919 -->
