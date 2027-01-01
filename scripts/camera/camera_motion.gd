class_name CameraMotion
extends RefCounted
## Mouvements ajoutés à la caméra de poursuite : elle suit la glisse, regarde vers la sortie
## du virage, se penche, prend de la hauteur dans les sauts et accuse les chocs.
##
## Ne fait que calculer : ChaseCamera applique le résultat.

enum Level { NONE, LIGHT, FULL }

const NAMES: PackedStringArray = ["Non", "Légère", "Forte"]
const STRENGTHS: PackedFloat32Array = [0.0, 0.6, 1.0]

## Vitesses où les mouvements de virage commencent, puis sont complets (m/s).
const TURN_SPEEDS: Vector2 = Vector2(5.0, 14.0)
## Part de l'angle de glisse suivie par la caméra, et son maximum (rad).
const SLIDE_SHARE: float = 0.85
const MAX_SLIDE: float = 0.5
## Au-delà, la voiture part en tête-à-queue : la caméra cesse de suivre la glisse (rad).
const SPIN_ANGLES: Vector2 = Vector2(1.2, 2.0)
## Regard vers la sortie du virage : avance sur la rotation (s), et maximum (rad).
const LOOK_TIME: float = 0.22
const MAX_LOOK: float = 0.28
## Inclinaison dans un virage pris à `FULL_TURN` d'accélération latérale (rad, m/s²).
const MAX_ROLL: float = 0.055
const FULL_TURN: float = 12.0
const TURN_RESPONSE: float = 3.5

## Temps en l'air à partir duquel c'est un saut, et non une bosse (s).
const JUMP_TIME: float = 0.15
## Hauteur (m) et recul (part de la distance) gagnés pendant un saut.
const JUMP_LIFT: float = 0.9
const JUMP_RETREAT: float = 0.2
const JUMP_RESPONSE: float = 2.5
## Enfoncement à la réception (m), atteint à cette vitesse de chute (m/s).
const MAX_DIP: float = 0.45
const FULL_FALL: float = 9.0
const DIP_RESPONSE: float = 5.0

## Chocs qui commencent à secouer, puis secouent à fond (m/s).
const SHOCKS: Vector2 = Vector2(1.5, 12.0)
## Secousse d'un choc : durée (s), déplacement (m) et rotation (rad).
const SHOCK_TIME: float = 0.55
const SHOCK_SHIFT: float = 0.16
const SHOCK_ROLL: float = 0.035

static var level: Level = Level.LIGHT

## Angle ajouté au cap de la caméra, puis à son seul regard (rad, positif vers la gauche).
var slide: float = 0.0
var look: float = 0.0
## Inclinaison dans le virage (rad).
var roll: float = 0.0
## Part du saut déjà prise en compte, de 0 à 1.
var jump: float = 0.0
## Enfoncement restant après une réception (m).
var dip: float = 0.0
## Force de la secousse en cours, de 0 à 1.
var shock: float = 0.0

var _air_time: float = 0.0
var _fall_speed: float = 0.0
var _time: float = 0.0


static func restore(value: int) -> void:
	level = clampi(value, 0, Level.size() - 1) as Level


## Force des mouvements, selon l'option et le style de conduite.
static func strength() -> float:
	return STRENGTHS[level] * DrivingStyle.current.camera_motion


func reset() -> void:
	slide = 0.0
	look = 0.0
	roll = 0.0
	jump = 0.0
	dip = 0.0
	shock = 0.0
	_air_time = 0.0
	_fall_speed = 0.0


func follow(car: Car, delta: float) -> void:
	var velocity: Vector3 = car.linear_velocity
	var forward: Vector3 = car.global_basis.z
	var slip: float = 0.0
	# Dans un looping, ou sur le toit, la glisse n'a plus de sens.
	var is_upright: bool = car.global_basis.y.y > 0.5
	if is_upright:
		slip = Vector2(velocity.z, velocity.x).angle_to(Vector2(forward.z, forward.x)) * -1.0
	var is_airborne: bool = not car.wheels.any(
			func(wheel: CarWheel) -> bool: return wheel.is_in_contact())
	advance(slip, car.angular_velocity.y if is_upright else 0.0,
			Vector2(velocity.x, velocity.z).length(), is_airborne, -velocity.y, delta)


## `slip` : angle entre l'avant de la voiture et sa route (rad). `turn_rate` : rotation
## (rad/s), toutes deux positives vers la gauche. `fall_speed` : vers le bas (m/s).
func advance(
		slip: float, turn_rate: float, speed: float, is_airborne: bool, fall_speed: float,
		delta: float
) -> void:
	_time += delta
	var share: float = smoothstep(TURN_SPEEDS.x, TURN_SPEEDS.y, speed)
	# En l'air, la voiture peut tourner sur elle-même : la caméra garde son axe.
	if is_airborne:
		share = 0.0
	var spin: float = 1.0 - smoothstep(SPIN_ANGLES.x, SPIN_ANGLES.y, absf(slip))
	var turn: float = 1.0 - exp(-TURN_RESPONSE * delta)
	slide = lerpf(slide, clampf(slip * SLIDE_SHARE, -MAX_SLIDE, MAX_SLIDE) * share * spin, turn)
	look = lerpf(look, clampf(turn_rate * LOOK_TIME, -MAX_LOOK, MAX_LOOK) * share * spin, turn)
	roll = lerpf(roll, clampf(turn_rate * speed / FULL_TURN, -1.0, 1.0) * MAX_ROLL * share * spin,
			turn)
	dip *= exp(-DIP_RESPONSE * delta)
	shock = maxf(shock - delta / SHOCK_TIME, 0.0)
	if is_airborne:
		_air_time += delta
		_fall_speed = fall_speed
	else:
		if _air_time > JUMP_TIME:
			dip = maxf(dip, clampf(_fall_speed / FULL_FALL, 0.0, 1.0) * MAX_DIP)
		_air_time = 0.0
	jump = lerpf(jump, float(_air_time > JUMP_TIME), 1.0 - exp(-JUMP_RESPONSE * delta))


## À relier au signal `impacted` de la voiture. Un frottement prolongé ne s'accumule pas.
func hit(velocity_change: Vector3) -> void:
	shock = maxf(shock, smoothstep(SHOCKS.x, SHOCKS.y, velocity_change.length()))


## Recul de la caméra (part de sa distance).
func retreat() -> float:
	return jump * JUMP_RETREAT


## Déplacement de la caméra, dans son repère (m).
func shift() -> Vector3:
	return Vector3.UP * (jump * JUMP_LIFT - dip) + Vector3(
			sin(_time * 71.0) + sin(_time * 113.0) * 0.5,
			sin(_time * 83.0) + sin(_time * 97.0) * 0.5, 0.0) * shock * shock * SHOCK_SHIFT


## Inclinaison totale, virage et secousse (rad).
func tilt() -> float:
	return roll + sin(_time * 61.0) * shock * shock * SHOCK_ROLL
