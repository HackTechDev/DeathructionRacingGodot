class_name CityLife
extends Node3D
## Ce qui bouge autour de la ville : avion à l'approche, hélicoptère et hors-bord.

const PLANE_SPEED: float = 62.0
## Couloir de l'avion : il descend du large vers l'ouest (m).
const PLANE_FROM: Vector3 = Vector3(1700.0, 330.0, 420.0)
const PLANE_TO: Vector3 = Vector3(-1700.0, 105.0, -560.0)
## Pause entre deux avions (s).
const PLANE_PAUSE: float = 14.0
const COPTER_CENTER: Vector3 = Vector3(-560.0, 125.0, -150.0)
const COPTER_REACH: Vector2 = Vector2(210.0, 420.0)
const COPTER_LAP: float = 95.0
const BOATS: int = 5
const BOAT_SPEED: float = 17.0
const BAY_REACH: Vector2 = Vector2(270.0, 620.0)

## Orage : de 0 à 1.
var alarm: float = 0.0

var _elapsed: float = 0.0
var _plane: Node3D
var _copter: Node3D
var _rotor: Node3D
var _boats: Array[Node3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_plane = _show(_plane_model())
	_copter = _show(_copter_model())
	_rotor = _show(_rotor_model(), _copter)
	_rotor.position.y = 1.9
	var beam: MeshInstance3D = _show(_beam_model(), _copter)
	beam.material_override = _beam_material()
	for i: int in BOATS:
		_boats.append(_show(CityProps.speedboat()))


func _process(delta: float) -> void:
	_elapsed += delta
	CityPeople.advance(delta, alarm)
	var flight: float = PLANE_FROM.distance_to(PLANE_TO) / PLANE_SPEED
	var part: float = fmod(_elapsed + flight * 0.35, flight + PLANE_PAUSE) / flight
	_plane.visible = part < 1.0
	_plane.look_at_from_position(PLANE_FROM.lerp(PLANE_TO, minf(part, 1.0)), PLANE_TO * 1.01, Vector3.UP, true)
	var turn: float = TAU * _elapsed / COPTER_LAP
	_copter.position = COPTER_CENTER + Vector3(sin(turn) * COPTER_REACH.x, 8.0 * sin(turn * 3.0),
			cos(turn) * COPTER_REACH.y)
	_copter.rotation = Vector3(0.12, atan2(cos(turn) * COPTER_REACH.x, -sin(turn) * COPTER_REACH.y), 0.0)
	_rotor.rotation.y = _elapsed * 23.0
	for i: int in BOATS:
		_steer(_boats[i], i)


## Chaque hors-bord fait le tour de la baie à son écart, un sur deux à contresens.
func _steer(boat: Node3D, index: int) -> void:
	var reach: Vector2 = BAY_REACH * (0.45 + 0.13 * index)
	var way: float = 1.0 if index % 2 == 0 else -1.0
	var turn: float = way * _elapsed * BOAT_SPEED / reach.y + index * 1.7
	boat.position = Vector3(sin(turn) * reach.x, 0.15 * sin(_elapsed * 3.0 + index), cos(turn) * reach.y)
	boat.rotation = Vector3(-0.06, atan2(way * cos(turn) * reach.x, -way * sin(turn) * reach.y), 0.0)


func _show(mesh: Mesh, parent: Node3D = self) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


static func _plane_model() -> ArrayMesh:
	return CityBuildings.once(&"plane", func(model: SceneryModel) -> void:
		var white: Color = Color(0.93, 0.93, 0.95)
		var lying: Vector3 = Vector3(PI * 0.5, 0.0, 0.0)
		model.tube(1.9, 1.9, 26.0, 12, Vector3.ZERO, white, SceneryModel.Finish.PAINT, lying)
		model.tube(1.9, 0.5, 4.0, 12, Vector3(0.0, 0.0, 15.0), white, SceneryModel.Finish.PAINT, lying)
		model.tube(0.5, 1.9, 7.0, 12, Vector3(0.0, 0.4, -16.5), white, SceneryModel.Finish.PAINT, lying)
		model.box(Vector3(3.84, 0.4, 22.0), Vector3(0.0, 0.5, 0.0), Color(1.0, 0.85, 0.6),
				SceneryModel.Finish.NIGHT_LAMP)
		model.box(Vector3(0.4, 6.0, 4.0), Vector3(0.0, 3.8, -17.5), CityBuildings.PINK)
		for side: float in [1.0, -1.0] as Array[float]:
			model.box(Vector3(15.0, 0.4, 4.0), Vector3(side * 8.0, -0.6, -1.5), white,
					SceneryModel.Finish.PAINT, Vector3(0.0, side * 0.42, side * 0.08))
			model.box(Vector3(6.0, 0.3, 2.2), Vector3(side * 3.2, 0.8, -18.0), white)
			model.tube(1.0, 1.0, 3.6, 10, Vector3(side * 6.0, -1.6, 1.4), white.darkened(0.3),
					SceneryModel.Finish.PAINT, lying)
			model.ball(0.5, 1.0, 6, Vector3(side * 14.8, 0.0, -4.6),
					CityBuildings.RED if side > 0.0 else Color(0.1, 1.0, 0.3), SceneryModel.Finish.BLINK)
			model.ball(0.6, 1.2, 6, Vector3(side * 2.4, -1.0, 3.0), Color.WHITE, SceneryModel.Finish.NEON))


static func _copter_model() -> ArrayMesh:
	return CityBuildings.once(&"copter", func(model: SceneryModel) -> void:
		var paint: Color = Color(0.1, 0.16, 0.3)
		model.ball(1.4, 2.6, 10, Vector3(0.0, 0.0, 0.8), paint)
		model.ball(1.25, 2.0, 10, Vector3(0.0, 0.15, 1.5), Color(0.2, 0.3, 0.35), SceneryModel.Finish.GLASS)
		model.beam(Vector3(0.0, 0.3, -0.5), Vector3(0.0, 0.6, -7.0), 0.5, paint)
		model.box(Vector3(0.12, 1.9, 1.0), Vector3(0.0, 1.2, -7.0), Color.WHITE)
		model.beam(Vector3(0.0, 1.0, 0.4), Vector3(0.0, 1.9, 0.4), 0.3, paint)
		for side: float in [1.0, -1.0] as Array[float]:
			model.beam(Vector3(side * 1.2, -1.7, -1.6), Vector3(side * 1.2, -1.7, 2.6), 0.13, Color(0.7, 0.7, 0.7))
			model.beam(Vector3(side * 1.2, -1.7, 0.3), Vector3(side * 0.6, -0.9, 0.3), 0.1, Color(0.7, 0.7, 0.7))
		model.ball(0.25, 0.5, 6, Vector3(0.0, 0.9, -7.6), CityBuildings.RED, SceneryModel.Finish.BLINK)
		model.ball(0.3, 0.6, 6, Vector3(0.0, -1.3, 1.2), Color.WHITE, SceneryModel.Finish.NIGHT_LAMP))


static func _rotor_model() -> ArrayMesh:
	return CityBuildings.once(&"rotor", func(model: SceneryModel) -> void:
		for turn: float in [0.0, PI * 0.5] as Array[float]:
			model.box(Vector3(10.4, 0.05, 0.3), Vector3(0.0, 0.0, 0.4), Color(0.2, 0.2, 0.22),
					SceneryModel.Finish.PAINT, Vector3(0.0, turn, 0.0)))


## Faisceau du projecteur, vers le sol.
static func _beam_model() -> CylinderMesh:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.4
	cone.bottom_radius = 11.0
	cone.height = 120.0
	cone.radial_segments = 20
	cone.rings = 0
	cone.cap_bottom = false
	cone.cap_top = false
	return cone


func _beam_material() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://resources/city/searchlight.gdshader")
	return material
