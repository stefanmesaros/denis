# Guide du testeur : aider à tester DENIS

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/community-testing.md) fait foi.*

**[Rejoignez notre communauté Discord →](https://discord.gg/QznSz2tCn)** pour poser des questions, comparer vos observations et partager ce que vous trouvez avec d’autres testeurs.

Merci de tester DENIS. Cette page explique comment l’installer, quoi essayer d’abord et comment signaler ce que vous trouvez de façon utile au développeur. Aucune expérience en programmation n’est nécessaire.

**Ce à quoi vous vous engagez.** DENIS Community est gratuit pour les réseaux personnels de 100 appareils au plus. Il est auto-hébergé : il tourne sur votre machine et votre trafic réseau reste sur votre réseau. Il n’a aucune télémétrie. Outre la vérification des mises à jour (`api.github.com` toutes les 6 heures, et `usedenis.com` seulement si GitHub est inaccessible ; `--no-update-check` la désactive), il récupère quelques listes de données et recherche les noms d’adresses extérieures ; aucune de ces requêtes ne dit comment vous utilisez DENIS. Voir [Sécurité](security.md#modèle-de-menace).

**L’état réel, en toute franchise.** Le [tableau d’état des intégrations du README](https://github.com/stefanmesaros/denis/blob/main/README.md#integration-status-what-is-validé-and-what-is-not) dit ce qui est validé et ce qui ne l’est pas. Les intégrations avec les pare-feu, les commutateurs, le cloud et les services d’annuaire ont été construites d’après la documentation des fournisseurs et des jeux d’essai. Certaines actions ont ensuite été vérifiées par le mainteneur sur du matériel réel ([Validation](nac/validation.md) nomme chacune) ; personne d’indépendant n’en a encore validé. Si vous avez un appareil, c’est exactement ce dont nous voulons entendre parler, et un rapport « ça n’a pas marché » est aussi utile qu’un « ça a marché ».

## 1. Installer

Pris en charge : Linux (x86-64 et ARM64, y compris Raspberry Pi OS) et macOS (Intel et Apple silicon). Il existe aussi une [image Docker](docker.md). Un collecteur Windows empaqueté n’existe pas encore.

* **Le coup d’œil le plus rapide, sans vrai réseau :** téléchargez le binaire pour votre plateforme depuis la [dernière version](https://github.com/stefanmesaros/denis/releases/latest) et lancez la démo (ci-dessous).
* **Service Linux permanent :** le programme d’installation signé, voir [Déploiement](deployment.md) :

  ```bash
  sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install
  ```

* **Docker :** `docker compose up demo` pour la démo ; la capture réelle nécessite le réseau de l’hôte, voir [Docker](docker.md).

Vérifiez la version que vous exécutez (il vous la faudra pour chaque rapport) : `denis --version`, ou l’en-tête de la console.

## 2. Lancez d’abord la démo

```bash
./denis demo --db demo.db load && ./denis serve --db demo.db --insecure-no-auth
```

Cela charge une entreprise fictive et sert la console sur votre seule machine, sans connexion et sans capture. Parcourez les pages Appareils, Alertes, Constats et Réseau pour voir ce que DENIS montre quand il fonctionne. Rien de ce que vous y faites ne touche un vrai réseau. Voir la [visite de la console](tour.md).

## 3. Testez sur votre vrai réseau

```bash
./denis run
```

Il écrit un mot de passe administrateur à usage unique dans `first-admin-password`, à côté de la base de données, et sert la console sur `https://localhost:8080` (certificat auto-signé par défaut).

**Ai-je besoin d’un port miroir (SPAN) ?** Un port miroir (SPAN), ou un TAP réseau, est **recommandé** parce que c’est le seul moyen pour DENIS de voir le trafic entre les *autres* appareils. Il n’est **pas obligatoire**. Sans lui, DENIS trouve tout de même les appareils grâce au trafic de diffusion et de multidiffusion qui atteint sa propre carte réseau (ARP, DHCP, mDNS, SSDP, LLDP) et à un balayage actif, ce qui suffit à la découverte des appareils. Avec un port miroir, vous obtenez en plus des références de trafic par appareil, qui parle à qui et les conversations industrielles (OT). Pour en utiliser un, configurez le miroir sur votre commutateur, choisissez l’interface sous *Réglages → Interfaces de capture* et démarrez avec `--flows` (ou `--profile ot` sur un réseau industriel). Détails : [Concepts › Visibilité](concepts.md#visibilité--ce-quon-voit-depuis-où).

Si rien n’apparaît, voir [Dépannage](troubleshooting.md) (droits de capture, mauvaise interface, isolation des clients Wi-Fi).

## 4. Quoi tester pendant les 30 premières minutes

1. **Découverte (5 min).** Ouvrez Appareils. Chaque appareil que vous connaissez est-il listé ? Y a-t-il des appareils que vous ne reconnaissez pas ? Comptez-les par rapport à la liste des clients de votre routeur.
2. **Empreintes (10 min).** Pour dix appareils, comparez le type, le fabricant et le système d’exploitation que montre DENIS avec la réalité. Ouvrez la page de l’appareil et lisez *Pourquoi cette supposition*. Signalez les erreurs (section 5).
3. **Matériel inhabituel (5 min).** Regardez en particulier l’IoT, les imprimantes, les caméras, les téléviseurs, les consoles de jeu, les concentrateurs domotiques, les boîtiers NAS, les contrôleurs industriels et tout ce qui est étrange. Ce sont les rapports les plus précieux.
4. **Carte du réseau (5 min).** Ouvrez Réseau → Carte. L’image correspond-elle à la façon dont votre réseau est réellement connecté ? Si vous avez des VLAN, sont-ils séparés comme vous l’attendez ? Si vous utilisez IPv6, vos appareils IPv6 sont-ils là et rattachés au bon appareil ?
5. **Alertes (5 min).** Regardez les premières alertes. Chacune montre les raisons de son score. Étaient-elles sensées, ou du bruit ? (Pendant les 24 premières heures, DENIS apprend ce qui est normal, les alertes sont donc limitées à dessein.)

Après le premier jour, revérifiez les nouvelles fausses alertes et notez s’il manque quelque chose que DENIS aurait dû signaler (par exemple un nouvel appareil qui rejoint le réseau, ou un appareil qui parle soudain à un endroit nouveau).

À plus long terme, les signaux utiles sont : l’usage du processeur et de la mémoire sur plusieurs jours, si la capture suit sur un réseau chargé, et si quelque chose plante ou redémarre. La page *Santé* affiche les avertissements.

## 5. Comment signaler ce que vous trouvez

Ouvrez un ticket sur [GitHub Issues](https://github.com/stefanmesaros/denis/issues/new/choose) et choisissez le modèle qui convient :

| Vous avez trouvé… | Modèle |
|---|---|
| Un plantage, une erreur ou quelque chose qui ne fonctionne pas comme documenté | **Bug report** |
| Un appareil avec le mauvais type, fabricant, système ou nom | **Incorrect device fingerprint** |
| Un pare-feu, un commutateur, le cloud, un annuaire ou une autre intégration, qui fonctionne ou non | **Integration testing feedback** |
| Quelque chose que DENIS devrait faire et ne fait pas | **Feature request** |
| Une vulnérabilité de sécurité | **Ne créez pas de ticket.** Voir [SECURITY.md](https://github.com/stefanmesaros/denis/blob/main/SECURITY.md) |

**Un faux positif** (une alerte qui n’aurait pas dû se déclencher) est un rapport de bug : dites quel type d’alerte, quel appareil (le type seul suffit), ce que listait le panneau des éléments de preuve, et pourquoi le comportement était normal. **Une détection manquante** est aussi un rapport de bug : dites ce qui s’est passé sur le réseau et ce que vous attendiez que DENIS dise.

### Informations utiles sur le matériel et les fournisseurs

Pour une empreinte erronée ou absente, voici ce qui aide le plus (tout est facultatif, partagez ce que vous pouvez) :

* La marque et le modèle réels de l’appareil, et sa version de micrologiciel si vous la connaissez.
* Ce que montre DENIS : type, fabricant, système et le texte *Pourquoi cette supposition* de la page de l’appareil.
* Les **trois premiers octets de l’adresse MAC** (par exemple `3C:5A:B4`). Cela identifie le fabricant sans identifier l’appareil. Il n’est pas nécessaire de partager l’adresse complète.
* La façon dont l’appareil se connecte : Wi-Fi, Ethernet, derrière un pont ou un répéteur, VLAN.
* Les ports ouverts ou les bannières de l’appareil si la page de l’appareil les montre.
* Pour un protocole inhabituel : le nom du protocole et une courte description de ce que fait l’appareil.

### Ce qu’il faut retirer avant de partager des journaux et des captures d’écran

Retirez ou floutez ce qui suit avant de publier quoi que ce soit. **Ne publiez jamais d’identifiants et ne joignez pas de captures de paquets non expurgées.** Si une capture est nécessaire, nous vous la demanderons en privé et vous dirons comment la tronquer.

* Les mots de passe, jetons et clés d’API, clés de licence, communautés SNMP, cookies de session, le contenu de `secrets.key` et le mot de passe administrateur à usage unique (le fichier `first-admin-password` ; avant la 4.7.0, DENIS l’écrivait dans le journal)
* Les adresses IP publiques (votre adresse WAN, les points d’accès VPN, les serveurs auxquels vous vous connectez)
* Les adresses MAC complètes (les trois premiers octets conviennent)
* Les noms et mots de passe de réseaux Wi-Fi, les noms d’hôtes et d’appareils qui vous identifient, vous, votre foyer ou votre entreprise, les noms d’utilisateurs et les adresses de courriel
* Les numéros de série, les noms de domaine de services internes et les identifiants de comptes ou de locataires cloud
* Tout ce qui, dans la barre d’adresse du navigateur ou l’en-tête de la console, montre un nom interne

Les adresses IP privées (`192.168.x.x`, `10.x.x.x`, `172.16–31.x.x`) peuvent rester.

Astuce : remplacez les valeurs par `<redacted>` plutôt que de supprimer la ligne, pour que la structure reste lisible.

## Autres façons d’aider

* Corrections de traduction : voir [CONTRIBUTING.md](https://github.com/stefanmesaros/denis/blob/main/CONTRIBUTING.md).
* Dites-nous ce qui vous a dérouté. La friction à la première installation est un bug valable.
* Rejoignez la [communauté Discord](https://discord.gg/QznSz2tCn) et dites aux autres testeurs ce qui a fonctionné sur votre matériel.

<!-- source-sha256: 1cece139c814d5524ed7a1472baa3743ac4f55c930652dc79ab7dfbc11d65d5d -->
