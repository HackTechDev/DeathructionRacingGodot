class_name BodyShape
extends Resource
## Galbe d'une carrosserie : déforme d'un seul tenant toutes ses pièces, qui restent donc
## jointives. Les scènes gardent leurs boîtes droites, faciles à régler.
##
## Repère de la carrosserie : avant vers +Z, sol à y = 0. Un angle « fuyant » recule vers
## le milieu de la voiture.

const HALF_WIDTH: float = 0.9
## Les bouts de la voiture, au-delà des passages de roue (m).
const ENDS: Vector2 = Vector2(1.72, 2.2)
## Hauteurs où la tôle du dessus devient bombée (m).
const DECK: Vector2 = Vector2(0.7, 0.84)
## Bas de l'habitacle (m), et milieu du toit en longueur.
const CABIN_BOTTOM: float = 0.86
const ROOF_CENTER: float = -0.35
## Bas des vitres et hauteur du toit au-dessus (m) : les montants restent droits entre les deux.
const GLASS: Vector2 = Vector2(0.84, 0.4)
## Bouts de l'habitacle, arrière puis avant (m) : au-delà, l'aileron et le capot ne bougent pas.
const CABIN_BACK: Vector2 = Vector2(-1.6, -1.35)
const CABIN_FRONT: Vector2 = Vector2(0.75, 0.95)
## Milieu et demi-hauteur du galbe des flancs (m).
const FLANK: Vector2 = Vector2(0.52, 0.28)
## Pas de la dérivée qui redresse les normales (m).
const STEP: float = 0.002

@export_group("Vu de dessus")
## Recul des angles du pare-chocs avant, puis arrière (m).
@export_range(0.0, 0.3, 0.01) var nose_sweep: float = 0.16
@export_range(0.0, 0.3, 0.01) var tail_sweep: float = 0.11
## Part de la largeur perdue au bout du nez, puis de la malle.
@export_range(0.0, 0.2, 0.01) var nose_taper: float = 0.05
@export_range(0.0, 0.2, 0.01) var tail_taper: float = 0.04
## Taille pincée entre les roues (m) : les ailes paraissent plus larges.
@export_range(0.0, 0.1, 0.005) var waist: float = 0.035
@export_group("Vu de face")
## Bombé du capot, du toit et de la malle (m).
@export_range(0.0, 0.1, 0.005) var crown: float = 0.035
@export_range(0.0, 0.1, 0.005) var flank: float = 0.03
## Part de la largeur perdue en haut des vitres.
@export_range(0.0, 0.2, 0.01) var tumblehome: float = 0.06
@export_group("Vu de profil")
## Descente du capot vers le nez (m).
@export_range(0.0, 0.3, 0.01) var hood_drop: float = 0.15
## Hauteur du toit (m), à relever pour un utilitaire.
@export_range(1.0, 2.0, 0.01) var roof_height: float = 1.24
## Courbure du toit vers le pare-brise et la lunette (m).
@export_range(0.0, 0.1, 0.005) var roof_arc: float = 0.03
## Abaissement du toit (m). Le pilote ne suit pas : baisser aussi son siège.
@export_range(0.0, 0.15, 0.01) var roof_drop: float = 0.0
## Recul du haut du pare-brise, puis avancée du haut de la lunette (m).
@export_range(0.0, 0.25, 0.01) var windshield_rake: float = 0.0
@export_range(0.0, 0.25, 0.01) var rear_rake: float = 0.0


## Place d'un point de la carrosserie une fois galbée.
func bend(point: Vector3) -> Vector3:
	var x: float = point.x
	var y: float = point.y
	var z: float = point.z
	var across: float = minf(absf(x) / HALF_WIDTH, 1.1)
	var front: float = smoothstep(ENDS.x, ENDS.y, z)
	var back: float = smoothstep(ENDS.x, ENDS.y, -z)
	var deck: float = smoothstep(DECK.x, DECK.y, y)
	var cabin: float = smoothstep(CABIN_BOTTOM, roof_height, y)
	var result: Vector3 = point
	result.z += across * across * (tail_sweep * back - nose_sweep * front)
	var flank_height: float = clampf((y - FLANK.x) / FLANK.y, -1.0, 1.0)
	var bulge: float = flank * (1.0 - flank_height * flank_height)
	bulge -= waist * (0.5 + 0.5 * cos(clampf(z / 0.95, -1.0, 1.0) * PI)) * (1.0 - deck)
	result.x += signf(x) * bulge * smoothstep(0.55, 0.8, absf(x))
	result.x *= 1.0 - nose_taper * front - tail_taper * back - tumblehome * cabin
	result.y += crown * deck * (1.0 - across * across)
	var plunge: float = clampf((z - 0.7) / 1.45, 0.0, 1.0)
	result.y -= hood_drop * plunge * plunge * clampf((y - 0.5) / 0.3, 0.0, 1.0)
	var along: float = clampf((z - ROOF_CENTER) / 0.75, -1.0, 1.0)
	result.y -= roof_arc * along * along * cabin
	var rise: float = clampf((y - GLASS.x) / GLASS.y, 0.0, 1.0) \
			* smoothstep(CABIN_BACK.x, CABIN_BACK.y, z) \
			* (1.0 - smoothstep(CABIN_FRONT.x, CABIN_FRONT.y, z))
	result.y -= roof_drop * rise
	result.z -= windshield_rake * rise * smoothstep(-0.6, 0.2, z)
	result.z += rear_rake * rise * smoothstep(0.6, 1.0, -z)
	return result


## Normale d'une tôle une fois galbée.
func bend_normal(point: Vector3, normal: Vector3) -> Vector3:
	var origin: Vector3 = bend(point)
	var slopes: Basis = Basis(
			(bend(point + Vector3.RIGHT * STEP) - origin) / STEP,
			(bend(point + Vector3.UP * STEP) - origin) / STEP,
			(bend(point + Vector3.BACK * STEP) - origin) / STEP)
	return (slopes.inverse().transposed() * normal).normalized()
