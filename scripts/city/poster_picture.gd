@tool
class_name PosterPicture
extends RefCounted
## Images du joueur pour ses affiches. Leurs dimensions sont lues avant de les ouvrir : une petite
## archive peut cacher une image géante.

const EXTENSIONS: PackedStringArray = ["png", "jpg", "jpeg"]
const MAX_LENGTH: int = 20_000_000
const MAX_SIDE: int = 8192
## Au-delà, la finesse ne se voit plus sur un panneau (pixels).
const KEPT_SIDE: int = 1536
const PNG_START: PackedByteArray = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]


static func open(path: String) -> Image:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > MAX_LENGTH:
		return null
	var bytes: PackedByteArray = file.get_buffer(file.get_length())
	var is_png: bool = bytes.slice(0, 8) == PNG_START
	var size: Vector2i = _png_size(bytes) if is_png else _jpg_size(bytes)
	if size.x < 1 or size.y < 1 or maxi(size.x, size.y) > MAX_SIDE:
		return null
	var picture: Image = Image.new()
	var error: Error = picture.load_png_from_buffer(bytes) if is_png else picture.load_jpg_from_buffer(bytes)
	if error != OK or picture.is_empty():
		return null
	var ratio: float = float(KEPT_SIDE) / maxi(picture.get_width(), picture.get_height())
	if ratio < 1.0:
		picture.resize(maxi(roundi(picture.get_width() * ratio), 1), maxi(roundi(picture.get_height() * ratio), 1),
				Image.INTERPOLATE_LANCZOS)
	return picture


## Recadre au milieu pour remplir tout le panneau, sur fond blanc si l'image est transparente.
static func fill(picture: Image, size: Vector2i) -> Image:
	var source: Image = picture.duplicate()
	source.convert(Image.FORMAT_RGBA8)
	var zoom: float = maxf(float(size.x) / source.get_width(), float(size.y) / source.get_height())
	var part: Vector2i = Vector2i((Vector2(size) / zoom).round()).clamp(Vector2i.ONE, source.get_size())
	source = source.get_region(Rect2i((source.get_size() - part) / 2, part))
	source.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)
	var result: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	result.fill(Color.WHITE)
	result.blend_rect(source, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	return result


static func _png_size(bytes: PackedByteArray) -> Vector2i:
	return Vector2i(_big(bytes, 16, 4), _big(bytes, 20, 4)) if bytes.size() > 24 else Vector2i.ZERO


## Parcourt les blocs jusqu'à celui qui donne les dimensions.
static func _jpg_size(bytes: PackedByteArray) -> Vector2i:
	if bytes.size() < 4 or bytes[0] != 0xFF or bytes[1] != 0xD8:
		return Vector2i.ZERO
	var at: int = 2
	while at + 9 < bytes.size() and bytes[at] == 0xFF:
		var kind: int = bytes[at + 1]
		if kind == 0xFF:
			at += 1
			continue
		if kind >= 0xC0 and kind <= 0xCF and kind not in [0xC4, 0xC8, 0xCC]:
			return Vector2i(_big(bytes, at + 7, 2), _big(bytes, at + 5, 2))
		at += 2 + maxi(_big(bytes, at + 2, 2), 2)
	return Vector2i.ZERO


static func _big(bytes: PackedByteArray, from: int, count: int) -> int:
	var value: int = 0
	for i: int in count:
		value = value * 256 + bytes[from + i]
	return value
