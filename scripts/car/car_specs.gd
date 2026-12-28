class_name CarSpecs
extends Resource
## Tous les réglages physiques d'une voiture. Unités SI sauf mention contraire.

## Dessins de jante. Enregistrés par leur rang : ajouter à la fin.
enum RimStyle { STAR, STEEL, MULTI, FIVE, TWIN, BEADLOCK, TRUCK, TURBINE, BOWL, BLADES }

## Prix au garage du championnat. 0 = offerte au départ.
@export_range(0, 50000, 100, "suffix:€") var price: int = 0

@export_group("Présentation")
@export var display_name: String = "Voiture"
@export_multiline var description: String = ""
## Carrosserie, à la racine de type CarBody. Vide = celle de `car.tscn`.
@export var body_scene: PackedScene
## Échelle de la carrosserie et de ses collisions. Les essieux se règlent dans Châssis.
@export var body_scale: Vector3 = Vector3.ONE
@export var has_wing: bool = true
## Peinture d'origine, tant que le joueur n'en a pas choisi une autre à l'atelier.
@export var factory_color: Color = Color(0.8, 0.1, 0.1)

@export_group("Châssis")
@export_range(500.0, 3000.0, 10.0, "suffix:kg") var mass: float = 1200.0
## Hauteur du centre de gravité au-dessus du sol. Plus bas = moins de roulis.
@export_range(0.2, 1.0, 0.01, "suffix:m") var center_of_mass_height: float = 0.42
## Part du poids sur l'essieu avant.
@export_range(0.35, 0.65, 0.01) var front_weight_ratio: float = 0.5
@export_range(1.5, 4.0, 0.01, "suffix:m") var wheelbase: float = 2.6
@export_range(1.0, 2.2, 0.01, "suffix:m") var track_width: float = 1.6
## Moments d'inertie : tangage (x), lacet (y), roulis (z).
@export var inertia: Vector3 = Vector3(1700.0, 1800.0, 500.0)

@export_group("Moteur")
@export_range(50.0, 1000.0, 5.0, "suffix:N·m") var max_torque: float = 330.0
## Fraction du couple maximal (y) selon régime / régime maximal (x).
@export var torque_curve: Curve
## Hauteur du son du moteur : plus bas = plus gros moteur.
@export_range(0.4, 2.0, 0.05) var engine_sound_pitch: float = 1.0
@export var idle_rpm: float = 900.0
@export var max_rpm: float = 7000.0
## Régime maintenu par l'embrayage au démarrage, pleins gaz.
@export var launch_rpm: float = 3500.0
## Couple de frein moteur au régime maximal, accélérateur relâché.
@export_range(0.0, 200.0, 1.0, "suffix:N·m") var engine_brake_torque: float = 70.0
## Plus haute = régime plus lent à monter, et roues motrices plus stables.
@export_range(0.02, 0.5, 0.01, "suffix:kg·m²") var engine_inertia: float = 0.12

@export_group("Transmission")
## Part du couple envoyée à l'avant : 0 = propulsion, 1 = traction, entre les deux = 4 roues.
@export_range(0.0, 1.0, 0.05) var front_drive_ratio: float = 0.0
## Couple maximal transféré à la roue la plus lente d'un essieu.
@export_range(0.0, 1500.0, 10.0, "suffix:N·m") var differential_lock: float = 250.0
@export var gear_ratios: Array[float] = [3.2, 2.15, 1.55, 1.18, 0.94]
@export var reverse_ratio: float = 3.0
@export var final_drive: float = 3.7
@export_range(0.5, 1.0, 0.01) var efficiency: float = 0.9
@export_range(0.0, 1.0, 0.01, "suffix:s") var shift_time: float = 0.2
## Régimes de passage : x à faible charge, y pleins gaz.
@export var upshift_rpm: Vector2 = Vector2(3800.0, 6700.0)
@export var downshift_rpm: Vector2 = Vector2(1700.0, 4000.0)

@export_group("Freins")
## Force totale demandée aux 4 roues, pédale à fond.
@export_range(0.0, 40000.0, 100.0, "suffix:N") var brake_force: float = 17000.0
@export_range(0.0, 1.0, 0.01) var front_brake_ratio: float = 0.62
## Force totale du frein à main, sur les roues arrière.
@export_range(0.0, 20000.0, 100.0, "suffix:N") var handbrake_force: float = 12000.0
@export_range(0.0, 0.05, 0.001) var rolling_resistance: float = 0.013

@export_group("Direction")
@export_range(5.0, 50.0, 0.5, "suffix:°") var max_steer_angle: float = 34.0
## Angle maximal conservé à très haute vitesse.
@export_range(1.0, 15.0, 0.1, "suffix:°") var min_steer_angle: float = 15.0
## Vitesse à laquelle l'angle a perdu la moitié de sa plage.
@export_range(5.0, 60.0, 0.5, "suffix:m/s") var steer_falloff_speed: float = 34.0
## Vitesse de rotation des roues directrices.
@export_range(20.0, 1000.0, 5.0, "suffix:°/s") var steer_rate: float = 700.0
## Vivacité avec laquelle la voiture prend, puis garde, la rotation demandée au volant.
## 0 = sans aide : elle hésite et oscille en entrée de virage.
@export_range(0.0, 30.0, 0.5, "suffix:1/s") var turn_assist: float = 22.0

@export_group("Suspension")
@export_range(0.1, 0.6, 0.01, "suffix:m") var suspension_rest_length: float = 0.25
@export_range(0.05, 0.4, 0.01, "suffix:m") var suspension_travel: float = 0.18
@export_range(10.0, 200.0, 1.0) var front_stiffness: float = 48.0
@export_range(10.0, 200.0, 1.0) var rear_stiffness: float = 45.0
## 1 = amortissement critique.
@export_range(0.05, 1.0, 0.01) var compression_damping: float = 0.4
@export_range(0.05, 1.0, 0.01) var rebound_damping: float = 0.55

@export_group("Pneus")
@export_range(0.2, 0.6, 0.01, "suffix:m") var wheel_radius: float = 0.33
## Largeur visible des pneus : avant (x), arrière (y).
@export var tire_width: Vector2 = Vector2(0.24, 0.24)
@export var rim_style: RimStyle = RimStyle.STAR
@export_range(0.3, 5.0, 0.1, "suffix:kg·m²") var wheel_inertia: float = 1.2
## Glissement où le pneu donne son maximum : 0,1 = la roue tourne 10 % trop vite.
@export_range(0.03, 0.3, 0.01) var tire_peak_slip: float = 0.1
## Adhérence (coefficient de friction). Avant < arrière = sous-virage.
@export_range(0.1, 3.0, 0.01) var front_grip: float = 1.1
@export_range(0.1, 3.0, 0.01) var rear_grip: float = 1.2
## Souplesse latérale : plus haut = plus de dérive avant la limite, et plus de roulis.
@export_range(0.1, 1.5, 0.05) var front_softness: float = 0.7
@export_range(0.1, 1.5, 0.05) var rear_softness: float = 0.6
## Part d'adhérence restante, roue bloquée ou qui patine : en long, puis en travers.
@export_range(0.3, 1.0, 0.01) var slide_grip: float = 0.95
@export_range(0.45, 1.0, 0.01) var slide_side_grip: float = 0.85

@export_group("Aérodynamique")
## Force = coefficient × vitesse².
@export_range(0.0, 3.0, 0.01) var drag_coefficient: float = 0.42
## Part de la traînée supprimée au plus près derrière une autre voiture.
@export_range(0.0, 0.8, 0.05) var slipstream_effect: float = 0.45
@export_range(0.0, 5.0, 0.01) var downforce_coefficient: float = 0.8
@export_range(0.0, 1.0, 0.01) var front_downforce_ratio: float = 0.45

@export_group("Solidité")
## Dégâts par m/s de choc au-delà de la tolérance. Plus haut = plus fragile.
@export_range(0.0, 0.2, 0.005) var fragility: float = 0.04
## Choc encaissé sans dommage.
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var impact_tolerance: float = 2.0

## Fragilité des flancs par rapport à l'avant et à l'arrière. Divise aussi leur tolérance.
@export_range(1.0, 5.0, 0.1) var side_weakness: float = 2.2
## Dégâts par mètre de frottement contre un mur ou une voiture.
@export_range(0.0, 0.02, 0.0005) var scrape_fragility: float = 0.003
## Tôle froissée et pièces arrachées par m/s de choc, quel que soit le mode de jeu.
## 0 = elles suivent les dégâts réels.
@export_range(0.0, 0.2, 0.005) var shedding: float = 0.0

## Dégâts reçus près d'une roue qui l'arrachent.
@export_range(0.1, 5.0, 0.05) var wheel_strength: float = 0.8

@export_group("Équipement")
## Poussée du turbo. 0 = pas de turbo.
@export_range(0.0, 60000.0, 500.0, "suffix:N") var boost_force: float = 0.0
@export_range(0.5, 20.0, 0.1, "suffix:s") var boost_duration: float = 3.0
@export_range(0.5, 60.0, 0.5, "suffix:s") var boost_recharge_time: float = 10.0
## Vitesse verticale donnée par un saut. 0 = pas de saut.
@export_range(0.0, 12.0, 0.1, "suffix:m/s") var jump_speed: float = 0.0
@export_range(0.5, 60.0, 0.5, "suffix:s") var jump_recharge_time: float = 6.0
## Dégâts d'une balle de la mitrailleuse. 0 = pas d'arme.
@export_range(0.0, 0.2, 0.001) var bullet_damage: float = 0.0
## Poussée du bélier latéral sur la voiture d'à côté. 0 = pas de bélier.
@export_range(0.0, 40000.0, 500.0, "suffix:N·s") var ram_impulse: float = 0.0
@export_range(0.5, 60.0, 0.5, "suffix:s") var ram_recharge_time: float = 5.0
## Arme que l'atelier ne propose que pour ce modèle.
@export var house_weapon: HouseWeapon.Kind = HouseWeapon.Kind.NONE

@export_group("Aides")
@export var abs_enabled: bool = true
@export var traction_control_enabled: bool = true
## Part de l'adhérence disponible que les aides s'autorisent à utiliser.
@export_range(0.5, 1.0, 0.01) var aids_grip_usage: float = 0.97

## Modèle d'origine d'une voiture réglée par le joueur, sinon vide.
var model: CarSpecs


func factory_livery() -> CarLivery:
	var livery: CarLivery = CarLivery.new()
	livery.color = factory_color
	return livery


## Angle de braquage maximal (radians) à une vitesse donnée (m/s).
func steer_limit(speed: float) -> float:
	var ratio: float = speed / steer_falloff_speed
	return deg_to_rad(lerpf(min_steer_angle, max_steer_angle, 1.0 / (1.0 + ratio * ratio)))


## Couple moteur pleins gaz (N·m) à un régime donné.
func torque_at(rpm: float) -> float:
	if rpm >= max_rpm:
		return 0.0
	var fraction: float = torque_curve.sample_baked(rpm / max_rpm) if torque_curve else 1.0
	return max_torque * fraction
