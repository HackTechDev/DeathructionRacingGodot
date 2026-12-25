@tool
class_name CoastVillage
extends RefCounted
## Constructions des villages et du rivage. L'origine est au sol, la façade vers +Z.

const PAINT: SceneryModel.Finish = SceneryModel.Finish.PAINT
const TINTED: SceneryModel.Finish = SceneryModel.Finish.TINTED
const NIGHT_LAMP: SceneryModel.Finish = SceneryModel.Finish.NIGHT_LAMP
const HOUSE_STYLES: int = 3
const TILES: Color = Color(0.78, 0.4, 0.26)
const WARM: Color = Color(1.0, 0.74, 0.36)
const WOOD: Color = Color(0.5, 0.36, 0.25)
const WHITE: Color = Color(0.95, 0.94, 0.9)
const SHUTTERS: PackedColorArray = [
	Color(0.24, 0.46, 0.66), Color(0.3, 0.5, 0.38), Color(0.62, 0.3, 0.24)]
## Largeur, hauteur des murs et profondeur de chaque modèle de maison (m).
const HOUSE_SIZES: PackedVector3Array = [
	Vector3(9.0, 6.2, 7.5), Vector3(7.0, 8.8, 7.0), Vector3(12.0, 4.0, 7.5)]

static var _known: Dictionary[StringName, ArrayMesh] = {}


## Maison crépie au toit de tuiles. Sa teinte est celle de l'exemplaire.
static func house(style: int, is_detailed: bool) -> ArrayMesh:
	return _once(StringName("house%d%s" % [style, is_detailed]), func(model: SceneryModel) -> void:
		var size: Vector3 = HOUSE_SIZES[style]
		# Le mur descend sous le sol : le terrain est en pente.
		model.box(size + Vector3.UP * 4.0, Vector3(0.0, size.y * 0.5 - 2.0, 0.0), Color.WHITE, TINTED)
		_gable_roof(model, size, 0.5, TILES, is_detailed)
		var columns: int = roundi(size.x / 2.6)
		for level: int in floori(size.y / 2.8):
			for column: int in columns:
				var x: float = (column + 0.5 - columns * 0.5) * 2.5
				var is_door: bool = level == 0 and column == columns / 2
				for front: float in [1.0, -1.0] as Array[float]:
					if not is_door or front < 0.0:
						_window(model, Vector3(x, 1.65 + level * 2.8, front * size.z * 0.5), front,
								SHUTTERS[style], is_detailed)
				if is_door:
					model.box(Vector3(1.1, 2.2, 0.1), Vector3(x, 1.1, size.z * 0.5 + 0.03),
							SHUTTERS[style].darkened(0.2))
		for side: float in [1.0, -1.0] as Array[float]:
			model.box(Vector3(0.08, 1.2, 0.9), Vector3(side * (size.x * 0.5 + 0.02), 1.7, 0.3), WARM,
					NIGHT_LAMP)
		if is_detailed:
			_trim(model, style, size))


static func _window(
		model: SceneryModel, place: Vector3, front: float, shutter: Color, is_detailed: bool
) -> void:
	model.box(Vector3(0.95, 1.3, 0.08), place, WARM, NIGHT_LAMP)
	if not is_detailed:
		return
	model.box(Vector3(1.15, 0.1, 0.22), place + Vector3(0.0, -0.72, front * 0.06), WHITE)
	model.box(Vector3(0.05, 1.3, 0.1), place + Vector3(0.0, 0.0, front * 0.02), WHITE)
	for side: float in [1.0, -1.0] as Array[float]:
		model.box(Vector3(0.5, 1.4, 0.07), place + Vector3(side * 0.76, 0.0, front * 0.06), shutter)


## Cheminée, génoise, et selon le modèle une pergola, un balcon ou une terrasse de café.
static func _trim(model: SceneryModel, style: int, size: Vector3) -> void:
	var front: float = size.z * 0.5
	model.box(Vector3(0.7, 1.7, 0.7), Vector3(size.x * 0.28, size.y + 1.7, -1.0), WHITE)
	model.box(Vector3(0.9, 0.16, 0.9), Vector3(size.x * 0.28, size.y + 2.6, -1.0), TILES)
	model.box(Vector3(size.x + 0.3, 0.22, size.z + 0.3), Vector3(0.0, size.y - 0.1, 0.0), WHITE)
	model.box(Vector3(1.7, 0.18, 1.0), Vector3(0.0, 0.05, front + 0.5), Color(0.72, 0.68, 0.6))
	if style == 1:
		model.box(Vector3(3.2, 0.14, 1.1), Vector3(0.0, 3.25, front + 0.55), WHITE)
		for i: int in 9:
			model.box(Vector3(0.05, 0.95, 0.05), Vector3((i - 4) * 0.38, 3.75, front + 1.05),
					Color(0.15, 0.15, 0.17))
		model.box(Vector3(3.2, 0.07, 0.07), Vector3(0.0, 4.23, front + 1.05), Color(0.15, 0.15, 0.17))
		return
	# Pergola en bois, couverte de fleurs.
	for x: float in [-2.6, 2.6] as Array[float]:
		model.box(Vector3(0.16, 2.6, 0.16), Vector3(x, 1.3, front + 2.4), WOOD)
	for i: int in 9:
		model.box(Vector3(0.1, 0.12, 2.8), Vector3((i - 4) * 0.68, 2.68, front + 1.3), WOOD)
	for i: int in 7:
		model.lump(0.55, 0.5, 6, Vector3((i - 3) * 0.85, 2.85, front + 1.9 + 0.3 * sin(i * 2.0)),
				Color(0.86, 0.24, 0.5) if i % 3 != 1 else Color(0.35, 0.5, 0.24), 0.25, PAINT)
	model.ball(0.14, 0.2, 8, Vector3(0.0, 2.35, front + 1.4), WARM, NIGHT_LAMP)


## Toit à deux pans, faîtage le long de X.
static func _gable_roof(
		model: SceneryModel, size: Vector3, overhang: float, color: Color, is_detailed: bool
) -> void:
	var rise: float = size.z * 0.27
	var half: Vector2 = Vector2(size.x * 0.5 + overhang, size.z * 0.5 + overhang)
	for way: float in [1.0, -1.0] as Array[float]:
		var ridge: Vector3 = Vector3(half.x, size.y + rise, 0.0)
		var eave: Vector3 = Vector3(half.x, size.y - 0.1, half.y * way)
		var stripes: int = 14 if is_detailed else 1
		for i: int in stripes:
			var from: float = lerpf(-1.0, 1.0, float(i) / stripes)
			var to: float = lerpf(-1.0, 1.0, (i + 1.0) / stripes)
			var a: Vector3 = ridge * Vector3(from, 1.0, 1.0)
			var b: Vector3 = ridge * Vector3(to, 1.0, 1.0)
			var c: Vector3 = eave * Vector3(from, 1.0, 1.0)
			var d: Vector3 = eave * Vector3(to, 1.0, 1.0)
			var out: Vector3 = Vector3(0.0, 1.0, way * 0.5)
			var shade: Color = color.darkened(0.1 * (i * 5 % 3))
			model.face(a, b, c, out, shade)
			model.face(b, d, c, out, shade)
			model.face(a, b, c, -out, color.darkened(0.5))
			model.face(b, d, c, -out, color.darkened(0.5))
	for side: float in [1.0, -1.0] as Array[float]:
		var x: float = side * size.x * 0.5
		model.face(Vector3(x, size.y + rise, 0.0), Vector3(x, size.y - 0.1, size.z * 0.5),
				Vector3(x, size.y - 0.1, -size.z * 0.5), Vector3(side, 0.0, 0.0), Color.WHITE, TINTED)


## Église à clocher.
static func church(is_detailed: bool) -> ArrayMesh:
	return _once(StringName("church%s" % is_detailed), func(model: SceneryModel) -> void:
		var stone: Color = Color(0.9, 0.84, 0.72)
		var nave: Vector3 = Vector3(9.0, 7.5, 16.0)
		model.box(nave + Vector3.UP * 4.0, Vector3(0.0, 1.75, -8.0), stone)
		for way: float in [1.0, -1.0] as Array[float]:
			model.box(Vector3(5.4, 0.25, 16.8), Vector3(way * 2.45, 8.55, -8.0), TILES, PAINT,
					Vector3(0.0, 0.0, -way * 0.42))
		model.face(Vector3(0.0, 9.6, 0.0), Vector3(4.5, 7.5, 0.0), Vector3(-4.5, 7.5, 0.0),
				Vector3.BACK, stone)
		var tower: Vector3 = Vector3(6.4, 0.0, -3.0)
		model.box(Vector3(4.0, 21.0, 4.0), tower + Vector3.UP * 6.5, stone)
		model.box(Vector3(4.5, 0.4, 4.5), tower + Vector3.UP * 12.4, WHITE)
		model.box(Vector3(4.5, 0.4, 4.5), tower + Vector3.UP * 17.0, WHITE)
		model.tube(3.1, 0.0, 4.2, 4, tower + Vector3.UP * 19.2, TILES, PAINT, Vector3(0.0, PI * 0.25, 0.0))
		for turn: int in 4:
			var out: Vector3 = Vector3.BACK.rotated(Vector3.UP, turn * PI * 0.5)
			model.box(Vector3(1.3, 2.8, 0.12), tower + Vector3.UP * 14.6 + out * 2.0, WARM, NIGHT_LAMP,
					Vector3(0.0, turn * PI * 0.5, 0.0))
		model.box(Vector3(2.0, 3.4, 0.14), Vector3(0.0, 1.7, 0.03), WOOD)
		model.tube(1.0, 1.0, 0.14, 16, Vector3(0.0, 5.8, 0.03), Color(1.0, 0.6, 0.4), NIGHT_LAMP,
				Vector3(PI * 0.5, 0.0, 0.0))
		if is_detailed:
			for side: float in [1.0, -1.0] as Array[float]:
				for i: int in 4:
					model.box(Vector3(0.14, 2.6, 0.9), Vector3(side * 4.5, 4.4, -2.6 - i * 3.6),
							Color(1.0, 0.62, 0.34), NIGHT_LAMP)
					model.box(Vector3(0.7, 6.5, 0.6), Vector3(side * 4.7, 3.0, -0.8 - i * 3.6), stone))


## Moulin à vent blanc, ailes vers +Z.
static func windmill() -> ArrayMesh:
	return _once(&"windmill", func(model: SceneryModel) -> void:
		model.tube(3.3, 2.6, 9.5, 18, Vector3(0.0, 3.2, 0.0), WHITE)
		model.tube(3.1, 0.0, 3.0, 18, Vector3(0.0, 9.4, 0.0), Color(0.45, 0.38, 0.34))
		model.box(Vector3(1.1, 2.1, 0.3), Vector3(0.0, 1.05, 3.1), SHUTTERS[0])
		model.box(Vector3(0.7, 0.8, 0.3), Vector3(0.0, 5.0, 2.8), WARM, NIGHT_LAMP)
		var hub: Vector3 = Vector3(0.0, 8.2, 3.5)
		model.tube(0.25, 0.25, 1.6, 8, hub + Vector3.FORWARD * 0.6, WOOD, PAINT, Vector3(PI * 0.5, 0.0, 0.0))
		for blade: int in 4:
			var way: Vector3 = Vector3.UP.rotated(Vector3.BACK, 0.4 + blade * PI * 0.5)
			var side: Vector3 = way.rotated(Vector3.BACK, PI * 0.5)
			model.beam(hub, hub + way * 6.4, 0.14, WOOD)
			model.beam(hub + way * 1.4 + side * 1.2, hub + way * 6.2 + side * 1.2, 0.08, WOOD)
			for i: int in 7:
				var rung: Vector3 = hub + way * (1.4 + i * 0.8)
				model.beam(rung, rung + side * 1.2, 0.07, WOOD)
			for face_side: Vector3 in [Vector3.BACK, Vector3.FORWARD] as Array[Vector3]:
				model.face(hub + way * 1.4, hub + way * 6.2, hub + way * 6.2 + side * 1.2, face_side, WHITE)
				model.face(hub + way * 1.4, hub + way * 6.2 + side * 1.2, hub + way * 1.4 + side * 1.2,
						face_side, WHITE))


## Tour du phare ; sa lanterne est à `Lighthouse.LAMP_HEIGHT`.
static func lighthouse() -> ArrayMesh:
	return _once(&"lighthouse", func(model: SceneryModel) -> void:
		var red: Color = Color(0.78, 0.16, 0.13)
		model.tube(4.6, 4.2, 5.0, 20, Vector3(0.0, -1.2, 0.0), Color(0.72, 0.66, 0.58))
		for i: int in 5:
			model.tube(lerpf(3.0, 1.9, i / 5.0), lerpf(3.0, 1.9, (i + 1) / 5.0), 3.6, 20,
					Vector3(0.0, 3.1 + i * 3.6, 0.0), WHITE if i % 2 == 0 else red)
			model.box(Vector3(0.6, 1.0, 0.3), Vector3(0.0, 3.4 + i * 3.6, lerpf(2.85, 1.85, i / 5.0)),
					WARM, NIGHT_LAMP)
		model.tube(2.8, 2.8, 0.4, 20, Vector3(0.0, 19.5, 0.0), Color(0.3, 0.3, 0.33))
		for i: int in 14:
			var way: Vector3 = Vector3(sin(TAU * i / 14), 0.0, cos(TAU * i / 14)) * 2.65
			model.box(Vector3(0.07, 1.1, 0.07), way + Vector3.UP * 20.2, Color(0.2, 0.2, 0.22))
		model.tube(1.35, 1.35, 2.2, 12, Vector3(0.0, 20.8, 0.0), Color(1.0, 0.92, 0.7), NIGHT_LAMP)
		model.tube(1.8, 0.0, 1.5, 16, Vector3(0.0, 22.6, 0.0), red)
		model.box(Vector3(9.0, 7.0, 6.0), Vector3(8.0, 0.6, 0.0), WHITE)
		_annex_roof(model, Vector3(8.0, 4.1, 0.0)))


static func _annex_roof(model: SceneryModel, place: Vector3) -> void:
	for way: float in [1.0, -1.0] as Array[float]:
		model.box(Vector3(9.8, 0.2, 3.6), place + Vector3(0.0, 0.65, way * 1.65), TILES, PAINT,
				Vector3(way * 0.4, 0.0, 0.0))
		for x: float in [-2.6, 0.0, 2.6] as Array[float]:
			model.box(Vector3(0.9, 1.2, 0.1), place + Vector3(x, -1.9, way * 3.0), WARM, NIGHT_LAMP)


## Parasol, sa serviette et son transat.
static func parasol() -> ArrayMesh:
	return _once(&"parasol", func(model: SceneryModel) -> void:
		model.beam(Vector3(0.0, -0.3, 0.0), Vector3(0.12, 2.3, 0.0), 0.06, WHITE)
		var top: Vector3 = Vector3(0.12, 2.5, 0.0)
		for i: int in 10:
			var a: Vector3 = top + Vector3(sin(TAU * i / 10), -0.32, cos(TAU * i / 10)) * Vector3(1.4, 1.6, 1.4)
			var b: Vector3 = top + Vector3(sin(TAU * (i + 1) / 10), -0.32, cos(TAU * (i + 1) / 10)) \
					* Vector3(1.4, 1.6, 1.4)
			var out: Vector3 = (a + b) * 0.5 - top
			out.y = 1.5
			for way: float in [1.0, -1.0] as Array[float]:
				model.face(top, a, b, out * way, Color.WHITE if way > 0.0 else Color(0.6, 0.6, 0.6),
						TINTED if i % 2 == 0 else PAINT)
		model.box(Vector3(0.8, 0.05, 1.9), Vector3(-1.0, 0.06, 0.1), Color.WHITE, TINTED)
		model.box(Vector3(0.7, 0.08, 1.3), Vector3(1.1, 0.35, 0.3), WHITE)
		model.box(Vector3(0.7, 0.08, 0.8), Vector3(1.1, 0.58, -0.65), WHITE, PAINT, Vector3(0.65, 0.0, 0.0))
		for x: float in [0.8, 1.4] as Array[float]:
			model.box(Vector3(0.05, 0.4, 1.5), Vector3(x, 0.15, 0.0), WOOD))


## Cabine de plage rayée.
static func beach_hut() -> ArrayMesh:
	return _once(&"beach_hut", func(model: SceneryModel) -> void:
		for i: int in 6:
			model.box(Vector3(0.4, 2.7, 2.2), Vector3((i - 2.5) * 0.4, 1.1, 0.0), Color.WHITE,
					TINTED if i % 2 == 0 else PAINT)
		for way: float in [1.0, -1.0] as Array[float]:
			model.box(Vector3(1.6, 0.1, 2.7), Vector3(way * 0.66, 2.75, 0.0), WHITE, PAINT,
					Vector3(0.0, 0.0, -way * 0.5))
		model.box(Vector3(0.85, 1.9, 0.08), Vector3(0.0, 1.05, 1.12), WHITE)
		model.box(Vector3(3.0, 0.2, 1.2), Vector3(0.0, -0.1, 1.6), WOOD))


## Voilier au mouillage, étrave vers +Z.
static func sailboat() -> ArrayMesh:
	return floating(&"sailboat", func(model: SceneryModel) -> void:
		hull(model, 7.5, 2.4, WHITE)
		model.box(Vector3(1.3, 0.5, 2.6), Vector3(0.0, 1.15, 0.2), WHITE)
		model.box(Vector3(1.34, 0.22, 1.9), Vector3(0.0, 1.2, 0.2), WARM, NIGHT_LAMP)
		var foot: Vector3 = Vector3(0.0, 0.9, 0.7)
		var top: Vector3 = Vector3(0.0, 10.6, 0.5)
		model.beam(foot, top, 0.11, Color(0.8, 0.8, 0.82))
		model.beam(foot + Vector3.UP * 0.9, Vector3(0.0, 1.8, -3.1), 0.09, Color(0.8, 0.8, 0.82))
		for way: float in [1.0, -1.0] as Array[float]:
			var out: Vector3 = Vector3(way, 0.0, 0.0)
			var belly: Vector3 = Vector3(0.45, 4.6, -1.0)
			model.face(Vector3(0.0, 2.0, 0.5), top, belly, out, WHITE)
			model.face(top, Vector3(0.0, 1.95, -3.0), belly, out, WHITE)
			model.face(Vector3(0.0, 1.95, -3.0), Vector3(0.0, 2.0, 0.5), belly, out, WHITE)
			model.face(Vector3(0.0, 1.1, 3.6), Vector3(0.0, 9.0, 0.7), Vector3(0.35, 1.9, 1.0), out,
					Color.WHITE, TINTED))


## Barque de pêche à cabine.
static func fishing_boat() -> ArrayMesh:
	return floating(&"fishing_boat", func(model: SceneryModel) -> void:
		hull(model, 5.6, 2.2, Color.WHITE, TINTED)
		model.box(Vector3(1.4, 1.5, 1.5), Vector3(0.0, 1.5, -0.7), WHITE)
		model.box(Vector3(1.7, 0.12, 1.9), Vector3(0.0, 2.3, -0.7), SHUTTERS[0])
		model.box(Vector3(1.44, 0.5, 1.2), Vector3(0.0, 1.8, -0.7), WARM, NIGHT_LAMP)
		model.beam(Vector3(0.0, 0.8, 0.9), Vector3(0.0, 3.6, 0.8), 0.08, WOOD)
		model.ball(0.12, 0.2, 6, Vector3(0.0, 3.65, 0.8), WARM, NIGHT_LAMP))


## Coque, étrave vers +Z.
static func hull(
		model: SceneryModel, length: float, width: float, color: Color,
		finish: SceneryModel.Finish = PAINT
) -> void:
	var stations: int = 6
	for i: int in stations:
		for side: float in [1.0, -1.0] as Array[float]:
			var a: Vector3 = _hull_edge(i, stations, length, width) * Vector3(side, 1.0, 1.0)
			var b: Vector3 = _hull_edge(i + 1, stations, length, width) * Vector3(side, 1.0, 1.0)
			var c: Vector3 = Vector3(a.x * 0.35, -0.5, a.z * 0.9)
			var d: Vector3 = Vector3(b.x * 0.35, -0.5, b.z * 0.9)
			var out: Vector3 = Vector3(side, -0.2, 0.3)
			model.face(a, b, c, out, color, finish)
			model.face(b, d, c, out, color, finish)
			model.face(a, b, Vector3(0.0, a.y - 0.1, a.z), Vector3.UP, WOOD.lightened(0.25))
			model.face(b, Vector3(0.0, b.y - 0.1, b.z), Vector3(0.0, a.y - 0.1, a.z), Vector3.UP,
					WOOD.lightened(0.25))
			if i == 0:
				model.face(a, c, Vector3(0.0, a.y - 0.1, a.z), Vector3.FORWARD, color, finish)
				model.face(c, Vector3(0.0, -0.5, c.z), Vector3(0.0, a.y - 0.1, a.z), Vector3.FORWARD,
						color, finish)


## Bord du pont, de la poupe à l'étrave.
static func _hull_edge(station: int, stations: int, length: float, width: float) -> Vector3:
	var part: float = float(station) / stations
	return Vector3(width * 0.5 * (1.0 - pow(part, 3.0)) * lerpf(0.8, 1.0, minf(part * 3.0, 1.0)),
			0.8 + 0.5 * part * part, (part - 0.5) * length)


## Ponton de bois, de l'origine vers +Z.
static func pier(length: float) -> ArrayMesh:
	return _once(&"pier", func(model: SceneryModel) -> void:
		for i: int in int(length / 0.5):
			model.box(Vector3(2.8, 0.1, 0.44), Vector3(0.0, 1.0, i * 0.5), WOOD.lightened(0.06 * (i * 3 % 4)))
		for i: int in int(length / 4.0) + 1:
			for side: float in [1.0, -1.0] as Array[float]:
				model.tube(0.13, 0.13, 5.0, 7, Vector3(side * 1.35, -0.7, i * 4.0), WOOD.darkened(0.2))
				if i % 2 == 1:
					model.ball(0.17, 0.26, 7, Vector3(side * 1.35, 1.95, i * 4.0), WARM, NIGHT_LAMP))


static func bench() -> ArrayMesh:
	return _once(&"bench", func(model: SceneryModel) -> void:
		for i: int in 3:
			model.box(Vector3(1.9, 0.06, 0.13), Vector3(0.0, 0.46, -0.16 + i * 0.16), WOOD)
			model.box(Vector3(1.9, 0.12, 0.05), Vector3(0.0, 0.62 + i * 0.17, 0.27 + i * 0.03), WOOD)
		for x: float in [-0.8, 0.8] as Array[float]:
			model.box(Vector3(0.09, 0.9, 0.45), Vector3(x, 0.22, 0.05), Color(0.2, 0.22, 0.24)))


static func _once(id: StringName, fill: Callable) -> ArrayMesh:
	if not _known.has(id):
		var model: SceneryModel = SceneryModel.new()
		fill.call(model)
		_known[id] = model.build()
	return _known[id]


## Un modèle qui se balance sur l'eau.
static func floating(id: StringName, fill: Callable) -> ArrayMesh:
	if not _known.has(id):
		var model: SceneryModel = SceneryModel.new()
		fill.call(model)
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = SceneryModel.SHADER
		material.set_shader_parameter("sway", 1.0)
		_known[id] = model.build(material)
	return _known[id]
