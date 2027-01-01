# Application des mesures : Juniper SRX

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/juniper.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la documentation NETCONF et Junos XML API de Juniper et vérifié contre un faux SRX dans les propres tests de DENIS. Cela n’a jamais été exécuté contre un vrai SRX. Rien ici n’est listé comme validé sur du matériel.

Usage en laboratoire : le blocage d’hôte (ensemble d’adresses) n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. Les actions nouvelles en 4.1 (blocage de flux, quarantaine, fin des sessions) exigent en plus *Autoriser les actions expérimentales (usage en laboratoire)*. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les adresses de la liste des protégés de ce connecteur, pour une adresse figurant dans une alerte `arp_conflict` ouverte (sauf si l’administrateur coche une case pour l’accepter) et pour toute adresse appartenant au SRX lui-même, avant que quoi que ce soit soit envoyé. La levée n’est jamais refusée pour ces raisons.

DENIS parle au SRX en **NETCONF par SSH**, avec le programme `ssh` de l’hôte lui-même (et `sshpass` pour un mot de passe ou une clé protégée) : il n’implémente pas SSH lui-même. Les deux programmes doivent être dans un dossier système, et eux comme leur dossier doivent appartenir à root sans droit d’écriture pour personne d’autre (4.10.1) ; `sshpass` de Homebrew sur macOS est donc refusé. Depuis la 4.10.1, seuls les réglages du connecteur comptent : DENIS ne lit pas les fichiers de configuration de `ssh` de l’hôte ni de l’utilisateur du service, et ne propose aucune clé d’un agent SSH. Il n’existe sur Junos aucune API REST aussi universelle.

## Ce que DENIS peut faire sur un SRX

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (ensemble d’adresses) | Un objet d’adresse `denis-<tag>-<id>` (l’adresse de l’appareil, `/32`) dans le carnet d’adresses global, ajouté à l’address-set que vous avez créé pour les blocages. Puis il met fin aux sessions ouvertes de l’appareil, quel que soit leur nombre. Quand le SRX le refuse ou n’est pas joignable pour cela, le blocage reste en vigueur et peut être levé, mais il est « Non confirmé » et dit pourquoi. | Il ne crée ni ne modifie jamais la politique qui utilise l’ensemble. Une adresse déjà présente dans l’ensemble sous un autre nom est refusée : DENIS ne prend jamais la main sur une entrée qu’il n’a pas créée. |
| **Quarantaine** (ensemble d’adresses de quarantaine) | La même chose, dans un second address-set que vous avez créé pour la quarantaine. | Il ne crée jamais de politique d’autorisation et ne modifie jamais vos politiques. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres politiques pour cet ensemble (DHCP, DNS, NTP, un serveur de remédiation). DENIS ne les vérifie pas. |
| **Bloquer un flux** (règle de refus) | Une politique de sécurité `denis-<tag>-<id>` (`then deny`, journalisée) pour exactement une source, une destination, un protocole et un port, **en première position dans la liste de politiques de la paire de zones** par laquelle les deux adresses sont atteintes, plus deux objets d’adresse à hôte unique et, avec un port, une application personnalisée, tous nommés d’après elle. Un flux dans les deux sens représente deux politiques, dans les deux paires de zones. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur ce pare-feu*. Refus uniquement : aucun chemin du code ne construit de politique permit ou reject. Jamais `any` pour une adresse. Jamais une politique globale (voir ci-dessous). Les sessions déjà ouvertes continuent jusqu’à leur fin ou leur effacement : la politique en arrête de nouvelles. |
| **Terminer les sessions** (effacement de sessions) | `clear security flow session source-prefix <ip>/32` et `destination-prefix <ip>/32`, après avoir compté les sessions de l’adresse (au plus 2000). | Cela ne peut pas être annulé. L’appareil peut aussitôt ouvrir de nouvelles sessions. Si le compte ne peut pas être lu, ou dépasse 2000, DENIS n’en termine aucune. |
| Désactiver le port | Pas disponible : un SRX n’a pas de port d’accès que DENIS puisse couper. (Les commutateurs EX relèvent d’un autre connecteur.) | |

Chaque objet que DENIS crée porte `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` dans sa `description`. Le texte que vous avez tapé comme motif n’est jamais envoyé au SRX. DENIS ne supprime que les objets qui portent sa propre étiquette de propriétaire. Un objet au nom de style DENIS qui ne porte pas l’étiquette n’est jamais touché, et l’action est refusée.

## Le commit fait partie de l’action

Junos garde une configuration **candidate** à côté de la configuration en cours, et un **commit** publie la candidate en entier. DENIS traite cela comme une partie de l’action et enregistre chaque étape :

1. Il **verrouille** la candidate et la **compare** à la configuration en cours. Si quelqu’un d’autre y a des modifications non validées, DENIS refuse et ne change rien : un commit publierait leur travail inachevé. Il ne touche pas à ces modifications et ne les abandonne pas.
2. Il **modifie** la candidate et **vérifie** le résultat (`commit check`), une modification que le SRX refuserait est donc refusée sans que rien soit validé. Un échec après la modification laisse la candidate telle qu’elle était (`discard-changes`, aussi depuis une seconde session quand la première a été perdue, et seulement quand la différence mentionne les noms propres à DENIS).
3. Une modification qui **ajoute** quelque chose (un membre d’ensemble, une politique) est validée avec **`commit confirmed 2`** : sauf si DENIS la confirme, le SRX reprend la modification de lui-même après deux minutes. Ainsi, si DENIS plante, perd la session ou constate que la configuration en cours n’est pas celle prévue, une mauvaise politique ne reste pas.
4. DENIS relit la configuration **en cours** (la politique est là, en premier dans sa paire, comme prévu) et n’envoie qu’alors le **commit de confirmation**, enregistré comme l’étape *confirm the commit*. La relecture de l’action ne compte la modification comme en vigueur que lorsque cette étape est terminée. Une confirmation refusée ou perdue laisse l’action *non confirmée* (ou *partiellement appliquée* quand le nettoyage ne peut pas non plus être validé), active et visible, et le SRX reprend la modification.
5. Une modification qui **retire** quelque chose est un commit simple : lever un blocage ne peut enfermer personne dehors. Sous le verrou, DENIS relit la configuration en cours ; si ce n’est pas celle à partir de laquelle le retrait a été préparé, rien n’est retiré et l’action dit de réessayer (4.10.1).
6. Le verrou est toujours libéré.

DENIS n’utilise pas la confirmation de commit comme sa propre annulation : il retire ce qu’il a créé par nom et par étiquette de propriétaire.

## Comment un blocage de flux trouve ses zones

Une politique de sécurité appartient à une paire de zones. DENIS n’écrit jamais une politique qu’il ne peut pas rattacher à une paire. Il cherche le **réseau directement connecté** (le plus précis) de chaque adresse parmi les adresses d’interface du SRX et prend la **zone** de cette interface. Si l’adresse n’est pas sur un réseau connecté, il demande à la table de routage (`get-route-information`) l’interface par laquelle la route sort. S’il ne peut pas le dire, ou si l’interface n’est dans aucune zone, ou si les deux adresses sont derrière la même interface, il refuse et dit pourquoi. Un refus est une réponse normale, pas une erreur.

**Pourquoi jamais une politique globale.** Junos évalue d’abord les politiques d’une paire de zones et les politiques **globales** seulement après. Un refus dans une politique globale n’arrêterait pas un trafic qu’une politique de la paire de zones autorise, il aurait donc l’air d’un blocage sans rien arrêter. DENIS refuse plutôt un flux dont il ne peut pas déterminer les zones.

## Configuration

1. **Ensemble de blocage.** Dans `security address-book global`, créez un **address-set** pour les blocages de DENIS et une **politique de refus** (ou un reject) qui l’utilise, placée haut dans la liste des politiques. DENIS ne crée ni ne modifie jamais cette politique. Junos ne conserve pas un address-set sans membre, mettez donc une adresse de remplacement dans l’ensemble (par exemple `192.0.2.255/32`, une adresse de documentation jamais routée). DENIS refuse un ensemble sans membre et ne retire jamais le dernier membre d’un ensemble.
2. **Ensemble de quarantaine (facultatif).** Créez un second address-set de la même façon, toujours avec un élément de remplacement, et **vos propres politiques** pour lui : autorisez ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et refusez le reste. DENIS ne les crée jamais. Saisissez son nom dans *Nom de l’ensemble d’adresses de quarantaine*. Laissez vide pour désactiver la quarantaine.
3. **Compte.** Créez un utilisateur pour DENIS avec une classe de connexion qui peut utiliser NETCONF par SSH (`set system services netconf ssh` ; DENIS utilise le sous-système NETCONF sur le port 830, ou sur le port SSH si NETCONF y est servi). Ne lui donnez que ce dont il a besoin : l’accès à la configuration de `security address-book`, `security policies` et `applications` (blocages de flux), l’autorisation `commit`, `view` pour les interfaces, zones et routes, et les commandes opérationnelles `show security flow session` et `clear security flow session`. Une clé ou un mot de passe (*Mot de passe SSH* ; pour une clé protégée, la phrase secrète). L’hôte sur lequel DENIS s’exécute a besoin de `ssh` et, pour un mot de passe ou une clé protégée, de `sshpass`.
4. **Clé d’hôte.** Mettez la clé d’hôte du SRX dans un fichier `known_hosts` que le processus DENIS peut lire et donnez son chemin. DENIS ne fait jamais confiance à une clé inconnue à la première utilisation. Ne désactivez la vérification que pour un appareil de laboratoire.
5. *Réseau → Équipements* → **Juniper SRX** → **Ajouter** : adresse, port, utilisateur, authentification, secrets, Nom de l’address-set de blocage, *Ne jamais bloquer ces adresses IPv4* (DENIS lui-même, la passerelle, le SRX) et, en option, l’ensemble de quarantaine.
6. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur ce pare-feu* uniquement si vous acceptez que DENIS écrive des politiques sur ce SRX. C’est désactivé par défaut, et DENIS ne créera aucune politique tant que c’est désactivé ; une politique qu’il a créée avant est toujours retirée quand son action est levée. Le modifier demande votre mot de passe. Une mauvaise politique de refus peut couper du trafic ; la confirmation de commit la reprend si DENIS ne peut pas la confirmer.

## Ce qui est vérifié

Uniquement contre le faux serveur SRX de `src/nac_juniper/tests.rs` (une configuration candidate et une configuration en cours sous forme d’arbres XML, modifiées par les mêmes requêtes que DENIS envoie ; un commit confirmé qui est repris sauf s’il est confirmé ; le passage de commandes CLI) : création, recherche par nom, placement en premier et suppression de la politique, des adresses et de l’application, dans les deux sens ; le déplacement en quarantaine et la restauration ; les refus liés aux membres (ensemble manquant, ensemble vide, dernier membre, une adresse déjà dans l’ensemble) ; la fin des sessions par préfixe ; tout le modèle de commit (une candidate sale, un verrou refusé, une vérification refusée, un commit refusé, une confirmation refusée ou perdue, une réponse perdue à la modification ou au commit, un appareil qui ne répond pas à temps) ; les refus liés à l’activation volontaire et aux interrupteurs de laboratoire ; les orphelins trouvés par l’étiquette de propriétaire et retirés uniquement quand ils la portent ; et le fait que les anciennes routes font toujours les mêmes appels. **Non vérifié sur un vrai SRX.**

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* `<commit-configuration>` avec `<confirmed/>` et `<confirm-timeout>` (minutes), `<check/>` et `<log>` fonctionne en NETCONF, et un `commit confirmed` non confirmé est repris par l’appareil de lui-même.
* `<get-configuration compare="rollback" rollback="0" format="text"/>` répond une sortie vide quand la candidate est égale à la configuration en cours. Quand elle ne peut pas être demandée, DENIS refuse.
* Le carnet d’adresses global est `<address-book><name>global</name>...` (un seul niveau). Le code qui était dans DENIS avant la 4.1 écrit l’élément deux fois et n’a jamais été exécuté sur un vrai SRX : les anciennes routes le font toujours, DENIS lit les deux formes, et les nouvelles actions écrivent le niveau unique. **Si votre SRX répond aux anciennes routes par une erreur, c’est le premier endroit à regarder.**
* Une adresse accepte `description` et `ip-prefix` ; une `application` personnalisée accepte `protocol` et `destination-port` (une plage telle que `5000-5010` aussi) ; les applications prédéfinies `junos-tcp-any`, `junos-udp-any` et `junos-icmp-all` existent.
* `<policy insert="first">` place une politique en premier dans la liste de la paire de zones, et `then { deny; log { session-init; } }` est accepté.
* Un ensemble sans membre est refusé par Junos au commit.
* `<get-route-information><destination>` répond l’interface dans `via`.
* `clear security flow session source-prefix <ip>/32` (et `destination-prefix`) met fin uniquement aux sessions de cette adresse, `show security flow session ... summary` imprime `Total sessions: N`, et le passage `<command format="text">` exécute les deux. Les anciennes routes utilisent une commande différente (`destination-address`) qui n’a jamais été confirmée non plus et ont été laissées telles quelles.
* Les politiques ne prennent effet que pour les nouvelles sessions ; les sessions ouvertes continuent sauf si elles sont effacées (sauf si `policy-rematch` est activé).
* La durée d’un commit sur un SRX peut être longue : DENIS attend jusqu’à 180 secondes un commit, puis laisse l’action *non confirmée*.

## Limites

* IPv4 uniquement (la transmission par flux IPv6 est un réglage distinct sur un SRX).
* Seul le carnet d’adresses **global** est modifié.
* Le trafic entre deux appareils du même sous-réseau ne passe pas par le pare-feu, et aucune politique sur celui-ci ne l’arrête.
* La politique est placée uniquement en première position de la paire de zones. Aucun autre point d’ancrage n’est proposé.
* La candidate est partagée : tant que DENIS détient le verrou, personne d’autre ne peut valider, et il la détient pendant la durée de la modification (de quelques secondes à une minute ou deux sur un commit lent). Une levée fait un commit aussi. La fenêtre Réagir, le plan et la levée le disent (4.11.0).
* Dans un cluster de châssis, le commit va à tout le cluster ; DENIS ne regarde pas les nœuds.
* NAT : Junos compare les politiques après le NAT statique et de destination et avant le NAT source.

## Identifiants

Le mot de passe SSH (`nac.juniper.password`) et la phrase secrète de la clé (`nac.juniper.key_passphrase`) ne sont stockés que dans le magasin de secrets chiffré et donnés au processus fils `ssh` dans son environnement, jamais dans ses arguments, le registre, le journal d’audit ou une notification. La clé privée est un chemin de fichier que DENIS doit pouvoir lire.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner et rien ne change pour elles : le même address-set de blocage, les mêmes objets d’adresse (`denis-block-<ip>`), le même commit simple, les mêmes lignes de registre. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Les enregistrements des nouvelles actions sont levés par la liste des actions.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom de l’ensemble d’adresses de quarantaine (facultatif)** : l’address-set que vous avez créé pour la quarantaine, dans le carnet d’adresses global. DENIS y déplace une adresse et l’en retire, et rien d’autre : ce que l’ensemble peut atteindre est décidé par vos propres politiques de sécurité sur le SRX. DENIS ne crée jamais de politique d’autorisation. Laissez vide pour désactiver la quarantaine.
- **Autoriser DENIS à créer des règles de refus sur ce pare-feu** : désactivé par défaut. Une fois activé, DENIS peut créer une politique de sécurité de refus par blocage de flux sur ce SRX, en premier dans la liste de la paire de zones, nommée denis-... et marquée DENIS managed, la valider avec un retour arrière automatique qu’il annule une fois que la configuration en cours montre la politique, et la supprimer quand l’action se termine. Il ne crée jamais de politique d’autorisation. Une mauvaise politique de refus peut couper du trafic.

## 4.5.0 : la candidate et l’ordre des politiques

* **Le reste propre à DENIS dans la candidate** (un arrêt entre la modification et le commit) est retiré au début de la modification suivante
  quand chaque ligne modifiée nomme des objets de cette installation, et cela est dit dans une étape ; tout autre élément de la candidate est toujours
  refusé. Le nettoyage après une session perdue demande le verrou quelques fois avant d’abandonner.
* Seules les propres politiques de refus de cette installation (nom, marque et action) comptent comme des « politiques de DENIS devant celle-ci ».

## 4.6.2 : un ensemble d’adresses renommé et une description modifiée

Documenté à partir du code ; non essayé sur un SRX.

* Une réponse `get-config` sans l’élément configuration est une erreur, jamais une configuration vide.
* Un ensemble d’adresses non trouvé sous son nom alors que l’objet d’adresse de DENIS est toujours là est « impossible à dire » : la levée ne retire
  rien et reste ouverte.
* La vérification régulière distingue désormais un membre modifié d’un membre retiré : le nom de DENIS dans l’ensemble avec une autre adresse ou une
  description modifiée est un écart, « disparu » seulement quand le nom n’est pas dans l’ensemble.
* Une levée n’est plus refusée définitivement quand la description de l’objet d’adresse de DENIS a été modifiée : le nom est sorti de
  l’ensemble (le blocage), l’objet est laissé en place et listé comme laissé derrière. De même depuis la 4.10.1 quand un autre ensemble d’adresses ou une
  politique à vous utilise cet objet : Junos refuserait de le supprimer, et toute la levée avec lui.
* De même pour un blocage de flux : une politique de refus au nom de l’action dont la description a été modifiée reste celle de DENIS quand elle est
  faite uniquement des propres objets d’adresse de l’action, et la levée la retire ; une adresse ou une application dont la description
  a été modifiée est laissée en place et listée comme laissée derrière, et ne retient plus la relecture. Une politique de ce nom faite
  d’autres objets est toujours refusée.
* Une réponse qui a la configuration mais omet sa partie sécurité (le carnet d’adresses global) ne dit rien sur
  l’ensemble : la levée ne retire rien et reste ouverte, la vérification montre qu’elle ne peut pas le dire. Une réponse qui a la partie sécurité
  mais aucun carnet d’adresses global (sa dernière adresse a été supprimée sur le SRX) ne contient rien de DENIS : la levée n’a rien à
  retirer et est levée (4.6.2 ; meilleure estimation pour ce que Junos répond alors, à lire sur un SRX de laboratoire).
* La levée d’une ligne de l’ancienne route (faite avant le chemin d’action) n’est confirmée qu’à partir d’une réponse qui contient le carnet
  d’adresses, et un ensemble non trouvé alors que son objet d’adresse `denis-block-...` est toujours là est « impossible à dire », jamais levé.

## 4.10.1 : une politique de flux modifiée

* **Une politique de flux déplacée sous une autre, désactivée ou modifiée, ou dont l’un des deux sens a été supprimé,
  est un écart :** l’action reste ouverte avec un avis. Elle n’est fermée comme disparue que lorsque aucune des deux
  politiques n’est plus dans la configuration active. Une réponse sans la partie security est « impossible à dire ».
* **Une partie désactivée de la configuration n’est pas en vigueur.** Quand la politique, l’adresse ou l’address-set
  de DENIS a été désactivé sur le SRX, la vérification régulière montre un écart, et un nouveau blocage dans un
  ensemble désactivé est refusé. La levée retire toujours ce qui est là. Que Junos marque une telle partie dans sa
  réponse est documenté, pas vérifié sur un vrai SRX.
* **Un objet renommé est trouvé par le marqueur de DENIS.** Quand l’adresse ou la politique créée par DENIS a été
  renommée, la vérification montre un écart et la levée la retire sous le nom qu’elle a maintenant.
* **Une vérification pendant le délai de confirmation ne confirme rien.** Quand DENIS ne sait pas si son commit de
  confirmation est arrivé, le SRX peut encore reprendre la modification ; tant que ce délai n’est pas écoulé, la
  vérification répond « impossible à dire ».

<!-- source-sha256: c16a8c8c89ff6e0cba332541eef4647b10b5b5dc05d2a42891afdf89f788ce41 -->
