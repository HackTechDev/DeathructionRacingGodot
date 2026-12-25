class_name TrackEditor
extends Node
## Éditeur de circuits du joueur : plan à gauche, réglages à droite.

const RACE_SCENE: String = "res://scenes/race.tscn"
const MENU_SCENE: String = "res://scenes/main_menu.tscn"
const SCENE: String = "res://scenes/track_editor.tscn"
const TEST_LAPS: int = 3
## Pendant un geste, le tracé est vérifié à cet intervalle (s).
const CHECK_INTERVAL: float = 0.25
const MAX_UNDO: int = 200
const GOOD_COLOR: Color = Color(0.5, 0.95, 0.55)
const BAD_COLOR: Color = Color(1.0, 0.6, 0.45)
const HELP: String = "Glissez un point. Cliquez sur la piste pour en ajouter un.\nClic droit : supprimer. Molette : zoom. Ctrl+Z : annuler."

## Circuit en cours, gardé pendant un essai.
static var _current: CircuitDesign

var _saved: Array[CircuitDesign] = []
var _undo: Array[CircuitDesign] = []
## État avant le geste en cours.
var _before: CircuitDesign
var _check_timer: float = 0.0
var _is_check_needed: bool = false
var _is_filling: bool = false

@onready var _canvas: CircuitCanvas = %Canvas
@onready var _list: OptionRow = %CircuitRow
@onready var _name: LineEdit = %CircuitName
@onready var _width: HSlider = %WidthSlider
@onready var _width_text: Label = %WidthText
@onready var _runoff: HSlider = %RunoffSlider
@onready var _runoff_text: Label = %RunoffText
@onready var _height: HSlider = %HeightSlider
@onready var _height_text: Label = %HeightText
@onready var _surface: OptionRow = %SurfaceRow
@onready var _desert: CheckButton = %DesertButton
@onready var _status: Label = %StatusText
@onready var _test_button: Button = %TestButton
@onready var _delete_button: Button = %DeleteButton
@onready var _confirm: ConfirmationDialog = %ConfirmDelete
@onready var _exchange: FileExchange = $FileExchange


func _ready() -> void:
	Settings.prepare(get_tree())
	(%HelpText as Label).text = HELP
	_name.max_length = CircuitDesign.MAX_NAME
	_setup_slider(_width, CircuitDesign.WIDTHS)
	_setup_slider(_runoff, CircuitDesign.RUNOFFS)
	_setup_slider(_height, Vector2(0.0, CircuitDesign.MAX_HEIGHT))
	_canvas.edited.connect(_on_canvas_edited)
	_canvas.selection_changed.connect(_on_selection_changed)
	_name.text_changed.connect(func(text: String) -> void:
		_current.name = text
		_check())
	_width.value_changed.connect(_on_setting_changed)
	_runoff.value_changed.connect(_on_setting_changed)
	_height.value_changed.connect(_on_setting_changed)
	_surface.options = CircuitDesign.SURFACE_NAMES
	_surface.option_changed.connect(_on_setting_changed.unbind(1).bind(0.0))
	_desert.toggled.connect(_on_setting_changed.unbind(1).bind(0.0))
	_list.option_changed.connect(_on_circuit_chosen)
	(%NewButton as Button).pressed.connect(func() -> void: _edit(CircuitDesign.new()))
	(%RandomButton as Button).pressed.connect(_draw_at_random)
	(%SaveButton as Button).pressed.connect(_save)
	_test_button.pressed.connect(_test)
	_delete_button.pressed.connect(_confirm.popup_centered)
	_confirm.confirmed.connect(_delete)
	(%ExportButton as Button).pressed.connect(func() -> void:
		_exchange.save(_current.to_bytes(),
				"%s.%s" % [_current.id(), CircuitDesign.EXTENSION]))
	(%ImportButton as Button).pressed.connect(_exchange.pick)
	_exchange.opened.connect(_import)
	(%ArenasButton as Button).pressed.connect(
			get_tree().change_scene_to_file.bind(ArenaEditor.SCENE))
	(%BackButton as Button).pressed.connect(get_tree().change_scene_to_file.bind(MENU_SCENE))
	_refresh_list()
	_edit.call_deferred(_current if _current else CircuitDesign.new())


func _process(delta: float) -> void:
	_check_timer -= delta
	if _is_check_needed and _check_timer <= 0.0:
		_check()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not key.pressed:
		return
	if key.keycode == KEY_Z and key.is_command_or_control_pressed():
		_undo_last()
	elif key.keycode == KEY_DELETE:
		_canvas.remove_selected()


func _setup_slider(slider: HSlider, limits: Vector2) -> void:
	slider.min_value = limits.x
	slider.max_value = limits.y
	slider.step = 1.0


## Affiche un circuit et repart d'un historique vide.
func _edit(design: CircuitDesign) -> void:
	_undo.clear()
	_show(design)
	_canvas.fit()


func _show(design: CircuitDesign) -> void:
	_current = design
	_before = design.copy()
	_canvas.design = design
	_is_filling = true
	_name.text = design.name
	_width.value = design.road_width
	_runoff.value = design.runoff_width
	_desert.button_pressed = design.is_desert
	_surface.selected = design.surface
	_is_filling = false
	_canvas.refresh()
	_check()


func _on_canvas_edited(is_over: bool) -> void:
	_is_check_needed = true
	if is_over:
		_remember()
		_check()


## Un geste terminé peut être annulé.
func _remember() -> void:
	if _current.is_same(_before):
		return
	_undo.append(_before)
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()
	_before = _current.copy()


func _undo_last() -> void:
	if not _undo.is_empty():
		_show(_undo.pop_back())


func _on_selection_changed(index: int) -> void:
	_height.editable = index >= 0
	_is_filling = true
	_height.value = _canvas.design.points[index].y if index >= 0 else 0.0
	_is_filling = false
	_show_values()


func _on_setting_changed(_value: float) -> void:
	if _is_filling:
		return
	_current.road_width = _width.value
	_current.runoff_width = _runoff.value
	_current.is_desert = _desert.button_pressed
	_current.surface = _surface.selected as CircuitDesign.Surface
	if _canvas.selected >= 0:
		_current.points[_canvas.selected].y = _height.value
	_canvas.refresh()
	_remember()
	_is_check_needed = true
	_show_values()


func _show_values() -> void:
	_width_text.text = "Largeur : %d m" % roundi(_width.value)
	_runoff_text.text = "Dégagement : %d m" % roundi(_runoff.value)
	_desert.disabled = _current.surface == CircuitDesign.Surface.SNOW
	_height_text.text = "Hauteur du point : %d m" % roundi(_height.value) \
			if _canvas.selected >= 0 else "Hauteur : choisissez un point"


func _check() -> void:
	_is_check_needed = false
	_check_timer = CHECK_INTERVAL
	var problems: PackedStringArray = _current.problems()
	if _current.name.strip_edges().is_empty():
		problems.append("Donnez un nom au circuit.")
	_status.text = "Prêt à rouler : %d m" % roundi(_current.curve().get_baked_length()) \
			if problems.is_empty() else "\n".join(problems)
	_status.modulate = GOOD_COLOR if problems.is_empty() else BAD_COLOR
	_test_button.disabled = not problems.is_empty()
	_delete_button.disabled = not CircuitLibrary.contains(_current)
	_show_values()


## Tracé tiré au hasard, à retoucher ensuite.
func _draw_at_random() -> void:
	var track: Track = TrackGenerator.generate(randi_range(1, TrackGenerator.MAX_NUMBER))
	var curve: Curve3D = (track.get_node("Centerline") as Path3D).curve
	var design: CircuitDesign = CircuitDesign.new()
	design.points.clear()
	for i: int in curve.point_count:
		design.points.append(curve.get_point_position(i).snappedf(1.0))
	design.road_width = roundf(track.road_width)
	design.runoff_width = roundf(track.runoff_width)
	track.free()
	_edit(design)


func _save() -> void:
	if _current.name.strip_edges().is_empty():
		return
	if not CircuitLibrary.store(_current):
		_status.text = "Le circuit n'a pas pu être enregistré."
		return
	_refresh_list()
	_check()
	_status.text += "\nEnregistré." if not _test_button.disabled \
			else "\nBrouillon enregistré : il sera dans le menu une fois corrigé."


## Un circuit reçu rejoint aussitôt la liste du joueur.
func _import(bytes: PackedByteArray) -> void:
	var design: CircuitDesign = CircuitDesign.from_bytes(bytes)
	if not design:
		_status.text = "Ce fichier n'est pas un circuit pour cette version du jeu."
		_status.modulate = BAD_COLOR
		return
	var is_stored: bool = CircuitLibrary.adopt(design)
	_refresh_list()
	_edit(design)
	_status.text += "\nCircuit reçu et enregistré." if is_stored \
			else "\nLe circuit reçu n'a pas pu être enregistré."


func _delete() -> void:
	CircuitLibrary.erase(_current)
	_refresh_list()
	_edit(CircuitDesign.new())


## La première ligne de la liste invite à choisir.
func _refresh_list() -> void:
	_saved = CircuitLibrary.all()
	var names: PackedStringArray = ["…"]
	for design: CircuitDesign in _saved:
		names.append(design.name)
	_list.options = names
	_list.selected = 0
	_list.locked_text = "" if not _saved.is_empty() else "aucun"


func _on_circuit_chosen(index: int) -> void:
	if index > 0:
		_edit(_saved[index - 1].copy())


func _test() -> void:
	var config: RaceConfig = RaceConfig.new()
	config.circuit = _current.copy()
	config.lap_count = TEST_LAPS
	config.damage_intensity = 0.0
	config.tire_wear = 0.0
	config.return_scene = SCENE
	Race.next_config = config
	LoadingScreen.cover(get_tree(), get_tree().change_scene_to_file.bind(RACE_SCENE))
