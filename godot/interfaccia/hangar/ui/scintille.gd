class_name Scintille
extends Node2D
## Polvere e scintille sospese davanti alla sala: poche e lente, danno aria alla scena. Ferme quando la sala dorme; con «meno
## movimento» non ci sono. Disegnate a mano: il motore per il browser è compilato senza le particelle del processore.

const TANTE: int = 34
const POCHE: int = 16     ## profilo «leggera»

var emitting: bool = true           ## con «meno movimento» non ne nascono

var _punto_luce: GradientTexture2D = GradientTexture2D.new()
var _dove: PackedVector2Array = []
var _va: PackedVector2Array = []
var _eta: PackedFloat32Array = []
var _vita: PackedFloat32Array = []
var _grande: PackedFloat32Array = []
var _campo: Rect2 = Rect2()         ## dove nascono
var _p: float = 1.0


func _init() -> void:
	name = "Scintille"
	var sfumo: Gradient = Gradient.new()
	sfumo.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	sfumo.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_punto_luce.gradient = sfumo
	_punto_luce.fill = GradientTexture2D.FILL_RADIAL
	_punto_luce.fill_from = Vector2(0.5, 0.5)
	_punto_luce.fill_to = Vector2(1.0, 0.5)
	_punto_luce.width = 24
	_punto_luce.height = 24
	var somma: CanvasItemMaterial = CanvasItemMaterial.new()
	somma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = somma


func impagina(vista: Vector2, p: float, poche: bool) -> void:
	var quante: int = POCHE if poche else TANTE
	var campo: Rect2 = Rect2(0.0, vista.y * 0.28, vista.x, vista.y * 0.68)
	if quante == _dove.size() and campo == _campo and p == _p:
		return
	_campo = campo
	_p = p
	_dove.resize(quante)
	_va.resize(quante)
	_eta.resize(quante)
	_vita.resize(quante)
	_grande.resize(quante)
	for i: int in quante:
		_nasce(i)
		_eta[i] = randf() * _vita[i]          # al primo sguardo ce ne sono già a tutte le età
		_dove[i] += _va[i] * _eta[i]
	queue_redraw()


func _nasce(i: int) -> void:
	_dove[i] = _campo.position + Vector2(randf() * _campo.size.x, randf() * _campo.size.y)
	_va[i] = Vector2(0.4, -1.0).normalized().rotated(randf_range(-0.5, 0.5)) * randf_range(6.0, 22.0) * _p
	_eta[i] = 0.0
	_vita[i] = randf_range(4.5, 9.0)
	_grande[i] = randf_range(2.4, 9.0) * _p


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	for i: int in _dove.size():
		_eta[i] += dt
		if _eta[i] >= _vita[i]:
			_nasce(i)
		_dove[i] += _va[i] * dt
	queue_redraw()


func _draw() -> void:
	for i: int in _dove.size():
		var q: float = _eta[i] / _vita[i]
		var alfa: float = smoothstep(0.0, 0.18, q) * (1.0 - smoothstep(0.55, 1.0, q)) * 0.85
		var lato: Vector2 = Vector2(_grande[i], _grande[i])
		draw_texture_rect(_punto_luce, Rect2(_dove[i] - lato * 0.5, lato), false, Color(1.0, 0.84, 0.54, alfa))


## ferme dove sono quando la sala dorme (così lo schermo non si ridisegna); via del tutto se il movimento è stato tolto
func veglia(si: bool) -> void:
	visible = MosseUI.vive()
	emitting = MosseUI.vive()
	process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED
