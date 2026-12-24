class_name BrakingLesson
extends Lesson
## Arriver vite sur une ligne, puis s'arrêter dans une case.

const LINE_WIDTH: float = 12.0
const STOP_SPEED: float = 0.6
const LINE_COLOR: Color = Color(1.0, 0.8, 0.2)
const BOX_COLOR: Color = Color(0.3, 0.9, 0.4)

## Vitesse minimale à la ligne (km/h).
var entry_speed: float = 80.0
## Position de la ligne de freinage le long de l'axe (m).
var line_z: float = 10.0
## Case d'arrêt : centre et taille.
var box: Rect2 = Rect2(-3.5, 34.0, 7.0, 13.0)
## Rangée de cônes à contourner, au milieu de la voie. NAN = aucune.
var barrier_z: float = NAN

var _has_crossed: bool = false


func update(_delta: float) -> Result:
	var place: Vector3 = _place()
	if _touched > 0:
		return _fail("Un cône renversé !")
	if not _has_crossed:
		if place.z < line_z:
			return Result.RUNNING
		_has_crossed = true
		if absf(place.x) > LINE_WIDTH * 0.5:
			return _fail("Passez sur la ligne jaune.")
		if _car.forward_speed * 3.6 < entry_speed:
			return _fail("Trop lent : %d km/h à la ligne jaune." % roundi(_car.forward_speed * 3.6))
	if _car.linear_velocity.length() < STOP_SPEED:
		if box.has_point(Vector2(place.x, place.z)):
			return Result.PASSED
		return _fail("Arrêtez-vous dans la case verte.")
	return _fail("Trop long : freinez plus fort, dès la ligne.") if place.z > box.end.y + 2.0 \
			else Result.RUNNING


func progress_text() -> String:
	return "%d km/h, il en faut %d à la ligne jaune" % [
		roundi(_car.forward_speed * 3.6), roundi(entry_speed)] if not _has_crossed else "Freinez !"


func _build() -> void:
	_has_crossed = false
	_add_zone(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, line_z)),
			Vector2(LINE_WIDTH, 1.0), LINE_COLOR)
	var center: Vector2 = box.get_center()
	_add_zone(Transform3D(Basis.IDENTITY, Vector3(center.x, 0.0, center.y)), box.size, BOX_COLOR)
	for side: float in [-1.0, 1.0] as Array[float]:
		for step: int in 3:
			_add_cone(Vector3(center.x + side * (box.size.x * 0.5 + 0.6), 0.0,
					lerpf(box.position.y, box.end.y, step * 0.5)))
	if is_finite(barrier_z):
		for step: int in 4:
			_add_cone(Vector3(-2.4 + step * 1.3, 0.0, barrier_z))
