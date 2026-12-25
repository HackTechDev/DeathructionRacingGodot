class_name HouseWeapon
extends RefCounted
## Arme propre à un modèle de voiture, proposée à l'atelier. Pilotée par CarGadget.

## Enregistrés par leur rang dans les voitures : ajouter à la fin.
enum Kind {
	NONE, BULLBAR, WINCH, SPIKES, SPRING, NITRO, GRAVEL, HORN, BLAST, CRATES, SLICK, CHAPLET,
	JAMMER, FLASH,
}
## Où doit se trouver la cible d'un pilote automatique.
enum Aim { AHEAD, BEHIND, AROUND, NOWHERE }

const NAMES: PackedStringArray = [
	"aucune", "pare-buffle", "treuil", "clous", "ressorts", "nitro", "jet de gravier",
	"trompe de choc", "souffle", "caisses", "sable", "chapelet de mines",
	"brouilleur", "flash",
]
## Temps de recharge (s).
const RELOAD_TIMES: Array[float] = [1.0, 9.0, 8.0, 9.0, 7.0, 9.0, 7.0, 10.0, 8.0, 9.0, 10.0, 12.0, 10.0, 9.0]
const AIMS: Array[Aim] = [
	Aim.NOWHERE, Aim.AHEAD, Aim.AHEAD, Aim.BEHIND, Aim.AROUND, Aim.NOWHERE, Aim.BEHIND,
	Aim.AROUND, Aim.BEHIND, Aim.BEHIND, Aim.BEHIND, Aim.BEHIND,
	Aim.AHEAD, Aim.BEHIND,
]

## Distances de la cible d'un pilote automatique (m), et angle du cône (radians).
const AIM_CHANCES: Array[Vector2] = [
	Vector2(5.0, 15.0), Vector2(5.0, 14.0), Vector2(0.0, 8.0), Vector2.ZERO,
]
const AIM_ANGLE: float = 0.3
## Pare-buffle : élan (m/s²) et durée (s), puis portée (m) et poussée du coup (m/s).
const CHARGE_THRUST: float = 8.0
const CHARGE_TIME: float = 2.0
const CHARGE_REACH: float = 6.4
const CHARGE_ANGLE: float = 0.6
const CHARGE_PUSH: float = 11.0
## Treuil : bien plus fort que le harpon, et plus long.
const WINCH_PULL: float = 21.0
const WINCH_TIME: float = 2.2
## Ressorts : saut (m/s), puis onde de choc à l'atterrissage (m, puis m/s).
const SPRING_SPEED: float = 6.0
const SPRING_BLAST: Vector2 = Vector2(9.0, 8.0)
## Le saut dure au moins, et au plus, ce temps (s).
const SPRING_MIN_TIME: float = 0.3
const SPRING_MAX_TIME: float = 3.0
const NITRO_THRUST: float = 12.0
const NITRO_TIME: float = 1.4
## Une IA n'allume la nitro que droit devant, à partir de cette vitesse (m/s).
const NITRO_MIN_SPEED: float = 14.0
const NITRO_MAX_STEERING: float = 0.08
const HORN_BLAST: Vector2 = Vector2(13.0, 10.0)
## Jets vers l'arrière : portée (m) et angle (radians).
const JET_RANGE: float = 16.0
const JET_ANGLE: float = 0.5
const BLAST_PUSH: float = 10.0
## Part de sa vitesse que perd une voiture prise dans le gravier, et ses dégâts.
const GRAVEL_LOSS: float = 0.35
const GRAVEL_DAMAGE: float = 0.02
## Brouilleur : portée (m), angle (radians) et durée de la panne (s).
const JAM_RANGE: float = 30.0
const JAM_ANGLE: float = 0.35
const JAM_TIME: float = 2.5
const JAM_COLOR: Color = Color(1.0, 0.1, 0.05)
## Flash : portée vers l'arrière (m), angle (radians), part de vitesse perdue et écart (m/s).
const FLASH_RANGE: float = 18.0
const FLASH_ANGLE: float = 0.7
const FLASH_LOSS: float = 0.25
const FLASH_SWERVE: float = 3.0
const FLASH_COLOR: Color = Color(1.0, 0.3, 0.75)
const SPREAD: float = 1.3
const MINE_SPREAD: float = 2.6
const SAND_COLOR: Color = Color(0.8, 0.67, 0.42)

var kind: Kind

var _gadget: CarGadget
var _car: Car
## Temps restant de l'effet en cours (s).
var _timer: float = 0.0
var _is_springing: bool = false


func _init(gadget: CarGadget, car: Car) -> void:
	_gadget = gadget
	_car = car
	kind = car.specs.house_weapon


## Vrai si un pilote automatique a une bonne occasion.
func is_tempting() -> bool:
	if kind == Kind.NITRO:
		var controller: CarController = _car.controller
		return controller and controller.throttle > 0.9 \
				and absf(controller.steering) < NITRO_MAX_STEERING \
				and _car.forward_speed > NITRO_MIN_SPEED
	var aim: Aim = AIMS[kind]
	if aim == Aim.NOWHERE:
		return false
	var angle: float = PI if aim == Aim.AROUND else AIM_ANGLE
	return _gadget.find_target(
			-1.0 if aim == Aim.BEHIND else 1.0, angle, AIM_CHANCES[aim]) != null


## Déclenche l'arme. Faux si elle n'a pas pu servir : elle reste alors chargée.
func use() -> bool:
	match kind:
		Kind.BULLBAR:
			_timer = CHARGE_TIME
		Kind.WINCH:
			return _gadget.hook(WINCH_PULL, WINCH_TIME)
		Kind.SPIKES:
			return _gadget.lay(SpikeStrip.new(_car))
		Kind.SPRING:
			if _car.boost.grounded_wheels() < CarBoost.MIN_GROUNDED_WHEELS:
				return false
			_car.thrust(Vector3.UP * SPRING_SPEED)
			_timer = SPRING_MAX_TIME
			_is_springing = true
		Kind.NITRO:
			_timer = NITRO_TIME
			_car.boost.show_flame(true)
		Kind.GRAVEL, Kind.BLAST:
			_spray()
		Kind.HORN:
			Shockwave.burst(_car, _car.global_position, HORN_BLAST.x, HORN_BLAST.y,
					Color(1.0, 0.85, 0.3), _gadget.allies)
		Kind.CRATES:
			var is_laid: bool = _drop_crate(SPREAD)
			return _drop_crate(-SPREAD) or is_laid
		Kind.SLICK:
			return _gadget.lay(_sand())
		Kind.CHAPLET:
			var is_laid: bool = _gadget.lay(Mine.new(_car))
			for side: float in [-MINE_SPREAD, MINE_SPREAD] as Array[float]:
				is_laid = _gadget.lay(Mine.new(_car), side) or is_laid
			return is_laid
		Kind.JAMMER:
			return _jam()
		Kind.FLASH:
			_dazzle()
		_:
			return false
	return true


func update(delta: float) -> void:
	if _timer <= 0.0:
		return
	_timer -= delta
	match kind:
		Kind.BULLBAR:
			_car.apply_central_force(_flat_front() * CHARGE_THRUST * _car.mass)
			_look_for_victim()
		Kind.NITRO:
			_car.apply_central_force(_car.global_basis.z * NITRO_THRUST * _car.mass)
			if _timer <= 0.0:
				_car.boost.show_flame(false)
		Kind.SPRING:
			_land()


## La voiture est replacée ou retenue : rien ne continue.
func stop() -> void:
	if _timer > 0.0 and kind == Kind.NITRO:
		_car.boost.show_flame(false)
	_timer = 0.0
	_is_springing = false


func _flat_front() -> Vector3:
	return Vector3(_car.global_basis.z.x, 0.0, _car.global_basis.z.z).normalized()


## Le pare-buffle projette la première voiture rattrapée.
func _look_for_victim() -> void:
	var victim: Car = _gadget.find_target(1.0, CHARGE_ANGLE, Vector2(0.0, CHARGE_REACH))
	if not victim:
		return
	_timer = 0.0
	victim.shoved.emit(_car)
	victim.linear_velocity += (_flat_front() + Vector3.UP * 0.3) * CHARGE_PUSH
	(_car.get_node("CarScratches") as CarScratches).spark_at(_car.global_position.lerp(victim.global_position, 0.5))


func _land() -> void:
	var is_airborne: bool = _timer > SPRING_MAX_TIME - SPRING_MIN_TIME
	if is_airborne or _car.boost.grounded_wheels() == 0 or not _is_springing:
		return
	stop()
	Shockwave.burst(_car, _car.global_position, SPRING_BLAST.x, SPRING_BLAST.y,
			Color(0.5, 1.0, 0.7), _gadget.allies)


## Gravier ou souffle vers l'arrière.
func _spray() -> void:
	var is_gravel: bool = kind == Kind.GRAVEL
	for other: Car in _gadget.targets(-1.0, JET_ANGLE, Vector2(0.0, JET_RANGE)):
		other.shoved.emit(_car)
		if is_gravel:
			other.thrust(-other.linear_velocity * GRAVEL_LOSS)
			other.take_bullet(_car, other.to_global(Vector3(0.0, 0.8, 1.6)), GRAVEL_DAMAGE)
		else:
			other.linear_velocity += (Vector3.UP * 0.25 - _flat_front()) * BLAST_PUSH
	Shockwave.show_wave(_car, _car.global_position - _flat_front() * JET_RANGE * 0.4,
			JET_RANGE * 0.5, SAND_COLOR if is_gravel else Color(0.6, 0.85, 1.0))


## Coupe le moteur de la voiture de devant. Faux s'il n'y en a pas à portée.
func _jam() -> bool:
	var victim: Car = _gadget.find_target(1.0, JAM_ANGLE, Vector2(0.0, JAM_RANGE))
	if not victim:
		return false
	victim.shoved.emit(_car)
	victim.stall(JAM_TIME)
	Shockwave.show_wave(_car, victim.global_position, 4.0, JAM_COLOR)
	return true


## Éclair rose vers l'arrière : ébloui, chaque poursuivant lève le pied et fait un écart.
func _dazzle() -> void:
	for other: Car in _gadget.targets(-1.0, FLASH_ANGLE, Vector2(0.0, FLASH_RANGE)):
		other.shoved.emit(_car)
		var away: float = signf(_car.to_local(other.global_position).x + 0.01)
		other.thrust(-other.linear_velocity * FLASH_LOSS
				+ other.global_basis.x * away * FLASH_SWERVE)
	Shockwave.show_wave(_car, _car.global_position - _flat_front() * 4.0, 7.0, FLASH_COLOR)


func _drop_crate(side: float) -> bool:
	var crate: Breakable = (load("res://scenes/props/caisse.tscn") as PackedScene).instantiate()
	crate.slowdown = 4.0
	crate.reset_delay = 0.0
	crate.broken.connect(func(prop: Breakable, _velocity: Vector3) -> void: prop.queue_free())
	return _gadget.lay(crate, side)


func _sand() -> OilSpill:
	var spill: OilSpill = OilSpill.new()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = SAND_COLOR
	material.roughness = 1.0
	spill.material = material
	spill.size = Vector2.ONE * OilSpill.DIAMETER * 1.6
	spill.surface = preload("res://resources/surfaces/sand.tres")
	return spill
