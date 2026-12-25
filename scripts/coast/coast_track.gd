@tool
class_name CoastTrack
extends SeaTrack
## Route qui fait le tour d'une île, la mer à droite : le terrain plat des autres circuits
## laisse la place à des collines, des plages et des falaises.

## Les rangées d'eau peu profonde, depuis la rive (m).
const SHALLOWS: PackedFloat32Array = [-5.0, 0.0, 6.0, 14.0, 34.0, 80.0]
const SHALLOWS_HEIGHT: float = 0.06
const STONE: Color = Color(0.86, 0.8, 0.7)

var terrain: CoastTerrain


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		add_child(CoastSounds.new(self))


## Lampadaires dans les villages seulement : ailleurs, la nuit reste noire et étoilée.
func has_lamp(offset: float) -> bool:
	return terrain.village_at(offset) > 0.3


func _build_slopes() -> void:
	terrain = CoastTerrain.new(line, wall_distance() + WALL_THICKNESS)
	(_scenery as CoastScenery).terrain = terrain
	super()
	_show(terrain.build_ground(), preload("res://resources/coast/ground.gdshader"))
	_show(terrain.build_shallows(SHALLOWS, SHALLOWS_HEIGHT),
			preload("res://resources/coast/shallows.gdshader"))


## Parapet de pierre claire.
func _wall_color(index: int) -> Color:
	return STONE.darkened(0.04 * (index * 7 % 4))
