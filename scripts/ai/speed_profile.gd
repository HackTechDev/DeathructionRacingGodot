class_name SpeedProfile
extends RefCounted
## Vitesse maximale en chaque point : adhérence en virage, puis distance de freinage.

const TOP_SPEED: float = 100.0

var _speeds: PackedFloat32Array = []
var _spacing: float
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


## Courbures (1/m) régulièrement espacées de `spacing` mètres sur la boucle.
func _init(
		curvatures: PackedFloat32Array, spacing: float, specs: CarSpecs, profile: AIProfile
) -> void:
	_spacing = spacing
	# En virage, l'essieu le moins adhérent fixe la limite.
	var grip: float = minf(specs.front_grip, specs.rear_grip) * CarWheel.weather_grip()
	var downforce: float = specs.downforce_coefficient / specs.mass
	for curvature: float in curvatures:
		_speeds.append(_corner_speed(absf(curvature), grip * profile.cornering_usage, downforce))
	# À rebours, deux tours pour que le freinage traverse la ligne de départ.
	var deceleration: float = grip * profile.braking_usage * _gravity
	var count: int = _speeds.size()
	for i: int in range(count * 2 - 1, -1, -1):
		var next: float = _speeds[(i + 1) % count]
		var allowed: float = sqrt(next * next + 2.0 * deceleration * spacing)
		_speeds[i % count] = minf(_speeds[i % count], allowed)


func speed_at(offset: float) -> float:
	var count: int = _speeds.size()
	var index: float = fposmod(offset / _spacing, count)
	var first: int = int(index) % count
	return lerpf(_speeds[first], _speeds[(first + 1) % count], index - floorf(index))


## v²·courbure = adhérence × (gravité + appui·v²), résolu en v.
func _corner_speed(curvature: float, grip: float, downforce: float) -> float:
	var demand: float = curvature - grip * downforce
	if demand <= 0.0:
		return TOP_SPEED
	return minf(sqrt(grip * _gravity / demand), TOP_SPEED)
