@tool
class_name PosterScenes
extends RefCounted
## Dessins des affiches « Miami », en SVG dans le même cadre que le personnage (500 × 640) :
## un soleil couchant, et l'objet de l'affiche devant.

const PINK: String = "#ff5fa2"
const CORAL: String = "#ff8a5c"
const YELLOW: String = "#ffc845"
const TEAL: String = "#3fd6cf"
const DEEP: String = "#12706f"
const CREAM: String = "#fff1d6"
const NAVY: String = "#1b1b4b"


static func draw(decor: PosterDesign.Decor) -> String:
	match decor:
		PosterDesign.Decor.SUN:
			return _sun(YELLOW, CORAL) + _palm(150.0, 1.0) + _palm(365.0, -0.8)
		PosterDesign.Decor.FLAMINGO:
			return _sun(YELLOW, CORAL) + _flamingo()
		PosterDesign.Decor.SAILBOAT:
			return _sun(CORAL, PINK) + _sailboat()
		PosterDesign.Decor.CAR:
			return _sun(YELLOW, CORAL) + _palm(110.0, 0.7) + _palm(405.0, -0.7) + _car()
		PosterDesign.Decor.COCKTAIL:
			return _sun(YELLOW, CORAL) + _cocktail()
		PosterDesign.Decor.RADIO:
			return _sun(PINK, CORAL) + _radio()
	return ""


## Disque rayé, de plus en plus finement mangé par le bas.
static func _sun(top: String, bottom: String) -> String:
	var svg: String = "<circle cx=\"250\" cy=\"290\" r=\"215\" fill=\"%s\"/>" % top
	for i: int in 6:
		var y: float = 300.0 + i * 34.0
		# La largeur du disque au bas de la rayure, pour ne pas en dépasser.
		var half: float = sqrt(maxf(215.0 ** 2.0 - (y + 8.0 + i * 3.5 - 290.0) ** 2.0, 0.0))
		svg += "<rect x=\"%.0f\" y=\"%.0f\" width=\"%.0f\" height=\"%.0f\" fill=\"%s\"/>" % [
				250.0 - half, y, half * 2.0, 8.0 + i * 3.5, bottom]
	return svg


static func _palm(x: float, lean: float) -> String:
	var svg: String = "<g transform=\"translate(%.0f 640) scale(%.2f %.2f)\">" % [x, lean, absf(lean)]
	svg += PosterHero.shape("M-16 0Q0 -240 44 -430L62 -426Q30 -230 22 0Z", "#7a3f5c", 6.0)
	for leaf: String in ["M52 -430Q-30 -520 -110 -430Q-30 -470 52 -416Z", "M52 -430Q10 -560 -70 -570Q0 -520 46 -420Z",
			"M52 -430Q70 -560 150 -580Q90 -520 60 -420Z", "M52 -430Q140 -520 220 -430Q140 -470 54 -416Z",
			"M52 -430Q-40 -420 -70 -330Q-20 -390 54 -412Z", "M52 -430Q150 -420 176 -330Q120 -390 54 -412Z"] as Array[String]:
		svg += PosterHero.shape(leaf, DEEP, 6.0)
	return svg + "</g>"


static func _flamingo() -> String:
	return "<path d=\"M262 420L250 640M300 420L330 520L306 640\" fill=\"none\" stroke=\"%s\" stroke-width=\"11\"/>" % PINK \
			+ PosterHero.shape("M190 370Q200 290 300 300Q400 306 430 390Q360 450 280 440Q200 436 190 370Z", PINK) \
			+ PosterHero.shape("M280 340Q360 330 420 388Q350 420 290 396Z", "#e8408a", 6.0) \
			+ "<path d=\"M214 372Q130 310 190 230Q240 160 190 116\" fill=\"none\" stroke=\"%s\" stroke-width=\"46\" stroke-linecap=\"round\"/>" % PosterHero.INK \
			+ "<path d=\"M214 372Q130 310 190 230Q240 160 190 116\" fill=\"none\" stroke=\"%s\" stroke-width=\"31\" stroke-linecap=\"round\"/>" % PINK \
			+ PosterHero.shape("M182 96Q130 92 112 130Q104 156 118 176Q132 150 176 138Z", CREAM, 6.0) \
			+ PosterHero.shape("M112 130Q104 156 118 176Q128 156 140 148Z", PosterHero.INK, 4.0) \
			+ "<circle cx=\"196\" cy=\"108\" r=\"7\" fill=\"%s\"/>" % PosterHero.INK


static func _sailboat() -> String:
	return PosterHero.shape("M244 90H258V470H244Z", CREAM, 5.0) \
			+ PosterHero.shape("M268 110Q400 270 420 440H268Z", CREAM) \
			+ PosterHero.shape("M234 150Q170 320 100 440H234Z", TEAL) \
			+ PosterHero.shape("M70 466H440Q420 540 360 556H150Q90 540 70 466Z", "#e8408a") \
			+ "<path d=\"M20 574Q60 546 100 574T180 574T260 574T340 574T420 574T500 574M0 612Q40 584 80 612T160 612T240 612T320 612T400 612T480 612\" fill=\"none\" stroke=\"%s\" stroke-width=\"13\"/>" % TEAL


## Coupé blanc vu de face, bas et large.
static func _car() -> String:
	return PosterHero.shape("M140 420L186 330H314L360 420Z", NAVY) \
			+ "<path d=\"M200 344H262L236 408H166Z\" fill=\"#ffffff\" fill-opacity=\"0.25\"/>" \
			+ PosterHero.shape("M36 470Q50 424 130 414H370Q450 424 464 470L470 550H30Z", CREAM) \
			+ PosterHero.shape("M44 540H118V600H44ZM382 540H456V600H382Z", PosterHero.INK) \
			+ PosterHero.shape("M66 456H150V486H66ZM350 456H434V486H350Z", YELLOW, 6.0) \
			+ PosterHero.shape("M150 506H350V540H150Z", PosterHero.INK, 4.0) \
			+ "<path d=\"M40 506H460\" stroke=\"%s\" stroke-width=\"6\"/>" % PINK \
			+ PosterHero.shape("M206 512H294V534H206Z", TEAL, 4.0)


static func _cocktail() -> String:
	return PosterHero.shape("M238 400H262V570H238Z", CREAM, 6.0) \
			+ PosterHero.shape("M150 570H350V594H150Z", CREAM, 6.0) \
			+ "<circle cx=\"386\" cy=\"196\" r=\"62\" fill=\"%s\" stroke=\"%s\" stroke-width=\"8\"/>" % [CORAL, PosterHero.INK] \
			+ "<path d=\"M386 142V250M332 196H440M348 158L424 234M424 158L348 234\" stroke=\"%s\" stroke-width=\"6\"/>" % CREAM \
			+ PosterHero.shape("M84 190H416L250 414Z", TEAL) \
			+ PosterHero.shape("M84 190H416L386 230H114Z", CREAM, 5.0) \
			+ "<path d=\"M230 350L150 84L96 66\" fill=\"none\" stroke=\"%s\" stroke-width=\"24\" stroke-linejoin=\"round\"/>" % PosterHero.INK \
			+ "<path d=\"M230 350L150 84L96 66\" fill=\"none\" stroke=\"%s\" stroke-width=\"12\" stroke-linejoin=\"round\"/>" % PINK


static func _radio() -> String:
	var svg: String = "<path d=\"M360 250L430 60\" stroke=\"%s\" stroke-width=\"12\"/>" % CREAM
	svg += "<path d=\"M150 250V196H350V250\" fill=\"none\" stroke=\"%s\" stroke-width=\"18\"/>" % PosterHero.INK
	svg += PosterHero.shape("M34 250H466V500H34Z", TEAL, 11.0)
	for x: float in [120.0, 380.0] as Array[float]:
		svg += "<circle cx=\"%.0f\" cy=\"394\" r=\"72\" fill=\"%s\" stroke=\"%s\" stroke-width=\"9\"/>" % [x, NAVY, PosterHero.INK]
		svg += "<circle cx=\"%.0f\" cy=\"394\" r=\"44\" fill=\"%s\"/><circle cx=\"%.0f\" cy=\"394\" r=\"17\" fill=\"%s\"/>" % [
				x, PINK, x, CREAM]
	svg += PosterHero.shape("M70 272H430V306H70Z", CREAM, 6.0) + PosterHero.shape("M276 266H288V312H276Z", "#e8408a", 3.0)
	return svg + PosterHero.shape("M212 350H288V436H212Z", YELLOW, 6.0) \
			+ "<path d=\"M224 372H276M224 392H276M224 412H276\" stroke=\"%s\" stroke-width=\"6\"/>" % PosterHero.INK
