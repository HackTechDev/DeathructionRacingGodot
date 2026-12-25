class_name MenuMemory
extends RefCounted
## Conserve les choix du menu d'un lancement à l'autre.
## Circuits, arènes, voitures et ciels sont retenus par leur nom : un ajout ne décale rien.

const PATH: String = "user://menu.cfg"
const SECTION: String = "choices"
const NUMBER_KEY: String = "track_number"

static var _is_loaded: bool = false


## Complète `choices` avec les choix enregistrés, au premier appel seulement.
## `ids` : noms des options d'une ligne ; les autres lignes sont retenues par leur rang.
## Renvoie le numéro du circuit aléatoire, 0 s'il n'y en a pas.
static func recall(
		choices: Dictionary[StringName, int], ids: Dictionary[StringName, PackedStringArray]
) -> int:
	if _is_loaded:
		return 0
	_is_loaded = true
	var file: ConfigFile = ConfigFile.new()
	if not FileAccess.file_exists(PATH) or file.load(PATH) != OK:
		return 0
	for key: StringName in choices.keys() + ids.keys():
		if not file.has_section_key(SECTION, key):
			continue
		var saved: Variant = file.get_value(SECTION, key)
		if ids.has(key):
			var index: int = ids[key].find(saved) if saved is String else -1
			if index >= 0:
				choices[key] = index
		elif saved is int:
			choices[key] = maxi(saved, 0)
	var number: Variant = file.get_value(SECTION, NUMBER_KEY, 0)
	return clampi(number, 0, TrackGenerator.MAX_NUMBER) if number is int else 0


## À chaque changement : rien n'est perdu, même si la fenêtre est fermée d'un coup.
static func store(
		choices: Dictionary[StringName, int], ids: Dictionary[StringName, PackedStringArray],
		track_number: int
) -> void:
	var file: ConfigFile = ConfigFile.new()
	for key: StringName in choices:
		var index: int = choices[key]
		if not ids.has(key):
			file.set_value(SECTION, key, index)
		elif index < ids[key].size():
			file.set_value(SECTION, key, ids[key][index])
	file.set_value(SECTION, NUMBER_KEY, track_number)
	var error: Error = file.save(PATH)
	if error != OK:
		push_warning("Choix du menu non enregistrés : %s" % error_string(error))
