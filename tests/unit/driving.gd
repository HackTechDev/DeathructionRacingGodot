extends "res://tests/test_case.gd"
## Styles de conduite et traits de vitesse.


func test_arcade_by_default() -> void:
	check(DrivingStyle.choice == DrivingStyle.Kind.ARCADE, "arcade par défaut")
	check(DrivingStyle.current.has_speed_effects, "effets de vitesse en arcade")
	check(DrivingStyle.NAMES.size() == DrivingStyle.Kind.size(), "un nom par style")


func test_switch() -> void:
	var specs: CarSpecs = Catalog.cars()[0]
	var arcade_angle: float = specs.steer_limit(40.0)
	DrivingStyle.choice = DrivingStyle.Kind.SIMULATION
	check(specs.steer_limit(40.0) < arcade_angle, "moins de braquage à haute vitesse")
	check(is_zero_approx(DrivingStyle.current.brake_assist), "pas d'aide au freinage")
	check(not DrivingStyle.current.has_speed_effects, "pas d'effets de vitesse")
	DrivingStyle.choice = DrivingStyle.Kind.ARCADE
	check(is_equal_approx(specs.steer_limit(40.0), arcade_angle), "retour à l'arcade")


func test_restore_bad_value() -> void:
	DrivingStyle.restore(99)
	check(DrivingStyle.choice == DrivingStyle.Kind.SIMULATION, "valeur trop grande ramenée")
	DrivingStyle.restore(-3)
	check(DrivingStyle.choice == DrivingStyle.Kind.ARCADE, "valeur négative ramenée")


func test_speed_lines_hide_in_pause() -> void:
	var lines: SpeedLines = SpeedLines.new()
	lines.intensity = 0.8
	check(lines.is_showing(), "traits à haute vitesse")
	lines.notification(Node.NOTIFICATION_PAUSED)
	check(not lines.is_showing(), "pas de traits en pause ni dans l'action replay")
	lines.free()
