class_name Rain
extends Node3D
## Pluie : gouttes autour de la caméra, bruit et flaques.

## Temps entre deux changements d'une flaque (s).
const CHANGE_INTERVAL: float = 0.8
const AREA: Vector3 = Vector3(16.0, 6.0, 16.0)
const HEIGHT: float = 5.0
const DROP_COUNT: int = 1400
const FALL_SPEED: float = 26.0
const VOLUME: float = -17.0

var _puddles: Array[Puddle] = []
var _next: int = 0
var _timer: float = 0.0
var _drops: GPUParticles3D = GPUParticles3D.new()
var _sound: AudioStreamPlayer
## De 0 (sec) à 1 (averse).
var _intensity: float = 1.0


## `places` : emplacements des flaques, au sol.
func _init(places: Array[Transform3D]) -> void:
	for place: Transform3D in places:
		var puddle: Puddle = Puddle.new()
		puddle.transform = place
		_puddles.append(puddle)
		add_child(puddle)


func _exit_tree() -> void:
	for puddle: Puddle in _puddles:
		# Sans parent, une flaque absente ne serait jamais libérée.
		if not puddle.is_inside_tree():
			puddle.queue_free()


func _ready() -> void:
	add_to_group(Settings.QUALITY_GROUP)
	_build_drops()
	apply_quality()
	if SoundBank.is_audible:
		_sound = AudioStreamPlayer.new()
		_sound.stream = SoundBank.rain()
		_sound.bus = &"Effets"
		_sound.volume_db = VOLUME
		add_child(_sound)
		_sound.play()


## Les flaques apparaissent une à une quand l'averse s'installe, et sèchent de même.
func set_intensity(value: float) -> void:
	_intensity = value
	apply_quality()
	if _sound:
		_sound.volume_db = VOLUME + linear_to_db(maxf(value, 0.001))
	for i: int in _puddles.size():
		var is_wanted: bool = value > lerpf(0.4, 1.0, float(i) / _puddles.size())
		if is_wanted and not _puddles[i].get_parent():
			add_child(_puddles[i])
		elif not is_wanted and _puddles[i].get_parent():
			remove_child(_puddles[i])


func apply_quality() -> void:
	_drops.amount_ratio = _intensity * (0.4 if Settings.quality == Settings.Quality.LOW else 1.0)
	_drops.visible = _intensity > 0.01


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
