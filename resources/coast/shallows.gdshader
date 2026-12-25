shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Eau peu profonde, turquoise, et vagues qui viennent mourir. UV.x : distance à la rive (m).
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float shore = UV.x + (noise(world.xz * 0.16) - 0.5) * 5.0;
	float shallow = 0.72 * exp(-max(shore, 0.0) * 0.05) * (1.0 - smoothstep(60.0, 80.0, UV.x));
	// Une vague avance vers la rive, puis se retire.
	float swell = 2.6 + 2.2 * sin(TIME * 0.7 + noise(world.xz * 0.03) * 6.0);
	float lace = noise(world.xz * 1.3 + TIME * 0.15);
	float foam = (1.0 - smoothstep(0.0, 2.2, abs(shore - swell))) * smoothstep(0.25, 0.7, lace);
	float roller = (1.0 - smoothstep(0.0, 1.0, abs(fract(shore * 0.07 + TIME * 0.05) - 0.5) * 14.0))
			* smoothstep(0.45, 0.8, lace) * (1.0 - smoothstep(12.0, 30.0, shore));
	foam = clamp(foam + roller * 0.7, 0.0, 1.0);
	float is_wet = smoothstep(swell - 1.5, swell + 0.5, shore);
	ALBEDO = mix(vec3(0.05, 0.42, 0.42), vec3(0.95), foam);
	ALPHA = max(shallow * is_wet, foam * 0.9);
	ROUGHNESS = mix(0.15, 0.8, foam);
}
