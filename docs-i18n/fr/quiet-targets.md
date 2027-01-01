# Cibles silencieuses (expérimental)

> *Traduction automatique, non relue par un locuteur natif. La [page en anglais](../../docs/quiet-targets.md) fait foi.*

Une cible silencieuse est une adresse qu’aucun appareil n’a, ou un port TCP d’un appareil que rien ne devrait
utiliser. Vous la nommez ; à partir de là, DENIS vous prévient quand quelqu’un la demande. Un programme qui cherche
des appareils sur le réseau trouve une telle adresse en les demandant toutes, et quelqu’un qui se trompe en tapant une
adresse la demande par accident.

**DENIS ne répond rien et ne change rien sur le réseau pour une cible silencieuse.** Il remarque seulement la demande.
Il ne lance jamais d’action à cause d’elle : une adresse d’expéditeur peut être fixée par quiconque envoie la trame,
une demande ne prouve donc pas quel appareil l’a envoyée.

Les cibles silencieuses sont arrivées avec la 4.11.0. Elles sont expérimentales et désactivées par défaut : essayées
avec du trafic enregistré et fabriqué à la main, pas encore sur des réseaux de clients.

## Les activer

1. *Réglages → Capture → Cibles silencieuses → Activer…*. DENIS demande votre mot de passe. Seul un administrateur de
   toute l’installation voit cette carte ; la liste n’est montrée à personne d’autre.
2. La règle *Cible silencieuse touchée* est nouvelle, elle attend donc sur la page *Règles* que vous l’activiez. La
   carte le dit tant qu’elle attend.
3. *Ajouter une cible silencieuse*.

## Choisir une cible

* **Une adresse.** Elle doit se trouver dans un réseau que DENIS surveille sur ce site, et aucun appareil ne doit
  l’avoir. DENIS refuse les adresses propres au réseau, sa propre adresse, celle d’un routeur et celle d’un agent.
  **Choisissez-en une hors de toute plage DHCP :** DENIS ne connaît pas les plages. Quand un appareil reçoit l’adresse
  plus tard, la cible n’est plus surveillée et la liste le dit. Tant que DENIS ne peut pas lire sa liste d’appareils,
  il ne sait pas qui a l’adresse : il ne signale rien et compte la demande.
* **Un port.** Choisissez l’appareil et un port TCP que rien n’y utilise. DENIS ne voit les connexions entre appareils
  locaux que tant qu’il les enregistre (*Réglages → Capture → Interface réseau*), et seulement là où le trafic lui parvient,
  par exemple par un port miroir. Quand vous fusionnez l’appareil avec un autre, la cible passe à l’appareil qui
  reste.
* **IPv6.** Nécessite `--ipv6`. Personne ne parcourt tout un réseau IPv6, choisissez donc une adresse que quelqu’un
  pourrait deviner (une adresse basse) ou lire quelque part. Un commutateur peut ne transmettre une demande IPv6
  qu’aux ports qui l’ont demandée ; un capteur sur un port ordinaire ne la voit alors pas, un port miroir si
  (meilleure estimation, non essayé sur de vrais commutateurs).

Vous pouvez nommer 32 cibles. Nommez les appareils qui en cherchent d’autres à dessein, comme un outil d’inventaire,
sous *Appareils pouvant demander sans alerte*, ou utilisez *Autoriser cet appareil pour cette cible* sur une alerte.

## Ce que dit l’alerte

| Ce qui a été vu | Score |
|---|---|
| L’adresse a été demandée (ARP, ou découverte de voisins IPv6) | 40 |
| Une connexion au port a été tentée | 50 |
| Une connexion au port a été acceptée par l’appareil | 60 |

Le score n’atteint jamais « élevé », quel que soit le poids de la règle. Un canal qui n’envoie que les alertes
importantes l’envoie quand même. Il y a au plus cinq alertes par cible en une heure, une pour chaque expéditeur, et au
plus vingt en tout ; le reste est compté.

L’alerte nomme l’appareil que la demande a donné comme expéditeur, avec l’interface et le VLAN quand ils sont connus.
Elle ne fait jamais partie d’un incident. Un incident du même appareil la montre sous *Vu aussi* ; fermer l’incident
ne ferme pas l’alerte.

## Qui ne lève jamais d’alerte

DENIS lui-même et ses agents, la passerelle, les routeurs et les points d’accès, et les appareils que vous avez
autorisés. Ils sont comptés sur la carte. Une demande d’un routeur signifie que celui qui a demandé est au-delà, et
DENIS ne peut pas dire qui. Un appareil n’est ici un point d’accès, un routeur ou un pare-feu que lorsqu’une personne
a saisi ce type ; la propre supposition de DENIS ne compte pas, car elle repose sur ce que l’appareil dit de lui-même.
Dans une installation à [haute disponibilité](high-availability.md), DENIS ne connaît pas l’adresse matérielle de
l’autre nœud : autorisez cet appareil s’il demande une cible.

Une adresse matérielle pour laquelle DENIS n’a pas encore d’appareil est comptée et non signalée.

## Ce que DENIS peut voir

Pour chaque cible, la carte dit **Demandes**, **Connexions** ou **Impossible à dire**. *Impossible à dire* signifie
que DENIS n’y a vu aucune demande, ou aucune connexion, d’aucune sorte au cours du dernier jour. Alors « rien vu » ne
dit rien.

* Une adresse n’est demandée que sur son propre segment de réseau. Une demande d’un autre segment arrive comme une
  demande du routeur.
* Une demande dont l’interface n’est pas connue, ou qui vient d’un agent antérieur à la 4.11.0, est comptée et ne lève
  pas d’alerte.
* Une adresse appartient à un réseau d’un site. La même adresse dans un autre [réseau séparé](multi-tenancy.md) est
  une autre adresse.
* Quelqu’un qui envoie énormément de demandes peut en cacher une : DENIS suit au plus 128 adresses (32 pour IPv6) d’un
  expéditeur en cinq secondes, 50 000 expéditeurs à la fois, et 1 000 observations entre deux évaluations.
* La part d’un client dans une installation n’a pas de capture propre ; ses cibles sont surveillées par ses agents.
* Avec le poids de la règle à 0, rien n’est regardé et rien n’est compté.
* Les compteurs sont gardés en mémoire et repartent de zéro quand DENIS démarre.

## Qui voit quoi

La liste est pour les administrateurs de l’installation. Elle n’est dans aucun export, n’est pas lisible avec un jeton
d’API, n’est pas un outil pour les assistants IA, et un MSP ne peut pas la lire par sa liaison. Une alerte nomme la
seule cible dont elle parle et va là où vont vos alertes : à vos canaux, à votre SIEM et, si vous les utilisez, à un
MSP et aux fonctions d’IA. Chaque modification est dans le journal d’audit avec le numéro de la cible, sans son
adresse.

<!-- source-sha256: 602d4fd4545ffa90b2973c7a00c15cecf67db078fe71f723fed5975a4254171b -->
