class_name CircuitDesign
extends RefCounted
## Circuit dessiné par le joueur : quelques points, arrondis pour former la piste.

## Enregistrés par leur rang : ajouter à la fin.
enum Surface { ASPHALT, DIRT, SNOW }

const SURFACE_NAMES: PackedStringArray = ["Bitume", "Terre", "Neige"]
const DIRT_ROAD_COLOR: Color = Color(0.46, 0.33, 0.21)
const SNOW_ROAD_COLOR: Color = Color(0.7, 0.76, 0.85)
const SNOW_COLOR: Color = Color(0.86, 0.9, 0.95)
const TRACK_SCENE: String = "res://scenes/track.tscn"
const MIN_POINTS: int = 4
const MAX_POINTS: int = 60
const MAX_NAME: int = 24
## Un point reste dans ce carré autour du départ, et sous cette hauteur (m).
const MAX_REACH: float = 700.0
const MAX_HEIGHT: float = 40.0
const WIDTHS: Vector2 = Vector2(9.0, 18.0)
const RUNOFFS: Vector2 = Vector2(2.0, 14.0)
const LENGTHS: Vector2 = Vector2(350.0, 6000.0)
const MAX_SLOPE: float = 0.2
const CHECK_SPACING: float = 4.0
const CHECK_STEP: int = 3
const ID_PREFIX: String = "circuit-"
## Fichier à partager.
const EXTENSION: String = "circuit"
const FORMAT: String = "deathruction-circuit"
const VERSION: int = 1

var name: String = "Mon circuit"
## Le premier point est la ligne de départ.
var points: PackedVector3Array = [
	Vector3(0, 0, 0), Vector3(0, 0, 130), Vector3(70, 0, 215), Vector3(160, 0, 150),
	Vector3(150, 0, 20), Vector3(170, 0, -90), Vector3(80, 0, -150), Vector3(0, 0, -75),
]
var road_width: float = 12.0
var runoff_width: float = 6.0
var is_desert: bool = false
var surface: Surface = Surface.ASPHALT


func id() -> String:
	var text: String = name.strip_edges().to_lower().replace(" ", "-").replace(".", "-")
	return ID_PREFIX + text.validate_filename()


func copy() -> CircuitDesign:
	var result: CircuitDesign = CircuitDesign.new()
	result.name = name
	result.points = points.duplicate()
	result.road_width = road_width
	result.runoff_width = runoff_width
	result.is_desert = is_desert
	result.surface = surface
	return result


func is_same(other: CircuitDesign) -> bool:
	return points == other.points and road_width == other.road_width \
			and runoff_width == other.runoff_width and is_desert == other.is_desert \
			and surface == other.surface


func has_relief() -> bool:
	for point: Vector3 in points:
		if point.y > 0.0:
			return true
	return false


func curve() -> Curve3D:
	var result: Curve3D = Curve3D.new()
	for point: Vector3 in points:
		result.add_point(point)
	result.closed = true
	result = TrackTools.smoothed(result)
	# La ligne droite du départ le reste jusqu'à ses deux bouts.
	var before: Vector3 = points[-1].direction_to(points[0])
	var after: Vector3 = points[0].direction_to(points[1])
	_straighten(result, points.size() - 1, before)
	_straighten(result, 1, after)
	return result


## Construit le circuit. Des stands mal placés sont supprimés.
func build() -> Track:
	var track: Track = (load(TRACK_SCENE) as PackedScene).instantiate()
	track.display_name = name
	track.description = "Un de vos circuits."
	track.road_width = road_width
	track.runoff_width = runoff_width
	track.has_relief = has_relief()
	if is_desert:
		track.ground_color = TrackGenerator.DESERT_COLOR
		(track.get_node("Scenery") as TrackScenery).landscape = TrackScenery.Landscape.DESERT
	_pave(track)
	(track.get_node("Centerline") as Path3D).curve = curve()
	if not _has_room_for_pits(track):
		track.pit_length = 0.0
	return track


func _pave(track: Track) -> void:
	match surface:
		Surface.DIRT:
			track.road_surface = load("res://resources/surfaces/dirt.tres")
			track.road_color = DIRT_ROAD_COLOR
		Surface.SNOW:
			track.road_surface = load("res://resources/surfaces/snow.tres")
			track.ground_surface = load("res://resources/surfaces/deep_snow.tres")
			track.road_color = SNOW_ROAD_COLOR
			track.ground_color = SNOW_COLOR
			# La neige recouvre aussi le désert.
			(track.get_node("Scenery") as TrackScenery).landscape = TrackScenery.Landscape.WINTER


## Ce qui empêche de courir, en clair. Vide si le circuit est bon.
func problems() -> PackedStringArray:
	var shape: Curve3D = curve()
	var length: float = shape.get_baked_length()
	if length < LENGTHS.x or length > LENGTHS.y:
		return ["Longueur de %d m : restez entre %d et %d m." % [
			roundi(length), roundi(LENGTHS.x), roundi(LENGTHS.y)]]
	var line: TrackLine = TrackLine.new(shape, CHECK_SPACING, has_relief())
	# Les croisements se jugent vus du dessus : une piste ne passe jamais sous l'autre.
	var flat: Curve3D = shape.duplicate()
	TrackTools.flatten(flat)
	var flat_line: TrackLine = TrackLine.new(flat, CHECK_SPACING)
	var half: float = road_width * 0.5
	var result: PackedStringArray = TrackTools.find_problems(
			flat_line, half, _wall_distance(), TrackCrossing.find(flat_line))
	if has_relief() and not TrackCrossing.find(flat_line).is_empty():
		result.append("Un croisement demande un circuit plat : ramenez tous les points à 0 m.")
	for tangent: Vector3 in line.tangents:
		if absf(tangent.y) > MAX_SLOPE:
			result.append("Pente trop forte : %d %% au plus. Étalez la montée." % roundi(MAX_SLOPE * 100.0))
			break
	if has_relief() and _has_landslide(line):
		result.append("Un talus recouvre une autre portion de piste : écartez-les ou baissez la plus haute.")
	return result


func to_file(path: String) -> Error:
	var file: ConfigFile = ConfigFile.new()
	var values: Dictionary = _values()
	for key: String in values:
		file.set_value("circuit", key, values[key])
	return file.save(path)


func to_bytes() -> PackedByteArray:
	return SharedData.encode(FORMAT, VERSION, _values())


## Circuit reçu d'un ami, ou null si le fichier n'en est pas un.
static func from_bytes(bytes: PackedByteArray) -> CircuitDesign:
	return _from_values(SharedData.decode(bytes, FORMAT, VERSION))


## Renvoie null si le fichier est illisible ou abîmé.
static func from_file(path: String) -> CircuitDesign:
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK or not file.has_section("circuit"):
		return null
	var values: Dictionary = {}
	for key: String in file.get_section_keys("circuit"):
		values[key] = file.get_value("circuit", key)
	return _from_values(values)


func _values() -> Dictionary:
	return {"name": name, "points": points, "road_width": road_width,
			"runoff_width": runoff_width, "desert": is_desert, "surface": int(surface)}


## Renvoie null si l'essentiel manque. Le reste garde sa valeur d'origine.
static func _from_values(values: Dictionary) -> CircuitDesign:
	var result: CircuitDesign = CircuitDesign.new()
	var saved: Variant = values.get("points")
	var title: Variant = values.get("name")
	if saved is not PackedVector3Array or title is not String \
			or (title as String).strip_escapes().strip_edges().is_empty():
		return null
	var list: PackedVector3Array = saved
	if list.size() < MIN_POINTS or list.size() > MAX_POINTS:
		return null
	for i: int in list.size():
		if not list[i].is_finite():
			return null
		list[i] = clamped(list[i])
	result.name = (title as String).strip_escapes().strip_edges().left(MAX_NAME)
	result.points = list
	result.road_width = _number(values, "road_width", result.road_width, WIDTHS)
	result.runoff_width = _number(values, "runoff_width", result.runoff_width, RUNOFFS)
	var desert: Variant = values.get("desert")
	result.is_desert = desert is bool and desert
	var paving: Variant = values.get("surface")
	if paving is int and paving >= 0 and paving < Surface.size():
		result.surface = paving as Surface
	return result


static func clamped(point: Vector3) -> Vector3:
	return point.clamp(Vector3(-MAX_REACH, 0.0, -MAX_REACH),
			Vector3(MAX_REACH, MAX_HEIGHT, MAX_REACH))


static func _number(values: Dictionary, key: String, fallback: float, limits: Vector2) -> float:
	var value: Variant = values.get(key)
	return clampf(value, limits.x, limits.y) if value is float and is_finite(value as float) \
			else fallback


func _straighten(shape: Curve3D, index: int, along: Vector3) -> void:
	shape.set_point_in(index, -along * shape.get_point_in(index).length())
	shape.set_point_out(index, along * shape.get_point_out(index).length())


func _wall_distance() -> float:
	return road_width * 0.5 + 0.9 + runoff_width


func _has_room_for_pits(track: Track) -> bool:
	var line: TrackLine = TrackLine.new(
			(track.get_node("Centerline") as Path3D).curve, CHECK_SPACING, has_relief())
	for crossing: TrackCrossing in TrackCrossing.find(line):
		var reach: float = crossing.reach(_wall_distance() * 2.0)
		for passage: float in [crossing.first, crossing.second] as Array[float]:
			if passage + reach > track.pit_start \
					and passage - reach < track.pit_start + track.pit_length:
				return false
	return TrackTools.find_pit_problems(line, track.pit_start, track.pit_length).is_empty()


## Vrai si le talus d'une portion haute atteint une portion plus basse.
func _has_landslide(line: TrackLine) -> bool:
	var gap: float = _wall_distance() * 2.0
	for i: int in range(0, line.count, CHECK_STEP):
		for j: int in range(i + CHECK_STEP, line.count, CHECK_STEP):
			var drop: float = absf(line.positions[i].y - line.positions[j].y)
			var needed: float = gap + drop * Track.EMBANKMENT_SLOPE
			var along: float = (j - i) * line.spacing
			if drop < 1.0 or minf(along, line.length - along) < needed * PI * 0.5 + 10.0:
				continue
			var between: Vector3 = line.positions[i] - line.positions[j]
			if Vector2(between.x, between.z).length() < needed:
				return true
	return false
