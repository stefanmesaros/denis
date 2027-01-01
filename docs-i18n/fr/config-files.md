# Fichiers de configuration (garder une copie de la configuration d’un appareil)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/config-files.md) fait foi.*

À partir de la 4.11.0, vous pouvez conserver des fichiers de configuration avec vos équipements : la configuration en
cours d’un commutateur, l’export d’un pare-feu, le fichier de sauvegarde d’un contrôleur. Vous enregistrez vous-même
le fichier depuis l’appareil et le conservez dans DENIS sous *Réseau → Équipements* ; quand vous en avez besoin, vous
le téléchargez à nouveau.

* **DENIS ne récupère pas le fichier sur l’appareil et n’en envoie jamais à un appareil.** C’est un endroit sûr pour
  un fichier que vous avez fait. Pour restaurer une configuration, téléchargez le fichier et chargez-le par le moyen
  propre à l’appareil.
* **DENIS ne regarde pas dans le fichier.** Il affiche son nom, sa taille, l’heure et qui l’a enregistré, et dit quand
  un fichier a le même contenu qu’un fichier antérieur du même équipement. Il n’affiche pas de différence entre deux
  fichiers.
* Être prévenu *qu’*une configuration a changé est une autre fonction : [Modifications de
  configuration](config-changes.md).

## Qui peut lire les fichiers

Un fichier de configuration contient souvent des mots de passe, des communautés SNMP, des clés VPN et des condensés.
Traitez le droit de le télécharger comme le droit de connaître ceux-ci.

| Qui | Lister | Enregistrer | Télécharger, supprimer |
|---|---|---|---|
| Administrateur de toute l’installation | oui | oui | oui, avec le mot de passe à nouveau (ou la preuve que le compte a à la place) |
| Administrateur de site, éditeur, lecteur | non | non | non |
| Jeton d’API, assistant IA (MCP) | non | non | non |
| **Un MSP avec Accès complet** | **oui** | **oui** | **oui**, avec un second facteur des 10 dernières minutes |
| Un MSP en Lecture seule, ou en Lecture et écriture | oui (la liste, pas les contenus) | non | non |
| Une console démarrée avec `--insecure-no-auth` | oui (la liste) | non | non |

**Si une entreprise gère votre DENIS par la liaison MSP et que vous lui avez donné l’Accès complet, elle peut lire les
configurations conservées, avec tous les mots de passe qu’elles contiennent.** Il n’y a pas d’interrupteur à part pour
cela. Si vous ne le voulez pas, abaissez le [niveau](msp-management.md#niveaux) ou ne conservez pas de tels fichiers
ici. Un MSP qui héberge votre console sur son propre DENIS peut ouvrir cette console en tant qu’administrateur, et a
alors les mêmes droits.

**Chaque téléchargement est dans le journal d’audit**, avec le nom de la personne (ou `msp:<MSP>:<technician>`),
l’équipement, le nom du fichier et son SHA-256. L’entrée est écrite avant que le fichier parte : si elle ne peut pas
être écrite, il n’y a pas de fichier. L’enregistrement et la suppression sont consignés aussi. Rien du contenu d’un
fichier n’est jamais dans le journal d’audit, dans un fichier journal, dans le [paquet de diagnostic](operations.md),
dans un rapport ni dans un export.

## Enregistrer un fichier

1. Enregistrez la configuration depuis l’appareil (par exemple `show running-config`, un export, ou la fonction de
   sauvegarde de la page web). Si l’appareil peut omettre ou chiffrer les secrets qu’elle contient, préférez cela.
2. *Réseau → Équipements*, le menu **⋯** de la ligne, **Fichiers de configuration…**. Quand il y a déjà des fichiers,
   la ligne indique combien ; un clic dessus ouvre la même fenêtre.
3. Choisissez le fichier, écrivez une note si vous voulez (« avant le changement de VLAN »), **Enregistrer le
   fichier**.

Limites :

| Quoi | Limite |
|---|---|
| Un fichier | 8 Mo (8 388 608 octets) |
| Fichiers pour un équipement | 20. Le plus ancien n’est jamais retiré de lui-même : DENIS refuse le suivant tant que vous n’en supprimez pas un |
| Fichiers d’une installation (ou d’un locataire) | 2 000, et 1 Go tels que stockés (compressés) |
| Nom du fichier, note | 120 et 200 caractères |

Un MSP enregistre des fichiers de la même taille par la liaison. Il faut pour cela la 4.11.0 des deux côtés : quand le
DENIS du client est plus ancien, un fichier de plus de 2 Mo est refusé avec une phrase qui le dit. Un seul fichier de
ce genre à la fois est envoyé à un client.

## Télécharger et supprimer

**Télécharger…** et **Supprimer…** demandent votre mot de passe. Un compte qui se connecte par authentification
unique, ou seulement avec une clé d’accès, a besoin à la place d’une connexion des 10 dernières minutes ; le
technicien d’un MSP a besoin d’un second facteur des 10 dernières minutes.

Quand vous supprimez un commutateur ou un connecteur, ses fichiers restent, et la boîte de dialogue le dit. Ils sont
alors listés sous le tableau, comme fichiers d’équipements qui ne sont plus configurés, jusqu’à ce qu’un
administrateur les supprime. Les fichiers ne sont pas retirés selon leur âge, ni par la fusion ou la suppression d’un
appareil. *Effacer toutes les données* les garde, comme il garde les autres réglages et les équipements eux-mêmes.

## Comment ils sont stockés

Chaque fichier est compressé et chiffré (AES-256-GCM) dans la propre base de données de DENIS, sous une clé faite
seulement pour ces fichiers. Cette clé est chiffrée comme tout autre secret, c’est donc en fin de compte `secrets.key`
qui l’ouvre ([Gestion des clés](key-management.md)).

* Les **sauvegardes** de DENIS contiennent les fichiers et leur clé, chiffrés tous les deux, même une sauvegarde faite
  sans secrets : personne ne pourrait ressaisir un tel fichier. Après une restauration, ils ne s’ouvrent qu’avec le
  même `secrets.key`. Les fichiers alourdissent chaque sauvegarde.
* **Changer la clé de données ou la clé maîtresse** fonctionne comme avant ; les fichiers eux-mêmes ne sont pas
  réécrits.
* **Quand `secrets.key` n’est pas le bon**, DENIS démarre, la liste est affichée, et l’enregistrement et le
  téléchargement sont refusés avec la raison. Rien n’est retiré : remettez le bon `secrets.key`. Une suppression
  fonctionne toujours. D’ici là, un changement des clés est refusé aussi. Si la bonne clé est perdue, les fichiers
  sont perdus : supprimez-les, et avec le dernier disparaît aussi la clé inutilisable, de nouveaux fichiers peuvent
  alors être enregistrés. Il en va de même après `denis tenant import` d’un locataire d’une autre installation sans sa
  clé : les fichiers sont venus avec, et rien ici ne peut les ouvrir.
* **Revenir à la 4.10.** Une version plus ancienne n’affiche pas les fichiers et n’y touche pas. Elle refuse de
  changer ou de convertir les clés tant que la clé des fichiers est là, car elle ne connaît pas cette ligne ; le refus
  n’endommage rien. Voir [Revenir en arrière depuis la V91](operations.md#revenir-en-arrière-depuis-la-v91) pour
  retirer d’abord les fichiers.

## API

Les routes sont dans la [référence de l’API](api.md#fichiers-de-configuration-4110). Elles exigent un administrateur
connecté ; un jeton d’API est refusé.

<!-- source-sha256: 1ead06c2026dced4fd4081faee8fc75d440621a41873b971f9e69d7fe8dbc17f -->
