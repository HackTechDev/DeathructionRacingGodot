# CLAUDE.md

Consignes pour Claude Code dans ce dépôt. Le README décrit le jeu, ses modes et la création de contenu ; ne pas le recopier ici.

## Projet

Jeu de course 3D en GDScript typé, Godot 4.7 (version standard, sans .NET), physique Jolt à 120 Hz. Aucun asset externe : formes, sons et musique sont générés. Garder cette règle.

## Commandes

`GODOT` désigne l'exécutable Godot s'il n'est pas dans le PATH.

```sh
"$GODOT" --path .                      # jouer
"$GODOT" --headless --path . --import  # après un clonage, ou l'ajout d'un `class_name`
"$GODOT" --headless --path . res://scenes/race.tscn --fixed-fps 60 --quit-after 1500  # charger une scène
tools/export_linux.sh                  # export Linux
tools/export_web.sh                    # export web
```

Il n'y a pas de tests automatiques. Après une modification, lancer sans affichage les scènes touchées et vérifier qu'aucune erreur ni aucun avertissement n'apparaît. `--headless` ne vérifie pas le rendu.

Lancer le jeu écrit dans `user://` (records, championnat, options, statistiques). Pour un test, isoler ces données en définissant `XDG_DATA_HOME` et `XDG_CONFIG_HOME` vers un dossier temporaire.

## Architecture

- `RaceConfig` décrit une partie. Le menu la donne à `Race.next_config` ou à `ArenaMatch.next_config`, puis change de scène.
- `scripts/race/race.gd` déroule les modes sur circuit, avec les règles d'un `RaceMode` (`scripts/race/modes/`).
- `scripts/arena/arena_match.gd` déroule les modes en arène, avec les règles d'un `ArenaRules` (`scripts/arena/rules/`).
- Ces deux scripts ont du code semblable (ralenti, replacement, sorties de piste, résultats) : une correction dans l'un vaut souvent pour l'autre.
- `Car` est la même pour le joueur et l'IA ; seul son `CarController` change (`scripts/controllers/`).
- `LapTracker` suit tours, temps et pénalités ; `Standings` en tire le classement.
- `Catalog` alimente le menu à partir des dossiers de `resources/` et de `scenes/`.

### Ajouter un mode

1. L'ajouter à la fin de `RaceConfig.Mode`. `is_arena_mode()` dépend de l'ordre des valeurs : l'adapter pour un nouveau mode sur circuit.
2. Créer ses règles et les renvoyer dans `create_mode()` ou `create_arena_rules()`.
3. Compléter `MODE_NAMES` et `MODE_TEXTS` dans `ui/main_menu.gd`, dans le même ordre que l'énumération, et au besoin `SOLO_MODES`, `LOCKED_OPPONENTS` et `MODE_ARENAS`.

## Pièges

- `VehicleBody3D` : l'avant est +Z et la gauche du conducteur +X.
- Les roues se règlent dans `Car._enter_tree()`, pas dans `_ready()`.
- Un script qui modifie une pièce de carrosserie doit appeler `car.batch.refresh()`.
- Modifier un circuit ou une arène change sa signature et rend ses records caducs.
- Fichiers de `user://` et fantômes importés : valider le contenu, et ne jamais décoder d'objets.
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
