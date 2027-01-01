class_name RoadProbes
extends Node3D
## Sondes de reflets le long d'un circuit. Chacune photographie le décor une seule fois,
## quand elle entre dans le champ, puis encore si la lumière a beaucoup changé.

## Autant que l'atlas des reflets en contient : voir `reflection_count` dans le projet.
const MAX_COUNT: int = 16
const SPACING: float = 60.0
const HEIGHT: float = 30.0
## Hauteur de la prise de vue au-dessus de la route (m).
const EYE: float = 2.5
## Décor gardé de chaque côté des murs (m).
const MARGIN: float = 25.0
const REACH: float = 220.0
## Changement de lumière qui rend une photo périmée.
const STALE_LIGHT: float = 0.3
## Temps entre deux photos refaites (s) : chacune redessine six fois le décor.
const RETAKE_GAP: float = 1.0

var _light: float = -1.0
var _stale: Array[ReflectionProbe] = []
var _wait: float = 0.0


func _ready() -> void:
	set_process(false)


func lay(track: Track) -> void:
	for probe: Node in get_children():
		probe.queue_free()
	_stale.clear()
	var count: int = clampi(ceili(track.line.length / SPACING), 1, MAX_COUNT)
	var step: float = track.line.length / count
	for i: int in count:
		var offset: float = (i + 0.5) * step
		var ground: Transform3D = track.ground_transform(offset)
		var probe: ReflectionProbe = ReflectionProbe.new()
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.size = Vector3((track.wall_distance() + MARGIN) * 2.0, HEIGHT, step * 1.1)
		probe.origin_offset = Vector3.UP * (EYE - HEIGHT * 0.5 + 1.0)
		probe.box_projection = true
		probe.blend_distance = 8.0
		probe.max_distance = REACH
		# L'image est petite : inutile d'y mettre les détails.
		probe.mesh_lod_threshold = 4.0
		# Une voiture de passage y resterait figée.
		probe.cull_mask &= ~CarBatch.CAR_LAYER
		add_child(probe)
		probe.global_transform = Transform3D(ground.basis.orthonormalized(),
				ground.origin + Vector3.UP * (HEIGHT * 0.5 - 1.0))


func set_active(is_active: bool) -> void:
	visible = is_active
	set_process(is_active and not _stale.is_empty())


func show_sky(sky: SkyPreset) -> void:
	var light: float = sky.sun_energy + sky.sky_energy + sky.darkness()
	if absf(light - _light) < STALE_LIGHT:
		return
	_light = light
	_stale.assign(get_children())
	set_process(visible)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _stale.is_empty():
		return
	_wait = RETAKE_GAP
	var probe: ReflectionProbe = _stale.pop_front()
	# Bouger une sonde est le moyen de lui faire reprendre sa photo.
	if is_instance_valid(probe):
		probe.position.y += 0.01 if fmod(probe.position.y, 0.02) < 0.01 else -0.01
	if _stale.is_empty():
		set_process(false)
