class_name KeyRow
extends Button
## Touche d'une action. Un clic, puis la nouvelle touche ; Échap annule.

signal key_chosen(event: InputEventKey)

var action: StringName

var _is_listening: bool = false


func _init(for_action: StringName) -> void:
	action = for_action
	alignment = HORIZONTAL_ALIGNMENT_LEFT


func _ready() -> void:
	pressed.connect(_listen)
	focus_exited.connect(_stop)
	refresh()


func refresh() -> void:
	text = "%s :  %s" % [Settings.ACTIONS[action], ", ".join(Settings.key_names(action))]


func _listen() -> void:
	_is_listening = true
	text = "%s :  appuyez sur une touche…" % Settings.ACTIONS[action]


func _stop() -> void:
	_is_listening = false
	refresh()


## Avant l'interface : la touche choisie ne doit rien déclencher d'autre.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not _is_listening or not key or not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	_stop()
	if key.physical_keycode != KEY_ESCAPE:
		key_chosen.emit(key)
