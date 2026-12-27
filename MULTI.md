# Jeu en ligne : plan

Idée n° 13 d'`IMPROVEMENTS.md`. Rien n'est commencé : ce fichier fixe le principe et les étapes.

## Principe

Un mode à part, et non le jeu actuel rendu multijoueur. Adapter les 22 modes, la police, l'IA,
les armes et les replays coûterait des mois ; un mode dédié, avec ses cartes et ses règles,
évite presque toutes ces contraintes.

- Un joueur lance une partie en ligne : son jeu devient **hôte**, serveur et joueur à la fois.
- Les autres le **rejoignent** par son adresse, et roulent ensemble sur la même carte.
- Pas d'IA, de police, d'armes, de bonus, de météo changeante ni de replay au départ.
- Le code vit à part : `scenes/multi/` et `scripts/multi/`. Il réutilise `Car`, `CarController`,
  `ChaseCamera` et le décor, mais pas `GameSession`, `Race` ni `ArenaMatch`.

## Ce que le code existant offre

- `CarController` : toutes les commandes d'une voiture sont des champs simples (gaz, frein,
  direction…). Une voiture distante n'a besoin que d'un contrôleur qui les reçoit.
- `CarRecording` (`_pose_at`) : interpolation de position et de rotation, à reprendre pour
  afficher les voitures des autres.
- `GhostFile` et `SharedData` : modèle de validation de données reçues.
- `tests/simulate.gd` : parties sans affichage, base des tests réseau.

## Ce qu'on évite en restant à part

- Un seul `player_car` dans `GameSession`, et des tests `is PlayerController`.
- Pause et ralenti globaux (`get_tree().paused`, `Engine.time_scale`) : interdits en ligne.
- Hasard sans graine (IA, bonus, météo, onde de choc).
- Armes qui modifient directement les autres voitures.

## Technique

- **Transport** : `WebSocketMultiplayerPeer`, le seul qui marche aussi dans un navigateur
  (pas d'ENet sur le web). API haut niveau de Godot : `@rpc`, `MultiplayerSpawner`,
  `MultiplayerSynchronizer`.
- **Hôte** : version native seulement, un navigateur ne peut pas ouvrir de serveur. Les clients
  web se connectent en `wss://` (la page est en HTTPS) : il faudra un certificat TLS côté hôte,
  ou un relais.
- **Physique** : Jolt n'est pas déterministe d'une machine à l'autre. Pas de « lockstep » (seules
  les commandes échangées) : on échange des états.

## Étapes

### 1. Balade ensemble (chaque joueur fait autorité sur sa voiture)

- Écran « Jeu en ligne » : héberger (port) ou rejoindre (adresse, pseudo, voiture).
- Chaque joueur simule sa propre voiture et envoie sa pose à 30 Hz : position, rotation,
  vitesses, direction. L'hôte relaie aux autres.
- Les voitures des autres sont des corps cinématiques interpolés (`CarRecording`), extrapolés
  par leur vitesse en cas de retard.
- Contacts : la voiture locale bute sur les autres, sans dégâts. Simple, mais un choc ne pousse
  que celui qui le subit chez lui.
- Une carte dédiée, ouverte : grande place, rampes, boucle. Tirée d'une arène existante.
- Liste des joueurs connectés, arrivées et départs en cours de partie.

### 2. Règles simples, décidées par l'hôte

- Course à checkpoints lancée par l'hôte : départ commun, compte à rebours, classement.
- Jeu du chat ou roi de la colline, sur la même carte.
- L'hôte valide checkpoints et temps, à partir des poses reçues (vitesse plausible,
  ordre des points).

### 3. Contacts réels (l'hôte fait autorité sur toutes les voitures)

Seulement si les chocs entre joueurs comptent dans le jeu.

- Les clients n'envoient que leurs commandes ; l'hôte simule toutes les voitures.
- Chaque client prédit sa voiture et se corrige en douceur sur l'état reçu.
- Dégâts : l'hôte décide et envoie des événements (zone, niveau, roue arrachée) ; chaque client
  en tire la tôle froissée et les débris, qui restent visuels.

### 4. Plus tard

Armes, bonus, plusieurs cartes, IA simulée par l'hôte.

## Sécurité

- Valider chaque message reçu : types, tailles, plages (direction entre -1 et 1, positions
  finies…). Ne jamais décoder d'objets (`bytes_to_var` sans objets, comme `GhostFile`).
- L'hôte borne les poses reçues : pas de téléportation ni de vitesse impossible.
- Un nombre maximal de joueurs, et des pseudos filtrés.

## Questions ouvertes

- Nombre de joueurs visé (8 ?), et tenue en 4G.
- Hébergement : l'hôte chez un joueur demande d'ouvrir un port. Un serveur fixe (Godot sans
  affichage, `--headless`) serait plus simple pour les joueurs ; Godot n'existe pas pour FreeBSD.
- Mécanique propre au multijoueur à inventer, pour que le mode ait son intérêt.
