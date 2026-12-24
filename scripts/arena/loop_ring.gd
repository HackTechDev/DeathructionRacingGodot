@tool
class_name LoopRing
extends ArenaObstacle
## Looping : on y entre vers +Z, et on en sort décalé sur le côté.
## L'origine est au sol, sous le sommet.

const STEPS: int = 48
const RAIL_HEIGHT: float = 0.7
const COLORS: Array[Color] = [Color(0.8, 0.14, 0.1), Color(0.9, 0.9, 0.9)]
const RAIL_COLOR: Color = Color(0.95, 0.72, 0.08)

@export_range(4.0, 20.0, 0.5, "suffix:m") var ring_radius: float = 7.0: set = _set_ring_radius
@export_range(4.0, 14.0, 0.5, "suffix:m") var width: float = 6.0: set = _set_width


func _ready() -> void:
	_rebuild()


## Écart entre l'axe d'entrée, à gauche, et l'axe de sortie, à droite.
func side_shift() -> float:
	return width + 1.0


func _rebuild() -> void:
	var shape: StuntMesh = StuntMesh.new()
	for i: int in STEPS:
		var from: Transform3D = _pose(float(i) / STEPS)
		var to: Transform3D = _pose(float(i + 1) / STEPS)
		var half: Vector3 = Vector3.RIGHT * width * 0.5
		var rail: Vector3 = Vector3.UP * RAIL_HEIGHT
		shape.quad(from * half, from * -half, to * -half, to * half, COLORS[floori(i / 2.0) % 2])
		# Pas de rebord au ras du sol : la voiture entre et sort sans le toucher.
		if i < 3 or i >= STEPS - 3:
			continue
		for side: float in [1.0, -1.0] as Array[float]:
			var edge: Vector3 = half * side
			shape.quad(from * edge, to * edge, to * (edge + rail), from * (edge + rail), RAIL_COLOR)
	shape.install(self)


## Repère de la piste : +Y vers le centre de l'anneau, +Z vers l'avant.
func _pose(part: float) -> Transform3D:
	var angle: float = part * TAU
	# Le décalage se fait en haut, pour entrer et sortir bien droit.
	var shift: float = lerpf(0.5, -0.5, smoothstep(0.1, 0.9, part)) * side_shift()
	return Transform3D(Basis(Vector3.RIGHT, -angle),
			Vector3(shift, ring_radius * (1.0 - cos(angle)), ring_radius * sin(angle)))


func _set_ring_radius(value: float) -> void:
	ring_radius = value
	_refresh()


func _set_width(value: float) -> void:
	width = value
	_refresh()


func _refresh() -> void:
	if is_node_ready():
		_rebuild()
