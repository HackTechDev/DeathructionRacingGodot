@tool
class_name CityBuildings
extends RefCounted
## Hôtels Art déco, immeubles et tours. L'origine est au sol, la façade vers +Z ; les
## fenêtres sont dessinées par `city.gdshader`.

const PAINT: SceneryModel.Finish = SceneryModel.Finish.PAINT
const TINTED: SceneryModel.Finish = SceneryModel.Finish.TINTED
const NIGHT_LAMP: SceneryModel.Finish = SceneryModel.Finish.NIGHT_LAMP
const CURTAIN: SceneryModel.Finish = SceneryModel.Finish.CURTAIN
const ROOMS: SceneryModel.Finish = SceneryModel.Finish.ROOMS
const NEON: SceneryModel.Finish = SceneryModel.Finish.NEON
const BLINK: SceneryModel.Finish = SceneryModel.Finish.BLINK

const PINK: Color = Color(1.0, 0.16, 0.58)
const CYAN: Color = Color(0.1, 0.88, 1.0)
const AMBER: Color = Color(1.0, 0.52, 0.14)
const VIOLET: Color = Color(0.62, 0.26, 1.0)
const RED: Color = Color(1.0, 0.08, 0.1)
const WARM: Color = Color(1.0, 0.74, 0.42)
const WHITE: Color = Color(0.95, 0.94, 0.92)
const STEEL: Color = Color(0.4, 0.42, 0.47)

## Hôtels : largeur, hauteur et profondeur (m), puis néon de chacun.
const HOTEL_SIZES: PackedVector3Array = [
	Vector3(20.0, 10.6, 14.0), Vector3(16.0, 14.0, 14.0), Vector3(23.0, 10.6, 14.0),
	Vector3(18.0, 17.4, 14.0)]
const HOTEL_NEONS: PackedColorArray = [PINK, CYAN, AMBER, VIOLET]
## Place de l'enseigne verticale, à gauche de la façade (m).
const SIGN_SIDES: PackedFloat32Array = [0.0, -6.6, 0.0, 5.0]
const SIGN_DEPTH: float = 1.0
## Tours : emprise au sol et hauteur dessinée (m).
const TOWER_SIZES: PackedVector3Array = [
	Vector3(27.0, 100.0, 22.0), Vector3(30.0, 125.0, 30.0), Vector3(27.0, 90.0, 27.0),
	Vector3(31.0, 118.0, 20.0), Vector3(42.0, 63.0, 13.0)]
const TOWER_NEONS: PackedColorArray = [CYAN, PINK, VIOLET, CYAN, RED]

static var _known: Dictionary[StringName, ArrayMesh] = {}
static var _material: ShaderMaterial


static func hotel(style: int, is_detailed: bool) -> ArrayMesh:
	return once(StringName("hotel%d%s" % [style, is_detailed]), func(model: SceneryModel) -> void:
		var size: Vector3 = HOTEL_SIZES[style]
		var neon: Color = HOTEL_NEONS[style]
		var front: float = size.z * 0.5
		model.box(size, Vector3(0.0, size.y * 0.5, 0.0), neon, ROOMS)
		if style == 2:
			# Angles arrondis, comme la proue d'un paquebot.
			for side: float in [1.0, -1.0] as Array[float]:
				model.tube(3.0, 3.0, size.y, 14, Vector3(side * (size.x * 0.5 - 0.4), size.y * 0.5, front - 2.6),
						neon, ROOMS)
		# Hall vitré, sous un auvent cerné de néon.
		model.box(Vector3(size.x * 0.8, 2.5, 0.12), Vector3(0.0, 1.65, front + 0.05), WARM, NIGHT_LAMP)
		model.box(Vector3(size.x + 0.6, 0.35, 2.8), Vector3(0.0, 3.55, front + 1.2), WHITE)
		model.box(Vector3(size.x + 0.7, 0.1, 0.1), Vector3(0.0, 3.8, front + 2.65), neon, NEON)
		model.box(Vector3(size.x + 0.5, 0.7, size.z + 0.5), Vector3(0.0, size.y + 0.2, 0.0), WHITE)
		model.box(Vector3(size.x + 0.6, 0.12, 0.12), Vector3(0.0, size.y + 0.25, front + 0.32), neon, NEON)
		# Le fronton porte l'enseigne.
		var x: float = SIGN_SIDES[style]
		model.box(Vector3(2.4, size.y, SIGN_DEPTH), Vector3(x, size.y * 0.5 + 4.0, front + 0.35), WHITE)
		for side: float in [1.0, -1.0] as Array[float]:
			model.box(Vector3(0.12, size.y - 0.6, 0.12), Vector3(x + side * 1.12, size.y * 0.5 + 4.0,
					front + 0.35 + SIGN_DEPTH * 0.5), neon, NEON)
		if is_detailed:
			_dress_hotel(model, style, size, neon))


static func _dress_hotel(model: SceneryModel, style: int, size: Vector3, neon: Color) -> void:
	var front: float = size.z * 0.5
	# « Sourcils » de béton au-dessus de chaque rang de fenêtres.
	for level: int in range(2, roundi(size.y / 3.4) + 1):
		model.box(Vector3(size.x + 0.5, 0.16, 0.8), Vector3(0.0, level * 3.4 - 0.35, front + 0.3), WHITE)
		if style % 2 == 0:
			model.box(Vector3(size.x + 0.4, 0.06, 0.06), Vector3(0.0, level * 3.4 - 0.46, front + 0.6),
					neon, NEON)
	for i: int in 5:
		var x: float = (i - 2) * size.x * 0.22
		model.tube(0.16, 0.16, 3.4, 8, Vector3(x, 1.7, front + 2.3), WHITE)
	model.box(Vector3(size.x, 0.24, 4.4), Vector3(0.0, 0.1, front + 2.0), Color(0.86, 0.72, 0.66))
	for i: int in 3:
		model.box(Vector3(0.16, size.y * 0.55, 0.12), Vector3((i - 1) * 0.5 + SIGN_SIDES[style],
				size.y + 1.0, front - 0.3), neon.lightened(0.6))
	# Tables de la terrasse.
	for i: int in 4:
		var place: Vector3 = Vector3((i - 1.5) * size.x * 0.22, 0.0, front + 3.3)
		model.tube(0.5, 0.5, 0.06, 8, place + Vector3.UP * 0.95, WHITE)
		model.beam(place, place + Vector3.UP * 0.95, 0.07, STEEL)
		model.ball(0.09, 0.16, 5, place + Vector3.UP * 1.08, WARM, NIGHT_LAMP)
		for side: float in [0.75, -0.75] as Array[float]:
			model.box(Vector3(0.42, 0.5, 0.42), place + Vector3(side, 0.45, 0.0), neon.lightened(0.35))
	if style == 3:
		for i: int in 3:
			model.box(Vector3(size.x * (0.66 - 0.18 * i), 1.3, 7.0 - i * 1.6),
					Vector3(0.0, size.y + 1.1 + i * 1.3, -1.0), WHITE)
	model.box(Vector3(2.4, 1.4, 2.0), Vector3(size.x * 0.3, size.y + 1.0, -3.0), STEEL)


## Immeuble à balcons, derrière les hôtels.
static func condo(is_detailed: bool) -> ArrayMesh:
	return once(StringName("condo%s" % is_detailed), func(model: SceneryModel) -> void:
		var size: Vector3 = Vector3(24.0, 34.0, 15.0)
		model.box(size, Vector3(0.0, size.y * 0.5, 0.0), VIOLET.darkened(0.6), ROOMS)
		model.box(Vector3(8.0, 3.0, 6.0), Vector3(2.0, size.y + 1.5, 0.0), WHITE)
		model.box(Vector3(size.x + 0.4, 0.5, size.z + 0.4), Vector3(0.0, size.y, 0.0), WHITE)
		# Rez-de-chaussée : boutiques sur les quatre côtés.
		model.box(Vector3(size.x + 0.5, 4.0, size.z + 0.5), Vector3(0.0, 2.0, 0.0), WHITE.darkened(0.25))
		model.box(Vector3(size.x * 0.92, 2.5, size.z + 0.7), Vector3(0.0, 1.6, 0.0), WARM, NIGHT_LAMP)
		model.box(Vector3(size.x + 0.7, 2.5, size.z * 0.86), Vector3(0.0, 1.6, 0.0), Color(0.6, 0.85, 1.0), NIGHT_LAMP)
		_band(model, Vector2(size.x + 0.6, size.z + 0.6), 3.8, PINK)
		if not is_detailed:
			return
		_dress_shops(model, size)
		for level: int in range(1, 10):
			for front: float in [1.0, -1.0] as Array[float]:
				for side: float in [1.0, -1.0] as Array[float]:
					var place: Vector3 = Vector3(side * 6.0, level * 3.4, front * (size.z * 0.5 + 0.6))
					model.box(Vector3(9.4, 0.16, 1.3), place, WHITE)
					model.box(Vector3(9.4, 0.75, 0.06), place + Vector3(0.0, 0.5, front * 0.62),
							Color(0.5, 0.66, 0.7), SceneryModel.Finish.GLASS))


## Vitrines séparées, auvents, enseignes, portes, et machines sur le toit.
static func _dress_shops(model: SceneryModel, size: Vector3) -> void:
	var cloths: PackedColorArray = [Color(0.95, 0.35, 0.5), Color(0.2, 0.7, 0.72), Color(1.0, 0.75, 0.3)]
	var neons: PackedColorArray = [CYAN, AMBER, PINK, VIOLET]
	for turn: int in 4:
		var turned: Basis = Basis(Vector3.UP, turn * PI * 0.5)
		var width: float = size.x if turn % 2 == 0 else size.z
		var front: float = (size.z if turn % 2 == 0 else size.x) * 0.5 + 0.35
		var shops: int = roundi(width / 6.0)
		for i: int in shops:
			var x: float = (i + 0.5) * width / shops - width * 0.5
			var lean: Vector3 = Vector3(0.35, turn * PI * 0.5, 0.0)
			model.box(Vector3(4.6, 0.08, 1.5), turned * Vector3(x, 3.05, front + 0.65),
					cloths[(i + turn) % cloths.size()], PAINT, lean)
			model.box(Vector3(0.35, 2.8, 0.2), turned * Vector3(x - width / shops * 0.5, 1.6, front + 0.06), WHITE, PAINT,
					Vector3(0.0, turn * PI * 0.5, 0.0))
			model.box(Vector3(1.0, 2.2, 0.08), turned * Vector3(x + 1.2, 1.1, front + 0.04), Color(0.2, 0.16, 0.2), PAINT,
					Vector3(0.0, turn * PI * 0.5, 0.0))
			model.box(Vector3(2.2, 0.12, 0.1), turned * Vector3(x - 0.4, 3.45, front + 0.1), neons[(i + turn) % neons.size()],
					NEON, Vector3(0.0, turn * PI * 0.5, 0.0))
	for i: int in 3:
		model.box(Vector3(1.6, 1.1, 1.4), Vector3(-8.0 + i * 2.6, size.y + 0.8, 4.0), STEEL)
	model.tube(1.3, 1.3, 2.4, 10, Vector3(8.0, size.y + 2.6, -3.5), Color(0.5, 0.38, 0.28))
	model.tube(1.4, 0.0, 0.9, 10, Vector3(8.0, size.y + 4.2, -3.5), STEEL)


static func tower(style: int, is_detailed: bool) -> ArrayMesh:
	return once(StringName("tower%d%s" % [style, is_detailed]), func(model: SceneryModel) -> void:
		var size: Vector3 = TOWER_SIZES[style]
		var neon: Color = TOWER_NEONS[style]
		var steel: Color = Color(0.5, 0.52, 0.58)
		match style:
			0:
				_block(model, size, Vector3.ZERO, steel)
				for i: int in 3:
					_band(model, Vector2(size.x, size.z), size.y - 0.6 - i * 2.4, neon)
				model.box(Vector3(12.0, 5.0, 10.0), Vector3(0.0, size.y + 2.5, 0.0), STEEL)
			1:
				_block(model, Vector3(30.0, 62.0, 30.0), Vector3.ZERO, steel)
				_block(model, Vector3(23.0, 34.0, 23.0), Vector3.UP * 62.0, steel)
				_block(model, Vector3(15.0, 21.0, 15.0), Vector3.UP * 96.0, steel)
				_band(model, Vector2(30.0, 30.0), 61.6, neon)
				_band(model, Vector2(23.0, 23.0), 95.6, neon)
				_band(model, Vector2(15.0, 15.0), 116.6, neon)
				model.tube(1.0, 0.0, 22.0, 6, Vector3(0.0, 128.0, 0.0), STEEL)
				model.ball(0.8, 1.6, 6, Vector3(0.0, 139.0, 0.0), RED, BLINK)
			2:
				model.tube(13.5, 13.5, size.y, 16, Vector3(0.0, size.y * 0.5, 0.0), steel, CURTAIN)
				for i: int in 4:
					model.tube(13.8, 13.8, 0.5, 16, Vector3(0.0, size.y - i * 3.6, 0.0), neon, NEON)
				model.tube(9.0, 7.0, 6.0, 16, Vector3(0.0, size.y + 3.0, 0.0), STEEL)
			3:
				_block(model, Vector3(13.0, size.y, 20.0), Vector3(-9.0, 0.0, 0.0), steel)
				_block(model, Vector3(13.0, size.y - 20.0, 20.0), Vector3(9.0, 0.0, 0.0), steel)
				_block(model, Vector3(8.0, 60.0, 12.0), Vector3.ZERO, WARM)
				for side: float in [1.0, -1.0] as Array[float]:
					var height: float = size.y if side < 0.0 else size.y - 20.0
					for x: float in [2.6, 15.4] as Array[float]:
						model.box(Vector3(0.35, height, 0.35), Vector3(side * x, height * 0.5, 10.1), neon, NEON)
				model.ball(0.8, 1.6, 6, Vector3(-9.0, size.y + 3.0, 0.0), RED, BLINK)
				model.beam(Vector3(-9.0, size.y, 0.0), Vector3(-9.0, size.y + 3.0, 0.0), 0.3, STEEL)
			_:
				_pierced(model, size)
		# Rez-de-chaussée : boutiques et marquise.
		model.box(Vector3(size.x + 1.0, 5.2, size.z + 1.0), Vector3(0.0, 2.6, 0.0), WHITE.darkened(0.35))
		model.box(Vector3(size.x * 0.9, 3.0, size.z + 1.2), Vector3(0.0, 1.9, 0.0), WARM, NIGHT_LAMP)
		_band(model, Vector2(size.x + 1.0, size.z + 1.0), 4.7, neon)
		if is_detailed:
			_dress_tower(model, size, neon))


## L'immeuble percé d'un patio, avec son escalier rouge et son palmier.
static func _pierced(model: SceneryModel, size: Vector3) -> void:
	var frame: Color = Color(0.25, 0.4, 0.75)
	var hole: Rect2 = Rect2(2.0, 30.0, 11.0, 13.0)
	_block(model, Vector3(size.x, hole.position.y, size.z), Vector3.ZERO, frame)
	_block(model, Vector3(size.x, size.y - hole.end.y, size.z), Vector3.UP * hole.end.y, frame)
	var left: float = hole.position.x + size.x * 0.5
	_block(model, Vector3(left, hole.size.y, size.z),
			Vector3(hole.position.x - left * 0.5, hole.position.y, 0.0), frame)
	var right: float = size.x * 0.5 - hole.end.x
	_block(model, Vector3(right, hole.size.y, size.z),
			Vector3(hole.end.x + right * 0.5, hole.position.y, 0.0), frame)
	model.box(Vector3(hole.size.x, 0.4, size.z), Vector3(hole.get_center().x, hole.position.y, 0.0), AMBER,
			NIGHT_LAMP)
	for i: int in 10:
		model.box(Vector3(1.0, 0.25, 3.0), Vector3(hole.position.x + 1.0 + i * 0.95,
				hole.position.y + 1.0 + i * 1.1, 0.0), RED)
	model.beam(Vector3(5.0, 30.0, 3.0), Vector3(5.6, 36.0, 3.0), 0.4, Color(0.56, 0.46, 0.35))
	for i: int in 7:
		var way: Vector3 = Vector3(sin(TAU * i / 7), 0.15, cos(TAU * i / 7)) * 2.4
		model.beam(Vector3(5.6, 36.0, 3.0), Vector3(5.6, 36.0, 3.0) + way, 0.4, Color(0.3, 0.5, 0.2))
	for level: int in 5:
		model.box(Vector3(6.0, 1.2, 1.6), Vector3(-14.0, 14.0 + level * 7.2, size.z * 0.5 + 0.8),
				Color(0.98, 0.76, 0.1))


static func _dress_tower(model: SceneryModel, size: Vector3, neon: Color) -> void:
	var front: float = size.z * 0.5 + 0.5
	model.box(Vector3(size.x * 0.5, 0.3, 3.2), Vector3(0.0, 4.0, front + 1.5), WHITE)
	model.box(Vector3(size.x * 0.5, 0.1, 0.1), Vector3(0.0, 4.2, front + 3.1), neon, NEON)
	# Enseigne en drapeau et vitrines séparées.
	model.box(Vector3(0.3, 4.2, 1.5), Vector3(size.x * 0.42, 7.6, front + 0.9), Color(0.12, 0.12, 0.16))
	for side: float in [1.0, -1.0] as Array[float]:
		model.box(Vector3(0.08, 3.8, 1.2), Vector3(size.x * 0.42 + side * 0.18, 7.6, front + 0.9), neon, BLINK)
	for i: int in 7:
		model.box(Vector3(0.5, 5.0, 0.5), Vector3((i - 3) * size.x * 0.15, 2.5, front + 0.1), WHITE.darkened(0.2))


static func _block(model: SceneryModel, size: Vector3, foot: Vector3, frame: Color) -> void:
	model.box(size, foot + Vector3.UP * size.y * 0.5, frame, CURTAIN)


## Ruban de néon qui fait le tour d'un bâtiment.
static func _band(model: SceneryModel, plan: Vector2, height: float, neon: Color) -> void:
	for side: float in [1.0, -1.0] as Array[float]:
		model.box(Vector3(plan.x + 0.4, 0.45, 0.2), Vector3(0.0, height, side * plan.y * 0.5), neon, NEON)
		model.box(Vector3(0.2, 0.45, plan.y + 0.4), Vector3(side * plan.x * 0.5, height, 0.0), neon, NEON)


## Villa blanche de la marina, piscine devant.
static func villa() -> ArrayMesh:
	return once(&"villa", func(model: SceneryModel) -> void:
		model.box(Vector3(17.0, 3.6, 10.0), Vector3(0.0, 1.8, -4.0), WHITE)
		model.box(Vector3(11.0, 3.4, 8.0), Vector3(-2.0, 5.3, -4.5), WHITE)
		model.box(Vector3(18.6, 0.35, 12.0), Vector3(0.0, 3.7, -3.6), WHITE.darkened(0.08))
		model.box(Vector3(12.6, 0.35, 10.0), Vector3(-2.0, 7.1, -4.0), WHITE.darkened(0.08))
		model.box(Vector3(12.0, 2.5, 0.1), Vector3(-1.0, 1.6, 1.05), WARM, NIGHT_LAMP)
		model.box(Vector3(9.0, 2.2, 0.1), Vector3(-2.0, 5.3, -0.45), WARM, NIGHT_LAMP)
		for x: float in [-8.0, -2.5, 3.0, 8.0] as Array[float]:
			model.tube(0.14, 0.14, 3.5, 8, Vector3(x, 1.8, 2.0), WHITE)
		model.box(Vector3(10.0, 0.16, 4.6), Vector3(0.0, 0.06, 6.0), WHITE)
		model.box(Vector3(9.0, 0.06, 3.6), Vector3(0.0, 0.14, 6.0), Color(0.2, 0.85, 0.9), NIGHT_LAMP)
		for i: int in 3:
			model.box(Vector3(0.7, 0.2, 1.8), Vector3(6.0 + i * 1.1, 0.4, 6.0), PINK.lightened(0.4)))


static func once(id: StringName, fill: Callable) -> ArrayMesh:
	if not _known.has(id):
		var model: SceneryModel = SceneryModel.new()
		fill.call(model)
		_known[id] = model.build(material())
	return _known[id]


static func material() -> ShaderMaterial:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://resources/city/city.gdshader")
	return _material
