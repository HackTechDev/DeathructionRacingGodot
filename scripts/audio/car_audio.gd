class_name CarAudio
extends Node3D
## Sons d'une voiture : moteur, pneus, vent et chocs. Enfant d'une voiture.

## Glisse où le crissement commence, puis atteint son maximum (m/s).
const FAINT_SLIDE: float = 1.5
const FULL_SLIDE: float = 9.0
const FULL_WIND_SPEED: float = 60.0
## Choc le plus fort pris en compte (m/s).
const FULL_IMPACT: float = 14.0
const IMPACT_INTERVAL: float = 0.12

@export_range(-40.0, 6.0, 0.5, "suffix:dB") var engine_volume: float = -7.0
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var skid_volume: float = -7.0
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var wind_volume: float = -14.0
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var impact_volume: float = 0.0
## Distance à laquelle les sons gardent tout leur volume.
@export_range(1.0, 50.0, 0.5, "suffix:m") var reach: float = 9.0

var _throttle: float = 0.0
var _skid: float = 0.0
var _since_impact: float = 1.0

@onready var _car: Car = get_parent()
@onready var _engine_load: AudioStreamPlayer3D = \
		_add_player(SoundBank.engine_load(), true, &"Moteurs")
@onready var _engine_coast: AudioStreamPlayer3D = \
		_add_player(SoundBank.engine_coast(), true, &"Moteurs")
@onready var _skid_player: AudioStreamPlayer3D = _add_player(SoundBank.skid(), true)
@onready var _wind_player: AudioStreamPlayer3D = _add_player(SoundBank.wind(), true)
@onready var _impact_player: AudioStreamPlayer3D = _add_player(SoundBank.impact(), false)


func _ready() -> void:
	_impact_player.max_polyphony = 3
	_car.impacted.connect(_on_impacted)
	_car.retired.connect(queue_free)
	_car.broke_down.connect(_engine_load.stop)
	_car.broke_down.connect(_engine_coast.stop)
	if SoundBank.is_audible:
		_car.recovered.connect(_engine_load.play)
		_car.recovered.connect(_engine_coast.play)


func _process(delta: float) -> void:
	_since_impact += delta
	_update_engine(delta)
	_update_tires(delta)
	var wind: float = clampf(absf(_car.forward_speed) / FULL_WIND_SPEED, 0.0, 1.0)
	_set_level(_wind_player, wind * wind, wind_volume)
	_wind_player.pitch_scale = 0.7 + wind * 0.8


func _update_engine(delta: float) -> void:
	var drivetrain: Drivetrain = _car.drivetrain
	_throttle = lerpf(_throttle, drivetrain.gas, 1.0 - exp(-14.0 * delta))
	var pitch: float = maxf(
			drivetrain.rpm / SoundBank.ENGINE_RPM * _car.specs.engine_sound_pitch, 0.05)
	_engine_load.pitch_scale = pitch
	_engine_coast.pitch_scale = pitch
	var revs: float = drivetrain.rpm / _car.specs.max_rpm
	_set_level(_engine_load, _throttle * lerpf(0.55, 1.0, revs), engine_volume)
	_set_level(_engine_coast, (1.0 - _throttle * 0.7) * lerpf(0.35, 0.6, revs), engine_volume)


func _update_tires(delta: float) -> void:
	var slide: float = 0.0
	for wheel: CarWheel in _car.wheels:
		# L'herbe étouffe le crissement, comme toute surface peu adhérente.
		var hardness: float = wheel.surface.grip if wheel.surface else 1.0
		slide = maxf(slide, wheel.slide_speed * hardness * hardness)
	var target: float = smoothstep(FAINT_SLIDE, FULL_SLIDE, slide)
	_skid = lerpf(_skid, target, 1.0 - exp(-12.0 * delta))
	_set_level(_skid_player, _skid, skid_volume)
	_skid_player.pitch_scale = 0.85 + _skid * 0.3


func _on_impacted(velocity_change: Vector3) -> void:
	if _since_impact < IMPACT_INTERVAL or not SoundBank.is_audible:
		return
	_since_impact = 0.0
	var strength: float = clampf(velocity_change.length() / FULL_IMPACT, 0.05, 1.0)
	_set_level(_impact_player, sqrt(strength), impact_volume)
	_impact_player.pitch_scale = randf_range(0.85, 1.15) * lerpf(1.3, 0.85, strength)
	_impact_player.play()


func _add_player(
		stream: AudioStream, playing: bool, bus: StringName = &"Effets"
) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = bus
	player.unit_size = reach
	player.max_distance = 250.0
	player.volume_db = -80.0
	add_child(player)
	if playing and SoundBank.is_audible:
		# Départ décalé : deux voitures identiques ne jouent pas à l'unisson.
		player.play(randf() * stream.get_length())
	return player


func _set_level(player: AudioStreamPlayer3D, level: float, volume: float) -> void:
	player.volume_db = linear_to_db(maxf(level, 0.0001)) + volume
