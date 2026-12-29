class_name KitMenu
extends RefCounted
## Misure e pezzi comuni di menu, hangar e impostazioni. Tutte le misure si scrivono in punti dello schermo e si
## moltiplicano per `punto()`. Colori e caratteri vengono da TemaUI.

const MARGINE: float = 10.0          ## punti lasciati sempre liberi ai bordi
const RAGGIO: int = 6                ## l'angolo tagliato di serie, se chi veste non ne sceglie un altro
## quanto pendono i tasti, come il corsivo delle scritte: positivo = «/»
const PENDENZA: Dictionary[String, float] = {"via": 0.18, "piena": 0.16, "targa": 0.14, "voce": 0.05, "tondo": 0.12, "tessera": 0.08}

## Le prove non hanno uno schermo vero: punto > 0 dice quante unità vale un punto, `sicura_finta` i margini (sx, su, dx, giù) in punti.
static var punto_finto: float = 0.0
static var sicura_finta: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)


static func punto(vista: Viewport) -> float:
	return punto_finto if punto_finto > 0.0 else TemaUI.punto(vista)


## margini dell'area sicura in punti (sinistra, sopra, destra, sotto)
static func margini() -> Vector4:
	if sicura_finta.x >= 0.0:
		return sicura_finta
	return Schermo.margini((Engine.get_main_loop() as SceneTree).root) / TemaUI.pixel_per_punto()


## il punto dei comandi appoggiati sulla scena: su tablet e computer crescono, se no in tanto spazio sembrano francobolli
static func punto_scena(vista: Viewport) -> float:
	var p: float = punto(vista)
	var a: Rect2 = area(vista)
	return p * clampf(minf(a.size.x, a.size.y) / p / 560.0, 1.0, 1.4)


## il rettangolo in cui si possono mettere scritte e pulsanti, in unità dell'interfaccia
static func area(vista: Viewport) -> Rect2:
	var p: float = punto(vista)
	var tutto: Vector2 = vista.get_visible_rect().size
	var m: Vector4 = margini()
	var sx: float = maxf(m.x, MARGINE) * p
	var su: float = maxf(m.y, MARGINE) * p
	var dx: float = maxf(m.z, MARGINE) * p
	var giu: float = maxf(m.w, MARGINE) * p
	return Rect2(sx, su, tutto.x - sx - dx, tutto.y - su - giu)


## riquadro pieno con bordo; `lato` > 0 mette solo una barra a sinistra, larga così
static func stile(fondo: Color, bordo: Color, spesso: float = 1.0, lato: float = 0.0, ombra: float = 0.0) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = bordo
	if lato > 0.0:
		s.border_width_left = int(lato)
	else:
		s.set_border_width_all(int(spesso))
	s.set_corner_radius_all(RAGGIO)
	s.corner_detail = 1            # angoli tagliati, mai tondi: niente rettangoli arrotondati nei menu
	s.anti_aliasing = true
	if ombra > 0.0:
		s.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		s.shadow_size = int(ombra)
		s.shadow_offset = Vector2(0.0, ombra * 0.4)
	return s


## la carta dei pannelli: scura, bordo sottile, angoli tagliati
static func carta(p: float, pieno: float = 0.94) -> StyleBoxFlat:
	var s: StyleBoxFlat = stile(Color(TemaUI.NOTTE, pieno), Color(TemaUI.CARTA, 0.16), p, 0.0, 14.0 * p)
	s.set_corner_radius_all(int(18.0 * p))
	return s


static func etichetta(testo: String = "", colore: Color = TemaUI.CREMA) -> Label:
	var l: Label = Label.new()
	l.text = testo
	l.add_theme_color_override("font_color", colore)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = false
	return l


static func carattere(c: Control, font: Font, corpo: float) -> void:
	c.add_theme_font_override("font", font)
	c.add_theme_font_size_override("font_size", maxi(1, int(round(corpo))))


## scrive il testo al corpo più grande (in punti) che sta in `largo` unità, mai sotto `minimo` punti
static func adatta(c: Control, testo: String, font: Font, corpo: float, largo: float, p: float, minimo: float = TemaUI.CORPO_MINIMO) -> void:
	c.set("text", testo)
	var scelto: int = TemaUI.corpo_adatto(testo, font, int(corpo * p), int(ceil(minimo * p)), largo)
	carattere(c, font, scelto if scelto > 0 else ceil(minimo * p))


## La luce sui pezzi: più chiaro in alto, più scuro in basso e un filo di luce sul bordo di sopra. Dà spessore senza immagini.
## Si disegna sopra lo stile del pezzo (e sotto i figli), con lo stesso taglio: angoli tagliati e pendenza.
static func luce(c: Control, chiaro: float = 0.09, scuro: float = 0.12, filo: float = 0.20, tinta: Color = Color(1.0, 0.97, 0.9)) -> void:
	c.set_meta(&"luce", Vector3(chiaro, scuro, filo))
	c.set_meta(&"luce_tinta", tinta)
	if not c.has_meta(&"luce_collegata"):
		c.set_meta(&"luce_collegata", true)
		c.draw.connect(_disegna_luce.bind(c))
	c.queue_redraw()


static func _disegna_luce(c: Control) -> void:
	var v: Vector3 = c.get_meta(&"luce", Vector3.ZERO)
	var stile_di: StringName = &"normal" if c is Button else &"panel"
	var s: StyleBoxFlat = c.get_theme_stylebox(stile_di) as StyleBoxFlat
	if s == null or c.size.x < 8.0 or c.size.y < 8.0:
		return
	var w: float = c.size.x
	var h: float = c.size.y
	var a: float = clampf(float(s.corner_radius_top_left), 1.0, minf(w, h) * 0.45)
	var meta: float = h * 0.5
	var k: float = s.skew.x
	var q: Callable = func(x: float, y: float) -> Vector2: return Vector2(x - k * (y - meta), y)   # come inclina StyleBoxFlat
	var alto: PackedVector2Array = [q.call(0.0, meta), q.call(0.0, a), q.call(a, 0.0), q.call(w - a, 0.0), q.call(w, a), q.call(w, meta)]
	var basso: PackedVector2Array = [q.call(0.0, meta), q.call(w, meta), q.call(w, h - a), q.call(w - a, h), q.call(a, h), q.call(0.0, h - a)]
	var colori_alto: PackedColorArray = []
	for punto_alto: Vector2 in alto:
		colori_alto.append(Color(1.0, 1.0, 1.0, v.x * clampf(1.0 - punto_alto.y / meta, 0.0, 1.0)))
	var colori_basso: PackedColorArray = []
	for punto_basso: Vector2 in basso:
		colori_basso.append(Color(0.0, 0.0, 0.0, v.y * clampf((punto_basso.y - meta) / meta, 0.0, 1.0)))
	c.draw_polygon(alto, colori_alto)
	c.draw_polygon(basso, colori_basso)
	if v.z > 0.0:
		var bordo: PackedVector2Array = [q.call(1.0, a), q.call(a, 1.0), q.call(w - a, 1.0), q.call(w - 1.0, a)]
		c.draw_polyline(bordo, Color(c.get_meta(&"luce_tinta", Color.WHITE) as Color, v.z), maxf(1.0, h * 0.012), true)


## genere: "via" (il pulsante che fa partire), "voce" (riga di menu), "targa", "piena" (scelta accesa/spenta), "nudo", "carta" (si disegna da sé);
## sulla scena: "tessera" (figura sopra e scritta sotto), "tondo" (solo figura), "riga" (testo che si tocca)
static func pulsante(genere: String = "targa") -> Button:
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.set_meta(&"genere", genere)
	b.pressed.connect(suono.bind(&"clic"))
	return b


## lo stile dipende dal punto dello schermo: si richiama a ogni nuova disposizione
static func vesti(b: Button, p: float) -> void:
	var genere: String = b.get_meta(&"genere", "targa")
	var normale: StyleBoxFlat
	var sopra: StyleBoxFlat
	var giu: StyleBoxFlat
	var scritta: Color = TemaUI.CREMA
	var scritta_giu: Color = TemaUI.AMBRA
	var angolo: float = 10.0 * p
	match genere:
		"via":
			angolo = 13.0 * p
			normale = stile(TemaUI.AMBRA, TemaUI.OTTONE_SCURO, 0.0, 0.0, 6.0 * p)
			normale.border_width_bottom = int(3.0 * p)
			normale.shadow_color = Color(TemaUI.AMBRA, 0.38)     # un alone caldo: l'occhio va qui
			normale.shadow_size = int(14.0 * p)
			normale.shadow_offset = Vector2(0.0, 2.0 * p)
			sopra = normale.duplicate()
			sopra.bg_color = TemaUI.AMBRA.lightened(0.18)
			giu = normale.duplicate()
			giu.bg_color = TemaUI.AMBRA.darkened(0.15)
			giu.border_width_bottom = int(1.0 * p)
			scritta = TemaUI.INCHIOSTRO
			scritta_giu = TemaUI.INCHIOSTRO
		"voce":
			normale = stile(Color(TemaUI.CARTA, 0.07), Color(0, 0, 0, 0), 0.0)
			sopra = stile(Color(TemaUI.CARTA, 0.13), TemaUI.AMBRA, 1.5 * p)
			giu = stile(Color(TemaUI.CARTA, 0.20), TemaUI.AMBRA, 1.5 * p)
		"piena":
			normale = stile(Color(TemaUI.CARTA, 0.07), Color(0, 0, 0, 0), 0.0)
			sopra = stile(Color(TemaUI.CARTA, 0.15), Color(0, 0, 0, 0), 0.0)
			giu = stile(Color(TemaUI.CARTA, 0.92), Color(0, 0, 0, 0), 0.0)     # l'ambra piena è solo di VOLA: due tasti d'ambra si contendono il pollice
			scritta_giu = TemaUI.INCHIOSTRO
		"nudo", "carta":
			normale = stile(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0)
			sopra = normale
			giu = normale
		"tessera", "tondo":
			normale = stile(Color(TemaUI.NOTTE, 0.62), Color(TemaUI.CARTA, 0.22), p)
			sopra = stile(Color(TemaUI.INCHIOSTRO, 0.90), TemaUI.AMBRA, 1.5 * p)
			giu = stile(Color(TemaUI.AMBRA, 0.94), TemaUI.AMBRA, p)
			scritta_giu = TemaUI.INCHIOSTRO
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.expand_icon = true
			if genere == "tessera":
				b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			for c: String in ["icon_normal_color", "icon_focus_color", "icon_hover_color"]:
				b.add_theme_color_override(c, TemaUI.CREMA)
			for c: String in ["icon_pressed_color", "icon_hover_pressed_color"]:
				b.add_theme_color_override(c, TemaUI.INCHIOSTRO)
		"riga":
			normale = stile(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0)
			sopra = stile(Color(TemaUI.NOTTE, 0.40), Color(0, 0, 0, 0), 0.0)
			giu = stile(Color(TemaUI.NOTTE, 0.60), Color(0, 0, 0, 0), 0.0)
		_:
			normale = stile(Color(TemaUI.NOTTE, 0.66), Color(TemaUI.CARTA, 0.28), p)
			sopra = stile(Color(TemaUI.INCHIOSTRO, 0.90), TemaUI.OTTONE, p)
			giu = stile(Color(TemaUI.INCHIOSTRO, 0.98), TemaUI.AMBRA, 1.5 * p)
	var pendenza: float = PENDENZA.get(genere, 0.0)
	for s: StyleBoxFlat in [normale, sopra, giu]:
		s.content_margin_left = 10.0 * p
		s.content_margin_right = 10.0 * p
		s.content_margin_top = 2.0 * p
		s.content_margin_bottom = 2.0 * p
		s.set_corner_radius_all(int(angolo))
		s.skew = Vector2(pendenza, 0.0)
		if genere == "tessera":
			s.content_margin_left = 4.0 * p
			s.content_margin_right = 4.0 * p
			s.content_margin_top = 11.0 * p
			s.content_margin_bottom = 7.0 * p
		elif genere == "tondo":
			s.set_content_margin_all(11.0 * p)
	var fuoco: StyleBoxFlat = stile(Color(0, 0, 0, 0), Color.WHITE if genere == "via" else TemaUI.AMBRA, 2.5 * p)
	fuoco.draw_center = false
	fuoco.set_corner_radius_all(normale.corner_radius_top_left + int(2.0 * p))
	fuoco.skew = normale.skew
	fuoco.expand_margin_left = 3.0 * p
	fuoco.expand_margin_right = 3.0 * p
	fuoco.expand_margin_top = 3.0 * p
	fuoco.expand_margin_bottom = 3.0 * p
	b.add_theme_stylebox_override("normal", normale)
	b.add_theme_stylebox_override("hover", sopra)
	b.add_theme_stylebox_override("pressed", giu)
	b.add_theme_stylebox_override("hover_pressed", giu)
	b.add_theme_stylebox_override("focus", fuoco)
	b.add_theme_stylebox_override("disabled", normale)
	for c: String in ["font_color", "font_focus_color", "font_hover_color"]:
		b.add_theme_color_override(c, scritta)
	for c: String in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, scritta_giu)
	if genere == "via":
		luce(b, 0.34, 0.20, 0.65)
	elif genere not in ["nudo", "riga"]:
		luce(b, 0.08, 0.14, 0.22)


## un tasto a sola figura (indietro, frecce, chiudi): i segni stanno con quelli del menu
static func icona(b: Button, segno: String, p: float, lato: float = 22.0, genere: String = "tondo") -> void:
	b.icon = load(PaginaCasa.SEGNI % segno) as Texture2D
	b.text = ""
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.set_meta(&"genere", genere)
	vesti(b, p)
	b.add_theme_constant_override("icon_max_width", int(lato * p))


## dà il fuoco senza disegnare la cornice: compare appena si usa tastiera o controller
static func fuoco(c: Control) -> void:
	if c != null and c.is_inside_tree() and c.is_visible_in_tree():
		c.grab_focus(true)


## i suoni dei menu sono dell'area audio (SuoniUI: clic, conferma, indietro, errore): si usano solo se ci sono
static func suono(nome: StringName) -> void:
	for classe: Dictionary in ProjectSettings.get_global_class_list():
		if classe["class"] == &"SuoniUI":
			var s: Script = load(classe["path"]) as Script
			if s.get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "suona"):
				s.call(&"suona", nome)
			return


## di serie Godot non dà A e B del controller a «conferma» e «annulla» (stessa cosa della pausa di volo)
static func azioni_controller() -> void:
	for voce: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var b: InputEventJoypadButton = InputEventJoypadButton.new()
		b.button_index = voce[1]
		b.device = -1
		if not InputMap.action_has_event(voce[0], b):
			InputMap.action_add_event(voce[0], b)
