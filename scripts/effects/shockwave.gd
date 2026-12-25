class_name Shockwave
extends MeshInstance3D
## Onde qui repousse les voitures alentour, puis s'efface.

const DURATION: float = 0.45
const HEIGHT: float = 0.6

var _radius: float = 1.0
var _color: Color
var _age: float = 0.0
var _material: StandardMaterial3D = StandardMaterial3D.new()


## Repousse toutes les voitures proches de `center`, sauf `author`, à qui le choc est dû.
static func burst(
		author: Car, center: Vector3, radius: float = 17.0, strength: float = 13.0,
		color: Color = Color(0.95, 0.4, 0.9), spared: Array[Car] = []
) -> void:
	for node: Node in author.get_tree().get_nodes_in_group(Car.GROUP):
		var car: Car = node as Car
		var gap: Vector3 = car.global_position - center
		gap.y = 0.0
		if car == author or car in spared or car.is_retired or car.is_held or gap.length() > radius:
			continue
		var share: float = 1.0 - gap.length() / radius
		var away: Vector3 = gap.normalized() if gap.length() > 0.1 else Vector3.FORWARD
		car.shoved.emit(author)
		car.linear_velocity += (away + Vector3.UP * 0.35) * strength * share
		car.angular_velocity += Vector3.UP * randf_range(-2.0, 2.0) * share
	show_wave(author, center, radius, color)


## L'onde seule, sans effet sur les voitures.
static func show_wave(author: Car, center: Vector3, radius: float, color: Color) -> void:
	var wave: Shockwave = Shockwave.new()
	wave._radius = radius
	wave._color = color
	author.get_parent().add_child(wave)
	wave.global_position = center


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.86
	ring.outer_radius = 1.0
	ring.rings = 40
	ring.ring_segments = 6
	mesh = ring
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_override = _material
	_process(0.0)
	if SoundBank.is_audible:
		var sound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		sound.stream = SoundBank.impact()
		sound.bus = &"Effets"
		sound.pitch_scale = 0.6
		sound.unit_size = 14.0
		add_child(sound)
		sound.play()


func _process(delta: float) -> void:
	_age += delta
	var part: float = minf(_age / DURATION, 1.0)
	var size: float = maxf(_radius * sqrt(part), 0.5)
	scale = Vector3(size, HEIGHT * 6.0, size)
	_material.albedo_color = Color(_color, (1.0 - part) * 0.8)
	# Le son dure plus longtemps que l'image.
	if _age > DURATION:
		hide()
	if _age > 2.0:
		queue_free()
