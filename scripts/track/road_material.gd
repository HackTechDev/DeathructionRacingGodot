@tool
class_name RoadMaterial
extends RefCounted
## Route en matériau standard. Ses lignes sont peintes sur une image qui se répète le long
## de la piste ; le grain du bitume vient de `road.tres`.

const BASE: StandardMaterial3D = preload("res://resources/materials/road.tres")
const IMAGE_SIZE: Vector2i = Vector2i(512, 1024)
## Longueur couverte par l'image : un nombre entier de bandes et de pointillés (m).
const LENGTH: float = 36.0
const BAND_LENGTH: float = 6.0
const DASH_PERIOD: float = 9.0
const DASH_LENGTH: float = 3.6
## Retrait et largeur des lignes de rive, puis largeur de la ligne centrale (m).
const EDGE_INSET: float = 0.4
const EDGE_WIDTH: float = 0.2
const CENTER_WIDTH: float = 0.16
const PAINT: Color = Color(0.93, 0.93, 0.92)
## Le grain assombrit un peu : la couleur est relevée d'autant.
const GRAIN_LIFT: float = 1.1
## Bitume détrempé : il perd de son éclat, sauf dans les reflets.
const WET_SHADE: float = 0.55
const WET_SPECULAR: float = 0.65
const WET_RELIEF: float = 0.2
## Rugosité des flaques, puis du bitume humide.
const WET_ROUGHNESS: Vector2 = Vector2(0.1, 0.38)
## Flaques avec reflets : plus lisses, et plus étendues dans le bruit qui les dessine.
const SMOOTH_ROUGHNESS: float = 0.03
const SMOOTH_POOLS: PackedFloat32Array = [0.42, 0.62]
const LINE_SIZE: float = 2.0
const LINE_LIFT: float = 0.012

## Images des flaques, lisses ou non : longues à calculer, elles servent à toutes les routes.
static var _pool_maps: Dictionary[bool, NoiseTexture2D] = {}


## `has_lines` : faux pour les entrées de rue, qui débordent de la chaussée.
static func build(track: Track, has_lines: bool = true) -> StandardMaterial3D:
	var width: float = track.road_width
	var material: StandardMaterial3D = BASE.duplicate()
	material.albedo_texture = ImageTexture.create_from_image(_paint(track, has_lines))
	# Dans le maillage, x est l'écart au milieu de la piste et y la distance (m).
	material.uv1_scale = Vector3(1.0 / width, 1.0 / LENGTH, 1.0)
	material.uv1_offset = Vector3(0.5, 0.0, 0.0)
	SurfaceRelief.follow(material)
	soak(material, track.is_glossy)
	# La terre et la neige boivent l'eau.
	if not track.road_surface:
		WetReflections.follow(material, track.is_glossy)
	return material


## Mouille le bitume. `wetness` : pluie du moment, de 0 à 1, sans effet s'il est toujours
## mouillé. `is_smooth` : flaques lisses comme un miroir.
static func soak(material: StandardMaterial3D, is_glossy: bool, wetness: float = 0.0, is_smooth: bool = false) -> void:
	var soaked: float = 1.0 if is_glossy else wetness
	var shade: float = lerpf(1.0, WET_SHADE, soaked)
	material.albedo_color = Color(shade, shade, shade).linear_to_srgb()
	material.metallic_specular = lerpf(BASE.metallic_specular, WET_SPECULAR, soaked)
	# L'eau comble le grain : trop marqué, il briserait les reflets.
	material.normal_scale = BASE.normal_scale * lerpf(1.0, WET_RELIEF, soaked)
	# L'image des flaques donne la rugosité du sol détrempé : elle est relevée s'il l'est moins.
	material.roughness = soak_roughness(soaked) if soaked > 0.0 else BASE.roughness
	material.roughness_texture = _pools(is_smooth) if soaked > 0.0 else null


static func soak_roughness(soaked: float) -> float:
	return lerpf(BASE.roughness / WET_ROUGHNESS.y, 1.0, soaked)


## Damier de départ ou d'arrivée, posé sur la route.
static func finish_line(width: float, is_wet: bool) -> MeshInstance3D:
	var image: Image = Image.create_empty(2, 2, false, Image.FORMAT_RGB8)
	image.fill(PAINT)
	image.set_pixel(0, 0, Color(0.06, 0.06, 0.06))
	image.set_pixel(1, 1, Color(0.06, 0.06, 0.06))
	image.generate_mipmaps()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.uv1_scale = Vector3(width / LINE_SIZE, 1.0, 1.0)
	material.roughness = 0.35 if is_wet else 0.6
	if is_wet:
		material.albedo_color = Color(WET_SHADE, WET_SHADE, WET_SHADE).linear_to_srgb()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(width, LINE_SIZE)
	plane.material = material
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = plane
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


static func _paint(track: Track, has_lines: bool) -> Image:
	var half: float = track.road_width * 0.5
	var image: Image = Image.create_empty(IMAGE_SIZE.x, IMAGE_SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(_shade(track.road_color, GRAIN_LIFT))
	for i: int in int(LENGTH / BAND_LENGTH / 2.0):
		_fill(image, half, Vector2(-half, half), Vector2((i * 2 + 1) * BAND_LENGTH, (i * 2 + 2) * BAND_LENGTH),
				_shade(track.road_color, GRAIN_LIFT * 0.88))
	if track.road_surface:
		# Terre ou neige : deux ornières plus sombres.
		for side: float in [-1.5, 1.5] as Array[float]:
			for step: int in 4:
				var reach: float = 0.9 - step * 0.18
				_fill(image, half, Vector2(side - reach, side + reach), Vector2(0.0, LENGTH),
						_shade(track.road_color, GRAIN_LIFT * (0.93 - step * 0.05)))
	elif has_lines:
		for side: float in [-1.0, 1.0] as Array[float]:
			var middle: float = side * (half - EDGE_INSET + EDGE_WIDTH * 0.5)
			_fill(image, half, Vector2(middle - EDGE_WIDTH * 0.5, middle + EDGE_WIDTH * 0.5),
					Vector2(0.0, LENGTH), PAINT)
	if track.has_center_line and has_lines:
		for i: int in int(LENGTH / DASH_PERIOD):
			_fill(image, half, Vector2(-CENTER_WIDTH, CENTER_WIDTH) * 0.5,
					Vector2(0.0, DASH_LENGTH) + Vector2.ONE * i * DASH_PERIOD, PAINT)
	image.generate_mipmaps()
	return image


## `across` et `along` : début et fin, en mètres.
static func _fill(image: Image, half: float, across: Vector2, along: Vector2, color: Color) -> void:
	var from: Vector2 = Vector2((across.x + half) / (half * 2.0), along.x / LENGTH) * Vector2(IMAGE_SIZE)
	var to: Vector2 = Vector2((across.y + half) / (half * 2.0), along.y / LENGTH) * Vector2(IMAGE_SIZE)
	image.fill_rect(Rect2i(Vector2i(from.round()), Vector2i((to.round() - from.round()))), color)


static func _shade(color: Color, factor: float) -> Color:
	return (color.srgb_to_linear() * factor).linear_to_srgb()


## Rugosité d'une route mouillée, lisse comme un miroir dans les creux.
static func _pools(is_smooth: bool) -> NoiseTexture2D:
	if _pool_maps.has(is_smooth):
		return _pool_maps[is_smooth]
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = 0.014
	var ramp: Gradient = Gradient.new()
	ramp.offsets = SMOOTH_POOLS if is_smooth else PackedFloat32Array([0.5, 0.78])
	ramp.colors = PackedColorArray([Color.WHITE * WET_ROUGHNESS.y,
			Color.WHITE * (SMOOTH_ROUGHNESS if is_smooth else WET_ROUGHNESS.x)])
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = 256
	texture.height = 768
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.noise = noise
	texture.color_ramp = ramp
	_pool_maps[is_smooth] = texture
	return texture
