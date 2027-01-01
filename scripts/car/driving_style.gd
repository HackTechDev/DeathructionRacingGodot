class_name DrivingStyle
extends RefCounted
## Conduite choisie dans les options, la même pour toutes les voitures : arcade, ou plus
## proche d'une simulation. Elle règle aussi la caméra de poursuite.

enum Kind { ARCADE, SIMULATION }

const NAMES: PackedStringArray = ["Arcade", "Simulation"]
## Sous-dossier des records et des fantômes. Ceux d'avant ce choix ont été établis en
## simulation : elle garde leur place.
const RECORD_FOLDERS: PackedStringArray = ["arcade/", ""]

static var choice: Kind = Kind.ARCADE:
	set(value):
		choice = value
		current = _simulation() if value == Kind.SIMULATION else DrivingStyle.new()
static var current: DrivingStyle = DrivingStyle.new()

# Les valeurs de départ sont celles de l'arcade.

## Angle de braquage conservé à très haute vitesse (°).
var min_steer_angle: float = 15.0
## Vitesse à laquelle l'angle a perdu la moitié de sa plage (m/s).
var steer_falloff_speed: float = 34.0
## Vitesse de rotation des roues directrices (°/s).
var steer_rate: float = 700.0
## Vivacité avec laquelle la voiture prend, puis garde, la rotation demandée au volant (1/s).
## 0 = sans aide : elle hésite et oscille en entrée de virage.
var turn_assist: float = 22.0
## Rotation visée, par rapport à celle que tiennent les pneus, à basse puis à haute vitesse.
## Au-delà, la voiture part en glisse.
var turn_margins: Vector2 = Vector2(1.15, 1.45)
## La même une fois le virage pris.
var settled_margin: float = 1.15
## Part d'adhérence restante, roue bloquée ou qui patine : en long, puis en travers.
var slide_grip: float = 0.95
var slide_side_grip: float = 0.85
## Part de l'effort en long retirée à l'adhérence latérale : bas = freiner ou accélérer en
## virage fait peu décrocher.
var grip_sharing: float = 0.45
## Part de l'adhérence disponible que l'ABS et l'antipatinage s'autorisent à utiliser.
var aids_grip_usage: float = 0.97
## Décélération ajoutée aux pneus, pédale de frein à fond, roues au sol (m/s²).
var brake_assist: float = 2.5

## Place de la caméra de poursuite, derrière et au-dessus de la voiture (m).
var camera_distance: float = 4.8
var camera_height: float = 1.6
## Champ de vision à l'arrêt, puis à pleine vitesse (°).
var fov_range: Vector2 = Vector2(70.0, 95.0)
## Vitesse où le champ de vision est le plus large (m/s).
var max_fov_speed: float = 40.0
## Vitesse où le bruit du vent est le plus fort (m/s).
var full_wind_speed: float = 40.0
## Recul à l'accélération, tremblement et traits de vitesse.
var has_speed_effects: bool = true
## Ampleur des mouvements de la caméra dynamique.
var camera_motion: float = 1.0


static func name_of(kind: Kind) -> String:
	return NAMES[kind]


static func restore(value: int) -> void:
	choice = clampi(value, 0, Kind.size() - 1) as Kind


static func _simulation() -> DrivingStyle:
	var style: DrivingStyle = DrivingStyle.new()
	style.min_steer_angle = 4.0
	style.steer_falloff_speed = 13.0
	style.steer_rate = 400.0
	style.turn_assist = 14.0
	style.turn_margins = Vector2(1.15, 1.3)
	style.settled_margin = 1.1
	style.slide_grip = 0.8
	style.slide_side_grip = 0.6
	style.grip_sharing = 1.0
	style.aids_grip_usage = 0.93
	style.brake_assist = 0.0
	style.camera_distance = 5.8
	style.camera_height = 2.3
	style.fov_range = Vector2(65.0, 80.0)
	style.max_fov_speed = 60.0
	style.full_wind_speed = 60.0
	style.has_speed_effects = false
	style.camera_motion = 0.5
	return style
