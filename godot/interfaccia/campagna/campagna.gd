class_name SchermoCampagna
extends Control
## La campagna in un solo schermo, senza elenchi da scorrere: i tre atti, la carta con le dieci operazioni e la scheda
## dell'operazione aperta con le sue otto missioni. Si sceglie una missione e si parte con VOLA.
## Colonna sinistra = la strada principale (1-4), destra = secondarie e lato giapponese.

signal chiusa
signal vola                      ## la missione è già in SceltaVolo
signal missione_scelta
signal nuove                     ## si vuole l'elenco delle missioni nuove fatte nella Regia

const ALTA_TESTA: float = 44.0
const ALTA_SCHEDA: float = 62.0  ## la testa della scheda: frecce, nome, periodo, stelle
const ALTA_SCHEDA_BASSA: float = 46.0   ## sul telefono di lato periodo e stelle stanno sulla stessa riga
const ALTA_FONDO: float = 58.0
const ALTA_FONDO_BASSA: float = 52.0
const TESSERA_MIN: float = 54.0
const TESSERA_MAX: float = 84.0
const TESSERA_MAX_GRANDE: float = 112.0  ## su tablet e computer
const SPAZIO: float = 6.0

var operazione: int = 1
var missione: StringName = &""             ## quella mostrata in fondo (anche se non si può ancora volare)
var carta: CartaPacifico = CartaPacifico.new()
var leggenda: LeggendaCampagna = LeggendaCampagna.new()   ## che cosa vogliono dire i segni delle tessere
var targhe: Array[TargaOperazione] = []
var atti: Array[Button] = []
var tasto_nuove: Button = KitMenu.pulsante("piena")   ## accanto agli atti, solo se è pubblicato qualcosa
var tessere: Array[TesseraMissione] = []
var tasto_indietro: Button = KitMenu.pulsante("targa")
var precedente: Button = KitMenu.pulsante("targa")
var successiva: Button = KitMenu.pulsante("targa")
var tasto_vola: Button = KitMenu.pulsante("via")

var _titolo: Label = KitMenu.etichetta()
var _totale: Label = KitMenu.etichetta()
var _stella: StellaUI = StellaUI.new(true)
var _scheda: Panel = Panel.new()
var _nome: Label = KitMenu.etichetta()
var _periodo: Label = KitMenu.etichetta("", TemaUI.OTTONE.lightened(0.35))
var _conto: Label = KitMenu.etichetta("", TemaUI.SPENTO)
var _stella_op: StellaUI = StellaUI.new(true)
var _dati: Label = KitMenu.etichetta()
var _luogo: Label = KitMenu.etichetta("", TemaUI.SPENTO)
var _prossima: StringName = &""
var _posto: Rect2                # dove le targhe possono stare
var _angoli: PackedVector2Array       # dove può stare la legenda, dal posto preferito in giù
var _p: float = 1.0
var _scarti: Dictionary[int, Vector2] = {}
var _inizio: Vector2
var _striscia: bool = false


func _init() -> void:
	name = "Campagna"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_gesto)
	add_child(carta)
	for o: int in StatoCampagna.operazioni().size():
		var t: TargaOperazione = TargaOperazione.new(o + 1)
		t.pressed.connect(apri_operazione.bind(o + 1))
		targhe.append(t)
		carta.add_child(t)
	add_child(leggenda)
	add_child(_scheda)
	_scheda.name = "Scheda"
	_scheda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for v: Array in [[tasto_indietro, "Indietro"], [precedente, "Precedente"], [successiva, "Successiva"], [tasto_vola, "Vola"]]:
		(v[0] as Button).name = v[1]
		add_child(v[0])
	for v: Array in [[_titolo, "Titolo"], [_totale, "Totale"], [_nome, "Nome"], [_periodo, "Periodo"], [_conto, "Conto"], [_dati, "Dati"], [_luogo, "Luogo"]]:
		(v[0] as Label).name = v[1]
		(v[0] as Label).clip_text = true
		add_child(v[0])
	for stella: StellaUI in [_stella, _stella_op]:
		stella.custom_minimum_size = Vector2.ZERO
		add_child(stella)
	for a: int in StatoCampagna.ATTI.size():
		var b: Button = KitMenu.pulsante("piena")
		b.name = "Atto%d" % (a + 1)
		b.toggle_mode = true
		b.pressed.connect(apri_atto.bind(a + 1))
		atti.append(b)
		add_child(b)
	tasto_nuove.name = "Nuove"
	tasto_nuove.pressed.connect(func() -> void: nuove.emit())
	add_child(tasto_nuove)
	for i: int in 8:
		var t: TesseraMissione = TesseraMissione.new()
		t.pressed.connect(_premuta.bind(t))
		t.focus_entered.connect(func() -> void: mostra(t.id))
		tessere.append(t)
		add_child(t)
	precedente.accessibility_name = "Precedente"
	successiva.accessibility_name = "Successiva"
	precedente.pressed.connect(cambia.bind(-1))
	successiva.pressed.connect(cambia.bind(1))
	tasto_indietro.pressed.connect(func() -> void: chiusa.emit())
	tasto_vola.pressed.connect(parti)
	_luogo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_luogo.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	carta.mossa.connect(_posa_targhe)


func _ready() -> void:
	get_viewport().size_changed.connect(impagina.bind(true))
	_prossima = StatoCampagna.prossima()
	missione = SceltaVolo.missione_campagna
	operazione = maxi(1, StatoCampagna.operazione_di(missione))
	impagina(true)
	primo_fuoco()


func primo_fuoco() -> void:
	for t: TesseraMissione in tessere:
		if t.id == missione:
			KitMenu.fuoco(t)


func _notification(che: int) -> void:
	if che == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		impagina.call_deferred(true)


static func atto_di(quale: int) -> int:
	return int((StatoCampagna.operazioni()[quale - 1] as Dictionary)["atto"])


# ---------------------------------------------------------------- scegliere

func apri_operazione(quale: int) -> void:
	if quale == operazione:
		return
	operazione = quale
	missione = _da_mostrare(quale)
	impagina()


## l'atto si apre sull'operazione dove c'è la prossima missione, o sulla prima che ha qualcosa da volare
func apri_atto(atto: int) -> void:
	if atto != atto_di(operazione):
		var sue: Array = range(1, targhe.size() + 1).filter(func(o: int) -> bool: return atto_di(o) == atto)
		var dove: int = sue[0]
		for o: int in sue:
			if StatoCampagna.operazione_di(_prossima) == o or (not StatoCampagna.pronta(dove) and StatoCampagna.pronta(o)):
				dove = o
		apri_operazione(dove)
	else:
		impagina()


func cambia(verso: int) -> void:
	apri_operazione(wrapi(operazione + verso, 1, targhe.size() + 1))


## aprendo un'operazione si guarda la prossima missione, se è qui, o la prima che si può volare
func _da_mostrare(quale: int) -> StringName:
	var sue: Array[StringName] = StatoCampagna.missioni(quale)
	if sue.has(_prossima):
		return _prossima
	for s: Array in [[StatoCampagna.Stato.APERTA], [StatoCampagna.Stato.FATTA]]:
		for id: StringName in sue:
			if StatoCampagna.stato(id) == s[0]:
				return id
	return sue[0]


func mostra(id: StringName) -> void:
	if id == missione or id == &"":
		return
	missione = id
	_scritte()


func _premuta(t: TesseraMissione) -> void:
	mostra(t.id)
	if StatoCampagna.si_gioca(t.id):
		SceltaVolo.scegli(&"campagna", t.id)
		missione_scelta.emit()
		if _coi_tasti():   # col controller: A sceglie, ancora A vola
			tasto_vola.grab_focus()


func _coi_tasti() -> bool:
	var chi: Control = get_viewport().gui_get_focus_owner()
	return chi != null and chi.has_focus(true)


func parti() -> void:
	if StatoCampagna.si_gioca(missione):
		SceltaVolo.scegli(&"campagna", missione)
		vola.emit()


func _unhandled_input(e: InputEvent) -> void:
	var tasto: InputEventKey = e as InputEventKey
	var pad: InputEventJoypadButton = e as InputEventJoypadButton
	if not ((tasto != null and tasto.pressed and not tasto.echo) or (pad != null and pad.pressed)):
		return
	if (pad != null and pad.button_index == JOY_BUTTON_LEFT_SHOULDER) or (tasto != null and tasto.keycode in [KEY_Q, KEY_PAGEUP]):
		_cambia_coi_tasti(-1)
	elif (pad != null and pad.button_index == JOY_BUTTON_RIGHT_SHOULDER) or (tasto != null and tasto.keycode in [KEY_E, KEY_PAGEDOWN]):
		_cambia_coi_tasti(1)
	elif pad != null and pad.button_index == JOY_BUTTON_START:
		parti()
	else:
		return
	get_viewport().set_input_as_handled()


## coi tasti dorsali il fuoco va sulla missione da guardare, dovunque fosse
func _cambia_coi_tasti(verso: int) -> void:
	cambia(verso)
	for t: TesseraMissione in tessere:
		if t.id == missione:
			t.grab_focus()


## una strisciata di lato cambia operazione, come le pagine
func _gesto(e: InputEvent) -> void:
	var b: InputEventMouseButton = e as InputEventMouseButton
	if b == null or b.button_index != MOUSE_BUTTON_LEFT:
		return
	if b.pressed:
		_inizio = b.position
		_striscia = true
	elif _striscia:
		_striscia = false
		var s: Vector2 = b.position - _inizio
		if absf(s.x) > 60.0 * _p and absf(s.x) > absf(s.y) * 1.6:
			cambia(-int(signf(s.x)))


# ---------------------------------------------------------------- disposizione

func impagina(subito: bool = false) -> void:
	var v: Viewport = get_viewport()
	var p: float = KitMenu.punto_scena(v)   # su computer e tablet scritte e tasti crescono
	var area: Rect2 = KitMenu.area(v)
	var vista: Vector2 = v.get_visible_rect().size
	_p = p
	carta.punto = p
	var in_piedi: bool = area.size.x < area.size.y
	var testa: float = ALTA_TESTA * p
	var spazio: float = SPAZIO * p
	for b: Button in [tasto_vola, tasto_nuove] + atti:
		KitMenu.vesti(b, p)
	KitMenu.icona(precedente, "precedente", p, 24.0)
	KitMenu.icona(successiva, "avanti", p, 24.0)
	# la scheda: in piedi sta in fondo ed è larga quanto lo schermo, di lato è una colonna a destra. Il suo fondo arriva
	# sempre ai bordi veri dello schermo
	var bassa: bool = not in_piedi and area.size.y < 480.0 * p
	var alta_testa: float = (ALTA_SCHEDA_BASSA if bassa else ALTA_SCHEDA) * p
	var alta_fondo: float = (ALTA_FONDO_BASSA if bassa else ALTA_FONDO) * p
	var bordo: float = (0.0 if bassa else 10.0) * p
	var largo: float = minf(area.size.x, 720.0 * p) if in_piedi else clampf(area.size.x * 0.52, 330.0 * p, 600.0 * p)
	var fissa: float = alta_testa + alta_fondo + 5.0 * spazio + (bordo if in_piedi else 2.0 * bordo)
	var massima: float = area.size.y - fissa - (testa + 2.0 * spazio + maxf(area.size.y * 0.27, (150.0 + ALTA_TESTA) * p) if in_piedi else 0.0)
	var tessera: float = clampf(massima / 4.0, TESSERA_MIN * p, (TESSERA_MAX if largo < 520.0 * p else TESSERA_MAX_GRANDE) * p)
	var alta: float = fissa + 4.0 * tessera
	var rett: Rect2 = Rect2(area.end.x - largo, area.get_center().y - alta * 0.5, largo, alta)
	var fondo: Rect2 = Rect2(rett.position.x - 12.0 * p, 0.0, vista.x - rett.position.x + 12.0 * p, vista.y)
	if in_piedi:
		rett.position = Vector2(area.get_center().x - largo * 0.5, area.end.y - alta)
		fondo = Rect2(0.0, rett.position.y, vista.x, vista.y - rett.position.y)
	_scheda.position = fondo.position
	_scheda.size = fondo.size
	var s: StyleBoxFlat = KitMenu.stile(Color(TemaUI.NOTTE, 0.97), Color(TemaUI.AMBRA, 0.45), 0.0, 0.0, 18.0 * p)
	s.set_corner_radius_all(0)
	if in_piedi:       # il foglio sale dal basso, con gli angoli tondi e un filo d'ambra
		s.border_width_top = int(2.0 * p)
		s.corner_radius_top_left = int(22.0 * p)
		s.corner_radius_top_right = int(22.0 * p)
	else:
		s.border_width_left = int(2.0 * p)
	_scheda.add_theme_stylebox_override("panel", s)
	KitMenu.luce(_scheda, 0.06, 0.22, 0.0)
	var x: float = rett.position.x
	var y: float = rett.position.y + bordo
	_impagina_testa_scheda(Rect2(x, y, largo, alta_testa), bassa)
	y += alta_testa + spazio
	for i: int in tessere.size():
		var t: TesseraMissione = tessere[i]
		t.size = Vector2((largo - spazio) * 0.5, tessera)
		t.position = Vector2(x + (i / 4) * (t.size.x + spazio), y + (i % 4) * (tessera + spazio))
	y += 4.0 * (tessera + spazio)
	var w_vola: float = clampf(largo * 0.34, 112.0 * p, 180.0 * p)
	tasto_vola.size = Vector2(w_vola, alta_fondo)
	tasto_vola.position = Vector2(x + largo - w_vola, y)
	tasto_vola.clip_text = true
	_dati.position = Vector2(x + 4.0 * p, y)
	_dati.size = Vector2(largo - w_vola - 12.0 * p, 17.0 * p)
	_luogo.position = Vector2(_dati.position.x, y + 17.0 * p)
	_luogo.size = Vector2(_dati.size.x, alta_fondo - 17.0 * p)
	# la testata e gli atti, sopra la carta
	var libera: Rect2 = Rect2(area.position, Vector2(area.size.x if in_piedi else fondo.position.x - area.position.x - spazio, area.size.y))
	_impagina_testata(Rect2(libera.position, Vector2(libera.size.x, testa)))
	var y_atti: float = rett.position.y - testa - spazio if in_piedi else area.end.y - testa
	var w_atti: float = minf(libera.size.x, 560.0 * p)
	tasto_nuove.visible = not MissioniSalvate.tutte().is_empty()
	var fila: Array[Button] = atti.duplicate()
	if tasto_nuove.visible:
		fila.append(tasto_nuove)
	for i: int in fila.size():
		var b: Button = fila[i]
		b.size = Vector2((w_atti - (fila.size() - 1) * spazio) / fila.size(), testa)
		b.position = Vector2(libera.get_center().x - w_atti * 0.5 + i * (b.size.x + spazio), y_atti)
		b.clip_text = true
		b.set_pressed_no_signal(i + 1 == atto_di(operazione))
		for stile: String in ["normal", "hover", "pressed", "hover_pressed"]:
			b.get_theme_stylebox(stile).content_margin_left = 4.0 * p
			b.get_theme_stylebox(stile).content_margin_right = 4.0 * p
		var posto: float = b.size.x - 10.0 * p
		if b == tasto_nuove:
			KitMenu.adatta(b, Traduzioni.t("NEW"), TemaUI.forte(), 17.0, posto, p)
			continue
		var atto: String = Traduzioni.t(StatoCampagna.ATTI[i])
		if TemaUI.corpo_adatto("III · " + atto, TemaUI.forte(), int(17.0 * p), int(ceil(TemaUI.CORPO_MINIMO * p)), posto) > 0:
			atto = "%s · %s" % ["III".left(i + 1), atto]   # il numero solo se ci sta
		KitMenu.adatta(b, atto, TemaUI.forte(), 17.0, posto, p)
	carta.position = Vector2.ZERO
	carta.size = Vector2(vista.x, fondo.position.y) if in_piedi else Vector2(fondo.position.x, vista.y)
	# la legenda dei segni sta sulla carta, subito sopra gli atti: le targhe le lasciano il posto.
	# Sul telefono in piedi è una colonnina nell'angolo, così la carta non perde una striscia e i nomi restano
	var colonnina: bool = in_piedi and libera.size.x < 500.0 * p
	var misura: Vector2 = leggenda.impagina(minf(libera.size.x, 560.0 * p), p, colonnina)
	var sx: float = libera.end.x - misura.x if colonnina else libera.get_center().x - misura.x * 0.5
	leggenda.position = Vector2(sx, y_atti - misura.y - spazio * 0.5).floor()
	_angoli = PackedVector2Array([leggenda.position])
	if colonnina:   # in basso a sinistra, poi gli angoli sotto la testata
		var alto: float = floorf(libera.position.y + testa)
		_angoli.append_array([Vector2(libera.position.x, leggenda.position.y).floor(), Vector2(sx, alto).floor(), Vector2(libera.position.x, alto).floor()])
	var fondo_targhe: float = y_atti if colonnina else leggenda.position.y
	_posto = Rect2(libera.position.x, libera.position.y + testa, libera.size.x, fondo_targhe - libera.position.y - testa).grow(-4.0 * p)
	_inquadra(subito)
	_scritte()


func _impagina_testata(r: Rect2) -> void:
	var p: float = _p
	KitMenu.icona(tasto_indietro, "indietro", p, 22.0)
	tasto_indietro.size = Vector2(r.size.y, r.size.y)
	tasto_indietro.position = r.position
	var stelle: String = "%d/%d" % [StatoCampagna.stelle_in_tutto(), 3 * targhe.size() * tessere.size()]
	var w: float = 78.0 * p
	KitMenu.adatta(_totale, stelle, TemaUI.note(), 15.0, w, p)
	_totale.size = Vector2(w, r.size.y)
	_totale.position = Vector2(r.end.x - w, r.position.y)
	_stella.size = Vector2(18.0, 18.0) * p
	_stella.position = Vector2(r.end.x - w - 24.0 * p, r.get_center().y - 9.0 * p)
	var x: float = r.position.x + r.size.y + 10.0 * p
	var largo: float = _stella.position.x - x - 8.0 * p
	var scritta: String = Traduzioni.t("CAMPAIGN")
	# chi arriva qui deve capire subito che può scegliere qualunque missione (se la riga ci sta)
	var aperta: String = scritta + " · " + Traduzioni.t("ALL OPEN")
	if not StatoCampagna.graduale and TemaUI.corpo_adatto(aperta, TemaUI.azione(), int(27.0 * p), int(ceil(TemaUI.CORPO_MINIMO * p)), largo) > 0:
		scritta = aperta
	KitMenu.adatta(_titolo, scritta, TemaUI.azione(), 27.0, largo, p)
	_titolo.position = Vector2(x, r.position.y)
	_titolo.size = Vector2(largo, r.size.y)
	for l: Label in [_titolo, _totale]:
		l.add_theme_color_override("font_outline_color", Color(TemaUI.NOTTE, 0.85))
		l.add_theme_constant_override("outline_size", int(5.0 * p))


func _impagina_testa_scheda(r: Rect2, bassa: bool) -> void:
	var p: float = _p
	var freccia: Vector2 = Vector2(46.0 * p, maxf(44.0 * p, r.size.y - 8.0 * p))
	for b: Button in [precedente, successiva]:
		b.size = freccia
	var y_freccia: float = r.get_center().y - freccia.y * 0.5
	precedente.position = Vector2(r.position.x, y_freccia)
	successiva.position = Vector2(r.end.x - freccia.x, y_freccia)
	var x: float = r.position.x + freccia.x + 8.0 * p
	var largo: float = r.size.x - 2.0 * (freccia.x + 8.0 * p)
	KitMenu.adatta(_nome, Traduzioni.t(StatoCampagna.OPERAZIONI[operazione - 1]["nome"]), TemaUI.forte(), 23.0, largo, p)
	KitMenu.adatta(_conto, "%d/%d" % [StatoCampagna.stelle(operazione), 3 * tessere.size()], TemaUI.note(), 13.0, largo, p)
	var w_stelle: float = _largo_di(_conto) + 18.0 * p
	var w_periodo: float = largo - (w_stelle + 12.0 * p if bassa else 0.0)
	KitMenu.adatta(_periodo, Traduzioni.t("OPERATION {}", [operazione]) + " · " + StatoCampagna.periodo(operazione), TemaUI.note(), 14.0, w_periodo, p)
	if _largo_di(_periodo) > w_periodo:   # il numero è già sulla targa: se lo spazio non basta restano i mesi
		KitMenu.adatta(_periodo, StatoCampagna.periodo(operazione), TemaUI.note(), 14.0, w_periodo, p)
	_nome.position = r.position + Vector2(freccia.x + 8.0 * p, 0.0)
	_nome.size = Vector2(largo, 25.0 * p)
	_periodo.position = Vector2(x, r.position.y + 25.0 * p)
	_periodo.size = Vector2(largo, 18.0 * p)
	var x_stelle: float = r.get_center().x - w_stelle * 0.5
	var y_stelle: float = r.position.y + (25.0 if bassa else 44.0) * p
	if bassa:   # periodo e stelle sulla stessa riga, insieme al centro
		var tutto: float = _largo_di(_periodo) + 12.0 * p + w_stelle
		_periodo.position.x = r.get_center().x - tutto * 0.5
		_periodo.size.x = _largo_di(_periodo)
		x_stelle = r.get_center().x + tutto * 0.5 - w_stelle
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_periodo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stella_op.size = Vector2(14.0, 14.0) * p
	_stella_op.position = Vector2(x_stelle, y_stelle + 2.0 * p)
	_conto.position = Vector2(x_stelle + 18.0 * p, y_stelle)
	_conto.size = Vector2(w_stelle - 18.0 * p + 1.0, 18.0 * p)


static func _largo_di(l: Label) -> float:
	return ceilf(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x) + 1.0


## le scritte della missione guardata e lo stato delle otto tessere
func _scritte() -> void:
	var p: float = _p
	var sue: Array[StringName] = StatoCampagna.missioni(operazione)
	for i: int in tessere.size():
		var t: TesseraMissione = tessere[i]
		t.visible = i < sue.size()
		if t.visible:
			t.scelta = sue[i] == missione
			t.prossima = sue[i] == _prossima
			t.mostra(sue[i], p)
	var m: Dictionary = StatoCampagna.missione(missione)
	var stato: StatoCampagna.Stato = StatoCampagna.stato(missione)
	var ruolo: String = {"principale": "MAIN MISSION", "finale": "FINAL MISSION", "secondaria": "SIDE MISSION", "giapponese": "JAPANESE SIDE"}[m["ruolo"]]
	KitMenu.adatta(_dati, Traduzioni.t(ruolo), TemaUI.voci(), 16.0, _dati.size.x, p)
	_dati.add_theme_color_override("font_color", TemaUI.AMBRA)
	var sotto: String = StatoCampagna.giorno(m["data"])
	if stato == StatoCampagna.Stato.CHIUSA:
		sotto = Traduzioni.t("Opens after {}", [StatoCampagna.titolo(StatoCampagna.attesa(missione))])
	elif stato == StatoCampagna.Stato.IN_ARRIVO:
		sotto = Traduzioni.t("COMING SOON") + " · " + sotto
	else:
		sotto = TestiMissione.testo(missione + ".luogo").get_slice(". ", 0)
	TesseraMissione.scrivi(_luogo, sotto, TemaUI.note(), 14.0, p)
	tasto_vola.visible = StatoCampagna.si_gioca(missione)
	KitMenu.adatta(tasto_vola, Traduzioni.t("FLY"), TemaUI.azione(), 30.0, tasto_vola.size.x - 24.0 * p, p)


# ---------------------------------------------------------------- la carta

func _inquadra(subito: bool) -> void:
	var atto: int = atto_di(operazione)
	var punti: Array[Vector2] = []
	carta.rotta.clear()
	carta.rotta_fatta = 0
	for t: TargaOperazione in targhe:
		t.punto = _p
		t.size = Vector2(44.0, 44.0) * _p
		t.visible = atto_di(t.numero) == atto
		t.scelta = t.numero == operazione
		t.pronta = StatoCampagna.pronta(t.numero)
		t.finita = StatoCampagna.finita(t.numero)
		t.prossima = StatoCampagna.operazione_di(_prossima) == t.numero
		t.tooltip_text = ""
		t.queue_redraw()
		# la rotta della guerra: le operazioni dell'atto, venendo dall'ultima di quello prima
		if t.visible or (t.numero < targhe.size() and atto_di(t.numero + 1) == atto):
			if t.visible and t.numero > 1 and StatoCampagna.finita(t.numero - 1):
				carta.rotta_fatta = carta.rotta.size()
			carta.rotta.append(StatoCampagna.OPERAZIONI[t.numero - 1]["punto"])
		if t.visible:
			punti.append(StatoCampagna.OPERAZIONI[t.numero - 1]["punto"])
	carta.inquadra(punti, _posto.grow(-26.0 * _p), subito)
	_scosta()
	_posa_targhe()


## due targhe non si montano mai sopra: si scostano quanto basta, partendo dai posti a carta ferma
func _scosta() -> void:
	var posti: Dictionary[int, Vector2] = {}
	for t: TargaOperazione in targhe:
		if t.visible:
			posti[t.numero] = carta.dove(StatoCampagna.OPERAZIONI[t.numero - 1]["punto"], true)
	var veri: Dictionary[int, Vector2] = posti.duplicate()
	var limite: Rect2 = _posto.grow(-22.0 * _p)
	for giro: int in 60:
		for a: int in posti:
			for b: int in posti:
				if b <= a:
					continue
				var d: Vector2 = posti[b] - posti[a]
				# i tasti sono quadrati: basta che siano lontani in un verso, quello in cui lo sono già di più
				var asse: int = Vector2.AXIS_X if absf(d.x) >= absf(d.y) else Vector2.AXIS_Y
				var manca: float = 46.0 * _p - absf(d[asse])
				if manca > 0.0:
					var spinta: Vector2 = Vector2.ZERO
					spinta[asse] = manca * 0.5 * (1.0 if d[asse] >= 0.0 else -1.0)
					posti[a] -= spinta
					posti[b] += spinta
		for a: int in posti:
			posti[a] = posti[a].clamp(limite.position, limite.end)
	_scarti.clear()
	for a: int in posti:
		_scarti[a] = posti[a] - veri[a]


func _posa_targhe() -> void:
	var presi: Array[Rect2] = []
	for t: TargaOperazione in targhe:
		if not t.visible or not _scarti.has(t.numero):
			continue
		var scarto: Vector2 = _scarti[t.numero]
		var c: Vector2 = carta.dove(StatoCampagna.OPERAZIONI[t.numero - 1]["punto"]) + scarto
		t.position = c - t.size * 0.5
		t.ancora = -scarto
		presi.append(Rect2(t.position, t.size).grow(-3.0 * _p))
	# la colonnina del telefono lascia l'angolo alla targa che ci finisce sotto
	for dove: Vector2 in _angoli:
		leggenda.position = dove
		var r: Rect2 = Rect2(leggenda.position, leggenda.size)
		if not targhe.any(func(t: TargaOperazione) -> bool: return t.visible and r.intersects(Rect2(t.position, t.size))):
			break
	# sotto testata, atti e scheda i nomi dei luoghi non si leggerebbero
	for c: Control in [tasto_indietro, _titolo, _totale, _scheda, leggenda, tasto_nuove] + atti:
		if c.visible:
			presi.append(Rect2(c.position, c.size))
	carta.occupati = presi
	carta.aggiorna()
