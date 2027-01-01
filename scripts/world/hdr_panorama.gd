class_name HdrPanorama
extends RefCounted
## Peint l'image HDR d'un ciel : dégradé, soleil bien plus lumineux que le blanc et nuages.
## Panorama à 360°, deux fois plus large que haut, en lumière linéaire.

## Les nuages sont projetés sur un plafond, relevé d'autant pour ne pas s'étirer sans fin.
const CEILING: float = 0.14
const CLOUD_SEED: int = 7
## Éclat du cœur du soleil, puis de son halo, pour une énergie de 1.
const SUN_CORE: float = 14.0
const SUN_HALO: float = 0.45


## Peut tourner hors du fil principal : ne lit que `preset`.
static func paint(preset: SkyPreset, height: int) -> Image:
	var width: int = height * 2
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = CLOUD_SEED
	noise.frequency = 0.55
	noise.fractal_octaves = 4
	var top: Color = preset.sky_top_color.srgb_to_linear()
	var horizon: Color = preset.sky_horizon_color.srgb_to_linear()
	var ground_near: Color = preset.ground_horizon_color.srgb_to_linear()
	var ground_far: Color = preset.ground_bottom_color.srgb_to_linear()
	var cover: float = preset.cloud_cover
	# Les nuages voilent le soleil.
	var sun: Color = preset.sun_color.srgb_to_linear() * preset.sun_energy * (1.0 - cover * 0.85)
	var sun_way: Vector3 = sun_direction(preset)
	var pixels: PackedFloat32Array = []
	pixels.resize(width * height * 3)
	var at: int = 0
	for y: int in height:
		var tilt: float = PI * (y + 0.5) / height
		var up: float = cos(tilt)
		var flat: float = sin(tilt)
		var base: Color = horizon.lerp(top, 1.0 - exp(-up * 4.2)) if up > 0.0 \
				else ground_near.lerp(ground_far, 1.0 - exp(up * 6.0))
		var cloud: Color = horizon.lerp(top, 0.3) * 1.25
		var thickness: float = smoothstep(0.01, 0.16, up) * 0.85
		for x: int in width:
			var turn: float = TAU * (x + 0.5) / width
			var way: Vector3 = Vector3(sin(turn) * flat, up, -cos(turn) * flat)
			var color: Color = base
			if up > 0.0:
				var toward: float = maxf(way.dot(sun_way), 0.0)
				var veil: float = 0.0
				if thickness > 0.0 and cover > 0.0:
					var reach: float = 1.0 / (up + CEILING)
					var shape: float = noise.get_noise_2d(way.x * reach, way.z * reach) * 0.9 + 0.5
					veil = smoothstep(1.0 - cover, 1.35 - cover, shape) * thickness
				color = color.lerp(cloud + sun * 0.3 * toward * toward, veil)
				color += sun * (SUN_HALO * pow(toward, 50.0)
						+ SUN_CORE * pow(toward, 2500.0) * (1.0 - veil * 0.8))
			pixels[at] = color.r
			pixels[at + 1] = color.g
			pixels[at + 2] = color.b
			at += 3
	var image: Image = Image.create_from_data(
			width, height, false, Image.FORMAT_RGBF, pixels.to_byte_array())
	# Deux fois plus léger, et filtré par toutes les cartes graphiques.
	image.convert(Image.FORMAT_RGBAH)
	return image


## Vers le soleil, tel que `Daylight` oriente la lumière.
static func sun_direction(preset: SkyPreset) -> Vector3:
	return Basis.from_euler(Vector3(deg_to_rad(-preset.sun_elevation),
			deg_to_rad(preset.sun_azimuth), 0.0)) * Vector3.BACK
