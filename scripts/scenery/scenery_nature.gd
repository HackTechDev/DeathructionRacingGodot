@tool
class_name SceneryNature
extends RefCounted
## Végétation et rochers détaillés, vus de près. L'origine est au sol, et l'encombrement est
## celui des modèles simples de SceneryKit, qui les remplacent au loin.

const TINTED: SceneryModel.Finish = SceneryModel.Finish.TINTED
const BARK: Color = Color(0.32, 0.22, 0.14)
const PALE_BARK: Color = Color(0.36, 0.26, 0.17)
const FLOWER: Color = Color(0.9, 0.3, 0.45)

static var _known: Dictionary[StringName, ArrayMesh] = {}


static func conifer() -> ArrayMesh:
	return _once(&"conifer", func(model: SceneryModel) -> void:
		model.tube(0.24, 0.05, 6.2, 7, Vector3(0.0, 3.1, 0.0), BARK)
		model.tube(0.4, 0.2, 0.3, 7, Vector3(0.0, 0.15, 0.0), BARK)
		var tiers: int = 7
		for tier: int in tiers:
			var part: float = float(tier) / (tiers - 1)
			_branches(model, lerpf(1.75, 0.42, part), 1.25 + 4.35 * part, 1.35, 8 - floori(part * 2.0),
					tier * 0.7, lerpf(0.72, 1.12, part)))


## Étage de sapin : des pointes qui retombent, plus sombres dessous.
static func _branches(
		model: SceneryModel, radius: float, base: float, height: float, points: int,
		twist: float, light: float
) -> void:
	if model.leaves:
		_fir_branches(model.leaves, radius, base, height, points, twist, light)
		# Le cœur plein reste en retrait des aiguilles.
		radius *= 0.72
		light *= 0.7
	var top: Vector3 = Vector3(0.0, base + height, 0.0)
	var under: Vector3 = Vector3(0.0, base + height * 0.3, 0.0)
	var rim: PackedVector3Array = []
	for i: int in points * 2:
		var angle: float = twist + TAU * i / (points * 2.0)
		var is_tip: bool = i % 2 == 0
		var reach: float = radius * (1.0 if is_tip else 0.66)
		rim.append(Vector3(sin(angle) * reach, base - (0.12 if is_tip else -0.1), cos(angle) * reach))
	for i: int in rim.size():
		var next: Vector3 = rim[(i + 1) % rim.size()]
		var out: Vector3 = rim[i] + next
		var shade: float = light * (1.0 if i % 2 == 0 else 0.88)
		model.face(top, rim[i], next, Vector3(out.x, radius, out.z),
				Color(shade, shade, shade), TINTED)
		model.face(under, rim[i], next, Vector3.DOWN, Color(0.45, 0.45, 0.45), TINTED)


## Branches d'un étage, en deux couronnes décalées.
static func _fir_branches(
		leaves: LeafCards, radius: float, base: float, height: float, points: int,
		twist: float, light: float
) -> void:
	for ring: int in 2:
		for i: int in points:
			var angle: float = twist + TAU * (i + 0.5 * ring) / points
			var out: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
			var side: Vector3 = Vector3(out.z, 0.0, -out.x) * radius * 0.42
			var foot: Vector3 = out * radius * 0.12 + Vector3.UP * (base + height * (0.5 + 0.25 * ring))
			var tip: Vector3 = out * radius * (1.12 - 0.22 * ring) \
					+ Vector3.UP * (base - 0.18 + height * 0.25 * ring)
			leaves.quad(foot - side, foot + side, tip - side, tip + side,
					(out + Vector3.UP * 0.9).normalized(), light * (0.95 + 0.12 * ring), CutoutArt.Cell.FIR)


static func leafy_tree() -> ArrayMesh:
	return _once(&"leafy", func(model: SceneryModel) -> void:
		model.tube(0.27, 0.17, 2.5, 8, Vector3(0.0, 1.25, 0.0), PALE_BARK)
		model.tube(0.46, 0.24, 0.35, 8, Vector3(0.0, 0.17, 0.0), PALE_BARK)
		for tip: Vector3 in [Vector3(1.1, 3.5, 0.4), Vector3(-0.9, 3.3, 0.5),
				Vector3(-0.1, 3.6, -1.0)] as Array[Vector3]:
			model.beam(Vector3(0.0, 1.9, 0.0), tip, 0.13, PALE_BARK)
		var clumps: Array[Vector4] = [
			Vector4(0.0, 3.5, 0.0, 1.45), Vector4(1.0, 3.7, 0.4, 1.05),
			Vector4(-0.95, 3.3, 0.55, 1.0), Vector4(-0.2, 3.4, -1.0, 1.05),
			Vector4(0.45, 4.6, -0.1, 0.95), Vector4(-0.5, 4.4, 0.2, 0.8)]
		for clump: Vector4 in clumps:
			var light: float = lerpf(0.85, 1.12, (clump.y - 3.3) / 1.3)
			model.crown(clump.w, clump.w * 1.6, 8, Vector3(clump.x, clump.y, clump.z),
					Color(light, light, light), 0.22))


## Cactus à côtes, avec deux bras coudés et quelques fleurs.
static func cactus() -> ArrayMesh:
	return _once(&"cactus", func(model: SceneryModel) -> void:
		_ribbed(model, Vector3.ZERO, 0.34, 3.6)
		_ribbed(model, Vector3(1.05, 1.5, 0.0), 0.2, 1.3)
		_ribbed(model, Vector3(-0.9, 2.0, 0.0), 0.19, 1.05)
		for arm: Vector3 in [Vector3(1.05, 1.55, 0.0), Vector3(-0.9, 2.05, 0.0)] as Array[Vector3]:
			model.tube(0.17, 0.17, absf(arm.x), 8, Vector3(arm.x * 0.5, arm.y, 0.0),
					Color(0.85, 0.85, 0.85), TINTED, Vector3(0.0, 0.0, PI * 0.5))
			model.ball(0.2, 0.4, 8, arm, Color(0.85, 0.85, 0.85), TINTED)
		for spot: Vector3 in [Vector3(0.12, 3.78, 0.1), Vector3(-0.14, 3.76, 0.02),
				Vector3(1.05, 2.93, 0.05), Vector3(-0.9, 3.16, 0.04)] as Array[Vector3]:
			model.ball(0.08, 0.14, 6, spot, FLOWER))


static func _ribbed(model: SceneryModel, base: Vector3, radius: float, height: float) -> void:
	var ribs: int = 9
	var up: Vector3 = Vector3.UP * height
	for i: int in ribs * 2:
		var from: Vector3 = _rib(i, ribs, radius)
		var to: Vector3 = _rib(i + 1, ribs, radius)
		var out: Vector3 = from + to
		var light: Color = Color(1.1, 1.1, 1.1) if i % 2 == 0 else Color(0.78, 0.78, 0.78)
		model.face(base + from, base + to, base + to + up, out, light, TINTED)
		model.face(base + from, base + to + up, base + from + up, out, light, TINTED)
		var crown: Vector3 = base + up + Vector3.UP * radius * 0.7
		model.face(base + from + up, base + to + up, crown, out + Vector3.UP * radius, light, TINTED)


static func _rib(index: int, ribs: int, radius: float) -> Vector3:
	var angle: float = PI * index / ribs
	return Vector3(sin(angle), 0.0, cos(angle)) * radius * (1.0 if index % 2 == 0 else 0.8)


static func rock() -> ArrayMesh:
	return _once(&"rock", func(model: SceneryModel) -> void:
		var stones: Array[Vector4] = [
			Vector4(0.0, 0.3, 0.0, 1.2), Vector4(1.1, 0.15, 0.4, 0.7),
			Vector4(-0.95, 0.1, 0.6, 0.5), Vector4(0.3, 0.05, 1.15, 0.32),
			Vector4(1.7, 0.0, -0.3, 0.22), Vector4(-1.4, 0.0, -0.4, 0.26)]
		for i: int in stones.size():
			var stone: Vector4 = stones[i]
			var light: float = 1.0 - 0.06 * (i % 3)
			model.lump(stone.w, stone.w * 1.3, 9 if i < 2 else 6, Vector3(stone.x, stone.y, stone.z),
					Color(light, light, light), 0.3))


## Mesa aux couches de roche visibles, dans une boîte unité posée au sol.
static func mesa() -> ArrayMesh:
	return _once(&"mesa", func(model: SceneryModel) -> void:
		# Rayon et hauteur de chaque bord, puis clarté de la couche au-dessus.
		var layers: Array[Vector3] = [
			Vector3(0.66, 0.0, 0.9), Vector3(0.54, 0.2, 0.78), Vector3(0.5, 0.3, 1.05),
			Vector3(0.47, 0.52, 0.8), Vector3(0.44, 0.56, 1.12), Vector3(0.41, 0.74, 0.84),
			Vector3(0.385, 0.78, 1.0), Vector3(0.36, 0.97, 1.15), Vector3(0.33, 1.0, 1.2)]
		var sides: int = 22
		for i: int in layers.size():
			var is_top: bool = i == layers.size() - 1
			for side: int in sides:
				var a: Vector3 = _cliff(layers[i], side, sides)
				var b: Vector3 = _cliff(layers[i], side + 1, sides)
				var light: float = layers[i].z * (1.0 if side % 2 == 0 else 0.93)
				var color: Color = Color(light, light * 0.98, light * 0.95)
				if is_top:
					model.face(a, b, Vector3(0.0, 1.0, 0.0), Vector3.UP, color, TINTED)
					continue
				var c: Vector3 = _cliff(layers[i + 1], side + 1, sides)
				var d: Vector3 = _cliff(layers[i + 1], side, sides)
				var out: Vector3 = Vector3(a.x + b.x, 0.2, a.z + b.z)
				model.face(a, b, c, out, color, TINTED)
				model.face(a, c, d, out, color, TINTED))


static func _cliff(layer: Vector3, side: int, sides: int) -> Vector3:
	var angle: float = TAU * (side % sides) / sides
	var bump: float = 1.0 + 0.07 * sin(angle * 5.0 + 1.0) + 0.05 * sin(angle * 9.0 + layer.y * 4.0)
	return Vector3(sin(angle) * layer.x * bump, layer.y, cos(angle) * layer.x * bump)


## Touffe d'herbe ou d'épines.
static func tuft() -> ArrayMesh:
	return _once(&"tuft", func(model: SceneryModel) -> void:
		if model.leaves:
			for i: int in 3:
				var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, PI * i / 3.0) * 0.45
				var up: Vector3 = Vector3.UP * 0.66
				# Un panneau par côté : vu de dos, un seul serait noir.
				for way: float in [1.0, -1.0] as Array[float]:
					var out: Vector3 = side.cross(Vector3.UP).normalized() * way
					model.leaves.quad(out * 0.01 - side, out * 0.01 + side, out * 0.01 + up - side,
							out * 0.01 + up + side, (out * 0.2 + Vector3.UP).normalized(), 1.0,
							CutoutArt.Cell.GRASS)
			return
		for i: int in 9:
			var angle: float = i * 2.4
			var lean: float = 0.12 + 0.05 * (i % 4)
			var light: float = 0.85 + 0.07 * (i % 5)
			var height: float = 0.42 + 0.09 * (i % 3)
			model.tube(0.045, 0.0, height, 3,
					Vector3(sin(angle) * lean, height * 0.45, cos(angle) * lean),
					Color(light, light, light), TINTED,
					Vector3(cos(angle) * lean * 2.2, 0.0, -sin(angle) * lean * 2.2)))


static func bush() -> ArrayMesh:
	return _once(&"bush", func(model: SceneryModel) -> void:
		for clump: Vector4 in [Vector4(0.0, 0.45, 0.0, 0.7), Vector4(0.6, 0.35, 0.2, 0.5),
				Vector4(-0.5, 0.35, 0.3, 0.52)] as Array[Vector4]:
			model.crown(clump.w, clump.w * 1.5, 7, Vector3(clump.x, clump.y, clump.z),
					Color.WHITE, 0.25))


## Chaque modèle n'est construit qu'une fois.
static func _once(id: StringName, fill: Callable) -> ArrayMesh:
	if not _known.has(id):
		_known[id] = SceneryModel.build_pair(fill)
	return _known[id]
