# Créer sa propre radio

En balade, l'autoradio propose cinq stations. Ce didacticiel montre comment y ajouter la vôtre, avec vos morceaux.

Il faut la version Linux ou Windows du jeu : la version web n'a pas accès à vos dossiers.

## 1. Ouvrir le dossier des radios

1. Lancez le jeu et ouvrez **Options**.
2. Descendez en bas de la liste de gauche et cliquez sur **Mes radios : ouvrir le dossier**.

Le jeu crée le dossier `radios`, à côté de son exécutable, puis l'ouvre. Il contient déjà un fichier, `radios.json`, à compléter. Si vous lancez le jeu depuis son code source, ce dossier est à la racine du projet.

Vous installez une nouvelle version du jeu ? Copiez-y votre dossier `radios`, à la place de celui qui s'y trouve peut-être.

## 2. Copier vos morceaux

Créez un sous-dossier pour votre radio, par exemple `garage`, et copiez-y vos fichiers :

```text
DeathructionRacing/
├── DeathructionRacing.exe
└── radios/
    ├── radios.json
    └── garage/
        ├── morceau1.mp3
        └── morceau2.mp3
```

Le jeu lit les `.mp3`, ainsi que les `.mp4` et `.m4a` si [ffmpeg](https://ffmpeg.org) est installé. D'un MP4, on n'entend que le son.

## 3. Décrire la radio

Ouvrez `radios.json` avec un éditeur de texte (Bloc-notes, gedit…), remplacez tout son contenu par ceci, puis enregistrez :

```json
{
	"radios": [
		{
			"nom": "Radio Garage",
			"frequence": 95.5,
			"fichiers": [
				"garage/morceau1.mp3",
				"garage/morceau2.mp3"
			]
		}
	]
}
```

| Champ | Ce qu'il faut y mettre |
|---|---|
| `nom` | Le nom affiché en jeu, 40 caractères au plus. |
| `frequence` | Un nombre, comme `95.5`. Il est affiché et décide de la place de la station. |
| `fichiers` | Les morceaux, dans l'ordre de passage. Le chemin part du dossier `radios`. |

Trois règles évitent presque toutes les erreurs :

- les textes sont entre guillemets droits `"`, le nombre n'en a pas besoin ;
- une virgule sépare deux éléments, mais il n'y en a pas après le dernier ;
- sous Linux, majuscules et minuscules comptent : `Morceau1.mp3` n'est pas `morceau1.mp3`.

## 4. Écouter

1. Choisissez le mode **Balade**, par exemple à Ocean Drive, et démarrez.
2. Appuyez sur **O** jusqu'à voir le nom de votre radio.

Les stations défilent par fréquence croissante. Celles du jeu sont à 88.4, 92.1, 98.7, 104.0 et 107.3 : à 95.5, Radio Garage arrive juste après Radio Lagune. Après la dernière station, la radio s'éteint, puis reprend à la première.

Le volume se règle dans **Options**, à la ligne **Musique**.

## Ajouter une deuxième radio

Ajoutez un bloc à la liste, séparé du premier par une virgule :

```json
{
	"radios": [
		{
			"nom": "Radio Garage",
			"frequence": 95.5,
			"fichiers": ["garage/morceau1.mp3", "garage/morceau2.mp3"]
		},
		{
			"nom": "Rock 80",
			"frequence": 101.3,
			"fichiers": ["rock/solo.mp3"]
		}
	]
}
```

Le fichier est relu au début de chaque balade : inutile de relancer le jeu.

## Laisser un script tout faire

Si vous avez le code source du jeu, Python 3 et ffmpeg, un script convertit les MP4 en MP3 et écrit `radios.json` à votre place. Depuis le dossier du projet, sous Linux :

```sh
tools/build_radios.py
```

- Le script travaille dans le dossier `radios` du projet, ou dans celui que vous indiquez après son nom.
- Les morceaux posés directement dans le dossier forment « Radio Perso ».
- Chaque sous-dossier forme une radio à son nom : `rock_80` devient « Rock 80 ».
- Vos fichiers d'origine restent en place.

Les scripts d'export Linux et Windows joignent ce dossier au jeu : n'y laissez que des morceaux que vous avez le droit de distribuer.

Relancez-le après chaque ajout. Il garde les noms, les fréquences et l'ordre que vous avez changés dans `radios.json`.

## Si la radio n'apparaît pas

Le jeu signale les erreurs quelques secondes après le départ de la balade.

| Message | Que faire |
|---|---|
| `radios.json : erreur vers la ligne 7` | Regardez cette ligne et la précédente : il y a souvent une virgule ou un guillemet en trop ou en moins. |
| `il manque la liste « radios »` | Repartez de l'exemple de l'étape 3. |
| `radio n° 2 sans nom` | Ajoutez `nom` à la deuxième radio de la liste. |
| `fréquence absente ou fausse` | Écrivez un nombre, comme `95.5`. |
| `morceau1.mp3 introuvable, ou ni MP3 ni MP4` | Vérifiez le chemin, les majuscules et l'extension. Le fichier doit être dans le dossier des radios. |
| `aucun fichier` | La liste `fichiers` est vide ou absente. |
| `installez ffmpeg pour écouter vos MP4` | Installez ffmpeg, ou convertissez vos MP4 en MP3. |
| `Aucun morceau lisible` | Les fichiers sont abîmés, ou ne sont pas de vrais MP3 ou MP4. |

Aucun message et pas de radio ? Vérifiez que le fichier s'appelle bien `radios.json`, et non `radios.json.txt`, et qu'il est dans le bon dossier.

« Préparation du morceau… » n'est pas une erreur : le jeu extrait le son d'un MP4. C'est l'affaire de quelques secondes, la première fois seulement.
