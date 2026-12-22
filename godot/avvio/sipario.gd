class_name Sipario
extends CanvasLayer
## Il nero fra una scena e l'altra: copre il caricamento, così non si vede mai una scena a metà.

const SECONDI: float = 0.35
const MARGINE: float = 28.0             ## punti liberi ai lati della scritta: su un telefono in piedi una riga lunga va a capo

## i tocchi passano a chi sta sotto. Nel taglio dentro una missione serve: chi appoggia il pollice mentre è nero deve ritrovarsi lo stick
## in mano quando si riapre. Se il nero si tiene il «giù», ogni trascinamento dopo non vale niente finché il dito non si stacca
var lascia_passare: bool = false

var _moto: Tween

@onready var _nero: ColorRect = _trova_il_nero()

var _scritta: Label = null


## quello della scena, o uno fatto qui per chi crea il sipario da codice (il taglio dentro una missione)
func _trova_il_nero() -> ColorRect:
	var n: ColorRect = get_node_or_null(^"Nero") as ColorRect
	if n == null:
		n = ColorRect.new()
		n.color = Color.BLACK
		n.modulate.a = 0.0
		n.visible = false
		n.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(n)
	return n


## nero pieno, subito
func copri() -> void:
	if _moto != null and _moto.is_valid():
		_moto.kill()
	_nero.visible = true
	_nero.modulate.a = 1.0
	_ferma_i_tocchi(true)


## `scritta`: ciò che si legge sul nero mentre si prepara qualcosa di lungo (il volo): meglio di uno schermo muto
func chiudi(scritta: String = "") -> void:
	_scrivi(scritta)
	await _porta(1.0)


func _scrivi(testo: String) -> void:
	if testo.is_empty():
		if _scritta != null:
			_scritta.text = ""
		return
	if _scritta == null:
		_scritta = Label.new()
		_scritta.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_scritta.set_anchors_preset(Control.PRESET_FULL_RECT)
		_scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_scritta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_scritta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_scritta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_scritta.add_theme_color_override("font_color", TemaUI.OTTONE.lightened(0.35))
		_scritta.add_theme_font_override("font", TemaUI.titoli())
		_nero.add_child(_scritta)
	var punto: float = TemaUI.punto(get_viewport())
	_scritta.add_theme_font_size_override("font_size", int(20.0 * punto))
	_scritta.offset_left = MARGINE * punto
	_scritta.offset_right = -MARGINE * punto
	_scritta.text = testo


func apri() -> void:
	await _porta(0.0)


func _porta(alfa: float) -> void:
	if _moto != null and _moto.is_valid():
		_moto.kill()
	_nero.visible = true
	_ferma_i_tocchi(alfa > 0.5)
	_moto = create_tween().set_ignore_time_scale(true)
	_moto.tween_property(_nero, "modulate:a", alfa, SECONDI)
	await get_tree().create_timer(SECONDI, true, false, true).timeout
	_nero.visible = alfa > 0.5


func _ferma_i_tocchi(si: bool) -> void:
	_nero.mouse_filter = Control.MOUSE_FILTER_STOP if si and not lascia_passare else Control.MOUSE_FILTER_IGNORE
