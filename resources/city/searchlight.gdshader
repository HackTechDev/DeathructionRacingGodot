shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Faisceau de l'hélicoptère, qui balaie les rues la nuit.
global uniform float night;
// Demi-longueur du faisceau (m).
const float REACH = 60.0;
varying float down;

void vertex() {
	down = 0.5 - VERTEX.y / (REACH * 2.0);
	VERTEX.y -= REACH + 1.4;
	VERTEX.xz += vec2(sin(TIME * 0.6), cos(TIME * 0.43)) * 26.0 * down;
}

void fragment() {
	float edge = pow(abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = vec3(0.8, 0.9, 1.0);
	ALPHA = edge * mix(0.3, 0.03, sqrt(clamp(down, 0.0, 1.0))) * smoothstep(0.1, 0.4, night);
}
