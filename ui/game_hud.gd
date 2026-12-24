class_name GameHud
extends CanvasLayer
## Messages et décompte, communs aux courses et aux arènes.

## Rappel des touches : pendant le décompte et les premiers mètres (s).
const HELP_DURATION: float = 7.0
const COUNTDOWN_DURATION: float = 1.0

## Durée d'un message ordinaire (s).
var _message_duration: float = 2.5
var _message_timer: float = 0.0
var _countdown_timer: float = 0.0

@onready var _message: Label = %Message
@onready var _countdown: Label = %Countdown


func _ready() -> void:
	_message.hide()
	_countdown.hide()


## Affiche un chiffre du décompte, ou le signal de départ à 0.
func show_countdown(seconds_left: int, start_text: String = "Partez !") -> void:
	_countdown.text = str(seconds_left) if seconds_left > 0 else start_text
	_countdown.show()
	_countdown_timer = COUNTDOWN_DURATION


## Touches de l'équipement, si la voiture en a un.
func show_gear_help(car: Car) -> void:
	var text: String = GearIndicator.help_text(car)
	if text:
		show_message(text, HELP_DURATION)


func show_message(text: String, duration: float = _message_duration) -> void:
	_message.text = text
	_message.show()
	_message_timer = duration


func _update_timers(delta: float) -> void:
	_message_timer -= delta
	if _message_timer <= 0.0:
		_message.hide()
	_countdown_timer -= delta
	if _countdown_timer <= 0.0:
		_countdown.hide()
