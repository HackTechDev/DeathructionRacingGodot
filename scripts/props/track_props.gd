@tool
class_name TrackProps
extends Node3D
## Objets destructibles d'un circuit : pneus et chevrons à l'extérieur des virages, cônes à
## la corde. Placés tout seuls à chaque reconstruction, donc jamais enregistrés.

signal changed

## Courbure à partir de laquelle un virage est équipé (1/m).
const CORNER_CURVATURE: float = 0.014
const OUTSIDE_SPACING: float = 4.0
const CONE_SPACING: float = 7.0
## Un chevron tous les tant d'emplacements extérieurs.
const CHEVRON_EVERY: int = 3
## Distance au mur, et à la bordure pour les cônes (m).
const WALL_GAP: float = 1.1
const CURB_GAP: float = 0.9

@export var is_enabled: bool = true: set = _set_is_enabled
@export var tire_stack: PackedScene
@export var chevron: PackedScene
@export var cone: PackedScene

var _is_taken: Callable


## `curb` et `wall` : distances du milieu de piste au bord des bordures et au mur.
## `is_taken` : Callable(place: Vector3, offset: float) -> bool, places interdites.
func build(line: TrackLine, curb: float, wall: float, is_taken: Callable) -> void:
	_is_taken = is_taken
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if not is_enabled:
		return
	_place_row(line, OUTSIDE_SPACING, func(index: int, offset: float, inside: float) -> void:
		var scene: PackedScene = chevron if index % CHEVRON_EVERY == 1 else tire_stack
		_add(line, scene, offset, -inside * (wall - WALL_GAP)))
	_place_row(line, CONE_SPACING, func(_index: int, offset: float, inside: float) -> void:
		_add(line, cone, offset, inside * (curb + CURB_GAP)))


## Appelle `place(index, distance, côté intérieur)` dans chaque virage, à intervalles réguliers.
func _place_row(line: TrackLine, spacing: float, place: Callable) -> void:
	for index: int in int(line.length / spacing):
		var offset: float = index * spacing
		var curvature: float = line.curvature_at(offset)
		if absf(curvature) > CORNER_CURVATURE:
			place.call(index, offset, signf(curvature))


## Face aux voitures qui arrivent.
func _add(line: TrackLine, scene: PackedScene, offset: float, side: float) -> void:
	if _is_taken.call(line.point_beside(offset, side), offset):
		return
	var back: Vector3 = -line.direction_at(offset)
	var prop: Breakable = scene.instantiate()
	prop.transform = Transform3D(
			Basis(Vector3.UP.cross(back).normalized(), Vector3.UP, back),
			line.point_beside(offset, side))
	add_child(prop)


func _set_is_enabled(value: bool) -> void:
	is_enabled = value
	changed.emit()
