class_name ArenaHud
extends CanvasLayer
## Affichage d'une partie en arène.

const MESSAGE_DURATION: float = 2.5
## Rappel des touches : pendant le décompte et les premiers mètres.
const HELP_DURATION: float = 7.0
const COUNTDOWN_DURATION: float = 1.0

var _message_timer: float = 0.0
var _countdown_timer: float = 0.0

@onready var _dashboard: Dashboard = %Dashboard
@onready var _map: ArenaMap = %ArenaMap
@onready var _wrecks_title: Label = %WrecksTitle
@onready var _wrecks_label: Label = %WrecksLabel
@onready var _time_label: Label = %TimeLabel
@onready var _record_label: Label = %RecordLabel
@onready var _message: Label = %Message
@onready var _hint: Label = %Hint
@onready var _countdown: Label = %Countdown


func _ready() -> void:
	_message.hide()
	_countdown.hide()


func setup(arena: Arena, player: Car, targets: Array[Car]) -> void:
	_dashboard.follow(player)
	_map.setup(arena, player, targets)


func show_hint(text: String) -> void:
	(_hint.get_parent() as Control).visible = not text.is_empty()
	_hint.text = text


func show_ball(ball: Node3D) -> void:
	_map.ball = ball


func show_pickups(pickups: Array[Pickup]) -> void:
	_map.pickups = pickups


func show_record(text: String) -> void:
	_record_label.text = text


func show_progress(elapsed: float, title: String, wrecks: String) -> void:
	_wrecks_title.text = title
	_wrecks_label.text = wrecks
	_time_label.text = TimeFormat.lap(elapsed)


## Affiche un chiffre du décompte, ou le signal de départ à 0.
func show_countdown(seconds_left: int, start_text: String = "") -> void:
	_countdown.text = str(seconds_left) if seconds_left > 0 else start_text
	_countdown.show()
	_countdown_timer = COUNTDOWN_DURATION


## Touches de l'équipement, si la voiture en a un.
func show_gear_help(car: Car) -> void:
	var text: String = GearIndicator.help_text(car)
	if text:
		show_message(text, HELP_DURATION)


func show_message(text: String, duration: float = MESSAGE_DURATION) -> void:
	_message.text = text
	_message.show()
	_message_timer = duration


func _process(delta: float) -> void:
	_message_timer -= delta
	if _message_timer <= 0.0:
		_message.hide()
	_countdown_timer -= delta
	if _countdown_timer <= 0.0:
		_countdown.hide()
