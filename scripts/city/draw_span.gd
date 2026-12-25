@tool
class_name DrawSpan
extends Node3D
## Travée mobile d'une digue : deux volets qui se lèvent pour laisser passer un yacht. À
## mi-course, ils font un tremplin. +Z suit la rue.

signal announced(text: String)

enum Phase { CLOSED, WARNING, RISING, RAMP, OPENING, OPEN, LOWERING }

## Longueur d'un volet, un nombre entier de pas de la digue (m).
const LEAF: float = CityStreets.STEP * 2.0
const WIDTH: float = CityPaving.WALL_DISTANCE + CityPaving.WALL_THICKNESS
const THICKNESS: float = 0.7
const RAIL: float = 0.75
## Barrières, comptées du milieu du pont, et arrêt des voitures avant elles (m).
const GATE: float = LEAF + 5.0
const STOP: float = 3.5
const SIGHT: float = 70.0
## Inclinaisons du tremplin et du pont grand ouvert (rad).
const RAMP_ANGLE: float = 0.36
const OPEN_ANGLE: float = 1.02
## Durée de chaque phase, dans l'ordre (s).
const TIMES: PackedFloat32Array = [75.0, 6.0, 3.0, 12.0, 4.0, 22.0, 7.0]
## Le yacht attend à cette distance, d'un côté puis de l'autre (m).
const YACHT_REACH: float = 115.0
const HEARD: float = 260.0
const ARM_LENGTH: float = 4.6

var phase: Phase = Phase.CLOSED
var time: float = 0.0

var _leaves: Array[AnimatableBody3D] = []
var _arms: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _yacht: MeshInstance3D
var _yacht_side: float = 1.0
var _bell_timer: float = 0.0
var _level: float = 0.0


## `level` : hauteur de la chaussée au-dessus de l'eau (m).
func _init(level: float = 6.0) -> void:
	_level = level


func _ready() -> void:
	var steel: ArrayMesh = _leaf_model()
	for side: float in [1.0, -1.0] as Array[float]:
		var leaf: AnimatableBody3D = AnimatableBody3D.new()
		leaf.sync_to_physics = false
		leaf.transform = _hinge(side)
		leaf.add_child(_shape(Vector3(WIDTH * 2.0, THICKNESS, LEAF), Vector3(0.0, -THICKNESS * 0.5, LEAF * 0.5)))
		for x: float in [1.0, -1.0] as Array[float]:
			leaf.add_child(_shape(Vector3(0.3, RAIL, LEAF), Vector3(x * (WIDTH - 0.15), RAIL * 0.5, LEAF * 0.5)))
		leaf.add_child(_instance(steel))
		add_child(leaf)
		_leaves.append(leaf)
		var booth: MeshInstance3D = _instance(_booth_model())
		booth.transform = Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI),
				Vector3(side * (WIDTH + 2.0), 0.0, side * (LEAF + 3.0)))
		add_child(booth)
		# À droite de qui arrive.
		var post: Node3D = Node3D.new()
		post.position = Vector3(side * -CityStreets.HALF_WIDTH, 0.0, -side * GATE)
		post.rotation.y = 0.0 if side < 0.0 else PI
		add_child(post)
		var mast: MeshInstance3D = _instance(_mast_model())
		post.add_child(mast)
		var arm: Node3D = Node3D.new()
		arm.position = Vector3(0.0, 1.05, 0.0)
		arm.rotation.z = PI * 0.47
		arm.add_child(_instance(_arm_model()))
		post.add_child(arm)
		_arms.append(arm)
		var lamp: MeshInstance3D = _instance(_lamp_model())
		lamp.visible = false
		post.add_child(lamp)
		_lamps.append(lamp)
	_yacht = _instance(CityProps.yacht())
	add_child(_yacht)
	_moor(1.0)


## Rien ne bouge pendant une course, ni dans l'éditeur.
func update(delta: float, cars: Array[Car], player: Vector3) -> void:
	time += delta
	var duration: float = TIMES[phase]
	var is_over: bool = time >= duration
	# Personne ne doit se trouver sur le pont quand il s'ouvre, sauf un joueur téméraire.
	if phase == Phase.WARNING and is_over and time < duration + 6.0:
		for car: Car in cars:
			if absf(to_local(car.global_position).z) < LEAF + 3.0 and absf(to_local(car.global_position).x) < 8.0 \
					and not car.controller is PlayerController:
				is_over = false
	var part: float = clampf(time / duration, 0.0, 1.0)
	match phase:
		Phase.RISING:
			_tilt(lerpf(0.0, RAMP_ANGLE, smoothstep(0.0, 1.0, part)))
		Phase.OPENING:
			_tilt(lerpf(RAMP_ANGLE, OPEN_ANGLE, smoothstep(0.0, 1.0, part)))
		Phase.OPEN:
			_sail(part)
		Phase.LOWERING:
			_tilt(lerpf(OPEN_ANGLE, 0.0, smoothstep(0.0, 1.0, part)))
	_swing_arms(delta, cars)
	_ring(delta)
	if not is_over:
		return
	time = 0.0
	if phase == Phase.OPEN:
		_moor(-_yacht_side)
	phase = posmod(phase + 1, Phase.size()) as Phase
	if phase == Phase.WARNING and player.distance_to(global_position) < HEARD:
		announced.emit("Le pont va se lever !")


func is_passable() -> bool:
	return phase == Phase.CLOSED


## Distance avant la barrière pour une voiture qui arrive, ou INF si rien ne la retient (m).
func distance_to_gate(car: Car) -> float:
	if is_passable():
		return INF
	var place: Vector3 = to_local(car.global_position)
	if absf(place.x) > WIDTH + 2.0:
		return INF
	var heading: float = signf((global_basis.inverse() * car.global_basis.z).z)
	var distance: float = -place.z * heading - GATE - STOP
	return distance if distance > -STOP and distance < SIGHT else INF


func _hinge(side: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(0.0, 0.0, -side * LEAF))


func _tilt(angle: float) -> void:
	for i: int in 2:
		_leaves[i].transform = _hinge(1.0 if i == 0 else -1.0) * Transform3D(Basis(Vector3.RIGHT, -angle), Vector3.ZERO)


## Les barrières se baissent, et cèdent sous une voiture.
func _swing_arms(delta: float, cars: Array[Car]) -> void:
	var is_shut: bool = phase != Phase.CLOSED
	for i: int in 2:
		var arm: Node3D = _arms[i]
		arm.rotation.z = move_toward(arm.rotation.z, 0.0 if is_shut else PI * 0.47, delta * 0.9)
		_lamps[i].visible = is_shut and int(Time.get_ticks_msec() / 350.0) % 2 == i
		if not is_shut:
			arm.visible = true
			continue
		if not arm.visible or arm.rotation.z > 0.4:
			continue
		for car: Car in cars:
			var place: Vector3 = (arm.get_parent() as Node3D).to_local(car.global_position)
			if absf(place.z) < 2.4 and place.x > -1.0 and place.x < ARM_LENGTH + 0.8:
				_snap(arm, car.linear_velocity)


func _snap(arm: Node3D, velocity: Vector3) -> void:
	arm.visible = false
	var debris: RigidBody3D = RigidBody3D.new()
	debris.collision_layer = CityBreakables.DEBRIS_LAYER
	debris.collision_mask = CityBreakables.WORLD_LAYER
	debris.add_child(_shape(Vector3(ARM_LENGTH, 0.12, 0.08), Vector3(ARM_LENGTH * 0.5, 0.0, 0.0)))
	debris.add_child(_instance(_arm_model()))
	add_child(debris)
	debris.global_transform = arm.global_transform
	debris.linear_velocity = velocity * 0.9 + Vector3.UP * 4.0
	debris.angular_velocity = Vector3(3.0, 5.0, 4.0)
	debris.reset_physics_interpolation()
	Remains.leave(debris, CityBreakables.LIFETIME)


func _ring(delta: float) -> void:
	if not SoundBank.is_audible or phase not in [Phase.WARNING, Phase.RISING, Phase.LOWERING]:
		return
	_bell_timer -= delta
	if _bell_timer > 0.0:
		return
	_bell_timer = 0.55
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = SoundBank.bell()
	player.bus = &"Effets"
	player.unit_size = 14.0
	player.max_distance = HEARD
	player.volume_db = -8.0
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _moor(side: float) -> void:
	_yacht_side = side
	_sail(0.0)


## Le yacht passe d'un côté à l'autre, sous le pont ouvert.
func _sail(part: float) -> void:
	var along: float = lerpf(1.0, -1.0, smoothstep(0.0, 1.0, part)) * _yacht_side
	_yacht.transform = Transform3D(Basis(Vector3.UP, -_yacht_side * PI * 0.5),
			Vector3(along * YACHT_REACH, -_level, 0.0))


func _shape(size: Vector3, place: Vector3) -> CollisionShape3D:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = place
	return shape


func _instance(mesh: Mesh) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	return part


static func _leaf_model() -> ArrayMesh:
	return CityBuildings.once(&"draw_leaf", func(model: SceneryModel) -> void:
		var steel: Color = Color(0.3, 0.32, 0.36)
		model.box(Vector3(WIDTH * 2.0, THICKNESS, LEAF - 0.06), Vector3(0.0, -THICKNESS * 0.5, LEAF * 0.5), steel)
		# Caillebotis, et bande jaune au bout.
		for i: int in 15:
			model.box(Vector3(CityStreets.HALF_WIDTH * 2.0, 0.012, 0.3), Vector3(0.0, 0.0, 0.5 + i * 0.78), steel.darkened(0.4))
		for i: int in 10:
			model.box(Vector3(1.0, 0.014, 0.5), Vector3(-4.5 + i, 0.002, LEAF - 0.35),
					Color(0.95, 0.75, 0.1) if i % 2 == 0 else CityFurniture.DARK)
		for side: float in [1.0, -1.0] as Array[float]:
			model.box(Vector3(0.12, 0.012, LEAF), Vector3(side * 4.75, 0.004, LEAF * 0.5), CityFurniture.WHITE)
			model.box(Vector3(0.3, 0.12, LEAF), Vector3(side * (WIDTH - 0.15), RAIL, LEAF * 0.5), CityFurniture.WHITE)
			for i: int in 7:
				model.box(Vector3(0.14, RAIL, 0.14), Vector3(side * (WIDTH - 0.15), RAIL * 0.5, 0.4 + i * 1.86), CityFurniture.WHITE)
			model.box(Vector3(0.1, 0.1, LEAF), Vector3(side * (WIDTH + 0.05), -0.4, LEAF * 0.5), CityBuildings.CYAN,
					SceneryModel.Finish.NEON)
			model.beam(Vector3(side * 3.5, -THICKNESS, 0.3), Vector3(side * 3.5, -THICKNESS - 0.9, 0.3), 0.6, steel)
			model.beam(Vector3(side * 3.5, -THICKNESS - 0.8, 0.3), Vector3(side * 3.5, -THICKNESS, LEAF * 0.8), 0.35, steel))


## Tour de manœuvre, au bord de la digue, sur son pilier.
static func _booth_model() -> ArrayMesh:
	return CityBuildings.once(&"draw_booth", func(model: SceneryModel) -> void:
		model.box(Vector3(3.4, 12.0, 3.4), Vector3(0.0, -6.2, 0.0), Color(0.7, 0.67, 0.7))
		model.box(Vector3(2.9, 4.4, 2.9), Vector3(0.0, 2.0, 0.0), Color(1.0, 0.72, 0.68))
		model.box(Vector3(3.1, 1.3, 3.1), Vector3(0.0, 4.9, 0.0), CityBuildings.WARM, SceneryModel.Finish.NIGHT_LAMP)
		model.box(Vector3(3.7, 0.3, 3.7), Vector3(0.0, 5.7, 0.0), CityFurniture.WHITE)
		model.box(Vector3(3.8, 0.12, 3.8), Vector3(0.0, 5.5, 0.0), CityBuildings.PINK, SceneryModel.Finish.NEON)
		model.ball(0.3, 0.6, 7, Vector3(0.0, 6.2, 0.0), CityBuildings.RED, SceneryModel.Finish.BLINK))


static func _mast_model() -> ArrayMesh:
	return CityBuildings.once(&"draw_mast", func(model: SceneryModel) -> void:
		model.box(Vector3(0.4, 1.2, 0.4), Vector3(0.0, 0.6, 0.0), Color(0.95, 0.75, 0.1))
		model.beam(Vector3.UP, Vector3(0.0, 2.9, 0.0), 0.12, CityFurniture.STEEL)
		model.box(Vector3(0.6, 0.6, 0.12), Vector3(0.0, 2.7, 0.0), CityFurniture.DARK))


static func _lamp_model() -> ArrayMesh:
	return CityBuildings.once(&"draw_lamp", func(model: SceneryModel) -> void:
		for z: float in [0.1, -0.1] as Array[float]:
			model.tube(0.2, 0.2, 0.05, 12, Vector3(0.0, 2.7, z), CityBuildings.RED, SceneryModel.Finish.NEON,
					Vector3(PI * 0.5, 0.0, 0.0)))


static func _arm_model() -> ArrayMesh:
	return CityBuildings.once(&"draw_arm", func(model: SceneryModel) -> void:
		for i: int in 6:
			model.box(Vector3(ARM_LENGTH / 6.0, 0.14, 0.08), Vector3((i + 0.5) * ARM_LENGTH / 6.0, 0.0, 0.0),
					CityFurniture.WHITE if i % 2 == 0 else Color(0.85, 0.1, 0.1)))
