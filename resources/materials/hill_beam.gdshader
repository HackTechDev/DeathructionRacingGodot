shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Colonne de lumière : vive au sol, éteinte en haut.

uniform vec3 tint : source_color = vec3(1.0);
uniform float alpha = 0.16;

void fragment() {
	ALBEDO = tint;
	// Sur un cylindre, le haut est à UV.y = 0.
	ALPHA = alpha * clamp(UV.y * 2.0, 0.0, 1.0);
}
