@tool
class_name CityTrack
extends SeaTrack
## Ville balnéaire : front de mer, grand pont, tours et marina. Une course suit la boucle,
## entre ses murs ; en balade, toute la ville s'ouvre.

const SHALLOWS: PackedFloat32Array = [-5.0, 0.0, 6.0, 14.0, 34.0, 80.0]
const SHALLOWS_HEIGHT: float = 0.06
const WALL_COLORS: PackedColorArray = [Color(0.93, 0.88, 0.84), Color(0.9, 0.78, 0.78)]
## Une voiture tombée à l'eau s'enfonce de cette hauteur, et ne revient pas seule (m).
const SEA_DEPTH: float = 5.0
const LOST_HEIGHT: float = -0.8
## Pas de lampadaire au milieu d'une rue (m).
const LAMP_CLEARANCE: float = CityStreets.HALF_WIDTH + 2.0
## Les voitures ne voient pas la même chose que la caméra : un palmier ne la gêne pas.
const CAR_LAYER: int = 2

## Pont basculant, ou null.
var span: DrawSpan

var _streets: CityStreets
## Bitume réaliste des rues, avec ou sans lignes.
var _bitumen: Dictionary[bool, StandardMaterial3D] = {}


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		var folder: Node = get_node(^"Streets")
		folder.child_entered_tree.connect(_watch_street)
		folder.child_exiting_tree.connect(func(_street: Node) -> void: _queue_rebuild())
		for street: Node in folder.get_children():
			_watch_street(street)
		child_entered_tree.connect(_watch_landmark)
		child_exiting_tree.connect(_watch_landmark)
		for landmark: Node in find_children("*", "Marker3D", true, false):
			_watch_landmark(landmark)
	else:
		add_child(CoastSounds.new(self, false))
		add_child(CityLife.new())


## Dans l'éditeur, chaque retouche d'une rue redessine la ville.
func _watch_street(street: Node) -> void:
	var path: Path3D = street as Path3D
	if not path:
		return
	path.set_notify_local_transform(true)
	if not path.curve_changed.is_connected(_queue_rebuild):
		path.curve_changed.connect(_queue_rebuild)
	_queue_rebuild()


func _watch_landmark(node: Node) -> void:
	if node is not CityLandmark and node is not CityDrawbridge:
		return
	var changed: Signal = Signal(node, &"changed")
	if not changed.is_connected(_queue_rebuild):
		changed.connect(_queue_rebuild)
	_queue_rebuild()


func open_for_ride() -> RaceMode:
	is_open_world = true
	return CityRideMode.new()


## Plan des rues, refait si le circuit change.
func streets() -> CityStreets:
	if not _streets or _streets.line != line:
		_streets = CityStreets.new(line, _street_curves())
		for marker: Node in find_children("*", "Marker3D", true, false):
			if marker is CityDrawbridge:
				_streets.add_drawbridge((marker as CityDrawbridge).position)
	return _streets


## Une rue du nœud `Streets` : la modifier dans l'éditeur refait la ville.
func _street_curves() -> Array[Curve3D]:
	var curves: Array[Curve3D] = []
	for child: Node in get_node(^"Streets").get_children():
		var path: Path3D = child as Path3D
		if not path or not path.curve:
			continue
		# La courbe est lue dans le repère du circuit.
		var curve: Curve3D = path.curve.duplicate()
		for i: int in curve.point_count:
			curve.set_point_position(i, path.transform * curve.get_point_position(i))
			curve.set_point_in(i, path.basis * curve.get_point_in(i))
			curve.set_point_out(i, path.basis * curve.get_point_out(i))
		curves.append(curve)
	return curves


func rebuild() -> void:
	_streets = null
	super()
	span = null
	if streets().draw_road >= 0:
		var place: Transform3D = streets().draw_place()
		span = DrawSpan.new(place.origin.y)
		span.transform = place
		span.add_to_group(NODE_GROUP)
		add_child(span)
	if not is_open_world:
		return
	var scenery: CityScenery = _scenery as CityScenery
	_add_body([scenery.solids.build()], null)
	_add_body([scenery.small_solids.build()], null).collision_layer = CAR_LAYER


## Le décor généré, avec ses rues et ses objets.
func get_scenery() -> CityScenery:
	return _scenery as CityScenery


func road_near(pose: Transform3D) -> Transform3D:
	var place: Transform3D = streets().lane_near(global_transform.affine_inverse() * pose)
	# Jamais sur le pont pendant qu'il bouge.
	if span and not span.is_passable():
		var spot: Vector3 = span.transform.affine_inverse() * place.origin
		if absf(spot.x) < DrawSpan.WIDTH and absf(spot.z) < DrawSpan.GATE:
			var side: float = 1.0 if spot.z > 0.0 else -1.0
			place = streets().lane_near(Transform3D(place.basis,
					span.transform * Vector3(spot.x, 0.0, side * (DrawSpan.GATE + DrawSpan.STOP + 4.0))))
	return global_transform * place


func is_lost(world_position: Vector3) -> bool:
	return to_local(world_position).y < LOST_HEIGHT


func side_streets() -> Array[PackedVector3Array]:
	return streets().roads


func has_lamp(offset: float) -> bool:
	for side: float in [1.0, -1.0] as Array[float]:
		if streets().distance_to(line.point_beside(offset, side * (wall_distance() + Weather.LAMP_GAP))) < LAMP_CLEARANCE:
			return false
	return true


func ride_tune() -> MusicBank.Tune:
	return MusicBank.Tune.NEON


func distance_to_water(place: Vector3) -> float:
	var shore: float = 0.0
	match CityPlan.district_at(place):
		CityPlan.District.BEACH:
			shore = CityPlan.ISLAND_X.y + CityPlan.BEACH_WIDTH - place.x
		CityPlan.District.DOWNTOWN, CityPlan.District.MARINA:
			shore = CityPlan.quay_x(place.z) - place.x
	return super(place) + maxf(shore, 0.0) * 0.2


## En balade, les murs ne restent que sur les ponts, et les bordures s'arrêtent aux carrefours.
func _is_open(index: int, side: float, half_width: float) -> bool:
	if not is_open_world:
		return super(index, side, half_width)
	return _is_ashore(index, side) if absf(side) >= wall_distance() else _is_mouth(index, side)


## Vrai si une rampe peut descendre de la route jusqu'au trottoir.
func _is_ashore(index: int, side: float) -> bool:
	for step: int in 2:
		var reach: float = absf(side) + CityPaving.ramp_length(line, index + step, side)
		if not CityPlan.is_land(TrackStrip.point_beside(line, index + step, signf(side) * reach)):
			return false
	return true


## Vrai si une rue débouche ici.
func _is_mouth(index: int, side: float) -> bool:
	var place: Vector3 = line.point_beside((index + 0.5) * line.spacing, signf(side) * (wall_distance() + 1.0))
	return streets().distance_to(place) < CityStreets.HALF_WIDTH + 0.5


func _build_slopes() -> void:
	super()
	(_scenery as CityScenery).streets = streets()
	var paving: Shader = preload("res://resources/city/ground.gdshader")
	var land: ArrayMesh = CityGround.build_land()
	var beach: ArrayMesh = CityGround.build_beach()
	var causeways: ArrayMesh = CityPaving.build_causeways(streets())
	var street: ArrayMesh = CityPaving.build_streets(streets())
	_show(land, paving)
	_show(beach, paving)
	_show(causeways, paving)
	_show(CityPaving.build_crosswalks(streets()), paving)
	_show(CityGround.build_deck(line, wall_distance() + WALL_THICKNESS), paving)
	_show(CityGround.build_shallows(SHALLOWS, SHALLOWS_HEIGHT),
			preload("res://resources/coast/shallows.gdshader"))
	_show_bitumen(street, true)
	if not is_open_world:
		return
	_add_body([land, causeways, street], ground_surface)
	_add_body([beach], preload("res://resources/surfaces/beach.tres"))
	for side: float in [wall_distance(), -wall_distance()] as Array[float]:
		var ramps: ArrayMesh = CityPaving.build_ramps(line, side, func(index: int) -> bool:
			return _is_ashore(index, side) and not _is_mouth(index, side))
		var entries: ArrayMesh = CityPaving.build_ramps(line, side, func(index: int) -> bool:
			return _is_ashore(index, side) and _is_mouth(index, side))
		var edge: float = road_width * 0.5
		var profile: PackedVector2Array = [Vector2(absf(side), 0.005), Vector2(edge, ROAD_HEIGHT)]
		var strip: ArrayMesh = TrackStrip.build(line,
				profile if side > 0.0 else TrackStrip.mirrored(profile), _plain_color, 0, 0,
				func(index: int) -> bool: return not _is_mouth(index, side))
		_show(ramps, paving)
		_show_bitumen(entries)
		_show_bitumen(strip)
		_add_body([ramps, entries, strip], ground_surface)


## Même bitume que le circuit, sans ligne de départ.
## `has_lines` : faux là où le bitume déborde de la chaussée.
func _show_bitumen(mesh: ArrayMesh, has_lines: bool = false) -> void:
	var part: MeshInstance3D = _show(mesh, null)
	var material: ShaderMaterial = SurfaceLook.plain_of(_road.get_node("Mesh0") as MeshInstance3D).duplicate()
	material.set_shader_parameter("track_length", 0.0)
	if Engine.is_editor_hint():
		part.material_override = material
		return
	if not _bitumen.has(has_lines):
		_bitumen[has_lines] = RoadMaterial.build(self, has_lines)
	SurfaceLook.dress(part, material, _bitumen[has_lines])


## Rend solides des morceaux de ville. Refaits avec le circuit.
func _add_body(meshes: Array[ArrayMesh], surface: SurfaceType) -> SurfaceBody:
	var body: SurfaceBody = SurfaceBody.new()
	body.surface = surface
	for mesh: ArrayMesh in meshes:
		if mesh.get_surface_count() == 0:
			continue
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = mesh.create_trimesh_shape()
		body.add_child(shape)
	body.add_to_group(NODE_GROUP)
	add_child(body)
	return body


## En balade, l'eau ne porte plus les voitures.
func _fit_grass() -> void:
	super()
	if is_open_world:
		(_grass.get_node("Shape0") as Node3D).position.y -= SEA_DEPTH


func _wall_color(index: int) -> Color:
	@warning_ignore("integer_division")
	return WALL_COLORS[index / 4 % 2]
