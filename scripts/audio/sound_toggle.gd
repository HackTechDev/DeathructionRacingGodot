class_name SoundToggle
extends Node
## Coupe ou rétablit tous les sons avec la touche M, même en pause.


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_sound"):
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
