class_name ArenaMatch
extends Node3D
## Partie en arène : installe les voitures, puis applique les règles du mode choisi.

enum Phase { COUNTDOWN, PLAYING, FINISHED }

const MENU_SCENE: String = "res://scenes/main_menu.tscn"
const RESULTS_DELAY: float = 2.5
## Distance libre exigée autour d'une voiture qui revient (m).
const RESPAWN_CLEARANCE: float = 8.0
## Emplacements comparés pour ce retour.
const RESPAWN_CHOICES: int = 12
## Une voiture passée par-dessus l'enceinte revient après ce temps (s).
const OUTSIDE_DELAY: float = 1.5

## Partie choisie dans le menu. Remplace `config` si elle existe.
static var next_config: RaceConfig

@export var config: RaceConfig
## Arène jouée si `config` n'en précise pas.
@export var arena_scene: PackedScene
@export var car_scene: PackedScene

var arena: Arena
var player_car: Car
var phase: Phase = Phase.COUNTDOWN

var _rules: ArenaRules
var _profiles: Array[AIProfile] = []
var _cars: Array[Car] = []
var _opponents: Array[Car] = []
var _record: float = INF
## Vide sans bonus.
var _pickups: PickupField
var _outside_times: Dictionary[Car, float] = {}
var _recorder: ReplayRecorder
## Vide si le temps ne change pas.
var _forecast: Forecast

@onready var _player: PlayerController = $PlayerController
@onready var _camera: ChaseCamera = $ChaseCamera
@onready var _wreck_camera: WreckCamera = $WreckCamera
@onready var _hud: ArenaHud = $ArenaHud
@onready var _debug_overlay: DebugOverlay = $DebugOverlay
@onready var _skid_marks: SkidMarks = $SkidMarks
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
	Remains.reset(false)
	($Environment as Daylight).apply(config.sky)
	if config.arena_design:
		arena = config.arena_design.build()
	else:
		arena = (config.arena_scene if config.arena_scene else arena_scene).instantiate()
	add_child(arena)
	Weather.install_in_arena(arena, config.sky)
	if config.has_changing_weather and config.sky and config.sky.wetness == 0.0:
		_forecast = Forecast.new($Environment as Daylight, config.sky,
				Weather.rain_in_arena(arena), Forecast.ARENA_DURATION)
		add_child(_forecast)
	_rules = config.create_arena_rules()
	_rules.prepare(arena)
	_profiles = _rules.line_up(config.opponents)
	if config.has_pickups:
		_add_pickups()
	player_car = _add_car(0, config.player_name, config.livery_of_player(), config.player_car)
	player_car.gadget.install(config.player_gadget)
	_take_control(player_car, _player)
	for i: int in _rules.starting_opponents(_profiles.size()):
		_add_opponent()
	_rules.setup(player_car, _opponents)
	_camera.follow(player_car)
	_wreck_camera.follow(player_car)
	_debug_overlay.car = player_car
	_hud.setup(arena, player_car, _opponents)
	_hud.show_ball(_rules.ball())
	if _pickups:
		_hud.show_pickups(_pickups.pickups)
	_record = ArenaRecords.load_score(_record_section(), _record_key())
	_hud.show_record(_rules.format_score(_record))
	_connect_signals()
	_hud.show_gear_help(player_car)
	_countdown.start()


## S'exécute avant les voitures, comme l'exigent les règles.
func _physics_process(delta: float) -> void:
	for car: Car in _cars:
		_skid_marks.track(car)
	if phase != Phase.COUNTDOWN:
		_recorder.update()
	if phase == Phase.PLAYING:
		_rules.update(delta)
		_catch_escapees(delta)
	_hud.show_progress(_rules.clock(), _rules.wrecks_title(), _rules.wrecks_text())
	_hud.show_hint(_rules.hint())


func _connect_signals() -> void:
	_stats.unlocked.connect(_on_achievement)
	_stats.drifted.connect(_hud.show_message)
	_countdown.ticked.connect(_hud.show_countdown)
	_countdown.finished.connect(_start)
	_rules.announced.connect(_hud.show_message)
	_rules.finished.connect(_finish)
	_rules.respawn_needed.connect(_bring_back)
	_rules.opponent_needed.connect(_on_opponent_needed)
	_pause_menu.restart_requested.connect(_restart)
	_pause_menu.menu_requested.connect(_open_menu)
	_pause_menu.quit_requested.connect(get_tree().quit)
	_results.restart_requested.connect(_restart)
	_results.replay_requested.connect(_show_replay)
	_results.menu_requested.connect(_open_menu)
	_results.quit_requested.connect(get_tree().quit)


func _start() -> void:
	phase = Phase.PLAYING
	if _forecast:
		_forecast.announced.connect(_hud.show_message)
		_forecast.start()
	_ambience.start()
	_stats.start(player_car)
	_hud.show_countdown(0, _rules.start_text())
	for car: Car in _cars:
		car.is_held = false


## Fait entrer l'adversaire suivant de la liste.
func _add_opponent() -> Car:
	var profile: AIProfile = _profiles[_opponents.size()]
	var car: Car = _add_car(_cars.size(), profile.display_name,
			_rules.livery_for(profile, _opponents.size()), profile.car)
	car.gadget.install(config.opponent_gadget(_opponents.size()))
	_opponents.append(car)
	_stats.watch(car)
	var pilot: ArenaPilot = _rules.create_pilot()
	car.add_child(pilot)
	pilot.setup(player_car, _cars, arena, profile)
	if _pickups:
		pilot.lures = _pickups.pickups
	_rules.brief(pilot, car)
	_take_control(car, pilot)
	return car


func _add_pickups() -> void:
	_pickups = PickupField.new()
	arena.add_child(_pickups)
	_pickups.fill(arena)
	_pickups.taken.connect(func(car: Car, text: String) -> void:
		if car == player_car:
			_hud.show_message(text))


func _on_achievement(achievement: Achievement) -> void:
	_hud.show_message("Succès !\n%s\nÀ l'atelier : %s" % [
			achievement.title, achievement.reward.text()])


func _on_opponent_needed() -> void:
	if _opponents.size() == _profiles.size():
		return
	var car: Car = _add_opponent()
	_rules.watch(car)
	_bring_back(car)
	car.is_held = false


func _add_car(slot: int, driver_name: String, livery: CarLivery, specs: CarSpecs) -> Car:
	var car: Car = car_scene.instantiate()
	car.driver_name = driver_name
	car.livery = livery
	car.body_color = livery.color
	if specs:
		car.specs = specs
	add_child(car)
	_cars.append(car)
	if not _recorder:
		_recorder = ReplayRecorder.new(car)
		_recorder.watch_props(get_tree())
	_recorder.watch(car)
	_ambience.watch(car)
	_wreck_camera.watch(car)
	car.place_at(arena.spawn_transform(slot, _profiles.size() + 1))
	car.is_held = true
	return car


func _take_control(car: Car, controller: CarController) -> void:
	car.controller = controller
	controller.respawn_requested.connect(_set_upright.bind(car))


func _finish(title: String, counts: bool) -> void:
	# Le joueur et sa dernière cible peuvent se détruire dans le même choc.
	if phase == Phase.FINISHED:
		return
	phase = Phase.FINISHED
	_hud.show_message(title)
	_results.show_table(title, _rules.result_headers(), _rules.result_rows())
	var score: float = _rules.score()
	var note: String = "%s : %s" % [_rules.score_name(), _rules.format_score(score)]
	if counts and _rules.is_better(score, _record):
		ArenaRecords.save_score(_record_section(), _record_key(), score)
		_stats.count_record()
		note = "Nouveau record : %s" % _rules.format_score(score)
	elif is_finite(_record):
		note += "   (record : %s)" % _rules.format_score(_record)
	_results.show_note(note)
	_results.add_note(_stats.drift_text())
	_stats.finish(_rules.is_victory())
	await get_tree().create_timer(RESULTS_DELAY, false).timeout
	_pause_menu.enabled = false
	_ambience.stop()
	_hud.hide()
	_recorder.stop()
	_results.open(not _recorder.highlights().is_empty())


func _record_section() -> String:
	return ArenaRecords.section_of(_rules, arena.signature())


func _record_key() -> String:
	return ArenaRecords.key_of(config, player_car.specs)


## Remet une voiture en jeu au départ libre le plus éloigné du joueur.
func _bring_back(car: Car) -> void:
	var best: Transform3D = arena.spawn_transform(0, RESPAWN_CHOICES)
	var best_distance: float = -1.0
	for i: int in RESPAWN_CHOICES:
		var place: Transform3D = arena.spawn_transform(i, RESPAWN_CHOICES)
		var distance: float = place.origin.distance_to(player_car.global_position)
		if distance > best_distance and _is_free(place.origin, car):
			best = place
			best_distance = distance
	car.place_at(best)


func _catch_escapees(delta: float) -> void:
	for car: Car in _cars:
		var is_outside: bool = not car.is_held \
				and arena.wall_margin(arena.to_local(car.global_position)) < 0.0
		_outside_times[car] = _outside_times.get(car, 0.0) + delta if is_outside else 0.0
		if _outside_times[car] > OUTSIDE_DELAY:
			_outside_times[car] = 0.0
			_bring_back(car)


func _is_free(place: Vector3, except: Car) -> bool:
	for car: Car in _cars:
		if car != except and car.global_position.distance_to(place) < RESPAWN_CLEARANCE:
			return false
	return true


## Redresse la voiture sur place, en gardant son cap.
func _set_upright(car: Car) -> void:
	if phase == Phase.COUNTDOWN or car.is_held:
		return
	var forward: Vector3 = car.global_basis.z
	var ground: Vector3 = car.global_position
	ground.y = arena.global_position.y
	car.place_at(Transform3D(Basis(Vector3.UP, atan2(forward.x, forward.z)), ground))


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


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _open_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(config.return_scene if config.return_scene else MENU_SCENE)
