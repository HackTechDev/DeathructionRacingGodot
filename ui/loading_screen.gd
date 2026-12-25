class_name LoadingScreen
extends CanvasLayer
## Message d'attente pendant qu'une partie se prépare. Le décor est construit d'un seul tenant,
## sans qu'aucune image ne soit dessinée : une animation resterait figée.

const THEME: Theme = preload("res://ui/menu_theme.tres")
const TITLE: String = "Chargement…"
const TEXT: String = "Le décor se construit, un instant."
const BACKGROUND: Color = Color(0.03, 0.05, 0.09, 0.94)
## Images laissées à l'écran pour montrer le message, puis pour la première vue du jeu.
const FRAMES: int = 3

static var _current: LoadingScreen


## Montre le message, puis appelle `change`, qui change de scène et renvoie une erreur ou OK.
static func cover(tree: SceneTree, change: Callable) -> void:
	# Un second appui sur le bouton ne lance pas deux parties.
	if is_instance_valid(_current):
		return
	_current = LoadingScreen.new()
	tree.root.add_child(_current)
	_current._run(change)


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var back: ColorRect = ColorRect.new()
	back.color = BACKGROUND
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.theme = THEME
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	center.add_child(column)
	_add_line(column, TITLE, 44)
	_add_line(column, TEXT, 20)


## Rien d'autre ne doit réagir pendant l'attente.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _run(change: Callable) -> void:
	var tree: SceneTree = get_tree()
	for i: int in FRAMES:
		await tree.process_frame
	if change.call() == OK:
		await tree.scene_changed
		for i: int in FRAMES:
			await tree.process_frame
	queue_free()


func _add_line(column: VBoxContainer, text: String, size: int) -> void:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	column.add_child(label)
