extends SceneTree
## Arme propre à chaque voiture : elle part, et la cible la subit.

const SPEED: float = 18.0
## Place de la cible (m) : vers la gauche (x) et vers l'avant (y).
const TARGET_PLACES: Dictionary[HouseWeapon.Aim, Vector2] = {
	HouseWeapon.Aim.AHEAD: Vector2(0.0, 9.0), HouseWeapon.Aim.BEHIND: Vector2(0.3, -11.0),
	HouseWeapon.Aim.AROUND: Vector2(4.0, 0.0), HouseWeapon.Aim.NOWHERE: Vector2(30.0, 0.0),
}

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.physics_ticks_per_second = 120
	_add_ground()
	var kinds: Dictionary[int, bool] = {}
	for file: String in DirAccess.get_files_at("res://resources/cars"):
		var specs: CarSpecs = load("res://resources/cars".path_join(file.trim_suffix(".remap")))
		_check(specs.house_weapon != HouseWeapon.Kind.NONE, "%s sans arme" % specs.display_name)
		kinds[specs.house_weapon] = true
		await _try(specs)
	_check(kinds.size() == HouseWeapon.Kind.size() - 1, "une arme sert deux fois, ou jamais")
	for failure: String in _failures:
		print("ÉCHEC  ", failure)
	print("RÉSULTAT armes, %d échecs" % _failures.size())
	quit(1 if not _failures.is_empty() else 0)


## Les deux voitures roulent de front ; le tireur est un pilote automatique, qui doit
## saisir l'occasion tout seul.
func _try(specs: CarSpecs) -> void:
	var title: String = "%s, %s" % [specs.display_name, HouseWeapon.NAMES[specs.house_weapon]]
	var aim: HouseWeapon.Aim = HouseWeapon.AIMS[specs.house_weapon]
	var spot: Vector2 = TARGET_PLACES[aim]
	var shooter: Car = await _place(specs, Vector2.ZERO)
	var target: Car = await _place(load("res://resources/cars/sprint.tres"), spot)
	target.damage.intensity = 1.0
	for car: Car in [shooter, target] as Array[Car]:
		car.thrust(Vector3(0.0, 0.0, SPEED))
		for wheel: CarWheel in car.wheels:
			wheel.spin = SPEED / car.specs.wheel_radius
	shooter.controller.throttle = 1.0
	target.controller.throttle = 0.5
	var hits: Array[Car] = []
	target.shoved.connect(func(attacker: Car) -> void: hits.append(attacker))
	target.shot.connect(func(attacker: Car, _amount: float) -> void: hits.append(attacker))
	shooter.gadget.install(CarGadget.Kind.HOUSE)
	_check(shooter.gadget.has_weapon(), "%s : pas montée" % title)
	var children: Array[Node] = root.get_children()
	var is_used: bool = false
	var top_speed: float = 0.0
	var slowest: float = SPEED
	var has_stalled: bool = false
	var surfaces: Dictionary[String, bool] = {}
	for tick: int in 330:
		await physics_frame
		is_used = is_used or shooter.gadget.charge < 1.0
		top_speed = maxf(top_speed, shooter.forward_speed)
		has_stalled = has_stalled or target.drivetrain.power_factor <= 0.0
		slowest = minf(slowest, target.linear_velocity.z)
		for wheel: CarWheel in target.wheels:
			if wheel.surface:
				surfaces[wheel.surface.display_name] = true
	_check(is_used, "%s : jamais utilisée" % title)
	match specs.house_weapon:
		HouseWeapon.Kind.NITRO:
			_check(top_speed > SPEED + 12.0, "%s : %.0f m/s" % [title, top_speed])
		HouseWeapon.Kind.SLICK:
			_check(surfaces.has("sable"), "%s : cible non touchée" % title)
		HouseWeapon.Kind.CRATES:
			_check(slowest < SPEED - 3.0, "%s : cible à %.1f m/s" % [title, slowest])
		_:
			_check(shooter in hits, "%s : cible non touchée" % title)
	if specs.house_weapon == HouseWeapon.Kind.JAMMER:
		_check(has_stalled, "%s : moteur encore en marche" % title)
	if specs.house_weapon == HouseWeapon.Kind.FLASH:
		_check(slowest < SPEED - 3.0, "%s : cible à %.1f m/s" % [title, slowest])
	if specs.house_weapon == HouseWeapon.Kind.SPIKES:
		_check(target.tire_wear() >= 1.0, "%s : pneus intacts" % title)
	_check(shooter.global_basis.y.y > 0.8, "%s : le tireur se renverse" % title)
	print("INFO  %s : cible à %.1f m/s, santé %.2f ; tireur à %.1f m/s" % [
			title, target.linear_velocity.z, target.damage.health(), top_speed])
	for node: Node in root.get_children():
		if node not in children:
			node.free()
	for car: Car in [shooter, target] as Array[Car]:
		car.controller.free()
		car.free()


func _place(specs: CarSpecs, spot: Vector2) -> Car:
	var car: Car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	car.specs = specs
	car.livery = CarLivery.new()
	car.controller = CarController.new()
	root.add_child(car)
	car.place_at(Transform3D(Basis.IDENTITY, Vector3(spot.x, 0.05, spot.y)))
	for tick: int in 20:
		await physics_frame
	return car


func _add_ground() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = WorldBoundaryShape3D.new()
	body.add_child(collision)
	root.add_child(body)


func _check(condition: bool, text: String) -> void:
	if not condition:
		_failures.append(text)
