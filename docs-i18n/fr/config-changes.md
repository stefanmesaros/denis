# Modifications de configuration (quand la configuration d’un commutateur a changé)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/config-changes.md) fait foi.*

**Expérimental** (4.6.0, désactivé tant que vous ne l’activez pas pour un commutateur). Pour un commutateur Cisco que DENIS lit déjà en SNMP, et en partie pour cinq pare-feu et contrôleurs (ci-dessous), DENIS peut vous dire **que** la configuration a changé, **quand**, et, pour un commutateur Cisco, **si la configuration en cours a été enregistrée**. Il ne vous dit **pas** ce qui a changé ni qui l’a changé, et il ne stocke aucune configuration. La partie Cisco n’a été testée que contre un faux commutateur sur 127.0.0.1 : **elle n’a pas encore été exécutée contre un vrai commutateur.** Les parties pare-feu et contrôleurs reposent sur des mesures dans le laboratoire du propriétaire (nommées dans chaque section).

Le degré de certitude de chaque affirmation de cette page :

* **documenté** : un texte de MIB ou un document du fournisseur le dit (nommé) ;
* **confirmé** : lu dans le code source de DENIS, vérifié par les tests de DENIS sur 127.0.0.1, ou vu sur du matériel réel (la date et l’appareil sont alors indiqués) ;
* **meilleure estimation** : ni l’un ni l’autre ; cela reste à vérifier sur du matériel réel.

## Ce qu’il fait et ce qu’il ne fait pas

* **Niveau 1 : que cela a changé, pas quoi.** La console dit, sur chaque vue, « DENIS peut dire quand la configuration
  a changé, pas ce qui a changé. » (confirmé). Récupérer les configurations sur un appareil et montrer la différence
  entre deux d’entre elles (niveau 2) **n’est pas développé**. À partir de la 4.11.0, vous pouvez conserver un fichier
  que vous avez enregistré vous-même : [Fichiers de configuration](config-files.md).
* **Aucun texte de configuration, aucune commande, aucun nom d’utilisateur.** Rien de ce que l’appareil envoie au-delà de quelques horodatages n’est stocké. La table d’historique Cisco, qui nomme aussi l’utilisateur d’une modification, n’est pas lue, parce qu’un nom d’utilisateur est une donnée personnelle (confirmé : un événement ne contient que des nombres d’horodatage bruts et un indicateur disant si DENIS lui-même a modifié un port sur ce commutateur pendant ce temps).
* **Lecture seule.** DENIS envoie des requêtes `GET` avec l’identifiant de lecture du commutateur, comme pour l’état des ports. Rien n’est écrit sur le commutateur (confirmé).
* **Cisco uniquement parmi les commutateurs dans la 4.6.0.** Les horodatages ne sont demandés qu’à un commutateur que DENIS reconnaît comme Cisco. Une autre marque affiche « non pris en charge » et rien n’est affirmé (confirmé). Un FortiGate n’est surveillé **qu’en partie**, voir [FortiGate : une surveillance partielle](#fortigate--une-surveillance-partielle) ; un pare-feu Palo Alto par ses commits, voir [Palo Alto : les commits et les modifications qui en attendent un](#palo-alto--les-commits-et-les-modifications-qui-en-attendent-un) ; un routeur MikroTik par son propre historique, voir [MikroTik : l’historique des modifications du routeur](#mikrotik--lhistorique-des-modifications-du-routeur) ; un contrôleur UniFi **en partie**, par ce qu’il pousse à ses appareils, voir [UniFi : la configuration poussée vers un appareil](#unifi--la-configuration-poussée-vers-un-appareil) ; un contrôleur Omada par le journal d’audit de son site, voir [Omada : le journal d’audit du site](#omada--le-journal-daudit-du-site).
* **Pas d’alerte, pas d’incident, pas d’action.** Une modification est une notification (la cloche et vos canaux), jamais une alerte de sécurité, et aucune règle, réponse ni Autopilot n’en découle (confirmé). Dire si une modification était légitime revient à une personne.
* **Par commutateur, désactivé par défaut.** Un commutateur présent avant la mise à jour est « non déterminé » et n’est pas interrogé tant qu’un administrateur de l’installation entière ne l’active pas (confirmé).

## Comment cela fonctionne

Chaque lecture d’un commutateur sous surveillance (la planification normale, ou *Lire maintenant*) demande aussi au commutateur quatre valeurs de CISCO-CONFIG-MAN-MIB et sa propre durée de fonctionnement en une seule requête (documenté : la MIB les nomme ; qu’un modèle Catalyst donné y réponde est une meilleure estimation) :

| Valeur | Signification (documentée) |
|---|---|
| `ccmHistoryRunningLastChanged` (`1.3.6.1.4.1.9.9.43.1.1.1.0`) | la durée de fonctionnement du commutateur quand sa configuration en cours a changé pour la dernière fois |
| `ccmHistoryRunningLastSaved` (`...43.1.1.2.0`) | quand la configuration en cours a été copiée pour la dernière fois quelque part (pas seulement vers la configuration de démarrage) |
| `ccmHistoryStartupLastChanged` (`...43.1.1.3.0`) | quand la configuration de démarrage a changé pour la dernière fois |
| `sysUpTime` | la durée de fonctionnement au moment de la lecture, pour convertir les précédentes en heures |

DENIS conserve une ligne par commutateur (la collecte la plus récente, et les nombres bruts avec lesquels il compare) et une ligne par événement. Il ne compare que les **nombres bruts d’un même démarrage du commutateur**, jamais des heures d’horloge, de sorte qu’un saut de l’horloge du serveur DENIS ou de l’horloge calendaire du commutateur ne peut ni créer une modification ni en cacher une (confirmé par les tests).

Les événements :

| Événement | Signifie | Degré de certitude de l’heure |
|---|---|---|
| `changed` | la configuration en cours a changé depuis la lecture précédente | l’horodatage propre au commutateur, ou « Constaté entre deux lectures » quand il n’en a donné aucun |
| `saved` | la configuration de démarrage a été écrite | idem |
| `restart_unsaved` | le commutateur a redémarré alors que des modifications n’étaient pas enregistrées | constaté entre deux lectures |
| `log_reset` (4.10.1) | le journal d’audit d’un site Omada a été vidé ou est revenu en arrière, ou un routeur MikroTik a redémarré : une modification faite juste avant n’est pas visible | constaté entre deux lectures |

**Enregistrée ou non.** DENIS dit que la configuration en cours est *enregistrée* quand la configuration de démarrage a été écrite au moment de la dernière modification de celle en cours ou après. Il la compte aussi comme enregistrée quand la configuration en cours a changé pour la dernière fois dans les cinq minutes suivant le démarrage du commutateur (c’est la configuration de démarrage qui se charge au boot ; meilleure estimation, une constante du programme). `ccmHistoryRunningLastSaved` n’est pas utilisé pour cela, car il bouge aussi quand la configuration est copiée vers un serveur de fichiers (documenté dans la MIB). Si une valeur nécessaire n’a pas été lue, la réponse est *Inconnu*, jamais « non enregistrée » (confirmé).

### Ce qui ne devient jamais une modification

* **Une lecture qui a échoué.** Un commutateur qui n’a pas répondu, ou n’a répondu qu’en partie, donne un résultat à part (`failed`, `partial`, `not_supported`, `ok`). Une valeur non lue n’est jamais comparée à une valeur lue, une lecture en échec ne peut donc jamais produire de « modification » et ne masque jamais la référence (confirmé ; un test par règle).
* **La première lecture** après l’activation de la surveillance ne produit aucun événement : il n’y a rien à comparer (confirmé).
* **Un redémarrage du commutateur.** La durée de fonctionnement recule, les anciens nombres ne signifient donc rien : DENIS démarre une nouvelle référence et n’appelle pas cela une modification (confirmé). À partir de la 4.6.1, une durée de fonctionnement plus courte que le temps écoulé depuis la lecture précédente compte aussi comme un redémarrage (le commutateur a démarré après cette lecture, même s’il tourne depuis plus longtemps qu’à la référence ; meilleure estimation d’après le code, pas encore vu sur un vrai commutateur). Le même test sert aux lectures des ports. Si des modifications n’étaient pas enregistrées au redémarrage, l’événement `restart_unsaved` le dit, et un avis « non enregistrée » ouvert se ferme sans second message (il ne dit jamais « maintenant enregistrée » : les modifications sont perdues). Le retour à zéro à 497 jours de la durée de fonctionnement n’est pas un redémarrage : nouvelle référence, pas de `restart_unsaved`, et les modifications en attente gardent leur heure (confirmé par les tests de DENIS).
* **Une lecture sans la durée de fonctionnement.** Sans elle, on ne peut pas exclure un redémarrage, rien n’est donc comparé et « enregistrée » vaut « Inconnu » dans cette lecture (confirmé par les tests de DENIS).
* **Un appareil qui ne peut pas être lu** n’affiche jamais « Modifiées » ou « non enregistrée » comme un fait actuel. Il affiche « Inconnu pour l’instant » et ce qui était connu en dernier, avec son heure (confirmé).

DENIS ne peut voir qu’un changement **entre deux lectures**, plusieurs modifications entre deux lectures ne font donc qu’un événement (meilleure estimation ; la comparaison porte sur l’horodatage du commutateur, qui devrait bouger à chaque modification).

## Mise en place

1. Assurez-vous que le commutateur figure dans la liste ([Commutateurs](switches.md)) et que DENIS peut le lire (l’identifiant de lecture suffit ; aucun identifiant d’écriture n’est nécessaire).
2. Sous *Réseau*, dans la ligne du commutateur dans *Équipements*, se trouve une ligne « Configuration » avec le commutateur (comme dans la console) ; un administrateur de l’installation entière active la surveillance pour un ou plusieurs commutateurs (`PUT /api/switches/config-watch`). La désactiver conserve l’historique et ferme un avis « non enregistrée » ouvert sans message (plus rien ne lit le commutateur, rien ne pourrait donc le fermer) ; de même quand un commutateur est retiré ou mis en pause, ou que la surveillance d’un connecteur est désactivée.
3. *Réseau → Modifications de configuration* (comme dans la console) s’ouvre sur une ligne d’état (« 2 commutateurs sur 3 surveillés, et 1 FortiGate (en partie) », ce qui n’a pas pu être lu, ce qui n’est pas enregistré) et sur son onglet **Modifications** : les appareils dont les modifications ne sont pas enregistrées, puis les dernières modifications, les plus récentes d’abord, de tous les appareils surveillés ou de celui que vous choisissez. Son onglet **Configuration** (`#network/config-changes/setup`) liste chaque appareil en trois colonnes : l’appareil et ce que DENIS en lit, la surveillance (la case à cocher d’un commutateur ; un pare-feu, un routeur ou un contrôleur s’active dans son propre formulaire ; une marque qui ne le propose pas affiche « Non pris en charge pour cette marque »), et l’état avec la dernière lecture et la ligne enregistrée.
4. Sur l’onglet Configuration, choisissez après combien d’heures de modifications non enregistrées l’avis « non enregistrée » s’ouvre : de 1 à 168, 1 par défaut (`unsaved_after_hours`, `PUT /api/config-watch/settings`).

Qui peut faire quoi : toute personne connectée qui peut lire le site d’un commutateur lit la liste et les événements, de même qu’un jeton d’API de la zone Réseau. Seul un administrateur de l’installation entière active ou désactive la surveillance ou change le réglage (ni jeton, ni administrateur de site) ; les deux sont audités (`switches.config_watch`, `config_watch.settings`).

## Avis

Tous dans la catégorie *Infrastructure*, pour les éditeurs et les administrateurs (confirmé) :

| Avis | Quand | Canaux |
|---|---|---|
| `config_changed` | la configuration a changé | cloche et canaux, regroupé (voir ci-dessous) |
| `config_saved` | la configuration de démarrage a été écrite | cloche seulement |
| `config_unsaved` / `config_unsaved_cleared` | des modifications sont non enregistrées depuis les heures choisies / ont été enregistrées | cloche et canaux |
| `config_restart_unsaved` | le commutateur a redémarré avec des modifications non enregistrées | cloche et canaux, gravité élevée |
| `config_log_reset` (4.10.1) | la même chose pour un journal d’audit Omada ou un routeur MikroTik ; les répétitions en une heure ne font qu’une ligne | cloche et canaux, avertissement |

Un avis dit quand, et à quel point l’heure est sûre (« L’horodatage du commutateur lui-même » ou « Constaté entre deux lectures »). Quand DENIS lui-même a modifié un port sur ce commutateur pendant ce temps (d’après son propre registre d’actions), l’avis le dit, pour que vous puissiez distinguer votre action de celle de quelqu’un d’autre. Une action que DENIS a enregistrée comme échouée sans rien faire sur l’appareil ne compte pas, et la période examinée ne dépasse jamais les 24 dernières heures (confirmé par les tests de DENIS). Un avis est levé au moins une fois, même si DENIS s’arrête entre l’écriture et l’avis, et une répétition se fond dans la même ligne (confirmé). Seul le nœud actif d’une paire à haute disponibilité annonce.

**Regroupement** (confirmé par les tests de DENIS). Une modification se fond dans l’avis de la précédente tant qu’elles se suivent à moins d’une heure d’écart, une séance de travail est donc un seul avis dont le compteur augmente : chaque modification repousse l’heure. Un avis ne couvre jamais plus d’une journée : un nouveau commence au plus tard à minuit UTC. La raison est qu’une modification regroupée n’est pas renvoyée aux canaux : sans cette limite, un appareil qui change dans la plupart des lectures resterait un seul avis pendant des jours et seule sa première modification serait jamais envoyée. Une modification pendant que DENIS lui-même agissait fait un avis à part, de sorte que la modification d’une personne faite après une de celles de DENIS n’y est jamais fondue à son insu. Les enregistrements (`config_saved`) se regroupent de la même façon.

## Avertissements de Santé et états

Un commutateur surveillé se trouve dans l’un des quatre états ([Ce que signifient les quatre états](operations.md#ce-que-signifient-les-quatre-états)) : *Dégradé* (raison `config_unsaved`) tant que « non enregistrée » est en vigueur ; *Inconnu* (raison `config_not_read`) quand la lecture a échoué et que la dernière lecture ayant répondu (en tout ou en partie) a plus de trois intervalles ; *Inconnu* sous la forme « Non surveillé » quand la surveillance est désactivée. Santé affiche ces avertissements, chacun avec un code stable :

| Code | Dit |
|---|---|
| `config_not_supported` (conseil) | La surveillance de la configuration est activée, mais ce commutateur ne propose pas d’horodatages de configuration. |
| `config_partial` | Seule une partie des horodatages a pu être lue ; une valeur non lue n’est jamais comparée. |
| `config_read_failing` | Les horodatages n’ont pas pu être lus pendant plus de 3 lectures ; les modifications faites entre-temps sont trouvées à la lecture suivante. |

`/metrics` expose `denis_config_events_total{kind}` et `denis_config_unsaved` (le nombre d’appareils surveillés dont « non enregistrée » est en vigueur ; un appareil retiré ou qui n’est plus surveillé n’est pas compté) (confirmé dans le code).

## Conservation

Les événements sont conservés `config_history_days` (de 30 à 1 825, 400 par défaut ; réglé sous *Conservation des données* dans la console ou via `PUT /api/retention`, voir [Exploitation](operations.md#conservation)), et au plus 100 000 lignes, les plus anciennes partant d’abord. Retirer un commutateur de la liste ou un connecteur, ou *Effacer toutes les données*, supprime ses lignes. L’enregistrement ne contient ni secret ni configuration.

## FortiGate : une surveillance partielle

**Expérimental**, désactivé tant que vous ne cochez pas *Me prévenir quand des parties surveillées de sa configuration changent (Expérimental)* dans le formulaire propre du connecteur FortiGate (Réseau → Équipements, le FortiGate, puis Modifier). DENIS dit alors « une modification dans l’une des parties surveillées de la configuration », **jamais** « la configuration a changé » : il lit une liste fixe de parties, et une modification ailleurs n’est pas vue.

**Ce qui a été mesuré** (confirmé sur du matériel réel : le FortiGate 40F du propriétaire, le 2026-11-18, avec une sonde en lecture seule que le propriétaire a exécutée dans le laboratoire ; la version de FortiOS n’a pas été enregistrée avec la mesure, la même unité exécutait la 7.2.3 lors de tests antérieurs, meilleure estimation qu’elle l’exécute toujours) :

* Chaque réponse d’une table `cmdb` de l’API REST porte son propre jeton `revision` (32 caractères hexadécimaux), et le jeton bouge exactement avec une modification de cette table : un commentaire de politique a changé le jeton de `firewall/policy` et pas celui de `system/global` ; un nom d’hôte a changé `system/global` et pas `firewall/policy`. Deux lectures sans modification ont donné les mêmes jetons.
* Une lecture avec un filtre `format=` (`?format=policyid|name`) porte toujours le jeton, DENIS ne demande donc que les champs clés.
* Aucune lecture unique ne couvre toute la configuration : `monitor/system/ha-checksums` ne répond rien sur une unité autonome, et `monitor/system/config-revision` liste les révisions enregistrées et n’a pas bougé après une modification de politique ou de nom d’hôte.
* Après des appels refusés répétés (HTTP 403, l’adresse source n’était pas un hôte de confiance), le FortiGate répond HTTP 429.

**Comment DENIS la lit.** Toutes les 15 minutes, uniquement sur le nœud autorisé à agir, DENIS envoie un `GET` par table surveillée avec l’adresse, le jeton d’API et le réglage TLS propres au connecteur, avec 2 secondes entre deux lectures (confirmé par les tests de DENIS contre un faux FortiGate sur 127.0.0.1). Rien n’est écrit sur le FortiGate. Il compare chaque jeton avec celui de la dernière lecture et ne stocke que les noms des tables et un court hachage de chaque jeton, jamais un jeton, un nom d’objet ni une configuration (confirmé par les mêmes tests).

Les parties surveillées (16 tables ; les deux premières confirmées, les autres une meilleure estimation qu’elles se comportent de même) :

| Partie | Tables |
|---|---|
| politiques de pare-feu | `firewall/policy` (confirmé) |
| réglages système | `system/global` (confirmé) |
| adresses, groupes d’adresses et IP virtuelles | `firewall/address`, `firewall/addrgrp`, `firewall/vip` |
| services et groupes de services | `firewall.service/custom`, `firewall.service/group` |
| interfaces et zones | `system/interface`, `system/zone` |
| routes statiques | `router/static` |
| tunnels VPN IPsec | `vpn.ipsec/phase1-interface`, `vpn.ipsec/phase2-interface` |
| serveurs DHCP | `system.dhcp/server` |
| utilisateurs locaux et groupes d’utilisateurs | `user/local`, `user/group` |
| administrateurs | `system/admin` |

**Ce que cela signifie, et ses limites :**

* **« Non enregistrée » ne s’applique pas.** FortiOS enregistre une modification au fur et à mesure dans son mode par défaut (`cfg-save automatic` : documenté), la console affiche donc « Enregistrée au fur et à mesure » et il n’y a pas d’avis « non enregistrée ».
* **Quand :** « entre » deux lectures (constaté par DENIS), jamais une heure venant du FortiGate.
* **Non couvert :** tout ce qui est hors des 16 tables (par exemple les profils de sécurité, le SD-WAN, la journalisation, les certificats, les autres VDOM). Une modification là n’est pas vue.
* **VDOM :** le VDOM que nomme le connecteur, sinon le VDOM par défaut du FortiGate (root). Les autres VDOM ne sont pas lus (meilleure estimation que les tables globales répondent de même dans chaque VDOM).
* **Une table que ce modèle n’a pas** (HTTP 404 ou 424) est « non proposé » et n’est jamais une modification.
* **Une lecture refusée ou en échec ne devient jamais une modification.** HTTP 401 ou 403 arrête la lecture aussitôt, sans nouvel essai. HTTP 429 est réessayé une fois après 2 secondes, puis la lecture attend le cycle suivant. Ce qui n’a pas été lu garde sa dernière valeur et est comparé à la prochaine lecture, de sorte qu’une modification faite entre-temps est trouvée alors. Une lecture qui n’a rien lu « n’a pas pu être lue » ; une lecture n’ayant lu que certaines parties est « lu en partie » (confirmé par les tests de DENIS).
* **Le jeton d’API** a besoin d’un accès en lecture à chaque table listée ; une table qu’il ne peut pas lire arrête cette lecture (HTTP 403), les parties suivantes ne sont donc lues qu’en partie. La table des administrateurs est lue en dernier pour cette raison.
* **La première lecture** ne fait que noter les jetons ; une modification est trouvée à partir de la deuxième lecture.
* **Les modifications de DENIS lui-même.** Chaque blocage et levée que DENIS fait par ce FortiGate écrit dans des tables surveillées (adresses, groupes d’adresses, politiques, services). Quand DENIS a appliqué ou levé une action par ce connecteur entre les deux lectures, l’événement et l’avis disent « DENIS a lui-même fait une modification par ce connecteur pendant ce temps » ; l’événement est tout de même affiché, parce qu’une personne peut avoir modifié quelque chose dans les mêmes minutes (confirmé par les tests de DENIS). Une lecture lue seulement en partie conserve l’heure de la dernière lecture complète comme début du « entre », ce début peut donc être loin en arrière ; la question de savoir si DENIS a agi n’est toujours examinée que sur les 24 dernières heures.
* **L’heure de chaque lecture** est l’heure à laquelle elle a commencé (une lecture de 16 tables prend environ une minute), de sorte qu’une modification faite pendant qu’elle tournait est trouvée par la suivante avec le bon « entre » (confirmé par les tests de DENIS). Il en va de même pour chaque connecteur ci-dessous.

## Palo Alto : les commits et les modifications qui en attendent un

**Expérimental**, désactivé tant que vous ne cochez pas *Me prévenir quand un commit a lieu ou que des modifications en attendent un (Expérimental)* dans le formulaire propre du connecteur Palo Alto (Réseau → Équipements, le pare-feu, puis Modifier). DENIS dit alors **qu’un commit a eu lieu** et **si des modifications attendent un commit**. Il ne dit pas ce qui a changé ni qui a fait le commit.

**Ce qui a été mesuré** (confirmé sur du matériel réel : le PA-220 du propriétaire avec PAN-OS 10.1.14-h9, vsys unique, autonome, le 2026-11-18, avec une sonde en lecture seule et une clé d’API d’un rôle ayant un accès à l’API XML aux requêtes opérationnelles et aux lectures de configuration) :

* La réponse de `show system last-commit-info` (`type=op`, environ 6 Ko) était la même à chaque lecture sans commit, a changé après un commit, et n’a **pas** changé avec une modification sans commit.
* La réponse de `show config list change-summary` était courte et fixe (55 octets) sans modification en attente, différente (95 octets) tant qu’une modification sans commit existait, et revenue à la première après le commit.
* `show system info` change à chaque lecture (il contient la durée de fonctionnement) : il n’est pas utilisé.

**Comment DENIS la lit.** Toutes les 15 minutes, uniquement sur le nœud autorisé à agir, DENIS envoie les deux commandes en `GET /api/?type=op&cmd=…` avec l’adresse, la clé d’API (dans l’en-tête `X-PAN-KEY`, jamais dans l’adresse) et le réglage TLS du connecteur, à 2 secondes d’intervalle (confirmé par les tests de DENIS contre un faux pare-feu sur 127.0.0.1). Rien n’est écrit sur le pare-feu et aucun commit n’est fait.

* **Un commit** est un changement de la première réponse depuis la dernière lecture : événement `changed`, « Constaté entre deux lectures ». DENIS ne conserve qu’une courte empreinte (16 caractères hexadécimaux d’un SHA-256) de cette réponse, jamais son texte. La réponse nomme l’administrateur qui a fait le commit et l’heure (meilleure estimation : ses champs n’ont pas été lus), DENIS apprend donc seulement qu’« un commit a eu lieu entre ces deux lectures ».
* **Sans commit** (« enregistrée » dans les mots du commutateur) : des modifications attendent quand le `<result>` de la seconde réponse n’est pas vide. Que la réponse vide soit un élément `<result>` vide est une meilleure estimation d’après sa taille mesurée ; le test ignore les espaces, l’ordre des attributs et `<result/>`. Une réponse qui n’a pas pu être lue donne « on ne sait pas si des modifications attendent un commit », jamais « commit fait » ni « sans commit » (confirmé par les tests de DENIS). Quand des modifications ont attendu les heures que vous avez choisies (`unsaved_after_hours`, 1 par défaut), l’avis « a des modifications sans commit » s’ouvre ; il se ferme quand plus rien n’attend (un commit, ou les modifications ont été annulées).
* **Les commits de DENIS lui-même.** Un blocage par le groupe d’adresses statique fait un commit. Quand DENIS a appliqué ou levé une action par ce connecteur entre les deux lectures (son propre registre d’actions), l’événement et l’avis disent « DENIS a lui-même fait une modification par ce connecteur pendant ce temps ». L’événement est tout de même affiché : une personne peut avoir fait un commit dans les mêmes minutes (confirmé par les tests de DENIS). Un blocage par le groupe dynamique ne fait pas de commit.
* **Plusieurs commits entre deux lectures** ne font qu’un événement.
* **Une lecture refusée ou en échec ne devient jamais une modification.** HTTP 401 ou 403, ou la réponse « Invalid Credential » propre à PAN-OS, arrête la lecture aussitôt, sans nouvel essai ; HTTP 429 est réessayé une fois après 2 secondes, puis la lecture attend le cycle suivant. Ce qui n’a pas été lu garde sa dernière valeur (confirmé par les tests de DENIS).
* **La première lecture** ne fait que noter l’empreinte ; un commit est trouvé à partir de la deuxième lecture.

**Ouvert (meilleure estimation, non mesuré) :** si la réponse nomme l’administrateur (volontairement pas regardé) ; si le commit que PAN-OS fait de lui-même après un redémarrage fait bouger la première réponse (si oui, un redémarrage apparaît comme un `changed`) ; si un commit partiel ou un commit poussé par Panorama se présente de la même façon (meilleure estimation : oui) ; une paire à haute disponibilité (chaque pare-feu est son propre connecteur et signale ses propres commits) ; multi-vsys (les commandes valent pour tout l’appareil, meilleure estimation) ; d’autres versions et modèles de PAN-OS.

## MikroTik : l’historique des modifications du routeur

**Expérimental**, désactivé tant que vous ne cochez pas *Me prévenir quand sa configuration change (Expérimental)* dans le formulaire propre du connecteur MikroTik (Réseau → Équipements, le routeur, puis Modifier). DENIS dit alors **que la configuration a changé, au moins une fois, entre deux lectures**. Il ne dit pas ce qui a changé ni qui l’a changé. **RouterOS 7 uniquement** : RouterOS 6 n’a pas d’API REST (seulement l’API binaire) et n’est pas pris en charge.

**Ce qui a été mesuré** (confirmé sur du matériel réel : le hEX E50UG du propriétaire avec RouterOS 7.21.4, le 2026-11-18, avec une sonde en lecture seule) :

* `GET /rest/system/history` (aussi avec `?.proplist=time`) répondait de la même façon à chaque lecture sans modification ; chaque modification de configuration faite dans un terminal (ajout d’une entrée de liste d’adresses, suppression) ajoutait une entrée (identifiants `*6`, `*7`, les plus récentes d’abord) et changeait la réponse.
* `GET /rest/system/resource?.proplist=uptime` change avec le temps (il n’est lu que pour la durée de fonctionnement).
* Le journal du routeur grossissait aussi à chaque modification, mais il est bruyant et gardé en mémoire : non utilisé.

**Comment DENIS la lit.** Toutes les 15 minutes, uniquement sur le nœud autorisé à agir, DENIS envoie `GET /rest/system/history?.proplist=.id,time` et, 2 secondes plus tard, `GET /rest/system/resource?.proplist=uptime`, avec l’adresse, l’utilisateur, le mot de passe, le certificat épinglé et le réglage TLS du connecteur (confirmé par les tests de DENIS contre un faux routeur sur 127.0.0.1). Demander seulement `.id` et `time` signifie que les commandes et les noms d’utilisateurs de l’historique ne sont jamais envoyés à DENIS (`.proplist` est une syntaxe REST documentée ; que cette version réponde à `.id,time` comme à `time` seul est une meilleure estimation). Rien n’est écrit sur le routeur.

* **Une modification** est une nouvelle entrée la plus récente, ou une empreinte différente de tous les identifiants des entrées : événement `changed`, « Constaté entre deux lectures ». DENIS conserve l’identifiant le plus récent et une empreinte de 16 caractères, jamais le texte d’une entrée. Les heures des entrées ne sont pas dans l’empreinte : il n’a pas été mesuré si RouterOS écrit l’heure d’une entrée ancienne relativement à aujourd’hui (de sorte que son texte change à minuit), et les identifiants seuls bougent à chaque nouvelle entrée. Une empreinte écrite par une version de test antérieure est remplacée par la première lecture sans événement (confirmé par les tests de DENIS).
* **L’historique garde au plus 100 entrées** (documenté, MikroTik « Configuration Management »). Quand il est plein, une nouvelle entrée évince la plus ancienne et le nombre d’entrées reste 100. DENIS ne **compare donc jamais le nombre d’entrées** ; il compare l’identifiant le plus récent et l’empreinte, qui bougent tous deux (confirmé par les tests de DENIS). Plusieurs modifications entre deux lectures ne font qu’un événement (« au moins une fois »).
* **« Non enregistrée » ne s’applique pas.** RouterOS applique et conserve une modification aussitôt (documenté), la console affiche donc « Enregistrée au fur et à mesure » et il n’y a pas d’avis « non enregistrée ».
* **Un redémarrage.** Quand la durée de fonctionnement a reculé, ou que le démarrage qu’elle indique se situe plus de 2 minutes après celui connu, DENIS prend une nouvelle référence et n’appelle pas cela une modification, quoi que dise l’historique (confirmé par les tests de DENIS). Le second test utilise l’horloge du serveur DENIS : un saut de cette horloge en avant peut ressembler à un redémarrage, ce qui crée seulement une nouvelle référence (une modification peut être manquée, aucune n’est inventée). L’historique n’est comparé que dans une lecture ayant aussi lu la durée de fonctionnement. Depuis la 4.10.1, c’est l’événement `log_reset` avec son propre avis : une modification faite entre la dernière lecture et le redémarrage n’est pas visible.
* **Les modifications de DENIS lui-même.** Quand DENIS a appliqué ou levé une action par ce connecteur entre les deux lectures, l’événement et l’avis le disent ; l’événement est tout de même affiché.
* **Une lecture refusée ou en échec ne devient jamais une modification.** HTTP 401 ou 403 arrête la lecture aussitôt, sans nouvel essai ; HTTP 429 est réessayé une fois après 2 secondes, puis la lecture attend le cycle suivant. Ce qui n’a pas été lu garde sa dernière valeur (confirmé par les tests de DENIS).
* **La première lecture** ne fait que noter l’historique ; une modification est trouvée à partir de la deuxième lecture.

**Ouvert (meilleure estimation, non mesuré) :** si une modification faite par l’API REST (comme le sont les blocages de DENIS) apparaît dans l’historique ; si un redémarrage efface l’historique (géré dans les deux cas : un redémarrage est une nouvelle référence) ; si les modifications en mode sans échec annulées laissent une entrée ; d’autres versions et modèles de RouterOS 7 ; si le groupe de l’utilisateur a besoin de plus que les politiques `read`, `api` et `rest-api` pour lire l’historique (l’utilisateur du connecteur en a davantage, il le peut donc).

## UniFi : la configuration poussée vers un appareil

**Expérimental**, désactivé tant que vous ne cochez pas *Me prévenir quand la configuration envoyée à un appareil change (Expérimental)* dans le formulaire du connecteur UniFi (Réseau → Équipements, le connecteur UniFi, puis Modifier). DENIS dit alors **que la configuration que le contrôleur a poussée vers un appareil du site a changé**, et pour combien d’appareils. Il ne dit pas quel appareil, ce qui a changé ni qui l’a changé. C’est une surveillance **partielle** : elle voit ce que le contrôleur pousse à ses appareils, pas chaque réglage du contrôleur.

**Ce qui a été mesuré** (confirmé sur du matériel réel : l’UniFi Cloud Gateway Ultra du propriétaire avec un point d’accès nanoHD, le 2026-11-18, avec une sonde en lecture seule et un compte local en lecture seule (Network : View Only) ; la version de l’application Network n’a pas été enregistrée) :

* Chaque ligne de `GET /proxy/network/api/s/default/stat/device` porte `cfgversion` (16 caractères hexadécimaux). Elle restait la même à chaque lecture sans modification (le reste de la réponse change à chaque lecture : des compteurs).
* Renommer le point d’accès a fait bouger `cfgversion` des **deux** appareils. Changer la durée de bail DHCP du réseau par défaut l’a fait bouger pour **un** seul appareil (la passerelle, meilleure estimation d’après le comportement).
* Une mise à jour du contrôleur l’a fait bouger à nouveau (pour un appareil pendant la mise à jour, pour les deux après) : une mise à jour est vue comme une configuration poussée. **Une modification peut donc aussi suivre une mise à jour du contrôleur ou d’un appareil.**
* Ajouter et renommer un client n’a rien fait bouger : les noms des clients ne sont pas une configuration d’appareil.
* Remettre la durée de bail n’a **pas** ramené la valeur antérieure. La valeur dit « une configuration a de nouveau été poussée », ce n’est pas une empreinte des réglages : DENIS ne dit jamais « revenu à l’état antérieur ».

**Comment DENIS la lit.** Toutes les 15 minutes, uniquement sur le nœud autorisé à agir, DENIS envoie `GET {prefix}/api/s/<site>/stat/device` avec le compte local du connecteur (la même connexion et la même session que les actions du connecteur, donc pas de connexion supplémentaire tant que la session vit), l’adresse, le site et le réglage TLS, à 2 secondes entre deux connecteurs (confirmé par les tests de DENIS contre une fausse console sur 127.0.0.1). De chaque ligne, il ne prend que `_id` et `cfgversion` ; le reste de la ligne (noms, adresses MAC et IP, ports, compteurs) est ignoré et jamais conservé. DENIS conserve par appareil une courte empreinte de son identifiant et une de celui-ci et de sa version, plus le nombre d’appareils (confirmé par les tests de DENIS). Il ne lit jamais les réglages du site (`rest/setting`) ni les réseaux Wi-Fi (`rest/wlanconf`) : ils contiennent des secrets tels que des clés Wi-Fi. Rien n’est écrit sur le contrôleur.

* **Une modification** est un appareil présent dans les deux lectures dont la version a bougé : événement `changed`, « Constaté entre deux lectures », avec le nombre d’appareils qui ont changé et le nombre surveillé. Plusieurs modifications entre deux lectures ne font qu’un événement.
* **Un appareil qui apparaît ou disparaît** (adopté, retiré, ou sa ligne a disparu) est un changement de ce qui se trouve sur le site, pas d’une configuration : DENIS le prend dans son enregistrement ou le lâche **sans** événement (confirmé par les tests de DENIS). La modification d’un autre appareil dans la même lecture est tout de même signalée, en ne comptant que cet appareil. La carte Réseau montre les appareils eux-mêmes.
* **Un appareil dont la ligne n’a pas de version** garde sa dernière valeur et n’est pas comparé (la lecture apparaît comme « lu en partie ») ; une liste où aucun appareil n’en donne une, ou un connecteur qui se connecte avec la seule clé d’API, affiche « non proposé » : on n’a pas mesuré si l’API d’intégration donne la version.
* **« Non enregistrée » ne s’applique pas.** Le contrôleur applique une modification aussitôt. Les lignes portent aussi `known_cfgversion` et `last_config_applied_*` ; leur signification est une meilleure estimation, DENIS ne les lit donc pas et ne dit rien sur « enregistrée ».
* **Les modifications de DENIS lui-même.** Une action de port de DENIS (profil de port, port désactivé) change la configuration d’un commutateur. Quand DENIS a appliqué ou levé une action par ce connecteur entre les deux lectures, l’événement et l’avis disent « DENIS a lui-même fait une modification par ce connecteur pendant ce temps » ; l’événement est tout de même affiché.
* **Une lecture refusée ou en échec ne devient jamais une modification.** HTTP 401 (une session oubliée : une nouvelle connexion, celle de la session) ou 403 arrête la lecture ; HTTP 429 est réessayé une fois après 2 secondes, puis la lecture attend le cycle suivant. Ce qui n’a pas été lu garde sa dernière valeur (confirmé par les tests de DENIS).
* **La première lecture** ne fait que noter les versions ; une modification est trouvée à partir de la deuxième lecture.

**Ouvert (meilleure estimation, non mesuré) :** une modification de Wi-Fi, de pare-feu ou de profil de port (meilleure estimation : le contrôleur les pousse et la version bouge) ; un contrôleur classique (pas UniFi OS) ; si l’API d’intégration avec une clé d’API donne la version ; d’autres versions de l’application Network ; les grands sites (au plus 2 000 appareils sont lus ; une liste plus longue n’est pas lue).

## Omada : le journal d’audit du site

**Expérimental**, désactivé tant que vous ne cochez pas *Me prévenir quand une modification est enregistrée dans le journal d’audit de ce site (Expérimental)* dans le formulaire du connecteur Omada (Réseau → Équipements, le connecteur Omada, puis Modifier). DENIS dit alors **qu’une modification a été enregistrée dans le journal d’audit du contrôleur pour ce site** entre deux lectures. Il ne dit pas ce qui a changé ni qui l’a changé.

**Ce qui a été mesuré** (confirmé sur du matériel réel : le contrôleur logiciel Omada du propriétaire avec un routeur ER605 et un point d’accès EAP110, le 2026-11-18, avec une sonde en lecture seule et une application Open API au rôle Viewer ; la version du contrôleur n’a pas été enregistrée cette fois) :

* `GET /openapi/v1/{omadacId}/sites/{siteId}/audit-logs?page=1&pageSize=1` a répondu par une ligne dont les champs comprennent `time` (millisecondes depuis 1970). La ligne contient aussi ce qui a changé, les anciennes et nouvelles valeurs, qui l’a fait et d’où.
* Le journal était vide avant toute modification. Une nouvelle ligne la plus récente est apparue après avoir renommé le point d’accès, bloqué un client, l’avoir débloqué et avoir renommé le point d’accès en arrière.
* Une simple connexion et déconnexion Web n’a **pas** fait bouger le journal du site. Le journal d’audit **global** (`/openapi/v1/{omadacId}/audit-logs`) a bougé sur les connexions Web, ce n’est donc pas le signe d’une modification de configuration et DENIS ne le lit jamais.
* La liste des appareils du site n’a pas de version de configuration : elle n’est pas utilisée.

**Comment DENIS la lit.** Toutes les 15 minutes, uniquement sur le nœud autorisé à agir, DENIS demande la liste des sites (pour trouver l’identifiant du site, comme le fait le connecteur) et, 2 secondes plus tard, la ligne la plus récente du journal d’audit du site, avec l’application Open API du connecteur (`Authorization: AccessToken=…` ; le jeton est partagé en mémoire avec les actions du connecteur), l’adresse, l’identifiant Omada, le site, le certificat épinglé et le réglage TLS (confirmé par les tests de DENIS contre un faux contrôleur sur 127.0.0.1). De la réponse, il ne prend que le `time` de la ligne et abandonne le reste sans le lire : ce que dit la ligne, ses anciennes et nouvelles valeurs et le nom de la personne ne sont jamais stockés, journalisés ni affichés (confirmé par les tests de DENIS, qui placent une valeur dans chaque autre champ et la cherchent dans tout ce que DENIS stocke et répond). Rien n’est écrit sur le contrôleur.

* **Une modification** est une ligne la plus récente postérieure à celle connue, ou une première ligne dans un journal qui était vide : événement `changed`, « Constaté entre deux lectures ». Plusieurs lignes entre deux lectures ne font qu’un événement.
* **Un journal vide** est le point de départ « pas encore d’entrée », pas une erreur.
* **Un journal élagué ou effacé.** Quand l’heure la plus récente recule, ou que le journal devient vide, DENIS prend un nouveau point de départ et n’appelle **pas** cela une modification (une modification peut être manquée, aucune n’est inventée ; confirmé par les tests de DENIS). **La durée pendant laquelle le contrôleur conserve son journal d’audit n’a pas été mesurée.** Depuis la 4.10.1, c’est l’événement `log_reset` avec son propre avis : des entrées plus récentes ont disparu, une modification enregistrée avant ne peut donc pas être reconnue.
* **Les blocages et déblocages de DENIS lui-même** sont écrits dans le même journal (confirmé). Quand DENIS a appliqué ou levé une action par ce connecteur entre les deux lectures, l’événement et l’avis disent « DENIS a lui-même fait une modification par ce connecteur pendant ce temps » ; l’événement est tout de même affiché, parce qu’une personne peut avoir modifié quelque chose dans les mêmes minutes.
* **« Non enregistrée » ne s’applique pas.** Le contrôleur applique une modification aussitôt (meilleure estimation), il n’y a donc pas de « non enregistrée ».
* **Une lecture refusée ou en échec ne devient jamais une modification.** Un jeton refusé est renouvelé une fois et la lecture réessayée une fois ; HTTP 403 arrête la lecture aussitôt ; HTTP 429 est réessayé une fois après 2 secondes, puis la lecture attend le cycle suivant. Ce qui n’a pas été lu garde sa dernière valeur (confirmé par les tests de DENIS).
* **La première lecture** ne fait que noter l’heure la plus récente ; une modification est trouvée à partir de la deuxième lecture.

**Ouvert (meilleure estimation, non mesuré) :** la durée de conservation du journal d’audit ; si le journal d’audit peut être désactivé sur un contrôleur (rien n’est alors jamais vu) ; si chaque type de modification est journalisé ; si le rôle Viewer peut lire le journal sur chaque version de contrôleur (il le pouvait ici) ; un contrôleur dans le cloud (meilleure estimation : même forme, autre adresse) ; d’autres versions de contrôleur.

## Ce qui est confirmé et ce qui ne l’est pas

Confirmé (les tests de DENIS, contre un faux commutateur sur 127.0.0.1) : chaque cas de la comparaison (une première lecture, une lecture en échec ou partielle, un redémarrage, un horodatage qui recule, une modification entre deux lectures, des sauts d’horloge), que rien d’autre que des nombres d’horodatage n’est stocké, les avis et leur regroupement, et les rôles.

**Non confirmé :** aucun vrai commutateur. Quels modèles Catalyst ou autres Cisco et quelles versions d’IOS ou d’IOS XE répondent aux trois objets, et avec quels nombres ; si `ccmHistoryRunningLastChanged` bouge pour chaque type de modification (y compris une modification faite par un contrôleur ou un script) ; comment une pile de commutateurs le signale ; et si la règle des cinq minutes pour la configuration de démarrage au boot convient aux modèles réels (meilleure estimation). Rien n’a été exécuté contre un vrai commutateur.

Non développé : stocker les configurations, montrer ce qui a changé, nommer qui l’a changé, d’autres marques (un FortiGate n’est surveillé qu’en partie, un pare-feu Palo Alto par ses commits, un routeur MikroTik avec RouterOS 7 par son historique, un contrôleur UniFi en partie par ce qu’il pousse à ses appareils, un contrôleur Omada par le journal d’audit de son site, voir ci-dessus ; RouterOS 6 n’est pas pris en charge), et une règle de détection « modification de configuration inattendue ».

<!-- source-sha256: 6d1c531f8180e5613c1bd8f2eaac90c1af30a6bd31cf333855238c78f1033346 -->
