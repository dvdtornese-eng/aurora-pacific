class_name TerrenoAlto
extends Node3D
## Il terreno di un'isola alta e grande (Oahu): un solo albero a quattro rami su tutta la mappa, piastrelle tutte con la
## stessa maglia e una «gonna» contro le fessure. Si spezza dove si è vicini o dove la forma vera si allontana troppo da
## quella della piastrella (errore cotto in `albero.bin`): i triangoli vanno sulle creste, non sulla pianura né sul mare.
## Le aree fitte (colori a pochi metri) usano il loro materiale nelle piastrelle che vi stanno dentro per intero.

## per profilo: celle per lato, quante volte il lato per spezzare comunque, errore ammesso (radianti)
const SCELTE: Dictionary[StringName, Array] = {
	&"ultra": [32, 1.0, 0.0060], &"high": [24, 0.85, 0.0085], &"medium": [24, 0.7, 0.0100],
	&"low": [16, 0.7, 0.0120], &"mobile": [16, 0.75, 0.0090],
	&"web": [16, 0.65, 0.0110],
}
## sotto questa quota la piastrella è tutta coperta dal mare
const SCARTA := -0.75
## entro questa distanza le piastrelle si spezzano fino a stare dentro le aree fitte
const FINO_ALLE_AREE := 6000.0
const LATO_AREE := 2048.0
## le piastrelle di costa hanno la maglia due volte più fitta quando le celle normali sono più larghe di così (le quote
## sono a 32 m): senza, la riva lontana è fatta di scalini
const CELLA_COSTA := 40.0
## entro questa distanza (e sotto questa quota) la riva delle aree con le quote fini ha la maglia più fitta di tutte
const RIVA_VICINA := 900.0
const RIVA_LONTANA := 2500.0
## sopra questa quota minima (della piastrella e delle vicine) non serve lo scarto del mare nello shader: vedi ASCIUTTO in
## oahu.gdshader, che ha lo stesso numero
const ASCIUTTA := 1.0

var _shader_asciutto: Shader
var _gemelli: Dictionary[ShaderMaterial, ShaderMaterial] = {}
var _x0: float
var _z0: float
var _lato: float
var _livelli: int
var _albero: PackedByteArray
var unita := 0.1                                 ## metri per ogni unità dei numeri di `albero.bin`
var _primo: PackedInt32Array = []                ## per livello: dove cominciano i suoi nodi
var _largo: ShaderMaterial
var _aree: Array[Rect2] = []
var _materiali_aree: Array[ShaderMaterial] = []
var _celle: int = 16
var _k: float = 1.0
var _errore: float = 0.01
var _maglia: ArrayMesh
var _maglia_costa: ArrayMesh
var _maglia_riva: ArrayMesh
var _rive: Array[Rect2] = []                      ## dove le quote sono fini: lì la riva vicina ha la maglia quattro volte più fitta
var _triangoli: int = 0
var _usate: Dictionary[Vector3i, MeshInstance3D] = {}
var _ultima := Vector3(1e9, 0, 0)


func prepara(x0: float, z0: float, lato: float, livelli: int, albero: PackedByteArray, largo: ShaderMaterial) -> void:
	_x0 = x0
	_z0 = z0
	_lato = lato
	_livelli = livelli
	_albero = albero
	_largo = largo
	var fino: int = 0
	for liv: int in livelli:
		_primo.append(fino)
		fino += (1 << liv) * (1 << liv)


func aggiungi_area(r: Rect2, m: ShaderMaterial) -> void:
	_aree.append(r)
	_materiali_aree.append(m)


func aggiungi_riva_fine(r: Rect2) -> void:
	_rive.append(r)


func imposta_profilo(p: ProfiloGrafico) -> void:
	var s: Array = SCELTE.get(p.nome, SCELTE[p.come()])
	_celle = s[0]
	_k = s[1]
	_errore = s[2]
	_maglia = TerrenoIsole.griglia(_celle)
	_maglia_costa = TerrenoIsole.griglia(_celle * 2)
	_maglia_riva = TerrenoIsole.griglia(_celle * 4)
	for m: ShaderMaterial in [_largo] + _materiali_aree:
		m.set_shader_parameter(&"celle", float(_celle))
	_gemelli.clear()                          # copiano i parametri: si rifanno con quelli nuovi
	for t: MeshInstance3D in _usate.values():
		t.queue_free()
	_usate.clear()
	_triangoli = 0
	_ultima = Vector3(1e9, 0, 0)


## `occhio` in coordinate vere
func aggiorna(occhio: Vector3) -> void:
	if _maglia == null or occhio.distance_squared_to(_ultima) < 100.0 * 100.0:
		return
	_ultima = occhio
	var volute: Dictionary[Vector3i, bool] = {}
	_spezza(0, 0, 0, occhio, volute)
	for chiave: Vector3i in _usate.keys():
		if not volute.has(chiave):
			_triangoli -= int(_usate[chiave].get_meta(&"triangoli"))
			_usate[chiave].queue_free()
			_usate.erase(chiave)
	for chiave: Vector3i in volute:
		if not _usate.has(chiave):
			_usate[chiave] = _piastrella(chiave)
	_infittisci(occhio)
	_alza_riquadri(occhio)


## quante piastrelle e quanti triangoli ci sono adesso tutto attorno (serve alla prova)
func conta() -> Vector2i:
	return Vector2i(_usate.size(), _triangoli)


## quota minima, massima ed errore di un nodo, in metri
func _nodo(liv: int, i: int, j: int) -> Vector3:
	var o: int = (_primo[liv] + j * (1 << liv) + i) * 6
	return Vector3(_albero.decode_s16(o), _albero.decode_s16(o + 2), _albero.decode_s16(o + 4)) * unita


func _spezza(liv: int, i: int, j: int, occhio: Vector3, volute: Dictionary[Vector3i, bool]) -> void:
	var n: Vector3 = _nodo(liv, i, j)
	if n.y < SCARTA:
		return
	var lungo: float = _lato / float(1 << liv)
	var x: float = _x0 + i * lungo
	var z: float = _z0 + j * lungo
	if liv < _livelli - 1:
		var vicino := Vector3(clampf(occhio.x, x, x + lungo), clampf(occhio.y, n.x, n.y), clampf(occhio.z, z, z + lungo))
		var d: float = occhio.distance_to(vicino)
		var spezza: bool = d < lungo * _k or n.z > d * _errore
		if not spezza and lungo > LATO_AREE and d < FINO_ALLE_AREE:
			var mio := Rect2(x, z, lungo, lungo)
			for r: Rect2 in _aree:
				spezza = spezza or r.intersects(mio)
		if spezza:
			for q: int in 4:
				_spezza(liv + 1, i * 2 + (q & 1), j * 2 + (q >> 1), occhio, volute)
			return
	volute[Vector3i(liv, i, j)] = true


func _piastrella(chiave: Vector3i) -> MeshInstance3D:
	var lungo: float = _lato / float(1 << chiave.x)
	var da := Vector2(_x0 + chiave.y * lungo, _z0 + chiave.z * lungo)
	var n: Vector3 = _nodo(chiave.x, chiave.y, chiave.z)
	var m := MeshInstance3D.new()
	var costa: bool = n.x < 0.0 and n.y > 0.0 and lungo / _celle > CELLA_COSTA
	m.mesh = _maglia_costa if costa else _maglia
	var quante: int = _celle * (2 if costa else 1)
	m.set_meta(&"triangoli", quante * quante * 2 + quante * 8)
	_triangoli += quante * quante * 2 + quante * 8
	m.material_override = _largo
	for k: int in _aree.size():
		if _aree[k].encloses(Rect2(da, Vector2(lungo, lungo))):
			m.material_override = _materiali_aree[k]
	if _asciutta(chiave):
		m.material_override = _gemello(m.material_override as ShaderMaterial)
	m.position = Vector3(da.x, 0.0, da.y)
	m.scale = Vector3(lungo, 1.0, lungo)
	var sotto: float = n.x - lungo / _celle * 0.5 - 4.0
	m.custom_aabb = AABB(Vector3(0.0, sotto, 0.0), Vector3(1.0, n.y + 2.0 - sotto, 1.0))
	m.set_meta(&"quote", Vector2(sotto, n.y + 2.0))
	# le ombre delle creste sono cotte: un giro di ombre del motore su 60 km costerebbe troppo
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## la linea dell'acqua la disegnano i triangoli: con celle di 40 m si vede a spezzoni. Presso chi guarda, dove le quote sono
## fini, le piastrelle di costa passano a celle di 10 m; più in là a 20 m
func _infittisci(occhio: Vector3) -> void:
	if _rive.is_empty():
		return
	for chiave: Vector3i in _usate:
		var m: MeshInstance3D = _usate[chiave]
		var lungo: float = _lato / float(1 << chiave.x)
		var r := Rect2(m.position.x, m.position.z, lungo, lungo)
		var n: Vector3 = _nodo(chiave.x, chiave.y, chiave.z)
		if n.x >= 0.0 or n.y <= 0.0 or not _rive.any(func(a: Rect2) -> bool: return a.encloses(r)):
			continue
		var d: float = Vector2(occhio.x, occhio.z).distance_to(Vector2(occhio.x, occhio.z).clamp(r.position, r.end))
		var lontano: float = maxf(d, occhio.y)
		var di_suo: int = 2 if lungo / _celle > CELLA_COSTA else 1       # com'è nata la piastrella: da lontano resta così
		var volte: int = 4 if lontano < RIVA_VICINA else (2 if lontano < RIVA_LONTANA else di_suo)
		if int(m.get_meta(&"volte", di_suo)) == volte:
			continue
		m.set_meta(&"volte", volte)
		m.mesh = _maglia_riva if volte == 4 else (_maglia_costa if volte == 2 else _maglia)
		var quante: int = _celle * volte
		_triangoli -= int(m.get_meta(&"triangoli"))
		m.set_meta(&"triangoli", quante * quante * 2 + quante * 8)
		_triangoli += quante * quante * 2 + quante * 8


## tutta la piastrella e una cornice attorno (lo shader può leggere una cella più in là) stanno sopra il mare. La cornice è
## di un quarto di piastrella: si guardano i nodi due livelli più fini (per le più piccole, le vicine intere)
func _asciutta(chiave: Vector3i) -> bool:
	var liv: int = mini(chiave.x + 2, _livelli - 1)
	var parti: int = 1 << (liv - chiave.x)
	var lati: int = 1 << liv
	for j: int in range(maxi(chiave.z * parti - 1, 0), mini((chiave.z + 1) * parti + 1, lati)):
		for i: int in range(maxi(chiave.y * parti - 1, 0), mini((chiave.y + 1) * parti + 1, lati)):
			if _nodo(liv, i, j).x < ASCIUTTA:
				return false
	return true


## lo stesso materiale con lo shader senza `discard` (un solo shader in più per tutta l'isola)
func _gemello(m: ShaderMaterial) -> ShaderMaterial:
	if not _gemelli.has(m):
		if _shader_asciutto == null:
			_shader_asciutto = Shader.new()
			_shader_asciutto.code = m.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define ASCIUTTO")
		var g := ShaderMaterial.new()
		g.shader = _shader_asciutto
		for u: Dictionary in m.shader.get_shader_uniform_list():
			g.set_shader_parameter(u["name"], m.get_shader_parameter(u["name"]))
		_gemelli[m] = g
	return _gemelli[m]


## da alta quota lo shader alza la terra lontana insieme al mare: il riquadro che decide se disegnarla la segue
func _alza_riquadri(occhio: Vector3) -> void:
	for chiave: Vector3i in _usate:
		var m: MeshInstance3D = _usate[chiave]
		var quote: Vector2 = m.get_meta(&"quote")
		var lungo: float = _lato / float(1 << chiave.x)
		var r: AABB = MagliaMare.riquadro_alzato(quote.x, quote.y, Vector2(m.position.x, m.position.z), lungo, occhio)
		if not r.is_equal_approx(m.custom_aabb):
			m.custom_aabb = r
