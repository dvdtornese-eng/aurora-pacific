class_name Cielo
extends Node3D
## Cielo, luce e resa dell'immagine: atmosfera (tabella in `cielo_lut`), sole o luna con le ombre, ambiente e riflessi
## dal cielo, mappatura dei toni, correzione colore per momento, bagliore, foschia per i materiali standard, pioggia e
## fulmini. Scrive `sole_colore`. Si ricalcola solo quando il mondo cambia; a ogni fotogramma solo foschia, pioggia e lampi.

const ARIA_DENSITA := 4.5e-5                 # come in aria_verso()
const LUNA_LUCE := Vector3(0.070, 0.102, 0.170)     # la luna che illumina: fioca e fredda
## quanto sole diretto passa a sereno, nuvoloso, pioggia, temporale (le ombre dei singoli cumuli le fa `nuvole/`)
const PASSA: Array[float] = [1.0, 0.82, 0.30, 0.14]

const LUNA_DIR := Vector3(0.6203, 0.6203, 0.4802)     # come Mondo.LUNA, di lunghezza 1

var toni_modo: Environment.ToneMapper = Environment.TONE_MAPPER_ACES

var _dati := DatiCielo.new()
var _ambiente := Environment.new()
var _sole := DirectionalLight3D.new()
var _cielo_mat := ShaderMaterial.new()
var _cielo := Sky.new()
var _toni := ImageTexture3D.new()
var _fulmini := Fulmini.new()
var _pioggia := Pioggia.new()
var _camera: Camera3D
var _profilo: ProfiloGrafico
var _attributi := CameraAttributesPractical.new()
var _versione: int = 0
var _ambiente_base: float = 0.6


## quanto è acceso il lampo del fulmine adesso (0..1): per effetti, suoni e chi ha luci proprie
func lampo() -> float:
	return _fulmini.luce_ora


## direzione del sole vero (sotto l'orizzonte di notte); gemella di aria_sole_vero()
static func sole_vero() -> Vector3:
	var ora: float = Mondo.ora
	if ora >= 6.0 and ora <= 18.0:
		return Mondo.direzione_sole()
	var sera: bool = ora > 12.0
	var a: float = deg_to_rad(maxf(8.5 - (ora - 18.0 if sera else 6.0 - ora) * 11.3, -18.0))
	var verso := Vector2(-0.944, -0.330) if sera else Vector2(0.944, -0.330)
	return Vector3(verso.x * cos(a), sin(a), verso.y * cos(a))


func _ready() -> void:
	Mondo.mappa(&"cielo_lut", _dati.tabella_cielo())

	_cielo_mat.shader = load("res://cielo/cielo.gdshader")
	_cielo.sky_material = _cielo_mat
	_cielo.radiance_size = Sky.RADIANCE_SIZE_128
	_cielo.process_mode = Sky.PROCESS_MODE_QUALITY

	_ambiente.background_mode = Environment.BG_SKY
	_ambiente.sky = _cielo
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_ambiente.tonemap_mode = toni_modo
	_ambiente.tonemap_white = 6.0
	# foschia dei materiali standard (aerei, navi): prende il colore del cielo nella direzione, densità come aria_verso
	_ambiente.fog_enabled = true
	_ambiente.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_ambiente.fog_aerial_perspective = 1.0
	_ambiente.fog_sky_affect = 0.0
	_ambiente.fog_light_energy = 1.0
	_ambiente.adjustment_enabled = true
	# bagliore contenuto: solo ciò che supera il bianco (sole, lampi, esplosioni)
	_ambiente.glow_intensity = 0.45
	_ambiente.glow_strength = 0.85
	_ambiente.glow_bloom = 0.0
	_ambiente.glow_hdr_threshold = 2.2
	_ambiente.glow_hdr_scale = 1.5
	_ambiente.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	var mondo := WorldEnvironment.new()
	mondo.environment = _ambiente
	mondo.camera_attributes = _attributi
	add_child(mondo)

	_sole.name = "Sole"
	_sole.shadow_enabled = true
	_sole.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_sole.directional_shadow_blend_splits = true
	_sole.directional_shadow_fade_start = 0.82
	_sole.directional_shadow_pancake_size = 40.0
	_sole.shadow_bias = 0.04
	_sole.shadow_normal_bias = 1.6
	add_child(_sole)
	add_child(_fulmini)
	add_child(_pioggia)

	Mondo.cambiato.connect(aggiorna)
	aggiorna()


func imposta_camera(c: Camera3D) -> void:
	_camera = c
	_fulmini.camera = c
	_pioggia.camera = c


## accende solo quello che il profilo chiede e il renderer sa fare
func imposta_profilo(p: ProfiloGrafico) -> void:
	_profilo = p
	var avanti: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	_cielo.radiance_size = Sky.RADIANCE_SIZE_256 if avanti else Sky.RADIANCE_SIZE_128
	_ambiente.glow_enabled = p.bagliore
	# SSAO, SSIL, SSR e nebbia volumetrica: il renderer Mobile non li disegna
	_ambiente.ssao_enabled = avanti and p.ssao
	_ambiente.ssao_radius = 3.0
	_ambiente.ssao_intensity = 1.6
	_ambiente.ssil_enabled = avanti and p.ssil
	_ambiente.ssr_enabled = avanti and p.ssr
	_ambiente.ssr_max_steps = 48
	_ambiente.volumetric_fog_enabled = avanti and p.nebbia_volumetrica
	# profondità di campo: solo un filo sul lontanissimo (un gioco di volo non deve sfocare i bersagli)
	_attributi.dof_blur_far_enabled = p.profondita_campo
	_attributi.dof_blur_far_distance = 9000.0
	_attributi.dof_blur_far_transition = 12000.0
	_attributi.dof_blur_amount = 0.03

	_sole.directional_shadow_max_distance = p.ombre_distanza
	if p.ombre_cascate >= 4:
		_sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		_sole.directional_shadow_split_1 = 0.05
		_sole.directional_shadow_split_2 = 0.14
		_sole.directional_shadow_split_3 = 0.40
	else:
		_sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sole.directional_shadow_split_1 = 0.16
	_sole.directional_shadow_blend_splits = avanti
	RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if avanti else RenderingServer.SHADOW_QUALITY_SOFT_LOW)

	_pioggia.quante = p.pioggia_gocce
	_pioggia.tende_max = 8 if avanti else 5
	aggiorna()


## rifà luce, toni e radianza: chiamata quando ora o tempo cambiano
func aggiorna() -> void:
	var vero: Vector3 = sole_vero()
	var gradi: float = rad_to_deg(asin(clampf(vero.y, -1.0, 1.0)))
	var buio: float = Mondo.buio()
	var livello: float = clampf(Mondo.livello, 0.0, 3.0)
	var i: int = mini(2, int(livello))
	var passa: float = lerpf(PASSA[i], PASSA[i + 1], livello - i)
	var tempesta: float = Mondo.tempesta()

	# sole di giorno, luna di notte; nel passaggio la luce si spegne mentre la direzione cambia
	var sole: Vector3 = _dati.luce_sole(gradi) * (1.0 - smoothstep(0.0, 0.45, buio))
	var lume: Vector3 = sole + LUNA_LUCE * smoothstep(0.55, 1.0, buio)
	var grigio: float = lume.dot(Vector3(0.21, 0.72, 0.07))
	lume = lume.lerp(Vector3(grigio * 0.92, grigio, grigio * 1.08), tempesta * 0.8 + smoothstep(1.0, 2.0, livello) * 0.2) * passa
	RenderingServer.global_shader_parameter_set(&"sole_colore", lume)

	var forza: float = maxf(maxf(lume.x, lume.y), maxf(lume.z, 1e-4))
	_sole.light_color = Color(lume.x / forza, lume.y / forza, lume.z / forza).linear_to_srgb()
	_sole.light_energy = forza
	var d: Vector3 = Mondo.direzione_sole()
	_sole.basis = Basis.looking_at(-d, Vector3.FORWARD if absf(d.y) > 0.98 else Vector3.UP)

	# il disco: bianco caldo in alto, arancio pieno (non bruciato) quando è basso
	var disco: Vector3 = _dati.luce_sole(maxf(gradi, 0.3))
	var massimo: float = maxf(disco.x, 0.001)
	_cielo_mat.set_shader_parameter(&"disco_sole", Vector3(1.0, disco.y / massimo * 0.94, disco.z / massimo * 0.82) * lerpf(5.0, 34.0, smoothstep(1.0, 30.0, gradi)))

	var basso: float = 1.0 - smoothstep(8.0, 28.0, gradi)      # 1 con il sole vicino all'orizzonte
	_ambiente.tonemap_mode = toni_modo
	_ambiente.tonemap_exposure = lerpf(lerpf(1.0, 1.08, basso), 1.95, buio) * lerpf(1.0, 1.3, tempesta)
	# il cielo è tenuto più luminoso del vero rispetto al sole: la luce d'ambiente si ribassa
	_ambiente_base = lerpf(lerpf(lerpf(0.62, 0.75, basso), 1.45, smoothstep(1.0, 2.5, livello)), 1.1, buio)
	_ambiente.ambient_light_energy = _ambiente_base
	# di notte un fondo di luce azzurra, perché si deve poter giocare
	_ambiente.ambient_light_sky_contribution = lerpf(1.0, 0.45, buio)
	_ambiente.ambient_light_color = Color(0.34, 0.46, 0.70)

	_ambiente.volumetric_fog_density = 0.00012 * (1.0 + 4.0 * smoothstep(1.0, 3.0, livello))
	_ambiente.volumetric_fog_length = 600.0

	_aggiorna_toni(basso, buio, tempesta)
	_versione += 1
	_cielo_mat.set_shader_parameter(&"versione", _versione)
	_aggiorna_foschia()


func _aggiorna_toni(basso: float, buio: float, tempesta: float) -> void:
	var p := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])      # alba, giorno, tramonto, notte, temporale
	var brutto: float = smoothstep(0.25, 0.85, tempesta)
	var resto: float = (1.0 - brutto) * (1.0 - buio)
	p[4] = brutto * (1.0 - buio)
	p[3] = buio
	p[0 if Mondo.ora < 12.0 else 2] = resto * basso
	p[1] = resto * (1.0 - basso)
	var fette: Array[Image] = _dati.toni(p)
	if _toni.get_width() == DatiCielo.TONI:
		_toni.update(fette)
	else:
		_toni.create(Image.FORMAT_RGB8, DatiCielo.TONI, DatiCielo.TONI, DatiCielo.TONI, false, fette)
	_ambiente.adjustment_color_correction = _toni


## Godot non ha la densità che cala con la quota come aria_verso: si usa quella alla quota della camera
func _aggiorna_foschia() -> void:
	var quota: float = maxf(_camera.global_position.y, 0.0) if _camera else 0.0
	var neb: float = 1.0 + 0.45 * Mondo.livello + 3.0 * Mondo.foschia
	_ambiente.fog_density = ARIA_DENSITA * neb * (1.0 - exp(-quota / 1800.0 - 1e-3)) / (quota / 1800.0 + 1e-3)


func _process(delta: float) -> void:
	_aggiorna_foschia()
	_fulmini.aggiorna(Mondo.tempo, Mondo.tempesta())
	_ambiente.ambient_light_energy = _ambiente_base + _fulmini.luce_ora * 0.9
	# le gocce sono disegnate sopra l'immagine finita: la tinta è già quella da schermo
	var tinta: Color = Color(0.82, 0.86, 0.90).lerp(Color(0.34, 0.41, 0.55), Mondo.buio())
	_pioggia.aggiorna(delta, Mondo.tempo, Mondo.livello, Mondo.vento, tinta.lerp(Color(0.92, 0.95, 1.0), _fulmini.luce_ora))
