class_name LiveryArt
extends RefCounted
## Dessine les bandes et les numéros, sans aucune image externe.

const STRIPE_SIZE: Vector2i = Vector2i(128, 256)
const NUMBER_SIZE: int = 128
## Bord d'un pixel de chiffre, selon le nombre de chiffres.
const PIXEL_SIZES: Array[int] = [13, 9]
const CHECKER_CELLS: int = 8
## Étirement de la texture une fois posée : une voiture fait 5 m sur 1,7 m.
const STRETCH: float = 1.47
const INK: Color = Color(0.04, 0.04, 0.05)
## Chiffres de 3 × 5 pixels, ligne par ligne.
const DIGITS: PackedStringArray = [
	"111101101101111", "010110010010111", "111001111100111", "111001111001111",
	"101101111001001", "111100111001111", "111100111101111", "111001001010010",
	"111101111101111", "111101111001111",
]

static var _stripes: Dictionary[int, Texture2D] = {}
static var _numbers: Dictionary[int, Texture2D] = {}


## Vue de dessus, en blanc : la couleur est donnée ensuite.
static func stripe(style: CarLivery.Stripe) -> Texture2D:
	if not _stripes.has(style):
		var image: Image = _blank(STRIPE_SIZE)
		var width: int = STRIPE_SIZE.x
		match style:
			CarLivery.Stripe.CENTER:
				_fill(image, 0.4, 0.6)
			CarLivery.Stripe.DOUBLE:
				_fill(image, 0.35, 0.46)
				_fill(image, 0.54, 0.65)
			CarLivery.Stripe.OFFSET:
				_fill(image, 0.64, 0.8)
				_fill(image, 0.83, 0.86)
			CarLivery.Stripe.CHECKER:
				var cell: int = floori(float(width) / CHECKER_CELLS)
				for y: int in floori(float(STRIPE_SIZE.y) / cell):
					for x: int in CHECKER_CELLS:
						if (x + y) % 2 == 0:
							image.fill_rect(Rect2i(x * cell, y * cell, cell, cell), Color.WHITE)
			CarLivery.Stripe.FLAMES:
				# Langues inégales, parties de l'avant.
				_paint(image, func(x: float, y: float) -> bool:
					return y < 0.22 + 0.3 * absf(sin(x * 9.4)) * (0.65 + 0.35 * sin(x * 23.0 + 1.0)))
			CarLivery.Stripe.ARROWS:
				_paint(image, func(x: float, y: float) -> bool:
					return fposmod(y * 6.0 - absf(x - 0.5) * 3.0, 1.0) < 0.42 and absf(x - 0.5) < 0.32)
			CarLivery.Stripe.ZEBRA:
				_paint(image, func(x: float, y: float) -> bool:
					return sin(y * 40.0 + sin(x * 7.0) * 2.2 + absf(x - 0.5) * 9.0) > 0.25)
			CarLivery.Stripe.BOLT:
				_paint(image, func(x: float, y: float) -> bool:
					var middle: float = 0.5 + (0.22 - absf(fposmod(y * 1.5, 1.0) - 0.5) * 0.88)
					return absf(x - middle) < 0.09)
			CarLivery.Stripe.STAR:
				_paint(image, func(x: float, y: float) -> bool:
					# La texture est deux fois plus longue que large, comme la voiture.
					var place: Vector2 = Vector2(x - 0.5, (y - 0.5) * 2.0 * STRETCH)
					var turn: float = fposmod(place.angle() + PI * 0.5, TAU / 5.0) - PI / 5.0
					return place.length() * cos(turn) < 0.17 + 0.2 * absf(turn) * absf(turn) / 0.4)
		_stripes[style] = _texture(image)
	return _stripes[style]


## Chiffres noirs dans un disque blanc.
static func number(value: int) -> Texture2D:
	if not _numbers.has(value):
		var image: Image = _blank(Vector2i(NUMBER_SIZE, NUMBER_SIZE))
		var center: Vector2 = Vector2.ONE * (NUMBER_SIZE - 1) * 0.5
		for y: int in NUMBER_SIZE:
			for x: int in NUMBER_SIZE:
				var distance: float = Vector2(x, y).distance_to(center)
				if distance < NUMBER_SIZE * 0.47:
					var is_rim: bool = distance > NUMBER_SIZE * 0.43
					image.set_pixel(x, y, INK if is_rim else Color(0.95, 0.95, 0.95))
		var text: String = str(value)
		var pixel: int = PIXEL_SIZES[mini(text.length(), PIXEL_SIZES.size()) - 1]
		# Un pixel vide entre deux chiffres.
		var left: int = roundi(center.x - (text.length() * 4 - 1) * pixel * 0.5)
		var top: int = roundi(center.y - 2.5 * pixel)
		for i: int in text.length():
			_draw_digit(image, text[i].to_int(), Vector2i(left + i * 4 * pixel, top), pixel)
		_numbers[value] = _texture(image)
	return _numbers[value]


static func _draw_digit(image: Image, digit: int, corner: Vector2i, pixel: int) -> void:
	for i: int in DIGITS[digit].length():
		if DIGITS[digit][i] == "1":
			var cell: Vector2i = Vector2i(i % 3, floori(i / 3.0))
			image.fill_rect(Rect2i(corner + cell * pixel, Vector2i(pixel, pixel)), INK)


## Peint les points choisis par `is_inside(x, y)`, de 0 à 1 ; y = 0 à l'avant.
static func _paint(image: Image, is_inside: Callable) -> void:
	for y: int in STRIPE_SIZE.y:
		for x: int in STRIPE_SIZE.x:
			if is_inside.call((x + 0.5) / STRIPE_SIZE.x, (y + 0.5) / STRIPE_SIZE.y):
				image.set_pixel(x, y, Color.WHITE)


static func _fill(image: Image, from: float, to: float) -> void:
	var left: int = roundi(from * STRIPE_SIZE.x)
	var right: int = roundi(to * STRIPE_SIZE.x)
	image.fill_rect(Rect2i(left, 0, right - left, STRIPE_SIZE.y), Color.WHITE)


## Transparent, mais blanc : les bords adoucis ne virent pas au noir.
static func _blank(size: Vector2i) -> Image:
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 1.0, 1.0, 0.0))
	return image


static func _texture(image: Image) -> Texture2D:
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
