class_name MusicPlayer
extends AudioStreamPlayer
## Joue un thème en boucle dès qu'elle est composée.

const FADE_TIME: float = 1.5
const SILENCE: float = -40.0

@export var tune: MusicBank.Tune = MusicBank.Tune.RACE
@export_range(-30.0, 0.0, 0.5, "suffix:dB") var level: float = -9.0


func _ready() -> void:
	bus = &"Musique"
	set_process(SoundBank.is_audible)


func _process(_delta: float) -> void:
	stream = MusicBank.request(tune)
	if not stream:
		return
	set_process(false)
	volume_db = SILENCE
	play()
	create_tween().tween_property(self, ^"volume_db", level, FADE_TIME)
