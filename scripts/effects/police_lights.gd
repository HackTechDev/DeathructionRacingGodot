class_name PoliceLights
extends Node3D
## Gyrophare et sirène d'une voiture de police, dont il est l'enfant. Éteints sur une épave.

const BLINK: float = 0.32
const COLORS: Array[Color] = [Color(0.1, 0.25, 1.0), Color(1.0, 0.08, 0.05)]
const SIZE: Vector3 = Vector3(0.34, 0.13, 0.22)
const SIREN_VOLUME: float = -10.0
const SIREN_RANGE: float = 130.0

## Faux pour une patrouille tranquille.
var is_active: bool = true

var _lamps: Array[MeshInstance3D] = []
var _siren: AudioStreamPlayer3D
var _clock: float = randf()

@onready var _car: Car = get_parent()


func _ready() -> void:
	# Sur le toit : le haut de la collision de l'habitacle.
	var cabin: CollisionShape3D = _car.get_node(^"CabinShape")
	position = cabin.position + Vector3.UP * ((cabin.shape as BoxShape3D).size.y * 0.5 + SIZE.y)
	for i: int in COLORS.size():
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = COLORS[i]
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var box: BoxMesh = BoxMesh.new()
		box.size = SIZE
		box.material = material
		var lamp: MeshInstance3D = MeshInstance3D.new()
		lamp.mesh = box
		lamp.position.x = SIZE.x * (0.6 if i == 0 else -0.6)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
		_lamps.append(lamp)
	if not SoundBank.is_audible:
		return
	_siren = AudioStreamPlayer3D.new()
	_siren.stream = SoundBank.siren()
	_siren.bus = &"Effets"
	_siren.volume_db = SIREN_VOLUME
	_siren.unit_size = 9.0
	_siren.max_distance = SIREN_RANGE
	add_child(_siren)


func _process(delta: float) -> void:
	_clock += delta
	var is_on: bool = is_active and _car.damage.health() > 0.0
	var lit: int = int(_clock / BLINK) % 2
	for i: int in _lamps.size():
		_lamps[i].visible = is_on and i == lit
	if _siren and _siren.playing != (is_on and not _car.is_held):
		_siren.playing = is_on and not _car.is_held
