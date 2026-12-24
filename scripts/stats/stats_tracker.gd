class_name StatsTracker
extends Node
## Relève les exploits du joueur pendant une partie.

signal unlocked(achievement: Achievement)
## Le joueur vient de réussir un dérapage.
signal drifted(text: String)

## Une épave est due au joueur s'il l'a touchée depuis moins longtemps (s).
const CREDIT_DURATION: float = 4.0
## Un objet qui cède plus près que cela du joueur l'a été par lui (m).
const PROP_DISTANCE: float = 5.0
const CHECK_INTERVAL: float = 0.5
## Plus vite, c'est une chute ou une voiture replacée (m/s).
const MAX_SPEED: float = 120.0

## Points de dérapage de la partie.
var drift_total: float = 0.0

var _drift_meter: DriftMeter
var _player: Car
var _since_touch: Dictionary[Car, float] = {}
var _pending: Array[Achievement] = []
var _check_timer: float = 0.0
var _is_active: bool = false


func _ready() -> void:
	set_physics_process(false)


func _exit_tree() -> void:
	if _is_active:
		PlayerStats.save()


func start(player: Car) -> void:
	_player = player
	_is_active = true
	_pending = Achievement.all().filter(
			func(item: Achievement) -> bool: return not item.is_done())
	_drift_meter = DriftMeter.new(player)
	_drift_meter.scored.connect(_on_drift_scored)
	player.damage.wrecked.connect(_count.bind(&"own_wrecks"))
	player.wheel_loss.wheel_lost.connect(_count.bind(&"wheels_lost"))
	player.boost.jumped.connect(_count.bind(&"jumps"))
	player.gun.fired.connect(_count.bind(&"bullets").unbind(3))
	for node: Node in get_tree().get_nodes_in_group(Breakable.GROUP):
		(node as Breakable).broken.connect(_on_prop_broken)
	set_physics_process(true)


## Suit un adversaire, présent au départ ou arrivé ensuite.
func watch(car: Car) -> void:
	_since_touch[car] = INF
	car.shot.connect(func(attacker: Car, _amount: float) -> void:
		if attacker == _player:
			_since_touch[car] = 0.0)
	car.shoved.connect(func(attacker: Car) -> void:
		if attacker == _player:
			_since_touch[car] = 0.0)
	car.damage.wrecked.connect(func() -> void:
		if _since_touch[car] < CREDIT_DURATION:
			_count(&"wrecks"))


## Cesse les relevés à l'arrivée, avant que le résultat soit connu. Différé, pour que
## les autres signaux du même choc comptent.
func stop() -> void:
	_stop_tracking.call_deferred()


func _stop_tracking() -> void:
	_is_active = false
	set_physics_process(false)
	PlayerStats.save()


## Conclut après les autres signaux du même choc : l'épave finale compte aussi.
func finish(is_victory: bool) -> void:
	_conclude.call_deferred(is_victory)


func _conclude(is_victory: bool) -> void:
	PlayerStats.add(&"games")
	if is_victory:
		PlayerStats.add(&"victories")
	_check()
	# Le pilote automatique prend la suite : ses kilomètres ne comptent pas.
	_stop_tracking()


func count_record() -> void:
	_count(&"records")


func count_medal(medal: int) -> void:
	_count(&"medals")
	if medal == MedalTimes.Medal.GOLD:
		_count(&"gold_medals")


func _physics_process(delta: float) -> void:
	for car: Car in _since_touch:
		_since_touch[car] += delta
	for body: Node3D in _player.get_colliding_bodies():
		if body is Car:
			_since_touch[body as Car] = 0.0
	_drift_meter.update(delta)
	var speed: float = _player.linear_velocity.length()
	if not _player.is_held and speed < MAX_SPEED:
		PlayerStats.add(&"kilometers", speed * delta / 1000.0)
		PlayerStats.raise(&"top_speed", absf(_player.forward_speed) * 3.6)
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = CHECK_INTERVAL
		_check()


func _on_drift_scored(points: float, text: String) -> void:
	if not _is_active:
		return
	drift_total += points
	PlayerStats.add(&"drift", points)
	PlayerStats.raise(&"best_drift", points)
	drifted.emit(text)


## Bilan à montrer avec les résultats, vide sans dérapage.
func drift_text() -> String:
	return "Dérapages : %d points" % roundi(drift_total) if drift_total > 0.0 else ""


func _count(stat: StringName) -> void:
	if _is_active:
		PlayerStats.add(stat)


func _on_prop_broken(prop: Breakable, _velocity: Vector3) -> void:
	if prop.global_position.distance_to(_player.global_position) < PROP_DISTANCE:
		_count(&"props")


## Annonce un seul succès à la fois, pour que chacun soit lu.
func _check() -> void:
	for item: Achievement in _pending:
		if item.is_done():
			_pending.erase(item)
			unlocked.emit(item)
			return
