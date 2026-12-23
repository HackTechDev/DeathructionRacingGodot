# Deathruction Racing

Prototype de jeu de course 3D orienté simulation, réalisé avec Godot 4.7 en GDScript typé. Vous affrontez deux voitures IA sur un circuit fermé, en trois tours.

Tous les visuels sont des formes simples générées dans Godot : le projet n'utilise aucun asset externe.

![Trois voitures dans le premier virage, avec le HUD et la mini-carte](docs/capture.png)

## Lancer le jeu

Il faut [Godot 4.7](https://godotengine.org/download) ou plus récent, en version standard (sans .NET).

```sh
git clone https://github.com/HackTechDev/DeathructionRacingGodot.git
cd DeathructionRacingGodot
godot --path . --import   # une seule fois, après le clonage
godot --path .
```

Remplacez `godot` par le chemin de votre exécutable. Vous pouvez aussi importer `project.godot` dans l'éditeur, puis appuyer sur F5.

## Commandes

| Action | Clavier | Manette |
|---|---|---|
| Accélérer | ↑ ou Z | Gâchette droite |
| Freiner, puis reculer à l'arrêt | ↓ ou S | Gâchette gauche |
| Tourner | ← → ou Q D | Stick gauche |
| Frein à main | Espace | A |
| Replacer la voiture | R | Y |
| Pause | Échap | Start |
| ABS | F1 | |
| Antipatinage | F2 | |
| Télémétrie | F3 | |

Les lettres suivent la position des touches : ZQSD sur un clavier AZERTY, WASD sur un QWERTY. La manette n'a pas encore été testée avec du matériel réel.

## Contenu

- **Conduite :** couple moteur selon le régime, boîte automatique à 5 rapports, transferts de charge, appui aérodynamique, ABS et antipatinage.
- **Surfaces :** bitume, bordures et herbe, avec une adhérence calculée sous chaque roue.
- **Circuit :** route, bordures et murs générés depuis une courbe modifiable dans l'éditeur.
- **IA :** même voiture et même physique que le joueur, avec trajectoire, freinage anticipé et dépassements.
- **Course :** checkpoints à franchir dans l'ordre, chronos au millième, classement en direct, mini-carte et écran de résultats.

## Régler le jeu

| Fichier | Contenu |
|---|---|
| `resources/default_race.tres` | Circuit, nombre de tours, adversaires, place sur la grille |
| `resources/default_car.tres` | Physique de la voiture |
| `resources/drivers/` | Niveau et style de chaque IA |
| `resources/surfaces/` | Adhérence des revêtements |
| `scenes/track.tscn` | Tracé (nœud `Centerline`), largeur, murs |

## Organisation

- `scenes/` : voiture, circuit, course et terrain d'essai (`test_ground.tscn`)
- `scripts/` : code, réparti entre voiture, commandes, IA, circuit, course et caméra
- `ui/` : HUD, mini-carte, menus et télémétrie
- `resources/` : réglages

## Licence

Distribué sous [licence MIT](LICENSE).
