class_name Sun
extends DirectionalLight3D
## Soleil dont les ombres suivent la qualité graphique choisie.


func _ready() -> void:
	add_to_group(Settings.QUALITY_GROUP)
	apply_quality()


func apply_quality() -> void:
	shadow_enabled = Settings.quality != Settings.Quality.LOW
