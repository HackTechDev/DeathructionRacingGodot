shader_type canvas_item;
// Filtre du mode photo, posé sur l'image déjà rendue.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform int filter = 0;

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 color = texture(screen, SCREEN_UV).rgb;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	float edge = distance(SCREEN_UV, vec2(0.5));
	if (filter == 1) {
		// Néon : ombres violettes, lumières roses et turquoise.
		color = mix(vec3(0.16, 0.02, 0.3), color, smoothstep(0.0, 0.45, grey));
		color = mix(color, color * vec3(1.25, 0.85, 1.25), 0.7) * 1.08;
	} else if (filter == 2) {
		// Carte postale : chaude et passée.
		color = mix(vec3(grey), color, 0.8) * vec3(1.1, 1.0, 0.82) + vec3(0.07, 0.05, 0.03);
	} else if (filter == 3) {
		color = vec3(smoothstep(0.03, 0.92, grey));
	} else if (filter == 4) {
		color = vec3(grey) * vec3(1.12, 0.94, 0.7);
	} else if (filter == 5) {
		// Cassette vidéo : couleurs décalées, lignes et grain.
		vec2 shift = vec2(0.0022, 0.0);
		color = vec3(texture(screen, SCREEN_UV + shift).r, color.g, texture(screen, SCREEN_UV - shift).b);
		color *= 0.92 + 0.08 * sin(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y * 1.6);
		color += (noise(floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 2.0)) - 0.5) * 0.07;
	} else if (filter == 6) {
		// Cinéma : ombres froides, peaux chaudes et bords sombres.
		color = mix(color * vec3(0.78, 1.0, 1.15), color * vec3(1.14, 1.0, 0.84), smoothstep(0.15, 0.7, grey));
		color = mix(vec3(0.5), color, 1.12) * (1.0 - smoothstep(0.35, 0.85, edge) * 0.55);
	}
	COLOR = vec4(color, 1.0);
}
