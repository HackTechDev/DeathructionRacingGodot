@tool
class_name SeaTrack
extends Track
## Base des circuits entourés d'eau : la mer remplace le terrain plat, et le circuit dessine
## lui-même ses terres.

const NODE_GROUP: StringName = &"coast_ground"
## La mer va au-delà de ce que voit la caméra (m).
const SEA_SIZE: float = 9000.0


## Éloignement de l'eau (m), qui étouffe le bruit des vagues.
func distance_to_water(place: Vector3) -> float:
	return maxf(place.y, 0.0)


func _build_slopes() -> void:
	for child: Node in get_children():
		if child.is_in_group(NODE_GROUP):
			child.free()
	super()


## Les terres du circuit remplacent les talus.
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
