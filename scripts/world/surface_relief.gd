@tool
class_name SurfaceRelief
extends Node
## Reliefs de la route et des murs par des normal maps, au format OpenGL (Y+).
## Leur force se règle dans `road.tres` et `wall.tres`, propriété `normal_scale`.

const TITLE: String = "Reliefs (route, murs)"
const DETAIL_META: StringName = &"detail_relief"
const WALL: StandardMaterial3D = preload("res://resources/materials/wall.tres")
## Panneau de béton couvert par l'image (m), et sa taille (px).
const PANEL: Vector2 = Vector2(4.0, 2.0)
const PANEL_IMAGE: Vector2i = Vector2i(1024, 512)
## Joint entre deux panneaux, puis rainure à mi-hauteur d'un muret (m).
const JOINT_WIDTH: float = 0.05
const GROOVE_HEIGHT: float = 0.55
## Part des bosses du béton, à côté des joints.
const ROUGHCAST: float = 0.6
## Creux du joint, de 0 (fond noir de l'image) à 1 (surface).
const JOINT_DEPTH: float = 0.0
const BUMP_STRENGTH: float = 5.0

static var is_on: bool = true
## Matériaux à relief, tant qu'ils servent.
static var _materials: Array[WeakRef] = []
static var _wall_map: ImageTexture


func _ready() -> void:
	if not Engine.is_editor_hint():
		GraphicsDebug.declare(KEY_4, TITLE, switch)


func switch(is_wanted: bool) -> void:
	is_on = is_wanted
	_materials = _materials.filter(func(item: WeakRef) -> bool: return item.get_ref() != null)
	for item: WeakRef in _materials:
		_apply(item.get_ref() as BaseMaterial3D)


## Le relief de ce matériau suivra la touche.
static func follow(material: BaseMaterial3D) -> void:
	material.set_meta(DETAIL_META, material.detail_normal)
	_materials.append(weakref(material))
	_apply(material)


static func _apply(material: BaseMaterial3D) -> void:
	material.normal_enabled = is_on
	# Godot applique le relief de détail même sans `normal_enabled`.
	material.detail_normal = material.get_meta(DETAIL_META) if is_on else null


## Béton des murs. `is_box` : pour une boîte, dont les UV ne sont pas en mètres ; l'image
## y est projetée, et Godot en déduit les tangentes.
static func wall(color: Color = Color.WHITE, is_box: bool = false) -> StandardMaterial3D:
	if not _wall_map:
		_wall_map = ImageTexture.create_from_image(to_normal_map(_panel_height()))
	var material: StandardMaterial3D = WALL.duplicate()
	material.albedo_color = color
	material.normal_texture = _wall_map
	material.uv1_scale = Vector3(1.0 / PANEL.x, 1.0 / PANEL.y, 1.0 / PANEL.x)
	material.uv1_triplanar = is_box
	follow(material)
	return material


## Blanc = haut. Le vert de l'image obtenue croît vers le haut : c'est le format OpenGL,
## celui de Godot.
static func to_normal_map(height: Image, strength: float = BUMP_STRENGTH) -> Image:
	height.bump_map_to_normal_map(strength)
	# Renormalise chaque réduction : sinon le relief s'éteint mal au loin.
	height.generate_mipmaps(true)
	return height


static func _panel_height() -> Image:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = 0.03
	noise.fractal_octaves = 5
	var image: Image = noise.get_seamless_image(PANEL_IMAGE.x, PANEL_IMAGE.y)
	image.convert(Image.FORMAT_RGBA8)
	image.adjust_bcs(1.0, ROUGHCAST, 1.0)
	var scale: Vector2 = Vector2(PANEL_IMAGE) / PANEL
	var joint: Color = Color(JOINT_DEPTH, JOINT_DEPTH, JOINT_DEPTH)
	image.fill_rect(Rect2i(0, 0, roundi(JOINT_WIDTH * scale.x), PANEL_IMAGE.y), joint)
	# L'image se lit vers le bas, et un mur se mesure depuis le sol.
	image.fill_rect(Rect2i(0, roundi((PANEL.y - GROOVE_HEIGHT) * scale.y), PANEL_IMAGE.x,
			roundi(JOINT_WIDTH * scale.y)), joint)
	return image
