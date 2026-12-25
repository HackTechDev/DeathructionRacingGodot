class_name BrawlerController
extends ChaserController
## Combat contre tous : attaque la voiture la plus tentante, et s'éloigne quand il est
## trop abîmé.

## Temps entre deux choix de cible (s).
const CHOICE_INTERVAL: float = 1.2
## Avantage de la cible actuelle, pour ne pas hésiter sans cesse (m).
const LOYALTY: float = 8.0
## Attrait d'une voiture presque détruite, en mètres de distance gagnés.
const WEAKNESS_BONUS: float = 25.0
## Gêne d'une cible qui n'est pas devant (m).
const TURN_PENALTY: float = 14.0
## Un pilote de plus en plus prudent sous cette solidité, à cette distance d'un rival.
const WARY_HEALTH: float = 0.35
const WARY_DISTANCE: float = 22.0

## Attrait d'un ennemi juré, en mètres de distance gagnés.
const HATRED_BONUS: float = 25.0

## Voiture visée de préférence, et voiture épargnée tant qu'il en reste une autre, ou null.
var hated: Car
var spared: Car

var _choice_timer: float = 0.0


func update(car: Car, delta: float) -> void:
	_choice_timer -= delta
	if _choice_timer <= 0.0 or _rival.is_held:
		_choice_timer = CHOICE_INTERVAL
		_choose_rival(car)
	super(car, delta)


func _is_target(car: Car, other: Car) -> bool:
	return other != car and not other.is_held and (other != spared or _is_last(car, other))


## Vrai si `other` est la seule voiture encore en jeu avec celle-ci.
func _is_last(car: Car, other: Car) -> bool:
	return not _others.any(func(third: Car) -> bool:
		return third != car and third != other and not third.is_held)


## Attrait d'une cible, en mètres de distance gagnés.
func _bonus(_car: Car, other: Car) -> float:
	return (1.0 - other.damage.health()) * WEAKNESS_BONUS \
			+ (HATRED_BONUS if other == hated else 0.0)


func _choose_rival(car: Car) -> void:
	var nearest: Car = null
	var nearest_gap: float = INF
	var best: Car = null
	var best_cost: float = INF
	for other: Car in _others:
		if not _is_target(car, other):
			continue
		var gap: float = car.global_position.distance_to(other.global_position)
		if gap < nearest_gap:
			nearest = other
			nearest_gap = gap
		var ahead: float = car.global_basis.z.dot(
				car.global_position.direction_to(other.global_position))
		var cost: float = gap + (1.0 - ahead) * TURN_PENALTY \
				- _bonus(car, other)
		if other == _rival:
			cost -= LOYALTY
		if cost < best_cost:
			best = other
			best_cost = cost
	if not best:
		return
	_rival = best
	# Les plus calmes savent se mettre à l'abri ; les autres foncent quand même.
	if car.damage.health() < WARY_HEALTH and nearest_gap < WARY_DISTANCE \
			and randf() < _profile.composure:
		_rival = nearest
		_retreat_timer = maxf(_retreat_timer, CHOICE_INTERVAL)
