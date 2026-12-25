shader_type spatial;
// Lueur rouge qui va et vient sur la largeur de la voiture, avec sa traîne.
uniform float half_width = 0.4;
// Durée d'un aller-retour (s).
uniform float period = 1.9;
varying float across;

void vertex() {
	across = VERTEX.x / half_width;
}

void fragment() {
	float turn = fract(TIME / period) * 2.0;
	float direction = turn < 1.0 ? 1.0 : -1.0;
	float place = (turn < 1.0 ? turn * 2.0 - 1.0 : 3.0 - turn * 2.0) * 0.9;
	float behind = (place - across) * direction;
	float glow = behind > 0.0 ? exp(-behind * 4.0) : exp(behind * 14.0);
	ALBEDO = vec3(0.05, 0.0, 0.0);
	ROUGHNESS = 0.3;
	EMISSION = vec3(1.0, 0.03, 0.01) * (0.06 + 3.0 * glow) + vec3(0.6, 0.12, 0.05) * pow(glow, 6.0);
}
