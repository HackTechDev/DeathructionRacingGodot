class_name Hunter
extends RefCounted
## Choisit une voiture à percuter, par assauts entrecoupés de trêves.

## Portée de l'assaut, derrière et devant soi (m).
const REACH_BEHIND: float = 4.0
const REACH_AHEAD: float = 22.0
const ASSAULT_DURATION: float = 5.0
## Trêve minimale et maximale entre deux assauts (s).
const MIN_TRUCE: float = 1.0
const MAX_TRUCE: float = 4.0
## Excès de vitesse consenti pour atteindre la cible.
const PACE: float = 1.2
## Sans cible devant, le pilote lève le pied pour attendre ceux qui le suivent.
const WAITING_PACE: float = 0.8
const WAITING_DISTANCE: float = 90.0

## Un pilote qui se venge attend le joueur moins longtemps, pour ne pas gâcher sa course.
const REVENGE_WAITING_PACE: float = 0.93

## Seule cible, ou null pour chasser tout le monde.
var grudge_target: LapTracker
## Voiture à laisser tranquille, ou null.
var spared: LapTracker
## Allure pour attendre cette cible, passée derrière.
var waiting_pace: float = REVENGE_WAITING_PACE

var _me: LapTracker
var _all: Array[LapTracker]
var _track: Track
var _assault_timer: float = 0.0
## La première trêve laisse passer le départ.
var _truce_timer: float = MAX_TRUCE


func _init(me: LapTracker, all: Array[LapTracker], track: Track) -> void:
	_me = me
	_all = all
	_track = track


## Renvoie la cible du moment, ou null pendant une trêve.
func choose_prey(delta: float) -> LapTracker:
	if _me.is_finished:
		return null
	if _truce_timer > 0.0:
		_truce_timer -= delta
		return null
	var prey: LapTracker = _find_nearest()
	if prey:
		_assault_timer += delta
	if _assault_timer > ASSAULT_DURATION:
		_assault_timer = 0.0
		_truce_timer = randf_range(MIN_TRUCE, MAX_TRUCE)
	return prey


## Facteur appliqué à la vitesse visée, selon les voitures alentour.
func pace(prey: LapTracker) -> float:
	if prey:
		return PACE
	var is_followed: bool = false
	for other: LapTracker in _all:
		if not _is_target(other):
			continue
		var gap: float = _track.signed_distance(_me.offset, other.offset)
		if gap > 0.0 and gap < WAITING_DISTANCE:
			return 1.0
		is_followed = is_followed or (gap <= 0.0 and gap > -WAITING_DISTANCE)
	if not is_followed:
		return 1.0
	return waiting_pace if grudge_target else WAITING_PACE


func _find_nearest() -> LapTracker:
	var nearest: LapTracker = null
	var smallest_gap: float = INF
	for other: LapTracker in _all:
		if not _is_target(other):
			continue
		var gap: float = _track.signed_distance(_me.offset, other.offset)
		if gap > -REACH_BEHIND and gap < REACH_AHEAD and absf(gap) < smallest_gap:
			nearest = other
			smallest_gap = absf(gap)
	return nearest


## On n'achève ni les épaves ni ceux qui ont fini.
func _is_target(other: LapTracker) -> bool:
	return other != _me and other != spared and (not grudge_target or other == grudge_target) and not other.is_out and not other.is_finished \
			and not other.car.is_held
