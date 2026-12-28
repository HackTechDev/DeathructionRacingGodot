# Créer ses affiches pour Ocean Drive

Les panneaux et les tours d'Ocean Drive portent des affiches. Le jeu en propose deux collections, et vous pouvez écrire la vôtre, dans la version Linux ou Windows. La version web n'a pas accès à vos dossiers.

## Choisir une collection

Dans **Options**, la ligne **Affiches d'Ocean Drive** propose :

| Choix | Ce qu'on voit |
|---|---|
| Aucune | Pas d'affiche, et les enseignes d'origine sur les hôtels. |
| Miami | Front de mer, néons et années 80. C'est le choix de départ. |
| Sam | La campagne pour l'IA, les tokens et le metal. |
| Les miennes | Votre fichier `posters.json`. |

Le changement se voit au prochain chargement d'Ocean Drive.

## Écrire la sienne

1. Dans **Options**, tout en bas, cliquez sur **Mes affiches : ouvrir le dossier**. Le jeu crée `Deathruction Racing` dans votre dossier Images, avec un fichier `posters.json` qui marche déjà.
2. Ouvrez ce fichier avec un éditeur de texte et modifiez-le.
3. Choisissez **Les miennes** dans les options, puis lancez Ocean Drive.

```json
{
	"affiches": [
		{
			"texte": ["ROULEZ", "*MOINS VITE", "OU PAS"],
			"pose": "orateur",
			"fond": "#c8201a",
			"couleur_texte": "#f3e3bd",
			"couleur_accent": "#e9a227"
		},
		{
			"texte": ["GARAGE", "*24 H / 24"],
			"decor": "voiture",
			"fond": "#0f8f8c"
		},
		{
			"texte": ["BIENTÔT ICI", "*UNE AFFICHE"]
		}
	],
	"enseignes": ["METAL", "TURBO", "GARAGE"],
	"bannieres": {"fond": "#0f8f8c", "motif": "#ffc845"}
}
```

Chaque affiche paraît sur plusieurs panneaux, dans l'ordre de la liste. Il en faut 12 au plus.

### Une affiche dessinée

| Champ | Ce qu'il faut y mettre |
|---|---|
| `texte` | De 1 à 6 lignes, 24 signes au plus chacune. Une `*` met en couleur ce qui la suit. |
| `tailles` | Hauteur de chaque ligne par rapport aux autres, comme `[1.0, 1.4, 0.8]`. Facultatif. |
| `texte_large`, `tailles_large` | Une autre coupe du slogan, pour les affiches hautes et les panneaux larges. Facultatif. |
| `pose` | Le personnage : `puce`, `mendiant`, `calme`, `cornes`, `plan` ou `orateur`. Sans ce champ, il n'y en a pas. |
| `decor` | `soleil`, `flamant`, `voilier`, `voiture`, `cocktail`, `radio`, `puce`, `jetons`, `television`, `metal`, `chantier`, `tribune` ou `aucun`. Une pose a déjà le sien. |
| `fond`, `couleur_rayons`, `couleur_texte`, `couleur_accent` | Des couleurs au format `"#c8201a"`. Facultatif. |

Le texte passe en capitales. Les accents français, les chiffres et les signes `. , ' ! ? - : & % $ € / #` existent ; les autres sont refusés.

### Une affiche en image

Copiez un PNG ou un JPG dans le même dossier, puis indiquez son nom :

```json
{
	"affiches": [
		{"image": "mon_affiche.png"}
	]
}
```

L'image remplit le panneau : ce qui dépasse est coupé. Gardez l'essentiel au milieu, car la même image sert en 4 × 3, en 8 × 3 et en 3 × 4. Elle peut faire 20 Mo et 8192 pixels de côté au plus.

### Enseignes et bannières

- `enseignes` : les noms au néon des hôtels, 10 lettres au plus. Sans cette liste, les enseignes d'origine restent.
- `bannieres` : les couleurs du tissu et de l'étoile, sur les lampadaires. Sans elles, il n'y a pas de bannière.

Pour d'autres exemples, regardez les fichiers du jeu : [miami.json](../resources/city/posters/miami.json) et [sam.json](../resources/city/posters/sam.json).

## Si une affiche manque

Le jeu le dit une dizaine de secondes après l'arrivée à Ocean Drive. Le numéro est celui de l'affiche dans la liste.

| Message | Que faire |
|---|---|
| `posters.json introuvable` | Ouvrez le dossier depuis les options : le jeu crée le fichier. |
| `erreur vers la ligne 7` | Cherchez une virgule ou un guillemet en trop ou en moins, sur cette ligne ou la précédente. |
| `sans texte ni image` | Ajoutez `texte` ou `image`. |
| `pose « … » inconnue`, `décor « … » inconnu` | Reprenez un nom des listes ci-dessus. |
| `n'est pas une couleur` | Écrivez-la comme `"#c8201a"`. |
| `le signe « … » n'existe pas` | Remplacez ce signe. |
| `introuvable, ou ni PNG ni JPG` | Vérifiez le nom, les majuscules et l'extension. Le fichier doit être dans ce dossier. |
