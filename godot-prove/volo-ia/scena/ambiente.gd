extends Node3D
## Cielo di mattina, sole basso e mare. Solo grafica.

const CIELO: Shader = preload("res://scena/cielo.gdshader")
const MARE: Shader = preload("res://scena/mare.gdshader")
## verso il sole: basso (circa 20 gradi), di mattina
var sole: Vector3 = Vector3(0.80, 0.36, -0.48).normalized()
var mare: MeshInstance3D = null


func _ready() -> void:
	var rumore: FastNoiseLite = FastNoiseLite.new()
	rumore.seed = 1942
	rumore.frequency = 0.008
	rumore.fractal_octaves = 5
	var nuvole: NoiseTexture2D = _trama(rumore, false)
	var onde: NoiseTexture2D = _trama(rumore, true)

	var cielo: ShaderMaterial = ShaderMaterial.new()
	cielo.shader = CIELO
	cielo.set_shader_parameter(&"sole_dir", sole)
	cielo.set_shader_parameter(&"nuvole", nuvole)
	var sky: Sky = Sky.new()
	sky.sky_material = cielo
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY

	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var luce: DirectionalLight3D = DirectionalLight3D.new()
	luce.light_color = Color(1.0, 0.93, 0.83)
	luce.light_energy = 1.2
	luce.light_specular = 0.45
	luce.shadow_enabled = true
	luce.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	luce.directional_shadow_max_distance = 160.0
	luce.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	luce.shadow_normal_bias = 1.5
	add_child(luce)
	luce.look_at_from_position(sole, Vector3.ZERO, Vector3.UP)

	# luce di riempimento dal cielo, dalla parte opposta al sole: in controluce gli aerei non diventano sagome nere
	var riempi: DirectionalLight3D = DirectionalLight3D.new()
	riempi.light_color = Color(0.66, 0.78, 1.0)
	riempi.light_energy = 0.35
	riempi.light_specular = 0.2
	riempi.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(riempi)
	riempi.look_at_from_position(Vector3(-sole.x, 0.35, -sole.z), Vector3.ZERO, Vector3.UP)

	var piano: PlaneMesh = PlaneMesh.new()
	piano.size = Vector2(90000.0, 90000.0)
	var acqua: ShaderMaterial = ShaderMaterial.new()
	acqua.shader = MARE
	acqua.set_shader_parameter(&"sole_dir", sole)
	acqua.set_shader_parameter(&"onde", onde)
	mare = MeshInstance3D.new()
	mare.mesh = piano
	mare.material_override = acqua
	mare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mare)


func _trama(rumore: FastNoiseLite, normali: bool) -> NoiseTexture2D:
	var t: NoiseTexture2D = NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = rumore
	t.as_normal_map = normali
	t.bump_strength = 14.0
	return t


## il mare segue la camera: le onde sono calcolate sulla posizione nel mondo, quindi non si vede che si muove
func segui(occhio: Vector3) -> void:
	mare.position = Vector3(occhio.x, 0.0, occhio.z)
