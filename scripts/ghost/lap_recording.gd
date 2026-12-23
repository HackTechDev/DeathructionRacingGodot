class_name LapRecording
extends RefCounted
## Déroulé d'un tour : pose de la voiture et distance parcourue, à intervalles réguliers.

## Temps, distance, position (3) et orientation (4).
const VALUES_PER_SAMPLE: int = 9

## Temps du tour (s). Infini tant qu'il n'est pas bouclé.
var lap_time: float = INF
var samples: PackedFloat32Array = []

## Dernier échantillon lu : la lecture avance presque toujours.
var _cursor: int = 0


func count() -> int:
	@warning_ignore("integer_division")
	return samples.size() / VALUES_PER_SAMPLE


## `distance` : mètres depuis la ligne. Ne recule jamais, même si la voiture recule.
func add(time: float, distance: float, pose: Transform3D) -> void:
	if count() > 0:
		distance = maxf(distance, _distance(count() - 1))
	var rotation: Quaternion = pose.basis.get_rotation_quaternion()
	samples.append_array([
		time, distance, pose.origin.x, pose.origin.y, pose.origin.z,
		rotation.x, rotation.y, rotation.z, rotation.w])


func pose_at(time: float) -> Transform3D:
	var last: int = count() - 2
	if _cursor > last or _time(_cursor) > time:
		_cursor = 0
	while _cursor < last and _time(_cursor + 1) <= time:
		_cursor += 1
	var weight: float = clampf(inverse_lerp(_time(_cursor), _time(_cursor + 1), time), 0.0, 1.0)
	var from: Transform3D = _pose(_cursor)
	var to: Transform3D = _pose(_cursor + 1)
	# Trop loin en si peu de temps : la voiture a été replacée, pas de glissade.
	if from.origin.distance_to(to.origin) > 15.0:
		return from
	return from.interpolate_with(to, weight)


## Temps auquel cette distance a été atteinte.
func time_at(distance: float) -> float:
	var low: int = 0
	var high: int = count() - 1
	if distance <= _distance(low):
		return _time(low)
	if distance >= _distance(high):
		return _time(high)
	while high - low > 1:
		var middle: int = floori((low + high) * 0.5)
		if _distance(middle) <= distance:
			low = middle
		else:
			high = middle
	return remap(distance, _distance(low), _distance(high), _time(low), _time(high))


## Vrai si les données sont complètes et lisibles, après chargement d'un fichier.
func is_valid() -> bool:
	if not is_finite(lap_time) or lap_time <= 0.0 or count() < 2 \
			or samples.size() % VALUES_PER_SAMPLE != 0:
		return false
	for i: int in count():
		if i > 0 and (_time(i) <= _time(i - 1) or _distance(i) < _distance(i - 1)):
			return false
		if not _pose(i).is_finite() or not _rotation(i).is_normalized():
			return false
	return true


func _time(index: int) -> float:
	return samples[index * VALUES_PER_SAMPLE]


func _distance(index: int) -> float:
	return samples[index * VALUES_PER_SAMPLE + 1]


func _rotation(index: int) -> Quaternion:
	var start: int = index * VALUES_PER_SAMPLE + 5
	return Quaternion(
			samples[start], samples[start + 1], samples[start + 2], samples[start + 3])


func _pose(index: int) -> Transform3D:
	var start: int = index * VALUES_PER_SAMPLE + 2
	return Transform3D(
			Basis(_rotation(index).normalized()),
			Vector3(samples[start], samples[start + 1], samples[start + 2]))
