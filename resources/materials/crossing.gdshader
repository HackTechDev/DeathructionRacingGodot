shader_type spatial;
// Croisement : asphalte barré de jaune. UV en mètres depuis le centre.

uniform vec3 asphalt : source_color = vec3(0.27, 0.27, 0.29);
uniform vec3 paint : source_color = vec3(0.95, 0.75, 0.1);

void fragment() {
	vec2 lines = abs(fract(vec2(UV.x + UV.y, UV.x - UV.y) / 3.2) - 0.5);
	vec2 blur = fwidth(vec2(UV.x + UV.y, UV.x - UV.y) / 3.2);
	vec2 mark = 1.0 - smoothstep(vec2(0.03), vec2(0.03) + blur, lines);
	ALBEDO = mix(asphalt, paint, max(mark.x, mark.y) * 0.8);
	ROUGHNESS = 0.9;
}
