extends Prova
## Un motore solo per tutte le partite: chi non è in attesa gioca con le stesse regole, qualunque partita sia, e il codice non chiede
## mai che partita è. Le regole stanno in dati/volo/regole.json (`Regole`).

## i pezzi che fanno l'esperienza di gioco, e i nomi delle partite che lì non devono comparire
const MOTORE: Array[String] = ["nucleo", "regia", "comandi", "audio", "effetti", "comune"]
const PARTITE: String = "&?\"(dogfight|libera|sopravvivenza|scuola|atollo|bombardieri|op)\""


func _unite() -> Dictionary:
	var tutte: Dictionary = DatiAerei.leggi_json(Regole.FILE).duplicate(true)
	tutte.erase("in_attesa")
	return tutte


func prova_senza_attesa_ogni_partita_ha_le_stesse_regole() -> void:
	var tutte: Dictionary = _unite()
	var viste: int = 0
	var partite: Array[Dictionary] = []
	for id: StringName in Modi.TUTTI:
		partite.append(Modi.missione(id, {"aereo": "f6f", "seme": 3}))
	for nome: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if nome.ends_with(".json"):
			partite.append(Campagna.missione(StringName(nome.get_basename())))
	for m: Dictionary in partite:
		var r: Dictionary = Regole.di(m, tutte)
		viste += 1
		for k: String in tutte["motore"]:
			uguale(r[k], tutte["motore"][k], "%s: %s" % [m["id"], k])
		for k: String in r:
			verifica((tutte["motore"] as Dictionary).has(k) or (tutte["partita"] as Dictionary).has(k), "%s: «%s» è una regola di tutti" % [m["id"], k])
	uguale(viste, 80 + Modi.TUTTI.size(), "tutte le partite")


func prova_la_battaglia_aperta_e_le_partite_nuove_non_aspettano() -> void:
	var motore: Dictionary = DatiAerei.leggi_json(Regole.FILE)["motore"]
	for m: Dictionary in [Modi.missione(&"atollo", {"aereo": "f6f", "seme": 3}), {"id": "op1-m1", "motore_comune": true, "regole": {"duello_vivo": false}}]:
		var r: Dictionary = Regole.di(m)
		for k: String in motore:
			uguale(r[k], motore[k], "%s: %s" % [m["id"], k])


func prova_chi_aspetta_tiene_i_numeri_di_prima() -> void:
	var c: Dictionary = Regole.di(Campagna.missione(&"op3-m2"))
	uguale([c["duello_vivo"], c["duello_ravvicinato"], c["resistenza_nuova"], c["limite_bot"], c["limite_bot_ovunque"], c["quota_scoppi_m"], c["tetto_scoppi_m"], c["siluri_difettosi"]],
		[false, true, true, true, false, 0.0, 0.0, true], "campagna")
	uguale(Regole.di(Campagna.missione(&"op7-m2"))["duello_ravvicinato"], false, "le regolazioni scritte nella missione, finché aspetta")
	var d: Dictionary = Regole.di(Modi.missione(&"dogfight", {"aereo": "f6f", "seme": 3}))
	uguale([d["sensazioni"], d["duello_vivo"], d["resistenza_nuova"], d["benzina"]], [true, false, false, false], "duelli singoli")
	uguale(Regole.di({})["sensazioni"], false, "le altre")


## una partita sceglie il suo, non il motore
func prova_una_partita_cambia_solo_cio_che_e_suo() -> void:
	var r: Dictionary = Regole.di({"motore_comune": true, "regole": {"attaccanti_sul_giocatore_max": 4, "resistenza_nuova": false, "inventata": 1}})
	uguale(r["attaccanti_sul_giocatore_max"], 4, "quanti attaccano insieme")
	uguale(r["resistenza_nuova"], true, "quanto reggono aerei e navi no")
	verifica(not r.has("inventata"), "e niente regole che nessuno conosce")


## chi difende una cosa nostra la può perdere; il resto, dai compagni come dai nemici, cade al massimo uno su tre
func prova_cio_che_si_difende_si_puo_perdere() -> void:
	var m: Dictionary = Modi.missione(&"sopravvivenza", {"aereo": "f6f", "seme": 3})
	m["motore_comune"] = true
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
