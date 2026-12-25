@abstract
class_name GameSession
extends Node3D
## Ce que partagent une course et une partie en arène : écrans, ralenti, sorties de piste.

enum Phase { COUNTDOWN, PLAYING, FINISHED }

const MENU_SCENE: String = "res://scenes/main_menu.tscn"
## Temps laissé pour savourer la fin avant les résultats (s).
const RESULTS_DELAY: float = 2.5
## Une voiture passée par-dessus un mur est replacée après ce temps (s).
const OUTSIDE_DELAY: float = 1.5

## Partie choisie dans le menu. Remplace `config` si elle existe.
static var next_config: RaceConfig

@export var config: RaceConfig
@export var car_scene: PackedScene

var player_car: Car
var phase: Phase = Phase.COUNTDOWN

## Voitures encore en jeu.
var _cars: Array[Car] = []
var _recorder: ReplayRecorder
var _wall_slam: WallSlam = WallSlam.new()
## Vide si le temps ne change pas.
var _forecast: Forecast
## Vrai une fois la manche du championnat enregistrée.
var _is_round_closed: bool = false
## Relevé de la manche du championnat, ou null.
var _report: RoundReport
var _outside_times: Dictionary[Car, float] = {}

@onready var _player: PlayerController = $PlayerController
@onready var _camera: ChaseCamera = $ChaseCamera
@onready var _wreck_camera: WreckCamera = $WreckCamera
@onready var _debug_overlay: DebugOverlay = $DebugOverlay
@onready var _skid_marks: SkidMarks = $SkidMarks
@onready var _countdown: Countdown = $Countdown
@onready var _results: ResultsScreen = $ResultsScreen
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _replay: ReplayPlayer = $Replay
@onready var _ambience: Ambience = $Ambience
@onready var _stats: StatsTracker = $StatsTracker


@abstract func _game_hud() -> GameHud


## Points d'un écrasement contre un mur, selon les règles du mode.
@abstract func _reward_slam(attacker: Car, victim: Car) -> int


## Vrai si la voiture est passée de l'autre côté des murs.
@abstract func _is_outside(car: Car) -> bool


## Remet en jeu une voiture sortie.
@abstract func _return_to_play(car: Car) -> void


func _prepare() -> void:
	Settings.prepare(get_tree())
	QuitDialog.install(get_tree())
	if next_config:
		config = next_config
	($Environment as Daylight).apply(config.sky)
	if config.is_career:
		_report = RoundReport.new()
	add_child(_wall_slam)
	add_child(ClipRecorder.new())
	_wall_slam.slammed.connect(_on_slammed)


## Vrai quand les résultats sont affichés : quitter ne fait plus rien perdre.
func is_over() -> bool:
	return _results.visible


func _create_car(driver_name: String, livery: CarLivery, specs: CarSpecs) -> Car:
	var car: Car = car_scene.instantiate()
	car.driver_name = driver_name
	car.livery = livery
	car.body_color = livery.color
	if specs:
		car.specs = specs
	add_child(car)
	_cars.append(car)
	return car


func _start_recorder(player: Car) -> void:
	_recorder = ReplayRecorder.new(player)
	_recorder.watch_props(get_tree())


## Branche une voiture sur les caméras, le ralenti et l'ambiance.
func _observe(car: Car) -> void:
	_wreck_camera.watch(car)
	_recorder.watch(car)
	_ambience.watch(car)
	_wall_slam.watch(car)
	if _report and car.driver_name != Career.PLAYER:
		_report.watch(car)


func _follow_player() -> void:
	_camera.follow(player_car)
	_wreck_camera.follow(player_car)
	_debug_overlay.car = player_car
	if _report:
		_report.follow(player_car)


func _connect_signals() -> void:
	_stats.unlocked.connect(_on_achievement)
	_stats.drifted.connect(_game_hud().show_message)
	_countdown.ticked.connect(_game_hud().show_countdown)
	_countdown.finished.connect(_start)
	_pause_menu.restart_requested.connect(_restart)
	_pause_menu.menu_requested.connect(_leave)
	_pause_menu.quit_requested.connect(QuitDialog.ask)
	_results.restart_requested.connect(_restart)
	_results.replay_requested.connect(_show_replay)
	_results.menu_requested.connect(_leave)
	_results.quit_requested.connect(QuitDialog.ask)


## Libère les voitures à la fin du décompte.
func _start() -> void:
	phase = Phase.PLAYING
	_ambience.start()
	_stats.start(player_car)
	for car: Car in _cars:
		car.is_held = false
	if _forecast:
		_forecast.start()


func _on_slammed(attacker: Car, victim: Car) -> void:
	if phase != Phase.PLAYING:
		return
	_recorder.mark_slam(attacker, victim)
	if _report and attacker == player_car:
		_report.slams += 1
	var points: int = _reward_slam(attacker, victim)
	if attacker == player_car and points > 0:
		_wreck_camera.show_slam(victim)
		_game_hud().show_message("Écrasé contre le mur !\n%s  +%d" % [victim.driver_name, points])


func _on_achievement(achievement: Achievement) -> void:
	_game_hud().show_message("Succès !\n%s\nÀ l'atelier : %s" % [
			achievement.title, achievement.reward.text()])


func _catch_escapees(delta: float) -> void:
	for car: Car in _cars:
		var is_lost: bool = not car.is_held and not car.is_retired and _is_outside(car)
		_outside_times[car] = _outside_times.get(car, 0.0) + delta if is_lost else 0.0
		if _outside_times[car] > OUTSIDE_DELAY:
			_outside_times[car] = 0.0
			_return_to_play(car)


## Vrai si aucune autre voiture n'est à moins de `clearance` (m).
func _is_free(place: Vector3, except: Car, clearance: float) -> bool:
	for car: Car in _cars:
		if car != except and not car.is_retired \
				and car.global_position.distance_to(place) < clearance:
			return false
	return true


func _open_results() -> void:
	_pause_menu.enabled = false
	_ambience.stop()
	_game_hud().hide()
	_recorder.stop()
	_results.open(not _recorder.highlights().is_empty())


## Rejoue les meilleurs moments, puis revient aux résultats.
func _show_replay() -> void:
	_results.hide()
	await _play_moments(_recorder.highlights())
	_results.open(true)


func _play_moments(moments: Array[Highlight]) -> void:
	_wreck_camera.stop()
	_skid_marks.hide()
	if _replay.play(_recorder, moments):
		await _replay.finished
	_skid_marks.show()
	_camera.make_current()


## Enregistre la manche du championnat et renvoie son bilan. `ranked` : du premier au dernier.
func _close_career_round(ranked: Array[Car], health: float) -> String:
	for car: Car in ranked:
		_report.names.append(car.driver_name)
	_report.health = health
	_results.set_restart_text("Continuer")
	_is_round_closed = true
	return Career.finish_round(_report)


func _restart() -> void:
	# Une manche terminée ne se rejoue pas.
	if _is_round_closed:
		_open_menu()
		return
	LoadingScreen.cover(get_tree(), _reload)


func _reload() -> Error:
	get_tree().paused = false
	return get_tree().reload_current_scene()


## Le joueur demande le menu principal.
func _leave() -> void:
	_open_menu()


func _open_menu() -> void:
	MainMenu.opens_career = config.is_career
	get_tree().paused = false
	get_tree().change_scene_to_file(config.return_scene if config.return_scene else MENU_SCENE)
