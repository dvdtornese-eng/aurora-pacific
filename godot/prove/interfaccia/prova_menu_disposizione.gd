extends AiutoMenu
## Che cosa si vede nei cinque formati, in inglese, tedesco e giapponese: tutto dentro l'area sicura, niente
## sovrapposizioni, bersagli di almeno 44 punti, scritte da almeno 11 punti che stanno nel loro posto, niente sull'aereo.
## E col controller si arriva ovunque e si torna indietro. Qui un'unità dello schermo finto vale un punto.


## scritte e pulsanti che coprono l'aereo
func _sull_aereo(m: MenuPrincipale) -> int:
	var coperti: int = 0
	var rettangoli: Array[Rect2] = []
	for n: Node in m._ui.find_children("*", "Control", true, false):
		if (n is Button or n is Label) and (n as Control).is_visible_in_tree():
			rettangoli.append((n as Control).get_global_rect())
	for q: Vector3 in m.hangar.aereo.punti:
		var dove: Vector2 = m.hangar.camera.unproject_position(q)
		coperti += 1 if rettangoli.any(func(r: Rect2) -> bool: return r.has_point(dove)) else 0
	return coperti


func _controlla(m: MenuPrincipale, dove: String) -> void:
	await fotogrammi(3)
	var male: Array[String] = _difetti(m._ui, KitMenu.area(m.get_viewport()))
	verifica(male.is_empty(), "%s: %s" % [dove, "; ".join(male.slice(0, 4))])


func _giro(formato: String, lingua: String) -> void:
	Impostazioni.scrivi("gioco/lingua", lingua)
	SceltaVolo.scegli(&"libera")
	var vista: SubViewport = schermo(formato)
	var m: MenuPrincipale = await menu_in(vista)
	var chi: String = "%s %s " % [formato, lingua]
	await _controlla(m, chi + "casa")
	m.hangar.vai_vicino(false, true)
	uguale(_sull_aereo(m), 0, chi + "casa: niente sopra l'aereo")
	m.apri_hangar()
	await fotogrammi(2)
	m.hangar.vai_vicino(true, true)
	await _controlla(m, chi + "hangar")
	uguale(_sull_aereo(m), 0, chi + "hangar: niente sopra l'aereo")
	m.vista.tasto_dati.pressed.emit()
	await _controlla(m, chi + "dati")
	m.vista.tasto_dati.pressed.emit()
	m.torna_casa()
	for quale: StringName in [&"volo", &"campagna", &"pilota"]:
		m.apri_voce(quale)
		await _controlla(m, chi + quale)
		m.indietro()
	m.apri_voce(&"impostazioni")
	var s: SchedaImpostazioni = m.sopra as SchedaImpostazioni
	for sch: Array in SchedaImpostazioni.SCHEDE:
		s.apri_scheda(sch[0])
		await _controlla(m, chi + "impostazioni/" + sch[0])
	vista.queue_free()
	await fotogrammi(2)


func prova_disposizione_in_inglese() -> void:
	var v: Dictionary = prima()
	for formato: String in FORMATI:
		await _giro(formato, "en")
	dopo(v)


func prova_disposizione_in_tedesco() -> void:
	var v: Dictionary = prima()
	for formato: String in FORMATI:
		await _giro(formato, "de")
	dopo(v)


func prova_disposizione_in_giapponese() -> void:
	var v: Dictionary = prima()
	for formato: String in FORMATI:
		await _giro(formato, "ja")
	dopo(v)


func prova_guasto_voluto() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	var area: Rect2 = KitMenu.area(m.get_viewport())
	uguale(_difetti(m._ui, area).size(), 0, "di partenza nessun difetto")
	m.casa.tasto_vola.position.x += 300.0
	verifica(not _difetti(m._ui, area).is_empty(), "guasto voluto: un tasto fuori si vede")
	m.impagina()
	(m.casa.tasti[&"hangar"] as Control).position = (m.casa.tasti[&"campagna"] as Control).position      # VOLA sta dentro la sua carta: si accavallano due carte
	verifica(_difetti(m._ui, area).any(func(t: String) -> bool: return t.begins_with("si sovrappongono")), "guasto voluto: la sovrapposizione si vede")
	m.impagina()
	m.casa.tasto_vola.add_theme_font_size_override("font_size", 90)
	verifica(not _difetti(m._ui, area).is_empty(), "guasto voluto: la scritta troppo grande si vede")
	dopo(v)


# ---------------------------------------------------------------- controller

## i comandi raggiungibili con la croce direzionale a partire da `da`
func _raggiunti(da: Control) -> Dictionary:
	var visti: Dictionary = {da: true}
	var coda: Array[Control] = [da]
	while not coda.is_empty():
		var c: Control = coda.pop_back()
		var lati: Array = [SIDE_TOP, SIDE_BOTTOM] if c is HSlider else [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]
		for lato: Side in lati:
			var altro: Control = c.find_valid_focus_neighbor(lato)
			if altro != null and not visti.has(altro):
				visti[altro] = true
				coda.append(altro)
	return visti


func _senza_vicoli(m: MenuPrincipale, dove: String) -> void:
	await fotogrammi(3)
	var inizio: Control = m.get_viewport().gui_get_focus_owner()
	verifica(inizio != null, dove + ": all'apertura c'è il fuoco")
	if inizio == null:
		return
	var tutti: Array[Control] = comandi_in(m._ui)
	var andata: Dictionary = _raggiunti(inizio)
	var persi: Array = tutti.filter(func(c: Control) -> bool: return not andata.has(c))
	verifica(persi.is_empty(), "%s: non si raggiungono %s" % [dove, persi.map(func(c: Control) -> String: return "%s %s" % [c.name, c.get("text")])])
	var senza_ritorno: Array = andata.keys().filter(func(c: Control) -> bool: return not _raggiunti(c).has(inizio))
	verifica(senza_ritorno.is_empty(), "%s: non si torna indietro da %s" % [dove, senza_ritorno.map(func(c: Control) -> String: return String(c.name))])


func prova_controller_senza_vicoli_ciechi() -> void:
	var v: Dictionary = prima()
	SceltaVolo.scegli(&"libera")
	for formato: String in ["390x844", "844x390", "1440x900"]:
		var vista: SubViewport = schermo(formato)
		var m: MenuPrincipale = await menu_in(vista)
		await _senza_vicoli(m, formato + " casa")
		# la croce muove davvero il fuoco, con eventi veri
		var prima_di: Control = vista.gui_get_focus_owner()
		pad(vista, JOY_BUTTON_DPAD_UP)
		verifica(vista.gui_get_focus_owner() != prima_di, formato + ": la croce sposta il fuoco")
		for quale: StringName in [&"volo", &"campagna", &"pilota", &"impostazioni"]:
			var da: Control = m.casa.tasti.get(quale, m.casa.tasto_volo)
			KitMenu.fuoco(da)
			da.grab_focus()
			pad(vista, JOY_BUTTON_A)
			await fotogrammi(3)
			verifica(m.sopra != null, "%s: A apre %s" % [formato, quale])
			await _senza_vicoli(m, "%s %s" % [formato, quale])
			if quale == &"impostazioni":
				var s: SchedaImpostazioni = m.sopra as SchedaImpostazioni
				for i: int in SchedaImpostazioni.SCHEDE.size() - 1:
					pad(vista, JOY_BUTTON_RIGHT_SHOULDER)
					await _senza_vicoli(m, "%s impostazioni/%s" % [formato, s.scheda])
				uguale(s.scheda, &"crediti", formato + ": RB arriva all'ultima scheda")
			pad(vista, JOY_BUTTON_B)
			await fotogrammi(3)
			verifica(m.sopra == null, "%s: B chiude %s" % [formato, quale])
			uguale(vista.gui_get_focus_owner(), da, "%s: il fuoco torna da dove si era partiti (%s)" % [formato, quale])
		m.casa.tasti[&"hangar"].grab_focus()
		pad(vista, JOY_BUTTON_A)
		await fotogrammi(3)
		uguale(m.pagina, &"hangar", formato + ": A entra nell'hangar")
		await _senza_vicoli(m, formato + " hangar")
		var aereo: int = m.hangar.voluto
		pad(vista, JOY_BUTTON_RIGHT_SHOULDER)
		verifica(m.hangar.voluto != aereo, formato + ": RB cambia aereo")
		m.vista.tasto_dati.grab_focus()
		pad(vista, JOY_BUTTON_A)
		await _senza_vicoli(m, formato + " hangar con la scheda")
		pad(vista, JOY_BUTTON_B)
		verifica(m.cartoncino == null and m.pagina == &"hangar", formato + ": B chiude la scheda")
		pad(vista, JOY_BUTTON_B)
		uguale(m.pagina, &"casa", formato + ": B torna alla prima schermata")
		m.apri_hangar()
		escape(vista)
		uguale(m.pagina, &"casa", formato + ": anche Esc")
		pad(vista, JOY_BUTTON_START)
		uguale((m.get_parent() as Padre).chiamate, [&"gioca"] as Array[StringName], formato + ": Start vola")
		vista.queue_free()
		await fotogrammi(2)
	dopo(v)


## un tasto da 44 punti su un Pixel 7 (420 punti per pollice, Godot dice scala 1,8) deve prendere 115 pixel veri
func prova_tasti_grandi_uguale_su_ogni_telefono() -> void:
	verifica(44.0 * TemaUI.densita("Android", 1.8, 420) >= 115.0, "Android: la densità vera, non la scala abbassata")
	uguale(TemaUI.densita("iOS", 3.0, 460), 3.0, "iPhone: la scala dello schermo")
	uguale(TemaUI.densita("macOS", 2.0, 220), 2.0, "Mac Retina")
	uguale(TemaUI.densita("Android", 1.0, 120), 1.0, "mai sotto uno")
