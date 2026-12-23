class_name DamageIndicator
extends Control
## Schéma de la voiture vue du dessus : chaque zone va du blanc au rouge.

const INTACT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.3)
const HURT_COLOR: Color = Color(1.0, 0.7, 0.1, 0.95)
const BROKEN_COLOR: Color = Color(0.95, 0.15, 0.1, 1.0)
const GAP: float = 3.0

var _damage: CarDamage


func follow(damage: CarDamage) -> void:
	_damage = damage
	damage.damaged.connect(func(_amount: float, _direction: Vector3) -> void: queue_redraw())
	damage.repaired.connect(queue_redraw)
	queue_redraw()


## Le feu ronge la voiture sans choc.
func _process(_delta: float) -> void:
	if _damage and _damage.is_burning:
		queue_redraw()


func _draw() -> void:
	if not _damage:
		return
	var end: float = size.y * 0.26
	var side: float = size.x * 0.26
	var middle: float = size.y - (end + GAP) * 2.0
	_draw_zone(CarDamage.Zone.FRONT, Rect2(0.0, 0.0, size.x, end))
	_draw_zone(CarDamage.Zone.REAR, Rect2(0.0, size.y - end, size.x, end))
	_draw_zone(CarDamage.Zone.LEFT, Rect2(0.0, end + GAP, side, middle))
	_draw_zone(CarDamage.Zone.RIGHT, Rect2(size.x - side, end + GAP, side, middle))


func _draw_zone(zone: CarDamage.Zone, area: Rect2) -> void:
	var level: float = _damage.levels[zone]
	var color: Color = INTACT_COLOR.lerp(HURT_COLOR, minf(level * 2.0, 1.0)) if level < 0.5 \
			else HURT_COLOR.lerp(BROKEN_COLOR, level * 2.0 - 1.0)
	draw_rect(area, color)
