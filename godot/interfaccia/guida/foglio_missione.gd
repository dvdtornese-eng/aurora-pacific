class_name FoglioMissione
extends Control
## Il taccuino sopra il volo: alla partenza di una missione di campagna e quando lo si riapre toccando il riquadro in alto (Davide,
## 23/12). Il gioco intanto è fermo. Alla partenza si chiude con un tocco o da sé; riaperto, si chiude con un tocco.

signal chiuso

const RESTA_S: float = 6.0       ## s: alla partenza, se nessuno tocca, si chiude da sé
const SORDO_S: float = 0.35      ## s: appena aperto i tocchi non contano (è ancora il dito che ha premuto VOLA)
const ENTRA_S: float = 0.28
const SOTTO: float = 40.0        ## punti: la scritta «tocca» e la barra del tempo sotto la pagina
const GRANDE: float = 1.3        ## su tablet e computer la pagina si ingrandisce, scritte comprese

var pagina: Taccuino = Taccuino.new()
var col_dito: bool = true       ## senza schermo a tocco (Mac, PC) non si scrive «tocca»
var partenza: bool = true
var area: Rect2 = Rect2()        ## area sicura in punti
var punto: float = 1.0
var _t: float = 0.0
var _chiuso: bool = false
var _velo: ColorRect = ColorRect.new()
var _tocca: Label = Label.new()
var _barra: ColorRect = ColorRect.new()
var _meta: Vector2 = Vector2.ZERO


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## se questa missione ha il suo taccuino: ha obiettivi scritti e non è un volo libero né la scuola
static func serve(missione: StringName, dati: Dictionary) -> bool:
	if missione == &"" or Modi.TUTTI.has(missione):
		return false
	return (dati.get("obiettivi", []) as Array).any(func(o: Dictionary) -> bool:
		return o.get("genere", "") == "principale" and TestiMissione.ha(str(o.get("testo", ""))))


func prepara(dati: Dictionary, stati: Dictionary, alla_partenza: bool, k: float, dove: Rect2) -> void:
	partenza = alla_partenza
	punto = k
	area = dove
	pagina.metti(dati, stati)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.color = Color(TemaUI.NOTTE, 0.38)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_velo)
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pagina)
	var verbo: String = "TAP" if col_dito else "CLICK"
	_tocca.text = Traduzioni.t(verbo + (" TO FLY" if partenza else " TO CLOSE"))
	_tocca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tocca.add_theme_font_override(&"font", TemaUI.voci())
	_tocca.add_theme_color_override(&"font_color", TemaUI.CREMA)
	_tocca.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.6))
	add_child(_tocca)
	_barra.color = TemaUI.AMBRA
	_barra.visible = partenza
	add_child(_barra)
	get_viewport().size_changed.connect(disponi)
	disponi()


func disponi() -> void:
	var piedi: bool = area.size.y > area.size.x
	var zoom: float = GRANDE if minf(area.size.x, area.size.y) >= 600.0 else 1.0
	var stretto: float = minf(340.0, area.size.x - 32.0) if piedi else clampf(area.size.x * 0.42 / zoom, 290.0, 380.0)
	var alto: float = pagina.disponi(stretto, punto * zoom, (area.size.y - SOTTO - 20.0) / zoom) * zoom
	var largo: float = stretto * zoom
	var x: float = area.get_center().x - largo / 2.0 if piedi else area.position.x + 18.0
	var y: float = area.position.y + maxf(10.0, (area.size.y - alto - SOTTO) * (0.3 if piedi else 0.5))
	_meta = Vector2(x, y) * punto
	pagina.pivot_offset = pagina.size / 2.0
	pagina.rotation = -0.016
	_tocca.add_theme_font_size_override(&"font_size", roundi(15.0 * punto * zoom))
	_tocca.add_theme_constant_override(&"outline_size", roundi(4.0 * punto))
	_tocca.position = Vector2(x, y + alto + 9.0) * punto
	_tocca.size = Vector2(largo, 20.0) * punto
	_barra.position = Vector2(x, y + alto + 33.0) * punto
	_posa()


func _posa() -> void:
	var q: float = 1.0 - pow(1.0 - clampf(_t / ENTRA_S, 0.0, 1.0), 3.0)
	pagina.position = _meta + Vector2(0.0, (1.0 - q) * 60.0 * punto)
	pagina.modulate.a = q
	_velo.modulate.a = q
	_barra.size = Vector2(pagina.size.x * clampf(1.0 - _t / RESTA_S, 0.0, 1.0), 3.0 * punto)


func _process(delta: float) -> void:
	_t += delta
	_posa()
	if partenza and _t >= RESTA_S:
		chiudi()


func _input(e: InputEvent) -> void:
	var premuto: bool = (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed() and not e.is_echo()
	if not premuto:
		return
	get_viewport().set_input_as_handled()
	if _t >= SORDO_S:
		chiudi()


func chiudi() -> void:
	if _chiuso:
		return
	_chiuso = true
	chiuso.emit()
