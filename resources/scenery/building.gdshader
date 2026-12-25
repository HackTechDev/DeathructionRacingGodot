shader_type spatial;
// Façade à fenêtres, taillée dans une boîte unité : tout se calcule en mètres.
varying vec3 place;
varying vec3 facing;
varying flat float seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	place = (VERTEX + 0.5) * size;
	facing = abs(NORMAL);
	seed = float(INSTANCE_ID);
}

void fragment() {
	vec3 wall = pow(COLOR.rgb, vec3(2.2));
	vec2 point = facing.x > 0.5 ? place.zy : place.xy;
	bool ground_floor = point.y < 3.4;
	vec2 cell = ground_floor ? vec2(point.x / 4.5, point.y / 3.4) : vec2(point.x / 3.0, (point.y - 3.4) / 3.2);
	vec2 inside = fract(cell);
	float side_wall = step(facing.y, 0.5);
	// Vitrines au rez-de-chaussée, fenêtres au-dessus, avec leur cadre et leur allège.
	vec4 pane = ground_floor ? vec4(0.08, 0.92, 0.12, 0.8) : vec4(0.22, 0.78, 0.3, 0.8);
	float window = step(pane.x, inside.x) * step(inside.x, pane.y) * step(pane.z, inside.y) * step(inside.y, pane.w);
	vec4 rim = pane + vec4(-0.035, 0.035, -0.05, 0.035);
	float frame = step(rim.x, inside.x) * step(inside.x, rim.y) * step(rim.z, inside.y) * step(inside.y, rim.w) - window;
	float bar = window * step(abs(inside.x - 0.5), 0.018);
	// Bandeau à chaque étage, et travées un peu plus sombres une fois sur trois.
	float slab = step(inside.y, 0.07);
	wall *= mix(1.0, 0.86, step(mod(floor(cell.x) + floor(seed), 3.0), 0.5));
	wall = mix(wall, wall * 0.62, step(point.y, 0.5));
	// De loin, les détails se fondent dans la façade au lieu de scintiller.
	float blur = clamp(length(fwidth(cell)) * 1.5, 0.0, 1.0);
	float near = side_wall * (1.0 - clamp(length(fwidth(cell)) * 5.0, 0.0, 1.0));
	window = mix(window * side_wall, 0.28 * side_wall, blur);
	wall = mix(wall, wall * 1.35 + 0.04, clamp(frame + slab, 0.0, 1.0) * near);
	window *= 1.0 - bar * near;
	float shade = mix(0.5, 1.4, hash(floor(cell) + seed));
	ALBEDO = mix(wall, vec3(0.10, 0.15, 0.21) * shade, window);
	// Quelques pièces éclairées.
	EMISSION = vec3(0.5, 0.36, 0.16) * window * step(0.93, hash(floor(cell) * 1.7 + seed)) * 0.5;
	ROUGHNESS = mix(0.9, 0.25, window);
}
