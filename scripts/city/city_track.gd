@tool
class_name CityTrack
extends SeaTrack
## Boucle à travers une ville balnéaire : front de mer, grand pont, tours et marina.

const SHALLOWS: PackedFloat32Array = [-5.0, 0.0, 6.0, 14.0, 34.0, 80.0]
const SHALLOWS_HEIGHT: float = 0.06
const WALL_COLORS: PackedColorArray = [Color(0.93, 0.88, 0.84), Color(0.9, 0.78, 0.78)]
## Circulation plus serrée qu'à la campagne.
const TRAFFIC_SPACING: float = 0.6


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		add_child(CoastSounds.new(self, false))
		add_child(CityLife.new())


func traffic_spacing() -> float:
	return TRAFFIC_SPACING


func ride_tune() -> MusicBank.Tune:
	return MusicBank.Tune.NEON


func distance_to_water(place: Vector3) -> float:
	var shore: float = 0.0
	match CityPlan.district_at(place):
		CityPlan.District.BEACH:
			shore = CityPlan.ISLAND_X.y + CityPlan.BEACH_WIDTH - place.x
		CityPlan.District.DOWNTOWN, CityPlan.District.MARINA:
			shore = CityPlan.quay_x(place.z) - place.x
	return super(place) + maxf(shore, 0.0) * 0.2


func _build_slopes() -> void:
	super()
	var paving: Shader = preload("res://resources/city/ground.gdshader")
	_show(CityGround.build_land(), paving)
	_show(CityGround.build_beach(), paving)
	_show(CityGround.build_deck(line, wall_distance() + WALL_THICKNESS), paving)
	_show(CityGround.build_shallows(SHALLOWS, SHALLOWS_HEIGHT),
			preload("res://resources/coast/shallows.gdshader"))


func _wall_color(index: int) -> Color:
	@warning_ignore("integer_division")
	return WALL_COLORS[index / 4 % 2]
