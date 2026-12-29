extends AiutoMenu
## Un volo entra nella carriera appena finisce, e quello rimasto a metà (gioco chiuso in volo) la volta dopo.
## Prima: il risultato si salvava al debriefing, 2,5-5 s dopo la fine, e chiudere il gioco in volo perdeva tutto.


func _scena(g: Principale, nome: StringName) -> void:
	var c_e: bool = await ComuneConto.aspetta(func() -> bool: return g.scena == nome and g.attuale != null \
		and (nome != &"debriefing" or not (g.attuale as SchermataDebriefing).rapporto.is_empty()), 30.0)
	verifica(c_e, "si arriva a «%s» (si è a «%s»)" % [nome, g.scena])
	await fotogrammi(3)


## il gioco vero, al volo di op3-m1, con una partita finta che finisce al passo `finisce_a`
func _in_volo(partite: Array[Partita], finisce_a: int, passi_gia_fatti: int = 0) -> Principale:
	var g: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	g.nuova_partita = func() -> Partita:
		var p: PartitaPercorso = PartitaPercorso.new()
		p.finisce_a = finisce_a
		p.passo_n = passi_gia_fatti
		partite.append(p)
		return p
	g.nuovi_comandi = func() -> SorgenteComandi: return ComandiFinti.new()
	radice.add_child(g)
	await _scena(g, &"menu")
	(g.attuale as MenuPrincipale).casa.tasto_vola.pressed.emit()
	await _scena(g, &"briefing")
	(g.attuale as SchermataBriefing).tasto_vola.pressed.emit()
	await _scena(g, &"volo")
	return g


func _interfaccia(n: Node) -> InterfacciaVolo:
	return n.find_children("*", "", true, false).filter(func(f: Node) -> bool: return f is InterfacciaVolo)[0]


func _chiudi(g: Principale) -> void:
	Sessione.chiudi()
	g.queue_free()
	radice.get_tree().paused = false
	await fotogrammi(3)


func _volti() -> int:
	return Archivio.missione("op3-m1")["volte"]


func prova_il_volo_conta_appena_finisce() -> void:
	var v: Dictionary = prima()
	var partite: Array[Partita] = []
	var alla_fine: Array[int] = []
	var ascolta: Callable = func(_esito: StringName) -> void: alla_fine.append(_volti())
	var g: Principale = await _in_volo(partite, 90)
	Sessione.partita_finita.connect(ascolta)      # dopo la regia: quando tocca a noi il volo deve essere già in carriera
	await _scena(g, &"debriefing")
	Sessione.partita_finita.disconnect(ascolta)
	uguale(alla_fine, [1] as Array[int], "contato alla fine del volo, non quando arriva il rapporto")
	uguale([_volti(), Archivio.pilota()["voli"]], [1, 1], "e il debriefing non lo conta di nuovo")
	await _chiudi(g)
	dopo(v)


func prova_chi_chiude_il_gioco_in_volo_lo_ritrova_contato() -> void:
	for come: String in ["a tempo", "con la pagina che va dietro"]:
		var v: Dictionary = prima()
		var partite: Array[Partita] = []
		var g: Principale = await _in_volo(partite, 1000000, 6000)
		var ui: InterfacciaVolo = _interfaccia(g)
		if come == "a tempo":
			ui._da_parte_fra = 0.0
			await fotogrammi(3)
		else:
			ui._pagina_cambiata(false)
		await _chiudi(g)
		uguale(_volti(), 0, "%s: chiuso in volo, ancora non contato" % come)
		Archivio.chiudi()
		Archivio.apri(ServizioLocale.new(BASE + "/carriera"))     # il gioco riaperto
		var m: MenuPrincipale = await menu_in(schermo("844x390"))
		uguale([_volti(), Archivio.pilota()["voli"]], [1, 1], "%s: al menu è in carriera" % come)
		verifica(not FineVolo.recupera(), "%s: una volta sola" % come)
		uguale(_volti(), 1, "%s: e non si raddoppia" % come)
		m.get_viewport().queue_free()
		await fotogrammi(2)
		dopo(v)


func prova_lasciato_dalla_pausa_non_conta() -> void:
	var v: Dictionary = prima()
	var partite: Array[Partita] = []
	var g: Principale = await _in_volo(partite, 1000000, 6000)
	var ui: InterfacciaVolo = _interfaccia(g)
	ui.apri_pausa()
	verifica(FileAccess.file_exists(BASE + "/carriera/" + FineVolo.NOME), "in pausa il volo è messo da parte")
	ui._lascia(&"menu")
	ui._metti_da_parte()      # il suo orologio che scade mentre il sipario si chiude
	verifica(not FileAccess.file_exists(BASE + "/carriera/" + FineVolo.NOME), "lasciato dalla pausa: i progressi si perdono, come dice")
	await _scena(g, &"menu")
	uguale(_volti(), 0, "niente in carriera")
	await _chiudi(g)
	dopo(v)


func prova_cosa_si_mette_da_parte() -> void:
	var v: Dictionary = prima()
	var file: String = BASE + "/carriera/" + FineVolo.NOME
	var breve: PartitaPercorso = PartitaPercorso.new()
	breve.prepara({}, 1)
	breve.passo_n = 600
	FineVolo.sospendi(breve, {"id": "op3-m1"})
	verifica(not FileAccess.file_exists(file), "un volo di pochi secondi non conta")

	var p: PartitaPercorso = PartitaPercorso.new()
	p.prepara({}, 1)
	p.passo_n = 6000
	FineVolo.sospendi(p, {"id": "scuola"})
	verifica(not FileAccess.file_exists(file), "la scuola lasciata a metà non è un volo")
	p.fatto = {"abbattuti": 3, "infinita": {"punti": 70, "episodi": 4}}
	FineVolo.sospendi(p, {"id": "atollo"})
	verifica(FineVolo.recupera(), "la battaglia aperta lasciata a metà si ritrova")
	uguale([Archivio.infinita()["record"], Archivio.infinita()["episodi"], Archivio.pilota()["voli"]], [70, 4, 1], "col suo primato")

	FineVolo.sospendi(p, {"id": "atollo"})
	ComuneConto.scrivi_file(file, FileAccess.get_file_as_string(file).replace("\"conto\":\"\"", "\"conto\":\"qualcun altro\""))
	verifica(not FineVolo.recupera() and not FileAccess.file_exists(file), "di un altro account: non si mescola")
	uguale(Archivio.pilota()["voli"], 1, "niente di più")

	ComuneConto.scrivi_file(file, "{a metà")
	verifica(not FineVolo.recupera() and not FileAccess.file_exists(file), "scritto a metà: si butta, senza errori")
	dopo(v)
