class_name AIProfile
extends Resource
## Caractère d'un pilote IA. Ne modifie que sa conduite, jamais la physique de sa voiture.

## Effet du décalage de difficulté sur le sang-froid.
const COMPOSURE_SCALE: float = 2.5

@export var display_name: String = "IA"
@export var color: Color = Color(0.1, 0.3, 0.8)
@export_range(0, 99) var race_number: int = 0
@export var stripe: CarLivery.Stripe = CarLivery.Stripe.NONE
@export_enum("Blanc", "Noir", "Rouge", "Bleu", "Vert", "Jaune", "Orange", "Rose", "Or", "Acier")
var stripe_tint: int = 0
## Voiture du pilote. Vide = celle de la scène.
@export var car: CarSpecs

@export_group("Niveau")
## Part de l'adhérence utilisée en virage.
@export_range(0.5, 1.0, 0.01) var cornering_usage: float = 0.9
## Part de l'adhérence utilisée au freinage.
@export_range(0.4, 1.0, 0.01) var braking_usage: float = 0.75
## Vitesse d'appui sur l'accélérateur, par seconde.
@export_range(0.5, 10.0, 0.1) var throttle_rate: float = 3.0
## Sang-froid : 1 = ne se trompe jamais, 0 = craque dès qu'on le talonne.
@export_range(0.0, 1.0, 0.01) var composure: float = 0.6

## Allure de promenade, à ne pas dépasser. 0 = aussi vite que possible.
@export_range(0.0, 60.0, 0.5, "suffix:m/s") var cruise_speed: float = 0.0

@export_group("Trajectoire")
## 0 = milieu de piste, 1 = toute la largeur utile.
@export_range(0.0, 1.0, 0.01) var line_amplitude: float = 0.9
## Décalage constant, positif vers la gauche.
@export_range(-2.0, 2.0, 0.1, "suffix:m") var line_offset: float = 0.0
## Voie suivie, en part de la demi-largeur de la route : -1 = tout à droite. S'ajoute au reste.
@export_range(-1.0, 1.0, 0.05) var lane: float = 0.0


func livery() -> CarLivery:
	var result: CarLivery = CarLivery.new()
	result.color = color
	result.number = race_number
	result.stripe = stripe
	result.stripe_tint = stripe_tint
	return result


## Copie du pilote, plus rapide (décalage positif) ou plus lente.
func adjusted(offset: float) -> AIProfile:
	var copy: AIProfile = duplicate()
	copy.cornering_usage = clampf(cornering_usage + offset, 0.5, 0.97)
	copy.braking_usage = clampf(braking_usage + offset, 0.4, 0.9)
	copy.composure = clampf(composure + offset * COMPOSURE_SCALE, 0.0, 1.0)
	return copy
