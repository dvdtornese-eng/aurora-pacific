class_name Traccianti
extends Node3D
## Tutti i traccianti, le vampe di bocca e gli sbuffi di sparo in un disegno solo (un MultiMesh, `traccianti.gdshader`).
## Un colpo si scrive una volta quando parte: dove si trova, quanto è lungo (l'esposizione della foto), quanto rallenta e quanto
## cade li calcola lo shader da `tempo_mondo`. Solo le vampe si riscrivono, per restare sulla canna dell'aereo.
## Le posizioni sono in coordinate VERE (quelle della simulazione): lo shader toglie `origine`.
##
## Un tracciante brucia per `brucia` secondi, non per tutta la vita del colpo: poi il colpo c'è ancora ma non si vede più, come i veri.
##
##   spara(da, vel, vita, tipo, chi, k, nato) -> id   vel = velocità vera del colpo (con quella dell'aereo), k = resistenza (1/m)
##   gemello(di, da, vel, vita, tipo, k) -> id   un tracciante in più, che si vede e basta: finisce dove finisce il colpo `di`
##   ferma(id, tempo)                      il colpo ha toccato a quell'ora del mondo: la testa si ferma, la coda la raggiunge
##   a_segno(chi, pos)                     un colpo sparato da `chi` è arrivato in `pos`: trova il suo tracciante e lo ferma lì
##   vampa(perno, locale, tipo, fra)       lampo di 1-2 fotogrammi alla bocca `locale` del nodo `perno`, che guarda -Z, fra tot secondi
##   svuota(), imposta_profilo(p)
## Qui si disegna e basta: chi colpisce chi e quando lo decide la simulazione.

## cuore e alone: colori lineari; raggio: metà larghezza dell'alone (m); espo: esposizione (s); vampa: grandezza della vampa;
## brucia: secondi di luce (0,85 s sono circa 620 metri per un .50; la contraerea si vede fino in quota).
## I .50 del giocatore sono giallo-arancio come li ha voluti Davide il 5/12. Dove non c'è un dato la riga è segnata.
const TIPI: Array[Dictionary] = [
	{"nome": &"usa_50", "cuore": Vector3(1.9, 1.40, 0.52), "alone": Vector3(1.35, 0.33, 0.02), "raggio": 0.30, "espo": 0.013, "vampa": 0.65, "brucia": 0.95},
	{"nome": &"usa_30", "cuore": Vector3(1.9, 1.40, 0.52), "alone": Vector3(1.10, 0.27, 0.016), "raggio": 0.14, "espo": 0.012, "vampa": 0.5, "brucia": 0.80},
	# [DA VERIFICARE] colori e misure dei 7,7 e dei 20 mm giapponesi, dei 20 americani, dei 40 e dei 25 di bordo
	{"nome": &"giappone_77", "cuore": Vector3(1.9, 1.5, 0.55), "alone": Vector3(1.0, 0.48, 0.015), "raggio": 0.14, "espo": 0.012, "vampa": 0.6, "brucia": 0.80},
	{"nome": &"giappone_20", "cuore": Vector3(1.9, 1.3, 0.45), "alone": Vector3(1.3, 0.34, 0.01), "raggio": 0.28, "espo": 0.015, "vampa": 1.15, "brucia": 1.00},
	{"nome": &"usa_20", "cuore": Vector3(1.9, 1.35, 0.5), "alone": Vector3(1.35, 0.30, 0.015), "raggio": 0.28, "espo": 0.014, "vampa": 1.1, "brucia": 1.00},
	{"nome": &"contraerea_40", "cuore": Vector3(1.9, 1.6, 0.8), "alone": Vector3(1.2, 0.6, 0.06), "raggio": 0.48, "espo": 0.018, "vampa": 2.4, "brucia": 9.00},
	{"nome": &"contraerea_25", "cuore": Vector3(1.9, 1.4, 0.55), "alone": Vector3(1.25, 0.4, 0.02), "raggio": 0.34, "espo": 0.016, "vampa": 1.7, "brucia": 6.00},
]

const VAMPE: int = 192          # posti dell'anello delle vampe
const SBUFFI: int = 256         # posti dell'anello degli sbuffi
const COLPI: int = 2048         # posti dell'anello dei colpi
const DURATA_VAMPA: float = 0.034
const MAI: float = 1.0e6        # «fermato dopo» di chi non ha toccato niente
const G: float = 9.8
const FILO: float = 0.6                 ## secondi che il fumo del tracciante resta nell'aria
const CEDE: float = 16.0                ## metri che cala in più nell'ultimo tratto, mentre si spegne: oltre i 400 m, dove nessuno mira più. Da dietro la caduta vera non si vede
const TRATTI: int = 5                   ## di quanti pezzi è fatto il filo
const LONTANO_DAL_SEGNO: float = 6.0   # un colpo a segno più lontano di così dal tracciante non è il suo (m)
const NIENTE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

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
var _id: PackedInt64Array = []
# i colpi in volo, per ritrovare quello che è andato a segno (stessi numeri scritti nel disegno)
var _da: PackedVector3Array = []
var _vel: PackedVector3Array = []
var _k: PackedFloat32Array = []
var _nato: PackedFloat64Array = []
var _fine: PackedFloat64Array = []
var _chi: PackedInt32Array = []
var _vita: PackedFloat32Array = []       # quanti secondi brucia
var _fermo: PackedFloat32Array = []      # dopo quanti secondi ha toccato
var _altro: PackedInt64Array = []        # il suo gemello
var _brucia: PackedFloat32Array = []     # per tipo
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
		_brucia.append(r["brucia"])
		cuori.append(Vector4(c.x, c.y, c.z, r["raggio"]))
		aloni.append(Vector4(a.x, a.y, a.z, r["espo"]))
	_materiale.set_shader_parameter(&"cuore", cuori)
	_materiale.set_shader_parameter(&"alone", aloni)
	_materiale.set_shader_parameter(&"minuti", load("res://effetti/fogli/minuti.webp"))
	_id.resize(COLPI)
	_da.resize(COLPI)
	_vel.resize(COLPI)
	_k.resize(COLPI)
	_nato.resize(COLPI)
	_fine.resize(COLPI)
	_chi.resize(COLPI)
	_vita.resize(COLPI)
	_fermo.resize(COLPI)
	_altro.resize(COLPI)
	_perno.resize(VAMPE)
	_locale.resize(VAMPE)
	_vampa_fino.resize(VAMPE)
	_crea_disegno()
	svuota()


func _enter_tree() -> void:
	# dopo che tutti hanno mosso i loro aerei e prima di disegnare
	RenderingServer.frame_pre_draw.connect(segui_vampe)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(segui_vampe)


func imposta_profilo(p: ProfiloGrafico) -> void:
	_colpi = COLPI if not p.leggero() else COLPI / 2
	svuota()


func svuota() -> void:
	_usati = 0
	_prossimo = 0
	_vampa_n = 0
	_sbuffo_n = 0
	_accese.clear()
	_perno.fill(null)
	_id.fill(-1)
	_fine.fill(-1.0)
	# i posti davanti (vampe e sbuffi) restano dentro il disegno quando partono i colpi: vanno svuotati
	for i: int in VAMPE + SBUFFI:
		RenderingServer.multimesh_instance_set_transform(_rid, i, NIENTE)
	_mm.visible_instance_count = 0


func spara(da: Vector3, vel: Vector3, vita: float, tipo: StringName, chi: int = -1, k: float = 0.0, nato: float = Mondo.tempo) -> int:
	var t: int = _tipo(tipo)
	if t < 0 or not (da.is_finite() and vel.is_finite()) or vita <= 0.0:
		return -1
	var n: int = _prossimo
	_prossimo = (_prossimo + 1) % _colpi
	_numero += 1
	var id: int = _numero * COLPI + n     # il posto si legge dall'id, e un id non torna mai
	vita = minf(vita, _brucia[t] * (0.8 + 0.4 * _seme(id * 7)))      # nessuno si spegne insieme a un altro
	_id[n] = id
	_da[n] = da
	_vel[n] = vel
	_k[n] = k
	_nato[n] = nato
	_fine[n] = nato + vita
	_chi[n] = chi
	_vita[n] = vita
	_fermo[n] = MAI
	_altro[n] = -1
	_scrivi(VAMPE + SBUFFI + n, da, vel, Vector3(vita, MAI, float(t) + _seme(id) * 0.99), Vector3(nato, 0.0, k))
	return id


func gemello(di: int, da: Vector3, vel: Vector3, vita: float, tipo: StringName, k: float) -> int:
	var id: int = spara(da, vel, vita, tipo, -2, k)
	var n: int = maxi(di, 0) % COLPI
	if id >= 0 and di >= 0 and _id[n] == di:
		_altro[n] = id
		if _fermo[n] < MAI:
			ferma(id, Mondo.tempo + _fermo[n])        # il primo ha già toccato: questo farà la stessa strada
	return id


func ferma(id: int, tempo: float) -> void:
	if id < 0:
		return
	var n: int = id % COLPI
	if _id[n] != id:
		return     # il posto è già di un colpo più nuovo
	var i: int = VAMPE + SBUFFI + n
	var x: Transform3D = RenderingServer.multimesh_instance_get_transform(_rid, i)
	_fermo[n] = clampf(tempo - _nato[n], 0.0, _vita[n])
	x.basis.z.y = _fermo[n]
	RenderingServer.multimesh_instance_set_transform(_rid, i, x)
	_fine[n] = -1.0
	var altro: int = _altro[n]
	if altro >= 0:
		_altro[n] = -1
		ferma(altro, _nato[altro % COLPI] + _fermo[n])


## La simulazione dice «colpito lì», non quale colpo: è quello di `chi` la cui strada passa più vicino a `pos` adesso.
## Restituisce il suo id, o -1 se quel colpo non era un tracciante.
func a_segno(chi: int, pos: Vector3) -> int:
	var ora: float = Mondo.tempo
	var meglio: float = LONTANO_DAL_SEGNO * LONTANO_DAL_SEGNO
	var quale: int = -1
	var quando: float = 0.0
	for n: int in mini(_colpi, maxi(_usati - VAMPE - SBUFFI, 0)):
		if _chi[n] != chi or _fine[n] < ora:
			continue
		# a che ora la sua strada passa più vicino al punto
		var v: float = _vel[n].length()
		var strada: float = (pos - _da[n]).dot(_vel[n]) / v
		var t: float = (exp(_k[n] * strada) - 1.0) / (_k[n] * v) if _k[n] > 1e-6 else strada / v
		if t < 0.0 or t > ora - _nato[n] + 0.12:
			continue     # non ci è ancora arrivato
		var d: float = lungo_volo(_da[n], _vel[n], _k[n], t, _vita[n]).distance_squared_to(pos)
		if d < meglio:
			meglio = d
			quale = _id[n]
			quando = _nato[n] + t
	ferma(quale, quando)
	return quale


## gemella della funzione dello stesso nome in traccianti.gdshader
static func lungo_volo(da: Vector3, vel: Vector3, k: float, t: float, brucia: float = 1.0e6) -> Vector3:
	var kv: float = k * vel.length()
	var s: float = log(1.0 + kv * t) / kv if kv > 1e-5 else t
	var muore: float = maxf(t / brucia - 0.55, 0.0) / 0.45
	return da + vel * s + Vector3(0.0, -0.5 * G * t * t - CEDE * muore * muore, 0.0)


func vampa(perno: Node3D, locale: Vector3, tipo: StringName, fra: float = 0.0) -> void:
	var t: int = _tipo(tipo)
	if t < 0 or not is_instance_valid(perno):
		return
	var nata: float = Mondo.tempo + fra
	var k: int = _vampa_n % VAMPE
	_vampa_n += 1
	var seme: float = _seme(_vampa_n * 31 + int(Mondo.tempo * 600.0))
	var x: Transform3D = perno.global_transform
	var dove: Vector3 = Mondo.in_simulazione(x * locale)
	var avanti: Vector3 = -x.basis.z.normalized()
	var grande: float = TIPI[t]["vampa"]
	_perno[k] = perno
	_locale[k] = locale
	_vampa_fino[k] = nata + DURATA_VAMPA
	if not _accese.has(k):
		_accese.append(k)
	_scrivi(k, dove, avanti, Vector3(DURATA_VAMPA, MAI, float(t) + seme * 0.99), Vector3(nata, 1.0, grande))
	# lo sbuffo di fumo sottile, non a ogni lampo. Solo per i lampi di adesso: lo sbuffo resta nell'aria dov'è nato
	if fra <= 0.0:
		var j: int = VAMPE + _sbuffo_n % SBUFFI
		_sbuffo_n += 1
		var vita: float = 0.35 + 0.3 * fposmod(seme * 5.3, 1.0)
		_scrivi(j, dove + avanti * (grande * 0.5), avanti * 22.0, Vector3(vita, MAI, float(t) + fposmod(seme * 3.1, 1.0) * 0.99),
				Vector3(Mondo.tempo, 2.0, grande))


## quanti posti sono in uso nel disegno (per le prove)
func posti() -> int:
	return _usati


## quanti traccianti sono ancora in volo
func in_volo() -> int:
	var q: int = 0
	for f: float in _fine:
		q += 1 if f >= Mondo.tempo else 0
	return q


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


func segui_vampe() -> void:
	var t: float = Mondo.tempo
	var n: int = _accese.size() - 1
	while n >= 0:
		var k: int = _accese[n]
		var perno: Node3D = _perno[k] if is_instance_valid(_perno[k]) else null
		if perno == null or t > _vampa_fino[k]:
			_accese.remove_at(n)
			RenderingServer.multimesh_instance_set_transform(_rid, k, NIENTE)
		else:
			var x: Transform3D = perno.global_transform
			var d: Transform3D = RenderingServer.multimesh_instance_get_transform(_rid, k)
			d.basis.x = Mondo.in_simulazione(x * _locale[k])
			d.basis.y = -x.basis.z.normalized()
			RenderingServer.multimesh_instance_set_transform(_rid, k, d)
		n -= 1


func _crea_disegno() -> void:
	# prima il filo di fumo (z = 0: x lungo la strada, y di traverso), poi il quadro del colpo, che gli sta sopra: x = capo (0, 1), y = traverso (-1, 0, 1)
	var v := PackedVector3Array()
	var lati := PackedInt32Array()
	for i: int in TRATTI + 1:
		v.append(Vector3(float(i) / TRATTI, -1.0, 0.0))
		v.append(Vector3(float(i) / TRATTI, 1.0, 0.0))
		if i < TRATTI:
			lati.append_array([i * 2, i * 2 + 2, i * 2 + 1, i * 2 + 1, i * 2 + 2, i * 2 + 3])
	for x: int in [0, 3, 1, 1, 3, 4, 1, 4, 2, 2, 4, 5]:
		lati.append(v.size() + x)
	for i: int in 2:
		for j: int in 3:
			v.append(Vector3(i, j - 1, 1.0))
	var dati_rete: Array = []
	dati_rete.resize(Mesh.ARRAY_MAX)
	dati_rete[Mesh.ARRAY_VERTEX] = v
	dati_rete[Mesh.ARRAY_INDEX] = lati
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
	nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	nodo.top_level = true
	add_child(nodo)
