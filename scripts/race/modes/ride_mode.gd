class_name RideMode
extends RaceMode
## Balade : on roule pour le paysage, du couchant à la nuit. Ni classement, ni dégâts ; juste
## quelques voitures tranquilles à doubler.

## Voie de droite, en part de la demi-largeur de la route.
const LANE: float = 0.5
## Allure des autres voitures (m/s).
const SLOWEST: float = 12.5
const FASTEST: float = 15.5
## Allure du pilote automatique, à la fin (m/s).
const AUTOPILOT_SPEED: float = 19.0
## La première voiture à doubler, puis l'écart entre les suivantes (m).
const FIRST_GAP: float = 110.0
const GAPS: Vector2 = Vector2(110.0, 210.0)
## Laissée assez loin derrière, une voiture réapparaît hors de vue devant (m).
const LOST_DISTANCE: float = 260.0
const RETURN_DISTANCES: Vector2 = Vector2(700.0, 1000.0)
## Des voitures de tous les jours, aux couleurs d'été.
const CARS: PackedStringArray = ["puce", "cargo", "dune", "bison", "mistral"]
const COLORS: PackedColorArray = [
	Color(0.95, 0.82, 0.4), Color(0.55, 0.78, 0.8), Color(0.93, 0.9, 0.82), Color(0.85, 0.45, 0.35),
	Color(0.5, 0.66, 0.5),
]

var overtaken: int = 0

var _track: Track
## Voitures vues devant le joueur au dernier tick.
var _ahead: Dictionary[LapTracker, bool] = {}


func line_up(profiles: Array[AIProfile]) -> Array[AIProfile]:
	var result: Array[AIProfile] = []
	for i: int in profiles.size():
		var driver: AIProfile = _calm_driver(lerpf(SLOWEST, FASTEST, randf()))
		driver.display_name = "Promeneur %d" % (i + 1)
		driver.color = COLORS[i % COLORS.size()]
		driver.car = load("res://resources/cars/%s.tres" % CARS[i % CARS.size()])
		result.append(driver)
	return result


func autopilot() -> AIProfile:
	return _calm_driver(AUTOPILOT_SPEED)


## Reste sagement dans sa voie.
func _calm_driver(speed: float) -> AIProfile:
	var driver: AIProfile = AIProfile.new()
	driver.cruise_speed = speed
	driver.lane = -LANE
	driver.line_amplitude = 0.0
	driver.cornering_usage = 0.6
	driver.braking_usage = 0.5
	driver.composure = 1.0
	return driver


func player_slot(_wanted: int) -> int:
	return 0


func setup(trackers: Array[LapTracker], player: LapTracker, track: Track) -> void:
	super(trackers, player, track)
	_track = track
	var place: float = FIRST_GAP * track.traffic_spacing()
	for tracker: LapTracker in trackers:
		tracker.car.damage.intensity = 0.0
		tracker.car.set_tire_wear_rate(0.0)
		if tracker == player:
			_move(tracker, -track.grid_spacing)
			continue
		tracker.lap_count = ENDLESS
		# Sur un petit circuit, tout le monde doit tenir devant.
		_move(tracker, minf(place, track.line.length * 0.8))
		tracker.resume_here()
		_ahead[tracker] = true
		place += minf(randf_range(GAPS.x, GAPS.y) * track.traffic_spacing(), track.line.length * 0.8 / trackers.size())


func update(_delta: float) -> void:
	for tracker: LapTracker in _ahead:
		var gap: float = _track.signed_distance(_player.offset, tracker.offset)
		if _ahead[tracker] and gap < 0.0 and gap > -LOST_DISTANCE * 0.5:
			overtaken += 1
			_ahead[tracker] = false
		elif not _ahead[tracker] and gap < -minf(LOST_DISTANCE, _track.line.length * 0.3):
			_bring_ahead(tracker)


## Elle repart loin devant, comme si c'en était une autre.
func _bring_ahead(tracker: LapTracker) -> void:
	var distance: float = minf(
			randf_range(RETURN_DISTANCES.x, RETURN_DISTANCES.y) * _track.traffic_spacing(),
			_track.line.length * 0.4)
	var offset: float = _player.offset + distance
	for other: LapTracker in _trackers:
		if other != tracker and absf(_track.signed_distance(other.offset, offset)) < 15.0:
			return
	_move(tracker, offset)
	tracker.car.thrust(tracker.car.global_basis.z * SLOWEST)
	tracker.resume_here()
	_ahead[tracker] = true


func _move(tracker: LapTracker, offset: float) -> void:
	tracker.car.place_at(_track.ground_transform(
			_track.clear_offset(offset), -LANE * _track.road_width * 0.5))


func is_leisurely() -> bool:
	return true


func has_pit_stops() -> bool:
	return false


func has_open_pits() -> bool:
	return false


func has_fitted_tires() -> bool:
	return true


func has_marshal() -> bool:
	return false


func has_grudges() -> bool:
	return false


func is_victory() -> bool:
	return false


func ranked() -> Array[LapTracker]:
	return [_player]


func start_text() -> String:
	return "Bonne route !"


func live_text(_tracker: LapTracker, _leader: LapTracker) -> String:
	return ""


func result_title(_place: int) -> String:
	return "Belle balade !"


func result_headers() -> PackedStringArray:
	return ["Durée", "Voitures doublées"]


func result_values(tracker: LapTracker) -> PackedStringArray:
	return [TimeFormat.lap(tracker.total_time), str(overtaken)]
