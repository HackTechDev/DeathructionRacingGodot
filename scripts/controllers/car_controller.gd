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
## Vivacité du volant, par rapport à celle du modèle.
var steering_speed: float = 1.0
## Équipement des voitures qui en ont.
var boost: bool = false
var jump: bool = false
var fire: bool = false
## Bélier demandé : 1 = à gauche, -1 = à droite, 0 = aucun.
var ram: int = 0
## Boîte manuelle, et changement demandé à ce tick : 1 monte, -1 descend.
var is_manual: bool = false
var shift: int = 0
## Arme choisie à l'atelier.
var gadget: bool = false


## Appelée par la voiture à chaque tick physique.
func update(_car: Car, _delta: float) -> void:
	pass
