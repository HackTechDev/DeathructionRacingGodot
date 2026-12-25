class_name Hud
extends GameHud
## Affichage de course du joueur.

const MESSAGE_DURATION: float = 3.5
## Usure à partir de laquelle le joueur est prévenu.
const WEAR_WARNING: float = 0.7
const THREAT_COLOR: Color = Color(1.0, 0.35, 0.3)

var _tracker: LapTracker
## Voiture dont le tour est affiché.
var _paced: LapTracker
var _pit_time: float = 0.0
var _is_wear_announced: bool = false
var _is_relaxed: bool = false

@onready var _lap_label: Label = %LapLabel
@onready var _position_label: Label = %PositionLabel
@onready var _total_label: Label = %TotalLabel
@onready var _current_label: Label = %CurrentLabel
@onready var _last_label: Label = %LastLabel
@onready var _best_label: Label = %BestLabel
@onready var _dashboard: Dashboard = %Dashboard
@onready var _wrong_way: Control = %WrongWay
@onready var _standings: StandingsPanel = %Standings
@onready var _minimap: Minimap = %Minimap
@onready var _record_panel: RecordPanel = %RecordPanel
@onready var _pit_order: Label = %PitOrder
@onready var _yellow_flag: Control = %YellowFlag

## Heure affichée, vide pour une course.
var _clock: String = ""
## Missions d'une ville ouverte, ou null, et leur texte.
var _activities: CityActivities
var _objective: Label


func _init() -> void:
	_message_duration = MESSAGE_DURATION


func _ready() -> void:
	super()
	_wrong_way.hide()
	_yellow_flag.hide()
	(_pit_order.get_parent() as Control).hide()


## Ne garde que le plan et le tableau de bord : la vue est au paysage.
func relax() -> void:
	_is_relaxed = true
	for panel: String in ["Status", "Ranking", "Times", "RecordPanel"] as Array[String]:
		(get_node("Root/" + panel) as Control).hide()


## Monde ouvert : l'heure prend la place des tours et du classement.
func show_clock(time: String) -> void:
	(get_node("Root/Status") as Control).show()
	(get_node("Root/Status/Grid") as GridContainer).columns = 1
	for label: String in ["PositionTitle", "PositionLabel"] as Array[String]:
		(get_node("Root/Status/Grid/" + label) as Control).hide()
	(get_node("Root/Status/Grid/LapTitle") as Label).text = "Heure"
	_clock = time


## Mission, argent et police sous l'heure ; repères et trajet sur le plan.
func show_activities(activities: CityActivities) -> void:
	_activities = activities
	_minimap.show_activities(activities)
	_objective = Label.new()
	_objective.add_theme_font_size_override(&"font_size", 17)
	get_node(^"Root/Status/Grid").add_child(_objective)


## Choisit la voiture affichée. `paced` : celle dont les tours comptent.
func follow(tracker: LapTracker, paced: LapTracker) -> void:
	_tracker = tracker
	_paced = paced
	_dashboard.follow(tracker.car)
	tracker.lap_completed.connect(_on_lap_completed)
	tracker.finished.connect(_on_finished)


func show_map(track: Track, trackers: Array[LapTracker]) -> void:
	_minimap.setup(track, trackers, _tracker)


## Fait parler le copilote, qui lit la route pour le joueur.
func call_copilot(track: Track) -> void:
	(%Copilot as CopilotPanel).follow(_tracker, track.line)


func set_standings(ranked: Array[LapTracker], mode: RaceMode) -> void:
	_position_label.text = "%d/%d" % [ranked.find(_tracker) + 1, ranked.size()]
	_standings.show_standings(ranked, _tracker, mode)
	_position_label.modulate = THREAT_COLOR if mode.is_player_threatened() else Color.WHITE


func show_record(record: LapRecording, delta: float) -> void:
	if not _is_relaxed:
		_record_panel.show_record(record, delta)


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
	_update_timers(delta)


func _warn_about_tires() -> void:
	var is_worn: bool = _tracker.car.tire_wear() > WEAR_WARNING
	if is_worn and not _is_wear_announced and not _tracker.is_finished:
		show_message("Pneus usés\nArrêtez-vous aux stands")
	_is_wear_announced = is_worn


func _update_times() -> void:
	if _clock:
		_lap_label.text = _clock
		if _objective:
			_objective.text = _activities.status()
		return
	_lap_label.text = "%d/%d" % [maxi(_paced.current_lap, 1), _paced.lap_count]
	_total_label.text = TimeFormat.lap(_tracker.total_time)
	_current_label.text = TimeFormat.lap(_tracker.lap_time)
	_best_label.text = TimeFormat.lap(_tracker.best_lap)
	var lap_times: PackedFloat64Array = _tracker.lap_times
	_last_label.text = TimeFormat.lap(lap_times[-1] if not lap_times.is_empty() else INF)


func _on_lap_completed(lap: int, time: float, is_best: bool) -> void:
	if _is_relaxed:
		return
	var text: String = "Tour %d : %s" % [lap, TimeFormat.lap(time)]
	if is_best and lap > 1:
		text += "\nMeilleur tour"
	elif lap == _tracker.lap_count - 1:
		text += "\nDernier tour"
	show_message(text)


func _on_finished(total_time: float) -> void:
	if not _is_relaxed:
		show_message("Arrivée !\n%s" % TimeFormat.lap(total_time))
