class_name CityFlamingos
extends Node3D
## Flamants roses en plastique cachés au bord des rues. Ceux qu'on a trouvés le restent.

signal announced(text: String)

const PATH: String = "user://flamants.cfg"
const SECTION: String = "flamants"
const COUNT: int = 20
const STAT: StringName = &"flamingos"
const REACH: float = 3.4
## Au bord de la chaussée, compté du milieu de la rue (m).
const CURB: float = 4.4
const SPACING: float = 130.0
const PINK: Color = Color(1.0, 0.36, 0.6)

## Rangs trouvés.
var found: PackedInt32Array = []

var _birds: Dictionary[int, MeshInstance3D] = {}


func _init(streets: CityStreets) -> void:
	found = _load()
	var places: Array[Transform3D] = _places(streets)
	for i: int in places.size():
		if found.has(i):
			continue
		var bird: MeshInstance3D = MeshInstance3D.new()
		bird.mesh = CityBuildings.once(&"flamingo", _model)
		bird.transform = places[i]
		bird.visibility_range_end = 220.0
		add_child(bird)
		_birds[i] = bird
	# Le fichier fait foi : le succès compte les flamants, pas les parties.
	PlayerStats.raise(STAT, found.size())


func update(delta: float, player: Vector3) -> void:
	for i: int in _birds:
		var bird: MeshInstance3D = _birds[i]
		bird.rotate_y(delta * 0.8)
		if bird.global_position.distance_to(player) < REACH:
			_birds.erase(i)
			bird.queue_free()
			found.append(i)
			_save()
			PlayerStats.raise(STAT, found.size())
			announced.emit("Flamant rose !\n%d / %d" % [found.size(), COUNT])
			return


func places_left() -> PackedVector3Array:
	var result: PackedVector3Array = []
	for i: int in _birds:
		result.append(_birds[i].position)
	return result


## Toujours les mêmes places, tirées du plan des rues.
static func _places(streets: CityStreets) -> Array[Transform3D]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1984
	var result: Array[Transform3D] = []
	for attempt: int in 4000:
		if result.size() == COUNT:
			break
		var link: CityStreets.Link = streets.links[random.randi() % streets.links.size()]
		var index: int = random.randi_range(1, link.points.size() - 1)
		var place: Vector3 = link.points[index]
		var way: Vector3 = (place - link.points[index - 1]).normalized()
		place += Vector3.UP.cross(way).normalized() * CURB * (1.0 if random.randf() < 0.5 else -1.0)
		var is_free: bool = streets.draw_road < 0 or place.distance_to(streets.draw_place().origin) > 40.0
		for other: Transform3D in result:
			is_free = is_free and other.origin.distance_to(place) > SPACING
		if is_free:
			result.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU), place))
	return result


static func _model(model: SceneryModel) -> void:
	model.beam(Vector3(0.06, 0.0, 0.0), Vector3(0.06, 0.75, 0.0), 0.035, PINK.darkened(0.3))
	model.beam(Vector3(-0.06, 0.4, 0.08), Vector3(-0.06, 0.75, 0.0), 0.035, PINK.darkened(0.3))
	model.beam(Vector3(-0.06, 0.4, 0.08), Vector3(0.05, 0.36, -0.06), 0.035, PINK.darkened(0.3))
	model.ball(0.26, 0.42, 9, Vector3(0.0, 0.92, 0.0), PINK)
	model.beam(Vector3(0.0, 0.98, -0.18), Vector3(0.0, 0.9, -0.48), 0.14, PINK.darkened(0.12))
	var neck: PackedVector3Array = [Vector3(0.0, 0.98, 0.2), Vector3(0.0, 1.2, 0.36), Vector3(0.0, 1.42, 0.3),
		Vector3(0.0, 1.6, 0.22), Vector3(0.0, 1.7, 0.32)]
	for i: int in neck.size() - 1:
		model.beam(neck[i], neck[i + 1], 0.08, PINK)
	model.ball(0.09, 0.17, 7, neck[-1], PINK)
	model.beam(Vector3(0.0, 1.7, 0.38), Vector3(0.0, 1.6, 0.5), 0.05, Color(0.1, 0.1, 0.12))
	# Anneau lumineux : on le repère la nuit.
	model.tube(0.42, 0.42, 0.03, 14, Vector3(0.0, 0.03, 0.0), PINK, SceneryModel.Finish.NEON)


static func _load() -> PackedInt32Array:
	var result: PackedInt32Array = []
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) != OK:
		return result
	var saved: Variant = file.get_value(SECTION, "found", PackedInt32Array())
	if saved is not PackedInt32Array:
		return result
	for index: int in saved as PackedInt32Array:
		if index >= 0 and index < COUNT and not result.has(index):
			result.append(index)
	return result


func _save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, "found", found)
	var error: Error = file.save(PATH)
	if error != OK:
		push_warning("Flamants non enregistrés : %s" % error_string(error))
