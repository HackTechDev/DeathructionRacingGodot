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
	"1": [1.3, "M0 1.3L1.3 0V6"],
	"#": [3.4, "M1.1 0L.7 6M2.7 0L2.3 6M0 2H3.4M0 4H3.4"],
	",": [0.2, "M.2 5.8V6L-.1 6.8"],
	".": [0.0, "M0 5.9V6"],
	"'": [0.0, "M0 0V.9"],
	"!": [0.0, "M0 0V3.7M0 5.9V6"],
}


## Largeur d'une ligne, traits compris.
static func width_of(text: String) -> float:
	var width: float = 0.0
	for letter: String in text:
		width += SPACE if letter == " " else (GLYPHS[letter][0] as float) + STROKE + GAP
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
		svg += "<path transform=\"translate(%.2f %.2f)\" d=\"%s\"/>" % [x, STROKE * 0.5, GLYPHS[letter][1]]
		x += (GLYPHS[letter][0] as float) + STROKE + GAP
	return svg + "</g>"
