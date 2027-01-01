shader_type spatial;
// Bâtiments de la ville en une seule surface : couleur dans UV et UV2.x, finition dans UV2.y
// (voir SceneryModel.Finish). Les fenêtres sont dessinées ici, au mètre, quelle que soit
// l'échelle de l'exemplaire.
global uniform float night;
// 1 = verre et murs réalistes, 0 = aspect d'origine (voir SurfaceLook).
global uniform float realistic;
// Éclat des néons : au-dessus de 1, le Glow les entoure d'un halo (voir LightGlow).
global uniform float neon_boost;
varying vec3 place;
varying flat vec3 side;
varying flat float seed;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1130, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float is_finish(float value, float wanted) {
	return 1.0 - step(0.5, abs(value - wanted));
}

void vertex() {
	place = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	side = NORMAL;
	seed = floor(fract(sin(dot(floor(MODEL_MATRIX[3].xz), vec2(12.9898, 78.233))) * 437.5453) * 97.0);
}

void fragment() {
	vec3 paint = pow(vec3(UV, UV2.x), vec3(2.2));
	vec3 tint = pow(COLOR.rgb, vec3(2.2));
	float finish = UV2.y;
	float curtain = is_finish(finish, 6.0);
	float is_wall = curtain + is_finish(finish, 7.0);
	float neon = is_finish(finish, 8.0);
	float blink = is_finish(finish, 9.0);
	float glass = is_finish(finish, 3.0);
	float night_lamp = is_finish(finish, 5.0);
	ALBEDO = paint * mix(vec3(1.0), tint, is_finish(finish, 1.0));
	ROUGHNESS = mix(0.85, mix(0.12, 0.05, realistic), max(glass, night_lamp));
	METALLIC = glass * 0.4 * (1.0 - realistic);
	vec3 glow = paint * is_finish(finish, 2.0);
	// Une vitrine n'attend pas la nuit noire.
	float dusk = smoothstep(0.02, 0.3, night);
	ALBEDO *= 1.0 - 0.8 * night_lamp;
	glow += paint * night_lamp * dusk;
	// Un néon a le cœur presque blanc.
	float beat = step(0.35, fract(TIME * 0.55 + seed * 0.37)) * 0.85 + 0.15;
	glow += (paint * 1.5 + 0.25) * (neon + blink * beat) * mix(0.25, neon_boost, dusk);
	if (is_wall > 0.5) {
		vec3 out_way = normalize(side);
		if (abs(out_way.y) > 0.5) {
			ALBEDO = mix(tint * 0.6, vec3(0.16), curtain);
		} else {
			vec2 size = mix(vec2(3.2, 3.4), vec2(1.7, 3.6), curtain);
			vec2 spot = vec2(dot(place, normalize(vec3(out_way.z, 0.0, -out_way.x))), place.y) / size;
			vec2 cell = floor(spot);
			vec2 inside = abs(fract(spot) - 0.5);
			vec2 reach = mix(vec2(0.31, 0.24), vec2(0.45, 0.36), curtain);
			vec2 blur = fwidth(spot);
			vec2 edge = 1.0 - smoothstep(reach - blur * 0.5, reach + blur * 0.5 + 0.001, inside);
			// Au loin, les fenêtres se fondent en une moyenne : sinon la façade scintille.
			float far = 0.85 * smoothstep(0.25, 0.75, max(blur.x, blur.y));
			float window = mix(edge.x * edge.y, 4.0 * reach.x * reach.y, far);
			float face_seed = seed + floor(out_way.x * 3.0) * 11.0 + floor(out_way.z * 3.0) * 5.0;
			float own = hash(vec3(cell, face_seed));
			// Les bureaux s'éclairent par étages entiers, les chambres une à une.
			float whole = hash(vec3(cell.y, face_seed, 3.0));
			float chance = mix(own, own * 0.5 + whole * 0.5, curtain);
			// Les premières s'allument dès le crépuscule.
			float share = smoothstep(0.0, 0.75, night) * mix(0.5, 0.46, curtain);
			float lit = mix(smoothstep(0.0, 0.04, share - chance), share * 0.8, far);
			vec3 lamp = mix(vec3(1.0, 0.62, 0.3), vec3(0.65, 0.8, 1.0), step(0.72, hash(vec3(cell.yx, face_seed + 7.0))));
			lamp *= 0.45 + 0.55 * own / max(share, 0.05);
			vec3 wall = mix(tint, paint, curtain);
			vec3 pane = mix(vec3(0.03, 0.05, 0.08), tint * 0.35, curtain);
			ALBEDO = mix(wall, pane, window);
			ROUGHNESS = mix(0.85, mix(0.1, 0.05, realistic), window);
			// Une vitre n'est pas un métal ; celle d'un mur-rideau porte une couche qui l'est.
			METALLIC = window * mix(mix(0.2, 0.0, realistic), mix(0.75, 0.85, realistic), curtain);
			glow = lamp * lit * window * 0.85;
			// Le néon de l'enseigne lèche le crépi au-dessus de l'auvent.
			float wash = exp(-max(place.y - 4.0, 0.0) * 0.28) + 0.12;
			glow += paint * tint * wash * dusk * 0.55 * (1.0 - curtain) * (1.0 - window);
		}
	}
	EMISSION = glow;
}
