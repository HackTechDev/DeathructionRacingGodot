extends SceneTree
## Une voiture qui frotte un mur, dans l'herbe d'un virage rapide, s'en décolle dès qu'on braque
## à l'opposé. Sans braquer, rien ne la pousse.

## Essais par voiture : le hasard des premiers contacts change le résultat.
const TRIES: int = 3
const SPEED: float = 28.0
## Écart au mur attendu (m), et temps accordé (s).
const FREE_GAP: float = 1.5
const FREE_TIME: float = 2.0
const TICKS: int = 120

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.physics_ticks_per_second = TICKS
	var track: Track = (load("res://scenes/tracks/classique.tscn") as PackedScene).instantiate()
	root.add_child(track)
	await physics_frame
	var offset: float = _left_bend(track)
	for specs: CarSpecs in Catalog.cars():
		var id: String = specs.resource_path.get_file().get_basename()
		# Mur extérieur à droite, puis mur intérieur à gauche.
		for side: float in [-1.0, 1.0] as Array[float]:
			var time: float = 0.0
			for attempt: int in TRIES if side < 0.0 else 1:
				time = maxf(time, await _escape(track, offset, id, side, -side))
			print("INFO  %s, mur %s : %.2f s" % [id, "droit" if side < 0.0 else "gauche", time])
			if time > FREE_TIME:
				_failures.append("%s reste collée au mur, côté %d" % [id, roundi(side)])
	if await _escape(track, offset, "sprint", -1.0, 0.0) <= FREE_TIME:
		_failures.append("la voiture quitte le mur sans qu'on braque")
	track.queue_free()
	await create_timer(0.3).timeout
	for failure: String in _failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT décollage du mur, %d échecs" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


## Début du virage à gauche le plus soutenu.
func _left_bend(track: Track) -> float:
	var best: float = 0.0
	var result: float = 0.0
	for i: int in 200:
		var offset: float = track.line.length * i / 200.0
		var bend: float = INF
		for step: int in 7:
			bend = minf(bend, track.line.curvature_at(offset + step * 20.0))
		if bend > best:
			best = bend
			result = offset
	return result


## Temps mis pour s'écarter du mur (s). `side` : côté du mur ; `steer` : braquage tenu.
func _escape(track: Track, offset: float, id: String, side: float, steer: float) -> float:
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	car.specs = load("res://resources/cars/%s.tres" % id)
	car.controller = CarController.new()
	root.add_child(car)
	await physics_frame
	var hull: BoxShape3D = (car.get_node(^"BodyShape") as CollisionShape3D).shape
	var reach: float = track.wall_distance() - hull.size.x * 0.5
	car.place_at(track.ground_transform(offset, side * (reach - 0.15)))
	car.thrust(car.global_basis.z * SPEED)
	for wheel: CarWheel in car.wheels:
		wheel.spin = SPEED / car.specs.wheel_radius
	car.controller.throttle = 1.0
	car.controller.steering = steer
	var time: float = INF
	for tick: int in roundi((FREE_TIME + 0.2) * TICKS):
		await physics_frame
		var ground: Transform3D = track.ground_transform(track.offset_of(car.global_position))
		if reach - side * (ground.affine_inverse() * car.global_position).x > FREE_GAP:
			time = float(tick) / TICKS
			break
	car.controller.free()
	car.free()
	await physics_frame
	return time
