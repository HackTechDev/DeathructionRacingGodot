class_name CarScratches
extends Node
## Traces de frottement : rayures sur la carrosserie et gerbe d'étincelles.
## Enfant d'une voiture.
##
## Chaque rayure est une fine lame posée sur la pièce touchée : elle la suit si la pièce
## se déforme ou se détache.

## Pièces pouvant être rayées. Leur maillage est un TaperedBoxMesh.
const LEFT_PARTS: PackedStringArray = [
	"DoorFrontLeft", "DoorRearLeft", "FenderFrontLeft", "FenderRearLeft", "Nose", "Tail",
]
const RIGHT_PARTS: PackedStringArray = [
	"DoorFrontRight", "DoorRearRight", "FenderFrontRight", "FenderRearRight", "Nose", "Tail",
]
## Distingue les rayures des autres pièces.
const SCRATCH_META: StringName = &"scratch"
## Au-delà, les plus anciennes disparaissent.
const MAX_SCRATCHES: int = 90
const SCRATCHES_PER_METER: float = 0.35
const MAX_SCRATCHES_PER_SCRAPE: int = 4
const MIN_LENGTH: float = 0.15
const MAX_LENGTH: float = 0.75
const MIN_WIDTH: float = 0.006
const MAX_WIDTH: float = 0.028
const RELIEF: float = 0.006
## Dispersion des rayures autour du point de contact, le long de la tôle (m).
const SPREAD: float = 0.35
## Frottement nécessaire aux étincelles, sur un intervalle de la voiture (m).
const SPARK_DISTANCE: float = 1.0
const SPARK_DURATION: float = 0.3

@export var bare_metal: Material
@export var dark_metal: Material

var _scratches: Array[MeshInstance3D] = []
var _blade: BoxMesh = BoxMesh.new()
var _spark_timer: float = 0.0
var _spark_place: Vector3

@onready var _car: Car = get_parent()
@onready var _batch: CarBatch = $"../CarBatch"
@onready var _crumple: CarCrumple = $"../CarCrumple"
@onready var _paint: Node3D = $"../Body/Paint"
@onready var _sparks: GPUParticles3D = $Sparks
## Étincelles soignées : voir `ParticleLook`.
@onready var _spray: SparkSpray = $Spray


func _ready() -> void:
	_car.scraped.connect(_on_scraped)
	_car.impacted.connect(_on_impacted)
	($"../CarDamage" as CarDamage).repaired.connect(_clear)


func _physics_process(delta: float) -> void:
	_spark_timer -= delta
	_sparks.emitting = _spark_timer > 0.0 and ParticleLook.look == ParticleLook.Look.PLAIN
	if _sparks.emitting:
		_sparks.global_position = _spark_place


## Fait jaillir des étincelles d'un point du monde.
func spark_at(place: Vector3) -> void:
	_spark_timer = SPARK_DURATION
	_spark_place = place
	_spray.scrape(place, _car.linear_velocity, _away_from(place), SPARK_DURATION)


## Du point touché vers le milieu de la voiture, à plat.
func _away_from(place: Vector3) -> Vector3:
	return ((_car.global_position - place) * Vector3(1.0, 0.0, 1.0)).normalized()


func _on_scraped(distance: float, direction: Vector3) -> void:
	if distance > SPARK_DISTANCE:
		spark_at(_car.to_global(_car.contact_point))
	if _car.damage.intensity <= 0.0:
		return
	var count: int = clampi(
			roundi(distance * SCRATCHES_PER_METER), 1, MAX_SCRATCHES_PER_SCRAPE)
	for i: int in count:
		_scratch(direction)


## Un choc raye aussi la tôle, là où elle a touché.
func _on_impacted(velocity_change: Vector3) -> void:
	# Sans contact, c'est un appui brutal, pas un choc.
	if _car.get_contact_count() > 0:
		var place: Vector3 = _car.to_global(_car.contact_point)
		_spray.hit(place, _car.linear_velocity, _away_from(place), velocity_change.length())
	if _car.damage.intensity <= 0.0 or _car.contact_point == Vector3.ZERO:
		return
	var direction: Vector3 = Vector3(-signf(velocity_change.x), 0.0, 0.0)
	if absf(velocity_change.z) > absf(velocity_change.x):
		direction = Vector3(0.0, 0.0, -signf(velocity_change.z))
	for i: int in 2:
		_scratch(direction)


func _scratch(direction: Vector3) -> void:
	var part: MeshInstance3D = _find_part(direction)
	if not part:
		return
	var scratch: MeshInstance3D = MeshInstance3D.new()
	scratch.mesh = _blade
	scratch.material_override = bare_metal if randf() < 0.6 else dark_metal
	scratch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scratch.transform = _place_on(part, direction)
	scratch.set_meta(SCRATCH_META, true)
	part.add_child(scratch)
	_batch.refresh_scratches()
	_scratches.append(scratch)
	if _scratches.size() > MAX_SCRATCHES:
		var oldest: MeshInstance3D = _scratches.pop_front()
		oldest.queue_free()


## Pièce encore en place la plus proche du contact, sur la face touchée.
func _find_part(direction: Vector3) -> MeshInstance3D:
	var names: PackedStringArray = ["Nose"] if direction.z > 0.0 else ["Tail"]
	if direction.x != 0.0:
		names = LEFT_PARTS if direction.x > 0.0 else RIGHT_PARTS
	var contact: Vector3 = _paint.to_local(_car.to_global(_car.contact_point))
	var nearest: MeshInstance3D = null
	var smallest_gap: float = INF
	for part_name: String in names:
		var part: MeshInstance3D = _paint.get_node(part_name)
		if not part.visible:
			continue
		# Un peu de hasard, pour que les pièces voisines soient touchées aussi.
		var gap: float = absf(part.position.z - contact.z) + randf() * SPREAD
		if gap < smallest_gap:
			nearest = part
			smallest_gap = gap
	return nearest


## Pose d'une rayure sur la face inclinée d'une pièce, dans le repère de celle-ci.
func _place_on(part: MeshInstance3D, direction: Vector3) -> Transform3D:
	var box: TaperedBoxMesh = _crumple.original_mesh(part) as TaperedBoxMesh
	var is_side: bool = direction.x != 0.0
	var side: float = direction.x + direction.z
	var ratio: float = randf_range(0.08, 0.92)
	# Écarts à l'axe du bas et du haut de la face, puis sa demi-longueur à cette hauteur.
	var low: float = side * (box.bottom_size.x if is_side else box.bottom_size.y) * 0.5
	var high: float = side * (box.top_size.x if is_side else box.top_size.y) * 0.5 \
			+ (box.top_offset.x if is_side else box.top_offset.y)
	var size: Vector2 = box.bottom_size.lerp(box.top_size, ratio)
	var half_length: float = (size.y if is_side else size.x) * 0.5
	var length: float = minf(randf_range(MIN_LENGTH, MAX_LENGTH), half_length * 1.9)
	var contact: Vector3 = part.to_local(_car.to_global(_car.contact_point))
	var along: float = (contact.z if is_side else contact.x) + randf_range(-SPREAD, SPREAD)
	var limit: float = half_length - length * 0.5
	along = clampf(along, -limit, limit)
	var out: float = lerpf(low, high, ratio)
	var up: Vector3 = Vector3(0.0, box.height, 0.0) + direction.abs() * (high - low)
	up = up.normalized()
	var axis: Vector3 = Vector3.BACK if is_side else Vector3.RIGHT
	# Une rayure n'est jamais parfaitement horizontale.
	var normal: Vector3 = up.cross(axis).normalized()
	var tilt: Basis = Basis(normal, randf_range(-0.09, 0.09))
	var width: float = randf_range(MIN_WIDTH, MAX_WIDTH)
	var basis: Basis = Basis(
			normal * RELIEF, tilt * up * width, tilt * normal.cross(up) * length)
	var place: Vector3 = direction.abs() * out + axis * along
	place.y = (ratio - 0.5) * box.height
	# Sur une tôle galbée ou déjà froissée, la rayure suit la surface.
	if box.bend:
		place = box.bend.place(place)
	return Transform3D(basis, place + _crumple.offset_at(part, place))


func _clear() -> void:
	for scratch: MeshInstance3D in _scratches:
		if is_instance_valid(scratch):
			scratch.queue_free()
	_scratches.clear()
	_batch.refresh_scratches()
