@tool
class_name PosterArt
extends RefCounted
## Affiches de propagande d'Ocean Drive, composées en SVG puis converties en textures au premier
## usage : aucun fichier d'image.

enum Subject { MORE_AI, TOKENS, CHANNEL, METAL, PROJECT, PRESIDENT }
## Formats en mètres : 4 × 3, 8 × 3 et 3 × 4.
enum Format { STANDARD, WIDE, TALL }

const RED: String = PosterHero.RED
const DARK: String = "#7d120f"
const INK: String = PosterHero.INK
const CREAM: String = PosterHero.CREAM
const GOLD: String = PosterHero.GOLD
## Panneaux de chaque format (m), et échelle du dessin (unités/m).
const SIZES: PackedVector2Array = [Vector2(4.0, 3.0), Vector2(8.0, 3.0), Vector2(3.0, 4.0)]
const DENSITY: float = 256.0
## Définition des images (px par unité), moindre sur le web, où la mémoire est comptée.
const SCALE: float = 0.75
const WEB_SCALE: float = 0.5
const MARGIN: float = 34.0

## Slogans, ligne par ligne : texte et hauteur relative. « * » en tête : ligne mise en valeur.
const TIGHT: Array[Dictionary] = [
	{"PUT MORE": 1.0, "*IA": 2.0, "IN YOUR": 0.9, "LIFE": 1.2},
	{"TODAY IS": 0.8, "NATIONAL TOKEN": 1.0, "FUNDING DAY.": 1.0, "*GIVE ME": 1.3, "*YOUR TOKENS": 1.3},
	{"*METALHORREUR": 1.2, "CHANNEL NOW ON": 0.8, "TV CHANNEL": 1.0, "*#1": 2.0},
	{"LISTEN TO": 1.0, "*METAL": 1.7, "MUSIC": 1.1, "ONLY": 1.3},
	{"NEVER END": 1.2, "A PROJECT,": 1.1, "*IT'S": 1.0, "*USELESS": 1.4},
	{"*VOTE FOR ME": 1.5, "AS PRESIDENT": 1.0, "OF IA": 1.2, "CONSORTIUM": 1.0},
]
## Les mêmes pour les panneaux où le texte a toute la largeur.
const BROAD: Array[Dictionary] = [
	{"PUT MORE *IA": 1.3, "IN YOUR LIFE": 1.0},
	{"TODAY IS NATIONAL": 0.7, "TOKEN FUNDING DAY.": 0.8, "*GIVE ME YOUR TOKENS": 1.0},
	{"*METALHORREUR": 1.2, "CHANNEL NOW ON": 0.7, "TV CHANNEL *#1": 1.1},
	{"LISTEN TO": 0.8, "*METAL MUSIC": 1.3, "ONLY": 1.0},
	{"NEVER END A PROJECT,": 1.0, "*IT'S USELESS": 1.3},
	{"*VOTE FOR ME": 1.3, "AS PRESIDENT": 0.8, "OF IA CONSORTIUM": 0.8},
]
const POSES: Array[PosterHero.Pose] = [
	PosterHero.Pose.CHIP, PosterHero.Pose.BEGGING, PosterHero.Pose.CALM, PosterHero.Pose.HORNS,
	PosterHero.Pose.PLAN, PosterHero.Pose.ORATOR]
## Fond, rayons, texte et texte mis en valeur.
const PALETTES: Array[Array] = [
	[RED, "#dd4326", CREAM, GOLD],
	[CREAM, "#ecd096", INK, RED],
	[INK, "#331512", CREAM, "#ee3a24"],
	[INK, "#5c100d", CREAM, GOLD],
	[CREAM, "#efc98a", INK, RED],
	[RED, DARK, CREAM, GOLD],
]

static var _materials: Dictionary[Vector2i, ShaderMaterial] = {}


## Matière d'une affiche, gardée d'une partie à l'autre.
static func material(subject: Subject, format: Format) -> ShaderMaterial:
	var key: Vector2i = Vector2i(subject, format)
	if not _materials.has(key):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = preload("res://resources/city/poster.gdshader")
		made.set_shader_parameter("poster", ImageTexture.create_from_image(image(subject, format)))
		_materials[key] = made
	return _materials[key]


static func image(subject: Subject, format: Format) -> Image:
	var picture: Image = Image.new()
	var error: Error = picture.load_svg_from_string(svg(subject, format), WEB_SCALE if OS.has_feature("web") else SCALE)
	if error != OK:
		push_error("Affiche illisible : %d, format %d" % [subject, format])
		return Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
	picture.convert(Image.FORMAT_RGB8)
	picture.generate_mipmaps()
	return picture


static func svg(subject: Subject, format: Format) -> String:
	var size: Vector2 = SIZES[format] * DENSITY
	var is_tall: bool = format == Format.TALL
	# Le héros d'un côté, le slogan de l'autre, ou dessous sur une affiche haute.
	var picture: Rect2 = Rect2(0.0, 0.0, size.x, size.y * 0.66) if is_tall \
			else Rect2(0.0, 0.0, size.y * 0.78, size.y)
	var words: Rect2 = Rect2(0.0, picture.end.y, size.x, size.y - picture.end.y) if is_tall \
			else Rect2(picture.end.x, 0.0, size.x - picture.end.x, size.y)
	# Conversion explicite : Godot 4.8 lit mal un tableau compact tiré d'une constante.
	var colors: PackedStringArray = PackedStringArray(PALETTES[subject])
	var content: String = _rect(Rect2(Vector2.ZERO, size), colors[0])
	content += _rays(picture.get_center(), size.length(), colors[1])
	# Le décor et le héros partagent le même cadre, élargi à la zone.
	var zoom: float = picture.size.y / PosterHero.SIZE.y
	var corner: Vector2 = Vector2(picture.get_center().x - PosterHero.SIZE.x * zoom * 0.5, picture.position.y)
	content += "<g transform=\"translate(%.1f %.1f) scale(%.4f)\">" % [corner.x, corner.y, zoom]
	content += _behind(subject) + PosterHero.draw(POSES[subject]) + _ahead(subject) + "</g>"
	if is_tall:
		content += _footer(words, colors)
	var lines: Dictionary = TIGHT[subject] if format == Format.STANDARD else BROAD[subject]
	content += _words(lines, words.grow_individual(-MARGIN if is_tall else -18.0, -MARGIN, -MARGIN, -MARGIN), colors)
	# Filet clair tout autour, comme sur une affiche collée.
	content += "<rect x=\"9\" y=\"9\" width=\"%.0f\" height=\"%.0f\" fill=\"none\" stroke=\"%s\" stroke-width=\"8\"/>" % [
			size.x - 18.0, size.y - 18.0, colors[2]]
	return "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%.0f\" height=\"%.0f\" viewBox=\"0 0 %.0f %.0f\">%s</svg>" % [
			size.x, size.y, size.x, size.y, content]


## Fond du slogan sous l'image, bordé d'un filet.
static func _footer(area: Rect2, colors: PackedStringArray) -> String:
	return _rect(area, colors[0]) + _rect(Rect2(area.position, Vector2(area.size.x, 10.0)), colors[3])


## Lignes empilées. Un « * » met en valeur tout ce qui le suit.
static func _words(lines: Dictionary, area: Rect2, colors: PackedStringArray) -> String:
	var gap: float = area.size.y * 0.035
	var total: float = 0.0
	for text: String in lines:
		total += lines[text]
	var unit: float = (area.size.y - gap * (lines.size() - 1)) / total
	var top: float = area.position.y
	var content: String = ""
	for text: String in lines:
		var row: Rect2 = Rect2(area.position.x, top, area.size.x, unit * (lines[text] as float))
		var parts: PackedStringArray = text.split("*")
		if parts[0].is_empty() or parts.size() == 1:
			content += PosterLetters.line(text.trim_prefix("*"), row, colors[2 if parts.size() == 1 else 3])
		else:
			# Deux couleurs sur la même ligne, chacune à la mesure de son texte.
			var first: float = PosterLetters.width_of(parts[0].strip_edges())
			var share: float = first / (first + PosterLetters.SPACE + PosterLetters.width_of(parts[1]))
			var space: float = row.size.x * 0.02
			content += PosterLetters.line(parts[0].strip_edges(),
					Rect2(row.position, Vector2(row.size.x * share - space, row.size.y)), colors[2])
			content += PosterLetters.line(parts[1], Rect2(row.position + Vector2(row.size.x * share + space, 0.0),
					Vector2(row.size.x * (1.0 - share) - space, row.size.y)), colors[3])
		top += row.size.y + gap
	return content


static func _rect(area: Rect2, color: String) -> String:
	return "<rect x=\"%.1f\" y=\"%.1f\" width=\"%.1f\" height=\"%.1f\" fill=\"%s\"/>" % [
			area.position.x, area.position.y, area.size.x, area.size.y, color]


## Rayons de soleil autour du héros.
static func _rays(middle: Vector2, reach: float, color: String) -> String:
	var path: String = ""
	for i: int in 14:
		var from: Vector2 = middle + Vector2.from_angle(TAU * i / 14.0) * reach
		var to: Vector2 = middle + Vector2.from_angle(TAU * (i + 0.5) / 14.0) * reach
		path += "M%.0f %.0fL%.0f %.0fL%.0f %.0fZ" % [middle.x, middle.y, from.x, from.y, to.x, to.y]
	return "<path d=\"%s\" fill=\"%s\"/>" % [path, color]


## Étoile à cinq branches.
static func star(middle: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in 10:
		points.append(middle + Vector2.UP.rotated(PI * i / 5.0) * radius * (1.0 if i % 2 == 0 else 0.4))
	return points


static func _polygon(points: PackedVector2Array, fill: String, outline: float = 7.0) -> String:
	var path: String = ""
	for i: int in points.size():
		path += "%s%.1f %.1f" % ["M" if i == 0 else "L", points[i].x, points[i].y]
	return PosterHero.shape(path + "Z", fill, outline)


static func _gear(middle: Vector2, radius: float, fill: String) -> String:
	var points: PackedVector2Array = []
	for i: int in 48:
		points.append(middle + Vector2.from_angle(TAU * i / 48.0) * radius * (1.0 if i % 4 < 2 else 0.84))
	return _polygon(points, fill) + "<circle cx=\"%.0f\" cy=\"%.0f\" r=\"%.0f\" fill=\"none\" stroke=\"%s\" stroke-width=\"7\"/>" % [
			middle.x, middle.y, radius * 0.66, INK]


## Drapeau rouge au vent, sa hampe en (x, y).
static func _flag(x: float, y: float, way: float) -> String:
	return "<g transform=\"translate(%.0f %.0f) scale(%.0f 1)\">" % [x, y, way] \
			+ PosterHero.shape("M0 0Q60 -40 120 -4T230 -20L214 80Q236 130 218 190Q160 226 110 186T0 200Z", RED) \
			+ "<path d=\"M40 0Q30 90 46 186M130 0Q116 90 134 196\" fill=\"none\" stroke=\"%s\" stroke-width=\"12\"/>" % DARK \
			+ _polygon(star(Vector2(86.0, 88.0), 36.0), GOLD, 5.0) \
			+ PosterHero.shape("M-7 -30H7V680H-7Z", GOLD, 6.0) + "</g>"


static func _token(middle: Vector2, radius: float) -> String:
	return "<circle cx=\"%.0f\" cy=\"%.0f\" r=\"%.0f\" fill=\"%s\" stroke=\"%s\" stroke-width=\"7\"/>" % [
			middle.x, middle.y, radius, GOLD, INK] \
			+ "<circle cx=\"%.0f\" cy=\"%.0f\" r=\"%.0f\" fill=\"none\" stroke=\"#fbd77a\" stroke-width=\"5\"/>" % [
			middle.x, middle.y, radius * 0.76] \
			+ PosterLetters.line("T", Rect2(middle - Vector2.ONE * radius * 0.45, Vector2.ONE * radius * 0.9), INK)


static func _behind(subject: Subject) -> String:
	match subject:
		Subject.MORE_AI:
			return _gear(Vector2(235.0, 230.0), 218.0, DARK)
		Subject.TOKENS:
			var rain: String = _flag(16.0, 60.0, 1.0)
			for spot: Vector3 in [Vector3(410, 70, 38), Vector3(462, 180, 30), Vector3(396, 250, 26), Vector3(330, 28, 24),
					Vector3(478, 300, 24)] as Array[Vector3]:
				rain += _token(Vector2(spot.x, spot.y), spot.z)
			return rain
		Subject.CHANNEL:
			# Le poste de télévision, dont le héros sort.
			return "<path d=\"M190 60L110 -20M310 60L390 -20\" stroke=\"%s\" stroke-width=\"12\"/>" % GOLD \
					+ PosterHero.shape("M20 20H480V520H20Z", "#8a3a1c", 12.0) \
					+ PosterHero.shape("M52 52H448V488H52Z", "#e7c98a", 10.0) \
					+ "<path d=\"M52 110H448M52 170H448M52 230H448M52 290H448M52 350H448\" stroke=\"%s\" stroke-width=\"14\"/>" % GOLD
		Subject.METAL:
			# Guitare en V et éclairs.
			return _polygon([Vector2(120, 10), Vector2(20, 190), Vector2(66, 184), Vector2(8, 350), Vector2(140, 140),
					Vector2(92, 148)], GOLD) \
					+ _polygon([Vector2(380, 10), Vector2(480, 190), Vector2(434, 184), Vector2(492, 350),
					Vector2(360, 140), Vector2(408, 148)], GOLD) \
					+ "<g transform=\"rotate(24 250 330)\">" \
					+ PosterHero.shape("M236 -60H264V400H236Z", "#8a5a2b") \
					+ PosterHero.shape("M222 -110H278L268 -50H232Z", RED) \
					+ PosterHero.shape("M250 340L380 640H300L250 540L200 640H120Z", RED) + "</g>"
		Subject.PROJECT:
			# Tour inachevée, échafaudage et grue.
			var site: String = PosterHero.shape("M20 250H170V660H20Z", "#c98d5a")
			for i: int in 4:
				site += _rect(Rect2(40.0, 280.0 + i * 85.0, 40.0, 50.0), INK) + _rect(Rect2(104.0, 280.0 + i * 85.0, 40.0, 50.0), INK)
			return site + "<path d=\"M6 200V660M184 200V660M6 330H184M6 460H184M6 330L184 460\" fill=\"none\" stroke=\"%s\" stroke-width=\"10\"/>" % RED \
					+ "<path d=\"M52 250V30M92 250V30M52 250L92 195L52 140L92 85L52 30M10 30H400M72 -6L10 30M72 -6L380 30M360 30V96\" fill=\"none\" stroke=\"%s\" stroke-width=\"9\"/>" % INK \
					+ _rect(Rect2(334.0, 92.0, 52.0, 34.0), RED)
		_:
			return _flag(18.0, 40.0, 1.0) + _polygon(star(Vector2(330.0, 90.0), 84.0), GOLD)


static func _ahead(subject: Subject) -> String:
	match subject:
		Subject.MORE_AI:
			# Puce tenue à bout de bras.
			var pins: String = "<path d=\"M372 18V-6M396 18V-6M420 18V-6M444 18V-6M372 122V142M396 122V142M420 122V142M444 122V142" \
					+ "M356 34H336M356 58H336M356 82H336M356 106H336M460 34H480M460 58H480M460 82H480M460 106H480\" stroke=\"%s\" stroke-width=\"9\"/>" % CREAM
			return pins + PosterHero.shape("M354 16H462V124H354Z", "#1f3b36") \
					+ PosterHero.shape("M372 34H444V106H372Z", GOLD, 5.0) \
					+ PosterLetters.line("IA", Rect2(380.0, 46.0, 56.0, 48.0), INK)
		Subject.TOKENS:
			return _token(Vector2(96.0, 520.0), 30.0) + _token(Vector2(404.0, 520.0), 30.0) \
					+ _token(Vector2(130.0, 482.0), 26.0)
		Subject.CHANNEL:
			# Bas du poste, devant le buste : boutons et symbole de lecture.
			return PosterHero.shape("M20 488H480V612H20Z", "#8a3a1c", 12.0) \
					+ "<circle cx=\"90\" cy=\"550\" r=\"30\" fill=\"%s\" stroke=\"%s\" stroke-width=\"8\"/>" % [GOLD, INK] \
					+ "<path d=\"M90 550V526\" stroke=\"%s\" stroke-width=\"8\"/>" % INK \
					+ _rect(Rect2(150.0, 520.0, 160.0, 10.0), INK) + _rect(Rect2(150.0, 545.0, 160.0, 10.0), INK) \
					+ _rect(Rect2(150.0, 570.0, 160.0, 10.0), INK) \
					+ PosterHero.shape("M350 514H446V586H350Z", RED, 7.0) \
					+ _polygon([Vector2(384, 530), Vector2(418, 550), Vector2(384, 570)], CREAM, 3.0)
		Subject.PRESIDENT:
			# Tribune et micros.
			return "<path d=\"M200 540L222 440M300 540L278 440\" stroke=\"%s\" stroke-width=\"9\"/>" % INK \
					+ "<ellipse cx=\"224\" cy=\"432\" rx=\"13\" ry=\"20\" fill=\"#6a665f\" stroke=\"%s\" stroke-width=\"6\"/>" % INK \
					+ "<ellipse cx=\"276\" cy=\"432\" rx=\"13\" ry=\"20\" fill=\"#6a665f\" stroke=\"%s\" stroke-width=\"6\"/>" % INK \
					+ PosterHero.shape("M70 536H430L410 660H90Z", DARK, 9.0) \
					+ _polygon(star(Vector2(250.0, 594.0), 40.0), GOLD, 5.0)
	return ""
