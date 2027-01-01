class_name SparkSpray
extends Node3D
## Étincelles de la tôle : un jet continu tant qu'elle racle, et une gerbe à chaque choc.
## Elles partent avec l'élan de la voiture.

## Variation de vitesse en un pas de physique, du choc le plus faible au plus fort (m/s).
## Un mur pris de biais à 80 km/h donne 3,6.
const IMPACTS: Vector2 = Vector2(1.0, 5.0)
## Temps entre deux gerbes (s) : relancer la gerbe efface la précédente.
const BURST_GAP: float = 0.25
## Part de l'élan de la voiture gardée par les étincelles.
const CARRY: float = 0.6
## Vitesse propre des étincelles : vers le haut, puis à l'opposé de l'obstacle (m/s).
const KICK: float = 4.5
const REBOUND: float = 5.0
const MARGIN: float = 2.0

var _jet_timer: float = 0.0
var _burst_timer: float = 0.0

@onready var _jet: GPUParticles3D = $Jet
@onready var _burst: GPUParticles3D = $Burst


func _ready() -> void:
	# Copie : la direction dépend de chaque voiture.
	for spray: GPUParticles3D in [_jet, _burst] as Array[GPUParticles3D]:
		spray.process_material = spray.process_material.duplicate()
	add_to_group(ParticleLook.GROUP)
	apply_particles()


func apply_particles() -> void:
	visible = ParticleLook.look == ParticleLook.Look.RICH
	_jet.amount = ParticleLook.spark_amount
	_burst.amount = ParticleLook.spark_amount


func _physics_process(delta: float) -> void:
	_burst_timer -= delta
	_jet_timer -= delta
	_jet.emitting = _jet_timer > 0.0 and visible


## `motion` : vitesse de la voiture (m/s). `away` : direction opposée à l'obstacle.
## `duration` en secondes.
func scrape(place: Vector3, motion: Vector3, away: Vector3, duration: float) -> void:
	if _jet_timer <= 0.0:
		_jet.global_position = place
		_jet.reset_physics_interpolation()
	_jet_timer = duration
	_jet.global_position = place
	_aim(_jet, motion, away)


## `change` : variation de vitesse du choc (m/s).
func hit(place: Vector3, motion: Vector3, away: Vector3, change: float) -> void:
	if not visible or _burst_timer > 0.0 or change < IMPACTS.x:
		return
	_burst_timer = BURST_GAP
	_burst.global_position = place
	_burst.reset_physics_interpolation()
	_burst.amount_ratio = clampf(inverse_lerp(IMPACTS.x, IMPACTS.y, change), 0.35, 1.0)
	_aim(_burst, motion, away)
	_burst.restart()


func _aim(spray: GPUParticles3D, motion: Vector3, away: Vector3) -> void:
	var throw: Vector3 = motion * CARRY + Vector3.UP * KICK + away * REBOUND
	var process: ParticleProcessMaterial = spray.process_material
	process.direction = throw.normalized()
	# Plus la voiture va vite, plus la gerbe s'étire au lieu de s'ouvrir.
	process.spread = rad_to_deg(atan2(KICK * 1.5, throw.length()))
	process.initial_velocity_min = throw.length() * 0.5
	process.initial_velocity_max = throw.length() * 1.2
	var reach: Vector3 = throw * 1.2 * spray.lifetime
	var fall: Vector3 = process.gravity * 0.5 * spray.lifetime * spray.lifetime
	spray.visibility_aabb = AABB().expand(reach).expand(fall).grow(MARGIN + KICK * spray.lifetime)
