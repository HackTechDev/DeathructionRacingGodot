shader_type sky;
// Ciel d'une balade : halo et disque du soleil, nuages éclairés par dessous, puis étoiles.
// Mêmes noms de couleurs que le ciel ordinaire : Daylight règle les deux de la même façon.
uniform vec4 sky_top_color : source_color = vec4(0.2, 0.4, 0.7, 1.0);
uniform vec4 sky_horizon_color : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform vec4 ground_horizon_color : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 ground_bottom_color : source_color = vec4(0.2, 0.2, 0.3, 1.0);
uniform float stars = 0.0;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// Une étoile au plus par case, plus ou moins brillante.
float star_field(vec3 way, float scale, float share) {
	vec3 cell = floor(way * scale);
	vec3 inside = fract(way * scale) - 0.5;
	float seed = hash(cell);
	vec3 place = (vec3(hash(cell + 3.1), hash(cell + 5.7), hash(cell + 9.2)) - 0.5) * 0.6;
	return step(1.0 - share, seed) * smoothstep(0.2, 0.02, length(inside - place))
			* mix(0.5, 1.8, pow(hash(cell + 1.3), 3.0));
}

void sky() {
	float height = EYEDIR.y;
	vec3 color = mix(sky_horizon_color.rgb, sky_top_color.rgb, 1.0 - exp(-max(height, 0.0) * 4.2));
	float toward = 0.0;
	float power = 0.0;
	if (LIGHT0_ENABLED) {
		toward = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		power = LIGHT0_ENERGY * (1.0 - stars);
		// Halo large, étalé le long de l'horizon.
		float along = max(dot(normalize(EYEDIR.xz + 1e-5), normalize(LIGHT0_DIRECTION.xz + 1e-5)), 0.0);
		color += LIGHT0_COLOR * power * 0.34 * pow(along, 5.0) * exp(-abs(height) * 6.5);
		color += LIGHT0_COLOR * power * 0.3 * pow(toward, 40.0);
	}
	float is_sky = smoothstep(-0.002, 0.002, height);
	float disc = 0.0;
	if (LIGHT0_ENABLED) {
		// Un soleil de vacances est plus gros que nature ; la lune, un peu moins.
		float size = mix(0.99925, 0.99975, step(0.5, stars));
		disc = smoothstep(size, size + 0.00012, toward) * smoothstep(0.0, 0.05, LIGHT0_ENERGY);
	}
	// Trop fines pour les reflets.
	if (stars > 0.0 && !AT_CUBEMAP_PASS) {
		float haze = smoothstep(0.02, 0.35, height);
		float band = exp(-pow(dot(EYEDIR, normalize(vec3(0.5, 0.45, -0.75))) * 4.0, 2.0));
		float milk = band * texture(clouds, EYEDIR.xz * 0.9 + EYEDIR.y).r;
		float light = star_field(EYEDIR, 90.0, 0.05) + star_field(EYEDIR, 150.0, 0.035 + 0.12 * band) * 0.6;
		color += (vec3(0.9, 0.94, 1.0) * light + vec3(0.12, 0.13, 0.2) * milk * 0.5) * haze * stars * (1.0 - disc);
	}
	if (height > 0.0) {
		// Bancs étirés, projetés sur un plafond.
		vec2 place = EYEDIR.xz / (height + 0.12);
		float shape = texture(clouds, place * vec2(0.045, 0.13)).r * 0.65
				+ texture(clouds, place * vec2(0.13, 0.3) + 0.4).r * 0.35;
		float cover = smoothstep(0.5, 0.76, shape) * smoothstep(0.015, 0.16, height)
				* (1.0 - smoothstep(0.45, 0.9, height));
		vec3 lit = LIGHT0_COLOR * power * (0.35 + 0.75 * pow(toward, 3.0));
		vec3 cloud = mix(sky_horizon_color.rgb, sky_top_color.rgb, 0.45) * 0.8 + lit;
		color = mix(color, cloud, cover * 0.75);
	}
	color = mix(color, LIGHT0_COLOR * mix(3.5, 1.6, step(0.5, stars)), disc * is_sky);
	vec3 ground = mix(ground_horizon_color.rgb, ground_bottom_color.rgb, 1.0 - exp(min(height, 0.0) * 6.0));
	COLOR = mix(ground, color, is_sky);
}
