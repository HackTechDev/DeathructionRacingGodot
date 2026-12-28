@tool
class_name PosterLibrary
extends RefCounted
## Collection d'affiches d'Ocean Drive, avec ses enseignes et ses bannières. Deux sont livrées avec
## le jeu ; le joueur peut écrire la sienne. Le choix se fait dans les options.

## Enregistré par son rang : ajouter à la fin.
enum Choice { NONE, MIAMI, SAM, PERSONAL }

const CHOICE_NAMES: PackedStringArray = ["Aucune", "Miami", "Sam", "Les miennes"]
const SUPPLIED: Dictionary[Choice, String] = {
	Choice.MIAMI: "res://resources/city/posters/miami.json",
	Choice.SAM: "res://resources/city/posters/sam.json",
}
const DEFAULT: Choice = Choice.MIAMI
const FILE: String = "posters.json"
## Chaque affiche coûte du chargement et de la mémoire.
const MAX_DESIGNS: int = 12
const MAX_SIGNS: int = 40
const MAX_SIGN_LENGTH: int = 10
const TEMPLATE: String = """{
	"aide": "Chaque affiche a un « texte » ou une « image » de ce dossier. Choisissez ensuite « Les miennes » dans les options du jeu, ligne « Affiches d'Ocean Drive ».",
	"affiches": [
		{
			"texte": ["ROULEZ", "*MOINS VITE", "OU PAS"],
			"pose": "orateur",
			"fond": "#c8201a",
			"couleur_texte": "#f3e3bd",
			"couleur_accent": "#e9a227"
		}
	],
	"enseignes": ["METAL", "TURBO", "GARAGE"]
}
"""

static var choice: Choice = DEFAULT

var designs: Array[PosterDesign] = []
var signs: PackedStringArray = []
## Fond et motif des bannières de lampadaire ; vide, il n'y en a pas.
var banner_colors: PackedColorArray = []
## Ce qui a été laissé de côté, à dire au joueur.
var problems: PackedStringArray = []


## Collections proposées ici : pas celle du joueur dans un navigateur.
static func choice_names() -> PackedStringArray:
	return CHOICE_NAMES if PlayerFolder.is_available() else CHOICE_NAMES.slice(0, Choice.PERSONAL)


static func restore(saved: int) -> void:
	choice = (saved if saved >= 0 and saved < choice_names().size() else int(DEFAULT)) as Choice


static func folder() -> String:
	return PlayerFolder.locate(OS.SYSTEM_DIR_PICTURES, "photos")


static func chosen() -> PosterLibrary:
	match choice:
		Choice.NONE:
			return PosterLibrary.new()
		Choice.PERSONAL:
			return read(folder().path_join(FILE))
	return read(SUPPLIED[choice])


static func read(path: String) -> PosterLibrary:
	var library: PosterLibrary = PosterLibrary.new()
	if not FileAccess.file_exists(path):
		library.problems.append("%s introuvable" % path.get_file())
		return library
	var content: Variant = PlayerFolder.read_json(path, library.problems)
	if not library.problems.is_empty():
		return library
	if content is not Dictionary or (content as Dictionary).get("affiches", []) is not Array:
		library.problems.append("%s : il manque la liste « affiches »" % path.get_file())
		return library
	library._fill(content as Dictionary, path.get_base_dir())
	return library


func _fill(values: Dictionary, place: String) -> void:
	var entries: Array = values.get("affiches", [])
	for i: int in entries.size():
		if designs.size() == MAX_DESIGNS:
			problems.append("%d affiches au plus" % MAX_DESIGNS)
			break
		var design: PosterDesign = PosterDesign.new()
		var problem: String = design.read(entries[i] as Dictionary, place) if entries[i] is Dictionary \
				else "mal écrite"
		if problem:
			problems.append("affiche n° %d : %s" % [i + 1, problem])
		else:
			designs.append(design)
	var names: Variant = values.get("enseignes", [])
	if names is Array:
		for entry: Variant in (names as Array).slice(0, MAX_SIGNS):
			var text: String = str(entry).strip_edges().to_upper()
			if text.is_empty() or text.length() > MAX_SIGN_LENGTH or text.contains("\n"):
				problems.append("enseigne « %s » : de 1 à %d lettres" % [text.left(12), MAX_SIGN_LENGTH])
			else:
				signs.append(text)
	var banner: Variant = values.get("bannieres")
	if banner is Dictionary:
		var cloth: String = PosterDesign.html((banner as Dictionary).get("fond", ""))
		var emblem: String = PosterDesign.html((banner as Dictionary).get("motif", ""))
		if cloth and emblem:
			banner_colors = [Color(cloth), Color(emblem)]
		else:
			problems.append("bannières : couleurs « fond » et « motif » à revoir")
