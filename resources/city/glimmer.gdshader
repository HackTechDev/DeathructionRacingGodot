shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
// Reflet d'une lumière sur le sol mouillé ou sur l'eau. L'exemplaire est placé à la lumière ;
// son échelle donne sa largeur (x) et sa hauteur au-dessus du sol (y). Le quadrilatère se
// couche au sol, là où l'œil verrait le reflet, étiré vers lui.
global uniform float night;
// 1 = eau, ridée ; 0 = bitume.
uniform float is_water = 0.0;
varying vec3 world;
varying float presence;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void vertex() {
	vec3 lamp = MODEL_MATRIX[3].xyz;
	float width = length(MODEL_MATRIX[0].xyz);
	float height = length(MODEL_MATRIX[1].xyz);
	float ground = lamp.y - height;
	float eye = max(CAMERA_POSITION_WORLD.y - ground, 0.2);
	vec2 toward = lamp.xz - CAMERA_POSITION_WORLD.xz;
	float gap = max(length(toward), 0.1);
	toward /= gap;
	// Tout près, le reflet s'étalerait sous la voiture.
	presence = smoothstep(6.0, 22.0, gap);
	// Points où se reflèteraient une lumière bien plus haute, puis bien plus basse.
	float near = gap * eye / (eye + height * 2.6);
	float far = gap * eye / (eye + height * 0.35);
	float along = mix(near, far, UV.y);
	vec2 place = CAMERA_POSITION_WORLD.xz + toward * along
			+ vec2(-toward.y, toward.x) * (UV.x - 0.5) * width * mix(0.55, 1.0, along / gap);
	world = vec3(place.x, ground + 0.05, place.y);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float shape = pow(1.0 - across, 1.6) * smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.6, UV.y);
	float wet = mix(0.35 + 0.65 * smoothstep(0.35, 0.7, noise(world.xz * vec2(0.5, 0.6))),
			0.25 + 0.75 * smoothstep(0.4, 0.65, noise(world.xz * vec2(0.35, 0.9) + TIME * vec2(0.5, 0.9))), is_water);
	ALBEDO = COLOR.rgb;
	ALPHA = shape * wet * smoothstep(0.05, 0.4, night) * 0.5 * presence;
}
