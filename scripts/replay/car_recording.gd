class_name CarRecording
extends RefCounted
## Film d'une voiture : sa pose à chaque échantillon, et son aspect quand il change.

## Pièce arrachée pendant la lecture.
signal part_lost(car: Car, part: MeshInstance3D)

## Au-delà, entre deux échantillons, la voiture a été replacée (m).
const JUMP_DISTANCE: float = 15.0

var car: Car

## Premier échantillon de cette voiture dans le film : elle peut arriver en cours de partie.
var _start: int
var _positions: PackedVector3Array = []
var _rotations: Array[Quaternion] = []
var _steerings: PackedFloat32Array = []
## Distance roulée, pour faire tourner les roues (m).
var _rolled: PackedFloat32Array = []
## Sortie du bélier (m), pour les seules voitures qui en ont un.
var _rams: PackedFloat32Array = []
## Changements d'aspect : numéro d'échantillon, puis ce qui a changé.
var _change_times: PackedInt32Array = []
var _changes: Array[Dictionary] = []
var _look: Dictionary = {}
var _is_dirty: bool = true
## Balles tirées : numéro d'échantillon, puis arguments de `CarGun.show_shot`.
var _shot_times: PackedInt32Array = []
var _shots: Array[Array] = []
var _panel_keys: Dictionary[MeshInstance3D, NodePath] = {}

## Lecture : changements déjà appliqués, et état à rétablir ensuite.
var _applied: int = 0
var _shots_shown: int = 0
var _live_look: Dictionary = {}
var _live_pose: Transform3D
var _live_ram: float = 0.0


func _init(filmed_car: Car, start: int) -> void:
	car = filmed_car
	_start = start
	for change: Signal in [car.damage.repaired, car.damage.caught_fire, car.broke_down,
			car.recovered, car.retired, car.teleported, car.boost.flame_changed] as Array[Signal]:
		change.connect(_mark_dirty)
	car.damage.damaged.connect(_mark_dirty.unbind(2))
	car.gun.fired.connect(_on_fired)


func record(step: float) -> void:
	_positions.append(car.global_position)
	_rotations.append(car.global_basis.get_rotation_quaternion())
	_steerings.append(car.steering)
	_rolled.append((_rolled[-1] if not _rolled.is_empty() else 0.0) + car.forward_speed * step)
	if car.ram.has_ram():
		_rams.append(car.ram.extension)
	if _is_dirty:
		_is_dirty = false
		_record_look()


func position_at(index: float) -> Vector3:
	return _pose_at(index).origin


## Prépare la voiture à la lecture.
func begin() -> void:
	_live_look = _read_look()
	_live_pose = car.global_transform
	_live_ram = car.ram.extension
	car.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Rend la voiture à la partie, telle qu'elle était.
func finish() -> void:
	_apply_look(_live_look)
	car.global_transform = _live_pose
	if car.ram.has_ram():
		car.ram.pose(_live_ram)
	car.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	car.reset_physics_interpolation()


## Montre la voiture à un instant quelconque.
func seek(index: float) -> void:
	_applied = 0
	_shots_shown = _shot_times.bsearch(ceili(index))
	_advance(index, false)
	_move(index)


## Avance jusqu'à un instant proche ; les pièces perdues en route sont signalées.
func play_to(index: float) -> void:
	_advance(index, true)
	_move(index)
	while _shots_shown < _shots.size() and _shot_times[_shots_shown] <= index:
		car.gun.show_shot.callv(_shots[_shots_shown])
		_shots_shown += 1


func _advance(index: float, is_playing: bool) -> void:
	while _applied < _changes.size() and _change_times[_applied] <= index:
		var change: Dictionary = _changes[_applied]
		_applied += 1
		if is_playing:
			for key: Variant in change:
				var part: MeshInstance3D = key as MeshInstance3D if key is Object else null
				if part and part.visible and not change[key][1]:
					part_lost.emit(car, part)
		_apply_look(change)


func _move(index: float) -> void:
	car.global_transform = _pose_at(index)
	if index < _start:
		car.hide()
		return
	var local: float = clampf(index - _start, 0.0, _positions.size() - 1.0)
	var first: int = int(local)
	var next: int = mini(first + 1, _positions.size() - 1)
	var weight: float = local - first
	for wheel: CarWheel in car.wheels:
		wheel.pose(lerpf(_rolled[first], _rolled[next], weight),
				lerpf(_steerings[first], _steerings[next], weight))
	if not _rams.is_empty():
		car.ram.pose(lerpf(_rams[first], _rams[next], weight))


func _pose_at(index: float) -> Transform3D:
	var local: float = clampf(index - _start, 0.0, _positions.size() - 1.0)
	var first: int = int(local)
	var next: int = mini(first + 1, _positions.size() - 1)
	var weight: float = local - first
	if _positions[first].distance_to(_positions[next]) > JUMP_DISTANCE:
		weight = 0.0
	return Transform3D(
			Basis(_rotations[first].slerp(_rotations[next], weight)),
			_positions[first].lerp(_positions[next], weight))


func _on_fired(muzzle: Vector3, end: Vector3, has_hit: bool) -> void:
	_shot_times.append(_start + _positions.size())
	_shots.append([muzzle, end, has_hit])


func _mark_dirty() -> void:
	_is_dirty = true


## Ne garde que ce qui a changé depuis la dernière fois.
func _record_look() -> void:
	var look: Dictionary = _read_look()
	var change: Dictionary = {}
	for key: Variant in look:
		if not _look.has(key) or _look[key] != look[key]:
			change[key] = look[key]
	_look = look
	if not change.is_empty():
		_change_times.append(_start + _positions.size() - 1)
		_changes.append(change)


## Aspect complet : chaque pièce (pose, visibilité), puis le reste de la voiture.
func _read_look() -> Dictionary:
	var look: Dictionary = {}
	for part: MeshInstance3D in car.wreckage.parts():
		look[part] = [part.transform, part.visible]
	for panel: MeshInstance3D in car.crumple.panels():
		look[_panel_key(panel)] = car.crumple.state_of(panel)
	look[&"visible"] = car.visible
	look[&"color"] = car.paint_color
	look[&"smoke"] = car.wreckage.is_smoking()
	look[&"fire"] = car.fire.is_burning()
	look[&"boost"] = car.boost.has_flame()
	for i: int in car.wheels.size():
		look[i] = car.wheels[i].are_parts_visible()
	return look


## La tôle d'un panneau change plus souvent que sa pose : elle est rangée à part.
func _panel_key(panel: MeshInstance3D) -> NodePath:
	if not _panel_keys.has(panel):
		_panel_keys[panel] = car.get_path_to(panel)
	return _panel_keys[panel]


func _apply_look(look: Dictionary) -> void:
	car.batch.refresh()
	for key: Variant in look:
		if key is int:
			car.wheels[key].show_parts(look[key])
		elif key is NodePath:
			car.crumple.show_state(car.get_node(key), look[key])
		elif key is StringName:
			_apply_property(key, look[key])
		else:
			var part: MeshInstance3D = key
			part.transform = look[key][0]
			part.visible = look[key][1]


func _apply_property(property: StringName, value: Variant) -> void:
	match property:
		&"visible":
			car.visible = value
		&"color":
			car.paint_color = value
		&"smoke":
			car.wreckage.show_smoke(value)
		&"fire":
			car.fire.set_burning(value)
		&"boost":
			car.boost.show_flame(value)
