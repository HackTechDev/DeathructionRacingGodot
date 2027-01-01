extends "res://tests/test_case.gd"
## Mouvements de la caméra dynamique.

const STEP: float = 1.0 / 60.0


func test_camera_follows_the_slide() -> void:
	var left: CameraMotion = _after(1.0, 0.5, 1.0, 20.0, false)
	check(left.slide > 0.05 and left.look > 0.05 and left.roll > 0.01, "virage à gauche ignoré")
	var right: CameraMotion = _after(1.0, -0.5, -1.0, 20.0, false)
	check(is_equal_approx(left.slide, -right.slide), "gauche et droite différentes")
	check(_after(1.0, 0.5, 1.0, 3.0, false).slide == 0.0, "mouvement au pas")
	check(_after(2.0, PI, 3.0, 20.0, false).slide == 0.0, "tête-à-queue suivi")
	check(_after(5.0, 1.1, 9.0, 60.0, false).slide <= CameraMotion.MAX_SLIDE, "angle sans limite")


func test_jump_lifts_then_drops_the_camera() -> void:
	check(_after(0.1, 0.0, 0.0, 20.0, true).jump == 0.0, "une bosse n'est pas un saut")
	var motion: CameraMotion = _after(1.0, 0.0, 0.0, 20.0, true)
	check(motion.jump > 0.5 and motion.shift().y > 0.3, "saut ignoré")
	motion.advance(0.0, 0.0, 20.0, false, 0.0, STEP)
	check(motion.dip > 0.1, "réception ignorée")
	for i: int in 180:
		motion.advance(0.0, 0.0, 20.0, false, 0.0, STEP)
	check(motion.shift().length() < 0.01, "la caméra ne revient pas en place")


func test_shock_fades() -> void:
	var motion: CameraMotion = CameraMotion.new()
	motion.hit(Vector3(0.5, 0.0, 0.0))
	check(motion.shock == 0.0, "secousse pour un frottement")
	motion.hit(Vector3(0.0, 0.0, -10.0))
	check(motion.shock > 0.5, "choc ignoré")
	for i: int in 60:
		motion.advance(0.0, 0.0, 0.0, false, 0.0, STEP)
	check(motion.shock == 0.0 and motion.shift() == Vector3.ZERO, "secousse sans fin")


func test_level_and_style_set_the_strength() -> void:
	var before: CameraMotion.Level = CameraMotion.level
	equal(CameraMotion.NAMES.size(), CameraMotion.Level.size(), "noms des niveaux")
	equal(CameraMotion.STRENGTHS.size(), CameraMotion.Level.size(), "forces des niveaux")
	CameraMotion.restore(0)
	equal(CameraMotion.strength(), 0.0, "caméra coupée")
	CameraMotion.restore(99)
	equal(CameraMotion.level, CameraMotion.Level.FULL, "niveau inconnu")
	CameraMotion.level = before


func _after(
		time: float, slip: float, turn_rate: float, speed: float, is_airborne: bool
) -> CameraMotion:
	var motion: CameraMotion = CameraMotion.new()
	for i: int in roundi(time / STEP):
		motion.advance(slip, turn_rate, speed, is_airborne, 6.0, STEP)
	return motion
