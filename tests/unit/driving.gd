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


func test_separate_records() -> void:
	var fast: LapRecording = _recording(50.0)
	RecordBook.save_record("essai", 1, "puce", fast)
	ArenaRecords.save_score("essai", "puce", 12.0)
	DrivingStyle.choice = DrivingStyle.Kind.SIMULATION
	check(RecordBook.load_record("essai", 1, "puce") == null, "record d'arcade en simulation")
	check(not is_finite(ArenaRecords.load_score("essai", "puce")), "score d'arcade en simulation")
	RecordBook.save_record("essai", 1, "puce", _recording(60.0))
	check(FileAccess.file_exists("user://records/essai_puce.lap"), "place des anciens records")
	DrivingStyle.choice = DrivingStyle.Kind.ARCADE
	equal(RecordBook.load_record("essai", 1, "puce").lap_time, 50.0, "record d'arcade gardé")
	equal(ArenaRecords.load_score("essai", "puce"), 12.0, "score d'arcade gardé")


func test_ghost_style() -> void:
	var data: Dictionary = GhostFile.decode(GhostFile.encode(_recording(50.0), "essai", 1, "puce"))
	equal(GhostFile.style_of(data), DrivingStyle.Kind.ARCADE, "conduite du fantôme")
	data.erase("style")
	var old: Dictionary = GhostFile.decode(var_to_bytes(data))
	equal(GhostFile.style_of(old), DrivingStyle.Kind.SIMULATION, "ancien fantôme")
	GhostFile.store(old)
	check(GhostFile.load_rival("essai", 1, "puce") == null, "fantôme de l'autre conduite")
	DrivingStyle.choice = DrivingStyle.Kind.SIMULATION
	check(GhostFile.load_rival("essai", 1, "puce") != null, "ancien fantôme perdu")
	DrivingStyle.choice = DrivingStyle.Kind.ARCADE
	for bad: Variant in [2, -1, "arcade", null]:
		data["style"] = bad
		check(GhostFile.decode(var_to_bytes(data)).is_empty(), "style %s accepté" % str(bad))


func _recording(time: float) -> LapRecording:
	var recording: LapRecording = LapRecording.new()
	recording.lap_time = time
	for i: int in 4:
		# Temps, distance, position, puis rotation.
		recording.samples.append_array([i, i * 10.0, 0.0, 0.0, i * 10.0, 0.0, 0.0, 0.0, 1.0])
	return recording
