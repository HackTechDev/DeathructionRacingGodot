@tool
class_name FacadeMaterial
extends RefCounted
## Façade d'immeuble en matériau standard : fenêtres peintes sur des images, plaquées au
## mètre sur chaque mur, quelle que soit la taille de l'immeuble.

const BASE: StandardMaterial3D = preload("res://resources/materials/facade.tres")
const IMAGE_SIZE: int = 1024
## Travée et étage, puis vitrine du rez-de-chaussée (m).
const ROOM: Vector2 = Vector2(3.0, 3.2)
const SHOP: Vector2 = Vector2(4.5, 3.4)
## Façade couverte par l'image : plus haute que tous les immeubles (m).
const COLUMNS: int = 12
const FLOORS: int = 11
const SIZE: Vector2 = Vector2(36.0, 38.6)
## Gauche, droite, bas et haut d'une vitre, en part de sa case.
const ROOM_PANE: Rect2 = Rect2(0.22, 0.3, 0.56, 0.5)
const SHOP_PANE: Rect2 = Rect2(0.08, 0.12, 0.84, 0.68)
const WALL_ROUGHNESS: float = 0.88
const GLASS_ROUGHNESS: float = 0.07
const LIT_SHARE: float = 0.07

static var _known: StandardMaterial3D


static func shared() -> StandardMaterial3D:
	if not _known:
		_known = _build()
	return _known


static func _build() -> StandardMaterial3D:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 3
	var albedo: Image = _image(Color(0.9, 0.9, 0.9))
	var roughness: Image = _image(Color(WALL_ROUGHNESS, WALL_ROUGHNESS, WALL_ROUGHNESS))
	var emission: Image = _image(Color.BLACK)
	_fill(albedo, Rect2(0.0, 0.0, SIZE.x, 0.5), Color(0.72, 0.72, 0.72))
	for floor_rank: int in FLOORS + 1:
		var is_shop: bool = floor_rank == 0
		var cell: Vector2 = SHOP if is_shop else ROOM
		var pane: Rect2 = SHOP_PANE if is_shop else ROOM_PANE
		var bottom: float = 0.0 if is_shop else SHOP.y + (floor_rank - 1) * ROOM.y
		if not is_shop:
			_fill(albedo, Rect2(0.0, bottom, SIZE.x, 0.22), Color.WHITE)
		for column: int in roundi(SIZE.x / cell.x):
			var place: Rect2 = Rect2(Vector2(column * cell.x, bottom) + pane.position * cell, pane.size * cell)
			_fill(albedo, place.grow(0.11), Color.WHITE)
			_fill(albedo, place, Color(0.35, 0.42, 0.5) * random.randf_range(0.75, 1.15))
			_fill(roughness, place, Color(GLASS_ROUGHNESS, GLASS_ROUGHNESS, GLASS_ROUGHNESS))
			if random.randf() < LIT_SHARE:
				_fill(emission, place, Color(0.74, 0.64, 0.44))
			# Montant au milieu de la vitre.
			var bar: Rect2 = Rect2(place.get_center().x - 0.05, place.position.y, 0.1, place.size.y)
			_fill(albedo, bar, Color.WHITE)
			_fill(roughness, bar, Color(0.5, 0.5, 0.5))
	var material: StandardMaterial3D = BASE.duplicate()
	material.albedo_texture = _texture(albedo)
	material.roughness_texture = _texture(roughness)
	material.emission_texture = _texture(emission)
	material.uv1_scale = Vector3(1.0 / SIZE.x, 1.0 / SIZE.y, 1.0 / SIZE.x)
	return material


static func _image(color: Color) -> Image:
	var image: Image = Image.create_empty(IMAGE_SIZE, IMAGE_SIZE, false, Image.FORMAT_RGB8)
	image.fill(color)
	return image


static func _texture(image: Image) -> ImageTexture:
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## `area` : en mètres, comptés depuis le pied de la façade.
static func _fill(image: Image, area: Rect2, color: Color) -> void:
	var from: Vector2 = Vector2(area.position.x, SIZE.y - area.end.y) / SIZE * IMAGE_SIZE
	var to: Vector2 = Vector2(area.end.x, SIZE.y - area.position.y) / SIZE * IMAGE_SIZE
	image.fill_rect(Rect2i(Vector2i(from.round()), Vector2i(to.round() - from.round())), Color(color, 1.0))
