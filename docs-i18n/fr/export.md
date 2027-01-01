# Exporter les données : OpenObserve, SIEM (syslog) et Elasticsearch/OpenSearch

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/export.md) fait foi.*

DENIS peut envoyer ses données vers [OpenObserve](https://openobserve.ai), afin qu’un client qui l’utilise déjà (pour les journaux, les résultats d’inspection approfondie des paquets, etc.) voie l’inventaire réseau, les alertes et les tendances dans la même console.

## L’activer

```bash
export DENIS_OPENOBSERVE_USER='root@example.com'
export DENIS_OPENOBSERVE_PASSWORD='…'          # environment only, never a command-line flag
denis run --openobserve-url https://openobserve.example.com
```

| Option | Par défaut | Signification |
|---|---|---|
| `--openobserve-url` / `DENIS_OPENOBSERVE_URL` | désactivé | adresse du serveur seulement (sans chemin, nom d’utilisateur ni requête) |
| `--openobserve-org` / `DENIS_OPENOBSERVE_ORG` | `default` | organisation |
| `--openobserve-prefix` | `denis` | préfixe des noms de flux |
| `--openobserve-interval` | `15` | secondes entre les cycles d’export (5–3600) |

Avec systemd, placez les deux identifiants dans un `EnvironmentFile=` lisible par le seul utilisateur du service.

## Ce qui est envoyé

| Flux | Contenu | Quand |
|---|---|---|
| `denis_events` | chaque événement et alerte : type, gravité, score, résumé, détails, et le nom, l’IP et la MAC de l’appareil | au fur et à mesure |
| `denis_audit` | qui a changé quoi (connexions, modifications, administration des utilisateurs et des jetons) | au fur et à mesure |
| `denis_metrics` | échantillons de tendance de 5 minutes : appareils, en ligne, octets entrants et sortants, alertes, par site | quand un échantillon a 10 minutes |
| `denis_assets` | l’inventaire, y compris les champs que vous tenez (propriétaire, emplacement, numéro de série, criticité, zone, niveau Purdue…) | quand un appareil change, et un instantané complet toutes les 6 heures |

Les horodatages sont dans `_timestamp` (microsecondes), le champ sur lequel OpenObserve indexe. L’historique qui existe déjà est envoyé la première fois que vous activez l’export.

Les données de démonstration (*Charger les données de démonstration*, Réglages → Données) sont fictives et ne sont jamais exportées : ni leurs alertes, ni leurs appareils, ni les échantillons de tendance de leurs sites (4.9.0 ; confirmé par des tests dans le processus).

**Alertes relevées (4.9.0).** Quand DENIS relève la gravité d’une alerte déjà exportée (la règle des tunnels, voir [règles de détection](detection-rules.md)), il envoie un document de plus à `denis_events` : le même `id`, les nouveaux `severity` et `score`, les détails avec la raison ajoutée, et deux champs ajoutés, `"update": "raised"` et `raised_at` (le moment où elle a été relevée, en secondes Unix). `_timestamp` reste l’heure propre de l’alerte. Conservez le document le plus récent par `id` pour corriger votre copie (au moins une fois, comme tout ici : il est rare que la même mise à jour arrive deux fois). Une alerte relevée avant d’avoir été exportée est exportée une fois, déjà relevée, sans ces champs (confirmé par des tests dans le processus contre un point d’accès simulé).

## Comportements sur lesquels vous pouvez compter

* **DENIS n’attend jamais OpenObserve.** La détection et l’interface ne sont pas affectées par un serveur lent ou mort ; l’exporteur se contente de rattraper plus tard depuis sa position enregistrée (conservée dans la base, un redémarrage reprend donc).
* **Au moins une fois.** Après un plantage, un lot peut arriver deux fois. Les événements et les entrées d’audit portent leur `id` ; dédoublonnez sur lui si cela compte pour vos tableaux de bord.
* **Seul un lot confirmé compte** (4.11.0) : quand la réponse ne dit pas combien de documents ont été stockés et
  combien refusés (elle a été coupée, ou un proxy a répondu avec sa propre page), l’export est affiché en échec et le
  même lot est renvoyé.
* **L’état est visible** : l’en-tête affiche `export ok 12s ago`, ou `FAILING` avec la raison en dessous.
* Les documents qu’OpenObserve refuse (par exemple un champ dont le type contredit un schéma antérieur) sont journalisés et ignorés plutôt que réessayés indéfiniment.
* Les échantillons de tendance qui parviennent *tard* à un maître depuis un agent (plus anciens que le plus récent déjà exporté) ne sont pas exportés.

## Sécurité

* Les identifiants voyagent en authentification HTTP Basic et ne sont jamais journalisés ni affichés. Utilisez **https://** ; DENIS journalise un avertissement si vous utilisez `http://` en clair vers une autre machine.
* Utilisez un utilisateur OpenObserve dédié qui ne peut qu’écrire dans ces flux.
* Le journal d’audit contient des noms d’utilisateurs et le détail des modifications ; traitez la destination comme sensible.

## Non confirmé

L’exporteur est testé contre un point d’accès OpenObserve simulé (chemins, authentification, lots, nouvel essai, reprise). Il **n’a pas encore été essayé contre un vrai serveur OpenObserve** : faites-le avant de le promettre.

---

# Export SIEM (syslog : CEF, LEEF ou JSON)

*Ceci envoie les événements propres à DENIS vers l’extérieur. L’autre sens, DENIS recevant les lignes de journal de vos équipements, est la [réception syslog](syslog-input.md).*

Entièrement configuré depuis la console — **Réglages → Intégrations → SIEM / Export des journaux** — sans redémarrage : activez-le, choisissez un format et un transport, choisissez les flux à envoyer, et utilisez **Envoyer un message de test** pour vérifier une cible avant de l’enregistrer.

* **Format** : **CEF** (ArcSight ; Splunk, QRadar, Wazuh, Microsoft Sentinel, Graylog et d’autres l’analysent nativement), **LEEF** (le format propre d’IBM QRadar), ou **JSON** simple (un objet par message, pour tout le reste — un collecteur sur mesure, …). Les trois partagent la même enveloppe syslog RFC 5424 ; seul le corps diffère. Pour Elasticsearch/OpenSearch en particulier, utilisez le transport **Elasticsearch (API Bulk)** ci-dessous au lieu de faire passer du JSON par un collecteur syslog.
* **Transport** : **UDP** (un datagramme par message, envoyé sans attendre), **TCP** (délimité par des retours à la ligne, réessayé après un échec pour que l’arriéré arrive dans l’ordre), ou **TLS** (TCP chiffré — le choix habituel pour traverser autre chose qu’un LAN de confiance ou un VPN). DENIS vérifie le certificat du collecteur avec sa liste intégrée d’autorités publiques, pas avec la liste du système d’exploitation. Pour un collecteur dont le certificat vient de **votre propre autorité**, ou qu’il a signé lui-même, collez ce certificat (PEM) dans les réglages (4.10.1) : lui seul est alors reconnu, et le nom inscrit dans le certificat est toujours vérifié. Ne rien vérifier du tout est le dernier recours, un refus explicite de la vérification. Les deux ne valent que pour le syslog sur TLS : le certificat d’Elasticsearch est toujours vérifié.
* **Envoyer la longueur avant chaque message** (4.10.1, TCP et TLS) : l’octet counting, le découpage que la RFC 5425
  demande sur TLS. Désactivé par défaut, un collecteur existant reçoit donc ce qu’il recevait avant. Activez-le pour
  un collecteur qui refuse sur TLS les messages terminés par un saut de ligne, par exemple l’[entrée
  syslog](syslog-input.md) d’un autre DENIS.
* **Flux**, chacun activé ou désactivé indépendamment :
  * **Événements et alertes** — tout ce que le détecteur a levé (comme chaque version de DENIS avant celle-ci l’envoyait) ; les événements de niveau `info` sont ignorés comme du bruit pour un SIEM.
  * **Constats** — les faiblesses permanentes (logiciels hors support, vulnérabilités connues comme exploitées, ports risqués ouverts, …). Elles n’ont pas de suite naturelle, chacune est donc envoyée une fois, la première fois qu’elle est vue, puis de nouveau si elle disparaît et revient plus tard. Depuis la 4.10.1, ce sont les constats ouverts de la page Constats (examinés toutes les cinq minutes) : un risque que quelqu’un a accepté n’est pas envoyé, et les constats de couverture des contrôles le sont. Les lignes individuelles d’un scanner de vulnérabilités importé ne sont pas envoyées.
  * **Journal d’audit** — qui a changé quoi dans la console. Depuis la 4.10.1, chaque enregistrement a aussi le champ
    `detail` : les détails de la modification en texte JSON, au plus 1 024 caractères. Ils peuvent nommer des
    personnes, des appareils et des adresses, jamais un mot de passe ni une clé.
  * **Incidents** — un enregistrement par [incident](incidents.md) ouvert, escaladé, acquitté, résolu ou rouvert, chacun avec son `status` après le changement (et, une fois résolu, sa `disposition`) ; jamais de répétition pour chaque alerte déjà envoyée ci-dessus par **Événements et alertes**. Depuis la 4.4, ce flux passe par la même file de livraison que les canaux de notification ([Alertes](alerting.md#ce-quest-devenue-une-notification)) : un SIEM arrêté un moment reçoit les enregistrements à son retour (pendant 24 heures au plus), et un enregistrement qui ne peut pas être envoyé est listé sous *Réglages → Notifications → Envois*. La livraison est au moins une fois : après un plantage entre l’envoi et sa notation, un enregistrement peut arriver deux fois, dédoublonnez donc sur `incidentId` avec l’action et l’heure.

Un message CEF ressemble à ceci (LEEF et JSON portent les mêmes champs, dans leur propre format) :

```
<163>1 2026-09-20T21:42:48Z denis-host denis - arp_conflict - CEF:0|DENIS|DENIS|1.13.0|arp_conflict|192.0.2.10 claimed by two devices|8|rt=1789940568000 cs1Label=score cs1=85 src=192.0.2.130 smac=02:00:5e:10:00:01 shost=Laptop-42 msg=+60 claims the gateway address; +25 first seen 2 min ago eventId=7
```

* Facility `local4` ; gravité syslog error / warning / notice pour élevée / moyenne / faible ; gravité CEF de 1 à 10.
* Champs : `src` (IP), `smac`, `shost` (le nom de l’appareil), le score `cs1`, `eventId`, `site` (pour les agents), `basis` (trois types d’alerte, 4.10.0), `msg` les raisons du score ou, pour un constat, ce qu’il faut faire, `rt`/`devTime` l’heure de l’événement.
* Comme l’export OpenObserve, chaque flux part de sa propre position enregistrée dans la base, de sorte qu’un SIEM mort n’affecte jamais la détection, et la livraison est au moins une fois (dédoublonnez sur `eventId` pour les événements).
* **Sur quoi repose une alerte (4.10.0) :** une alerte de `remote_access_tool`, `vpn_tunnel_start` ou `ot_remote_access_path` porte `basis=<value>` (JSON : `"basis"` ; ECS : `labels.basis`) avec l’une des valeurs `content`, `content_best_guess`, `name`, `protocol_number` ou `port`. `port` est une supposition : seul le numéro de port a été vu. `content_best_guess` est une correspondance avec une signature qui est une meilleure estimation, pas encore vérifiée sur du trafic réel. Les mêmes mots figurent dans le résumé, par exemple « (port guess, content not seen) ». Une alerte écrite avant la 4.10.0 n’a pas de `basis`. `basis` n’est pas un champ du dictionnaire CEF ; un SIEM qui analyse le CEF strictement le conserve comme extension. Les autres types d’alerte ne le portent pas.
* Les alertes des données de démonstration ne sont jamais envoyées (4.9.0).
* **Alertes relevées (4.9.0) :** une alerte envoyée auparavant et relevée depuis est renvoyée une fois comme enregistrement de mise à jour : le même `eventId`, les nouveaux gravité et score (`cs1`), les raisons avec la ligne ajoutée, et le champ ajouté `update=raised` (JSON : `"update": "raised"` ; ECS : `labels.update`). Remplacez votre copie par l’enregistrement qui porte la marque. Une alerte relevée avant d’avoir été envoyée part une fois, déjà relevée, sans la marque (confirmé par des tests dans le processus avec un récepteur UDP). Les enregistrements de mise à jour suivent le flux des événements : ils ne sont envoyés que tant qu’il est activé.
* LEEF porte la phrase de l’enregistrement dans `summary` et indique son format d’heure dans `devTimeFormat` (4.10.1).
* Le texte provenant du réseau (noms d’appareils, noms d’hôtes) est échappé pour qu’il ne puisse pas forger un champ CEF/LEEF ni un enregistrement supplémentaire, dans les trois formats.
* L’état s’affiche dans l’en-tête (`syslog ok …` / `FAILING`). Depuis la 4.5, une cible en échec affiche `FAILING` avec l’erreur (une connexion refusée, un certificat expiré) et conserve l’heure du dernier succès ; auparavant, la ligne continuait à dire `ok` avec une heure de plus en plus ancienne. Le compte des enregistrements envoyés part du démarrage de DENIS.
* La première fois que l’export est activé, chaque flux commence au début de ce qui est stocké : tout l’historique des événements et le journal d’audit sont envoyés, jusqu’à 20 000 enregistrements toutes les 15 secondes (documenté ; un choix « commencer maintenant » n’est pas proposé).
* Les réglages enregistrés par une version plus ancienne qu’une plus récente n’accepte plus (une règle durcie) laissent l’export tourner tel que configuré : la page des réglages nomme ce qui ne va pas (`invalid` dans `GET /api/siem`) et la ligne de l’en-tête affiche `FAILING` avec *The saved SIEM export settings are not valid any more* jusqu’à ce qu’ils soient corrigés et enregistrés. Avant la 4.5, de tels réglages désactivaient l’export sans un mot.
* Sur une paire HA, seul le leader exporte (4.5) : un nœud qui a perdu son bail n’envoie rien et ne déplace aucune position.
* **Envoyer un message de test** en UDP ne peut dire que *Envoyé* : UDP n’a pas de réponse, un port fermé ou un collecteur qui le jette se présente donc de la même façon (`unconfirmed: true` dans la réponse).

## L’ancien drapeau `--syslog`

```bash
denis run --syslog udp://siem.example.com:514        # or tcp://…:6514, or tls://…:6514
```

Fonctionne toujours, pour une installation sans interface ou un script de gestion de configuration : CEF, le flux des événements seulement, exactement comme auparavant. Il ne fait qu’**amorcer** le réglage propre de la console, une fois, la première fois que rien n’y a encore été enregistré — après cela, Réglages → Intégrations → SIEM / Export des journaux fait autorité, et le drapeau est ignoré à chaque démarrage suivant.

---

# Export Elasticsearch / OpenSearch (ECS via l’API Bulk)

La même page **Réglages → Intégrations → SIEM / Export des journaux**, transport **Elasticsearch (API Bulk)** : les documents vont directement dans un index ou un flux de données via `POST .../_bulk`, au format [Elastic Common Schema](https://www.elastic.co/guide/en/ecs/current/index.html) — sans Logstash ni Filebeat entre les deux, et sans enveloppe syslog. Choisir ce transport bascule automatiquement le format sur `ecs` ; c’est le seul format que ce transport accepte.

* **URL Elastic** : l’adresse de base complète, par exemple `https://es.example.com:9200`. Doit être en `https://` (ou une adresse de boucle locale, pour des essais locaux). Un nom d’utilisateur et un mot de passe dans l’URL (`https://user:pass@…`) sont refusés depuis la 4.5 : ils seraient stockés et affichés en clair ; utilisez une clé d’API. Celle enregistrée auparavant n’est jamais réaffichée.
* **Index ou flux de données** : où les documents sont écrits, par exemple `denis-events`.
* **Clé d’API** (facultative) : envoyée en `Authorization: ApiKey <key>`. Comme tout autre secret de DENIS, la console ne vous la réaffiche jamais ; enregistrer à nouveau le formulaire sans la retaper conserve celle déjà stockée, et un champ explicitement vide l’efface. Depuis la 4.5, elle est stockée scellée dans sa propre ligne (`siem.api_key`) comme les autres secrets d’intégration, elle n’est donc pas dans une sauvegarde : après une restauration, saisissez-la à nouveau (l’avis de restauration la nomme). Une clé qu’une version plus ancienne conservait dans les réglages d’export y est déplacée au premier démarrage.
* Les **flux** (événements, constats, audit, incidents) fonctionnent exactement comme pour syslog, activés indépendamment, même livraison au moins une fois par curseur, même ligne d’état dans l’en-tête.

Les groupes de champs ECS d’un document : `event.*` (kind, action, reason, gravité 0 à 3, risk_score), `source.ip`/`mac`, `host.name`, `observer.*` (DENIS lui-même, plus `observer.name` pour l’agent ou le site qui rapporte), `user.name`, et `labels.*` pour tout ce que DENIS porte d’autre et qui n’a pas de champ ECS dédié (`eventId`, `assetId`, …) — l’emplacement propre d’ECS pour des données d’extension libres, plutôt que d’inventer de nouveaux groupes de champs de premier niveau.

```json
{"@timestamp":"2026-09-20T21:42:48Z","ecs":{"version":"8.11"},"event":{"kind":"event","category":["network"],"action":"arp_conflict","reason":"192.0.2.10 claimed by two devices","severity":3,"risk_score":85},"message":"192.0.2.10 claimed by two devices","source":{"ip":"192.0.2.130","mac":"02:00:5e:10:00:01"},"host":{"name":"Laptop-42"},"observer":{"product":"DENIS","vendor":"DENIS","type":"network-monitor","version":"2.9.0","hostname":"denis-host"},"labels":{"eventId":"7"}}
```

La réponse de l’API Bulk est lue pour chaque document (4.10.1 ; avant, une requête à laquelle il était répondu 200
comptait comme livrée, quoi que soient devenus ses documents). Un document qu’Elasticsearch refuse pour lui-même (400,
par exemple un champ qui ne correspond pas au mapping de l’index) est ignoré, inscrit dans le journal de DENIS avec la
raison et compté dans la ligne d’état de l’export (`refused` dans l’API). Quand certains documents n’ont pas été pris
pour une autre raison (429 surcharge, 401, 403, 5xx), quand tous ont été refusés, ou quand la réponse n’est pas une
réponse de l’API Bulk, l’export s’affiche en échec et rien n’est ignoré : les documents sont renvoyés. Chacun a un
identifiant tiré de son propre contenu (`create` avec `_id`), un document déjà arrivé n’est donc pas stocké deux fois
dans un index. L’identifiant d’un constat est tiré du constat et de l’heure de son ouverture (4.11.0), celui qui est
renvoyé plus tard est donc le même document. Les constats et les incidents partent dans des requêtes d’au plus 500
documents, et ce qu’une requête a livré n’est pas renvoyé quand la suivante échoue. Le nombre de réponses doit être le
nombre de documents envoyés. Dans un data stream, cela vaut au sein de son index sous-jacent actuel. La clé d’API a
besoin du
privilège `create_doc` pour l’index.

## Détails provenant de la console

Explications qui étaient auparavant imprimées sur les écrans de la console. La console en affiche une version courte derrière le petit bouton (i) après le libellé qu’il explique ; « En savoir plus dans la documentation » y mène ici.

* Un rapport est un instantané de votre réseau à un moment donné : appareils, constats, risques acceptés, alertes, tendances, la synthèse de conformité et, à partir de la 4.8.0, la section Usage de l’IA (voir [Visibilité de l’IA](ai-visibility.md#dans-un-rapport-enregistré)). Les rapports sont conservés ici, sur le serveur DENIS, vous pouvez donc rouvrir, télécharger ou imprimer à nouveau celui du mois dernier, pour un auditeur ou un client.

<!-- source-sha256: cfb4127cb448c39a55c023fe2823cada75356f0cf5bd72ea4e5c45e590580cef -->
