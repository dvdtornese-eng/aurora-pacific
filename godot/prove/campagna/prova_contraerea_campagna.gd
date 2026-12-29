extends Prova
## Tattica di Davide (23/12): ogni nave da guerra si difende, e ogni colpo di contraerea parte da un'arma che c'è.
## Le navi grandi hanno cannoni pesanti e mitragliere; i cacciatorpediniere americani i cannoni, i giapponesi le mitragliere.

const GRANDI: Array[String] = ["portaerei", "corazzata", "incrociatore"]


func prova_ogni_nave_da_guerra_e_armata() -> void:
	for id: StringName in Campagna.giocabili():
		var m: Dictionary = Campagna.missione(id)
		var armi: Dictionary = {}                      # nave → {pesante, leggera}
		var navi: Dictionary = {}
		for n: Dictionary in m.get("navi", []):
			navi[n["id"]] = n
		for c: Dictionary in m.get("contraerea", []):
			if c.has("nave"):
				verifica(navi.has(c["nave"]), "%s: %s sta su una nave che non c'è" % [id, c["id"]])
				if not armi.has(c["nave"]):
					armi[c["nave"]] = {}
				armi[c["nave"]]["leggera" if Batteria.MITRAGLIERE.has(StringName(c["arma"])) else "pesante"] = true
			else:
				verifica(c.has("pos"), "%s: %s non ha né un posto né una nave" % [id, c["id"]])
		for nome: String in navi:
			var classe: String = navi[nome].get("classe", "")
			var ha: Dictionary = armi.get(nome, {})
			if classe in GRANDI:
				verifica(ha.has("pesante") and ha.has("leggera"), "%s: a %s mancano cannoni o mitragliere" % [id, nome])
			elif classe == "cacciatorpediniere":
				verifica(not ha.is_empty(), "%s: %s non ha armi" % [id, nome])


func prova_le_armi_di_bordo_si_accendono() -> void:
	for id: StringName in Campagna.giocabili():
		var m: Dictionary = Campagna.missione(id)
		var tutte: bool = false
		var chiamate: Dictionary = {}
		for t: Dictionary in m["inneschi"]:
			for a: Dictionary in t.get("allora", []):
				if a.get("tipo") == "contraerea" and a.get("stato") == "fuoco":
					tutte = tutte or not a.has("elenco")
					for x: String in a.get("elenco", []):
						chiamate[x] = true
		for c: Dictionary in m.get("contraerea", []):
			if String(c["id"]).begins_with("bordo_"):
				verifica(tutte or chiamate.has(c["id"]), "%s: nessuno accende %s" % [id, c["id"]])
