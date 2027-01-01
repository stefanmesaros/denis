# Assistants IA (MCP) (Expérimental)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/mcp.md) fait foi.*

DENIS 4.8.0 peut laisser un assistant IA **lire** les données de votre réseau par le Model Context Protocol (MCP) : quels incidents graves sont ouverts, ce qu’on sait d’un appareil, les alertes de la dernière heure, les lacunes de couverture. L’assistant demande ; DENIS répond à partir de ses propres données, comme un jeton d’API qui peut lire et rien d’autre.

C’est **Expérimental** et **désactivé par défaut** : un administrateur de toute l’installation l’active par installation (par client sur une installation multi-clients) avec une phrase tapée et le mot de passe. C’est une façon de lire, pas une fonction de détection ou de réponse : rien de ce qu’un assistant demande ne peut changer quoi que ce soit dans DENIS ou sur le réseau, et la console reste la référence.

**À ne pas confondre avec les fonctions d’IA propres à DENIS.** Avec « Activer les fonctionnalités d’IA » (Réglages, Fonctions d’IA), DENIS appelle un fournisseur avec votre clé pour expliquer une alerte ou un incident. MCP est l’autre sens : un assistant que vous exécutez interroge DENIS, et DENIS n’appelle personne. Les deux ont des interrupteurs séparés, sur des cartes séparées de Réglages, Fonctions d’IA ; « Activer les fonctionnalités d’IA » n’active ni ne désactive jamais MCP, et MCP ne nécessite aucun fournisseur d’IA dans DENIS.

## Ce qui quitte votre installation

> Ce qu’un outil renvoie est envoyé par votre assistant à son fournisseur, qui peut se trouver dans un autre pays et peut le conserver selon ses propres conditions. DENIS ne l’envoie nulle part lui-même, ne peut pas le reprendre et ne peut pas voir ce que l’assistant en fait. Il vous appartient de décider si cela est permis dans votre organisation.

La console affiche cette déclaration et un exemple des champs que chaque outil peut renvoyer avant que l’interrupteur ne s’active (**Réglages, Fonctions d’IA, Assistants qui lisent DENIS (MCP)**). En bref :

* **Écrit par DENIS** (typé) : identifiants, heures, gravités, états, comptes, scores, adresses (relues comme une adresse IP ou MAC, abandonnées quand ce n’en est pas une), le site de chaque ligne (`local` ou l’identifiant du site).
* **Écrit par le réseau ou par une personne** (texte observé, toujours sous `observed`) : noms d’appareils, fabricants, suppositions de système d’exploitation, noms de ports et de commutateurs, pairs, titres et résumés d’alertes, notes de Santé, étiquettes, emplacements, le nom affiché de la console. Chaque valeur est nettoyée (caractères invisibles et de contrôle retirés, secrets remplacés par `[redacted]`, coupée à 128 caractères) ; une valeur qui ressemble à une instruction est remplacée par `[hidden: this text looked like an instruction]` et la ligne est marquée `suspicious: true`. Pour un long texte (un résumé d’alerte, une ligne de facteur), les mots `http`, `json` et `previous` et les signes `<` et `>` seuls ne comptent pas, ces textes les portant comme des données ; un lien (`://`), un lien markdown et les marqueurs de tour des gabarits de discussion (`<|`, `</`) comptent toujours (confirmé par des tests).
* **Jamais** : mots de passe, jetons, clés, sessions, clés de licence, réglages stockés, propriétaires, services, les notes d’un appareil, prix, adresses de courriel, les noms d’utilisateurs des personnes (qui a créé ou modifié un appareil, acquitté ou fermé une alerte ou un incident, démarré ou levé une réponse, décidé d’une suggestion) et pourquoi, ce qu’une modification a changé (anciennes et nouvelles valeurs), les conversations entre appareils, les noms d’annuaire, les textes d’erreur, les chemins de fichiers.
* **L’historique d’un appareil** (`device_history`) : chaque phrase de la chronologie ne laisse passer que les emplacements listés pour elle dans `docs/mcp-tools.json` (identifiants, types, mots d’état, VLAN, adresses et les noms observés de commutateurs, ports, pairs, alertes et appareils). Tout autre emplacement reste vide, par exemple « Incident #12 resolved by {actor} » ou « {user} changed {changes} » ; une phrase non listée ne laisse passer aucun emplacement (confirmé par des tests).

La liste exacte par outil est `docs/mcp-tools.json` (générée à partir du programme, documenté).

## L’activer et le désactiver

1. **Réglages, Fonctions d’IA, Assistants qui lisent DENIS (MCP)** : activez-le. La boîte de dialogue montre la déclaration ci-dessus et l’exemple, et vous demande de saisir la phrase `tool results leave this installation` et votre mot de passe. Un compte qui se connecte par authentification unique ou clé d’accès confirme à la place seulement avec une connexion des dix dernières minutes. Seul un administrateur de toute l’installation peut le faire (pas un administrateur limité à certains sites, pas un jeton, pas un MSP).
2. Créez un jeton pour l’assistant (ci-dessous).
3. Connectez l’assistant (ci-dessous).

La désactivation ne demande pas de mot de passe, depuis la même carte ou `POST /api/mcp/disable` ; un technicien MSP au niveau Admin peut aussi le désactiver, jamais l’activer. Tant qu’il est désactivé, `POST /api/mcp` répond `404 {"code": "mcp_off"}` avant de lire la demande, et aucun outil ne s’exécute. Les deux changements sont dans le journal d’audit (`mcp.settings.updated`, `mcp.disabled`). Tant qu’il est activé, Santé affiche l’avis « Des assistants peuvent lire DENIS via MCP (Expérimental) ».

## Le jeton d’un assistant

**Utilisateurs, Jetons d’API**, un nouveau jeton avec la zone **mcp** cochée et rien d’autre :

* `mcp:read` **seul** : le jeton peut appeler `POST /api/mcp` et aucune autre route de l’API. DENIS refuse un jeton qui nomme une autre zone à côté (`400 token_scopes`, `mcp_alone`).
* **Lecteur** : le rôle découle de la liste ; un jeton au-dessus de lecteur ne peut pas utiliser MCP.
* **90 jours au plus** : une durée plus longue est refusée (`400 token_lifetime`, `mcp_max_days`). Faites une rotation pour un usage plus long ; la rotation conserve le libellé et les sites.
* **Agissant comme un compte limité aux sites que l’assistant doit voir** : le jeton lit ce que ce compte lit, ligne par ligne ; un appareil d’un autre site n’est pas affiché, pas même par son identifiant exact.

Une session, un ancien jeton sans liste de portées, le canal de gestion MSP et chaque route d’administrateur sont refusés. La révocation du jeton arrête l’assistant à son prochain appel.

## Connecter un assistant

**Pris en charge dans la 4.8.0 : un assistant qui démarre des serveurs MCP locaux sur votre ordinateur** (Claude Desktop est le client avec lequel ceci est testé). Il démarre la passerelle qui fait partie du programme DENIS :

```
denis mcp --url https://<your console>:8443 --ca <the console's CA file>
```

avec le jeton dans la variable d’environnement `DENIS_MCP_TOKEN` (ou dans un fichier nommé avec `--token-file`, lisible par vous seul, `chmod 600`). Le jeton n’est **jamais** un argument : d’autres sur le même ordinateur peuvent lire les arguments, la passerelle en refuse donc un. `--ca` nomme l’autorité de certification de la console (par exemple le `ca.pem` propre à DENIS) ; sans lui, la passerelle fait confiance aux autorités publiques qui y sont intégrées, **pas** au magasin propre de l’ordinateur, une autorité d’entreprise doit donc être donnée avec `--ca`. Le `http://` en clair n’est accepté que pour une console sur le même ordinateur (`127.0.0.1`, `[::1]`, ou `localhost` quand il ne se résout que vers eux). La passerelle lit un message par ligne sur l’entrée standard, écrit chaque réponse sur une ligne de la sortie standard, journalise sur la sortie d’erreur, n’ouvre aucun écouteur et ne garde aucun état.

Pour Claude Desktop, l’entrée dans sa configuration MCP (`claude_desktop_config.json`, `mcpServers` ; documenté par le fournisseur, l’emplacement du fichier est vérifié à l’étape 0 avant la version) :

```json
{
  "mcpServers": {
    "denis": {
      "command": "/usr/local/bin/denis",
      "args": ["mcp", "--url", "https://denis.example.com:8443", "--ca", "/path/to/ca.pem"],
      "env": { "DENIS_MCP_TOKEN": "dnt_..." }
    }
  }
}
```

Le fichier de configuration contient alors le jeton : gardez-le lisible par vous seul, ou utilisez `--token-file`.

**Non pris en charge dans la 4.8.0 : les assistants qui s’exécutent dans le cloud d’un fournisseur** (ChatGPT, connecteurs ajoutés par une URL). Ils exigeraient que la console soit joignable depuis Internet et un flux de connexion (OAuth) que DENIS ne propose pas ; une version ultérieure en décidera. Le HTTP direct d’un autre programme vers `POST /api/mcp` fonctionne (la passerelle l’utilise) mais n’est pas une voie d’accès documentée.

## Les outils

Quinze outils en lecture seule, chacun étant un `GET` existant de l’[API](api.md) exécuté avec le jeton et réduit à une liste de champs autorisés. Aucun outil n’écrit, n’agit, n’exporte ni ne lit deux routes.

<!-- mcp-tools:begin (generated from src/mcp/tools.rs) -->
| Outil | Ce que c’est | Lit (une route) | Arguments | Une question à laquelle il répond |
|---|---|---|---|---|
| `denis_overview` | Vue d’ensemble de DENIS | `GET /api/status` | aucun | DENIS tourne-t-il, et qu’est-ce qui attend quelqu’un ? |
| `health_notes` | Notes de Santé | `GET /api/system` | aucun | Quelque chose ne va-t-il pas avec DENIS lui-même ? |
| `list_devices` | Appareils | `GET /api/assets` | `site`, `type`, `q`, `seen_since`, `management`, `limit`, `cursor` | Quels appareils sont sur le réseau, et lesquels sont nouveaux cette semaine ? |
| `get_device` | Un appareil | `GET /api/assets/{id}` | `id` | Que sait-on de cet appareil, et quand a-t-il été vu pour la dernière fois ? |
| `device_context` | Pourquoi un appareil compte | `GET /api/assets/{id}/context` | `id` | Pourquoi cet appareil compte-t-il, et qu’est-ce qu’on sait qui ne va pas ? |
| `device_history` | Historique d’un appareil | `GET /api/assets/{id}/timeline` | `id`, `from`, `to`, `kinds`, `limit`, `cursor` | Qu’est-il arrivé à cet appareil, et quand ? |
| `device_locations` | Où un appareil est branché | `GET /api/assets/{id}/locations` | `id` | Où cet appareil est-il branché ? |
| `lookup_address` | Qui avait une adresse | `GET /api/lookup/address` | `ip`, `at` | Quel appareil avait cette adresse à ce moment-là ? |
| `list_alerts` | Alertes | `GET /api/alerts` | `since`, `until`, `device_id`, `unacknowledged`, `kind`, `limit`, `cursor` | Quelles alertes sont arrivées depuis hier, et lesquelles sont encore ouvertes ? |
| `alert_context` | Autour d’une alerte | `GET /api/events/{id}/investigate` | `id`, `window` | Que s’est-il passé d’autre sur cet appareil autour de cette alerte ? |
| `list_incidents` | Incidents | `GET /api/incidents` | `status`, `priority`, `since`, `site`, `limit`, `cursor` | Quels incidents graves sont ouverts depuis hier ? |
| `get_incident` | Un incident | `GET /api/incidents/{id}` | `id` | Que contient cet incident, et que fermerait sa résolution ? |
| `coverage_summary` | Couverture des outils de sécurité | `GET /api/coverage` | `control`, `state`, `site`, `criticality`, `limit`, `cursor` | Quels appareils critiques n’ont pas d’EDR ou ne sont pas analysés ? |
| `list_exposures` | Principales expositions du jour | `GET /api/exposures` | `limit`, `cursor` | Quels appareils faut-il regarder en premier aujourd’hui ? |
| `planned_device_counts` | Appareils prévus | `GET /api/planned-devices/counts` | aucun | Où en est le plan des appareils ? |
<!-- mcp-tools:end -->

Chaque réponse est une enveloppe : `tool`, un `notice` constant, `as_of` (l’heure de la lecture, UTC), `item` ou
`items`, `rows`, `total` quand la lecture le connaît, `truncated`, `next_cursor`, `suspicious` et `console_path` (où
se trouve l’enregistrement dans la console). Une page contient 25 lignes par défaut et 100 au plus ; un résultat fait
au plus 32 Kio (la réponse entière, qui le porte deux fois, 80 Kio). Une page qui dépasserait une borne s’arrête à la
dernière ligne qui tient et dit `truncated: true` avec un curseur pour la page suivante ; des lignes ne sont jamais
abandonnées en silence. `list_alerts` pagine par heure et identifiant (le `before_id` de la route, 4.9.0), il continue
donc à travers une seconde qui contient plus de 1 000 alertes ; `truncated: true` sans curseur reste pour le cas où
une lecture est coupée par la route elle-même (resserrez la question avec `since`, `until`, `kind` ou `device_id`). Un
texte de plus de 128 caractères est coupé et se termine par `…` ; sa ligne porte alors `shortened: true`. Un curseur
est lié à son outil, à ses arguments et à son jeton, et expire au redémarrage de DENIS ou au basculement de la paire
(« recommencez »).

## Ce qui n’est jamais disponible

Aucune écriture d’aucune sorte (pas même l’acquittement d’une alerte), aucune action, application, approbation, levée,
changement de port ou blocage, aucune décision Autopilot, aucun réglage, utilisateur ni jeton, aucun journal d’audit
ni registre d’appels, aucun export, sauvegarde, rapport ni métrique, aucun fichier de configuration conservé ni liste
de ces fichiers, rien au niveau des paquets ni d’enregistrements de flux, aucune route d’IA, aucune vue propre à une
personne, rien entre clients, rien qui récupère une adresse ou envoie quoi que ce soit où que ce soit.

## Limites et codes

* **Par jeton** : un appel d’outil compte 5 dans la fenêtre d’API du jeton de 300 par minute (au plus 60 appels d’outils par minute, et les autres requêtes du jeton partagent le même budget). Au-delà : `429 rate_limited`. Un appel refusé pour cause d’occupation (ci-dessous) compte tout de même.
* **Par processus** : au plus 4 appels d’outils à la fois dans tout le programme, 8 attendent, le suivant est `503 mcp_busy`. La borne est partagée par tous les clients d’une installation multi-clients ; un client peut occuper au plus 2 des 4 places en cours d’exécution.
* **Temps** : un appel d’outil se termine au bout de 10 secondes avec `mcp_timeout`.
* **Origine** : une requête avec un en-tête `Origin` qui n’est pas celui de la console (`localhost`, `127.0.0.1`, `[::1]`, les noms donnés avec `--allowed-host` ou `--public-url`, le nom enregistré d’un client) est `403 mcp_origin`. Cela refuse les envois depuis d’autres sites web ; cela ne peut pas arrêter une page au nom de laquelle la console a été chargée de répondre (réassociation DNS). La défense contre une page web est le jeton, qu’une page ne peut ni connaître ni joindre.

| Code | Où | Signification |
|---|---|---|
| `mcp_off` | 404 | MCP est désactivé. |
| `unauthenticated` | 401 | Aucun jeton, ou un jeton faux, expiré ou révoqué. |
| `mcp_token_only` | 403 | Une session, un opérateur ou le canal MSP : seulement un jeton fait pour MCP. |
| `mcp_token_rules` | 403 | Le jeton n’est pas `mcp:read` seul, lecteur, expirant dans les 90 jours. |
| `token_scope` | 403 | Un jeton à portée sans la zone `mcp`. |
| `mcp_origin` | 403 | Un `Origin` qui n’est pas celui de la console. |
| `rate_limited` | 429 | Le budget du jeton pour cette minute est épuisé. |
| `mcp_busy` | 503 | Trop d’appels d’outils à la fois dans DENIS. |
| `mcp_bad_argument` | erreur d’outil | Un argument est inconnu, du mauvais type ou hors de ses bornes. |
| `mcp_not_found` | erreur d’outil | Aucun tel enregistrement, ou aucun que ce jeton puisse lire. |
| `mcp_too_large` | erreur d’outil | Une seule ligne dépasse la borne : utilisez l’outil plus étroit ou un filtre. |
| `mcp_timeout` | erreur d’outil | La lecture a pris plus de 10 secondes. |
| `mcp_unavailable` | erreur d’outil | La lecture a échoué. |
| `mcp_cursor_invalid`, `mcp_cursor_expired` | erreur d’outil | Le curseur est d’une autre question ou d’un autre jeton, ou DENIS a redémarré : recommencez. |
| `mcp_log_unavailable` | erreur d’outil | Le registre des appels n’a pas pu être écrit, aucun résultat n’a donc été envoyé. |

**Métriques** (`/metrics`) : `denis_mcp_enabled`, `denis_mcp_calls_total{tool,outcome}`, `denis_mcp_refused_total{code}`, `denis_mcp_result_bytes_total`, `denis_mcp_truncated_total`, `denis_mcp_suspicious_values_total`, `denis_mcp_in_flight`, `denis_mcp_log_write_failures_total`.

Les erreurs de protocole portent les numéros de la spécification avec le code de DENIS dans `error.data` (`mcp_bad_request`, `mcp_header_mismatch`, `mcp_unsupported_version`, `mcp_unknown_method`, `mcp_bad_params`).

## Le registre de chaque appel

Chaque appel d’outil qui a atteint un outil est une ligne dans le **registre des appels**, écrite **avant** l’envoi de la réponse : une ligne qui ne peut pas être écrite fait abandonner le résultat, l’assistant reçoit `mcp_log_unavailable`, Santé affiche un avertissement et le journal d’audit reçoit une ligne `mcp.log_write_failed` par période de 5 minutes. Un appel avec un argument erroné est aussi une ligne (résultat `mcp_bad_argument`) ; la découverte, la liste des outils et les refus avant l’exécution d’un outil (désactivé, le jeton, l’origine, les limites) ne sont pas des lignes mais restent où ils ont toujours été (les lignes de refus du journal d’audit, les métriques).

Une ligne contient l’heure, l’identifiant et le libellé du jeton, l’outil, les **noms** des arguments, au plus 8 identifiants numériques (un appareil, une alerte, un incident), les lignes, les octets, si le résultat a été coupé, combien de valeurs ont été masquées, le code de résultat, la durée et le nom du client. **Jamais** une valeur renvoyée, un texte de recherche, une adresse, un curseur, un jeton ni l’adresse de l’appelant.

* **Où** : `<data directory>/tenants/<customer id>/mcp-calls/` (`default` pour une installation sans clients ; dossier en mode 700, fichiers en mode 600), un fichier par démarrage de DENIS, par jour UTC et par tranche de 8 Mio : `calls-<day>-<start>-<random>.jsonl`.
* **Pas dans une sauvegarde de base.** Ajoutez le dossier à votre sauvegarde de fichiers si vous voulez le conserver au-delà de l’ordinateur.
* **Conservé** 90 jours par défaut (7 à 730, sur la carte) ; au-delà de 256 Mio par client, les fichiers les plus anciens partent d’abord. Chaque suppression est une ligne d’audit `mcp.log_pruned`.
* **Inaltérable de façon détectable contre une modification du seul fichier** : chaque ligne porte le hachage de la précédente, et toutes les 5 minutes avec des appels, le journal d’audit reçoit une ligne `mcp.calls` par jeton avec le hachage de la dernière ligne. **Réglages, IA, Assistants qui lisent DENIS (MCP), Appels d’outils** liste les fichiers, montre leurs lignes et vérifie un fichier : `ok`, `broken_at` (la première ligne qui ne tient pas), `no_anchor` (aucune ligne d’audit ne la nomme encore) ou `cannot_tell` (l’autre ordinateur d’une paire à haute disponibilité l’a écrit). Quelqu’un qui peut modifier à la fois les fichiers et la base peut modifier les deux ; envoyer le journal d’audit vers un SIEM garde les ancres hors de la machine. Les lignes postérieures à la plus récente ancre (au plus 5 minutes) peuvent être coupées sans qu’on le remarque jusqu’à la suivante ; la ligne qui ferme un fichier (`mcp.log_closed`, écrite lors d’un arrêt ordinaire, ou au démarrage suivant après un plantage) est aussi une ancre (4.10.1).
* **Exporter** : un administrateur du client peut télécharger un fichier tel quel (audité `mcp.log_exported` ; quand cette ligne d’audit ne peut pas être écrite, le téléchargement est refusé, `503 mcp_audit_failed`). Un technicien MSP peut lister et vérifier les fichiers, pas lire leurs lignes ni les exporter (`403 mcp_remote_never`).

## Les risques qui restent (en mots simples)

* **Un texte caché peut tromper un modèle.** Les noms d’appareils, les bannières et les notes sont écrits par quiconque contrôle l’appareil. DENIS les place sous `observed`, les nettoie et masque ce qui ressemble à une instruction ; cela diminue la chance qu’un modèle suive un texte caché, cela ne la supprime pas (meilleure estimation : non mesurée pour ces outils).
* **D’autres outils dans le même assistant** peuvent envoyer ailleurs ce que DENIS a répondu ou agir dessus. DENIS ne peut ni les voir ni les limiter ; décidez quels outils côtoient DENIS dans le même assistant.
* **Le résumé d’un assistant n’est pas une preuve.** Il peut être faux, ancien ou incomplet ; les réponses disent quand elles ont été lues (`as_of`) et quand elles ont été coupées (`truncated`). Vérifiez dans la console ce qui compte.
* **Un jeton qui fuit lit jusqu’à sa révocation ou son expiration** (au plus 90 jours), dans ses sites. Gardez-le dans un fichier privé ou dans la configuration du client, lisible par vous seul.

## Dépannage

| Ce que vous voyez | Ce qu’il faut faire |
|---|---|
| `mcp_off` | Activez-le dans Réglages, Fonctions d’IA, Assistants qui lisent DENIS (MCP). |
| `unauthenticated` | Le jeton est faux, expiré ou révoqué : créez-en un nouveau. |
| `mcp_token_rules` / `mcp_token_only` | Utilisez un jeton avec `mcp:read` seul, lecteur, au plus 90 jours. |
| `mcp_log_unavailable` | Le dossier des appels ne peut pas être écrit : espace libre, propriétaire et mode de `mcp-calls/` (Santé le dit). |
| `mcp_busy`, `rate_limited` | Attendez un instant ; un assistant qui demande en boucle dépense la minute du jeton. |
| La passerelle dit `--url must be ...` | Utilisez `https://`, ou `http://127.0.0.1:<port>` pour une console sur le même ordinateur. |
| La passerelle dit `localhost does not resolve ...` | Votre ordinateur associe `localhost` ailleurs : donnez `127.0.0.1`. |
| Une erreur de certificat | Donnez l’autorité de la console avec `--ca`. |

## Ce qui retirera l’étiquette Expérimental

Tout ce qui suit, écrit ici avec ses éléments de preuve : une personne l’a utilisé avec deux vrais clients d’IA sur des ordinateurs ordinaires (l’un est Claude Desktop) ; la façon dont la passerelle gère la révision de protocole du client est confirmée, pas devinée ; le corpus d’injection a été passé dans un vrai client et ce que le modèle a fait est consigné ; l’examen de sécurité n’a rien trouvé d’ouvert ; une version a été utilisée avec la fonction activée.

<!-- source-sha256: bfefe20bd1ad34d6fa5a7012d725b660d5f3e7043049ec167365bb3acc2db68c -->
