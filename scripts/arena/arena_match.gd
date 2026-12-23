class_name ArenaMatch
extends Node3D
## Partie en arène : installe les voitures, puis applique les règles du mode choisi.

enum Phase { COUNTDOWN, PLAYING, FINISHED }

const MENU_SCENE: String = "res://scenes/main_menu.tscn"
const RESULTS_DELAY: float = 2.5
## Distance libre exigée autour d'une voiture qui revient (m).
const RESPAWN_CLEARANCE: float = 8.0

## Partie choisie dans le menu. Remplace `config` si elle existe.
static var next_config: RaceConfig

@export var config: RaceConfig
@export var arena_scene: PackedScene
@export var car_scene: PackedScene

var arena: Arena
var player_car: Car
var phase: Phase = Phase.COUNTDOWN

var _rules: ArenaRules
var _cars: Array[Car] = []
var _opponents: Array[Car] = []
var _record: float = INF

@onready var _player: PlayerController = $PlayerController
@onready var _camera: ChaseCamera = $ChaseCamera
@onready var _hud: ArenaHud = $ArenaHud
@onready var _debug_overlay: DebugOverlay = $DebugOverlay
@onready var _skid_marks: SkidMarks = $SkidMarks
@onready var _countdown: Countdown = $Countdown
@onready var _results: ResultsScreen = $ResultsScreen
@onready var _pause_menu: PauseMenu = $PauseMenu


func _ready() -> void:
	if next_config:
		config = next_config
	arena = arena_scene.instantiate()
	add_child(arena)
	_rules = config.create_arena_rules()
	player_car = _add_car(0, config.player_name, config.player_color, config.player_car)
	_take_control(player_car, _player)
	for i: int in config.opponents.size():
		_add_opponent(i + 1, config.opponents[i])
	_rules.setup(player_car, _opponents)
	_camera.follow(player_car)
	_debug_overlay.car = player_car
	_hud.setup(arena, player_car, _opponents)
	_record = ArenaRecords.load_time(_record_section(), _record_key())
	_hud.show_record(_record)
	_connect_signals()
	_countdown.start()


## S'exécute avant les voitures, comme l'exigent les règles.
func _physics_process(delta: float) -> void:
	for car: Car in _cars:
		_skid_marks.track(car)
	if phase == Phase.PLAYING:
		_rules.update(delta)
	_hud.show_progress(_rules.elapsed, _rules.wrecks_text())


func _connect_signals() -> void:
	_countdown.ticked.connect(_hud.show_countdown)
	_countdown.finished.connect(_start)
	_rules.announced.connect(_hud.show_message)
	_rules.finished.connect(_finish)
	_rules.respawn_needed.connect(_bring_back)
	_pause_menu.restart_requested.connect(_restart)
	_pause_menu.menu_requested.connect(_open_menu)
	_pause_menu.quit_requested.connect(get_tree().quit)
	_results.restart_requested.connect(_restart)
	_results.menu_requested.connect(_open_menu)
	_results.quit_requested.connect(get_tree().quit)


func _start() -> void:
	phase = Phase.PLAYING
	_hud.show_countdown(0, _rules.start_text())
	for car: Car in _cars:
		car.is_held = false


func _add_opponent(slot: int, profile: AIProfile) -> void:
	var car: Car = _add_car(slot, profile.display_name, profile.color, profile.car)
	_opponents.append(car)
	var pilot: ArenaPilot = _rules.create_pilot()
	car.add_child(pilot)
	pilot.setup(player_car, _cars, arena, profile)
	_take_control(car, pilot)


func _add_car(slot: int, driver_name: String, color: Color, specs: CarSpecs) -> Car:
	var car: Car = car_scene.instantiate()
	car.driver_name = driver_name
	car.body_color = color
	if specs:
		car.specs = specs
	add_child(car)
	_cars.append(car)
	car.place_at(arena.spawn_transform(slot, config.car_count()))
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
	_results.show_note("Temps : %s" % TimeFormat.lap(_rules.elapsed))
	if counts and _rules.is_better(_rules.elapsed, _record):
		ArenaRecords.save_time(_record_section(), _record_key(), _rules.elapsed)
		_results.show_note("Nouveau record : %s" % TimeFormat.lap(_rules.elapsed))
	elif is_finite(_record):
		_results.show_note("Temps : %s   (record : %s)" % [
			TimeFormat.lap(_rules.elapsed), TimeFormat.lap(_record)])
	await get_tree().create_timer(RESULTS_DELAY, false).timeout
	_pause_menu.enabled = false
	_hud.hide()
	_results.open()


func _record_section() -> String:
	return ArenaRecords.section_of(_rules, arena)


func _record_key() -> String:
	return ArenaRecords.key_of(config, player_car.specs)


## Remet une voiture en jeu au départ libre le plus éloigné du joueur.
func _bring_back(car: Car) -> void:
	var best: Transform3D = arena.spawn_transform(0, _cars.size())
	var best_distance: float = -1.0
	for i: int in _cars.size():
		var place: Transform3D = arena.spawn_transform(i, _cars.size())
		var distance: float = place.origin.distance_to(player_car.global_position)
		if distance > best_distance and _is_free(place.origin, car):
			best = place
			best_distance = distance
	car.place_at(best)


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


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _open_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)
