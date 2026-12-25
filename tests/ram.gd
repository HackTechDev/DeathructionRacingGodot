extends SceneTree
## Bélier de la Tumbler : il repousse la voiture d'à côté, des deux côtés, sans toucher
## celles qui sont trop loin ni traverser les murs.

## Vitesse minimale d'une berline repoussée (m/s).
const MIN_PUSH: float = 7.0
## La même avec le bélier de l'atelier.
const MIN_WORKSHOP_PUSH: float = 4.0
const SPEED: float = 25.0

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.physics_ticks_per_second = 120
	_add_wall(WorldBoundaryShape3D.new(), Vector3.ZERO)
	for id: String in ["sprint", "dune", "colosse"]:
		for side: float in [1.0, -1.0]:
			var push: float = await _hit(id, side, 2.7)
			print("INFO  %s %+d : %.1f m/s" % [id, roundi(side), push])
			if push < (MIN_PUSH if id != "colosse" else 3.0):
				_failures.append("%s, côté %d : repoussée à %.1f m/s" % [id, roundi(side), push])
	if await _hit("sprint", 1.0, 4.2) > 1.0:
		_failures.append("une voiture hors de portée est repoussée")
	for side: int in [1, -1]:
		if await _hit("sprint", side, 2.7, -side) > 1.0:
			_failures.append("le bélier sort du mauvais côté")
	# Monté à l'atelier, sur des voitures étroites ou larges.
	for striker: String in ["puce", "sprint", "colosse"]:
		for side: float in [1.0, -1.0]:
			var push: float = await _hit("sprint", side, 2.7, roundi(side), striker)
			print("INFO  %s équipée %+d : %.1f m/s" % [striker, roundi(side), push])
			if push < MIN_WORKSHOP_PUSH or push > 10.0:
				_failures.append("%s équipée : poussée de %.1f m/s" % [striker, push])
	await _check_keys()
	await _meet_wall()
	await _slam()
	for failure: String in _failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT bélier, %d échecs" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


## Vitesse de côté donnée à une voiture qui roule de front, à cette distance (m).
func _hit(id: String, side: float, distance: float, ram_side: int = roundi(side),
		striker_id: String = "tumbler") -> float:
	var striker: Car = await _place(striker_id, 0.0)
	var target: Car = await _place(id, side * distance)
	var shoves: Array[Car] = []
	target.shoved.connect(func(attacker: Car) -> void: shoves.append(attacker))
	for car: Car in [striker, target] as Array[Car]:
		car.linear_velocity = Vector3(0.0, 0.0, SPEED)
		car._previous_velocity = car.linear_velocity
		for wheel: CarWheel in car.wheels:
			wheel.spin = SPEED / car.specs.wheel_radius
	await _wait(5)
	if striker_id != "tumbler":
		striker.gadget.install(CarGadget.Kind.RAM)
	striker.controller.ram = ram_side
	var push: float = 0.0
	var lowest: float = 1.0
	for tick: int in 180:
		await physics_frame
		push = maxf(push, target.linear_velocity.x * side)
		lowest = minf(lowest, striker.global_basis.y.y)
	if push > 1.0 and shoves != [striker]:
		_failures.append("%s : choc non attribué, ou répété" % id)
	if lowest < 0.8 or striker.damage.health() < 0.95:
		_failures.append("%s : le tireur souffre de son propre bélier" % id)
	if striker.ram.extension != 0.0:
		_failures.append("%s : le bélier n'est pas rentré" % id)
	_remove(striker)
	_remove(target)
	return push


## B sort le bélier à gauche, N à droite.
func _check_keys() -> void:
	for key: Key in [KEY_B, KEY_N] as Array[Key]:
		var car: Car = await _place("tumbler", 0.0)
		car.controller.free()
		car.controller = PlayerController.new()
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		event.pressed = true
		Input.parse_input_event(event)
		await _wait(8)
		if signf(car.ram.extension) != (1.0 if key == KEY_B else -1.0):
			_failures.append("touche %s : mauvais côté" % OS.get_keycode_string(key))
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
		await _wait(2)
		_remove(car)


## Le bélier prend appui sur un mur : la voiture est déportée, sans dégâts ni tonneau.
func _meet_wall() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.0, 3.0, 200.0)
	for side: int in [1, -1]:
		# Face du mur à 1,7 m de l'axe.
		var wall: StaticBody3D = _add_wall(box, Vector3(2.2 * side, 1.0, 0.0))
		for speed: float in [0.0, SPEED]:
			var car: Car = await _place("tumbler", 0.0)
			car.thrust(Vector3(0.0, 0.0, speed))
			for wheel: CarWheel in car.wheels:
				wheel.spin = speed / car.specs.wheel_radius
			await _wait(5)
			car.controller.ram = side
			var push: float = 0.0
			var head: float = 0.0
			var lowest: float = 1.0
			for tick: int in 150:
				await physics_frame
				push = maxf(push, -car.linear_velocity.x * side)
				lowest = minf(lowest, car.global_basis.y.y)
				var tip: float = absf(car.ram.extension) + CarRam.HEAD_REST.x \
						+ CarRam.HEAD_SIZE.x * 0.5
				head = maxf(head, car.to_global(Vector3(tip * side, 0.0, 0.0)).x * side)
			print("INFO  mur %+d à %d m/s : %.1f m/s, écart %.1f m" % [
					side, roundi(speed), push, -car.global_position.x * side])
			if push < MIN_PUSH:
				_failures.append("mur : la Tumbler n'est déportée qu'à %.1f m/s" % push)
			if head > 1.8:
				_failures.append("mur : tête du bélier à %.2f m" % head)
			if car.damage.health() < 0.99 or lowest < 0.8:
				_failures.append("mur : la Tumbler s'abîme ou se couche")
			_remove(car)
		wall.free()


## Une voiture envoyée contre un mur compte une fois ; un mur touché seul, jamais.
func _slam() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.0, 3.0, 200.0)
	var wall: StaticBody3D = _add_wall(box, Vector3(7.0, 1.0, 0.0))
	for is_pushed: bool in [true, false]:
		var striker: Car = await _place("tumbler", 0.0)
		var target: Car = await _place("sprint", 2.7)
		var watcher: WallSlam = WallSlam.new()
		root.add_child(watcher)
		root.move_child(watcher, 0)
		var slams: Array[Car] = []
		watcher.slammed.connect(func(attacker: Car, victim: Car) -> void:
			slams.append_array([attacker, victim]))
		for car: Car in [striker, target] as Array[Car]:
			watcher.watch(car)
		await _wait(5)
		if is_pushed:
			striker.controller.ram = 1
		else:
			target.thrust(Vector3(10.0, 0.0, 0.0))
		await _wait(200)
		if slams != ([striker, target] as Array[Car] if is_pushed else [] as Array[Car]):
			_failures.append("écrasement %s : %d" % [
					"manqué ou répété" if is_pushed else "inventé", slams.size() / 2.0])
		watcher.free()
		_remove(striker)
		_remove(target)
	wall.free()


func _place(id: String, side: float) -> Car:
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	car.specs = load("res://resources/cars/%s.tres" % id)
	car.livery = CarLivery.new()
	car.controller = CarController.new()
	root.add_child(car)
	car.place_at(Transform3D(Basis.IDENTITY, Vector3(side, 0.05, 0.0)))
	await _wait(30)
	return car


func _remove(car: Car) -> void:
	car.controller.free()
	car.free()


func _add_wall(shape: Shape3D, place: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	root.add_child(body)
	body.position = place
	return body


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await physics_frame
