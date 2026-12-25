class_name Catalog
extends RefCounted
## Contenu disponible. Un fichier ajouté dans l'un de ces dossiers apparaît dans le menu.

const TRACKS_FOLDER: String = "res://scenes/tracks/"
const CLIMBS_FOLDER: String = "res://scenes/climbs/"
const ARENAS_FOLDER: String = "res://scenes/arenas/"
const CARS_FOLDER: String = "res://resources/cars/"
const SKIES_FOLDER: String = "res://resources/skies/"
const DRIVERS_FOLDER: String = "res://resources/drivers/"


static func tracks() -> Array[PackedScene]:
	return _scenes(TRACKS_FOLDER)


## Routes de montagne, réservées à la course de côte.
static func climbs() -> Array[PackedScene]:
	return _scenes(CLIMBS_FOLDER)


static func arenas() -> Array[PackedScene]:
	return _scenes(ARENAS_FOLDER)


static func _scenes(folder: String) -> Array[PackedScene]:
	var result: Array[PackedScene] = []
	for path: String in _files(folder):
		var scene: PackedScene = load(path) as PackedScene
		if scene:
			result.append(scene)
	return result


static func cars() -> Array[CarSpecs]:
	var result: Array[CarSpecs] = []
	for path: String in _files(CARS_FOLDER):
		var specs: CarSpecs = load(path) as CarSpecs
		if specs:
			result.append(specs)
	return result


static func skies() -> Array[SkyPreset]:
	var result: Array[SkyPreset] = []
	for path: String in _files(SKIES_FOLDER):
		var preset: SkyPreset = load(path) as SkyPreset
		if preset:
			result.append(preset)
	result.sort_custom(func(a: SkyPreset, b: SkyPreset) -> bool: return a.order < b.order)
	return result


static func drivers() -> Array[AIProfile]:
	var result: Array[AIProfile] = []
	for path: String in _files(DRIVERS_FOLDER):
		var profile: AIProfile = load(path) as AIProfile
		if profile:
			result.append(profile)
	return result


## Passe par ResourceLoader, qui voit aussi les fichiers d'un jeu exporté.
static func _files(folder: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for file: String in ResourceLoader.list_directory(folder):
		if not file.ends_with("/"):
			result.append(folder + file)
	result.sort()
	return result
