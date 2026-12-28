class_name SpeedLines
extends CanvasLayer
## Traits qui filent vers les bords de l'écran à haute vitesse. Sous l'affichage de la course.

const SHADER_CODE: String = "shader_type canvas_item;
uniform float intensity = 0.0;
// Nombre de rayons sur un tour d'écran.
const float RAYS = 90.0;
float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float radius = length(p);
	float turn = atan(p.y, p.x) / TAU * RAYS;
	float ray = floor(turn);
	float seed = hash(ray);
	float cycle = TIME * (1.2 + seed) + seed * 7.0;
	// Un trait sur deux, tiré au sort à chaque passage.
	float shown = step(0.5, hash(ray + floor(cycle) * 31.0));
	float head = 0.25 + fract(cycle) * 0.6;
	float streak = smoothstep(head - 0.18, head, radius) * (1.0 - step(head, radius));
	float thin = smoothstep(0.6, 1.0, 1.0 - abs(fract(turn) - 0.5) * 2.0);
	float edge = smoothstep(0.3, 0.6, radius);
	COLOR = vec4(vec3(1.0), streak * thin * edge * shown * intensity * 0.35);
}
"

## De 0 (invisibles) à 1.
var intensity: float = 0.0:
	set(value):
		intensity = value
		_rect.visible = value > 0.01
		_material.set_shader_parameter("intensity", value)

var _material: ShaderMaterial = ShaderMaterial.new()
var _rect: ColorRect = ColorRect.new()


func _init() -> void:
	# Au-dessus de la 3D, sous l'affichage de la course.
	layer = -1
	var shader: Shader = Shader.new()
	shader.code = SHADER_CODE
	_material.shader = shader
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	add_child(_rect)


## En pause, la caméra ne règle plus les traits : ils resteraient devant l'action replay.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_rect.hide()


func is_showing() -> bool:
	return _rect.visible
