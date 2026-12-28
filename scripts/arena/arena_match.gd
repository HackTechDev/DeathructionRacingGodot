class_name ArenaMatch
extends GameSession
## Partie en arène : installe les voitures, puis applique les règles du mode choisi.

## Distance libre exigée autour d'une voiture qui revient (m).
const RESPAWN_CLEARANCE: float = 8.0
## Emplacements comparés pour ce retour.
const RESPAWN_CHOICES: int = 12
## Distance laissée à l'enceinte et aux autres voitures en sortant d'un obstacle (m).
const WALL_CLEARANCE: float = 4.0
const CAR_CLEARANCE: float = 5.0

## Arène jouée si `config` n'en précise pas.
@export var arena_scene: PackedScene

var arena: Arena

var _rules: ArenaRules
var _profiles: Array[AIProfile] = []
var _opponents: Array[Car] = []
var _record: float = INF
var _style: DrivingStyle.Kind
## Partie jouée dans deux styles de conduite : elle ne compte pour aucun.
var _is_mixed: bool = false
## Vide sans bonus.
var _pickups: PickupField
var _are_results_open: bool = false

@onready var _hud: ArenaHud = $ArenaHud
@onready var _stunt_screen: StuntScreen = $StuntScreen


func _ready() -> void:
	_prepare()
	Remains.reset(false)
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
	if config.player_health < 1.0:
		player_car.damage.start_worn(config.player_health)
	_take_control(player_car, _player)
	for i: int in _rules.starting_opponents(_profiles.size()):
		_add_opponent()
	_rules.setup(player_car, _opponents)
	_follow_player()
	_hud.setup(arena, player_car, _opponents)
	_hud.show_ball(_rules.ball())
	if _pickups:
		_hud.show_pickups(_pickups.pickups)
	_load_record()
	_connect_signals()
	_hud.show_gear_help(player_car)
	if config.title:
		_hud.show_message(config.title, Hud.HELP_DURATION)
	_countdown.start()


## S'exécute avant les voitures, comme l'exigent les règles.
func _physics_process(delta: float) -> void:
	for car: Car in _cars:
		_skid_marks.track(car)
	if phase != Phase.COUNTDOWN:
		_recorder.update()
	if phase == Phase.PLAYING and DrivingStyle.choice != _style:
		_is_mixed = true
	if phase == Phase.PLAYING:
		if _report:
			_report.update(delta)
		_rules.update(delta)
		_catch_escapees(delta)
	_hud.show_progress(_rules.clock(), _rules.wrecks_title(), _rules.wrecks_text())
	_hud.show_hint(_rules.hint())


func _connect_signals() -> void:
	super()
	_rules.announced.connect(_hud.show_message)
	_rules.stunt_landed.connect(_recorder.mark_stunt)
	_stunt_screen.replay_requested.connect(_replay_stunts)
	_stunt_screen.menu_requested.connect(_open_menu)
	_stunt_screen.closed.connect(_stay)
	_rules.finished.connect(_finish)
	_rules.respawn_needed.connect(_bring_back)
	_rules.opponent_needed.connect(_on_opponent_needed)
	_rules.player_stuck.connect(_pause_menu.open_rollover)
	_pause_menu.upright_requested.connect(func() -> void: _set_upright(player_car))


func _start() -> void:
	if _forecast:
		_forecast.announced.connect(_hud.show_message)
	super()
	# La conduite a pu changer pendant le compte à rebours.
	_load_record()
	_hud.show_countdown(0, _rules.start_text())


## Fait entrer l'adversaire suivant de la liste.
func _add_opponent() -> Car:
	var profile: AIProfile = _profiles[_opponents.size()]
	var car: Car = _add_car(_cars.size(), profile.display_name,
			_rules.livery_for(profile, _opponents.size()), config.opponent_car(profile))
	car.gadget.install(config.opponent_gadget(_opponents.size()))
	_opponents.append(car)
	_stats.watch(car)
	var pilot: ArenaPilot = _rules.create_pilot()
	car.add_child(pilot)
	pilot.setup(player_car, _cars, arena, profile)
	if _pickups:
		pilot.lures = _pickups.pickups
	var brawler: BrawlerController = pilot as BrawlerController
	if brawler and profile.display_name == config.nemesis:
		brawler.hated = player_car
	elif brawler and profile.display_name == config.ally:
		brawler.spared = player_car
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


func _on_opponent_needed() -> void:
	if _opponents.size() == _profiles.size():
		return
	var car: Car = _add_opponent()
	_rules.watch(car)
	_bring_back(car)
	car.is_held = false


func _add_car(slot: int, driver_name: String, livery: CarLivery, specs: CarSpecs) -> Car:
	var car: Car = _create_car(driver_name, livery, specs)
	car.damage.limits_speed = false
	if not _recorder:
		_start_recorder(car)
	_observe(car)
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
	# Une voiture améliorée ne bat pas les records ordinaires.
	if counts and not _is_mixed and not config.is_career and _rules.is_better(score, _record):
		ArenaRecords.save_score(_record_section(), _record_key(), score)
		_stats.count_record()
		note = "Nouveau record : %s" % _rules.format_score(score)
	elif is_finite(_record):
		note += "   (record : %s)" % _rules.format_score(_record)
	_results.show_note(note)
	_results.add_note(_stats.drift_text())
	if config.is_career:
		_report.goals = _rules.player_goals()
		_results.add_note(_close_career_round(
				_rules.ranked_cars(), player_car.damage.health()))
	_stats.finish(_rules.is_victory())
	await get_tree().create_timer(RESULTS_DELAY, false).timeout
	_open_results()


## Après des cascades, propose de les revoir avant de partir.
func _leave() -> void:
	var stunts: Array[Highlight] = _recorder.stunts()
	if stunts.is_empty():
		super()
		return
	_results.hide()
	_pause_menu.hide()
	_pause_menu.enabled = false
	_hud.hide()
	get_tree().paused = true
	_stunt_screen.open(stunts)


func _replay_stunts(moments: Array[Highlight]) -> void:
	_stunt_screen.hide()
	await _play_moments(moments)
	# Le ralenti relance le jeu en se terminant.
	get_tree().paused = true
	_stunt_screen.resume()


## Le joueur renonce à partir : il retrouve les résultats ou la pause.
func _stay() -> void:
	if _are_results_open:
		get_tree().paused = false
		_results.open(true)
	else:
		_hud.show()
		_pause_menu.reopen()


func _open_results() -> void:
	_are_results_open = true
	super()


func _load_record() -> void:
	_style = DrivingStyle.choice
	_record = ArenaRecords.load_score(_record_section(), _record_key())
	_hud.show_record(_rules.format_score(_record))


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
		if distance > best_distance and _is_free(place.origin, car, RESPAWN_CLEARANCE):
			best = place
			best_distance = distance
	car.place_at(best)


## Redresse la voiture sur place, ou tout près si un obstacle l'y coincerait, en gardant son cap.
func _set_upright(car: Car) -> void:
	if phase == Phase.COUNTDOWN or car.is_held:
		return
	var forward: Vector3 = car.global_basis.z
	var ground: Vector3 = car.global_position
	ground.y = arena.global_position.y
	var place: Transform3D = Transform3D(
			Basis(Vector3.UP, atan2(forward.x, forward.z)), ground)
	car.place_at(FreeSpot.near(get_world_3d().direct_space_state, place,
			func(spot: Vector3) -> bool:
				return arena.wall_margin(arena.to_local(spot)) > WALL_CLEARANCE \
						and _is_free(spot, car, CAR_CLEARANCE),
			arena.spawn_transform(0, RESPAWN_CHOICES)))


func _reward_slam(attacker: Car, victim: Car) -> int:
	return _rules.reward_slam(attacker, victim)


func _is_outside(car: Car) -> bool:
	return arena.wall_margin(arena.to_local(car.global_position)) < 0.0


func _return_to_play(car: Car) -> void:
	_bring_back(car)


func _game_hud() -> GameHud:
	return _hud
