class_name PlayerStats
extends RefCounted
## Statistiques du joueur, cumulées depuis la première partie.

const PATH: String = "user://stats.cfg"
const SECTION: String = "stats"
## Nom affiché et format de chaque statistique.
const NAMES: Dictionary[StringName, String] = {
	&"games": "Parties terminées", &"victories": "Victoires", &"records": "Records battus",
	&"kilometers": "Kilomètres parcourus", &"top_speed": "Vitesse maximale",
	&"wrecks": "Voitures détruites", &"own_wrecks": "Fois détruit",
	&"wheels_lost": "Roues perdues", &"props": "Objets pulvérisés",
	&"bullets": "Balles tirées", &"jumps": "Sauts",
	&"medals": "Médailles", &"gold_medals": "Médailles d'or",
	&"titles": "Titres de champion", &"lessons": "Leçons réussies",
	&"drift": "Points de dérapage", &"best_drift": "Meilleur dérapage",
	&"city_cash": "Argent gagné en ville", &"flamingos": "Flamants roses trouvés",
}
const FORMATS: Dictionary[StringName, String] = {
	&"kilometers": "%.1f km", &"top_speed": "%.0f km/h",
	&"city_cash": "%.0f $",
}

static var _values: Dictionary[StringName, float] = {}
static var _is_loaded: bool = false


static func value(stat: StringName) -> float:
	_load()
	return _values.get(stat, 0.0)


static func text(stat: StringName) -> String:
	return (FORMATS.get(stat, "%.0f") as String) % value(stat)


static func add(stat: StringName, amount: float = 1.0) -> void:
	_load()
	_values[stat] = value(stat) + amount


## Garde la plus grande valeur.
static func raise(stat: StringName, amount: float) -> void:
	_load()
	_values[stat] = maxf(value(stat), amount)


static func save() -> void:
	_load()
	var file: ConfigFile = ConfigFile.new()
	for stat: StringName in _values:
		file.set_value(SECTION, stat, _values[stat])
	var error: Error = file.save(PATH)
	if error != OK:
		push_warning("Statistiques non enregistrées : %s" % error_string(error))


static func _load() -> void:
	if _is_loaded:
		return
	_is_loaded = true
	var file: ConfigFile = ConfigFile.new()
	# Fichier absent ou illisible : tout repart de zéro.
	if file.load(PATH) != OK:
		return
	for stat: StringName in NAMES:
		var saved: Variant = file.get_value(SECTION, stat, 0.0)
		if saved is float and is_finite(saved as float):
			_values[stat] = maxf(saved as float, 0.0)
