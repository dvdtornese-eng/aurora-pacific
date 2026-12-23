class_name LuciNotte
extends MultiMeshInstance3D
## Ciò che di notte fa luce nell'aria e sull'acqua, in una chiamata sola: aloni, riflessi sul mare, fiammelle degli scarichi, fasci dei
## proiettori. Di giorno non c'è. Si riscrive tutto a ogni fotogramma, in coordinate VERE:
##   comincia()   alone(…) riflesso(…) fuoco(…) scarico(…) fascio(…)   finisci()
## Chi arriva quando i posti sono finiti resta fuori: prima le cose grandi, poi le piccole.

## tenuto in memoria con lo script: liberato alla chiusura della scena, il programma della scheda si rifà in volo
const SHADER: Shader = preload("res://effetti/notte/luci_notte.gdshader")
const NUMERI: int = 12
const FUOCO := Color(1.0, 0.42, 0.11)
const LAMPADA := Color(0.62, 0.80, 1.0)

var posti: int = 96
var _dati: PackedFloat32Array = []
var _n: int = 0


func _init() -> void:
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2.0, 2.0)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quadro
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.render_priority = 1                    # sopra il fumo: è il fuoco che lo accende
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)
	top_level = true
	visible = false
	imposta_posti(posti)


## i colori delle luci di festa di uno scenario (`ambiente.addobbi`), in luce lineare: scritti come si vedono, senza convertirli
## uscivano tutti quasi bianchi
static func addobbi(a: Dictionary) -> Array[Color]:
	var r: Array[Color] = []
	for c: String in a.get("colori", []):
		r.append(Color(c).srgb_to_linear())
	return r


func imposta_posti(quanti: int) -> void:
	posti = quanti
	multimesh.instance_count = 0
	multimesh.instance_count = quanti
	_dati.resize(quanti * NUMERI)


func comincia() -> void:
	_n = 0


func quante() -> int:
	return _n


func finisci() -> void:
	visible = _n > 0
	multimesh.visible_instance_count = _n
	if _n > 0:
		RenderingServer.multimesh_set_buffer(multimesh.get_rid(), _dati)


## un incendio: il chiarore attorno e, se sta sul mare, la striscia di luce verso chi guarda
func fuoco(pos: Vector3, raggio: float, forza: float, sul_mare: bool, colore: Color = FUOCO) -> void:
	alone(pos, raggio * 5.0, 0.42 * forza, colore)
	if sul_mare:
		riflesso(pos, raggio, 1.6 * forza, colore)


func alone(pos: Vector3, raggio: float, forza: float, colore: Color) -> void:
	_metti(0, pos, Vector3.ZERO, raggio, forza, colore)


func riflesso(pos: Vector3, raggio: float, forza: float, colore: Color) -> void:
	_metti(1, pos, Vector3.ZERO, raggio, forza, colore)


func scarico(pos: Vector3, verso: Vector3, raggio: float, forza: float) -> void:
	_metti(2, pos, verso, raggio, forza, Color.WHITE)


func fascio(pos: Vector3, verso: Vector3, raggio: float, forza: float) -> void:
	_metti(3, pos, verso, raggio, forza, LAMPADA)


func _metti(tipo: int, pos: Vector3, verso: Vector3, raggio: float, forza: float, colore: Color) -> void:
	if _n >= posti or forza <= 0.0:
		return
	var o: int = _n * NUMERI
	_dati[o] = pos.x
	_dati[o + 4] = pos.y
	_dati[o + 8] = pos.z
	_dati[o + 1] = verso.x
	_dati[o + 5] = verso.y
	_dati[o + 9] = verso.z
	_dati[o + 2] = tipo
	_dati[o + 6] = raggio
	_dati[o + 10] = forza
	_dati[o + 3] = colore.r
	_dati[o + 7] = colore.g
	_dati[o + 11] = colore.b
	_n += 1
