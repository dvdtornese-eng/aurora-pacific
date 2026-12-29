class_name RigheMenu
extends RefCounted
## Le righe che riempiono pannelli e impostazioni: voce da scegliere, gruppo di scelte, cursore, dato e testo.
## `p` è il punto dello schermo (KitMenu.punto).

const ALTA: float = 48.0          ## punti di una riga da toccare


## un contenitore a scorrimento con la sua colonna: si scorre col dito e segue il fuoco
static func scorrevole(p: float) -> ScrollContainer:
	var s: ScrollContainer = ScrollContainer.new()
	s.follow_focus = true
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = int(8.0 * p)
	var margine: MarginContainer = MarginContainer.new()
	margine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lato: String in ["left", "top", "right", "bottom"]:
		margine.add_theme_constant_override("margin_" + lato, int(4.0 * p))
	s.add_child(margine)
	var v: VBoxContainer = VBoxContainer.new()
	v.name = "Colonna"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", int(10.0 * p))
	margine.add_child(v)
	var barra: VScrollBar = s.get_v_scroll_bar()
	barra.add_theme_stylebox_override("scroll", KitMenu.stile(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0))
	var maniglia: StyleBoxFlat = KitMenu.stile(Color(TemaUI.OTTONE, 0.7), TemaUI.OTTONE, 0.0)
	maniglia.content_margin_left = 2.0 * p
	maniglia.content_margin_right = 2.0 * p
	for stato: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		barra.add_theme_stylebox_override(stato, maniglia)
	return s


static func colonna(s: ScrollContainer) -> VBoxContainer:
	return s.get_child(0).get_child(0) as VBoxContainer


## una voce grande da scegliere: titolo a stencil e riga di spiegazione
static func voce(testo: String, sotto: String, scelta: bool, azione: Callable, p: float) -> Button:
	var b: Button = KitMenu.pulsante("voce")
	b.toggle_mode = false
	KitMenu.vesti(b, p)
	if scelta:
		b.add_theme_stylebox_override("normal", b.get_theme_stylebox("hover"))
	b.set_meta(&"scelta", scelta)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(azione)
	var dentro: MarginContainer = MarginContainer.new()
	dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dentro.set_anchors_preset(Control.PRESET_FULL_RECT)
	dentro.add_theme_constant_override("margin_left", int(16.0 * p))
	dentro.add_theme_constant_override("margin_right", int(12.0 * p))
	dentro.add_theme_constant_override("margin_top", int(7.0 * p))
	dentro.add_theme_constant_override("margin_bottom", int(7.0 * p))
	b.add_child(dentro)
	var v: VBoxContainer = VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", int(1.0 * p))
	dentro.add_child(v)
	var t: Label = _testo(testo, TemaUI.forte(), 21.0, TemaUI.AMBRA if scelta else TemaUI.CREMA, p)
	v.add_child(t)
	if not sotto.is_empty():
		v.add_child(_testo(sotto, TemaUI.note(), 15.0, TemaUI.SPENTO, p))
	b.custom_minimum_size = Vector2(0.0, ALTA * p)
	# il testo va a capo: l'altezza della voce la decide il suo contenuto
	var misura: Callable = func() -> void: b.custom_minimum_size.y = maxf(ALTA * p, dentro.get_combined_minimum_size().y)
	dentro.minimum_size_changed.connect(misura)
	b.resized.connect(misura)
	return b


static func _testo(testo: String, font: Font, corpo: float, colore: Color, p: float) -> Label:
	var l: Label = KitMenu.etichetta(testo, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	KitMenu.carattere(l, font, corpo * p)
	return l


static func testo(frase: String, p: float, corpo: float = 13.0, colore: Color = TemaUI.SPENTO) -> Label:
	return _testo(frase, TemaUI.note(), corpo + (0.0 if Traduzioni.lingua == "ja" else 1.0), colore, p)


static func titoletto(frase: String, p: float) -> Label:
	var l: Label = _testo(frase, TemaUI.forte(), 18.0, TemaUI.AMBRA, p)
	# una stanghetta d'ambra sotto il titolo segna dove comincia un gruppo
	l.draw.connect(func() -> void: l.draw_rect(Rect2(0.0, l.size.y + 1.0 * p, 28.0 * p, 2.0 * p), TemaUI.AMBRA))
	return l


## un dato: nome a sinistra, valore a destra
static func dato(nome: String, valore: String, p: float) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", int(10.0 * p))
	var n: Label = _testo(nome, TemaUI.note(), 15.0, TemaUI.SPENTO, p)
	n.size_flags_stretch_ratio = 0.85
	h.add_child(n)
	var v: Label = _testo(valore, TemaUI.note(), 15.0, TemaUI.CREMA, p)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(v)
	# un filo sotto ogni riga: l'occhio segue il nome fino al numero
	h.draw.connect(func() -> void: h.draw_line(Vector2(0.0, h.size.y + 3.0 * p), Vector2(h.size.x, h.size.y + 3.0 * p), Color(TemaUI.CARTA, 0.09), maxf(1.0, p * 0.8)))
	return h


## un compagno di squadriglia (Compagni): il nome, e che cosa ha fatto finora
static func compagno(chi: Dictionary, p: float, col_grado: bool = false) -> HBoxContainer:
	var fatti: String = Traduzioni.t("First flight")
	if chi["v"] > 0:
		fatti = Traduzioni.t("{} %s · {} %s" % ["kill" if chi["a"] == 1 else "kills", "flight" if chi["v"] == 1 else "flights"], [chi["a"], chi["v"]])
	if col_grado:
		fatti = Traduzioni.t(RegoleCarriera.NOMI_GRADO[Compagni.grado(chi["a"])]) + "\n" + fatti
	if chi["s"] == 1:
		fatti += "\n" + (Traduzioni.t("Wounded: back after one more flight") if chi["r"] == 1 else Traduzioni.t("Wounded: back in {} flights", [chi["r"]]))
	var h: HBoxContainer = dato(chi["n"], fatti, p)
	(h.get_child(0) as Label).size_flags_stretch_ratio = 0.5   # nomi corti: i fatti stanno su una riga anche sul telefono di lato
	return h


## scelte una accanto all'altra (vanno a capo da sole). `opzioni`: coppie [scritta, valore]
static func gruppo(nome: String, opzioni: Array, valore: Variant, azione: Callable, p: float) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", int(5.0 * p))
	if not nome.is_empty():
		v.add_child(titoletto(nome, p))
	var fila: HFlowContainer = HFlowContainer.new()
	fila.add_theme_constant_override("h_separation", int(8.0 * p))
	fila.add_theme_constant_override("v_separation", int(8.0 * p))
	v.add_child(fila)
	var insieme: ButtonGroup = ButtonGroup.new()
	for o: Array in opzioni:
		var b: Button = KitMenu.pulsante("piena")
		b.text = o[0]
		b.toggle_mode = true
		b.button_group = insieme
		b.set_pressed_no_signal(typeof(o[1]) == typeof(valore) and o[1] == valore)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		KitMenu.carattere(b, TemaUI.voci(), 17.0 * p)
		KitMenu.vesti(b, p)
		b.custom_minimum_size = Vector2(64.0, ALTA - 4.0) * p
		b.set_meta(&"valore", o[1])
		b.pressed.connect(azione.bind(o[1]))
		fila.add_child(b)
	return v


## un cursore da `da` a `a`; il valore si scrive accanto al nome come percentuale
static func cursore(nome: String, valore: float, da: float, a: float, passo: float, azione: Callable, p: float, gradi: bool = false) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var testa: HBoxContainer = HBoxContainer.new()
	v.add_child(testa)
	testa.add_child(titoletto(nome, p))
	var scritto: Callable = func(x: float) -> String: return "%d°" % roundi(x) if gradi else "%d%%" % roundi(x * 100.0)
	var quanto: Label = KitMenu.etichetta(scritto.call(valore))
	KitMenu.carattere(quanto, TemaUI.note(), 16.0 * p)
	testa.add_child(quanto)
	var s: HSlider = HSlider.new()
	s.min_value = da
	s.max_value = a
	s.step = passo
	s.value = valore
	s.custom_minimum_size = Vector2(120.0, ALTA) * p
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_ALL
	s.scrollable = false
	var pieno: StyleBoxFlat = KitMenu.stile(TemaUI.AMBRA, TemaUI.AMBRA, 0.0)
	var vuoto: StyleBoxFlat = KitMenu.stile(Color(TemaUI.CARTA, 0.20), Color(0, 0, 0, 0), 0.0)
	for st: StyleBoxFlat in [pieno, vuoto]:
		st.content_margin_top = 3.0 * p
		st.content_margin_bottom = 3.0 * p
	s.add_theme_stylebox_override("slider", vuoto)
	s.add_theme_stylebox_override("grabber_area", pieno)
	s.add_theme_stylebox_override("grabber_area_highlight", pieno)
	s.add_theme_icon_override("grabber", _pomello(int(24.0 * p), TemaUI.CREMA))
	s.add_theme_icon_override("grabber_highlight", _pomello(int(28.0 * p), TemaUI.AMBRA))
	var fuoco: StyleBoxFlat = KitMenu.stile(Color(0, 0, 0, 0), TemaUI.AMBRA, 2.0 * p)
	fuoco.draw_center = false
	s.add_theme_stylebox_override("focus", fuoco)
	s.value_changed.connect(func(x: float) -> void:
		quanto.text = scritto.call(x)
		azione.call(x))
	v.add_child(s)
	return v


static func _pomello(lato: int, colore: Color) -> ImageTexture:
	var img: Image = Image.create_empty(lato, lato, false, Image.FORMAT_RGBA8)
	var c: Vector2 = Vector2(lato, lato) * 0.5
	for y: int in lato:
		for x: int in lato:
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(c)
			var alfa: float = clampf(c.x - d, 0.0, 1.0)
			var col: Color = colore if d < c.x - maxf(2.0, lato * 0.09) else TemaUI.OTTONE_SCURO
			img.set_pixel(x, y, Color(col, alfa))
	return ImageTexture.create_from_image(img)
