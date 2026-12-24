class_name TrackTraps
extends RefCounted
## Piste piégée : les gros chocs et les épaves laissent des flaques d'huile sur la route.

## Choc qui perce un carter (m/s).
const LEAK_IMPACT: float = 9.0
const MAX_SPILLS: int = 14
## Écart entre deux flaques, et zone épargnée autour du départ et des stands (m).
const SPACING: float = 14.0
const START_CLEARANCE: float = 60.0

var _track: Track
var _spills: Array[OilSpill] = []
## Leurs places, connues avant même qu'elles soient posées.
var _places: PackedVector3Array = []


func _init(track: Track) -> void:
	_track = track


func watch(tracker: LapTracker) -> void:
	tracker.car.impacted.connect(func(change: Vector3) -> void:
		if change.length() > LEAK_IMPACT:
			_spill(tracker))
	tracker.car.damage.wrecked.connect(_spill.bind(tracker))


func spill_count() -> int:
	return _spills.size()


func _spill(tracker: LapTracker) -> void:
	var from_start: float = _track.signed_distance(0.0, tracker.offset)
	var pit_end: float = _track.pit_lane.start + _track.pit_lane.length
	if absf(tracker.lateral) > _track.road_width * 0.5 \
			or (from_start > -START_CLEARANCE and from_start < maxf(START_CLEARANCE, pit_end)):
		return
	var place: Transform3D = _track.ground_transform(tracker.offset, tracker.lateral)
	for taken: Vector3 in _places:
		if taken.distance_to(place.origin) < SPACING:
			return
	var spill: OilSpill = OilSpill.new()
	spill.is_lasting = true
	_spills.append(spill)
	_places.append(place.origin)
	if _spills.size() > MAX_SPILLS:
		(_spills.pop_front() as OilSpill).queue_free()
		_places.remove_at(0)
	# Un choc arrive pendant le calcul physique : la flaque attend sa fin.
	_place.call_deferred(spill, place)


func _place(spill: OilSpill, place: Transform3D) -> void:
	_track.add_child(spill)
	spill.global_transform = place
