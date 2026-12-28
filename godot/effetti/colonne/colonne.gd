class_name Colonne
extends Node3D
## Ciò che si vede da molto lontano e dura minuti: colonne di fumo, sbarramenti contraerei. Tutti gli esemplari di una ricetta di
## RicetteScoppi.LUNGHE stanno in un disegno solo, quindi una chiamata sola, che siano uno o dodici.
##   accendi(chi, pos, scala, gia_da)   gia_da = secondi che brucia già: a missione iniziata la colonna è già alta
##   spegni(chi)                        non nasce più niente, quello che c'è finisce la sua vita
##   sposta(chi, pos)                   chi brucia si muove (una nave): la colonna gli va dietro
##   acceso(chi), quanti(), svuota(), imposta_profilo(p), imposta_camera(c), fotogramma()
## Posizioni in coordinate VERE. Le righe si scrivono una volta: poi lavora solo lo shader.

const RIORDINA: float = 3.0              ## s: ogni quanto si guarda se è cambiato chi sta dietro e chi davanti
const SEGUE: float = 6.0                 ## m: di quanto si deve muovere chi brucia perché la colonna gli vada dietro

class Esemplare:
	var pos: Vector3
	var scala: float
	var righe: PackedFloat32Array
	var nato: float
	var libero_da: float = INF

var scoppi: Scoppi
var _nome: StringName
var _massimo: int
var _strati: int
var _righe: int
var _nodo: MultiMeshInstance3D
var _camera: Camera3D
var _accesi: Dictionary[int, Esemplare] = {}
var _ordine: Array[int] = []
var _guarda_a: float = 0.0


func _init(nome: StringName, massimo: int) -> void:
	_nome = nome
	_massimo = massimo
	_strati = (RicetteScoppi.LUNGHE[nome]["strati"] as Array).size()
	_righe = RicetteScoppi.LUNGHE[nome]["righe"]


## dopo Scoppi.imposta_profilo, che butta i disegni vecchi
func imposta_profilo(_p: ProfiloGrafico) -> void:
	_nodo = scoppi.disegno_lungo(_nome, _massimo)
	_nodo.visible = false
	_scrivi()


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func svuota() -> void:
	_accesi.clear()
	_guarda_a = 0.0
	_scrivi()


func quanti() -> int:
	return _accesi.size()


func acceso(chi: int) -> bool:
	return _accesi.has(chi) and _accesi[chi].libero_da == INF


func accendi(chi: int, pos: Vector3, scala: float = 1.0, gia_da: float = 0.0) -> void:
	if acceso(chi) or not pos.is_finite() or _nodo == null:
		return
	if not _accesi.has(chi) and _accesi.size() >= _massimo:
		_accesi.erase(_ordine[0])            # il più lontano lascia il posto
	var e := Esemplare.new()
	e.pos = pos
	e.scala = scala
	e.nato = Mondo.tempo
	e.righe = scoppi.righe(_nome, pos, scala, gia_da)
	_accesi[chi] = e
	_scrivi()


## chi brucia si è mosso (una nave): tutta la colonna lo segue, a piccoli passi che da lontano non si vedono
func sposta(chi: int, pos: Vector3) -> void:
	if not acceso(chi):
		return
	var e: Esemplare = _accesi[chi]
	var di: Vector3 = pos - e.pos
	if Vector2(di.x, di.z).length_squared() < SEGUE * SEGUE:
		return
	e.pos = pos
	for i: int in _righe:
		e.righe[i * Scoppi.NUMERI] += di.x
		e.righe[i * Scoppi.NUMERI + 8] += di.z
	_scrivi()


func spegni(chi: int) -> void:
	if not acceso(chi):
		return
	var e: Esemplare = _accesi[chi]
	e.libero_da = Mondo.tempo
	for i: int in _righe:
		var o: int = i * Scoppi.NUMERI
		var vita: float = e.righe[o + 10]
		var da: float = Mondo.tempo - e.righe[o + 3]
		if da < 0.0:
			e.righe[o + 10] = 0.0            # non era ancora nata: non nasce
			continue
		e.righe[o + 3] += floorf(da / vita) * vita
		e.righe[o + 16] += _strati           # lo stesso strato, ma senza rinascita
		e.libero_da = maxf(e.libero_da, e.righe[o + 3] + vita)
	_scrivi()


func fotogramma() -> void:
	if _accesi.is_empty() or (Mondo.tempo < _guarda_a and Mondo.tempo > _guarda_a - RIORDINA - 0.1):
		return
	_guarda_a = Mondo.tempo + RIORDINA
	var prima: Array[int] = _ordine.duplicate()
	for chi: int in _accesi.keys():
		if _accesi[chi].libero_da <= Mondo.tempo:
			_accesi.erase(chi)
	_metti_in_ordine()
	if _ordine != prima:
		_scrivi()


# dal più lontano al più vicino: dentro un disegno Godot non riordina niente
func _metti_in_ordine() -> void:
	var occhio: Vector3 = Mondo.in_simulazione(_camera.global_position) if _camera != null and _camera.is_inside_tree() else Vector3.ZERO
	_ordine.assign(_accesi.keys())
	_ordine.sort_custom(func(a: int, b: int) -> bool: return _accesi[a].pos.distance_squared_to(occhio) > _accesi[b].pos.distance_squared_to(occhio))


func _scrivi() -> void:
	if _nodo == null or not is_instance_valid(_nodo):
		return
	_metti_in_ordine()
	var tutte := PackedFloat32Array()
	for chi: int in _ordine:
		tutte.append_array(_accesi[chi].righe)
	tutte.resize(_massimo * _righe * Scoppi.NUMERI)
	RenderingServer.multimesh_set_buffer(_nodo.multimesh.get_rid(), tutte)
	_nodo.multimesh.visible_instance_count = _accesi.size() * _righe
	_nodo.visible = not _accesi.is_empty()
