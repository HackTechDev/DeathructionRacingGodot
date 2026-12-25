class_name CityBreakables
extends Node3D
## Mobilier léger des trottoirs : il s'envole au passage d'une voiture, et revient quand
## personne ne regarde. Une borne d'incendie laisse jaillir l'eau.

## Un objet vient de céder. `car` : la voiture qui l'a renversé.
signal broken(car: Car)

const CELL: float = 12.0
## Distance à laquelle la voiture touche l'objet, de son milieu (m).
const TOUCH: float = 2.3
const FURTHER_TOUCH: float = 1.1
## Vitesse perdue dans le choc (m/s), et vitesse minimale pour renverser.
const SLOWDOWN: float = 0.6
const MIN_SPEED: float = 1.5
const LIFETIME: float = 7.0
## Remis en place après ce temps, si le joueur est loin (s et m).
const RESET_TIME: float = 30.0
const RESET_DISTANCE: float = 90.0
const GEYSER_TIME: float = 14.0
const DEBRIS_LAYER: int = 4
const WORLD_LAYER: int = 1

## Un objet : son lot, son rang dans ce lot, et sa place.
class Item:
	var batch: MultiMesh
	var index: int
	var mesh: Mesh
	var place: Transform3D
	var color: Color
	var is_hydrant: bool = false
	var down_time: float = 0.0


var _items: Dictionary[Vector2i, Array] = {}
var _down: Array[Item] = []


func add_item(batch: MultiMesh, index: int, mesh: Mesh, place: Transform3D, color: Color, is_hydrant: bool) -> void:
	var item: Item = Item.new()
	item.batch = batch
	item.index = index
	item.mesh = mesh
	item.place = place
	item.color = color
	item.is_hydrant = is_hydrant
	var cell: Vector2i = _cell_of(place.origin)
	if not _items.has(cell):
		_items[cell] = [] as Array[Item]
	_items[cell].append(item)


func count() -> int:
	var total: int = 0
	for cell: Vector2i in _items:
		total += _items[cell].size()
	return total


## Objet le plus proche, pour les essais.
func nearest_hydrant(place: Vector3) -> Item:
	var best: Item = null
	for cell: Vector2i in _items:
		for item: Item in _items[cell]:
			if not item.is_hydrant:
				continue
			if not best or item.place.origin.distance_to(place) < best.place.origin.distance_to(place):
				best = item
	return best


func update(delta: float, cars: Array[Car], player: Vector3) -> void:
	for car: Car in cars:
		if car.linear_velocity.length() > MIN_SPEED:
			_hit_around(car)
	for i: int in range(_down.size() - 1, -1, -1):
		_down[i].down_time += delta
		if _down[i].down_time > RESET_TIME and _down[i].place.origin.distance_to(player) > RESET_DISTANCE:
			_down[i].batch.set_instance_transform(_down[i].index, _down[i].place)
			_down[i].down_time = 0.0
			_down.remove_at(i)


func _hit_around(car: Car) -> void:
	var middle: Vector2i = _cell_of(car.global_position)
	for x: int in range(-1, 2):
		for y: int in range(-1, 2):
			for item: Item in _items.get(middle + Vector2i(x, y), [] as Array[Item]):
				if item.down_time > 0.0:
					continue
				var local: Vector3 = car.to_local(item.place.origin)
				if absf(local.x) < FURTHER_TOUCH + 0.3 and absf(local.z) < TOUCH + 0.4 and absf(local.y) < 1.6:
					_knock(item, car)


func _knock(item: Item, car: Car) -> void:
	var velocity: Vector3 = car.linear_velocity
	# Sans passer pour un choc contre un mur.
	car.thrust(velocity.move_toward(Vector3.ZERO, SLOWDOWN) - velocity)
	item.down_time = 0.001
	item.batch.set_instance_transform(item.index, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), item.place.origin))
	_down.append(item)
	_throw(item, velocity)
	if item.is_hydrant:
		_spring(item.place.origin)
	if SoundBank.is_audible:
		_play(SoundBank.impact(), item.place.origin, -6.0, 1.6)
	broken.emit(car)


func _throw(item: Item, velocity: Vector3) -> void:
	var debris: RigidBody3D = RigidBody3D.new()
	debris.mass = 12.0
	debris.collision_layer = DEBRIS_LAYER
	debris.collision_mask = WORLD_LAYER
	var bounds: AABB = item.mesh.get_aabb()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = bounds.size * 0.85
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	debris.add_child(shape)
	# La teinte de l'exemplaire demande un lot, même d'un seul objet.
	var look: MultiMeshInstance3D = MultiMeshInstance3D.new()
	look.multimesh = MultiMesh.new()
	look.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	look.multimesh.use_colors = true
	look.multimesh.mesh = item.mesh
	look.multimesh.instance_count = 1
	look.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY, -bounds.get_center()))
	look.multimesh.set_instance_color(0, item.color)
	debris.add_child(look)
	add_child(debris)
	debris.global_transform = item.place.translated_local(bounds.get_center() + Vector3.UP * 0.1)
	debris.linear_velocity = velocity * randf_range(0.7, 1.05) \
			+ Vector3(randf_range(-1.5, 1.5), randf_range(3.0, 6.0), randf_range(-1.5, 1.5))
	debris.angular_velocity = Vector3(randf_range(-7.0, 7.0), randf_range(-7.0, 7.0), randf_range(-7.0, 7.0))
	debris.reset_physics_interpolation()
	Remains.leave(debris, LIFETIME)


## Colonne d'eau, à la place de la borne.
func _spring(place: Vector3) -> void:
	var water: GPUParticles3D = GPUParticles3D.new()
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 7.0
	process.initial_velocity_min = 9.0
	process.initial_velocity_max = 12.5
	process.gravity = Vector3(0.0, -11.0, 0.0)
	process.scale_min = 0.6
	process.scale_max = 1.6
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.82, 0.92, 1.0, 0.45)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.roughness = 0.2
	var drop: QuadMesh = QuadMesh.new()
	drop.size = Vector2(0.24, 0.42)
	drop.material = material
	water.amount = 160
	water.lifetime = 2.1
	water.process_material = process
	water.draw_pass_1 = drop
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.visibility_aabb = AABB(Vector3(-4.0, -1.0, -4.0), Vector3(8.0, 11.0, 8.0))
	add_child(water)
	water.global_position = place
	if SoundBank.is_audible:
		var sound: AudioStreamPlayer3D = _play(SoundBank.rain(), place, -4.0, 1.3)
		get_tree().create_timer(GEYSER_TIME, false).timeout.connect(sound.queue_free)
	var fade: Tween = water.create_tween()
	fade.tween_property(water, ^"emitting", false, 0.0).set_delay(GEYSER_TIME)
	fade.tween_callback(water.queue_free).set_delay(water.lifetime)


func _play(stream: AudioStream, place: Vector3, volume: float, pitch: float) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = &"Effets"
	player.volume_db = volume
	player.pitch_scale = pitch
	player.unit_size = 8.0
	player.max_distance = 110.0
	add_child(player)
	player.global_position = place
	player.finished.connect(player.queue_free)
	player.play()
	return player


func _cell_of(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / CELL), floori(place.z / CELL))
