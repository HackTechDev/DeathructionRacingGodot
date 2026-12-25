shader_type spatial;
// Trottoirs, pelouses et sable de la ville. La nuit, le sol garde une lueur de néon.
global uniform float night;
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 color = pow(COLOR.rgb, vec3(2.2));
	float is_paved = COLOR.a;
	vec2 slab = world.xz / 2.4;
	float fade = clamp(1.0 - length(fwidth(slab)) * 1.6, 0.0, 1.0);
	vec2 joint = step(vec2(0.03), fract(slab));
	color *= mix(1.0, mix(0.7, 1.0, joint.x * joint.y) * (0.92 + 0.16 * hash(floor(slab))), fade * is_paved);
	color *= mix(1.0 + (hash(floor(world.xz * 3.0)) - 0.5) * 0.25 * fade, 1.0, is_paved);
	ALBEDO = color * mix(1.0, 0.75, is_paved);
	EMISSION = color * vec3(0.07, 0.03, 0.065) * night * is_paved;
	ROUGHNESS = mix(1.0, 0.5, is_paved);
}
