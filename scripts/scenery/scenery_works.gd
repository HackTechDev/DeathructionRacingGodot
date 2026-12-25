@tool
class_name SceneryWorks
extends RefCounted
## Constructions détaillées, vues de près. Mêmes cotes que les modèles simples de SceneryKit.

const TINTED: SceneryModel.Finish = SceneryModel.Finish.TINTED
const LAMP: SceneryModel.Finish = SceneryModel.Finish.LAMP
const GLASS: SceneryModel.Finish = SceneryModel.Finish.GLASS
const SKIN: SceneryModel.Finish = SceneryModel.Finish.SKIN
const CONCRETE: Color = Color(0.55, 0.56, 0.6)
const STEEL: Color = Color(0.3, 0.31, 0.34)
const PALE_STEEL: Color = Color(0.7, 0.72, 0.75)
const WALL: Color = Color(0.8, 0.81, 0.84)
const DARK: Color = Color(0.12, 0.13, 0.16)
const GLOW: Color = Color(1.0, 0.96, 0.84)
const WINDOW: Color = Color(0.12, 0.18, 0.25)
const RED: Color = Color(0.72, 0.12, 0.1)
const YELLOW: Color = Color(0.92, 0.72, 0.1)
## Taille moyenne d'un immeuble, dont le modèle tient dans une boîte unité (m).
const BUILDING_SIZE: Vector3 = Vector3(24.0, 23.0, 19.0)

static var _known: Dictionary[StringName, ArrayMesh] = {}


static func grandstand() -> ArrayMesh:
	return _once(&"stand", func(model: SceneryModel) -> void:
		var width: float = SceneryKit.STAND_WIDTH
		var depth: float = SceneryKit.STAND_DEPTH
		var roof: float = SceneryKit.STAND_HEIGHT
		for row: int in SceneryKit.STAND_ROWS:
			_add_row(model, row)
		model.box(Vector3(width, roof, 0.2), Vector3(0.0, roof * 0.5, -depth + 0.1), CONCRETE)
		# Façade : bandeau à la couleur du toit, et garde-corps.
		model.box(Vector3(width, 0.36, 0.06), Vector3(0.0, 0.62, 0.03), Color.WHITE, TINTED)
		var rail: float = SceneryKit.FIRST_ROW_HEIGHT
		for i: int in 7:
			var x: float = lerpf(-width * 0.5 + 0.1, width * 0.5 - 0.1, i / 6.0)
			model.box(Vector3(0.05, 0.62, 0.05), Vector3(x, rail + 0.31, -0.04), PALE_STEEL)
		for height: float in [0.32, 0.62] as Array[float]:
			model.box(Vector3(width, 0.05, 0.05), Vector3(0.0, rail + height, -0.04), PALE_STEEL)
		# Toit nervuré, porté par quatre fermes.
		model.box(Vector3(width, 0.1, 5.4), Vector3(0.0, roof, -depth + 2.6), Color.WHITE, TINTED)
		model.box(Vector3(width, 0.34, 0.12), Vector3(0.0, roof - 0.06, -depth + 5.3),
				Color(0.85, 0.85, 0.85), TINTED)
		for i: int in 9:
			model.box(Vector3(0.1, 0.08, 5.3), Vector3((i - 4) * 1.4, roof + 0.09, -depth + 2.6),
					Color(0.8, 0.8, 0.8), TINTED)
		for i: int in 4:
			var x: float = lerpf(-width * 0.5 + 0.5, width * 0.5 - 0.5, i / 3.0)
			var back: Vector3 = Vector3(x, roof - 1.5, -depth + 0.25)
			var front: Vector3 = Vector3(x, roof - 0.12, -depth + 5.1)
			model.beam(back, front, 0.1, STEEL)
			model.beam(Vector3(x, roof - 0.12, -depth + 0.25), front, 0.1, STEEL)
			model.beam(Vector3(x, roof - 0.12, -depth + 1.9), Vector3(x, roof - 1.0, -depth + 1.9),
					0.07, STEEL)
			model.beam(Vector3(x, roof - 0.12, -depth + 1.9), Vector3(x, roof - 0.55, -depth + 3.5),
					0.07, STEEL)
			model.box(Vector3(0.3, roof, 0.18), Vector3(x, roof * 0.5, -depth - 0.05), CONCRETE)
		# Un drapeau par module.
		var pole: Vector3 = Vector3(width * 0.5 - 0.4, roof, -depth + 0.4)
		model.tube(0.04, 0.03, 2.2, 6, pole + Vector3.UP * 1.1, PALE_STEEL)
		for side: float in [1.0, -1.0] as Array[float]:
			model.face(pole + Vector3(0.0, 2.15, 0.0), pole + Vector3(0.0, 1.35, 0.0),
					pole + Vector3(-1.2, 1.7, 0.15), Vector3(0.0, 0.0, side), Color.WHITE, TINTED))


## Un gradin, son nez clair, et ses bancs coupés par deux allées.
static func _add_row(model: SceneryModel, row: int) -> void:
	var width: float = SceneryKit.STAND_WIDTH
	var height: float = SceneryKit.FIRST_ROW_HEIGHT + SceneryKit.ROW_RISE * row
	var middle: float = -SceneryKit.ROW_DEPTH * (row + 0.5)
	model.box(Vector3(width, height, SceneryKit.ROW_DEPTH), Vector3(0.0, height * 0.5, middle),
			CONCRETE)
	model.box(Vector3(width, 0.05, 0.08),
			Vector3(0.0, height - 0.01, middle + SceneryKit.ROW_DEPTH * 0.5), PALE_STEEL)
	for part: int in 3:
		var x: float = (part - 1) * 4.0
		model.box(Vector3(3.5, 0.07, 0.42), Vector3(x, height + 0.36, middle - 0.1),
				Color(0.2, 0.28, 0.45))
		model.box(Vector3(3.5, 0.36, 0.06), Vector3(x, height + 0.62, middle - 0.36),
				Color(0.24, 0.33, 0.52))


## Spectateur assis, tourné vers +Z.
static func spectator() -> ArrayMesh:
	if _known.has(&"spectator"):
		return _known[&"spectator"]
	var model: SceneryModel = SceneryModel.new()
	var cloth: Color = Color(0.16, 0.18, 0.25)
	model.box(Vector3(0.32, 0.4, 0.13), Vector3(0.0, 0.2, 0.3), cloth)
	model.box(Vector3(0.34, 0.14, 0.44), Vector3(0.0, 0.46, 0.13), cloth)
	model.box(Vector3(0.4, 0.5, 0.22), Vector3(0.0, 0.74, -0.06), Color.WHITE, TINTED)
	for side: float in [1.0, -1.0] as Array[float]:
		model.beam(Vector3(side * 0.24, 0.94, -0.05), Vector3(side * 0.26, 0.66, 0.12), 0.1,
				Color(0.88, 0.88, 0.88), TINTED)
		model.beam(Vector3(side * 0.26, 0.66, 0.12), Vector3(side * 0.12, 0.72, 0.32), 0.08,
				Color.WHITE, SKIN)
	model.ball(0.125, 0.28, 6, Vector3(0.0, 1.14, -0.04), Color.WHITE, SKIN)
	model.box(Vector3(0.25, 0.09, 0.25), Vector3(0.0, 1.25, -0.05), Color(0.6, 0.6, 0.6), TINTED)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://resources/scenery/person.gdshader")
	_known[&"spectator"] = model.build(material)
	return _known[&"spectator"]


## Garage ouvert : on y voit l'établi, la servante et les pneus.
static func garage(width: float) -> ArrayMesh:
	return _once(StringName("garage%.1f" % width), func(model: SceneryModel) -> void:
		var door: float = width * 0.62
		var side_width: float = (width - door) * 0.5
		for side: float in [1.0, -1.0] as Array[float]:
			var x: float = side * (door + side_width) * 0.5
			model.box(Vector3(side_width, 4.6, 7.0), Vector3(x, 2.3, -3.5), WALL)
			model.box(Vector3(0.22, 3.2, 0.12), Vector3(side * door * 0.5, 1.6, 0.05), YELLOW)
			model.box(Vector3(side_width - 0.8, 0.9, 0.06), Vector3(x, 2.4, 0.02), WINDOW, GLASS)
			model.box(Vector3(side_width - 0.6, 0.08, 0.12), Vector3(x, 1.9, 0.04), PALE_STEEL)
			model.box(Vector3(0.09, 4.4, 0.09), Vector3(side * (width * 0.5 - 0.12), 2.2, 0.06),
					STEEL)
			model.box(Vector3(side_width, 0.3, 0.05), Vector3(x, 0.15, 0.02), CONCRETE)
		model.box(Vector3(door, 1.4, 7.0), Vector3(0.0, 3.9, -3.5), WALL)
		# Rideau relevé, enseigne éclairée au-dessus.
		for i: int in 3:
			model.box(Vector3(door, 0.13, 0.08), Vector3(0.0, 3.12 - i * 0.15, -0.1 - i * 0.02),
					PALE_STEEL)
		model.box(Vector3(door * 0.7, 0.62, 0.08), Vector3(0.0, 3.9, 0.03), Color.WHITE, TINTED)
		model.box(Vector3(door * 0.7, 0.05, 0.2), Vector3(0.0, 4.28, 0.1), STEEL)
		_furnish(model, door)
		model.box(Vector3(width, 0.38, 8.0), Vector3(0.0, 4.8, -3.0), Color.WHITE, TINTED)
		model.box(Vector3(width, 0.12, 0.14), Vector3(0.0, 4.62, 0.94), PALE_STEEL)
		model.box(Vector3(1.6, 0.8, 1.3), Vector3(width * 0.22, 5.4, -4.0), PALE_STEEL)
		model.tube(0.45, 0.45, 0.06, 10, Vector3(width * 0.22, 5.83, -4.0), DARK))


## Intérieur du garage, profond de 5 m.
static func _furnish(model: SceneryModel, door: float) -> void:
	var back: float = -5.0
	model.box(Vector3(door, 3.2, 0.1), Vector3(0.0, 1.6, back - 0.05), Color(0.42, 0.44, 0.48))
	model.box(Vector3(door, 0.04, 5.0), Vector3(0.0, 0.02, back * 0.5), Color(0.3, 0.31, 0.33))
	model.box(Vector3(door * 0.6, 0.08, 0.3), Vector3(0.0, 3.05, -2.2), GLOW, LAMP)
	model.box(Vector3(2.6, 0.1, 0.8), Vector3(-door * 0.22, 0.95, back + 0.5), Color(0.5, 0.36, 0.2))
	for x: float in [-1.2, 1.2] as Array[float]:
		model.box(Vector3(0.1, 0.9, 0.7), Vector3(-door * 0.22 + x, 0.45, back + 0.5), STEEL)
	model.box(Vector3(2.4, 1.0, 0.05), Vector3(-door * 0.22, 1.85, back + 0.03), Color(0.2, 0.3, 0.5))
	for i: int in 6:
		model.box(Vector3(0.07, 0.35 + 0.08 * (i % 3), 0.05),
				Vector3(-door * 0.22 - 0.95 + i * 0.38, 1.85, back + 0.08), PALE_STEEL)
	# Servante à tiroirs, puis deux piles de pneus.
	model.box(Vector3(0.9, 1.0, 0.55), Vector3(door * 0.12, 0.58, back + 0.5), RED)
	for i: int in 4:
		model.box(Vector3(0.8, 0.03, 0.04), Vector3(door * 0.12, 0.32 + i * 0.21, back + 0.79),
				PALE_STEEL)
	for stack: int in 2:
		for i: int in 4 - stack:
			var place: Vector3 = Vector3(door * 0.31 + stack * 0.85, 0.16 + i * 0.27, back + 0.6)
			model.tube(0.38, 0.38, 0.24, 12, place, Color(0.06, 0.06, 0.065))
			model.tube(0.2, 0.2, 0.25, 8, place, PALE_STEEL)


## Panneau publicitaire, tourné vers +Z.
static func billboard() -> ArrayMesh:
	return _once(&"billboard", func(model: SceneryModel) -> void:
		model.box(Vector3(8.0, 2.4, 0.2), Vector3(0.0, 3.0, 0.0), Color.WHITE, TINTED)
		for side: float in [1.0, -1.0] as Array[float]:
			model.box(Vector3(8.24, 0.12, 0.3), Vector3(0.0, 3.0 + side * 1.24, 0.0), PALE_STEEL)
			model.box(Vector3(0.12, 2.6, 0.3), Vector3(side * 4.06, 3.0, 0.0), PALE_STEEL)
			var foot: Vector3 = Vector3(side * 2.6, 0.0, -0.25)
			model.box(Vector3(0.22, 4.2, 0.22), foot + Vector3.UP * 2.1, STEEL)
			model.box(Vector3(0.7, 0.24, 0.9), foot + Vector3(0.0, 0.12, -0.2), CONCRETE)
			model.beam(foot + Vector3(0.0, 0.2, -1.5), foot + Vector3.UP * 3.2, 0.13, STEEL)
			model.beam(Vector3(side * 2.6, 0.4, -0.25), Vector3(-side * 2.6, 1.7, -0.25), 0.07, STEEL)
		# Passerelle et projecteurs.
		model.box(Vector3(7.6, 0.06, 0.55), Vector3(0.0, 1.62, 0.36), STEEL)
		for i: int in 3:
			var x: float = (i - 1) * 2.6
			model.beam(Vector3(x, 4.25, 0.0), Vector3(x, 4.7, 0.95), 0.06, STEEL)
			model.box(Vector3(0.6, 0.16, 0.26), Vector3(x, 4.68, 0.98), DARK, SceneryModel.Finish.PAINT,
					Vector3(0.6, 0.0, 0.0))
			model.box(Vector3(0.5, 0.04, 0.18), Vector3(x, 4.6, 0.93), GLOW, LAMP,
					Vector3(0.6, 0.0, 0.0)))


## Mât d'éclairage, projecteurs vers +Z.
static func floodlight() -> ArrayMesh:
	return _once(&"floodlight", func(model: SceneryModel) -> void:
		model.box(Vector3(1.5, 0.5, 1.5), Vector3(0.0, 0.25, 0.0), CONCRETE)
		model.tube(0.36, 0.22, 16.0, 12, Vector3(0.0, 8.0, 0.0), STEEL)
		model.tube(0.5, 0.5, 0.12, 12, Vector3(0.0, 0.56, 0.0), PALE_STEEL)
		model.box(Vector3(0.7, 1.1, 0.35), Vector3(0.0, 1.4, 0.36), PALE_STEEL)
		for side: float in [0.18, -0.18] as Array[float]:
			model.box(Vector3(0.04, 12.6, 0.04), Vector3(side, 8.6, -0.44), PALE_STEEL)
		for i: int in 20:
			model.box(Vector3(0.36, 0.04, 0.04), Vector3(0.0, 2.6 + i * 0.62, -0.44), PALE_STEEL)
		# Plateforme de service et son garde-corps.
		model.box(Vector3(4.6, 0.08, 0.9), Vector3(0.0, 15.3, -0.35), STEEL)
		for i: int in 5:
			model.box(Vector3(0.05, 0.9, 0.05), Vector3((i - 2) * 1.12, 15.8, -0.78), PALE_STEEL)
		model.box(Vector3(4.6, 0.05, 0.05), Vector3(0.0, 16.25, -0.78), PALE_STEEL)
		for height: float in [15.65, 16.6, 17.55] as Array[float]:
			model.box(Vector3(4.4, 0.12, 0.12), Vector3(0.0, height, 0.0), STEEL)
		for i: int in 6:
			var place: Vector3 = Vector3((i % 3 - 1) * 1.35, 16.1 if i < 3 else 17.1, 0.12)
			model.box(Vector3(1.14, 0.84, 0.3), place, DARK)
			model.box(Vector3(1.0, 0.7, 0.06), place + Vector3(0.0, 0.0, 0.15), GLOW, LAMP)
			model.box(Vector3(1.2, 0.05, 0.4), place + Vector3(0.0, 0.45, 0.2), STEEL))


## Toit d'immeuble : acrotère, édicule, climatiseurs, citerne et antenne.
## Sans la façade, que dessine son propre shader. Dans une boîte unité posée au sol.
static func rooftop() -> ArrayMesh:
	return _once(&"rooftop", func(model: SceneryModel) -> void:
		var trim: Color = Color(0.82, 0.82, 0.82)
		for side: float in [1.0, -1.0] as Array[float]:
			_on_roof(model, Vector3(24.6, 1.1, 0.4), Vector3(0.0, 0.45, side * 9.4), trim, TINTED)
			_on_roof(model, Vector3(0.4, 1.1, 19.2), Vector3(side * 12.1, 0.45, 0.0), trim, TINTED)
			# Corniche à mi-corps et soubassement.
			_on_roof(model, Vector3(24.5, 0.3, 0.3), Vector3(0.0, -1.6, side * 9.55), trim, TINTED)
			_on_roof(model, Vector3(0.3, 0.3, 19.4), Vector3(side * 12.1, -1.6, 0.0), trim, TINTED)
		_on_roof(model, Vector3(5.0, 3.0, 4.4), Vector3(-5.5, 1.5, 2.0), Color(0.9, 0.9, 0.9), TINTED)
		_on_roof(model, Vector3(5.4, 0.3, 4.8), Vector3(-5.5, 3.1, 2.0), trim, TINTED)
		_on_roof(model, Vector3(1.1, 2.1, 0.1), Vector3(-5.5, 1.05, 4.25), DARK)
		for i: int in 3:
			_on_roof(model, Vector3(2.2, 1.2, 1.8), Vector3(1.5 + i * 3.1, 0.7, -5.0), PALE_STEEL)
			_on_roof(model, Vector3(1.5, 0.1, 1.2), Vector3(1.5 + i * 3.1, 1.35, -5.0), DARK)
		var scale: Vector3 = Vector3.ONE / BUILDING_SIZE
		var tank: CylinderMesh = CylinderMesh.new()
		tank.top_radius = 1.5
		tank.bottom_radius = 1.5
		tank.height = 2.6
		tank.radial_segments = 12
		tank.rings = 0
		model.add(tank.get_mesh_arrays(), Transform3D(Basis.from_scale(scale),
				Vector3(6.0, 2.3, 4.5) * scale + Vector3.UP), Color(0.5, 0.36, 0.24),
				SceneryModel.Finish.PAINT)
		_on_roof(model, Vector3(0.14, 6.0, 0.14), Vector3(-5.5, 6.2, 2.0), STEEL)
		for i: int in 3:
			_on_roof(model, Vector3(1.8 - i * 0.4, 0.09, 0.09), Vector3(-5.5, 7.2 + i * 0.8, 2.0), STEEL)
		_on_roof(model, Vector3(0.3, 0.3, 0.3), Vector3(-5.5, 9.3, 2.0), Color(1.0, 0.15, 0.1), LAMP))


## `size` et `place` : en mètres, depuis le milieu du toit d'un immeuble moyen.
static func _on_roof(
		model: SceneryModel, size: Vector3, place: Vector3, color: Color,
		finish: SceneryModel.Finish = SceneryModel.Finish.PAINT
) -> void:
	model.box(size / BUILDING_SIZE, place / BUILDING_SIZE + Vector3.UP, color, finish)


## Lampadaire à crosse, tourné vers +Z.
static func lamp_post(height: float, reach: float, glow: Color) -> ArrayMesh:
	return _once(&"lamp_post", func(model: SceneryModel) -> void:
		model.tube(0.24, 0.2, 0.7, 10, Vector3(0.0, 0.35, 0.0), DARK)
		model.tube(0.11, 0.07, height - 0.6, 10, Vector3(0.0, height * 0.5, 0.0), STEEL)
		model.box(Vector3(0.16, 0.4, 0.05), Vector3(0.0, 1.3, 0.1), PALE_STEEL)
		var last: Vector3 = Vector3(0.0, height - 0.9, 0.0)
		for i: int in 6:
			var angle: float = (i + 1) / 6.0 * PI * 0.5
			var next: Vector3 = Vector3(0.0, height - 0.9 + sin(angle) * 0.9,
					(1.0 - cos(angle)) * reach)
			model.beam(last, next, 0.1, STEEL)
			last = next
		model.box(Vector3(0.46, 0.14, 1.25), Vector3(0.0, height + 0.02, reach), DARK)
		model.box(Vector3(0.36, 0.06, 1.05), Vector3(0.0, height - 0.08, reach), glow,
				SceneryModel.Finish.NIGHT_LAMP))


static func _once(id: StringName, fill: Callable) -> ArrayMesh:
	if not _known.has(id):
		var model: SceneryModel = SceneryModel.new()
		fill.call(model)
		_known[id] = model.build()
	return _known[id]
