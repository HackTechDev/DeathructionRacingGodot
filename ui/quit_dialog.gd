class_name QuitDialog
extends CanvasLayer
## Demande confirmation avant de fermer le jeu, que le joueur clique sur la croix de la fenêtre
## ou sur un bouton Quitter. Reste en place d'un écran à l'autre.

const THEME: Theme = preload("res://ui/menu_theme.tres")
const TITLE: String = "Quitter le jeu ?"
const PLAY_TEXT: String = "La partie en cours sera perdue."
const EDITOR_TEXT: String = "Ce qui n'est pas enregistré sera perdu."
const BUTTON_WIDTH: float = 180.0

static var _current: QuitDialog

var _text: Label
var _stay_button: Button
var _quit_button: Button
var _was_paused: bool = false
## Bouton choisi avant l'ouverture : il reprend la main ensuite.
var _previous_focus: Control


## Un jeu ne peut pas fermer l'onglet du navigateur : ses boutons Quitter se cachent.
static func can_quit() -> bool:
	return not OS.has_feature("web")


## À appeler au lancement : la croix de la fenêtre passe alors par ici.
static func install(tree: SceneTree) -> void:
	if is_instance_valid(_current) or not can_quit():
		return
	_current = QuitDialog.new()
	tree.auto_accept_quit = false
	tree.root.add_child.call_deferred(_current)


static func ask() -> void:
	if is_instance_valid(_current) and _current.is_inside_tree():
		_current.open()


func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()


func _ready() -> void:
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.theme = THEME
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	panel.add_child(column)
	_add_label(column, 30).text = TITLE
	_text = _add_label(column, 18)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 14)
	column.add_child(buttons)
	_stay_button = _add_button(buttons, "Annuler", close)
	_quit_button = _add_button(buttons, "Quitter", get_tree().quit)
	# Les flèches ne doivent pas atteindre les boutons de l'écran d'en dessous.
	for button: Button in [_stay_button, _quit_button] as Array[Button]:
		var other: NodePath = button.get_path_to(_quit_button if button == _stay_button else _stay_button)
		button.focus_neighbor_left = other
		button.focus_neighbor_right = other
		button.focus_neighbor_top = ^"."
		button.focus_neighbor_bottom = ^"."
		button.focus_next = other
		button.focus_previous = other


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		# Pendant la notification, l'ordre des écrans ne peut pas changer.
		open.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
	get_viewport().set_input_as_handled()


func open() -> void:
	if visible:
		return
	# Dernier enfant de la racine : il reçoit les touches avant l'écran d'en dessous.
	get_parent().move_child(self, -1)
	_text.text = _warning()
	_text.visible = not _text.text.is_empty()
	_was_paused = get_tree().paused
	get_tree().paused = true
	_previous_focus = get_viewport().gui_get_focus_owner()
	show()
	_stay_button.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = _was_paused
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()
	else:
		_stay_button.release_focus()


## Ce que le joueur perdrait, ou rien.
func _warning() -> String:
	var scene: Node = get_tree().current_scene
	if scene is GameSession and not (scene as GameSession).is_over():
		return PLAY_TEXT
	return EDITOR_TEXT if scene is TrackEditor or scene is ArenaEditor else ""


func _add_label(column: VBoxContainer, size: int) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	column.add_child(label)
	return label


func _add_button(row: HBoxContainer, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size.x = BUTTON_WIDTH
	button.pressed.connect(action)
	row.add_child(button)
	return button
