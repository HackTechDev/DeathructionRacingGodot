class_name Race
extends Node3D
## Installe le circuit et les voitures, puis déroule la course du décompte à l'arrivée.

enum Phase { COUNTDOWN, RACING, FINISHED }

## Distance libre exigée autour d'une voiture replacée (m).
const RESPAWN_CLEARANCE: float = 7.0
## Temps laissé pour savourer l'arrivée avant les résultats (s).
const RESULTS_DELAY: float = 2.5
## Une voiture passée par-dessus un mur est replacée après ce temps (s).
const OUTSIDE_DELAY: float = 1.5
## Fantôme reçu d'un ami.
const RIVAL_COLOR: Color = Color(0.8, 0.4, 1.0)
const MENU_SCENE: String = "res://scenes/main_menu.tscn"

## Course choisie dans le menu. Remplace `config` si elle existe.
static var next_config: RaceConfig

@export var config: RaceConfig
@export var car_scene: PackedScene

var track: Track
var player_car: Car
var trackers: Array[LapTracker] = []
var phase: Phase = Phase.COUNTDOWN

var _mode: RaceMode
var _player_tracker: LapTracker
var _cars: Array[Car] = []
var _pit_crew: PitCrew
## Vide hors contre-la-montre.
var _medals: MedalTimes
## Vide si le mode de course s'en passe.
var _marshal: Marshal
var _recorder: ReplayRecorder
var _radio: Radio
var _is_round_closed: bool = false
## Vide si le temps ne change pas.
var _forecast: Forecast
## Vide si la piste est nettoyée.
var _traps: TrackTraps
var _outside_times: Dictionary[LapTracker, float] = {}
## Prend la voiture du joueur en main après l'arrivée.
var _autopilot: AIController

@onready var _player: PlayerController = $PlayerController
@onready var _camera: ChaseCamera = $ChaseCamera
@onready var _wreck_camera: WreckCamera = $WreckCamera
@onready var _hud: Hud = $Hud
@onready var _debug_overlay: DebugOverlay = $DebugOverlay
@onready var _skid_marks: SkidMarks = $SkidMarks
@onready var _ghost_run: GhostRun = $GhostRun
@onready var _countdown: Countdown = $Countdown
@onready var _results: ResultsScreen = $ResultsScreen
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _replay: ReplayPlayer = $Replay
@onready var _ambience: Ambience = $Ambience
@onready var _stats: StatsTracker = $StatsTracker


func _ready() -> void:
	Settings.prepare(get_tree())
	if next_config:
		config = next_config
	Remains.reset(config.has_lasting_debris)
	($Environment as Daylight).apply(config.sky)
	_mode = config.create_mode()
	track = config.create_track()
	add_child(track)
	Weather.install_on_track(track, config.sky)
	_pit_crew = PitCrew.new(track.pit_lane)
	if config.has_lasting_debris:
		_traps = TrackTraps.new(track)
	var opponents: Array[AIProfile] = _mode.line_up(config.opponents.duplicate())
	var car_count: int = opponents.size() + 1
	var player_slot: int = mini(_mode.player_slot(config.player_grid_slot), opponents.size())
	for slot: int in car_count:
		if slot == player_slot:
			_add_player(slot)
		else:
			_add_opponent(slot, opponents.pop_front())
	_mode.setup(trackers, _player_tracker, track)
	_install_weather()
	if _mode.has_marshal() and trackers.size() > 1:
		_marshal = Marshal.new(trackers, _player_tracker, track)
		_marshal.flag_changed.connect(_hud.show_yellow_flag)
		_marshal.penalized.connect(_on_penalized)
	_ghost_run.setup(_player_tracker, track, config.track_id())
	if _mode is TimeTrialMode:
		_install_medals()
	_camera.follow(player_car)
	_wreck_camera.follow(player_car)
	_recorder = ReplayRecorder.new(player_car)
	_recorder.watch_props(get_tree())
	for car: Car in _cars:
		_wreck_camera.watch(car)
		_recorder.watch(car)
		_ambience.watch(car)
		if car != player_car:
			_stats.watch(car)
	_open_radio()
	_debug_overlay.car = player_car
	_hud.follow(_player_tracker, _mode.paced_tracker())
	_hud.show_map(track, trackers)
	_connect_signals()
	_hud.show_gear_help(player_car)
	_show_opening_text()
	_countdown.start()


func _physics_process(delta: float) -> void:
	if phase != Phase.COUNTDOWN:
		_recorder.update()
		for tracker: LapTracker in trackers:
			tracker.update(delta)
		_catch_escapees(delta)
		_ghost_run.update()
		_mode.update(delta)
		if _marshal:
			_marshal.update(delta)
		_pit_crew.update(trackers, delta)
		if phase == Phase.RACING:
			_radio.update(delta)
		_hud.show_pit_time(_pit_crew.time_left(_player_tracker))
	if _has_pit_choice():
		_hud.show_pit_order(_pit_crew.order_of(_player_tracker))
	Slipstream.update(_cars)
	for car: Car in _cars:
		_skid_marks.track(car)
	var ranked: Array[LapTracker] = _mode.ranked()
	_hud.show_record(_ghost_run.record, _ghost_run.delta_to_record())
	_hud.set_standings(ranked, _mode)
	_ambience.follow_leader(ranked[0].car)
	if phase == Phase.FINISHED:
		_results.show_results(ranked, _player_tracker, _mode)


## Le joueur prépare son prochain arrêt aux stands.
func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.FINISHED or not _has_pit_choice():
		return
	var order: PitOrder = _pit_crew.order_of(_player_tracker)
	if event.is_action_pressed("next_tires"):
		order.next_compound()
	elif event.is_action_pressed("toggle_repair"):
		order.has_repair = not order.has_repair


func _has_pit_choice() -> bool:
	return track.pit_lane.is_open() and _mode.has_pit_stops() \
			and (config.tire_wear > 0.0 or _forecast != null)


## Sous la pluie, tout le monde part en pneus pluie, si les stands permettent d'en changer.
func _install_weather() -> void:
	var is_wet: bool = config.sky and config.sky.wetness > PitOrder.RAIN_WETNESS
	if is_wet and _mode.has_pit_stops():
		for tracker: LapTracker in trackers:
			tracker.car.renew_tires(PitOrder.Compound.RAIN)
			_pit_crew.order_of(tracker).compound = PitOrder.Compound.RAIN
	if not config.has_changing_weather or is_wet:
		return
	var laps: int = _mode.paced_tracker().lap_count
	_forecast = Forecast.new($Environment as Daylight, config.sky, Weather.rain_on_track(track),
			track.line.length * laps / RaceConfig.USUAL_SPEED)
	_forecast.announced.connect(_on_weather_news)
	add_child(_forecast)


func _on_weather_news(text: String) -> void:
	if phase == Phase.RACING:
		_hud.show_message(text + "\nPensez aux pneus" if _has_pit_choice() else text)


func _install_medals() -> void:
	_medals = MedalTimes.new(track.line, track.road_width * 0.5, player_car.specs)
	(_mode as TimeTrialMode).medals = _medals
	_show_next_medal()
	var rival: LapRecording = GhostFile.load_rival(
			config.track_id(), track.signature(), RecordBook.id_of(player_car.specs))
	if rival:
		_ghost_run.add_rival(rival, RIVAL_COLOR)
	_player_tracker.lap_completed.connect(_on_trial_lap)


## Le fantôme à battre est celui de la prochaine médaille.
func _show_next_medal() -> void:
	var best: float = _ghost_run.record.lap_time if _ghost_run.record else INF
	var next: int = _medals.next_medal(best)
	_ghost_run.show_medal(_medals.recording(next, track) if next >= 0 else null,
			MedalTimes.COLORS[maxi(next, 0)])


func _on_trial_lap(_lap: int, time: float, is_best: bool) -> void:
	var medal: int = _medals.medal_for(time)
	if medal < 0 or not is_best:
		return
	_stats.count_medal(medal)
	_hud.show_message("Médaille : %s !\n%s" % [MedalTimes.NAMES[medal], TimeFormat.lap(time)])
	if not _player_tracker.is_finished:
		_show_next_medal()


func _show_opening_text() -> void:
	var lines: PackedStringArray = []
	if config.title:
		lines.append(config.title)
	if _medals:
		lines.append(_medals.text())
	if not lines.is_empty():
		_hud.show_message("\n".join(lines), Hud.HELP_DURATION)


func _on_penalized(tracker: LapTracker, text: String) -> void:
	if tracker == _player_tracker:
		_hud.show_message(text)


func _connect_signals() -> void:
	_stats.unlocked.connect(_on_achievement)
	_stats.drifted.connect(_hud.show_message)
	_countdown.ticked.connect(_hud.show_countdown)
	_countdown.finished.connect(_start_race)
	_player_tracker.finished.connect(_on_player_finished)
	if config.daily_date:
		_player_tracker.lap_completed.connect(_on_daily_lap)
	_ghost_run.record_beaten.connect(_on_record_beaten)
	_pit_crew.service_finished.connect(_on_service_finished)
	_mode.announced.connect(_hud.show_message)
	_mode.eliminated.connect(_on_eliminated)
	_mode.ended.connect(_on_mode_ended)
	_mode.respawn_needed.connect(_put_back)
	_pause_menu.restart_requested.connect(_restart)
	_pause_menu.menu_requested.connect(_open_menu)
	_pause_menu.quit_requested.connect(get_tree().quit)
	_results.restart_requested.connect(_restart)
	_results.replay_requested.connect(_show_replay)
	_results.menu_requested.connect(_open_menu)
	_results.quit_requested.connect(get_tree().quit)


func _start_race() -> void:
	phase = Phase.RACING
	_ambience.start()
	_stats.start(player_car)
	_hud.show_countdown(0)
	for tracker: LapTracker in trackers:
		tracker.car.is_held = false
	_mode.start()
	if _forecast:
		_forecast.start()


func _on_daily_lap(_lap: int, time: float, _is_best: bool) -> void:
	DailyLog.record(config.daily_date, time, _medals.medal_for(time))


func _on_achievement(achievement: Achievement) -> void:
	_hud.show_message("Succès !\n%s\nÀ l'atelier : %s" % [
			achievement.title, achievement.reward.text()])


func _on_record_beaten(lap_time: float) -> void:
	_stats.count_record()
	_hud.show_message("Nouveau record !\n%s" % TimeFormat.lap(lap_time))
	_results.show_note("Nouveau record du tour : %s" % TimeFormat.lap(lap_time))


func _on_service_finished(tracker: LapTracker) -> void:
	if tracker == _player_tracker:
		_hud.show_message("Pneus %s !\nRepartez" % PitOrder.NAMES[player_car.compound].to_lower())


func _on_eliminated(tracker: LapTracker) -> void:
	if tracker == _player_tracker:
		_end_race()
	else:
		tracker.car.retire()
		_cars.erase(tracker.car)


## Les règles ont tranché : arrestation, convoi arrivé ou détruit.
func _on_mode_ended() -> void:
	if phase != Phase.RACING:
		return
	_recorder.mark_finish()
	_end_race()


func _on_player_finished(_total_time: float) -> void:
	_recorder.mark_finish()
	_ambience.celebrate(player_car)
	_end_race()


## La course du joueur est terminée ; les autres continuent derrière les résultats.
func _end_race() -> void:
	phase = Phase.FINISHED
	_radio.finish()
	_stats.stop()
	# Le pilote automatique peut encore abîmer la voiture.
	var health: float = player_car.damage.health()
	_take_control(_player_tracker, _autopilot)
	await _wait_for_place()
	_stats.finish(_mode.is_victory())
	# Avant le délai : recommencer depuis la pause n'efface plus le résultat.
	var career_note: String = _close_career_round(health) if config.is_career else ""
	await get_tree().create_timer(RESULTS_DELAY, false).timeout
	_pause_menu.enabled = false
	_results.add_note(_stats.drift_text())
	_results.add_note(career_note)
	if config.daily_date and is_finite(_player_tracker.best_lap):
		_results.add_note("Série du défi : %d" % DailyLog.streak(config.daily_date))
	_ambience.stop()
	_hud.hide()
	_recorder.stop()
	_results.open(not _recorder.highlights().is_empty())


## Attend que la place du joueur soit acquise : avec une pénalité, une voiture arrivée
## après lui peut encore passer devant. Sans pause, pour ne pas esquiver le résultat.
func _wait_for_place() -> void:
	if _is_place_settled():
		return
	_pause_menu.enabled = false
	if _player_tracker.penalty > 0.0:
		_hud.show_message("Pénalité : +%d s\nClassement en attente" % roundi(
				_player_tracker.penalty), _player_tracker.penalty)
	while not _is_place_settled():
		await get_tree().physics_frame
	_pause_menu.enabled = true


## Vrai si plus aucune voiture en course ne peut finir avec un meilleur temps que le joueur.
func _is_place_settled() -> bool:
	if not _player_tracker.is_finished:
		return true
	for tracker: LapTracker in trackers:
		if not tracker.is_finished and not tracker.is_out \
				and tracker.total_time + tracker.penalty < _player_tracker.total_time:
			return false
	return true


## Rejoue les meilleurs moments, puis revient aux résultats.
func _show_replay() -> void:
	_results.hide()
	_wreck_camera.stop()
	_skid_marks.hide()
	if _replay.play(_recorder):
		await _replay.finished
	_skid_marks.show()
	_camera.make_current()
	_results.open(true)


## Les pilotes que le joueur a malmenés lui en veulent encore.
func _open_radio() -> void:
	_radio = Radio.new(player_car)
	_radio.said.connect(_ambience.relay)
	for tracker: LapTracker in trackers:
		var pilot: AIController = tracker.car.controller as AIController
		if not pilot:
			continue
		_radio.watch(tracker.car)
		if _mode.has_grudges() and Rivalries.wants_revenge(tracker.car.driver_name):
			pilot.seek_revenge(_player_tracker)


## Enregistre la manche et renvoie son bilan.
func _close_career_round(health: float) -> String:
	var names: PackedStringArray = []
	for tracker: LapTracker in _mode.ranked():
		names.append(tracker.car.driver_name)
	_results.set_restart_text("Continuer")
	_is_round_closed = true
	return Career.finish_round(names, health)


func _restart() -> void:
	# Une manche terminée ne se rejoue pas.
	if _is_round_closed:
		_open_menu()
		return
	get_tree().paused = false
	get_tree().reload_current_scene()


func _add_player(slot: int) -> void:
	_player_tracker = _add_car(
			slot, config.player_name, config.livery_of_player(), config.player_car)
	player_car = _player_tracker.car
	player_car.gadget.install(config.player_gadget)
	if config.player_health < 1.0:
		player_car.damage.start_worn(config.player_health)
	_autopilot = _create_ai(_player_tracker, AIProfile.new())
	_take_control(_player_tracker, _player)


func _add_opponent(slot: int, profile: AIProfile) -> void:
	var tracker: LapTracker = _add_car(slot, profile.display_name, _mode.livery_for(profile), profile.car)
	tracker.car.gadget.install(config.opponent_gadget(slot))
	_take_control(tracker, _create_ai(tracker, profile))


func _open_menu() -> void:
	MainMenu.opens_career = config.is_career
	get_tree().paused = false
	get_tree().change_scene_to_file(config.return_scene if config.return_scene else MENU_SCENE)


func _create_ai(tracker: LapTracker, profile: AIProfile) -> AIController:
	var ai: AIController = AIController.new()
	tracker.car.add_child(ai)
	ai.setup(tracker, trackers, track, profile)
	if _mode.has_pit_stops():
		ai.allow_pit_stops(trackers.find(tracker), _pit_crew.order_of(tracker))
	if _mode.is_aggressive():
		ai.become_aggressive(trackers)
	return ai


func _add_car(slot: int, driver_name: String, livery: CarLivery, specs: CarSpecs) -> LapTracker:
	var car: Car = car_scene.instantiate()
	car.driver_name = driver_name
	car.livery = livery
	car.body_color = livery.color
	if specs:
		car.specs = specs
	add_child(car)
	_cars.append(car)
	car.damage.intensity = config.damage_intensity
	car.set_tire_wear_rate(config.tire_wear)
	car.place_at(track.grid_transform(slot))
	car.is_held = true
	var tracker: LapTracker = LapTracker.new(
			car, track, _mode.lap_count(config.lap_count, config.car_count()))
	trackers.append(tracker)
	if _traps:
		_traps.watch(tracker)
	return tracker


func _take_control(tracker: LapTracker, controller: CarController) -> void:
	tracker.car.controller = controller
	controller.respawn_requested.connect(_respawn.bind(tracker, controller))


func _respawn(tracker: LapTracker, requester: CarController) -> void:
	var car: Car = tracker.car
	if phase != Phase.COUNTDOWN and car.controller == requester and not car.is_held:
		_put_back(tracker)


## Replace une voiture à l'arrêt sur la piste, sans lui faire gagner de terrain.
## Recule tant que la place est occupée. Les roues perdues sont remontées.
func _put_back(tracker: LapTracker) -> void:
	tracker.car.wheel_loss.restore()
	var offset: float = tracker.respawn_offset()
	for attempt: int in trackers.size():
		if _is_free(track.ground_transform(offset).origin, tracker.car):
			break
		offset -= RESPAWN_CLEARANCE
	offset = track.clear_offset(offset)
	tracker.car.place_at(track.ground_transform(offset))


func _catch_escapees(delta: float) -> void:
	for tracker: LapTracker in trackers:
		var car: Car = tracker.car
		var is_outside: bool = not car.is_held and not car.is_retired \
				and not track.is_inside(car.global_position, tracker.offset)
		_outside_times[tracker] = _outside_times.get(tracker, 0.0) + delta if is_outside else 0.0
		if _outside_times[tracker] > OUTSIDE_DELAY:
			_outside_times[tracker] = 0.0
			_put_back(tracker)


func _is_free(place: Vector3, except: Car) -> bool:
	for tracker: LapTracker in trackers:
		if tracker.car != except and not tracker.car.is_retired \
				and tracker.car.global_position.distance_to(place) < RESPAWN_CLEARANCE:
			return false
	return true
