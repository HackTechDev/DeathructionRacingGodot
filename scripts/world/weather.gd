class_name Weather
extends RefCounted
## Ajoute à un circuit ou à une arène ce que demande le ciel choisi : pluie ou éclairage.

const TRACK_PUDDLE_SPACING: float = 70.0
const ARENA_PUDDLES: int = 9
const LAMP_SPACING: float = 48.0
## Du mur au pied d'un lampadaire (m).
const LAMP_GAP: float = 1.6
## Projecteurs d'une arène.
const FLOODLIGHTS: int = 4
const FLOODLIGHT_HEIGHT: float = 24.0


static func install_on_track(track: Track, sky: SkyPreset) -> void:
	if not sky:
		return
	if sky.wetness > 0.0:
		rain_on_track(track)
	if sky.is_night:
		light_track(track)


## Lampadaires, qui s'allument à la nuit.
static func light_track(track: Track) -> void:
	for i: int in int(track.line.length / LAMP_SPACING):
		var offset: float = i * LAMP_SPACING
		if not track.has_lamp(offset):
			continue
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var place: Transform3D = track.ground_transform(offset, side * (track.wall_distance() + LAMP_GAP))
		if track.is_crossed(track.to_local(place.origin), offset, track.wall_distance() + 1.0):
			continue
		var post: LampPost = LampPost.new()
		# Tourné vers la piste.
		post.transform = place * Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3.ZERO)
		track.add_child(post)


## Pluie et flaques d'un circuit.
static func rain_on_track(track: Track) -> Rain:
	var places: Array[Transform3D] = []
	for i: int in int(track.line.length / TRACK_PUDDLE_SPACING) - 1:
		places.append(track.ground_transform(
				(i + randf_range(0.8, 1.4)) * TRACK_PUDDLE_SPACING,
				randf_range(-0.4, 0.4) * track.road_width))
	var rain: Rain = Rain.new(places)
	track.add_child(rain)
	return rain


static func rain_in_arena(arena: Arena) -> Rain:
	var places: Array[Transform3D] = []
	for i: int in ARENA_PUDDLES:
		var toward: Vector3 = Vector3.BACK.rotated(Vector3.UP, TAU * i / ARENA_PUDDLES)
		places.append(Transform3D(Basis.IDENTITY,
				toward * arena.extent_towards(toward) * randf_range(0.2, 0.85)))
	var rain: Rain = Rain.new(places)
	arena.add_child(rain)
	return rain


static func install_in_arena(arena: Arena, sky: SkyPreset) -> void:
	if not sky:
		return
	if sky.wetness > 0.0:
		rain_in_arena(arena)
	if sky.is_night:
		for i: int in FLOODLIGHTS:
			var toward: Vector3 = Vector3.BACK.rotated(Vector3.UP, TAU * (i + 0.5) / FLOODLIGHTS)
			var light: SpotLight3D = SpotLight3D.new()
			var reach: float = arena.extent_towards(toward)
			light.light_color = Color(0.9, 0.95, 1.0)
			light.light_energy = 9.0
			LightHaze.tune(light, LightHaze.Kind.FLOODLIGHT)
			light.spot_range = reach * 2.4
			light.spot_angle = 48.0
			light.spot_attenuation = 0.6
			arena.add_child(light)
			light.look_at_from_position(arena.to_global(
					toward * (reach + 8.0) + Vector3.UP * FLOODLIGHT_HEIGHT),
					arena.to_global(toward * reach * 0.15))
