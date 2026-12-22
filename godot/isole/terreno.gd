class_name TerrenoIsole
extends Node3D
## Il terreno a riquadri (albero a quattro rami): piastrelle piccole vicino alla camera, grandi lontano, tutte con la
## stessa maglia e un bordo verso il basso («gonna») che chiude le fessure. La quota la mette lo shader leggendo la mappa.
## Sott'acqua non si disegna niente: il mare è opaco e il fondo lo colora lui.


## un albero di piastrelle: il dettaglio di un'isola, oppure la corona dell'atollo
class Strato:
	var griglia: GrigliaQuote
	var materiale: ShaderMaterial
	var lato: float
	var celle: int
	var passo_min: float = 4.0
	var maglia: ArrayMesh
	var estremi: Dictionary[Vector3i, Vector2] = {}
	## solo per la corona: i riquadri (livello, colonna, riga) che hanno qualcosa fuori dall'acqua
	var occupati: Dictionary[Vector3i, bool] = {}


## quante volte il proprio lato deve distare una piastrella per non essere spezzata
const VICINANZA: Dictionary[StringName, float] = {&"ultra": 2.2, &"high": 1.5, &"medium": 1.3, &"low": 1.0, &"mobile": 1.05, &"web": 0.9}
## sotto questa quota la piastrella è tutta coperta dal mare
const SCARTA := -1.2
## i riquadri dell'elenco «affiora» sono a questo livello (64 x 64)
const LIVELLO_CORONA := 6

var _strati: Array[Strato] = []
var _k: float = 2.0
var _usate: Dictionary[Vector4i, MeshInstance3D] = {}
var _ultima := Vector3(1e9, 0, 0)


func aggiungi_isola(g: GrigliaQuote, m: ShaderMaterial) -> void:
	var s := Strato.new()
	s.griglia = g
	s.materiale = m
	s.lato = maxi(g.nx, g.nz) * g.passo
	_strati.append(s)


func aggiungi_corona(g: GrigliaQuote, m: ShaderMaterial, affiora: Array) -> void:
	var s := Strato.new()
	s.griglia = g
	s.materiale = m
	s.lato = maxi(g.nx, g.nz) * g.passo
	for c: Array in affiora:
		for liv: int in LIVELLO_CORONA + 1:
			s.occupati[Vector3i(liv, int(c[0]) >> (LIVELLO_CORONA - liv), int(c[1]) >> (LIVELLO_CORONA - liv))] = true
	_strati.append(s)


func imposta_profilo(p: ProfiloGrafico) -> void:
	_k = VICINANZA.get(p.nome, VICINANZA[p.come()])
	var telefono: bool = p.leggero()
	for s: Strato in _strati:
		var corona: bool = not s.occupati.is_empty()
		s.celle = 16 if corona else (24 if telefono else 32)
		s.passo_min = (p.terreno_passo * 2.0) if corona else p.terreno_passo * 0.85
		s.maglia = griglia(s.celle)
		s.materiale.set_shader_parameter(&"gonna_celle", float(s.celle))
	for m: MeshInstance3D in _usate.values():
		m.queue_free()
	_usate.clear()
	_ultima = Vector3(1e9, 0, 0)


## `occhio` in coordinate vere
func aggiorna(occhio: Vector3) -> void:
	if occhio.distance_squared_to(_ultima) < 100.0 or _strati.is_empty() or _strati[0].maglia == null:
		return
	_ultima = occhio
	var volute: Dictionary[Vector4i, bool] = {}
	for i: int in _strati.size():
		_spezza(i, 0, 0, 0, occhio, volute)
	for chiave: Vector4i in _usate.keys():
		if not volute.has(chiave):
			_usate[chiave].queue_free()
			_usate.erase(chiave)
	for chiave: Vector4i in volute:
		if not _usate.has(chiave):
			_usate[chiave] = _piastrella(chiave)
	# da alta quota lo shader alza la terra lontana insieme al mare: il riquadro che decide se disegnarla la segue
	for chiave: Vector4i in _usate:
		var m: MeshInstance3D = _usate[chiave]
		var r: AABB = MagliaMare.riquadro_alzato(-40.0, 20.0, Vector2(m.position.x, m.position.z), m.scale.x, occhio)
		if not r.is_equal_approx(m.custom_aabb):
			m.custom_aabb = r


## quante piastrelle e quanti triangoli ci sono adesso (serve alla prova)
func conta() -> Vector2i:
	var t: int = 0
	for chiave: Vector4i in _usate:
		var c: int = _strati[chiave.x].celle
		t += c * c * 2 + c * 8
	return Vector2i(_usate.size(), t)


## chiave: strato, livello, colonna, riga
func _spezza(strato: int, liv: int, i: int, j: int, occhio: Vector3, volute: Dictionary[Vector4i, bool]) -> void:
	var s: Strato = _strati[strato]
	var lungo: float = s.lato / float(1 << liv)
	var x: float = s.griglia.x0 + i * lungo
	var z: float = s.griglia.z0 + j * lungo
	if x >= s.griglia.x0 + s.griglia.nx * s.griglia.passo or z >= s.griglia.z0 + s.griglia.nz * s.griglia.passo:
		return
	if not s.occupati.is_empty() and liv <= LIVELLO_CORONA and not s.occupati.has(Vector3i(liv, i, j)):
		return
	var e := Vector2(SCARTA, 14.0)
	# i quadrati grandi si spezzano sempre: i campioni potrebbero saltare una striscia di terra
	if lungo < 700.0 and s.occupati.is_empty():
		var chiave := Vector3i(liv, i, j)
		if not s.estremi.has(chiave):
			s.estremi[chiave] = s.griglia.estremi(x, z, lungo)
		e = s.estremi[chiave]
		if e.y < SCARTA:
			return
	var vicino := Vector3(clampf(occhio.x, x, x + lungo), clampf(occhio.y, e.x, e.y), clampf(occhio.z, z, z + lungo))
	if (lungo >= 700.0 and s.occupati.is_empty()) or (occhio.distance_to(vicino) < lungo * _k and lungo / s.celle > s.passo_min * 1.01):
		for q: int in 4:
			_spezza(strato, liv + 1, i * 2 + (q & 1), j * 2 + (q >> 1), occhio, volute)
	else:
		volute[Vector4i(strato, liv, i, j)] = true


func _piastrella(chiave: Vector4i) -> MeshInstance3D:
	var s: Strato = _strati[chiave.x]
	var lungo: float = s.lato / float(1 << chiave.y)
	var m := MeshInstance3D.new()
	m.mesh = s.maglia
	m.material_override = s.materiale
	m.position = Vector3(s.griglia.x0 + chiave.z * lungo, 0.0, s.griglia.z0 + chiave.w * lungo)
	m.scale = Vector3(lungo, 1.0, lungo)
	m.custom_aabb = AABB(Vector3(0.0, -40.0, 0.0), Vector3(1.0, 60.0, 1.0))
	# il terreno è piatto: la sua ombra non serve, e costerebbe un altro giro di triangoli
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## griglia unitaria 0..1 con la gonna: i vertici della gonna hanno y = -1, lo shader li abbassa (serve anche a TerrenoAlto)
static func griglia(c: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for j: int in c + 1:
		for i: int in c + 1:
			v.append(Vector3(float(i) / c, 0.0, float(j) / c))
	for j: int in c:
		for i: int in c:
			var a: int = j * (c + 1) + i
			var b: int = a + c + 1
			idx.append_array([a, a + 1, b, a + 1, b + 1, b])
	var bordo: Array[int] = []
	for i: int in c:
		bordo.append(i)
	for i: int in c:
		bordo.append(i * (c + 1) + c)
	for i: int in c:
		bordo.append(c * (c + 1) + c - i)
	for i: int in c:
		bordo.append((c - i) * (c + 1))
	var primo: int = v.size()
	for b: int in bordo:
		v.append(v[b] + Vector3(0.0, -1.0, 0.0))
	for k: int in bordo.size():
		var k2: int = (k + 1) % bordo.size()
		idx.append_array([bordo[k], primo + k, bordo[k2], bordo[k2], primo + k, primo + k2])
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = v
	dati[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return am
