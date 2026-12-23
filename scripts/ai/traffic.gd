class_name Traffic
extends RefCounted
## Choisit où passer par rapport aux autres voitures, et à quelle vitesse les suivre.

## Écart latéral minimal entre deux centres de voiture.
const SIDE_CLEARANCE: float = 2.5
const CAR_LENGTH: float = 4.4
## Deux voitures sont côte à côte sous cet écart en long.
const BESIDE_GAP: float = 5.5
## Distance gardée derrière une voiture qu'on ne peut pas doubler.
const FOLLOW_GAP: float = 5.8
const ANTICIPATION_TIME: float = 3.0
## Avantage de vitesse à partir duquel tenter un dépassement (m/s).
const PASSING_ADVANTAGE: float = 1.0
const FOLLOW_DECELERATION: float = 5.0

## Vitesse maximale imposée par la circulation (m/s).
var speed_limit: float = INF

## Vitesse que la voiture atteindrait seule ici (m/s), fournie par le pilote.
var ideal_speed: float = 0.0

var _me: LapTracker
var _all: Array[LapTracker]
var _track: Track
## Côté choisi pour doubler chaque voiture : 1 = gauche, -1 = droite.
var _chosen_sides: Dictionary[LapTracker, float] = {}


## `all` est partagé avec la course : il peut se remplir après cet appel.
func _init(me: LapTracker, all: Array[LapTracker], track: Track) -> void:
	_me = me
	_all = all
	_track = track


## Renvoie l'écart latéral à viser, au plus près de `wanted`, entre -limit et limit.
func choose_lateral(wanted: float, limit: float) -> float:
	speed_limit = INF
	var lowest: float = -limit
	var highest: float = limit
	for other: LapTracker in _all:
		if other == _me or other.car.is_retired:
			continue
		var gap: float = _track.signed_distance(_me.offset, other.offset)
		if not _matters(other, gap):
			_chosen_sides.erase(other)
			continue
		_limit_speed(other, gap)
		if not _should_pass(other, gap):
			_chosen_sides.erase(other)
			continue
		var side: float = _choose_side(other, gap, wanted, limit)
		if side > 0.0:
			lowest = maxf(lowest, other.lateral + SIDE_CLEARANCE)
		else:
			highest = minf(highest, other.lateral - SIDE_CLEARANCE)
	# Aucun passage : on reste au milieu de l'espace restant.
	if lowest > highest:
		return clampf((lowest + highest) * 0.5, -limit, limit)
	return clampf(wanted, lowest, highest)


func _matters(other: LapTracker, gap: float) -> bool:
	if absf(gap) < BESIDE_GAP:
		return true
	if gap < 0.0:
		return false
	var closing_speed: float = _me.car.forward_speed - other.car.forward_speed
	return gap < FOLLOW_GAP * 2.0 or gap - CAR_LENGTH < closing_speed * ANTICIPATION_TIME


## Déboîte pour doubler, sinon reste dans la trajectoire derrière la voiture.
func _should_pass(other: LapTracker, gap: float) -> bool:
	if absf(gap) < BESIDE_GAP or _chosen_sides.has(other):
		return true
	return ideal_speed > other.car.forward_speed + PASSING_ADVANTAGE


func _choose_side(other: LapTracker, gap: float, wanted: float, limit: float) -> float:
	# Côte à côte, le côté est imposé.
	if absf(gap) < BESIDE_GAP and absf(_me.lateral - other.lateral) > 1.0:
		_chosen_sides[other] = signf(_me.lateral - other.lateral)
	elif not _chosen_sides.has(other):
		var side: float = 1.0 if wanted >= other.lateral else -1.0
		if limit - other.lateral * side < SIDE_CLEARANCE:
			side = -side
		_chosen_sides[other] = side
	return _chosen_sides[other]


## Tant que la voie n'est pas libre, ne pas arriver plus vite que la voiture de devant.
func _limit_speed(other: LapTracker, gap: float) -> void:
	if gap < CAR_LENGTH * 0.8 or absf(_me.lateral - other.lateral) > SIDE_CLEARANCE * 0.8:
		return
	var speed: float = maxf(other.car.forward_speed, 0.0)
	var room: float = gap - FOLLOW_GAP
	var allowed: float = sqrt(speed * speed + 2.0 * FOLLOW_DECELERATION * room) if room > 0.0 \
			else maxf(speed + room, 1.0)
	speed_limit = minf(speed_limit, allowed)
