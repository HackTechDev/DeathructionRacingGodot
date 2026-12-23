class_name ArenaMatch
extends Node3D
## Partie en arène : le joueur doit détruire toutes les voitures, qui le fuient.

enum Phase { COUNTDOWN, HUNTING, FINISHED }

const MENU_SCENE: String = "res://scenes/main_menu.tscn"
const RESULTS_DELAY: float = 2.5
## Dégâts d'une cible percutée par le joueur, et dans les autres cas.
const HIT_INTENSITY: float = 5.0
const TARGET_INTENSITY: float = 0.4
## Le joueur est renforcé : percuter est son métier.
const PLAYER_INTENSITY: float = 0.15
## Après un contact, les chocs suivants restent dus au joueur pendant ce temps (s).
const BLAME_DURATION: float = 1.0
const CONTACTS_REPORTED: int = 8

## Partie choisie dans le menu. Remplace `config` si elle existe.
static var next_config: RaceConfig

@export var config: RaceConfig
@export var arena_scene: PackedScene
@export var car_scene: PackedScene

var arena: Arena
var player_car: Car
var phase: Phase = Phase.COUNTDOWN
var elapsed: float = 0.0

var _cars: Array[Car] = []
var _targets: Array[Car] = []
var _blame_timers: Dictionary[Car, float] = {}
var _hits: Dictionary[Car, int] = {}
## Moment de la destruction de chaque cible, dans l'ordre.
var _wreck_times: Dictionary[Car, float] = {}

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
	player_car = _add_car(0, config.player_name, config.player_color, config.player_car)
	player_car.damage.intensity = PLAYER_INTENSITY
	player_car.damage.wrecked.connect(_on_player_wrecked)
	_take_control(player_car, _player)
	for i: int in config.opponents.size():
		_add_target(i + 1, config.opponents[i])
	_camera.follow(player_car)
	_debug_overlay.car = player_car
	_hud.setup(arena, player_car, _targets)
	_connect_signals()
	_countdown.start()


## S'exécute avant les voitures : leurs dégâts du tick utilisent la bonne intensité.
func _physics_process(delta: float) -> void:
	for car: Car in _cars:
		_skid_marks.track(car)
	for target: Car in _targets:
		_blame_timers[target] -= delta
		if player_car in target.get_colliding_bodies():
			_blame_timers[target] = BLAME_DURATION
		target.damage.intensity = \
				HIT_INTENSITY if _blame_timers[target] > 0.0 else TARGET_INTENSITY
	if phase == Phase.HUNTING:
		elapsed += delta
	_hud.show_progress(elapsed, _wreck_times.size(), _targets.size())


func _connect_signals() -> void:
	_countdown.ticked.connect(_hud.show_countdown)
	_countdown.finished.connect(_start)
	_pause_menu.restart_requested.connect(_restart)
	_pause_menu.menu_requested.connect(_open_menu)
	_pause_menu.quit_requested.connect(get_tree().quit)
	_results.restart_requested.connect(_restart)
	_results.menu_requested.connect(_open_menu)
	_results.quit_requested.connect(get_tree().quit)


func _start() -> void:
	phase = Phase.HUNTING
	_hud.show_countdown(0)
	for car: Car in _cars:
		car.is_held = false


func _add_target(slot: int, profile: AIProfile) -> void:
	var target: Car = _add_car(slot, profile.display_name, profile.color, profile.car)
	target.contact_monitor = true
	target.max_contacts_reported = CONTACTS_REPORTED
	_targets.append(target)
	_blame_timers[target] = 0.0
	_hits[target] = 0
	target.damage.damaged.connect(_on_target_damaged.bind(target))
	target.damage.wrecked.connect(_on_target_wrecked.bind(target))
	var evader: EvaderController = EvaderController.new()
	target.add_child(evader)
	evader.setup(player_car, _cars, arena, profile)
	_take_control(target, evader)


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


func _on_target_damaged(_amount: float, _direction: Vector3, target: Car) -> void:
	if _blame_timers[target] > 0.0 and not _wreck_times.has(target):
		_hits[target] += 1


func _on_target_wrecked(target: Car) -> void:
	if phase != Phase.HUNTING:
		return
	target.break_down()
	_wreck_times[target] = elapsed
	if _wreck_times.size() == _targets.size():
		_finish("Arène nettoyée !")
	else:
		_hud.show_message("%s détruit !" % target.driver_name)


func _on_player_wrecked() -> void:
	if phase == Phase.HUNTING:
		player_car.break_down()
		_finish("Voiture détruite !")


func _finish(title: String) -> void:
	phase = Phase.FINISHED
	_hud.show_message(title)
	_results.show_table(title, ["", "Cible", "Détruite à", "Chocs"], _result_rows())
	await get_tree().create_timer(RESULTS_DELAY, false).timeout
	_pause_menu.enabled = false
	_hud.hide()
	_results.open()


func _result_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for target: Car in _wreck_times:
		rows.append(PackedStringArray([str(rows.size() + 1), target.driver_name,
				TimeFormat.lap(_wreck_times[target]), str(_hits[target])]))
	for target: Car in _targets:
		if not _wreck_times.has(target):
			rows.append(PackedStringArray(
					["", target.driver_name, "intacte" if _hits[target] == 0 else "en fuite",
					str(_hits[target])]))
	return rows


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
