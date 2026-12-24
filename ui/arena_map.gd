class_name ArenaMap
extends TrackOutline
## Plan de l'arène vu du dessus, avec les obstacles, les cibles et le joueur.

const DOT_RADIUS: float = 5.0
const BALL_RADIUS: float = 6.0
const PICKUP_RADIUS: float = 3.5
const ARROW_SIZE: float = 9.0
const OBSTACLE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.35)
const MOVER_COLOR: Color = Color(1.0, 0.35, 0.2, 0.8)
const WRECK_COLOR: Color = Color(1.0, 1.0, 1.0, 0.5)

var _arena: Arena
var _player: Car
var _targets: Array[Car] = []


## Ballon du Bagnole-ball, ou null.
var ball: Node3D
## Bonus présents dans l'arène.
var pickups: Array[Pickup] = []


func setup(arena: Arena, player: Car, targets: Array[Car]) -> void:
	_arena = arena
	_player = player
	_targets = targets
	has_start_line = false
	show_line(arena.outline())


func _process(_delta: float) -> void:
	if _arena:
		queue_redraw()


func _draw() -> void:
	super()
	if not _arena:
		return
	for patch: GroundPatch in _arena.patches():
		_draw_patch(patch)
	for obstacle: ArenaObstacle in _arena.obstacles():
		draw_circle(_place(obstacle), obstacle.avoid_radius * _map_scale(), OBSTACLE_COLOR)
	for mover: MovingObstacle in _arena.movers():
		draw_circle(_place(mover), mover.avoid_radius * _map_scale(), MOVER_COLOR)
	for pickup: Pickup in pickups:
		if pickup.is_available:
			draw_circle(_place(pickup), PICKUP_RADIUS, Pickup.COLORS[pickup.kind])
	for target: Car in _targets:
		var center: Vector2 = _place(target)
		if target.damage.health() <= 0.0:
			var arm: Vector2 = Vector2.ONE * DOT_RADIUS * 0.8
			draw_line(center - arm, center + arm, WRECK_COLOR, 2.0, true)
			draw_line(center + arm.reflect(Vector2.UP), center - arm.reflect(Vector2.UP),
					WRECK_COLOR, 2.0, true)
			continue
		var mark: Color = CarMarker.color_of(target)
		if mark.a > 0.0:
			draw_circle(center, DOT_RADIUS + 4.0, mark, true, -1.0, true)
		draw_circle(center, DOT_RADIUS + 1.5, Color.BLACK, true, -1.0, true)
		draw_circle(center, DOT_RADIUS, target.body_color, true, -1.0, true)
	if ball:
		draw_circle(_place(ball), BALL_RADIUS, Color.WHITE, true, -1.0, true)
	_draw_player()


func _draw_patch(patch: GroundPatch) -> void:
	var color: Color = Color(patch.map_color, 0.45)
	if patch.is_round:
		draw_circle(_place(patch), patch.size.x * 0.5 * _map_scale(), color)
		return
	var corners: PackedVector2Array = []
	for corner: Vector3 in patch.corners():
		corners.append(_to_map(_to_plane(_arena.to_local(patch.to_global(corner)))))
	draw_colored_polygon(corners, color)


func _draw_player() -> void:
	var center: Vector2 = _place(_player)
	var angle: float = _to_plane(_arena.global_basis.inverse() * _player.global_basis.z).angle()
	var shape: PackedVector2Array = []
	for corner: Vector2 in [Vector2(1.0, 0.0), Vector2(-0.8, 0.75), Vector2(-0.4, 0.0),
			Vector2(-0.8, -0.75)] as Array[Vector2]:
		shape.append(center + corner.rotated(angle) * ARROW_SIZE)
	draw_colored_polygon(shape, _player.body_color)
	shape.append(shape[0])
	draw_polyline(shape, Color.WHITE, 1.5, true)


func _place(node: Node3D) -> Vector2:
	return _to_map(_to_plane(_arena.to_local(node.global_position)))
