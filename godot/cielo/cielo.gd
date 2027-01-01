class_name Cielo
extends Node3D
## Cielo, luce e resa dell'immagine: atmosfera (tabella in `cielo_lut`), sole o luna con le ombre, ambiente e riflessi
## dal cielo, mappatura dei toni, correzione colore per momento, bagliore, foschia per i materiali standard, pioggia e
## fulmini. Scrive `sole_colore`. Si ricalcola solo quando il mondo cambia; a ogni fotogramma solo foschia, pioggia e lampi.

const CieloMedio = preload("res://mezzi/materiali/cielo_medio.gd")
const ARIA_DENSITA := 4.5e-5                 # come in aria.gdshaderinc
const ARIA_LIMPIDA := 0.6                    # idem: i primi chilometri col bel tempo
const ARIA_DALL_ALTO := 0.62                 # idem: dall'alto l'aria in mezzo è più asciutta
const LUNA_LUCE := Vector3(0.070, 0.102, 0.170)     # la luna che illumina: fioca e fredda
const NOTTE_NEL_BROWSER := 2.0       # di notte, senza correzione colore, l'immagine si espone di più: su iPhone l'aereo si perdeva nel mare
## quanto sole diretto passa a sereno, nuvoloso, pioggia, temporale (le ombre dei singoli cumuli le fa `nuvole/`)
## Il tempo cambia durante la missione (Mondo.imposta anche ogni secondo): le due cose care si rifanno solo quando il
## cambiamento si vedrebbe. Il cubo colore va a pezzi (2 fette su 17 a fotogramma), tutto subito solo ai salti netti
const TONI_SOGLIA := 1.0 / 64.0        # differenza dei pesi sotto la quale il cubo nuovo non si distingue
const TONI_SALTO := 0.2                # da qui in su è un cambio di scena: si rifà intero nello stesso fotogramma
const TONI_FETTE := 2
const CIELO_SOGLIA := 0.02             # quanto devono cambiare sole, nuvole, tempesta o buio per rifare la radianza
## Godot rifà la radianza del cielo (nel browser 36 disegni) ogni volta che cambia colore, forza o densità della foschia,
## anche se sul cielo non pesa (fog_sky_affect = 0): in volo era a ogni fotogramma. Si riscrivono solo se si vedrebbe
const FOSCHIA_SOGLIA_COLORE := 1.5 / 255.0      # per canale, sullo schermo
const FOSCHIA_SOGLIA_DENSITA := 0.01            # in parte della densità: meno di un livello su 255 a ogni distanza
const PASSA: Array[float] = [1.0, 0.82, 0.34, 0.22]
## Memoria video sul renderer Mobile (telefono). La radianza (luce e riflessi presi dal cielo) è un cielo sfumato: a 64
## per lato pesa 1 MB invece di 4,3 e non si distingue. Le ombre del sole restano a 2048, come già sull'iPhone (lo dice il
## progetto con `size.mobile`): così valgono anche dove Godot non si sente un telefono, e le foto misurano il vero
const RADIANZA_MOBILE := Sky.RADIANCE_SIZE_64
const OMBRE_MOBILE := 2048
## quanta luce d'ambiente viene dal cielo con il sole basso: il resto è il fondo azzurro uguale da ogni parte
const OMBRE_PIENE := 0.62
## m coperti dalla prima delle due mappe d'ombra. Con 54 (profilo Medio) il sole radente disegnava righe curve su tutta l'ala
const PRIMA_MAPPA := 36.0
## i grigi del cielo coperto e la luna: gli stessi di aria.gdshaderinc (la prova controlla che restino uguali)
const GRIGIO_ALTO := Vector3(0.085, 0.115, 0.145)
const GRIGIO_ALTO_TEMPESTA := Vector3(0.026, 0.038, 0.052)
const GRIGIO_BASSO := Vector3(0.300, 0.340, 0.368)
const GRIGIO_BASSO_TEMPESTA := Vector3(0.180, 0.215, 0.240)
## l'orizzonte col sole alto e l'aria vicina: ARIA_ORIZZONTE e ARIA_VICINA di aria.gdshaderinc
const ORIZZONTE_TINTA := Vector3(0.62, 0.76, 0.89)
const ARIA_VICINA := Vector3(0.74, 0.87, 1.05)
const LUNA_TINTA := Vector3(0.034, 0.044, 0.068)
const NOTTE_FONDO := Vector3(0.0022, 0.0042, 0.0100)

const LUNA_DIR := Vector3(0.6203, 0.6203, 0.4802)     # come Mondo.LUNA, di lunghezza 1

## dentro un rovescio (Mondo.tempo_qui): quanta luce in meno nel cuore, e ogni quanto cambiamento si rifanno sole e toni
const OMBRA_ROVESCIO := 0.48
const QUI_GRADINO := 0.07

var toni_modo: Environment.ToneMapper = Environment.TONE_MAPPER_ACES

var _dati := DatiCielo.new()
var _ambiente := Environment.new()
var _luce: float = 1.0               # esposizione per ora e tempo, prima dell'ombra di un rovescio
var _qui_fatto: float = 0.0          # quanto rovescio c'era quando si sono rifatti luce e toni
var _sole := DirectionalLight3D.new()
static var _filtro_messo: int = -1     ## la qualità delle ombre già chiesta al motore (vale per tutto il gioco)
var _medio_di: Array = []             # da che cosa sono usciti zenit e orizzonte della vernice
var _cielo_mat := ShaderMaterial.new()
var _cielo := Sky.new()
var _toni := ImageTexture3D.new()
var _toni_pronti := PackedFloat32Array()     # pesi del cubo in uso
var _toni_voluti := PackedFloat32Array()     # pesi del cubo che si sta preparando
var _toni_fetta: int = -1                    # prossima fetta da mescolare, -1 = niente in corso
var _cielo_di: Array[float] = []             # com'era il mondo quando si è rifatta la radianza
var _fulmini := Fulmini.new()
var _abbaglio := Abbaglio.new()       ## il sole guardato in faccia (cielo/abbaglio.gd)
var _pioggia := Pioggia.new()
var _ombre_aerei: OmbreAerei                  ## solo dove il sole non fa ombre (il browser)
var _camera: Camera3D
var _profilo: ProfiloGrafico
var _attributi := CameraAttributesPractical.new()
var _versione: int = 0
var _ambiente_base: float = 0.6
var _verso_foschia := Vector2(0.0, -1.0)     # dove guarda la camera, sul piano (x, z)
var _foschia_scritta := Vector4(-1.0, -1.0, -1.0, -1.0)     # colore (lineare) e densità che stanno nell'ambiente


## dalla cabina l'acqua si vede sul vetro (effetti/pioggia/gocce_vetro.gd): le righe di pioggia disegnate sopra l'immagine
## passerebbero anche davanti al cruscotto
var in_cabina: bool = false:
	set(v):
		in_cabina = v
		_pioggia.gocce = not v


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
	var verso: Vector2 = Mondo.verso_sole()
	return Vector3(verso.x * cos(a), sin(a), verso.y * cos(a))


func _ready() -> void:
	Mondo.mappa(&"cielo_lut", _dati.tabella_cielo())

	_cielo_mat.shader = load("res://cielo/cielo.gdshader")
	_cielo.sky_material = _cielo_mat
	_cielo.radiance_size = radianza(RenderingServer.get_current_rendering_method() == "forward_plus")
	_cielo.process_mode = Sky.PROCESS_MODE_QUALITY

	_ambiente.background_mode = Environment.BG_SKY
	_ambiente.sky = _cielo
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_ambiente.tonemap_mode = toni_modo
	_ambiente.tonemap_white = 6.0
	# foschia dei materiali standard (aerei, navi): densità e colore come aria_verso. Il colore lo calcola il processore
	# (colore_aria) e non la «prospettiva aerea» di Godot, che nel renderer Mobile legge un cielo sfocato più scuro:
	# a 6 km le navi uscivano un terzo più scure sul telefono, e diverse dalle isole anche sul computer
	_ambiente.fog_enabled = true
	_ambiente.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_ambiente.fog_aerial_perspective = 0.0
	_ambiente.fog_sky_affect = 0.0
	_ambiente.volumetric_fog_sky_affect = 0.0      # il cielo ha già la sua aria: scurito di nuovo, faceva una riga all'orizzonte
	_ambiente.adjustment_enabled = true
	# bagliore contenuto: solo ciò che supera il bianco (sole, lampi, esplosioni)
	_ambiente.glow_intensity = 0.45
	_ambiente.glow_strength = 0.85
	_ambiente.glow_bloom = 0.0
	_ambiente.glow_hdr_threshold = soglia_bagliore(true)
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
	add_child(_abbaglio)

	Mondo.cambiato.connect(aggiorna)
	aggiorna()


func imposta_camera(c: Camera3D) -> void:
	_camera = c
	_fulmini.camera = c
	_pioggia.camera = c
	_abbaglio.camera = c


func imposta_scena(s: ScenaVolo) -> void:
	_abbaglio.scena = s
	prepara_ombre_aerei(RenderingServer.get_current_rendering_method())
	if _ombre_aerei != null:
		_ombre_aerei.imposta_scena(s)


## dove il sole non fa ombre, quelle degli aerei si rifanno a poco prezzo; negli altri renderer non nasce niente
func prepara_ombre_aerei(metodo: String) -> void:
	if not sole_con_ombre(metodo) and _ombre_aerei == null:
		_ombre_aerei = OmbreAerei.new()
		add_child(_ombre_aerei)


func fotogramma(_delta: float) -> void:
	if _ombre_aerei != null:
		# con le ombre vere (Ultra) quelle finte restano solo sull'acqua, che non le riceve, e oltre la loro portata
		_ombre_aerei.vere_fino = _sole.directional_shadow_max_distance * _sole.directional_shadow_fade_start if _sole.shadow_enabled else 0.0
		_ombre_aerei.fotogramma(_camera)


## accende solo quello che il profilo chiede e il renderer sa fare
func imposta_profilo(p: ProfiloGrafico) -> void:
	_profilo = p
	var metodo: String = RenderingServer.get_current_rendering_method()
	var avanti: bool = metodo == "forward_plus"
	var browser: bool = metodo == "gl_compatibility"
	var vere: bool = browser and p.ombre_browser > 0.0       # ombre vere anche nel browser: solo Ultra, solo da vicino
	_cielo.radiance_size = radianza(avanti)
	RenderingServer.directional_shadow_atlas_set_size(lato_ombre(avanti), true)      # 16 bit
	_ambiente.glow_enabled = p.bagliore
	# Nel browser senza bagliore ogni materiale mette da sé la curva dello schermo: niente passata finale sull'immagine (la
	# correzione colore ne vorrebbe una) e le luci forti non si tagliano a 1,0
	_ambiente.adjustment_enabled = p.bagliore or RenderingServer.get_current_rendering_method() != "gl_compatibility"
	# dithering fermo (niente TIME) di mezzo livello sull'immagine finita: senza, le sfumature del cielo a 8 bit fanno fasce
	if is_inside_tree():
		get_viewport().use_debanding = true
	# il renderer Mobile taglia l'immagine a 2,0: con la soglia del computer (2,2) sul telefono non brillava niente
	_ambiente.glow_hdr_threshold = soglia_bagliore(avanti)
	# SSAO, SSIL, SSR e nebbia volumetrica: il renderer Mobile non li disegna; nel browser c'è solo un SSAO semplificato
	_ambiente.ssao_enabled = (avanti or browser) and p.ssao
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

	_sole.shadow_enabled = sole_con_ombre(metodo, p)
	var distanza: float = p.ombre_browser if vere else p.ombre_distanza
	_sole.directional_shadow_max_distance = distanza
	if p.ombre_cascate >= 4 and not vere:
		_sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		_sole.directional_shadow_split_1 = 0.05
		_sole.directional_shadow_split_2 = 0.14
		_sole.directional_shadow_split_3 = 0.40
	else:
		_sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sole.directional_shadow_split_1 = PRIMA_MAPPA / distanza      # l'aereo inseguito, con ombre nitide
	_sole.directional_shadow_blend_splits = avanti
	# nel browser le ombre vere sono morbide: da SOFT_HIGH in su il motore legge la mappa 13 volte
	var filtro: RenderingServer.ShadowQuality = RenderingServer.SHADOW_QUALITY_SOFT_HIGH if vere else filtro_ombre(avanti)
	# Solo quando cambia: Godot (provato con la 4.8.0, renderer Mobile) a ogni chiamata, anche con lo stesso valore, butta
	# tutte le pipeline già compilate, e a ogni volo si ricompilava tutto nei primi fotogrammi.
	if filtro != _filtro_messo:
		_filtro_messo = filtro
		RenderingServer.directional_soft_shadow_filter_set_quality(filtro)
		RenderingServer.positional_soft_shadow_filter_set_quality(filtro)

	_abbaglio.riflessi = p.nome != &"low"     # sul profilo più basso restano solo velo e raggi
	_pioggia.quante = p.pioggia_gocce
	_pioggia.tende_max = Pioggia.TENDE if avanti else 8
	aggiorna()


## Nel browser il sole non fa ombre: il motore disegna una luce con le ombre in un secondo giro e la somma ai colori già
## pronti per lo schermo, quindi aerei e navi uscivano slavati (una palla grigia al sole 0,82 invece di 0,63) e ogni oggetto
## al sole si disegnava due volte, più la mappa delle ombre: troppo per un iPhone. Fa eccezione Ultra (`ombre_browser`): i
## materiali mettono tutto nella luce del sole (comune/aria.gdshaderinc, luce_tutta) e il secondo giro non slava.
static func sole_con_ombre(metodo: String, p: ProfiloGrafico = null) -> bool:
	return metodo != "gl_compatibility" or (p != null and p.ombre_browser > 0.0)


## Qualità del filtro delle ombre. Nel renderer Mobile si usa HARD: una lettura sola, sfumata dalla scheda grafica. SOFT_VERY_LOW
## legge un punto a caso e copriva aerei e piloti di un retino di puntini; da SOFT_LOW in su (più letture) ogni superficie
## risulta tutta in ombra e i modelli vengono quasi neri (visto con il Vulkan software; sull'iPhone [DA VERIFICARE]).
static func filtro_ombre(avanti: bool) -> RenderingServer.ShadowQuality:
	return RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if avanti else RenderingServer.SHADOW_QUALITY_HARD


static func radianza(avanti: bool) -> Sky.RadianceSize:
	return Sky.RADIANCE_SIZE_256 if avanti else RADIANZA_MOBILE


## lato della mappa delle ombre del sole (a 16 bit: 2048 = 8 MB, 4096 = 32 MB)
static func lato_ombre(avanti: bool) -> int:
	return int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")) if avanti else OMBRE_MOBILE


## da quale luminosità parte il bagliore. Deve stare sotto il massimo che il renderer conserva (Mobile: 2,0)
static func soglia_bagliore(avanti: bool) -> float:
	return 2.2 if avanti else 1.6


## rifà luce, toni e radianza: chiamata quando ora o tempo cambiano
func aggiorna() -> void:
	var vero: Vector3 = sole_vero()
	var gradi: float = rad_to_deg(asin(clampf(vero.y, -1.0, 1.0)))
	var buio: float = Mondo.buio()
	var livello: float = clampf(Mondo.livello_qui(), 0.0, 3.0)
	var i: int = mini(2, int(livello))
	var passa: float = lerpf(PASSA[i], PASSA[i + 1], livello - i)
	var tempesta: float = Mondo.tempesta_qui()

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
	_cielo_mat.set_shader_parameter(&"disco_sole", Vector3(1.0, disco.y / massimo * 0.94, disco.z / massimo * 0.82) * lerpf(4.0, 14.0, smoothstep(1.0, 30.0, gradi)))

	var basso: float = 1.0 - smoothstep(8.0, 28.0, gradi)      # 1 con il sole vicino all'orizzonte
	_ambiente.tonemap_mode = toni_modo
	_luce = esposizione(basso, buio, tempesta, not _ambiente.adjustment_enabled)
	_ombra_del_rovescio()
	# il cielo è tenuto più luminoso del vero rispetto al sole: la luce d'ambiente si ribassa
	_ambiente_base = lerpf(lerpf(lerpf(0.62, 0.95, basso), 0.90, smoothstep(1.0, 2.5, livello)), 1.1, buio)
	_ambiente.ambient_light_energy = _ambiente_base
	# di notte un fondo di luce azzurra, perché si deve poter giocare; con il sole basso un filo dello stesso fondo,
	# perché le ombre lunghe restino azzurre e leggibili (una fiancata in ombra non deve diventare una sagoma nera)
	# col temporale il fondo è grigio: luce diffusa che stacca i volumi e tiene leggibile una nave
	var coperto: float = tempesta * (1.0 - buio)
	_ambiente.ambient_light_sky_contribution = lerpf(lerpf(lerpf(1.0, OMBRE_PIENE, basso), OMBRE_PIENE, coperto), 0.45, buio)
	_ambiente.ambient_light_color = Color(0.34, 0.46, 0.70).lerp(Color(0.52, 0.64, 0.84), basso * (1.0 - buio)).lerp(Color(0.56, 0.62, 0.70), coperto)

	_ambiente.volumetric_fog_density = 0.00012 * (1.0 + 4.0 * smoothstep(1.0, 3.0, livello))
	_ambiente.volumetric_fog_length = 600.0

	_aggiorna_toni(basso, buio, tempesta)
	_rifai_radianza(vero)
	_aggiorna_foschia(true)
	_aggiorna_cielo_medio()


## quanto si espone l'immagine. «diretta» è la resa del browser, senza la passata finale: lì di notte serve il doppio
static func esposizione(basso: float, buio: float, tempesta: float, diretta: bool) -> float:
	var e: float = lerpf(lerpf(1.0, 1.02, basso), 1.95, buio) * lerpf(1.0, 1.3, tempesta)
	return e * lerpf(1.0, NOTTE_NEL_BROWSER, buio) if diretta else e


func _aggiorna_toni(basso: float, buio: float, tempesta: float) -> void:
	var p := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])      # alba, giorno, tramonto, notte, temporale
	var brutto: float = smoothstep(0.25, 0.85, tempesta)
	var resto: float = (1.0 - brutto) * (1.0 - buio)
	p[4] = brutto * (1.0 - buio)
	p[3] = buio
	p[0 if Mondo.ora < 12.0 else 2] = resto * basso
	p[1] = resto * (1.0 - basso)
	var scarto: float = _distanza(p, _toni_pronti)
	if scarto > TONI_SALTO:
		_toni_voluti = p
		_dati.mescola_toni(p, 0, DatiCielo.TONI)
		_metti_toni()
	elif scarto > TONI_SOGLIA and _toni_fetta < 0:
		# un cubo già in preparazione si finisce con i suoi pesi: il passo dopo parte al cambio di tempo seguente
		_toni_voluti = p
		_toni_fetta = 0


static func _distanza(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	if a.size() != b.size():
		return INF
	var d: float = 0.0
	for i: int in a.size():
		d = maxf(d, absf(a[i] - b[i]))
	return d


func _metti_toni() -> void:
	var fette: Array[Image] = _dati.fette_toni()
	if _toni.get_width() == DatiCielo.TONI:
		_toni.update(fette)
	else:
		_toni.create(Image.FORMAT_RGB8, DatiCielo.TONI, DatiCielo.TONI, DatiCielo.TONI, false, fette)
	_ambiente.adjustment_color_correction = _toni
	_toni_pronti = _toni_voluti.duplicate()
	_toni_fetta = -1


## un pezzo del cubo colore per fotogramma, finché è intero
func _avanza_toni() -> void:
	if _toni_fetta < 0:
		return
	_dati.mescola_toni(_toni_voluti, _toni_fetta, TONI_FETTE)
	_toni_fetta += TONI_FETTE
	if _toni_fetta >= DatiCielo.TONI:
		_metti_toni()


## la radianza (luce d'ambiente e riflessi) si rifà solo se il cielo è cambiato abbastanza da vedersi
func _rifai_radianza(sole: Vector3) -> void:
	var ora: Array[float] = [sole.x, sole.y, sole.z, Mondo.copertura_qui(), Mondo.tempesta_qui(), Mondo.buio()]
	var scarto: float = INF if _cielo_di.is_empty() else 0.0
	for i: int in _cielo_di.size():
		scarto = maxf(scarto, absf(ora[i] - _cielo_di[i]))
	if scarto < CIELO_SOGLIA:
		return
	_cielo_di = ora
	_versione += 1
	_cielo_mat.set_shader_parameter(&"versione", _versione)


## quante volte si è rifatta la radianza (per le prove)
func radianze_rifatte() -> int:
	return _versione


## pesi del cubo colore in uso (alba, giorno, tramonto, notte, temporale) e se un cubo nuovo è in preparazione
func toni_in_uso() -> PackedFloat32Array:
	return _toni_pronti


func toni_in_corso() -> bool:
	return _toni_fetta >= 0


## Godot non ha la densità che cala con la quota come aria_verso: si usa quella alla quota della camera.
## `subito` scrive i numeri esatti (il mondo è cambiato); in volo solo quando il cambio si vede
func _aggiorna_foschia(subito: bool = false) -> void:
	# ricominciando una missione la scena vecchia è già fuori dall'albero e sente ancora i cambi di Mondo
	var vede: bool = is_instance_valid(_camera) and _camera.is_inside_tree()
	var quota: float = maxf(_camera.global_position.y, 0.0) if vede else 0.0
	var densita: float = densita_foschia(quota, Mondo.nebbia_qui(), Mondo.tempesta_qui())
	if vede:
		var avanti: Vector3 = -_camera.global_basis.z
		if Vector2(avanti.x, avanti.z).length_squared() > 0.01:
			_verso_foschia = Vector2(avanti.x, avanti.z).normalized()
	var c: Vector3 = colore_aria(_verso_foschia)
	if not subito and not foschia_cambiata(_foschia_scritta, c, densita):
		return
	_foschia_scritta = Vector4(c.x, c.y, c.z, densita)
	var forza: float = maxf(maxf(c.x, c.y), maxf(c.z, 1.0))
	_ambiente.fog_density = densita
	_ambiente.fog_light_color = Color(c.x / forza, c.y / forza, c.z / forza).linear_to_srgb()
	_ambiente.fog_light_energy = forza


## se la foschia nuova (colore lineare, densità) si distingue da quella scritta (rgb, a = densità)
static func foschia_cambiata(scritta: Vector4, c: Vector3, densita: float) -> bool:
	var a: Color = Color(scritta.x, scritta.y, scritta.z).linear_to_srgb()
	var b: Color = Color(c.x, c.y, c.z).linear_to_srgb()
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) > FOSCHIA_SOGLIA_COLORE \
			or absf(densita - scritta.w) > scritta.w * FOSCHIA_SOGLIA_DENSITA


## densità della nebbia dei materiali standard: quella di aria_verso nei primi chilometri, mediata fino alla quota
static func densita_foschia(quota: float, nebbia: float, tempesta: float) -> float:
	var medio: float = (1.0 - exp(-quota / 1800.0 - 1e-3)) / (quota / 1800.0 + 1e-3)
	var alta: float = lerpf(lerpf(1.0, ARIA_DALL_ALTO, smoothstep(1800.0, 4800.0, quota)), 1.0, tempesta)
	return ARIA_DENSITA * lerpf(ARIA_LIMPIDA, 1.0, tempesta) * alta * nebbia * medio


## cielo_colore() di aria.gdshaderinc rifatto sul processore, come il lampo in fulmini.gd: se si cambia uno, si cambia l'altro.
## `piano` è il verso dello sguardo (x, z), `h` quanto punta in su; `tempesta` è quella di chi chiede
func colore_verso(piano: Vector2, h: float, tempesta: float) -> Vector3:
	var sole: Vector3 = sole_vero()
	var buio: float = Mondo.buio()
	var c := Vector3.ZERO
	if sole.y > -0.19:
		c = _dati.colore_cielo(sole.y, piano.dot(Vector2(sole.x, sole.z).normalized()), h)
	if buio > 0.0:
		var luna: Vector3 = _dati.colore_cielo(LUNA_DIR.y, piano.dot(Vector2(LUNA_DIR.x, LUNA_DIR.z).normalized()), h)
		c += (luna * LUNA_TINTA + NOTTE_FONDO) * buio
	var raso: float = 1.0 - smoothstep(0.0, 0.36, h)
	c *= Vector3.ONE.lerp(ORIZZONTE_TINTA, raso * raso * smoothstep(0.25, 0.60, sole.y))
	var copertura: float = Mondo.copertura_qui()
	var velo: float = smoothstep(0.45, 0.9, copertura)
	if velo > 0.0:
		var basso_h: float = pow(1.0 - h, 3.0)
		var grigio: Vector3 = GRIGIO_ALTO.lerp(GRIGIO_ALTO_TEMPESTA, tempesta).lerp(GRIGIO_BASSO.lerp(GRIGIO_BASSO_TEMPESTA, tempesta), basso_h)
		if tempesta > 0.0:
			var x: float = (atan2(piano.y, piano.x) / TAU + 0.5) * 40.0 + Mondo.tempo * 0.004
			var i: int = int(floor(x))
			var n: float = lerpf(Fulmini.caso(i % 40, 31), Fulmini.caso((i + 1) % 40, 31), smoothstep(0.0, 1.0, x - i))
			grigio *= 1.0 + (n - 0.5) * 0.95 * tempesta * (1.0 - smoothstep(0.02, 0.16, h))
		var giorno: float = smoothstep(-0.14, 0.35, sole.y)
		grigio = (grigio * Vector3(0.6, 0.8, 1.4)).lerp(grigio, giorno) + c * 0.06
		c = c.lerp(grigio, velo)
	var f: Vector4 = Fulmini.stato(Mondo.tempo, Mondo.tempesta())
	if f.x > 0.0:
		var verso: float = maxf(piano.dot(Vector2(f.y, f.z)), 0.0)
		c += Vector3(0.30, 0.37, 0.56) * f.x * (0.30 + 0.60 * pow(verso, 4.0) * (1.0 - h))
	return c


## Il colore (lineare) dell'aria a pochi chilometri guardando verso `piano` (x, z): il cielo sull'orizzonte più il tratto «da
## vicino» di aria_verso()
func colore_aria(piano: Vector2) -> Vector3:
	const H := 0.015                       # l'altezza dello sguardo sull'orizzonte, come in aria_verso
	const A := 0.12                        # quanto copre la foschia alla distanza tipica di una nave (3-5 km)
	var sole: Vector3 = sole_vero()
	var sole_piano := Vector2(sole.x, sole.z).normalized()
	var c: Vector3 = colore_verso(piano, H, Mondo.tempesta_qui())
	var velo: float = smoothstep(0.45, 0.9, Mondo.copertura_qui())
	var basso: float = (1.0 - smoothstep(0.35, 0.60, sole.y)) * smoothstep(-0.05, 0.05, sole.y) * (1.0 - velo)
	if basso > 0.0:
		c = c.lerp(_dati.colore_cielo(sole.y, 0.0, H).lerp(c, 0.35 * maxf(piano.dot(sole_piano), 0.0)), basso * (1.0 - A * A))
	return c * ARIA_VICINA.lerp(Vector3.ONE, A)


## [zenit, orizzonte medio] come li vede la vernice nel browser (browser_zenit e browser_intorno in browser.gdshaderinc): due colori
## uguali per tutti i vertici, calcolati qui una volta invece che decine di migliaia di volte dalla scheda grafica
func cielo_medio() -> PackedVector3Array:
	var sole: Vector3 = sole_vero()
	var fianco: Vector3 = _colore_in(Vector3(-sole.z, 0.0, sole.x) + Vector3(1e-5, 0.3, 0.0))
	var davanti: Vector3 = _colore_in(Vector3(sole.x, 0.0, sole.z) + Vector3(1e-5, 0.3, 0.0))
	return PackedVector3Array([_colore_in(Vector3.UP), fianco.lerp(davanti, 0.33)])


## cielo_colore() per una direzione qualunque, con la tempesta che hanno gli shader
func _colore_in(dir: Vector3) -> Vector3:
	var d: Vector3 = dir.normalized()
	return colore_verso((Vector2(d.x, d.z) + Vector2(1e-5, 0.0)).normalized(), clampf(d.y, 0.0, 1.0), Mondo.tempesta())


## si rifanno solo quando cambia qualcosa che li muove: col tempo calmo mai, coi fulmini a ogni lampo
func _aggiorna_cielo_medio() -> void:
	if not is_inside_tree():
		return
	var da: Array = [sole_vero(), Mondo.buio(), Mondo.copertura_qui(), Mondo.tempesta(), Fulmini.stato(Mondo.tempo, Mondo.tempesta())]
	if da == _medio_di and CieloMedio.scritto():
		return
	_medio_di = da
	var c: PackedVector3Array = cielo_medio()
	CieloMedio.scrivi(c[0], c[1])


func _exit_tree() -> void:
	CieloMedio.togli()


## in un rovescio (Mondo.tempo_qui) l'aria e l'ombra cambiano a ogni fotogramma; sole, toni e radianza a gradini, perché costano
func _segui_il_rovescio() -> void:
	if Mondo.qui == _qui_fatto:
		return
	if absf(Mondo.qui - _qui_fatto) >= QUI_GRADINO or Mondo.qui == 0.0 or Mondo.qui == 1.0:
		_qui_fatto = Mondo.qui
		aggiorna()
	else:
		_ombra_del_rovescio()


func _ombra_del_rovescio() -> void:
	_ambiente.tonemap_exposure = _luce * (1.0 - OMBRA_ROVESCIO * Mondo.qui * (1.0 - Mondo.buio()))


func _process(delta: float) -> void:
	_segui_il_rovescio()
	_avanza_toni()
	_aggiorna_foschia()
	_aggiorna_cielo_medio()
	_fulmini.aggiorna(Mondo.tempo, Mondo.tempesta())
	_ambiente.ambient_light_energy = _ambiente_base + _fulmini.luce_ora * 0.9
	# le gocce sono disegnate sopra l'immagine finita: la tinta è già quella da schermo
	var tinta: Color = Color(0.82, 0.86, 0.90).lerp(Color(0.34, 0.41, 0.55), Mondo.buio())
	_pioggia.aggiorna(delta, Mondo.tempo, Mondo.livello_qui(), Mondo.vento, tinta.lerp(Color(0.92, 0.95, 1.0), _fulmini.luce_ora))
