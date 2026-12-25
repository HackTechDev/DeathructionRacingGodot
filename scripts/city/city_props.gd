@tool
class_name CityProps
extends RefCounted
## Petits objets de la ville : rues transversales, voitures garées, yachts, postes de secours,
## passants. L'origine est au sol.

const TINTED: SceneryModel.Finish = SceneryModel.Finish.TINTED
const NIGHT_LAMP: SceneryModel.Finish = SceneryModel.Finish.NIGHT_LAMP
const GLASS: SceneryModel.Finish = SceneryModel.Finish.GLASS
const NEON: SceneryModel.Finish = SceneryModel.Finish.NEON
const WHITE: Color = Color(0.95, 0.94, 0.92)
const DARK: Color = Color(0.08, 0.08, 0.1)
const WOOD: Color = Color(0.55, 0.4, 0.28)
const STREET_WIDTH: float = 9.0
const STREET_LENGTH: float = 150.0

static var _walker: ArrayMesh


## Rue transversale, qui part de l'origine vers -Z.
static func street() -> ArrayMesh:
	return CityBuildings.once(&"street", func(model: SceneryModel) -> void:
		model.box(Vector3(STREET_WIDTH, 0.1, STREET_LENGTH), Vector3(0.0, 0.01, -STREET_LENGTH * 0.5),
				Color(0.17, 0.17, 0.2), GLASS)
		for i: int in int(STREET_LENGTH / 7.0):
			model.box(Vector3(0.16, 0.02, 3.0), Vector3(0.0, 0.07, -8.0 - i * 7.0), WHITE)
		for i: int in 8:
			model.box(Vector3(0.55, 0.02, 3.0), Vector3((i - 3.5) * 1.1, 0.07, -2.2), WHITE)
		for i: int in 4:
			for side: float in [1.0, -1.0] as Array[float]:
				var foot: Vector3 = Vector3(side * (STREET_WIDTH * 0.5 + 0.8), 0.0, -12.0 - i * 34.0)
				model.beam(foot, foot + Vector3.UP * 6.5, 0.14, DARK)
				model.beam(foot + Vector3.UP * 6.5, foot + Vector3(-side * 1.8, 6.7, 0.0), 0.1, DARK)
				model.box(Vector3(0.8, 0.14, 0.4), foot + Vector3(-side * 1.9, 6.6, 0.0),
						Color(1.0, 0.8, 0.5), NIGHT_LAMP)
		# Feu tricolore au coin.
		model.beam(Vector3(5.4, 0.0, -0.6), Vector3(5.4, 3.6, -0.6), 0.14, DARK)
		model.box(Vector3(0.36, 1.0, 0.3), Vector3(5.4, 4.0, -0.6), DARK)
		model.ball(0.12, 0.24, 6, Vector3(5.4, 3.7, -0.42), Color(0.1, 1.0, 0.4), NEON))


## Voiture garée, capot vers +Z.
static func parked_car() -> ArrayMesh:
	return CityBuildings.once(&"parked_car", func(model: SceneryModel) -> void:
		model.box(Vector3(1.8, 0.55, 4.6), Vector3(0.0, 0.62, 0.0), Color.WHITE, TINTED)
		model.box(Vector3(1.5, 0.44, 2.2), Vector3(0.0, 1.1, -0.3), Color(0.1, 0.12, 0.16), GLASS)
		model.box(Vector3(1.44, 0.08, 1.7), Vector3(0.0, 1.35, -0.3), Color.WHITE, TINTED)
		model.box(Vector3(1.84, 0.12, 4.7), Vector3(0.0, 0.42, 0.0), Color(0.6, 0.6, 0.64))
		for side: float in [1.0, -1.0] as Array[float]:
			for z: float in [1.45, -1.45] as Array[float]:
				model.tube(0.33, 0.33, 0.24, 10, Vector3(side * 0.82, 0.33, z), DARK,
						SceneryModel.Finish.PAINT, Vector3(0.0, 0.0, PI * 0.5))
				model.tube(0.17, 0.17, 0.26, 8, Vector3(side * 0.82, 0.33, z), Color(0.75, 0.75, 0.78),
						SceneryModel.Finish.PAINT, Vector3(0.0, 0.0, PI * 0.5))
			model.box(Vector3(0.36, 0.14, 0.05), Vector3(side * 0.62, 0.7, 2.31), WHITE)
			model.box(Vector3(0.4, 0.14, 0.05), Vector3(side * 0.62, 0.7, -2.31), Color(0.6, 0.05, 0.05)))


## Yacht à deux ponts, étrave vers +Z.
static func yacht() -> ArrayMesh:
	return CoastVillage.floating(&"yacht", func(model: SceneryModel) -> void:
		CoastVillage.hull(model, 21.0, 5.6, WHITE)
		model.box(Vector3(4.0, 1.7, 9.0), Vector3(0.0, 1.9, -2.6), WHITE)
		model.box(Vector3(4.06, 0.6, 8.0), Vector3(0.0, 2.1, -2.4), Color(1.0, 0.76, 0.45), NIGHT_LAMP)
		model.box(Vector3(4.6, 0.16, 11.0), Vector3(0.0, 2.8, -3.0), WHITE)
		model.box(Vector3(3.2, 1.4, 5.0), Vector3(0.0, 3.5, -2.6), WHITE)
		model.box(Vector3(3.26, 0.55, 4.4), Vector3(0.0, 3.65, -2.4), Color(1.0, 0.76, 0.45), NIGHT_LAMP)
		model.box(Vector3(3.8, 0.14, 6.4), Vector3(0.0, 4.25, -2.8), WHITE)
		model.beam(Vector3(0.0, 4.2, -3.6), Vector3(0.0, 6.4, -4.2), 0.18, WHITE)
		model.box(Vector3(5.0, 0.1, 0.1), Vector3(0.0, 0.62, -9.9), Color(0.1, 0.6, 1.0), NIGHT_LAMP))


## Hors-bord effilé et son sillage ; étrave vers +Z.
static func speedboat() -> ArrayMesh:
	return CityBuildings.once(&"speedboat", func(model: SceneryModel) -> void:
		CoastVillage.hull(model, 10.5, 2.3, WHITE)
		model.box(Vector3(1.5, 0.5, 2.0), Vector3(0.0, 1.1, -1.6), Color(0.1, 0.12, 0.16), GLASS)
		model.box(Vector3(2.0, 0.12, 9.0), Vector3(0.0, 0.62, -0.8), CityBuildings.CYAN)
		model.ball(0.12, 0.24, 6, Vector3(0.0, 1.5, 0.6), Color.WHITE, NIGHT_LAMP)
		for side: float in [1.0, -1.0] as Array[float]:
			model.face(Vector3(0.0, 0.1, 1.0), Vector3(side * 0.7, 0.1, -4.0), Vector3(side * 5.0, 0.08, -30.0),
					Vector3.UP, Color(0.85, 0.92, 0.95)))


## Poste de secours coloré, sur pilotis, face à la mer (+Z).
static func lifeguard_hut() -> ArrayMesh:
	return CityBuildings.once(&"lifeguard", func(model: SceneryModel) -> void:
		for x: float in [-1.4, 1.4] as Array[float]:
			for z: float in [-1.4, 1.4] as Array[float]:
				model.box(Vector3(0.18, 2.4, 0.18), Vector3(x, 0.8, z), WOOD)
		model.box(Vector3(4.2, 0.16, 4.6), Vector3(0.0, 2.0, 0.4), WOOD.lightened(0.2))
		model.box(Vector3(2.8, 2.2, 2.6), Vector3(0.0, 3.1, -0.4), Color.WHITE, TINTED)
		model.box(Vector3(2.0, 1.0, 0.08), Vector3(0.0, 3.4, 0.93), Color(1.0, 0.85, 0.6), NIGHT_LAMP)
		model.box(Vector3(3.8, 0.16, 3.8), Vector3(0.0, 4.35, -0.2), CityBuildings.PINK.lightened(0.3),
				SceneryModel.Finish.PAINT, Vector3(0.12, 0.0, 0.0))
		model.box(Vector3(1.0, 0.12, 3.4), Vector3(1.4, 1.0, 3.6), WOOD, SceneryModel.Finish.PAINT,
				Vector3(0.6, 0.0, 0.0))
		for x: float in [-2.0, 2.0] as Array[float]:
			model.box(Vector3(0.06, 0.8, 4.6), Vector3(x, 2.5, 0.4), WHITE)
		model.beam(Vector3(-1.6, 4.3, 0.0), Vector3(-1.6, 6.6, 0.0), 0.07, WHITE)
		model.box(Vector3(0.04, 0.6, 0.9), Vector3(-1.6, 6.2, 0.5), Color(1.0, 0.85, 0.1)))


## Passant ; marche tout seul dans son shader.
static func walker() -> ArrayMesh:
	if _walker:
		return _walker
	var model: SceneryModel = SceneryModel.new()
	for side: float in [1.0, -1.0] as Array[float]:
		model.beam(Vector3(side * 0.1, 0.88, 0.0), Vector3(side * 0.1, 0.45, 0.02), 0.15, Color(0.85, 0.83, 0.78))
		model.beam(Vector3(side * 0.1, 0.45, 0.02), Vector3(side * 0.1, 0.02, 0.0), 0.11, Color.WHITE,
				SceneryModel.Finish.SKIN)
		model.beam(Vector3(side * 0.25, 1.4, 0.0), Vector3(side * 0.3, 0.88, 0.04), 0.09, Color.WHITE,
				SceneryModel.Finish.SKIN)
	model.box(Vector3(0.42, 0.6, 0.22), Vector3(0.0, 1.17, 0.0), Color.WHITE, TINTED)
	model.ball(0.12, 0.28, 7, Vector3(0.0, 1.63, 0.0), Color.WHITE, SceneryModel.Finish.SKIN)
	model.ball(0.135, 0.2, 7, Vector3(0.0, 1.71, -0.02), Color(0.2, 0.13, 0.08))
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://resources/city/walker.gdshader")
	_walker = model.build(material)
	return _walker
