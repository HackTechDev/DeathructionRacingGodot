shader_type spatial;
// Objet du décor en une seule surface : la couleur est dans UV et UV2.x, la finition dans
// UV2.y (voir SceneryModel.Finish).
void fragment() {
	vec3 paint = pow(vec3(UV, UV2.x), vec3(2.2));
	float tinted = step(0.5, UV2.y) * step(UV2.y, 1.5);
	float lamp = step(1.5, UV2.y) * step(UV2.y, 2.5);
	float glass = step(2.5, UV2.y);
	ALBEDO = paint * mix(vec3(1.0), pow(COLOR.rgb, vec3(2.2)), tinted);
	EMISSION = paint * lamp;
	ROUGHNESS = mix(0.9, 0.15, glass);
	METALLIC = glass * 0.4;
}
