class_name PauseMenu
extends CanvasLayer
## Menu de pause. Reste actif pendant que le reste du jeu est arrêté.

signal restart_requested
signal menu_requested
signal quit_requested

## Faux quand un autre écran a la main, comme les résultats.
var enabled: bool = true

@onready var _resume_button: Button = %ResumeButton
@onready var _options: OptionsScreen = $OptionsScreen
@onready var _photo: PhotoMode = $PhotoMode


func _ready() -> void:
	hide()
	_resume_button.pressed.connect(_set_paused.bind(false))
	(%OptionsButton as Button).pressed.connect(_options.open)
	_options.closed.connect(_resume_button.grab_focus)
	(%PhotoButton as Button).pressed.connect(_photo.open)
	_photo.closed.connect(_resume_button.grab_focus)
	(%RestartButton as Button).pressed.connect(restart_requested.emit)
	(%MenuButton as Button).pressed.connect(menu_requested.emit)
	(%QuitButton as Button).pressed.connect(quit_requested.emit)


func _unhandled_input(event: InputEvent) -> void:
	if enabled and event.is_action_pressed("pause"):
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
	elif enabled and event.is_action_pressed("photo"):
		_set_paused(true)
		_photo.open()
		get_viewport().set_input_as_handled()


## Rouvre la pause, là où un autre écran l'avait remplacée.
func reopen() -> void:
	enabled = true
	_set_paused(true)


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused
	if paused:
		_resume_button.grab_focus()
