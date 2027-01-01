# Multi-locataires : des clients séparés sur une seule installation

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/multi-tenancy.md) fait foi.*

Une installation qui n’ajoute jamais de locataire se comporte exactement comme avant — rien ci-dessous ne change quoi que ce soit tant que vous n’exécutez pas `denis tenant add`. Avec un locataire, DENIS donne à un deuxième (ou centième) client sa propre base de données, son détecteur, ses tâches de fond et sa console, servis par le même processus en cours, sans que rien d’un client soit accessible depuis un autre.

## Ajouter un locataire

```bash
denis tenant add acme --name "Acme"
denis tenant set-hosts acme acme.msp.example
```

`add` ne fait qu’enregistrer le locataire ; le prochain démarrage de `denis run` crée sa base (`<data dir>/tenants/acme.db`), démarre son moteur d’exécution et sa console, et crée son premier administrateur avec un mot de passe à usage unique — comme le fait le premier démarrage d’une installation. Le mot de passe est écrit dans `first-admin-password` du dossier de données propre au locataire (`<data dir>/tenants/acme/first-admin-password`, lisible par le seul compte de service ; le journal dit seulement où il se trouve), doit être changé à la première connexion sur le nom d’hôte du locataire, et le fichier est alors supprimé.
`set-hosts` lui donne le nom d’hôte sur lequel sa console répond (l’en-tête `Host` d’une requête choisit le locataire) ; ne passez aucun hôte pour les effacer, et un hôte déjà revendiqué par un autre locataire est refusé.
Un locataire ajouté pendant que DENIS tourne est servi après le redémarrage suivant.

Une fois ajouté, un locataire a son propre :

* base de données, détecteur et tâches de fond (capture, interrogation, alertes, sauvegardes) ;
* utilisateurs, personnalisation, réglages, intégrations, canaux de notification et journal d’audit ;
* jetons d’agent — délivrés dans la console de ce locataire, ou avec `denis agent-token issue --tenant acme`, et ne rapportant que dans ce locataire, par le même port de réception que tous les autres locataires.

Les **réglages pour toute l’installation** (mises à jour, redémarrage, TLS, interfaces de capture, la licence (une par installation : les appareils actifs de tous les locataires sont additionnés par rapport à elle, voir [Licence](licensing.md#les-locataires-à-lintérieur-dune-installation)), données KEV/GeoIP, authentification unique) sont refusés dans la console d’un locataire — elle répond « géré par l’opérateur de cette installation ». Le contrôle des ports (NAC) se configure par locataire.

Autres commandes : `denis tenant list`, `denis tenant suspend <id>` / `resume <id>` et `denis tenant limit <id> [key] [value]` (ci-dessous).

**Suspendre un locataire arrête tout, sans redémarrage.** Un `denis run` en cours remarque le changement en quelques secondes : les agents du locataire reçoivent `503`, sa console refuse les requêtes, et chacune de ses tâches de fond (canaux de notification, export SIEM, connecteurs de contrôle des ports, imports cloud et de scanners, sauvegardes, Autopilot et ses abonnés sur téléphone) est arrêtée. Deux tâches continuent de tourner, parce qu’une suspension arrête le travail nouveau et jamais la voie de retour : celle qui lève les actions d’application quand leur durée se termine, et celle qui compare le registre des actions avec les équipements. Un blocage posé pour une heure se termine toujours après l’heure pendant que le locataire est suspendu. À partir de la 4.6.2, la seconde ne fait que lire et lever tant que le locataire est suspendu (ou n’est plus dans le magasin de contrôle) : un blocage affaibli sur l’appareil n’est pas remis, et l’action dit pourquoi (*Ce locataire est suspendu*). Depuis la 4.10.1, cela vaut aussi quand DENIS est démarré pendant qu’un locataire est suspendu : le locataire est chargé avec seulement ces deux tâches en marche, et une reprise ne demande pas de redémarrage. Rien n’est supprimé, et les agents conservent leur file et l’envoient après une reprise. `resume` accepte de nouveau les agents aussitôt et démarre les tâches qui peuvent être reconstruites ; les quelques-unes qui possèdent quelque chose qui ne peut pas être reconstruit (tâches ponctuelles) restent arrêtées jusqu’au prochain redémarrage de DENIS.

### Limites et liste d’autorisation sortante (réglées par le MSP, pas par le locataire)

Les administrateurs d’un locataire ne peuvent pas les changer ; elles vivent dans le magasin de contrôle :

```bash
denis tenant limit acme                                  # show all, with their defaults
denis tenant limit acme ingest.agent_backup_quota_mb 5000
denis tenant limit acme egress.allow "10.20.0.0/16, siem.acme.example"
denis tenant limit acme ingest.agent_backup_quota_mb     # no value: back to the default
```

| Clé | Signification | Par défaut |
|---|---|---|
| `ingest.max_concurrent_applies` | Rapports d’agents appliqués (ou en attente du verrou d’application du locataire) à la fois. Au-delà, réponse `429` avec `Retry-After` ; les agents réessaient. Un agent en a au plus un (4.10.1). Lue au démarrage. | 4 (1-64) |
| `ingest.max_requests_per_minute` | Requêtes par minute pour un jeton d’agent (`429` au-delà). `0` = aucune limite. | 120 |
| `ingest.agent_backup_quota_mb` | Taille totale des sauvegardes que les agents de ce locataire peuvent téléverser (en comptant ce que libère l’élagage jusqu’au nombre à conserver). Au-delà, un téléversement reçoit `507` et Santé affiche un avertissement à ce locataire. `0` = aucune limite. Un seul téléversement reste plafonné à 500 Mio. | 20480 |
| `storage.own_backups_max` | Combien de sauvegardes propres le locataire peut avoir, à la main et planifiées ensemble, dans tous les emplacements (4.10.1). À la limite, une sauvegarde à la main est refusée (`507`, code `tenant_backup_limit`), et une planifiée prend la place de la plus ancienne planifiée (s’il n’y en a pas, elle est refusée et signalée comme sauvegarde échouée). Abaisser la limite ne supprime rien. Indépendamment d’elle, aucune sauvegarde n’est faite si elle laissait moins de 5 % du disque (au plus 5 Gio) libres. `0` = pas de limite. | 30 |
| `egress.allow` | Adresses, réseaux CIDR ou noms d’hôtes que les intégrations du locataire peuvent atteindre bien qu’ils soient privés (voir ci-dessous). | vide |

Les limites s’appliquent à un DENIS en marche en quelques secondes. Si le magasin de contrôle ne peut pas être lu un instant, le locataire conserve les limites et la liste d’autorisation qu’il avait (une erreur de lecture n’est jamais prise pour « rien de réglé »), une suspension ou une reprise est toujours appliquée, et Santé affiche *Limites du locataire depuis le magasin de contrôle* après trois consultations en échec de suite ; la consultation réussie suivante applique les valeurs actuelles. S’il ne peut pas être lu au démarrage de DENIS, le locataire démarre avec les valeurs par défaut intégrées et sans liste d’autorisation supplémentaire (l’état le plus restrictif qu’a le code ; rien n’est élargi) jusqu’à ce qu’il le puisse. Un téléversement est écrit en flux sur disque (jamais entièrement gardé en mémoire) et refusé dès qu’il dépasse le plafond ou le quota, sans laisser de fichier partiel.

### Ce à quoi les intégrations d’un locataire peuvent se connecter

Chaque locataire sauf `default` n’est pas digne de confiance avec la position réseau de l’hôte du MSP. Pour les webhooks et canaux de notification d’un locataire (y compris les serveurs de messagerie), l’export SIEM, les connecteurs de contrôle des ports (API HTTP et commutateurs SNMP), les imports cloud, CMDB et de scanners, les serveurs d’annuaire (LDAP) et les points d’accès d’IA, DENIS refuse de se connecter à : la boucle locale, le lien-local (y compris l’adresse de métadonnées cloud 169.254.169.254), l’adresse non spécifiée, les adresses de multidiffusion et de diffusion, **les adresses propres de l’hôte DENIS** et les plages privées (RFC 1918, 100.64.0.0/10, IPv6 unique-local fc00::/7), sauf si le MSP les autorise pour ce locataire avec `egress.allow`. Un nom d’hôte est résolu et **chaque** adresse à laquelle il se résout est vérifiée, au moment de la connexion et sur l’adresse réellement utilisée (un nom qui répond différemment la seconde fois ne peut pas atteindre une adresse refusée) ; un nom pointant en partie vers une adresse refusée est refusé en entier. Le locataire `default` est inchangé.

Les commutateurs et pare-feu d’un locataire se trouvent généralement dans le réseau privé du client : autorisez la plage du client (et rien de plus large) pour le locataire, par exemple `10.20.0.0/16`. Une cible inaccessible montre le refus dans le texte d’erreur propre au connecteur ou au canal.

## Faire entrer ou sortir un client

```bash
denis tenant export acme --to acme-2026-10-01.db
denis tenant import acme --from acme-2026-10-01.db --name "Acme"
```

`export` écrit la base d’un locataire comme une base DENIS autonome — sans danger pendant que DENIS est en marche, ouvrable avec `denis serve --db`, exécutable comme sa propre installation, ou importée ailleurs. `default` exporte la base propre de l’installation. `import` fait entrer une base autonome (le `denis.db` d’une installation, une sauvegarde, l’export d’une autre installation) comme nouveau locataire ; le fichier source n’est jamais modifié. Après un import, tout le monde se reconnecte (à partir de la 4.10.1) ; les comptes et les mots de passe sont tels qu’au moment où le fichier a été fait, passez-les donc en revue si l’un d’eux a été désactivé ou modifié depuis. Les agents d’un client importé ont besoin que leur jeton existant soit réécrit avec le préfixe du locataire (`dat_<id>_…` au lieu de `dat_…`) — les jetons sont stockés hachés, DENIS ne peut donc pas le faire à votre place.

**Retirer un locataire.** Arrêtez d’abord DENIS (la commande refuse pendant qu’il tourne). `denis tenant delete acme
--yes` retire l’enregistrement (noms d’hôtes de console, limites, appartenances des opérateurs) et renomme le fichier
de base du locataire en `acme.db.deleted` ; supprimez vous-même ce fichier quand vous êtes sûr. Sur une installation
PostgreSQL (`--database-url`, Expérimental), il supprime pour de bon le schéma et le rôle du locataire avec tout ce
qu’ils contiennent. `default` ne peut pas être supprimé. Depuis la 4.10.1, les dossiers du locataire (ses sauvegardes
et celles de ses agents, dans chaque emplacement de sauvegarde) sont aussi renommés, en `acme.deleted-<time>` ; un
emplacement dont le disque n’est pas là est nommé, et son nettoyage vous revient. La suppression est dans le journal
d’audit de l’installation (`tenant.delete` ; une qui a échoué à mi-chemin est `tenant.delete_failed`, 4.11.0).

Quand des actions d’application du locataire sont encore en vigueur sur ses équipements (blocages, quarantaines,
ports), DENIS ne les lève jamais une fois le locataire parti ; depuis la 4.10.1, la commande s’arrête donc et vous
demande de choisir :

* `denis tenant delete acme --yes --release-first` : la commande lève chaque action, relit l’appareil,
  recompte ce qui est en vigueur puis supprime le locataire. Si une action ne peut pas être levée (un appareil qui ne
  répond pas) ou si le compte n’est pas à zéro, rien n’est supprimé, et DENIS réessaie après son démarrage.
* `denis tenant delete acme --yes --leave-actions-in-force` : supprime le locataire et laisse pour de bon les actions
  sur les équipements ; vous les annulez là-bas à la main. Leur nombre est inscrit au journal d’audit.

Si un locataire ne figure plus dans la liste des locataires mais que son fichier de base (sur PostgreSQL : son schéma)
est toujours là, la commande ne peut pas compter ses actions et ne supprime rien. Vérifiez ses équipements, puis ajoutez
`--delete-uncounted` (4.10.1).

Vous pouvez aussi les lever d’abord dans la console du locataire. La levée a été testée avec des simulateurs, pas sur
du matériel réel par cette commande (elle emprunte la même voie que la levée d’une action à durée limitée).

**Réutiliser un identifiant (4.10.1).** `denis tenant add` et `denis tenant import` refusent un identifiant tant que
des fichiers d’un locataire antérieur portant cet identifiant sont là, et les nomment : un nouveau client ne voit
jamais les sauvegardes du précédent. Un DENIS en marche qui tient encore le locataire supprimé ne sert pas le nouveau
à partir de lui : la console du nouveau locataire répond `503 tenant_not_running` et ses agents reçoivent `503`
jusqu’au redémarrage de DENIS.

**Locataires dans PostgreSQL (Expérimental).** `denis tenant move-to-postgres --database-url ...` copie le magasin de contrôle et les fichiers SQLite des locataires dans la base d’une installation qui tourne avec `--database-url`, pour qu’une paire de nœuds puisse exécuter les mêmes locataires. Arrêtez d’abord DENIS ; `--dry-run` montre ce qui se passerait. Les fichiers SQLite restent intacts, chaque table est vérifiée ensuite, et la commande peut être relancée après une interruption. Voir [Haute disponibilité](high-availability.md#le-schéma-de-contrôle-et-les-schémas-des-locataires-sur-postgresql-44).

**Les secrets d’une autre installation ne sont pas repris.** Les secrets scellés (identifiants de connecteurs, webhooks et mots de passe de canaux, clés d’IA) ne peuvent être lus qu’avec la clé de l’installation qui les a scellés. À l’import, un secret que cette installation ne peut pas lire est retiré et listé comme « à ressaisir » (les Réglages montrent ce qui manque, le même avis qu’après la restauration d’une sauvegarde), et une entrée d’audit `tenant.secrets.reentry_required` les nomme. Cela n’arrête jamais l’import. Les secrets qui se déchiffrent (un export de cette même installation) sont conservés. À un démarrage ultérieur, rien n’est retiré à cause d’une mauvaise clé : quand la clé de données d’un locataire ne s’ouvre pas avec le `secrets.key` actuel, ou que ce fichier manque, le locataire n’est pas ouvert (503) et sa base reste telle quelle jusqu’au retour de la bonne clé (4.10.1).

**Une base sait à quel locataire elle appartient.** La base de chaque locataire porte son identifiant de locataire (marqué quand le locataire est créé ou importé ; les bases plus anciennes sont marquées à leur première ouverture). Un fichier placé dans l’emplacement d’un autre locataire (par exemple la restauration de `acme.db` sur `globex.db`) est refusé avec une erreur claire et ce locataire est écarté, 503, au lieu de servir les données du mauvais client.

## Comptes d’opérateurs MSP

Distinct des utilisateurs propres à chaque locataire, un **opérateur** est un technicien qui travaille sur plusieurs clients sans avoir d’identifiant séparé dans chacun :

```bash
denis operator add alex                  # prints a one-time password, shown once
denis operator grant alex acme editor    # role: viewer, editor or admin
denis operator revoke alex acme
denis operator disable alex              # ends their sessions; enable reverses it
denis operator reset-password alex
denis operator delete alex
```

Un opérateur se connecte à `/operator.html` sur la console propre de l’installation, voit les locataires qui lui ont été accordés et, pour chacun, le nombre d’appareils, les alertes ouvertes, les sites et le dernier rapport d’agent, et en ouvre un pour y travailler avec le rôle accordé. Un opérateur qui a un second facteur ne voit ces chiffres qu’après l’avoir prouvé dans cette session (4.10.1). Le journal d’audit de ce locataire l’enregistre comme `operator:<name>`, pas comme un de ses utilisateurs ; la politique de connexion propre au locataire (SSO, double authentification obligatoire) ne s’applique pas à lui, et il ne peut pas utiliser les pages de compte propres au locataire. L’accès est revérifié à chaque requête, une révocation ou une désactivation prend donc effet immédiatement, pas à la prochaine connexion.

**Les commandes fonctionnent pendant que DENIS tourne (4.9.0).** Les opérateurs, les clients MSP, les locataires, le domaine du portail et la clé de signature MSP sont conservés dans le magasin de contrôle, le fichier `control.db` du répertoire de données (avec `--database-url`, le schéma `denis_control`). DENIS crée le fichier à son premier démarrage, et chaque commande `denis operator`, `denis tenant` et `denis msp` écrit ce même fichier, le DENIS en marche voit donc le changement à sa prochaine requête : un opérateur ajouté et autorisé se connecte aussitôt, sans redémarrage (confirmé par un test qui démarre DENIS et ajoute l’opérateur ensuite). Donnez aux commandes le répertoire de données du DENIS en marche (`--data-dir` ou `DENIS_DATA_DIR` ; sans cela, `denis operator` et `denis tenant` utilisent le dossier courant, `denis msp` le dossier de `--db`) : pointée ailleurs, une commande écrit son propre `control.db` que le DENIS en marche ne lit jamais. Jusqu’à la 4.8, une installation qui n’avait pas de `control.db` au démarrage de DENIS tournait sur un magasin en mémoire, et un opérateur ajouté ensuite était refusé (`invalid_credentials`) jusqu’à un redémarrage. Rien n’est à déplacer pour la 4.9.0 : ce qu’une commande a écrit dans le fichier est lu au premier démarrage, et le magasin en mémoire était vide à chaque démarrage.

**Quand le fichier ne peut pas être créé** (un répertoire de données que DENIS n’a pas le droit d’écrire, ses permissions), DENIS démarre tout de même et la console fonctionne, mais chaque modification du magasin de contrôle est refusée au lieu d’être gardée en mémoire jusqu’au prochain redémarrage : les routes de l’administration MSP répondent `503` avec le code `control_store_not_durable`, et Santé affiche un avertissement avec le même code, le fichier et la raison. Donnez au service DENIS un accès en écriture à son répertoire de données et redémarrez DENIS. Un `control.db` qui est là mais ne peut pas être ouvert arrête le démarrage, comme auparavant.

**Le magasin de contrôle dans les sauvegardes (4.9.0).** Chaque sauvegarde de la base propre de l’installation sur SQLite porte un instantané de `control.db` (opérateurs et leurs seconds facteurs, clients distants, clés de signature de liaison, locataires et leurs noms d’hôtes, réglages MSP), pris de façon cohérente, les valeurs scellées restant scellées avec `secrets.key`, sans sessions ni codes de transfert. La sauvegarde d’un locataire, un export de locataire et la copie envoyée à un MSP avec `--backup-upstream` ne la portent jamais : la copie du MSP restaure la base seulement, et les opérateurs et les liaisons des clients reviennent de la sauvegarde locale propre à l’installation ; une sauvegarde importée comme locataire perd sa partie de contrôle. Quand le magasin de contrôle ne peut pas être pris, la sauvegarde de la base est tout de même faite, sans lui, et cela est dit dans la sauvegarde elle-même, le journal d’audit et Santé (`backup_without_control_part`). `denis restore <backup>` (DENIS arrêté, exécuté avec l’utilisateur du service) vérifie d’abord la sauvegarde et sa partie de contrôle, puis met les deux en place et conserve les fichiers qui étaient là en `*.before-restore-<time>` ; une sauvegarde faite avant la 4.9.0 restaure la base et laisse `control.db` tel quel. Ce qu’une restauration de la partie de contrôle ramène et retire (les opérateurs supprimés depuis reviennent, les clients appairés depuis doivent l’être à nouveau, les locataires créés depuis ne sont plus listés) et ce qui se passe avec la clé d’une autre installation (une application d’authentification d’opérateur qui ne s’ouvre pas refuse les codes jusqu’à `denis operator reset-factors <name>` ; une clé de liaison qui ne s’ouvre pas ne signe rien) est dans [Exploitation](operations.md#sauvegarde-et-restauration). Sur PostgreSQL, le magasin de contrôle est le schéma `denis_control` de la base : la sauvegarde de la console n’exporte que le schéma propre du magasin et ne le contient pas ; il est conservé par l’export d’avant une mise à jour et par la sauvegarde propre à la base (documenté ; pas exécuté sur un vrai serveur PostgreSQL).

**Second facteur (4.1).** Chaque opérateur peut enregistrer un second facteur sur la page des opérateurs : une application d’authentification (TOTP) ou une clé d’accès, enregistrée et retirée seulement avec le mot de passe (et une preuve fraîche une fois qu’un facteur existe). Il est exigé, et non facultatif, partout où un opérateur atteint un client à distance : ouvrir un client MSP et chaque requête ensuite nécessitent un facteur enregistré et une preuve dans la session en cours, et les requêtes dangereuses nécessitent une preuve des 10 dernières minutes. Modifier la liste des clients du MSP nécessite un facteur, une preuve fraîche et le mot de passe. Depuis la 4.7.0, un opérateur qui a un facteur enregistré le prouve aussi dans la session en cours avant de travailler dans un locataire de cette installation (y compris `default`). Depuis la 4.10.1, la page opérateur le demande juste après le mot de passe : jusqu’à la preuve, elle ne montre aucun client, aucun locataire ni aucun chiffre, et toute autre requête de cette session est refusée (code `stepup_required` sur les routes propres de la page opérateur, `operator_stepup_required` dans la console d’un locataire).

**L’exiger.** `denis operator require-factor on` demande un second facteur à chaque opérateur, aussi pour les
locataires de cette installation : celui qui n’en a pas ne peut que le configurer (`operator_second_factor_required`).
Une installation dont le premier opérateur est créé avec la 4.10.1 ou plus récente commence avec cette exigence
activée ; une installation existante reste telle quelle jusqu’à ce que vous l’activiez (la carte Techniciens le dit).
Tant qu’elle est désactivée, un opérateur sans facteur ouvre toujours un locataire de cette installation avec le seul
mot de passe ; faites donc enregistrer un facteur à chaque opérateur. `off` revient en arrière, et sans mot la
commande dit ce qui est réglé. Un facteur peut aussi être configuré et prouvé avec la gestion des clients à distance
désactivée ; il n’a besoin que de la clé secrète de l’installation. La configuration du premier facteur d’un opérateur
est annoncée sur chaque canal de notification, car jusque-là le mot de passe seul suffit pour la faire.

`denis operator reset-factors <name>` retire les facteurs d’un opérateur et, depuis la 4.10.1, le déconnecte partout.
Des codes faux verrouillent la session où ils ont été saisis, et 25 codes faux de toutes les sessions réunies
verrouillent les autres sessions de l’opérateur (avec une annonce : quelqu’un connaît peut-être le mot de passe),
jamais une session qui a déjà prouvé un facteur. Un opérateur garde au plus 20 sessions ; une connexion de plus met
fin à la plus ancienne. Ce que `denis operator` change depuis le shell figure dans le journal d’audit de
l’installation comme un changement fait dans la console (`msp.technician.*`, par `command line`). Les heures de preuve
ne sont gardées qu’en mémoire, un redémarrage ou un basculement demande donc une nouvelle preuve. Voir [gestion par un
MSP](msp-management.md).

## Ce que signifie l’isolation en pratique

Chaque route est vérifiée par rapport au locataire connecté : aucune réponse, export, sauvegarde, canal de notification ni alerte ne contient jamais les données d’un autre locataire, et une requête qui nomme les identifiants d’un autre locataire (un appareil, un agent, un utilisateur) est refusée comme s’il n’existait pas. Les données d’enrichissement pour toute l’installation (DNS inversé, GeoIP) sont partagées, à dessein, puisqu’elles décrivent l’Internet public et non un client.

## Limites connues

L’isolation des *données* est inscrite dans la structure (chaque locataire a sa propre base, ses utilisateurs, son détecteur, ses alertes et sa console, et une requête est vérifiée par rapport au locataire de son nom d’hôte). L’isolation de la *capacité* et de certains contrôles d’exploitation n’est pas complète. Prévoyez environ dix locataires de confiance par installation ; davantage fonctionne, mais ces limites commencent à compter.

* **Un locataire qui ne se charge pas n’arrête pas les autres.** Si la base d’un locataire ne peut pas être ouverte (par exemple elle est corrompue, elle est restée sur un schéma plus récent ou elle appartient à un autre locataire), DENIS le journalise, démarre tout le reste et répond 503 sur l’hôte de ce locataire jusqu’à ce que la cause soit corrigée et DENIS redémarré. Vérifiez le journal après chaque démarrage et après chaque mise à jour. La sauvegarde automatique faite avant une mise à jour couvre la base de **chaque** locataire, et un retour arrière automatique les restaure toutes (les fichiers plus récents sont conservés à côté), l’ancien programme ne rencontre donc jamais une base qu’il refuse.
* **Limiteurs partagés.** La porte de vérification des mots de passe (Argon2 ; au plus quatre vérifications à la fois,
  une place gardée pour les personnes déjà connectées) et le bridage des mauvais jetons d’agent (par adresse source)
  sont partagés, une tempête de connexions ou de devinettes de jetons d’un locataire peut donc ralentir ou verrouiller
  un autre. La réception des agents elle-même a, par locataire, des verrous d’application, une concurrence, un débit
  de requêtes et un quota de sauvegarde (ci-dessus).
* **Une clé maîtresse pour toute l’installation, une clé de données par locataire (4.4).** Les secrets scellés de chaque locataire sont chiffrés avec une clé de données de ce locataire, qu’ouvre l’unique clé de l’installation (`secrets.key`), quiconque détient cette clé et la base peut donc toujours lire les secrets de chaque locataire. Un texte chiffré copié de la base d’un locataire dans celle d’un autre ne s’ouvre pas (le locataire fait partie de ce qui est authentifié). La clé de données peut être changée par locataire et la clé maîtresse sur demande ([Gestion des clés](key-management.md)). Les installations qui n’ont pas encore démarré la 4.4 ont toujours l’unique clé pour tous ; le premier démarrage de la 4.4 les déplace ([Sécurité](security.md#mise-à-niveau-du-format-des-secrets-44)). Un locataire importé d’une **autre installation** apporte des secrets scellés sous la clé de cette installation : les identifiants de connecteurs sont retirés et listés pour être ressaisis, et les applications d’authentification (qui ne sont jamais retirées : cela désactiverait la seconde étape) ne s’ouvrent pas ici, les codes de ces personnes sont donc refusés. L’avis d’audit de l’import (`tenant.secrets.reentry_required`) liste les deux ; réinitialisez chaque application d’authentification listée (*Utilisateurs*, ou `denis user reset-mfa`) pour que la personne la configure à nouveau.
* **L’usage du disque n’est borné qu’en partie.** Les sauvegardes d’agents ont un quota d’octets par locataire, les sauvegardes propres d’un locataire sont limitées en nombre, et aucune sauvegarde n’est faite si elle laissait moins de 5 % du disque (au plus 5 Gio) libres ; la croissance des données propres d’un locataire est limitée par ses réglages de conservation, pas par un plafond de taille, un seul locataire peut donc toujours remplir le disque pour tous.
* **Un nouveau locataire nécessite un redémarrage** pour démarrer ses tâches et sa console (les locataires sont chargés au démarrage de DENIS). `denis tenant delete` retire un locataire (ci-dessus).
* **Données d’enrichissement partagées.** Les recherches DNS inversées et GeoIP sont pour toute l’installation, à dessein.
* **Aucun lien vers la console d’un locataire dans les courriels.** `--public-url` est l’adresse du locataire `default`. Les courriels de rapports planifiés d’un locataire et les avis d’application automatique ne portent aucun lien vers la console ; l’avis dit à la place où trouver l’action.
* **La haute disponibilité avec des locataires est Expérimentale (4.4).** Avec `--database-url`, les locataires vivent dans la base (un schéma et un rôle de base chacun) et les deux nœuds d’une paire les exécutent ; les locataires encore dans des fichiers SQLite sont refusés au démarrage tant que `denis tenant move-to-postgres` ne les a pas copiés. Pas encore mesurée avec de nombreux locataires. Voir [Haute disponibilité](high-availability.md#le-schéma-de-contrôle-et-les-schémas-des-locataires-sur-postgresql-44).
* **Un nom de boucle locale venu d’ailleurs n’atteint aucun locataire** (4.10.1) : avec des locataires, une requête
  dont le `Host` est `localhost` ou une adresse de boucle locale n’appartient au locataire par défaut que si elle
  vient de l’ordinateur lui-même (ou si DENIS n’écoute que sur la boucle locale). Derrière un port de conteneur
  publié, la requête vient du réseau du conteneur et reçoit une 404 qui le dit : démarrez DENIS avec `--allowed-host
  localhost` (`DENIS_ALLOWED_HOSTS`), et publiez le port sur `127.0.0.1` uniquement.
* **Les comptes créés par un technicien restent** (4.10.1) : un compte que le technicien d’un opérateur a créé dans la
  console d’un locataire ne prend pas fin quand le technicien part. La page Utilisateurs le signale (« créé par un
  technicien qui est parti ») ; l’administrateur du locataire décide. Les comptes créés avant la 4.10.1 n’ont pas de
  marque (le journal d’audit nomme leur auteur).
* **Les proxys inverses doivent transmettre le nom d’hôte** (`proxy_set_header Host $host;`). Un proxy qui réécrit l’hôte en `127.0.0.1` envoie le trafic de chaque locataire à la console par défaut, où les identifiants ne correspondent pas (cela échoue en position fermée, mais personne ne peut se connecter).

## Pas encore construit

* Authentification unique et clés d’accès dans la console propre d’un locataire.
* La console d’un locataire affiche les contrôles pour toute l’installation comme « géré par l’opérateur de cette installation » au lieu de les masquer purement et simplement.

* Les locataires sur PostgreSQL sont construits mais **Expérimentaux** (4.4) : voir la limite ci-dessus. Pas fait : la mesure avec 10, 50 et 100 locataires et une campagne sur un service PostgreSQL managé. Aucun nombre de locataires par serveur n’est promis sur PostgreSQL.

## Détails provenant de la console

Explications qui étaient auparavant imprimées sur les écrans de la console. La console en affiche une version courte derrière le petit bouton (i) après le libellé qu’il explique ; « Plus dans la documentation » y mène ici.

* Une ligne par site (nombre d’appareils, alertes ouvertes, dernier rapport). Utile dès que vous gérez plus de deux ou trois sites — un MSP avec plusieurs clients, ou une entreprise avec plusieurs succursales.
* Combien de sauvegardes téléversées de chaque client cette installation conserve : d’abord la plus récente de chaque jour, puis d’autres (4.10.1) ; ce qui dépasse le nombre est supprimé automatiquement. Pertinent seulement quand des clients envoient des sauvegardes ici.

<!-- source-sha256: 06dc3c4fe1def62abd29c6267f03325951e8c8cb79858a37d12a60e282a145be -->
