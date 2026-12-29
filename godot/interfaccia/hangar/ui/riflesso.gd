class_name Riflesso
extends ColorRect
## Una lama di luce che attraversa un rettangolo una volta: tutto lo schermo quando si cambia schermata (col soffio), VOLA ogni
## tanto per chiamare il dito. Si disegna solo mentre passa: ferma non costa niente. Con «meno movimento» non c'è.

var passate: int = 0                  ## quante volte è passata (le prove le contano)
var _t: Tween = null


func _init(forza: float = 0.2, larga: float = 0.12, raggio: float = 0.0) -> void:
	name = "Riflesso"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://interfaccia/hangar/ui/riflesso.gdshader") as Shader
	m.set_shader_parameter("forza", forza)
	m.set_shader_parameter("larga", larga)
	m.set_shader_parameter("raggio", raggio)
	material = m


## `verso` 1 va da sinistra a destra, -1 al contrario
func passa(secondi: float = 0.55, verso: float = 1.0, soffio: bool = false) -> void:
	if not MosseUI.vive() or not is_inside_tree():
		return
	passate += 1
	if _t != null:
		_t.kill()
	visible = true
	var m: ShaderMaterial = material as ShaderMaterial
	m.set_shader_parameter("misura", size)
	var larga: float = m.get_shader_parameter("larga")
	var sporge: Variant = m.get_shader_parameter("sporge")          # la lama di traverso deve arrivare più in là
	var oltre: float = 0.11 if sporge == null else float(sporge)
	var da: float = -2.0 * larga - oltre
	var a: float = 1.0 + 2.0 * larga + oltre
	_t = create_tween()
	_t.tween_method(func(x: float) -> void: m.set_shader_parameter("t", x), da if verso > 0.0 else a, a if verso > 0.0 else da, secondi)
	_t.tween_callback(hide)
	if soffio:
		VitaHangar.suona(self, &"ui_passa")
