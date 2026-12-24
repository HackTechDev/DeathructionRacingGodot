@tool
class_name Ramp
extends ArenaObstacle
## Tremplin incurvé, qui monte vers +Z. L'origine est au milieu de son pied.

const STEPS: int = 12
## Forme de la montée : 1 = plan incliné, plus haut = départ plus doux.
const CURVE: float = 1.6
const STRIPES: Array[Color] = [Color(0.95, 0.72, 0.08), Color(0.13, 0.13, 0.15)]
const SIDE_COLOR: Color = Color(0.45, 0.2, 0.12)

@export_range(2.0, 20.0, 0.5, "suffix:m") var width: float = 6.0: set = _set_width
@export_range(3.0, 40.0, 0.5, "suffix:m") var length: float = 11.0: set = _set_length
@export_range(0.3, 8.0, 0.1, "suffix:m") var height: float = 1.8: set = _set_height


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	var shape: StuntMesh = StuntMesh.new()
	var half: Vector3 = Vector3.RIGHT * width * 0.5
	for i: int in STEPS:
		var from: Vector3 = _profile(float(i) / STEPS)
		var to: Vector3 = _profile(float(i + 1) / STEPS)
		shape.quad(from + half, from - half, to - half, to + half, STRIPES[i % 2])
		for side: float in [1.0, -1.0] as Array[float]:
			var out: Vector3 = half * side
			shape.quad(from + out, to + out, _floor(to) + out, _floor(from) + out, SIDE_COLOR)
	var top: Vector3 = _profile(1.0)
	shape.quad(top + half, top - half, _floor(top) - half, _floor(top) + half, SIDE_COLOR)
	shape.install(self)


func _profile(part: float) -> Vector3:
	return Vector3(0.0, height * pow(part, CURVE), length * part)


func _floor(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


func _set_width(value: float) -> void:
	width = value
	_refresh()


func _set_length(value: float) -> void:
	length = value
	_refresh()


func _set_height(value: float) -> void:
	height = value
	_refresh()


func _refresh() -> void:
	if is_node_ready():
		_rebuild()
