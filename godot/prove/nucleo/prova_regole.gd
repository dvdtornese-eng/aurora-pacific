extends Prova
## Un motore solo per tutte le partite: ogni partita gioca con le stesse regole, e il codice non chiede
## mai che partita è. Le regole stanno in dati/volo/regole.json (`Regole`).

## i pezzi che fanno l'esperienza di gioco, e i nomi delle partite che lì non devono comparire
const MOTORE: Array[String] = ["nucleo", "regia", "comandi", "audio", "effetti", "comune"]
const PARTITE: String = "&?\"(dogfight|libera|sopravvivenza|scuola|atollo|bombardieri|op)\""


func prova_ogni_partita_ha_le_stesse_regole() -> void:
	var tutte: Dictionary = DatiAerei.leggi_json(Regole.FILE)
	var viste: int = 0
	var partite: Array[Dictionary] = []
	for id: StringName in Modi.TUTTI:
		partite.append(Modi.missione(id, {"aereo": "f6f", "seme": 3}))
	for nome: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if nome.ends_with(".json"):
			partite.append(Campagna.missione(StringName(nome.get_basename())))
	for m: Dictionary in partite:
		var r: Dictionary = Regole.di(m)
		viste += 1
		for k: String in tutte["motore"]:
			uguale(r[k], tutte["motore"][k], "%s: %s" % [m["id"], k])
		for k: String in r:
			verifica((tutte["motore"] as Dictionary).has(k) or (tutte["partita"] as Dictionary).has(k), "%s: «%s» è una regola di tutti" % [m["id"], k])
	uguale(viste, 80 + Modi.TUTTI.size(), "tutte le partite")


## una partita sceglie il suo, non il motore
func prova_una_partita_cambia_solo_cio_che_e_suo() -> void:
	var r: Dictionary = Regole.di({"regole": {"attaccanti_sul_giocatore_max": 4, "resistenza_nuova": false, "inventata": 1}})
	verifica(not (DatiAerei.leggi_json(Regole.FILE) as Dictionary).has("in_attesa"), "nessuno aspetta più")
	uguale(r["attaccanti_sul_giocatore_max"], 4, "quanti attaccano insieme")
	uguale(r["resistenza_nuova"], true, "quanto reggono aerei e navi no")
	verifica(not r.has("inventata"), "e niente regole che nessuno conosce")


## chi difende una cosa nostra la può perdere; il resto, dai compagni come dai nemici, cade al massimo uno su tre
func prova_cio_che_si_difende_si_puo_perdere() -> void:
	var m: Dictionary = Modi.missione(&"sopravvivenza", {"aereo": "f6f", "seme": 3})
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	var nave: Nave = b.per_nave[StringName(ModoSopravvivenza.NAVE)]
	verifica(b.limite_bot and b.bot_puo_finire(nave), "la portaerei da difendere si può perdere")


func prova_il_motore_non_chiede_che_partita_e() -> void:
	var cerca: RegEx = RegEx.create_from_string(PARTITE)
	var letti: int = 0
	for cartella: String in MOTORE:
		letti += _guarda("res://" + cartella, cerca)
	verifica(letti > 100, "%d file letti" % letti)


func _guarda(via: String, cerca: RegEx) -> int:
	var letti: int = 0
	for f: String in DirAccess.get_files_at(via):
		if f.ends_with(".gd"):
			letti += 1
			for riga: String in FileAccess.get_file_as_string(via.path_join(f)).split("\n"):
				if riga.contains("missione") and not riga.strip_edges().begins_with("#"):
					verifica(cerca.search(riga) == null, "%s: %s" % [via.path_join(f), riga.strip_edges().left(110)])
	for d: String in DirAccess.get_directories_at(via):
		letti += _guarda(via.path_join(d), cerca)
	return letti


## chi conta gli sganci di chi gioca («bombe finite», «il siluro è andato») ha il carico contato: le bombe non tornano in volo
func prova_chi_conta_gli_sganci_non_ricarica() -> void:
	var viste: int = 0
	for nome: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		var id: String = nome.get_basename()
		var m: Dictionary = Campagna.missione(StringName(id))
		if String((m["giocatore"] as Dictionary).get("carico", "")) != "" and _conta_gli_sganci(m):
			viste += 1
			uguale(float(Regole.di(m)["ricarica_s"]), 0.0, "%s: il carico è contato" % id)
	verifica(viste >= 20, "missioni col carico contato: %d" % viste)


func _conta_gli_sganci(x: Variant) -> bool:
	if x is Dictionary:
		var d: Dictionary = x
		return String(d.get("evento", "")) == "SGANCIO" and String(d.get("chi", "")) == "giocatore" or d.values().any(_conta_gli_sganci)
	return x is Array and (x as Array).any(_conta_gli_sganci)
