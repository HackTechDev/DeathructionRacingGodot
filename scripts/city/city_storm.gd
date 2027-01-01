class_name CityStorm
extends Node3D
## Orage tropical : une averse soudaine, des éclairs qui frappent les tours, puis le calme
## revient. Le sol mouillé glisse davantage et les passants courent s'abriter.

signal announced(text: String)

## Attente avant le premier orage, puis entre deux (s).
const FIRST_WAIT: Vector2 = Vector2(90.0, 170.0)
const WAITS: Vector2 = Vector2(240.0, 420.0)
## Durée de l'averse, et temps mis pour s'installer ou finir (s).
const DURATION: float = 55.0
const FRONT: float = 9.0
const STRIKES: Vector2 = Vector2(2.5, 8.0)
## Les éclairs tombent sur ces tours : hauteur minimale de leur pointe (m).
const BOLT_TOP: float = 330.0
const BOLT_TIME: float = 0.35
const FLASH_ENERGY: float = 1.6
const SOUND_SPEED: float = 340.0
## Le tonnerre n'attend jamais plus longtemps, sinon on ne le relie plus à l'éclair (s).
const MAX_DELAY: float = 2.2
const PUDDLES: int = 14
const PUDDLE_REACH: Vector2 = Vector2(18.0, 110.0)

## De 0 (sec) à 1 (averse).
var strength: float = 0.0

var _track: CityTrack
var _dusk: Dusk
var _rain: Rain
var _life: CityLife
var _wait: float = randf_range(FIRST_WAIT.x, FIRST_WAIT.y)
var _time: float = 0.0
var _strike_timer: float = 0.0
var _shown: float = -1.0
var _flash: DirectionalLight3D = DirectionalLight3D.new()
var _bolt: MeshInstance3D = MeshInstance3D.new()
var _flash_time: float = 0.0
var _towers: PackedVector3Array = []


func _init(track: CityTrack = null, dusk: Dusk = null) -> void:
	_track = track
	_dusk = dusk


func _ready() -> void:
	for child: Node in _track.get_children():
		if child is CityLife:
			_life = child
	for spot: Vector3 in (_track.get_scenery() as CityScenery).towers:
		_towers.append(spot)
	_flash.light_energy = 0.0
	LightHaze.tune(_flash, LightHaze.Kind.NONE)
	_flash.light_color = Color(0.8, 0.86, 1.0)
	_flash.rotation = Vector3(-1.1, 0.6, 0.0)
	_flash.visible = false
	add_child(_flash)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.86, 0.9, 1.0)
	material.disable_fog = true
	_bolt.material_override = material
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	add_child(_bolt)


## Déclenche l'orage tout de suite.
func begin(place: Vector3) -> void:
	_time = 0.001
	_wait = randf_range(WAITS.x, WAITS.y)
	_strike_timer = FRONT * 0.6
	_lay_puddles(place)
	announced.emit("Orage tropical !\nLa route devient glissante")


## `place` : là où roule le joueur.
func update(delta: float, place: Vector3) -> void:
	_fade_flash(delta)
	if _time <= 0.0:
		_wait -= delta
		if _wait <= 0.0:
			begin(place)
		return
	_time += delta
	strength = minf(_time / FRONT, 1.0) * clampf((DURATION - _time) / FRONT, 0.0, 1.0)
	if absf(strength - _shown) > 0.04 or (strength == 0.0 and _shown > 0.0):
		_shown = strength
		_dusk.storm = strength
		_dusk.refresh()
		_rain.set_intensity(strength)
	_life.alarm = strength
	_strike_timer -= delta
	if _strike_timer <= 0.0 and strength > 0.5:
		_strike_timer = randf_range(STRIKES.x, STRIKES.y)
		_strike(place)
	if _time >= DURATION:
		_time = 0.0
		_rain.queue_free()
		announced.emit("L'orage s'éloigne")


## Des flaques dans les rues autour du joueur.
func _lay_puddles(place: Vector3) -> void:
	var places: Array[Transform3D] = []
	for attempt: int in PUDDLES * 6:
		if places.size() >= PUDDLES:
			break
		var way: Vector3 = Vector3.BACK.rotated(Vector3.UP, randf() * TAU)
		var spot: Transform3D = _track.road_near(Transform3D(Basis(Vector3.UP, randf() * TAU),
				place + way * randf_range(PUDDLE_REACH.x, PUDDLE_REACH.y)))
		if places.all(func(other: Transform3D) -> bool: return other.origin.distance_to(spot.origin) > 14.0):
			places.append(spot)
	_rain = Rain.new(places)
	_track.add_child(_rain)
	_rain.set_intensity(0.0)


func _strike(place: Vector3) -> void:
	if _towers.is_empty():
		return
	var target: Vector3 = _towers[randi() % _towers.size()]
	for attempt: int in 6:
		var other: Vector3 = _towers[randi() % _towers.size()]
		if other.distance_to(place) < target.distance_to(place):
			target = other
	_bolt.mesh = _bolt_mesh(target, _towers_top(target))
	_bolt.visible = true
	_flash.visible = true
	_flash_time = BOLT_TIME
	if SoundBank.is_audible:
		var delay: float = minf(target.distance_to(place) / SOUND_SPEED, MAX_DELAY)
		get_tree().create_timer(delay, false).timeout.connect(_thunder.bind(target.distance_to(place)))


func _towers_top(tower: Vector3) -> Vector3:
	return Vector3(tower.x + randf_range(-60.0, 60.0), BOLT_TOP, tower.z + randf_range(-60.0, 60.0))


func _fade_flash(delta: float) -> void:
	if _flash_time <= 0.0:
		return
	_flash_time -= delta
	# Deux battements rapides.
	_flash.light_energy = FLASH_ENERGY * maxf(_flash_time / BOLT_TIME, 0.0) \
			* (0.35 if fmod(_flash_time, 0.16) < 0.06 else 1.0)
	_flash.visible = _flash_time > 0.0
	_bolt.visible = _flash_time > 0.0


func _thunder(distance: float) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = SoundBank.thunder()
	player.bus = &"Effets"
	player.volume_db = lerpf(-3.0, -15.0, clampf(distance / 1200.0, 0.0, 1.0))
	player.pitch_scale = randf_range(0.8, 1.1)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


## Ligne brisée, avec deux branches.
static func _bolt_mesh(foot: Vector3, top: Vector3) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var place: Vector3 = top
	for i: int in range(1, 13):
		var next: Vector3 = top.lerp(foot, i / 12.0)
		if i < 12:
			next += Vector3(randf_range(-14.0, 14.0), 0.0, randf_range(-14.0, 14.0))
		_add_streak(tool, place, next, 1.1)
		if i in [4, 7]:
			var end: Vector3 = next + Vector3(randf_range(-60.0, 60.0), -50.0, randf_range(-60.0, 60.0))
			_add_streak(tool, next, end, 0.6)
		place = next
	return tool.commit()


static func _add_streak(tool: SurfaceTool, from: Vector3, to: Vector3, width: float) -> void:
	for side: Vector3 in [Vector3.RIGHT, Vector3.BACK] as Array[Vector3]:
		var half: Vector3 = side * width
		for corner: Vector3 in [from - half, to - half, from + half, from + half, to - half, to + half,
				from + half, to - half, from - half, to + half, to - half, from + half] as Array[Vector3]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner)
