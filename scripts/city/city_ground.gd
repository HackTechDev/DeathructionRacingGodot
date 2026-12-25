@tool
class_name CityGround
extends RefCounted
## Sols de la ville : dalles des deux rives et leurs quais, plage et tablier des ponts.

const PAVING: Color = Color(0.62, 0.56, 0.57)
const QUAY: Color = Color(0.75, 0.7, 0.68)
const SAND: Color = Color(0.93, 0.83, 0.66, 0.0)
const WET_SAND: Color = Color(0.68, 0.57, 0.45, 0.0)
const CONCRETE: Color = Color(0.78, 0.75, 0.78)
const QUAY_DEPTH: float = 4.0
const BEACH_STEP: float = 10.0
const BEACH_ROWS: PackedFloat32Array = [0.0, 0.2, 0.4, 0.55, 0.7, 0.82, 0.92, 1.0, 1.12, 1.4]
## Épaisseur du tablier (m).
const DECK: float = 1.3


static func build_land() -> ArrayMesh:
	var tool: SurfaceTool = _begin()
	for outline: PackedVector2Array in [CityPlan.island(), CityPlan.mainland()] as Array[PackedVector2Array]:
		tool.set_color(PAVING)
		tool.set_normal(Vector3.UP)
		var corners: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
		for i: int in range(0, corners.size(), 3):
			_add_face(tool, _at(outline[corners[i]]), _at(outline[corners[i + 1]]),
					_at(outline[corners[i + 2]]), Vector3.UP)
		tool.set_color(QUAY)
		var middle: Vector2 = Vector2.ZERO
		for point: Vector2 in outline:
			middle += point / outline.size()
		for i: int in outline.size():
			var a: Vector3 = _at(outline[i])
			var b: Vector3 = _at(outline[(i + 1) % outline.size()])
			var out: Vector3 = (b - a).cross(Vector3.UP).normalized()
			if out.dot(a - _at(middle)) < 0.0:
				out = -out
			_add_face(tool, a, b, a + Vector3.DOWN * QUAY_DEPTH, out)
			_add_face(tool, b, b + Vector3.DOWN * QUAY_DEPTH, a + Vector3.DOWN * QUAY_DEPTH, out)
	return tool.commit()


static func build_beach() -> ArrayMesh:
	var tool: SurfaceTool = _begin()
	for step: int in _beach_steps():
		var z: float = CityPlan.BEACH_Z.x + step * BEACH_STEP
		for row: int in BEACH_ROWS.size() - 1:
			var a: Vector3 = _sand(z, BEACH_ROWS[row])
			var b: Vector3 = _sand(z + BEACH_STEP, BEACH_ROWS[row])
			var c: Vector3 = _sand(z, BEACH_ROWS[row + 1])
			var d: Vector3 = _sand(z + BEACH_STEP, BEACH_ROWS[row + 1])
			tool.set_color(SAND.lerp(WET_SAND, smoothstep(0.75, 1.0, BEACH_ROWS[row])))
			_add_face(tool, a, b, c, Vector3.UP)
			_add_face(tool, b, d, c, Vector3.UP)
	return tool.commit()


## Eau peu profonde de la plage, comme sur l'autre circuit : UV = distance à la rive, puis
## distance le long de la rive (m).
static func build_shallows(rows: PackedFloat32Array, height: float) -> ArrayMesh:
	var tool: SurfaceTool = _begin()
	for step: int in _beach_steps():
		for row: int in rows.size() - 1:
			var corners: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0),
					Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var z: float = CityPlan.BEACH_Z.x + (step + corner.x) * BEACH_STEP
				corners.append(Vector3(CityPlan.ISLAND_X.y + CityPlan.beach_width(z)
						+ rows[row + corner.y], height, z))
			for i: int in range(0, 6, 3):
				_add_face(tool, corners[i], corners[i + 1], corners[i + 2], Vector3.UP)
	return tool.commit()


## Flancs et dessous de la route, là où elle quitte le sol.
static func build_deck(line: TrackLine, edge: float) -> ArrayMesh:
	var profile: PackedVector2Array = [Vector2(-edge, 0.0), Vector2(-edge, -DECK),
			Vector2(edge, -DECK), Vector2(edge, 0.0)]
	return TrackStrip.build(line, profile, func(_index: int) -> Color: return CONCRETE, 0, 0,
			func(index: int) -> bool: return line.positions[posmod(index, line.count)].y < CityPlan.GROUND + 0.3)


static func _begin() -> SurfaceTool:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


static func _beach_steps() -> int:
	return int((CityPlan.BEACH_Z.y - CityPlan.BEACH_Z.x) / BEACH_STEP)


static func _sand(z: float, part: float) -> Vector3:
	return CityPlan.sand(z, part * maxf(CityPlan.beach_width(z), 0.5))


static func _at(point: Vector2) -> Vector3:
	return Vector3(point.x, CityPlan.GROUND, point.y)


## UV : distance à la rive de la plage, puis distance le long de la rive (m).
static func _add_face(
		tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3
) -> void:
	var is_flipped: bool = (c - a).cross(b - a).dot(outward) < 0.0
	tool.set_normal(outward)
	for corner: Vector3 in ([a, c, b] if is_flipped else [a, b, c]) as Array[Vector3]:
		tool.set_uv(Vector2(
				corner.x - CityPlan.ISLAND_X.y - CityPlan.beach_width(corner.z), corner.z))
		tool.add_vertex(corner)
