@tool
class_name CityDrawbridge
extends Marker3D
## Repère à poser sur une digue dans l'éditeur : le pont basculant s'installe au plus près.

signal changed


func _enter_tree() -> void:
	set_notify_local_transform(Engine.is_editor_hint())


func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		changed.emit()
