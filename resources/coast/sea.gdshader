shader_type spatial;
// Pleine mer : deux couches de rides qui se croisent. Le ciel s'y reflète tout seul.
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.03, 0.2, 0.3);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 slope = texture(ripples, world.xz * 0.011 + vec2(TIME * 0.006, TIME * 0.004)).xy;
	slope += texture(ripples, world.zx * 0.037 - vec2(TIME * 0.011, TIME * 0.007)).xy - 1.0;
	// Au loin, les rides se fondent : sinon la mer scintille.
	float distance_fade = exp(-length(VERTEX) * 0.0011);
	vec3 normal = normalize(vec3(slope.x * 0.42 * distance_fade, 1.0, slope.y * 0.42 * distance_fade));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ALBEDO = deep;
	ROUGHNESS = mix(0.24, 0.1, distance_fade);
	SPECULAR = 0.6;
}
