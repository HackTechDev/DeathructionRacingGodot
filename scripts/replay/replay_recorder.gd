class_name ReplayRecorder
extends RefCounted
## Filme toutes les voitures d'une partie et en retient les moments forts.

## Un échantillon tous les 4 ticks physiques : 30 par seconde.
const TICKS_PER_SAMPLE: int = 4
const MAX_HIGHLIGHTS: int = 4
## Deux moments plus proches n'en font qu'un (s).
const MERGE_TIME: float = 4.0
## Choc minimal digne d'être revu (m/s).
const BIG_IMPACT: float = 6.0
const WRECK_SCORE: float = 100.0
const FINISH_SCORE: float = 70.0
const SLAM_SCORE: float = 85.0
const IMPACT_SCORE: float = 4.0
## Par point marqué : une cascade à 1 000 points vaut une voiture détruite.
const STUNT_SCORE: float = 0.1
const MAX_STUNTS: int = 6
## Les moments du joueur l'intéressent davantage.
const PLAYER_BONUS: float = 1.4

var recordings: Array[CarRecording] = []
var props: PropsRecording = PropsRecording.new()
## Durée d'un échantillon (s).
var step: float = float(TICKS_PER_SAMPLE) / Engine.physics_ticks_per_second

var _player: Car
var _count: int = 0
var _tick: int = 0
var _is_stopped: bool = false
var _moments: Array[Highlight] = []


func _init(player: Car) -> void:
	_player = player


func watch(car: Car) -> void:
	recordings.append(CarRecording.new(car, _count))
	car.impacted.connect(_on_impacted.bind(car))
	car.damage.wrecked.connect(_on_wrecked.bind(car))


func watch_props(tree: SceneTree) -> void:
	for prop: Node in tree.get_nodes_in_group(Breakable.GROUP):
		props.watch(prop as Breakable, sample_count)


## À appeler à chaque tick physique, une fois la partie lancée.
func update() -> void:
	if _is_stopped:
		return
	_tick += 1
	if _tick % TICKS_PER_SAMPLE != 0:
		return
	for recording: CarRecording in recordings:
		recording.record(step)
	_count += 1


func stop() -> void:
	_is_stopped = true


func sample_count() -> int:
	return _count


## Arrivée du joueur.
func mark_finish() -> void:
	_add(_player, "Votre arrivée", FINISH_SCORE)


## Voiture envoyée contre un mur. Compte pour le joueur s'il a poussé.
func mark_slam(attacker: Car, victim: Car) -> void:
	_add(victim, "Écrasé contre le mur : %s" % victim.driver_name,
			SLAM_SCORE * (PLAYER_BONUS if attacker == _player else 1.0))


## Cascade du joueur, dont le plus beau moment date de `age` (s).
func mark_stunt(title: String, points: int, age: float) -> void:
	if _is_stopped or _count == 0:
		return
	var moment: Highlight = Highlight.new(maxi(_count - roundi(age / step), 0), _player,
			title, points * STUNT_SCORE * PLAYER_BONUS)
	moment.stunt_points = points
	_moments.append(moment)


## Les cascades qui ont rapporté le plus, de la meilleure à la moins bonne.
func stunts() -> Array[Highlight]:
	var ranked: Array[Highlight] = _moments.filter(
			func(moment: Highlight) -> bool: return moment.stunt_points > 0)
	ranked.sort_custom(func(a: Highlight, b: Highlight) -> bool:
		return a.stunt_points > b.stunt_points)
	return ranked.slice(0, MAX_STUNTS)


## Les meilleurs moments, dans l'ordre de la partie.
func highlights() -> Array[Highlight]:
	var ranked: Array[Highlight] = _moments.duplicate()
	ranked.sort_custom(func(a: Highlight, b: Highlight) -> bool: return a.score > b.score)
	var kept: Array[Highlight] = []
	for moment: Highlight in ranked:
		var is_new: bool = kept.all(func(other: Highlight) -> bool:
			return absi(other.index - moment.index) * step > MERGE_TIME)
		if is_new and kept.size() < MAX_HIGHLIGHTS:
			kept.append(moment)
	kept.sort_custom(func(a: Highlight, b: Highlight) -> bool: return a.index < b.index)
	return kept


func _on_impacted(velocity_change: Vector3, car: Car) -> void:
	var strength: float = velocity_change.length()
	if strength >= BIG_IMPACT:
		_add(car, "Choc : %s, %d km/h" % [car.driver_name, roundi(strength * 3.6)],
				strength * IMPACT_SCORE)


func _on_wrecked(car: Car) -> void:
	_add(car, "Voiture détruite : %s" % car.driver_name, WRECK_SCORE)


func _add(car: Car, title: String, score: float) -> void:
	if _is_stopped or _count == 0:
		return
	_moments.append(Highlight.new(
			_count, car, title, score * (PLAYER_BONUS if car == _player else 1.0)))
