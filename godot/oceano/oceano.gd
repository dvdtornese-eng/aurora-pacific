class_name Oceano
extends Node3D
## Il mare: maglia ad anelli che segue la camera, onde cotte (dati_onde.gd), scie e galleggiamento delle navi.
## API per gli altri: `altezza(x, z)` in coordinate vere, `aggiungi_scafo(…)`, `imposta_camera`, `imposta_profilo`, `imposta_scena`.
## Le navi della partita le trova da solo (imposta_scena) e disegna loro attorno scia e schiuma: non le sposta mai (tranne un
## idrovolante sul galleggiante, che sale e scende con le onde: sulle altre si atterra, su di lui no).

const GONNA_FINO_A := MagliaMare.MARE_FINE
## fin dove può salire la gonna vista da molto in alto: serve al riquadro che decide se disegnarla
const GONNA_ALTA := 20000.0
const ALTEZZA_BOX := 24.0
## a pieno carico il galleggiante di un idrovolante sta un po' più giù dello zero del modello
const PESCA_IDRO := 0.12
const SOTTO_M := 4.0                                 ## m: a questa profondità il ponte di un sommergibile è coperto, e la scia dello scafo è finita
const SHADER := preload("res://oceano/mare.gdshader")
const TRAMA_SCHIUMA: String = "res://oceano/dati/schiuma.png"   # si carica col mare: nel browser arriva dopo il menu

## quante navi hanno la scia insieme (come SCAFI_MAX in scie.gdshaderinc) e quanto è lunga la scia al più
const SCAFI := 8
const FINE_SCIA := 2400.0
## di quanto si allarga il riquadro di una scia curva, per i bracci della V
const MARGINE_SCIA := 340.0
## con la profondità a 24 bit il mare arretra di questi passi di profondità (vedi `arretramento`)
const PASSI_24_BIT := 2.0
## quanti colpi in acqua il mare tiene insieme (come IMPATTI_MAX in impatti.gdshaderinc), e quanti sul telefono e nel browser
const IMPATTI := 32
const IMPATTI_LEGGERO := 20
## sotto questo raggio un colpo è «piccolo» (una mitragliera): oltre LONTANI m dalla camera non si segna nemmeno
const PICCOLO := 7.0
const LONTANI := 2500.0

var _camera: Camera3D
var _scena: ScenaVolo
var _dati: DatiOnde
var _mat: ShaderMaterial
var _mat_gonna: ShaderMaterial
var _anelli: Array[MeshInstance3D] = []
var _forme: Array[ArrayMesh] = []       # i quattro anelli forati
var _gonna: MeshInstance3D
var _passo: float = 1.0
var _m: int = 32
var _n_anelli: int = 7
var _scafi_max: int = 8
var _impatti_max: int = IMPATTI
var _impatti: Array[Vector4] = []        # x, z (vere), ora, raggio (negativo = ribolle), come in impatti.gdshaderinc
var _impatti_nuovi: bool = false
var _scafi: Array[Dictionary] = []
var _rotte: Dictionary[int, RottaNave] = {}      # per nodo: la rotta recente, per la scia in virata
var _fondale_vecchio: Texture = null
var _fondale_largo: Texture = null           ## il fondale delle isole attorno che il mare sta leggendo
var _fondale: Image = null
var _barriera: ImageTexture = null
# il rettangolo e le quote della mappa: dal pezzo «isole» se li pubblica, altrimenti dal progetto
var _fondale_rett: Vector4 = ProjectSettings.get_setting("shader_globals/fondale_rettangolo")["value"]
var _fondale_quote: Vector2 = ProjectSettings.get_setting("shader_globals/fondale_quote")["value"]


func _ready() -> void:
	# una partita nuova (o ricominciata) riparte col mare liscio, anche se il tempo torna indietro prima del primo colpo
	Sessione.partita_iniziata.connect(stacco)
	# il profilo arriva subito dopo: se non arriva, si parte col profilo pieno
	_predefinito.call_deferred()


func _predefinito() -> void:
	if _dati == null:
		_prepara(3, 1.0, 7)


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func imposta_scena(s: ScenaVolo) -> void:
	_scena = s


func imposta_profilo(p: ProfiloGrafico) -> void:
	_prepara(p.mare_cascate, p.mare_passo, p.mare_anelli)
	_scafi_max = 4 if p.mare_scie_px <= 512 else SCAFI
	_impatti_max = IMPATTI_LEGGERO if p.leggero() else IMPATTI
	for m: ShaderMaterial in [_mat, _mat_gonna]:
		m.set_shader_parameter(&"tre_cascate", p.mare_cascate >= 3)
		m.set_shader_parameter(&"caustiche_accese", p.mare_caustiche)
		m.set_shader_parameter(&"schiuma_accesa", p.mare_schiuma)
		m.set_shader_parameter(&"leggero", p.leggero())


## di quanti metri il mare arretra lungo lo sguardo a `distanza` metri dalla camera con piano vicino `vicino`: gemella del
## conto in mare.gdshader. Un passo di profondità a 24 bit (rovesciata) vale distanza² / (vicino · 2²⁴) metri
static func arretramento(distanza: float, vicino: float, passi: float) -> float:
	return minf(passi * distanza * distanza / (maxf(vicino, 0.05) * 16777216.0), distanza * 0.02)


## 0 dove la profondità è a 32 bit (computer con Forward+, e gli iPhone, che quella a 24 non l'hanno: niente da
## correggere), PASSI_24_BIT sul renderer Mobile quando la scheda la dà a 24 bit (Android, Vulkan su processore)
static func passi_profondita() -> float:
	# nel browser RenderingDevice non esiste: scritta come tipo impedirebbe allo script di compilarsi, quindi si chiama per nome
	if RenderingServer.get_current_rendering_method() != "mobile" or not ClassDB.class_exists(&"RenderingDevice"):
		return 0.0
	var rd: Object = RenderingServer.call(&"get_rendering_device")
	if rd == null:
		return 0.0
	var a_24: bool = rd.call(&"texture_is_format_supported_for_usage",
			ClassDB.class_get_integer_constant(&"RenderingDevice", &"DATA_FORMAT_D24_UNORM_S8_UINT"),
			ClassDB.class_get_integer_constant(&"RenderingDevice", &"TEXTURE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT"))
	return PASSI_24_BIT if a_24 else 0.0


func _prepara(cascate: int, passo: float, anelli: int) -> void:
	if _dati == null or _dati.cascate_caricate != cascate:
		_dati = DatiOnde.new()
		_dati.carica(cascate)
	_passo = passo
	_n_anelli = anelli
	_m = 24 if passo >= 2.0 else 32
	for n: MeshInstance3D in _anelli:
		n.queue_free()
	_anelli.clear()
	if _gonna != null:
		_gonna.queue_free()
	_mat = _materiale(true)
	_mat_gonna = _materiale(false)
	_forme.clear()
	for k: int in 4:
		_forme.append(MagliaMare.anello(_m, true, Vector2i(k % 2, k >> 1)))
	for i: int in _n_anelli:
		var n := _istanza(MagliaMare.anello(_m, false, Vector2i.ZERO) if i == 0 else _forme[0], _mat)
		var s: float = _passo * pow(2.0, i)
		n.scale = Vector3(s, 1.0, s)
		n.custom_aabb = AABB(Vector3(-_m - 8, -ALTEZZA_BOX, -_m - 8), Vector3(2 * _m + 16, 2.0 * ALTEZZA_BOX, 2 * _m + 16))
		_anelli.append(n)
	var mezzo: float = _m * _passo * pow(2.0, _n_anelli - 1)
	_gonna = _istanza(MagliaMare.gonna(mezzo, GONNA_FINO_A, 2 * _m), _mat_gonna)
	_impatti_nuovi = true
	_gonna.custom_aabb = AABB(Vector3(-GONNA_FINO_A, -1, -GONNA_FINO_A), Vector3(2 * GONNA_FINO_A, GONNA_ALTA, 2 * GONNA_FINO_A))


func _materiale(morfa: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var d: DatiOnde = _dati
	var valori: Dictionary = {
		&"spost0": d.tex_spost[0], &"spost1": d.tex_spost[1],
		&"pend0": d.tex_pend[0], &"pend1": d.tex_pend[1], &"pend2": d.tex_pend[2], &"dettagli": d.dettagli,
		&"onde_lato": d.lato, &"onde_periodo": d.periodo,
		&"raggio_calmo": d.raggio[0], &"raggio_agitato": d.raggio[1],
		&"smax_calmo": d.smax[0], &"smax_agitato": d.smax[1], &"m2_calmo": d.m2[0], &"m2_agitato": d.m2[1],
		&"altezza_significativa": d.hs, &"morfa": morfa,
		&"maglia_passo": _passo, &"maglia_m": float(_m), &"maglia_raggio": _raggio(),
		&"schiuma_trama": load(TRAMA_SCHIUMA), &"barriera_mappa": _barriera, &"passi_profondita": passi_profondita(),
	}
	for k: StringName in valori:
		m.set_shader_parameter(k, valori[k])
	# si disegna dopo terra e mezzi (opachi a priorità 0): dove li copre, la scheda salta i punti del mare. Visto dall'alto di
	# un'isola o dell'entroterra era il disegno più caro dello schermo e non se ne vedeva un punto
	m.render_priority = 1
	return m


func _raggio() -> float:
	return (_m - 2) * _passo * pow(2.0, _n_anelli - 1)


func _istanza(mesh: ArrayMesh, mat: ShaderMaterial) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## una nave fuori dalla partita (foto, hangar, menu). Con `galleggia` il mare la fa anche salire e scendere: mai per le navi
## della partita, la loro posa la decide la simulazione. Con `virata_gradi_s` (positiva a dritta) la scia nasce già curva
func aggiungi_scafo(nodo: Node3D, lungo: float, largo: float, nodi: float, galleggia: bool = false, virata_gradi_s: float = 0.0) -> void:
	_scafi.append({"nodo": nodo, "lungo": lungo, "largo": largo, "ms": nodi * 0.5144, "quota": nodo.position.y, "galleggia": galleggia})
	if virata_gradi_s != 0.0:
		var p: Vector3 = Mondo.in_simulazione(nodo.global_position)
		_rotta(nodo).arco(Vector2(p.x, p.z), _prua(nodo), nodi * 0.5144, deg_to_rad(virata_gradi_s), Mondo.tempo)
	_aggiorna_scafi()


## quanto resta sul mare un colpo di quel raggio (s): gemella di durata_impatto in impatti.gdshaderinc
static func durata_impatto(raggio: float) -> float:
	return 80.0 if raggio < 0.0 else 3.5 + raggio * 0.3


## il mare partecipa al combattimento: dagli eventi della partita (li porta ScenaVolo) sa dove qualcosa ha toccato l'acqua. Gli
## schizzi e le colonne sono degli effetti: qui restano anello, acqua smossa e schiuma
func evento(e: Evento) -> void:
	match e.tipo:
		Evento.Tipo.COLPO_MARE: impatto(e.pos, clampf(3.4 * pow(maxf(e.forza, 1.0) / 12.7, 0.6), 2.8, 16.0))
		Evento.Tipo.SCOPPIO_BOMBA:
			if (e.nome == &"mare" or e.nome == &"profondita") and e.forza > 0.0:      # forza 0: non è scoppiata (un siluro a fine corsa non fa niente)
				impatto(e.pos, 27.0 * clampf(e.forza, 0.35, 2.2))
		Evento.Tipo.SILURO_A_SEGNO:
			var fuori: Vector3 = e.pos + Vector3(e.verso.x, 0.0, e.verso.z).normalized() * 3.0      # dalla parte di chi l'ha lanciato
			impatto(fuori, 32.0 * clampf(e.forza, 0.7, 1.4) if e.forza > 0.0 else 6.0)
		Evento.Tipo.SILURO_IN_ACQUA: impatto(e.pos, 7.0)
		Evento.Tipo.SCHIANTO_MARE: impatto(e.pos, 17.0 * clampf(e.vel.length() / 110.0, 0.55, 1.25))
		Evento.Tipo.RIMBALZO:
			if e.nome == &"mare":
				impatto(e.pos, 9.0)
		Evento.Tipo.NAVE_AFFONDA: _affonda(e)


## un colpo in acqua nel punto vero `pos`, largo `raggio` m (negativo: il mare che ribolle a lungo)
func impatto(pos: Vector3, raggio: float) -> void:
	var ora: float = Mondo.tempo
	# il tempo è tornato indietro (replay, missione nuova): i colpi di prima non valgono più
	if not _impatti.is_empty() and ora < _impatti.back().z - 0.5:
		_impatti.clear()
	_impatti = _impatti.filter(func(c: Vector4) -> bool: return ora - c.z < durata_impatto(c.w))
	var qui := Vector2(pos.x, pos.z)
	if raggio > 0.0 and raggio < PICCOLO:
		if qui.distance_to(Vector2(_occhio_vero(pos).x, _occhio_vero(pos).z)) > LONTANI:
			return
		# una raffica mette più colpi nello stesso punto: ne basta uno
		for c: Vector4 in _impatti:
			if ora - c.z < 0.4 and c.w > 0.0 and Vector2(c.x, c.y).distance_squared_to(qui) < raggio * raggio:
				return
	if _impatti.size() >= _impatti_max:
		# lascia il posto quello che conta meno: piccolo e quasi finito. Un colpo di mitragliera non toglie il posto a una bomba
		var peggio: int = 0
		for i: int in _impatti.size():
			if _conta(_impatti[i], ora) < _conta(_impatti[peggio], ora):
				peggio = i
		if _conta(_impatti[peggio], ora) > absf(raggio):
			return
		_impatti.remove_at(peggio)
	_impatti.append(Vector4(pos.x, pos.z, ora, raggio))
	_impatti_nuovi = true


func _conta(c: Vector4, ora: float) -> float:
	return absf(c.w) * (1.0 - (ora - c.z) / durata_impatto(c.w))


## missione nuova o salto: il mare torna liscio
func svuota_impatti() -> void:
	_impatti.clear()
	_impatti_nuovi = true


func stacco(_p: Variant) -> void:
	svuota_impatti()


# una nave che va giù: il mare le ribolle attorno finché non si è chiuso sopra, e se salta in aria parte un anello grande
func _affonda(e: Evento) -> void:
	var lunga: float = 110.0
	var v: VistaMezzo = _scena.viste.get(e.chi) if _scena != null else null
	if v != null:
		lunga = v.misure().z
	impatto(e.pos, -(30.0 if e.nome == &"sotto" else lunga * 0.42))
	if e.nome == &"esplosa":
		impatto(e.pos, 60.0)


func _manda_impatti() -> void:
	_impatti_nuovi = false
	var dati := PackedVector4Array()
	dati.resize(IMPATTI)
	var riquadro := Rect2()
	for i: int in _impatti.size():
		var c: Vector4 = _impatti[i]
		dati[i] = c
		# fin dove può arrivare: il ribollio a 1,9 raggi, l'anello fin dove lo porta il tempo
		var fin: float = absf(c.w) * (1.9 if c.w < 0.0 else maxf(0.35 + 0.75 * sqrt(durata_impatto(c.w)), 1.8) + 0.3) + 12.0
		var suo := Rect2(c.x - fin, c.y - fin, 2.0 * fin, 2.0 * fin)
		riquadro = suo if i == 0 else riquadro.merge(suo)
	for m: ShaderMaterial in [_mat, _mat_gonna]:
		m.set_shader_parameter(&"n_impatti", _impatti.size())
		m.set_shader_parameter(&"impatti", dati)
		m.set_shader_parameter(&"impatti_riquadro", Vector4(riquadro.position.x, riquadro.position.y, riquadro.end.x, riquadro.end.y))


func _rotta(nodo: Node3D) -> RottaNave:
	var id: int = nodo.get_instance_id()
	if not _rotte.has(id):
		_rotte[id] = RottaNave.new()
	return _rotte[id]


func _process(_delta: float) -> void:
	if _dati == null:
		return
	if _camera == null:
		_camera = get_viewport().get_camera_3d()
		if _camera == null:
			return
	_segui(_camera.global_position)
	_segui_fondale()
	_aggiorna_scafi()
	if _impatti_nuovi:
		_manda_impatti()


## la mappa delle isole cambia con la missione: quando cambia si rifanno la copia per il processore e la barriera
func _segui_fondale() -> void:
	var rett: Vector4 = _fondale_rett
	var quote: Vector2 = _fondale_quote
	var isole: Node = _pezzo_isole()
	if isole != null:
		if isole.get(&"fondale_rettangolo") is Vector4:
			rett = isole.get(&"fondale_rettangolo")
		if isole.get(&"fondale_quote") is Vector2:
			quote = isole.get(&"fondale_quote")
	var mappa: Texture = Mondo._mappe.get(&"fondale_mappa")
	var largo: Texture = isole.get(&"fondale_largo") as Texture if isole != null else null
	if largo != _fondale_largo:
		_fondale_largo = largo
		var vicini: PackedVector4Array = isole.get(&"fondale_vicino_rettangoli") if largo != null else PackedVector4Array()
		vicini.resize(4)
		for m: ShaderMaterial in [_mat, _mat_gonna]:
			m.set_shader_parameter(&"fondale_largo", largo)
			m.set_shader_parameter(&"fondale_largo_rettangolo", isole.get(&"fondale_largo_rettangolo") if largo != null else Vector4.ZERO)
			m.set_shader_parameter(&"fondale_vicino_rettangoli", vicini)
	if mappa == _fondale_vecchio and rett == _fondale_rett and quote == _fondale_quote:
		return
	_fondale_vecchio = mappa
	_fondale_rett = rett
	_fondale_quote = quote
	_fondale = null
	_barriera = null
	# senza isole resta la tinta 4×4 di partenza: niente da copiare
	if mappa is Texture2D and (mappa as Texture2D).get_width() > 8:
		_fondale = (mappa as Texture2D).get_image()
		if _fondale.is_compressed():
			_fondale.decompress()
		# serve solo la quota: si tiene un canale solo (un quarto della memoria)
		_fondale.convert(Image.FORMAT_RH)
		_barriera = ImageTexture.create_from_image(MappaBarriera.calcola(_fondale, quote, rett.z))
	for m: ShaderMaterial in [_mat, _mat_gonna]:
		m.set_shader_parameter(&"barriera_mappa", _barriera)


## il pezzo «isole»: lo dà la scena di volo; nelle scene di prova è un fratello
func _pezzo_isole() -> Node:
	if _scena != null:
		return _scena.pezzi.get(&"isole")
	for n: Node in get_parent().get_children():
		if n.get(&"fondale_rettangolo") is Vector4:
			return n
	return null


## ogni anello scatta di due delle sue celle; il buco cade dove sta l'anello dentro
func _segui(c: Vector3) -> void:
	var prima := Vector2.ZERO
	for i: int in _anelli.size():
		var s: float = _passo * pow(2.0, i)
		var qui := Vector2(floorf(c.x / (2.0 * s)), floorf(c.z / (2.0 * s))) * 2.0 * s
		_anelli[i].position = Vector3(qui.x, 0.0, qui.y)
		if i > 0:
			var scarto := Vector2i(roundi((prima.x - qui.x) / s), roundi((prima.y - qui.y) / s))
			_anelli[i].mesh = _forme[clampi(scarto.x, 0, 1) + 2 * clampi(scarto.y, 0, 1)]
		prima = qui
	_gonna.position = Vector3(prima.x, 0.0, prima.y)


func _aggiorna_scafi() -> void:
	_scafi = _scafi.filter(func(s: Dictionary) -> bool: return is_instance_valid(s["nodo"]) and not (s["nodo"] as Node).is_queued_for_deletion())
	# per ogni nave: posto e prua, misure, rotta; quanto dista dalla camera
	var tutti: Array[Dictionary] = []
	for s: Dictionary in _scafi:
		var nodo: Node3D = s["nodo"]
		var dir: Vector2 = _prua(nodo)
		var p: Vector3 = Mondo.in_simulazione(nodo.global_position)
		if s["galleggia"]:
			_galleggia(s, Vector2(p.x, p.z), dir)
		_segna(tutti, nodo, p, dir, Vector3(s["lungo"], s["largo"], s["ms"]))
	if _scena != null:
		for v: VistaMezzo in _scena.viste.values():
			var nave := v.mezzo as Nave
			if nave != null and nave.allagamento < 0.9 and nave.quota_m < SOTTO_M:      # un sommergibile sotto non fa scia
				var m: Vector3 = v.misure()
				if nave.classe == &"idrovolante" and not nave.affonda:      # dieci metri di galleggiante: segue le onde che si vedono, se no ci vola sopra
					var qui: Vector3 = Mondo.in_simulazione(v.global_position)
					m.x *= 0.12                                                    # nell'acqua c'è il galleggiante, non l'apertura alare
					_galleggia({"nodo": v, "lungo": m.z, "largo": m.x, "quota": -PESCA_IDRO}, Vector2(qui.x, qui.z), _prua(v))
				_segna(tutti, v, Mondo.in_simulazione(v.global_position), _prua(v), Vector3(m.z, m.x, Vector2(nave.vel.x, nave.vel.z).length() * (1.0 - nave.quota_m / SOTTO_M)))
	# le rotte di navi sparite si buttano
	if _rotte.size() > tutti.size():
		var vive: Array = tutti.map(func(t: Dictionary) -> int: return t["id"])
		for id: int in _rotte.keys():
			if not vive.has(id):
				_rotte.erase(id)
	tutti.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["lontano"] < b["lontano"])
	_manda_scafi(tutti)


func _segna(tutti: Array[Dictionary], nodo: Node3D, p: Vector3, dir: Vector2, misure: Vector3) -> void:
	var occhio: Vector3 = _occhio_vero(p)
	var qui := Vector2(p.x, p.z)
	var rotta: RottaNave = _rotta(nodo)
	rotta.segui(qui, dir, Mondo.tempo)
	tutti.append({"id": nodo.get_instance_id(), "posto": Vector4(p.x, p.z, dir.x, dir.y), "misure": misure, "rotta": rotta,
			"lontano": qui.distance_to(Vector2(occhio.x, occhio.z))})


func _manda_scafi(tutti: Array[Dictionary]) -> void:
	var posti := PackedVector4Array()
	var misure := PackedVector4Array()
	var scatole := PackedVector4Array()
	var quanti := PackedInt32Array()
	var rotte := PackedVector3Array()
	posti.resize(SCAFI)
	misure.resize(SCAFI)
	scatole.resize(SCAFI)
	quanti.resize(SCAFI)
	rotte.resize(SCAFI * RottaNave.PUNTI)
	var n: int = mini(tutti.size(), _scafi_max)
	for i: int in n:
		var t: Dictionary = tutti[i]
		var posto: Vector4 = t["posto"]
		var m: Vector3 = t["misure"]
		var rotta: RottaNave = t["rotta"]
		var punti: PackedVector3Array = rotta.punti()
		posti[i] = posto
		misure[i] = Vector4(m.x, m.y, m.z, rotta.strada())
		quanti[i] = punti.size()
		for k: int in punti.size():
			rotte[i * RottaNave.PUNTI + k] = punti[k]
		if not punti.is_empty():
			scatole[i] = _scatola_scia(posto, m, punti)
	for m: ShaderMaterial in [_mat, _mat_gonna]:
		m.set_shader_parameter(&"n_scafi", n)
		m.set_shader_parameter(&"scafo_posto", posti)
		m.set_shader_parameter(&"scafo_misure", misure)
		m.set_shader_parameter(&"scafo_scatola", scatole)
		m.set_shader_parameter(&"scafo_punti", quanti)
		m.set_shader_parameter(&"scafo_rotta", rotte)


## il riquadro (x e z minime, massime) che contiene una scia curva: fuori, lo shader non fa nemmeno i conti
func _scatola_scia(posto: Vector4, m: Vector3, punti: PackedVector3Array) -> Vector4:
	var centro := Vector2(posto.x, posto.y)
	var scatola := Rect2(centro + Vector2(posto.z, posto.w) * m.x, Vector2.ZERO).expand(centro)
	var prima: Vector2 = centro
	var ultimo: Vector2 = centro
	for k: Vector3 in punti:
		prima = ultimo
		ultimo = Vector2(k.x, k.y)
		scatola = scatola.expand(ultimo)
	var resto: float = maxf(FINE_SCIA - punti[punti.size() - 1].z, 0.0)
	scatola = scatola.expand(ultimo + (ultimo - prima).normalized() * resto).grow(MARGINE_SCIA + m.y)
	return Vector4(scatola.position.x, scatola.position.y, scatola.end.x, scatola.end.y)


func _prua(n: Node3D) -> Vector2:
	var a: Vector3 = -n.global_transform.basis.z
	return Vector2(a.x, a.z).normalized()


## dove sta la camera, in coordinate vere (`altrimenti` se la camera non c'è ancora)
func _occhio_vero(altrimenti: Vector3) -> Vector3:
	return Mondo.in_simulazione(_camera.global_position) if _camera != null and _camera.is_inside_tree() else altrimenti


## quota, beccheggio e rollio da più punti dello scafo; le navi lunghe seguono meno le onde
func _galleggia(s: Dictionary, centro: Vector2, dir: Vector2) -> void:
	var nodo: Node3D = s["nodo"]
	var lungo: float = s["lungo"]
	var largo: float = s["largo"]
	var fianco := Vector2(-dir.y, dir.x)
	var somma: float = 0.0
	var prua: float = 0.0
	var poppa: float = 0.0
	var dritta: float = 0.0
	var sinistra: float = 0.0
	# tre sezioni (prua, mezzo, poppa) per due fianchi; due giri di correzione bastano per galleggiare
	for i: int in [-1, 0, 1]:
		var q: Vector2 = centro + dir * (lungo * 0.34 * i)
		var a: float = altezza(q.x + fianco.x * largo, q.y + fianco.y * largo, 2)
		var b: float = altezza(q.x - fianco.x * largo, q.y - fianco.y * largo, 2)
		var h: float = (a + b) * 0.5
		somma += h / 3.0
		if i == 1:
			prua = h
		elif i == -1:
			poppa = h
		dritta += a / 3.0
		sinistra += b / 3.0
	var segue: float = clampf(90.0 / lungo, 0.3, 0.85) if lungo > 20.0 else 1.0      # un canotto o un idrovolante sale con tutta l'onda
	var oscilla: float = sin(Mondo.tempo * 0.71 + centro.x * 0.013) * (0.6 + 4.5 * Mondo.tempesta()) * segue
	nodo.position.y = float(s["quota"]) + somma * segue
	nodo.rotation.x = atan2(prua - poppa, lungo * 0.68) * segue
	nodo.rotation.z = atan2(dritta - sinistra, largo * 2.0) * segue * 0.7 + deg_to_rad(oscilla)


## quota del mare nel punto vero (x, z), uguale a quella disegnata (vicino alla camera quanto sta la camera: stessa mipmap)
func altezza(x: float, z: float, giri: int = 4) -> float:
	var occhio: Vector3 = _occhio_vero(Vector3(x, 0.0, z))
	var cam := Vector2(occhio.x, occhio.z)
	var tempesta: float = Mondo.tempesta()
	var p := Vector2(x, z)
	var s := Vector3.ZERO
	# la superficie è anche spostata di lato: si cerca il punto di partenza che finisce in (x, z)
	for i: int in giri:
		s = _onda(p, p.distance_to(cam), tempesta)
		p = Vector2(x - s.x, z - s.z)
	return _onda(p, p.distance_to(cam), tempesta).y


## come `onda_totale` dello shader
func _onda(p: Vector2, dist: float, tempesta: float) -> Vector3:
	var prof: float = maxf(-_quota_fondo(p), 0.0)
	var r: float = _raggio()
	var lunghe: float = smoothstep(0.5, 14.0, prof) * (1.0 - smoothstep(r * 0.5, r * 0.92, dist))
	var medie: float = lerpf(0.12, 1.0, smoothstep(0.3, 9.0, prof)) * (1.0 - smoothstep(120.0, 360.0, dist))
	var passo: float = maxf(_passo, dist / (_m * 0.75))
	var s := Vector3.ZERO
	if lunghe > 0.0:
		s += _dati.spostamento(0, p.x, p.y, Mondo.tempo, tempesta, log(maxf(1.0, passo / (_dati.lato.x / 64.0))) / log(2.0)) * lunghe
	if medie > 0.0:
		s += _dati.spostamento(1, p.x, p.y, Mondo.tempo, tempesta, log(maxf(1.0, passo / (_dati.lato.y / 64.0))) / log(2.0)) * medie
	return s


## quota del suolo dalla mappa delle isole (bilineare come nello shader)
func _quota_fondo(p: Vector2) -> float:
	# chiamata anche prima del primo fotogramma: la mappa può essere già cambiata
	if Mondo._mappe.get(&"fondale_mappa") != _fondale_vecchio:
		_segui_fondale()
	if _fondale == null:
		return -1000.0
	var u: float = (p.x - _fondale_rett.x) / _fondale_rett.z
	var v: float = (p.y - _fondale_rett.y) / _fondale_rett.w
	if u <= 0.0 or v <= 0.0 or u >= 1.0 or v >= 1.0:
		return -1000.0
	var n: int = _fondale.get_width()
	var x: float = u * n - 0.5
	var y: float = v * _fondale.get_height() - 0.5
	var x0: int = clampi(floori(x), 0, n - 1)
	var y0: int = clampi(floori(y), 0, _fondale.get_height() - 1)
	var x1: int = mini(x0 + 1, n - 1)
	var y1: int = mini(y0 + 1, _fondale.get_height() - 1)
	var fx: float = x - floorf(x)
	var a: float = lerpf(_fondale.get_pixel(x0, y0).r, _fondale.get_pixel(x1, y0).r, fx)
	var b: float = lerpf(_fondale.get_pixel(x0, y1).r, _fondale.get_pixel(x1, y1).r, fx)
	return lerpf(_fondale_quote.x, _fondale_quote.y, lerpf(a, b, y - floorf(y)))
