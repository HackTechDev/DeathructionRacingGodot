@tool
class_name GrassMaterial
extends RefCounted
## Herbe en matériau standard. Ses brins, vus de dessus, sont peints sur une image qui se
## répète ; les grandes taches et la force du relief se règlent dans `grass.tres`.

const BASE: StandardMaterial3D = preload("res://resources/materials/grass.tres")
const IMAGE_SIZE: int = 512
## Côté du carré de sol couvert par l'image (m).
const TILE: float = 2.6
const BLADES: int = 9000
## Longueur d'un brin, du plus court au plus long (px).
const BLADE_LENGTHS: Vector2 = Vector2(9.0, 24.0)
## Clarté du fond, entre les brins, puis d'un brin à l'ombre et d'un brin au soleil.
const SOIL: float = 0.5
const SHADES: Vector2 = Vector2(0.58, 1.0)
const BUMP_STRENGTH: float = 2.5
## Vert un peu plus profond que la couleur unie du circuit, faite pour un aplat.
const TINT: Color = Color(0.84, 0.84, 0.8)

static var _blades: ImageTexture
static var _relief: ImageTexture
## Clarté moyenne de l'image, à compenser pour garder la couleur demandée.
static var _average: float = 1.0


## Les UV des maillages à couvrir doivent être en mètres.
static func build(ground: Color) -> StandardMaterial3D:
	if not _blades:
		_paint()
	var material: StandardMaterial3D = BASE.duplicate()
	var color: Color = tint_of(ground).srgb_to_linear() / _average
	material.albedo_color = Color(color.r, color.g, color.b).linear_to_srgb()
	material.albedo_texture = _blades
	material.normal_texture = _relief
	material.uv1_scale = Vector3.ONE / TILE
	SurfaceRelief.follow(material)
	return material


## Couleur de l'herbe d'un circuit, pour le sol comme pour les touffes.
static func tint_of(ground: Color) -> Color:
	return Color(ground.r * TINT.r, ground.g * TINT.g, ground.b * TINT.b)


## Sol plat de cette taille, aux UV en mètres.
static func plane(size: Vector2) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	tool.set_tangent(TrackStrip.tangent_of(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1),
			Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)] as Array[Vector2]:
		var place: Vector2 = corner * size * 0.5
		tool.set_uv(place)
		tool.set_uv2(place)
		tool.add_vertex(Vector3(place.x, 0.0, place.y))
	return tool.commit()


static func _paint() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 11
	var image: Image = Image.create_empty(IMAGE_SIZE, IMAGE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(SOIL, SOIL, SOIL))
	for i: int in BLADES:
		# Les derniers brins, au-dessus des autres, reçoivent plus de soleil.
		var light: float = lerpf(SHADES.x, SHADES.y, float(i) / BLADES) * random.randf_range(0.85, 1.0)
		_blade(image, Vector2(random.randf(), random.randf()) * IMAGE_SIZE,
				Vector2.from_angle(random.randf() * TAU) * random.randf_range(BLADE_LENGTHS.x, BLADE_LENGTHS.y),
				light, random.randf())
	_average = maxf(_mean(image), 0.05)
	var height: Image = image.duplicate()
	_relief = ImageTexture.create_from_image(SurfaceRelief.to_normal_map(height, BUMP_STRENGTH))
	image.generate_mipmaps()
	_blades = ImageTexture.create_from_image(image)


## `dryness` : de 0 (vert) à 1 (paille). Un brin coupé par le bord reprend en face.
static func _blade(image: Image, foot: Vector2, along: Vector2, light: float, dryness: float) -> void:
	var steps: int = ceili(along.length() * 0.7)
	var hue: Color = Color(0.94, 1.0, 0.92).lerp(Color(1.0, 0.96, 0.84), dryness * dryness)
	for i: int in steps + 1:
		var part: float = float(i) / steps
		var spot: Vector2i = Vector2i((foot + along * part).posmod(IMAGE_SIZE))
		var shade: float = light * lerpf(0.7, 1.0, part)
		var width: int = 2 if part < 0.7 else 1
		image.fill_rect(Rect2i(spot, Vector2i(width, width)), Color(hue.r * shade, hue.g * shade, hue.b * shade))


## Clarté moyenne, en lumière réelle : c'est elle que l'œil voit de loin.
static func _mean(image: Image) -> float:
	var total: float = 0.0
	var count: int = 0
	for y: int in range(0, IMAGE_SIZE, 8):
		for x: int in range(0, IMAGE_SIZE, 8):
			total += image.get_pixel(x, y).srgb_to_linear().get_luminance()
			count += 1
	return total / count
