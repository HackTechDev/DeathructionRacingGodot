shader_type spatial;
// Objet du décor en une seule surface : la couleur est dans UV et UV2.x, la finition dans
// UV2.y (voir SceneryModel.Finish).
// Obscurité, de 0 (jour) à 1 (nuit), tenue à jour par Daylight.
global uniform float night;
// 1 = verre réaliste, 0 = aspect d'origine (voir SurfaceLook).
global uniform float realistic;
// Balancement des bateaux au mouillage, 0 = immobile.
uniform float sway = 0.0;
// Chaque maison allume à son heure.
varying flat float bedtime;

void vertex() {
	bedtime = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
	float roll = sin(TIME * 0.9 + bedtime * 6.3) * 0.05 * sway;
	VERTEX.x += VERTEX.y * roll;
	VERTEX.y += sin(TIME * 1.2 + bedtime * 9.0) * 0.14 * sway - VERTEX.x * roll;
}

void fragment() {
	vec3 paint = pow(vec3(UV, UV2.x), vec3(2.2));
	float tinted = step(0.5, UV2.y) * step(UV2.y, 1.5);
	float lamp = step(1.5, UV2.y) * step(UV2.y, 2.5);
	float glass = step(2.5, UV2.y) * step(UV2.y, 3.5);
	float night_lamp = step(4.5, UV2.y);
	float is_lit = night_lamp * smoothstep(0.0, 0.1, night - 0.1 - bedtime * 0.6);
	ALBEDO = paint * mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), tinted) * mix(1.0, 0.12, night_lamp);
	EMISSION = paint * (lamp + is_lit);
	ROUGHNESS = mix(0.9, mix(0.15, 0.05, realistic), max(glass, night_lamp));
	METALLIC = glass * 0.4 * (1.0 - realistic);
}
