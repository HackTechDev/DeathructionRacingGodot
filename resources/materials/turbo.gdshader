shader_type spatial;
// Chevrons lumineux qui défilent vers +Z, le sens de poussée.
varying vec3 place;
void vertex() {
	place = VERTEX;
}
void fragment() {
	float wave = fract((place.z - abs(place.x) * 0.7) * 0.4 - TIME * 1.6);
	float lit = smoothstep(0.45, 0.5, wave) * (1.0 - smoothstep(0.9, 0.95, wave));
	ALBEDO = mix(vec3(0.06, 0.07, 0.1), vec3(0.1, 0.7, 1.0), lit);
	EMISSION = vec3(0.05, 0.5, 0.9) * lit * 1.2;
	ROUGHNESS = 0.5;
}
