class_name MainMenu
extends Node
## Choix de la course : circuit, voiture, adversaires et règles.

const RACE_SCENE: String = "res://scenes/race.tscn"
const ARENA_MATCH_SCENE: String = "res://scenes/arena/arena_match.tscn"
const PREVIEW_POINTS: int = 240
const MODE_NAMES: PackedStringArray = ["Classique", "Deathruction", "Élimination", "Arène", "Proie"]
const MODE_TEXTS: PackedStringArray = [
	"Le premier à l'arrivée gagne.",
	"Percutez pour marquer des points. Une épave rapporte gros.",
	"À chaque tour, le dernier est éliminé.",
	"Détruisez toutes les voitures. Elles vous fuient.",
	"Toutes les voitures vous chassent. Survivez.",
]
const LAP_CHOICES: Array[int] = [1, 2, 3, 5, 10]
const COLOR_NAMES: PackedStringArray = ["Rouge", "Bleu", "Vert", "Orange", "Blanc", "Noir"]
const COLORS: Array[Color] = [
	Color(0.8, 0.1, 0.1), Color(0.1, 0.3, 0.85), Color(0.15, 0.6, 0.2),
	Color(0.95, 0.45, 0.05), Color(0.9, 0.9, 0.92), Color(0.06, 0.06, 0.07),
]
const DIFFICULTY_NAMES: PackedStringArray = ["Facile", "Normale", "Difficile"]
## Ajouté à la part d'adhérence utilisée par les IA.
const DIFFICULTY_OFFSETS: Array[float] = [-0.09, 0.0, 0.08]
const DAMAGE_NAMES: PackedStringArray = ["Aucun", "Normaux", "Fragiles"]
const DAMAGE_INTENSITIES: Array[float] = [0.0, 1.0, 2.0]

## Choix conservés d'une course à l'autre, par nom de ligne.
static var _remembered: Dictionary[StringName, int] = {
	&"ModeRow": 0, &"TrackRow": 2, &"CarRow": 6, &"ColorRow": 0, &"LapsRow": 2,
	&"OpponentsRow": 2, &"DifficultyRow": 1, &"DamageRow": 1,
}

@export var arena_scene: PackedScene

var _arena_name: String
var _arena_description: String
## Où trouver les records de chaque mode d'arène.
var _arena_sections: Dictionary[int, String] = {}
var _arena_line: PackedVector3Array = []
var _tracks: Array[PackedScene] = Catalog.tracks()
var _cars: Array[CarSpecs] = Catalog.cars()
var _drivers: Array[AIProfile] = Catalog.drivers()
var _track_descriptions: PackedStringArray = []
var _track_signatures: PackedInt64Array = []
var _track_lines: Array[PackedVector3Array] = []

@onready var _mode_row: OptionRow = %ModeRow
@onready var _mode_text: Label = %ModeText
@onready var _track_row: OptionRow = %TrackRow
@onready var _car_row: OptionRow = %CarRow
@onready var _color_row: OptionRow = %ColorRow
@onready var _laps_row: OptionRow = %LapsRow
@onready var _opponents_row: OptionRow = %OpponentsRow
@onready var _difficulty_row: OptionRow = %DifficultyRow
@onready var _damage_row: OptionRow = %DamageRow
@onready var _outline: TrackOutline = %TrackOutline
@onready var _track_text: Label = %TrackText
@onready var _record_text: Label = %RecordText
@onready var _car_text: Label = %CarText
@onready var _showcase: CarShowcase = %CarShowcase
@onready var _start_button: Button = %StartButton


func _ready() -> void:
	_fill_rows()
	for row: OptionRow in _rows():
		row.selected = clampi(_remembered.get(row.name, 0), 0, row.options.size() - 1)
		row.option_changed.connect(_on_option_changed.bind(row))
	_apply_mode_rules()
	_show_track()
	_show_car()
	_show_record()
	_start_button.pressed.connect(_start)
	(%QuitButton as Button).pressed.connect(get_tree().quit)
	_start_button.grab_focus()


func _rows() -> Array[OptionRow]:
	return [_mode_row, _track_row, _car_row, _color_row, _laps_row, _opponents_row,
			_difficulty_row, _damage_row]


func _fill_rows() -> void:
	_mode_row.options = MODE_NAMES
	_track_row.options = _read_tracks()
	_read_arena()
	var car_names: PackedStringArray = []
	for car: CarSpecs in _cars:
		car_names.append(car.display_name)
	_car_row.options = car_names
	_color_row.options = COLOR_NAMES
	var laps: PackedStringArray = []
	for count: int in LAP_CHOICES:
		laps.append(str(count))
	_laps_row.options = laps
	var opponents: PackedStringArray = []
	for count: int in _drivers.size() + 1:
		opponents.append(str(count) if count > 0 else "Aucun")
	_opponents_row.options = opponents
	_difficulty_row.options = DIFFICULTY_NAMES
	_damage_row.options = DAMAGE_NAMES


## Relève nom, description et tracé de chaque circuit, sans l'installer dans la scène.
func _read_tracks() -> PackedStringArray:
	var names: PackedStringArray = []
	for scene: PackedScene in _tracks:
		var track: Track = scene.instantiate()
		names.append(track.display_name)
		var curve: Curve3D = (track.get_node("Centerline") as Path3D).curve
		var length: float = curve.get_baked_length()
		_track_descriptions.append("%s\n%.1f km" % [track.description, length / 1000.0])
		_track_signatures.append(track.signature())
		var points: PackedVector3Array = []
		for i: int in PREVIEW_POINTS:
			points.append(curve.sample_baked(length * i / PREVIEW_POINTS))
		_track_lines.append(points)
		track.free()
	return names


func _read_arena() -> void:
	var arena: Arena = arena_scene.instantiate()
	_arena_name = arena.display_name
	_arena_description = arena.description
	_arena_line = arena.outline()
	for mode: RaceConfig.Mode in [RaceConfig.Mode.ARENA, RaceConfig.Mode.PREY]:
		var config: RaceConfig = RaceConfig.new()
		config.mode = mode
		_arena_sections[mode] = ArenaRecords.section_of(config.create_arena_rules(), arena)
	arena.free()


func _on_option_changed(index: int, row: OptionRow) -> void:
	_remembered[row.name] = index
	_apply_mode_rules()
	if row == _track_row or row == _mode_row:
		_show_track()
	elif row == _car_row or row == _color_row:
		_show_car()
	if row != _color_row and row != _laps_row and row != _damage_row:
		_show_record()


## Certains modes imposent des tours, des dégâts ou au moins un adversaire.
func _apply_mode_rules() -> void:
	var mode: int = _mode_row.selected
	_mode_text.text = MODE_TEXTS[mode]
	if mode != RaceConfig.Mode.CLASSIC and _opponents_row.selected == 0:
		_opponents_row.selected = 1
		_remembered[_opponents_row.name] = 1
	_track_row.locked_text = _arena_name if _is_arena() else ""
	_laps_row.locked_text = ""
	if mode == RaceConfig.Mode.ELIMINATION:
		_laps_row.locked_text = str(_opponents_row.selected)
	elif _is_arena():
		_laps_row.locked_text = "Aucun"
	var has_own_damage: bool = mode == RaceConfig.Mode.DEATHRUCTION or _is_arena()
	_damage_row.locked_text = "Élevés" if has_own_damage else ""


func _is_arena() -> bool:
	return _mode_row.selected in [RaceConfig.Mode.ARENA, RaceConfig.Mode.PREY]


func _show_track() -> void:
	_outline.has_start_line = not _is_arena()
	if _is_arena():
		_outline.show_line(_arena_line)
		_track_text.text = _arena_description
		return
	_outline.show_line(_track_lines[_track_row.selected])
	_track_text.text = _track_descriptions[_track_row.selected]


func _show_car() -> void:
	var specs: CarSpecs = _cars[_car_row.selected]
	_showcase.show_car(specs, COLORS[_color_row.selected])
	var layout: String = "propulsion"
	if specs.front_drive_ratio >= 1.0:
		layout = "traction"
	elif specs.front_drive_ratio > 0.0:
		layout = "4 roues motrices"
	_car_text.text = "%s\n%d kg, %d N·m, %s" % [
		specs.description, specs.mass, specs.max_torque, layout]


## Record de la voiture choisie, et meilleur temps toutes voitures confondues.
func _show_record() -> void:
	if _is_arena():
		var config: RaceConfig = _build_config()
		_record_text.text = "Record avec ces réglages :\n%s" % TimeFormat.lap(
				ArenaRecords.load_time(_arena_sections[config.mode],
				ArenaRecords.key_of(config, config.player_car)))
		return
	var index: int = _track_row.selected
	var track_id: String = RecordBook.id_of(_tracks[index])
	var selected_time: float = INF
	var best_time: float = INF
	var best_car: CarSpecs = null
	for car: CarSpecs in _cars:
		var record: LapRecording = RecordBook.load_record(
				track_id, _track_signatures[index], RecordBook.id_of(car))
		if not record:
			continue
		if car == _cars[_car_row.selected]:
			selected_time = record.lap_time
		if record.lap_time < best_time:
			best_time = record.lap_time
			best_car = car
	_record_text.text = "Votre record : %s" % TimeFormat.lap(selected_time)
	if best_car:
		_record_text.text += "\nMeilleur temps : %s (%s)" % [
			TimeFormat.lap(best_time), best_car.display_name]


func _start() -> void:
	if _is_arena():
		ArenaMatch.next_config = _build_config()
		get_tree().change_scene_to_file(ARENA_MATCH_SCENE)
	else:
		Race.next_config = _build_config()
		get_tree().change_scene_to_file(RACE_SCENE)


func _build_config() -> RaceConfig:
	var config: RaceConfig = RaceConfig.new()
	config.mode = _mode_row.selected as RaceConfig.Mode
	config.track_scene = _tracks[_track_row.selected]
	config.lap_count = LAP_CHOICES[_laps_row.selected]
	config.player_car = _cars[_car_row.selected]
	config.player_color = COLORS[_color_row.selected]
	config.damage_intensity = DAMAGE_INTENSITIES[_damage_row.selected]
	for i: int in _opponents_row.selected:
		config.opponents.append(
				_drivers[i].adjusted(DIFFICULTY_OFFSETS[_difficulty_row.selected]))
	config.player_grid_slot = config.opponents.size()
	config.difficulty = _difficulty_row.selected
	return config
