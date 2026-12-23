class_name Crowd
extends Node
## Public des tribunes : un murmure, qui enfle quand il se passe quelque chose.

const MURMUR_VOLUME: float = -24.0
const EXCITED_VOLUME: float = -9.0
const SILENCE: float = -60.0
## Le public se calme en ce temps (s).
const CALM_TIME: float = 5.0
const CHEER_INTERVAL: float = 2.5
## On entend une tribune jusqu'à cette distance (m).
const EARSHOT: Vector2 = Vector2(35.0, 170.0)
const DISTANCE_INTERVAL: float = 0.25

## Agitation, de 0 à 1.
var excitement: float = 0.0

var _stands: PackedVector3Array = []
var _closeness: float = 0.0
var _distance_timer: float = 0.0
var _cheer_timer: float = 0.0

@onready var _murmur: AudioStreamPlayer = $Murmur
@onready var _cheer: AudioStreamPlayer = $Cheer


func _ready() -> void:
	set_process(SoundBank.is_audible)


## `stands` : place des tribunes. Sans tribune, pas de public.
func fill(stands: PackedVector3Array) -> void:
	_stands = stands
	if not SoundBank.is_audible or stands.is_empty():
		return
	_murmur.stream = SoundBank.crowd()
	_murmur.volume_db = SILENCE
	_murmur.play()
	_cheer.stream = SoundBank.cheer()


## `strength` : de 0 (rien) à 1 (délire).
func react(strength: float) -> void:
	excitement = maxf(excitement, strength)
	if _cheer_timer > 0.0 or _closeness <= 0.0 or not SoundBank.is_audible:
		return
	_cheer_timer = CHEER_INTERVAL
	_cheer.volume_db = linear_to_db(strength * _closeness) - 6.0
	_cheer.pitch_scale = randf_range(0.93, 1.07)
	_cheer.play()


func _process(delta: float) -> void:
	_cheer_timer -= delta
	excitement = move_toward(excitement, 0.0, delta / CALM_TIME)
	_distance_timer -= delta
	if _distance_timer <= 0.0:
		_distance_timer = DISTANCE_INTERVAL
		_measure_closeness()
	var target: float = lerpf(MURMUR_VOLUME, EXCITED_VOLUME, excitement) \
			+ linear_to_db(maxf(_closeness, 0.001))
	_murmur.volume_db = lerpf(_murmur.volume_db, maxf(target, SILENCE), minf(delta * 4.0, 1.0))


func _measure_closeness() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera:
		return
	var nearest: float = INF
	for stand: Vector3 in _stands:
		nearest = minf(nearest, stand.distance_to(camera.global_position))
	_closeness = 1.0 - smoothstep(EARSHOT.x, EARSHOT.y, nearest)
