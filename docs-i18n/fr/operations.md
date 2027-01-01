# Exploitation : sauvegarde, données de démonstration, supervision, mises à niveau

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/operations.md) fait foi.*

## Sauvegarde et restauration

**Dans la console** (*Réglages → Données → Sauvegardes*, administrateurs) : DENIS sauvegarde sa propre base **chaque jour** et garde les 7 plus récentes (modifiez ou désactivez la planification dans la carte *Planification des sauvegardes* en dessous, gardez-en jusqu’à 60). *Sauvegarder maintenant* en fait une à la main ; chaque sauvegarde peut être **téléchargée** ou supprimée. Elles sont écrites dans le dossier `backups` à côté de la base (`/var/lib/denis/backups/` pour la disposition de l’installateur), nommées `denis-auto-…`, `denis-manual-…` ; les copies faites avant une mise à jour (`denis-before-…`) sont listées aussi, mais c’est le programme de mise à jour qui s’en occupe. Seules les sauvegardes planifiées sont jamais retirées automatiquement. DENIS refuse de faire une sauvegarde quand le disque ne pourrait pas la contenir, et la page Santé avertit quand la plus récente est trop ancienne. Une sauvegarde sur le même disque ne survit pas au disque : récupérez-en quelques copies ailleurs, ou laissez DENIS écrire ses sauvegardes sur un autre disque de l’ordinateur ([ci-dessous](#sauvegardes-sur-un-autre-disque-4100-expérimental)). Une sauvegarde est écrite sous un nom temporaire qui lui est propre (`….partial`) et ne reçoit son vrai nom qu’une fois complète et une fois les secrets d’intégration retirés ; deux sauvegardes lancées dans la même seconde (deux clics, ou un clic et la planification) ont chacune leur propre fichier (la seconde nommée `…-2.db`), et une sauvegarde ne remplace jamais un fichier déjà présent. Si le dossier ne peut pas être écrit sur disque juste après qu’une sauvegarde a été nommée, la sauvegarde est gardée et marquée comme non confirmée sur disque : pour une sauvegarde faite avec **Sauvegarder maintenant**, la console dit qu’elle peut manquer après une coupure de courant (vérifiez la liste après le démarrage suivant) ; une sauvegarde planifiée n’écrit qu’un avertissement dans le journal (aucun message dans la console, aucune ligne dans Santé). Si elle échoue en cours de route (le disque se remplit, par exemple), le fichier inachevé est supprimé, et un fichier laissé par un plantage ou une coupure de courant n’est jamais listé, jamais compté comme la dernière sauvegarde planifiée, jamais envoyé à un MSP, et est supprimé par la tâche de sauvegarde à son démarrage suivant (avec le fichier journal que SQLite peut laisser à côté). La liste ne propose jamais une copie partielle à restaurer. Un fichier de base endommagé au démarrage est signalé avec son chemin.

**Qui peut lire les copies (4.10.0).** Sous Linux et macOS, chaque copie que DENIS fait d’une base dans le dossier `backups` est créée lisible et modifiable par le seul utilisateur DENIS (mode `0600`), de même que les copies mises en place par un import de locataire et par le retour arrière automatique d’une mise à jour. Le dossier `backups` et les dossiers qu’il contient sont créés avec le mode `0700`, et chaque démarrage remet à `0700` un dossier `backups` existant, `backups/tenants` et ses dossiers, ainsi que le dossier `backups` de chaque locataire. Un dossier qu’il ne peut pas modifier (un lien vers un autre endroit, un autre propriétaire, un système de fichiers sans modes) est nommé dans le journal et le démarrage continue. Une tâche d’un autre utilisateur qui récupère les sauvegardes doit s’exécuter en tant qu’utilisateur DENIS ou root.

**Sauvegardes chiffrées (4.11.0).** Sous *Réglages → Données → Planification des sauvegardes*, un administrateur peut
définir une phrase secrète (au moins 12 caractères, avec le mot de passe de l’administrateur). D’ici là, c’est
désactivé. Avec elle :

* Chaque nouvelle sauvegarde, planifiée ou manuelle, est chiffrée (AES-256-GCM) et nommée `denis-….denisbk`. DENIS
  relit le fichier terminé avant qu’il compte comme sauvegarde. Les anciennes sauvegardes en clair restent telles
  quelles ; supprimez-les quand vous n’en avez plus besoin.
* **Cette installation ouvre ses propres sauvegardes sans la phrase secrète** : la clé est gardée dans la base de
  données, scellée avec `secrets.key`. **Tout autre ordinateur a besoin de la phrase secrète.** DENIS ne la conserve
  pas, et personne ne peut la retrouver : notez-la et gardez-la à l’écart des sauvegardes. Une nouvelle phrase vaut
  pour les nouvelles sauvegardes ; les anciennes gardent celle avec laquelle elles ont été faites.
* **Restaurer :** `denis restore denis-….denisbk` comme ci-dessous. La phrase secrète est demandée quand la clé n’est
  pas sur cet ordinateur. Avec le `secrets.key` de cette installation en place, le chiffrement continue ensuite de
  lui-même, avec la phrase qui valait ici avant la restauration ; la phrase d’un fichier plus ancien n’ouvre que ce
  fichier. Restaurer une sauvegarde en clair d’avant le chiffrement ne le désactive pas.
* **Quand la clé manque** (parce que la copie en clair d’une base a été mise en place à la main, par exemple), DENIS
  ne fait **aucune sauvegarde** et le dit sur la page Santé (`backup_key_missing`) jusqu’à ce que vous définissiez à
  nouveau une phrase secrète ou désactiviez le chiffrement. Il ne se rabat jamais sur une sauvegarde en clair.
* **La copie envoyée à un MSP** (`--backup-upstream`) part chiffrée elle aussi : le MSP peut la garder et la rendre,
  mais pas la lire. Le MSP a besoin de DENIS 4.11.0 ou plus récent ; un plus ancien refuse le fichier et DENIS
  n’envoie rien en clair à la place.
* **Non chiffrées :** les copies que DENIS fait avant une mise à jour (`denis-before-…`, le chemin du retour doit
  fonctionner sans personne), et `denis backup` en ligne de commande.
* **Revenir à la 4.10** met fin au chiffrement : cette version fait des sauvegardes en clair et en envoie en clair à
  un MSP. Désactivez d’abord la planification et l’envoi, si cela compte. DENIS avant la 4.11.0 ne liste ni ne
  restaure un fichier `.denisbk`. `denis backup-decrypt FILE.denisbk OUT.db` écrit une copie en clair ; traitez-la
  comme la base de données.
* Une sauvegarde chiffrée demande, pendant sa création, la place d’une copie supplémentaire de la base de données.

**Les lignes de connexion ne font pas partie d’une sauvegarde (4.9.0).** Chaque sauvegarde, planifiée ou manuelle, laisse de côté les lignes des [lignes de connexion](#lignes-de-connexion) (`connection_lines`) et l’enregistrement de celles perdues (`connection_line_loss`) ; les tables elles-mêmes s’y trouvent. Une base restaurée a donc des lignes de connexion vides et recommence à les enregistrer à partir de ce point ; toutes les autres lignes (appareils, alertes, relations, noms, réglages) sont dans la sauvegarde comme avant, et l’avis d’une base restaurée le dit. Sur SQLite, la copie est construite table par table à partir d’un seul instantané de la base (comme le fait le `VACUUM` de SQLite), et les lignes des deux tables ne sont jamais lues ni écrites, le fichier n’en contient donc aucune et elles ne prennent pas de place pendant que la sauvegarde est faite ; sur PostgreSQL, `pg_dump` est exécuté avec `--exclude-table-data` pour les deux tables. Une sauvegarde a besoin de deux fois la taille de la base **sans** ses lignes de connexion, libre sur le disque de la sauvegarde (la copie, puis son compactage une fois les secrets retirés) ; des lignes à leur limite d’espace ne font pas refuser une sauvegarde.

**Une sauvegarde pendant que DENIS continue d’enregistrer (SQLite, depuis la 4.5.4).** La copie est lue sur une connexion à la base qui lui est propre, de sorte que la capture, la détection et la console continuent d’écrire pendant qu’elle s’exécute ; avant la 4.5.4, chaque écriture attendait toute la copie (mesuré à 374 Mio : la plus longue écriture de 2,7 à 8,5 s). Ce que cela coûte à la place : le journal d’écriture anticipée de la base (le fichier `denis.db-wal` à côté) ne peut pas être reversé dans la base avant la fin de la copie, il grossit donc de ce qui est écrit entre-temps et a besoin de cette place sur le disque ; les écritures suivant la copie le reversent, et le fichier est ramené à 32 Mio. La page Santé nomme une copie qui a pris 10 minutes ou plus ou a laissé un journal de 1 Gio ou plus, et un journal qui fait 1 Gio ou plus en ce moment. Une sauvegarde planifiée qui échoue (le disque se remplit pendant la copie, par exemple) ne retire rien : les anciennes sauvegardes ne sont élaguées qu’après qu’une nouvelle est complète, de sorte que la dernière bonne sauvegarde reste, quel que soit le nombre d’échecs.

En ligne de commande :

```bash
sudo -u denis denis backup /safe/place/denis-2026-09-21.db --db /var/lib/denis/denis.db   # a verified copy, made while DENIS keeps running
```

* La copie est cohérente (un instantané), son **intégrité est vérifiée** avant que la commande annonce un succès, et elle n’est lisible que par son propriétaire. Elle contient des hachages de mots de passe et des secrets de notification : stockez-la comme un secret. Depuis la 4.9.0, elle porte aussi le stockage de contrôle quand `control.db` est dans le dossier de `--db` (voir plus bas).
* La commande refuse d’écraser un fichier existant.
* Sur un serveur configuré par l’installateur, il s’exécute sous l’utilisateur `denis`, qui doit donc être autorisé à écrire dans le dossier.
* Planifiez-la, par exemple avec une tâche cron nocturne de l’utilisateur `denis` (`sudo crontab -u denis -e`) ou une minuterie systemd :

```bash
0 2 * * *  /usr/local/bin/denis backup /backups/denis-$(date +\%F).db --db /var/lib/denis/denis.db && find /backups -name 'denis-*.db' -mtime +14 -delete
```

**Avec plusieurs locataires** ([Multi-location](multi-tenancy.md)) : la sauvegarde de la console, `denis backup` et la sauvegarde de mise à jour couvrent chacune une base. La sauvegarde automatique avant une mise à jour (et son retour arrière automatique) couvre aussi **toutes** les bases des locataires sous `tenants/`, gardées dans `backups/tenants/<id>/`. Pour sauvegarder un locataire à la main, utilisez `denis tenant export <id> --to <file>`. La base d’un locataire est estampillée avec son identifiant de locataire : restaurer le fichier d’un locataire dans l’emplacement d’un autre est refusé au démarrage (ce locataire répond 503 et le journal dit pourquoi), et importer un fichier comme locataire le réestampille. Les secrets scellés avec la clé d’une autre installation sont abandonnés à l’import et à saisir de nouveau.

**Le stockage de contrôle fait partie d’une sauvegarde (4.9.0).** `control.db` dans le dossier de données contient les opérateurs du MSP et leurs seconds facteurs, les clients distants du MSP et sa clé de signature de liaison, les locataires et leurs noms d’hôte, et les réglages MSP ([Multi-location](multi-tenancy.md)). Jusqu’à la 4.8, aucune sauvegarde ne le contenait : après un disque perdu, chaque client devait s’appairer de nouveau et chaque opérateur être recréé. Chaque sauvegarde de la base propre de l’installation sur SQLite qui reste sur cette machine (planifiée, *Sauvegarder maintenant* et `denis backup`) en porte désormais un instantané, à l’intérieur du fichier de sauvegarde (un téléchargement reste donc un seul fichier) :

* Il est pris comme la copie de la base (`VACUUM INTO`, un instantané cohérent pendant que DENIS continue de fonctionner, jamais une copie du fichier vivant) et vérifié (`integrity_check`), avec un SHA-256 qu’une restauration contrôle.
* Les mêmes règles que pour la copie de la base elle-même, jamais plus faibles : les applications d’authentification des opérateurs et la clé de signature de liaison restent **scellées avec le `secrets.key` de cette installation**, qui n’est dans aucune sauvegarde (exactement comme les applications d’authentification des comptes de la base) ; les sessions de connexion des opérateurs et les codes de passage à usage unique du portail sont laissés de côté, et la copie est compactée pour que les lignes retirées ne restent pas dans les pages libres. Les hachages de mots de passe des opérateurs y sont, comme ceux des utilisateurs dans la partie base : stockez une sauvegarde comme un secret.
* **Seule une personne disposant d’un compte de cette console peut télécharger une telle sauvegarde** (4.10.1) : un technicien MSP qui travaille
  dans la console propre de l’installation est refusé (`msp_admin_person_only`), parce que les empreintes des mots de passe des autres techniciens s’y trouvent.
  Sur PostgreSQL, il en va de même pour les copies faites avant une mise à jour.
* **La copie envoyée à un MSP avec `--backup-upstream` ne le contient jamais.** Avant que la sauvegarde la plus récente soit poussée, DENIS en prend une copie sans la partie de contrôle et compacte cette copie (`secure_delete`, `VACUUM`), de sorte qu’aucun opérateur, aucun hachage de mot de passe, aucune valeur scellée et aucune liaison client ne se trouve dans les octets qui partent, pas même dans une page libre ; la sauvegarde locale garde sa partie. Une restauration de la copie du MSP ne ramène que la base et laisse `control.db` tel quel : restaurez les opérateurs et les liaisons clients à partir de votre propre sauvegarde locale.
* La sauvegarde d’un locataire, un export de locataire (`denis tenant export`) et le paquet de support ne le contiennent jamais ; la sauvegarde d’une installation importée comme locataire (`denis tenant import`) perd sa partie de contrôle à l’entrée. La copie prise avant une mise à jour (`denis-before-…`) ne le contient pas non plus : c’est la copie de retour arrière d’un seul fichier de base, et un retour arrière automatique ne remet jamais `control.db` (un DENIS plus ancien ouvre un `control.db` plus récent).
* Une sauvegarde a aussi besoin de place pour lui : deux fois la base sans ses lignes de connexion **plus deux fois** le stockage de contrôle.
* **Un stockage de contrôle qui ne peut pas être pris n’arrête pas la sauvegarde de la base.** Quand l’instantané échoue (`control.db` endommagé, illisible, occupé plus de 10 secondes, ou plus grand que les 256 Mio qu’une restauration lit), la sauvegarde est faite sans la partie de contrôle, et ce n’est jamais silencieux : le fichier de sauvegarde l’enregistre (avec la raison), la réponse de *Sauvegarder maintenant* porte `control_part: "missing"`, `denis backup` le dit, le journal d’audit a `backup.control_part_missing` avec le nom de la sauvegarde et la raison, et Santé affiche l’avertissement `backup_without_control_part` jusqu’à ce qu’une sauvegarde porte à nouveau le stockage de contrôle. Une restauration d’une telle sauvegarde restaure la base, laisse `control.db` tel quel et dit pourquoi la partie manque.
* **PostgreSQL :** les données de contrôle sont le schéma `denis_control` dans la base elle-même, rien n’est donc ajouté à un fichier de sauvegarde. La copie prise avant une mise à jour exporte `denis_control` avec tout le reste ; la sauvegarde de la console (et donc la copie envoyée avec `--backup-upstream`) n’exporte que le schéma propre du stockage, **`denis_control` n’y est donc pas** : sur PostgreSQL, les données de contrôle sont conservées par l’export avant une mise à jour et par la propre sauvegarde de la base (par exemple celle du service managé). Depuis la 4.10.1, la sauvegarde de la console d’une installation PostgreSQL n’est plus du tout envoyée à un MSP, voir [Déploiement](deployment.md#msp--garder-une-copie-des-sauvegardes-dun-client). Ceci est documenté, pas modifié en 4.9.0, et la sauvegarde de `denis_control` sur PostgreSQL n’a pas été exécutée sur un vrai serveur PostgreSQL.

**Restaurez avec `denis restore` (4.9.0)**, DENIS arrêté. Exécutez-le en tant qu’utilisateur sous lequel le service s’exécute : pour l’installation empaquetée (le service s’exécute en tant que `denis`) :

```bash
sudo systemctl stop denis
sudo -u denis denis restore /var/lib/denis/backups/denis-manual-20261216T020000Z.db --db /var/lib/denis/denis.db
```

(Alpine avec OpenRC : `rc-service denis stop`, puis `su -s /bin/sh denis -c 'denis restore … --db /var/lib/denis/denis.db'`.) Le fichier de sauvegarde doit être lisible par cet utilisateur (copiez-en un d’ailleurs dans `/var/lib/denis/backups/` et faites `chown denis:`).

* **L’utilisateur.** Exécutée par root (ou un autre utilisateur) sur des données appartenant à l’utilisateur du service, la restauration est refusée avant que quoi que ce soit soit touché (`restore_wrong_user`), avec la commande à exécuter à la place : les fichiers qu’elle mettrait en place appartiendraient à root, lisibles par root seul, et le service ne pourrait pas les ouvrir. Un refus `run_lock_invalid` (un fichier de verrou d’un autre utilisateur, ou que d’autres peuvent lire) a généralement la même cause : exécutez la commande en tant qu’utilisateur du service, ne supprimez pas le fichier de verrou.
* **Le dossier de données.** La restauration utilise le même dossier de données que `denis run` : `--data-dir`, sinon `DENIS_DATA_DIR`, sinon le dossier de la base. Si le service tire son dossier de données de `/etc/denis/env` (`DENIS_DATA_DIR`) ou de sa ligne de commande, donnez le même dossier avec `--data-dir` (ce fichier n’est pas lu par un shell). Quand le dossier n’est tiré que du dossier de la base et ne contient ni `control.db` ni `secrets.key` à côté d’une base existante, ce n’est pas le dossier qu’utilise le service, et la restauration s’arrête (`restore_data_dir_unsure`) : nommez-le avec `--data-dir`.
* **PostgreSQL.** Avec `DENIS_DATABASE_URL` défini, la restauration est refusée (`restore_postgres`) : une installation PostgreSQL se restaure avec `pg_restore --clean` (comme dans [Mises à jour](updates.md)), et un `control.db` SQLite écrit dans son dossier de données arrêterait le démarrage suivant. Sans cette variable, la commande ne peut pas reconnaître le dossier de données d’une installation PostgreSQL : ne l’exécutez pas là.
* Refusée tant qu’un DENIS fonctionne sur ces données (`already_running`). Elle tient le verrou d’exécution jusqu’à la fin, de sorte qu’aucun ne démarre entre-temps.
* Tout est vérifié **avant que quoi que ce soit soit remplacé** : un fichier SQLite (`backup_unreadable`), aucune vue, aucun déclencheur, aucune table virtuelle ni colonne calculée qui ne soit pas de DENIS (`backup_schema_unknown`, depuis la 4.10.1), `integrity_check` (`backup_damaged`), une base DENIS (`backup_not_denis`) d’un schéma que cette version connaît (`backup_too_new`), la base propre de l’installation et non celle d’un locataire (`backup_of_a_tenant` : importez-la avec `denis tenant import`) ; et la partie de contrôle : sa somme de contrôle, `integrity_check`, les tables d’un stockage de contrôle (`control_part_damaged`) et un format et un schéma que cette version connaît (`control_part_too_new`). Un refus ne change rien.
* Le fichier de sauvegarde ne doit pas être l’un des fichiers que la restauration remplace ou écrit (la base, `control.db`, leurs `-wal` et `-shm`, `restore.journal`, `restore.staging`, ou un fichier préparé ou conservé d’une restauration arrêtée à mi-chemin) : une telle restauration est refusée avant que quoi que ce soit soit touché (`restore_input_collides`) ; copiez d’abord la sauvegarde sous un autre nom.
* Les deux fichiers sont d’abord écrits à côté de leurs cibles sous des noms propres à cette seule restauration (`denis.db.restoring-<time>-<process>`, `control.db.restoring-<time>-<process>` ; un fichier que vous avez nommé `denis.db.restoring` n’est jamais touché), listés dans `restore.staging` dans le dossier de données avant que chacun soit créé. Une restauration arrêtée avant son journal les laisse ; la restauration suivante retire exactement les fichiers que nomme cette liste (une liste illisible est retirée et ses fichiers sont laissés, dit dans le journal). Ce n’est qu’ensuite que les fichiers en place (avec leurs `-wal` et `-shm`) sont renommés en `denis.db.before-restore-<time>` et `control.db.before-restore-<time>`, **conservés**, et les fichiers restaurés renommés à leur place. Supprimez les fichiers conservés une fois que le DENIS restauré fonctionne ; d’ici là, la restauration peut être annulée en les renommant en sens inverse (DENIS arrêté).
* Une erreur pendant les renommages remet aussitôt tous les fichiers en place. Si la restauration est arrêtée à
  mi-chemin (coupure de courant, arrêt forcé), le fichier `restore.journal` reste dans le dossier de données et `denis
  run` refuse de démarrer (`restore_unfinished`) : `denis restore --undo` remet tous les fichiers qui y étaient, ou
  relancer `denis restore` annule d’abord celle arrêtée puis restaure. Le journal nomme chaque fichier par son chemin
  complet, `--undo` fonctionne donc depuis n’importe quel dossier. Si la base n’est ni à son propre nom ni au nom sous
  lequel elle a été conservée, `--undo` ne change rien, garde le journal et est refusé (`restore_undo_files_missing`),
  même quand le fichier `-wal` qui appartenait à une base déjà mise de côté a disparu (ses dernières modifications ne
  sont peut-être que là) : remettez à la main les fichiers `*.before-restore-*` (chacun sur le nom précédant
  `.before-restore`), puis supprimez `restore.journal`.
* Si tout a été mis en place mais que `restore.journal` n’a pas pu être supprimé ensuite, la réponse dit que la restauration est terminée (`restore_journal_left`) : supprimez `restore.journal` à la main. N’exécutez **pas** `--undo` alors : il remettrait les anciens fichiers.
* **Une sauvegarde sans partie de contrôle** (faite avant la 4.9.0, ou `denis-before-…`) ne restaure que la base et laisse le `control.db` actuel tel quel ; la commande le dit.
* **Ce que ramène la partie de contrôle, et ce qu’elle enlève (un point de non-retour une fois les fichiers conservés supprimés).** Les opérateurs, leurs appartenances et seconds facteurs, les clients distants, les clés de signature de liaison, les locataires et leurs noms d’hôte, et les réglages MSP sont ceux de la sauvegarde. Les opérateurs supprimés depuis reviennent (examinez-les, comme les utilisateurs de la partie base) ; les opérateurs, clients et locataires ajoutés depuis ont disparu. Un client appairé après la sauvegarde doit s’appairer de nouveau ; après une rotation de clé postérieure à la sauvegarde, les clients qui suivent déjà la clé la plus récente doivent s’appairer de nouveau. Personne n’est connecté. La commande liste les locataires que nomme le stockage restauré et dont la base n’est pas dans `tenants/` : le démarrage suivant de DENIS crée pour chacun une base **neuve et vide** (ses données n’y sont pas), remettez donc le fichier du locataire comme `tenants/<id>.db` avant de démarrer DENIS, ou supprimez le locataire (`denis tenant delete <id>`). Elle liste aussi les bases de locataires dans `tenants/` que le stockage restauré ne nomme pas : elles sont laissées telles quelles ; pour en ramener une, sortez-la d’abord de `tenants/`, puis `denis tenant import <id> <file>` (l’import refuse un fichier déjà à sa propre destination).
* **Sur la clé d’une autre installation** (une nouvelle machine sans l’ancien `secrets.key`) : les valeurs scellées sont conservées, jamais retirées, et jamais ouvertes en clair. Un opérateur dont l’application d’authentification ne s’ouvre pas ne peut pas se connecter avec un code (le second facteur n’est jamais sauté) avant `denis operator reset-factors <name>`, puis il s’inscrit de nouveau ; les clés d’accès fonctionnent toujours. Une clé de signature de liaison qui ne s’ouvre pas ne signe rien : remettez l’ancien `secrets.key`, ou exécutez `denis msp key rotate --revoke-old` et appairez de nouveau chaque client. La commande, le journal et l’entrée d’audit `control.secrets.reentry_required` (dans la base restaurée) nomment les opérateurs et comptent les clés ; chaque restauration écrit l’entrée d’audit `backup.restore`. Sans aucun `secrets.key` dans le dossier de données, la commande dit qu’elle ne peut pas savoir si les valeurs scellées s’ouvrent ; remettez la clé de l’installation **avant** de démarrer : un démarrage sans `secrets.key` crée une nouvelle clé quand la base ne contient aucune valeur scellée, et les valeurs scellées du stockage de contrôle restauré ne s’ouvrent alors pas (les opérateurs ont besoin de `denis operator reset-factors`, les clés de liaison ne signent rien).
* Les fichiers conservés `*.before-restore-<time>` contiennent tout ce que contenaient la base et le stockage de contrôle, sessions de connexion comprises, et DENIS ne les liste ni ne les compte nulle part : supprimez-les une fois que le DENIS restauré fonctionne.

**Restaurer en copiant le fichier** (la base seulement, comme avant la 4.9.0) : arrêtez DENIS (ne copiez jamais par-dessus la base d’un DENIS en fonctionnement), supprimez `denis.db-wal` et `denis.db-shm` à côté de la base s’ils sont là (ils appartiennent à la base remplacée, et SQLite les appliquerait au fichier restauré), copiez la sauvegarde sur le fichier de base (`denis.db`), démarrez DENIS. Cela laisse `control.db` tel quel : la partie de contrôle du fichier copié n’est pas utilisée (`denis restore` l’utilise). Une restauration ramène les comptes et jetons tels qu’ils étaient au moment de la sauvegarde : vérifiez les utilisateurs ensuite. Les jetons d’API, les jetons d’agents et les invitations révoqués après la prise de la copie sont révoqués de nouveau au démarrage (voir le journal de révocation plus bas).

**Blocages de l’ancienne demande Block dans une copie restaurée (4.9.0).** Une sauvegarde prise par la 4.6 ou antérieure peut contenir des blocages faits par la demande Block propre d’un connecteur et toujours en vigueur. Au démarrage suivant la restauration, DENIS transforme les blocages de clients UniFi en actions ordinaires et marque chaque autre enregistrement de ce type *à vérifier* ; Santé nomme chacun (numéro d’enregistrement, ce qu’il bloque, connecteur). DENIS ne les lève plus lui-même : levez le blocage sur l’appareil à la main, puis fermez l’enregistrement sous *Réseau* → *Réponse* → *Actuellement bloqué par DENIS* avec *Résolu à la main* (une raison, votre mot de passe et la case). Voir [Actions sans échéance](enforcement.md#actions-sans-échéance-470).

Ce qu’une restauration ne peut pas ramener, et ce que DENIS remarque (4.5) :

* **Pas de sessions.** Une sauvegarde ne contient aucune session de connexion (elles sont laissées hors de la copie), personne n’est donc connecté par un fichier restauré.
* **Une copie plus ancienne est reconnue.** DENIS garde un numéro de génération dans la base et dans le fichier `db-generation` du dossier de données, et le fait avancer à chaque démarrage et chaque fois qu’un identifiant est retiré (un jeton d’API ou d’agent révoqué, un utilisateur désactivé, rétrogradé ou supprimé, un mot de passe réinitialisé ou changé, une clé d’accès ou une application d’authentification retirée). Quand un démarrage trouve la base en retard sur le dossier de données (une copie plus ancienne a été remise), toutes les sessions prennent fin, de même que chaque lien vers un rapport partagé (4.10.1 : un lien auquel on a mis fin depuis la copie fonctionnerait à nouveau ; refaites ceux dont vous avez besoin), le journal le dit avec une erreur, le journal d’audit a `store.restore_detected`, et le réglage `store.restored_from_older_copy` enregistre quand ; la page Santé l’affiche pendant 30 jours. Examinez alors ce que la copie a ramené : les utilisateurs supprimés et les clés d’accès ou applications d’authentification retirées sont de retour, les codes de récupération utilisés refonctionnent. Révoquez-les ou retirez-les de nouveau. Une restauration sur un dossier de données neuf (sans fichier `db-generation`) n’est pas reconnue. Un export PostgreSQL fait par DENIS laisse aussi les sessions de côté (la table est là, vide).
* **Les jetons et invitations révoqués restent révoqués (4.5.2).** Chaque révocation d’un jeton d’API, d’un jeton d’agent (aussi celui retiré par une rotation ou un enrôlement réessayé) ou d’une invitation (révoquée, réclamée, toutes ses utilisations prises) est aussi ajoutée à `revoked.journal` dans le dossier de données, **hors de la base et donc hors de toute sauvegarde**. Il contient une ligne par révocation : le type, le SHA-256 que la table des jetons garde déjà (ou de l’identifiant d’invitation), l’heure et un `ok` de clôture ; jamais un jeton. Une ligne n’est lue que si elle est complète (tous les champs, le `ok`, le saut de ligne) : une ligne coupée par un plantage ou un disque plein est ignorée. La ligne est écrite **avant** que la révocation soit validée dans la base, de sorte qu’un plantage peut laisser une ligne sans révocation (inoffensif) mais pas une révocation sans sa ligne ; si le journal ne peut pas être écrit, la révocation passe quand même et la page Santé le dit. Le fichier est privé (mode 600), seulement complété, et limité aux 10 000 révocations les plus récentes. L’ajout et la réécriture prennent un fichier de verrou (`revoked.journal.lock`) à côté, la console et un outil en ligne de commande peuvent donc fonctionner en même temps. À chaque démarrage, DENIS ne l’ouvre que s’il est un fichier ordinaire de l’utilisateur DENIS (ou de root) que personne d’autre ne peut lire ni écrire (jamais à travers un lien), le lit et révoque de nouveau tout ce que la base a d’ouvert ; le journal le dit avec une erreur et le journal d’audit a `tokens.revocations_reapplied` avec les nombres. Un jeton que la base a refusé de révoquer à nouveau est **refusé** jusqu’à ce qu’un démarrage ultérieur y parvienne, et Santé et le journal d’audit (`tokens.revocation_replay_incomplete`) le disent ; un journal illisible ou invalide est montré dans Santé et le journal d’audit de la même façon (les identifiants qu’il aurait nommés ne sont alors pas connus : examinez les jetons). `denis serve` et `denis demo`, qui ouvrent une copie pour la consulter, rejouent aussi le journal. Un jeton révoqué après la sauvegarde est donc de nouveau révoqué après que vous restaurez la sauvegarde. Ce qu’il ne couvre **pas** : une restauration sur un dossier de données sans le journal (une machine neuve ; copiez `revoked.journal` avec `secrets.key` si vous déplacez le dossier de données), les révocations plus anciennes que les 10 000 plus récentes, les jetons dont la validité a seulement été raccourcie par une rotation, un code d’enrôlement à usages multiples utilisé une partie des fois mais pas toutes, et (en 4.5.2) la ligne d’une invitation fermée, écrite juste après l’enregistrement de l’invitation. Les utilisateurs supprimés, les clés d’accès, les applications d’authentification et les codes de récupération ne sont pas non plus dans le journal (voir plus haut). Le journal est écrit par la console et par les outils en ligne de commande qui révoquent quelque chose (`denis agent-token`, `denis user`, `denis msp ...` ; ils trouvent le dossier de données à partir de `--data-dir` ou du dossier de `--db` ; un processus qui ne le connaît pas le dit une fois dans le journal), et il est appliqué à la base de chaque locataire à son ouverture, pas seulement à celle par défaut. **Sur une paire PostgreSQL, chaque nœud a son propre `revoked.journal`** : une révocation faite par le nœud A n’est que dans le fichier de A, et une restauration de base suivie d’un démarrage sur B ne la connaîtrait pas. Avant de restaurer un export PostgreSQL, fusionnez les deux fichiers sur les deux nœuds. Dans un dossier contenant `a/revoked.journal` et `b/revoked.journal` (des copies des fichiers des deux nœuds), exécutez `cat a/revoked.journal b/revoked.journal | sort -k4,4nr | awk '!seen[$2 " " $3]++' | sort -k4,4n > merged` (l’heure la plus récente par révocation conservée, la plus ancienne en premier), copiez `merged` sur `revoked.journal` sur chaque nœud et mettez le mode 600. DENIS ne le fait pas de lui-même : toute copie gardée dans la base serait ramenée en arrière par la restauration même à laquelle elle est censée survivre. Une ligne coupée par un disque plein ou un plantage est fermée par un saut de ligne avant que la suivante soit écrite (et reste ignorée), un octet qui n’est pas du texte ne coûte que sa propre ligne, et un journal illisible est journalisé comme erreur au démarrage. **Ce que le journal garantit, et ce que voit un opérateur (4.5.3).**
  * *Le journal d’abord, exprès.* La ligne est écrite avant la validation de la révocation. Si la validation échoue ensuite (ou que le processus meurt entre les deux), la ligne reste valable, et le démarrage suivant révoque ce jeton, bien que la révocation n’ait jamais été validée. C’est le choix sûr par défaut : une révocation n’est jamais perdue à cause d’une restauration. Vous pouvez le voir : le jeton continue de fonctionner jusqu’à ce démarrage, et l’entrée d’audit `tokens.revocations_reapplied` du démarrage a `restore_detected: false` (elle ne dit `true` que quand le démarrage a aussi reconnu une copie de base plus ancienne). Si vous avez réémis un jeton et que le remplaçant n’a jamais été remis, répétez la réémission après un tel démarrage.
  * *Une révocation qui n’a pas pu être journalisée* (disque plein, mauvaises permissions, ou un autre processus tenant le verrou plus de 5 secondes) est quand même faite, parce qu’un jeton volé doit toujours pouvoir être révoqué. Ce n’est jamais silencieux : le journal a une erreur, la page Santé avertit jusqu’au redémarrage de DENIS, l’entrée d’audit de l’appel console qui révoque a `journaled: false`, et la réponse porte l’en-tête `X-Denis-Journal: not-written`. Ce jeton n’est PAS protégé contre une restauration tant qu’il n’a pas été révoqué une fois de plus avec un journal accessible en écriture.
  * *Le verrou est borné.* `revoked.journal.lock` est ouvert sans suivre de lien (il doit être un fichier ordinaire de l’utilisateur DENIS, mode 600, un seul nom ; tout autre est refusé avec une erreur, jamais attendu) et on l’attend au plus 5 secondes sur chaque plateforme (`flock` sous Unix, `LockFileEx` sous Windows). Un processus arrêté ou bloqué qui le tient retarde une révocation d’au plus ces secondes ; le démarrage ne l’attend jamais, parce que le rejeu ne fait que lire le journal et une ligne déjà dans le journal n’est pas réécrite.
  * *Répéter le rejeu est sûr.* Démarrer deux fois ne change rien la seconde fois : pas de seconde entrée d’audit, pas de seconde ligne de journal.
  * *Le compactage* garde les 10 000 révocations distinctes les plus récentes **par heure** (la ligne la plus tardive l’emporte à égalité) et les écrit de la plus ancienne à la plus récente, puis vide le dossier sur disque ; un journal fusionné de deux nœuds dans n’importe quel ordre garde les bonnes lignes.
  * *Un rejeu qui ne peut pas prouver qu’il était complet* est montré, jamais pris pour propre : Santé et l’entrée d’audit `tokens.revocation_replay_incomplete` le disent quand le journal ne peut pas être lu, quand un identifiant n’a pas pu être révoqué à nouveau (il est refusé jusqu’à ce qu’il puisse l’être, par stockage ; le jeton d’amorçage d’une invitation compris), ou quand les enregistrements d’invitations n’ont pas pu être lus complètement (`invitations_unverified`). **Que faire alors :** corrigez la cause que nomme le journal (le propriétaire et le mode du fichier, la base), redémarrez DENIS, et vérifiez que l’avertissement a disparu. Tant qu’il n’a pas disparu, traitez chaque jeton et code d’enrôlement/de liaison comme peut-être ouvert après une restauration : révoquez et réémettez les jetons d’API et d’agents sur lesquels vous comptez, et supprimez les codes d’enrôlement et de liaison ouverts (Sites, Ajouter un agent) que vous ne reconnaissez pas. Si le journal est perdu pour de bon, il n’y a rien à rejouer : examinez les jetons à la main.
* **La clé secrète.** `secrets.key` n’est pas dans les sauvegardes de la base. Quand il manque au démarrage et que la base contient des valeurs scellées avec une clé (identifiants d’intégration, secrets d’applications d’authentification, la clé de données), DENIS refuse de démarrer et le dit, au lieu de créer une nouvelle clé qui ne pourrait en ouvrir aucune (4.5 ; auparavant, une nouvelle clé était créée en silence). Remettez le `secrets.key` de l’installation dans le dossier de données (mode 0600) et redémarrez. Une base sans rien de scellé reçoit toujours une nouvelle clé à son premier démarrage, comme avant. Testez une restauration une fois avant d’en avoir besoin : `denis serve --db /backups/denis-2026-09-21.db` ouvre une sauvegarde dans une console **sans rien capturer**, vous pouvez donc la vérifier en sécurité (voir plus bas).

## Conserver les données sur un autre disque : `denis storage` (4.10.0, expérimental)

DENIS garde ses données dans un seul dossier (empaqueté : `/var/lib/denis`). `denis storage` peut déplacer les données vers un dossier sur un autre disque du même ordinateur, et les ramener. **Le déplacement des données est expérimental** : rien ne bouge tant qu’un administrateur ne demande pas un déplacement avec une phrase tapée et un mot de passe. Cela peut se faire dans la console ([ci-dessous](#le-stockage-dans-la-console--réglages-données-stockage-et-disques)), en ligne de commande ou avec l’[API](api.md#stockage-4100-expérimental). Il a été testé avec un arrêt après chaque étape du déplacement, mais pas encore sur du matériel réel avec un second disque.

Ce qui se déplace : `denis.db`, `control.db`, les bases et dossiers des locataires, `backups`, les fichiers GeoIP et les versions d’agents. Ce qui reste dans le dossier où il était (le *dossier système*) : `secrets.key`, l’enregistrement des révocations, le certificat et le petit fichier `storage.json`, qui dit où sont les données. La clé n’est donc jamais sur le disque dont elle ouvre les valeurs.

```bash
denis storage status                      # where everything is, how the last move ended, which old copies are kept
denis storage move --to /mnt/disk2/denis  # DENIS makes /mnt/disk2/denis/denis-data
denis storage move --to home              # back to the system folder
denis storage backups --to /mnt/disk2/denis  # only the backups, see below
denis storage cancel                      # take back a move that has not begun
denis storage use-old-copy                # the other disk is lost: use the copy the move left
denis storage remove-old-copy             # delete the old copies
```

Exécutez les commandes en tant qu’utilisateur sous lequel DENIS s’exécute, avec le même `--db` (et `--data-dir`) que le service : `sudo systemctl stop denis`, puis `sudo -u denis denis storage move --to /mnt/disk2/denis --db /var/lib/denis/denis.db`. Si le service tire son dossier de données de `/etc/denis/env` (`DENIS_DATA_DIR`), donnez ce dossier avec `--data-dir` : aucun shell ne lit ce fichier. `storage move` et `storage backups` s’arrêtent quand le dossier ne contient pas de `secrets.key` (`storage_data_dir_unsure`), parce que ce n’est alors pas le dossier qu’utilise le service. Les commandes qu’affiche `install.sh --storage` ont le bon dossier.

* **Avant.** Faites une sauvegarde et préparez le disque (partie suivante). Les lecteurs réseau, FAT, exFAT et NTFS, ainsi que les systèmes de fichiers en mémoire sont refusés. Sans la préparation, le service systemd empaqueté ne peut pas écrire sur le disque, et DENIS ne démarre pas après le déplacement (`storage_read_only`). Le [redémarrage automatique](host-care.md) peut rester activé : DENIS lui dit au début de son démarrage qu’il démarre, et il attend que DENIS fonctionne (4.10.1).
* **Pendant.** DENIS est arrêté et ne surveille pas le réseau pendant la copie des données : des minutes, selon leur taille. Chaque fichier est comparé à sa source et chaque base est vérifiée avant que la copie soit utilisée. Le changement lui-même est une seule écriture de `storage.json`. Si le déplacement échoue, ou si l’ordinateur perd le courant, DENIS continue avec les données là où elles étaient ; `status` et le journal d’audit (`storage.moved`, `storage.move_failed`) disent comment cela s’est terminé. Les autres changements sont aussi audités, depuis la ligne de commande et l’API : `storage.move_cancelled`, `storage.old_copy_removed`, `storage.backup_place_changed`, et `storage.move_requested` pour un déplacement demandé par l’API. Un déplacement interrompu n’est pas répété de lui-même.
* **Après.** L’ancienne copie reste sous d’autres noms (`denis.db.moved-<time>` et ainsi de suite) jusqu’à ce que vous la supprimiez. Elle est périmée dès la première minute. Aux anciens noms `denis.db` et `control.db` se trouve maintenant un court fichier texte. Laissez-le là : il fait qu’un DENIS qui ne trouve pas `storage.json`, ou une version antérieure, s’arrête au lieu de démarrer avec une base vide. Un second déplacement attend que tous les fichiers de la dernière ancienne copie aient leurs autres noms (`storage_old_copy_not_aside`). Chaque démarrage de DENIS réessaie et son journal dit ce qui gêne. Si l’ancienne copie était sur un disque perdu pour de bon, créez un dossier vide au chemin où elle était et exécutez `denis storage remove-old-copy`.
* **Le disque n’est pas là.** DENIS ne démarre pas (`storage_not_mounted`) et n’écrit rien sur le disque système. Montez le disque et redémarrez. Si le disque est perdu, restaurez une sauvegarde, ou exécutez `denis storage use-old-copy` : tout ce qui a été enregistré depuis le déplacement manque dans cette copie. Les blocages et quarantaines posés après ce moment ne lui sont pas connus : vérifiez-les sur les équipements. Si les données étaient dans le dossier système quand vous utilisez une ancienne copie sur un autre disque, ce qui s’y trouvait est gardé comme la nouvelle ancienne copie.
* **Le disque disparaît pendant que DENIS fonctionne.** DENIS vérifie le disque de ses données chaque minute. Quand il a disparu (trois vérifications de suite, à 5 secondes d’intervalle, ou pas de réponse), DENIS écrit une erreur avec le code `storage_lost` dans son journal, envoie un message à chaque canal de notification activé et s’arrête avec une erreur, pour que rien ne soit écrit sur le disque système à sa place. Le message est au mieux : il est envoyé à partir de réglages que DENIS garde en mémoire, a 10 secondes et n’est pas répété. Il ignore le score minimal d’un canal, sa politique et le mode maintenance. Un changement des canaux compte pour lui dans la minute. De la perte à la fin, il faut moins de deux minutes, moins de trois quand le disque se bloque. Un gestionnaire de services qui redémarre DENIS obtient `storage_not_mounted` jusqu’au retour du disque. Il n’y a pas d’entrée d’audit, parce que le journal d’audit est sur ce disque. Un agent (`denis agent`) s’arrête de la même façon sans message à lui ; son maître signale qu’il est devenu silencieux.
* **Le disque passe en lecture seule pendant que DENIS fonctionne.** DENIS continue, mais ne peut rien enregistrer ; Santé le dit (`storage_read_only`).
* **Revenir à une version antérieure à la 4.10.0.** Ramenez d’abord les données. La version plus ancienne ne sait pas lire `storage.json` ; elle s’arrête sur le fichier texte.
* **PostgreSQL.** La base est sur son serveur, les données ne peuvent donc pas être déplacées ailleurs (`storage_database_external`). Des données déplacées avant le passage à PostgreSQL peuvent être ramenées ; donnez `--database-url` et arrêtez tous les nœuds qui utilisent le dossier.
* **Non déplacé :** une base qui n’est pas dans le dossier de données lui-même (`storage_database_elsewhere`), les fichiers qu’une restauration a conservés (`*.before-restore-*`), et tout ce que DENIS n’a pas créé. Les liens dans le dossier de données sont refusés (`storage_source_not_plain`). Après un déplacement depuis un autre disque, de tels fichiers sont dans le dossier de l’ancienne copie et sont supprimés avec elle.

### Le stockage dans la console : Réglages, Données, Stockage et disques

Un administrateur de toute l’installation, connecté à sa console principale (pas avec un jeton d’API, pas par un MSP, pas la console d’un locataire), voit la carte **Stockage et disques** dans Réglages, Données (adresse `#settings/storage` ; la recherche des Réglages la trouve). Elle montre, pour les données et pour les sauvegardes, où elles sont, le disque (système de fichiers, espace libre), la taille qu’utilise DENIS, les problèmes, un déplacement demandé, comment le dernier déplacement s’est terminé, les anciennes copies, les emplacements où des sauvegardes étaient auparavant enregistrées et les autres disques de l’ordinateur. Une taille ou un nombre que DENIS ne peut pas lire est affiché comme *inconnu*, jamais comme aucun.

* **Vérifier** (dans chaque boîte) exécute les mêmes vérifications qu’un changement, et ne change rien.
* **Déplacer les données vers un autre disque** et **Ramener les données sur le disque système** (Expérimental) demandent la phrase tapée que montre la boîte et votre mot de passe (un compte avec authentification unique ou seulement une clé d’accès a besoin d’une connexion des 10 dernières minutes à la place). DENIS redémarre et copie les données ; la page attend et dit comment cela s’est terminé. **Annuler le déplacement** reprend un déplacement qui n’a pas commencé. **Supprimer les anciennes copies** les supprime pour de bon.
* **Enregistrer les sauvegardes sur un autre disque** et **Enregistrer de nouveau les sauvegardes avec les données** prennent effet aussitôt.
* Préparez d’abord le disque (partie suivante) ; la carte nomme la commande de l’installateur quand aucun disque utilisable n’est listé.

Dans Réglages, Données, Sauvegardes, une sauvegarde d’un emplacement antérieur est marquée, et la liste dit quand un emplacement ne peut pas être lu. Les avertissements de Santé concernant les disques ont un bouton qui ouvre la carte.

### Préparer le disque : `install.sh --storage` (4.10.0)

Ni DENIS ni son installateur ne formatent, partitionnent ou montent un disque. C’est votre part, une fois :

1. Mettez un système de fichiers sur le disque (ext4 ou xfs, par exemple) et créez le dossier où il est monté : `sudo mkdir -p /mnt/disk2`.
2. Ajoutez-le à `/etc/fstab` par son UUID (`lsblk -f` le montre), avec `nofail`, pour que l’ordinateur démarre aussi sans le disque : `UUID=<uuid> /mnt/disk2 ext4 defaults,nofail,x-systemd.device-timeout=30s 0 2`
3. `sudo systemctl daemon-reload && sudo mount /mnt/disk2`, puis `findmnt /mnt/disk2` doit montrer le disque.
4. Avec l’[installateur](deployment.md) de la 4.10.0 ou plus récent : `sudo bash install.sh --storage /mnt/disk2/denis`

L’étape 4 crée le dossier, le donne à l’utilisateur `denis` (mode 700), et avec systemd permet au service d’y écrire avec le fragment `/etc/systemd/system/denis.service.d/storage.conf`. DENIS est redémarré s’il fonctionne. Là où DENIS 4.10.0 ou plus récent est installé, rien n’est téléchargé ni mis à jour ; un DENIS plus ancien, ou un ordinateur sans DENIS, reçoit l’installation ou la mise à jour comme d’habitude. Aucune donnée ne bouge : l’installateur affiche les commandes de l’étape suivante. `--dry-run` ne fait que vérifier. Relancez-le pour un second disque ; les mises à jour ultérieures gardent le fragment.

* **Quel dossier.** Le chemin complet, sur un disque monté qui n’est pas le disque système. Seul le dernier dossier du chemin est créé. Si vous donnez le point de montage lui-même, DENIS y obtient le dossier `denis`. Chaque dossier au-dessus doit appartenir à root, n’être modifiable que par root, et laisser passer les autres (mode 755). Refusés : un lien n’importe où dans le chemin, des dossiers du système, `/home`, `/tmp` et `/run` (le service ne les voit pas comme vous), les guillemets, `\`, `%`, `$` et les accents graves dans le chemin, et un dossier contenant les fichiers de quelqu’un d’autre. Une espace dans le chemin est possible.
* **Si le disque n’est pas là au démarrage de l’ordinateur.** Le service attend le montage, puis démarre quand même : sans le disque des sauvegardes, DENIS fonctionne et seules les sauvegardes échouent ; sans le disque des données, DENIS lui-même refuse et le journal dit pourquoi. Après avoir monté le disque, exécutez `sudo systemctl reset-failed denis; sudo systemctl restart denis`, pour que le service puisse y écrire.
* **Manuel** (une installation sans l’installateur) : `sudo install -d -o denis -g denis -m 700 /mnt/disk2/denis`, et `sudo systemctl edit denis` avec `[Service]` et `ReadWritePaths=-/mnt/disk2/denis`, puis un redémarrage.
* **OpenRC (Alpine), `--no-service` :** le dossier suffit. **Docker :** voir [Docker](docker.md#données-ou-sauvegardes-sur-un-autre-disque).
* **Désinstallation.** `--uninstall` garde tout. `--uninstall --purge` supprime `/var/lib/denis`, avec la clé, et **laisse et nomme** ce qui est sur d’autres disques, ainsi qu’un dossier système à vous (`DENIS_DATA_DIR` dans `/etc/denis/env`). Seul `--uninstall --purge --purge-storage` supprime aussi les dossiers de DENIS là-bas (`denis-data`, `denis-backups` et les anciennes copies, aucun autre fichier). Si l’un des disques n’est pas monté, ou qu’un dossier n’est pas de cette installation, il s’arrête avant que quoi que ce soit soit retiré.
* **Une version antérieure.** L’installateur refuse `--version` avant la 4.10.0 tant que les données sont sur un autre disque : ramenez d’abord les données.

À quel point c’est sûr : les étapes de l’installateur ont été testées avec des substituts des commandes du système. La façon dont systemd se comporte avec un disque absent ou lent au démarrage est un meilleure estimation tant qu’elle n’a pas été vérifiée sur du matériel réel.

### Sauvegardes sur un autre disque (4.10.0, expérimental)

Les sauvegardes peuvent aller sur un disque à elles ; les données restent où elles sont, et DENIS continue de fonctionner :

```bash
denis storage backups --to /mnt/disk2/denis   # DENIS makes /mnt/disk2/denis/denis-backups (also: Settings, Data, Storage and disks)
denis storage backups --to home               # new backups go to the data's own folder again
denis storage status                          # the place in use, and the places used before
```

C’est expérimental parce que cela n’a pas encore été vérifié sur du matériel réel avec un second disque. Les règles du dossier sont celles d’un déplacement des données (monté, vide, appartenant à l’utilisateur sous lequel DENIS s’exécute, mode 700, un système de fichiers local, pas le disque système). Préparez le disque d’abord (`sudo bash install.sh --storage /mnt/disk2/denis`, la partie ci-dessus) ici aussi ; sans cela, le service systemd empaqueté ne peut pas y écrire : chaque sauvegarde échoue et Santé le dit.

* **Ce qui y va.** Chaque sauvegarde faite dès lors, à la main ou par la planification : celles de l’installation elle-même (SQLite ou un export PostgreSQL), celles de chaque locataire (`denis-backups/of-tenants/<tenant>/`) et, chez un MSP, les sauvegardes que téléversent les clients et les agents (`denis-backups/from-agents/<agent>/`). `denis backup <file>` écrit dans le fichier que vous nommez, comme avant.
* **Ce qui reste.** Les copies d’avant une mise à jour ou une migration (`denis-before-…`) restent dans le dossier `backups` des données : revenir à la version précédente doit fonctionner sans l’autre disque. Les sauvegardes existantes ne sont ni copiées ni supprimées. La console les liste, télécharge et supprime toujours. La planification ne compte et ne retire que ce qui est à l’emplacement en service, les sauvegardes d’un emplacement antérieur restent donc jusqu’à ce qu’une personne les supprime. La première sauvegarde planifiée à un nouvel emplacement est faite à la vérification suivante, dans les 15 minutes environ. La limite des sauvegardes téléversées ne compte que l’emplacement en service.
* **Le disque n’est pas là, ou il est passé en lecture seule.** DENIS démarre et surveille le réseau comme avant. Aucune sauvegarde n’est faite et **aucune n’est écrite ailleurs** ; rien n’est créé sous le dossier de montage vide. *Sauvegarder maintenant* répond `backup_place_unavailable`, une sauvegarde planifiée est signalée comme échouée et réessayée toutes les 15 minutes, un téléversement est refusé avec `503`, le journal d’audit reçoit `backup.failed`, et Santé avertit (`backup_place_unavailable`). La liste montre ce qui se trouve aux emplacements lisibles. Branchez le disque, ou changez l’emplacement ; aucun des deux ne demande un redémarrage.
* **Restauration.** `denis restore <file>` prend n’importe quel fichier de sauvegarde, de n’importe quel disque, et n’a pas besoin de l’emplacement des sauvegardes.
* **Sur le même disque que les données.** Si les données ont été déplacées vers un autre disque, `--to home` désigne le dossier `backups` des données sur ce disque. La commande le dit quand le dossier choisi est sur le même disque que des données déplacées : une telle sauvegarde ne survit pas au disque.
* **Deux nœuds (PostgreSQL).** L’emplacement appartient à un ordinateur. Exécutez la commande sur chaque nœud.
* **Revenir à une version antérieure à la 4.10.0.** La version plus ancienne ne lit pas `storage.json` : elle écrit de nouveau les sauvegardes dans le dossier propre des données et ne liste pas celles de l’autre disque.

## Consulter une base sans capturer : `denis serve`

```bash
denis serve --db copy.db --listen 127.0.0.1:8080
```

Une console sur une base existante **sans capture, sans sondage et sans détection** : pour vérifier une sauvegarde, examiner des données sur une autre machine, former et faire des démonstrations. La lecture et la modification du registre fonctionnent ; la découverte en direct non.

## Données de démonstration et repartir de zéro (effacer toutes les données)

**Réglages → Données → Données de démonstration et réinitialisation** (administrateurs) a trois boutons :

* **Charger les données de démonstration** : une entreprise fictive pour explorer chaque écran. Marquées comme démonstration ; ignorées par le collecteur et les détecteurs ; une bannière dit qu’elles sont chargées. (API : `POST /api/demo` ; ligne de commande : `denis demo load`.)
* **Supprimer les données de démonstration** : ne supprime que les enregistrements de démonstration. (`DELETE /api/demo` ; `denis demo remove`.)

  Charger la démonstration sur une console qui contient déjà des données réelles est sûr, et la retirer n’enlève que ce qu’elle a ajouté :

  * **Commutateurs** : les trois commutateurs de démonstration ne sont ajoutés que quand la liste des commutateurs est vide. Une console avec des commutateurs garde sa liste, ses communautés SNMP et sa topologie exactement comme elles étaient (elle n’a alors pas de topologie de commutateurs de démonstration). La suppression retire exactement les trois commutateurs de démonstration et leur topologie ; un commutateur ajouté entre-temps reste. Les commutateurs de démonstration ont aussi une semaine de chiffres de ports inventés pour la [santé des ports](switches.md) (4.10.1) ; ils restent désactivés, rien n’est donc lu et aucun avis n’est émis. Ils sont retirés avec les commutateurs.
  * **Connexions réseau et appareils prévus** (4.10.1) : quelques [sessions RADIUS](radius-accounting.md) inventées d’ordinateurs
    de démonstration (le récepteur reste désactivé) et trois [appareils prévus](asset-management.md) sur les sites de démonstration. Les deux sont
    supprimés avec les sites de démonstration.
  * **Alertes d’accès à distance** (4.10.0 « Reconnu par ») : un outil reconnu par le contenu d’une connexion et un seulement
    par son port, ce qui est une supposition.
  * **Historique de posture** : les soixante jours d’historique de la démonstration ne sont écrits que pour les jours qui n’ont pas encore d’échantillon ; un jour avec un échantillon réel le garde (seules les lignes des sites de démonstration sont ajoutées). Tant que la démonstration est chargée, l’échantillon quotidien ne compte les appareils de démonstration que dans les lignes des sites de démonstration ; la ligne « tous les sites » compte les appareils réels (sur une console sans rien d’autre que la démonstration, elle compte la démonstration). La suppression ne retire que les lignes de la démonstration, aussi celles des jours où elle était chargée.
  * **Rapports et vue d’ensemble de conformité** : les appareils de démonstration, leurs sites et leurs alertes sont laissés de côté quand des appareils réels sont présents. Sur une console sans rien d’autre que la démonstration, un rapport montre la démonstration, dit « Demo data. » en haut, et son titre se termine par « (demo data) ».
  * Les deux sites de la démonstration ne sont pas comptés par la ligne « Rapports des agents » de la page Santé.
  * **Trafic** : la démonstration remplit la [page Trafic](traffic.md) et la section Trafic de ses appareils (environ deux cents lignes de connexion, les relations qu’elles forment et des noms recherchés, sur les cinq derniers jours, pour les portables, les serveurs de fichiers et d’ERP, une caméra, l’imprimante et le pare-feu). Les adresses extérieures sont les plages de documentation (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`) et les noms se terminent par `.example`, rien n’est donc recherché ni envoyé nulle part ; les lignes sont seulement écrites dans la base et les détecteurs ne les voient jamais, elles ne lèvent donc aucune alerte. Elles appartiennent à des appareils de démonstration, et **Supprimer les données de démonstration** supprime exactement ces lignes (les lignes de connexion de la démonstration par appareil, les relations et les noms avec l’appareil) ; les lignes des appareils réels restent.

  Si une suppression s’arrête à mi-chemin (une erreur de base), la démonstration apparaît toujours comme chargée ; appuyez de nouveau sur **Supprimer les données de démonstration** pour terminer : chaque étape ne retire que ce qui est encore là.
* **Effacer toutes les données** : pour quand vous avez fini d’explorer, ou que vous passez d’un essai au vrai réseau. Cela supprime **chaque appareil, modification, alerte, référence, enregistrement de communications, échantillon de tendance et site distant**, et (à partir de la 4.6.2) les lignes importées d’annuaire, de cloud et de scanner, les tests de connexion, l’historique des appareils fusionnés et le cache des recherches d’adresses, et (à partir de la 4.10.1) les lignes que des appareils ont envoyées à l’entrée syslog, les comptages horaires de capture et ce qui a été trouvé pour les appareils prévus ; cela oublie ce qui a été appris (y compris les serveurs DHCP, DHCPv6 et d’annonces de routeur connus, les balayeurs, les paires d’adresses et les horloges d’apprentissage propres aux règles), et démarre une **nouvelle période d’apprentissage**. Cela garde les comptes utilisateurs et les méthodes de connexion (clés d’accès, jetons d’API), les canaux de notification, la personnalisation, les réglages de règles, les zones et les politiques, les listes de menaces, les appareils prévus que vous avez saisis, les contrôles de service et leurs résultats, l’enregistrement des actions d’application, le journal des décisions, les jetons d’agents et le **journal d’audit** (qui enregistre que l’effacement a eu lieu et qui l’a fait). Vous devez taper `ERASE ALL DATA` pour confirmer. **Cela ne peut pas être annulé : faites d’abord une sauvegarde.** (`POST /api/data/erase` avec `{"confirm": "ERASE ALL DATA"}` ; DENIS arrêté, `denis erase --yes`, qui oublie aussi ce qui a été appris. À partir de la 4.6.1, `denis erase` refuse tant que DENIS fonctionne sur cette base, et à partir de la 4.10.1 aussi quand il n’y a pas de base à `--db` et sur une installation PostgreSQL, où c’est la console qui le fait.)

**Un DENIS par base (4.6.1).** `denis run` sur SQLite et `denis agent` tiennent un verrou tant qu’ils fonctionnent : `denis-run.lock` dans le dossier de données et `<database>.run.lock` à côté du fichier de base. Un second `denis run` sur le même dossier de données ou le même fichier de base s’arrête aussitôt avec « another DENIS process is already running on this data » et ne change rien. Le verrou est un verrou du système d’exploitation sur un fichier ouvert, il part donc quand le processus se termine de n’importe quelle façon (aussi un plantage ou une coupure de courant) ; les fichiers restent et sont réutilisés. Sur un système de fichiers qui ne peut pas verrouiller (certains partages réseau), DENIS journalise un avertissement et démarre sans la vérification ; les commandes qui exigent que DENIS soit arrêté (`denis erase`, `denis demo`, `denis tenant remove`, et de `denis secrets` : `migrate`, `downgrade-envelope`, `rotate-master` et `undo-v77`) y refusent à partir de la 4.11.0 (« cannot tell whether DENIS is running on this database »), parce que rien ne dit s’il tourne. C’est voulu : arrêtez DENIS, déplacez tout le dossier de données sur un disque qui offre des verrous de fichiers (un disque local) et exécutez-y la commande. Une paire PostgreSQL ne prend pas un tel verrou (ses nœuds peuvent partager un dossier ; le verrou de direction dans la base décide). Si DENIS ne peut pas installer ses signaux d’arrêt (SIGTERM, Ctrl-C), le journal le dit et il continue de fonctionner ; avant la 4.6.1, cela ressemblait à un arrêt propre juste après le démarrage.

## Conservation

Chaque table de la base a une règle déclarée de la durée de conservation de ses lignes (4.6.2) : *Réglages → Données → Conservation des données → Ce qui est conservé et pendant combien de temps* les liste, `GET /api/retention` les renvoie comme `tables[]`, et le résumé est dans [Déploiement](deployment.md#données-sauvegarde-et-conservation). Le journal d’audit, l’historique de segmentation et les fusions d’appareils sont gardés à jamais : rien ne les supprime encore. Des tests de connexion, les 200 plus récents sont gardés.

*Réglages → Données → Conservation des données* (administrateurs) fixe combien de temps les événements, alertes et échantillons de tendance sont gardés (1 à 1095 jours) avant que DENIS les supprime de lui-même, dans l’heure, sans redémarrage. Jusqu’à ce qu’une valeur y soit enregistrée, l’option `--retention-days` (90 par défaut) s’applique. Le registre des actifs, les références, les risques acceptés et le journal d’audit ne sont pas touchés par la conservation ; les rapports enregistrés gardent les plus récents, les planifiés selon le nombre de la planification et ceux faits à la main 500, sauf si un administrateur choisit un autre nombre (4.6.2, *Rapports* ; 50 avant la 4.7.0). La même page fixe combien de temps le **journal des décisions** est gardé (qui a acquitté, résolu ou rouvert quelle alerte ou quel incident, quand et pourquoi) : 1095 jours (3 ans) par défaut, 90 à 3650 jours, ou 0 pour le garder à jamais. Il est indépendant de la période ci-dessus, une décision peut donc encore être lue après la suppression de son alerte. Rien d’autre ne retire les lignes du journal des décisions : ni la suppression ou la fusion d’un appareil, ni *Effacer toutes les données* (les lignes ne contiennent aucune donnée personnelle au-delà du nom d’utilisateur et de la note qu’une personne a tapée).

Une alerte appartenant à un incident que personne n’a encore résolu, et cet incident, sont gardés jusqu’à un an au-delà de la période, pour qu’une enquête lente ne perde pas ses preuves ; après cette année, ils partent comme tout le reste. Cela vaut sur SQLite et, à partir de la 4.5, sur PostgreSQL aussi (auparavant, PostgreSQL les supprimait à la période). Chaque élagage horaire est une étape à part : un qui échoue (par exemple un dépassement de délai d’instruction sur un premier grand élagage sur PostgreSQL) est écrit dans le journal comme « pruning ... failed » et les autres s’exécutent quand même ; il est réessayé l’heure suivante. Sur PostgreSQL, les suppressions se font par blocs de 2 000 lignes, comme sur SQLite.

Le registre des rapports d’agents reçus (4.5.4) garde ses propres 7 jours, quelle que soit la période ci-dessus ; par site, au plus 2 000 lignes de rapports appliqués en entier et au plus 20 000 des autres (depuis la 4.6.0 : les lignes appliquées ne chassent plus les lacunes) ([Lacunes dans ce qu’un site distant a rapporté](#lacunes-dans-ce-quun-site-distant-a-rapporté)).

L’historique de santé des ports des commutateurs (4.6.0 : les échantillons de trafic et d’erreurs de chaque port et l’enregistrement de chaque lecture d’un commutateur) a sa propre période : 8 jours par défaut, 1 à 30, élagué chaque heure par blocs. Il se règle sous *Conservation des données* dans la console ou par `port_history_days` de `PUT /api/retention`. Une valeur enregistrée à la main hors de 1 à 30 est lue comme 8. Une ligne de réglages illisible n’élague rien cette heure. Les conditions ouvertes (un lien surveillé qui est tombé) ne sont jamais élaguées par l’âge. Avec 50 commutateurs de 48 ports lus toutes les 5 minutes, 8 jours font environ 200 à 400 Mo (meilleure estimation, pas encore mesuré) ; voir [Commutateurs](switches.md#lhistorique-et-sa-taille).

### Espace pour les enregistrements de connexions

*Réglages → Données → Espace pour les enregistrements de connexions* (4.9.0, administrateurs de toute l’installation) limite l’espace disque que les enregistrements de connexions peuvent occuper : les [lignes de connexion](#lignes-de-connexion) (`connection_lines`, 4.9.0), les relations (`edges`) et les noms recherchés (`dns_names`) que montrent la page [Trafic](traffic.md) et la fenêtre de chaque appareil. Quand ils utilisent plus que la limite, DENIS supprime les plus anciens enregistrements d’abord jusqu’à ce qu’ils utilisent moins de 90 % de celle-ci : **d’abord les plus anciennes lignes de connexion** (par leur début), et les relations et noms (par le moment où ils ont été vus pour la dernière fois) seulement quand il ne reste aucune ligne qui puisse être supprimée, de sorte que « cet appareil a parlé à cette adresse » reste vérifiable après la disparition des lignes. La période de conservation des données ci-dessus s’applique toujours : la limite atteinte en premier supprime. Non couverts : les conversations industrielles (gardées avec leur appareil), les références, les alertes.

* **La valeur.** De 1 à 2 000 Go (1 Go = 10^9 octets). La valeur par défaut est la plus petite de 10 Go et de 10 % du disque qui contient la base (10 Go sur PostgreSQL, dont DENIS ne peut pas voir le disque). Un enregistrement qui **relève** la limite (ou le premier enregistrement) est refusé (`record_space_above_free`) quand la limite dépasse 85 % de ce que les enregistrements utilisent maintenant plus l’espace libre de ce disque, de sorte que les enregistrements ne prennent jamais le dernier du disque ; sur PostgreSQL, seule la plage est vérifiée. Un enregistrement qui garde ou abaisse la limite enregistrée n’est pas vérifié contre le disque, sur un disque plein on peut donc toujours désactiver l’interrupteur *Enregistrer chaque connexion* et abaisser la limite.
* **Une installation mise à niveau depuis une version sans le réglage ne fait qu’avertir.** La première passe après la mise à jour écrit la valeur par défaut avec le mode `warn` quand la base contient déjà un enregistrement ou une alerte de plus d’un jour : Santé affiche une note et, à partir de 90 % de la limite, un avertissement, et rien n’est supprimé à cause de l’espace avant qu’un administrateur confirme le réglage avec le bouton *Supprimer les plus anciens quand c’est plein* ; *Enregistrer* garde le mode que montre la carte et ne confirme pas la suppression. Une nouvelle installation démarre avec `delete`.
* **Quand elle s’exécute.** Chaque heure après les élagages par le temps, et plus tôt quand le vidage des arêtes a écrit 100 000 lignes depuis la dernière passe, ou 1 000 000 de lignes de connexion depuis la dernière passe, sur la même tâche de fond que les élagages horaires (jamais sur le chemin de capture). Elle supprime par blocs d’au plus 2 000 lignes, chaque bloc une courte transaction suivie d’une pause de 15 ms, au plus 2 500 blocs de lignes et 200 blocs de relations et de noms par passe ; le reste attend la passe suivante. Les lignes d’un appareil supprimé sont supprimées par la passe dans les mêmes blocs, pas dans la suppression propre de l’appareil (elles peuvent être des millions). Les lignes d’un appareil qui a été **fusionné** dans un autre (deux enregistrements d’un même appareil) sont données à l’appareil dans lequel il est entré par la même passe, dans les mêmes blocs, au lieu d’être supprimées. Un redémarrage au milieu ne perd rien : un bloc est supprimé en entier ou pas du tout, et la passe suivante recommence par les plus anciens.
* **Jamais supprimés à cause de l’espace :** la relation entre un appareil et l’autre côté d’une alerte non acquittée, ou d’une alerte appartenant à un incident que personne n’a résolu, et les noms recherchés de cet appareil pour cette adresse. Une ligne de connexion de cet appareil et de cet autre côté n’est gardée que quand elle a commencé entre 7 jours avant et 1 jour après une telle alerte (sinon une paire bavarde avec une alerte que personne n’acquitte garderait des millions de lignes et la limite ne voudrait plus rien dire) ; Santé avertit (`record_space_protected`) quand les lignes gardées prennent plus de 20 % de la limite. Quand les seules lignes gardées dépassent la cible de la passe (90 % de la limite), supprimer des relations et des noms ne pourrait pas ramener les enregistrements sous la limite, la passe n’en supprime donc aucun pour cela : les enregistrements restent au-dessus de la limite jusqu’à ce que des alertes soient acquittées, des incidents résolus ou que la conservation par le temps retire les lignes. La conservation par le temps les retire tous quand leur période se termine.
* **Le disque.** La passe vérifie à chaque fois l’espace libre du disque de la base. Quand un autre programme remplit ce disque, la place que peuvent utiliser les enregistrements rétrécit avec lui (85 % de ce qu’ils utilisent plus ce qui est libre), et en mode `delete` les plus anciens partent plus tôt ; Santé le dit (`record_space_disk`). Sur SQLite, les octets à l’intérieur du fichier de base qui ne contiennent rien (ses pages libres et la partie inutilisée des pages des enregistrements) comptent aussi comme libres : une suppression les y laisse pour de nouveaux enregistrements alors que l’espace libre du disque reste le même, de sorte qu’une passe qui a supprimé une fois ne supprime pas à nouveau quand rien de neuf n’a été écrit. En mode `warn`, rien n’est supprimé et Santé avertit.
* **L’horloge.** Quand l’horloge de cet ordinateur a reculé, les enregistrements écrits depuis paraîtraient les plus anciens. DENIS le voit d’après
  les enregistrements : plus de 20 d’un même type (relations, noms recherchés, lignes de connexion), et plus d’un sur 20 d’entre eux, portent une
  heure de plus de 10 minutes après l’horloge. Rien n’est alors supprimé à cause de l’espace jusqu’à ce que l’horloge ait rattrapé, et Santé le
  dit (`record_space_clock`). Des enregistrements de ce genre moins nombreux (écrits une fois avec une horloge fausse) n’arrêtent pas la passe :
  ils restent, et les plus anciens des autres sont supprimés. Une relation ou un nom que rapporte un agent à l’horloge rapide est stocké avec
  l’heure de cet ordinateur.
* **Comment c’est mesuré.** Sur SQLite, les pages des relations et des noms et de leurs index (table `dbstat` de SQLite), lues sur une connexion à elles, de sorte que les écritures de la capture n’attendent pas pendant le parcours de chaque page. Les lignes de connexion sont mesurées de la même façon tant qu’elles sont sous environ 256 Mo ; au-delà, elles sont **estimées** (les lignes comptées à la dernière mesure exacte, plus celles écrites depuis, moins celles que la passe a supprimées depuis, fois les octets qu’une ligne prenait alors ; la mesure exacte est répétée une fois par jour), et le relevé le dit. Une passe ne supprime jamais sur une estimation : quand l’estimation dépasse la limite, les lignes sont d’abord mesurées exactement, et seul ce chiffre décide de ce qui est supprimé. Les enregistrements supprimés libèrent des pages dans la base que de nouveaux enregistrements réutilisent ; le fichier ne rétrécit pas (un `VACUUM` avec DENIS arrêté rend la place au disque). Sur PostgreSQL, `pg_total_relation_size` des trois tables dans le schéma du locataire, index compris ; les lignes supprimées comptent jusqu’au passage d’autovacuum, ce que permet la cible de 90 %.
* **Santé** montre la ligne *Espace pour les enregistrements de connexions* sous *Travail en arrière-plan* (utilisé sur la limite, le plus ancien enregistrement, la dernière suppression à cause de l’espace) et les notes ci-dessus. `GET /api/retention/connection-records` renvoie les mêmes chiffres ; `PUT` fixe la valeur ([API](api.md)). Avec les bornes par appareil des relations et des noms (512 relations et 1 024 noms par appareil), la valeur par défaut est rarement atteinte par eux ; ce sont les lignes de connexion qui la remplissent.

### Lignes de connexion

À partir de la 4.9.0, DENIS enregistre une **ligne de connexion** : une ligne stockée par période d’activité d’un appareil avec un service distant (appareil, autre côté, transport, port de service, début, durée, octets et paquets, le protocole lu dans le contenu). Une période se termine après 60 secondes de silence de son service et est coupée après une heure (la ligne suivante dit qu’elle la continue). Les lignes sont faites à partir des fenêtres de flux de dix secondes que l’analyse a déjà, après la capture. La seule chose que la capture ajoute pour elles est une note du **port source** : pour le premier paquet de chaque appareil, autre côté, transport et port de service dans une fenêtre, le port du côté client (le port propre de l’appareil quand il a ouvert la connexion, celui de l’autre côté quand c’est l’autre côté). Une ligne prend le port source de son premier paquet et porte la note *d’autres ports source possibles*, parce que les paquets suivants ne sont pas comparés (documenté). La note n’est faite que tant que les lignes sont enregistrées, ne coûte rien pour les autres paquets, et ne change rien d’autre à ce que la capture enregistre. Les lignes écrites avant l’existence de cette note, les lignes de trafic entre deux appareils et les lignes d’agents n’ont pas de port source. Le sens d’une ligne n’est connu que pour le trafic entre deux appareils (confirmé quand la poignée de main a été vue). La page [Trafic](traffic.md) les liste (*Connexions*).

* **Seulement tant que le réglage d’espace supprime les plus anciens.** Les lignes ne sont enregistrées que tant que *Espace pour les enregistrements de connexions* est en mode `delete` et que son interrupteur *Enregistrer chaque connexion* est activé (par défaut). Une installation mise à niveau depuis une version sans le réglage, qui ne fait qu’avertir, n’enregistre **aucune** ligne avant qu’un administrateur confirme le réglage, pour qu’elle ne puisse pas remplir son disque ; Santé le dit (`connection_lines_not_confirmed`).
* **La capture et les alertes ne les attendent jamais.** L’analyse remet les enregistrements de chaque fenêtre à une file d’au plus 131 072 éléments et continue ; un rédacteur en arrière-plan les écrit toutes les 2 secondes en courtes transactions (500 lignes par transaction). Quand la file est pleine, son élément **le plus ancien** part, de sorte que la liste atteint toujours le présent et que la lacune est un seul tronçon du passé. Au plus *n* nouvelles lignes par seconde sont prises (`lines_per_second`, 2 000 par défaut, 100 à 50 000) ; ce qui dépasse est compté comme perdu. Une ligne encore ouverte 30 secondes après son début est écrite ouverte et mise à jour une fois à sa fin. Quand DENIS s’arrête, ce qui est encore en file est écrit, et une ligne ouverte est écrite ouverte et le reste (sa fin n’a pas été vue) ; cette dernière écriture a 3 secondes, et ce qu’elle n’a pas pu écrire d’ici là est compté comme perdu (`shutdown`).
* **Chaque perte est comptée avec sa raison et son heure :** `queue_full`, `rate`, `write_failed` (une transaction qui a échoué n’est pas répétée), `device_unknown` (un appareil pas encore enregistré, qui ne reçoit pas non plus de relation), `window_dropped` (une fenêtre de flux que l’analyse n’a jamais jugée), `shutdown` (DENIS s’est arrêté avant la fin de la dernière écriture), `paused` (des enregistrements arrivés pendant la pause du rédacteur). Elles sont gardées par minute et par raison (`connection_line_loss`), de sorte que la réponse Trafic dit où des enregistrements manquent (`lost`). Une perte est écrite par l’exécution suivante du rédacteur (dans les 2 secondes environ) aussi quand aucun enregistrement ne la suit. Après trois exécutions échouées d’affilée du rédacteur, l’enregistrement se met en pause pendant cinq minutes (`connection_lines_paused`), de même qu’il le fait, avant d’écrire, tant que le disque d’une base SQLite a moins de 1 Gio de libre ; les enregistrements de ces minutes sont comptés perdus comme `paused`.
* **Ce que comptent les compteurs.** `offered` compte les **enregistrements de fenêtre** remis à la file (un par appareil, service et fenêtre de dix secondes ; pas des lignes, ni les marqueurs de fin de fenêtre que porte aussi la file). Chacun soit commence une ligne (`started`, qui compte aussi la ligne qui continue une ligne coupée après une heure), soit est replié dans une ligne déjà ouverte (`merged`), soit dépasse le débit (`rate`), soit est abandonné d’une file pleine (`queue_full`), soit attend encore dans la file, de sorte que `offered = started + merged + rate + queue_full + queued`. `written` compte les lignes insérées (une ligne ouverte sur plusieurs fenêtres est une seule ligne) ; `device_unknown` et `window_dropped` sont des enregistrements qui n’ont jamais atteint la file.
* **Santé** montre la ligne *Lignes de connexion* (écrites, file, lignes ouvertes, perdues dans la dernière heure et depuis le démarrage par raison, la dernière perte) et l’avertissement `connection_lines_lost` quand des enregistrements ont été perdus dans la dernière heure ; `/metrics` a `denis_connection_lines_offered_total` (enregistrements de fenêtre, comme `offered`), `denis_connection_lines_started_total`, `denis_connection_lines_merged_total`, `denis_connection_lines_written_total`, `denis_connection_lines_lost_total{reason}` et `denis_connection_lines_queue_items`.
* **Taille et sauvegardes.** Une ligne prend environ 100 octets sur SQLite avec ses deux index (mesuré sur des lignes synthétiques) : 1 000 nouvelles connexions par seconde font environ 0,36 Go par heure. Les lignes sont dans la base principale mais **pas dans ses sauvegardes** ([Sauvegarde et restauration](#sauvegarde-et-restauration)) : une restauration les démarre vides. Elles sont gardées pendant la période générale de conservation et supprimées plus tôt par la limite d’espace, avant les relations et les noms.
* **Qui les lit.** Les mêmes personnes que la page Trafic ; jamais un jeton d’API. Les lignes d’un appareil sont supprimées après l’appareil (par la passe d’espace). Pour arrêter l’enregistrement, désactivez *Enregistrer chaque connexion* (`PUT /api/retention/connection-records` avec `"lines": false`) ; ce qui a été enregistré reste jusqu’à ce que la conservation ou la limite d’espace le retire.
* **La carte dans les Réglages.** *Réglages → Données → Lignes de connexion* (un administrateur de toute l’installation) a l’interrupteur *Enregistrer chaque connexion*, le champ *Au plus autant de nouveaux enregistrements par seconde* (100 à 50 000) et un **Enregistrer**. Au-dessus, elle dit avec des mots ce que DENIS fait maintenant : *Enregistrement en cours*, *En pause* (après des échecs d’écriture répétés ou tant que le disque est presque plein, pendant cinq minutes) ou *Désactivé* avec la raison (désactivé, le réglage d’espace ne fait qu’avertir et n’est pas encore confirmé, ou pas encore décidé). En dessous se trouvent les compteurs de Santé (écrites, commencées, repliées dans une ligne ouverte, en attente, offertes, ouvertes, perdues depuis le démarrage par raison et dans la dernière heure). Enregistrer envoie la limite d’espace et le mode tels qu’ils sont enregistrés et ne change ni l’un ni l’autre, avec la révision du réglage qu’il a lue : quand un autre administrateur a enregistré le réglage entre-temps, l’enregistrement est refusé (`record_space_changed`) et rien n’est écrasé ; relisez la carte et enregistrez de nouveau. Un plafond qui n’est pas un nombre entier de 100 à 50 000 (vide, décimal) est signalé au champ et rien n’est envoyé. Deux enregistrements ne laissent jamais l’enregistrement dans un autre état que celui enregistré : un enregistrement et la bascule de l’enregistrement qui le suit forment une seule étape par locataire. Elle ne peut pas être utilisée avant que le réglage d’espace soit décidé. La carte dit aussi que les lignes sont dans la base principale, comptent dans l’espace pour les enregistrements de connexions et ne sont pas dans les sauvegardes.
* **Les supprimer toutes d’un coup.** *Réglages → Données → Lignes de connexion → Supprimer toutes les lignes de connexion* (un administrateur de toute l’installation ; jamais un jeton d’API, jamais par le canal MSP) supprime toutes les lignes écrites jusque-là et l’enregistrement des pertes comptées jusque-là, après une confirmation, **y compris les lignes gardées pour les alertes et incidents** (c’est une suppression explicite, pas la limite d’espace). Les [enregistrements déjà gardés avec les alertes](alerting.md#les-connexions-derrière-une-alerte) restent (4.10.0). Cela ne peut pas être annulé. Elle s’exécute en arrière-plan par blocs de 2 000 avec une pause de 15 ms, l’enregistrement et la capture continuent donc ; quand elle est terminée, elle est auditée comme `connection_lines.delete_all` avec le nombre de lignes et Santé montre de nouveau l’espace (la requête elle-même est auditée aussitôt, `connection_lines.delete_all.started`, de sorte qu’un arrêt avant la fin la laisse enregistrée). Les relations et les noms recherchés restent. Sa limite est fixée à son démarrage : l’enregistrement des pertes est vidé aussitôt, dans la même transaction qui note la ligne la plus récente, de sorte que les lignes écrites et les enregistrements perdus pendant qu’elle s’exécute restent (aussi un compte ajouté à une minute qui était là avant). Une requête interrompue avant que la suppression ait commencé (le navigateur est parti) ne bloque pas la suivante.

Quatre autres périodes appartiennent aux fonctions de santé de la 4.6.0. Chacune est une clé du réglage de conservation enregistré, a ses propres bornes et valeur par défaut, et est lue à part : une valeur hors plage est lue comme la valeur par défaut de cette clé et n’en fait jamais retomber une autre. Les valeurs par défaut sont un meilleure estimation, non mesurées. Une ligne de réglages illisible n’élague rien pendant ce cycle. **Toutes les cinq peuvent être réglées sous *Conservation des données* dans la console et par `PUT /api/retention` (administrateurs) ; un enregistrement garde les clés qui ne lui ont pas été données.**

| Clé | Ce qu’elle garde | Plage | Par défaut |
|---|---|---|---|
| `port_history_days` | échantillons bruts de trafic et d’erreurs des ports de commutateurs | 1 à 30 jours | 8 |
| `port_rollup_days` | les chiffres horaires des ports et des commutateurs (long historique, jusqu’à un an) | 30 à 400 jours | 90 |
| `check_history_days` | les exécutions brutes des [contrôles de service](service-checks.md) | 1 à 30 jours | 8 |
| `check_rollup_days` | les chiffres horaires des contrôles de service | 30 à 800 jours | 400 |
| `config_history_days` | les événements de [changements de configuration](config-changes.md) | 30 à 1 825 jours | 400 |

Les échantillons bruts des ports ne sont supprimés que pour les heures déjà agrégées (voir [Commutateurs](switches.md#lhistorique-et-sa-taille)). Les tables horaires des ports sont plafonnées à 5 000 000 de lignes et les événements de configuration à 100 000 lignes, les plus anciennes partant d’abord.

Gardés sans limite de temps (documenté, non élagués par aucune période) : le journal d’audit, l’enregistrement des appareils fusionnés (il fait correspondre l’ancien identifiant d’un appareil fusionné à celui qu’il est devenu), l’historique des changements de segmentation, et les jetons d’API, jetons d’agents et abonnements push révoqués. Ils grossissent avec ce que font les gens, pas avec le trafic. Des résultats des tests de connexion lancés à la main, les 200 plus récents sont gardés, les plus anciens partant d’abord.

## Le registre des appels MCP (4.8.0, expérimental)

Quand les assistants IA (MCP) sont activés, chaque appel d’outil est une ligne dans `<data directory>/tenants/<customer id>/mcp-calls/calls-<day>-<start>-<random>.jsonl` (`default` pour une installation sans clients ; dossier mode 700, fichiers mode 600). Un nouveau fichier commence à chaque démarrage de DENIS, au changement de jour UTC et à 8 Mio. Les fichiers sont supprimés quand ils sont plus anciens que la durée de conservation de la carte (90 jours par défaut, 7 à 730) et, les plus anciens d’abord, quand le dossier du client dépasse 256 Mio ; chaque suppression est une ligne d’audit `mcp.log_pruned`. Un arrêt ordinaire de DENIS ferme le fichier ouvert avec une ligne d’audit `mcp.log_closed` ; un fichier qu’un processus planté a laissé ouvert est vérifié et fermé au démarrage suivant (`unclean: true` quand sa dernière ligne était coupée).

**Les fichiers d’appels ne sont pas dans une sauvegarde de base**, et une restauration ne les ramène pas. Ajoutez le dossier à votre sauvegarde de fichiers si vous voulez les garder. Si le dossier ne peut pas être écrit (pas de place, mauvais propriétaire ou mode, un lien à sa place), les appels d’outils sont refusés avec `mcp_log_unavailable` et Santé le dit ; rien d’autre dans DENIS n’est touché. Détails : [Assistants IA (MCP)](mcp.md#le-registre-de-chaque-appel).

## Le récepteur de comptabilité RADIUS (4.6.0, expérimental)

Le seul port UDP entrant de DENIS ; désactivé par défaut. Ce qu’il accepte et pourquoi il est sûr de le laisser désactivé est dans [Sécurité](security.md#le-récepteur-de-comptabilité-radius-460-expérimental). Comment le configurer, sur DENIS et sur les équipements, est dans [Comptabilité RADIUS](radius-accounting.md).

* **Activation.** Un administrateur liste les sources (une adresse IP et un secret partagé d’au moins 16 caractères chacune, au plus 64 sources), choisit l’adresse d’écoute (par exemple l’adresse de cette machine et le port 1813) et active le récepteur ; cela redemande le mot de passe et est audité. Aussitôt (bien moins d’une seconde), le journal du service dit `RADIUS accounting: receiving on udp <address> from <n> source(s)`. Pointez ensuite les équipements vers cette adresse comme un serveur de comptabilité de plus. Votre pare-feu doit laisser l’UDP des sources listées atteindre ce port.
* **Quand il ne peut pas ouvrir l’adresse** (utilisée, pas une adresse de cette machine, `0.0.0.0` sans le choix explicite), le journal dit `RADIUS accounting: cannot listen on udp ...` une fois avec la raison ; DENIS continue et réessaie toutes les quelques secondes.
* **Changer une source ou un secret** prend effet aussitôt (bien moins d’une seconde) : le récepteur cesse de recevoir, enregistre et répond aux enregistrements déjà reçus (au plus deux secondes), et rouvre son port avec la nouvelle liste. Les enregistrements envoyés pendant ce redémarrage sont renvoyés par les équipements.
* **Le désactiver** ne demande pas de mot de passe ; le port est fermé aussitôt (bien moins d’une seconde), après que les enregistrements déjà reçus sont enregistrés et ont reçu réponse. Les sessions déjà enregistrées restent, deviennent périmées quand plus rien n’est entendu et se terminent d’elles-mêmes après sept jours de silence.
* **Conservation.** Les sessions terminées sont gardées pendant `history_days` (30 par défaut, 1 à 365) des réglages propres du récepteur, et au-delà de 200 000 lignes les plus anciennes terminées partent d’abord ; les sessions ouvertes ne sont jamais élaguées. La passe de conservation horaire le fait (au plus 10 000 lignes par passe) ; une ligne de réglages illisible ne supprime rien cette heure.
* **Après une restauration**, les secrets partagés ne sont pas dans la sauvegarde : saisissez chacun à nouveau, sinon les enregistrements de cette source ne sont pas lus (ils sont abandonnés et comptés).
* **Haute disponibilité :** seul le nœud principal exécute les tâches, lui seul écoute donc (meilleure estimation que rien de plus n’est nécessaire : les équipements doivent envoyer à l’adresse qui suit le principal ; non testé sur une paire).
* **4.6.0 : l’installation principale uniquement.**

## Superviser DENIS lui-même (Prometheus)

`GET /metrics` expose des nombres et l’état de santé au format texte de Prometheus : appareils (total, en ligne, par type), alertes ouvertes par gravité, constats par gravité, temps d’apprentissage restant, sites distants et depuis combien de temps chacun a rapporté, exports et canaux de notification en échec, mode maintenance, durée de fonctionnement. Il ne contient **aucun nom d’appareil, adresse ou texte d’alerte**. Une seule collecte est calculée à la fois : une collecte qui arrive pendant qu’une autre est calculée l’attend et reçoit le même texte.

Il demande la même connexion que la console. Les nombres portent sur tous les sites, seul quelqu’un qui peut lire tous les sites les reçoit donc : une personne tenue à l’écart d’un site, ou un jeton créé par une telle personne, reçoit `403`. Pour Prometheus, créez un **jeton d’API de lecteur** (*Utilisateurs* → jetons d’API) depuis un compte qui lit tous les sites et donnez-le comme jeton porteur :

```yaml
scrape_configs:
  - job_name: denis
    scheme: https
    authorization:
      credentials: dnt_…            # the token, ideally from a file: credentials_file
    static_configs:
      - targets: ["denis.example.com"]
```

Alertes utiles : `denis_channel_failing == 1` (un canal de notification est cassé ; l’étiquette `channel` est le nom du canal, et depuis la 4.6.2 l’étiquette `channel_id` porte son identifiant, comme dans les Réglages), `denis_metrics_section_failed` (4.10.1 : une partie des métriques, nommée par l’étiquette `section`, n’a pas pu être lue et est omise de cette collecte), `denis_export_failing == 1` (l’étiquette `export` dit lequel : `openobserve` ou `siem`), `denis_site_last_report_age_seconds > 900` (un site distant s’est tu), `denis_alerts_unacknowledged{severity="high"} > 0`, `denis_health_warnings > 0` (la page Santé a quelque chose à dire : elle compte chaque avertissement que la page liste pour un administrateur de tous les sites, RADIUS, contrôles de service, surveillance de configuration, liaison MSP, règles bruyantes et mises à jour compris à partir de la 4.6.2 ; `denis_health_warnings_by_level{level="warning"}` ne compte que ceux qui colorent en rouge la pastille de Santé, et `{level="advisory"}` ceux d’entretien), `denis_channels_unreadable == 1` (à partir de la 4.6.2 : les canaux de notification enregistrés ne peuvent pas être lus, par exemple après une restauration avec une autre clé secrète, aucun avis n’est donc envoyé ; la collecte continue sans les jauges des canaux), `denis_backup_age_seconds > 172800` (pas de sauvegarde depuis deux jours), `denis_capture_dropped_packets` en hausse (la capture ne suit pas). Également exposés : `denis_database_bytes`, `denis_disk_free_bytes`.

Jauges et compteurs pour les conditions de la section suivante : `denis_capture_parser_panics`, `denis_panics_caught_total{stage="capture_parse|capture_thread|flow_detection|new_asset_detection|detector_tick|agent_ingest"}` (chaque panique que DENIS a rattrapée et à laquelle il a survécu ; tout ce qui dépasse 0 est un bogue à signaler ; les compteurs de tout le processus comme celui-ci n’ont leurs valeurs que sur la console propre de l’installation ; la console d’un locataire les liste sans valeur), `denis_signal_buffer_saturated`, `denis_clock_skewed_agents`, `denis_snmp_incomplete_switches`, `denis_notifications_dropped`, et, pour les décodeurs industriels de couche 2, `denis_ot_sv_sampled_out_total` (trames Sampled Values écartées par l’échantillonnage d’une par seconde) et `denis_ot_l2_appid_refused_total` (blocs de contrôle refusés parce qu’un appareil a déjà le maximum qu’il conserve), et pour les fragments IP du trafic industriel `denis_ot_fragments_reassembled_total`, `denis_ot_fragments_dropped_total{reason="timeout|limit|overlap|oversize|tiny|malformed|truncated"}`, `denis_ot_fragments_duplicate_total` et `denis_ot_checksum_mismatch_total{reassembled="false|true"}` (messages industriels avec une somme de contrôle TCP/UDP fausse, tout de même décodés ; voir les limites du guide OT). À partir de la 4.6.2 aussi `denis_industrial_decoding` (`1` tant que la capture propre de cette console décode les protocoles industriels, `0` tant que c’est désactivé), `denis_new_asset_queue_depth` (vidages d’inventaire en attente de la détection de nouveaux appareils ; au-delà de son plafond, les plus récents ne gardent que leurs nouveaux appareils) avec `denis_new_asset_queue_trimmed_total` (vidages dont les autres signaux ont été abandonnés parce que la détection de nouveaux appareils était trop en retard). À partir de la 4.7.0, la file est aussi limitée par la taille : `denis_new_asset_queue_bytes` (les octets estimés des vidages en attente ; au-delà d’environ 64 Mio estimés, les plus récents ne gardent que leurs nouveaux appareils, comme au-delà de 512 vidages ; le chiffre est une estimation, pas une limite stricte de la mémoire de la file), `denis_new_asset_queue_trimmed_by_bytes_total` (des vidages réduits, ceux réduits à cause de leur taille) et `denis_new_asset_queue_dropped_total{kind="signals|signals_v6|identity"}` (les enregistrements abandonnés par les vidages réduits). Aussi `denis_topology_ambiguous_mac_total` (une adresse matérielle vue sur un commutateur lié à aucun site, que partagent des appareils de deux sites ou plus : rien n’y a été attaché).

Pour les commutateurs que lit DENIS (4.6.0, santé des ports) : `denis_switch_read_fail_streak{switch="<id>"}`, les tentatives échouées d’affilée de lire un commutateur depuis ce serveur (cela dit que ce serveur n’a pas eu de réponse, pas que le commutateur est en panne ; un échantillon par commutateur de la liste), et `denis_switch_read_lag_seconds{switch="<id>"}`, le retard avec lequel la dernière lecture planifiée d’un commutateur a commencé (pas d’échantillon pour un commutateur sans lecture planifiée). L’étiquette est l’identifiant du commutateur, jamais son adresse ni sa communauté. Alertes utiles : `denis_switch_read_fail_streak >= 3` (le moment où « impossible à lire » s’ouvre), `denis_switch_read_lag_seconds > 600` (avec l’intervalle par défaut de 5 minutes : plus de deux intervalles de retard, comme l’avertissement de Santé). Voir [Lecture des commutateurs](#lecture-des-commutateurs-santé-des-ports-460).

Pour les contrôles de service (4.6.0) : `denis_checks_runs_total{outcome}` (exécutions depuis le démarrage par résultat : `ok`, `slow`, `wrong_answer`, `warning`, `no_answer`, `not_run`), `denis_checks_state{state}` (combien de contrôles sont dans chacun des quatre états, sans échantillon par contrôle), `denis_checks_skipped_total` (exécutions qui ont attendu parce que trop étaient en cours) et `denis_checks_last_pass_seconds` (secondes depuis que la tâche a terminé une passe ; pas d’échantillon avant la première ; une valeur qui ne cesse de croître signifie que la tâche s’est arrêtée). Pour les changements de configuration : `denis_config_events_total{kind}` (`changed`, `saved`, `restart_unsaved`, `log_reset`) et `denis_config_unsaved` (commutateurs dont les changements ne sont pas enregistrés). Les noms et adresses ne sont jamais des étiquettes.

Par interface de capture (étiquette `iface`) : `denis_capture_dropped_packets_by_iface` (abandonnés entre le noyau et DENIS) et `denis_capture_if_dropped_packets` (abandonnés par la carte réseau ou son pilote avant que la capture les voie ; le `denis_capture_dropped_packets` sans étiquette reste le total), `denis_capture_unparsed_frames_total` (trames IPv4, ARP ou IPv6 dont l’en-tête n’a pas pu être lu), `denis_capture_truncated_frames_total` (trames tronquées par la capture) et `denis_capture_oversize_frames_total` (trames plus longues que ce que le réseau transporte : la carte fusionne des paquets, voir [Déploiement, délestage en réception](deployment.md#délestage-en-réception-grolro-sur-linterface-de-capture)), et, tant qu’IPv6 est désactivé, `denis_capture_ipv6_while_off_packets` (paquets IPv6 dans le dernier échantillon de 10 secondes). `denis_ot_unclassified_segments_total` compte les segments TCP sur un port industriel qu’aucun décodeur n’a reconnus (pour CODESYS et HART-IP, le second segment d’un message plus long compte aussi, parce que DENIS ne suit pas leurs messages d’un segment à l’autre).

Paquets en double par source de capture (étiquette `source`, le nom de l’interface ; 4.3) : une session SPAN qui met en miroir les deux sens de deux ports remet à DENIS chaque paquet entre eux deux fois. DENIS compte ces copies et n’en retire aucune (Réglages → Capture → Paquets en double, activé par défaut, appliqué aussitôt). `denis_capture_dedup_checked_total` (trames IPv4, IPv6 et industrielles de couche 2 examinées), `denis_capture_duplicates_total` (copies d’un paquet ordinaire dans la fenêtre, 2 ms par défaut), `denis_capture_ot_duplicates_total` (copies d’une trame industrielle : GOOSE, Sampled Values, PROFINET ou un port industriel, comptées à part et à ne jamais retirer) et `denis_capture_dedup_evicted_total` (entrées que la table fixe de 65 536 par source a abandonnées alors qu’elles étaient encore dans la fenêtre) ; `denis_capture_dedup_observing` vaut 1 pendant le comptage. Une copie est le même paquet IP (le TTL ou la limite de sauts, le DSCP/ECN, la somme de contrôle de l’en-tête et l’étiquette VLAN peuvent différer : le même paquet vu de part et d’autre d’un routeur), avec le même en-tête L4 et les 64 premiers octets de charge utile. Une retransmission TCP arrive généralement des centaines de millisecondes plus tard et n’est pas une copie. Avec la suppression activée, les paquets dont les octets ne peuvent pas prouver qu’ils sont des copies sont comptés mais jamais retirés : chaque paquet IPv6, IPv4 avec l’ID de paquet 0, l’UDP sans somme de contrôle qui transporte plus de 64 octets, les segments TCP sans charge utile et les fragments IP. Santé avertit (`W_DUPLICATES`) quand plus de 5 % des paquets reçus par une interface au cours de la dernière minute étaient des copies, sauf si l’interface les retire. Depuis la 4.3.0, un administrateur peut activer la suppression par interface (`denis_capture_dedup_removed_total` : trames retirées avant l’analyse, jamais une trame industrielle) et fusionner les copies entre les interfaces de capture d’un DENIS (`denis_capture_dedup_merged_total` et, par paire, `denis_capture_dedup_merged_pair_total{source,kept}`) ; voir [Paquets en double d’un miroir](deployment.md#paquets-en-double-dun-miroir). Une soupape de sécurité repasse la suppression au comptage (`W_DEDUP_AUTO_OFF`, audité `capture.dedup.auto_off`). Le coût est mesuré par `cargo run --release --example capture_dedup_bench`.

### Quand la base de données ne suit pas

DENIS écrit dans la base ce qu’il a appris sur les appareils toutes les deux secondes. Cette écriture s’exécute sur son propre thread, de sorte qu’un disque ou une base lents n’empêchent pas DENIS de lire les paquets : les observations continuent d’être prises en compte, et les appareils qui ont changé sont écrits au tour suivant (plusieurs changements d’un appareil deviennent une seule écriture). Si l’écriture est encore en cours quand le tour suivant arrive, ce tour est sauté et compté. Ce n’est que quand la file entre la capture et le reste de DENIS se remplit que la capture doit attendre, et la carte réseau peut alors abandonner des paquets.

Ces compteurs rendent cela visible, séparément des paquets abandonnés par le noyau (`denis_capture_dropped_packets`) :

| Métrique | Signification |
|---|---|
| `denis_capture_not_read_total{reason}` | Ce que la capture n’a pas transmis à l’inventaire et aux règles. `sender` : un appareil a nommé plus d’adresses en cinq secondes que ce qui est lu d’un appareil (les revendications de l’adresse d’un routeur sont toujours lues). `full` : plus d’émetteurs qu’on n’en retient à la fois, comme dans une inondation d’adresses inventées. `ipv6_chain` : un paquet IPv6 avec plus de 16 en-têtes d’extension ; son flux est gardé sans ports. |
| `denis_observation_queue_full_total` | Fois où la capture a dû attendre parce que la file vers le reste de DENIS était pleine. En hausse : la base ou le disque est trop lent pour le trafic. |
| `denis_flow_windows_dropped_total` | Fenêtres de trafic de dix secondes non jugées parce que la détection n’a pris aucune fenêtre pendant une minute (bloquée, pas lente). Chacune manque dans les vues de trafic et est enregistrée comme une lacune de couverture. Depuis la 4.8.0, une fenêtre attend d’abord de la place. |
| `denis_flow_windows_waited_total` | Fenêtres de trafic qui ont attendu de la place parce que la détection avait 256 fenêtres de retard (4.8.0). Tant qu’une fenêtre attend, la capture attend aussi. |
| `denis_analysis_gaps_total`, `denis_analysis_late_items_total` | Lacunes de couverture enregistrées depuis le démarrage (périodes non analysées : trames perdues avant que la capture les lise, une capture calée ou arrêtée, une interface désactivée, une fenêtre non jugée ; Santé liste les plus récentes), et observations d’une capture calée arrivées après que l’analyse avait dépassé leur heure (analysées quand même). |
| `denis_flow_detection_windows_total`, `denis_flow_detection_seconds_last`, `denis_flow_detection_seconds_max`, `denis_flow_detection_seconds_sum` | Fenêtres de trafic vérifiées par les règles de détection, et le temps qu’ont pris la dernière, la plus lente et toutes. La détection s’exécute sur son propre thread, une vérification lente retarde donc les alertes mais n’arrête jamais la capture. |
| `denis_flow_window_lag_seconds`, `denis_flow_window_queue_depth` | Le retard avec lequel la dernière fenêtre de trafic a été vérifiée (secondes après sa fermeture, mesurées à partir de l’heure de capture de ses paquets) et combien de fenêtres attendaient. Un retard qui ne cesse de croître signifie que la détection est plus lente que le trafic ; à 256 fenêtres en attente, les suivantes attendent de la place, et la capture avec elles. |
| `denis_analysis_delay_seconds` | De combien l’analyse est en retard sur le réseau : l’heure actuelle moins l’heure de capture jusqu’à laquelle le collecteur a analysé (0 tant qu’aucun paquet n’a été capturé pendant 30 secondes). Proche de zéro normalement ; il croît pendant que DENIS rattrape après une rafale. DENIS juge chaque paquet selon l’heure à laquelle il a été capturé, un retard est donc censé rendre les alertes plus tardives, pas différentes ; une fenêtre de trafic que la détection n’a pas prise en une minute (`denis_flow_windows_dropped_total`) manque et est enregistrée comme lacune, et les rapports des agents distants sont jugés sur l’horloge propre du serveur. Avec plusieurs interfaces de capture, il est mesuré jusqu’à la plus en retard. |
| `denis_ot_conversations_dropped_total`, `denis_ot_control_conversations_dropped_total` | Messages industriels non comptés parce que la table de conversations d’une fenêtre de dix secondes était pleine, et combien étaient des commandes de contrôle (gardées en premier, donc normalement zéro). La page Santé avertit tant que le premier dépasse zéro. |
| `denis_ot_stream_carried_total`, `_completed_total`, `_gaps_total`, `_oversize_total`, `_duplicates_total`, `_capped_total`, `_evicted_total` | Ce qu’a fait le suivi des messages des protocoles industriels : messages incomplets gardés pour le segment TCP suivant et complétés, suites perdues à cause de paquets manquants ou désordonnés, messages trop longs pour être lus, segments en double exacts ignorés, segments avec plus de messages qu’on n’en lit, et états de connexion oubliés parce que trop étaient ouverts. Santé avertit dès un plafonné ou évincé, et à partir de mille lacunes ou messages trop longs. |
| `denis_db_flush_total`, `denis_db_flush_failures_total`, `denis_db_flush_overruns_total` | Écritures d’appareils faites, échouées (leurs lignes sont gardées et réessayées), et tours sautés parce que l’écriture précédente était encore en cours. |
| `denis_db_flush_seconds_last`, `denis_db_flush_seconds_max`, `denis_db_flush_seconds_sum` | Le temps qu’ont pris la dernière, la plus lente et toutes les écritures d’appareils. Une écriture régulièrement proche de deux secondes est le signe qu’il faut regarder le disque. |
| `denis_inventory_flush_snapshot_seconds_last`, `denis_inventory_flush_snapshot_seconds_max` | Combien de temps DENIS a tenu la liste des appareils verrouillée pour copier les appareils modifiés pour une écriture (la dernière et la plus longue depuis le démarrage). Tant qu’il la tient, aucune observation n’est retirée de la file ; une copie régulièrement de plus de quelques dizaines de millisecondes sur un miroir chargé vaut la peine d’être signalée. |
| `denis_capture_busy_ratio{iface}` | La part du temps que le worker de chaque interface de capture passe sur des paquets plutôt qu’à attendre le suivant (0 à 1, estimée sur un paquet sur 1 024 ; 0 après une demi-seconde calme). Proche de 1, le worker ne suit pas l’interface et le noyau abandonne des paquets : comparez avec `denis_capture_dropped_packets_by_iface`. |
| `denis_capture_worker_packets_total{iface,worker}`, `denis_capture_worker_dropped_total{iface,worker}`, `denis_capture_worker_busy_ratio{iface,worker}`, `denis_capture_worker_queue_wait_seconds_total{iface,worker}` | 4.8.0 : par processus de capture d’une interface (un avec un processus ; plusieurs avec `--capture-workers`, voir [Processus de capture](deployment.md#processus-de-capture--une-interface-lue-par-plusieurs-cœurs-de-processeur-linux)) : trames lues et trames que son anneau a abandonnées depuis l’ouverture de l’interface, sa part d’occupation, et le temps qu’il a attendu de la place dans la file d’observation. Un processus proche de 1 alors que les autres sont inactifs signifie que le trafic arrive sur une seule paire d’adresses. |

### Ce que coûte chaque règle de détection

Chaque règle de détection est mesurée, par exécution : une fenêtre de trafic de dix secondes d’une interface de capture, une écriture de la liste des appareils (toutes les deux secondes) ou un rapport d’un agent. La mesure est de deux lectures d’horloge par règle et par exécution (par appareil pour les règles de trafic), jamais par paquet, et elle est gardée dans de simples compteurs ; les threads de capture n’y participent pas. La page Santé la montre sous **Règles de détection** (temps par exécution, la plus longue des cinq dernières minutes, le budget, la dernière alerte et l’état de chaque règle), et `/metrics` l’exporte avec l’étiquette `rule` :

| Métrique | Signification |
|---|---|
| `denis_rule_evaluations_total{rule}` | Exécutions dans lesquelles la règle a été vérifiée. |
| `denis_rule_records_total{rule}` | Enregistrements qu’elle a examinés (enregistrements de trafic, DNS, industriels ou est-ouest, signaux, appareils). |
| `denis_rule_eval_seconds_total{rule}` | Le temps que cela a pris, au total. |
| `denis_rule_window_seconds_last{rule}`, `denis_rule_window_seconds_max{rule}` | Le temps de sa dernière exécution, et la plus longue exécution des cinq dernières minutes. |
| `denis_rule_budget_seconds{rule}` | Son budget par exécution (voir ci-dessous). |
| `denis_rule_errors_total{rule}` | Échecs rattrapés dans le code de la règle. Son résultat pour ces données est perdu ; les autres règles continuent. |
| `denis_rule_skipped_total{rule}` | Exécutions où elle a été sautée parce qu’elle est en pause. |
| `denis_rule_budget_trips_total{rule}` | Fois où elle a été mise en pause, ou signalée, pour lenteur. |
| `denis_rule_paused{rule}` | 1 tant qu’elle est en pause (seulement pour les règles qui peuvent l’être). |
| `denis_rule_alerts_total{rule}` | Alertes qu’elle a levées depuis le démarrage (chaque règle, les périodiques aussi). |
| `denis_detection_breaker_enabled` | 1 tant qu’une règle IT intégrée trop lente peut être mise en pause (réglage des règles IT intégrées `pause_rule`). |
| `denis_detection_breaker_own_enabled` | 1 tant qu’une de vos propres règles (IT) peut être mise en pause (réglage de vos propres règles `pause_rule`). |
| `denis_detection_breaker_industrial_enabled` | 1 tant qu’une règle industrielle non critique pour la sécurité peut être mise en pause (réglage des règles industrielles `pause_rule`). |

Certaines règles partagent un même morceau de code, qui est alors mesuré une fois, sous le nom de cette partie partagée : `flow_baselines` (nouvelle destination, nouvelle destination en IPv6, nouveau port, volume, heures inhabituelles, protocole industriel vers Internet), `passive_dns` (résolveur DNS changé), `ot_conversations` (toutes les règles de conversations industrielles, vos propres règles OT comprises), `link_signals` (règles ARP, NDP, DHCP et annonces de routeur, balayages d’hôtes), `identity` (empreinte changée, conflit GOOSE) et `new_device` (nouveaux appareils et la règle des rafales). Les règles qui s’exécutent selon une planification (appareil silencieux, agent hors ligne, les règles des commutateurs) sont comptées quand elles lèvent une alerte mais ne sont pas chronométrées.

**Budgets.** Chaque règle a un budget par exécution, fixé par sa classe de coût dans un seul tableau (`src/detect/meter.rs`, `RULE_TABLE`), avec les chiffres de l’analyse de performance :

| Classe de coût | Budget par exécution | Utilisée par |
|---|---|---|
| bon marché | 1 ms | nouvelles règles avec une quantité fixe de travail par enregistrement |
| modérée | 5 ms | nouvelles règles qui gardent un état dans le temps |
| client | 50 ms | toutes vos propres règles IT ensemble (`it_watch`), toutes vos propres règles OT ensemble |
| intégrée | 250 ms | les règles de DENIS 4.2 et antérieur, et les parties partagées ci-dessus |

### Quand une règle est mise en pause ou la détection surchargée

Une règle **déclenche la protection** quand une seule exécution prend plus de **4 fois** son budget dans **3 de ses 6 dernières exécutions** (les exécutions où elle n’a pas été vérifiée ne comptent pas). Une seule exécution lente, après une rafale de trafic par exemple, ne la déclenche jamais.

**Ce qui se passe alors est votre choix** (page Règles, l’encadré **Protection des performances** en haut ; les administrateurs le modifient et c’est audité, tous les autres le lisent ; Santé, Règles de détection, y renvoie avec **Modifier les réglages de protection** et n’a pas de seconde copie des commandes). Il y a trois réglages, un par sorte de règle, chacun avec une explication simple et une note (i) :

| Ligne sur la page Règles | Réglage | Choix | Par défaut |
|---|---|---|---|
| **Règles IT intégrées** (les règles livrées avec DENIS) | `detection.overload_policy` | **Mettre en pause la règle qui surcharge la détection (recommandé : protège la capture des paquets)** (`pause_rule`), ou **Laisser toutes les règles fonctionner et accepter que des paquets puissent être perdus** (`accept_drops`) | `pause_rule` |
| **Vos propres règles IT** (les règles réseau que vous avez définies, `it_watch`) | `detection.overload_policy_own` | les deux mêmes choix | `pause_rule`, et tant qu’il n’est pas enregistré il suit le réglage des règles intégrées |
| **Règles industrielles (OT)** (avancé : chaque règle `ot_*`, aussi celles que vous avez définies vous-même, `ot_command_watch`) | `detection.overload_policy_ot` | **Ne jamais mettre en pause une règle industrielle, seulement avertir** (`warn_only`), ou **Mettre en pause une règle industrielle qui n’est pas critique pour la sécurité** (`pause_rule`, avec un avertissement fort et une question d’abord) | `warn_only` |

Pourquoi mettre en pause : une règle bien plus lente que son budget met toute la détection en retard ; quand la détection prend assez de retard, des fenêtres de trafic sont abandonnées et la capture doit attendre, le noyau abandonne donc des paquets. Mettre en pause la seule règle lente garde la capture entière. Pourquoi la laisser fonctionner : une règle en pause ne trouve rien, et certains sites préfèrent perdre des paquets plutôt qu’une règle. **Une règle industrielle en pause cesse de protéger votre réseau industriel** : c’est pourquoi les règles industrielles ne font qu’avertir à moins que vous ne le choisissiez, et la console redemande quand vous le faites.

**La portée de la pause.** Quoi que disent les réglages, ces règles ne sont **jamais mises en pause**, seulement signalées :

* chaque règle qui n’est jamais silencieuse (`quiet::NEVER_QUIET`) : liste de menaces, DHCP et annonces de routeur malveillants, options DHCP, épuisement DHCP, changements de résolveur DNS, balayages et éventails, segmentation, nouvel appareil sur un port surveillé, changements d’empreinte, noms listés (`dns_threat_domain`), noms, adresses web et adresses des listes que vous avez ajoutées (`threat_list_domain`, `threat_list_url`, `threat_list_address`, 4.5), un service exposé suivi d’une récupération (`inbound_then_fetch`), et la commande industrielle, l’écriture, l’écrivain inattendu, vos propres règles OT et les conflits GOOSE ;
* les règles critiques pour la sécurité (`NEVER_PAUSED` dans `src/detect/meter.rs`) : `ot_program_upload`, `ot_concurrent_masters`, `ot_identity_changed`, `dns_threat_domain`, `inbound_then_fetch` et `lifecycle_device_seen` ;
* les règles dont une telle règle est construite (`FEEDS` dans `src/detect/meter.rs`) : en mettre une en pause l’affamerait tandis que Santé la montrerait toujours en fonctionnement. Aujourd’hui cela maintient `inbound_bruteforce` et `anonymizer_contact` en fonctionnement (elles alimentent `inbound_then_fetch`) ;
* chaque règle intégrée de la 4.2 et antérieure et chaque passe partagée (classe de coût `builtin`) : `lan_scan`, `outbound_fanout`, `inbound_from_public`, `new_device` et la rafale de nouveaux appareils, les références de flux et les autres sont mesurées et signalées, jamais mises en pause ;
* une passe partagée qui mesure l’une de ces règles, parce que la mettre en pause ferait taire cette règle aussi : les conversations industrielles (`ot_conversations`), le DNS passif (`passive_dns`, il mesure le changement de résolveur), les signaux de liaison (`link_signals`, DHCP et annonces de routeur) et l’identité (`identity`, empreinte et GOOSE) ;
* les règles qui ne sont pas chronométrées à part (elles sont mises en pause ou non avec leur passe) et les règles périodiques.

Ce qui peut être mis en pause, aujourd’hui : avec les valeurs par défaut, **vos propres règles IT** (`it_watch`, en bloc) et les règles IT de la 4.3 qui ne sont pas sur la liste des jamais en pause (`iot_initiates_admin`, `admin_into_critical`, `remote_access_tool`, `dns_nxdomain_burst`, `mining_pool`, `vpn_tunnel_start`, `admin_spread`, `new_admin_listener`, `daily_upload_new_owner`). Avec le réglage industriel `pause_rule`, aussi chaque règle industrielle de la 4.3 qui n’est pas sur la liste des jamais en pause (`ot_new_function` et les règles du second paquet industriel). Une passe qui mesure des règles de plus d’une sorte n’est mise en pause que quand chaque réglage concerné le permet. Chaque réglage ne gouverne que ses propres règles : avec `accept_drops` pour vos propres règles IT, les règles IT intégrées peuvent encore être mises en pause, et inversement ; le réglage industriel ne change jamais ce qui arrive à une règle IT. Santé montre le verdict de chaque règle (`may_pause`, et `not_paused` : `never` ou `policy`).

**Le commutateur de la 4.3.0.** Les installations qui ont désactivé le disjoncteur en 4.3.0 (`detection.breaker` = `off`) gardent ce choix : sans `detection.overload_policy` enregistré, `off` est lu comme `accept_drops`, pour les règles IT intégrées et les vôtres. De même, `detection.overload_policy` désignait les règles IT intégrées **et** les vôtres en 4.3.0, et le fait encore jusqu’à l’enregistrement de `detection.overload_policy_own` (la première fois qu’un administrateur choisit une valeur pour vos propres règles) ; après cela les deux sont indépendants. L’enregistrement des réglages garde `detection.breaker` au pas, et `PUT /api/rules/breaker` fonctionne toujours (il règle les deux réglages IT, l’industriel est conservé).

**Ce qui compte.** Une règle est jugée sur son propre travail : le temps processeur du thread de détection pendant qu’elle s’exécutait, sans le temps passé à attendre (la base pendant qu’une autre partie de DENIS y écrit, le disque) et sans le chargement de détails d’appareils que chaque règle ultérieure de la fenêtre utilise aussi. Santé montre le temps total qu’a pris une exécution. Ainsi une base lente ou occupée ne fait jamais paraître une règle lente, et une règle qui calcule vraiment trop longtemps se déclenche quand même. Comme seconde garde, une règle se déclenche aussi quand le temps total d’une exécution est 20 fois son budget et au moins une seconde, dans trois de ses six dernières exécutions : une règle qui bloque la détection en attendant est elle aussi attrapée, tandis que les attentes ordinaires restent bien en dessous de cette limite.

Une règle qui se déclenche est **mise en pause** quand les réglages le permettent : DENIS la saute dès l’exécution suivante, de sorte qu’une règle lente ne peut pas mettre toute la détection en retard, et toutes les autres continuent. Une règle en pause ne trouve rien. C’est pourquoi la pause n’est jamais silencieuse : elle est écrite dans le journal et le journal d’audit (`rule.paused_performance`, par `denis`), la page Santé avertit (« La règle de détection ... a été mise en pause automatiquement ... », avec le temps qu’elle a pris et son budget), la page Règles marque la règle **En pause : trop lente** (elle reste activée dans vos réglages) et propose **Relancer** dans ses détails, et `denis_rule_paused{rule}` vaut 1. La pause est enregistrée et survit à un redémarrage. Après 30 minutes, une règle en pause est **réessayée** : elle s’exécute sur quelques unités de travail, et quand trois d’affilée restent dans la limite elle reprend d’elle-même (journalisé et audité comme `rule.resumed_automatically`, par `denis`). Une exécution d’essai avec bien moins d’enregistrements que celle qui l’a mise en pause (une fenêtre calme) ne compte dans aucun sens. Une exécution d’essai au-dessus de la limite la remet en pause et double l’attente avant l’essai suivant (1 heure, puis 2 heures au plus) ; une règle remise en pause dans les deux heures suivant sa reprise d’elle-même attend plus longtemps de la même façon. Ainsi une règle vraiment trop lente coûte une exécution par essai et n’oscille pas entre pause et fonctionnement. Un administrateur peut la réactiver à tout moment avec **Réactiver** sur la ligne de la règle sous Santé, Règles de détection, ou **Relancer** dans les détails de la règle sur la page Règles (les deux `POST /api/rules/paused/{rule}/resume`, audité comme `rule.resumed`) ; la règle repart alors avec un historique vierge. Avant de la réactiver, découvrez pourquoi elle était lente : pour vos propres règles IT, c’est généralement un très grand nombre de règles ou de réseaux et ports listés.

Une règle qui se déclenche et ne peut pas être mise en pause continue de fonctionner et est signalée sur Santé : « La règle de détection ... est trop lente ... » (jamais mise en pause), ou « ... Elle continue de fonctionner à cause du réglage de surcharge ... » (un réglage la maintient).

**Changer un réglage** s’applique aussitôt (`PUT /api/rules/overload-policy` avec `detection_overload_policy`, `detection_overload_policy_own` et/ou `detection_overload_policy_ot` ; une valeur inconnue est refusée et rien n’est changé ; audité comme `rule.overload_policy` avec les valeurs avant et après, et un avis aux administrateurs). Cela ne met rien en pause aussitôt. Une règle en pause que les nouveaux réglages ne permettent plus de mettre en pause (par exemple une règle industrielle après `warn_only`, ou une règle IT intégrée après `accept_drops`) reprend à l’unité de travail suivante, auditée comme `rule.resumed_automatically` avec la raison `setting` ; la même chose arrive à une pause enregistrée au démarrage. Les réglages sont gardés dans le stockage des réglages (`detection.overload_policy`, `detection.overload_policy_own`, `detection.overload_policy_ot`), les règles en pause dans `detection.paused_rules`.

**Notifications.** Outre Santé, DENIS informe les administrateurs par la cloche et chaque canal de notification configuré (Slack, Teams, e-mail, ... ; le score minimal, le mode maintenance et le plafond de chaque canal s’appliquent comme pour tout avis). Trois événements :

| Événement | Quand | Gravité |
|---|---|---|
| `rule_paused` | le disjoncteur a mis une règle en pause | avertissement (une règle industrielle : élevée) |
| `rule_over_budget` | une règle s’est déclenchée et n’a fait l’objet que d’un avertissement (jamais mise en pause, ou maintenue par un réglage) | avertissement |
| `overload_packet_loss` | du trafic a été perdu pendant que la détection avait beaucoup de retard : pendant au moins 5 minutes, chaque échantillon (toutes les 30 s) avait un retard de détection de 60 s ou plus, ou 64 fenêtres de trafic ou plus en attente, et dans au moins deux de ces intervalles des paquets ont été abandonnés (noyau ou interface) ou des fenêtres de trafic ont été abandonnées (une capture qui a seulement dû attendre n’a rien perdu pour autant ; le message donne aussi ce nombre) | élevée |

Chaque message nomme la règle, le temps d’une exécution et son budget, le réglage de surcharge qui a décidé (celui des règles IT intégrées, de vos propres règles IT ou des règles industrielles) et quoi faire (réactiver la règle sous Santé, Règles de détection ; ou changer le réglage sur la page Règles, Protection des performances). Il ne contient aucune donnée d’appareil, d’adresse ni de site. **Au plus un message par règle et par événement toutes les 6 heures** (et un toutes les 6 heures pour la perte de paquets) : une répétition dans ce délai est seulement comptée sur l’entrée de cloche du message déjà envoyé, et le message suivant après les 6 heures dit combien de fois cela s’est produit entre-temps. Une règle qui oscille (mise en pause, réactivée, remise en pause) atteint donc vos canaux au plus quatre fois par jour. Le message de perte de paquets est envoyé quand la condition commence, pas à chaque échantillon tant qu’elle dure. Le délai de refroidissement est gardé dans `detection.overload_notices` (un redémarrage ne le remet pas à zéro).

Les seuils sont des constantes dans `src/detect/meter.rs` : `TRIP_FACTOR` = 4, `TRIP_WINDOWS` = 3, `TRIP_OF_LAST` = 6, et les budgets de classe ci-dessus. Un échec (panique) à l’intérieur d’une règle est rattrapé et compté (`denis_rule_errors_total`) ; les autres règles de cette exécution s’exécutent quand même.

La page Santé avertit (pendant une heure après la dernière occurrence) quand la capture a dû attendre (« La capture de paquets a dû attendre N fois ... ») ou quand des fenêtres de trafic ont été abandonnées (« N fenêtres de trafic ... ont été abandonnées ... »). Les deux disparaissent quand la cause cesse ; un redémarrage remet les compteurs à zéro.

Les suppressions d’entretien (le retrait horaire des anciens événements, échantillons de tendance, relations, noms et historique des commutateurs) se font par blocs de 2 000 lignes avec une courte pause entre les blocs, elles ne retiennent donc plus la base pendant toute la suppression.

**Connexion de lecture séparée (SQLite).** Chaque base (le site par défaut et chaque locataire, chacun la sienne) a une seconde connexion en lecture
seule que les lectures de listes et de détails de la console utilisent (le registre, les alertes, les incidents, les relations, les échantillons de
tendance, l’audit, l’historique des commutateurs, les noms). Une longue requête de la console ne retarde pas les écritures, et les écritures ne la
retardent pas. Elle voit chaque changement validé. Une lecture sur cette connexion qui prend plus de 60 secondes est arrêtée (`503 read_too_long`),
de sorte qu’une requête ne peut pas bloquer la console pour tout le monde ni empêcher le journal d’écriture anticipée d’être réintégré. Elle est
activée par défaut depuis la 4.10.1 (auparavant, il fallait l’activer) ; `DENIS_SQLITE_READ_CONNECTION=0` avant de démarrer DENIS la retire. Elle
n’a aucun effet avec PostgreSQL.

## Ce que signifient les quatre états

Depuis la 4.6.0, chaque chose que DENIS surveille depuis ce serveur (un commutateur, un port, un [contrôle de service](service-checks.md), la [configuration](config-changes.md) d’un commutateur) est montrée dans l’un de quatre états, depuis un seul endroit du programme, de sorte que le tableau de bord, Santé et les pages d’équipement ne disent jamais des choses différentes. Chaque état est jugé **depuis ce serveur** et voyage avec l’heure à laquelle il a été jugé et depuis quand il tient.

| État (code) | Affiché comme | Signifie |
|---|---|---|
| `healthy` | En bon état | ce serveur l’a jugé dans le dernier intervalle attendu et n’a rien trouvé de faux |
| `degraded` | Dégradé | il a répondu à ce serveur, et quelque chose ne va pas : une condition en vigueur, une mauvaise réponse, une réponse lente, un certificat proche de sa fin, des changements de configuration non enregistrés |
| `not_reachable` | Injoignable depuis ce serveur | ce serveur a demandé et n’a obtenu aucune réponse de la chose elle-même. C’est toujours dit « depuis ce serveur ». Il ne dit jamais « en panne » ni « hors ligne », parce qu’un autre endroit peut encore l’atteindre |
| `unknown` | Inconnu | il ne peut pas être jugé maintenant : pas encore interrogé, le dernier jugement est plus ancien qu’autorisé, ce serveur lui-même n’a pas pu interroger (pas de permission pour le ping, son propre résolveur a échoué, son interface principale est défaillante ; un commutateur que la politique sortante du locataire ne permet pas, raison `not_allowed`), ou un état enregistré que ce programme ne connaît pas |

* **Pourquoi ?** À côté d’un état qui n’est pas *En bon état*, dans les tableaux de Santé, dans Modifications de configuration et dans Contrôles de service, *Pourquoi ?* ouvre un petit panneau : la raison que donne le serveur, depuis quand, où et quand cela a été jugé, et les chemins vers les lectures dans Santé et vers la configuration de cette surveillance.
* **Il n’y a pas de cinquième état.** « Hors ligne » et « en panne » n’existent pas comme états dans le programme (vérifié : aucun chemin de code ne peut les produire, et un test parcourt le libellé).
* **Pas de données signifie *Inconnu*, jamais « hors ligne ».** Quelque chose que rien ne surveille (santé désactivée pour un commutateur, un contrôle désactivé, un commutateur dont la surveillance est désactivée) est *Inconnu* et montré en gris comme « Non surveillé » ; ce n’est jamais un élément de *À vérifier*. Quelque chose d’activé qui n’a pas encore été jugé est *Inconnu* aussi.
* **Un jugement trop ancien est *Inconnu*.** Après trois intervalles (un contrôle : trois intervalles plus son délai), le dernier état n’est plus montré comme actuel, de sorte qu’une tâche arrêtée ou un nœud de secours qui a pris le relais ne montre jamais un vieux « En bon état ». Un jugement daté plus loin en avance sur l’horloge de ce serveur que cet âge (au moins 10 minutes) est *Inconnu* aussi : l’horloge a été reculée après qu’il a été fait (voir « When the server's clock is stepped back » dans [switches.md](switches.md)), et il ne dit rien sur maintenant.
* **Quand quelque chose est *Injoignable*, ce qui en dépend n’est pas jugé entre-temps.** Les ports d’un commutateur qui ne peut pas être lu sont repliés en un seul élément, « Perte de surveillance », pas listés comme des pannes propres.
* **« Ce serveur ne peut pas vérifier » n’est pas « Injoignable ».** Le premier signifie qu’aucune question n’a quitté ce serveur (par exemple il n’est pas autorisé à envoyer un ping) : *Inconnu*. Le second signifie qu’une question a été envoyée et que rien n’est revenu.
* **L’état est le même partout.** Une valeur enregistrée inconnue se lit comme *Inconnu*, jamais comme *En bon état*.

## La page Santé

Santé répond à une question : DENIS peut-il voir, enregistrer et vous informer ? Ce qui ne va pas sur votre réseau lui-même (un incident, un lien tombé, un contrôle qui échoue) est sous **À vérifier** sur le tableau de bord ; chacune des deux pages porte une ligne qui renvoie à l’autre. À partir de la 4.6.0, la page a cinq parties, toujours dans cet ordre :

1. **Le verdict** : « Tout ce dont DENIS a besoin fonctionne. » ou le nombre de problèmes et de notes, et quand Santé a été lu.
2. **Problèmes** (`#health/problems`), seulement quand il y en a, par groupes : *Connexions réseau*, *Contrôles de service*, *Modifications de configuration*, *Commutateurs* et *DENIS lui-même* (tout le reste, disque et sauvegardes compris). Un **Problème** demande un coup d’œil ; une **Note** est de l’entretien et ne colore pas en rouge la pastille du menu. Chacun a son chemin, par exemple *Ouvrir les connexions*, qui ouvre Réseau → Connexions sur son onglet Configuration. À partir de la 4.7.0, la liste a la forme de À vérifier : une ligne par élément (cliquez sur la phrase pour la lire en entier), au plus trois lignes par groupe avec **Tout afficher**, et deux boutons au-dessus des groupes, **Problèmes** et **Notes**, qui montrent ou cachent chaque sorte. Tant qu’il y a un problème, les notes sont cachées jusqu’à ce que vous appuyiez sur **Notes** ; la ligne à côté des boutons dit combien ne sont pas montrées.
3. **Surveillance** (`#health/monitoring`) : une ligne par fonction, aussi pour celles désactivées : *Capture*, *Lectures des commutateurs*, *Contrôles de service*, *Connexions réseau*, *Modifications de configuration* et *Réception syslog*, chacune avec son état en mots et une ligne. Une fonction désactivée indique **Désactivé** en gris avec **Configurer** : désactivé est une décision, pas une panne. Une ligne ouvre le tableau détaillé de cette fonction (`#health/capture`, `#health/switches`, `#health/checks`, `#health/sign-ins`, `#health/config`, `#health/syslog-in`) ; une ligne dont la fonction ne peut pas marcher (un commutateur injoignable depuis ce serveur, un récepteur qui ne peut pas écouter) s’ouvre d’elle-même.
4. **Ce serveur** (`#health/server`) : version, base, disque libre, sauvegardes, paquets abandonnés, le dernier scan réseau ; les enregistrements facultatifs (trafic est-ouest, DNS passif, surveillance de la connexion Internet, les listes livrées) avec l’endroit où chacun est réglé ; *Ce que DENIS ne peut pas voir* (une ligne tant qu’il n’y a rien à signaler, ouvert de lui-même quand il y a quelque chose) et *Règles de détection*.
5. **Travail en arrière-plan** (`#health/jobs`) : tâches périodiques, services et tâches supervisées (ouvert de lui-même quand l’une a une erreur), ce qui est dans la base, et la ligne d’état propre de cette console.

La page est relue chaque minute tant qu’elle est ouverte. Ce que vous avez ouvert reste ouvert et la page ne bouge pas.

Aucun tableau de la page ne défile latéralement. Quand un tableau ne tient pas dans la largeur de l’écran, ses colonnes les moins importantes sont laissées de côté d’abord (pour les lectures des commutateurs : processeur, mémoire, ports échantillonnés, puis les autres chiffres), et une ligne sous le tableau nomme les colonnes non montrées ; sur un écran plus large elles reviennent. Sur un téléphone, chaque ligne d’un tableau est une courte carte : le nom sur la première ligne, les valeurs principales sur la seconde.

## Les chiffres propres de l’ordinateur (4.8.0)

DENIS lit comment se porte l’ordinateur sur lequel il s’exécute, à partir des fichiers que Linux offre à tout utilisateur (`/proc` et `/sys`). Il n’a besoin d’aucun droit supplémentaire, n’écrit rien et n’envoie rien. La lecture la plus récente est gardée en mémoire et chaque appelant reçoit celle-là ; une requête ne fait jamais lire la machine à DENIS. Un administrateur de toute l’installation la lit avec `GET /api/host/figures` (un jeton d’API jamais ; la console d’un locataire répond `404` avec le code `not_available_here` ; la première seconde après un démarrage, la réponse est `503` avec `host_figures_not_ready`).

Ce qu’elle contient, et d’où cela vient :

* **Processeur** : pourcentage occupé de tout l’ordinateur, de chaque CPU logique et de la plus occupée (à partir de deux lectures, la première lecture n’en a donc pas) ; la charge moyenne ; sur un processeur hybride Intel, quelles CPU sont de *performance* et lesquelles d’*efficacité* (`/sys/devices/cpu_core` et `cpu_atom` ; ailleurs « non proposé », jamais deviné d’après les fréquences) ; la fréquence de chaque CPU ; et si le noyau a limité la fréquence (ses compteurs de bridage, Intel uniquement).
* **DENIS lui-même** : sa CPU (100 est une CPU entière), mémoire résidente et pic, threads, et les CPU qu’il peut utiliser.
* **Mémoire** : totale, disponible, swap utilisé, et les pages échangées en entrée et en sortie par seconde.
* **Espace libre** du dossier de la base et du dossier des sauvegardes (une ligne quand les deux sont sur un même système de fichiers).
* **Durée de fonctionnement** de l’ordinateur et du processus DENIS, séparément.
* **Températures et ventilateurs** là où `hwmon` ou les zones thermiques les offrent (processeur, chaque disque NVMe) ; beaucoup de petits ordinateurs n’offrent pas de ventilateur.
* **Synchronisation de l’heure** : si l’horloge est synchronisée, lu dans le noyau sans droits (avec l’erreur estimée), sinon d’après le fichier marqueur du service de temps.
* **Interfaces réseau** : lien, vitesse, duplex, pilote et MTU (pas `lo`), au plus 64, les vrais adaptateurs d’abord ; et les compteurs propres de la carte sous forme de débits : `card_rx_per_s` (trames reçues par la carte, `statistics/rx_packets`, que DENIS les ait lues ou non) et `card_dropped_per_s` (`rx_dropped`, `rx_missed_errors` et `rx_fifo_errors` ensemble, ceux que le pilote offre). Un compteur revenu en arrière (le pilote a été rechargé) donne `first_sample`, jamais un débit négatif.
* **Environnement** : système d’exploitation et version, noyau, modèle de processeur, mémoire totale, nom d’hôte et machine (fabricant et produit de `/sys/class/dmi/id`, jamais un numéro de série ; les valeurs de remplissage comme « To Be Filled By O.E.M. » ne sont pas un nom ; `container` dans un conteneur). `scope` dit si les chiffres décrivent un `host`, une `virtual_machine` ou un `container`.
* **Redémarrage demandé** (`reboot_wanted`) : `/run/reboot-required` existe. Ce fichier est tenu par les outils de paquets de Debian et Ubuntu ; sur un système sans leur base de paquets, le chiffre dit `not_offered` (meilleure estimation : de tels systèmes ne tiennent pas le fichier), dans un conteneur `container`.
* **La série du graphique** contient les 120 dernières lectures (10 minutes) : le pourcentage occupé de tout l’ordinateur et de la CPU la plus occupée, et la capture de DENIS sous forme de `packets_per_s` et `losses_per_s` (trames reçues, et trames abandonnées par le noyau ou l’interface, par seconde : les compteurs que montre Santé). Les deux listes de capture sont laissées de côté tant qu’un point des 10 minutes n’a pas un tel débit (la capture a redémarré, DENIS n’a pas de capture), la console dessine alors les siennes.

### Problèmes de l’ordinateur dans Santé (4.8.0)

Cinq problèmes sont jugés à partir de ces chiffres et listés parmi les avertissements de Santé pour tous ceux qui lisent Santé (les chiffres eux-mêmes restent réservés aux administrateurs de toute l’installation). Chacun est levé et effacé par la même règle à chaque lecture, toutes les 5 secondes : il n’y a pas de verrouillage, et la première lecture qui ne correspond plus l’efface.

| Code | Levé tant que | Niveau |
|---|---|---|
| `host_clock_unsynchronised` | l’horloge a dit « non synchronisée » à chaque lecture des 15 dernières minutes (une lecture qui ne peut pas le dire recommence le compte), et l’ordinateur fonctionne depuis plus de 15 minutes | problème |
| `host_capture_not_reading` | sur une interface de capture, pendant 3 minutes d’affilée : le lien est établi, le `rx_packets` de la carte a augmenté, le compteur de réception propre de la socket de capture a augmenté (trames ayant passé le filtre noyau de DENIS), DENIS n’a lu aucune trame dessus, et DENIS n’attendait pas sur une file pleine (ni les processus de cette interface ni un autre producteur) ; un écart de plus de 90 secondes entre deux lectures recommence le compte | problème |
| `host_swap_pressure` | swap-out au-dessus de 0 page par seconde à chaque lecture des 5 dernières minutes, et la mémoire propre de DENIS a augmenté de plus de 10 % sur les 10 dernières minutes | problème |
| `host_backup_space_low` | les sauvegardes sont sur un autre système de fichiers que la base, et il lui reste moins de 1 Go ou moins de 10 % libres (la limite de l’avertissement du disque de la base) | problème |
| `host_restart_wanted` | `/run/reboot-required` existe | conseil |

Quand rien n’a été lu depuis 90 secondes (un disque de sauvegardes qui ne répond pas peut bloquer la lecture), ces cinq ne sont plus
jugés d’après les anciens chiffres ; Santé le dit à la place avec `host_figures_old` (4.10.1).

`host_clock_unsynchronised` lit l’indicateur propre du noyau (`adjtimex`). Une machine virtuelle dont l’horloge est réglée par les outils de l’hyperviseur (synchronisation horaire Hyper-V, VMware Tools) sans service NTP peut garder cet indicateur bien que son heure soit juste (meilleure estimation, d’après la façon dont ces outils règlent l’horloge) ; l’avertissement dit « le noyau signale », et sur une telle machine comparez l’heure avec une autre source avant d’activer NTP, pour que les deux ne se battent pas.

`host_capture_not_reading` utilise la même règle que le redémarrage automatique gardé de l’assistant d’hôte (« la capture est bloquée », une seule fonction, `src/host/stuck.rs`), de sorte que Santé et la garde ne sont jamais en désaccord. Elle ne remplace pas l’avertissement que la capture ne fonctionne pas du tout. Une ligne calme (la carte ne compte pas de trames non plus) n’est jamais ce problème, ni une ligne dont le filtre noyau propre de DENIS laisse les trames de côté à dessein (IPv6 sans `--ipv6`, GOOSE ou Sampled Values tant que leurs interrupteurs sont désactivés, la plupart du trafic tant que les flux sont désactivés) : là, la socket ne reçoit rien, et un redémarrage ne changerait rien. Que le compteur de la socket ne compte que les trames ayant passé le filtre est un meilleure estimation d’après le code du noyau, pas encore vérifié sur un ordinateur Linux en fonctionnement. La température, le bridage, un processeur occupé, la charge moyenne et un swap simplement utilisé sont montrés, pas jugés. La mémoire que gardent ces règles est bornée : deux instants, au plus 121 lectures de la mémoire de DENIS, et un petit état par interface de capture (au plus 64). La durée « depuis » de l’horloge et d’une capture bloquée est ce que DENIS a vu depuis son démarrage, elle est donc au moins aussi longue.

Règles documenté ; vérifié contre des lectures fixes dans les tests, pas encore sur un ordinateur Linux en fonctionnement.

Chaque chiffre est `{"available": true, "value": ...}` ou `{"available": false, "why": ...}` ; un chiffre qui ne peut pas être mesuré n’est jamais un zéro. Les raisons : `not_linux` (le collecteur ne lit que des fichiers Linux ; sur un autre système chaque chiffre le dit), `not_offered` (le fichier n’existe pas : pas de capteur, pas de prise en charge par le pilote, un noyau plus ancien), `needs_rights` (le fichier existe et cet utilisateur n’a pas le droit de le lire), `cannot_tell` (le texte n’a pas pu être analysé ; le journal du service nomme le fichier une fois), `container`, `first_sample` (un débit a besoin de deux lectures) et `no_link`.

Deux règles sur les adaptateurs. **Une interface sans lien n’a pas de vitesse** : un pilote continue de montrer son dernier chiffre ou celui par défaut (un adaptateur USB `r8152` sans câble dit toujours 10 Mb/s), la vitesse et le duplex ne sont donc donnés que tant que le lien est établi et la réponse dit `no_link` ; une interface désactivée dit `admin_down`. **Une vitesse que le pilote rapporte comme un chiffre fixe** est marquée `speed_basis: "reported_by_driver"` (non négociée) : les adaptateurs USB de classe réseau tels que `cdc_ncm`, `cdc_ether` et `rndis_host` (un adaptateur `cdc_ncm` montre 1000 Mb/s en half duplex quel que soit le vrai lien), les adaptateurs d’une machine virtuelle, les périphériques virtuels sans `device` propre, et le half duplex à 1000 Mb/s ou plus, qui n’existe pas comme lien négocié. Toute autre vitesse est `negotiated` (meilleure estimation : les fichiers ne disent pas si l’autonégociation est activée).

**Dans un conteneur**, les chiffres du processeur sont ceux de l’hôte (`cpu.scope` est `host`) et `cpu.limit_cores` donne la limite de CPU propre du conteneur quand il en a une. La mémoire est mesurée contre la limite de mémoire du conteneur (`memory.scope` est `cgroup_limit` ; le swap dit `container`) ; sans limite, c’est celle de l’hôte (`memory.scope` est `host`). Les températures, ventilateurs, fréquences et bridage décrivent l’hôte et disent `container`.

Fichiers du noyau documenté ; vérifié seulement contre des arborescences enregistrées dans les tests, pas encore sur un ordinateur Linux en fonctionnement.

### Où la console les montre (4.8.0)

Un administrateur de toute l’installation voit les chiffres à deux endroits. Quiconque d’autre n’en voit rien, et une installation sans collecteur (la console d’un locataire) le dit en une ligne au lieu de montrer un panneau.

**Santé, Ce serveur, « Cet ordinateur »** (relu toutes les 10 secondes tant que Santé est ouvert, et avec la lecture de chaque minute) :

* Cartes : processeur occupé (avec la CPU la plus occupée, la charge moyenne, la part propre de DENIS d’une CPU, et une note quand le noyau a limité la fréquence depuis la dernière lecture), mémoire utilisée, swap utilisé, espace libre (une carte pour la base et les sauvegardes, ou une chacune), depuis combien de temps l’ordinateur fonctionne et depuis combien de temps DENIS fonctionne (tenus à part), la température (le capteur le plus chaud), et si l’horloge est synchronisée.
* Un graphique des 10 dernières minutes avec trois bandes sur un même axe de temps : *Paquets par seconde* (ligne), *CPU la plus occupée* en pourcentage (ligne, fixe 0 à 100) et *Paquets perdus par seconde* (barres, seulement là où au-dessus de zéro). Chaque bande a sa propre échelle et sa valeur actuelle ; il n’y a pas de second axe. Une phrase sous le graphique le lit (« Aucun paquet n’a été perdu au cours des 10 dernières minutes. » ou « Des paquets ont été perdus pendant 10 s, il y a 2 min. La CPU la plus occupée était alors à 97 %. Une seule CPU était la limite, pas tout l’ordinateur. »), parce que des pertes à côté de la CPU la plus occupée est la question à laquelle répond l’axe partagé. Un serveur qui remplit `series.packets_per_s` et `series.losses_per_s` rend le graphique complet à l’ouverture de la page ; un serveur plus ancien ne le fait pas, et la page dessine alors ces deux bandes à partir des compteurs que Santé lit déjà (trames reçues, et trames abandonnées par la capture de DENIS ou par la carte réseau), pris pendant que la page est ouverte, elles démarrent donc vides et se remplissent. Un redémarrage, une interface retirée ou un écart de plus d’une minute et demie termine la ligne ; elle ne dessine jamais de pic.
* *CPU par cœur* est suivie d’une ligne, « DENIS peut utiliser : CPU 0 à 15 (toutes). », à partir des CPU sur lesquelles le processus peut s’exécuter.
* *CPU par cœur* : une ligne par CPU logique avec son pourcentage occupé (un cœur à 90 % ou plus est marqué, et le nombre est toujours écrit), sa fréquence là où elle est offerte, et **P** ou **E** pour les cœurs de performance et d’efficacité là où le noyau dit lesquels. Là où il ne le dit pas, aucune lettre n’est devinée et la raison est écrite une fois.
* *Interfaces réseau* : d’abord les interfaces sur lesquelles DENIS capture (lien, vitesse, pilote, quand la dernière trame est arrivée, **La carte reçoit**, **DENIS lit** et **Non lu**, tout en trames par seconde), les autres dans un volet replié. Une interface **sans lien indique « Pas de lien »**, jamais une vitesse. Une vitesse que le pilote rapporte comme un chiffre fixe est écrite **« (indiqué par le pilote) »**, et une ligne sous le tableau dit qu’elle ne dit pas ce qui a été négocié. Sous une interface capturée apparaît l’une de deux phrases quand elle s’applique : **une ligne calme** (la carte ne compte pas de trames non plus ; jamais une panne) ou **la carte compte des trames que DENIS ne lit pas** (la panne : la capture sur cette interface est peut-être bloquée). Les deux compteurs sont lus à un instant d’écart, une petite différence n’est donc pas une panne. Les deux colonnes n’apparaissent que quand le serveur a le compteur de la carte (`interfaces[].card_rx_per_s`).
* *Charge par worker de capture* : interface, worker, trames par seconde, sa CPU (« 38 % d’une CPU ») et s’il a attendu l’analyse (« attend maintenant », « a attendu 6 fois depuis le démarrage » ou « non »). Montré seulement quand une interface a plus d’un worker.
* La carte de température dit sur une seconde ligne si le processeur s’est ralenti de lui-même depuis la dernière lecture.

Chaque chiffre non disponible montre sa raison en mots au lieu d’un nombre, jamais un zéro : les raisons sont celles du tableau ci-dessus (*Uniquement sous Linux*, *Cet ordinateur ne le propose pas*, *Cet ordinateur ne laisse pas DENIS le lire*, *DENIS n’a pas pu le lire*, *Non affiché dans un conteneur*, *Mesure en cours*). Dans la première seconde après un démarrage, le panneau dit que les chiffres ne sont pas encore prêts et réessaie. Dans une machine virtuelle ou un conteneur, une ligne dit ce que les chiffres décrivent.

**Réglages, Cet ordinateur** : le système d’exploitation et sa version, le noyau, le processeur et le nombre de CPU logiques, la mémoire installée, si DENIS s’exécute sur un ordinateur, une machine virtuelle ou un conteneur, les adaptateurs réseau avec leurs pilotes, et une liste des chiffres que cet ordinateur ne propose pas, chacun avec sa raison. Elle est lue à l’ouverture de la page.

Vérifié contre des arborescences enregistrées dans les tests de la console (`tools/host-panel-test.mjs`) ; pas encore regardé sur un ordinateur Linux en fonctionnement avec un vrai navigateur.

## Avertissements de Santé qui signalent des données que vous ne voyez pas

La page **Santé** liste les problèmes en premier, en termes simples, et `denis_health_warnings` les compte. Une partie de la base qui ne peut pas être lue pendant la construction de la page est dite (« Une partie de la base de données n’a pas pu être lue pour cette page »), jamais montrée comme « rien d’anormal » ; à partir de la 4.6.2, cela couvre chaque lecture de la page. Quand les actions d’application ne peuvent pas être lues, la page dit que DENIS ne peut pas savoir si des ports sont désactivés ou des actions en retard ou échouées à retirer, et quand les canaux de notification ne peuvent pas être lus, elle le dit aussi. Voici celles qui signifient que DENIS fonctionne mais qu’une partie de ce qu’il devrait voir manque :

| L’avertissement dit | Signification et quoi faire |
|---|---|
| L’analyseur de paquets a planté sur N paquets | L’analyseur a rattrapé une panique sur un paquet, l’a sauté et a continué, ce paquet n’a donc pas été analysé. Un paquet inhabituel ou délibérément mal formé échappe peut-être à la détection. Gardez le journal du service et signalez-le ; redémarrer ne supprime pas la cause. |
| Des agents distants envoient des enregistrements avec une heure à laquelle DENIS ne peut pas se fier | L’horloge d’un agent a plus d’1 heure d’avance sur le maître, ou ses enregistrements ont plus de 7 jours ; ces enregistrements sont abandonnés. L’avertissement nomme chaque agent, combien d’enregistrements ont été abandonnés et quand. Réglez l’heure sur cette machine (activez NTP) ; elle est de nouveau acceptée. Affiché tant qu’un abandon a eu lieu dans la dernière heure. |
| Certains commutateurs n’ont rendu qu’une partie de leurs tables SNMP | Une table était trop grande pour être lue dans les limites de sécurité (lignes, temps ou octets). Des ports, adresses MAC ou voisins peuvent manquer dans la topologie, un appareil peut donc paraître débranché. La carte du commutateur indique « Données incomplètes » et nomme les tables. |
| Le tampon de signaux de la capture a été plein N fois | Plus de signaux ARP et DHCP sont arrivés entre deux vérifications que le tampon n’en contient (par exemple un flot DHCP ou un balayage). Les conflits d’adresses et les serveurs ARP ou DHCP forgés sont gardés avant les requêtes de routine, ce qui a été abandonné était donc surtout routinier. |
| La capture de paquets a dû attendre N fois | La file des observations à enregistrer s’est remplie, la capture a donc cessé de lire des paquets un instant et la carte réseau en a peut-être abandonné. La base ou le disque est trop lent : voir [Quand la base de données ne suit pas](#quand-la-base-de-données-ne-suit-pas). Affiché pendant une heure. |
| N fenêtres de trafic ont été abandonnées | Des résumés de trafic de dix secondes ont été jetés parce que la partie qui enregistre le trafic était en retard ; ces flux manquent dans les vues de trafic. Même cause et même section. Affiché pendant une heure. |
| Aucune sauvegarde n’est faite : l’emplacement des sauvegardes sur un autre disque ne peut pas être utilisé (4.10.0) | Le disque choisi avec `denis storage backups --to` n’est pas monté, est en lecture seule ou contient le dossier d’une autre installation ; changez l’emplacement dans Réglages, Données, Stockage et disques si le disque a disparu. L’avertissement nomme la cause (`storage_not_mounted`, `storage_read_only`, `storage_marker_mismatch`). DENIS continue et n’écrit aucune sauvegarde ailleurs. Voir [Sauvegardes sur un autre disque](#sauvegardes-sur-un-autre-disque-4100-expérimental). |
| Le disque qui contient les données de DENIS est maintenant en lecture seule (4.10.0) | Le disque vers lequel les données ont été déplacées (`denis storage move`) est passé en lecture seule pendant que DENIS fonctionne, souvent après une erreur du disque. Rien n’est enregistré. Code `storage_read_only`. Voir [Conserver les données sur un autre disque](#conserver-les-données-sur-un-autre-disque--denis-storage-4100-expérimental). |
| N notifications n’ont pas pu être remises dans la dernière heure | Le destinataire les a refusées, ou l’alerte était trop ancienne au moment où elle pouvait être envoyée. Elles sont abandonnées, listées sous Réglages → Notifications → Envois, et peuvent être renvoyées de là. |
| Les notifications d’un canal attendent depuis N | Le plus ancien message d’un canal a attendu plus de 15 minutes parce que le destinataire ne peut pas être joint ou ne l’accepte pas. Ils sont renvoyés automatiquement. |
| N notifications n’ont pas été mises en file parce que trop attendaient | Un canal tombé depuis longtemps a atteint 1 000 messages en attente (20 000 pour tous les canaux) ; les alertes sont toujours dans la console. |
| Rapports des agents (une ligne de service) | Des agents sont enrôlés mais aucun n’a rapporté depuis 6 heures. Conseil. Les deux sites de la démonstration ne comptent pas. |
| L’enregistrement des appareils et des observations (ou des connexions est-ouest, ou des noms DNS passifs) dans la base a échoué N fois | Une écriture dans la base a échoué dans les 15 dernières minutes : ce qui a été vu alors n’est pas enregistré. Vérifiez l’espace disque libre et la base (sur PostgreSQL : le principal accepte-t-il les écritures ?) ; le journal du service nomme l’erreur. Tant que des écritures échouent, la ligne de service **Écritures dans la base de données** est jugée d’après le dernier vidage sans nouvel échec. |
| La dernière sauvegarde a eu besoin de *temps* pour copier la base, et le journal d’écriture anticipée de la base … a atteint *taille* entre-temps (4.5.4) | Conseil, SQLite. La dernière sauvegarde depuis le démarrage de DENIS a pris 10 minutes ou plus, ou le fichier `denis.db-wal` a atteint 1 Gio pendant qu’elle s’exécutait. L’enregistrement a continué pendant la copie ; le journal est reversé ensuite. Vérifiez l’espace disque libre : le journal a besoin de cette place à chaque sauvegarde. Affiché jusqu’au redémarrage de DENIS ou jusqu’à ce que la sauvegarde suivante soit rapide et petite. |
| Ces locataires n’ont pas pu être chargés au démarrage de DENIS et ne fonctionnent pas (4.6.1) | Un maître MSP avec des locataires : un locataire dont la base ou les réglages n’ont pas pu être ouverts au démarrage ne fonctionne pas, et sa console et ses agents reçoivent HTTP 503 jusqu’au redémarrage de DENIS. Le journal dit pourquoi pour chacun (code `tenants_not_loaded`). |
| Ces locataires suspendus ne fonctionnent pas, parce que leur fichier de base est absent (4.10.1) | Un locataire suspendu est chargé au démarrage, pour que ses actions d’application à durée limitée prennent quand même fin. Quand son fichier de base n’est pas là, DENIS n’en crée pas un vide à sa place : remettez le fichier, ou connectez le disque où il se trouve, et redémarrez DENIS (code `tenant_database_missing`). Si les données sont perdues pour de bon, `denis tenant resume <id>` et un redémarrage repartent d’une base vide. |
| DENIS n’a pas pu créer son stockage de contrôle … à son démarrage (4.9.0, code `control_store_not_durable`) | `control.db` n’a pas pu être créé dans le dossier de données au démarrage (un dossier que DENIS ne peut pas écrire, ses permissions). DENIS continue, mais chaque changement aux opérateurs, clients MSP, locataires et à la clé de signature MSP est refusé (`503 control_store_not_durable`) au lieu d’être gardé en mémoire jusqu’au redémarrage suivant. Donnez au service DENIS un accès en écriture à son dossier de données et redémarrez DENIS. Voir [Multi-location](multi-tenancy.md#comptes-dopérateurs-msp). |
| Le décodage industriel est désactivé sur ce collecteur (4.6.2) | Une note, pas un problème : quelqu’un l’a désactivé sous *Réglages → Capture → Interface réseau → Avancé → Protocoles industriels* ou a démarré DENIS avec `--industrial-decoding=false`. Les protocoles industriels ne sont pas décodés et les règles industrielles ne voient rien de neuf ; la comptabilisation du trafic, LLDP et CDP ne sont pas touchés. La note renvoie au réglage et disparaît dès que le décodage est réactivé (code `industrial_decoding_off` ; `/metrics` `denis_industrial_decoding 0`). |
| Le journal d’écriture anticipée de la base … fait *taille* (4.5.4) | Conseil, SQLite. `denis.db-wal` fait 1 Gio ou plus maintenant. Il est reversé quand rien ne lit un état plus ancien de la base ; s’il reste aussi grand, cherchez un programme qui garde la base ouverte (une autre commande `denis`, un outil de copie ou de sauvegarde) et vérifiez l’espace disque libre. |
| Une partie de la base de données n’a pas pu être lue pour cette page | La page Santé n’a pas pu lire les statistiques de la base ou les réglages de sauvegarde. Elle montre quand même tout le reste ; les chiffres qui ont besoin de la base sont vides. |
| *Tâche* : les N dernières tentatives ont échoué | Une tâche périodique (Constats, échantillons de posture, rapports planifiés, sonde de service, limites des locataires depuis le stockage de contrôle, réglage de maintenance des notifications ; conseil pour les données de vulnérabilités, la mise à jour de la base GeoIP, l’import Entra ID et Intune, l’import du scanner de vulnérabilités et, depuis la 4.5, les imports Active Directory, Jamf Pro, Microsoft Defender, AWS, Azure et Google Cloud) a échoué trois fois de suite. Ce qu’elle tient à jour date de sa dernière exécution terminée. L’erreur est dans l’avertissement et sous **Travail en arrière-plan**. |
| La règle *X* est activée mais cette version de DENIS ne peut pas l’exécuter (4.10.1) | La règle a été enregistrée par une autre version ou modifiée hors de la console, et ses conditions ne sont pas valides ici. Elle ne déclenche rien. Ouvrez-la sous Règles, corrigez ce que l’éditeur nomme et enregistrez-la, ou désactivez-la. |
| La liste des adresses matérielles marquées comme utilisées par plus d’un appareil ne peut pas être lue (4.10.1) | Le réglage enregistré est endommagé ou la base n’a pas répondu. DENIS ne peut pas dire quelles adresses matérielles sont partagées, il refuse donc toute action qui nomme un appareil par son adresse matérielle. Une action sur un port de commutateur ou une adresse fonctionne toujours. Si l’avertissement reste alors que la base fonctionne, restaurez le réglage depuis une sauvegarde. |
| La copie enregistrée d’une liste de menaces ne peut pas être lue (4.10.1) | La liste enregistrée est endommagée. DENIS ne fait correspondre rien à cette liste ; les autres listes continuent de fonctionner. Actualisez-la sous Réglages, Données, Sources de listes de menaces. DENIS la retélécharge aussi de lui-même au prochain examen, toutes les 6 heures. |
| La période d’apprentissage de tout le réseau est en pause depuis … (4.10.1, code `learning_paused`) | Quelqu’un a mis en pause *Redémarrer le mode apprentissage* sur la page Règles. Une pause arrête le compte à rebours, pas le silence : DENIS n’émet d’alerte pour aucun appareil tant qu’une personne n’a pas repris ou terminé la période. Après 7 jours, la liste *À vérifier* du tableau de bord le dit aussi. |
| La tâche de fond *X* a échoué N fois de suite (4.5) | L’une des tâches qui réconcilient les éléments de travail ou fusionnent les appareils réunis ne cesse d’échouer. L’erreur est dans l’avertissement ; le journal du service en dit plus. |
| La tâche d’arrière-plan *X* tourne depuis … sans se terminer (4.10.1) | Une exécution d’une tâche d’arrière-plan a pris plus de six heures, la tâche ne redémarre donc pas. Le journal du service nomme ce qu’elle faisait en dernier ; un redémarrage du service DENIS la relance à neuf. |
| Les clés d’accès sont désactivées sur cette console / Les clés d’accès enregistrées ont été faites pour *ancien* (4.5) | Dit au démarrage et gardé sur la page : la politique de connexion exige des clés d’accès mais elles ne peuvent pas être utilisées à ce démarrage (pas de `--public-url`, ou une nouvelle adresse publique). Les comptes limités aux clés d’accès se connectent avec leur mot de passe jusqu’à ce qu’elles refonctionnent ; `denis user reset-passkeys <name>` retire les anciennes clés d’un compte. Depuis la 4.7.0 aussi quand la politique de clés d’accès est désactivée mais que la politique *second facteur requis* couvre des comptes dont le seul second facteur est une clé d’accès (pas d’application d’authentification) : ils se connectent avec leur seul mot de passe tant que les clés d’accès sont désactivées. Un compte dont l’application d’authentification ne peut pas être lue est compté aussi (DENIS ne peut pas savoir qu’il en a une). Simple avis ; la connexion se comporte comme avant. |
| Cette base est plus ancienne que celle qu’a exécutée en dernier cette installation (4.5) | Une restauration à partir d’une copie plus ancienne a été détectée au démarrage (voir plus haut). Affiché pendant 30 jours. |
| Le nœud de secours *hôte* exécute DENIS *version* … (4.5) | Le nœud de secours d’une paire PostgreSQL ne peut pas ouvrir le schéma de la base et ne prendrait pas le relais. Mettez-le à jour. |
| L’export vers *cible* n’a pas fonctionné depuis *âge* / Les réglages d’export SIEM enregistrés ne passent pas les vérifications de cette version (4.5) | L’export SIEM ou OpenObserve échoue depuis 15 minutes, ou ses réglages enregistrés échouent à une vérification de cette version (l’export continue comme configuré). |
| Les réglages enregistrés de l’export SIEM ne peuvent pas être lus (4.11.0) | DENIS ne peut pas lire ce qui est enregistré, rien n’est donc envoyé. C’est affiché aussitôt, même quand l’export était désactivé. Saisissez à nouveau les réglages et enregistrez-les. |
| L’autorité TLS locale dans *dossier* ne peut pas être lue (4.5) | `ca.pem`/`ca.key` sont là mais ne s’ouvrent pas ; ils ne sont pas remplacés d’eux-mêmes (les agents les épinglent). Restaurez-les, ou supprimez les deux pour en faire une nouvelle. |
| N appareils ont été supprimés de la base alors que la découverte les avait encore / N appareils … ont été retirés (4.5, conseil) | L’inventaire vivant a abandonné des lignes que la base n’avait plus, ou la passe de vieillissement d’un site presque plein a retiré des appareils auxquels rien ne se référait. Revus, ils reviennent comme nouveaux appareils. |
| Des rapports de ces agents ont disparu / Des agents distants ont abandonné N enregistrements de flux / Deux collecteurs rapportent comme le même agent (4.5) | Un trou dans la séquence de rapports d’un agent (depuis la 4.5.4 lu dans le registre des lots, un redémarrage du maître ne l’efface donc pas ; affiché pendant un jour, avec le nombre de rapports et l’âge du dernier trou), des enregistrements que ses tampons pleins ont chassés tant que le maître ne pouvait pas les prendre, ou deux processus avec un même identifiant d’agent (une machine clonée). |
| Des rapports de ces sites ont été interrompus sur ce maître / ont échoué à chaque fois et ont été mis de côté / ont été refusés par ce maître (4.5.4) | Tout ou partie d’un rapport envoyé par un site distant n’est pas dans cette base. Chaque avertissement nomme les sites avec un nombre et l’âge du cas le plus récent, pendant un jour ; **Sites** liste chaque cas des 7 derniers jours avec sa plage de temps et sa raison. Voir [Lacunes dans ce qu’un site distant a rapporté](#lacunes-dans-ce-quun-site-distant-a-rapporté). |
| DENIS n’a pas pu lire ces commutateurs depuis ce serveur pendant N lectures de suite (4.6.0) | Trois tentatives ou plus d’affilée pour lire un commutateur activé ont échoué. Ce serveur n’obtient pas de réponse ; cela ne dit pas que le commutateur est en panne. Vérifiez l’adresse, les identifiants SNMP et la route depuis ce serveur ([Dépannage](troubleshooting.md)). |
| L’adresse enregistrée de ces intégrations contient un nom d’utilisateur ou un mot de passe : … (4.10.0, code `address_with_credentials`) | L’intégration a été enregistrée avant que DENIS refuse une telle adresse. Elle continue de fonctionner. Ouvrez chacune dans les *Réglages* : l’adresse est montrée sans cette partie. Saisissez les identifiants dans les champs prévus, enregistrez, et changez ce mot de passe, parce que des sauvegardes et copies antérieures peuvent le contenir. |
| N actions faites par DENIS par une voie qu’il n’utilise plus n’ont pas d’échéance (4.7.0, code `nac_no_end`) | Deux sortes d’enregistrements qu’aucune tâche ne termine : la tâche d’expiration et la réconciliation les laissent, seule une personne le peut donc. Les ports de commutateurs que le premier contrôle de ports (4.0 et 4.1) a désactivés, et les blocages faits par la demande Block propre d’un connecteur (jusqu’à 4.6, marqués « Ancienne requête Block » dans la liste). La note compte les enregistrements encore en vigueur, par sorte et par connecteur. Levez les actions de port sous *Réseau* → *Réponse* → *Actuellement bloqué par DENIS* ; là où DENIS ne peut plus le faire (le commutateur a été retiré, n’a pas d’identifiant d’écriture ou a une autre adresse, ou le port a été renommé), fermez l’enregistrement avec *Résolu à la main*. Les blocages de l’ancienne demande Block se lèvent sur l’appareil à la main depuis la 4.9.0, puis se ferment avec *Résolu à la main*. La note qui la précède dans la liste, « N actions d’application de DENIS sont en vigueur » (code `nac_ports_disabled`), compte toutes les actions en vigueur de toute sorte et se termine quand chacune se termine. |
| Enregistrement N : DENIS ne peut pas lever / ne lève plus / ne lève pas le blocage de … fait par … par une ancienne demande Block (4.9.0, codes `nac_old_row_manual_release`, `nac_old_row_connector_gone`, `nac_old_row_no_target` et `nac_old_row_other_destination`) | Un avertissement par enregistrement (au plus dix) que la vérification de démarrage de la 4.9.0 a trouvé encore en vigueur et que DENIS ne lève pas : depuis la 4.9.0, il n’en lève aucun (`nac_old_row_manual_release` ; les blocages de clients UniFi sont plutôt transformés en actions ordinaires), et il nomme trois cas à part : son connecteur a été retiré ou est d’une sorte que cette version ne connaît pas (`nac_old_row_connector_gone`), l’enregistrement ne dit pas ce qui a été bloqué (`nac_old_row_no_target`), ou un enregistrement UniFi nomme un autre contrôleur ou site que le connecteur maintenant, ou ne dit pas lequel (`nac_old_row_other_destination` : retirez le blocage sur le contrôleur et le site où il a été fait). Retirez le blocage sur l’appareil à la main (l’entrée que DENIS a faite a un nom ou un commentaire commençant par `DENIS`), puis fermez l’enregistrement sous *Réseau* → *Réponse* → *Actuellement bloqué par DENIS* avec *Résolu à la main* (le mot de passe, une raison et la case). L’avertissement disparaît quand l’enregistrement est fermé. Voir [Actions sans échéance](enforcement.md#actions-sans-échéance-470). |
| Les lectures des commutateurs sont en retard (4.6.0) | La dernière lecture planifiée d’un commutateur a commencé plus de deux intervalles après son échéance. Les commutateurs sont lus l’un après l’autre, un commutateur lent ou silencieux retarde donc les autres. |
| Les compteurs de trafic de … ont été laissés hors de certaines lectures (4.6.0) | Dans au moins 3 des 12 dernières lectures d’un commutateur, les compteurs ont pris plus que leurs 5 secondes et ont été sautés. La liste des ports et la topologie ont quand même été lues. |
| … n’offre aucun compteur de trafic que DENIS puisse utiliser (4.6.0) | La santé des ports est activée, et la dernière lecture du commutateur n’a trouvé aucun compteur d’octets (ni 64 bits ni 32 bits). Un port dont les seuls compteurs sont en 32 bits, trop petits pour sa vitesse à cet intervalle, dit « Non proposé par ce commutateur » sur sa propre ligne sans cet avertissement. |
| … n’est pas lu : *raison* (4.6.0) | La dernière tentative, du dernier intervalle, n’a pas été permise par une politique de cette installation (la politique sortante du locataire). |
| Contrôles de service (4.6.0, codes `checks_job_stalled`, `checks_late`, `checks_icmp_not_permitted`, `checks_store_failing` ; conseil : `checks_passive_only`, `checks_near_limit`) | La tâche n’a pas terminé de passe depuis des minutes ; les contrôles s’exécutent en retard ; ce serveur ne peut pas envoyer de ping (donnez au service `CAP_NET_RAW` ou définissez `net.ipv4.ping_group_range`) ; les contrôles ne peuvent pas être lus dans la base ; ce serveur a été démarré en passif seulement ; 90 contrôles ou plus sur au plus 100 sont listés. Chacun est expliqué dans [Contrôles de service](service-checks.md#avertissements-de-santé-des-contrôles-de-service). |
| Modifications de configuration (4.6.0, codes `config_partial`, `config_read_failing` ; conseil : `config_not_supported`) | Seule une partie des horodatages de configuration d’un commutateur a pu être lue ; ils n’ont pas pu être lus pendant plus de 3 lectures ; le commutateur n’en offre aucun. Rien de non lu n’est comparé. Voir [Modifications de configuration](config-changes.md#avertissements-de-santé-et-états). |

Ces lignes de Santé sont produites par les contrôles et la surveillance de configuration eux-mêmes et montrées sur la page Santé comme dans la console ; leurs codes ne changent pas. Les autres avertissements nouveaux en 4.6.0 portent aussi un `code` stable (depuis la revue 4.6.0) : `switch_unreadable`, `switch_reads_late`, `switch_counters_skipped`, `switch_counters_not_offered`, `switch_not_allowed`, `db_migrated_without_copy`, `backup_copy_heavy`, `db_wal_large`, `east_west_capped`, `passive_dns_capped`, `flows_unchecked`, `nac_unlisted_moves`, `nac_ports_disabled`, `nac_no_end` (4.7.0), `nac_old_row_connector_gone` et `nac_old_row_no_target` (4.9.0), `nac_plain_credentials`, `nac_invalid_config`, `address_with_credentials`, `msp_mirror_not_sending` et `storage_read_only` (4.10.0), `agent_batch_interrupted`, `agent_batch_set_aside`, `agent_batch_refused`, `agent_batches_dropped`, `agent_batches_lost`. Les problèmes de l’ordinateur (4.8.0) sont `host_clock_unsynchronised`, `host_capture_not_reading`, `host_swap_pressure`, `host_backup_space_low`, `host_restart_wanted` (conseil) et `host_figures_old` (4.10.1) ; voir [Problèmes de l’ordinateur dans Santé](#problèmes-de-lordinateur-dans-santé-480). Un script compare le code, jamais la phrase.

Une personne qui ne peut lire que certains sites voit les avertissements qui nomment des agents (rapports disparus, interrompus, mis de côté, refusés ou abandonnés au site, enregistrements de flux abandonnés, deux collecteurs comme un même agent) seulement pour ces sites ; les autres sont laissés de côté, non comptés. Le nombre de changements d’état d’application hors du tableau d’états de DENIS est montré sur la page Santé, non compté dans la pastille du menu.

**Tableaux d’états.** Chaque statut que garde DENIS (une action d’application, le marqueur de mise à jour, une proposition d’Autopilot, une suggestion d’identité, l’envoi d’un avis, un élément de travail, un locataire, un message dans la file d’envoi) a ses changements permis dans un seul tableau. Depuis la 4.7.0, une action d’application n’est pas avancée par un changement que son tableau ne liste pas : rien n’est écrit et le journal le dit avec le code `unlisted_move`. Une levée, une expiration ou une vérification qui trouve que le changement a disparu n’est jamais refusée ; quand elle n’est pas dans le tableau, elle est écrite, marquée dans le journal d’état de l’action et comptée sur la page Santé comme avant. Depuis la 4.10.1, les propositions d’Autopilot, les suggestions d’identité, les avis, les éléments de travail et les locataires suivent la même règle : un changement que leur tableau ne liste pas est refusé et journalisé avec ce code. Le marqueur de mise à jour est l’exception : un changement non listé est écrit et journalisé comme `error`, parce qu’un refus à cet endroit pourrait arrêter à mi-chemin une mise à jour ou un retour à la version antérieure. Pour regarder : `grep unlisted_move` dans le journal du service (`journalctl -u denis` sous Linux). Un message dans la file d’envoi n’était déjà avancé que selon son tableau par les instructions de la base elles-mêmes ; depuis la 4.7.0, un message en cours d’envoi ne peut être abandonné que par le nœud qui l’envoie (dans une paire, un nœud dont la réclamation a été reprise par l’autre ne peut plus mettre fin à l’envoi de l’autre).

**Travail en arrière-plan** (au bas de la page Santé, replié) liste chaque tâche périodique avec sa dernière exécution terminée, sa dernière tentative et la dernière erreur ; chaque ligne de service avec son statut et le dernier bon moment ; et chaque tâche supervisée avec son état, ses redémarrages et sa dernière erreur. Les tâches périodiques tiennent leur enregistrement dans la base (réglages `jobrun.<job>`), il survit donc à un redémarrage. Quand la page Santé elle-même ne peut pas être lue (`/api/system` échoue), la page dit « La santé n’a pas pu être lue » avec la raison et la pastille du menu montre **!**, au lieu de garder la dernière bonne page.

Ces avertissements disparaissent quand la cause cesse. Un redémarrage remet les compteurs à zéro (pas la cause).

## Lecture des commutateurs (santé des ports, 4.6.0)

La santé des ports est Expérimentale ; ce qu’elle lit et montre est dans [Commutateurs](switches.md#état-des-ports--trafic-erreurs-et-redémarrages-expérimental-460). Pour la personne qui exploite DENIS :

* **Le tableau de Santé *Lectures des commutateurs*** a une ligne par commutateur de la liste : sa santé des ports (activée, désactivée, ou non décidée pour un commutateur d’avant la 4.6.0), la dernière lecture et la dernière bonne, le retard avec lequel la dernière lecture planifiée a commencé, les échecs d’affilée, le temps pris, ce qu’il est advenu des compteurs (lus, en partie, sautés, non proposés, pas encore dus, désactivés), les ports échantillonnés et les 24 dernières heures (échouées, sautées, non autorisées). Il est construit à partir d’une ligne par tentative de lecture d’un commutateur (table `switch_polls`), écrite pour chaque commutateur avec la santé des ports activée ou désactivée. Il dit comment ce serveur réussit à lire le commutateur, jamais si le commutateur fonctionne.
* **Le budget de lecture.** Les commutateurs sont lus l’un après l’autre, un verrou par commutateur (la relecture d’une action sur un port attend le même verrou). Les compteurs sont lus dans la lecture du commutateur, juste après sa liste de ports, avec une limite de 5 secondes pour tous et un réessai par requête ; quand elle est épuisée, les compteurs sont « sautés » pour cette lecture et le reste du commutateur est lu comme d’habitude. Ils ne sont lus que quand la dernière mesure d’un port a au moins 4 minutes, un **Lire maintenant** juste après une lecture planifiée, ou un intervalle de 60 secondes, n’ajoute donc pas de seconde mesure. Les 5 secondes et les 4 minutes sont fixes en 4.6.0.
* **Recul.** Un commutateur dont trois lectures planifiées d’affilée ont échoué n’est lu qu’un intervalle sur deux jusqu’à ce qu’une lecture réussisse ; un **Lire maintenant** réussi le remet aussitôt sur la planification normale. Une lecture que la politique sortante du locataire ne permet pas écrit au plus une ligne « non autorisée » par intervalle.
* **Haute disponibilité.** Seul le nœud actif lit les commutateurs ; un nœud qui perd son bail pendant qu’un commutateur répond n’écrit rien de cette lecture.
* **Lectures supplémentaires (4.6.0).** Avec la santé des ports activée, une lecture demande aussi les chiffres de processeur, de mémoire et de PoE, et avec la surveillance de configuration d’un commutateur Cisco activée, trois horodatages. Elles s’exécutent dans une phase à elles avec une limite de 3 secondes qui se situe dans le temps qu’avaient déjà les compteurs (le verrou par commutateur n’est donc pas tenu plus longtemps qu’avant), un réessai par requête, et chaque table coupée à 256 lignes. Quand les compteurs ont utilisé tout leur temps, les suppléments sont sautés pour cette lecture (« inconnu », jamais 0 %). Ils ne font jamais échouer la lecture. Voir [Commutateurs](switches.md#chiffres-de-lappareil--processeur-mémoire-durée-de-fonctionnement-460).
* **L’agrégation horaire** s’exécute dans le cycle de conservation horaire sur le nœud actif, au plus 48 heures par commutateur et par passe. Un échec est écrit dans le journal et réessayé l’heure suivante ; les échantillons bruts qu’elle couvre sont gardés jusqu’à sa réussite. Quand des heures enregistrées (de ports ou de contrôles de service) sont plus récentes que l’horloge de cet ordinateur, une ligne du journal demande de vérifier l’horloge, et l’agrégation reprend à partir de l’heure la plus récente antérieure à l’horloge. Parmi les heures plus récentes, celles dont les échantillons bruts sont encore gardés sont supprimées et additionnées de nouveau le moment venu ; les autres restent, une horloge en retard ne fait donc perdre aucun historique.
* **Métriques** : `denis_switch_read_fail_streak` et `denis_switch_read_lag_seconds`, voir [Superviser DENIS lui-même](#superviser-denis-lui-même-prometheus).
* **Sauvegarde et restauration.** Les tables de santé des ports (`port_samples`, `port_last`, `switch_polls`, `infra_conditions`, et depuis la 4.6.0 `port_link_changes`, `poe_ports`, `port_hourly`, `switch_hourly`) font partie de la base et de chaque sauvegarde ; elles ne contiennent aucun identifiant (le texte d’erreur d’une lecture est enregistré sans secrets). Les communautés SNMP et les mots de passe SNMPv3 sont laissés hors des sauvegardes comme les autres secrets d’intégration : après une restauration, saisissez-les à nouveau, sinon les lectures de ces commutateurs échouent et « impossible à lire » s’ouvre après trois d’entre elles (meilleure estimation de ce que voit un opérateur ; non essayé). L’historique restauré se termine à l’heure de la sauvegarde : quand le trou dépasse trois intervalles (au moins une heure), la première lecture après la restauration montre « Inconnu : trop longtemps depuis la lecture précédente » au lieu d’une moyenne sur celui-ci, et la lecture suivante est de nouveau mesurée. Les conditions sont telles qu’elles étaient au moment de la sauvegarde et sont rejugées à partir de la lecture suivante.
* **Effacer toutes les données** supprime les quatre tables avec le reste de l’inventaire ; retirer un commutateur de la liste supprime ses lignes ; l’élagage horaire garde la [période d’historique des ports](#conservation).
* **Retour en arrière.** Le schéma V66 garde le plancher de compatibilité : sur SQLite, une version qui connaît le plancher mais s’arrête à V65 ouvre telle quelle une base avec les tables de santé des ports et les laisse tranquilles avec leurs lignes, revenir en arrière est donc un échange de programme et l’historique est toujours là pour la mise à jour suivante ([Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)). Sur PostgreSQL, une version sous le numéro de schéma de la base la refuse en 4.6.0 quoi que dise le plancher, et le chemin du retour est l’export pris avant la mise à jour. Pour retirer les tables à la main, voir [Revenir en arrière depuis la V66](#revenir-en-arrière-depuis-la-v66) et, pour les tables ultérieures, [V68](#revenir-en-arrière-depuis-la-v68).

## Contrôles de service et modifications de configuration (4.6.0, expérimental)

Les deux sont Expérimentaux et désactivés jusqu’à ce qu’un administrateur ajoute un contrôle ou active la surveillance pour un commutateur. Ce qu’ils font est dans [Contrôles de service](service-checks.md) et [Modifications de configuration](config-changes.md). Pour la personne qui exploite DENIS :

* **Haute disponibilité.** Seul le nœud actif exécute les contrôles, lit les commutateurs et lève leurs avis. Un résultat arrivé après qu’un nœud a perdu son bail est abandonné, pas écrit.
* **Passif seulement.** Un serveur démarré avec `--passive-only` n’exécute aucun contrôle (Santé le dit) ; il lit toujours un commutateur qu’un administrateur a configuré, et cette lecture porte les horodatages de configuration quand la surveillance est activée.
* **Ce qu’envoie un contrôle.** Seulement aux cibles listées, depuis les adresses propres de ce serveur, voir [Sécurité](security.md#contrôles-de-service-460-expérimental). Prévoyez une règle de pare-feu pour ICMP, les ports TCP listés et le DNS depuis ce serveur si vous filtrez le trafic sortant.
* **Sauvegarde et restauration.** Les tables des contrôles (`check_runs`, `check_state`, `check_hourly`) et des changements de configuration (`config_state`, `config_events`) font partie de la base et de chaque sauvegarde. La liste des contrôles est un réglage (`checks.list`) et fait partie des réglages ; le réglage industriel est `checks.ot_policy`. Aucun mot de passe, secret ni configuration n’est dans aucune d’elles. Après une restauration, les contrôles reprennent à leur prochaine échéance, et la première lecture de la configuration d’un commutateur après une restauration est de nouveau une première (elle ne fait aucun événement).
* **Effacer toutes les données** supprime les tables des deux ; retirer un contrôle ou un commutateur supprime ses lignes.
* **Retour en arrière.** Les schémas V68, V69, V70, V71 et V72 gardent le plancher de compatibilité : une version 4.6.0 qui ne les connaît pas utilise une telle base telle quelle et laisse les nouvelles tables, colonnes et index tranquilles (voir [Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)). Pour les retirer à la main : [V72](#revenir-en-arrière-depuis-la-v72), [V71](#revenir-en-arrière-depuis-la-v71), [V70](#revenir-en-arrière-depuis-la-v70), [V69](#revenir-en-arrière-depuis-la-v69), [V68](#revenir-en-arrière-depuis-la-v68).

## Est-ce votre connexion, ou est-ce DENIS ?

Le bouton à icône à côté de **Scanner maintenant**, dans l’en-tête, ouvre un **test de stabilité de la connexion** de 10 à 20 secondes — pas un test de débit. Il mesure la perte de paquets, la gigue et la latence sur deux tronçons à la fois : la connexion propre de ce navigateur vers DENIS, et la connexion propre de DENIS vers votre passerelle ou un résolveur public (à votre choix, sous les réglages propres du test — prenez « passerelle seulement » sur un réseau sans accès Internet). Parce que les deux tronçons sont mesurés, le résultat peut dire *quel côté* était instable, pas seulement que quelque chose l’était.

Le résultat note la connexion séparément pour la navigation web, un appel vidéo et la diffusion 1080p/4K — chacun tolère différemment la perte et la gigue, l’une est donc souvent correcte tandis qu’une autre est limite ou mauvaise, chacune avec le chiffre précis qui l’a déclenchée. Il dit aussi si l’activité réseau récente propre de DENIS (un balayage ou un scan) a chevauché le test et a mesurablement aggravé les choses, n’a eu aucun effet, ou ne s’exécutait pas du tout (un balayage qui était déjà en cours quand le test a commencé compte aussi) — la question à laquelle cette fonction existe pour répondre. Chaque résultat est enregistré et montré sur la page **Santé** avec un court historique, de sorte qu’un motif entre les tests (un balayage toujours corrélé avec des ennuis, par exemple) devient visible avec le temps.

## Suivre une correction : éléments de travail

Un constat ou un élément de Principales expositions peut être transformé en **élément de travail** (*Suivre la correction…*, depuis le panneau de l’appareil ou la page Constats) : un responsable, un statut, une échéance et des notes, et facultativement un ticket Jira ou ServiceNow lié (DENIS peut le créer, ou vous pouvez en lier un existant à la main). Quand un ticket a été créé mais que sa réponse s’est perdue, l’essai suivant trouve et lie ce ticket au lieu d’en créer un second (à partir de la 4.10.1). DENIS confirme lui-même la correction, par l’une de trois méthodes selon ce qui a du sens pour ce constat : rescanner l’appareil, vérifier que l’enregistrement sous-jacent a simplement disparu, ou surveiller qu’il n’y a plus eu de contact correspondant au problème pendant un nombre d’heures défini (24 par défaut, un administrateur peut le changer) tant que l’appareil reste en ligne. Une correction confirmée est surveillée pendant 30 jours et se rouvre automatiquement si le problème revient.

Un élément de travail fait depuis les *Constats associés* d’un [incident](incidents.md#constats-associés) retient de quel incident il a été suivi (« Depuis l’incident n° 12 », un lien) et le garde quand l’incident est ensuite résolu ou vieillit ; un élément de travail fait depuis la page Constats ou un panneau d’appareil n’en a pas.

## Ce que fait DENIS pendant qu’une fonction est désactivée (4.6.2)

Une fonction désactivée, ou qui n’a rien sur quoi travailler, ne fait aucun travail en arrière-plan au-delà d’un bref coup d’œil de temps en temps. Mesuré avec un test qui exécute les tâches de fond d’une nouvelle installation (aucun canal, aucun commutateur, aucune action d’application, Autopilot désactivé, pas de liaison MSP) pendant dix minutes simulées : environ 420 accès à la base au lieu d’environ 1 640 (vérifié par le test `idle_cost_tests` ; il échoue quand une tâche redevient plus occupée). Ce que vous pouvez remarquer :

| Tâche | Au repos | Quand elle se met à travailler |
|---|---|---|
| Notifications | les avis en attente sont quand même envoyés ; la liste des appareils n’est lue que quand un canal a de nouvelles alertes | inchangé |
| File d’envoi | une file vide est regardée une fois par minute au lieu de toutes les 5 secondes | aussitôt quand DENIS met un message en file ; une nouvelle tentative qui attend garde les 5 secondes |
| Actions d’application temporisées | sans action au registre, une lecture toutes les 30 secondes et aucune écriture (4.7.0 ; toutes les 10 secondes auparavant) | la tâche est réveillée quand une action reçoit une échéance ou une plus proche, et dort jusqu’à la plus proche ; une action se termine dans les 10 secondes de son échéance, au plus 30 |
| Autopilot (désactivé) | le nettoyage s’exécute une fois par heure au lieu de chaque minute | de nouveau chaque minute tant qu’une proposition antérieure est encore ouverte, reportée ou approuvée, elle se termine donc toujours à temps |
| Réponses téléphoniques d’Autopilot (ntfy) | cherchées une fois par minute tant qu’Autopilot est désactivé ou qu’aucun canal ntfy appairé n’approuve | toutes les 5 secondes dès que l’un le fait |
| Interrogation des commutateurs | sans commutateur listé, une lecture de la liste toutes les 30 secondes et une passe complète toutes les 10 minutes | un commutateur enregistré dans la liste est lu à la passe suivante |
| Liaison MSP | sans liaison, ou liaison désactivée, la liaison est lue toutes les 10 secondes au lieu de toutes les 2 | un appairage dans la console connecte aussitôt ; un depuis la ligne de commande en 10 secondes |

## Quelle taille peut atteindre une installation

Mesuré sur un portable (8 cœurs, SQLite, version de publication, un site synthétique), pas sur un serveur et sans vrais navigateurs, lisez-le donc comme un ordre de grandeur :

| Appareils dans une base | Utilisateurs de console en même temps | Résultat |
|---|---|---|
| jusqu’à 10 000 | jusqu’à 4 | confortable : le cycle d’écriture de 2 secondes se termine en moins de 0,2 s et les pages de la console répondent en bien moins d’une seconde |
| jusqu’à 1 000 | 16 | confortable |
| 10 000 | 16 | le cycle d’écriture prend jusqu’à 1,9 s (tout le cycle) et les pages jusqu’à 1,3 s |
| 50 000 | 1 utilisateur occasionnel | le cycle d’écriture prend 1,1 s, 1,9 s au pire ; avec quatre utilisateurs il prend du retard. Non pris en charge |

Ces chiffres datent d’avant la 4.10.1, quand tout le travail partageait une seule connexion à la base : une page lente (une liste d’appareils à 50 000 appareils prend 0,25 à 0,45 s, un rapport jusqu’à 1,5 s) retenait les écritures derrière elle. Le moteur lui-même n’était pas la limite. Depuis la 4.10.1, les lectures de listes et de détails ont leur propre connexion (plus haut) et ne retiennent plus les écritures ; le tableau n’a pas été mesuré de nouveau. Un ensemble de plusieurs connexions de lecture n’est pas construit (un prototype dans le banc d’essai gardait le cycle d’écriture à 0,3 à 0,4 s avec 16 utilisateurs à 50 000 appareils). Des bases séparées (une par locataire) ont des connexions séparées ; plusieurs sites dans une base n’ont pas été mesurés.

**Avec capture en direct (4.5.1).** Un second ensemble de mesures a exécuté toute la chaîne à la fois sur le même portable : trafic synthétique de 35 000 trames par seconde, le détecteur, le cycle d’écriture de 2 secondes et des lecteurs de console (exécutions uniques de 60 secondes sur une machine occupée, les différences inférieures à environ 30 % sont donc du bruit) :

| Appareils | Lecteurs de console | Plus long cycle d’écriture | Liste des appareils (95e centile) | Pic de mémoire |
|---|---|---|---|---|
| 20 000 | 0 / 4 / 16 | 0,6 / 1,1 / 1,9 s | - / 0,26 / 0,53 s | 0,6 / 1,2 / 1,4 Go |
| 30 000 | 0 / 4 / 16 | 0,9 / 1,2 / 2,3 s | - / 0,35 / 0,79 s | 0,8 / 1,9 / 2,0 Go |

Aucune trame n’a été perdue dans aucune de ces exécutions. Avant la 4.5.1, le plus long cycle d’écriture à ces tailles était de 3,3 à 3,9 s, parce qu’il attendait derrière de longues écritures de connexions et de noms DNS passifs et derrière l’enregistrement périodique du détecteur ; celles-ci vont maintenant à la base par petites étapes. À 149 000 trames par seconde et à 50 000 appareils, la même configuration n’a pas été répétée avec la 4.5.1 et doit être lue d’après les chiffres de la 4.5.0, qui s’y bloquaient. **Vérifié jusqu’à 30 000 appareils à 35 000 trames par seconde. Lisez-le comme la plus grande taille qu’une installation SQLite a montré pouvoir gérer sur ce portable ; au-delà, ce n’est pas mesuré.** Les lecteurs de ce test chargent toute la liste des appareils à chaque appel, comme une console sans plafond, et chaque décodage est grand : prévoyez 2 Go de mémoire ou plus pour 30 000 appareils avec plusieurs personnes dans la console. Les appels d’état et d’exposition de la console, que la 4.5.1 lit sans décoder chaque appareil, restent près de 0,1 à 0,3 Go dans un test séparé du serveur seul.

**Ce qu’est ce tableau, en termes simples.** Il vient d’un banc d’essai synthétique, pas d’un réseau réel, et les chiffres sont une orientation, pas une promesse :

* Le trafic est fait de **trames générées remises au worker de capture**. Ni carte réseau, ni pilote, ni noyau n’étaient impliqués, « aucune trame perdue » signifie donc aucune trame perdue *à l’intérieur de DENIS*. Les pertes dans le noyau ou le pilote sur une vraie interface ne sont pas comptées : le banc n’a que les compteurs logiciels propres de DENIS.
* Les **observations DNS sont injectées devant le détecteur**, pas analysées à partir de paquets.
* Les **lecteurs de console appellent le stockage directement, pas par HTTP**. Il n’y a ni serveur web, ni TLS, ni connexion, ni navigateur dans leur temps, les vraies pages sont donc plus lentes que les chiffres.
* **Le « plus long cycle d’écriture » est le temps de l’écriture en base elle-même** (`FlushPlan::write`, l’étape qui enregistre les appareils modifiés), pas tout le cycle avec le détecteur et l’échantillonnage autour.
* Chaque case est une **seule exécution de 60 secondes** sur un portable qui faisait autre chose. Les différences sous environ 30 % sont du bruit ; ne lisez pas une case contre une autre comme une tendance.

**PostgreSQL n’est pas une accélération pour un site.** Il reste le choix pour la haute disponibilité. Écrire un appareil modifié est un aller-retour, et PostgreSQL valide une fois par bloc : le cycle d’écriture (`FlushPlan::write`) remet les appareils modifiés au stockage par blocs d’au plus 500 (`save_assets_batch`), et PostgreSQL valide chaque bloc comme une transaction (environ 4 ms par aller-retour contre 0,1 ms sur SQLite). Les chiffres mesurés datent toutefois d’**avant** cela : ils ont été pris quand le cycle d’écriture validait encore une fois par appareil, sur la configuration de test (PostgreSQL dans Docker sur un portable, donc plus lent qu’un serveur natif) : 1,5 s à 10 000 appareils sans utilisateurs, et au-delà du cycle de 2 secondes à 50 000. L’écriture par blocs n’a **pas été mesurée de nouveau**, l’estimation d’environ 5 000 appareils par site sur PostgreSQL est donc **l’ancienne mesure sur l’ancien chemin d’écriture** ; elle est probablement prudente maintenant, et non vérifiée sur du matériel de serveur.

### Lacunes dans ce qu’un site distant a rapporté

Un agent distant envoie ses observations en rapports numérotés et renvoie un rapport jusqu’à ce que le maître l’acquitte. À partir de la 4.5.4, le maître écrit une ligne par rapport dans un registre (table `agent_batches`) : quel site, quelle exécution et quel numéro, le SHA-256 du corps, la plage de temps que couvrent ses enregistrements, et **jusqu’où le maître est allé avec lui**. Le rapport lui-même n’est pas stocké. Le registre est ce qui rend ces cas visibles et bornés :

| Ce qui s’est passé | Ce que fait le maître | Ce que vous voyez |
|---|---|---|
| Le maître s’est arrêté ou a échoué pendant qu’il appliquait un rapport (un plantage, un redémarrage, une erreur de base) | L’agent renvoie le rapport. Le maître continue après la dernière partie qu’il avait commencée. La partie commencée quand il s’est arrêté n’est **pas appliquée de nouveau** (il ne peut pas savoir si elle s’est terminée, et rien n’est jamais compté deux fois) ; tout ce qui suit est appliqué. | Le rapport est listé comme incomplet avec la partie manquante (par exemple « enregistrements de flux »). S’il s’est arrêté avant qu’aucune partie comptante soit commencée, le renvoi applique tout et rien n’est listé. |
| Le maître s’est arrêté et l’agent n’a jamais renvoyé le rapport (il a abandonné, ou a été réinstallé) | Après 6 heures sans renvoi, le rapport est fermé. | Listé comme « interrompu et non renvoyé » depuis la partie où il s’est arrêté. Avant cela, à partir de 10 minutes, comme « en attente du renvoi par le site ». |
| Un rapport a échoué 10 fois de suite avec une faute du programme (une panique), aussi à travers des redémarrages du maître | Il est mis de côté : l’agent est prié de l’abandonner, et plus rien n’en est appliqué. Une faute dans une seule partie comptante ne coûte que cette partie : le renvoi la laisse de côté et applique le reste. | Listé comme « mis de côté ». Gardez le journal du service et signalez-le. |
| Des rapports ne sont jamais arrivés (l’agent les a abandonnés : le maître était absent trop longtemps, un rapport était trop grand ou a été refusé) | Le rapport suivant qui arrive montre le trou dans les numéros. | Listé comme « N rapports jamais arrivés », avec la plage de temps entre le rapport précédent et le suivant. |
| Un second corps, différent, est arrivé sous un numéro qui en a déjà un | Il est refusé (un numéro, un corps). Si le premier corps était encore inachevé, il est fermé comme incomplet. | Listé comme « refusé ». Deux collecteurs fonctionnant avec la configuration d’un même agent (une machine clonée avec sa file) sont la cause habituelle. |

Où : **Sites** montre « Données incomplètes : N » sous l’heure du dernier rapport d’un site, avec une ligne par cas (plage de temps, raison, numéro de rapport) pendant 7 jours ; **Santé** avertit pendant un jour ; la cloche reçoit un avis de catégorie *agent* par site (au plus un par heure, les répétitions comptées), qui suit vos canaux de notification comme tout avis. L’heure du « dernier rapport » d’un site seule ne vous le dit pas : un site peut rapporter toutes les quelques secondes et avoir quand même une lacune.

Ce que cela ne fait pas (documenté) : cela ne ramène pas la partie manquante, et cela ne rend pas durable la mémoire propre du détecteur. Les comptes de volume et de référence sont gardés en mémoire et enregistrés selon la planification du détecteur, comme pour la capture locale, un plantage du maître peut donc en perdre quelques minutes pour des rapports que le registre dit appliqués. Une étape dont l’achèvement n’a pas pu être écrit (la base a disparu à cet instant) est traitée comme interrompue : le registre se trompe du côté « incomplet », jamais du côté d’un double comptage.

Les lignes du registre sont gardées 7 jours après leur dernier changement, élaguées chaque heure. Par site, au plus les 2 000 lignes les plus récentes de rapports appliqués en entier sont gardées (à un rapport toutes les 15 secondes, environ 8 heures ; elles ne servent qu’à reconnaître un renvoi) et au plus les 20 000 plus récentes des autres, de sorte qu’une lacune reste listée ses 7 jours (depuis la 4.6.0 ; auparavant, les lignes appliquées comptaient dans les mêmes 2 000 et chassaient une lacune après environ 8 heures). À environ 150 octets par ligne, cela fait environ 3 Mo par site au plus (meilleure estimation, non mesuré). Supprimer un site supprime ses lignes. **Sites** et **Santé** lisent au plus 100 cas par site (Sites liste les 20 plus récents), de sorte qu’un site avec beaucoup de rapports refusés ne cache pas les autres ; quand le registre ne peut pas être lu, **Sites** liste quand même les sites et dit qu’il ne peut pas savoir ce qui manque.

## Mise à niveau

DENIS peut se mettre à jour depuis les publications GitHub (ou, si GitHub est inaccessible, depuis l’hôte de repli), avec une sauvegarde d’abord, et peut mettre à jour ses agents distants depuis la console ([Mises à jour](updates.md)). Pour mettre à jour à la main :

1. Faites une sauvegarde (ci-dessus).
2. Remplacez le binaire `denis` et redémarrez le service. Sur un service Linux installé avec `install.sh`, relancez simplement le dernier `install.sh` : il fait les deux étapes ([Déploiement](deployment.md#installer-sur-un-serveur-linux-un-service-permanent)).

La base est mise à niveau sur place, en une transaction par démarrage sur SQLite comme sur PostgreSQL (4.5 ; auparavant, SQLite validait chaque étape à part) : une étape qui échoue, ou un plantage en cours de mise à niveau, laisse la base à la version qu’elle avait avant le démarrage, que le programme que vous exécutiez avant peut toujours ouvrir. Une étape peut s’exécuter deux fois : une colonne, table ou index qu’elle ajoute et qui est déjà là (une base ramenée à la main à une version plus ancienne) est laissé de côté au lieu de faire échouer le démarrage.

**Une base plus récente que le programme** (4.6.0, SQLite) : cela dépend de son plancher de compatibilité, le plus ancien DENIS qui peut encore l’utiliser ([Mises à jour](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)).

* Le plancher permet ce programme : la base est ouverte et utilisée telle quelle. Rien n’est migré et le numéro de format n’est pas écrit ; un avertissement dans le journal le dit, et `GET /api/health` montre `ha.schema` (`version` au-dessus de `build`).
* Le plancher est au-dessus de ce programme, ou la base n’a pas de plancher lisible : elle est refusée avant que quoi que ce soit dans le fichier soit changé (pas même son mode de journal), avec un message qui garde les mots que cherchent les outils et nomme la version nécessaire : `database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with its secrets.key`. Un programme antérieur à la 4.6.0 refuse tout numéro de format plus récent. Sur PostgreSQL, un numéro de schéma plus récent est refusé en 4.6.0 quoi que dise le plancher.

**La copie avant une mise à niveau** (4.6.0, SQLite). Le programme qui met à niveau une base écrit d’abord une copie vérifiée de celle-ci, exactement telle qu’elle était, dans `<data dir>/backups/` (locataires : `backups/tenants/<id>/` ; une base ouverte par une commande sans dossier de données : un dossier `backups` à côté), nommée `denis-before-<version>-<time>.db`, réservée au propriétaire. Les cinq plus récentes par dossier sont gardées ; `pre-migration.json` dans le même dossier enregistre quelle copie appartient à quelle mise à niveau. Il tient un verrou (`.pre-migration.lock`) pendant la mise à niveau : un second programme DENIS qui veut mettre à niveau la même base attend jusqu’à deux minutes puis s’arrête avec « another DENIS program is upgrading this database ». Si un autre programme écrit dans la base entre la copie et la mise à niveau, la copie est refaite ; après trois tours, le démarrage s’arrête avec « another DENIS program is writing to this database » et rien n’est changé (arrêtez d’abord l’autre programme). S’il n’y a pas deux fois la taille de la base de libre dans ce dossier, ou si la copie échoue à sa vérification, **la base n’est pas mise à niveau et le démarrage échoue** ; le programme que vous exécutiez avant l’ouvre toujours. `DENIS_MIGRATE_WITHOUT_COPY=1` (environnement uniquement) met à niveau sans la copie, à vos risques : revenir à la version précédente ne peut alors pas restaurer cette base, et Santé et le journal le disent. Aucune copie n’est faite d’une base neuve, en mémoire ou à jour, d’un import ou d’une copie de sauvegarde qu’on ouvre, ni sur PostgreSQL (faites vous-même un `pg_dump` avant une mise à jour hors du programme de mise à jour intégré).

**Revenir depuis la 4.4.** Le schéma V57 (4.4, les compteurs du mode d’essai, que la 4.4.1 a retiré : aucune règle ne peut plus être mise à l’essai, la colonne reste) ajoute une colonne, `rule_outcomes_daily.trial` (`INTEGER`/`BIGINT NOT NULL DEFAULT 0`, sur SQLite et PostgreSQL), et rien d’autre ; les enregistrements d’essai eux-mêmes vivent dans les règles enregistrées (réglage `rules`, champ `rule_modes`), qui ne demandent aucune migration. Revenir à la 4.3 signifie donc restaurer la sauvegarde prise avant la mise à jour (la mise à jour le fait d’elle-même quand elle échoue) ; une base déjà à V57 est refusée par la 4.3 (« newer than this build ») au lieu d’être ouverte. Si vous devez exécuter la 4.3 sur une base V57 sans sauvegarde, la colonne est inoffensive pour la 4.3 et peut rester ; pour ramener le schéma à la main, arrêtez DENIS et réglez-le à 56 : SQLite `PRAGMA user_version = 56;`, PostgreSQL `UPDATE schema_version SET version = 56;`. Installer à nouveau la 4.4 ou plus récent ensuite met à niveau cette base comme d’habitude (à partir de la 4.5, SQLite laisse de côté la colonne déjà présente ; la 4.4 elle-même s’arrêtait avec « duplicate column name: trial », allez donc directement à la 4.5 ou supprimez d’abord la colonne). Rien d’autre ne change, et les enregistrements d’essai dans les règles sont ignorés par la 4.3 (elle rejetterait un fichier de règles qui les porte, c’est pourquoi un export de règles ne le fait jamais). Les règles qui étaient à l’essai lèvent alors simplement leurs alertes comme d’habitude : rien ne reste caché.

**Sauvegardez avant de passer à la 4.4 ; deux changements de plus ne peuvent pas être lus par la 4.3.** Outre V57 et V59 (ci-dessous), la 4.4 ajoute V58 sur PostgreSQL (la barrière d’écriture ; `denis db undo-v58`) et change le format des secrets stockés au premier démarrage (`enc1:` en `enc2:`, à sens unique ; `denis secrets downgrade-envelope` reconvertit). L’ordre des étapes pour une paire PostgreSQL, les commandes de sauvegarde et comment arrêter les deux nœuds sont dans [Haute disponibilité](high-availability.md#mettre-à-niveau-une-paire-vers-la-44) ; les secrets sont dans [Sécurité](security.md#mise-à-niveau-du-format-des-secrets-44). Le chemin du retour le plus simple reste le même : restaurer la copie prise avant la mise à jour, avec son `secrets.key`.

**Chemins du retour à partir de V65.** Depuis l’étape suivant V65, une étape de schéma qui garde le plancher de compatibilité n’a pas besoin de procédure à la main : la version précédente (4.6.0 ou plus récente) ouvre la base telle quelle, revenir en arrière consiste donc à **démarrer la version précédente**. Les étapes V66 à V76 gardent le plancher (`src/store/compat.rs`) et chacune a toujours une section « Revenir en arrière depuis la Vnn » ci-dessous, pour retirer à la main ce qu’elle a ajouté ; une étape qui relève le plancher en a toujours une, et les notes de publication disent laquelle. V77 (4.7.0) garde aussi le plancher, mais une base qui contient un secret client d’authentification unique scellé, ou une liste de menaces mise à l’essai, a son plancher relevé dans la même transaction : une version plus ancienne refuse cette base, et le plancher reste relevé après la fin de l’essai. Le chemin du retour est la restauration ou `denis secrets undo-v77` (« Revenir en arrière depuis la V77 » ci-dessous). Avant V65 (les étapes ci-dessous), chaque étape a sa propre procédure.

### Revenir en arrière depuis la V59

Le schéma V59 (4.4, livraison durable des alertes) ajoute deux tables et rien d’autre : `deliveries` (une ligne par message vers un canal : son état, les réessais et le texte envoyé, jamais une URL, une clé ou un jeton) et `delivery_events` (quelles alertes porte une ligne). Il ne change aucune table existante, il peut donc être retiré seul. Une version qui ne connaît pas V59 refuse la base (« newer than this build ») ; restaurer la sauvegarde prise avant la mise à jour est le chemin du retour simple. Pour revenir à la main, arrêtez d’abord DENIS sur chaque nœud (sur une base déjà à V60, retirez V60 d’abord, « Revenir en arrière depuis la V60 » ci-dessous), puis :

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE delivery_events;
DROP TABLE deliveries;
UPDATE schema_version SET version = 58 WHERE version = 59;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
PRAGMA foreign_keys = ON;
DROP TABLE delivery_events;
DROP TABLE deliveries;
PRAGMA user_version = 58;
```

Ce qui est perdu : les messages encore en attente d’envoi (en file ou réessayés) et l’historique de ce qui a été livré, échoué ou abandonné. Les alertes, incidents, appareils et réglages ne sont pas touchés, ni les curseurs des canaux, une version sans la file d’envoi reprend donc à partir d’eux et envoie ce qui est plus récent que le curseur. Un message qui attendait un destinataire en panne n’est pas envoyé après le retour, sauf si son alerte est encore plus récente que le curseur. Le démarrage suivant d’une version 4.4 avec V59 recrée les deux tables, vides. Sur PostgreSQL, `denis db undo-v58` refuse une base à la version 59 : faites d’abord les étapes ci-dessus. Les commandes ont été exécutées contre un vrai fichier SQLite et un vrai PostgreSQL 16 dans les tests (`store/sqlite/tests_v59.rs`, `store/pg/tests/deliveries_tests.rs`).

### Revenir en arrière depuis la V60

Le schéma V60 (4.4, la vraie séparation d’une adresse matérielle) ajoute une colonne, `assets.l2_domain` (chaque ligne existante reçoit la valeur vide), et remplace la clé unique d’une ligne d’appareil, `(site, hardware address)`, par `(site, network, hardware address)`. Rien d’autre ne change. Une version qui ne connaît pas V60 refuse la base (« newer than this build ») ; restaurer la sauvegarde prise avant la mise à jour est le chemin du retour simple. Pour revenir à la main, arrêtez d’abord DENIS sur chaque nœud. Si un administrateur a séparé une adresse matérielle, il y a des lignes supplémentaires (`l2_domain` n’est pas vide) et l’ancienne clé les refuserait : annulez d’abord chaque séparation dans la console (fenêtre de l’appareil, **Plus**, *Annuler la séparation*), ou vérifiez qu’il n’en reste aucune :

```sql
SELECT COUNT(*) FROM assets WHERE l2_domain <> '';   -- must be 0
```

Sur une base à V61 ou plus récente, retirez d’abord les étapes plus récentes, la plus récente en premier ; en particulier « Revenir en arrière depuis la V72 » retire l’index `assets_agent_mac_dom`, qui nomme `l2_domain` (SQLite refuse de supprimer la colonne tant qu’il existe).

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP INDEX assets_agent_dom_mac;
ALTER TABLE assets DROP COLUMN l2_domain;
CREATE UNIQUE INDEX assets_agent_mac ON assets ((COALESCE(agent_id, '')), mac);
UPDATE schema_version SET version = 59 WHERE version = 60;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
DROP INDEX assets_agent_dom_mac;
ALTER TABLE assets DROP COLUMN l2_domain;
CREATE UNIQUE INDEX assets_agent_mac ON assets (COALESCE(agent_id, ''), mac);
PRAGMA user_version = 59;
```

Ce qui est perdu : rien d’autre que le réseau des lignes (toutes sont de nouveau les lignes d’origine). Le réglage `identity.mac_split` reste dans la table des réglages et est ignoré par une version sans V60. Le démarrage suivant d’une version 4.4 avec V60 ajoute de nouveau la colonne, vide. Sur PostgreSQL, `denis db undo-v58` refuse une base à la version 60 : faites d’abord les étapes ci-dessus, puis défaites V59 comme décrit là-bas. Les étapes ont été exécutées contre un vrai fichier SQLite dans les tests (`store/sqlite/tests_v60.rs`) ; la migration PostgreSQL est couverte par les cas de conformité du stockage partagé.

### Revenir en arrière depuis la V61

Le schéma V61 (4.5, listes de menaces de l’administrateur) ajoute deux tables et rien d’autre : `threat_lists` (une ligne par liste : sa source, son action, ses réglages de rafraîchissement et d’âge, le nom de son identifiant scellé et le statut de sa dernière récupération, jamais l’identifiant) et `threat_list_entries` (les entrées de chaque liste). Il ne change aucune table existante, il peut donc être retiré seul. Une version qui ne connaît pas V61 refuse la base (« newer than this build ») ; restaurer la sauvegarde prise avant la mise à jour est le chemin du retour simple. Pour revenir à la main, arrêtez d’abord DENIS sur chaque nœud, puis :

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE threat_list_entries;
DROP TABLE threat_lists;
UPDATE schema_version SET version = 60 WHERE version = 61;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
PRAGMA foreign_keys = ON;
DROP TABLE threat_list_entries;
DROP TABLE threat_lists;
PRAGMA user_version = 60;
```

Ce qui est perdu : chaque liste de l’administrateur et ses entrées. Les identifiants scellés restent dans la table des réglages (`threat_list.credential.<id>`) et sont ignorés par une version plus ancienne ; supprimez-les avec `DELETE FROM settings WHERE key LIKE 'threat_list.credential.%'` si vous ne voulez pas qu’ils soient gardés. La ligne de réglages `threat_lists` (les interrupteurs globaux) est ignorée aussi. Le démarrage suivant d’une version 4.5 recrée les tables, vides. Sur PostgreSQL, `denis db undo-v58` refuse une base à la version 61 (à la version 62, retirez d’abord V62, ci-dessous) : faites d’abord les étapes ci-dessus. Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v61.rs`.

### Revenir en arrière depuis la V62

Le schéma V62 (4.5, la console des listes de menaces) ajoute une colonne, `threat_lists.csv_column` (la colonne d’une liste CSV qui contient l’indicateur ; vide signifie la première colonne). Rien d’autre ne change. Une version qui ne connaît pas V62 refuse la base (« newer than this build ») ; restaurer la sauvegarde prise avant la mise à jour est le chemin du retour simple. Pour revenir à la main, arrêtez d’abord DENIS sur chaque nœud, puis :

```sql
-- PostgreSQL (one transaction)
BEGIN;
ALTER TABLE threat_lists DROP COLUMN csv_column;
UPDATE schema_version SET version = 61 WHERE version = 62;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, version 3.35 or later)
ALTER TABLE threat_lists DROP COLUMN csv_column;
PRAGMA user_version = 61;
```

Ce qui est perdu : le choix de colonne de chaque liste CSV (ces listes lisent de nouveau leur première colonne). Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V61 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v62.rs`.

### Revenir en arrière depuis la V63

Le schéma V63 (4.5.4, le registre des rapports d’agents reçus) ajoute une table, `agent_batches`, avec trois index, et rien d’autre : aucune table existante ne change. Une version qui ne connaît pas V63 refuse la base (« newer than this build ») ; restaurer la sauvegarde prise avant la mise à jour est le chemin du retour simple. Pour revenir à la main, arrêtez d’abord DENIS sur chaque nœud, puis :

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE agent_batches;
UPDATE schema_version SET version = 62 WHERE version = 63;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
DROP TABLE agent_batches;
PRAGMA user_version = 62;
```

Ce qui est perdu : le registre (quels rapports ont été interrompus, refusés ou jamais arrivés sur les 7 derniers jours). Aucun appareil, alerte ni réglage n’est touché ; la version plus ancienne acquitte alors un rapport renvoyé par son seul numéro, comme avant. Le démarrage suivant d’une version 4.5.4 recrée la table, vide (sur une base à V73, la colonne `step_list` de la table part avec). Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V62 ». Sur PostgreSQL, `denis db undo-v58` refuse une base à la version 63 : faites d’abord les étapes ci-dessus. Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v63.rs`.

### Revenir en arrière depuis la V64

Le schéma V64 (4.5.4) ajoute deux tables, `agent_outbox` et `agent_outbox_dropped` : la file sur disque dans laquelle un agent distant garde ses rapports jusqu’à ce que le maître les ait acquittés (voir [Un site continue de collecter pendant l’absence du maître](deployment.md#un-site-continue-de-collecter-pendant-labsence-du-maître)). Elles sont créées dans chaque base et restent vides sur un maître. Rien d’autre ne change. Une version qui ne connaît pas V64 refuse la base (« newer than this build »). Pour revenir à la main, arrêtez d’abord DENIS, puis :

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE agent_outbox_dropped;
DROP TABLE agent_outbox;
UPDATE schema_version SET version = 63 WHERE version = 64;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, or the agent's own database)
DROP TABLE agent_outbox_dropped;
DROP TABLE agent_outbox;
PRAGMA user_version = 63;
```

Ce qui est perdu : sur un agent, les rapports qui attendaient encore le maître, et le compte de ceux que la file avait déjà abandonnés ; envoyez-les d’abord si vous le pouvez (démarrez l’agent avec le maître joignable et attendez que le journal cesse de dire que des rapports attendent). Sur un maître, rien n’est perdu : les tables y sont vides. Le démarrage suivant d’une version 4.5.4 recrée les tables, vides. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V63 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v64.rs`.

### Revenir en arrière depuis la V65

Le schéma V65 (4.6.0) est une étape de repère : elle ne change aucune table. Son seul effet est une ligne de réglages, `schema.min_reader` (`{"schema": 65, "version": "4.6.0"}`, le plancher de compatibilité), écrite dans la même transaction sur SQLite et PostgreSQL (sur PostgreSQL dans le schéma principal et dans celui de chaque locataire). V65 relève le plancher : une version qui ne connaît pas V65 refuse la base (« newer than this build »). Pour revenir à la main, arrêtez d’abord DENIS, puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';  -- the settings table is behind the write fence
DELETE FROM settings WHERE key = 'schema.min_reader';
UPDATE schema_version SET version = 64 WHERE version = 65;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DELETE FROM settings WHERE key = 'schema.min_reader';
PRAGMA user_version = 64;
```

Rien n’est perdu. Le démarrage suivant d’une version 4.6.0 réécrit la ligne. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V64 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v65.rs`.

### Revenir en arrière depuis la V66

Le schéma V66 (4.6.0) ajoute quatre tables pour la santé des commutateurs que lit DENIS : `port_samples` (l’historique de trafic et d’erreurs de chaque port), `port_last` (la dernière lecture de chaque port), `switch_polls` (une ligne par tentative de lecture d’un commutateur) et `infra_conditions` (les pannes ouvertes, comme un lien surveillé tombé), et un index sur les notifications (`notifications_open`). Rien d’autre ne change, et V66 garde le plancher de compatibilité : une version 4.6.0 qui ne connaît pas V66 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse ; voir [Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)), elle n’écrit ni n’élague simplement les quatre tables. Pour les retirer quand même à la main, arrêtez d’abord DENIS (sur une base à V67 ou plus récente, retirez celles-là d’abord, la plus récente en premier, jusqu’à « Revenir en arrière depuis la V67 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX notifications_open;
DROP TABLE infra_conditions;
DROP TABLE switch_polls;
DROP TABLE port_last;
DROP TABLE port_samples;
UPDATE schema_version SET version = 65 WHERE version = 66;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX notifications_open;
DROP TABLE infra_conditions;
DROP TABLE switch_polls;
DROP TABLE port_last;
DROP TABLE port_samples;
PRAGMA user_version = 65;
```

Ce qui est perdu : l’historique des ports et l’enregistrement des lectures des commutateurs ; une panne ouverte de lien ou de commutateur est oubliée, et son avis reste marqué comme ouvert dans le centre de notifications (plus rien ne le ferme). Le démarrage suivant d’une version avec V66 recrée les tables, vides. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V65 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v66.rs`.

### Revenir en arrière depuis la V67

Le schéma V67 (4.6.0) ajoute une table pour la comptabilité RADIUS : `radius_sessions`, une ligne par connexion réseau
qu’ont rapportée les commutateurs, contrôleurs ou serveurs RADIUS listés (qui s’est connecté, depuis quelle adresse
matérielle, sur quel équipement d’accès et port, depuis quand et comment cela s’est terminé), avec ses index. Rien
d’autre ne change, et V67 garde le plancher de compatibilité : une version 4.6.0 qui ne connaît pas V67 utilise une
telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse ; voir [Revenir en arrière sans
restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)), elle n’écrit, n’élague ni ne montre
simplement la table. Pour la retirer quand même à la main, arrêtez d’abord DENIS (sur une base à V68 ou plus récente,
retirez celles-là d’abord : « Revenir en arrière depuis la V92 », « Revenir en arrière depuis la V91 », « Revenir en
arrière depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en arrière depuis la V88 », « Revenir en
arrière depuis la V87 », « Revenir en arrière depuis la V86 », « Revenir en arrière depuis la V85 », « Revenir en
arrière depuis la V84 », « Revenir en arrière depuis la V83 », « Revenir en arrière depuis la V82 », « Revenir en
arrière depuis la V81 », « Revenir en arrière depuis la V80 », « Revenir en arrière depuis la V79 », « Revenir en
arrière depuis la V78 », « Revenir en arrière depuis la V77 », « Revenir en arrière depuis la V76 », « Revenir en
arrière depuis la V75 », « Revenir en arrière depuis la V74 », « Revenir en arrière depuis la V73 », « Revenir en
arrière depuis la V72 », « Revenir en arrière depuis la V71 », « Revenir en arrière depuis la V70 », « Revenir en
arrière depuis la V69 », « Revenir en arrière depuis la V68 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE radius_sessions;
UPDATE schema_version SET version = 66 WHERE version = 67;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE radius_sessions;
PRAGMA user_version = 66;
```

Supprimer la table supprime ses index avec elle. Ce qui est perdu : l’enregistrement des connexions réseau (les ouvertes et l’historique des terminées). Rien sur le réseau ne change, et un Disconnect envoyé reste dans la liste des actions. Le démarrage suivant d’une version avec V67 recrée la table, vide ; les équipements d’accès la remplissent de nouveau avec leurs prochains enregistrements de comptabilité. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V66 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v67.rs`.

### Revenir en arrière depuis la V68

Le schéma V68 (4.6.0) étend la santé des commutateurs que lit DENIS : six colonnes sur `switch_polls` (processeur,
mémoire, alimentation Power over Ethernet et quelle source a répondu), deux sur `port_last` (la fréquence des
changements de lien et le dernier changement), et quatre tables : `port_link_changes` (une ligne par lecture dans
laquelle le lien d’un port a changé), `poe_ports` (l’état le plus récent de chaque port PoE), `port_hourly` et
`switch_hourly` (les chiffres horaires qui gardent un long historique petit). Rien d’autre ne change, et V68 garde le
plancher de compatibilité : une version 4.6.0 qui ne connaît pas V68 utilise une telle base telle quelle (SQLite ; sur
PostgreSQL, une version plus ancienne la refuse ; voir [Revenir en arrière sans
restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)) ; elle laisse les nouvelles colonnes
vides et n’écrit ni n’élague les quatre tables. Pour retirer quand même les tables à la main, arrêtez d’abord DENIS
(sur une base à V69 ou plus récente, retirez celles-là d’abord : « Revenir en arrière depuis la V92 », « Revenir en
arrière depuis la V91 », « Revenir en arrière depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en
arrière depuis la V88 », « Revenir en arrière depuis la V87 », « Revenir en arrière depuis la V86 », « Revenir en
arrière depuis la V85 », « Revenir en arrière depuis la V84 », « Revenir en arrière depuis la V83 », « Revenir en
arrière depuis la V82 », « Revenir en arrière depuis la V81 », « Revenir en arrière depuis la V80 », « Revenir en
arrière depuis la V79 », « Revenir en arrière depuis la V78 », « Revenir en arrière depuis la V77 », « Revenir en
arrière depuis la V76 », « Revenir en arrière depuis la V75 », « Revenir en arrière depuis la V74 », « Revenir en
arrière depuis la V73 », « Revenir en arrière depuis la V72 », « Revenir en arrière depuis la V71 », « Revenir en
arrière depuis la V70 », « Revenir en arrière depuis la V69 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE switch_hourly;
DROP TABLE port_hourly;
DROP TABLE poe_ports;
DROP TABLE port_link_changes;
UPDATE schema_version SET version = 67 WHERE version = 68;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE switch_hourly;
DROP TABLE port_hourly;
DROP TABLE poe_ports;
DROP TABLE port_link_changes;
PRAGMA user_version = 67;
```

Les huit colonnes ajoutées restent : SQLite ne peut pas supprimer une colonne dans toutes les versions que DENIS prend en charge, et une version sans V68 ne les nomme jamais. Supprimer `port_hourly` supprime son index. Ce qui est perdu : l’historique horaire des ports et des commutateurs, l’enregistrement des changements de lien et les états des ports PoE. Rien sur le réseau ne change. Le démarrage suivant d’une version avec V68 recrée les tables, vides, et trouve les colonnes telles qu’elles étaient. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V67 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v68.rs`.

### Revenir en arrière depuis la V69

Le schéma V69 (4.6.0) ajoute trois tables pour les contrôles de disponibilité des services : `check_runs` (une ligne
par exécution d’un contrôle : quand, le résultat, un code de raison et des nombres comme le temps de réponse, jamais
un texte envoyé par la cible), `check_state` (l’état de chaque contrôle et quand il est dû) et `check_hourly` (les
chiffres horaires). Les contrôles eux-mêmes sont un réglage (`checks.list`), pas une table, et restent. Rien d’autre
ne change, et V69 garde le plancher de compatibilité (SQLite ; sur PostgreSQL, une version plus ancienne refuse une
base plus récente). Pour retirer quand même les tables à la main, arrêtez d’abord DENIS (sur une base à V70 ou plus
récente, retirez celles-là d’abord : « Revenir en arrière depuis la V92 », « Revenir en arrière depuis la V91 »,
« Revenir en arrière depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en arrière depuis la V88 »,
« Revenir en arrière depuis la V87 », « Revenir en arrière depuis la V86 », « Revenir en arrière depuis la V85 »,
« Revenir en arrière depuis la V84 », « Revenir en arrière depuis la V83 », « Revenir en arrière depuis la V82 »,
« Revenir en arrière depuis la V81 », « Revenir en arrière depuis la V80 », « Revenir en arrière depuis la V79 »,
« Revenir en arrière depuis la V78 », « Revenir en arrière depuis la V77 », « Revenir en arrière depuis la V76 »,
« Revenir en arrière depuis la V75 », « Revenir en arrière depuis la V74 », « Revenir en arrière depuis la V73 »,
« Revenir en arrière depuis la V72 », « Revenir en arrière depuis la V71 », « Revenir en arrière depuis la V70 »),
puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE check_hourly;
DROP TABLE check_state;
DROP TABLE check_runs;
UPDATE schema_version SET version = 68 WHERE version = 69;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE check_hourly;
DROP TABLE check_state;
DROP TABLE check_runs;
PRAGMA user_version = 68;
```

Ce qui est perdu : les résultats et l’historique des contrôles ; un avis ouvert d’un contrôle reste marqué comme ouvert dans le centre de notifications (plus rien ne le ferme). La liste des contrôles reste. Le démarrage suivant d’une version avec V69 recrée les tables, vides, et les contrôles reprennent à leur prochaine échéance. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V68 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v69.rs`.

### Revenir en arrière depuis la V70

Le schéma V70 (4.6.0) ajoute deux tables pour le suivi des changements de configuration : `config_state` (pour chaque
appareil surveillé, le résultat de la dernière collecte et les horodatages propres de l’appareil auxquels il est
comparé) et `config_events` (une ligne par changement, enregistrement, ou redémarrage avec des changements non
enregistrés), avec deux index. Aucune configuration, commande ni nom d’utilisateur n’est stocké. Rien d’autre ne
change, et V70 garde le plancher de compatibilité (SQLite ; sur PostgreSQL, une version plus ancienne refuse une base
plus récente). Pour retirer quand même les tables à la main, arrêtez d’abord DENIS (sur une base à V71 ou plus
récente, retirez celles-là d’abord : « Revenir en arrière depuis la V92 », « Revenir en arrière depuis la V91 »,
« Revenir en arrière depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en arrière depuis la V88 »,
« Revenir en arrière depuis la V87 », « Revenir en arrière depuis la V86 », « Revenir en arrière depuis la V85 »,
« Revenir en arrière depuis la V84 », « Revenir en arrière depuis la V83 », « Revenir en arrière depuis la V82 »,
« Revenir en arrière depuis la V81 », « Revenir en arrière depuis la V80 », « Revenir en arrière depuis la V79 »,
« Revenir en arrière depuis la V78 », « Revenir en arrière depuis la V77 », « Revenir en arrière depuis la V76 »,
« Revenir en arrière depuis la V75 », « Revenir en arrière depuis la V74 », « Revenir en arrière depuis la V73 »,
« Revenir en arrière depuis la V72 », « Revenir en arrière depuis la V71 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE config_events;
DROP TABLE config_state;
UPDATE schema_version SET version = 69 WHERE version = 70;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE config_events;
DROP TABLE config_state;
PRAGMA user_version = 69;
```

Supprimer les tables supprime leurs index avec elles. Ce qui est perdu : l’enregistrement des changements de configuration et l’état auquel chaque appareil était comparé ; la première collecte après la mise à niveau est alors de nouveau une première (elle ne fait aucun événement). Rien sur le réseau ne change. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V69 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v70.rs`.

### Revenir en arrière depuis la V71

Le schéma V71 (4.6.0) ajoute trois index et rien d’autre : `radius_sessions_heard` (la tâche d’heure des sessions, qui juge sur l’horloge propre de DENIS), `radius_sessions_last` (l’ordre de la liste des Connexions) et `config_events_detected` (le retrait des anciens événements de configuration). Aucune table, colonne ni ligne ne change, et V71 garde le plancher de compatibilité : une version qui ne connaît pas V71 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse). Pour retirer quand même les index à la main, arrêtez d’abord DENIS, puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX radius_sessions_heard;
DROP INDEX radius_sessions_last;
DROP INDEX config_events_detected;
UPDATE schema_version SET version = 70 WHERE version = 71;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX radius_sessions_heard;
DROP INDEX radius_sessions_last;
DROP INDEX config_events_detected;
PRAGMA user_version = 70;
```

Rien n’est perdu : seules ces lectures deviennent plus lentes sur une grande table. Le démarrage suivant d’une version
avec V71 recrée les index. Sur une base à V72 ou plus récente, retirez celles-là d’abord (« Revenir en arrière depuis
la V92 », « Revenir en arrière depuis la V91 », « Revenir en arrière depuis la V90 », « Revenir en arrière depuis la
V89 », « Revenir en arrière depuis la V88 », « Revenir en arrière depuis la V87 », « Revenir en arrière depuis la
V86 », « Revenir en arrière depuis la V85 », « Revenir en arrière depuis la V84 », « Revenir en arrière depuis la
V83 », « Revenir en arrière depuis la V82 », « Revenir en arrière depuis la V81 », « Revenir en arrière depuis la
V80 », « Revenir en arrière depuis la V79 », « Revenir en arrière depuis la V78 », « Revenir en arrière depuis la
V77 », « Revenir en arrière depuis la V76 », « Revenir en arrière depuis la V75 », « Revenir en arrière depuis la
V74 », « Revenir en arrière depuis la V73 », « Revenir en arrière depuis la V72 »). Pour revenir plus loin, continuez
avec « Revenir en arrière depuis la V70 ». Les étapes SQLite sont exécutées contre un vrai fichier dans
`store/sqlite/tests_v71.rs`.

### Revenir en arrière depuis la V72

Le schéma V72 (4.6.1) ajoute six index et rien d’autre : `assets_agent_mac_dom` (trouver un appareil par son adresse matérielle, une fois par adresse à chaque lecture de commutateur), `state_log_ts` (le retrait de l’ancien historique d’état), `sessions_expires` (le retrait des connexions expirées), `asset_sightings_collector` (les appareils qu’un collecteur a vus récemment), `deliveries_state_updated` (le retrait des anciens envois et le compte de ceux abandonnés) et `nac_action_steps_open` (les extensions de réponse encore en attente de l’appareil). Aucune table, colonne ni ligne ne change, et V72 garde le plancher de compatibilité : une version qui ne connaît pas V72 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse). Pour retirer quand même les index à la main, arrêtez d’abord DENIS, puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX assets_agent_mac_dom;
DROP INDEX state_log_ts;
DROP INDEX sessions_expires;
DROP INDEX asset_sightings_collector;
DROP INDEX deliveries_state_updated;
DROP INDEX nac_action_steps_open;
UPDATE schema_version SET version = 71 WHERE version = 72;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX assets_agent_mac_dom;
DROP INDEX state_log_ts;
DROP INDEX sessions_expires;
DROP INDEX asset_sightings_collector;
DROP INDEX deliveries_state_updated;
DROP INDEX nac_action_steps_open;
PRAGMA user_version = 71;
```

Rien n’est perdu : seules ces lectures deviennent plus lentes sur une grande table. Le démarrage suivant d’une version
avec V72 recrée les index. Sur une base à V73 ou plus récente, retirez celles-là d’abord (« Revenir en arrière depuis
la V92 », « Revenir en arrière depuis la V91 », « Revenir en arrière depuis la V90 », « Revenir en arrière depuis la
V89 », « Revenir en arrière depuis la V88 », « Revenir en arrière depuis la V87 », « Revenir en arrière depuis la
V86 », « Revenir en arrière depuis la V85 », « Revenir en arrière depuis la V84 », « Revenir en arrière depuis la
V83 », « Revenir en arrière depuis la V82 », « Revenir en arrière depuis la V81 », « Revenir en arrière depuis la
V80 », « Revenir en arrière depuis la V79 », « Revenir en arrière depuis la V78 », « Revenir en arrière depuis la
V77 », « Revenir en arrière depuis la V76 », « Revenir en arrière depuis la V75 », « Revenir en arrière depuis la
V74 », « Revenir en arrière depuis la V73 »). Pour revenir plus loin, continuez avec « Revenir en arrière depuis la
V71 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v72.rs`.

### Revenir en arrière depuis la V73

Le schéma V73 (4.7.0) ajoute une colonne et rien d’autre : `agent_batches.step_list`, les étapes d’une ligne du registre des rapports d’agents reçus (quelles parties se sont terminées, lesquelles manquent) sous forme de courte liste à côté de la raison de la ligne, qui garde son ancienne forme. Aucune table, index ni ligne ne change, et V73 garde le plancher de compatibilité : une version qui ne connaît pas V73 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse). Ses nouvelles lignes laissent la colonne vide, et une ligne qu’elle modifie est de nouveau lue d’après sa raison (la liste porte une copie de l’état et de la raison pour lesquels elle a été écrite, et n’est pas utilisée quand ils diffèrent). Pour retirer quand même la colonne à la main, arrêtez d’abord DENIS, puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE agent_batches DROP COLUMN step_list;
UPDATE schema_version SET version = 72 WHERE version = 73;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE agent_batches DROP COLUMN step_list;
PRAGMA user_version = 72;
```

Rien n’est perdu que les gens voient : la page Sites, Santé et les avis lisent les mêmes parties d’après la raison. Le
démarrage suivant d’une version avec V73 ajoute de nouveau la colonne, vide ; les lignes écrites avant sont lues
d’après leur raison. Sur une base à V74 ou plus récente, retirez celles-là d’abord (« Revenir en arrière depuis la
V92 », « Revenir en arrière depuis la V91 », « Revenir en arrière depuis la V90 », « Revenir en arrière depuis la
V89 », « Revenir en arrière depuis la V88 », « Revenir en arrière depuis la V87 », « Revenir en arrière depuis la
V86 », « Revenir en arrière depuis la V85 », « Revenir en arrière depuis la V84 », « Revenir en arrière depuis la
V83 », « Revenir en arrière depuis la V82 », « Revenir en arrière depuis la V81 », « Revenir en arrière depuis la
V80 », « Revenir en arrière depuis la V79 », « Revenir en arrière depuis la V78 », « Revenir en arrière depuis la
V77 », « Revenir en arrière depuis la V76 », « Revenir en arrière depuis la V75 », « Revenir en arrière depuis la
V74 »). Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V72 ». Les étapes SQLite sont exécutées
contre un vrai fichier dans `store/sqlite/tests_v73.rs`.

### Revenir en arrière depuis la V74

Le schéma V74 (4.7.0) ajoute une table et son index et rien d’autre : `msp_frame_receipts`, une ligne par demande de changement que la liaison MSP a exécutée au cours de la dernière heure (liaison, identifiant de demande, un numéro à usage unique de la demande, son heure), de sorte que la même demande n’est pas exécutée deux fois après un redémarrage ou un changement de nœud actif (`msp_frame_receipts_ts` sert au retrait des anciennes lignes). Aucune autre table ne change, et V74 garde le plancher de compatibilité : une version qui ne connaît pas V74 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse) et n’écrit ni ne vérifie de reçus. Pour retirer quand même la table à la main, arrêtez d’abord DENIS, puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE msp_frame_receipts;
UPDATE schema_version SET version = 73 WHERE version = 74;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE msp_frame_receipts;
PRAGMA user_version = 73;
```

Supprimer la table supprime son index avec elle. Ce qui est perdu : les reçus de la dernière heure ; une version avec
V74 qui démarre sur le résultat recrée la table, vide, et ne connaît pas les demandes de cette heure (leurs trames
sont de toute façon refusées dès qu’elles ont plus de deux minutes). Sur une base à V75 ou plus récente, retirez
celles-là d’abord (« Revenir en arrière depuis la V92 », « Revenir en arrière depuis la V91 », « Revenir en arrière
depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en arrière depuis la V88 », « Revenir en arrière
depuis la V87 », « Revenir en arrière depuis la V86 », « Revenir en arrière depuis la V85 », « Revenir en arrière
depuis la V84 », « Revenir en arrière depuis la V83 », « Revenir en arrière depuis la V82 », « Revenir en arrière
depuis la V81 », « Revenir en arrière depuis la V80 », « Revenir en arrière depuis la V79 », « Revenir en arrière
depuis la V78 », « Revenir en arrière depuis la V77 », « Revenir en arrière depuis la V76 », « Revenir en arrière
depuis la V75 »). Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V73 ». Les étapes SQLite sont
exécutées contre un vrai fichier dans `store/sqlite/tests_v74.rs`.

### Revenir en arrière depuis la V75

Le schéma V75 (4.7.0) ajoute la révision stockée du registre des appareils et rien d’autre : une valeur qui change chaque fois qu’une ligne de `assets` ou `asset_meta` (un appareil ou ses détails) est ajoutée, modifiée ou retirée, par quoi que ce soit qui l’écrive, déplacée par des déclencheurs de la base elle-même. Sur SQLite, c’est une ligne de réglages, `devices.revision` (seize octets aléatoires) ; sur PostgreSQL, c’est une séquence, `devices_revision_seq`, qu’une écriture avance sans verrouiller de ligne, de sorte que ceux qui écrivent le registre ne s’attendent jamais les uns les autres à cause d’elle. Le relais MSP (`denis run --report-to`) la lit à chaque cycle et, tant qu’elle a la valeur qu’il a vue à son dernier cycle, omet la lecture de tout le registre : rien de ce qu’il enverrait n’a changé. Aucune table ni colonne ne change, et V75 garde le plancher de compatibilité : une version qui ne connaît pas V75 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse) ; ses écritures dans le registre déclenchent les déclencheurs, qui ne changent que cette révision. Pour la retirer quand même à la main, arrêtez d’abord DENIS, puis (les déclencheurs en premier) :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TRIGGER IF EXISTS denis_devices_revision ON assets;
DROP TRIGGER IF EXISTS denis_devices_revision ON asset_meta;
DROP FUNCTION IF EXISTS denis_devices_revision();
DROP SEQUENCE IF EXISTS devices_revision_seq;
UPDATE schema_version SET version = 74 WHERE version = 75;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TRIGGER IF EXISTS devices_revision_assets_insert;
DROP TRIGGER IF EXISTS devices_revision_assets_update;
DROP TRIGGER IF EXISTS devices_revision_assets_delete;
DROP TRIGGER IF EXISTS devices_revision_meta_insert;
DROP TRIGGER IF EXISTS devices_revision_meta_update;
DROP TRIGGER IF EXISTS devices_revision_meta_delete;
DELETE FROM settings WHERE key = 'devices.revision';
PRAGMA user_version = 74;
```

Rien n’est perdu : sans la ligne (SQLite) ou la séquence (PostgreSQL), un relais lit tout le registre à chaque cycle, comme avant la 4.7.0, et envoie les mêmes appareils. Sur SQLite, ne supprimez pas la ligne tant que les déclencheurs restent : c’est inoffensif (les déclencheurs ne changent alors rien), et le relais lit le registre à chaque cycle jusqu’au démarrage suivant d’une version avec V75, qui réécrit la ligne quand les déclencheurs sont là (depuis la 4.7.0 ; elle n’écrit rien sans eux).

**Ce que coûte V75 sur SQLite.** Chaque ligne écrite de `assets` ou `asset_meta` (un appareil vu, ses détails
modifiés) réécrit aussi l’unique ligne de réglages, dans la même transaction, qu’un relais fonctionne ou non : une
mise à jour indexée de plus d’une petite ligne par ligne d’appareil écrite (meilleure estimation : quelques
microsecondes chacune ; non mesuré sur SQLite). Comme le `last_seen` d’un appareil est écrit chaque fois qu’il est vu,
un réseau avec des appareils actifs déplace la révision entre la plupart des cycles du relais, la lecture sautée aide
donc surtout un registre calme. Restreindre les déclencheurs aux colonnes que le relais envoie demande une nouvelle
étape de schéma et est prévu, pas fait. Sur PostgreSQL, supprimez les déclencheurs et la fonction avant la séquence :
une écriture du registre échoue tant qu’un déclencheur nomme une séquence disparue. Pour revenir plus loin, continuez
avec « Revenir en arrière depuis la V74 ». Les étapes SQLite sont exécutées contre un vrai fichier dans
`store/sqlite/tests_v75.rs`. Sur une base à V76 ou plus récente, retirez celles-là d’abord (« Revenir en arrière
depuis la V92 », « Revenir en arrière depuis la V91 », « Revenir en arrière depuis la V90 », « Revenir en arrière
depuis la V89 », « Revenir en arrière depuis la V88 », « Revenir en arrière depuis la V87 », « Revenir en arrière
depuis la V86 », « Revenir en arrière depuis la V85 », « Revenir en arrière depuis la V84 », « Revenir en arrière
depuis la V83 », « Revenir en arrière depuis la V82 », « Revenir en arrière depuis la V81 », « Revenir en arrière
depuis la V80 », « Revenir en arrière depuis la V79 », « Revenir en arrière depuis la V78 », « Revenir en arrière
depuis la V77 », « Revenir en arrière depuis la V76 »).

### Revenir en arrière depuis la V76

Le schéma V76 (4.7.0) ajoute l’essai d’une liste de menaces qui bloque d’elle-même : la colonne `threat_lists.trial` (l’état de l’essai), la colonne `nac_rule_trial.list_id` (à quelle liste appartient un enregistrement « aurait bloqué » ; un tel enregistrement a `policy_id` 0) et l’index `nac_rule_trial_list`. Quand il s’exécute, il rend active toute liste qui bloque d’elle-même, activée ou non, de sorte qu’elle continue de fonctionner comme avant sans essai (`{"started_at":0,"live_at":0,"live_by":"upgrade"}` ; seules les listes sans essai sont écrites). L’étape elle-même garde le plancher de compatibilité : une version qui ne connaît pas V76 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse) et laisse agir toute liste qui bloque d’elle-même, comme avant. **Une liste à l’essai est différente :** une version plus ancienne ne connaît pas d’essai et bloquerait d’elle-même chaque correspondance. Ainsi, depuis la 4.7.0, l’enregistrement qui met la première liste dans un essai pas encore actif (choisir « bloquer d’elle-même », ou changer ce que bloque une telle liste) **relève le plancher** à `{"schema": 76, "version": "4.7.0"}` dans la même transaction, et 4.6.x refuse la base avant d’y changer quoi que ce soit (`database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer ...`) ; le retour en arrière du programme de mise à jour intégré restaure alors la copie prise avant la mise à jour. Une liste rendue active (par une personne, ou par la mise à niveau) ne le relève pas, et une base sans liste à l’essai garde son plancher. Le plancher reste relevé quand l’essai se termine ; les chemins du retour sont la restauration, ou `denis secrets undo-v77` (« Revenir en arrière depuis la V77 »), qui remet toute liste qui bloque d’elle-même sur `prepare_block` (ses blocages attendent une personne) sauf si son essai enregistré est lisible et nomme un moment de mise en service (une liste à l’essai, une sans texte d’essai et une dont le texte ne peut pas être lu reviennent toutes) et abaisse le plancher en une transaction. Pour retirer quand même les colonnes à la main, arrêtez d’abord DENIS (et, sur une base à V77, retirez V77 d’abord), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';
UPDATE threat_lists SET action = 'prepare_block'
  WHERE action = 'auto_block'
    AND NOT (trial IS NOT NULL AND trial ~ '"live_at"[[:space:]]*:[[:space:]]*[0-9]');  -- keeps only a list with a live time on record
UPDATE settings SET value = convert_to('{"schema":65,"version":"4.6.0"}', 'UTF8')
  WHERE key = 'schema.min_reader' AND convert_from(value, 'UTF8') = '{"schema":76,"version":"4.7.0"}';
DROP INDEX nac_rule_trial_list;
ALTER TABLE nac_rule_trial DROP COLUMN list_id;
ALTER TABLE threat_lists DROP COLUMN trial;
UPDATE schema_version SET version = 75 WHERE version = 76;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
UPDATE threat_lists SET action = 'prepare_block'
  WHERE action = 'auto_block'
    AND COALESCE(CASE WHEN trial IS NOT NULL AND json_valid(trial) THEN json_type(trial, '$.live_at') END, '') <> 'integer';  -- keeps only a list with a live time on record
UPDATE settings SET value = CAST('{"schema":65,"version":"4.6.0"}' AS BLOB)
  WHERE key = 'schema.min_reader' AND CAST(value AS TEXT) = '{"schema":76,"version":"4.7.0"}';
DROP INDEX IF EXISTS nac_rule_trial_list;
ALTER TABLE nac_rule_trial DROP COLUMN list_id;
ALTER TABLE threat_lists DROP COLUMN trial;
PRAGMA user_version = 75;
```

Ce qui est perdu : l’état de l’essai de chaque liste ; une liste qui était à l’essai prépare des blocages pour une personne. Les enregistrements « aurait bloqué » des listes restent comme des lignes avec `policy_id` 0 qu’aucune règle ne lit, et partent avec le retrait des 90 jours. Une version avec V76 qui démarre sur le résultat exécute V76 de nouveau : toute liste qui bloque d’elle-même est rendue active à nouveau, aussi celle qui était à l’essai (ses enregistrements d’essai restent, non lus). Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V75 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_list_trial.rs`.

### Revenir en arrière depuis la V77

Le schéma V77 (4.7.0) ne change aucune table sur SQLite (une étape de repère). Sur PostgreSQL, il ajoute un index, `imported_vulns_external_id_c`, de sorte que la page des constats de scanners importés est lue depuis l’index dans l’ordre des octets quelle que soit la collation de la base ; aucune version plus ancienne ne l’utilise et il ne change aucune ligne. À partir de lui, le secret client des réglages d’authentification unique (la ligne de réglages `sso`, champ `client_secret`) est stocké scellé comme tout autre identifiant ([Sécurité](security.md#le-secret-client-dauthentification-unique-au-repos-470)). L’étape elle-même garde le plancher de compatibilité. Le secret est scellé au premier démarrage après la mise à niveau (sur une paire : par le nœud principal), ou quand il est enregistré dans la console, et **cette transaction relève le plancher** à `{"schema": 77, "version": "4.7.0"}`, parce qu’une version plus ancienne prendrait le texte scellé pour le secret lui-même. Si le scellement échoue, rien ne change : le secret reste en texte clair et fonctionne, et le démarrage suivant le scelle.

**Sans authentification unique** (ou sans secret client), et sur les bases propres des agents et des locataires, rien n’est scellé et le plancher reste où il était : sur SQLite, 4.6.x utilise une telle base comme avant, sauf si une liste de menaces est à l’essai (« Revenir en arrière depuis la V76 »). Sur PostgreSQL, 4.6.x refuse de toute façon tout numéro de schéma plus récent (4.6.2, la version avant 4.7.0, est à 72). Aucune annulation du secret n’est nécessaire.

**Avec l’authentification unique**, 4.6.x refuse la base une fois le secret scellé, avant d’y changer quoi que ce soit (4.6.2) : `database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with its secrets.key`. **Ce que vous perdez en restant ensuite sur 4.6.x :** rien de vos données, mais la version plus ancienne ne peut pas démarrer du tout sur cette base. Prenez l’un des deux chemins du retour :

1. **Restaurez la copie** faite avant la mise à niveau (SQLite : `backups/denis-before-<version>-<time>.db`, que le programme de mise à jour intégré restaure de lui-même quand il revient en arrière ; PostgreSQL : le `pg_dump` pris avant la mise à jour), avec son `secrets.key`. Les changements faits depuis la mise à niveau sont perdus.
2. **Annulez sur place.** Arrêtez DENIS (sur une paire : les deux nœuds), faites une sauvegarde, puis exécutez une fois par base :

   ```
   denis secrets undo-v77 --dry-run --db /var/lib/denis/denis.db     # shows what it would do, writes nothing
   denis secrets undo-v77 --db /var/lib/denis/denis.db               # or --database-url (password in DENIS_DATABASE_PASSWORD)
   ```

   En une transaction, elle réécrit le secret client en texte clair (elle a besoin pour cela de `secrets.key` dans le
dossier de données ; sans secret scellé elle n’a pas besoin de clé), remet toute liste de menaces qui bloque
d’elle-même sur `prepare_block` sauf si son essai enregistré est lisible et nomme un moment de mise en service (une
liste à l’essai, une sans texte d’essai et une dont le texte ne peut pas être lu reviennent ; ses blocages attendent
une personne ; « Revenir en arrière depuis la V76 »), remet la ligne du plancher à `{"schema": 65, "version":
"4.6.0"}`, le schéma à la version 76 et ajoute l’entrée d’audit `secrets.undo_v77` (avec les identifiants de ces
listes). Une base qui n’est pas à 77 est laissée tranquille. À partir de la 4.8.0, une base est à 78 ou plus récente :
retirez celles-là d’abord (« Revenir en arrière depuis la V92 », « Revenir en arrière depuis la V91 », « Revenir en
arrière depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en arrière depuis la V88 », « Revenir en
arrière depuis la V87 », « Revenir en arrière depuis la V86 », « Revenir en arrière depuis la V85 », « Revenir en
arrière depuis la V84 », « Revenir en arrière depuis la V83 », « Revenir en arrière depuis la V82 », « Revenir en
arrière depuis la V81 », « Revenir en arrière depuis la V80 », « Revenir en arrière depuis la V79 », « Revenir en
arrière depuis la V78 »), puis exécutez la commande. La dernière ligne d’une annulation réussie dépend de la base :
sur SQLite, elle dit de démarrer la version précédente ; sur PostgreSQL, elle dit que la version précédente ne démarre
pas encore (4.6.2 accepte au plus le schéma 72) et nomme les deux chemins, la restauration du `pg_dump` pris avant la
mise à jour, ou les étapes « Revenir en arrière depuis la V76 » à « Revenir en arrière depuis la V73 » sur le schéma
principal et sur chaque schéma de locataire. Sur SQLite, elle refuse tant qu’un `denis run` ou `denis agent` utilise
le fichier (`already_running`), et à partir de la 4.11.0 sur un système de fichiers sans verrous de fichiers ([Un
DENIS par base](#données-de-démonstration-et-repartir-de-zéro-effacer-toutes-les-données)), et tient le verrou
d’exécution du fichier jusqu’à la fin. Rien d’autre n’est perdu. Sur PostgreSQL, l’index des constats de V77 reste
(inoffensif ; le SQL ci-dessous le supprime). Les bases des locataires et des agents ne contiennent pas de secret
d’authentification unique ; exécutez la commande sur elles (`--db`) ou le SQL ci-dessous quand elles contiennent une
liste à l’essai, ou pour remettre leur numéro de schéma. Ne **redémarrez pas** 4.7.0 ou plus récent dessus à moins de
vouloir que le scellement soit refait.

```sql
-- PostgreSQL, a tenant schema (one transaction, with its search_path); the main schema: use the command above
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';  -- the settings table is behind the write fence
UPDATE threat_lists SET action = 'prepare_block', trial = NULL
  WHERE action = 'auto_block'
    AND NOT (trial IS NOT NULL AND trial ~ '"live_at"[[:space:]]*:[[:space:]]*[0-9]');  -- keeps only a list with a live time on record
UPDATE settings SET value = convert_to('{"schema":65,"version":"4.6.0"}', 'UTF8') WHERE key = 'schema.min_reader';
DROP INDEX IF EXISTS imported_vulns_external_id_c;  -- optional: left in place it is harmless, and V77 makes it again
UPDATE schema_version SET version = 76 WHERE version = 77;
COMMIT;
```

```sql
-- SQLite, a database without a single sign-on secret (a tenant's or an agent's)
UPDATE threat_lists SET action = 'prepare_block', trial = NULL
  WHERE action = 'auto_block'
    AND COALESCE(CASE WHEN trial IS NOT NULL AND json_valid(trial) THEN json_type(trial, '$.live_at') END, '') <> 'integer';  -- keeps only a list with a live time on record
UPDATE settings SET value = CAST('{"schema":65,"version":"4.6.0"}' AS BLOB) WHERE key = 'schema.min_reader';
PRAGMA user_version = 76;
```

Il n’y a pas de 4.6.3 : 4.7.0 suit directement 4.6.2. Ensuite, 4.6.0 à 4.6.2 ouvrent la base **sur SQLite** comme une base plus récente que leur plancher permet. **Sur PostgreSQL**, 4.6.x refuse tout numéro de schéma supérieur au sien (4.6.2 : 72), la commande seule n’atteint donc pas une version qui démarre : le chemin du retour pratique est le `pg_dump` pris avant la mise à jour ; sans lui, continuez à la main avec « Revenir en arrière depuis la V76 », « Revenir en arrière depuis la V75 », « Revenir en arrière depuis la V74 » et « Revenir en arrière depuis la V73 » sur le schéma principal et chaque schéma de locataire. Sur SQLite, pour revenir plus loin, continuez avec « Revenir en arrière depuis la V76 ». La commande est testée contre un vrai fichier dans `store/sqlite/tests_v77.rs` et contre PostgreSQL dans `store/pg/tests/floor_tests.rs`.

### Revenir en arrière depuis la V78

Le schéma V78 (4.8.0) ajoute deux tables pour les appareils prévus (appareils commandés mais pas encore sur le réseau,
[Gestion des actifs](asset-management.md#appareils-prévus)) : `planned_devices` (une ligne par appareil prévu : ce qui
a été saisi, son état, l’appareil auquel il est lié et ce que la liaison y a copié) et `planned_suggestions` (les
candidats que la tâche de correspondance a trouvés et sur lesquels une personne décide, et les paires qu’une personne
a rejetées ou dissociées), avec leurs index. Rien d’autre ne change, et V78 garde le plancher de compatibilité : une
version 4.7.x qui ne connaît pas V78 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus
ancienne la refuse, [Revenir en arrière sans
restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)), elle ne connaît simplement pas les
appareils prévus. Pour retirer quand même les tables à la main, arrêtez d’abord DENIS (sur une base à V79 ou plus
récente, retirez celles-là d’abord : « Revenir en arrière depuis la V92 », « Revenir en arrière depuis la V91 »,
« Revenir en arrière depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en arrière depuis la V88 »,
« Revenir en arrière depuis la V87 », « Revenir en arrière depuis la V86 », « Revenir en arrière depuis la V85 »,
« Revenir en arrière depuis la V84 », « Revenir en arrière depuis la V83 », « Revenir en arrière depuis la V82 »,
« Revenir en arrière depuis la V81 », « Revenir en arrière depuis la V80 », « Revenir en arrière depuis la V79 »),
puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE planned_suggestions;
DROP TABLE planned_devices;
UPDATE schema_version SET version = 77 WHERE version = 78;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE planned_suggestions;
DROP TABLE planned_devices;
PRAGMA user_version = 77;
```

V78 ajoute aussi un index unique, `planned_devices_linked` (un enregistrement apparié par appareil). Les listes de `origin`, `state` et du `rule` de la suggestion sont des contraintes CHECK des deux tables : une nouvelle valeur ultérieure demande de reconstruire la table sur SQLite, ce n’est donc pas un changement additif ; la table d’états dans le code est ce qui décide d’un changement.

Ce qui est perdu : chaque appareil prévu, chaque suggestion et chaque paire rejetée. Ce qu’une liaison a écrit dans un appareil (son nom, son propriétaire et ainsi de suite, là où l’appareil n’en avait pas) reste sur l’appareil : ce sont désormais les données propres de l’appareil, et elles peuvent être corrigées comme toute autre entrée. Aucun appareil, adresse, alerte ni historique n’est touché. Le démarrage suivant d’une version avec V78 recrée les tables, vides. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V77 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v78.rs`.

### Revenir en arrière depuis la V79

Le schéma V79 (4.8.0) ajoute une table, `host_jobs` : l’enregistrement par DENIS de ce qu’il a demandé à l’assistant d’hôte ([Entretien de l’ordinateur](host-care.md)), une ligne par tâche d’hôte avec son numéro, son état, qui l’a demandée et ce qui est revenu, et un index. Rien d’autre ne change, et V79 garde le plancher de compatibilité : une version qui ne connaît pas V79 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse, [Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)), elle ne connaît simplement pas les tâches d’hôte. L’état d’une ligne n’a pas de contrainte CHECK, un état qu’ajoute une version ultérieure ne demande donc aucune reconstruction de la table. Pour retirer quand même la table à la main, arrêtez d’abord DENIS (sur une base à V80 ou plus récente, retirez celles-là d’abord), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE host_jobs;
UPDATE schema_version SET version = 78 WHERE version = 79;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE host_jobs;
PRAGMA user_version = 78;
```

Ce qui est perdu : l’enregistrement des tâches d’hôte (l’assistant d’hôte garde son propre enregistrement de ses 200 tâches les plus récentes, qui n’est pas touché). Aucun appareil, alerte ni réglage n’est touché. Le démarrage suivant d’une version avec V79 recrée la table, vide. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V78 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v79.rs`.

### Revenir en arrière depuis la V80

Le schéma V80 (4.8.0) ajoute une table, `syslog_messages` : les lignes que l’entrée syslog a reçues des expéditeurs
listés par un administrateur, avec quatre index. Rien d’autre ne change, et V80 garde le plancher de compatibilité :
une version qui ne connaît pas V80 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus
ancienne la refuse, [Revenir en arrière sans
restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)), elle ne montre simplement pas les
lignes syslog. Le type, le transport et le format d’une ligne n’ont pas de contrainte CHECK, une valeur qu’ajoute une
version ultérieure ne demande donc aucune reconstruction de la table. Pour retirer quand même la table à la main,
arrêtez d’abord DENIS (sur une base à V81 ou plus récente, retirez celles-là d’abord : « Revenir en arrière depuis la
V92 », « Revenir en arrière depuis la V91 », « Revenir en arrière depuis la V90 », « Revenir en arrière depuis la
V89 », « Revenir en arrière depuis la V88 », « Revenir en arrière depuis la V87 », « Revenir en arrière depuis la
V86 », « Revenir en arrière depuis la V85 », « Revenir en arrière depuis la V84 », « Revenir en arrière depuis la
V83 », « Revenir en arrière depuis la V82 », « Revenir en arrière depuis la V81 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE syslog_messages;
UPDATE schema_version SET version = 79 WHERE version = 80;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE syslog_messages;
PRAGMA user_version = 79;
```

Ce qui est perdu : les lignes syslog stockées. Les alertes qu’ont levées les deux règles syslog restent (une alerte garde sa propre preuve) ; aucun appareil ni réglage n’est touché, et la ligne de réglages du récepteur reste. Le démarrage suivant d’une version avec V80 recrée la table, vide. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V79 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v80.rs`.

### Revenir en arrière depuis la V81

Le schéma V81 (4.8.0) ajoute une colonne et un index à `syslog_messages` : `text_no_names`, le texte de chaque ligne stockée avec le nom d’utilisateur qu’un reconnaisseur a lu remplacé par `[hidden]` (vide quand la ligne ne contenait aucun tel nom), et `syslog_messages_no_names_todo`, un index sur les lignes qui ne l’ont pas encore. Une personne ou un jeton qui n’a pas le droit de voir les noms d’utilisateur cherche dans cette colonne au lieu du texte (voir [Entrée syslog](syslog-input.md)). Rien d’autre ne change, et V81 garde le plancher de compatibilité : une version qui ne connaît pas V81 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse). Ses nouvelles lignes laissent la colonne vide ; la passe de conservation horaire d’une version avec V81 la remplit. Pour retirer quand même la colonne à la main, arrêtez d’abord DENIS, puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX IF EXISTS syslog_messages_no_names_todo;
ALTER TABLE syslog_messages DROP COLUMN text_no_names;
UPDATE schema_version SET version = 80 WHERE version = 81;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX IF EXISTS syslog_messages_no_names_todo;
ALTER TABLE syslog_messages DROP COLUMN text_no_names;
PRAGMA user_version = 80;
```

L’index part en premier parce qu’il nomme la colonne. Ce qui est perdu : seulement le texte stocké sans les noms ; les lignes restent. Le démarrage suivant d’une version avec V81 ajoute de nouveau la colonne et l’index, et la passe de conservation remplit de nouveau la colonne par lots ; tant qu’une ligne n’est pas remplie, une recherche par quelqu’un qui n’a pas le droit de voir les noms ne la trouve que quand DENIS n’en a lu aucun champ typé. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V80 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v81.rs`.

### Revenir en arrière depuis la V85

Le schéma V85 (4.10.0) ajoute deux tables et rien d’autre : `alert_evidence`, une ligne par alerte qui nomme un autre
côté, avec [l’enregistrement de ses connexions](alerting.md#les-connexions-derrière-une-alerte), et
`alert_evidence_state`, une ligne qui dit jusqu’où la tâche qui les écrit est arrivée. Aucune table plus ancienne ne
change, et V85 garde le plancher de compatibilité : une version qui ne connaît pas V85 utilise une telle base telle
quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse, [Revenir en arrière sans
restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)). Elle n’écrit pas d’enregistrements, et
une alerte qu’elle supprime emporte son enregistrement. Pour retirer quand même les tables à la main, arrêtez d’abord
DENIS (sur une base à V86 ou plus récente, retirez celles-là d’abord : « Revenir en arrière depuis la V92 », « Revenir
en arrière depuis la V91 », « Revenir en arrière depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en
arrière depuis la V88 », « Revenir en arrière depuis la V87 », « Revenir en arrière depuis la V86 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE alert_evidence_state;
DROP TABLE alert_evidence;
UPDATE schema_version SET version = 84 WHERE version = 85;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE alert_evidence_state;
DROP TABLE alert_evidence;
PRAGMA user_version = 84;
```

Ce qui est perdu : les enregistrements stockés des connexions derrière les alertes. Les alertes, les lignes de connexion et les noms recherchés restent. Le démarrage suivant d’une version avec V85 recrée les tables, vides ; elle n’écrit des enregistrements que pour les nouvelles alertes. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V84 ». Les étapes SQLite sont exécutées contre un vrai fichier rempli dans `store/sqlite/tests_v85.rs`.

### Revenir en arrière depuis la V86

Le schéma V86 (4.10.0) ajoute quatre colonnes et rien d’autre. Sur `connection_lines` : `packets_out` (les paquets
qu’a envoyés l’appareil) et `tcp_seen` (quels segments TCP ont été vus dans chaque sens). Sur `dns_names` : `ttl` (la
plus petite durée de vie dans la réponse la plus récente, en secondes) et `chain` (les noms CNAME qui ont mené à
l’adresse). Une colonne vide signifie « non enregistré », comme dans chaque ligne d’avant. V86 garde le plancher de
compatibilité : une version qui ne connaît pas V86 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une
version plus ancienne la refuse, [Revenir en arrière sans
restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)) et laisse les colonnes vides. Pour les
retirer quand même à la main, arrêtez d’abord DENIS (sur une base à V87 ou plus récente, retirez celles-là d’abord :
« Revenir en arrière depuis la V92 », « Revenir en arrière depuis la V91 », « Revenir en arrière depuis la V90 »,
« Revenir en arrière depuis la V89 », « Revenir en arrière depuis la V88 », « Revenir en arrière depuis la V87 »),
puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE dns_names DROP COLUMN chain;
ALTER TABLE dns_names DROP COLUMN ttl;
ALTER TABLE connection_lines DROP COLUMN tcp_seen;
ALTER TABLE connection_lines DROP COLUMN packets_out;
UPDATE schema_version SET version = 85 WHERE version = 86;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE dns_names DROP COLUMN chain;
ALTER TABLE dns_names DROP COLUMN ttl;
ALTER TABLE connection_lines DROP COLUMN tcp_seen;
ALTER TABLE connection_lines DROP COLUMN packets_out;
PRAGMA user_version = 85;
```

Ce qui est perdu : seulement ces quatre chiffres ; les lignes de connexion, les noms et les enregistrements gardés avec les alertes restent. Le démarrage suivant d’une version avec V86 ajoute de nouveau les colonnes, vides. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V85 ». Les étapes SQLite sont exécutées contre un vrai fichier rempli dans `store/sqlite/tests_v86.rs`.

### Revenir en arrière depuis la V87

Le schéma V87 (4.10.1) ajoute une table et rien d’autre : `sign_in_addresses`, les adresses depuis lesquelles chaque compte s’est connecté au cours
des 30 derniers jours (au plus 8 par compte), qu’utilisent les [limites de connexion](security.md#limites-de-connexion-et-verrouillage). V87 garde
le plancher de compatibilité : une version qui ne connaît pas V87 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus
ancienne la refuse, [Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)). Elle ne garde les
adresses connues qu’en mémoire, et un compte qu’elle supprime emporte ses lignes. Pour retirer quand même la table à la main, arrêtez d’abord DENIS
(sur une base à V88 ou plus récente, retirez celles-là d’abord : « Revenir en arrière depuis la V92 », « Revenir en
arrière depuis la V91 », « Revenir en arrière depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en
arrière depuis la V88 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE sign_in_addresses;
UPDATE schema_version SET version = 86 WHERE version = 87;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE sign_in_addresses;
PRAGMA user_version = 86;
```

Ce qui est perdu : seulement ces adresses ; les comptes et tout le reste demeurent. Le démarrage suivant d’une version avec V87 recrée la table,
vide, et la remplit au fil des connexions. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V86 ». Les étapes SQLite sont
exécutées contre un vrai fichier rempli dans `store/sqlite/tests_v87.rs`.

### Revenir en arrière depuis la V88

Le schéma V88 (4.10.1) ajoute une colonne et rien d’autre : `switch_polls.poe_limit_pct`, à quel point le [groupe PoE](switches.md) le plus proche
de son propre seuil d’utilisation en était à une lecture, en pourcentage de ce seuil. Une colonne vide signifie « non connu », comme dans chaque ligne
d’avant. V88 garde le plancher de compatibilité : une version qui ne connaît pas V88 utilise une telle base telle quelle (SQLite ; sur PostgreSQL,
une version plus ancienne la refuse, [Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)) et
laisse la colonne vide. Pour la retirer quand même à la main, arrêtez d’abord DENIS (sur une base à V89 ou plus récente, retirez celles-là d’abord :
« Revenir en arrière depuis la V92 », « Revenir en arrière depuis la V91 », « Revenir en arrière depuis la V90 »,
« Revenir en arrière depuis la V89 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE switch_polls DROP COLUMN poe_limit_pct;
UPDATE schema_version SET version = 87 WHERE version = 88;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE switch_polls DROP COLUMN poe_limit_pct;
PRAGMA user_version = 87;
```

Ce qui est perdu : seulement ce chiffre des dernières lectures. Le démarrage suivant d’une version avec V88 ajoute de nouveau la colonne, vide, et
`poe_budget` est jugé de nouveau après trois lectures. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V87 ». Les étapes SQLite
sont exécutées contre un vrai fichier rempli dans `store/sqlite/tests_v88.rs`.

### Revenir en arrière depuis la V89

Le schéma V89 (4.10.1) ajoute un index et rien d’autre : `syslog_messages_entry`, les [lignes syslog](syslog-input.md) enregistrées par entrée
d’expéditeur, pour que le plafond de lignes puisse prendre les plus anciennes lignes de l’entrée qui détient plus que sa part. V89 garde le plancher
de compatibilité : une version qui ne connaît pas V89 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la
refuse, [Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)). Pour le retirer quand même à la
main, arrêtez d’abord DENIS (sur une base à V90 ou plus récente, retirez celles-là d’abord : « Revenir en arrière
depuis la V92 », « Revenir en arrière depuis la V91 », « Revenir en arrière depuis la V90 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX syslog_messages_entry;
UPDATE schema_version SET version = 88 WHERE version = 89;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX syslog_messages_entry;
PRAGMA user_version = 88;
```

Ce qui est perdu : rien ; un index ne contient aucune donnée propre. Le démarrage suivant d’une version avec V89 le recrée. Pour revenir plus loin,
continuez avec « Revenir en arrière depuis la V88 ». Les étapes SQLite sont exécutées contre un vrai fichier rempli dans
`store/sqlite/tests_v89.rs`.

### Revenir en arrière depuis la V90

Le schéma V90 (4.10.1) ajoute trois colonnes et un index : `switch_hourly.cpu_n`, `mem_n` et `poe_n`, le nombre de lectures d’un
[commutateur](switches.md) que représentent les moyennes de processeur, de mémoire et de PoE de l’heure, et `agent_outbox_weight`, l’heure et la
taille de chaque rapport dans la file d’un agent distant. Une colonne vide signifie « non connu », comme dans chaque ligne d’avant : les graphiques
pondèrent alors une telle heure par ses lectures répondues, comme auparavant. V90 garde le plancher de compatibilité : une version qui ne connaît pas
V90 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse, [Revenir en
arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)). Pour la retirer quand même
à la main, arrêtez d’abord DENIS (sur une base à V91 ou plus récente, retirez celles-là d’abord : « Revenir en arrière
depuis la V92 », « Revenir en arrière depuis la V91 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX agent_outbox_weight;
ALTER TABLE switch_hourly DROP COLUMN poe_n;
ALTER TABLE switch_hourly DROP COLUMN mem_n;
ALTER TABLE switch_hourly DROP COLUMN cpu_n;
UPDATE schema_version SET version = 89 WHERE version = 90;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX agent_outbox_weight;
ALTER TABLE switch_hourly DROP COLUMN poe_n;
ALTER TABLE switch_hourly DROP COLUMN mem_n;
ALTER TABLE switch_hourly DROP COLUMN cpu_n;
PRAGMA user_version = 89;
```

Ce qui est perdu : seulement ces comptages ; les moyennes restent. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V89 ». Les
étapes SQLite sont exécutées contre un vrai fichier rempli dans `store/sqlite/tests_v90.rs`.

### Revenir en arrière depuis la V91

Le schéma V91 (4.11.0) ajoute une table, `equipment_config_files` : les [fichiers de configuration](config-files.md)
conservés pour un équipement, compressés et chiffrés. Leur clé est la ligne de réglages `config_files.key`, qui
n’existe que tant qu’il y a un fichier. V91 garde le plancher de compatibilité : une version qui ne connaît pas V91
utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse, [Revenir en arrière
sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)). Elle n’affiche pas les fichiers,
et elle **refuse** `denis secrets rotate`, un changement de la clé de données et `denis secrets downgrade-envelope`
tant que la ligne `config_files.key` est là, car elle ne sait pas ce qu’est cette ligne scellée ; le refus ne change
rien. Supprimez d’abord les fichiers dans la console de la 4.11.0 (la ligne disparaît avec le dernier), ou retirez les
deux à la main : arrêtez d’abord DENIS (sur une base à V92, retirez-la d’abord : « Revenir en arrière depuis la
V92 »), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';
DROP TABLE equipment_config_files;
DELETE FROM settings WHERE key = 'config_files.key';
UPDATE schema_version SET version = 90 WHERE version = 91;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE equipment_config_files;
DELETE FROM settings WHERE key = 'config_files.key';
PRAGMA user_version = 90;
```

Ce qui est perdu : tous les fichiers de configuration conservés. Téléchargez d’abord ceux dont vous avez encore
besoin. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V90 ». Les étapes SQLite sont exécutées
contre un vrai fichier rempli dans `store/sqlite/tests_v91.rs`.

### Revenir en arrière depuis la V92

Le schéma V92 (4.11.0) ajoute une table, `finding_origins` : de quelle interface venait chaque constat d’un [appareil
lié](asset-management.md#un-appareil-plusieurs-interfaces), et l’élément de travail qu’il avait, pour que *Dissocier*
rende les deux. Rien d’autre ne change, et V92 garde le plancher de compatibilité : une version qui ne connaît pas V92
utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse, [Revenir en arrière
sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)). Elle lie et dissocie comme avant :
les constats et le travail restent avec l’appareil, et l’enregistrement d’un lien auquel elle a mis fin n’est pas
utilisé plus tard. Pour retirer quand même la table à la main, arrêtez d’abord DENIS, puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE finding_origins;
UPDATE schema_version SET version = 91 WHERE version = 92;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE finding_origins;
PRAGMA user_version = 91;
```

Ce qui est perdu : seulement ces enregistrements, avec les copies des éléments de travail réunis à ceux de l’appareil
lors d’une liaison : une interface dissociée plus tard laisse ses constats et le travail dessus à l’appareil. Les
constats et les éléments de travail eux-mêmes restent. Pour revenir plus loin, continuez avec « Revenir en arrière
depuis la V91 ». Les étapes SQLite sont exécutées contre un vrai fichier rempli dans `store/sqlite/tests_v92.rs`.

### Revenir en arrière depuis la V84

Le schéma V84 (4.9.0) ajoute la révision stockée des enregistrements de Trafic et rien d’autre : une valeur qui change
chaque fois qu’une relation, un nom recherché ou une ligne de connexion est supprimé (conservation, un appareil
supprimé, suppression de l’historique des connexions) et chaque fois qu’un enregistrement de connexion perdu est
compté, par quoi que ce soit qui l’écrive, déplacée par des déclencheurs de la base elle-même. Sur SQLite, c’est une
ligne de réglages, `traffic.revision` (seize octets aléatoires) ; sur PostgreSQL, c’est une séquence,
`traffic_revision_seq`, qu’une écriture avance sans verrouiller de ligne. L’Auto-actualisation de la page Trafic la
compare, de sorte qu’à un enregistrement supprimé il n’est jamais répondu « inchangé ». Aucune table ni colonne ne
change, et V84 garde le plancher de compatibilité : une version qui ne connaît pas V84 utilise une telle base telle
quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse, [Revenir en arrière sans
restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)) ; ses suppressions déclenchent les
déclencheurs, qui ne changent que cette révision. Pour la retirer quand même à la main, arrêtez d’abord DENIS (sur une
base à V85 ou plus récente, retirez celles-là d’abord : « Revenir en arrière depuis la V92 », « Revenir en arrière
depuis la V91 », « Revenir en arrière depuis la V90 », « Revenir en arrière depuis la V89 », « Revenir en arrière
depuis la V88 », « Revenir en arrière depuis la V87 », « Revenir en arrière depuis la V86 », « Revenir en arrière
depuis la V85 »), puis (les déclencheurs en premier) :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TRIGGER IF EXISTS denis_traffic_revision ON edges;
DROP TRIGGER IF EXISTS denis_traffic_revision ON dns_names;
DROP TRIGGER IF EXISTS denis_traffic_revision ON connection_lines;
DROP TRIGGER IF EXISTS denis_traffic_revision ON connection_line_loss;
DROP FUNCTION IF EXISTS denis_traffic_revision();
DROP SEQUENCE IF EXISTS traffic_revision_seq;
UPDATE schema_version SET version = 83 WHERE version = 84;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TRIGGER IF EXISTS traffic_revision_edges_delete;
DROP TRIGGER IF EXISTS traffic_revision_names_delete;
DROP TRIGGER IF EXISTS traffic_revision_lines_delete;
DROP TRIGGER IF EXISTS traffic_revision_losses_insert;
DROP TRIGGER IF EXISTS traffic_revision_losses_update;
DROP TRIGGER IF EXISTS traffic_revision_losses_delete;
DELETE FROM settings WHERE key = 'traffic.revision';
PRAGMA user_version = 83;
```

Rien n’est perdu : sans la ligne (SQLite) ou la séquence (PostgreSQL), chaque Auto-actualisation de la page Trafic lit les lignes, comme le fait un appui sur **Actualiser**. **Ce que coûte V84 sur SQLite :** chaque ligne de relation, de nom ou de connexion supprimée (une passe de conservation, un appareil supprimé) et chaque minute perdue comptée réécrit aussi l’unique ligne de réglages, dans la même transaction (meilleure estimation : quelques microsecondes par ligne ; non mesuré). Un nouvel enregistrement ne déclenche aucun déclencheur. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V83 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v84.rs`.

### Revenir en arrière depuis la V83

Le schéma V83 (4.9.0) ajoute deux tables et trois colonnes. `connection_lines` contient l’enregistrement de chaque connexion (une ligne par connexion ou série d’activité : appareil, autre côté, ports, début, durée, octets quand on peut les dire), avec deux index ; `connection_line_loss` compte, par minute et par raison, les enregistrements qui n’ont pas été écrits. `edges` reçoit trois colonnes nullables, `protocol`, `protocol_why` et `port_basis`. Rien qu’un programme plus ancien lit ne change, et V83 garde le plancher de compatibilité : une version qui ne connaît pas V83 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse, [Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)). Elle n’écrit, ne supprime ni n’élague les lignes de connexion, la place qu’elles occupent reste donc prise (et est dans chaque sauvegarde) jusqu’à ce qu’une version avec V83 refonctionne ou que les tables soient supprimées. Pour les retirer à la main, arrêtez d’abord DENIS (sur une base à V84 ou plus récente, retirez celles-là d’abord), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE connection_line_loss;
DROP TABLE connection_lines;
ALTER TABLE edges DROP COLUMN port_basis;
ALTER TABLE edges DROP COLUMN protocol_why;
ALTER TABLE edges DROP COLUMN protocol;
UPDATE schema_version SET version = 82 WHERE version = 83;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's own database; SQLite 3.35 or newer for DROP COLUMN, which DENIS bundles)
DROP TABLE connection_line_loss;
DROP TABLE connection_lines;
ALTER TABLE edges DROP COLUMN port_basis;
ALTER TABLE edges DROP COLUMN protocol_why;
ALTER TABLE edges DROP COLUMN protocol;
PRAGMA user_version = 82;
```

Supprimer une table supprime ses index avec elle. Le fichier ne rétrécit pas : les pages libérées sont réutilisées, ou rendues par `VACUUM`. Ce qui est perdu : les lignes de connexion, l’enregistrement de ce qui a été perdu et le protocole stocké sur les relations. Les relations elles-mêmes restent, et rien sur le réseau ne change. Le démarrage suivant d’une version avec V83 recrée les tables et les colonnes, vides. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V82 ». Les étapes SQLite sont exécutées contre un vrai fichier rempli dans `store/sqlite/tests_v83.rs`.

### Revenir en arrière depuis la V82

Le schéma V82 (4.8.0) ajoute une table, `ai_use_daily` : l’aperçu de l’utilisation de l’IA, une ligne par appareil, service d’IA et jour (connexions, octets sortants et entrants, première et dernière heure), avec deux index. Aucun nom de domaine, adresse ni nom d’utilisateur n’y figure. Rien d’autre ne change, et V82 garde le plancher de compatibilité : une version qui ne connaît pas V82 utilise une telle base telle quelle (SQLite ; sur PostgreSQL, une version plus ancienne la refuse, [Revenir en arrière sans restauration](updates.md#revenir-en-arrière-sans-restauration-depuis-la-460)), elle n’enregistre ni ne montre simplement l’utilisation de l’IA. Les deux clés de réglage (`ai_use.enabled`, `ai_use.retention_days`) sont ignorées par un programme plus ancien. Pour retirer quand même la table à la main, arrêtez d’abord DENIS (sur une base à V83 ou plus récente, retirez celles-là d’abord), puis :

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE ai_use_daily;
UPDATE schema_version SET version = 81 WHERE version = 82;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE ai_use_daily;
PRAGMA user_version = 81;
```

Ce qui est perdu : les lignes de l’aperçu de l’utilisation de l’IA. Les alertes des règles de service d’IA restent (une alerte garde sa propre preuve), et les décisions par service d’IA sont un réglage et restent ; aucun appareil n’est touché. Le démarrage suivant d’une version avec V82 recrée la table, vide. Pour revenir plus loin, continuez avec « Revenir en arrière depuis la V81 ». Les étapes SQLite sont exécutées contre un vrai fichier dans `store/sqlite/tests_v82.rs`.

### La file d’envoi n’a pas d’interrupteur

À partir de la 4.4, les messages des canaux (le flux d’alertes, les incidents groupés) sont écrits dans la file d’envoi dans la même étape de base qui avance le curseur du canal, et un expéditeur les envoie avec des réessais ; un destinataire en panne, un redémarrage ou un basculement ne font plus perdre de message, et un message est envoyé au moins une fois, jamais exactement une fois (après un plantage entre l’envoi et la note qu’il a été envoyé, le destinataire peut le recevoir deux fois, avec la même `Idempotency-Key` sur un webhook générique). Il n’y a pas de réglage pour désactiver la file d’envoi ni de second chemin d’envoi en ligne : un interrupteur qui n’arrêterait que l’expéditeur laisserait les messages s’accumuler sans être envoyés. Le chemin du retour est le retour en arrière ci-dessus (les curseurs ne sont pas touchés, une version plus ancienne reprend donc à partir d’eux). Les avis (actions d’application, sessions MSP, problèmes de connecteur et de capture) passent par la même file, une ligne par canal, de sorte qu’un canal en panne est réessayé à part et que les autres ne sont pas retenus. Les messages d’application et MSP sont envoyés dans leur propre voie par canal, avant le flux d’alertes : une alerte qui ne cesse d’échouer ne les retarde jamais, et ils ne sont jamais fondus dans un résumé. Les chiffres sont sur `/metrics` (`denis_delivery_queued`, `denis_delivery_oldest_seconds`, `denis_delivery_dead_total`, `denis_delivery_dropped_total`, `denis_delivery_attempts_total`) et sous forme d’avertissements de Santé.

Dans la console, *Réglages → Notifications* montre les mêmes chiffres par canal (messages en attente et âge du plus ancien, livrés et abandonnés en 24 heures, le dernier succès et la dernière erreur, depuis la base, ils survivent donc à un redémarrage). **Renvoyer celles non remises** sur un canal, et **Renvoyer** sur une ligne de la liste *Envois*, remettent en file un message abandonné (des alertes de 7 jours au plus) ; les deux sont audités. Le flux d’incidents SIEM et le webhook en ligne de commande sont des canaux de la même file. Un message est gardé 30 jours après sa livraison et 90 jours après son abandon ; les messages en attente ne sont jamais élagués par nombre.

### Revenir en arrière depuis le schéma de contrôle C2 (4.10.0)

La 4.10.0 ajoute une colonne aux opérateurs du MSP dans le stockage de contrôle : `must_change` (un technicien créé ou doté d’un nouveau mot de passe dans la console doit d’abord choisir le sien). C’est la version 8 du `control.db` SQLite et le schéma de contrôle `C2` de PostgreSQL (`denis_control`). L’étape est additive et s’exécute de nouveau sans dommage.

* **SQLite :** rien à faire. Un DENIS plus ancien ouvre un `control.db` de version 8, ne lit ni n’écrit la colonne et continue de fonctionner (testé : `schema_v8_adds_the_password_change_flag_runs_twice_and_an_older_build_still_works`). Un technicien qui devait encore changer le mot de passe peut alors se connecter avec le mot de passe à usage unique sans qu’on le lui demande. Un stockage de contrôle d’une sauvegarde 4.10.0 est refusé par une restauration plus ancienne (sa version est supérieure) ; restaurez-le avec la 4.10.0.
* **PostgreSQL :** un DENIS plus ancien refuse un schéma de contrôle plus récent que le sien (`C2`, plus récent que cette version). Arrêtez DENIS sur chaque nœud, puis retirez la colonne et remettez le marqueur :

  ```
  ALTER TABLE denis_control.operators DROP COLUMN IF EXISTS must_change;
  UPDATE denis_control.schema_version SET version = 1;
  ```

  Puis démarrez le DENIS plus ancien. (documenté ; l’étape PostgreSQL a été compilée, non exécutée contre un serveur dans ce changement.)

### Revenir en arrière depuis le schéma de contrôle C3 (4.10.1)

La 4.10.1 ajoute une table au stockage de contrôle : `operator_addresses`, les adresses depuis lesquelles un technicien MSP s’est connecté au cours
des 30 derniers jours (au plus 8 par technicien). C’est la version 9 du `control.db` SQLite et le schéma de contrôle `C3` de PostgreSQL
(`denis_control`). L’étape est additive et s’exécute de nouveau sans dommage.

* **SQLite :** rien à faire. Un DENIS plus ancien ouvre un `control.db` de version 9, ne lit ni n’écrit la table et continue de fonctionner. Un
  stockage de contrôle issu d’une sauvegarde 4.10.1 est refusé par une restauration plus ancienne (sa version est plus récente) ; restaurez-le avec
  la 4.10.1.
* **PostgreSQL :** un DENIS plus ancien refuse un schéma de contrôle plus récent que le sien (`C3`, plus récent que cette version). Arrêtez DENIS sur
  chaque nœud, puis retirez la table et remettez le marqueur :

  ```
  DROP TABLE IF EXISTS denis_control.operator_addresses;
  UPDATE denis_control.schema_version SET version = 2;
  ```

  Démarrez ensuite l’ancien DENIS (pour revenir avant la 4.10.0, continuez avec « Revenir en arrière depuis le schéma de contrôle C2 »).
  (documenté ; l’étape PostgreSQL a été compilée, pas exécutée contre un serveur dans cette modification.)

### Revenir en arrière depuis le schéma de contrôle C4 (4.10.1)

La 4.10.1 ajoute une seconde table au stockage de contrôle : `remote_used_hosts`, les noms de portail abandonnés par des clients qui s’étaient
connectés ; un tel nom n’est jamais donné à un autre client. C’est la version 10 du `control.db` SQLite et le schéma de contrôle `C4` de PostgreSQL
(`denis_control`). L’étape est additive et s’exécute de nouveau sans dommage.

* **SQLite :** rien à faire. Un DENIS plus ancien ouvre le fichier, ne lit pas la table et continue de fonctionner ; un nom libéré pendant que
  l’ancien DENIS fonctionne n’est pas conservé.
* **PostgreSQL :** arrêtez DENIS sur chaque nœud, puis retirez la table et remettez le marqueur (les noms conservés sont perdus) :

  ```
  DROP TABLE IF EXISTS denis_control.remote_used_hosts;
  UPDATE denis_control.schema_version SET version = 3;
  ```

  Démarrez ensuite l’ancien DENIS (pour revenir avant la 4.10.1, continuez avec « Revenir en arrière depuis le schéma de contrôle C3 »).
  (documenté ; l’étape PostgreSQL a été compilée, pas exécutée contre un serveur dans cette modification.)

### Codes de récupération après un retour en arrière (4.10.0)

La 4.10.0 stocke les codes de récupération de l’application d’authentification sous une nouvelle forme et convertit les existants environ une minute après son démarrage (après une mise à jour : une fois la nouvelle version confirmée). Il n’y a pas d’étape de schéma et le plancher de compatibilité reste, un DENIS plus ancien ouvre donc la base, mais il ne connaît pas la nouvelle forme : il **refuse** chaque code de récupération converti et chacun fait avec la 4.10.0. Rien n’est laissé passer qui ne devrait pas.

* **Non concernés :** le mot de passe avec un code de l’application, les clés d’accès, l’authentification unique.
* **Une mise à jour qui revient d’elle-même en arrière** avant d’être confirmée n’a rien converti ; seuls les codes faits avec la 4.10.0 dans ces minutes sont refusés ensuite.
* **Avant de revenir en arrière à la main :** assurez-vous qu’au moins un administrateur peut se connecter avec l’application ou une clé d’accès, pas seulement avec un code de récupération.
* **Après le retour :** chacun qui veut des codes de récupération en fait de nouveaux (*Mon compte* → *Nouveaux codes de récupération*, avec le mot de passe et un code de l’application). Quelqu’un sans l’application est réinitialisé par un administrateur (*Utilisateurs* → *Réinitialiser*) ou sur l’hôte avec `denis user reset-mfa <name>`. La mise à jour suivante vers 4.10.0 ou plus récente reconvertit ces codes ; les codes convertis qui n’ont pas été utilisés ni remplacés y fonctionnent de nouveau.
* **Restaurer la copie faite avant la mise à jour** rapporte les codes tels qu’ils étaient alors, aussi pour la version plus ancienne. Les codes utilisés depuis cette copie fonctionnent de nouveau.
* **Paire à haute disponibilité :** mettez les deux nœuds à jour. Si un nœud avec une version plus ancienne prend le relais, il refuse les codes de récupération jusqu’à ce qu’un nœud avec la 4.10.0 redevienne principal.

Aucune commande ne retransforme les codes : la forme antérieure ne peut pas être déduite de la nouvelle.

## Rafraîchir la liste de menaces

`--threat-list bad-ips.txt` est relu chaque fois que le fichier change, le rafraîchir est donc une tâche cron qui remplace le fichier (écrivez dans un nom temporaire et renommez, pour que DENIS ne lise jamais un fichier à moitié écrit). Si le nouveau fichier est cassé, DENIS garde l’ancienne liste et journalise un avertissement. Pour les listes de blocage publiques (abuse.ch Feodo Tracker, ThreatFox et URLhaus, Spamhaus DROP et ASN-DROP, la liste des sorties Tor), DENIS peut les récupérer et les rafraîchir lui-même, sur activation sous *Réglages* → **Données** → **Sources de listes de menaces**, voir [Règles de détection › `threat_list_match`](detection-rules.md#threat_list_match--contact-avec-une-adresse-connue-comme-malveillante-nécessite---flows-et-une-liste-de-menaces).

## Journaux

DENIS journalise sur la sortie d’erreur standard (systemd : `journalctl -u denis`). `RUST_LOG=debug` ajoute des détails. Les secrets (URL de webhooks, clés, mots de passe, jetons) ne sont jamais journalisés.

## Détails depuis la console

Explications qui étaient autrefois imprimées sur les écrans de la console. La console montre une version courte derrière le petit bouton (i) après le libellé qu’elle explique ; « En savoir plus dans la documentation » y mène ici.

* Santé : les problèmes viennent d’abord, par groupes. Puis une ligne pour chaque fonction, aussi pour celles désactivées, puis ce serveur et son travail en arrière-plan. Voir [La page Santé](#la-page-santé).
* À quelle fréquence la sauvegarde locale la plus récente est aussi poussée vers l’amont de sauvegarde configuré, indépendamment de la planification ci-dessus.
* De 1 à 1095 jours (3 ans). 180 jours (6 mois) est une valeur par défaut raisonnable ; un réseau chargé avec la comptabilisation des flux activée peut générer une grande base sur de longues périodes, gardez donc cette durée aussi courte que le permettent vos besoins de rapports.

<!-- source-sha256: 4b721f56c2d7ce125b39191f5d635ecda4598cb74fff906281199dc509523db6 -->
