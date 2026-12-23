class_name GuidaPad
extends RefCounted
## I comandi di controller, tastiera e mouse, in fondo a Impostazioni → Comandi. Ogni riga dice anche quali azioni di
## ComandiGiocatore spiega: la prova controlla che i tasti scritti siano quelli veri e che non ne manchi nessuno.
## Ogni riga prende il fuoco: così la pagina scorre anche col controller e con le frecce.

## [figure dei tasti, frase, azioni]: le frasi già usate nel gioco di prima restano quelle, già tradotte
const IN_VOLO: Array[Array] = [
	[[&"levetta_sx"], "Fly: push forward to dive, pull back to climb", [&"vola_su", &"vola_giu", &"vola_sinistra", &"vola_destra"]],
	[[&"levetta_dx"], "Rudder, and engine power up and down", [&"vola_pedale_sx", &"vola_pedale_dx", &"vola_manetta_su", &"vola_manetta_giu"]],
	[[&"giu", &"r1"], "Fire (hold)", [&"vola_fuoco"]], [[&"r2"], "Engine boost (hold)", [&"vola_turbo"]], [[&"l2"], "Brake", [&"vola_freno"]],
	[[&"sinistra"], "Evade: a roll, an Immelmann or a jink", [&"vola_schivata"]],
	[[&"croce_su"], "Bomb, cluster bomb, rockets", [&"vola_sgancio"]],
	[[&"croce_dx"], "Look at the target; press again for the next one", [&"vola_bersaglio"]],
	[[&"croce_giu"], "Change seat: pilot, gunner, bomb sight", [&"vola_postazione"]],
	[[&"l1"], "Wingmen order: cover, attack, form up", [&"vola_ordine"]],
	[[&"r3"], "Next camera view", [&"vola_visuale"]],
	[[&"r3", &"levetta_dx"], "Hold, and move to look around (cockpit and close views)", [&"vola_visuale"]],
	[[&"destra"], "Look back at your tail, while you hold it", [&"vola_dietro"]],
	[[&"destra", &"r3"], "While the camera follows a bomb: back to your plane", [&"vola_dietro", &"vola_visuale"]],
	[[&"su"], "Landing gear, up or down", [&"vola_carrello"]], [[&"l3"], "Flaps", [&"vola_flap"]],
	[[&"indietro"], "Enlarge the map and the instruments", [&"vola_mappa"]],
	[[&"start"], "Pause, with your objectives", [&"vola_pausa", &"vola_taccuino"]],
]
const NEI_MENU: Array[Array] = [
	[[&"levetta_sx", &"croce"], "Move the selection; left and right change a setting"], [[&"giu"], "Select"],
	[[&"destra"], "Back: close a page, or resume the flight from the pause"], [[&"l1", &"r1"], "Previous and next tab, plane or operation"],
	[[&"levetta_dx"], "Turn around the plane, in the hangar"], [[&"levetta_dx", &"croce"], "Scroll long pages"],
	[[&"start"], "Fly, or resume the flight"],
]
## [tasti (Key) o scritte del mouse, frase, azioni]
const TASTIERA_VOLO: Array[Array] = [
	[[KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT], "Climb, turn and dive", [&"vola_su", &"vola_giu", &"vola_sinistra", &"vola_destra"]],
	[["THE MOUSE"], "Your stick: click the game to take the mouse", []],
	[[KEY_Z, KEY_X], "Rudder, left and right", [&"vola_pedale_sx", &"vola_pedale_dx"]],
	[[KEY_EQUAL, KEY_MINUS], "More or less engine power", [&"vola_manetta_su", &"vola_manetta_giu"]],
	[[KEY_SPACE, KEY_J, "LEFT BUTTON"], "Fire (hold)", [&"vola_fuoco"]], [[KEY_SHIFT, KEY_K], "Engine boost (hold)", [&"vola_turbo"]],
	[[KEY_Q, KEY_L], "Brake", [&"vola_freno"]],
	[[KEY_E, KEY_R, "RIGHT BUTTON"], "Evade: a roll, an Immelmann or a jink", [&"vola_schivata"]],
	[[KEY_1, KEY_2, KEY_3], "Bomb, cluster bomb, rockets", [&"vola_sgancio"]],
	[[KEY_Y, KEY_TAB], "Look at the target; press again for the next one", [&"vola_bersaglio"]],
	[[KEY_C], "Change seat: pilot, gunner, bomb sight", [&"vola_postazione"]],
	[[KEY_T], "Wingmen order: cover, attack, form up", [&"vola_ordine"]],
	[[KEY_V], "Next camera view", [&"vola_visuale"]],
	[[KEY_V, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT], "Hold, and move to look around (cockpit and close views)", [&"vola_visuale", &"vola_su", &"vola_giu", &"vola_sinistra", &"vola_destra"]],
	[[KEY_B, "WHEEL BUTTON"], "Look back at your tail, while you hold it", [&"vola_dietro"]],
	[[KEY_B, KEY_V], "While the camera follows a bomb: back to your plane", [&"vola_dietro", &"vola_visuale"]],
	[[KEY_G], "Landing gear, up or down", [&"vola_carrello"]], [[KEY_F], "Flaps", [&"vola_flap"]],
	[[KEY_M, KEY_N], "Enlarge the map and the instruments", [&"vola_mappa"]],
	[[KEY_O], "Show your objectives", [&"vola_taccuino"]],
	[[KEY_ESCAPE, KEY_P], "Pause", [&"vola_pausa"]],
]
const TASTIERA_MENU: Array[Array] = [
	[[KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT], "Move the selection; left and right change a setting"], [[KEY_ENTER, KEY_SPACE], "Select"],
	[[KEY_ESCAPE], "Back: close a page, or resume the flight from the pause"], [[KEY_Q, KEY_E], "Previous and next tab, plane or operation"],
	[[KEY_UP, KEY_DOWN], "Scroll long pages"],
]
## i tasti che sulla tastiera si chiamano con un segno o con una parola loro (gli altri: la lettera o il numero)
const SEGNI_TASTI: Dictionary[Key, String] = {KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_ESCAPE: "Esc", KEY_SHIFT: "Shift",
	KEY_TAB: "Tab", KEY_ENTER: "Enter", KEY_EQUAL: "+", KEY_MINUS: "-"}


## prima ciò che si ha in mano: col controller collegato (o su uno schermo a tocco) il controller, se no la tastiera
static func aggiungi(c: VBoxContainer, p: float) -> void:
	if Input.get_connected_joypads().is_empty() and not DisplayServer.is_touchscreen_available():
		_tastiera(c, p)
		_controller(c, p)
	else:
		_controller(c, p)
		_tastiera(c, p)


static func _controller(c: VBoxContainer, p: float) -> void:
	var marca: TastoPad.Marca = TastoPad.marca_in_uso()
	c.add_child(RigheMenu.titoletto(Traduzioni.t("GAMEPAD"), p))
	if Input.get_connected_joypads().is_empty():
		c.add_child(RigheMenu.testo(Traduzioni.t("Connect a PlayStation or Xbox controller by Bluetooth or cable, then press any of its buttons."), p))
	_parti(c, [["IN FLIGHT", IN_VOLO], ["IN THE MENUS", NEI_MENU]], marca, p)


static func _tastiera(c: VBoxContainer, p: float) -> void:
	c.add_child(RigheMenu.titoletto(Traduzioni.t("KEYBOARD & MOUSE"), p))
	_parti(c, [["IN FLIGHT", TASTIERA_VOLO], ["IN THE MENUS", TASTIERA_MENU]], TastoPad.Marca.PLAYSTATION, p)


static func _parti(c: VBoxContainer, parti: Array, marca: TastoPad.Marca, p: float) -> void:
	for parte: Array in parti:
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", int(2.0 * p))
		v.add_child(RigheMenu.titoletto(Traduzioni.t(parte[0]), p))
		for r: Array in parte[1]:
			v.add_child(_riga(r[0], Traduzioni.t(r[1]), marca, p))
		c.add_child(v)


## ciò che c'è scritto sopra un tasto della tastiera (o il nome di un tasto del mouse)
static func nome_tasto(tasto: Variant) -> String:
	if tasto is String:
		return Traduzioni.t(tasto)
	if tasto == KEY_SPACE:
		return Traduzioni.t("SPACE")
	return SEGNI_TASTI.get(tasto, OS.get_keycode_string(tasto))


static func _cappello(scritta: String, p: float) -> PanelContainer:
	var t: PanelContainer = PanelContainer.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s: StyleBoxFlat = KitMenu.stile(Color(TemaUI.NOTTE, 0.9), TemaUI.OTTONE, 1.5 * p)
	s.content_margin_left = 6.0 * p
	s.content_margin_right = 6.0 * p
	s.content_margin_top = 1.0 * p
	s.content_margin_bottom = 1.0 * p
	t.add_theme_stylebox_override("panel", s)
	var l: Label = KitMenu.etichetta(scritta, TemaUI.CREMA)
	KitMenu.carattere(l, TemaUI.voci(), 13.0 * p)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 12.0 * p
	t.add_child(l)
	return t


static func _riga(tasti: Array, frase: String, marca: TastoPad.Marca, p: float) -> PanelContainer:
	var riga: PanelContainer = PanelContainer.new()
	riga.focus_mode = Control.FOCUS_ALL
	riga.mouse_filter = Control.MOUSE_FILTER_PASS     # il dito scorre la pagina
	riga.set_meta(&"tasti", tasti)
	var spento: StyleBoxFlat = KitMenu.stile(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0)
	var acceso: StyleBoxFlat = KitMenu.stile(Color(TemaUI.INCHIOSTRO, 0.9), TemaUI.AMBRA, p)
	for s: StyleBoxFlat in [spento, acceso]:
		s.set_content_margin_all(4.0 * p)
	riga.add_theme_stylebox_override("panel", spento)
	riga.focus_entered.connect(func() -> void: riga.add_theme_stylebox_override("panel", acceso))
	riga.focus_exited.connect(func() -> void: riga.add_theme_stylebox_override("panel", spento))
	var h: HBoxContainer = HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", int(10.0 * p))
	riga.add_child(h)
	var posto: Container
	if tasti[0] is StringName:
		var fila: HBoxContainer = HBoxContainer.new()
		fila.alignment = BoxContainer.ALIGNMENT_CENTER
		posto = fila
		posto.custom_minimum_size.x = 84.0 * p
		for t: StringName in tasti:
			posto.add_child(TastoPad.new(t, marca, p))
	else:   # tasti della tastiera: vanno a capo, la frase deve restare leggibile
		var flusso: HFlowContainer = HFlowContainer.new()
		flusso.alignment = FlowContainer.ALIGNMENT_CENTER
		flusso.add_theme_constant_override("h_separation", int(3.0 * p))
		flusso.add_theme_constant_override("v_separation", int(3.0 * p))
		flusso.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		posto = flusso
		posto.custom_minimum_size.x = 112.0 * p
		for t: Variant in tasti:
			posto.add_child(_cappello(nome_tasto(t), p))
	posto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(posto)
	h.add_child(RigheMenu.testo(frase, p, 14.0, TemaUI.CREMA))
	return riga
