class_name OilSpill
extends GroundPatch
## Flaque d'huile lâchée par une voiture. Disparaît d'elle-même, sauf si elle doit rester.

const LIFETIME: float = 14.0
const DIAMETER: float = 6.0

## Reste jusqu'à la fin de la partie.
var is_lasting: bool = false


func _init() -> void:
	surface = preload("res://resources/surfaces/oil.tres")
	material = preload("res://resources/materials/oil.tres")
	size = Vector2.ONE * DIAMETER


func _ready() -> void:
	super()
	if not is_lasting:
		create_tween().tween_callback(queue_free).set_delay(LIFETIME)
