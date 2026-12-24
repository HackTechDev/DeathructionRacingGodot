class_name Rain
extends Node3D
## Pluie : gouttes autour de la caméra, bruit et flaques.

## Temps entre deux changements d'une flaque (s).
const CHANGE_INTERVAL: float = 0.8
const AREA: Vector3 = Vector3(16.0, 6.0, 16.0)
const HEIGHT: float = 5.0
const DROP_COUNT: int = 1400
const FALL_SPEED: float = 26.0

var _puddles: Array[Puddle] = []
var _next: int = 0
var _timer: float = 0.0
var _drops: GPUParticles3D = GPUParticles3D.new()


## `places` : emplacements des flaques, au sol.
func _init(places: Array[Transform3D]) -> void:
	for place: Transform3D in places:
		var puddle: Puddle = Puddle.new()
		puddle.transform = place
		_puddles.append(puddle)
		add_child(puddle)


func _ready() -> void:
	add_to_group(Settings.QUALITY_GROUP)
	_build_drops()
	apply_quality()
	if SoundBank.is_audible:
		var sound: AudioStreamPlayer = AudioStreamPlayer.new()
		sound.stream = SoundBank.rain()
		sound.bus = &"Effets"
		sound.volume_db = -17.0
		add_child(sound)
		sound.play()


func apply_quality() -> void:
	_drops.amount_ratio = 0.4 if Settings.quality == Settings.Quality.LOW else 1.0


func _build_drops() -> void:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = AREA
	process.direction = Vector3(0.08, -1.0, 0.0)
	process.spread = 1.0
	process.initial_velocity_min = FALL_SPEED
	process.initial_velocity_max = FALL_SPEED * 1.2
	process.gravity = Vector3.ZERO
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.8, 0.86, 0.95, 0.3)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	var streak: QuadMesh = QuadMesh.new()
	streak.size = Vector2(0.014, 0.6)
	streak.material = material
	_drops.amount = DROP_COUNT
	_drops.lifetime = 0.45
	_drops.preprocess = 0.45
	_drops.process_material = process
	_drops.draw_pass_1 = streak
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.visibility_aabb = AABB(-AREA * 2.0, AREA * 4.0)
	_drops.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_drops)


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera:
		# Un peu devant, là où le regard porte.
		_drops.global_position = camera.global_position - camera.global_basis.z * 8.0 \
				+ Vector3.UP * HEIGHT
	_timer += delta
	if _timer > CHANGE_INTERVAL and not _puddles.is_empty():
		_timer = 0.0
		_puddles[_next].change()
		_next = (_next + 1) % _puddles.size()
