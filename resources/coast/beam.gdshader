shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Faisceau du phare : il s'estompe avec la distance et sur ses bords.
void fragment() {
	float along = 1.0 - UV.y * 2.0;
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = vec3(1.0, 0.92, 0.7);
	ALPHA = 0.16 * edge * pow(clamp(along, 0.0, 1.0), 1.6);
}
