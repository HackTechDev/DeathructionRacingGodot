shader_type spatial;
render_mode unshaded;
// Ampoules d'un feu tricolore. Rang (0 rouge, 1 orange, 2 vert) dans UV.x ; la teinte de
// l'exemplaire dit laquelle des deux rues il commande. Mêmes durées que CitySignals.
uniform float clock = 0.0;
uniform float green_time = 9.0;
uniform float phase_time = 12.0;
uniform float cycle = 33.0;
varying flat float phase;

void vertex() {
	phase = step(0.5, COLOR.r);
}

void fragment() {
	float time = mod(clock - phase * phase_time, cycle);
	float lit = time < green_time ? 2.0 : (time < phase_time ? 1.0 : 0.0);
	float rank = floor(UV.x * 2.0 + 0.5);
	vec3 hue = rank < 0.5 ? vec3(1.0, 0.04, 0.03) : (rank < 1.5 ? vec3(1.0, 0.45, 0.02) : vec3(0.05, 1.0, 0.3));
	ALBEDO = hue * (abs(rank - lit) < 0.5 ? 1.6 : 0.07);
}
