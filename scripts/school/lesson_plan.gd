class_name LessonPlan
extends RefCounted
## Programme de l'école de conduite, dans l'ordre.


static func create() -> Array[Lesson]:
	return [_braking(), _dodging(), _slalom(), _cornering(), _drifting()]


static func _braking() -> Lesson:
	var lesson: BrakingLesson = BrakingLesson.new()
	lesson.title = "Le freinage"
	lesson.instructions = "Accélérez à fond, puis freinez dès la ligne jaune.\nArrêtez-vous dans la case verte."
	lesson.start = _at(0.0, -62.0)
	return lesson


static func _dodging() -> Lesson:
	var lesson: BrakingLesson = BrakingLesson.new()
	lesson.title = "L'ABS"
	lesson.instructions = "Freinez à fond ET braquez : l'ABS garde la voiture dirigeable.\nContournez les cônes et arrêtez-vous dans la case verte."
	lesson.start = _at(0.0, -62.0)
	lesson.entry_speed = 65.0
	lesson.line_z = 0.0
	lesson.barrier_z = 22.0
	lesson.box = Rect2(2.6, 20.0, 8.0, 22.0)
	return lesson


static func _slalom() -> Lesson:
	var lesson: GateLesson = GateLesson.new()
	lesson.title = "Le slalom"
	lesson.instructions = "Passez entre les cônes, porte après porte.\nRegardez loin et braquez tôt."
	lesson.start = _at(0.0, -66.0)
	for i: int in 7:
		lesson.gates.append(_at(2.2 if i % 2 == 0 else -2.2, -46.0 + i * 18.0))
	lesson.gate_width = 6.0
	lesson.time_limit = 15.0
	return lesson


static func _cornering() -> Lesson:
	var lesson: GateLesson = GateLesson.new()
	lesson.title = "La trajectoire"
	lesson.instructions = "Entrez large, frôlez l'intérieur, ressortez large.\nFreinez avant le virage et accélérez à la corde."
	lesson.start = _at(-22.0, -66.0)
	# Extérieur, corde puis extérieur d'un virage à gauche.
	lesson.gates.append(_at(-22.0, -20.0))
	lesson.gates.append(_at(-11.0, 14.0, 45.0))
	lesson.gates.append(_at(23.0, 25.0, 90.0))
	lesson.gate_width = 6.5
	lesson.time_limit = 12.0
	lesson.exit_speed = 50.0
	return lesson


static func _drifting() -> Lesson:
	var lesson: DriftLesson = DriftLesson.new()
	lesson.title = "Le dérapage"
	lesson.instructions = "Lancez-vous, braquez et tirez le frein à main.\nPuis contre-braquez en gardant un filet de gaz."
	lesson.start = _at(0.0, -60.0)
	return lesson


## Place au sol, tournée de `angle` degrés vers la gauche depuis +Z.
static func _at(x: float, z: float, angle: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(angle)), Vector3(x, 0.0, z))
