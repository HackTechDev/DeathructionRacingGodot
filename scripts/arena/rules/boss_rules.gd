class_name BossRules
extends ArenaRules
## Une Tumbler armée contre toutes les autres voitures, dont celle du joueur.

const BOSS: AIProfile = preload("res://resources/bosses/tumbler.tres")
const BOSS_COLOR: Color = Color(0.95, 0.15, 0.1)
const ALLY_COLOR: Color = Color(0.25, 0.6, 1.0)
## Dégâts du boss touché par le joueur, puis par un allié.
const PLAYER_HIT_INTENSITY: float = 5.0
const ALLY_HIT_INTENSITY: float = 2.5
const CRASH_INTENSITY: float = 0.4
## Dégâts des autres voitures.
const PLAYER_INTENSITY: float = 0.35
const ALLY_INTENSITY: float = 0.6

var _boss: Car
var _allies_left: int = 0
var _ally_hit_timer: float = 0.0


func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	var result: Array[AIProfile] = [BOSS]
	result.append_array(profiles)
	return result


func setup(player: Car, opponents: Array[Car]) -> void:
	super(player, opponents)
	_allies_left = opponents.size() - 1
	var allies: Array[Car] = opponents.slice(1)
	allies.append(player)
	for car: Car in allies:
		car.gadget.allies = allies
	CarMarker.mark(_boss, BOSS_COLOR, 1.4)
	for car: Car in opponents.slice(1):
		CarMarker.mark(car, ALLY_COLOR, 0.6)


func update(delta: float) -> void:
	_ally_hit_timer -= delta
	for body: Node3D in _boss.get_colliding_bodies():
		if body is Car and body != _player:
			_ally_hit_timer = BLAME_DURATION
	super(delta)


func id() -> String:
	return "boss"


## Le boss entre le premier.
func create_pilot() -> ArenaPilot:
	return BossController.new() if not _boss else ChaserController.new()


func brief(pilot: ArenaPilot, car: Car) -> void:
	if _boss:
		pilot.set_rival(_boss)
	else:
		_boss = car


func is_victory() -> bool:
	return _boss.is_held


func start_text() -> String:
	return "Détruisez le boss !"


func wrecks_title() -> String:
	return "Boss"


func wrecks_text() -> String:
	return "%d %%" % ceili(_boss.damage.health() * 100.0)


func result_headers() -> PackedStringArray:
	return ["", "Voiture", "Vos chocs", "État"]


func result_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for car: Car in _opponents:
		rows.append(PackedStringArray(["", car.driver_name, str(_hits[car]),
				"détruit" if car.is_held else "%d %%" % ceili(car.damage.health() * 100.0)]))
	return rows


func _set_intensities() -> void:
	_player.damage.intensity = PLAYER_INTENSITY
	for car: Car in _opponents:
		car.damage.intensity = ALLY_INTENSITY
	_boss.damage.intensity = CRASH_INTENSITY
	if _has_touched(_boss):
		_boss.damage.intensity = PLAYER_HIT_INTENSITY
	elif _ally_hit_timer > 0.0:
		_boss.damage.intensity = ALLY_HIT_INTENSITY


func _on_opponent_wrecked(car: Car) -> void:
	if car.is_held:
		return
	car.break_down()
	CarMarker.clear(car)
	if car == _boss:
		finished.emit("Boss détruit !", true)
		return
	_allies_left -= 1
	announced.emit("%s est détruit" % car.driver_name if _allies_left > 0
			else "Vous êtes seul face au boss")


func _on_player_wrecked() -> void:
	_player.break_down()
	finished.emit("Le boss a gagné", false)
