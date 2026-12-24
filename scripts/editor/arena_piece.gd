class_name ArenaPiece
extends RefCounted
## Pièce posée dans une arène dessinée : son modèle, sa place et son angle.

## Dossiers de rangement dans l'arène.
const SOLID: String = "Obstacles"
const PATCH: String = "Patches"
const MOVER: String = "Movers"
const PROP: String = "Props"

## Modèles, dans l'ordre du menu. Leur `id` est enregistré : ne pas le changer.
## `radius` : place occupée (m) ; `travel` : demi-course d'une pièce mobile (m).
const KINDS: Array[Dictionary] = [
	{"id": "pilier", "name": "Pilier", "scene": "res://scenes/arena/pillar.tscn",
			"group": SOLID, "radius": 1.8, "color": Color(0.75, 0.75, 0.8)},
	{"id": "bloc", "name": "Bloc", "scene": "res://scenes/arena/block.tscn",
			"group": SOLID, "radius": 3.2, "color": Color(0.6, 0.6, 0.66)},
	{"id": "tremplin", "name": "Tremplin", "scene": "res://scenes/arena/tremplin.tscn",
			"group": SOLID, "radius": 6.0, "color": Color(1.0, 0.6, 0.2)},
	{"id": "looping", "name": "Looping", "scene": "res://scenes/arena/looping.tscn",
			"group": SOLID, "radius": 9.0, "color": Color(1.0, 0.4, 0.6)},
	{"id": "boule", "name": "Boule de démolition", "scene": "res://scenes/arena/boule.tscn",
			"group": MOVER, "radius": 2.2, "color": Color(0.95, 0.3, 0.25),
			"travel": Vector3(16.0, 0.0, 0.0)},
	{"id": "scie", "name": "Scie", "scene": "res://scenes/arena/scie.tscn",
			"group": MOVER, "radius": 1.8, "color": Color(0.95, 0.3, 0.25),
			"travel": Vector3(0.0, 0.0, 11.0)},
	{"id": "presse", "name": "Presse", "scene": "res://scenes/arena/presse.tscn",
			"group": MOVER, "radius": 3.2, "color": Color(0.95, 0.3, 0.25),
			"travel": Vector3(0.0, 0.0, 5.0)},
	{"id": "huile", "name": "Huile", "scene": "res://scenes/arena/huile.tscn",
			"group": PATCH, "radius": 3.5, "color": Color(0.1, 0.1, 0.14)},
	{"id": "glace", "name": "Glace", "scene": "res://scenes/arena/glace.tscn",
			"group": PATCH, "radius": 9.0, "color": Color(0.7, 0.9, 1.0)},
	{"id": "turbo", "name": "Bande de turbo", "scene": "res://scenes/arena/bande_turbo.tscn",
			"group": PATCH, "radius": 5.6, "color": Color(0.2, 0.75, 1.0)},
	{"id": "caisse", "name": "Caisse", "scene": "res://scenes/props/caisse.tscn",
			"group": PROP, "radius": 0.9, "color": Color(0.75, 0.55, 0.3)},
	{"id": "pneus", "name": "Pile de pneus", "scene": "res://scenes/props/pneus.tscn",
			"group": PROP, "radius": 0.8, "color": Color(0.35, 0.35, 0.38)},
	{"id": "barriere", "name": "Barrière", "scene": "res://scenes/props/barriere.tscn",
			"group": PROP, "radius": 1.4, "color": Color(0.95, 0.85, 0.3)},
]

## Rang dans KINDS.
var kind: int = 0
var place: Vector3 = Vector3.ZERO
## Rotation autour de la verticale (degrés).
var angle: float = 0.0


func _init(new_kind: int, new_place: Vector3, new_angle: float = 0.0) -> void:
	kind = new_kind
	place = new_place
	angle = new_angle


func copy() -> ArenaPiece:
	return ArenaPiece.new(kind, place, angle)


func title() -> String:
	return KINDS[kind]["name"]


func radius() -> float:
	return KINDS[kind]["radius"]


func color() -> Color:
	return KINDS[kind]["color"]


func group() -> String:
	return KINDS[kind]["group"]


func pose() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(angle)), place)


## Les deux bouts de sa course, confondus si elle ne bouge pas.
func ends() -> PackedVector3Array:
	var travel: Vector3 = KINDS[kind].get("travel", Vector3.ZERO)
	return [pose() * -travel, pose() * travel]


func build() -> Node3D:
	var node: Node3D = (load(KINDS[kind]["scene"] as String) as PackedScene).instantiate()
	node.transform = pose()
	return node


static func names() -> PackedStringArray:
	var result: PackedStringArray = []
	for model: Dictionary in KINDS:
		result.append(model["name"])
	return result


func to_array() -> Array:
	return [KINDS[kind]["id"], place.x, place.z, angle]


## Renvoie null si la pièce est inconnue ou abîmée.
static func from_variant(value: Variant) -> ArenaPiece:
	if value is not Array or (value as Array).size() != 4:
		return null
	var data: Array = value
	for i: int in [1, 2, 3] as Array[int]:
		if data[i] is not float or not is_finite(data[i] as float):
			return null
	for i: int in KINDS.size():
		if data[0] is String and KINDS[i]["id"] == data[0]:
			return ArenaPiece.new(i, Vector3(data[1] as float, 0.0, data[2] as float),
					fposmod(data[3] as float, 360.0))
	return null
