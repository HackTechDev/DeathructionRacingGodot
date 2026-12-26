@tool
class_name CityPosters
extends RefCounted
## Supports des affiches : panneaux de trottoir, bâches de façade et bannières de lampadaire.
## L'origine est au sol, l'affiche vers +Z.

## Écart entre deux panneaux, en palmiers : ils se glissent entre les troncs.
const SPACING: int = 2
## Bas de l'affiche, assez haut pour les passants et les voitures garées (m).
const CLEARANCE: float = 2.5
const MAST: Vector3 = Vector3(0.3, 2.6, 0.3)
## Distance d'où un panneau doit être lisible (m).
const VIEW: float = 45.0
## Vide entre le mur du circuit et le bord du panneau (m).
const WALL_GAP: float = 0.6
## Une affiche de façade est un format haut agrandi, posé au-dessus des vitrines (m).
const FACADE_SCALE: float = 4.0
const FACADE_BOTTOM: float = 8.5

const STEEL: Color = Color(0.2, 0.2, 0.22)

static var _sheets: Dictionary[String, QuadMesh] = {}


## Mât, cadre et rampes d'éclairage.
static func panel(format: PosterArt.Format) -> ArrayMesh:
	return CityBuildings.once(StringName("poster_panel%d" % format), func(model: SceneryModel) -> void:
		var size: Vector2 = PosterArt.SIZES[format]
		var top: float = CLEARANCE + size.y
		model.box(Vector3(MAST.x, top - 0.3, MAST.z), Vector3(0.0, (top - 0.3) * 0.5, 0.0), STEEL)
		model.box(Vector3(size.x + 0.24, size.y + 0.24, 0.36), Vector3(0.0, CLEARANCE + size.y * 0.5, 0.0), STEEL)
		for side: float in [1.0, -1.0] as Array[float]:
			for i: int in roundi(size.x * 0.5):
				var x: float = (i + 0.5) * 2.0 - roundi(size.x * 0.5)
				model.beam(Vector3(x, top, 0.0), Vector3(x, top + 0.3, side * 0.75), 0.06, STEEL)
				model.box(Vector3(0.6, 0.08, 0.16), Vector3(x, top + 0.28, side * 0.8), Color(1.0, 0.86, 0.62),
						SceneryModel.Finish.NIGHT_LAMP))


## L'affiche seule. Son milieu est à l'origine.
static func sheet(design: PosterDesign, format: PosterArt.Format) -> QuadMesh:
	var key: String = PosterArt.sheet_key(design, format)
	if not _sheets.has(key):
		var quad: QuadMesh = QuadMesh.new()
		quad.size = PosterArt.SIZES[format]
		quad.material = PosterArt.material(design, format)
		_sheets[key] = quad
	return _sheets[key]


## À appeler quand la collection change : les autres affiches sont oubliées.
static func keep_only(designs: Array[PosterDesign]) -> void:
	var keys: PackedStringArray = []
	for design: PosterDesign in designs:
		for format: PosterArt.Format in PosterArt.Format.values() as Array[PosterArt.Format]:
			keys.append(PosterArt.sheet_key(design, format))
	for key: String in _sheets.keys():
		if not key in keys:
			_sheets.erase(key)
	PosterArt.keep_only(keys)


## Place de l'affiche sur son panneau, devant ou derrière.
static func sheet_place(format: PosterArt.Format, is_back: bool) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI if is_back else 0.0),
			Vector3(0.0, CLEARANCE + PosterArt.SIZES[format].y * 0.5, -0.2 if is_back else 0.2))


## Châssis d'une affiche géante ; son dos est à l'origine, plaqué à la façade.
static func facade_frame() -> ArrayMesh:
	return CityBuildings.once(&"poster_facade", func(model: SceneryModel) -> void:
		var size: Vector2 = PosterArt.SIZES[PosterArt.Format.TALL] * FACADE_SCALE
		model.box(Vector3(size.x + 0.7, size.y + 0.7, 0.5), Vector3(0.0, 0.0, 0.25), STEEL))


## Bannière à étoile, accrochée au mât d'un lampadaire, côté trottoir.
static func banner(cloth: Color, emblem: Color) -> ArrayMesh:
	return CityBuildings.once(StringName("poster_banner" + cloth.to_html() + emblem.to_html()), func(model: SceneryModel) -> void:
		var middle: Vector3 = Vector3(0.0, 4.3, -0.62)
		model.box(Vector3(0.05, 2.2, 0.85), middle, cloth)
		for side: float in [1.0, -1.0] as Array[float]:
			model.box(Vector3(0.06, 0.06, 1.1), middle + Vector3(0.0, side * 1.13, 0.1), STEEL)
			var center: Vector3 = middle + Vector3(side * 0.035, 0.3, 0.0)
			var points: PackedVector2Array = PosterArt.star(Vector2.ZERO, 0.32)
			for i: int in points.size():
				var from: Vector2 = points[i]
				var to: Vector2 = points[(i + 1) % points.size()]
				model.face(center, center + Vector3(0.0, -from.y, from.x), center + Vector3(0.0, -to.y, to.x),
						Vector3.RIGHT * side, emblem)
			model.box(Vector3(0.02, 0.1, 0.6), middle + Vector3(side * 0.03, -0.35, 0.0), emblem)
			model.box(Vector3(0.02, 0.1, 0.6), middle + Vector3(side * 0.03, -0.55, 0.0), emblem))
