class_name GuidaPad
extends RefCounted
## I comandi del controller, in fondo a Impostazioni → Comandi. Le righe seguono ComandiGiocatore.PULSANTI_PAD e i menu:
## la prova controlla che ogni tasto usato in volo sia qui. Ogni riga prende il fuoco: così la pagina scorre anche col controller.

## [tasti, frase]: le frasi sono quelle del gioco di oggi, già tradotte
const IN_VOLO: Array[Array] = [
	[[&"levetta_sx"], "Fly: push forward to dive, pull back to climb"], [[&"levetta_dx"], "Rudder, and engine power up and down"],
	[[&"giu", &"r1"], "Fire (hold)"], [[&"r2"], "Engine boost (hold)"], [[&"l2"], "Brake"], [[&"sinistra"], "Evade: a roll, an Immelmann or a jink"],
	[[&"croce_su"], "Bomb, cluster bomb, rockets"], [[&"l1"], "Wingmen order: cover, attack, form up"],
	[[&"r3", &"croce_giu"], "Next camera view"], [[&"destra"], "Look back at your tail, while you hold it"],
	[[&"su"], "Landing gear, up or down"], [[&"l3"], "Flaps"], [[&"indietro"], "Enlarge the map and the instruments"], [[&"start"], "Pause"],
]
const NEI_MENU: Array[Array] = [
	[[&"levetta_sx", &"croce"], "Move the selection; left and right change a setting"], [[&"giu"], "Select"],
	[[&"destra"], "Back: close a page, or resume the flight from the pause"], [[&"l1", &"r1"], "Previous and next tab"],
	[[&"levetta_dx"], "Turn around the plane, in the hangar"], [[&"start"], "Fly, or resume the flight"],
]


static func aggiungi(c: VBoxContainer, p: float) -> void:
	var marca: TastoPad.Marca = TastoPad.marca_in_uso()
	c.add_child(RigheMenu.titoletto(Traduzioni.t("GAMEPAD"), p))
	if Input.get_connected_joypads().is_empty():
		c.add_child(RigheMenu.testo(Traduzioni.t("Connect a PlayStation or Xbox controller by Bluetooth or cable, then press any of its buttons."), p))
	for parte: Array in [["IN FLIGHT", IN_VOLO], ["IN THE MENUS", NEI_MENU]]:
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", int(2.0 * p))
		v.add_child(RigheMenu.titoletto(Traduzioni.t(parte[0]), p))
		for r: Array in parte[1]:
			v.add_child(_riga(r[0], Traduzioni.t(r[1]), marca, p))
		c.add_child(v)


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
	var posto: HBoxContainer = HBoxContainer.new()
	posto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	posto.alignment = BoxContainer.ALIGNMENT_CENTER
	posto.custom_minimum_size.x = 84.0 * p
	for t: StringName in tasti:
		posto.add_child(TastoPad.new(t, marca, p))
	h.add_child(posto)
	h.add_child(RigheMenu.testo(frase, p, 14.0, TemaUI.CREMA))
	return riga
