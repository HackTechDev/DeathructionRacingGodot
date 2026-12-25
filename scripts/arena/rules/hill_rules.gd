class_name HillRules
extends ArenaRules
## Tenir seul une zone de l'arène le plus longtemps possible. Elle change souvent de place.

const DURATION: float = 120.0
const MOVE_INTERVAL: float = 30.0
const INTENSITY: float = 0.35
## La zone évite les obstacles et l'enceinte, et part loin de la précédente (m).
const CLEARANCE: float = 5.0
const WALL_CLEARANCE: float = 12.0
const MIN_MOVE: float = 28.0
const ATTEMPTS: int = 60
const FREE_COLOR: Color = Color(1.0, 1.0, 1.0)
const PLAYER_COLOR: Color = Color(0.4, 1.0, 0.45)
const RIVAL_COLOR: Color = Color(1.0, 0.35, 0.25)
const DISPUTED_COLOR: Color = Color(1.0, 0.8, 0.2)

## Temps passé seul dans la zone (s).
var _times: Dictionary[Car, float] = {}
var _zone: HillZone
var _arena: Arena
## Seul dans la zone, ou null.
var _holder: Car
var _is_disputed: bool = false
var _move_count: int = 0


func prepare(arena: Arena) -> void:
	_arena = arena
	_zone = HillZone.new()
	arena.add_child(_zone)
	_zone.position = _find_place()


func setup(player: Car, opponents: Array[Car]) -> void:
	_times[player] = 0.0
	super(player, opponents)


func watch(car: Car) -> void:
	super(car)
	_times[car] = 0.0


func update(delta: float) -> void:
	super(delta)
	_find_holder()
	if _holder:
		_times[_holder] += delta
	if elapsed >= DURATION:
		finished.emit("Roi de la colline !" if is_victory() else "Temps écoulé !", true)
	elif elapsed >= (_move_count + 1) * MOVE_INTERVAL:
		_move_count += 1
		_zone.position = _find_place()
		announced.emit("La colline se déplace !")


func id() -> String:
	return "colline"


func create_pilot() -> ArenaPilot:
	return HillController.new()


func brief(pilot: ArenaPilot, _car: Car) -> void:
	(pilot as HillController).zone = _zone


func clock() -> float:
	return maxf(DURATION - elapsed, 0.0)


func start_text() -> String:
	return "Tenez la zone, seul !"


func wrecks_title() -> String:
	if _is_disputed:
		return "Zone disputée"
	if not _holder:
		return "Zone libre"
	return "Zone : %s" % ("vous !" if _holder == _player else _holder.driver_name)


func wrecks_text() -> String:
	return "%.1f s" % _times[_player]


## Montrée sur le plan de l'arène.
func ball() -> Node3D:
	return _zone


func is_victory() -> bool:
	return _times[_player] > 0.0 and _times.values().max() == _times[_player]


func score() -> float:
	return _times[_player]


func score_name() -> String:
	return "Temps tenu"


func format_score(value: float) -> String:
	return "%.1f s" % value if is_finite(value) else "-"


func is_better(value: float, record: float) -> bool:
	return value > 0.0 and (value > record or not is_finite(record))


func result_headers() -> PackedStringArray:
	return ["", "Pilote", "", "Zone tenue"]


func result_rows() -> Array[PackedStringArray]:
	var ranked: Array[Car] = _times.keys()
	ranked.sort_custom(func(a: Car, b: Car) -> bool: return _times[a] > _times[b])
	var rows: Array[PackedStringArray] = []
	for car: Car in ranked:
		rows.append(PackedStringArray(
				[str(rows.size() + 1), car.driver_name, "", "%.1f s" % _times[car]]))
	return rows


func _find_holder() -> void:
	var inside: Array[Car] = _times.keys().filter(_zone.holds)
	_is_disputed = inside.size() > 1
	_holder = inside[0] if inside.size() == 1 else null
	var color: Color = FREE_COLOR
	if _is_disputed:
		color = DISPUTED_COLOR
	elif _holder:
		color = PLAYER_COLOR if _holder == _player else RIVAL_COLOR
	if _zone.color != color:
		_zone.color = color


## Tire des places au hasard et garde la plus dégagée, si aucune ne convient tout à fait.
func _find_place() -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var best_room: float = -INF
	for attempt: int in ATTEMPTS:
		var place: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		place *= _arena.extent_towards(place) * sqrt(randf())
		var room: float = _room_at(place)
		if _move_count > 0 and place.distance_to(_zone.position) < MIN_MOVE:
			room -= MIN_MOVE
		if room > best_room:
			best_room = room
			best = place
		if room >= 0.0:
			break
	return best


## Place autour d'un point, au-delà de ce qu'il faut (m).
func _room_at(place: Vector3) -> float:
	var room: float = _arena.wall_margin(place) - WALL_CLEARANCE
	for obstacle: ArenaObstacle in _arena.obstacles():
		room = minf(room, obstacle.position.distance_to(place)
				- obstacle.avoid_radius - CLEARANCE)
	for mover: MovingObstacle in _arena.movers():
		room = minf(room, mover.position.distance_to(place) - mover.avoid_radius - CLEARANCE)
	return room


func _set_intensities() -> void:
	for car: Car in _times:
		car.damage.intensity = INTENSITY


## Une épave perd sa place : elle repart réparée, du bord de l'arène.
func _on_opponent_wrecked(car: Car) -> void:
	_send_back(car)


func _on_player_wrecked() -> void:
	_send_back(_player)


func _send_back(car: Car) -> void:
	car.damage.repair()
	respawn_needed.emit(car)
	if car == _player:
		announced.emit("Voiture détruite !")
