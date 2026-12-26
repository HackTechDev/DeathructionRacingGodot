class_name PauseMenu
extends CanvasLayer
## Menu de pause. Reste actif pendant que le reste du jeu est arrêté.

signal restart_requested
signal menu_requested
signal quit_requested
## Le joueur veut remettre sa voiture sur ses roues.
signal upright_requested

const TITLE: String = "Pause"
const ROLLOVER_TITLE: String = "Voiture retournée !"

## Faux quand un autre écran a la main, comme les résultats.
var enabled: bool = true

@onready var _title: Label = %Title
@onready var _upright_button: Button = %UprightButton
@onready var _resume_button: Button = %ResumeButton
@onready var _options: OptionsScreen = $OptionsScreen
@onready var _photo: PhotoMode = $PhotoMode


func _ready() -> void:
	hide()
	_show_rollover(false)
	_upright_button.pressed.connect(func() -> void:
		_set_paused(false)
		upright_requested.emit())
	_resume_button.pressed.connect(_set_paused.bind(false))
	(%OptionsButton as Button).pressed.connect(_options.open)
	_options.closed.connect(_focus)
	(%PhotoButton as Button).pressed.connect(_photo.open)
	_photo.closed.connect(_focus)
	(%RestartButton as Button).pressed.connect(restart_requested.emit)
	(%MenuButton as Button).pressed.connect(menu_requested.emit)
	(%QuitButton as Button).pressed.connect(quit_requested.emit)
	(%QuitButton as Button).visible = QuitDialog.can_quit()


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


## La voiture ne peut plus repartir : le menu propose d'abord de la redresser.
func open_rollover() -> void:
	if enabled and not get_tree().paused:
		_show_rollover(true)
		_set_paused(true)


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused
	if paused:
		_focus()
	else:
		_show_rollover(false)


func _show_rollover(is_over: bool) -> void:
	_title.text = ROLLOVER_TITLE if is_over else TITLE
	_upright_button.visible = is_over


func _focus() -> void:
	(_upright_button if _upright_button.visible else _resume_button).grab_focus()
