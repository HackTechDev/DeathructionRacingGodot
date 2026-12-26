@tool
class_name PosterLetters
extends RefCounted
## Alphabet anguleux des affiches, tracé au trait : le SVG de Godot ne sait pas écrire de texte.

## Hauteur des lettres, épaisseur du trait et écart entre deux lettres, dans l'unité des tracés.
const HEIGHT: float = 6.0
const STROKE: float = 1.2
const GAP: float = 0.55
const SPACE: float = 1.5
## Déformation permise pour remplir une ligne : plus étroit ou plus large que haut.
const STRETCH: Vector2 = Vector2(0.52, 1.35)

## Largeur, puis tracé.
const GLYPHS: Dictionary[String, Array] = {
	"A": [3.0, "M0 6V1L1 0H2L3 1V6M0 3.8H3"],
	"B": [3.0, "M0 0H2.2L3 .8V2.2L2.2 3L3 3.8V5.2L2.2 6H0ZM0 3H2.2"],
	"C": [3.0, "M3 1.5V1L2 0H1L0 1V5L1 6H2L3 5V4.5"],
	"D": [3.0, "M0 0H2L3 1V5L2 6H0Z"],
	"E": [2.8, "M2.8 0H0V6H2.8M0 3H2.3"],
	"F": [2.8, "M2.8 0H0V6M0 3H2.3"],
	"G": [3.0, "M3 1.3V1L2 0H1L0 1V5L1 6H2L3 5V3.3H1.9"],
	"H": [3.0, "M0 0V6M3 0V6M0 3H3"],
	"I": [0.0, "M0 0V6"],
	"J": [2.8, "M2.8 0V5L1.8 6H1L0 5V4.4"],
	"K": [3.0, "M0 0V6M3 0L.6 3L3 6"],
	"L": [2.6, "M0 0V6H2.6"],
	"M": [4.2, "M0 6V0L2.1 3.4L4.2 0V6"],
	"N": [3.0, "M0 6V0L3 6V0"],
	"O": [3.0, "M1 0H2L3 1V5L2 6H1L0 5V1Z"],
	"P": [3.0, "M0 6V0H2L3 1V2.4L2 3.4H0"],
	"Q": [3.0, "M1 0H2L3 1V5L2 6H1L0 5V1ZM1.9 4.4L3.4 6.6"],
	"R": [3.0, "M0 6V0H2L3 1V2.4L2 3.4H0M1.6 3.4L3 6"],
	"S": [3.0, "M3 1.2V1L2 0H1L0 1V2L1 3H2L3 4V5L2 6H1L0 5V4.8"],
	"T": [3.0, "M0 0H3M1.5 0V6"],
	"U": [3.0, "M0 0V5L1 6H2L3 5V0"],
	"V": [3.2, "M0 0L1.6 6L3.2 0"],
	"W": [4.6, "M0 0L1.1 6L2.3 1.6L3.5 6L4.6 0"],
	"X": [3.0, "M0 0L3 6M3 0L0 6"],
	"Y": [3.2, "M0 0L1.6 3L3.2 0M1.6 3V6"],
	"Z": [3.0, "M0 0H3L0 6H3"],
	"0": [3.0, "M1 0H2L3 1V5L2 6H1L0 5V1ZM.9 4.3L2.1 1.7"],
	"1": [1.3, "M0 1.3L1.3 0V6"],
	"2": [3.0, "M0 1.3V1L1 0H2L3 1V2.2L0 6H3"],
	"3": [3.0, "M0 0H3L1.5 2.4H2L3 3.4V5L2 6H1L0 5"],
	"4": [3.0, "M2.4 6V0L0 4.2H3.2"],
	"5": [3.0, "M3 0H0V2.6H2L3 3.6V5L2 6H0"],
	"6": [3.0, "M2.8 0H1L0 1V5L1 6H2L3 5V3.6L2 2.6H0"],
	"7": [3.0, "M0 0H3L1.2 6"],
	"8": [3.0, "M1 0H2L3 1V2L2 3H1L0 2V1ZM1 3L0 4V5L1 6H2L3 5V4L2 3"],
	"9": [3.0, "M3 3.4H1L0 2.4V1L1 0H2L3 1V5L2 6H.2"],
	"#": [3.4, "M1.1 0L.7 6M2.7 0L2.3 6M0 2H3.4M0 4H3.4"],
	",": [0.2, "M.2 5.8V6L-.1 6.8"],
	".": [0.0, "M0 5.9V6"],
	"'": [0.0, "M0 0V.9"],
	"!": [0.0, "M0 0V3.7M0 5.9V6"],
	"?": [2.8, "M0 1.2V1L1 0H1.8L2.8 1V2L1.4 3.2V3.9M1.4 5.9V6"],
	"-": [1.6, "M0 3H1.6"],
	":": [0.0, "M0 1.8V1.9M0 5V5.1"],
	"&": [3.4, "M3.4 6L.6 1.6V.8L1.2 0H1.8L2.4 .8V1.6L0 4.2V5L1 6H1.8L3.4 3.8"],
	"%": [3.4, "M3.4 0L0 6M.5 .5V1M2.9 5V5.5"],
	"$": [3.0, "M3 1.4L2.4 .8H.8L0 1.4V2.3L.8 3H2.2L3 3.7V4.6L2.2 5.2H.6L0 4.6M1.5 0V6"],
	"€": [3.0, "M3 .8L2.2 0H1.4L.5 1V5L1.4 6H2.2L3 5.2M0 2.3H2.2M0 3.7H2.2"],
	"/": [2.0, "M2 0L0 6"],
}
## Lettre nue et accent, dont le tracé est centré sur x = 0. La lettre se tasse pour lui faire place.
const ACCENTED: Dictionary[String, String] = {
	"À": "A`", "Â": "A^", "Ä": "A¨", "É": "E´", "È": "E`", "Ê": "E^", "Ë": "E¨", "Î": "I^", "Ï": "I¨",
	"Ô": "O^", "Ö": "O¨", "Ù": "U`", "Û": "U^", "Ü": "U¨", "Ç": "C¸",
}
const ACCENTS: Dictionary[String, String] = {
	"`": "M-.7 -.3L.5 .3", "´": "M.7 -.3L-.5 .3", "^": "M-.8 .3L0 -.4L.8 .3", "¨": "M-.8 0V.1M.8 0V.1",
	"¸": "M0 6.2V6.5L-.5 6.9",
}
const ACCENT_STROKE: float = 0.8
const SQUASH: float = 0.76


## Texte prêt à tracer : en capitales, sans guillemets typographiques ni ligatures.
static func clean(text: String) -> String:
	return text.strip_edges().to_upper().replace("’", "'").replace("Œ", "OE").replace("Æ", "AE") \
			.replace("–", "-").replace("\u00A0", " ")


## Premier signe absent de l'alphabet, ou rien.
static func unknown_letter(text: String) -> String:
	for letter: String in text:
		if letter != " " and not GLYPHS.has(letter) and not ACCENTED.has(letter):
			return letter
	return ""


## Largeur d'une ligne, traits compris.
static func width_of(text: String) -> float:
	var width: float = 0.0
	for letter: String in text:
		width += SPACE if letter == " " else _width(letter) + STROKE + GAP
	return width - GAP


## Une ligne de texte qui tient dans `area`, étirée pour la remplir au mieux.
static func line(text: String, area: Rect2, color: String) -> String:
	var width: float = width_of(text)
	var tall: float = area.size.y / (HEIGHT + STROKE)
	var wide: float = minf(area.size.x / width, tall * STRETCH.y)
	tall = minf(tall, wide / STRETCH.x)
	var corner: Vector2 = area.get_center() - Vector2(width * wide, (HEIGHT + STROKE) * tall) * 0.5
	var svg: String = "<g transform=\"translate(%.2f %.2f) scale(%.4f %.4f)\" fill=\"none\" stroke=\"%s\" stroke-width=\"%.2f\" stroke-linecap=\"square\" stroke-linejoin=\"miter\" stroke-miterlimit=\"2\">" % [
			corner.x, corner.y, wide, tall, color, STROKE]
	var x: float = STROKE * 0.5
	for letter: String in text:
		if letter == " ":
			x += SPACE
			continue
		if ACCENTED.has(letter):
			svg += _accented(ACCENTED[letter], x)
		else:
			svg += "<path transform=\"translate(%.2f %.2f)\" d=\"%s\"/>" % [x, STROKE * 0.5, GLYPHS[letter][1]]
		x += _width(letter) + STROKE + GAP
	return svg + "</g>"


static func _width(letter: String) -> float:
	return GLYPHS[ACCENTED[letter][0] if ACCENTED.has(letter) else letter][0]


static func _accented(parts: String, x: float) -> String:
	var letter: Array = GLYPHS[parts[0]]
	var is_below: bool = parts[1] == "¸"
	var top: float = STROKE * 0.5 + (0.0 if is_below else HEIGHT * (1.0 - SQUASH))
	return "<path transform=\"translate(%.2f %.2f) scale(1 %.2f)\" d=\"%s\"/>" % [x, top, SQUASH + (0.12 if is_below else 0.0), letter[1]] \
			+ "<path transform=\"translate(%.2f %.2f)\" d=\"%s\" stroke-width=\"%.2f\"/>" % [
			x + (letter[0] as float) * 0.5, 0.0 if is_below else ACCENT_STROKE * 0.5, ACCENTS[parts[1]], ACCENT_STROKE]
