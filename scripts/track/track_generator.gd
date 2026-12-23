class_name TrackGenerator
extends RefCounted
## Dessine un circuit à partir d'un numéro : le même numéro donne toujours le même tracé.

const TRACK_SCENE: String = "res://scenes/track.tscn"
const MAX_NUMBER: int = 999999
const MAX_ATTEMPTS: int = 300
## Ligne droite autour du départ, pour la grille et les stands (m).
const STRAIGHT_BEFORE: float = 66.0
const STRAIGHT_AFTER: float = 126.0
## Taille et irrégularité de la boucle.
const LOOP_RADII: Vector2 = Vector2(125.0, 210.0)
const CORNER_COUNTS: Vector2i = Vector2i(6, 11)
const CORNER_REACH: Vector2 = Vector2(0.5, 1.45)
const LENGTHS: Vector2 = Vector2(900.0, 2400.0)
## Virage le plus serré accepté (m).
const MIN_RADIUS: float = 17.0
## Rotation totale minimale (tours) : un ovale en fait exactement un.
const MIN_TURNING: float = 1.5
const SEED_SPREAD: int = 2654435761
const CHECK_SPACING: float = 4.0
const DESERT_COLOR: Color = Color(0.72, 0.52, 0.33)


static func generate(number: int) -> Track:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	# Étalé : des numéros voisins donneraient sinon des tracés qui se ressemblent.
	random.seed = number * SEED_SPREAD
	var track: Track = (load(TRACK_SCENE) as PackedScene).instantiate()
	track.display_name = "Aléatoire n° %d" % number
	track.road_width = random.randi_range(22, 28) * 0.5
	track.runoff_width = random.randi_range(8, 14) * 0.5
	if random.randf() < 0.4:
		track.ground_color = DESERT_COLOR
		(track.get_node("Scenery") as TrackScenery).landscape = TrackScenery.Landscape.DESERT
	(track.get_node("Scenery") as TrackScenery).layout_seed = number
	(track.get_node("Centerline") as Path3D).curve = _find_curve(random, track)
	return track


## Essaie des tracés jusqu'à en trouver un que l'éditeur accepterait sans avertissement.
static func _find_curve(random: RandomNumberGenerator, track: Track) -> Curve3D:
	for attempt: int in MAX_ATTEMPTS:
		var curve: Curve3D = _draw(random, 1.0)
		if _is_good(curve, track):
			return curve
	return _draw(random, 0.0)


## `wildness` : 0 = boucle régulière, 1 = virages très variés.
static func _draw(random: RandomNumberGenerator, wildness: float) -> Curve3D:
	var radius: float = random.randf_range(LOOP_RADII.x, LOOP_RADII.y)
	var side: float = 1.0 if random.randf() < 0.5 else -1.0
	var middle: float = (STRAIGHT_AFTER - STRAIGHT_BEFORE) * 0.5
	var center: Vector3 = Vector3(side * radius, 0.0, middle)
	# Angle occupé par la ligne droite, vu du centre, avec la place de tourner.
	var gap: float = atan2(STRAIGHT_AFTER - middle, radius) + 0.55
	var count: int = random.randi_range(CORNER_COUNTS.x, CORNER_COUNTS.y)
	var curve: Curve3D = Curve3D.new()
	curve.add_point(Vector3.ZERO)
	curve.add_point(Vector3(0.0, 0.0, STRAIGHT_AFTER))
	for i: int in count:
		var angle: float = lerpf(gap, TAU - gap, float(i) / (count - 1))
		angle += random.randf_range(-0.12, 0.12) * wildness
		var reach: float = random.randf_range(CORNER_REACH.x, CORNER_REACH.y)
		reach = radius * lerpf(1.0, reach, wildness)
		curve.add_point(center + Vector3(-side * cos(angle), 0.0, sin(angle)) * reach)
	curve.add_point(Vector3(0.0, 0.0, -STRAIGHT_BEFORE))
	curve.closed = true
	curve = TrackTools.smoothed(curve)
	# La ligne droite le reste jusqu'à ses deux bouts.
	for i: int in [1, curve.point_count - 1] as Array[int]:
		curve.set_point_in(i, Vector3.FORWARD * curve.get_point_in(i).length())
		curve.set_point_out(i, Vector3.BACK * curve.get_point_out(i).length())
	return curve


static func _is_good(curve: Curve3D, track: Track) -> bool:
	var length: float = curve.get_baked_length()
	if length < LENGTHS.x or length > LENGTHS.y:
		return false
	var line: TrackLine = TrackLine.new(curve, CHECK_SPACING)
	var turning: float = 0.0
	for curvature: float in line.curvatures:
		turning += absf(curvature) * line.spacing
		if absf(curvature) > 1.0 / MIN_RADIUS:
			return false
	if turning < MIN_TURNING * TAU:
		return false
	var half: float = track.road_width * 0.5
	var wall: float = half + track.curb_width + track.runoff_width
	return TrackTools.find_problems(line, half, wall).is_empty() \
			and TrackTools.find_pit_problems(line, track.pit_start, track.pit_length).is_empty()
