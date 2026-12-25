extends SceneTree
## Looping : on le passe en entier, on ne s'enfile pas sous ses pieds, et une voiture
## coincée dessous en est sortie.

const CARS: PackedStringArray = ["intercepteur", "mistral", "tumbler", "colosse"]
## Rayon du looping de l'arène, et hauteur sous laquelle une voiture se coincerait (m).
const RADIUS: float = 7.0
const LOW: float = 2.4

var _failures: PackedStringArray = []
var _ring: LoopRing


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.physics_ticks_per_second = 120
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	_ring = (load("res://scenes/arena/looping.tscn") as PackedScene).instantiate()
	root.add_child(_ring)
	await physics_frame
	for id: String in CARS:
		# Par-devant et par-derrière, au milieu de chaque pied et entre les deux.
		for lane: float in [-3.5, -1.0, 1.0, 3.5]:
			for heading: float in [-1.0, 1.0]:
				await _ram_foot(id, Vector3(lane, 0.0, -heading * 22.0), Vector3(0.0, 0.0, heading))
			# De côté, vers chaque pied.
			for heading: float in [-1.0, 1.0]:
				await _ram_foot(id, Vector3(-heading * 20.0, 0.0, lane), Vector3(heading, 0.0, 0.0))
	await _pass_through()
	_check_spot()
	for failure: String in _failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT looping, %d échecs" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


## Fonce sur un pied : la voiture ne doit pas finir sous la piste.
func _ram_foot(id: String, start: Vector3, direction: Vector3) -> void:
	var car: Car = await _place(id, start, direction, 18.0)
	for tick: int in 200:
		await physics_frame
		if _is_under(car):
			_failures.append("%s sous la piste, depuis %s" % [id, start])
			break
	_remove(car)


## Vrai si la piste, basse, couvre le centre de la voiture.
func _is_under(car: Car) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			car.global_position, car.global_position + Vector3.UP * LOW, 1)
	return car.global_position.y < LOW and car.global_basis.y.y > 0.0 \
			and not root.world_3d.direct_space_state.intersect_ray(query).is_empty()


func _pass_through() -> void:
	var car: Car = await _place("intercepteur", Vector3(3.5, 0.0, -25.0), Vector3.BACK, 30.0)
	car.controller.throttle = 1.0
	var highest: float = 0.0
	for tick: int in 720:
		await physics_frame
		highest = maxf(highest, car.global_position.y)
		if highest > RADIUS and car.global_position.y < 1.0 and car.global_position.z > 8.0:
			break
	if highest < RADIUS * 1.6 or car.global_position.z < 8.0:
		_failures.append("looping non passé : %.1f m de haut, arrivée en %s" % [
				highest, car.global_position])
	_remove(car)


## « Replacer » sort la voiture d'un pied, mais la laisse sur place en terrain libre.
func _check_spot() -> void:
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	var anywhere: Callable = func(_spot: Vector3) -> bool: return true
	var stuck: Transform3D = Transform3D(Basis.IDENTITY, Vector3(3.5, 0.0, 4.0))
	var spot: Transform3D = FreeSpot.near(space, stuck, anywhere, Transform3D.IDENTITY)
	if spot.origin.distance_to(stuck.origin) < 1.0 or spot == Transform3D.IDENTITY:
		_failures.append("voiture laissée sous le looping")
	var free: Transform3D = Transform3D(Basis.IDENTITY, Vector3(20.0, 0.0, 4.0))
	if FreeSpot.near(space, free, anywhere, Transform3D.IDENTITY) != free:
		_failures.append("voiture libre déplacée")


func _place(id: String, start: Vector3, direction: Vector3, speed: float) -> Car:
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	car.specs = load("res://resources/cars/%s.tres" % id)
	root.add_child(car)
	car.controller = CarController.new()
	car.add_child(car.controller)
	car.place_at(Transform3D(Basis(Vector3.UP, atan2(direction.x, direction.z)), start))
	await physics_frame
	car.linear_velocity = direction * speed
	car._previous_velocity = car.linear_velocity
	for wheel: CarWheel in car.wheels:
		wheel.spin = speed / car.specs.wheel_radius
	return car


func _remove(car: Car) -> void:
	root.remove_child(car)
	car.queue_free()
