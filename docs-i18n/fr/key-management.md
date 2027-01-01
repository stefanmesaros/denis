# Gestion des clés (4.4)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/key-management.md) fait foi.*

DENIS chiffre chaque secret stocké : les identifiants d’intégration, les mots de passe des canaux de notification, les clés d’IA, les communautés SNMP, les applications d’authentification de vos utilisateurs, les clés Autopilot et les abonnements push. Cette page s’adresse à la personne qui s’occupe de ces clés : ce qu’elles sont, comment les changer, comment garder une copie qui survit à la perte d’un disque et comment déplacer un locataire vers une autre installation avec ses secrets.

**La mise à jour depuis la 4.3 est à sens unique pour les secrets.** Le premier démarrage de la 4.4 change le format des secrets stockés (`enc1:` en `enc2:`) ; une version plus ancienne ne peut pas le lire. Faites d’abord votre propre sauvegarde. Les voies de retour sont `denis secrets downgrade-envelope` ou la restauration de la copie faite avant la mise à jour ([Sécurité](security.md#mise-à-niveau-du-format-des-secrets-44)) ; pour une paire PostgreSQL, toute la liste de contrôle est dans [Mettre à niveau une paire vers la 4.4](high-availability.md#mettre-à-niveau-une-paire-vers-la-44).

Rien sur cette page n’est à faire pour que DENIS fonctionne. Elle est là pour le jour où une clé a pu fuiter, où un administrateur qui connaissait une clé s’en va, ou où un disque est perdu.

## Les deux clés

| Clé | Où elle est | Ce qu’elle protège | Si elle est perdue |
|---|---|---|---|
| **Clé maîtresse** | Le fichier `secrets.key` du répertoire de données, mode `0600`, hors de toute base | Ouvre la clé de données de chaque locataire, et quelques valeurs qu’elle scelle elle-même (les applications d’authentification des opérateurs et les clés de liaison MSP du magasin de contrôle, le jeton de relais de la liaison MSP) | Chaque identifiant d’intégration et application d’authentification de chaque locataire doit être ressaisi. L’inventaire et l’historique ne sont pas affectés. |
| **Clé de données** (une par locataire) | Dans la base propre de ce locataire, chiffrée par la clé maîtresse | Chaque secret de ce locataire | Elle ne peut pas être retrouvée sans la clé maîtresse ; avec la clé maîtresse, elle est dans la base |

La clé des [fichiers de configuration](config-files.md) conservés (4.11.0) est l’un de ces secrets : changer la clé de
données ou la clé maîtresse chiffre à nouveau cette seule clé et laisse les fichiers tels quels. Quand elle ne s’ouvre
pas avec le `secrets.key` présent, DENIS la garde ainsi que les fichiers, le dit là où les fichiers sont affichés, et
refuse un changement des clés tant que le bon `secrets.key` n’est pas revenu ou que les fichiers ne sont pas
supprimés.

Gardez `secrets.key` à part de vos sauvegardes de base (pas au même endroit ni dans la même archive). Sa perte est la seule que DENIS ne peut pas réparer. Voir [Sécurité](security.md#mise-à-niveau-du-format-des-secrets-44) pour les formats.

**À partir de la 4.7.0, un locataire passé à sa clé de données n’accepte plus aucun secret à l’ancien format.** Le démarrage qui déplace les secrets vers la clé de données (ou le premier démarrage de la 4.7.0 sur une base qu’une version antérieure a déplacée) enregistre, dans la même transaction, que la base ne contient plus aucun secret `enc1:`. Dès lors, un secret à l’ancien format qui y apparaît (il n’a pu qu’y être mis à la main ou copié depuis une autre base) est refusé au lieu d’être ouvert : le démarrage dit lequel et pourquoi (code `secret_old_format`), le démarrage d’un locataire l’abandonne et le liste sous *à ressaisir*, et ni la migration de démarrage ni un changement de clé de données ne le reprennent. Saisissez de nouveau le secret dans la console. `denis secrets downgrade-envelope` retire l’enregistrement avec la clé de données, la voie de retour vers l’ancien format fonctionne donc comme avant.

`denis secrets status` (avec les mêmes `--db`, `--data-dir` et, sur PostgreSQL, `--database-url` que `denis run`) affiche l’identifiant de la clé maîtresse, la clé de données de chaque locataire, une rotation inachevée, une clé précédente conservée et la copie en séquestre. L’identifiant de clé est une étiquette courte et sans danger (il ne permet pas de retrouver la clé) ; c’est ce qu’utilise la piste d’audit.

## Changer la clé de données d’un locataire

```
denis secrets rotate --tenant acme            # one tenant
denis secrets rotate --tenant default         # the installation's own database
denis secrets rotate --all                    # the installation's own database and every registered tenant
denis secrets rotate --tenant acme --dry-run  # only count
```

Une nouvelle clé de données est créée et chaque secret de ce locataire est chiffré avec elle, en **une seule transaction** (tous ou aucun ; une valeur modifiée entre-temps la fait échouer sans rien changer, vous la relancez). L’ancienne clé est conservée quelques secondes (`--grace-seconds`, 5 par défaut) pour qu’un enregistrement en cours il y a un instant puisse encore être lu, puis les valeurs écrites pendant ces secondes sont chiffrées avec la nouvelle clé et l’ancienne est supprimée. Rien en dehors de ce locataire n’est touché.

* **C’est sans danger pendant que DENIS tourne.** Pas de redémarrage, pas d’interruption. Faites-le à un moment calme si vous le pouvez ; une seconde exécution est inoffensive.
* **Si elle est interrompue** (la commande est tuée, la machine s’arrête), relancez-la : elle termine d’abord la rotation antérieure (elle voit l’ancienne clé conservée), puis en fait une de plus. `denis secrets status` dit quand une rotation est inachevée.
* **Elle refuse** une base qui n’a pas encore de clé de données (exécutez `denis secrets migrate`, ou démarrez une fois DENIS 4.4) et une base marquée pour un autre locataire que celui que vous avez nommé.
* La piste d’audit reçoit une entrée `secrets.rotate_dek` avec le locataire, les comptes et le nouvel identifiant de clé, jamais une valeur.

Quand le faire : après le départ d’une personne qui pouvait lire la base, après l’exposition d’une sauvegarde de base d’une sûreté inconnue. Changer la clé de données n’aide pas contre quelqu’un qui a aussi `secrets.key` et une copie de la base d’**avant** la rotation.

## Changer la clé maîtresse

```
denis secrets rotate-master --dry-run
# stop DENIS (on a pair: stop both nodes)
denis secrets rotate-master --confirm-stopped
```

Seules les petites lignes des clés de données sont chiffrées à nouveau (une écriture par locataire, les secrets eux-mêmes ne sont pas touchés), plus les quelques valeurs que la clé maîtresse scelle elle-même. Dans l’ordre :

1. Tout est d’abord vérifié avec les deux clés. Un magasin qui ne s’ouvre avec aucune des deux, un `secrets.key.new` restant sans enregistrement, ou une clé précédente non retirée arrête la commande **avant toute écriture**.
2. La nouvelle clé est écrite dans `secrets.key.new` (mode `0600`) et un petit journal `secrets.rotation` est écrit. Le journal contient seulement des valeurs de contrôle, jamais une clé.
3. Chaque base est chiffrée à nouveau dans sa propre transaction ; le magasin de contrôle aussi. Chaque valeur est essayée avec l’ancienne clé et, si celle-ci ne l’ouvre pas, avec la nouvelle, relancer la commande après une interruption quelconque ne fait donc que continuer.
4. Tout est relu avec la nouvelle clé.
5. Alors seulement `secrets.key` est remplacé (de façon atomique). La clé précédente reste en **`secrets.key.old`** : les sauvegardes faites avant la rotation ne s’ouvrent qu’avec elle. La valeur de contrôle de la paire dans la base partagée est mise à jour.

Si quelque chose échoue, `secrets.key` est toujours l’ancienne clé et les bases sont soit encore sous elle, soit en partie sous la nouvelle ; **relancez la commande** (ne supprimez pas `secrets.key.new` ni le journal). D’ici là, un locataire dont la clé de données est déjà sous la nouvelle clé maîtresse n’est pas ouvert avec l’ancienne, et rien n’est modifié dans sa base. `denis secrets status` dit quand une rotation est inachevée.

Quand vous n’avez plus besoin des sauvegardes d’avant la rotation, et après qu’un démarrage a montré que tout fonctionne :

```
denis secrets retire-old-key --confirm
```

Il vérifie que rien dans l’installation n’a encore besoin de l’ancienne clé, écrase le fichier et le supprime.

**Un locataire sans sa base de données** (4.10.1). Quand la base d’un locataire enregistré n’est pas là (un disque non
monté, un fichier mis de côté), `rotate-master` et `retire-old-key` le nomment et s’arrêtent : ses secrets resteraient
sous l’ancienne clé et seraient perdus avec elle. Remettez la base en place, ou ajoutez `--without-missing` quand ce
locataire n’en a pas. Un locataire dont la clé de données ne s’ouvre pas avec le `secrets.key` actuel n’est pas
ouvert, et rien n’est modifié dans sa base.

Avec SQLite, `rotate-master`, `migrate` et `downgrade-envelope` sont refusés tant que DENIS tourne sur la base, et
DENIS ne démarre pas tant qu’ils ne sont pas terminés (4.10.1). À partir de la 4.11.0, ils sont aussi refusés sur un système
de fichiers sans verrous de fichiers (certains partages réseau), où DENIS ne peut pas dire s’il tourne : voir
[Exploitation](operations.md#données-de-démonstration-et-repartir-de-zéro-effacer-toutes-les-données).

**Sur une paire PostgreSQL** (la paire est Expérimentale, comme dans [Haute disponibilité](high-availability.md)) :

1. Arrêtez DENIS sur le secours, puis sur le principal ([les commandes](high-availability.md#arrêter-les-deux-nœuds-pour-un-outil-en-ligne-de-commande)).
2. Sur le principal : `denis secrets rotate-master --confirm-stopped` avec ses `--database-url` et `--data-dir`.
3. Copiez le nouveau `secrets.key` dans le répertoire de données du secours (mode `0600`, appartenant à l’utilisateur du service). Ne copiez pas `secrets.key.old` sur le secours sauf si vous voulez que les mêmes sauvegardes s’y ouvrent.
4. Démarrez le principal, puis le secours. Un secours qui a encore l’ancien fichier refuse de démarrer avec le message habituel sur la clé : c’est la protection qui fonctionne.

Pourquoi DENIS doit être arrêté : un processus en cours garde l’ancienne clé en mémoire et ne pourrait plus lire ses secrets dès que les lignes des clés de données changent. Changer la clé de données (ci-dessus) n’a pas cette limite.

## Garder une copie de la clé maîtresse qui survit à la perte d’un disque

```
denis secrets key-export --to /safe/place/denis-master-key.json
```

Une phrase de passe vous est demandée deux fois (au moins 12 caractères). Elle est saisie au terminal, jamais prise d’un argument, d’un fichier ni de l’environnement, et DENIS ne la stocke pas. Le fichier contient la clé maîtresse chiffrée en AES-256-GCM avec une clé tirée de la phrase de passe par Argon2id (64 Mio, 3 passes). Sans la phrase de passe, il est inutile, et **personne ne peut retrouver une phrase de passe oubliée**, pas même nous.

* `denis secrets key-check --file ...` demande la phrase de passe et dit si elle ouvre le fichier et si la clé qu’il contient est celle qu’utilise maintenant cette installation. Il ne change rien. Faites-le une fois après avoir créé le fichier.
* `denis secrets key-import --from ...` remet `secrets.key` sur une nouvelle machine (il refuse de remplacer un `secrets.key` existant). Restaurez ensuite la base et démarrez.
* Après `rotate-master`, le fichier contient l’**ancienne** clé. Faites-en un nouveau.

### Séquestre facultatif

Une copie en séquestre est ce même fichier, gardé volontairement par quelqu’un d’autre ou ailleurs (un coffre, un second administrateur), pour qu’un `secrets.key` perdu ne soit pas la fin de tous les identifiants. **Elle est désactivée par défaut.** Pour dire qu’il en existe une, ajoutez `--escrow` :

```
denis secrets key-export --to /safe/place/denis-master-key.json --escrow
```

DENIS enregistre alors une note (l’heure et l’identifiant de clé, jamais la phrase de passe), et `denis secrets status` dit si la copie est à jour ou périmée après une rotation. DENIS n’envoie jamais le fichier nulle part et n’a aucun moyen de l’ouvrir sans la phrase de passe. La phrase de passe doit être conservée par la personne ou le lieu que vous choisissez ; ne la rangez pas avec le fichier.

## Déplacer un locataire avec ses secrets

Un export de locataire porte normalement des secrets que seule cette installation peut ouvrir (l’installation qui importe les redemande). Pour les emporter :

```
denis tenant export acme --to acme.db --with-secrets     # on the source: you type a passphrase twice
denis tenant import acme --from acme.db --name "Acme" --with-secrets   # on the target: you type it once
```

L’export contient la clé de données du locataire chiffrée sous la phrase de passe (les mêmes Argon2id et AES-256-GCM que ci-dessus), et chaque secret du locataire sous cette clé de données. L’import ouvre la clé de données avec la phrase de passe, la chiffre sous la clé maîtresse de la cible et poursuit comme tout import. Une mauvaise phrase de passe n’**arrête pas** l’import : les secrets sont redemandés dans la console du locataire, exactement comme sans l’option, et la commande le dit. La phrase de passe n’est nécessaire que jusqu’à la fin de l’import ; il n’en reste rien d’aucun côté.

Le locataire actif à la source n’est pas modifié. Le fichier d’export reste sensible (quiconque l’a avec la phrase de passe peut ouvrir les secrets) : déplacez-le comme vous déplaceriez les secrets.

## Ce que cela ne fait pas

* Cela ne protège pas contre quelqu’un ayant root sur l’hôte DENIS, un vidage de la mémoire du processus en cours, ou quelqu’un qui détient à la fois la clé maîtresse et la base.
* Cela ne rechiffre pas les sauvegardes faites auparavant. Gardez `secrets.key.old` tant que vous pourriez en restaurer une.
* Il n’y a pas encore de bouton dans la console pour ces commandes. Elles s’exécutent sur l’hôte DENIS.
* La saisie d’une phrase de passe fonctionne sous Linux et macOS.

## Éléments de preuve

Testé sur SQLite et sur PostgreSQL 16 : une rotation relit chaque valeur (identifiants de connecteurs, clés d’IA, canaux de notification, communautés SNMP, clés Autopilot, abonnements push, applications d’authentification), un échec au milieu ne change rien, la rotation de la clé maîtresse peut être interrompue et terminée, et les états dangereux sont refusés avant toute écriture. Non testé : une rotation d’une très grande installation (meilleure estimation : quelques secondes), la procédure pour une paire sur deux nœuds réels.

<!-- source-sha256: b976f462f0d68697c5a7fd893c948d8d5f5eefaa8aafe68b413929bf8f8aaee8 -->
