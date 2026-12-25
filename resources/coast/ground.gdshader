shader_type spatial;
// Relief d'une île : teinte par face, UV.x = part de roche, dont on voit les couches.
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fade = clamp(1.0 - length(fwidth(world.xz)) * 1.5, 0.0, 1.0);
	float grain = (hash(floor(world.xz * 2.5)) - 0.5) * 0.22 * fade;
	float layer = sin(world.y * 2.4 + sin(world.x * 0.09) * 1.6 + sin(world.z * 0.11) * 1.6);
	float layer_fade = clamp(1.0 - fwidth(world.y) * 1.2, 0.0, 1.0);
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (1.0 + grain + layer * 0.14 * UV.x * layer_fade);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
