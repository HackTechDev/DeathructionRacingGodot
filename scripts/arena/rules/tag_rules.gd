class_name TagRules
extends ArenaRules
## La voiture touchée par le chat devient le chat. Il faut l'être le moins longtemps.

const DURATION: float = 120.0
## Le nouveau chat ne peut rien faire pendant ce temps (s) : les autres s'éloignent.
const IMMUNITY: float = 2.0
const INTENSITY: float = 0.08
const CAT_COLOR: Color = Color(1.0, 0.75, 0.1)

## Temps passé dans la peau du chat (s).
var _times: Dictionary[Car, float] = {}
var _cat: Car
var _immunity: float = IMMUNITY
var _pilots: Dictionary[Car, TagController] = {}


func setup(player: Car, opponents: Array[Car]) -> void:
	_times[player] = 0.0
	super(player, opponents)
	_become_cat(opponents.pick_random())


func watch(car: Car) -> void:
	super(car)
	_times[car] = 0.0


func update(delta: float) -> void:
	super(delta)
	_times[_cat] += delta
	_immunity -= delta
	if _immunity <= 0.0:
		for body: Node3D in _cat.get_colliding_bodies():
			if body is Car:
				_become_cat(body as Car)
				break
	if elapsed >= DURATION:
		finished.emit("Gagné !" if is_victory() else "Temps écoulé !", true)


func id() -> String:
	return "chat"


func create_pilot() -> ArenaPilot:
	return TagController.new()


func brief(pilot: ArenaPilot, car: Car) -> void:
	_pilots[car] = pilot as TagController


func clock() -> float:
	return maxf(DURATION - elapsed, 0.0)


func start_text() -> String:
	return "Fuyez le chat !"


func wrecks_title() -> String:
	return "Chat : %s" % ("vous !" if _cat == _player else _cat.driver_name)


func wrecks_text() -> String:
	return "%.1f s" % _times[_player]


## Le moins longtemps chat gagne.
func is_victory() -> bool:
	return _times.values().min() == _times[_player]


## Jamais nul, pour rester un record valable.
func score() -> float:
	return maxf(_times[_player], 0.001)


func score_name() -> String:
	return "Temps en chat"


func result_headers() -> PackedStringArray:
	return ["", "Pilote", "", "Chat pendant"]


func result_rows() -> Array[PackedStringArray]:
	var ranked: Array[Car] = _times.keys()
	ranked.sort_custom(func(a: Car, b: Car) -> bool: return _times[a] < _times[b])
	var rows: Array[PackedStringArray] = []
	for car: Car in ranked:
		rows.append(PackedStringArray(
				[str(rows.size() + 1), car.driver_name, "", "%.1f s" % _times[car]]))
	return rows


func _become_cat(car: Car) -> void:
	if _cat:
		CarMarker.clear(_cat)
	_cat = car
	_immunity = IMMUNITY
	CarMarker.mark(car, CAT_COLOR)
	for pilot: Car in _pilots:
		_pilots[pilot].follow_cat(car)
	if elapsed > 0.0:
		announced.emit("Vous êtes le chat !" if car == _player
				else "%s devient le chat" % car.driver_name)


func _set_intensities() -> void:
	for car: Car in _times:
		car.damage.intensity = INTENSITY


func _on_opponent_wrecked(car: Car) -> void:
	car.damage.repair()


func _on_player_wrecked() -> void:
	_player.damage.repair()
