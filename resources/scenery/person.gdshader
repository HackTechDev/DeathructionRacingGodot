shader_type spatial;
// Spectateur détaillé : mêmes sauts que crowd.gdshader, vêtement à la teinte de
// l'exemplaire, et peau (finition 4) variée d'une personne à l'autre.
varying flat float seed;

void vertex() {
	seed = float(INSTANCE_ID);
	float rhythm = 4.0 + 3.0 * fract(seed * 0.618);
	VERTEX.y += max(sin(TIME * rhythm + seed * 2.4), 0.0) * 0.16 * step(0.45, fract(seed * 0.37));
}

void fragment() {
	vec3 paint = pow(vec3(UV, UV2.x), vec3(2.2));
	float tinted = step(0.5, UV2.y) * step(UV2.y, 1.5);
	float skin = step(3.5, UV2.y);
	vec3 tone = mix(vec3(0.78, 0.5, 0.36), vec3(0.16, 0.08, 0.05), pow(fract(seed * 0.7549), 2.0));
	ALBEDO = mix(paint * mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), tinted), tone, skin);
	ROUGHNESS = 1.0;
}
