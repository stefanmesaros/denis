# DNS passif

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/passive-dns.md) fait foi.*

**Désactivé par défaut.** Quand vous l’activez (Réglages → Capture → Interface réseau), DENIS lit les réponses DNS que les appareils reçoivent quand ils recherchent un nom — par exemple `updates.vendor.example` — et mémorise les noms que chaque appareil a recherchés, pendant une durée de conservation de votre choix (1 à 90 jours, 30 par défaut, jamais plus longue que la conservation générale). Les noms apparaissent alors à côté des adresses dans les alertes, sur la page de chaque appareil et dans la recherche d’[Interroger DENIS](tour.md) (« quels appareils ont recherché example.com ? »).

C’est une fonction sensible pour la vie privée. Les noms qu’un appareil recherche peuvent révéler ce que font les personnes qui l’utilisent — les sites qu’elles visitent, les services qu’elles emploient — d’une façon qu’une simple adresse IP ne permet généralement pas. Ne l’activez que là où cela est acceptable et où vos utilisateurs ont été informés, et gardez la conservation courte. Les noms voyagent partout où voyagent les alertes (canaux de notification, export SIEM, OpenObserve), puisqu’ils sont attachés directement aux éléments de preuve des alertes.

Les recherches par IPv6 sont aussi enregistrées, quand DENIS tourne avec `--ipv6` et que `--ipv6-subnet` nomme vos préfixes ([Concepts](concepts.md#ipv6-facultatif)) ; `dns_resolver_changed` juge alors aussi les résolveurs IPv6 d’un appareil.

## Ce que DENIS peut voir : l’emplacement décide de tout

Le DNS passif ne lit que les réponses qui traversent une interface sur laquelle DENIS capture réellement. Une carte de noms vide sur une installation branchée sur un simple port de commutateur est le résultat attendu, pas une anomalie — consultez la carte Santé (ci-dessous) avant de supposer que quelque chose ne va pas.

| Où DENIS écoute | Ce que le DNS passif enregistre |
|---|---|
| Un miroir/SPAN du commutateur d’accès, ou du port LAN du routeur | Les réponses de chaque client, du résolveur local et des résolveurs extérieurs. Le tableau complet. |
| DENIS tourne sur le résolveur lui-même (un hôte Pi-hole, un boîtier routeur) | Chaque réponse qu’il envoie — ses propres trames, acceptées volontairement. Tableau complet. |
| Un miroir de la liaison WAN montante seulement | Uniquement les recherches en amont propres au routeur. Chaque nom est attribué au **routeur** (c’est le client sur ce tronçon) — exact, mais inutile par appareil. |
| Un port de commutateur ordinaire, sans miroir | Rien sur les autres appareils. La carte Santé explique pourquoi. |
| Tout emplacement, clients utilisant DoH ou DoT (DNS sécurisé des navigateurs, DNS privé Android, profils de DNS chiffré Apple) | Rien pour ces recherches : ce sont du HTTPS ou du TLS, pas du DNS en clair. DoT apparaît comme une arête de flux `tcp/853` mais son contenu est invisible ; DoH pas du tout. `dns_resolver_changed` (ci-dessous) est aveugle à un appareil passé entièrement à l’un de ceux-ci. |
| Tout emplacement, un résolveur sur un autre port que 53 | La connexion est affichée comme DNS, reconnue par le contenu (4.11.0), mais ses noms ne sont pas lus : DENIS ne lit les noms que depuis le port UDP 53 |

Il faut la comptabilité du trafic (`--flows`) ou une interface miroir, la même exigence que pour le [trafic est-ouest](concepts.md#visibilité--ce-quon-voit-depuis-où). Les agents distants sont activés avec `--passive-dns`.

## Où les noms apparaissent

* **À côté d’une adresse**, partout où une adresse apparaît déjà avec son contexte réseau (géolocalisation, DNS inversé) : la section *Contexte réseau* de la boîte de dialogue d’alerte et de la vue Événements, les *Connexions récentes* de la fenêtre d’appareil (référence apprise, section Trafic ; appelées *Destinations récentes* avant la 4.8.0) et la section *Investiguer*, ainsi que `talks-to`/`talked-to-by`/`contacted` dans l’API. Toujours formulé **« recherché comme `vendor.example` »**, jamais « est `vendor.example` » — une ligne de nom promet seulement qu’un appareil a été *informé*, à un moment, que le nom se trouvait à cette adresse, jamais qu’une connexion ultérieure à cette adresse était *pour* ce nom. Les adresses sont réutilisées et partagées (un CDN, un répartiteur de charge cloud), jusqu’à 3 noms sont donc affichés, les plus récemment recherchés d’abord.
* **Dans les éléments de preuve d’alerte** pour `new_destination`, `new_destination_v6`, `new_port`, `threat_list_match`, `threat_list_address`, `it_watch` et `segmentation_violation` : un champ `names` à côté de l’adresse, rempli seulement quand le DNS passif a récemment recherché quelque chose pour cette paire (appareil, adresse) exacte. Omis entièrement sinon, une installation avec la fonction désactivée — ou une alerte d’avant son existence — a donc exactement l’apparence d’avant. `dns_resolver_changed` lui-même (ci-dessous) n’inclut volontairement jamais de noms : la règle porte sur le résolveur, et un échantillon de noms recherchés dans cette seule alerte exporterait des données de navigation sans intérêt pour la détection.
* **Santé** liste les appareils que DENIS traite comme serveurs DNS d’autres appareils (trois appareils ou plus ont reçu des réponses de
  leur part). Leurs propres recherches ne sont pas enregistrées, regardez donc la liste : un appareil qui n’est pas un serveur DNS ne devrait pas y figurer.
* **Le bloc « Noms recherchés » propre à la fenêtre d’appareil (section Trafic)** : chaque nom enregistré pour ce seul appareil, le plus récemment vu d’abord, chacun marqué **contacté** ou **recherché seulement** (voir ci-dessous).
* **Interroger DENIS et `GET /api/relationships/contacted?name=`** — la chasse aux domaines, ci-dessous.

## La chasse aux domaines

Posez à Interroger DENIS une question qui nomme un domaine (« est-ce que quelque chose a parlé à evil.example ? », « quels appareils ont recherché vendor.example ? ») et il lance la même chasse que la recherche d’adresse pour une IP ou un CIDR, simplement indexée sur le nom. Il accepte :

* `example.com` — le nom et tout ce qui est en dessous (sous-domaines compris) ;
* `*.example.com` — seulement les noms *sous* celui-ci, pas le nom nu lui-même ;
* `=example.com` ou `"example.com"` — seulement ce nom exact ;
* une URL collée (`https://evil.example/path`) — son hôte, la façon la plus courante d’en coller un.

Si le DNS passif n’a jamais été activé nulle part que cette console puisse voir, Interroger DENIS le dit clairement (« DENIS only knows which names devices looked up where passive DNS is switched on … and it has not been on here. I can search for an IP address instead ») plutôt que de chercher en silence pour rien.

**La différence entre « recherché seulement » et « contacté » est la distinction la plus importante de la réponse, et elle n’est pas cosmétique.** Les navigateurs préchargent des noms auxquels ils ne se connectent jamais, et un résolveur filtrant répond `0.0.0.0` pour un nom bloqué — enregistré comme « recherché, bloqué ». Pour une chasse aux indicateurs de menace, « a recherché un domaine connu comme malveillant mais ne l’a jamais réellement atteint » mérite tout de même d’être su : l’appareil (ou quelque chose dessus) a essayé. DENIS reçoit dans son propre message la consigne de ne jamais décrire une simple recherche comme un contact.

Quand la couverture est partielle — le DNS passif est un réglage par collecteur — la réponse note que les noms ne sont enregistrés que sur les collecteurs qui l’ont activé, chaque fois qu’au moins un site que vous pouvez lire l’a désactivé.

## L’alerte `dns_resolver_changed`

Un appareil reçoit une réponse DNS d’une adresse de résolveur qu’il n’avait jamais utilisée, après que son propre ensemble de résolveurs a eu le temps de se stabiliser (appris en silence pendant la période d’apprentissage normale, comptée à partir du moment où le DNS passif a vu l’appareil pour la première fois — pas de la première apparition de l’appareil lui-même — activer la fonction ne juge donc pas instantanément le résolveur préexistant de chaque appareil). Elle ne juge que le *changement*, jamais le résolveur qu’un appareil utilise en soi : un appareil qui demande toujours à la même adresse n’alerte jamais pour cela.

La notation, en mots — 40 points de base pour un résolveur que cet appareil n’a jamais utilisé, puis :

| le nouveau résolveur est… | points |
|---|---|
| une adresse publique qu’aucun autre appareil de ce réseau n’utilise | +25 |
| un appareil local qui n’est ni la passerelle ni un serveur DNS que votre DHCP distribue | +15 |
| un résolveur public bien connu (Google, Cloudflare, Quad9, OpenDNS et similaires) | −10 |
| le serveur DNS que votre propre serveur DHCP distribue actuellement (probablement un simple renouvellement de bail) | −30 |
| déjà utilisé par au moins 3 autres appareils ici (un résolveur établi) | −20 |

Une alerte par appareil toutes les six heures. Un autre nouveau résolveur que l’appareil utilise pendant ces six heures n’est pas oublié (depuis la 4.10.1) : il est signalé quand l’appareil l’utilise de nouveau après leur fin, et chaque résolveur est signalé une fois. Trois appareils ou plus passant au *même* nouveau résolveur dans l’heure sont tous enregistrés, mais seuls les trois premiers lèvent une alerte — les autres reçoivent une note disant que cela ressemble à un changement délibéré à l’échelle du réseau, à côté de `dhcp_options_changed`. Le déclenchement de cette règle supprime l’alerte `new_destination` correspondante sur le port 53 pendant dix minutes, un changement de résolveur produit donc une alerte, et non deux plus un incident combiné parasite.

*Faux positif typique :* vous (ou l’utilisateur) avez changé de fournisseur DNS, activé un client VPN ou remplacé le routeur. L’alerte le dit clairement dans son texte « sans danger à ignorer si », et aucune action n’est nécessaire quand c’est ce qui s’est passé. Sinon, c’est exactement ainsi que les logiciels malveillants et les attaques de changement de DNS redirigent un appareil, vérifiez donc ses réglages réseau et ses logiciels installés, et si le résolveur nommé dans l’alerte vous appartient réellement, à vous ou à votre fournisseur. Voir [Règles de détection](detection-rules.md) pour l’entrée complète, et [Incidents](incidents.md) pour la façon dont il rejoint le schéma « quelqu’un essaie de devenir la passerelle ou le serveur DNS du réseau » aux côtés d’une activité DHCP/RA illégitime.

## Durée de vie et chaîne CNAME

Depuis la 4.10.0, un nom enregistré dit aussi, dans le détail de sa fiche sur la page [Trafic](traffic.md) et dans les [connexions conservées avec une alerte](alerting.md#les-connexions-derrière-une-alerte) :

* la **durée de vie DNS** : pendant combien de secondes l’appareil peut utiliser la réponse avant de devoir redemander. C’est la plus petite valeur parmi les enregistrements d’adresse des réponses de la fenêtre de 10 secondes la plus récente dans laquelle le nom a reçu réponse. Un résolveur qui répond depuis son propre cache compte à rebours, la valeur diffère donc d’une recherche à l’autre ; 0 est une vraie valeur ;
* la **chaîne CNAME** : les noms par lesquels la réponse est passée, dans l’ordre. Les quatre premiers sont conservés ; s’il y en a plus, le dernier de toute la chaîne est affiché après « … ».

**Non enregistré** (jamais 0 ni « aucun ») figure sur les noms enregistrés avant la 4.10.0 et sur les noms venant d’un agent plus ancien. Le [cache de réponses](#limites-et-conservation) ne change aucune des deux valeurs : une réponse répétée indique sa propre durée de vie.

## Limites et conservation

* Au plus 1 024 noms par appareil, les plus anciens et les moins répétés évincés d’abord — assez pour environ 2 millions de lignes sur 2 000 appareils, une taille gérable.
* La capture, la file et la réception ont chacune leur propre borne (visible sur la page Santé comme lignes enregistrées, évincées et abandonnées à chacune), la même forme que les limites propres au trafic est-ouest.
* Un appareil qui répond aussi au DNS pour d’autres appareils (un résolveur à lui) a ses *propres* noms exclus de l’enregistrement — seuls les clients pour lesquels il résout sont enregistrés, jamais le trafic propre du résolveur vers les serveurs en amont.
* Une réponse n’est crue qu’avec sa requête, et seulement quand la réponse est adressée à l’adresse matérielle d’où venait la requête, un appareil du réseau ne peut donc pas injecter de fausses réponses pour un autre. Une requête et sa réponse vues sur des interfaces différentes d’un même DENIS (un TAP avec une interface par sens) sont associées. Chaque client peut avoir au plus 256 requêtes en attente d’une réponse.
* Les résolveurs qui répondent sur un site sont mémorisés 24 heures après leur dernière réponse (4.10.1), un
  ordinateur qui a répondu une fois au DNS pour d’autres ne reste donc pas exclu de l’enregistrement pour toujours.
* **Listes de menaces (4.5).** Avec le DNS passif activé, la recherche d’un nom que l’une de vos [listes de menaces](threat-lists.md) contient lève [`threat_list_domain`](detection-rules.md). Tant qu’il existe une liste avec des noms, DENIS garde aussi en mémoire, par appareil, les adresses qui lui ont été répondues pendant dix minutes (au plus 128 par appareil, 50 000 en tout ; jamais écrites dans la base, perdues au redémarrage) pour que l’alerte puisse dire, à titre d’*estimation*, pour combien d’autres noms l’appareil a reçu la même adresse. Avec le DNS passif désactivé, rien de tout cela n’existe.
* **Cache de réponses (4.9.0).** Un appareil qui reçoit la même réponse de nouveau (le même message, à l’exception de son identifiant de transaction et de la durée de vie des enregistrements de réponse) pendant la durée du cache n’est pas relu : les noms, le CNAME et les adresses lus la première fois sont utilisés. La réponse est tout de même associée à sa requête, et toujours enregistrée, comptée et jugée exactement comme sans le cache ; seule la lecture des noms est économisée. Aucun verdict n’est conservé dans le cache, une mise à jour de liste de menaces, un changement de règle ou un appareil supprimé ne rencontre donc jamais une ancienne réponse. Réglage : **Answer cache time** dans la carte du DNS passif (Réglages → Capture), 0 = désactivé, 5 à 3 600 secondes, 300 par défaut ; un changement prend effet aussitôt et vide le cache. Une réponse est conservée à partir de sa deuxième observation (la première ne note qu’une empreinte, les réponses qui ne se répètent jamais ne coûtent donc rien de plus) ; chaque fil de capture conserve au plus 8 192 réponses et 2 Mio, plus une table fixe de 192 Kio. Mesuré sur le Mac du développeur (meilleure estimation pour les autres machines) : une réponse trouvée est lue environ un quart plus vite et une première observation coûte environ 4 % de plus, le gain est donc d’au plus environ 2 % d’un fil de capture, et seulement là où la plupart des réponses se répètent. Santé montre les réponses conservées et le nombre de recherches trouvées (`passive_dns.answer_cache`).
* Conservation : 1 à 90 jours, à votre choix, plafonnée par la conservation générale de la console. Élaguée toutes les heures comme tout le reste.
* **« Supprimer tous les noms enregistrés… »** (administrateur, avec une boîte de dialogue de confirmation) efface immédiatement chaque nom enregistré. Désactiver la fonction ne supprime **rien** de déjà enregistré — désactivé signifie « arrêter d’enregistrer », le bouton de suppression signifie « oublier ». Les deux sont séparés pour que désactiver un moment, par erreur ou pour suspendre la collecte, ne détruise jamais les éléments de preuve d’une enquête.

## API

Voir [API](api.md) pour les formes exactes : `GET/PUT /api/interfaces/passive-dns` (l’interrupteur et la conservation), `GET /api/assets/{id}/dns-names` (les lignes propres à un appareil), `GET /api/relationships/contacted?name=` (la chasse), `DELETE /api/dns-names` (le bouton de purge) et le champ `names` que portent tous `talks-to`/`talked-to-by`/`contacted` et les points d’accès de référence.

## Les noms de serveur et les adresses web sont un interrupteur séparé

Le DNS passif est le seul endroit où DENIS **enregistre** des noms. La lecture du nom de serveur TLS d’une connexion et de l’hôte et du chemin d’une requête HTTP en clair (4.5, pour les [listes de menaces de l’administrateur](threat-lists.md#lire-les-noms-de-serveur-et-les-adresses-web-à-activer)) est un second interrupteur, différent (*Réglages -> Capture -> Interface réseau -> Avancé -> Noms de serveur et adresses web* ; `--capture-names` sur un agent), désactivé par défaut, et il n’enregistre **rien** de lui-même : les noms sont comparés à vos listes puis oubliés, il n’a donc ni conservation ni bouton « tout supprimer ». Depuis la 4.5.0, un nom de serveur lu dans une connexion vers une adresse qui lève une alerte d’adresse de liste de menaces est copié dans les éléments de preuve de connexion de cette alerte, libellé *SNI TLS observé* ou *Hôte HTTP observé* ; pour le permettre, le maître garde les noms en mémoire pendant 15 minutes tant qu’une telle liste est chargée, ne les stocke jamais à part, et ne garde rien quand aucune ne l’est ([Listes de menaces](threat-lists.md#preuves-de-connexion-450)). Dans les mêmes éléments, un nom du DNS passif est libellé *Corrélé par DNS (déduit)*. Activer ou désactiver le DNS passif ne change pas cet interrupteur, et inversement. L’indication qui relie un flux à une réponse DNS listée nécessite le DNS passif ; les deux sources de noms n’ont pas besoin l’une de l’autre.

## Une note sur les données personnelles

Dans un réseau domestique ou de petit bureau, les sites et services que visite l’utilisateur d’un appareil sont des données personnelles, pas de simples métadonnées techniques — le même raisonnement s’applique au journal d’accès d’un proxy web ou au journal DNS d’un routeur. Le DNS passif rend ce journal disponible dans DENIS. Avant de l’activer, assurez-vous que c’est acceptable là où vous l’exploitez et que les personnes dont les appareils sont sur le réseau ont été informées, comme pour toute autre surveillance que vous introduisez. Garder une conservation courte et le désactiver (ou supprimer ce qui a été enregistré) quand il n’est plus nécessaire sont les deux façons les plus simples de limiter la quantité de ces données qui traîne.

<!-- source-sha256: 958a90824a7ea8e8e30ef020d40f0ad762e005e8e46395bff9d8c607953fe4dc -->
