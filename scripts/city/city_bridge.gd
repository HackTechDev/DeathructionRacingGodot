@tool
class_name CityBridge
extends RefCounted
## Le grand pont à haubans et les piles des deux traversées, bâtis sur la route.

## Écart entre le milieu du pont et chaque pylône, puis hauteur des pylônes (m).
const PYLON_GAP: float = 150.0
const PYLON_HEIGHT: float = 72.0
const CABLES: int = 10
const CABLE_SPACING: float = 13.0
const PIER_SPACING: float = 42.0
const CONCRETE: Color = Color(0.86, 0.84, 0.86)


## `edge` : distance du milieu de la route au dos du mur (m).
static func build(line: TrackLine, edge: float) -> ArrayMesh:
	var model: SceneryModel = SceneryModel.new()
	var top: float = summit(line)
	for side: float in [1.0, -1.0] as Array[float]:
		_add_pylon(model, line, top + side * PYLON_GAP, edge)
	var offset: float = 0.0
	while offset < line.length:
		offset += PIER_SPACING
		var place: Vector3 = line.position_at(offset)
		if CityPlan.is_land(place):
			continue
		if absf(absf(offset - top) - PYLON_GAP) > 25.0:
			for side: float in [1.0, -1.0] as Array[float]:
				var foot: Vector3 = place + line.left_at(offset) * side * (edge - 2.5)
				model.tube(0.9, 0.9, place.y + 3.0, 10,
						Vector3(foot.x, (place.y - 3.0) * 0.5 - 0.6, foot.z), CONCRETE)
	_add_ribbons(model, line, edge)
	return model.build(CityBuildings.material())


## Piles et rubans de lumière des digues. Rien si aucune rue ne passe sur l'eau.
static func build_piers(streets: CityStreets) -> ArrayMesh:
	var model: SceneryModel = SceneryModel.new()
	var edge: float = CityPaving.WALL_DISTANCE + CityPaving.WALL_THICKNESS
	var is_empty: bool = true
	for road: int in streets.roads.size():
		for i: int in int(streets.lengths[road] / CityStreets.STEP):
			var along: float = i * CityStreets.STEP
			if not CityPaving.is_causeway(streets, road, along + CityStreets.STEP * 0.5) \
					or streets.is_draw_span(road, along + CityStreets.STEP * 0.5):
				continue
			is_empty = false
			var place: Vector3 = streets.point_at(road, along)
			var next: Vector3 = streets.point_at(road, along + CityStreets.STEP)
			var left: Vector3 = Vector3.UP.cross(streets.way_at(road, along))
			for side: float in [1.0, -1.0] as Array[float]:
				var out: Vector3 = left * side * (edge + 0.1) + Vector3.DOWN * 0.5
				model.beam(place + out, next + out, 0.2, CityBuildings.VIOLET if road % 2 == 0 else CityBuildings.AMBER,
						SceneryModel.Finish.NEON)
				if i % 7 == 0:
					var foot: Vector3 = place + left * side * (edge - 1.6)
					model.tube(0.7, 0.7, place.y + 2.0, 10, Vector3(foot.x, place.y * 0.5 - 2.0, foot.z), CONCRETE)
	return null if is_empty else model.build(CityBuildings.material())


## Point le plus haut de la route.
static func summit(line: TrackLine) -> float:
	var best: int = 0
	for i: int in line.count:
		if line.positions[i].y > line.positions[best].y:
			best = i
	return best * line.spacing


## Portique en A, haubans vers les deux bords du tablier.
static func _add_pylon(model: SceneryModel, line: TrackLine, offset: float, edge: float) -> void:
	var place: Vector3 = line.position_at(offset)
	var left: Vector3 = line.left_at(offset)
	var head: Vector3 = Vector3(place.x, PYLON_HEIGHT, place.z)
	for side: float in [1.0, -1.0] as Array[float]:
		var out: Vector3 = left * side
		var foot: Vector3 = Vector3(place.x, -3.0, place.z) + out * (edge + 3.5)
		var waist: Vector3 = head + out * 1.6 + Vector3.DOWN * 16.0
		model.beam(foot, waist, 2.6, CONCRETE)
		model.beam(waist, head + out * 1.2, 2.4, CONCRETE)
		model.beam(foot.lerp(waist, 0.3) + out * 1.4, waist + out * 1.4, 0.25, CityBuildings.CYAN,
				SceneryModel.Finish.NEON)
		for i: int in range(1, CABLES + 1):
			for way: float in [1.0, -1.0] as Array[float]:
				var anchor: Vector3 = line.point_beside(offset + way * i * CABLE_SPACING, side * (edge + 0.2))
				model.beam(waist + Vector3.UP * (i * 1.3 - 1.0), anchor, 0.13, Color(0.95, 0.75, 0.9))
	model.beam(place + left * edge + Vector3.DOWN * 1.8, place - left * edge + Vector3.DOWN * 1.8, 1.8, CONCRETE)
	model.ball(0.7, 1.4, 8, head + Vector3.UP * 1.2, CityBuildings.RED, SceneryModel.Finish.BLINK)


## Rubans de lumière sous les parapets des ponts : rose au nord, cyan au sud.
static func _add_ribbons(model: SceneryModel, line: TrackLine, edge: float) -> void:
	var step: float = 12.0
	for i: int in int(line.length / step):
		var from: Vector3 = line.position_at(i * step)
		if CityPlan.is_land(from) or CityPlan.is_land(line.position_at((i + 1) * step)):
			continue
		var color: Color = CityBuildings.PINK if from.z < 0.0 else CityBuildings.CYAN
		for side: float in [1.0, -1.0] as Array[float]:
			model.beam(line.point_beside(i * step, side * (edge + 0.1)) + Vector3.DOWN * 0.5,
					line.point_beside((i + 1) * step, side * (edge + 0.1)) + Vector3.DOWN * 0.5,
					0.22, color, SceneryModel.Finish.NEON)
