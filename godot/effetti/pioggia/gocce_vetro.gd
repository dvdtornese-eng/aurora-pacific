class_name GocceVetro
extends RefCounted
## L'acqua sul vetro della cabina: arriva con la pioggia, dentro una nuvola e con gli schizzi vicini; corre all'indietro tanto più in
## fretta quanto si vola veloci; si asciuga in pochi secondi. Solo nella vista dalla cabina e solo se il modello ha il vetro.
##   fotogramma(vista, in_cabina, piove)   schizza(quanto)

## tenuto in memoria con lo script: liberato alla chiusura della scena, il programma della scheda si rifà in volo
const SHADER: Shader = preload("res://effetti/pioggia/gocce_vetro.gdshader")
const BAGNA: float = 0.55                ## al secondo, sotto il rovescio pieno
const ASCIUGA: float = 0.16
const VETRO: String = "Vetro"

var umido: float = 0.0
var _materiale: ShaderMaterial
var _vetri: Array[MeshInstance3D] = []
var _di: VistaMezzo
var _corsa: float = 0.0
var _ora: float = 0.0


func svuota() -> void:
	umido = 0.0
	_togli()


func schizza(quanto: float) -> void:
	umido = maxf(umido, clampf(quanto, 0.0, 1.0))


## i vetri coperti di gocce adesso (per le prove)
func quanti() -> int:
	return _vetri.size()


func fotogramma(vista: VistaMezzo, in_cabina: bool, piove: float) -> void:
	var dt: float = clampf(Mondo.tempo - _ora, 0.0, 0.1)
	_ora = Mondo.tempo
	umido = move_toward(umido, piove, dt * (BAGNA if piove > umido else ASCIUGA))
	if not in_cabina or umido < 0.01 or vista == null:
		_togli()
		return
	if vista != _di:
		_metti(vista)
	var v: float = vista.mezzo.vel.length()
	_corsa = fposmod(_corsa + dt * clampf(v / 160.0, 0.05, 1.4), 330.0)
	_materiale.set_shader_parameter(&"umido", umido)
	_materiale.set_shader_parameter(&"corsa", _corsa)
	_materiale.set_shader_parameter(&"svelto", clampf(v / 160.0, 0.0, 1.0))


## su un vetro finto, prima di volare (Effetti.mostra)
func mostra(casa: Node3D, dove: Vector3) -> void:
	var finto := MeshInstance3D.new()
	finto.mesh = QuadMesh.new()
	finto.material_override = _il_materiale()
	casa.add_child(finto)
	finto.global_position = Mondo.in_scena(dove)
	_materiale.set_shader_parameter(&"umido", 1.0)


func _il_materiale() -> ShaderMaterial:
	if _materiale == null:
		_materiale = ShaderMaterial.new()
		_materiale.shader = SHADER
		_materiale.render_priority = 3   # sopra fumo, fuoco e traccianti: è a mezzo metro dagli occhi
	return _materiale


func _metti(vista: VistaMezzo) -> void:
	_togli()
	_il_materiale()
	_di = vista
	for n: Node in vista.find_children(VETRO, "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_overlay = _materiale
		_vetri.append(n as MeshInstance3D)


func _togli() -> void:
	for n: MeshInstance3D in _vetri:
		if is_instance_valid(n):
			n.material_overlay = null
	_vetri.clear()
	_di = null
