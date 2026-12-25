@tool
class_name CityLandmark
extends Marker3D
## Bâtiment ou objet posé à la main dans l'éditeur, n'importe où sous le circuit de la ville.
## Le décor automatique lui laisse la place. La façade regarde vers +Z.

enum Kind { HOTEL_A, HOTEL_B, HOTEL_C, HOTEL_D, TOWER_A, TOWER_B, TOWER_C, TOWER_D, TOWER_E, CONDO, VILLA, FOOD_TRUCK, BILLBOARD }

const GROUP: StringName = &"city_landmarks"

@export var kind: Kind = Kind.HOTEL_A: set = _set_kind
@export var color: Color = Color(0.99, 0.78, 0.62): set = _set_color

signal changed


func _enter_tree() -> void:
	add_to_group(GROUP)
	set_notify_local_transform(Engine.is_editor_hint())


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		changed.emit()


## `is_detailed` : version vue de près.
func mesh(is_detailed: bool) -> ArrayMesh:
	if kind <= Kind.HOTEL_D:
		return CityBuildings.hotel(kind, is_detailed)
	if kind <= Kind.TOWER_E:
		return CityBuildings.tower(kind - Kind.TOWER_A, is_detailed)
	match kind:
		Kind.CONDO:
			return CityBuildings.condo(is_detailed)
		Kind.VILLA:
			return CityBuildings.villa()
		Kind.FOOD_TRUCK:
			return CityFurniture.item(CityFurniture.Kind.FOOD_TRUCK)
	return CityFurniture.item(CityFurniture.Kind.BILLBOARD)


func _set_kind(value: Kind) -> void:
	kind = value
	changed.emit()


func _set_color(value: Color) -> void:
	color = value
	changed.emit()
