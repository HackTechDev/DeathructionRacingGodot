@tool
class_name CutoutArt
extends RefCounted
## Dessine les images à transparence du feuillage et des grillages, et leurs matériaux.

## Cases de l'image du feuillage, deux par ligne. Le pied d'une branche est en bas.
enum Cell { LEAVES, FIR, PALM, GRASS }

const FOLIAGE: StandardMaterial3D = preload("res://resources/materials/foliage.tres")
const FENCE: StandardMaterial3D = preload("res://resources/materials/fence.tres")
## Côté d'une case, et agrandissement pendant le dessin, pour des bords doux (px).
const CELL_SIZE: int = 256
const OVERSAMPLING: int = 2
## Marge vide d'une case, pour que ses voisines ne débordent pas dans les réductions.
const MARGIN: float = 0.04
## Côté du motif du grillage (px et m), mailles par côté et épaisseur du fil (m).
const FENCE_SIZE: int = 128
const FENCE_TILE: float = 0.36
const FENCE_LINKS: int = 2
const WIRE: float = 0.017
## Gris des pixels vides : un fond noir cernerait les feuilles de sombre.
const EMPTY: Color = Color(0.75, 0.75, 0.75, 0.0)

static var _foliage: StandardMaterial3D
static var _fence: StandardMaterial3D


static func foliage() -> StandardMaterial3D:
	if not _foliage:
		_foliage = _dressed(FOLIAGE, _draw_foliage(), true)
	return _foliage


static func fence() -> StandardMaterial3D:
	if not _fence:
		_fence = _dressed(FENCE, _draw_fence(), false)
	return _fence


## Une image posée dans l'inspecteur remplace celle du jeu.
static func _dressed(base: StandardMaterial3D, image: Image, is_kept_full: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = base.duplicate()
	if not material.albedo_texture:
		material.albedo_texture = ImageTexture.create_from_image(
				with_mipmaps(image, base.alpha_scissor_threshold, is_kept_full))
	return material


## Réduire une image moyenne son alpha : au loin, les feuilles passeraient sous le seuil et
## les arbres se dégarniraient. `is_kept_full` garde à chaque réduction la même part pleine.
static func with_mipmaps(image: Image, threshold: float, is_kept_full: bool) -> Image:
	image.generate_mipmaps()
	if not is_kept_full:
		return image
	var data: PackedByteArray = image.get_data()
	var limit: int = ceili(threshold * 255.0)
	var share: float = 0.0
	for level: int in image.get_mipmap_count() + 1:
		var start: int = image.get_mipmap_offset(level)
		var end: int = data.size() if level == image.get_mipmap_count() else image.get_mipmap_offset(level + 1)
		var counts: PackedInt32Array = []
		counts.resize(256)
		for i: int in range(start + 3, end, 4):
			counts[data[i]] += 1
		@warning_ignore("integer_division")
		var total: int = (end - start) / 4
		var kept: int = 0
		var value: int = 255
		if level == 0:
			for alpha: int in range(limit, 256):
				kept += counts[alpha]
			share = float(kept) / total
			continue
		while value > 1 and kept + counts[value] < share * total:
			kept += counts[value]
			value -= 1
		var gain: float = float(limit) / value
		for i: int in range(start + 3, end, 4):
			data[i] = mini(roundi(data[i] * gain), 255)
	return Image.create_from_data(image.get_width(), image.get_height(), true, image.get_format(), data)


static func _draw_foliage() -> Image:
	var side: int = CELL_SIZE * 2 * OVERSAMPLING
	var image: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	image.fill(EMPTY)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	_draw_leaves(image, random)
	_draw_fir(image, random)
	_draw_palm(image, random)
	_draw_grass(image, random)
	image.resize(CELL_SIZE * 2, CELL_SIZE * 2, Image.INTERPOLATE_BILINEAR)
	return image


## Bouquet de feuilles, plus claires sur le dessus.
static func _draw_leaves(image: Image, random: RandomNumberGenerator) -> void:
	for i: int in 95:
		var part: float = i / 94.0
		var foot: Vector2 = Vector2.from_angle(random.randf() * TAU) * 0.36 * sqrt(1.0 - part)
		var tip: Vector2 = foot + Vector2.from_angle(foot.angle() + random.randf_range(-1.1, 1.1)) * 0.13
		var light: float = lerpf(0.5, 0.95, part) + random.randf_range(-0.06, 0.05)
		var middle: Vector2 = Vector2(0.5, 0.5)
		_leaf(image, Cell.LEAVES, middle + foot, middle + tip, 0.032, light)
		_leaf(image, Cell.LEAVES, middle + foot, middle + foot.lerp(tip, 0.85), 0.004, light * 0.8)


## Branche de sapin : des rameaux en arête, garnis d'aiguilles.
static func _draw_fir(image: Image, random: RandomNumberGenerator) -> void:
	_leaf(image, Cell.FIR, Vector2(0.5, 1.0), Vector2(0.5, 0.06), 0.03, 0.5)
	for i: int in 15:
		var part: float = i / 14.0
		for way: float in [-1.0, 1.0] as Array[float]:
			var foot: Vector2 = Vector2(0.5, lerpf(0.97, 0.14, part))
			var reach: float = lerpf(0.45, 0.1, part)
			var tip: Vector2 = foot + Vector2(way * reach, -reach * 0.55)
			for needle: int in 16:
				var root: Vector2 = foot.lerp(tip, needle / 16.0)
				var light: float = random.randf_range(0.62, 0.98)
				var along: Vector2 = (tip - foot).normalized()
				for side: float in [-0.75, 0.75] as Array[float]:
					_leaf(image, Cell.FIR, root, root + along.rotated(side) * 0.055, 0.007, light)


## Palme : de longues folioles de part et d'autre de la nervure.
static func _draw_palm(image: Image, random: RandomNumberGenerator) -> void:
	for i: int in 34:
		var part: float = i / 33.0
		var reach: float = 0.46 * sin(PI * (0.14 + part * 0.78))
		for way: float in [-1.0, 1.0] as Array[float]:
			var foot: Vector2 = Vector2(0.5, lerpf(0.98, 0.1, part))
			var tip: Vector2 = foot + Vector2(way * reach, -0.1 + random.randf_range(-0.015, 0.015))
			_leaf(image, Cell.PALM, foot, tip, 0.0125, random.randf_range(0.68, 0.98))
	_leaf(image, Cell.PALM, Vector2(0.5, 1.0), Vector2(0.5, 0.03), 0.014, 0.85)


static func _draw_grass(image: Image, random: RandomNumberGenerator) -> void:
	for i: int in 46:
		var foot: Vector2 = Vector2(random.randf_range(0.25, 0.75), 1.0)
		var height: float = random.randf_range(0.4, 0.92)
		var tip: Vector2 = Vector2(foot.x + (foot.x - 0.5) * 0.75 + random.randf_range(-0.08, 0.08), 1.0 - height)
		_leaf(image, Cell.GRASS, foot + Vector2(0.0, height * 0.4), tip, 0.017, random.randf_range(0.6, 1.0))


## Feuille en fuseau. Places et demi-largeur : en part de la case.
static func _leaf(image: Image, cell: Cell, from: Vector2, to: Vector2, width: float, light: float) -> void:
	var size: float = CELL_SIZE * OVERSAMPLING
	@warning_ignore("integer_division")
	var corner: Vector2 = Vector2(cell % 2, cell / 2) * size
	var free: Rect2 = Rect2(corner, Vector2.ONE * size).grow_individual(
			-MARGIN * size, -MARGIN * size, -MARGIN * size, 0.0 if cell != Cell.LEAVES else -MARGIN * size)
	var steps: int = ceili(from.distance_to(to) * size)
	var color: Color = Color(light, light, light)
	for i: int in steps + 1:
		var part: float = float(i) / steps
		var half: float = maxf(width * size * sin(PI * pow(part, 0.7)), 0.5)
		var brush: Rect2 = Rect2(corner + from.lerp(to, part) * size - Vector2.ONE * half, Vector2.ONE * half * 2.0)
		image.fill_rect(Rect2i(brush.intersection(free)), color)


## Losanges de fil galvanisé. Le motif se répète sans raccord.
static func _draw_fence() -> Image:
	var size: int = FENCE_SIZE * OVERSAMPLING
	var image: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	image.fill(EMPTY)
	var link: float = float(size) / FENCE_LINKS
	var half: float = WIRE / FENCE_TILE * size * 0.5
	for y: int in size:
		for x: int in size:
			# Écart à chacune des deux diagonales (px).
			var rise: float = absf(fposmod(x + y + link * 0.5, link) - link * 0.5) * sqrt(0.5)
			var fall: float = absf(fposmod(x - y + link * 0.5, link) - link * 0.5) * sqrt(0.5)
			var gap: float = minf(rise, fall)
			if gap < half:
				var light: float = 1.0 - 0.45 * gap / half
				image.set_pixel(x, y, Color(light, light, light))
	image.resize(FENCE_SIZE, FENCE_SIZE, Image.INTERPOLATE_BILINEAR)
	return image
