# Couverture des contrôles et historique de posture

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/coverage.md) fait foi.*

**Constats → Couverture** montre lesquels de vos appareils vos outils de gestion, d’annuaire, d’analyse et
de protection des postes connaissent, rapprochés par nom ou par adresse. **Constats → Posture** conserve les
chiffres que DENIS montre déjà ailleurs, une fois par jour, pour que vous voyiez si les choses s’améliorent,
et permet à un administrateur de fixer un objectif pour n’importe lequel d’entre eux.

DENIS n’installe pas d’agents, ne vérifie pas si un produit de protection des postes fonctionne réellement
et ne décide pas de votre politique. Il montre où les outils que vous payez déjà n’arrivent pas, et il est
explicite sur les cas où il ne peut pas le dire. Cette distinction est tout l’objet de la page :

* **Non géré** signifie que DENIS a cherché cet appareil dans cet outil et ne l’a pas trouvé. La cellule
  dit toujours ce qui a été cherché : « Aucun appareil nommé reception-pc dans Intune (synchronisé il y a 3 heures) ».
* **Aucune correspondance** signifie que DENIS n’avait rien pour chercher l’appareil (pas de nom utilisable, pas d’adresse). Ce n’est
  *pas* une lacune et ne lève jamais de constat d’un contrôle manquant ; c’est quelque chose à corriger dans vos
  données.

Toute intégration sur laquelle repose cette page est **Expérimentale** (voir l’étiquette *Expérimental* sur chaque
carte de source). Ce qui a été vérifié, et contre quoi, se trouve dans [ce qui a été vérifié](nac/validation.md).

## Contrôles et sources

| Contrôle | Répondu par | Couvert quand l’enregistrement correspondant… | En défaut quand… | S’applique à |
|---|---|---|---|---|
| **MDM** | Intune, Jamf Pro | existe et est à jour | Intune le signale comme non conforme (un appareil qu’Intune n’a pas encore jugé, ou qui est dans son délai de grâce, n’est pas compté) | ordinateurs, portables, mini-PC, clients légers, téléphones, tablettes |
| **Annuaire** | Entra ID, Active Directory | existe et est à jour | l’enregistrement Entra est seulement *enregistré* (registered), pas joint | ordinateurs, portables, mini-PC, clients légers, serveurs, machines virtuelles, serveurs de base de données, hyperviseurs |
| **Analyse des vulnérabilités** | Nessus / Tenable.io | le scanner a une analyse récente de l’adresse de l’appareil, même une qui n’a rien trouvé (4.11.0) | l’analyse la plus récente est plus ancienne que la limite (30 jours par défaut) | tout appareil avec une adresse, sauf les appareils industriels (ci-dessous) |
| **Protection des terminaux (EDR)** | Microsoft Defender for Endpoint | existe, à jour et intégré | le capteur n’est pas actif | ordinateurs, portables, mini-PC, clients légers, serveurs, machines virtuelles, serveurs de base de données |

L’inventaire cloud (Azure, AWS, GCP) est montré comme contexte sur un appareil mais n’est pas un contrôle. Le
propriétaire et l’état d’examen d’un appareil restent des constats (`critical_no_owner`, `unreviewed`), pas des colonnes de la matrice.

**Defender et la connexion partagée (4.10.1).** Quand l’import Defender utilise la connexion de la source Entra ID,
son adresse d’API doit être un hôte Microsoft Defender (`*.securitycenter.microsoft.com`, `*.security.microsoft.com`,
ou les mêmes noms sous `microsoft.us`) ; un réglage enregistré avec une autre adresse cesse de se synchroniser et le
dit. Avec ses propres identifiants, toute adresse `https://` peut être utilisée.

**Comment s’exécutent les importations (4.5.0).** Chaque importation (Active Directory, Jamf Pro, Defender for Endpoint, Azure, AWS, GCP, et
depuis la 4.6.2 aussi l’importation Entra ID / Intune, y compris pour *Synchroniser maintenant* et sur le leader HA seulement)
conserve l’enregistrement de sa dernière exécution : quand elle a été essayée pour la dernière fois, quand elle a réussi pour la dernière fois, sa dernière erreur et combien d’exécutions de suite ont
échoué. L’API des réglages de l’importation le renvoie (`last_run`, voir [API](api.md)), une synchronisation qui échoue sans cesse peut donc
être vue, et pas seulement dans le journal du serveur. Une seule synchronisation d’une source s’exécute à la fois ; un *Synchroniser maintenant* pendant que la synchronisation planifiée s’exécute répond
« A sync of this source is already running » (une synchronisation de cette source est déjà en cours). La synchronisation planifiée est due un intervalle après la dernière bonne exécution, aussi quand
cette exécution n’a rien trouvé (elle recommençait auparavant toutes les heures), et est retentée à la vérification horaire suivante après un
échec. Elle ne s’exécute que sur le leader HA. Une liste qui s’arrête trop tôt n’est pas considérée comme complète : une page sans lignes qui
nomme encore une page suivante est suivie, une liste plus longue que le plafond de pages, une page Jamf vide avant le total annoncé
et un lien de page suivante vers une autre adresse que celle configurée terminent la synchronisation par une erreur, et rien de cette source
n’est importé ni retiré. L’adresse du serveur Jamf doit être en `https://`, et un fichier de clé GCP doit nommer le point de terminaison de jeton
`https://…googleapis.com` de Google. Depuis la 4.6.2, la recherche Active Directory est paginée (500 objets par page), un
domaine avec plus d’ordinateurs que ce que le contrôleur de domaine renvoie en une réponse (1 000 par défaut) est donc importé ; plus
de 200 000 objets ordinateur sous le DN de base terminent la synchronisation par une erreur. Depuis la 4.7.0, une adresse `ldap://` (et non
`ldaps://`) est acceptée avec un avertissement dans la console : le mot de passe de liaison traverse le réseau en clair à chaque synchronisation. Le
réglage **I accept an unencrypted ldap:// address** (j’accepte une adresse ldap:// non chiffrée) ne fait que masquer cet avertissement ; il ne change rien d’autre. Les importations écrivent la table partagée
une à la fois, une importation ne retire donc jamais des lignes qu’une autre est en train d’enregistrer à ce moment-là.

Une source ne gère que certaines plateformes : Jamf, Apple ; Active Directory, Windows ; Defender, tout sauf
Android. DENIS lit la plateforme à partir de sa supposition du système d’exploitation (ou de celui que vous avez saisi).
Quand la plateforme est connue et qu’aucun outil activé pour le contrôle ne la gère, la cellule affiche
**Désactivé**, pas Non géré. Quand la plateforme est inconnue, tous les outils comptent.

Les appareils hors matrice sont l’hôte propre de DENIS, les doublons fusionnés et les appareils dont le statut est
*retiré*, *perdu* ou *volé*.

## Les neuf états d’une cellule

Jugés dans cet ordre ; le premier qui s’applique l’emporte.

| État | Signification |
|---|---|
| **s.o.** | le contrôle ne s’applique pas à cette sorte d’appareil (une caméra n’a pas de MDM) |
| **Désactivé** | aucun outil pour ce contrôle n’est activé, ou aucun d’eux ne gère la plateforme de cet appareil |
| **Inconnu** | tous les outils activés pour le contrôle sont périmés (rien synchronisé depuis deux fois leur intervalle plus une heure) ou n’ont jamais synchronisé. La cellule dit depuis quand. Pour l’analyse, aussi quand le scanner a l’appareil mais ne donne pas la date de l’analyse (4.11.0) : importer à nouveau le même résultat ne rend pas l’analyse récente |
| **Couvert** | un outil à jour a un enregistrement qui correspond à l’appareil |
| **En défaut** | couvert, mais l’outil dit que quelque chose ne va pas (voir le tableau ci-dessus). Quand plusieurs outils correspondent (Intune et Jamf), un seul Couvert l’emporte |
| **Exempté** | un administrateur a accepté le risque du constat que cette cellule lèverait, la cellule est donc affichée comme telle et comptée à part |
| **Ambigu** | le nom sous lequel l’appareil est connu convient à plus d’un appareil ou enregistrement dans au moins un outil à jour, il n’a donc été rapproché d’aucun d’eux |
| **Aucune correspondance** | l’appareil n’a ni nom utilisable (seulement un nom automatique, un UUID, `localhost`, un nom par défaut du fabricant) ni adresse pour le chercher |
| **Non géré** | DENIS a pu chercher l’appareil, et aucun enregistrement n’a correspondu |

Le **pourcentage de couverture** d’un contrôle est couverts ÷ (couverts + en défaut + non gérés). Aucune correspondance,
ambigu, inconnu, exempté et s.o. sont en dehors et montrés à côté, jamais cachés : le chiffre porte
sur ce qui a pu être vérifié.

Les appareils industriels (OT) affichent **s.o.** pour l’analyse sauf si un administrateur coche *Compter les appareils industriels
(OT) dans l’analyse des vulnérabilités* sous *Paramètres de couverture* sur la page Couverture : l’analyse
active peut perturber des automates fragiles. La même boîte règle l’ancienneté permise d’une analyse (de 1 à 365 jours).

## Comment un appareil est rapproché d’un enregistrement

Un seul mécanisme de rapprochement sert la vue de couverture et toutes les importations, la page CMDB, le panneau de l’appareil et la
matrice concordent donc. La première règle qui décide l’emporte :

1. **Adresse** (pour les enregistrements qui en portent une, comme un hôte de scanner) : exactement un appareil la
   détient actuellement. Les enregistrements Defender sont différents depuis la 4.10.1 : leur adresse est celle où
   l’ordinateur se trouvait en dernier, peut-être un réseau domestique ; leurs noms décident donc d’abord, et
   l’adresse ne compte que si aucun nom ne trouve d’appareil et que Defender y a vu l’ordinateur au cours du dernier
   jour.
2. **Nom complet**, exactement (casse et point final ignorés) : exactement un appareil et exactement un enregistrement dans cet outil.
3. **Nom court** : le premier libellé d’un nom (`reception-pc` de `reception-pc.contoso.local`), quand il
   est détenu par exactement un appareil et un enregistrement. Une correspondance de ce genre est étiquetée « mis en correspondance par nom court ».
   Active Directory enregistre des noms pleinement qualifiés tandis que DHCP annonce généralement le nom court,
   sans cette règle une source AD ne correspondrait donc presque jamais.
4. Un nom détenu par plusieurs appareils ou enregistrements est **ambigu**, et l’enregistrement ne correspond à aucun d’eux.
5. Sinon, aucune correspondance.

Rien n’est approximatif : ni distance d’édition, ni sous-chaîne, ni préfixe au-delà du premier libellé. Les noms d’un appareil
sont ce qu’il annonce (DHCP, mDNS) et, en dernier lieu, le nom saisi dans le registre. Un nom tapé
dans le registre n’est jamais la seule base d’un « Non géré » : un appareil qui n’annonce aucun nom
propre affiche Aucune correspondance. Les enregistrements qui ne correspondent à aucun appareil sont listés sous **Dans vos outils, non vus par DENIS**
(pour les utilisateurs qui peuvent voir tous les sites) ; ils sont souvent légitimes (un portable absent, un réseau que DENIS
ne surveille pas) et ne sont jamais comptés comme des lacunes.

## Géré par aucun outil

La question qu’un responsable de la sécurité pose en premier : *qu’y a-t-il sur mon réseau que rien ne gère ?* Sous Appareils, le
bouton **Géré par aucun outil** (et une tuile sur le tableau de bord, et la première étape de l’assistant de configuration) y répond
à partir de ce que DENIS sait déjà. Rien de nouveau n’est demandé au réseau ni à vos outils.

![Géré par aucun outil](../../docs/img/not-managed.png)

Chaque appareil reçoit l’une de cinq réponses, déduite de ses cellules et de ce qui le gère par ailleurs :

| Réponse | Ce qu’elle signifie |
|---|---|
| **Géré** | Un contrôle a l’appareil (couvert, ou un outil signale un problème avec lui), ou quelqu’un l’a saisi à la main, ou DENIS le lit lui-même par un commutateur ou un connecteur qui a répondu au cours des 7 derniers jours. |
| **Non géré** | Tous les contrôles qui pouvaient être interrogés l’ont été et l’appareil n’y est pas. Au moins un contrôle l’a cherché et ne l’a pas trouvé, et aucun des autres n’a été dans l’impossibilité de chercher. |
| **Impossible à dire** | Au moins un contrôle n’a pas pu chercher (pas de nom utilisable, un nom partagé avec un autre appareil, une source périmée), ou un commutateur ou un connecteur lié à l’appareil n’a pas été lu récemment. DENIS ne l’appelle jamais géré, ni jamais « non géré ». Il est montré en aussi grand que « non géré » : corriger un nom est généralement l’étape suivante. |
| **Aucun outil connecté** | Aucun outil n’est activé pour un contrôle qui s’applique à l’appareil. La réponse honnête pour une installation sans intégrations. |
| **Aucun outil applicable** | Aucun des quatre contrôles ne s’applique à cette sorte d’appareil (un automate, par exemple). |

Un risque accepté (une cellule *Exempté*) est jugé par ce qu’il masquait : un « non géré » accepté reste « non géré » et est
compté comme *risque accepté* ; un signalement de problème accepté signifie toujours qu’un outil a l’appareil. Un appareil qu’une personne a marqué
**examiné** (Appareils, « Marquer tous les appareils affichés comme connus ») quitte la liste et est compté à part ; « inclure les examinés » le ramène.

Chaque appareil a une fiche de preuves (dans la liste, et en haut du panneau de l’appareil) : depuis quand et comment DENIS l’a vu
(DHCP, mDNS, adresse, port de commutateur avec son ancienneté, VLAN, analyse active), à quoi il ressemble et pourquoi, à qui il parle
(ou que DENIS n’a aucun enregistrement, ce qui n’est pas la même chose que « personne » ; les 500 connexions les plus récentes sont lues,
donc pour un appareil qui en a davantage le nombre est « au moins » et un contact Internet qui n’en faisait pas partie est « inconnu », un
`talks_to_internet` vide dans le CSV), une ligne par contrôle disant ce qui a été cherché
et quand, ce qui pourrait le gérer (quels outils connecter, et si l’appareil peut être lu comme équipement réseau),
et son propriétaire. Attribuez un propriétaire aux appareils sélectionnés depuis la liste ; c’est le champ propriétaire ordinaire. La liste peut être
filtrée par réponse, texte, propriétaire (ou sans propriétaire), site et examiné, et exportée en CSV pour un ticket.

Comme toute source ici, c’est Expérimental : vérifiez quelques réponses avant de vous y fier.

## Constats

| Constat | Gravité | Levé pour |
|---|---|---|
| `critical_unmanaged` | moyenne | un appareil noté élevé ou critique qui est *non géré* ou *en défaut* dans le MDM ou l’EDR |
| `not_vulnerability_scanned` | faible | un appareil *non géré* ou *en défaut* dans l’analyse |
| `coverage_unmatched` | info | un appareil *sans correspondance* ou *ambigu* quelque part : des noms à corriger |

Aucun n’est levé à partir d’Inconnu, Désactivé ou s.o., et un nom manquant ne crée jamais de lacune. Comme tout constat,
ils reçoivent une instance par appareil, peuvent porter un élément de travail et peuvent voir leur risque accepté : la cellule de la matrice
affiche alors **Exempté**. Ils ne créent aucune exposition.

Un tel constat ouvert reste ouvert tant que la cellule est **Inconnu** : un outil qui n’a pas synchronisé n’est pas une
correction, le constat n’est donc pas résolu (et un élément de travail sur lui n’est pas vérifié) tant qu’une synchronisation récente ne le dit pas.
De même, tout constat qu’un élément de travail attend reste ouvert tant que son appareil n’a pas été vu depuis une semaine : un
appareil qui a été éteint n’est pas un appareil réparé. (Sans élément de travail, un constat d’un appareil non
vu depuis une semaine se résout comme avant.) Depuis la 4.5 aussi : un élément de travail vérifié par rapport au registre n’est vérifié que tant que son appareil est en ligne
(un appareil hors ligne reste *en attente*, comme le faisait déjà la vérification du comportement) ; depuis la 4.10.1, un contrôle de comportement portant sur un contact
avec un autre appareil local n’est vérifié que si DENIS a enregistré du trafic de l’appareil avec des appareils locaux au cours du
dernier jour, car le trafic vers Internet n’en dit rien ; depuis la 4.11.0, les jours d’une vérification de
comportement ne comptent que le temps où l’appareil était en ligne et où DENIS enregistrait son trafic, et une
nouvelle analyse d’une adresse que l’appareil n’a plus ne prouve rien (elle est refaite à la nouvelle) ; une lecture
de bannière qui ne ramène rien alors que
le port de la bannière est toujours ouvert (un délai dépassé) conserve les bannières lues auparavant, `eol_software`,
`kev_software`, `ai_server_open` et
similaires ne se résolvent donc pas sur une lecture échouée ; et un appareil avec plusieurs CVE activement exploitées a une instance `kev_software`
par CVE (chacune s’ouvre et se corrige à part ; les instances de la 4.4 et antérieures, une par appareil, se résolvent une fois et les
instances par CVE s’ouvrent à leur place). La date « depuis » de la page Constats est le début de l’instance ouverte la plus ancienne de cette
sorte sur les appareils listés.

L’importation Entra ID / Intune est due d’après sa propre dernière synchronisation : Active Directory, Jamf, Defender
et les clouds gardent leurs lignes dans la même table mais synchronisent à leurs propres intervalles et ne la
retardent pas. L’importation du scanner de vulnérabilités récupère tout d’abord et n’enregistre que lorsque le
téléchargement entier a réussi, une synchronisation qui échoue à mi-chemin conserve donc les lignes précédentes (et
est retentée à la vérification horaire suivante) ; un constat n’est fermé que lorsque **la même analyse** a tourné de
nouveau et ne le liste plus (4.10.1 ; avant, l’analyse la plus récente, de quelque type que ce soit, qui listait
l’hôte remplaçait tout). Une analyse de découverte, ou l’analyse d’un seul plugin, ne fait donc plus paraître corrigés
les résultats d’une analyse complète. La conséquence : un problème que vous avez corrigé reste ouvert jusqu’à ce que
l’analyse qui l’a trouvé tourne de nouveau, ou jusqu’à ce que vous supprimiez cette analyse sur le scanner. Un constat
listé par plusieurs analyses est montré une fois, avec la date de la plus récente. DENIS lit les 20 dernières analyses
terminées ; les constats d’une analyse listée qui est en cours ou n’a pas été lue restent tels quels.

## Historique de posture

Une fois par jour, peu après minuit (après 00 h 15, heure locale de la console), DENIS écrit une ligne par site
qui a des appareils, plus une pour tous les sites ensemble, chacune calculée à partir de ses propres appareils (une médiane ou un
pourcentage n’est pas une somme). Si la console était arrêtée à minuit, elle prélève l’échantillon à sa première occasion
de la journée ; un jour où elle était arrêtée entièrement n’a pas de ligne et le graphique montre un trou. L’historique commence avec
la fonction et n’est jamais reconstruit. Les lignes sont conservées 1 100 jours. Les administrateurs peuvent appuyer sur
*Relever un échantillon maintenant* pour remplacer les lignes du jour, par exemple après un grand nettoyage. Quand la tâche des constats
ne s’est pas achevée depuis plus d’une heure (la page Santé la nomme), l’échantillon quotidien l’attend
au lieu d’enregistrer les comptes du jour où elle a échoué. Les données de démonstration ne comptent que dans les lignes propres
des sites de démonstration (voir [données de démonstration](operations.md#données-de-démonstration-et-repartir-de-zéro-effacer-toutes-les-données)).

Un chiffre qui ne s’applique pas un jour donné est **absent**, jamais 0 : aucune correction vérifiée en 30 jours, ou un
contrôle pour lequel rien n’est activé. Il n’y a pas de score composite et aucun chiffre n’est pondéré par rapport
à un autre.

| Indicateur | Signification | Mieux |
|---|---|---|
| Appareils | les appareils du registre (hors cet hôte, non fusionnés, non retirés) | – |
| Appareils qui n’ont pu être identifiés / que personne n’a examinés / critiques sans propriétaire | les constats ouverts de cette sorte, risque non accepté | plus bas |
| Appareils avec un constat de gravité élevée | les appareils avec un constat ouvert élevé ou critique | plus bas |
| Appareils avec une vulnérabilité activement exploitée | les appareils de la liste d’exposition pour une vulnérabilité activement exploitée | plus bas |
| Appareils exécutant un logiciel non pris en charge | les constats `eol_software` ouverts | plus bas |
| Appareils sur la liste d’exposition | voir le tableau de bord | plus bas |
| Incidents ouverts | pas encore acquittés | plus bas |
| Violations de segmentation des 7 derniers jours | les alertes au-dessus d’info | plus bas |
| Éléments de travail ouverts / en retard | tout sauf vérifiés / au-delà de l’échéance | plus bas |
| Nombre médian de jours jusqu’à une correction vérifiée | sur les éléments vérifiés au cours des 30 derniers jours | plus bas |
| Couverture par contrôle (MDM, annuaire, analyse, EDR) | le pourcentage de couverture | plus haut |
| Non gérés / impossibles à chercher, par contrôle | les cellules dans ces états (aucune correspondance et ambigu ensemble) | plus bas |

Quand la définition d’un chiffre change (ou qu’un chiffre est ajouté), DENIS relève sa version des indicateurs, et les
graphiques marquent le premier jour compté de la nouvelle façon, un changement de définition n’est donc jamais pris pour une tendance.

## Objectifs

Un administrateur peut fixer une cible pour un indicateur sur un site (ou tous les sites), facultativement avec une date.
Un objectif est **atteint** quand la valeur est égale ou inférieure à la cible (pour un chiffre où plus bas est mieux) ou égale ou
supérieure (plus haut est mieux). À côté de chaque objectif, DENIS montre la valeur du jour, s’il est atteint, la
variation sur 7 et 30 jours et, quand il y a une échéance, une phrase simple sur le rythme, issue de la droite
ajustée aux 30 derniers échantillons (au moins 7 sont nécessaires) : « At the current pace (−0.4 a day) this reaches 5
around 12 November, after the due date of 1 November. » (au rythme actuel, la valeur atteint 5 vers le 12 novembre, après l’échéance du 1er novembre), ou « Moving away from the target. » (s’éloigne de la cible), ou « Not
enough history yet » (pas encore assez d’historique). Il n’y a pas de probabilités. Les objectifs servent uniquement à l’affichage : rien n’est notifié quand
l’un d’eux cesse d’être atteint. Un chiffre qui mesure une taille (le nombre d’appareils) ne peut pas avoir d’objectif.

Les objectifs et la ligne de tous les sites ne sont visibles que pour les personnes qui peuvent voir tous les sites ; les autres voient
les sites qu’elles peuvent lire.

## API

Les points de terminaison sont listés dans [la référence de l’API](api.md) : `GET /api/coverage`,
`GET /api/coverage/unmatched`, `GET /api/assets/{id}/coverage`, `GET /api/unmanaged`, `GET /api/export/unmanaged.csv`, `GET /api/assets?management=`, `GET`/`PUT /api/coverage/settings`,
`GET /api/posture`, `POST /api/posture/sample` et les points de terminaison des objectifs sous `/api/posture/goals`.
Les constats de détection sont listés dans [Règles de détection](detection-rules.md).

<!-- source-sha256: cd5cf80f70ccfbc831f6e41c9da3059fa39adfe35e2f83bff439d93c04e02a9f -->
