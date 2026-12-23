class_name SchermataBriefing
extends SchermataPalco
## Il briefing: il capo parla in primo piano; titolo, luogo, obiettivo e stelle; SALTA lascia il testo, VOLA parte.
## In piedi, e di lato sul telefono, il cartoncino ha due linguette (testo e obiettivi); dove c'è altezza (tablet e computer
## di lato) si vede tutto insieme nella colonna di sinistra. Sopra VOLA, sempre, il piano di volo: le tappe in ordine.

const SchedaPiano := preload("res://interfaccia/guida/scheda_piano.gd")

var tasto_vola: Button = KitMenu.pulsante("via")
var tasto_indietro: Button = KitMenu.pulsante("targa")
var linguette: Dictionary[StringName, Button] = {}
var scheda: StringName = &"testo"

var _titolo: Label = KitMenu.etichetta()
var _luogo: Label = KitMenu.etichetta()
var _cima: VBoxContainer = VBoxContainer.new()     # titolo e luogo
var _colonna: VBoxContainer = VBoxContainer.new()  # di lato: cima, ordini, cartoncino
var _ordini: VBoxContainer = VBoxContainer.new()
var piano: SchedaPiano = SchedaPiano.new()
var _piedi: bool = true
var _a_schede: bool = true
var _corpo: float = 1.0


func _costruisci() -> void:
	_ui.add_child(_cima)
	_ui.add_child(_colonna)
	_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_colonna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titolo.name = "Titolo"
	_luogo.name = "Luogo"
	_cima.add_child(_titolo)
	_cima.add_child(_luogo)
	_ordini.name = "Ordini"
	tasto_indietro.name = "Indietro"
	tasto_indietro.accessibility_name = "Indietro"
	tasto_indietro.pressed.connect(indietro)
	_ui.add_child(tasto_indietro)
	var gruppo: ButtonGroup = ButtonGroup.new()
	for v: Array in [[&"testo", "BRIEFING"], [&"ordini", "OBJECTIVES"]]:
		var b: Button = KitMenu.pulsante("piena")
		b.name = String(v[0])
		b.toggle_mode = true
		b.button_group = gruppo
		b.set_meta(&"chiave", v[1])
		b.set_pressed_no_signal(v[0] == scheda)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(mostra_scheda.bind(v[0]))
		linguette[v[0]] = b
		_testa.add_child(b)
	_testa.add_child(_tacche)
	_testa.add_child(tasto_salta)
	_ui.add_child(piano)
	_ui.add_child(tasto_vola)
	tasto_vola.name = "Vola"
	tasto_vola.pressed.connect(func() -> void: chiede.emit(&"vola", {}))


func imposta_missione(dati: Dictionary) -> void:
	super(dati)
	scheda = &"testo"
	linguette[scheda].set_pressed_no_signal(true)
	var id: String = id_missione()
	recita([Campagna.battuta(StringName(id + ".briefing"))], id + ".briefing")
	_tacche.quante = frasi.size()
	_tacche.fatte = 1 if parlando else 0
	piano.metti(missione)
	impagina()
	KitMenu.fuoco(tasto_vola)


func mostra_scheda(quale: StringName) -> void:
	scheda = quale
	for k: StringName in linguette:
		linguette[k].set_pressed_no_signal(k == quale)
	_aggiorna_testi()


func _principale() -> Button:
	return tasto_vola


## gli obiettivi noti in partenza (quelli che compaiono in volo restano una sorpresa) e le tre stelle
func _riempi_ordini(c: VBoxContainer, corpo: float) -> void:
	var obiettivi: PackedStringArray = []
	for o: Variant in missione.get("obiettivi", []):
		if o is Dictionary and not (o as Dictionary).has("quando") and TestiMissione.ha(str((o as Dictionary).get("testo", ""))):
			obiettivi.append(TestiMissione.testo(str((o as Dictionary)["testo"])))
	if not obiettivi.is_empty():
		c.add_child(RigheMenu.titoletto(Traduzioni.t("OBJECTIVE"), _p))
		for t: String in obiettivi:
			c.add_child(RigheMenu.testo(t, _p, corpo, TemaUI.CREMA))
	var prese: Array = Archivio.missione(id_missione())["stelle"]
	var stelle: Array = missione.get("stelle", [])
	if not stelle.is_empty():
		c.add_child(RigheMenu.titoletto(Traduzioni.t("STARS"), _p))
	for i: int in stelle.size():
		var testo: String = TestiMissione.testo(str((stelle[i] as Dictionary).get("testo", "")))
		if not testo.is_empty():
			c.add_child(StellaUI.riga(testo, i < prese.size() and int(prese[i]) > 0, corpo, _p))
	var compagni: Array[Dictionary] = Archivio.compagni(missione)
	if not compagni.is_empty():
		c.add_child(RigheMenu.titoletto(Traduzioni.t("FLYING WITH YOU"), _p))
	for chi: Dictionary in compagni:
		c.add_child(RigheMenu.compagno(chi, _p))


func _aggiorna_testi() -> void:
	var c: VBoxContainer = _colonna_nuova()
	tasto_salta.visible = parlando
	_tacche.visible = not _a_schede and parlando
	for b: Button in linguette.values():
		b.visible = _a_schede
	_testa.visible = _a_schede or parlando
	if _a_schede and scheda == &"ordini":
		_riempi_ordini(c, 14.0 * _corpo)
	elif parlando:
		if _a_schede:
			var t: Tacche = Tacche.new()
			t.quante = frasi.size()
			t.fatte = frase_ora + 1
			t.custom_minimum_size = Vector2(0.0, 4.0 * _p)
			c.add_child(t)
		c.add_child(_sottotitolo(18.0 * _corpo))
	else:
		var intero: Label = RigheMenu.testo(" ".join(frasi), _p, 16.0 * _corpo, TemaUI.CREMA)
		intero.name = "Testo"
		intero.add_theme_constant_override("line_spacing", int(5.0 * _p))
		c.add_child(intero)


func impagina() -> void:
	if not is_inside_tree():
		return
	var v: Viewport = get_viewport()
	_p = KitMenu.punto(v)
	_ui.theme.default_font_size = int(16.0 * _p)
	var area: Rect2 = KitMenu.area(v)
	var schermo: Vector2 = v.get_visible_rect().size
	_piedi = _in_piedi(area)
	_corpo = _grande(area)
	_a_schede = _piedi or area.size.y / _p < 600.0
	var id: String = id_missione()
	var lato: float = 46.0 * _p
	var spazio: float = 8.0 * _p
	_vesti_carta()
	KitMenu.icona(tasto_indietro, "indietro", _p)
	tasto_indietro.position = area.position
	tasto_indietro.size = Vector2(lato, lato)
	var largo_vola: float = minf(area.size.x, 520.0 * _p) if _piedi else clampf(area.size.x * 0.28 / _p, 220.0, 320.0) * _p
	var alto_vola: float = 68.0 * _p
	_vesti_tasto(tasto_vola, Traduzioni.t("FLY"), 32.0, Vector2(largo_vola, alto_vola))
	tasto_vola.position = Vector2(area.get_center().x - largo_vola * 0.5 if _piedi else area.end.x - largo_vola, area.end.y - alto_vola)
	for b: Button in linguette.values():
		_vesti_tasto(b, Traduzioni.t(b.get_meta(&"chiave")), 15.0, Vector2(90.0 * _p, 44.0 * _p))
	_vesti_tasto(tasto_salta, Traduzioni.t("SKIP"), 15.0, Vector2((84.0 if _a_schede else 110.0) * _p, 44.0 * _p))
	# titolo e luogo
	var largo: float = minf(area.size.x, 620.0 * _p) if _piedi else minf(area.size.x * 0.50, 560.0 * _p)
	var x: float = area.get_center().x - largo * 0.5 if _piedi else area.position.x
	var largo_titolo: float = largo - 2.0 * (lato + spazio) if _piedi else largo - lato - spazio
	_titolo_adatto(_titolo, TestiMissione.testo(id + ".titolo"), (28.0 if _piedi else 30.0) * _corpo, largo_titolo)
	KitMenu.adatta(_luogo, TestiMissione.testo(id + ".luogo"), TemaUI.note(), 13.0 * _corpo, largo - 6.0 * _p, _p)
	for l: Label in [_titolo, _luogo]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _piedi else HORIZONTAL_ALIGNMENT_LEFT
		l.add_theme_color_override("font_outline_color", Color(TemaUI.NOTTE, 0.85))
		l.add_theme_constant_override("outline_size", int(4.0 * _p))
	_luogo.add_theme_color_override("font_color", TemaUI.OTTONE.lightened(0.35))
	_cima.add_theme_constant_override("separation", int(2.0 * _p))
	_titolo.custom_minimum_size = Vector2(largo_titolo, lato)
	_titolo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if _piedi else Control.SIZE_SHRINK_BEGIN
	_colonna.add_theme_constant_override("separation", int(10.0 * _p))
	_ordini.add_theme_constant_override("separation", int(5.0 * _p))
	# il piano di volo: in piedi tra il cartoncino e VOLA, di lato sopra VOLA
	var alto_piano: float = piano.disponi(largo_vola, _p, not _piedi)
	piano.position = Vector2(tasto_vola.position.x, tasto_vola.position.y - spazio * 1.5 - alto_piano)
	_alto = 0.0
	for n: Control in [_cima, _ordini, _posto]:
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
	for n: Node in _ordini.get_children():
		_ordini.remove_child(n)
		n.queue_free()
	if _piedi:
		_colonna.visible = false
		_ui.add_child(_cima)
		_ui.add_child(_posto)
		_posa(_cima, Rect2(x, area.position.y, largo, 0.0))
		var su: float = maxf(schermo.y * MENTO, area.position.y)
		_posa(_posto, Rect2(x, su, largo, (piano.position.y - spazio if alto_piano > 0.0 else tasto_vola.position.y - spazio * 1.5) - su))
	else:
		_colonna.visible = true
		_colonna.add_child(_cima)
		_colonna.add_child(_ordini)
		_colonna.add_child(_posto)
		# il titolo sta accanto a «indietro», il resto sotto
		_titolo.custom_minimum_size = Vector2(largo_titolo, lato)
		_titolo.size_flags_horizontal = Control.SIZE_SHRINK_END
		if not _a_schede:
			_riempi_ordini(_ordini, 14.0 * _corpo)
		_posto.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_posa(_colonna, Rect2(area.position, Vector2(largo, area.size.y)))
	_ui.move_child(tasto_indietro, -1)
	_aggiorna_testi()
