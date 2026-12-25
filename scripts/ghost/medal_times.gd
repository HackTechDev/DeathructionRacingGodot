class_name MedalTimes
extends RefCounted
## Temps à battre pour l'or, l'argent et le bronze, calculés pour un circuit et une voiture,
## avec le tour fantôme correspondant.

enum Medal { GOLD, SILVER, BRONZE }

const NAMES: PackedStringArray = ["or", "argent", "bronze"]
const COLORS: Array[Color] = [
	Color(1.0, 0.8, 0.2), Color(0.8, 0.85, 0.9), Color(0.85, 0.5, 0.25)]
## Part de l'adhérence qu'un pilote exploite pour chaque médaille, et marge sur le temps.
const USAGES: Array[float] = [0.93, 0.85, 0.76]
const MARGINS: Array[float] = [1.055, 1.085, 1.12]
const EDGE_MARGIN: float = 1.5
const SAMPLE_INTERVAL: float = 0.1
## Le moteur ne passe jamais toute sa force au sol.
## Vitesse au passage de la ligne, départ arrêté (m/s).
const CLIMB_START_SPEED: float = 8.0
const ENGINE_USE: float = 0.85

var times: PackedFloat32Array = []

var _line: TrackLine
var _racing_line: RacingLine
var _specs: CarSpecs
var _grip: float
## Vitesses de passage pour chaque médaille.
var _speeds: Array[PackedFloat32Array] = []


## `half_road` : demi-largeur de la route (m). `road_grip` : adhérence du revêtement. Les réglages de l'atelier sont ignorés.
func _init(line: TrackLine, half_road: float, specs: CarSpecs, road_grip: float = 1.0) -> void:
	_line = line
	_grip = CarWheel.weather_grip() * road_grip
	_specs = specs.model if specs.model else specs
	_racing_line = RacingLine.new(line, half_road - EDGE_MARGIN, 0.9, 0.0)
	for medal: int in Medal.size():
		_speeds.append(_measure_speeds(USAGES[medal]))
		var time: float = 0.0
		for i: int in _last_index():
			time += line.spacing / _mean_speed(medal, i)
		times.append(time * MARGINS[medal])


## Médaille obtenue avec ce temps, -1 si aucune.
func medal_for(lap_time: float) -> int:
	for medal: int in Medal.size():
		if lap_time <= times[medal]:
			return medal
	return -1


## Prochaine médaille à décrocher, -1 si l'or est déjà gagné.
func next_medal(lap_time: float) -> int:
	var won: int = medal_for(lap_time)
	return Medal.BRONZE if won < 0 else won - 1


func text() -> String:
	return "Or %s   Argent %s   Bronze %s" % [TimeFormat.lap(times[0]),
			TimeFormat.lap(times[1]), TimeFormat.lap(times[2])]


## Tour au rythme de la médaille, à montrer comme un fantôme.
func recording(medal: int, track: Track) -> LapRecording:
	var result: LapRecording = LapRecording.new()
	var time: float = 0.0
	var next_sample: float = 0.0
	for i: int in _last_index() + 1:
		var offset: float = i * _line.spacing
		if time >= next_sample or i == _last_index():
			next_sample = time + SAMPLE_INTERVAL
			result.add(time, offset, _pose(track, offset))
		time += _line.spacing / _mean_speed(medal, i) * MARGINS[medal]
	result.lap_time = times[medal]
	return result


## Tronçons parcourus jusqu'à l'arrivée.
func _last_index() -> int:
	return roundi(_line.finish() / _line.spacing)


## Voiture posée sur la trajectoire, nez dans le sens de la marche.
func _pose(track: Track, offset: float) -> Transform3D:
	var here: Transform3D = track.ground_transform(offset, _racing_line.lateral_at(offset))
	var ahead: Vector3 = track.ground_transform(
			offset + 1.0, _racing_line.lateral_at(offset + 1.0)).origin
	var up: Vector3 = here.basis.y
	var forward: Vector3 = here.origin.direction_to(ahead)
	return Transform3D(Basis(up.cross(forward).normalized(), up, forward).orthonormalized(),
			here.origin + up * _specs.center_of_mass_height)


func _mean_speed(medal: int, index: int) -> float:
	var speeds: PackedFloat32Array = _speeds[medal]
	return maxf((speeds[index % speeds.size()] + speeds[(index + 1) % speeds.size()]) * 0.5, 3.0)


## Limites du virage et du freinage, puis celles du moteur, sur deux tours lancés.
func _measure_speeds(usage: float) -> PackedFloat32Array:
	var profile: AIProfile = AIProfile.new()
	profile.cornering_usage = usage
	profile.braking_usage = usage * 0.9
	var limits: SpeedProfile = SpeedProfile.new(
			_racing_line.curvatures, _line.spacing, _specs, profile, _line.crests, _grip)
	var speeds: PackedFloat32Array = []
	speeds.resize(_line.count)
	# En côte, on part arrêté, quelques mètres avant la ligne.
	var is_climb: bool = _line.course > 0.0
	var speed: float = CLIMB_START_SPEED if is_climb else 15.0
	for i: int in _line.count * (1 if is_climb else 2):
		var index: int = i % _line.count
		speed = minf(speed, limits.speed_at(index * _line.spacing))
		speeds[index] = speed
		var gain: float = _acceleration(speed, usage) - _line.tangents[index].y * 9.8
		speed = sqrt(maxf(speed * speed + 2.0 * gain * _line.spacing, 9.0))
	return speeds


## Poussée du meilleur rapport, limitée par les roues motrices, moins la traînée (m/s²).
func _acceleration(speed: float, usage: float) -> float:
	var force: float = 0.0
	for ratio: float in _specs.gear_ratios:
		var total: float = ratio * _specs.final_drive
		var rpm: float = speed / _specs.wheel_radius / Drivetrain.RPM_TO_RAD * total
		if rpm < _specs.max_rpm:
			force = maxf(force, _specs.torque_at(maxf(rpm, _specs.launch_rpm)) * total
					* _specs.efficiency / _specs.wheel_radius)
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var driven_share: float = 1.0 if _specs.front_drive_ratio > 0.0 \
			and _specs.front_drive_ratio < 1.0 else 0.55
	var traction: float = _specs.rear_grip * _grip * usage \
			* driven_share * _specs.mass * gravity
	force = minf(force * ENGINE_USE, traction)
	return (force - _specs.drag_coefficient * speed * speed) / _specs.mass \
			- _specs.rolling_resistance * gravity
