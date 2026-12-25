@tool
class_name CityCars
extends RefCounted
## Voitures garées des années 80. Roues au sol, capot vers +Z, couleur de l'exemplaire.

enum Kind { SEDAN, CONVERTIBLE, COUPE, WAGON, TAXI, VAN, SCOOTER, BUS, POLICE }

const TINTED: SceneryModel.Finish = SceneryModel.Finish.TINTED
const PAINT: SceneryModel.Finish = SceneryModel.Finish.PAINT
const GLASS: SceneryModel.Finish = SceneryModel.Finish.GLASS
const CHROME: Color = Color(0.78, 0.78, 0.82)
const DARK: Color = Color(0.07, 0.07, 0.09)
const PANE: Color = Color(0.1, 0.13, 0.18)
const LEATHER: Color = Color(0.75, 0.62, 0.48)
const WOOD: Color = Color(0.5, 0.33, 0.2)
## Encombrement, pour les chocs : largeur, hauteur et longueur (m).
const SIZES: PackedVector3Array = [
	Vector3(1.85, 1.4, 4.8), Vector3(1.85, 1.0, 4.7), Vector3(1.85, 1.15, 4.4), Vector3(1.85, 1.5, 4.9),
	Vector3(1.85, 1.6, 4.8), Vector3(1.95, 2.1, 4.9), Vector3(0.7, 1.1, 1.8),
	Vector3(2.35, 2.95, 8.8), Vector3(1.85, 1.4, 4.8)]
## Modèles qu'on trouve garés ; le bus et la police, eux, roulent toujours.
const PARKED_COUNT: int = 7
## Voitures qui prêtent leur mécanique, et empattement du modèle (m).
const CHASSIS: PackedStringArray = ["titan", "titan", "sprint", "titan", "titan", "cargo", "puce", "colosse", "intercepteur"]
const WHEELBASES: PackedFloat32Array = [2.84, 2.76, 2.7, 2.9, 2.84, 3.0, 1.2, 4.6, 2.84]


static func parked(kind: Kind) -> ArrayMesh:
	return CityBuildings.once(StringName("parked%d" % kind), _assemble.bind(kind, true))


## Le même sans ses roues, pour une voiture qui roule. Phares et feux s'allument la nuit.
static func driven(kind: Kind) -> ArrayMesh:
	return CityBuildings.once(StringName("driven%d" % kind), _assemble.bind(kind, false))


## Voiture qui roule sous cette carrosserie.
static func specs(kind: Kind) -> CarSpecs:
	var result: CarSpecs = (load("res://resources/cars/%s.tres" % CHASSIS[kind]) as CarSpecs).duplicate()
	result.wheelbase = WHEELBASES[kind]
	result.track_width = SIZES[kind].x - 0.2
	result.wheel_radius = 0.45 if kind == Kind.BUS else 0.34
	result.has_wing = false
	result.body_scale = Vector3(SIZES[kind].x / 1.8, clampf(SIZES[kind].y / 1.35, 0.85, 1.9), SIZES[kind].z / 4.5)
	result.set_meta(&"city_kind", kind)
	return result


static func _assemble(model: SceneryModel, kind: Kind, has_wheels: bool) -> void:
	match kind:
		Kind.SEDAN, Kind.TAXI, Kind.POLICE:
			var is_taxi: bool = kind == Kind.TAXI
			var paint: Color = Color(1.0, 0.78, 0.1) if is_taxi else Color.WHITE
			var finish: SceneryModel.Finish = PAINT if is_taxi else TINTED
			_body(model, [Vector2(2.35, 0.3), Vector2(2.38, 0.62), Vector2(2.25, 0.8), Vector2(0.95, 0.9),
					Vector2(-1.35, 0.92), Vector2(-2.3, 0.84), Vector2(-2.38, 0.6), Vector2(-2.35, 0.3)], paint, finish)
			_cabin(model, Vector2(0.95, 0.4), Vector2(-1.4, -0.95), 0.9, 1.4, paint, finish)
			_trim(model, 2.38, 1.42, has_wheels)
			if kind == Kind.POLICE:
				# Portes blanches sur caisse noire ; le gyrophare s'ajoute en poursuite.
				for side: float in [1.0, -1.0] as Array[float]:
					model.box(Vector3(0.014, 0.42, 1.9), Vector3(side * 0.925, 0.66, -0.15), CityProps.WHITE)
					model.box(Vector3(0.018, 0.12, 0.5), Vector3(side * 0.926, 0.7, 0.2), Color(0.1, 0.2, 0.6))
				model.box(Vector3(1.1, 0.05, 0.3), Vector3(0.0, 1.43, -0.3), DARK)
			if is_taxi:
				model.box(Vector3(0.7, 0.2, 0.26), Vector3(0.0, 1.52, -0.25), Color(1.0, 0.95, 0.75),
						SceneryModel.Finish.NIGHT_LAMP)
				for side: float in [1.0, -1.0] as Array[float]:
					for i: int in 4:
						model.box(Vector3(0.012, 0.07, 0.11), Vector3(side * 0.925, 0.72 + 0.07 * (i % 2), -1.2 + i * 0.75), DARK)
		Kind.CONVERTIBLE:
			_body(model, [Vector2(2.3, 0.28), Vector2(2.35, 0.55), Vector2(2.2, 0.76), Vector2(0.8, 0.86),
					Vector2(-1.4, 0.88), Vector2(-2.25, 0.8), Vector2(-2.32, 0.55), Vector2(-2.3, 0.28)], Color.WHITE, TINTED)
			# Habitacle ouvert, sièges, volant et capote repliée.
			model.box(Vector3(1.45, 0.03, 1.75), Vector3(0.0, 0.89, -0.25), DARK)
			for x: float in [-0.36, 0.36] as Array[float]:
				model.box(Vector3(0.5, 0.42, 0.14), Vector3(x, 1.03, -0.4), LEATHER, PAINT, Vector3(-0.2, 0.0, 0.0))
				model.box(Vector3(0.26, 0.15, 0.1), Vector3(x, 1.3, -0.46), LEATHER)
			model.box(Vector3(1.2, 0.3, 0.14), Vector3(0.0, 0.98, -0.95), LEATHER)
			model.tube(0.18, 0.18, 0.03, 12, Vector3(0.36, 1.05, 0.25), DARK, PAINT, Vector3(1.2, 0.0, 0.0))
			model.box(Vector3(1.5, 0.12, 0.35), Vector3(0.0, 0.95, -1.2), WOOD.darkened(0.3))
			model.box(Vector3(1.4, 0.4, 0.03), Vector3(0.0, 1.05, 0.72), PANE, GLASS, Vector3(-0.6, 0.0, 0.0))
			model.box(Vector3(1.46, 0.04, 0.05), Vector3(0.0, 1.22, 0.6), CHROME)
			_trim(model, 2.34, 1.38, has_wheels)
		Kind.COUPE:
			# Coin italien : phares escamotés et persiennes.
			_body(model, [Vector2(2.2, 0.26), Vector2(2.22, 0.42), Vector2(0.95, 0.74), Vector2(-1.3, 0.86),
					Vector2(-2.12, 0.86), Vector2(-2.2, 0.5), Vector2(-2.15, 0.28)], Color.WHITE, TINTED)
			_cabin(model, Vector2(1.0, 0.1), Vector2(-1.5, -0.7), 0.78, 1.14, Color.WHITE, TINTED)
			for i: int in 4:
				model.box(Vector3(1.2, 0.03, 0.12), Vector3(0.0, 1.08 - i * 0.055, -0.85 - i * 0.18), DARK, PAINT,
						Vector3(-0.4, 0.0, 0.0))
			model.box(Vector3(1.8, 0.05, 0.3), Vector3(0.0, 1.08, -2.05), Color.WHITE, TINTED)
			for side: float in [1.0, -1.0] as Array[float]:
				model.box(Vector3(0.05, 0.22, 0.2), Vector3(side * 0.8, 0.96, -2.05), Color.WHITE, TINTED)
				for i: int in 3:
					model.box(Vector3(0.012, 0.03, 0.55), Vector3(side * 0.925, 0.52 + i * 0.07, -0.7), DARK)
			_trim(model, 2.2, 1.35, has_wheels, false)
		Kind.WAGON:
			# Break aux flancs de bois, planche sur le toit.
			_body(model, [Vector2(2.4, 0.3), Vector2(2.42, 0.62), Vector2(2.3, 0.82), Vector2(1.0, 0.92),
					Vector2(-2.35, 0.95), Vector2(-2.42, 0.6), Vector2(-2.4, 0.3)], Color.WHITE, TINTED)
			_cabin(model, Vector2(1.0, 0.45), Vector2(-2.3, -2.1), 0.92, 1.44, Color.WHITE, TINTED)
			for side: float in [1.0, -1.0] as Array[float]:
				model.box(Vector3(0.015, 0.3, 3.4), Vector3(side * 0.925, 0.68, -0.5), WOOD)
				model.beam(Vector3(side * 0.55, 1.5, 0.2), Vector3(side * 0.55, 1.5, -2.0), 0.03, CHROME)
			model.box(Vector3(0.5, 0.07, 2.5), Vector3(0.0, 1.56, -0.8), Color(0.3, 0.8, 0.85))
			model.box(Vector3(0.06, 0.075, 2.5), Vector3(0.0, 1.56, -0.8), Color(1.0, 0.35, 0.55))
			_trim(model, 2.42, 1.45, has_wheels)
		Kind.VAN:
			# Fourgonnette de plage : bas teinté, haut blanc.
			_body(model, [Vector2(2.35, 0.35), Vector2(2.45, 0.7), Vector2(2.35, 1.12), Vector2(-2.4, 1.12),
					Vector2(-2.42, 0.35)], Color.WHITE, TINTED, 1.9)
			_body(model, [Vector2(2.34, 1.12), Vector2(1.75, 1.95), Vector2(1.4, 2.05), Vector2(-2.2, 2.05),
					Vector2(-2.38, 1.9), Vector2(-2.4, 1.12)], CityProps.WHITE, PAINT, 1.8)
			for side: float in [1.0, -1.0] as Array[float]:
				for i: int in 4:
					model.box(Vector3(0.02, 0.45, 0.8), Vector3(side * 0.905, 1.52, 1.1 - i * 0.98), PANE, GLASS)
			model.box(Vector3(1.55, 0.72, 0.03), Vector3(0.0, 1.54, 2.09), PANE, GLASS, Vector3(-0.62, 0.0, 0.0))
			model.box(Vector3(1.4, 0.45, 0.03), Vector3(0.0, 1.55, -2.41), PANE, GLASS)
			model.tube(0.17, 0.17, 0.03, 12, Vector3(0.0, 0.9, 2.43), CityProps.WHITE, PAINT, Vector3(PI * 0.5, 0.0, 0.0))
			_trim(model, 2.45, 1.5, has_wheels)
		Kind.BUS:
			_body(model, [Vector2(4.3, 0.4), Vector2(4.4, 1.2), Vector2(4.3, 2.7), Vector2(4.1, 2.95), Vector2(-4.2, 2.95),
					Vector2(-4.4, 2.7), Vector2(-4.4, 0.4)], CityProps.WHITE, PAINT, 2.35)
			model.box(Vector3(2.38, 0.5, 8.6), Vector3(0.0, 0.95, 0.0), Color.WHITE, TINTED)
			model.box(Vector3(2.385, 0.12, 8.6), Vector3(0.0, 1.27, 0.0), Color(0.2, 0.7, 0.75))
			for side: float in [1.0, -1.0] as Array[float]:
				for i: int in 6:
					model.box(Vector3(0.03, 0.95, 1.15), Vector3(side * 1.18, 1.95, 3.3 - i * 1.3), CityBuildings.WARM * 0.8,
							SceneryModel.Finish.NIGHT_LAMP)
				for z: float in [2.3, -2.3] as Array[float]:
					model.tube(0.55, 0.55, 0.03, 14, Vector3(side * 1.18, 0.5, z), DARK, PAINT, Vector3(0.0, 0.0, PI * 0.5))
				model.box(Vector3(0.35, 0.22, 0.05), Vector3(side * 0.85, 0.72, 4.38), CityProps.WHITE, SceneryModel.Finish.NIGHT_LAMP)
				model.box(Vector3(0.25, 0.3, 0.05), Vector3(side * 0.9, 0.9, -4.4), Color(0.75, 0.05, 0.05), SceneryModel.Finish.NIGHT_LAMP)
				model.box(Vector3(0.1, 0.4, 0.2), Vector3(side * 1.35, 2.2, 4.35), DARK)
			for x: float in [-0.35, 0.5] as Array[float]:
				model.box(Vector3(0.75, 2.0, 0.03), Vector3(-1.18, 1.4, 3.2 + x * 0.1), PANE, GLASS, Vector3(0.0, PI * 0.5, 0.0))
			model.box(Vector3(2.1, 1.2, 0.04), Vector3(0.0, 1.85, 4.4), PANE, GLASS)
			model.box(Vector3(1.7, 0.3, 0.05), Vector3(0.0, 2.65, 4.36), CityBuildings.AMBER, SceneryModel.Finish.NIGHT_LAMP)
			model.box(Vector3(1.8, 0.8, 0.04), Vector3(0.0, 2.0, -4.41), PANE, GLASS)
			for z: float in [4.42, -4.42] as Array[float]:
				model.box(Vector3(2.35, 0.25, 0.14), Vector3(0.0, 0.45, z), CHROME)
			model.box(Vector3(1.6, 0.25, 2.2), Vector3(0.0, 3.05, -1.5), CityProps.WHITE)
		Kind.SCOOTER:
			for z: float in [0.6, -0.6] as Array[float]:
				model.tube(0.23, 0.23, 0.1, 12, Vector3(0.0, 0.23, z), DARK, PAINT, Vector3(0.0, 0.0, PI * 0.5))
				model.tube(0.11, 0.11, 0.11, 8, Vector3(0.0, 0.23, z), CHROME, PAINT, Vector3(0.0, 0.0, PI * 0.5))
			model.ball(0.24, 0.42, 9, Vector3(0.0, 0.5, -0.5), Color.WHITE, TINTED)
			model.box(Vector3(0.3, 0.06, 0.6), Vector3(0.0, 0.3, 0.05), Color.WHITE, TINTED)
			model.box(Vector3(0.4, 0.62, 0.05), Vector3(0.0, 0.62, 0.42), Color.WHITE, TINTED, Vector3(-0.25, 0.0, 0.0))
			model.box(Vector3(0.28, 0.1, 0.7), Vector3(0.0, 0.76, -0.4), DARK)
			model.beam(Vector3(0.0, 0.4, 0.58), Vector3(0.0, 1.0, 0.36), 0.06, CHROME)
			model.box(Vector3(0.62, 0.05, 0.05), Vector3(0.0, 1.02, 0.34), DARK)
			model.ball(0.08, 0.16, 8, Vector3(0.0, 0.98, 0.42), CityProps.WHITE)
			model.beam(Vector3(0.05, 0.3, -0.1), Vector3(0.2, 0.02, -0.15), 0.03, CHROME)


## Caisse extrudée d'un profil (z, y), sans creux.
static func _body(model: SceneryModel, outline: PackedVector2Array, color: Color,
		finish: SceneryModel.Finish, width: float = 1.84) -> void:
	var half: float = width * 0.5
	var middle: Vector2 = Vector2.ZERO
	for point: Vector2 in outline:
		middle += point / outline.size()
	for i: int in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var out: Vector2 = (a + b) * 0.5 - middle
		var outward: Vector3 = Vector3(0.0, out.y, out.x)
		model.face(Vector3(half, a.y, a.x), Vector3(-half, a.y, a.x), Vector3(half, b.y, b.x), outward, color, finish)
		model.face(Vector3(-half, a.y, a.x), Vector3(-half, b.y, b.x), Vector3(half, b.y, b.x), outward, color, finish)
		for side: float in [half, -half] as Array[float]:
			model.face(Vector3(side, middle.y, middle.x), Vector3(side, a.y, a.x), Vector3(side, b.y, b.x),
					Vector3(side, 0.0, 0.0), color, finish)


## Vitres inclinées, montants et toit. `front`, `back` : z en bas, puis en haut (m).
static func _cabin(model: SceneryModel, front: Vector2, back: Vector2, low: float, high: float,
		color: Color, finish: SceneryModel.Finish) -> void:
	var wide: float = 0.8
	var narrow: float = 0.64
	var corners: Array[Vector3] = [
		Vector3(wide, low, front.x), Vector3(-wide, low, front.x), Vector3(narrow, high, front.y), Vector3(-narrow, high, front.y),
		Vector3(wide, low, back.x), Vector3(-wide, low, back.x), Vector3(narrow, high, back.y), Vector3(-narrow, high, back.y)]
	for pane: Array in [[0, 1, 2, 3, Vector3.BACK], [4, 5, 6, 7, Vector3.FORWARD], [0, 4, 2, 6, Vector3.RIGHT],
			[1, 5, 3, 7, Vector3.LEFT]]:
		var outward: Vector3 = (pane[4] as Vector3) + Vector3.UP * 0.3
		model.face(corners[pane[0]], corners[pane[1]], corners[pane[2]], outward, PANE, GLASS)
		model.face(corners[pane[1]], corners[pane[3]], corners[pane[2]], outward, PANE, GLASS)
	model.box(Vector3(narrow * 2.0 + 0.06, 0.05, front.y - back.y + 0.1),
			Vector3(0.0, high, (front.y + back.y) * 0.5), color, finish)
	for i: int in [0, 1, 4, 5] as Array[int]:
		model.beam(corners[i], corners[i + 2], 0.07, color, finish)
	var middle: float = (front.y + back.y) * 0.5
	for side: float in [1.0, -1.0] as Array[float]:
		model.beam(Vector3(side * wide, low, middle), Vector3(side * narrow, high, middle), 0.07, color, finish)


## Roues, pare-chocs, feux, calandre, rétroviseurs, portes et plaques.
static func _trim(model: SceneryModel, reach: float, axle: float, has_wheels: bool, has_lights: bool = true) -> void:
	var lamp: SceneryModel.Finish = PAINT if has_wheels else SceneryModel.Finish.NIGHT_LAMP
	var lying: Vector3 = Vector3(0.0, 0.0, PI * 0.5)
	for side: float in [1.0, -1.0] as Array[float]:
		for z: float in [axle, -axle] as Array[float]:
			model.tube(0.41, 0.41, 0.02, 14, Vector3(side * 0.918, 0.36, z), DARK.lightened(0.05), PAINT, lying)
			if not has_wheels:
				continue
			model.tube(0.33, 0.33, 0.24, 14, Vector3(side * 0.83, 0.33, z), DARK, PAINT, lying)
			model.tube(0.2, 0.2, 0.25, 10, Vector3(side * 0.835, 0.33, z), CHROME, PAINT, lying)
			model.tube(0.07, 0.07, 0.26, 6, Vector3(side * 0.84, 0.33, z), DARK, PAINT, lying)
		if has_lights:
			model.box(Vector3(0.34, 0.15, 0.05), Vector3(side * 0.66, 0.66, reach - 0.02), CityProps.WHITE, lamp)
			model.box(Vector3(0.36, 0.17, 0.04), Vector3(side * 0.66, 0.66, reach - 0.03), CHROME)
		model.box(Vector3(0.1, 0.1, 0.05), Vector3(side * 0.88, 0.62, reach - 0.04), Color(1.0, 0.55, 0.1))
		model.box(Vector3(0.44, 0.15, 0.05), Vector3(side * 0.62, 0.68, -reach + 0.01), Color(0.75, 0.05, 0.05), lamp)
		model.box(Vector3(0.12, 0.1, 0.16), Vector3(side * 0.98, 0.98, 0.62), CHROME)
		# Portes et poignées.
		for z: float in [0.72, -0.42] as Array[float]:
			model.box(Vector3(0.012, 0.42, 0.018), Vector3(side * 0.922, 0.62, z), DARK)
		model.box(Vector3(0.03, 0.03, 0.14), Vector3(side * 0.93, 0.76, -0.25), CHROME)
		model.box(Vector3(0.02, 0.03, axle * 1.9 - 0.9), Vector3(side * 0.925, 0.47, 0.0), CHROME)
	model.box(Vector3(0.8, 0.13, 0.05), Vector3(0.0, 0.62, reach - 0.02), DARK)
	for z: float in [reach + 0.04, -reach - 0.04] as Array[float]:
		model.box(Vector3(1.84, 0.14, 0.12), Vector3(0.0, 0.43, z), CHROME)
		model.box(Vector3(0.42, 0.12, 0.02), Vector3(0.0, 0.45, z + signf(z) * 0.07), Color(1.0, 0.85, 0.6))
	model.tube(0.03, 0.03, 0.16, 7, Vector3(0.5, 0.27, -reach), CHROME, PAINT, Vector3(PI * 0.5, 0.0, 0.0))
