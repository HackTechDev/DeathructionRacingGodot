@tool
class_name SurfaceType
extends Resource
## Effet d'un revêtement sur les pneus. Lu séparément sous chaque roue.

@export var display_name: String = ""
## Multiplie l'adhérence du pneu.
@export_range(0.05, 1.5, 0.01) var grip: float = 1.0
## Multiplie la résistance au roulement.
@export_range(0.0, 30.0, 0.1) var rolling_resistance: float = 1.0
## Accélération donnée à la voiture vers son avant (m/s²).
@export_range(0.0, 60.0, 0.5) var push: float = 0.0
## Sol meuble, où mordent les pneus terre.
@export var is_loose: bool = false
@export_group("Effets")
## Couleur des traces laissées par un pneu qui glisse.
@export var mark_color: Color = Color(0.02, 0.02, 0.02)
@export var smoke_color: Color = Color(0.85, 0.85, 0.87)
