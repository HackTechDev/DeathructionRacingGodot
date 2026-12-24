class_name Puddle
extends GroundPatch
## Flaque d'eau, qui s'étend et se retire pendant la pluie.

const SIZES: Vector2 = Vector2(2.0, 5.5)
## Changement de diamètre à chaque fois (m).
const GROWTH: float = 0.5

var _is_growing: bool = randf() < 0.6


func _init() -> void:
	surface = preload("res://resources/surfaces/puddle.tres")
	material = preload("res://resources/materials/puddle.tres")
	size = Vector2.ONE * randf_range(SIZES.x, SIZES.y)


func change() -> void:
	size += Vector2.ONE * (GROWTH if _is_growing else -GROWTH)
	if size.x >= SIZES.y or size.x <= SIZES.x:
		_is_growing = not _is_growing
