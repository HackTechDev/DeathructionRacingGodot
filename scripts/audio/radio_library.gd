class_name RadioLibrary
extends RefCounted
## Radios du joueur : un fichier JSON et des MP3 ou MP4, dans un dossier hors du jeu.

const FOLDER: String = "Deathruction Racing"
const FILE: String = "radios.json"
## Limites : le fichier vient de l'extérieur, et peut contenir n'importe quoi.
const MAX_LENGTH: int = 1_000_000
const MAX_STATIONS: int = 50
const MAX_FILES: int = 1000
const MAX_TITLE: int = 40
const FREQUENCIES: Vector2 = Vector2(1.0, 999.9)
const TEMPLATE: String = """{
	"aide": "Copiez vos MP3 ou MP4 dans ce dossier, puis décrivez vos radios dans la liste « radios », sur le modèle de « exemple ». Les chemins partent de ce dossier.",
	"exemple": {
		"nom": "Ma radio",
		"frequence": 95.5,
		"fichiers": ["ma_radio/morceau1.mp3", "ma_radio/morceau2.mp4"]
	},
	"radios": []
}
"""

var stations: Array[RadioStation] = []
## Ce qui a été laissé de côté, à dire au joueur.
var problems: PackedStringArray = []


## Un navigateur n'a pas accès aux dossiers du joueur.
static func is_available() -> bool:
	return not OS.has_feature("web")


## Dans le dossier Musique, sinon dans les données du jeu.
static func folder() -> String:
	var music: String = OS.get_system_dir(OS.SYSTEM_DIR_MUSIC)
	return music.path_join(FOLDER) if music else ProjectSettings.globalize_path("user://radios")


## Crée le dossier et un fichier à compléter, sans toucher à ce qui existe.
static func prepare(place: String) -> Error:
	var error: Error = DirAccess.make_dir_recursive_absolute(place)
	var path: String = place.path_join(FILE)
	if error != OK or FileAccess.file_exists(path):
		return error
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(TEMPLATE)
	return OK


static func read(place: String) -> RadioLibrary:
	var library: RadioLibrary = RadioLibrary.new()
	var path: String = place.path_join(FILE)
	if FileAccess.file_exists(path):
		library._read_file(path, place)
	return library


func _read_file(path: String, place: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > MAX_LENGTH:
		problems.append("%s ne peut pas être lu" % FILE)
		return
	var json: JSON = JSON.new()
	# Le Bloc-notes de Windows ajoute parfois une marque invisible au début.
	if json.parse(file.get_as_text().trim_prefix("\uFEFF")) != OK:
		problems.append("%s : erreur vers la ligne %d" % [FILE, json.get_error_line() + 1])
		return
	var content: Variant = json.data
	var entries: Variant = (content as Dictionary).get("radios") if content is Dictionary else content
	if entries is not Array:
		problems.append("%s : il manque la liste « radios »" % FILE)
		return
	var list: Array = entries
	for i: int in mini(list.size(), MAX_STATIONS):
		_add_station(list[i], place, i + 1)
	var needs_converter: bool = stations.any(func(station: RadioStation) -> bool:
		return Array(station.files).any(RadioConverter.handles))
	if needs_converter and RadioConverter.program().is_empty():
		problems.append("installez ffmpeg pour écouter vos MP4")


func _add_station(entry: Variant, place: String, number: int) -> void:
	if entry is not Dictionary:
		problems.append("radio n° %d mal écrite" % number)
		return
	var values: Dictionary = entry
	var title: String = str(values.get("nom", "")).strip_edges().replace("\n", " ").left(MAX_TITLE)
	if title.is_empty():
		problems.append("radio n° %d sans nom" % number)
		return
	var frequency: float = str(values.get("frequence", values.get("fréquence", ""))) \
			.replace(",", ".").to_float()
	if frequency < FREQUENCIES.x or frequency > FREQUENCIES.y:
		problems.append("%s : fréquence absente ou fausse" % title)
		return
	var station: RadioStation = RadioStation.new(title, frequency)
	var paths: Variant = values.get("fichiers", [])
	var missing: PackedStringArray = []
	if paths is Array:
		for path: Variant in (paths as Array).slice(0, MAX_FILES):
			var full: String = _find(str(path), place)
			if full:
				station.files.append(full)
			else:
				missing.append(str(path).get_file())
	if not missing.is_empty():
		problems.append("%s : %s introuvable, ou ni MP3 ni MP4%s" % [title, missing[0],
				" (et %d autres)" % (missing.size() - 1) if missing.size() > 1 else ""])
	if station.is_personal():
		stations.append(station)
	elif missing.is_empty():
		problems.append("%s : aucun fichier" % title)


## Chemin complet d'un morceau du dossier, ou rien. Un fichier reçu d'un ami ne mène pas ailleurs.
func _find(path: String, place: String) -> String:
	var inside: String = path.replace("\\", "/").simplify_path()
	if inside.is_absolute_path() or inside.begins_with("..") \
			or not (inside.get_extension().to_lower() == "mp3" or RadioConverter.handles(inside)):
		return ""
	var full: String = place.path_join(inside)
	return full if FileAccess.file_exists(full) else ""
