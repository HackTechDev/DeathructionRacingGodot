@tool
class_name SurfaceType
extends Resource
## Effet d'un revêtement sur les pneus. Lu séparément sous chaque roue.

@export var display_name: String = ""
## Multiplie l'adhérence du pneu.
@export_range(0.05, 1.5, 0.01) var grip: float = 1.0
## Multiplie la résistance au roulement.
@export_range(0.0, 30.0, 0.1) var rolling_resistance: float = 1.0
