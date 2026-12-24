class_name Hud
extends CanvasLayer
## Affichage de course du joueur.

const MESSAGE_DURATION: float = 3.5
## Rappel des touches : pendant le décompte et les premiers mètres.
const HELP_DURATION: float = 7.0
const COUNTDOWN_DURATION: float = 1.0
## Usure à partir de laquelle le joueur est prévenu.
const WEAR_WARNING: float = 0.7
const THREAT_COLOR: Color = Color(1.0, 0.35, 0.3)

var _tracker: LapTracker
## Voiture dont le tour est affiché.
var _paced: LapTracker
var _message_timer: float = 0.0
var _countdown_timer: float = 0.0
var _pit_time: float = 0.0
var _is_wear_announced: bool = false

@onready var _lap_label: Label = %LapLabel
@onready var _position_label: Label = %PositionLabel
@onready var _total_label: Label = %TotalLabel
@onready var _current_label: Label = %CurrentLabel
@onready var _last_label: Label = %LastLabel
@onready var _best_label: Label = %BestLabel
@onready var _dashboard: Dashboard = %Dashboard
@onready var _wrong_way: Control = %WrongWay
@onready var _standings: StandingsPanel = %Standings
@onready var _countdown: Label = %Countdown
@onready var _minimap: Minimap = %Minimap
@onready var _record_panel: RecordPanel = %RecordPanel
@onready var _pit_order: Label = %PitOrder
@onready var _yellow_flag: Control = %YellowFlag
@onready var _message: Label = %Message


func _ready() -> void:
	_wrong_way.hide()
	_message.hide()
	_countdown.hide()
	_yellow_flag.hide()
	(_pit_order.get_parent() as Control).hide()


## Choisit la voiture affichée. `paced` : celle dont les tours comptent.
func follow(tracker: LapTracker, paced: LapTracker) -> void:
	_tracker = tracker
	_paced = paced
	_dashboard.follow(tracker.car)
	tracker.lap_completed.connect(_on_lap_completed)
	tracker.finished.connect(_on_finished)


func show_map(track: Track, trackers: Array[LapTracker]) -> void:
	_minimap.setup(track, trackers, _tracker)


func set_standings(ranked: Array[LapTracker], mode: RaceMode) -> void:
	_position_label.text = "%d/%d" % [ranked.find(_tracker) + 1, ranked.size()]
	_standings.show_standings(ranked, _tracker, mode)
	_position_label.modulate = THREAT_COLOR if mode.is_player_threatened() else Color.WHITE


func show_record(record: LapRecording, delta: float) -> void:
	_record_panel.show_record(record, delta)


## Affiche un chiffre du décompte, ou le signal de départ à 0.
func show_countdown(seconds_left: int) -> void:
	_countdown.text = str(seconds_left) if seconds_left > 0 else "Partez !"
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


## Temps restant avant de repartir des stands, 0 = pas à l'arrêt.
func show_pit_time(time: float) -> void:
	_pit_time = time


## Pneus montés, et demande pour le prochain arrêt.
func show_pit_order(order: PitOrder) -> void:
	(_pit_order.get_parent() as Control).show()
	_pit_order.text = "Pneus : %s, usés à %d %%\nArrêt [%s] [%s] : %s" % [
		PitOrder.NAMES[_tracker.car.compound], roundi(_tracker.car.tire_wear() * 100.0),
		" ".join(Settings.key_names(&"next_tires")),
		" ".join(Settings.key_names(&"toggle_repair")), order.text()]


func show_yellow_flag(is_shown: bool) -> void:
	_yellow_flag.visible = is_shown


func _process(delta: float) -> void:
	if not _tracker:
		return
	_warn_about_tires()
	_update_times()
	# Clignotement lent, pour attirer l'œil.
	_wrong_way.visible = _tracker.is_wrong_way and Time.get_ticks_msec() % 800 < 550
	if _pit_time > 0.0:
		show_message("Stands : %.1f s" % _pit_time)
	_message_timer -= delta
	if _message_timer <= 0.0:
		_message.hide()
	_countdown_timer -= delta
	if _countdown_timer <= 0.0:
		_countdown.hide()


func _warn_about_tires() -> void:
	var is_worn: bool = _tracker.car.tire_wear() > WEAR_WARNING
	if is_worn and not _is_wear_announced and not _tracker.is_finished:
		show_message("Pneus usés\nArrêtez-vous aux stands")
	_is_wear_announced = is_worn


func _update_times() -> void:
	_lap_label.text = "%d/%d" % [maxi(_paced.current_lap, 1), _paced.lap_count]
	_total_label.text = TimeFormat.lap(_tracker.total_time)
	_current_label.text = TimeFormat.lap(_tracker.lap_time)
	_best_label.text = TimeFormat.lap(_tracker.best_lap)
	var lap_times: PackedFloat64Array = _tracker.lap_times
	_last_label.text = TimeFormat.lap(lap_times[-1] if not lap_times.is_empty() else INF)


func _on_lap_completed(lap: int, time: float, is_best: bool) -> void:
	var text: String = "Tour %d : %s" % [lap, TimeFormat.lap(time)]
	if is_best and lap > 1:
		text += "\nMeilleur tour"
	elif lap == _tracker.lap_count - 1:
		text += "\nDernier tour"
	show_message(text)


func _on_finished(total_time: float) -> void:
	show_message("Arrivée !\n%s" % TimeFormat.lap(total_time))
