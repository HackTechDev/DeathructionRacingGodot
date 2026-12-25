@tool
class_name Lighthouse
extends Node3D
## Phare : la nuit, deux faisceaux tournent au-dessus de la mer.

const LAMP_HEIGHT: float = 20.9
const BEAM_LENGTH: float = 260.0
const BEAM_RADIUS: float = 11.0
## Tours par seconde.
const PACE: float = 0.07

var _beams: Node3D = Node3D.new()


func _ready() -> void:
	var tower: MeshInstance3D = MeshInstance3D.new()
	tower.mesh = CoastVillage.lighthouse()
	add_child(tower)
	_beams.position.y = LAMP_HEIGHT
	add_child(_beams)
	var cone: CylinderMesh = CylinderMesh.new()
	cone.height = BEAM_LENGTH
	cone.top_radius = 0.7
	cone.bottom_radius = BEAM_RADIUS
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 24
	cone.rings = 1
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://resources/coast/beam.gdshader")
	for way: float in [1.0, -1.0] as Array[float]:
		var beam: MeshInstance3D = MeshInstance3D.new()
		beam.mesh = cone
		beam.material_override = material
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.rotation.x = -PI * 0.5 * way
		beam.position.z = BEAM_LENGTH * 0.5 * way
		_beams.add_child(beam)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not Engine.is_editor_hint():
		add_to_group(Daylight.NIGHT_GROUP)
	apply_night(Daylight.current != null and Daylight.current.is_night)


func apply_night(is_night: bool) -> void:
	_beams.visible = is_night
	set_process(is_night)


func _process(delta: float) -> void:
	_beams.rotate_y(TAU * PACE * delta)
