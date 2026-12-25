class_name Achievement
extends RefCounted
## Défi : atteindre une valeur dans une statistique.

var title: String
var description: String
var stat: StringName
var goal: float
## Décoration débloquée à l'atelier.
var reward: Reward


func _init(
		new_title: String, new_description: String, new_stat: StringName, new_goal: float,
		kind: Reward.Kind, index: int
) -> void:
	title = new_title
	description = new_description
	stat = new_stat
	goal = new_goal
	reward = Reward.new(kind, index)


func is_done() -> bool:
	return PlayerStats.value(stat) >= goal


## De 0 à 1.
func progress() -> float:
	return clampf(PlayerStats.value(stat) / goal, 0.0, 1.0)


static func all() -> Array[Achievement]:
	return [
		Achievement.new("Premier sang", "Détruire une voiture", &"wrecks", 1.0,
				Reward.Kind.TINT, 14),
		Achievement.new("Ferrailleur", "Détruire 25 voitures", &"wrecks", 25.0,
				Reward.Kind.STRIPE, CarLivery.Stripe.FLAMES),
		Achievement.new("Casse automobile", "Détruire 200 voitures", &"wrecks", 200.0,
				Reward.Kind.STRIPE, CarLivery.Stripe.ZEBRA),
		Achievement.new("Sur la plus haute marche", "Gagner une partie", &"victories", 1.0,
				Reward.Kind.TINT, 10),
		Achievement.new("Collectionneur de coupes", "Gagner 20 parties", &"victories", 20.0,
				Reward.Kind.FINISH, CarLivery.Finish.PEARL),
		Achievement.new("Chronophage", "Battre 10 records", &"records", 10.0,
				Reward.Kind.TINT, 12),
		Achievement.new("Pied au plancher", "Dépasser 200 km/h", &"top_speed", 200.0,
				Reward.Kind.STRIPE, CarLivery.Stripe.ARROWS),
		Achievement.new("Grand voyageur", "Parcourir 100 km", &"kilometers", 100.0,
				Reward.Kind.FINISH, CarLivery.Finish.SATIN),
		Achievement.new("Tricycle", "Perdre 5 roues", &"wheels_lost", 5.0,
				Reward.Kind.TINT, 13),
		Achievement.new("Tête brûlée", "Se faire détruire 10 fois", &"own_wrecks", 10.0,
				Reward.Kind.FINISH, CarLivery.Finish.MATTE),
		Achievement.new("Éléphant, porcelaine", "Pulvériser 100 objets", &"props", 100.0,
				Reward.Kind.TINT, 16),
		Achievement.new("Voiture volante", "Sauter 25 fois", &"jumps", 25.0,
				Reward.Kind.TINT, 11),
		Achievement.new("Champion", "Remporter un championnat", &"titles", 1.0,
				Reward.Kind.FINISH, CarLivery.Finish.CHROME),
		Achievement.new("Permis en poche", "Réussir les cinq leçons de l'école", &"lessons", 5.0,
				Reward.Kind.STRIPE, CarLivery.Stripe.STAR),
		Achievement.new("Vaut de l'or", "Décrocher une médaille d'or", &"gold_medals", 1.0,
				Reward.Kind.TINT, 17),
		Achievement.new("Tout en travers", "Réussir un dérapage de 1000 points", &"best_drift", 1000.0,
				Reward.Kind.STRIPE, CarLivery.Stripe.BOLT),
		Achievement.new("Fumée blanche", "Cumuler 50 000 points de dérapage", &"drift", 50000.0,
				Reward.Kind.TINT, 15),
		Achievement.new("Ornithologue", "Trouver les 20 flamants d'Ocean Drive", &"flamingos", 20.0,
				Reward.Kind.TINT, 18),
	]
