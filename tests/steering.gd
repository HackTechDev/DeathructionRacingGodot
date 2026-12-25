extends SceneTree
## Touche de direction tenue à fond : la voiture doit tourner vite, et ne pas hésiter ensuite.

const SPEED: float = 27.8
## Délai pour tourner de 10 degrés (s).
const MAX_DELAY: float = 0.48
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
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	for specs: CarSpecs in Catalog.cars():
		await _turn(specs)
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


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await physics_frame
