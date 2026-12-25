@tool
class_name CityFurniture
extends RefCounted
## Mobilier des trottoirs. L'origine est au sol ; +Z regarde la rue.

enum Kind { HYDRANT, BIN, PHONE, PAPERS, BUS_STOP, PLANTER, FOOD_TRUCK, SIGN, BIKES, BILLBOARD }

const PAINT: SceneryModel.Finish = SceneryModel.Finish.PAINT
const TINTED: SceneryModel.Finish = SceneryModel.Finish.TINTED
const GLASS: SceneryModel.Finish = SceneryModel.Finish.GLASS
const NEON: SceneryModel.Finish = SceneryModel.Finish.NEON
const NIGHT_LAMP: SceneryModel.Finish = SceneryModel.Finish.NIGHT_LAMP
const STEEL: Color = Color(0.45, 0.47, 0.5)
const DARK: Color = Color(0.08, 0.08, 0.1)
const WHITE: Color = Color(0.95, 0.94, 0.92)
const LEAF: Color = Color(0.22, 0.42, 0.2)

static var _bulbs: ArrayMesh
static var _bulb_material: ShaderMaterial


static func item(kind: Kind) -> ArrayMesh:
	return CityBuildings.once(StringName("furniture%d" % kind), _assemble.bind(kind))


static func _assemble(model: SceneryModel, kind: Kind) -> void:
	match kind:
		Kind.HYDRANT:
			var red: Color = Color(0.85, 0.12, 0.1)
			model.tube(0.17, 0.17, 0.06, 10, Vector3(0.0, 0.03, 0.0), red.darkened(0.3))
			model.tube(0.12, 0.12, 0.5, 10, Vector3(0.0, 0.3, 0.0), red)
			model.ball(0.14, 0.2, 10, Vector3(0.0, 0.57, 0.0), red)
			model.box(Vector3(0.05, 0.07, 0.05), Vector3(0.0, 0.69, 0.0), Color(0.9, 0.75, 0.2))
			for turn: float in [0.0, PI * 0.5, -PI * 0.5] as Array[float]:
				model.tube(0.06, 0.06, 0.1, 8, Basis(Vector3.UP, turn) * Vector3(0.0, 0.42, 0.15), STEEL, PAINT,
						Vector3(PI * 0.5, turn, 0.0))
		Kind.BIN:
			model.tube(0.27, 0.3, 0.8, 12, Vector3(0.0, 0.42, 0.0), Color(0.15, 0.45, 0.45))
			for i: int in 8:
				var way: Vector3 = Vector3.BACK.rotated(Vector3.UP, TAU * i / 8.0)
				model.box(Vector3(0.05, 0.7, 0.05), way * 0.3 + Vector3.UP * 0.42, Color(0.1, 0.35, 0.35))
			model.tube(0.32, 0.32, 0.05, 12, Vector3(0.0, 0.84, 0.0), DARK)
			model.ball(0.25, 0.28, 10, Vector3(0.0, 0.9, 0.0), DARK)
			model.box(Vector3(0.16, 0.12, 0.12), Vector3(0.38, 0.06, 0.1), WHITE, PAINT, Vector3(0.0, 0.5, 0.3))
		Kind.PHONE:
			for x: float in [-0.45, 0.45] as Array[float]:
				for z: float in [-0.45, 0.45] as Array[float]:
					model.box(Vector3(0.07, 2.2, 0.07), Vector3(x, 1.1, z), STEEL)
				model.box(Vector3(0.03, 1.7, 0.85), Vector3(x, 1.2, 0.0), Color(0.3, 0.45, 0.5), GLASS)
			model.box(Vector3(0.85, 1.7, 0.03), Vector3(0.0, 1.2, -0.45), Color(0.3, 0.45, 0.5), GLASS)
			model.box(Vector3(1.0, 0.3, 1.0), Vector3(0.0, 2.3, 0.0), DARK)
			for turn: int in 4:
				var turned: Basis = Basis(Vector3.UP, turn * PI * 0.5)
				model.box(Vector3(0.8, 0.18, 0.02), turned * Vector3(0.0, 2.3, 0.51), Color(0.4, 0.8, 1.0), NIGHT_LAMP,
						Vector3(0.0, turn * PI * 0.5, 0.0))
			model.box(Vector3(0.3, 0.5, 0.14), Vector3(0.0, 1.3, -0.36), DARK)
			model.box(Vector3(0.07, 0.26, 0.08), Vector3(-0.1, 1.33, -0.26), Color(0.2, 0.2, 0.22))
			model.box(Vector3(0.12, 0.16, 0.02), Vector3(0.08, 1.33, -0.28), Color(0.7, 0.7, 0.72))
		Kind.PAPERS:
			# Distributeurs de journaux.
			for i: int in 3:
				var x: float = (i - 1) * 0.55
				var paint: Color = [Color(0.85, 0.15, 0.15), Color(0.15, 0.35, 0.75), Color(0.95, 0.75, 0.15)][i]
				model.box(Vector3(0.46, 0.62, 0.42), Vector3(x, 0.72, 0.0), paint)
				model.box(Vector3(0.36, 0.3, 0.02), Vector3(x, 0.8, 0.215), WHITE)
				model.box(Vector3(0.3, 0.05, 0.022), Vector3(x, 0.88, 0.22), DARK)
				model.box(Vector3(0.42, 0.12, 0.3), Vector3(x, 1.08, -0.04), paint.darkened(0.2))
				model.box(Vector3(0.12, 0.42, 0.12), Vector3(x, 0.21, 0.0), DARK)
		Kind.BUS_STOP:
			for x: float in [-1.7, 1.7] as Array[float]:
				model.box(Vector3(0.09, 2.5, 0.09), Vector3(x, 1.25, -0.6), STEEL)
				model.box(Vector3(0.09, 2.5, 0.09), Vector3(x, 1.25, 0.6), STEEL)
			model.box(Vector3(3.8, 0.12, 1.6), Vector3(0.0, 2.55, 0.0), Color(1.0, 0.45, 0.65))
			model.box(Vector3(3.3, 1.6, 0.04), Vector3(0.0, 1.35, -0.6), Color(0.35, 0.5, 0.55), GLASS)
			model.box(Vector3(2.6, 0.08, 0.42), Vector3(-0.2, 0.48, -0.32), Color(0.5, 0.33, 0.2))
			for x: float in [-1.3, 0.9] as Array[float]:
				model.box(Vector3(0.08, 0.46, 0.36), Vector3(x, 0.23, -0.32), DARK)
			model.box(Vector3(0.1, 1.7, 1.1), Vector3(1.7, 1.2, 0.0), DARK)
			for side: float in [0.06, -0.06] as Array[float]:
				model.box(Vector3(0.02, 1.5, 0.95), Vector3(1.7 + side, 1.2, 0.0), Color(0.5, 0.9, 1.0), NIGHT_LAMP)
			model.box(Vector3(0.06, 3.0, 0.06), Vector3(-2.3, 1.5, 0.5), STEEL)
			model.box(Vector3(0.5, 0.5, 0.04), Vector3(-2.3, 2.8, 0.5), Color(0.1, 0.4, 0.8))
		Kind.PLANTER:
			model.box(Vector3(1.7, 0.5, 0.7), Vector3(0.0, 0.25, 0.0), WHITE)
			model.box(Vector3(1.8, 0.08, 0.8), Vector3(0.0, 0.5, 0.0), Color(1.0, 0.7, 0.75))
			for i: int in 5:
				model.lump(0.26, 0.5, 6, Vector3(-0.64 + i * 0.32, 0.68, 0.06 * (i % 2)), LEAF, 0.2, PAINT)
				model.ball(0.09, 0.14, 5, Vector3(-0.6 + i * 0.3, 0.93, 0.12 - 0.2 * (i % 2)), Color.WHITE, TINTED)
		Kind.FOOD_TRUCK:
			# Comptoir vers la rue, auvent rayé.
			model.box(Vector3(5.4, 2.1, 2.1), Vector3(0.0, 1.55, 0.0), Color.WHITE, TINTED)
			model.box(Vector3(1.3, 1.5, 2.0), Vector3(3.3, 1.25, 0.0), Color.WHITE, TINTED)
			model.box(Vector3(0.05, 0.7, 1.7), Vector3(3.97, 1.6, 0.0), Color(0.1, 0.13, 0.18), GLASS)
			model.box(Vector3(5.5, 0.12, 2.2), Vector3(0.0, 2.65, 0.0), WHITE)
			model.box(Vector3(3.2, 0.95, 0.04), Vector3(-0.4, 1.85, 1.05), Color(1.0, 0.8, 0.45), NIGHT_LAMP)
			model.box(Vector3(3.4, 0.07, 0.5), Vector3(-0.4, 1.32, 1.25), STEEL)
			for i: int in 8:
				model.box(Vector3(0.43, 0.04, 1.1), Vector3(-1.9 + i * 0.43, 2.42, 1.5),
						WHITE if i % 2 == 0 else Color(1.0, 0.3, 0.5), PAINT, Vector3(0.3, 0.0, 0.0))
			for x: float in [-1.8, 2.9] as Array[float]:
				for side: float in [1.0, -1.0] as Array[float]:
					model.tube(0.38, 0.38, 0.25, 12, Vector3(x, 0.38, side * 0.95), DARK, PAINT, Vector3(PI * 0.5, 0.0, 0.0))
					model.tube(0.2, 0.2, 0.27, 8, Vector3(x, 0.38, side * 0.95), WHITE, PAINT, Vector3(PI * 0.5, 0.0, 0.0))
			# Cornet géant sur le toit.
			model.tube(0.0, 0.36, 1.0, 10, Vector3(-1.6, 3.2, 0.0), Color(0.88, 0.62, 0.32))
			model.ball(0.44, 0.8, 10, Vector3(-1.6, 3.9, 0.0), Color(1.0, 0.6, 0.75))
			model.box(Vector3(2.6, 0.1, 0.1), Vector3(0.6, 2.95, 0.9), Color(0.1, 0.88, 1.0), NEON)
		Kind.SIGN:
			# Panneau indicateur, au coin des rues.
			model.beam(Vector3.ZERO, Vector3(0.0, 3.1, 0.0), 0.08, STEEL)
			model.box(Vector3(1.3, 0.26, 0.04), Vector3(0.0, 3.0, 0.0), Color(0.05, 0.4, 0.3))
			model.box(Vector3(0.04, 0.26, 1.3), Vector3(0.0, 2.7, 0.0), Color(0.05, 0.4, 0.3))
			model.box(Vector3(0.95, 0.08, 0.05), Vector3(0.0, 3.0, 0.0), WHITE)
			model.box(Vector3(0.05, 0.08, 0.95), Vector3(0.0, 2.7, 0.0), WHITE)
		Kind.BIKES:
			for i: int in 3:
				var x: float = (i - 1) * 0.6
				var paint: Color = [Color(0.2, 0.75, 0.8), Color(1.0, 0.45, 0.6), Color(0.95, 0.85, 0.35)][i]
				for z: float in [0.52, -0.52] as Array[float]:
					model.tube(0.33, 0.33, 0.04, 14, Vector3(x, 0.33, z), DARK, PAINT, Vector3(0.0, 0.0, PI * 0.5))
					model.tube(0.27, 0.27, 0.05, 14, Vector3(x, 0.33, z), Color(0.7, 0.7, 0.72), PAINT, Vector3(0.0, 0.0, PI * 0.5))
				for edge: Array in [[0.33, -0.52, 0.45, 0.0], [0.45, 0.0, 0.85, -0.2], [0.33, -0.52, 0.85, -0.2],
						[0.45, 0.0, 0.88, 0.36], [0.82, -0.18, 0.88, 0.36], [0.33, 0.52, 1.0, 0.32]]:
					model.beam(Vector3(x, edge[0], edge[1]), Vector3(x, edge[2], edge[3]), 0.045, paint)
				model.box(Vector3(0.5, 0.04, 0.04), Vector3(x, 1.0, 0.32), DARK)
				model.box(Vector3(0.14, 0.06, 0.26), Vector3(x, 0.92, -0.22), DARK)
			model.beam(Vector3(-1.0, 0.7, 0.62), Vector3(1.0, 0.7, 0.62), 0.05, STEEL)
		Kind.BILLBOARD:
			# Affiche de vacances éclairée : soleil, mer et palmier.
			for x: float in [-3.0, 3.0] as Array[float]:
				model.box(Vector3(0.3, 5.2, 0.3), Vector3(x, 2.6, -0.2), STEEL)
			model.box(Vector3(9.4, 4.6, 0.3), Vector3(0.0, 6.4, -0.1), DARK)
			for i: int in 6:
				model.box(Vector3(9.0, 0.5, 0.04), Vector3(0.0, 8.2 - i * 0.5, 0.08),
						Color(0.45, 0.15, 0.6).lerp(Color(1.0, 0.5, 0.25), i / 5.0), NIGHT_LAMP if i % 2 == 0 else PAINT)
			model.box(Vector3(9.0, 1.3, 0.04), Vector3(0.0, 4.85, 0.08), Color(0.05, 0.4, 0.6), NIGHT_LAMP)
			model.tube(1.1, 1.1, 0.06, 20, Vector3(1.6, 5.9, 0.1), Color(1.0, 0.85, 0.35), NEON, Vector3(PI * 0.5, 0.0, 0.0))
			model.box(Vector3(2.6, 0.5, 0.08), Vector3(1.6, 5.2, 0.12), Color(0.05, 0.3, 0.5))
			model.beam(Vector3(-2.8, 4.3, 0.16), Vector3(-2.3, 7.0, 0.16), 0.16, DARK)
			for i: int in 7:
				var way: Vector3 = Vector3(cos(i * PI / 6.0), sin(i * PI / 6.0) * 0.7 - 0.15, 0.0) * 1.4
				model.beam(Vector3(-2.3, 7.0, 0.16), Vector3(-2.3, 7.0, 0.16) + way, 0.14, DARK)


## Feu tricolore à potence, au-dessus de la voie qui arrive.
static func traffic_light() -> ArrayMesh:
	return CityBuildings.once(&"traffic_light", func(model: SceneryModel) -> void:
		model.tube(0.2, 0.16, 0.5, 9, Vector3(0.0, 0.25, 0.0), DARK)
		model.beam(Vector3.ZERO, Vector3(0.0, 6.0, 0.0), 0.16, DARK)
		model.beam(Vector3(0.0, 5.8, 0.0), Vector3(-4.6, 6.1, 0.0), 0.12, DARK)
		for x: float in [0.0, -4.2] as Array[float]:
			var place: Vector3 = Vector3(x, 5.4 if x != 0.0 else 3.6, 0.12)
			model.box(Vector3(0.42, 1.2, 0.32), place, Color(0.95, 0.72, 0.1))
			for i: int in 3:
				model.box(Vector3(0.34, 0.03, 0.2), place + Vector3(0.0, 0.52 - i * 0.37, 0.24), DARK)
		model.box(Vector3(0.24, 0.34, 0.14), Vector3(0.16, 2.3, 0.0), DARK)
		model.box(Vector3(0.02, 0.2, 0.1), Vector3(0.29, 2.3, 0.0), Color(1.0, 0.4, 0.1), NEON))


## Ampoules du feu, à poser au même endroit. Leur matière suit l'horloge des feux.
static func traffic_bulbs() -> ArrayMesh:
	if not _bulbs:
		var model: SceneryModel = SceneryModel.new()
		for place: Vector3 in [Vector3(0.0, 3.6, 0.12), Vector3(-4.2, 5.4, 0.12)] as Array[Vector3]:
			for i: int in 3:
				model.tube(0.13, 0.13, 0.06, 10, place + Vector3(0.0, 0.37 - i * 0.37, 0.17),
						Color(i * 0.5, 0.0, 0.0), PAINT, Vector3(PI * 0.5, 0.0, 0.0))
		_bulbs = model.build(bulb_material())
	return _bulbs


static func bulb_material() -> ShaderMaterial:
	if not _bulb_material:
		_bulb_material = ShaderMaterial.new()
		_bulb_material.shader = preload("res://resources/city/signal.gdshader")
		_bulb_material.set_shader_parameter("green_time", CitySignals.GREEN_TIME)
		_bulb_material.set_shader_parameter("phase_time", CitySignals.PHASE_TIME)
		_bulb_material.set_shader_parameter("cycle", CitySignals.CYCLE)
	return _bulb_material
