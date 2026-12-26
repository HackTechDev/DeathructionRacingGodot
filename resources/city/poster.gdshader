shader_type spatial;
// Affiche papier, éclairée par ses rampes dès que le soir tombe.
global uniform float night;
uniform sampler2D poster : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec3 ink = texture(poster, UV).rgb;
	ALBEDO = ink;
	ROUGHNESS = 0.8;
	EMISSION = ink * mix(0.08, 0.6, smoothstep(0.02, 0.3, night));
}
