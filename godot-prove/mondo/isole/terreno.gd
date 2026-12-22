class_name TerrenoIsole
extends Node3D
## Il terreno a riquadri (albero a quattro rami): piastrelle piccole vicino alla camera, grandi lontano, tutte con la
## stessa maglia di `celle` x `celle` e un bordo verso il basso («gonna») che chiude le fessure tra misure diverse.
## La quota la mette lo shader leggendo la mappa.

## quante volte il proprio lato deve distare una piastrella per non essere spezzata (dettaglio con la distanza)
const VICINANZA: Dictionary[StringName, float] = {&"ultra": 2.8, &"high": 2.2, &"medium": 1.8, &"low": 1.4, &"mobile": 1.5}
## sotto questa quota massima la piastrella è mare aperto e non si disegna
const SCARTA := -28.0

var _aree: Array[DatiIsole] = []
var _materiali: Array[ShaderMaterial] = []
var _maglia: ArrayMesh
var _celle: int = 48
var _passo: float = 4.0
var _k: float = 2.2
var _usate: Dictionary[Vector4i, MeshInstance3D] = {}
var _estremi: Dictionary[Vector4i, Vector2] = {}
var _ultima := Vector3(1e9, 0, 0)


func prepara(aree: Array[DatiIsole], materiali: Array[ShaderMaterial]) -> void:
	_aree = aree
	_materiali = materiali


func imposta_profilo(p: ProfiloGrafico) -> void:
	_passo = p.terreno_passo
	_k = VICINANZA.get(p.nome, 2.0)
	_celle = 64 if _passo <= 2.0 else (48 if _passo <= 4.0 else (40 if _passo <= 6.0 else 32))
	_maglia = _griglia(_celle)
	for m: MeshInstance3D in _usate.values():
		m.queue_free()
	_usate.clear()
	_ultima = Vector3(1e9, 0, 0)


func aggiorna(occhio: Vector3) -> void:
	if _maglia == null or occhio.distance_squared_to(_ultima) < 100.0:
		return
	_ultima = occhio
	var volute: Dictionary[Vector4i, bool] = {}
	for i: int in _aree.size():
		_spezza(i, 0, 0, 0, occhio, volute)
	for chiave: Vector4i in _usate.keys():
		if not volute.has(chiave):
			_usate[chiave].queue_free()
			_usate.erase(chiave)
	for chiave: Vector4i in volute:
		if not _usate.has(chiave):
			_usate[chiave] = _piastrella(chiave)


## chiave: area, livello, colonna, riga
func _spezza(area: int, liv: int, i: int, j: int, occhio: Vector3, volute: Dictionary[Vector4i, bool]) -> void:
	var a: DatiIsole = _aree[area]
	var lungo: float = a.lato / float(1 << liv)
	var x: float = a.x0 + i * lungo
	var z: float = a.z0 + j * lungo
	var chiave := Vector4i(area, liv, i, j)
	if not _estremi.has(chiave):
		_estremi[chiave] = a.estremi(x, z, lungo) if lungo < 1700.0 else Vector2(DatiIsole.FONDO, 900.0)
	var e: Vector2 = _estremi[chiave]
	if e.y < SCARTA:
		return
	var vicino := Vector3(clampf(occhio.x, x, x + lungo), clampf(occhio.y, e.x, e.y), clampf(occhio.z, z, z + lungo))
	if liv < 2 or (occhio.distance_to(vicino) < lungo * _k and lungo / _celle > _passo * 1.01):
		for q: int in 4:
			_spezza(area, liv + 1, i * 2 + (q & 1), j * 2 + (q >> 1), occhio, volute)
	else:
		volute[chiave] = true


func _piastrella(chiave: Vector4i) -> MeshInstance3D:
	var a: DatiIsole = _aree[chiave.x]
	var lungo: float = a.lato / float(1 << chiave.y)
	var m := MeshInstance3D.new()
	m.mesh = _maglia
	m.material_override = _materiali[chiave.x]
	m.position = Vector3(a.x0 + chiave.z * lungo, 0.0, a.z0 + chiave.w * lungo)
	m.scale = Vector3(lungo, 1.0, lungo)
	var e: Vector2 = _estremi[chiave]
	m.custom_aabb = AABB(Vector3(0.0, e.x - 30.0, 0.0), Vector3(1.0, e.y - e.x + 60.0, 1.0))
	m.set_instance_shader_parameter(&"gonna", lungo / _celle * 1.2 + 0.6)
	add_child(m)
	return m


## griglia unitaria 0..1 con la gonna: i vertici della gonna hanno y = -1, lo shader li abbassa
func _griglia(c: int) -> ArrayMesh:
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
