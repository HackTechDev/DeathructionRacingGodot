@tool
class_name ArenaObstacle
extends StaticBody3D
## Obstacle d'une arène. À placer librement sous le nœud `Obstacles`, à y = 0.

## Rayon dans lequel les fuyards évitent de passer.
@export_range(0.5, 20.0, 0.1, "suffix:m") var avoid_radius: float = 2.5
