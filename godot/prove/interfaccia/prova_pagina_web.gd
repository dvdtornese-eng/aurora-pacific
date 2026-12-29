extends AiutoMenu
## Il gioco dentro la pagina di tornil.it: tacca, iPad che si dice Mac, uscita, schermo intero, app in secondo piano, controller che
## si spegne o vibra. Qui gli oggetti del browser sono finti; quelli veri li prova strumenti/interfaccia/web/prova-web.mjs in Chromium.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")


class PaginaFinta:
	extends RefCounted
	var tacca: Dictionary = {"sinistra": 59.0, "alto": 0.0, "destra": 59.0, "basso": 21.0}
	var chieste: int = 0
	var uscite: int = 0

	func margini() -> Dictionary:
		chieste += 1
		return tacca

	func esci() -> void:
		uscite += 1

	var misure_si: bool = false
	var misure_aperte: int = 0

	func misureVisibili() -> bool:
		return misure_si

	func permettiMisure() -> void:
		misure_si = true

	func misure() -> void:
		misure_aperte += 1

	var gira_ora: Array[bool] = []
	var video: bool = false
	var condivisi: Array[String] = []

	func gira(si: bool) -> void:
		gira_ora.append(si)
		video = not si

	func haVideo() -> bool:
		return video

	func condividiVideo(nome: String) -> void:
		condivisi.append(nome)

	func buttaVideo() -> void:
		video = false


class Motorino:
	extends RefCounted
	var colpi: Array[Dictionary] = []

	func playEffect(tipo: String, come: Dictionary) -> void:
		colpi.append({"tipo": tipo, "forte": come["strongMagnitude"], "debole": come["weakMagnitude"], "ms": come["duration"]})


class Promessa:
	extends RefCounted
	var bene: Callable

	func then(si: Callable, _no: Callable) -> void:
		bene = si


class Blocco:
	extends RefCounted
	var lasciato: bool = false

	func release() -> void:
		lasciato = true


class Lampada:
	extends RefCounted
	var promesse: Array[Promessa] = []

	func request(_che: String) -> Promessa:
		promesse.append(Promessa.new())
		return promesse[-1]


class Navigatore:
	extends RefCounted
	var maxTouchPoints: int = 0
	var wakeLock: Lampada = Lampada.new()
	var pad: Array = []

	func getGamepads() -> Dictionary:
		var d: Dictionary = {"length": pad.size()}
		for i: int in pad.size():
			d[i] = pad[i]
		return d


class Documento:
	extends RefCounted
	var hidden: bool = false
	var fullscreenEnabled: bool = false
	var webkitFullscreenEnabled: bool = false
	var ascolta: Array[Callable] = []

	func addEventListener(che: String, f: Callable) -> void:
		if che == "visibilitychange":
			ascolta.append(f)

	func nascondi(si: bool) -> void:
		hidden = si
		for f: Callable in ascolta:
			f.call([])


var _pag: PaginaFinta
var _nav: Navigatore
var _doc: Documento


func _nel_browser() -> void:
	_pag = PaginaFinta.new()
	_nav = Navigatore.new()
	_doc = Documento.new()
	PaginaWeb.web = true
	PaginaWeb.pagina = _pag
	PaginaWeb.navigatore = _nav
	PaginaWeb.documento = _doc
	PaginaWeb.finestra_js = null
	PaginaWeb._f_vista = null
	PaginaWeb._margini_ms = -1000


func _fuori_dal_browser() -> void:
	PaginaWeb.web = false
	PaginaWeb.pagina = null
	PaginaWeb.navigatore = null
	PaginaWeb.documento = null
	PaginaWeb._f_vista = null
	PaginaWeb._ascolti.clear()
	PaginaWeb._acceso = false
	PaginaWeb._blocco = null
	PaginaWeb._margini = Vector4.ZERO


func prova_la_tacca_la_dice_la_pagina() -> void:
	uguale(Schermo.margini(radice.get_window()), Vector4.ZERO, "fuori dal browser niente")
	_nel_browser()
	uguale(Schermo.margini(radice.get_window()), Vector4(59.0, 0.0, 59.0, 21.0), "sinistra, alto, destra, basso")
	uguale(KitMenu.margini(), Vector4(59.0, 0.0, 59.0, 21.0), "il menu, in punti")
	for i: int in 50:
		Schermo.margini(radice.get_window())
	verifica(_pag.chieste <= 2, "non si chiede alla pagina a ogni lettura: %d volte" % _pag.chieste)
	# telefono girato: la finestra cambia e i margini nuovi valgono subito
	_pag.tacca = {"sinistra": 0.0, "alto": 59.0, "destra": 0.0, "basso": 34.0}
	uguale(PaginaWeb.margini(Vector2i(390, 844)), Vector4(0.0, 59.0, 0.0, 34.0), "girato il telefono")
	PaginaWeb.pagina = RefCounted.new()
	uguale(PaginaWeb.margini(Vector2i(1, 1)), Vector4.ZERO, "una pagina che non li dice: zero, non un errore")
	verifica(not PaginaWeb.si_esce(), "e niente tasto per uscire")
	_fuori_dal_browser()


## le misure sul telefono di chi gioca: il tasto in pausa compare solo a chi le può vedere
func prova_le_misure_le_apre_chi_puo() -> void:
	verifica(not PaginaWeb.misure_visibili(), "fuori dal browser no")
	_nel_browser()
	verifica(not PaginaWeb.misure_visibili(), "senza permesso no")
	var senza: PausaVolo = PausaVolo.new()
	radice.add_child(senza)
	verifica(not senza.bottoni.has(&"misure"), "e in pausa non c'è il tasto")
	senza.free()
	PaginaWeb.permetti_misure()
	verifica(PaginaWeb.misure_visibili(), "l'amministratore sì")
	var con: PausaVolo = PausaVolo.new()
	radice.add_child(con)
	verifica(con.bottoni.has(&"misure"), "in pausa c'è il tasto")
	con.bottoni[&"misure"].pressed.emit()
	uguale(_pag.misure_aperte, 1, "la schermata la apre la pagina")
	con.free()
	PaginaWeb.pagina = RefCounted.new()
	verifica(not PaginaWeb.misure_visibili(), "una pagina più vecchia non la offre, senza errori")
	_fuori_dal_browser()


## modulo dell'account nel browser: fuori dalla tacca e sopra la tastiera del telefono, che copre la pagina senza rimpicciolirla
func prova_account_con_tacca_e_tastiera() -> void:
	uguale(PaginaWeb.tastiera(), 0.0, "fuori dal browser non c'è")
	_nel_browser()
	uguale(PaginaWeb.tastiera(), 0.0, "un browser che non lo sa dire")
	var vista: Dictionary = {"offsetTop": 0.0, "height": 181.0, "scale": 1.0}
	PaginaWeb.finestra_js = {"innerHeight": 390.0, "visualViewport": vista}
	uguale(PaginaWeb.tastiera(), 209.0, "tastiera aperta di lato")
	vista["offsetTop"] = 60.0
	uguale(PaginaWeb.tastiera(), 149.0, "con la pagina che Safari ha già spostato in su")
	vista.merge({"offsetTop": 0.0, "height": 340.0}, true)
	uguale(PaginaWeb.tastiera(), 0.0, "le barre di Safari non sono una tastiera")
	vista["height"] = 181.0
	var prima: bool = SchermataConto.web
	SchermataConto.web = true
	SchermataConto.punto_simulato = 1.0
	var c: SchermataConto = (load("res://interfaccia/conto/conto.tscn") as PackedScene).instantiate() as SchermataConto
	c.servizio = (load("res://prove/interfaccia/conto_finto.gd") as GDScript).new() as ServizioConto
	radice.add_child(c)
	await fotogrammi(3)
	uguale(c._altezza_tastiera(), 209.0, "il modulo la conosce")
	var m: Vector4 = c._margini_sicuri()
	verifica(m.x > 0.0 and m.z > 0.0 and m.w > 0.0 and m.y == 0.0, "e sta fuori dalla tacca: %s" % m)
	verifica(c._margini.get_theme_constant("margin_bottom") >= 209, "il modulo finisce sopra la tastiera")
	c.queue_free()
	SchermataConto.punto_simulato = 0.0
	SchermataConto.web = prima
	_fuori_dal_browser()


func prova_ipad_si_dice_mac() -> void:
	_nel_browser()
	verifica(not PaginaWeb.e_ipad(true, false), "un Mac vero non ha dita")
	_nav.maxTouchPoints = 5
	verifica(PaginaWeb.e_ipad(true, false), "Mac con cinque dita = iPad: profilo da tablet")
	verifica(not PaginaWeb.e_ipad(false, false), "un portatile Windows a tocco non è un iPad")
	_fuori_dal_browser()
	verifica(not PaginaWeb.e_ipad(true, false), "fuori dal browser no")


## il video della giocata migliore: la pagina lo fa mentre la si rivede, e nel rapporto finale c'è il tasto per mandarlo
func prova_il_video_della_giocata_migliore() -> void:
	var prima_web: bool = PaginaWeb.web
	verifica(not PaginaWeb.ha_video(), "fuori dal browser non c'è niente")
	PaginaWeb.gira(true)
	_nel_browser()
	PaginaWeb.gira(true)
	verifica(not PaginaWeb.ha_video(), "mentre gira non è ancora pronto")
	PaginaWeb.gira(false)
	uguale(_pag.gira_ora, [true, false] as Array[bool], "comincia e finisce")
	var conto: ServizioConto = Archivio.conto()
	Archivio.apri(ServizioLocale.new("user://prova_video"))      # la carriera vera non si tocca
	for formato: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(667, 375), Vector2i(1440, 900)]:
		var v: SubViewport = SubViewport.new()
		v.size = formato
		KitMenu.punto_finto = 1.0
		radice.add_child(v)
		var d: SchermataDebriefing = (load("res://interfaccia/debriefing.tscn") as PackedScene).instantiate() as SchermataDebriefing
		v.add_child(d)
		d.imposta_missione(Campagna.missione(&"op3-m1"))
		d.imposta_esito(preload("res://prove/interfaccia/partita_percorso.gd").finita_cosi(&"vittoria"))
		await fotogrammi(3)
		verifica(d.tasto_video.is_visible_in_tree(), "%s: il tasto c'è" % formato)
		var suo: Rect2 = d.tasto_video.get_global_rect()
		verifica(suo.size.x >= 44.0 and suo.size.y >= 44.0 and Rect2(Vector2.ZERO, formato).encloses(suo), "%s: si tocca col dito e sta nello schermo (%s)" % [formato, suo])
		for altro: Control in [d.tasto_dettagli, d.tasto_salta, d.tasto_menu, d.tasto_riprova, d.tasto_avanti]:
			verifica(not altro.is_visible_in_tree() or not altro.get_global_rect().intersects(suo), "%s: non copre «%s»" % [formato, altro.name])
		d.tasto_video.pressed.emit()
		v.queue_free()
	Archivio.apri(conto)
	uguale(_pag.condivisi.size(), 4, "un tocco lo condivide")
	uguale(_pag.condivisi[0], "aurora-pacific-op3-m1", "col nome della missione")
	PaginaWeb.butta_video()
	verifica(not PaginaWeb.ha_video(), "col volo dopo se ne va")
	KitMenu.punto_finto = 0.0
	_fuori_dal_browser()
	PaginaWeb.web = prima_web


func prova_tasti_della_pagina_nel_menu() -> void:
	var v: Dictionary = prima()
	var vista: SubViewport = schermo("390x844")
	var m: MenuPrincipale = await menu_in(vista)
	verifica(m.casa.angoli.is_empty(), "nelle app niente tasti del browser")
	vista.queue_free()
	await fotogrammi(1)
	_nel_browser()
	for intero: bool in [false, true]:
		_doc.fullscreenEnabled = intero
		for formato: String in FORMATI:
			vista = schermo(formato)
			m = await menu_in(vista)
			m.hangar.vai_vicino(false, true)
			uguale(m.casa.angoli.keys().has(&"intero"), intero, formato + ": schermo intero solo dove il browser lo dà")
			var male: Array[String] = _difetti(m._ui, KitMenu.area(vista))
			verifica(male.is_empty(), "%s: %s" % [formato, "; ".join(male.slice(0, 4))])
			# col controller ci si arriva e si torna a VOLA
			for b: Button in m.casa.angoli.values():
				verifica(_si_va(m.casa.tasto_vola, b) and _si_va(b, m.casa.tasto_vola), "%s: col controller si arriva a «%s» e si torna" % [formato, b.name])
			_pag.uscite = 0
			m.casa.angoli[&"esci"].grab_focus()
			pad(vista, JOY_BUTTON_A)
			uguale(_pag.uscite, 1, formato + ": il tasto porta al Portale")
			vista.queue_free()
			await fotogrammi(1)
	_fuori_dal_browser()
	dopo(v)


func _si_va(da: Control, a: Control) -> bool:
	var visti: Dictionary = {da: true}
	var coda: Array[Control] = [da]
	while not coda.is_empty():
		var c: Control = coda.pop_back()
		if c == a:
			return true
		for lato: Side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
			var altro: Control = c.find_valid_focus_neighbor(lato)
			if altro != null and not visti.has(altro):
				visti[altro] = true
				coda.append(altro)
	return false


## telefonata, altra app, altra scheda: al ritorno si trova la pausa, non un aereo in mare
func prova_pagina_nascosta_mette_in_pausa() -> void:
	_nel_browser()
	var b: Banco = Banco.new(radice)
	b.dito(0, Vector2(150, 200), true)
	b.trascina(0, Vector2(220, 200))
	verifica(b.passi().rollio > 0.9, "si sta virando")
	uguale(_nav.wakeLock.promesse.size(), 1, "in volo si chiede di tenere acceso lo schermo")
	var luce: Blocco = Blocco.new()
	_nav.wakeLock.promesse[0].bene.call([luce])
	_doc.nascondi(true)
	verifica(b.ui.pausa != null, "nascosta la pagina, il volo è in pausa")
	uguale(b.comandi.stick_visibile, false, "e lo stick è lasciato")
	_doc.nascondi(false)
	verifica(b.ui.pausa != null, "al ritorno resta la pausa: riparte chi gioca")
	uguale(_nav.wakeLock.promesse.size(), 2, "il browser aveva spento il blocco: si richiede")
	var luce2: Blocco = Blocco.new()
	_nav.wakeLock.promesse[1].bene.call([luce2])
	b.ui.chiudi_pausa()
	b.smonta()
	verifica(luce2.lasciato, "finito il volo lo schermo può spegnersi")
	_doc.nascondi(true)      # l'interfaccia non c'è più: nessun errore
	_doc.nascondi(false)
	uguale(_nav.wakeLock.promesse.size(), 2, "e nel menu non si richiede")
	_fuori_dal_browser()


func _leva(b: Banco, quale: int, asse: JoyAxis, valore: float) -> void:
	var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
	m.device = quale
	m.axis = asse
	m.axis_value = valore
	b.comandi.ricevi(m)


## la batteria del controller finisce in volo: pausa, e tornano i pulsanti a tocco
func prova_controller_che_si_spegne() -> void:
	var b: Banco = Banco.new(radice)
	_leva(b, 0, JOY_AXIS_LEFT_X, 1.0)
	verifica(b.passi(2).rollio > 0.9, "si vola col controller")
	verifica(not b.hud.pulsanti[&"fuoco"].visible, "col controller i pulsanti a tocco spariscono")
	Input.joy_connection_changed.emit(3, false)
	verifica(b.ui.pausa == null, "un altro controller che si stacca non conta")
	Input.joy_connection_changed.emit(0, false)
	verifica(b.ui.pausa != null, "il controller si spegne: pausa")
	b.ui.chiudi_pausa()
	var c: ComandiVolo = b.passi(2)
	vicino(c.rollio, 0.0, 0.001, "la levetta di prima non resta tirata")
	verifica(b.hud.pulsanti[&"fuoco"].visible, "e i pulsanti a tocco tornano")
	b.smonta()


func prova_vibrazione_nel_browser() -> void:
	_nel_browser()
	var motore: Motorino = Motorino.new()
	_nav.pad = [null, {"vibrationActuator": motore}]
	var c: ComandiGiocatore = ComandiGiocatore.new()
	c.tocco_presente = true
	c.vibra(1.0, 400)
	uguale(c.vibrazioni, 0, "un telefono che non sa vibrare (iPhone) non si chiede")
	c.dispositivo = &"controller"
	c._pad = 1
	c.vibra(1.0, 400)
	uguale(motore.colpi, [{"tipo": "dual-rumble", "forte": 0.6, "debole": 1.0, "ms": 400}] as Array[Dictionary], "abbattuto: il colpo arriva al controller giusto")
	c._pad = 0
	c.vibra(1.0, 400)
	c._pad = 7
	c.vibra(1.0, 400)
	_nav.pad = [{"vibrationActuator": null}]
	c._pad = 0
	c.vibra(1.0, 400)
	uguale(motore.colpi.size(), 1, "controller sparito, mai visto o senza motore (Safari su iPhone): niente, e nessun errore")
	_fuori_dal_browser()


## nella guida dei comandi c'è ogni tasto che in volo fa qualcosa, col nome giusto per il controller in mano
func prova_guida_del_controller() -> void:
	var nome: Dictionary = {JOY_BUTTON_A: &"giu", JOY_BUTTON_B: &"destra", JOY_BUTTON_X: &"sinistra", JOY_BUTTON_Y: &"su", JOY_BUTTON_LEFT_SHOULDER: &"l1",
		JOY_BUTTON_RIGHT_SHOULDER: &"r1", JOY_BUTTON_LEFT_STICK: &"l3", JOY_BUTTON_RIGHT_STICK: &"r3", JOY_BUTTON_START: &"start", JOY_BUTTON_BACK: &"indietro",
		JOY_BUTTON_DPAD_UP: &"croce_su", JOY_BUTTON_DPAD_LEFT: &"croce_su", JOY_BUTTON_DPAD_RIGHT: &"croce_dx", JOY_BUTTON_DPAD_DOWN: &"croce_giu"}
	var scritti: Array = []
	for r: Array in GuidaPad.IN_VOLO:
		scritti.append_array(r[0])
	for azione: StringName in ComandiGiocatore.PULSANTI_PAD:
		for tasto: int in ComandiGiocatore.PULSANTI_PAD[azione]:
			verifica(scritti.has(nome[tasto]), "%s: il tasto %s manca nella guida" % [azione, nome[tasto]])
	for id: String in ["DualSense Wireless Controller Extended Gamepad", "DUALSHOCK 4 Wireless Controller", "054c-0ce6-DualSense Wireless Controller",
			"Wireless Controller (STANDARD GAMEPAD Vendor: 054c Product: 09cc)"]:
		uguale(TastoPad.marca_di(id), TastoPad.Marca.PLAYSTATION, id)
	for id: String in ["Xbox Wireless Controller Extended Gamepad", "Xbox 360 Controller (XInput STANDARD GAMEPAD)", "8BitDo Ultimate"]:
		uguale(TastoPad.marca_di(id), TastoPad.Marca.XBOX, id)
	uguale(TastoPad.marca_di("Pro Controller (STANDARD GAMEPAD Vendor: 057e Product: 2009)"), TastoPad.Marca.NINTENDO, "Nintendo")
	_nel_browser()   # Godot nel browser li chiama tutti «Standard Gamepad Mapping»: il nome vero lo dice la pagina
	_nav.pad = [null, {"id": "DualSense Wireless Controller Extended Gamepad"}]
	uguale(TastoPad.marca_di(PaginaWeb.nome_controller(1)), TastoPad.Marca.PLAYSTATION, "il nome lo dà il browser")
	uguale(PaginaWeb.nome_controller(0), "", "controller sparito: nessun nome e nessun errore")
	_fuori_dal_browser()
	for lingua: String in ["it", "es", "fr", "de", "ja", "pt"]:
		Impostazioni.scrivi("gioco/lingua", lingua)
		for r: Array in GuidaPad.IN_VOLO + GuidaPad.NEI_MENU:
			verifica(Traduzioni.t(r[1]) != r[1] or r[1] in ["Flaps", "Pause"], "%s: «%s» non è tradotta" % [lingua, r[1]])
	Impostazioni.scrivi("gioco/lingua", "auto")


## nel motore per il browser queste classi non esistono: chi le nomina non si compila, e il volo non parte
func prova_classi_che_nel_browser_mancano() -> void:
	var vietate: RegEx = RegEx.create_from_string("\\b(RenderingDevice\\b|RD[A-Z][a-z]\\w+)|\\bget_rendering_device\\(|JavaScriptBridge\\.eval")
	var visti: int = 0
	var strada: Array[String] = ["res://"]
	while not strada.is_empty():
		var c: String = strada.pop_back()
		for n: String in DirAccess.get_directories_at(c):
			if not c + n in ["res://prove", "res://strumenti", "res://uscite", "res://android", "res://.godot"]:
				strada.append(c + n + "/")
		for n: String in DirAccess.get_files_at(c):
			var via: String = c + n
			if not n.ends_with(".gd") or via == "res://nuvole/volume/effetto.gd":   # la marcia volumetrica: si carica solo con Forward+
				continue
			visti += 1
			var righe: PackedStringArray = FileAccess.get_file_as_string(via).split("\n")
			for i: int in righe.size():
				var m: RegExMatch = vietate.search(righe[i].get_slice("#", 0).replace("&\"RenderingDevice\"", ""))
				if m != null:
					verifica(false, "%s:%d nomina «%s», che nel browser non c'è: si chiama per nome, come in risoluzione.gd" % [via, i + 1, m.get_string()])
	verifica(visti > 100, "gli script si leggono (%d)" % visti)
