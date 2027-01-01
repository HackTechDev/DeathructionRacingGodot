class_name Turf
extends Scenery
## Herbe en volume entre la bordure et le mur d'un circuit. Sans collision : elle ne change
## rien à la conduite. Absente au loin et en qualité basse.

## Touffes par mètre carré, avant la qualité graphique.
const DENSITY: float = 2.2
## Petites zones : peu d'herbe apparaît à la fois quand on avance (m).
const TURF_CELL: float = 16.0
## Part de la portée ordinaire des détails.
const REACH: float = 0.4
## Retrait de la bordure et du mur (m).
const INSET: float = 0.35
## Largeur et hauteur d'une touffe, par rapport à celle des sous-bois.
const WIDTHS: Vector2 = Vector2(0.35, 0.75)
const HEIGHTS: Vector2 = Vector2(0.14, 0.3)
## Écart de teinte d'une touffe à l'autre.
const SHADES: Vector2 = Vector2(0.8, 1.1)
## Les panneaux, éclairés d'en haut, paraissent plus gris que le sol : on les verdit.
const TINT: Color = Color(0.82, 1.12, 0.5)


func sow(track: Track) -> void:
	clear()
	if not track.is_grassy():
		return
	var tuft: Mesh = _pair(SceneryNature.tuft(), null, REACH)
	_cell_sizes[tuft] = TURF_CELL
	var color: Color = GrassMaterial.tint_of(track.ground_color) * TINT
	for place: Vector3 in spots(track):
		var width: float = _random.randf_range(WIDTHS.x, WIDTHS.y)
		var size: Vector3 = Vector3(width, _random.randf_range(HEIGHTS.x, HEIGHTS.y), width)
		_place(tuft, Transform3D(Basis(Vector3.UP, _random.randf() * TAU) * Basis.from_scale(size), place),
				color * _random.randf_range(SHADES.x, SHADES.y))
	_commit([tuft])
	for batch: SceneryBatch in get_children():
		batch.has_shadow = false
		batch.apply_quality()


## Pied de chaque touffe, dans le repère du circuit.
func spots(track: Track) -> PackedVector3Array:
	_random.seed = 5
	var result: PackedVector3Array = []
	var line: TrackLine = track.line
	var near: float = track.road_width * 0.5 + track.curb_width + INSET
	var far: float = track.wall_distance() - INSET
	for i: int in int(line.length * maxf(far - near, 0.0) * 2.0 * DENSITY):
		var offset: float = _random.randf() * line.length
		var side: float = _random.randf_range(near, far) * (1.0 if _random.randf() < 0.5 else -1.0)
		if not line.has_road(offset) or track.pit_lane.contains(offset, side):
			continue
		var index: int = int(offset / line.spacing)
		var place: Vector3 = TrackStrip.point_beside(line, index, side).lerp(
				TrackStrip.point_beside(line, index + 1, side), offset / line.spacing - index)
		if not track.is_crossed(place, offset, near):
			result.append(place)
	return result
