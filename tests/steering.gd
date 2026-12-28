extends SceneTree
## Touche de direction tenue à fond : la voiture doit tourner vite, et ne pas hésiter ensuite.
## Elle tourne toujours du côté de la dernière flèche enfoncée, même en glissant en arrière.
## Usage : --script res://tests/steering.gd [-- simulation]

const SPEED: float = 27.8
## Délai pour tourner de 10 degrés (s).
const MAX_DELAY: float = 0.4
## Part de la rotation la plus vive que la voiture doit garder en virage.
const MIN_HELD_SHARE: float = 0.7

var _failures: PackedStringArray = []


## Joueur au clavier qui tourne à gauche.
class HeldKey extends PlayerController:
	var is_held: bool = false

	func update(_car: Car, delta: float) -> void:
		throttle = 0.35
		steering = move_toward(steering, 1.0 if is_held else 0.0, steer_rate * delta)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.physics_ticks_per_second = 120
	if "simulation" in OS.get_cmdline_user_args():
		DrivingStyle.choice = DrivingStyle.Kind.SIMULATION
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	for specs: CarSpecs in Catalog.cars():
		await _turn(specs)
	await _overlap_keys()
	await _slide_back()
	await _compare_sensitivities()
	for failure: String in _failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT direction, %d échecs" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _turn(specs: CarSpecs) -> void:
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	var key: HeldKey = HeldKey.new()
	car.specs = specs
	car.livery = CarLivery.new()
	car.controller = key
	root.add_child(car)
	car.damage.intensity = 0.0
	car.place_at(Transform3D(Basis.IDENTITY, Vector3.UP * 0.05))
	await _wait(60)
	car.linear_velocity = Vector3(0.0, 0.0, SPEED)
	for wheel: CarWheel in car.wheels:
		wheel.spin = SPEED / specs.wheel_radius
	await _wait(30)
	key.is_held = true
	var start: Vector3 = car.global_basis.z
	var delay: float = INF
	var peak: float = 0.0
	var lowest: float = INF
	for tick: int in 240:
		await physics_frame
		if delay == INF and start.angle_to(car.global_basis.z) > deg_to_rad(10.0):
			delay = (tick + 1) / 120.0
		peak = maxf(peak, car.angular_velocity.y)
		if tick > 70:
			lowest = minf(lowest, car.angular_velocity.y)
	if delay > MAX_DELAY:
		_failures.append("%s : %.2f s pour tourner de 10°" % [specs.display_name, delay])
	if lowest < peak * MIN_HELD_SHARE:
		_failures.append("%s : la rotation retombe à %d %%" % [
				specs.display_name, roundi(lowest / peak * 100.0)])
	car.free()
	key.free()


## Gauche enfoncée avant d'avoir lâché droite, puis l'inverse.
func _overlap_keys() -> void:
	var car: Car = await _place(SPEED)
	_press(KEY_RIGHT, true)
	await _wait(40)
	_press(KEY_LEFT, true)
	await _wait(40)
	if car.steering <= 0.0 or car.angular_velocity.y <= 0.0:
		_failures.append("droite puis gauche : la voiture ne tourne pas à gauche")
	_press(KEY_LEFT, false)
	await _wait(40)
	if car.steering >= 0.0:
		_failures.append("gauche lâchée, droite tenue : la voiture ne tourne pas à droite")
	_press(KEY_RIGHT, false)
	await _wait(40)
	if absf(car.steering) > 0.01:
		_failures.append("touches lâchées : les roues ne reviennent pas droites")
	_remove(car)


## En tête-à-queue, le nez suit la flèche ; en marche arrière voulue, les roues la suivent.
func _slide_back() -> void:
	for is_reversing: bool in [false, true]:
		var car: Car = await _place(-12.0)
		if is_reversing:
			car.drivetrain.gear = Drivetrain.REVERSE
			_press(KEY_DOWN, true)
		_press(KEY_LEFT, true)
		await _wait(50)
		if is_reversing and car.steering <= 0.0:
			_failures.append("marche arrière : les roues ne suivent pas la flèche")
		if not is_reversing and car.angular_velocity.y <= 0.0:
			_failures.append("tête-à-queue : gauche fait partir le nez à droite")
		_press(KEY_LEFT, false)
		_press(KEY_DOWN, false)
		await _wait(4)
		_remove(car)


## Une direction moins sensible braque plus lentement, mais jusqu'au même angle.
func _compare_sensitivities() -> void:
	var early: Array[float] = []
	var full: Array[float] = []
	for percent: int in [30, 100, 150]:
		Settings.steering_percent = percent
		var car: Car = await _place(SPEED)
		_press(KEY_LEFT, true)
		await _wait(5)
		early.append(car.steering)
		await _wait(60)
		full.append(car.controller.steering)
		_press(KEY_LEFT, false)
		await _wait(4)
		_remove(car)
	Settings.steering_percent = 100
	if not (early[0] < early[1] * 0.6 and early[1] < early[2]):
		_failures.append("sensibilité sans effet : %s" % [early])
	if full.min() < 1.0:
		_failures.append("une sensibilité limite le braquage : %s" % [full])


## Voiture conduite au clavier, déjà lancée (m/s).
func _place(speed: float) -> Car:
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	car.specs = load("res://resources/cars/sprint.tres")
	car.livery = CarLivery.new()
	car.controller = PlayerController.new()
	root.add_child(car)
	car.place_at(Transform3D(Basis.IDENTITY, Vector3.UP * 0.05))
	await _wait(60)
	car.thrust(Vector3(0.0, 0.0, speed))
	for wheel: CarWheel in car.wheels:
		wheel.spin = speed / car.specs.wheel_radius
	await _wait(4)
	return car


func _remove(car: Car) -> void:
	car.controller.free()
	car.free()


func _press(key: Key, is_pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = is_pressed
	Input.parse_input_event(event)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await physics_frame
