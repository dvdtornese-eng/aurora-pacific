extends AiutoMenu
## Su iPad di lato il briefing stava attaccato al bordo sinistro (collaudo del 23/12): i testi nudi cominciavano a 10 punti,
## dove nelle altre schermate comincia il bordo dei cartoncini, non la scritta.

## punti dal bordo sinistro a cui deve cominciare la colonna, sugli schermi grandi di lato
const ALMENO: float = 30.0


func prova_il_briefing_di_lato_ha_il_suo_margine() -> void:
	var v: Dictionary = prima()
	for formato: String in ["1180x820", "1440x900", "820x1180", "844x390", "667x375", "390x844"]:
		var vista: SubViewport = schermo(formato)
		var b: SchermataBriefing = (load("res://interfaccia/briefing.tscn") as PackedScene).instantiate() as SchermataBriefing
		vista.add_child(b)
		b.imposta_missione(Campagna.missione(&"op3-m1"))
		b.salta()
		await fotogrammi(3)
		var area: Rect2 = KitMenu.area(vista)
		var x: float = vista.size.x
		for n: Node in b._ui.find_children("*", "Control", true, false):
			var c: Control = n as Control
			if c.is_visible_in_tree() and (c is Label or c is Button or c is PanelContainer):
				x = minf(x, c.get_global_rect().position.x)
		if formato in ["1180x820", "1440x900"]:
			verifica(x >= ALMENO - 0.5, "%s: il briefing comincia a %.0f punti dal bordo (almeno %.0f)" % [formato, x, ALMENO])
			vicino(b.tasto_indietro.get_global_rect().position.x, x, 1.0, formato + ": «indietro» in fila con i testi")
		elif formato in ["844x390", "667x375"]:
			vicino(x, area.position.x, 1.0, formato + ": sul telefono di lato resta il margine di prima")
		for d: String in _difetti(b._ui, area):
			verifica(false, "%s: %s" % [formato, d])
		vista.queue_free()
		await fotogrammi(1)
	dopo(v)


func prova_il_rapporto_di_lato_ha_lo_stesso_margine() -> void:
	var v: Dictionary = prima()
	for formato: String in ["1180x820", "1440x900", "844x390"]:
		var vista: SubViewport = schermo(formato)
		var d: SchermataDebriefing = (load("res://interfaccia/debriefing.tscn") as PackedScene).instantiate() as SchermataDebriefing
		vista.add_child(d)
		d.imposta_missione(Campagna.missione(&"op3-m1"))
		d.imposta_esito(preload("res://prove/interfaccia/partita_percorso.gd").finita_cosi(&"vittoria"))
		await fotogrammi(3)
		var x: float = d._colonna.get_global_rect().position.x
		var area: Rect2 = KitMenu.area(vista)
		if formato == "844x390":
			vicino(x, area.position.x, 1.0, formato + ": sul telefono di lato resta il margine di prima")
		else:
			verifica(x >= ALMENO - 0.5, "%s: il rapporto comincia a %.0f punti dal bordo (almeno %.0f)" % [formato, x, ALMENO])
		vista.queue_free()
		await fotogrammi(1)
	dopo(v)
