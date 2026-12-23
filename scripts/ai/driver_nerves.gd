class_name DriverNerves
extends RefCounted
## Fautes de pilotage. Une voiture qui talonne le pilote fait monter la pression, et à
## l'approche de chaque virage, il risque d'autant plus de se tromper.

enum Mistake { NONE, LATE_BRAKING, WIDE_LINE, HESITATION }

## Écart derrière soi où la pression est maximale, puis nulle (m).
const FULL_PRESSURE_GAP: float = 7.0
const NO_PRESSURE_GAP: float = 22.0
## Une voiture à côté met aussi la pression, jusqu'à cette avance (m).
const BESIDE_GAP: float = 5.0
## Temps pour s'énerver ou se calmer complètement (s).
const PRESSURE_DELAY: float = 4.0

## Risque de faute par virage pour un sang-froid nul, sans puis avec pression.
const CALM_RISK: float = 0.06
const PRESSED_RISK: float = 0.65

## Un virage s'annonce quand la vitesse visée dans ce délai chute de cette part.
const CORNER_NOTICE: float = 1.5
const CORNER_DROP: float = 0.88
const MAX_DURATION: float = 4.0

## Ampleur minimale et maximale de chaque faute.
const BRAKING_DELAYS: Vector2 = Vector2(0.12, 0.32)
const WIDE_SHIFTS: Vector2 = Vector2(1.5, 3.5)
const HESITATION_PACES: Vector2 = Vector2(0.86, 0.94)

## Pression ressentie, de 0 à 1.
var pressure: float = 0.0
var mistake: Mistake = Mistake.NONE
## Retard au freinage (s).
var braking_delay: float = 0.0
## Écart involontaire vers l'extérieur du virage (m), positif à gauche.
var line_error: float = 0.0
## Facteur sur la vitesse visée.
var pace: float = 1.0

var _me: LapTracker
var _all: Array[LapTracker]
var _track: Track
var _composure: float
var _is_corner_judged: bool = false
var _timer: float = 0.0


## `all` est partagé avec la course : il peut se remplir après cet appel.
func _init(me: LapTracker, all: Array[LapTracker], track: Track, composure: float) -> void:
	_me = me
	_all = all
	_track = track
	_composure = composure


## `speeds` : vitesses idéales du pilote le long de la piste.
func update(speeds: SpeedProfile, delta: float) -> void:
	pressure = move_toward(pressure, _felt_pressure(), delta / PRESSURE_DELAY)
	var ahead: float = _me.offset + maxf(_me.car.forward_speed, 0.0) * CORNER_NOTICE
	var is_corner_near: bool = \
			speeds.speed_at(ahead) < speeds.speed_at(_me.offset) * CORNER_DROP
	if is_corner_near and not _is_corner_judged:
		_judge_corner(ahead)
	# Un seul tirage par virage : le suivant attend la réaccélération.
	_is_corner_judged = is_corner_near
	_timer -= delta
	if mistake != Mistake.NONE and _timer <= 0.0:
		_recover()


func risk() -> float:
	return lerpf(CALM_RISK, PRESSED_RISK, pressure) * (1.0 - _composure)


func _judge_corner(corner_offset: float) -> void:
	if mistake != Mistake.NONE or randf() >= risk():
		return
	_timer = MAX_DURATION
	match randi_range(0, 2):
		0:
			mistake = Mistake.LATE_BRAKING
			braking_delay = randf_range(BRAKING_DELAYS.x, BRAKING_DELAYS.y)
		1:
			mistake = Mistake.WIDE_LINE
			line_error = _outer_side(corner_offset) * randf_range(WIDE_SHIFTS.x, WIDE_SHIFTS.y)
		2:
			mistake = Mistake.HESITATION
			pace = randf_range(HESITATION_PACES.x, HESITATION_PACES.y)


func _recover() -> void:
	mistake = Mistake.NONE
	braking_delay = 0.0
	line_error = 0.0
	pace = 1.0


func _felt_pressure() -> float:
	var result: float = 0.0
	for other: LapTracker in _all:
		if other == _me or other.is_out or other.is_finished or other.car.is_held:
			continue
		var behind: float = _track.signed_distance(other.offset, _me.offset)
		if behind > -BESIDE_GAP:
			result = maxf(result, 1.0 - smoothstep(FULL_PRESSURE_GAP, NO_PRESSURE_GAP, behind))
	return result


## 1 si l'extérieur du virage est à gauche, -1 s'il est à droite.
func _outer_side(offset: float) -> float:
	var turn: Vector3 = _track.line.direction_at(offset + 10.0) - _track.line.direction_at(offset)
	return -1.0 if turn.dot(_track.line.left_at(offset)) > 0.0 else 1.0
