class_name SchermataConto
extends Control
## La schermata «Account»: entrare, vedere se la carriera è al sicuro, uscire. Si gioca anche senza. Si apre come figlia
## di chi la vuole e si chiude da sé solo nel senso che emette `chiusa`. Tutte le misure sono in punti dello schermo.

signal chiusa

const SITO: String = "https://www.tornil.it/"
const LARGHEZZA: float = 420.0

## solo per le prove: punto (unità per punto), margini sicuri (sinistra, alto, destra, basso) e altezza della tastiera
static var punto_simulato: float = 0.0
static var margini_simulati: Vector4 = Vector4(-1, -1, -1, -1)
static var tastiera_simulata: float = -1.0
## nel browser (le prove lo forzano): Godot non sa dire l'altezza della tastiera e il campo «email» gli va in errore
static var web: bool = OS.has_feature("web")

## chi lo apre può passare il suo (le prove); altrimenti quello del gioco
var servizio: ServizioConto
var apri_sito: Callable = func(indirizzo: String) -> void: OS.shell_open(indirizzo)

var _margini: MarginContainer
var _scorri: ScrollContainer
var _colonna: VBoxContainer
var _titolo: Label
var _spiega: Label
var _avviso: Label
var _modulo: VBoxContainer
var _utente: LineEdit
var _password: LineEdit
var _occhio: Occhio
var _errore: Label
var _entra: Button
var _dentro: VBoxContainer
var _chi: Label
var _stato: Label
var _riprova: Button
var _esci: Button
var _elimina: Label
var _sito: Button
var _piede: Button

var _in_attesa: bool = false
var _codice: int = 200           # ultimo accesso: 200 niente da dire, -2 campi vuoti
var _tastiera: float = 0.0
var _da_mostrare: int = 0        # fra quanti fotogrammi riportare in vista il campo attivo


## il disegno dell'occhio: barrato quando la password è in chiaro
class Occhio extends Button:
	func _draw() -> void:
		var centro: Vector2 = size / 2.0
		var r: float = minf(size.x, size.y) * 0.26
		var tratto: float = maxf(1.0, r * 0.16)
		var punti: PackedVector2Array = []
		for i: int in 33:
			var a: float = TAU * i / 32.0
			punti.append(centro + Vector2(cos(a) * r * 1.35, sin(a) * r * 0.75))
		draw_polyline(punti, TemaUI.CREMA, tratto, true)
		draw_circle(centro, r * 0.38, TemaUI.CREMA)
		if button_pressed:
			draw_line(centro + Vector2(-r, r), centro + Vector2(r, -r), TemaUI.AMBRA, tratto * 1.4, true)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = TemaUI.tema()
	_tasti_del_controller()
	if servizio == null:
		servizio = Archivio.conto()
	_monta()
	servizio.stato_cambiato.connect(_aggiorna.unbind(1))
	servizio.carriera_cambiata.connect(_aggiorna)
	resized.connect(_disponi)
	if OS.has_feature("web") and not servizio.collegato():
		servizio.riprendi()
	_utente.text = servizio.nome()
	_disponi()
	_aggiorna()
	_fuoco_iniziale.call_deferred()


# di serie Godot non dà A e B del controller a «conferma» e «annulla»
static func _tasti_del_controller() -> void:
	for voce: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var b: InputEventJoypadButton = InputEventJoypadButton.new()
		b.button_index = voce[1]
		b.device = -1
		if not InputMap.action_has_event(voce[0], b):
			InputMap.action_add_event(voce[0], b)


func _process(_delta: float) -> void:
	var t: float = _altezza_tastiera()
	# toccando un pulsante la tastiera si chiude: la pagina si sposta solo a dito alzato, o il pulsante scapperebbe da sotto
	if not is_equal_approx(t, _tastiera) and not _pulsante_giu():
		_disponi()
	if _da_mostrare > 0:
		_da_mostrare -= 1
		var chi: Control = get_viewport().gui_get_focus_owner()
		if _da_mostrare == 0 and chi != null and _scorri.is_ancestor_of(chi):
			_scorri.ensure_control_visible(chi)


func _pulsante_giu() -> bool:
	for b: Node in find_children("*", "BaseButton", true, false):
		if not (b as BaseButton).toggle_mode and (b as BaseButton).is_pressed():
			return true
	return false


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		chiusa.emit()


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_TRANSLATION_CHANGED and _piede != null:
		_aggiorna()


# --- montaggio ---

func _monta() -> void:
	var fondo: ColorRect = ColorRect.new()
	fondo.color = TemaUI.NOTTE
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	_margini = MarginContainer.new()
	_margini.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margini)
	var pagina: VBoxContainer = VBoxContainer.new()
	_margini.add_child(pagina)
	_scorri = ScrollContainer.new()
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pagina.add_child(_scorri)
	var centro: CenterContainer = CenterContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorri.add_child(centro)
	_colonna = VBoxContainer.new()
	centro.add_child(_colonna)

	_titolo = _scritta(_colonna, TemaUI.AMBRA)
	_spiega = _scritta(_colonna, TemaUI.SPENTO)
	_avviso = _scritta(_colonna, TemaUI.AMBRA)

	_modulo = VBoxContainer.new()
	_colonna.add_child(_modulo)
	_utente = _campo(_modulo, LineEdit.KEYBOARD_TYPE_DEFAULT if web else LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS, 40)
	var riga: HBoxContainer = HBoxContainer.new()
	_modulo.add_child(riga)
	_password = _campo(riga, LineEdit.KEYBOARD_TYPE_PASSWORD, 256)
	_password.secret = true
	_occhio = Occhio.new()
	_occhio.toggle_mode = true
	_occhio.toggled.connect(func(visibile: bool) -> void:
		_password.secret = not visibile
		_occhio.queue_redraw())
	riga.add_child(_occhio)
	_errore = _scritta(_modulo, TemaUI.ROSSO)
	_entra = _pulsante(_modulo, _accedi)
	_utente.text_submitted.connect(func(_t: String) -> void: _scrivi_in.call_deferred(_password))
	_password.text_submitted.connect(func(_t: String) -> void: _accedi())

	_dentro = VBoxContainer.new()
	_colonna.add_child(_dentro)
	_chi = _scritta(_dentro, TemaUI.CREMA)
	_stato = _scritta(_dentro, TemaUI.CIELO)
	_riprova = _pulsante(_dentro, func() -> void: servizio.sincronizza())
	_esci = _pulsante(_dentro, _uscita)
	_elimina = _scritta(_dentro, TemaUI.SPENTO)
	_sito = _pulsante(_dentro, func() -> void: apri_sito.call(SITO))

	_piede = _pulsante(pagina, func() -> void: chiusa.emit())
	_piede.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _scritta(dove: Container, colore: Color) -> Label:
	var l: Label = Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", colore)
	dove.add_child(l)
	return l


func _pulsante(dove: Container, azione: Callable) -> Button:
	var b: Button = Button.new()
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(azione)
	dove.add_child(b)
	return b


func _campo(dove: Container, tastiera: LineEdit.VirtualKeyboardType, lunghezza: int) -> LineEdit:
	var c: LineEdit = LineEdit.new()
	c.virtual_keyboard_type = tastiera
	c.max_length = lunghezza
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.focus_entered.connect(func() -> void: _da_mostrare = 2)
	dove.add_child(c)
	return c


# --- disposizione ---

func _punto() -> float:
	return punto_simulato if punto_simulato > 0.0 else TemaUI.punto(get_viewport())


# unità per pixel dello schermo
func _per_pixel() -> float:
	var finestra: Window = get_window()
	return get_viewport().get_visible_rect().size.x / float(maxi(1, finestra.size.x))


func _margini_sicuri() -> Vector4:
	if margini_simulati.x >= 0.0:
		return margini_simulati * _punto()
	return Schermo.margini(get_window()) * _per_pixel()


func _altezza_tastiera() -> float:
	if tastiera_simulata >= 0.0:
		return tastiera_simulata * _punto()
	# nel browser la funzione di Godot c'è ma l'altezza no (e riempie la console di errori): la dice il browser
	if web:
		return PaginaWeb.tastiera() * _punto()
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0.0
	return DisplayServer.virtual_keyboard_get_height() * _per_pixel()


func _disponi() -> void:
	var p: float = _punto()
	var m: Vector4 = _margini_sicuri()
	_tastiera = _altezza_tastiera()
	var bordo: float = 12.0 * p
	_margini.add_theme_constant_override("margin_left", int(m.x + bordo))
	_margini.add_theme_constant_override("margin_top", int(m.y + bordo))
	_margini.add_theme_constant_override("margin_right", int(m.z + bordo))
	# la tastiera copre anche il margine in basso
	_margini.add_theme_constant_override("margin_bottom", int(maxf(m.w, _tastiera) + bordo))
	# la barra di scorrimento non deve mai stare sopra i campi
	var largo: float = minf(LARGHEZZA * p, size.x - m.x - m.z - bordo * 2.0 - 16.0 * p)
	for contenitore: BoxContainer in [_colonna, _modulo, _dentro, _margini.get_child(0)]:
		contenitore.add_theme_constant_override("separation", int(8.0 * p))
	_colonna.custom_minimum_size.x = largo
	for l: Label in [_spiega, _avviso, _errore, _chi, _stato, _elimina]:
		l.add_theme_font_size_override("font_size", int(ceilf(14.0 * p)))
	_titolo.add_theme_font_override("font", TemaUI.voci())
	_titolo.add_theme_font_size_override("font_size", int(ceilf(24.0 * p)))
	for b: Button in [_entra, _riprova, _esci, _sito, _piede]:
		b.add_theme_font_size_override("font_size", int(ceilf(16.0 * p)))
		b.custom_minimum_size = Vector2(0, ceilf(46.0 * p))
	_piede.custom_minimum_size.x = largo
	for c: LineEdit in [_utente, _password]:
		c.add_theme_font_size_override("font_size", int(ceilf(17.0 * p)))
		c.custom_minimum_size.y = ceilf(46.0 * p)
		c.add_theme_stylebox_override("normal", _riquadro(p, Color(TemaUI.INCHIOSTRO, 0.35)))
		c.add_theme_stylebox_override("focus", _riquadro(p, TemaUI.AMBRA, false))
	_occhio.custom_minimum_size = Vector2.ONE * ceilf(46.0 * p)
	# «ACCEDI» è il pulsante principale della schermata
	var principale: StyleBoxFlat = TemaUI.targa(6, 0.9)
	principale.bg_color = Color(TemaUI.OTTONE_SCURO, 0.9)
	principale.border_color = TemaUI.OTTONE
	_entra.add_theme_stylebox_override("normal", principale)
	_da_mostrare = 2


static func _riquadro(p: float, bordo: Color, pieno: bool = true) -> StyleBoxFlat:
	var s: StyleBoxFlat = TemaUI.foglio()
	s.draw_center = pieno
	s.border_color = bordo
	s.set_border_width_all(maxi(1, int((1.0 if pieno else 2.0) * p)))
	s.shadow_size = 0
	s.content_margin_left = 10.0 * p
	s.content_margin_right = 10.0 * p
	s.content_margin_top = 4.0 * p
	s.content_margin_bottom = 4.0 * p
	return s


# --- che cosa si vede ---

func _aggiorna() -> void:
	var dentro: bool = servizio.collegato()
	var c_e_account: bool = not servizio is ServizioLocale
	var scaduta: bool = servizio.stato == ServizioConto.Stato.SCADUTO
	_titolo.text = Traduzioni.t("ACCOUNT")
	_modulo.visible = c_e_account and not dentro
	_dentro.visible = dentro

	if not c_e_account:
		_spiega.text = Traduzioni.t("There is no account on this page. Your career stays on this device.")
	elif scaduta:
		_spiega.text = Traduzioni.t("Your session has ended. Your career is safe here: sign in again to sync it.")
	elif servizio.stato == ServizioConto.Stato.ERRORE:      # senza linea la sessione non si conosce: non è «scaduta»
		_spiega.text = Traduzioni.t("No connection. You can play now and sign in later.")
	else:
		_spiega.text = Traduzioni.t("A tornil.it account keeps your career safe and brings it to your other devices.")
	_spiega.visible = not dentro

	var avvisi: Dictionary[String, String] = {
		"riserva": "The save file was damaged: the backup copy was used.",
		"persa": "The save file on this device was damaged and could not be read.",
		"futura": "This career comes from a newer version of the game. Please update the game.",
		"non_salvata": "This device cannot save right now. Free some space.",
		"non_uscito": "No connection: you are still signed in."}
	_avviso.visible = avvisi.has(servizio.avviso())
	if _avviso.visible:
		_avviso.text = Traduzioni.t(avvisi[servizio.avviso()])

	_utente.placeholder_text = Traduzioni.t("User name")
	_password.placeholder_text = Traduzioni.t("Password")
	_occhio.tooltip_text = Traduzioni.t("Show password")
	_entra.text = Traduzioni.t("SIGNING IN…" if _in_attesa else "SIGN IN")
	_entra.disabled = _in_attesa
	_errore.visible = _codice != 200
	_errore.text = Traduzioni.t(_frase_errore(_codice))

	_chi.text = Traduzioni.t("Signed in as {}", [servizio.nome()])
	match servizio.stato:
		ServizioConto.Stato.IN_CORSO:
			_stato.text = Traduzioni.t("Syncing…")
		ServizioConto.Stato.ERRORE:
			_stato.text = Traduzioni.t("Not synced yet. Your career is safe on this device.")
		_:
			_stato.text = Traduzioni.t("Your career is saved to your account.")
	_riprova.visible = servizio.stato == ServizioConto.Stato.ERRORE
	_riprova.text = Traduzioni.t("TRY AGAIN")
	_esci.text = Traduzioni.t("SIGN OUT")
	_elimina.text = Traduzioni.t("To delete your account, use the tornil.it website.")
	_sito.text = Traduzioni.t("OPEN THE WEBSITE")

	if dentro or not c_e_account:
		_piede.text = Traduzioni.t("CLOSE")
	elif scaduta:
		_piede.text = Traduzioni.t("PLAY WITHOUT SIGNING IN")
	else:
		_piede.text = Traduzioni.t("PLAY WITHOUT AN ACCOUNT")
	_catena_del_fuoco()


static func _frase_errore(codice: int) -> String:
	match codice:
		200: return ""
		-2: return "Enter your user name and password."
		0: return "No connection. You can play now and sign in later."
		401: return "Wrong user name or password."
		403: return "The site refused the request."
		429: return "Too many attempts. Wait a few minutes."
	return "The site is not answering. Try again later."


# --- controller e tastiera: su e giù passano da un pezzo al successivo ---

func _visibili() -> Array[Control]:
	var tutti: Array[Control] = []
	for c: Control in [_utente, _password, _entra, _riprova, _esci, _sito, _piede]:
		if c.is_visible_in_tree():
			tutti.append(c)
	return tutti


func _catena_del_fuoco() -> void:
	var tutti: Array[Control] = _visibili()
	for i: int in tutti.size():
		var prima: NodePath = tutti[i].get_path_to(tutti[maxi(0, i - 1)])
		var dopo: NodePath = tutti[i].get_path_to(tutti[mini(tutti.size() - 1, i + 1)])
		tutti[i].focus_neighbor_top = prima
		tutti[i].focus_previous = prima
		tutti[i].focus_neighbor_bottom = dopo
		tutti[i].focus_next = dopo
	_occhio.focus_neighbor_left = _occhio.get_path_to(_password)
	_occhio.focus_neighbor_top = _occhio.get_path_to(_utente)
	_occhio.focus_neighbor_bottom = _occhio.get_path_to(_entra)
	_password.focus_neighbor_right = _password.get_path_to(_occhio)


func _fuoco_iniziale() -> void:
	if not is_inside_tree():
		return
	# su uno schermo a tocco il campo non si attiva da solo: si aprirebbe la tastiera
	if _modulo.visible and not DisplayServer.is_touchscreen_available():
		_scrivi_in(_utente if _utente.text == "" else _password)
	elif _dentro.visible:
		_esci.grab_focus()
	else:
		_piede.grab_focus()


func _scrivi_in(campo: LineEdit) -> void:
	if campo.is_visible_in_tree():
		campo.grab_focus()
		campo.edit()


# --- azioni ---

func _accedi() -> void:
	if _in_attesa:
		return
	var chi: String = _utente.text.strip_edges()
	if chi == "" or _password.text == "":
		_codice = -2
		_aggiorna()
		return
	_in_attesa = true
	_codice = 200
	_aggiorna()
	@warning_ignore("missing_await")
	_chiedi(servizio, chi, _password.text, _risposta)


# statica: se la schermata viene chiusa mentre si aspetta, la risposta non cerca un nodo che non c'è più
static func _chiedi(a: ServizioConto, chi: String, segreto: String, poi: Callable) -> void:
	@warning_ignore("redundant_await")
	var r: Dictionary = await a.accedi(chi, segreto)
	if poi.is_valid():
		poi.call(r)


func _risposta(r: Dictionary) -> void:
	_in_attesa = false
	_codice = 200 if r["ok"] else int(r["codice"])
	if r["ok"]:
		_password.text = ""
		_occhio.button_pressed = false
	_aggiorna()
	if r["ok"]:
		_esci.grab_focus()


func _uscita() -> void:
	servizio.esci()
	_utente.text = ""
	_codice = 200
	_aggiorna()
	_piede.grab_focus()
