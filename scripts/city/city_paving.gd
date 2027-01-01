@tool
class_name CityPaving
extends RefCounted
## Chaussée des rues, passages piétons, digues, et rampes entre le circuit et les trottoirs.

## UV hors des lignes peintes : le bitume reste nu.
const BARE: float = 3.0
const WALL_HEIGHT: float = 0.55
const WALL_THICKNESS: float = 0.4
## Du milieu de la digue au parapet (m).
const WALL_DISTANCE: float = CityStreets.HALF_WIDTH + 0.4
const DECK_COLOR: Color = Color(0.78, 0.75, 0.78)
const WALL_COLOR: Color = Color(0.93, 0.88, 0.84)
## Rampes : longueur par mètre de hauteur, et longueur minimale (m).
const RAMP_SLOPE: float = 4.0
const RAMP_LENGTH: float = 0.6


static func build_streets(streets: CityStreets) -> ArrayMesh:
	var tool: SurfaceTool = _begin()
	for road: int in streets.roads.size():
		var length: float = streets.lengths[road]
		var stops: PackedFloat32Array = [length]
		for along: float in streets.crossings[road]:
			stops.append(clampf(along - CityStreets.HALF_WIDTH, 0.0, length))
			stops.append(clampf(along + CityStreets.HALF_WIDTH, 0.0, length))
		for i: int in ceili(length / CityStreets.STEP):
			stops.append(i * CityStreets.STEP)
		stops.sort()
		for i: int in stops.size() - 1:
			if stops[i + 1] - stops[i] > 0.01 \
					and not streets.is_draw_span(road, (stops[i] + stops[i + 1]) * 0.5):
				_add_slab(tool, streets, road, stops[i], stops[i + 1])
	return tool.commit()


## Bandes blanches à l'entrée des croisements.
static func build_crosswalks(streets: CityStreets) -> ArrayMesh:
	var tool: SurfaceTool = _begin()
	tool.set_color(Color(0.8, 0.8, 0.8, 0.0))
	for road: int in streets.roads.size():
		for along: float in streets.crossings[road]:
			for side: float in [1.0, -1.0] as Array[float]:
				var start: float = along + side * (CityStreets.HALF_WIDTH + 1.0)
				if start < 4.0 or start > streets.lengths[road] - 4.0:
					continue
				var place: Vector3 = streets.point_at(road, start) + Vector3.UP * 0.012
				var way: Vector3 = streets.way_at(road, start)
				var left: Vector3 = Vector3.UP.cross(way)
				for i: int in 8:
					var stripe: Vector3 = place + left * (i - 3.5) * 1.1
					var end: Vector3 = stripe + way * side * 2.6
					_add_quad(tool, stripe - left * 0.28, stripe + left * 0.28,
							end - left * 0.28, end + left * 0.28, Vector3.UP)
	return tool.commit()


## Vrai si la rue passe au-dessus de l'eau, à cette distance de son début : c'est une digue.
static func is_causeway(streets: CityStreets, road: int, along: float) -> bool:
	return not CityPlan.is_land(streets.point_at(road, along - CityStreets.STEP * 0.5)) \
			or not CityPlan.is_land(streets.point_at(road, along + CityStreets.STEP * 0.5))


## Dalles et parapets des digues.
static func build_causeways(streets: CityStreets) -> ArrayMesh:
	var tool: SurfaceTool = _begin()
	var outer: float = WALL_DISTANCE + WALL_THICKNESS
	for road: int in streets.roads.size():
		for i: int in ceili(streets.lengths[road] / CityStreets.STEP):
			var from: float = i * CityStreets.STEP
			var to: float = minf(from + CityStreets.STEP, streets.lengths[road])
			if not is_causeway(streets, road, (from + to) * 0.5) \
					or streets.is_draw_span(road, (from + to) * 0.5):
				continue
			var ends: Array[Transform3D] = [_across(streets, road, from), _across(streets, road, to)]
			tool.set_color(DECK_COLOR)
			# Un cheveu sous la chaussée.
			_add_span(tool, ends, Vector2(-outer, -0.02), Vector2(outer, -0.02), Vector3.UP)
			_add_span(tool, ends, Vector2(-outer, -CityGround.DECK), Vector2(outer, -CityGround.DECK), Vector3.DOWN)
			tool.set_color(WALL_COLOR)
			for side: float in [1.0, -1.0] as Array[float]:
				var out: Vector3 = ends[0].basis.x * side
				_add_span(tool, ends, Vector2(side * WALL_DISTANCE, -0.02),
						Vector2(side * WALL_DISTANCE, WALL_HEIGHT), -out)
				_add_span(tool, ends, Vector2(side * WALL_DISTANCE, WALL_HEIGHT),
						Vector2(side * outer, WALL_HEIGHT), Vector3.UP)
				_add_span(tool, ends, Vector2(side * outer, -CityGround.DECK),
						Vector2(side * outer, WALL_HEIGHT), out)
	return tool.commit()


## Longueur de la rampe au bord du circuit, à cet endroit (m).
static func ramp_length(line: TrackLine, index: int, side: float) -> float:
	return maxf(TrackStrip.point_beside(line, index, side).y - CityPlan.GROUND, 0.0) * RAMP_SLOPE + RAMP_LENGTH


## Rampes du bord du circuit, à l'écart `side`, jusqu'au trottoir.
## `is_wanted` : Callable(index: int) -> bool.
static func build_ramps(line: TrackLine, side: float, is_wanted: Callable) -> ArrayMesh:
	var tool: SurfaceTool = _begin()
	tool.set_color(CityGround.PAVING)
	for i: int in line.count:
		if not is_wanted.call(i):
			continue
		var corners: Array[Vector3] = []
		for step: int in 2:
			var top: Vector3 = TrackStrip.point_beside(line, i + step, side)
			var left: Vector3 = Vector3.UP.cross(line.tangents[(i + step) % line.count]).normalized()
			var foot: Vector3 = top + left * signf(side) * ramp_length(line, i + step, side)
			foot.y = CityPlan.GROUND - 0.01
			corners.append(top)
			corners.append(foot)
		_add_quad(tool, corners[0], corners[1], corners[2], corners[3], Vector3.UP)
	return tool.commit()


static func _begin() -> SurfaceTool:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color.WHITE)
	return tool


## Repère en travers de la rue : +X vers la gauche, toujours horizontal.
static func _across(streets: CityStreets, road: int, along: float) -> Transform3D:
	var way: Vector3 = streets.way_at(road, along)
	return Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), streets.point_at(road, along))


## Morceau de chaussée. Les croisements restent sans marquage.
static func _add_slab(tool: SurfaceTool, streets: CityStreets, road: int, from: float, to: float) -> void:
	var is_bare: bool = false
	for along: float in streets.crossings[road]:
		is_bare = is_bare or absf((from + to) * 0.5 - along) < CityStreets.HALF_WIDTH
	var corners: Array[Vector3] = []
	var paint: PackedVector2Array = []
	for along: float in [from, to] as Array[float]:
		var place: Transform3D = _across(streets, road, along)
		for side: float in [-CityStreets.HALF_WIDTH, CityStreets.HALF_WIDTH] as Array[float]:
			corners.append(place * Vector3(side, 0.0, 0.0))
			paint.append(Vector2(BARE if is_bare else side, along))
	_add_quad(tool, corners[0], corners[1], corners[2], corners[3], Vector3.UP, paint)


## Bande entre deux travers de rue. `a` et `b` : écart vers la gauche et hauteur (m).
static func _add_span(
		tool: SurfaceTool, ends: Array[Transform3D], a: Vector2, b: Vector2, outward: Vector3
) -> void:
	_add_quad(tool, ends[0] * Vector3(a.x, a.y, 0.0), ends[0] * Vector3(b.x, b.y, 0.0),
			ends[1] * Vector3(a.x, a.y, 0.0), ends[1] * Vector3(b.x, b.y, 0.0), outward)


## Quatre coins en Z, tournés vers `outward`.
static func _add_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		outward: Vector3, paint: PackedVector2Array = []) -> void:
	var corners: Array[Vector3] = [a, b, c, d]
	var is_flipped: bool = (c - a).cross(b - a).dot(outward) < 0.0
	tool.set_normal(outward)
	# Le grain du bitume est posé à plat, au mètre : U suit +X et V suit +Z.
	tool.set_tangent(TrackStrip.tangent_of(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD))
	for i: int in ([0, 2, 1, 1, 2, 3] if is_flipped else [0, 1, 2, 1, 3, 2]) as Array[int]:
		tool.set_uv(paint[i] if not paint.is_empty() else Vector2(BARE * 2.0, corners[i].x + corners[i].z))
		tool.set_uv2(Vector2(corners[i].x, corners[i].z))
		tool.add_vertex(corners[i])
