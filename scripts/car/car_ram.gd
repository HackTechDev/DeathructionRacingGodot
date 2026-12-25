class_name CarRam
extends Node3D
## Bélier latéral : sort du flanc, à gauche ou à droite, et repousse violemment la
## voiture d'à côté. Contre un mur, c'est lui qui repousse la voiture. Enfant d'une voiture.
## Caché si le modèle n'en a pas, sauf si l'atelier en a monté un.

signal struck(target: Car)

## Course de la tête (m), et vitesses de sortie et de rentrée (m/s).
const STROKE: float = 1.25
const OUT_SPEED: float = 15.0
const BACK_SPEED: float = 2.5
## Temps pendant lequel le bélier reste sorti (s).
const HOLD_TIME: float = 0.2
## Tête rentrée : distance à l'axe et hauteur au-dessus du sol (m).
const HEAD_REST: Vector2 = Vector2(1.14, 0.62)
const HEAD_SIZE: Vector3 = Vector3(0.1, 0.24, 0.9)
## La recherche part de l'intérieur de la voiture, pour voir aussi ce qui touche son flanc (m).
const PROBE_START: float = 0.6
## Monde et voitures.
const HIT_MASK: int = 1 | 2
## Vitesse maximale donnée à une voiture légère (m/s).
const MAX_PUSH: float = 13.0
## Petit soulèvement, qui décolle les pneus, par rapport à la poussée.
const LIFT: float = 0.15
## Part de la poussée que reçoit en retour la voiture qui frappe : ses vérins l'amortissent.
const RECOIL: float = 0.25
## Poussée reçue en prenant appui sur un mur, par rapport à celle donnée à une voiture.
const WALL_SHARE: float = 1.4
## Rotation donnée par mètre de décalage du choc (rad/s), et sa limite.
const SPIN_PER_METER: float = 1.2
const MAX_SPIN: float = 2.0
## Une voiture est à portée dans ces limites : écart de côté et en long (m).
const REACH: Vector2 = Vector2(3.0, 1.8)
const SPARKS_TIME: float = 0.12

## Bélier monté à l'atelier : poussée (N·s) et temps de recharge (s).
const WORKSHOP_IMPULSE: float = 9000.0
const WORKSHOP_RECHARGE: float = 7.0
## Sur une voiture qui a déjà un bélier, l'atelier ne fait que l'accélérer.
const TUNED_RECHARGE: float = 0.6
## La tête rentrée dépasse à peine de la tôle (m).
const HEAD_GAP: float = 0.04

## Poussée (N·s), 0 sans bélier, et temps de recharge (s).
var impulse: float = 0.0
var recharge_time: float = 5.0
## De 0 à 1 (prêt).
var charge: float = 1.0
## Sortie du bélier (m) : positive à gauche, négative à droite.
var extension: float = 0.0

var _rest_x: float = HEAD_REST.x
var _side: float = 1.0
var _is_out: bool = false
var _has_struck: bool = false
var _hold_timer: float = 0.0
var _last_wanted: int = 0
var _sparks_timer: float = 0.0
var _probe: BoxShape3D = BoxShape3D.new()
var _sparks: GPUParticles3D
var _sound: AudioStreamPlayer3D

@onready var _car: Car = get_parent()
@onready var _arms: Array[Node3D] = [$Left/Arm, $Right/Arm]


func _ready() -> void:
	hide()
	set_physics_process(false)
	if _car.specs.ram_impulse > 0.0:
		_install(_car.specs.ram_impulse, _car.specs.ram_recharge_time)


## Monte le bélier de l'atelier, moins puissant que celui de la Tumbler.
func mount() -> void:
	if has_ram():
		recharge_time = _car.specs.ram_recharge_time * TUNED_RECHARGE
		return
	# La forme de collision, déjà à l'échelle du modèle, donne la place du flanc.
	var hull: BoxShape3D = ($"../BodyShape" as CollisionShape3D).shape
	_rest_x = hull.size.x * 0.5 + HEAD_GAP
	for side: Node3D in [$Left, $Right] as Array[Node3D]:
		(side.get_node("Housing") as Node3D).position.x += _rest_x - HEAD_REST.x
	_install(WORKSHOP_IMPULSE, WORKSHOP_RECHARGE)


func _install(new_impulse: float, new_recharge_time: float) -> void:
	impulse = new_impulse
	recharge_time = new_recharge_time
	show()
	set_physics_process(true)
	_probe.size = HEAD_SIZE
	pose(0.0)
	_car.teleported.connect(_reset)
	_sparks = $"../CarScratches/Sparks".duplicate()
	_sparks.top_level = true
	add_child(_sparks)
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = SoundBank.impact()
	_sound.bus = &"Effets"
	_sound.max_polyphony = 2
	_sound.unit_size = 12.0
	add_child(_sound)


func has_ram() -> bool:
	return impulse > 0.0


## Côté de la voiture à portée la plus proche : 1 à gauche, -1 à droite. 0 s'il n'y en a pas,
## ou si le bélier n'est pas prêt.
func side_in_reach() -> int:
	var side: int = 0
	if not has_ram() or charge < 1.0:
		return side
	var nearest: float = REACH.x
	for node: Node in get_tree().get_nodes_in_group(Car.GROUP):
		var other: Car = node as Car
		if other == _car or other in _car.gadget.allies or other.is_retired or other.is_held:
			continue
		var gap: Vector3 = _car.to_local(other.global_position)
		if absf(gap.x) < nearest and absf(gap.z) < REACH.y and absf(gap.y) < 1.5:
			nearest = absf(gap.x)
			side = 1 if gap.x > 0.0 else -1
	return side


## Montre le bélier sorti de cette longueur, signée comme `extension`.
func pose(new_extension: float) -> void:
	extension = new_extension
	for i: int in _arms.size():
		var length: float = maxf(extension if i == 0 else -extension, 0.0)
		_arms[i].position.x = _rest_x + length
		# Rentrées, les tiges dépasseraient dans l'habitacle.
		(_arms[i].get_node("Rods") as Node3D).visible = length > 0.02


func _physics_process(delta: float) -> void:
	_sparks_timer -= delta
	if _sparks_timer <= 0.0:
		_sparks.emitting = false
	charge = minf(charge + delta / recharge_time, 1.0)
	var wanted: int = _car.controller.ram if _car.controller and not _car.is_held else 0
	if wanted != 0 and wanted != _last_wanted and charge >= 1.0:
		launch(wanted)
	_last_wanted = wanted
	if _is_out:
		_push_out(delta)
	elif extension != 0.0:
		pose(move_toward(extension, 0.0, BACK_SPEED * delta))


## Sort le bélier de ce côté : 1 à gauche, -1 à droite.
func launch(side: int) -> void:
	charge = 0.0
	_is_out = true
	_has_struck = false
	_hold_timer = HOLD_TIME
	pose(0.0)
	_side = side
	_play_sound(1.7, -8.0)


func _push_out(delta: float) -> void:
	var wanted: float = minf(absf(extension) + OUT_SPEED * delta, STROKE)
	if wanted >= STROKE:
		_hold_timer -= delta
	var start: Transform3D = _car.global_transform * transform \
			* Transform3D(Basis.IDENTITY, Vector3(_side * PROBE_START, HEAD_REST.y, 0.0))
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform = start
	query.collision_mask = HIT_MASK
	query.exclude = [_car.get_rid()]
	var outward: Vector3 = start.basis.x * _side
	var reach: float = _rest_x - PROBE_START + wanted
	query.motion = outward * reach
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var free_part: PackedFloat32Array = space.cast_motion(query)
	# Le bélier s'arrête contre ce qu'il touche, voiture ou mur.
	if not free_part.is_empty() and free_part[1] < 1.0:
		var free_reach: float = free_part[0] * reach
		query.transform.origin += outward * (free_part[1] * reach + 0.03)
		query.motion = Vector3.ZERO
		if not _has_struck:
			_hit_something(space, query, outward)
		wanted = clampf(free_reach - _rest_x + PROBE_START, 0.0, wanted)
		_hold_timer -= delta
	pose(_side * wanted)
	if _hold_timer <= 0.0:
		_is_out = false


## Frappe la voiture touchée, sinon prend appui sur le mur.
func _hit_something(
		space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D, outward: Vector3
) -> void:
	var place: Vector3 = query.transform.origin
	for hit: Dictionary in space.intersect_shape(query, 4):
		var target: Car = hit["collider"] as Car
		if target:
			_show_hit(place)
			_strike(target, outward, place)
			return
	var rest: Dictionary = space.get_rest_info(query)
	# Une bosse du sol n'est pas un appui.
	if rest.is_empty() or absf((rest["normal"] as Vector3).y) > 0.7:
		return
	_show_hit(place)
	var flat: Vector3 = Vector3(outward.x, 0.0, outward.z).normalized()
	_car.thrust((Vector3.UP * LIFT - flat) * impulse / _car.mass * WALL_SHARE)


func _show_hit(place: Vector3) -> void:
	_has_struck = true
	_sparks_timer = SPARKS_TIME
	_sparks.global_position = place
	_sparks.emitting = true
	_play_sound(0.75, 2.0)


func _strike(target: Car, outward: Vector3, place: Vector3) -> void:
	if target.is_held or target.is_retired:
		return
	target.shoved.emit(_car)
	target.contact_point = target.to_local(place)
	var push: float = minf(impulse / target.mass, MAX_PUSH)
	var flat: Vector3 = Vector3(outward.x, 0.0, outward.z).normalized()
	target.linear_velocity += (flat + Vector3.UP * LIFT) * push
	# Touchée à l'arrière ou à l'avant, elle part aussi en tête-à-queue.
	var spin: float = (place - target.global_position).cross(flat).y * SPIN_PER_METER
	target.angular_velocity += Vector3.UP * clampf(spin, -MAX_SPIN, MAX_SPIN)
	_car.thrust(-flat * push * RECOIL * target.mass / _car.mass)
	struck.emit(target)


func _reset() -> void:
	_is_out = false
	pose(0.0)


func _play_sound(pitch: float, volume: float) -> void:
	if SoundBank.is_audible:
		_sound.pitch_scale = pitch
		_sound.volume_db = volume
		_sound.play()
