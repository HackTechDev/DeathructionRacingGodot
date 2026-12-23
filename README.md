# Deathruction Racing

Prototype de jeu de course 3D orienté simulation, réalisé avec Godot 4.7 en GDScript typé. Vous affrontez jusqu'à cinq voitures IA sur trois circuits ou sur des tracés aléatoires, en course classique, à l'élimination ou à coups de pare-chocs, et vous pouvez les chasser, les fuir ou leur résister dans quatre arènes.

Les visuels sont des formes simples générées dans Godot, les sons et la musique sont synthétisés : le projet n'utilise aucun asset externe.

![Course en mode Deathruction au coucher du soleil, dans le premier virage](docs/capture.png)

| | |
|---|---|
| ![La Tumbler, turbo allumé, fonce sur une voiture dans une arène](docs/arene.jpg) | ![Voiture à l'arrêt aux stands du circuit Canyon](docs/stands.jpg) |
| **Démolition totale :** la Tumbler, turbo allumé | **Stands :** pneus neufs et réparations |
| ![Course dans la brume vue depuis l'habitacle](docs/habitacle.jpg) | ![Ralenti d'une voiture en feu percutée par la Tumbler](docs/ralenti.jpg) |
| **Vue habitacle :** dans la brume, sur un circuit aléatoire | **Ralenti :** les meilleurs moments après l'arrivée |
| ![Menu principal avec le tracé d'un circuit aléatoire](docs/menu.jpg) | ![Atelier : couleur, bandes, jantes et numéro](docs/atelier.jpg) |
| **Menu :** un numéro à partager pour chaque circuit aléatoire | **Atelier :** une décoration par voiture |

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
| Changer de vue : poursuite, capot, habitacle | C | R1 / RB |
| Regarder derrière (maintenir) | V | L1 / LB |
| Turbo (Tumbler) | Maj | X |
| Sauter (Tumbler) | E | B |
| Tirer à la mitrailleuse (Tumbler, maintenir) | X | Clic du stick droit |
| Mode photo | P | |
| Pause | Échap | Start |
| ABS | F1 | |
| Antipatinage | F2 | |
| Télémétrie | F3 | |
| Couper le son | M | |
| Afficher ou masquer le fantôme | G | |

Les lettres suivent la position des touches : ZQSD sur un clavier AZERTY, WASD sur un QWERTY. Les touches du clavier se changent dans **Options**, sauf celles de la pause et de la télémétrie. La manette n'a pas encore été testée avec du matériel réel.

## Modes de jeu

- **Classique :** le premier à l'arrivée gagne.
- **Deathruction :** chaque choc que vous infligez rapporte des points, une épave en rapporte plus, et les places à l'arrivée comptent aussi. Une voiture détruite repart réparée après trois secondes.
- **Élimination :** à chaque tour, la dernière voiture à passer la ligne est éliminée.
- **Arène :** pas de circuit ni de tours. Détruisez toutes les voitures d'une piste close, le plus vite possible. Elles vous fuient, et paniquent parfois quand vous les serrez de près.
- **Proie :** les rôles s'inversent. Toutes les voitures vous chassent, de plus en plus vite, et celles que vous poussez à la faute reviennent réparées. Survivez le plus longtemps possible.
- **Vagues :** des attaquants de plus en plus nombreux, solides et rapides, et aucune réparation pour vous. Détruisez-en le plus possible.

- **Démolition totale :** chacun pour soi. Les IA s'attaquent aussi entre elles, et la dernière voiture qui roule gagne. La tôle fatigue avec le temps : les chocs font de plus en plus mal.

Les quatre derniers modes se jouent dans l'une des quatre arènes : Ronde, Cage (minuscule), Stade (immense) ou Étoile (cinq branches). Le meilleur résultat est conservé pour chaque arène, mode, voiture, nombre d'adversaires et difficulté. Modifier une arène remet ses records à zéro.

## Fantôme et records

Votre meilleur tour est conservé pour chaque voiture sur chaque circuit, tous modes confondus. Il est rejoué par une voiture fantôme translucide, sans collision, et le HUD affiche votre écart avec elle au même endroit de la piste.

Les records sont rangés dans `user://records/`, dans le dossier de données du jeu, les options et la décoration des voitures dans `user://settings.cfg`, et les statistiques dans `user://stats.cfg`. Supprimez un fichier pour effacer son contenu. Modifier le tracé ou la largeur d'un circuit rend ses anciens records caducs.

## Avant et pendant la course

- **Réglages :** appui, répartition du freinage, longueur des rapports, motricité et suspension se règlent dans le menu, et sont conservés pour chaque voiture. Les records restent communs à tous les réglages d'un modèle.
- **Équipement de la Tumbler :** trois jauges, à côté des dégâts, montrent la réserve de turbo, la recharge du saut et l'échauffement de la mitrailleuse. En surchauffe, elle s'arrête le temps de refroidir. Le tir se corrige un peu vers une voiture proche de l'axe. Très solide, elle perd peu de solidité dans un choc, mais ses plaques de blindage s'arrachent. La mitrailleuse finit par partir aussi. Les touches sont rappelées au départ.
- **Atelier :** couleur, bandes, numéro et jantes, conservés pour chaque voiture.
- **Ciel :** matin, midi, coucher de soleil ou brume.
- **Circuit aléatoire :** dernier choix de la liste des circuits. Un même numéro donne toujours le même tracé : partagez-le pour courir sur le même. Chaque numéro a ses records et son fantôme.
- **Pneus :** ils s'usent en roulant, et surtout en glissant, jusqu'à perdre 30 % d'adhérence. Le menu les propose inusables, normaux ou fragiles. Autour des dégâts, en bas de l'écran, quatre repères montrent leur état.
- **Stands :** ils sont à droite, juste après la ligne de départ. Arrêtez-vous entre la ligne jaune et le mur : la voiture repart avec des pneus neufs et réparée, après 2,5 secondes ou plus selon les dégâts. Les IA s'y arrêtent aussi, sauf en Deathruction et en Élimination.
- **Ralenti :** à la fin, « Revoir les meilleurs moments » rejoue les épaves, les gros chocs et votre arrivée.
- **Mode photo :** depuis la pause ou pendant un ralenti, avec caméra libre et zoom. Les images vont dans le dossier Images, sous `Deathruction Racing`.
- **Ambiance :** le public réagit aux chocs près des tribunes et un speaker commente. La musique et le speaker se règlent dans les options.
- **Succès :** douze défis et vos statistiques, depuis le menu. Une épave vous est attribuée si vous avez touché la voiture dans les quatre secondes.
- **Options :** volumes, qualité graphique, plein écran, synchronisation verticale, caméra d'épave et touches. Elles s'ouvrent depuis le menu ou la pause. Si le jeu manque de fluidité, essayez la qualité basse.

## Contenu

- **Conduite :** couple moteur selon le régime, vraie rotation des roues avec patinage et blocage, boîte automatique, transferts de charge, appui, aspiration, ABS et antipatinage.
- **Voitures :** neuf modèles, en traction, propulsion ou quatre roues motrices : quatre berlines (Puce, Sprint, Rallye, Titan), un coupé (Mistral), un pick-up (Bison), un fourgon (Cargo), un buggy (Dune) et un blindé à turbine (Tumbler).
- **Dégâts :** avant, arrière et flancs s'abîment séparément, avec un effet sur la puissance, la direction et l'appui. La tôle se froisse au point d'impact. Les portières s'entrouvrent puis s'arrachent, les vitres cassent, et les frottements laissent des rayures et des étincelles. Une roue trop touchée s'arrache, et une voiture presque détruite prend feu.
- **Décor destructible :** pneus, chevrons, cônes, barrières et caisses volent en éclats, puis se remettent en place après 25 secondes.
- **Circuits :** trois tracés, modifiables dans l'éditeur, avec tribunes, garages, panneaux, végétation et bâtiments générés autour.
- **IA :** même physique que le joueur, cinq pilotes et trois niveaux de difficulté. Talonnez-les : sous pression, ils freinent trop tard, élargissent ou hésitent, selon leur sang-froid.
- **Course :** checkpoints à franchir dans l'ordre, chronos au millième, classement en direct, mini-carte et résultats.

## Créer ou modifier un circuit

1. Pour modifier un circuit, ouvrez une scène de `scenes/tracks/`. Pour en créer un, dupliquez-la d'abord : le nouveau fichier apparaîtra tout seul dans le menu.
2. Sélectionnez le nœud `Centerline`. Dans la vue 3D, déplacez les points et leurs poignées, ou servez-vous de la barre d'outils de la courbe pour en ajouter ou en supprimer. Le circuit se reconstruit aussitôt. La courbe reste fermée et à plat : les circuits n'ont pas de relief.
3. Sélectionnez le nœud racine pour changer le nom, la largeur, les murs ou la couleur du terrain. Le bouton **Arrondir toute la courbe** recalcule toutes les poignées, et **Inverser le sens** retourne le circuit. Ctrl+Z annule les deux.
4. Si un triangle jaune apparaît sur la racine, survolez-le : il signale un virage trop serré, deux portions trop proches ou une grille de départ ou des stands en virage.

Le premier point de la courbe est la ligne de départ. Prévoyez environ 50 m de ligne droite avant lui pour la grille, et 110 m après pour les stands. Ces derniers se déplacent ou se suppriment avec `pit_start` et `pit_length` sur la racine.

Le décor se replace tout seul derrière les murs. Le nœud `Scenery` règle le paysage (campagne ou désert), le nombre d'arbres et de bâtiments, et leur répartition (`layout_seed`). Le nœud `Props` place les objets destructibles dans les virages : décochez `is_enabled` pour les retirer.

## Créer ou modifier une arène

Les arènes sont dans `scenes/arenas/`. Dupliquez-en une pour en créer une nouvelle : elle apparaît dans le menu.

- Sur le nœud racine, réglez le nom, le rayon, l'enceinte et le nombre de branches (0 pour une arène ronde).
- `has_scenery` affiche ou retire les gradins et l'éclairage.
- Sous `Obstacles`, déplacez, dupliquez ou supprimez les piliers et les blocs : les voitures les contournent d'après leur `avoid_radius`. Laissez libre une bande de 20 m le long de l'enceinte, où les voitures démarrent.
- Sous `Props`, faites de même avec les objets destructibles, ou glissez-en d'autres depuis `scenes/props/`.

## Régler le jeu

| Emplacement | Contenu |
|---|---|
| `resources/cars/` | Physique, gabarit et solidité de chaque voiture |
| `scenes/bodies/` | Carrosseries |
| `resources/drivers/` | Niveau, sang-froid, style et voiture de chaque IA |
| `resources/skies/` | Lumière, ciel et brume de chaque moment de la journée |
| `resources/surfaces/` | Adhérence, traces et poussière des revêtements |
| `scenes/tracks/` | Circuits |
| `scenes/arenas/` | Arènes |
| `scenes/props/` | Objets destructibles |
| `resources/default_race.tres` | Course jouée quand on lance `scenes/race.tscn` directement |

Une voiture, un pilote ou un ciel ajouté dans son dossier apparaît aussi dans le menu.

### Créer un modèle de voiture

1. Dans l'éditeur, faites un clic droit sur `scenes/bodies/berline.tscn`, puis « Nouvelle scène héritée ». Déplacez, masquez ou ajoutez des pièces, sans renommer celles d'origine. Une pièce sans matériau prend la couleur de la voiture.
2. Sur la racine, réglez la collision de l'habitacle, les points de vue du conducteur, la position du moteur, celle de l'équipement et la liste des pièces ajoutées qui peuvent s'arracher.
3. Les pièces sont réunies au lancement en un maillage par matériau (`CarBatch`). Réutilisez les matériaux de `resources/materials/` : chaque matériau de plus coûte un dessin. Un script qui modifie une pièce doit ensuite appeler `car.batch.refresh()`.
4. Dupliquez un fichier de `resources/cars/`, choisissez la nouvelle scène dans `body_scene`, puis réglez la physique. Le groupe « Équipement » donne à n'importe quel modèle un turbo, un saut ou une mitrailleuse ; cette dernière demande aussi des canons dans la carrosserie.

## Exporter le jeu

Les modèles d'exportation de votre version de Godot doivent être installés (Éditeur > Gérer les modèles d'exportation). `GODOT` est inutile si `godot` est dans le PATH. Avec `--debug`, les scripts exportent une version de débogage.

### Linux

```sh
GODOT=/chemin/vers/godot tools/export_linux.sh
```

Le script crée dans `export/linux/` un exécutable autonome et une archive à partager, après avoir vérifié que le jeu démarre.

### Web

```sh
GODOT=/chemin/vers/godot tools/export_web.sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory export/web/DeathructionRacing
```

Ouvrez ensuite http://localhost:8000 : un navigateur refuse de lancer le jeu directement depuis le disque. Le script crée dans `export/web/` un dossier à héberger et une archive zip prête pour itch.io. Aucun réglage particulier du serveur n'est nécessaire.

Différences avec la version Linux :

- Le jeu est plus lent : il démarre en qualité graphique basse. Sur un ordinateur modeste, il peut passer au ralenti dans les carambolages : réduisez alors le nombre d'adversaires.
- Les bandes et les numéros des voitures ne s'affichent pas.
- Les photos arrivent dans les téléchargements du navigateur.
- Records et options restent dans le navigateur, et disparaissent si l'on efface ses données.

## Organisation

- `scenes/` : menu, voiture, circuits, course et terrain d'essai (`test_ground.tscn`)
- `scripts/` : code, réparti entre voiture, commandes, IA, circuit, arène, course, décor, objets destructibles, ralentis, statistiques, options, effets, sons et caméra
- `ui/` : HUD, mini-carte, menus et télémétrie
- `resources/` : réglages

## Suite du projet

- [FEATURES.md](FEATURES.md) : idées déjà réalisées
- [IMPROVEMENTS.md](IMPROVEMENTS.md) : idées à venir

## Licence

Distribué sous [licence MIT](LICENSE).
