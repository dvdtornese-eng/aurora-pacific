class_name TitoloFilm
extends CanvasLayer
## Il titolo sull'ultima ripresa: l'unica scritta del trailer. Entra lettera su lettera di luce, resta, e il quadro va a nero.

var _scritta: Label = Label.new()
var _velo: ColorRect = ColorRect.new()
var _d: Dictionary = {}


func _init() -> void:
	layer = 5
	add_child(_velo)
	add_child(_scritta)
	_velo.color = Color(0.0, 0.0, 0.0, 0.0)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scritta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## `quadro`: la parte di schermo che si tiene, al centro (0..1; zero = tutto)
## `d`: { "da": s in cui comincia, "entra": s, "nero": s prima della fine in cui si comincia a chiudere, "alto": 0..1 dove sta }
func testo(t: String, d: Dictionary, quadro: Vector2 = Vector2.ZERO) -> void:
	_d = d
	_scritta.visible = not d.is_empty()
	_velo.visible = not d.is_empty()
	get_viewport().gui_snap_controls_to_pixels = d.is_empty()     # se no la scritta che cresce piano salta di un punto alla volta
	if d.is_empty():
		return
	var tutto: Vector2 = get_viewport().get_visible_rect().size
	var schermo: Vector2 = tutto * quadro if quadro != Vector2.ZERO else tutto
	var bordo: Vector2 = (tutto - schermo) * 0.5
	var in_piedi: bool = schermo.aspect() < 1.0
	_scritta.text = t.replace(" ", "\n") if in_piedi else t
	var corpo: float = schermo.x * (0.155 if in_piedi else 0.078)
	_scritta.add_theme_font_override(&"font", TemaUI.titoli())
	_scritta.add_theme_font_size_override(&"font_size", roundi(corpo))
	_scritta.add_theme_color_override(&"font_color", Color(0.98, 0.95, 0.88))
	_scritta.add_theme_color_override(&"font_shadow_color", Color(0.03, 0.05, 0.09, 0.55))
	_scritta.add_theme_constant_override(&"shadow_offset_x", 0)
	_scritta.add_theme_constant_override(&"shadow_offset_y", roundi(corpo * 0.045))
	_scritta.add_theme_constant_override(&"shadow_outline_size", roundi(corpo * 0.12))
	_scritta.add_theme_constant_override(&"line_spacing", -roundi(corpo * 0.1))
	_scritta.size = Vector2(schermo.x, corpo * (4.0 if in_piedi else 1.6))
	_scritta.position = bordo + Vector2(0.0, schermo.y * float(d.get("alto_in_piedi" if in_piedi else "alto", 0.5)) - _scritta.size.y * 0.5)
	_scritta.pivot_offset = _scritta.size * 0.5
	_velo.size = tutto


func mostra(t: float, durata: float) -> void:
	if _d.is_empty():
		return
	var da: float = float(_d.get("da", 0.0))
	var entra: float = smoothstep(da, da + float(_d.get("entra", 0.35)), t)
	_scritta.modulate = Color(1.0, 1.0, 1.0, entra)
	_scritta.scale = Vector2.ONE * (1.0 + 0.035 * maxf(t - da, 0.0) / maxf(durata - da, 0.1) + 0.10 * pow(1.0 - entra, 2.0))
	# «nero»: 0 = il titolo resta lì, è l'ultima immagine che si vede mentre il gioco finisce di arrivare
	_velo.color.a = 0.0 if float(_d.get("nero", 0.45)) <= 0.0 else smoothstep(durata - float(_d.get("nero", 0.45)), durata - 0.03, t)
