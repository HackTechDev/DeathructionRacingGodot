class_name Countdown
extends Node
## Décompte de départ. S'arrête avec le jeu quand il est en pause.

signal ticked(seconds_left: int)
signal finished

## Pause avant le premier chiffre, le temps de voir la grille (s).
@export_range(0.0, 5.0, 0.1) var lead_time: float = 1.0
@export_range(1, 10) var seconds: int = 3

var _time_left: float = 0.0
var _last_shown: int = 0


func _ready() -> void:
	set_physics_process(false)


func start() -> void:
	_time_left = seconds + lead_time
	_last_shown = seconds + 1
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	var shown: int = ceili(_time_left)
	if shown >= _last_shown:
		return
	_last_shown = shown
	if shown > 0:
		ticked.emit(shown)
	else:
		set_physics_process(false)
		finished.emit()
