shader_type spatial;
// Spectateurs : chacun sautille à son rythme.

void vertex() {
	float seed = float(INSTANCE_ID);
	float rhythm = 4.0 + 3.0 * fract(seed * 0.618);
	VERTEX.y += max(sin(TIME * rhythm + seed * 2.4), 0.0) * 0.16 * step(0.45, fract(seed * 0.37));
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
