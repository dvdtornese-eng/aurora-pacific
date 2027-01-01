class_name Rottami
extends Node3D
## I pezzi degli aerei che volano via: pezzi VERI del modello, tagliati prima da strumenti/effetti/frantuma.gd e tutti nella stessa
## maglia. In aria dove va ogni pezzo lo calcola lo shader dal tempo del mondo; il processore scrive una riga alla nascita e basta. I più
## grossi, quando stanno per toccare acqua, terra o una nave, li prende Jolt (fisica.gd): rimbalzano, strisciano, galleggiano. Tutti i pezzi
## dello stesso modello, di qualunque scoppio, sono UNA chiamata di disegno.
##   tipo_di(vista) -> Tipo                                  il modello tagliato di quell'aereo; null se non è stato tagliato
##   esplodi(tipo, posa, vel, seme, pezzi, spinta) -> id     ogni pezzo per conto suo
##   stacca(tipo, posa, vel, seme, pezzi) -> id              i pezzi scelti volano via insieme (un'ala intera)
##   dove(id, pezzo, tempo)                                  la posizione vera di un pezzo
##   svuota(), imposta_profilo(p)
## Pose e posizioni in coordinate VERE.

## tenuti in memoria con lo script: riletti al primo colpo della partita costavano 10 ms (molto di più sul telefono)
const SHADER: Shader = preload("res://effetti/rottami/rottami.gdshader")
const RUMORE: Texture3D = preload("res://effetti/danni/rumore.png")
const MAGLIE: String = "res://effetti/rottami/maglie/%s%s.res"
const VITA: float = 14.0                  ## s, come nel materiale
const POSTI_PC: int = 8                   ## scoppi e pezzi persi dello stesso modello insieme: il più vecchio lascia il posto
const POSTI_TELEFONO: int = 4
const SPINTA_STRAPPO: float = 0.35        ## un'ala che cede non è uno scoppio: se ne va piano
const FISICI_TELEFONO: int = 5            ## sul telefono, di ogni scoppio, i pezzi che Jolt fa rimbalzare
const QUANTI_TOCCANO: int = 8             ## di quanti pezzi, i più grossi, si vede l'arrivo in acqua o a terra
const SCATOLE: String = "res://effetti/rottami/scatole.json"      ## l'ingombro di ogni pezzo, cm: lo scrive strumenti/effetti/scatole.gd
const INSIEME: int = 31                   ## il «pezzo» di chi vola attaccato ad altri, per la fisica
const PRIMA_DI_TOCCARE: float = 7.0       ## m sopra l'acqua o la terra: da qui in giù il pezzo è di Jolt
const SI_VEDE: float = 1200.0             ## m dalla camera: più in là un pezzo è meno di un punto sullo schermo, e resta con la formula
const PRIMI: int = 11                     ## bit che stanno in un numero (vedi rottami.gdshader)

class Tipo:
	extends RefCounted
	var id: StringName
	var maglia: ArrayMesh
	var nomi: PackedStringArray
	var perni: PackedVector3Array
	var raggi: PackedFloat32Array
	var scatole: Array[AABB] = []
	var centro: Vector3
	var apertura: float
	var vernice: ShaderMaterial              ## il materiale del modello vero, da cui si prendono le texture
	var riposi: Dictionary[StringName, Transform3D] = {}      ## parti del modello: dove stanno da ferme
	var nodo: MultiMeshInstance3D
	var mm: MultiMesh
	var chi: PackedInt32Array = []           ## per posto: il numero dello scoppio
	var corpi: int = 0                       ## quanti pezzi di questo modello muove Jolt adesso
	var pieni: int = 0                       ## i pezzi che esistono davvero: chi ha due derive non ha il «timone» in mezzo (frantuma.gd)

	func tutti() -> int:
		return pieni

	func maschera(quali: PackedStringArray) -> int:
		var m: int = 0
		for q: String in quali:
			var i: int = nomi.find(q)
			m |= 1 << i if i >= 0 else 0
		return m & pieni

	func due_derive() -> bool:
		return maschera(["timone"]) == 0

class Volo:
	extends RefCounted
	var tipo: Tipo
	var nato: float
	var posa: Transform3D
	var vel: Vector3
	var seme: int
	var spinta: float
	var pezzi: int
	var insieme: bool
	var attese: Array[Array] = []            ## [ora del mondo, pezzo]: quando la formula lascia il pezzo a Jolt
	var fisici: int = 0                      ## i pezzi che Jolt ha preso

	func caso() -> int:
		return seme * 32 + roundi(spinta * 20.0)

	# i numeri di uno scoppio come li legge rottami.gdshader: a 16 bit restano esatti (sedici_bit.gd)
	func colore() -> Color:
		var ora: Vector2 = SediciBit.ora(nato)
		return Color(ora.x, ora.y, pezzi & ((1 << PRIMI) - 1), pezzi >> PRIMI)

	func liberi() -> Color:
		return Color(vel.x, vel.y, vel.z, float(-caso() if insieme else caso()))

var posti: int = POSTI_PC
var telefono: bool = false
var _tipi: Dictionary[String, Tipo] = {}
var _interi: Dictionary[String, bool] = {}      ## gli aerei mai tagliati: si avvisa una volta sola, e non finiscono fra i tipi
var _voli: Dictionary[int, Volo] = {}
var _prossimo: int = 1
var fisica: FisicaRottami = FisicaRottami.new()
static var _scatole: Dictionary = {}


func _ready() -> void:
	set_physics_process(false)
	if FisicaRottami.c_e() and get_world_3d() != null:
		fisica.spazio = get_world_3d().space


func _exit_tree() -> void:
	fisica.svuota()
	fisica.spazio = RID()


func _physics_process(_delta: float) -> void:
	fisica.passo()


func imposta_profilo(p: ProfiloGrafico) -> void:
	telefono = p.leggero()
	posti = POSTI_TELEFONO if telefono else POSTI_PC
	fisica.svuota()
	fisica.posti = FisicaRottami.POSTI_TELEFONO if telefono else FisicaRottami.POSTI_MAX
	for t: Tipo in _tipi.values():
		t.nodo.queue_free()
	_tipi.clear()
	_interi.clear()
	_voli.clear()


func svuota() -> void:
	fisica.svuota()
	_voli.clear()
	for t: Tipo in _tipi.values():
		t.chi.fill(0)
		t.mm.visible_instance_count = 0
		t.nodo.visible = false


func vivi() -> int:
	var n: int = 0
	for t: Tipo in _tipi.values():
		n += int(t.nodo.visible)
	return n


## il modello tagliato di un aereo in scena. La prima volta carica la maglia: si chiama quando l'aereo compare, non quando esplode
func tipo_di(v: VistaMezzo) -> Tipo:
	if not v is VistaAereo or v.scheda == null or v.sagoma:       # la sagoma non ha i pezzi: si riprova quando è intero
		return null
	var chiave: String = "%s|%s" % [v.scheda.id, v.mezzo.livrea]
	if not _tipi.has(chiave) and not _interi.has(chiave):
		var t: Tipo = _carica(v)
		if t == null:
			_interi[chiave] = true
		else:
			_tipi[chiave] = t
	return _tipi.get(chiave)


## la maglia tagliata giusta per il dispositivo, o l'unica che c'è: il pacchetto per il browser porta solo quelle leggere
static func via_maglia(id: StringName, leggera: bool, esiste: Callable) -> String:
	var vie: PackedStringArray = [MAGLIE % [id, "_telefono"], MAGLIE % [id, ""]]
	if not leggera:
		vie.reverse()
	return vie[0] if esiste.call(vie[0]) else vie[1]


func _carica(v: VistaMezzo) -> Tipo:
	var via: String = via_maglia(v.scheda.id, telefono, ResourceLoader.exists)
	var corpo: MeshInstance3D = v.find_child("Corpo", true, false) as MeshInstance3D
	if not ResourceLoader.exists(via) or corpo == null:
		push_warning("Rottami: «%s» non è stato tagliato (strumenti/effetti/frantuma.gd)" % v.scheda.id)
		return null
	var t: Tipo = Tipo.new()
	t.id = v.scheda.id
	t.maglia = load(via) as ArrayMesh
	t.nomi = t.maglia.get_meta(&"nomi")
	t.perni = t.maglia.get_meta(&"perni")
	t.raggi = t.maglia.get_meta(&"raggi")
	for i: int in t.raggi.size():
		t.pieni |= 1 << i if t.raggi[i] > 0.0 else 0
	if _scatole.is_empty():
		_scatole = JSON.parse_string(FileAccess.get_file_as_string(SCATOLE))
	for n: Variant in _scatole.get(String(t.id), []):
		var q: Array = n
		t.scatole.append(AABB(Vector3(q[0], q[1], q[2]) * 0.01, Vector3(q[3], q[4], q[5]) * 0.01))
	t.centro = Vector3(0.0, v.scheda.centro.y - 0.3, v.scheda.centro.z - v.scheda.misure.z * 0.18)
	t.apertura = v.scheda.misure.x
	t.vernice = corpo.get_active_material(0) as ShaderMaterial
	var modello: Node = (load(v.scheda.scena) as PackedScene).instantiate()
	for n: Node in modello.find_children("*", "MeshInstance3D", true, false):
		var posa: Transform3D = Transform3D.IDENTITY
		var p: Node = n
		while p is Node3D:
			posa = (p as Node3D).transform * posa
			p = p.get_parent()
		t.riposi[n.name] = posa
	modello.free()
	t.mm = MultiMesh.new()
	t.mm.transform_format = MultiMesh.TRANSFORM_3D
	t.mm.use_colors = true
	t.mm.use_custom_data = true
	t.mm.mesh = t.maglia
	t.mm.instance_count = posti
	t.mm.visible_instance_count = 0
	t.mm.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)      # senza, Godot la ricalcolerebbe a ogni riga scritta
	t.chi.resize(posti)
	t.nodo = MultiMeshInstance3D.new()
	t.nodo.multimesh = t.mm
	t.nodo.material_override = _materiale(t)
	t.nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.nodo.visible = false
	add_child(t.nodo)
	return t


func _materiale(t: Tipo) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER
	copia_vernice(t.vernice, m)
	var perni: PackedVector4Array = []
	for i: int in t.perni.size():
		perni.append(Vector4(t.perni[i].x, t.perni[i].y, t.perni[i].z, t.raggi[i]))
	m.set_shader_parameter(&"perni", perni)
	m.set_shader_parameter(&"centro", t.centro)
	m.set_shader_parameter(&"vita", VITA)
	return m


## le texture e i numeri della vernice vera, più il rumore degli strappi
static func copia_vernice(da: ShaderMaterial, a: ShaderMaterial) -> void:
	for nome: StringName in [&"colore", &"orm", &"normali", &"rilievo", &"ruvidita_minima", &"nitido", &"lustro", &"strumenti"]:
		var valore: Variant = da.get_shader_parameter(nome) if da != null else null
		if valore != null:
			a.set_shader_parameter(nome, valore)
	a.set_shader_parameter(&"rumore", RUMORE)


func esplodi(t: Tipo, posa: Transform3D, vel: Vector3, seme: int, pezzi: int = -1, spinta: float = 1.0) -> int:
	return _vola(t, posa, vel, seme, pezzi & t.tutti(), spinta, false)


func stacca(t: Tipo, posa: Transform3D, vel: Vector3, seme: int, pezzi: int) -> int:
	return _vola(t, posa, vel, seme, pezzi & t.tutti(), SPINTA_STRAPPO, true)


func _vola(t: Tipo, posa: Transform3D, vel: Vector3, seme: int, pezzi: int, spinta: float, insieme: bool) -> int:
	if pezzi == 0 or not posa.is_finite() or not vel.is_finite():
		return -1
	var posto: int = 0
	var piu_vecchio: float = INF
	for i: int in t.chi.size():
		var nato: float = _voli[t.chi[i]].nato if _voli.has(t.chi[i]) else -INF
		if nato < piu_vecchio:
			piu_vecchio = nato
			posto = i
	_lascia_corpi(t.chi[posto])
	_voli.erase(t.chi[posto])
	var w: Volo = Volo.new()
	w.tipo = t
	w.nato = Mondo.tempo
	w.posa = Transform3D(posa.basis.orthonormalized(), posa.origin)
	w.vel = vel
	w.seme = 1 + absi(seme) % 63          # con la spinta deve stare in 11 bit; mai zero, il segno dice se volano insieme
	w.spinta = clampf(roundf(spinta * 20.0), 0.0, 31.0) / 20.0
	while _voli.values().any(func(v: Volo) -> bool: return v.tipo == t and v.caso() == w.caso()):
		w.seme = 1 + w.seme % 63          # la fisica riconosce la riga da qui: due uguali insieme no
	w.pezzi = pezzi
	w.insieme = insieme
	var id: int = _prossimo
	_prossimo += 1
	_voli[id] = w
	t.chi[posto] = id
	t.mm.set_instance_transform(posto, w.posa)
	t.mm.set_instance_custom_data(posto, w.liberi())
	t.mm.set_instance_color(posto, w.colore())
	t.mm.visible_instance_count = maxi(t.mm.visible_instance_count, posto + 1)
	t.nodo.visible = true
	_scatola(t)
	return id


## una volta per fotogramma: passa a Jolt chi sta per toccare, scrive dove sono i suoi corpi, spegne i modelli senza pezzi in aria
func fotogramma() -> void:
	_consegna()
	_scrivi_corpi()
	for t: Tipo in _tipi.values():
		if t == null or not t.nodo.visible:
			continue
		var vivo: bool = false
		for id: int in t.chi:
			if _voli.has(id):
				var eta: float = Mondo.tempo - _voli[id].nato
				vivo = vivo or (eta >= 0.0 and eta <= VITA) or _voli[id].fisici != 0
		t.nodo.visible = vivo
		if vivo:
			_scatola(t)


# fin dove può arrivare un pezzo: la velocità dell'aereo frenata, la spinta, la caduta. In coordinate della scena
func _scatola(t: Tipo) -> void:
	var tutto: AABB = AABB()
	for id: int in t.chi:
		if not _voli.has(id):
			continue
		var w: Volo = _voli[id]
		var arrivo: Vector3 = Mondo.in_scena(w.posa.origin) + Vector3.UP * 60.0
		var a: AABB = AABB(arrivo, Vector3.ZERO).expand(arrivo + w.vel * 3.6 + Vector3.DOWN * 520.0).grow(90.0)
		tutto = a if tutto.size == Vector3.ZERO else tutto.merge(a)
	t.nodo.custom_aabb = tutto


## perno, raggio e seme con cui vola un pezzo: quelli suoi, o quelli del gruppo se vola attaccato ad altri (come nello shader)
func _dati(w: Volo, pezzo: int) -> Array:
	if not w.insieme:
		return [w.tipo.perni[pezzo], w.tipo.raggi[pezzo], MotoPezzi.seme(w.seme, pezzo)]
	var perno: Vector3 = Vector3.ZERO
	var quanti: float = 0.0
	for i: int in w.tipo.perni.size():
		if w.pezzi >> i & 1:
			perno += w.tipo.perni[i] * w.tipo.raggi[i]
			quanti += w.tipo.raggi[i]
	perno /= quanti
	var raggio: float = 0.0
	for i: int in w.tipo.perni.size():
		if w.pezzi >> i & 1:
			raggio = maxf(raggio, w.tipo.perni[i].distance_to(perno) + w.tipo.raggi[i] * 0.5)
	return [perno, raggio, MotoPezzi.seme(w.seme, 77)]


## la posizione vera del centro di un pezzo (o del gruppo con cui vola) al tempo del mondo dato; INF se non c'è più
func dove(id: int, pezzo: int, tempo: float) -> Vector3:
	if not _voli.has(id):
		return Vector3.INF
	var w: Volo = _voli[id]
	var d: Array = _dati(w, pezzo)
	var fuori: Vector3 = w.posa.basis * ((d[0] as Vector3) - w.tipo.centro)
	return w.posa * (d[0] as Vector3) + MotoPezzi.pezzo(d[2], fuori, d[1], w.vel, w.spinta, maxf(tempo - w.nato, 0.0))


## quando e dove i pezzi più grossi arrivano alla quota data: [ora del mondo, posizione, raggio] per ognuno
func arrivi(id: int, quota: float) -> Array[Array]:
	var trovati: Array[Array] = []
	if not _voli.has(id):
		return trovati
	var w: Volo = _voli[id]
	if w.posa.origin.y - quota > 420.0:
		return trovati          # in quattordici secondi non arriva giù
	var quali: Array[int] = []
	for i: int in w.tipo.perni.size():
		if w.pezzi >> i & 1:
			quali.append(i)
	quali.sort_custom(func(a: int, b: int) -> bool: return w.tipo.raggi[a] > w.tipo.raggi[b])
	for i: int in quali.slice(0, 1 if w.insieme else QUANTI_TOCCANO):
		var d: Array = _dati(w, i)
		var da: Vector3 = w.posa * (d[0] as Vector3)
		var t: float = MotoPezzi.quando_scende(d[2], w.posa.basis * ((d[0] as Vector3) - w.tipo.centro), d[1], w.vel, w.spinta, da.y - quota, VITA)
		if t > 0.0:
			var p: Vector3 = dove(id, i, w.nato + t)
			trovati.append([w.nato + t, Vector3(p.x, quota, p.z), d[1], i])
	return trovati


## chi sta per toccare: i pezzi più grossi, ognuno col momento in cui diventa un corpo. Lo chiama chi conosce il terreno (Effetti)
func aspetta(id: int, quota: float) -> void:
	if not _voli.has(id) or not fisica.spazio.is_valid() or not is_inside_tree():
		return
	var w: Volo = _voli[id]
	if w.tipo.scatole.is_empty() or w.posa.origin.y - quota > 420.0:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and Mondo.in_simulazione(camera.global_position).distance_to(w.posa.origin) > SI_VEDE:
		return
	for i: int in _grossi(w):
		var d: Array = _dati(w, i)
		var fuori: Vector3 = w.posa.basis * ((d[0] as Vector3) - w.tipo.centro)
		var alto: float = (w.posa * (d[0] as Vector3)).y - quota
		var t: float = MotoPezzi.quando_passa(d[2], fuori, d[1], w.vel, w.spinta, alto - PRIMA_DI_TOCCARE - float(d[1]), VITA)
		if t < 0.0:
			continue
		var nave: Nave = fisica.nave_a(dove(id, i, w.nato + t), 30.0)
		if nave != null:                      # sopra una nave prima: ci sono il ponte e l'isola
			t = MotoPezzi.quando_passa(d[2], fuori, d[1], w.vel, w.spinta, alto - nave.alta() - 8.0, VITA)
		w.attese.append([w.nato + t, INSIEME if w.insieme else i])


func _grossi(w: Volo) -> Array[int]:
	var quali: Array[int] = []
	for i: int in w.tipo.perni.size():
		if w.pezzi >> i & 1:
			quali.append(i)
	quali.sort_custom(func(a: int, b: int) -> bool: return w.tipo.raggi[a] > w.tipo.raggi[b])
	return quali.slice(0, 1 if w.insieme else (QUANTI_TOCCANO if not telefono else FISICI_TELEFONO))


## il pezzo l'ha preso Jolt: lo spruzzo lo fa lui, quando tocca davvero
func preso(id: int, pezzo: int) -> bool:
	return _voli.has(id) and (_voli[id].fisici >> (INSIEME if _voli[id].insieme else pezzo)) & 1 == 1


func _consegna() -> void:
	for id: int in _voli.keys():
		var w: Volo = _voli[id]
		for a: Array in w.attese.duplicate():
			if Mondo.tempo < a[0]:
				continue
			w.attese.erase(a)
			if Mondo.tempo - w.nato < VITA and _diventa_corpo(id, w, a[1]):
				w.fisici |= 1 << int(a[1])
				set_physics_process(true)


# stessa posizione, velocità e rotazione che aveva con la formula: il passaggio non si deve vedere
func _diventa_corpo(id: int, w: Volo, pezzo: int) -> bool:
	var i: int = _grossi(w)[0] if pezzo == INSIEME else pezzo
	var d: Array = _dati(w, i)
	var t: float = Mondo.tempo - w.nato
	var p: Vector3 = dove(id, i, Mondo.tempo)
	var vel: Vector3 = (dove(id, i, Mondo.tempo + 0.01) - p) / 0.01
	var g: Vector4 = MotoPezzi.giro(d[2], d[1], w.spinta, t)
	var asse: Vector3 = Vector3(g.x, g.y, g.z)
	var gira: Vector3 = asse * ((MotoPezzi.giro(d[2], d[1], w.spinta, t + 0.01).w - g.w) / 0.01)
	var scatola: AABB = w.tipo.scatole[i]
	for k: int in w.tipo.scatole.size():
		if pezzo == INSIEME and w.pezzi >> k & 1:
			scatola = scatola.merge(w.tipo.scatole[k])
	scatola.position -= d[0]
	return fisica.nuovo(id, pezzo, Transform3D(Basis(asse, g.w) * w.posa.basis, p), vel, gira, scatola, d[1], MotoPezzi.attrito(d[2]), MotoPezzi.caso(d[2], 13)) != null


# a ogni fotogramma: dove sono i corpi, per lo shader. Un pezzo che Jolt ha lasciato è finito: la formula non lo deve far ricomparire
func _scrivi_corpi() -> void:
	var resta: Dictionary[int, int] = {}
	var righe: Dictionary[Tipo, PackedVector4Array] = {}
	for c: FisicaRottami.Corpo in fisica.corpi:
		var w: Volo = _voli.get(c.chi)
		if w == null:
			continue
		resta[c.chi] = resta.get(c.chi, 0) | 1 << c.pezzo
		var posa: Transform3D = fisica.posa(c)
		var q: Quaternion = posa.basis.get_rotation_quaternion()
		var r: PackedVector4Array = righe.get(w.tipo, PackedVector4Array())
		r.append(Vector4(posa.origin.x, posa.origin.y, posa.origin.z, w.caso() * 32 + c.pezzo + 1))
		r.append(Vector4(q.x, q.y, q.z, q.w) * maxf(c.scala, 0.02))
		righe[w.tipo] = r
	for t: Tipo in _tipi.values():
		var r: PackedVector4Array = righe.get(t, PackedVector4Array())
		if r.is_empty() and t.corpi == 0:
			continue
		t.corpi = r.size() >> 1
		var m: ShaderMaterial = t.nodo.material_override
		m.set_shader_parameter(&"quanti_fisici", t.corpi)
		r.resize(FisicaRottami.POSTI_MAX * 2)
		m.set_shader_parameter(&"fisici", r)
	for id: int in _voli.keys():
		var w: Volo = _voli[id]
		var finiti: int = w.fisici & ~int(resta.get(id, 0))
		if finiti == 0:
			continue
		w.fisici &= ~finiti
		w.pezzi = 0 if w.insieme else w.pezzi & ~finiti
		w.tipo.mm.set_instance_color(w.tipo.chi.find(id), w.colore())
	if fisica.corpi.is_empty() and is_physics_processing():
		set_physics_process(false)


func _lascia_corpi(id: int) -> void:
	for c: FisicaRottami.Corpo in fisica.corpi.duplicate():
		if c.chi == id:
			fisica.lascia(c)
