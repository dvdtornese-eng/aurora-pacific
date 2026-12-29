extends Prova
## La schermata «Account» vera, montata in schermi delle misure di iPhone, iPad e Mac: si tocca, si scrive e si guarda
## dove finiscono le cose. Margini sicuri e tastiera sono simulati.

const Finto: GDScript = preload("res://prove/interfaccia/conto_finto.gd")

## nome, misura in punti, margini sicuri (sinistra, alto, destra, basso), altezza della tastiera
const SCHERMI: Array = [
	["iPhone in piedi", Vector2(390, 844), Vector4(0, 47, 0, 34), 336.0],
	["iPhone di lato", Vector2(844, 390), Vector4(47, 0, 47, 21), 210.0],
	["iPhone piccolo di lato", Vector2(667, 375), Vector4(0, 0, 0, 0), 209.0],
	["iPad in piedi", Vector2(820, 1180), Vector4(0, 24, 0, 20), 340.0],
	["iPad di lato", Vector2(1180, 820), Vector4(0, 24, 0, 20), 420.0],
	["Mac", Vector2(1440, 900), Vector4(0, 0, 0, 0), 0.0]]

var _vista: SubViewport
var _chiusa: int = 0
var _siti: Array[String] = []


func _monta(servizio: ServizioConto, schermo: Array = SCHERMI[0], punto: float = 1.0) -> SchermataConto:
	Traduzioni.imposta("it")
	SchermataConto.punto_simulato = punto
	SchermataConto.margini_simulati = schermo[2]
	SchermataConto.tastiera_simulata = 0.0
	_vista = SubViewport.new()
	_vista.size = Vector2i((schermo[1] as Vector2) * punto)
	radice.add_child(_vista)
	var s: SchermataConto = (load("res://interfaccia/conto/conto.tscn") as PackedScene).instantiate() as SchermataConto
	s.servizio = servizio
	s.apri_sito = func(indirizzo: String) -> void: _siti.append(indirizzo)
	s.chiusa.connect(func() -> void: _chiusa += 1)
	_vista.add_child(s)
	await fotogrammi(6)
	return s


func _smonta() -> void:
	SchermataConto.punto_simulato = 0.0
	SchermataConto.margini_simulati = Vector4(-1, -1, -1, -1)
	SchermataConto.tastiera_simulata = -1.0
	Traduzioni.imposta("en")
	_vista.queue_free()
	await fotogrammi(2)


## quello che si vede e si tocca
func _toccabili(s: SchermataConto) -> Array[Control]:
	var tutti: Array[Control] = []
	for n: Node in s.find_children("*", "Control", true, false):
		if (n is Button or n is LineEdit) and (n as Control).is_visible_in_tree():
			tutti.append(n as Control)
	return tutti


func _clic(c: Control) -> void:
	for giu: bool in [true, false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = giu
		e.position = c.get_global_rect().get_center()
		e.global_position = e.position
		_vista.push_input(e, true)
	await fotogrammi(2)


func _tasto(tasto: Key, testo: int = 0) -> void:
	for giu: bool in [true, false]:
		var e: InputEventKey = InputEventKey.new()
		e.keycode = tasto
		e.physical_keycode = tasto
		e.unicode = testo if giu else 0
		e.pressed = giu
		_vista.push_input(e, true)
	await fotogrammi(3)


func _controller(tasto: JoyButton) -> void:
	for giu: bool in [true, false]:
		var e: InputEventJoypadButton = InputEventJoypadButton.new()
		e.button_index = tasto
		e.pressed = giu
		_vista.push_input(e, true)
	await fotogrammi(2)


func _fuoco() -> Control:
	return _vista.gui_get_focus_owner()


## dentro lo schermo, fuori da margini sicuri e tastiera
func _libero(schermo: Array, tastiera: float, punto: float) -> Rect2:
	var m: Vector4 = schermo[2]
	var misura: Vector2 = schermo[1]
	return Rect2(m.x, m.y, misura.x - m.x - m.z, misura.y - m.y - maxf(m.w, tastiera)).grow(0.5) * Transform2D().scaled(Vector2.ONE / punto)


func prova_ogni_formato() -> void:
	# 3.28 è quanto vale un punto su un iPhone vero col progetto allargato: chi dimenticasse di moltiplicare si vede
	for punto: float in [1.0, 3.28]:
		for schermo: Array in SCHERMI:
			for connesso: bool in [false, true]:
				var f: Finto = Finto.new()
				f.dentro = connesso
				f.chi = "anna" if connesso else ""
				if connesso:
					f.stato = ServizioConto.Stato.ERRORE
				var s: SchermataConto = await _monta(f, schermo, punto)
				var dove: String = "%s, punto %.2f, %s" % [schermo[0], punto, "connesso" if connesso else "ospite"]
				var m: Vector4 = schermo[2]
				var lati: Rect2 = Rect2(m.x * punto, 0, ((schermo[1] as Vector2).x - m.x - m.z) * punto, 100000).grow(1.0)
				var libero: Rect2 = Rect2(m.x, m.y, (schermo[1] as Vector2).x - m.x - m.z, (schermo[1] as Vector2).y - m.y - m.w)
				libero = Rect2(libero.position * punto, libero.size * punto).grow(1.0)
				uguale(_toccabili(s).size(), 4 if connesso else 5, "%s: quante cose si toccano" % dove)
				for c: Control in _toccabili(s):
					var r: Rect2 = c.get_global_rect()
					var nome: String = "%s (%s)" % [c.get("text") if c is Button else (c as LineEdit).placeholder_text, c.get_class()]
					verifica(r.size.x >= 44.0 * punto - 0.5 and r.size.y >= 44.0 * punto - 0.5, "%s: «%s» troppo piccolo %s" % [dove, nome, r.size / punto])
					verifica(lati.encloses(Rect2(r.position.x, 0, r.size.x, 1)), "%s: «%s» fuori dai lati %s" % [dove, nome, r])
				for n: Node in s.find_children("*", "Label", true, false):
					if (n as Label).is_visible_in_tree():
						verifica((n as Label).get_theme_font_size("font_size") >= 11.0 * punto, "%s: scritta troppo piccola «%s»" % [dove, (n as Label).text])
				# il pulsante in fondo si vede sempre per intero
				verifica(libero.encloses(s._piede.get_global_rect()), "%s: il pulsante in fondo esce dallo schermo %s" % [dove, s._piede.get_global_rect()])
				# e ogni altra cosa si può portare in vista
				for c: Control in _toccabili(s):
					c.grab_focus()
					await fotogrammi(4)
					verifica(libero.encloses(c.get_global_rect()), "%s: «%s» non si riesce a vedere %s" % [dove, c.get_class(), c.get_global_rect()])
				await _smonta()


func prova_con_la_tastiera_aperta_il_campo_resta_visibile() -> void:
	for schermo: Array in SCHERMI:
		if schermo[3] == 0.0:
			continue
		var s: SchermataConto = await _monta(Finto.new(), schermo, 3.28)
		for campo: LineEdit in [s._utente, s._password]:
			campo.grab_focus()
			# prima il fuoco, poi la tastiera: come sul telefono
			SchermataConto.tastiera_simulata = schermo[3]
			await fotogrammi(6)
			var libero: Rect2 = _libero(schermo, schermo[3], 1.0 / 3.28)
			verifica(libero.encloses(campo.get_global_rect()), "%s: campo coperto %s, spazio %s" % [schermo[0], campo.get_global_rect(), libero])
			verifica(s._scorri.get_global_rect().grow(1.0).encloses(campo.get_global_rect()), "%s: campo scorso via" % schermo[0])
			verifica(libero.encloses(s._piede.get_global_rect()), "%s: il pulsante per giocare è coperto" % schermo[0])
			SchermataConto.tastiera_simulata = 0.0
			await fotogrammi(4)
		await _smonta()


## il tocco su «Accedi» toglie il fuoco al campo e la tastiera se ne va mentre il dito è ancora giù: il tocco deve valere lo stesso
func prova_la_tastiera_si_chiude_sotto_il_dito() -> void:
	for schermo: Array in [SCHERMI[0], SCHERMI[1]]:
		var s: SchermataConto = await _monta(Finto.new(), schermo, 3.28)
		s._utente.text = "anna"
		s._password.text = "segreta"
		s._password.grab_focus()
		SchermataConto.tastiera_simulata = schermo[3]
		await fotogrammi(6)
		s._scorri.ensure_control_visible(s._entra)
		await fotogrammi(2)
		var colpi: Array[int] = [0]
		s._entra.pressed.connect(func() -> void: colpi[0] += 1)
		var prima: Vector2 = s._entra.get_global_rect().get_center()
		for giu: bool in [true, false]:
			var e: InputEventMouseButton = InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = giu
			e.position = prima
			e.global_position = prima
			_vista.push_input(e, true)
			SchermataConto.tastiera_simulata = 0.0
			await fotogrammi(4)
			if giu:                                # un dito vero non sta mai fermo
				var m: InputEventMouseMotion = InputEventMouseMotion.new()
				m.button_mask = MOUSE_BUTTON_MASK_LEFT
				m.position = prima + Vector2(1, 1)
				m.global_position = m.position
				_vista.push_input(m, true)
		uguale(colpi[0], 1, "%s: il pulsante risponde" % schermo[0])
		uguale(s._tastiera, 0.0, "%s: alzato il dito la pagina si rimette a posto" % schermo[0])
		await _smonta()


func prova_scrivere_inviare_e_occhio() -> void:
	var f: Finto = Finto.new()
	var s: SchermataConto = await _monta(f)
	uguale(s._utente.virtual_keyboard_type, LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS, "tastiera del nome senza maiuscole automatiche")
	uguale(s._password.virtual_keyboard_type, LineEdit.KEYBOARD_TYPE_PASSWORD, "tastiera della password")
	verifica(_fuoco() == s._utente and s._utente.is_editing(), "col computer si scrive subito il nome")
	for l: String in ["a", "n", "n", "a"]:
		await _tasto(OS.find_keycode_from_string(l.to_upper()), l.unicode_at(0))
	await _tasto(KEY_ENTER)
	verifica(_fuoco() == s._password and s._password.is_editing(), "invio dal nome passa alla password")
	for l: String in ["z", "q"]:
		await _tasto(OS.find_keycode_from_string(l.to_upper()), l.unicode_at(0))
	verifica(s._password.secret, "la password è nascosta")
	await _clic(s._occhio)
	verifica(not s._password.secret, "l'occhio la mostra")
	await _clic(s._occhio)
	verifica(s._password.secret, "e la nasconde di nuovo")
	s._password.grab_focus()
	s._password.edit()
	await _tasto(KEY_ENTER)
	uguale(f.accessi, [["anna", "zq"]] as Array[Array], "invio dalla password fa l'accesso con ciò che si è scritto")
	uguale(s._password.text, "", "entrati: la password non resta nel campo")
	verifica(not s._modulo.visible and s._dentro.visible and s._chi.text.contains("anna"), "si vede chi è entrato")
	await _clic(s._sito)
	uguale(_siti, ["https://www.tornil.it/"] as Array[String], "per eliminare l'account si va al sito")
	await _clic(s._esci)
	uguale([f.uscite, s._modulo.visible, s._utente.text], [1, true, ""], "uscita")
	await _smonta()


func prova_errori_in_parole_semplici() -> void:
	var f: Finto = Finto.new()
	var s: SchermataConto = await _monta(f)
	await _clic(s._entra)
	uguale([f.accessi.size(), s._errore.text], [0, "Scrivi nome utente e password."], "campi vuoti: non si chiama nessuno")
	s._utente.text = "anna"
	s._password.text = "zq"
	var attese: Dictionary = {401: "Nome utente o password sbagliati.", 429: "Troppi tentativi. Aspetta qualche minuto.",
		0: "Non c’è connessione. Puoi giocare subito e accedere più tardi.", 403: "Il sito ha rifiutato la richiesta.",
		500: "Il sito non risponde. Riprova più tardi.", -1: "Il sito non risponde. Riprova più tardi."}
	for codice: int in attese:
		f.codice = codice
		await _clic(s._entra)
		uguale(s._errore.text, attese[codice], "codice %d" % codice)
		verifica(s._errore.is_visible_in_tree() and not s._errore.text.contains("zq"), "codice %d: si vede, senza password" % codice)
	await _smonta()


func prova_mentre_si_aspetta_si_puo_andare_via() -> void:
	var f: Finto = Finto.new()
	f.lento = true
	var s: SchermataConto = await _monta(f)
	s._utente.text = "anna"
	s._password.text = "zq"
	await _clic(s._entra)
	uguale([s._entra.disabled, s._entra.text], [true, "ACCESSO…"], "si vede che sta lavorando")
	await _clic(s._entra)
	uguale(f.accessi.size(), 1, "un secondo tocco non fa un secondo accesso")
	await _clic(s._piede)
	uguale(_chiusa, 1, "«gioca senza account» risponde anche mentre si aspetta")
	s.free()
	f.rispondi.emit()
	await fotogrammi(2)
	verifica(f.dentro, "la risposta arriva a schermata chiusa senza errori")
	await _smonta()


func prova_controller_ed_esc() -> void:
	var f: Finto = Finto.new()
	var s: SchermataConto = await _monta(f)
	s._utente.unedit()
	s._utente.grab_focus()
	var giro: Array[Control] = [s._password, s._entra, s._piede]
	for atteso: Control in giro:
		await _controller(JOY_BUTTON_DPAD_DOWN)
		verifica(_fuoco() == atteso, "giù porta a %s, non a %s" % [atteso.get_class(), _fuoco()])
	await _controller(JOY_BUTTON_DPAD_UP)
	verifica(_fuoco() == s._entra, "su torna indietro")
	await _controller(JOY_BUTTON_DPAD_DOWN)
	await _controller(JOY_BUTTON_A)
	uguale(_chiusa, 1, "A sul pulsante in fondo chiude")
	s._password.grab_focus()
	await _controller(JOY_BUTTON_DPAD_RIGHT)
	verifica(_fuoco() == s._occhio, "a destra della password c'è l'occhio")
	await _controller(JOY_BUTTON_B)
	uguale(_chiusa, 2, "B chiude")
	await _smonta()


func prova_stati_e_avvisi() -> void:
	var f: Finto = Finto.new()
	f.chi = "anna"
	f.stato = ServizioConto.Stato.SCADUTO
	var s: SchermataConto = await _monta(f)
	uguale([s._utente.text, s._piede.text], ["anna", "GIOCA SENZA ACCEDERE"], "sessione scaduta: il nome c'è già")
	verifica(s._spiega.text.begins_with("La sessione è scaduta"), "e si dice")
	f.dentro = true
	f.passa(ServizioConto.Stato.IN_CORSO)
	uguale([s._stato.text, s._riprova.visible], ["Sincronizzazione…", false], "in corso")
	f.passa(ServizioConto.Stato.ERRORE)
	verifica(s._stato.text.begins_with("Non ancora sincronizzata") and s._riprova.visible, "errore: si può riprovare")
	await fotogrammi(3)
	await _clic(s._riprova)
	uguale(f.tentativi, 1, "riprova")
	f.passa(ServizioConto.Stato.CONNESSO)
	uguale([s._stato.text, s._riprova.visible, s._piede.text], ["La carriera è salvata nel tuo account.", false, "CHIUDI"], "a posto")
	for cosa: String in ["riserva", "persa", "futura", "non_salvata", "non_uscito"]:
		f.cosa_avvisa = cosa
		f.carriera_cambiata.emit()
		verifica(s._avviso.visible and s._avviso.text.length() > 20, "avviso «%s»: %s" % [cosa, s._avviso.text])
	Traduzioni.imposta("de")
	await fotogrammi(2)
	uguale(s._esci.text, "ABMELDEN", "cambio di lingua a schermata aperta")
	Traduzioni.imposta("it")
	f.cosa_avvisa = ""
	f.dentro = false
	f.passa(ServizioConto.Stato.ERRORE)
	await fotogrammi(2)
	verifica(s._spiega.text.begins_with("Non c’è connessione"), "senza linea non si dice «sessione scaduta»: %s" % s._spiega.text)
	await _smonta()


func prova_senza_account_possibile() -> void:
	var s: SchermataConto = await _monta(ServizioLocale.new(preload("res://prove/interfaccia/comune_conto.gd").cartella("schermo")))
	uguale([s._modulo.visible, s._dentro.visible, s._piede.text], [false, false, "CHIUDI"], "link pubblico: niente modulo")
	verifica(s._spiega.text.contains("non c’è un account"), "si spiega perché")
	await _smonta()
