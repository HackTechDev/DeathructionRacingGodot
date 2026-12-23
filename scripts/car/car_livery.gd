class_name CarLivery
extends RefCounted
## Décoration d'une voiture : couleur, bandes, numéro et jantes.

enum Stripe { NONE, CENTER, DOUBLE, OFFSET, CHECKER }

const STRIPE_NAMES: PackedStringArray = ["Aucune", "Centrale", "Double", "Décalée", "Damier"]
## Palette des bandes et des jantes.
const TINT_NAMES: PackedStringArray = [
	"Blanc", "Noir", "Rouge", "Bleu", "Vert", "Jaune", "Orange", "Rose", "Or", "Acier",
]
const TINTS: Array[Color] = [
	Color(0.93, 0.93, 0.93), Color(0.05, 0.05, 0.06), Color(0.8, 0.08, 0.08),
	Color(0.08, 0.25, 0.8), Color(0.1, 0.55, 0.2), Color(0.98, 0.82, 0.1),
	Color(0.95, 0.42, 0.05), Color(0.95, 0.35, 0.65), Color(0.83, 0.62, 0.22),
	Color(0.75, 0.75, 0.78),
]
const DEFAULT_RIM: int = 9
const MAX_NUMBER: int = 99

var color: Color = Color(0.8, 0.1, 0.1)
var stripe: Stripe = Stripe.NONE
var stripe_tint: int = 0
var rim_tint: int = DEFAULT_RIM
## 0 = pas de numéro.
var number: int = 0


func to_dictionary() -> Dictionary:
	return {"color": color, "stripe": stripe, "stripe_tint": stripe_tint,
			"rim_tint": rim_tint, "number": number}


## Les valeurs absentes ou incorrectes gardent celles d'origine.
static func from_dictionary(data: Dictionary) -> CarLivery:
	var livery: CarLivery = CarLivery.new()
	var saved_color: Variant = data.get("color")
	if saved_color is Color:
		livery.color = Color(saved_color as Color, 1.0)
	livery.stripe = _int(data, "stripe", 0, Stripe.size() - 1) as Stripe
	livery.stripe_tint = _int(data, "stripe_tint", 0, TINTS.size() - 1)
	livery.rim_tint = _int(data, "rim_tint", DEFAULT_RIM, TINTS.size() - 1)
	livery.number = _int(data, "number", 0, MAX_NUMBER)
	return livery


static func _int(data: Dictionary, key: String, fallback: int, highest: int) -> int:
	var value: Variant = data.get(key)
	return clampi(value, 0, highest) if value is int else fallback
