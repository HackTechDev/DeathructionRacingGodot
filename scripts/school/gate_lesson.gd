class_name GateLesson
extends Lesson
## Franchir des portes de cônes dans l'ordre, avant la fin du temps.

const NEXT_COLOR: Color = Color(0.3, 0.9, 0.4)
const LATER_COLOR: Color = Color(1.0, 0.8, 0.2)
const DONE_COLOR: Color = Color(0.5, 0.5, 0.5)

## Portes dans le repère de l'arène, à franchir vers leur +Z.
var gates: Array[Transform3D] = []
var gate_width: float = 6.0
var time_limit: float = 15.0
## Vitesse minimale à la dernière porte (km/h).
var exit_speed: float = 0.0

var _next: int = 0
var _time: float = 0.0
var _materials: Array[StandardMaterial3D] = []
var _previous: Vector3


func update(delta: float) -> Result:
	var place: Vector3 = _place()
	# Le chrono démarre avec la voiture.
	if _time > 0.0 or _car.forward_speed > 1.0:
		_time += delta
	if _time > time_limit:
		return _fail("Trop lent : %d secondes au plus." % roundi(time_limit))
	var before: Vector3 = gates[_next].affine_inverse() * _previous
	var now: Vector3 = gates[_next].affine_inverse() * place
	_previous = place
	if before.z >= 0.0 or now.z < 0.0:
		return Result.RUNNING
	if absf(now.x) > gate_width * 0.5:
		return _fail("Porte manquée : passez entre les cônes.")
	_next += 1
	_paint()
	if _next < gates.size():
		return Result.RUNNING
	if _car.forward_speed * 3.6 < exit_speed:
		return _fail("Sortie trop lente : %d km/h. Freinez avant le virage, pas dedans."
				% roundi(_car.forward_speed * 3.6))
	return Result.PASSED


func progress_text() -> String:
	return "Porte %d/%d   %.1f s" % [mini(_next + 1, gates.size()), gates.size(),
			maxf(time_limit - _time, 0.0)]


func _build() -> void:
	_next = 0
	_time = 0.0
	_previous = _place()
	_materials.clear()
	for gate: Transform3D in gates:
		_materials.append(_add_zone(gate, Vector2(gate_width, 1.0), LATER_COLOR))
		for side: float in [-1.0, 1.0] as Array[float]:
			_add_cone(gate * Vector3(side * (gate_width * 0.5 + 0.4), 0.0, 0.0))
	_paint()


func _paint() -> void:
	for i: int in _materials.size():
		var color: Color = NEXT_COLOR if i == _next else LATER_COLOR
		_materials[i].albedo_color = Color(DONE_COLOR if i < _next else color, 0.55)
