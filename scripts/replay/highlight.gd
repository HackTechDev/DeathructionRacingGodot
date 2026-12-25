class_name Highlight
extends RefCounted
## Un moment fort : quand, sur quelle voiture, et à quel point il mérite d'être revu.

## Numéro d'échantillon du film.
var index: int
var car: Car
var title: String
var score: float
## Points marqués par cette cascade, 0 si ce n'en est pas une.
var stunt_points: int = 0


func _init(at: int, of_car: Car, text: String, points: float) -> void:
	index = at
	car = of_car
	title = text
	score = points
