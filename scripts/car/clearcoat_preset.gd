class_name ClearcoatPreset
extends Resource
## État du vernis d'une carrosserie.

@export var display_name: String = ""
## Force du vernis, et flou de ses reflets : 0 = miroir.
@export_range(0.0, 1.0, 0.01) var clearcoat: float = 1.0
@export_range(0.0, 1.0, 0.01) var clearcoat_roughness: float = 0.04
## Rugosité minimale de la peinture : sous un vernis mat, elle brillerait encore.
@export_range(0.0, 1.0, 0.01) var paint_roughness: float = 0.0
## Usure : le rouge multiplie la force du vernis, le vert son flou. Facultative.
@export var wear: Texture2D
## Répétitions de l'usure par mètre.
@export_range(0.1, 10.0, 0.1) var wear_scale: float = 1.0


## `strength` et `roughness` : vernis de la finition choisie pour la voiture.
func apply(material: StandardMaterial3D, strength: float, roughness: float) -> void:
	material.clearcoat_enabled = true
	material.clearcoat = clearcoat * strength
	material.clearcoat_roughness = maxf(clearcoat_roughness, roughness)
	material.roughness = maxf(material.roughness, paint_roughness)
	material.clearcoat_texture = wear
	# Les pièces n'ont pas d'UV communes : l'usure est projetée dans le repère de la voiture.
	material.uv1_triplanar = wear != null
	material.uv1_scale = Vector3.ONE * (wear_scale if wear else 1.0)


static func remove(material: StandardMaterial3D) -> void:
	material.clearcoat_enabled = false
	material.clearcoat_texture = null
	material.uv1_triplanar = false
	material.uv1_scale = Vector3.ONE
