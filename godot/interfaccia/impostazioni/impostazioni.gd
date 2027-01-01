class_name SchedaImpostazioni
extends Control
## Le impostazioni, a gruppi: valgono subito. Si apre dal menu e dalla pausa del volo: chi la apre la aggiunge sopra il
## proprio strato e la toglie quando arriva `chiusa` (✕, Esc, B).

signal chiusa
signal chiuso          ## lo stesso segnale con l'altro nome che usa la pausa del volo

const SCHEDE: Array[Array] = [[&"volo", "FLIGHT"], [&"comandi", "CONTROLS"], [&"grafica", "GRAPHICS"], [&"audio", "AUDIO"],
	[&"lingua", "LANGUAGE"], [&"accesso", "ACCESSIBILITY"], [&"crediti", "CREDITS"]]
const NOMI_LINGUE: Array[Array] = [["Auto", "auto"], ["English", "en"], ["Italiano", "it"], ["Español", "es"], ["Français", "fr"],
	["Deutsch", "de"], ["日本語", "ja"], ["Português", "pt"]]

var scheda: StringName = &"volo"
var tasti_schede: Dictionary[StringName, Button] = {}
var tasto_chiudi: Button = KitMenu.pulsante("nudo")

var _velo: ColorRect = ColorRect.new()
var _carta: Panel = Panel.new()
var _titolo: Label = KitMenu.etichetta()
var _barra: ScrollContainer = null   # le linguette
var _corpo: Control = null           # il contenuto della scheda
var _area_corpo: Rect2
var _p: float = 1.0


func _ready() -> void:
	name = "Impostazioni"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme = TemaUI.tema()
	Traduzioni.prepara()
	KitMenu.azioni_controller()
	_velo.color = Color(0.01, 0.02, 0.03, 0.55)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_velo)
	add_child(_carta)
	add_child(_titolo)
	add_child(tasto_chiudi)
	tasto_chiudi.name = "Chiudi"
	tasto_chiudi.accessibility_name = "Chiudi"
	tasto_chiudi.pressed.connect(chiudi)
	get_viewport().size_changed.connect(impagina)
	Input.joy_connection_changed.connect(func(_quale: int, _si: bool) -> void:   # i tasti hanno i nomi del controller in mano
		if scheda == &"comandi":
			impagina())
	impagina()
	_primo_fuoco.call_deferred()


## rimandato: la disposizione può rifare le linguette fra il montaggio e il primo fotogramma
func _primo_fuoco() -> void:
	if not is_inside_tree():      # chiusa nello stesso istante in cui si apriva
		return
	var f: Control = get_viewport().gui_get_focus_owner()
	if f == null or not is_ancestor_of(f):
		KitMenu.fuoco(tasti_schede[scheda])


func chiudi() -> void:
	chiusa.emit()
	chiuso.emit()


func _unhandled_input(e: InputEvent) -> void:
	var pad: InputEventJoypadButton = e as InputEventJoypadButton
	var tasto: InputEventKey = e as InputEventKey
	var verso: int = 0
	if pad != null and pad.pressed:
		verso = int(pad.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(pad.button_index == JOY_BUTTON_LEFT_SHOULDER)
	elif tasto != null and tasto.pressed and not tasto.echo:      # come nell'hangar e nella campagna
		verso = int(tasto.keycode in [KEY_E, KEY_PAGEDOWN]) - int(tasto.keycode in [KEY_Q, KEY_PAGEUP])
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		chiudi()
	elif verso != 0:
		get_viewport().set_input_as_handled()
		var i: int = _indice(scheda) + verso
		apri_scheda(SCHEDE[posmod(i, SCHEDE.size())][0])
		KitMenu.fuoco(tasti_schede[scheda])


func _notification(che: int) -> void:
	if che == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		impagina.call_deferred()


static func _indice(quale: StringName) -> int:
	for i: int in SCHEDE.size():
		if SCHEDE[i][0] == quale:
			return i
	return 0


func apri_scheda(quale: StringName) -> void:
	scheda = quale
	for id: StringName in tasti_schede:
		var b: Button = tasti_schede[id]
		b.set_pressed_no_signal(id == quale)
	_riempi()


func impagina() -> void:
	if not is_inside_tree():
		return
	var v: Viewport = get_viewport()
	var p: float = KitMenu.punto(v)
	_p = p
	var fuoco: Control = v.gui_get_focus_owner()
	var fuoco_nome: String = str(fuoco.get_meta(&"chiave", "")) if fuoco != null and is_ancestor_of(fuoco) else ""
	theme.default_font_size = int(16.0 * p)
	var area: Rect2 = KitMenu.area(v)
	var in_piedi: bool = area.size.x < area.size.y
	var misura: Vector2 = area.size.min((Vector2(560.0, 780.0) if in_piedi else Vector2(820.0, 600.0)) * p)
	var carta: Rect2 = Rect2(area.get_center() - misura * 0.5, misura)
	_carta.position = carta.position
	_carta.size = carta.size
	_carta.add_theme_stylebox_override("panel", KitMenu.carta(p, 0.96))
	KitMenu.luce(_carta, 0.05, 0.12, 0.24)

	# le linguette: di lato in colonna a sinistra, in piedi a coppie (quattro sui tablet)
	if _barra != null:
		remove_child(_barra)
		_barra.queue_free()
	_barra = ScrollContainer.new()
	_barra.follow_focus = true
	_barra.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_barra)
	var griglia: GridContainer = GridContainer.new()
	griglia.columns = 1 if not in_piedi else (4 if misura.x / p >= 540.0 else 2)
	griglia.add_theme_constant_override("h_separation", int(6.0 * p))
	griglia.add_theme_constant_override("v_separation", int(2.0 * p if not in_piedi else 6.0 * p))
	griglia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_barra.add_child(griglia)
	var bordo: float = 10.0 * p
	var alto_testa: float = 52.0 * p
	var largo_barra: float = carta.size.x - bordo * 2.0 if in_piedi else clampf(carta.size.x * 0.27 / p, 170.0, 220.0) * p
	var largo_tasto: float = (largo_barra - (griglia.columns - 1) * 6.0 * p) / griglia.columns
	tasti_schede.clear()
	for sch: Array in SCHEDE:
		var b: Button = KitMenu.pulsante("piena")
		b.name = String(sch[0])
		b.set_meta(&"chiave", "scheda_" + String(sch[0]))
		b.toggle_mode = true
		b.set_pressed_no_signal(sch[0] == scheda)
		b.clip_text = true
		KitMenu.vesti(b, p)
		b.custom_minimum_size = Vector2(largo_tasto, 44.0 * p)
		KitMenu.adatta(b, Traduzioni.t(sch[1]), TemaUI.forte(), 19.0, largo_tasto - 22.0 * p, p)
		b.pressed.connect(apri_scheda.bind(sch[0]))
		griglia.add_child(b)
		tasti_schede[sch[0]] = b
	var righe: int = ceili(float(SCHEDE.size()) / griglia.columns)
	var x_titolo: float
	if in_piedi:
		_barra.position = carta.position + Vector2(bordo, alto_testa + 4.0 * p)
		_barra.size = Vector2(largo_barra, righe * 44.0 * p + (righe - 1) * 6.0 * p)
		x_titolo = carta.position.x + 16.0 * p
		var su: float = _barra.position.y + _barra.size.y + 8.0 * p
		_area_corpo = Rect2(carta.position.x + bordo, su, carta.size.x - bordo * 2.0, carta.end.y - su - bordo)
	else:
		_barra.position = carta.position + Vector2(bordo, bordo)
		_barra.size = Vector2(largo_barra, carta.size.y - bordo * 2.0)
		x_titolo = _barra.position.x + largo_barra + 18.0 * p
		var su: float = carta.position.y + alto_testa + 4.0 * p
		_area_corpo = Rect2(x_titolo - 6.0 * p, su, carta.end.x - x_titolo + 6.0 * p - bordo, carta.end.y - su - bordo)
	KitMenu.icona(tasto_chiudi, "chiudi", p, 18.0, "nudo")
	tasto_chiudi.size = Vector2(48.0, 48.0) * p
	tasto_chiudi.position = Vector2(carta.end.x - 52.0 * p, carta.position.y + 3.0 * p)
	_titolo.position = Vector2(x_titolo, carta.position.y + 4.0 * p)
	var largo_titolo: float = tasto_chiudi.position.x - x_titolo - 8.0 * p
	KitMenu.adatta(_titolo, Traduzioni.t("SETTINGS"), TemaUI.azione(), 30.0, largo_titolo, p)
	_titolo.size = Vector2(largo_titolo, 48.0 * p)
	_riempi()
	if not fuoco_nome.is_empty():
		_rimetti_fuoco.call_deferred(fuoco_nome)


func _rimetti_fuoco(chiave: String) -> void:
	for n: Node in find_children("*", "Control", true, false):
		if str(n.get_meta(&"chiave", "")) == chiave and (n as Control).is_visible_in_tree():
			KitMenu.fuoco(n as Control)
			return
	KitMenu.fuoco(tasti_schede[scheda])


func _riempi() -> void:
	if _corpo != null:
		remove_child(_corpo)
		_corpo.queue_free()
	var p: float = _p
	if scheda == &"crediti":
		_corpo = _crediti(p)
	else:
		var s: ScrollContainer = RigheMenu.scorrevole(p)
		_corpo = s
		var c: VBoxContainer = RigheMenu.colonna(s)
		c.add_theme_constant_override("separation", int(14.0 * p))
		match scheda:
			&"volo":
				_volo(c, p)
			&"comandi":
				_comandi(c, p)
			&"grafica":
				_grafica(c, p)
				if PaginaWeb.misure_visibili():
					c.add_child(RigheMenu.voce(Traduzioni.t("MEASUREMENTS"), "", false, PaginaWeb.apri_misure, p))
			&"audio":
				_audio(c, p)
			&"lingua":
				c.add_child(_scelte("", "gioco/lingua", NOMI_LINGUE.map(func(l: Array) -> Array:
					return [Traduzioni.t("Auto") if l[1] == "auto" else l[0], l[1]]), p))
			&"accesso":
				_accesso(c, p)
	_corpo.name = "Corpo"
	add_child(_corpo)
	_corpo.position = _area_corpo.position
	_corpo.size = _area_corpo.size
	# ogni comando ha un nome stabile, per ritrovare il fuoco dopo un cambio di lingua o di schermo
	var i: int = 0
	for n: Node in _corpo.find_children("*", "Control", true, false):
		if (n as Control).focus_mode == Control.FOCUS_ALL:
			n.set_meta(&"chiave", "%s_%d" % [scheda, i])
			i += 1
	_vie_del_fuoco()


## col controller destra e sinistra muovono i cursori: dall'alto del contenuto e dalla «×» si torna alle linguette
func _vie_del_fuoco() -> void:
	var linguetta: Button = tasti_schede[scheda]
	tasto_chiudi.focus_neighbor_left = tasto_chiudi.get_path_to(linguetta)
	var cursori: Array[Node] = _corpo.find_children("*", "HSlider", true, false)
	if not cursori.is_empty():
		var primo: Control = cursori[0] as Control
		primo.focus_neighbor_top = primo.get_path_to(linguetta)


func _scelte(nome: String, voce: String, opzioni: Array, p: float) -> VBoxContainer:
	var g: VBoxContainer = RigheMenu.gruppo(nome, opzioni, Impostazioni.leggi(voce), func(v: Variant) -> void: Impostazioni.scrivi(voce, v), p)
	g.set_meta(&"voce", voce)
	return g


func _si_no(nome: String, voce: String, p: float) -> VBoxContainer:
	return _scelte(nome, voce, [[Traduzioni.t("No"), false], [Traduzioni.t("Yes"), true]], p)


func _cursore(nome: String, voce: String, da: float, a: float, p: float) -> VBoxContainer:
	var v: VBoxContainer = RigheMenu.cursore(nome, Impostazioni.leggi(voce), da, a, 0.05, func(x: float) -> void: Impostazioni.scrivi(voce, x), p)
	v.set_meta(&"voce", voce)
	return v


func _volo(c: VBoxContainer, p: float) -> void:
	var modelli: Array = [[Traduzioni.t("Arcade"), "arcade"], [Traduzioni.t("Realistic"), "realistica"]]
	if Impostazioni.leggi("volo/profilo") == "personalizzata":
		modelli.append([Traduzioni.t("Custom"), "personalizzata"])
	c.add_child(_scelte(Traduzioni.t("FLIGHT MODEL"), "volo/profilo", modelli, p))
	c.add_child(_scelte(Traduzioni.t("DIFFICULTY"), "gioco/difficolta", [[Traduzioni.t("Easy"), "facile"], [Traduzioni.t("Medium"), "medio"], [Traduzioni.t("Hard"), "difficile"]], p))
	c.add_child(_si_no(Traduzioni.t("Enemy damage"), "gioco/danni_nemici", p))

	c.add_child(_si_no(Traduzioni.t("Kill cam"), "gioco/riprese", p))
	var largo: VBoxContainer = RigheMenu.cursore(Traduzioni.t("Wide angle (view from behind)"), Impostazioni.leggi("volo/vista"),
			Regia.VISTA_MIN.x, Regia.VISTA_MAX.x, 1.0, func(x: float) -> void: Impostazioni.scrivi("volo/vista", x), p, true)
	largo.set_meta(&"voce", "volo/vista")
	c.add_child(largo)


func _comandi(c: VBoxContainer, p: float) -> void:
	c.add_child(_cursore(Traduzioni.t("Sensitivity"), "comandi/sensibilita", 0.5, 1.5, p))
	c.add_child(_si_no(Traduzioni.t("Invert up/down"), "comandi/inverti_beccheggio", p))
	c.add_child(_scelte(Traduzioni.t("Touch controls"), "comandi/disposizione_tocco", [[Traduzioni.t("Right-handed"), "destra"], [Traduzioni.t("Left-handed"), "sinistra"]], p))
	c.add_child(_si_no(Traduzioni.t("Automatic fire (touch)"), "comandi/fuoco_automatico", p))
	if ComandiGiocatore.inclinazione_possibile():
		c.add_child(_si_no(Traduzioni.t("Tilt steering"), "comandi/inclinazione", p))
	c.add_child(_si_no(Traduzioni.t("Vibration"), "comandi/vibrazione", p))
	GuidaPad.aggiungi(c, p)


func _grafica(c: VBoxContainer, p: float) -> void:
	if PaginaWeb.schermo_intero_possibile():
		c.add_child(RigheMenu.gruppo(Traduzioni.t("Full screen"), [[Traduzioni.t("No"), false], [Traduzioni.t("Yes"), true]],
			PaginaWeb.a_schermo_intero(), PaginaWeb.schermo_intero, p))
	var livelli: Array = [[Traduzioni.t("Auto"), "auto"], [Traduzioni.t("Ultra"), "ultra"], [Traduzioni.t("High"), "high"], [Traduzioni.t("Medium"), "medium"], [Traduzioni.t("Low"), "low"], [Traduzioni.t("Mobile"), "mobile"]]
	if OS.has_feature("web"):      # nel browser «auto» è il livello di mezzo: vale anche per chi non ha scelto
		livelli = [[Traduzioni.t("Performance"), "web_fluida"], [Traduzioni.t("High quality"), "auto"], [Traduzioni.t("Ultra quality"), "web_ultra"]]
	c.add_child(_scelte(Traduzioni.t("Graphics quality"), "grafica/profilo", livelli, p))
	c.add_child(RigheMenu.testo(Traduzioni.t("Some graphics changes apply after you restart the game."), p))


func _audio(c: VBoxContainer, p: float) -> void:
	c.add_child(_cursore(Traduzioni.t("Master volume"), "audio/generale", 0.0, 1.0, p))
	c.add_child(_cursore(Traduzioni.t("Music volume"), "audio/musica", 0.0, 1.0, p))
	c.add_child(_cursore(Traduzioni.t("Sound effects volume"), "audio/effetti", 0.0, 1.0, p))
	c.add_child(_cursore(Traduzioni.t("Radio volume"), "audio/voci", 0.0, 1.0, p))


func _accesso(c: VBoxContainer, p: float) -> void:
	c.add_child(_si_no(Traduzioni.t("Subtitles"), "accesso/sottotitoli", p))
	c.add_child(_cursore(Traduzioni.t("Screen shake"), "accesso/scossa_camera", 0.0, 1.0, p))
	c.add_child(_scelte(Traduzioni.t("Colors"), "accesso/colori", [[Traduzioni.t("Normal"), "normali"], [Traduzioni.t("For color blindness"), "daltonici"]], p))


## un testo lungo che scorre col dito, con la rotella e con le frecce
func _crediti(p: float) -> RichTextLabel:
	var t: RichTextLabel = RichTextLabel.new()
	t.bbcode_enabled = true
	t.text = Riconoscimenti.tutto()
	# i titoli sono collegamenti alla pagina dell'autore: si aprono con un tocco, non mentre si scorre
	var trascinato: Array[float] = [0.0]
	t.meta_clicked.connect(func(meta: Variant) -> void:
		if trascinato[0] < 12.0 * p:
			OS.shell_open(str(meta)))
	t.focus_mode = Control.FOCUS_ALL
	t.add_theme_font_override("normal_font", TemaUI.note())
	t.add_theme_font_size_override("normal_font_size", int(12.0 * p))
	t.add_theme_color_override("default_color", TemaUI.CREMA)
	var f: StyleBoxFlat = KitMenu.stile(Color(0, 0, 0, 0), TemaUI.AMBRA, 2.0 * p)
	f.draw_center = false
	t.add_theme_stylebox_override("focus", f)
	t.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			trascinato[0] = 0.0
		elif e is InputEventScreenDrag:
			trascinato[0] += (e as InputEventScreenDrag).relative.length()
		elif e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask != 0:
			trascinato[0] += (e as InputEventMouseMotion).relative.length()
		var barra: VScrollBar = t.get_v_scroll_bar()
		var passo: float = 0.0
		if e.is_action_pressed(&"ui_down", true) and barra.value < barra.max_value - barra.page - 1.0:
			passo = 60.0 * p
		elif e.is_action_pressed(&"ui_up", true) and barra.value > 1.0:
			passo = -60.0 * p
		elif e is InputEventScreenDrag:
			passo = -(e as InputEventScreenDrag).relative.y
		if passo != 0.0:
			barra.value += passo
			t.accept_event())
	return t
