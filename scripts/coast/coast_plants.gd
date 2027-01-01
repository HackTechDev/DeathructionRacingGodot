@tool
class_name CoastPlants
extends RefCounted
## Végétation du bord de mer, en deux versions : détaillée de près, simple de loin.

const TINTED: SceneryModel.Finish = SceneryModel.Finish.TINTED
const BARK: Color = Color(0.45, 0.34, 0.24)
const PALE_BARK: Color = Color(0.56, 0.46, 0.35)
## Demi-largeur d'une palme découpée (m).
const FROND_WIDTH: float = 0.72

static var _known: Dictionary[StringName, ArrayMesh] = {}


## Palmier de 8 m, un peu penché.
static func palm(is_detailed: bool) -> ArrayMesh:
	return _once(&"palm" if is_detailed else &"far_palm", func(model: SceneryModel) -> void:
		var parts: int = 9 if is_detailed else 3
		for i: int in parts:
			var thickness: float = lerpf(0.42, 0.24, float(i) / parts)
			model.beam(_trunk(float(i) / parts), _trunk((i + 1.0) / parts), thickness,
					PALE_BARK if i % 2 == 0 else BARK)
		var top: Vector3 = _trunk(1.0)
		if is_detailed:
			model.lump(0.42, 0.7, 7, top, Color(0.75, 0.6, 0.4), 0.2, SceneryModel.Finish.PAINT)
		var fronds: int = 13 if is_detailed else 8
		for i: int in fronds:
			var is_low: bool = i % 3 == 0
			_frond(model, top, TAU * i / fronds + 0.4 * (i % 2), 3.3 if is_low else 3.0,
					0.25 if is_low else 0.95, 5 if is_detailed else 2, 0.8 if is_low else 1.05))


static func _trunk(part: float) -> Vector3:
	return Vector3(1.1 * part * part, 7.6 * part, 0.25 * sin(part * 3.0))


## Palme qui monte puis retombe. `lift` : montée au départ (m).
static func _frond(
		model: SceneryModel, from: Vector3, angle: float, length: float, lift: float,
		parts: int, light: float
) -> void:
	var out: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
	var side: Vector3 = Vector3(out.z, 0.0, -out.x)
	var spine: PackedVector3Array = []
	for i: int in parts + 1:
		var part: float = float(i) / parts
		spine.append(from + out * length * part
				+ Vector3.UP * (lift * 2.4 * part - (2.1 + lift) * part * part))
	if model.leaves:
		_cut_frond(model.leaves, spine, side, light)
		return
	for i: int in parts:
		var near: float = 0.5 * sin(PI * clampf(float(i) / parts * 0.85 + 0.12, 0.0, 1.0))
		var far: float = 0.5 * sin(PI * clampf((i + 1.0) / parts * 0.85 + 0.12, 0.0, 1.0))
		for way: float in [1.0, -1.0] as Array[float]:
			var a: Vector3 = spine[i] + side * near * way + Vector3.DOWN * near * 0.7
			var b: Vector3 = spine[i + 1] + side * far * way + Vector3.DOWN * far * 0.7
			var shade: float = light * (1.0 if way > 0.0 else 0.82)
			var color: Color = Color(shade, shade, shade)
			for face_side: Vector3 in [Vector3.UP, Vector3.DOWN] as Array[Vector3]:
				var tint: Color = color if face_side.y > 0.0 else color.darkened(0.35)
				model.face(spine[i], a, spine[i + 1], face_side, tint, TINTED)
				model.face(spine[i + 1], a, b, face_side, tint, TINTED)


## Palme découpée, pliée le long de sa nervure.
static func _cut_frond(leaves: LeafCards, spine: PackedVector3Array, side: Vector3, light: float) -> void:
	var parts: int = spine.size() - 1
	for i: int in parts:
		var up: Vector3 = side.cross(spine[i + 1] - spine[i]).normalized()
		up *= signf(up.y) if absf(up.y) > 0.01 else 1.0
		for way: float in [1.0, -1.0] as Array[float]:
			var edge: Vector3 = (side * way + Vector3.DOWN * 0.55) * FROND_WIDTH
			leaves.part(spine[i], spine[i] + edge, spine[i + 1], spine[i + 1] + edge,
					(up + side * way * 0.4).normalized(), light * (1.0 if way > 0.0 else 0.88),
					CutoutArt.Cell.PALM, Rect2(0.5, float(i) / parts, 0.5 * way, 1.0 / parts))


## Pin parasol de 9 m.
static func umbrella_pine(is_detailed: bool) -> ArrayMesh:
	return _once(&"pine" if is_detailed else &"far_pine", func(model: SceneryModel) -> void:
		var fork: Vector3 = Vector3(0.35, 5.4, 0.1)
		model.beam(Vector3(0.0, -0.3, 0.0), Vector3(0.3, 2.8, 0.0), 0.44, BARK)
		model.beam(Vector3(0.3, 2.7, 0.0), fork, 0.36, BARK)
		var crowns: Array[Vector4] = [
			Vector4(0.35, 8.1, 0.1, 2.7), Vector4(2.3, 7.5, 0.6, 1.9), Vector4(-1.7, 7.4, 0.9, 1.9),
			Vector4(0.2, 7.3, -2.1, 1.8), Vector4(0.9, 7.35, 2.2, 1.6)]
		if not is_detailed:
			model.lump(3.6, 3.6, 8, Vector3(0.35, 7.9, 0.1), Color(1.05, 1.05, 1.05), 0.2)
			return
		for crown: Vector4 in crowns:
			var place: Vector3 = Vector3(crown.x, crown.y, crown.z)
			model.beam(fork, place + Vector3.DOWN * 0.4, 0.17, BARK)
			model.crown(crown.w, crown.w * 0.95, 9, place, Color(1.0, 1.0, 1.0), 0.24))


## Cyprès de 9 m, mince comme une flamme.
static func cypress(is_detailed: bool) -> ArrayMesh:
	return _once(&"cypress" if is_detailed else &"far_cypress", func(model: SceneryModel) -> void:
		var sides: int = 10 if is_detailed else 6
		model.tube(0.2, 0.16, 1.2, 6, Vector3(0.0, 0.4, 0.0), BARK)
		if model.leaves and is_detailed:
			model.crown(0.95, 8.6, sides, Vector3(0.0, 5.0, 0.0), Color(1.0, 1.0, 1.0), 0.14)
			return
		model.lump(1.0, 6.4, sides, Vector3(0.0, 3.7, 0.0), Color(0.9, 0.9, 0.9), 0.14)
		model.tube(0.72, 0.0, 4.2, sides, Vector3(0.0, 7.2, 0.0), Color(1.05, 1.05, 1.05), TINTED))


## Olivier trapu au tronc fourchu.
static func olive_tree(is_detailed: bool) -> ArrayMesh:
	return _once(&"olive" if is_detailed else &"far_olive", func(model: SceneryModel) -> void:
		var crowns: Array[Vector4] = [
			Vector4(0.0, 3.0, 0.0, 1.35), Vector4(1.0, 2.6, 0.3, 0.95),
			Vector4(-0.9, 2.7, -0.3, 1.0), Vector4(0.1, 2.5, -0.95, 0.85)]
		model.beam(Vector3(0.0, -0.2, 0.0), Vector3(0.15, 1.1, 0.0), 0.42, BARK)
		if not is_detailed:
			model.lump(1.75, 2.3, 6, Vector3(0.0, 2.8, 0.0), Color(0.95, 0.95, 0.95), 0.2)
			return
		for crown: Vector4 in crowns:
			var place: Vector3 = Vector3(crown.x, crown.y, crown.z)
			model.beam(Vector3(0.15, 0.9, 0.0), place, 0.2, BARK)
			model.crown(crown.w, crown.w * 1.4, 7, place, Color.WHITE, 0.28))


## Pied de lavande en fleur.
static func lavender(is_detailed: bool) -> ArrayMesh:
	return _once(&"lavender" if is_detailed else &"far_lavender", func(model: SceneryModel) -> void:
		model.lump(0.55, 0.6, 6, Vector3(0.0, 0.2, 0.0), Color(0.36, 0.46, 0.3), 0.15,
				SceneryModel.Finish.PAINT)
		if not is_detailed:
			model.lump(0.6, 0.6, 5, Vector3(0.0, 0.45, 0.0), Color.WHITE, 0.1)
			return
		for i: int in 14:
			var angle: float = i * 2.4
			var lean: float = 0.12 + 0.035 * i
			var foot: Vector3 = Vector3(sin(angle) * lean, 0.4, cos(angle) * lean)
			model.tube(0.075, 0.03, 0.5, 4, foot + foot * Vector3(0.35, 0.6, 0.35),
					Color.WHITE.darkened(0.06 * (i % 4)), TINTED,
					Vector3(cos(angle) * lean, 0.0, -sin(angle) * lean)))


## Agave, avec parfois sa hampe fleurie.
static func agave(is_detailed: bool) -> ArrayMesh:
	return _once(&"agave" if is_detailed else &"far_agave", func(model: SceneryModel) -> void:
		for i: int in 16 if is_detailed else 6:
			var angle: float = i * 2.4
			var tilt: float = 0.35 + 0.055 * (i if is_detailed else i * 2)
			var way: Vector3 = Vector3(sin(angle) * sin(tilt), cos(tilt), cos(angle) * sin(tilt))
			model.tube(0.13, 0.0, 1.25, 4, way * 0.6, Color.WHITE.darkened(0.05 * (i % 4)), TINTED,
					Basis(Quaternion(Vector3.UP, way)).get_euler())
		if is_detailed:
			model.beam(Vector3.ZERO, Vector3(0.1, 3.4, 0.0), 0.08, Color(0.5, 0.52, 0.3))
			for i: int in 5:
				model.ball(0.22, 0.2, 6, Vector3(0.1 + 0.3 * sin(i * 2.4), 2.5 + 0.22 * i,
						0.3 * cos(i * 2.4)), Color(0.9, 0.78, 0.3)))


static func _once(id: StringName, fill: Callable) -> ArrayMesh:
	if not _known.has(id):
		_known[id] = SceneryModel.build_pair(fill)
	return _known[id]
