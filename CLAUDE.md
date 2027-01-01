# CLAUDE.md

Consignes pour Claude Code dans ce dépôt. Le README décrit le jeu, ses modes et la création de contenu ; ne pas le recopier ici.

## Projet

Jeu de course 3D en GDScript typé, Godot 4.7 (version standard, sans .NET), physique Jolt à 120 Hz. Aucun asset externe : formes, sons et musique sont générés. Garder cette règle.

## Commandes

`GODOT` désigne l'exécutable Godot s'il n'est pas dans le PATH.

```sh
"$GODOT" --path .                      # jouer
tools/play.sh                          # jouer, avec le Godot le plus récent trouvé, import compris
"$GODOT" --headless --path . --import  # après un clonage, ou l'ajout d'un `class_name`
"$GODOT" --headless --path . res://scenes/race.tscn --fixed-fps 60 --quit-after 1500  # charger une scène
tools/test.sh                          # tests ; --quick ou un motif pour en lancer une partie
tools/export_linux.sh                  # export Linux
tools/export_windows.sh                # export Windows, depuis Linux
tools/export_web.sh                    # export web
tools/build_website.sh                 # exports, puis copie dans ../DeathructionRacing_website
tools/effects_cost.sh                  # coût de chaque effet graphique ; ouvre une fenêtre
```

Après une modification, lancer `tools/test.sh --quick` puis les simulations des modes touchés (`tools/test.sh "simulate 3"`), et toute la suite avant de conclure. Un avertissement de Godot vaut un échec. `--headless` ne vérifie pas le rendu.

- `tests/unit/` : un fichier par sujet, méthodes `test_…` découvertes toutes seules.
- `tests/simulate.gd` : une partie par mode, avec variantes ; les compléter dans `tools/test.sh`.
- `tests/screens.gd` : menu et éditeurs.
- `tests/walls.gd` : ni tôle ni débris ne traversent les murs.
- `tests/steering.gd` : chaque voiture tourne vite et sans hésiter, dans les deux styles de conduite.
- `tests/ram.gd` : le bélier de la Tumbler repousse sa voisine, et prend appui sur les murs sans les traverser.
- `tests/weapons.gd` : l'arme propre à chaque voiture a un effet.
- `tests/unstick.gd` : braquer à l'opposé d'un mur qu'on frotte en décolle la voiture.
- `tests/slowdown.gd` : une voiture abîmée va moins vite, où que soient les dégâts.
- `tests/loop.gd` : le looping se passe, et aucune voiture ne se coince sous ses pieds.

Lancer le jeu écrit dans `user://` (records, championnat, options, statistiques). Hors de `tools/test.sh`, qui s'en charge, isoler ces données en définissant `XDG_DATA_HOME` et `XDG_CONFIG_HOME` vers un dossier temporaire.

## Architecture

- `RaceConfig` décrit une partie. Le menu la donne à `Race.next_config` ou à `ArenaMatch.next_config`, puis change de scène.
- `scripts/race/race.gd` déroule les modes sur circuit, avec les règles d'un `RaceMode` (`scripts/race/modes/`).
- `scripts/arena/arena_match.gd` déroule les modes en arène, avec les règles d'un `ArenaRules` (`scripts/arena/rules/`).
- Ces deux scripts héritent de `GameSession` (`scripts/race/game_session.gd`) : écrans, ralenti, sorties de piste. Leurs affichages héritent de `GameHud`. Le code commun va dans ces bases.
- `Car` est la même pour le joueur et l'IA ; seul son `CarController` change (`scripts/controllers/`).
- `DrivingStyle` porte tout ce qui distingue la conduite arcade de la simulation, caméra comprise : ni `CarSpecs` ni `Car` ne testent le style.
- `CameraMotion` calcule les mouvements de la caméra dynamique ; `ChaseCamera` les applique, en poursuite seulement. Leur force vient de l'option et de `DrivingStyle.camera_motion`.
- `LapTracker` suit tours, temps et pénalités ; `Standings` en tire le classement.
- `GraphicsDebug.declare()` donne une touche (F4, puis 1 à 0) à chaque effet graphique, et `declare_choices()` à un effet qui a plusieurs réglages. `QualityLevels` dit quels effets sont actifs à chaque qualité : un effet n'a pas à la tester. `LightGlow` : seul ce qui dépasse son seuil a un halo, donc pas d'autre émission aussi vive que les phares, les feux et les néons. `ParticleLook` : aspect et nombre des particules de fumée et d'étincelles. `WetReflections` : bitume mouillé selon la pluie, sondes (`RoadProbes`) et SSR ; `CarBatch.CAR_LAYER` cache les voitures aux sondes. `LightHaze.tune()` : trace de chaque lumière dans la brume volumétrique ; toute nouvelle lampe y passe. `SurfaceLook` bascule entre matériaux réalistes et d'origine : un objet qui a les deux passe par `SurfaceLook.dress()`.
- `SceneryModel.build_pair()` construit une plante en deux versions, à facettes et découpée (`AlphaCutout`, `CutoutArt`) ; `SceneryBatch` montre l'une ou l'autre.
- `BodyShape` (propriété `shape` de chaque carrosserie ; une scène héritée reprend celle de sa base) galbe toutes ses pièces d'un seul tenant ; `PanelBend` l'applique à chacune, dégâts compris. Les scènes gardent leurs boîtes droites.
- `CarInterior` garnit l'habitacle d'après la place de ses pièces (`Interior/Dash`, `Screen`, `Console`…) ; `Cockpit` n'ajoute que le volant qui tourne et les compteurs. Une garniture porte sa matière dans son maillage, sans quoi elle prendrait la peinture.
- `GrassMaterial` : sol en herbe, si `Track.is_grassy()`. `Turf` : touffes entre la bordure et le mur, sans collision.
- `Catalog` alimente le menu à partir des dossiers de `resources/` et de `scenes/`.

### Ajouter un mode

1. L'ajouter à la fin de `RaceConfig.Mode`. Un nouveau mode sur circuit s'ajoute aussi à `LATE_TRACK_MODES`.
2. Créer ses règles et les renvoyer dans `create_mode()` ou `create_arena_rules()`.
3. Compléter `MODE_NAMES` et `MODE_TEXTS` dans `ui/main_menu.gd`, dans le même ordre que l'énumération, et au besoin `SOLO_MODES`, `LOCKED_OPPONENTS`, `OWN_DAMAGE_MODES` et `MODE_ARENAS`.

## Pièges

- `VehicleBody3D` : l'avant est +Z et la gauche du conducteur +X.
- Les roues se règlent dans `Car._enter_tree()`, pas dans `_ready()`.
- Un script qui modifie une pièce de carrosserie doit appeler `car.batch.refresh()`.
- Les pièces de `Body` sont cachées et ne suivent pas la voiture : leur `global_transform` est dans le repère de celle-ci. Pour leur place dans le monde, `car.pose_of(piece)`.
- Modifier un circuit ou une arène change sa signature et rend ses records caducs.
- Fichiers de `user://` et fantômes importés : valider le contenu, et ne jamais décoder d'objets. Tout fichier reçu passe par `SharedData` ou `GhostFile`, jamais par `ConfigFile`. Les radios (`RadioLibrary`) et les affiches (`PosterLibrary`) du joueur passent par `PlayerFolder` : du JSON, et des fichiers de ce seul dossier. Les radios sont dans `radios/`, à côté de l'exécutable ou à la racine du projet : git les ignore, mais les exports Linux et Windows les joignent. Godot ne lit pas les MP4 : `RadioConverter` en tire un MP3 avec ffmpeg, s'il est installé.
- Un fichier `.json` livré avec le jeu doit figurer dans `include_filter` des trois exports.
- Bandes, teintes et finitions sont enregistrées par leur rang : ajouter à la fin des tableaux.
- Web et Godot 4.8 : ne nommer `RenderingDevice` dans aucun script (absent de ce modèle d'export), et garder `depth_prepass/enable.web` à faux, sans quoi des lignes grises clignotent sur l'herbe.
- Le web a ses limites (voir le README) : vérifier `OS.has_feature("web")` pour ce qui touche au système.

## Style

- Tout typer, y compris les variables de boucle et les retours.
- Identifiants en anglais ; commentaires, textes du jeu et messages de commit en français.
- Commentaires `##` courts, qui disent le pourquoi. Unités entre parenthèses : `(s)`, `(m/s)`.
- Tabulations ; constantes en tête de script ; membres privés préfixés par `_`.
- Fichiers courts, une responsabilité par script.

## Documentation

- Une nouveauté visible par le joueur va dans `README.md`.
- Une idée réalisée passe de `IMPROVEMENTS.md` à `FEATURES.md` en gardant son numéro : les numéros ne changent jamais.
- `MULTI.md` : plan du jeu en ligne, un mode à part (idée n° 13). Pas encore commencé.
