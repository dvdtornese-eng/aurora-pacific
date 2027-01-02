class_name Traccianti
extends Node3D
## Tutti i traccianti, le vampe di bocca e gli sbuffi di sparo in un disegno solo (un MultiMesh, `traccianti.gdshader`).
## Un colpo si scrive una volta quando parte: dove si trova, quanto è lungo (l'esposizione della foto), quanto rallenta e quanto
## cade li calcola lo shader da `tempo_mondo`. Solo le vampe si riscrivono, per restare sulla canna dell'aereo.
## Le posizioni sono in coordinate VERE (quelle della simulazione): lo shader toglie `origine`.
##
## Aspetto (Davide, 24/12 12:52: la prima versione, quella del 22/12): niente linee di luce. Ogni colpo lascia nell'aria una scia sottile di
## fumo che si allarga e si scioglie; il proiettile è un puntino chiaro; la vampa è un soffio.
## Navi e armi a terra (Davide, 25/12: «molto più sottili e semplici, senza fumi»): solo una linea breve e finissima, niente scia né sbuffo.
##
##   spara(da, vel, vita, tipo, chi, k, nato) -> id   vel = velocità vera del colpo (con quella dell'aereo), k = resistenza (1/m)
##   ferma(id, tempo)                      il colpo ha toccato a quell'ora del mondo: la testa si ferma, la coda la raggiunge
##   a_segno(chi, pos)                     un colpo sparato da `chi` è arrivato in `pos`: trova il suo tracciante e lo ferma lì
##   vampa(perno, locale, tipo, fra)       lampo di 1-2 fotogrammi alla bocca `locale` del nodo `perno`, che guarda -Z, fra tot secondi
##   svuota(), imposta_profilo(p)
## Qui si disegna e basta: chi colpisce chi e quando lo decide la simulazione.

## Per tipo. raggio e lungo: metà larghezza e lunghezza del proiettile che si vede in testa (m); scia: metà larghezza del fumo che lascia (m, da
## fresco è un quinto, poi si apre); resta: secondi in cui il fumo si scioglie; vampa: grandezza del soffio di luce alla bocca (m);
## brucia: secondi in cui il colpo si disegna. Dopo l'ultima raffica di un aereo in un secondo il cielo è pulito.
## tenuto in memoria con lo script: liberato alla chiusura della scena, il programma della scheda si rifà in volo
const SHADER: Shader = preload("res://effetti/traccianti/traccianti.gdshader")
const TIPI: Array[Dictionary] = [
	{"nome": &"usa_50", "raggio": 0.05, "lungo": 7.0, "scia": 0.42, "resta": 0.75, "vampa": 0.24, "brucia": 0.50},
	{"nome": &"usa_30", "raggio": 0.04, "lungo": 6.0, "scia": 0.32, "resta": 0.65, "vampa": 0.20, "brucia": 0.45},
	# [DA VERIFICARE] misure dei 7,7 e dei 20 mm giapponesi, dei 20 americani, dei 40 e dei 25 di bordo
	{"nome": &"giappone_77", "raggio": 0.04, "lungo": 6.0, "scia": 0.32, "resta": 0.65, "vampa": 0.20, "brucia": 0.45},
	{"nome": &"giappone_20", "raggio": 0.06, "lungo": 7.0, "scia": 0.45, "resta": 0.80, "vampa": 0.34, "brucia": 0.50},
	{"nome": &"usa_20", "raggio": 0.06, "lungo": 7.0, "scia": 0.45, "resta": 0.80, "vampa": 0.32, "brucia": 0.50},
	{"nome": &"contraerea_40", "raggio": 0.06, "lungo": 20.0, "scia": 0.0, "resta": 0.0, "vampa": 0.80, "brucia": 2.50},
	{"nome": &"contraerea_25", "raggio": 0.05, "lungo": 18.0, "scia": 0.0, "resta": 0.0, "vampa": 0.60, "brucia": 2.20},
	# la granata di un cannone di bordo: la si segue da chilometri, quindi il tratto è più lungo degli altri (sullo schermo lo ferma
	# CORTA_BORDO); sottile e senza fumo come quelli di bordo. Quanto vive non è `brucia`: è il suo volo (vedi granata())
	{"nome": &"granata", "raggio": 0.06, "lungo": 90.0, "scia": 0.0, "resta": 0.0, "vampa": 0.80, "brucia": 2.50},
]

const VAMPE: int = 192          # posti dell'anello delle vampe
const SBUFFI: int = 256         # posti dell'anello degli sbuffi
const COLPI: int = 2048         # posti dell'anello dei colpi
const GRANATE: int = 256        # le granate di bordo volano per secondi: un anello loro, se no i colpi fitti le cancellano a mezz'aria
const DURATA_VAMPA: float = 0.045
const DURATA_VAMPA_NAVE: float = 0.12      ## le bocche di bordo lampeggiano più a lungo: si devono vedere arrivando
const MAI: float = 1.0e6        # «fermato dopo» di chi non ha toccato niente
const G: float = 9.8
const LENTO: float = 1.0                ## velocità a cui si guardano i colpi degli aerei: 1 = quella vera, come nel vecchio gioco (Davide, 24/12)
const SBUFFO: float = 1.8               ## quanto è più grande lo sbuffo di fumo della sua vampa: più fumo che lampo (Davide, 24/12)
const TRATTI: int = 5                   ## di quanti pezzi è fatta la scia
const DI_BORDO_AEREI: int = 5           ## i primi di TIPI: gli altri sono contraerea, che si vede alla sua velocità
# la prospettiva della riga, gli stessi numeri dello shader
const PX_MIN: float = 0.9
const PX_QUOTA: float = 0.0013
const PX_MAX: float = 0.0025
const FINE_BORDO: float = 0.95
const CORTA_BORDO: float = 0.07
const DI_ALTRI: float = 0.25            ## la «classe» dei colpi che non sono di chi gioca (vedi traccianti.gdshader)
const PIENA_BORDO: float = 0.75
const LONTANO_DAL_SEGNO: float = 8.0   # un colpo a segno più lontano di così dal tracciante non è il suo (m): coi colpi «appena accanto» il punto è sulla lamiera
const NIENTE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

var giocatore: int = -1                 ## chi gioca: i suoi colpi tengono la scia anche da vicino
var _indice: Dictionary[StringName, int] = {}
var _mm: MultiMesh
var _mmg: MultiMesh             # le granate di bordo: stessa rete e stesso materiale, disegno a parte
var _granata_n: int = 0         # quante ne sono partite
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
var _prima: PackedFloat32Array = []        # da quanti secondi volava quando si è fatto vedere
var _fine: PackedFloat64Array = []
var _chi: PackedInt32Array = []
var _vita: PackedFloat32Array = []       # quanti secondi brucia
var _fermo: PackedFloat32Array = []      # dopo quanti secondi ha toccato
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
	_materiale.shader = SHADER
	_materiale.render_priority = 2   # dopo il fumo delle scie
	var misure := PackedVector4Array()
	for r: Dictionary in TIPI:
		_brucia.append(r["brucia"])
		misure.append(Vector4(r["raggio"], r["lungo"], r["scia"], r["resta"]))
	_materiale.set_shader_parameter(&"misura", misure)
	_materiale.set_shader_parameter(&"foglio", load("res://effetti/fogli/sparo.webp"))
	_id.resize(COLPI)
	_da.resize(COLPI)
	_vel.resize(COLPI)
	_k.resize(COLPI)
	_nato.resize(COLPI)
	_prima.resize(COLPI)
	_fine.resize(COLPI)
	_chi.resize(COLPI)
	_vita.resize(COLPI)
	_fermo.resize(COLPI)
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
	_granata_n = 0
	_mmg.visible_instance_count = 0


## Una granata di bordo in volo: è in `da`, va a velocità `vel` e le mancano `mancano` secondi. Si disegna come i colpi di navi e terra
## (una linea breve e sottile) finché arriva, e lì si ferma: è la causa che si vede della colonna d'acqua che segue
func granata(da: Vector3, vel: Vector3, mancano: float, nato: float = Mondo.tempo) -> void:
	if not (da.is_finite() and vel.is_finite()) or mancano <= 0.0:
		return
	var n: int = _granata_n % GRANATE
	_granata_n += 1
	# «brucia» più di quanto vola (lo shader la sbiadisce nell'ultimo terzo) e si ferma all'arrivo
	RenderingServer.multimesh_instance_set_transform(_mmg.get_rid(), n, Transform3D(da, vel,
			Vector3(mancano * 1.5, mancano, float(_indice[&"granata"]) + _seme(_granata_n * 13) * 0.99), Vector3(nato, DI_ALTRI, 0.0)))
	_mmg.visible_instance_count = mini(_granata_n, GRANATE)


## quante granate sono partite da quando si è svuotato
func granate_partite() -> int:
	return _granata_n


## `dopo`: il colpo si vede solo da quando è in volo da questi secondi (navi e terra), e da allora resta `vita`
func spara(da: Vector3, vel: Vector3, vita: float, tipo: StringName, chi: int = -1, k: float = 0.0, nato: float = Mondo.tempo, dopo: float = 0.0) -> int:
	var t: int = _tipo(tipo)
	if t < 0 or not (da.is_finite() and vel.is_finite()) or vita <= 0.0:
		return -1
	var n: int = _prossimo
	_prossimo = (_prossimo + 1) % _colpi
	_numero += 1
	var id: int = _numero * COLPI + n     # il posto si legge dall'id, e un id non torna mai
	vita = minf(vita, _brucia[t] * (0.8 + 0.4 * _seme(id * 7)))      # nessuno si spegne insieme a un altro
	if dopo > 0.0:
		da = lungo_volo(da, vel, k, dopo) + Vector3(0.0, 0.5 * G * dopo * dopo, 0.0)     # il disegno va dritto
		vel /= 1.0 + k * vel.length() * dopo
		nato += dopo
	_id[n] = id
	_prima[n] = dopo
	_da[n] = da
	_vel[n] = vel
	_k[n] = k
	_nato[n] = nato
	_fine[n] = nato + vita / (LENTO if t < DI_BORDO_AEREI else 1.0)
	_chi[n] = chi
	_vita[n] = vita
	_fermo[n] = MAI
	_scrivi(VAMPE + SBUFFI + n, da, vel, Vector3(vita, MAI, float(t) + _seme(id) * 0.99), Vector3(nato, classe_di(chi), k))
	return id


## come lo shader disegna la riga di un colpo a `distanza` metri, su uno schermo alto `altezza` punti con quel campo verticale (gradi):
## x = mezza larghezza della punta in punti, y = quanto è piena (0..1) prima di spegnersi con l'età
static func aspetto(tipo: int, distanza: float, altezza: float, campo: float) -> Vector2:
	var px1: float = 2.0 * tan(deg_to_rad(campo) * 0.5) / altezza
	var vera: float = float(TIPI[tipo]["raggio"]) / (distanza * px1)
	var minima: float = maxf(PX_MIN, PX_QUOTA * altezza) * (FINE_BORDO if tipo >= DI_BORDO_AEREI else 1.0)
	var piena: float = pow(clampf(vera / minima, 0.0, 1.0), 0.25)
	if tipo >= DI_BORDO_AEREI:
		return Vector2(minima, maxf(piena, PIENA_BORDO))
	return Vector2(clampf(vera, minima, maxf(minima, PX_MAX * altezza)), piena)


func ferma(id: int, tempo: float) -> void:
	if id < 0:
		return
	var n: int = id % COLPI
	if _id[n] != id:
		return     # il posto è già di un colpo più nuovo
	var i: int = VAMPE + SBUFFI + n
	var x: Transform3D = RenderingServer.multimesh_instance_get_transform(_rid, i)
	_fermo[n] = clampf(tempo - _nato[n], 0.0, _vita[n]) if tempo >= _nato[n] else -1.0     # arrivato prima di farsi vedere: non compare
	x.basis.z.y = _fermo[n]
	RenderingServer.multimesh_instance_set_transform(_rid, i, x)
	_fine[n] = -1.0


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
		if t < -_prima[n] or t > ora - _nato[n] + 0.12:
			continue     # non ci è ancora arrivato
		var dritto: Vector3 = _da[n] + _vel[n] / v * strada
		# i colpi tesi di navi e terra non cadono nemmeno nel nucleo: si prova con e senza
		var d: float = minf(dritto.distance_squared_to(pos), (dritto - Vector3(0.0, 0.5 * G * (t + _prima[n]) * (t + _prima[n]), 0.0)).distance_squared_to(pos))
		if d < meglio:
			meglio = d
			quale = _id[n]
			quando = _nato[n] + t
	ferma(quale, quando)
	return quale


## dove sta il proiettile secondo la simulazione (con la caduta): serve a ritrovare il colpo andato a segno. Il disegno (traccianti.gdshader) va dritto
static func lungo_volo(da: Vector3, vel: Vector3, k: float, t: float) -> Vector3:
	var kv: float = k * vel.length()
	var s: float = log(1.0 + kv * t) / kv if kv > 1e-5 else t
	return da + vel * s + Vector3(0.0, -0.5 * G * t * t, 0.0)


func vampa(perno: Node3D, locale: Vector3, tipo: StringName, fra: float = 0.0) -> void:
	var t: int = _tipo(tipo)
	if t < 0 or not is_instance_valid(perno):
		return
	var x: Transform3D = perno.global_transform
	var k: int = _accendi(Mondo.in_simulazione(x * locale), -x.basis.z.normalized(), t, fra, DURATA_VAMPA, 1.0)
	_perno[k] = perno
	_locale[k] = locale
	if not _accese.has(k):
		_accese.append(k)


## La bocca di un pezzo di nave o di terra: `dove` è in coordinate di simulazione, `verso` dove punta l'arma. Resta dov'è nata
## (una torretta non gira con lo scafo) e da lontano tiene qualche punto di schermo: si deve vedere chi spara
func vampa_fissa(dove: Vector3, verso: Vector3, tipo: StringName, fra: float = 0.0) -> void:
	var t: int = _tipo(tipo)
	if t < 0 or not (dove.is_finite() and verso.is_finite()) or verso == Vector3.ZERO:
		return
	_accese.erase(_accendi(dove, verso.normalized(), t, fra, DURATA_VAMPA_NAVE, 1.25))


# il lampo in un posto dell'anello; `classe` 1 = di bordo di un aereo, 1,25 = di nave o terra (vedi traccianti.gdshader)
func _accendi(dove: Vector3, avanti: Vector3, t: int, fra: float, dura: float, classe: float) -> int:
	var nata: float = Mondo.tempo + fra
	var k: int = _vampa_n % VAMPE
	_vampa_n += 1
	var seme: float = _seme(_vampa_n * 31 + int(Mondo.tempo * 600.0))
	var grande: float = TIPI[t]["vampa"]
	_vampa_fino[k] = nata + dura
	_scrivi(k, dove, avanti, Vector3(dura, MAI, float(t) + seme * 0.99), Vector3(nata, classe, grande))
	# lo sbuffo di fumo sottile. Solo per i lampi di adesso: lo sbuffo resta nell'aria dov'è nato. Navi e
	# terra no: sparano a decine al secondo e non si vedrebbe più nulla (Davide, 25/12)
	if fra <= 0.07 and classe <= 1.0:
		var j: int = VAMPE + _sbuffo_n % SBUFFI
		_sbuffo_n += 1
		var vita: float = 0.45 + 0.35 * fposmod(seme * 5.3, 1.0)
		_scrivi(j, dove + avanti * (grande * 0.5), avanti * 22.0, Vector3(vita, MAI, float(t) + fposmod(seme * 3.1, 1.0) * 0.99),
				Vector3(Mondo.tempo, 2.0, grande * SBUFFO))
	return k


## quanti posti sono in uso nel disegno (per le prove)
func posti() -> int:
	return _usati


## quanti traccianti si vedono in volo adesso
func in_volo() -> int:
	var q: int = 0
	for n: int in _colpi:
		q += int(_nato[n] <= Mondo.tempo and _fine[n] >= Mondo.tempo)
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


func classe_di(chi: int) -> float:
	return DI_ALTRI if giocatore >= 0 and chi != giocatore else 0.0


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
	# prima la scia di fumo (z = 0: x lungo la strada, y di traverso), poi il quadro del proiettile (z = 1), che le sta sopra: x = capo (0, 1),
	# y = traverso (-1, 0, 1). Vampe e sbuffi usano solo il secondo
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
	_mmg = MultiMesh.new()
	_mmg.transform_format = MultiMesh.TRANSFORM_3D
	_mmg.mesh = rete
	_mmg.instance_count = GRANATE
	_mmg.visible_instance_count = 0
	_mmg.custom_aabb = tutto
	var altro: MultiMeshInstance3D = nodo.duplicate() as MultiMeshInstance3D
	altro.multimesh = _mmg
	add_child(altro)
