class_name PuffArt
extends RefCounted
## Dessine les bouffées de fumée : quatre nuages différents sur une même image.

const CELLS: int = 2
const CELL_SIZE: int = 64
## Part du bruit dans l'épaisseur du nuage.
const RAGGED: float = 0.75

static var _sheet: ImageTexture


static func sheet() -> ImageTexture:
	if not _sheet:
		_sheet = _draw()
	return _sheet


static func _draw() -> ImageTexture:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var side: int = CELLS * CELL_SIZE
	var image: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	for y: int in side:
		for x: int in side:
			var spot: Vector2 = Vector2(x % CELL_SIZE + 0.5, y % CELL_SIZE + 0.5) / CELL_SIZE * 2.0 - Vector2.ONE
			# Nul au bord de la case : les nuages voisins ne doivent pas déborder.
			var body: float = 1.0 - smoothstep(0.1, 0.95, spot.length())
			var cloud: float = noise.get_noise_2d(x, y)
			var alpha: float = clampf(body * (1.0 + cloud * RAGGED), 0.0, 1.0)
			var shade: float = clampf(0.88 + cloud * 0.35 - spot.y * 0.08, 0.0, 1.0)
			image.set_pixel(x, y, Color(shade, shade, shade, alpha))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
