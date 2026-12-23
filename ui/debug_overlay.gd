class_name DebugOverlay
extends CanvasLayer
## Télémétrie de la voiture, affichée ou masquée avec F3.

const WHEEL_NAMES: Array[String] = ["AvG", "AvD", "ArG", "ArD"]

@export var car: Car

@onready var _label: Label = $Panel/Margin/Label


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		visible = not visible


func _process(_delta: float) -> void:
	if visible and car:
		_label.text = _build_text()


func _build_text() -> String:
	var drivetrain: Drivetrain = car.drivetrain
	var gear: String = "R" if drivetrain.gear == Drivetrain.REVERSE else str(drivetrain.gear)
	var lines: PackedStringArray = [
		"%3d km/h   rapport %s   %4d tr/min" % [
			roundi(absf(car.forward_speed) * 3.6), gear, roundi(drivetrain.rpm)],
		"Force moteur  %6d N" % roundi(drivetrain.drive_force),
		"Braquage      %6.1f °" % rad_to_deg(car.steering),
		"ABS (F1) %s   Antipatinage (F2) %s" % [
			_on_off(car.abs_enabled), _on_off(car.traction_control_enabled)],
		"",
		"Roue  charge  adhér.  demande  glisse  surface",
	]
	for i: int in car.wheels.size():
		var wheel: CarWheel = car.wheels[i]
		var sliding: bool = wheel.grip_demand > 1.0 or wheel.get_skidinfo() < 0.95
		lines.append("%s  %5d N   %.2f   %4d %%   %-6s  %s" % [
			WHEEL_NAMES[i], roundi(wheel.load_force), wheel.grip,
			roundi(wheel.grip_demand * 100.0), "OUI" if sliding else "-",
			wheel.surface.display_name if wheel.surface else "-"])
	return "\n".join(lines)


func _on_off(enabled: bool) -> String:
	return "oui" if enabled else "non"
