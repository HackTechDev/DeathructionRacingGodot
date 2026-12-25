class_name CarDamage
extends Node
## État de la voiture, zone par zone, et ses effets sur la conduite. Enfant d'une voiture.

## Une zone a été touchée. `direction` : d'où vient le choc, dans le repère de la voiture.
signal damaged(amount: float, direction: Vector3)
## Même choc, pour l'aspect seul : une voiture solide peut perdre son blindage.
signal battered(strain: float, direction: Vector3)
signal repaired
## La voiture n'a plus de solidité.
signal wrecked
signal caught_fire
## Le feu s'éteint sans que tout soit réparé.
signal extinguished

enum Zone { FRONT, REAR, LEFT, RIGHT }

const DIRECTIONS: Array[Vector3] = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]
## Somme des dégâts de zone qui met la voiture hors d'usage.
const WRECK_TOTAL: float = 2.0
## Fragilité d'une berline ordinaire, référence des dégâts des balles.
const USUAL_FRAGILITY: float = 0.04
## Solidité sous laquelle la voiture prend feu.
const FIRE_HEALTH: float = 0.2
## Dégâts du feu par seconde, à intensité normale.
const FIRE_DAMAGE: float = 0.02
## Puissance perdue quand la zone du moteur est détruite.
const ENGINE_LOSS: float = 0.4
## Où que soient les dégâts, la voiture ralentit : puissance perdue et traînée ajoutée (tôle
## froissée, roues faussées) juste avant l'épave.
const WEAR_POWER_LOSS: float = 0.65
const WEAR_DRAG: float = 5.0
## Ce que pèse à elle seule une zone détruite : une zone rouge à l'écran doit se sentir au volant.
const WORST_ZONE_WEAR: float = 0.75
## Puissance gardée au pas, pour grimper jusqu'aux stands, et vitesses où ce secours s'efface (m/s).
const LIMP_POWER: float = 0.75
const LIMP_SPEEDS: Vector2 = Vector2(5.0, 14.0)

## Vitesse qu'une voiture abîmée ne tient plus : au bord de l'épave, puis ce qui s'y ajoute (m/s).
const CRIPPLED_SPEED: float = 15.0
const SPEED_MARGIN: float = 75.0

## Faux en arène : sans élan, plus personne ne pourrait percuter ni sauter.
var limits_speed: bool = true
## Multiplie les dégâts reçus. 0 = voiture indestructible.
var intensity: float = 1.0
## Dégâts par zone, de 0 (intacte) à 1 (détruite).
var levels: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]

var is_burning: bool = false

@onready var _car: Car = get_parent()
@onready var _engine_zone: Zone = Zone.REAR \
		if (_car.get_node(^"Body") as CarBody).engine_position.z < 0.0 else Zone.FRONT


func _ready() -> void:
	_car.impacted.connect(_on_impacted)
	_car.scraped.connect(_on_scraped)


## Le feu ronge la voiture jusqu'à sa destruction ou sa réparation.
func _physics_process(delta: float) -> void:
	if is_burning and health() > 0.0 and not _car.is_held:
		var engine: Vector3 = (_car.get_node("Body") as CarBody).engine_position
		_absorb(FIRE_DAMAGE * minf(intensity, 1.0) * delta, Vector3(0.0, 0.0, signf(engine.z)))
		_check_health(false)


## Solidité restante, de 1 à 0.
func health() -> float:
	var total: float = levels[0] + levels[1] + levels[2] + levels[3]
	return clampf(1.0 - total / WRECK_TOTAL, 0.0, 1.0)


## Répare une partie des dégâts. `share` : part de la solidité totale rendue.
func mend(share: float) -> void:
	var total: float = levels[0] + levels[1] + levels[2] + levels[3]
	if total <= share * WRECK_TOTAL:
		repair()
		return
	var kept: float = 1.0 - share * WRECK_TOTAL / total
	for zone: int in levels.size():
		levels[zone] *= kept
	if is_burning and health() > FIRE_HEALTH:
		is_burning = false
		extinguished.emit()


## Part au départ avec d'anciens dégâts, répartis sur toute la voiture.
func start_worn(health_left: float) -> void:
	levels.fill((1.0 - health_left) * WRECK_TOTAL / levels.size())


func repair() -> void:
	levels.fill(0.0)
	is_burning = false
	repaired.emit()


## Part de puissance restante : le choc compte surtout du côté du moteur.
func engine_factor(speed: float) -> float:
	var left: float = (1.0 - ENGINE_LOSS * levels[_engine_zone]) * (1.0 - WEAR_POWER_LOSS * _wear())
	return lerpf(maxf(left, LIMP_POWER), left,
			smoothstep(LIMP_SPEEDS.x, LIMP_SPEEDS.y, absf(speed)))


## Vitesse au-delà de laquelle la voiture abîmée est retenue (m/s). Ni l'aspiration ni une
## descente ne la font oublier.
func speed_limit() -> float:
	var wear: float = _wear()
	if wear <= 0.0 or not limits_speed:
		return INF
	return CRIPPLED_SPEED + SPEED_MARGIN * pow(1.0 - wear, 3.0)


## Usure ressentie, de 0 à 1 : celle de toute la voiture, ou de sa pire zone si elle pèse plus.
func _wear() -> float:
	var worst: float = maxf(maxf(levels[0], levels[1]), maxf(levels[2], levels[3]))
	return maxf(1.0 - health(), worst * WORST_ZONE_WEAR)


## Part du braquage restante.
func steering_factor() -> float:
	return 1.0 - 0.3 * maxf(levels[Zone.FRONT], maxf(levels[Zone.LEFT], levels[Zone.RIGHT]))


## Tirage de la direction vers le côté le plus abîmé (radians, positif à gauche).
func steering_pull() -> float:
	return deg_to_rad(1.2) * (levels[Zone.LEFT] - levels[Zone.RIGHT])


## Part d'appui restante : l'aileron est à l'arrière.
func downforce_factor() -> float:
	return 1.0 - 0.6 * levels[Zone.REAR]


func drag_factor() -> float:
	return 1.0 + 0.25 * levels[Zone.FRONT] + WEAR_DRAG * _wear()


func _on_impacted(velocity_change: Vector3) -> void:
	var specs: CarSpecs = _car.specs
	# La vitesse change à l'opposé du côté touché.
	var direction: Vector3 = -velocity_change.normalized()
	# Une portière plie bien avant un pare-chocs.
	var weakness: float = lerpf(1.0, specs.side_weakness, absf(direction.x))
	var excess: float = velocity_change.length() - specs.impact_tolerance / weakness
	var amount: float = excess * specs.fragility * weakness * intensity
	_apply(amount, direction, excess * specs.shedding * weakness)


func _on_scraped(distance: float, direction: Vector3) -> void:
	_apply(distance * _car.specs.scrape_fragility * intensity, direction)


## Reçoit des dégâts sans choc, déjà calculés. `strain` : voir `_apply`.
func receive(amount: float, direction: Vector3, strain: float = 0.0) -> void:
	_apply(amount, direction, strain)


## `strain` : effet sur l'aspect, s'il dépasse celui des dégâts.
func _apply(amount: float, direction: Vector3, strain: float = 0.0) -> void:
	if amount <= 0.0 or _car.perks.is_shielded():
		return
	var was_wrecked: bool = health() <= 0.0
	_absorb(amount, direction)
	damaged.emit(amount, direction)
	battered.emit(maxf(amount, strain), direction)
	_check_health(was_wrecked)


## Répartit des dégâts entre les zones.
func _absorb(amount: float, direction: Vector3) -> void:
	var overflow: float = 0.0
	for zone: int in levels.size():
		var exposure: float = maxf(direction.dot(DIRECTIONS[zone]), 0.0)
		var level: float = levels[zone] + amount * exposure * exposure
		levels[zone] = minf(level, 1.0)
		overflow += maxf(level - 1.0, 0.0)
	_spread(overflow)


func _check_health(was_wrecked: bool) -> void:
	if not is_burning and health() <= FIRE_HEALTH:
		is_burning = true
		caught_fire.emit()
	if not was_wrecked and health() <= 0.0:
		wrecked.emit()


## Une zone détruite n'absorbe plus rien : le reste du choc abîme les autres.
func _spread(overflow: float) -> void:
	for zone: int in levels.size():
		levels[zone] = minf(levels[zone] + overflow / (levels.size() - 1), 1.0)
