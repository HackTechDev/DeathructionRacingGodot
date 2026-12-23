shader_type spatial;

uniform vec3 ground_color : source_color = vec3(0.518, 0.485, 0.461);
uniform vec3 line_color : source_color = vec3(0.735, 0.701, 0.665);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grid(float size, float width) {
	vec2 cell = abs(fract(world.xz / size - 0.5) - 0.5) * size;
	vec2 blur = fwidth(world.xz);
	vec2 line = 1.0 - smoothstep(vec2(width), vec2(width) + blur, cell);
	return max(line.x, line.y) * clamp(size * 0.3 / max(blur.x, blur.y), 0.0, 1.0);
}

void fragment() {
	float line = max(grid(5.0, 0.04) * 0.35, grid(25.0, 0.1) * 0.7);
	ALBEDO = mix(ground_color, line_color, line);
	ROUGHNESS = 0.95;
}
