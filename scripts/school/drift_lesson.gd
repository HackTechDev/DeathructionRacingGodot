class_name DriftLesson
extends Lesson
## Réussir un dérapage assez beau, sans quitter la zone.

const RADIUS: float = 66.0
const CONE_COUNT: int = 24

## Une propulsion glisse bien mieux qu'une traction ou qu'un utilitaire.
const TARGET: float = 110.0
const HARD_TARGET: float = 32.0
const HEAVY_MASS: float = 1700.0

var target_points: float = TARGET
var time_limit: float = 40.0

var _meter: DriftMeter
var _best: float = 0.0
var _time: float = 0.0


func update(delta: float) -> Result:
	_time += delta
	_meter.update(delta)
	_best = maxf(_best, _meter.points)
	if _best >= target_points:
		return Result.PASSED
	if _time > time_limit:
		return _fail("Prenez de l'élan, braquez, puis un coup de frein à main.")
	return Result.RUNNING


func progress_text() -> String:
	return "%d points sur %d   %.0f s" % [
		roundi(_best), roundi(target_points), maxf(time_limit - _time, 0.0)]


func _build() -> void:
	_time = 0.0
	_best = 0.0
	var is_hard: bool = _car.specs.front_drive_ratio >= 1.0 or _car.specs.mass > HEAVY_MASS
	target_points = HARD_TARGET if is_hard else TARGET
	_meter = DriftMeter.new(_car)
	for i: int in CONE_COUNT:
		_add_cone(Vector3.BACK.rotated(Vector3.UP, TAU * i / CONE_COUNT) * RADIUS)
