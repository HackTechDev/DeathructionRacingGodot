class_name OptionRow
extends Button
## Choix dans une liste : clic à gauche ou à droite, ou flèches et manette.

signal option_changed(index: int)

@export var title: String = ""
@export var options: PackedStringArray = []: set = _set_options

var selected: int = 0: set = _set_selected


func _ready() -> void:
	_refresh()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left", true):
		_step(-1)
	elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("ui_accept"):
		_step(1)
	elif event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
			return
		grab_focus()
		_step(-1 if click.position.x < size.x * 0.5 else 1)
	else:
		return
	accept_event()


func _step(direction: int) -> void:
	if options.is_empty():
		return
	selected = posmod(selected + direction, options.size())
	option_changed.emit(selected)


func _refresh() -> void:
	var value: String = options[selected] if selected < options.size() else ""
	text = "%s      ◀  %s  ▶" % [title, value]


func _set_options(value: PackedStringArray) -> void:
	options = value
	selected = clampi(selected, 0, maxi(options.size() - 1, 0))


func _set_selected(value: int) -> void:
	selected = value
	_refresh()
