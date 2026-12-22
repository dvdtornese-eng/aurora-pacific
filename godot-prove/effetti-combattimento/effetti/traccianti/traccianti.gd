class_name Traccianti
extends Node3D
## Tutti i traccianti, le vampe di bocca e gli sbuffi di sparo in un disegno solo (un MultiMesh, `traccianti.gdshader`).
## Un colpo si scrive una volta quando parte: dove si trova, quanto è lungo (l'esposizione della foto) e il calo per la
## gravità li calcola lo shader da `tempo_mondo`. Solo le vampe si riscrivono, per restare sulla canna dell'aereo.
##
##   spara(da, vel, vita, tipo) -> id      vel è la velocità vera del colpo (con quella dell'aereo); vita in secondi
##   ferma(id, tempo)                      il colpo ha toccato all'ora `tempo` del mondo (Mondo.tempo): la testa si ferma
##                                         lì e la coda la raggiunge
##   vampa(perno, locale, tipo)            lampo di 1-2 fotogrammi alla bocca `locale` del nodo `perno`, che guarda -Z
##   svuota(), imposta_profilo(p)
## Qui si disegna e basta: chi colpisce chi e quando lo decide la simulazione.

## cuore e alone: colori lineari; raggio: metà larghezza dell'alone (m); espo: esposizione (s); vampa: grandezza della
## vampa. I colori partono da grafica/traccianti.js e da scena.js/nemici3d.js del gioco (i suoi colpi #fff6c4 con bordo
## rgb 255,120,30; Zero #ffd970; contraerea #ffe796). Il gioco non distingue i calibri giapponesi né 40 e 25 mm:
## dove non c'è un dato la riga è segnata.
const TIPI: Array[Dictionary] = [
	# arancio-rosso come i .50 americani veri (nel gioco il 5/12 i colpi del giocatore furono voluti più gialli: se si torna
	# a quello, l'alone diventa Color(1.6, 0.75, 0.1))
	{"nome": &"usa_50", "cuore": Vector3(1.9, 1.15, 0.4), "alone": Vector3(1.25, 0.14, 0.008), "raggio": 0.22, "espo": 0.020, "vampa": 0.65},
	# [DA VERIFICARE] colore e misure dei 7,7 mm giapponesi
	{"nome": &"giappone_77", "cuore": Vector3(1.9, 1.5, 0.55), "alone": Vector3(1.0, 0.48, 0.015), "raggio": 0.14, "espo": 0.019, "vampa": 0.6},
	# [DA VERIFICARE] colore dei 20 mm giapponesi (più grosso del 7,7)
	{"nome": &"giappone_20", "cuore": Vector3(1.9, 1.3, 0.45), "alone": Vector3(1.3, 0.34, 0.01), "raggio": 0.28, "espo": 0.022, "vampa": 1.15},
	# [DA VERIFICARE] 40 mm: dal giallo pallido della contraerea del gioco
	{"nome": &"contraerea_40", "cuore": Vector3(1.9, 1.6, 0.8), "alone": Vector3(1.2, 0.6, 0.06), "raggio": 0.48, "espo": 0.024, "vampa": 2.4},
	# [DA VERIFICARE] 25 mm giapponesi: un po' più caldi dei 40
	{"nome": &"contraerea_25", "cuore": Vector3(1.9, 1.4, 0.55), "alone": Vector3(1.25, 0.4, 0.02), "raggio": 0.34, "espo": 0.022, "vampa": 1.7},
]

const VAMPE: int = 128          # posti dell'anello delle vampe
const SBUFFI: int = 256         # posti dell'anello degli sbuffi
const COLPI: int = 2048         # posti dell'anello dei colpi
const DURATA_VAMPA: float = 0.034
const MAI: float = 1.0e6        # «fermato dopo» di chi non ha toccato niente

var _indice: Dictionary[StringName, int] = {}
var _mm: MultiMesh
var _rid: RID
var _materiale: ShaderMaterial
var _colpi: int = COLPI
var _usati: int = 0
var _numero: int = 0            # quanti colpi sparati: serve a dare un id che non torna
var _prossimo: int = 0          # posto del prossimo colpo nell'anello
var _vampa_n: int = 0
var _sbuffo_n: int = 0
var _id: PackedInt32Array = []
# le vampe accese, da tenere attaccate al loro aereo
var _perno: Array[Node3D] = []
var _locale: PackedVector3Array = []
var _vampa_fino: PackedFloat64Array = []
var _accese: PackedInt32Array = []


func _init() -> void:
	for i: int in TIPI.size():
		_indice[TIPI[i]["nome"]] = i
	_materiale = ShaderMaterial.new()
	_materiale.shader = load("res://effetti/traccianti/traccianti.gdshader")
	_materiale.render_priority = 2   # dopo il fumo delle scie
	var cuori := PackedVector4Array()
	var aloni := PackedVector4Array()
	for r: Dictionary in TIPI:
		var c: Vector3 = r["cuore"]
		var a: Vector3 = r["alone"]
		cuori.append(Vector4(c.x, c.y, c.z, r["raggio"]))
		aloni.append(Vector4(a.x, a.y, a.z, r["espo"]))
	_materiale.set_shader_parameter(&"cuore", cuori)
	_materiale.set_shader_parameter(&"alone", aloni)
	# il foglio dei pezzi piccoli lo cuoce il forno; se non c'è, le vampe le disegna lo shader
	const FOGLIO: String = "res://effetti/fogli/minuti.webp"
	if ResourceLoader.exists(FOGLIO):
		_materiale.set_shader_parameter(&"minuti", load(FOGLIO))
		_materiale.set_shader_parameter(&"con_fogli", true)
	_id.resize(COLPI)
	_perno.resize(VAMPE)
	_locale.resize(VAMPE)
	_vampa_fino.resize(VAMPE)
	_crea_disegno()
	svuota()


func _enter_tree() -> void:
	# dopo che tutti hanno mosso i loro aerei e prima di disegnare
	RenderingServer.frame_pre_draw.connect(_segui_vampe)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_segui_vampe)


func imposta_profilo(p: ProfiloGrafico) -> void:
	_colpi = COLPI if p.renderer != &"mobile" else COLPI / 2
	svuota()


func svuota() -> void:
	_usati = 0
	_prossimo = 0
	_vampa_n = 0
	_sbuffo_n = 0
	_accese.clear()
	_perno.fill(null)
	_id.fill(-1)
	# i posti davanti (vampe e sbuffi) restano dentro il disegno quando partono i colpi: vanno svuotati
	for i: int in VAMPE + SBUFFI:
		RenderingServer.multimesh_instance_set_transform(_rid, i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
	_mm.visible_instance_count = 0


func spara(da: Vector3, vel: Vector3, vita: float, tipo: StringName) -> int:
	var t: int = _tipo(tipo)
	if t < 0 or not (da.is_finite() and vel.is_finite()) or vita <= 0.0:
		return -1
	var k: int = _prossimo
	_prossimo = (_prossimo + 1) % _colpi
	_numero += 1
	var id: int = _numero * COLPI + k     # il posto si legge dall'id, e un id non torna mai
	_id[k] = id
	_scrivi(VAMPE + SBUFFI + k, da, vel, Vector3(vita, MAI, float(t) + _seme(id) * 0.99), Vector3(Mondo.tempo, 0.0, 0.0))
	return id


func ferma(id: int, tempo: float) -> void:
	if id < 0:
		return
	var k: int = id % COLPI
	if _id[k] != id:
		return     # il posto è già di un colpo più nuovo
	var i: int = VAMPE + SBUFFI + k
	var x: Transform3D = RenderingServer.multimesh_instance_get_transform(_rid, i)
	x.basis.z.y = clampf(tempo - x.origin.x, 0.0, x.basis.z.x)
	RenderingServer.multimesh_instance_set_transform(_rid, i, x)


func vampa(perno: Node3D, locale: Vector3, tipo: StringName) -> void:
	var t: int = _tipo(tipo)
	if t < 0 or not is_instance_valid(perno):
		return
	var k: int = _vampa_n % VAMPE
	_vampa_n += 1
	var seme: float = _seme(_vampa_n * 31 + int(Mondo.tempo * 600.0))
	var x: Transform3D = perno.global_transform
	var dove: Vector3 = x * locale
	var avanti: Vector3 = -x.basis.z.normalized()
	var grande: float = TIPI[t]["vampa"]
	_perno[k] = perno
	_locale[k] = locale
	_vampa_fino[k] = Mondo.tempo + DURATA_VAMPA
	if not _accese.has(k):
		_accese.append(k)
	_scrivi(k, dove, avanti, Vector3(DURATA_VAMPA, MAI, float(t) + seme * 0.99), Vector3(Mondo.tempo, 1.0, grande))
	# lo sbuffo di fumo sottile: uno ogni due lampi circa
	if fposmod(seme * 13.7, 1.0) < 0.55:
		var j: int = VAMPE + _sbuffo_n % SBUFFI
		_sbuffo_n += 1
		var vita: float = 0.35 + 0.3 * fposmod(seme * 5.3, 1.0)
		_scrivi(j, dove + avanti * (grande * 0.5), avanti * 22.0, Vector3(vita, MAI, float(t) + fposmod(seme * 3.1, 1.0) * 0.99),
				Vector3(Mondo.tempo, 2.0, grande))


## quanti posti sono in uso nel disegno (per le prove)
func posti() -> int:
	return _usati


## i dati grezzi di un posto (per le prove)
func dati(i: int) -> Transform3D:
	return RenderingServer.multimesh_instance_get_transform(_rid, i)


func _tipo(tipo: StringName) -> int:
	var t: int = _indice.get(tipo, -1)
	if t < 0:
		push_error("Traccianti: tipo sconosciuto «%s»" % tipo)
	return t


# un numero 0..1 ripetibile (niente randf: il replay deve rivedere le stesse forme)
func _seme(n: int) -> float:
	return fposmod(float(n) * 0.6180339887, 1.0)


func _scrivi(i: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	if i >= _usati:
		_usati = i + 1
		_mm.visible_instance_count = _usati
	RenderingServer.multimesh_instance_set_transform(_rid, i, Transform3D(a, b, c, d))


func _segui_vampe() -> void:
	var t: float = Mondo.tempo
	var n: int = _accese.size() - 1
	while n >= 0:
		var k: int = _accese[n]
		var perno: Node3D = _perno[k]
		if t > _vampa_fino[k] or not is_instance_valid(perno):
			_accese.remove_at(n)
		else:
			var x: Transform3D = perno.global_transform
			var d: Transform3D = RenderingServer.multimesh_instance_get_transform(_rid, k)
			d.basis.x = x * _locale[k]
			d.basis.y = -x.basis.z.normalized()
			RenderingServer.multimesh_instance_set_transform(_rid, k, d)
		n -= 1


func _crea_disegno() -> void:
	# il quadro: x = capo (0, 1), y = traverso (-1, 0, 1)
	var v := PackedVector3Array()
	for i: int in 2:
		for j: int in 3:
			v.append(Vector3(i, j - 1, 0.0))
	var dati_rete: Array = []
	dati_rete.resize(Mesh.ARRAY_MAX)
	dati_rete[Mesh.ARRAY_VERTEX] = v
	dati_rete[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 3, 1, 1, 3, 4, 1, 4, 2, 2, 4, 5])
	var rete := ArrayMesh.new()
	rete.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati_rete)
	var tutto := AABB(Vector3(-40000.0, -2000.0, -40000.0), Vector3(80000.0, 22000.0, 80000.0))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = rete
	_mm.instance_count = VAMPE + SBUFFI + COLPI
	_mm.visible_instance_count = 0
	_mm.custom_aabb = tutto
	_rid = _mm.get_rid()
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = _mm
	nodo.material_override = _materiale
	nodo.custom_aabb = tutto
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	nodo.top_level = true
	add_child(nodo)
