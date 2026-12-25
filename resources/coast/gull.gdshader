shader_type spatial;
render_mode cull_disabled;
// Goélands : chacun tourne autour de sa place en battant des ailes. La nuit, ils dorment.
global uniform float night;
const float RADIUS = 16.0;

void vertex() {
	float seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	float turn = TIME * mix(0.22, 0.4, seed) + seed * 6.28;
	// Quelques battements, puis une glissade.
	float effort = smoothstep(-0.2, 0.6, sin(TIME * 0.6 + seed * 20.0));
	float flap = sin(TIME * 8.0 + seed * 9.0) * 0.55 * effort + 0.12;
	VERTEX.y += abs(VERTEX.x) * flap;
	VERTEX *= 1.0 - smoothstep(0.2, 0.5, night);
	float bank = 0.35;
	VERTEX.y += VERTEX.x * bank;
	mat2 heading = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX.xz = heading * (VERTEX.xz + vec2(RADIUS * (0.6 + seed), 0.0));
	VERTEX.y += sin(TIME * 0.4 + seed * 12.0) * 3.0;
}

void fragment() {
	ALBEDO = mix(vec3(0.9), vec3(0.2), smoothstep(0.75, 0.95, UV.x));
	ROUGHNESS = 1.0;
}
