# Haute disponibilité : deux nœuds sur PostgreSQL

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/high-availability.md) fait foi.*

Cette page s’adresse à l’administrateur qui exploite deux serveurs DENIS sur une base PostgreSQL partagée, l’un étant principal et l’autre en secours. Elle traite de ce qui doit être identique sur les deux machines, de ce qui ne doit pas l’être, de la façon de placer un répartiteur de charge devant eux, de la manière de tester la paire vous-même et de ce qui est garanti ou non après un basculement. La version courte est dans [Déploiement › PostgreSQL et un second nœud](deployment.md#postgresql-et-un-second-nœud-facultatif).

**Avant de commencer :**

* La haute disponibilité nécessite PostgreSQL. Une installation SQLite n’est jamais une paire.
* **La haute disponibilité est Expérimentale** (depuis la 4.4, et toujours en 4.7). Elle est testée avec un conteneur de base de données, avec deux processus sur une seule machine et dans un laboratoire de pannes local (un cluster Patroni dans Docker), pas sur un PostgreSQL managé ou en cluster. Le tableau [Où en sont les choses](#où-en-sont-les-choses) dit ce qui est couvert et ce qui ne l’est pas.
* Elle nécessite la version PostgreSQL de DENIS. Une version sans elle refuse `--database-url`. Aucune compilation
  n’est nécessaire : une version PostgreSQL prête à l’emploi est jointe à chaque publication à partir de la 4.2.1
  (`denis-pg-x86_64-unknown-linux-musl`, `denis-pg-aarch64-unknown-linux-musl`) : statique, signée comme les autres,
  rien n’est donc à compiler. `sudo bash install.sh --postgres` l’installe, et elle se met à jour vers la version
  PostgreSQL de chaque nouvelle publication. `denis --version` se termine par `(postgresql)` quand c’est cette
  version. La compiler vous-même (`cargo build --release --features postgres`) fonctionne toujours ; une version
  compilée à partir des sources de la 4.2.1 ne peut pas se mettre à jour elle-même sur une plateforme sans fichier de
  publication PostgreSQL. **Si vous avez compilé vous-même le programme PostgreSQL à partir de la 4.2.0 ou antérieure,
  n’utilisez pas le bouton Mettre à jour de la console** (l’ancien programme ne connaît pas la variante et prendrait
  la version standard, qui refuse `--database-url`) : exécutez plutôt une fois `sudo bash install.sh --postgres`.
  Relancer le programme d’installation sans `--postgres` s’arrête avec un message quand il trouve une installation
  PostgreSQL : une qu’il a installée avec `--postgres`, un programme qui dit `(postgresql)`, ou une adresse de base de
  données dans `/etc/denis/env` ou dans le service (unité, fichier complémentaire, script OpenRC ou
  `/etc/conf.d/denis`). `--standard` est la façon explicite de revenir à la version standard. Gardez l’adresse de la
  base dans `/etc/denis/env` (`DENIS_DATABASE_URL`, le mot de passe dans `DENIS_DATABASE_PASSWORD`) : le programme
  d’installation réécrit le fichier de service et s’arrête tant que ce fichier nomme lui-même la base. La version
  PostgreSQL sauvegarde la base avec `pg_dump` avant chaque mise à jour : installez le client PostgreSQL de la version
  de votre serveur (Alpine : `apk add postgresql-client` ; Debian/Ubuntu : `apt install postgresql-client`).
  `DENIS_PG_BIN_DIR` (4.10.1, une variable d’environnement) désigne le dossier qui contient `pg_dump` et `pg_restore`
  quand plusieurs versions sont installées, ou quand seul ce dossier doit être de confiance ; sans elle, ils sont
  cherchés dans le `PATH`.
* Les `--database-url` des deux nœuds désignent la même base. Le mot de passe va uniquement dans `DENIS_DATABASE_PASSWORD`, jamais dans l’URL ni sur la ligne de commande.
* **Chiffrement vers la base de données.** Ajoutez `?sslmode=require` à l’adresse : DENIS ne se connecte alors que
  chiffré et qu’à un serveur dont il peut vérifier le certificat. Les autorités de certification publiques sont de
  confiance ; pour un serveur avec un certificat de votre propre autorité, définissez `DENIS_DATABASE_CA_FILE`
  (4.10.1) sur le fichier PEM de cette autorité, au même endroit que le mot de passe. Cette autorité est alors la
  seule de confiance, toute connexion par le réseau doit être chiffrée (même avec `sslmode=disable` dans l’adresse),
  et `pg_dump` reçoit le même fichier. Un fichier illisible ou sans certificat empêche DENIS de se connecter. Sans
  l’un ni l’autre, Santé avertit quand la base est sur un autre ordinateur. Pas encore exécuté avec un vrai serveur :
  compilé, et les parties qui n’ont pas besoin de base sont testées.
* **Les locataires avec une paire sont Expérimentaux (4.4).** Avec `--database-url`, les locataires et les opérateurs du MSP vivent aussi dans la base (un schéma et un rôle de base par locataire), les deux nœuds exécutent donc les mêmes locataires. Une installation dont les locataires sont encore dans des fichiers SQLite refuse de démarrer avec `--database-url` tant que `denis tenant move-to-postgres` ne les a pas copiés ([le schéma de contrôle et les schémas des locataires](#le-schéma-de-contrôle-et-les-schémas-des-locataires-sur-postgresql-44), [Multi-locataires](multi-tenancy.md)).
* La disponibilité de PostgreSQL lui-même (un service managé ou en cluster) dépend de votre plateforme de base de données. Quand la base est injoignable, les deux nœuds restent en secours, car aucun ne peut devenir principal.
* Ceci a été essayé avec PostgreSQL 16 dans un conteneur de test, avec deux processus sur une machine et dans le laboratoire de pannes local. Cela n’a pas été essayé sur un PostgreSQL managé ou en cluster, ni en production. Exécutez le [test de basculement](#tester-un-basculement) sur votre propre paire avant de vous y fier.
* **Mettez d’abord à jour une paire de test.** Le code PostgreSQL plus récent (les tables des portées de jetons d’API,
  des résultats de règles, des échantillons de capture et de la file de livraison, la barrière d’écriture, le schéma
  de contrôle) a tourné sur PostgreSQL 16 dans des conteneurs et dans le laboratoire, mais pas contre une base de
  production. Mettez à jour une paire de test, refaites le test de basculement, et seulement ensuite la paire de
  production, en suivant [Mettre à niveau une paire vers la 4.4](#mettre-à-niveau-une-paire-vers-la-44).

## Où en sont les choses

| Partie | État | Éléments et ce qui manque |
|---|---|---|
| Un nœud sur PostgreSQL | Facultatif ; la base standard reste SQLite | Stockage complet, testé sur PostgreSQL 16. Pour un site, SQLite est plus rapide ; PostgreSQL se choisit pour une paire |
| Paire avec principal et secours | **Expérimental** | `kill -9`, une session de verrou arrêtée, une bascule de base et une promotion testées sur une machine et dans le laboratoire. Pas exécuté sur un service managé ; pas d’endurance de plusieurs heures |
| Barrière d’écriture (schéma V58) | **Expérimental** | Testée dans des conteneurs et dans le laboratoire (scénarios `s5_fence`, `s5b_paused_leader`). Pas exécutée sur un service managé ni après une vraie coupure de courant |
| L’ancien principal abandonne sur un lien à moitié ouvert | Corrigé, **à confirmer dans le laboratoire** | Corrigé après la campagne de laboratoire et vérifié par un test à deux processus ; les scénarios de laboratoire `s3b_half_open` et `s3c_cut_after_takeover` n’ont pas été relancés |
| File de livraison (schéma V59) | Au moins une fois, jamais exactement une fois | Testée sur PostgreSQL 16, y compris des tests de basculement et d’inondation ; voir [La livraison est au moins une fois](#la-livraison-est-au-moins-une-fois-pas-exactement-une-fois) |
| Clé de données par locataire, changements de clé | Testé sur SQLite et PostgreSQL 16 | [Gestion des clés](key-management.md) ; la procédure pour une paire n’a pas été exécutée sur deux machines réelles |
| Schéma de contrôle et locataires sur PostgreSQL | **Expérimental** tant qu’il n’est pas mesuré | Testé dans des conteneurs et avec deux processus. Rien de mesuré avec 10, 50 ou 100 locataires, et aucun chiffre n’est promis |
| Service PostgreSQL managé (par exemple une instance cloud Multi-AZ) | **Pas encore couvert** | La campagne sur un service managé reste à faire. Sa bascule DNS, ses proxys, sa chaîne TLS, ses événements de maintenance et la latence entre zones ne sont pas testés |
| Regroupeurs de connexions en mode transaction | **Non pris en charge** | Les verrous et réglages de session nécessitent un regroupement par session ou une connexion directe |

Le retour en arrière après une mise à niveau (la sauvegarde, le changement à sens unique du format des secrets, les commandes qui l’annulent) est dans une section de page : [Mettre à niveau une paire vers la 4.4](#mettre-à-niveau-une-paire-vers-la-44).

## Comment fonctionne la paire

Les deux nœuds démarrent et essaient de prendre un verrou unique pour toute l’installation dans la base. Celui qui l’obtient devient le **principal** : il capture, détecte, envoie les notifications et sert la console et le port des agents. L’autre est en **secours** : il ne sert que `/api/health`, qui répond HTTP `503` avec `{"ok":false,"role":"standby","can_take_over":true}`, et n’ouvre pas du tout le port des agents (`--ingest-listen`). Un secours dont le programme est plus ancien que le schéma de la base (un nœud mis à jour, pas l’autre) répond `"can_take_over":false`, n’essaie pas le verrou (il ne pourrait pas ouvrir la base après l’avoir obtenu) et laisse une note `ha.standby_incompatible` (hôte, version, le schéma le plus récent qu’il ouvre, le schéma de la base) au principal ; mettez ce nœud à jour vers la version du principal (4.5). Il dit aussi `"can_take_over":false` tant qu’il ne peut pas lire le schéma de la base plusieurs fois de suite (4.10.1). Le `/api/health` du principal répond `{"ok":true,"role":"leader","ha":{"mode":"leader","may_act":true}}`.

Ce que `/api/health` dit de ce nœud, et ce que cela signifie :

| `role` | `ha.mode` | `ha.may_act` | Le nœud |
|---|---|---|---|
| `standalone` | `standalone` | `true` | n’a pas de `--database-url` : un seul nœud, il n’y a pas de paire |
| `leader` | `leader` | `true` | détient le verrou et continue de le prouver : il agit |
| `leader` | `holding_off` | `false` | vient de prendre la relève et attend quelques secondes (4 s) que l’ancien principal cesse d’agir avant d’envoyer, d’exporter ou de modifier quoi que ce soit |
| `lost` | `lost` | `false` | était le principal et son bail a expiré ou a été révoqué : il ne compte plus comme principal et va s’arrêter |

Avant la 4.5, la dernière ligne répondait `"role":"standalone"`, ce qui se lit comme « un nœud unique en bon état ». Un répartiteur qui ne cherche que `"role":"leader"` n’est pas affecté : le nœud n’a jamais été `leader` dans cet état et ne l’est toujours pas. Le bloc `ha` est nouveau et additif ; `role` garde son nom et ses deux premières valeurs.

Quand le principal s’arrête, le secours prend le verrou et devient principal, dans les tests en environ 2 secondes après que la base a constaté la disparition de l’ancienne session. Quand l’ancien principal revient, il démarre en secours ; la direction ne revient pas d’elle-même, et il n’y a rien à rebasculer à la main.

## Ce que les deux nœuds doivent partager

**La base de données.** Les deux valeurs `--database-url` désignent la même base PostgreSQL.

**Le même `secrets.key`, toujours.** Chaque identifiant d’intégration (secrets clients de CMDB, mots de passe de connecteurs, clés de scanners, etc.) et, depuis la 4.2, chaque secret d’application d’authentification est stocké dans la base partagée, chiffré avec une clé qui vit dans le fichier `secrets.key` du répertoire de données de chaque nœud, jamais dans la base. Chaque nœud crée sa propre clé à son premier démarrage, les deux diffèrent donc jusqu’à ce que vous en copiiez une.

Copiez `secrets.key` du premier nœud vers le second **avant le premier démarrage du second** (arrêtez-le, copiez le fichier en mode `0600` avec l’utilisateur du service comme propriétaire, démarrez-le), et gardez-le identique ensuite. C’est nécessaire qu’un identifiant soit stocké ou non. Rien ne renouvelle la clé automatiquement, une copie suffit donc, tant qu’une réinstallation ou un disque effacé n’en fabrique pas une nouvelle sur un nœud.

DENIS le vérifie. Le premier nœud qui démarre comme principal enregistre une valeur de contrôle de sa clé dans la base partagée (un HMAC d’un texte fixe sous la clé ; il ne permet pas de retrouver la clé). Un nœud dont la clé diffère refuse de démarrer quand il devient principal, avant de sceller ou d’ouvrir quoi que ce soit, avec une erreur qui le dit ; l’autre nœud garde ou prend la direction, et sa page Santé nomme le nœud qui a refusé jusqu’à ce qu’il démarre avec la bonne clé. Sans ce contrôle, un nœud avec une autre clé scellerait de nouveaux secrets d’authentification sous sa propre clé, et après le basculement suivant l’autre nœud ne pourrait pas les lire : les codes de ces personnes seraient refusés.

Un nœud qui attend encore la direction fait la même comparaison une fois à son démarrage (il ne fait que lire la valeur enregistrée ; il n’exécute aucune migration) : avec une autre clé, il s’arrête aussitôt avec la même erreur et laisse une note pour la page Santé du nœud qui tourne, au lieu de le découvrir en prenant la relève.

Avant de mettre une paire à niveau vers la 4.2, comparez `secrets.key` sur les deux nœuds (`sha256sum secrets.key`) et copiez-le s’il diffère. Si la clé de la paire est perdue pour de bon (par exemple après une restauration sur de nouveaux nœuds), le démarrage est refusé aussi : `denis user reset-mfa --unreadable` avec les `--database-url` et `--data-dir` de ce nœud (DENIS arrêté sur les deux nœuds : depuis la 4.4, la commande prend le verrou principal, voir [la barrière d’écriture](#la-barrière-décriture-44)) retire les applications d’authentification que la nouvelle clé ne peut pas ouvrir (ces personnes les configurent à nouveau) et enregistre la nouvelle clé pour la paire ; les identifiants d’intégration sont ressaisis comme après toute restauration sans la clé.

**Le changement de format des secrets (4.4) s’exécute sur le principal.** Le premier démarrage en 4.4 déplace les secrets stockés de la base partagée vers une clé de données du locataire (une seule transaction, tout ou rien ; voir [Mise à niveau du format des secrets](security.md#mise-à-niveau-du-format-des-secrets-44)). Seul le nœud qui détient la direction le fait, après le contrôle de clé ci-dessus ; le secours n’écrit jamais dans la base avant d’être principal. Si le déplacement est impossible, le principal démarre tout de même dans l’ancien format et la page Santé dit pourquoi. Pendant une mise à niveau progressive, n’exécutez pas la 4.3 sur le second nœud une fois que le premier en 4.4 a déplacé la base : la 4.3 ne peut pas lire le nouveau format. Mettez les deux nœuds à niveau, ou restaurez la copie d’avant la mise à jour pour revenir en arrière. `denis secrets migrate --dry-run --database-url ...` affiche d’abord les comptes.

**Changer `secrets.key` sur une paire.** Arrêtez le secours et le principal, exécutez `denis secrets rotate-master --confirm-stopped` sur le principal, copiez le nouveau `secrets.key` sur le secours, démarrez le principal puis le secours. La rotation met à jour la valeur de contrôle enregistrée dans la base partagée, un nœud qui a encore l’ancien fichier refuse donc de démarrer. Les étapes, ce qui est vérifié d’abord et la façon de terminer une exécution interrompue sont dans [Gestion des clés](key-management.md#changer-la-clé-maîtresse). Changer la clé de données d’un locataire (`denis secrets rotate`) ne demande ni arrêt ni copie ; cela s’exécute contre la base partagée.

Gardez une copie de `secrets.key` en lieu sûr et à part des sauvegardes de la base (pas au même endroit ni dans la même archive) : `denis secrets key-export` l’écrit sous une phrase de passe que vous saisissez, une restauration en a besoin, et une base restaurée sans la clé correspondante vous demande de ressaisir chaque identifiant d’intégration et refuse les codes d’application d’authentification tant que ces applications ne sont pas réinitialisées.

**Le même certificat.** Les clients atteignent la paire par une seule adresse, les deux nœuds doivent donc présenter un certificat auquel les clients font confiance pour cette adresse.

* **Recommandé :** votre propre certificat d’une vraie autorité (publique ou interne) pour l’adresse partagée, donné aux deux nœuds avec `--tls-cert` et `--tls-key` (ou téléversé dans la console), et maintenu identique sur les deux avec vos propres outils. DENIS le relit toutes les 6 heures sans redémarrage.
* Par défaut, chaque nœud crée sa **propre** autorité de certification à son premier démarrage, dans `tls/` à côté de ses données. Les navigateurs et agents (`--master-ca`) qui font confiance à l’autorité du premier nœud ne feront pas confiance à celle du second après un basculement. Si vous voulez tout de même le certificat propre à DENIS, démarrez le premier nœud, copiez tout son répertoire `tls/` (`ca.pem`, `ca.key`, `server.pem`, `server.key`) dans le `--tls-dir` du second avant le premier démarrage de celui-ci, et donnez aux deux le même `--tls-name <shared host name>`.
* Le certificat propre à DENIS se renouvelle 30 jours avant son expiration (environ tous les deux ans), sur le nœud principal à ce moment-là, et seulement dans le `tls/` de ce nœud. Une copie unique dérive donc. Placez `--tls-dir` sur un système de fichiers que les deux nœuds partagent, ou copiez `tls/` du principal actuel (voir `role` dans `/api/health`) vers l’autre nœud selon une planification. Votre propre certificat évite cela.

## Ce qui n’a pas besoin d’être partagé

* **La base GeoIP** (`geoip/` dans le répertoire de données). Chaque nœud télécharge et actualise sa propre copie.
* **Les fichiers de sauvegarde.** Seul le principal exécute la sauvegarde planifiée, et il écrit sur son propre disque. Une sauvegarde faite pendant qu’un nœud était principal n’existe que sur ce nœud ; si cette machine est perdue pour de bon, la sauvegarde part avec elle. Sauvegardez le serveur PostgreSQL lui-même à un autre endroit, et ne partagez pas le dossier de sauvegarde ; la tâche de sauvegarde en a besoin pour elle seule. `--backup-upstream` n’envoie pas les sauvegardes d’une installation PostgreSQL (le MSP ne prend que les sauvegardes SQLite ; Santé le dit depuis la 4.10.1). Après un basculement, la console du nouveau principal ne liste que les sauvegardes de son propre disque ; les plus anciennes sont sur l’autre nœud. Un emplacement sur un autre disque (`denis storage backups`, 4.10.0) se règle sur chaque nœud.
* Les fichiers journaux propres à chaque nœud et tout ce qui ne concerne que ce processus.
* **Le registre des appels MCP** (4.8.0, Expérimental) : seul le principal répond aux assistants IA et écrit les fichiers d’appels, dans son propre répertoire de données ; les ancres sont dans le journal d’audit partagé et nomment le nœud. Après un basculement, les fichiers de l’ancien principal restent sur cette machine (la vérification de l’un d’eux depuis le nouveau principal dit `cannot_tell`), et le curseur de chaque assistant expire ([Assistants IA (MCP)](mcp.md#le-registre-de-chaque-appel)).

## Répartiteur de charge ou adresse virtuelle

Pointez les agents, les navigateurs et tout le reste vers **une seule adresse ou un seul nom d’hôte virtuel** qui contrôle les deux nœuds et n’envoie le trafic qu’à celui dont `/api/health` dit `"role":"leader"` (un nœud qui dit `"role":"lost"` a perdu le verrou et va s’arrêter). Ne pointez jamais rien vers l’adresse propre d’un nœud :

* le secours n’est par définition pas le nœud qui doit vous servir, et le nœud principal change sans aucune modification de configuration ;
* le secours n’ouvre pas du tout le port des agents, un agent qui lui est envoyé obtient donc « connection refused » et non une réponse lente.

Exemple avec HAProxy (sa version libre peut vérifier le corps de la réponse de santé ; nginx libre n’a pas de contrôle de santé actif) :

```
global
    maxconn 4096

defaults
    log     global
    retries 3
    timeout connect 5s
    timeout client  60s
    timeout server  60s

# TCP passthrough: DENIS keeps serving its own TLS end to end, so the
# certificate is managed in one place (see "The same certificate").
frontend denis_console
    mode tcp
    bind *:8443
    default_backend denis_console_nodes

backend denis_console_nodes
    mode tcp
    option httpchk GET /api/health
    http-check expect string "\"role\":\"leader\""
    server node-a 192.0.2.11:8443 check check-ssl verify none
    server node-b 192.0.2.12:8443 check check-ssl verify none

# The same for --ingest-listen if agents report to a separate port. The health
# check still goes to the console port: /api/health is only served there.
frontend denis_ingest
    mode tcp
    bind *:8444
    default_backend denis_ingest_nodes

backend denis_ingest_nodes
    mode tcp
    option httpchk GET /api/health
    http-check expect string "\"role\":\"leader\""
    server node-a 192.0.2.11:8444 check port 8443 check-ssl verify none
    server node-b 192.0.2.12:8444 check port 8443 check-ssl verify none
```

* `verify none` sur le contrôle de santé vaut pour l’autorité de certification propre à DENIS, à laquelle HAProxy ne fait pas confiance. Avec votre propre certificat, donnez à HAProxy son autorité (`ca-file`) et retirez `verify none`.
* HAProxy contrôle toutes les 2 secondes par défaut, à peu près aussi souvent que le secours cherche le verrou ; contrôler beaucoup plus souvent n’apporte pas grand-chose.

## Tester un basculement

Faites-le une fois après la mise en place de la paire, puis après tout changement de la configuration de l’un des nœuds.

1. **Vérifiez qu’exactement un nœud est principal :**
   ```
   curl -sk https://node-a:8443/api/health || curl -s http://node-a:8443/api/health
   curl -sk https://node-b:8443/api/health || curl -s http://node-b:8443/api/health
   ```
   Le principal répond en HTTPS ; un secours en attente répond en HTTP simple sur le même port (il n’a pas encore de certificat), c’est pourquoi chaque ligne essaie HTTPS puis HTTP. Un nœud doit répondre `{"ok":true,"role":"leader",…}` (le corps porte aussi une section `ha`), l’autre `{"ok":false,"role":"standby","can_take_over":true}` avec HTTP 503. Si les deux ou aucun ne disent `leader`, arrêtez : quelque chose ne va déjà pas (deux nœuds sur des bases différentes, un problème de base, ou un nœud encore en cours de démarrage).
2. **Notez l’heure et arrêtez le principal brutalement**, pas proprement, car un basculement est fait pour un principal qui ne peut pas nettoyer derrière lui :
   ```
   # on the leader's own machine
   sudo kill -9 $(pgrep -f 'denis run')
   ```
   Au moins une fois, essayez aussi de débrancher le câble réseau ou d’éteindre la machine : cela teste la rapidité avec laquelle la base remarque une connexion morte sans un mot.
3. **Interrogez le secours jusqu’à ce qu’il dise leader** et notez combien de temps cela a pris :
   ```
   while true; do
     curl -sfk https://node-b:8443/api/health && break
     sleep 0.5
   done
   ```
   Attendez-vous à quelques secondes plus votre aller-retour réseau et base. Si cela prend des dizaines de secondes, regardez d’abord la connexion à PostgreSQL (keepalive TCP long, ou un pare-feu ou un NAT qui abandonne silencieusement les connexions inactives) ; voir les [réglages de connexion](#réglages-de-connexion-postgresql).
4. **Vérifiez par l’adresse partagée**, pas par le nœud directement : ouvrez la console par l’adresse virtuelle. Cela teste votre répartiteur de charge, pas seulement l’élection.
5. **Vérifiez que le nœud arrêté revient en secours.** DENIS ne se redémarre pas lui-même : un nœud qui perd la direction s’arrête, et votre gestionnaire de services doit le relancer. Placez l’adresse de la base dans `/etc/denis/env`, le fichier de réglages que lit le service (c’est l’emplacement pris en charge : le programme d’installation réécrit le fichier de service à chaque exécution et refuse de s’exécuter tant que ce fichier nomme lui-même la base) :
   ```
   DENIS_DATABASE_URL=postgres://denis@db.example/denis
   DENIS_DATABASE_PASSWORD=...
   ```
   et laissez systemd redémarrer le nœud (`sudo systemctl edit denis`) :
   ```ini
   [Service]
   Restart=always
   RestartSec=2
   ```
   Le nœud redémarré journalise `standby: waiting for the install-wide HA leader lock` et reste en secours.
6. Quand les deux nœuds sont en marche avec un principal et un secours, vous avez terminé.

## Le laboratoire de pannes local (4.4)

**État : Expérimental.** Le laboratoire de pannes est un montage de test des personnes qui construisent et relisent DENIS ; il ne fait pas partie du paquet de publication et n’est pas à exécuter en production. Il démarre, dans Docker sur une machine, un cluster PostgreSQL 16 Patroni à trois nœuds (avec etcd), un HAProxy qui pointe toujours vers le primaire, Toxiproxy (un écouteur par nœud DENIS, pour couper, bloquer et ralentir le lien vers la base) et deux nœuds DENIS, puis il injecte des pannes et vérifie ce que fait la paire. Il montre comment **notre code** se comporte en cas de perte du principal, de pannes réseau et de basculement de la base. Il ne dit rien d’un service de base managé (sa bascule DNS, ses proxys et regroupeurs, sa chaîne TLS, ses événements de maintenance, sa latence entre zones) ; cela nécessite une campagne sur le service lui-même.

Le laboratoire nécessite Docker avec environ 6 Go de mémoire pour la machine Docker, et la version PostgreSQL de DENIS pour Linux, que le laboratoire compile lui-même. Une campagne dure environ 16 minutes pour tous les scénarios, et un scénario peut être exécuté seul. Les mots de passe sont créés au démarrage du laboratoire et supprimés quand on l’arrête. Une campagne écrit un journal et un résultat JSON. Un échantillonneur interroge `/api/health` des deux nœuds environ cinq fois par seconde pendant toute la campagne et compte chaque échantillon où les deux ont répondu `leader`. Pour répéter un contrôle sur votre propre paire, utilisez le [test de basculement](#tester-un-basculement) ci-dessus.

| Scénario | Panne | Ce qui doit tenir |
|---|---|---|
| `s0_steady` | aucune, 60 s (`SOAK_SECONDS`) | un principal, un secours, numéro d’élection inchangé |
| `s1_kill` | processus du principal tué avec `kill -9` | l’autre nœud dirige, le numéro a bougé une fois, le nœud tué revient en secours |
| `s1b_cable` | la machine du principal disparaît : figée, réseau parti, aucune réinitialisation | l’autre nœud dirige, le numéro a bougé une fois, l’ancien part quand il revient |
| `s2_lock_session` | `pg_terminate_backend` sur la session de verrou du principal | l’ancien principal s’arrête, de nouveau un seul principal, numéro bougé une fois |
| `s3_partition` | le lien du principal vers la base est coupé avec une réinitialisation | l’autre nœud prend la relève, l’ancien ne continue pas à diriger |
| `s3b_half_open` | paquets avalés, rien réinitialisé | l’ancien principal abandonne de lui-même en environ 9 s, l’autre nœud prend la relève |
| `s3c_cut_after_takeover` | la même chose, dans la première seconde après qu’un nœud a gagné l’élection | le nouveau principal part en moins de 100 s |
| `s4a_switchover_async`, `s4b_switchover_sync` | bascule planifiée de la base, asynchrone et avec un secours synchrone | les deux nœuds se rétablissent seuls en 120 s, un principal |
| `s4c_primary_dies` | le primaire de la base est tué, un réplica est promu, l’ancien primaire rejoint | idem |
| `s5_fence` | une session sans marque de principal, et une avec la marque de l’ancien principal, essaient d’écrire | les deux refusées avec `DN001` ; la marque actuelle est acceptée |
| `s5b_paused_leader` | le principal est figé, sa session de verrou coupée, l’autre nœud dirige, l’ancien reprend | le nouveau principal répond `leader` à chaque échantillon, l’ancien part |
| `s6_split_brain` | un troisième nœud avec une copie du répertoire de données du principal ; un nœud avec un autre `secrets.key` ; une écriture sans marque | le troisième nœud reste en secours ; l’étranger ne dirige jamais ; l’écriture est refusée |
| `s7_slow_link` | 200 ms de délai ajouté et 5 % de perte sur le chemin vers la base pendant 120 s | rien ne vacille : même principal, numéro inchangé, aucun nœud ne s’arrête |
| `s8_backup_restore` | `pg_dump`, deux relèves, restauration de l’ancien export, démarrage de la paire | la paire démarre, la première relève après la restauration fonctionne, le numéro d’élection avance |

**Résultat de la campagne du 2026-11-04** (Apple silicon, Docker via colima, PostgreSQL 16.15, Patroni 3.3.2 ; 3 486 échantillons de santé en 16 minutes, aucun avec deux principaux) : 13 scénarios sur 15 ont réussi. Mesuré : du `kill -9` du principal à l’autre nœud répondant comme principal, 0,8 s ; session de verrou abandonnée, 0,3 s jusqu’au départ de l’ancien principal ; bascule de base (asynchrone et synchrone) et promotion après la mort du primaire : les deux nœuds formaient de nouveau une paire fonctionnelle en 1 s, 1 s et 8 s (le primaire a bougé environ 22 s après le kill) ; un lien lent (200 ms, 5 % de perte) pendant 120 s n’a rien changé. La paire restaurée d’un ancien export a démarré et a de nouveau pris la relève. Deux scénarios ont échoué, voir la liste suivante.

**Constats de cette campagne (un corrigé et à confirmer dans le laboratoire, deux ouverts).**

* *Un lien qui devient à moitié ouvert a retardé la sortie de l’ancien principal bien au-delà des 8 secondes documentées* (`s3b_half_open`, `s3c_cut_after_takeover` ; **corrigé après la campagne, à confirmer dans le laboratoire** : pas encore relancé là). Dans un nœud qui dirigeait depuis un moment et a été coupé, le journal disait « did not answer within 8 s » mais seulement environ 60 secondes après la coupure dans les quatre exécutions de scénarios, et un nœud coupé dans sa première seconde de direction n’était pas parti au bout de 100 s. La barrière de la base refusait toujours chaque écriture de ce nœud et le bail a expiré au bout de 3 s, rien n’a donc été stocké par lui ; la réponse de santé disait cependant `leader` jusqu’à la sortie du processus. Cause : l’échéance de 8 s du contrôle était une minuterie asynchrone, et la console et les tâches du nœud appellent la base depuis du code asynchrone ; tant que le lien était muet, ces appels occupaient chaque fil de travail du moteur d’exécution et la minuterie ne pouvait pas se déclencher avant qu’un se libère. Un test à deux processus (un proxy qui avale le trafic, avec des requêtes de console pendant ce temps) l’a reproduit : l’ancien programme n’était pas parti après 40 s. Correction : le contrôle (renouvellement du bail, échéance, sortie) s’exécute désormais sur son propre fil du système d’exploitation avec de simples attentes de fil, et interroge la base par un petit fil à lui ; il n’utilise ni les fils de travail du moteur d’exécution ni le pool de connexions. `/api/health` cesse aussi de dire `leader` dès que le bail a expiré (un nœud qui ne fait qu’attendre après une relève dit toujours `leader`). Avec la correction, le même test voit le nœud partir après environ 9 s. Les scénarios de laboratoire n’ont pas été relancés (le programme pour le laboratoire ne se compile pas dans une machine Docker de 6 Go) ; relancez ces deux scénarios pour confirmer, avec une machine Docker plus grande pour la compilation du laboratoire. Tant que le lien est muet, la console du nœud elle-même peut ne pas répondre non plus (ses fils attendent sur la connexion morte) ; pour un répartiteur de charge, cela compte aussi comme non principal.
* *La perte silencieuse de la machine du principal met environ 2,5 minutes à être remarquée dans ce laboratoire* (`s1b_cable` : 153 s), parce que les pairs du serveur de base sont HAProxy et Toxiproxy, qui gardent la session jusqu’à ce que leur propre keepalive abandonne. Les réglages de keepalive côté serveur de la 4.4 (environ 25 s) ne peuvent pas être testés ici ; une campagne sur un service managé le peut.
* *Pas encore fait :* la campagne sur un service PostgreSQL managé loué, avec une endurance et la mesure à 10, 50 et
  100 locataires. D’ici là, les résultats de laboratoire ci-dessus sont la limite de ce qui est confirmé.
* Le montage vérifie la marque d’élection que la paire écrit ; il n’envoie pas de données d’agents, la règle « aucune donnée d’agent perdue » n’est donc pas couverte, et une endurance de plusieurs heures est une campagne à part (`SOAK_SECONDS` allonge la référence).

Ce que le laboratoire laisse volontairement de côté : un `pg_dump -n` par locataire et une restauration vers le chemin SQLite autonome (les étapes des locataires ont leurs propres tests), une restauration à un instant donné chez un fournisseur, et tout ce qui relève d’un service managé.

## Réglages de connexion PostgreSQL

Une connexion PostgreSQL rendue muette par une coupure réseau, un pare-feu ou un pair mort ne signale d’elle-même aucune erreur. Sans limites, un principal coupé de la base attendrait le délai d’abandon TCP du système d’exploitation, souvent de nombreuses minutes, et le secours ne pourrait pas prendre la relève pendant ce temps. Chaque connexion de DENIS porte donc ces limites. Changez-en une avec sa variable d’environnement (en secondes ; `0` désactive la limite), ou en nommant le même paramètre libpq dans `--database-url`, qui l’emporte toujours (`keepalives_idle`, `keepalives_interval`, `keepalives_retries`, `connect_timeout`, `tcp_user_timeout` et `options=-c statement_timeout=...`).

| Réglage | Variable | Par défaut | Ce qu’il limite |
|---|---|---|---|
| Délai de connexion | `DENIS_PG_CONNECT_TIMEOUT_SECS` | 10 | L’ouverture d’une connexion à un serveur qui ne répond pas |
| Keepalive TCP inactif / intervalle / essais | `DENIS_PG_KEEPALIVE_IDLE_SECS`, `DENIS_PG_KEEPALIVE_INTERVAL_SECS`, `DENIS_PG_KEEPALIVE_RETRIES` | 10 / 5 / 3 | Un pair muet sur une connexion inactive est remarqué après environ 25 s |
| Délai utilisateur TCP (Linux) | `DENIS_PG_TCP_USER_TIMEOUT_SECS` | 20 | Des données écrites mais jamais acquittées |
| Délai d’instruction | `DENIS_PG_STATEMENT_TIMEOUT_SECS` | 120 | Une requête qui s’exécute ou se bloque sur le serveur ; DENIS cesse aussi d’attendre 30 s plus tard |
| Délai d’attente de verrou | `DENIS_PG_LOCK_TIMEOUT_SECS` | 30 | L’attente d’un verrou détenu par une autre session |
| Délai d’inactivité en transaction | `DENIS_PG_IDLE_IN_TRANSACTION_TIMEOUT_SECS` | 60 | Une transaction laissée ouverte |
| Délai d’instruction de la session de verrou principal | `DENIS_PG_LOCK_SESSION_STATEMENT_TIMEOUT_SECS` | 5 | Les instructions propres au verrou principal (l’inactivité en transaction y vaut le double ; DENIS cesse d’attendre 3 s plus tard) |

Quand DENIS cesse d’attendre un appel encore en file derrière d’autres sur sa connexion (un serveur bloqué), l’appel est retiré et ne s’exécute jamais ensuite (depuis la 4.6.2) : une erreur renvoyée pour lui signifie qu’il n’a pas été exécuté. Un appel déjà commencé est terminé par le délai d’instruction du serveur ; DENIS le signale comme une erreur, et il a peut-être quand même été écrit.

Les migrations de base au démarrage lèvent les limites d’instruction et de verrou pour leur propre transaction, car une migration peut être longue et peut attendre l’autre nœud.

### Pairs morts (4.4)

Les réglages ci-dessus font que DENIS remarque un serveur de base mort. L’inverse a besoin de l’aide du serveur : quand une machine DENIS perd son alimentation ou que son câble réseau est débranché, aucune réinitialisation TCP n’atteint la base, et le serveur garde les sessions de cette machine, et le verrou principal avec elles, jusqu’à son propre abandon TCP (environ deux heures avec les valeurs par défaut de Linux ; comportement documenté de PostgreSQL : `tcp_keepalives_idle = 0` signifie la valeur du système d’exploitation). Le secours ne peut pas prendre la relève pendant ce temps. Chaque session de DENIS règle donc aussi, juste après sa connexion, les jumeaux côté serveur des mêmes valeurs : `tcp_keepalives_idle`, `tcp_keepalives_interval` et `tcp_keepalives_count` (à partir des trois variables de keepalive ci-dessus), `tcp_user_timeout` (à partir de `DENIS_PG_TCP_USER_TIMEOUT_SECS`, en millisecondes) et `client_connection_check_interval` (5 s ; PostgreSQL 14 et plus récent). Avec les valeurs par défaut, le serveur abandonne la session d’une machine disparue au bout d’environ 25 s.

Un serveur ou un regroupeur qui refuse l’un de ces réglages n’arrête pas DENIS : ce réglage est ignoré et un avertissement le nomme dans le journal (« did not accept these session settings »), car un pair mort est alors remarqué plus tard. Une valeur `0` pour le délai utilisateur le désactive ainsi que le contrôle de connexion.

Deux règles de connexion de plus (4.4). Une session n’est acceptée que sur un serveur qui accepte les écritures (`target_session_attrs=read-write`) : après un basculement managé, un nom DNS qui mène encore à l’ancien serveur, désormais en lecture seule, est refusé au lieu d’être utilisé ; nommez `target_session_attrs` dans l’URL pour le changer. Et une connexion du pool que le serveur a fermée (un redémarrage, `pg_terminate_backend`, un proxy qui élimine les sessions inactives) est rouverte par son processus de travail : l’appel qui a rencontré la connexion morte échoue, la connexion est remplacée aussitôt, et une connexion inactive est contrôlée toutes les 15 secondes. La session du verrou principal est l’exception : elle n’est jamais rouverte, car sa mort est la perte du verrou.

Degré de certitude : **confirmé** contre PostgreSQL 16.15 dans un conteneur (`SHOW` de chaque réglage sur la session de verrou et sur la session du pool, un processus du pool tué qui est revenu, une session de verrou tuée restée morte). Le chiffre de 25 s est calculé à partir des réglages ; il n’a pas été mesuré avec une vraie coupure de courant sur deux machines.

## Ce qu’il advient de l’ancien principal

Le principal vérifie une fois par seconde qu’il détient toujours la direction. Chaque bonne réponse renouvelle un bail local de trois secondes. Si la réponse dit qu’un autre nœud dirige, est une erreur, ou n’arrive pas en environ 10 secondes (30 secondes quand `DENIS_PG_LOCK_SESSION_STATEMENT_TIMEOUT_SECS` vaut `0` ; les écritures d’un tel nœud sont pendant ce temps refusées par la base), le nœud abandonne le bail et s’arrête ; votre gestionnaire de services le relance en secours. Ce contrôle s’exécute sur son propre fil, à part du travail de la console et des tâches, un lien de base devenu muet ne peut donc pas le retarder. Une fois le bail expiré, `/api/health` ne répond plus `leader`, avant même que le processus soit sorti.

**Les horloges du bail (4.6.2).** Le bail est mesuré sur deux horloges du nœud, et il prend fin quand l’une ou l’autre le dit :

* une horloge qui ne recule jamais et continue de compter pendant que la machine est suspendue (`CLOCK_BOOTTIME` sous Linux, `CLOCK_MONOTONIC` sous macOS). Avant la 4.6.2, c’était une horloge qui s’arrête pendant le sommeil de la machine, un principal suspendu puis réveillé voyait donc son ancien bail comme valide pour le reste de ses trois secondes ;
* l’horloge murale. Une machine virtuelle mise en pause par son hôte ne voit bouger aucune des deux horloges pendant la pause (meilleure estimation : c’est ainsi que KVM et VMware présentent le temps à un invité en pause). Quand l’horloge murale est remise à l’heure à la reprise (synchronisation du temps de l’hyperviseur, chrony ou NTP), le bail a expiré aussitôt et le nœud n’envoie rien jusqu’à son prochain bon contrôle. Une horloge murale reculée n’allonge jamais le bail ; une horloge avancée met en pause les effets externes du nœud pendant au plus une seconde, jusqu’au contrôle suivant.

Chaque contrôle lit aussi l’horloge propre de la base (`clock_timestamp()`). Quand l’horloge de la base a avancé de plus que le bail (trois secondes) au-delà de ce que l’horloge du nœud a vu entre deux contrôles, le nœud est resté immobile pendant ce temps : le journal dit « this node stood still for about N s while the database's clock went on ». Le nœud reste principal dans ce cas, parce que personne n’a pris la relève (le contrôle a trouvé la même marque de principal). Ce qui reste : un nœud en pause dont l’horloge murale n’est pas remise à l’heure à la reprise peut encore agir pendant le reste de son bail (au plus trois secondes) jusqu’à son premier contrôle après la reprise ; ses écritures en base sont pendant ce temps refusées si un autre nœud a pris la relève. Testé avec des horloges déplacées par les tests ; une vraie machine virtuelle en pause n’a pas été mesurée avec cette version (scénario `s5b_paused_leader` du laboratoire).

Tout ce qui a un effet en dehors de la base contrôle le bail juste avant d’agir : l’envoi d’une notification (chaque canal et le webhook), le regroupement d’une alerte dans un incident et la notification à son sujet, l’export vers OpenObserve, le relais vers un MSP, et le déplacement de la position que chacun d’eux conserve. Un nœud dont le bail a expiré n’en fait aucun. Un nœud qui a perdu la direction peut donc encore envoyer quelque chose pendant au plus environ trois secondes après son dernier bon contrôle, même quand sa connexion à la base est morte en silence. Un nœud qui vient de prendre la relève attend quatre secondes avant d’envoyer ou de déplacer quoi que ce soit lui-même (la console et la réception des agents fonctionnent aussitôt), l’ancien principal s’est alors arrêté. Depuis la 4.4, la base refuse aussi les écritures de ce nœud dès qu’un autre nœud a pris la relève ([la barrière d’écriture](#la-barrière-décriture-44)).

## La livraison est au moins une fois, pas exactement une fois

Les notifications et les exports sont livrés **au moins une fois** :

* **Les messages des canaux passent par une file dans la base (4.4).** Un message y est écrit dans la même étape qui déplace la position du canal, et seul le principal envoie. Chaque envoi est noté après que le destinataire l’a accepté. Si le principal s’arrête entre les deux (un plantage, un bail perdu), le principal suivant trouve le message encore marqué comme en cours d’envoi, attend que la réservation soit périmée (deux minutes) et le renvoie **avec la même clé** (l’en-tête `Idempotency-Key` d’un webhook, un `Message-ID` de courriel fixe, l’étiquette Jira ou la ligne ServiceNow qui permet à un nouvel essai de retrouver le ticket). La note tardive de l’ancien principal disant qu’il a livré est refusée par la barrière de la base. Les exports (syslog, Elasticsearch, OpenObserve) conservent leur propre position dans la base et ne la déplacent qu’après que la cible a accepté le lot.
* Un nœud peut passer le contrôle du bail, perdre la direction un instant plus tard et terminer tout de même l’unique envoi qu’il avait commencé, pendant que le nouveau principal envoie la même alerte.
* **Les écritures en base sont protégées par une barrière depuis la 4.4** (voir [La barrière d’écriture](#la-barrière-décriture-44) ci-dessous) : une écriture d’un nœud qui n’est plus principal est refusée par la base elle-même et ne stocke rien. Ce qui reste au moins une fois, c’est tout ce qui quitte la base (un message déjà en route, un export déjà envoyé), car une base de données ne peut pas reprendre un message.

Là où un doublon compte, faites en sorte que le destinataire le tolère : le webhook générique porte l’identifiant de l’alerte, et chaque document exporté a un identifiant stable. Les alertes de plus de 24 heures ne sont jamais envoyées, ce qui limite l’âge d’un message répété. L’application automatique sur une paire ne s’exécute que sur le principal. La barrière protège le côté base d’un principal qui a perdu son bail au milieu d’une écriture, mais une action déjà envoyée à un commutateur, un pare-feu ou un autre appareil ne peut pas être rappelée, traitez donc [l’automatisation](enforcement.md#automatisation) sur une paire avec prudence tant que la haute disponibilité est Expérimentale. Depuis la 4.5.2 les connecteurs ASA, FMC, FDM, Check Point, UniFi et FortiGate, depuis la 4.5.3 Palo Alto, depuis la 4.6.0 MikroTik et RADIUS CoA, et depuis la 4.6.2 tous les autres connecteurs redemandent le bail juste avant le départ de chaque requête qui modifie quelque chose, également après une attente ou une répétition (une pause due à une limite de débit, une nouvelle connexion, l’attente entre deux tâches du fournisseur), de sorte qu’un nœud qui a perdu le bail n’envoie plus rien, levée comprise ; une requête déjà envoyée est relue par le nouveau principal. Depuis la 4.6.2, la même question interroge aussi l’arrêt d’urgence et la retenue de mise à jour pour une requête qui applique ou prolonge (jamais pour une levée). Ce que chaque connecteur compte comme une requête est dans [Application des mesures › Réponses actives](enforcement.md#réponses-actives). Les tests d’écriture d’un commutateur le demandent aussi avant chaque SET (depuis la 4.7.0).

## La barrière d’écriture (4.4)

**État : Expérimental.** Elle a tourné contre PostgreSQL 16 dans un conteneur de test, avec deux processus sur une machine. Elle n’a pas été essayée sur un PostgreSQL managé ou en cluster.

Avant la 4.4, seul le code qui envoie des choses demandait « suis-je toujours le principal » (le bail ci-dessus) ; la base acceptait une écriture de n’importe quelle connexion. Un principal dont seule la session de verrou avait été abandonnée, ou mis en pause un moment, pouvait encore terminer une écriture après la relève de l’autre nœud, et un curseur déplacé ou une ligne écrasée pouvaient suivre. Désormais :

* Chaque table de DENIS (une liste fixe d’environ quatre-vingts, la même dans le schéma principal, un schéma de locataire et le schéma de contrôle) a un déclencheur qui s’exécute une fois par instruction d’écriture et compare la **marque de principal** que porte la connexion avec celle de la base. La marque est le numéro d’élection plus un jeton aléatoire choisi à chaque relève. Le jeton compte quand la base elle-même est revenue en arrière (un réplica qui avait perdu son dernier commit a été promu) : le numéro peut alors se répéter, pas le jeton.
* Un nœud met sa marque sur chacune de ses connexions à la base quand il les ouvre, et de nouveau quand il en rouvre une. Une connexion sans marque ne peut pas écrire. La lecture n’est jamais refusée.
* Un nœud qui prend la relève attend que les transactions d’écriture ouvertes de l’ancien principal soient terminées (au plus environ deux minutes et demie ; la limite d’instruction de l’ancien principal est de deux minutes), puis enregistre sa marque. À partir de ce moment, chaque écriture avec l’ancienne marque est refusée : rien de ce que l’ancien principal écrit après la relève n’est stocké, et une écriture déjà en cours a fini avant que le nouveau principal lise quoi que ce soit.
* Une écriture refusée revient en `this node is not the HA leader`. Le bail de l’ancien principal est révoqué aussitôt et le processus sort sans attendre son prochain contrôle. Une requête web ou un rapport d’agent qui rencontre le refus reçoit HTTP `503` avec `Retry-After`, et non une erreur interne : un agent conserve le lot et le renvoie au nœud qui dirige désormais, et un lot répété n’est pas appliqué deux fois.

Ce que vous pouvez voir et ce qu’il faut faire :

* `denis user ...`, `denis secrets ...` et les autres outils en ligne de commande qui modifient une installation PostgreSQL prennent désormais d’abord le verrou principal. Tant qu’un nœud DENIS dirige, ils s’arrêtent avec « a DENIS node is running as the HA leader » : arrêtez d’abord DENIS sur les deux nœuds. Leurs écritures contournent la barrière à dessein, et le prochain démarrage du principal journalise que la base a été modifiée avec la barrière désactivée.
* Un opérateur qui doit modifier des données à la main dans `psql` tape d’abord `SET denis.fence_exempt = 'maintenance';` (aucune autre valeur n’est une exemption), et ne devrait le faire qu’avec DENIS arrêté. Sans cela, l’écriture est refusée avec SQLSTATE `DN001` et un message qui nomme ce réglage. Une sauvegarde de la page *Sauvegardes* d’une installation PostgreSQL (un fichier SQL simple) le règle elle-même avant ses lignes de réglages, elle peut donc être restaurée avec `psql -v ON_ERROR_STOP=1 --dbname=<empty database> < <file>` ; le fichier crée le schéma `public`, supprimez donc d’abord celui qu’une nouvelle base fournit (`DROP SCHEMA public;`). Confirmé sur PostgreSQL 16 (campagne de test 4.5.0). Depuis la 4.6.2, cette sauvegarde s’exécute sur une connexion à la base qui lui est propre, et la transaction qui détient son instantané est exemptée de la limite d’inactivité en transaction (`DENIS_PG_IDLE_IN_TRANSACTION_TIMEOUT_SECS`, 60 s) : auparavant, une sauvegarde dont le `pg_dump` prenait plus que cette limite (ou plus que la limite d’appel de 150 s) échouait à sa dernière étape et son fichier était supprimé. Une sauvegarde peut désormais prendre jusqu’à six heures. Confirmé sur PostgreSQL 16 dans un conteneur avec un export retenu par un verrou pendant plus d’une minute, puis restauré. Depuis la 4.7.0, chaque partie de cette sauvegarde a son propre temps : 5 minutes pour la connexion (son instantané et les lignes de réglages), six heures pour `pg_dump`, 10 minutes pour le nettoyage ensuite (le contrôle que l’export est complet, les lignes de réglages, l’écriture sur disque). `pg_dump` est arrêté alors que le temps du nettoyage reste disponible, et une sauvegarde en échec dit quelle partie a échoué ou a dépassé son temps (`backup stage: connection`, `backup stage: external command (pg_dump)` ou `backup stage: cleanup`) dans la réponse de la console et dans l’avis d’une sauvegarde planifiée. Le fichier lui-même est inchangé. Pas encore exécuté contre un vrai serveur : compilé, et les parties qui n’ont pas besoin de base testées.
* **Donnez à DENIS son propre schéma ou sa propre base.** La barrière n’est attachée qu’aux tables de DENIS, jamais à une table d’une autre application, mais DENIS suppose tout de même qu’il possède son schéma (il modifie ses tables à chaque mise à niveau). Ne partagez pas le schéma avec une autre application. Le rôle de base d’un locataire n’a aucun droit sur la table d’élection ni sur les notes des nœuds : la fonction du déclencheur s’exécute avec le rôle qui migre le schéma principal.
* La note du secours sur un démarrage refusé (un `secrets.key` différent) est conservée dans la table `ha_node_notes`, que la barrière ne couvre pas, car un secours ne doit pas écrire les autres tables.
* Le coût est un appel de déclencheur par instruction d’écriture. Mesuré sur PostgreSQL 16.15 dans un conteneur sur un ordinateur portable chargé : l’insertion d’une ligne a pris 663 µs sans le déclencheur et 670 µs avec (+1,0 %) ; un appel stocké qui insère, met à jour et valide a pris 2 988 µs et 2 969 µs (la différence est sous le bruit du vidage disque) ; une insertion de 50 lignes a pris 1 236 µs et 1 233 µs. Sur un vrai serveur les chiffres diffèrent ; le déclencheur lui-même ajoute quelques microsecondes par instruction.

## Mettre à niveau une paire vers la 4.7

La 4.7.0 ajoute le schéma V77 et scelle le secret client de l’authentification unique. Le principal applique V77 puis scelle le secret ; cette même transaction relève aussi le plancher de compatibilité, une base avec l’authentification unique ne peut donc pas être ouverte ensuite par la 4.6.x (sur PostgreSQL, un programme plus ancien refuse de toute façon tout numéro de schéma plus récent). Un secours n’écrit rien et ne lit le secret qu’une fois principal. Mettez d’abord à jour le principal, puis le secours ; ne démarrez jamais la 4.6.x sur un nœud une fois qu’un nœud 4.7 a démarré. Faites d’abord le `pg_dump` et conservez `secrets.key`, comme pour la 4.4 ci-dessous. Une liste de menaces mise à l’essai relève le plancher de la même façon ([Exploitation](operations.md#revenir-en-arrière-depuis-la-v76)). La 4.7.0 suit directement la 4.6.2, et la 4.6.2 sur PostgreSQL refuse tout schéma supérieur au sien (72), le retour vers elle est donc : arrêtez les deux nœuds, puis restaurez l’export fait avant la mise à jour. `denis secrets undo-v77 --database-url ...` ([Exploitation](operations.md#revenir-en-arrière-depuis-la-v77)) ne ramène la base qu’à la V76, que la 4.6.2 refuse toujours ; aller plus loin sans l’export signifie les étapes manuelles de « Revenir en arrière depuis la V76 » jusqu’à « Revenir en arrière depuis la V73 » sur chaque schéma.

## Mettre à niveau une paire vers la 4.4

La 4.4 change trois choses qu’un programme plus ancien ne peut pas lire. Lisez ceci avant de mettre à jour, et mettez d’abord à jour une paire de test.

* **Le schéma de la base** passe à la version 60 (58 : la barrière d’écriture ; 59 : la file de livraison ; 60 : la séparation d’une adresse matérielle). Un programme plus ancien le refuse (« newer than this build »).
* **Le format des secrets stockés** passe de `enc1:` à `enc2:` au premier démarrage du principal. C’est à sens unique : un programme plus ancien ne peut pas lire `enc2:` (détails et les deux façons de revenir : [Sécurité](security.md#mise-à-niveau-du-format-des-secrets-44)).
* **Les locataires** restent dans leurs fichiers SQLite jusqu’à ce que vous les déplaciez. Rien ne bouge de lui-même.

**1. Sauvegardez d’abord. C’est à vous de le faire ; DENIS ne le remplace pas.** La mise à jour garde aussi sa propre copie, mais faites la vôtre avant de commencer :

```
PGPASSWORD="$DENIS_DATABASE_PASSWORD" pg_dump --format=custom --file=denis-before-4.4.dump "$DENIS_DATABASE_URL"
sha256sum <data directory>/secrets.key     # the same value must come out on both nodes
denis secrets key-export --to /safe/place/denis-master-key.json   # a copy of the key under a passphrase, kept apart from the dump
```

Un export sans le `secrets.key` correspondant ne peut pas restituer les identifiants stockés, et la clé doit être conservée à part de l’export. Si des locataires vivent dans la base, cet export ne couvre tous les schémas que si le rôle de connexion est superutilisateur. Avec un rôle de connexion ordinaire, ajoutez `--schema=public --schema=denis_control` et exportez chaque locataire séparément : `pg_dump --role=denis_t_<id> --schema=t_<id>` (`-` dans l’identifiant devient `_` dans le rôle ; sans `--role`, un rôle de connexion ordinaire est refusé).

**2. Mettez à jour les deux nœuds** (ou suivez votre propre ordre progressif, mais n’exécutez jamais la 4.3 sur le second nœud une fois que le premier en 4.4 a déplacé les secrets). Le premier démarrage en 4.4 sur le principal applique le schéma et, en tant que principal, déplace les secrets en une seule transaction (tout ou rien ; s’il ne peut pas, il démarre dans l’ancien format et la page Santé dit pourquoi). `denis secrets migrate --dry-run --database-url ...` affiche les comptes à l’avance.

**3. Revenir en arrière.** Arrêtez d’abord DENIS sur les **deux** nœuds (ci-dessous). Puis, au choix :

* **Restaurez l’export** avec le `secrets.key` auquel il appartient, et démarrez l’ancienne version. C’est la voie simple, qui couvre ensemble le schéma et les secrets. Ou
* **Annulez les changements sur place**, dans cet ordre, puis démarrez l’ancienne version :

  ```
  denis secrets downgrade-envelope --database-url postgres://denis@db.example/denis   # enc2: back to enc1:, deletes the data key
  # schema 59 -> 58: the two statements of "Rolling back V59" in Operations
  denis db undo-v58 --database-url postgres://denis@db.example/denis                  # schema 58 -> 57
  ```

  (le mot de passe dans `DENIS_DATABASE_PASSWORD` ; ajoutez `--dry-run` à `downgrade-envelope` pour voir d’abord les comptes). Revenir en arrière sur la V59 à la main est décrit dans [Exploitation](operations.md#revenir-en-arrière-depuis-la-v59) : cela supprime les messages de livraison en attente et rien d’autre. `denis db undo-v58` est refusée tant qu’un nœud dirige et tant que la base est à la version 59.

`denis db undo-v58` supprime le déclencheur de chaque table, les fonctions `denis_fence()` et `denis_fence_attach()`, la table `ha_node_notes` et la colonne `ha_leader_epoch.token`, et remet la version du schéma à 57, en une seule transaction ; aucune donnée n’est touchée. Les mêmes étapes à la main :

```sql
DO $$ DECLARE t record; BEGIN
  FOR t IN SELECT tgrelid::regclass AS r FROM pg_trigger WHERE tgname = 'denis_fence' AND NOT tgisinternal
  LOOP EXECUTE format('DROP TRIGGER denis_fence ON %s', t.r); END LOOP; END $$;
DROP FUNCTION IF EXISTS public.denis_fence_attach();
DROP FUNCTION IF EXISTS public.denis_fence();
DROP TABLE IF EXISTS public.ha_node_notes;
ALTER TABLE public.ha_leader_epoch DROP COLUMN IF EXISTS token;
UPDATE schema_version SET version = 57 WHERE version = 58;
```

Le prochain démarrage de la 4.4 applique à nouveau les versions. Locataires déplacés vers PostgreSQL : les fichiers SQLite n’ont jamais été modifiés, revenir à SQLite consiste donc à « démarrer sans `--database-url` » (ce qui a été fait sur PostgreSQL depuis n’y figure pas ; voir ci-dessous).

### Arrêter les deux nœuds pour un outil en ligne de commande

Les outils qui modifient une installation PostgreSQL (`denis user ...`, `denis secrets ...`, `denis db undo-v58`, `denis tenant ...`, `denis operator ...`) prennent le verrou principal et sont refusés tant qu’un nœud dirige. Arrêtez d’abord le secours, puis le principal, vérifiez qu’aucun ne répond, exécutez l’outil, puis redémarrez le premier nœud puis le second :

```
# on each node (systemd; OpenRC: rc-service denis stop; Docker: docker stop <container>)
sudo systemctl stop denis
# check from anywhere: both must refuse the connection or time out
curl -sk --max-time 3 https://node-a:8443/api/health; curl -sk --max-time 3 https://node-b:8443/api/health
# run the tool on one node with its own --database-url and --data-dir, then:
sudo systemctl start denis     # on the node that was leader first, then on the other
```

Derrière un répartiteur de charge, l’adresse partagée est hors service entre les deux arrêts et le premier démarrage ; prévoyez-le à un moment calme. Les agents conservent leurs lots et les renvoient.

Ne lancez pas votre propre `pg_dump` de la base pendant que DENIS se met à jour : la mise à jour attend les verrous
que tient l’export, et l’export peut contenir l’état d’une mise à jour à moitié faite. Faites-le avant ou après.

## Le schéma de contrôle et les schémas des locataires sur PostgreSQL (4.4)

**État : Expérimental.** Les locataires sur PostgreSQL restent Expérimentaux tant qu’ils n’ont pas été mesurés avec 10, 50 et 100 locataires sur un cluster managé ; aucun de ces chiffres n’existe encore. Tout ici est testé contre PostgreSQL 16 dans un conteneur, avec deux processus DENIS sur une machine.

**Ce qui change pour une installation.** Rien, sauf si elle tourne avec `--database-url`. Avec lui, `denis run` garde le magasin de contrôle (locataires, noms d’hôtes de la console, opérateurs du MSP et clients distants, clés de liaison) dans le schéma `denis_control` et chaque locataire dans son propre schéma, le tout sur l’unique pool de connexions (`--pg-pool-size`, 8 par défaut, de 1 à 64 ; il ne grandit pas avec le nombre de locataires), et `control.db` et `tenants/<id>.db` ne sont pas lus. Les deux nœuds d’une paire exécutent alors les mêmes locataires : le principal charge chaque locataire, le nœud qui prend la relève les charge depuis les mêmes schémas. Un locataire dont le schéma manque ou dont les tables ne peuvent pas être mises à jour ne se charge pas et répond 503 ; chaque autre locataire démarre, et le journal nomme la raison.

**Y arriver à partir de locataires SQLite.** Arrêtez DENIS, puis exécutez `denis tenant move-to-postgres --database-url ...` (ajoutez d’abord `--dry-run` : il lit, signale les tables, les lignes et les problèmes, et ne change rien). Il copie `control.db` dans le schéma de contrôle et chaque `tenants/<id>.db` dans le schéma du locataire (créé et migré d’abord, puis rempli), une transaction par table, puis vérifie de nouveau chaque table : nombre de lignes et somme de contrôle sur toutes ses valeurs des deux côtés. Les secrets restent scellés exactement tels qu’ils sont stockés et aucune valeur n’est affichée. Les fichiers SQLite ne sont que lus. La commande peut être relancée après une interruption et continue avec les tables non terminées ; tant qu’elle n’a pas fini, `denis run` ne charge pas ce locataire (`tenant_move_unfinished`, 4.10.1) ; un locataire qui détient déjà des données propres sur PostgreSQL n’est pas écrasé sauf si vous ajoutez `--replace-target` (qui détruit ces données ; avec `--dry-run`, il liste ce qui serait supprimé). Un locataire dont le fichier n’est pas là arrête le déplacement ; ajoutez `--without-missing` quand il n’a jamais démarré, et il reçoit un schéma vide. `default` n’est pas déplacé : c’est la base propre de l’installation (`public`) et cette commande ne la touche pas.

* **`control.db` reste la source tant que la copie n’est pas vérifiée.** `denis run --database-url` refuse de démarrer tant qu’un `control.db` du répertoire de données contient des locataires, des comptes d’opérateur, des clients distants ou des clés MSP qui ne sont pas encore dans la base, avec la commande à exécuter. Après le déplacement, gardez les fichiers quelque temps ; une fois que vous vous fiez à PostgreSQL, renommez `control.db` (par exemple `control.db.moved`) pour qu’on ne puisse pas le prendre pour le fichier actif.
* **Retour en arrière.** Les fichiers SQLite n’ont jamais été modifiés : arrêtez DENIS, démarrez-le sans `--database-url` et il tourne à partir d’eux comme avant (tout ce qui a été fait sur PostgreSQL depuis n’y est pas). Pour supprimer ce qui a été copié : `denis tenant delete <id> --yes --leave-actions-in-force --database-url ...` supprime le schéma et le rôle d’un locataire (les actions copiées appartiennent au côté SQLite, qui les lève) ; `DROP SCHEMA denis_control CASCADE` supprime le schéma de contrôle. `denis tenant move-to-postgres --replace-target` recopie depuis le début.
* **Les outils en ligne de commande exigent DENIS arrêté sur les deux nœuds** quand `--database-url` est donné (`denis tenant add | delete | list | suspend | resume | limit | set-hosts`, `denis operator ...`, `denis secrets ...`) : ils prennent le verrou principal et écrivent avec la barrière désactivée, comme `denis user`, et sont refusés tant qu’un nœud dirige. Sur une installation SQLite, `denis tenant suspend` atteint un DENIS en marche en quelques secondes ; sur une installation PostgreSQL, il faut l’arrêter dans cette version. `denis msp` et `denis msp-link` ne fonctionnent pas encore sur une installation PostgreSQL et le disent. `denis tenant export` et `import` fonctionnent sur les locataires SQLite ; pour un locataire PostgreSQL, utilisez `pg_dump --role=denis_t_<id> -n t_<id>`.
* **Ce qui reste sur le disque de chaque nœud.** Les fichiers d’arrière-plan des locataires (les sauvegardes téléversées par leurs agents, sous `<data dir>/tenants/<id>/`) sont des fichiers, pas des lignes : après un basculement, le nouveau principal n’a pas ceux de l’ancien. Copiez vous-même ce dossier à un autre endroit.
* **La création d’un locataire** (`denis tenant add <id> --name ... --database-url ...`) crée son schéma et son rôle et crée aussitôt ses tables. Un rôle de connexion sans `CREATEROLE` est refusé avant que rien ne soit enregistré, avec le `ALTER ROLE ... CREATEROLE` exact à exécuter une fois en superutilisateur. Un rôle de connexion superutilisateur fonctionne, et la commande avertit que les locataires ne sont alors séparés que par le changement de schéma du programme.

**Le schéma de contrôle `denis_control`.** Les mêmes données que `control.db` (les locataires et leurs noms d’hôtes de console, les opérateurs du MSP avec leurs appartenances, sessions, seconds facteurs, codes de transfert, clients distants, clés de signature de liaison et réglages MSP), conservées dans le schéma `denis_control` de la base de l’installation, pour que les deux nœuds d’une paire voient les mêmes locataires et opérateurs. Il a sa propre petite série de versions (`C1`, `C2`, ...), distincte de la version du schéma des tables de données. Chaque table a la barrière d’écriture de la section précédente : un nœud qui n’est plus principal ne peut pas l’écrire.

* Le retirer : `DROP SCHEMA denis_control CASCADE;` supprime complètement le schéma et ne touche à rien d’autre. Le `control.db` local reste la source de vérité tant qu’une copie vers PostgreSQL n’a pas été faite et vérifiée ; conservez-le.
* Les valeurs scellées qu’il contient (les secrets d’authentification des opérateurs, les clés de liaison MSP) restent scellées sous la clé secrète de l’installation, jamais en clair. Après un changement de clé, les deux tables sont réécrites pour que les valeurs remplacées ne restent pas dans les fichiers des tables.
* Avant de mettre à niveau, faites la sauvegarde que demande la section précédente ; le nouveau schéma est créé au démarrage suivant.

**Un schéma et un rôle par locataire.** Un locataire `acme` vit dans le schéma `t_acme`, qui appartient au rôle de base `denis_t_acme`. `default` reste dans `public` (rien n’est déplacé). Le programme atteint chaque locataire par le même petit ensemble de connexions à la base (8 par défaut, partagées par tous les locataires, le nombre de connexions ne grandit donc pas avec le nombre de locataires). Avant chaque travail, la connexion bascule sur le schéma et le rôle du locataire ; le chemin de recherche d’une connexion de locataire ne liste que son propre schéma, une table manquante est donc une erreur et ne retombe jamais sur la table d’un autre locataire, et les instructions mises en cache d’une connexion sont abandonnées à chaque bascule.

* L’utilisateur de base de `--database-url` doit être un **rôle ordinaire avec `CREATEROLE`** (pas un superutilisateur). Il ne possède rien dans les schémas des locataires et est membre des rôles des locataires sans utiliser leurs droits tant qu’il ne bascule pas (PostgreSQL 16 : `WITH INHERIT FALSE`). Une session qui oublie de basculer, ou bascule sur un autre locataire, est alors refusée par la base (« permission denied »). Sur PostgreSQL antérieur à 16, l’utilisateur doit être `NOINHERIT` (`ALTER ROLE denis NOINHERIT`) ; la création d’un locataire est refusée avec cette commande exacte s’il ne l’est pas. Un superutilisateur ignore tout cela : cela fonctionne, mais les locataires ne sont séparés que par la bascule du programme, et le programme le dit.
* Un rôle appartient au **serveur** PostgreSQL entier, pas à une base. Deux bases DENIS sur un même serveur (une de
  test et une de production, par exemple) qui ont un locataire avec le même identifiant partagent son rôle : la
  création du second le dit, et la suppression d’un locataire supprime son schéma et garde le rôle tant que l’autre
  base l’utilise encore (4.10.1). Utilisez un serveur à part pour une installation de test, ou d’autres identifiants
  de locataire.
* Si l’utilisateur de base ne peut pas créer de rôles (certains services managés), la création d’un locataire est refusée avec un message clair. Il n’existe pas de mode plus faible qui le fasse quand même.
* Chaque schéma de locataire a sa propre copie des tables de données et son propre `schema_version`, et la barrière d’écriture sur chaque table. Le schéma principal (`public`) doit d’abord être à la version de schéma 58 ou plus récente : la fonction de la barrière, la table d’élection et les notes du secours n’existent qu’une fois, là.
* Sauvegardes : la sauvegarde d’un locataire est un `pg_dump --role=denis_t_acme --schema=t_acme`. La copie que DENIS fait avant une mise à jour contient `public` et le schéma de contrôle `denis_control` ; chaque schéma de locataire `t_<id>` appartenant à son rôle `denis_t_<id>` est une archive à part dans le dossier `<copy>.tenants` à côté d’elle (4.10.1 ; auparavant, ils étaient dans la copie elle-même, ce qui demande un superutilisateur). Les archives sont faites l’une après l’autre, deux locataires peuvent donc avoir quelques minutes d’écart ; chacune est cohérente en elle-même. Comment les restaurer : [Mises à jour](updates.md). Les schémas d’une autre application dans la même base n’y sont pas. La suppression d’un locataire supprime son schéma et son rôle pour de bon (les sauvegardes faites auparavant contiennent encore ses données).
* PgBouncer en mode transaction ne fonctionne pas avec DENIS (verrous et réglages de session) ; utilisez le regroupement par session ou une connexion directe.
* Les chiffres pour de nombreux locataires (10, 50, 100) n’ont pas été mesurés et aucun n’est promis.

<!-- source-sha256: d31e19ae69546cfa2e2d1d0455ffcdac483219bbba3dc474fb04edbd15f7aad4 -->
