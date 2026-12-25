class_name HillZone
extends Node3D
## Zone à tenir du Roi de la colline : un anneau au sol et une colonne de lumière, à la
## couleur de celui qui la tient. Se repère de toute l'arène.

const RADIUS: float = 10.0
const BEAM_HEIGHT: float = 26.0
const BEAM_ALPHA: float = 0.16
const RING_ALPHA: float = 0.85

var color: Color = Color.WHITE: set = _set_color

var _ring: StandardMaterial3D = _material()
var _beam: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = RADIUS - 0.35
	ring.outer_radius = RADIUS
	ring.rings = 64
	ring.ring_segments = 6
	_add(ring, _ring, 0.05)
	var beam: CylinderMesh = CylinderMesh.new()
	beam.top_radius = RADIUS
	beam.bottom_radius = RADIUS
	beam.height = BEAM_HEIGHT
	beam.cap_top = false
	beam.cap_bottom = false
	beam.radial_segments = 48
	beam.rings = 0
	_beam.shader = preload("res://resources/materials/hill_beam.gdshader")
	_beam.set_shader_parameter("alpha", BEAM_ALPHA)
	_add(beam, _beam, BEAM_HEIGHT * 0.5)
	_set_color(color)


## Vrai si une voiture en état de rouler est dans la zone.
func holds(car: Car) -> bool:
	var gap: Vector3 = car.global_position - global_position
	return not car.is_held and Vector2(gap.x, gap.z).length() < RADIUS


func _set_color(value: Color) -> void:
	color = value
	_ring.albedo_color = Color(value, RING_ALPHA)
	_beam.set_shader_parameter("tint", value)


func _add(mesh: Mesh, material: Material, height: float) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position.y = height
	add_child(part)


static func _material() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
