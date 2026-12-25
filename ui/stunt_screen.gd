class_name StuntScreen
extends CanvasLayer
## Avant de quitter une partie de cascades : ses meilleurs sauts, à revoir un par un ou à la suite.

signal replay_requested(moments: Array[Highlight])
signal menu_requested
signal closed

var _stunts: Array[Highlight] = []

@onready var _list: VBoxContainer = %List
@onready var _replay_button: Button = %ReplayButton


func _ready() -> void:
	hide()
	_replay_button.pressed.connect(_replay_all)
	(%MenuButton as Button).pressed.connect(menu_requested.emit)
	(%BackButton as Button).pressed.connect(close)


## `stunts` : de la meilleure à la moins bonne.
func open(stunts: Array[Highlight]) -> void:
	_stunts = stunts
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for i: int in stunts.size():
		var button: Button = Button.new()
		button.text = "%d.  %s   +%d" % [i + 1, stunts[i].title, stunts[i].stunt_points]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(func() -> void:
			replay_requested.emit([stunts[i]] as Array[Highlight]))
		_list.add_child(button)
	resume()


## Revient à l'écran après un ralenti.
func resume() -> void:
	show()
	_replay_button.grab_focus()


func close() -> void:
	hide()
	closed.emit()


## Toutes les cascades, dans l'ordre de la partie.
func _replay_all() -> void:
	var moments: Array[Highlight] = _stunts.duplicate()
	moments.sort_custom(func(a: Highlight, b: Highlight) -> bool: return a.index < b.index)
	replay_requested.emit(moments)


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
