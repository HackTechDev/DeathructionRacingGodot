extends SceneTree
## Lance des voitures contre le mur d'un circuit : ni tôle ni débris ne doivent le traverser.

const CARS: PackedStringArray = ["sprint", "mistral", "bison", "tumbler"]
## Vitesse (m/s) et part de la course le long du mur : de face, de biais, en raclant.
const RUNS: Array[Vector2] = [Vector2(18.0, 0.0), Vector2(45.0, 0.6), Vector2(32.0, 3.0)]
const DURATION: int = 90
## Enfoncement admis : la physique tolère un léger recouvrement (m).
const MAX_DEPTH: float = 0.12

var _failures: PackedStringArray = []
var _track: Track
var _place: Vector3
var _side: Vector3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_track = (load("res://scenes/tracks/canyon.tscn") as PackedScene).instantiate()
	root.add_child(_track)
	await physics_frame
	_place = _track.to_global(_track.line.position_at(30.0))
	_side = _track.line.left_at(30.0)
	var debris_count: int = 0
	for id: String in CARS:
		for run: Vector2 in RUNS:
			debris_count += await _crash(id, run)
	if debris_count == 0:
		_failures.append("aucun débris : l'essai ne prouve rien")
	for failure: String in _failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT murs, %d débris, %d échecs" % [debris_count, _failures.size()])
	quit(1 if not _failures.is_empty() else 0)


## Renvoie le nombre de débris.
func _crash(id: String, run: Vector2) -> int:
	var holder: Node3D = Node3D.new()
	root.add_child(holder)
	var heading: Vector3 = (_side + _track.line.direction_at(30.0) * run.y).normalized()
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	car.specs = load("res://resources/cars/%s.tres" % id)
	car.livery = CarLivery.new()
	holder.add_child(car)
	car.place_at(Transform3D(
			Basis.looking_at(-heading, Vector3.UP), _place + _side + Vector3.UP * 0.3))
	await physics_frame
	car.linear_velocity = heading * run.x
	# Sans quoi le lancement passerait pour un choc.
	car._previous_velocity = car.linear_velocity
	var depth: float = 0.0
	var crossed: Dictionary[Node, bool] = {}
	for frame: int in DURATION:
		await physics_frame
		depth = maxf(depth, _depth_of(car))
		for node: Node in holder.get_children():
			if node == car or crossed.has(node):
				continue
			var gap: Vector3 = (node as Node3D).global_position - _place
			if gap.dot(_side) > _track.wall_distance() + 0.05:
				crossed[node] = true
				# Passer par-dessus est permis.
				if gap.y < _track.wall_height:
					_failures.append("%s %s : débris à travers le mur" % [id, run])
	if depth > MAX_DEPTH:
		_failures.append("%s %s : enfoncée de %.2f m" % [id, run, depth])
	var count: int = holder.get_child_count() - 1
	holder.free()
	return count


## Ce que la carrosserie montre derrière la face du mur (m).
func _depth_of(car: Car) -> float:
	var farthest: float = -INF
	for node: Node in car.get_node(^"Body").find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node
		if not part.mesh or not car.batch.is_attached(part):
			continue
		var bounds: AABB = part.get_aabb()
		for corner: int in 8:
			var point: Vector3 = part.global_transform * bounds.get_endpoint(corner)
			farthest = maxf(farthest, (point - _place).dot(_side))
	return farthest - _track.wall_distance()
