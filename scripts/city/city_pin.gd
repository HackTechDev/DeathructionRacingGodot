class_name CityPin
extends RefCounted
## Repère sur les cartes de la ville.

var place: Vector3
var color: Color
var label: String


func _init(new_place: Vector3, new_color: Color, new_label: String) -> void:
	place = new_place
	color = new_color
	label = new_label
