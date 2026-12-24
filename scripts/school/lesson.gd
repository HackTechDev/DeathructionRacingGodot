class_name Lesson
extends RefCounted
## Exercice de l'école de conduite : un parcours, une consigne et une condition de réussite.

enum Result { RUNNING, PASSED, FAILED }

const CONE: PackedScene = preload("res://scenes/props/cone.tscn")

var title: String
var instructions: String
## Départ de la voiture, dans le repère de l'arène.
var start: Transform3D = Transform3D.IDENTITY
## Ce qui a manqué, après un échec.
var advice: String = ""

var _car: Car
var _site: Node3D
var _touched: int = 0


## Installe le parcours dans `site`, un nœud vide.
func begin(car: Car, site: Node3D) -> void:
	_car = car
	_site = site
	_touched = 0
	advice = ""
	_build()


## À appeler à chaque tick physique.
func update(_delta: float) -> Result:
	return Result.RUNNING


## Avancement, sous la consigne.
func progress_text() -> String:
	return ""


func _build() -> void:
	pass


func _fail(reason: String) -> Result:
	advice = reason
	return Result.FAILED


func _place() -> Vector3:
	return _site.to_local(_car.global_position)


func _add_cone(place: Vector3) -> void:
	var cone: Breakable = CONE.instantiate()
	cone.position = place
	_site.add_child(cone)
	cone.broken.connect(func(_prop: Breakable, _velocity: Vector3) -> void: _touched += 1)


## Zone peinte au sol, et sa matière pour changer sa couleur.
func _add_zone(place: Transform3D, size: Vector2, color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(color, 0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = size
	plane.material = material
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = plane
	part.transform = place.translated(Vector3.UP * 0.03)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_site.add_child(part)
	return material
