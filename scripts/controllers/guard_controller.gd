class_name GuardController
extends ChaserController
## Garde du corps : accompagne son protégé, et fonce sur le chasseur dès qu'il approche.

## Le chasseur est une menace à cette distance du protégé (m).
const ALARM_DISTANCE: float = 38.0
const CALM_DISTANCE: float = 52.0
## Distance gardée avec le protégé (m).
const ESCORT_DISTANCE: float = 11.0

var _protected: Car
var _hunter: Car
var _is_alarmed: bool = false


func protect(car: Car) -> void:
	_protected = car
	_hunter = _rival


func update(car: Car, delta: float) -> void:
	var gap: float = _hunter.global_position.distance_to(_protected.global_position)
	_is_alarmed = gap < (CALM_DISTANCE if _is_alarmed else ALARM_DISTANCE)
	set_rival(_hunter if _is_alarmed else _protected)
	# Escorter n'est pas percuter : trop près, il s'écarte.
	if not _is_alarmed \
			and car.global_position.distance_to(_protected.global_position) < ESCORT_DISTANCE:
		_retreat_timer = maxf(_retreat_timer, 0.3)
	super(car, delta)
