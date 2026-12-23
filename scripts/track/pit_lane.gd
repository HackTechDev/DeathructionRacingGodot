@tool
class_name PitLane
extends SurfaceBody
## Stands : bande d'asphalte à droite de la piste, après la ligne de départ.
## Générée par le circuit. S'y arrêter donne des pneus neufs et des réparations.

const BOX_LENGTH: float = 14.0
## Largeur minimale entre la bordure et le mur pour qu'une voiture s'arrête (m).
const MIN_WIDTH: float = 3.5
const SLOPE_WIDTH: float = 0.3
const SIGN_HEIGHT: float = 3.2

## Distances le long de la piste (m).
var start: float = 0.0
var length: float = 0.0
## Écart au milieu de piste du bord intérieur et de l'axe (m), négatif : à droite.
var inner_side: float = 0.0
var center_side: float = 0.0


## `inner` et `outer` : distances du milieu de piste à la bordure et au mur.
func build(line: TrackLine, from: float, wanted_length: float, inner: float, outer: float) -> void:
	var first: int = roundi(from / line.spacing)
	var count: int = roundi(wanted_length / line.spacing)
	if outer - inner < MIN_WIDTH or count <= 0:
		clear()
		return
	start = first * line.spacing
	length = count * line.spacing
	inner_side = -inner
	center_side = -(inner + outer) * 0.5
	var profile: PackedVector2Array = [
		Vector2(-inner, 0.0),
		Vector2(-inner - SLOPE_WIDTH, Track.ROAD_HEIGHT),
		Vector2(-outer, Track.ROAD_HEIGHT),
	]
	var mesh: ArrayMesh = TrackStrip.build(line, profile, _plain_color, first, count)
	var strip: MeshInstance3D = $Mesh0
	strip.mesh = mesh
	var material: ShaderMaterial = strip.material_override
	material.set_shader_parameter("start", start)
	material.set_shader_parameter("box_length", BOX_LENGTH)
	material.set_shader_parameter("inner", inner)
	($Shape0 as CollisionShape3D).shape = mesh.create_trimesh_shape()
	var sign_post: Node3D = $Sign
	var forward: Vector3 = line.direction_at(start)
	var left: Vector3 = Vector3.UP.cross(forward).normalized()
	sign_post.transform = Transform3D(Basis(left, Vector3.UP, forward),
			line.position_at(start) - left * (outer + 0.8) + Vector3.UP * SIGN_HEIGHT)
	sign_post.show()


func clear() -> void:
	length = 0.0
	($Mesh0 as MeshInstance3D).mesh = null
	($Shape0 as CollisionShape3D).shape = null
	($Sign as Node3D).transform = Transform3D.IDENTITY
	($Sign as Node3D).hide()


func is_open() -> bool:
	return length > 0.0


func box_count() -> int:
	return maxi(int(length / BOX_LENGTH), 1)


## Distance de l'arrêt n° `index` depuis la ligne de départ.
func box_offset(index: int) -> float:
	return start + (index % box_count() + 0.5) * BOX_LENGTH


## Vrai si une voiture, à cette distance et à cet écart, est dans les stands.
func contains(offset: float, lateral: float) -> bool:
	return is_open() and offset >= start and offset <= start + length and lateral < inner_side


func _plain_color(_index: int) -> Color:
	return Color.WHITE
