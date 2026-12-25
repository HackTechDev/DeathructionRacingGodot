@tool
class_name CoastTrack
extends Track
## Route qui fait le tour d'une île, la mer à droite : le terrain plat des autres circuits
## laisse la place à des collines, des plages et des falaises.

const NODE_GROUP: StringName = &"coast_ground"
## La mer va au-delà de ce que voit la caméra (m).
const SEA_SIZE: float = 9000.0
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
	for child: Node in get_children():
		if child.is_in_group(NODE_GROUP):
			child.free()
	terrain = CoastTerrain.new(line, wall_distance() + WALL_THICKNESS)
	(_scenery as CoastScenery).terrain = terrain
	super()
	_show(terrain.build_ground(), preload("res://resources/coast/ground.gdshader"))
	_show(terrain.build_shallows(SHALLOWS, SHALLOWS_HEIGHT),
			preload("res://resources/coast/shallows.gdshader"))


## Le relief remplace les talus.
func _build_bank(_side: float) -> void:
	pass


## Le sol plat ne sert plus qu'aux collisions ; à l'image, c'est la mer.
func _fit_grass() -> void:
	super()
	var ground: MeshInstance3D = _grass.get_node("Mesh0")
	ground.mesh = null
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * SEA_SIZE
	var sea: MeshInstance3D = _show(plane, preload("res://resources/coast/sea.gdshader"))
	sea.position = _grass.position
	var ripples: NoiseTexture2D = NoiseTexture2D.new()
	ripples.seamless = true
	ripples.as_normal_map = true
	ripples.bump_strength = 6.0
	ripples.noise = FastNoiseLite.new()
	(ripples.noise as FastNoiseLite).frequency = 0.02
	(sea.material_override as ShaderMaterial).set_shader_parameter("ripples", ripples)


## Pas de portique sur une route de bord de mer.
func _place_gantry(half_span: float) -> void:
	super(half_span)
	_gantry.hide()


## Parapet de pierre claire.
func _wall_color(index: int) -> Color:
	return STONE.darkened(0.04 * (index * 7 % 4))


func _show(mesh: Mesh, shader: Shader) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.add_to_group(NODE_GROUP)
	add_child(part)
	return part
