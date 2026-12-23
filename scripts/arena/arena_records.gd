class_name ArenaRecords
extends RefCounted
## Meilleurs temps en arène, conservés entre les parties. Un record vaut pour un mode, une
## arène, une voiture, un nombre d'adversaires et une difficulté.

const PATH: String = "user://records/arena.cfg"


## Meilleur temps (s), infini s'il n'y en a pas.
static func load_time(section: String, key: String) -> float:
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) != OK:
		return INF
	var time: Variant = file.get_value(section, key, INF)
	return time if time is float and time > 0.0 else INF


static func save_time(section: String, key: String, time: float) -> void:
	DirAccess.make_dir_recursive_absolute(PATH.get_base_dir())
	var file: ConfigFile = ConfigFile.new()
	# Un fichier absent ou illisible repart de zéro.
	if file.load(PATH) != OK:
		file.clear()
	file.set_value(section, key, time)
	var error: Error = file.save(PATH)
	if error != OK:
		push_warning("Record non enregistré : %s" % error_string(error))


static func section_of(rules: ArenaRules, arena: Arena) -> String:
	return "%s_%d" % [rules.id(), arena.signature()]


static func key_of(config: RaceConfig, specs: CarSpecs) -> String:
	return "%s_%d_%d" % [
		RecordBook.id_of(specs), config.opponents.size(), config.difficulty]
