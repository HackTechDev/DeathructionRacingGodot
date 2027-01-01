class_name CarLivery
extends RefCounted
## Décoration d'une voiture : couleur, bandes, numéro, jantes et vitres.

## Les nouveautés s'ajoutent à la fin : les rangs sont enregistrés.
enum Stripe { NONE, CENTER, DOUBLE, OFFSET, CHECKER, FLAMES, ARROWS, ZEBRA, BOLT, STAR }
enum Finish { GLOSS, MATTE, SATIN, PEARL, CHROME }

const STRIPE_NAMES: PackedStringArray = ["Aucune", "Centrale", "Double", "Décalée", "Damier",
	"Flammes", "Flèches", "Zèbre", "Éclair", "Étoile"]
const FINISH_NAMES: PackedStringArray = ["Brillante", "Mate", "Satinée", "Nacrée", "Chromée"]
## Part métallique, puis rugosité, de chaque finition.
const FINISHES: Array[Vector2] = [
	Vector2(0.3, 0.35), Vector2(0.0, 0.95), Vector2(0.45, 0.6), Vector2(0.6, 0.22),
	Vector2(1.0, 0.08),
]
## Les mêmes, réalistes : métal, rugosité, puis force et rugosité du vernis.
const REAL_FINISHES: Array[Vector4] = [
	Vector4(0.0, 0.4, 1.0, 0.04), Vector4(0.0, 0.8, 0.0, 0.0), Vector4(0.0, 0.5, 1.0, 0.35),
	Vector4(0.5, 0.35, 1.0, 0.04), Vector4(1.0, 0.05, 0.0, 0.0),
]
## Palette des bandes et des jantes.
const TINT_NAMES: PackedStringArray = [
	"Blanc", "Noir", "Rouge", "Bleu", "Vert", "Jaune", "Orange", "Rose", "Or", "Acier",
	"Turquoise", "Violet", "Citron vert", "Cuivre", "Rubis", "Bleu nuit", "Menthe",
	"Chrome noir", "Rose flamant",
]
const TINTS: Array[Color] = [
	Color(0.93, 0.93, 0.93), Color(0.05, 0.05, 0.06), Color(0.8, 0.08, 0.08),
	Color(0.08, 0.25, 0.8), Color(0.1, 0.55, 0.2), Color(0.98, 0.82, 0.1),
	Color(0.95, 0.42, 0.05), Color(0.95, 0.35, 0.65), Color(0.83, 0.62, 0.22),
	Color(0.75, 0.75, 0.78),
	Color(0.05, 0.7, 0.72), Color(0.45, 0.15, 0.75), Color(0.65, 0.95, 0.1),
	Color(0.72, 0.38, 0.2), Color(0.55, 0.02, 0.16), Color(0.04, 0.07, 0.28),
	Color(0.6, 0.95, 0.78), Color(0.16, 0.16, 0.19),
	Color(1.0, 0.36, 0.6),
]
const WINDOW_NAMES: PackedStringArray = [
	"D'origine", "Fumées claires", "Fumées", "Noires", "Bleues", "Vertes", "Ambrées", "Rouges",
]
## Teinte des vitres ; la transparence dit à quel point elles cachent l'habitacle.
const WINDOWS: Array[Color] = [
	Color(0.05, 0.08, 0.11, 0.42), Color(0.03, 0.03, 0.035, 0.72),
	Color(0.02, 0.02, 0.025, 0.92), Color(0.01, 0.01, 0.012, 0.997),
	Color(0.03, 0.16, 0.5, 0.62), Color(0.03, 0.3, 0.12, 0.62),
	Color(0.55, 0.27, 0.03, 0.62), Color(0.48, 0.02, 0.03, 0.62),
]
const DEFAULT_RIM: int = 9
const MAX_NUMBER: int = 99

var color: Color = Color(0.8, 0.1, 0.1)
var stripe: Stripe = Stripe.NONE
var stripe_tint: int = 0
var rim_tint: int = DEFAULT_RIM
## 0 = pas de numéro.
var number: int = 0
var finish: Finish = Finish.GLOSS
## Rang dans WINDOWS.
var window: int = 0


func to_dictionary() -> Dictionary:
	return {"color": color, "stripe": stripe, "stripe_tint": stripe_tint,
			"rim_tint": rim_tint, "number": number, "finish": finish,
			"window": window}


func apply_finish(material: StandardMaterial3D) -> void:
	ClearcoatPreset.remove(material)
	if SurfaceLook.is_realistic:
		var look: Vector4 = REAL_FINISHES[finish]
		material.metallic = look.x
		material.roughness = look.y
		if look.z > 0.0 and Clearcoat.current:
			Clearcoat.current.apply(material, look.z, look.w)
		return
	material.clearcoat = 1.0
	material.clearcoat_roughness = 0.5
	material.metallic = FINISHES[finish].x
	material.roughness = FINISHES[finish].y
	material.clearcoat_enabled = finish == Finish.PEARL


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
	livery.finish = _int(data, "finish", 0, Finish.size() - 1) as Finish
	livery.window = _int(data, "window", 0, WINDOWS.size() - 1)
	return livery


static func _int(data: Dictionary, key: String, fallback: int, highest: int) -> int:
	var value: Variant = data.get(key)
	return clampi(value, 0, highest) if value is int else fallback
