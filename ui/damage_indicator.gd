class_name DamageIndicator
extends Control
## Schéma de la voiture vue du dessus : chaque zone, et chaque pneu selon son usure, va
## du blanc au rouge. Une roue perdue disparaît.

const INTACT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.3)
const HURT_COLOR: Color = Color(1.0, 0.7, 0.1, 0.95)
const BROKEN_COLOR: Color = Color(0.95, 0.15, 0.1, 1.0)
const GAP: float = 3.0
## Place des pneus de chaque côté, et leur taille.
const TIRE_MARGIN: float = 9.0
const TIRE_SIZE: Vector2 = Vector2(6.0, 24.0)
const REFRESH_TIME: float = 0.25

var _car: Car
var _damage: CarDamage
var _timer: float = 0.0


func follow(car: Car) -> void:
	_car = car
	_damage = car.damage
	_damage.damaged.connect(func(_amount: float, _direction: Vector3) -> void: queue_redraw())
	_damage.repaired.connect(queue_redraw)
	queue_redraw()


## Le feu et l'usure des pneus progressent sans choc.
func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = REFRESH_TIME
		queue_redraw()


func _draw() -> void:
	if not _damage:
		return
	var end: float = size.y * 0.26
	var width: float = size.x - TIRE_MARGIN * 2.0
	var side: float = width * 0.26
	var middle: float = size.y - (end + GAP) * 2.0
	_draw_zone(CarDamage.Zone.FRONT, Rect2(TIRE_MARGIN, 0.0, width, end))
	_draw_zone(CarDamage.Zone.REAR, Rect2(TIRE_MARGIN, size.y - end, width, end))
	_draw_zone(CarDamage.Zone.LEFT, Rect2(TIRE_MARGIN, end + GAP, side, middle))
	_draw_zone(CarDamage.Zone.RIGHT,
			Rect2(size.x - TIRE_MARGIN - side, end + GAP, side, middle))
	for wheel: CarWheel in _car.wheels:
		if wheel.is_torn:
			continue
		var place: Vector2 = Vector2(
				0.0 if wheel.position.x > 0.0 else size.x - TIRE_SIZE.x,
				size.y * 0.13 if wheel.is_front else size.y * 0.87 - TIRE_SIZE.y)
		draw_rect(Rect2(place, TIRE_SIZE), _color(wheel.wear))


func _draw_zone(zone: CarDamage.Zone, area: Rect2) -> void:
	draw_rect(area, _color(_damage.levels[zone]))


func _color(level: float) -> Color:
	return INTACT_COLOR.lerp(HURT_COLOR, minf(level * 2.0, 1.0)) if level < 0.5 \
			else HURT_COLOR.lerp(BROKEN_COLOR, level * 2.0 - 1.0)
