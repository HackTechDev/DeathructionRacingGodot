class_name Tachometer
extends Control
## Compte-tours circulaire, dessiné. Le texte est porté par le HUD.

const START_ANGLE: float = deg_to_rad(135.0)
const SWEEP: float = deg_to_rad(270.0)
const THICKNESS: float = 12.0
const TRACK_COLOR: Color = Color(1.0, 1.0, 1.0, 0.15)
const RPM_COLOR: Color = Color(0.95, 0.95, 0.95)
const RED_COLOR: Color = Color(0.95, 0.2, 0.15)

var max_rpm: float = 7000.0
var red_rpm: float = 6500.0
var rpm: float = 0.0: set = _set_rpm


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - THICKNESS
	_draw_range(center, radius, 0.0, red_rpm, TRACK_COLOR)
	_draw_range(center, radius, red_rpm, max_rpm, Color(RED_COLOR, 0.45))
	if rpm > 0.0:
		_draw_range(center, radius, 0.0, rpm, RED_COLOR if rpm >= red_rpm else RPM_COLOR)
	for thousands: int in range(0, floori(max_rpm / 1000.0) + 1):
		var direction: Vector2 = Vector2.from_angle(_angle(thousands * 1000.0))
		var inner: float = radius - THICKNESS * 0.5 - 4.0
		draw_line(center + direction * (inner - 7.0), center + direction * inner,
				Color(1.0, 1.0, 1.0, 0.7), 2.0, true)


func _draw_range(center: Vector2, radius: float, from: float, to: float, color: Color) -> void:
	draw_arc(center, radius, _angle(from), _angle(to), 48, color, THICKNESS, true)


func _angle(value: float) -> float:
	return START_ANGLE + SWEEP * clampf(value / max_rpm, 0.0, 1.0)


func _set_rpm(value: float) -> void:
	rpm = value
	queue_redraw()
