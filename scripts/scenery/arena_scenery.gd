@tool
class_name ArenaScenery
extends Scenery
## Décor d'une arène : gradins tout autour, mâts d'éclairage et esplanade.

const GAP: float = 3.0
const FLOODLIGHT_COUNT: int = 8
const GROUND_REACH: float = 260.0
const GROUND_COLOR: Color = Color(0.36, 0.37, 0.4)


## `radius` : distance du centre à l'extérieur de l'enceinte.
func build(radius: float, roof_colors: PackedColorArray) -> void:
	clear()
	_random.seed = 1
	var inner: float = radius + GAP
	var count: int = floori(TAU * inner / SceneryKit.STAND_WIDTH)
	var stand: Mesh = _pair(SceneryWorks.grandstand(), SceneryKit.grandstand())
	var spectator: Mesh = _pair(
			SceneryWorks.spectator(), SceneryKit.spectator(), CROWD_REACH)
	for i: int in count:
		var roof: Color = roof_colors[i % roof_colors.size()] if roof_colors else Color.GRAY
		_place_stand(stand, spectator, _around(TAU * i / count, inner), roof)
	var floodlight: Mesh = _pair(SceneryWorks.floodlight(), SceneryKit.floodlight())
	for i: int in FLOODLIGHT_COUNT:
		_place(floodlight, _around(TAU * (i + 0.5) / FLOODLIGHT_COUNT,
				inner + SceneryKit.STAND_DEPTH + 3.0))
	_commit([spectator])
	_add_ground(radius)


func _around(angle: float, distance: float) -> Transform3D:
	var outward: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
	return Transform3D(
			Basis(Vector3.UP.cross(-outward), Vector3.UP, -outward), outward * distance)


## Purement visuel, un peu sous le sol de l'arène.
func _add_ground(radius: float) -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = radius + GROUND_REACH
	disc.bottom_radius = disc.top_radius
	disc.height = 0.1
	disc.radial_segments = 48
	disc.rings = 0
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = GROUND_COLOR
	material.roughness = 1.0
	disc.material = material
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = disc
	ground.position.y = -0.12
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
