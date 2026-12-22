extends "res://prove/nucleo/base_giocate.gd"
## Operazione 9, il Golfo di Leyte: ogni missione si vince giocando e non si vince a mani ferme.


## op9-g2: due gruppi di Avenger arrivano insieme. Chi va dagli hangar li tiene in piedi, i parcheggi no, e la radio lo sa
func prova_op9_g2_gli_hangar() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op9-g2", 0.5, 1)
	_risponde(b, [&"agli_hangar", &"in_piedi_hangar", &"fine_hangar"], [&"dai_ragazzi", &"in_piedi_file", &"fine_ragazzi"])
	uguale(_gioca(&"op9-g2", 0.0, 7, "medio", true).esito, &"sconfitta", "op9-g2: i compagni e la contraerea non bastano da soli")


## la stessa mano, dall'altra parte: si vince anche così, e alla fine parla l'aviere dei parcheggi
func prova_op9_g2_i_ragazzi() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-g2").duplicate(true), 3)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-g2", 3)
	chi.bravura = 0.5
	for p: Dictionary in chi._copione:
		if p.get("chi") == ["nord"]:
			p["chi"] = ["sud"]
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	uguale(b.esito, &"vittoria", "op9-g2: chi va dai parcheggi vince")
	_risponde(b, [&"dai_ragazzi", &"in_piedi_file", &"fine_ragazzi"], [&"agli_hangar", &"in_piedi_hangar", &"fine_hangar"])


func _risponde(b: Battaglia, si: Array[StringName], no: Array[StringName]) -> void:
	for id: StringName in si:
		verifica(b.storia.scattati.has(id), "op9-g2: si passa da «%s»" % id)
	for id: StringName in no:
		verifica(not b.storia.scattati.has(id), "op9-g2: non si passa da «%s»" % id)
