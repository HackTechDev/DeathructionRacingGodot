class_name CoastSounds
extends Node
## Bruits du bord de mer : le ressac, plus fort près de l'eau, les cigales le jour et les
## grillons la nuit.

const INTERVAL: float = 0.25
const SILENCE: float = -60.0
const WAVES_VOLUME: float = -13.0
## Volume perdu par mètre au-dessus de l'eau (dB).
const HEIGHT_LOSS: float = 0.5
const INSECTS_VOLUME: float = -27.0

var _track: CoastTrack
var _timer: float = 0.0
var _waves: AudioStreamPlayer
var _cicadas: AudioStreamPlayer
var _crickets: AudioStreamPlayer


func _init(track: CoastTrack = null) -> void:
	_track = track


func _ready() -> void:
	set_process(SoundBank.is_audible)
	if not SoundBank.is_audible:
		return
	_waves = _play(SoundBank.waves())
	_cicadas = _play(SoundBank.cicadas())
	_crickets = _play(SoundBank.crickets())


func _play(sound: AudioStreamWAV) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = sound
	player.bus = &"Effets"
	player.volume_db = SILENCE
	add_child(player)
	player.play()
	return player


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = INTERVAL
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera:
		return
	var height: float = maxf(_track.to_local(camera.global_position).y, 0.0)
	_waves.volume_db = WAVES_VOLUME - height * HEIGHT_LOSS
	var night: float = Daylight.current.darkness() if Daylight.current else 0.0
	_cicadas.volume_db = INSECTS_VOLUME + linear_to_db(maxf(1.0 - night * 3.0, 0.001))
	_crickets.volume_db = INSECTS_VOLUME + linear_to_db(maxf(night, 0.001))
