# Application des mesures : Proxmox Virtual Environment (VE)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/proxmox.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la référence d’API publiée de Proxmox VE et vérifié contre une fausse grappe Proxmox dans les propres tests de DENIS. Cela n’a jamais été exécuté contre une vraie grappe. Rien ici n’est listé comme validé sur du matériel.

Usage en laboratoire : l’isolement d’un invité (le blocage qui existait avant la 4.1) n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. Les actions nouvelles en 4.1 (blocage de flux, quarantaine, coupure du lien) exigent en plus *Autoriser les actions expérimentales (usage en laboratoire)*. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les adresses de la liste des protégés de ce connecteur, pour un invité qui détient une telle adresse, pour un invité de la liste **Ne jamais mettre en quarantaine ces invités** et pour une adresse figurant dans une alerte `arp_conflict` ouverte (sauf si l’administrateur coche une case pour l’accepter), avant que quoi que ce soit soit envoyé. La levée n’est jamais refusée pour ces raisons.

## Ce que DENIS peut faire sur une grappe Proxmox

Un invité est une machine virtuelle (`qemu`) ou un conteneur (`lxc`). L’ancienne route le nomme `node/qemu/ID` ou `node/lxc/ID`. Les nouvelles actions nomment un appareil par son **adresse**, et DENIS trouve l’invité qui la détient (voir *Comment un invité est trouvé*).

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (isoler l’invité) | Les options de pare-feu propres de l’invité : `enable=1`, `policy_in=DROP`, `policy_out=DROP`. Les options telles qu’elles étaient sont enregistrées d’abord et remises exactement quand l’action se termine. | Il ne coupe pas une connexion déjà ouverte (voir les limites ci-dessous). Il n’écrit jamais de règle. |
| **Quarantaine** (ensemble d’IP de la grappe) | Une adresse de l’invité, ajoutée à un **ensemble d’IP de la grappe que vous avez créé** (Datacenter, Firewall, IPSet), avec un commentaire qui la marque comme étant de DENIS. Retirée quand l’action se termine. | Il ne crée ni ne modifie jamais l’ensemble, et **n’écrit jamais de règle d’autorisation**. Ce qu’un invité en quarantaine peut atteindre est décidé par vos propres règles de pare-feu qui utilisent l’ensemble (un groupe de sécurité, ou des règles au niveau du datacenter). DENIS ne les vérifie pas. |
| **Bloquer un flux** (règle de refus) | Une règle `DROP` par sens dans le pare-feu de l’invité qui détient une extrémité du flux, insérée en position 0, pour exactement une source, une destination, un protocole et un port, nommée `denis-<tag>-<id>` dans son commentaire. Relue. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur ce Proxmox*. Refus uniquement : aucun chemin du code ne construit de règle d’acceptation. Jamais `any`, jamais un réseau, jamais un nom. Il n’active jamais un pare-feu. Une règle ne coupe pas les connexions déjà ouvertes. |
| **Désactiver le port** (coupure du lien) | Le périphérique réseau `netN` de l’invité reçoit `link_down=1`, comme quand on débranche. Remis à partir de la valeur actuelle du périphérique quand l’action se termine, pour conserver une modification que quelqu’un d’autre a faite sur une autre propriété. | Seulement un périphérique réseau d’un invité : jamais un nœud ni son interface de gestion. Il ne touche pas aux autres propriétés du périphérique. |
| Terminer les sessions | Pas disponible : Proxmox n’a aucun appel que DENIS puisse utiliser pour mettre fin aux sessions d’un invité. | |

Chaque règle et chaque entrée d’ensemble d’IP que DENIS crée porte `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` dans son commentaire. Le texte que vous avez tapé comme motif n’est jamais envoyé au Proxmox. DENIS ne supprime que les objets qui portent sa propre marque de propriétaire. Une règle ou une entrée au nom de style DENIS qui ne porte pas la marque n’est jamais touchée, et l’action est refusée.

## Comment un invité est trouvé

La voie d’action nomme un appareil par son adresse IP (et son adresse matérielle quand la requête en a une). DENIS lit `GET /cluster/resources?type=vm`, puis la configuration de chaque invité qui n’est pas un modèle (l’adresse matérielle et l’adresse fixe de chaque `netN`, les `ipconfigN` de cloud-init), et pour un invité en fonctionnement avec l’agent, ce que rapporte l’agent invité (et pour un conteneur sa liste d’interfaces). Il n’agit que quand **exactement un** invité détient l’adresse :

* aucun invité ne l’a : refusé ;
* plus d’un invité l’a : refusé, DENIS n’agit sur aucun ;
* l’adresse et l’adresse matérielle appartiennent à des invités différents : refusé ;
* un invité dont DENIS ne peut pas lire la configuration : refusé (il pourrait être le détenteur) ;
* plus de 400 invités : refusé (trop nombreux pour chercher par adresse).

On n’agit jamais sur un modèle. On n’agit jamais sur un invité de la liste des protégés. On n’agit jamais sur un invité qui détient une adresse de DENIS lui-même, la passerelle, un serveur DNS ou d’annuaire ou un réseau protégé, quelle que soit l’adresse qui a été nommée.

**Migration à chaud.** Un invité se déplace entre les nœuds et le chemin d’API contient le nœud. DENIS recherche donc l’invité par son identifiant à chaque fois et utilise le nœud où il se trouve **maintenant**, pour la modification comme pour la levée. Avant une levée, il vérifie que la machine derrière l’identifiant a toujours les adresses matérielles qu’elle avait quand l’action a été planifiée : si l’identifiant a été réutilisé par une autre machine, DENIS n’y touche pas et la levée reste ouverte et bien visible. Un invité qui n’existe plus n’a plus rien à restaurer, et la levée le dit.

## Configuration

1. **Jeton d’API.** Dans Proxmox VE, créez un utilisateur pour DENIS et un **jeton d’API** pour lui (Datacenter, Permissions). Donnez au jeton un rôle avec seulement ce dont DENIS a besoin, sur le chemin `/vms` (ou sur des invités isolés) :
   * `VM.Audit` pour lire les invités, leur configuration et leur pare-feu,
   * `VM.Config.Network` pour modifier les options et règles de pare-feu d’un invité et le lien d’un périphérique réseau (l’ancien isolement en a besoin aussi),
   * `VM.Monitor` (Proxmox 7) ou `VM.GuestAgent.Audit` (Proxmox 8) pour que DENIS puisse demander des adresses à l’agent invité (facultatif ; sans cela un invité n’est trouvé que par les adresses de sa configuration) **[verify]**.
   Pour l’ensemble d’IP de quarantaine et pour vérifier que le pare-feu est activé, le jeton a aussi besoin de `Sys.Audit` sur `/` (pour lire les options de pare-feu de la grappe et les ensembles d’IP) et de `Sys.Modify` sur `/` (pour modifier un ensemble d’IP). Proxmox n’a pas de privilège plus étroit pour le pare-feu de la grappe **[verify]**. Si vous n’utilisez pas la quarantaine, `Sys.Audit` seul suffit. Décochez *Privilege Separation* ou donnez au jeton le rôle lui-même.
2. **Réglages du connecteur** sous *Réseau → Équipements* → **Proxmox VE** → **Ajouter** : l’**URL de base** (`https://<host>:8006`), l’**Utilisateur du jeton** (`user@realm`, par exemple `denis@pve`), l’**ID du jeton**, le **Secret du jeton**, s’il faut **vérifier le certificat TLS** (laissez coché ; Proxmox livre un certificat auto-signé sur chaque nœud, collez donc l’autorité du cluster, `/etc/pve/pve-root-ca.pem`, dans *Certificat épinglé*, ou décochez la vérification dans un laboratoire), et *Ne jamais mettre en quarantaine ces invités* : `100`, `qemu/100`, `pve1/100` ou `pve1/lxc/100`. Le nœud dans une entrée n’est qu’une note pour vous : le numéro est unique dans le cluster, et un invité passé sur un autre nœud reste protégé. **Mettez dans cette liste l’invité dans lequel DENIS lui-même fonctionne.**
3. **Ensemble d’IP de quarantaine (facultatif).** Créez un ensemble d’IP de la grappe (Datacenter, Firewall, IPSet) et **vos propres règles** qui l’utilisent : par exemple un groupe de sécurité qui autorise ce dont un invité en quarantaine a besoin (DHCP, DNS, NTP, un serveur de remédiation) et abandonne le reste, inclus dans le pare-feu des invités, ou des règles de datacenter. DENIS ne les crée jamais. Saisissez le nom de l’ensemble dans *Nom de l’ensemble d’IP de quarantaine*. Laissez vide pour désactiver la quarantaine.
4. **Le pare-feu doit être activé.** Proxmox n’applique les réglages de pare-feu d’un invité que quand le pare-feu est activé pour le datacenter (Datacenter, Firewall, Options), pour le nœud et pour l’invité, et un périphérique réseau n’est filtré que quand *Firewall* est coché sur ce périphérique. Pour les nouvelles actions, DENIS le vérifie et refuse si ce n’est pas le cas (un blocage de flux a aussi besoin du pare-feu propre de l’invité activé ; DENIS n’active jamais un pare-feu pour cela). L’ancien isolement ne vérifie pas, comme auparavant : il définit les options propres de l’invité et rien d’autre.
5. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur ce Proxmox* uniquement si vous acceptez que DENIS écrive des règles dans les pare-feu de vos invités. C’est désactivé par défaut, et DENIS ne créera aucune règle tant que c’est désactivé ; une règle créée auparavant est quand même retirée à la levée de son action. Le modifier demande votre mot de passe. Une mauvaise règle de refus peut couper du trafic.

## Comment un blocage de flux est placé

Une règle est créée avec `pos=0`, c’est donc la première règle de l’invité. DENIS relit ensuite les règles de l’invité : si la règle n’y est pas, n’est pas ce qui était prévu, ou si une règle activée qui n’est pas de DENIS la précède, DENIS refuse et la retire. La règle est mise sur l’invité qui détient une extrémité du flux : une règle `out` sur l’invité de la source et une règle `in` sur l’invité de la destination (les deux quand les deux sont des invités, sur des nœuds différents si nécessaire). Pour les deux sens, la même chose est faite pour le flux inverse. Un flux dont aucune extrémité n’est un invité de ce Proxmox est refusé. Les règles d’une action sont nommées `denis-<tag>-<id>`, `-2`, `-3`, `-4`.

## Ce qui est vérifié

Uniquement contre le faux serveur Proxmox de `src/nac_proxmox/connector/tests.rs` : la recherche de l’invité (une adresse fixe, l’agent, un conteneur, l’adresse matérielle, l’ambiguïté, une discordance, un invité qui ne peut pas être lu, un invité disparu, trop d’invités), l’ancien isolement avec les mêmes appels qu’auparavant, la création, la recherche, le positionnement et la suppression d’une règle avec l’empreinte (TCP, UDP et ICMP, plages, les deux sens, deux invités sur deux nœuds), l’ensemble d’IP (ajout, une entrée étrangère, un ensemble manquant, une entrée reprise par un administrateur), le lien (un périphérique qemu et un périphérique de conteneur, une modification conservée à la levée, une modification en attente qui ne compte pas), les refus liés à l’activation volontaire et au laboratoire, les vérifications du pare-feu, les réponses perdues et abandonnées sur chaque écriture (l’action est *non confirmée* et peut toujours être levée), une étape refusée (compensée, rien de laissé derrière, ou *partiellement appliquée* et toujours levable), un invité qui migre, un identifiant qui appartient désormais à une autre machine, un invité supprimé, les orphelins, l’expiration, et les secrets qui n’apparaissent jamais dans le registre ni dans le journal d’audit.

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* `GET /cluster/resources?type=vm` liste chaque invité que le jeton peut voir, avec `node`, `vmid`, `type`, `status` et `template`.
* La configuration liste `netN` sous la forme `model=MAC,bridge=...,firewall=1,link_down=1` (qemu) ou `name=eth0,hwaddr=MAC,ip=A.B.C.D/N,...` (lxc), les adresses cloud-init sous la forme `ipconfigN`, et porte une `digest` que `PUT .../config` accepte comme garde.
* `GET .../agent/network-get-interfaces` (qemu) et `GET .../lxc/{id}/interfaces` listent les adresses d’un invité en fonctionnement.
* `POST .../firewall/rules` accepte `pos=0` ; `GET .../firewall/rules` liste `pos`, `type`, `action`, `source`, `dest`, `proto`, `dport`, `enable` et `comment` ; `DELETE .../firewall/rules/{pos}` prend `digest`. Un commentaire de jusqu’à 255 caractères est accepté.
* La règle de pare-feu `proto` accepte `tcp`, `udp`, `icmp` et, pour IPv6, `ipv6-icmp` ; `dport` accepte `80` et `5000:5010`.
* `GET /cluster/firewall/options` et `/nodes/{node}/firewall/options` disent si le pare-feu est activé ; le réglage du nœud est activé par défaut.
* `POST /cluster/firewall/ipset/{name}` avec `cidr` et `comment`, et `DELETE .../ipset/{name}/{cidr}` ; une entrée conserve le commentaire.
* `link_down` est une propriété de `netN` pour les deux types d’invités, un invité qemu en fonctionnement l’applique aussitôt, et `GET .../config?current=1` montre ce qui est appliqué (DENIS ne compte une modification comme faite que quand les deux vues la montrent ; quand Proxmox refuse la question, il fait confiance à la configuration).
* Un ensemble d’IP de la grappe ne filtre le trafic des invités que par les règles qui l’utilisent, et les règles qui atteignent le trafic d’un invité dépendent de votre version de Proxmox et de votre pare-feu (iptables ou nftables).
* Une nouvelle règle ou politique arrête les nouvelles connexions. Le filtre de paquets accepte les paquets dans les états de suivi de connexion `ESTABLISHED` et `RELATED` avant la politique, une connexion déjà ouverte peut donc rester active. L’API n’a aucun appel qui vide la table de suivi d’un invité. La relecture confirme la configuration enregistrée ; `pve-firewall` recompile le jeu de règles selon son propre rythme et aucun appel ne confirme qu’il a rattrapé.
* Modifier les options de pare-feu ou une règle ne demande que `VM.Config.Network` sur l’invité.

* `GET /nodes` liste les nœuds avec leur `status` (`online`, `offline` ou `unknown` ; documenté dans le visualiseur d’API, pas vérifié sur un cluster).

## Limites

* Tant qu’un nœud du cluster est arrêté, les invités qui s’y trouvent ne peuvent pas être lus. DENIS ne les écarte que lorsque le cluster lui-même signale le nœud comme hors ligne et qu’exactement un invité lisible a l’adresse (4.10.1) ; le plan nomme le nœud. Quand aucun invité lisible n’a l’adresse, ou qu’un invité ne peut pas être lu pour une autre raison, il refuse.
* Une adresse par requête : IPv4 et IPv6 sont toutes deux acceptées pour les actions sur les hôtes et les flux.
* Le trafic entre deux invités sur le même pont n’est filtré que quand le pare-feu est activé pour les deux, et une règle sur l’un ne couvre pas l’autre.
* L’ancien isolement définit les options de l’invité pour tous ses périphériques réseau ; qu’un périphérique sans la case *Firewall* soit filtré est la décision de Proxmox, et DENIS ne le vérifie pas sur l’ancienne route.
* Un blocage de flux est une règle de pare-feu d’invité : il ne change pas ce que fait le pare-feu du nœud ou du datacenter.
* Terminer les sessions n’est pas disponible.

## Identifiants

Un jeton d’API Proxmox : l’*utilisateur du jeton* et l’*ID du jeton* (en clair) et le *Secret du jeton*, stocké uniquement dans le magasin de secrets chiffré (`nac.proxmox.token_secret`) et envoyé comme `Authorization: PVEAPIToken=user@realm!tokenid=secret`. Il n’est jamais écrit dans le registre, le journal d’audit ou une notification.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner et rien ne change pour elles : la même adresse d’invité (`node/qemu/ID`), les mêmes appels d’API dans le même ordre (lire les options, les écrire, les relire), la même ligne de registre avec les options telles qu’elles étaient. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Le test de connexion vérifie seulement que la configuration est complète : il n’existe aucune requête sans risque qui ne nomme pas un invité, la grappe n’est donc contactée pour la première fois que quand vous planifiez un blocage. Les enregistrements des nouvelles actions sont levés par la liste des actions. Ce qui a changé, c’est seulement qui écrit l’enregistrement : la ligne du registre est désormais écrite par l’orchestrateur d’application des mesures, qui applique aussi le plafond horaire et l’interrupteur d’urgence et marque la ligne avec l’instance du connecteur.

## Où il est branché (4.4)

Avec **Lire les machines virtuelles de cet hôte (lecture seule)** coché (coché pour un nouveau connecteur ; un connecteur créé avant la 4.4 reste désactivé tant que vous ne le cochez pas), DENIS lit les machines virtuelles et les conteneurs de la grappe et dessine chacun sous l’hôte (nœud) sur lequel il s’exécute, avec le pont de son périphérique réseau comme port. Seules des requêtes `GET` sont envoyées, avec les mêmes jeton, adresse et réglage de certificat que le reste de ce connecteur. Un jeton avec le rôle PVEAuditor sur `/` (lecture seule) suffit. Étiquettes de preuve :

* **documenté** (vérifié le 2026-11-02) : `GET /api2/json/cluster/resources?type=vm` et ses champs `node`, `vmid`, `name`, `status`, `type` (`qemu` ou `lxc`) et `template`, lus dans le client de schéma d’API généré (la page officielle de consultation de l’API était trop grande pour être lue en entier) ; l’enveloppe de réponse `{"data": ...}` et l’en-tête `PVEAPIToken=user@realm!tokenid=secret` (wiki Proxmox) ; la ligne de périphérique réseau `netN: virtio=AA:BB:CC:DD:EE:FF,bridge=vmbr0,tag=10` et le `ipconfigN: ip=10.1.2.3/24` de cloud-init (manuel Proxmox `qm.conf`).
* **meilleure estimation** (non vérifié sur une grappe) : la forme pour conteneur `netN: name=eth0,bridge=vmbr0,hwaddr=...,ip=...`, et le fait que `GET /api2/json/nodes/{node}/{qemu|lxc}/{vmid}/config` y répond à ce jeton.
* **vérifié** : rien pour l’instant. Aucune grappe Proxmox n’a répondu à ces appels pour DENIS.

Limites et ce qui est laissé de côté :

* Au plus 200 configurations d’invités sont lues en un passage, une requête à la fois, dans une limite de temps ; les invités en fonctionnement viennent d’abord. Si la liste est plus longue ou que la limite est atteinte, la lecture compte comme partielle : les invités non lus gardent ce qui avait été lu auparavant, et les notes du connecteur le disent.
* Les modèles sont ignorés. Un invité arrêté est listé d’après sa configuration et montré comme hors ligne.
* Une adresse n’est montrée que quand la configuration en contient une fixe (`ip=` d’un conteneur, `ipconfigN` de cloud-init). L’agent invité n’est pas interrogé (un appel de plus par invité, et sa réponse n’a pas été vérifiée). Le nom de la grappe n’est pas lu non plus.
* L’hôte n’a pas d’adresse matérielle connue, il apparaît donc comme un boîtier nommé d’après le nœud, sous le boîtier du connecteur.

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Nom de l’ensemble d’IP de quarantaine (facultatif)** : l’ensemble d’IP de la grappe que vous avez créé pour la quarantaine (Datacenter, Firewall, IPSet). DENIS y ajoute une adresse d’invité et l’en retire, et rien d’autre : ce que l’ensemble peut atteindre est décidé par vos propres règles de pare-feu qui l’utilisent. DENIS ne crée jamais l’ensemble et n’écrit jamais de règle d’autorisation. Laissez vide pour désactiver la quarantaine.
- **Autoriser DENIS à créer des règles de refus sur ce Proxmox** : désactivé par défaut. Une fois activé, DENIS peut créer une règle DROP par blocage de flux dans le pare-feu de l’invité qui détient une extrémité du flux, en premier dans les règles de cet invité, nommée denis-... et marquée DENIS managed, et la supprimer quand l’action se termine. Il ne crée jamais de règle d’autorisation. Il faut le pare-feu Proxmox activé pour le datacenter, le nœud, l’invité et ses périphériques réseau. Une mauvaise règle de refus peut couper du trafic.

## 4.5.0 : vérifications et levées

* **L’adresse de la grappe est enregistrée** dans l’enregistrement de l’action (`base_url`). Un invité que `/cluster/resources` ne
  liste pas n’a disparu que quand son propre état sur le nœud où il se trouvait répond « n’existe pas » (404, ou le HTTP 500 que Proxmox
  utilise pour cela alors que la liste d’invités propre de ce nœud répond et ne contient plus l’identifiant ; un 500 avec cette liste illisible ou
  contenant encore l’identifiant est un défaut, pas une suppression) ; un invité que le jeton ne peut plus
  voir (403), ou un invité derrière un connecteur pointé vers une autre adresse, garde la vérification *inconnue*, et la levée est
  refusée avec une phrase qui dit pourquoi.
* **Une levée trouve l’invité par son identifiant et une adresse matérielle enregistrée** : un périphérique réseau ajouté ou régénéré
  depuis ne fait plus échouer la levée à jamais ; le résultat le dit. Le plan et l’application gardent la vérification exacte.
* **La levée de l’isolement regarde d’abord.** Elle ne remet les anciennes options de pare-feu que tant que l’invité a
  encore l’isolement de DENIS (`enable=1`, `DROP`, `DROP`). Les options que quelqu’un a définies depuis sont laissées
  telles quelles et le résultat le dit ; DENIS ne désactive jamais le pare-feu d’un invité que quelqu’un a activé
  entre-temps. Depuis la 4.10.1, l’action reste ouverte tant que certaines sont encore telles que DENIS les a définies
  (ci-dessous).
* **Un périphérique réseau dont le pare-feu n’est pas coché** (ajouté ou modifié après un isolement) garde l’action active avec
  un avis : le trafic qui le traverse n’est pas filtré.
* **Une quarantaine d’un invité qui ne filtre rien** (pare-feu de l’invité ou du nœud désactivé, ou périphérique réseau
  sans la case cochée) est signalée dans le plan. L’entrée est créée et l’action est *non confirmée* tant que le pare-feu
  n’est pas activé.
* **La quarantaine par ensemble d’IP suit l’adresse.** L’entrée est l’adresse de l’invité au moment du blocage. Quand la
  configuration de l’invité ou l’agent montre qu’il ne détient plus cette adresse, l’action reste active avec un avis ;
  l’entrée peut désormais toucher une autre machine. Levez-la et remettez l’invité en quarantaine.

## 4.6.2 : options non définies, ensembles renommés et blocage à moitié

Documenté à partir du code ; un essai en laboratoire dira ce que signifie une politique d’entrée non définie sur un invité.

* Le plan enregistre quelles options de pare-feu l’invité n’avait pas définies ; la levée les remet comme non définies (le `delete`
  de l’API), jamais comme ACCEPT. Une ligne faite avant la 4.6.2 est restaurée comme auparavant.
* Un ensemble d’IP de quarantaine qui n’est pas listé sous son nom (renommé ou supprimé) est « impossible à dire » : la levée ne retire rien
  et l’action reste ouverte. Une liste d’ensembles d’IP ou une liste d’entrées qui n’est pas une liste est une erreur, jamais « aucun ensemble de ce nom ».
* Un blocage de flux avec une règle manquante, désactivée, modifiée ou repoussée plus bas alors qu’une autre des règles de DENIS est encore là, et un
  isolement avec une politique DROP restante alors que le pare-feu est activé, ou avec ses politiques DROP conservées alors que le pare-feu de l’invité
  a été désactivé (elles agissent de nouveau une fois qu’il est activé), sont des écarts, jamais « disparu ».
* Quand DENIS ne peut pas lire son propre registre des actions, les vérifications « déjà détenu » refusent.

## 4.10.1 : règles propres de l’invité, et options modifiées plus tard

Documenté d’après le code ; pas essayé sur un vrai cluster.

* **Un invité avec ses propres règles de pare-feu activées qui laissent passer du trafic ne peut pas être isolé.**
  Proxmox applique une règle avant la politique, une règle `ACCEPT` ou un groupe de sécurité continuerait donc à
  laisser passer du trafic à travers l’isolement. Le plan est refusé, liste les règles et ne modifie rien sur
  l’invité. Désactivez les règles dans Proxmox et planifiez de nouveau.
* **La vérification demande si le blocage fonctionne, pas seulement si les réglages de DENIS sont là.** Un isolement
  ou un blocage de flux est un écart quand le pare-feu a été désactivé pour le centre de données, le nœud (les deux aussi pour une quarantaine), l’invité
  (blocage de flux) ou une carte réseau, et un isolement aussi quand une règle qui laisse passer du trafic a été
  ajoutée depuis.
* **Quelqu’un n’a modifié que certaines des options définies par DENIS** (*Firewall*, *Input Policy*, *Output
  Policy*), par exemple a désactivé le pare-feu de l’invité et laissé les deux politiques `DROP`. La levée les laisse
  toutes, nomme celles qui sont encore telles que DENIS les a définies, et l’action reste ouverte ; la vérification
  régulière le signale comme un écart. Réglez les options comme vous le voulez dans Proxmox VE et levez de nouveau
  l’action : elle se ferme quand il ne reste rien de ce que DENIS a défini. Quand ce qui reste est ce que vous voulez,
  choisissez *Résolu à la main…* et confirmez que vous le reprenez ([Application des mesures](../enforcement.md)).
* **Quelqu’un les a toutes modifiées** : les options sont les siennes, la levée les laisse, le dit et ferme, comme
  avant.

<!-- source-sha256: e14c9d7e0da4f018a6fdb9d4f0937bea1d986e4b1fa63021ea1a125ff2168de7 -->
