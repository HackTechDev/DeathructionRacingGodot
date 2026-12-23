class_name CarController
extends Node
## Source de commandes d'une voiture. Classe de base du joueur et de l'IA.

@warning_ignore("unused_signal")
signal respawn_requested

## Pédales et frein à main : 0 à 1.
var throttle: float = 0.0
var brake: float = 0.0
var handbrake: float = 0.0
## -1 = droite, 1 = gauche (même signe que VehicleBody3D.steering).
var steering: float = 0.0


## Appelée par la voiture à chaque tick physique.
func update(_car: Car, _delta: float) -> void:
	pass
