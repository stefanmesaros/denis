# Personnalisation en marque blanche

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/branding.md) fait foi.*

Un administrateur peut donner au portail l’apparence du produit du client : **Réglages → Personnalisation**.

| Réglage | Effet |
|---|---|
| Nom du produit | Titre de l’onglet du navigateur, en-tête, page de connexion, rapport imprimé. Jusqu’à 40 caractères. |
| Couleur d’accent | Boutons, onglets sélectionnés, graphiques, titres des rapports. Le texte dessus devient noir ou blanc automatiquement pour rester lisible. « Utiliser le bleu par défaut » la réinitialise. |
| Thème par défaut | **auto** suit le réglage clair/sombre de l’appareil, **Jour** et **Nuit** en imposent un. Il s’applique aux personnes qui n’ont pas choisi de thème elles-mêmes ; le bouton ◐/☀/☾ de l’en-tête le remplace toujours pour ce navigateur. |
| Langue par défaut | La langue de la console pour les personnes qui n’en ont pas choisi une (voir ci-dessous). |
| Message de connexion | Remplace le slogan sous le nom sur la page de connexion (jusqu’à 300 caractères). |
| Logo | PNG, JPEG, GIF ou WebP, au plus 256 Ko. Affiché dans l’en-tête, sur la page de connexion et sur le rapport imprimé. |

## Langues

La console parle **anglais, allemand (Deutsch), français, espagnol (Español) et slovaque (Slovenčina)**. L’anglais est la langue par défaut. Chacun peut changer de langue avec le sélecteur de l’en-tête (ou sur la page de connexion) ; le choix est mémorisé dans ce navigateur. Un administrateur définit la **langue par défaut** sous *Réglages → Personnalisation* : elle s’applique aux personnes qui n’en ont pas choisi une. La documentation intégrée suit la langue de la console pour son menu et son en-tête ; les pages elles-mêmes sont en anglais.

Ce qui est traduit : chaque menu, bouton, libellé, boîte de dialogue, message, les règles de détection et leurs réglages, les constats et ce qu’il faut faire à leur sujet, les conseils affichés avec les alertes, la vue de conformité, ainsi que les noms des types d’appareils et des icônes. Ce qui ne l’est pas : le texte d’une alerte elle-même (par exemple « Entrance camera contacted known-bad address … ») et ses lignes « Pourquoi ce score », car elles sont enregistrées en anglais au moment où l’alerte est levée et le restent dans la base de données, le journal d’audit et ce qui est envoyé à Slack, par courriel ou à un SIEM ; les noms que vous saisissez ; et les messages d’erreur de l’API, dont les plus courants sont traduits dans la console. Les dates et les nombres suivent la langue.

## À savoir

* **Les logos SVG sont refusés.** Un SVG peut contenir du script et le logo est servi depuis l’adresse même du portail, seules les vraies images matricielles sont donc acceptées. Le type de fichier est déterminé d’après le contenu du fichier, pas d’après son nom.
* La personnalisation est **lisible sans se connecter** (la page de connexion en a besoin) et ne contient rien d’autre que les éléments ci-dessus. Seuls les administrateurs peuvent la modifier, et chaque modification est écrite dans le journal d’audit.
* Toutes les valeurs sont affichées en texte brut, jamais en HTML.
* Une couleur d’accent très claire sur le thème de nuit (ou très sombre sur le thème de jour) peut être difficile à lire ; choisissez une couleur moyenne si vous autorisez les deux.
* API : `GET /api/branding` (public), `PUT /api/branding` (admin, JSON), `PUT|DELETE /api/branding/logo` (admin, corps d’image brut). Voir la [référence de l’API](api.md).

<!-- source-sha256: eea1dc7b8bc19ffe0e2efb4ef492a5039f8a4d9a18bd06e19dc1d85f463bbb2c -->
