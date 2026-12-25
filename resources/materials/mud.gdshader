shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;

// Couche de boue par-dessus la carrosserie : du bas vers le haut, en éclaboussures.

uniform vec3 mud : source_color = vec3(0.36, 0.26, 0.16);
// 0 = propre, 1 = couverte.
uniform float level = 0.0;

varying vec3 place;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	float low = mix(mix(hash(cell), hash(cell + vec3(1, 0, 0)), f.x),
			mix(hash(cell + vec3(0, 1, 0)), hash(cell + vec3(1, 1, 0)), f.x), f.y);
	float high = mix(mix(hash(cell + vec3(0, 0, 1)), hash(cell + vec3(1, 0, 1)), f.x),
			mix(hash(cell + vec3(0, 1, 1)), hash(cell + vec3(1, 1, 1)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	float grain = noise(place * 5.0 + 20.0) * 0.6 + noise(place * 19.0 + 50.0) * 0.4;
	// Les bas de caisse d'abord ; le toit garde sa couleur.
	float reach = level * 1.5 - place.y * 0.95 + 0.15;
	float cover = smoothstep(0.42, 0.62, reach + (grain - 0.5) * 1.1);
	ALBEDO = mud * (0.8 + 0.4 * grain);
	ROUGHNESS = 1.0;
	ALPHA = cover * min(level * 3.0, 0.92);
}
