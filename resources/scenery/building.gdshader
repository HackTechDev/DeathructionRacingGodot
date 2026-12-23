shader_type spatial;
// Façade à fenêtres, taillée dans une boîte unité : tout se calcule en mètres.
varying vec3 place;
varying vec3 facing;
varying flat float seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	place = (VERTEX + 0.5) * size;
	facing = abs(NORMAL);
	seed = float(INSTANCE_ID);
}

void fragment() {
	vec3 wall = pow(COLOR.rgb, vec3(2.2));
	vec2 point = facing.x > 0.5 ? place.zy : place.xy;
	vec2 cell = point / vec2(3.0, 3.2);
	vec2 inside = fract(cell);
	float window = step(0.22, inside.x) * step(inside.x, 0.78) * step(0.3, inside.y) * step(inside.y, 0.8);
	window *= step(facing.y, 0.5);
	// De loin, les fenêtres se fondent dans la façade au lieu de scintiller.
	float blur = clamp(length(fwidth(cell)) * 1.5, 0.0, 1.0);
	window = mix(window, 0.28 * step(facing.y, 0.5), blur);
	float shade = mix(0.5, 1.4, hash(floor(cell) + seed));
	ALBEDO = mix(wall, vec3(0.10, 0.15, 0.21) * shade, window);
	ROUGHNESS = mix(0.9, 0.25, window);
}
