class_name ArenaRecords
extends RefCounted
## Meilleurs scores en arène, conservés entre les parties. Un record vaut pour un mode, une
## arène, une voiture, un nombre d'adversaires, une difficulté et un style de conduite.

const FOLDER: String = "user://records/"
const FILE: String = "arena.cfg"


## Meilleur score, infini s'il n'y en a pas.
static func load_score(section: String, key: String) -> float:
	var file: ConfigFile = ConfigFile.new()
	if file.load(_path()) != OK:
		return INF
	var score: Variant = file.get_value(section, key, INF)
	return score if score is float and score > 0.0 else INF


static func save_score(section: String, key: String, score: float) -> void:
	DirAccess.make_dir_recursive_absolute(_path().get_base_dir())
	var file: ConfigFile = ConfigFile.new()
	# Un fichier absent ou illisible repart de zéro.
	if file.load(_path()) != OK:
		file.clear()
	file.set_value(section, key, score)
	var error: Error = file.save(_path())
	if error != OK:
		push_warning("Record non enregistré : %s" % error_string(error))


static func section_of(rules: ArenaRules, arena_signature: int) -> String:
	return "%s_%d" % [rules.id(), arena_signature]


static func key_of(config: RaceConfig, specs: CarSpecs) -> String:
	return "%s_%d_%d%s%s" % [
		RecordBook.id_of(specs), config.opponents.size(), config.difficulty,
		"_bonus" if config.has_pickups else "",
		"_armes" if config.player_gadget != CarGadget.Kind.NONE else ""]


static func _path() -> String:
	return FOLDER + DrivingStyle.RECORD_FOLDERS[DrivingStyle.choice] + FILE
