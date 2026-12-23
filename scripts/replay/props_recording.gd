class_name PropsRecording
extends RefCounted
## Film des objets destructibles : quand chacun s'est brisé, puis remis en place.

## Un objet se brise pendant la lecture.
signal shattered(prop: Breakable, velocity: Vector3)

class Event:
	var index: int
	var prop: Breakable
	var is_broken: bool
	var velocity: Vector3

var _props: Array[Breakable] = []
var _events: Array[Event] = []
var _applied: int = 0


func watch(prop: Breakable, clock: Callable) -> void:
	_props.append(prop)
	prop.broken.connect(func(_prop: Breakable, velocity: Vector3) -> void:
		_add(clock.call(), prop, true, velocity))
	prop.restored.connect(func(_prop: Breakable) -> void:
		_add(clock.call(), prop, false, Vector3.ZERO))


func seek(index: float) -> void:
	for prop: Breakable in _props:
		prop.show()
	_applied = 0
	_advance(index, false)


func play_to(index: float) -> void:
	_advance(index, true)


## Rend les objets à la partie.
func finish() -> void:
	for prop: Breakable in _props:
		prop.visible = not prop.is_broken


func _advance(index: float, is_playing: bool) -> void:
	while _applied < _events.size() and _events[_applied].index <= index:
		var event: Event = _events[_applied]
		_applied += 1
		event.prop.visible = not event.is_broken
		if is_playing and event.is_broken:
			shattered.emit(event.prop, event.velocity)


func _add(index: int, prop: Breakable, is_broken: bool, velocity: Vector3) -> void:
	var event: Event = Event.new()
	event.index = index
	event.prop = prop
	event.is_broken = is_broken
	event.velocity = velocity
	_events.append(event)
