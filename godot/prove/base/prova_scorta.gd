extends Prova
## Il volo si carica mentre si legge il briefing: ciò che serve c'è tutto, e se si torna indietro se ne va.


func _aspetta(s: Scorta) -> void:
	for i: int in 3000:
		if not is_instance_valid(s) or not s.is_processing():
			return
		await radice.get_tree().process_frame


func prova_ha_cio_che_serve_al_volo() -> void:
	var m: Dictionary = Campagna.missione(&"op3-m1")
	var p: ProfiloGrafico = load("res://profili/mobile.tres") as ProfiloGrafico
	var tutte: PackedStringArray = Scorta.elenco(m, p)
	for via: String in ["res://avvio/scena_volo.tscn", "res://oceano/oceano.tscn", "res://mezzi/aerei/a6m/a6m.tscn", "res://mezzi/aerei/b5n/b5n_colore_telefono.webp"]:
		verifica(via in tutte, "c'è " + via)
	for via: String in tutte:
		verifica(ResourceLoader.exists(via), "esiste " + via)
		if via.ends_with(".webp") and ResourceLoader.exists(via.replace(".webp", "_telefono.webp")):
			verifica(false, "su un telefono non si apre l'immagine grande: " + via)
	var s: Scorta = Scorta.new(m, p)
	radice.add_child(s)
	await _aspetta(s)
	uguale(s.pronte.size(), tutte.size(), "ha caricato tutto")
	s.butta()
	await _aspetta(s)
	verifica(not is_instance_valid(s), "buttata, non tiene più niente")


func prova_il_percorso_la_prepara_e_la_butta() -> void:
	var g: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	g.nuova_partita = func() -> Partita: return PartitaFinta.new()
	g.nuovi_comandi = func() -> SorgenteComandi: return ComandiFinti.new()
	radice.add_child(g)
	g.scegli(&"op3-m1")
	for tappa: Array in [[&"briefing", true], [&"volo", true], [&"debriefing", true], [&"volo", true], [&"menu", false]]:
		g.vai(tappa[0])
		await g.scena_cambiata
		uguale(g._scorta != null, tappa[1], "la scorta in «%s»" % tappa[0])
	Sessione.chiudi()
