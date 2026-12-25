extends SceneTree
## Une voiture abîmée va moins vite, où que soient les dégâts, mais roule toujours assez pour
## rejoindre les stands.

const DRIVE_TIME: float = 8.0
const TICKS: int = 120
const FRONT_WRECKED: PackedFloat32Array = [1.0, 0.0, 0.0, 0.0]
const REAR_WRECKED: PackedFloat32Array = [0.0, 1.0, 0.0, 0.0]
const HALF_WORN: PackedFloat32Array = [0.0, 0.0, 0.5, 0.5]
const NEARLY_WRECKED: PackedFloat32Array = [0.49, 0.49, 0.49, 0.49]

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.physics_ticks_per_second = TICKS
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	var ground: StaticBody3D = StaticBody3D.new()
	ground.add_child(shape)
	root.add_child(ground)
	for specs: CarSpecs in Catalog.cars():
		var intact: float = await _speed(specs, [0.0, 0.0, 0.0, 0.0])
		var flanks: float = await _speed(specs, HALF_WORN) / intact
		var front: float = await _speed(specs, FRONT_WRECKED) / intact
		var rear: float = await _speed(specs, REAR_WRECKED) / intact
		var last: float = await _speed(specs, NEARLY_WRECKED) / intact
		print("INFO  %s : flancs %d %%, avant %d %%, arrière %d %%, presque épave %d %%" % [
				specs.display_name, roundi(flanks * 100.0), roundi(front * 100.0),
				roundi(rear * 100.0), roundi(last * 100.0)])
		_check(flanks < 0.87 and flanks > 0.45, specs, "flancs abîmés")
		_check(last < 0.62 and last > 0.3, specs, "presque épave")
		_check(maxf(front, rear) < 0.75, specs, "une zone toute rouge")
		_check((rear < front) == _has_rear_engine(specs), specs, "choc du côté du moteur")
	for failure: String in _failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT ralentissement, %d échecs" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


func _has_rear_engine(specs: CarSpecs) -> bool:
	return specs.display_name in ["Ventura", "Mistral", "Dune", "Tumbler"]


## Vitesse atteinte gaz à fond, avec ces dégâts (m/s).
func _speed(specs: CarSpecs, levels: PackedFloat32Array) -> float:
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	car.specs = specs
	car.controller = CarController.new()
	root.add_child(car)
	car.place_at(Transform3D.IDENTITY)
	car.damage.intensity = 0.0
	car.damage.levels = levels.duplicate()
	car.controller.throttle = 1.0
	# Le sillage d'un adversaire ne doit pas faire oublier les dégâts.
	car.slipstream = 1.0 if car.damage.health() < 1.0 else 0.0
	for tick: int in roundi(DRIVE_TIME * TICKS):
		await physics_frame
		# Tient la ligne droite, malgré une direction faussée.
		car.controller.steering = clampf(-car.global_basis.z.x * 3.0, -1.0, 1.0)
	var speed: float = car.forward_speed
	car.controller.free()
	car.free()
	return speed


func _check(condition: bool, specs: CarSpecs, text: String) -> void:
	if not condition:
		_failures.append("%s : %s" % [specs.display_name, text])
