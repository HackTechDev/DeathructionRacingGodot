@tool
class_name Track
extends Node3D
## Circuit généré depuis la courbe du nœud `Centerline`.
##
## Pour l'éditer : sélectionner `Centerline` et déplacer, ajouter ou supprimer des points
## dans la vue 3D. Le premier point est la ligne de départ. Le circuit se reconstruit
## tout seul, et la courbe reste fermée. Elle reste à plat aussi, sauf si `has_relief` est
## coché : les points peuvent alors monter, jamais sous y = 0. Les boutons de l'inspecteur de ce nœud
## et ses avertissements aident à obtenir un tracé correct.

const GRASS_MARGIN: float = 250.0
const WALL_THICKNESS: float = 0.4
## Largeur du talus par mètre de hauteur.
const EMBANKMENT_SLOPE: float = 1.3
## Hauteurs (m) : la route dépasse de peu l'herbe, sans marche sensible pour les roues.
const ROAD_HEIGHT: float = 0.03
const CURB_HEIGHT: float = 0.055
const CROSSING_LIFT: float = 0.012
const CROSSING_GROUP: StringName = &"track_crossings"
## Délai de reconstruction dans l'éditeur, pour rester fluide pendant un déplacement (s).
const ICE_GROUP: StringName = &"track_ice"
## Largeur d'une plaque de verglas (m) : elle laisse toujours de quoi passer à côté.
const ICE_WIDTH: float = 5.0
const CLIMB_GROUP: StringName = &"track_climb"
const FINISH_GROUP: StringName = &"track_finish_lines"
const EDITOR_REBUILD_DELAY: float = 0.2

## Nom affiché dans le menu.
@export var display_name: String = "Circuit"
@export_multiline var description: String = ""

@export_range(6.0, 30.0, 0.5, "suffix:m") var road_width: float = 12.0: set = _set_road_width
@export_range(0.2, 3.0, 0.1, "suffix:m") var curb_width: float = 0.9: set = _set_curb_width
## Bande d'herbe entre la bordure et le mur.
@export_range(0.0, 30.0, 0.5, "suffix:m") var runoff_width: float = 6.0: set = _set_runoff_width
@export_range(0.5, 5.0, 0.1, "suffix:m") var wall_height: float = 1.1: set = _set_wall_height
## Longueur des tronçons générés.
@export_range(0.5, 10.0, 0.5, "suffix:m") var segment_length: float = 2.0: set = _set_segment_length
## Rayon sous lequel les bordures deviennent rouges et blanches.
@export_range(20.0, 500.0, 5.0, "suffix:m") var curb_radius: float = 150.0: set = _set_curb_radius

## Côtes et virages relevés. Sinon, l'éditeur ramène tous les points à y = 0.
@export var has_relief: bool = false: set = _set_has_relief

## Revêtement de la route : bitume si vide.
@export var road_surface: SurfaceType: set = _set_road_surface
@export var road_color: Color = Color(0.27, 0.27, 0.29): set = _set_road_color
## Pointillés entre deux voies.
@export var has_center_line: bool = false: set = _set_has_center_line
## Bitume luisant après l'averse : le ciel et les lumières s'y reflètent, sans rien changer
## à l'adhérence.
@export var is_glossy: bool = false: set = _set_is_glossy

## Couleur du terrain autour de la piste.
@export var ground_color: Color = Color(0.4, 0.557, 0.314): set = _set_ground_color
## Revêtement hors de la route : herbe si vide.
@export var ground_surface: SurfaceType
## Plaques de verglas : distance depuis la ligne, écart vers la gauche et longueur (m).
@export var ice_patches: PackedVector3Array = []: set = _set_ice_patches

@export_group("Balade")
## Dossier des ciels de la soirée, dans `resources/skies/`.
@export var evening: String = "soir"

@export_group("Édition")
@export_tool_button("Arrondir toute la courbe", "Curve3D") var smooth_action: Callable = _smooth_curve
@export_tool_button("Inverser le sens", "Reload") var reverse_action: Callable = _reverse_curve

@export_group("Stands")
## Début et longueur des stands après la ligne de départ. Une longueur nulle les supprime.
@export_range(0.0, 300.0, 1.0, "suffix:m") var pit_start: float = 20.0: set = _set_pit_start
@export_range(0.0, 200.0, 1.0, "suffix:m") var pit_length: float = 86.0: set = _set_pit_length

@export_group("Course")
## Course de côte : distance de l'arrivée depuis le départ. La courbe reste fermée, mais la route
## s'arrête un peu plus loin ; le retour est fictif. 0 = circuit.
@export_range(0.0, 5000.0, 1.0, "suffix:m") var course_length: float = 0.0: set = _set_course_length
## Distance visée entre deux checkpoints.
@export_range(20.0, 300.0, 5.0, "suffix:m") var checkpoint_spacing: float = 80.0
@export_group("Grille de départ")
@export_range(4.0, 20.0, 0.5, "suffix:m") var grid_spacing: float = 8.0
@export_range(0.0, 6.0, 0.1, "suffix:m") var grid_side_offset: float = 2.8

## Vrai si l'on roule où l'on veut, sans murs ni sens de marche. Se choisit avant l'entrée en
## scène, par `open_for_ride()`.
var is_open_world: bool = false
var line: TrackLine
## Croisements à niveau. Toujours vide avec du relief.
var crossings: Array[TrackCrossing] = []

var _rebuild_queued: bool = false
var _problems: PackedStringArray = []

## Herbe du terrain, commune au sol plat et aux talus.
var _lawn: StandardMaterial3D
var _turf: Turf

@onready var _centerline: Path3D = $Centerline
@onready var pit_lane: PitLane = $PitLane
@onready var _road: SurfaceBody = $Road
@onready var _curbs: SurfaceBody = $Curbs
@onready var _walls: StaticBody3D = $Walls
@onready var _grass: SurfaceBody = $Grass
@onready var _slopes: SurfaceBody = $Slopes
@onready var _gantry: Node3D = $Gantry
@onready var _scenery: TrackScenery = $Scenery
@onready var _props: TrackProps = $Props


func _ready() -> void:
	_centerline.curve_changed.connect(_queue_rebuild)
	_scenery.changed.connect(_queue_rebuild)
	_props.changed.connect(_queue_rebuild)
	rebuild()


## La scène n'enregistre que la courbe et les réglages : tout le reste est généré.
func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		_clear_generated()
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		rebuild()


func _get_configuration_warnings() -> PackedStringArray:
	return _problems


func rebuild() -> void:
	_rebuild_queued = false
	var curve: Curve3D = _centerline.curve
	if not curve or curve.point_count < 3:
		_problems = ["La courbe de Centerline doit avoir au moins 3 points."]
		update_configuration_warnings()
		return
	if Engine.is_editor_hint():
		if has_relief:
			curve.closed = true
		else:
			TrackTools.flatten(curve)
	line = TrackLine.new(_centerline.curve, segment_length, has_relief, course_length)
	crossings.clear()
	if not has_relief:
		crossings = TrackCrossing.find(line)
	var half: float = road_width * 0.5
	_build_road(half)
	_build_curbs(half)
	_build_walls(wall_distance())
	pit_lane.build(line, pit_start, pit_length, half + curb_width, wall_distance())
	_build_crossings()
	_lawn = null
	_build_slopes()
	_build_ice()
	_fit_grass()
	_place_gantry(wall_distance() + 1.0)
	_build_course_ends()
	_scenery.build(line, wall_distance() + 0.4, pit_lane)
	_sow_turf()
	_props.build(line, half + curb_width, wall_distance(),
			func(place: Vector3, offset: float) -> bool:
				return not line.has_road(offset) \
						or is_crossed(place, offset, half + curb_width + 1.0))
	if Engine.is_editor_hint():
		_problems = TrackTools.find_problems(line, half, wall_distance(), crossings)
		_problems.append_array(TrackTools.find_pit_problems(line, pit_start, pit_length))
		update_configuration_warnings()


## Emplacement au sol, face à la piste. `side` : écart vers la gauche (m).
func ground_transform(offset: float, side: float = 0.0) -> Transform3D:
	var forward: Vector3 = line.direction_at(offset)
	var left: Vector3 = line.side_at(offset)
	var up: Vector3 = forward.cross(left).normalized()
	var ground: Vector3 = line.position_at(offset) + left * side + Vector3.UP * ROAD_HEIGHT
	return global_transform * Transform3D(Basis(up.cross(forward), up, forward), ground)


## Place sur la grille : 0 = pole position. Les places alternent gauche et droite.
func grid_transform(slot: int) -> Transform3D:
	var side: float = grid_side_offset if slot % 2 == 0 else -grid_side_offset
	return ground_transform(-(slot + 1) * grid_spacing, side)


func offset_of(world_position: Vector3) -> float:
	return line.closest_offset(to_local(world_position))


## Variante rapide pour suivre une voiture dont on connaît l'offset précédent.
func offset_near(world_position: Vector3, hint: float) -> float:
	return line.closest_offset_near(to_local(world_position), hint)


## Distances des checkpoints, régulièrement espacés. Le premier est la ligne de départ.
func checkpoint_offsets() -> PackedFloat32Array:
	var count: int = maxi(roundi(line.finish() / checkpoint_spacing), 3)
	var offsets: PackedFloat32Array = []
	if is_climb():
		# Le dernier est l'arrivée.
		for i: int in count + 1:
			offsets.append(line.course * i / count)
		return offsets
	for i: int in count:
		offsets.append(line.length * i / count)
	return offsets


## Empreinte du tracé : elle change si la course n'est plus comparable.
## Utilisable avant que le circuit soit dans la scène.
func signature() -> int:
	var curve: Curve3D = ($Centerline as Path3D).curve
	var shape: PackedVector3Array = []
	for i: int in curve.point_count:
		shape.append(curve.get_point_position(i))
		shape.append(curve.get_point_in(i))
		shape.append(curve.get_point_out(i))
	var values: Array = [shape, road_width, curb_width, runoff_width]
	# Ajouté seulement s'il change : les records sur bitume restent valables.
	if road_surface:
		values.append(road_surface.grip)
	if not ice_patches.is_empty():
		values.append(ice_patches)
	if course_length > 0.0:
		values.append(course_length)
	return hash(values)


## Adhérence de la route par rapport au bitume. Utilisable hors de la scène.
func road_grip() -> float:
	return road_surface.grip if road_surface else 1.0


## Vrai si un lampadaire se dresse ici, la nuit.
func has_lamp(_offset: float) -> bool:
	return true


## Écart entre les voitures d'une balade, par rapport à une route de campagne.
func traffic_spacing() -> float:
	return 1.0


## Musique d'une balade ici.
func ride_tune() -> MusicBank.Tune:
	return MusicBank.Tune.RIDE


## Règles d'une balade ici. À appeler avant d'ajouter le circuit à la scène.
func open_for_ride() -> RaceMode:
	return RideMode.new()


## Monde ouvert : place sur la route la plus proche, dans le sens où regarde `pose`.
func road_near(pose: Transform3D) -> Transform3D:
	return ground_transform(offset_of(pose.origin))


## Monde ouvert : vrai si une voiture ne peut plus revenir seule.
func is_lost(_world_position: Vector3) -> bool:
	return false


## Rues à dessiner sur le plan, en plus du circuit.
func side_streets() -> Array[PackedVector3Array]:
	return []


## Vrai pour une course de côte, du bas au sommet.
func is_climb() -> bool:
	return course_length > 0.0


## Vrai si la route est en terre ou en neige : on y roule en pneus terre.
func is_loose() -> bool:
	return road_surface != null and road_surface.is_loose


## Distance de `from` à `to` par le plus court chemin sur la boucle, positive vers l'avant.
func signed_distance(from: float, to: float) -> float:
	return wrapf(to - from, -line.length * 0.5, line.length * 0.5)


## Écart d'une position au milieu de piste, à l'offset donné. Positif vers la gauche.
func lateral_of(world_position: Vector3, offset: float) -> float:
	return (to_local(world_position) - line.position_at(offset)).dot(line.left_at(offset))


## Vrai si la position est entre les murs, à la hauteur de l'offset donné.
func is_inside(world_position: Vector3, offset: float) -> bool:
	var gap: Vector3 = to_local(world_position) - line.position_at(offset)
	return Vector2(gap.x, gap.z).length() <= wall_distance()


## Écart entre le milieu de piste et le mur (m).
func wall_distance() -> float:
	return road_width * 0.5 + curb_width + runoff_width


## Vrai si un point au bord de la piste, à cet offset, empiète sur la branche qui la croise.
## Il est donné dans le repère du circuit.
func is_crossed(place: Vector3, offset: float, half_width: float) -> bool:
	for crossing: TrackCrossing in crossings:
		if crossing.blocks(line, place, offset, half_width):
			return true
	return false


## Recule une place de départ ou de retour hors d'un croisement.
func clear_offset(offset: float) -> float:
	for crossing: TrackCrossing in crossings:
		for passage: float in [crossing.first, crossing.second] as Array[float]:
			var gap: float = signed_distance(passage, offset)
			if absf(gap) < TrackCrossing.RESPAWN_GAP:
				return passage - TrackCrossing.RESPAWN_GAP
	return offset


func _build_road(half: float) -> void:
	var profile: PackedVector2Array = [Vector2(half, ROAD_HEIGHT), Vector2(-half, ROAD_HEIGHT)]
	_set_meshes(_road, [TrackStrip.build(line, profile, _plain_color, 0, 0, _is_roadless)])
	var surface: MeshInstance3D = _road.get_node("Mesh0")
	var material: ShaderMaterial = SurfaceLook.plain_of(surface)
	material.set_shader_parameter("half_width", half)
	material.set_shader_parameter("track_length", line.length)
	material.set_shader_parameter("finish_offset", line.course)
	material.set_shader_parameter("asphalt", road_color)
	material.set_shader_parameter("has_edge_lines", road_surface == null)
	material.set_shader_parameter("has_center_line", has_center_line)
	material.set_shader_parameter("is_glossy", is_glossy)
	if not Engine.is_editor_hint():
		SurfaceLook.dress(surface, material, RoadMaterial.build(self))
		_add_finish_lines()
	if road_surface:
		_road.surface = road_surface


## Damiers de la route réaliste : le shader d'origine dessine les siens.
func _add_finish_lines() -> void:
	for child: Node in _road.get_children():
		if child.is_in_group(FINISH_GROUP):
			child.free()
	for offset: float in ([0.0, line.course] if is_climb() else [0.0]) as Array[float]:
		var part: MeshInstance3D = RoadMaterial.finish_line(road_width, is_glossy)
		part.add_to_group(FINISH_GROUP)
		_road.add_child(part)
		part.transform = global_transform.affine_inverse() * ground_transform(offset) \
				* Transform3D(Basis.IDENTITY, Vector3.UP * RoadMaterial.LINE_LIFT)
		SurfaceLook.dress(part, null, part.mesh.surface_get_material(0))


func _build_curbs(half: float) -> void:
	var left: PackedVector2Array = [
		Vector2(half + curb_width, 0.0),
		Vector2(half + curb_width * 0.7, CURB_HEIGHT),
		Vector2(half, ROAD_HEIGHT),
	]
	_set_meshes(_curbs, [
		TrackStrip.build(line, left, _curb_color, 0, 0, _is_open.bind(half + curb_width, half + curb_width)),
		TrackStrip.build(line, TrackStrip.mirrored(left), _curb_color, 0, 0,
				_is_open.bind(-half - curb_width, half + curb_width)),
	])


func _build_walls(inner: float) -> void:
	var left: PackedVector2Array = [
		Vector2(inner + WALL_THICKNESS, 0.0),
		Vector2(inner + WALL_THICKNESS, wall_height),
		Vector2(inner, wall_height),
		Vector2(inner, 0.0),
	]
	_set_meshes(_walls, [
		TrackStrip.build(line, left, _wall_color, 0, 0, _is_open.bind(inner, inner)),
		TrackStrip.build(line, TrackStrip.mirrored(left), _wall_color, 0, 0,
				_is_open.bind(-inner, inner)),
	])
	if Engine.is_editor_hint():
		return
	var concrete: StandardMaterial3D = SurfaceRelief.wall()
	for i: int in 2:
		(_walls.get_node("Mesh%d" % i) as MeshInstance3D).material_override = concrete


## Vrai si un tronçon, à l'écart `side` du milieu, barrerait l'autre branche d'un croisement.
## Celui qui n'y entre qu'à moitié reste : il ferme l'angle entre les deux murs.
func _is_open(index: int, side: float, half_width: float) -> bool:
	if _is_roadless(index):
		return true
	for step: int in 2:
		if not is_crossed(TrackStrip.point_beside(line, index + step, side),
				(index + step) * line.spacing, half_width):
			return false
	return true


func _is_roadless(index: int) -> bool:
	return not line.has_road((index + 0.5) * line.spacing)


## Marquage au sol, un cheveu au-dessus des deux routes. Pas enregistré dans la scène.
func _build_crossings() -> void:
	for child: Node in get_children():
		if child.is_in_group(CROSSING_GROUP):
			child.free()
	for crossing: TrackCrossing in crossings:
		var along: Vector3 = line.direction_at(crossing.first)
		var across: Vector3 = line.direction_at(crossing.second)
		var reach: float = road_width * 0.5 / sin(crossing.angle)
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(Vector3.UP)
		var corners: Array[Vector3] = [along + across, along - across, -along - across, across - along]
		# Face visible vers le haut, quel que soit le sens du croisement.
		if along.cross(across).y < 0.0:
			corners.reverse()
		for i: int in [0, 1, 2, 0, 2, 3] as Array[int]:
			var corner: Vector3 = corners[i] * reach
			tool.set_uv(Vector2(corner.dot(along), corner.dot(Vector3.UP.cross(along))))
			tool.add_vertex(corner)
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = tool.commit()
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = preload("res://resources/materials/crossing.gdshader")
		part.material_override = material
		part.position = crossing.place + Vector3.UP * (ROAD_HEIGHT + CROSSING_LIFT)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_to_group(CROSSING_GROUP)
		add_child(part)


## Verglas posé sur la route. Pas enregistré dans la scène.
func _build_ice() -> void:
	for child: Node in get_children():
		if child.is_in_group(ICE_GROUP):
			child.free()
	for spot: Vector3 in ice_patches:
		var patch: GroundPatch = GroundPatch.new()
		patch.is_round = false
		patch.size = Vector2(ICE_WIDTH, spot.z)
		patch.surface = preload("res://resources/surfaces/ice.tres")
		patch.material = preload("res://resources/materials/ice.tres")
		patch.transform = global_transform.affine_inverse() * ground_transform(spot.x, spot.y)
		patch.add_to_group(ICE_GROUP)
		add_child(patch)


## Côte : un mur ferme la route à chaque bout, et un second portique marque l'arrivée.
func _build_course_ends() -> void:
	for child: Node in get_children():
		if child.is_in_group(CLIMB_GROUP):
			child.free()
	if not is_climb():
		return
	for offset: float in [line.length - TrackLine.START_ROOM + 1.0,
			line.course + TrackLine.END_ROOM - 1.0] as Array[float]:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(wall_distance() * 2.0 + 1.0, wall_height * 2.5, WALL_THICKNESS)
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = box
		part.material_override = SurfaceRelief.wall(Color.WHITE, true)
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = box.create_convex_shape()
		var wall: StaticBody3D = StaticBody3D.new()
		wall.add_child(part)
		wall.add_child(shape)
		wall.transform = global_transform.affine_inverse() * ground_transform(offset)
		wall.position.y += box.size.y * 0.4
		wall.add_to_group(CLIMB_GROUP)
		add_child(wall)
	var finish: Node3D = _gantry.duplicate()
	var forward: Vector3 = line.left_at(line.course).cross(Vector3.UP)
	finish.transform = Transform3D(
			Basis(line.left_at(line.course), Vector3.UP, forward), line.position_at(line.course))
	finish.add_to_group(CLIMB_GROUP)
	add_child(finish)


## Affecte à un corps ses maillages (Mesh0, Mesh1…) et les collisions identiques.
func _set_meshes(body: StaticBody3D, meshes: Array[ArrayMesh]) -> void:
	for i: int in meshes.size():
		(body.get_node("Mesh%d" % i) as MeshInstance3D).mesh = meshes[i]
		(body.get_node("Shape%d" % i) as CollisionShape3D).shape = meshes[i].create_trimesh_shape()


## Avec du relief, l'herbe entre la bordure et le mur suit la piste, et un talus la relie
## au terrain. Ces nœuds ne sont pas enregistrés dans la scène.
func _build_slopes() -> void:
	for child: Node in _slopes.get_children():
		child.free()
	if not has_relief:
		return
	var inner: float = road_width * 0.5 + curb_width
	for side: float in [1.0, -1.0] as Array[float]:
		var profile: PackedVector2Array = [Vector2(wall_distance(), 0.0), Vector2(inner, 0.0)]
		if side < 0.0:
			profile = TrackStrip.mirrored(profile)
		var runoff: ArrayMesh = TrackStrip.build(line, profile, _plain_color)
		_add_slope(runoff)
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = runoff.create_trimesh_shape()
		_slopes.add_child(shape)
		if side > 0.0 and is_climb():
			# Sans route, le retour est une crête couverte d'herbe.
			var ridge: PackedVector2Array = [
				Vector2(wall_distance() + 1.0, 0.0), Vector2(-wall_distance() - 1.0, 0.0)]
			_add_slope(TrackStrip.build(line, ridge, _plain_color, 0, 0,
					func(index: int) -> bool: return not _is_roadless(index)))
		_build_bank(side)


## Terrain au pied du mur, de ce côté.
func _build_bank(side: float) -> void:
	_add_slope(TrackStrip.build_embankment(
			line, side * (wall_distance() + WALL_THICKNESS), EMBANKMENT_SLOPE, Color.WHITE))


func _add_slope(mesh: ArrayMesh) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	_slopes.add_child(part)
	_dress_ground(part)


## Vrai si le terrain est en herbe, et non en sable, en neige ou en ville.
func is_grassy() -> bool:
	return not ground_surface and _scenery.landscape == TrackScenery.Landscape.COUNTRYSIDE


## Herbe réaliste, ou l'aplat d'origine.
func _dress_ground(part: MeshInstance3D) -> void:
	var plain: Material = SurfaceLook.plain_of(_grass.get_node("Mesh0") as MeshInstance3D)
	if not is_grassy():
		part.material_override = plain
		return
	if not _lawn:
		_lawn = GrassMaterial.build(ground_color)
	SurfaceLook.dress(part, plain, _lawn)


func _fit_grass() -> void:
	if ground_surface:
		_grass.surface = ground_surface
		_slopes.surface = ground_surface
	var bounds: AABB = AABB(line.positions[0], Vector3.ZERO)
	for point: Vector3 in line.positions:
		bounds = bounds.expand(point)
	var size: Vector2 = Vector2(bounds.size.x, bounds.size.z) + Vector2.ONE * GRASS_MARGIN * 2.0
	var center: Vector3 = bounds.get_center()
	_grass.position = Vector3(center.x, 0.0, center.z)
	var ground: MeshInstance3D = _grass.get_node("Mesh0")
	ground.mesh = GrassMaterial.plane(size)
	(SurfaceLook.plain_of(ground) as ShaderMaterial).set_shader_parameter("ground", ground_color)
	_dress_ground(ground)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(size.x, 10.0, size.y)
	var shape: CollisionShape3D = _grass.get_node("Shape0")
	shape.shape = box
	shape.position.y = -5.0


## Herbe en volume au bord de la route. L'éditeur s'en passe, pour rester fluide.
func _sow_turf() -> void:
	if Engine.is_editor_hint():
		return
	if not _turf:
		_turf = Turf.new()
		add_child(_turf)
	_turf.sow(self)


## Portique au-dessus de la ligne de départ, poteaux derrière les murs.
func _place_gantry(half_span: float) -> void:
	var forward: Vector3 = line.direction_at(0.0)
	_gantry.transform = Transform3D(
			Basis(Vector3.UP.cross(forward).normalized(), Vector3.UP, forward), line.position_at(0.0))
	($Gantry/PostLeft as Node3D).position.x = half_span
	($Gantry/PostRight as Node3D).position.x = -half_span
	($Gantry/Beam as Node3D).scale.x = half_span * 2.0


func _plain_color(_index: int) -> Color:
	return Color.WHITE


func _curb_color(index: int) -> Color:
	if line.max_curvature_around(index, 12.0) < 1.0 / curb_radius:
		return Color(0.5, 0.5, 0.5)
	return Color(0.8, 0.06, 0.05) if index % 2 == 0 else Color(0.95, 0.95, 0.95)


func _wall_color(index: int) -> Color:
	return Color(0.75, 0.77, 0.8) if index % 4 < 2 else Color(0.2, 0.32, 0.55)


func _clear_generated() -> void:
	for body: StaticBody3D in [_road, _curbs, _walls, _grass] as Array[StaticBody3D]:
		for child: Node in body.get_children():
			if child is MeshInstance3D:
				(child as MeshInstance3D).mesh = null
			elif child is CollisionShape3D:
				(child as CollisionShape3D).shape = null
	pit_lane.clear()
	for child: Node in _slopes.get_children():
		child.free()
	($Grass/Shape0 as Node3D).position = Vector3.ZERO
	_grass.position = Vector3.ZERO
	_gantry.transform = Transform3D.IDENTITY
	($Gantry/PostLeft as Node3D).position.x = 0.0
	($Gantry/PostRight as Node3D).position.x = 0.0
	($Gantry/Beam as Node3D).scale.x = 1.0


## Regroupe les modifications d'une même image en une seule reconstruction.
func _queue_rebuild() -> void:
	if not is_node_ready() or _rebuild_queued:
		return
	_rebuild_queued = true
	if Engine.is_editor_hint():
		get_tree().create_timer(EDITOR_REBUILD_DELAY).timeout.connect(rebuild)
	else:
		rebuild.call_deferred()


func _smooth_curve() -> void:
	_replace_curve("Arrondir le circuit", TrackTools.smoothed(_centerline.curve))


func _reverse_curve() -> void:
	_replace_curve("Inverser le circuit", TrackTools.reversed(_centerline.curve))


## Change la courbe avec possibilité d'annuler (Ctrl+Z) dans l'éditeur.
func _replace_curve(action: String, curve: Curve3D) -> void:
	if not Engine.is_editor_hint():
		_centerline.curve = curve
		return
	# Par son nom : EditorInterface n'existe pas dans un jeu exporté.
	var undo: Object = Engine.get_singleton("EditorInterface").call("get_editor_undo_redo")
	undo.call("create_action", action)
	undo.call("add_do_property", _centerline, "curve", curve)
	undo.call("add_undo_property", _centerline, "curve", _centerline.curve)
	undo.call("commit_action")


func _set_road_width(value: float) -> void:
	road_width = value
	_queue_rebuild()


func _set_curb_width(value: float) -> void:
	curb_width = value
	_queue_rebuild()


func _set_runoff_width(value: float) -> void:
	runoff_width = value
	_queue_rebuild()


func _set_wall_height(value: float) -> void:
	wall_height = value
	_queue_rebuild()


func _set_segment_length(value: float) -> void:
	segment_length = value
	_queue_rebuild()


func _set_curb_radius(value: float) -> void:
	curb_radius = value
	_queue_rebuild()


func _set_pit_start(value: float) -> void:
	pit_start = value
	_queue_rebuild()


func _set_pit_length(value: float) -> void:
	pit_length = value
	_queue_rebuild()


func _set_has_relief(value: bool) -> void:
	has_relief = value
	_queue_rebuild()


func _set_road_surface(value: SurfaceType) -> void:
	road_surface = value
	_queue_rebuild()


func _set_road_color(value: Color) -> void:
	road_color = value
	_queue_rebuild()


func _set_has_center_line(value: bool) -> void:
	has_center_line = value
	_queue_rebuild()


func _set_is_glossy(value: bool) -> void:
	is_glossy = value
	_queue_rebuild()


func _set_course_length(value: float) -> void:
	course_length = value
	_queue_rebuild()


func _set_ice_patches(value: PackedVector3Array) -> void:
	ice_patches = value
	_queue_rebuild()


func _set_ground_color(value: Color) -> void:
	ground_color = value
	_queue_rebuild()
