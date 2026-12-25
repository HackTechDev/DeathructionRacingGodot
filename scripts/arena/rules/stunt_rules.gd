class_name StuntRules
extends ArenaRules
## Seul en piste : marquer le plus de points en sautant avant la fin du temps.

const DURATION: float = 90.0
## Enchaîner dans ce délai (s) augmente le multiplicateur.
const COMBO_TIME: float = 7.0
const MAX_COMBO: int = 5
const PLAYER_INTENSITY: float = 0.15

var _points: float = 0.0
var _combo: int = 1
var _combo_timer: float = 0.0
var _best: float = 0.0
var _jumps: Array[PackedStringArray] = []
var _meter: JumpMeter
var _shock: LandingShock
var _rollover: RolloverWatch


func setup(player: Car, opponents: Array[Car]) -> void:
	super(player, opponents)
	_meter = JumpMeter.new(player)
	_shock = LandingShock.new(player)
	_rollover = RolloverWatch.new(player)
	_rollover.stuck.connect(player_stuck.emit)
	_meter.landed.connect(_on_landed)


func update(delta: float) -> void:
	super(delta)
	_meter.update(delta)
	_shock.update(delta)
	_rollover.update(delta)
	_combo_timer -= delta
	if _combo_timer <= 0.0 and not _meter.is_airborne:
		_combo = 1
	if elapsed >= DURATION and not _meter.is_airborne:
		finished.emit("Temps écoulé !", true)


func id() -> String:
	return "cascades"


func starting_opponents(_available: int) -> int:
	return 0


func clock() -> float:
	return maxf(DURATION - elapsed, 0.0)


func start_text() -> String:
	return "Envolez-vous !"


func wrecks_title() -> String:
	return "Points  ×%d" % _combo


func wrecks_text() -> String:
	return str(roundi(_points))


func score() -> float:
	return _points


func score_name() -> String:
	return "Score"


func format_score(value: float) -> String:
	return "%d pts" % roundi(value) if is_finite(value) else "-"


func is_better(value: float, record: float) -> bool:
	return value > 0.0 and (value > record or not is_finite(record))


func result_headers() -> PackedStringArray:
	return ["", "Figure", "", "Points"]


## Les meilleures figures de la partie.
func result_rows() -> Array[PackedStringArray]:
	_jumps.sort_custom(func(a: PackedStringArray, b: PackedStringArray) -> bool:
		return int(a[3]) > int(b[3]))
	return _jumps.slice(0, 6)


func _set_intensities() -> void:
	_player.damage.intensity = PLAYER_INTENSITY


func _on_landed(points: float, text: String) -> void:
	var gain: float = points * _combo
	_points += gain
	_jumps.append(PackedStringArray(["", text, "×%d" % _combo, str(roundi(gain))]))
	announced.emit("%s\n+%d" % [text, roundi(gain)])
	stunt_landed.emit(text, roundi(gain), _meter.moment_age)
	_combo = mini(_combo + 1, MAX_COMBO)
	_combo_timer = COMBO_TIME


func _on_player_wrecked() -> void:
	_player.break_down()
	finished.emit("Voiture détruite !", true)
