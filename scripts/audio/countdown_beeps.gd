class_name CountdownBeeps
extends AudioStreamPlayer
## Bips du décompte de départ. Enfant d'un Countdown.


func _ready() -> void:
	var countdown: Countdown = get_parent()
	countdown.ticked.connect(func(_seconds_left: int) -> void: _play(440.0, 0.18))
	countdown.finished.connect(_play.bind(880.0, 0.55))
	volume_db = -10.0
	bus = &"Effets"


func _play(frequency: float, duration: float) -> void:
	if not SoundBank.is_audible:
		return
	stream = SoundBank.beep(frequency, duration)
	play()
