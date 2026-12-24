class_name PursuitMode
extends RaceMode
## Poursuite : le joueur fuit la police pendant toute la course. Deux voitures le chassent,
## les autres tiennent des barrages et prennent la chasse une fois dépassées.

enum Duty { CHASE, BLOCK, WRECKED }

const POLICE_COLOR: Color = Color(0.93, 0.94, 0.96)
const CHASERS: int = 2
## Les policiers conduisent un peu mieux que les pilotes ordinaires.
const SKILL: float = 0.05
## Allure d'un policier devant sa cible, pour l'attendre.
const WAITING_PACE: float = 0.55
## Arrêté : presque immobile, un policier tout près, pendant ce temps (m/s, m et s).
const ARREST_SPEED: float = 3.5
const ARREST_RANGE: float = 10.0
const ARREST_TIME: float = 3.0
## Pas d'arrestation pendant le départ (s).
const START_GRACE: float = 6.0
## Un policier semé à cette distance rejoint un barrage plus loin devant (m).
const LOST_DISTANCE: float = 230.0
const BLOCK_DISTANCE: float = 300.0
## Barrages du départ, en part du tour.
const FIRST_BLOCKS: Vector2 = Vector2(0.3, 0.85)
const PASSED_DISTANCE: float = 6.0
const REPAIR_DELAY: float = 9.0
## Un barrage demande une portion presque droite (1/m).
const BLOCK_CURVATURE: float = 0.008
const PLAYER_INTENSITY: float = 0.55
const POLICE_INTENSITY: float = 2.2
const BARRIER: String = "res://scenes/props/barriere.tscn"
const MAX_BARRIERS: int = 12

var _track: Track
var _police: Array[LapTracker] = []
var _duties: Dictionary[LapTracker, Duty] = {}
var _repair_timers: Dictionary[LapTracker, float] = {}
var _barriers: Array[Breakable] = []
var _elapsed: float = 0.0
var _arrest_timer: float = 0.0
var _wreck_count: int = 0


func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	var result: Array[AIProfile] = []
	for profile: AIProfile in profiles:
		result.append(profile.adjusted(SKILL))
	return result


## Le joueur part devant.
func player_slot(_wanted: int) -> int:
	return 0


func livery_for(_profile: AIProfile) -> CarLivery:
	var livery: CarLivery = CarLivery.new()
	livery.color = POLICE_COLOR
	livery.stripe = CarLivery.Stripe.CENTER
	livery.stripe_tint = 1
	livery.rim_tint = 1
	return livery


func setup(trackers: Array[LapTracker], player: LapTracker, track: Track) -> void:
	super(trackers, player, track)
	_track = track
	player.car.damage.intensity = PLAYER_INTENSITY
	player.car.damage.wrecked.connect(_arrest.bind("Voiture détruite"))
	for tracker: LapTracker in trackers:
		if tracker == player:
			continue
		_police.append(tracker)
		tracker.lap_count = ENDLESS
		tracker.car.damage.intensity = POLICE_INTENSITY
		tracker.car.damage.wrecked.connect(_on_police_wrecked.bind(tracker))
		tracker.car.add_child(PoliceLights.new())
		tracker.car.gadget.allies.append_array(trackers.filter(
				func(other: LapTracker) -> bool: return other != player).map(
				func(other: LapTracker) -> Car: return other.car))
		(tracker.car.controller as AIController).hunt(player, WAITING_PACE)
		_duties[tracker] = Duty.CHASE
	var blocks: int = _police.size() - CHASERS
	for i: int in maxi(blocks, 0):
		_set_block(_police[CHASERS + i], track.line.length * lerpf(
				FIRST_BLOCKS.x, FIRST_BLOCKS.y, float(i) / maxi(blocks - 1, 1)))


## La course vient de libérer toutes les voitures : les barrages, eux, attendent.
func start() -> void:
	for tracker: LapTracker in _police:
		tracker.car.is_held = _duties[tracker] == Duty.BLOCK


func update(delta: float) -> void:
	_elapsed += delta
	for tracker: LapTracker in _police:
		var ahead: float = _track.signed_distance(_player.offset, tracker.offset)
		match _duties[tracker]:
			Duty.BLOCK:
				if ahead < -PASSED_DISTANCE and ahead > -LOST_DISTANCE:
					_duties[tracker] = Duty.CHASE
					tracker.car.is_held = false
			Duty.CHASE:
				if ahead < -LOST_DISTANCE and not _player.is_finished:
					_set_block(tracker, _player.offset + BLOCK_DISTANCE)
					announced.emit("Semé ! Barrage droit devant")
			Duty.WRECKED:
				_repair_timers[tracker] -= delta
				if _repair_timers[tracker] <= 0.0:
					tracker.car.recover()
					_set_block(tracker, _player.offset + BLOCK_DISTANCE)
					announced.emit("Renforts : barrage droit devant")
	_watch_arrest(delta)


func has_pit_stops() -> bool:
	return false


func has_marshal() -> bool:
	return false


func has_grudges() -> bool:
	return false


func is_victory() -> bool:
	return _player.is_finished


## Le joueur est premier, sauf s'il est arrêté.
func ranked() -> Array[LapTracker]:
	var result: Array[LapTracker] = _police.duplicate()
	result.sort_custom(func(a: LapTracker, b: LapTracker) -> bool:
		return _gap_to(a) < _gap_to(b))
	if _player.is_out:
		result.append(_player)
	else:
		result.push_front(_player)
	return result


func is_player_threatened() -> bool:
	return _arrest_timer > 0.0


func live_text(tracker: LapTracker, _leader: LapTracker) -> String:
	if tracker == _player:
		return "%d épaves" % _wreck_count if _wreck_count > 1 else "%d épave" % _wreck_count
	return _duty_text(tracker)


func result_title(_place: int) -> String:
	return "Évadé !" if _player.is_finished else "Arrêté !"


func result_headers() -> PackedStringArray:
	return ["État", "Tours"]


func result_values(tracker: LapTracker) -> PackedStringArray:
	if tracker == _player:
		return ["en fuite" if _player.is_finished else "au poste",
				"%d / %d" % [_player.lap_times.size(), _player.lap_count]]
	return [_duty_text(tracker), "-"]


func duty_of(tracker: LapTracker) -> Duty:
	return _duties[tracker]


func _duty_text(tracker: LapTracker) -> String:
	match _duties[tracker]:
		Duty.BLOCK:
			return "barrage"
		Duty.WRECKED:
			return "épave"
	return "%d m" % roundi(_gap_to(tracker))


func _gap_to(tracker: LapTracker) -> float:
	return absf(_track.signed_distance(_player.offset, tracker.offset))


func _watch_arrest(delta: float) -> void:
	if _player.is_finished or _player.is_out:
		return
	var is_cornered: bool = false
	if _elapsed > START_GRACE and _player.car.linear_velocity.length() < ARREST_SPEED:
		for tracker: LapTracker in _police:
			is_cornered = is_cornered or (_duties[tracker] != Duty.WRECKED and _player.car \
					.global_position.distance_to(tracker.car.global_position) < ARREST_RANGE)
	if not is_cornered:
		_arrest_timer = 0.0
		return
	if _arrest_timer == 0.0:
		announced.emit("Repartez, ou vous êtes arrêté !")
	_arrest_timer += delta
	if _arrest_timer >= ARREST_TIME:
		_arrest("Vous êtes arrêté !")


func _arrest(text: String) -> void:
	if _player.is_finished or _player.is_out:
		return
	_player.is_out = true
	_player.car.is_held = true
	announced.emit(text)
	ended.emit()


func _on_police_wrecked(tracker: LapTracker) -> void:
	if _duties[tracker] == Duty.WRECKED:
		return
	_duties[tracker] = Duty.WRECKED
	_repair_timers[tracker] = REPAIR_DELAY
	_wreck_count += 1
	tracker.car.break_down()
	announced.emit("Voiture de police hors d'usage !")


## Gare un policier en travers de la moitié de la route ; une barrière ferme un peu l'autre.
func _set_block(tracker: LapTracker, wanted: float) -> void:
	var offset: float = _straight_near(wanted)
	var side: float = 1.0 if randf() < 0.5 else -1.0
	var place: Transform3D = _track.ground_transform(offset, side * _track.road_width * 0.22)
	_duties[tracker] = Duty.BLOCK
	tracker.car.wheel_loss.restore()
	tracker.car.place_at(place * Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3.ZERO))
	tracker.car.is_held = true
	tracker.resume_here()
	var barrier: Breakable = (load(BARRIER) as PackedScene).instantiate()
	barrier.reset_delay = 0.0
	barrier.transform = _track.global_transform.affine_inverse() \
			* _track.ground_transform(offset, side * _track.road_width * 0.22 - side * 4.4)
	_track.add_child.call_deferred(barrier)
	_barriers.append(barrier)
	if _barriers.size() > MAX_BARRIERS:
		(_barriers.pop_front() as Breakable).queue_free()


## Première portion droite, hors d'un croisement et assez loin des autres barrages.
func _straight_near(wanted: float) -> float:
	for step: int in 30:
		var offset: float = wanted + step * 8.0
		var is_free: bool = _track.clear_offset(offset) == offset \
				and absf(_track.line.curvature_at(offset)) < BLOCK_CURVATURE
		for tracker: LapTracker in _police:
			is_free = is_free and (_duties.get(tracker) != Duty.BLOCK
					or absf(_track.signed_distance(tracker.offset, offset)) > 30.0)
		if is_free:
			return offset
	return wanted
