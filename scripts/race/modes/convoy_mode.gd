class_name ConvoyMode
extends RaceMode
## Convoi : escorter un fourgon lent jusqu'à l'arrivée. Les autres voitures ne visent que
## lui ; détruites, elles reviennent plus tard derrière lui.

const VAN: String = "res://resources/cars/cargo.tres"
const VAN_NAME: String = "Le convoi"
const VAN_COLOR: Color = Color(1.0, 0.75, 0.1)
## Conduite prudente du fourgon.
const VAN_CORNERING: float = 0.7
const VAN_BRAKING: float = 0.55
## Un assaillant passé devant le fourgon l'attend à cette allure.
const WAITING_PACE: float = 0.45
const VAN_INTENSITY: float = 2.4
const RAIDER_INTENSITY: float = 3.0
const PLAYER_INTENSITY: float = 1.0
const REPAIR_DELAY: float = 3.0
const RAIDER_DELAY: float = 12.0
## Les assaillants reviennent à cette distance derrière le fourgon (m).
const RETURN_DISTANCE: float = 110.0
## Solidité du fourgon sous laquelle le joueur est prévenu.
const LOW_HEALTH: float = 0.35

var _track: Track
var _van: LapTracker
var _raiders: Array[LapTracker] = []
var _timers: Dictionary[LapTracker, float] = {}
var _wreck_count: int = 0
var _is_over: bool = false
var _is_warned: bool = false


## Le fourgon part en tête, le joueur juste derrière.
func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	var result: Array[AIProfile] = [_van_driver()]
	result.append_array(profiles)
	return result


func _van_driver() -> AIProfile:
	var driver: AIProfile = AIProfile.new()
	driver.display_name = VAN_NAME
	driver.color = VAN_COLOR
	driver.car = load(VAN)
	driver.cornering_usage = VAN_CORNERING
	driver.braking_usage = VAN_BRAKING
	driver.composure = 1.0
	return driver


func player_slot(_wanted: int) -> int:
	return 1


func setup(trackers: Array[LapTracker], player: LapTracker, track: Track) -> void:
	super(trackers, player, track)
	_track = track
	_van = trackers[0]
	_van.finished.connect(_end.unbind(1))
	_van.car.damage.intensity = VAN_INTENSITY
	_van.car.damage.wrecked.connect(_on_van_wrecked)
	CarMarker.mark(_van.car, VAN_COLOR, 1.4)
	player.lap_count = ENDLESS
	player.car.damage.intensity = PLAYER_INTENSITY
	player.car.damage.wrecked.connect(_on_wrecked.bind(player, REPAIR_DELAY))
	for tracker: LapTracker in trackers:
		if tracker == player or tracker == _van:
			continue
		_raiders.append(tracker)
		tracker.lap_count = ENDLESS
		tracker.car.damage.intensity = RAIDER_INTENSITY
		tracker.car.damage.wrecked.connect(_on_wrecked.bind(tracker, RAIDER_DELAY))
	_give_orders()


## Dit à chacun qui viser et qui épargner.
func _give_orders() -> void:
	_player.car.gadget.allies.append(_van.car)
	for raider: LapTracker in _raiders:
		(raider.car.controller as AIController).hunt(_van, WAITING_PACE)


func update(delta: float) -> void:
	for tracker: LapTracker in _timers.keys():
		_timers[tracker] -= delta
		if _timers[tracker] <= 0.0:
			_timers.erase(tracker)
			_bring_back(tracker)
	if not _is_warned and _van.car.damage.health() < LOW_HEALTH and not _is_over:
		_is_warned = true
		announced.emit(_warning())


func _warning() -> String:
	return "Le convoi ne tiendra plus longtemps !"


func has_pit_stops() -> bool:
	return false


func has_marshal() -> bool:
	return false


func has_grudges() -> bool:
	return false


## C'est le tour du fourgon qui compte.
func paced_tracker() -> LapTracker:
	return _van


func is_victory() -> bool:
	return _van.is_finished


func ranked() -> Array[LapTracker]:
	var allies: Array[LapTracker] = [_player, _van]
	return _raiders + allies if _is_over and not _van.is_finished else allies + _raiders


func is_player_threatened() -> bool:
	return _van.car.damage.health() < LOW_HEALTH


func live_text(tracker: LapTracker, _leader: LapTracker) -> String:
	if tracker.car.is_held and _timers.has(tracker):
		return "épave"
	if tracker == _van:
		return "%d %%" % ceili(_van.car.damage.health() * 100.0)
	if tracker == _player:
		return "%d épaves" % _wreck_count if _wreck_count > 1 else "%d épave" % _wreck_count
	return "%d m" % roundi(absf(_track.signed_distance(_van.offset, tracker.offset)))


func result_title(_place: int) -> String:
	return "Convoi arrivé !" if _van.is_finished else "Convoi détruit !"


func result_headers() -> PackedStringArray:
	return ["Rôle", "Solidité"]


func result_values(tracker: LapTracker) -> PackedStringArray:
	var role: String = "assaillant"
	if tracker == _player:
		role = "escorte"
	elif tracker == _van:
		role = "convoi"
	return [role, "%d %%" % ceili(tracker.car.damage.health() * 100.0)]


func _on_van_wrecked() -> void:
	if _is_over or _van.is_finished:
		return
	_van.is_out = true
	_van.car.break_down()
	_end()


func _end() -> void:
	if _is_over:
		return
	_is_over = true
	ended.emit()


func _on_wrecked(tracker: LapTracker, delay: float) -> void:
	if _timers.has(tracker):
		return
	_timers[tracker] = delay
	tracker.car.break_down()
	if tracker == _player:
		announced.emit("Voiture détruite !")
		return
	_wreck_count += 1
	announced.emit("%s hors d'usage" % tracker.car.driver_name)


func _bring_back(tracker: LapTracker) -> void:
	tracker.car.recover()
	if tracker == _player:
		respawn_needed.emit(tracker)
		return
	var offset: float = _track.clear_offset(_van.offset - RETURN_DISTANCE)
	tracker.car.wheel_loss.restore()
	tracker.car.place_at(_track.ground_transform(offset))
	tracker.resume_here()
