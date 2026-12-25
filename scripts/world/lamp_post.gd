class_name LampPost
extends Node3D
## Lampadaire tourné vers +Z. Sa lumière s'éteint au loin, pour ménager l'ordinateur.

const HEIGHT: float = 7.5
const REACH: float = 4.5
const COLOR: Color = Color(1.0, 0.82, 0.55)
const LIGHT_RANGE: float = 26.0
const FADE_DISTANCE: float = 90.0


func _ready() -> void:
	var post: MeshInstance3D = MeshInstance3D.new()
	post.mesh = SceneryWorks.lamp_post(HEIGHT, REACH, COLOR)
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(post)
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
