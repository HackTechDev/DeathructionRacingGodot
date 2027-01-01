class_name Race
extends GameSession
## Installe le circuit et les voitures, puis déroule la course du décompte à l'arrivée.

## Distance libre exigée autour d'une voiture replacée (m).
## Attente avant de parler des affiches, puis durée du message (s).
const POSTER_MESSAGE_TIMES: Vector2 = Vector2(11.0, 6.0)
const RESPAWN_CLEARANCE: float = 7.0
## Fantôme reçu d'un ami.
const RIVAL_COLOR: Color = Color(0.8, 0.4, 1.0)

var track: Track
var trackers: Array[LapTracker] = []

var _mode: RaceMode
var _player_tracker: LapTracker
var _pit_crew: PitCrew
## Vide hors contre-la-montre.
var _medals: MedalTimes
## Vide si le mode de course s'en passe.
var _marshal: Marshal
var _radio: Radio
## Vide si le moment de la journée ne change pas.
var _dusk: Dusk
## Vide si la piste est nettoyée.
var _traps: TrackTraps
var _trackers_by_car: Dictionary[Car, LapTracker] = {}
## Prend la voiture du joueur en main après l'arrivée.
var _autopilot: AIController

@onready var _hud: Hud = $Hud
@onready var _ghost_run: GhostRun = $GhostRun


func _ready() -> void:
	_prepare()
	Remains.reset(config.has_lasting_debris)
	_mode = config.create_mode()
	track = config.create_track()
	if _mode.is_leisurely():
		_mode = track.open_for_ride()
	add_child(track)
	($Environment as Daylight).follow_track(track)
	if _mode.is_leisurely():
		_install_dusk()
	else:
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
	if _dusk:
		_mode.use_dusk(_dusk)
	_install_weather()
	if _mode.has_marshal() and trackers.size() > 1:
		_marshal = Marshal.new(trackers, _player_tracker, track)
		_marshal.flag_changed.connect(_hud.show_yellow_flag)
		_marshal.penalized.connect(_on_penalized)
	if not _mode.is_leisurely():
		_ghost_run.setup(_player_tracker, track, config.track_id())
	if _mode is TimeTrialMode:
		_install_medals()
	_follow_player()
	_start_recorder(player_car)
	for car: Car in _cars:
		_observe(car)
		if car != player_car:
			_stats.watch(car)
	_open_radio()
	_report_posters()
	_hud.follow(_player_tracker, _mode.paced_tracker())
	_hud.show_map(track, trackers)
	_mode.use_hud(_hud)
	var is_rally: bool = track.road_surface != null or _mode is SpecialMode or track.is_climb()
	if not track.is_open_world and (Settings.copilot == Settings.CopilotUse.ALWAYS \
			or (Settings.copilot == Settings.CopilotUse.RALLY and is_rally)):
		_hud.call_copilot(track)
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
		if not _mode.is_leisurely():
			_ghost_run.update()
		_mode.update(delta)
		if _report and phase == Phase.PLAYING:
			_report.update(delta)
		if _marshal:
			_marshal.update(delta)
		if _mode.has_open_pits():
			_pit_crew.update(trackers, delta)
		if phase == Phase.PLAYING:
			_radio.update(delta)
		_hud.show_pit_time(_pit_crew.time_left(_player_tracker))
	if _dusk and track.is_open_world:
		_hud.show_clock(_dusk.clock_text())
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


## Balade : le jour baisse, et l'écran comme l'ambiance se font discrets.
func _install_dusk() -> void:
	_dusk = Dusk.new($Environment as Daylight, track.evening)
	add_child(_dusk)
	Weather.light_track(track)
	_hud.relax()
	_ambience.relax(track.ride_tune())
	_countdown.seconds = 0
	_ambience.open_radio().tuned.connect(_hud.show_message)


## Sous la pluie ou sur la terre, tout le monde part avec les pneus qu'il faut.
func _install_weather() -> void:
	var is_wet: bool = config.sky and config.sky.wetness > PitOrder.RAIN_WETNESS
	if _mode.has_fitted_tires() and (is_wet or track.is_loose()):
		var compound: PitOrder.Compound = PitOrder.Compound.DIRT if track.is_loose() \
				else PitOrder.Compound.RAIN
		for tracker: LapTracker in trackers:
			tracker.car.renew_tires(compound)
			_pit_crew.order_of(tracker).compound = compound
	if not config.has_changing_weather or is_wet or _dusk:
		return
	var laps: int = _mode.paced_tracker().lap_count
	_forecast = Forecast.new($Environment as Daylight, config.sky, Weather.rain_on_track(track),
			track.line.finish() * laps / RaceConfig.USUAL_SPEED)
	_forecast.announced.connect(_on_weather_news)
	add_child(_forecast)


func _on_weather_news(text: String) -> void:
	if phase == Phase.PLAYING:
		_hud.show_message(text + "\nPensez aux pneus"
				if _has_pit_choice() and not track.is_loose() else text)


func _install_medals() -> void:
	_medals = MedalTimes.new(
			track.line, track.road_width * 0.5, player_car.specs, track.road_grip())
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
	super()
	_player_tracker.finished.connect(_on_player_finished)
	if config.daily_date:
		_player_tracker.lap_completed.connect(_on_daily_lap)
	_ghost_run.record_beaten.connect(_on_record_beaten)
	_pit_crew.service_finished.connect(_on_service_finished)
	_mode.announced.connect(_hud.show_message)
	_mode.eliminated.connect(_on_eliminated)
	_mode.ended.connect(_on_mode_ended)
	_mode.respawn_needed.connect(_put_back)


func _start() -> void:
	super()
	_hud.show_countdown(0, _mode.start_text())
	if _dusk:
		_dusk.start()
	_mode.start()


func _on_daily_lap(_lap: int, time: float, _is_best: bool) -> void:
	DailyLog.record(config.daily_date, time, _medals.medal_for(time))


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
	if phase != Phase.PLAYING:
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
	if _report:
		_report.penalty = _player_tracker.penalty
		_report.is_arrived = _player_tracker.is_finished
	var ranked: Array[Car] = []
	for tracker: LapTracker in _mode.ranked():
		ranked.append(tracker.car)
	var career_note: String = _close_career_round(ranked, health) if config.is_career else ""
	await get_tree().create_timer(RESULTS_DELAY, false).timeout
	_results.add_note(_stats.drift_text())
	_results.add_note(career_note)
	if _mode.restart_text():
		_results.set_restart_text(_mode.restart_text())
	if config.daily_date and is_finite(_player_tracker.best_lap):
		_results.add_note("Série du défi : %d" % DailyLog.streak(config.daily_date))
	_open_results()


## Attend que la place du joueur soit acquise : avec une pénalité, une voiture arrivée
## après lui peut encore passer devant. Sans pause, pour ne pas esquiver le résultat.
func _wait_for_place() -> void:
	if _is_place_settled():
		return
	_pause_menu.enabled = false
	if _player_tracker.penalty > 0.0:
		_hud.show_message("Pénalité : +%d s\nClassement en attente" % roundi(
				_player_tracker.penalty), _player_tracker.penalty)
	elif _mode is SpecialMode:
		_hud.show_message("Arrivée !\n%s\nLes derniers partis roulent encore" % TimeFormat.lap(
				_player_tracker.total_time), SpecialMode.START_INTERVAL * trackers.size())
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


## Une faute dans le fichier d'affiches du joueur doit se voir, une fois passés les messages du départ.
func _report_posters() -> void:
	var city: CityTrack = track as CityTrack
	var problems: PackedStringArray = city.get_scenery().poster_problems() if city else PackedStringArray()
	if problems.is_empty():
		return
	var more: String = "\n(et %d autres soucis)" % (problems.size() - 1) if problems.size() > 1 else ""
	var timer: Timer = Timer.new()
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(_hud.show_message.bind("Vos affiches\n%s%s" % [problems[0], more], POSTER_MESSAGE_TIMES.y))
	timer.start(POSTER_MESSAGE_TIMES.x)


## Les pilotes que le joueur a malmenés lui en veulent encore.
func _open_radio() -> void:
	_radio = Radio.new(player_car)
	_radio.said.connect(_ambience.relay)
	for tracker: LapTracker in trackers:
		var pilot: AIController = tracker.car.controller as AIController
		if not pilot:
			continue
		_radio.watch(tracker.car)
		var name_of_pilot: String = tracker.car.driver_name
		if name_of_pilot == config.ally:
			pilot.spare(_player_tracker)
			tracker.car.gadget.allies.append(player_car)
		elif name_of_pilot == config.nemesis \
				or (_mode.has_grudges() and Rivalries.wants_revenge(name_of_pilot)):
			pilot.seek_revenge(_player_tracker)


func _restart() -> void:
	if not _is_round_closed and phase == Phase.FINISHED:
		_mode.advance(config)
	super()


func _add_player(slot: int) -> void:
	_player_tracker = _add_car(
			slot, config.player_name, config.livery_of_player(), config.player_car)
	player_car = _player_tracker.car
	player_car.gadget.install(config.player_gadget)
	if config.player_health < 1.0:
		player_car.damage.start_worn(config.player_health)
	_autopilot = _create_ai(_player_tracker, _mode.autopilot())
	_take_control(_player_tracker, _player)


func _add_opponent(slot: int, profile: AIProfile) -> void:
	var tracker: LapTracker = _add_car(slot, profile.display_name, _mode.livery_for(profile),
			config.opponent_car(profile))
	tracker.car.gadget.install(config.opponent_gadget(slot))
	var driver: CarController = _mode.create_driver(profile)
	if driver:
		tracker.car.add_child(driver)
	_take_control(tracker, driver if driver else _create_ai(tracker, profile))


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
	var car: Car = _create_car(driver_name, livery, specs)
	car.damage.intensity = config.damage_intensity
	car.set_tire_wear_rate(config.tire_wear)
	car.place_at(track.grid_transform(slot))
	car.is_held = true
	var tracker: LapTracker = LapTracker.new(
			car, track, _mode.lap_count(config.lap_count, config.car_count()))
	trackers.append(tracker)
	_trackers_by_car[car] = tracker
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
	if tracker.is_free:
		_put_on_nearest_road(tracker.car)
		return
	var offset: float = tracker.respawn_offset()
	for attempt: int in trackers.size():
		if _is_free(track.ground_transform(offset).origin, tracker.car, RESPAWN_CLEARANCE):
			break
		offset -= RESPAWN_CLEARANCE
	offset = track.clear_offset(offset)
	tracker.car.place_at(track.ground_transform(offset))


## Monde ouvert : la rue la plus proche, un peu plus loin si la place est prise.
func _put_on_nearest_road(car: Car) -> void:
	var place: Transform3D = track.road_near(car.global_transform)
	for attempt: int in trackers.size():
		if _is_free(place.origin, car, RESPAWN_CLEARANCE):
			break
		place = track.road_near(place.translated_local(Vector3.BACK * RESPAWN_CLEARANCE))
	car.place_at(place)


func _reward_slam(attacker: Car, victim: Car) -> int:
	return _mode.reward_slam(attacker, victim)


func _is_outside(car: Car) -> bool:
	if track.is_open_world:
		return track.is_lost(car.global_position)
	return not track.is_inside(car.global_position, _trackers_by_car[car].offset)


func _return_to_play(car: Car) -> void:
	_put_back(_trackers_by_car[car])


func _game_hud() -> GameHud:
	return _hud
