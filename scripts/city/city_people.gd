@tool
class_name CityPeople
extends RefCounted
## Habitants et vacanciers. Debout, pieds à l'origine, regard vers +Z. La peau et une couleur de
## vêtement changent d'un exemplaire à l'autre ; `walker.gdshader` fait marcher les promeneurs.

const TINTED: SceneryModel.Finish = SceneryModel.Finish.TINTED
const SKIN: SceneryModel.Finish = SceneryModel.Finish.SKIN
const PAINT: SceneryModel.Finish = SceneryModel.Finish.PAINT
const WHITE: Color = Color(0.95, 0.94, 0.92)
const DARK: Color = Color(0.07, 0.07, 0.09)
const DENIM: Color = Color(0.25, 0.36, 0.55)
const KHAKI: Color = Color(0.74, 0.66, 0.5)
const HAIRS: PackedColorArray = [
	Color(0.12, 0.08, 0.06), Color(0.75, 0.55, 0.25), Color(0.4, 0.2, 0.1), Color(0.75, 0.74, 0.72)]

## Promeneurs des trottoirs.
enum Walker { TOURIST, DRESS, DETECTIVE, PARTNER, BUSINESS, JOGGER, SKATER, GRANNY, CHILD, OFFICER, DOG_WALKER, STEREO }
## Ceux de la plage, puis ceux qui ne marchent pas.
enum Beach { SURFER, SWIMMER, STROLLER }
## Façon de bouger : sur place, le long du trottoir, ou en travers de la rue au feu.
enum Gait { STILL, STROLLING, CROSSING }
enum Idle { SUNBATHER, READER, DINERS, SAX, VENDOR, TALKERS }

static var _known: Dictionary[StringName, ArrayMesh] = {}
static var _materials: Dictionary[Gait, ShaderMaterial] = {}
## Temps de marche écoulé, qui s'accélère sous l'orage (s).
static var _walk_time: float = 0.0


static func walker(kind: Walker, gait: Gait = Gait.STROLLING) -> ArrayMesh:
	return _once(StringName("walker%d-%d" % [kind, gait]), gait, _dress_walker.bind(kind))


static func _dress_walker(model: SceneryModel, kind: Walker) -> void:
	match kind:
		Walker.TOURIST:
			# Chemise à fleurs, bob, sandales et appareil photo.
			_legs(model, KHAKI, true, Color(0.5, 0.35, 0.2))
			_torso(model, Color.WHITE, TINTED, 0.25)
			_arms(model, Color.WHITE, TINTED, 0.4)
			for i: int in 5:
				model.box(Vector3(0.08, 0.08, 0.02), Vector3(-0.14 + 0.07 * i, 1.05 + 0.12 * (i % 3), 0.15), WHITE)
			_head(model, HAIRS[2])
			model.tube(0.2, 0.13, 0.13, 10, Vector3(0.0, 1.79, 0.0), WHITE)
			model.box(Vector3(0.17, 0.11, 0.09), Vector3(0.0, 1.2, 0.2), DARK)
			model.tube(0.04, 0.04, 0.07, 8, Vector3(0.0, 1.2, 0.27), Color(0.3, 0.35, 0.4), PAINT, Vector3(PI * 0.5, 0.0, 0.0))
		Walker.DRESS:
			# Robe d'été, capeline et sac.
			_legs(model, Color.WHITE, true, Color(0.85, 0.2, 0.4), SKIN)
			model.tube(0.3, 0.15, 0.62, 10, Vector3(0.0, 0.82, 0.0), Color.WHITE, TINTED)
			_torso(model, Color.WHITE, TINTED, 0.0, 0.86)
			_arms(model, Color.WHITE, SKIN, 0.0)
			_head(model, HAIRS[1], true)
			model.tube(0.33, 0.33, 0.02, 14, Vector3(0.0, 1.74, 0.0), Color(0.93, 0.82, 0.55))
			model.tube(0.15, 0.12, 0.12, 10, Vector3(0.0, 1.8, 0.0), Color(0.93, 0.82, 0.55))
			model.box(Vector3(0.09, 0.22, 0.26), Vector3(0.34, 0.9, 0.02), Color(0.85, 0.2, 0.4))
		Walker.DETECTIVE:
			# Veste blanche aux manches relevées, tee-shirt pastel, lunettes noires.
			_legs(model, WHITE, false, KHAKI.darkened(0.3))
			_torso(model, WHITE, PAINT, 0.14)
			model.box(Vector3(0.16, 0.5, 0.03), Vector3(0.0, 1.22, 0.145), Color.WHITE, TINTED)
			for side: float in [1.0, -1.0] as Array[float]:
				model.box(Vector3(0.07, 0.34, 0.02), Vector3(side * 0.11, 1.28, 0.16), WHITE.darkened(0.12), PAINT,
						Vector3(0.0, 0.0, side * 0.2))
			_arms(model, WHITE, PAINT, 0.62)
			_head(model, HAIRS[1])
			_shades(model)
		Walker.PARTNER:
			# Costume croisé, cravate fine et moustache.
			var suit: Color = Color(0.32, 0.3, 0.42)
			_legs(model, suit, false, DARK)
			_torso(model, suit, PAINT, 0.12)
			model.box(Vector3(0.13, 0.34, 0.03), Vector3(0.0, 1.3, 0.145), Color.WHITE, TINTED)
			model.box(Vector3(0.05, 0.32, 0.02), Vector3(0.0, 1.29, 0.165), DARK)
			_arms(model, suit, PAINT, 1.0)
			_head(model, HAIRS[0])
			_shades(model)
		Walker.BUSINESS:
			# Tailleur, chignon et mallette.
			var suit: Color = Color(0.75, 0.25, 0.35)
			_legs(model, Color.WHITE, true, DARK, SKIN)
			model.box(Vector3(0.36, 0.42, 0.24), Vector3(0.0, 0.8, 0.0), Color.WHITE, TINTED)
			_torso(model, Color.WHITE, TINTED, 0.05)
			model.box(Vector3(0.1, 0.3, 0.02), Vector3(0.0, 1.3, 0.145), WHITE)
			for side: float in [1.0, -1.0] as Array[float]:
				model.box(Vector3(0.16, 0.07, 0.2), Vector3(side * 0.22, 1.45, 0.0), Color.WHITE, TINTED)
			_arms(model, Color.WHITE, TINTED, 1.0)
			_head(model, HAIRS[2])
			model.ball(0.07, 0.14, 6, Vector3(0.0, 1.76, -0.12), HAIRS[2])
			model.box(Vector3(0.1, 0.27, 0.38), Vector3(-0.33, 0.68, 0.04), suit.darkened(0.6))
		Walker.JOGGER:
			# Bandeau, short court et chaussettes hautes.
			_legs(model, Color.WHITE, true, WHITE, TINTED, 0.72)
			for side: float in [1.0, -1.0] as Array[float]:
				model.tube(0.066, 0.07, 0.26, 7, Vector3(side * 0.1, 0.24, 0.0), WHITE)
			_torso(model, Color.WHITE, TINTED, 0.0)
			model.box(Vector3(0.43, 0.06, 0.25), Vector3(0.0, 1.22, 0.0), WHITE)
			_arms(model, Color.WHITE, SKIN, 0.0, 0.3)
			_head(model, HAIRS[2])
			model.tube(0.133, 0.133, 0.05, 10, Vector3(0.0, 1.7, 0.0), Color(1.0, 0.25, 0.5))
		Walker.SKATER:
			# Patins à roulettes, justaucorps et baladeur.
			_legs(model, Color(0.2, 0.75, 0.8), false, WHITE)
			for side: float in [1.0, -1.0] as Array[float]:
				for z: float in [-0.08, 0.14] as Array[float]:
					model.tube(0.045, 0.045, 0.12, 8, Vector3(side * 0.1, 0.02, z), Color(1.0, 0.3, 0.5), PAINT,
							Vector3(0.0, 0.0, PI * 0.5))
				model.tube(0.075, 0.075, 0.09, 8, Vector3(side * 0.1, 0.5, 0.03), DARK)
			_torso(model, Color.WHITE, TINTED, 0.0)
			_arms(model, Color.WHITE, SKIN, 0.0, 0.25)
			_head(model, HAIRS[1], true)
			_headphones(model)
		Walker.GRANNY:
			# Cardigan, jupe longue, cheveux gris et canne.
			_legs(model, Color.WHITE, true, DARK, SKIN)
			model.tube(0.25, 0.19, 0.72, 9, Vector3(0.0, 0.64, 0.0), Color(0.45, 0.4, 0.55))
			_torso(model, Color.WHITE, TINTED, 0.0)
			_arms(model, Color.WHITE, TINTED, 1.0)
			_head(model, HAIRS[3])
			model.ball(0.16, 0.24, 8, Vector3(0.0, 1.73, -0.04), HAIRS[3])
			model.beam(Vector3(0.36, 0.86, 0.12), Vector3(0.38, 0.02, 0.24), 0.03, Color(0.4, 0.25, 0.14))
		Walker.CHILD:
			# Casquette, et ballon gonflé à l'hélium.
			var small: SceneryModel = SceneryModel.new()
			_legs(small, DENIM, true, Color(0.9, 0.2, 0.2))
			_torso(small, Color.WHITE, TINTED, 0.0)
			small.box(Vector3(0.43, 0.08, 0.25), Vector3(0.0, 1.2, 0.0), WHITE)
			_arms(small, Color.WHITE, TINTED, 0.4)
			_head(small, HAIRS[2])
			small.ball(0.14, 0.18, 8, Vector3(0.0, 1.74, 0.0), Color(0.9, 0.2, 0.2))
			small.box(Vector3(0.17, 0.02, 0.14), Vector3(0.0, 1.74, 0.18), Color(0.9, 0.2, 0.2))
			small.beam(Vector3(0.29, 0.86, 0.05), Vector3(0.42, 2.6, 0.0), 0.012, WHITE)
			small.ball(0.24, 0.56, 9, Vector3(0.42, 2.85, 0.0), Color.WHITE, TINTED)
			model.add_model(small, Transform3D(Basis.from_scale(Vector3.ONE * 0.68), Vector3.ZERO))
		Walker.OFFICER:
			var uniform: Color = Color(0.12, 0.17, 0.32)
			_legs(model, uniform, false, DARK)
			_torso(model, uniform.lightened(0.25), PAINT, 0.0)
			model.box(Vector3(0.44, 0.07, 0.27), Vector3(0.0, 0.92, 0.0), DARK)
			model.box(Vector3(0.09, 0.16, 0.12), Vector3(-0.25, 0.86, 0.0), DARK)
			model.box(Vector3(0.07, 0.08, 0.02), Vector3(0.11, 1.34, 0.15), Color(0.95, 0.8, 0.3))
			_arms(model, uniform.lightened(0.25), PAINT, 0.4)
			_head(model, HAIRS[0])
			_shades(model)
			model.tube(0.13, 0.18, 0.1, 10, Vector3(0.0, 1.79, -0.01), uniform)
			model.box(Vector3(0.2, 0.02, 0.12), Vector3(0.0, 1.75, 0.15), DARK)
		Walker.DOG_WALKER:
			_legs(model, DENIM, false, WHITE)
			_torso(model, Color.WHITE, TINTED, 0.1)
			_arms(model, Color.WHITE, TINTED, 1.0)
			_head(model, HAIRS[1], true)
			_dog(model, Vector3(0.45, 0.0, 0.95))
			model.beam(Vector3(0.3, 0.86, 0.06), Vector3(0.45, 0.5, 0.85), 0.018, Color(0.85, 0.15, 0.2))
		Walker.STEREO:
			# Survêtement et gros poste sur l'épaule.
			_legs(model, Color.WHITE, false, WHITE, TINTED)
			_torso(model, Color.WHITE, TINTED, 0.06)
			for side: float in [1.0, -1.0] as Array[float]:
				model.box(Vector3(0.02, 0.8, 0.05), Vector3(side * 0.175, 0.5, 0.0), WHITE)
			_arms(model, Color.WHITE, TINTED, 1.0)
			_head(model, HAIRS[0])
			model.ball(0.19, 0.3, 8, Vector3(0.0, 1.73, -0.02), HAIRS[0])
			model.box(Vector3(0.18, 0.3, 0.6), Vector3(0.3, 1.66, 0.0), Color(0.6, 0.62, 0.66))
			for z: float in [-0.18, 0.18] as Array[float]:
				model.tube(0.1, 0.1, 0.02, 10, Vector3(0.4, 1.64, z), DARK, PAINT, Vector3(0.0, 0.0, PI * 0.5))


static func beachgoer(kind: Beach) -> ArrayMesh:
	return _once(StringName("beach%d" % kind), Gait.STROLLING, _dress_beachgoer.bind(kind))


static func _dress_beachgoer(model: SceneryModel, kind: Beach) -> void:
	match kind:
		Beach.SURFER:
			_legs(model, Color.WHITE, true, Color.WHITE, TINTED, 0.55, SKIN)
			_torso(model, Color.WHITE, SKIN, 0.0)
			_arms(model, Color.WHITE, SKIN, 0.0)
			_head(model, HAIRS[1])
			# Planche sous le bras.
			var board: SceneryModel = SceneryModel.new()
			board.ball(0.28, 2.2, 10, Vector3.ZERO, Color.WHITE, TINTED)
			model.add_model(board, Transform3D(Basis.from_scale(Vector3(0.14, 1.0, 1.0)), Vector3(0.42, 1.15, 0.0)))
			model.box(Vector3(0.02, 0.18, 0.12), Vector3(0.47, 0.3, 0.0), DARK)
		Beach.SWIMMER:
			_legs(model, Color.WHITE, true, Color.WHITE, SKIN, 0.8, SKIN)
			model.box(Vector3(0.35, 0.18, 0.23), Vector3(0.0, 0.9, 0.0), Color.WHITE, TINTED)
			_torso(model, Color.WHITE, SKIN, 0.0, 0.88)
			model.box(Vector3(0.36, 0.13, 0.24), Vector3(0.0, 1.31, 0.02), Color.WHITE, TINTED)
			_arms(model, Color.WHITE, SKIN, 0.0)
			_head(model, HAIRS[2], true)
			_shades(model)
		Beach.STROLLER:
			_legs(model, Color.WHITE, true, Color.WHITE, TINTED, 0.55, SKIN)
			_torso(model, WHITE, PAINT, 0.22)
			_arms(model, WHITE, PAINT, 0.4)
			_head(model, HAIRS[0])
			model.tube(0.25, 0.25, 0.02, 12, Vector3(0.0, 1.75, 0.0), Color(0.9, 0.78, 0.5))
			model.tube(0.14, 0.12, 0.1, 10, Vector3(0.0, 1.8, 0.0), Color(0.9, 0.78, 0.5))


static func idler(kind: Idle) -> ArrayMesh:
	return _once(StringName("idle%d" % kind), Gait.STILL, _dress_idler.bind(kind))


static func _dress_idler(model: SceneryModel, kind: Idle) -> void:
	match kind:
		Idle.SUNBATHER, Idle.READER:
			# Allongé sur une serviette, tête vers -Z.
			model.box(Vector3(0.95, 0.03, 2.0), Vector3(0.0, 0.03, 0.0), Color.WHITE, TINTED)
			for i: int in 4:
				model.box(Vector3(0.97, 0.032, 0.12), Vector3(0.0, 0.03, -0.75 + i * 0.5), WHITE)
			for side: float in [1.0, -1.0] as Array[float]:
				model.beam(Vector3(side * 0.1, 0.13, 0.05), Vector3(side * 0.12, 0.1, 0.85), 0.12, Color.WHITE, SKIN)
				model.beam(Vector3(side * 0.24, 0.14, -0.5), Vector3(side * 0.34, 0.09, 0.0), 0.08, Color.WHITE, SKIN)
			model.box(Vector3(0.38, 0.17, 0.6), Vector3(0.0, 0.14, -0.28), Color.WHITE, SKIN)
			model.box(Vector3(0.37, 0.18, 0.18), Vector3(0.0, 0.14, 0.0), Color(0.95, 0.3, 0.5))
			model.ball(0.11, 0.24, 8, Vector3(0.0, 0.17, -0.74), Color.WHITE, SKIN)
			model.ball(0.125, 0.2, 8, Vector3(0.0, 0.17, -0.8), HAIRS[kind % 2])
			model.box(Vector3(0.24, 0.26, 0.4), Vector3(0.72, 0.15, -0.6), Color(0.2, 0.6, 0.8))
			model.box(Vector3(0.25, 0.05, 0.41), Vector3(0.72, 0.3, -0.6), WHITE)
			if kind == Idle.READER:
				model.box(Vector3(0.3, 0.02, 0.22), Vector3(0.0, 0.42, -0.5), WHITE, PAINT, Vector3(1.0, 0.0, 0.0))
		Idle.DINERS:
			# Deux clients attablés sous un parasol.
			model.tube(0.45, 0.45, 0.04, 14, Vector3(0.0, 0.74, 0.0), WHITE)
			model.tube(0.04, 0.04, 0.74, 8, Vector3(0.0, 0.37, 0.0), DARK)
			model.tube(0.03, 0.03, 2.4, 8, Vector3(0.0, 1.2, 0.0), WHITE)
			model.tube(1.35, 0.0, 0.45, 8, Vector3(0.0, 2.4, 0.0), Color.WHITE, TINTED)
			for side: float in [1.0, -1.0] as Array[float]:
				_sitter(model, Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * 0.85, 0.0, 0.0)),
						HAIRS[1 if side > 0.0 else 0])
				model.tube(0.035, 0.05, 0.16, 7, Vector3(side * 0.22, 0.84, 0.1), Color(1.0, 0.55, 0.2),
						SceneryModel.Finish.LAMP)
		Idle.SAX:
			# Saxophoniste et son étui ouvert.
			_legs(model, DARK, false, DARK)
			_torso(model, Color.WHITE, TINTED, 0.12)
			_head(model, HAIRS[0])
			_shades(model)
			model.tube(0.19, 0.13, 0.1, 10, Vector3(0.0, 1.79, 0.0), DARK)
			for side: float in [1.0, -1.0] as Array[float]:
				model.beam(Vector3(side * 0.25, 1.4, 0.0), Vector3(side * 0.27, 1.12, 0.12), 0.1, Color.WHITE, TINTED)
				model.beam(Vector3(side * 0.27, 1.12, 0.12), Vector3(side * 0.05, 1.05 + side * 0.1, 0.3), 0.08,
						Color.WHITE, SKIN)
			var brass: Color = Color(0.95, 0.7, 0.2)
			model.beam(Vector3(0.0, 1.56, 0.16), Vector3(0.0, 1.5, 0.28), 0.03, brass)
			model.beam(Vector3(0.0, 1.5, 0.28), Vector3(0.0, 0.85, 0.28), 0.06, brass)
			model.beam(Vector3(0.0, 0.85, 0.28), Vector3(0.0, 0.88, 0.42), 0.09, brass)
			model.tube(0.05, 0.14, 0.3, 10, Vector3(0.0, 1.02, 0.44), brass)
			model.box(Vector3(0.36, 0.1, 0.9), Vector3(0.7, 0.05, 0.3), DARK)
			model.box(Vector3(0.3, 0.03, 0.8), Vector3(0.7, 0.1, 0.3), Color(0.6, 0.1, 0.15))
		Idle.VENDOR:
			# Marchand de glaces, derrière son chariot.
			_legs(model, WHITE, false, DARK)
			_torso(model, WHITE, PAINT, 0.0)
			_arms(model, WHITE, PAINT, 0.4)
			_head(model, HAIRS[0])
			model.box(Vector3(0.28, 0.1, 0.24), Vector3(0.0, 1.8, 0.0), WHITE)
			model.box(Vector3(1.3, 0.8, 0.7), Vector3(0.0, 0.72, 0.8), Color.WHITE, TINTED)
			model.box(Vector3(1.4, 0.06, 0.8), Vector3(0.0, 1.14, 0.8), WHITE)
			for x: float in [-0.5, 0.5] as Array[float]:
				model.tube(0.26, 0.26, 0.06, 12, Vector3(x, 0.27, 1.18), DARK, PAINT, Vector3(PI * 0.5, 0.0, 0.0))
			model.tube(0.03, 0.03, 1.4, 6, Vector3(0.5, 1.8, 0.8), WHITE)
			model.tube(1.1, 0.0, 0.4, 8, Vector3(0.5, 2.6, 0.8), Color(1.0, 0.45, 0.6))
			model.tube(0.0, 0.1, 0.28, 8, Vector3(-0.3, 1.32, 1.0), Color(0.85, 0.6, 0.3))
			model.ball(0.12, 0.22, 8, Vector3(-0.3, 1.5, 1.0), Color(1.0, 0.75, 0.8))
		Idle.TALKERS:
			# Trois amis qui discutent.
			for i: int in 3:
				var friend: SceneryModel = SceneryModel.new()
				_legs(friend, [DENIM, KHAKI, WHITE][i], i == 1, [WHITE, DARK, KHAKI][i])
				_torso(friend, Color.WHITE if i != 1 else Color(0.95, 0.85, 0.3), TINTED if i != 1 else PAINT, 0.1)
				_arms(friend, Color.WHITE if i != 1 else Color(0.95, 0.85, 0.3), TINTED if i != 1 else PAINT, 0.4)
				_head(friend, HAIRS[i], i == 2)
				var turn: Basis = Basis(Vector3.UP, TAU * i / 3.0)
				model.add_model(friend, Transform3D(turn, turn * Vector3(0.0, 0.0, -0.62)))


## Jambes et chaussures. `is_short` : mollets nus. `leg` : part de la jambe qu'habille le bas.
static func _legs(model: SceneryModel, color: Color, is_short: bool, shoes: Color,
		finish: SceneryModel.Finish = PAINT, knee: float = 0.5,
		foot: SceneryModel.Finish = PAINT) -> void:
	for side: float in [1.0, -1.0] as Array[float]:
		var x: float = side * 0.1
		model.tube(0.075, 0.095, 0.9 - knee, 8, Vector3(x, (0.9 + knee) * 0.5, 0.0), color, finish)
		model.tube(0.052, 0.07, knee - 0.06, 8, Vector3(x, knee * 0.5 + 0.03, 0.0),
				Color.WHITE if is_short else color, SKIN if is_short else finish)
		model.box(Vector3(0.1, 0.08, 0.26), Vector3(x, 0.04, 0.05), shoes, foot)
	model.box(Vector3(0.34, 0.16, 0.22), Vector3(0.0, 0.92, 0.0), color, finish)


## Buste, plus large aux épaules. `opening` : hauteur du col ouvert (m).
static func _torso(model: SceneryModel, color: Color, finish: SceneryModel.Finish, opening: float,
		waist: float = 0.94) -> void:
	var height: float = 1.46 - waist
	var shape: CylinderMesh = CylinderMesh.new()
	shape.bottom_radius = 0.17
	shape.top_radius = 0.235
	shape.height = height
	shape.radial_segments = 10
	shape.rings = 0
	model.add(shape.get_mesh_arrays(), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.62)),
			Vector3(0.0, waist + height * 0.5, 0.0)), color, finish)
	if opening > 0.0:
		model.box(Vector3(0.09, opening, 0.02), Vector3(0.0, 1.46 - opening * 0.5, 0.14), Color.WHITE, SKIN)


## Bras et mains. `sleeve` : part du bras couverte. `bend` : coudes pliés vers l'avant (m).
static func _arms(model: SceneryModel, color: Color, finish: SceneryModel.Finish, sleeve: float,
		bend: float = 0.05) -> void:
	for side: float in [1.0, -1.0] as Array[float]:
		var shoulder: Vector3 = Vector3(side * 0.255, 1.4, 0.0)
		var elbow: Vector3 = Vector3(side * 0.29, 1.12, 0.0)
		var hand: Vector3 = Vector3(side * 0.3, 0.86 + bend * 0.8, bend)
		model.ball(0.075, 0.15, 7, shoulder, color, finish)
		model.beam(shoulder, elbow, 0.095, color if sleeve > 0.0 else Color.WHITE, finish if sleeve > 0.0 else SKIN)
		model.beam(elbow, hand, 0.075, color if sleeve > 0.9 else Color.WHITE, finish if sleeve > 0.9 else SKIN)
		if sleeve > 0.5 and sleeve < 0.9:
			model.beam(elbow, elbow.lerp(hand, 0.3), 0.105, color, finish)
		model.ball(0.05, 0.11, 6, hand + Vector3.DOWN * 0.03, Color.WHITE, SKIN)


static func _head(model: SceneryModel, hair: Color, is_long: bool = false) -> void:
	model.tube(0.055, 0.05, 0.1, 7, Vector3(0.0, 1.49, 0.0), Color.WHITE, SKIN)
	model.ball(0.115, 0.27, 9, Vector3(0.0, 1.64, 0.01), Color.WHITE, SKIN)
	model.box(Vector3(0.025, 0.04, 0.035), Vector3(0.0, 1.63, 0.125), Color.WHITE, SKIN)
	for side: float in [1.0, -1.0] as Array[float]:
		model.box(Vector3(0.025, 0.018, 0.01), Vector3(side * 0.042, 1.665, 0.116), DARK)
	model.ball(0.128, 0.2, 9, Vector3(0.0, 1.71, -0.022), hair)
	if is_long:
		model.box(Vector3(0.22, 0.3, 0.07), Vector3(0.0, 1.56, -0.1), hair)


static func _shades(model: SceneryModel) -> void:
	model.box(Vector3(0.2, 0.045, 0.03), Vector3(0.0, 1.665, 0.112), DARK)


static func _headphones(model: SceneryModel) -> void:
	for side: float in [1.0, -1.0] as Array[float]:
		model.box(Vector3(0.04, 0.09, 0.07), Vector3(side * 0.13, 1.65, 0.0), Color(1.0, 0.5, 0.1))
	model.box(Vector3(0.28, 0.025, 0.03), Vector3(0.0, 1.805, 0.0), DARK)


static func _dog(model: SceneryModel, place: Vector3) -> void:
	var fur: Color = Color(0.72, 0.5, 0.28)
	model.box(Vector3(0.18, 0.2, 0.5), place + Vector3(0.0, 0.38, 0.0), fur)
	model.box(Vector3(0.15, 0.17, 0.2), place + Vector3(0.0, 0.55, 0.3), fur)
	model.box(Vector3(0.08, 0.08, 0.12), place + Vector3(0.0, 0.52, 0.44), WHITE)
	model.beam(place + Vector3(0.0, 0.45, -0.25), place + Vector3(0.0, 0.66, -0.4), 0.05, fur)
	for x: float in [-0.07, 0.07] as Array[float]:
		model.box(Vector3(0.04, 0.12, 0.05), place + Vector3(x, 0.63, 0.22), fur.darkened(0.4))
		for z: float in [-0.18, 0.18] as Array[float]:
			model.box(Vector3(0.05, 0.3, 0.06), place + Vector3(x, 0.15, z), fur)


## Personne assise sur une chaise, face à +Z.
static func _sitter(model: SceneryModel, place: Transform3D, hair: Color) -> void:
	var sitter: SceneryModel = SceneryModel.new()
	sitter.box(Vector3(0.42, 0.05, 0.42), Vector3(0.0, 0.46, 0.0), WHITE)
	sitter.box(Vector3(0.42, 0.5, 0.04), Vector3(0.0, 0.74, -0.21), WHITE)
	for x: float in [-0.18, 0.18] as Array[float]:
		for z: float in [-0.18, 0.18] as Array[float]:
			sitter.box(Vector3(0.03, 0.46, 0.03), Vector3(x, 0.23, z), DARK)
		sitter.beam(Vector3(x * 0.5, 0.56, 0.0), Vector3(x * 0.5, 0.54, 0.42), 0.14, DENIM)
		sitter.beam(Vector3(x * 0.5, 0.54, 0.42), Vector3(x * 0.5, 0.06, 0.44), 0.1, Color.WHITE, SKIN)
	var body: SceneryModel = SceneryModel.new()
	_torso(body, Color.WHITE, TINTED, 0.0)
	_arms(body, Color.WHITE, TINTED, 0.4, 0.3)
	_head(body, hair)
	sitter.add_model(body, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.42, 0.0)))
	model.add_model(sitter, place)


static func _once(id: StringName, gait: Gait, fill: Callable) -> ArrayMesh:
	if not _known.has(id):
		var model: SceneryModel = SceneryModel.new()
		fill.call(model)
		_known[id] = model.build(material(gait))
	return _known[id]


static func material(gait: Gait) -> ShaderMaterial:
	if not _materials.has(gait):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = preload("res://resources/city/walker.gdshader")
		made.set_shader_parameter("stride", 1.0 if gait == Gait.STROLLING else 0.0)
		made.set_shader_parameter("crossing", 1.0 if gait == Gait.CROSSING else 0.0)
		made.set_shader_parameter("walk_start", CitySignals.PHASE_TIME * 2.0)
		made.set_shader_parameter("cycle", CitySignals.CYCLE)
		_materials[gait] = made
	return _materials[gait]


## Ceux que cette voiture va toucher s'écartent d'un bond.
static func dodge(place: Vector3) -> void:
	for gait: Gait in Gait.values() as Array[Gait]:
		material(gait).set_shader_parameter("danger", place)


## Fait marcher tout le monde. `alarm` : de 0 à 1, on court s'abriter et les rues se vident.
static func advance(delta: float, alarm: float) -> void:
	_walk_time += delta * (1.0 + alarm * 1.6)
	for gait: Gait in Gait.values() as Array[Gait]:
		material(gait).set_shader_parameter("walk_time", _walk_time)
		material(gait).set_shader_parameter("alarm", alarm)
