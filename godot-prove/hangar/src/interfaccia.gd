class_name Interfaccia
extends Control
## Sopra la scena solo il minimo: nome dell'aereo, frecce ai lati, campioni di vernice, VOLA; il tasto del carico
## esiste solo dove il carico è previsto. Misure in punti (la finestra usa content_scale_factor = scala dello schermo).

signal cambia(verso: int)
signal vernice(indice: int)
signal vola
signal carico

const CARTA: Color = Color("e9dfc2")
const INCHIOSTRO: Color = Color("241f16")
const OLIVA: Color = Color("3f452f")
const OTTONE: Color = Color("c9a44c")

var sinistra: Button
var destra: Button
var tasto_vola: Button
var tasto_carico: Button = null
var campioni: Array[Button] = []
var nome: Label
var nome_vernice: Label
var targa: Panel
## margini dell'area sicura in punti (sinistra, sopra, destra, sotto); se negativi si leggono dallo schermo
var margini_forzati: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)
## rettangolo lasciato libero per l'aereo
var libero: Rect2 = Rect2()

var _stampa: Font
var _macchina: Font

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stampa = load("res://font/stardos-stencil-latin-700-normal.woff2") as Font
	_macchina = load("res://font/courier-prime-latin-400-normal.woff2") as Font
	targa = Panel.new()
	targa.add_theme_stylebox_override("panel", _riquadro(CARTA, INCHIOSTRO, 3))
	targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(targa)
	nome = _scritta(_stampa, 22, INCHIOSTRO)
	targa.add_child(nome)
	sinistra = _tasto("‹", 40)
	sinistra.pressed.connect(func() -> void: cambia.emit(-1))
	destra = _tasto("›", 40)
	destra.pressed.connect(func() -> void: cambia.emit(1))
	for i: int in Dati.LIVREE.size():
		var b: Button = _tasto("", 14)
		b.pressed.connect(func() -> void: vernice.emit(i))
		campioni.append(b)
	nome_vernice = _scritta(_macchina, 12, INCHIOSTRO)
	targa.add_child(nome_vernice)
	tasto_vola = _tasto("VOLA", 24)
	_vesti_tasto(tasto_vola, Color("8c2f22"), CARTA)
	tasto_vola.pressed.connect(func() -> void: vola.emit())

## Il tasto del carico si crea o si distrugge: nel Dogfight non esiste proprio
func carico_previsto(previsto: bool) -> void:
	if previsto and tasto_carico == null:
		tasto_carico = _tasto("CLEAN", 15)
		tasto_carico.add_to_group("tasto_carico")
		tasto_carico.pressed.connect(func() -> void: carico.emit())
	elif not previsto and tasto_carico != null:
		remove_child(tasto_carico)
		tasto_carico.queue_free()
		tasto_carico = null
	impagina()

func mostra(aereo: Dictionary, livrea_indice: int) -> void:
	nome.text = aereo["nome"]
	var giap: bool = aereo["giapponese"]
	for i: int in campioni.size():
		var l: Dictionary = Dati.livrea(i, giap)
		var s: StyleBoxFlat = _riquadro(Color(l["campione"] as String), OTTONE if i == livrea_indice else INCHIOSTRO, 4 if i == livrea_indice else 2)
		s.set_corner_radius_all(24)
		for stato: String in ["normal", "hover", "pressed", "focus"]:
			campioni[i].add_theme_stylebox_override(stato, s)
		campioni[i].tooltip_text = l["nome"]
	nome_vernice.text = Dati.livrea(livrea_indice, giap)["nome"]

func margini() -> Vector4:
	if margini_forzati.x >= 0.0:
		return margini_forzati
	var sicura: Rect2i = DisplayServer.get_display_safe_area()
	var schermo: Vector2i = DisplayServer.screen_get_size()
	if not (OS.has_feature("mobile") or OS.has_feature("web_ios")) or sicura.size.x <= 0:
		return Vector4.ZERO
	var k: float = get_window().content_scale_factor
	return Vector4(sicura.position.x, sicura.position.y, schermo.x - sicura.end.x, schermo.y - sicura.end.y) / k

func impagina() -> void:
	if targa == null:
		return
	var d: Vector2 = get_viewport_rect().size
	var m: Vector4 = margini()
	var area: Rect2 = Rect2(m.x, m.y, d.x - m.x - m.z, d.y - m.y - m.w).grow(-8.0)
	var stretto: bool = d.x < d.y
	# di lato le frecce stanno ai lati; in piedi affiancano la targa, così l'aereo ha tutta la larghezza
	var largo_targa: float = minf(300.0, area.size.x - (112.0 if stretto else 0.0))
	targa.size = Vector2(largo_targa, 48.0)
	targa.position = Vector2(area.get_center().x - largo_targa * 0.5, area.position.y)
	nome.position = Vector2(0.0, 1.0)
	nome.size = Vector2(largo_targa, 30.0)
	nome_vernice.position = Vector2(0.0, 30.0)
	nome_vernice.size = Vector2(largo_targa, 15.0)
	sinistra.size = Vector2(48.0, 48.0 if stretto else 72.0)
	destra.size = sinistra.size
	var y_frecce: float = area.position.y if stretto else area.get_center().y - 36.0
	sinistra.position = Vector2(area.position.x, y_frecce)
	destra.position = Vector2(area.end.x - 48.0, y_frecce)
	tasto_vola.size = Vector2(minf(area.size.x, 320.0) if stretto else 132.0, 56.0)
	tasto_vola.position = Vector2(area.get_center().x - tasto_vola.size.x * 0.5 if stretto else area.end.x - 132.0, area.end.y - 56.0)
	var passo: float = 56.0
	var fila: float = passo * campioni.size() - 8.0
	var y_campioni: float = area.end.y - 48.0 - (68.0 if stretto else 0.0)
	var x_campioni: float = area.get_center().x - fila * 0.5
	for i: int in campioni.size():
		campioni[i].size = Vector2(48.0, 48.0)
		campioni[i].position = Vector2(x_campioni + passo * i, y_campioni)
	var fondo: float = y_campioni
	if tasto_carico != null:
		tasto_carico.size = Vector2(176.0, 48.0)
		tasto_carico.position = Vector2(area.get_center().x - 88.0, y_campioni - 56.0) if stretto else Vector2(area.position.x, area.end.y - 48.0)
		if stretto:
			fondo = tasto_carico.position.y
	var lato: float = 0.0 if stretto else 52.0
	libero = Rect2(area.position.x + lato, area.position.y + 52.0, area.size.x - lato * 2.0, fondo - area.position.y - 56.0)

func _riquadro(fondo: Color, bordo: Color, spesso: int) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = bordo
	s.set_border_width_all(spesso)
	s.set_corner_radius_all(4)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0.0, 3.0)
	return s

func _scritta(carattere: Font, grandezza: int, colore: Color) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_override("font", carattere)
	l.add_theme_font_size_override("font_size", grandezza)
	l.add_theme_color_override("font_color", colore)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _tasto(testo: String, grandezza: int) -> Button:
	var b: Button = Button.new()
	b.text = testo
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _stampa)
	b.add_theme_font_size_override("font_size", grandezza)
	_vesti_tasto(b, Color(OLIVA, 0.86), CARTA)
	add_child(b)
	return b

func _vesti_tasto(b: Button, fondo: Color, testo: Color) -> void:
	for stato: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(stato, _riquadro(fondo.lightened(0.15) if stato == "pressed" else fondo, OTTONE, 2))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, testo)
