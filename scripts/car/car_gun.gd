class_name CarGun
extends Node3D
## Mitrailleuse fixe tirant vers l'avant. Enfant d'une voiture ; inactive si le modèle
## n'en a pas, ou si elle a été arrachée avec le museau.

## Une balle part de `muzzle` et s'arrête en `end`, dans le repère du monde.
signal fired(muzzle: Vector3, end: Vector3, has_hit: bool)

const SHOT_INTERVAL: float = 0.07
const RANGE: float = 130.0
## Dispersion des tirs (radians).
const SPREAD: float = 0.012
## Le tir se corrige vers une voiture presque dans l'axe : angle (radians) et distance (m).
const AIM_ANGLE: float = 0.11
const AIM_RANGE: float = 90.0
## Échauffement par tir, et refroidissement par seconde.
const HEAT_PER_SHOT: float = 0.035
const COOLING: float = 0.38
## Une arme surchauffée ne tire plus avant d'être redescendue là.
const COOLED_HEAT: float = 0.35
## Monde, voitures et objets destructibles.
const HIT_MASK: int = 1 | 2 | 8
const PUSH_ON_PROPS: float = 9.0
const FLASH_TIME: float = 0.035
## Les étincelles durent un peu plus que l'éclair, pour ne pas clignoter en rafale (s).
const SPARKS_TIME: float = 0.09
const BARREL_SPIN: float = 32.0

## De 0 (froide) à 1 (surchauffe).
var heat: float = 0.0
var is_overheated: bool = false

var _timer: float = 0.0
var _flash_timer: float = 0.0
var _barrels: Node3D
var _tracer: MeshInstance3D
var _sparks: GPUParticles3D
var _sound: AudioStreamPlayer3D

@onready var _car: Car = get_parent()
@onready var _flash: Node3D = $Flash


func _ready() -> void:
	_flash.hide()
	if _car.specs.bullet_damage <= 0.0:
		set_physics_process(false)
		set_process(false)
		return
	var body: CarBody = $"../Body"
	_barrels = body.get_node(body.gun_barrels)
	_tracer = $Tracer
	_tracer.top_level = true
	_tracer.hide()
	_sparks = $"../CarScratches/Sparks".duplicate()
	_sparks.top_level = true
	add_child(_sparks)
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = SoundBank.gunshot()
	_sound.bus = &"Effets"
	_sound.max_polyphony = 4
	_sound.unit_size = 12.0
	add_child(_sound)


## Vrai tant que l'arme tient à la voiture.
func is_working() -> bool:
	return _barrels != null and _car.is_visible_in_tree() and _car.batch.is_attached(_barrels)


## Pour un ralenti : les tirs filmés se voient malgré la pause, sans en tirer d'autres.
func set_always_active(is_active: bool) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS if is_active else Node.PROCESS_MODE_INHERIT
	set_physics_process(not is_active and _car.specs.bullet_damage > 0.0)


func _process(delta: float) -> void:
	_flash_timer -= delta
	var is_flashing: bool = _flash_timer > 0.0
	_flash.visible = is_flashing
	_tracer.visible = is_flashing
	if _flash_timer < FLASH_TIME - SPARKS_TIME:
		_sparks.emitting = false


func _physics_process(delta: float) -> void:
	_timer -= delta
	var is_firing: bool = _car.controller != null and _car.controller.fire \
			and not _car.is_held and not is_overheated and is_working()
	if not is_firing:
		heat = maxf(heat - COOLING * delta, 0.0)
		is_overheated = is_overheated and heat > COOLED_HEAT
		return
	_barrels.rotate_object_local(Vector3.BACK, BARREL_SPIN * delta)
	_car.batch.turn_barrels()
	if _timer <= 0.0:
		_timer = SHOT_INTERVAL
		heat = minf(heat + HEAT_PER_SHOT, 1.0)
		is_overheated = heat >= 1.0
		_shoot()


func _shoot() -> void:
	var body: CarBody = _car.get_node("Body")
	var muzzle: Vector3 = _car.pose_of(body) * body.gun_muzzle
	var direction: Vector3 = _aim_from(muzzle)
	direction = (direction + Vector3(randfn(0.0, SPREAD), randfn(0.0, SPREAD * 0.5),
			randfn(0.0, SPREAD))).normalized()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			muzzle, muzzle + direction * RANGE, HIT_MASK, [_car.get_rid()])
	query.collide_with_areas = true
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var end: Vector3 = hit.get("position", query.to)
	if hit:
		_strike(hit["collider"], end, direction)
	show_shot(muzzle, end, not hit.is_empty())
	fired.emit(muzzle, end, not hit.is_empty())
	if SoundBank.is_audible:
		_sound.pitch_scale = randf_range(0.93, 1.07)
		_sound.play()


## Vers la voiture la plus proche de l'axe, sinon droit devant.
func _aim_from(muzzle: Vector3) -> Vector3:
	var forward: Vector3 = _car.global_basis.z
	var best: Vector3 = forward
	var best_angle: float = AIM_ANGLE
	for node: Node in get_tree().get_nodes_in_group(Car.GROUP):
		var other: Car = node as Car
		if other == _car or other.is_retired or other.damage.health() <= 0.0 \
				or muzzle.distance_to(other.global_position) > AIM_RANGE:
			continue
		var toward: Vector3 = muzzle.direction_to(other.global_position)
		var angle: float = forward.angle_to(toward)
		if angle < best_angle:
			best_angle = angle
			best = toward
	return best


func _strike(target: Object, place: Vector3, direction: Vector3) -> void:
	if target is Car:
		(target as Car).take_bullet(_car, place, _car.specs.bullet_damage)
	elif target is Breakable:
		(target as Breakable).shatter(direction * PUSH_ON_PROPS)


## Éclair, traceur et étincelles d'une balle.
func show_shot(muzzle: Vector3, end: Vector3, has_hit: bool) -> void:
	_flash_timer = FLASH_TIME
	_flash.global_position = muzzle
	var gap: Vector3 = end - muzzle
	if gap.length() > 0.5:
		# Le traceur est une boîte d'un mètre, étirée jusqu'au point touché.
		_tracer.global_transform = Transform3D(
				Basis.looking_at(gap).scaled_local(Vector3(1.0, 1.0, gap.length())),
				(muzzle + end) * 0.5)
	if has_hit:
		_sparks.global_position = end
		_sparks.emitting = true
