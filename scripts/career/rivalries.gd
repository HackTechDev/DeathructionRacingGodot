class_name Rivalries
extends RefCounted
## Rancune de chaque pilote envers le joueur, conservée d'une course à l'autre.

const PATH: String = "user://rivalries.cfg"
const SECTION: String = "grudges"
## Rancune à partir de laquelle un pilote cherche à se venger.
const REVENGE: float = 0.5
## Part de la rancune qui reste après chaque course.
const MEMORY: float = 0.6
const MIN_GRUDGE: float = 0.05

static var _grudges: Dictionary[String, float] = {}
static var _is_loaded: bool = false


static func grudge_of(name: String) -> float:
	_load()
	return _grudges.get(name, 0.0)


static func offend(name: String, amount: float) -> void:
	_grudges[name] = clampf(grudge_of(name) + amount, 0.0, 1.0)


static func wants_revenge(name: String) -> bool:
	return grudge_of(name) >= REVENGE


## À la fin d'une course : les vieilles rancunes s'estompent.
static func settle(names: PackedStringArray) -> void:
	_load()
	for name: String in names:
		_grudges[name] = grudge_of(name) * MEMORY
		if _grudges[name] < MIN_GRUDGE:
			_grudges.erase(name)
	var file: ConfigFile = ConfigFile.new()
	for name: String in _grudges:
		file.set_value(SECTION, name, _grudges[name])
	var error: Error = file.save(PATH)
	if error != OK:
		push_warning("Rivalités non enregistrées : %s" % error_string(error))


static func _load() -> void:
	if _is_loaded:
		return
	_is_loaded = true
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) != OK or not file.has_section(SECTION):
		return
	for name: String in file.get_section_keys(SECTION):
		var value: Variant = file.get_value(SECTION, name)
		if value is float and is_finite(value as float):
			_grudges[name] = clampf(value, 0.0, 1.0)
