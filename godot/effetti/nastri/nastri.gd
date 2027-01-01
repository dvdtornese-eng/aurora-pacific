class_name Nastri
extends Node3D
## Le scie continue: condensa, fumo di chi è colpito o cade, razzi, detriti, gomme. Niente puntini né nuvolette in fila.
## Ogni istanza di un MultiMesh è un tratto tra due punti, scritto alla nascita; dove va col vento, quanto si allarga e
## come sparisce lo calcola `nastri.gdshader` dall'età. A ogni chiamata si riscrive solo il tratto di testa di quella scia.
##
##   punto(chi, stile, pos, forza, largo)   a ogni fotogramma, finché la scia esce. `chi` è un numero che resta lo stesso
##                                          (un aereo con due estremità alari usa due numeri diversi)
##   stacca(chi, stile)                     la scia smette: il fumo resta dov'è e muore di vecchiaia
##   svuota()                               toglie tutto
##   imposta_profilo(p)                     posti e finezza secondo il profilo grafico (svuota)
##
## `pos` è in coordinate VERE: lo shader toglie `origine`, quindi allo scatto dell'origine mobile non c'è niente da riscrivere.
## Il tempo è quello del mondo (`Mondo.tempo`, in shader `tempo_mondo`): pausa, rallentatore e replay funzionano da soli.

## Uno stile = una riga. r0, r1: raggio alla nascita e a fine vita (m); vita (s); op: opacità; da, a: colore alla nascita e a
## fine vita; sale: m/s verso l'alto; passo: metri di un tratto; tempo: durata massima di un tratto (s); strappo: quanto il
## bordo è sfilacciato; grana: metri di un ciclo del rumore; vento: quanto lo segue; onda: serpeggio (m); fuoco: cuore di
## fiamma in testa; capi: quanta forza (0..1) ha già la scia dove comincia e dove finisce (il fumo di un aereo colpito non
## deve avere un vuoto quando cambia stile). Misure, tempi e colori vengono da STILI e COL di grafica/effetti.js del gioco.
## tenuto in memoria con lo script: liberato alla chiusura della scena, il programma della scheda si rifà in volo
const SHADER: Shader = preload("res://effetti/nastri/nastri.gdshader")
const STILI: Array[Dictionary] = [
	{"nome": &"condensa", "r0": 0.11, "r1": 1.0, "vita": 2.2, "op": 0.72, "da": Color("#f2f6f8"), "a": Color("#c9cbcc"),
		"sale": 0.0, "passo": 7.0, "tempo": 0.25, "strappo": 0.62, "grana": 5.0, "vento": 0.5, "onda": 0.35, "fuoco": 0.0, "capi": 0.0},
	{"nome": &"alta_quota", "r0": 0.7, "r1": 3.4, "vita": 20.0, "op": 0.75, "da": Color("#f2f6f8"), "a": Color("#c4c5c4"),
		"sale": 0.15, "passo": 30.0, "tempo": 0.5, "strappo": 0.7, "grana": 16.0, "vento": 0.6, "onda": 1.4, "fuoco": 0.0, "capi": 0.0},
	{"nome": &"fumo_chiaro", "r0": 0.6, "r1": 4.4, "vita": 2.4, "op": 0.6, "da": Color("#77736e"), "a": Color("#a9a8a5"),
		"sale": 1.0, "passo": 8.0, "tempo": 0.2, "strappo": 0.85, "grana": 6.0, "vento": 0.8, "onda": 0.9, "fuoco": 0.0, "capi": 0.5},
	{"nome": &"fumo_scuro", "r0": 0.75, "r1": 5.6, "vita": 4.2, "op": 0.97, "da": Color("#36312e"), "a": Color("#6d6863"),
		"sale": 1.0, "passo": 8.0, "tempo": 0.2, "strappo": 0.70, "grana": 6.5, "vento": 0.8, "onda": 1.1, "fuoco": 0.0, "capi": 0.6},
	{"nome": &"caduta", "r0": 2.6, "r1": 15.0, "vita": 5.5, "op": 1.0, "da": Color("#121110"), "a": Color("#35312e"),
		"sale": 0.6, "passo": 10.0, "tempo": 0.2, "strappo": 0.75, "grana": 9.0, "vento": 0.8, "onda": 2.0, "fuoco": 1.0, "capi": 0.8},
	{"nome": &"detrito", "r0": 0.4, "r1": 2.6, "vita": 1.6, "op": 0.75, "da": Color("#26201d"), "a": Color("#4a443f"),
		"sale": 0.4, "passo": 2.5, "tempo": 0.12, "strappo": 0.8, "grana": 3.0, "vento": 0.8, "onda": 0.5, "fuoco": 0.0, "capi": 0.8},
	{"nome": &"razzo", "r0": 0.22, "r1": 1.35, "vita": 1.7, "op": 0.66, "da": Color("#b9b8b4"), "a": Color("#7a7773"),
		"sale": 0.2, "passo": 8.0, "tempo": 0.15, "strappo": 0.65, "grana": 4.0, "vento": 0.7, "onda": 0.45, "fuoco": 0.0, "capi": 0.5},
	{"nome": &"gomma", "r0": 0.3, "r1": 2.6, "vita": 1.8, "op": 0.6, "da": Color("#b9b8b4"), "a": Color("#8a8783"),
		"sale": 0.5, "passo": 1.5, "tempo": 0.15, "strappo": 0.75, "grana": 2.5, "vento": 0.6, "onda": 0.3, "fuoco": 0.0, "capi": 0.0},
	{"nome": &"brucia", "r0": 0.95, "r1": 7.6, "vita": 5.2, "op": 1.0, "da": Color("#2b2623"), "a": Color("#5a534e"),
		"sale": 1.2, "passo": 8.0, "tempo": 0.2, "strappo": 0.72, "grana": 8.0, "vento": 0.8, "onda": 1.5, "fuoco": 0.55, "capi": 0.7},
	{"nome": &"carburante", "r0": 0.25, "r1": 2.4, "vita": 5.5, "op": 0.95, "da": Color("#f4f7f8"), "a": Color("#d3d7d9"),
		"sale": -0.4, "passo": 8.0, "tempo": 0.25, "strappo": 0.6, "grana": 6.0, "vento": 0.7, "onda": 0.45, "fuoco": 0.0, "capi": 0.0},
	{"nome": &"scarico", "r0": 0.12, "r1": 0.9, "vita": 0.35, "op": 0.15, "da": Color("#4a423c"), "a": Color("#8f8a84"),
		"sale": 0.2, "passo": 10.0, "tempo": 0.15, "strappo": 0.6, "grana": 3.0, "vento": 0.6, "onda": 0.2, "fuoco": 0.0, "capi": 0.0},
]

const SEGMENTI_ALTI: int = 4096
const SEGMENTI_MOBILE: int = 3072
const TAGLI: int = 3                 # pezzi per tratto (curva morbida)
const BUCO: float = 0.3              # senza chiamate per tanto (s) la scia è finita
const CAPI: float = 4194304.0        # 2^22: sopra forza e larghezza, che insieme ne occupano 22
const COS_PIEGA: float = 0.984       # circa 10 gradi: oltre si chiude il tratto

class Scia:
	var chiave: int
	var stile: int
	var seme: float
	var inizio: bool = true      # il tratto di testa è il primo della scia
	var fine: bool = false       # la scia è stata chiusa
	var posto: int = -1
	var chiuso: bool = false
	# capo vecchio e capo nuovo del tratto di testa
	var a_p: Vector3
	var a_v: Vector3
	var a_t: float
	var a_k: float
	var a_s: float
	var a_c: float       # la curva del punto, impacchettata
	var b_p: Vector3
	var b_v: Vector3
	var b_t: float
	var b_k: float
	var b_s: float
	var b_c: float
	var curva: Vector3   # quanto e verso dove gira, adesso (1/m)

	# i numeri di un tratto come li legge nastri.gdshader. Quelli che vogliono tante cifre stanno nella posa, a 32 bit; colore e dati
	# liberi nel browser ne hanno 16 (sedici_bit.gd)
	func posa() -> Transform3D:
		return Transform3D(a_p, Vector3(SediciBit.ora_tonda(a_t), b_s, a_c), b_p, Vector3(b_k, a_k + CAPI * (int(inizio) + 2 * int(fine)), b_c))

	func colore() -> Color:
		return Color(a_v.x, a_v.y, a_v.z, SediciBit.ora_tonda(b_t) - SediciBit.ora_tonda(a_t))

	func liberi() -> Color:
		return Color(b_v.x, b_v.y, b_v.z, stile + seme)

var _indice: Dictionary[StringName, int] = {}
var _scie: Dictionary[int, Scia] = {}
var _libere: Array[Scia] = []
var _finite: Array[Scia] = []
var _mm: MultiMesh
var _rid: RID
var _nodo: MultiMeshInstance3D
var _materiale: ShaderMaterial
var _posti: int = SEGMENTI_ALTI
var _prossimo: int = 0
var _usati: int = 0
var _nate: int = 0
var _passo_k: float = 1.0

static var _rumore: ImageTexture


func _init() -> void:
	for i: int in STILI.size():
		_indice[STILI[i]["nome"]] = i
	_materiale = ShaderMaterial.new()
	_materiale.shader = SHADER
	_materiale.render_priority = 1
	_materiale.set_shader_parameter(&"rumore", _crea_rumore())
	_tabella()
	_crea_disegno()


func imposta_profilo(p: ProfiloGrafico) -> void:
	var posti: int = SEGMENTI_MOBILE if p.leggero() else SEGMENTI_ALTI
	_passo_k = 1.0 / sqrt(clampf(p.particelle_densita, 0.35, 1.0))
	if posti != _posti:
		_posti = posti
		_mm.instance_count = _posti
	svuota()


func punto(chi: int, stile: StringName, pos: Vector3, forza: float = 1.0, largo: float = 1.0) -> void:
	var st: int = _indice.get(stile, -1)
	if st < 0 or not pos.is_finite():
		if st < 0:
			push_error("Nastri: stile sconosciuto «%s»" % stile)
		return
	var chiave: int = chi * 16 + st
	var t: float = Mondo.tempo
	var k: float = _impacca(forza, largo)
	var s: Scia = _scie.get(chiave)
	if s != null:
		var passato: float = t - s.b_t
		# tempo all'indietro, un buco o un salto (teletrasporto, partita nuova): si ricomincia
		if passato < -0.001 or passato > BUCO or pos.distance_squared_to(s.b_p) > pow(maxf(80.0, 700.0 * passato), 2.0):
			_chiudi(s)
			s = null
	if s == null:
		_nuova(chiave, st, pos, t, forza, largo)
		return
	var dt: float = t - s.b_t
	if dt < 1e-5:
		s.b_p = pos
		s.b_k = k
		if s.posto >= 0:
			_scrivi(s)
		return
	if s.chiuso:
		# il capo nuovo diventa il capo vecchio di un tratto in più: gli stessi numeri, quindi il giunto è perfetto
		s.a_p = s.b_p
		s.a_v = s.b_v
		s.a_t = s.b_t
		s.a_k = s.b_k
		s.a_s = s.b_s
		s.a_c = s.b_c
		s.posto = -1
		s.chiuso = false
		s.inizio = false
	var mosso: Vector3 = pos - s.b_p
	var v: Vector3 = mosso / dt
	# la curva della traiettoria in questo punto (serve allo shader per non far accartocciare il nastro)
	if mosso.length_squared() > 0.04 and s.b_v.length_squared() > 1.0:
		s.curva = s.curva.lerp((v.normalized() - s.b_v.normalized()) / mosso.length(), 0.6)
	s.b_c = _impacca_curva(s.curva)
	if s.posto < 0:
		s.posto = _posto()
		if s.a_v == Vector3.ZERO:
			s.a_v = v
			s.a_c = s.b_c
	s.b_p = pos
	s.b_v = v
	s.b_t = t
	s.b_k = k
	var riga: Dictionary = STILI[st]
	# metri di scia dal capo vecchio (lo shader rifà lo stesso conto al contrario); chi sta fermo (un relitto che brucia)
	# avanza con la salita, così il rumore scorre lo stesso
	s.b_s = s.a_s + s.a_p.distance_to(s.b_p) + float(riga["sale"]) * (SediciBit.ora_tonda(s.b_t) - SediciBit.ora_tonda(s.a_t)) * 0.6
	_scrivi(s)
	var piega: bool = s.b_s - s.a_s > 1.0 and s.a_v.dot(v) < COS_PIEGA * s.a_v.length() * v.length()
	s.chiuso = piega or s.b_s - s.a_s >= float(riga["passo"]) * _passo_k or s.b_t - s.a_t >= float(riga["tempo"])


func stacca(chi: int, stile: StringName) -> void:
	var st: int = _indice.get(stile, -1)
	var s: Scia = _scie.get(chi * 16 + st)
	if s != null:
		_chiudi(s)


func svuota() -> void:
	for s: Scia in _scie.values():
		_libere.append(s)
	_scie.clear()
	_prossimo = 0
	_usati = 0
	_mm.visible_instance_count = 0


## un tratto solo, com'era un decimo fa: due punti nello stesso istante non disegnano niente (Effetti.mostra)
func mostra(dove: Vector3) -> void:
	var stile: StringName = STILI[0]["nome"]
	punto(-1, stile, dove)
	var s: Scia = _scie[-16]
	s.a_t -= 0.1
	s.b_t -= 0.1
	punto(-1, stile, dove + Vector3.RIGHT * 12.0)


## quante scie stanno ancora uscendo
func vive() -> int:
	return _scie.size()


## quanti tratti sono in uso nell'anello (per le prove)
func tratti() -> int:
	return _usati


func _process(_delta: float) -> void:
	# chi non chiama più da un po' si chiude da solo, con la testa sfumata
	var t: float = Mondo.tempo
	for chiave: int in _scie:
		var s: Scia = _scie[chiave]
		if t - s.b_t > BUCO or t < s.b_t - 0.001:
			_finite.append(s)
	for s: Scia in _finite:
		_chiudi(s)
	_finite.clear()


func _nuova(chiave: int, st: int, pos: Vector3, t: float, forza: float, largo: float) -> void:
	var s: Scia = _libere.pop_back() if not _libere.is_empty() else Scia.new()
	_nate += 1
	s.chiave = chiave
	s.stile = st
	s.seme = floorf(fposmod(float(_nate) * 0.6180339887, 1.0) * 64.0) / 64.0
	s.posto = -1
	s.chiuso = false
	s.inizio = true
	s.fine = false
	s.a_p = pos
	s.b_p = pos
	s.a_v = Vector3.ZERO
	s.b_v = Vector3.ZERO
	s.a_t = t
	s.b_t = t
	s.a_k = _impacca(forza * float(STILI[st]["capi"]), largo)
	s.b_k = _impacca(forza, largo)
	s.a_s = s.seme * 97.0
	s.b_s = s.a_s
	s.curva = Vector3.ZERO
	s.a_c = _impacca_curva(s.curva)
	s.b_c = s.a_c
	_scie[chiave] = s


func _chiudi(s: Scia) -> void:
	if s.posto >= 0:
		# la testa si chiude morbida invece che con un taglio
		var alto: float = floorf(s.b_k / 1024.0)
		var forza: float = (s.b_k - alto * 1024.0) / 1023.0
		s.b_k = _impacca(forza * float(STILI[s.stile]["capi"]), alto / 256.0)
		s.fine = true
		_scrivi(s)
	_scie.erase(s.chiave)
	_libere.append(s)


func _posto() -> int:
	var i: int = _prossimo
	_prossimo = (_prossimo + 1) % _posti
	if i >= _usati:
		_usati = i + 1
		_mm.visible_instance_count = _usati
	return i


func _scrivi(s: Scia) -> void:
	# tre scritture da pochi numeri: Godot ricarica sulla scheda solo il blocco toccato, non tutto
	RenderingServer.multimesh_instance_set_transform(_rid, s.posto, s.posa())
	RenderingServer.multimesh_instance_set_color(_rid, s.posto, s.colore())
	RenderingServer.multimesh_instance_set_custom_data(_rid, s.posto, s.liberi())


# forza (0..1) e larghezza (0..16) in un numero solo, intero esatto anche in un float
func _impacca(forza: float, largo: float) -> float:
	return float(roundi(clampf(forza, 0.0, 1.0) * 1023.0) + roundi(clampf(largo, 0.0, 15.9) * 256.0) * 1024)


# tre numeri fra -0,04 e 0,04 in uno solo (8 bit ciascuno)
func _impacca_curva(c: Vector3) -> float:
	var q := Vector3i((c * (127.0 / 0.04)).round().clampf(-127.0, 127.0)) + Vector3i(128, 128, 128)
	return float(q.x + q.y * 256 + q.z * 65536)


func _tabella() -> void:
	var misure := PackedVector4Array()
	var da := PackedVector4Array()
	var a := PackedVector4Array()
	var moto := PackedVector4Array()
	assert(STILI.size() <= 16, "Nastri: troppi stili")
	for r: Dictionary in STILI:
		var c0: Color = (r["da"] as Color).srgb_to_linear()
		var c1: Color = (r["a"] as Color).srgb_to_linear()
		misure.append(Vector4(r["r0"], r["r1"], r["vita"], r["op"]))
		da.append(Vector4(c0.r, c0.g, c0.b, r["strappo"]))
		a.append(Vector4(c1.r, c1.g, c1.b, r["grana"]))
		moto.append(Vector4(r["sale"], r["vento"], r["onda"], r["fuoco"]))
	for riga: PackedVector4Array in [misure, da, a, moto]:
		riga.resize(16)
	_materiale.set_shader_parameter(&"misure", misure)
	_materiale.set_shader_parameter(&"colore_da", da)
	_materiale.set_shader_parameter(&"colore_a", a)
	_materiale.set_shader_parameter(&"moto", moto)


func _crea_disegno() -> void:
	# la griglia di un tratto: x = lungo (0..1), y = traverso (-1, 0, 1)
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for i: int in TAGLI + 1:
		for j: int in 3:
			v.append(Vector3(float(i) / TAGLI, float(j) - 1.0, 0.0))
	for i: int in TAGLI:
		for j: int in 2:
			var b: int = i * 3 + j
			idx.append_array(PackedInt32Array([b, b + 3, b + 1, b + 1, b + 3, b + 4]))
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = v
	dati[Mesh.ARRAY_INDEX] = idx
	var rete := ArrayMesh.new()
	rete.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	var tutto := AABB(Vector3(-40000.0, -2000.0, -40000.0), Vector3(80000.0, 22000.0, 80000.0))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = rete
	_mm.instance_count = _posti
	_mm.visible_instance_count = 0
	_mm.custom_aabb = tutto          # senza, Godot la ricalcolerebbe dai «dati grezzi»
	_rid = _mm.get_rid()
	_nodo = MultiMeshInstance3D.new()
	_nodo.multimesh = _mm
	_nodo.material_override = _materiale
	_nodo.custom_aabb = tutto
	_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nodo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_nodo.top_level = true           # il nodo deve restare all'identità: le istanze portano coordinate del mondo
	add_child(_nodo)


## rumore senza giunte, con seme fisso. R: grandi sbuffi tondi, GB: la loro pendenza (per il rilievo), A: dettaglio
static func _crea_rumore() -> ImageTexture:
	if _rumore != null:
		return _rumore
	const N: int = 256
	var grandi: PackedByteArray = _strato(1942, 0.022, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, N)
	var tondi: PackedByteArray = _strato(7, 0.030, FastNoiseLite.TYPE_CELLULAR, N)
	var fini: PackedByteArray = _strato(58, 0.050, FastNoiseLite.TYPE_PERLIN, N)
	var r := PackedFloat32Array()
	r.resize(N * N)
	for i: int in N * N:
		# cellule rovesciate = sbuffi tondi (cavolfiore), più un fondo morbido
		r[i] = clampf(0.55 * grandi[i] / 255.0 + 0.45 * (1.0 - tondi[i] / 255.0), 0.0, 1.0)
	var img := PackedByteArray()
	img.resize(N * N * 4)
	for y: int in N:
		for x: int in N:
			var i: int = y * N + x
			var du: float = r[y * N + (x + 3) % N] - r[y * N + (x + N - 3) % N]
			var dv: float = r[((y + 3) % N) * N + x] - r[((y + N - 3) % N) * N + x]
			img[i * 4] = int(r[i] * 255.0)
			img[i * 4 + 1] = int(clampf(0.5 + du * 3.0, 0.0, 1.0) * 255.0)
			img[i * 4 + 2] = int(clampf(0.5 + dv * 3.0, 0.0, 1.0) * 255.0)
			img[i * 4 + 3] = fini[i]
	var im: Image = Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, img)
	im.generate_mipmaps()
	_rumore = ImageTexture.create_from_image(im)
	return _rumore


static func _strato(seme: int, freq: float, tipo: FastNoiseLite.NoiseType, n: int) -> PackedByteArray:
	var f := FastNoiseLite.new()
	f.seed = seme
	f.noise_type = tipo
	f.frequency = freq
	f.fractal_octaves = 3 if tipo != FastNoiseLite.TYPE_CELLULAR else 2
	if tipo == FastNoiseLite.TYPE_CELLULAR:
		f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		f.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	var im: Image = f.get_seamless_image(n, n)
	im.convert(Image.FORMAT_L8)
	return im.get_data()
