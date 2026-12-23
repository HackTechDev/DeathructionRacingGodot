class_name Hud
extends CanvasLayer
## Affichage de course du joueur.

const MESSAGE_DURATION: float = 3.5
const COUNTDOWN_DURATION: float = 1.0
const MPS_TO_KMH: float = 3.6
const THREAT_COLOR: Color = Color(1.0, 0.35, 0.3)

var _car: Car
var _tracker: LapTracker
var _message_timer: float = 0.0
var _countdown_timer: float = 0.0

@onready var _lap_label: Label = %LapLabel
@onready var _position_label: Label = %PositionLabel
@onready var _total_label: Label = %TotalLabel
@onready var _current_label: Label = %CurrentLabel
@onready var _last_label: Label = %LastLabel
@onready var _best_label: Label = %BestLabel
@onready var _tachometer: Tachometer = %Tachometer
@onready var _speed_label: Label = %SpeedLabel
@onready var _gear_label: Label = %GearLabel
@onready var _wrong_way: Control = %WrongWay
@onready var _standings: StandingsPanel = %Standings
@onready var _countdown: Label = %Countdown
@onready var _minimap: Minimap = %Minimap
@onready var _damage_indicator: DamageIndicator = %DamageIndicator
@onready var _record_panel: RecordPanel = %RecordPanel
@onready var _slipstream: Label = %Slipstream
@onready var _message: Label = %Message


func _ready() -> void:
	_wrong_way.hide()
	_message.hide()
	_countdown.hide()


## Choisit la voiture affichée.
func follow(tracker: LapTracker) -> void:
	_tracker = tracker
	_car = tracker.car
	_tachometer.max_rpm = _car.specs.max_rpm
	_tachometer.red_rpm = _car.specs.upshift_rpm.y
	_damage_indicator.follow(_car.damage)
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


func show_message(text: String) -> void:
	_message.text = text
	_message.show()
	_message_timer = MESSAGE_DURATION


func _process(delta: float) -> void:
	if not _tracker:
		return
	_update_dashboard()
	_update_times()
	# Clignotement lent, pour attirer l'œil.
	_wrong_way.visible = _tracker.is_wrong_way and Time.get_ticks_msec() % 800 < 550
	_message_timer -= delta
	if _message_timer <= 0.0:
		_message.hide()
	_countdown_timer -= delta
	if _countdown_timer <= 0.0:
		_countdown.hide()


func _update_dashboard() -> void:
	var drivetrain: Drivetrain = _car.drivetrain
	_speed_label.text = str(roundi(absf(_car.forward_speed) * MPS_TO_KMH))
	_gear_label.text = "R" if drivetrain.gear == Drivetrain.REVERSE else str(drivetrain.gear)
	_tachometer.rpm = drivetrain.rpm
	_slipstream.modulate.a = smoothstep(0.1, 0.5, _car.slipstream)


func _update_times() -> void:
	_lap_label.text = "%d/%d" % [maxi(_tracker.current_lap, 1), _tracker.lap_count]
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
