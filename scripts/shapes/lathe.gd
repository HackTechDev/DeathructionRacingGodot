class_name Lathe
extends RefCounted
## Surfaces de révolution autour de Y.


## `profile` : rayon et hauteur, du haut vers le bas. `slopes` : normale de chaque point,
## vers l'extérieur et vers le haut. Renvoie sommets et normales, sans index.
static func turn(
		profile: PackedVector2Array, slopes: PackedVector2Array, sides: int,
		from: float = 0.0, to: float = TAU
) -> Array:
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var spokes: PackedVector3Array = []
	for step: int in sides + 1:
		var angle: float = lerpf(from, to, float(step) / sides)
		spokes.append(Vector3(cos(angle), 0.0, sin(angle)))
	for i: int in profile.size() - 1:
		for step: int in sides:
			for index: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1),
					Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)] as Array[Vector2i]:
				var place: Vector2 = profile[i + index.x]
				var slope: Vector2 = slopes[i + index.x]
				var out: Vector3 = spokes[step + index.y]
				vertices.append(out * place.x + Vector3.UP * place.y)
				normals.append(out * slope.x + Vector3.UP * slope.y)
	return [vertices, normals]
