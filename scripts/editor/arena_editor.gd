class_name ArenaEditor
extends Node
## Éditeur d'arènes du joueur : plan à gauche, réglages à droite.

const ARENA_SCENE: String = "res://scenes/arena/arena_match.tscn"
const MENU_SCENE: String = "res://scenes/main_menu.tscn"
const SCENE: String = "res://scenes/arena_editor.tscn"
const TEST_OPPONENTS: int = 3
const ANGLE_STEP: float = 5.0
const MAX_UNDO: int = 200
const GOOD_COLOR: Color = Color(0.5, 0.95, 0.55)
const BAD_COLOR: Color = Color(1.0, 0.6, 0.45)
const HELP: String = "Choisissez une pièce, puis cliquez pour la poser. Glissez-la pour la déplacer.\nClic droit : supprimer. Ctrl+Z : annuler.\nLes voitures partent entre l'enceinte et la ligne jaune."

## Arène en cours, gardée pendant un essai.
static var _current: ArenaDesign

var _saved: Array[ArenaDesign] = []
var _undo: Array[ArenaDesign] = []
## État avant le geste en cours.
var _before: ArenaDesign
var _is_filling: bool = false

@onready var _canvas: ArenaCanvas = %Canvas
@onready var _list: OptionRow = %ArenaRow
@onready var _name: LineEdit = %ArenaName
@onready var _radius: HSlider = %RadiusSlider
@onready var _radius_text: Label = %RadiusText
@onready var _branches: HSlider = %BranchesSlider
@onready var _branches_text: Label = %BranchesText
@onready var _kinds: OptionRow = %KindRow
@onready var _angle: HSlider = %AngleSlider
@onready var _angle_text: Label = %AngleText
@onready var _status: Label = %StatusText
@onready var _test_button: Button = %TestButton
@onready var _delete_button: Button = %DeleteButton
@onready var _confirm: ConfirmationDialog = %ConfirmDelete
@onready var _exchange: FileExchange = $FileExchange


func _ready() -> void:
	Settings.prepare(get_tree())
	(%HelpText as Label).text = HELP
	_name.max_length = ArenaDesign.MAX_NAME
	_setup_slider(_radius, ArenaDesign.RADII, 1.0)
	# Le cran avant la première étoile vaut « ronde ».
	_setup_slider(_branches,
			Vector2(ArenaDesign.MIN_BRANCHES - 1, ArenaDesign.MAX_BRANCHES), 1.0)
	_setup_slider(_angle, Vector2(0.0, 360.0 - ANGLE_STEP), ANGLE_STEP)
	_kinds.options = ArenaPiece.names()
	_kinds.option_changed.connect(func(index: int) -> void: _canvas.next_kind = index)
	_canvas.edited.connect(_on_canvas_edited)
	_canvas.selection_changed.connect(_on_selection_changed)
	_name.text_changed.connect(func(text: String) -> void:
		_current.name = text
		_check())
	for slider: HSlider in [_radius, _branches, _angle] as Array[HSlider]:
		slider.value_changed.connect(_on_setting_changed)
	_list.option_changed.connect(_on_arena_chosen)
	(%NewButton as Button).pressed.connect(func() -> void: _edit(ArenaDesign.new()))
	(%ClearButton as Button).pressed.connect(_clear)
	(%SaveButton as Button).pressed.connect(_save)
	_test_button.pressed.connect(_test)
	_delete_button.pressed.connect(_confirm.popup_centered)
	_confirm.confirmed.connect(_delete)
	(%ExportButton as Button).pressed.connect(func() -> void:
		_exchange.save(_current.to_bytes(),
				"%s.%s" % [_current.id(), ArenaDesign.EXTENSION]))
	(%ImportButton as Button).pressed.connect(_exchange.pick)
	_exchange.opened.connect(_import)
	(%CircuitsButton as Button).pressed.connect(
			get_tree().change_scene_to_file.bind(TrackEditor.SCENE))
	(%BackButton as Button).pressed.connect(get_tree().change_scene_to_file.bind(MENU_SCENE))
	_refresh_list()
	_edit(_current if _current else ArenaDesign.new())


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not key.pressed:
		return
	if key.keycode == KEY_Z and key.is_command_or_control_pressed():
		if not _undo.is_empty():
			_show(_undo.pop_back())
	elif key.keycode == KEY_DELETE:
		_canvas.remove_selected()


func _setup_slider(slider: HSlider, limits: Vector2, step: float) -> void:
	slider.min_value = limits.x
	slider.max_value = limits.y
	slider.step = step


## Affiche une arène et repart d'un historique vide.
func _edit(design: ArenaDesign) -> void:
	_undo.clear()
	_show(design)


func _show(design: ArenaDesign) -> void:
	_current = design
	_before = design.copy()
	_canvas.design = design
	_is_filling = true
	_name.text = design.name
	_radius.value = design.radius
	_branches.value = design.branches
	_is_filling = false
	_canvas.refresh()
	_check()


func _on_canvas_edited(is_over: bool) -> void:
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


func _on_selection_changed(index: int) -> void:
	_angle.editable = index >= 0
	_is_filling = true
	_angle.value = _canvas.design.pieces[index].angle if index >= 0 else 0.0
	_is_filling = false
	_show_values()


func _on_setting_changed(_value: float) -> void:
	if _is_filling:
		return
	_current.radius = _radius.value
	_current.branches = ArenaDesign.valid_branches(roundi(_branches.value))
	if _canvas.selected >= 0:
		_current.pieces[_canvas.selected].angle = _angle.value
	_canvas.refresh()
	_remember()
	_check()


func _show_values() -> void:
	_radius_text.text = "Rayon : %d m" % roundi(_radius.value)
	_branches_text.text = "Forme : ronde" if _branches.value < ArenaDesign.MIN_BRANCHES \
			else "Forme : étoile à %d branches" % roundi(_branches.value)
	_angle_text.text = "Angle de la pièce : %d°" % roundi(_angle.value) \
			if _canvas.selected >= 0 else "Angle : choisissez une pièce"


func _check() -> void:
	var problems: PackedStringArray = _current.problems()
	if _current.name.strip_edges().is_empty():
		problems.append("Donnez un nom à l'arène.")
	_status.text = "Prête : %d pièces sur %d" % [
			_current.pieces.size(), ArenaDesign.MAX_PIECES] \
			if problems.is_empty() else "\n".join(problems)
	_status.modulate = GOOD_COLOR if problems.is_empty() else BAD_COLOR
	_test_button.disabled = not problems.is_empty()
	_delete_button.disabled = not ArenaLibrary.contains(_current)
	_show_values()


func _clear() -> void:
	_current.pieces.clear()
	_canvas.design = _current
	_canvas.refresh()
	_remember()
	_check()


func _save() -> void:
	if _current.name.strip_edges().is_empty():
		return
	if not ArenaLibrary.store(_current):
		_status.text = "L'arène n'a pas pu être enregistrée."
		return
	_refresh_list()
	_check()
	_status.text += "\nEnregistrée." if not _test_button.disabled \
			else "\nBrouillon enregistré : il sera dans le menu une fois corrigé."


## Une arène reçue rejoint aussitôt la liste du joueur.
func _import(bytes: PackedByteArray) -> void:
	var design: ArenaDesign = ArenaDesign.from_bytes(bytes)
	if not design:
		_status.text = "Ce fichier n'est pas une arène pour cette version du jeu."
		_status.modulate = BAD_COLOR
		return
	var is_stored: bool = ArenaLibrary.adopt(design)
	_refresh_list()
	_edit(design)
	_status.text += "\nArène reçue et enregistrée." if is_stored \
			else "\nL'arène reçue n'a pas pu être enregistrée."


func _delete() -> void:
	ArenaLibrary.erase(_current)
	_refresh_list()
	_edit(ArenaDesign.new())


## La première ligne de la liste invite à choisir.
func _refresh_list() -> void:
	_saved = ArenaLibrary.all()
	var names: PackedStringArray = ["…"]
	for design: ArenaDesign in _saved:
		names.append(design.name)
	_list.options = names
	_list.selected = 0
	_list.locked_text = "" if not _saved.is_empty() else "aucune"


func _on_arena_chosen(index: int) -> void:
	if index > 0:
		_edit(_saved[index - 1].copy())


func _test() -> void:
	var config: RaceConfig = RaceConfig.new()
	config.mode = RaceConfig.Mode.ARENA
	config.arena_design = _current.copy()
	config.opponents = Catalog.drivers().slice(0, TEST_OPPONENTS)
	config.return_scene = SCENE
	ArenaMatch.next_config = config
	LoadingScreen.cover(get_tree(), get_tree().change_scene_to_file.bind(ARENA_SCENE))
