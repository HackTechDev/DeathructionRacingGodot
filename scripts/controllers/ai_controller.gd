class_name AIController
extends CarController
## Pilote automatique. N'agit que par les commandes, avec la même physique que le joueur.

## Marge entre le centre de la voiture et le bord de la route (m).
const EDGE_MARGIN: float = 1.5
const LOOK_AHEAD_BASE: float = 5.0
const LOOK_AHEAD_TIME: float = 0.42
## Compense la dérive des pneus avant.
const STEER_GAIN: float = 1.12
## Vitesse de changement de file (m/s).
const LANE_CHANGE_RATE: float = 3.5
## La même, pour se jeter sur une cible.
const ASSAULT_LANE_CHANGE_RATE: float = 9.0
## Décalage à partir duquel la voiture roule au rythme prudent du milieu de piste.
const OFF_LINE_DISTANCE: float = 5.0
## Débordement possible quand le pilote élargit par erreur (m) : jusqu'aux bordures.
const WIDE_MARGIN: float = 1.5
const STUCK_SPEED: float = 1.5
const STUCK_DELAY: float = 3.0
## Vitesse maximale sous drapeau jaune (m/s).
const YELLOW_SPEED: float = 23.0
## Rythme conservé une fois l'arrivée franchie.
const COOL_DOWN_PACE: float = 0.75
## Changement de file en entrant aux stands (m/s).
const PIT_LANE_CHANGE_RATE: float = 7.0
## L'allure est revue quand la météo change l'adhérence d'au moins autant.
const GRIP_CHANGE: float = 0.02
const WEATHER_INTERVAL: float = 1.0

## Drapeau jaune : le pilote ralentit.
var is_under_yellow: bool = false

var _tracker: LapTracker
var _track: Track
var _profile: AIProfile
var _traffic: Traffic
var _nerves: DriverNerves
## Vide si le pilote évite les contacts.
var _hunter: Hunter
var _prey: LapTracker
## Vide si le pilote ne s'arrête jamais aux stands.
var _pit: PitStrategy
var _pace: float = 1.0
var _racing_line: RacingLine
var _line_speeds: SpeedProfile
var _center_speeds: SpeedProfile
var _limit: float = 0.0
## Écart actuel par rapport à la trajectoire idéale, pour éviter les autres.
var _shift: float = 0.0
var _stuck_timer: float = 0.0
## Adhérence laissée par la météo et la route quand l'allure a été calculée.
var _known_grip: float = 1.0
## Au hasard : les pilotes ne refont pas tous leurs calculs au même tick.
var _weather_timer: float = randf() * WEATHER_INTERVAL


func setup(
		tracker: LapTracker, rivals: Array[LapTracker], track: Track, profile: AIProfile
) -> void:
	_tracker = tracker
	_track = track
	_profile = profile
	_traffic = Traffic.new(tracker, rivals, track)
	_nerves = DriverNerves.new(tracker, rivals, track, profile.composure)
	_limit = track.road_width * 0.5 - EDGE_MARGIN
	_racing_line = RacingLine.new(
			track.line, _limit, profile.line_amplitude,
			profile.line_offset + profile.lane * track.road_width * 0.5)
	_plan_speeds()


func _plan_speeds() -> void:
	var line: TrackLine = _track.line
	var specs: CarSpecs = _tracker.car.specs
	_known_grip = _grip_of(_tracker.car)
	_line_speeds = SpeedProfile.new(
			_racing_line.curvatures, line.spacing, specs, _profile, line.crests, _known_grip)
	_center_speeds = SpeedProfile.new(
			line.curvatures, line.spacing, specs, _profile, line.crests, _known_grip)


## Le pilote cherche désormais le contact.
func become_aggressive(rivals: Array[LapTracker]) -> void:
	_hunter = Hunter.new(_tracker, rivals, _track)


## Le pilote ne s'en prend qu'à une voiture.
func seek_revenge(target: LapTracker) -> void:
	_hunter = Hunter.new(_tracker, [target], _track)
	_hunter.grudge_target = target


## Un allié ne chasse jamais cette voiture.
func spare(friend: LapTracker) -> void:
	if _hunter:
		_hunter.spared = friend


## Mission donnée par les règles : ne jamais lâcher une voiture.
## `waiting_pace` : allure pour l'attendre, une fois devant elle.
func hunt(target: LapTracker, waiting_pace: float) -> void:
	seek_revenge(target)
	_hunter.waiting_pace = waiting_pace


## Le pilote peut s'arrêter à l'emplacement `box_index` des stands.
func allow_pit_stops(box_index: int, order: PitOrder) -> void:
	_pit = PitStrategy.new(_tracker, _track, box_index, order)


func update(car: Car, delta: float) -> void:
	_weather_timer -= delta
	if _weather_timer <= 0.0:
		_weather_timer = WEATHER_INTERVAL
		if absf(_grip_of(car) - _known_grip) > GRIP_CHANGE:
			_plan_speeds()
	var look_ahead: float = LOOK_AHEAD_BASE + maxf(car.forward_speed, 0.0) * LOOK_AHEAD_TIME
	var aim_offset: float = _tracker.offset + look_ahead
	var ideal: float = _racing_line.lateral_at(aim_offset)
	_traffic.ideal_speed = minf(_line_speeds.speed_at(_tracker.offset), _cruise_speed())
	var lateral: float = _traffic.choose_lateral(ideal, _limit)
	var change_rate: float = LANE_CHANGE_RATE
	_prey = _hunter.choose_prey(delta) if _hunter else null
	if _hunter:
		_pace = _hunter.pace(_prey)
	if _prey:
		lateral = clampf(_prey.lateral, -_limit, _limit)
		change_rate = ASSAULT_LANE_CHANGE_RATE
		_traffic.speed_limit = INF
	# Dans une course sans agression, le bélier ne sert pas.
	ram = car.ram.side_in_reach() if _hunter else 0
	_nerves.update(_line_speeds, delta)
	if _nerves.line_error != 0.0 and not _prey:
		var wide_limit: float = _limit + WIDE_MARGIN
		lateral = clampf(lateral + _nerves.line_error, -wide_limit, wide_limit)
	if is_under_yellow:
		_traffic.speed_limit = minf(_traffic.speed_limit, YELLOW_SPEED)
	if _pit:
		_pit.update()
		if _pit.is_stopping:
			lateral = _pit.lateral(_limit)
			change_rate = PIT_LANE_CHANGE_RATE
			_traffic.speed_limit = minf(_traffic.speed_limit, _pit.speed())
	_shift = move_toward(_shift, lateral - ideal, change_rate * delta)
	_steer_toward(car, _track.ground_transform(aim_offset, ideal + _shift).origin)
	_update_pedals(car, delta)
	_watch_if_stuck(car, delta)


## Poursuite : arc de cercle passant par la voiture et par le point visé.
func _steer_toward(car: Car, target: Vector3) -> void:
	var local: Vector3 = car.to_local(target)
	var curvature: float = 2.0 * local.x / maxf(local.x * local.x + local.z * local.z, 1.0)
	var angle: float = atan(car.specs.wheelbase * curvature) * STEER_GAIN
	if local.z < 0.0:
		angle = signf(local.x) * PI * 0.5
	steering = clampf(angle / car.specs.steer_limit(absf(car.forward_speed)), -1.0, 1.0)


func _update_pedals(car: Car, delta: float) -> void:
	var speed: float = car.forward_speed
	var target: float = _target_speed(_tracker.offset)
	var error: float = target - speed
	# Décélération prévue par le profil, pour freiner juste sans attendre d'être trop vite.
	var step: float = maxf(speed * 0.1, 0.5)
	var next: float = _target_speed(_tracker.offset + step)
	var planned: float = (target * target - next * next) / (2.0 * step)
	var full_braking: float = car.specs.brake_force / car.specs.mass
	var brake_wanted: float = -error * 0.35
	if planned > 1.0 and error < 1.0:
		brake_wanted += planned / full_braking
	brake = clampf(brake_wanted, 0.0, 1.0)
	# À l'arrêt, un frein maintenu engagerait la marche arrière.
	if speed < 2.0:
		brake = 0.0

	var throttle_wanted: float = clampf(error * 0.5, 0.0, _throttle_limit(car))
	if brake > 0.0:
		throttle_wanted = 0.0
	throttle = minf(throttle_wanted, move_toward(throttle, 1.0, _profile.throttle_rate * delta))


func _target_speed(offset: float) -> float:
	# Freiner trop tard revient à se croire un peu plus loin du virage.
	offset -= maxf(_tracker.car.forward_speed, 0.0) * _nerves.braking_delay
	var off_line: float = clampf(absf(_shift) / OFF_LINE_DISTANCE, 0.0, 1.0)
	var speed: float = lerpf(
			_line_speeds.speed_at(offset), _center_speeds.speed_at(offset), off_line)
	if _tracker.is_finished or _tracker.is_out:
		speed *= COOL_DOWN_PACE
	else:
		speed *= _pace * _nerves.pace * _tire_pace()
	return minf(minf(speed, _cruise_speed()), _traffic.speed_limit)


func _cruise_speed() -> float:
	return _profile.cruise_speed if _profile.cruise_speed > 0.0 else INF


## Des pneus usés tiennent moins bien : la vitesse suit la racine de l'adhérence.
func _tire_pace() -> float:
	return sqrt((1.0 - CarWheel.WORN_GRIP_LOSS * _tracker.car.tire_wear())
			* PitOrder.grip_of(_tracker.car.compound, _track.is_loose()))


## Part d'adhérence que laissent la météo et le revêtement.
func _grip_of(car: Car) -> float:
	return car.weather_grip() * _track.road_grip()


## Dose l'accélérateur : moins de gaz quand les pneus servent déjà à tourner.
func _throttle_limit(car: Car) -> float:
	if car.forward_speed < 5.0:
		return 1.0
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var lateral: float = absf(car.forward_speed * car.angular_velocity.dot(car.global_basis.y))
	var usage: float = minf(lateral / (car.specs.rear_grip * _grip_of(car) * gravity), 1.0)
	var slip: float = absf(atan2(car.linear_velocity.dot(car.global_basis.x), car.forward_speed))
	var stability: float = 1.0 - smoothstep(deg_to_rad(6.0), deg_to_rad(18.0), slip)
	return clampf(sqrt(1.0 - usage * usage) + 0.15, 0.0, 1.0) * stability


## Demande un replacement si la voiture est retournée, bloquée ou à contresens.
func _watch_if_stuck(car: Car, delta: float) -> void:
	var is_stuck: bool = car.linear_velocity.length() < STUCK_SPEED \
			or car.global_basis.y.y < 0.3 or _tracker.is_wrong_way
	_stuck_timer = _stuck_timer + delta if is_stuck else 0.0
	if _stuck_timer > STUCK_DELAY:
		_stuck_timer = 0.0
		_shift = 0.0
		respawn_requested.emit()
