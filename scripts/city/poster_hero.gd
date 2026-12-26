@tool
class_name PosterHero
extends RefCounted
## Le héros des affiches, en aplats et contours épais : casquette, lunettes et veste sombre.
## Dessiné en SVG dans un cadre de 500 × 640, le visage au milieu ; le buste sort par le bas.

enum Pose { CHIP, BEGGING, CALM, HORNS, PLAN, ORATOR }

const SIZE: Vector2 = Vector2(500.0, 640.0)
const INK: String = "#17110f"
const SKIN: String = "#d99a6c"
const SHADE: String = "#a8623f"
const LIGHT: String = "#f0c08f"
const JACKET: String = "#3b3936"
const COAT: String = "#6b5a45"
const RED: String = "#c8201a"
const CREAM: String = "#f3e3bd"
const GOLD: String = "#e9a227"


static func draw(pose: Pose) -> String:
	var is_orator: bool = pose == Pose.ORATOR
	var cloth: String = COAT if is_orator else JACKET
	var svg: String = _body(cloth, is_orator)
	svg += _head(not is_orator)
	match pose:
		Pose.CHIP:
			svg += _arm([Vector2(405, 440), Vector2(468, 330), Vector2(420, 190)], cloth)
			svg += _fist(Vector2(412, 150), 0.0)
			svg += _arm([Vector2(95, 440), Vector2(48, 560), Vector2(150, 600)], cloth)
			svg += _fist(Vector2(190, 600), 90.0)
		Pose.BEGGING:
			svg += _arm([Vector2(95, 440), Vector2(40, 530), Vector2(95, 590)], cloth)
			svg += _palm(Vector2(140, 570), -1.0)
			svg += _arm([Vector2(405, 440), Vector2(460, 530), Vector2(405, 590)], cloth)
			svg += _palm(Vector2(360, 570), 1.0)
		Pose.HORNS:
			svg += _arm([Vector2(95, 440), Vector2(35, 500), Vector2(62, 330)], cloth)
			svg += _horns(Vector2(68, 285), 1.0)
			svg += _arm([Vector2(405, 440), Vector2(465, 500), Vector2(438, 330)], cloth)
			svg += _horns(Vector2(432, 285), -1.0)
		Pose.PLAN:
			svg += _arm([Vector2(95, 440), Vector2(40, 540), Vector2(130, 590)], cloth)
			svg += "<g transform=\"rotate(-28 250 560)\">" + shape("M70 535H420V590H70Z", CREAM, 7.0) \
					+ "<path d=\"M110 552H380M110 572H300\" stroke=\"#3f6f8f\" stroke-width=\"6\" fill=\"none\"/>" \
					+ "<ellipse cx=\"420\" cy=\"562\" rx=\"13\" ry=\"28\" fill=\"#cdb88a\" stroke=\"%s\" stroke-width=\"7\"/></g>" % INK
			svg += _fist(Vector2(172, 596), 60.0)
			svg += _arm([Vector2(405, 440), Vector2(470, 360), Vector2(432, 215)], cloth)
			svg += _pointing(Vector2(426, 175))
		Pose.ORATOR:
			svg += _arm([Vector2(405, 440), Vector2(480, 380), Vector2(462, 220)], cloth)
			svg += _pointing(Vector2(460, 178))
			svg += _arm([Vector2(95, 440), Vector2(38, 540), Vector2(120, 600)], cloth)
			svg += _fist(Vector2(160, 596), 80.0)
	return svg


## Aplat cerné de noir.
static func shape(path: String, fill: String, outline: float = 8.0) -> String:
	return "<path d=\"%s\" fill=\"%s\" stroke=\"%s\" stroke-width=\"%.1f\" stroke-linejoin=\"round\"/>" % [
			path, fill, INK, outline]


## Aplat sans contour : ombre ou lumière.
static func _flat(path: String, fill: String) -> String:
	return "<path d=\"%s\" fill=\"%s\"/>" % [path, fill]


static func _line(path: String, color: String, width: float) -> String:
	return "<path d=\"%s\" fill=\"none\" stroke=\"%s\" stroke-width=\"%.1f\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>" % [
			path, color, width]


static func _body(cloth: String, has_tie: bool) -> String:
	var svg: String = shape("M178 325L95 372Q48 392 42 470V660H458V470Q452 392 405 372L322 325Z", cloth)
	# Lumière à gauche, liseré rouge à droite, comme sur les vieilles affiches.
	svg += _flat("M100 380Q62 400 58 470V660H92V480Q94 420 128 372Z", "#8d8371" if has_tie else "#6a665f")
	svg += _flat("M396 376Q438 398 444 470V660H428V480Q424 420 384 384Z", RED)
	svg += _line("M150 430L170 640M350 430L330 640M130 520L160 545M370 520L340 545", INK, 6.0)
	if has_tie:
		svg += shape("M190 322L250 420L310 322L340 350L250 640L160 350Z", CREAM)
		svg += shape("M232 385H268L276 415L262 432L284 640H216L238 432L224 415Z", RED, 6.0)
		svg += shape("M178 325L140 372L165 420L145 440L235 650H100V400Z", cloth)
		svg += shape("M322 325L360 372L335 420L355 440L265 650H400V400Z", cloth)
	else:
		svg += shape("M190 318L250 395L310 318L322 352L250 470L178 352Z", INK, 4.0)
		svg += shape("M176 318L160 368L246 470L250 440L198 360Z", "#524f4a")
		svg += shape("M324 318L340 368L254 470L250 440L302 360Z", "#524f4a")
		svg += _line("M250 470V640", CREAM, 5.0)
		svg += shape("M243 478H257V506H243Z", GOLD, 3.0)
	return svg


static func _head(has_cap: bool) -> String:
	# Cou, oreilles, puis visage rond au menton plein.
	var svg: String = shape("M188 270V345L250 398L312 345V270Z", SHADE)
	svg += shape("M150 178Q128 172 131 202Q134 236 157 238Z", SKIN, 7.0)
	svg += shape("M350 178Q372 172 369 202Q366 236 343 238Z", SHADE, 7.0)
	svg += shape("M150 165Q146 60 250 54Q354 60 350 165L347 236Q342 292 304 318Q250 346 196 318Q158 292 153 236Z", SKIN)
	svg += _flat("M346 165L343 236Q338 288 302 314Q276 328 250 330Q300 300 312 240Q318 200 310 160Z", SHADE)
	svg += _flat("M156 180L159 236Q162 262 176 280Q170 230 178 180Z", LIGHT)
	svg += _flat("M210 312Q250 292 290 312Q250 334 210 312Z", LIGHT)
	svg += _line("M206 306Q250 330 294 306", SHADE, 5.0)
	if has_cap:
		svg += _flat("M154 142H346V168Q250 140 154 168Z", SHADE)
		svg += shape("M143 140Q136 26 250 22Q364 26 357 140Q250 104 143 140Z", "#24211f")
		svg += _flat("M160 118Q160 48 226 36Q184 62 182 112Z", "#5a5650")
		svg += _flat("M340 118Q340 62 304 44Q326 74 324 110Z", RED)
		svg += _line("M250 24Q246 60 250 108", "#5a5650", 4.0)
		svg += shape("M132 148Q142 104 250 102Q358 104 368 148Q250 116 132 148Z", INK, 9.0)
		svg += _line("M156 128Q250 98 344 128", "#5a5650", 5.0)
	else:
		svg += _flat("M172 130Q178 78 232 68Q202 92 200 132Z", LIGHT)
		svg += _line("M150 172Q152 150 158 138M350 172Q348 150 342 138", INK, 9.0)
	return svg + _face()


static func _face() -> String:
	# Sourcils épais, un peu froncés.
	var svg: String = _line("M174 172Q198 156 228 170M272 170Q302 156 326 172", INK, 11.0)
	for x: float in [202.0, 298.0] as Array[float]:
		svg += "<ellipse cx=\"%.0f\" cy=\"201\" rx=\"19\" ry=\"9\" fill=\"#fbf3df\" stroke=\"%s\" stroke-width=\"4\"/>" % [x, INK]
		svg += "<circle cx=\"%.0f\" cy=\"200\" r=\"8.5\" fill=\"%s\"/>" % [x, INK]
		svg += "<circle cx=\"%.0f\" cy=\"197\" r=\"2.6\" fill=\"#ffffff\"/>" % (x + 3.0)
	# Lunettes rectangulaires, avec un reflet.
	svg += "<path d=\"M160 182H238V224H168ZM262 182H340L332 224H262Z\" fill=\"#ffffff\" fill-opacity=\"0.05\" stroke=\"%s\" stroke-width=\"8\" stroke-linejoin=\"round\"/>" % INK
	svg += _line("M238 192Q250 186 262 192M160 188L148 184M340 188L352 184", INK, 7.0)
	svg += "<path d=\"M168 214L176 188H186L174 218ZM318 218L328 188H335L328 218Z\" fill=\"#ffffff\" fill-opacity=\"0.4\"/>"
	# Nez large, bouche charnue et sérieuse.
	svg += _flat("M250 200L240 238Q222 240 222 252Q228 262 250 262Q272 262 278 252Q278 240 262 238Z", SHADE)
	svg += _flat("M246 206L240 242Q250 250 258 242L252 206Z", LIGHT)
	svg += _line("M222 250Q224 260 234 257M278 250Q276 260 266 257", INK, 5.0)
	svg += _flat("M212 284Q236 270 250 275Q264 270 288 284Q250 308 212 284Z", "#9c4a3c")
	svg += _line("M210 284Q250 288 290 284", INK, 5.0)
	return svg


static func _arm(points: PackedVector2Array, cloth: String) -> String:
	var path: String = "M%.0f %.0f" % [points[0].x, points[0].y]
	for i: int in range(1, points.size()):
		path += "L%.0f %.0f" % [points[i].x, points[i].y]
	var svg: String = _line(path, INK, 94.0) + _line(path, cloth, 78.0)
	# Plis au coude, puis poignet.
	var elbow: Vector2 = points[1]
	var way: Vector2 = (points[2] - elbow).normalized()
	for i: int in 2:
		var fold: Vector2 = elbow + way * (6.0 + i * 24.0)
		var side: Vector2 = way.orthogonal() * 20.0
		svg += _line("M%.0f %.0fL%.0f %.0f" % [fold.x - side.x, fold.y - side.y, fold.x + side.x * 0.4,
				fold.y + side.y * 0.4], INK, 6.0)
	var cuff: Vector2 = points[2] + way * 24.0
	var edge: Vector2 = way.orthogonal() * 36.0
	svg += _line("M%.0f %.0fL%.0f %.0f" % [cuff.x - edge.x, cuff.y - edge.y, cuff.x + edge.x, cuff.y + edge.y],
			INK, 26.0)
	return svg + _line("M%.0f %.0fL%.0f %.0f" % [cuff.x - edge.x, cuff.y - edge.y, cuff.x + edge.x,
			cuff.y + edge.y], RED, 12.0)


## Mains dessinées autour de l'origine, doigts vers le haut.
static func _hand(place: Vector2, turn: float, mirror: float, content: String) -> String:
	return "<g transform=\"translate(%.0f %.0f) rotate(%.0f) scale(%.0f 1)\">%s</g>" % [
			place.x, place.y, turn, mirror, content]


static func _finger(path: String, width: float = 20.0) -> String:
	return _line(path, INK, width + 12.0) + _line(path, SKIN, width)


static func _knuckles() -> String:
	return shape("M-36 -22Q-34 -38 -18 -36H20Q36 -38 38 -20V18Q34 40 10 42H-14Q-36 38 -36 12Z", SKIN) \
			+ _line("M-16 -32V-2M2 -32V-2M20 -32V-2", INK, 5.0)


static func _fist(place: Vector2, turn: float) -> String:
	return _hand(place, turn, 1.0, _knuckles() + _finger("M-30 14L8 10", 17.0))


## Index levé.
static func _pointing(place: Vector2) -> String:
	return _hand(place, 0.0, 1.0, _finger("M-24 -10L-28 -86") + _knuckles() + _finger("M-30 16L10 10", 17.0))


## Cornes du metal : index et auriculaire levés.
static func _horns(place: Vector2, mirror: float) -> String:
	return _hand(place, 0.0, mirror, _finger("M26 -10L34 -88") + _finger("M-25 -10L-36 -78", 17.0)
			+ _knuckles() + _finger("M34 18L-6 8", 17.0))


## Paume ouverte vers le ciel, qui attend.
static func _palm(place: Vector2, mirror: float) -> String:
	return _hand(place, 0.0, mirror, _finger("M10 6L-62 -4", 17.0) + _finger("M10 16L-70 14", 17.0)
			+ _finger("M10 28L-62 32", 17.0) + shape("M-20 -12Q16 -26 44 -8V34Q10 52 -20 38Z", SKIN)
			+ _finger("M14 -8L-20 -36", 17.0))
