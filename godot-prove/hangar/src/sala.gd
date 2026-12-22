class_name Sala
extends Node3D
## La sala: il capannone Meshy di Davide più ciò che è ammesso fare in codice (pavimento, pedana, luci, pulviscolo,
## cielo). Il capannone si ingrandisce con l'aereo; il centro della sala sta a z = -spostamento, l'aereo nell'origine.

const LARGO_GIOCO: float = 31.4   # larghezza del capannone nel gioco (grafica/flotta.js)
const FONDO: float = -0.06
const MARGINE: float = 0.55       # la camera resta entro questa frazione della mezza sala
const SCALA_MIN: float = 1.6

var scala: float = SCALA_MIN
var dimensioni: Vector3 = Vector3(31.4, 9.4, 34.0)   # rimisurate dal modello
var ambiente: Environment
var polvere: MultiMeshInstance3D
var sole: DirectionalLight3D
var edificio: MeshInstance3D
var triangoli_edificio: TriangleMesh
var _guscio: Node3D = Node3D.new()
var _lampade: Array[SpotLight3D] = []
var _coni: Array[MeshInstance3D] = []
var _pedana: MeshInstance3D

func _ready() -> void:
	_crea_ambiente()
	add_child(_guscio)
	_crea_edificio()
	_crea_pavimento()
	_crea_luci()
	_crea_polvere()
	imposta_scala(SCALA_MIN)

func spostamento() -> float:
	return FONDO * dimensioni.z * scala

## mezze misure dello spazio in cui può stare la camera (x, z) e centro in z
func limiti() -> Vector3:
	return Vector3(dimensioni.x * 0.5 * scala * MARGINE, dimensioni.z * 0.5 * scala * MARGINE, -spostamento())

func imposta_scala(k: float) -> void:
	scala = k
	_guscio.scale = Vector3.ONE * k
	_guscio.position = Vector3(0.0, 0.0, -spostamento())
	var alto: float = dimensioni.y * 0.72 * k
	var posti: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(-0.24, -0.2), Vector2(0.24, 0.18)]
	for i: int in _lampade.size():
		var p: Vector3 = Vector3(posti[i].x * dimensioni.x * k, alto, posti[i].y * dimensioni.z * k)
		_lampade[i].position = p
		_lampade[i].spot_range = alto * 2.2
		# energia a distanza: l'attenuazione di Godot va con spot_range, qui basta tenerla costante
		_coni[i].position = p - Vector3(0.0, alto * 0.5, 0.0)
		var raggio: float = alto * 0.55
		_coni[i].scale = Vector3(raggio, alto, raggio)
	if polvere != null:   # il nodo si scala sulla sala: i granelli stanno in un box di ±1
		var g: float = maxf(1.0, k * 0.8)
		polvere.scale = Vector3(9.0, 3.5, 9.0) * g
		polvere.position = Vector3(0.0, 3.8 * g, 0.0)

func _crea_ambiente() -> void:
	var cielo: Sky = Sky.new()
	var sm: ShaderMaterial = ShaderMaterial.new()
	var sh: Shader = Shader.new()
	# fuori dal portone il cielo; nei riflessi (cubemap) l'interno di un hangar, come ambiente() di hangar3d.js
	sh.code = """shader_type sky;
void sky() {
	vec3 d = normalize(EYEDIR);
	if (AT_CUBEMAP_PASS) {
		vec3 c = d.y > 0.0 ? mix(vec3(0.20, 0.19, 0.17), vec3(0.06, 0.06, 0.065), smoothstep(0.0, 0.8, d.y))
			: mix(vec3(0.17, 0.16, 0.15), vec3(0.08, 0.08, 0.075), smoothstep(0.0, -0.8, d.y));
		float porta = smoothstep(0.35, 0.6, d.z) * smoothstep(0.65, 0.3, abs(d.x)) * smoothstep(0.6, 0.05, d.y) * smoothstep(-0.2, 0.0, d.y);
		c += vec3(1.0, 1.05, 1.15) * porta * 0.9;
		float lampada = pow(max(d.y, 0.0), 10.0) * (0.5 + 0.5 * sin(d.x * 9.0) * sin(d.z * 9.0));
		c += vec3(1.0, 0.86, 0.62) * lampada * 2.0;
		COLOR = c;
	} else {
		vec3 c = mix(vec3(0.80, 0.80, 0.76), vec3(0.45, 0.62, 0.80), smoothstep(0.0, 0.3, d.y));
		c = mix(c, vec3(0.22, 0.36, 0.56), smoothstep(0.25, 0.9, d.y));
		c = mix(c, vec3(0.45, 0.43, 0.38), smoothstep(0.0, -0.05, d.y));
		// dal portone il cielo si vede solo basso: più in alto resta buio, così i buchi del tetto (modello alleggerito) non brillano
		COLOR = mix(c, vec3(0.035, 0.032, 0.028), smoothstep(0.30, 0.45, d.y));
	}
}"""
	sm.shader = sh
	cielo.sky_material = sm
	cielo.radiance_size = Sky.RADIANCE_SIZE_128
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = cielo
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("7d7a74")
	ambiente.ambient_light_energy = 0.5
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_white = 4.0
	ambiente.fog_enabled = true
	ambiente.fog_light_color = Color("6f695c")
	ambiente.fog_density = 0.0022
	ambiente.fog_sky_affect = 0.0
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		ambiente.tonemap_exposure = 1.45   # il renderer mobile esce più scuro del browser: si pareggia con l'esposizione
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = ambiente
	add_child(we)

func _crea_edificio() -> void:
	var modello: Node = (load("res://modelli/edificio-hangar.glb") as PackedScene).instantiate()
	var origine: MeshInstance3D
	for m: MeshInstance3D in Aereo.mesh_di(modello):
		if String(m.name) != "lod":   # il file porta anche la copia da lontano: qui non serve
			origine = m
	edificio = MeshInstance3D.new()
	edificio.name = "Capannone"
	edificio.mesh = _con_normali(origine.mesh)
	var base: AABB = origine.transform * origine.mesh.get_aabb()
	var k: float = LARGO_GIOCO / base.size.x
	dimensioni = base.size * k
	edificio.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(-base.get_center().x, -base.position.y, -base.get_center().z) * k) * origine.transform
	var mat: BaseMaterial3D = origine.mesh.surface_get_material(0).duplicate() as BaseMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED   # si guarda da dentro
	mat.albedo_color = Color(0.72, 0.69, 0.62)   # lamiera invecchiata, più calda e scura del modello
	mat.roughness = 0.9
	edificio.material_override = mat
	edificio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	triangoli_edificio = edificio.mesh.generate_triangle_mesh()
	_guscio.add_child(edificio)
	modello.free()

# il .glb del capannone non ha le normali (il web le calcola al volo): si fanno qui, a facce piatte, con le tangenti
func _con_normali(m: Mesh) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.create_from(m, 0)
	st.deindex()
	st.generate_normals()
	st.generate_tangents()
	var r: ArrayMesh = st.commit()
	r.surface_set_material(0, m.surface_get_material(0))
	return r

# cemento a lastre con macchie d'olio: rumore fisso, le foto si ripetono
func _texture_cemento() -> ImageTexture:
	var n: int = 512
	var img: Image = Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var caso: RandomNumberGenerator = RandomNumberGenerator.new()
	caso.seed = 7
	var rumore: FastNoiseLite = FastNoiseLite.new()
	rumore.seed = 11
	rumore.frequency = 0.012
	var macchie: Array[Vector3] = []
	for i: int in 7:
		macchie.append(Vector3(caso.randf() * n, caso.randf() * n, 14.0 + caso.randf() * 40.0))
	for y: int in n:
		for x: int in n:
			var v: float = 0.44 + rumore.get_noise_2d(x, y) * 0.07 + (caso.randf() - 0.5) * 0.07
			for m: Vector3 in macchie:
				var d: float = Vector2(x - m.x, y - m.y).length() / m.z
				if d < 1.0:
					v *= 1.0 - 0.28 * (1.0 - d * d)
			if x < 3 or y < 3:
				v *= 0.55
			img.set_pixel(x, y, Color(v, v * 0.995, v * 0.97))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _texture_pedana() -> ImageTexture:
	var n: int = 512
	var img: Image = Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y: int in n:
		for x: int in n:
			var p: Vector2 = Vector2(x, y) / (n * 0.5) - Vector2.ONE
			var r: float = p.length()
			var c: Color = Color(0.0, 0.0, 0.0, 0.0)
			var giallo: Color = Color(0.82, 0.62, 0.10, 0.85)
			if absf(r - 0.97) < 0.008 or (absf(r - 0.92) < 0.022 and fposmod(atan2(p.y, p.x) * 16.0 / PI, 1.0) < 0.6):
				c = giallo
			elif absf(r - 0.8) < 0.007:
				c = Color(0.82, 0.80, 0.74, 0.7)
			elif r > 0.66 and r < 0.9 and minf(absf(p.x), absf(p.y)) < 0.012:
				c = giallo
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _crea_pavimento() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = _texture_cemento()
	mat.uv1_scale = Vector3(75.0, 75.0, 1.0)   # lastre di 8 m
	mat.roughness = 0.5
	mat.metallic_specular = 0.4
	var piano: PlaneMesh = PlaneMesh.new()
	piano.size = Vector2(600.0, 600.0)
	piano.subdivide_width = 30
	piano.subdivide_depth = 30
	var p: MeshInstance3D = MeshInstance3D.new()
	p.mesh = piano
	p.material_override = mat
	p.name = "Pavimento"
	add_child(p)
	var mp: StandardMaterial3D = StandardMaterial3D.new()
	mp.albedo_texture = _texture_pedana()
	mp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mp.roughness = 0.55
	var q: PlaneMesh = PlaneMesh.new()
	q.size = Vector2.ONE
	_pedana = MeshInstance3D.new()
	_pedana.mesh = q
	_pedana.material_override = mp
	_pedana.position.y = 0.02
	add_child(_pedana)

func posa_pedana(diametro: float) -> void:
	_pedana.scale = Vector3(diametro, 1.0, diametro)

func _crea_luci() -> void:
	sole = DirectionalLight3D.new()   # la luce del giorno che entra dal portone (+z)
	sole.rotation = Vector3(deg_to_rad(-24.0), deg_to_rad(24.0), 0.0)
	sole.light_color = Color("fff0d6")
	# il browser schiarisce di più la chiazza di sole: meno energia
	sole.light_energy = 1.55 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.9
	sole.shadow_enabled = true
	sole.directional_shadow_max_distance = 60.0
	sole.directional_shadow_split_1 = 0.45
	sole.shadow_normal_bias = 2.5
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sole.shadow_blur = 1.5
	add_child(sole)
	var controluce: DirectionalLight3D = DirectionalLight3D.new()
	controluce.rotation = Vector3(deg_to_rad(-25.0), deg_to_rad(-150.0), 0.0)
	controluce.light_color = Color("ffd9ac")
	controluce.light_energy = 0.3
	controluce.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(controluce)
	var cono: CylinderMesh = CylinderMesh.new()
	cono.top_radius = 0.1
	cono.bottom_radius = 1.0
	cono.height = 1.0
	cono.radial_segments = 24
	cono.rings = 1
	cono.cap_top = false
	cono.cap_bottom = false
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
varying float quota;
void vertex() { quota = VERTEX.y + 0.5; }
void fragment() {
	float lato = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float forza = 0.07 * lato * smoothstep(0.0, 0.85, quota) * (1.0 - smoothstep(0.92, 1.0, quota));
	ALBEDO = vec3(1.0, 0.82, 0.55) * forza;
	ALPHA = 1.0;
}"""
	var mc: ShaderMaterial = ShaderMaterial.new()
	mc.shader = sh
	for i: int in 3:
		var l: SpotLight3D = SpotLight3D.new()
		l.rotation.x = -PI / 2.0
		l.light_color = Color("ffe2b4")
		l.light_energy = 5.0 if i == 0 else 3.2
		l.spot_angle = 42.0
		l.spot_angle_attenuation = 1.2
		l.spot_attenuation = 0.6
		l.shadow_enabled = i == 0
		add_child(l)
		_lampade.append(l)
		var c: MeshInstance3D = MeshInstance3D.new()
		c.mesh = cono
		c.material_override = mc
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		_coni.append(c)

# granelli nella luce: un solo MultiMesh, posizioni fisse (le foto si ripetono), il moto lo fa lo shader
func _crea_polvere() -> void:
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var sh: Shader = Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float fermo = 0.0;
void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz + mat3(MODEL_MATRIX) * INSTANCE_CUSTOM.xyz;
	float t = TIME * (1.0 - fermo) * 0.12 + INSTANCE_CUSTOM.w * 40.0;
	centro += vec3(sin(t * 0.7 + INSTANCE_CUSTOM.w * 9.0), sin(t * 0.5), cos(t * 0.6)) * 0.6;
	vec3 destra = INV_VIEW_MATRIX[0].xyz;
	vec3 su = INV_VIEW_MATRIX[1].xyz;
	vec3 p = centro + (destra * VERTEX.x + su * VERTEX.y) * (0.5 + INSTANCE_CUSTOM.w);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(1.0, 0.9, 0.7) * 0.22 * max(0.0, 1.0 - d);
	ALPHA = 1.0;
}"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = 260
	var caso: RandomNumberGenerator = RandomNumberGenerator.new()
	caso.seed = 5
	for i: int in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(caso.randf_range(-1.0, 1.0), caso.randf_range(-1.0, 1.0), caso.randf_range(-1.0, 1.0), caso.randf()))
	polvere = MultiMeshInstance3D.new()
	polvere.multimesh = mm
	polvere.material_override = mat
	polvere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	polvere.custom_aabb = AABB(Vector3(-3.0, -3.0, -3.0), Vector3(6.0, 6.0, 6.0))
	add_child(polvere)
