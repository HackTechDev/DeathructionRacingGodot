shader_type spatial;
// Passant qui va et vient. Peau (finition 4) variée d'une personne à l'autre.
varying flat float seed;

void vertex() {
	seed = float(INSTANCE_ID);
	float pace = 0.9 + 0.5 * fract(seed * 0.618);
	float reach = 7.0 + 6.0 * fract(seed * 0.37);
	float trip = fract(TIME * pace / (4.0 * reach) + fract(seed * 0.754)) * 2.0;
	float way = trip < 1.0 ? 1.0 : -1.0;
	float along = trip < 1.0 ? trip : 2.0 - trip;
	// Les jambes et les bras balancent, plus fort loin de la hanche.
	float swing = sin(TIME * pace * 4.2 + seed) * sign(VERTEX.x + 0.0001);
	VERTEX.z += swing * max(0.9 - VERTEX.y, 0.0) * 0.45;
	VERTEX.xz *= way;
	NORMAL.xz *= way;
	VERTEX.z += (along - 0.5) * 2.0 * reach;
}

void fragment() {
	vec3 paint = pow(vec3(UV, UV2.x), vec3(2.2));
	float tinted = step(0.5, UV2.y) * step(UV2.y, 1.5);
	float skin = step(3.5, UV2.y);
	vec3 tone = mix(vec3(0.78, 0.5, 0.36), vec3(0.16, 0.08, 0.05), pow(fract(seed * 0.7549), 2.0));
	ALBEDO = mix(paint * mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), tinted), tone, skin);
	ROUGHNESS = 1.0;
}
