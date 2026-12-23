class_name WaveRules
extends ArenaRules
## Des vagues d'attaquants de plus en plus nombreux, solides et rapides. Le joueur n'est
## jamais réparé : il doit en détruire le plus possible.

## Dégâts d'un attaquant touché par le joueur à la première vague, et quand il se cogne seul.
const HIT_INTENSITY: float = 5.0
const CRASH_INTENSITY: float = 0.8
## Solidité gagnée par les attaquants à chaque vague.
const TOUGHNESS_PER_WAVE: float = 0.2
## Dégâts du joueur, touché par un attaquant ou tout seul.
const PLAYER_HIT_INTENSITY: float = 0.35
const PLAYER_INTENSITY: float = 0.2
const START_PACE: float = 0.8
const PACE_PER_WAVE: float = 0.05
const MAX_PACE: float = 1.25
## Répit entre deux vagues (s).
const REST_DURATION: float = 4.0

var _wave: int = 1
var _wrecks_in_wave: int = 0
var _rest_timer: float = 0.0
var _pilots: Array[ChaserController] = []
## Destructions de chaque attaquant.
var _wrecks: Dictionary[Car, int] = {}


func update(delta: float) -> void:
	super(delta)
	if _rest_timer > 0.0:
		_rest_timer -= delta
		if _rest_timer <= 0.0:
			_start_wave()


func watch(car: Car) -> void:
	super(car)
	_wrecks[car] = 0


func id() -> String:
	return "vagues"


func create_pilot() -> ArenaPilot:
	var pilot: ChaserController = ChaserController.new()
	pilot.pace = _pace()
	_pilots.append(pilot)
	return pilot


func starting_opponents(_available: int) -> int:
	return 1


func start_text() -> String:
	return "Vague 1 !"


func wrecks_title() -> String:
	return "Vague %d" % _wave


func wrecks_text() -> String:
	return "%d/%d" % [_wrecks_in_wave, _opponents.size()]


func score() -> float:
	return _wreck_count


func score_name() -> String:
	return "Score"


func format_score(value: float) -> String:
	if not is_finite(value):
		return "-"
	return "%d épave%s" % [roundi(value), "s" if value > 1.0 else ""]


func is_better(value: float, record: float) -> bool:
	return value > 0.0 and (value > record or not is_finite(record))


func result_headers() -> PackedStringArray:
	return ["", "Attaquant", "Détruit", "Chocs"]


func result_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for car: Car in _opponents:
		rows.append(PackedStringArray(
				["", car.driver_name, "%d fois" % _wrecks[car], str(_hits[car])]))
	return rows


func _pace() -> float:
	return minf(START_PACE + PACE_PER_WAVE * (_wave - 1), MAX_PACE)


## Ramène les attaquants détruits, et en ajoute un tant qu'il en reste.
func _start_wave() -> void:
	_wave += 1
	_wrecks_in_wave = 0
	for car: Car in _opponents:
		car.recover()
		respawn_needed.emit(car)
	opponent_needed.emit()
	for pilot: ChaserController in _pilots:
		pilot.pace = _pace()
	announced.emit("Vague %d !" % _wave)


func _set_intensities() -> void:
	var toughness: float = 1.0 + TOUGHNESS_PER_WAVE * (_wave - 1)
	var is_player_hit: bool = false
	for car: Car in _opponents:
		var has_touched: bool = _has_touched(car)
		is_player_hit = is_player_hit or has_touched
		car.damage.intensity = \
				(HIT_INTENSITY if has_touched else CRASH_INTENSITY) / toughness
	_player.damage.intensity = PLAYER_HIT_INTENSITY if is_player_hit else PLAYER_INTENSITY


func _on_opponent_wrecked(car: Car) -> void:
	# Une épave encore percutée ne compte qu'une fois.
	if car.is_held:
		return
	car.break_down()
	_wrecks[car] += 1
	_wreck_count += 1
	_wrecks_in_wave += 1
	if _wrecks_in_wave == _opponents.size():
		_rest_timer = REST_DURATION
		announced.emit("Vague %d repoussée !" % _wave)
	else:
		announced.emit("%s détruit !" % car.driver_name)


func _on_player_wrecked() -> void:
	_player.break_down()
	finished.emit("Submergé à la vague %d !" % _wave, true)
