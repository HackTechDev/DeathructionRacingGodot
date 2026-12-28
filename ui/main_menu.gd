class_name MainMenu
extends Node
## Choix de la course : circuit, voiture, adversaires et règles.

## Hauteur du plan du circuit, et la même en contre-la-montre (pixels).
const OUTLINE_HEIGHT: float = 240.0
const TRIAL_OUTLINE_HEIGHT: float = 130.0
const RACE_SCENE: String = "res://scenes/race.tscn"
const ARENA_MATCH_SCENE: String = "res://scenes/arena/arena_match.tscn"
const PREVIEW_POINTS: int = 240
const MODE_NAMES: PackedStringArray = ["Classique", "Deathruction", "Élimination", "Arène", "Proie",
	"Vagues", "Démolition totale", "Cascades", "Chat",
	"Équipes", "Contrat", "Boss",
	"Bagnole-ball", "Contre-la-montre",
	"École de conduite", "Poursuite", "Convoi", "Spéciale",
	"Roi de la colline", "Convoi blindé", "Course de côte", "Balade"]
const MODE_TEXTS: PackedStringArray = [
	"Le premier à l'arrivée gagne.",
	"Percutez pour marquer des points. Une épave rapporte gros.",
	"À chaque tour, le dernier est éliminé.",
	"Détruisez toutes les voitures. Elles vous fuient.",
	"Toutes les voitures vous chassent. Survivez.",
	"Des attaquants toujours plus nombreux, et aucune réparation.",
	"Chacun pour soi : la dernière voiture qui roule gagne.",
	"Tremplins et loopings : 90 secondes pour marquer des points.",
	"Touché, vous devenez le chat. Soyez-le le moins longtemps possible.",
	"Bleus contre rouges : détruisez l'autre équipe.",
	"Deux minutes pour détruire une cible et percer sa garde.",
	"Une Tumbler armée jusqu'aux dents, contre vous et vos alliés.",
	"Deux équipes, un ballon géant : marquez dans le but rouge.",
	"Seul contre les fantômes des médailles.",
	"Cinq leçons : freinage, ABS, slalom, trajectoire et dérapage.",
	"Semez la police : barrages et renforts jusqu'à l'arrivée.",
	"Escortez un fourgon fragile jusqu'à l'arrivée.",
	"Départs décalés, un seul passage, et des dégâts gardés d'une spéciale à l'autre.",
	"Tenez la zone, seul, le plus longtemps possible. Elle se déplace.",
	"Détruisez un Colosse escorté avant son arrivée.",
	"Du bas au sommet, seul en piste, départ arrêté.",
	"Une île ou une ville au coucher du soleil, puis la nuit. Rien ne presse.",
]
## Modes jouables sans adversaire, et modes qui imposent les adversaires.
const SOLO_MODES: Array[int] = [
	RaceConfig.Mode.CLASSIC, RaceConfig.Mode.STUNTS, RaceConfig.Mode.BOSS,
	RaceConfig.Mode.TIME_TRIAL, RaceConfig.Mode.SCHOOL, RaceConfig.Mode.CLIMB,
	RaceConfig.Mode.RIDE]
const LOCKED_OPPONENTS: Dictionary[int, String] = {
	RaceConfig.Mode.WAVES: "Par vagues", RaceConfig.Mode.STUNTS: "Aucun",
	RaceConfig.Mode.TIME_TRIAL: "Aucun", RaceConfig.Mode.SCHOOL: "Aucun",
	RaceConfig.Mode.CLIMB: "Aucun",
}
const LAP_CHOICES: Array[int] = [1, 2, 3, 5, 10, 20]
const DIFFICULTY_NAMES: PackedStringArray = ["Facile", "Normale", "Difficile"]
## Ajouté à la part d'adhérence utilisée par les IA.
const DIFFICULTY_OFFSETS: Array[float] = [-0.09, 0.0, 0.08]
const DAMAGE_NAMES: PackedStringArray = ["Aucun", "Normaux", "Fragiles"]
const DAMAGE_INTENSITIES: Array[float] = [0.0, 1.0, 2.0]
const TIRE_NAMES: PackedStringArray = ["Inusables", "Normaux", "Fragiles"]
const TIRE_WEARS: Array[float] = [0.0, 1.0, 3.0]

## Modes sur circuit qui fixent eux-mêmes les dégâts.
const OWN_DAMAGE_MODES: Array[int] = [
	RaceConfig.Mode.DEATHRUCTION, RaceConfig.Mode.PURSUIT, RaceConfig.Mode.CONVOY,
	RaceConfig.Mode.AMBUSH]
## Modes où tout se joue au chrono : le temps n'y change pas.
const STEADY_MODES: Array[int] = [
	RaceConfig.Mode.TIME_TRIAL, RaceConfig.Mode.SCHOOL, RaceConfig.Mode.CLIMB,
	RaceConfig.Mode.RIDE]

## Arène faite pour un mode, proposée quand on le choisit.
const MODE_ARENAS: Dictionary[int, String] = {
	RaceConfig.Mode.STUNTS: "cascades", RaceConfig.Mode.BALL: "terrain",
	RaceConfig.Mode.SCHOOL: "ecole",
}
## Circuit de la balade, proposé la première fois.
const RIDE_TRACK: String = "corniche"
## En balade, cette ville est ouverte : ni tours, et de vrais chocs.
const CITY_TRACK: String = "ocean_drive"
## Arène proposée la première fois.
const DEFAULT_ARENA: String = "classique"
## Ciel ajouté après ceux du dossier : sec au départ, puis la pluie arrive.
const CHANGING_SKY_NAME: String = "Variable"
const CHANGING_SKY_START: String = "midi"
const DEBRIS_NAMES: PackedStringArray = ["Nettoyés", "Piste piégée"]
## Ligne ajoutée après les circuits du dossier.
const RANDOM_TRACK_NAME: String = "Aléatoire"

## Numéro du circuit aléatoire, conservé lui aussi. 0 = pas encore tiré.
static var _track_number: int = 0
## Choix conservés d'une course à l'autre, par nom de ligne.
static var _remembered: Dictionary[StringName, int] = {
	&"ModeRow": 0, &"TrackRow": 2, &"CarRow": 7,
	&"LapsRow": 2, &"PickupRow": 1, &"OpponentsRow": 2, &"DifficultyRow": 1, &"DamageRow": 1,
	&"TiresRow": 1, &"DebrisRow": 0, &"SkyRow": 1,
}

## Vrai au retour d'une manche du championnat.
static var opens_career: bool = false

var _tracks: Array[PackedScene] = Catalog.tracks()
## Circuits du joueur, après la ligne « Aléatoire ».
var _designs: Array[CircuitDesign] = CircuitLibrary.playable()
## Routes de la course de côte. Leurs relevés suivent ceux des circuits.
var _climbs: Array[PackedScene] = Catalog.climbs()
var _cars: Array[CarSpecs] = Catalog.cars()
var _drivers: Array[AIProfile] = Catalog.drivers()
var _skies: Array[SkyPreset] = Catalog.skies()
var _track_descriptions: PackedStringArray = []
var _track_signatures: PackedInt64Array = []
var _track_lines: Array[PackedVector3Array] = []
## Tracé échantillonné et demi-largeur, pour calculer les médailles.
var _track_lanes: Array[TrackLine] = []
var _track_half_widths: PackedFloat32Array = []
var _track_grips: PackedFloat32Array = []
var _track_names: PackedStringArray = []
var _climb_names: PackedStringArray = []
var _arenas: Array[PackedScene] = Catalog.arenas()
## Arènes du joueur, après celles du dossier.
var _arena_designs: Array[ArenaDesign] = ArenaLibrary.playable()
var _arena_descriptions: PackedStringArray = []
var _arena_signatures: PackedInt64Array = []
var _arena_lines: Array[PackedVector3Array] = []
var _arena_names: PackedStringArray = []
## Noms sous lesquels les choix sont enregistrés, par ligne.
var _ids: Dictionary[StringName, PackedStringArray] = {}

@onready var _mode_row: OptionRow = %ModeRow
@onready var _mode_text: Label = %ModeText
@onready var _track_row: OptionRow = %TrackRow
@onready var _car_row: OptionRow = %CarRow
@onready var _laps_row: OptionRow = %LapsRow
@onready var _opponents_row: OptionRow = %OpponentsRow
@onready var _difficulty_row: OptionRow = %DifficultyRow
@onready var _damage_row: OptionRow = %DamageRow
@onready var _tires_row: OptionRow = %TiresRow
@onready var _debris_row: OptionRow = %DebrisRow
@onready var _sky_row: OptionRow = %SkyRow
@onready var _outline: TrackOutline = %TrackOutline
@onready var _number_panel: Control = %NumberPanel
@onready var _number_box: SpinBox = %TrackNumber
@onready var _track_text: Label = %TrackText
@onready var _record_text: Label = %RecordText
@onready var _car_text: Label = %CarText
@onready var _showcase: CarShowcase = %CarShowcase
@onready var _start_button: Button = %StartButton
@onready var _options: OptionsScreen = $OptionsScreen
@onready var _setup_screen: SetupScreen = $SetupScreen
@onready var _workshop: WorkshopScreen = $WorkshopScreen
@onready var _stats_screen: StatsScreen = $StatsScreen
@onready var _career_screen: CareerScreen = $CareerScreen
@onready var _ghost_exchange: FileExchange = $FileExchange
@onready var _daily_screen: DailyScreen = $DailyScreen
@onready var _ghost_buttons: Control = %GhostButtons
@onready var _interface: CanvasLayer = $Interface


func _ready() -> void:
	Settings.prepare(get_tree())
	QuitDialog.install(get_tree())
	_fill_rows()
	if not _remembered.has(&"ArenaRow"):
		_remembered[&"ArenaRow"] = _find_arena(DEFAULT_ARENA)
	_remembered.get_or_add(&"RideRow", _ids_of(_tracks).find(RIDE_TRACK))
	_ids = _list_ids()
	_track_number = maxi(MenuMemory.recall(_remembered, _ids), _track_number)
	for row: OptionRow in _rows():
		if row == _track_row or row == _laps_row:
			continue
		row.selected = clampi(_remembered.get(row.name, 0), 0, row.options.size() - 1)
		row.option_changed.connect(_on_option_changed.bind(row))
	_track_row.option_changed.connect(_on_option_changed.bind(_track_row))
	_laps_row.option_changed.connect(_on_option_changed.bind(_laps_row))
	_fill_track_row()
	_fill_laps_row()
	_apply_mode_rules()
	_number_box.max_value = TrackGenerator.MAX_NUMBER
	_number_box.value_changed.connect(func(value: float) -> void:
		_draw_random_track(roundi(value)))
	(%NewTrackButton as Button).pressed.connect(func() -> void:
		_draw_random_track(_any_number()))
	_show_track()
	_show_car()
	_showcase.show_sky(_chosen_sky())
	_show_record()
	_start_button.pressed.connect(_start)
	(%SetupButton as Button).pressed.connect(func() -> void:
		_setup_screen.open(_cars[_car_row.selected]))
	_setup_screen.closed.connect(func() -> void:
		_show_car()
		_start_button.grab_focus())
	(%WorkshopButton as Button).pressed.connect(func() -> void:
		# La voiture reste visible à côté de l'atelier.
		_interface.hide()
		_workshop.open(_cars[_car_row.selected]))
	_workshop.livery_changed.connect(_showcase.repaint)
	_workshop.closed.connect(func() -> void:
		_interface.show()
		_start_button.grab_focus())
	(%DailyButton as Button).pressed.connect(_daily_screen.open)
	_daily_screen.race_requested.connect(_launch)
	_daily_screen.closed.connect(_start_button.grab_focus)
	(%EditorButton as Button).pressed.connect(
			get_tree().change_scene_to_file.bind(TrackEditor.SCENE))
	(%CareerButton as Button).pressed.connect(_open_career)
	_career_screen.race_requested.connect(_launch)
	_career_screen.car_changed.connect(func(specs: CarSpecs) -> void:
		_showcase.show_car(specs, Settings.load_livery(specs)))
	_career_screen.closed.connect(func() -> void:
		_interface.show()
		_show_car()
		_start_button.grab_focus())
	(%ExportButton as Button).pressed.connect(_export_ghost)
	(%ImportButton as Button).pressed.connect(_ghost_exchange.pick)
	_ghost_exchange.opened.connect(_import_ghost)
	(%StatsButton as Button).pressed.connect(_stats_screen.open)
	_stats_screen.closed.connect(_start_button.grab_focus)
	(%OptionsButton as Button).pressed.connect(_options.open)
	_options.closed.connect(func() -> void:
		# La conduite a pu changer, et avec elle les records.
		_show_record()
		_start_button.grab_focus())
	(%QuitButton as Button).pressed.connect(QuitDialog.ask)
	(%QuitButton as Button).visible = QuitDialog.can_quit()
	_start_button.grab_focus()
	if opens_career:
		opens_career = false
		_open_career()


## Les écrans ouverts par-dessus le menu se servent d'Échap avant lui.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _interface.visible:
		get_viewport().set_input_as_handled()
		QuitDialog.ask()


func _open_career() -> void:
	# La voiture reste visible à côté du garage.
	_interface.hide()
	_career_screen.open()


func _list_ids() -> Dictionary[StringName, PackedStringArray]:
	var circuits: PackedStringArray = _ids_of(_tracks)
	circuits.append("aleatoire")
	for design: CircuitDesign in _designs:
		circuits.append(design.id())
	var arenas: PackedStringArray = _ids_of(_arenas)
	for design: ArenaDesign in _arena_designs:
		arenas.append(design.id())
	var skies: PackedStringArray = _ids_of(_skies)
	skies.append("variable")
	return {&"TrackRow": circuits, &"RideRow": circuits, &"ClimbRow": _ids_of(_climbs), &"ArenaRow": arenas,
			&"CarRow": _ids_of(_cars), &"SkyRow": skies}


func _ids_of(resources: Array) -> PackedStringArray:
	var result: PackedStringArray = []
	for resource: Resource in resources:
		result.append(RecordBook.id_of(resource))
	return result


func _find_arena(file: String) -> int:
	for i: int in _arenas.size():
		if _arenas[i].resource_path.get_file().get_basename() == file:
			return i
	return 0


func _rows() -> Array[OptionRow]:
	return [_mode_row, _track_row, _car_row, _laps_row, _opponents_row,
			_difficulty_row, _damage_row, _tires_row, _debris_row, _sky_row]


func _fill_rows() -> void:
	_mode_row.options = MODE_NAMES
	_track_names = _read_tracks()
	_arena_names = _read_arenas()
	var car_names: PackedStringArray = []
	for car: CarSpecs in _cars:
		car_names.append(car.display_name)
	_car_row.options = car_names
	var opponents: PackedStringArray = []
	for count: int in _drivers.size() + 1:
		opponents.append(str(count) if count > 0 else "Aucun")
	_opponents_row.options = opponents
	_difficulty_row.options = DIFFICULTY_NAMES
	_damage_row.options = DAMAGE_NAMES
	_tires_row.options = TIRE_NAMES
	var skies: PackedStringArray = []
	for sky: SkyPreset in _skies:
		skies.append(sky.display_name)
	skies.append(CHANGING_SKY_NAME)
	_sky_row.options = skies
	_debris_row.options = DEBRIS_NAMES


## Relève nom, description et tracé de chaque circuit, sans l'installer dans la scène.
func _read_tracks() -> PackedStringArray:
	var names: PackedStringArray = []
	for scene: PackedScene in _tracks:
		var track: Track = scene.instantiate()
		names.append(track.display_name)
		_add_track_slot()
		_describe_track(track, names.size() - 1)
	names.append(RANDOM_TRACK_NAME)
	_add_track_slot()
	for design: CircuitDesign in _designs:
		names.append(design.name)
		_add_track_slot()
		_describe_track(design.build(), names.size() - 1)
	for scene: PackedScene in _climbs:
		var track: Track = scene.instantiate()
		_climb_names.append(track.display_name)
		_add_track_slot()
		_describe_track(track, names.size() + _climb_names.size() - 1)
	return names


func _add_track_slot() -> void:
	_track_descriptions.append("")
	_track_signatures.append(0)
	_track_lanes.append(null)
	_track_half_widths.append(0.0)
	_track_grips.append(1.0)
	_track_lines.append(PackedVector3Array())


## Relève ce que le menu montre d'un circuit, puis libère celui-ci.
func _describe_track(track: Track, index: int) -> void:
	var curve: Curve3D = (track.get_node("Centerline") as Path3D).curve
	var length: float = track.course_length if track.is_climb() else curve.get_baked_length()
	_track_descriptions[index] = ("%s\n%.1f km" % [track.description, length / 1000.0]).strip_edges()
	_track_signatures[index] = track.signature()
	_track_lanes[index] = TrackLine.new(curve, track.segment_length, track.has_relief,
			track.course_length)
	_track_half_widths[index] = track.road_width * 0.5
	_track_grips[index] = track.road_grip()
	var points: PackedVector3Array = []
	for i: int in PREVIEW_POINTS:
		points.append(curve.sample_baked(length * i / PREVIEW_POINTS))
	_track_lines[index] = points
	track.free()


func _is_sky_changing() -> bool:
	return _sky_row.selected == _skies.size()


## Ciel choisi, ou celui du départ si le temps doit changer.
func _chosen_sky() -> SkyPreset:
	if not _is_sky_changing():
		return _skies[_sky_row.selected]
	for sky: SkyPreset in _skies:
		if sky.resource_path.get_file().get_basename() == CHANGING_SKY_START:
			return sky
	return _skies[0]


func _is_random_track() -> bool:
	return not _is_arena() and not _is_climb() and _track_row.selected == _tracks.size()


## Circuit du joueur choisi, ou null.
func _chosen_design() -> CircuitDesign:
	var index: int = _track_row.selected - _tracks.size() - 1
	return _designs[index] if index >= 0 and not _is_arena() and not _is_climb() else null


func _draw_random_track(number: int) -> void:
	_track_number = clampi(number, 1, TrackGenerator.MAX_NUMBER)
	_number_box.set_value_no_signal(_track_number)
	_describe_track(TrackGenerator.generate(_track_number), _tracks.size())
	_show_track()
	_show_record()
	_store_choices()


func _read_arenas() -> PackedStringArray:
	var names: PackedStringArray = []
	for scene: PackedScene in _arenas:
		names.append(_describe_arena(scene.instantiate()))
	for design: ArenaDesign in _arena_designs:
		names.append(_describe_arena(design.build()))
	return names


## Relève ce que le menu montre d'une arène, puis libère celle-ci. Renvoie son nom.
func _describe_arena(arena: Arena) -> String:
	var title: String = arena.display_name
	_arena_descriptions.append(
			"%s\n%d m de diamètre" % [arena.description, roundi(arena.radius * 2.0)])
	_arena_signatures.append(arena.signature())
	_arena_lines.append(arena.outline())
	arena.free()
	return title


func _on_option_changed(index: int, row: OptionRow) -> void:
	_remembered[_key_of(row)] = index
	if row == _mode_row:
		if index in MODE_ARENAS:
			_remembered[&"ArenaRow"] = _find_arena(MODE_ARENAS[index])
		_fill_track_row()
		_fill_laps_row()
	_apply_mode_rules()
	if row == _track_row or row == _mode_row:
		_show_track()
	elif row == _car_row:
		_show_car()
	elif row == _sky_row:
		_showcase.show_sky(_chosen_sky())
	if row == _sky_row and _is_time_trial():
		_show_record()
	if row != _sky_row and (row != _laps_row or _is_arena()) and row != _damage_row \
			and row != _tires_row and row != _debris_row:
		_show_record()
	_store_choices()


func _store_choices() -> void:
	MenuMemory.store(_remembered, _ids, _track_number)


## Certains modes imposent des tours, des dégâts ou au moins un adversaire.
func _apply_mode_rules() -> void:
	var mode: int = _mode_row.selected
	_mode_text.text = MODE_TEXTS[mode]
	if mode not in SOLO_MODES and _opponents_row.selected == 0:
		_opponents_row.selected = 1
		_remembered[_opponents_row.name] = 1
	_opponents_row.title = "Alliés" if mode == RaceConfig.Mode.BOSS else "Adversaires"
	if mode == RaceConfig.Mode.RIDE:
		_opponents_row.title = "Circulation"
	_opponents_row.locked_text = LOCKED_OPPONENTS.get(mode, "")
	# Les leçons ne tiennent que sur la piste d'essai.
	_track_row.locked_text = _track_row.options[_track_row.selected] \
			if mode == RaceConfig.Mode.SCHOOL else ""
	_laps_row.locked_text = "Sans" if mode == RaceConfig.Mode.SCHOOL else ""
	if _is_climb():
		_laps_row.locked_text = "1"
	if mode == RaceConfig.Mode.ELIMINATION:
		_laps_row.locked_text = str(_opponents_row.selected)
	var has_own_damage: bool = mode in OWN_DAMAGE_MODES or _is_arena()
	_damage_row.locked_text = "Élevés" if has_own_damage else ""
	if mode == RaceConfig.Mode.SCHOOL or _is_ride():
		_damage_row.locked_text = "Aucun"
	if _is_city_ride():
		_damage_row.locked_text = DAMAGE_NAMES[1]
		_laps_row.locked_text = "Sans"
	_tires_row.locked_text = "Inusables" if _is_arena() or _is_ride() else ""
	_debris_row.locked_text = DEBRIS_NAMES[0] \
			if _is_arena() or _is_time_trial() or _is_ride() else ""
	_sky_row.locked_text = _chosen_sky().display_name \
			if _is_sky_changing() and mode in STEADY_MODES else ""
	_difficulty_row.locked_text = "Aucune" if _is_ride() else ""
	if _is_ride():
		_sky_row.locked_text = Dusk.skies()[0].display_name


func _is_arena() -> bool:
	return RaceConfig.is_arena_mode(_mode_row.selected)


func _is_time_trial() -> bool:
	return _mode_row.selected == RaceConfig.Mode.TIME_TRIAL or _is_climb()


func _is_ride() -> bool:
	return _mode_row.selected == RaceConfig.Mode.RIDE


func _is_city_ride() -> bool:
	return _is_ride() and _track_row.selected == _ids_of(_tracks).find(CITY_TRACK)


func _is_climb() -> bool:
	return _mode_row.selected == RaceConfig.Mode.CLIMB


## Rang du circuit choisi dans les relevés du menu.
func _track_index() -> int:
	return _track_row.selected + (_track_names.size() if _is_climb() else 0)


## La même ligne propose les circuits, les côtes ou les arènes, selon le mode.
func _fill_track_row() -> void:
	_track_row.title = "Arène" if _is_arena() else "Circuit"
	_track_row.options = _arena_names if _is_arena() else _track_names
	if _is_climb():
		_track_row.title = "Côte"
		_track_row.options = _climb_names
	_track_row.selected = clampi(
			_remembered.get(_track_key(), 0), 0, _track_row.options.size() - 1)


## La ligne des tours propose les bonus dans une arène.
func _fill_laps_row() -> void:
	_laps_row.title = "Bonus" if _is_arena() else "Tours"
	if _mode_row.selected == RaceConfig.Mode.SPECIAL:
		_laps_row.title = "Spéciales"
	var choices: PackedStringArray = ["Sans", "Avec"]
	if not _is_arena():
		choices.clear()
		for count: int in LAP_CHOICES:
			choices.append(str(count))
	_laps_row.options = choices
	_laps_row.selected = clampi(_remembered.get(_key_of(_laps_row), 0), 0, choices.size() - 1)


## Nom sous lequel le choix d'une ligne est retenu.
func _key_of(row: OptionRow) -> StringName:
	if row == _track_row:
		return _track_key()
	return &"PickupRow" if row == _laps_row and _is_arena() else row.name


func _track_key() -> StringName:
	if _is_climb():
		return &"ClimbRow"
	if _is_ride():
		return &"RideRow"
	return &"ArenaRow" if _is_arena() else _track_row.name


func _show_track() -> void:
	_outline.has_start_line = not _is_arena()
	_outline.is_closed = not _is_climb()
	_number_panel.visible = _is_random_track()
	var index: int = _track_index()
	if _is_random_track() and _track_lines[index].is_empty():
		_draw_random_track(_track_number if _track_number > 0 else _any_number())
		return
	_outline.show_line(_arena_lines[index] if _is_arena() else _track_lines[index])
	_track_text.text = _arena_descriptions[index] if _is_arena() else _track_descriptions[index]


func _any_number() -> int:
	return randi_range(1, TrackGenerator.MAX_NUMBER)


func _show_car() -> void:
	var specs: CarSpecs = _cars[_car_row.selected]
	_showcase.show_car(specs, Settings.load_livery(specs))
	var layout: String = "propulsion"
	if specs.front_drive_ratio >= 1.0:
		layout = "traction"
	elif specs.front_drive_ratio > 0.0:
		layout = "4 roues motrices"
	_car_text.text = "%s\n%d kg, %d N·m, %s" % [
		specs.description, specs.mass, specs.max_torque, layout]
	if not Settings.load_setup(RecordBook.id_of(specs)).is_default():
		_car_text.text += ", réglages personnels"


## Record de la voiture choisie, et meilleur temps toutes voitures confondues.
func _show_record() -> void:
	_ghost_buttons.visible = _is_time_trial()
	# Les boutons des fantômes passeraient sinon sous le panneau de la voiture.
	_outline.custom_minimum_size.y = \
			TRIAL_OUTLINE_HEIGHT if _is_time_trial() else OUTLINE_HEIGHT
	if _is_ride():
		_record_text.text = ""
		return
	if _is_arena():
		var config: RaceConfig = _build_config()
		var rules: ArenaRules = config.create_arena_rules()
		var record: float = ArenaRecords.load_score(
				ArenaRecords.section_of(rules, _arena_signatures[_track_row.selected]),
				ArenaRecords.key_of(config, config.player_car))
		_record_text.text = "Record avec ces réglages (%s) :\n%s : %s" % [
			DrivingStyle.name_of(DrivingStyle.choice),
			rules.score_name(), rules.format_score(record)]
		return
	var index: int = _track_index()
	var track_id: String = _track_id()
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
	_record_text.text = "Record %s : %s" % [
			DrivingStyle.name_of(DrivingStyle.choice), TimeFormat.lap(selected_time)]
	if best_car:
		_record_text.text += "\nMeilleur temps : %s (%s)" % [
			TimeFormat.lap(best_time), best_car.display_name]
	if _is_time_trial():
		_show_medals(selected_time)


func _track_id() -> String:
	if _chosen_design():
		return _chosen_design().id()
	if _is_climb():
		return RecordBook.id_of(_climbs[_track_row.selected])
	return RaceConfig.random_track_id(_track_number) if _is_random_track() \
			else RecordBook.id_of(_tracks[_track_row.selected])


## Temps des médailles, et bouton d'export si le joueur a un tour à partager.
func _show_medals(record_time: float) -> void:
	var medals: MedalTimes = MedalTimes.new(_track_lanes[_track_index()],
			_track_half_widths[_track_index()], _cars[_car_row.selected],
			_track_grips[_track_index()])
	var won: int = medals.medal_for(record_time)
	_record_text.text = "Record %s : %s%s\n%s" % [
			DrivingStyle.name_of(DrivingStyle.choice), TimeFormat.lap(record_time),
			" (%s)" % MedalTimes.NAMES[won] if won >= 0 else "", medals.text()]
	(%ExportButton as Button).disabled = not is_finite(record_time)
	if GhostFile.load_rival(_track_id(), _track_signatures[_track_index()],
			RecordBook.id_of(_cars[_car_row.selected])):
		_record_text.text += "\nFantôme reçu : prêt"


func _export_ghost() -> void:
	var car_id: String = RecordBook.id_of(_cars[_car_row.selected])
	var signature: int = _track_signatures[_track_index()]
	var record: LapRecording = RecordBook.load_record(_track_id(), signature, car_id)
	if record:
		_ghost_exchange.save(GhostFile.encode(record, _track_id(), signature, car_id),
				GhostFile.file_name(_track_id(), car_id))


## Un fantôme reçu choisit lui-même son circuit et sa voiture dans le menu.
func _import_ghost(bytes: PackedByteArray) -> void:
	var data: Dictionary = GhostFile.decode(bytes)
	var car: int = _cars.find_custom(func(specs: CarSpecs) -> bool:
		return RecordBook.id_of(specs) == data.get("car"))
	var is_same_track: Callable = func(scene: PackedScene) -> bool:
		return RecordBook.id_of(scene) == data.get("track")
	var climb: int = _climbs.find_custom(is_same_track)
	var track: int = climb if climb >= 0 else _tracks.find_custom(is_same_track)
	if track < 0:
		track = _designs.find_custom(func(design: CircuitDesign) -> bool:
			return design.id() == data.get("track"))
		track = _find_design(data) if track < 0 else track
		track += _tracks.size() + 1 if track >= 0 else 0
	var number: int = RaceConfig.number_of(data.get("track", ""))
	if data.is_empty() or car < 0 or (track < 0 and number == 0):
		_record_text.text = "Ce fichier n'est pas un fantôme pour cette version du jeu."
		return
	if _is_climb() != (climb >= 0):
		_mode_row.selected = RaceConfig.Mode.CLIMB if climb >= 0 else RaceConfig.Mode.TIME_TRIAL
		_on_option_changed(_mode_row.selected, _mode_row)
	_car_row.selected = car
	_on_option_changed(car, _car_row)
	_track_row.selected = track if track >= 0 else _tracks.size()
	_on_option_changed(_track_row.selected, _track_row)
	if number > 0:
		_draw_random_track(number)
	if _track_signatures[_track_index()] != data["signature"]:
		_record_text.text = "Ce fantôme vient d'une autre version du circuit."
		return
	GhostFile.store(data)
	_show_record()
	var style: DrivingStyle.Kind = GhostFile.style_of(data)
	if style != DrivingStyle.choice:
		_record_text.text = "Fantôme reçu en %s : changez la conduite dans les options." \
				% DrivingStyle.name_of(style)


## Circuit dessiné au même tracé, quel que soit son nom ici. Le fantôme prend alors ce nom.
func _find_design(data: Dictionary) -> int:
	for i: int in _designs.size():
		if data.get("signature") == _track_signatures[_tracks.size() + 1 + i]:
			data["track"] = _designs[i].id()
			return i
	return -1


func _start() -> void:
	_launch(_build_config())


func _launch(config: RaceConfig) -> void:
	if config.is_arena():
		ArenaMatch.next_config = config
		LoadingScreen.cover(get_tree(), get_tree().change_scene_to_file.bind(ARENA_MATCH_SCENE))
	else:
		Race.next_config = config
		LoadingScreen.cover(get_tree(), get_tree().change_scene_to_file.bind(RACE_SCENE))


func _build_config() -> RaceConfig:
	var config: RaceConfig = RaceConfig.new()
	config.mode = _mode_row.selected as RaceConfig.Mode
	if _is_arena():
		if _track_row.selected < _arenas.size():
			config.arena_scene = _arenas[_track_row.selected]
		else:
			config.arena_design = _arena_designs[_track_row.selected - _arenas.size()]
	elif _is_climb():
		config.track_scene = _climbs[_track_row.selected]
	elif _chosen_design():
		config.circuit = _chosen_design()
	elif _is_random_track():
		config.track_number = _track_number
	else:
		config.track_scene = _tracks[_track_row.selected]
	config.sky = _chosen_sky()
	config.has_changing_weather = _is_sky_changing() and config.mode not in STEADY_MODES
	config.has_lasting_debris = _debris_row.selected == 1 and not _is_arena() \
			and not _is_time_trial() and not _is_ride()
	if _is_ride():
		config.sky = Dusk.skies()[0]
	if _is_arena():
		config.has_pickups = _laps_row.selected == 1 and config.mode != RaceConfig.Mode.SCHOOL
	else:
		config.lap_count = LAP_CHOICES[_laps_row.selected]
	var model: CarSpecs = _cars[_car_row.selected]
	config.player_car = Settings.load_setup(RecordBook.id_of(model)).applied_to(model)
	config.player_livery = Settings.load_livery(model)
	config.player_gadget = Settings.load_gadget(RecordBook.id_of(model))
	if _is_ride():
		config.player_gadget = CarGadget.Kind.NONE
	config.damage_intensity = DAMAGE_INTENSITIES[_damage_row.selected]
	config.tire_wear = TIRE_WEARS[_tires_row.selected]
	var opponent_count: int = _opponents_row.selected
	if config.mode == RaceConfig.Mode.WAVES:
		opponent_count = _drivers.size()
	elif config.mode in LOCKED_OPPONENTS or _is_time_trial():
		opponent_count = 0
	for i: int in opponent_count:
		config.opponents.append(
				_drivers[i].adjusted(DIFFICULTY_OFFSETS[_difficulty_row.selected]))
	config.player_grid_slot = config.opponents.size()
	config.difficulty = _difficulty_row.selected
	return config
