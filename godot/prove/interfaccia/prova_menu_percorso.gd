extends AiutoMenu
## Il giro intero con il vero Principale e una partita finta: menu, briefing, volo, debriefing, riprova, menu, e poi avanti
## alla missione seguente. La carriera conta un volo per volo.


func _aspetta_scena(g: Principale, nome: StringName) -> Node:
	var c_e: bool = await ComuneConto.aspetta(func() -> bool: return g.scena == nome and g.attuale != null \
		and (nome != &"debriefing" or not (g.attuale as SchermataDebriefing).rapporto.is_empty()), 30.0)
	verifica(c_e, "si arriva a «%s» (si è a «%s»)" % [nome, g.scena])
	await fotogrammi(3)
	return g.attuale


func prova_menu_briefing_volo_debriefing_menu() -> void:
	var v: Dictionary = prima()
	Impostazioni.scrivi("gioco/lingua", "it")
	var g: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	var partite: Array[Partita] = []
	g.nuova_partita = func() -> Partita:
		partite.append(PartitaPercorso.new())
		return partite.back()
	g.nuovi_comandi = func() -> SorgenteComandi: return ComandiFinti.new()
	radice.add_child(g)
	var m: MenuPrincipale = await _aspetta_scena(g, &"menu") as MenuPrincipale
	m.casa.tasto_vola.pressed.emit()
	var b: SchermataBriefing = await _aspetta_scena(g, &"briefing") as SchermataBriefing
	verifica(b.id_missione() == "op3-m1" and b.parlando, "il briefing di op3-m1 parla")
	b.tasto_salta.pressed.emit()
	b.tasto_vola.pressed.emit()
	await _aspetta_scena(g, &"volo")
	uguale(Archivio.missione("op3-m1")["volte"], 0, "in volo non si conta ancora niente")
	var d: SchermataDebriefing = await _aspetta_scena(g, &"debriefing") as SchermataDebriefing
	verifica(d.vinta and d.id_missione() == "op3-m1", "il debriefing riceve missione e partita")
	uguale(Archivio.missione("op3-m1")["volte"], 1, "un volo, contato una volta")
	uguale(Archivio.pilota()["voli"], 1, "un volo nel libretto")
	d.tasto_riprova.pressed.emit()
	await _aspetta_scena(g, &"volo")
	d = await _aspetta_scena(g, &"debriefing") as SchermataDebriefing
	uguale(partite.size(), 2, "RIPROVA è una partita nuova")
	uguale(Archivio.missione("op3-m1")["volte"], 2, "contata anche la seconda")
	d.tasto_menu.pressed.emit()
	m = await _aspetta_scena(g, &"menu") as MenuPrincipale
	verifica(m.casa._stelle != null and m.casa._stelle.get_children().filter(func(s: Node) -> bool: return (s as StellaUI).piena).size() == 2, "il menu mostra le stelle prese")
	m.casa.tasto_vola.pressed.emit()
	b = await _aspetta_scena(g, &"briefing") as SchermataBriefing
	b.tasto_vola.pressed.emit()
	await _aspetta_scena(g, &"volo")
	d = await _aspetta_scena(g, &"debriefing") as SchermataDebriefing
	d.tasto_avanti.pressed.emit()
	b = await _aspetta_scena(g, &"briefing") as SchermataBriefing
	uguale(b.id_missione(), "op3-m2", "PROSSIMA apre il briefing di op3-m2")
	b.tasto_indietro.pressed.emit()
	m = await _aspetta_scena(g, &"menu") as MenuPrincipale
	uguale(SceltaVolo.missione_campagna, &"op3-m2", "il menu è sulla missione nuova")
	g.queue_free()
	await fotogrammi(3)
	dopo(v)


## 22/12, Safari sul Mac con la finestra di 899x925: in piedi il volto è largo quanto lo schermo, e in una finestra quasi quadrata il casco
## finiva sotto il titolo. Vale quanto si vede in altezza: mai meno che su un iPad in piedi
func prova_in_una_finestra_quasi_quadrata_il_casco_non_tocca_il_titolo() -> void:
	for misura: Vector2i in [Vector2i(390, 844), Vector2i(820, 1180), Vector2i(899, 925), Vector2i(920, 925)]:
		var v: SubViewport = SubViewport.new()
		v.size = misura
		radice.add_child(v)
		var palco: PalcoBriefing = (load(SchermataPalco.PALCO) as PackedScene).instantiate() as PalcoBriefing
		v.add_child(palco)
		palco.inquadra()
		var alto: float = tan(deg_to_rad(palco._camera.fov) * 0.5) * misura.y / misura.x
		verifica(alto >= tan(deg_to_rad(12.5)) / 0.7201, "%s: si vede troppo poco sopra il casco (%.3f)" % [misura, alto])
		v.queue_free()
