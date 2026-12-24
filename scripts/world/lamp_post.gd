class_name LampPost
extends Node3D
## Lampadaire tourné vers +Z. Sa lumière s'éteint au loin, pour ménager l'ordinateur.

const HEIGHT: float = 7.5
const REACH: float = 4.5
const COLOR: Color = Color(1.0, 0.82, 0.55)
const LIGHT_RANGE: float = 26.0
const FADE_DISTANCE: float = 90.0


func _ready() -> void:
	var metal: StandardMaterial3D = StandardMaterial3D.new()
	metal.albedo_color = Color(0.22, 0.23, 0.26)
	_add_box(Vector3(0.18, HEIGHT, 0.18), Vector3(0.0, HEIGHT * 0.5, 0.0), metal)
	_add_box(Vector3(0.14, 0.14, REACH), Vector3(0.0, HEIGHT, REACH * 0.5), metal)
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.albedo_color = COLOR
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_box(Vector3(0.4, 0.1, 1.1), Vector3(0.0, HEIGHT - 0.12, REACH), glow)
	# Un navigateur n'éclaire un sol que par quelques lampes : les phares suffisent.
	if OS.has_feature("web"):
		return
	var light: SpotLight3D = SpotLight3D.new()
	light.position = Vector3(0.0, HEIGHT - 0.3, REACH)
	light.rotation_degrees.x = -90.0
	light.light_color = COLOR
	light.light_energy = 5.0
	light.spot_range = LIGHT_RANGE
	light.spot_angle = 62.0
	light.distance_fade_enabled = true
	light.distance_fade_begin = FADE_DISTANCE
	light.distance_fade_length = 40.0
	add_child(light)


func _add_box(size: Vector3, place: Vector3, material: Material) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = material
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = box
	part.position = place
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
