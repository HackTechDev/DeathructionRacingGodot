class_name DeathructionMode
extends RaceMode
## Le plus de points gagne : dégâts infligés, épaves et places à l'arrivée.
## Une voiture détruite repart réparée après quelques secondes.
## Points et classement sont figés à l'arrivée du joueur.

## Remplace le réglage de dégâts de la course.
const DAMAGE_INTENSITY: float = 3.0
const POINTS_PER_DAMAGE: float = 100.0
const WRECK_BONUS: float = 50.0
## Voiture envoyée contre un mur, en plus des dégâts.
const SLAM_BONUS: int = 30
## Prime d'arrivée, dans l'ordre de passage.
const FINISH_BONUSES: Array[float] = [100.0, 70.0, 50.0, 35.0, 20.0, 10.0]
const REPAIR_DELAY: float = 3.0
## Une épave est créditée au dernier agresseur pendant ce temps (s).
const BLAME_DURATION: float = 4.0
## Sous ce nombre de points, un choc ne mérite pas de message.
const ANNOUNCE_THRESHOLD: float = 8.0

var points: Dictionary[LapTracker, float] = {}
var wrecks: Dictionary[LapTracker, int] = {}

var _by_car: Dictionary[Car, LapTracker] = {}
## Vitesses avant l'étape physique en cours, donc avant le choc.
var _velocities_before: Dictionary[Car, Vector3] = {}
var _velocities_now: Dictionary[Car, Vector3] = {}
var _last_attackers: Dictionary[LapTracker, LapTracker] = {}
var _blame_timers: Dictionary[LapTracker, float] = {}
var _repair_timers: Dictionary[LapTracker, float] = {}
var _finisher_count: int = 0
## Classement à l'arrivée du joueur. Vide tant qu'il court.
var _final_ranking: Array[LapTracker] = []


func setup(trackers: Array[LapTracker], player: LapTracker, course: Track) -> void:
	super(trackers, player, course)
	for tracker: LapTracker in trackers:
		points[tracker] = 0.0
		wrecks[tracker] = 0
		_by_car[tracker.car] = tracker
		_velocities_now[tracker.car] = Vector3.ZERO
		tracker.car.damage.intensity = DAMAGE_INTENSITY
		tracker.car.damage.damaged.connect(_on_damaged.bind(tracker))
		tracker.car.shot.connect(_on_shot.bind(tracker))
		tracker.car.damage.wrecked.connect(_on_wrecked.bind(tracker))
		tracker.finished.connect(_on_finished.bind(tracker))


func update(delta: float) -> void:
	for car: Car in _by_car:
		_velocities_before[car] = _velocities_now[car]
		_velocities_now[car] = car.linear_velocity
	for victim: LapTracker in _blame_timers:
		_blame_timers[victim] -= delta
	for tracker: LapTracker in _repair_timers.keys():
		_repair_timers[tracker] -= delta
		if _repair_timers[tracker] <= 0.0:
			_repair_timers.erase(tracker)
			tracker.car.is_held = false
			tracker.car.damage.repair()
			respawn_needed.emit(tracker)


func is_aggressive() -> bool:
	return true


## Les épaves repartent déjà réparées.
func has_pit_stops() -> bool:
	return false


func has_marshal() -> bool:
	return false


func reward_slam(attacker: Car, victim: Car) -> int:
	var author: LapTracker = _by_car.get(attacker)
	if _is_frozen() or not author or author.is_finished or _repair_timers.has(_by_car[victim]):
		return 0
	points[author] += SLAM_BONUS
	return SLAM_BONUS


func ranked() -> Array[LapTracker]:
	if _is_frozen():
		return _final_ranking.duplicate()
	var by_distance: Array[LapTracker] = Standings.ranked(_trackers)
	var result: Array[LapTracker] = by_distance.duplicate()
	result.sort_custom(func(a: LapTracker, b: LapTracker) -> bool:
		if roundi(points[a]) != roundi(points[b]):
			return points[a] > points[b]
		return by_distance.find(a) < by_distance.find(b))
	return result


func live_text(tracker: LapTracker, _leader: LapTracker) -> String:
	return "%d pts" % roundi(points[tracker])


func result_headers() -> PackedStringArray:
	return ["Points", "Épaves"]


func result_values(tracker: LapTracker) -> PackedStringArray:
	return [str(roundi(points[tracker])), str(wrecks[tracker])]


func _on_damaged(amount: float, _direction: Vector3, victim: LapTracker) -> void:
	# Une épave ne rapporte plus rien en attendant sa réparation.
	if _is_frozen() or _repair_timers.has(victim):
		return
	for body: Node3D in victim.car.get_colliding_bodies():
		var attacker: LapTracker = _by_car.get(body as Car)
		if not attacker or attacker.is_finished or _repair_timers.has(attacker):
			continue
		var share: float = _attack_share(attacker.car, victim.car)
		if share <= 0.0:
			continue
		var gain: float = amount * share * POINTS_PER_DAMAGE
		points[attacker] += gain
		_last_attackers[victim] = attacker
		_blame_timers[victim] = BLAME_DURATION
		if attacker == _player and gain >= ANNOUNCE_THRESHOLD:
			announced.emit("+%d  %s" % [roundi(gain), victim.car.driver_name])


## Une balle rapporte autant que les mêmes dégâts par choc.
func _on_shot(shooter: Car, amount: float, victim: LapTracker) -> void:
	var attacker: LapTracker = _by_car[shooter]
	if _is_frozen() or attacker.is_finished or _repair_timers.has(victim):
		return
	points[attacker] += amount * POINTS_PER_DAMAGE
	_last_attackers[victim] = attacker
	_blame_timers[victim] = BLAME_DURATION


## Part de responsabilité : qui fonçait sur l'autre juste avant le choc ?
func _attack_share(attacker: Car, victim: Car) -> float:
	var toward: Vector3 = attacker.global_position.direction_to(victim.global_position)
	var attacking: float = maxf(_velocities_before[attacker].dot(toward), 0.0)
	var opposing: float = maxf(-_velocities_before[victim].dot(toward), 0.0)
	return attacking / maxf(attacking + opposing, 0.1)


func _on_wrecked(victim: LapTracker) -> void:
	if victim.is_finished:
		return
	victim.car.is_held = true
	_repair_timers[victim] = REPAIR_DELAY
	if victim == _player:
		announced.emit("Voiture détruite !")
	if _is_frozen() or _blame_timers.get(victim, 0.0) <= 0.0:
		return
	var attacker: LapTracker = _last_attackers[victim]
	points[attacker] += WRECK_BONUS
	wrecks[attacker] += 1
	if attacker == _player:
		announced.emit("%s détruit !  +%d" % [victim.car.driver_name, roundi(WRECK_BONUS)])


func _on_finished(_total_time: float, tracker: LapTracker) -> void:
	if _is_frozen():
		return
	if _finisher_count < FINISH_BONUSES.size():
		points[tracker] += FINISH_BONUSES[_finisher_count]
	_finisher_count += 1
	if tracker == _player:
		_final_ranking = ranked()


func _is_frozen() -> bool:
	return not _final_ranking.is_empty()
