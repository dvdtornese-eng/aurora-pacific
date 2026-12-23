class_name SalaHangar
extends Node3D
## La sala attorno all'aereo: il capannone (quello dell'area modelli se c'è, altrimenti il Meshy del gioco), il piazzale,
## il portone aperto sul cielo, le luci, i fasci e il pulviscolo. Si ingrandisce con l'aereo; l'aereo sta nell'origine.

const SUO: String = "res://mezzi/edifici/hangar/hangar.tscn"
const MESHY: String = "res://interfaccia/hangar/sala/edificio-hangar.glb"
const QUI: String = "res://interfaccia/hangar/sala/"
const LARGO_GIOCO: float = 31.4   ## larghezza del capannone Meshy nel gioco (grafica/flotta.js)
const FONDO: float = -0.06        ## il centro della sala sta un po' dietro l'aereo (frazione della profondità)
const MARGINE: float = 0.68       ## la camera resta entro questa frazione della mezza sala
const SCALA_MIN: float = 1.55
const SOLE_ALTO: float = 13.0     ## gradi: l'alba, ombre lunghe verso la camera
const SOLE_LATO: float = -9.0     ## gradi dal mezzo del portone: nella prima schermata il sole sta dietro l'aereo, a sinistra
const ACCENSIONE: float = 2.2     ## secondi perché le lampade arrivino alla luce piena, all'apertura

var scala: float = 0.0
var dimensioni: Vector3 = Vector3(31.4, 9.4, 34.0)   ## a scala 1, misurate dal modello
var edificio: Node3D
var ambiente: Environment
var pavimento: MeshInstance3D
var leggera: bool = false

var _guscio: Node3D = Node3D.new()
var _mat_pavimento: ShaderMaterial = ShaderMaterial.new()
var _mat_capannone: ShaderMaterial
var _sole: DirectionalLight3D
var _chiave: SpotLight3D
var _taglio: SpotLight3D
var _controluce: SpotLight3D      ## dall'alba: accende il bordo delle ali e della schiena
var _polvere: MultiMeshInstance3D
var _fasci: Array[MeshInstance3D] = []
var _alone: MeshInstance3D
var _mat_cielo: ShaderMaterial
var _specchio: SpecchioHangar = null
var _luci: Dictionary[Light3D, float] = {}     # ogni luce e la sua forza piena
var _acceso: float = 1.0


func _ready() -> void:
	_guscio.name = "Guscio"
	add_child(_guscio)
	_crea_ambiente()
	_crea_edificio()
	_crea_pavimento()
	_crea_luci()
	imposta_scala(SCALA_MIN)


## ombre, bagliore, pulviscolo: quanto il dispositivo può permettersi
func imposta_profilo(p: ProfiloGrafico) -> void:
	leggera = p.leggero()
	ambiente.ssao_enabled = p.ssao
	ambiente.ssao_radius = 1.2
	ambiente.ssao_intensity = 2.4
	ambiente.glow_enabled = p.bagliore
	_sole.shadow_enabled = p.ombre_cascate > 0
	_sole.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if p.ombre_cascate < 3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_chiave.shadow_enabled = not leggera
	_taglio.visible = not leggera or p.come() == &"mobile"
	if _specchio == null:
		_specchio = SpecchioHangar.new()
		add_child(_specchio)
		_mat_pavimento.set_shader_parameter("specchio", _specchio.get_texture())
		_mat_pavimento.set_shader_parameter("specchio_forza", 1.0)
	if _polvere != null:
		_polvere.queue_free()
		_polvere = null
	if p.particelle_densita > 0.0:         # anche nel browser, ma meno granelli: è un solo disegno di quadratini
		_crea_polvere(int((110.0 if leggera else 240.0) * p.particelle_densita))
		_posa_polvere()


## 0 = la sala ancora buia, poi si accende da sola in ACCENSIONE secondi (ci pensa `avanza`)
func accendi(quanto: float) -> void:
	_acceso = clampf(quanto, 0.0, 1.0)
	_luce()


func avanza(dt: float) -> void:
	if _acceso < 1.0:
		_acceso = minf(1.0, _acceso + dt / ACCENSIONE)
		_luce()


## l'aereo riflesso nel pavimento, visto da questa camera
func rifletti(camera: Camera3D) -> void:
	if _specchio != null and is_visible_in_tree():
		_specchio.segui(camera)


## prima l'alba, poi le lampade, che prendono con un tremolio
func _luce() -> void:
	var alba: float = lerpf(0.35, 1.0, smoothstep(0.0, 0.6, _acceso))
	var lampade: float = smoothstep(0.35, 0.95, _acceso)
	if _acceso > 0.35 and _acceso < 0.8:
		lampade *= 0.72 + 0.28 * sin(_acceso * 95.0)
	for l: Light3D in _luci:
		l.light_energy = _luci[l] * (alba if l == _sole or l == _controluce else lampade)
	_mat_cielo.set_shader_parameter("acceso", alba)
	if _mat_capannone != null:
		_mat_capannone.set_shader_parameter("acceso", lampade)
	_mat_pavimento.set_shader_parameter("acceso", alba)


## mezze misure dello spazio in cui può stare la camera (x, z), centro in z e altezza massima
func limiti() -> Vector4:
	return Vector4(dimensioni.x * 0.5 * scala * MARGINE, dimensioni.z * 0.5 * scala * MARGINE, centro_z(), dimensioni.y * scala * 0.74)


func centro_z() -> float:
	return FONDO * dimensioni.z * scala


func porta_z() -> float:
	return centro_z() + dimensioni.z * 0.5 * scala


func imposta_scala(k: float) -> void:
	if is_equal_approx(k, scala):
		return
	scala = k
	_guscio.scale = Vector3.ONE * k
	_guscio.position = Vector3(0.0, 0.0, centro_z())
	var alto: float = dimensioni.y * k
	var largo: float = dimensioni.x * 0.5 * k
	var lampade: Array[Vector3] = [Vector3(-largo * 0.52, alto * 0.66, centro_z() - dimensioni.z * k * 0.30),
		Vector3(largo * 0.55, alto * 0.66, centro_z() - dimensioni.z * k * 0.12), Vector3(-largo * 0.6, alto * 0.62, centro_z() + dimensioni.z * k * 0.18)]
	if _mat_capannone != null:
		for i: int in lampade.size():
			_mat_capannone.set_shader_parameter("lampada_%d" % (i + 1), lampade[i])
		_mat_capannone.set_shader_parameter("alto", alto * 0.95)
		_mat_capannone.set_shader_parameter("porta_z", porta_z())
		_mat_capannone.set_shader_parameter("lungo", dimensioni.z * k)
		_mat_capannone.set_shader_parameter("largo", largo)
	_mat_pavimento.set_shader_parameter("porta_z", porta_z())
	_mat_pavimento.set_shader_parameter("largo", largo)
	_mat_pavimento.set_shader_parameter("porta_larga", largo * 0.72)
	_mat_pavimento.set_shader_parameter("porta_alta", alto * 0.78)
	# il piazzale finisce poco oltre il portone: più in là c'è il mare del cielo
	var dietro: float = centro_z() - dimensioni.z * 0.5 * k - 4.0
	var davanti: float = porta_z() + 11.0
	(pavimento.mesh as PlaneMesh).size = Vector2(maxf(160.0, largo * 6.0), davanti - dietro)
	pavimento.position = Vector3(0.0, 0.0, (davanti + dietro) * 0.5)
	_posa_luci()
	_posa_polvere()


## la pedana e l'ombra dell'aereo che c'è (o nessuna)
func posa_aereo(a: AereoHangar) -> void:
	var raggio: float = 7.5 if a == null else maxf(a.ingombro.size.x, a.ingombro.size.z) * 0.56
	_mat_pavimento.set_shader_parameter("raggio", raggio)
	_mat_pavimento.set_shader_parameter("ombra_forza", 0.0 if a == null else (0.86 if leggera else 0.62))
	if a != null:
		_mat_pavimento.set_shader_parameter("ombra", a.ombra)
		_mat_pavimento.set_shader_parameter("ombra_rett", a.ombra_rett)
	sposta_ombra(Vector3.RIGHT, 0.0)


func sposta_ombra(verso: Vector3, scarto: float) -> void:
	_mat_pavimento.set_shader_parameter("ombra_verso", Vector2(verso.x, verso.z))
	_mat_pavimento.set_shader_parameter("ombra_scarto", scarto)


func _crea_ambiente() -> void:
	var cielo: Sky = Sky.new()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load(QUI + "cielo.gdshader") as Shader
	_mat_cielo = m
	m.set_shader_parameter("alba", load(QUI + "alba.webp"))
	m.set_shader_parameter("rumore", _rumore(3, 0.02))
	m.set_shader_parameter("sole_verso", _verso_sole())
	cielo.sky_material = m
	cielo.radiance_size = Sky.RADIANCE_SIZE_128
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = cielo
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("7e8288")
	ambiente.ambient_light_energy = 0.55
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_white = 3.2
	ambiente.tonemap_exposure = 1.0
	ambiente.glow_intensity = 0.55
	ambiente.glow_bloom = 0.04
	ambiente.glow_hdr_threshold = 1.05
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = ambiente
	add_child(we)


## verso il sole: lo stesso del faro Sole
static func _verso_sole() -> Vector3:
	return Basis.from_euler(Vector3(deg_to_rad(-SOLE_ALTO), deg_to_rad(SOLE_LATO), 0.0)).z


static func _rumore(seme: int, frequenza: float) -> ImageTexture:
	var r: FastNoiseLite = FastNoiseLite.new()
	r.seed = seme
	r.frequency = frequenza
	r.fractal_octaves = 4
	var img: Image = r.get_seamless_image(256, 256)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _crea_edificio() -> void:
	if ResourceLoader.exists(SUO):
		edificio = (load(SUO) as PackedScene).instantiate() as Node3D
		_guscio.add_child(edificio)
		var tutto: AABB = _ingombro(edificio)
		if tutto.size.x > 1.0:
			dimensioni = tutto.size
		return
	var modello: Node3D = (load(MESHY) as PackedScene).instantiate() as Node3D
	edificio = modello
	edificio.name = "Capannone"
	var base: AABB = _ingombro(modello)
	var k: float = LARGO_GIOCO / base.size.x
	dimensioni = base.size * k
	var casa: Node3D = Node3D.new()
	casa.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(-base.get_center().x, -base.position.y, -base.get_center().z) * k)
	casa.add_child(modello)
	_guscio.add_child(casa)
	_mat_capannone = ShaderMaterial.new()
	_mat_capannone.shader = load(QUI + "capannone.gdshader") as Shader
	for n: Node in modello.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		var originale: BaseMaterial3D = m.mesh.surface_get_material(0) as BaseMaterial3D
		if originale != null:
			_mat_capannone.set_shader_parameter("albedo_tex", originale.albedo_texture)
		m.material_override = _mat_capannone
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


static func _ingombro(radice: Node3D) -> AABB:
	var tutto: AABB
	var primo: bool = true
	for n: Node in radice.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		var b: AABB = AereoHangar._rispetto_a(m, radice.get_parent()) * m.get_aabb()
		tutto = b if primo else tutto.merge(b)
		primo = false
	return tutto


func _crea_pavimento() -> void:
	_mat_pavimento.shader = load(QUI + "pavimento.gdshader") as Shader
	_mat_pavimento.set_shader_parameter("rumore", _rumore(11, 0.035))
	_mat_pavimento.set_shader_parameter("alba", load(QUI + "alba.webp"))
	_mat_pavimento.set_shader_parameter("sole_verso", _verso_sole())
	pavimento = MeshInstance3D.new()
	pavimento.name = "Pavimento"
	var piano: PlaneMesh = PlaneMesh.new()
	piano.subdivide_width = 8
	piano.subdivide_depth = 8
	pavimento.mesh = piano
	pavimento.material_override = _mat_pavimento
	pavimento.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pavimento)


func _crea_luci() -> void:
	_sole = DirectionalLight3D.new()   # il sole basso che entra dal portone
	_sole.name = "Sole"
	_sole.rotation = Vector3(deg_to_rad(-SOLE_ALTO), deg_to_rad(SOLE_LATO), 0.0)
	_sole.light_color = Color("ffefd6")
	_sole.light_energy = 2.1
	_sole.directional_shadow_max_distance = 75.0
	_sole.shadow_normal_bias = 2.0
	_sole.shadow_blur = 1.4
	_sole.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_sole)
	var riempi: DirectionalLight3D = DirectionalLight3D.new()   # il rimbalzo dal fondo: schiarisce il muso
	riempi.name = "Riempimento"
	riempi.rotation = Vector3(deg_to_rad(-18.0), deg_to_rad(205.0), 0.0)
	riempi.light_color = Color("cfd9e8")
	riempi.light_energy = 0.42
	riempi.light_specular = 0.25
	riempi.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(riempi)
	_chiave = _faro("Chiave", Color("fff4e4"), 4.2, 40.0)
	_taglio = _faro("Taglio", Color("bcd4ff"), 5.0, 34.0)
	_controluce = _faro("Controluce", Color("ffe2b8"), 11.0, 38.0)
	# Forward+ e Mobile (computer e telefono) rendono le luci più morbide di Compatibility: con la stessa forza l'aereo
	# resterebbe spento
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		_sole.light_energy *= 1.6
		riempi.light_energy *= 1.6
		_chiave.light_energy *= 2.2
		_taglio.light_energy *= 2.0
		_controluce.light_energy *= 1.6
	for l: Light3D in [_sole, riempi, _chiave, _taglio, _controluce]:
		_luci[l] = l.light_energy
	for i: int in 3:
		var q: QuadMesh = QuadMesh.new()
		q.size = Vector2(3.4 + i * 1.3, 26.0)
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = load(QUI + "fascio.gdshader") as Shader
		m.set_shader_parameter("forza", 0.095 - i * 0.012)
		var f: MeshInstance3D = MeshInstance3D.new()
		f.mesh = q
		f.material_override = m
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		_fasci.append(f)
	var a: QuadMesh = QuadMesh.new()
	a.size = Vector2.ONE
	var ma: ShaderMaterial = ShaderMaterial.new()
	ma.shader = load(QUI + "alone.gdshader") as Shader
	_alone = MeshInstance3D.new()
	_alone.name = "Alone"
	_alone.mesh = a
	_alone.material_override = ma
	_alone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_alone)


func _faro(nome: String, colore: Color, energia: float, angolo: float) -> SpotLight3D:
	var l: SpotLight3D = SpotLight3D.new()
	l.name = nome
	l.light_color = colore
	l.light_energy = energia
	l.spot_angle = angolo
	l.spot_angle_attenuation = 1.1
	l.spot_attenuation = 0.5
	l.shadow_blur = 2.0
	add_child(l)
	return l


func _posa_luci() -> void:
	var alto: float = dimensioni.y * scala * 0.72
	_chiave.transform = Transform3D(Basis.IDENTITY, Vector3(-7.0, alto, -10.0)).looking_at(Vector3(0.0, 1.2, 0.0))
	_chiave.spot_range = alto * 3.0
	_taglio.transform = Transform3D(Basis.IDENTITY, Vector3(9.0, alto * 0.95, 9.0)).looking_at(Vector3(0.0, 1.5, 0.0))
	_taglio.spot_range = alto * 3.0
	_controluce.transform = Transform3D(Basis.IDENTITY, Vector3(-13.0, 6.5, 15.0)).looking_at(Vector3(0.0, 1.8, 0.0))
	_controluce.spot_range = 46.0
	# i fasci scendono dall'alto del portone seguendo il sole
	var verso: Vector3 = _sole.basis * Vector3.FORWARD
	for i: int in _fasci.size():
		var cima: Vector3 = Vector3(-11.0 + i * 9.5, dimensioni.y * scala * 0.66, porta_z() - 1.0 - i * 1.5)
		var lato: Vector3 = verso.cross(Vector3.UP).normalized()
		_fasci[i].transform = Transform3D(Basis(lato, -verso, lato.cross(-verso)), cima + verso * 12.0)
	# l'alone sta lontano, sull'orizzonte, dalla parte del sole
	var al_sole: Vector3 = -verso
	var lontano: float = porta_z() + 90.0
	var piano: Vector3 = Vector3(al_sole.x, 0.0, al_sole.z).normalized()
	_alone.position = piano * lontano + Vector3(0.0, 2.6, 0.0)
	_alone.scale = Vector3(150.0, 62.0, 1.0)


func _posa_polvere() -> void:
	if _polvere != null:
		_polvere.scale = Vector3(14.0, 4.5, 14.0)
		_polvere.position = Vector3(0.0, 4.6, 3.0)


## granelli nella luce: un solo MultiMesh con posizioni fisse (le foto si ripetono)
func _crea_polvere(quanti: int) -> void:
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(QUI + "polvere.gdshader") as Shader
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = quanti
	var caso: RandomNumberGenerator = RandomNumberGenerator.new()
	caso.seed = 5
	for i: int in quanti:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(caso.randf_range(-1.0, 1.0), caso.randf_range(-1.0, 1.0), caso.randf_range(-1.0, 1.0), caso.randf()))
	_polvere = MultiMeshInstance3D.new()
	_polvere.name = "Pulviscolo"
	_polvere.multimesh = mm
	_polvere.material_override = mat
	_polvere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_polvere.custom_aabb = AABB(Vector3(-2.0, -2.0, -2.0), Vector3(4.0, 4.0, 4.0))
	add_child(_polvere)
