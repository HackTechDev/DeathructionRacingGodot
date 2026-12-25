class_name JumpMeter
extends RefCounted
## Mesure les sauts, tonneaux et loopings d'une voiture, et les note à l'atterrissage.

signal landed(points: float, text: String)

## Un saut plus court ne compte pas (s).
const MIN_AIR_TIME: float = 0.55
## La voiture doit rouler droite ce temps après un saut pour marquer (s).
const LANDING_TIME: float = 0.35
const POINTS_PER_METER: float = 8.0
const POINTS_PER_HEIGHT: float = 60.0
const TURN_BONUS: float = 400.0
const LOOP_BONUS: float = 600.0

## Vrai dès que les roues ne touchent plus rien.
var is_airborne: bool = false
## Temps depuis le plus beau moment de la figure en cours : le sommet du saut, ou la voiture
## sur le toit (s).
var moment_age: float = 0.0

var _car: Car
var _air_time: float = 0.0
var _takeoff: Vector3
var _peak: float = 0.0
var _turn: Vector3 = Vector3.ZERO
var _landing_timer: float = 0.0
var _figure_age: float = 0.0
var _pending_points: float = 0.0
var _pending_best: float = 0.0
var _pending_text: String = ""
## Passé la tête en bas, roues au contact : c'est un looping.
var _is_looping: bool = false


func _init(car: Car) -> void:
	_car = car
	car.teleported.connect(cancel)


## À appeler à chaque tick physique.
func update(delta: float) -> void:
	moment_age += delta
	_figure_age += delta
	var contacts: int = 0
	for wheel: CarWheel in _car.wheels:
		contacts += int(wheel.is_in_contact())
	if contacts == 0:
		_fly(delta)
		return
	if is_airborne:
		_touch_down()
	if _car.global_basis.y.y < -0.5 and contacts >= 2:
		_is_looping = true
		_figure_age = 0.0
	var is_upright: bool = _car.global_basis.y.y > 0.8 and contacts >= 3
	if is_upright and _is_looping:
		_is_looping = false
		_pend(LOOP_BONUS, "Looping")
	_landing_timer = _landing_timer + delta if is_upright else 0.0
	if _landing_timer > LANDING_TIME and _pending_points > 0.0:
		landed.emit(_pending_points, _pending_text)
		_clear_pending()


func cancel() -> void:
	is_airborne = false
	_is_looping = false
	_clear_pending()


func _fly(delta: float) -> void:
	if not is_airborne:
		is_airborne = true
		_air_time = 0.0
		_takeoff = _car.global_position
		_peak = _takeoff.y
		_turn = Vector3.ZERO
		_figure_age = 0.0
	_air_time += delta
	_landing_timer = 0.0
	if _car.global_position.y > _peak:
		_peak = _car.global_position.y
		_figure_age = 0.0
	_turn += _car.global_basis.inverse() * _car.angular_velocity * delta


func _touch_down() -> void:
	is_airborne = false
	if _air_time < MIN_AIR_TIME:
		return
	var gap: Vector3 = _car.global_position - _takeoff
	var distance: float = Vector2(gap.x, gap.z).length()
	var points: float = distance * POINTS_PER_METER + (_peak - _takeoff.y) * POINTS_PER_HEIGHT
	var text: String = "Saut de %d m" % roundi(distance)
	# Un tour presque fini suffit : la suspension et le sol font le reste.
	var turns: int = floori((absf(_turn.x) + absf(_turn.z)) / TAU + 0.2)
	if turns > 0:
		points += turns * TURN_BONUS
		text += ", %d tour%s" % [turns, "s" if turns > 1 else ""]
	_pend(points, text)


func _pend(points: float, text: String) -> void:
	if points > _pending_best:
		_pending_best = points
		moment_age = _figure_age
	_pending_points += points
	_pending_text = text if _pending_text.is_empty() else "%s + %s" % [_pending_text, text]


func _clear_pending() -> void:
	_pending_best = 0.0
	_pending_points = 0.0
	_pending_text = ""
