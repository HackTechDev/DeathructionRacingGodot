class_name CarDecals
extends Node3D
## Projette bandes et numéros sur la peinture, et teinte les jantes. Enfant d'une voiture.
## Une projection suit la tôle, même froissée.

## Couche de rendu réservée à la carrosserie : les vitres et le sol n'ont pas de bandes.
const PAINT_LAYER: int = 1 << 9
const STRIPE_WIDTH: float = 1.7
## Les bandes couvrent la carrosserie au-dessus de cette hauteur (m).
const STRIPE_FLOOR: float = 0.35
const STRIPE_CEILING: float = 2.1
const STRIPE_LENGTH: float = 5.0
const RIM_PARTS: PackedStringArray = ["Rim", "Spoke1", "Spoke2", "Spoke3", "Hub"]

var _items: Array[Decal] = []


## `livery` peut changer ; `body` est déjà à l'échelle de la voiture.
func show_livery(livery: CarLivery, body: CarBody, wheels: Array[CarWheel]) -> void:
	for item: Decal in _items:
		item.queue_free()
	_items.clear()
	_tint_rims(wheels, CarLivery.TINTS[livery.rim_tint])
	if livery.stripe != CarLivery.Stripe.NONE:
		_add_stripe(livery, body)
	if livery.number > 0:
		var texture: Texture2D = LiveryArt.number(livery.number)
		_add_number(texture, body, 1.0)
		_add_number(texture, body, -1.0)


func _add_stripe(livery: CarLivery, body: CarBody) -> void:
	var item: Decal = _add_decal(LiveryArt.stripe(livery.stripe))
	item.size = Vector3(STRIPE_WIDTH * body.scale.x, STRIPE_CEILING - STRIPE_FLOOR,
			STRIPE_LENGTH * body.scale.z)
	item.modulate = CarLivery.TINTS[livery.stripe_tint]
	# Efface les flancs, vus de travers par une projection verticale.
	item.normal_fade = 0.35
	item.position = body.position + Vector3.UP * (STRIPE_FLOOR + STRIPE_CEILING) * 0.5


## `side` : 1 à gauche, -1 à droite.
func _add_number(texture: Texture2D, body: CarBody, side: float) -> void:
	var item: Decal = _add_decal(texture)
	item.size = Vector3(body.number_size, 0.7, body.number_size)
	item.normal_fade = 0.4
	var place: Vector3 = body.number_center
	item.transform = Transform3D(
			Basis(Vector3(0.0, 0.0, -side), Vector3(side, 0.0, 0.0), Vector3.DOWN),
			body.transform * Vector3(place.x * side, place.y, place.z))


func _add_decal(texture: Texture2D) -> Decal:
	var item: Decal = Decal.new()
	item.texture_albedo = texture
	item.cull_mask = PAINT_LAYER
	item.upper_fade = 0.02
	item.lower_fade = 0.02
	add_child(item)
	_items.append(item)
	return item


func _tint_rims(wheels: Array[CarWheel], tint: Color) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = 0.6
	material.roughness = 0.35
	for wheel: CarWheel in wheels:
		for part: String in RIM_PARTS:
			(wheel.get_node(part) as MeshInstance3D).material_override = material
