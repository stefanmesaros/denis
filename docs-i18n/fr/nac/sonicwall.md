# Application des mesures : SonicWall SonicOS

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/sonicwall.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la documentation de l’API SonicOS 7 publiée par SonicWall et des articles de sa base de connaissances, et vérifié contre un faux SonicWall dans les propres tests de DENIS. Cela n’a jamais été exécuté contre un vrai SonicWall. Les comportements du fournisseur encore non prouvés sont listés sous *Vérifié et non vérifié* ci-dessous.

**SonicOS Gen7 / SonicOSX 7.x uniquement.** Tous les exemples d’objets d’adresse et de groupes d’adresses fonctionnels publiés par SonicWall sont marqués pour le micrologiciel 7.X. Gen6 n’est pas mis en œuvre et n’est pas supposé fonctionner.

Usage en laboratoire : l’ancien blocage (*Bloquer l’appareil*, le groupe d’adresses) n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. La quarantaine est nouvelle en 4.1 et demande cet interrupteur ainsi que *Autoriser les actions expérimentales (usage en laboratoire)*. Tester, lire et lever fonctionnent toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les serveurs DNS et d’annuaire, pour tout ce qui figure dans *Ne jamais bloquer ces adresses IP*, et pour l’adresse que vous utilisez pour atteindre la console. La levée n’est jamais refusée pour ces raisons.

## Ce que DENIS peut faire sur un SonicWall

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (groupe d’adresses) | Un objet d’adresse d’hôte (`denis-<tag>-<id>` sur la nouvelle voie, `denis-block-<ip>` sur les anciennes routes) dans la zone que vous définissez, ajouté au groupe d’adresses que vous avez créé pour les blocages, puis un commit. | Il ne crée pas la règle d’accès qui fait que le groupe bloque quoi que ce soit : **votre propre règle de refus** qui fait référence au groupe s’en charge. Il ne met pas fin aux connexions ouvertes. |
| **Quarantaine** (groupe d’adresses) | Le même objet d’adresse, ajouté à un second groupe d’adresses que vous avez créé pour la quarantaine, puis un commit. | Il ne crée **aucune règle d’accès** et jamais de règle d’autorisation. Ce qu’un appareil en quarantaine peut atteindre est décidé par vos propres règles d’accès. |
| Bloquer un flux avec une règle de refus | **Impossible, et montré comme indisponible.** | Les règles d’accès SonicOS appartiennent à une paire de zones, et l’API REST ne documente aucun moyen de placer une nouvelle règle en premier dans la liste de cette paire. DENIS ne pourrait pas être sûr qu’une règle de refus serait vérifiée avant une règle d’autorisation, il n’écrit donc pas de règles sur un SonicWall. |
| Terminer les sessions | **Impossible.** | La documentation de SonicWall ne montre aucun appel REST qui mette fin aux connexions ouvertes d’une adresse, et DENIS n’en devine pas un. |
| Désactiver le port | Impossible sur un pare-feu. | |

Sur la nouvelle voie, l’objet d’adresse est nommé d’après le numéro d’action, le retrait est donc exact : DENIS ne retire, par son nom, qu’un objet d’adresse dont le nom porte l’étiquette de sa propre installation (`denis-<tag>-`). Un objet portant l’étiquette d’une autre installation, et les anciens objets `denis-block-<ip>`, ne sont jamais touchés par la nouvelle voie. DENIS ne donne pas de description aux objets d’adresse SonicOS (le champ `comment` non vérifié n’est pas envoyé), le nom est donc la marque. Le texte que vous avez tapé (le motif) n’est jamais écrit sur le SonicWall.

## La session de configuration et le commit font partie de l’action

SonicOS garde **une seule** session de configuration à la fois, et une modification faite par l’API n’est qu’*en attente* tant qu’elle n’est pas validée par un commit. La nouvelle voie fait donc ceci, et enregistre chaque point comme une étape que vous pouvez lire dans le détail de l’action :

1. **Lit d’abord, sans rien prendre en charge.** DENIS lit le groupe (il doit exister et avoir déjà un membre : DENIS n’ajoute pas à un groupe vide, mettez-y donc un objet d’adresse de remplacement) et les modifications en attente du pare-feu.
2. **Il refuse tant que des modifications sont en attente.** Un commit applique **toutes** les modifications en attente, et la prise de la session par DENIS déconnecte un administrateur qui est en train d’éditer. Si le pare-feu montre des modifications en attente, ou si DENIS ne peut pas les lire, le plan le dit et rien n’est écrit. Demandez d’abord à l’administrateur de les valider ou de les abandonner. Si votre version de SonicOS ne peut pas donner cette liste à DENIS, cochez *Ne pas vérifier les modifications en attente avant de modifier la configuration* (désactivé par défaut ; lisez son avertissement).
3. **Il prend la session** (`POST auth` avec `override`). **Cela déconnecte un administrateur connecté à la configuration à ce moment-là.** Cet avertissement est montré dans chaque plan et est inchangé par rapport aux anciennes routes.
4. **Il fait toutes les modifications, puis un seul commit.** La liste entière des membres du groupe est réécrite (voir ci-dessous), puis il y a un commit après la dernière modification.
5. **Si une modification ou le commit est refusé, DENIS abandonne les modifications en attente** (`DELETE config/pending`) avant de mettre fin à la session, pour que rien de fait à moitié ne reste en attente pour le commit du prochain administrateur. Si la réponse du commit a été perdue (il a peut-être été appliqué), rien n’est abandonné : l’action est *non confirmée* et DENIS relit le pare-feu.
6. **Il met fin à la session.**
7. **Confirmation.** L’action n’est *appliquée* que quand le groupe relu montre l’objet **et que rien n’est plus en attente**. Une modification faite mais non validée par un commit n’est pas en vigueur, et DENIS dit *non confirmée*.

Une écriture acceptée qui répond avec un corps vide est traitée comme *inconnue*, et non comme une réussite.

Une levée retire l’objet du groupe, supprime l’objet, et fait un seul commit. Si la suppression est refusée (SonicOS refuse tant que quelque chose d’autre fait encore référence à l’objet), la levée réussit quand même, parce que la sortie du groupe est ce qui met fin au blocage ; l’objet restant est listé comme orphelin. Un groupe dont l’objet de DENIS est le seul membre n’est jamais vidé : la levée est retenue, l’action reste active, et DENIS vous le dit (ajoutez un membre de remplacement et levez de nouveau).

## Configuration sur le SonicWall

Vérifiez ceci avec la documentation de SonicWall pour votre version de micrologiciel avant de vous y fier.

1. **Le groupe de blocage et votre propre règle.** Créez un **groupe d’adresses** dédié aux blocages de DENIS (avec un membre de remplacement, par exemple un objet d’adresse pour `192.0.2.255`) et une **règle d’accès de refus** qui y fait référence en haut de la politique. DENIS ne crée ni ne modifie jamais cette règle. Réservez le groupe aux blocages IPv4 de DENIS : DENIS réécrit toute la liste des membres comme objets d’adresse IPv4, il refuse donc un groupe qui contient aussi des objets IPv6, MAC ou FQDN ou un autre groupe (le plan le dit, et rien n’est écrit) plutôt que de perdre ces membres.
2. **Quarantaine (facultatif).** Un second groupe d’adresses (avec un membre de remplacement) et **vos propres règles d’accès** qui l’utilisent : autorisez ce dont un appareil en quarantaine a besoin (DHCP, DNS, NTP, le serveur de remédiation) et refusez le reste. DENIS ne crée, ne vérifie ni ne modifie jamais ces règles. Le trafic à l’intérieur du sous-réseau propre de l’appareil ne passe pas par le pare-feu et n’est pas affecté.
3. **Un compte administrateur pour DENIS** dans le groupe *SonicWall Administrators*, avec l’API SonicOS et l’authentification HTTP Basic RFC-2617 activées (*Device | Settings | Administration*). Il doit pouvoir lire et modifier les objets et groupes d’adresses et faire des commits. Utilisez un compte à part.
4. **Une zone.** SonicOS exige que chaque objet d’adresse d’hôte porte une zone. Utilisez un nom de zone existant ; il n’a aucun effet sur le trafic que votre règle de refus reconnaît.
5. **Dans DENIS** (*Réseau → Équipements → Ajouter un connecteur → SonicWall*) : **URL de base**, **Nom d’utilisateur**, **Mot de passe** (stocké scellé sous `nac.sonicwall.password`), le **nom du groupe d’adresses de blocage**, la **Zone**, le **nom du groupe d’adresses de quarantaine** facultatif, et les adresses à ne jamais bloquer.

## Ce que DENIS enregistre

La ligne du registre est écrite avant tout changement (`unconfirmed`), l’entrée d’audit avant que le connecteur soit touché, et chaque requête qui change quelque chose est une étape (session prise, objet créé, groupe écrit, commit, abandon, session terminée). Une levée ou une fin automatique retire par le nom et fait un commit ; si SonicOS refuse, ou si des modifications en attente gênent, l’action reste active et DENIS réessaie, avec des attentes croissantes, et vous le dit. La levée d’une action dont la réponse au commit a été perdue ne refuse pas à cause de modifications en attente, puisqu’elles peuvent être les siennes ; une fois que DENIS a relu la modification sans rien en attente, cela prend fin, et les modifications en attente d’un autre administrateur retiennent la levée comme d’habitude (4.10.1).

Quand le commit d’une levée ne reçoit pas de réponse, la levée suivante renvoie le commit si la liste des modifications en attente nomme l’objet de DENIS ou le groupe. Tant que quoi que ce soit est en attente, un blocage qui n’est plus dans le groupe est « impossible à dire », pas « disparu », et un blocage encore dans le groupe n’est jamais lu comme retiré. Quand DENIS ne lit pas les modifications en attente ou ne peut pas les lire, une suppression ne compte que si le commit qui l’a suivie a été accepté (4.10.1 ; documenté d’après le code, pas essayé sur un vrai SonicWall).

Les objets d’adresse qui portent l’étiquette de votre installation DENIS mais n’appartiennent à aucune action active (par exemple après une restauration de base de données) sont listés comme orphelins, avec un bouton pour les retirer. Retirer l’un d’eux le sort des groupes de blocage et de quarantaine, le supprime et fait un commit. Les objets portant l’étiquette d’une autre installation, les objets sans étiquette et les anciens objets `denis-block-<ip>` ne sont jamais listés comme étant de DENIS et ne sont jamais retirés ainsi.

## Les anciennes routes

L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)).

## Tout retirer à la main

Dans SonicOS, *Object | Match Objects | Addresses* : retirez d’abord le membre de votre groupe, puis supprimez les objets d’adresse nommés `denis-...`, puis faites un commit.

## Vérifié et non vérifié

* **Vérifié (contre un faux SonicWall local en TLS, dans la suite de tests) :** la suite des requêtes et le fait qu’elle est la même pour les anciennes routes, un commit après toutes les modifications, le refus tant que les modifications d’un autre administrateur sont en attente (et quand la liste ne peut pas être lue, et avec la vérification désactivée), l’abandon après une modification ou un commit refusé pour que rien ne reste en attente, pas d’abandon après une réponse de commit perdue, une réponse vide lue comme inconnue, une relecture qui exige que la modification soit validée par un commit, la levée après une réponse perdue, un objet restant après une suppression refusée, le fait que le dernier membre n’est jamais retiré, que les membres et objets propres d’un administrateur ne sont pas touchés, le listage et le retrait des orphelins uniquement par étiquette, que la quarantaine n’envoie que des appels d’appartenance, qu’aucune règle d’accès n’est jamais envoyée, et que les refus n’envoient rien.
* **Non vérifié : tout ce qui se passe sur un vrai SonicWall.** En particulier, les comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :
  * `POST auth` avec `{"override": true}` ouvre l’unique session de configuration et répond `success: true` quelque part dans le corps (DENIS parcourt tout le corps) ; `DELETE auth` y met fin.
  * **`GET config/pending` répond les modifications en attente sous la même forme que la configuration, et rien d’autre que `status` quand rien n’est en attente.** DENIS traite tout autre contenu comme des modifications en attente et refuse (le sens sûr). Si votre version répond différemment, DENIS refuse toute action tant que vous ne cochez pas l’option ci-dessus.
  * **`DELETE config/pending` abandonne les modifications en attente** de la session.
  * `PUT address-groups/ipv4/name/<group>` remplace la liste des membres (DENIS envoie toujours la liste entière), et un groupe qui contient aussi des membres MAC ou FQDN les conserve.
  * `POST address-objects/ipv4` exige une zone ; `DELETE address-objects/ipv4/name/<name>` réussit dans la même session une fois que le groupe ne fait plus référence à l’objet ; `GET address-objects/ipv4` liste chaque objet avec son `name` et son `host.ip`.
  * SonicOS accepte un groupe d’adresses vide (DENIS n’en crée jamais : il refuse d’ajouter à un groupe vide et ne retire jamais le dernier membre).
  * Un commit enregistre la configuration, la modification survit donc à un redémarrage.
  * **Règles et sessions :** si SonicOS a un moyen de placer une règle d’accès en premier dans la liste d’une paire de zones, et si un appel REST met fin aux connexions ouvertes d’une adresse. DENIS n’a trouvé ni l’un ni l’autre et montre les deux comme indisponibles.

## Limites

* IPv4 uniquement. SonicOS tient les objets et groupes d’adresses IPv6 sur des points de terminaison distincts qui ne sont pas mis en œuvre.
* Le blocage d’un appareil et la quarantaine ne font rien tant que **votre propre** règle d’accès ne fait pas référence au groupe.
* Un blocage arrête les nouvelles connexions ; les connexions ouvertes restent ouvertes.
* Le commit applique toutes les modifications en attente sur le pare-feu, c’est pourquoi DENIS refuse de commencer tant qu’il en voit.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom du groupe d’adresses de quarantaine (facultatif)** : le groupe d’adresses que vous avez créé pour la quarantaine. DENIS y déplace un appareil et l’en retire, et rien d’autre : ce que le groupe peut atteindre est décidé par vos propres règles d’accès sur le SonicWall. DENIS ne crée jamais de règle d’autorisation. Laissez vide pour désactiver la quarantaine sur ce SonicWall.
- **Ne pas vérifier les modifications en attente avant de modifier la configuration** : désactivé par défaut. DENIS prend la session de configuration du pare-feu et fait un commit, ce qui applique toutes les modifications en attente et déconnecte un administrateur en train d’éditer ; il refuse donc de commencer tant qu’il voit des modifications en attente, ou quand il ne peut pas les lire. Cochez ceci uniquement si votre version de SonicOS ne peut pas donner cette liste à DENIS et si vous acceptez qu’un commit puisse appliquer les modifications en attente d’autres personnes.

## 4.5.0 : modifications en attente, groupe et prise de l’appareil

* **Les modifications en attente de quelqu’un d’autre** ne font plus lire un blocage actif comme retiré : la vérification horaire dit qu’elle ne peut pas
  le dire et garde l’action. Seul le propre commit perdu de DENIS fait qu’un blocage en attente est « pas en vigueur ».
* **La vérification des modifications en attente d’une levée** n’est sautée qu’après le propre commit perdu de DENIS, et non après toute étape restée sans
  réponse.
* **Le groupe est relu dans la session de configuration** juste avant l’écriture de la liste entière, de sorte que le commit d’un administrateur
  depuis la première lecture de DENIS n’est pas écrasé ; la règle du dernier membre est aussi vérifiée sur cette lecture.
* Chaque chemin d’écriture prend la même prise d’appareil que FortiGate et PAN-OS (par adresse de pare-feu, et non par instance
  de connecteur).

## 4.6.2 : un groupe renommé et un objet d’adresse modifié

Documenté à partir du code. Un groupe de blocage non trouvé sous son nom alors que l’objet d’adresse de DENIS est toujours là est « impossible
à dire » : la levée ne retire rien et reste ouverte. La vérification régulière distingue un membre modifié d’un membre retiré : le nom de DENIS
dans le groupe avec une autre adresse est un écart, et n’est « disparu » que quand le nom n’est pas dans le groupe. Depuis la 4.10.1, il en va de même pour
un objet d’adresse renommé : quand le groupe contient un autre objet avec la même adresse, la levée ne retire rien, nomme cet objet et reste
ouverte, jusqu’à ce que vous le sortiez du groupe ou lui rendiez le nom de DENIS. Deux sortes de membres ne sont pas prises pour lui et restent
dans le groupe sans être touchées : celui qui avait l’adresse avant le blocage (noté quand le blocage est posé), et tout membre encore là une fois que
DENIS a lui-même sorti son propre objet. Tant qu’un tel objet est dans le groupe, l’adresse reste bloquée par lui.

## 4.10.1 : les commits d’une levée

Après un commit dont la réponse s’est perdue, une levée ne fait un commit que quand chaque modification en attente sur le SonicWall nomme
l’objet propre à DENIS ou le groupe. Une modification de quelqu’un d’autre retient la levée ; elle n’est ni validée ni abandonnée. Une réponse
sur les modifications en attente que DENIS ne peut pas lire est « impossible à dire », jamais « rien n’attend ». Quand la vérification des
modifications en attente est désactivée dans les réglages, DENIS ne pose pas la question.

<!-- source-sha256: e02238abe939a97e506ed90c4548f3610d1dd274063d3af7e02de10e9c98e803 -->
