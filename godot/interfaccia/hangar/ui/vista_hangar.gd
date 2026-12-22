class_name PaginaHangar
extends Control
## Sopra l'aereo scelto: indietro, nome, frecce ai lati, «i», vernici, carico (solo dove è previsto) e VOLA.
## Il resto dello schermo è «il palco»: trascinare gira la camera, una strisciata secca cambia aereo.

signal indietro
signal cambia(verso: int)
signal vernice(id: StringName)
signal carico
signal dati
signal vola
signal orbita(d_giro: float, d_beccheggio: float)

const STRISCIATA_MS: int = 260
const STRISCIATA_PT: float = 60.0

var palco: Control = Control.new()
var tasto_indietro: Button = KitMenu.pulsante("targa")
var tasto_dati: Button = KitMenu.pulsante("targa")
var precedente: Button = KitMenu.pulsante("targa")
var successivo: Button = KitMenu.pulsante("targa")
var tasto_vola: Button = KitMenu.pulsante("via")
var tasto_carico: Button = null                ## esiste solo dove razzi e bombe sono previsti
var campioni: Array[Button] = []
var riquadro: Rect2                            ## il posto lasciato all'aereo, in frazioni dello schermo
var scheda_aperta: bool = false:
	set(v):
		scheda_aperta = v
		tasto_dati.set_pressed_no_signal(v)
var rett_scheda: Rect2                         ## dove mettere il cartoncino dei dati

var _targa: Panel = Panel.new()
var _nome: Label = KitMenu.etichetta()
var _sotto: Label = KitMenu.etichetta("", TemaUI.OTTONE.lightened(0.35))
var _vuoto: Label = KitMenu.etichetta()
var _nome_aereo: String = ""
var _nome_livrea: String = ""
var _arrivo: String = ""                       ## non vuoto: l'aereo si sta scaricando
var _livree: Array[Dictionary] = []
var _scelta: StringName = &""
var _quanti: int = 0
var _area: Rect2
var _p: float = 1.0
var _premuto: bool = false
var _inizio: Vector2
var _inizio_ms: int = 0
var _strada: float = 0.0


func _init() -> void:
	name = "Vista"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.name = "Palco"
	palco.set_anchors_preset(Control.PRESET_FULL_RECT)
	palco.gui_input.connect(_gesto)
	add_child(palco)
	add_child(_targa)
	_targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_targa.add_child(_nome)
	_targa.add_child(_sotto)
	for coppia: Array in [[tasto_indietro, "Indietro"], [precedente, "Precedente"], [successivo, "Successivo"], [tasto_dati, "Dati"], [tasto_vola, "Vola"]]:
		(coppia[0] as Button).name = coppia[1]
		add_child(coppia[0])
	tasto_indietro.pressed.connect(func() -> void: indietro.emit())
	precedente.text = "<"   # non «‹»: nel carattere giapponese manca
	precedente.pressed.connect(func() -> void: cambia.emit(-1))
	successivo.text = ">"
	successivo.pressed.connect(func() -> void: cambia.emit(1))
	tasto_dati.text = "i"
	tasto_dati.toggle_mode = true
	tasto_dati.pressed.connect(func() -> void: dati.emit())
	tasto_vola.pressed.connect(func() -> void: vola.emit())
	add_child(_vuoto)
	_vuoto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vuoto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vuoto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## che cosa c'è da mostrare: aereo, sue vernici, scelta; `quanti` sono gli aerei dell'hangar
func mostra(nome_aereo: String, livree: Array[Dictionary], scelta: StringName, quanti: int) -> void:
	_nome_aereo = nome_aereo
	_arrivo = ""
	_quanti = quanti
	_scelta = scelta
	if livree != _livree:
		_livree = livree.duplicate()
		var aveva: bool = campioni.any(func(b: Button) -> bool: return b.has_focus())
		for b: Button in campioni:
			remove_child(b)
			b.queue_free()
		campioni.clear()
		for l: Dictionary in _livree:
			var b: Button = KitMenu.pulsante("nudo")
			b.name = "Vernice_" + str(l["id"])
			b.pressed.connect(func() -> void: vernice.emit(StringName(l["id"])))
			add_child(b)
			campioni.append(b)
		if aveva:
			KitMenu.fuoco.call_deferred(successivo)
	_disponi()


## l'aereo scelto si sta scaricando: al posto della vernice c'è a che punto è. parte = -1: non è arrivato e resta quello di prima
func arriva(nome_aereo: String, parte: float) -> void:
	_arrivo = Traduzioni.t("No connection: try again.") if parte < 0.0 else "%s %d%%" % [Traduzioni.t("DOWNLOADING"), int(parte * 100.0)]
	if parte >= 0.0:
		_nome_aereo = nome_aereo
	_disponi()


func _gesto(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var b: InputEventMouseButton = e
		if b.pressed:
			_premuto = true
			_inizio = b.position
			_inizio_ms = Time.get_ticks_msec()
			_strada = 0.0
		elif _premuto:
			_premuto = false
			var s: Vector2 = b.position - _inizio
			# strisciata secca e orizzontale = cambia aereo (la camera torna dov'era); trascinamento lento = gira
			if Time.get_ticks_msec() - _inizio_ms < STRISCIATA_MS and absf(s.x) > STRISCIATA_PT * _p and absf(s.x) > absf(s.y) * 1.4:
				orbita.emit(_strada, 0.0)
				cambia.emit(-int(signf(s.x)))
	elif e is InputEventMouseMotion and _premuto:
		var m: InputEventMouseMotion = e
		var d: float = -m.relative.x / _p * 0.0095
		_strada -= d
		orbita.emit(d, m.relative.y / _p * 0.0045)


func impagina(area: Rect2, p: float) -> void:
	_area = area
	_p = p
	size = get_viewport().get_visible_rect().size
	_disponi()


func _disponi() -> void:
	if _area.size.x <= 0.0 or not is_inside_tree():
		return
	var area: Rect2 = _area
	var p: float = _p
	var in_piedi: bool = area.size.x < area.size.y
	var spazio: float = 8.0 * p
	var lato: float = 48.0 * p
	var previsto: bool = SceltaVolo.carico_previsto() and _quanti > 0
	if previsto and tasto_carico == null:
		tasto_carico = KitMenu.pulsante("targa")
		tasto_carico.name = "Carico"
		tasto_carico.pressed.connect(func() -> void: carico.emit())
		add_child(tasto_carico)
	elif not previsto and tasto_carico != null:
		remove_child(tasto_carico)
		tasto_carico.queue_free()
		tasto_carico = null
	var vuoto: bool = _quanti == 0
	precedente.visible = _quanti > 1
	successivo.visible = _quanti > 1
	tasto_dati.visible = not vuoto
	_targa.visible = not vuoto
	_vuoto.visible = vuoto
	for b: Button in [tasto_indietro, precedente, successivo, tasto_dati, tasto_vola]:
		KitMenu.vesti(b, p)
	tasto_indietro.size = Vector2(lato if in_piedi else 124.0 * p, lato)
	tasto_indietro.position = area.position
	tasto_indietro.clip_text = true
	KitMenu.adatta(tasto_indietro, "×" if in_piedi else "< " + Traduzioni.t("BACK"), TemaUI.testo() if in_piedi else TemaUI.titoli(), 24.0 if in_piedi else 17.0, tasto_indietro.size.x - 22.0 * p, p)
	tasto_dati.size = Vector2(lato, lato)
	tasto_dati.position = Vector2(area.end.x - lato, area.position.y)
	KitMenu.carattere(tasto_dati, TemaUI.titoli(), 24.0 * p)
	# la targa col nome: di lato in alto al centro, in piedi fra le frecce
	var alta: float = 50.0 * p
	var larga: float = minf(320.0 * p, area.size.x - 2.0 * (lato + spazio)) if in_piedi else 320.0 * p
	var y_targa: float = area.position.y + (lato + spazio if in_piedi else 0.0)
	_targa.position = Vector2(area.get_center().x - larga * 0.5, y_targa)
	_targa.size = Vector2(larga, alta)
	_targa.add_theme_stylebox_override("panel", KitMenu.stile(Color(TemaUI.NOTTE, 0.72), Color(TemaUI.OTTONE, 0.7), p, 0.0, 6.0 * p))
	for l: Label in [_nome, _sotto]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
	KitMenu.adatta(_nome, _nome_aereo, TemaUI.titoli(), 20.0, larga - 16.0 * p, p)
	_nome.position = Vector2(8.0 * p, 3.0 * p)
	_nome.size = Vector2(larga - 16.0 * p, 27.0 * p)
	_nome_livrea = ""
	for l: Dictionary in _livree:
		if StringName(l["id"]) == _scelta:
			_nome_livrea = Traduzioni.intera(str(l.get("nome", l["id"])))
	KitMenu.adatta(_sotto, _arrivo if not _arrivo.is_empty() else _nome_livrea if not _nome_livrea.is_empty() else Traduzioni.t("STANDARD"), TemaUI.testo(), 13.0, larga - 16.0 * p, p)
	_sotto.position = Vector2(8.0 * p, 29.0 * p)
	_sotto.size = Vector2(larga - 16.0 * p, 17.0 * p)
	# frecce
	precedente.size = Vector2(lato, alta if in_piedi else 76.0 * p)
	successivo.size = precedente.size
	var y_frecce: float = y_targa if in_piedi else area.get_center().y - precedente.size.y * 0.5
	precedente.position = Vector2(area.position.x, y_frecce)
	successivo.position = Vector2(area.end.x - lato, y_frecce)
	for b: Button in [precedente, successivo]:
		KitMenu.carattere(b, TemaUI.titoli(), 34.0 * p)
	# in fondo: VOLA, vernici, carico
	var h_vola: float = 60.0 * p
	tasto_vola.size = Vector2(minf(area.size.x, 460.0 * p), h_vola) if in_piedi else Vector2(clampf(area.size.x * 0.2 / p, 160.0, 260.0) * p, h_vola)
	tasto_vola.position = Vector2(area.get_center().x - tasto_vola.size.x * 0.5, area.end.y - h_vola) if in_piedi else area.end - tasto_vola.size
	tasto_vola.clip_text = true
	KitMenu.adatta(tasto_vola, Traduzioni.t("FLY"), TemaUI.titoli(), 28.0, tasto_vola.size.x - 24.0 * p, p)
	var passo: float = 54.0 * p
	var fila: float = passo * campioni.size() - 6.0 * p
	var y_campioni: float = tasto_vola.position.y - lato - spazio if in_piedi else area.end.y - lato
	for i: int in campioni.size():
		var b: Button = campioni[i]
		b.visible = campioni.size() > 1   # con una vernice sola non c'è niente da scegliere: un pallino da solo non dice nulla
		b.size = Vector2(lato, lato)
		b.position = Vector2(area.get_center().x - fila * 0.5 + passo * i, y_campioni)
		_vesti_campione(b, _livree[i], StringName(_livree[i]["id"]) == _scelta, p)
	var fondo: float = y_campioni if campioni.size() > 1 else (tasto_vola.position.y if in_piedi else area.end.y - 8.0 * p)
	if tasto_carico != null:
		KitMenu.vesti(tasto_carico, p)
		tasto_carico.clip_text = true
		tasto_carico.size = Vector2(196.0 * p, lato)
		if in_piedi:
			tasto_carico.position = Vector2(area.get_center().x - tasto_carico.size.x * 0.5, fondo - lato - spazio)
			fondo = tasto_carico.position.y
		else:
			tasto_carico.position = Vector2(area.position.x, area.end.y - lato)
		KitMenu.adatta(tasto_carico, Traduzioni.t("LOADOUT") + ": " + Traduzioni.t(SceltaVolo.NOMI_CARICHI[SceltaVolo.carico]), TemaUI.titoli(), 16.0, tasto_carico.size.x - 24.0 * p, p)
	_vuoto.text = Traduzioni.t("The hangar is empty: no aircraft yet.")
	KitMenu.carattere(_vuoto, TemaUI.testo(), 16.0 * p)
	var fondino: StyleBoxFlat = KitMenu.stile(Color(TemaUI.NOTTE, 0.78), Color(TemaUI.OTTONE, 0.7), p, 0.0, 6.0 * p)
	fondino.set_content_margin_all(10.0 * p)
	_vuoto.add_theme_stylebox_override("normal", fondino)
	_vuoto.size = Vector2(minf(area.size.x - 32.0 * p, 420.0 * p), 72.0 * p)
	_vuoto.position = Vector2(area.get_center().x - _vuoto.size.x * 0.5, area.position.y + area.size.y * 0.26)
	_riquadri(area, p, in_piedi, fondo, y_targa + alta)


func _riquadri(area: Rect2, p: float, in_piedi: bool, fondo: float, sotto_targa: float) -> void:
	var vista: Vector2 = get_viewport().get_visible_rect().size
	var r: Rect2
	if in_piedi:
		var alto: float = sotto_targa + 6.0 * p
		var h_scheda: float = minf(230.0 * p, (fondo - alto) * 0.5)
		rett_scheda = Rect2(area.position.x, fondo - h_scheda - 8.0 * p, area.size.x, h_scheda)
		var giu: float = rett_scheda.position.y if scheda_aperta else fondo
		r = Rect2(area.position.x + 4.0 * p, alto, area.size.x - 8.0 * p, giu - alto - 6.0 * p)
	else:
		var larga: float = clampf(area.size.x * 0.34 / p, 260.0, 340.0) * p
		rett_scheda = Rect2(area.end.x - larga, area.position.y + 56.0 * p, larga, tasto_vola.position.y - area.position.y - 64.0 * p)
		var x0: float = area.position.x + 56.0 * p
		var x1: float = rett_scheda.position.x - 8.0 * p if scheda_aperta else area.end.x - 56.0 * p
		var giu: float = fondo - 4.0 * p
		if not scheda_aperta and tasto_vola.position.x < x1:
			giu = minf(giu, tasto_vola.position.y - 4.0 * p)
		if tasto_carico != null:
			giu = minf(giu, tasto_carico.position.y - 4.0 * p)
		r = Rect2(x0, sotto_targa + 2.0 * p, x1 - x0, giu - sotto_targa - 2.0 * p)
	if scheda_aperta and not in_piedi:
		# la scheda occupa il lato destro: la freccia si sposta accanto, l'aereo si cambia ancora
		successivo.position.x = rett_scheda.position.x - successivo.size.x - 8.0 * p
		r.size.x = successivo.position.x - 8.0 * p - r.position.x
	riquadro = Rect2(r.position / vista, r.size / vista)


func _vesti_campione(b: Button, l: Dictionary, scelto: bool, p: float) -> void:
	var tinta: String = str(l.get("campione", l.get("tinta", "")))
	var colore: Color = Color(tinta) if not tinta.is_empty() else TemaUI.CARTA
	var s: StyleBoxFlat = KitMenu.stile(colore, TemaUI.AMBRA if scelto else Color(TemaUI.NOTTE, 0.85), (4.0 if scelto else 2.0) * p, 0.0, 4.0 * p)
	s.set_corner_radius_all(int(24.0 * p))
	for stato: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(stato, s)
	var f: StyleBoxFlat = KitMenu.stile(Color(0, 0, 0, 0), Color.WHITE, 2.0 * p)
	f.draw_center = false
	f.set_corner_radius_all(int(28.0 * p))
	for k: String in ["left", "top", "right", "bottom"]:
		f.set("expand_margin_" + k, 4.0 * p)
	b.add_theme_stylebox_override("focus", f)
	b.set_meta(&"scelto", scelto)
