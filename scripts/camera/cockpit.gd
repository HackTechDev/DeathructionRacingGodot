class_name Cockpit
extends Node3D
## Poste de conduite vu par le pilote : volant qui tourne et compteurs qui fonctionnent.
## Le reste est le véritable habitacle de la voiture.

## Tours de volant par rapport à l'angle des roues.
const WHEEL_RATIO: float = 7.0
## Axe de la colonne de direction, et place du volant faute d'habitacle (m, depuis les yeux).
const WHEEL_AXIS: Vector3 = Vector3(0.0, -0.3746, 0.9272)
const WHEEL_GAP: Vector3 = Vector3(0.0, -0.26, 0.43)
## Place des compteurs devant leur plaque (m).
const GAUGES_GAP: Vector3 = Vector3(0.0, 0.006, -0.008)
const CLUSTER_DEPTH: float = 0.07
const FULL_SPEED: float = 280.0
## Course d'une aiguille, autour de la verticale (rad).
const SWEEP: float = deg_to_rad(250.0)
const FACE_SIZE: int = 256
const TICKS: int = 11
const MPS_TO_KMH: float = 3.6

static var _face: ImageTexture

var _car: Car

@onready var _wheel: Node3D = $SteeringWheel
@onready var _gauges: Node3D = $Gauges
@onready var _rpm_needle: Node3D = $Gauges/Rpm/Needle
@onready var _speed_needle: Node3D = $Gauges/Speed/Needle
@onready var _gear: Label3D = $Gauges/Rpm/Value
@onready var _speed: Label3D = $Gauges/Speed/Value


func setup(car: Car) -> void:
	_car = car
	var body: CarBody = car.get_node(^"Body")
	# Même échelle que la carrosserie, pour tomber en face de son tableau de bord.
	transform = body.transform
	var eye: Vector3 = body.cockpit_eye
	var has_dash: bool = CarInterior.has_dash(body)
	($Dash as Node3D).visible = not has_dash
	($Dash as Node3D).position = eye
	_wheel.position = eye + WHEEL_GAP
	_gauges.position = eye + ($Dash/Cluster as Node3D).position + GAUGES_GAP + Vector3.FORWARD * CLUSTER_DEPTH
	if has_dash:
		_wheel.position = (body.get_node(^"Interior/Wheel") as Node3D).position
		var dials: Node3D = body.get_node(^"Interior/Dials")
		_gauges.position = dials.position + GAUGES_GAP
		# La Chevalier a son propre affichage.
		_gauges.visible = dials.visible
	for face: String in ["Rpm/Face", "Speed/Face"]:
		((_gauges.get_node(face) as MeshInstance3D).material_override as StandardMaterial3D) \
				.albedo_texture = face_texture()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_wheel.basis = Basis(WHEEL_AXIS, -_car.steering * WHEEL_RATIO)
	var speed: float = absf(_car.forward_speed) * MPS_TO_KMH
	_rpm_needle.rotation.z = needle_angle(_car.drivetrain.rpm / _car.specs.max_rpm)
	_speed_needle.rotation.z = needle_angle(speed / FULL_SPEED)
	_gear.text = "R" if _car.drivetrain.gear == Drivetrain.REVERSE else str(_car.drivetrain.gear)
	_speed.text = str(roundi(speed))


## Angle d'une aiguille, verticale à mi-course. Elle tourne dans le sens des aiguilles d'une
## montre quand `share` va de 0 à 1.
static func needle_angle(share: float) -> float:
	return SWEEP * (0.5 - clampf(share, 0.0, 1.0))


## Cadran dessiné par le jeu : graduations, et fin de course en rouge.
static func face_texture() -> ImageTexture:
	if _face:
		return _face
	var image: Image = Image.create_empty(FACE_SIZE, FACE_SIZE, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2.ONE * (FACE_SIZE - 1) * 0.5
	for y: int in FACE_SIZE:
		for x: int in FACE_SIZE:
			var out: Vector2 = Vector2(x, y) - center
			var radius: float = out.length() / center.x
			if radius > 1.0:
				continue
			# 0 en haut, positif vers la droite.
			var share: float = atan2(out.x, -out.y) / SWEEP + 0.5
			var color: Color = Color(0.03, 0.035, 0.045)
			if radius > 0.94:
				color = Color(0.5, 0.52, 0.55)
			elif share > -0.01 and share < 1.01:
				var step: float = share * (TICKS - 1)
				var gap: float = absf(step - roundf(step)) * SWEEP / (TICKS - 1) * radius
				if radius > 0.72 and radius < 0.9 and gap < 0.022:
					color = Color(0.9, 0.9, 0.88)
				elif radius > 0.84 and radius < 0.9 and share > 0.87:
					color = Color(0.85, 0.12, 0.08)
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	_face = ImageTexture.create_from_image(image)
	return _face
