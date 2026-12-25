shader_type spatial;
// Passant qui va et vient, et s'écarte de la voiture du joueur. Peau (finition 4) variée d'une personne à l'autre.
// 0 pour qui reste sur place.
uniform float stride = 1.0;
// Voiture à éviter (repère du monde).
uniform vec3 danger = vec3(0.0, -1000.0, 0.0);
// 1 pour qui traverse au feu : attend l'heure `walk_start` du cycle, puis passe.
uniform float crossing = 0.0;
uniform float clock = 0.0;
uniform float walk_start = 24.0;
uniform float cycle = 33.0;
// Temps de marche (s), et orage : de 0 à 1, les rues se vident.
uniform float walk_time = 0.0;
uniform float alarm = 0.0;
varying flat float seed;

void vertex() {
	seed = float(INSTANCE_ID);
	float pace = 0.9 + 0.5 * fract(seed * 0.618);
	float reach = 7.0 + 6.0 * fract(seed * 0.37);
	float trip = fract(walk_time * pace / (4.0 * reach) + fract(seed * 0.754)) * 2.0;
	float way = trip < 1.0 ? 1.0 : -1.0;
	float along = trip < 1.0 ? trip : 2.0 - trip;
	// Traversée : un cycle dans un sens, le suivant dans l'autre.
	float turn = floor((clock - walk_start) / cycle);
	float part = clamp((mod(clock - walk_start, cycle) - 0.4 - fract(seed * 0.71)) / 7.0, 0.0, 1.0);
	float moving = step(0.001, part) * step(part, 0.999);
	float heading = mod(turn + seed, 2.0) < 1.0 ? 1.0 : -1.0;
	// Les jambes et les bras balancent, plus fort loin de la hanche.
	float swing = sin(walk_time * pace * 4.2 + seed) * sign(VERTEX.x + 0.0001);
	VERTEX.z += swing * max(0.9 - VERTEX.y, 0.0) * 0.45 * max(stride, crossing * moving);
	if (stride > 0.5) {
		VERTEX.xz *= way;
		NORMAL.xz *= way;
	}
	if (crossing > 0.5) {
		VERTEX.xz *= heading;
		NORMAL.xz *= heading;
	}
	float walked = (along - 0.5) * 2.0 * reach * stride + (part - 0.5) * 15.0 * heading * crossing;
	VERTEX.z += walked;
	vec3 feet = (MODEL_MATRIX * vec4(0.0, 0.0, walked, 1.0)).xyz;
	vec2 gap = feet.xz - danger.xz;
	float fright = (1.0 - smoothstep(2.4, 6.0, length(gap))) * step(abs(feet.y - danger.y), 3.0);
	// Un bond de côté, bras levés.
	vec2 away = normalize(gap + vec2(0.001)) * fright * 3.4;
	vec3 jump = vec3(away.x, sin(min(fright, 1.0) * 3.14159) * 0.7, away.y);
	if (fright > 0.0) {
		VERTEX.y += step(0.22, abs(VERTEX.x)) * step(0.84, VERTEX.y) * stride * max(1.4 - VERTEX.y, 0.0) * 1.8 * min(fright * 2.0, 1.0);
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * jump;
	// Chacun trouve un porche à son tour.
	VERTEX *= 1.0 - step(fract(seed * 0.531) * 1.25 + 0.05, alarm);
}

void fragment() {
	vec3 paint = pow(vec3(UV, UV2.x), vec3(2.2));
	float tinted = step(0.5, UV2.y) * step(UV2.y, 1.5);
	float skin = step(3.5, UV2.y);
	vec3 tone = mix(vec3(0.78, 0.5, 0.36), vec3(0.16, 0.08, 0.05), pow(fract(seed * 0.7549), 2.0));
	ALBEDO = mix(paint * mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), tinted), tone, skin);
	ROUGHNESS = 1.0;
}
