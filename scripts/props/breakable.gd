@tool
class_name Breakable
extends Area3D
## Objet de décor qui vole en éclats au passage d'une voiture : chaque maillage enfant
## devient un débris. Il ralentit à peine la voiture, et se remet en place plus tard.

## L'objet vient de céder. `velocity` : élan donné aux morceaux (m/s).
signal broken(prop: Breakable, velocity: Vector3)
signal restored(prop: Breakable)

const GROUP: StringName = &"breakables"
const DEBRIS_LAYER: int = 4
const WORLD_LAYER: int = 1
const PIECE_MASS: float = 6.0
const PIECE_LIFETIME: float = 8.0
const SOUND_RANGE: float = 120.0
## Écart horizontal sous lequel un objet plus haut est posé sur celui-ci (m).
const STACK_REACH: float = 1.0
## Distance au-delà de laquelle l'objet n'est plus dessiné en qualité basse (m).
const LOW_QUALITY_RANGE: float = 70.0

## Vitesse perdue par la voiture. Sous 1 m/s, le choc n'abîme pas la tôle.
@export_range(0.0, 0.9, 0.05, "suffix:m/s") var slowdown: float = 0.5
## Temps avant la remise en place. 0 = jamais.
@export_range(0.0, 120.0, 1.0, "suffix:s") var reset_delay: float = 25.0
@export_range(0.5, 3.0, 0.1) var sound_pitch: float = 1.4
## Détails ajoutés aux morceaux au lancement ; la scène garde des formes simples à régler.
@export var look: PropLook.Kind = PropLook.Kind.PLAIN

var is_broken: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	PropLook.dress(pieces(), look)
	add_to_group(GROUP)
	add_to_group(Settings.QUALITY_GROUP)
	apply_quality()
	body_entered.connect(_on_body_entered)


func apply_quality() -> void:
	for piece: MeshInstance3D in pieces():
		piece.visibility_range_end = LOW_QUALITY_RANGE \
				if Settings.quality == Settings.Quality.LOW else 0.0


## Morceaux de l'objet intact.
func pieces() -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for child: Node in get_children():
		if child is MeshInstance3D:
			result.append(child as MeshInstance3D)
	return result


func shatter(velocity: Vector3) -> void:
	if is_broken:
		return
	is_broken = true
	hide()
	for piece: MeshInstance3D in pieces():
		_throw(piece, velocity)
	_play_sound()
	broken.emit(self, velocity)
	_drop_neighbors_above(velocity)
	if reset_delay > 0.0 and not Remains.are_lasting:
		get_tree().create_timer(reset_delay, false, true).timeout.connect(_restore)


## Ce qui était posé sur l'objet tombe avec lui.
func _drop_neighbors_above(velocity: Vector3) -> void:
	for node: Node in get_parent().get_children():
		var other: Breakable = node as Breakable
		if not other or other.is_broken:
			continue
		var gap: Vector3 = other.position - position
		if gap.y > 0.5 and Vector2(gap.x, gap.z).length() < STACK_REACH:
			other.shatter(velocity * 0.4)


## Pas de remise en place sous une voiture : on réessaie un peu plus tard.
func _restore() -> void:
	if has_overlapping_bodies():
		get_tree().create_timer(2.0, false, true).timeout.connect(_restore)
		return
	is_broken = false
	show()
	restored.emit(self)


func _on_body_entered(body: Node3D) -> void:
	var car: Car = body as Car
	if not car or is_broken:
		return
	var velocity: Vector3 = car.linear_velocity
	car.linear_velocity = velocity.move_toward(Vector3.ZERO, slowdown)
	shatter(velocity)


func _throw(piece: MeshInstance3D, velocity: Vector3) -> void:
	var debris: RigidBody3D = RigidBody3D.new()
	debris.mass = PIECE_MASS
	debris.collision_layer = DEBRIS_LAYER
	debris.collision_mask = WORLD_LAYER
	var box: BoxShape3D = BoxShape3D.new()
	box.size = piece.get_aabb().size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	debris.add_child(shape)
	debris.add_child(_copy_of(piece))
	get_parent().add_child(debris)
	debris.global_transform = piece.global_transform
	debris.linear_velocity = velocity * randf_range(0.6, 1.1) + Vector3(
			randf_range(-2.5, 2.5), randf_range(1.5, 5.0), randf_range(-2.5, 2.5))
	debris.angular_velocity = Vector3(
			randf_range(-9.0, 9.0), randf_range(-9.0, 9.0), randf_range(-9.0, 9.0))
	debris.reset_physics_interpolation()
	Remains.leave(debris, PIECE_LIFETIME)


func _copy_of(piece: MeshInstance3D) -> MeshInstance3D:
	var copy: MeshInstance3D = MeshInstance3D.new()
	copy.mesh = piece.mesh
	return copy


func _play_sound() -> void:
	if not SoundBank.is_audible:
		return
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = SoundBank.impact()
	player.bus = &"Effets"
	player.pitch_scale = sound_pitch * randf_range(0.9, 1.1)
	player.volume_db = -6.0
	player.unit_size = 8.0
	player.max_distance = SOUND_RANGE
	get_parent().add_child(player)
	player.global_position = global_position
	player.finished.connect(player.queue_free)
	player.play()
