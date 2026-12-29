# Application des mesures : Microsoft Hyper-V

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../../docs/nac/hyperv.md) fait foi.*

État : **Expérimental.** Tout ce qui suit a été construit à partir de la référence PowerShell d’Hyper-V et du format sur le fil WS-Management, et vérifié contre un faux serveur WinRM dans les propres tests de DENIS, qui interprète les scripts que DENIS envoie. Cela n’a jamais été exécuté contre un vrai hôte Hyper-V. Rien ici n’est listé comme validé sur du matériel.

Usage en laboratoire : l’isolement de VM (le blocage qui existait avant la 4.1) n’est autorisé que tant qu’un administrateur a activé *Autoriser les connecteurs expérimentaux (usage en laboratoire)* sous *Réglages → Politique de réponse*. Les actions nouvelles en 4.1 (blocage de flux, VLAN de quarantaine, déconnexion) exigent en plus *Autoriser les actions expérimentales (usage en laboratoire)*. La levée d’une action et le retrait de ce que DENIS a créé fonctionnent toujours.

En plus des refus propres au connecteur, toute action passant par lui est refusée pour une adresse de boucle locale, non spécifiée, de diffusion ou de multidiffusion, pour DENIS lui-même et pour la passerelle, pour les adresses de la liste des protégés de ce connecteur, pour une VM qui détient une telle adresse, pour l’adresse propre de l’hôte Hyper-V, pour une VM de la liste **Ne jamais mettre en quarantaine ces noms de VM** (par nom ou par identifiant) et pour une adresse figurant dans une alerte `arp_conflict` ouverte (sauf si l’administrateur coche une case pour l’accepter), avant que quoi que ce soit soit envoyé. La levée n’est jamais refusée pour ces raisons.

## Ce que DENIS peut faire sur un hôte Hyper-V

L’ancienne route nomme une VM par son **nom**. Les nouvelles actions nomment un appareil par son **adresse** (la VM qui la possède est trouvée) ou, pour les actions sur une carte réseau virtuelle, par l’**identifiant** de la VM et le nom de la carte sous la forme `<VM id>/<adapter name>`. Chaque écriture sur le nouveau chemin désigne la VM par son identifiant (`Get-VM -Id`), jamais par son nom.

| Action | Ce que DENIS écrit | Ce qu’il ne fait pas |
|---|---|---|
| **Bloquer l’appareil** (isoler la VM) | Deux ACL de port avec `Add-VMNetworkAdapterAcl` : refuser tout IPv4 (`0.0.0.0/0`) et refuser tout IPv6 (`::/0`), dans les deux sens. Retirées avec `Remove-VMNetworkAdapterAcl` en utilisant exactement ces paramètres. | Il ne modifie ni ne réordonne aucune autre ACL : les ACL que la VM avait auparavant sont intactes et sont ce qui reste quand l’action se termine. |
| **Quarantaine** (VLAN d’accès) | Une carte réseau virtuelle est placée dans le **VLAN de quarantaine que vous avez construit** : `Set-VMNetworkAdapterVlan -Access -VlanId <n>`. Le mode antérieur de la carte (non étiqueté ou accès, et son identifiant de VLAN) est enregistré et rétabli à l’identique. | Il ne crée jamais de VLAN, d’étendue DHCP, de passerelle ou d’ACL, et **n’écrit jamais d’ACL d’autorisation**. Ce que le VLAN peut atteindre est décidé par votre propre réseau. Un appareil avec une adresse statique perd sa connexion jusqu’à la restauration du VLAN. |
| **Bloquer un flux** (ACL de refus) | Une ACL étendue par sens avec `Add-VMNetworkAdapterExtendedAcl`, action `Deny`, sur la VM qui possède une extrémité du flux : une adresse locale et une adresse distante, un protocole et un port, un poids de la bande réservée par DENIS, sans état. Relue. | Uniquement avec l’interrupteur par instance *Autoriser DENIS à créer des règles de refus sur cet hôte Hyper-V*. Refus uniquement : aucun chemin du code ne construit d’ACL d’autorisation. Jamais `any`, jamais un réseau, jamais un nom. Une ACL n’a ni nom ni commentaire, la marque de propriétaire est donc le poids et les champs exacts (voir ci-dessous). |
| **Désactiver le port** (déconnexion) | `Disconnect-VMNetworkAdapter` pour une carte réseau virtuelle. Le nom du commutateur précédent est enregistré ; `Connect-VMNetworkAdapter -SwitchName` la rétablit. | Uniquement une carte réseau virtuelle d’une VM : jamais une interface réseau de l’hôte et jamais une carte du système d’exploitation de gestion. Il ne touche pas aux réglages de VLAN ou d’ACL de la carte. |
| Terminer les sessions | Pas disponible : Hyper-V n’a aucun appel que DENIS puisse utiliser pour mettre fin aux sessions d’une VM. | |

## Le poids de l’ACL de flux est sa marque de propriétaire

Une ACL étendue n’a ni nom ni commentaire, DENIS ne peut donc pas y écrire sa marque de propriétaire. DENIS **réserve donc les poids de 60000 à 64999** : l’ACL qu’il crée pour la ligne de registre `n` a le poids `60000 + (n mod 5000)`. Il identifie l’ACL par ses **champs exacts** (sens, action, adresse locale et distante, protocole, port local et distant, poids), la relit et ne la retire que par ces champs exacts. Une ACL à vous n’est jamais touchée.

* Une VM qui détient déjà une ACL avec un poids de 60000 à 64999 qu’aucune action DENIS active n’explique est refusée (*« Those weights are reserved for DENIS »*). Donnez à vos propres ACL un autre poids.
* Une VM qui détient sa propre ACL avec un poids de 65000 ou plus est aussi refusée : Hyper-V peut l’évaluer avant l’ACL de refus de DENIS **[verify]**. Gardez vos propres ACL en dessous de 60000.
* Une ACL de refus dans la bande qu’aucune action active n’explique est un **orphelin** quand les propres enregistrements de DENIS, y compris ceux qui sont terminés, montrent qu’un blocage de flux l’a créée sur cette VM entre ces deux extrémités (4.10.1) : la tâche de réconciliation la liste, et un administrateur peut la retirer, par ses champs exacts. Une ACL de la bande qu’aucun enregistrement n’explique (après la perte d’un enregistrement, ou une ACL à laquelle un administrateur a donné un tel poids) n’est ni listée ni retirée : retirez-la dans Hyper-V.
* Un appareil qui stocke la nouvelle ACL avec un autre poids que celui envoyé par DENIS est détecté par la relecture : l’action échoue et DENIS retire l’ACL par les champs que l’appareil a montrés.
* **Ne laissez qu’une seule installation DENIS gérer un hôte Hyper-V.** La plage et les numéros sont les mêmes dans chaque installation, un second DENIS refuse donc une VM qui porte des ACL du premier.

## Comment une VM est trouvée

Le chemin d’action nomme un appareil par son adresse IP (et son adresse matérielle quand la requête en a une). DENIS lit `Get-VM | Get-VMNetworkAdapter` et n’agit que quand **exactement une** VM possède l’adresse :

* aucune VM ne l’a : refusé. Les adresses viennent des services d’intégration d’une VM en cours d’exécution, une VM éteinte, ou sans services d’intégration, n’en a donc aucune **[verify]** ; l’adresse matérielle est toujours connue ;
* plus d’une VM l’a : refusé, DENIS n’agit sur aucune ;
* l’adresse et l’adresse matérielle appartiennent à des VM différentes : refusé ;
* plus de 2000 cartes réseau : refusé (trop pour chercher par adresse).

Une VM qui détient une adresse de DENIS lui-même, de la passerelle, d’un serveur DNS ou d’annuaire ou d’un réseau protégé, ou l’adresse propre de l’hôte Hyper-V, n’est jamais visée, quelle que soit celle de ses adresses qui a été nommée.

**Identité.** Chaque écriture nomme la VM par son identifiant. Avant une levée, DENIS vérifie que la VM derrière l’identifiant a toujours les adresses matérielles qu’elle avait quand l’action a été planifiée : si l’identifiant appartient désormais à une autre machine, DENIS n’y touche pas, et la levée reste ouverte et bruyante. Une VM qui n’existe plus n’a plus rien à restaurer, et la levée le dit. Un renommage n’a pas d’importance.

**Migration à chaud et clusters.** Un connecteur atteint un hôte. Une VM qui a migré vers un autre hôte, ou nœud de cluster, n’est pas trouvée par identifiant sur cet hôte : l’action est refusée, et une levée d’une action dont la VM a disparu de cet hôte n’a rien à restaurer et se clôt. Pour un cluster de basculement, ajoutez un connecteur par hôte et mettez les VM qui migrent sur la liste des protégés ou acceptez les refus.

## Configuration

1. **WinRM.** Activez WinRM sur l’hôte Hyper-V, en **HTTPS** (port 5986). **DENIS ne parle que l’authentification Basic de WinRM**, ni NTLM ni Kerberos : activez-la sur l’hôte (`Set-Item WSMan:\localhost\Service\Auth\Basic $true`). HTTP (5985) ne fonctionne que si l’hôte a activé séparément `AllowUnencrypted`, ce qui enverrait le mot de passe en clair à chaque action : ne le faites pas. Kerberos et NTLM sont la bonne réponse à long terme et constituent une limite connue de ce connecteur.
2. **Un compte Windows pour DENIS** qui peut gérer les cartes réseau de VM : un membre de Hyper-V Administrators, ou un compte délégué plus restreint qui peut lire les VM et leurs cartes réseau et écrire leurs ACL de port, ACL étendues, réglages de VLAN et connexions (`Get-VM`, `Get-VMNetworkAdapter*`, `Add/Remove-VMNetworkAdapterAcl`, `Add/Remove-VMNetworkAdapterExtendedAcl`, `Set-VMNetworkAdapterVlan`, `Disconnect/Connect-VMNetworkAdapter`). Avec l’authentification Basic, ce doit être un compte **local** de l’hôte, ou un compte de domaine que l’hôte accepte en Basic **[verify]**.
3. **Réglages du connecteur** sous *Réseau → Équipements* → **Microsoft Hyper-V** → **Ajouter** : l’**Hôte WinRM**, le **Port**, le **nom d’utilisateur** (par exemple `Administrator`), le **Mot de passe**, **utiliser HTTPS** ou non, **vérifier le certificat TLS** ou non (un certificat d’écouteur WinRM auto-signé est le cas courant : collez-le en PEM dans *Certificat épinglé* et laissez la vérification cochée), et *Ne jamais mettre en quarantaine ces noms de VM* : les noms tels que Hyper-V les montre, ou les identifiants de VM. **Mettez sur cette liste la VM dans laquelle DENIS lui-même s’exécute, ainsi que toute VM routeur ou pare-feu.**
4. **VLAN de quarantaine (facultatif).** Construisez le VLAN vous-même, avec son étendue DHCP, sa passerelle et ses ACL : autorisez ce dont une VM en quarantaine a besoin (DHCP, DNS, NTP, un serveur de remédiation) et refusez le reste. DENIS n’en crée rien. Saisissez son identifiant (1 à 4094) dans *Identifiant du VLAN de quarantaine*. Laissez vide pour désactiver la quarantaine. Le commutateur virtuel doit porter ce VLAN sur son port externe.
5. **Blocages de flux :** cochez *Autoriser DENIS à créer des règles de refus sur cet hôte Hyper-V* uniquement si vous acceptez que DENIS écrive des ACL sur vos VM. C’est désactivé par défaut, et DENIS ne créera aucune ACL tant que c’est désactivé ; une ACL créée auparavant est quand même retirée à la levée de son action. Le modifier demande votre mot de passe. Une mauvaise ACL de refus peut couper du trafic.

## Les refus qui protègent la VM et l’hôte

* La quarantaine et la déconnexion refusent une carte qui n’est **pas connectée** à un commutateur (il n’y a rien à faire), une quarantaine refuse une carte qui est un **trunk** ou utilise un **VLAN privé** (elle appartient à une VM qui transporte plusieurs réseaux), ainsi qu’une carte déjà dans le VLAN de quarantaine.
* Une levée ne déplace jamais un VLAN ou un commutateur que quelqu’un d’autre a modifié : si la carte n’est pas dans l’état dans lequel DENIS l’a laissée (un troisième VLAN, un autre commutateur), la modification de DENIS n’est plus là. DENIS laisse la carte telle quelle, le dit et clôt l’action. Si quelqu’un l’a déjà remise, la levée ne fait que clore l’enregistrement. Une carte qui a encore le VLAN de DENIS mais se trouve maintenant sur un autre commutateur virtuel est elle aussi laissée telle quelle, et la levée est refusée et le dit (4.10.1) : le VLAN antérieur appartient au commutateur antérieur. Un commutateur seulement renommé est reconnu par son id, et le VLAN est remis ; pour une quarantaine posée avant la 4.10.1, ou quand l’hôte n’indique pas l’id, seul le nom est comparé.
* Une seule action DENIS détient une carte réseau virtuelle à la fois.

## Ce qui est vérifié

Uniquement contre le faux serveur WinRM de `src/nac_hyperv/connector/tests.rs` (les enveloppes SOAP sont réelles, le PowerShell est interprété) : trouver la VM (une adresse, une adresse matérielle, l’ambiguïté, la discordance, une liste illisible), l’ancien isolement avec les mêmes cmdlets qu’avant, l’isolement adressé par identifiant, le VLAN et la déconnexion avec restauration exacte (non étiqueté, accès), l’ACL étendue (création, identification par champs exacts, retrait, les deux sens, deux VM), la bande de poids et la liste des orphelins, les refus liés à l’activation volontaire et au laboratoire, les réponses perdues et abandonnées (une commande qui n’atteint jamais son état terminé est *non confirmée* et peut toujours être levée), une cmdlet refusée (compensée, rien de laissé derrière, ou *partiellement appliquée* et toujours levable), une VM qui a été remplacée ou a disparu, un VLAN ou un commutateur que quelqu’un d’autre a modifié, les orphelins, l’expiration, et le fait que le mot de passe n’apparaît jamais dans le registre ou le journal d’audit.

Comportements qui sont des faits du fournisseur non prouvés (marqués **[verify]** dans le code) :

* `Get-VM -Id '<guid>' | Add-VMNetworkAdapterAcl ...` (la VM issue du pipeline) se comporte comme `-VMName`, et sans carte nommée les ACL s’appliquent à chaque carte réseau de la VM. (L’ancien module supposait une carte par VM.)
* `Get-VMNetworkAdapter` indique `VMId`, `VMName`, `Name`, `Id`, `MacAddress`, `SwitchName`, `SwitchId` (meilleure estimation : le même id après le changement de nom du commutateur), `Connected` et `IPAddresses` ; `IPAddresses` n’est renseigné que pour une VM en cours d’exécution avec les services d’intégration.
* `Add-VMNetworkAdapterExtendedAcl` accepte `-Action Deny -Direction Inbound|Outbound -LocalIPAddress -RemoteIPAddress -Protocol -LocalPort -RemotePort -Weight -Stateful`, et `Remove-VMNetworkAdapterExtendedAcl` avec les mêmes paramètres retire exactement cette ACL. L’ACL au **poids le plus élevé est évaluée en premier**. `Get-VMNetworkAdapterExtendedAcl` restitue les champs, en écrivant « any » comme `*` ou en le laissant vide.
* `Set-VMNetworkAdapterVlan -Access -VlanId` et `-Untagged` remettent une carte comme elle était ; `Get-VMNetworkAdapterVlan` indique `OperationMode`, `AccessVlanId`, `NativeVlanId` et la liste autorisée.
* `Disconnect-VMNetworkAdapter` conserve les réglages de VLAN et d’ACL de la carte, et `Connect-VMNetworkAdapter -SwitchName` la reconnecte.
* Une nouvelle ACL ou un nouveau VLAN arrête le nouveau trafic de la carte. **Le fait qu’une ACL coupe une connexion déjà ouverte n’est pas vérifié.** On s’attend à ce que l’ACL rejette le paquet suivant que l’une ou l’autre des parties envoie, parce que le commutateur voit chaque paquet du port et qu’une ACL simple n’a pas d’exception « autoriser les établies », mais cela n’a pas été essayé, et cela peut différer selon la version de Windows Server et les autres extensions de commutateur de l’hôte. La relecture confirme ce que les cmdlets indiquent ; rien ne confirme que l’état de filtrage compilé du commutateur a rattrapé.
* Une commande toujours en cours après cinq courtes interrogations est un résultat inconnu, jamais un échec : elle peut encore se terminer sur l’hôte.

## Limites

* Un hôte par connecteur ; une VM qui a migré est refusée.
* IPv4 et IPv6 sont tous deux acceptés pour les actions sur les hôtes et les flux.
* Le trafic entre deux VM du même commutateur d’hôte est filtré par une ACL sur la VM qui possède l’extrémité ; DENIS met une ACL sur chaque extrémité qui est une VM de cet hôte.
* L’ancien isolement s’applique à la VM dans son ensemble ; la quarantaine et la déconnexion à une seule carte.
* Terminer les sessions n’est pas disponible.

## Identifiants

Le mot de passe WinRM n’est stocké que dans le magasin de secrets chiffré (`nac.hyperv.password`) et envoyé comme identifiant HTTP Basic de la requête WinRM. Il n’est jamais écrit dans le registre, le journal d’audit ou une notification.

## Instances existantes

Les instances des versions antérieures continuent de fonctionner : le même nom de VM comme cible et les mêmes cmdlets (lire la liste d’ACL, ajouter les deux entrées dans un script, la relire). Depuis la 4.6.2, l’ancienne route résout le nom en la seule VM qui l’a (deux VM avec un même nom sont refusées), enregistre l’identifiant de cette VM avec le blocage, et adresse les écritures, la relecture et la levée par cet identifiant (`Get-VM -Id`) : une VM renommée plus tard, ou une autre VM à qui l’on a donné son ancien nom, ne fait pas atteindre une autre machine à la levée. Un blocage enregistré avant la 4.6.2 n’a pas d’identifiant ; sa levée passe par le nom et est refusée tant que deux VM ont ce nom. L’ancienne requête *Bloquer…* a été retirée en 4.7.0 et l’ancienne *Débloquer* en 4.9.0 (les deux répondent `410 retired`) : DENIS ne lève plus un blocage qu’elles ont fait ; levez-le sur l’appareil, puis fermez l’enregistrement avec *Résolu à la main…* ([Application des mesures](../enforcement.md)). Le test de connexion vérifie seulement que la configuration est complète : il n’existe aucune requête WinRM inoffensive qui ne nomme pas de VM, l’hôte n’est donc contacté pour la première fois que lorsque vous planifiez un blocage. Les enregistrements des nouvelles actions sont levés par la liste des actions. Seul change qui écrit l’enregistrement : la ligne de registre est désormais écrite par l’orchestrateur d’application, qui applique aussi la limite horaire et l’interrupteur d’urgence et marque la ligne de l’instance du connecteur.

## Où il est branché (4.4)

Avec **Lire les machines virtuelles de cet hôte (lecture seule)** coché (coché pour un nouveau connecteur ; un connecteur créé avant la 4.4 reste désactivé tant que vous ne le cochez pas), DENIS exécute une seule commande PowerShell fixe et en lecture seule par le canal WinRM propre à ce connecteur (mêmes hôte, utilisateur, mot de passe, règle HTTPS et politique sortante) et dessine chaque machine virtuelle sous l’hôte, avec le commutateur virtuel de chaque carte réseau comme port et son VLAN quand c’est un unique VLAN d’accès. La commande ne contient aucune cmdlet qui écrit et aucun texte provenant d’un utilisateur ou d’un appareil. Un compte qui peut exécuter `Get-VM` et `Get-VMNetworkAdapter` (le groupe Hyper-V Administrators, ou un droit de lecture délégué) suffit. Étiquettes de preuve :

* **documenté** (vérifié le 2026-11-02, Microsoft Learn, Get-VMNetworkAdapter) : le pipeline `Get-VM | Get-VMNetworkAdapter` (la VM est acceptée depuis le pipeline) et `ConvertTo-Json`.
* **meilleure estimation** (la page Learn ne liste pas les propriétés de sortie ; les scripts antérieurs du connecteur s’appuient sur les mêmes noms) : `VMId`, `VMName`, `Name`, `MacAddress` sous forme de 12 chiffres hexadécimaux sans séparateurs, `SwitchName`, `Connected`, `IPAddresses`, `VlanSetting.OperationMode` et `VlanSetting.AccessVlanId`, et le `State` de la VM. Le fait que `ConvertTo-Json` écrit un objet, et non un tableau, pour un seul élément : la commande enveloppe la liste dans un objet et l’analyseur accepte les deux.
* **vérifié** : rien pour l’instant. Aucun hôte Hyper-V n’a répondu à cette commande pour DENIS.

Limites et ce qui est laissé de côté :

* Au plus 2000 cartes, une réponse d’au plus 8 Mo, chaque texte coupé. Lu toutes les 5 minutes. Une liste plus longue rend la lecture partielle (ce qui n’a pas été lu garde ce qui a été lu auparavant).
* Uniquement l’hôte auquel ce connecteur parle : une VM sur un autre nœud de cluster n’est pas vue, et le cluster n’est pas lu.
* Une adresse n’est affichée que pour une VM en cours d’exécution avec les services d’intégration, et seulement une adresse IPv4 qui n’est pas lien-local ; une VM sans services d’intégration n’en montre aucune. Une carte qui n’a pas encore d’adresse matérielle (dynamique, VM jamais démarrée) est laissée de côté.
* Une carte trunk, en VLAN privé ou non étiquetée ne montre aucun VLAN. Les cartes propres au système d’exploitation de gestion ne sont pas lues.
* L’hôte n’a pas d’adresse matérielle connue ; il apparaît comme une boîte portant le nom de l’hôte (`COMPUTERNAME`).

## Détails de la console

La console affiche une courte ligne sous chaque champ et une courte note derrière son (i). L’explication complète de chaque champ est ici.

- **Ne jamais mettre en quarantaine ces noms de VM** : les noms de VM tels que Hyper-V les montre, ou les identifiants de VM. Mettez sur cette liste la VM dans laquelle DENIS lui-même s’exécute, ainsi que toute VM routeur ou pare-feu.
- **Identifiant du VLAN de quarantaine (facultatif)** : le VLAN que vous avez construit pour la quarantaine (1 à 4094), avec ses propres DHCP, passerelle et ACL. DENIS y déplace une carte réseau virtuelle et l’en retire, et rien d’autre : ce que le VLAN peut atteindre est décidé par votre propre réseau. DENIS ne crée jamais d’ACL d’autorisation. Laissez vide pour désactiver la quarantaine.
- **Autoriser DENIS à créer des règles de refus sur cet hôte Hyper-V** : désactivé par défaut. Une fois activé, DENIS peut créer une ACL de refus par blocage de flux sur la VM qui possède une extrémité du flux, avec un poids de 60000 à 64999 que DENIS réserve, et la supprimer quand l’action se termine. Il ne crée jamais d’ACL d’autorisation. Une mauvaise ACL de refus peut couper du trafic.

## 4.5.0 : vérifications et levées

* **L’hôte est enregistré** dans l’enregistrement de l’action (`host`). Une VM qui n’est plus sur l’hôte n’a disparu que quand le
  connecteur pointe toujours vers cet hôte et que l’hôte n’est pas un nœud de cluster de basculement en cours d’exécution (`ClusSvc`). Sur un nœud
  de cluster, la VM a pu migrer vers un autre nœud avec les ACL ou le VLAN de DENIS, la vérification reste donc *Inconnu* et la
  levée est refusée avec une phrase : levez-la sur le nœud où elle s’exécute maintenant, puis résolvez l’action à la main.
* **Une levée trouve la VM par son identifiant et une adresse matérielle enregistrée.** Une carte ajoutée à une VM en quarantaine, ou une
  adresse dynamique qui a changé, ne fait plus échouer la levée pour toujours ; le résultat dit que les cartes ont changé.
  Une VM dont l’identifiant appartient désormais à une machine qui ne partage aucune des adresses enregistrées n’est toujours jamais touchée. Le plan
  et l’application gardent la vérification exacte.
* **Une carte ajoutée après un isolement** (les entrées de refus ont été ajoutées par carte existant alors) garde l’action
  active avec un avis.
* **Un VLAN que quelqu’un d’autre a modifié** après que DENIS l’a défini : la levée le laisse, le dit et clôt l’action (auparavant, elle
  refusait indéfiniment). Le VLAN de DENIS n’y est plus.
* **WinRM sur un hôte occupé.** DENIS demande à l’hôte de répondre à chaque interrogation en 15 secondes (`OperationTimeout`) ; un hôte qui
  exécute encore la commande répond par une erreur de délai, et DENIS redemande pendant jusqu’à une minute au total. Un hôte
  occupé ne paraît plus injoignable. Une écriture qui épuise cette minute est laissée se terminer sur l’hôte (son shell n’est
  pas terminé) ; une lecture qui l’épuise est terminée.

## 4.6.2 : la liste d’ACL de port, la moitié d’un blocage et le registre des actions

Documenté à partir du code ; un passage en laboratoire sur l’hôte établira ce que `ConvertTo-Json` imprime pour les deux champs.

* La liste d’ACL de port est lue avec ses deux champs d’énumération convertis en texte, et une réponse que DENIS ne peut pas lire est une erreur, jamais « aucune
  entrée » : la levée ne retire alors rien et le dit, et la vérification régulière est « impossible à dire ».
* La moitié d’un isolement (une des deux entrées de refus) ou d’un blocage de flux est un écart, jamais « disparu ».
* Quand DENIS ne peut pas lire son propre registre des actions, les vérifications « déjà détenu » refusent et la liste des orphelins échoue au lieu de
  désigner chaque ACL DENIS comme orpheline.

## 4.10.1 : réponses perdues, plusieurs cartes

Documenté d’après le code ; pas essayé sur un hôte Hyper-V.

* Une réponse qui arrive en plusieurs parties est décodée partie par partie. Une réponse qui ne peut pas être décodée,
  une commande qui se termine sans code de sortie et un hôte qui ne liste aucune VM sont « impossible à dire », jamais
  « disparu » ni « refusé ».
* Un blocage qui a échoué après que la première de plusieurs cartes a pris l’entrée est *Non confirmé* et peut être
  levé ; avant, il était enregistré comme refusé.
* Une levée retire chaque entrée qu’elle peut et nomme celle qu’elle n’a pas pu retirer.
* Une quarantaine ou une déconnexion dont la carte a été retirée de la VM peut être levée : il n’y a rien à remettre.
  Tant qu’une autre carte de la VM est déconnectée ou dans le VLAN de quarantaine, DENIS ne peut pas dire si c’est la
  même, et l’action reste ouverte pour une personne.
* L’isolement est jugé carte par carte : une carte sur laquelle le blocage a été fait et qui a perdu ses entrées est
  un écart, car la VM peut communiquer par elle. La levée retire les entrées des cartes qui les ont. Cela demande
  l’identifiant de la carte dans la réponse à la lecture des ACL de port (meilleure estimation pour un hôte réel) ;
  sans lui, et pour les actions faites avant la 4.10.1, la VM est jugée dans son ensemble.

### Entrées de refus que DENIS n’a pas créées (4.10.1)

Une ACL de port n’a ni nom ni commentaire, une entrée à vous qui refuse tout le trafic ressemble donc exactement à
celle de DENIS. DENIS se fonde sur son propre enregistrement et sur la carte, et ne retire que ce dont il peut montrer
que c’est le sien. Documenté d’après le code ; pas essayé sur un hôte Hyper-V.

* **Avant le blocage**, DENIS relit les entrées. Si la VM a reçu une telle entrée, ou une autre carte réseau, depuis
  le plan, le blocage est refusé et rien n’est modifié. Un blocage de flux est refusé de la même façon quand une ACL
  avec son poids et ses champs est déjà là.
* **L’étape de chaque entrée est dans l’enregistrement**, y compris le fait qu’elle a été vue disparue après son
  retrait. Si l’autre entrée n’a pas pu être retirée et que vous créez entre-temps une entrée à vous, l’essai suivant
  laisse la vôtre.
* **Une entrée sur une carte ajoutée après le blocage** est à vous : la levée la laisse, ne l’attend pas, et dit que
  la VM peut encore être coupée.
* **Quand DENIS ne peut pas le dire**, il ne retire rien de cette entrée et l’action reste ouverte : l’enregistrement
  ne montre pas que DENIS l’a envoyée, une carte la liste deux fois, ou la carte sur laquelle le blocage a été fait
  n’est plus là et une carte inconnue l’a. Vérifiez les ACL de port de la VM, puis fermez l’action avec *Résolu à la
  main*.
* Un cas ne peut pas être distingué : vous retirez à la main l’entrée de DENIS et créez la même sur la même carte
  pendant que le blocage est en vigueur. La levée la retire. Levez d’abord l’action, puis créez votre propre entrée.

### Deux machines virtuelles avec un même nom (4.10.1)

* DENIS n’autorise qu’un blocage avec entrées d’accès par machine virtuelle à la fois, car un second mélangerait ses
  données d’annulation. Il distingue désormais les machines par leur identifiant. Avant, le nom seul suffisait : un
  blocage de `WEB01` sur un hôte faisait refuser le blocage d’une autre `WEB01` sur un autre hôte.
* L’identifiant est aussi comparé entre hôtes : une machine virtuelle passée sur un autre hôte par migration à chaud
  reste la même. Une copie importée avec l’identifiant de l’originale compte comme l’originale, et est refusée tant
  que l’originale est bloquée.
* **Actions faites avant.** Rien n’est converti. Toute action faite dans la boîte de réponse depuis la 4.1, et avec
  l’ancien bouton de blocage depuis la 4.6.2, a déjà l’identifiant. Une action de l’ancien bouton d’avant la 4.6.2 n’a
  que le nom : elle compte pour l’hôte sur lequel elle a été faite, et pour un autre connecteur seulement quand son
  propre connecteur n’est plus connu (DENIS ne peut alors pas le dire et refuse le second blocage). Levez cette action
  pour continuer.

<!-- source-sha256: 28b345e52ec33ec19d452bb2220b73379cafbd9d6800ea26ecefa0f55e5f59b7 -->
